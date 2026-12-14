-- MDRG - Dynamic Vocalizations: mouth control module
MDRGDV = MDRGDV or {}

local mouth_debug_logged = false
local mouth_error_logged = false
local mouth_animation_running = false
local mouth_animation_remaining = 0
local mouth_animation_controller = nil

-- Testa primeiro o parâmetro diretamente e depois a busca documentada
-- GetParamByPropertyName. Também registra as hit areas da boca para diagnóstico.
local mouth_hit_areas_logged = false

local function inspect_mouth_hit_areas(controller)
    if mouth_hit_areas_logged or controller == nil then return end
    mouth_hit_areas_logged = true

    local ok, result = pcall(function()
        local open_part = controller.HitAreaOpenMouth
        local close_part = controller.HitAreaCloseMouth
        local mouth_manager = controller.Mouth

        MDRGDV.log("Mouth hit-area probe:")
        MDRGDV.log("HitAreaOpenMouth: " .. tostring(open_part))
        MDRGDV.log("HitAreaCloseMouth: " .. tostring(close_part))
        MDRGDV.log("Mouth manager: " .. tostring(mouth_manager))

        if open_part ~= nil then
            MDRGDV.log("Open hit area GameObject: " .. tostring(open_part.GameObject))
            MDRGDV.log("Open hit area drawable: " .. tostring(open_part.CubismDrawable))
        end

        if close_part ~= nil then
            MDRGDV.log("Close hit area GameObject: " .. tostring(close_part.GameObject))
            MDRGDV.log("Close hit area drawable: " .. tostring(close_part.CubismDrawable))
        end
    end)

    if not ok then
        MDRGDV.log("Mouth hit-area probe failed: " .. tostring(result))
    end
end

local function set_mouth_open(controller, value)
    if controller == nil then return false end

    inspect_mouth_hit_areas(controller)

    local candidates = { controller }
    local connected_controller = nil

    pcall(function()
        local brain = controller.CurrentBrain
        if brain ~= nil then
            connected_controller = brain.ConnectedController
        end
    end)

    if connected_controller ~= nil and connected_controller ~= controller then
        table.insert(candidates, connected_controller)
    end

    local last_error = "No compatible mouth parameter was found."

    for _, mouth_controller in ipairs(candidates) do
        -- Caminho 1: acesso direto, caso o controlador exponha a interface.
        local direct_ok, direct_error = pcall(function()
            local parameter = mouth_controller.ParamMouthOpen
            if parameter == nil then
                error("ParamMouthOpen is nil")
            end
            parameter.UnclampedValue = value
        end)

        if direct_ok then
            if not mouth_debug_logged then
                MDRGDV.log("Mouth control connected through ParamMouthOpen.")
                mouth_debug_logged = true
            end
            return true
        end
        last_error = tostring(direct_error)

        -- Caminho 2: método documentado na classe base Live2DController.
        local lookup_ok, lookup_error = pcall(function()
            local parameter = mouth_controller.GetParamByPropertyName("ParamMouthOpen")
            if parameter == nil then
                error("GetParamByPropertyName returned nil for ParamMouthOpen")
            end
            parameter.UnclampedValue = value
        end)

        if lookup_ok then
            if not mouth_debug_logged then
                MDRGDV.log("Mouth control connected through GetParamByPropertyName.")
                mouth_debug_logged = true
            end
            return true
        end
        last_error = tostring(lookup_error)
    end

    if not mouth_error_logged then
        MDRGDV.log("Could not change mouth parameter: " .. last_error)
        MDRGDV.log("Hit areas were inspected, but no documented click/press method is exposed for them.")
        mouth_error_logged = true
    end

    return false
end

function MDRGDV.MDRGDV.get_clip_length(clip)
    local duration = MOUTH_FALLBACK_DURATION
    pcall(function()
        if clip ~= nil and clip.length ~= nil and clip.length > 0 then
            duration = clip.length
        end
    end)
    return duration
end

-- Abre e fecha a boca em intervalos fixos durante o áudio; não acompanha o som.
function MDRGDV.animate_mouth_for_sound(controller, clip)
    local duration = MDRGDV.get_clip_length(clip)
    mouth_animation_remaining = math.max(mouth_animation_remaining, duration)
    mouth_animation_controller = controller

    if mouth_animation_running then return end
    mouth_animation_running = true

    local ok, err = pcall(function()
        ModUtilities.StartCoroutine(function()
            local phase_elapsed = 0
            local is_open = true
            local phase_duration = MOUTH_OPEN_DURATION

            while mouth_animation_remaining > 0 do
                local active_controller = mouth_animation_controller
                if active_controller ~= nil then
                    set_mouth_open(active_controller,
                        is_open and MOUTH_OPEN_VALUE or MOUTH_CLOSED_VALUE)
                end

                coroutine.yield(ModUtilities.WaitForSeconds(MOUTH_ANIMATION_STEP))
                mouth_animation_remaining = math.max(
                    0, mouth_animation_remaining - MOUTH_ANIMATION_STEP
                )

                phase_elapsed = phase_elapsed + MOUTH_ANIMATION_STEP
                if phase_elapsed >= phase_duration then
                    phase_elapsed = 0
                    is_open = not is_open
                    phase_duration = is_open and MOUTH_OPEN_DURATION or MOUTH_CLOSED_DURATION
                end
            end

            if mouth_animation_controller ~= nil then
                set_mouth_open(mouth_animation_controller, MOUTH_CLOSED_VALUE)
            end

            mouth_animation_controller = nil
            mouth_animation_running = false
        end)
    end)

    if not ok then
        mouth_animation_running = false
        mouth_animation_remaining = 0
        mouth_animation_controller = nil
        MDRGDV.log("Mouth animation could not be started: " .. tostring(err))
    end
end


