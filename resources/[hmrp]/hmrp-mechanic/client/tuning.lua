-- Tuning: engine swaps (power + sound), ECU and handling tune, launch control,
-- stance, the dyno, and the tuning laptop.

local SWAPS = {}
for _, s in ipairs(Config.EngineSwaps) do SWAPS[s.id] = s end

local preview = nil     -- { veh, tuning } while the laptop is open

local function tuningOf(veh)
    if preview and preview.veh == veh then return preview.tuning end
    local t = Entity(veh).state.tuning
    return type(t) == 'table' and t or nil
end

---------------------------------------------------------------------------
-- Handling and power (the driver's client)
---------------------------------------------------------------------------
local function tuneLayer(t)
    local tune = t and t.tune or {}
    local T = Config.Tuning
    local g, b = tonumber(tune.gearing) or 0, tonumber(tune.brakeBias) or 0
    local gr, s, a = tonumber(tune.gripBias) or 0, tonumber(tune.suspension) or 0, tonumber(tune.antiRoll) or 0
    local function m(v) return v ~= 1.0 and v or nil end
    return {
        fInitialDriveMaxFlatVel = m(1 + g * T.gearing),
        fInitialDriveForce = m(1 - g * T.gearing * 0.8),
        fBrakeBiasFront = m(1 + b * T.brakeBias),
        fTractionBiasFront = m(1 + gr * T.gripBias),
        fSuspensionForce = m(1 + s * T.suspension),
        fSuspensionCompDamp = m(1 + s * T.suspension * 0.7),
        fSuspensionReboundDamp = m(1 + s * T.suspension * 0.7),
        fAntiRollBarForce = m(1 + a * T.antiRoll),
    }
end

--- Engine power multiplier from the swap and ECU (no nitrous)
function TuningPower(t)
    if not t then return 1.0 end
    local p = 1.0
    if t.swap and SWAPS[t.swap] then p = p * SWAPS[t.swap].power end
    local ecu = t.tune and tonumber(t.tune.ecu) or 0
    if ecu > 0 then p = p * (1 + ecu * Config.Tuning.ecu.power) end
    return p
end

local applied = {}      -- [veh] = json of the tuning last applied to handling

function ApplyTuneHandling(veh, t)
    local key = json.encode(t and { t.tune } or {})
    if applied[veh] == key then return end
    applied[veh] = key
    SetHandlingLayer(veh, 'tune', tuneLayer(t))
end

CreateThread(function()
    local lastVeh = 0
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local t = tuningOf(veh)
            ApplyTuneHandling(veh, t)
            local p = TuningPower(t)
            PowerFactors.tuning = p ~= 1.0 and p or nil
            lastVeh = veh
        elseif lastVeh ~= 0 then
            PowerFactors.tuning = nil
            if DoesEntityExist(lastVeh) and not (preview and preview.veh == lastVeh) then
                applied[lastVeh] = nil
                SetHandlingLayer(lastVeh, 'tune', {})
            end
            lastVeh = 0
        end
        Wait(500)
    end
end)

---------------------------------------------------------------------------
-- Launch control: hold throttle + brake while stopped, then let go of the brake
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local t = veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and tuningOf(veh)
        if t and t.tune and t.tune.launch then
            sleep = 0
            local speed = GetEntitySpeed(veh)
            if speed < 1.0 and IsControlPressed(0, 71) and IsControlPressed(0, 72) then
                local armed = GetGameTimer()
                HMRP.Functions.Notify('Launch control armed', 'info')
                while IsControlPressed(0, 71) and IsControlPressed(0, 72) and GetVehiclePedIsIn(ped, false) == veh do
                    SetVehicleCurrentRpm(veh, 0.75)
                    Wait(0)
                end
                if IsControlPressed(0, 71) and GetGameTimer() - armed > 500 then
                    PowerFactors.launch = Config.Tuning.launch.power
                    SetHandlingLayer(veh, 'launch', { fTractionCurveMax = 1.15, fTractionCurveMin = 1.15 })
                    local untilT = GetGameTimer() + Config.Tuning.launch.time
                    while GetGameTimer() < untilT and IsControlPressed(0, 71) do Wait(0) end
                    PowerFactors.launch = nil
                    SetHandlingLayer(veh, 'launch', {})
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Engine sound and stance (every client, for vehicles nearby)
---------------------------------------------------------------------------
local audio = {}        -- [veh] = audio name applied
local stanceOrig = {}   -- [veh] = { x = {}, y = {} }
local stanced = {}      -- vehicles to draw stance on this frame

local function defaultAudio(veh)
    return GetDisplayNameFromVehicleModel(GetEntityModel(veh)):lower()
end

local function applyStance(veh, st)
    local n = GetVehicleNumberOfWheels(veh)
    local o = stanceOrig[veh]
    if not o then
        o = { x = {}, y = {} }
        for i = 0, n - 1 do o.x[i] = GetVehicleWheelXOffset(veh, i) o.y[i] = GetVehicleWheelYRotation(veh, i) end
        stanceOrig[veh] = o
    end
    local S = Config.Tuning.stance
    for i = 0, n - 1 do
        local front = i < 2
        local side = (o.x[i] or 0) < 0 and -1 or 1
        local track = (tonumber(front and st.trackF or st.trackR) or 0) * S.track
        local camber = (tonumber(front and st.camberF or st.camberR) or 0) * S.camber
        SetVehicleWheelXOffset(veh, i, (o.x[i] or 0) + side * track)
        SetVehicleWheelYRotation(veh, i, (o.y[i] or 0) - side * camber)
    end
end

local function clearStance(veh)
    local o = stanceOrig[veh]
    if not o then return end
    for i, x in pairs(o.x) do SetVehicleWheelXOffset(veh, i, x) end
    for i, y in pairs(o.y) do SetVehicleWheelYRotation(veh, i, y) end
    SetVehicleSuspensionHeight(veh, 0.0)
    stanceOrig[veh] = nil
end

CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local list = {}
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            local t = tuningOf(veh)
            local close = #(GetEntityCoords(veh) - pos) < Config.Tuning.stanceDistance
            -- sound
            local want = t and t.swap and SWAPS[t.swap] and SWAPS[t.swap].audio or nil
            if want and audio[veh] ~= want then
                ForceVehicleEngineAudio(veh, want)
                audio[veh] = want
            elseif not want and audio[veh] then
                ForceVehicleEngineAudio(veh, defaultAudio(veh))
                audio[veh] = nil
            end
            -- stance
            if t and t.stance and close then
                list[#list + 1] = { veh = veh, stance = t.stance }
                SetVehicleSuspensionHeight(veh, (tonumber(t.stance.height) or 0) * Config.Tuning.stance.height)
            elseif stanceOrig[veh] then
                clearStance(veh)
            end
        end
        for veh in pairs(audio) do if not DoesEntityExist(veh) then audio[veh] = nil end end
        for veh in pairs(stanceOrig) do if not DoesEntityExist(veh) then stanceOrig[veh] = nil end end
        stanced = list
        Wait(500)
    end
end)

CreateThread(function()
    while true do
        if #stanced > 0 then
            for _, s in ipairs(stanced) do
                if DoesEntityExist(s.veh) then applyStance(s.veh, s.stance) end
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

AddStateBagChangeHandler('tuning', nil, function(bagName)
    local veh = GetEntityFromStateBagName(bagName)
    if veh and veh ~= 0 then applied[veh] = nil end
end)

---------------------------------------------------------------------------
-- Dyno (an estimate from the vehicle's handling, mods and tuning)
---------------------------------------------------------------------------
function DynoSheet(veh)
    local force = GetVehicleHandlingFloat(veh, 'CHandlingData', 'fInitialDriveForce')
    local mass = GetVehicleHandlingFloat(veh, 'CHandlingData', 'fMass')
    local flat = GetVehicleHandlingFloat(veh, 'CHandlingData', 'fInitialDriveMaxFlatVel')
    local mult = TuningPower(tuningOf(veh))
    local engineMod = GetVehicleMod(veh, 11)
    if engineMod >= 0 then mult = mult * (1 + 0.05 * (engineMod + 1)) end
    if IsToggleModOn(veh, 18) then mult = mult * 1.1 end
    local health = GetVehicleEngineHealth(veh) / 10
    if health < Config.Symptoms.engine then mult = mult * (0.5 + health / 100) end
    local peak = force * mass * flat * 0.006 * mult
    local ecu = (tuningOf(veh) or {}).tune and tonumber(tuningOf(veh).tune.ecu) or 0
    local redline = 7000 + ecu * 60
    -- torque curve peaking around 60% of the redline; power follows from it,
    -- scaled so peak power matches the estimate
    local raw, rawPeak = {}, 0
    for rpm = 1000, redline, 250 do
        local x = rpm / redline
        local tq = math.max(0.35, 1 - ((x - 0.6) / 0.75) ^ 2)
        local hp = tq * rpm / 5252
        raw[#raw + 1] = { rpm = rpm, tq = tq, hp = hp }
        if hp > rawPeak then rawPeak = hp end
    end
    local k = rawPeak > 0 and peak / rawPeak or 0
    local points = {}
    local best, bestTq, bestRpm, bestTqRpm = 0, 0, 0, 0
    for _, r in ipairs(raw) do
        local hp, tq = r.hp * k, r.tq * k
        points[#points + 1] = { rpm = r.rpm, hp = math.floor(hp + 0.5), tq = math.floor(tq + 0.5) }
        if hp > best then best, bestRpm = hp, r.rpm end
        if tq > bestTq then bestTq, bestTqRpm = tq, r.rpm end
    end
    return { hp = math.floor(best + 0.5), hpRpm = bestRpm, tq = math.floor(bestTq + 0.5), tqRpm = bestTqRpm, redline = redline, points = points }
end

local function atDyno(veh)
    local pos = GetEntityCoords(veh)
    for _, shop in pairs(Config.Shops) do
        if shop.dyno and #(pos - shop.dyno.xyz) < 3.0 then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Tuning laptop
---------------------------------------------------------------------------
local function laptopVehicle()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then return veh end
    return ClosestVehicle(4.0)
end

local function vehicleName(veh)
    local name = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
    return name ~= 'NULL' and name or GetDisplayNameFromVehicleModel(GetEntityModel(veh))
end

function OpenLaptop(veh)
    if UiView then return end
    veh = veh or laptopVehicle()
    if not veh or not NetworkGetEntityIsNetworked(veh) then return Notify('No vehicle nearby', 'error') end
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:laptopOpen', NetworkGetNetworkIdFromEntity(veh))
        if not data then return Notify(err or 'Unavailable', 'error') end
        local t = data.tuning or {}
        preview = { veh = veh, tuning = json.decode(json.encode(t)), saved = t }
        data.vehicle = vehicleName(veh)
        data.atDyno = atDyno(veh)
        data.dyno = DynoSheet(veh)
        data.hasMods = GetVehicleMod(veh, 11) >= 0 or IsToggleModOn(veh, 18)
        OpenUi('laptop', data)
    end)
end

local function endPreview()
    if not preview then return end
    local veh = preview.veh
    preview = nil
    if DoesEntityExist(veh) then
        applied[veh] = nil
        if GetPedInVehicleSeat(veh, -1) ~= PlayerPedId() then SetHandlingLayer(veh, 'tune', {}) end
    end
end

AddEventHandler('hmrp-mechanic:client:uiClosed', function(view)
    if view == 'laptop' then endPreview() end
end)

RegisterNetEvent('hmrp-mechanic:client:openLaptop', function() OpenLaptop() end)

RegisterNUICallback('laptopPreview', function(d, cb)
    if not preview or type(d.tuning) ~= 'table' then return cb({}) end
    local t = d.tuning
    t.nitrous = preview.saved.nitrous
    preview.tuning = t
    applied[preview.veh] = nil
    ApplyTuneHandling(preview.veh, t)
    cb({ dyno = DynoSheet(preview.veh) })
end)

RegisterNUICallback('laptopDyno', function(_, cb)
    if not preview or not DoesEntityExist(preview.veh) then return cb({ error = 'No vehicle' }) end
    local veh = preview.veh
    if not atDyno(veh) then return cb({ error = 'Put the vehicle on the dyno first' }) end
    cb({ dyno = DynoSheet(veh) })
    -- rev the engine while the sheet draws
    CreateThread(function()
        if not RequestControl(veh, 1000) then return end
        FreezeEntityPosition(veh, true)
        SetVehicleEngineOn(veh, true, true, false)
        local start = GetGameTimer()
        while GetGameTimer() - start < 4500 do
            local x = (GetGameTimer() - start) / 4500
            SetVehicleCurrentRpm(veh, 0.2 + 0.8 * x)
            Wait(0)
        end
        SetVehicleCurrentRpm(veh, 0.2)
        FreezeEntityPosition(veh, Entity(veh).state.lifted ~= nil)
    end)
end)

RegisterNUICallback('laptopSave', function(d, cb)
    if not preview then return cb({ ok = false }) end
    local veh = preview.veh
    CreateThread(function()
        local ok, msg, saved = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:laptopSave', NetworkGetNetworkIdFromEntity(veh),
            d.tuning, { customer = d.customer })
        Notify(msg or (ok and 'Saved' or 'Failed'), ok and 'success' or 'error')
        if ok and preview then preview.saved = saved or preview.tuning end
        cb({ ok = ok, error = not ok and msg or nil, saved = saved })
    end)
end)

RegisterNUICallback('laptopNitrous', function(d, cb)
    cb('ok')
    if not preview then return end
    local veh, action = preview.veh, d.action == 'remove' and 'remove' or 'install'
    CloseUi()
    CreateThread(function()
        local netId = NetworkGetNetworkIdFromEntity(veh)
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:nitrousStart', netId, action)
        if not ok then return Notify(res or 'Failed', 'error') end
        if GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 then return Notify('Get out of the vehicle first', 'error') end
        if not Progress(action == 'install' and 'Fitting the nitrous kit' or 'Removing the nitrous kit', res, 'under', veh) then return end
        local done, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:nitrousFinish', netId, action)
        Notify(msg or 'Failed', done and 'success' or 'error')
    end)
end)

exports('OpenLaptop', OpenLaptop)
exports('DynoSheet', DynoSheet)
