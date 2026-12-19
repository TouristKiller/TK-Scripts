-- @noindex
-- TK Theme Pro: Toggle Zoom: switch between this zoom state and the stored one (Studio Pro's Z)
local V = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "view.lua")
V.toggle_zoom()
reaper.defer(function() end)                  -- no undo point
