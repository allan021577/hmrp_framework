Config = {}

-- Dealerships. Each one sells the categories it lists (see shared/vehicles.lua).
-- Positions have not been checked on a live server: stand on each spot, use /coords and correct them.
--   ped        salesperson you talk to (target or E)
--   preview    where the catalog shows the selected vehicle (the camera backs off for big ones)
--   delivery   where bought vehicles are handed over (on the water for boats)
--   testDrive  where test drives start; you are brought back to the salesperson after
--   seconds    length of a test drive (false = no test drives at this dealership)
--   licence    optional licence the buyer needs, e.g. 'pilot_license' (nil = anyone can buy). With hmrp-idcard
--              running it must be valid (not expired or revoked); without it, carrying the item is enough.
--   display    vehicles parked in the showroom (only on your screen, frozen and locked)
Config.Dealerships = {
    pdm = {
        label = 'Premium Deluxe Motorsport',
        blip = { coords = vector3(-45.67, -1098.34, 26.42), sprite = 326, colour = 3, scale = 0.8 },
        ped = { model = `s_m_m_autoshop_02`, coords = vector4(-31.25, -1097.12, 26.27, 70.0) },
        preview = vector4(-45.67, -1098.34, 25.44, 160.0),
        camera = { distance = 6.0, height = 1.6, fov = 50.0 },
        delivery = vector4(-56.79, -1109.85, 26.43, 71.5),
        testDrive = vector4(-7.84, -1081.35, 26.67, 121.83),
        seconds = 60,
        categories = {
            'Compacts', 'Sedans', 'SUVs', 'Coupes', 'Muscle', 'Sports Classics', 'Sports',
            'Super', 'Motorcycles', 'Off-road', 'Vans', 'Cycles', 'Commercial', 'Utility',
        },
        display = {
            { model = 'sultan',     coords = vector4(-45.65, -1093.66, 25.44, 69.5) },
            { model = 'banshee',    coords = vector4(-48.27, -1101.86, 25.44, 297.5) },
            { model = 'baller',     coords = vector4(-39.60, -1096.01, 25.44, 66.5) },
            { model = 'dominator',  coords = vector4(-51.21, -1096.77, 25.44, 254.5) },
            { model = 'bati',       coords = vector4(-40.18, -1104.13, 25.44, 338.5) },
            { model = 'zentorno',   coords = vector4(-50.66, -1093.05, 25.44, 222.5) },
        },
    },

    -- Puerto del Sol marina
    marina = {
        label = 'Puerto del Sol Marine',
        blip = { coords = vector3(-729.86, -1319.13, 1.60), sprite = 410, colour = 3, scale = 0.8 },
        ped = { model = `s_m_y_baywatch_01`, coords = vector4(-729.86, -1319.13, 1.60, 230.0) },
        preview = vector4(-727.05, -1326.59, 0.00, 229.5),
        camera = { distance = 9.0, height = 3.0, fov = 50.0 },
        delivery = vector4(-727.87, -1353.10, 0.00, 137.0),
        testDrive = vector4(-722.23, -1351.98, 0.00, 135.3),
        seconds = 90,
        licence = 'boat_license',
        categories = { 'Boats' },
        display = {},
    },

    -- Los Santos International, private aviation hangar
    hangar = {
        label = 'Los Santos Aviation',
        blip = { coords = vector3(-1619.52, -3152.64, 14.00), sprite = 90, colour = 3, scale = 0.8 },
        ped = { model = `s_m_m_pilot_01`, coords = vector4(-1619.52, -3152.64, 14.00, 150.0) },
        preview = vector4(-1651.36, -3162.66, 13.99, 346.9),
        camera = { distance = 14.0, height = 4.0, fov = 50.0 },
        delivery = vector4(-1625.97, -3103.49, 13.94, 330.3),
        testDrive = vector4(-1625.97, -3103.49, 13.94, 330.3),
        seconds = 120,
        licence = 'pilot_license',
        categories = { 'Helicopters', 'Planes' },
        display = {},
    },
}

Config.DisplayDistance = 60.0       -- spawn the salesperson and showroom vehicles within this range

Config.TestDrive = {
    enabled = true,                 -- false turns test drives off everywhere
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

-- Which dealership sells each category (built from the lists above)
Config.ShopOfCategory = {}
for id, shop in pairs(Config.Dealerships) do
    shop.sells = {}
    for _, c in ipairs(shop.categories) do
        shop.sells[c] = true
        Config.ShopOfCategory[c] = id
    end
end
