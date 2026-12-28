-- @noindex
-- Part of TK Slot Machine: replaces the slot of the focused FX on all selected tracks, or on all tracks.

dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKSlotMachinePicker.lua").run("focused")
