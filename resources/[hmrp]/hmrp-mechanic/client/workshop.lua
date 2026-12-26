-- Workshop: car lifts, work orders and customer pickup, towing, extra vehicle
-- actions (tuning laptop, book in), service history.

local function cb(name, ...) return HMRP.Functions.AwaitCallback(name, ...) end
local function result(ok, msg) Notify(msg or (ok and 'Done' or 'Failed'), ok and 'success' or 'error') end

RegisterNetEvent('hmrp-mechanic:client:phoneNotify', function(title, text, icon)
    if GetResourceState('hmrp-phone') == 'started' then
        exports['hmrp-phone']:Notify(title, text, icon or 'garage')
    else
        Notify(text, 'info')
    end
end)

local function props(veh)
    if GetResourceState('hmrp-garage') ~= 'started' then return nil end
    return exports['hmrp-garage']:GetVehicleProperties(veh)
end

local function vehicleName(veh)
    local name = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
    return name ~= 'NULL' and name or GetDisplayNameFromVehicleModel(GetEntityModel(veh))
end

local function findByPlate(plate)
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local p = GetVehicleNumberPlateText(veh):gsub('^%s+', ''):gsub('%s+$', ''):upper()
        if p == plate then return veh end
    end
end

---------------------------------------------------------------------------
-- Lifts
---------------------------------------------------------------------------
local function useLift(shopId, index)
    CreateThread(function() result(cb('hmrp-mechanic:server:lift', shopId, index)) end)
end

---------------------------------------------------------------------------
-- Work orders (tablet tab) and booking in
---------------------------------------------------------------------------
RegisterNUICallback('workOrders', function(_, reply)
    CreateThread(function()
        local data, err = cb('hmrp-mechanic:server:workOrders')
        reply(data or { error = err or 'Unavailable' })
    end)
end)

RegisterNUICallback('orderAction', function(d, reply)
    CreateThread(function()
        local extra = { price = d.price, notes = d.notes }
        if d.action == 'park' then
            local veh = findByPlate(tostring(d.plate or ''))
            if veh then extra.netId, extra.props = NetworkGetNetworkIdFromEntity(veh), props(veh) end
        end
        local ok, msg = cb('hmrp-mechanic:server:orderAction', d.id, d.action, extra)
        result(ok, msg)
        local data = cb('hmrp-mechanic:server:workOrders')
        reply({ ok = ok, error = not ok and msg or nil, data = data })
    end)
end)

RegisterNUICallback('history', function(d, reply)
    CreateThread(function() reply({ list = cb('hmrp-mechanic:server:history', d.plate) or {} }) end)
end)

function BookIn(veh)
    if UiView then return end
    local ped = PlayerPedId()
    if GetVehiclePedIsIn(ped, false) == veh then return Notify('Get out of the vehicle first', 'error') end
    OpenUi('bookin', { vehicle = vehicleName(veh), plate = GetVehicleNumberPlateText(veh) })
    BookInVeh = veh
end

AddEventHandler('hmrp-mechanic:client:uiClosed', function(view)
    if view == 'bookin' then BookInVeh = nil end
end)

RegisterNUICallback('bookIn', function(d, reply)
    local veh = BookInVeh
    BookInVeh = nil
    if not veh or not DoesEntityExist(veh) then CloseUi() return reply({ ok = false }) end
    CreateThread(function()
        local ok, msg = cb('hmrp-mechanic:server:bookIn', NetworkGetNetworkIdFromEntity(veh), d.notes, props(veh), vehicleName(veh))
        result(ok, msg)
        if ok then CloseUi() end
        reply({ ok = ok, error = not ok and msg or nil })
    end)
end)

---------------------------------------------------------------------------
-- Customer pickup
---------------------------------------------------------------------------
local function openPickup()
    CreateThread(function()
        local data, err = cb('hmrp-mechanic:server:pickupList')
        if not data then return Notify(err or 'Unavailable', 'error') end
        if #data.orders == 0 then return Notify('You have nothing booked in here', 'info') end
        local labels = { open = 'Waiting', working = 'Being worked on', ready = 'Ready' }
        local items = {}
        for _, o in ipairs(data.orders) do
            items[#items + 1] = {
                label = ('%s (%s)'):format(o.vehicle or o.plate, o.plate), value = o.id,
                note = labels[o.status] or o.status, disabled = o.out, accent = o.status == 'ready',
            }
        end
        OpenMenu(data.shop, 'Collect your vehicle', items, function(id)
            CloseUi()
            result(cb('hmrp-mechanic:server:pickup', id))
        end)
    end)
end

---------------------------------------------------------------------------
-- Towing (flatbeds)
---------------------------------------------------------------------------
local function canTow()
    local job = MyJob()
    return job and Config.Towing.jobs[job.name] and job.onDuty or false
end

local function flatbedNear(veh, dist)
    local pos = GetEntityCoords(veh)
    for _, v in ipairs(GetGamePool('CVehicle')) do
        if v ~= veh then
            local model = GetEntityModel(v)
            for name, def in pairs(Config.Towing.flatbeds) do
                if model == joaat(name) and #(GetEntityCoords(v) - pos) < (dist or 12.0) then return v, def end
            end
        end
    end
end

local function loadedOn(flatbed)
    for _, v in ipairs(GetGamePool('CVehicle')) do
        if IsEntityAttachedToEntity(v, flatbed) then return v end
    end
end

local function isFlatbed(veh)
    local model = GetEntityModel(veh)
    for name in pairs(Config.Towing.flatbeds) do if model == joaat(name) then return true end end
    return false
end

local function loadVehicle(veh)
    local flatbed, def = flatbedNear(veh)
    if not flatbed then return Notify('Back a flatbed up to it first', 'error') end
    if loadedOn(flatbed) then return Notify('The flatbed is already loaded', 'error') end
    if not IsVehicleSeatFree(veh, -1) then return Notify('Someone is in the driver seat', 'error') end
    if GetEntityModel(veh) == GetEntityModel(flatbed) or GetVehicleClass(veh) >= 14 and GetVehicleClass(veh) ~= 18 then
        return Notify('That does not fit on a flatbed', 'error')
    end
    CreateThread(function()
        if not Progress('Winching it up', 5000, 'kit', veh) then return end
        if not RequestControl(veh) then return Notify('Could not get hold of the vehicle', 'error') end
        local min = GetModelDimensions(GetEntityModel(veh))
        local bone = GetEntityBoneIndexByName(flatbed, 'bodyshell')
        AttachEntityToEntity(veh, flatbed, bone ~= -1 and bone or 0, def.offset.x, def.offset.y, def.offset.z - min.z,
            0.0, 0.0, 0.0, false, false, true, false, 20, true)
        Notify('Loaded', 'success')
    end)
end

local function unloadVehicle(flatbed)
    local veh = loadedOn(flatbed)
    if not veh then return Notify('Nothing is loaded', 'error') end
    CreateThread(function()
        if not Progress('Lowering it down', 4000, 'kit', flatbed) then return end
        if not RequestControl(veh) then return Notify('Could not get hold of the vehicle', 'error') end
        DetachEntity(veh, true, true)
        local pos = GetOffsetFromEntityInWorldCoords(flatbed, 0.0, -9.0, 0.0)
        SetEntityCoords(veh, pos.x, pos.y, pos.z, false, false, false, false)
        SetEntityHeading(veh, GetEntityHeading(flatbed))
        SetVehicleOnGroundProperly(veh)
        Notify('Unloaded', 'success')
    end)
end

local function nearImpound(veh)
    return #(GetEntityCoords(veh) - Config.Towing.impound.coords) <= Config.Towing.impound.radius
end

--- The flatbed/tow truck carrying veh, if any
local function carrierOf(veh)
    local att = GetEntityAttachedTo(veh)
    if att ~= 0 then return att end
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local m = GetEntityModel(v)
        if (m == joaat('towtruck') or m == joaat('towtruck2')) and GetEntityAttachedToTowTruck(v) == veh then return v end
    end
end

local function impound(veh)
    local carrier = carrierOf(veh)
    if not carrier then return Notify('Load it onto a flatbed or tow truck first', 'error') end
    CreateThread(function()
        result(cb('hmrp-mechanic:server:towImpound', NetworkGetNetworkIdFromEntity(veh), NetworkGetNetworkIdFromEntity(carrier)))
    end)
end

---------------------------------------------------------------------------
-- Targets and E fallback
---------------------------------------------------------------------------
HMRP.Functions.WhenTargetReady(function(target)
    for id, shop in pairs(Config.Shops) do
        for i, lift in ipairs(shop.lifts or {}) do
            target:AddSphereZone({
                name = ('mechanic_lift_%s_%d'):format(id, i), coords = lift.control, radius = 1.0,
                options = { {
                    name = 'mechanic_lift', label = 'Raise / lower lift', icon = 'fas fa-up-down', distance = 2.0,
                    canInteract = function() return IsMechanic(nil, id) end,
                    onSelect = function() useLift(id, i) end,
                } },
            })
        end
        if shop.pickup then
            target:AddSphereZone({
                name = ('mechanic_pickup_%s'):format(id), coords = shop.pickup, radius = 1.2,
                options = { {
                    name = 'mechanic_pickup', label = 'Collect my vehicle', icon = 'fas fa-key', distance = 2.5,
                    onSelect = openPickup,
                } },
            })
        end
    end

    target:AddGlobalVehicle({
        {
            name = 'mechanic:laptop', label = 'Tuning laptop', icon = 'fas fa-laptop-code', distance = 3.0,
            canInteract = function() return IsMechanic(math.min(Config.Grades.tuning, Config.Grades.nitrous, Config.Grades.swap)) end,
            onSelect = function(data) OpenLaptop(data.entity) end,
        },
        {
            name = 'mechanic:bookin', label = 'Book in (work order)', icon = 'fas fa-clipboard-list', distance = 3.0,
            canInteract = function(entity)
                local bay = InBay(GetEntityCoords(entity))
                return bay ~= nil and IsMechanic(Config.Grades.workOrders, bay)
            end,
            onSelect = function(data) BookIn(data.entity) end,
        },
        {
            name = 'mechanic:load', label = 'Load onto flatbed', icon = 'fas fa-truck-ramp-box', distance = 4.0,
            canInteract = function(entity) return canTow() and not isFlatbed(entity) and not IsEntityAttached(entity) and flatbedNear(entity) ~= nil end,
            onSelect = function(data) loadVehicle(data.entity) end,
        },
        {
            name = 'mechanic:unload', label = 'Unload flatbed', icon = 'fas fa-truck-ramp-box', distance = 4.0,
            canInteract = function(entity) return canTow() and isFlatbed(entity) and loadedOn(entity) ~= nil end,
            onSelect = function(data) unloadVehicle(data.entity) end,
        },
        {
            name = 'mechanic:impound', label = 'Impound vehicle', icon = 'fas fa-warehouse', distance = 5.0,
            canInteract = function(entity) return canTow() and nearImpound(entity) and not isFlatbed(entity) and carrierOf(entity) ~= nil end,
            onSelect = function(data) impound(data.entity) end,
        },
    })
end)

-- Without hmrp-target: E at lift controls and pickup desks
CreateThread(function()
    while true do
        local sleep = 1000
        if GetResourceState('hmrp-target') ~= 'started' and not UiView and exports['hmrp-core']:IsLoggedIn() then
            local pos = GetEntityCoords(PlayerPedId())
            for id, shop in pairs(Config.Shops) do
                if IsMechanic(nil, id) then
                    for i, lift in ipairs(shop.lifts or {}) do
                        if #(pos - lift.control) < 1.5 then
                            sleep = 0
                            HMRP.Functions.DrawText3D(lift.control, '[E] Raise / lower lift')
                            if IsControlJustReleased(0, 38) then useLift(id, i) end
                        end
                    end
                end
                if shop.pickup and #(pos - shop.pickup) < 1.5 then
                    sleep = 0
                    HMRP.Functions.DrawText3D(shop.pickup, '[E] Collect my vehicle')
                    if IsControlJustReleased(0, 38) then openPickup() end
                end
            end
        end
        Wait(sleep)
    end
end)

-- Lift markers and pickup desk markers
CreateThread(function()
    while true do
        local sleep = 1000
        local pos = GetEntityCoords(PlayerPedId())
        for _, shop in pairs(Config.Shops) do
            if #(pos - shop.blip.coords) < 60.0 then
                sleep = 0
                for _, lift in ipairs(shop.lifts or {}) do
                    local c = lift.coords
                    DrawMarker(43, c.x, c.y, c.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, c.w, 2.6, 5.2, 0.15, 240, 140, 40, 60, false, false, 2, false, nil, nil, false)
                end
                if shop.pickup then
                    DrawMarker(2, shop.pickup.x, shop.pickup.y, shop.pickup.z, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.25, 0.25, 0.2, 240, 140, 40, 160, true, true, 2, false, nil, nil, false)
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterCommand('laptop', function()
    if not IsMechanic() then return Notify('You need to be an on-duty mechanic', 'error') end
    OpenLaptop()
end, false)

---------------------------------------------------------------------------
-- Radial menu (hmrp-ui): a Mechanic menu while on duty
---------------------------------------------------------------------------
local function addRadial()
    if GetResourceState('hmrp-ui') ~= 'started' then return end
    local ui = exports['hmrp-ui']
    local function nearVeh() return ClosestVehicle(4.0) end
    ui:RegisterRadial({ id = 'hmrp_mechanic', title = 'Mechanic', items = {
        { id = 'diagnose', label = 'Diagnose', icon = 'fas fa-stethoscope', onSelect = function()
            local veh = nearVeh()
            if veh then OpenDiagnostics(veh) else Notify('No vehicle nearby', 'error') end
        end },
        { id = 'laptop', label = 'Tuning laptop', icon = 'fas fa-laptop-code', onSelect = function() OpenLaptop() end },
        { id = 'bookin', label = 'Book in', icon = 'fas fa-clipboard-list', onSelect = function()
            local veh = nearVeh()
            if veh and InBay(GetEntityCoords(veh)) then BookIn(veh) else Notify('Bring the vehicle into a bay', 'error') end
        end },
        { id = 'customs', label = 'Customise', icon = 'fas fa-paintbrush', onSelect = function()
            local veh = nearVeh()
            if veh and InBay(GetEntityCoords(veh)) then OpenCustoms(veh) else Notify('Bring the vehicle into a bay', 'error') end
        end },
    } })
    ui:AddRadialItem({ id = 'hmrp_mechanic', label = 'Mechanic', icon = 'fas fa-wrench', iconColor = '#f08a24', menu = 'hmrp_mechanic',
        canShow = function() return IsMechanic() end })
end

CreateThread(function() Wait(1000) addRadial() end)
AddEventHandler('onResourceStart', function(res) if res == 'hmrp-ui' then Wait(500) addRadial() end end)
