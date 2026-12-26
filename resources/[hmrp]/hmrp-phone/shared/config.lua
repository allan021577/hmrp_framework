Config = {}

Config.Debug = false

-- Opening the phone ----------------------------------------------------------
Config.OpenKey = 'F1'               -- players can rebind it in Settings > Key Bindings > FiveM
Config.RequireItem = true           -- the 'phone' item must be in the inventory
Config.Item = 'phone'
Config.Animation = true             -- hold a phone prop while it is open

-- Calls ----------------------------------------------------------------------
-- Voice in calls uses pma-voice when it is running (exports addPlayerToCall /
-- removePlayerFromCall). Without a voice resource, calls still connect but
-- there is no audio.
Config.Calls = {
    ringTime = 30,                  -- seconds before an unanswered call is missed
    voiceResource = 'pma-voice',
    channelOffset = 1000,           -- voice call channels start here
}

-- Messages -------------------------------------------------------------------
Config.Messages = {
    maxLength = 500,
    cooldown = 1,                   -- seconds between sent messages
    historyLimit = 100,             -- messages loaded per conversation
}

Config.MaxContacts = 200

-- Services app: requests go to every on-duty player with that job -------------
Config.Services = {
    { job = 'sasp',      label = 'State Police',    icon = 'shield',  color = '#3b82f6' },
    { job = 'sams',      label = 'EMS',       icon = 'cross',   color = '#ef4444' },
    { job = 'cruisincraftsman',  label = 'Cruisin Craftsman',   icon = 'wrench', color = '#f59e0b', reasons = { 'Breakdown', 'Tow', 'Out of fuel', 'Flat tyre', 'Locked out', 'Upgrades' } },
    { job = 'sandyshoresmotors', label = 'Sandy Shores Motors', icon = 'wrench', color = '#d97706', reasons = { 'Breakdown', 'Tow', 'Out of fuel', 'Flat tyre', 'Locked out', 'Upgrades' } },
    { job = 'doj',       label = 'DOJ',       icon = 'scale',   color = '#a78bfa', reasons = { 'Need a lawyer', 'Court matter', 'Legal advice', 'Tax question' } },
    { job = 'taxi',      label = 'Taxi',      icon = 'car',     color = '#eab308' },
}
Config.ServiceCooldown = 30         -- seconds between requests per player
-- Requests to these jobs go to hmrp-dispatch (alert cards, blips, respond key) instead of the
-- phone's own list, as the dispatch alert type named here. Without hmrp-dispatch running they
-- stay in the phone.
Config.DispatchServices = { sasp = 'phonepolice', sams = 'phoneems' }
Config.ApproxLocation = 150         -- metres: a call without shared location is placed roughly within this
Config.ServiceKeep = 25             -- recent requests kept per job (in memory)

-- Social feed ----------------------------------------------------------------
Config.Feed = {
    enabled = true,
    name = 'Pulse',
    maxLength = 280,
    cooldown = 20,                  -- seconds between posts
    keep = 100,                     -- posts shown in the feed
}

-- Banking app (needs hmrp-banking): checking balance, transfers, invoices ----
Config.Banking = true

-- Garage app (needs hmrp-garage): see your vehicles, locate them, valet delivery
Config.Garage = true

-- Wallpapers players can choose in Settings (CSS backgrounds)
Config.Wallpapers = {
    'linear-gradient(160deg, #0f2027, #203a43 50%, #2c5364)',
    'linear-gradient(160deg, #1d2b64, #f8cdda)',
    'linear-gradient(160deg, #0b3d2e, #1e9e6a)',
    'linear-gradient(160deg, #2b1055, #7597de)',
    'linear-gradient(160deg, #3a1c1c, #c0392b)',
    'linear-gradient(160deg, #141414, #3c3c3c)',
}
