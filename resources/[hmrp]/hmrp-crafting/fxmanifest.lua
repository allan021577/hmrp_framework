fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-crafting'
author 'HMRP'
description 'HMRP Framework - crafting (no weapons): workbenches, job benches, recycling, portable benches, crafting levels, tools and blueprints'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    '@hmrp-ui/import.lua',
    'shared/config.lua',
    'shared/recipes.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/placement.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'oxmysql',
    'hmrp-core',
    'hmrp-inventory',
    'hmrp-ui',
}
