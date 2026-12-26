-- Mechanic client: shops, NUI plumbing, progress, menus, self-service.

function Notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

function MyJob()
    local pd = exports['hmrp-core']:GetPlayerData()
    return pd and pd.job
end

--- On duty at any mechanic business (and at least minGrade). With shopId: only if my business owns that shop.
function IsMechanic(minGrade, shopId)
    local job = MyJob()
    if not job or not IsBusiness(job.name) or not job.onDuty or (job.grade or 0) < (minGrade or 0) then return false end
    return not shopId or ShopJob(shopId) == job.name
end

--- Works for a mechanic business (on or off duty). With shopId: that shop's business.
function IsStaff(shopId)
    local job = MyJob()
    if not job or not IsBusiness(job.name) then return false end
    return not shopId or ShopJob(shopId) == job.name
end

function InBay(coords)
    for id, shop in pairs(Config.Shops) do
        for _, bay in ipairs(shop.bays) do
            if #(coords - bay.coords) <= bay.radius then return id, shop end
        end
    end
end

function AtStation(coords)
    if InBay(coords) then return true end
    for _, s in ipairs(Config.SelfService.stations) do
        if #(coords - s.coords) <= s.radius then return true end
    end
    return false
end

function ClosestVehicle(maxDist)
    local ped = PlayerPedId()
    local inside = GetVehiclePedIsIn(ped, false)
    if inside ~= 0 then return inside end
    local pos = GetEntityCoords(ped)
    local best, bestDist
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local d = #(pos - GetEntityCoords(veh))
        if d <= (maxDist or 5.0) and (not bestDist or d < bestDist) then best, bestDist = veh, d end
    end
    return best
end

function RequestControl(veh, timeout)
    local t = GetGameTimer() + (timeout or 2000)
    NetworkRequestControlOfEntity(veh)
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() < t do
        NetworkRequestControlOfEntity(veh)
        Wait(50)
    end
    return NetworkHasControlOfEntity(veh)
end

---------------------------------------------------------------------------
-- NUI
---------------------------------------------------------------------------
UiView = nil

function OpenUi(view, data)
    UiView = view
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', view = view, data = data })
end

function CloseUi()
    if not UiView then return end
    local view = UiView
    UiView = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    TriggerEvent('hmrp-mechanic:client:uiClosed', view)
end

RegisterNUICallback('close', function(_, cb) CloseUi() cb('ok') end)

---------------------------------------------------------------------------
-- Progress (with animation). Returns true if it finished.
---------------------------------------------------------------------------
local ANIMS = {
    hood = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1, door = 4 },
    wheel = { scenario = 'CODE_HUMAN_MEDIC_KNEEL' },
    under = { scenario = 'WORLD_HUMAN_VEHICLE_MECHANIC' },
    body = { scenario = 'WORLD_HUMAN_WELDING' },
    clean = { scenario = 'WORLD_HUMAN_MAID_CLEAN' },
    kit = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    lift = { scenario = 'WORLD_HUMAN_WELDING' },          -- standing under a raised car
    laptop = { scenario = 'WORLD_HUMAN_STAND_MOBILE' },
}

--- hmrp-ui progress bar (blocks this thread). Returns true if it finished.
local function uiProgress(label, time, a)
    local p = promise.new()
    exports['hmrp-ui']:StartProgress({
        label = label, duration = time, canCancel = true, icon = 'fas fa-wrench',
        anim = a.scenario and { scenario = a.scenario } or { dict = a.dict, clip = a.clip, flag = a.flag },
        disable = { move = true, car = true, combat = true },
    }, function(ok) p:resolve(ok) end)
    return Citizen.Await(p)
end

function Progress(label, time, anim, veh)
    local ped = PlayerPedId()
    local a = ANIMS[anim or 'kit'] or ANIMS.kit
    if veh then TaskTurnPedToFaceEntity(ped, veh, 600) Wait(600) end
    if a.door and veh then SetVehicleDoorOpen(veh, a.door, false, false) end
    if GetResourceState('hmrp-ui') == 'started' then
        local done = uiProgress(label, time, a)
        ClearPedTasks(ped)
        if a.door and veh and DoesEntityExist(veh) then SetVehicleDoorShut(veh, a.door, false) end
        if not done then Notify('Cancelled', 'error') end
        return done
    end
    if a.scenario then
        TaskStartScenarioInPlace(ped, a.scenario, 0, true)
    else
        RequestAnimDict(a.dict)
        local t = GetGameTimer() + 2000
        while not HasAnimDictLoaded(a.dict) and GetGameTimer() < t do Wait(10) end
        TaskPlayAnim(ped, a.dict, a.clip, 8.0, -8.0, -1, a.flag, 0, false, false, false)
    end
    SendNUIMessage({ action = 'progress', data = { label = label, time = time } })
    local start, done = GetGameTimer(), true
    local origin = GetEntityCoords(ped)
    while GetGameTimer() - start < time do
        Wait(0)
        DisableControlAction(0, 24, true) DisableControlAction(0, 25, true)
        if IsControlJustPressed(0, 73) or IsControlJustPressed(0, 177)          -- X / Backspace cancels
            or #(GetEntityCoords(ped) - origin) > 2.5 or exports['hmrp-core']:IsDead() then
            done = false
            break
        end
    end
    SendNUIMessage({ action = 'progress', data = false })
    ClearPedTasks(ped)
    if a.door and veh and DoesEntityExist(veh) then SetVehicleDoorShut(veh, a.door, false) end
    if not done then Notify('Cancelled', 'error') end
    return done
end

---------------------------------------------------------------------------
-- Generic list menu (job vehicles, self-service)
---------------------------------------------------------------------------
local menuHandlers = {}

function OpenMenu(title, subtitle, items, onSelect)
    menuHandlers.select = onSelect
    OpenUi('menu', { title = title, subtitle = subtitle, items = items })
end

RegisterNUICallback('menuSelect', function(d, cb)
    cb('ok')
    local fn = menuHandlers.select
    if fn then CreateThread(function() fn(d.value) end) end
end)

---------------------------------------------------------------------------
-- Shop points
---------------------------------------------------------------------------
local function openStash(shopId, personal)
    exports['hmrp-inventory']:OpenInventory('stash', (personal and 'mechanic_locker_' or 'mechanic_') .. shopId)
end

local function openOffice()
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:office')
        if not data then return Notify(err or 'Unavailable', 'error') end
        OpenUi('tablet', { office = data, tab = 'orders' })
    end)
end

local function openJobGarage()
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:jobVehicles')
        if not data then return Notify(err or 'Unavailable', 'error') end
        local items = {}
        for _, v in ipairs(data.vehicles) do
            items[#items + 1] = { label = v.label, value = v.model, disabled = not v.allowed, note = v.allowed and '' or 'Higher grade' }
        end
        if data.out then items[#items + 1] = { label = 'Return my job vehicle', value = '__return', accent = true } end
        OpenMenu('Shop vehicles', 'Take out a work vehicle', items, function(value)
            CloseUi()
            local ok, msg
            if value == '__return' then ok, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:returnVehicle')
            else ok, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:takeVehicle', value) end
            Notify(msg or (ok and 'Done' or 'Failed'), ok and 'success' or 'error')
        end)
    end)
end

local points = {
    { key = 'duty', label = 'Toggle duty', icon = 'fas fa-clipboard-user', action = function() TriggerServerEvent('hmrp-mechanic:server:duty') end },
    { key = 'office', label = 'Shop computer', icon = 'fas fa-laptop', action = openOffice },
    { key = 'stash', label = 'Parts shelf', icon = 'fas fa-boxes-stacked', action = function(id) openStash(id, false) end },
    { key = 'locker', label = 'Personal locker', icon = 'fas fa-lock', action = function(id) openStash(id, true) end },
    { key = 'garage', label = 'Shop vehicles', icon = 'fas fa-truck-pickup', action = openJobGarage },
}

local function pointCoords(shop, key)
    local c = shop[key]
    return c and (c.point or c)
end

CreateThread(function()
    for _, shop in pairs(Config.Shops) do
        local b = shop.blip
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, b.sprite) SetBlipColour(blip, b.colour) SetBlipScale(blip, b.scale) SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING') AddTextComponentString(shop.label) EndTextCommandSetBlipName(blip)
    end
    if Config.SelfService.enabled then
        for _, s in ipairs(Config.SelfService.stations) do
            local blip = AddBlipForCoord(s.coords.x, s.coords.y, s.coords.z)
            SetBlipSprite(blip, 446) SetBlipColour(blip, 47) SetBlipScale(blip, 0.6) SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING') AddTextComponentString(s.label) EndTextCommandSetBlipName(blip)
        end
    end
end)

---------------------------------------------------------------------------
-- Vehicle actions
---------------------------------------------------------------------------
function SelfServiceRepair(veh)
    CreateThread(function()
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:selfQuote', NetworkGetNetworkIdFromEntity(veh))
        if not ok then return Notify(res or 'Unavailable', 'error') end
        if res.price <= 0 then return Notify('Nothing needs fixing', 'info') end
        local money = function(n) return '$' .. HMRP.Shared.CommaValue(n) end
        OpenMenu('Self-service repair', ('Engine, body and worn parts up to %d%%: %s'):format(Config.SelfService.repairTo, money(res.price)), {
            { label = ('Pay cash (%s)'):format(money(res.cash)), value = 'cash', disabled = res.cash < res.price },
            { label = ('Pay by bank (%s)'):format(money(res.bank)), value = 'bank', disabled = res.bank < res.price, accent = true },
        }, function(method)
            CloseUi()
            local ped = PlayerPedId()
            if GetVehiclePedIsIn(ped, false) == veh then TaskLeaveVehicle(ped, veh, 0) Wait(1500) end
            if not Progress('Repairing', 8000, 'hood', veh) then return end
            local done, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:selfRepair', NetworkGetNetworkIdFromEntity(veh), method)
            Notify(msg or (done and 'Repaired' or 'Failed'), done and 'success' or 'error')
        end)
    end)
end

local function jobVehicleNearGarage(entity)
    local job = MyJob()
    if not job or Entity(entity).state.jobVehicle ~= job.name then return false end
    local pos = GetEntityCoords(entity)
    for id, shop in pairs(Config.Shops) do
        if ShopJob(id) == job.name and #(pos - shop.garage.point) < 25.0 then return true end
    end
    return false
end

HMRP.Functions.WhenTargetReady(function(target)
    for id, shop in pairs(Config.Shops) do
        for _, p in ipairs(points) do
            local c = pointCoords(shop, p.key)
            if c then
                target:AddSphereZone({
                    name = ('mechanic_%s_%s'):format(id, p.key), coords = c, radius = 1.2,
                    options = { {
                        name = 'mechanic_' .. p.key, label = p.label, icon = p.icon, distance = 2.5,
                        canInteract = function() return IsStaff(id) end,
                        onSelect = function() p.action(id) end,
                    } },
                })
            end
        end
    end

    target:AddGlobalVehicle({
        {
            name = 'mechanic:diagnose', label = 'Diagnose', icon = 'fas fa-stethoscope', distance = 3.0,
            canInteract = function() return IsMechanic() end,
            onSelect = function(data) OpenDiagnostics(data.entity) end,
        },
        {
            name = 'mechanic:customs', label = 'Customise', icon = 'fas fa-paintbrush', distance = 3.5,
            canInteract = function(entity) return InBay(GetEntityCoords(entity)) ~= nil end,
            onSelect = function(data) OpenCustoms(data.entity) end,
        },
        {
            name = 'mechanic:selfrepair', label = 'Self-service repair', icon = 'fas fa-screwdriver-wrench', distance = 3.5,
            canInteract = function(entity) return Config.SelfService.enabled and not IsMechanic() and AtStation(GetEntityCoords(entity)) end,
            onSelect = function(data) SelfServiceRepair(data.entity) end,
        },
        {
            name = 'mechanic:return', label = 'Return work vehicle', icon = 'fas fa-rotate-left', distance = 4.0,
            canInteract = function(entity) return IsStaff() and jobVehicleNearGarage(entity) end,
            onSelect = function()
                CreateThread(function()
                    local ok, msg = HMRP.Functions.AwaitCallback('hmrp-mechanic:server:returnVehicle')
                    Notify(msg or 'Failed', ok and 'success' or 'error')
                end)
            end,
        },
    })
end)

-- E fallback: shop points without target, and drivers in a bay or station
CreateThread(function()
    while true do
        local sleep = 1000
        if not UiView and exports['hmrp-core']:IsLoggedIn() then
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            local veh = GetVehiclePedIsIn(ped, false)
            local noTarget = GetResourceState('hmrp-target') ~= 'started'

            if noTarget and veh == 0 and IsStaff() then
                for id, shop in pairs(Config.Shops) do
                    for _, p in ipairs(points) do
                        local c = pointCoords(shop, p.key)
                        if c and IsStaff(id) and #(pos - c) < 1.8 then
                            sleep = 0
                            HMRP.Functions.DrawText3D(c, '[E] ' .. p.label)
                            if IsControlJustReleased(0, 38) then p.action(id) end
                        end
                    end
                end
            end

            if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and GetEntitySpeed(veh) < 1.0 then
                local vpos = GetEntityCoords(veh)
                if InBay(vpos) then
                    sleep = 0
                    HMRP.Functions.DrawText3D(vpos + vector3(0, 0, 1.3), '[E] Customise')
                    if IsControlJustReleased(0, 38) then OpenCustoms(veh) end
                elseif Config.SelfService.enabled and AtStation(vpos) and not IsMechanic() then
                    sleep = 0
                    HMRP.Functions.DrawText3D(vpos + vector3(0, 0, 1.3), '[E] Self-service repair')
                    if IsControlJustReleased(0, 38) then SelfServiceRepair(veh) end
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterCommand('diagnose', function()
    if not IsMechanic() then return Notify('You need to be an on-duty mechanic', 'error') end
    local veh = ClosestVehicle(5.0)
    if not veh then return Notify('No vehicle nearby', 'error') end
    OpenDiagnostics(veh)
end, false)

AddEventHandler('hmrp:client:onLogout', CloseUi)
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and UiView then SetNuiFocus(false, false) end
end)
