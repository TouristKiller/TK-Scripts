-- @noindex
-- TK Theme Pro: Restore timing: back to where they were before they were quantized (Studio Pro's Shift+Q)
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
T.restore()
