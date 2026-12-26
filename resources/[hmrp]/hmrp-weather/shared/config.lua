Config = {}

-- ACE permission for the admin commands (server.cfg already has: add_ace group.admin hmrp.admin allow)
Config.Ace = 'hmrp.admin'

---------------------------------------------------------------------------
-- Weather
---------------------------------------------------------------------------
Config.StartWeather = 'CLEAR'
Config.DynamicWeather = true             -- change weather on its own (admins can still set it)
Config.ChangeEvery = { 15, 30 }          -- minutes (real time) between changes, random in this range
Config.TransitionTime = 45.0             -- seconds the sky takes to change from one weather to the next

-- What each weather can turn into, with weights (higher = more likely). Keeps changes believable:
-- clear skies cloud over before it rains, storms ease into rain and clearing.
-- Add 'XMAS' / 'SNOW' / 'SNOWLIGHT' / 'BLIZZARD' here (or set Config.Snow) for winter.
Config.Transitions = {
    EXTRASUNNY = { EXTRASUNNY = 3, CLEAR = 4, CLOUDS = 2 },
    CLEAR      = { CLEAR = 3, EXTRASUNNY = 3, CLOUDS = 3, SMOG = 1, FOGGY = 1 },
    CLOUDS     = { CLOUDS = 2, CLEAR = 3, OVERCAST = 3, SMOG = 1 },
    SMOG       = { SMOG = 1, CLEAR = 3, CLOUDS = 2 },
    FOGGY      = { FOGGY = 1, CLEAR = 3, CLOUDS = 2 },
    OVERCAST   = { OVERCAST = 2, CLOUDS = 3, RAIN = 3, CLEARING = 1 },
    RAIN       = { RAIN = 2, CLEARING = 4, THUNDER = 2 },
    THUNDER    = { THUNDER = 1, RAIN = 3, CLEARING = 2 },
    CLEARING   = { CLEARING = 1, CLOUDS = 3, CLEAR = 3 },
}

-- Snow season: when true the cycle uses these instead, and roads get tyre and footprint tracks.
Config.Snow = false
Config.SnowTransitions = {
    XMAS      = { XMAS = 3, SNOWLIGHT = 2, SNOW = 1 },
    SNOWLIGHT = { SNOWLIGHT = 2, XMAS = 2, SNOW = 2 },
    SNOW      = { SNOW = 2, SNOWLIGHT = 2, BLIZZARD = 1, XMAS = 1 },
    BLIZZARD  = { BLIZZARD = 1, SNOW = 3 },
}

-- Every weather type the game has (used to check /weather)
Config.WeatherTypes = {
    'EXTRASUNNY', 'CLEAR', 'NEUTRAL', 'SMOG', 'FOGGY', 'OVERCAST', 'CLOUDS', 'CLEARING',
    'RAIN', 'THUNDER', 'SNOW', 'BLIZZARD', 'SNOWLIGHT', 'XMAS', 'HALLOWEEN', 'RAIN_HALLOWEEN', 'SNOW_HALLOWEEN',
}

---------------------------------------------------------------------------
-- Time
---------------------------------------------------------------------------
Config.StartTime = { 8, 0 }              -- hour, minute when the server starts (unless saved time is used)
Config.SaveState = true                  -- remember weather and time across restarts
-- Real milliseconds per game minute. 2000 = GTA's normal speed (a full day in 48 minutes).
-- 4000 = a day in 96 minutes, 60000 = real time speed.
Config.MsPerGameMinute = 2000
-- Use the server's real clock instead (the game's time matches the server's local time of day)
Config.RealTime = false

-- Shorthand commands for admins: /morning, /noon, /evening, /night
Config.TimePresets = { morning = { 8, 0 }, noon = { 12, 0 }, evening = { 18, 0 }, night = { 23, 0 } }
