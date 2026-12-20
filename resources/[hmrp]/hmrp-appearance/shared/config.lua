Config = {}

Config.Debug = false

-- Prices (cash first, then bank). Creation and saved outfits are free.
Config.Prices = {
    clothing = 100,
    barber = 50,
}

Config.MaxOutfits = 20

Config.ClothingStores = {
    vector3(72.3, -1399.1, 29.4),
    vector3(-708.71, -152.13, 37.4),
    vector3(-165.15, -302.49, 39.7),
    vector3(428.7, -800.1, 29.5),
    vector3(-829.4, -1073.7, 11.3),
    vector3(-1449.16, -238.35, 49.8),
    vector3(11.6, 6514.2, 31.9),
    vector3(123.6, -219.4, 54.6),
    vector3(1696.3, 4829.3, 42.1),
    vector3(618.1, 2759.6, 42.1),
    vector3(1190.6, 2713.4, 38.2),
    vector3(-1193.4, -772.3, 17.3),
    vector3(-3172.5, 1048.1, 20.9),
    vector3(-1108.4, 2708.9, 19.1),
}

Config.BarberShops = {
    vector3(-814.3, -183.8, 37.6),
    vector3(136.8, -1708.4, 29.3),
    vector3(-1282.6, -1116.8, 7.0),
    vector3(1931.5, 3729.7, 32.8),
    vector3(1212.8, -472.9, 66.2),
    vector3(-32.9, -152.3, 57.1),
    vector3(-278.1, 6228.5, 31.7),
}

Config.StoreRadius = 3.0
Config.Blips = {
    clothing = { sprite = 73, colour = 47, label = 'Clothing Store' },
    barber = { sprite = 71, colour = 51, label = 'Barber Shop' },
}
