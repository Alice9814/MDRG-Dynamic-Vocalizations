-- MDRG - Dynamic Vocalizations
-- Native Lua implementation for MDRG 0.97.12.
-- Audio files are loaded from this mod's sounds/ directory.

local MOD_NAME = "MDRG - Dynamic Vocalizations"
local MOD_VERSION = "1.0.1"

-- Volumes increased from the previous version.
local VOLUME_BREATH = 0.65
local VOLUME_WHILE = 0.85
local VOLUME_CUMMING = 0.95

local POLL_INTERVAL = 0.15
local CUMMING_INTERVAL = 2.6
local BREATH_MIN_INTERVAL = 12
local BREATH_MAX_INTERVAL = 18

-- Vocalization intervals by detected movement speed.
local WHILE_INTERVAL_SLOW = 3.4
local WHILE_INTERVAL_MEDIUM = 2.2
local WHILE_INTERVAL_FAST = 1.25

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

-- Tries the game's force-mouth-open parameter. The API documentation confirms
-- the parameter exists, but not its setter, so both known access patterns are
-- protected. Failure here must never stop audio playback.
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

local function animate_mouth_for_sound(controller, clip)
    local duration = MOUTH_FALLBACK_DURATION
    pcall(function()
        if clip.length ~= nil and clip.length > 0 then
            duration = clip.length
        end
    end)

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
    if group == nil or #group == 0 then return false end

    local clip = group[math.random(1, #group)]
    local ok, error_message = pcall(function()
        SoundSingleton.Play(clip, volume, nil)
    end)

    if not ok then
        log("Audio playback failed for " .. category .. ": " .. tostring(error_message))
        return false
    end

    if controller ~= nil then
        animate_mouth_for_sound(controller, clip)
    end
    return true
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

local function safe_is_interaction_active(controller, interaction_type)
    local ok, result = pcall(function()
        local memory = controller.CurrentBrain.InteractionMemory
        local complex_memory = memory.GetComplexMemory(interaction_type)
        if complex_memory == nil then return false end
        return complex_memory.IsActiveOrRecent(0.35)
    end)
    return ok and result == true
end

local function safe_event_is_recent(controller, event_type)
    local ok, result = pcall(function()
        local memory = controller.CurrentBrain.InteractionMemory
        local event = memory.GetSimpleMemory(event_type)
        if event == nil then return false end
        return event.IsRecent(0.45)
    end)
    return ok and result == true
end

local function get_fucking_speed(controller)
    -- Check fastest first so overlapping recent-event windows use the
    -- strongest movement speed.
    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingFast)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingFastAnal) then
        return "fast", WHILE_INTERVAL_FAST
    end

    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingMedium)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingMediumAnal) then
        return "medium", WHILE_INTERVAL_MEDIUM
    end

    if safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingSlow)
        or safe_event_is_recent(controller, InteractionMemoryEventEnum.FuckingSlowAnal) then
        return "slow", WHILE_INTERVAL_SLOW
    end

    return "normal", WHILE_INTERVAL_MEDIUM
end

local function is_intimate_interaction_active(controller)
    local interaction_types = {
        InteractionMemoryEnum.Fucking,
        InteractionMemoryEnum.Blowjob,
        InteractionMemoryEnum.Thighjob,
        InteractionMemoryEnum.Fingering,
        InteractionMemoryEnum.FingeringAnus
    }

    for _, interaction_type in ipairs(interaction_types) do
        if safe_is_interaction_active(controller, interaction_type) then
            return true
        end
    end
    return false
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
    local elapsed_while = 0
    local elapsed_cumming = CUMMING_INTERVAL
    local elapsed_breath = 0
    local next_breath_interval = math.random(BREATH_MIN_INTERVAL, BREATH_MAX_INTERVAL)
    local last_speed = "normal"

    log("Vocalization system is active.")

    while true do
        controller = get_bot_controller()

        if controller ~= nil then
            local is_cumming = safe_is_cumming(controller)
            local is_interacting = is_intimate_interaction_active(controller)

            if is_cumming then
                if not was_cumming then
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
                elapsed_while = 0
                elapsed_breath = 0

            elseif was_cumming then
                play_random("cummingEnd", VOLUME_CUMMING, controller)
                log("Orgasm ended.")
                elapsed_while = 0
                elapsed_breath = 0
                next_breath_interval = math.random(BREATH_MIN_INTERVAL, BREATH_MAX_INTERVAL)

            elseif is_interacting then
                elapsed_while = elapsed_while + POLL_INTERVAL
                elapsed_breath = 0

                local speed, interval = get_fucking_speed(controller)
                if speed ~= last_speed then
                    last_speed = speed
                    log("Detected movement speed: " .. speed .. ".")
                end

                if elapsed_while >= interval then
                    play_random("whilePlaying", VOLUME_WHILE, controller)
                    elapsed_while = 0
                end
            else
                elapsed_while = 0
                elapsed_breath = elapsed_breath + POLL_INTERVAL
                last_speed = "normal"

                if elapsed_breath >= next_breath_interval then
                    play_random("breath", VOLUME_BREATH, controller)
                    elapsed_breath = 0
                    next_breath_interval = math.random(BREATH_MIN_INTERVAL, BREATH_MAX_INTERVAL)
                end
            end

            was_cumming = is_cumming
        else
            was_cumming = false
            elapsed_while = 0
            elapsed_cumming = CUMMING_INTERVAL
            elapsed_breath = 0
            last_speed = "normal"
        end

        coroutine.yield(ModUtilities.WaitForSeconds(POLL_INTERVAL))
    end
end

log("Loading version " .. MOD_VERSION .. ".")
load_all_sounds()

local total_loaded =
    #sounds.breath +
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
