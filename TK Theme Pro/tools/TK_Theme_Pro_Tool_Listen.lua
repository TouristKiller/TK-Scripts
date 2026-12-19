-- @noindex
-- TK Theme Pro: the listen tool of the tool bar. Again: back to the arrow.
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
T.pick("Listen")
reaper.defer(function() end)                  -- no undo point
