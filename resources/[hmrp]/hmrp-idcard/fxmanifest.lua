fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-idcard'
author 'HMRP'
description 'HMRP Framework - ID card and licences: shown on screen when used, issued at City Hall or by jobs, revocable, with a holder photo'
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
