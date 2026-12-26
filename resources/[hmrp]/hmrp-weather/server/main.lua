-- HMRP weather (server): the server owns weather and time; every client follows GlobalState.

local valid = {}
for _, w in ipairs(Config.WeatherTypes) do valid[w] = true end

local state = {
    weather = Config.StartWeather,
    frozenWeather = not Config.DynamicWeather,
    blackout = false,
    snow = Config.Snow,
}
local minutes = Config.StartTime[1] * 60 + Config.StartTime[2]   -- game minutes since midnight (float)
local frozenTime = false
local nextChange = 0

---------------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------------
local function save()
    if not Config.SaveState then return end
    SetResourceKvp('state', json.encode({ weather = state.weather, frozenWeather = state.frozenWeather, blackout = state.blackout,
        snow = state.snow, minutes = minutes, frozenTime = frozenTime }))
end

if Config.SaveState then
    local raw = GetResourceKvpString('state')
    local s = raw and json.decode(raw)
    if type(s) == 'table' then
        if valid[s.weather] then state.weather = s.weather end
        state.frozenWeather = s.frozenWeather == true
        state.blackout = s.blackout == true
        if s.snow ~= nil then state.snow = s.snow == true end
        if tonumber(s.minutes) then minutes = tonumber(s.minutes) % 1440 end
        frozenTime = s.frozenTime == true
    end
end

---------------------------------------------------------------------------
-- Publishing
---------------------------------------------------------------------------
local function publishWeather()
    GlobalState.hmrpWeather = { weather = state.weather, blackout = state.blackout, snow = state.snow,
        frozen = state.frozenWeather, transition = Config.TransitionTime }
end

local function realMinutes()
    local t = os.date('*t')
    return t.hour * 60 + t.min + t.sec / 60
end

local function publishTime()
    if Config.RealTime then minutes = realMinutes() end
    GlobalState.hmrpTime = { minutes = minutes, frozen = frozenTime, rate = Config.RealTime and 60000 or Config.MsPerGameMinute }
end

---------------------------------------------------------------------------
-- Weather cycle
---------------------------------------------------------------------------
local function scheduleNext()
    local a, b = Config.ChangeEvery[1], Config.ChangeEvery[2]
    nextChange = os.time() + math.random(a * 60, math.max(a, b) * 60)
end

local function pickNext(current)
    local table_ = state.snow and Config.SnowTransitions or Config.Transitions
    local options = table_[current]
    if not options then
        -- current weather isn't part of this cycle (set by an admin, or the season changed)
        return state.snow and 'XMAS' or 'CLEAR'
    end
    local total = 0
    for _, w in pairs(options) do total = total + w end
    local r = math.random() * total
    for name, w in pairs(options) do
        r = r - w
        if r <= 0 then return name end
    end
    return current
end

local function setWeather(w)
    state.weather = w
    publishWeather()
    save()
end

CreateThread(function()
    math.randomseed(os.time())
    publishWeather()
    publishTime()
    scheduleNext()
    while true do
        Wait(10000)
        if not state.frozenWeather and os.time() >= nextChange then
            local w = pickNext(state.weather)
            if w ~= state.weather then
                print(('[hmrp-weather] %s -> %s'):format(state.weather, w))
                setWeather(w)
            end
            scheduleNext()
        end
    end
end)

---------------------------------------------------------------------------
-- Clock
---------------------------------------------------------------------------
CreateThread(function()
    local last, lastSave, lastPublish = GetGameTimer(), GetGameTimer(), 0
    while true do
        Wait(1000)
        local now = GetGameTimer()
        if not frozenTime and not Config.RealTime then
            minutes = (minutes + (now - last) / Config.MsPerGameMinute) % 1440
        end
        last = now
        -- clients run the clock themselves between updates; this keeps them from drifting
        if now - lastPublish >= 10000 then publishTime(); lastPublish = now end
        if now - lastSave >= 60000 then save(); lastSave = now end
    end
end)

AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then save() end end)

---------------------------------------------------------------------------
-- Admin commands (restricted: need the command ACE, which group.admin has)
---------------------------------------------------------------------------
local function reply(src, msg, kind)
    if src == 0 then return print('[hmrp-weather] ' .. msg) end
    if GetResourceState('hmrp-core') == 'started' then
        exports['hmrp-core']:Notify(src, msg, kind or 'success')
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'Weather', msg } })
    end
end

local function clock()
    local m = math.floor(minutes)
    return ('%02d:%02d'):format(m // 60, m % 60)
end

local function command(name, fn)
    RegisterCommand(name, function(src, args)
        if src ~= 0 and not IsPlayerAceAllowed(src, Config.Ace) then return reply(src, 'You do not have permission to use this command.', 'error') end
        fn(src, args)
    end, true) -- restricted: only players with the command ACE see or run it (group.admin has 'command')
end

-- Command help in chat, for admins only
local suggestions = {
    { name = '/weather', help = 'Set the weather (no type: show the current weather)', params = { { name = 'type', help = 'CLEAR, EXTRASUNNY, CLOUDS, OVERCAST, RAIN, THUNDER, FOGGY, SMOG, CLEARING, XMAS ...' } } },
    { name = '/freezeweather', help = 'Keep the current weather, or let it change on its own again' },
    { name = '/time', help = 'Set the time (no hour: show the current time)', params = { { name = 'hour', help = '0-23' }, { name = 'minute', help = '0-59' } } },
    { name = '/freezetime', help = 'Stop or restart the clock' },
    { name = '/blackout', help = 'Turn the city lights off or on' },
    { name = '/snow', help = 'Snow season on or off' },
}
for name in pairs(Config.TimePresets) do
    local t = Config.TimePresets[name]
    suggestions[#suggestions + 1] = { name = '/' .. name, help = ('Set the time to %02d:%02d'):format(t[1], t[2]) }
end
local function sendSuggestions(src)
    if IsPlayerAceAllowed(src, Config.Ace) then TriggerClientEvent('chat:addSuggestions', src, suggestions) end
end
AddEventHandler('hmrp:server:playerLoaded', function(player) sendSuggestions(player.PlayerData.source) end)
CreateThread(function() for _, id in ipairs(GetPlayers()) do sendSuggestions(tonumber(id)) end end)

command('weather', function(src, args)
    local w = args[1] and args[1]:upper()
    if not w then
        return reply(src, ('Weather: %s%s. Types: %s'):format(state.weather, state.frozenWeather and ' (frozen)' or '', table.concat(Config.WeatherTypes, ', ')), 'info')
    end
    if not valid[w] then return reply(src, 'Unknown weather. Types: ' .. table.concat(Config.WeatherTypes, ', '), 'error') end
    setWeather(w)
    scheduleNext()
    reply(src, ('Weather set to %s%s.'):format(w, state.frozenWeather and '' or ' (it will keep changing; /freezeweather to keep it)'))
end)

command('freezeweather', function(src)
    state.frozenWeather = not state.frozenWeather
    publishWeather(); save(); scheduleNext()
    reply(src, state.frozenWeather and ('Weather frozen on %s.'):format(state.weather) or 'Weather changes on its own again.')
end)

command('snow', function(src)
    state.snow = not state.snow
    state.weather = state.snow and 'XMAS' or 'CLEAR'
    publishWeather(); save(); scheduleNext()
    reply(src, state.snow and 'Snow season on (snow on the ground, tyre and footprint tracks).' or 'Snow season off.')
end)

command('blackout', function(src)
    state.blackout = not state.blackout
    publishWeather(); save()
    reply(src, state.blackout and 'Blackout: city lights are off.' or 'Blackout over: city lights are back on.')
end)

local function setTime(src, h, m)
    if Config.RealTime then return reply(src, 'Time follows the real clock (Config.RealTime).', 'error') end
    minutes = (h * 60 + m) % 1440
    publishTime(); save()
    reply(src, ('Time set to %s%s.'):format(clock(), frozenTime and ' (frozen)' or ''))
end

command('time', function(src, args)
    local h, m = tonumber(args[1]), tonumber(args[2]) or 0
    if not h then return reply(src, ('Time: %s%s. Usage: /time [hour] [minute]'):format(clock(), frozenTime and ' (frozen)' or ''), 'info') end
    if h < 0 or h > 23 or m < 0 or m > 59 then return reply(src, 'Hour 0-23, minute 0-59.', 'error') end
    setTime(src, math.floor(h), math.floor(m))
end)

command('freezetime', function(src)
    frozenTime = not frozenTime
    publishTime(); save()
    reply(src, frozenTime and ('Time frozen at %s.'):format(clock()) or 'Time runs again.')
end)

for name, t in pairs(Config.TimePresets) do
    command(name, function(src) setTime(src, t[1], t[2]) end)
end

---------------------------------------------------------------------------
-- Exports
---------------------------------------------------------------------------
exports('GetWeather', function() return state.weather end)
exports('SetWeather', function(w) w = tostring(w):upper(); if not valid[w] then return false end; setWeather(w); scheduleNext(); return true end)
exports('GetTime', function() local m = math.floor(minutes); return m // 60, m % 60 end)
exports('SetTime', function(h, m) minutes = ((tonumber(h) or 0) * 60 + (tonumber(m) or 0)) % 1440; publishTime(); save() end)
exports('SetBlackout', function(on) state.blackout = on and true or false; publishWeather(); save() end)
exports('FreezeWeather', function(on) state.frozenWeather = on and true or false; publishWeather(); save() end)
exports('FreezeTime', function(on) frozenTime = on and true or false; publishTime(); save() end)
