# blue_peds

A FiveM resource for creating, customizing, and using **`mp_m_freemode_01`** (MP Male) and **`mp_f_freemode_01`** (MP Female) peds across your scripts and world.

**Made with AI**: this resource's code, tests, and documentation were created with AI assistance using **Gemini 4 Neon** at JustBlueDolphin's request. `illenium-appearance`, `ox_lib`, `ox_target`, and `oxmysql` belong to their respective authors; `blue_peds` integrates with their exports/APIs and uses GTA's freemode ped appearance natives.

## Features

- **Named MP Ped Presets** (`mp_m_freemode_01` / `mp_f_freemode_01`) stored in MySQL (`oxmysql`) with optional static config presets.
- **In-Game Customizer (`/peds`)** powered by `illenium-appearance` + `ox_lib`:
  - Full face heritage, face features, overlays, hair, eye color, clothing, props, and tattoos.
  - Safely snapshots your own character before editing and **always restores your character** on save, cancel, error, or resource stop.
  - Also supports **Clone My Current Ped**, **Import / Export JSON**, **Duplicate**, **Live Preview Ped**, and **Copy Lua Snippet**.
  - Editing a preset **live-updates every spawned ped** using that preset across all connected players.
- **Pure-Native Appearance Applier**: applies the full `illenium-appearance` schema directly onto any freemode NPC entity without touching `illenium-appearance`'s player tattoo state (and handles male/female NPCs accurately regardless of the viewer's own character gender).
- **Script Exports** (`spawnPed`, `applyPreset`, `registerPoint`, `applyAppearance`, etc.) with automatic cleanup when the calling resource stops.
- **World Ped Placer**: place persistent, distance-streamed MP NPCs anywhere in the world with scenarios or animations, and hook `ox_target` onto them via `blue_peds:client:worldPedSpawned`.
- **Third-Party Script Auto-Overrides**: set any third-party script's ped model to `mp_m_freemode_01` or `mp_f_freemode_01`, attach an override rule in `/peds`, and `blue_peds` automatically styles that ped in-place without breaking the script's entity handle or `ox_target`.

## Requirements

- `ox_lib`
- `oxmysql`
- **Optional:** `illenium-appearance` (for the interactive in-game appearance editor)
- **Optional:** `ox_target` (if passing `target` options to `spawnPed` / `registerPoint`)

## Installation

1. Drop `blue_peds` into your resources folder (e.g. `resources/[assets]/[blue]/blue_peds`).
2. Add `ensure blue_peds` to your `server.cfg` after `ox_lib`, `oxmysql`, and `illenium-appearance`.
3. Configure `Config.AdminAce` in `config.lua` (defaults to `'group.admin'`).
4. Start the server — MySQL tables (`blue_peds_presets`, `blue_peds_world`, `blue_peds_overrides`) are created automatically.

## In-Game Usage (`/peds`)

Run `/peds` (requires `Config.AdminAce`) to open **Blue Peds Studio**:

1. **MP Ped Presets** — Create a preset (Male or Female), customize it in `illenium-appearance`, spawn a preview in front of you, clone your current ped, import/export JSON, or copy a ready-to-paste Lua snippet.
2. **World Peds** — Place persistent NPCs at your position/heading with scenarios, animations, and streaming distance.
3. **Script Overrides** — Stand near a third-party script's `mp_m_freemode_01` / `mp_f_freemode_01` ped and click **Attach Override to Nearest MP Ped** to automatically apply a preset whenever that ped spawns.

## Using MP Ped Presets in Other Scripts

### 1. Spawn a ped once (`spawnPed`)

```lua
local ped = exports.blue_peds:spawnPed('dmv_clerk', vec4(-544.12, -204.35, 37.22, 210.0), {
    frozen = true,
    invincible = true,
    blockEvents = true,
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    -- minusOne = true, -- set true if coords.z came from GetEntityCoords() instead of ground Z
    target = {
        {
            name = 'my_script:dmv',
            label = 'Open DMV',
            icon = 'fas fa-id-card',
            onSelect = function()
                -- open UI
            end,
        },
    },
})
```

### 2. Distance-streamed ped (`registerPoint`)

Automatically spawns/despawns as players enter/leave range, attaches `ox_target`, and cleans up if your script stops:

```lua
local handle = exports.blue_peds:registerPoint({
    presetId = 'dmv_clerk',
    coords = vec4(-544.12, -204.35, 37.22, 210.0),
    distance = 45.0,
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    target = {
        {
            name = 'my_script:dmv',
            label = 'Open DMV',
            icon = 'fas fa-id-card',
            onSelect = function() end,
        },
    },
    onSpawn = function(ped)
        -- optional hook when ped streams in
    end,
    onDespawn = function(ped)
        -- optional hook before ped streams out
    end,
})

-- Later if needed:
-- exports.blue_peds:removePoint(handle)
```

### 3. Apply a preset to a ped your script already spawned (`applyPreset`)

```lua
local model = exports.blue_peds:getModel('dmv_clerk') -- 'mp_m_freemode_01' or 'mp_f_freemode_01'
lib.requestModel(model)
local ped = CreatePed(4, joaat(model), x, y, z, heading, false, false)
exports.blue_peds:applyPreset(ped, 'dmv_clerk')
```

### 4. Attach interactions to a World Ped placed in `/peds`

```lua
AddEventHandler('blue_peds:client:worldPedSpawned', function(worldId, ped, data)
    if worldId ~= 'pd_reception' then return end
    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'pd_reception_desk',
            label = 'Check In',
            icon = 'fas fa-shield-halved',
            onSelect = function() end,
        },
    })
end)
```

### 5. Styling third-party scripts without editing their Lua

1. In the third-party script's config, set its NPC model to `'mp_m_freemode_01'` or `'mp_f_freemode_01'`.
2. In-game, walk up to that ped, run `/peds` → **Script Overrides** → **Attach Override to Nearest MP Ped**, and pick your custom preset.

## Exports Reference

### Client Exports
| Export | Description |
| --- | --- |
| `isReady()` | Returns `true` once presets have synced from the server. |
| `awaitReady(timeoutMs?)` | Yields until ready (default 10s). |
| `getPreset(id)` | Returns a deep copy of the preset table or `nil`. |
| `getPresets()` | Returns all presets keyed by ID. |
| `getModel(id)` | Returns `'mp_m_freemode_01'`, `'mp_f_freemode_01'`, or `nil`. |
| `applyAppearance(ped, appearance)` | Pure-native applier for an illenium-format appearance table. |
| `readAppearance(ped)` | Reads an illenium-format appearance table from a freemode ped. |
| `applyPreset(ped, presetId)` | Applies a saved preset to an existing freemode ped (and tracks it for live updates). |
| `spawnPed(presetId, coords, opts?)` | Spawns and styles a freemode ped; returns ped handle. |
| `despawnPed(ped)` | Removes `ox_target` (if attached) and deletes a managed ped. |
| `registerPoint(opts)` | Registers a distance-streamed ped via `lib.points`; returns `handleId`. |
| `removePoint(handleId)` | Removes a registered point and despawns its ped. |
| `getWorldPedEntity(worldId)` | Returns the currently streamed ped handle for a world ped, or `nil`. |
| `openCustomizer(presetId, onComplete?)` | Opens the `illenium-appearance` editor for a preset (admin-checked). |

### Server Exports
`isReady()`, `getPreset(id)`, `getPresets()`, `getWorldPeds()`, `getOverrides()`, `savePreset(payload, updatedBy?)`, `deletePreset(id, force?)`, `saveWorldPed(payload, updatedBy?)`, `deleteWorldPed(id)`, `saveOverride(payload, updatedBy?)`, `deleteOverride(id)`

## License

Source-Available No-Resale License — free to use on any FiveM server, modify, and share for free with attribution; **no reselling, paywalling, or paid re-distribution** (including Tebex / Cfx.re Asset Escrow). See [LICENSE](LICENSE).
