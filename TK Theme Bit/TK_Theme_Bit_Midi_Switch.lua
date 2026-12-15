-- TK Theme Bit - switches between REAPER's MIDI editor and your own (Settings > Transport >
-- MIDI editor opens). When one is open, the selected clip opens in the other. For a key or
-- a toolbar button.
local r = reaper
local dir = ({r.get_action_context()})[2]:match("^(.*)[\\/]")
local now = dofile(dir .. "/TK_Theme_Bit_Midi.lua").switch()
local x, y = r.GetMousePosition()
r.TrackCtl_SetToolTip(now and "MIDI editor: " .. now
  or "Choose your own MIDI editor first: TK Theme Bit settings > Transport > MIDI editor opens", x + 10, y + 10, true)
