Config = {}

Config.Job = 'mechanic'

-- Grades (hmrp-core/shared/jobs.lua): 0 Apprentice, 1 Mechanic, 2 Senior Mechanic, 3 Owner (boss)
Config.Grades = {
    performance = 1,        -- engine/brakes/transmission/suspension/armour/turbo upgrades
    orderParts = 1,         -- order parts on the shop's account
    advancedKit = 1,        -- use the advanced repair kit
}

-- Shops. Positions are set for the well-known workshops but have not been
-- checked on a live server: stand on each spot, use /coords and correct them.
Config.Shops = {
    bennys = {
        label = "Benny's Original Motor Works",
        blip = { coords = vector3(-205.70, -1310.60, 31.30), sprite = 446, colour = 5, scale = 0.8 },
        duty = vector3(-200.50, -1314.70, 31.10),
        office = vector3(-196.70, -1318.40, 31.10),     -- tablet: business, parts orders
        stash = vector3(-199.60, -1322.30, 31.10),      -- shared parts shelf
        locker = vector3(-203.90, -1322.50, 31.10),     -- personal locker
        bays = {                                        -- customise / repair here
            { coords = vector3(-212.30, -1324.50, 30.90), radius = 5.0 },
            { coords = vector3(-222.50, -1329.50, 30.90), radius = 5.0 },
            { coords = vector3(-205.00, -1331.00, 30.90), radius = 5.0 },
        },
        garage = { point = vector3(-189.80, -1290.50, 31.30), spawn = vector4(-185.20, -1300.60, 31.30, 180.0) },
    },
    lscburton = {
        label = 'Los Santos Customs Burton',
        blip = { coords = vector3(-337.40, -136.90, 39.00), sprite = 72, colour = 5, scale = 0.8 },
        duty = vector3(-347.20, -133.30, 39.00),
        office = vector3(-345.00, -128.80, 39.00),
        stash = vector3(-319.60, -131.90, 39.00),
        locker = vector3(-323.30, -129.40, 39.00),
        bays = {
            { coords = vector3(-337.40, -136.90, 38.60), radius = 7.0 },
            { coords = vector3(-325.00, -138.50, 38.60), radius = 5.0 },
        },
        garage = { point = vector3(-370.50, -107.80, 38.70), spawn = vector4(-366.80, -112.80, 38.70, 70.0) },
    },
}

-- Self-service (only works while no mechanic is on duty)
Config.SelfService = {
    enabled = true,
    markup = 1.35,              -- prices x this
    repairTo = 70,              -- worn parts are brought up to this % (body and engine fully)
    customs = true,             -- allow upgrades/paint at the shops' bays
    -- extra repair-only stations around the map
    stations = {
        { label = 'Sandy Shores Repairs', coords = vector3(1175.00, 2640.00, 37.80), radius = 6.0 },
        { label = 'Paleto Bay Repairs',   coords = vector3(110.80, 6626.50, 31.80),  radius = 6.0 },
        { label = 'La Mesa Repairs',      coords = vector3(731.80, -1088.90, 22.20), radius = 6.0 },
    },
}

-- Part of each upgrade's price paid out of the shop's account for parts.
-- The shop can't install upgrades it can't afford.
Config.PartsCost = 0.35

-- Vehicles mechanics can take out at the shop
Config.JobVehicles = {
    { model = 'flatbed',     label = 'Flatbed',          grade = 0 },
    { model = 'towtruck',    label = 'Tow Truck',        grade = 0 },
    { model = 'utillitruck3', label = 'Service Pickup',  grade = 0 },
    { model = 'burrito3',    label = 'Mobile Workshop Van', grade = 1 },
}
Config.JobPlatePrefix = 'MECH'

-- Wear: % lost per km driven, per part
Config.Wear = {
    enabled = true,
    perKm = { radiator = 0.06, transmission = 0.05, brakes = 0.10, clutch = 0.07, axle = 0.03, fueltank = 0.015, tyres = 0.12 },
    -- crashes: % lost per 100 points of body damage taken
    crash = { radiator = 4.0, axle = 3.0, fueltank = 1.5, tyres = 1.0 },
    npcCondition = { min = 55, max = 100 },     -- random condition for NPC vehicles
    reportInterval = 20,                        -- seconds
}

-- Symptoms start below these %
Config.Symptoms = {
    radiator = 30,          -- overheats: engine health drains
    transmission = 30,      -- slips gears: power cuts out for a moment
    brakes = 35,            -- longer stopping distance
    clutch = 30,            -- slow pull away
    axle = 30,              -- pulls to one side
    fueltank = 30,          -- leaks fuel
    tyres = 20,             -- less grip, can burst
    engine = 35,            -- (engine health / 10) loses power, may stall
}

-- Repair kits
Config.RepairKit = { item = 'repairkit', engine = 600.0, time = 10000 }              -- anyone: limp home
Config.AdvancedKit = { item = 'advancedrepairkit', time = 12000 }                    -- mechanics: engine + body fully
Config.CleaningKit = { item = 'cleaningkit', time = 6000 }

-- Prices are multiplied by the vehicle class
Config.ClassMultiplier = {
    [0] = 0.8, [1] = 1.0, [2] = 1.1, [3] = 1.0, [4] = 1.0, [5] = 1.2, [6] = 1.3, [7] = 1.6,
    [8] = 0.7, [9] = 1.0, [10] = 1.2, [11] = 1.0, [12] = 1.0, [13] = 0.3, [14] = 1.0, [15] = 1.5,
    [16] = 1.5, [17] = 1.0, [18] = 1.0, [19] = 1.5, [20] = 1.2, [21] = 1.0, [22] = 1.4,
}

-- Labour charged by the self-service repair, per % of wear repaired
Config.SelfRepairPrice = { perPercent = 12, engine = 1.0, body = 0.8 }   -- engine/body: per point of health
