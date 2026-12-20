-- Customisation data shared by the menu (client) and the price check (server).

Prices = {
    performance = {
        [11] = { 4000, 9000, 16000, 26000 },            -- engine
        [12] = { 2500, 5500, 9000 },                    -- brakes
        [13] = { 3500, 8000, 13000 },                   -- transmission
        [15] = { 2000, 4000, 7000, 11000 },             -- suspension
        [16] = { 3000, 7000, 12000, 18000, 26000 },     -- armour
    },
    turbo = 15000,
    body = 600, bodyStep = 120, bodyStock = 150,        -- body parts: body + index * step
    horn = 400, rims = 900, livery = 1200,
    paint = { metallic = 600, matte = 900, metals = 1400, chameleon = 6500, custom = 1600 },
    pearl = 900, wheelColor = 400, interior = 500,
    customTires = 600, tyreSmoke = 1500, bulletproof = 3500, drift = 2500,
    xenon = 1200, xenonColor = 400, neonSide = 600, neonColor = 400,
    tint = 500, plate = 300, extra = 200,
}

PerformanceMods = {
    { type = 11, label = 'Engine' },
    { type = 12, label = 'Brakes' },
    { type = 13, label = 'Transmission' },
    { type = 15, label = 'Suspension' },
    { type = 16, label = 'Armour' },
}

BodyMods = {
    { 0, 'Spoiler' }, { 1, 'Front Bumper' }, { 2, 'Rear Bumper' }, { 3, 'Side Skirts' }, { 4, 'Exhaust' },
    { 5, 'Roll Cage' }, { 6, 'Grille' }, { 7, 'Hood' }, { 8, 'Left Fender' }, { 9, 'Right Fender' },
    { 10, 'Roof' }, { 25, 'Plate Holder' }, { 26, 'Vanity Plate' }, { 27, 'Trim' }, { 28, 'Ornaments' },
    { 29, 'Dashboard' }, { 30, 'Dials' }, { 31, 'Door Speakers' }, { 32, 'Seats' }, { 33, 'Steering Wheel' },
    { 34, 'Shift Lever' }, { 35, 'Plaques' }, { 36, 'Speakers' }, { 37, 'Trunk' }, { 38, 'Hydraulics' },
    { 39, 'Engine Block' }, { 40, 'Air Filter' }, { 41, 'Struts' }, { 42, 'Arch Covers' }, { 43, 'Aerials' },
    { 44, 'Trim B' }, { 45, 'Fuel Tank' }, { 46, 'Windows' }, { 48, 'Livery Kit' },
}

WheelTypes = {
    { 0, 'Sport' }, { 1, 'Muscle' }, { 2, 'Lowrider' }, { 3, 'SUV' }, { 4, 'Offroad' }, { 5, 'Tuner' },
    { 7, 'High End' }, { 8, "Benny's Original" }, { 9, "Benny's Bespoke" }, { 10, 'Open Wheel' },
    { 11, 'Street' }, { 12, 'Track' }, { 6, 'Bike' },
}

WindowTints = { { 0, 'None' }, { 4, 'Stock' }, { 5, 'Limo' }, { 3, 'Light Smoke' }, { 2, 'Dark Smoke' }, { 1, 'Pure Black' }, { 6, 'Green' } }
PlateStyles = { { 0, 'Blue on White 1' }, { 3, 'Blue on White 2' }, { 4, 'Blue on White 3' }, { 2, 'Yellow on Blue' }, { 1, 'Yellow on Black' }, { 5, 'North Yankton' } }
XenonColors = {
    { 255, 'Stock', '#dfe9ff' }, { 0, 'White', '#ffffff' }, { 1, 'Blue', '#2f6bff' }, { 2, 'Electric Blue', '#00b3ff' },
    { 3, 'Mint Green', '#5cffb0' }, { 4, 'Lime Green', '#7dff2a' }, { 5, 'Yellow', '#ffe82a' }, { 6, 'Golden Shower', '#ffc12a' },
    { 7, 'Orange', '#ff8a1f' }, { 8, 'Red', '#ff2a2a' }, { 9, 'Pony Pink', '#ff7ac8' }, { 10, 'Hot Pink', '#ff2aa8' },
    { 11, 'Purple', '#a02aff' }, { 12, 'Blacklight', '#5a2aff' },
}

-- Paint: GTA colour IDs. hex is only for the swatch in the menu.
Paints = {
    metallic = {
        { 0, 'Black', '#0d1116' }, { 147, 'Carbon Black', '#11141a' }, { 1, 'Graphite', '#1c1d21' }, { 11, 'Anthracite Grey', '#1d2129' },
        { 2, 'Black Steel', '#32383d' }, { 3, 'Dark Silver', '#454b4f' }, { 4, 'Silver', '#999da0' }, { 5, 'Blue Silver', '#c2c4c6' },
        { 6, 'Steel Grey', '#979a97' }, { 7, 'Shadow Silver', '#637380' }, { 8, 'Stone Silver', '#63625c' }, { 9, 'Midnight Silver', '#3c3f47' },
        { 10, 'Gun Metal', '#444e54' }, { 111, 'Ice White', '#f0f0f0' }, { 112, 'Frost White', '#b3b9c9' }, { 107, 'Cream', '#dfd5b2' },
        { 27, 'Red', '#c00e1a' }, { 28, 'Torino Red', '#da1918' }, { 29, 'Formula Red', '#b6111b' }, { 150, 'Lava Red', '#bc1917' },
        { 30, 'Blaze Red', '#a51e23' }, { 31, 'Graceful Red', '#7b1a22' }, { 32, 'Garnet Red', '#8e1b1f' }, { 33, 'Desert Red', '#6f1818' },
        { 34, 'Cabernet Red', '#49111d' }, { 35, 'Candy Red', '#b60f25' }, { 143, 'Wine Red', '#2a0d14' }, { 36, 'Sunrise Orange', '#d44a17' },
        { 38, 'Orange', '#f78616' }, { 138, 'Bright Orange', '#f6ae20' }, { 37, 'Classic Gold', '#c2944f' }, { 90, 'Bronze', '#916532' },
        { 88, 'Taxi Yellow', '#ffcf20' }, { 89, 'Race Yellow', '#fbe212' }, { 91, 'Yellow Bird', '#e0e13d' }, { 92, 'Lime', '#98d223' },
        { 49, 'Dark Green', '#132428' }, { 50, 'Racing Green', '#122e2b' }, { 51, 'Sea Green', '#12383c' }, { 52, 'Olive Green', '#31423f' },
        { 53, 'Green', '#155c2d' }, { 54, 'Gasoline Blue Green', '#1b6770' }, { 141, 'Midnight Blue', '#0a0c17' }, { 61, 'Galaxy Blue', '#222e46' },
        { 62, 'Dark Blue', '#233155' }, { 63, 'Saxony Blue', '#304c7e' }, { 64, 'Blue', '#47578f' }, { 65, 'Mariner Blue', '#637ba7' },
        { 66, 'Harbor Blue', '#394762' }, { 67, 'Diamond Blue', '#d6e7f1' }, { 68, 'Surf Blue', '#76afbe' }, { 69, 'Nautical Blue', '#345e72' },
        { 70, 'Bright Blue', '#0b9cf1' }, { 73, 'Ultra Blue', '#2354a1' }, { 74, 'Light Blue', '#6ea3c6' }, { 71, 'Purple Blue', '#2f2d52' },
        { 72, 'Spinnaker Blue', '#282c4d' }, { 142, 'Midnight Purple', '#1a1230' }, { 145, 'Bright Purple', '#621276' }, { 135, 'Hot Pink', '#f21f99' },
        { 137, 'Pfister Pink', '#df5891' }, { 136, 'Salmon Pink', '#fdd6cd' }, { 94, 'Feltzer Brown', '#9b8c78' }, { 95, 'Creek Brown', '#503218' },
        { 96, 'Chocolate Brown', '#473f2b' }, { 98, 'Saddle Brown', '#653f23' }, { 99, 'Straw Brown', '#775c3e' }, { 100, 'Moss Brown', '#ac9975' },
        { 104, 'Sienna Brown', '#46231a' }, { 105, 'Sandy Brown', '#752b19' }, { 106, 'Bleached Brown', '#bfae7b' }, { 103, 'Beechwood', '#a4965f' },
    },
    matte = {
        { 12, 'Matte Black', '#13181f' }, { 13, 'Matte Grey', '#26282a' }, { 14, 'Matte Light Grey', '#515554' }, { 131, 'Matte White', '#fcf9f1' },
        { 39, 'Matte Red', '#cf1f21' }, { 40, 'Matte Dark Red', '#732021' }, { 41, 'Matte Orange', '#f27d20' }, { 42, 'Matte Yellow', '#ffc91f' },
        { 55, 'Matte Lime Green', '#66b81f' }, { 128, 'Matte Green', '#4e6443' }, { 151, 'Matte Forest Green', '#2d362a' }, { 155, 'Matte Foliage Green', '#5a6352' },
        { 152, 'Matte Olive Drab', '#696748' }, { 82, 'Matte Dark Blue', '#1f2852' }, { 83, 'Matte Blue', '#253aa7' }, { 84, 'Matte Midnight Blue', '#1c3551' },
        { 148, 'Matte Purple', '#6b1f7b' }, { 149, 'Matte Dark Purple', '#1e1d22' }, { 129, 'Matte Brown', '#bcac8f' }, { 153, 'Matte Desert Brown', '#7a6c55' },
        { 154, 'Matte Desert Tan', '#c3b492' },
    },
    metals = {
        { 120, 'Chrome', '#c9d3e6' }, { 117, 'Brushed Steel', '#6a747c' }, { 118, 'Brushed Black Steel', '#354158' },
        { 119, 'Brushed Aluminium', '#9ba0a8' }, { 158, 'Pure Gold', '#c9a24b' }, { 159, 'Brushed Gold', '#a8894f' },
    },
    -- Chameleon (colour-shifting) paints. Game build 2699 or newer (server.cfg enforces 3258).
    -- Not every vehicle shows them: some models have no paint ramp and look plain.
    chameleon = {
        { 161, 'Anodized Red' }, { 162, 'Anodized Wine' }, { 163, 'Anodized Purple' }, { 164, 'Anodized Blue' },
        { 165, 'Anodized Green' }, { 166, 'Anodized Lime' }, { 167, 'Anodized Copper' }, { 168, 'Anodized Bronze' },
        { 169, 'Anodized Champagne' }, { 170, 'Anodized Gold' },
        { 171, 'Green/Blue Flip' }, { 172, 'Green/Red Flip' }, { 173, 'Green/Brown Flip' }, { 174, 'Green/Turquoise Flip' },
        { 175, 'Green/Purple Flip' }, { 176, 'Teal/Purple Flip' }, { 177, 'Turquoise/Red Flip' }, { 178, 'Turquoise/Purple Flip' },
        { 179, 'Cyan/Purple Flip' }, { 180, 'Blue/Pink Flip' }, { 181, 'Blue/Green Flip' }, { 182, 'Purple/Red Flip' },
        { 183, 'Purple/Green Flip' }, { 184, 'Magenta/Green Flip' }, { 185, 'Magenta/Yellow Flip' }, { 186, 'Burgundy/Green Flip' },
        { 187, 'Magenta/Cyan Flip' }, { 188, 'Copper/Purple Flip' }, { 189, 'Magenta/Orange Flip' }, { 190, 'Red/Orange Flip' },
        { 191, 'Orange/Purple Flip' }, { 192, 'Orange/Blue Flip' }, { 193, 'White/Purple Flip' }, { 194, 'Red/Rainbow Flip' },
        { 195, 'Blue/Rainbow Flip' },
        { 196, 'Dark Green Pearl' }, { 197, 'Dark Teal Pearl' }, { 198, 'Dark Blue Pearl' }, { 199, 'Dark Purple Pearl' },
        { 200, 'Oil Slick Pearl' }, { 201, 'Light Green Pearl' }, { 202, 'Light Blue Pearl' }, { 203, 'Light Purple Pearl' },
        { 204, 'Light Pink Pearl' }, { 205, 'Off White Pearl' }, { 206, 'Cute Pink Pearl' }, { 207, 'Baby Yellow Pearl' },
        { 208, 'Baby Green Pearl' }, { 209, 'Baby Blue Pearl' }, { 210, 'Cream Pearl' },
        { 211, 'White Prismatic' }, { 212, 'Graphite Prismatic' }, { 213, 'Blue Prismatic' }, { 214, 'Purple Prismatic' },
        { 215, 'Hot Pink Prismatic' }, { 216, 'Red Prismatic' }, { 217, 'Green Prismatic' }, { 218, 'Black Prismatic' },
        { 219, 'Oil Spill Prismatic' }, { 220, 'Rainbow Prismatic' }, { 221, 'Black Holographic' }, { 222, 'White Holographic' },
        { 223, 'Monochrome' }, { 224, 'Night & Day' }, { 225, 'The Verlierer' }, { 226, 'Sprunk Extreme' },
        { 227, 'Vice City' }, { 228, 'Synthwave Nights' }, { 229, 'Four Seasons' }, { 230, 'Maisonette 9 Throwback' },
        { 231, 'Bubblegum' }, { 232, 'Full Rainbow' }, { 233, 'Sunsets' }, { 234, 'The Seven' },
        { 235, 'Kamen Rider' }, { 236, 'Chromatic Aberration' }, { 237, "It's Christmas" }, { 238, 'Temperature' },
    },
}

-- Which paint group an ID belongs to (for pricing)
PaintGroup = {}
for group, list in pairs(Paints) do
    for _, p in ipairs(list) do PaintGroup[p[1]] = group end
end

local function isPerformance(t) return Prices.performance[t] ~= nil end

--- Price of one change. key/value as built by the menu; class = vehicle class.
function PriceOf(key, value, class)
    local base = 0
    local t = tonumber(tostring(key):match('^mod:(%d+)$'))
    if t then
        value = tonumber(value) or -1
        if isPerformance(t) then
            base = value >= 0 and (Prices.performance[t][value + 1] or Prices.performance[t][#Prices.performance[t]]) or 0
        elseif t == 14 then base = Prices.horn
        elseif t == 23 or t == 24 then base = Prices.rims
        elseif t == 48 then base = Prices.livery
        else base = value < 0 and Prices.bodyStock or (Prices.body + value * Prices.bodyStep) end
    elseif key == 'turbo' then base = value and Prices.turbo or 0
    elseif key == 'paint:primary' or key == 'paint:secondary' then
        local kind = type(value) == 'table' and value.kind or 'metallic'
        base = Prices.paint[kind] or Prices.paint.metallic
    elseif key == 'pearl' then base = Prices.pearl
    elseif key == 'wheelColor' then base = Prices.wheelColor
    elseif key == 'interior' or key == 'dashboard' then base = Prices.interior
    elseif key == 'wheelType' then base = 0
    elseif key == 'customTires' then base = value and Prices.customTires or 0
    elseif key == 'tyreSmoke' then base = Prices.tyreSmoke
    elseif key == 'bulletproof' then base = value and Prices.bulletproof or 0
    elseif key == 'drift' then base = value and Prices.drift or 0
    elseif key == 'xenon' then base = value and Prices.xenon or 0
    elseif key == 'xenonColor' then base = Prices.xenonColor
    elseif key == 'neon' then
        local n = 0
        if type(value) == 'table' then for i = 1, 4 do if value[i] then n = n + 1 end end end
        base = n * Prices.neonSide
    elseif key == 'neonColor' then base = Prices.neonColor
    elseif key == 'tint' then base = Prices.tint
    elseif key == 'plate' then base = Prices.plate
    elseif key == 'livery' then base = Prices.livery
    elseif tostring(key):match('^extra:%d+$') then base = Prices.extra
    end
    return math.floor(base * (Config.ClassMultiplier[class] or 1.0))
end

--- Does this change need the performance grade?
function IsPerformanceChange(key)
    local t = tonumber(tostring(key):match('^mod:(%d+)$'))
    return key == 'turbo' or (t and isPerformance(t)) or false
end

function CartTotal(cart, class)
    local total = 0
    for key, value in pairs(cart or {}) do total = total + PriceOf(key, value, class) end
    return total
end
