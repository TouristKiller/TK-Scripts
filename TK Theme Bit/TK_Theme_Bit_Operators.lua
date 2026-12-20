-- TK Theme Bit - Operators: the note operators of the Inspector (Chance, Repeats, Occurrence, Recurrence) in a
-- small window of their own, for the notes selected in the MIDI editor. Give it a key or a toolbar button, also in
-- the MIDI editor's section. Run it again to close it. The pin keeps it in front of a MIDI editor that fills the
-- screen. The window itself is in TK_Theme_Bit_Inspector.lua, so both always do the same.
local r = reaper
-- open already, from the other section (Main / MIDI editor): that one closes
local t = tonumber(r.GetExtState("TK Theme Bit", "ops_open")) or 0
local ago = r.time_precise() - t
if ago >= 0 and ago < 1 then
  r.SetExtState("TK Theme Bit", "ops_close", "1", false)
  return
end
TKBIT_OPS = true
dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Inspector.lua")
