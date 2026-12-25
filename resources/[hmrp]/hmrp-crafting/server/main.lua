-- Crafting server: benches, recipe checks, crafting, XP and portable benches.

local Inv = exports['hmrp-inventory']
local Benches = {}        -- id -> { id, type, coords (vec3), heading, owner, portable, dbId }
local RecipeById = {}
local pending = {}        -- src -> { bench, recipe, started, time }

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

---------------------------------------------------------------------------
-- Recipes: drop anything that would make weapons, ammo or unknown items
---------------------------------------------------------------------------
local function itemDefs() return Inv:GetItems() or {} end

local function loadRecipes()
    RecipeById = {}
    local items = itemDefs()
    for _, r in ipairs(Recipes) do
        local ok, why = true, nil
        if type(r.id) ~= 'string' or RecipeById[r.id] then ok, why = false, 'missing or repeated id' end
        for name in pairs(r.output or {}) do
            local def = items[name]
            if not def then ok, why = false, 'unknown output item ' .. name
            elseif def.type == 'weapon' or def.type == 'ammo' or name:find('^weapon_') or name:find('^ammo_') then
                ok, why = false, 'weapons and ammo cannot be crafted'
            end
        end
        for name in pairs(r.ingredients or {}) do if not items[name] then ok, why = false, 'unknown ingredient ' .. name end end
        for _, name in ipairs(r.tools or {}) do if not items[name] then ok, why = false, 'unknown tool ' .. name end end
        if r.blueprint and not items[r.blueprint] then ok, why = false, 'unknown blueprint ' .. r.blueprint end
        if not next(r.output or {}) then ok, why = false, 'no output' end
        if ok then RecipeById[r.id] = r
        else print(('^3[hmrp-crafting] recipe %s skipped: %s^7'):format(tostring(r.id), why)) end
    end
end
CreateThread(function() Wait(500) loadRecipes() end)
AddEventHandler('onResourceStart', function(res) if res == 'hmrp-inventory' then SetTimeout(1000, loadRecipes) end end)

---------------------------------------------------------------------------
-- Levels
---------------------------------------------------------------------------
local function xpOf(src)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return 0 end
    -- a nil from another resource arrives as no value at all, which tonumber() rejects
    local xp = p.Functions.GetMetadata('craftingxp')
    return tonumber(xp) or 0
end

local function levelFor(xp)
    local lvl = 1
    for i, need in ipairs(Config.Levels) do if xp >= need then lvl = i end end
    return lvl
end

local function addXP(src, amount)
    local p = HMRP.Functions.GetPlayer(src)
    if not p or not amount or amount <= 0 then return end
    local before = xpOf(src)
    local after = before + math.floor(amount)
    p.Functions.SetMetadata('craftingxp', after)
    local l1, l2 = levelFor(before), levelFor(after)
    if l2 > l1 then
        notify(src, ('Crafting level %d reached'):format(l2), 'success')
        TriggerEvent('hmrp-crafting:server:levelUp', src, l2)
    end
end

---------------------------------------------------------------------------
-- Access checks
---------------------------------------------------------------------------
local function jobOk(src, jobs)
    if not jobs then return true end
    local p = HMRP.Functions.GetPlayer(src)
    local job = p and p.PlayerData.job
    return job and jobs[job.name] ~= nil and (job.grade or 0) >= jobs[job.name] and job.onDuty ~= false or false
end

local function nearBench(src, b, extra)
    local ped = GetPlayerPed(src)
    return ped ~= 0 and #(GetEntityCoords(ped) - b.coords) <= Config.UseDistance + (extra or 2.5)
end

local function canUseBench(src, b)
    local def = Config.Benches[b.type]
    if not def then return false, 'Unknown bench' end
    if not nearBench(src, b) then return false, 'You are too far from the bench' end
    if not jobOk(src, def.job) then return false, ('Only %s staff can use this bench'):format(next(def.job)) end
    if b.portable and not Config.Portable.public then
        local p = HMRP.Functions.GetPlayer(src)
        if not p or p.PlayerData.citizenid ~= b.owner then return false, 'This bench is not yours' end
    end
    return true
end

local function onBench(r, benchType)
    for _, t in ipairs(r.benches or {}) do if t == benchType then return true end end
    return false
end

--- Why the player can't craft this recipe right now, or nil when they can.
local function blocked(src, r, qty)
    qty = qty or 1
    local level = levelFor(xpOf(src))
    if (r.level or 1) > level then return ('Needs crafting level %d'):format(r.level) end
    if r.job and not jobOk(src, r.job) then return 'Your job can\'t make this' end
    if r.blueprint and not Inv:HasItem(src, r.blueprint, 1) then return 'You need the blueprint' end
    for _, t in ipairs(r.tools or {}) do if not Inv:HasItem(src, t, 1) then return 'You are missing a tool' end end
    for name, n in pairs(r.ingredients or {}) do
        if Inv:GetItemCount(src, name) < n * qty then return 'You are missing materials' end
    end
    return nil
end

---------------------------------------------------------------------------
-- What the crafting window shows
---------------------------------------------------------------------------
local function entry(items, name, count, src)
    local def = items[name] or {}
    return { name = name, label = def.label or name, count = count, have = src and Inv:GetItemCount(src, name) or nil,
        icon = Config.ItemIcons[name] }
end

local function sortByLabel(list) table.sort(list, function(a, b) return a.label < b.label end) return list end

local function canPickup(src, b)
    if not b.portable then return false end
    local p = HMRP.Functions.GetPlayer(src)
    return (p and p.PlayerData.citizenid == b.owner) or HMRP.Functions.HasPermission(src, Config.AdminPermission)
end

local function benchView(src, b)
    local items = itemDefs()
    local xp = xpOf(src)
    local level = levelFor(xp)
    local list = {}
    for _, r in ipairs(Recipes) do
        if RecipeById[r.id] and onBench(r, b.type) then
            local outputs, ingredients, tools = {}, {}, {}
            for name, n in pairs(r.output) do outputs[#outputs + 1] = entry(items, name, n) end
            for name, n in pairs(r.ingredients or {}) do ingredients[#ingredients + 1] = entry(items, name, n, src) end
            for _, name in ipairs(r.tools or {}) do tools[#tools + 1] = entry(items, name, 1, src) end
            sortByLabel(outputs) sortByLabel(ingredients)
            local first = next(r.output)
            local main = items[first] or {}
            list[#list + 1] = {
                id = r.id, category = r.category or 'tools',
                label = r.label or main.label or first, description = r.description or main.description or '',
                image = r.image or (#outputs == 1 and first or nil), icon = r.icon or Config.ItemIcons[first],
                outputs = outputs, ingredients = ingredients, tools = tools,
                blueprint = r.blueprint and entry(items, r.blueprint, 1, src) or nil,
                time = r.time or 5, xp = r.xp or 0, level = r.level or 1,
                jobLocked = r.job and not jobOk(src, r.job) or false,
            }
        end
    end
    local def = Config.Benches[b.type]
    local cats = {}
    for _, c in ipairs(Config.Categories) do
        for _, r in ipairs(list) do if r.category == c.id then cats[#cats + 1] = c break end end
    end
    return {
        bench = { id = b.id, label = def.label, icon = def.icon, portable = b.portable, canPickup = canPickup(src, b) },
        level = level, xp = xp, levelXp = Config.Levels[level] or 0, nextXp = Config.Levels[level + 1],
        maxQty = Config.MaxQuantity, categories = cats, recipes = list,
    }
end

HMRP.Functions.CreateCallback('hmrp-crafting:server:open', function(src, cb, benchId)
    local b = Benches[benchId]
    if not b then return cb(false, 'This bench is gone') end
    local ok, err = canUseBench(src, b)
    if not ok then return cb(false, err) end
    cb(true, benchView(src, b))
end)

---------------------------------------------------------------------------
-- Crafting (one copy per start/finish; the client loops for more)
---------------------------------------------------------------------------
HMRP.Functions.CreateCallback('hmrp-crafting:server:start', function(src, cb, benchId, recipeId)
    local b, r = Benches[benchId], RecipeById[recipeId]
    if not b or not r or not onBench(r, b.type) then return cb(false, 'You can\'t make that here') end
    local ok, err = canUseBench(src, b)
    if not ok then return cb(false, err) end
    local why = blocked(src, r)
    if why then return cb(false, why) end
    pending[src] = { bench = benchId, recipe = recipeId, started = GetGameTimer(), time = (r.time or 5) * 1000 }
    cb(true, (r.time or 5) * 1000)
end)

HMRP.Functions.CreateCallback('hmrp-crafting:server:finish', function(src, cb)
    local p = pending[src]
    pending[src] = nil
    if not p then return cb(false) end
    local b, r = Benches[p.bench], RecipeById[p.recipe]
    if not b or not r then return cb(false, 'This bench is gone') end
    if GetGameTimer() - p.started < p.time - 750 then return cb(false, 'Too fast') end
    if not nearBench(src, b, 4.0) then return cb(false, 'You walked away from the bench') end
    local why = blocked(src, r)
    if why then return cb(false, why) end
    for name, n in pairs(r.ingredients or {}) do
        if not Inv:RemoveItem(src, name, n) then return cb(false, 'You are missing materials') end
    end
    local dropped = false
    for name, n in pairs(r.output) do
        if not Inv:AddItem(src, name, n) then
            Inv:DropItemAt(src, name, n)
            dropped = true
        end
    end
    if dropped then notify(src, 'Your pockets are full, so it was put on the ground', 'warning') end
    addXP(src, r.xp)
    TriggerEvent('hmrp-crafting:server:crafted', src, r.id, b.type)
    cb(true, benchView(src, b))
end)

RegisterNetEvent('hmrp-crafting:server:cancel', function() pending[source] = nil end)
AddEventHandler('playerDropped', function() pending[source] = nil end)

---------------------------------------------------------------------------
-- Static stations and portable benches
---------------------------------------------------------------------------
local function publicBench(b)
    return { id = b.id, type = b.type, coords = b.coords, heading = b.heading, owner = b.owner, portable = b.portable,
        prop = b.prop, blip = b.blip }
end

local function allBenches()
    local out = {}
    for _, b in pairs(Benches) do out[#out + 1] = publicBench(b) end
    return out
end

for i, s in ipairs(Config.Stations) do
    if Config.Benches[s.bench] then
        local id = 'station_' .. i
        Benches[id] = { id = id, type = s.bench, coords = vector3(s.coords.x, s.coords.y, s.coords.z), heading = s.coords.w or 0.0,
            prop = s.prop ~= false, blip = s.blip }
    end
end

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hmrp_crafting_benches` (
            `id` INT NOT NULL AUTO_INCREMENT,
            `type` VARCHAR(32) NOT NULL,
            `citizenid` VARCHAR(16) NOT NULL,
            `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `heading` FLOAT NOT NULL DEFAULT 0,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`), KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    for _, row in ipairs(MySQL.query.await('SELECT * FROM hmrp_crafting_benches') or {}) do
        if Config.Benches[row.type] then
            local id = 'bench_' .. row.id
            Benches[id] = { id = id, type = row.type, coords = vector3(row.x, row.y, row.z), heading = row.heading,
                owner = row.citizenid, portable = true, dbId = row.id, prop = true }
        end
    end
    TriggerClientEvent('hmrp-crafting:client:benches', -1, allBenches())
end)

HMRP.Functions.CreateCallback('hmrp-crafting:server:benches', function(_, cb) cb(allBenches()) end)

local function benchTypeForItem(item)
    for t, def in pairs(Config.Benches) do if def.item == item then return t end end
end

local function registerItems()
    for t, def in pairs(Config.Benches) do
        if def.item then
            Inv:RegisterUsableItem(def.item, function(src)
                TriggerClientEvent('hmrp-crafting:client:place', src, t)
            end)
        end
    end
end
CreateThread(registerItems)
AddEventHandler('onResourceStart', function(res) if res == 'hmrp-inventory' then SetTimeout(500, registerItems) end end)

HMRP.Functions.CreateCallback('hmrp-crafting:server:place', function(src, cb, benchType, coords, heading)
    local def = Config.Benches[benchType]
    local p = HMRP.Functions.GetPlayer(src)
    if not p or not def or not def.item then return cb(false, 'You can\'t place that') end
    coords = type(coords) == 'vector3' and coords or (type(coords) == 'table' and vector3(tonumber(coords.x) or 0, tonumber(coords.y) or 0, tonumber(coords.z) or 0))
    if not coords or #(GetEntityCoords(GetPlayerPed(src)) - coords) > Config.Portable.placeDistance + 2.0 then
        return cb(false, 'Too far away')
    end
    local cid = p.PlayerData.citizenid
    local count = 0
    for _, b in pairs(Benches) do if b.portable and b.owner == cid then count = count + 1 end end
    if count >= Config.Portable.maxPerPlayer then
        return cb(false, ('You already have %d benches placed. Pick one up first.'):format(count))
    end
    for _, b in pairs(Benches) do
        if #(b.coords - coords) < 1.5 then return cb(false, 'Too close to another bench') end
    end
    if not Inv:RemoveItem(src, def.item, 1) then return cb(false, 'You don\'t have it') end
    heading = (tonumber(heading) or 0.0) % 360.0
    local dbId = MySQL.insert.await('INSERT INTO hmrp_crafting_benches (type, citizenid, x, y, z, heading) VALUES (?, ?, ?, ?, ?, ?)',
        { benchType, cid, coords.x, coords.y, coords.z, heading })
    local id = 'bench_' .. dbId
    Benches[id] = { id = id, type = benchType, coords = coords, heading = heading, owner = cid, portable = true, dbId = dbId, prop = true }
    TriggerClientEvent('hmrp-crafting:client:addBench', -1, publicBench(Benches[id]))
    cb(true)
end)

HMRP.Functions.CreateCallback('hmrp-crafting:server:pickup', function(src, cb, benchId)
    local b = Benches[benchId]
    local p = HMRP.Functions.GetPlayer(src)
    if not b or not b.portable or not p then return cb(false, 'You can\'t pick that up') end
    local admin = HMRP.Functions.HasPermission(src, Config.AdminPermission)
    if b.owner ~= p.PlayerData.citizenid and not admin then return cb(false, 'This bench is not yours') end
    if not nearBench(src, b) then return cb(false, 'You are too far away') end
    for s, pd in pairs(pending) do if pd.bench == benchId then pending[s] = nil end end
    MySQL.query.await('DELETE FROM hmrp_crafting_benches WHERE id = ?', { b.dbId })
    Benches[benchId] = nil
    TriggerClientEvent('hmrp-crafting:client:removeBench', -1, benchId)
    local item = Config.Benches[b.type].item
    if item and not Inv:AddItem(src, item, 1) then Inv:DropItemAt(src, item, 1) end
    cb(true)
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GetCraftingLevel', function(src) return levelFor(xpOf(src)), xpOf(src) end)
exports('AddCraftingXP', function(src, amount) addXP(src, tonumber(amount)) end)
exports('CanCraft', function(src, recipeId, qty)
    local r = RecipeById[recipeId]
    if not r then return false, 'No such recipe' end
    local why = blocked(src, r, qty)
    return why == nil, why
end)

HMRP.Functions.AddCommand('setcraftxp', 'Set a player\'s crafting XP', {
    { name = 'id', help = 'Player ID' }, { name = 'xp', help = 'XP' },
}, Config.AdminPermission, function(src, args)
    local id, xp = tonumber(args[1]), tonumber(args[2])
    local p = id and HMRP.Functions.GetPlayer(id)
    if not p or not xp then return notify(src, 'Usage: /setcraftxp [id] [xp]', 'error') end
    p.Functions.SetMetadata('craftingxp', math.max(0, math.floor(xp)))
    notify(src, ('Crafting XP set to %d (level %d)'):format(xp, levelFor(xp)), 'success')
end)
