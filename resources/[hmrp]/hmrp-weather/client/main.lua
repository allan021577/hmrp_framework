-- HMRP weather (client): follows the server's weather and clock and keeps GTA's own weather system
-- from changing anything (it is overridden and re-applied all the time).

local weather = (GlobalState.hmrpWeather or {}).weather or Config.StartWeather
local wstate = GlobalState.hmrpWeather or {}
local applied = nil                 -- weather currently on screen
local timeBase, timeAt, timeRate, timeFrozen = 480.0, GetGameTimer(), Config.MsPerGameMinute, false
local override = nil                -- { weather = ..., hour = ..., minute = ... } set by other scripts

local function readTime(t)
    if type(t) ~= 'table' then return end
    timeBase, timeAt = tonumber(t.minutes) or timeBase, GetGameTimer()
    timeRate, timeFrozen = tonumber(t.rate) or timeRate, t.frozen == true
end
readTime(GlobalState.hmrpTime)

AddStateBagChangeHandler('hmrpWeather', 'global', function(_, _, value)
    if type(value) ~= 'table' then return end
    wstate, weather = value, value.weather or weather
end)
AddStateBagChangeHandler('hmrpTime', 'global', function(_, _, value) readTime(value) end)

local function nowMinutes()
    if timeFrozen then return timeBase end
    return (timeBase + (GetGameTimer() - timeAt) / timeRate) % 1440
end

---------------------------------------------------------------------------
-- Weather: smooth change to the new weather, then hold it
---------------------------------------------------------------------------
local function hold(w)
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    SetWeatherTypePersist(w)
    SetWeatherTypeNow(w)
    SetWeatherTypeNowPersist(w)
    SetOverrideWeather(w)
end

CreateThread(function()
    while true do
        local want = (override and override.weather) or weather
        if want ~= applied then
            if applied == nil then
                hold(want)                                         -- first time: no transition
            else
                ClearOverrideWeather()
                SetWeatherTypeOvertimePersist(want, (wstate.transition or Config.TransitionTime) + 0.0)
                local ends = GetGameTimer() + math.floor((wstate.transition or Config.TransitionTime) * 1000)
                while GetGameTimer() < ends do
                    local again = (override and override.weather) or weather
                    if again ~= want then break end               -- changed again mid-transition
                    Wait(250)
                end
            end
            applied = want
        end
        hold(applied)

        -- snow tracks on roads and footprints in snow weather
        local snowy = applied == 'XMAS' or applied == 'SNOW' or applied == 'SNOWLIGHT' or applied == 'BLIZZARD' or applied == 'SNOW_HALLOWEEN'
        SetForceVehicleTrails(snowy)
        SetForcePedFootstepsTracks(snowy)

        -- blackout: city lights off (vehicle lights still work)
        local dark = wstate.blackout == true and not (override and override.weather)
        SetArtificialLightsState(dark)
        SetArtificialLightsStateAffectsVehicles(false)

        Wait(1000)
    end
end)

---------------------------------------------------------------------------
-- Time: the server's clock, applied every frame so the sun moves smoothly
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local h, m, s
        if override and override.hour then
            h, m, s = override.hour, override.minute or 0, 0
        else
            local t = nowMinutes()
            h = math.floor(t / 60) % 24
            m = math.floor(t % 60)
            s = math.floor((t % 1) * 60)
        end
        NetworkOverrideClockTime(h, m, s)
        Wait(0)
    end
end)

---------------------------------------------------------------------------
-- Exports for other scripts (e.g. a fixed sky inside an interior or on a menu screen)
---------------------------------------------------------------------------
--- exports['hmrp-weather']:SetOverride('CLEAR', 12, 0)  -- only for this player; any argument can be nil
--- exports['hmrp-weather']:SetOverride(nil)             -- back to the server's weather and time
exports('SetOverride', function(w, hour, minute)
    if w == nil and hour == nil then override = nil return end
    override = { weather = w and tostring(w):upper() or nil, hour = tonumber(hour), minute = tonumber(minute) }
end)
exports('GetWeather', function() return applied or weather end)
exports('GetTime', function() local t = nowMinutes(); return math.floor(t / 60) % 24, math.floor(t % 60) end)
exports('IsBlackout', function() return wstate.blackout == true end)
