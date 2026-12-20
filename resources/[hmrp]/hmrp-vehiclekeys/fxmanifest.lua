fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-vehiclekeys'
author 'HMRP'
description 'HMRP Framework - vehicle keys as inventory items, locking, engine needs keys, hotwiring, lockpicks'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
}

dependencies {
    'hmrp-core',
    'hmrp-inventory',
}
