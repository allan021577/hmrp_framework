-- Skill checks: a needle runs round a ring, press the key while it's in the zone.
-- Played with game controls (no mouse focus), so the player keeps their camera.

local KEYS = {
    e = 38, f = 23, g = 47, h = 74, q = 44, r = 45, x = 73, z = 20,
    w = 32, a = 34, s = 33, d = 35, ['1'] = 157, ['2'] = 158, ['3'] = 160, ['4'] = 164,
    space = 22,
}
local PRESETS = {
    easy = { areaSize = 50, speedMultiplier = 1.0 },
    medium = { areaSize = 40, speedMultiplier = 1.5 },
    hard = { areaSize = 25, speedMultiplier = 1.75 },
}

local active = nil      -- { results, done }

local function SkillCheck(difficulty, keys, cb)
    if active then return SafeCall(cb, false) end
    local rounds = {}
    local list = type(difficulty) == 'table' and (difficulty[1] ~= nil and difficulty or { difficulty }) or { difficulty or 'easy' }
    for i, d in ipairs(list) do
        local r = type(d) == 'table' and d or PRESETS[d] or PRESETS.easy
        rounds[i] = { areaSize = tonumber(r.areaSize) or 50, speedMultiplier = tonumber(r.speedMultiplier) or 1.0 }
    end
    keys = type(keys) == 'table' and keys or { 'e' }
    local valid = {}
    for _, k in ipairs(keys) do k = tostring(k):lower() if KEYS[k] then valid[#valid + 1] = k end end
    if #valid == 0 then valid = { 'e' } end

    active = { round = 1, rounds = rounds, keys = valid, waiting = true }
    CreateThread(function()
        local result = true
        for i, r in ipairs(rounds) do
            local key = valid[math.random(1, #valid)]
            active.round, active.key, active.result = i, key, nil
            Send('skill', { areaSize = r.areaSize, speed = r.speedMultiplier, key = key, round = i, total = #rounds })
            while active.result == nil do
                Wait(0)
                for k, control in pairs(KEYS) do DisableControlAction(0, control, true) end
                DisableControlAction(0, 24, true) DisableControlAction(0, 25, true)
                for k, control in pairs(KEYS) do
                    if IsDisabledControlJustPressed(0, control) then
                        for _, vk in ipairs(valid) do
                            if vk == k then Send('skillPress', { key = k }) end
                        end
                    end
                end
            end
            if not active.result then result = false break end
            Wait(200)
        end
        Send('skillEnd')
        active = nil
        SafeCall(cb, result)
    end)
end

RegisterNUICallback('skillResult', function(d, cb)
    cb('ok')
    if active and active.result == nil then active.result = d.success == true end
end)

exports('SkillCheck', SkillCheck)
exports('SkillCheckActive', function() return active ~= nil end)
exports('CancelSkillCheck', function() if active then active.result = false end end)
