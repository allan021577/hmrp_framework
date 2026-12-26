-- Automatic crime detection: gunshots, fights, carjacking, police/EMS going down.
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
    if cooling(kind) or exempt() then return end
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

-- Police / EMS going down
AddEventHandler('hmrp:client:onDeath', function()
    local job = myJob()
    if job and job.onDuty and (job.type == 'leo' or job.type == 'ems') then
        TriggerServerEvent('hmrp-dispatch:server:down')
    end
end)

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
