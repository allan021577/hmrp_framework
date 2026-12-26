-- Wear reporting and symptoms of worn parts (the driver's client does both),
-- plus native fixes the server asks the vehicle's owner to apply.

---------------------------------------------------------------------------
-- Handling layers: several features scale handling values on the same
-- vehicle (worn brakes, worn tyres, tuning). Each sets its own multipliers;
-- the vehicle gets original * every layer.
---------------------------------------------------------------------------
local original = {}     -- [veh] = { [field] = value }
local layers = {}       -- [veh] = { [layer] = { [field] = multiplier } }

local function recompute(veh, field)
    if not original[veh] or original[veh][field] == nil then return end
    local v = original[veh][field]
    for _, l in pairs(layers[veh] or {}) do
        if l[field] then v = v * l[field] end
    end
    SetVehicleHandlingFloat(veh, 'CHandlingData', field, v + 0.0)
end

function SetHandlingLayer(veh, name, mults)
    if not DoesEntityExist(veh) then return end
    original[veh] = original[veh] or {}
    layers[veh] = layers[veh] or {}
    local touched = {}
    for field in pairs(layers[veh][name] or {}) do touched[field] = true end
    for field in pairs(mults or {}) do
        touched[field] = true
        if original[veh][field] == nil then original[veh][field] = GetVehicleHandlingFloat(veh, 'CHandlingData', field) end
    end
    layers[veh][name] = mults
    for field in pairs(touched) do recompute(veh, field) end
end
exports('SetHandlingLayer', SetHandlingLayer)

-- forget vehicles that are gone
CreateThread(function()
    while true do
        Wait(30000)
        for veh in pairs(original) do
            if not DoesEntityExist(veh) then original[veh], layers[veh] = nil, nil end
        end
    end
end)

---------------------------------------------------------------------------
-- Power: other features can add a multiplier too (applied every frame)
---------------------------------------------------------------------------
PowerFactors = {}       -- [name] = multiplier for the vehicle you're driving

local function condition(veh)
    local c = Entity(veh).state.condition
    return type(c) == 'table' and c or nil
end

local function low(c, part) return c and c[part] and c[part] < Config.Symptoms[part] end

---------------------------------------------------------------------------
-- Driving loop
---------------------------------------------------------------------------
CreateThread(function()
    local lastVeh, lastPos, lastBody, lastEngine = 0, nil, nil, nil
    local km, impact, lastReport = 0.0, 0.0, GetGameTimer()
    local slipUntil, stallUntil = 0, 0

    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and NetworkGetEntityIsNetworked(veh) then
            if veh ~= lastVeh then
                lastVeh, lastPos = veh, GetEntityCoords(veh)
                lastBody, lastEngine = GetVehicleBodyHealth(veh), GetVehicleEngineHealth(veh)
                km, impact, lastReport = 0.0, 0.0, GetGameTimer()
                if Config.Damage.enabled then
                    SetHandlingLayer(veh, 'damage', {
                        fCollisionDamageMult = Config.Damage.collision,
                        fDeformationDamageMult = Config.Damage.deformation,
                        fEngineDamageMult = Config.Damage.engine,
                    })
                end
                if Entity(veh).state.condition == nil then
                    TriggerServerEvent('hmrp-mechanic:server:init', NetworkGetNetworkIdFromEntity(veh))
                end
            end

            -- distance and crash damage since last second
            local pos = GetEntityCoords(veh)
            local d = #(pos - lastPos)
            if d < 120.0 then km = km + d / 1000.0 end
            lastPos = pos
            local body, engine = GetVehicleBodyHealth(veh), GetVehicleEngineHealth(veh)
            if Config.Damage.enabled then
                -- hard hits hurt the engine too, not just the bodywork
                local hit = lastBody - body
                if hit > Config.Damage.minImpact then
                    engine = engine - hit * Config.Damage.engineFromBody
                end
                if engine < Config.Damage.minEngine then engine = Config.Damage.minEngine end
                if engine ~= GetVehicleEngineHealth(veh) then SetVehicleEngineHealth(veh, engine + 0.0) end
            end
            local drop = math.max(0, lastBody - body) + math.max(0, lastEngine - engine)
            if drop > 5.0 then impact = impact + drop end
            lastBody, lastEngine = body, engine

            if GetGameTimer() - lastReport >= Config.Wear.reportInterval * 1000 then
                if km > 0.01 or impact > 0 then
                    TriggerServerEvent('hmrp-mechanic:server:wear', NetworkGetNetworkIdFromEntity(veh), km, impact)
                end
                km, impact, lastReport = 0.0, 0.0, GetGameTimer()
            end

            -- symptoms that change slowly: handling, steering pull, overheating, leaks, bursts
            local c = condition(veh)
            local running = GetIsVehicleEngineRunning(veh)
            local speed = GetEntitySpeed(veh)
            SetHandlingLayer(veh, 'wear', {
                fBrakeForce = low(c, 'brakes') and (0.45 + c.brakes / 100) or nil,
                fTractionCurveMax = low(c, 'tyres') and (0.8 + c.tyres / 100) or nil,
            })
            if low(c, 'axle') then SetVehicleSteerBias(veh, (Config.Symptoms.axle - c.axle) / 200) end
            if low(c, 'radiator') and running and engine > 250.0 then
                SetVehicleEngineHealth(veh, engine - (Config.Symptoms.radiator - c.radiator) / 6)
            end
            if low(c, 'fueltank') and NetworkGetEntityOwner(veh) == PlayerId() then
                local f = Entity(veh).state.fuel
                if type(f) == 'number' and f > 0 then
                    Entity(veh).state:set('fuel', math.max(0.0, f - (Config.Symptoms.fueltank - c.fueltank) / 150), true)
                end
            end
            if low(c, 'tyres') and speed > 15.0 and math.random(1, 400) == 1 then
                SetVehicleTyreBurst(veh, math.random(0, 1) == 0 and 0 or 4, false, 1000.0)
            end
            if low(c, 'transmission') and running and speed > 5.0 and GetGameTimer() > slipUntil + 8000
                and math.random(1, 100) <= (Config.Symptoms.transmission - c.transmission) then
                slipUntil = GetGameTimer() + 1200
            end
            local engPct = engine / 10
            if engPct < Config.Symptoms.engine / 2 and running and math.random(1, 150) == 1 then
                stallUntil = GetGameTimer() + 3000
                HMRP.Functions.Notify('The engine stalled', 'error')
            end

            -- every frame for one second: power and stalls
            local untilT = GetGameTimer() + 1000
            while GetGameTimer() < untilT do
                if GetVehiclePedIsIn(PlayerPedId(), false) ~= veh then break end
                local power = 1.0
                if engPct < Config.Symptoms.engine then power = power * (0.5 + engPct / 100) end
                if low(c, 'clutch') and GetEntitySpeed(veh) < 8.0 then power = power * (0.4 + c.clutch / 100) end
                if GetGameTimer() < slipUntil then power = 0.05 end
                for _, f in pairs(PowerFactors) do power = power * f end
                if power ~= 1.0 then SetVehicleCheatPowerIncrease(veh, power) end
                if GetGameTimer() < stallUntil then SetVehicleEngineOn(veh, false, true, true) end
                if Config.Damage.enabled and GetVehicleEngineHealth(veh) < Config.Damage.minEngine then
                    SetVehicleEngineHealth(veh, Config.Damage.minEngine + 0.0)
                end
                Wait(0)
            end
        else
            if lastVeh ~= 0 and DoesEntityExist(lastVeh) then SetHandlingLayer(lastVeh, 'wear', {}) end
            lastVeh = 0
            Wait(750)
        end
    end
end)

---------------------------------------------------------------------------
-- Native fixes (sent to whoever owns the vehicle)
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-mechanic:client:applyFix', function(netId, what)
    if not NetworkDoesNetworkIdExist(netId) then return end
    local veh = NetToVeh(netId)
    if veh == 0 or not DoesEntityExist(veh) or type(what) ~= 'table' then return end
    if what.body then
        local engine = GetVehicleEngineHealth(veh)
        SetVehicleFixed(veh)
        SetVehicleDeformationFixed(veh)
        SetVehicleBodyHealth(veh, what.body + 0.0)
        if not what.engine then SetVehicleEngineHealth(veh, engine) end
    end
    if what.engine then SetVehicleEngineHealth(veh, what.engine + 0.0) end
    if what.engineMin and GetVehicleEngineHealth(veh) < what.engineMin then SetVehicleEngineHealth(veh, what.engineMin + 0.0) end
    if what.tank then SetVehiclePetrolTankHealth(veh, what.tank + 0.0) end
    if what.tyres then
        for i = 0, 7 do SetVehicleTyreFixed(veh, i) end
    end
    if what.clean then
        SetVehicleDirtLevel(veh, 0.0)
        WashDecalsFromVehicle(veh, 1.0)
    end
end)
