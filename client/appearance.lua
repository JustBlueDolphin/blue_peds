-- Pure-native MP male/female appearance applier and reader (illenium-appearance compatible schema).
-- Operates strictly on the target ped entity without mutating illenium-appearance's player tattoo state.
BluePedsAppearance = {}

local MALE_HASH <const> = `mp_m_freemode_01`
local FEMALE_HASH <const> = `mp_f_freemode_01`

local HAIR_DECORATIONS = {
    male = {
        [0] = { `mpbeach_overlays`, `FM_Hair_Fuzz` },
        [1] = { `multiplayer_overlays`, `NG_M_Hair_001` },
        [2] = { `multiplayer_overlays`, `NG_M_Hair_002` },
        [3] = { `multiplayer_overlays`, `NG_M_Hair_003` },
        [4] = { `multiplayer_overlays`, `NG_M_Hair_004` },
        [5] = { `multiplayer_overlays`, `NG_M_Hair_005` },
        [6] = { `multiplayer_overlays`, `NG_M_Hair_006` },
        [7] = { `multiplayer_overlays`, `NG_M_Hair_007` },
        [8] = { `multiplayer_overlays`, `NG_M_Hair_008` },
        [9] = { `multiplayer_overlays`, `NG_M_Hair_009` },
        [10] = { `multiplayer_overlays`, `NG_M_Hair_013` },
        [11] = { `multiplayer_overlays`, `NG_M_Hair_002` },
        [12] = { `multiplayer_overlays`, `NG_M_Hair_011` },
        [13] = { `multiplayer_overlays`, `NG_M_Hair_012` },
        [14] = { `multiplayer_overlays`, `NG_M_Hair_014` },
        [15] = { `multiplayer_overlays`, `NG_M_Hair_015` },
        [16] = { `multiplayer_overlays`, `NGBea_M_Hair_000` },
        [17] = { `multiplayer_overlays`, `NGBea_M_Hair_001` },
        [18] = { `multiplayer_overlays`, `NGBus_M_Hair_000` },
        [19] = { `multiplayer_overlays`, `NGBus_M_Hair_001` },
        [20] = { `multiplayer_overlays`, `NGHip_M_Hair_000` },
        [21] = { `multiplayer_overlays`, `NGHip_M_Hair_001` },
        [22] = { `multiplayer_overlays`, `NGInd_M_Hair_000` },
        [24] = { `mplowrider_overlays`, `LR_M_Hair_000` },
        [25] = { `mplowrider_overlays`, `LR_M_Hair_001` },
        [26] = { `mplowrider_overlays`, `LR_M_Hair_002` },
        [27] = { `mplowrider_overlays`, `LR_M_Hair_003` },
        [28] = { `mplowrider2_overlays`, `LR_M_Hair_004` },
        [29] = { `mplowrider2_overlays`, `LR_M_Hair_005` },
        [30] = { `mplowrider2_overlays`, `LR_M_Hair_006` },
        [31] = { `mpbiker_overlays`, `MP_Biker_Hair_000_M` },
        [32] = { `mpbiker_overlays`, `MP_Biker_Hair_001_M` },
        [33] = { `mpbiker_overlays`, `MP_Biker_Hair_002_M` },
        [34] = { `mpbiker_overlays`, `MP_Biker_Hair_003_M` },
        [35] = { `mpbiker_overlays`, `MP_Biker_Hair_004_M` },
        [36] = { `mpbiker_overlays`, `MP_Biker_Hair_005_M` },
        [37] = { `multiplayer_overlays`, `NG_M_Hair_001` },
        [38] = { `multiplayer_overlays`, `NG_M_Hair_002` },
        [39] = { `multiplayer_overlays`, `NG_M_Hair_003` },
        [40] = { `multiplayer_overlays`, `NG_M_Hair_004` },
        [41] = { `multiplayer_overlays`, `NG_M_Hair_005` },
        [42] = { `multiplayer_overlays`, `NG_M_Hair_006` },
        [43] = { `multiplayer_overlays`, `NG_M_Hair_007` },
        [44] = { `multiplayer_overlays`, `NG_M_Hair_008` },
        [45] = { `multiplayer_overlays`, `NG_M_Hair_009` },
        [46] = { `multiplayer_overlays`, `NG_M_Hair_013` },
        [47] = { `multiplayer_overlays`, `NG_M_Hair_002` },
        [48] = { `multiplayer_overlays`, `NG_M_Hair_011` },
        [49] = { `multiplayer_overlays`, `NG_M_Hair_012` },
        [50] = { `multiplayer_overlays`, `NG_M_Hair_014` },
        [51] = { `multiplayer_overlays`, `NG_M_Hair_015` },
        [52] = { `multiplayer_overlays`, `NGBea_M_Hair_000` },
        [53] = { `multiplayer_overlays`, `NGBea_M_Hair_001` },
        [54] = { `multiplayer_overlays`, `NGBus_M_Hair_000` },
        [55] = { `multiplayer_overlays`, `NGBus_M_Hair_001` },
        [56] = { `multiplayer_overlays`, `NGHip_M_Hair_000` },
        [57] = { `multiplayer_overlays`, `NGHip_M_Hair_001` },
        [58] = { `multiplayer_overlays`, `NGInd_M_Hair_000` },
        [59] = { `mplowrider_overlays`, `LR_M_Hair_000` },
        [60] = { `mplowrider_overlays`, `LR_M_Hair_001` },
        [61] = { `mplowrider_overlays`, `LR_M_Hair_002` },
        [62] = { `mplowrider_overlays`, `LR_M_Hair_003` },
        [63] = { `mplowrider2_overlays`, `LR_M_Hair_004` },
        [64] = { `mplowrider2_overlays`, `LR_M_Hair_005` },
        [65] = { `mplowrider2_overlays`, `LR_M_Hair_006` },
        [66] = { `mpbiker_overlays`, `MP_Biker_Hair_000_M` },
        [67] = { `mpbiker_overlays`, `MP_Biker_Hair_001_M` },
        [68] = { `mpbiker_overlays`, `MP_Biker_Hair_002_M` },
        [69] = { `mpbiker_overlays`, `MP_Biker_Hair_003_M` },
        [70] = { `mpbiker_overlays`, `MP_Biker_Hair_004_M` },
        [71] = { `mpbiker_overlays`, `MP_Biker_Hair_005_M` },
        [72] = { `mpgunrunning_overlays`, `MP_Gunrunning_Hair_M_000_M` },
        [73] = { `mpgunrunning_overlays`, `MP_Gunrunning_Hair_M_001_M` },
        [74] = { `mpVinewood_overlays`, `MP_Vinewood_Hair_M_000_M` },
        [75] = { `mptuner_overlays`, `MP_Tuner_Hair_001_M` },
        [76] = { `mpsecurity_overlays`, `MP_Security_Hair_001_M` },
    },
    female = {
        [0] = { `mpbeach_overlays`, `FM_Hair_Fuzz` },
        [1] = { `multiplayer_overlays`, `NG_F_Hair_001` },
        [2] = { `multiplayer_overlays`, `NG_F_Hair_002` },
        [3] = { `multiplayer_overlays`, `NG_F_Hair_003` },
        [4] = { `multiplayer_overlays`, `NG_F_Hair_004` },
        [5] = { `multiplayer_overlays`, `NG_F_Hair_005` },
        [6] = { `multiplayer_overlays`, `NG_F_Hair_006` },
        [7] = { `multiplayer_overlays`, `NG_F_Hair_007` },
        [8] = { `multiplayer_overlays`, `NG_F_Hair_008` },
        [9] = { `multiplayer_overlays`, `NG_F_Hair_009` },
        [10] = { `multiplayer_overlays`, `NG_F_Hair_010` },
        [11] = { `multiplayer_overlays`, `NG_F_Hair_011` },
        [12] = { `multiplayer_overlays`, `NG_F_Hair_012` },
        [13] = { `multiplayer_overlays`, `NG_F_Hair_013` },
        [14] = { `multiplayer_overlays`, `NG_M_Hair_014` },
        [15] = { `multiplayer_overlays`, `NG_M_Hair_015` },
        [16] = { `multiplayer_overlays`, `NGBea_F_Hair_000` },
        [17] = { `multiplayer_overlays`, `NGBea_F_Hair_001` },
        [18] = { `multiplayer_overlays`, `NG_F_Hair_007` },
        [19] = { `multiplayer_overlays`, `NGBus_F_Hair_000` },
        [20] = { `multiplayer_overlays`, `NGBus_F_Hair_001` },
        [21] = { `multiplayer_overlays`, `NGBea_F_Hair_001` },
        [22] = { `multiplayer_overlays`, `NGHip_F_Hair_000` },
        [23] = { `multiplayer_overlays`, `NGInd_F_Hair_000` },
        [25] = { `mplowrider_overlays`, `LR_F_Hair_000` },
        [26] = { `mplowrider_overlays`, `LR_F_Hair_001` },
        [27] = { `mplowrider_overlays`, `LR_F_Hair_002` },
        [28] = { `mplowrider2_overlays`, `LR_F_Hair_003` },
        [29] = { `mplowrider2_overlays`, `LR_F_Hair_003` },
        [30] = { `mplowrider2_overlays`, `LR_F_Hair_004` },
        [31] = { `mplowrider2_overlays`, `LR_F_Hair_006` },
        [32] = { `mpbiker_overlays`, `MP_Biker_Hair_000_F` },
        [33] = { `mpbiker_overlays`, `MP_Biker_Hair_001_F` },
        [34] = { `mpbiker_overlays`, `MP_Biker_Hair_002_F` },
        [35] = { `mpbiker_overlays`, `MP_Biker_Hair_003_F` },
        [36] = { `multiplayer_overlays`, `NG_F_Hair_003` },
        [37] = { `mpbiker_overlays`, `MP_Biker_Hair_006_F` },
        [38] = { `mpbiker_overlays`, `MP_Biker_Hair_004_F` },
        [39] = { `multiplayer_overlays`, `NG_F_Hair_001` },
        [40] = { `multiplayer_overlays`, `NG_F_Hair_002` },
        [41] = { `multiplayer_overlays`, `NG_F_Hair_003` },
        [42] = { `multiplayer_overlays`, `NG_F_Hair_004` },
        [43] = { `multiplayer_overlays`, `NG_F_Hair_005` },
        [44] = { `multiplayer_overlays`, `NG_F_Hair_006` },
        [45] = { `multiplayer_overlays`, `NG_F_Hair_007` },
        [46] = { `multiplayer_overlays`, `NG_F_Hair_008` },
        [47] = { `multiplayer_overlays`, `NG_F_Hair_009` },
        [48] = { `multiplayer_overlays`, `NG_F_Hair_010` },
        [49] = { `multiplayer_overlays`, `NG_F_Hair_011` },
        [50] = { `multiplayer_overlays`, `NG_F_Hair_012` },
        [51] = { `multiplayer_overlays`, `NG_F_Hair_013` },
        [52] = { `multiplayer_overlays`, `NG_M_Hair_014` },
        [53] = { `multiplayer_overlays`, `NG_M_Hair_015` },
        [54] = { `multiplayer_overlays`, `NGBea_F_Hair_000` },
        [55] = { `multiplayer_overlays`, `NGBea_F_Hair_001` },
        [56] = { `multiplayer_overlays`, `NG_F_Hair_007` },
        [57] = { `multiplayer_overlays`, `NGBus_F_Hair_000` },
        [58] = { `multiplayer_overlays`, `NGBus_F_Hair_001` },
        [59] = { `multiplayer_overlays`, `NGBea_F_Hair_001` },
        [60] = { `multiplayer_overlays`, `NGHip_F_Hair_000` },
        [61] = { `multiplayer_overlays`, `NGInd_F_Hair_000` },
        [62] = { `mplowrider_overlays`, `LR_F_Hair_000` },
        [63] = { `mplowrider_overlays`, `LR_F_Hair_001` },
        [64] = { `mplowrider_overlays`, `LR_F_Hair_002` },
        [65] = { `mplowrider2_overlays`, `LR_F_Hair_003` },
        [66] = { `mplowrider2_overlays`, `LR_F_Hair_003` },
        [67] = { `mplowrider2_overlays`, `LR_F_Hair_004` },
        [68] = { `mplowrider2_overlays`, `LR_F_Hair_006` },
        [69] = { `mpbiker_overlays`, `MP_Biker_Hair_000_F` },
        [70] = { `mpbiker_overlays`, `MP_Biker_Hair_001_F` },
        [71] = { `mpbiker_overlays`, `MP_Biker_Hair_002_F` },
        [72] = { `mpbiker_overlays`, `MP_Biker_Hair_003_F` },
        [73] = { `multiplayer_overlays`, `NG_F_Hair_003` },
        [74] = { `mpbiker_overlays`, `MP_Biker_Hair_006_F` },
        [75] = { `mpbiker_overlays`, `MP_Biker_Hair_004_F` },
        [76] = { `mpgunrunning_overlays`, `MP_Gunrunning_Hair_F_000_F` },
        [77] = { `mpgunrunning_overlays`, `MP_Gunrunning_Hair_F_001_F` },
        [78] = { `mpVinewood_overlays`, `MP_Vinewood_Hair_F_000_F` },
        [79] = { `mptuner_overlays`, `MP_Tuner_Hair_000_F` },
        [80] = { `mpsecurity_overlays`, `MP_Security_Hair_000_F` },
    },
}

local function toFloat(n)
    return (tonumber(n) or 0) + 0.0
end

local function toInt(n, default)
    local v = tonumber(n)
    if not v then return default or 0 end
    return math.floor(v)
end

local function round(num, decimals)
    local mult = 10 ^ (decimals or 1)
    return math.floor((tonumber(num) or 0) * mult + 0.5) / mult
end

---Returns 'mp_m_freemode_01', 'mp_f_freemode_01', or nil for a ped entity.
---@param ped integer
---@return string?
function BluePedsAppearance.getFreemodeModel(ped)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    local hash = GetEntityModel(ped)
    if hash == MALE_HASH then return BluePedsLogic.MALE_MODEL end
    if hash == FEMALE_HASH then return BluePedsLogic.FEMALE_MODEL end
    return nil
end

---@param ped integer
---@return boolean
function BluePedsAppearance.isFreemodePed(ped)
    return BluePedsAppearance.getFreemodeModel(ped) ~= nil
end

---Applies an illenium-compatible appearance table to a freemode ped using pure GTA natives.
---@param ped integer
---@param appearance table
---@return boolean
function BluePedsAppearance.apply(ped, appearance)
    if not ped or ped == 0 or not DoesEntityExist(ped) or type(appearance) ~= 'table' then
        return false
    end

    local pedModel = BluePedsAppearance.getFreemodeModel(ped)
    if not pedModel then return false end
    local isMale = pedModel == BluePedsLogic.MALE_MODEL

    SetPedDefaultComponentVariation(ped)

    -- 1. Head blend (heritage) must be set before overlays and face features.
    local hb = appearance.headBlend
    if type(hb) == 'table' then
        SetPedHeadBlendData(
            ped,
            toInt(hb.shapeFirst, 0),
            toInt(hb.shapeSecond, 0),
            toInt(hb.shapeThird, 0),
            toInt(hb.skinFirst, 0),
            toInt(hb.skinSecond, 0),
            toInt(hb.skinThird, 0),
            toFloat(hb.shapeMix),
            toFloat(hb.skinMix),
            toFloat(hb.thirdMix),
            false
        )
    elseif not isMale then
        SetPedHeadBlendData(ped, 45, 21, 0, 20, 15, 0, 0.3, 0.1, 0.0, false)
    else
        SetPedHeadBlendData(ped, 0, 0, 0, 0, 0, 0, 0.0, 0.0, 0.0, false)
    end

    -- 2. Face features (0..19)
    if type(appearance.faceFeatures) == 'table' then
        local ff = appearance.faceFeatures
        for i = 1, #BluePedsLogic.FACE_FEATURES do
            local key = BluePedsLogic.FACE_FEATURES[i]
            local val = ff[key]
            if val == nil and key == 'chinBoneLenght' then
                val = ff.chinBoneLength
            end
            if val ~= nil then
                SetPedFaceFeature(ped, i - 1, toFloat(val))
            end
        end
    end

    -- 3. Head overlays (0..11)
    if type(appearance.headOverlays) == 'table' then
        local overlays = appearance.headOverlays
        for i = 1, #BluePedsLogic.HEAD_OVERLAYS do
            local key = BluePedsLogic.HEAD_OVERLAYS[i]
            local ov = overlays[key]
            if type(ov) == 'table' then
                local opacity = toFloat(ov.opacity)
                local style = opacity <= 0.0 and 255 or toInt(ov.style, 0)
                SetPedHeadOverlay(ped, i - 1, style, opacity)
                local colorType = BluePedsLogic.OVERLAY_COLOR_TYPES[key] or 0
                if ov.color ~= nil then
                    SetPedHeadOverlayColor(ped, i - 1, colorType, toInt(ov.color, 0), toInt(ov.secondColor, 0))
                end
            end
        end
    end

    -- 4. Eye color
    if appearance.eyeColor ~= nil then
        SetPedEyeColor(ped, toInt(appearance.eyeColor, 0))
    end

    -- 5. Clothing components (skip 0 head and 2 hair on freemode; hair is applied below)
    if type(appearance.components) == 'table' then
        for _, comp in pairs(appearance.components) do
            if type(comp) == 'table' then
                local compId = toInt(comp.component_id, -1)
                if compId >= 0 and compId ~= 0 and compId ~= 2 then
                    SetPedComponentVariation(ped, compId, toInt(comp.drawable, 0), toInt(comp.texture, 0), 0)
                end
            end
        end
    end

    -- 6. Hair
    local hairStyle = nil
    if type(appearance.hair) == 'table' then
        hairStyle = toInt(appearance.hair.style, 0)
        SetPedComponentVariation(ped, 2, hairStyle, toInt(appearance.hair.texture, 0), 0)
        SetPedHairColor(ped, toInt(appearance.hair.color, 0), toInt(appearance.hair.highlight, 0))
    end

    -- 7. Props
    ClearAllPedProps(ped)
    if type(appearance.props) == 'table' then
        for _, prop in pairs(appearance.props) do
            if type(prop) == 'table' then
                local propId = toInt(prop.prop_id, -1)
                local drawable = toInt(prop.drawable, -1)
                if propId >= 0 then
                    if drawable == -1 then
                        ClearPedProp(ped, propId)
                    else
                        SetPedPropIndex(ped, propId, drawable, toInt(prop.texture, 0), true)
                    end
                end
            end
        end
    end

    -- 8. Decorations (automatic hair fade + tattoos) using the TARGET ped's gender
    ClearPedDecorations(ped)
    if Config.AutomaticHairFade then
        local genderKey = isMale and 'male' or 'female'
        local style = hairStyle ~= nil and hairStyle or GetPedDrawableVariation(ped, 2)
        local fade = HAIR_DECORATIONS[genderKey][style]
        if fade then
            AddPedDecorationFromHashes(ped, fade[1], fade[2])
        end
    end

    if type(appearance.tattoos) == 'table' then
        for zone, list in pairs(appearance.tattoos) do
            if zone ~= 'ZONE_HAIR' and type(list) == 'table' then
                for i = 1, #list do
                    local tattoo = list[i]
                    if type(tattoo) == 'table' and type(tattoo.collection) == 'string' then
                        local hashName = isMale and tattoo.hashMale or tattoo.hashFemale
                        if type(hashName) == 'string' and hashName ~= '' then
                            local colHash = joaat(tattoo.collection)
                            local ovHash = joaat(hashName)
                            local passes = math.max(1, math.floor((tonumber(tattoo.opacity) or 0.1) * 10 + 0.5))
                            for _ = 1, passes do
                                AddPedDecorationFromHashes(ped, colHash, ovHash)
                            end
                        end
                    end
                end
            end
        end
    end

    return true
end

---Reads an illenium-compatible appearance table from a freemode ped.
---Uses illenium-appearance when reading cache.ped so player tattoos are preserved, with a pure-native fallback.
---@param ped integer
---@return table?
function BluePedsAppearance.read(ped)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    local model = BluePedsAppearance.getFreemodeModel(ped)
    if not model then return nil end

    if ped == cache.ped and GetResourceState('illenium-appearance') == 'started' then
        local ok, app = pcall(function()
            return exports['illenium-appearance']:getPedAppearance(ped)
        end)
        if ok and type(app) == 'table' then
            app.model = model
            return app
        end
    end

    -- Pure-native read fallback
    local shapeFirst, shapeSecond, shapeThird, skinFirst, skinSecond, skinThird, shapeMix, skinMix, thirdMix =
        Citizen.InvokeNative(
            0x2746BD9D88C5C5D0,
            ped,
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueFloatInitialized(0),
            Citizen.PointerValueFloatInitialized(0),
            Citizen.PointerValueFloatInitialized(0)
        )

    local components = {}
    for i = 1, #BluePedsLogic.PED_COMPONENTS_IDS do
        local compId = BluePedsLogic.PED_COMPONENTS_IDS[i]
        components[i] = {
            component_id = compId,
            drawable = GetPedDrawableVariation(ped, compId),
            texture = GetPedTextureVariation(ped, compId),
        }
    end

    local props = {}
    for i = 1, #BluePedsLogic.PED_PROPS_IDS do
        local propId = BluePedsLogic.PED_PROPS_IDS[i]
        props[i] = {
            prop_id = propId,
            drawable = GetPedPropIndex(ped, propId),
            texture = GetPedPropTextureIndex(ped, propId),
        }
    end

    local faceFeatures = {}
    for i = 1, #BluePedsLogic.FACE_FEATURES do
        faceFeatures[BluePedsLogic.FACE_FEATURES[i]] = round(GetPedFaceFeature(ped, i - 1), 1)
    end

    local headOverlays = {}
    for i = 1, #BluePedsLogic.HEAD_OVERLAYS do
        local _, value, _, firstColor, secondColor, opacity = GetPedHeadOverlayData(ped, i - 1)
        if value == 255 then
            value = 0
            opacity = 0.0
        else
            opacity = round(opacity, 1)
        end
        headOverlays[BluePedsLogic.HEAD_OVERLAYS[i]] = {
            style = value,
            opacity = opacity,
            color = firstColor,
            secondColor = secondColor,
        }
    end

    local eyeColor = GetPedEyeColor(ped)
    if eyeColor < 0 or eyeColor > 31 then eyeColor = 0 end

    return {
        model = model,
        headBlend = {
            shapeFirst = shapeFirst or 0,
            shapeSecond = shapeSecond or 0,
            shapeThird = shapeThird or 0,
            skinFirst = skinFirst or 0,
            skinSecond = skinSecond or 0,
            skinThird = skinThird or 0,
            shapeMix = BluePedsLogic.clampNumber(round(shapeMix or 0, 2), 0.0, 1.0, 0.0),
            skinMix = BluePedsLogic.clampNumber(round(skinMix or 0, 2), 0.0, 1.0, 0.0),
            thirdMix = BluePedsLogic.clampNumber(round(thirdMix or 0, 2), 0.0, 1.0, 0.0),
        },
        faceFeatures = faceFeatures,
        headOverlays = headOverlays,
        components = components,
        props = props,
        hair = {
            style = GetPedDrawableVariation(ped, 2),
            color = GetPedHairColor(ped),
            highlight = GetPedHairHighlightColor(ped),
            texture = GetPedTextureVariation(ped, 2),
        },
        eyeColor = eyeColor,
        tattoos = {},
    }
end
