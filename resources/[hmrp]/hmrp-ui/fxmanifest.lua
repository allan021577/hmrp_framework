fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-ui'
author 'HMRP'
description 'HMRP Framework - UI library: notifications, progress bars and circles, radial menu, context menus, alert and input dialogs, text UI, skill checks; hides native GTA notifications'
version '1.0.0'

shared_script 'shared/config.lua'

client_scripts {
    'client/main.lua',
    'client/notify.lua',
    'client/progress.lua',
    'client/radial.lua',
    'client/context.lua',
    'client/dialog.lua',
    'client/textui.lua',
    'client/skillcheck.lua',
    'client/native.lua',
}

server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'import.lua',
    'html/index.html',
    'html/style.css',
    'html/app.js',
}
