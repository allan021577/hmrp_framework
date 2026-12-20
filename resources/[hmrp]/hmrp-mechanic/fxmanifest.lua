fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-mechanic'
author 'HMRP'
description 'HMRP Framework - mechanic job: wear and symptoms, diagnostics, part repairs, customisation (incl. chameleon paint), parts orders, business tools'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/parts.lua',
    'shared/mods.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/customs.lua',
}

client_scripts {
    'client/main.lua',
    'client/condition.lua',
    'client/repair.lua',
    'client/customs.lua',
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
}
