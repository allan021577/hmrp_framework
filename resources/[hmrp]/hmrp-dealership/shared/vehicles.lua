-- Vehicles for sale. model = spawn name, category must be one of Categories.
Categories = {
    'Compacts', 'Sedans', 'SUVs', 'Coupes', 'Muscle', 'Sports Classics',
    'Sports', 'Super', 'Motorcycles', 'Off-road', 'Vans',
}

-- Spawn type for the server (motorcycles are 'bike', the rest 'automobile')
CategoryType = { Motorcycles = 'bike' }

Vehicles = {
    -- Compacts
    { model = 'panto',       label = 'Benefactor Panto',        price = 9000,    category = 'Compacts' },
    { model = 'rhapsody',    label = 'Declasse Rhapsody',       price = 10000,   category = 'Compacts' },
    { model = 'prairie',     label = 'Bollokan Prairie',        price = 12000,   category = 'Compacts' },
    { model = 'issi2',       label = 'Weeny Issi',              price = 14000,   category = 'Compacts' },
    { model = 'blista',      label = 'Dinka Blista',            price = 15000,   category = 'Compacts' },
    { model = 'brioso',      label = 'Grotti Brioso R/A',       price = 18000,   category = 'Compacts' },
    -- Sedans
    { model = 'asea',        label = 'Declasse Asea',           price = 12000,   category = 'Sedans' },
    { model = 'primo',       label = 'Albany Primo',            price = 15000,   category = 'Sedans' },
    { model = 'premier',     label = 'Declasse Premier',        price = 16000,   category = 'Sedans' },
    { model = 'stanier',     label = 'Vapid Stanier',           price = 18000,   category = 'Sedans' },
    { model = 'washington',  label = 'Albany Washington',       price = 20000,   category = 'Sedans' },
    { model = 'asterope',    label = 'Karin Asterope',          price = 22000,   category = 'Sedans' },
    { model = 'fugitive',    label = 'Cheval Fugitive',         price = 26000,   category = 'Sedans' },
    { model = 'tailgater',   label = 'Obey Tailgater',          price = 38000,   category = 'Sedans' },
    { model = 'schafter2',   label = 'Benefactor Schafter',     price = 45000,   category = 'Sedans' },
    -- SUVs
    { model = 'mesa',        label = 'Canis Mesa',              price = 30000,   category = 'SUVs' },
    { model = 'seminole',    label = 'Canis Seminole',          price = 32000,   category = 'SUVs' },
    { model = 'landstalker', label = 'Dundreary Landstalker',   price = 40000,   category = 'SUVs' },
    { model = 'cavalcade',   label = 'Albany Cavalcade',        price = 45000,   category = 'SUVs' },
    { model = 'rocoto',      label = 'Obey Rocoto',             price = 48000,   category = 'SUVs' },
    { model = 'granger',     label = 'Declasse Granger',        price = 55000,   category = 'SUVs' },
    { model = 'baller',      label = 'Gallivanter Baller',      price = 60000,   category = 'SUVs' },
    { model = 'huntley',     label = 'Enus Huntley S',          price = 65000,   category = 'SUVs' },
    { model = 'dubsta',      label = 'Benefactor Dubsta',       price = 70000,   category = 'SUVs' },
    -- Coupes
    { model = 'sentinel',    label = 'Ubermacht Sentinel',      price = 38000,   category = 'Coupes' },
    { model = 'zion',        label = 'Ubermacht Zion',          price = 42000,   category = 'Coupes' },
    { model = 'oracle',      label = 'Ubermacht Oracle',        price = 45000,   category = 'Coupes' },
    { model = 'jackal',      label = 'Ocelot Jackal',           price = 50000,   category = 'Coupes' },
    { model = 'felon',       label = 'Lampadati Felon',         price = 55000,   category = 'Coupes' },
    { model = 'f620',        label = 'Ocelot F620',             price = 70000,   category = 'Coupes' },
    { model = 'exemplar',    label = 'Dewbauchee Exemplar',     price = 75000,   category = 'Coupes' },
    -- Muscle
    { model = 'vigero',      label = 'Declasse Vigero',         price = 26000,   category = 'Muscle' },
    { model = 'blade',       label = 'Vapid Blade',             price = 28000,   category = 'Muscle' },
    { model = 'buccaneer',   label = 'Albany Buccaneer',        price = 30000,   category = 'Muscle' },
    { model = 'sabregt',     label = 'Declasse Sabre Turbo',    price = 30000,   category = 'Muscle' },
    { model = 'dukes',       label = 'Imponte Dukes',           price = 32000,   category = 'Muscle' },
    { model = 'phoenix',     label = 'Imponte Phoenix',         price = 35000,   category = 'Muscle' },
    { model = 'gauntlet',    label = 'Bravado Gauntlet',        price = 40000,   category = 'Muscle' },
    { model = 'dominator',   label = 'Vapid Dominator',         price = 60000,   category = 'Muscle' },
    -- Sports Classics
    { model = 'stinger',     label = 'Grotti Stinger',          price = 110000,  category = 'Sports Classics' },
    { model = 'btype',       label = 'Albany Roosevelt',        price = 120000,  category = 'Sports Classics' },
    { model = 'casco',       label = 'Lampadati Casco',         price = 140000,  category = 'Sports Classics' },
    { model = 'monroe',      label = 'Pegassi Monroe',          price = 160000,  category = 'Sports Classics' },
    { model = 'ztype',       label = 'Truffade Z-Type',         price = 220000,  category = 'Sports Classics' },
    -- Sports
    { model = 'futo',        label = 'Karin Futo',              price = 22000,   category = 'Sports' },
    { model = 'sultan',      label = 'Karin Sultan',            price = 35000,   category = 'Sports' },
    { model = 'buffalo',     label = 'Bravado Buffalo',         price = 45000,   category = 'Sports' },
    { model = 'elegy2',      label = 'Annis Elegy RH8',         price = 95000,   category = 'Sports' },
    { model = 'feltzer2',    label = 'Benefactor Feltzer',      price = 110000,  category = 'Sports' },
    { model = 'surano',      label = 'Benefactor Surano',       price = 115000,  category = 'Sports' },
    { model = 'banshee',     label = 'Bravado Banshee',         price = 120000,  category = 'Sports' },
    { model = 'comet2',      label = 'Pfister Comet',           price = 130000,  category = 'Sports' },
    { model = 'jester',      label = 'Dinka Jester',            price = 140000,  category = 'Sports' },
    { model = 'ninef',       label = 'Obey 9F',                 price = 140000,  category = 'Sports' },
    { model = 'massacro',    label = 'Dewbauchee Massacro',     price = 150000,  category = 'Sports' },
    { model = 'carbonizzare', label = 'Grotti Carbonizzare',    price = 160000,  category = 'Sports' },
    -- Super
    { model = 'infernus',    label = 'Pegassi Infernus',        price = 450000,  category = 'Super' },
    { model = 'turismor',    label = 'Grotti Turismo R',        price = 700000,  category = 'Super' },
    { model = 'entityxf',    label = 'Overflod Entity XF',      price = 850000,  category = 'Super' },
    { model = 'zentorno',    label = 'Pegassi Zentorno',        price = 950000,  category = 'Super' },
    { model = 'adder',       label = 'Truffade Adder',          price = 1000000, category = 'Super' },
    { model = 't20',         label = 'Progen T20',              price = 1200000, category = 'Super' },
    -- Motorcycles
    { model = 'faggio',      label = 'Pegassi Faggio',          price = 3000,    category = 'Motorcycles' },
    { model = 'sanchez',     label = 'Maibatsu Sanchez',        price = 8000,    category = 'Motorcycles' },
    { model = 'pcj',         label = 'Shitzu PCJ 600',          price = 9000,    category = 'Motorcycles' },
    { model = 'vader',       label = 'Shitzu Vader',            price = 11000,   category = 'Motorcycles' },
    { model = 'hexer',       label = 'LCC Hexer',               price = 15000,   category = 'Motorcycles' },
    { model = 'akuma',       label = 'Dinka Akuma',             price = 18000,   category = 'Motorcycles' },
    { model = 'double',      label = 'Dinka Double-T',          price = 20000,   category = 'Motorcycles' },
    { model = 'bati',        label = 'Pegassi Bati 801',        price = 22000,   category = 'Motorcycles' },
    -- Off-road
    { model = 'bfinjection', label = 'BF Injection',            price = 16000,   category = 'Off-road' },
    { model = 'bifta',       label = 'BF Bifta',                price = 22000,   category = 'Off-road' },
    { model = 'rebel2',      label = 'Karin Rebel',             price = 25000,   category = 'Off-road' },
    { model = 'sandking',    label = 'Vapid Sandking XL',       price = 50000,   category = 'Off-road' },
    -- Vans
    { model = 'minivan',     label = 'Vapid Minivan',           price = 18000,   category = 'Vans' },
    { model = 'youga',       label = 'Bravado Youga',           price = 24000,   category = 'Vans' },
    { model = 'speedo',      label = 'Vapid Speedo',            price = 28000,   category = 'Vans' },
    { model = 'burrito3',    label = 'Declasse Burrito',        price = 30000,   category = 'Vans' },
}

VehiclesByModel = {}
for _, v in ipairs(Vehicles) do VehiclesByModel[v.model] = v end
