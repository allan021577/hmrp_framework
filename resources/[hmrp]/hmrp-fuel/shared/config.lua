Config = {}

-- Price ----------------------------------------------------------------------
-- Fuel is 0-100 (% of the tank). Price is per 1%, so a full tank from empty
-- costs 100 x PricePerUnit.
Config.PricePerUnit = 2
Config.RefuelRate = 4               -- % per second at the pump

-- Consumption ------------------------------------------------------------------
Config.Multiplier = 1.0             -- raise to burn fuel faster, lower to slow it down

-- % used per second at each RPM step, before the class multiplier and /10
Config.RpmUsage = {
    [1.0] = 1.4, [0.9] = 1.2, [0.8] = 1.0, [0.7] = 0.9, [0.6] = 0.8,
    [0.5] = 0.7, [0.4] = 0.5, [0.3] = 0.4, [0.2] = 0.2, [0.1] = 0.1, [0.0] = 0.0,
}

-- Multiplier per vehicle class (0 = never uses fuel)
Config.ClassUsage = {
    [0] = 1.0,  -- compacts
    [1] = 1.0,  -- sedans
    [2] = 1.1,  -- SUVs
    [3] = 1.0,  -- coupes
    [4] = 1.1,  -- muscle
    [5] = 1.0,  -- sports classics
    [6] = 1.1,  -- sports
    [7] = 1.3,  -- super
    [8] = 0.6,  -- motorcycles
    [9] = 1.1,  -- off-road
    [10] = 1.3, -- industrial
    [11] = 1.0, -- utility
    [12] = 1.1, -- vans
    [13] = 0.0, -- cycles
    [14] = 1.0, -- boats
    [15] = 1.5, -- helicopters
    [16] = 1.5, -- planes
    [17] = 1.0, -- service
    [18] = 0.8, -- emergency
    [19] = 1.2, -- military
    [20] = 1.3, -- commercial
    [21] = 0.0, -- trains
}

-- Vehicles without a reading get a random level between these when first driven
Config.StartFuel = { min = 25, max = 80 }

-- Gas stations ------------------------------------------------------------------
Config.PumpModels = {
    `prop_gas_pump_1a`, `prop_gas_pump_1b`, `prop_gas_pump_1c`, `prop_gas_pump_1d`,
    `prop_gas_pump_old2`, `prop_gas_pump_old3`, `prop_vintage_pump`,
}
Config.PumpDistance = 2.0           -- how close to the pump to use it
Config.VehicleDistance = 5.0        -- how close the vehicle must be to the player
Config.StationRadius = 30.0         -- server check: player must be this close to a station

Config.Blips = { enabled = true, sprite = 361, colour = 1, scale = 0.6, label = 'Gas Station' }

Config.Stations = {
    vector3(49.42, 2778.79, 58.04),
    vector3(263.89, 2606.46, 44.98),
    vector3(1039.96, 2671.13, 39.55),
    vector3(1207.26, 2660.18, 37.90),
    vector3(2539.69, 2594.19, 37.94),
    vector3(2679.86, 3263.95, 55.24),
    vector3(2005.06, 3773.89, 32.40),
    vector3(1687.16, 4929.39, 42.08),
    vector3(1701.31, 6416.03, 32.76),
    vector3(179.86, 6602.84, 31.87),
    vector3(-94.46, 6419.59, 31.49),
    vector3(-2554.99, 2334.40, 33.08),
    vector3(-1800.38, 803.66, 138.65),
    vector3(-1437.62, -276.75, 46.21),
    vector3(-2096.24, -320.29, 13.17),
    vector3(-724.62, -935.16, 19.21),
    vector3(-526.02, -1211.00, 18.18),
    vector3(-70.21, -1761.79, 29.53),
    vector3(265.65, -1261.31, 29.29),
    vector3(819.65, -1028.85, 26.40),
    vector3(1208.95, -1402.57, 35.22),
    vector3(1181.38, -330.85, 69.32),
    vector3(620.84, 269.10, 103.09),
    vector3(2581.32, 362.04, 108.47),
    vector3(176.63, -1562.03, 29.26),
    vector3(-319.29, -1471.72, 30.55),
    vector3(1784.32, 3330.55, 41.25),
}

-- Fuel docks for boats and aircraft (no pump props there): stop inside the radius, stay in the
-- driver's or pilot's seat and press E. The engine is shut off. Jerry cans can be bought here too.
Config.FuelDocks = {
    { label = 'La Puerta Marina fuel dock',  coords = vector3(-797.00, -1503.00, 0.10),  radius = 30.0, kinds = { boat = true } },
    { label = 'Paleto Cove fuel dock',       coords = vector3(-289.20, 6637.96, 1.00),   radius = 25.0, kinds = { boat = true } },
    { label = 'LSIA fuel',                   coords = vector3(-990.00, -3000.00, 13.95), radius = 45.0, kinds = { air = true } },
    { label = 'Sandy Shores Airfield fuel',  coords = vector3(1745.00, 3283.00, 41.10),  radius = 40.0, kinds = { air = true } },
    { label = 'Puerto del Sol Marine',       coords = vector3(-727.87, -1353.10, 0.00),  radius = 30.0, kinds = { boat = true } },
}
Config.DockVehicleDistance = 25.0   -- big aircraft: how far the player may be from the vehicle's centre

-- Jerry can ---------------------------------------------------------------------
Config.JerryCan = {
    item = 'jerrycan',
    price = 150,                    -- bought at any pump
    amount = 30,                    -- % added to the tank
    time = 6000,                    -- ms to pour
}
