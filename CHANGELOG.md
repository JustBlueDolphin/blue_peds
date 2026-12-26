# Changelog

All notable changes to `blue_peds` are documented in this file.

## 0.1.1 (2026-12-26)

Repairs only: no new settings and no database changes.

- **Customize** in `/peds` no longer turns into a blank page that keeps the mouse. The `illenium-appearance` editor now gets its clothing and prop lists and shows its exit button.
- An animation that does not exist no longer stops every placed ped from appearing. The ped just stands there, and `/peds` tells you when you save it.
- `onSpawn`, `onDespawn`, `ox_target` functions in `registerPoint` and the callback of `openCustomizer` now work from other resources.
- A ped whose point was removed or edited while it was spawning no longer stays behind.
- Script Overrides are only scanned for near an enabled rule, and a new ped is no longer skipped because it reuses the handle of a deleted one.
- Force-deleting a preset removes all its placed peds and override rules from the database.
- New tests: `tests/client_test.lua`.

## 0.1.0 (2026-12-06)

- Initial public release of `blue_peds`:
  - Named `mp_m_freemode_01` / `mp_f_freemode_01` ped presets stored in MySQL (`oxmysql`) with optional static config presets.
  - In-game `/peds` studio powered by `illenium-appearance` and `ox_lib` (safe appearance snapshot & restore, Clone My Current Ped, JSON Import/Export, Duplicate, Live Preview Ped, Copy Lua Snippet).
  - Pure-native freemode appearance applier that works independently of the viewer's own ped gender and tattoos.
  - Script exports (`spawnPed`, `applyPreset`, `registerPoint`, `removePoint`, `applyAppearance`) with automatic resource-stop cleanup.
  - Distance-streamed World Ped placer and third-party script auto-overrides.
  - GitHub release version checking via `lib.versionCheck('JustBlueDolphin/blue_peds')` (`Config.VersionCheck`).
