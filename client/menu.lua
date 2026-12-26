-- In-game ox_lib Ped Studio menu (/peds) for managing presets, world peds, and third-party overrides.
local previewPed = nil

local function clearPreview()
    if previewPed then
        BluePeds.despawnPed(previewPed)
        previewPed = nil
    end
end

local function spawnPreview(presetId)
    clearPreview()
    local ped = cache.ped
    local coords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local dist = Config.PreviewDistance or 2.2
    local spawnPos = vec4(
        coords.x + forward.x * dist,
        coords.y + forward.y * dist,
        coords.z - 1.0,
        (GetEntityHeading(ped) + 180.0) % 360.0
    )

    local spawned = BluePeds.spawnPed(presetId, spawnPos, {
        frozen = true,
        invincible = true,
        blockEvents = true,
    }, GetCurrentResourceName())

    if spawned then
        previewPed = spawned
        lib.notify({
            title = 'Blue Peds',
            description = ('Spawned preview of "%s" in front of you.'):format(presetId),
            type = 'success',
        })
    else
        lib.notify({ title = 'Blue Peds', description = 'Failed to spawn preview ped.', type = 'error' })
    end
end

local function sortedValues(map)
    local list = {}
    for _, v in pairs(map) do
        list[#list + 1] = v
    end
    table.sort(list, function(a, b)
        return (a.label or a.id):lower() < (b.label or b.id):lower()
    end)
    return list
end

local function presetSelectOptions(filterModel)
    local list = sortedValues(BluePeds.presets)
    local opts = {}
    for i = 1, #list do
        local p = list[i]
        if not filterModel or p.model == filterModel then
            local tag = p.model == BluePedsLogic.FEMALE_MODEL and 'Female' or 'Male'
            opts[#opts + 1] = {
                value = p.id,
                label = ('%s (%s - %s)'):format(p.label, p.id, tag),
            }
        end
    end
    return opts
end

local function genderLabel(model)
    return model == BluePedsLogic.FEMALE_MODEL and 'MP Female' or 'MP Male'
end

local function teleportToCoords(coords)
    local ped = cache.ped
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z + 1.0, false, false, false)
    if coords.w then
        SetEntityHeading(ped, coords.w)
    end
end

-- Forward declarations for nested menus
local openMainMenu
local openPresetsMenu
local openPresetActions
local openWorldPedsMenu
local openWorldPedActions
local openOverridesMenu
local openOverrideActions

local function createPresetFlow()
    local existingOpts = presetSelectOptions()
    local startOptions = {
        { value = 'editor', label = 'Open Customizer (Default Base)' },
        { value = 'self', label = 'Clone My Current MP Ped' },
        { value = 'json', label = 'Import Appearance JSON' },
    }
    if #existingOpts > 0 then
        startOptions[#startOptions + 1] = { value = 'clone', label = 'Clone Existing Preset' }
    end

    local input = lib.inputDialog('Create MP Ped Preset', {
        { type = 'input', label = 'Preset ID (used in scripts)', placeholder = 'e.g. dmv_clerk', required = true },
        { type = 'input', label = 'Display Label', placeholder = 'e.g. DMV Clerk', required = true },
        {
            type = 'select',
            label = 'Gender / Model',
            required = true,
            default = BluePedsLogic.MALE_MODEL,
            options = {
                { value = BluePedsLogic.MALE_MODEL, label = 'MP Male (mp_m_freemode_01)' },
                { value = BluePedsLogic.FEMALE_MODEL, label = 'MP Female (mp_f_freemode_01)' },
            },
        },
        { type = 'select', label = 'Starting Appearance', required = true, default = 'editor', options = startOptions },
        { type = 'input', label = 'Notes (optional)', placeholder = 'Where this ped is used...' },
    })
    if not input then return openPresetsMenu() end

    local slug = BluePedsLogic.sanitizeId(input[1])
    if not slug then
        lib.notify({ title = 'Blue Peds', description = 'Invalid ID. Use letters, numbers, underscores or hyphens.', type = 'error' })
        return openPresetsMenu()
    end

    if BluePeds.presets[slug] then
        lib.notify({ title = 'Blue Peds', description = ('Preset "%s" already exists.'):format(slug), type = 'error' })
        return openPresetsMenu()
    end

    local label = input[2]
    local model = input[3]
    local startMode = input[4]
    local notes = input[5] or ''
    local appearance = BluePedsLogic.defaultAppearance(model)

    if startMode == 'self' then
        local selfModel = BluePedsAppearance.getFreemodeModel(cache.ped)
        if not selfModel then
            lib.notify({ title = 'Blue Peds', description = 'Your current ped is not mp_m_freemode_01 or mp_f_freemode_01.', type = 'error' })
            return openPresetsMenu()
        end
        local readApp = BluePedsAppearance.read(cache.ped)
        if not readApp then
            lib.notify({ title = 'Blue Peds', description = 'Could not read your current ped appearance.', type = 'error' })
            return openPresetsMenu()
        end
        model = selfModel
        appearance = readApp
    elseif startMode == 'json' then
        local jsonInput = lib.inputDialog('Import Appearance JSON', {
            { type = 'textarea', label = 'Paste illenium-appearance JSON', required = true, autosize = true },
        })
        if not jsonInput then return openPresetsMenu() end
        local ok, decoded = pcall(json.decode, jsonInput[1])
        if not ok or type(decoded) ~= 'table' then
            lib.notify({ title = 'Blue Peds', description = 'Invalid JSON.', type = 'error' })
            return openPresetsMenu()
        end
        local norm, err = BluePedsLogic.normalizeAppearance(decoded, model)
        if not norm then
            lib.notify({ title = 'Blue Peds', description = err or 'Invalid appearance JSON.', type = 'error' })
            return openPresetsMenu()
        end
        model = norm.model
        appearance = norm
    elseif startMode == 'clone' then
        local cloneInput = lib.inputDialog('Clone Existing Preset', {
            { type = 'select', label = 'Source Preset', required = true, options = existingOpts },
        })
        if not cloneInput then return openPresetsMenu() end
        local src = BluePeds.presets[cloneInput[1]]
        if not src then return openPresetsMenu() end
        model = src.model
        appearance = BluePedsLogic.deepCopy(src.appearance)
    end

    local res = lib.callback.await('blue_peds:server:savePreset', false, {
        id = slug,
        label = label,
        model = model,
        appearance = appearance,
        notes = notes,
    })

    if not res or not res.ok then
        lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Failed to create preset.', type = 'error' })
        return openPresetsMenu()
    end

    lib.notify({ title = 'Blue Peds', description = ('Created preset "%s" (%s).'):format(label, slug), type = 'success' })

    if startMode == 'editor' and BluePedsCustomizer.isAvailable() then
        BluePedsCustomizer.open(res.preset, function()
            openPresetActions(slug)
        end)
    else
        openPresetActions(slug)
    end
end

openPresetActions = function(presetId)
    local preset = BluePeds.presets[presetId]
    if not preset then return openPresetsMenu() end

    local worldCount, overrideCount = BluePedsLogic.countPresetReferences(presetId, BluePeds.worldPeds, BluePeds.overrides)
    local refDesc = ('Model: %s | World peds: %d | Overrides: %d'):format(preset.model, worldCount, overrideCount)

    local options = {
        {
            title = 'Customize Appearance',
            description = BluePedsCustomizer.isAvailable()
                and 'Open illenium-appearance editor (your own character is restored on exit)'
                or 'illenium-appearance is not running',
            icon = 'wand-magic-sparkles',
            disabled = not BluePedsCustomizer.isAvailable(),
            onSelect = function()
                BluePedsCustomizer.open(preset, function()
                    openPresetActions(presetId)
                end)
            end,
        },
        {
            title = 'Spawn Preview in Front of Me',
            description = 'Inspect this preset in the world (updates live on edit)',
            icon = 'eye',
            onSelect = function()
                spawnPreview(presetId)
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Overwrite From My Current Ped',
            description = 'Copy your current MP male/female character appearance into this preset',
            icon = 'user-check',
            onSelect = function()
                local selfModel = BluePedsAppearance.getFreemodeModel(cache.ped)
                if not selfModel then
                    lib.notify({ title = 'Blue Peds', description = 'Your current ped is not mp_m_freemode_01 or mp_f_freemode_01.', type = 'error' })
                    return openPresetActions(presetId)
                end
                local app = BluePedsAppearance.read(cache.ped)
                if not app then return openPresetActions(presetId) end
                local res = lib.callback.await('blue_peds:server:savePreset', false, {
                    id = preset.id,
                    label = preset.label,
                    model = selfModel,
                    appearance = app,
                    notes = preset.notes,
                })
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = ('Updated "%s" from your current ped.'):format(preset.label), type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Save failed.', type = 'error' })
                end
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Copy Lua Script Snippet',
            description = 'Copy ready-to-use exports.blue_peds:spawnPed / registerPoint code',
            icon = 'code',
            onSelect = function()
                local c = GetEntityCoords(cache.ped)
                local h = GetEntityHeading(cache.ped)
                local snippet = ([[-- Spawn once:
local ped = exports.blue_peds:spawnPed('%s', vec4(%.2f, %.2f, %.2f, %.2f), {
    frozen = true,
    invincible = true,
    blockEvents = true,
    scenario = 'WORLD_HUMAN_CLIPBOARD',
})

-- Or apply to an existing %s ped:
-- exports.blue_peds:applyPreset(ped, '%s')]]):format(
                    preset.id, c.x, c.y, c.z - 1.0, h, preset.model, preset.id
                )
                lib.setClipboard(snippet)
                lib.notify({ title = 'Blue Peds', description = 'Copied Lua snippet to clipboard.', type = 'success' })
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Export Appearance JSON',
            description = 'Copy raw appearance JSON to clipboard',
            icon = 'file-export',
            onSelect = function()
                lib.setClipboard(json.encode(preset.appearance))
                lib.notify({ title = 'Blue Peds', description = 'Copied appearance JSON to clipboard.', type = 'success' })
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Import Appearance JSON',
            description = 'Replace this preset\'s appearance from pasted JSON',
            icon = 'file-import',
            onSelect = function()
                local input = lib.inputDialog('Import Appearance JSON', {
                    { type = 'textarea', label = 'Appearance JSON', required = true, autosize = true },
                })
                if not input then return openPresetActions(presetId) end
                local ok, decoded = pcall(json.decode, input[1])
                if not ok or type(decoded) ~= 'table' then
                    lib.notify({ title = 'Blue Peds', description = 'Invalid JSON.', type = 'error' })
                    return openPresetActions(presetId)
                end
                local norm, err = BluePedsLogic.normalizeAppearance(decoded, preset.model)
                if not norm then
                    lib.notify({ title = 'Blue Peds', description = err or 'Invalid appearance.', type = 'error' })
                    return openPresetActions(presetId)
                end
                local res = lib.callback.await('blue_peds:server:savePreset', false, {
                    id = preset.id,
                    label = preset.label,
                    model = norm.model,
                    appearance = norm,
                    notes = preset.notes,
                })
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Imported appearance JSON.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Import failed.', type = 'error' })
                end
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Edit Details & Notes',
            description = refDesc,
            icon = 'pen-to-square',
            onSelect = function()
                local input = lib.inputDialog('Edit Preset Details', {
                    { type = 'input', label = 'Display Label', default = preset.label, required = true },
                    { type = 'input', label = 'Notes', default = preset.notes or '' },
                })
                if not input then return openPresetActions(presetId) end
                local res = lib.callback.await('blue_peds:server:savePreset', false, {
                    id = preset.id,
                    label = input[1],
                    model = preset.model,
                    appearance = preset.appearance,
                    notes = input[2] or '',
                })
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Updated preset details.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Update failed.', type = 'error' })
                end
                openPresetActions(presetId)
            end,
        },
        {
            title = 'Duplicate Preset',
            description = 'Save a copy of this preset under a new ID',
            icon = 'clone',
            onSelect = function()
                local input = lib.inputDialog('Duplicate Preset', {
                    { type = 'input', label = 'New Preset ID', default = preset.id .. '_copy', required = true },
                    { type = 'input', label = 'New Display Label', default = preset.label .. ' (Copy)', required = true },
                })
                if not input then return openPresetActions(presetId) end
                local newId = BluePedsLogic.sanitizeId(input[1])
                if not newId or BluePeds.presets[newId] then
                    lib.notify({ title = 'Blue Peds', description = 'Invalid or already existing ID.', type = 'error' })
                    return openPresetActions(presetId)
                end
                local res = lib.callback.await('blue_peds:server:savePreset', false, {
                    id = newId,
                    label = input[2],
                    model = preset.model,
                    appearance = BluePedsLogic.deepCopy(preset.appearance),
                    notes = preset.notes,
                })
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = ('Created duplicate "%s".'):format(newId), type = 'success' })
                    openPresetActions(newId)
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Duplicate failed.', type = 'error' })
                    openPresetActions(presetId)
                end
            end,
        },
        {
            title = 'Delete Preset',
            description = (worldCount > 0 or overrideCount > 0)
                and ('Warning: also removes %d world ped(s) and %d override(s)'):format(worldCount, overrideCount)
                or 'Permanently delete this preset',
            icon = 'trash',
            iconColor = '#ef4444',
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = ('Delete "%s"?'):format(preset.label),
                    content = (worldCount > 0 or overrideCount > 0)
                        and ('This preset is referenced by %d world ped(s) and %d override(s). Deleting it will also remove those entries.'):format(worldCount, overrideCount)
                        or ('Permanently delete preset "%s" (%s)?'):format(preset.label, preset.id),
                    centered = true,
                    cancel = true,
                })
                if confirm ~= 'confirm' then return openPresetActions(presetId) end
                local res = lib.callback.await('blue_peds:server:deletePreset', false, presetId, true)
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = ('Deleted preset "%s".'):format(presetId), type = 'success' })
                    openPresetsMenu()
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Delete failed.', type = 'error' })
                    openPresetActions(presetId)
                end
            end,
        },
    }

    lib.registerContext({
        id = 'blue_peds_preset_actions',
        title = ('%s (%s)'):format(preset.label, genderLabel(preset.model)),
        menu = 'blue_peds_presets',
        options = options,
    })
    lib.showContext('blue_peds_preset_actions')
end

openPresetsMenu = function()
    local options = {
        {
            title = 'Create New Preset',
            description = 'Create a new MP male or female ped preset',
            icon = 'plus',
            iconColor = '#22c55e',
            onSelect = createPresetFlow,
        },
    }

    local list = sortedValues(BluePeds.presets)
    for i = 1, #list do
        local p = list[i]
        local meta = ('ID: %s | %s'):format(p.id, genderLabel(p.model))
        if p.notes and p.notes ~= '' then
            meta = meta .. ' | ' .. p.notes
        end
        options[#options + 1] = {
            title = p.label,
            description = meta,
            icon = p.model == BluePedsLogic.FEMALE_MODEL and 'person-dress' or 'person',
            arrow = true,
            onSelect = function()
                openPresetActions(p.id)
            end,
        }
    end

    lib.registerContext({
        id = 'blue_peds_presets',
        title = ('MP Ped Presets (%d)'):format(#list),
        menu = 'blue_peds_main',
        options = options,
    })
    lib.showContext('blue_peds_presets')
end

local function createWorldPedFlow()
    local presetOpts = presetSelectOptions()
    if #presetOpts == 0 then
        lib.notify({ title = 'Blue Peds', description = 'Create at least one preset first.', type = 'error' })
        return openWorldPedsMenu()
    end

    local input = lib.inputDialog('Place World Ped at My Location', {
        { type = 'input', label = 'World Ped ID', placeholder = 'e.g. pd_reception', required = true },
        { type = 'input', label = 'Label', placeholder = 'e.g. PD Front Desk', required = true },
        { type = 'select', label = 'Preset', required = true, options = presetOpts },
        { type = 'select', label = 'Scenario', default = '', options = Config.CommonScenarios },
        { type = 'number', label = 'Stream Distance (m)', default = Config.DefaultDistance or 50, min = 5, max = 250 },
        { type = 'checkbox', label = 'Frozen in place', checked = true },
        { type = 'checkbox', label = 'Invincible', checked = true },
    })
    if not input then return openWorldPedsMenu() end

    local slug = BluePedsLogic.sanitizeId(input[1])
    if not slug or BluePeds.worldPeds[slug] then
        lib.notify({ title = 'Blue Peds', description = 'Invalid or already existing World Ped ID.', type = 'error' })
        return openWorldPedsMenu()
    end

    local c = GetEntityCoords(cache.ped)
    local h = GetEntityHeading(cache.ped)

    local res = lib.callback.await('blue_peds:server:saveWorldPed', false, {
        id = slug,
        label = input[2],
        presetId = input[3],
        coords = { x = c.x, y = c.y, z = c.z - 1.0, w = h },
        distance = input[5],
        scenario = input[4] or '',
        frozen = input[6],
        invincible = input[7],
        blockEvents = true,
        enabled = true,
    })

    if res and res.ok then
        lib.notify({ title = 'Blue Peds', description = ('Placed world ped "%s".'):format(input[2]), type = 'success' })
        openWorldPedActions(slug)
    else
        lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Failed to place world ped.', type = 'error' })
        openWorldPedsMenu()
    end
end

openWorldPedActions = function(worldId)
    local wp = BluePeds.worldPeds[worldId]
    if not wp then return openWorldPedsMenu() end
    local preset = BluePeds.presets[wp.presetId]

    local options = {
        {
            title = 'Teleport to Ped',
            description = ('%.1f, %.1f, %.1f (heading %.0f)'):format(wp.coords.x, wp.coords.y, wp.coords.z, wp.coords.w or 0),
            icon = 'location-dot',
            onSelect = function()
                teleportToCoords(wp.coords)
                openWorldPedActions(worldId)
            end,
        },
        {
            title = 'Move to My Current Position',
            description = 'Relocate this world ped to where you are standing & facing',
            icon = 'arrows-up-down-left-right',
            onSelect = function()
                local c = GetEntityCoords(cache.ped)
                local h = GetEntityHeading(cache.ped)
                local copy = BluePedsLogic.deepCopy(wp)
                copy.coords = { x = c.x, y = c.y, z = c.z - 1.0, w = h }
                local res = lib.callback.await('blue_peds:server:saveWorldPed', false, copy)
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Moved world ped to your position.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Move failed.', type = 'error' })
                end
                openWorldPedActions(worldId)
            end,
        },
        {
            title = 'Customize Assigned Preset',
            description = preset and ('Edit "%s" (%s) in appearance editor'):format(preset.label, preset.id) or 'Preset missing',
            icon = 'wand-magic-sparkles',
            disabled = not preset or not BluePedsCustomizer.isAvailable(),
            onSelect = function()
                BluePedsCustomizer.open(preset, function()
                    openWorldPedActions(worldId)
                end)
            end,
        },
        {
            title = 'Edit Settings, Preset & Animation',
            description = ('Preset: %s | Scenario: %s | Enabled: %s'):format(
                wp.presetId,
                (wp.scenario ~= '' and wp.scenario) or (wp.animDict ~= '' and (wp.animDict .. ':' .. wp.animName)) or 'None',
                wp.enabled and 'Yes' or 'No'
            ),
            icon = 'sliders',
            onSelect = function()
                local input = lib.inputDialog('Edit World Ped', {
                    { type = 'input', label = 'Label', default = wp.label, required = true },
                    { type = 'select', label = 'Preset', default = wp.presetId, required = true, options = presetSelectOptions() },
                    { type = 'input', label = 'Scenario (or leave blank)', default = wp.scenario or '' },
                    { type = 'input', label = 'Anim Dict (overrides scenario)', default = wp.animDict or '' },
                    { type = 'input', label = 'Anim Clip Name', default = wp.animName or '' },
                    { type = 'number', label = 'Stream Distance (m)', default = wp.distance or 50, min = 5, max = 250 },
                    { type = 'checkbox', label = 'Frozen', checked = wp.frozen ~= false },
                    { type = 'checkbox', label = 'Invincible', checked = wp.invincible ~= false },
                    { type = 'checkbox', label = 'Enabled', checked = wp.enabled ~= false },
                })
                if not input then return openWorldPedActions(worldId) end

                local res = lib.callback.await('blue_peds:server:saveWorldPed', false, {
                    id = wp.id,
                    label = input[1],
                    presetId = input[2],
                    coords = wp.coords,
                    scenario = input[3] or '',
                    animDict = input[4] or '',
                    animName = input[5] or '',
                    animFlag = wp.animFlag or 1,
                    distance = input[6],
                    frozen = input[7],
                    invincible = input[8],
                    blockEvents = wp.blockEvents ~= false,
                    enabled = input[9],
                })
                local dict = res and res.ok and res.worldPed.animDict or ''
                if dict ~= '' and not DoesAnimDictExist(dict) then
                    lib.notify({ title = 'Blue Peds', description = ('Saved, but animation "%s" does not exist: the ped just stands.'):format(dict), type = 'error' })
                elseif res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Updated world ped.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Update failed.', type = 'error' })
                end
                openWorldPedActions(worldId)
            end,
        },
        {
            title = 'Copy ox_target Hook Snippet',
            description = 'Copy Lua event code to attach ox_target options to this world ped',
            icon = 'code',
            onSelect = function()
                local snippet = ([[AddEventHandler('blue_peds:client:worldPedSpawned', function(worldId, ped)
    if worldId ~= '%s' then return end
    exports.ox_target:addLocalEntity(ped, {
        {
            name = '%s_interact',
            label = 'Talk to %s',
            icon = 'fas fa-comments',
            onSelect = function()
                -- your action here
            end,
        },
    })
end)]]):format(wp.id, wp.id, wp.label)
                lib.setClipboard(snippet)
                lib.notify({ title = 'Blue Peds', description = 'Copied ox_target hook snippet to clipboard.', type = 'success' })
                openWorldPedActions(worldId)
            end,
        },
        {
            title = 'Delete World Ped',
            description = 'Permanently remove this placed NPC',
            icon = 'trash',
            iconColor = '#ef4444',
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = ('Delete "%s"?'):format(wp.label),
                    content = ('Remove world ped "%s" (%s)?'):format(wp.label, wp.id),
                    centered = true,
                    cancel = true,
                })
                if confirm ~= 'confirm' then return openWorldPedActions(worldId) end
                local res = lib.callback.await('blue_peds:server:deleteWorldPed', false, worldId)
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Deleted world ped.', type = 'success' })
                    openWorldPedsMenu()
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Delete failed.', type = 'error' })
                    openWorldPedActions(worldId)
                end
            end,
        },
    }

    lib.registerContext({
        id = 'blue_peds_world_actions',
        title = ('World Ped: %s'):format(wp.label),
        menu = 'blue_peds_world',
        options = options,
    })
    lib.showContext('blue_peds_world_actions')
end

openWorldPedsMenu = function()
    local options = {
        {
            title = 'Place New World Ped Here',
            description = 'Spawn a persistent MP ped at your current position & heading',
            icon = 'plus',
            iconColor = '#22c55e',
            onSelect = createWorldPedFlow,
        },
    }

    local list = sortedValues(BluePeds.worldPeds)
    for i = 1, #list do
        local wp = list[i]
        local status = wp.enabled == false and ' [Disabled]' or ''
        options[#options + 1] = {
            title = wp.label .. status,
            description = ('ID: %s | Preset: %s'):format(wp.id, wp.presetId),
            icon = 'street-view',
            arrow = true,
            onSelect = function()
                openWorldPedActions(wp.id)
            end,
        }
    end

    lib.registerContext({
        id = 'blue_peds_world',
        title = ('World Peds (%d)'):format(#list),
        menu = 'blue_peds_main',
        options = options,
    })
    lib.showContext('blue_peds_world')
end

local function createOverrideFlow(useNearestPed)
    local targetCoords = GetEntityCoords(cache.ped)
    local filterModel = nil

    if useNearestPed then
        local ped, model, coords, dist = BluePedsWorld.findNearestExternalFreemodePed(20.0)
        if not ped then
            lib.notify({
                title = 'Blue Peds',
                description = 'No external mp_m_freemode_01 or mp_f_freemode_01 ped found within 20m.',
                type = 'error',
            })
            return openOverridesMenu()
        end
        targetCoords = coords
        filterModel = model
        lib.notify({
            title = 'Blue Peds',
            description = ('Found %s ped %.1fm away.'):format(model, dist),
            type = 'inform',
        })
    end

    local presetOpts = presetSelectOptions(filterModel)
    if #presetOpts == 0 then
        lib.notify({
            title = 'Blue Peds',
            description = filterModel
                and ('No %s presets exist yet. Create one first.'):format(genderLabel(filterModel))
                or 'Create at least one preset first.',
            type = 'error',
        })
        return openOverridesMenu()
    end

    local input = lib.inputDialog('Create Script Override Rule', {
        { type = 'input', label = 'Override ID', placeholder = 'e.g. cityhall_clerk', required = true },
        { type = 'input', label = 'Label', placeholder = 'e.g. City Hall Clerk', required = true },
        { type = 'select', label = 'Preset to Apply', required = true, options = presetOpts },
        { type = 'number', label = 'Match Radius (m)', default = Config.DefaultOverrideRadius or 3.0, min = 0.5, max = 50.0 },
    })
    if not input then return openOverridesMenu() end

    local slug = BluePedsLogic.sanitizeId(input[1])
    if not slug or BluePeds.overrides[slug] then
        lib.notify({ title = 'Blue Peds', description = 'Invalid or already existing Override ID.', type = 'error' })
        return openOverridesMenu()
    end

    local res = lib.callback.await('blue_peds:server:saveOverride', false, {
        id = slug,
        label = input[2],
        presetId = input[3],
        coords = { x = targetCoords.x, y = targetCoords.y, z = targetCoords.z },
        radius = input[4],
        enabled = true,
    })

    if res and res.ok then
        lib.notify({ title = 'Blue Peds', description = ('Created override "%s".'):format(input[2]), type = 'success' })
        openOverrideActions(slug)
    else
        lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Failed to create override.', type = 'error' })
        openOverridesMenu()
    end
end

openOverrideActions = function(overrideId)
    local ov = BluePeds.overrides[overrideId]
    if not ov then return openOverridesMenu() end

    local options = {
        {
            title = 'Teleport to Override Point',
            description = ('%.1f, %.1f, %.1f (radius %.1fm)'):format(ov.coords.x, ov.coords.y, ov.coords.z, ov.radius),
            icon = 'location-dot',
            onSelect = function()
                teleportToCoords(ov.coords)
                openOverrideActions(overrideId)
            end,
        },
        {
            title = 'Edit Override',
            description = ('Preset: %s | Radius: %.1fm | Enabled: %s'):format(ov.presetId, ov.radius, ov.enabled and 'Yes' or 'No'),
            icon = 'sliders',
            onSelect = function()
                local input = lib.inputDialog('Edit Script Override', {
                    { type = 'input', label = 'Label', default = ov.label, required = true },
                    { type = 'select', label = 'Preset', default = ov.presetId, required = true, options = presetSelectOptions() },
                    { type = 'number', label = 'Match Radius (m)', default = ov.radius, min = 0.5, max = 50.0 },
                    { type = 'checkbox', label = 'Enabled', checked = ov.enabled ~= false },
                })
                if not input then return openOverrideActions(overrideId) end
                local res = lib.callback.await('blue_peds:server:saveOverride', false, {
                    id = ov.id,
                    label = input[1],
                    presetId = input[2],
                    coords = ov.coords,
                    radius = input[3],
                    enabled = input[4],
                })
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Updated override.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Update failed.', type = 'error' })
                end
                openOverrideActions(overrideId)
            end,
        },
        {
            title = 'Move to My Current Position',
            description = 'Update override center point to where you are standing',
            icon = 'arrows-up-down-left-right',
            onSelect = function()
                local c = GetEntityCoords(cache.ped)
                local copy = BluePedsLogic.deepCopy(ov)
                copy.coords = { x = c.x, y = c.y, z = c.z }
                local res = lib.callback.await('blue_peds:server:saveOverride', false, copy)
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Moved override center point.', type = 'success' })
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Move failed.', type = 'error' })
                end
                openOverrideActions(overrideId)
            end,
        },
        {
            title = 'Delete Override',
            description = 'Remove this auto-override rule',
            icon = 'trash',
            iconColor = '#ef4444',
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = ('Delete "%s"?'):format(ov.label),
                    content = ('Remove script override "%s" (%s)?'):format(ov.label, ov.id),
                    centered = true,
                    cancel = true,
                })
                if confirm ~= 'confirm' then return openOverrideActions(overrideId) end
                local res = lib.callback.await('blue_peds:server:deleteOverride', false, overrideId)
                if res and res.ok then
                    lib.notify({ title = 'Blue Peds', description = 'Deleted override.', type = 'success' })
                    openOverridesMenu()
                else
                    lib.notify({ title = 'Blue Peds', description = (res and res.error) or 'Delete failed.', type = 'error' })
                    openOverrideActions(overrideId)
                end
            end,
        },
    }

    lib.registerContext({
        id = 'blue_peds_override_actions',
        title = ('Override: %s'):format(ov.label),
        menu = 'blue_peds_overrides',
        options = options,
    })
    lib.showContext('blue_peds_override_actions')
end

openOverridesMenu = function()
    local options = {
        {
            title = 'Attach Override to Nearest MP Ped',
            description = 'Find a nearby third-party mp_m_freemode_01 / mp_f_freemode_01 ped and auto-style it',
            icon = 'crosshairs',
            iconColor = '#22c55e',
            onSelect = function()
                createOverrideFlow(true)
            end,
        },
        {
            title = 'Add Override at My Location',
            description = 'Auto-style any third-party freemode ped spawning near your current coordinates',
            icon = 'plus',
            onSelect = function()
                createOverrideFlow(false)
            end,
        },
    }

    local list = sortedValues(BluePeds.overrides)
    for i = 1, #list do
        local ov = list[i]
        local status = ov.enabled == false and ' [Disabled]' or ''
        options[#options + 1] = {
            title = ov.label .. status,
            description = ('Preset: %s | Radius: %.1fm'):format(ov.presetId, ov.radius),
            icon = 'wand-sparkles',
            arrow = true,
            onSelect = function()
                openOverrideActions(ov.id)
            end,
        }
    end

    lib.registerContext({
        id = 'blue_peds_overrides',
        title = ('Script Overrides (%d)'):format(#list),
        menu = 'blue_peds_main',
        options = options,
    })
    lib.showContext('blue_peds_overrides')
end

openMainMenu = function()
    local presetCount = #sortedValues(BluePeds.presets)
    local worldCount = #sortedValues(BluePeds.worldPeds)
    local overrideCount = #sortedValues(BluePeds.overrides)

    local options = {
        {
            title = 'MP Ped Presets',
            description = ('Create, customize, preview, and copy snippets (%d saved)'):format(presetCount),
            icon = 'users-gear',
            arrow = true,
            onSelect = openPresetsMenu,
        },
        {
            title = 'World Peds',
            description = ('Place persistent MP NPCs in the world (%d placed)'):format(worldCount),
            icon = 'map-pin',
            arrow = true,
            onSelect = openWorldPedsMenu,
        },
        {
            title = 'Script Overrides',
            description = ('Auto-style third-party mp_m/mp_f peds by location (%d rules)'):format(overrideCount),
            icon = 'wand-sparkles',
            arrow = true,
            onSelect = openOverridesMenu,
        },
    }

    if previewPed and DoesEntityExist(previewPed) then
        options[#options + 1] = {
            title = 'Clear Preview Ped',
            description = 'Remove the temporary preview ped',
            icon = 'eye-slash',
            onSelect = function()
                clearPreview()
                lib.notify({ title = 'Blue Peds', description = 'Removed preview ped.', type = 'inform' })
                openMainMenu()
            end,
        }
    end

    options[#options + 1] = {
        title = 'Reload / Resync Peds',
        description = 'Re-apply all world peds and script overrides on your client',
        icon = 'rotate',
        onSelect = function()
            BluePedsWorld.reloadAll()
            lib.notify({ title = 'Blue Peds', description = 'Reloaded world peds and overrides.', type = 'success' })
            openMainMenu()
        end,
    }

    lib.registerContext({
        id = 'blue_peds_main',
        title = 'Blue Peds Studio',
        options = options,
    })
    lib.showContext('blue_peds_main')
end

RegisterCommand(Config.Command or 'peds', function()
    BluePeds.awaitReady(5000)
    if BluePedsCustomizer.isActive() then
        lib.notify({ title = 'Blue Peds', description = 'Finish your current customization first.', type = 'error' })
        return
    end
    local allowed = lib.callback.await('blue_peds:server:isAdmin', false)
    if not allowed then
        lib.notify({ title = 'Blue Peds', description = 'You do not have permission to open Blue Peds.', type = 'error' })
        return
    end
    openMainMenu()
end, false)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        clearPreview()
    end
end)
