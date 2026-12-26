-- Client preset state store, ped spawning/streaming API, live preset refresh, and exports.
BluePeds = {
    ready = false,
    isAdmin = false,
    presets = {},
    worldPeds = {},
    overrides = {},
}

-- Tracked peds spawned or styled through blue_peds so live preset edits immediately refresh them,
-- and so peds/points created by another resource are cleaned up if that resource stops.
local trackedPeds = {}   -- [ped] = { presetId, owner, managed, hasTarget }
local trackedPoints = {} -- [pointId] = { point, ped, opts, owner }
local nextPointId = 0

local function hasOxTarget()
    return GetResourceState('ox_target') == 'started'
end

function BluePeds.awaitReady(timeoutMs)
    if BluePeds.ready then return true end
    local deadline = GetGameTimer() + (tonumber(timeoutMs) or 10000)
    while not BluePeds.ready and GetGameTimer() < deadline do
        Wait(50)
    end
    return BluePeds.ready
end

function BluePeds.isManagedPed(ped)
    return trackedPeds[ped] ~= nil and trackedPeds[ped].managed == true
end

function BluePeds.getPreset(id)
    local slug = BluePedsLogic.sanitizeId(id)
    return slug and BluePeds.presets[slug] or nil
end

function BluePeds.applyBehavior(ped, opts)
    if not ped or ped == 0 or not DoesEntityExist(ped) or type(opts) ~= 'table' then return end

    if opts.invincible ~= false then
        SetEntityInvincible(ped, true)
    else
        SetEntityInvincible(ped, false)
    end

    if opts.blockEvents ~= false then
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetPedFleeAttributes(ped, 0, false)
        SetPedCombatAttributes(ped, 46, true)
        SetPedSeeingRange(ped, 0.0)
        SetPedHearingRange(ped, 0.0)
    end

    if opts.ragdoll == false or opts.frozen ~= false then
        SetPedCanRagdoll(ped, false)
    end

    if opts.frozen ~= false then
        FreezeEntityPosition(ped, true)
    else
        FreezeEntityPosition(ped, false)
    end

    if type(opts.anim) == 'table' and type(opts.anim.dict) == 'string' and opts.anim.dict ~= '' and type(opts.anim.name) == 'string' and opts.anim.name ~= '' then
        -- ox_lib raises an error for a dict that does not exist, which would end the loop behind every placed ped.
        pcall(lib.requestAnimDict, opts.anim.dict, 5000)
        if HasAnimDictLoaded(opts.anim.dict) then
            TaskPlayAnim(ped, opts.anim.dict, opts.anim.name, 8.0, -8.0, -1, tonumber(opts.anim.flag) or 1, 0.0, false, false, false)
            -- The running task keeps its own reference, so the anim keeps playing.
            RemoveAnimDict(opts.anim.dict)
        end
    elseif type(opts.animDict) == 'string' and opts.animDict ~= '' and type(opts.animName) == 'string' and opts.animName ~= '' then
        pcall(lib.requestAnimDict, opts.animDict, 5000)
        if HasAnimDictLoaded(opts.animDict) then
            TaskPlayAnim(ped, opts.animDict, opts.animName, 8.0, -8.0, -1, tonumber(opts.animFlag) or 1, 0.0, false, false, false)
            RemoveAnimDict(opts.animDict)
        end
    elseif type(opts.scenario) == 'string' and opts.scenario ~= '' then
        TaskStartScenarioInPlace(ped, opts.scenario, 0, true)
    end
end

---Applies a saved preset to an existing mp_m_freemode_01 / mp_f_freemode_01 ped.
---@param ped integer
---@param presetId string
---@return boolean
function BluePeds.applyPreset(ped, presetId)
    BluePeds.awaitReady(5000)
    local preset = BluePeds.getPreset(presetId)
    if not preset then return false end
    if not ped or ped == 0 or not DoesEntityExist(ped) then return false end

    local pedModel = BluePedsAppearance.getFreemodeModel(ped)
    if pedModel ~= preset.model then
        print(('[blue_peds] applyPreset(%s): ped model %s does not match preset model %s'):format(
            preset.id, tostring(pedModel), preset.model
        ))
        return false
    end

    local ok = BluePedsAppearance.apply(ped, preset.appearance)
    if ok then
        local existing = trackedPeds[ped]
        trackedPeds[ped] = {
            presetId = preset.id,
            owner = existing and existing.owner or (GetInvokingResource() or GetCurrentResourceName()),
            managed = existing and existing.managed or false,
            hasTarget = existing and existing.hasTarget or false,
        }
    end
    return ok
end

---Spawns a freemode ped using a saved preset id and applies its appearance and optional behavior/target.
---@param presetId string
---@param coords vector3|vector4|table
---@param opts? table
---@return integer? ped
function BluePeds.spawnPed(presetId, coords, opts, explicitOwner)
    BluePeds.awaitReady(5000)
    local preset = BluePeds.getPreset(presetId)
    if not preset then
        print(('[blue_peds] spawnPed: unknown preset "%s"'):format(tostring(presetId)))
        return nil
    end

    local c = BluePedsLogic.normalizeCoords(coords, true)
    if not c then
        print(('[blue_peds] spawnPed(%s): invalid coords'):format(preset.id))
        return nil
    end

    opts = type(opts) == 'table' and opts or {}
    local heading = tonumber(opts.heading) or c.w or 0.0
    local z = opts.minusOne and (c.z - 1.0) or c.z
    local modelHash = joaat(preset.model)

    if not pcall(lib.requestModel, modelHash, 5000) then
        print(('[blue_peds] spawnPed(%s): failed to load model %s'):format(preset.id, preset.model))
        return nil
    end

    local networked = opts.networked == true
    local ped = CreatePed(4, modelHash, c.x, c.y, z, heading + 0.0, networked, false)
    SetModelAsNoLongerNeeded(modelHash)

    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return nil
    end

    BluePedsAppearance.apply(ped, preset.appearance)
    BluePeds.applyBehavior(ped, opts)

    local hasTarget = false
    if type(opts.target) == 'table' and #opts.target > 0 and hasOxTarget() then
        exports.ox_target:addLocalEntity(ped, opts.target)
        hasTarget = true
    end

    local owner = explicitOwner or GetInvokingResource() or GetCurrentResourceName()
    trackedPeds[ped] = {
        presetId = preset.id,
        owner = owner,
        managed = true,
        hasTarget = hasTarget,
    }

    return ped
end

---Cleanly despawns a ped created by blue_peds.
---@param ped integer
---@return boolean
function BluePeds.despawnPed(ped)
    if not ped or ped == 0 then return false end
    local info = trackedPeds[ped]
    trackedPeds[ped] = nil

    if DoesEntityExist(ped) then
        if info and info.hasTarget and hasOxTarget() then
            pcall(function()
                exports.ox_target:removeLocalEntity(ped)
            end)
        end
        DeleteEntity(ped)
        return true
    end
    return false
end

---Registers a distance-streamed ped using ox_lib's lib.points.
---@param opts table
---@param explicitOwner? string
---@return string? handleId
function BluePeds.registerPoint(opts, explicitOwner)
    if type(opts) ~= 'table' then return nil end
    local presetId = BluePedsLogic.sanitizeId(opts.presetId or opts.preset)
    local coords = BluePedsLogic.normalizeCoords(opts.coords, true)
    if not presetId or not coords then return nil end

    nextPointId = nextPointId + 1
    local handleId = 'pt_' .. tostring(nextPointId)
    local owner = explicitOwner or GetInvokingResource() or GetCurrentResourceName()
    local distance = tonumber(opts.distance) or Config.DefaultDistance or 50.0

    local entry = {
        id = handleId,
        presetId = presetId,
        opts = opts,
        owner = owner,
        ped = nil,
        point = nil,
    }

    local pt = lib.points.new({
        coords = vec3(coords.x, coords.y, coords.z),
        distance = distance,
    })

    function pt:onEnter()
        if entry.ped and DoesEntityExist(entry.ped) then return end
        local ped = BluePeds.spawnPed(entry.presetId, coords, opts, owner)
        if not ped then return end
        -- The point was removed while the ped spawned.
        if trackedPoints[handleId] ~= entry then
            BluePeds.despawnPed(ped)
            return
        end
        entry.ped = ped
        if opts.onSpawn then -- a function from another resource is a callable table, not a 'function'
            pcall(opts.onSpawn, ped)
        end
    end

    function pt:onExit()
        if not entry.ped then return end
        local ped = entry.ped
        entry.ped = nil
        if opts.onDespawn then
            pcall(opts.onDespawn, ped)
        end
        BluePeds.despawnPed(ped)
    end

    entry.point = pt
    trackedPoints[handleId] = entry
    return handleId
end

function BluePeds.removePoint(handleId)
    local entry = trackedPoints[handleId]
    if not entry then return false end
    trackedPoints[handleId] = nil

    if entry.ped then
        local ped = entry.ped
        entry.ped = nil
        if entry.opts.onDespawn then
            pcall(entry.opts.onDespawn, ped)
        end
        BluePeds.despawnPed(ped)
    end

    if entry.point then
        entry.point:remove()
        entry.point = nil
    end

    return true
end

---Refreshes every currently spawned ped using the given presetId (e.g. after editing in /peds).
function BluePeds.refreshPresetPeds(presetId)
    local preset = BluePeds.presets[presetId]
    if not preset then return end

    for ped, info in pairs(trackedPeds) do
        if info.presetId == presetId then
            if DoesEntityExist(ped) then
                if BluePedsAppearance.getFreemodeModel(ped) == preset.model then
                    BluePedsAppearance.apply(ped, preset.appearance)
                end
            else
                trackedPeds[ped] = nil
            end
        end
    end

    -- Also refresh any tracked point whose ped's model changed (e.g. male <-> female)
    for _, entry in pairs(trackedPoints) do
        if entry.presetId == presetId and entry.ped and DoesEntityExist(entry.ped) then
            if BluePedsAppearance.getFreemodeModel(entry.ped) ~= preset.model then
                entry.point:onExit()
                entry.point:onEnter()
            end
        end
    end
end

-- Initial state sync from server
CreateThread(function()
    local state = lib.callback.await('blue_peds:server:getState', false)
    if type(state) == 'table' then
        BluePeds.presets = state.presets or {}
        BluePeds.worldPeds = state.worldPeds or {}
        BluePeds.overrides = state.overrides or {}
        BluePeds.isAdmin = state.isAdmin == true
    end
    BluePeds.ready = true

    if BluePeds.onStateLoaded then
        BluePeds.onStateLoaded()
    end
    TriggerEvent('blue_peds:client:ready')
end)

RegisterNetEvent('blue_peds:client:presetUpdated', function(preset)
    if type(preset) ~= 'table' or not preset.id then return end
    BluePeds.presets[preset.id] = preset
    BluePeds.refreshPresetPeds(preset.id)
    if BluePeds.onWorldPresetUpdated then
        BluePeds.onWorldPresetUpdated(preset.id)
    end
    if BluePeds.onOverridesChanged then
        BluePeds.onOverridesChanged()
    end
end)

RegisterNetEvent('blue_peds:client:presetDeleted', function(id)
    if not id then return end
    BluePeds.presets[id] = nil
    if BluePeds.onOverridesChanged then
        BluePeds.onOverridesChanged()
    end
end)

RegisterNetEvent('blue_peds:client:worldPedUpdated', function(wp)
    if type(wp) ~= 'table' or not wp.id then return end
    BluePeds.worldPeds[wp.id] = wp
    if BluePeds.syncWorldPed then
        BluePeds.syncWorldPed(wp.id)
    end
end)

RegisterNetEvent('blue_peds:client:worldPedDeleted', function(id)
    if not id then return end
    BluePeds.worldPeds[id] = nil
    if BluePeds.removeWorldPed then
        BluePeds.removeWorldPed(id)
    end
end)

RegisterNetEvent('blue_peds:client:overrideUpdated', function(ov)
    if type(ov) ~= 'table' or not ov.id then return end
    BluePeds.overrides[ov.id] = ov
    if BluePeds.onOverridesChanged then
        BluePeds.onOverridesChanged()
    end
end)

RegisterNetEvent('blue_peds:client:overrideDeleted', function(id)
    if not id then return end
    BluePeds.overrides[id] = nil
    if BluePeds.onOverridesChanged then
        BluePeds.onOverridesChanged()
    end
end)

-- Automatic cleanup when calling resources (or blue_peds itself) stop
AddEventHandler('onResourceStop', function(resourceName)
    local isSelf = resourceName == GetCurrentResourceName()

    for handleId, entry in pairs(trackedPoints) do
        if isSelf or entry.owner == resourceName then
            BluePeds.removePoint(handleId)
        end
    end

    for ped, info in pairs(trackedPeds) do
        if isSelf or info.owner == resourceName then
            if info.managed then
                BluePeds.despawnPed(ped)
            else
                trackedPeds[ped] = nil
            end
        end
    end
end)

-- Client exports
exports('isReady', function()
    return BluePeds.ready
end)

exports('awaitReady', function(timeoutMs)
    return BluePeds.awaitReady(timeoutMs)
end)

exports('getPreset', function(id)
    BluePeds.awaitReady(5000)
    local p = BluePeds.getPreset(id)
    return p and BluePedsLogic.deepCopy(p) or nil
end)

exports('getPresets', function()
    BluePeds.awaitReady(5000)
    return BluePedsLogic.deepCopy(BluePeds.presets)
end)

exports('getModel', function(id)
    BluePeds.awaitReady(5000)
    local p = BluePeds.getPreset(id)
    return p and p.model or nil
end)

exports('applyAppearance', function(ped, appearance)
    return BluePedsAppearance.apply(ped, appearance)
end)

exports('readAppearance', function(ped)
    return BluePedsAppearance.read(ped)
end)

exports('applyPreset', function(ped, presetId)
    return BluePeds.applyPreset(ped, presetId)
end)

exports('spawnPed', function(presetId, coords, opts)
    return BluePeds.spawnPed(presetId, coords, opts, GetInvokingResource() or GetCurrentResourceName())
end)

exports('despawnPed', function(ped)
    return BluePeds.despawnPed(ped)
end)

exports('registerPoint', function(opts)
    return BluePeds.registerPoint(opts, GetInvokingResource() or GetCurrentResourceName())
end)

exports('removePoint', function(handleId)
    return BluePeds.removePoint(handleId)
end)
