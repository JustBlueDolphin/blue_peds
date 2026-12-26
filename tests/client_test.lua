-- Run from the resource root with Lua 5.4+. Spawns peds and opens the appearance editor on a small fake client.
local MODEL = 'mp_m_freemode_01'
local peds, nextPed, targets, editorOptions, editorDone, notices = {}, 100, {}, nil, nil, {}

local target, editor = {}, {}
function target:addLocalEntity(ped, options) targets[ped] = options end
function target:removeLocalEntity(ped) targets[ped] = nil end
function editor:getPedAppearance() return { model = MODEL } end
function editor:setPlayerAppearance() end
function editor:startPlayerCustomization(cb, options) editorDone, editorOptions = cb, options end

-- A function from another resource arrives as a callable table.
local function functionRef(fn) return setmetatable({ __cfx_functionReference = 'other:1:1' }, { __call = function(_, ...) return fn(...) end }) end

local env = setmetatable({
    Config = { DefaultDistance = 50.0 },
    cache = { ped = 1 },
    vec3 = function(x, y, z) return { x = x, y = y, z = z } end,
    joaat = function(name) return name end,
    lib = {
        points = {},
        notify = function(data) notices[#notices + 1] = data.type end,
        requestModel = function(model) return model end,
        requestAnimDict = function(dict) if dict ~= 'known@dict' then error('attempted to load invalid animDict') end return dict end,
        callback = { await = function(name)
            if name == 'blue_peds:server:getState' then
                return { presets = { clerk = { id = 'clerk', label = 'Clerk', model = MODEL } }, worldPeds = {}, overrides = {} }
            end
            return { ok = true, preset = { id = 'clerk' } }
        end },
    },
    exports = setmetatable({ ox_target = target, ['illenium-appearance'] = editor }, { __call = function() end }),
    BluePedsAppearance = { apply = function() return true end, getFreemodeModel = function() return MODEL end },
    GetResourceState = function() return 'started' end,
    GetCurrentResourceName = function() return 'blue_peds' end,
    GetInvokingResource = function() return 'other' end,
    GetGameTimer = function() return 0 end,
    CreateThread = function(fn) fn() end, Wait = function() end,
    RegisterNetEvent = function() end, AddEventHandler = function() end, TriggerEvent = function() end,
    PlayerPedId = function() return 1 end, IsPedInAnyVehicle = function() return false end,
    GetEntityCoords = function() return { x = 0, y = 0, z = 0 } end, GetEntityHeading = function() return 0 end,
    GetEntityHealth = function() return 200 end, GetPedArmour = function() return 0 end,
    DoesEntityExist = function(ped) return ped == 1 or peds[ped] ~= nil end,
    CreatePed = function() nextPed = nextPed + 1 peds[nextPed] = {} return nextPed end,
    DeleteEntity = function(ped) peds[ped] = nil end,
    HasAnimDictLoaded = function(dict) return dict == 'known@dict' end,
    TaskPlayAnim = function(ped, dict) peds[ped].dict = dict end,
}, { __index = function(_, name) return _G[name] or name:find('^%u') and function() end or nil end })
for _, path in ipairs({ 'shared/logic.lua', 'client/api.lua', 'client/customizer.lua' }) do assert(loadfile(path, 't', env))() end
local BluePeds = env.BluePeds
local here = { x = 1, y = 2, z = 3, w = 90 }

-- 1. A mistyped animation may not break the ped, or the loop that shows every other ped.
local ped = BluePeds.spawnPed('clerk', here, { animDict = 'wrong@dict', animName = 'idle' })
assert(ped and peds[ped], 'the ped appears without its animation')
assert(BluePeds.despawnPed(ped) and not next(peds), 'and it can be removed')
ped = BluePeds.spawnPed('clerk', here, { anim = { dict = 'known@dict', name = 'idle' } })
assert(peds[ped].dict == 'known@dict')
BluePeds.despawnPed(ped)

-- 2. Functions given by another resource keep working.
local calls, points = {}, {}
local function note(name) return functionRef(function() calls[#calls + 1] = name end) end
env.lib.points.new = function(point) points[#points + 1] = point return point end
BluePeds.registerPoint({
    presetId = 'clerk', coords = here, onSpawn = note('spawn'), onDespawn = note('despawn'),
    target = { { label = 'Talk', onSelect = note('select') } },
}, 'other')
points[1]:onEnter()
local _, options = next(targets)
assert(pcall(options[1].onSelect), 'the target option can be called')
points[1]:onExit()
assert(table.concat(calls, ' ') == 'spawn select despawn', 'hooks ran: ' .. table.concat(calls, ' '))
assert(not next(peds))

-- 3. The editor page reads these lists while drawing, and only shows its exit button when asked to.
local finished
assert(env.BluePedsCustomizer.open(BluePeds.getPreset('clerk'), functionRef(function(saved) finished = saved end)))
assert(editorOptions.componentConfig and editorOptions.componentConfig.masks, 'clothing list for the editor')
assert(editorOptions.propConfig and editorOptions.propConfig.hats, 'prop list for the editor')
assert(editorOptions.enableExit == true, 'exit button in the editor')
editorDone({ model = MODEL })
assert(finished == true and not env.BluePedsCustomizer.isActive(), 'the caller hears that it was saved')
print('client_test: all passed')
