-- Opening the phone, NUI bridge, animations, messages and notifications.

PhoneOpen = false
local initialized = false
local typing = false
local phoneProp = nil
local alertBlips = {}

local function nui(action, data)
    SendNUIMessage({ action = action, data = data })
end
PhoneNui = nui

local function loggedIn() return exports['hmrp-core']:IsLoggedIn() end

local function hasPhone()
    if not Config.RequireItem then return true end
    if GetResourceState('hmrp-inventory') ~= 'started' then return true end
    return exports['hmrp-inventory']:HasItem(Config.Item)
end
HasPhoneItem = hasPhone

local function gameTime()
    return ('%02d:%02d'):format(GetClockHours(), GetClockMinutes())
end

---------------------------------------------------------------------------
-- Animation
---------------------------------------------------------------------------
local ANIM = {
    text = { dict = 'cellphone@', name = 'cellphone_text_read_base' },
    call = { dict = 'cellphone@', name = 'cellphone_call_listen_base' },
}

local function loadDict(dict)
    RequestAnimDict(dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
    return HasAnimDictLoaded(dict)
end

local function removeProp()
    if phoneProp and DoesEntityExist(phoneProp) then DeleteEntity(phoneProp) end
    phoneProp = nil
end

local function attachProp()
    if phoneProp and DoesEntityExist(phoneProp) then return end
    local model = `prop_npc_phone_02`
    RequestModel(model)
    local t = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    if not HasModelLoaded(model) then return end
    local ped = PlayerPedId()
    phoneProp = CreateObject(model, GetEntityCoords(ped), true, true, false)
    AttachEntityToEntity(phoneProp, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(model)
end

--- kind: 'text' | 'call' | nil (stop)
function PhoneAnim(kind)
    if not Config.Animation then return end
    local ped = PlayerPedId()
    if not kind then
        StopAnimTask(ped, ANIM.text.dict, ANIM.text.name, 2.0)
        StopAnimTask(ped, ANIM.call.dict, ANIM.call.name, 2.0)
        removeProp()
        return
    end
    if IsPedInAnyVehicle(ped, false) or IsPedSwimming(ped) or IsPedRagdoll(ped) then return end
    local a = ANIM[kind]
    if not loadDict(a.dict) then return end
    attachProp()
    TaskPlayAnim(ped, a.dict, a.name, 3.0, 3.0, -1, 49, 0, false, false, false)
end

---------------------------------------------------------------------------
-- Open / close
---------------------------------------------------------------------------
local function init()
    local data = HMRP.Functions.AwaitCallback('hmrp-phone:server:init')
    if not data then return false end
    initialized = true
    nui('init', data)
    return true
end

function ClosePhone()
    if not PhoneOpen then return end
    PhoneOpen = false
    typing = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    nui('close')
    if InCall() then PhoneAnim('call') else PhoneAnim(nil) end
end

function OpenPhone()
    if PhoneOpen or not loggedIn() then return end
    if exports['hmrp-core']:IsDead() or IsPauseMenuActive() then return end
    if GetResourceState('hmrp-inventory') == 'started' and exports['hmrp-inventory']:IsOpen() then return end
    if not hasPhone() then
        return HMRP.Functions.Notify("You don't have a phone", 'error')
    end
    if not initialized and not init() then return end
    PhoneOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    nui('open', { time = gameTime() })
    PhoneAnim(InCall() and 'call' or 'text')

    CreateThread(function()
        local nextCheck = 0
        while PhoneOpen do
            -- keep walking possible but block looking around, shooting and the pause menu
            if typing then
                DisableAllControlActions(0)
            else
                for _, c in ipairs({ 1, 2, 24, 25, 37, 44, 45, 140, 141, 142, 143, 199, 200, 257, 263, 264, 106 }) do
                    DisableControlAction(0, c, true)
                end
            end
            if GetGameTimer() > nextCheck then
                nextCheck = GetGameTimer() + 2000
                nui('time', gameTime())
                if not hasPhone() or exports['hmrp-core']:IsDead() then ClosePhone() end
            end
            Wait(0)
        end
    end)
end

function TogglePhone()
    if PhoneOpen then ClosePhone() else OpenPhone() end
end

RegisterCommand('phone', TogglePhone, false)
RegisterKeyMapping('phone', 'Open phone', 'keyboard', Config.OpenKey)

RegisterNetEvent('hmrp-phone:client:open', function()
    if not PhoneOpen then OpenPhone() end
end)

---------------------------------------------------------------------------
-- NUI bridge
---------------------------------------------------------------------------
-- Generic request: the NUI asks for a server callback by name. Only our own
-- callbacks, hmrp-banking's mobile ones and hmrp-garage's phone ones are allowed.
local ALLOWED = {
    ['hmrp-banking:server:mobile'] = true,
    ['hmrp-banking:server:mobileAction'] = true,
}

RegisterNUICallback('request', function(data, cb)
    local name = data and data.name
    if type(name) ~= 'string' or not (name:find('^hmrp%-phone:server:') or name:find('^hmrp%-garage:server:phone') or ALLOWED[name]) then return cb({ false, 'Not allowed' }) end
    CreateThread(function()
        local res = table.pack(HMRP.Functions.AwaitCallback(name, table.unpack(data.args or {})))
        local out = {}
        for i = 1, res.n do out[i] = res[i] == nil and false or res[i] end
        cb(out)
    end)
end)

RegisterNUICallback('close', function(_, cb) ClosePhone() cb('ok') end)

RegisterNUICallback('typing', function(state, cb)
    typing = state == true
    cb('ok')
end)

RegisterNUICallback('waypoint', function(d, cb)
    local x, y = tonumber(d and d.x), tonumber(d and d.y)
    if x and y then
        SetNewWaypoint(x, y)
        HMRP.Functions.Notify('GPS set', 'success')
    end
    cb('ok')
end)

RegisterNUICallback('shareNumber', function(_, cb)
    local player, dist = GetClosestPlayer()
    if player and dist <= 3.0 then
        TriggerServerEvent('hmrp-phone:server:shareNumber', GetPlayerServerId(player))
    else
        HMRP.Functions.Notify('Nobody close enough', 'error')
    end
    cb('ok')
end)

function GetClosestPlayer()
    local me = PlayerPedId()
    local myPos = GetEntityCoords(me)
    local best, bestDist
    for _, pl in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(pl)
        if ped ~= me then
            local d = #(GetEntityCoords(ped) - myPos)
            if not bestDist or d < bestDist then best, bestDist = pl, d end
        end
    end
    return best, bestDist or 999.0
end

---------------------------------------------------------------------------
-- Live events from the server
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-phone:client:message', function(msg)
    nui('message', msg)
end)

RegisterNetEvent('hmrp-phone:client:newPost', function(post)
    nui('newPost', post)
end)

RegisterNetEvent('hmrp-phone:client:postDeleted', function(id)
    nui('postDeleted', id)
end)

RegisterNetEvent('hmrp-phone:client:contactShared', function(contact)
    nui('contactShared', contact)
end)

local function addAlertBlip(alert)
    if not alert.coords then return end
    local blip = AddBlipForCoord(alert.coords.x, alert.coords.y, alert.coords.z)
    SetBlipSprite(blip, 280)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 0.9)
    SetBlipFlashes(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('Request #%d'):format(alert.id))
    EndTextCommandSetBlipName(blip)
    alertBlips[#alertBlips + 1] = blip
    SetTimeout(120000, function()
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end)
end

RegisterNetEvent('hmrp-phone:client:serviceAlert', function(alert)
    nui('serviceAlert', alert)
    addAlertBlip(alert)
    PlaySoundFrontend(-1, 'Event_Start_Text', 'GTAO_FM_Events_Soundset', true)
end)

RegisterNetEvent('hmrp-phone:client:serviceUpdate', function(alert)
    nui('serviceUpdate', alert)
end)

---------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------
local function reset()
    ClosePhone()
    EndCallLocal()
    initialized = false
    for _, b in ipairs(alertBlips) do if DoesBlipExist(b) then RemoveBlip(b) end end
    alertBlips = {}
    nui('reset')
end

AddEventHandler('hmrp:client:playerLoaded', function()
    CreateThread(init)
end)
AddEventHandler('hmrp:client:onLogout', reset)
AddEventHandler('hmrp:client:playerUnloaded', reset)
AddEventHandler('hmrp:client:onDeath', function()
    ClosePhone()
    if InCall() then TriggerServerEvent('hmrp-phone:server:dropCall') end
end)

-- resource restarted while playing
CreateThread(function()
    Wait(1000)
    if loggedIn() then init() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if PhoneOpen then SetNuiFocus(false, false) SetNuiFocusKeepInput(false) end
    removeProp()
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('OpenPhone', function() CreateThread(OpenPhone) end)
exports('ClosePhone', ClosePhone)
exports('IsOpen', function() return PhoneOpen end)
--- In-phone notification banner: exports['hmrp-phone']:Notify('Garage', 'Your car is ready')
exports('Notify', function(title, text, icon)
    nui('notify', { title = tostring(title or ''), text = tostring(text or ''), icon = icon })
end)
