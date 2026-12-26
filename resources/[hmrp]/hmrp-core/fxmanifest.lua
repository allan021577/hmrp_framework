fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-core'
author 'HMRP'
description 'HMRP Framework - core (players, characters, jobs, economy, HUD)'
version '1.0.0'

shared_scripts {
    'shared/config.lua',
    'shared/jobs.lua',
    'shared/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/player.lua',
    'server/characters.lua',
    'server/economy.lua',
    'server/status.lua',
    'server/commands.lua',
}

client_scripts {
    'client/main.lua',
    'client/spawn.lua',
    'client/hud.lua',
    'client/commands.lua',
    'client/vehicle.lua',
}

ui_page 'html/index.html'

files {
    'import.lua',
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'oxmysql',
}
