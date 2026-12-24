-- Placing a portable bench: a see-through preview follows where you look.

local placing = false

local function rotationToDirection(rot)
    local z, x = math.rad(rot.z), math.rad(rot.x)
    local n = math.abs(math.cos(x))
    return vector3(-math.sin(z) * n, math.cos(z) * n, math.sin(x))
end

local function aimPoint(ped, ghost)
    local cam = GetGameplayCamCoord()
    local dest = cam + rotationToDirection(GetGameplayCamRot(2)) * 10.0
    local h = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, dest.x, dest.y, dest.z, 1 + 16, ghost, 4)
    local _, hit, coords = GetShapeTestResult(h)
    if hit == 1 or hit == true then return coords end
    return GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.5, 0.0)
end

RegisterNetEvent('hmrp-crafting:client:place', function(benchType)
    if placing then return end
    local def = Config.Benches[benchType]
    if not def or not def.prop then return end
    local model = GetHashKey(def.prop)
    RequestModel(model)
    local t = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    if not HasModelLoaded(model) then return end
    if exports['hmrp-inventory']:IsOpen() then exports['hmrp-inventory']:CloseInventory() end

    placing = true
    local ped = PlayerPedId()
    local ghost = CreateObject(model, 0.0, 0.0, 0.0, false, false, false)
    SetEntityAlpha(ghost, 170, false)
    SetEntityCollision(ghost, false, false)
    FreezeEntityPosition(ghost, true)
    SetModelAsNoLongerNeeded(model)
    local heading = GetEntityHeading(ped) + 180.0
    local valid = false

    UI.ShowTextUI(('Place the %s · scroll or arrows to turn · E place · BACKSPACE cancel'):format(def.label:lower()),
        { key = 'E', icon = 'fas fa-up-down-left-right', iconColor = '#7c5cff' })

    local result
    while true do
        for _, c in ipairs({ 24, 25, 38, 44, 140, 141, 142, 174, 175, 177, 199, 200, 241, 242, 257, 263, 264 }) do DisableControlAction(0, c, true) end
        DisablePlayerFiring(PlayerId(), true)
        local point = aimPoint(ped, ghost)
        SetEntityCoords(ghost, point.x, point.y, point.z, false, false, false, false)
        SetEntityHeading(ghost, heading)
        PlaceObjectOnGroundProperly(ghost)

        local dist = #(GetEntityCoords(ped) - GetEntityCoords(ghost))
        local ok = dist <= Config.Portable.placeDistance and not IsPedInAnyVehicle(ped, false)
        if ok ~= valid then
            valid = ok
            SetEntityDrawOutline(ghost, true)
            if ok then SetEntityDrawOutlineColor(34, 197, 94, 255) else SetEntityDrawOutlineColor(239, 68, 68, 255) end
        end

        if IsDisabledControlPressed(0, 174) or IsDisabledControlJustPressed(0, 241) then heading = heading + (IsDisabledControlJustPressed(0, 241) and 10.0 or 2.0) end
        if IsDisabledControlPressed(0, 175) or IsDisabledControlJustPressed(0, 242) then heading = heading - (IsDisabledControlJustPressed(0, 242) and 10.0 or 2.0) end

        if IsDisabledControlJustPressed(0, 38) then
            if valid then result = { coords = GetEntityCoords(ghost), heading = heading % 360.0 } break end
            UI.Notify('Too far away', 'error')
        elseif IsDisabledControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200) or IsDisabledControlJustPressed(0, 199) then
            break
        end
        Wait(0)
    end

    UI.HideTextUI()
    DeleteEntity(ghost)
    placing = false
    if not result then return UI.Notify('Cancelled') end

    local dict = 'amb@medic@standing@kneel@base'
    RequestAnimDict(dict)
    TaskTurnPedToFaceCoord(ped, result.coords.x, result.coords.y, result.coords.z, 500)
    local done = UI.Progress({ label = 'Setting up the ' .. def.label:lower(), duration = 4000, canCancel = true, icon = def.icon,
        anim = { dict = dict, clip = 'base', flag = 1 }, disable = { move = true, car = true, combat = true } })
    if not done then return end
    local ok, err = HMRP.Functions.AwaitCallback('hmrp-crafting:server:place', benchType,
        { x = result.coords.x, y = result.coords.y, z = result.coords.z }, result.heading)
    if ok then UI.Notify({ description = def.label .. ' set up', type = 'success', icon = def.icon })
    else UI.Notify(err or 'You can\'t place that here', 'error') end
end)
