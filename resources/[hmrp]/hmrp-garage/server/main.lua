-- Garages: store and take out owned vehicles (hmrp_player_vehicles), impound.
-- Vehicle states: 'garaged' (garage = id), 'out' (in the world), 'impound'.

DBReady = false

CreateThread(function()
    -- Same table hmrp-dealership creates; whichever starts first makes it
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

function Notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

--- Soft link to hmrp-vehiclekeys (does nothing if it isn't running)
function Keys(fn, ...)
    if GetResourceState('hmrp-vehiclekeys') ~= 'started' then return end
    local args = table.pack(...)
    pcall(function() exports['hmrp-vehiclekeys'][fn](nil, table.unpack(args, 1, args.n)) end)
end

--- Like CreateCallback, but runs in its own thread once the table exists
function GarageCallback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-garage] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

function CitizenId(src)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.PlayerData.citizenid, p
end

---------------------------------------------------------------------------
-- Vehicle names and spawn types, read from hmrp-dealership's catalog if present
---------------------------------------------------------------------------
local catalog, categoryType = {}, {}
local function loadCatalog()
    local src = LoadResourceFile('hmrp-dealership', 'shared/vehicles.lua')
    if not src then return end
    local env = { ipairs = ipairs, pairs = pairs }
    local chunk = load(src, '@hmrp-dealership/shared/vehicles.lua', 't', env)
    if chunk and pcall(chunk) then
        catalog = env.VehiclesByModel or {}
        categoryType = env.CategoryType or {}
    end
end
CreateThread(loadCatalog)

function VehicleLabel(model)
    local info = catalog[model]
    if info then return info.label end
    model = tostring(model or '')
    return model:sub(1, 1):upper() .. model:sub(2)
end

local function spawnType(row, props)
    if props and type(props.vtype) == 'string' then return props.vtype end
    local info = catalog[row.model]
    return info and categoryType[info.category] or 'automobile'
end

local KIND = { boat = 'boat', submarine = 'boat', heli = 'air', plane = 'air', blimp = 'air' }

--- 'car', 'boat' or 'air'
function KindOf(row)
    local ok, props = pcall(json.decode, row.props or '')
    return KIND[spawnType(row, ok and type(props) == 'table' and props or nil)] or 'car'
end

function GarageKind(id)
    local g = Config.Garages[id]
    return g and (g.kind or 'car') or 'car'
end

local KIND_PLACE = { boat = 'a marina', air = 'a hangar', car = 'a garage' }

---------------------------------------------------------------------------
-- Finding vehicles in the world
---------------------------------------------------------------------------
function PlateOf(veh)
    local p = GetVehicleNumberPlateText(veh)
    if not p then return nil end
    p = p:gsub('^%s+', ''):gsub('%s+$', '')
    return p ~= '' and p:upper() or nil
end

function FindVehicle(plate)
    plate = tostring(plate or ''):upper()
    for _, veh in ipairs(GetAllVehicles()) do
        if DoesEntityExist(veh) and PlateOf(veh) == plate then return veh end
    end
    return nil
end

function VehicleOccupied(veh)
    for seat = -1, 6 do
        local ped = GetPedInVehicleSeat(veh, seat)
        if ped and ped ~= 0 then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------
local SELECT = 'SELECT *, TIMESTAMPDIFF(SECOND, purchased_at, NOW()) AS age FROM hmrp_player_vehicles '

--- A vehicle marked 'out' that is no longer in the world goes to the impound.
--- (Just-bought vehicles get a minute to appear.)
ValetBusy = ValetBusy or {}

function Resolve(row)
    if row.state == 'out' and not ValetBusy[row.plate] then
        local veh = FindVehicle(row.plate)
        if veh then
            row.entity = veh
        elseif (tonumber(row.age) or 999) > 60 then
            MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'impound', garage = NULL WHERE id = ? AND state = 'out'", { row.id })
            row.state, row.garage = 'impound', nil
        end
    end
    return row
end

function GetOwnedVehicles(citizenid)
    local rows = MySQL.query.await(SELECT .. 'WHERE citizenid = ? ORDER BY id', { citizenid }) or {}
    for _, r in ipairs(rows) do Resolve(r) end
    return rows
end

function GetOwnedVehicle(citizenid, plate)
    local row = MySQL.single.await(SELECT .. 'WHERE citizenid = ? AND plate = ?', { citizenid, tostring(plate or ''):upper() })
    return row and Resolve(row)
end

function DecodeProps(row)
    local ok, props = pcall(json.decode, row.props or '')
    props = ok and type(props) == 'table' and props or {}
    props.plate = row.plate
    props.model = row.model
    props.fuel = row.fuel
    props.engineHealth = row.engine
    props.bodyHealth = row.body
    return props
end

function LocationLabel(row)
    if row.state == 'garaged' then
        local g = Config.Garages[row.garage]
        return g and g.label or 'Garage'
    elseif row.state == 'impound' then
        local kind = KindOf(row)
        if kind ~= 'car' then return ('Impounded (recover at %s)'):format(KIND_PLACE[kind]) end
        return Config.Impound.label
    elseif row.state == 'workshop' then
        local shop = GetResourceState('hmrp-mechanic') == 'started' and exports['hmrp-mechanic']:GetShop(row.garage)
        return shop and shop.label or 'At the mechanic'
    end
    return 'Out'
end

--- Data for the UIs (no entity handles)
function PublicRow(row)
    local fuel = row.fuel
    if row.entity and type(Entity(row.entity).state.fuel) == 'number' then fuel = Entity(row.entity).state.fuel end
    return {
        plate = row.plate, model = row.model, label = VehicleLabel(row.model),
        state = row.state, garage = row.garage, location = LocationLabel(row),
        fuel = math.floor(fuel or 0),
        engine = math.floor(((row.entity and GetVehicleEngineHealth(row.entity)) or row.engine or 1000) / 10),
        body = math.floor(((row.entity and GetVehicleBodyHealth(row.entity)) or row.body or 1000) / 10),
        occupied = row.entity and VehicleOccupied(row.entity) or false,
    }
end

---------------------------------------------------------------------------
-- Spawning
---------------------------------------------------------------------------
local function spotFree(c)
    local pos = vector3(c.x, c.y, c.z)
    for _, veh in ipairs(GetAllVehicles()) do
        if #(GetEntityCoords(veh) - pos) < 3.0 then return false end
    end
    return true
end

function FreeSpot(spots)
    for _, s in ipairs(spots) do
        if spotFree(s) then return s end
    end
    return nil
end

--- Spawns an owned vehicle and marks it as out. Properties (mods, colours,
--- damage) are applied by whichever client owns the entity.
function SpawnOwned(row, coords)
    local props = DecodeProps(row)
    local veh = CreateVehicleServerSetter(joaat(row.model), spawnType(row, props), coords.x, coords.y, coords.z, coords.w)
    local timeout = GetGameTimer() + 5000
    while not DoesEntityExist(veh) do
        if GetGameTimer() > timeout then return nil end
        Wait(0)
    end
    SetVehicleNumberPlateText(veh, row.plate)
    local st = Entity(veh).state
    st:set('fuel', (tonumber(row.fuel) or 100) + 0.0, true)
    st:set('owner', row.citizenid, true)
    st:set('hmrpProps', props, true)
    MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'out', garage = NULL WHERE id = ?", { row.id })
    return veh
end

function WarpInto(src, veh)
    local ped = GetPlayerPed(src)
    local timeout = GetGameTimer() + 3000
    while GetVehiclePedIsIn(ped, false) ~= veh and GetGameTimer() < timeout do
        TaskWarpPedIntoVehicle(ped, veh, -1)
        Wait(100)
    end
end

---------------------------------------------------------------------------
-- Garage menu
---------------------------------------------------------------------------
local function nearPoint(src, p, dist)
    return #(GetEntityCoords(GetPlayerPed(src)) - vector3(p.x, p.y, p.z)) <= dist
end

local function atGarage(src, id)
    if id == 'impound' then return nearPoint(src, Config.Impound.ped, 10.0) end
    local g = Config.Garages[id]
    return g and (nearPoint(src, g.ped, 10.0) or nearPoint(src, g.coords, g.radius + 5.0))
end

GarageCallback('hmrp-garage:server:open', function(src, id)
    local cid, p = CitizenId(src)
    if not cid then return nil end
    if not atGarage(src, id) then return nil, 'You are not at this garage' end
    local isImpound = id == 'impound'
    local kind = isImpound and 'car' or GarageKind(id)
    local list = {}
    for _, row in ipairs(GetOwnedVehicles(cid)) do
        local r = PublicRow(row)
        local rk = KindOf(row)
        local impounded = row.state == 'impound' and rk == kind and (isImpound or kind ~= 'car')
        r.here = impounded or (not isImpound and row.state == 'garaged' and row.garage == id)
        r.fee = impounded and Config.Impound.fee or 0
        r.kind = rk
        list[#list + 1] = r
    end
    return {
        id = id,
        kind = kind,
        label = isImpound and Config.Impound.label or Config.Garages[id].label,
        impound = isImpound,
        fee = isImpound and Config.Impound.fee or 0,
        cash = p.Functions.GetMoney('cash'),
        bank = p.Functions.GetMoney('bank'),
        vehicles = list,
    }
end)

GarageCallback('hmrp-garage:server:takeOut', function(src, id, plate, method)
    local cid, p = CitizenId(src)
    if not cid then return false end
    if not atGarage(src, id) then return false, 'You are not at this garage' end
    local row = GetOwnedVehicle(cid, plate)
    if not row then return false, 'That is not your vehicle' end

    local isImpound = id == 'impound'
    local kind = isImpound and 'car' or GarageKind(id)
    local recover = false   -- a lost boat or aircraft, recovered at a marina or hangar
    local rk = KindOf(row)
    if rk ~= kind then
        local where = (rk == 'car' and row.state == 'impound') and ('the ' .. Config.Impound.label) or KIND_PLACE[rk]
        return false, ('Collect that at %s'):format(where)
    elseif isImpound then
        if row.state ~= 'impound' then return false, 'That vehicle is not in the impound' end
    elseif row.state == 'impound' and kind ~= 'car' then
        recover = true
    elseif row.state ~= 'garaged' or row.garage ~= id then
        return false, 'That vehicle is not stored here'
    end
    if FindVehicle(row.plate) or ValetBusy[row.plate] then return false, 'That vehicle is already out' end

    local spots = isImpound and Config.Impound.spawns or Config.Garages[id].spawns
    local spot = FreeSpot(spots)
    if not spot then return false, 'All the bays are blocked, move a vehicle first' end

    local fee = (isImpound or recover) and Config.Impound.fee or 0
    if fee > 0 then
        if method ~= 'cash' and method ~= 'bank' then return false, 'Choose how to pay' end
        if not p.Functions.RemoveMoney(method, fee, 'impound-fee') then return false, 'You cannot afford the fee' end
    end

    local veh = SpawnOwned(row, spot)
    if not veh then
        if fee > 0 then p.Functions.AddMoney(method, fee, 'impound-refund') end
        return false, 'The vehicle could not be brought out'
    end
    Keys('GiveKeys', src, row.plate, VehicleLabel(row.model))
    WarpInto(src, veh)
    return true, ('%s brought out'):format(VehicleLabel(row.model))
end)

-- Store the vehicle the player is in (or next to)
GarageCallback('hmrp-garage:server:store', function(src, id, netId, props)
    local cid = CitizenId(src)
    if not cid then return false end
    local g = Config.Garages[id]
    if not g then return false, 'Unknown garage' end
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return false, 'No vehicle' end
    if #(GetEntityCoords(veh) - g.coords) > g.radius + 5.0 then return false, 'Park inside the garage area' end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 8.0 then return false, 'You are too far from the vehicle' end

    local plate = PlateOf(veh)
    local row = plate and GetOwnedVehicle(cid, plate)
    if not row then return false, 'You do not own this vehicle' end
    if joaat(row.model) ~= GetEntityModel(veh) then return false, 'This vehicle does not match its papers' end
    local vkind = KIND[GetVehicleType(veh)] or 'car'
    if vkind ~= (g.kind or 'car') then return false, ('Store this at %s'):format(KIND_PLACE[vkind]) end
    for seat = 0, 6 do
        local ped = GetPedInVehicleSeat(veh, seat)
        if ped and ped ~= 0 then return false, 'Everyone needs to get out first' end
    end
    local driver = GetPedInVehicleSeat(veh, -1)
    if driver and driver ~= 0 and driver ~= GetPlayerPed(src) then return false, 'Someone else is driving' end

    props = type(props) == 'table' and props or {}
    props.plate, props.model = row.plate, row.model
    props.vtype = GetVehicleType(veh)
    local fuel = Entity(veh).state.fuel
    fuel = type(fuel) == 'number' and fuel or tonumber(props.fuel) or row.fuel
    local engine = math.max(0, math.min(1000, GetVehicleEngineHealth(veh)))
    local body = math.max(0, math.min(1000, GetVehicleBodyHealth(veh)))

    MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'garaged', garage = ?, props = ?, fuel = ?, engine = ?, body = ? WHERE id = ?",
        { id, json.encode(props), fuel, engine, body, row.id })
    DeleteEntity(veh)
    Keys('RemoveKeys', src, row.plate)
    return true, ('%s stored at %s'):format(VehicleLabel(row.model), g.label)
end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('impound', 'Send the vehicle you are in (or next to) to the impound', {}, 'admin', function(src)
    local ped = GetPlayerPed(src)
    local veh = GetVehiclePedIsIn(ped, false)
    if veh == 0 then
        local pos, best = GetEntityCoords(ped), nil
        for _, v in ipairs(GetAllVehicles()) do
            local d = #(GetEntityCoords(v) - pos)
            if d < 5.0 and (not best or d < best) then veh, best = v, d end
        end
    end
    if not veh or veh == 0 then return Notify(src, 'No vehicle nearby', 'error') end
    local plate = PlateOf(veh)
    DeleteEntity(veh)
    CreateThread(function()
        local n = plate and MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'impound', garage = NULL WHERE plate = ?", { plate }) or 0
        Notify(src, n > 0 and ('%s sent to the impound'):format(plate) or 'Vehicle removed (not owned)', 'success')
    end)
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('FindVehicle', FindVehicle)
--- exports['hmrp-garage']:GetVehicles(citizenid, function(rows) end)   rows have state/location
exports('GetVehicles', function(citizenid, cb)
    CreateThread(function()
        while not DBReady do Wait(50) end
        local out = {}
        for _, r in ipairs(GetOwnedVehicles(citizenid)) do out[#out + 1] = PublicRow(r) end
        cb(out)
    end)
end)
--- Put a vehicle straight into a garage or the impound (e.g. from a job script)
--- 'workshop' means booked in at a mechanic shop (garage = the shop id)
exports('SetVehicleState', function(plate, state, garage)
    if state ~= 'garaged' and state ~= 'impound' and state ~= 'out' and state ~= 'workshop' then return false end
    MySQL.update('UPDATE hmrp_player_vehicles SET state = ?, garage = ? WHERE plate = ?',
        { state, (state == 'garaged' or state == 'workshop') and garage or nil, tostring(plate):upper() })
    return true
end)
--- Spawn a stored vehicle somewhere (e.g. a job script). cb(entity or nil)
exports('SpawnStored', function(plate, coords, cb)
    CreateThread(function()
        while not DBReady do Wait(50) end
        local row = MySQL.single.await('SELECT * FROM hmrp_player_vehicles WHERE plate = ?', { tostring(plate):upper() })
        local veh = nil
        if row and not FindVehicle(row.plate) then veh = SpawnOwned(row, coords) end
        if cb then cb(veh) end
    end)
end)
