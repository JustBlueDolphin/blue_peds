-- World-placed MP ped streaming (via ox_lib points) and third-party script override watcher.
BluePedsWorld = {}

local worldHandles = {}   -- [worldId] = { point, ped, data }
local overrideApplied = {} -- [ped] = { ruleId, presetVersion }
local watcherRunning = false

local function despawnWorldEntry(id, entry)
    if entry.ped then
        local ped = entry.ped
        entry.ped = nil
        TriggerEvent('blue_peds:client:worldPedDespawned', id, ped)
        BluePeds.despawnPed(ped)
    end
end

function BluePeds.removeWorldPed(id)
    local entry = worldHandles[id]
    if not entry then return end
    worldHandles[id] = nil
    despawnWorldEntry(id, entry)
    if entry.point then
        entry.point:remove()
        entry.point = nil
    end
end

function BluePeds.syncWorldPed(id)
    BluePeds.removeWorldPed(id)
    local wp = BluePeds.worldPeds[id]
    if not wp or wp.enabled == false then return end
    if not BluePeds.presets[wp.presetId] then return end

    local entry = {
        data = wp,
        ped = nil,
        point = nil,
    }

    local pt = lib.points.new({
        coords = vec3(wp.coords.x, wp.coords.y, wp.coords.z),
        distance = wp.distance or Config.DefaultDistance or 50.0,
    })

    function pt:onEnter()
        if entry.ped and DoesEntityExist(entry.ped) then return end
        local latest = BluePeds.worldPeds[id]
        if not latest or latest.enabled == false then return end

        local ped = BluePeds.spawnPed(latest.presetId, latest.coords, {
            heading = latest.coords.w,
            scenario = latest.scenario,
            animDict = latest.animDict,
            animName = latest.animName,
            animFlag = latest.animFlag,
            frozen = latest.frozen,
            invincible = latest.invincible,
            blockEvents = latest.blockEvents,
        }, GetCurrentResourceName())

        if not ped then return end
        -- The world ped was edited or deleted while it spawned: this entry is gone, so drop the ped.
        if worldHandles[id] ~= entry then
            BluePeds.despawnPed(ped)
            return
        end
        entry.ped = ped
        TriggerEvent('blue_peds:client:worldPedSpawned', id, ped, BluePedsLogic.deepCopy(latest))
    end

    function pt:onExit()
        despawnWorldEntry(id, entry)
    end

    entry.point = pt
    worldHandles[id] = entry
end

function BluePeds.onWorldPresetUpdated(presetId)
    local preset = BluePeds.presets[presetId]
    if not preset then return end

    for id, entry in pairs(worldHandles) do
        local wp = BluePeds.worldPeds[id]
        if wp and wp.presetId == presetId then
            if entry.ped and DoesEntityExist(entry.ped) then
                if BluePedsAppearance.getFreemodeModel(entry.ped) == preset.model then
                    BluePedsAppearance.apply(entry.ped, preset.appearance)
                else
                    BluePeds.syncWorldPed(id)
                end
            end
        end
    end
end

local function hasEnabledOverrides()
    for _, rule in pairs(BluePeds.overrides) do
        if rule.enabled ~= false and BluePeds.presets[rule.presetId] then
            return true
        end
    end
    return false
end

-- Rules have radii of at most 50 m, so nothing can match farther than this from the player.
local OVERRIDE_SCAN_RANGE = 450.0

local function scanOverridesOnce()
    -- Prune first, so a recycled handle near a rule is never mistaken for an already-dressed ped.
    for ped in pairs(overrideApplied) do
        if not DoesEntityExist(ped) then
            overrideApplied[ped] = nil
        end
    end

    local myCoords = GetEntityCoords(cache.ped)
    local near = false
    for _, rule in pairs(BluePeds.overrides) do
        local c = rule.coords
        if rule.enabled ~= false and c and #(myCoords - vec3(c.x, c.y, c.z)) < OVERRIDE_SCAN_RANGE then
            near = true
            break
        end
    end
    if not near then return end

    local pool = GetGamePool('CPed')
    for i = 1, #pool do
        local ped = pool[i]
        if ped ~= 0 and DoesEntityExist(ped) and not IsPedAPlayer(ped) and not BluePeds.isManagedPed(ped) then
            local pedModel = BluePedsAppearance.getFreemodeModel(ped)
            if pedModel then
                local rule, preset = BluePedsLogic.matchOverride(pedModel, GetEntityCoords(ped), BluePeds.overrides, BluePeds.presets)
                if rule and preset then
                    local applied = overrideApplied[ped]
                    local ver = preset.version or 0
                    if not applied or applied.ruleId ~= rule.id or applied.presetVersion ~= ver then
                        if BluePedsAppearance.apply(ped, preset.appearance) then
                            overrideApplied[ped] = { ruleId = rule.id, presetVersion = ver }
                        end
                    end
                end
            end
        end
    end
end

local function ensureOverrideWatcher()
    if watcherRunning or not hasEnabledOverrides() then return end
    watcherRunning = true

    CreateThread(function()
        while watcherRunning do
            if not hasEnabledOverrides() then
                watcherRunning = false
                break
            end
            scanOverridesOnce()
            Wait(Config.OverrideScanMs or 1500)
        end
    end)
end

function BluePeds.onOverridesChanged()
    if hasEnabledOverrides() then
        scanOverridesOnce()
        ensureOverrideWatcher()
    else
        watcherRunning = false
    end
end

function BluePeds.onStateLoaded()
    for id in pairs(BluePeds.worldPeds) do
        BluePeds.syncWorldPed(id)
    end
    BluePeds.onOverridesChanged()
end

function BluePedsWorld.reloadAll()
    for id in pairs(worldHandles) do
        BluePeds.removeWorldPed(id)
    end
    overrideApplied = {}
    BluePeds.onStateLoaded()
end

---Finds the closest non-player freemode ped (excluding blue_peds managed peds) within maxDist meters.
---@param maxDist? number
---@return integer? ped, string? model, vector3? coords, number? dist
function BluePedsWorld.findNearestExternalFreemodePed(maxDist)
    local limit = tonumber(maxDist) or 15.0
    local myCoords = GetEntityCoords(cache.ped)
    local pool = GetGamePool('CPed')

    local bestPed, bestModel, bestCoords, bestDist = nil, nil, nil, limit
    for i = 1, #pool do
        local ped = pool[i]
        if ped ~= 0 and DoesEntityExist(ped) and not IsPedAPlayer(ped) and not BluePeds.isManagedPed(ped) then
            local model = BluePedsAppearance.getFreemodeModel(ped)
            if model then
                local coords = GetEntityCoords(ped)
                local d = #(coords - myCoords)
                if d <= bestDist then
                    bestPed = ped
                    bestModel = model
                    bestCoords = coords
                    bestDist = d
                end
            end
        end
    end

    return bestPed, bestModel, bestCoords, bestDist
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    watcherRunning = false
    for id in pairs(worldHandles) do
        BluePeds.removeWorldPed(id)
    end
end)

exports('getWorldPedEntity', function(id)
    local slug = BluePedsLogic.sanitizeId(id)
    local entry = slug and worldHandles[slug] or nil
    if entry and entry.ped and DoesEntityExist(entry.ped) then
        return entry.ped
    end
    return nil
end)
