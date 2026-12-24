-- Garages: attendants, storing, the garage menu, impound.

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

local peds = {}         -- [id] = ped
local menuOpen = false

local function loadModel(model)
    local hash = HMRP.Functions.LoadModel(model)
    return hash and (type(model) == 'string' and joaat(model) or model) or nil
end

local function makeBlip(coords, b, label)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, b.sprite)
    SetBlipColour(blip, b.colour)
    SetBlipScale(blip, b.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label)
    EndTextCommandSetBlipName(blip)
end

--- Every garage, plus the impound, as { id, label, ped }
local function places()
    local list = {}
    for id, g in pairs(Config.Garages) do list[#list + 1] = { id = id, label = g.label, ped = g.ped, garage = g } end
    list[#list + 1] = { id = 'impound', label = Config.Impound.label, ped = Config.Impound.ped }
    return list
end

---------------------------------------------------------------------------
-- Menu
---------------------------------------------------------------------------
local function openMenu(id)
    if menuOpen then return end
    menuOpen = true
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-garage:server:open', id)
        if not data then
            menuOpen = false
            return notify(err or 'Garage unavailable', 'error')
        end
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'open', data = data })
    end)
end

local function closeMenu()
    if not menuOpen then return end
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNUICallback('close', function(_, cb) closeMenu() cb('ok') end)

RegisterNUICallback('takeOut', function(d, cb)
    CreateThread(function()
        local ok, msg = HMRP.Functions.AwaitCallback('hmrp-garage:server:takeOut', d.garage, d.plate, d.method)
        if ok then closeMenu() notify(msg, 'success') end
        cb({ ok = ok, error = not ok and (msg or 'Failed') or nil })
    end)
end)

---------------------------------------------------------------------------
-- Storing
---------------------------------------------------------------------------
--- 'car', 'boat' or 'air' for a vehicle in the world
local CLASS_KIND = { [14] = 'boat', [15] = 'air', [16] = 'air' }
local function kindOf(veh) return CLASS_KIND[GetVehicleClass(veh)] or 'car' end

--- The garage for this kind of vehicle whose parking area holds these coords
local function garageAt(pos, kind)
    for id, g in pairs(Config.Garages) do
        if (g.kind or 'car') == (kind or 'car') and #(pos - g.coords) <= g.radius then return id, g end
    end
    return nil
end

local function storeVehicle(veh)
    local id = garageAt(GetEntityCoords(veh), kindOf(veh))
    if not id then return notify('Park inside a garage area first', 'error') end
    if not NetworkGetEntityIsNetworked(veh) then return notify('This vehicle cannot be stored', 'error') end
    local ped = PlayerPedId()
    if GetVehiclePedIsIn(ped, false) == veh then
        TaskLeaveVehicle(ped, veh, 0)
        local t = GetGameTimer() + 3000
        while IsPedInAnyVehicle(ped, false) and GetGameTimer() < t do Wait(100) end
    end
    local props = GetVehicleProperties(veh)
    local ok, msg = HMRP.Functions.AwaitCallback('hmrp-garage:server:store', id, NetworkGetNetworkIdFromEntity(veh), props)
    notify(msg or (ok and 'Stored' or 'Could not store'), ok and 'success' or 'error')
end

-- In a vehicle inside a garage area: press E to park it
CreateThread(function()
    while true do
        local sleep = 750
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local pos = GetEntityCoords(veh)
            if garageAt(pos, kindOf(veh)) then
                sleep = 0
                HMRP.Functions.DrawText3D(pos + vector3(0, 0, 1.2), '[E] Store vehicle')
                if IsControlJustReleased(0, 38) and GetEntitySpeed(veh) < 2.0 then
                    storeVehicle(veh)
                    Wait(1000)
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Attendants, blips, target
---------------------------------------------------------------------------
local function spawnPed(place)
    if peds[place.id] and DoesEntityExist(peds[place.id]) then return end
    local hash = loadModel(Config.AttendantModel)
    if not hash then return end
    local c = place.ped
    local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(hash)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    peds[place.id] = ped
    if GetResourceState('hmrp-target') == 'started' then
        exports['hmrp-target']:AddLocalEntity(ped, {
            {
                name = 'garage:open', icon = place.id == 'impound' and 'fas fa-warehouse' or 'fas fa-square-parking',
                label = place.id == 'impound' and 'Impound lot' or 'Open garage', distance = 2.5,
                onSelect = function() openMenu(place.id) end,
            },
        })
    end
end

local function removePed(id)
    local ped = peds[id]
    if ped and DoesEntityExist(ped) then
        if GetResourceState('hmrp-target') == 'started' then pcall(function() exports['hmrp-target']:RemoveLocalEntity(ped) end) end
        DeleteEntity(ped)
    end
    peds[id] = nil
end

CreateThread(function()
    for _, g in pairs(Config.Garages) do
        makeBlip(g.coords, Config.Blips[g.kind or 'garage'] or Config.Blips.garage, g.label)
    end
    makeBlip(Config.Impound.ped, Config.Blips.impound, Config.Impound.label)
end)

-- Spawn attendants nearby; E fallback without hmrp-target
CreateThread(function()
    local list = places()
    while true do
        local sleep = 1000
        local pos = GetEntityCoords(PlayerPedId())
        local noTarget = GetResourceState('hmrp-target') ~= 'started'
        for _, p in ipairs(list) do
            local pc = vector3(p.ped.x, p.ped.y, p.ped.z)
            local d = #(pos - pc)
            if d < 60.0 then spawnPed(p) elseif d > 70.0 and peds[p.id] then removePed(p.id) end
            if noTarget and d < 2.5 and not menuOpen and not IsPedInAnyVehicle(PlayerPedId(), false) then
                sleep = 0
                HMRP.Functions.DrawText3D(pc + vector3(0, 0, 1.0), p.id == 'impound' and '[E] Impound lot' or '[E] Open garage')
                if IsControlJustReleased(0, 38) then openMenu(p.id) end
            end
        end
        Wait(sleep)
    end
end)

-- Target option on vehicles: park it from outside
HMRP.Functions.WhenTargetReady(function(target)
    target:AddGlobalVehicle({
        {
            name = 'garage:store', icon = 'fas fa-square-parking', label = 'Store in garage', distance = 3.0,
            canInteract = function(entity) return garageAt(GetEntityCoords(entity), kindOf(entity)) ~= nil end,
            onSelect = function(data) CreateThread(function() storeVehicle(data.entity) end) end,
        },
    })
end)

AddEventHandler('hmrp:client:onLogout', closeMenu)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if menuOpen then SetNuiFocus(false, false) end
    for id in pairs(peds) do removePed(id) end
    if GetResourceState('hmrp-target') == 'started' then
        pcall(function() exports['hmrp-target']:RemoveGlobalVehicle('garage:store') end)
    end
end)
