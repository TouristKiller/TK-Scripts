-- @noindex
-- TK Theme Pro: what a click does while a tool of the tool bar is on. REAPER runs it by itself
-- (the bar arms it); there is no use in running it by hand or putting it on a key.
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
T.click()
