Config = {}

-- Public garages. Positions are set for well-known car parks but have not been
-- checked on a live server: stand on each spot, use /coords, and correct them.
--   ped     where the attendant stands (target or E opens the garage)
--   coords  centre of the parking area; you can store a vehicle within `radius`
--   spawns  where vehicles are brought out (the first free one is used)
Config.Garages = {
    legion = {
        label = 'Legion Square Parking',
        ped = vector4(215.90, -809.70, 30.73, 248.0),
        coords = vector3(228.00, -795.00, 30.60), radius = 30.0,
        spawns = {
            vector4(222.02, -804.19, 30.26, 248.5),
            vector4(223.93, -799.12, 30.26, 248.5),
            vector4(226.46, -794.37, 30.26, 248.5),
            vector4(232.31, -807.97, 30.02, 68.5),
            vector4(234.42, -802.91, 30.04, 68.5),
        },
    },
    pinkcage = {
        label = 'Pink Cage Parking',
        ped = vector4(273.00, -343.85, 44.91, 160.0),
        coords = vector3(276.00, -335.00, 44.90), radius = 25.0,
        spawns = {
            vector4(270.75, -340.51, 44.92, 342.0),
            vector4(277.62, -340.01, 44.92, 70.0),
            vector4(283.55, -342.62, 44.92, 70.0),
        },
    },
    sandy = {
        label = 'Sandy Shores Parking',
        ped = vector4(1737.60, 3710.20, 34.14, 20.0),
        coords = vector3(1740.00, 3716.00, 34.10), radius = 20.0,
        spawns = {
            vector4(1737.84, 3718.88, 34.05, 21.0),
            vector4(1733.66, 3717.45, 34.05, 21.0),
        },
    },
    paleto = {
        label = 'Paleto Bay Parking',
        ped = vector4(107.32, 6611.77, 31.98, 225.0),
        coords = vector3(115.00, 6605.00, 31.90), radius = 25.0,
        spawns = {
            vector4(110.84, 6607.82, 31.86, 265.0),
            vector4(115.86, 6601.65, 31.86, 265.0),
            vector4(120.26, 6597.39, 31.86, 265.0),
        },
    },
}

-- Where vehicles end up when they are lost (left out at a restart, destroyed,
-- or deleted). Players pay the fee to get them back.
Config.Impound = {
    label = 'Impound Lot',
    ped = vector4(409.25, -1623.08, 29.29, 230.0),
    spawns = {
        vector4(401.79, -1647.82, 29.29, 320.0),
        vector4(404.13, -1650.29, 29.29, 320.0),
        vector4(406.42, -1652.69, 29.29, 320.0),
    },
    fee = 500,
}

Config.Blips = {
    garage = { sprite = 357, colour = 3, scale = 0.65 },
    impound = { sprite = 68, colour = 47, scale = 0.7 },
}

Config.AttendantModel = `s_m_y_valet_01`

-- Valet (phone app): a driver drops your vehicle off near you
Config.Valet = {
    enabled = true,
    fee = 250,              -- delivery from a garage, or a vehicle that is out
    impoundFee = true,      -- also charge the impound fee when it comes from the impound
    delay = 20,             -- seconds until it arrives
    distance = { min = 25.0, max = 70.0 },   -- how far from you it is dropped off
    cooldown = 60,          -- seconds between deliveries per player
    blipTime = 60,          -- seconds the drop-off blip stays on the map
}

-- Locating: shows where the vehicle is and sets a GPS waypoint (free)
Config.Locate = { enabled = true }
