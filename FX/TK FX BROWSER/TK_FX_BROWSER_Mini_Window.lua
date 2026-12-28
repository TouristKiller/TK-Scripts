-- @description TK FX BROWSER - Show or hide Mini
-- @author TouristKiller
-- @version 3.6.0
-- @about Shows or hides TK FX BROWSER Mini. Starts it when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or ""
local Windows = dofile(dir .. "TKFXBWindows.lua")
Windows.toggle(Windows.MINI)
