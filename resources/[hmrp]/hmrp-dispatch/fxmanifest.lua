fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-dispatch'
description 'Police and EMS dispatch: crime detection, suspect descriptions, postals, alerts for other scripts'
author 'HMRP'
version '1.0.0'

shared_scripts {
    '@hmrp-core/import.lua',
    'shared/config.lua',
    'shared/colors.lua',
}
server_script 'server/main.lua'
client_scripts {
    'client/main.lua',
    'client/suspect.lua',
    'client/detect.lua',
}

ui_page 'html/index.html'
files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies { 'hmrp-core' }
