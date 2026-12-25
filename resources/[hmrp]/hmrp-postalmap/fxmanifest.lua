fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hmrp-postalmap'
author 'HMRP'
description 'HMRP Framework - postal map on the pause menu map and the minimap (HMRP postal codes, same as hmrp-postals)'
version '1.0.0'

-- stream/ replaces the game map textures (minimap_*.ytd) and blanks the vector minimap tiles (minimap_*.ydd)
-- so the radar draws the textures too. Stop this resource to get the original GTA map back.
client_script 'client.lua'
