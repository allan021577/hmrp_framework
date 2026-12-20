fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-phone'
author 'HMRP'
description 'HMRP Framework - smartphone: calls, messages, contacts, banking, services, social feed'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/db.lua',
    'server/main.lua',
    'server/messages.lua',
    'server/calls.lua',
    'server/services.lua',
    'server/feed.lua',
}

client_scripts {
    'client/main.lua',
    'client/calls.lua',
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
