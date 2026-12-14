-- MDRG - Dynamic Vocalizations: logging module
MDRGDV = MDRGDV or {}

function MDRGDV.log(message)
    local name = (MDRGDV.CONFIG and MDRGDV.CONFIG.MOD_NAME) or "MDRG - Dynamic Vocalizations"
    print("[" .. name .. "] " .. tostring(message))
end
