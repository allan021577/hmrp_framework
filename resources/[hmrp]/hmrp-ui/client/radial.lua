-- Radial menu. Items added with AddRadialItem show on the main ring; an item
-- with `menu = 'id'` opens a menu registered with RegisterRadial.
--   item = { id, label, icon = 'fas fa-car', onSelect = function(menuId, item) end, menu = 'submenu', keepOpen, canShow = function() end }

local globalItems = {}      -- ordered list
local menus = {}            -- [id] = { id, title, items }
local disabled = false
local open = nil            -- { stack = { menuId }, page, shown = { items } }

local function findIndex(list, id)
    for i, it in ipairs(list) do if it.id == id then return i end end
end

local function AddRadialItem(item)
    if type(item) ~= 'table' then return end
    if item[1] then for _, it in ipairs(item) do AddRadialItem(it) end return end
    if not item.id then item.id = ('item_%d'):format(#globalItems + 1) end
    item.resource = item.resource or GetInvokingResource()
    local i = findIndex(globalItems, item.id)
    if i then globalItems[i] = item else globalItems[#globalItems + 1] = item end
    if open and #open.stack == 0 then RefreshRadial() end
end

local function RemoveRadialItem(id)
    local i = findIndex(globalItems, id)
    if i then table.remove(globalItems, i) end
    if open and #open.stack == 0 then RefreshRadial() end
end

local function RegisterRadial(menu)
    if type(menu) ~= 'table' or not menu.id then return end
    menus[menu.id] = menu
end

---------------------------------------------------------------------------
-- Built-in vehicle menu
---------------------------------------------------------------------------
local function myVehicle()
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    return veh ~= 0 and veh or nil
end

local function toggleDoor(i)
    local veh = myVehicle()
    if not veh then return end
    if GetVehicleDoorAngleRatio(veh, i) > 0.0 then SetVehicleDoorShut(veh, i, false) else SetVehicleDoorOpen(veh, i, false, false) end
end

local windows = {}
local function toggleWindow(i)
    local veh = myVehicle()
    if not veh then return end
    windows[veh] = windows[veh] or {}
    if windows[veh][i] then RollUpWindow(veh, i) windows[veh][i] = nil else RollDownWindow(veh, i) windows[veh][i] = true end
end

local function seat(i)
    local veh = myVehicle()
    if not veh then return end
    if not IsVehicleSeatFree(veh, i) then return Notify('That seat is taken', 'error') end
    if GetEntitySpeed(veh) > 3.0 then return Notify('Stop the vehicle first', 'error') end
    SetPedIntoVehicle(PlayerPedId(), veh, i)
end

local function door(i, label, icon) return { id = 'door' .. i, label = label, icon = icon or 'fas fa-door-open', keepOpen = true, onSelect = function() toggleDoor(i) end } end
local function win(i, label) return { id = 'win' .. i, label = label, icon = 'fas fa-window-maximize', keepOpen = true, onSelect = function() toggleWindow(i) end } end
local function seatItem(i, label) return { id = 'seat' .. i, label = label, icon = 'fas fa-chair', onSelect = function() seat(i) end } end

if Config.Radial.vehicleMenu then
    RegisterRadial({ id = 'hmrp_vehicle', title = 'Vehicle', items = {
        { id = 'engine', label = 'Engine', icon = 'fas fa-power-off', keepOpen = true, onSelect = function()
            local veh = myVehicle()
            if veh and GetPedInVehicleSeat(veh, -1) == PlayerPedId() then
                SetVehicleEngineOn(veh, not GetIsVehicleEngineRunning(veh), false, true)
            end
        end },
        { id = 'doors', label = 'Doors', icon = 'fas fa-door-open', menu = 'hmrp_vehicle_doors' },
        { id = 'windows', label = 'Windows', icon = 'fas fa-window-maximize', menu = 'hmrp_vehicle_windows' },
        { id = 'seats', label = 'Seats', icon = 'fas fa-chair', menu = 'hmrp_vehicle_seats' },
        { id = 'hood', label = 'Hood', icon = 'fas fa-car-side', keepOpen = true, onSelect = function() toggleDoor(4) end },
        { id = 'trunk', label = 'Trunk', icon = 'fas fa-box-open', keepOpen = true, onSelect = function() toggleDoor(5) end },
    } })
    RegisterRadial({ id = 'hmrp_vehicle_doors', title = 'Doors', items = {
        door(0, 'Front left'), door(1, 'Front right'), door(2, 'Rear left'), door(3, 'Rear right'),
    } })
    RegisterRadial({ id = 'hmrp_vehicle_windows', title = 'Windows', items = {
        win(0, 'Front left'), win(1, 'Front right'), win(2, 'Rear left'), win(3, 'Rear right'),
    } })
    RegisterRadial({ id = 'hmrp_vehicle_seats', title = 'Seats', items = {
        seatItem(-1, 'Driver'), seatItem(0, 'Passenger'), seatItem(1, 'Rear left'), seatItem(2, 'Rear right'),
    } })
end

---------------------------------------------------------------------------
-- Opening and rendering
---------------------------------------------------------------------------
local function visible(list)
    local out = {}
    for _, it in ipairs(list or {}) do
        local show = true
        if it.canShow then
            local ok, res = pcall(it.canShow)
            show = ok and res ~= false and res ~= nil
        end
        if show then out[#out + 1] = it end
    end
    return out
end

local function rootItems()
    local items = {}
    if Config.Radial.vehicleMenu and myVehicle() then
        items[#items + 1] = { id = '__vehicle', label = 'Vehicle', icon = 'fas fa-car', menu = 'hmrp_vehicle' }
    end
    for _, it in ipairs(visible(globalItems)) do items[#items + 1] = it end
    return items
end

function RefreshRadial()
    if not open then return end
    local menuId = open.stack[#open.stack]
    local all, title
    if menuId then
        local m = menus[menuId]
        all, title = visible(m and m.items), m and (m.title or m.label) or ''
    else
        all, title = rootItems(), nil
    end
    local per = Config.Radial.perPage
    local pages = #all <= per and 1 or math.ceil(#all / (per - 1))
    open.page = math.min(open.page or 1, pages)
    local shown = {}
    if pages == 1 then
        shown = all
    else
        local from = (open.page - 1) * (per - 1) + 1
        for i = from, math.min(#all, from + per - 2) do shown[#shown + 1] = all[i] end
        shown[#shown + 1] = { id = '__more', label = ('More (%d/%d)'):format(open.page, pages), icon = 'fas fa-ellipsis', __more = true }
    end
    open.shown = shown
    local payload = {}
    for i, it in ipairs(shown) do
        payload[i] = { label = it.label or '', icon = it.icon or 'fas fa-circle', iconColor = it.iconColor, sub = it.menu ~= nil }
    end
    Send('radial', { items = payload, title = title, back = #open.stack > 0, hold = Config.Radial.hold })
end

local function OpenRadial()
    if open or disabled or IsPauseMenuActive() or IsNuiFocused() then return end
    if GetResourceState('hmrp-core') == 'started' and (not exports['hmrp-core']:IsLoggedIn() or exports['hmrp-core']:IsDead()) then return end
    if #rootItems() == 0 then return end
    open = { stack = {}, page = 1 }
    RefreshRadial()
    Focus('radial', true, true)
    SetCursorLocation(0.5, 0.5)
end

local function HideRadial()
    if not open then return end
    open = nil
    Send('radialClose')
    Focus('radial', false)
end

RegisterNUICallback('radialSelect', function(d, cb)
    cb('ok')
    if not open then return end
    local item = open.shown and open.shown[tonumber(d.index) or 0]
    if not item then return HideRadial() end
    if item.__more then
        open.page = open.page + 1
        local menuId = open.stack[#open.stack]
        local all = menuId and visible(menus[menuId] and menus[menuId].items) or rootItems()
        if open.page > math.ceil(#all / (Config.Radial.perPage - 1)) then open.page = 1 end
        return RefreshRadial()
    end
    if item.menu then
        if not menus[item.menu] then return Notify('That menu does not exist', 'error') end
        open.stack[#open.stack + 1] = item.menu
        open.page = 1
        return RefreshRadial()
    end
    local menuId = open.stack[#open.stack]
    if not item.keepOpen then HideRadial() end
    if item.onSelect then CreateThread(function() SafeCall(item.onSelect, menuId, item) end) end
    if item.event then TriggerEvent(item.event, item.args) end
    if item.serverEvent then TriggerServerEvent(item.serverEvent, item.args) end
    if item.command then ExecuteCommand(item.command) end
    if item.keepOpen and open then RefreshRadial() end
end)

RegisterNUICallback('radialBack', function(_, cb)
    cb('ok')
    if not open then return end
    if #open.stack > 0 then
        open.stack[#open.stack] = nil
        open.page = 1
        RefreshRadial()
    else
        HideRadial()
    end
end)

RegisterNUICallback('radialClose', function(_, cb) cb('ok') HideRadial() end)

RegisterCommand('+hmrp_radial', function()
    if open and not Config.Radial.hold then return HideRadial() end
    OpenRadial()
end, false)
RegisterCommand('-hmrp_radial', function()
    if open and Config.Radial.hold then Send('radialRelease') end
end, false)
RegisterKeyMapping('+hmrp_radial', 'Radial menu', 'keyboard', Config.Radial.key)

exports('AddRadialItem', AddRadialItem)
exports('RemoveRadialItem', RemoveRadialItem)
exports('RegisterRadial', RegisterRadial)
exports('HideRadial', HideRadial)
exports('DisableRadial', function(state) disabled = state ~= false if disabled then HideRadial() end end)
exports('IsRadialOpen', function() return open ~= nil end)

-- Items registered by a resource go away when it stops
AddEventHandler('onResourceStop', function(res)
    for i = #globalItems, 1, -1 do
        if globalItems[i].resource == res then table.remove(globalItems, i) end
    end
end)
