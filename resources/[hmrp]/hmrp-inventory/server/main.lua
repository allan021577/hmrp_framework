-- Core inventory model and public API.

Inventories = {}      -- [id] = inventory
OpenSecondary = {}    -- [src] = inventory id currently open next to the player inventory
UsableItems = {}      -- [name] = { cb = fn, resource = name }

local Core = exports['hmrp-core']

function DebugPrint(...)
    if Config.Debug then print('^5[hmrp-inventory]^7', ...) end
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function deepEqual(a, b)
    if a == b then return true end
    if type(a) ~= 'table' or type(b) ~= 'table' then
        -- treat nil and empty table as equal
        if (a == nil and type(b) == 'table' and next(b) == nil) or (b == nil and type(a) == 'table' and next(a) == nil) then
            return true
        end
        return false
    end
    for k, v in pairs(a) do if not deepEqual(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
MetadataEqual = deepEqual

local function copy(t)
    if type(t) ~= 'table' then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = copy(v) end
    return o
end
DeepCopy = copy

function PlayerInvId(src) return 'player:' .. tostring(src) end

--- Accepts a server id (number) or an inventory id (string) and returns the inventory.
function ResolveInventory(inv)
    if type(inv) == 'number' then return Inventories[PlayerInvId(inv)] end
    if type(inv) == 'string' then return Inventories[inv] end
    if type(inv) == 'table' and inv.id then return Inventories[inv.id] end
end

function GetWeight(inv)
    local w = 0
    for _, item in pairs(inv.items) do
        local def = Items[item.name]
        if def then w = w + (def.weight or 0) * item.count end
    end
    return w
end

function CreateInventory(id, invType, label, slots, maxWeight, items, extra)
    local inv = {
        id = id,
        type = invType,
        label = label,
        slots = slots,
        maxWeight = maxWeight,
        items = {},
        viewers = {},
        dirty = false,
    }
    if extra then for k, v in pairs(extra) do inv[k] = v end end
    for _, item in pairs(items or {}) do
        local def = Items[item.name]
        local slot = tonumber(item.slot)
        if def and slot and slot >= 1 and slot <= slots and (tonumber(item.count) or 0) > 0 then
            inv.items[slot] = { name = item.name, count = math.floor(item.count), metadata = item.metadata or {}, slot = slot, price = item.price }
        end
    end
    Inventories[id] = inv
    return inv
end

function SerializeItems(inv)
    local out = {}
    for slot, item in pairs(inv.items) do
        out[#out + 1] = { slot = slot, name = item.name, count = item.count, metadata = item.metadata }
    end
    return out
end

--- Payload sent to clients / NUI
function InventoryPayload(inv)
    local items = {}
    for slot, item in pairs(inv.items) do
        items[#items + 1] = { slot = slot, name = item.name, count = item.count, metadata = item.metadata, price = item.price }
    end
    return {
        id = inv.id,
        type = inv.type,
        label = inv.label,
        slots = inv.slots,
        maxWeight = inv.maxWeight,
        weight = GetWeight(inv),
        items = items,
    }
end

--- Pushes the current state of an inventory to its owner and every viewer.
function SyncInventory(inv)
    local payload = InventoryPayload(inv)
    local sent = {}
    if inv.owner and GetPlayerName(inv.owner) then
        TriggerClientEvent('hmrp-inventory:client:sync', inv.owner, payload)
        sent[inv.owner] = true
    end
    for src in pairs(inv.viewers) do
        if not sent[src] then TriggerClientEvent('hmrp-inventory:client:sync', src, payload) end
    end
    if inv.type == 'player' and inv.owner then
        CheckEquippedWeapon(inv.owner)
    end
end

function MarkDirty(inv)
    if inv.type == 'stash' or inv.type == 'trunk' or inv.type == 'glovebox' or inv.type == 'player' then
        inv.dirty = true
    end
end

local function newMetadata(name, metadata)
    metadata = copy(metadata) or {}
    local def = Items[name]
    if def and def.type == 'weapon' then
        metadata.serial = metadata.serial or ('%s%s'):format(string.char(math.random(65, 90), math.random(65, 90)), math.random(100000, 999999))
        if def.ammo then metadata.ammo = metadata.ammo or 0 end
    end
    return metadata
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function GetItemCount(invRef, name, metadata)
    local inv = ResolveInventory(invRef)
    if not inv then return 0 end
    local total = 0
    for _, item in pairs(inv.items) do
        if item.name == name and (metadata == nil or deepEqual(item.metadata, metadata)) then
            total = total + item.count
        end
    end
    return total
end

function HasItem(invRef, name, count)
    return GetItemCount(invRef, name) >= (count or 1)
end

function CanCarryItem(invRef, name, count)
    local inv = ResolveInventory(invRef)
    local def = Items[name]
    if not inv or not def then return false end
    count = count or 1
    if GetWeight(inv) + def.weight * count > inv.maxWeight then return false end
    if def.stack then
        for _, item in pairs(inv.items) do
            if item.name == name then return true end
        end
        for s = 1, inv.slots do if not inv.items[s] then return true end end
        return false
    end
    local free = 0
    for s = 1, inv.slots do if not inv.items[s] then free = free + 1 end end
    return free >= count
end

local function firstFreeSlot(inv, startAt)
    for s = startAt or 1, inv.slots do
        if not inv.items[s] then return s end
    end
end

--- Adds items. Returns true on success or false, reason.
function AddItem(invRef, name, count, metadata, slot)
    local inv = ResolveInventory(invRef)
    local def = Items[name]
    if not inv then return false, 'invalid_inventory' end
    if not def then return false, 'invalid_item' end
    count = math.floor(tonumber(count) or 1)
    if count <= 0 then return false, 'invalid_count' end
    if GetWeight(inv) + def.weight * count > inv.maxWeight then return false, 'too_heavy' end

    slot = tonumber(slot)
    if def.stack then
        metadata = newMetadata(name, metadata)
        local target
        if slot and inv.items[slot] then
            local it = inv.items[slot]
            if it.name == name and deepEqual(it.metadata, metadata) then target = slot end
        elseif slot and slot >= 1 and slot <= inv.slots then
            target = slot
        end
        if not target then
            for s, it in pairs(inv.items) do
                if it.name == name and deepEqual(it.metadata, metadata) then target = s break end
            end
        end
        target = target or firstFreeSlot(inv)
        if not target then return false, 'no_space' end
        if inv.items[target] then
            inv.items[target].count = inv.items[target].count + count
        else
            inv.items[target] = { name = name, count = count, metadata = metadata, slot = target }
        end
    else
        -- unique items take one slot each
        local free = {}
        if slot and slot >= 1 and slot <= inv.slots and not inv.items[slot] then free[1] = slot end
        local s = 0
        while #free < count do
            s = firstFreeSlot(inv, s + 1)
            if not s then return false, 'no_space' end
            if s ~= free[1] then free[#free + 1] = s end
        end
        for i = 1, count do
            inv.items[free[i]] = { name = name, count = 1, metadata = newMetadata(name, metadata), slot = free[i] }
        end
    end
    MarkDirty(inv)
    SyncInventory(inv)
    return true
end

--- Removes items. When `slot` is given only that slot is used.
function RemoveItem(invRef, name, count, metadata, slot)
    local inv = ResolveInventory(invRef)
    if not inv or not Items[name] then return false end
    count = math.floor(tonumber(count) or 1)
    if count <= 0 then return false end

    slot = tonumber(slot)
    if slot then
        local it = inv.items[slot]
        if not it or it.name ~= name or it.count < count then return false end
        it.count = it.count - count
        if it.count <= 0 then inv.items[slot] = nil end
    else
        if GetItemCount(inv, name, metadata) < count then return false end
        local remaining = count
        for s = 1, inv.slots do
            local it = inv.items[s]
            if it and it.name == name and (metadata == nil or deepEqual(it.metadata, metadata)) then
                local take = math.min(it.count, remaining)
                it.count = it.count - take
                remaining = remaining - take
                if it.count <= 0 then inv.items[s] = nil end
                if remaining <= 0 then break end
            end
        end
    end
    MarkDirty(inv)
    SyncInventory(inv)
    return true
end

function GetSlot(invRef, slot)
    local inv = ResolveInventory(invRef)
    return inv and inv.items[tonumber(slot)]
end

function SetMetadata(invRef, slot, metadata)
    local inv = ResolveInventory(invRef)
    local it = inv and inv.items[tonumber(slot)]
    if not it then return false end
    it.metadata = metadata or {}
    MarkDirty(inv)
    SyncInventory(inv)
    return true
end

function ClearInventory(invRef, keep)
    local inv = ResolveInventory(invRef)
    if not inv then return false end
    local keepSet = {}
    for _, n in ipairs(keep or {}) do keepSet[n] = true end
    for s, it in pairs(inv.items) do
        if not keepSet[it.name] then inv.items[s] = nil end
    end
    MarkDirty(inv)
    SyncInventory(inv)
    return true
end

function GetInventoryItems(invRef)
    local inv = ResolveInventory(invRef)
    return inv and SerializeItems(inv) or {}
end

--- Register a callback for an item: cb(source, item, slotData)
function RegisterUsableItem(name, cb)
    UsableItems[name] = { cb = cb, resource = GetInvokingResource() or GetCurrentResourceName() }
end

AddEventHandler('onResourceStop', function(res)
    for name, u in pairs(UsableItems) do
        if u.resource == res and res ~= GetCurrentResourceName() then UsableItems[name] = nil end
    end
end)

--- Register a stash at runtime (from another resource).
function RegisterStash(id, label, slots, maxWeight, coords, job, personal)
    Config.Stashes[id] = { label = label, slots = slots or 50, maxWeight = maxWeight or 100000, coords = coords, job = job, personal = personal, radius = 2.0 }
end

exports('AddItem', AddItem)
exports('RemoveItem', RemoveItem)
exports('GetItemCount', GetItemCount)
exports('HasItem', HasItem)
exports('CanCarryItem', CanCarryItem)
exports('GetSlot', GetSlot)
exports('SetMetadata', SetMetadata)
exports('ClearInventory', ClearInventory)
exports('GetInventoryItems', GetInventoryItems)
exports('GetItems', function() return Items end)
exports('RegisterUsableItem', RegisterUsableItem)
exports('RegisterStash', RegisterStash)
exports('GetWeight', function(ref) local inv = ResolveInventory(ref) return inv and GetWeight(inv) or 0 end)

---------------------------------------------------------------------------
-- Player inventories (stored on hmrp_characters.inventory)
---------------------------------------------------------------------------
local function savePlayerInventory(inv)
    if not inv or not inv.citizenid then return end
    MySQL.update('UPDATE hmrp_characters SET inventory = ? WHERE citizenid = ?', { json.encode(SerializeItems(inv)), inv.citizenid })
    inv.dirty = false
end

local function loadPlayer(src, citizenid, charinfo)
    local raw = MySQL.scalar.await('SELECT inventory FROM hmrp_characters WHERE citizenid = ?', { citizenid })
    local items = raw and json.decode(raw) or {}
    local inv = CreateInventory(PlayerInvId(src), 'player', ('%s %s'):format(charinfo.firstname, charinfo.lastname),
        Config.PlayerSlots, Config.PlayerMaxWeight, items, { owner = src, citizenid = citizenid })

    if raw == nil then
        -- brand new character
        for _, start in ipairs(Config.StartingItems) do
            local md = start.metadata
            if start.name == 'id_card' then
                md = { citizenid = citizenid, name = ('%s %s'):format(charinfo.firstname, charinfo.lastname), dob = charinfo.dob, gender = charinfo.gender == 1 and 'F' or 'M' }
            elseif start.name == 'phone' then
                md = { number = charinfo.phone }
            end
            AddItem(inv, start.name, start.count, md)
        end
        savePlayerInventory(inv)
    end
    SyncInventory(inv)
    DebugPrint(('loaded inventory for %s (%s)'):format(src, citizenid))
end

AddEventHandler('hmrp:server:playerLoaded', function(player)
    local pd = player.PlayerData
    loadPlayer(pd.source, pd.citizenid, pd.charinfo)
end)

AddEventHandler('hmrp:server:playerUnloaded', function(src)
    local inv = Inventories[PlayerInvId(src)]
    if inv then
        savePlayerInventory(inv)
        Inventories[inv.id] = nil
    end
    CloseSecondary(src)
    ClearEquipped(src)
end)

AddEventHandler('hmrp:server:clearInventoryOnDeath', function(src)
    ClearInventory(src, { 'id_card', 'phone' })
end)

-- Pick up already-loaded players when the inventory resource restarts
CreateThread(function()
    Wait(1000)
    for _, src in ipairs(Core:GetPlayers()) do
        local p = Core:GetPlayer(src)
        if p and not Inventories[PlayerInvId(src)] then
            loadPlayer(src, p.PlayerData.citizenid, p.PlayerData.charinfo)
        end
    end
end)

---------------------------------------------------------------------------
-- Persistent inventories (stash / trunk / glovebox) in hmrp_inventories
---------------------------------------------------------------------------
function LoadPersistent(id, invType, label, slots, maxWeight, extra)
    local inv = Inventories[id]
    if inv then
        if extra then for k, v in pairs(extra) do inv[k] = v end end
        return inv
    end
    local raw = MySQL.scalar.await('SELECT items FROM hmrp_inventories WHERE id = ?', { id })
    return CreateInventory(id, invType, label, slots, maxWeight, raw and json.decode(raw) or {}, extra)
end

local function savePersistent(inv)
    local items = SerializeItems(inv)
    if #items == 0 then
        MySQL.update('DELETE FROM hmrp_inventories WHERE id = ?', { inv.id })
    else
        MySQL.prepare('INSERT INTO hmrp_inventories (id, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = VALUES(items)', { inv.id, json.encode(items) })
    end
    inv.dirty = false
end

local function saveAll(unloadIdle)
    for id, inv in pairs(Inventories) do
        if inv.dirty then
            if inv.type == 'player' then savePlayerInventory(inv) else savePersistent(inv) end
        end
        if unloadIdle and (inv.type == 'trunk' or inv.type == 'glovebox') and not inv.dirty and next(inv.viewers) == nil then
            Inventories[id] = nil
        end
    end
end

CreateThread(function()
    while true do
        Wait(Config.SaveInterval * 1000)
        saveAll(true)
    end
end)

AddEventHandler('hmrp:server:autoSave', function() saveAll(false) end)
AddEventHandler('txAdmin:events:serverShuttingDown', function() saveAll(false) end)
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then saveAll(false) end
end)
