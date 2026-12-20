fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-hud'
author 'HMRP'
description 'HMRP Framework - HUD: status, voice & radio, compass & street, vehicle (speed, fuel, engine, mileage, seatbelt)'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/vehicle.lua',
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
