fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-inventory'
author 'HMRP'
description 'HMRP Framework - slot & weight based inventory, shops, stashes, drops, weapons'
version '1.0.0'

shared_scripts {
    'shared/config.lua',
    'shared/items.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/actions.lua',
    'server/usable.lua',
}

client_scripts {
    'client/main.lua',
    'client/weapons.lua',
    'client/interactions.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/images/*.png',
}

dependencies {
    'oxmysql',
    'hmrp-core',
}
