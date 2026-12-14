-- MDRG - Dynamic Vocalizations: game interaction detection module
MDRGDV = MDRGDV or {}

function MDRGDV.get_bot_controller()
    local ok, controller = pcall(function()
        return Live2DControllerSingleton.LuaInstance.GetReadyController("bot")
    end)
    if not ok then return nil end
    return controller
end

function MDRGDV.safe_is_cumming(controller)
    local ok, result = pcall(function()
        return controller.Expression.IsCumming
    end)
    return ok and result == true
end

function MDRGDV.safe_get_brain(controller)
    local ok, brain = pcall(function()
        return controller.CurrentBrain
    end)
    if not ok then return nil end
    return brain
end

function MDRGDV.safe_get_pleasure(controller)
    local ok, pleasure = pcall(function()
        local brain = controller.CurrentBrain
        return brain.Pleasure
    end)
    if not ok or type(pleasure) ~= "number" then return nil end
    return pleasure
end

function MDRGDV.safe_is_interaction_active(controller, interaction_type)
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

function MDRGDV.safe_event_is_recent(controller, event_type, recent_time)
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
function MDRGDV.safe_complex_interaction_is_recent(controller, interaction_type, recent_time)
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
function MDRGDV.is_intimate_interaction_active(controller)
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

function MDRGDV.get_fucking_speed(controller)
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

