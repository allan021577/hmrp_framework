-- Tuning: engine swaps, ECU/handling tune, stance, nitrous. Saved per plate.
-- Entity(veh).state.tuning = { swap, tune = {...}, stance = {...}, nitrous = true }
-- Entity(veh).state.nitro  = bottle level 0-100 (only when nitrous is installed)

CreateThread(function()
    while not DBReady do Wait(50) end
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_vehicle_tuning` (
          `plate` VARCHAR(12) NOT NULL,
          `data` LONGTEXT NOT NULL,
          `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          PRIMARY KEY (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    TuningReady = true
end)

SwapById = {}
for _, s in ipairs(Config.EngineSwaps) do SwapById[s.id] = s end

local TUNE_KEYS = { ecu = { 0, 10 }, gearing = { -10, 10 }, brakeBias = { -10, 10 }, gripBias = { -10, 10 }, suspension = { -10, 10 }, antiRoll = { -10, 10 } }
local STANCE_KEYS = { camberF = { -10, 10 }, camberR = { -10, 10 }, trackF = { -10, 10 }, trackR = { -10, 10 }, height = { -10, 10 } }

local function clampTable(t, keys)
    local out, any = {}, false
    if type(t) ~= 'table' then return nil end
    for k, range in pairs(keys) do
        local v = math.floor(tonumber(t[k]) or 0)
        v = math.max(range[1], math.min(range[2], v))
        if v ~= 0 then out[k], any = v, true end
    end
    return any and out or nil
end

local function cleanTuning(d)
    d = type(d) == 'table' and d or {}
    local out = {
        swap = SwapById[d.swap] and d.swap or nil,
        tune = clampTable(d.tune, TUNE_KEYS),
        stance = clampTable(d.stance, STANCE_KEYS),
        nitrous = d.nitrous == true or nil,
    }
    if type(d.tune) == 'table' and d.tune.launch then out.tune = out.tune or {} out.tune.launch = true end
    return out
end

---------------------------------------------------------------------------
-- Cache and persistence
---------------------------------------------------------------------------
local cache = {}        -- [plate] = { data = {..., nitro = n}, owned, dirty }
local serverSet = {}    -- [plate] = true while the server itself sets 'nitro'

local function loadTuning(plate)
    if cache[plate] then return cache[plate] end
    while not TuningReady do Wait(50) end
    local owned = MySQL.scalar.await('SELECT 1 FROM hmrp_player_vehicles WHERE plate = ?', { plate }) ~= nil
    local data = {}
    if owned then
        local raw = MySQL.scalar.await('SELECT data FROM hmrp_vehicle_tuning WHERE plate = ?', { plate })
        local ok, decoded = pcall(json.decode, raw or '')
        if ok and type(decoded) == 'table' then data = decoded end
    end
    local nitro = tonumber(data.nitro)
    data = cleanTuning(data)
    if data.nitrous then data.nitro = math.max(0, math.min(100, nitro or 0)) end
    cache[plate] = { data = data, owned = owned, dirty = false }
    return cache[plate]
end

local function save(plate)
    local c = cache[plate]
    if not c or not c.owned then return end
    c.dirty = false
    MySQL.prepare.await('INSERT INTO hmrp_vehicle_tuning (plate, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)',
        { plate, json.encode(c.data) })
end

local function publicTuning(data)
    return { swap = data.swap, tune = data.tune, stance = data.stance, nitrous = data.nitrous }
end

local function setNitroState(veh, plate, value)
    serverSet[plate] = true
    Entity(veh).state:set('nitro', value, true)
    serverSet[plate] = nil
end

--- Puts the saved tuning on a vehicle's state bags
function ApplyTuningState(veh)
    local plate = PlateOf(veh)
    if not plate then return end
    local c = loadTuning(plate)
    if not DoesEntityExist(veh) then return end
    local d = c.data
    if d.swap or d.tune or d.stance or d.nitrous then
        Entity(veh).state:set('tuning', publicTuning(d), true)
    end
    if d.nitrous then setNitroState(veh, plate, d.nitro or 0) end
end

function GetTuning(veh)
    local plate = PlateOf(veh)
    return plate and loadTuning(plate).data or {}
end

function SetTuning(veh, data, nitro)
    local plate = PlateOf(veh)
    if not plate then return end
    local c = loadTuning(plate)
    local clean = cleanTuning(data)
    if clean.nitrous then clean.nitro = math.max(0, math.min(100, tonumber(nitro) or c.data.nitro or 0)) end
    c.data = clean
    save(plate)
    Entity(veh).state:set('tuning', (clean.swap or clean.tune or clean.stance or clean.nitrous) and publicTuning(clean) or nil, true)
    setNitroState(veh, plate, clean.nitrous and clean.nitro or nil)
end

RegisterNetEvent('hmrp-mechanic:server:init', function(netId)
    local src = source
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 15.0 then return end
    CreateThread(function() ApplyTuningState(veh) end)
end)

-- The driver's client lowers 'nitro' while boosting; it may never raise it
AddStateBagChangeHandler('nitro', nil, function(bagName, _, value)
    local ent = GetEntityFromStateBagName(bagName)
    if not ent or ent == 0 then return end
    local plate = PlateOf(ent)
    local c = plate and cache[plate]
    if not c or serverSet[plate] or not c.data.nitrous then return end
    value = tonumber(value)
    local current = c.data.nitro or 0
    if not value or value > current + 0.01 then
        SetTimeout(0, function() if DoesEntityExist(ent) then setNitroState(ent, plate, current) end end)
        return
    end
    c.data.nitro = math.max(0, value)
    c.dirty = true
end)

CreateThread(function()
    while true do
        Wait(60000)
        for plate, c in pairs(cache) do
            if c.dirty then pcall(save, plate) end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for plate, c in pairs(cache) do if c.dirty then pcall(save, plate) end end
end)

AddEventHandler('entityRemoved', function(ent)
    if GetEntityType(ent) ~= 2 then return end
    local plate = PlateOf(ent)
    local c = plate and cache[plate]
    if c then
        if c.dirty then pcall(save, plate) end
        cache[plate] = nil
    end
end)

--- ECU tuning wears the drivetrain faster (used by the wear event)
function WearFactor(veh, part)
    local t = Entity(veh).state.tuning
    local ecu = type(t) == 'table' and type(t.tune) == 'table' and tonumber(t.tune.ecu) or 0
    if ecu > 0 and (part == 'transmission' or part == 'clutch' or part == 'radiator') then
        return 1 + ecu * Config.Tuning.ecu.wear
    end
    return 1.0
end

---------------------------------------------------------------------------
-- Tuning laptop
---------------------------------------------------------------------------
local function tuningPerms(src, veh)
    local job = Job(src)
    local grade = job and IsBusiness(job.name) and job.onDuty and job.grade or -1
    -- swaps and nitrous need a bay at one of the mechanic's own business's shops
    local bay = BayAt(GetEntityCoords(veh))
    local inBay = bay ~= nil and job ~= nil and ShopJob(bay) == job.name
    return {
        tune = grade >= Config.Grades.tuning,
        swap = grade >= Config.Grades.swap and inBay,
        nitrous = grade >= Config.Grades.nitrous and inBay,
        swapGrade = grade >= Config.Grades.swap,
        nitrousGrade = grade >= Config.Grades.nitrous,
        inBay = inBay,
    }
end

MechCallback('hmrp-mechanic:server:laptopOpen', function(src, netId)
    if not IsMechanic(src) then return nil, 'You need to be an on-duty mechanic' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return nil, 'Get closer to the vehicle' end
    local perms = tuningPerms(src, veh)
    if not (perms.tune or perms.swapGrade or perms.nitrousGrade) then return nil, 'You need a higher grade to use the laptop' end
    if Inv:GetItemCount(src, Config.Tuning.item) < 1 then return nil, 'You need a tuning laptop' end
    local d = GetTuning(veh)
    local swaps = {}
    for _, s in ipairs(Config.EngineSwaps) do
        swaps[#swaps + 1] = { id = s.id, label = s.label, power = s.power, price = s.price }
    end
    return {
        plate = PlateOf(veh),
        tuning = publicTuning(d),
        nitro = d.nitro,
        perms = perms,
        swaps = swaps,
        labour = Config.Tuning.labour,
        partsCost = Config.PartsCost,
        balance = HMRP.Functions.GetSocietyBalance(BusinessOf(src)) or 0,
        customers = NearbyCustomers(src, veh),
        kits = Inv:GetItemCount(src, Config.Nitrous.kit),
        history = GetHistory(PlateOf(veh) or '', 10),
    }
end)

local function same(a, b) return json.encode(a or {}) == json.encode(b or {}) end

MechCallback('hmrp-mechanic:server:laptopSave', function(src, netId, wanted, payment)
    if not IsMechanic(src) then return false, 'You need to be an on-duty mechanic' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    local perms = tuningPerms(src, veh)
    local cur = GetTuning(veh)
    wanted = cleanTuning(type(wanted) == 'table' and wanted or {})
    wanted.nitrous = cur.nitrous       -- nitrous has its own install/remove

    local tuneChanged = not same(cur.tune, wanted.tune) or not same(cur.stance, wanted.stance)
    local swapChanged = cur.swap ~= wanted.swap
    if not tuneChanged and not swapChanged then return false, 'Nothing changed' end
    if tuneChanged and not perms.tune then return false, 'You need a higher grade to tune' end
    if swapChanged and not perms.swap then
        return false, perms.swapGrade and 'Engine swaps need the vehicle in a shop bay' or 'You need a higher grade for engine swaps'
    end

    local plate = PlateOf(veh) or '?'
    local swapPrice = (swapChanged and wanted.swap) and SwapById[wanted.swap].price or 0
    local parts = math.floor(swapPrice * Config.PartsCost)
    if parts > 0 and not SocietyCharge(parts, ('Engine for %s'):format(plate), BusinessOf(src)) then
        return false, ('The shop cannot afford the engine ($%s)'):format(HMRP.Shared.CommaValue(parts))
    end
    local total = swapPrice + (tuneChanged and Config.Tuning.labour or 0)

    SetTuning(veh, wanted, cur.nitro)

    local done = {}
    if swapChanged then
        local label = wanted.swap and SwapById[wanted.swap].label or 'stock engine'
        done[#done + 1] = 'Engine: ' .. label
        AddHistory(plate, 'swap', ('Engine swapped to %s'):format(label), swapPrice, src)
        Log(src, 'Engine swap', ('%s -> %s'):format(plate, label))
    end
    if tuneChanged then
        AddHistory(plate, 'tune', 'Tune and stance adjusted', Config.Tuning.labour, src)
        done[#done + 1] = 'Tune saved'
    end

    local msg = table.concat(done, ', ')
    payment = type(payment) == 'table' and payment or {}
    if payment.customer and total > 0 then
        local sent, name = InvoicePlayer(src, payment.customer, total, ('Tuning on %s'):format(plate))
        if sent then msg = msg .. ('. %s was invoiced $%s'):format(name, HMRP.Shared.CommaValue(total)) end
    end
    if parts > 0 then msg = msg .. ('. Engine cost the shop $%s'):format(HMRP.Shared.CommaValue(parts)) end
    return true, msg, publicTuning(GetTuning(veh))
end)

---------------------------------------------------------------------------
-- Nitrous: install/remove (mechanic, bay) and refill (anyone, bottle)
---------------------------------------------------------------------------
local working = {}      -- [src] = { what, netId, started, time }

local function startJob(src, what, netId, time)
    working[src] = { what = what, netId = netId, started = GetGameTimer(), time = time }
end

local function finishJob(src, what, netId)
    local w = working[src]
    working[src] = nil
    if not w or w.what ~= what or w.netId ~= netId then return nil end
    if GetGameTimer() - w.started < w.time - 1500 then return nil end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return nil end
    return veh
end

MechCallback('hmrp-mechanic:server:nitrousStart', function(src, netId, action)
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    local perms = tuningPerms(src, veh)
    if not perms.nitrous then
        return false, perms.nitrousGrade and 'Nitrous is fitted in a shop bay' or 'You need a higher grade to fit nitrous'
    end
    local cur = GetTuning(veh)
    if GetVehicleType(veh) ~= 'automobile' and GetVehicleType(veh) ~= 'bike' then return false, 'Nitrous cannot be fitted to this' end
    if action == 'install' then
        if cur.nitrous then return false, 'Nitrous is already fitted' end
        if Inv:GetItemCount(src, Config.Nitrous.kit) < 1 then return false, 'You need a nitrous kit' end
    elseif action == 'remove' then
        if not cur.nitrous then return false, 'There is no nitrous fitted' end
    else
        return false
    end
    startJob(src, 'nitrous_' .. action, netId, Config.Nitrous.installTime)
    return true, Config.Nitrous.installTime
end)

MechCallback('hmrp-mechanic:server:nitrousFinish', function(src, netId, action)
    local veh = finishJob(src, 'nitrous_' .. tostring(action), netId)
    if not veh then return false, 'Failed' end
    local cur = GetTuning(veh)
    local plate = PlateOf(veh) or '?'
    if action == 'install' then
        if cur.nitrous then return false, 'Nitrous is already fitted' end
        if not Inv:RemoveItem(src, Config.Nitrous.kit, 1) then return false, 'You need a nitrous kit' end
        cur.nitrous = true
        SetTuning(veh, cur, 100)
        AddHistory(plate, 'nitrous', 'Nitrous kit fitted (full bottle)', 0, src)
        Log(src, 'Nitrous', plate .. ' fitted')
        return true, 'Nitrous fitted with a full bottle'
    else
        if not cur.nitrous then return false, 'There is no nitrous fitted' end
        cur.nitrous = nil
        SetTuning(veh, cur)
        if Config.Nitrous.removeRefund then Inv:AddItem(src, Config.Nitrous.kit, 1) end
        AddHistory(plate, 'nitrous', 'Nitrous kit removed', 0, src)
        return true, 'Nitrous removed'
    end
end)

Inv:RegisterUsableItem(Config.Nitrous.bottle, function(src)
    TriggerClientEvent('hmrp-mechanic:client:useBottle', src, Config.Nitrous.refillTime)
end)

Inv:RegisterUsableItem(Config.Tuning.item, function(src)
    if not IsMechanic(src) then return Notify(src, 'You need to be an on-duty mechanic', 'error') end
    TriggerClientEvent('hmrp-mechanic:client:openLaptop', src)
end)

AddEventHandler('onResourceStart', function(res)
    if res ~= 'hmrp-inventory' then return end
    SetTimeout(1000, function()
        Inv:RegisterUsableItem(Config.Nitrous.bottle, function(src)
            TriggerClientEvent('hmrp-mechanic:client:useBottle', src, Config.Nitrous.refillTime)
        end)
        Inv:RegisterUsableItem(Config.Tuning.item, function(src)
            if not IsMechanic(src) then return Notify(src, 'You need to be an on-duty mechanic', 'error') end
            TriggerClientEvent('hmrp-mechanic:client:openLaptop', src)
        end)
    end)
end)

MechCallback('hmrp-mechanic:server:refillStart', function(src, netId)
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    local cur = GetTuning(veh)
    if not cur.nitrous then return false, 'This vehicle has no nitrous fitted' end
    if (cur.nitro or 0) >= 99 then return false, 'The bottle is already full' end
    if Inv:GetItemCount(src, Config.Nitrous.bottle) < 1 then return false, 'You need a nitrous bottle' end
    startJob(src, 'refill', netId, Config.Nitrous.refillTime)
    return true, Config.Nitrous.refillTime
end)

MechCallback('hmrp-mechanic:server:refillFinish', function(src, netId)
    local veh = finishJob(src, 'refill', netId)
    if not veh then return false, 'Failed' end
    local cur = GetTuning(veh)
    if not cur.nitrous then return false, 'This vehicle has no nitrous fitted' end
    if not Inv:RemoveItem(src, Config.Nitrous.bottle, 1) then return false, 'You need a nitrous bottle' end
    local plate = PlateOf(veh)
    loadTuning(plate).data.nitro = 100
    save(plate)
    setNitroState(veh, plate, 100)
    return true, 'Nitrous refilled'
end)

AddEventHandler('playerDropped', function() working[source] = nil end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('setnitro', 'Fit nitrous and set the bottle on the vehicle you are in (admin)', { { name = 'amount', help = '0-100, or off' } }, 'admin', function(src, args)
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 then return Notify(src, 'Get in a vehicle', 'error') end
    CreateThread(function()
        local cur = GetTuning(veh)
        if args[1] == 'off' then
            cur.nitrous = nil
            SetTuning(veh, cur)
            return Notify(src, 'Nitrous removed', 'success')
        end
        cur.nitrous = true
        SetTuning(veh, cur, math.max(0, math.min(100, tonumber(args[1]) or 100)))
        Notify(src, 'Nitrous set', 'success')
    end)
end)

HMRP.Functions.AddCommand('cleartuning', 'Remove engine swap, tune, stance and nitrous from the vehicle you are in (admin)', {}, 'admin', function(src)
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 then return Notify(src, 'Get in a vehicle', 'error') end
    CreateThread(function()
        SetTuning(veh, {})
        Log(src, 'Clear tuning', PlateOf(veh) or '?')
        Notify(src, 'Tuning cleared', 'success')
    end)
end)

exports('GetTuning', function(veh) return GetTuning(veh) end)
exports('SetTuning', function(veh, data, nitro) SetTuning(veh, data, nitro) end)
