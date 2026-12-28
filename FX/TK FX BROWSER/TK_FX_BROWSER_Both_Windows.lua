-- @description TK FX BROWSER - Show or hide both
-- @author TouristKiller
-- @version 3.6.0
-- @about Shows or hides TK FX BROWSER and Mini together. Starts both when none is running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or ""
local Windows = dofile(dir .. "TKFXBWindows.lua")
Windows.toggle_both()
