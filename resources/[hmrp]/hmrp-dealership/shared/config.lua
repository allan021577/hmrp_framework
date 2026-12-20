Config = {}

-- Premium Deluxe Motorsport (Pillbox Hill). Check these in-game and adjust.
Config.Dealership = {
    label = 'Premium Deluxe Motorsport',
    blip = { coords = vector3(-45.67, -1098.34, 26.42), sprite = 326, colour = 3, scale = 0.8 },

    -- salesperson you talk to (target or E)
    ped = { model = `s_m_m_autoshop_02`, coords = vector4(-31.25, -1097.12, 26.27, 70.0) },

    -- where the catalog shows the selected vehicle, and the camera around it
    preview = vector4(-45.67, -1098.34, 25.44, 160.0),
    camera = { distance = 6.0, height = 1.6, fov = 50.0 },

    -- where bought vehicles are delivered
    delivery = vector4(-56.79, -1109.85, 26.43, 71.5),

    -- test drives start here and you are brought back to the salesperson after
    testDrive = vector4(-7.84, -1081.35, 26.67, 121.83),
}

-- Vehicles parked in the showroom (only on your screen, frozen and locked)
Config.Display = {
    { model = 'sultan',     coords = vector4(-45.65, -1093.66, 25.44, 69.5) },
    { model = 'banshee',    coords = vector4(-48.27, -1101.86, 25.44, 297.5) },
    { model = 'baller',     coords = vector4(-39.60, -1096.01, 25.44, 66.5) },
    { model = 'dominator',  coords = vector4(-51.21, -1096.77, 25.44, 254.5) },
    { model = 'bati',       coords = vector4(-40.18, -1104.13, 25.44, 338.5) },
    { model = 'zentorno',   coords = vector4(-50.66, -1093.05, 25.44, 222.5) },
}
Config.DisplayDistance = 60.0       -- spawn the display vehicles within this range

Config.TestDrive = {
    enabled = true,
    time = 60,                      -- seconds
    exitGrace = 8,                  -- seconds out of the vehicle before the test ends
}

Config.Payment = { cash = true, bank = true }

-- Colours offered in the catalog (GTA colour IDs; the swatch is only a guide)
Config.Colors = {
    { id = 0,   name = 'Black',        hex = '#0d0d0f' },
    { id = 111, name = 'White',        hex = '#f2f2f0' },
    { id = 4,   name = 'Silver',       hex = '#b8bcc0' },
    { id = 5,   name = 'Blue Silver',  hex = '#8f9aa5' },
    { id = 1,   name = 'Graphite',     hex = '#2b2d30' },
    { id = 27,  name = 'Red',          hex = '#b01c22' },
    { id = 35,  name = 'Candy Red',    hex = '#8c0a14' },
    { id = 38,  name = 'Orange',       hex = '#e86a10' },
    { id = 89,  name = 'Race Yellow',  hex = '#f2c919' },
    { id = 49,  name = 'Dark Green',   hex = '#1d3a26' },
    { id = 53,  name = 'Green',        hex = '#2f8a3c' },
    { id = 62,  name = 'Dark Blue',    hex = '#1a2a52' },
    { id = 64,  name = 'Blue',         hex = '#2552a8' },
    { id = 70,  name = 'Ultra Blue',   hex = '#1f6fe0' },
    { id = 145, name = 'Purple',       hex = '#6b2fa8' },
    { id = 135, name = 'Hot Pink',     hex = '#e0408a' },
}

-- Plates: 8 characters from this pattern. 9 = digit, A = letter, anything else as is
Config.PlatePattern = '99AAA999'
