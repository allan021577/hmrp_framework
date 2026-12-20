-- Example custom client script.
-- `HMRP` comes from '@hmrp-core/import.lua' (see fxmanifest.lua)

-- Command using a server callback
RegisterCommand('whoami', function()
    local info = HMRP.Functions.AwaitCallback('hmrp-example:server:getInfo')
    if info then
        HMRP.Functions.Notify(('%s | %s | $%s cash'):format(info.name, info.job, info.cash), 'info')
    end
end, false)

-- Target zone with a server event
CreateThread(function()
    exports['hmrp-target']:AddBoxZone({
        name = 'hmrp_example_scrap',
        coords = vector3(-428.6, -1728.3, 19.78),
        size = vector3(3.0, 3.0, 2.5),
        rotation = 0.0,
        debug = false,
        options = {
            {
                name = 'sell_scrap',
                label = 'Sell scrap',
                icon = 'fas fa-recycle',
                distance = 2.0,
                serverEvent = 'hmrp-example:server:sellScrap',
            },
        },
    })

    -- Option on every ped, only for police on duty, requiring an item
    exports['hmrp-target']:AddGlobalPed({
        {
            name = 'example_ask_id',
            label = 'Ask for ID',
            icon = 'fas fa-id-card',
            job = { police = 0 },
            onSelect = function(data)
                HMRP.Functions.Notify('The local ignores you.', 'info')
            end,
        },
    })
end)

-- Lockpick usage (triggered by the usable item on the server)
RegisterNetEvent('hmrp-example:client:lockpick', function(slot)
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    local veh = GetClosestVehicle(c.x, c.y, c.z, 3.0, 0, 71)
    if veh == 0 then return HMRP.Functions.Notify('No vehicle nearby', 'error') end
    TaskStartScenarioInPlace(ped, 'PROP_HUMAN_PARKING_METER', 0, true)
    Wait(5000)
    ClearPedTasks(ped)
    local success = math.random() < 0.5
    if success then
        SetVehicleDoorsLocked(veh, 1)
        HMRP.Functions.Notify('Vehicle unlocked', 'success')
    else
        HMRP.Functions.Notify('You failed to pick the lock', 'error')
    end
    TriggerServerEvent('hmrp-example:server:lockpickResult', slot, success)
end)

-- Reacting to framework events
AddEventHandler('hmrp:client:playerLoaded', function(PlayerData)
    print('Loaded as ' .. PlayerData.charinfo.firstname)
end)
