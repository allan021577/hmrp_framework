Config = {}

-- Look: accent colour and corner rounding used by every component
Config.Theme = {
    accent = '#7c5cff',
    radius = 14,                 -- px
    font = "'Inter', 'Segoe UI', Roboto, Arial, sans-serif",
}

Config.Notify = {
    position = 'top-right',      -- top-right, top-left, top, bottom-right, bottom-left, bottom, center-right, center-left
    duration = 5000,             -- ms (default)
    max = 6,                     -- shown at once
    sound = true,                -- frontend sound per type
}

Config.Progress = {
    position = 'bottom',         -- bottom or middle
    cancelKey = 73,              -- X (control id)
}

Config.Radial = {
    key = 'F3',                  -- open / close (players can rebind in Settings > Key Bindings > FiveM)
    hold = false,                -- true: menu shows while the key is held, picks the hovered item on release
    perPage = 8,                 -- items per ring before a "More" item is added
    vehicleMenu = true,          -- built-in Vehicle menu (engine, doors, windows, seats) while in a vehicle
}

Config.TextUI = { position = 'left-center' }   -- left-center, right-center, top-center, bottom-center

-- Native GTA notifications and HUD text to hide
Config.Native = {
    feed = true,                 -- the notification feed above the minimap (tickers, pickups, "saved" messages)
    helpText = true,             -- the black help box at the top left (use the text UI instead)
    subtitles = false,           -- subtitle text at the bottom of the screen
    vehicleName = true,          -- vehicle name / class when you get in (hmrp-hud shows this)
    areaName = true,             -- area and street names (hmrp-hud shows these)
    cash = true,                 -- the game's own cash/bank display and cash change
    weaponStats = false,         -- weapon wheel stats
    reticle = false,             -- the aiming dot (except when aiming a sniper)
}
