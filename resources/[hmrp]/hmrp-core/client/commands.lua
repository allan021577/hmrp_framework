RegisterNetEvent('hmrp:client:spawnVehicle', function(model)
    local hash = HMRP.Functions.LoadModel(model)
    if not hash or not IsModelAVehicle(hash) then
        return HMRP.Functions.Notify('Invalid vehicle model: ' .. tostring(model), 'error')
    end
    local ped = PlayerPedId()
    local current = GetVehiclePedIsIn(ped, false)
    if current ~= 0 then DeleteEntity(current) end
    local c = GetEntityCoords(ped)
    local veh = CreateVehicle(hash, c.x, c.y, c.z, GetEntityHeading(ped), true, false)
    SetModelAsNoLongerNeeded(hash)
    SetVehicleOnGroundProperly(veh)
    SetVehicleNumberPlateText(veh, 'HM' .. HMRP.Shared.RandomInt(4))
    SetVehicleEngineOn(veh, true, true, false)
    SetVehRadioStation(veh, 'OFF')
    TaskWarpPedIntoVehicle(ped, veh, -1)
    -- admins get temporary keys to what they spawn (the server checks permission)
    if GetResourceState('hmrp-vehiclekeys') == 'started' then
        local t = GetGameTimer() + 2000
        while not NetworkGetEntityIsNetworked(veh) and GetGameTimer() < t do Wait(50) end
        TriggerServerEvent('hmrp-vehiclekeys:server:adminSpawned', NetworkGetNetworkIdFromEntity(veh))
    end
end)

RegisterNetEvent('hmrp:client:deleteVehicle', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, 2.5, 0.0)
        veh = GetClosestVehicle(c.x, c.y, c.z, 3.0, 0, 71)
    end
    if veh ~= 0 then
        SetEntityAsMissionEntity(veh, true, true)
        DeleteVehicle(veh)
    end
end)

RegisterNetEvent('hmrp:client:teleportToMarker', function()
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return HMRP.Functions.Notify('No waypoint set', 'error') end
    local c = GetBlipInfoIdCoord(blip)
    local ped = PlayerPedId()
    local ent = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or ped
    FreezeEntityPosition(ent, true)
    for z = 1000.0, 0.0, -25.0 do
        SetEntityCoordsNoOffset(ent, c.x, c.y, z, false, false, false)
        RequestCollisionAtCoord(c.x, c.y, z)
        Wait(25)
        local found, groundZ = GetGroundZFor_3dCoord(c.x, c.y, z, false)
        if found then
            SetEntityCoordsNoOffset(ent, c.x, c.y, groundZ + 1.0, false, false, false)
            break
        end
    end
    FreezeEntityPosition(ent, false)
end)

RegisterNetEvent('hmrp:client:copyCoords', function()
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    local text = ('vector4(%.2f, %.2f, %.2f, %.2f)'):format(c.x, c.y, c.z, GetEntityHeading(ped))
    SendNUIMessage({ action = 'copy', text = text })
    HMRP.Functions.Notify('Copied: ' .. text, 'success')
end)
