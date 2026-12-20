HMRP.Players = {}          -- [source] = Player
HMRP.Functions = {}
HMRP.ServerCallbacks = {}

math.randomseed(os.time())

---------------------------------------------------------------------------
-- Identifiers / permissions
---------------------------------------------------------------------------
function HMRP.Functions.GetIdentifier(src, idType)
    idType = idType or 'license'
    local id = GetPlayerIdentifierByType(src, idType)
    if id then return id end
    for _, v in ipairs(GetPlayerIdentifiers(src)) do
        if v:sub(1, #idType + 1) == idType .. ':' then return v end
    end
end

function HMRP.Functions.HasPermission(src, perm)
    if src == 0 then return true end
    return IsPlayerAceAllowed(src, Config.PermissionPrefix .. perm)
end

---------------------------------------------------------------------------
-- Player lookup
---------------------------------------------------------------------------
function HMRP.Functions.GetPlayer(src)
    return HMRP.Players[tonumber(src)]
end

function HMRP.Functions.GetPlayerByCitizenId(citizenid)
    for _, p in pairs(HMRP.Players) do
        if p.PlayerData.citizenid == citizenid then return p end
    end
end

function HMRP.Functions.GetPlayers()
    local list = {}
    for src in pairs(HMRP.Players) do list[#list + 1] = src end
    return list
end

function HMRP.Functions.GetPlayersByJob(jobName, onDutyOnly)
    local list = {}
    for src, p in pairs(HMRP.Players) do
        local job = p.PlayerData.job
        if job.name == jobName and (not onDutyOnly or job.onDuty) then
            list[#list + 1] = src
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Notifications
---------------------------------------------------------------------------
--- type: 'info' | 'success' | 'error' | 'warning'
function HMRP.Functions.Notify(src, text, nType, duration)
    TriggerClientEvent('hmrp:client:notify', src, text, nType or 'info', duration or 5000)
end

---------------------------------------------------------------------------
-- Callbacks (client -> server request/response)
---------------------------------------------------------------------------
function HMRP.Functions.CreateCallback(name, cb)
    HMRP.ServerCallbacks[name] = cb
end

RegisterNetEvent('hmrp:server:triggerCallback', function(name, requestId, ...)
    local src = source
    local cb = HMRP.ServerCallbacks[name]
    if not cb then
        print(('^3[hmrp] unknown callback "%s" requested by %s^7'):format(tostring(name), src))
        TriggerClientEvent('hmrp:client:callbackResponse', src, requestId)
        return
    end
    local ok, err = pcall(cb, src, function(...)
        TriggerClientEvent('hmrp:client:callbackResponse', src, requestId, ...)
    end, ...)
    if not ok then
        print(('^1[hmrp] callback "%s" errored: %s^7'):format(name, err))
        TriggerClientEvent('hmrp:client:callbackResponse', src, requestId)
    end
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
--- A light core object for other resources:
---   local HMRP = exports['hmrp-core']:GetCoreObject()
---   local Player = HMRP.Functions.GetPlayer(source)
exports('GetCoreObject', function()
    return { Functions = HMRP.Functions, Shared = HMRP.Shared, Config = HMRP.Config }
end)

exports('GetPlayer', function(src) return HMRP.Functions.GetPlayer(src) end)
exports('GetPlayerByCitizenId', function(cid) return HMRP.Functions.GetPlayerByCitizenId(cid) end)
exports('GetPlayers', function() return HMRP.Functions.GetPlayers() end)
exports('GetPlayersByJob', function(job, duty) return HMRP.Functions.GetPlayersByJob(job, duty) end)
exports('HasPermission', function(src, perm) return HMRP.Functions.HasPermission(src, perm) end)
exports('Notify', function(src, text, t, d) return HMRP.Functions.Notify(src, text, t, d) end)
exports('CreateCallback', function(name, cb) return HMRP.Functions.CreateCallback(name, cb) end)

-- Shortcut money exports (source based)
exports('GetMoney', function(src, account)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.Functions.GetMoney(account) or 0
end)
exports('AddMoney', function(src, account, amount, reason)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.Functions.AddMoney(account, amount, reason) or false
end)
exports('RemoveMoney', function(src, account, amount, reason)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.Functions.RemoveMoney(account, amount, reason) or false
end)
exports('SetJob', function(src, job, grade)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.Functions.SetJob(job, grade) or false
end)
exports('GetJobs', function() return Jobs end)
