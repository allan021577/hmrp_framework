-- Dealership client: showrooms, catalog with a live preview, test drives.
-- Every dealership in Config.Dealerships works the same way (cars, boats, aircraft).

local function notify(msg, t) HMRP.Functions.Notify(msg, t or 'info') end

local shopPeds = {}         -- [shop id] = ped
local displays = {}         -- [shop id] = { [i] = vehicle entity }
local catalog = nil         -- open catalog state (catalog.shop = id)
local testDrive = nil       -- { veh, ends }

local function shopOf(id) return Config.Dealerships[id] end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function loadModel(model)
    local hash = HMRP.Functions.LoadModel(model)
    if not hash then return nil end
    return type(model) == 'string' and joaat(model) or model
end

local function spawnLocalVehicle(model, coords)
    local hash = loadModel(model)
    if not hash or not IsModelAVehicle(hash) then return nil end
    local veh = CreateVehicle(hash, coords.x, coords.y, coords.z, coords.w, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityAsMissionEntity(veh, true, true)
    if not IsThisModelABoat(hash) then SetVehicleOnGroundProperly(veh) end
    SetVehicleDoorsLocked(veh, 2)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleNumberPlateText(veh, 'PDM')
    FreezeEntityPosition(veh, true)
    SetEntityInvincible(veh, true)
    return veh
end

local function deleteLocal(veh)
    if veh and DoesEntityExist(veh) then
        SetEntityAsMissionEntity(veh, true, true)
        DeleteEntity(veh)
    end
end

local function round(n, d) local m = 10 ^ (d or 0) return math.floor(n * m + 0.5) / m end

--- Model stats, scaled 0-100 against rough class bests, for the catalog bars
local function modelStats(model)
    local hash = joaat(model)
    local speed = GetVehicleModelEstimatedMaxSpeed(hash) * 3.6          -- km/h
    local accel = GetVehicleModelAcceleration(hash)
    local brake = GetVehicleModelMaxBraking(hash)
    local grip = GetVehicleModelMaxTraction(hash)
    return {
        topSpeed = round(speed * 0.621371),                              -- mph
        speed = math.min(100, round(speed / 2.2)),
        accel = math.min(100, round(accel / 0.5 * 100)),
        brake = math.min(100, round(brake / 1.6 * 100)),
        grip = math.min(100, round(grip / 3.5 * 100)),
        seats = GetVehicleModelNumberOfSeats(hash),
    }
end

local ICON = { car = 'fas fa-car', boat = 'fas fa-ship', air = 'fas fa-plane' }
local function shopIcon(shop)
    if shop.sells.Boats then return ICON.boat end
    if shop.sells.Planes or shop.sells.Helicopters then return ICON.air end
    return ICON.car
end

---------------------------------------------------------------------------
-- Showroom vehicles (local, only while you are nearby)
---------------------------------------------------------------------------
local function clearDisplays(id)
    for i, veh in pairs(displays[id] or {}) do
        if GetResourceState('hmrp-target') == 'started' then
            pcall(function() exports['hmrp-target']:RemoveLocalEntity(veh) end)
        end
        deleteLocal(veh)
        displays[id][i] = nil
    end
end

local function setDisplaysVisible(id, visible)
    for _, veh in pairs(displays[id] or {}) do
        if DoesEntityExist(veh) then SetEntityVisible(veh, visible, false) SetEntityCollision(veh, visible, visible) end
    end
end

local openCatalog -- forward

local function spawnDisplays(id)
    local shop = shopOf(id)
    displays[id] = displays[id] or {}
    for i, d in ipairs(shop.display or {}) do
        local list = displays[id]
        if not list[i] or not DoesEntityExist(list[i]) then
            local veh = spawnLocalVehicle(d.model, d.coords)
            if veh then
                list[i] = veh
                local info = VehiclesByModel[d.model]
                if GetResourceState('hmrp-target') == 'started' then
                    exports['hmrp-target']:AddLocalEntity(veh, {
                        {
                            name = 'dealer:display', icon = shopIcon(shop), distance = 3.0,
                            label = info and ('View %s'):format(info.label) or 'View in catalog',
                            onSelect = function() openCatalog(id, d.model) end,
                        },
                    })
                end
            end
        end
    end
    if catalog and catalog.shop == id then setDisplaysVisible(id, false) end
end

---------------------------------------------------------------------------
-- Salespeople and blips
---------------------------------------------------------------------------
local function spawnPed(id)
    if shopPeds[id] and DoesEntityExist(shopPeds[id]) then return end
    local shop = shopOf(id)
    local hash = loadModel(shop.ped.model)
    if not hash then return end
    local c = shop.ped.coords
    local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(hash)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    shopPeds[id] = ped
    if GetResourceState('hmrp-target') == 'started' then
        exports['hmrp-target']:AddLocalEntity(ped, {
            { name = 'dealer:browse', icon = shopIcon(shop), label = 'Browse ' .. shop.label, distance = 2.5, onSelect = function() openCatalog(id) end },
        })
    end
end

local function removePed(id)
    local ped = shopPeds[id]
    if ped and DoesEntityExist(ped) then
        if GetResourceState('hmrp-target') == 'started' then
            pcall(function() exports['hmrp-target']:RemoveLocalEntity(ped) end)
        end
        DeleteEntity(ped)
    end
    shopPeds[id] = nil
end

CreateThread(function()
    for _, shop in pairs(Config.Dealerships) do
        local b = shop.blip
        local blip = AddBlipForCoord(b.coords.x, b.coords.y, b.coords.z)
        SetBlipSprite(blip, b.sprite)
        SetBlipColour(blip, b.colour)
        SetBlipScale(blip, b.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(shop.label)
        EndTextCommandSetBlipName(blip)
    end
end)

-- Spawn each showroom when nearby, clear it when far away
CreateThread(function()
    local near = {}
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local any = false
        for id, shop in pairs(Config.Dealerships) do
            local dist = #(pos - shop.blip.coords)
            if dist < Config.DisplayDistance and not near[id] then
                near[id] = true
                spawnPed(id)
                spawnDisplays(id)
            elseif dist > Config.DisplayDistance + 10.0 and near[id] and not (catalog and catalog.shop == id) then
                near[id] = nil
                removePed(id)
                clearDisplays(id)
            end
            any = any or near[id] or false
        end
        Wait(any and 1000 or 2500)
    end
end)

-- E fallback when hmrp-target is not running
CreateThread(function()
    while true do
        local sleep = 1000
        if GetResourceState('hmrp-target') ~= 'started' and not catalog and not testDrive then
            local pos = GetEntityCoords(PlayerPedId())
            for id, shop in pairs(Config.Dealerships) do
                local pc = vector3(shop.ped.coords.x, shop.ped.coords.y, shop.ped.coords.z)
                if #(pos - pc) < 2.5 then
                    sleep = 0
                    HMRP.Functions.DrawText3D(pc + vector3(0, 0, 1.0), '[E] Browse ' .. shop.label)
                    if IsControlJustReleased(0, 38) then openCatalog(id) end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- Catalog
---------------------------------------------------------------------------
local function destroyCamera()
    if catalog and catalog.cam then
        RenderScriptCams(false, true, 500, true, true)
        DestroyCam(catalog.cam, false)
        catalog.cam = nil
    end
end

--- Camera distance for a model: the configured one, or further back for big vehicles
local function cameraFor(cam, model)
    local dist, height = cam.distance, cam.height
    if model then
        local mn, mx = GetModelDimensions(joaat(model))
        local size = math.max(mx.x - mn.x, mx.y - mn.y)
        dist = math.max(dist, size * 1.15)
        height = math.max(height, (mx.z - mn.z) * 0.9)
    end
    return dist, height
end

local function pointCamera(model)
    if not catalog then return end
    local shop = shopOf(catalog.shop)
    local p = shop.preview
    local distance, height = cameraFor(shop.camera, model)
    local h = math.rad(p.w + 140.0)
    local pos = vector3(p.x + math.sin(-h) * distance, p.y + math.cos(-h) * distance, p.z + height)
    if not catalog.cam then
        catalog.cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, shop.camera.fov, false, 0)
        SetCamActive(catalog.cam, true)
        RenderScriptCams(true, true, 600, true, true)
    else
        SetCamCoord(catalog.cam, pos.x, pos.y, pos.z)
    end
    PointCamAtCoord(catalog.cam, p.x, p.y, p.z + math.max(0.5, height * 0.3))
end

local function showPreview(model, color)
    if not catalog then return end
    local token = (catalog.token or 0) + 1
    catalog.token = token
    deleteLocal(catalog.preview)
    catalog.preview = nil
    local p = shopOf(catalog.shop).preview
    local veh = spawnLocalVehicle(model, p)
    if not catalog or catalog.token ~= token then deleteLocal(veh) return end
    if veh then
        FreezeEntityPosition(veh, false)
        SetEntityCollision(veh, false, false)
        if IsThisModelABoat(GetEntityModel(veh)) then
            SetEntityCoordsNoOffset(veh, p.x, p.y, p.z, false, false, false)
        else
            SetEntityCoordsNoOffset(veh, p.x, p.y, p.z + 0.5, false, false, false)
            SetVehicleOnGroundProperly(veh)
        end
        FreezeEntityPosition(veh, true)
        if color then SetVehicleColours(veh, color, color) end
        catalog.preview = veh
        catalog.heading = p.w
        pointCamera(model)
    end
end

local function closeCatalog()
    if not catalog then return end
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    deleteLocal(catalog.preview)
    destroyCamera()
    local id = catalog.shop
    catalog = nil
    setDisplaysVisible(id, true)
end

openCatalog = function(id, model)
    if catalog or testDrive or not shopOf(id) then return end
    if exports['hmrp-core']:IsDead() then return end
    catalog = { opening = true, shop = id }
    CreateThread(function()
        local data, err = HMRP.Functions.AwaitCallback('hmrp-dealership:server:open', id)
        if not data then
            catalog = nil
            return notify(err or 'The dealership is closed', 'error')
        end
        catalog.opening = nil
        catalog.data = data
        setDisplaysVisible(id, false)
        pointCamera(model)
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'open', data = data, selected = model })
    end)
end

-- Slowly turn the preview vehicle and keep the player hidden from the camera
CreateThread(function()
    while true do
        if catalog and catalog.preview and DoesEntityExist(catalog.preview) then
            if not catalog.dragging then catalog.heading = (catalog.heading + 0.15) % 360 end
            SetEntityHeading(catalog.preview, catalog.heading)
            Wait(0)
        else
            Wait(250)
        end
    end
end)

RegisterNUICallback('select', function(d, cb)
    local model = tostring(d.model or '')
    local info = VehiclesByModel[model]
    if not catalog or not info or not shopOf(catalog.shop).sells[info.category] then return cb({}) end
    catalog.model = model
    CreateThread(function() showPreview(model, tonumber(d.color)) end)
    cb(modelStats(model))
end)

RegisterNUICallback('color', function(d, cb)
    local id = tonumber(d.id)
    if catalog and catalog.preview and id then SetVehicleColours(catalog.preview, id, id) end
    cb('ok')
end)

RegisterNUICallback('rotate', function(d, cb)
    if catalog then
        catalog.dragging = d.dragging and true or false
        catalog.heading = ((catalog.heading or 0) + (tonumber(d.dx) or 0) * 0.5) % 360
    end
    cb('ok')
end)

RegisterNUICallback('close', function(_, cb) closeCatalog() cb('ok') end)

RegisterNUICallback('buy', function(d, cb)
    CreateThread(function()
        if not catalog then return cb({ ok = false }) end
        local ok, res = HMRP.Functions.AwaitCallback('hmrp-dealership:server:buy', catalog.shop, tostring(d.model or ''), tonumber(d.color), d.method)
        if ok then
            closeCatalog()
            cb({ ok = true, plate = res })
        else
            cb({ ok = false, error = res or 'Purchase failed' })
        end
    end)
end)

---------------------------------------------------------------------------
-- Test drive
---------------------------------------------------------------------------
local function stopTestDrive(silent)
    if not testDrive then return end
    testDrive = nil
    SendNUIMessage({ action = 'timer', data = false })
    if not silent then TriggerServerEvent('hmrp-dealership:server:endTestDrive') end
end

RegisterNUICallback('testDrive', function(d, cb)
    CreateThread(function()
        if not catalog then return cb({ ok = false }) end
        local model, color, id = tostring(d.model or ''), tonumber(d.color), catalog.shop
        closeCatalog()
        local ok, netId, seconds = HMRP.Functions.AwaitCallback('hmrp-dealership:server:testDrive', id, model, color)
        if not ok then
            notify(netId or 'Test drive unavailable', 'error')
            return cb({ ok = false })
        end
        cb({ ok = true })
        local timeout = GetGameTimer() + 5000
        while not NetworkDoesNetworkIdExist(netId) and GetGameTimer() < timeout do Wait(50) end
        local veh = NetworkDoesNetworkIdExist(netId) and NetToVeh(netId) or 0
        testDrive = { veh = veh, ends = GetGameTimer() + seconds * 1000 }
        notify(('Test drive started: %d seconds'):format(seconds), 'success')

        local outSince = nil
        while testDrive do
            local left = math.max(0, math.ceil((testDrive.ends - GetGameTimer()) / 1000))
            local ped = PlayerPedId()
            local inside = testDrive.veh ~= 0 and GetVehiclePedIsIn(ped, false) == testDrive.veh
            if inside then outSince = nil else outSince = outSince or GetGameTimer() end
            local grace = outSince and math.max(0, Config.TestDrive.exitGrace - math.floor((GetGameTimer() - outSince) / 1000)) or nil
            SendNUIMessage({ action = 'timer', data = { left = left, total = seconds, grace = grace } })
            if left <= 0 or (grace and grace <= 0) or exports['hmrp-core']:IsDead() then
                stopTestDrive()
                break
            end
            Wait(250)
        end
    end)
end)

RegisterNetEvent('hmrp-dealership:client:testDriveEnded', function()
    stopTestDrive(true)
    notify('Your test drive has ended', 'info')
end)

RegisterNetEvent('hmrp-dealership:client:delivered', function(netId, plate)
    local timeout = GetGameTimer() + 5000
    while not NetworkDoesNetworkIdExist(netId) and GetGameTimer() < timeout do Wait(50) end
    if not NetworkDoesNetworkIdExist(netId) then return end
    local veh = NetToVeh(netId)
    SetVehRadioStation(veh, 'OFF')
    SetVehicleEngineOn(veh, true, true, false)
end)

---------------------------------------------------------------------------
-- Cleanup
---------------------------------------------------------------------------
AddEventHandler('hmrp:client:onLogout', function() closeCatalog() stopTestDrive() end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if catalog then SetNuiFocus(false, false) deleteLocal(catalog.preview) destroyCamera() end
    for id in pairs(Config.Dealerships) do
        clearDisplays(id)
        removePed(id)
    end
end)
