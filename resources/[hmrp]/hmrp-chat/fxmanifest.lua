fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-chat'
author 'HMRP'
description 'HMRP Framework - roleplay chat (/me, /do, /ooc, /looc, /try, /roll, /pm, /ad, /report, /staff ...), replaces the default chat resource'
version '1.0.0'

-- Drop-in replacement for cfx-server-data's `chat`: scripts that depend on `chat`, send
-- chat:addMessage / chat:addSuggestion, or listen to chatMessage keep working.
provide 'chat'

shared_script 'shared/config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}
