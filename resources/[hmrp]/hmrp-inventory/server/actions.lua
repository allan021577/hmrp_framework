-- Opening, moving, giving, dropping and buying.

local Core = exports['hmrp-core']
local Drops = {}          -- [id] = true (inventory lives in Inventories)
local NewDrops = {}       -- [src] = virtual empty ground inventory
local dropCounter = 0

local function notify(src, msg, t) Core:Notify(src, msg, t or 'error') end

local function pedCoords(src)
    return GetEntityCoords(GetPlayerPed(src))
end

local function hasJob(src, jobs)
    if not jobs then return true end
    local p = Core:GetPlayer(src)
    if not p then return false end
    local job = p.PlayerData.job
    local min = jobs[job.name]
    return min ~= nil and job.grade >= min and job.onDuty
end

local function trimPlate(plate)
    return (plate or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

---------------------------------------------------------------------------
-- Drops
---------------------------------------------------------------------------
local function broadcastDrops()
    local list = {}
    for id in pairs(Drops) do
        local inv = Inventories[id]
        if inv then list[#list + 1] = { id = id, coords = inv.coords } end
    end
    TriggerClientEvent('hmrp-inventory:client:drops', -1, list)
end

local function virtualGround(src)
    NewDrops[src] = { id = 'newdrop', type = 'drop', label = 'Ground', slots = Config.DropSlots, maxWeight = Config.DropMaxWeight, items = {}, viewers = {} }
    return NewDrops[src]
end

local function removeDropIfEmpty(inv)
    if inv.type ~= 'drop' or not Drops[inv.id] or next(inv.items) ~= nil then return end
    for viewer in pairs(inv.viewers) do
        -- give the viewer fresh ground to drop onto
        OpenSecondary[viewer] = 'newdrop'
        TriggerClientEvent('hmrp-inventory:client:setSecondary', viewer, InventoryPayload(virtualGround(viewer)))
    end
    Inventories[inv.id] = nil
    Drops[inv.id] = nil
    broadcastDrops()
end

local function createDrop(src)
    dropCounter = dropCounter + 1
    local c = pedCoords(src)
    local id = ('drop:%d'):format(dropCounter)
    local inv = CreateInventory(id, 'drop', 'Ground', Config.DropSlots, Config.DropMaxWeight, {}, {
        coords = vector3(c.x, c.y, c.z - 0.95),
        touched = os.time(),
    })
    Drops[id] = true
    return inv
end

--- Creates a drop at a player's feet containing the given item (used when the player is full)
function DropItemAt(src, name, count, metadata)
    local inv = createDrop(src)
    AddItem(inv, name, count, metadata)
    broadcastDrops()
    return inv.id
end
exports('DropItemAt', DropItemAt)

CreateThread(function()
    while true do
        Wait(60000)
        local now = os.time()
        local changed = false
        for id in pairs(Drops) do
            local inv = Inventories[id]
            if inv and next(inv.viewers) == nil and now - inv.touched > Config.DropLifetime * 60 then
                Inventories[id] = nil
                Drops[id] = nil
                changed = true
            end
        end
        if changed then broadcastDrops() end
    end
end)

AddEventHandler('hmrp:server:playerLoaded', function(player)
    local src = player.PlayerData.source
    local list = {}
    for id in pairs(Drops) do
        local inv = Inventories[id]
        if inv then list[#list + 1] = { id = id, coords = inv.coords } end
    end
    TriggerClientEvent('hmrp-inventory:client:drops', src, list)
end)

---------------------------------------------------------------------------
-- Access checks
---------------------------------------------------------------------------
local function inRange(src, inv)
    if inv.type == 'player' then
        if inv.owner == src then return true end
        if #(pedCoords(src) - pedCoords(inv.owner)) > 3.5 then return false end
        local st = Player(inv.owner).state
        return st.isDead or st.handsUp or hasJob(src, Config.SearchJobs)
    elseif inv.type == 'trunk' then
        return inv.entity and DoesEntityExist(inv.entity) and #(pedCoords(src) - GetEntityCoords(inv.entity)) <= 6.0
    elseif inv.type == 'glovebox' then
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        return veh ~= 0 and trimPlate(GetVehicleNumberPlateText(veh)) == inv.plate
    elseif inv.coords then
        return #(pedCoords(src) - inv.coords) <= (inv.radius or 2.0) + 3.0
    end
    return true
end

--- Returns the inventory if `src` may currently interact with it.
local function getAccessible(src, id)
    if id == PlayerInvId(src) then return Inventories[id] end
    if OpenSecondary[src] ~= id then return nil end
    if id == 'newdrop' then return NewDrops[src] end
    local inv = Inventories[id]
    if not inv or not inRange(src, inv) then return nil end
    if inv.job and not hasJob(src, inv.job) then return nil end
    return inv
end

function CloseSecondary(src)
    local id = OpenSecondary[src]
    if not id then return end
    OpenSecondary[src] = nil
    NewDrops[src] = nil
    local inv = Inventories[id]
    if inv then
        inv.viewers[src] = nil
        if inv.type == 'player' and inv.owner and GetPlayerName(inv.owner) then
            TriggerClientEvent('hmrp-inventory:client:beingSearched', inv.owner, false)
        end
    end
end

AddEventHandler('playerDropped', function()
    local src = source
    CloseSecondary(src)
    -- anyone searching this player loses access
    local inv = Inventories[PlayerInvId(src)]
    if inv then
        for viewer in pairs(inv.viewers) do
            OpenSecondary[viewer] = nil
            TriggerClientEvent('hmrp-inventory:client:closeSecondary', viewer)
        end
    end
end)

---------------------------------------------------------------------------
-- Open / close
---------------------------------------------------------------------------
local function nearestDrop(src)
    local c = pedCoords(src)
    local best, bestDist
    for id in pairs(Drops) do
        local inv = Inventories[id]
        if inv then
            local d = #(c - inv.coords)
            if d <= Config.DropDistance + 1.0 and (not bestDist or d < bestDist) then best, bestDist = inv, d end
        end
    end
    return best
end

local function buildSecondary(src, invType, data)
    if invType == 'stash' then
        local cfg = Config.Stashes[data]
        if not cfg then return nil end
        if cfg.job and not hasJob(src, cfg.job) then return nil, 'You do not have access to this stash' end
        if cfg.coords and #(pedCoords(src) - cfg.coords) > (cfg.radius or 2.0) + 3.0 then return nil, 'Too far away' end
        local id = 'stash:' .. data
        local label = cfg.label
        if cfg.personal then
            local p = Core:GetPlayer(src)
            id = id .. ':' .. p.PlayerData.citizenid
        end
        return LoadPersistent(id, 'stash', label, cfg.slots, cfg.maxWeight, { coords = cfg.coords, radius = cfg.radius, job = cfg.job })

    elseif invType == 'shop' then
        local shopId, index = data and data.shop, tonumber(data and data.location)
        local cfg = Config.Shops[shopId]
        if not cfg or not index or not cfg.locations[index] then return nil end
        if cfg.job and not hasJob(src, cfg.job) then return nil, 'You cannot use this shop' end
        local loc = cfg.locations[index]
        local coords = vector3(loc.x, loc.y, loc.z)
        if #(pedCoords(src) - coords) > 5.0 then return nil, 'Too far away' end
        local id = ('shop:%s:%d'):format(shopId, index)
        if not Inventories[id] then
            local items = {}
            for i, entry in ipairs(cfg.items) do
                if Items[entry.name] then
                    items[#items + 1] = { slot = i, name = entry.name, count = 1, price = entry.price, metadata = {} }
                end
            end
            CreateInventory(id, 'shop', cfg.label, #cfg.items, 0, items, { coords = coords, radius = 3.0, job = cfg.job, shop = shopId })
        end
        return Inventories[id]

    elseif invType == 'trunk' then
        local veh = NetworkGetEntityFromNetworkId(tonumber(data) or 0)
        if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
        if #(pedCoords(src) - GetEntityCoords(veh)) > 6.0 then return nil, 'Too far away' end
        if GetVehicleDoorLockStatus(veh) == 2 then return nil, 'The vehicle is locked' end
        local plate = trimPlate(GetVehicleNumberPlateText(veh))
        return LoadPersistent('trunk:' .. plate, 'trunk', 'Trunk - ' .. plate, Config.Trunk.slots, Config.Trunk.maxWeight, { entity = veh, plate = plate })

    elseif invType == 'glovebox' then
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        if veh == 0 then return nil end
        local plate = trimPlate(GetVehicleNumberPlateText(veh))
        return LoadPersistent('glovebox:' .. plate, 'glovebox', 'Glovebox - ' .. plate, Config.Glovebox.slots, Config.Glovebox.maxWeight, { plate = plate })

    elseif invType == 'player' then
        local target = tonumber(data)
        if not target or target == src then return nil end
        local inv = Inventories[PlayerInvId(target)]
        if not inv then return nil end
        if #(pedCoords(src) - pedCoords(target)) > 3.0 then return nil, 'Too far away' end
        local targetDead = Player(target).state.isDead
        local handsUp = Player(target).state.handsUp
        if not targetDead and not handsUp and not hasJob(src, Config.SearchJobs) then
            return nil, 'You cannot search this person'
        end
        TriggerClientEvent('hmrp-inventory:client:beingSearched', target, true)
        return inv

    else -- default: ground
        local drop = nearestDrop(src)
        if drop then return drop end
        return virtualGround(src)
    end
end

RegisterNetEvent('hmrp-inventory:server:open', function(invType, data)
    local src = source
    local playerInv = Inventories[PlayerInvId(src)]
    if not playerInv then return end
    CloseSecondary(src)

    local secondary, err = buildSecondary(src, invType, data)
    if not secondary then
        if err then notify(src, err) end
        if invType and invType ~= 'drop' then return end
        secondary = nil
    end
    if secondary then
        OpenSecondary[src] = secondary.id
        secondary.viewers[src] = true
    end
    TriggerClientEvent('hmrp-inventory:client:open', src, InventoryPayload(playerInv), secondary and InventoryPayload(secondary) or nil)
end)

RegisterNetEvent('hmrp-inventory:server:close', function()
    CloseSecondary(source)
end)

--- Server-side open (e.g. from another resource), runs async:
--- exports['hmrp-inventory']:OpenInventory(src, 'stash', 'police_evidence')
exports('OpenInventory', function(src, invType, data)
    CreateThread(function()
        local playerInv = Inventories[PlayerInvId(src)]
        if not playerInv then return end
        CloseSecondary(src)
        local secondary, err = buildSecondary(src, invType, data)
        if not secondary then
            if err then notify(src, err) end
            return
        end
        OpenSecondary[src] = secondary.id
        secondary.viewers[src] = true
        TriggerClientEvent('hmrp-inventory:client:open', src, InventoryPayload(playerInv), InventoryPayload(secondary))
    end)
end)

---------------------------------------------------------------------------
-- Moving items
---------------------------------------------------------------------------
local function resync(src, a, b)
    if a then TriggerClientEvent('hmrp-inventory:client:sync', src, InventoryPayload(a)) end
    if b and b ~= a then TriggerClientEvent('hmrp-inventory:client:sync', src, InventoryPayload(b)) end
end

local function autoSlot(inv, name, metadata)
    local def = Items[name]
    if def and def.stack then
        for s, it in pairs(inv.items) do
            if it.name == name and MetadataEqual(it.metadata, metadata) then return s end
        end
    end
    for s = 1, inv.slots do
        if not inv.items[s] then return s end
    end
end

local function buy(src, shop, fromSlot, toInv, toSlot, count)
    local entry = shop.items[fromSlot]
    local def = Items[entry.name]
    if toInv.type ~= 'player' or toInv.owner ~= src then return false end
    if not def.stack then count = math.min(count, 10) end
    local price = (entry.price or 0) * count
    if not CanCarryItem(toInv, entry.name, count) then
        notify(src, 'You cannot carry that')
        return false
    end
    local target = toInv.items[toSlot]
    if target and (target.name ~= entry.name or not def.stack) then toSlot = nil end

    if price > 0 then
        local p = Core:GetPlayer(src)
        if not p then return false end
        local reason = ('Purchase: %dx %s'):format(count, def.label)
        if not p.Functions.RemoveMoney('cash', price, reason) and not p.Functions.RemoveMoney('bank', price, reason) then
            notify(src, ('You cannot afford that ($%d)'):format(price))
            return false
        end
    end
    AddItem(toInv, entry.name, count, nil, toSlot)
    notify(src, ('Bought %dx %s%s'):format(count, def.label, price > 0 and (' for $' .. price) or ''), 'success')
    return true
end

RegisterNetEvent('hmrp-inventory:server:move', function(data)
    local src = source
    if type(data) ~= 'table' then return end
    local fromInv = getAccessible(src, data.from)
    local toInv = getAccessible(src, data.to)
    if not fromInv or not toInv then
        return resync(src, Inventories[PlayerInvId(src)])
    end

    local fromSlot = tonumber(data.fromSlot)
    local item = fromSlot and fromInv.items[fromSlot]
    if not item then return resync(src, fromInv, toInv) end

    if toInv.type == 'shop' then return resync(src, fromInv, toInv) end

    local toSlot = tonumber(data.toSlot)
    local count = math.floor(tonumber(data.count) or 0)

    if fromInv.type == 'shop' then
        if count <= 0 then count = 1 end
        buy(src, fromInv, fromSlot, toInv, toSlot, math.min(count, 1000))
        return resync(src, toInv)
    end

    if count <= 0 or count > item.count then count = item.count end

    if not toSlot then toSlot = autoSlot(toInv, item.name, item.metadata) end
    if not toSlot or toSlot < 1 or toSlot > toInv.slots then return resync(src, fromInv, toInv) end
    if fromInv == toInv and fromSlot == toSlot then return resync(src, fromInv) end

    -- Dropping onto fresh ground creates a real drop
    if toInv.id == 'newdrop' then
        local drop = createDrop(src)
        drop.viewers[src] = true
        OpenSecondary[src] = drop.id
        NewDrops[src] = nil
        toInv = drop
        TriggerClientEvent('hmrp-inventory:client:setSecondary', src, InventoryPayload(drop))
    end

    local def = Items[item.name]
    local target = toInv.items[toSlot]
    local sameInv = fromInv == toInv
    local itemWeight = def.weight * count

    if target then
        if target.name == item.name and def.stack and MetadataEqual(target.metadata, item.metadata) then
            if not sameInv and GetWeight(toInv) + itemWeight > toInv.maxWeight then
                notify(src, 'Not enough space')
                return resync(src, fromInv, toInv)
            end
            target.count = target.count + count
            item.count = item.count - count
            if item.count <= 0 then fromInv.items[fromSlot] = nil end
        elseif count == item.count then
            if not sameInv then
                local tDef = Items[target.name]
                local targetWeight = tDef.weight * target.count
                if GetWeight(toInv) - targetWeight + itemWeight > toInv.maxWeight
                    or GetWeight(fromInv) - itemWeight + targetWeight > fromInv.maxWeight then
                    notify(src, 'Not enough space')
                    return resync(src, fromInv, toInv)
                end
            end
            fromInv.items[fromSlot], toInv.items[toSlot] = target, item
            target.slot, item.slot = fromSlot, toSlot
        else
            return resync(src, fromInv, toInv)
        end
    else
        if not sameInv and GetWeight(toInv) + itemWeight > toInv.maxWeight then
            notify(src, 'Not enough space')
            return resync(src, fromInv, toInv)
        end
        if count == item.count then
            toInv.items[toSlot] = item
            item.slot = toSlot
            fromInv.items[fromSlot] = nil
        else
            toInv.items[toSlot] = { name = item.name, count = count, metadata = DeepCopy(item.metadata), slot = toSlot }
            item.count = item.count - count
        end
    end

    if toInv.type == 'drop' then toInv.touched = os.time() end
    MarkDirty(fromInv)
    MarkDirty(toInv)
    SyncInventory(fromInv)
    if toInv ~= fromInv then SyncInventory(toInv) end
    if toInv.type == 'drop' and Drops[toInv.id] then broadcastDrops() end
    removeDropIfEmpty(fromInv)

    if fromInv.type == 'player' and toInv.type == 'player' and fromInv ~= toInv then
        print(('[hmrp-inventory] %s moved %dx %s from %s to %s'):format(GetPlayerName(src), count, item.name, fromInv.id, toInv.id))
    end
end)

---------------------------------------------------------------------------
-- Giving
---------------------------------------------------------------------------
RegisterNetEvent('hmrp-inventory:server:give', function(slot, count, target)
    local src = source
    target = tonumber(target)
    local inv = Inventories[PlayerInvId(src)]
    local targetInv = target and Inventories[PlayerInvId(target)]
    if not inv or not targetInv or target == src then return notify(src, 'Nobody nearby') end
    if #(pedCoords(src) - pedCoords(target)) > Config.GiveDistance then return notify(src, 'Player is too far away') end

    local item = inv.items[tonumber(slot)]
    if not item then return end
    count = math.floor(tonumber(count) or 0)
    if count <= 0 or count > item.count then count = item.count end
    local def = Items[item.name]

    if GetWeight(targetInv) + def.weight * count > targetInv.maxWeight or not autoSlot(targetInv, item.name, item.metadata) then
        return notify(src, 'They cannot carry that')
    end
    local name, metadata = item.name, DeepCopy(item.metadata)
    if RemoveItem(inv, name, count, nil, item.slot) then
        AddItem(targetInv, name, count, metadata)
        notify(src, ('You gave %dx %s'):format(count, def.label), 'success')
        notify(target, ('You received %dx %s'):format(count, def.label), 'success')
        TriggerClientEvent('hmrp-inventory:client:giveAnim', src)
        TriggerClientEvent('hmrp-inventory:client:giveAnim', target)
    end
end)
