-- @description TK_ReaDecorator_Time_Selection
-- @author TouristKiller
-- @version 3.0.0
-- @about Colors of the time selection and loop on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("time_selection", "timesel_enabled")
