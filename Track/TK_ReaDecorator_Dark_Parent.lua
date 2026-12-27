-- @description TK_ReaDecorator_Dark_Parent
-- @author TouristKiller
-- @version 3.0.0
-- @about Darker parent tracks on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("dark_parent", "darker_parent_tracks")
