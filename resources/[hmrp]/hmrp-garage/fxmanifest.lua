fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-garage'
author 'HMRP'
description 'HMRP Framework - public garages, impound, vehicle properties, valet delivery and vehicle locating (phone app)'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/valet.lua',
}

client_scripts {
    'client/props.lua',
    'client/main.lua',
    'client/valet.lua',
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
