fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-mechanic'
author 'HMRP'
description 'HMRP Framework - mechanic job: wear and symptoms, diagnostics, part repairs, customisation (incl. pearl flip paints), parts orders, business tools, nitrous, engine swaps, tuning, stance, dyno, lifts, work orders, towing, service history'
version '2.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/business.lua',
    'shared/parts.lua',
    'shared/mods.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/customs.lua',
    'server/history.lua',
    'server/tuning.lua',
    'server/workshop.lua',
}

client_scripts {
    'client/main.lua',
    'client/condition.lua',
    'client/repair.lua',
    'client/customs.lua',
    'client/tuning.lua',
    'client/nitrous.lua',
    'client/workshop.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/part2.js',
}

dependencies {
    'oxmysql',
    'hmrp-core',
    'hmrp-inventory',
}
