Config = {}

Config.UseKey = true              -- prompt next to benches; press the key to open
Config.Key = 'E'
Config.UseTarget = true           -- "Use workbench" in the third eye (hmrp-target)
Config.UseDistance = 2.0          -- how close you need to be to a bench
Config.MaxQuantity = 10           -- most copies crafted in one go
Config.ReopenAfterCraft = true    -- show the bench again when crafting finishes
Config.AdminPermission = 'admin'  -- admins can pick up anyone's portable bench

-- Crafting levels. XP needed to reach each level. Recipes can need a level.
Config.Levels = { 0, 100, 300, 650, 1200, 2000, 3200, 5000, 7500, 11000 }

-- Bench types. Recipes say which bench types they're made at (shared/recipes.lua).
--   job       { cruisincraftsman = 0 } -- only these jobs can use the bench (lowest grade)
--   prop      model spawned for static stations and portable benches
--   anim      animation while crafting (dict/clip or scenario)
--   item      the item that places a portable bench of this type (optional)
Config.Benches = {
    workbench = {
        label = 'Workbench', icon = 'fas fa-screwdriver-wrench', prop = 'prop_tool_bench02',
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
        item = 'workbench',
    },
    mechanic = {
        label = 'Parts Bench', icon = 'fas fa-gears', prop = 'prop_tool_bench02',
        job = { cruisincraftsman = 0, sandyshoresmotors = 0 },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    },
    recycler = {
        label = 'Recycling Station', icon = 'fas fa-recycle', prop = 'prop_skip_08a',
        anim = { scenario = 'PROP_HUMAN_BUM_BIN' },
    },
}

-- Fixed benches on the map. prop = false uses a spot that already has furniture (no prop is spawned).
-- Check these positions in game before going live.
Config.Stations = {
    { bench = 'workbench', coords = vec4(-428.06, -1728.35, 19.78, 70.0), blip = { sprite = 566, colour = 47, label = 'Workbench' } },
    { bench = 'recycler',  coords = vec4(-422.70, -1720.60, 19.20, 160.0), blip = { sprite = 365, colour = 2, label = 'Recycling' } },
    { bench = 'workbench', coords = vec4(2340.40, 3052.10, 48.15, 270.0), blip = { sprite = 566, colour = 47, label = 'Workbench' } },
    { bench = 'mechanic',  coords = vec4(-196.90, -1318.60, 31.10, 0.0) },
    { bench = 'mechanic',  coords = vec4(-321.20, -132.90, 39.00, 250.0) },
    { bench = 'mechanic',  coords = vec4(1184.20, 2646.20, 37.80, 0.0) },     -- Sandy Shores Motors
}

-- Portable benches (placed from an item, saved in the database)
Config.Portable = {
    maxPerPlayer = 2,             -- benches one character can have placed
    public = true,                -- anyone can craft at a placed bench (only the owner can pick it up)
    placeDistance = 5.0,
}

-- Icons for items that have no image in hmrp-inventory/html/images (Font Awesome 6 names)
Config.ItemIcons = {
    scrap_metal = 'fas fa-cubes-stacked', steel = 'fas fa-bars', aluminium = 'fas fa-layer-group',
    copper_wire = 'fas fa-plug', plastic = 'fas fa-bottle-water', rubber = 'fas fa-circle-dot', glass = 'fas fa-wine-glass-empty',
    electronics = 'fas fa-microchip', cloth = 'fas fa-shirt', wood = 'fas fa-tree', toolbox = 'fas fa-toolbox',
    workbench = 'fas fa-table', blueprint_nitrous = 'fas fa-scroll', lockpick = 'fas fa-unlock-keyhole', bandage = 'fas fa-bandage',
    radio = 'fas fa-walkie-talkie', phone = 'fas fa-mobile-screen', cleaningkit = 'fas fa-spray-can-sparkles',
    repairkit = 'fas fa-kit-medical', advancedrepairkit = 'fas fa-briefcase-medical', jerrycan = 'fas fa-gas-pump',
    brake_pads = 'fas fa-compact-disc', tire = 'fas fa-circle-notch', body_panel = 'fas fa-car-side', radiator = 'fas fa-fan',
    clutch_kit = 'fas fa-gear', engine_parts = 'fas fa-gears', transmission_parts = 'fas fa-gears', axle_parts = 'fas fa-grip-lines',
    fuel_tank = 'fas fa-oil-can', nitrous_bottle = 'fas fa-fire-flame-curved',
}

Config.Categories = {
    { id = 'materials',   label = 'Materials',   icon = 'fas fa-cubes' },
    { id = 'tools',       label = 'Tools',       icon = 'fas fa-hammer' },
    { id = 'medical',     label = 'Medical',     icon = 'fas fa-kit-medical' },
    { id = 'electronics', label = 'Electronics', icon = 'fas fa-microchip' },
    { id = 'vehicle',     label = 'Vehicle',     icon = 'fas fa-car' },
    { id = 'parts',       label = 'Parts',       icon = 'fas fa-gears' },
    { id = 'recycling',   label = 'Recycling',   icon = 'fas fa-recycle' },
}
