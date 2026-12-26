-- Workshop: car lifts, work orders (vehicles booked in at the shop) and towing.

CreateThread(function()
    while not DBReady do Wait(50) end
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_mechanic_workorders` (
          `id` INT NOT NULL AUTO_INCREMENT,
          `shop` VARCHAR(50) NOT NULL,
          `plate` VARCHAR(12) NOT NULL,
          `citizenid` VARCHAR(50) NOT NULL,
          `owner_name` VARCHAR(100) NULL,
          `vehicle` VARCHAR(100) NULL,
          `notes` VARCHAR(500) NULL,
          `status` VARCHAR(20) NOT NULL DEFAULT 'open',
          `price` INT NOT NULL DEFAULT 0,
          `created_by` VARCHAR(100) NULL,
          `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
          `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          PRIMARY KEY (`id`),
          KEY `shop` (`shop`, `status`),
          KEY `plate` (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
end)

local function garage(fn, ...)
    if GetResourceState('hmrp-garage') ~= 'started' then return nil end
    return exports['hmrp-garage'][fn](nil, ...)
end

local function keys(fn, ...)
    if GetResourceState('hmrp-vehiclekeys') ~= 'started' then return nil end
    return exports['hmrp-vehiclekeys'][fn](nil, ...)
end

local function occupied(veh)
    for seat = -1, 6 do
        local ped = GetPedInVehicleSeat(veh, seat)
        if ped and ped ~= 0 then return true end
    end
    return false
end

--- The shop the player is at (within 80 m of its blip)
--- The shop the player is at (within 80 m). Mechanics only get their own business's shops.
local function shopNear(src)
    local pos = PedCoords(src)
    local biz = BusinessOf(src)
    for id, shop in pairs(Config.Shops) do
        if (not biz or ShopJob(id) == biz) and #(pos - shop.blip.coords) <= 80.0 then return id, shop end
    end
    return nil
end

local function spotFree(c)
    for _, v in ipairs(GetAllVehicles()) do
        if #(GetEntityCoords(v) - vector3(c.x, c.y, c.z)) < 3.0 then return false end
    end
    return true
end

local function spawnStored(plate, coords)
    if GetResourceState('hmrp-garage') ~= 'started' then return nil end
    local p = promise.new()
    garage('SpawnStored', plate, coords, function(veh) p:resolve(veh or false) end)
    SetTimeout(10000, function() if p.state == 0 then p:resolve(false) end end)
    local veh = Citizen.Await(p)
    return veh or nil
end

---------------------------------------------------------------------------
-- Car lifts (moved by the server so everyone sees the same thing)
---------------------------------------------------------------------------
local lifted = {}       -- ['shop:index'] = vehicle entity
local liftBusy = {}

local function moveLift(veh, from, to)
    local steps = 40
    local x, y = from.x, from.y
    for i = 1, steps do
        if not DoesEntityExist(veh) then return end
        local z = from.z + (to - from.z) * (i / steps)
        SetEntityCoords(veh, x, y, z, false, false, false, false)
        Wait(math.floor(2500 / steps))
    end
end

MechCallback('hmrp-mechanic:server:lift', function(src, shopId, index)
    if not IsMechanic(src) then return false, 'You need to be an on-duty mechanic' end
    local shop = Config.Shops[shopId]
    if shop and not IsMechanic(src, nil, shopId) then return false, 'That is not your shop\'s lift' end
    local lift = shop and shop.lifts and shop.lifts[tonumber(index) or 0]
    if not lift then return false end
    if #(PedCoords(src) - lift.control) > 3.0 then return false, 'Use the lift controls' end
    local key = shopId .. ':' .. index
    if liftBusy[key] then return false, 'The lift is moving' end
    liftBusy[key] = true

    local res = table.pack(pcall(function()
        local veh = lifted[key]
        if veh and DoesEntityExist(veh) then
            if occupied(veh) then return false, 'Someone is in the vehicle' end
            local st = Entity(veh).state.lifted
            local base = type(st) == 'table' and st.z or lift.coords.z
            moveLift(veh, GetEntityCoords(veh), base)
            FreezeEntityPosition(veh, false)
            Entity(veh).state:set('lifted', nil, true)
            lifted[key] = nil
            return true, 'Lift lowered'
        end
        lifted[key] = nil
        local base = vector3(lift.coords.x, lift.coords.y, lift.coords.z)
        local best, bestDist
        for _, v in ipairs(GetAllVehicles()) do
            local d = #(GetEntityCoords(v) - base)
            if d < 2.5 and (not bestDist or d < bestDist) then best, bestDist = v, d end
        end
        if not best then return false, 'Park a vehicle on the lift first' end
        if occupied(best) then return false, 'Everyone has to get out first' end
        local vt = GetVehicleType(best)
        if vt ~= 'automobile' and vt ~= 'bike' then return false, 'That does not fit on the lift' end
        local pos = GetEntityCoords(best)
        FreezeEntityPosition(best, true)
        SetEntityHeading(best, lift.coords.w)
        Entity(best).state:set('lifted', { shop = shopId, index = index, z = pos.z }, true)
        lifted[key] = best
        moveLift(best, pos, pos.z + Config.Lifts.height)
        return true, 'Lift raised'
    end))
    liftBusy[key] = nil
    if not res[1] then print('^1[hmrp-mechanic] lift: ' .. tostring(res[2]) .. '^7') return false, 'The lift is stuck' end
    return res[2], res[3]
end)

---------------------------------------------------------------------------
-- Work orders
---------------------------------------------------------------------------
local function orderRow(id)
    return MySQL.single.await('SELECT * FROM hmrp_mechanic_workorders WHERE id = ?', { id })
end

local function ownerSrc(citizenid)
    local p = HMRP.Functions.GetPlayerByCitizenId(citizenid)
    return p and p.PlayerData.source or nil
end

local function notifyOwner(row, text)
    if not Config.WorkOrders.notifyOwner then return end
    local osrc = ownerSrc(row.citizenid)
    if osrc then PhoneNotify(osrc, Config.Shops[row.shop] and Config.Shops[row.shop].label or 'Mechanic', text, 'garage') end
end

--- Saves where the vehicle is (props, fuel, damage) and marks it as at the shop
local function storeAtShop(veh, plate, shopId, props)
    local row = MySQL.single.await('SELECT model, props FROM hmrp_player_vehicles WHERE plate = ?', { plate })
    if not row then return false end
    if type(props) == 'table' then
        local ok, old = pcall(json.decode, row.props or '')
        props.plate, props.model = plate, row.model
        props.vtype = (ok and type(old) == 'table' and old.vtype) or GetVehicleType(veh)
    end
    local fuel = Entity(veh).state.fuel
    MySQL.update.await([[UPDATE hmrp_player_vehicles SET props = COALESCE(?, props), fuel = ?, engine = ?, body = ?,
        state = 'workshop', garage = ? WHERE plate = ?]], {
        type(props) == 'table' and json.encode(props) or nil,
        type(fuel) == 'number' and math.floor(fuel) or 100,
        math.floor(GetVehicleEngineHealth(veh)), math.floor(GetVehicleBodyHealth(veh)),
        shopId, plate,
    })
    DeleteEntity(veh)
    return true
end

local function publicOrder(r)
    local veh = garage('FindVehicle', r.plate)
    return {
        id = r.id, plate = r.plate, owner = r.owner_name, vehicle = r.vehicle, notes = r.notes, status = r.status,
        price = r.price, by = r.created_by, at = r.created, out = veh ~= nil,
    }
end

MechCallback('hmrp-mechanic:server:workOrders', function(src)
    if not IsMechanic(src) then return nil, 'You need to be an on-duty mechanic' end
    local shopId, shop = shopNear(src)
    if not shopId then return nil, 'You are not at a shop' end
    local rows = MySQL.query.await([[SELECT *, UNIX_TIMESTAMP(created_at) AS created FROM hmrp_mechanic_workorders
        WHERE shop = ? AND status <> 'done' ORDER BY id DESC LIMIT 50]], { shopId }) or {}
    local list = {}
    for _, r in ipairs(rows) do list[#list + 1] = publicOrder(r) end
    return { shop = shop.label, orders = list, canManage = IsMechanic(src, Config.Grades.workOrders) }
end)

MechCallback('hmrp-mechanic:server:bookIn', function(src, netId, notes, props, label)
    if not IsMechanic(src, Config.Grades.workOrders) then return false, 'You cannot book vehicles in' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    local shopId = BayAt(GetEntityCoords(veh))
    if not shopId then return false, 'Bring the vehicle into a shop bay' end
    if not IsMechanic(src, Config.Grades.workOrders, shopId) then return false, 'That is not one of your shop\'s bays' end
    if occupied(veh) then return false, 'Everyone has to get out first' end
    if Entity(veh).state.lifted then return false, 'Lower the lift first' end
    local plate = PlateOf(veh)
    local row = plate and MySQL.single.await('SELECT citizenid, model FROM hmrp_player_vehicles WHERE plate = ?', { plate })
    if not row then return false, 'Only registered vehicles can be booked in' end
    if MySQL.scalar.await("SELECT 1 FROM hmrp_mechanic_workorders WHERE plate = ? AND status <> 'done'", { plate }) then
        return false, 'This vehicle already has an open work order'
    end
    local open = MySQL.scalar.await("SELECT COUNT(*) FROM hmrp_mechanic_workorders WHERE shop = ? AND status <> 'done'", { shopId }) or 0
    if open >= Config.WorkOrders.maxOpen then return false, 'The shop is full' end

    local owner = MySQL.single.await('SELECT firstname, lastname FROM hmrp_characters WHERE citizenid = ?', { row.citizenid })
    local ownerName = owner and ('%s %s'):format(owner.firstname, owner.lastname) or row.citizenid
    notes = tostring(notes or ''):sub(1, 500)
    label = tostring(label or row.model):sub(1, 100)

    if not storeAtShop(veh, plate, shopId, props) then return false, 'Could not store the vehicle' end
    local id = MySQL.insert.await([[INSERT INTO hmrp_mechanic_workorders (shop, plate, citizenid, owner_name, vehicle, notes, created_by)
        VALUES (?, ?, ?, ?, ?, ?, ?)]], { shopId, plate, row.citizenid, ownerName, label, notes, PlayerName(src) })
    AddHistory(plate, 'workorder', ('Booked in at %s%s'):format(Config.Shops[shopId].label, notes ~= '' and (': ' .. notes) or ''), 0, src)
    Log(src, 'Work order', ('#%s %s booked in at %s'):format(id, plate, shopId))
    notifyOwner({ citizenid = row.citizenid, shop = shopId }, ('Your %s (%s) was booked in for work'):format(label, plate))
    return true, ('Work order #%s created. The vehicle is stored at the shop'):format(id)
end)

MechCallback('hmrp-mechanic:server:orderAction', function(src, id, action, extra)
    if not IsMechanic(src, Config.Grades.workOrders) then return false, 'You cannot manage work orders' end
    local shopId, shop = shopNear(src)
    local r = orderRow(tonumber(id) or 0)
    if not r or r.shop ~= shopId or r.status == 'done' then return false, 'Work order not found' end
    extra = type(extra) == 'table' and extra or {}
    local veh = garage('FindVehicle', r.plate)

    if action == 'bringout' then
        if veh then return false, 'It is already out' end
        local state = MySQL.scalar.await('SELECT state FROM hmrp_player_vehicles WHERE plate = ?', { r.plate })
        if state ~= 'workshop' then return false, 'The vehicle is not at the shop any more' end
        local spot = shop.garage.spawn
        if not spotFree(spot) then return false, 'The drop-off spot is blocked' end
        local spawned = spawnStored(r.plate, spot)
        if not spawned then return false, 'The vehicle could not be brought out' end
        -- keep it marked as at the shop (no valet, not lost to the impound)
        MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'workshop', garage = ? WHERE plate = ?", { shopId, r.plate })
        keys('GiveTempKeys', src, r.plate)
        MySQL.update.await("UPDATE hmrp_mechanic_workorders SET status = 'working' WHERE id = ?", { r.id })
        return true, 'The vehicle is outside. You have temporary keys'
    elseif action == 'park' then
        if not veh then return false, 'It is already parked' end
        if #(GetEntityCoords(veh) - shop.blip.coords) > 80.0 then return false, 'Bring it back to the shop first' end
        if occupied(veh) then return false, 'Everyone has to get out first' end
        if Entity(veh).state.lifted then return false, 'Lower the lift first' end
        local given = VehicleFromNet(extra.netId)
        local props = (given == veh) and extra.props or nil
        if not storeAtShop(veh, r.plate, shopId, props) then return false, 'Could not store the vehicle' end
        keys('RemoveTempKeys', src, r.plate)
        return true, 'Parked at the shop'
    elseif action == 'ready' then
        if veh then return false, 'Park the vehicle first' end
        local price = math.max(0, math.min(1000000, math.floor(tonumber(extra.price) or 0)))
        MySQL.update.await("UPDATE hmrp_mechanic_workorders SET status = 'ready', price = ? WHERE id = ?", { price, r.id })
        local msg = 'Marked ready for collection'
        if price > 0 and InvoiceCitizen(src, r.citizenid, price, ('Work order #%s (%s)'):format(r.id, r.plate)) then
            msg = msg .. ('. The owner was invoiced $%s'):format(HMRP.Shared.CommaValue(price))
        end
        AddHistory(r.plate, 'workorder', ('Work order #%s finished%s'):format(r.id, r.notes and r.notes ~= '' and (': ' .. r.notes) or ''), price, src)
        notifyOwner(r, ('Your %s is ready to collect at %s'):format(r.vehicle or r.plate, shop.label))
        Log(src, 'Work order', ('#%s %s ready ($%s)'):format(r.id, r.plate, price))
        return true, msg
    elseif action == 'notes' then
        MySQL.update.await('UPDATE hmrp_mechanic_workorders SET notes = ? WHERE id = ?', { tostring(extra.notes or ''):sub(1, 500), r.id })
        return true, 'Notes saved'
    end
    return false
end)

-- Customers: collect at the shop's pickup point
local function atPickup(src)
    local pos = PedCoords(src)
    for id, shop in pairs(Config.Shops) do
        if shop.pickup and #(pos - shop.pickup) <= 3.0 then return id, shop end
    end
end

MechCallback('hmrp-mechanic:server:pickupList', function(src)
    local shopId, shop = atPickup(src)
    if not shopId then return nil, 'Go to the front desk' end
    local p = HMRP.Functions.GetPlayer(src)
    local rows = MySQL.query.await([[SELECT * FROM hmrp_mechanic_workorders WHERE shop = ? AND citizenid = ? AND status <> 'done' ORDER BY id DESC]],
        { shopId, p.PlayerData.citizenid }) or {}
    local list = {}
    for _, r in ipairs(rows) do list[#list + 1] = publicOrder(r) end
    return { shop = shop.label, orders = list }
end)

MechCallback('hmrp-mechanic:server:pickup', function(src, id)
    local shopId, shop = atPickup(src)
    if not shopId then return false, 'Go to the front desk' end
    local p = HMRP.Functions.GetPlayer(src)
    local r = orderRow(tonumber(id) or 0)
    if not r or r.shop ~= shopId or r.citizenid ~= p.PlayerData.citizenid or r.status == 'done' then return false, 'Work order not found' end
    if garage('FindVehicle', r.plate) then return false, 'A mechanic is working on it right now' end
    local state = MySQL.scalar.await('SELECT state FROM hmrp_player_vehicles WHERE plate = ?', { r.plate })
    if state ~= 'workshop' then
        MySQL.update.await("UPDATE hmrp_mechanic_workorders SET status = 'done' WHERE id = ?", { r.id })
        return false, 'The vehicle is no longer here'
    end
    local spot = shop.garage.spawn
    if not spotFree(spot) then return false, 'The drop-off spot is blocked, try again in a moment' end
    local veh = spawnStored(r.plate, spot)
    if not veh then return false, 'The vehicle could not be brought out' end
    MySQL.update.await("UPDATE hmrp_mechanic_workorders SET status = 'done' WHERE id = ?", { r.id })
    keys('GiveKeys', src, r.plate, r.vehicle)
    Log(src, 'Work order', ('#%s %s collected'):format(r.id, r.plate))
    return true, ('Your %s is outside'):format(r.vehicle or 'vehicle')
end)

---------------------------------------------------------------------------
-- Towing
---------------------------------------------------------------------------
local rewarded = {}     -- [plate] = os.time()

local function canTow(src)
    local job = Job(src)
    return job and Config.Towing.jobs[job.name] and job.onDuty or false
end

local CARRIERS = { [joaat('towtruck')] = true, [joaat('towtruck2')] = true }
for model in pairs(Config.Towing.flatbeds) do CARRIERS[joaat(model)] = true end

MechCallback('hmrp-mechanic:server:towImpound', function(src, netId, carrierNet)
    if not canTow(src) then return false, 'You are not allowed to impound vehicles' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 15.0 then return false, 'Get closer to the vehicle' end
    if #(GetEntityCoords(veh) - Config.Towing.impound.coords) > Config.Towing.impound.radius then
        return false, 'Bring it to the impound lot first'
    end
    if occupied(veh) then return false, 'Someone is in the vehicle' end
    local carrier = VehicleFromNet(carrierNet)
    if not carrier or not CARRIERS[GetEntityModel(carrier)] or #(GetEntityCoords(carrier) - GetEntityCoords(veh)) > 15.0 then
        return false, 'Load it onto a flatbed or tow truck first'
    end

    local plate = PlateOf(veh) or '?'
    if plate:sub(1, #Config.JobPlatePrefix) == Config.JobPlatePrefix then return false, 'That is a work vehicle' end
    local owned = MySQL.scalar.await('SELECT 1 FROM hmrp_player_vehicles WHERE plate = ?', { plate }) ~= nil
    if owned then garage('SetVehicleState', plate, 'impound') end
    DeleteEntity(veh)

    local reward = 0
    if not rewarded[plate] or os.time() - rewarded[plate] > Config.Towing.rewardCooldown then
        rewarded[plate] = os.time()
        reward = owned and Config.Towing.ownedReward or Config.Towing.reward
        local p = HMRP.Functions.GetPlayer(src)
        if reward > 0 and p then p.Functions.AddMoney('cash', reward, 'tow-impound') end
    end
    if owned then AddHistory(plate, 'tow', 'Towed to the impound', 0, src) end
    Log(src, 'Impound', ('%s (%s)'):format(plate, owned and 'owned' or 'unowned'))
    return true, reward > 0 and ('Impounded. You were paid $%s'):format(HMRP.Shared.CommaValue(reward)) or 'Impounded'
end)

---------------------------------------------------------------------------
-- History (tablet) and shop lookups
---------------------------------------------------------------------------
MechCallback('hmrp-mechanic:server:history', function(src, plate)
    if not IsMechanic(src) then return nil end
    return GetHistory(tostring(plate or ''):upper(), 30)
end)

exports('GetShop', function(id)
    local s = Config.Shops[id]
    return s and { label = s.label, coords = s.blip.coords } or nil
end)
exports('AddHistory', function(plate, kind, detail, amount) AddHistory(plate, kind, detail, amount) end)
