Config = {}

Config.Debug = false

-- Player inventory --------------------------------------------------------
Config.PlayerSlots = 40
Config.PlayerMaxWeight = 30000          -- grams
Config.HotbarSlots = 5                  -- slots 1-5 are usable with keys 1-5
Config.OpenKey = 'TAB'

-- Ground drops -----------------------------------------------------------
Config.DropSlots = 30
Config.DropMaxWeight = 500000
Config.DropDistance = 2.0
Config.DropLifetime = 30                -- minutes before an untouched drop is deleted
Config.DropModel = `prop_paper_bag_small`

-- Vehicles ---------------------------------------------------------------
Config.Trunk = { slots = 30, maxWeight = 60000 }
Config.Glovebox = { slots = 5, maxWeight = 5000 }

-- Misc -------------------------------------------------------------------
Config.GiveDistance = 3.0
-- Ammo: one ammo item loads one full magazine into the equipped gun, whatever its magazine
-- size (extended and drum magazines included).
Config.MaxMagazines = 6                 -- magazines a gun can hold loaded (in the gun plus spare)
Config.DefaultMagazine = 12             -- used until the game reports the real size
Config.ReloadFromInventory = true       -- R with an empty gun loads a magazine from your inventory
Config.SaveInterval = 60                -- seconds between stash/trunk saves

-- Who may search other players (job = min grade). Dead/downed players can always be searched.
Config.SearchJobs = { sasp = 0 }

-- Given once to every new character
Config.StartingItems = {
    { name = 'id_card', count = 1 },
    { name = 'phone', count = 1 },
    { name = 'water', count = 3 },
    { name = 'sandwich', count = 3 },
}

-- Shops --------------------------------------------------------------------
-- Each location spawns a shop keeper with a target option (or [E] prompt).
Config.Shops = {
    general = {
        label = '24/7 Supermarket',
        blip = { sprite = 52, colour = 2 },
        ped = `mp_m_shopkeep_01`,
        locations = {
            vector4(24.47, -1346.62, 29.5, 271.66),
            vector4(-3039.54, 584.38, 7.91, 17.27),
            vector4(-3242.97, 1000.01, 12.83, 357.57),
            vector4(1728.07, 6416.63, 35.04, 247.95),
            vector4(1959.82, 3740.48, 32.34, 301.57),
            vector4(549.13, 2670.85, 42.16, 99.39),
            vector4(2677.47, 3279.76, 55.24, 335.08),
            vector4(2556.66, 380.84, 108.62, 356.67),
            vector4(372.66, 326.98, 103.57, 253.73),
        },
        items = {
            { name = 'water', price = 5 },
            { name = 'cola', price = 7 },
            { name = 'coffee', price = 8 },
            { name = 'sandwich', price = 10 },
            { name = 'burger', price = 15 },
            { name = 'bandage', price = 50 },
            { name = 'phone', price = 300 },
            { name = 'radio', price = 250 },
        },
    },
    hardware = {
        label = 'Hardware Store',
        blip = { sprite = 402, colour = 47 },
        ped = `s_m_m_lathandy_01`,
        locations = {
            vector4(45.68, -1749.04, 29.61, 53.13),
            vector4(2747.71, 3472.85, 55.67, 255.08),
        },
        items = {
            { name = 'lockpick', price = 150 },
            { name = 'repairkit', price = 350 },
            { name = 'weapon_flashlight', price = 100 },
            { name = 'weapon_bat', price = 120 },
            { name = 'scrap_metal', price = 12 },
            { name = 'plastic', price = 8 },
            { name = 'rubber', price = 10 },
            { name = 'glass', price = 12 },
            { name = 'cloth', price = 6 },
            { name = 'wood', price = 15 },
            { name = 'electronics', price = 45 },
            { name = 'toolbox', price = 600 },
            { name = 'workbench', price = 3500 },
        },
    },
    ammunation = {
        label = 'Ammu-Nation',
        blip = { sprite = 110, colour = 1 },
        ped = `s_m_y_ammucity_01`,
        locations = {
            vector4(17.6, -1108.4, 29.8, 162.0),
            vector4(842.29, -1035.28, 28.19, 359.0),
            vector4(-662.18, -933.6, 21.83, 181.0),
        },
        items = {
            { name = 'weapon_knife', price = 250 },
            { name = 'weapon_pistol', price = 2500 },
            { name = 'ammo_pistol', price = 5 },
        },
    },
    policearmory = {
        label = 'Police Armory',
        job = { sasp = 0 },
        ped = `s_m_y_cop_01`,
        locations = {
            vector4(482.48, -995.53, 30.69, 90.0),
        },
        items = {
            { name = 'weapon_stungun', price = 0 },
            { name = 'weapon_combatpistol', price = 0 },
            { name = 'weapon_carbinerifle', price = 0 },
            { name = 'weapon_flashlight', price = 0 },
            { name = 'ammo_pistol', price = 0 },
            { name = 'ammo_rifle', price = 0 },
            { name = 'bandage', price = 0 },
            { name = 'radio', price = 0 },
        },
    },
}

-- Stashes ------------------------------------------------------------------
-- personal = true gives every character their own copy of the stash.
Config.Stashes = {
    police_evidence = {
        label = 'Evidence Locker',
        coords = vector3(474.67, -996.31, 26.27),
        radius = 1.5,
        slots = 100,
        maxWeight = 1000000,
        job = { sasp = 0 },
    },
    police_personal = {
        label = 'Personal Locker',
        coords = vector3(462.58, -999.13, 30.69),
        radius = 1.5,
        slots = 30,
        maxWeight = 100000,
        job = { sasp = 0 },
        personal = true,
    },
    ambulance_storage = {
        label = 'EMS Storage',
        coords = vector3(309.8, -602.94, 43.29),
        radius = 1.5,
        slots = 50,
        maxWeight = 250000,
        job = { sams = 0 },
    },
}
