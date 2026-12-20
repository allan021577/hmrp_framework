-- Parts that wear out. 'engine' and 'body' are the game's own engine and body
-- health; the rest live in the vehicle's 'condition' state bag (0-100).
Parts = {
    engine       = { label = 'Engine',            item = 'engine_parts',       count = 1, time = 12000, grade = 0, anim = 'hood' },
    body         = { label = 'Bodywork',          item = 'body_panel',         count = 1, time = 9000,  grade = 0, anim = 'body', perDamage = 250 },
    radiator     = { label = 'Radiator',          item = 'radiator',           count = 1, time = 8000,  grade = 0, anim = 'hood' },
    transmission = { label = 'Transmission',      item = 'transmission_parts', count = 1, time = 14000, grade = 1, anim = 'under' },
    brakes       = { label = 'Brakes',            item = 'brake_pads',         count = 1, time = 7000,  grade = 0, anim = 'wheel' },
    clutch       = { label = 'Clutch',            item = 'clutch_kit',         count = 1, time = 12000, grade = 1, anim = 'under' },
    axle         = { label = 'Axle & steering',   item = 'axle_parts',         count = 1, time = 10000, grade = 1, anim = 'under' },
    fueltank     = { label = 'Fuel tank',         item = 'fuel_tank',          count = 1, time = 9000,  grade = 0, anim = 'under' },
    tyres        = { label = 'Tyres',             item = 'tire',               count = 4, time = 8000,  grade = 0, anim = 'wheel' },
}
PartOrder = { 'engine', 'body', 'radiator', 'transmission', 'brakes', 'clutch', 'axle', 'fueltank', 'tyres' }
WearParts = { 'radiator', 'transmission', 'brakes', 'clutch', 'axle', 'fueltank', 'tyres' }

-- What mechanics can order on the shop's account (price per item)
PartsCatalog = {
    { item = 'engine_parts',       price = 900 },
    { item = 'body_panel',         price = 250 },
    { item = 'radiator',           price = 400 },
    { item = 'transmission_parts', price = 1100 },
    { item = 'brake_pads',         price = 300 },
    { item = 'clutch_kit',         price = 700 },
    { item = 'axle_parts',         price = 600 },
    { item = 'fuel_tank',          price = 450 },
    { item = 'tire',               price = 150 },
    { item = 'repairkit',          price = 350 },
    { item = 'advancedrepairkit',  price = 1200 },
    { item = 'cleaningkit',        price = 60 },
    { item = 'nitrous_kit',        price = 6000 },
    { item = 'nitrous_bottle',     price = 900 },
    { item = 'tuning_laptop',      price = 2500 },
}
