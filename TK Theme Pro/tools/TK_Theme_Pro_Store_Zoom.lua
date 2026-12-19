-- @noindex
-- TK Theme Pro: Store Zoom: remember this zoom state for Toggle Zoom (Studio Pro's Shift+Z)
local V = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "view.lua")
V.store_zoom()
reaper.defer(function() end)                  -- no undo point
