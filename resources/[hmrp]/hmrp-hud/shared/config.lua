Config = {}

-- Defaults; players can change most of these with /hud (saved on their PC)
Config.Defaults = {
    units = 'mph',              -- 'mph' (speed in mph, mileage in miles) or 'kmh' (km/h and km)
    minimapOnFoot = false,      -- hide the minimap when not in a vehicle
    compass = true,             -- compass, street and area at the top
    scale = 100,                -- 80-120 %
}

-- Mileage (odometer), stored per number plate --------------------------------
Config.Mileage = {
    enabled = true,
    -- vehicles seen for the first time get a random starting reading (km)
    startMin = 2000,
    startMax = 120000,
    reportInterval = 10,        -- seconds between the driver's reports
    saveInterval = 60,          -- seconds between database writes
}

-- Fuel -------------------------------------------------------------------------
-- The HUD reads Entity(vehicle).state.fuel (ox_fuel and most newer scripts),
-- then LegacyFuel's export if it is running, then the game's fuel level.
Config.LegacyFuelResource = 'LegacyFuel'

-- Engine -----------------------------------------------------------------------
Config.EngineWarning = 40       -- % engine health that turns the gauge red

-- Seatbelt -----------------------------------------------------------------------
Config.Seatbelt = {
    enabled = true,
    key = 'B',
    ejectSpeed = 45,            -- mph; unbelted occupants above this can go through the windscreen
    blockExit = true,           -- can't leave the vehicle while buckled
}

-- Vehicle classes without seatbelts (motorcycles, cycles, boats, helicopters, planes, trains)
Config.NoBeltClasses = { [8] = true, [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }
