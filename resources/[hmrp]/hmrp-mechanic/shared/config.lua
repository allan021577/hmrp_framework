Config = {}

-- Default business for a shop or station that doesn't name one. Each shop below says which job owns it:
-- its employees work there, its society account pays for parts and gets the money, and its boss
-- manages staff from the shop's office. Any job in hmrp-core/shared/jobs.lua can own shops.
Config.Job = 'cruisincraftsman'

-- Grades (hmrp-core/shared/jobs.lua): 0 Apprentice, 1 Mechanic, 2 Senior Mechanic, 3 Owner (boss)
Config.Grades = {
    performance = 1,        -- engine/brakes/transmission/suspension/armour/turbo upgrades
    orderParts = 1,         -- order parts on the shop's account
    advancedKit = 1,        -- use the advanced repair kit
    nitrous = 1,            -- install nitrous kits
    tuning = 2,             -- tuning laptop: tune, stance, dyno
    swap = 2,               -- engine swaps
    workOrders = 0,         -- book vehicles in, bring them out, mark them ready
}

-- Shops. Positions are set for the well-known workshops but have not been
-- checked on a live server: stand on each spot, use /coords and correct them.
Config.Shops = {
    bennys = {
        label = "Benny's Original Motor Works",
        job = 'cruisincraftsman',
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
        pickup = vector3(-205.60, -1312.30, 31.10),    -- customers collect booked-in vehicles here
        lifts = {                                       -- park on the spot, then raise it at the control
            { coords = vector4(-222.50, -1329.50, 30.90, 270.0), control = vector3(-219.30, -1326.40, 31.10) },
        },
        dyno = vector4(-212.30, -1324.50, 30.90, 270.0),
    },
    lscburton = {
        label = 'Los Santos Customs Burton',
        job = 'cruisincraftsman',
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
        pickup = vector3(-348.70, -136.20, 39.00),
        lifts = {
            { coords = vector4(-325.00, -138.50, 38.60, 70.0), control = vector3(-322.20, -141.10, 39.00) },
        },
        dyno = vector4(-337.40, -136.90, 38.60, 70.0),
    },
    -- LS Customs garage on Route 68, Harmony. The bay is the well-known spot; the other points are
    -- estimates around it: stand on each one in game, use /coords and correct them.
    sandyshores = {
        label = 'Sandy Shores Motors',
        job = 'sandyshoresmotors',
        blip = { coords = vector3(1175.04, 2640.21, 37.75), sprite = 446, colour = 47, scale = 0.8 },
        duty = vector3(1187.20, 2636.40, 38.40),
        office = vector3(1188.40, 2641.20, 38.40),
        stash = vector3(1186.10, 2647.10, 37.80),
        locker = vector3(1182.60, 2648.40, 37.80),
        bays = {
            { coords = vector3(1175.04, 2640.21, 37.40), radius = 6.0 },
            { coords = vector3(1182.00, 2640.50, 37.40), radius = 4.5 },
        },
        garage = { point = vector3(1196.60, 2652.80, 37.80), spawn = vector4(1202.40, 2650.20, 37.60, 0.0) },
        pickup = vector3(1189.60, 2633.60, 38.40),
        lifts = {
            { coords = vector4(1182.00, 2640.50, 37.40, 0.0), control = vector3(1184.90, 2643.10, 37.80) },
        },
        dyno = vector4(1175.04, 2640.21, 37.40, 0.0),
    },
}

-- Self-service (only works while none of that shop's business are on duty)
Config.SelfService = {
    enabled = true,
    markup = 1.35,              -- prices x this
    repairTo = 70,              -- worn parts are brought up to this % (body and engine fully)
    customs = true,             -- allow upgrades/paint at the shops' bays
    -- extra repair-only stations around the map: usable while none of `job`'s mechanics are on duty,
    -- and the money goes to that job's society account
    stations = {
        { label = 'Paleto Bay Repairs',   coords = vector3(110.80, 6626.50, 31.80),  radius = 6.0, job = 'sandyshoresmotors' },
        { label = 'La Mesa Repairs',      coords = vector3(731.80, -1088.90, 22.20), radius = 6.0, job = 'cruisincraftsman' },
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

-- Crash damage (GTA's defaults are very forgiving). Multipliers on each vehicle's own handling values,
-- applied on the driver's client. 1.0 = GTA default.
Config.Damage = {
    enabled = true,
    collision = 2.2,        -- body damage from impacts
    deformation = 1.6,      -- how much the bodywork visibly crumples
    engine = 2.0,           -- engine damage from impacts and gunfire
    -- extra engine damage on hard impacts: engine points lost per body point lost in one hit
    -- (only hits that take more than minImpact body points count, so scrapes don't wreck engines)
    engineFromBody = 0.7, minImpact = 25.0,
    -- keep engine health at or above this so a crash leaves the engine dead (smoking, stalling)
    -- instead of on fire. Set to -4000.0 to allow engine fires and explosions again.
    minEngine = 100.0,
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

---------------------------------------------------------------------------
-- Part 2: nitrous, engine swaps, tuning, stance, dyno, lifts, work orders,
-- towing, history, logs
---------------------------------------------------------------------------

-- Nitrous: a mechanic installs a kit in a bay, anyone refills it with a bottle
Config.Nitrous = {
    kit = 'nitrous_kit',
    bottle = 'nitrous_bottle',
    key = 'LSHIFT',             -- hold while driving (rebind in Settings > Key Bindings > FiveM)
    power = 1.9,                -- engine power x this while it's on
    drain = 9.0,                -- % of the bottle used per second
    minSpeed = 3.0,             -- m/s: no launching from a standstill on nitrous
    installTime = 15000,
    refillTime = 6000,
    removeRefund = true,        -- taking the kit out gives the kit back
    flames = true,              -- exhaust flames everyone can see
    screenEffect = true,
    wear = 0.25,                -- extra engine wear (%) per second of nitrous
}

-- Engine swaps (tuning laptop, in a bay). 'audio' is the game sound of that
-- vehicle model. 'power' multiplies engine power.
Config.EngineSwaps = {
    { id = 'i4t',  label = '2.0L Turbo Inline-4',     audio = 'sultanrs',  power = 1.08, price = 18000 },
    { id = 'i6tt', label = '3.0L Twin-Turbo Inline-6', audio = 'jester',   power = 1.15, price = 32000 },
    { id = 'v8',   label = '6.2L V8',                  audio = 'dominator', power = 1.20, price = 38000 },
    { id = 'v8sc', label = '6.2L Supercharged V8',     audio = 'gauntlet',  power = 1.28, price = 52000 },
    { id = 'v10',  label = '5.2L V10',                 audio = 'infernus',  power = 1.30, price = 65000 },
    { id = 'v12',  label = '6.5L V12',                 audio = 'zentorno',  power = 1.36, price = 90000 },
}

-- Tuning laptop. Each slider goes from -10 to +10 (ECU 0 to 10).
Config.Tuning = {
    item = 'tuning_laptop',
    labour = 750,               -- invoiced for saving a tune or stance (the swap price is added on top)
    ecu = { power = 0.012, wear = 0.06 },   -- per step: +1.2% power, +6% engine/transmission wear
    gearing = 0.012,            -- per step: longer gears (top speed) vs shorter (acceleration)
    brakeBias = 0.025,          -- per step: brake force to the front (+) or rear (-)
    gripBias = 0.02,            -- per step: grip to the front (+) or rear (-)
    suspension = 0.03,          -- per step: stiffer (+) or softer (-)
    antiRoll = 0.05,            -- per step: more (+) or less (-) anti-roll
    launch = { power = 1.5, time = 2500 },  -- launch control: hold throttle + brake, let go of the brake
    stance = {
        camber = 0.025,         -- per step (radians), -10..+10
        track = 0.012,          -- per step (m) wider (+) or narrower (-)
        height = 0.008,         -- per step (m) lower (+) or higher (-)
    },
    stanceDistance = 80.0,      -- stance is drawn for vehicles this close
}

-- Car lifts (positions are in Config.Shops). Under-car repairs on a raised
-- lift take less time.
Config.Lifts = { height = 1.85, speed = 0.6, repairTime = 0.6 }

-- Work orders: vehicles booked in at the shop are stored there until the
-- owner collects them. Invoices go to the owner's citizen ID.
Config.WorkOrders = { maxOpen = 25, notifyOwner = true }

-- Towing
Config.Towing = {
    jobs = { cruisincraftsman = true, sandyshoresmotors = true, sasp = true },
    flatbeds = {
        flatbed = { offset = vector3(0.0, -2.2, 0.35) },
    },
    impound = { coords = vector3(409.25, -1623.08, 29.29), radius = 30.0 },   -- hmrp-garage's impound lot
    reward = 250,               -- cash for towing an abandoned (unowned) vehicle to the impound
    ownedReward = 400,          -- for an owned vehicle (police or mechanic)
    rewardCooldown = 1800,      -- seconds before the same plate pays again
}

-- Logs: console and/or a Discord webhook
Config.Logs = { console = true, webhook = '' }
