-- @noindex
-- TK Theme Pro: Quantize: the notes selected in the MIDI editor, or the selected items (a MIDI item: all its notes), with the Quantize panel's settings (Studio Pro's Q)
local T = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools.lua")
T.quantize()
