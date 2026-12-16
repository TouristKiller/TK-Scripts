-- @noindex
-- @description TK Kit Maker: Play/stop the beat
-- @author TouristKiller
--
-- Plays and stops the beat in Kit Maker, whichever window has the keyboard. Give
-- it a key in the Action List. When Kit Maker is not open, or has no kit, it
-- works REAPER's own transport, so it can also have the space bar.

local r = reaper
local SECTION = "TK_Kit_Maker"

local seen = tonumber(r.GetExtState(SECTION, "alive")) or 0
local age = r.time_precise() - seen
if seen > 0 and age >= 0 and age < 2 then
  r.SetExtState(SECTION, "command", "toggle", false)
else
  r.Main_OnCommand(40044, 0) -- Transport: Play/stop
end
r.defer(function() end) -- (nothing here to undo)
