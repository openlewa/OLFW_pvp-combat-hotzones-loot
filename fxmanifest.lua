fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'pvp-combat-hotzones-loot'
author 'openlewa'
description 'Hotzone supply crates with weapons, ammo, snacks, and cash'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_script 'client.lua'
server_script 'server.lua'

dependencies {
    'ox_inventory',
    'nd-pvp-bridge',
    'pvp-zones'
}
