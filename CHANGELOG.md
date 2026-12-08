# Changelog

All notable changes to `blue_peds` are documented in this file.

## 0.1.0 (2026-12-06)

- Initial public release of `blue_peds`:
  - Named `mp_m_freemode_01` / `mp_f_freemode_01` ped presets stored in MySQL (`oxmysql`) with optional static config presets.
  - In-game `/peds` studio powered by `illenium-appearance` and `ox_lib` (safe appearance snapshot & restore, Clone My Current Ped, JSON Import/Export, Duplicate, Live Preview Ped, Copy Lua Snippet).
  - Pure-native freemode appearance applier that works independently of the viewer's own ped gender and tattoos.
  - Script exports (`spawnPed`, `applyPreset`, `registerPoint`, `removePoint`, `applyAppearance`) with automatic resource-stop cleanup.
  - Distance-streamed World Ped placer and third-party script auto-overrides.
  - GitHub release version checking via `lib.versionCheck('JustBlueDolphin/blue_peds')` (`Config.VersionCheck`).
