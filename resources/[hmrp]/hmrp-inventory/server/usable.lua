-- Using items: consumables, weapons, ammo and registered usable items.

local Core = exports['hmrp-core']
local Equipped = {}      -- [src] = { slot = n, name = 'weapon_x', serial = 'AB123456' }
local Busy = {}          -- [src] = true while a consume animation plays

local function notify(src, msg, t) Core:Notify(src, msg, t or 'error') end

---------------------------------------------------------------------------
-- Weapons
---------------------------------------------------------------------------
function ClearEquipped(src)
    Equipped[src] = nil
end

--- Called after every player inventory sync: disarm if the weapon left the slot/inventory.
function CheckEquippedWeapon(src)
    local eq = Equipped[src]
    if not eq then return end
    local inv = Inventories[PlayerInvId(src)]
    if not inv then Equipped[src] = nil return end
    local it = inv.items[eq.slot]
    if it and it.name == eq.name and it.metadata.serial == eq.serial then return end
    -- maybe it was just moved to another slot of the same inventory
    for slot, item in pairs(inv.items) do
        if item.name == eq.name and item.metadata.serial == eq.serial then
            eq.slot = slot
            TriggerClientEvent('hmrp-inventory:client:equippedSlot', src, slot)
            return
        end
    end
    Equipped[src] = nil
    TriggerClientEvent('hmrp-inventory:client:disarm', src)
end

local function useWeapon(src, inv, item, def)
    local eq = Equipped[src]
    if eq and eq.serial == item.metadata.serial then
        Equipped[src] = nil
        TriggerClientEvent('hmrp-inventory:client:disarm', src)
        return
    end
    Equipped[src] = { slot = item.slot, name = item.name, serial = item.metadata.serial }
    TriggerClientEvent('hmrp-inventory:client:equipWeapon', src, item.name, item.metadata.ammo or 0, item.slot)
end

local function useAmmo(src, inv, item, def)
    local eq = Equipped[src]
    local weapon = eq and inv.items[eq.slot]
    if not weapon then return notify(src, 'You have no weapon equipped') end
    local wDef = Items[weapon.name]
    if wDef.ammo ~= item.name then return notify(src, 'Wrong ammo for this weapon') end
    local current = weapon.metadata.ammo or 0
    local add = math.min(item.count, Config.MaxAmmo - current)
    if add <= 0 then return notify(src, 'Weapon is full', 'info') end
    if RemoveItem(inv, item.name, add, nil, item.slot) then
        weapon.metadata.ammo = current + add
        MarkDirty(inv)
        SyncInventory(inv)
        TriggerClientEvent('hmrp-inventory:client:addAmmo', src, add)
    end
end

RegisterNetEvent('hmrp-inventory:server:updateAmmo', function(ammo)
    local src = source
    local eq = Equipped[src]
    if not eq then return end
    local inv = Inventories[PlayerInvId(src)]
    local weapon = inv and inv.items[eq.slot]
    if not weapon or weapon.metadata.serial ~= eq.serial then return end
    ammo = math.floor(tonumber(ammo) or 0)
    -- ammo can only go down from the client
    if ammo >= 0 and ammo < (weapon.metadata.ammo or 0) then
        weapon.metadata.ammo = ammo
        MarkDirty(inv)
    end
end)

---------------------------------------------------------------------------
-- Consumables
---------------------------------------------------------------------------
local function useConsumable(src, inv, item, def)
    if Busy[src] then return end
    local c = def.consume
    if not RemoveItem(inv, item.name, 1, nil, item.slot) then return end
    Busy[src] = true
    TriggerClientEvent('hmrp-inventory:client:consume', src, item.name, c.anim, c.time or 3000)
    SetTimeout(c.time or 3000, function()
        Busy[src] = nil
        local p = Core:GetPlayer(src)
        if not p then return end
        if c.hunger then p.Functions.AddStatus('hunger', c.hunger) end
        if c.thirst then p.Functions.AddStatus('thirst', c.thirst) end
        if c.health then TriggerClientEvent('hmrp-inventory:client:heal', src, c.health) end
    end)
end

---------------------------------------------------------------------------
-- Use entry point
---------------------------------------------------------------------------
function UseSlot(src, slot)
    local inv = Inventories[PlayerInvId(src)]
    if not inv then return end
    local item = inv.items[tonumber(slot)]
    if not item then return end
    local def = Items[item.name]
    if not def then return end

    if Player(src).state.isDead then return end

    if def.type == 'weapon' then
        useWeapon(src, inv, item, def)
    elseif def.type == 'ammo' then
        useAmmo(src, inv, item, def)
    elseif UsableItems[item.name] then
        local ok, err = pcall(UsableItems[item.name].cb, src, item.name, DeepCopy(item))
        if not ok then print(('^1[hmrp-inventory] usable item %s errored: %s^7'):format(item.name, err)) end
    elseif def.consume then
        useConsumable(src, inv, item, def)
    else
        return notify(src, 'You cannot use this item', 'info')
    end
    if def.close then TriggerClientEvent('hmrp-inventory:client:close', src) end
end
exports('UseSlot', UseSlot)

RegisterNetEvent('hmrp-inventory:server:use', function(slot)
    UseSlot(source, slot)
end)

AddEventHandler('playerDropped', function()
    Equipped[source] = nil
    Busy[source] = nil
end)

---------------------------------------------------------------------------
-- Built-in usable items
---------------------------------------------------------------------------
RegisterUsableItem('id_card', function(src, name, item)
    local md = item.metadata or {}
    local text = ('ID: %s | DOB: %s | Sex: %s | CID: %s'):format(md.name or '?', md.dob or '?', md.gender or '?', md.citizenid or '?')
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, other in ipairs(GetPlayers()) do
        other = tonumber(other)
        if other == src or #(GetEntityCoords(GetPlayerPed(other)) - c) <= 3.0 then
            Core:Notify(other, text, 'info', 8000)
        end
    end
end)

RegisterUsableItem('repairkit', function(src, name, item)
    TriggerClientEvent('hmrp-inventory:client:useRepairKit', src, item.slot)
end)

RegisterNetEvent('hmrp-inventory:server:repairKitUsed', function(slot, netId)
    local src = source
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) > 6.0 then return end
    if RemoveItem(src, 'repairkit', 1, nil, slot) then
        TriggerClientEvent('hmrp-inventory:client:repairVehicle', src, netId)
    end
end)

-- Placeholders so the items do something until you write the real scripts
RegisterUsableItem('phone', function(src, name, item)
    notify(src, ('Your number is %s'):format(item.metadata and item.metadata.number or 'unknown'), 'info')
end)
