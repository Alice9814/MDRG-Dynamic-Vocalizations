-- MDRG - Dynamic Vocalizations: audio loading module
MDRGDV = MDRGDV or {}

MDRGDV.sounds = {
    breath = {},
    whilePlaying = {},
    cummingStart = {},
    cummingWhile = {},
    cummingEnd = {}
}

local function MDRGDV.log(message)
    print("[" .. MOD_NAME .. "] " .. tostring(message))
end

-- UI capability probe. Reports MoonSharp globals without changing the UI.
local function probe_ui_capabilities()
    local names = { "GameObject", "Transform", "Object", "UnityEngine", "CommonButtonHandler", "PopupChoice", "PooledPrefabReference", "Button", "Canvas", "RectTransform" }
    MDRGDV.log("---- Lua UI capability probe ----")
    for _, name in ipairs(names) do
        MDRGDV.log(name .. " global: " .. type(_G[name]))
    end
    local ok, result = pcall(function()
        local overlay = UiOverlay.Instance
        if overlay == nil then return "UiOverlay.Instance is nil" end
        local button = overlay.commonButton
        if button == nil then return "commonButton is nil" end
        return "commonButton exists; Lua type: " .. type(button)
    end)
    if ok then MDRGDV.log("Native button probe: " .. tostring(result))
    else MDRGDV.log("Native button probe failed: " .. tostring(result)) end
    MDRGDV.log("---- End UI capability probe ----")
end

function MDRGDV.MDRGDV.add_sound(category, path)
    local ok, clip_or_error = pcall(function()
        local reference = ModUtilities.GetAsAudioClipReference(CurrentModGuid, path)
        if reference == nil or reference.IsNull() then
            return nil
        end
        return reference.GetResource()
    end)

    if not ok then
        MDRGDV.log("Could not load " .. path .. ": " .. tostring(clip_or_error))
        return
    end

    if clip_or_error == nil then
        MDRGDV.log("Audio file was not found or returned an empty reference: " .. path)
        return
    end

    table.insert(MDRGDV.sounds[category], clip_or_error)
end

function MDRGDV.MDRGDV.load_sound_group(category, folder, filenames)
    for _, filename in ipairs(filenames) do
        MDRGDV.add_sound(category, folder .. "/" .. filename)
    end
    MDRGDV.log("Loaded " .. tostring(#MDRGDV.sounds[category]) .. " audio file(s) for " .. category .. ".")
end

function MDRGDV.load_all_sounds()
    MDRGDV.load_sound_group("breath", "sounds/breath", {
        "Moaning breath 1.ogg", "Moaning breath 2.ogg",
        "Moaning breath 3.ogg", "Moaning breath 4.ogg"
    })

    MDRGDV.load_sound_group("whilePlaying", "sounds/while", {
        "Moan 12.ogg", "Moan 15.ogg", "Moan 17.ogg",
        "Moan 4.ogg", "Moan 5.ogg", "Moan 6.ogg",
        "Moan 7.ogg", "Moan 8.ogg", "Moan 9.ogg"
    })

    MDRGDV.load_sound_group("cummingStart", "sounds/cumming/start", {
        "Moan 10.ogg", "Moan 11.ogg", "Moan 13.ogg",
        "Moan 14.ogg", "Moan 20.ogg"
    })

    MDRGDV.load_sound_group("cummingWhile", "sounds/cumming/while", {
        "Moaning 1.ogg", "Moaning 2.ogg", "Moaning 3.ogg",
        "Moaning 4.ogg", "Moaning 5.ogg", "Moaning 6.ogg",
        "Moaning 7.ogg", "Moaning 8.ogg",
        "Moaning goran 2.ogg", "Moaning groan 1.ogg"
    })

    MDRGDV.load_sound_group("cummingEnd", "sounds/cumming/end", {
        "Moan 16.ogg", "Moan 2.ogg", "Moan 3.ogg"
    })
end


