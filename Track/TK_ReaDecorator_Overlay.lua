-- @description TK_ReaDecorator_Overlay
-- @author TouristKiller
-- @version 3.0.0
-- @about Everything ReaDecorator draws over the arrange on or off. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
local r = reaper
local state = Shared.running()

Shared.register("overlay")
if state == "other" then
    Shared.other_runs()
elseif state == "own" then
    local shown = r.GetExtState(Shared.section, "overlay_visible") ~= "0"
    r.SetExtState(Shared.section, "overlay_visible", shown and "0" or "1", false)
else
    Shared.start()
end
