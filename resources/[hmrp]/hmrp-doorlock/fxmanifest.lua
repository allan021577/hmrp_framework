fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-doorlock'
author 'HMRP'
description 'HMRP Framework - door locks for buildings: jobs, items, citizen IDs, keypads, lockpicking, gates, auto lock, in-game door creator'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    '@hmrp-ui/import.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/admin.lua',
}

dependencies {
    'oxmysql',
    'hmrp-core',
    'hmrp-inventory',
    'hmrp-ui',
}
