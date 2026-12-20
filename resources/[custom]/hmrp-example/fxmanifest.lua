fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-example'
description 'Template showing how to build custom scripts on HMRP (copy & rename me)'
version '1.0.0'

shared_script '@hmrp-core/import.lua'   -- gives you the global HMRP object

server_scripts {
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
}

dependencies {
    'hmrp-core',
    'hmrp-inventory',
    'hmrp-target',
}
