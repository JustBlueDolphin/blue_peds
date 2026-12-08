Config = {
    -- Command to open the in-game ped studio menu.
    Command = 'peds',

    -- ACE permission required to open /peds and create/edit/delete presets, world peds, and overrides.
    -- On Blue Box, blue_admin grants 'group.admin' to online admins.
    AdminAce = 'group.admin',

    -- Check GitHub Releases on server startup via ox_lib's lib.versionCheck.
    VersionCheck = true,

    -- Default streaming distance (meters) for world-placed peds and registerPoint().
    DefaultDistance = 50.0,

    -- How often (ms) the client scans nearby freemode peds when at least one Script Override rule is active.
    -- Idle (0ms CPU) when no override rules exist.
    OverrideScanMs = 1500,

    -- Default match radius (meters) when creating a third-party script override rule.
    DefaultOverrideRadius = 3.0,

    -- Preview ped distance in front of the admin when using "Spawn Preview".
    PreviewDistance = 2.2,

    -- Apply automatic hair fade overlays matching illenium-appearance when a preset has hair set.
    AutomaticHairFade = true,

    -- Common GTA scenarios offered as quick picks in the /peds World Ped menu.
    CommonScenarios = {
        { value = '', label = 'None (Idle)' },
        { value = 'WORLD_HUMAN_STAND_IMPATIENT', label = 'Stand Impatient' },
        { value = 'WORLD_HUMAN_CLIPBOARD', label = 'Clipboard' },
        { value = 'WORLD_HUMAN_GUARD_STAND', label = 'Guard Stand' },
        { value = 'WORLD_HUMAN_COP_IDLES', label = 'Cop Idle' },
        { value = 'WORLD_HUMAN_DRINKING', label = 'Drinking' },
        { value = 'WORLD_HUMAN_SMOKING', label = 'Smoking' },
        { value = 'WORLD_HUMAN_LEANING', label = 'Leaning' },
        { value = 'WORLD_HUMAN_AA_COFFEE', label = 'Holding Coffee' },
        { value = 'WORLD_HUMAN_TOURIST_MAP', label = 'Reading Map' },
        { value = 'WORLD_HUMAN_STAND_MOBILE', label = 'On Phone' },
        { value = 'WORLD_HUMAN_CAR_PARK_ATTENDANT', label = 'Car Park Attendant' },
        { value = 'WORLD_HUMAN_WELDING', label = 'Welding' },
        { value = 'WORLD_HUMAN_GARDENER_PLANT', label = 'Gardener' },
        { value = 'PROP_HUMAN_BUM_SHOPPING_CART', label = 'Shopping Cart' },
        { value = 'PROP_HUMAN_SEAT_CHAIR_MP_PLAYER', label = 'Sit in Chair' },
    },

    -- Optional static presets loaded alongside database presets (database entries with the same id take priority).
    -- Example:
    -- Presets = {
    --     dmv_clerk = {
    --         label = 'DMV Clerk',
    --         model = 'mp_f_freemode_01',
    --         appearance = { ... }, -- illenium-appearance JSON/table format
    --         notes = 'City Hall DMV counter',
    --     },
    -- },
    Presets = {},

    -- Optional static world peds (database entries with the same id take priority).
    -- WorldPeds = {
    --     dmv_front = {
    --         label = 'DMV Front Desk',
    --         presetId = 'dmv_clerk',
    --         coords = { x = -544.0, y = -204.0, z = 37.2, w = 210.0 },
    --         distance = 45.0,
    --         scenario = 'WORLD_HUMAN_CLIPBOARD',
    --         frozen = true,
    --         invincible = true,
    --         blockEvents = true,
    --         enabled = true,
    --     },
    -- },
    WorldPeds = {},

    -- Optional static third-party script override rules (database entries with the same id take priority).
    -- Automatically applies a preset to any non-player mp_m_freemode_01 / mp_f_freemode_01 ped spawned within radius.
    -- Overrides = {
    --     cityhall_clerk = {
    --         label = 'City Hall Clerk',
    --         presetId = 'dmv_clerk',
    --         coords = { x = -544.0, y = -204.0, z = 38.2 },
    --         radius = 3.0,
    --         enabled = true,
    --     },
    -- },
    Overrides = {},
}
