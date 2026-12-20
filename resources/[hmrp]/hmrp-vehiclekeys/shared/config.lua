Config = {}

-- The key item (defined in hmrp-inventory/shared/items.lua). Its metadata holds
-- the plate ({ plate = 'ABC123', vehicle = 'Karin Sultan' }), so each key fits
-- one vehicle. Keys can be handed over like any other item.
Config.Item = 'vehiclekey'

Config.LockKey = 'L'                -- toggle locks (rebindable in Settings > Key Bindings > FiveM)
Config.LockDistance = 15.0          -- metres from the vehicle the key fob works
Config.UseItemDistance = 25.0       -- using the key item in the inventory locks/unlocks its vehicle within this range

-- Without keys the engine will not start (bicycles excepted)
Config.EngineNeedsKeys = true

-- Pulling an NPC out of their car gives you temporary keys to it
Config.CarjackKeys = true

-- Hotwiring: sit in the driver seat without keys and press the key below
Config.Hotwire = {
    enabled = true,
    key = 'H',
    time = 8000,                    -- ms
    chance = 40,                    -- % to succeed
    cooldown = 5,                   -- seconds between attempts
}

-- Lockpick item: use it next to a locked vehicle
Config.Lockpick = {
    enabled = true,
    item = 'lockpick',
    time = 6000,                    -- ms
    chance = 50,                    -- % to open the doors
    breakChance = 30,               -- % the lockpick breaks on a failed try
    distance = 3.0,
}
