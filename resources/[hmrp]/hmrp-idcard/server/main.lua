-- ID card and licenses. Each license is an inventory item whose metadata holds the card's
-- details; the hmrp_licenses table is the record behind it (so cards can be checked,
-- reprinted, renewed and revoked).

local Inv = exports['hmrp-inventory']
local DBReady = false
local lastShow = {}         -- [src] = os.time()
local Cache = {}            -- [citizenid] = { [type] = record }, for online characters (read by the exports)

local function playerByCitizen(citizenid)
    for _, src in ipairs(HMRP.Functions.GetPlayers()) do
        local p = HMRP.Functions.GetPlayer(src)
        if p and p.PlayerData.citizenid == citizenid then return src end
    end
end

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_licenses` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `citizenid` VARCHAR(50) NOT NULL,
          `type` VARCHAR(32) NOT NULL,
          `number` VARCHAR(16) NOT NULL,
          `name` VARCHAR(100) NOT NULL,
          `dob` VARCHAR(20) NULL,
          `gender` VARCHAR(2) NULL,
          `rank` VARCHAR(50) NULL,
          `department` VARCHAR(60) NULL,
          `issued_at` DATE NOT NULL,
          `expires_at` DATE NULL,
          `issued_by` VARCHAR(100) NULL,
          `revoked` TINYINT(1) NOT NULL DEFAULT 0,
          PRIMARY KEY (`id`),
          UNIQUE KEY `number` (`number`),
          UNIQUE KEY `holder` (`citizenid`, `type`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)

local function notify(src, msg, t, ms) HMRP.Functions.Notify(src, msg, t or 'info', ms) end
local function L(t) return Config.Licenses[t] end
local function today() return os.date('%Y-%m-%d') end
local function money(n) return '$' .. HMRP.Shared.CommaValue(n) end

local function waitDB() while not DBReady do Wait(50) end end

--- Runs fn in its own thread once the table exists; cb gets fn's results
local function callback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            waitDB()
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-idcard] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

---------------------------------------------------------------------------
-- Records
---------------------------------------------------------------------------
--- 'YYYY-MM-DD' from a DATE column (oxmysql may hand back a timestamp in ms)
local function dateText(v)
    if v == nil then return nil end
    if type(v) == 'number' then return os.date('%Y-%m-%d', math.floor(v / 1000)) end
    return tostring(v):sub(1, 10)
end

local function expiryFrom(days)
    if not days then return nil end
    return os.date('%Y-%m-%d', os.time() + days * 86400)
end

local function isExpired(rec)
    local e = dateText(rec.expires_at)
    return e ~= nil and e < today()
end

local function getRecord(citizenid, ltype)
    local rec = MySQL.single.await('SELECT * FROM hmrp_licenses WHERE citizenid = ? AND type = ?', { citizenid, ltype })
    if Cache[citizenid] then Cache[citizenid][ltype] = rec end
    return rec
end

local function loadCache(citizenid)
    local list = {}
    for _, r in ipairs(MySQL.query.await('SELECT * FROM hmrp_licenses WHERE citizenid = ?', { citizenid }) or {}) do
        list[r.type] = r
    end
    Cache[citizenid] = list
end

local function recordByNumber(number)
    return MySQL.single.await('SELECT * FROM hmrp_licenses WHERE number = ?', { tostring(number or '') })
end

local function newNumber(ltype)
    local prefix = (L(ltype).short or 'LIC'):upper():gsub('[^A-Z]', ''):sub(1, 4)
    for _ = 1, 50 do
        local n = prefix .. tostring(math.random(10 ^ (Config.NumberDigits - 1), 10 ^ Config.NumberDigits - 1))
        if not recordByNumber(n) then return n end
    end
    error('could not find a free license number')
end

--- Status of a record: 'valid', 'expired', 'revoked' or 'none'
local function statusOf(rec)
    if not rec then return 'none' end
    if rec.revoked == 1 or rec.revoked == true then return 'revoked' end
    if isExpired(rec) then return 'expired' end
    return 'valid'
end

local GENDER = { [0] = 'M', [1] = 'F' }
local function holderInfo(p)
    local ci = p.PlayerData.charinfo
    return {
        citizenid = p.PlayerData.citizenid,
        name = ('%s %s'):format(ci.firstname, ci.lastname),
        dob = ci.dob and tostring(ci.dob):sub(1, 10) or nil,
        gender = GENDER[tonumber(ci.gender)] or (type(ci.gender) == 'string' and ci.gender:sub(1, 1):upper()) or nil,
    }
end

--- Item metadata for a record (what the card shows; the inventory tooltip lists it too)
local function metadataOf(rec)
    local def = L(rec.type)
    return {
        name = rec.name, dob = rec.dob, gender = rec.gender, citizenid = rec.citizenid,
        number = rec.number, issued = dateText(rec.issued_at), expires = dateText(rec.expires_at),
        class = def.class, rank = rec.rank, department = rec.department,
    }
end

--- Creates or renews the holder's record. Returns the record.
local function writeRecord(p, ltype, issuer)
    local def = L(ltype)
    local h = holderInfo(p)
    local rank, dept = nil, nil
    if def.holder then
        rank, dept = p.PlayerData.job.gradeLabel, def.department or p.PlayerData.job.label
    end
    local existing = getRecord(h.citizenid, ltype)
    local number = existing and existing.number or newNumber(ltype)
    MySQL.query.await([[
        INSERT INTO hmrp_licenses (citizenid, type, number, name, dob, gender, `rank`, department, issued_at, expires_at, issued_by, revoked)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)
        ON DUPLICATE KEY UPDATE name = VALUES(name), dob = VALUES(dob), gender = VALUES(gender), `rank` = VALUES(`rank`),
          department = VALUES(department), issued_at = VALUES(issued_at), expires_at = VALUES(expires_at),
          issued_by = VALUES(issued_by), revoked = 0
    ]], { h.citizenid, ltype, number, h.name, h.dob, h.gender, rank, dept, today(), expiryFrom(def.days), issuer })
    return getRecord(h.citizenid, ltype)
end

--- Removes every copy of a card type from an online player
local function takeCards(src, ltype)
    local n = Inv:GetItemCount(src, ltype) or 0
    if n > 0 then Inv:RemoveItem(src, ltype, n) end
end

--- Gives the card for a record (replacing any old copy). Returns ok, reason
local function giveCard(src, rec)
    takeCards(src, rec.type)
    if not Inv:CanCarryItem(src, rec.type, 1) then return false, 'You have no room for the card' end
    return Inv:AddItem(src, rec.type, 1, metadataOf(rec)) and true or false, 'You have no room for the card'
end

--- Takes money, cash first then bank
local function charge(p, amount, reason)
    if amount <= 0 then return true end
    if p.Functions.GetMoney('cash') >= amount and p.Functions.RemoveMoney('cash', amount, reason) then return true end
    if p.Functions.GetMoney('bank') >= amount and p.Functions.RemoveMoney('bank', amount, reason) then return true end
    return false
end

---------------------------------------------------------------------------
-- Who may issue
---------------------------------------------------------------------------
local function canIssue(src, ltype)
    if HMRP.Functions.HasPermission(src, 'admin') then return true, true end
    local def = L(ltype)
    local p = HMRP.Functions.GetPlayer(src)
    if not def or not def.issuers or not p then return false end
    local job = p.PlayerData.job
    if not job.onDuty then return false end
    local byName = def.issuers[job.name]
    if type(byName) == 'number' and job.grade >= byName then return true end
    local byType = def.issuers.jobTypes and def.issuers.jobTypes[job.type]
    if byType and job.grade >= byType then return true end
    return false
end

local function issuerName(src)
    if src == 0 then return 'Console' end
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return GetPlayerName(src) end
    local ci = p.PlayerData.charinfo
    return ('%s %s (%s)'):format(ci.firstname, ci.lastname, p.PlayerData.job.label)
end

local function near(a, b, dist)
    return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b))) <= dist
end

--- Issues (or renews) a license for a player and gives them the card.
--- Returns ok, message
function IssueLicense(target, ltype, issuer)
    local def = L(ltype)
    if not def then return false, 'Unknown license' end
    local p = HMRP.Functions.GetPlayer(target)
    if not p then return false, 'That player is not online' end
    if def.holder and p.PlayerData.job.type ~= def.holder then
        return false, ('%s can only be issued to %s staff'):format(def.label, def.holder:upper())
    end
    local rec = writeRecord(p, ltype, issuer)
    local ok, err = giveCard(target, rec)
    if not ok then return false, err end
    return true, rec.number
end

---------------------------------------------------------------------------
-- Showing a card
---------------------------------------------------------------------------
local function cardData(ltype, md, status)
    local def = L(ltype)
    return {
        type = ltype, title = ('%s %s'):format(Config.ServerName, def.label), label = def.label,
        server = Config.ServerName, short = def.short, icon = def.icon, theme = def.theme,
        name = md.name, dob = md.dob, gender = md.gender, number = md.number, citizenid = md.citizenid,
        issued = md.issued, expires = md.expires, class = md.class, rank = md.rank, department = md.department,
        status = status,
    }
end


local function useCard(src, ltype, item)
    local now = os.time()
    if lastShow[src] and now - lastShow[src] < Config.ShowCooldown then return end
    lastShow[src] = now
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return end
    local md = type(item.metadata) == 'table' and item.metadata or {}

    waitDB()
    -- Old ID cards (from before this resource) have no number: register the owner's own card
    if not md.number and ltype == 'id_card' and md.citizenid == p.PlayerData.citizenid then
        local rec = getRecord(md.citizenid, 'id_card') or writeRecord(p, 'id_card', 'State of San Andreas')
        md = metadataOf(rec)
        Inv:SetMetadata(src, item.slot, md)
    end
    if not md.number then return notify(src, 'This card is blank', 'error') end

    local rec = recordByNumber(md.number)
    local status = (rec and rec.type == ltype and rec.citizenid == md.citizenid) and statusOf(rec) or 'invalid'
    local card = cardData(ltype, md, status)

    -- Photo: the card's real owner, if they are the one showing it or are standing nearby
    local owner = playerByCitizen(md.citizenid)
    local photo = (owner and (owner == src or near(owner, src, 10.0))) and owner or nil

    TriggerClientEvent('hmrp-idcard:client:showAnim', src)
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if id == src or #(GetEntityCoords(GetPlayerPed(id)) - c) <= Config.ShowDistance then
            TriggerClientEvent('hmrp-idcard:client:show', id, card, photo, id == src and nil or src)
        end
    end
end

local function registerItems()
    for ltype in pairs(Config.Licenses) do
        Inv:RegisterUsableItem(ltype, function(src, _, item)
            CreateThread(function() useCard(src, ltype, item) end)
        end)
    end
end
CreateThread(registerItems)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItems) end
end)

---------------------------------------------------------------------------
-- City Hall
---------------------------------------------------------------------------
local function atCityHall(src)
    local c = Config.CityHall.ped.coords
    return #(GetEntityCoords(GetPlayerPed(src)) - vector3(c.x, c.y, c.z)) <= 6.0
end

callback('hmrp-idcard:server:cityHall', function(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return nil end
    if not atCityHall(src) then return nil, 'You are not at City Hall' end
    local list = {}
    for _, ltype in ipairs(Config.Order) do
        local def = L(ltype)
        if def then
            local rec = getRecord(p.PlayerData.citizenid, ltype)
            local status = statusOf(rec)
            local has = (Inv:GetItemCount(src, ltype) or 0) > 0
            local row = { type = ltype, label = def.label, icon = def.icon, status = status, has = has,
                expires = rec and dateText(rec.expires_at) or nil }
            if status == 'revoked' then
                row.note = 'Revoked. Speak to whoever revoked it.'
            elseif def.buy and (status == 'none' or status == 'expired') then
                row.action, row.price = status == 'expired' and 'renew' or 'buy', def.buy.price
            elseif status == 'valid' and not has and def.replace then
                row.action, row.price = 'reprint', def.replace
            elseif ltype == 'id_card' and status == 'none' and not has and def.replace then
                row.action, row.price = 'reprint', def.replace
            elseif status == 'none' then
                row.note = def.issuers and 'Issued by an authorised official' or 'Not available here'
            end
            list[#list + 1] = row
        end
    end
    return { label = Config.CityHall.label, licenses = list }
end)

callback('hmrp-idcard:server:cityHallBuy', function(src, ltype)
    local p = HMRP.Functions.GetPlayer(src)
    local def = L(ltype)
    if not p or not def then return false, 'Unknown license' end
    if not atCityHall(src) then return false, 'You are not at City Hall' end
    local rec = getRecord(p.PlayerData.citizenid, ltype)
    local status = statusOf(rec)
    local has = (Inv:GetItemCount(src, ltype) or 0) > 0

    local price, renew
    if status == 'revoked' then
        return false, 'That license has been revoked'
    elseif def.buy and (status == 'none' or status == 'expired') then
        price, renew = def.buy.price, true
    elseif (status == 'valid' or (ltype == 'id_card' and status == 'none')) and not has and def.replace then
        price, renew = def.replace, status == 'none'
    else
        return false, has and 'You already have this card' or 'City Hall cannot give you that'
    end
    if not Inv:CanCarryItem(src, ltype, 1) then return false, 'You have no room for the card' end
    if not charge(p, price, def.label) then return false, ('You need %s'):format(money(price)) end

    if renew or not rec then rec = writeRecord(p, ltype, Config.CityHall.label) end
    local ok, err = giveCard(src, rec)
    if not ok then
        p.Functions.AddMoney('bank', price, def.label .. ' refund')
        return false, err
    end
    return true, ('%s issued (%s)'):format(def.label, rec.number)
end)

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
local function typeList()
    local t = {}
    for _, k in ipairs(Config.Order) do t[#t + 1] = k end
    return table.concat(t, ', ')
end

local function resolveType(arg)
    arg = tostring(arg or ''):lower()
    if L(arg) then return arg end
    if L(arg .. '_license') then return arg .. '_license' end
    return nil
end

HMRP.Functions.AddCommand('issuelicense', 'Issue or renew a license for a player', {
    { name = 'id', help = 'Server ID' }, { name = 'type', help = 'driver, weapon, sams, sasp, pilot, boat, hunting, fishing, id_card' },
}, nil, function(src, args)
    local target, ltype = tonumber(args[1]), resolveType(args[2])
    if not ltype then return notify(src, 'License types: ' .. typeList(), 'error', 8000) end
    local allowed, admin = canIssue(src, ltype)
    if not allowed then return notify(src, 'You cannot issue that license', 'error') end
    if not target or not HMRP.Functions.GetPlayer(target) then return notify(src, 'That player is not online', 'error') end
    if src ~= 0 and not admin and target ~= src and not near(src, target, 5.0) then
        return notify(src, 'Stand next to them to issue it', 'error')
    end
    CreateThread(function()
        waitDB()
        local ok, res = IssueLicense(target, ltype, issuerName(src))
        if not ok then return notify(src, res, 'error') end
        notify(src, ('Issued a %s (%s)'):format(L(ltype).label, res), 'success')
        if target ~= src then notify(target, ('You were issued a %s'):format(L(ltype).label), 'success') end
    end)
end)

HMRP.Functions.AddCommand('revokelicense', 'Revoke a license', {
    { name = 'id', help = 'Server ID or citizen ID' }, { name = 'type', help = 'License type' },
}, nil, function(src, args)
    local ltype = resolveType(args[2])
    if not ltype then return notify(src, 'License types: ' .. typeList(), 'error', 8000) end
    if not canIssue(src, ltype) then return notify(src, 'You cannot revoke that license', 'error') end
    local target = tonumber(args[1])
    local p = target and HMRP.Functions.GetPlayer(target)
    local citizenid = p and p.PlayerData.citizenid or tostring(args[1] or ''):upper()
    if citizenid == '' then return notify(src, 'Give a server ID or citizen ID', 'error') end
    CreateThread(function()
        waitDB()
        local n = MySQL.update.await('UPDATE hmrp_licenses SET revoked = 1, issued_by = ? WHERE citizenid = ? AND type = ?',
            { 'Revoked by ' .. issuerName(src), citizenid, ltype })
        if (n or 0) == 0 then return notify(src, 'They do not hold that license', 'error') end
        getRecord(citizenid, ltype)
        local online = p and target or playerByCitizen(citizenid)
        if online then
            takeCards(online, ltype)
            notify(online, ('Your %s has been revoked'):format(L(ltype).label), 'error')
        end
        notify(src, ('%s revoked'):format(L(ltype).label), 'success')
    end)
end)

HMRP.Functions.AddCommand('checklicenses', 'List the licenses a player holds', {
    { name = 'id', help = 'Server ID or citizen ID' },
}, nil, function(src, args)
    local any = HMRP.Functions.HasPermission(src, 'admin')
    if not any then
        for ltype in pairs(Config.Licenses) do if canIssue(src, ltype) then any = true break end end
    end
    if not any then return notify(src, 'You cannot look up licenses', 'error') end
    local target = tonumber(args[1])
    local p = target and HMRP.Functions.GetPlayer(target)
    local citizenid = p and p.PlayerData.citizenid or tostring(args[1] or ''):upper()
    CreateThread(function()
        waitDB()
        local rows = MySQL.query.await('SELECT * FROM hmrp_licenses WHERE citizenid = ? ORDER BY type', { citizenid }) or {}
        if #rows == 0 then return notify(src, 'No licenses on record', 'info') end
        local out = {}
        for _, r in ipairs(rows) do
            local def = L(r.type)
            out[#out + 1] = ('%s: %s'):format(def and def.label or r.type, statusOf(r))
        end
        notify(src, ('%s - %s'):format(rows[1].name, table.concat(out, ', ')), 'info', 12000)
    end)
end)

---------------------------------------------------------------------------
-- New characters
---------------------------------------------------------------------------
AddEventHandler('hmrp:server:playerLoaded', function(player)
    local src = player.PlayerData.source
    SetTimeout(3000, function()
        CreateThread(function()
            waitDB()
            local p = HMRP.Functions.GetPlayer(src)
            if not p then return end
            loadCache(p.PlayerData.citizenid)
            if not getRecord(p.PlayerData.citizenid, 'id_card') then
                local rec = writeRecord(p, 'id_card', 'State of San Andreas')
                -- put the number on the starting ID card
                for _, it in pairs(Inv:GetInventoryItems(src) or {}) do
                    if it.name == 'id_card' and type(it.metadata) == 'table' and it.metadata.citizenid == rec.citizenid and not it.metadata.number then
                        Inv:SetMetadata(src, it.slot, metadataOf(rec))
                    end
                end
                for _, ltype in ipairs(Config.StarterLicenses) do
                    if L(ltype) then IssueLicense(src, ltype, 'State of San Andreas') end
                end
            end
        end)
    end)
end)

-- After a restart of this resource, load the characters already online
CreateThread(function()
    waitDB()
    for _, src in ipairs(HMRP.Functions.GetPlayers()) do
        local p = HMRP.Functions.GetPlayer(src)
        if p then loadCache(p.PlayerData.citizenid) end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastShow[src] = nil
    local p = HMRP.Functions.GetPlayer(src)
    if p then Cache[p.PlayerData.citizenid] = nil end
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
local function citizenOf(who)
    if type(who) == 'number' then
        local p = HMRP.Functions.GetPlayer(who)
        return p and p.PlayerData.citizenid
    end
    return who
end

-- These answer from memory, so they never wait: they cover characters that are online.

--- exports['hmrp-idcard']:HasLicense(source or citizenid, 'pilot_license') -> true if valid (not expired or revoked)
exports('HasLicense', function(who, ltype)
    local list = Cache[citizenOf(who) or '']
    return list ~= nil and statusOf(list[ltype]) == 'valid'
end)

--- exports['hmrp-idcard']:GetLicenses(source or citizenid) -> { [type] = { number, status, expires } }
exports('GetLicenses', function(who)
    local out = {}
    for t, r in pairs(Cache[citizenOf(who) or ''] or {}) do
        out[t] = { number = r.number, status = statusOf(r), expires = dateText(r.expires_at) }
    end
    return out
end)

--- exports['hmrp-idcard']:IssueLicense(source, 'boat_license', 'Issuer name', function(ok, numberOrReason) end)
exports('IssueLicense', function(src, ltype, issuer, cb)
    CreateThread(function()
        waitDB()
        local ok, res = IssueLicense(src, ltype, issuer or 'State of San Andreas')
        if cb then cb(ok, res) end
    end)
end)

--- exports['hmrp-idcard']:RevokeLicense(source or citizenid, 'weapon_license', function(ok) end)
exports('RevokeLicense', function(who, ltype, cb)
    local cid = citizenOf(who)
    CreateThread(function()
        waitDB()
        local n = cid and MySQL.update.await('UPDATE hmrp_licenses SET revoked = 1 WHERE citizenid = ? AND type = ?', { cid, ltype }) or 0
        if cid then getRecord(cid, ltype) end
        local online = cid and playerByCitizen(cid)
        if online then takeCards(online, ltype) end
        if cb then cb((n or 0) > 0) end
    end)
end)
