-- @description TK FX BROWSER - Show or hide the Screenshots window
-- @author TouristKiller
-- @version 3.6.0
-- @about Shows or hides the Screenshots window of TK FX BROWSER. Starts TK FX BROWSER when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") or ""
local Windows = dofile(dir .. "TKFXBWindows.lua")
Windows.toggle_screenshots()
