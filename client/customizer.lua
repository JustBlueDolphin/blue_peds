-- Safe illenium-appearance customization wrapper for MP male/female presets.
-- Snapshots the admin's own appearance before opening the editor and guarantees restoration on save, cancel, error, or stop.
BluePedsCustomizer = {}

local activeSession = nil

local function hasIllenium()
    return GetResourceState('illenium-appearance') == 'started'
end

function BluePedsCustomizer.isAvailable()
    return hasIllenium()
end

function BluePedsCustomizer.isActive()
    return activeSession ~= nil
end

local function restoreAdmin(session)
    if not session or session.restored then return end
    session.restored = true

    if hasIllenium() and type(session.originalAppearance) == 'table' then
        pcall(function()
            exports['illenium-appearance']:setPlayerAppearance(session.originalAppearance)
        end)
    end

    Wait(100)
    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        if session.originalCoords then
            SetEntityCoordsNoOffset(ped, session.originalCoords.x, session.originalCoords.y, session.originalCoords.z, false, false, false)
            SetEntityHeading(ped, session.originalHeading or 0.0)
        end
        if session.originalHealth then
            SetEntityHealth(ped, session.originalHealth)
        end
        if session.originalArmor then
            SetPedArmour(ped, session.originalArmor)
        end
    end
end

---Opens illenium-appearance's full customizer to edit a preset's appearance without modifying the player's saved character.
---@param preset table  -- { id, label, model, appearance, notes }
---@param onComplete? fun(saved: boolean, updatedPreset?: table)
---@return boolean started
function BluePedsCustomizer.open(preset, onComplete)
    if activeSession then
        lib.notify({ title = 'Blue Peds', description = 'A customization session is already active.', type = 'error' })
        return false
    end

    if not hasIllenium() then
        lib.notify({
            title = 'Blue Peds',
            description = 'illenium-appearance is not started. You can still clone your current ped or import appearance JSON.',
            type = 'error',
        })
        return false
    end

    local model = BluePedsLogic.normalizeModel(preset.model)
    if not model then
        lib.notify({ title = 'Blue Peds', description = 'Preset must use mp_m_freemode_01 or mp_f_freemode_01.', type = 'error' })
        return false
    end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        lib.notify({ title = 'Blue Peds', description = 'Exit your vehicle before customizing a ped preset.', type = 'error' })
        return false
    end

    local originalAppearance = exports['illenium-appearance']:getPedAppearance(ped)
    if type(originalAppearance) ~= 'table' then
        lib.notify({ title = 'Blue Peds', description = 'Could not snapshot your current appearance.', type = 'error' })
        return false
    end

    local session = {
        preset = BluePedsLogic.deepCopy(preset),
        originalAppearance = BluePedsLogic.deepCopy(originalAppearance),
        originalCoords = GetEntityCoords(ped),
        originalHeading = GetEntityHeading(ped),
        originalHealth = GetEntityHealth(ped),
        originalArmor = GetPedArmour(ped),
        restored = false,
    }
    activeSession = session

    local startingAppearance = BluePedsLogic.normalizeAppearance(preset.appearance, model) or BluePedsLogic.defaultAppearance(model)
    startingAppearance.model = model

    -- Temporarily apply the preset's MP model and appearance to the admin ped for editing.
    local okApply, errApply = pcall(function()
        exports['illenium-appearance']:setPlayerAppearance(startingAppearance)
    end)

    if not okApply then
        print(('[blue_peds] Failed to load preset into customizer: %s'):format(tostring(errApply)))
        restoreAdmin(session)
        activeSession = nil
        lib.notify({ title = 'Blue Peds', description = 'Failed to prepare preset in editor.', type = 'error' })
        return false
    end

    Wait(250)

    local config = {
        ped = false,
        headBlend = true,
        faceFeatures = true,
        headOverlays = true,
        components = true,
        -- The editor page reads both lists while drawing: without them it goes blank and keeps the mouse.
        componentConfig = { masks = true, upperBody = true, lowerBody = true, bags = true, shoes = true, scarfAndChains = true, bodyArmor = true, shirts = true, decals = true, jackets = true },
        props = true,
        propConfig = { hats = true, glasses = true, ear = true, watches = true, bracelets = true },
        tattoos = true,
        enableExit = true,
    }

    local okOpen, errOpen = pcall(function()
        exports['illenium-appearance']:startPlayerCustomization(function(resultAppearance)
            CreateThread(function()
                local saved = false
                local savedPreset = nil

                if type(resultAppearance) == 'table' then
                    resultAppearance.model = model
                    local res = lib.callback.await('blue_peds:server:savePreset', false, {
                        id = session.preset.id,
                        label = session.preset.label,
                        model = model,
                        appearance = resultAppearance,
                        notes = session.preset.notes or '',
                    })
                    if res and res.ok then
                        saved = true
                        savedPreset = res.preset
                        lib.notify({
                            title = 'Blue Peds',
                            description = ('Saved preset "%s" (%s).'):format(session.preset.label, session.preset.id),
                            type = 'success',
                        })
                    else
                        lib.notify({
                            title = 'Blue Peds',
                            description = (res and res.error) or 'Failed to save preset.',
                            type = 'error',
                        })
                    end
                else
                    lib.notify({
                        title = 'Blue Peds',
                        description = 'Customization cancelled. Your character has been restored.',
                        type = 'inform',
                    })
                end

                restoreAdmin(session)
                activeSession = nil

                if onComplete then
                    pcall(onComplete, saved, savedPreset)
                end
            end)
        end, config)
    end)

    if not okOpen then
        print(('[blue_peds] Failed to open illenium-appearance customizer: %s'):format(tostring(errOpen)))
        restoreAdmin(session)
        activeSession = nil
        lib.notify({ title = 'Blue Peds', description = 'Could not open illenium-appearance editor.', type = 'error' })
        return false
    end

    return true
end

-- Safety net: if blue_peds is restarted mid-edit, restore the admin's character immediately.
AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() and activeSession then
        restoreAdmin(activeSession)
        activeSession = nil
    end
end)

exports('openCustomizer', function(presetId, onComplete)
    BluePeds.awaitReady(5000)
    local isAdmin = lib.callback.await('blue_peds:server:isAdmin', false)
    if not isAdmin then
        lib.notify({ title = 'Blue Peds', description = 'You do not have permission to customize ped presets.', type = 'error' })
        return false
    end
    local preset = BluePeds.getPreset(presetId)
    if not preset then
        lib.notify({ title = 'Blue Peds', description = ('Preset "%s" not found.'):format(tostring(presetId)), type = 'error' })
        return false
    end
    return BluePedsCustomizer.open(preset, onComplete)
end)
