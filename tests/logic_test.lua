-- Unit tests for shared/logic.lua
-- Run from the blue_peds folder: lua tests/logic_test.lua (or via fengari / lupa)
dofile('shared/logic.lua')

-- 1. Model validation & normalization
assert(BluePedsLogic.isFreemodeModel('mp_m_freemode_01') == true, 'male model valid')
assert(BluePedsLogic.isFreemodeModel('mp_f_freemode_01') == true, 'female model valid')
assert(BluePedsLogic.isFreemodeModel('a_m_m_business_01') == false, 'non-freemode invalid')
assert(BluePedsLogic.isFreemodeModel(nil) == false, 'nil invalid')

assert(BluePedsLogic.normalizeModel('male') == 'mp_m_freemode_01', 'male shorthand')
assert(BluePedsLogic.normalizeModel('F') == 'mp_f_freemode_01', 'female shorthand')
assert(BluePedsLogic.normalizeModel(' MP_F_FREEMODE_01 ') == 'mp_f_freemode_01', 'trimmed uppercase')
assert(BluePedsLogic.normalizeModel('s_m_y_cop_01') == nil, 'non-mp returns nil')

-- 2. ID sanitization
assert(BluePedsLogic.sanitizeId('DMV Clerk!') == 'dmv_clerk', 'slugify spaces & punctuation')
assert(BluePedsLogic.sanitizeId('__my--Ped_01__') == 'my--ped_01', 'trim edge separators')
assert(BluePedsLogic.sanitizeId('   ') == nil, 'blank rejected')
assert(BluePedsLogic.sanitizeId(string.rep('a', 65)) == nil, 'over 64 chars rejected')

-- 3. Default appearances
local maleApp = BluePedsLogic.defaultAppearance('mp_m_freemode_01')
assert(maleApp.model == 'mp_m_freemode_01', 'male default model')
assert(#maleApp.components == 12, '12 components')
assert(#maleApp.props == 5, '5 props')
assert(maleApp.headBlend.shapeFirst == 0, 'male headBlend')

local femaleApp = BluePedsLogic.defaultAppearance('mp_f_freemode_01')
assert(femaleApp.model == 'mp_f_freemode_01', 'female default model')
assert(femaleApp.headBlend.shapeFirst == 45, 'female headBlend')

-- 4. Preset validation
local preset, err = BluePedsLogic.validatePreset({
    id = 'DMV Clerk',
    label = '  DMV Front Desk  ',
    model = 'female',
    notes = 'City Hall',
})
assert(preset ~= nil, tostring(err))
assert(preset.id == 'dmv_clerk', 'preset id sanitized')
assert(preset.label == 'DMV Front Desk', 'preset label trimmed')
assert(preset.model == 'mp_f_freemode_01', 'preset model normalized')
assert(preset.appearance.model == 'mp_f_freemode_01', 'appearance model matches')

local badPreset = BluePedsLogic.validatePreset({ id = 'bad', model = 'a_m_m_business_01' })
assert(badPreset == nil, 'non-freemode preset rejected')

-- 5. World ped validation
local presets = { [preset.id] = preset }
local wp, wpErr = BluePedsLogic.validateWorldPed({
    id = 'PD Reception',
    label = 'Reception',
    presetId = 'dmv_clerk',
    coords = { x = 10.5, y = -20.0, z = 30.0, w = 180.0 },
    distance = 400, -- clamped to 250
    scenario = 'WORLD_HUMAN_CLIPBOARD',
}, presets)
assert(wp ~= nil, tostring(wpErr))
assert(wp.id == 'pd_reception', 'world ped id sanitized')
assert(wp.distance == 250.0, 'distance clamped')
assert(wp.frozen == true and wp.invincible == true and wp.enabled == true, 'defaults true')

local badWp = BluePedsLogic.validateWorldPed({
    id = 'missing_ref',
    presetId = 'does_not_exist',
    coords = { x = 0, y = 0, z = 0, w = 0 },
}, presets)
assert(badWp == nil, 'world ped with unknown preset rejected')

-- 6. Override validation & matching
local ov1, ovErr = BluePedsLogic.validateOverride({
    id = 'clerk_a',
    label = 'Clerk A',
    presetId = 'dmv_clerk',
    coords = { x = 100.0, y = 200.0, z = 30.0 },
    radius = 4.0,
}, presets)
assert(ov1 ~= nil, tostring(ovErr))

local ov2 = BluePedsLogic.validateOverride({
    id = 'clerk_b',
    label = 'Clerk B',
    presetId = 'dmv_clerk',
    coords = { x = 101.0, y = 200.0, z = 30.0 },
    radius = 4.0,
}, presets)

local overrides = { [ov1.id] = ov1, [ov2.id] = ov2 }

-- Closer to clerk_b
local matchedRule, matchedPreset = BluePedsLogic.matchOverride('mp_f_freemode_01', { x = 100.9, y = 200.0, z = 30.0 }, overrides, presets)
assert(matchedRule and matchedRule.id == 'clerk_b', 'picks closest override')
assert(matchedPreset and matchedPreset.id == 'dmv_clerk', 'returns matching preset')

-- Wrong gender does not match
local wrongGender = BluePedsLogic.matchOverride('mp_m_freemode_01', { x = 100.9, y = 200.0, z = 30.0 }, overrides, presets)
assert(wrongGender == nil, 'wrong freemode gender ignored')

-- Outside radius does not match
local tooFar = BluePedsLogic.matchOverride('mp_f_freemode_01', { x = 120.0, y = 200.0, z = 30.0 }, overrides, presets)
assert(tooFar == nil, 'outside radius ignored')

-- Disabled rule skipped
ov2.enabled = false
local fallbackRule = BluePedsLogic.matchOverride('mp_f_freemode_01', { x = 100.9, y = 200.0, z = 30.0 }, overrides, presets)
assert(fallbackRule and fallbackRule.id == 'clerk_a', 'disabled override skipped')

-- 7. Reference counts
local wCount, oCount = BluePedsLogic.countPresetReferences('dmv_clerk', { [wp.id] = wp }, overrides)
assert(wCount == 1 and oCount == 2, 'counts references accurately')

print('blue_peds logic_test: all passed')
