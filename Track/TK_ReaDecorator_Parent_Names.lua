-- @description TK_ReaDecorator_Parent_Names
-- @author TouristKiller
-- @version 3.0.0
-- @about Names of parent (folder) tracks on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("parent_names", "show_parent_tracks")
