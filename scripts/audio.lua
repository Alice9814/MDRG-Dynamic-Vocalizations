-- MDRG - Dynamic Vocalizations: audio playback module
MDRGDV = MDRGDV or {}

function MDRGDV.play_random(category, volume, controller)
    local group = MDRGDV.sounds[category]
    if group == nil or #group == 0 then return false, 0 end

    local clip = group[math.random(1, #group)]
    local ok, error_message = pcall(function()
        SoundSingleton.Play(clip, volume, nil)
    end)

    if not ok then
        MDRGDV.log("Audio playback failed for " .. category .. ": " .. tostring(error_message))
        return false, 0
    end

    if controller ~= nil then
        MDRGDV.animate_mouth_for_sound(controller, clip)
    end
    return true, MDRGDV.get_clip_length(clip)
end

-- One player ejaculation produces a exactly five-clip sequence:
-- one opening clip followed by 2-4 clips from cumming/while.
-- Clips are played sequentially so their mouth animations do not overlap.

