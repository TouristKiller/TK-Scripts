-- @noindex
-- TK Theme Pro: the arrow tool of the tool bar. Again, with the arrow on: the next alternative
-- tool (the one Ctrl gives), as the 1 key does in Studio Pro.
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
if T.current() == "Arrow" then T.next_alt() else T.pick("Arrow") end
reaper.defer(function() end)                  -- no undo point
