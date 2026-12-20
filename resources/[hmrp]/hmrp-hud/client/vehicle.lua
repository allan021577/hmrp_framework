-- Vehicle data for the HUD, mileage tracking and the seatbelt.

local belted = false
local MPS = { mph = 2.236936, kmh = 3.6 }
local KM_TO_MI = 0.621371

local function fuelOf(veh)
    local s = Entity(veh).state.fuel
    if type(s) == 'number' then return s end
    if GetResourceState(Config.LegacyFuelResource) == 'started' then
        local ok, v = pcall(function() return exports[Config.LegacyFuelResource]:GetFuel(veh) end)
        if ok and type(v) == 'number' then return v end
    end
    return GetVehicleFuelLevel(veh)
end

local function hasBelt(veh)
    return not Config.NoBeltClasses[GetVehicleClass(veh)]
end

--- Called by the HUD loop while the player is in a vehicle
function VehicleInfo(ped, veh)
    local units = Settings.units
    local speed = GetEntitySpeed(veh) * MPS[units]
    local engine = math.max(0, math.min(1000, GetVehicleEngineHealth(veh))) / 10
    local mileage = Entity(veh).state.mileage
    if mileage and units == 'mph' then mileage = mileage * KM_TO_MI end
    local gear = GetVehicleCurrentGear(veh)
    local class = GetVehicleClass(veh)
    local _, lights, high = GetVehicleLightsState(veh)
    return {
        speed = math.floor(speed + 0.5),
        units = units,
        rpm = GetIsVehicleEngineRunning(veh) and GetVehicleCurrentRpm(veh) or 0,
        gear = (speed < 1 and gear <= 1) and 'N' or (gear == 0 and 'R' or tostring(gear)),
        fuel = math.max(0, math.min(100, fuelOf(veh))),
        nitro = type(Entity(veh).state.nitro) == 'number' and math.max(0, math.min(100, Entity(veh).state.nitro)) or nil,   -- hmrp-mechanic
        engine = engine,
        engineOn = GetIsVehicleEngineRunning(veh),
        engineWarn = engine <= Config.EngineWarning,
        mileage = mileage,
        distUnit = units == 'mph' and 'mi' or 'km',
        belt = Config.Seatbelt.enabled and hasBelt(veh) and belted or nil,
        hasBelt = Config.Seatbelt.enabled and hasBelt(veh),
        lights = lights == 1 or high == 1,
        air = class == 15 or class == 16,
        altitude = (class == 15 or class == 16) and math.floor(GetEntityHeightAboveGround(veh) * (units == 'mph' and 3.28084 or 1)) or nil,
        altUnit = units == 'mph' and 'ft' or 'm',
    }
end

---------------------------------------------------------------------------
-- Mileage: the driver measures distance and reports it to the server
---------------------------------------------------------------------------
CreateThread(function()
    local lastVeh, lastPos, pending, lastSend = 0, nil, 0.0, GetGameTimer()
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if Config.Mileage.enabled and veh ~= 0 and NetworkGetEntityIsNetworked(veh) then
            local netId = NetworkGetNetworkIdFromEntity(veh)
            if veh ~= lastVeh then
                if lastVeh ~= 0 and pending > 0 and DoesEntityExist(lastVeh) then
                    TriggerServerEvent('hmrp-hud:server:mileage', NetworkGetNetworkIdFromEntity(lastVeh), pending)
                end
                lastVeh, lastPos, pending = veh, GetEntityCoords(veh), 0.0
                if not Entity(veh).state.mileage then TriggerServerEvent('hmrp-hud:server:initMileage', netId) end
            end
            if GetPedInVehicleSeat(veh, -1) == ped then
                local pos = GetEntityCoords(veh)
                local d = #(pos - lastPos)
                if d < 150.0 then pending = pending + d end    -- ignore teleports
                lastPos = pos
                if pending > 0 and GetGameTimer() - lastSend >= Config.Mileage.reportInterval * 1000 then
                    TriggerServerEvent('hmrp-hud:server:mileage', netId, pending)
                    pending, lastSend = 0.0, GetGameTimer()
                end
            else
                lastPos = GetEntityCoords(veh)
            end
            Wait(1000)
        else
            if lastVeh ~= 0 and pending > 0 and DoesEntityExist(lastVeh) and NetworkGetEntityIsNetworked(lastVeh) then
                TriggerServerEvent('hmrp-hud:server:mileage', NetworkGetNetworkIdFromEntity(lastVeh), pending)
            end
            lastVeh, pending = 0, 0.0
            Wait(1000)
        end
    end
end)

---------------------------------------------------------------------------
-- Seatbelt
---------------------------------------------------------------------------
local function beltSound()
    PlaySoundFrontend(-1, 'Faster_Click', 'RESPAWN_ONLINE_SOUNDSET', true)
end

RegisterCommand('seatbelt', function()
    if not Config.Seatbelt.enabled then return end
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 or not hasBelt(veh) then return end
    belted = not belted
    beltSound(belted)
    HMRP.Functions.Notify(belted and 'Seatbelt on' or 'Seatbelt off', belted and 'success' or 'warning', 1500)
end, false)
if Config.Seatbelt.enabled then
    RegisterKeyMapping('seatbelt', 'Toggle seatbelt', 'keyboard', Config.Seatbelt.key)
end

local function eject(ped, veh, velocity)
    local pos = GetEntityCoords(ped)
    local fwd = GetEntityForwardVector(veh)
    SetEntityCoords(ped, pos.x + fwd.x * 1.5, pos.y + fwd.y * 1.5, pos.z + 0.6, false, false, false, false)
    Wait(1)
    SetPedToRagdoll(ped, 5000, 5000, 0, false, false, false)
    SetEntityVelocity(ped, velocity.x, velocity.y, velocity.z + 2.0)
    ApplyDamageToPed(ped, math.random(10, 40), false)
end

CreateThread(function()
    local prevSpeed, prevVel = 0.0, vector3(0, 0, 0)
    local ejectAt = Config.Seatbelt.ejectSpeed / 2.236936
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if Config.Seatbelt.enabled and veh ~= 0 and hasBelt(veh) then
            if belted and Config.Seatbelt.blockExit then
                DisableControlAction(0, 75, true)       -- exit vehicle
                if IsDisabledControlJustPressed(0, 75) then
                    HMRP.Functions.Notify('Take your seatbelt off first (' .. Config.Seatbelt.key .. ')', 'error', 1500)
                end
            end
            local speed = GetEntitySpeed(veh)
            if not belted and prevSpeed > ejectAt and (prevSpeed - speed) > prevSpeed * 0.5
                and HasEntityCollidedWithAnything(veh) then
                eject(ped, veh, prevVel)
                prevSpeed = 0.0
            else
                prevSpeed = speed
                prevVel = GetEntityVelocity(veh)
            end
            Wait(0)
        else
            if belted and veh == 0 then belted = false end
            prevSpeed = 0.0
            Wait(300)
        end
    end
end)

exports('IsBelted', function() return belted end)
