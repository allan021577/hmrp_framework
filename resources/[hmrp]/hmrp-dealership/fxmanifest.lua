fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-dealership'
author 'HMRP'
description 'HMRP Framework - vehicle dealership: showroom, catalog with live preview, test drives, purchases'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/vehicles.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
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
}
