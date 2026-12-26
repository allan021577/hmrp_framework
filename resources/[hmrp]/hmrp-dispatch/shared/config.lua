Config = {}

-- Who receives what. An alert goes to on-duty players whose job is in `jobs`, or whose job
-- type (hmrp-core/shared/jobs.lua) is in `jobTypes`. San Andreas State Police (sasp) get police
-- calls, SAMS (sams) get medical calls, both get the ones that need both. A future police or
-- EMS job with the same type gets them too.
Config.Police    = { jobs = { 'sasp' },         jobTypes = { 'leo' } }
Config.EMS       = { jobs = { 'sams' },         jobTypes = { 'ems' } }
Config.Emergency = { jobs = { 'sasp', 'sams' }, jobTypes = { 'leo', 'ems' } }

Config.AlertTime = 9            -- seconds an alert card stays on screen
Config.MaxOnScreen = 4
Config.History = 30             -- alerts kept in the list (/dispatch or the key below)
Config.Keys = {
    respond = 'G',              -- set a waypoint to the newest alert and mark yourself responding
    list = 'PAGEUP',            -- open the recent alerts list
}
Config.Sound = true

-- Witnesses: if true, a crime the game detects (gunshots, fights, carjacking, lockpicking) is
-- only reported when a local (not a player) is close enough to see or hear it.
Config.RequireWitness = true
Config.WitnessRange = 45.0       -- metres (gunshots use their own range below)

-- Exempt from automatic detection: these job types while on duty
Config.ExemptJobTypes = { 'leo' }

-- The postal, street and description of the suspect are filled in automatically.
-- How much a witness gets right:
Config.Suspect = {
    plateChance = 40,            -- % they read the whole plate
    partialPlateChance = 35,     -- % they read part of it (otherwise no plate)
    describeWeapon = true,
}

---------------------------------------------------------------------------
-- Alert types. Other scripts use these names:
--   client: exports['hmrp-dispatch']:Alert('storerobbery', { message = 'Silent alarm' })
--   server: exports['hmrp-dispatch']:CreateAlert({ type = 'storerobbery', source = src })
-- code       radio code shown on the card
-- priority   1 = urgent (red), 2 = high (orange), 3 = normal (blue)
-- blip       sprite, colour, scale, radius (0 = no radius), time (seconds on the map)
-- client     can a client script send it? (false = server scripts only)
-- cooldown   seconds before the same player can set off the same alert again
---------------------------------------------------------------------------
Config.Alerts = {
    -- Detected automatically ---------------------------------------------------------------
    shooting     = { code = '10-71', title = 'Shots Fired',            priority = 1, recipients = Config.Police,
                     blip = { sprite = 110, colour = 1, scale = 1.0, radius = 80.0, time = 150 }, client = true, cooldown = 30 },
    fighting     = { code = '10-10', title = 'Fight in Progress',      priority = 3, recipients = Config.Police,
                     blip = { sprite = 311, colour = 47, scale = 0.9, radius = 50.0, time = 120 }, client = true, cooldown = 60 },
    carjacking   = { code = '10-31', title = 'Carjacking',             priority = 2, recipients = Config.Police,
                     blip = { sprite = 229, colour = 1, scale = 1.0, radius = 60.0, time = 150 }, client = true, cooldown = 60 },
    vehicletheft = { code = '10-31', title = 'Vehicle Break-in',       priority = 3, recipients = Config.Police,
                     blip = { sprite = 229, colour = 47, scale = 0.9, radius = 50.0, time = 150 }, client = false, cooldown = 60 },
    hotwire      = { code = '10-31', title = 'Vehicle Theft',          priority = 3, recipients = Config.Police,
                     blip = { sprite = 229, colour = 47, scale = 0.9, radius = 50.0, time = 150 }, client = false, cooldown = 60 },

    -- Calls and staff ----------------------------------------------------------------------
    call911      = { code = '911',   title = '911 Call',               priority = 2, recipients = Config.Emergency,
                     blip = { sprite = 280, colour = 3, scale = 1.0, radius = 0, time = 300 }, client = false, cooldown = 0 },
    call311      = { code = '311',   title = 'Non-Emergency Call',     priority = 3, recipients = Config.Emergency,
                     blip = { sprite = 280, colour = 0, scale = 0.9, radius = 0, time = 300 }, client = false, cooldown = 0 },
    officerdown  = { code = '10-99', title = 'Officer Down',           priority = 1, recipients = Config.Emergency,
                     blip = { sprite = 526, colour = 1, scale = 1.3, radius = 0, time = 300 }, client = false, cooldown = 0 },
    emsdown      = { code = '10-99', title = 'EMS Down',               priority = 1, recipients = Config.Emergency,
                     blip = { sprite = 526, colour = 1, scale = 1.3, radius = 0, time = 300 }, client = false, cooldown = 0 },
    panic        = { code = '10-99', title = 'Panic Button',           priority = 1, recipients = Config.Emergency,
                     blip = { sprite = 526, colour = 1, scale = 1.3, radius = 0, time = 300 }, client = false, cooldown = 0 },

    -- Phone calls (Services app in hmrp-phone)
    phonepolice  = { code = '911',   title = 'Call for State Police',  priority = 2, recipients = Config.Police,
                     blip = { sprite = 280, colour = 3, scale = 1.0, radius = 0, time = 300 }, client = false, cooldown = 0, subject = 'Caller' },
    phoneems     = { code = '911',   title = 'Call for EMS',           priority = 2, recipients = Config.EMS,
                     blip = { sprite = 280, colour = 1, scale = 1.0, radius = 0, time = 300 }, client = false, cooldown = 0, subject = 'Caller' },

    -- Medical (SAMS) -----------------------------------------------------------------------
    -- Person down: police are added when it looks like a crime (shot, stabbed, beaten, run over)
    persondown   = { code = '10-52', title = 'Person Down',            priority = 1, recipients = Config.EMS,
                     blip = { sprite = 153, colour = 1, scale = 1.1, radius = 0, time = 300 }, client = true, cooldown = 60, subject = 'Patient',
                     policeCauses = { gunshot = true, stabbing = true, assault = true, hitbyvehicle = true, explosion = true } },
    vehiclecrash = { code = '10-50', title = 'Vehicle Collision',      priority = 2, recipients = Config.Emergency,
                     blip = { sprite = 380, colour = 1, scale = 1.0, radius = 0, time = 240 }, client = true, cooldown = 90, subject = 'Driver' },
    injured      = { code = '10-52', title = 'Injured Person',         priority = 2, recipients = Config.EMS,
                     blip = { sprite = 153, colour = 1, scale = 1.0, radius = 0, time = 300 }, client = true, cooldown = 120, subject = 'Patient' },
    medical      = { code = '10-52', title = 'Medical Emergency',      priority = 2, recipients = Config.EMS,
                     blip = { sprite = 153, colour = 1, scale = 1.0, radius = 0, time = 300 }, client = true, cooldown = 120, subject = 'Patient' },
    overdose     = { code = '10-52', title = 'Possible Overdose',      priority = 1, recipients = Config.EMS,
                     blip = { sprite = 153, colour = 1, scale = 1.0, radius = 0, time = 300 }, client = true, cooldown = 120, subject = 'Patient' },
    fire         = { code = '10-70', title = 'Fire',                   priority = 1, recipients = Config.Emergency,
                     blip = { sprite = 436, colour = 1, scale = 1.1, radius = 60.0, time = 300 }, client = true, cooldown = 120 },

    -- Ready for future crime scripts --------------------------------------------------------
    storerobbery   = { code = '10-90', title = 'Store Robbery',        priority = 1, recipients = Config.Police,
                       blip = { sprite = 52, colour = 1, scale = 1.1, radius = 0, time = 300 }, client = true, cooldown = 120 },
    bankrobbery    = { code = '10-90', title = 'Bank Robbery',         priority = 1, recipients = Config.Police,
                       blip = { sprite = 500, colour = 1, scale = 1.2, radius = 0, time = 600 }, client = true, cooldown = 300 },
    jewelryrobbery = { code = '10-90', title = 'Jewelry Store Robbery', priority = 1, recipients = Config.Police,
                       blip = { sprite = 617, colour = 1, scale = 1.1, radius = 0, time = 300 }, client = true, cooldown = 300 },
    atmrobbery     = { code = '10-90', title = 'ATM Robbery',          priority = 2, recipients = Config.Police,
                       blip = { sprite = 108, colour = 1, scale = 1.0, radius = 40.0, time = 200 }, client = true, cooldown = 120 },
    houserobbery   = { code = '10-62', title = 'Burglary',             priority = 2, recipients = Config.Police,
                       blip = { sprite = 40, colour = 1, scale = 1.0, radius = 40.0, time = 300 }, client = true, cooldown = 120 },
    drugsale       = { code = '10-66', title = 'Suspicious Activity',  priority = 3, recipients = Config.Police,
                       blip = { sprite = 51, colour = 47, scale = 0.9, radius = 60.0, time = 200 }, client = true, cooldown = 90 },
    druglab        = { code = '10-66', title = 'Suspicious Smell / Activity', priority = 3, recipients = Config.Police,
                       blip = { sprite = 51, colour = 47, scale = 0.9, radius = 80.0, time = 300 }, client = true, cooldown = 300 },
    explosion      = { code = '10-80', title = 'Explosion',            priority = 1, recipients = Config.Emergency,
                       blip = { sprite = 436, colour = 1, scale = 1.1, radius = 80.0, time = 300 }, client = true, cooldown = 60 },
    speeding       = { code = '10-55', title = 'Reckless Driver',      priority = 3, recipients = Config.Police,
                       blip = { sprite = 227, colour = 47, scale = 0.9, radius = 0, time = 120 }, client = true, cooldown = 120 },
    suspicious     = { code = '10-66', title = 'Suspicious Person',    priority = 3, recipients = Config.Police,
                       blip = { sprite = 66, colour = 47, scale = 0.9, radius = 40.0, time = 200 }, client = true, cooldown = 90 },
    custom         = { code = '10-00', title = 'Dispatch',             priority = 3, recipients = Config.Police,
                       blip = { sprite = 66, colour = 3, scale = 0.9, radius = 0, time = 200 }, client = false, cooldown = 0 },
}

---------------------------------------------------------------------------
-- Automatic detection
---------------------------------------------------------------------------
Config.Detect = {
    shooting = {
        enabled = true,
        chance = 100,             -- % a witnessed shot is reported
        silencedChance = 15,      -- % for a suppressed weapon
        witnessRange = 120.0,     -- gunshots carry further
        -- not reported (non-lethal, tools, thrown items)
        ignoreWeapons = { 'WEAPON_STUNGUN', 'WEAPON_STUNGUN_MP', 'WEAPON_FIREEXTINGUISHER', 'WEAPON_PETROLCAN', 'WEAPON_HAZARDCAN',
            'WEAPON_FERTILIZERCAN', 'WEAPON_SNOWBALL', 'WEAPON_BALL', 'WEAPON_FLARE', 'WEAPON_FLAREGUN', 'WEAPON_ACIDPACKAGE' },
    },
    fighting = { enabled = true, chance = 60 },
    carjacking = { enabled = true, chance = 90 },
    vehicletheft = { enabled = true, chance = 70 },  -- lockpicking a car (hmrp-vehiclekeys)
    hotwire = { enabled = true, chance = 30 },       -- hotwiring (hmrp-vehiclekeys)
    officerDown = true,                              -- on-duty police / EMS going down
    -- Medical: also reported for on-duty police and EMS (they still need an ambulance)
    persondown = { enabled = true, chance = 85, exemptDuty = false },  -- a player goes down (not police / EMS: they send officer down)
    vehiclecrash = {
        enabled = true, chance = 70, exemptDuty = false,
        minSpeed = 80,            -- km/h before the impact
        speedLoss = 0.55,         -- lost at least this share of the speed in one hit
    },
}

-- No automatic alerts in these areas (gun ranges, boxing ring...)
Config.QuietZones = {
    { label = 'Ammu-Nation range, Pillbox', coords = vector3(13.5, -1097.5, 29.8), radius = 25.0 },
    { label = 'Ammu-Nation range, Cypress', coords = vector3(821.6, -2163.0, 29.6), radius = 25.0 },
}

Config.Calls = {
    command911 = '911',          -- /911 message (your location is sent)
    command911Anon = '911a',     -- anonymous
    command311 = '311',
    panic = 'panic',             -- on-duty police and EMS
    cooldown = 30,
}
