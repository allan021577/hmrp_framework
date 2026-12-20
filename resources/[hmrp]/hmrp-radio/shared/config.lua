Config = {}

Config.Item = 'radio'
Config.RequireItem = true           -- the radio item must be in the inventory

-- Channels go from 1 to MaxChannel with one decimal (e.g. 101.5)
Config.MaxChannel = 500

-- Job-locked channels. Every channel from `from` to `to` (decimals included)
-- needs one of the jobs at the given minimum grade, and on duty if requireDuty.
Config.Restricted = {
    { from = 1, to = 5,  label = 'Police',            jobs = { police = 0 },                requireDuty = true },
    { from = 6, to = 8,  label = 'EMS',               jobs = { ambulance = 0 },             requireDuty = true },
    { from = 9, to = 10, label = 'Emergency (joint)', jobs = { police = 0, ambulance = 0 }, requireDuty = true },
}

Config.DefaultVolume = 50           -- 0-100
Config.VolumeStep = 10
Config.Presets = 4                  -- preset buttons on the radio

-- Keys (players can rebind in Settings > Key Bindings > FiveM). '' = not bound.
-- Talking on the radio uses pma-voice's key: voice_defaultRadio in server.cfg (Caps Lock).
Config.Keys = {
    open = '',
    channelUp = '',
    channelDown = '',
}

Config.CheckInterval = 3            -- seconds between server checks (item still owned, job still allowed)
