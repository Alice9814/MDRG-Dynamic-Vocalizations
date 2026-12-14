-- MDRG - Dynamic Vocalizations
-- Native Lua implementation for MDRG 0.97.12.
-- Vocalization logic adapted from IkariDevGIT/MDRGMoanMod.
-- Audio files are loaded from this mod's sounds/ directory.

local MOD_NAME = "MDRG - Dynamic Vocalizations"
local MOD_VERSION = "1.1.1"

local VOLUME_BREATH = 0.65
local VOLUME_WHILE = 0.85
local VOLUME_CUMMING = 0.95

local POLL_INTERVAL = 0.15
local PLEASURE_CHECK_INTERVAL = 0.25
local CUMMING_INTERVAL = 2.6
local SEX_SCENE_START_COOLDOWN = 3.0

-- These thresholds and cluster probabilities mirror the original MoanMod defaults.
local PLEASURE_BASE_LOW = 0.02
local PLEASURE_BASE_HIGH = 0.0075
local PLEASURE_CAP = 0.8
local MAX_MOANS_PER_CLUSTER = 6
local CLUSTER_PROBABILITIES = { 0.65, 0.50, 0.35, 0.20, 0.10, 0.05 }
local CLUSTER_DELAY_MIN = 0.05
local CLUSTER_DELAY_MAX = 0.20

-- Fallback cooldown between clusters, adjusted by pleasure.
local SEX_MOAN_COOLDOWN_MIN = 1.5
local SEX_MOAN_COOLDOWN_MAX = 5.0

local MOUTH_OPEN_VALUE = 0.85
local MOUTH_FALLBACK_DURATION = 0.8

local sounds = {
    breath = {},
    whilePlaying = {},
    cummingStart = {},
    cummingWhile = {},
    cummingEnd = {}
}

local function log(message)
    print("[" .. MOD_NAME .. "] " .. tostring(message))
end

local function add_sound(category, path)
    local ok, clip_or_error = pcall(function()
        local reference = ModUtilities.GetAsAudioClipReference(CurrentModGuid, path)
        if reference == nil or reference.IsNull() then
            return nil
        end
        return reference.GetResource()
    end)

    if not ok then
        log("Could not load " .. path .. ": " .. tostring(clip_or_error))
        return
    end

    if clip_or_error == nil then
        log("Audio file was not found or returned an empty reference: " .. path)
        return
    end

    table.insert(sounds[category], clip_or_error)
end

local function load_sound_group(category, folder, filenames)
    for _, filename in ipairs(filenames) do
        add_sound(category, folder .. "/" .. filename)
    end
    log("Loaded " .. tostring(#sounds[category]) .. " audio file(s) for " .. category .. ".")
end

local function load_all_sounds()
    load_sound_group("breath", "sounds/breath", {
        "Moaning breath 1.ogg", "Moaning breath 2.ogg",
        "Moaning breath 3.ogg", "Moaning breath 4.ogg"
    })

    load_sound_group("whilePlaying", "sounds/while", {
        "Moan 12.ogg", "Moan 15.ogg", "Moan 17.ogg",
        "Moan 4.ogg", "Moan 5.ogg", "Moan 6.ogg",
        "Moan 7.ogg", "Moan 8.ogg", "Moan 9.ogg"
    })

    load_sound_group("cummingStart", "sounds/cumming/start", {
        "Moan 10.ogg", "Moan 11.ogg", "Moan 13.ogg",
        "Moan 14.ogg", "Moan 20.ogg"
    })

    load_sound_group("cummingWhile", "sounds/cumming/while", {
        "Moaning 1.ogg", "Moaning 2.ogg", "Moaning 3.ogg",
        "Moaning 4.ogg", "Moaning 5.ogg", "Moaning 6.ogg",
        "Moaning 7.ogg", "Moaning 8.ogg",
        "Moaning goran 2.ogg", "Moaning groan 1.ogg"
    })

    load_sound_group("cummingEnd", "sounds/cumming/end", {
        "Moan 16.ogg", "Moan 2.ogg", "Moan 3.ogg"
    })
end

local function set_mouth_open(controller, value)
    local ok = pcall(function()
        controller.ParamForceMouthOpen.Value = value
    end)
    if ok then return true end

    ok = pcall(function()
        controller.ParamForceMouthOpen:SetValue(value)
    end)
    return ok
end

local function get_clip_length(clip)
    local duration = MOUTH_FALLBACK_DURATION
    pcall(function()
        if clip ~= nil and clip.length ~= nil and clip.length > 0 then
            duration = clip.length
        end
    end)
    return duration
end

local function animate_mouth_for_sound(controller, clip)
    local duration = get_clip_length(clip)

    local ok, err = pcall(function()
        if not set_mouth_open(controller, MOUTH_OPEN_VALUE) then
            error("Could not set ParamForceMouthOpen")
        end

        ModUtilities.StartCoroutine(function()
            coroutine.yield(ModUtilities.WaitForSeconds(duration))
            set_mouth_open(controller, 0)
        end)
    end)

    if not ok then
        log("Mouth animation could not be started: " .. tostring(err))
    end
end

local function play_random(category, volume, controller)
    local group = sounds[category]
    if group == nil or #group == 0 then return false, 0 end

    local clip = group[math.random(1, #group)]
    local ok, error_message = pcall(function()
        SoundSingleton.Play(clip, volume, nil)
    end)

    if not ok then
        log("Audio playback failed for " .. category .. ": " .. tostring(error_message))
        return false, 0
    end

    if controller ~= nil then
        animate_mouth_for_sound(controller, clip)
    end
    return true, get_clip_length(clip)
end

local function get_bot_controller()
    local ok, controller = pcall(function()
        return Live2DControllerSingleton.LuaInstance.GetReadyController("bot")
    end)
    if not ok then return nil end
    return controller
end

local function safe_is_cumming(controller)
    local ok, result = pcall(function()
        return controller.Expression.IsCumming
    end)
    return ok and result == true
end

local function safe_get_brain(controller)
    local ok, brain = pcall(function()
        return controller.CurrentBrain
    end)
    if not ok then return nil end
    return brain
end

local function safe_get_pleasure(controller)
    local ok, pleasure = pcall(function()
        local brain = controller.CurrentBrain
        return brain.Pleasure
    end)
    if not ok or type(pleasure) ~= "number" then return nil end
    return pleasure
end

local function safe_is_interaction_active(controller, interaction_type)
    local ok, result = pcall(function()
        local brain = controller.CurrentBrain
        if brain == nil then return false end
        local memory = brain.InteractionMemory
        if memory == nil then return false end
        local complex_memory = memory.GetComplexMemory(interaction_type)
        if complex_memory == nil then return false end
        return complex_memory.IsActiveOrRecent(0.35)
    end)
    return ok and result == true
end

local function safe_event_is_recent(controller, event_type, recent_time)
    local ok, result = pcall(function()
        local brain = controller.CurrentBrain
        if brain == nil then return false end
        local memory = brain.InteractionMemory
        if memory == nil then return false end
        local event = memory.GetSimpleMemory(event_type)
        if event == nil then return false end
        return event.IsRecent(recent_time or 0.45)
    end)
    return ok and result == true
end

-- The original MoanMod does not use InteractionMemory as its scene gate.
-- It checks whether the bot is in a real gameplay scene (SceneType ~= None).
-- The native Lua equivalent is Live2DController.ControllerEnum.
local function safe_is_intimate_scene_active(controller)
    local ok, scene = pcall(function()
        return controller.ControllerEnum
    end)

    if not ok or scene == nil then
        return nil
    end

    return scene ~= ControllerEnum.NoScene
end

-- InteractionMemory remains a fallback for builds where ControllerEnum
-- cannot be read from Lua. The scene enum is the primary, original-style gate.
local function is_intimate_interaction_active(controller)
    local scene_active = safe_is_intimate_scene_active(controller)
    if scene_active ~= nil then
        return scene_active
    end

    local interaction_types = {
        InteractionMemoryEnum.Fucking,
        InteractionMemoryEnum.Blowjob,
        InteractionMemoryEnum.Thighjob,
        InteractionMemoryEnum.Fingering,
        InteractionMemoryEnum.FingeringAnus,
        InteractionMemoryEnum.ClitRub,
        InteractionMemoryEnum.PussySpread,
        InteractionMemoryEnum.AnusSpread,
        InteractionMemoryEnum.BoobsFondle,
        InteractionMemoryEnum.NipplePull,
        InteractionMemoryEnum.NippleSuck,
        InteractionMemoryEnum.AssFondle,
        InteractionMemoryEnum.AssGrab,
        InteractionMemoryEnum.EatingOutPussy,
        InteractionMemoryEnum.EatingOutAss
    }

    for _, interaction_type in ipairs(interaction_types) do
        if safe_is_interaction_active(controller, interaction_type) then
            return true
        end
    end

    -- Fingering events provide a short fallback gate for transitions where
    -- the complex interaction memory has already switched state.
    local fingering_events = {
        InteractionMemoryEventEnum.FingeringInsert,
        InteractionMemoryEventEnum.FingeringSlow,
        InteractionMemoryEventEnum.FingeringFast,
        InteractionMemoryEventEnum.FingeringPullout,
        InteractionMemoryEventEnum.FingeringAnalInsert,
        InteractionMemoryEventEnum.FingeringAnalSlow,
        InteractionMemoryEventEnum.FingeringAnalFast,
        InteractionMemoryEventEnum.FingeringAnalPullout
    }

    for _, event_type in ipairs(fingering_events) do
        if safe_event_is_recent(controller, event_type, 0.45) then
            return true
        end
    end

    return false
end

local function get_fucking_speed(controller)
    -- Use the same game events for vaginal, anal and fingering movement.
    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingFast)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingFastAnal)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FingeringFast)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FingeringAnalFast) then
        return "fast"
    end

    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingMedium)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingMediumAnal)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FingeringSlow)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FingeringAnalSlow) then
        return "medium"
    end

    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingSlow)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingSlowAnal) then
        return "slow"
    end

    return "normal"
end

local function calculate_pleasure_threshold(pleasure)
    local normalized = math.max(0, math.min(1, pleasure / PLEASURE_CAP))
    local threshold_range = PLEASURE_BASE_LOW - PLEASURE_BASE_HIGH
    return PLEASURE_BASE_LOW - (normalized * threshold_range)
end

local function calculate_cluster_cooldown(pleasure)
    local normalized = math.max(0, math.min(1, pleasure / PLEASURE_CAP))
    return SEX_MOAN_COOLDOWN_MAX -
        (normalized * (SEX_MOAN_COOLDOWN_MAX - SEX_MOAN_COOLDOWN_MIN))
end

local function wait_for_bot()
    local attempts = 0
    while attempts < 120 do
        local controller = get_bot_controller()
        if controller ~= nil then
            log("Bot controller is ready.")
            return controller
        end
        attempts = attempts + 1
        coroutine.yield(ModUtilities.WaitForSeconds(1.0))
    end
    log("Bot controller was not ready after 120 seconds.")
    return nil
end

local function run_vocalization_loop()
    local controller = wait_for_bot()
    if controller == nil then return end

    local was_cumming = false
    local was_interacting = false
    local elapsed_cumming = CUMMING_INTERVAL

    local pleasure_check_timer = PLEASURE_CHECK_INTERVAL
    local last_pleasure = 0
    local scene_start_cooldown = 0

    local cluster_active = false
    local cluster_count = 0
    local cluster_delay = 0
    local sex_moan_cooldown = 0

    local last_speed = "normal"

    log("Vocalization system is active.")

    while true do
        controller = get_bot_controller()

        if controller ~= nil then
            local is_cumming = safe_is_cumming(controller)
            local is_interacting = is_intimate_interaction_active(controller)
            local pleasure = safe_get_pleasure(controller)

            if not is_interacting then
                if was_interacting then
                    log("Intimate interaction ended; stopping vocalizations.")
                end

                was_interacting = false
                was_cumming = false
                elapsed_cumming = CUMMING_INTERVAL
                pleasure_check_timer = PLEASURE_CHECK_INTERVAL
                last_pleasure = pleasure or 0
                scene_start_cooldown = 0
                cluster_active = false
                cluster_count = 0
                cluster_delay = 0
                sex_moan_cooldown = 0
                last_speed = "normal"
            else
                if not was_interacting then
                    log("Intimate interaction detected.")
                    was_interacting = true
                    was_cumming = false
                    last_pleasure = pleasure or 0
                    scene_start_cooldown = SEX_SCENE_START_COOLDOWN
                    pleasure_check_timer = PLEASURE_CHECK_INTERVAL
                    cluster_active = false
                    cluster_count = 0
                    sex_moan_cooldown = 0
                end

                local speed = get_fucking_speed(controller)
                if speed ~= last_speed then
                    last_speed = speed
                    log("Detected interaction movement: " .. speed .. ".")
                end

                if is_cumming then
                    if not was_cumming then
                        cluster_active = false
                        cluster_count = 0
                        play_random("cummingStart", VOLUME_CUMMING, controller)
                        elapsed_cumming = 0
                        log("Orgasm started.")
                    else
                        elapsed_cumming = elapsed_cumming + POLL_INTERVAL
                        if elapsed_cumming >= CUMMING_INTERVAL then
                            play_random("cummingWhile", VOLUME_CUMMING, controller)
                            elapsed_cumming = 0
                        end
                    end
                elseif was_cumming then
                    play_random("cummingEnd", VOLUME_CUMMING, controller)
                    log("Orgasm ended.")
                    elapsed_cumming = CUMMING_INTERVAL
                end
                was_cumming = is_cumming

                if not is_cumming then
                    if scene_start_cooldown > 0 then
                        scene_start_cooldown = math.max(0, scene_start_cooldown - POLL_INTERVAL)
                        if pleasure ~= nil then last_pleasure = pleasure end
                    else
                        if sex_moan_cooldown > 0 then
                            sex_moan_cooldown = math.max(0, sex_moan_cooldown - POLL_INTERVAL)
                        end

                        if cluster_active then
                            cluster_delay = cluster_delay - POLL_INTERVAL
                            if cluster_delay <= 0 then
                                local probability = CLUSTER_PROBABILITIES[cluster_count] or 0
                                if cluster_count < MAX_MOANS_PER_CLUSTER
                                    and math.random() < probability then
                                    local played, clip_length = play_random("whilePlaying", VOLUME_WHILE, controller)
                                    if played then
                                        cluster_count = cluster_count + 1
                                        cluster_delay = clip_length + (CLUSTER_DELAY_MIN +
                                            math.random() * (CLUSTER_DELAY_MAX - CLUSTER_DELAY_MIN))
                                    else
                                        cluster_active = false
                                    end
                                else
                                    cluster_active = false
                                    sex_moan_cooldown = calculate_cluster_cooldown(pleasure or 0)
                                    log("Moan cluster ended after " .. tostring(cluster_count) ..
                                        " clip(s). Cooldown: " .. string.format("%.2f", sex_moan_cooldown) .. "s.")
                                end
                            end
                        else
                            pleasure_check_timer = pleasure_check_timer - POLL_INTERVAL
                            if pleasure_check_timer <= 0 then
                                pleasure_check_timer = PLEASURE_CHECK_INTERVAL

                                if pleasure ~= nil then
                                    local pleasure_change = math.abs(pleasure - last_pleasure)
                                    last_pleasure = pleasure
                                    local required = calculate_pleasure_threshold(pleasure)

                                    if pleasure_change > required
                                        and sex_moan_cooldown <= 0
                                        and sounds.whilePlaying ~= nil
                                        and #sounds.whilePlaying > 0 then
                                        local played, clip_length = play_random("whilePlaying", VOLUME_WHILE, controller)
                                        if played then
                                            cluster_active = true
                                            cluster_count = 1
                                            cluster_delay = clip_length + (CLUSTER_DELAY_MIN +
                                                math.random() * (CLUSTER_DELAY_MAX - CLUSTER_DELAY_MIN))
                                            log("Pleasure increase detected (" ..
                                                string.format("%.4f", pleasure_change) ..
                                                "); started moan cluster.")
                                        end
                                    end
                                end
                            end
                        end
                    end
                else
                    pleasure_check_timer = PLEASURE_CHECK_INTERVAL
                    if pleasure ~= nil then last_pleasure = pleasure end
                end
            end
        else
            was_interacting = false
            was_cumming = false
            elapsed_cumming = CUMMING_INTERVAL
            cluster_active = false
            cluster_count = 0
            cluster_delay = 0
            scene_start_cooldown = 0
            sex_moan_cooldown = 0
            pleasure_check_timer = PLEASURE_CHECK_INTERVAL
            last_pleasure = 0
            last_speed = "normal"
        end

        coroutine.yield(ModUtilities.WaitForSeconds(POLL_INTERVAL))
    end
end

log("Loading version " .. MOD_VERSION .. ".")
load_all_sounds()

local total_loaded =
    #sounds.whilePlaying +
    #sounds.cummingStart +
    #sounds.cummingWhile +
    #sounds.cummingEnd

log("Total audio files loaded: " .. tostring(total_loaded) .. "/31.")

if total_loaded == 0 then
    log("No audio files could be loaded. Check the sounds/ folder and mod package.")
else
    local started, start_error = pcall(function()
        ModUtilities.StartCoroutine(run_vocalization_loop)
    end)
    if not started then
        log("Could not start vocalization loop: " .. tostring(start_error))
    end
end
