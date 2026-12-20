---------------------------------------------------------------------------
-- Connection
---------------------------------------------------------------------------
AddEventHandler('playerConnecting', function(name, _, deferrals)
    local src = source
    deferrals.defer()
    Wait(0)
    deferrals.update(('Welcome to %s, checking your identifiers...'):format(Config.ServerName))

    local license = HMRP.Functions.GetIdentifier(src, 'license')
    if not license then
        deferrals.done('No Rockstar license found. Please restart FiveM and try again.')
        return
    end

    for _, p in pairs(HMRP.Players) do
        if p.PlayerData.license == license then
            deferrals.done('This license is already connected to the server.')
            return
        end
    end

    local discord = HMRP.Functions.GetIdentifier(src, 'discord')
    local ok, err = pcall(function()
        MySQL.prepare.await(
            'INSERT INTO hmrp_users (license, name, discord, max_characters) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), discord = VALUES(discord)',
            { license, name:sub(1, 100), discord, Config.MaxCharacters })
    end)
    if not ok then
        print('^1[hmrp] database error on connect: ' .. tostring(err) .. '^7')
        deferrals.done('Database error, please contact the server owner.')
        return
    end

    deferrals.done()
end)

AddEventHandler('playerDropped', function()
    local src = source
    HMRP.Functions.UnloadPlayer(src, false)
end)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function generateCitizenId()
    while true do
        local cid = Config.CitizenIdPrefix .. HMRP.Shared.RandomAlnum(6)
        local exists = MySQL.scalar.await('SELECT 1 FROM hmrp_characters WHERE citizenid = ?', { cid })
        if not exists then return cid end
    end
end

local function generatePhone()
    while true do
        local phone = ('%s%s'):format(math.random(200, 999), HMRP.Shared.RandomInt(7))
        local exists = MySQL.scalar.await('SELECT 1 FROM hmrp_characters WHERE phone = ?', { phone })
        if not exists then return phone end
    end
end

local function getMaxCharacters(license)
    return MySQL.scalar.await('SELECT max_characters FROM hmrp_users WHERE license = ?', { license }) or Config.MaxCharacters
end

local function validName(s)
    return type(s) == 'string' and #s >= 2 and #s <= 30 and s:match("^[%a][%a%s'%-]*$") ~= nil
end

local function validDob(s)
    if type(s) ~= 'string' then return false end
    local y, m, d = s:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    return y and y >= 1900 and y <= 2015 and m >= 1 and m <= 12 and d >= 1 and d <= 31
end

---------------------------------------------------------------------------
-- Character callbacks
---------------------------------------------------------------------------
HMRP.Functions.CreateCallback('hmrp:server:getCharacters', function(src, cb)
    local license = HMRP.Functions.GetIdentifier(src, 'license')
    local rows = MySQL.query.await(
        'SELECT citizenid, slot, firstname, lastname, dob, gender, nationality, accounts, job, job_grade FROM hmrp_characters WHERE license = ? ORDER BY slot',
        { license }) or {}
    local chars = {}
    for _, r in ipairs(rows) do
        local accounts = json.decode(r.accounts or '{}') or {}
        local job, grade = HMRP.Shared.GetJobGrade(r.job, r.job_grade)
        chars[#chars + 1] = {
            citizenid = r.citizenid,
            slot = r.slot,
            firstname = r.firstname,
            lastname = r.lastname,
            dob = r.dob,
            gender = r.gender,
            nationality = r.nationality,
            cash = accounts.cash or 0,
            bank = accounts.bank or 0,
            job = job and job.label or 'Civilian',
            grade = grade and grade.label or '',
        }
    end
    cb(chars, getMaxCharacters(license))
end)

HMRP.Functions.CreateCallback('hmrp:server:createCharacter', function(src, cb, data)
    if HMRP.Players[src] then return cb(false, 'Already logged in') end
    if type(data) ~= 'table' then return cb(false, 'Invalid data') end

    local license = HMRP.Functions.GetIdentifier(src, 'license')
    local firstname, lastname = HMRP.Shared.Trim(data.firstname), HMRP.Shared.Trim(data.lastname)
    local nationality = HMRP.Shared.Trim(data.nationality or 'American')
    local gender = tonumber(data.gender) == 1 and 1 or 0

    if not validName(firstname) or not validName(lastname) then return cb(false, 'Names must be 2-30 letters') end
    if not validDob(data.dob) then return cb(false, 'Date of birth must be YYYY-MM-DD') end
    if type(nationality) ~= 'string' or #nationality < 2 or #nationality > 50 then return cb(false, 'Invalid nationality') end

    local count = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_characters WHERE license = ?', { license }) or 0
    if count >= getMaxCharacters(license) then return cb(false, 'Character limit reached') end

    -- first free slot
    local used = {}
    for _, r in ipairs(MySQL.query.await('SELECT slot FROM hmrp_characters WHERE license = ?', { license }) or {}) do
        used[r.slot] = true
    end
    local slot = 1
    while used[slot] do slot = slot + 1 end

    local accounts = {}
    for name, acc in pairs(Config.Accounts) do accounts[name] = acc.default end

    local citizenid = generateCitizenId()
    MySQL.insert.await(
        'INSERT INTO hmrp_characters (citizenid, license, slot, firstname, lastname, dob, gender, nationality, phone, accounts, job, job_grade, metadata) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        { citizenid, license, slot, firstname, lastname, data.dob, gender, nationality, generatePhone(),
          json.encode(accounts), 'unemployed', 0, json.encode({}) })

    print(('^2[hmrp] %s created character %s %s (%s)^7'):format(GetPlayerName(src), firstname, lastname, citizenid))
    TriggerEvent('hmrp:server:characterCreated', src, citizenid)
    cb(true, citizenid)
end)

HMRP.Functions.CreateCallback('hmrp:server:deleteCharacter', function(src, cb, citizenid)
    if HMRP.Players[src] then return cb(false) end
    local license = HMRP.Functions.GetIdentifier(src, 'license')
    local affected = MySQL.update.await('DELETE FROM hmrp_characters WHERE citizenid = ? AND license = ?', { citizenid, license })
    if affected and affected > 0 then
        TriggerEvent('hmrp:server:characterDeleted', src, citizenid)
        print(('^3[hmrp] %s deleted character %s^7'):format(GetPlayerName(src), citizenid))
        return cb(true)
    end
    cb(false)
end)

HMRP.Functions.CreateCallback('hmrp:server:selectCharacter', function(src, cb, citizenid)
    if HMRP.Players[src] then return cb(false, 'Already logged in') end
    local license = HMRP.Functions.GetIdentifier(src, 'license')
    local row = MySQL.single.await('SELECT * FROM hmrp_characters WHERE citizenid = ? AND license = ?', { citizenid, license })
    if not row then return cb(false, 'Character not found') end

    local player = HMRP.Functions.CreatePlayer(src, license, row)
    HMRP.Players[src] = player

    local spawn = Config.DefaultSpawn
    local pos = player.PlayerData.position
    if Config.SpawnAtLastPosition and pos and pos.x then
        spawn = vector4(pos.x, pos.y, pos.z, pos.w or 0.0)
    end
    if player.PlayerData.metadata.isDead then
        local h = Config.Death.hospital
        spawn = h
    end

    print(('^2[hmrp] %s loaded %s %s (%s)^7'):format(GetPlayerName(src), row.firstname, row.lastname, citizenid))
    TriggerEvent('hmrp:server:playerLoaded', player)
    cb(true, player.PlayerData, { x = spawn.x, y = spawn.y, z = spawn.z, w = spawn.w }, Config.Models[player.PlayerData.charinfo.gender] or Config.Models[0])
end)

RegisterNetEvent('hmrp:server:onPlayerSpawned', function()
    local src = source
    local p = HMRP.Players[src]
    if not p then return end
    if p.PlayerData.metadata.isDead then
        p.Functions.SetMetadata('isDead', false)
    end
    TriggerEvent('hmrp:server:playerSpawned', src)
end)

RegisterNetEvent('hmrp:server:logout', function()
    HMRP.Functions.UnloadPlayer(source, true)
end)
