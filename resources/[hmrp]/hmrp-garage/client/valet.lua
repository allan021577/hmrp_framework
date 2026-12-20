-- Valet: pick a road spot near the player, then mark the dropped-off vehicle.

RegisterNetEvent('hmrp-garage:client:notify', function(title, text, kind)
    if GetResourceState('hmrp-phone') == 'started' then
        exports['hmrp-phone']:Notify(title, text, 'garage')
    else
        HMRP.Functions.Notify(text, kind or 'info')
    end
end)

--- A road node between min and max metres away, with a free space on it
local function findSpot()
    local pos = GetEntityCoords(PlayerPedId())
    local min, max = Config.Valet.distance.min, Config.Valet.distance.max
    local fallback
    for n = 1, 60 do
        local ok, node, heading = GetNthClosestVehicleNodeWithHeading(pos.x, pos.y, pos.z, n, 1, 3.0, 0)
        if ok then
            local d = #(pos - node)
            if d > max then break end
            if not IsPositionOccupied(node.x, node.y, node.z, 3.0, false, true, false, false, false, 0, false) then
                if d >= min then return node, heading end
                fallback = fallback or { node, heading }
            end
        end
    end
    if fallback then return fallback[1], fallback[2] end
    return nil
end

RegisterNetEvent('hmrp-garage:client:valetSpot', function()
    local node, heading = findSpot()
    if not node then return TriggerServerEvent('hmrp-garage:server:valetSpot', false) end
    TriggerServerEvent('hmrp-garage:server:valetSpot', { x = node.x, y = node.y, z = node.z + 0.5, h = heading })
end)

RegisterNetEvent('hmrp-garage:client:valetArrived', function(netId, pos, plate)
    local blip = AddBlipForCoord(pos.x, pos.y, pos.z)
    SetBlipSprite(blip, 225)
    SetBlipColour(blip, 2)
    SetBlipScale(blip, 0.9)
    SetBlipRoute(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('Your vehicle (%s)'):format(plate))
    EndTextCommandSetBlipName(blip)

    -- remove the blip once you are in it, or after a while
    CreateThread(function()
        local ends = GetGameTimer() + Config.Valet.blipTime * 1000
        while GetGameTimer() < ends do
            Wait(500)
            if NetworkDoesNetworkIdExist(netId) then
                local veh = NetToVeh(netId)
                if veh ~= 0 then
                    if GetVehiclePedIsIn(PlayerPedId(), false) == veh then break end
                    SetBlipCoords(blip, GetEntityCoords(veh))
                end
            end
        end
        RemoveBlip(blip)
    end)
end)
