local presets = {}
local worldPeds = {}
local overrides = {}
local ready = false
local versionCounter = 0

local function nextVersion()
    versionCounter = versionCounter + 1
    return versionCounter
end

local function waitReady()
    while not ready do
        Wait(50)
    end
end

local function isAdmin(src)
    if not src or src <= 0 then return true end
    local ace = Config.AdminAce
    if not ace or ace == '' then return true end
    return IsPlayerAceAllowed(src, ace) == true
end

local function actorName(src)
    if not src or src <= 0 then return 'console' end
    return GetPlayerName(src) or ('src:' .. tostring(src))
end

local function loadConfigDefaults()
    if type(Config.Presets) == 'table' then
        for id, raw in pairs(Config.Presets) do
            local copy = BluePedsLogic.deepCopy(raw)
            copy.id = copy.id or id
            local preset, err = BluePedsLogic.validatePreset(copy)
            if preset then
                preset.source = 'config'
                preset.version = nextVersion()
                presets[preset.id] = preset
            else
                print(('[blue_peds] Skipping invalid Config.Presets[%s]: %s'):format(tostring(id), tostring(err)))
            end
        end
    end

    if type(Config.WorldPeds) == 'table' then
        for id, raw in pairs(Config.WorldPeds) do
            local copy = BluePedsLogic.deepCopy(raw)
            copy.id = copy.id or id
            local wp, err = BluePedsLogic.validateWorldPed(copy, presets)
            if wp then
                wp.source = 'config'
                wp.version = nextVersion()
                worldPeds[wp.id] = wp
            else
                print(('[blue_peds] Skipping invalid Config.WorldPeds[%s]: %s'):format(tostring(id), tostring(err)))
            end
        end
    end

    if type(Config.Overrides) == 'table' then
        for id, raw in pairs(Config.Overrides) do
            local copy = BluePedsLogic.deepCopy(raw)
            copy.id = copy.id or id
            local ov, err = BluePedsLogic.validateOverride(copy, presets)
            if ov then
                ov.source = 'config'
                ov.version = nextVersion()
                overrides[ov.id] = ov
            else
                print(('[blue_peds] Skipping invalid Config.Overrides[%s]: %s'):format(tostring(id), tostring(err)))
            end
        end
    end
end

local function loadDatabase()
    local presetRows = MySQL.query.await('SELECT * FROM blue_peds_presets') or {}
    for i = 1, #presetRows do
        local row = presetRows[i]
        local ok, decoded = pcall(json.decode, row.appearance or '{}')
        local preset, err = BluePedsLogic.validatePreset({
            id = row.id,
            label = row.label,
            model = row.model,
            appearance = ok and decoded or nil,
            notes = row.notes,
        })
        if preset then
            preset.source = 'db'
            preset.updatedBy = row.updated_by
            preset.updatedAt = row.updated_at
            preset.version = nextVersion()
            presets[preset.id] = preset
        else
            print(('[blue_peds] Skipping invalid DB preset %s: %s'):format(tostring(row.id), tostring(err)))
        end
    end

    local worldRows = MySQL.query.await('SELECT * FROM blue_peds_world') or {}
    for i = 1, #worldRows do
        local row = worldRows[i]
        local ok, decodedCoords = pcall(json.decode, row.coords or '{}')
        local wp, err = BluePedsLogic.validateWorldPed({
            id = row.id,
            label = row.label,
            presetId = row.preset_id,
            coords = ok and decodedCoords or nil,
            distance = row.distance,
            scenario = row.scenario,
            animDict = row.anim_dict,
            animName = row.anim_name,
            animFlag = row.anim_flag,
            frozen = row.frozen == 1 or row.frozen == true,
            invincible = row.invincible == 1 or row.invincible == true,
            blockEvents = row.block_events == 1 or row.block_events == true,
            enabled = row.enabled == 1 or row.enabled == true,
        }, presets)
        if wp then
            wp.source = 'db'
            wp.updatedBy = row.updated_by
            wp.updatedAt = row.updated_at
            wp.version = nextVersion()
            worldPeds[wp.id] = wp
        else
            print(('[blue_peds] Skipping invalid DB world ped %s: %s'):format(tostring(row.id), tostring(err)))
        end
    end

    local overrideRows = MySQL.query.await('SELECT * FROM blue_peds_overrides') or {}
    for i = 1, #overrideRows do
        local row = overrideRows[i]
        local ok, decodedCoords = pcall(json.decode, row.coords or '{}')
        local ov, err = BluePedsLogic.validateOverride({
            id = row.id,
            label = row.label,
            presetId = row.preset_id,
            coords = ok and decodedCoords or nil,
            radius = row.radius,
            enabled = row.enabled == 1 or row.enabled == true,
        }, presets)
        if ov then
            ov.source = 'db'
            ov.updatedBy = row.updated_by
            ov.updatedAt = row.updated_at
            ov.version = nextVersion()
            overrides[ov.id] = ov
        else
            print(('[blue_peds] Skipping invalid DB override %s: %s'):format(tostring(row.id), tostring(err)))
        end
    end
end

MySQL.ready(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS blue_peds_presets (
            id VARCHAR(64) NOT NULL PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            model VARCHAR(32) NOT NULL,
            appearance LONGTEXT NOT NULL,
            notes VARCHAR(255) NOT NULL DEFAULT '',
            updated_by VARCHAR(64) NOT NULL DEFAULT '',
            updated_at INT UNSIGNED NOT NULL DEFAULT 0
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS blue_peds_world (
            id VARCHAR(64) NOT NULL PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            preset_id VARCHAR(64) NOT NULL,
            coords TEXT NOT NULL,
            distance FLOAT NOT NULL DEFAULT 50.0,
            scenario VARCHAR(100) NOT NULL DEFAULT '',
            anim_dict VARCHAR(128) NOT NULL DEFAULT '',
            anim_name VARCHAR(128) NOT NULL DEFAULT '',
            anim_flag INT NOT NULL DEFAULT 1,
            frozen TINYINT(1) NOT NULL DEFAULT 1,
            invincible TINYINT(1) NOT NULL DEFAULT 1,
            block_events TINYINT(1) NOT NULL DEFAULT 1,
            enabled TINYINT(1) NOT NULL DEFAULT 1,
            updated_by VARCHAR(64) NOT NULL DEFAULT '',
            updated_at INT UNSIGNED NOT NULL DEFAULT 0,
            KEY idx_preset (preset_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS blue_peds_overrides (
            id VARCHAR(64) NOT NULL PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            preset_id VARCHAR(64) NOT NULL,
            coords TEXT NOT NULL,
            radius FLOAT NOT NULL DEFAULT 3.0,
            enabled TINYINT(1) NOT NULL DEFAULT 1,
            updated_by VARCHAR(64) NOT NULL DEFAULT '',
            updated_at INT UNSIGNED NOT NULL DEFAULT 0,
            KEY idx_preset (preset_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    loadConfigDefaults()
    loadDatabase()
    ready = true
end)

local function savePresetInternal(payload, updatedBy)
    waitReady()
    local preset, err = BluePedsLogic.validatePreset(payload)
    if not preset then return false, err end

    local now = os.time()
    local actor = updatedBy or 'system'
    local encoded = json.encode(preset.appearance)

    MySQL.query.await([[
        INSERT INTO blue_peds_presets (id, label, model, appearance, notes, updated_by, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            label = VALUES(label),
            model = VALUES(model),
            appearance = VALUES(appearance),
            notes = VALUES(notes),
            updated_by = VALUES(updated_by),
            updated_at = VALUES(updated_at)
    ]], { preset.id, preset.label, preset.model, encoded, preset.notes, actor, now })

    preset.source = 'db'
    preset.updatedBy = actor
    preset.updatedAt = now
    preset.version = nextVersion()
    presets[preset.id] = preset

    TriggerClientEvent('blue_peds:client:presetUpdated', -1, preset)
    return true, preset
end

local function deletePresetInternal(rawId, force)
    waitReady()
    local id = BluePedsLogic.sanitizeId(rawId)
    if not id or not presets[id] then return false, 'Preset not found' end

    local worldCount, overrideCount = BluePedsLogic.countPresetReferences(id, worldPeds, overrides)
    if (worldCount > 0 or overrideCount > 0) and not force then
        return false, ('Preset is used by %d world ped(s) and %d override(s)'):format(worldCount, overrideCount)
    end

    if force then
        for wpId, wp in pairs(worldPeds) do
            if wp.presetId == id then
                MySQL.query.await('DELETE FROM blue_peds_world WHERE id = ?', { wpId })
                worldPeds[wpId] = nil
                TriggerClientEvent('blue_peds:client:worldPedDeleted', -1, wpId)
            end
        end
        for ovId, ov in pairs(overrides) do
            if ov.presetId == id then
                MySQL.query.await('DELETE FROM blue_peds_overrides WHERE id = ?', { ovId })
                overrides[ovId] = nil
                TriggerClientEvent('blue_peds:client:overrideDeleted', -1, ovId)
            end
        end
    end

    MySQL.query.await('DELETE FROM blue_peds_presets WHERE id = ?', { id })
    presets[id] = nil
    TriggerClientEvent('blue_peds:client:presetDeleted', -1, id)
    return true
end

local function saveWorldPedInternal(payload, updatedBy)
    waitReady()
    local wp, err = BluePedsLogic.validateWorldPed(payload, presets)
    if not wp then return false, err end

    local now = os.time()
    local actor = updatedBy or 'system'

    MySQL.query.await([[
        INSERT INTO blue_peds_world
            (id, label, preset_id, coords, distance, scenario, anim_dict, anim_name, anim_flag, frozen, invincible, block_events, enabled, updated_by, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            label = VALUES(label),
            preset_id = VALUES(preset_id),
            coords = VALUES(coords),
            distance = VALUES(distance),
            scenario = VALUES(scenario),
            anim_dict = VALUES(anim_dict),
            anim_name = VALUES(anim_name),
            anim_flag = VALUES(anim_flag),
            frozen = VALUES(frozen),
            invincible = VALUES(invincible),
            block_events = VALUES(block_events),
            enabled = VALUES(enabled),
            updated_by = VALUES(updated_by),
            updated_at = VALUES(updated_at)
    ]], {
        wp.id, wp.label, wp.presetId, json.encode(wp.coords), wp.distance,
        wp.scenario, wp.animDict, wp.animName, wp.animFlag,
        wp.frozen and 1 or 0, wp.invincible and 1 or 0, wp.blockEvents and 1 or 0, wp.enabled and 1 or 0,
        actor, now,
    })

    wp.source = 'db'
    wp.updatedBy = actor
    wp.updatedAt = now
    wp.version = nextVersion()
    worldPeds[wp.id] = wp

    TriggerClientEvent('blue_peds:client:worldPedUpdated', -1, wp)
    return true, wp
end

local function deleteWorldPedInternal(rawId)
    waitReady()
    local id = BluePedsLogic.sanitizeId(rawId)
    if not id or not worldPeds[id] then return false, 'World ped not found' end

    MySQL.query.await('DELETE FROM blue_peds_world WHERE id = ?', { id })
    worldPeds[id] = nil
    TriggerClientEvent('blue_peds:client:worldPedDeleted', -1, id)
    return true
end

local function saveOverrideInternal(payload, updatedBy)
    waitReady()
    local ov, err = BluePedsLogic.validateOverride(payload, presets)
    if not ov then return false, err end

    local now = os.time()
    local actor = updatedBy or 'system'

    MySQL.query.await([[
        INSERT INTO blue_peds_overrides (id, label, preset_id, coords, radius, enabled, updated_by, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            label = VALUES(label),
            preset_id = VALUES(preset_id),
            coords = VALUES(coords),
            radius = VALUES(radius),
            enabled = VALUES(enabled),
            updated_by = VALUES(updated_by),
            updated_at = VALUES(updated_at)
    ]], { ov.id, ov.label, ov.presetId, json.encode(ov.coords), ov.radius, ov.enabled and 1 or 0, actor, now })

    ov.source = 'db'
    ov.updatedBy = actor
    ov.updatedAt = now
    ov.version = nextVersion()
    overrides[ov.id] = ov

    TriggerClientEvent('blue_peds:client:overrideUpdated', -1, ov)
    return true, ov
end

local function deleteOverrideInternal(rawId)
    waitReady()
    local id = BluePedsLogic.sanitizeId(rawId)
    if not id or not overrides[id] then return false, 'Override not found' end

    MySQL.query.await('DELETE FROM blue_peds_overrides WHERE id = ?', { id })
    overrides[id] = nil
    TriggerClientEvent('blue_peds:client:overrideDeleted', -1, id)
    return true
end

lib.callback.register('blue_peds:server:getState', function(source)
    waitReady()
    return {
        presets = presets,
        worldPeds = worldPeds,
        overrides = overrides,
        isAdmin = isAdmin(source),
    }
end)

lib.callback.register('blue_peds:server:isAdmin', function(source)
    return isAdmin(source)
end)

lib.callback.register('blue_peds:server:savePreset', function(source, payload)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, res = savePresetInternal(payload, actorName(source))
    if not ok then return { ok = false, error = res } end
    return { ok = true, preset = res }
end)

lib.callback.register('blue_peds:server:deletePreset', function(source, id, force)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, err = deletePresetInternal(id, force == true)
    if not ok then return { ok = false, error = err } end
    return { ok = true }
end)

lib.callback.register('blue_peds:server:saveWorldPed', function(source, payload)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, res = saveWorldPedInternal(payload, actorName(source))
    if not ok then return { ok = false, error = res } end
    return { ok = true, worldPed = res }
end)

lib.callback.register('blue_peds:server:deleteWorldPed', function(source, id)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, err = deleteWorldPedInternal(id)
    if not ok then return { ok = false, error = err } end
    return { ok = true }
end)

lib.callback.register('blue_peds:server:saveOverride', function(source, payload)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, res = saveOverrideInternal(payload, actorName(source))
    if not ok then return { ok = false, error = res } end
    return { ok = true, override = res }
end)

lib.callback.register('blue_peds:server:deleteOverride', function(source, id)
    if not isAdmin(source) then return { ok = false, error = 'No permission' } end
    local ok, err = deleteOverrideInternal(id)
    if not ok then return { ok = false, error = err } end
    return { ok = true }
end)

-- Server exports
exports('isReady', function()
    return ready
end)

exports('getPreset', function(id)
    waitReady()
    local slug = BluePedsLogic.sanitizeId(id)
    return slug and presets[slug] and BluePedsLogic.deepCopy(presets[slug]) or nil
end)

exports('getPresets', function()
    waitReady()
    return BluePedsLogic.deepCopy(presets)
end)

exports('getWorldPeds', function()
    waitReady()
    return BluePedsLogic.deepCopy(worldPeds)
end)

exports('getOverrides', function()
    waitReady()
    return BluePedsLogic.deepCopy(overrides)
end)

exports('savePreset', function(payload, updatedBy)
    return savePresetInternal(payload, updatedBy)
end)

exports('deletePreset', function(id, force)
    return deletePresetInternal(id, force == true)
end)

exports('saveWorldPed', function(payload, updatedBy)
    return saveWorldPedInternal(payload, updatedBy)
end)

exports('deleteWorldPed', function(id)
    return deleteWorldPedInternal(id)
end)

exports('saveOverride', function(payload, updatedBy)
    return saveOverrideInternal(payload, updatedBy)
end)

exports('deleteOverride', function(id)
    return deleteOverrideInternal(id)
end)

if Config.VersionCheck ~= false and lib and lib.versionCheck then
    lib.versionCheck('JustBlueDolphin/blue_peds')
end
