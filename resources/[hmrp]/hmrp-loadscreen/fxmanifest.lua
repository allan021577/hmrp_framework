fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-loadscreen'
description 'Hailmary RP loading screen'
author 'HMRP'
version '1.0.0'

loadscreen 'html/index.html'
loadscreen_manual_shutdown 'yes'   -- stays up until hmrp-core opens character select
loadscreen_cursor 'yes'            -- mouse works for the music and volume buttons

server_script 'server.lua'
client_script 'client.lua'

files {
    'html/index.html',
    'html/style.css',
    'html/config.js',
    'html/app.js',
    'html/logo.webp',
    'html/media/*',
    'html/media/staff/*',
}
