-- MDRG - Dynamic Vocalizations
-- Native MDRG Lua entry point.
-- Target game version: 0.97.12
--
-- This first scaffold intentionally does not play audio yet.
-- Audio assets and exact state-to-audio mappings will be added
-- after the sound files are selected and tested.

local MOD_NAME = "MDRG - Dynamic Vocalizations"

local function log(message)
    print("[" .. MOD_NAME .. "] " .. tostring(message))
end

log("Loaded. Native Lua runtime detected.")

-- Keep API probing isolated and defensive. The live controller is
-- accessed in a later implementation step after in-game validation.
local function get_bot_controller()
    local ok, controller = pcall(function()
        return Live2DControllerSingleton.LuaInstance.GetReadyController("bot")
    end)

    if not ok then
        log("Bot controller is not available yet: " .. tostring(controller))
        return nil
    end

    return controller
end

-- Start with a harmless availability check. Do not assume the bot is
-- ready at the exact moment OnGameStart scripts are executed.
local function wait_for_bot()
    ModUtilities.StartCoroutine(function()
        local attempts = 0

        while attempts < 60 do
            local controller = get_bot_controller()
            if controller ~= nil then
                log("Bot controller is ready.")
                return
            end

            attempts = attempts + 1
            coroutine.yield(ModUtilities.WaitForSeconds(1.0))
        end

        log("Bot controller did not become ready during the initial check.")
    end)
end

local started, start_error = pcall(wait_for_bot)
if not started then
    log("Startup check could not be started: " .. tostring(start_error))
end
