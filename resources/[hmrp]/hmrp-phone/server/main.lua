-- Shared helpers, phone data, contacts and settings.

local function notify(src, msg, t, d) HMRP.Functions.Notify(src, msg, t or 'info', d) end
Notify = notify

--- Core callbacks from another resource must not yield, so the work runs in our own thread.
function PhoneCallback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-phone] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

--- Returns player, citizenid, phone number, full name
function Character(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return nil end
    local pd = p.PlayerData
    return p, pd.citizenid, pd.charinfo.phone, ('%s %s'):format(pd.charinfo.firstname, pd.charinfo.lastname)
end

function HasPhone(src)
    if not Config.RequireItem then return true end
    if GetResourceState('hmrp-inventory') ~= 'started' then return true end
    return exports['hmrp-inventory']:HasItem(src, Config.Item) == true
end

--- Online player using this number (or nil)
function SourceByNumber(number)
    if not number then return nil end
    for _, src in ipairs(HMRP.Functions.GetPlayers()) do
        local p = HMRP.Functions.GetPlayer(src)
        if p and p.PlayerData.charinfo.phone == number then return src end
    end
end

--- Digits only, 3-20 long. Returns nil when invalid.
function CleanNumber(n)
    if type(n) ~= 'string' and type(n) ~= 'number' then return nil end
    n = tostring(n):gsub('%D', '')
    if #n < 3 or #n > 20 then return nil end
    return n
end

function NumberExists(n)
    return MySQL.scalar.await('SELECT 1 FROM hmrp_characters WHERE phone = ? LIMIT 1', { n }) ~= nil
end

function CleanText(s, max)
    if type(s) ~= 'string' then return '' end
    s = s:gsub('[%c]', ' ')
    return HMRP.Shared.Trim(s):sub(1, max)
end

local cooldowns = {}
--- true when the player must wait (per action key)
function OnCooldown(src, key, seconds)
    cooldowns[src] = cooldowns[src] or {}
    local now = GetGameTimer()
    local last = cooldowns[src][key]
    if last and now - last < seconds * 1000 then return true, math.ceil((seconds * 1000 - (now - last)) / 1000) end
    cooldowns[src][key] = now
    return false
end

AddEventHandler('playerDropped', function() cooldowns[source] = nil end)

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------
local DEFAULT_SETTINGS = { wallpaper = 1, silent = false, volume = 0.5, hideNumber = false }

local function loadSettings(cid)
    local raw = MySQL.scalar.await('SELECT settings FROM hmrp_phone_settings WHERE citizenid = ?', { cid })
    local s = {}
    if raw then
        local ok, v = pcall(json.decode, raw)
        if ok and type(v) == 'table' then s = v end
    end
    for k, v in pairs(DEFAULT_SETTINGS) do
        if type(s[k]) ~= type(v) then s[k] = v end
    end
    return s
end

local function sanitizeSettings(input)
    local s = {}
    input = type(input) == 'table' and input or {}
    local wp = math.floor(tonumber(input.wallpaper) or 1)
    s.wallpaper = (wp >= 1 and wp <= #Config.Wallpapers) and wp or 1
    s.silent = input.silent == true
    s.volume = math.max(0.0, math.min(1.0, tonumber(input.volume) or 0.5))
    s.hideNumber = input.hideNumber == true
    return s
end

-- The caller-ID setting is used by calls.lua
function HidesNumber(cid)
    return loadSettings(cid).hideNumber
end

PhoneCallback('hmrp-phone:server:saveSettings', function(src, input)
    local p, cid = Character(src)
    if not p then return false end
    local s = sanitizeSettings(input)
    MySQL.prepare.await('INSERT INTO hmrp_phone_settings (citizenid, settings) VALUES (?, ?) ON DUPLICATE KEY UPDATE settings = VALUES(settings)',
        { cid, json.encode(s) })
    return true, s
end)

---------------------------------------------------------------------------
-- Contacts
---------------------------------------------------------------------------
function GetContacts(cid)
    return MySQL.query.await('SELECT id, name, number FROM hmrp_phone_contacts WHERE citizenid = ? ORDER BY name', { cid }) or {}
end

local function validContact(d)
    if type(d) ~= 'table' then return nil, 'Invalid contact' end
    local name = CleanText(d.name, 40)
    local number = CleanNumber(d.number)
    if #name < 1 then return nil, 'Enter a name' end
    if not number then return nil, 'Enter a valid number' end
    return name, number
end

PhoneCallback('hmrp-phone:server:addContact', function(src, d)
    local p, cid = Character(src)
    if not p then return false, 'Not logged in' end
    local name, number = validContact(d)
    if not name then return false, number end
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_phone_contacts WHERE citizenid = ?', { cid }) or 0
    if count >= Config.MaxContacts then return false, 'Your contact list is full' end
    MySQL.insert.await('INSERT INTO hmrp_phone_contacts (citizenid, name, number) VALUES (?, ?, ?)', { cid, name, number })
    return true, GetContacts(cid)
end)

PhoneCallback('hmrp-phone:server:updateContact', function(src, d)
    local p, cid = Character(src)
    if not p then return false, 'Not logged in' end
    local name, number = validContact(d)
    if not name then return false, number end
    MySQL.update.await('UPDATE hmrp_phone_contacts SET name = ?, number = ? WHERE id = ? AND citizenid = ?',
        { name, number, tonumber(d.id) or 0, cid })
    return true, GetContacts(cid)
end)

PhoneCallback('hmrp-phone:server:deleteContact', function(src, id)
    local p, cid = Character(src)
    if not p then return false end
    MySQL.update.await('DELETE FROM hmrp_phone_contacts WHERE id = ? AND citizenid = ?', { tonumber(id) or 0, cid })
    return true, GetContacts(cid)
end)

-- Share your number with the closest player (within 3 m)
RegisterNetEvent('hmrp-phone:server:shareNumber', function(targetSrc)
    local src = source
    local p, _, number, name = Character(src)
    targetSrc = tonumber(targetSrc)
    if not p or not targetSrc or targetSrc == src or not HMRP.Functions.GetPlayer(targetSrc) then return end
    if OnCooldown(src, 'share', 5) then return end
    local a, b = GetEntityCoords(GetPlayerPed(src)), GetEntityCoords(GetPlayerPed(targetSrc))
    if #(a - b) > 3.5 then return notify(src, 'Nobody close enough', 'error') end
    TriggerClientEvent('hmrp-phone:client:contactShared', targetSrc, { name = name, number = number })
    notify(src, 'Number shared', 'success')
end)

---------------------------------------------------------------------------
-- Initial data
---------------------------------------------------------------------------
PhoneCallback('hmrp-phone:server:init', function(src)
    local p, cid, number, name = Character(src)
    if not p then return nil end
    local unread = MySQL.scalar.await('SELECT COUNT(*) FROM hmrp_phone_messages WHERE receiver = ? AND is_read = 0 AND receiver_deleted = 0', { number }) or 0
    return {
        number = number,
        name = name,
        settings = loadSettings(cid),
        contacts = GetContacts(cid),
        unread = unread,
        wallpapers = Config.Wallpapers,
        feedName = Config.Feed.name,
        apps = {
            banking = Config.Banking and GetResourceState('hmrp-banking') == 'started',
            feed = Config.Feed.enabled,
            garage = Config.Garage and GetResourceState('hmrp-garage') == 'started',
        },
        limits = { message = Config.Messages.maxLength, post = Config.Feed.maxLength },
    }
end)

---------------------------------------------------------------------------
-- The phone item opens the phone
---------------------------------------------------------------------------
local function registerItem()
    if GetResourceState('hmrp-inventory') ~= 'started' then return end
    exports['hmrp-inventory']:RegisterUsableItem(Config.Item, function(src)
        TriggerClientEvent('hmrp-phone:client:open', src)
    end)
end

CreateThread(registerItem)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItem) end
end)
