-- Dealerships (cars, boats, aircraft): catalog, purchases and test drives.
-- Bought vehicles are stored in hmrp_player_vehicles, which a garage can read.

local DBReady = false
local testDrives = {}   -- [src] = { veh = entity, ends = os.time() }
local busy = {}         -- [src] = true while a purchase is in progress

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_player_vehicles` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `citizenid` VARCHAR(50) NOT NULL,
          `plate` VARCHAR(8) NOT NULL,
          `model` VARCHAR(50) NOT NULL,
          `props` LONGTEXT NULL,
          `state` VARCHAR(16) NOT NULL DEFAULT 'out',
          `garage` VARCHAR(50) NULL,
          `fuel` FLOAT NOT NULL DEFAULT 100,
          `engine` FLOAT NOT NULL DEFAULT 1000,
          `body` FLOAT NOT NULL DEFAULT 1000,
          `price` INT NOT NULL DEFAULT 0,
          `purchased_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          UNIQUE KEY `plate` (`plate`),
          KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

--- Soft link to hmrp-vehiclekeys (does nothing if it isn't running)
local function keys(fn, ...)
    if GetResourceState('hmrp-vehiclekeys') ~= 'started' then return end
    local args = table.pack(...)
    pcall(function() exports['hmrp-vehiclekeys'][fn](nil, table.unpack(args, 1, args.n)) end)
end

--- Like CreateCallback, but runs in its own thread once the table exists
local function callback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-dealership] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

--- The dealership with this id, if the player is at it
local function shopAt(src, id)
    local shop = Config.Dealerships[id]
    if not shop then return nil end
    local c = GetEntityCoords(GetPlayerPed(src))
    local pc = shop.ped.coords
    if #(c - shop.blip.coords) <= 40.0 or #(c - vector3(pc.x, pc.y, pc.z)) <= 40.0 then return shop end
    return nil
end

--- The vehicle, if this dealership sells it
local function forSale(shop, model)
    local info = VehiclesByModel[model]
    return info and shop.sells[info.category] and info or nil
end

local function dealershipOf(model)
    local info = VehiclesByModel[model]
    return Config.Dealerships[info and Config.ShopOfCategory[info.category] or 'pdm'] or Config.Dealerships.pdm
end

local function hasLicence(src, shop)
    if not shop.licence then return true end
    if GetResourceState('hmrp-idcard') == 'started' then
        local ok, valid = pcall(function() return exports['hmrp-idcard']:HasLicense(src, shop.licence) end)
        if ok then return valid end
    end
    if GetResourceState('hmrp-inventory') ~= 'started' then return true end
    local ok, has = pcall(function() return exports['hmrp-inventory']:HasItem(src, shop.licence) end)
    return not ok or has
end

local validColor = {}
for _, c in ipairs(Config.Colors) do validColor[c.id] = true end

---------------------------------------------------------------------------
-- Plates
---------------------------------------------------------------------------
local LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ'

local function randomPlate()
    local out = {}
    for ch in Config.PlatePattern:gmatch('.') do
        if ch == '9' then out[#out + 1] = tostring(math.random(0, 9))
        elseif ch == 'A' then
            local i = math.random(1, #LETTERS)
            out[#out + 1] = LETTERS:sub(i, i)
        else out[#out + 1] = ch end
    end
    return table.concat(out):sub(1, 8):upper()
end

--- A plate not used by any owned vehicle (or the mileage table)
function GeneratePlate()
    for _ = 1, 50 do
        local plate = randomPlate()
        local taken = MySQL.scalar.await('SELECT 1 FROM hmrp_player_vehicles WHERE plate = ?', { plate })
        if not taken then return plate end
    end
    error('could not find a free plate')
end

---------------------------------------------------------------------------
-- Spawning
---------------------------------------------------------------------------
local function spawnVehicle(model, coords, plate, color)
    local hash = joaat(model)
    local info = VehiclesByModel[model]
    local vtype = info and CategoryType[info.category] or 'automobile'
    local veh = CreateVehicleServerSetter(hash, vtype, coords.x, coords.y, coords.z, coords.w)
    local timeout = GetGameTimer() + 5000
    while not DoesEntityExist(veh) do
        if GetGameTimer() > timeout then return nil end
        Wait(0)
    end
    if plate then SetVehicleNumberPlateText(veh, plate) end
    if color then SetVehicleColours(veh, color, color) end
    Entity(veh).state:set('fuel', 100.0, true)
    return veh
end

local function warpInto(src, veh)
    local ped = GetPlayerPed(src)
    local timeout = GetGameTimer() + 3000
    while GetVehiclePedIsIn(ped, false) ~= veh and GetGameTimer() < timeout do
        TaskWarpPedIntoVehicle(ped, veh, -1)
        Wait(100)
    end
end

--- Gives a vehicle to a character: stores it and, if they are online, delivers it.
--- Returns the plate, or nil and a reason.
local function giveVehicle(citizenid, model, price, color, src)
    local plate = GeneratePlate()
    local props = json.encode({ model = model, plate = plate, color1 = color, color2 = color })
    MySQL.insert.await(
        'INSERT INTO hmrp_player_vehicles (citizenid, plate, model, props, state, price) VALUES (?, ?, ?, ?, ?, ?)',
        { citizenid, plate, model, props, 'out', price or 0 })

    if GetResourceState('hmrp-hud') == 'started' then
        pcall(function() exports['hmrp-hud']:SetMileage(plate, 0) end)
    end

    if src then
        local veh = spawnVehicle(model, dealershipOf(model).delivery, plate, color)
        if not veh then
            -- nothing to hand over: undo the record so the buyer is refunded
            MySQL.query.await('DELETE FROM hmrp_player_vehicles WHERE plate = ?', { plate })
            error('vehicle did not spawn', 0)
        end
        Entity(veh).state:set('owner', citizenid, true)
        Entity(veh).state:set('mileage', 0.0, true)
        local info = VehiclesByModel[model]
        keys('GiveKeys', src, plate, info and info.label or model)
        warpInto(src, veh)
        TriggerClientEvent('hmrp-dealership:client:delivered', src, NetworkGetNetworkIdFromEntity(veh), plate)
    end
    return plate
end

---------------------------------------------------------------------------
-- Catalog
---------------------------------------------------------------------------
--- Each dealership's list, built once
local stock = {}
for id, shop in pairs(Config.Dealerships) do
    local list = {}
    for _, v in ipairs(Vehicles) do
        if shop.sells[v.category] then list[#list + 1] = v end
    end
    stock[id] = list
end

local function testDriveTime(shop)
    return Config.TestDrive.enabled and shop.seconds or false
end

callback('hmrp-dealership:server:open', function(src, id)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return nil end
    local shop = shopAt(src, id)
    if not shop then return nil, 'You are not at the dealership' end
    return {
        id = id,
        label = shop.label,
        kind = shop.sells.Boats and 'boat' or (shop.sells.Planes or shop.sells.Helicopters) and 'air' or 'car',
        categories = shop.categories,
        vehicles = stock[id],
        colors = Config.Colors,
        cash = p.Functions.GetMoney('cash'),
        bank = p.Functions.GetMoney('bank'),
        payment = Config.Payment,
        testDrive = testDriveTime(shop),
    }
end)

callback('hmrp-dealership:server:buy', function(src, id, model, color, method)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return false, 'No character' end
    if busy[src] then return false, 'Please wait' end
    if testDrives[src] then return false, 'Finish your test drive first' end
    local shop = shopAt(src, id)
    if not shop then return false, 'You are not at the dealership' end

    local info = forSale(shop, model)
    if not info then return false, 'That vehicle is not for sale here' end
    if not hasLicence(src, shop) then return false, 'You need a valid license to buy this' end
    if not validColor[tonumber(color)] then color = Config.Colors[1].id end
    color = tonumber(color)
    if not (method == 'cash' or method == 'bank') or not Config.Payment[method] then
        return false, 'Choose how to pay'
    end
    if p.Functions.GetMoney(method) < info.price then
        return false, ('You need %s'):format('$' .. HMRP.Shared.CommaValue(info.price))
    end

    busy[src] = true
    local ok, res = pcall(function()
        if not p.Functions.RemoveMoney(method, info.price, 'vehicle-purchase') then
            error('payment failed', 0)
        end
        local okGive, plate = pcall(giveVehicle, p.PlayerData.citizenid, model, info.price, color, src)
        if not okGive then
            p.Functions.AddMoney(method, info.price, 'vehicle-refund')
            error(plate, 0)
        end
        return plate
    end)
    busy[src] = nil

    if not ok then
        print(('^1[hmrp-dealership] purchase by %s failed: %s^7'):format(src, res))
        return false, res == 'payment failed' and 'Payment failed' or 'The purchase could not be completed'
    end
    notify(src, ('You bought a %s. Plate: %s'):format(info.label, res), 'success')
    return true, res
end)

---------------------------------------------------------------------------
-- Test drives
---------------------------------------------------------------------------
local function endTestDrive(src, reason)
    local t = testDrives[src]
    if not t then return end
    testDrives[src] = nil
    if DoesEntityExist(t.veh) then DeleteEntity(t.veh) end
    keys('RemoveTempKeys', src, 'TESTDRVE')
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        local back = Config.Dealerships[t.shop].ped.coords
        SetEntityCoords(ped, back.x - 1.5, back.y, back.z, false, false, false, false)
    end
    TriggerClientEvent('hmrp-dealership:client:testDriveEnded', src, reason)
end

callback('hmrp-dealership:server:testDrive', function(src, id, model, color)
    if not HMRP.Functions.GetPlayer(src) then return false end
    if testDrives[src] then return false, 'You are already on a test drive' end
    local shop = shopAt(src, id)
    if not shop then return false, 'You are not at the dealership' end
    local seconds = testDriveTime(shop)
    if not seconds then return false, 'Test drives are not offered here' end
    if not forSale(shop, model) then return false, 'That vehicle is not for sale here' end
    if not hasLicence(src, shop) then return false, 'You need a valid license to try this' end
    color = validColor[tonumber(color)] and tonumber(color) or nil

    local veh = spawnVehicle(model, shop.testDrive, 'TESTDRVE', color)
    if not veh then return false, 'The vehicle could not be brought out' end
    Entity(veh).state:set('testDrive', src, true)
    testDrives[src] = { veh = veh, ends = os.time() + seconds, shop = id }
    keys('GiveTempKeys', src, 'TESTDRVE')
    warpInto(src, veh)
    return true, NetworkGetNetworkIdFromEntity(veh), seconds
end)

RegisterNetEvent('hmrp-dealership:server:endTestDrive', function()
    endTestDrive(source, 'ended')
end)

-- Ends test drives that run out even if the client never reports back
CreateThread(function()
    while true do
        Wait(1000)
        local now = os.time()
        for src, t in pairs(testDrives) do
            if now >= t.ends + 2 or not DoesEntityExist(t.veh) then endTestDrive(src, 'time') end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    busy[src] = nil
    local t = testDrives[src]
    if t then
        testDrives[src] = nil
        if DoesEntityExist(t.veh) then DeleteEntity(t.veh) end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, t in pairs(testDrives) do
        if DoesEntityExist(t.veh) then DeleteEntity(t.veh) end
    end
end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('givecar', 'Give a player an owned vehicle (admin)',
    { { name = 'id', help = 'Server ID' }, { name = 'model', help = 'Spawn name' } }, 'admin',
    function(src, args)
        local target = tonumber(args[1])
        local model = tostring(args[2] or ''):lower()
        local p = target and HMRP.Functions.GetPlayer(target)
        if not p then return notify(src, 'That player is not online', 'error') end
        if model == '' then return notify(src, 'Give a model name', 'error') end
        CreateThread(function()
            while not DBReady do Wait(50) end
            local ok, plate = pcall(function()
                -- spawn next to the target, not at the dealership
                local plate = GeneratePlate()
                local props = json.encode({ model = model, plate = plate })
                MySQL.insert.await('INSERT INTO hmrp_player_vehicles (citizenid, plate, model, props, state, price) VALUES (?, ?, ?, ?, ?, 0)',
                    { p.PlayerData.citizenid, plate, model, props, 'out' })
                local ped = GetPlayerPed(target)
                local c = GetEntityCoords(ped)
                local veh = spawnVehicle(model, vector4(c.x, c.y, c.z, GetEntityHeading(ped)), plate)
                if not veh then
                    MySQL.query.await('DELETE FROM hmrp_player_vehicles WHERE plate = ?', { plate })
                    error('invalid model ' .. model, 0)
                end
                Entity(veh).state:set('owner', p.PlayerData.citizenid, true)
                keys('GiveKeys', target, plate, (VehiclesByModel[model] or {}).label or model)
                warpInto(target, veh)
                return plate
            end)
            if not ok then
                print(('^1[hmrp-dealership] givecar failed: %s^7'):format(plate))
                return notify(src, 'Could not give that vehicle', 'error')
            end
            notify(src, ('Gave %s (%s) to %s'):format(model, plate, target), 'success')
            notify(target, ('You were given a %s. Plate: %s'):format(model, plate), 'success')
        end)
    end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
--- exports['hmrp-dealership']:GetVehicles(citizenid, function(rows) end)
exports('GetVehicles', function(citizenid, cb)
    CreateThread(function()
        while not DBReady do Wait(50) end
        cb(MySQL.query.await('SELECT * FROM hmrp_player_vehicles WHERE citizenid = ?', { citizenid }) or {})
    end)
end)

exports('GeneratePlate', function() return GeneratePlate() end)
exports('GiveVehicle', function(citizenid, model, price)
    if not DBReady then return nil end
    return giveVehicle(citizenid, model, price or 0, nil, nil)
end)
