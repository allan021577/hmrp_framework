fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-appearance'
author 'HMRP'
description 'HMRP Framework - character creator, clothing stores, barbers and outfits'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/skin.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    'client/apply.lua',
    'client/editor.lua',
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
