-- @description TK_ReaDecorator_Labels
-- @author TouristKiller
-- @version 3.0.0
-- @about Labels, icons, borders and text on or off; the track colors stay. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
Shared.toggle_action("labels", "labels")
