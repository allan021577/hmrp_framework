-- Phone app: list your vehicles, locate them, and have a valet drop one off.
-- The phone UI reaches these through hmrp-phone's request bridge.

local pending = {}      -- [src] = { plate, method, fee, expires }
local cooldown = {}     -- [src] = os.time() of the last delivery
ValetBusy = ValetBusy or {}        -- [plate] = true while being delivered (read by main.lua)

local function hasPhone(src)
    if GetResourceState('hmrp-inventory') ~= 'started' or GetResourceState('hmrp-phone') ~= 'started' then return true end
    local ok, has = pcall(function() return exports['hmrp-inventory']:HasItem(src, 'phone') end)
    return not ok or has
end

local function phoneNotify(src, title, text, kind)
    TriggerClientEvent('hmrp-garage:client:notify', src, title, text, kind)
end

local function deliveryFee(row)
    local fee = Config.Valet.fee
    if row.state == 'impound' and Config.Valet.impoundFee then fee = fee + Config.Impound.fee end
    return fee
end

GarageCallback('hmrp-garage:server:phoneList', function(src)
    local cid, p = CitizenId(src)
    if not cid then return nil, 'No character' end
    if not hasPhone(src) then return nil, 'No phone' end
    local list = {}
    for _, row in ipairs(GetOwnedVehicles(cid)) do
        local r = PublicRow(row)
        r.fee = deliveryFee(row)
        r.delivering = ValetBusy[row.plate] or false
        r.noValet = KindOf(row) ~= 'car'      -- boats and aircraft can only be located
        list[#list + 1] = r
    end
    return {
        vehicles = list,
        cash = p.Functions.GetMoney('cash'),
        bank = p.Functions.GetMoney('bank'),
        valet = Config.Valet.enabled,
        locate = Config.Locate.enabled,
        valetFee = Config.Valet.fee,
        impoundFee = Config.Impound.fee,
        delay = Config.Valet.delay,
    }
end)

GarageCallback('hmrp-garage:server:phoneLocate', function(src, plate)
    if not Config.Locate.enabled then return false, 'Locating is disabled' end
    local cid = CitizenId(src)
    if not cid or not hasPhone(src) then return false, 'No phone' end
    local row = GetOwnedVehicle(cid, plate)
    if not row then return false, 'That is not your vehicle' end

    local c, label
    if row.state == 'out' and row.entity then
        c = GetEntityCoords(row.entity)
        label = 'Last known position'
    elseif row.state == 'garaged' and Config.Garages[row.garage] then
        c = Config.Garages[row.garage].coords
        label = Config.Garages[row.garage].label
    elseif row.state == 'impound' then
        c = Config.Impound.ped
        label = Config.Impound.label
    elseif row.state == 'workshop' and GetResourceState('hmrp-mechanic') == 'started' then
        local shop = exports['hmrp-mechanic']:GetShop(row.garage)
        if not shop then return false, 'The vehicle could not be found' end
        c = shop.coords
        label = shop.label
    else
        return false, 'The vehicle could not be found'
    end
    return true, { x = c.x, y = c.y, label = label }
end)

GarageCallback('hmrp-garage:server:phoneDeliver', function(src, plate, method)
    if not Config.Valet.enabled then return false, 'Valet is unavailable' end
    local cid, p = CitizenId(src)
    if not cid or not hasPhone(src) then return false, 'No phone' end
    if pending[src] then return false, 'A valet is already on the way' end
    local last = cooldown[src]
    if last and os.time() - last < Config.Valet.cooldown then
        return false, ('Try again in %ds'):format(Config.Valet.cooldown - (os.time() - last))
    end
    if method ~= 'cash' and method ~= 'bank' then return false, 'Choose how to pay' end

    local row = GetOwnedVehicle(cid, plate)
    if not row then return false, 'That is not your vehicle' end
    if ValetBusy[row.plate] then return false, 'That vehicle is already on its way' end
    if row.state == 'workshop' then return false, 'That vehicle is booked in at a mechanic' end
    if KindOf(row) ~= 'car' then return false, 'Valet only delivers cars' end
    if row.state == 'out' and row.entity and VehicleOccupied(row.entity) then
        return false, 'Someone is in that vehicle'
    end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= 0 then return false, 'Get out of your vehicle first' end

    local fee = deliveryFee(row)
    if p.Functions.GetMoney(method) < fee then return false, ('Delivery costs $%s'):format(HMRP.Shared.CommaValue(fee)) end

    pending[src] = { plate = row.plate, method = method, fee = fee, expires = os.time() + 15 }
    TriggerClientEvent('hmrp-garage:client:valetSpot', src)
    return true, 'Finding a driver…'
end)

-- The client picked a road spot near the player
RegisterNetEvent('hmrp-garage:server:valetSpot', function(spot)
    local src = source
    local req = pending[src]
    if not req then return end
    pending[src] = nil

    local cid, p = CitizenId(src)
    if not cid then return end
    if type(spot) ~= 'table' then return phoneNotify(src, 'Valet', 'There is nowhere to drop it off here, try near a road', 'error') end
    local pos = vector3(tonumber(spot.x) or 0, tonumber(spot.y) or 0, tonumber(spot.z) or 0)
    if #(GetEntityCoords(GetPlayerPed(src)) - pos) > Config.Valet.distance.max + 40.0 then
        return phoneNotify(src, 'Valet', 'No driver could reach you here', 'error')
    end
    local row = GetOwnedVehicle(cid, req.plate)
    if not row or ValetBusy[row.plate] then return end
    if row.state == 'out' and row.entity and VehicleOccupied(row.entity) then
        return phoneNotify(src, 'Valet', 'Someone is in that vehicle', 'error')
    end
    if not p.Functions.RemoveMoney(req.method, req.fee, 'valet-delivery') then
        return phoneNotify(src, 'Valet', 'Payment failed', 'error')
    end

    ValetBusy[row.plate] = true
    cooldown[src] = os.time()

    -- Take a vehicle that is out off the street, keeping its fuel and damage
    if row.state == 'out' and row.entity and DoesEntityExist(row.entity) then
        local veh = row.entity
        local fuel = Entity(veh).state.fuel
        row.fuel = type(fuel) == 'number' and fuel or row.fuel
        row.engine = GetVehicleEngineHealth(veh)
        row.body = GetVehicleBodyHealth(veh)
        MySQL.update.await('UPDATE hmrp_player_vehicles SET fuel = ?, engine = ?, body = ? WHERE id = ?', { row.fuel, row.engine, row.body, row.id })
        DeleteEntity(veh)
    end
    -- mark it as out now so it can't be taken from a garage meanwhile
    MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'out', garage = NULL WHERE id = ?", { row.id })

    local label = VehicleLabel(row.model)
    phoneNotify(src, 'Valet', ('A driver is bringing your %s (%ds)'):format(label, Config.Valet.delay), 'success')

    SetTimeout(Config.Valet.delay * 1000, function()
        CreateThread(function()
            local veh = SpawnOwned(row, vector4(pos.x, pos.y, pos.z, tonumber(spot.h) or 0.0))
            ValetBusy[row.plate] = nil
            if not veh then
                if HMRP.Functions.GetPlayer(src) then p.Functions.AddMoney(req.method, req.fee, 'valet-refund') end
                MySQL.update.await("UPDATE hmrp_player_vehicles SET state = 'impound' WHERE id = ?", { row.id })
                return phoneNotify(src, 'Valet', 'The delivery failed, you were refunded. Your vehicle is at the impound.', 'error')
            end
            SetVehicleDoorsLocked(veh, 1)
            Keys('GiveKeys', src, row.plate, label)
            phoneNotify(src, 'Valet', ('Your %s has been dropped off nearby'):format(label), 'success')
            TriggerClientEvent('hmrp-garage:client:valetArrived', src, NetworkGetNetworkIdFromEntity(veh), { x = pos.x, y = pos.y, z = pos.z }, row.plate)
        end)
    end)
end)

-- Requests the client never answered
CreateThread(function()
    while true do
        Wait(5000)
        local now = os.time()
        for src, req in pairs(pending) do
            if now > req.expires then
                pending[src] = nil
                phoneNotify(src, 'Valet', 'No driver was available', 'error')
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    pending[source] = nil
    cooldown[source] = nil
end)
