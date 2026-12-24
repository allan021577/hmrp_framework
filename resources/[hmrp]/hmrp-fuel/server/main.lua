-- Fuel: the vehicle's level lives in Entity(veh).state.fuel (0-100), which the
-- HUD and other scripts read. The server sets it for refuels and jerry cans.

local function notify(src, msg, t) HMRP.Functions.Notify(src, msg, t or 'info') end

local function vehicleFromNet(netId)
    local veh = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return nil end
    return veh
end

--- true at a gas station, or true and the dock at a boat or aircraft fuel dock
local function nearStation(src)
    local c = GetEntityCoords(GetPlayerPed(src))
    for _, s in ipairs(Config.Stations) do
        if #(c - s) <= Config.StationRadius then return true end
    end
    for _, d in ipairs(Config.FuelDocks or {}) do
        if #(c - d.coords) <= d.radius + 5.0 then return true, d end
    end
    return false
end

local function closeTo(src, veh, dist)
    return #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(veh)) <= (dist or Config.VehicleDistance) + 1.5
end

function GetFuel(veh)
    local f = Entity(veh).state.fuel
    if type(f) ~= 'number' then
        f = math.random(Config.StartFuel.min, Config.StartFuel.max) + 0.0
        Entity(veh).state:set('fuel', f, true)
    end
    return f
end

function SetFuel(veh, value)
    value = math.max(0.0, math.min(100.0, tonumber(value) or 0) + 0.0)
    Entity(veh).state:set('fuel', value, true)
    return value
end

-- First time a vehicle is driven: give it a starting level
RegisterNetEvent('hmrp-fuel:server:init', function(netId)
    local veh = vehicleFromNet(netId)
    if veh and closeTo(source, veh, 10.0) then GetFuel(veh) end
end)

---------------------------------------------------------------------------
-- Pump
---------------------------------------------------------------------------
HMRP.Functions.CreateCallback('hmrp-fuel:server:refuel', function(src, cb, netId, units, method)
    local p = HMRP.Functions.GetPlayer(src)
    local veh = vehicleFromNet(netId)
    units = math.floor(tonumber(units) or 0)
    if not p or not veh then return cb(false, 'No vehicle') end
    local atStation, dock = nearStation(src)
    if not atStation then return cb(false, 'You are not at a gas station') end
    if not closeTo(src, veh, dock and Config.DockVehicleDistance or nil) then return cb(false, 'The vehicle is too far away') end
    if method ~= 'cash' and method ~= 'bank' then return cb(false, 'Choose how to pay') end

    local current = GetFuel(veh)
    units = math.min(units, math.floor(100 - current))
    if units <= 0 then return cb(false, 'The tank is already full') end
    local cost = math.ceil(units * Config.PricePerUnit)
    if not p.Functions.RemoveMoney(method, cost, ('Fuel (%d%%)'):format(units)) then
        return cb(false, method == 'cash' and 'Not enough cash' or 'Not enough money in the bank')
    end
    local level = SetFuel(veh, current + units)
    cb(true, ('Paid $%s for fuel'):format(HMRP.Shared.CommaValue(cost)), level)
end)

HMRP.Functions.CreateCallback('hmrp-fuel:server:buyCan', function(src, cb, method)
    local p = HMRP.Functions.GetPlayer(src)
    if not p then return cb(false) end
    if not nearStation(src) then return cb(false, 'You are not at a gas station') end
    if method ~= 'cash' and method ~= 'bank' then method = 'cash' end
    local inv = exports['hmrp-inventory']
    if not inv:CanCarryItem(src, Config.JerryCan.item, 1) then return cb(false, 'You cannot carry that') end
    if not p.Functions.RemoveMoney(method, Config.JerryCan.price, 'Jerry can') then return cb(false, 'Not enough money') end
    inv:AddItem(src, Config.JerryCan.item, 1)
    cb(true, 'Bought a jerry can')
end)

---------------------------------------------------------------------------
-- Jerry can
---------------------------------------------------------------------------
local function registerItem()
    if GetResourceState('hmrp-inventory') ~= 'started' then return end
    exports['hmrp-inventory']:RegisterUsableItem(Config.JerryCan.item, function(src, name, item)
        TriggerClientEvent('hmrp-fuel:client:useCan', src, item and item.slot)
    end)
end
CreateThread(registerItem)
AddEventHandler('onResourceStart', function(res)
    if res == 'hmrp-inventory' then SetTimeout(500, registerItem) end
end)

RegisterNetEvent('hmrp-fuel:server:canUsed', function(slot, netId)
    local src = source
    local veh = vehicleFromNet(netId)
    if not veh or not closeTo(src, veh) then return end
    local current = GetFuel(veh)
    if current >= 99.5 then return notify(src, 'The tank is already full', 'error') end
    if not exports['hmrp-inventory']:RemoveItem(src, Config.JerryCan.item, 1, nil, tonumber(slot)) then return end
    SetFuel(veh, current + Config.JerryCan.amount)
    notify(src, 'You emptied the jerry can into the tank', 'success')
end)

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
HMRP.Functions.AddCommand('setfuel', 'Set the fuel of the vehicle you are in', { { name = 'amount', help = '0-100' } }, 'admin', function(src, args)
    local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
    if veh == 0 then return notify(src, 'You are not in a vehicle', 'error') end
    local v = SetFuel(veh, tonumber(args[1]) or 100)
    notify(src, ('Fuel set to %d%%'):format(math.floor(v)), 'success')
end)

---------------------------------------------------------------------------
-- Exports (vehicle entity handle)
---------------------------------------------------------------------------
exports('GetFuel', GetFuel)
exports('SetFuel', SetFuel)
