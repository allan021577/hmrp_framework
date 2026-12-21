HMRP.Functions = {}
HMRP.PlayerData = {}
HMRP.IsLoggedIn = false

---------------------------------------------------------------------------
-- Callbacks
---------------------------------------------------------------------------
local pending, requestId = {}, 0

function HMRP.Functions.TriggerCallback(name, cb, ...)
    requestId = requestId + 1
    pending[requestId] = cb
    TriggerServerEvent('hmrp:server:triggerCallback', name, requestId, ...)
end

--- Blocking version: local ok, msg = HMRP.Functions.AwaitCallback('name', args...)
function HMRP.Functions.AwaitCallback(name, ...)
    local p = promise.new()
    HMRP.Functions.TriggerCallback(name, function(...)
        p:resolve(table.pack(...))
    end, ...)
    local res = Citizen.Await(p)
    return table.unpack(res, 1, res.n)
end

RegisterNetEvent('hmrp:client:callbackResponse', function(id, ...)
    local cb = pending[id]
    if cb then
        pending[id] = nil
        cb(...)
    end
end)

---------------------------------------------------------------------------
-- Player data
---------------------------------------------------------------------------
function HMRP.Functions.GetPlayerData()
    return HMRP.PlayerData
end

RegisterNetEvent('hmrp:client:setPlayerData', function(data)
    HMRP.PlayerData = data
    TriggerEvent('hmrp:client:onPlayerDataUpdate', data)
end)

---------------------------------------------------------------------------
-- Notifications
---------------------------------------------------------------------------
--- Notify('Text', 'success', 5000), or a table for hmrp-ui: { title, description, type, icon, duration }
function HMRP.Functions.Notify(text, nType, duration)
    if GetResourceState('hmrp-ui') == 'started' then
        return exports['hmrp-ui']:Notify(text, nType or 'info', duration)
    end
    if type(text) == 'table' then text = text.description or text.title or '' end
    SendNUIMessage({ action = 'notify', text = tostring(text), type = nType or 'info', duration = duration or 5000 })
end

RegisterNetEvent('hmrp:client:notify', function(text, nType, duration)
    HMRP.Functions.Notify(text, nType, duration)
end)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
function HMRP.Functions.LoadModel(model)
    if type(model) == 'string' then model = joaat(model) end
    if not IsModelInCdimage(model) then return false end
    RequestModel(model)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(model) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return model
end

function HMRP.Functions.LoadAnimDict(dict)
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > timeout then return false end
        Wait(10)
    end
    return true
end

function HMRP.Functions.GetClosestPlayer(maxDistance)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local closest, closestDist = nil, maxDistance or 3.0
    for _, pid in ipairs(GetActivePlayers()) do
        if pid ~= PlayerId() then
            local dist = #(GetEntityCoords(GetPlayerPed(pid)) - coords)
            if dist < closestDist then closest, closestDist = pid, dist end
        end
    end
    if closest then return GetPlayerServerId(closest), closestDist end
end

function HMRP.Functions.DrawText3D(coords, text)
    local onScreen, x, y = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

--- Optional integration with hmrp-target (works whatever the start order)
function HMRP.Functions.WhenTargetReady(fn)
    CreateThread(function()
        while GetResourceState('hmrp-target') ~= 'started' do Wait(500) end
        fn(exports['hmrp-target'])
    end)
end

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GetCoreObject', function()
    return { Functions = HMRP.Functions, Shared = HMRP.Shared, Config = HMRP.Config }
end)
exports('GetPlayerData', function() return HMRP.PlayerData end)
exports('IsLoggedIn', function() return HMRP.IsLoggedIn end)
exports('Notify', function(text, t, d) HMRP.Functions.Notify(text, t, d) end)
exports('TriggerCallback', function(name, cb, ...) HMRP.Functions.TriggerCallback(name, cb, ...) end)
exports('HasJob', function(name, minGrade, requireDuty)
    local job = HMRP.PlayerData.job
    if not job then return false end
    if type(name) == 'table' then
        local g = name[job.name]
        if g == nil then return false end
        return job.grade >= (g or 0) and (not requireDuty or job.onDuty)
    end
    return job.name == name and job.grade >= (minGrade or 0) and (not requireDuty or job.onDuty)
end)
