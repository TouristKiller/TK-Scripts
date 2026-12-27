-- @description TK_ReaDecorator_Normal_Names
-- @author TouristKiller
-- @version 3.0.0
-- @about Names of normal tracks on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("normal_names", "show_normal_tracks")
