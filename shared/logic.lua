-- Pure shared logic, constants, validation, and default MP appearance templates.
-- Safe to load on both server and client, and runnable standalone under plain Lua for unit tests.
BluePedsLogic = {}

local ALLOWED_MODELS = {
    mp_m_freemode_01 = true,
    mp_f_freemode_01 = true,
}

BluePedsLogic.ALLOWED_MODELS = ALLOWED_MODELS
BluePedsLogic.MALE_MODEL = 'mp_m_freemode_01'
BluePedsLogic.FEMALE_MODEL = 'mp_f_freemode_01'

BluePedsLogic.PED_COMPONENTS_IDS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
BluePedsLogic.PED_PROPS_IDS = { 0, 1, 2, 6, 7 }

-- Exact field names used by illenium-appearance (including 'chinBoneLenght').
BluePedsLogic.FACE_FEATURES = {
    'noseWidth',
    'nosePeakHigh',
    'nosePeakSize',
    'noseBoneHigh',
    'nosePeakLowering',
    'noseBoneTwist',
    'eyeBrownHigh',
    'eyeBrownForward',
    'cheeksBoneHigh',
    'cheeksBoneWidth',
    'cheeksWidth',
    'eyesOpening',
    'lipsThickness',
    'jawBoneWidth',
    'jawBoneBackSize',
    'chinBoneLowering',
    'chinBoneLenght',
    'chinBoneSize',
    'chinHole',
    'neckThickness',
}

-- Exact overlay names in native index order (0..11) matching illenium-appearance.
BluePedsLogic.HEAD_OVERLAYS = {
    'blemishes',
    'beard',
    'eyebrows',
    'ageing',
    'makeUp',
    'blush',
    'complexion',
    'sunDamage',
    'lipstick',
    'moleAndFreckles',
    'chestHair',
    'bodyBlemishes',
}

-- Color palette type required by SetPedHeadOverlayColor per overlay name.
BluePedsLogic.OVERLAY_COLOR_TYPES = {
    beard = 1,
    eyebrows = 1,
    chestHair = 1,
    makeUp = 2,
    blush = 2,
    lipstick = 2,
}

---Checks whether a model string is mp_m_freemode_01 or mp_f_freemode_01.
---@param model any
---@return boolean
function BluePedsLogic.isFreemodeModel(model)
    return type(model) == 'string' and ALLOWED_MODELS[model] == true
end

---Normalises a gender/model shorthand ('male', 'm', 'female', 'f', or full model name) to a freemode model string.
---@param value any
---@return string?
function BluePedsLogic.normalizeModel(value)
    if type(value) ~= 'string' then return nil end
    local lower = value:lower():match('^%s*(.-)%s*$')
    if lower == 'mp_m_freemode_01' or lower == 'male' or lower == 'm' then
        return BluePedsLogic.MALE_MODEL
    end
    if lower == 'mp_f_freemode_01' or lower == 'female' or lower == 'f' then
        return BluePedsLogic.FEMALE_MODEL
    end
    return nil
end

---Converts arbitrary user text into a clean lowercase slug suitable as a preset/world/override id.
---@param raw any
---@return string?
function BluePedsLogic.sanitizeId(raw)
    if type(raw) ~= 'string' then return nil end
    local slug = raw:lower()
        :gsub('%s+', '_')
        :gsub('[^a-z0-9_%-]', '')
        :gsub('_+', '_')
        :gsub('^[_%-]+', '')
        :gsub('[_%-]+$', '')
    if #slug < 1 or #slug > 64 then return nil end
    return slug
end

---Clamps a numeric value between lo and hi, returning default when not a number.
---@param value any
---@param lo number
---@param hi number
---@param default number
---@return number
function BluePedsLogic.clampNumber(value, lo, hi, default)
    local n = tonumber(value)
    if not n or n ~= n then return default end
    if n < lo then return lo end
    if n > hi then return hi end
    return n
end

---Deep copies plain Lua tables (tables, numbers, strings, booleans).
---@param value any
---@return any
function BluePedsLogic.deepCopy(value)
    if type(value) ~= 'table' then return value end
    local out = {}
    for k, v in pairs(value) do
        out[k] = BluePedsLogic.deepCopy(v)
    end
    return out
end

---Creates a clean default illenium-compatible appearance table for MP male or MP female.
---@param model string
---@return table
function BluePedsLogic.defaultAppearance(model)
    local isFemale = model == BluePedsLogic.FEMALE_MODEL
    local normModel = isFemale and BluePedsLogic.FEMALE_MODEL or BluePedsLogic.MALE_MODEL

    local faceFeatures = {}
    for i = 1, #BluePedsLogic.FACE_FEATURES do
        faceFeatures[BluePedsLogic.FACE_FEATURES[i]] = 0.0
    end

    local headOverlays = {}
    for i = 1, #BluePedsLogic.HEAD_OVERLAYS do
        headOverlays[BluePedsLogic.HEAD_OVERLAYS[i]] = {
            style = 0,
            opacity = 0.0,
            color = 0,
            secondColor = 0,
        }
    end

    local components
    if isFemale then
        components = {
            { component_id = 0, drawable = 0, texture = 0 },
            { component_id = 1, drawable = 0, texture = 0 },
            { component_id = 2, drawable = 4, texture = 0 },
            { component_id = 3, drawable = 14, texture = 0 },
            { component_id = 4, drawable = 4, texture = 0 },
            { component_id = 5, drawable = 0, texture = 0 },
            { component_id = 6, drawable = 3, texture = 0 },
            { component_id = 7, drawable = 0, texture = 0 },
            { component_id = 8, drawable = 14, texture = 0 },
            { component_id = 9, drawable = 0, texture = 0 },
            { component_id = 10, drawable = 0, texture = 0 },
            { component_id = 11, drawable = 9, texture = 0 },
        }
    else
        components = {
            { component_id = 0, drawable = 0, texture = 0 },
            { component_id = 1, drawable = 0, texture = 0 },
            { component_id = 2, drawable = 4, texture = 0 },
            { component_id = 3, drawable = 0, texture = 0 },
            { component_id = 4, drawable = 1, texture = 0 },
            { component_id = 5, drawable = 0, texture = 0 },
            { component_id = 6, drawable = 1, texture = 0 },
            { component_id = 7, drawable = 0, texture = 0 },
            { component_id = 8, drawable = 15, texture = 0 },
            { component_id = 9, drawable = 0, texture = 0 },
            { component_id = 10, drawable = 0, texture = 0 },
            { component_id = 11, drawable = 1, texture = 0 },
        }
    end

    local props = {}
    for i = 1, #BluePedsLogic.PED_PROPS_IDS do
        props[i] = { prop_id = BluePedsLogic.PED_PROPS_IDS[i], drawable = -1, texture = -1 }
    end

    return {
        model = normModel,
        headBlend = isFemale and {
            shapeFirst = 45,
            shapeSecond = 21,
            shapeThird = 0,
            skinFirst = 20,
            skinSecond = 15,
            skinThird = 0,
            shapeMix = 0.3,
            skinMix = 0.1,
            thirdMix = 0.0,
        } or {
            shapeFirst = 0,
            shapeSecond = 0,
            shapeThird = 0,
            skinFirst = 0,
            skinSecond = 0,
            skinThird = 0,
            shapeMix = 0.5,
            skinMix = 0.5,
            thirdMix = 0.0,
        },
        faceFeatures = faceFeatures,
        headOverlays = headOverlays,
        components = components,
        props = props,
        hair = {
            style = 4,
            color = 1,
            highlight = 1,
            texture = 0,
        },
        eyeColor = 0,
        tattoos = {},
    }
end

---Validates and normalizes an appearance table for a freemode model.
---@param raw any
---@param fallbackModel? string
---@return table? appearance, string? err
function BluePedsLogic.normalizeAppearance(raw, fallbackModel)
    if type(raw) ~= 'table' then
        local model = BluePedsLogic.normalizeModel(fallbackModel)
        if not model then return nil, 'Appearance must be a table' end
        return BluePedsLogic.defaultAppearance(model)
    end

    local model = BluePedsLogic.normalizeModel(raw.model or fallbackModel)
    if not model then
        return nil, 'Appearance model must be mp_m_freemode_01 or mp_f_freemode_01'
    end

    local out = BluePedsLogic.deepCopy(raw)
    out.model = model

    if type(out.headBlend) ~= 'table' then
        out.headBlend = BluePedsLogic.defaultAppearance(model).headBlend
    end
    if type(out.faceFeatures) ~= 'table' then
        out.faceFeatures = BluePedsLogic.defaultAppearance(model).faceFeatures
    end
    if type(out.headOverlays) ~= 'table' then
        out.headOverlays = BluePedsLogic.defaultAppearance(model).headOverlays
    end
    if type(out.components) ~= 'table' then
        out.components = BluePedsLogic.defaultAppearance(model).components
    end
    if type(out.props) ~= 'table' then
        out.props = BluePedsLogic.defaultAppearance(model).props
    end
    if type(out.hair) ~= 'table' then
        out.hair = BluePedsLogic.defaultAppearance(model).hair
    end
    if type(out.tattoos) ~= 'table' then
        out.tattoos = {}
    end
    out.eyeColor = math.floor(BluePedsLogic.clampNumber(out.eyeColor, 0, 31, 0))

    return out
end

---Normalizes coordinates from a vector3/vector4 or table { x, y, z, w/heading } into a plain table.
---@param raw any
---@param requireHeading? boolean
---@return table? coords
function BluePedsLogic.normalizeCoords(raw, requireHeading)
    if type(raw) ~= 'table' and type(raw) ~= 'vector3' and type(raw) ~= 'vector4' then
        return nil
    end
    local x = tonumber(raw.x)
    local y = tonumber(raw.y)
    local z = tonumber(raw.z)
    if not x or not y or not z then return nil end
    local w = tonumber(raw.w or raw.heading) or 0.0
    if requireHeading then
        return { x = x, y = y, z = z, w = w }
    end
    return { x = x, y = y, z = z, w = w }
end

---Validates a preset payload before saving.
---@param payload any
---@return table? preset, string? err
function BluePedsLogic.validatePreset(payload)
    if type(payload) ~= 'table' then return nil, 'Invalid preset payload' end
    local id = BluePedsLogic.sanitizeId(payload.id)
    if not id then return nil, 'Preset ID must be 1-64 letters, numbers, underscores or hyphens' end

    local model = BluePedsLogic.normalizeModel(payload.model or (type(payload.appearance) == 'table' and payload.appearance.model))
    if not model then return nil, 'Model must be mp_m_freemode_01 or mp_f_freemode_01' end

    local label = type(payload.label) == 'string' and payload.label:match('^%s*(.-)%s*$') or ''
    if label == '' then label = id end
    if #label > 100 then label = label:sub(1, 100) end

    local notes = type(payload.notes) == 'string' and payload.notes:match('^%s*(.-)%s*$') or ''
    if #notes > 255 then notes = notes:sub(1, 255) end

    local appearance, err = BluePedsLogic.normalizeAppearance(payload.appearance, model)
    if not appearance then return nil, err end
    appearance.model = model

    return {
        id = id,
        label = label,
        model = model,
        appearance = appearance,
        notes = notes,
    }
end

---Validates a world ped payload before saving.
---@param payload any
---@param presets table<string, table>
---@return table? worldPed, string? err
function BluePedsLogic.validateWorldPed(payload, presets)
    if type(payload) ~= 'table' then return nil, 'Invalid world ped payload' end
    local id = BluePedsLogic.sanitizeId(payload.id)
    if not id then return nil, 'World ped ID must be 1-64 letters, numbers, underscores or hyphens' end

    local presetId = BluePedsLogic.sanitizeId(payload.presetId or payload.preset_id)
    if not presetId or not presets[presetId] then
        return nil, 'Selected preset does not exist'
    end

    local coords = BluePedsLogic.normalizeCoords(payload.coords, true)
    if not coords then return nil, 'Valid coordinates (x, y, z, w) are required' end

    local label = type(payload.label) == 'string' and payload.label:match('^%s*(.-)%s*$') or ''
    if label == '' then label = id end
    if #label > 100 then label = label:sub(1, 100) end

    local scenario = type(payload.scenario) == 'string' and payload.scenario:match('^%s*(.-)%s*$') or ''
    if #scenario > 100 then scenario = scenario:sub(1, 100) end

    local animDict = type(payload.animDict or payload.anim_dict) == 'string' and (payload.animDict or payload.anim_dict):match('^%s*(.-)%s*$') or ''
    local animName = type(payload.animName or payload.anim_name) == 'string' and (payload.animName or payload.anim_name):match('^%s*(.-)%s*$') or ''
    if #animDict > 128 then animDict = animDict:sub(1, 128) end
    if #animName > 128 then animName = animName:sub(1, 128) end

    return {
        id = id,
        label = label,
        presetId = presetId,
        coords = coords,
        distance = BluePedsLogic.clampNumber(payload.distance, 5.0, 250.0, 50.0),
        scenario = scenario,
        animDict = animDict,
        animName = animName,
        animFlag = math.floor(BluePedsLogic.clampNumber(payload.animFlag or payload.anim_flag, 0, 127, 1)),
        frozen = payload.frozen ~= false,
        invincible = payload.invincible ~= false,
        blockEvents = (payload.blockEvents ~= false) and (payload.block_events ~= false),
        enabled = payload.enabled ~= false,
    }
end

---Validates a third-party script override rule before saving.
---@param payload any
---@param presets table<string, table>
---@return table? rule, string? err
function BluePedsLogic.validateOverride(payload, presets)
    if type(payload) ~= 'table' then return nil, 'Invalid override payload' end
    local id = BluePedsLogic.sanitizeId(payload.id)
    if not id then return nil, 'Override ID must be 1-64 letters, numbers, underscores or hyphens' end

    local presetId = BluePedsLogic.sanitizeId(payload.presetId or payload.preset_id)
    if not presetId or not presets[presetId] then
        return nil, 'Selected preset does not exist'
    end

    local coords = BluePedsLogic.normalizeCoords(payload.coords, false)
    if not coords then return nil, 'Valid coordinates (x, y, z) are required' end

    local label = type(payload.label) == 'string' and payload.label:match('^%s*(.-)%s*$') or ''
    if label == '' then label = id end
    if #label > 100 then label = label:sub(1, 100) end

    return {
        id = id,
        label = label,
        presetId = presetId,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        radius = BluePedsLogic.clampNumber(payload.radius, 0.5, 50.0, 3.0),
        enabled = payload.enabled ~= false,
    }
end

---Squared 3D distance between two coordinate tables/vectors.
---@param a table|vector3|vector4
---@param b table|vector3|vector4
---@return number
function BluePedsLogic.distanceSq(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

---Finds the closest enabled override rule matching a ped's model and coordinates.
---@param pedModel string
---@param pedCoords table|vector3
---@param overrides table<string, table>
---@param presets table<string, table>
---@return table? rule, table? preset
function BluePedsLogic.matchOverride(pedModel, pedCoords, overrides, presets)
    if not BluePedsLogic.isFreemodeModel(pedModel) then return nil, nil end

    local bestRule, bestPreset, bestDistSq = nil, nil, math.huge
    for _, rule in pairs(overrides) do
        if rule.enabled ~= false then
            local preset = presets[rule.presetId]
            if preset and preset.model == pedModel then
                local rSq = rule.radius * rule.radius
                local dSq = BluePedsLogic.distanceSq(pedCoords, rule.coords)
                if dSq <= rSq and dSq < bestDistSq then
                    bestDistSq = dSq
                    bestRule = rule
                    bestPreset = preset
                end
            end
        end
    end

    return bestRule, bestPreset
end

---Counts how many world peds and override rules reference a given preset id.
---@param presetId string
---@param worldPeds table<string, table>
---@param overrides table<string, table>
---@return integer worldCount, integer overrideCount
function BluePedsLogic.countPresetReferences(presetId, worldPeds, overrides)
    local wCount, oCount = 0, 0
    for _, wp in pairs(worldPeds) do
        if wp.presetId == presetId then wCount = wCount + 1 end
    end
    for _, ov in pairs(overrides) do
        if ov.presetId == presetId then oCount = oCount + 1 end
    end
    return wCount, oCount
end
