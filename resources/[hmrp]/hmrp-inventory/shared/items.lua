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
    id_card = { label = 'ID Card', weight = 10, stack = false, close = true, description = 'State issued identification.' },
    vehiclekey = { label = 'Vehicle Key', weight = 50, stack = false, close = true, description = 'Keys for one vehicle. Use them nearby to lock or unlock it.' },
    lockpick = { label = 'Lockpick', weight = 150, stack = true, close = true, description = 'Opens things that are not yours.' },
    jerrycan = { label = 'Jerry Can', weight = 4000, stack = true, close = true, description = 'Spare fuel. Use it next to a vehicle.' },
    repairkit = { label = 'Repair Kit', weight = 2500, stack = true, close = true, description = 'Fixes a vehicle engine.' },

    -- Ammo -------------------------------------------------------------------
    ammo_pistol = { label = 'Pistol Ammo', weight = 15, stack = true, close = false, type = 'ammo', description = '9mm rounds.' },
    ammo_rifle = { label = 'Rifle Ammo', weight = 20, stack = true, close = false, type = 'ammo', description = '5.56mm rounds.' },

    -- Weapons ------------------------------------------------------------------
    weapon_knife = { label = 'Knife', weight = 300, stack = false, close = true, type = 'weapon', description = 'A sharp knife.' },
    weapon_bat = { label = 'Baseball Bat', weight = 1000, stack = false, close = true, type = 'weapon', description = 'Swing batter.' },
    weapon_flashlight = { label = 'Flashlight', weight = 500, stack = false, close = true, type = 'weapon', description = 'Lights things up.' },
    weapon_stungun = { label = 'Taser', weight = 700, stack = false, close = true, type = 'weapon', description = 'Non-lethal.' },
    weapon_pistol = { label = 'Pistol', weight = 1000, stack = false, close = true, type = 'weapon', ammo = 'ammo_pistol', description = 'Standard pistol.' },
    weapon_combatpistol = { label = 'Combat Pistol', weight = 1000, stack = false, close = true, type = 'weapon', ammo = 'ammo_pistol', description = 'Service pistol.' },
    weapon_carbinerifle = { label = 'Carbine Rifle', weight = 3500, stack = false, close = true, type = 'weapon', ammo = 'ammo_rifle', description = 'Service rifle.' },
}
