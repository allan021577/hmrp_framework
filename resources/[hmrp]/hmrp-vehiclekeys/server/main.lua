-- Vehicle keys. A key is an inventory item whose metadata names the plate.
-- Temporary keys (test drives, carjacking, admin spawns, job vehicles) are kept
-- in memory and mirrored to the player's 'tempKeys' state bag.

local Inv = exports['hmrp-inventory']
local tempKeys = {}     -- [src] = { [plate] = true }
local lastHotwire = {}  -- [src] = os.time()

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

function NormalizePlate(plate)
    if not plate then return nil end
    plate = tostring(plate):gsub('^%s+', ''):gsub('%s+$', ''):upper()
    return plate ~= '' and plate or nil
end

local function plateOf(veh) return NormalizePlate(GetVehicleNumberPlateText(veh)) end

local function vehicleFromNet(netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
    return veh
end

local function distanceTo(src, veh)
    return #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh))
end

---------------------------------------------------------------------------
-- Keys
---------------------------------------------------------------------------
--- The inventory slots holding a key for this plate
local function keySlots(src, plate)
    local slots = {}
    for _, it in pairs(Inv:GetInventoryItems(src) or {}) do
        if it.name == Config.Item and type(it.metadata) == 'table' and NormalizePlate(it.metadata.plate) == plate then
            slots[#slots + 1] = it.slot
        end
    end
    return slots
end

function HasKeys(src, plate)
    plate = NormalizePlate(plate)
    if not plate then return false end
    if tempKeys[src] and tempKeys[src][plate] then return true end
    return #keySlots(src, plate) > 0
end

--- Gives a key item, unless the player already holds one for this plate
function GiveKeys(src, plate, label)
    plate = NormalizePlate(plate)
    if not plate or not HMRP.Functions.GetPlayer(src) then return false end
    if #keySlots(src, plate) > 0 then return true end
    local ok = Inv:AddItem(src, Config.Item, 1, { plate = plate, vehicle = label or plate })
    if ok then
        notify(src, ('You received the keys to %s'):format(label and ('%s (%s)'):format(label, plate) or plate), 'success')
    else
        -- no room: fall back to temporary keys so they can still drive it
        GiveTempKeys(src, plate)
        notify(src, 'Your pockets are full, the keys are temporary until you make room', 'error')
    end
    return ok
end

--- Takes every key for this plate from the player
function RemoveKeys(src, plate)
    plate = NormalizePlate(plate)
    if not plate then return 0 end
    local removed = 0
    for _, slot in ipairs(keySlots(src, plate)) do
        if Inv:RemoveItem(src, Config.Item, 1, nil, slot) then removed = removed + 1 end
    end
    RemoveTempKeys(src, plate)
    return removed
end

local function syncTemp(src)
    local list = {}
    for plate in pairs(tempKeys[src] or {}) do list[plate] = true end
    Player(src).state:set('tempKeys', list, true)
end

function GiveTempKeys(src, plate)
    plate = NormalizePlate(plate)
    if not plate then return false end
    tempKeys[src] = tempKeys[src] or {}
    tempKeys[src][plate] = true
    syncTemp(src)
    return true
end

function RemoveTempKeys(src, plate)
    plate = NormalizePlate(plate)
    if not plate or not tempKeys[src] or not tempKeys[src][plate] then return false end
    tempKeys[src][plate] = nil
    syncTemp(src)
    return true
end

local function clearTemp(src)
    tempKeys[src] = nil
    lastHotwire[src] = nil
    if GetPlayerName(src) then Player(src).state:set('tempKeys', {}, true) end
end
AddEventHandler('playerDropped', function() tempKeys[source] = nil lastHotwire[source] = nil end)
AddEventHandler('hmrp:server:playerUnloaded', function(src) clearTemp(src) end)

---------------------------------------------------------------------------
-- Locking
---------------------------------------------------------------------------
local function setLocked(veh, locked)
    SetVehicleDoorsLocked(veh, locked and 2 or 1)
    Entity(veh).state:set('locked', locked, true)
end

local function isLocked(veh)
    local st = Entity(veh).state.locked
    if st ~= nil then return st end
    return GetVehicleDoorLockStatus(veh) >= 2
end

local function toggleLock(src, veh, maxDist)
    local plate = plateOf(veh)
    if not plate or not HasKeys(src, plate) then return false, 'You do not have the keys' end
    if distanceTo(src, veh) > (maxDist or Config.LockDistance) + 3.0 then return false, 'Too far away' end
    local locked = not isLocked(veh)
    setLocked(veh, locked)
    TriggerClientEvent('hmrp-vehiclekeys:client:lockFeedback', src, NetworkGetNetworkIdFromEntity(veh), locked)
    return true, locked
end

HMRP.Functions.CreateCallback('hmrp-vehiclekeys:server:toggleLock', function(src, cb, netId)
    local veh = vehicleFromNet(netId)
    if not veh then return cb(false, 'No vehicle') end
    cb(toggleLock(src, veh))
end)

-- Using the key item locks or unlocks its vehicle if it is close enough
local function findByPlate(plate)
    for _, veh in ipairs(GetAllVehicles()) do
        if plateOf(veh) == plate then return veh end
    end
end

local function registerItems()
    Inv:RegisterUsableItem(Config.Item, function(src, _, item)
        local plate = item and type(item.metadata) == 'table' and NormalizePlate(item.metadata.plate)
        if not plate then return notify(src, 'These keys have no tag', 'error') end
        local veh = findByPlate(plate)
        if not veh or distanceTo(src, veh) > Config.UseItemDistance then
            return notify(src, ('%s is not nearby'):format(plate), 'error')
        end
        local ok, res = toggleLock(src, veh, Config.UseItemDistance)
        if not ok then notify(src, res, 'error') end
    end)

    if Config.Lockpick.enabled then
        Inv:RegisterUsableItem(Config.Lockpick.item, function(src)
            TriggerClientEvent('hmrp-vehiclekeys:client:lockpick', src)
        end)
    end
end
CreateThread(registerItems)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItems) end
end)

---------------------------------------------------------------------------
-- Lockpicking, hotwiring, carjacking
---------------------------------------------------------------------------
local picking = {}

RegisterNetEvent('hmrp-vehiclekeys:server:lockpickStart', function(netId)
    local src = source
    local veh = vehicleFromNet(netId)
    if veh and Inv:HasItem(src, Config.Lockpick.item) and distanceTo(src, veh) <= Config.Lockpick.distance + 2.0 then
        picking[src] = { veh = veh, started = GetGameTimer() }
        TriggerEvent('hmrp-vehiclekeys:lockpicking', src, veh)     -- hmrp-dispatch may report it
    end
end)

RegisterNetEvent('hmrp-vehiclekeys:server:lockpickFinish', function(netId)
    local src = source
    local p = picking[src]
    picking[src] = nil
    local veh = vehicleFromNet(netId)
    if not p or veh ~= p.veh then return end
    if GetGameTimer() - p.started < Config.Lockpick.time - 1000 then return end
    if distanceTo(src, veh) > Config.Lockpick.distance + 2.0 or not Inv:HasItem(src, Config.Lockpick.item) then return end
    if math.random(100) <= Config.Lockpick.chance then
        setLocked(veh, false)
        notify(src, 'The doors are open', 'success')
    else
        if math.random(100) <= Config.Lockpick.breakChance then
            Inv:RemoveItem(src, Config.Lockpick.item, 1)
            notify(src, 'Your lockpick broke', 'error')
        else
            notify(src, 'You failed to pick the lock', 'error')
        end
    end
end)

RegisterNetEvent('hmrp-vehiclekeys:server:hotwire', function(netId)
    local src = source
    local veh = vehicleFromNet(netId)
    if not veh or GetPedInVehicleSeat(veh, -1) ~= GetPlayerPed(src) then return end
    local now = os.time()
    if lastHotwire[src] and now - lastHotwire[src] < Config.Hotwire.cooldown then return end
    lastHotwire[src] = now
    TriggerEvent('hmrp-vehiclekeys:hotwiring', src, veh)           -- hmrp-dispatch may report it
    -- the client only asks; the server rolls the chance
    if math.random(100) <= Config.Hotwire.chance then
        Entity(veh).state:set('hotwired', true, true)
        notify(src, 'You hotwired the vehicle', 'success')
    else
        notify(src, 'You failed to hotwire it', 'error')
    end
end)

RegisterNetEvent('hmrp-vehiclekeys:server:carjacked', function(netId)
    if not Config.CarjackKeys then return end
    local src = source
    local veh = vehicleFromNet(netId)
    if not veh or GetPedInVehicleSeat(veh, -1) ~= GetPlayerPed(src) then return end
    if Entity(veh).state.owner then return end      -- player-owned vehicles never hand out keys
    GiveTempKeys(src, plateOf(veh))
end)

-- /car from hmrp-core: admins get temporary keys to what they spawn
RegisterNetEvent('hmrp-vehiclekeys:server:adminSpawned', function(netId)
    local src = source
    if not HMRP.Functions.HasPermission(src, 'admin') then return end
    local veh = vehicleFromNet(netId)
    if veh then GiveTempKeys(src, plateOf(veh)) end
end)

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('givekeys', 'Give keys to the vehicle you are in (admin)', { { name = 'id', help = 'Server ID (default: you)' } }, 'admin', function(src, args)
    local target = tonumber(args[1]) or src
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 then return notify(src, 'Get in the vehicle first', 'error') end
    if not HMRP.Functions.GetPlayer(target) then return notify(src, 'Player not found', 'error') end
    GiveKeys(target, plateOf(veh))
end)

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GiveKeys', GiveKeys)
exports('RemoveKeys', RemoveKeys)
exports('HasKeys', HasKeys)
exports('GiveTempKeys', GiveTempKeys)
exports('RemoveTempKeys', RemoveTempKeys)
exports('SetLocked', function(veh, locked) if DoesEntityExist(veh) then setLocked(veh, locked) end end)
