-- TK Theme Bit - the "+" at the top of a mixer strip's device area: selects THAT strip's track
-- (the track under the mouse) and opens TK Bit Browser for it. What you pick goes at the end of
-- its chain (or after the FX shown in its FX window); the browser starts in the section that
-- fits there (Instruments on an empty instrument track, else Audio FX), as Bitwig's mixer "+".

local x, y = reaper.GetMousePosition()
local track = reaper.GetTrackFromPoint(x, y)
if track then reaper.SetOnlyTrackSelected(track) end
-- TK Bit Browser already open on its own: it follows the selected track, so that is all
local alive = tonumber(reaper.GetExtState("TK Bit Browser", "alive")) or 0
if reaper.time_precise() - alive < 1 then return end
-- clicked again while this one is open: the open one ends and this one opens for the new track
-- (no "script is already running" question)
if reaper.set_action_options then reaper.set_action_options(1) end
TKBIT_STRIP = true
local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
dofile(dir .. "TK_Theme_Bit_Browser.lua")
