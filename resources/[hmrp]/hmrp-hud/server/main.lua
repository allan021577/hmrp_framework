-- Vehicle mileage: the driver reports distance, the server keeps the total per plate.

local cache = {}        -- [plate] = km
local dirty = {}        -- [plate] = true
local lastReport = {}   -- [src] = os.time()
local DBReady = false

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_vehicle_mileage` (
          `plate` VARCHAR(12) NOT NULL,
          `km` DOUBLE NOT NULL DEFAULT 0,
          `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          PRIMARY KEY (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)

local function plateOf(veh)
    local p = GetVehicleNumberPlateText(veh)
    if not p then return nil end
    p = p:gsub('^%s+', ''):gsub('%s+$', '')
    return p ~= '' and p:upper() or nil
end

local function load(plate)
    if cache[plate] then return cache[plate] end
    local km = MySQL.scalar.await('SELECT km FROM hmrp_vehicle_mileage WHERE plate = ?', { plate })
    if not km then
        km = math.random(Config.Mileage.startMin, math.max(Config.Mileage.startMin, Config.Mileage.startMax)) + math.random()
        dirty[plate] = true
    end
    cache[plate] = km
    return km
end

local function vehicleFromNet(netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
    return veh
end

local function publish(veh, km)
    Entity(veh).state:set('mileage', km, true)
end

-- A player got into a vehicle without a reading yet
RegisterNetEvent('hmrp-hud:server:initMileage', function(netId)
    local src = source
    if not Config.Mileage.enabled then return end
    local veh = vehicleFromNet(netId)
    if not veh or Entity(veh).state.mileage then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 10.0 then return end
    local plate = plateOf(veh)
    if not plate then return end
    CreateThread(function()
        while not DBReady do Wait(50) end
        publish(veh, load(plate))
    end)
end)

RegisterNetEvent('hmrp-hud:server:mileage', function(netId, meters)
    local src = source
    if not Config.Mileage.enabled then return end
    meters = tonumber(meters)
    local veh = vehicleFromNet(netId)
    if not veh or not meters or meters <= 0 then return end
    if GetPedInVehicleSeat(veh, -1) ~= GetPlayerPed(src) then return end

    -- no more than ~430 km/h worth of distance since the last report
    local now = os.time()
    local elapsed = math.max(1, math.min(60, now - (lastReport[src] or (now - Config.Mileage.reportInterval))))
    lastReport[src] = now
    meters = math.min(meters, elapsed * 120)

    local plate = plateOf(veh)
    if not plate then return end
    CreateThread(function()
        while not DBReady do Wait(50) end
        local km = load(plate) + meters / 1000
        cache[plate] = km
        dirty[plate] = true
        publish(veh, km)
    end)
end)

AddEventHandler('playerDropped', function() lastReport[source] = nil end)

local function flush()
    local rows = {}
    for plate in pairs(dirty) do
        rows[#rows + 1] = { plate, cache[plate] }
    end
    dirty = {}
    if #rows == 0 then return end
    MySQL.prepare('INSERT INTO hmrp_vehicle_mileage (plate, km) VALUES (?, ?) ON DUPLICATE KEY UPDATE km = VALUES(km)', rows)
end

CreateThread(function()
    while true do
        Wait(Config.Mileage.saveInterval * 1000)
        if DBReady then flush() end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and DBReady then flush() end
end)
AddEventHandler('txAdmin:events:serverShuttingDown', function() if DBReady then flush() end end)

--- exports['hmrp-hud']:GetMileage(plate, cb)  -- km
exports('GetMileage', function(plate, cb)
    CreateThread(function()
        while not DBReady do Wait(50) end
        cb(load(tostring(plate):upper()))
    end)
end)

--- exports['hmrp-hud']:SetMileage(plate, km)
exports('SetMileage', function(plate, km)
    plate = tostring(plate):upper()
    cache[plate] = math.max(0, tonumber(km) or 0)
    dirty[plate] = true
end)
