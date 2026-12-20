local active, focused, disabled = false, false, false
local current = {}        -- currently valid options: { opt = option, data = selectData }
local currentKey = ''

local function rotationToDirection(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local num = math.abs(math.cos(x))
    return vector3(-math.sin(z) * num, math.cos(z) * num, math.sin(x))
end

local function raycast()
    local ped = PlayerPedId()
    local camCoords = GetGameplayCamCoord()
    local dir = rotationToDirection(GetGameplayCamRot(2))
    local length = Config.MaxDistance + #(camCoords - GetEntityCoords(ped))
    local dest = camCoords + dir * length
    local handle = StartExpensiveSynchronousShapeTestLosProbe(camCoords.x, camCoords.y, camCoords.z, dest.x, dest.y, dest.z, 511, ped, 4)
    local _, hit, endCoords, _, entity = GetShapeTestResult(handle)
    return hit == 1 or hit == true, endCoords, entity
end

---------------------------------------------------------------------------
-- Option filtering
---------------------------------------------------------------------------
local function jobAllowed(job)
    if not job then return true end
    if GetResourceState('hmrp-core') ~= 'started' then return false end
    if type(job) == 'string' then return exports['hmrp-core']:HasJob(job, 0) end
    return exports['hmrp-core']:HasJob(job)
end

local function itemsAllowed(items)
    if not items then return true end
    if GetResourceState('hmrp-inventory') ~= 'started' then return false end
    return exports['hmrp-inventory']:HasItem(items)
end

local function addValid(out, list, entity, coords, dist, zone)
    if not list then return end
    for _, opt in ipairs(list) do
        if dist <= opt.distance and jobAllowed(opt.job) and itemsAllowed(opt.items) then
            local ok, allowed = true, true
            if opt.canInteract then
                ok, allowed = pcall(opt.canInteract, entity, dist, coords, opt.name)
            end
            if ok and allowed then
                out[#out + 1] = { opt = opt, data = { entity = entity, coords = coords, distance = dist, zone = zone and zone.name, name = opt.name } }
            end
        end
    end
end

local function collect(hitCoords, entity)
    local out = {}
    local ped = PlayerPedId()
    local dist = #(GetEntityCoords(ped) - hitCoords)

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        local etype = GetEntityType(entity)
        if etype == 1 then
            if IsPedAPlayer(entity) then
                addValid(out, Targets.globals.player, entity, hitCoords, dist)
            else
                addValid(out, Targets.globals.ped, entity, hitCoords, dist)
            end
        elseif etype == 2 then
            addValid(out, Targets.globals.vehicle, entity, hitCoords, dist)
        elseif etype == 3 then
            addValid(out, Targets.globals.object, entity, hitCoords, dist)
        end
        if etype ~= 0 then
            addValid(out, Targets.models[GetEntityModel(entity)], entity, hitCoords, dist)
            addValid(out, Targets.localEntities[entity], entity, hitCoords, dist)
            if NetworkGetEntityIsNetworked(entity) then
                addValid(out, Targets.netEntities[NetworkGetNetworkIdFromEntity(entity)], entity, hitCoords, dist)
            end
        end
    end

    for _, z in pairs(Targets.zones) do
        if PointInZone(z, hitCoords) then
            addValid(out, z.options, entity, hitCoords, dist, z)
        end
    end
    return out
end

---------------------------------------------------------------------------
-- UI state
---------------------------------------------------------------------------
local function sendOptions()
    local key, list = {}, {}
    for i, o in ipairs(current) do
        key[#key + 1] = o.opt.name
        list[#list + 1] = { id = i, label = o.opt.label, icon = o.opt.icon }
    end
    local k = table.concat(key, '|')
    if k ~= currentKey then
        currentKey = k
        SendNUIMessage({ action = 'options', options = list })
    end
end

local function disable()
    active, focused = false, false
    current, currentKey = {}, ''
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'hide' })
end

local function run(entry)
    local opt, data = entry.opt, entry.data
    if data.entity and data.entity ~= 0 and DoesEntityExist(data.entity) and NetworkGetEntityIsNetworked(data.entity) then
        data.netId = NetworkGetNetworkIdFromEntity(data.entity)
    end
    if opt.onSelect then
        opt.onSelect(data)
    elseif opt.event then
        TriggerEvent(opt.event, data)
    elseif opt.serverEvent then
        TriggerServerEvent(opt.serverEvent, { netId = data.netId, coords = data.coords, name = data.name, zone = data.zone })
    elseif opt.command then
        ExecuteCommand(opt.command)
    end
end

local function canTarget()
    if disabled or IsPauseMenuActive() or IsNuiFocused() then return false end
    if GetResourceState('hmrp-core') == 'started' then
        if not exports['hmrp-core']:IsLoggedIn() or exports['hmrp-core']:IsDead() then return false end
    end
    if Config.DisableInVehicle and IsPedInAnyVehicle(PlayerPedId(), false) then return false end
    return true
end

local function enable()
    if active or not canTarget() then return end
    active = true
    SendNUIMessage({ action = 'show' })

    CreateThread(function()
        local nextScan = 0
        while active do
            -- block attacking/aiming while the eye is open
            DisablePlayerFiring(PlayerId(), true)
            for _, c in ipairs({ 24, 25, 47, 58, 140, 141, 142, 143, 257, 263, 264, 68, 69, 70, 91, 92 }) do
                DisableControlAction(0, c, true)
            end

            if not focused then
                if GetGameTimer() >= nextScan then
                    nextScan = GetGameTimer() + 100
                    local hit, coords, entity = raycast()
                    current = hit and collect(coords, entity) or {}
                    sendOptions()
                end
                if #current > 0 and (IsDisabledControlJustPressed(0, 24) or IsDisabledControlJustPressed(0, 25)) then
                    focused = true
                    SetNuiFocus(true, true)
                    SetCursorLocation(0.5, 0.5)
                    SendNUIMessage({ action = 'focus' })
                end
            end
            Wait(0)
        end
    end)
end

RegisterCommand('+hmrp_target', enable, false)
RegisterCommand('-hmrp_target', function()
    if active and not focused then disable() end
end, false)
RegisterKeyMapping('+hmrp_target', 'Target (third eye)', 'keyboard', Config.Key)

RegisterNUICallback('select', function(data, cb)
    cb('ok')
    local entry = current[tonumber(data.id)]
    disable()
    if entry then
        local ok, err = pcall(run, entry)
        if not ok then print('^1[hmrp-target] option errored: ' .. tostring(err) .. '^7') end
    end
end)

RegisterNUICallback('close', function(_, cb)
    cb('ok')
    disable()
end)

exports('DisableTargeting', function(state)
    disabled = state == true
    if disabled and active then disable() end
end)
exports('IsActive', function() return active end)

---------------------------------------------------------------------------
-- Zone debug drawing
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local drew = false
        local pc = GetEntityCoords(PlayerPedId())
        for _, z in pairs(Targets.zones) do
            if (Config.Debug or z.debug) and #(pc - z.coords) < 50.0 then
                drew = true
                if z.type == 'sphere' then
                    DrawMarker(28, z.coords.x, z.coords.y, z.coords.z, 0, 0, 0, 0, 0, 0, z.radius, z.radius, z.radius, 61, 220, 151, 60, false, false, 2, false, nil, nil, false)
                else
                    DrawMarker(43, z.coords.x, z.coords.y, z.coords.z - z.size.z / 2, 0, 0, 0, 0, 0, z.rotation, z.size.x, z.size.y, z.size.z, 61, 220, 151, 60, false, false, 2, false, nil, nil, false)
                end
            end
        end
        Wait(drew and 0 or 1000)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and focused then SetNuiFocus(false, false) end
end)
