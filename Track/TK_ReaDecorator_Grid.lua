-- @description TK_ReaDecorator_Grid
-- @author TouristKiller
-- @version 3.0.0
-- @about Overlay grid on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("grid", "overlay_grid_enabled")
