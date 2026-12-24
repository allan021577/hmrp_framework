Config = {}

-- Printed at the top of every card, before the card's name: "Hailmary RP Driver's License"
Config.ServerName = 'Hailmary RP'

-- Showing a card: everyone within this distance (and you) sees it on screen
Config.ShowDistance = 3.0
Config.ShowTime = 8                 -- seconds the card stays on screen (Backspace closes it sooner)
Config.ShowCooldown = 3             -- seconds between shows

-- Licenses. The key is the inventory item.
--   label     card name, printed after Config.ServerName
--   short     small text on the card's corner badge
--   theme     card colours: header, accent
--   icon      card icon: id, car, gun, medical, shield, plane, boat, deer, fish
--   buy       { price = n } sold at City Hall (nil = not for sale there)
--   issuers   who can issue it with /issuelicense: { jobName = lowest grade } and/or jobTypes = { type = lowest grade }.
--             Admins can always issue every license.
--   holder    optional: the holder must have a job of this type (SAMS and SASP credentials); the card then
--             shows their rank (job grade) and `department` (or the job's name when that is not set)
--   days      days until it expires (nil = never). Renew at City Hall (licenses that are for sale) or with /issuelicense.
--   class     optional text for the Class field
--   replace   price to reprint a lost card at City Hall (nil = not reprinted there)
Config.Licenses = {
    id_card = {
        label = 'Identification Card', short = 'ID', icon = 'id',
        theme = { header = '#1f3a68', accent = '#5b8def' },
        replace = 50,
    },
    driver_license = {
        label = "Driver's License", short = 'DL', icon = 'car', class = 'C',
        theme = { header = '#1d4ed8', accent = '#60a5fa' },
        buy = { price = 500 }, replace = 100, days = 60,
    },
    weapon_license = {
        label = 'Weapon License', short = 'CCW', icon = 'gun',
        theme = { header = '#7f1d1d', accent = '#ef4444' },
        issuers = { jobTypes = { leo = 2 } },         -- police sergeant and up
        replace = 250, days = 30,
    },
    sams_license = {
        label = 'SAMS License', short = 'SAMS', icon = 'medical',
        theme = { header = '#9f1239', accent = '#fb7185' },
        issuers = { jobTypes = { ems = 2 } },          -- doctor and up
        holder = 'ems', department = 'San Andreas Medical Services',
    },
    sasp_license = {
        label = 'SASP License', short = 'SASP', icon = 'shield',
        theme = { header = '#1e293b', accent = '#eab308' },
        issuers = { jobTypes = { leo = 3 } },          -- lieutenant and up
        holder = 'leo', department = 'San Andreas State Police',
    },
    pilot_license = {
        label = 'Pilot License', short = 'PPL', icon = 'plane',
        theme = { header = '#0f766e', accent = '#2dd4bf' },
        buy = { price = 25000 }, replace = 500, days = 90,
    },
    boat_license = {
        label = 'Boat License', short = 'BOAT', icon = 'boat',
        theme = { header = '#0369a1', accent = '#38bdf8' },
        buy = { price = 2500 }, replace = 150, days = 90,
    },
    hunting_license = {
        label = 'Hunting License', short = 'HUNT', icon = 'deer',
        theme = { header = '#3f6212', accent = '#a3e635' },
        buy = { price = 1500 }, replace = 100, days = 30,
    },
    fishing_license = {
        label = 'Fishing License', short = 'FISH', icon = 'fish',
        theme = { header = '#155e75', accent = '#22d3ee' },
        buy = { price = 750 }, replace = 75, days = 30,
    },
}

-- Order on the City Hall menu
Config.Order = {
    'id_card', 'driver_license', 'weapon_license', 'pilot_license', 'boat_license',
    'hunting_license', 'fishing_license', 'sams_license', 'sasp_license',
}

-- Licenses every new character starts with, issued free on their first login (the ID card is given by
-- hmrp-inventory). Characters made before hmrp-idcard was installed get them on their next login.
Config.StarterLicenses = { 'driver_license' }

-- City Hall licensing desk. Check the position in-game.
Config.CityHall = {
    label = 'City Hall - Licensing',
    ped = { model = `cs_bankman`, coords = vector4(-552.10, -191.90, 38.22, 210.0) },
    blip = { sprite = 498, colour = 0, scale = 0.7 },
}

-- License numbers: letters from the card's short code, then digits
Config.NumberDigits = 7
