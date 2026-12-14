-- MDRG - Dynamic Vocalizations
-- Main orchestration: interaction detection and vocalization scheduling.
-- Modules are loaded in the order declared in mod.json.

MDRGDV = MDRGDV or {}

local player_cumming_sequence_running = false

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

