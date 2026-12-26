-- hmrp-dispatch client: alert cards, map blips, responding, the recent alerts list.

local received = {}         -- [id] = alert
local order = {}            -- ids, newest last
local blips = {}            -- [id] = { blip, radius }
local muted = false
local listOpen = false

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

local function forUi(alert)
    local pos = GetEntityCoords(PlayerPedId())
    local c = vector3(alert.coords.x, alert.coords.y, alert.coords.z)
    return {
        id = alert.id, code = alert.code, title = alert.title, priority = alert.priority, message = alert.message,
        postal = alert.postal, street = (alert.suspect and alert.suspect.street) or StreetAt(c),
        distance = math.floor(#(pos - c)), time = alert.time, suspect = alert.suspect, fields = alert.fields,
        responders = alert.responders, subject = alert.subject,
    }
end

local function removeBlip(id)
    local b = blips[id]
    if not b then return end
    if b.blip and DoesBlipExist(b.blip) then RemoveBlip(b.blip) end
    if b.radius and DoesBlipExist(b.radius) then RemoveBlip(b.radius) end
    blips[id] = nil
end

local function addBlip(alert)
    local cfg = alert.blip or {}
    local c = alert.coords
    local b = {}
    b.blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b.blip, cfg.sprite or 161)
    SetBlipColour(b.blip, cfg.colour or 1)
    SetBlipScale(b.blip, cfg.scale or 1.0)
    SetBlipAsShortRange(b.blip, false)
    SetBlipHighDetail(b.blip, true)
    if alert.priority == 1 then SetBlipFlashes(b.blip, true) end
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('%s %s'):format(alert.code or '', alert.title or 'Dispatch'))
    EndTextCommandSetBlipName(b.blip)
    if (cfg.radius or 0) > 0 then
        b.radius = AddBlipForRadius(c.x, c.y, c.z, cfg.radius)
        SetBlipColour(b.radius, cfg.colour or 1)
        SetBlipAlpha(b.radius, 110)
    end
    blips[alert.id] = b

    -- fade out over its lifetime, then remove
    local life = (cfg.time or 180) * 1000
    local id = alert.id
    CreateThread(function()
        local started = GetGameTimer()
        while blips[id] == b do
            local left = 1.0 - (GetGameTimer() - started) / life
            if left <= 0 then break end
            if b.radius then SetBlipAlpha(b.radius, math.floor(110 * left)) end
            if left < 0.25 then SetBlipAlpha(b.blip, math.floor(255 * left * 4)) end
            Wait(1000)
        end
        if blips[id] == b then removeBlip(id) end
    end)
end

RegisterNetEvent('hmrp-dispatch:client:alert', function(alert)
    if type(alert) ~= 'table' or not alert.coords then return end
    received[alert.id] = alert
    order[#order + 1] = alert.id
    while #order > Config.History do
        local old = table.remove(order, 1)
        received[old] = nil
        removeBlip(old)
    end
    addBlip(alert)
    if not muted then
        SendNUIMessage({ action = 'alert', alert = forUi(alert), time = Config.AlertTime, max = Config.MaxOnScreen, key = Config.Keys.respond })
        if Config.Sound then
            if alert.priority == 1 then
                PlaySoundFrontend(-1, 'Lose_1st', 'GTAO_FM_Events_Soundset', false)
            else
                PlaySoundFrontend(-1, 'Event_Start_Text', 'GTAO_FM_Events_Soundset', false)
            end
        end
    end
end)

RegisterNetEvent('hmrp-dispatch:client:update', function(id, responders)
    if received[id] then received[id].responders = responders end
    SendNUIMessage({ action = 'update', id = id, responders = responders })
end)

local function respondTo(id)
    local alert = received[id]
    if not alert then return notify('That call is no longer active', 'error') end
    SetNewWaypoint(alert.coords.x, alert.coords.y)
    TriggerServerEvent('hmrp-dispatch:server:respond', id)
    notify(('Responding to %s %s%s'):format(alert.code or '', alert.title or '', alert.postal and (' - postal ' .. alert.postal) or ''), 'success')
end

local function newest()
    for i = #order, 1, -1 do
        if received[order[i]] then return order[i] end
    end
end

-- Respond to the newest alert
RegisterCommand('dispatchrespond', function()
    local id = newest()
    if id then respondTo(id) end
end, false)
RegisterKeyMapping('dispatchrespond', 'Dispatch: respond to newest call', 'keyboard', Config.Keys.respond)

-- Recent alerts list
local function openList()
    local pd = exports['hmrp-core']:GetPlayerData()
    if not pd or not pd.job or not pd.job.onDuty then return end
    CreateThread(function()
        local list = HMRP.Functions.AwaitCallback('hmrp-dispatch:server:history')
        if not list then return end
        local ui = {}
        for _, a in ipairs(list) do
            received[a.id] = received[a.id] or a
            ui[#ui + 1] = forUi(a)
        end
        if #ui == 0 then return notify('No recent calls', 'info') end
        listOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'list', alerts = ui, muted = muted })
    end)
end
RegisterCommand('dispatch', openList, false)
RegisterKeyMapping('dispatch', 'Dispatch: recent calls', 'keyboard', Config.Keys.list)

RegisterCommand('dispatchmute', function()
    muted = not muted
    notify(muted and 'Dispatch alerts muted (blips still show)' or 'Dispatch alerts on', 'info')
end, false)

RegisterNUICallback('close', function(_, cb)
    listOpen = false
    SetNuiFocus(false, false)
    cb('ok')
end)
RegisterNUICallback('respond', function(d, cb) respondTo(tonumber(d.id)) cb('ok') end)
RegisterNUICallback('waypoint', function(d, cb)
    local a = received[tonumber(d.id)]
    if a then SetNewWaypoint(a.coords.x, a.coords.y) notify('Waypoint set', 'success') end
    cb('ok')
end)
RegisterNUICallback('mute', function(_, cb)
    muted = not muted
    cb({ muted = muted })
end)

-- Going off duty clears your alerts and blips
CreateThread(function()
    local wasOn = false
    while true do
        local pd = exports['hmrp-core']:GetPlayerData()
        local on = pd and pd.job and pd.job.onDuty or false
        if wasOn and not on then
            for id in pairs(blips) do removeBlip(id) end
            received, order = {}, {}
            SendNUIMessage({ action = 'clear' })
            if listOpen then listOpen = false SetNuiFocus(false, false) end
        end
        wasOn = on
        Wait(2000)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(blips) do removeBlip(id) end
    if listOpen then SetNuiFocus(false, false) end
end)
