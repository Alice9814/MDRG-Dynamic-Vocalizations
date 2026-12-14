-- MDRG - Dynamic Vocalizations
-- Main orchestration: interaction detection and vocalization scheduling.
-- Modules are loaded in the order declared in mod.json.

MDRGDV = MDRGDV or {}

local player_cumming_sequence_running = false

local function probe_ui_capabilities()
    local names = { "GameObject", "Transform", "Object", "UnityEngine", "CommonButtonHandler", "PopupChoice", "PooledPrefabReference", "Button", "Canvas", "RectTransform" }
    MDRGDV.MDRGDV.log("---- Lua UI capability probe ----")
    for _, name in ipairs(names) do
        MDRGDV.MDRGDV.log(name .. " global: " .. type(_G[name]))
    end
    local ok, result = pcall(function()
        local overlay = UiOverlay.Instance
        if overlay == nil then return "UiOverlay.Instance is nil" end
        local button = overlay.commonButton
        if button == nil then return "commonButton is nil" end
        return "commonButton exists; Lua type: " .. type(button)
    end)
    if ok then MDRGDV.MDRGDV.log("Native button probe: " .. tostring(result))
    else MDRGDV.MDRGDV.log("Native button probe failed: " .. tostring(result)) end
    MDRGDV.MDRGDV.log("---- End UI capability probe ----")
end



local function play_player_cumming_sequence(controller)
    local start_group = MDRGDV.sounds.cummingStart
    local while_group = MDRGDV.sounds.cummingWhile

    if #start_group == 0 and #while_group == 0 then
        MDRGDV.log("Player ejaculation detected, but no cumming sounds were loaded.")
        return
    end

    -- Always play five clips. If one folder is empty, reuse the other group.
    if player_cumming_sequence_running then
        MDRGDV.log("Player ejaculation sequence is already running; duplicate trigger ignored.")
        return
    end

    player_cumming_sequence_running = true
    local started, start_error = pcall(function()
        ModUtilities.StartCoroutine(function()
            local played_count = 0
            local sequence_ok, sequence_error = pcall(function()
                while played_count < 5 do
                    local category
                    if played_count == 0 and #start_group > 0 then
                        category = "cummingStart"
                    elseif #while_group > 0 then
                        category = "cummingWhile"
                    else
                        category = "cummingStart"
                    end

                    local played, duration = MDRGDV.play_random(category, MDRGDV.CONFIG.VOLUME_CUMMING, controller)
                    if not played then break end

                    played_count = played_count + 1
                    if played_count < 5 then
                        coroutine.yield(ModUtilities.WaitForSeconds(duration + 0.12))
                    end
                end
            end)

            player_cumming_sequence_running = false
            if not sequence_ok then
                MDRGDV.log("Player cumming sequence error: " .. tostring(sequence_error))
            end
            MDRGDV.log("Player ejaculation vocalization sequence finished (" ..
                tostring(played_count) .. "/5 clips).")
        end)
    end)

    if not started then
        player_cumming_sequence_running = false
        MDRGDV.log("Could not start player cumming sequence: " .. tostring(start_error))
    end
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

-- Some actions, such as clitoral rubbing and fingering, are represented
-- more reliably by their complex interaction memory than by movement events.
local function safe_complex_interaction_is_recent(controller, interaction_type, recent_time)
    local ok, result = pcall(function()
        local brain = controller.CurrentBrain
        if brain == nil then return false end
        local memory = brain.InteractionMemory
        if memory == nil then return false end
        local interaction = memory.GetComplexMemory(interaction_type)
        if interaction == nil then return false end
        return interaction.IsActiveOrRecent(recent_time or 0.30)
    end)
    return ok and result == true
end

-- Vocalizations require a recent action. Check specific touch interactions
-- as well as movement events, without treating the entire sex scene as active.
local function is_intimate_interaction_active(controller)
    if safe_complex_interaction_is_recent(controller, InteractionMemoryEnum.ClitRub, 0.30) then
        return true
    end

    if safe_complex_interaction_is_recent(controller, InteractionMemoryEnum.Fingering, 0.30) then
        return true
    end
    local movement_events = {
        InteractionMemoryEventEnum.Insert,
        InteractionMemoryEventEnum.FuckingSlow,
        InteractionMemoryEventEnum.FuckingMedium,
        InteractionMemoryEventEnum.FuckingFast,
        InteractionMemoryEventEnum.FuckingSlowAnal,
        InteractionMemoryEventEnum.FuckingMediumAnal,
        InteractionMemoryEventEnum.FuckingFastAnal,
        InteractionMemoryEventEnum.ThighjobSlow,
        InteractionMemoryEventEnum.ThighjobMedium,
        InteractionMemoryEventEnum.ThighjobFast,
        InteractionMemoryEventEnum.BlowjobSlow,
        InteractionMemoryEventEnum.BlowjobFast,
        InteractionMemoryEventEnum.LickingTheTip,
        InteractionMemoryEventEnum.ForcedBlowjob,
        InteractionMemoryEventEnum.FingeringInsert,
        InteractionMemoryEventEnum.FingeringSlow,
        InteractionMemoryEventEnum.FingeringFast,
        InteractionMemoryEventEnum.FingeringAnalInsert,
        InteractionMemoryEventEnum.FingeringAnalSlow,
        InteractionMemoryEventEnum.FingeringAnalFast
    }

    -- The game updates these memories while an action is being performed.
    -- A short window bridges the 0.15s polling interval without allowing
    -- the old scene state to keep triggering sounds after movement stops.
    for _, event_type in ipairs(movement_events) do
        if safe_event_is_recent(controller, event_type, 0.30) then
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
    local normalized = math.max(0, math.min(1, pleasure / MDRGDV.CONFIG.PLEASURE_CAP))
    local threshold_range = MDRGDV.CONFIG.PLEASURE_BASE_LOW - MDRGDV.CONFIG.PLEASURE_BASE_HIGH
    return MDRGDV.CONFIG.PLEASURE_BASE_LOW - (normalized * threshold_range)
end

-- Pause after each audio clip. Faster movement produces shorter pauses.
local function calculate_moan_gap(speed, pleasure)
    local gap

    if speed == "fast" then
        gap = 0.25
    elseif speed == "medium" then
        gap = 0.55
    elseif speed == "slow" then
        gap = 1.00
    else
        gap = 0.75
    end

    -- Higher pleasure slightly increases vocalization frequency.
    local normalized = 0
    if pleasure ~= nil then
        normalized = math.max(0, math.min(1, pleasure / MDRGDV.CONFIG.PLEASURE_CAP))
    end

    return math.max(0.15, gap * (1 - normalized * 0.25))
end

local function wait_for_bot()
    local attempts = 0
    while attempts < 120 do
        local controller = get_bot_controller()
        if controller ~= nil then
            MDRGDV.log("Bot controller is ready.")
            return controller
        end
        attempts = attempts + 1
        coroutine.yield(ModUtilities.WaitForSeconds(1.0))
    end
    MDRGDV.log("Bot controller was not ready after 120 seconds.")
    return nil
end

local function run_vocalization_loop()
    local controller = wait_for_bot()
    if controller == nil then return end

    local was_cumming = false
    local was_player_cumming_event_recent = false
    local was_interacting = false
    local elapsed_cumming = MDRGDV.CONFIG.CUMMING_INTERVAL
    local scene_start_cooldown = 0
    local next_moan_timer = 0
    local last_speed = "normal"

    MDRGDV.log("Vocalization system is active.")

    while true do
        controller = get_bot_controller()

        if controller ~= nil then
            local is_cumming = safe_is_cumming(controller)
            local player_cumming_event_recent = safe_event_is_recent(
                controller, InteractionMemoryEventEnum.CummingStarted, 0.75
            )

            -- CummingStarted is the player's ejaculation event.
            -- Start a five-clip sequence only on the rising edge of the event.
            if player_cumming_event_recent and not was_player_cumming_event_recent then
                MDRGDV.log("Player ejaculation detected; starting five-clip vocalization sequence.")
                play_player_cumming_sequence(controller)
            end
            was_player_cumming_event_recent = player_cumming_event_recent

            local is_interacting = is_intimate_interaction_active(controller)
            local pleasure = safe_get_pleasure(controller)

            if not is_interacting then
                if was_interacting then
                    MDRGDV.log("Intimate interaction ended; stopping vocalizations.")
                end

                was_interacting = false
                was_cumming = false
                elapsed_cumming = MDRGDV.CONFIG.CUMMING_INTERVAL
                scene_start_cooldown = 0
                next_moan_timer = 0
                last_speed = "normal"
            else
                if not was_interacting then
                    MDRGDV.log("Intimate interaction detected.")
                    was_interacting = true
                    was_cumming = false
                    scene_start_cooldown = MDRGDV.CONFIG.SEX_SCENE_START_COOLDOWN
                    next_moan_timer = 0
                end

                local speed = get_fucking_speed(controller)
                if speed ~= last_speed then
                    last_speed = speed
                    MDRGDV.log("Detected interaction movement: " .. speed .. ".")
                end

                if is_cumming then
                    if not was_cumming then
                        if not player_cumming_sequence_running then
                            MDRGDV.play_random("cummingStart", MDRGDV.CONFIG.VOLUME_CUMMING, controller)
                        end
                        elapsed_cumming = 0
                        MDRGDV.log("Orgasm started.")
                    else
                        elapsed_cumming = elapsed_cumming + MDRGDV.CONFIG.POLL_INTERVAL
                        if elapsed_cumming >= MDRGDV.CONFIG.CUMMING_INTERVAL then
                            if not player_cumming_sequence_running then
                                MDRGDV.play_random("cummingWhile", MDRGDV.CONFIG.VOLUME_CUMMING, controller)
                            end
                            elapsed_cumming = 0
                        end
                    end
                elseif was_cumming then
                    if not player_cumming_sequence_running then
                        MDRGDV.play_random("cummingEnd", MDRGDV.CONFIG.VOLUME_CUMMING, controller)
                    end
                    MDRGDV.log("Orgasm ended.")
                    elapsed_cumming = MDRGDV.CONFIG.CUMMING_INTERVAL
                end
                was_cumming = is_cumming

                if not is_cumming then
                    if player_cumming_sequence_running then
                        -- Keep other vocalizations silent during the player's five-clip sequence.
                        next_moan_timer = 0.5
                    elseif scene_start_cooldown > 0 then
                        scene_start_cooldown = math.max(0, scene_start_cooldown - MDRGDV.CONFIG.POLL_INTERVAL)
                    else
                        next_moan_timer = next_moan_timer - MDRGDV.CONFIG.POLL_INTERVAL

                        if next_moan_timer <= 0 then
                            local played, clip_length = MDRGDV.play_random("whilePlaying", MDRGDV.CONFIG.VOLUME_WHILE, controller)

                            if played then
                                local gap = calculate_moan_gap(speed, pleasure)
                                next_moan_timer = clip_length + gap
                                MDRGDV.log("Playing " .. speed .. " interaction vocalization. Next pause: " ..
                                    string.format("%.2f", gap) .. "s.")
                            else
                                next_moan_timer = 2.0
                            end
                        end
                    end
                else
                    next_moan_timer = math.max(next_moan_timer, 0.5)
                end

                if not is_cumming then
                    if scene_start_cooldown > 0 then
                        scene_start_cooldown = math.max(0, scene_start_cooldown - MDRGDV.CONFIG.POLL_INTERVAL)
                    else
                        next_moan_timer = next_moan_timer - MDRGDV.CONFIG.POLL_INTERVAL

                        if next_moan_timer <= 0 then
                            local played, clip_length = MDRGDV.play_random("whilePlaying", MDRGDV.CONFIG.VOLUME_WHILE, controller)

                            if played then
                                local gap = calculate_moan_gap(speed, pleasure)
                                next_moan_timer = clip_length + gap
                                MDRGDV.log("Playing " .. speed .. " interaction vocalization. Next pause: " ..
                                    string.format("%.2f", gap) .. "s.")
                            else
                                -- Avoid a tight retry loop if the sound files are missing.
                                next_moan_timer = 2.0
                            end
                        end
                    end
                else
                    next_moan_timer = math.max(next_moan_timer, 0.5)
                end
            end
        else
            was_interacting = false
            was_cumming = false
            was_player_cumming_event_recent = false
            elapsed_cumming = MDRGDV.CONFIG.CUMMING_INTERVAL
            scene_start_cooldown = 0
            next_moan_timer = 0
            last_speed = "normal"
        end

        coroutine.yield(ModUtilities.WaitForSeconds(MDRGDV.CONFIG.POLL_INTERVAL))
    end
end

MDRGDV.log("Loading version " .. MDRGDV.CONFIG.MOD_VERSION .. ".")
probe_ui_capabilities()
MDRGDV.load_all_sounds()

local total_loaded =
    #MDRGDV.sounds.whilePlaying +
    #MDRGDV.sounds.cummingStart +
    #MDRGDV.sounds.cummingWhile +
    #MDRGDV.sounds.cummingEnd

MDRGDV.log("Total audio files loaded: " .. tostring(total_loaded) .. "/31.")

if total_loaded == 0 then
    MDRGDV.log("No audio files could be loaded. Check the sounds/ folder and mod package.")
else
    local started, start_error = pcall(function()
        ModUtilities.StartCoroutine(run_vocalization_loop)
    end)
    if not started then
        MDRGDV.log("Could not start vocalization loop: " .. tostring(start_error))
    end
end
