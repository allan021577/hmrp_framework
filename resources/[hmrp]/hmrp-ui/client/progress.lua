-- Progress bars and circles, with animations, props and control locks.

local active = nil      -- { cancelled = bool }

local function loadDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local t = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < t do Wait(10) end
    return HasAnimDictLoaded(dict)
end

local function loadModel(model)
    model = type(model) == 'string' and joaat(model) or model
    if not IsModelInCdimage(model) then return nil end
    RequestModel(model)
    local t = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < t do Wait(10) end
    return HasModelLoaded(model) and model or nil
end

local function vec(v, d)
    if type(v) == 'vector3' then return v end
    if type(v) == 'table' then return vector3(v.x or v[1] or 0.0, v.y or v[2] or 0.0, v.z or v[3] or 0.0) end
    return d or vector3(0.0, 0.0, 0.0)
end

local function attachProps(ped, props)
    if not props then return {} end
    if props.model then props = { props } end
    local out = {}
    for _, p in ipairs(props) do
        local model = loadModel(p.model)
        if model then
            local pos = GetEntityCoords(ped)
            local obj = CreateObject(model, pos.x, pos.y, pos.z + 0.2, true, true, false)
            local off, rot = vec(p.pos), vec(p.rot)
            AttachEntityToEntity(obj, ped, GetPedBoneIndex(ped, p.bone or 60309), off.x, off.y, off.z, rot.x, rot.y, rot.z,
                true, true, false, true, p.rotOrder or 0, true)
            SetModelAsNoLongerNeeded(model)
            out[#out + 1] = obj
        end
    end
    return out
end

local function disableControls(d)
    if not d then return end
    if d.mouse then DisableControlAction(0, 1, true) DisableControlAction(0, 2, true) DisableControlAction(0, 106, true) end
    if d.move then
        for _, c in ipairs({ 30, 31, 32, 33, 34, 35, 36, 21, 22, 44 }) do DisableControlAction(0, c, true) end
    end
    if d.sprint and not d.move then DisableControlAction(0, 21, true) end
    if d.car then
        for _, c in ipairs({ 63, 64, 71, 72, 75 }) do DisableControlAction(0, c, true) end
    end
    if d.combat then
        DisablePlayerFiring(PlayerId(), true)
        for _, c in ipairs({ 24, 25, 37, 47, 58, 140, 141, 142, 143, 257, 263, 264 }) do DisableControlAction(0, c, true) end
    end
end

local function blocked(data, ped)
    if not data.useWhileDead and IsEntityDead(ped) then return 'dead' end
    if not data.allowRagdoll and IsPedRagdoll(ped) then return 'ragdoll' end
    if not data.allowCuffed and IsPedCuffed(ped) then return 'cuffed' end
    if not data.allowFalling and IsPedFalling(ped) then return 'falling' end
    if not data.allowSwimming and IsPedSwimming(ped) then return 'swimming' end
    if GetResourceState('hmrp-core') == 'started' and not data.useWhileDead and exports['hmrp-core']:IsDead() then return 'dead' end
    return nil
end

local function run(data)
    local ped = PlayerPedId()
    local duration = math.max(100, math.floor(tonumber(data.duration) or 3000))
    if blocked(data, ped) then return false end

    local anim = data.anim
    if anim then
        if anim.scenario then
            TaskStartScenarioInPlace(ped, anim.scenario, 0, anim.playEnter ~= false)
        elseif anim.dict and loadDict(anim.dict) then
            TaskPlayAnim(ped, anim.dict, anim.clip, anim.blendIn or 3.0, anim.blendOut or 1.0, anim.duration or -1,
                anim.flag or 49, anim.playbackRate or 0, anim.lockX or false, anim.lockY or false, anim.lockZ or false)
        end
    end
    local props = attachProps(ped, data.prop)

    Send('progress', {
        label = data.label or '', duration = duration, type = data.type == 'circle' and 'circle' or 'bar',
        position = data.position or Config.Progress.position, canCancel = data.canCancel == true, icon = data.icon,
    })

    local start = GetGameTimer()
    local ok = true
    while GetGameTimer() - start < duration do
        Wait(0)
        disableControls(data.disable)
        if active.cancelled then ok = false break end
        if data.canCancel and (IsControlJustPressed(0, Config.Progress.cancelKey) or IsDisabledControlJustPressed(0, Config.Progress.cancelKey)) then
            ok = false break
        end
        if blocked(data, ped) then ok = false break end
        -- keep the animation going if something interrupted it
        if anim and anim.dict and not anim.scenario and not IsEntityPlayingAnim(ped, anim.dict, anim.clip, 3) and (anim.flag or 49) & 1 == 1 then
            TaskPlayAnim(ped, anim.dict, anim.clip, 3.0, 1.0, -1, anim.flag or 49, 0, false, false, false)
        end
    end

    Send('progressEnd', { cancelled = not ok })
    for _, obj in ipairs(props) do
        if DoesEntityExist(obj) then DetachEntity(obj, true, true) DeleteEntity(obj) end
    end
    if anim then
        if anim.scenario then ClearPedTasks(ped)
        elseif anim.dict then StopAnimTask(ped, anim.dict, anim.clip, 1.0) end
        if anim.dict then RemoveAnimDict(anim.dict) end
    end
    return ok
end

local function StartProgress(data, cb)
    data = type(data) == 'table' and data or {}
    if active then
        SafeCall(cb, false)
        return false
    end
    active = { cancelled = false }
    CreateThread(function()
        local ok, res = pcall(run, data)
        if not ok then print('^1[hmrp-ui] progress: ' .. tostring(res) .. '^7') res = false end
        active = nil
        SafeCall(cb, res)
    end)
    return true
end

exports('StartProgress', StartProgress)
exports('ProgressActive', function() return active ~= nil end)
exports('CancelProgress', function() if active then active.cancelled = true end end)

-- Commands to cancel from other scripts or a key
RegisterCommand('cancelprogress', function() if active then active.cancelled = true end end, false)
