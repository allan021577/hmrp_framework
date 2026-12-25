-- Nearest postal, /postal waypoints and the postal map (F5)

local current, currentDist = nil, nil
local target = nil              -- { code, x, y } of a /postal waypoint
local mapOpen = false

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

CreateThread(function()
    while true do
        local c = GetEntityCoords(PlayerPedId())
        current, currentDist = NearestPostal(c.x, c.y)
        if target then
            if not IsWaypointActive() then
                target = nil                                    -- cleared on the pause map
            elseif #(vector2(c.x, c.y) - vector2(target.x, target.y)) <= Config.ArriveDistance then
                SetWaypointOff()
                notify(('You arrived at postal %s'):format(target.code), 'success')
                target = nil
            end
        end
        Wait(Config.UpdateInterval)
    end
end)

--- Sets the GPS to a postal; returns true on success
local function routeTo(code)
    local p = PostalByCode(code)
    if not p then notify(('Postal %s does not exist'):format(tostring(code)), 'error') return false end
    SetNewWaypoint(p.x, p.y)
    target = p
    local c = GetEntityCoords(PlayerPedId())
    notify(('Waypoint set to postal %s (%s)'):format(p.code, FormatDistance(#(vector2(c.x, c.y) - vector2(p.x, p.y)))), 'success')
    return true
end

RegisterCommand('postal', function(_, args)
    if args[1] then return routeTo(args[1]) end
    if IsWaypointActive() then
        SetWaypointOff(); target = nil
        notify('Waypoint cleared')
    else
        notify(current and ('You are at postal %s. Use /postal [code] to set a waypoint'):format(current) or 'No postal nearby')
    end
end, false)
TriggerEvent('chat:addSuggestion', '/postal', 'Set a waypoint to a postal (no code: clear the waypoint)', {
    { name = 'code', help = 'Postal code, e.g. 245' },
})

---------------------------------------------------------------------------
-- Postal map
---------------------------------------------------------------------------
local function waypointCoords()
    if not IsWaypointActive() then return nil end
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return nil end
    local w = GetBlipInfoIdCoord(blip)
    return { x = w.x, y = w.y }
end

local function position()
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    return {
        x = c.x, y = c.y, heading = GetEntityHeading(ped),
        postal = current, dist = currentDist and FormatDistance(currentDist) or nil,
        zone = GetLabelText(GetNameOfZone(c.x, c.y, c.z)),
        waypoint = waypointCoords(),
    }
end

local function closeMap()
    if not mapOpen then return end
    mapOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function openMap()
    if mapOpen then return closeMap() end
    if IsPauseMenuActive() then return end
    mapOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', data = { me = position(), units = Config.Units, server = Config.ServerName } })
    CreateThread(function()
        while mapOpen do
            Wait(150)
            if mapOpen then SendNUIMessage({ action = 'pos', data = position() }) end
        end
    end)
end

RegisterCommand('postalmap', openMap, false)
RegisterKeyMapping('postalmap', 'Open postal map', 'keyboard', Config.MapKey)
TriggerEvent('chat:addSuggestion', '/postalmap', 'Open the postal map')

RegisterNUICallback('close', function(_, cb) cb('ok') closeMap() end)
RegisterNUICallback('route', function(d, cb)
    local ok = routeTo(d and d.code)
    cb({ ok = ok })
end)
RegisterNUICallback('clear', function(_, cb)
    SetWaypointOff(); target = nil
    cb('ok')
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and mapOpen then SetNuiFocus(false, false) end
end)

---------------------------------------------------------------------------
-- Exports
--   exports['hmrp-postals']:GetPostal()                -> code, distance (where you stand)
--   exports['hmrp-postals']:GetNearestPostal(coords)   -> code, distance
--   exports['hmrp-postals']:SetPostalWaypoint(code)    -> true / false
---------------------------------------------------------------------------
exports('GetPostal', function() return current, currentDist end)
exports('GetNearestPostal', function(coords)
    if not coords then return nil end
    return NearestPostal(coords.x, coords.y)
end)
exports('SetPostalWaypoint', function(code) return routeTo(code) end)
