fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-radio'
author 'HMRP'
description 'HMRP Framework - handheld radio on top of pma-voice: channels, job-locked channels, presets, volume'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
}

server_scripts {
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
    'hmrp-core',
    'hmrp-inventory',
    'pma-voice',
}
