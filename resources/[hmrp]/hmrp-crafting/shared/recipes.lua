-- Recipes.
--   id           unique id
--   benches      bench types it's made at (Config.Benches)
--   category     Config.Categories id
--   output       { item = count, ... } what you get (one or more items)
--   ingredients  { item = count, ... } used up
--   tools        { 'toolbox' } needed but kept
--   blueprint    item needed and kept, e.g. a blueprint you found or bought
--   time         seconds per craft
--   level        crafting level needed (default 1)
--   xp           XP for each craft
--   label / description  optional, default to the first output item's label and description
--   job          { cruisincraftsman = 1 } only these jobs see it as craftable
-- Weapons and ammo are never crafted: recipes whose output is a weapon or ammo are skipped.

Recipes = {
    ---------------------------------------------------------------- materials
    { id = 'steel', benches = { 'workbench', 'mechanic' }, category = 'materials',
      output = { steel = 1 }, ingredients = { scrap_metal = 3 }, time = 4, xp = 2 },
    { id = 'aluminium', benches = { 'workbench', 'mechanic' }, category = 'materials',
      output = { aluminium = 1 }, ingredients = { scrap_metal = 2, plastic = 1 }, time = 4, xp = 2, level = 2 },
    { id = 'copper_wire', benches = { 'workbench' }, category = 'materials',
      output = { copper_wire = 2 }, ingredients = { electronics = 1 }, time = 5, xp = 3, level = 2 },

    ---------------------------------------------------------------- tools
    { id = 'lockpick', benches = { 'workbench' }, category = 'tools',
      output = { lockpick = 1 }, ingredients = { steel = 1, plastic = 1 }, time = 6, xp = 5 },
    { id = 'toolbox', benches = { 'workbench' }, category = 'tools',
      output = { toolbox = 1 }, ingredients = { steel = 4, plastic = 2, rubber = 1 }, time = 12, xp = 15, level = 2 },
    { id = 'workbench', benches = { 'workbench' }, category = 'tools',
      output = { workbench = 1 }, ingredients = { wood = 6, steel = 4, scrap_metal = 4 }, tools = { 'toolbox' },
      time = 25, xp = 40, level = 3, description = 'A bench you can set up anywhere and craft at.' },

    ---------------------------------------------------------------- medical
    { id = 'bandage', benches = { 'workbench' }, category = 'medical',
      output = { bandage = 2 }, ingredients = { cloth = 3 }, time = 4, xp = 3 },

    ---------------------------------------------------------------- electronics
    { id = 'radio', benches = { 'workbench' }, category = 'electronics',
      output = { radio = 1 }, ingredients = { electronics = 3, plastic = 2, copper_wire = 2 }, tools = { 'toolbox' },
      time = 15, xp = 25, level = 3 },
    { id = 'phone', benches = { 'workbench' }, category = 'electronics',
      output = { phone = 1 }, ingredients = { electronics = 4, glass = 1, plastic = 2, copper_wire = 1, aluminium = 1 },
      tools = { 'toolbox' }, time = 20, xp = 35, level = 4 },

    ---------------------------------------------------------------- vehicle
    { id = 'cleaningkit', benches = { 'workbench', 'mechanic' }, category = 'vehicle',
      output = { cleaningkit = 1 }, ingredients = { cloth = 2, plastic = 1 }, time = 5, xp = 4 },
    { id = 'repairkit', benches = { 'workbench', 'mechanic' }, category = 'vehicle',
      output = { repairkit = 1 }, ingredients = { steel = 3, rubber = 2, plastic = 2 }, tools = { 'toolbox' },
      time = 14, xp = 15, level = 2 },
    { id = 'jerrycan', benches = { 'workbench' }, category = 'vehicle',
      output = { jerrycan = 1 }, ingredients = { steel = 4, rubber = 1 }, time = 10, xp = 10, level = 2 },
    { id = 'advancedrepairkit', benches = { 'workbench', 'mechanic' }, category = 'vehicle',
      output = { advancedrepairkit = 1 }, ingredients = { repairkit = 1, steel = 2, electronics = 2, aluminium = 2 },
      tools = { 'toolbox' }, time = 20, xp = 40, level = 5 },

    ---------------------------------------------------------------- mechanic parts (Parts Bench)
    { id = 'brake_pads', benches = { 'mechanic' }, category = 'parts',
      output = { brake_pads = 1 }, ingredients = { steel = 2, rubber = 1 }, time = 8, xp = 8 },
    { id = 'tire', benches = { 'mechanic' }, category = 'parts',
      output = { tire = 1 }, ingredients = { rubber = 6, steel = 1 }, time = 8, xp = 8 },
    { id = 'fuel_tank', benches = { 'mechanic' }, category = 'parts',
      output = { fuel_tank = 1 }, ingredients = { steel = 4, rubber = 1 }, time = 10, xp = 10 },
    { id = 'body_panel', benches = { 'mechanic' }, category = 'parts',
      output = { body_panel = 1 }, ingredients = { steel = 4, aluminium = 1 }, time = 12, xp = 12, level = 2 },
    { id = 'clutch_kit', benches = { 'mechanic' }, category = 'parts',
      output = { clutch_kit = 1 }, ingredients = { steel = 3, rubber = 2 }, time = 12, xp = 12, level = 2 },
    { id = 'axle_parts', benches = { 'mechanic' }, category = 'parts',
      output = { axle_parts = 1 }, ingredients = { steel = 6 }, time = 14, xp = 14, level = 2 },
    { id = 'radiator', benches = { 'mechanic' }, category = 'parts',
      output = { radiator = 1 }, ingredients = { aluminium = 3, copper_wire = 2 }, time = 14, xp = 16, level = 3 },
    { id = 'transmission_parts', benches = { 'mechanic' }, category = 'parts',
      output = { transmission_parts = 1 }, ingredients = { steel = 5, aluminium = 2 }, time = 18, xp = 20, level = 3 },
    { id = 'engine_parts', benches = { 'mechanic' }, category = 'parts',
      output = { engine_parts = 1 }, ingredients = { steel = 6, aluminium = 3, electronics = 1 }, time = 22, xp = 25, level = 4 },
    { id = 'nitrous_bottle', benches = { 'mechanic' }, category = 'parts',
      output = { nitrous_bottle = 1 }, ingredients = { aluminium = 4, steel = 2 }, blueprint = 'blueprint_nitrous',
      time = 25, xp = 40, level = 5, job = { cruisincraftsman = 1, sandyshoresmotors = 1 } },

    ---------------------------------------------------------------- recycling (Recycling Station)
    { id = 'recycle_phone', benches = { 'recycler' }, category = 'recycling', label = 'Recycle a phone',
      description = 'Strip an old phone for parts.', icon = 'fas fa-mobile-screen',
      output = { electronics = 2, glass = 1, plastic = 1 }, ingredients = { phone = 1 }, time = 6, xp = 4 },
    { id = 'recycle_radio', benches = { 'recycler' }, category = 'recycling', label = 'Recycle a radio',
      description = 'Strip an old radio for parts.', icon = 'fas fa-walkie-talkie',
      output = { electronics = 2, copper_wire = 1, plastic = 1 }, ingredients = { radio = 1 }, time = 6, xp = 4 },
    { id = 'recycle_tire', benches = { 'recycler' }, category = 'recycling', label = 'Recycle a tyre',
      description = 'Shred a worn tyre into rubber.', icon = 'fas fa-circle-notch',
      output = { rubber = 4 }, ingredients = { tire = 1 }, time = 5, xp = 3 },
    { id = 'recycle_jerrycan', benches = { 'recycler' }, category = 'recycling', label = 'Recycle a jerry can',
      description = 'Crush an empty can into scrap.', icon = 'fas fa-gas-pump',
      output = { scrap_metal = 4 }, ingredients = { jerrycan = 1 }, time = 5, xp = 3 },
    { id = 'recycle_repairkit', benches = { 'recycler' }, category = 'recycling', label = 'Recycle a repair kit',
      description = 'Take a repair kit apart.', icon = 'fas fa-kit-medical',
      output = { steel = 1, rubber = 1, plastic = 1 }, ingredients = { repairkit = 1 }, time = 6, xp = 4 },
}
