-- Customisation: the client previews changes; the server prices the cart
-- again, takes payment and saves the vehicle's look.

local function playerName(p) return ('%s %s'):format(p.PlayerData.charinfo.firstname, p.PlayerData.charinfo.lastname) end

--- 'mechanic' (on duty, in a bay of their own business) or 'self' (none of the shop's mechanics on duty),
--- or nil + reason
local function customsMode(src, veh)
    local shopId = BayAt(GetEntityCoords(veh))
    if not shopId then return nil, 'Bring the vehicle into a bay at the shop' end
    if DistanceTo(src, veh) > 8.0 then return nil, 'Get closer to the vehicle' end
    if IsMechanic(src, nil, shopId) then return 'mechanic', shopId end
    local shopJob = ShopJob(shopId)
    if IsMechanic(src) then
        local def = HMRP.Shared.Jobs[shopJob]
        return nil, ('This bay belongs to %s'):format(def and def.label or Config.Shops[shopId].label)
    end
    if not Config.SelfService.enabled or not Config.SelfService.customs then return nil, 'Ask a mechanic' end
    if MechanicsOnDuty(shopJob) > 0 then return nil, 'A mechanic is on duty here: ask them, or call on your phone' end
    return 'self', shopId
end

MechCallback('hmrp-mechanic:server:customsOpen', function(src, netId)
    local veh = VehicleFromNet(netId)
    if not veh then return nil, 'No vehicle' end
    local mode, shopId = customsMode(src, veh)
    if not mode then return nil, shopId end
    local job, p = Job(src)
    local data = {
        mode = mode,
        shop = Config.Shops[shopId].label,
        performance = mode == 'self' or (job.grade >= Config.Grades.performance),
        markup = mode == 'self' and Config.SelfService.markup or 1.0,
        cash = p.Functions.GetMoney('cash'),
        bank = p.Functions.GetMoney('bank'),
        partsCost = Config.PartsCost,
        balance = mode == 'mechanic' and (HMRP.Functions.GetSocietyBalance(job.name) or 0) or nil,
        customers = {},
    }
    if mode == 'mechanic' then
        -- who to bill: players near the car (the driver first)
        local pos = GetEntityCoords(veh)
        local driver = GetPedInVehicleSeat(veh, -1)
        for _, osrc in ipairs(HMRP.Functions.GetPlayers()) do
            local op = HMRP.Functions.GetPlayer(osrc)
            if op and osrc ~= src and #(PedCoords(osrc) - pos) <= 12.0 then
                table.insert(data.customers, GetPlayerPed(osrc) == driver and 1 or #data.customers + 1, { id = osrc, name = playerName(op) })
            end
        end
    end
    return data
end)

local function saveProps(veh, props)
    local plate = PlateOf(veh)
    if not plate or type(props) ~= 'table' then return end
    local row = MySQL.single.await('SELECT model, props FROM hmrp_player_vehicles WHERE plate = ?', { plate })
    if not row then return end
    local ok, old = pcall(json.decode, row.props or '')
    props.plate, props.model = plate, row.model
    props.vtype = (ok and type(old) == 'table' and old.vtype) or GetVehicleType(veh)
    MySQL.update.await('UPDATE hmrp_player_vehicles SET props = ? WHERE plate = ?', { json.encode(props), plate })
end

MechCallback('hmrp-mechanic:server:customsFinish', function(src, netId, cart, props, payment, class)
    local veh = VehicleFromNet(netId)
    if not veh then return false, 'No vehicle' end
    local mode, shopId = customsMode(src, veh)
    if not mode then return false, shopId end
    if type(cart) ~= 'table' or next(cart) == nil then return false, 'Nothing to install' end
    class = math.floor(tonumber(class) or 0)
    if not Config.ClassMultiplier[class] then class = 0 end
    payment = type(payment) == 'table' and payment or {}

    local job, p = Job(src)
    if mode == 'mechanic' and job.grade < Config.Grades.performance then
        for key in pairs(cart) do
            if IsPerformanceChange(key) then return false, 'Performance upgrades need a higher grade' end
        end
    end

    local total = CartTotal(cart, class)
    local plate = PlateOf(veh) or '?'

    if mode == 'self' then
        local price = math.floor(total * Config.SelfService.markup)
        if payment.method ~= 'cash' and payment.method ~= 'bank' then return false, 'Choose how to pay' end
        if not p.Functions.RemoveMoney(payment.method, price, 'self-service-customs') then return false, 'You cannot afford it' end
        HMRP.Functions.AddSocietyMoney(ShopJob(shopId), price, ('Self-service upgrades %s'):format(plate))
        saveProps(veh, props)
        TriggerEvent('hmrp-mechanic:server:customised', src, plate, cart, price)
        return true, ('Paid $%s'):format(HMRP.Shared.CommaValue(price))
    end

    -- mechanic: the shop pays for the parts, the customer gets an invoice
    local parts = math.floor(total * Config.PartsCost)
    if not SocietyCharge(parts, ('Parts for %s'):format(plate), job.name) then
        return false, ('The shop cannot afford the parts ($%s)'):format(HMRP.Shared.CommaValue(parts))
    end
    local msg = ('Installed. Parts: $%s from the shop account'):format(HMRP.Shared.CommaValue(parts))
    if payment.method == 'invoice' then
        local cp = HMRP.Functions.GetPlayer(tonumber(payment.customer) or -1)
        if cp and GetResourceState('hmrp-banking') == 'started' then
            local senderName = ('%s (%s)'):format(playerName(p), job.label)
            exports['hmrp-banking']:CreateInvoice(cp.PlayerData.citizenid, total, ('Vehicle work on %s'):format(plate),
                job.name, senderName, nil, p.PlayerData.citizenid)
            msg = ('Installed. %s was sent an invoice for $%s'):format(playerName(cp), HMRP.Shared.CommaValue(total))
        end
    end
    saveProps(veh, props)
    TriggerEvent('hmrp-mechanic:server:customised', src, plate, cart, total)
    return true, msg
end)
