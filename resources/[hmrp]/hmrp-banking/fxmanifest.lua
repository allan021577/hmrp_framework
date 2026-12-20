fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-banking'
author 'HMRP'
description 'HMRP Framework - banking: accounts, savings, shared accounts, cards & ATMs, transfers, invoices'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/db.lua',
    'server/accounts.lua',
    'server/main.lua',
    'server/cards.lua',
    'server/invoices.lua',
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
}
