fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'blue_peds'
author 'JustBlueDolphin'
description 'Customisable MP male & female ped presets, script exports, world ped placer, and third-party ped auto-overrides'
version '0.1.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/logic.lua',
}

client_scripts {
    'client/appearance.lua',
    'client/api.lua',
    'client/world.lua',
    'client/customizer.lua',
    'client/menu.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

-- oxmysql is server-only and loaded via @oxmysql above; never list server-only resources in dependencies.
-- illenium-appearance and ox_target are optional and detected at runtime.
dependencies {
    'ox_lib',
}
