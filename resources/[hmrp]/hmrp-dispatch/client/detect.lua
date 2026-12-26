-- Automatic detection: gunshots, fights, carjacking, people going down (with the cause),
-- serious crashes, police/EMS going down.
-- Lockpicking and hotwiring are reported by the server (hmrp-vehiclekeys events).
--
-- For other resources (client side):
--   exports['hmrp-dispatch']:Alert('storerobbery', {
--       message = 'Silent alarm at 24/7 Innocence Blvd',
--       coords = vector3(...),      -- optional: the place (within 150 m), default your position
--       suspect = true,             -- describe this player (default true)
--       witness = false,            -- only send if a local sees it (default false)
--       fields = { { label = 'Store', value = '24/7 #4' } },
--   })
--   exports['hmrp-dispatch']:GetSuspect()   -- the description that would be sent

local lastSent = {}

local function myJob()
    local pd = exports['hmrp-core']:GetPlayerData()
    return pd and pd.job
end

local function exempt()
    local job = myJob()
    if not job or not job.onDuty then return false end
    for _, t in ipairs(Config.ExemptJobTypes) do if job.type == t then return true end end
    return false
end

local function cooling(kind)
    local cd = (Config.Alerts[kind] and Config.Alerts[kind].cooldown or 30) * 1000
    local t = lastSent[kind]
    return t and GetGameTimer() - t < cd
end

local function send(kind, data, vehicle)
    lastSent[kind] = GetGameTimer()
    data = data or {}
    if data.suspect ~= false then data.suspectInfo = BuildSuspect(vehicle) end
    TriggerServerEvent('hmrp-dispatch:server:clientAlert', kind, data)
end

--- A crime the game detected: checks duty, quiet zones, chance and witnesses, then reports
local function detected(kind, chance, witnessRange, vehicle, message)
    local det = Config.Detect[kind]
    if cooling(kind) or (not (det and det.exemptDuty == false) and exempt()) then return end
    local pos = GetEntityCoords(PlayerPedId())
    if InQuietZone(pos) then return end
    lastSent[kind] = GetGameTimer()           -- one roll per cooldown window
    if math.random(100) > chance then return end
    if not HasWitness(witnessRange) then return end
    send(kind, { detected = true, message = message }, vehicle)
end

local function loggedIn() return exports['hmrp-core']:IsLoggedIn() end

-- Gunshots
local ignoreWeapons = {}
for _, w in ipairs(Config.Detect.shooting.ignoreWeapons) do ignoreWeapons[joaat(w)] = true end

CreateThread(function()
    while true do
        local sleep = 500
        local d = Config.Detect.shooting
        if d.enabled and loggedIn() then
            local ped = PlayerPedId()
            if IsPedArmed(ped, 4) then
                sleep = 0
                if IsPedShooting(ped) then
                    local weapon = GetSelectedPedWeapon(ped)
                    if not ignoreWeapons[weapon] then
                        local silenced = IsPedCurrentWeaponSilenced(ped)
                        detected('shooting', silenced and d.silencedChance or d.chance, d.witnessRange, nil,
                            silenced and 'Caller heard muffled shots' or 'Caller reports gunshots')
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- Fights and carjacking
CreateThread(function()
    while true do
        local sleep = 1000
        if loggedIn() then
            local ped = PlayerPedId()
            sleep = 250
            if Config.Detect.fighting.enabled and IsPedInMeleeCombat(ped) then
                local target = GetMeleeTargetForPed(ped)
                if target ~= 0 and IsEntityAPed(target) then
                    detected('fighting', Config.Detect.fighting.chance, Config.WitnessRange, nil, 'Caller reports people fighting')
                end
            end
            if Config.Detect.carjacking.enabled and IsPedJacking(ped) then
                local veh = GetVehiclePedIsIn(ped, false)
                if veh == 0 then veh = GetVehiclePedIsTryingToEnter(ped) end
                detected('carjacking', Config.Detect.carjacking.chance, Config.WitnessRange, veh ~= 0 and veh or nil,
                    'Caller reports a driver being pulled from their vehicle')
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Medical: a player goes down, serious crashes
---------------------------------------------------------------------------
local FIREARM_GROUPS = { [416676503] = true, [3337201093] = true, [970310034] = true, [1159398588] = true,
    [860033945] = true, [3082541095] = true, [2725924767] = true }
local BLADES = {}
for _, w in ipairs({ 'WEAPON_KNIFE', 'WEAPON_DAGGER', 'WEAPON_BOTTLE', 'WEAPON_MACHETE', 'WEAPON_SWITCHBLADE',
    'WEAPON_HATCHET', 'WEAPON_BATTLEAXE', 'WEAPON_STONE_HATCHET' }) do BLADES[joaat(w)] = true end
local CAUSE_BY_WEAPON = {}
for w, c in pairs({
    WEAPON_RUN_OVER_BY_CAR = 'hitbyvehicle', WEAPON_RAMMED_BY_CAR = 'hitbyvehicle', WEAPON_FALL = 'fall',
    WEAPON_DROWNING = 'drowning', WEAPON_DROWNING_IN_VEHICLE = 'drowning', WEAPON_FIRE = 'burns', WEAPON_MOLOTOV = 'burns',
    WEAPON_EXPLOSION = 'explosion', WEAPON_GRENADE = 'explosion', WEAPON_STICKYBOMB = 'explosion', WEAPON_PIPEBOMB = 'explosion',
    WEAPON_PROXMINE = 'explosion', WEAPON_ANIMAL = 'animal', WEAPON_COUGAR = 'animal', WEAPON_UNARMED = 'assault',
}) do CAUSE_BY_WEAPON[joaat(w)] = c end

--- What put this ped down, in words dispatch understands
local function causeOf(ped)
    local w = GetPedCauseOfDeath(ped)
    if IsPedInAnyVehicle(ped, false) and (w == 0 or w == `WEAPON_RAMMED_BY_CAR` or GetEntityType(GetPedSourceOfDeath(ped)) == 2) then return 'crash' end
    if CAUSE_BY_WEAPON[w] then return CAUSE_BY_WEAPON[w] end
    if BLADES[w] then return 'stabbing' end
    local group = GetWeapontypeGroup(w) & 0xFFFFFFFF
    if FIREARM_GROUPS[group] then return 'gunshot' end
    if group == 3566412244 then return 'assault' end
    if group == 1548507267 then return 'explosion' end
    return 'unknown'
end

AddEventHandler('hmrp:client:onDeath', function()
    local job = myJob()
    if job and job.onDuty and (job.type == 'leo' or job.type == 'ems') then
        TriggerServerEvent('hmrp-dispatch:server:down')        -- officer / EMS down, always sent
        return
    end
    local d = Config.Detect.persondown
    if not d or not d.enabled or cooling('persondown') then return end
    local ped = PlayerPedId()
    if InQuietZone(GetEntityCoords(ped)) then return end
    lastSent.persondown = GetGameTimer()
    if math.random(100) > d.chance or not HasWitness(Config.WitnessRange) then return end
    local cause = causeOf(ped)
    local data = { detected = true, cause = cause, message = cause == 'gunshot' and 'Caller reports a person shot and down'
        or cause == 'crash' and 'Caller reports an unresponsive person after a collision'
        or 'Caller reports a person down and not moving' }
    send('persondown', data)
end)

-- Serious collisions: the driver loses most of their speed in one hit
CreateThread(function()
    local last = 0.0
    while true do
        local sleep = 1000
        local d = Config.Detect.vehiclecrash
        if d and d.enabled and loggedIn() then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                local class = GetVehicleClass(veh)
                if class ~= 13 and class ~= 14 and class ~= 15 and class ~= 16 and class ~= 21 then
                    sleep = 100
                    local speed = GetEntitySpeed(veh) * 3.6
                    if last >= d.minSpeed and speed < last * (1.0 - d.speedLoss) and HasEntityCollidedWithAnything(veh) then
                        local before = last
                        detected('vehiclecrash', d.chance, Config.WitnessRange, veh,
                            ('Caller reports a serious collision (about %d km/h)'):format(math.floor(before / 10 + 0.5) * 10))
                    end
                    last = speed
                else last = 0.0 end
            else last = 0.0 end
        end
        Wait(sleep)
    end
end)

-- (Police / EMS going down is sent from the handler above)

-- The server asks for a description (and a witness check) for alerts it raises
RegisterNetEvent('hmrp-dispatch:client:describe', function(token, req)
    req = req or {}
    local veh = req.vehicle and NetworkGetEntityFromNetworkId(req.vehicle) or nil
    if veh and (veh == 0 or not DoesEntityExist(veh)) then veh = nil end
    TriggerServerEvent('hmrp-dispatch:server:describe', token, {
        witnessed = not req.witness or HasWitness(req.range),
        suspect = req.suspect and BuildSuspect(veh) or nil,
    })
end)

---------------------------------------------------------------------------
-- Exports for other scripts
---------------------------------------------------------------------------
exports('Alert', function(kind, data)
    local def = Config.Alerts[kind]
    if not def or not def.client then
        print(('^3[hmrp-dispatch] alert type "%s" is not allowed from clients (add it to Config.Alerts with client = true)^7'):format(tostring(kind)))
        return false
    end
    data = type(data) == 'table' and data or {}
    if data.witness and not HasWitness(data.witnessRange) then return false end
    if cooling(kind) then return false end
    local vehicle = data.vehicle
    data.vehicle, data.witness, data.witnessRange, data.detected = nil, nil, nil, nil
    send(kind, data, vehicle)
    return true
end)

exports('GetSuspect', function(vehicle) return BuildSuspect(vehicle) end)
