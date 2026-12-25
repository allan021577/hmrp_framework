fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-postals'
author 'HMRP'
description 'HMRP Framework - postal codes: nearest postal, /postal waypoints and a full postal map'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/postals.lua',
    'shared/lookup.lua',
}

client_script 'client/main.lua'
server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/map.jpg',
    'html/postals.json',
    'html/streets.json',
}

dependency 'hmrp-core'
