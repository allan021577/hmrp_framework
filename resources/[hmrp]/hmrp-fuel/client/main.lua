-- Fuel use while driving, pumps and jerry cans.

local function notify(msg, t)
    -- refusals are also printed to F8, so a problem can be traced
    if t == 'error' then print(('[hmrp-fuel] %s'):format(msg)) end
    HMRP.Functions.Notify(msg, t or 'info')
end

local function getFuel(veh)
    local f = Entity(veh).state.fuel
    if type(f) == 'number' then return f end
    return GetVehicleFuelLevel(veh)
end

--- Sets the level on a vehicle this client controls (others are told by the state bag)
local function setFuel(veh, value)
    value = math.max(0.0, math.min(100.0, value + 0.0))
    SetVehicleFuelLevel(veh, value)
    if NetworkGetEntityOwner(veh) == PlayerId() then
        Entity(veh).state:set('fuel', value, true)
    end
end

--- The server must know the vehicle: fuel lives in a state bag the server and other players read.
--- Cars the game places itself (parked in streets and lots) may start out known only to this client,
--- so register those first. The network ID is checked too: NetworkGetEntityIsNetworked alone can
--- report false for a car the server spawned (garage, dealership).
local function isSynced(veh)
    if NetworkGetEntityIsNetworked(veh) then return true end
    local netId = NetworkGetNetworkIdFromEntity(veh)
    return netId ~= nil and netId ~= 0 and NetworkDoesNetworkIdExist(netId)
end

local function ensureNetworked(veh)
    if not veh or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then
        print(('[hmrp-fuel] not a vehicle: %s (type %s)'):format(tostring(veh), veh and GetEntityType(veh) or 'none'))
        return false
    end
    if isSynced(veh) then return true end
    SetEntityAsMissionEntity(veh, true, true)
    NetworkRegisterEntityAsNetworked(veh)
    local t = GetGameTimer() + 1500
    while not isSynced(veh) and GetGameTimer() < t do
        Wait(50)
    end
    if isSynced(veh) then return true end
    -- shows in F8: tells us why a car was refused
    print(('[hmrp-fuel] not synced: entity %s, model %s, plate %s, networked %s, netId %s, mission %s'):format(
        veh, GetDisplayNameFromVehicleModel(GetEntityModel(veh)), GetVehicleNumberPlateText(veh),
        tostring(NetworkGetEntityIsNetworked(veh)), tostring(NetworkGetNetworkIdFromEntity(veh)),
        tostring(IsEntityAMissionEntity(veh))))
    return false
end

-- Keep the game's own fuel level in step with the state bag on every client
AddStateBagChangeHandler('fuel', nil, function(bagName, _, value)
    if type(value) ~= 'number' then return end
    local ent = GetEntityFromStateBagName(bagName)
    if ent ~= 0 and DoesEntityExist(ent) then SetVehicleFuelLevel(ent, value + 0.0) end
end)

---------------------------------------------------------------------------
-- Consumption (the driver's client does it)
---------------------------------------------------------------------------
local function usagePerSecond(veh)
    local rpm = math.floor(GetVehicleCurrentRpm(veh) * 10 + 0.5) / 10
    local base = Config.RpmUsage[rpm] or 0.0
    return base * (Config.ClassUsage[GetVehicleClass(veh)] or 1.0) / 10 * Config.Multiplier
end

CreateThread(function()
    local lastVeh = 0
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            if veh ~= lastVeh then
                lastVeh = veh
                if Entity(veh).state.fuel == nil and isSynced(veh) then
                    TriggerServerEvent('hmrp-fuel:server:init', NetworkGetNetworkIdFromEntity(veh))
                end
            end
            local fuel = getFuel(veh)
            if GetIsVehicleEngineRunning(veh) and Entity(veh).state.fuel ~= nil then
                local use = usagePerSecond(veh)
                if use > 0 then
                    fuel = math.max(0.0, fuel - use)
                    setFuel(veh, fuel)
                end
            end
            if fuel <= 0.0 and (Config.ClassUsage[GetVehicleClass(veh)] or 1.0) > 0 then
                SetVehicleEngineOn(veh, false, true, true)
            end
            Wait(1000)
        else
            lastVeh = 0
            Wait(1000)
        end
    end
end)

-- Stop an empty engine from being restarted
CreateThread(function()
    while true do
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        if veh ~= 0 and Entity(veh).state.fuel ~= nil and getFuel(veh) <= 0.0
            and (Config.ClassUsage[GetVehicleClass(veh)] or 1.0) > 0 then
            SetVehicleEngineOn(veh, false, true, true)
            Wait(0)
        else
            Wait(500)
        end
    end
end)

---------------------------------------------------------------------------
-- Animation
---------------------------------------------------------------------------
local ANIM_DICT, ANIM_NAME = 'timetable@gardener@filling_can', 'gar_ig_5_filling_can'

local function playFillAnim(veh)
    local ped = PlayerPedId()
    TaskTurnPedToFaceEntity(ped, veh, 800)
    Wait(800)
    RequestAnimDict(ANIM_DICT)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(ANIM_DICT) and GetGameTimer() < t do Wait(10) end
    TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 2.0, 8.0, -1, 50, 0, false, false, false)
end

local function stopFillAnim()
    StopAnimTask(PlayerPedId(), ANIM_DICT, ANIM_NAME, 3.0)
end

local function closestVehicle()
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    -- the car you just got out of, if it's in reach
    local last = GetVehiclePedIsIn(ped, true)
    if last ~= 0 and DoesEntityExist(last) and #(GetEntityCoords(last) - c) <= Config.VehicleDistance then return last end
    local best, bestDist
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(veh) - c)
        if d <= Config.VehicleDistance and (not bestDist or d < bestDist) then best, bestDist = veh, d end
    end
    return best
end

---------------------------------------------------------------------------
-- Pump UI
---------------------------------------------------------------------------
local pumping = nil     -- { veh, netId, method, units, start }

local function closeUi()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

--- At a pump (veh = nil: the closest vehicle), or seated in a boat or aircraft at a fuel dock
-- Always call it as CreateThread(function() openPump() end): CreateThread(openPump) passes the
-- thread a number, which would be taken for a dock vehicle.
local function openPump(dockVeh)
    local ped = PlayerPedId()
    if not dockVeh and IsPedInAnyVehicle(ped, false) then return notify('Get out of the vehicle first', 'error') end
    local veh = dockVeh or closestVehicle()
    if not veh then return notify('Park a vehicle next to the pump', 'error') end
    if (Config.ClassUsage[GetVehicleClass(veh)] or 1.0) <= 0 then return notify('This vehicle does not use fuel', 'error') end
    if not ensureNetworked(veh) then return notify('You cannot refuel this vehicle', 'error') end
    local pd = exports['hmrp-core']:GetPlayerData()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        data = {
            fuel = getFuel(veh),
            price = Config.PricePerUnit,
            rate = Config.RefuelRate,
            cash = pd.accounts.cash,
            bank = pd.accounts.bank,
            canPrice = Config.JerryCan.price,
            engineOn = GetIsVehicleEngineRunning(veh),
            name = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh))),
        },
    })
    pumping = {
        veh = veh, netId = NetworkGetNetworkIdFromEntity(veh), dock = dockVeh ~= nil,
        maxDist = dockVeh and Config.DockVehicleDistance or Config.VehicleDistance + 1.0,
    }
end

local function finishPumping(units)
    local p = pumping
    pumping = nil
    stopFillAnim()
    if not p or units <= 0 then closeUi() return end
    local ok, msg = HMRP.Functions.AwaitCallback('hmrp-fuel:server:refuel', p.netId, units, p.method)
    if not ok then print(('[hmrp-fuel] server refused refuel of netId %s: %s'):format(p.netId, tostring(msg))) end
    closeUi()
    notify(msg or (ok and 'Refuelled' or 'Refuel failed'), ok and 'success' or 'error')
end

RegisterNUICallback('start', function(d, cb)
    cb('ok')
    if not pumping or pumping.start then return end
    local veh = pumping.veh
    if not DoesEntityExist(veh) then pumping = nil return closeUi() end
    if GetIsVehicleEngineRunning(veh) then
        SendNUIMessage({ action = 'error', data = 'Turn the engine off first' })
        return
    end
    pumping.method = d.method == 'bank' and 'bank' or 'cash'
    pumping.target = math.max(1, math.floor(tonumber(d.units) or 0))
    pumping.start = GetGameTimer()
    local atDock = pumping.dock
    CreateThread(function()
        if not atDock then playFillAnim(veh) end
        local startFuel = getFuel(veh)
        local done = 0
        while pumping and pumping.start do
            Wait(100)
            if not pumping then return end
            local elapsed = (GetGameTimer() - pumping.start) / 1000
            done = math.min(pumping.target, math.floor(elapsed * Config.RefuelRate))
            SendNUIMessage({ action = 'progress', data = { units = done, fuel = startFuel + done } })
            local far = not DoesEntityExist(veh) or #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(veh)) > pumping.maxDist
            if far or GetIsVehicleEngineRunning(veh) or exports['hmrp-core']:IsDead() then
                notify('Refuelling stopped', 'error')
                break
            end
            if done >= pumping.target or pumping.stop then break end
        end
        if pumping then finishPumping(done) end
    end)
end)

RegisterNUICallback('stop', function(_, cb)
    if pumping and pumping.start then pumping.stop = true else pumping = nil closeUi() end
    cb('ok')
end)

RegisterNUICallback('close', function(_, cb)
    if pumping and pumping.start then pumping.stop = true else pumping = nil closeUi() end
    cb('ok')
end)

RegisterNUICallback('buyCan', function(d, cb)
    CreateThread(function()
        local ok, msg = HMRP.Functions.AwaitCallback('hmrp-fuel:server:buyCan', d and d.method)
        notify(msg or 'Failed', ok and 'success' or 'error')
        cb({ ok = ok })
    end)
end)

---------------------------------------------------------------------------
-- Pumps: target options (or E when hmrp-target isn't running), blips
---------------------------------------------------------------------------
HMRP.Functions.WhenTargetReady(function(target)
    target:AddModel(Config.PumpModels, {
        {
            name = 'hmrp_fuel_refuel',
            label = 'Refuel vehicle',
            icon = 'fas fa-gas-pump',
            distance = Config.PumpDistance,
            canInteract = function() return not IsPedInAnyVehicle(PlayerPedId(), false) and pumping == nil end,
            onSelect = function() CreateThread(function() openPump() end) end,
        },
    })
end)

CreateThread(function()
    Wait(2000)
    if GetResourceState('hmrp-target') == 'started' then return end
    local models = {}
    for _, m in ipairs(Config.PumpModels) do models[m] = true end
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        if not IsPedInAnyVehicle(ped, false) and pumping == nil then
            local c = GetEntityCoords(ped)
            for _, obj in ipairs(GetGamePool('CObject')) do
                if models[GetEntityModel(obj)] and #(GetEntityCoords(obj) - c) <= Config.PumpDistance then
                    sleep = 0
                    HMRP.Functions.DrawText3D(GetEntityCoords(obj) + vector3(0, 0, 1.2), '[E] Refuel vehicle')
                    if IsControlJustPressed(0, 38) then CreateThread(function() openPump() end) end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

-- Fuel docks: seated in a stopped boat or aircraft, press E (the engine is shut off)
local DOCK_KIND = { [14] = 'boat', [15] = 'air', [16] = 'air' }
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local kind = veh ~= 0 and DOCK_KIND[GetVehicleClass(veh)]
        if kind and pumping == nil and GetPedInVehicleSeat(veh, -1) == ped then
            local pos = GetEntityCoords(veh)
            for _, d in ipairs(Config.FuelDocks or {}) do
                if d.kinds[kind] and #(pos - d.coords) <= d.radius then
                    sleep = 0
                    if GetEntitySpeed(veh) < 1.0 then
                        HMRP.Functions.DrawText3D(pos + vector3(0, 0, 1.5), '[E] Refuel (' .. d.label .. ')')
                        if IsControlJustPressed(0, 38) then
                            SetVehicleEngineOn(veh, false, true, true)     -- refuelling shuts the engine down
                            CreateThread(function() openPump(veh) end)
                            Wait(500)
                        end
                    end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    if not Config.Blips.enabled then return end
    for _, s in ipairs(Config.Stations) do
        local blip = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(blip, Config.Blips.sprite)
        SetBlipColour(blip, Config.Blips.colour)
        SetBlipScale(blip, Config.Blips.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(Config.Blips.label)
        EndTextCommandSetBlipName(blip)
    end
end)

---------------------------------------------------------------------------
-- Jerry can
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-fuel:client:useCan', function(slot)
    CreateThread(function()
        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then return notify('Get out of the vehicle first', 'error') end
        local veh = closestVehicle()
        if not veh then return notify('No vehicle nearby', 'error') end
        if not ensureNetworked(veh) then return notify('You cannot refuel this vehicle', 'error') end
        if getFuel(veh) >= 99.5 then return notify('The tank is already full', 'error') end
        playFillAnim(veh)
        local t = GetGameTimer() + Config.JerryCan.time
        while GetGameTimer() < t do
            Wait(100)
            if #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(veh)) > Config.VehicleDistance + 1.0 then
                stopFillAnim()
                return notify('Cancelled', 'error')
            end
        end
        stopFillAnim()
        TriggerServerEvent('hmrp-fuel:server:canUsed', slot, NetworkGetNetworkIdFromEntity(veh))
    end)
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if pumping then SetNuiFocus(false, false) stopFillAnim() end
end)

---------------------------------------------------------------------------
-- Exports (LegacyFuel-style names, so most scripts work unchanged)
---------------------------------------------------------------------------
exports('GetFuel', getFuel)
exports('SetFuel', setFuel)
