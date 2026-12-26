-- Mechanic: vehicle condition and wear, repairs, kits, parts orders, the shop
-- (duty, stashes, business), job vehicles.

DBReady = false
Inv = exports['hmrp-inventory']

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_vehicle_condition` (
          `plate` VARCHAR(12) NOT NULL,
          `data` LONGTEXT NOT NULL,
          `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
          PRIMARY KEY (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]])
    DBReady = true
end)

function Notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

--- CreateCallback that runs in its own thread once the database is ready
function MechCallback(name, fn)
    HMRP.Functions.CreateCallback(name, function(src, cb, ...)
        local args = table.pack(...)
        CreateThread(function()
            while not DBReady do Wait(50) end
            local res = table.pack(pcall(fn, src, table.unpack(args, 1, args.n)))
            if not res[1] then
                print(('^1[hmrp-mechanic] %s errored: %s^7'):format(name, res[2]))
                return cb(false, 'Something went wrong')
            end
            cb(table.unpack(res, 2, res.n))
        end)
    end)
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
function Job(src)
    local p = HMRP.Functions.GetPlayer(src)
    return p and p.PlayerData.job, p
end

--- The mechanic business the player works for (on or off duty), or nil
function BusinessOf(src)
    local job = Job(src)
    return job and IsBusiness(job.name) and job.name or nil
end

--- On duty at any mechanic business (and at least minGrade). With shopId: only if their business owns that shop.
function IsMechanic(src, minGrade, shopId)
    local job = Job(src)
    if not job or not IsBusiness(job.name) or not job.onDuty or (job.grade or 0) < (minGrade or 0) then return false end
    if shopId and ShopJob(shopId) ~= job.name then return false end
    return true
end

--- On-duty mechanics of one business, or of every business when job is nil
function MechanicsOnDuty(job)
    if job then return #HMRP.Functions.GetPlayersByJob(job, true) end
    local n = 0
    for name in pairs(Businesses) do n = n + #HMRP.Functions.GetPlayersByJob(name, true) end
    return n
end

function VehicleFromNet(netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
    return veh
end

function PlateOf(veh)
    local p = GetVehicleNumberPlateText(veh)
    if not p then return nil end
    p = p:gsub('^%s+', ''):gsub('%s+$', '')
    return p ~= '' and p:upper() or nil
end

function PedCoords(src) return GetEntityCoords(GetPlayerPed(src)) end

function DistanceTo(src, veh) return #(PedCoords(src) - GetEntityCoords(veh)) end

--- The shop bay (or self-service station) these coords are in
function BayAt(coords)
    for id, shop in pairs(Config.Shops) do
        for _, bay in ipairs(shop.bays) do
            if #(coords - bay.coords) <= bay.radius + 2.0 then return id, shop end
        end
    end
    return nil
end

--- Is this a shop bay or a self-service station? Returns true and the job that owns it.
function StationAt(coords)
    local id = BayAt(coords)
    if id then return true, ShopJob(id) end
    for _, s in ipairs(Config.SelfService.stations) do
        if #(coords - s.coords) <= s.radius + 2.0 then return true, s.job or Config.Job end
    end
    return false
end

--- The shop whose `key` point (duty, office, garage...) the player is at. With job: only that job's shops.
function NearShopPoint(src, key, dist, job)
    local pos = PedCoords(src)
    for id, shop in pairs(Config.Shops) do
        local c = shop[key]
        if c and (not job or ShopJob(id) == job) and #(pos - (c.point or c)) <= (dist or 3.0) then return id, shop end
    end
    return nil
end

--- Applies native fixes on whichever client owns the vehicle (so they sync)
function ApplyOnOwner(veh, what, fallbackSrc)
    local owner = NetworkGetEntityOwner(veh)
    local target = (owner and owner > 0) and owner or fallbackSrc
    if target then TriggerClientEvent('hmrp-mechanic:client:applyFix', target, NetworkGetNetworkIdFromEntity(veh), what) end
end

--- Takes money from a business's society account (the business of `job`, default Config.Job)
function SocietyCharge(amount, reason, job)
    if amount <= 0 then return true end
    return HMRP.Functions.RemoveSocietyMoney(job or Config.Job, amount, reason)
end

---------------------------------------------------------------------------
-- Condition (wear parts in Entity(veh).state.condition, 0-100)
---------------------------------------------------------------------------
local cache = {}        -- [plate] = { data = {}, owned = bool, dirty = bool }

local function fresh(min, max)
    local c = {}
    for _, part in ipairs(WearParts) do c[part] = math.random(min, max) + 0.0 end
    return c
end

local function loadCondition(plate)
    if cache[plate] then return cache[plate] end
    local owned = MySQL.scalar.await('SELECT 1 FROM hmrp_player_vehicles WHERE plate = ?', { plate }) ~= nil
    local data
    if owned then
        local raw = MySQL.scalar.await('SELECT data FROM hmrp_vehicle_condition WHERE plate = ?', { plate })
        local ok, decoded = pcall(json.decode, raw or '')
        data = ok and type(decoded) == 'table' and decoded or fresh(100, 100)
    else
        data = fresh(Config.Wear.npcCondition.min, Config.Wear.npcCondition.max)
    end
    for _, part in ipairs(WearParts) do data[part] = tonumber(data[part]) or 100.0 end
    cache[plate] = { data = data, owned = owned, dirty = false }
    return cache[plate]
end

function GetCondition(veh)
    local st = Entity(veh).state.condition
    if type(st) == 'table' then return st end
    local plate = PlateOf(veh)
    if not plate then return fresh(100, 100) end
    local c = loadCondition(plate)
    Entity(veh).state:set('condition', c.data, true)
    return c.data
end

function SetCondition(veh, data)
    local plate = PlateOf(veh)
    for _, part in ipairs(WearParts) do data[part] = math.max(0.0, math.min(100.0, (tonumber(data[part]) or 100.0) + 0.0)) end
    Entity(veh).state:set('condition', data, true)
    if plate then
        local c = cache[plate] or loadCondition(plate)
        c.data = data
        c.dirty = true
    end
end

function SetPart(veh, part, value)
    local data = GetCondition(veh)
    data[part] = value
    SetCondition(veh, data)
end

RegisterNetEvent('hmrp-mechanic:server:init', function(netId)
    local src = source
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 15.0 then return end
    CreateThread(function()
        while not DBReady do Wait(50) end
        GetCondition(veh)
    end)
end)

local lastWear = {}
RegisterNetEvent('hmrp-mechanic:server:wear', function(netId, km, impact)
    if not Config.Wear.enabled then return end
    local src = source
    local veh = VehicleFromNet(netId)
    if not veh or GetPedInVehicleSeat(veh, -1) ~= GetPlayerPed(src) then return end
    local now = os.time()
    local elapsed = math.max(1, now - (lastWear[src] or (now - Config.Wear.reportInterval)))
    lastWear[src] = now
    km = math.max(0, math.min(tonumber(km) or 0, elapsed * 0.1))          -- at most 360 km/h
    impact = math.max(0, math.min(tonumber(impact) or 0, 1000))
    if km == 0 and impact == 0 then return end

    local data = GetCondition(veh)
    for part, rate in pairs(Config.Wear.perKm) do
        data[part] = (data[part] or 100) - rate * km * (WearFactor and WearFactor(veh, part) or 1.0)
    end
    if impact > 0 then
        for part, rate in pairs(Config.Wear.crash) do
            data[part] = (data[part] or 100) - rate * impact / 100 * (0.5 + math.random())
        end
    end
    SetCondition(veh, data)
end)

-- Save owned vehicles' condition every minute
local function flush()
    local rows = {}
    for plate, c in pairs(cache) do
        if c.dirty and c.owned then
            rows[#rows + 1] = { plate, json.encode(c.data) }
            c.dirty = false
        end
    end
    if #rows > 0 then
        MySQL.prepare.await('INSERT INTO hmrp_vehicle_condition (plate, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)', rows)
    end
end

CreateThread(function()
    while true do
        Wait(60000)
        if DBReady then pcall(flush) end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and DBReady then pcall(flush) end
end)

-- A vehicle coming out of a garage is a new entity: drop the cached copy so
-- its saved condition is read again
AddEventHandler('entityRemoved', function(ent)
    if GetEntityType(ent) ~= 2 then return end
    local plate = PlateOf(ent)
    local c = plate and cache[plate]
    if c and not c.dirty then cache[plate] = nil end
end)

---------------------------------------------------------------------------
-- Diagnostics and repairs (mechanics)
---------------------------------------------------------------------------
local function healthPct(v) return math.floor(math.max(0, math.min(1000, v or 1000)) / 10) end

function Diagnose(veh)
    local cond = GetCondition(veh)
    local parts = {}
    for _, key in ipairs(PartOrder) do
        local value
        if key == 'engine' then value = healthPct(GetVehicleEngineHealth(veh))
        elseif key == 'body' then value = healthPct(GetVehicleBodyHealth(veh))
        else value = math.floor(cond[key] or 100) end
        local def = Parts[key]
        local need = def.count
        if key == 'body' then need = math.max(1, math.ceil((1000 - math.max(0, GetVehicleBodyHealth(veh))) / def.perDamage)) end
        parts[#parts + 1] = { key = key, label = def.label, value = value, item = def.item, count = need, grade = def.grade, time = def.time }
    end
    local st = Entity(veh).state
    return {
        plate = PlateOf(veh),
        parts = parts,
        mileage = type(st.mileage) == 'number' and st.mileage or nil,
        fuel = type(st.fuel) == 'number' and math.floor(st.fuel) or nil,
        owned = st.owner ~= nil,
    }
end

local repairing = {}    -- [src] = { netId, part, started }

MechCallback('hmrp-mechanic:server:diagnose', function(src, netId)
    if not IsMechanic(src) then return nil, 'You need to be an on-duty mechanic' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 8.0 then return nil, 'No vehicle' end
    local data = Diagnose(veh)
    -- what the mechanic carries, so the tablet can show it
    data.inventory, data.items = {}, {}
    local defs = Inv:GetItems() or {}
    for _, key in ipairs(PartOrder) do
        local item = Parts[key].item
        data.inventory[item] = Inv:GetItemCount(src, item)
        data.items[item] = defs[item] and defs[item].label or item
    end
    local job = Job(src)
    data.grade = job.grade
    return data
end)

MechCallback('hmrp-mechanic:server:repairStart', function(src, netId, part)
    local def = Parts[part]
    if not def then return false end
    if not IsMechanic(src, def.grade) then return false, 'You are not trained for that yet' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    local need = def.count
    if part == 'body' then need = math.max(1, math.ceil((1000 - math.max(0, GetVehicleBodyHealth(veh))) / def.perDamage)) end
    if Inv:GetItemCount(src, def.item) < need then
        local items = Inv:GetItems()
        return false, ('You need %dx %s'):format(need, items[def.item] and items[def.item].label or def.item)
    end
    local time, anim = def.time, def.anim
    if def.anim == 'under' and Entity(veh).state.lifted then
        time, anim = math.floor(def.time * Config.Lifts.repairTime), 'lift'
    end
    repairing[src] = { netId = netId, part = part, started = GetGameTimer(), need = need, time = time }
    return true, time, anim
end)

MechCallback('hmrp-mechanic:server:repairFinish', function(src, netId)
    local r = repairing[src]
    repairing[src] = nil
    if not r or r.netId ~= netId then return false end
    local def = Parts[r.part]
    if GetGameTimer() - r.started < r.time - 1500 then return false, 'Too fast' end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return false, 'You moved away from the vehicle' end
    if not Inv:RemoveItem(src, def.item, r.need) then return false, 'The parts are missing' end

    if r.part == 'engine' then ApplyOnOwner(veh, { engine = 1000.0 }, src)
    elseif r.part == 'body' then ApplyOnOwner(veh, { body = 1000.0 }, src)
    else
        SetPart(veh, r.part, 100.0)
        if r.part == 'tyres' then ApplyOnOwner(veh, { tyres = true }, src) end
        if r.part == 'fueltank' then ApplyOnOwner(veh, { tank = 1000.0 }, src) end
    end
    TriggerEvent('hmrp-mechanic:server:repaired', src, PlateOf(veh), r.part)
    return true, ('%s repaired'):format(def.label), Diagnose(veh)
end)

---------------------------------------------------------------------------
-- Self-service repair (no mechanic on duty)
---------------------------------------------------------------------------
local function selfRepairQuote(veh)
    local cond = GetCondition(veh)
    local cost = 0
    for _, part in ipairs(WearParts) do
        local v = cond[part] or 100
        if v < Config.SelfService.repairTo then cost = cost + (Config.SelfService.repairTo - v) * Config.SelfRepairPrice.perPercent end
    end
    cost = cost + (1000 - math.max(0, GetVehicleEngineHealth(veh))) * Config.SelfRepairPrice.engine
    cost = cost + (1000 - math.max(0, GetVehicleBodyHealth(veh))) * Config.SelfRepairPrice.body
    return math.floor(cost * Config.SelfService.markup)
end

local function selfServiceCheck(src, veh)
    if not Config.SelfService.enabled then return false, 'Self-service is closed' end
    local at, job = StationAt(GetEntityCoords(veh))
    if not at then return false, 'Bring the vehicle into a repair bay' end
    if MechanicsOnDuty(job) > 0 then
        local def = HMRP.Shared.Jobs[job]
        return false, ('%s has a mechanic on duty: call them on your phone'):format(def and def.label or 'This shop')
    end
    if DistanceTo(src, veh) > 6.0 then return false, 'Get closer to the vehicle' end
    return true, job
end

MechCallback('hmrp-mechanic:server:selfQuote', function(src, netId)
    local veh = VehicleFromNet(netId)
    if not veh then return false, 'No vehicle' end
    local ok, err = selfServiceCheck(src, veh)
    if not ok then return false, err end
    local _, p = Job(src)
    return true, { price = selfRepairQuote(veh), cash = p.Functions.GetMoney('cash'), bank = p.Functions.GetMoney('bank'), diagnose = Diagnose(veh) }
end)

MechCallback('hmrp-mechanic:server:selfRepair', function(src, netId, method)
    local veh = VehicleFromNet(netId)
    if not veh then return false, 'No vehicle' end
    local ok, err = selfServiceCheck(src, veh)
    if not ok then return false, err end
    local shopJob = err
    if method ~= 'cash' and method ~= 'bank' then return false, 'Choose how to pay' end
    local _, p = Job(src)
    local price = selfRepairQuote(veh)
    if price <= 0 then return false, 'Nothing needs fixing' end
    if not p.Functions.RemoveMoney(method, price, 'self-service-repair') then return false, 'You cannot afford it' end
    HMRP.Functions.AddSocietyMoney(shopJob, price, 'Self-service repair')

    local cond = GetCondition(veh)
    for _, part in ipairs(WearParts) do cond[part] = math.max(cond[part] or 100, Config.SelfService.repairTo) end
    SetCondition(veh, cond)
    ApplyOnOwner(veh, { engine = 1000.0, body = 1000.0, tyres = true, tank = 1000.0 }, src)
    TriggerEvent('hmrp-mechanic:server:repaired', src, PlateOf(veh), 'self-service')
    return true, ('Repaired for $%s'):format(HMRP.Shared.CommaValue(price))
end)

---------------------------------------------------------------------------
-- Kits
---------------------------------------------------------------------------
local kitUse = {}   -- [src] = { kind, slot, started }

local function registerItems()
    Inv:RegisterUsableItem(Config.RepairKit.item, function(src, _, item)
        kitUse[src] = { kind = 'repair', slot = item.slot, started = GetGameTimer() }
        TriggerClientEvent('hmrp-mechanic:client:useKit', src, 'repair', Config.RepairKit.time)
    end)
    Inv:RegisterUsableItem(Config.AdvancedKit.item, function(src, _, item)
        if not IsMechanic(src, Config.Grades.advancedKit) then return Notify(src, 'Only mechanics know how to use this', 'error') end
        kitUse[src] = { kind = 'advanced', slot = item.slot, started = GetGameTimer() }
        TriggerClientEvent('hmrp-mechanic:client:useKit', src, 'advanced', Config.AdvancedKit.time)
    end)
    Inv:RegisterUsableItem(Config.CleaningKit.item, function(src, _, item)
        kitUse[src] = { kind = 'clean', slot = item.slot, started = GetGameTimer() }
        TriggerClientEvent('hmrp-mechanic:client:useKit', src, 'clean', Config.CleaningKit.time)
    end)
end
CreateThread(registerItems)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItems) end
end)

local kitItems = { repair = Config.RepairKit, advanced = Config.AdvancedKit, clean = Config.CleaningKit }

RegisterNetEvent('hmrp-mechanic:server:kitDone', function(netId)
    local src = source
    local k = kitUse[src]
    kitUse[src] = nil
    if not k then return end
    local cfg = kitItems[k.kind]
    if GetGameTimer() - k.started < cfg.time - 1500 then return end
    local veh = VehicleFromNet(netId)
    if not veh or DistanceTo(src, veh) > 6.0 then return end
    if not Inv:RemoveItem(src, cfg.item, 1, nil, k.slot) then return end
    if k.kind == 'repair' then
        ApplyOnOwner(veh, { engineMin = Config.RepairKit.engine, tyres = true }, src)
        Notify(src, 'Patched up enough to get to a mechanic', 'success')
    elseif k.kind == 'advanced' then
        ApplyOnOwner(veh, { engine = 1000.0, body = 1000.0, tyres = true }, src)
        Notify(src, 'Engine and bodywork repaired', 'success')
    else
        ApplyOnOwner(veh, { clean = true }, src)
        Notify(src, 'Vehicle cleaned', 'success')
    end
end)

---------------------------------------------------------------------------
-- Shop: duty, stashes, parts orders, business
---------------------------------------------------------------------------
local function registerStashes()
    for id, shop in pairs(Config.Shops) do
        Inv:RegisterStash('mechanic_' .. id, shop.label .. ' - Parts', 60, 400000, shop.stash, ShopJob(id), false)
        Inv:RegisterStash('mechanic_locker_' .. id, 'Locker', 20, 60000, shop.locker, ShopJob(id), true)
    end
end
CreateThread(registerStashes)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerStashes) end
end)

RegisterNetEvent('hmrp-mechanic:server:duty', function()
    local src = source
    local job, p = Job(src)
    if not job or not IsBusiness(job.name) then return end
    if not NearShopPoint(src, 'duty', 4.0, job.name) then return Notify(src, ('This is not a %s shop'):format(job.label), 'error') end
    p.Functions.SetDuty(not job.onDuty)
    Notify(src, job.onDuty and 'You are now on duty' or 'You are now off duty', 'success')
end)

MechCallback('hmrp-mechanic:server:office', function(src)
    local job, p = Job(src)
    if not job or not IsBusiness(job.name) then return nil, 'Staff only' end
    if not NearShopPoint(src, 'office', 4.0, job.name) then return nil, ('Use the computer in a %s office'):format(job.label) end
    local biz = job.name
    local items = Inv:GetItems()
    local catalog = {}
    for _, e in ipairs(PartsCatalog) do
        if items[e.item] then catalog[#catalog + 1] = { item = e.item, label = items[e.item].label, price = e.price } end
    end
    local data = {
        name = ('%s %s'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname),
        grade = job.grade, gradeLabel = job.gradeLabel, onDuty = job.onDuty, isBoss = job.isBoss,
        canOrder = job.grade >= Config.Grades.orderParts,
        catalog = catalog,
        balance = HMRP.Functions.GetSocietyBalance(biz) or 0,
        business = job.label,
    }
    if job.isBoss then
        local grades = {}
        local def = HMRP.Shared.Jobs[biz]
        for g, info in pairs(def.grades) do grades[#grades + 1] = { grade = g, label = info.label, isBoss = info.isBoss == true } end
        table.sort(grades, function(a, b) return a.grade < b.grade end)
        data.grades = grades
        local rows = MySQL.query.await('SELECT citizenid, firstname, lastname, job_grade FROM hmrp_characters WHERE job = ? ORDER BY job_grade DESC, lastname', { biz }) or {}
        local staff = {}
        for _, r in ipairs(rows) do
            local op = HMRP.Functions.GetPlayerByCitizenId(r.citizenid)
            staff[#staff + 1] = {
                citizenid = r.citizenid, name = ('%s %s'):format(r.firstname, r.lastname),
                grade = op and op.PlayerData.job.grade or r.job_grade,
                online = op ~= nil, onDuty = op and op.PlayerData.job.onDuty or false,
                me = r.citizenid == p.PlayerData.citizenid,
            }
        end
        data.staff = staff
        -- people standing nearby who could be hired
        local nearby = {}
        local pos = PedCoords(src)
        for _, osrc in ipairs(HMRP.Functions.GetPlayers()) do
            local other = HMRP.Functions.GetPlayer(osrc)
            if other and osrc ~= src and #(PedCoords(osrc) - pos) <= 5.0 and other.PlayerData.job.name ~= biz then
                nearby[#nearby + 1] = { id = osrc, name = ('%s %s'):format(other.PlayerData.charinfo.firstname, other.PlayerData.charinfo.lastname) }
            end
        end
        data.nearby = nearby
    end
    return data
end)

MechCallback('hmrp-mechanic:server:order', function(src, order)
    local job, p = Job(src)
    if not job or not IsBusiness(job.name) or job.grade < Config.Grades.orderParts then return false, 'You cannot order parts' end
    if not NearShopPoint(src, 'office', 4.0, job.name) then return false, 'Use the computer in your shop office' end
    if type(order) ~= 'table' then return false end
    local prices, total, lines = {}, 0, {}
    for _, e in ipairs(PartsCatalog) do prices[e.item] = e.price end
    for item, qty in pairs(order) do
        qty = math.floor(tonumber(qty) or 0)
        if prices[item] and qty > 0 and qty <= 50 then
            total = total + prices[item] * qty
            lines[#lines + 1] = { item, qty }
        end
    end
    if #lines == 0 then return false, 'Nothing to order' end
    for _, l in ipairs(lines) do
        if not Inv:CanCarryItem(src, l[1], l[2]) then return false, 'You cannot carry all of that' end
    end
    if not SocietyCharge(total, ('Parts order by %s %s'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname), job.name) then
        return false, 'The shop cannot afford this order'
    end
    for _, l in ipairs(lines) do Inv:AddItem(src, l[1], l[2]) end
    return true, ('Order delivered: $%s from the shop account'):format(HMRP.Shared.CommaValue(total)), HMRP.Functions.GetSocietyBalance(job.name)
end)

MechCallback('hmrp-mechanic:server:boss', function(src, action, target, grade)
    local job = Job(src)
    if not job or not IsBusiness(job.name) or not job.isBoss then return false, 'Bosses only' end
    if not NearShopPoint(src, 'office', 4.0, job.name) then return false, 'Use the computer in your shop office' end
    local biz = job.name
    local def = HMRP.Shared.Jobs[biz]
    grade = tonumber(grade)

    if action == 'hire' then
        local tp = HMRP.Functions.GetPlayer(tonumber(target) or -1)
        if not tp or #(PedCoords(tp.PlayerData.source) - PedCoords(src)) > 6.0 then return false, 'They need to be next to you' end
        tp.Functions.SetJob(biz, 0)
        Notify(tp.PlayerData.source, ('You were hired at %s'):format(def.label), 'success')
        return true, 'Hired'
    end

    local cid = tostring(target or '')
    local row = MySQL.single.await('SELECT citizenid, job, job_grade FROM hmrp_characters WHERE citizenid = ?', { cid })
    if not row or row.job ~= biz then return false, 'Not an employee' end
    local me = HMRP.Functions.GetPlayer(src)
    if cid == me.PlayerData.citizenid then return false, 'You cannot change your own job here' end
    local tp = HMRP.Functions.GetPlayerByCitizenId(cid)
    local current = tp and tp.PlayerData.job.grade or row.job_grade
    if current >= job.grade then return false, 'You cannot manage someone at your level or above' end

    if action == 'fire' then
        if tp then tp.Functions.SetJob('unemployed', 0) Notify(tp.PlayerData.source, 'You were let go', 'error')
        else MySQL.update.await("UPDATE hmrp_characters SET job = 'unemployed', job_grade = 0 WHERE citizenid = ?", { cid }) end
        return true, 'Fired'
    elseif action == 'grade' then
        if not grade or not def.grades[grade] or grade >= job.grade then return false, 'You can only promote up to below your own grade' end
        if tp then tp.Functions.SetJob(biz, grade) Notify(tp.PlayerData.source, ('You are now %s'):format(def.grades[grade].label), 'success')
        else MySQL.update.await('UPDATE hmrp_characters SET job_grade = ? WHERE citizenid = ?', { grade, cid }) end
        return true, 'Grade changed'
    end
    return false, 'Unknown action'
end)

---------------------------------------------------------------------------
-- Job vehicles
---------------------------------------------------------------------------
local jobVehicles = {}  -- [src] = entity

MechCallback('hmrp-mechanic:server:jobVehicles', function(src)
    local job = Job(src)
    if not job or not IsBusiness(job.name) then return nil, 'Staff only' end
    local list = {}
    for _, v in ipairs(Config.JobVehicles) do
        list[#list + 1] = { model = v.model, label = v.label, allowed = job.grade >= v.grade }
    end
    return { vehicles = list, out = jobVehicles[src] ~= nil and DoesEntityExist(jobVehicles[src]) }
end)

MechCallback('hmrp-mechanic:server:takeVehicle', function(src, model)
    if not IsMechanic(src) then return false, 'Go on duty first' end
    local job = Job(src)
    local _, shop = NearShopPoint(src, 'garage', 5.0, job.name)
    if not shop then return false, 'Use your shop\'s garage' end
    local def
    for _, v in ipairs(Config.JobVehicles) do if v.model == model then def = v end end
    if not def or job.grade < def.grade then return false, 'Not available to you' end
    if jobVehicles[src] and DoesEntityExist(jobVehicles[src]) then DeleteEntity(jobVehicles[src]) end

    local s = shop.garage.spawn
    local veh = CreateVehicleServerSetter(joaat(model), 'automobile', s.x, s.y, s.z, s.w)
    local t = GetGameTimer() + 5000
    while not DoesEntityExist(veh) and GetGameTimer() < t do Wait(0) end
    if not DoesEntityExist(veh) then return false, 'The vehicle could not be brought out' end
    local plate = Config.JobPlatePrefix .. HMRP.Shared.RandomInt(4)
    SetVehicleNumberPlateText(veh, plate)
    Entity(veh).state:set('fuel', 100.0, true)
    Entity(veh).state:set('jobVehicle', job.name, true)
    jobVehicles[src] = veh
    if GetResourceState('hmrp-vehiclekeys') == 'started' then exports['hmrp-vehiclekeys']:GiveTempKeys(src, plate) end
    local ped = GetPlayerPed(src)
    t = GetGameTimer() + 3000
    while GetVehiclePedIsIn(ped, false) ~= veh and GetGameTimer() < t do TaskWarpPedIntoVehicle(ped, veh, -1) Wait(100) end
    return true, ('%s ready'):format(def.label)
end)

MechCallback('hmrp-mechanic:server:returnVehicle', function(src)
    local veh = jobVehicles[src]
    if not veh or not DoesEntityExist(veh) then jobVehicles[src] = nil return false, 'You have no job vehicle out' end
    if not NearShopPoint(src, 'garage', 25.0) or #(GetEntityCoords(veh) - PedCoords(src)) > 25.0 then
        return false, 'Bring it back to the shop garage'
    end
    if GetResourceState('hmrp-vehiclekeys') == 'started' then exports['hmrp-vehiclekeys']:RemoveTempKeys(src, PlateOf(veh)) end
    DeleteEntity(veh)
    jobVehicles[src] = nil
    return true, 'Vehicle returned'
end)

AddEventHandler('playerDropped', function()
    local src = source
    repairing[src], kitUse[src], lastWear[src] = nil, nil, nil
    local veh = jobVehicles[src]
    if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
    jobVehicles[src] = nil
end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('fixcar', 'Fully repair the vehicle you are in (admin)', {}, 'admin', function(src)
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 then return Notify(src, 'Get in a vehicle', 'error') end
    CreateThread(function()
        while not DBReady do Wait(50) end
        SetCondition(veh, fresh(100, 100))
        ApplyOnOwner(veh, { engine = 1000.0, body = 1000.0, tyres = true, tank = 1000.0, clean = true }, src)
        Notify(src, 'Vehicle repaired', 'success')
    end)
end)

HMRP.Functions.AddCommand('setpart', 'Set a part condition on your vehicle (admin)', { { name = 'part', help = table.concat(WearParts, '/') }, { name = 'value', help = '0-100' } }, 'admin', function(src, args)
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 or not Config.Wear.perKm[args[1] or ''] then return Notify(src, 'Get in a vehicle and name a part', 'error') end
    CreateThread(function()
        while not DBReady do Wait(50) end
        SetPart(veh, args[1], tonumber(args[2]) or 100)
        Notify(src, ('%s set to %s%%'):format(args[1], tonumber(args[2]) or 100), 'success')
    end)
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GetCondition', function(veh) return GetCondition(veh) end)
exports('SetPart', function(veh, part, value) SetPart(veh, part, value) end)
exports('Diagnose', function(veh) return Diagnose(veh) end)
