-- Door lock server: owns every door's state, checks who may open what, saves doors made in game.

local Inv = exports['hmrp-inventory']
local Doors = {}          -- id -> door (full, with passcode)
local order = {}          -- ids in the order they were added
local autoTimers = {}     -- id -> token, to cancel an old auto lock
local lastUse, picking, codeFails = {}, {}, {}

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

---------------------------------------------------------------------------
-- Database
---------------------------------------------------------------------------
CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_doors` (
            `id` VARCHAR(64) NOT NULL,
            `data` LONGTEXT NOT NULL,
            `locked` TINYINT(1) NOT NULL DEFAULT 1,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end)

---------------------------------------------------------------------------
-- Cleaning door data (config, database, other scripts and the admin menu all go through here)
---------------------------------------------------------------------------
local DIFFS = { easy = true, medium = true, hard = true }

local function str(v, max) return type(v) == 'string' and v ~= '' and v:sub(1, max or 64) or nil end
local function num(v, lo, hi, def)
    v = tonumber(v)
    if not v or v ~= v then return def end
    return math.max(lo, math.min(hi, v))
end

local function gradeMap(t)
    if type(t) == 'string' then t = { [t] = 0 } end
    if type(t) ~= 'table' then return nil end
    local out, any = {}, false
    for k, v in pairs(t) do
        if type(k) == 'number' then k, v = v, 0 end
        if type(k) == 'string' and k ~= '' then out[k:sub(1, 32)] = math.floor(num(v, 0, 100, 0)) any = true end
    end
    return any and out or nil
end

local function list(t, max)
    if type(t) == 'string' then t = { t } end
    if type(t) ~= 'table' then return nil end
    local out = {}
    for _, v in pairs(t) do
        v = str(v, 64)
        if v and #out < (max or 50) then out[#out + 1] = v end
    end
    return #out > 0 and out or nil
end

local function vec(c)
    if type(c) ~= 'table' and type(c) ~= 'vector3' and type(c) ~= 'vector4' then return nil end
    local x, y, z = tonumber(c.x or c[1]), tonumber(c.y or c[2]), tonumber(c.z or c[3])
    if not x or not y or not z then return nil end
    return vector3(x + 0.0, y + 0.0, z + 0.0)
end

local function cleanDoor(d, id)
    if type(d) ~= 'table' then return nil, 'Bad door data' end
    local door = {
        id = id or str(d.id),
        label = str(d.label) or 'Door',
        doors = {},
        locked = d.locked ~= false,
        distance = num(d.distance, 1.0, 30.0, Config.DefaultDistance),
        autoLock = math.floor(num(d.autoLock, 0, 3600, 0)),
        jobs = gradeMap(d.jobs),
        jobTypes = gradeMap(d.jobTypes),
        onDuty = d.onDuty == true,
        items = list(d.items, 10),
        removeItem = d.removeItem == true,
        citizenids = list(d.citizenids, 100),
        passcode = str(tostring(d.passcode or ''), 16),
        lockpick = d.lockpick == true,
        lockpickDifficulty = nil,
        gate = d.gate == true,
        hidePrompt = d.hidePrompt == true,
    }
    if not door.id then return nil, 'Door has no id' end
    if type(d.lockpickDifficulty) == 'string' and DIFFS[d.lockpickDifficulty] then
        door.lockpickDifficulty = { d.lockpickDifficulty }
    elseif type(d.lockpickDifficulty) == 'table' then
        local l = {}
        for _, v in ipairs(d.lockpickDifficulty) do if DIFFS[v] and #l < 6 then l[#l + 1] = v end end
        door.lockpickDifficulty = #l > 0 and l or nil
    end
    for _, part in ipairs(type(d.doors) == 'table' and d.doors or {}) do
        local coords = vec(part.coords)
        local model = type(part.model) == 'string' and GetHashKey(part.model) or tonumber(part.model)
        if coords and model and #door.doors < 2 then
            door.doors[#door.doors + 1] = { model = model, coords = coords }
        end
    end
    if #door.doors == 0 then return nil, 'Door has no door objects' end
    local c = vector3(0, 0, 0)
    for _, p in ipairs(door.doors) do c = c + p.coords end
    door.center = c / #door.doors
    return door
end

-- What players are sent: no passcode, no citizen ids
local function publicDoor(d)
    return {
        id = d.id, label = d.label, doors = d.doors, center = d.center, locked = d.locked, distance = d.distance,
        jobs = d.jobs, jobTypes = d.jobTypes, onDuty = d.onDuty, items = d.items, hasCode = d.passcode ~= nil,
        lockpick = d.lockpick, gate = d.gate, hidePrompt = d.hidePrompt, autoLock = d.autoLock,
    }
end

-- Saved form for the database: plain tables only
local function storedDoor(d)
    local parts = {}
    for i, p in ipairs(d.doors) do parts[i] = { model = p.model, coords = { x = p.coords.x, y = p.coords.y, z = p.coords.z } } end
    return {
        label = d.label, doors = parts, locked = d.locked, distance = d.distance, autoLock = d.autoLock,
        jobs = d.jobs, jobTypes = d.jobTypes, onDuty = d.onDuty, items = d.items, removeItem = d.removeItem,
        citizenids = d.citizenids, passcode = d.passcode, lockpick = d.lockpick,
        lockpickDifficulty = d.lockpickDifficulty, gate = d.gate, hidePrompt = d.hidePrompt,
    }
end

---------------------------------------------------------------------------
-- Access sent to each player: admin flag and the doors their character id opens
---------------------------------------------------------------------------
local function accessFor(src)
    local p = HMRP.Functions.GetPlayer(src)
    local cid = p and p.PlayerData.citizenid
    local out = { admin = Config.AdminAccess and HMRP.Functions.HasPermission(src, Config.AdminPermission) or false, cids = {} }
    if cid then
        for id, d in pairs(Doors) do
            if d.citizenids then
                for _, c in ipairs(d.citizenids) do if c == cid then out.cids[id] = true break end end
            end
        end
    end
    return out
end

local function sendAccess(src)
    if src then return TriggerClientEvent('hmrp-doorlock:client:access', src, accessFor(src)) end
    for _, s in ipairs(HMRP.Functions.GetPlayers()) do TriggerClientEvent('hmrp-doorlock:client:access', s, accessFor(s)) end
end

AddEventHandler('hmrp:server:playerLoaded', function(player)
    local src = player.PlayerData.source
    SetTimeout(1000, function() sendAccess(src) end)
end)

---------------------------------------------------------------------------
-- Adding, removing and changing doors
---------------------------------------------------------------------------
local function addDoor(d, origin)
    d.origin = origin
    if not Doors[d.id] then order[#order + 1] = d.id end
    Doors[d.id] = d
    TriggerClientEvent('hmrp-doorlock:client:add', -1, publicDoor(d))
    if d.citizenids then sendAccess() end
    return d
end

local function removeDoor(id)
    local d = Doors[id]
    if not d then return false end
    Doors[id] = nil
    autoTimers[id] = nil
    for i, v in ipairs(order) do if v == id then table.remove(order, i) break end end
    TriggerClientEvent('hmrp-doorlock:client:remove', -1, id)
    return true
end

local function setLocked(id, locked, src)
    local d = Doors[id]
    if not d then return false end
    locked = locked == true
    d.locked = locked
    TriggerClientEvent('hmrp-doorlock:client:state', -1, id, locked, src)
    if d.origin == 'db' then
        MySQL.update('UPDATE hmrp_doors SET locked = ? WHERE id = ?', { locked and 1 or 0, id })
    end
    local token = {}
    autoTimers[id] = token
    if not locked and d.autoLock > 0 then
        SetTimeout(d.autoLock * 1000, function()
            if autoTimers[id] == token and Doors[id] and not Doors[id].locked then setLocked(id, true) end
        end)
    end
    TriggerEvent('hmrp-doorlock:server:stateChanged', id, locked, src)
    return true
end

-- Load config doors, then saved ones
CreateThread(function()
    for _, raw in ipairs(Config.Doors) do
        local d, err = cleanDoor(raw)
        if d then addDoor(d, 'config') else print(('^3[hmrp-doorlock] skipped a config door (%s): %s^7'):format(tostring(raw.id), err)) end
    end
    while not MySQL do Wait(100) end
    Wait(500)
    local rows = MySQL.query.await('SELECT id, data, locked FROM hmrp_doors') or {}
    for _, row in ipairs(rows) do
        local ok, data = pcall(json.decode, row.data)
        local d = ok and cleanDoor(data or {}, row.id)
        if d then
            d.locked = row.locked == 1 or row.locked == true
            addDoor(d, 'db')
        else
            print(('^3[hmrp-doorlock] could not load saved door %s^7'):format(row.id))
        end
    end
    print(('[hmrp-doorlock] %d doors loaded'):format(#order))
    sendAccess()
end)

---------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------
local function near(src, d, extra)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    return #(GetEntityCoords(ped) - d.center) <= d.distance + (extra or 3.0)
end

--- Returns true when the player may open the door, and the item name if an item is what let them.
local function hasAccess(src, d)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return false end
    if Config.AdminAccess and HMRP.Functions.HasPermission(src, Config.AdminPermission) then return true end
    local job = p.PlayerData.job or {}
    local dutyOk = not d.onDuty or job.onDuty
    if dutyOk then
        if d.jobs and d.jobs[job.name] and (job.grade or 0) >= d.jobs[job.name] then return true end
        if d.jobTypes and d.jobTypes[job.type] and (job.grade or 0) >= d.jobTypes[job.type] then return true end
    end
    if d.citizenids then
        for _, c in ipairs(d.citizenids) do if c == p.PlayerData.citizenid then return true end end
    end
    if d.items then
        for _, name in ipairs(d.items) do
            if Inv:HasItem(src, name, 1) then return true, name end
        end
    end
    return false
end

local function throttle(src)
    local now = GetGameTimer()
    if lastUse[src] and now - lastUse[src] < 600 then return true end
    lastUse[src] = now
    return false
end

---------------------------------------------------------------------------
-- Players using doors
---------------------------------------------------------------------------
HMRP.Functions.CreateCallback('hmrp-doorlock:server:getDoors', function(src, cb)
    local out = {}
    for _, id in ipairs(order) do out[#out + 1] = publicDoor(Doors[id]) end
    cb(out, accessFor(src))
end)

--- method: 'access' (job, item, citizen id) or 'code' (keypad)
HMRP.Functions.CreateCallback('hmrp-doorlock:server:use', function(src, cb, id, method, code, wantLocked)
    local d = Doors[id]
    if not d then return cb(false, 'This door no longer exists') end
    if throttle(src) then return cb(false) end
    if not near(src, d) then return cb(false, 'You are too far from the door') end
    local target = not d.locked
    if type(wantLocked) == 'boolean' then target = wantLocked end

    if method == 'code' then
        if not d.passcode then return cb(false, 'This door has no keypad') end
        local key = src .. ':' .. id
        local f = codeFails[key]
        if f and f.lockedUntil and os.time() < f.lockedUntil then
            return cb(false, ('The keypad is locked for %d seconds'):format(f.lockedUntil - os.time()))
        end
        if tostring(code or '') ~= d.passcode then
            f = f or { n = 0 }
            f.n = f.n + 1
            if f.n >= Config.Passcode.attempts then f.n, f.lockedUntil = 0, os.time() + Config.Passcode.lockout end
            codeFails[key] = f
            return cb(false, 'Wrong code')
        end
        codeFails[key] = nil
        setLocked(id, target, src)
        return cb(true, target)
    end

    local ok, item = hasAccess(src, d)
    if not ok then return cb(false, 'You can\'t open this door') end
    if item and d.removeItem then Inv:RemoveItem(src, item, 1) end
    setLocked(id, target, src)
    cb(true, target)
end)

---------------------------------------------------------------------------
-- Lockpicking
---------------------------------------------------------------------------
local function alertPolice(d, src)
    if math.random(100) > Config.Lockpick.alertChance then return end
    for _, s in ipairs(HMRP.Functions.GetPlayers()) do
        local p = HMRP.Functions.GetPlayer(s)
        local job = p and p.PlayerData.job
        if s ~= src and job and Config.Lockpick.alertJobs[job.name] and job.onDuty then
            TriggerClientEvent('hmrp-doorlock:client:alert', s, d.label, d.center)
        end
    end
end

HMRP.Functions.CreateCallback('hmrp-doorlock:server:lockpickStart', function(src, cb, id)
    local d = Doors[id]
    if not d or not d.lockpick then return cb(false, 'This lock can\'t be picked') end
    if not d.locked then return cb(false, 'It is already open') end
    if not near(src, d) then return cb(false, 'You are too far from the door') end
    if not Inv:HasItem(src, Config.Lockpick.item, 1) then return cb(false, 'You need a lockpick') end
    picking[src] = { id = id, started = GetGameTimer() }
    cb(true, d.lockpickDifficulty or Config.Lockpick.difficulty, Config.Lockpick.keys)
end)

RegisterNetEvent('hmrp-doorlock:server:lockpickFinish', function(id, success)
    local src = source
    local p = picking[src]
    picking[src] = nil
    local d = Doors[id]
    if not p or p.id ~= id or not d or not d.locked then return end
    if GetGameTimer() - p.started < 1000 then return end
    if not near(src, d) or not Inv:HasItem(src, Config.Lockpick.item, 1) then return end
    alertPolice(d, src)
    if success == true then
        setLocked(id, false, src)
        notify(src, 'The lock gives way', 'success')
    elseif math.random(100) <= Config.Lockpick.breakChance then
        Inv:RemoveItem(src, Config.Lockpick.item, 1)
        notify(src, 'Your lockpick broke', 'error')
    else
        notify(src, 'You failed to pick the lock', 'error')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    lastUse[src], picking[src] = nil, nil
end)

---------------------------------------------------------------------------
-- Admin: /doorlock
---------------------------------------------------------------------------
local function isAdmin(src) return HMRP.Functions.HasPermission(src, Config.AdminPermission) end

HMRP.Functions.AddCommand('doorlock', 'Create, edit and delete doors', {}, Config.AdminPermission, function(src)
    if src == 0 then return print('Use /doorlock in game') end
    TriggerClientEvent('hmrp-doorlock:client:admin', src)
end)

HMRP.Functions.CreateCallback('hmrp-doorlock:server:adminDoors', function(src, cb)
    if not isAdmin(src) then return cb(nil) end
    local out = {}
    for _, id in ipairs(order) do
        local d = Doors[id]
        local s = storedDoor(d)
        s.id, s.center, s.origin = d.id, d.center, d.origin
        out[#out + 1] = s
    end
    cb(out)
end)

HMRP.Functions.CreateCallback('hmrp-doorlock:server:adminSave', function(src, cb, data, editId)
    if not isAdmin(src) or type(data) ~= 'table' then return cb(false, 'Not allowed') end
    if editId and (not Doors[editId] or Doors[editId].origin ~= 'db') then
        return cb(false, 'Only doors made in game can be edited here. Change config doors in hmrp-doorlock/shared/config.lua')
    end
    local id = editId or ('door_%d_%d'):format(os.time(), math.random(1000, 9999))
    local d, err = cleanDoor(data, id)
    if not d then return cb(false, err) end
    MySQL.query.await('INSERT INTO hmrp_doors (id, data, locked) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data), locked = VALUES(locked)',
        { id, json.encode(storedDoor(d)), d.locked and 1 or 0 })
    if editId then removeDoor(editId) end
    addDoor(d, 'db')
    sendAccess()
    print(('[hmrp-doorlock] %s %s door %s (%s)'):format(GetPlayerName(src), editId and 'edited' or 'created', id, d.label))
    cb(true, id)
end)

HMRP.Functions.CreateCallback('hmrp-doorlock:server:adminDelete', function(src, cb, id)
    if not isAdmin(src) then return cb(false, 'Not allowed') end
    local d = Doors[id]
    if not d then return cb(false, 'No such door') end
    if d.origin ~= 'db' then return cb(false, 'This door comes from the config file or another script') end
    MySQL.query.await('DELETE FROM hmrp_doors WHERE id = ?', { id })
    removeDoor(id)
    print(('[hmrp-doorlock] %s deleted door %s (%s)'):format(GetPlayerName(src), id, d.label))
    cb(true)
end)

HMRP.Functions.CreateCallback('hmrp-doorlock:server:adminToggle', function(src, cb, id)
    if not isAdmin(src) or not Doors[id] then return cb(false) end
    setLocked(id, not Doors[id].locked, src)
    cb(true, Doors[id].locked)
end)

---------------------------------------------------------------------------
-- Exports for other scripts
---------------------------------------------------------------------------
--- exports['hmrp-doorlock']:SetDoorState('mrpd_front', true)
exports('SetDoorState', function(id, locked) return setLocked(id, locked) end)
exports('GetDoorState', function(id) return Doors[id] and Doors[id].locked end)
exports('GetDoor', function(id)
    local d = Doors[id]
    return d and publicDoor(d)
end)
exports('GetDoors', function()
    local out = {}
    for _, id in ipairs(order) do out[#out + 1] = publicDoor(Doors[id]) end
    return out
end)
exports('HasDoorAccess', function(src, id) return Doors[id] and (hasAccess(src, Doors[id])) or false end)

--- Add a door from another script (not saved; removed when that script stops). Same fields as Config.Doors.
exports('AddDoor', function(data)
    local d, err = cleanDoor(data)
    if not d then return false, err end
    if Doors[d.id] and Doors[d.id].origin ~= (GetInvokingResource() or 'script') then return false, 'A door with this id exists' end
    addDoor(d, GetInvokingResource() or 'script')
    return d.id
end)

exports('RemoveDoor', function(id)
    local d = Doors[id]
    if not d or d.origin == 'config' or d.origin == 'db' then return false end
    return removeDoor(id)
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then return end
    for _, id in ipairs({ table.unpack(order) }) do
        if Doors[id] and Doors[id].origin == res then removeDoor(id) end
    end
end)
