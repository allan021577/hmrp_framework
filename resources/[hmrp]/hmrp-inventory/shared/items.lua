-- Item definitions
--   label        display name
--   weight       grams per unit
--   stack        true = stacks in one slot, false = unique (one per slot)
--   close        close the inventory when used
--   description  tooltip text
--   type         'item' (default), 'weapon', 'ammo'
--   consume      { hunger = n, thirst = n, health = n, anim = 'eat'|'drink'|'bandage', time = ms }
--   ammo         (weapons) ammo item name
-- Item images: html/images/<name>.png (a label placeholder is shown when missing)

Items = {
    -- Food & drink ---------------------------------------------------------
    water = { label = 'Water Bottle', weight = 500, stack = true, close = true, description = 'Fresh bottled water.', consume = { thirst = 35, anim = 'drink', time = 3000 } },
    cola = { label = 'eCola', weight = 350, stack = true, close = true, description = 'Delicious, sugary, carbonated.', consume = { thirst = 25, hunger = 5, anim = 'drink', time = 3000 } },
    coffee = { label = 'Coffee', weight = 300, stack = true, close = true, description = 'Hot bean juice.', consume = { thirst = 20, anim = 'drink', time = 3000 } },
    sandwich = { label = 'Sandwich', weight = 250, stack = true, close = true, description = 'A simple ham sandwich.', consume = { hunger = 35, anim = 'eat', time = 4000 } },
    burger = { label = 'Burger', weight = 350, stack = true, close = true, description = 'A juicy burger.', consume = { hunger = 50, anim = 'eat', time = 5000 } },

    -- Medical ----------------------------------------------------------------
    bandage = { label = 'Bandage', weight = 100, stack = true, close = true, description = 'Stops the bleeding.', consume = { health = 25, anim = 'bandage', time = 4000 } },

    -- Utility ----------------------------------------------------------------
    phone = { label = 'Phone', weight = 200, stack = false, close = true, description = 'A smartphone.' },
    radio = { label = 'Radio', weight = 400, stack = false, close = true, description = 'Handheld radio.' },
    bank_card = { label = 'Bank Card', weight = 10, stack = false, close = true, description = 'Debit card for ATMs. Keep your PIN secret.' },
    id_card = { label = 'ID Card', weight = 10, stack = false, close = true, description = 'State issued identification. Use it to show it to people nearby.' },

    -- Licences (hmrp-idcard): use one to show it to people nearby ------------
    driver_license = { label = "Driver's License", weight = 10, stack = false, close = true, description = 'Lets you drive on public roads.' },
    weapon_license = { label = 'Weapon License', weight = 10, stack = false, close = true, description = 'Permit to own and carry a firearm.' },
    sams_license = { label = 'SAMS License', weight = 10, stack = false, close = true, description = 'San Andreas Medical Services credentials.' },
    sasp_license = { label = 'SASP License', weight = 10, stack = false, close = true, description = 'San Andreas State Police credentials.' },
    pilot_license = { label = 'Pilot License', weight = 10, stack = false, close = true, description = 'Lets you fly helicopters and planes.' },
    boat_license = { label = 'Boat License', weight = 10, stack = false, close = true, description = 'Lets you operate a boat.' },
    hunting_license = { label = 'Hunting License', weight = 10, stack = false, close = true, description = 'Permit to hunt game in season.' },
    fishing_license = { label = 'Fishing License', weight = 10, stack = false, close = true, description = 'Permit to fish in San Andreas waters.' },
    vehiclekey = { label = 'Vehicle Key', weight = 50, stack = false, close = true, description = 'Keys for one vehicle. Use them nearby to lock or unlock it.' },
    lockpick = { label = 'Lockpick', weight = 150, stack = true, close = true, description = 'Opens things that are not yours.' },
    police_keycard = { label = 'Police Keycard', weight = 20, stack = false, close = true, description = 'Opens secure doors at police stations.' },
    jerrycan = { label = 'Jerry Can', weight = 4000, stack = true, close = true, description = 'Spare fuel. Use it next to a vehicle.' },
    repairkit = { label = 'Repair Kit', weight = 2500, stack = true, close = true, description = 'Patches an engine up enough to reach a mechanic.' },
    advancedrepairkit = { label = 'Advanced Repair Kit', weight = 4000, stack = true, close = true, description = 'Mechanics only: fully repairs engine and bodywork.' },
    cleaningkit = { label = 'Cleaning Kit', weight = 500, stack = true, close = true, description = 'Washes a vehicle.' },

    -- Vehicle parts (hmrp-mechanic) ------------------------------------------
    engine_parts = { label = 'Engine Parts', weight = 3000, stack = true, close = true, description = 'Rebuilds a damaged engine.' },
    body_panel = { label = 'Body Panel', weight = 2000, stack = true, close = true, description = 'Bodywork repairs. Bad damage takes several.' },
    radiator = { label = 'Radiator', weight = 2500, stack = true, close = true, description = 'Stops an engine overheating.' },
    transmission_parts = { label = 'Transmission Parts', weight = 3500, stack = true, close = true, description = 'Fixes a slipping gearbox.' },
    brake_pads = { label = 'Brake Pads', weight = 800, stack = true, close = true, description = 'Brake pads and discs.' },
    clutch_kit = { label = 'Clutch Kit', weight = 2000, stack = true, close = true, description = 'A new clutch.' },
    axle_parts = { label = 'Axle Parts', weight = 3000, stack = true, close = true, description = 'Axle and steering components.' },
    fuel_tank = { label = 'Fuel Tank', weight = 3000, stack = true, close = true, description = 'Replaces a leaking tank.' },
    tire = { label = 'Tyre', weight = 1500, stack = true, close = true, description = 'One tyre. A full set takes four.' },
    nitrous_kit = { label = 'Nitrous Kit', weight = 6000, stack = true, close = true, description = 'Fitted by a mechanic in a shop bay. Comes with a full bottle.' },
    nitrous_bottle = { label = 'Nitrous Bottle', weight = 3000, stack = true, close = true, description = 'Refills the nitrous on a vehicle that has a kit fitted.' },
    tuning_laptop = { label = 'Tuning Laptop', weight = 2000, stack = false, close = true, description = 'Mechanics: engine swaps, tune, stance, nitrous and the dyno.' },

    -- Crafting (hmrp-crafting) -------------------------------------------------
    scrap_metal = { label = 'Scrap Metal', weight = 250, stack = true, close = false, description = 'Bits of metal. Melt it down into steel at a workbench.' },
    steel = { label = 'Steel Bar', weight = 500, stack = true, close = false, description = 'Refined steel for crafting.' },
    aluminium = { label = 'Aluminium', weight = 300, stack = true, close = false, description = 'Light metal for parts and electronics.' },
    copper_wire = { label = 'Copper Wire', weight = 100, stack = true, close = false, description = 'A coil of wire.' },
    plastic = { label = 'Plastic', weight = 100, stack = true, close = false, description = 'Moulded plastic pieces.' },
    rubber = { label = 'Rubber', weight = 200, stack = true, close = false, description = 'Used for seals, grips and tyres.' },
    glass = { label = 'Glass', weight = 200, stack = true, close = false, description = 'A clean sheet of glass.' },
    electronics = { label = 'Electronics', weight = 100, stack = true, close = false, description = 'Circuit boards and chips.' },
    cloth = { label = 'Cloth', weight = 50, stack = true, close = false, description = 'Clean fabric.' },
    wood = { label = 'Wood Plank', weight = 400, stack = true, close = false, description = 'A sturdy plank.' },
    toolbox = { label = 'Toolbox', weight = 2000, stack = false, close = true, description = 'Needed for harder crafting recipes. Not used up.' },
    workbench = { label = 'Portable Workbench', weight = 15000, stack = false, close = true, description = 'Use it to set up a workbench where you stand.' },
    blueprint_nitrous = { label = 'Blueprint: Nitrous Bottle', weight = 10, stack = false, close = false, description = 'Lets a mechanic make nitrous bottles at a Parts Bench.' },

    -- Ammo -------------------------------------------------------------------
    ammo_pistol = { label = 'Pistol Ammo', weight = 15, stack = true, close = false, type = 'ammo', description = 'One full magazine for a pistol, whatever its size.' },
    ammo_rifle = { label = 'Rifle Ammo', weight = 20, stack = true, close = false, type = 'ammo', description = 'One full magazine for a rifle, whatever its size.' },

    -- Weapons ------------------------------------------------------------------
    weapon_knife = { label = 'Knife', weight = 300, stack = false, close = true, type = 'weapon', description = 'A sharp knife.' },
    weapon_bat = { label = 'Baseball Bat', weight = 1000, stack = false, close = true, type = 'weapon', description = 'Swing batter.' },
    weapon_flashlight = { label = 'Flashlight', weight = 500, stack = false, close = true, type = 'weapon', description = 'Lights things up.' },
    weapon_stungun = { label = 'Taser', weight = 700, stack = false, close = true, type = 'weapon', description = 'Non-lethal.' },
    weapon_pistol = { label = 'Pistol', weight = 1000, stack = false, close = true, type = 'weapon', ammo = 'ammo_pistol', description = 'Standard pistol.' },
    weapon_combatpistol = { label = 'Combat Pistol', weight = 1000, stack = false, close = true, type = 'weapon', ammo = 'ammo_pistol', description = 'Service pistol.' },
    weapon_carbinerifle = { label = 'Carbine Rifle', weight = 3500, stack = false, close = true, type = 'weapon', ammo = 'ammo_rifle', description = 'Service rifle.' },
}
