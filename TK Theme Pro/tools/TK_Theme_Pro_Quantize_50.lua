-- @noindex
-- TK Theme Pro: Quantize halfway (50 %) (Studio Pro's Alt+Q)
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
T.quantize(0.5)
