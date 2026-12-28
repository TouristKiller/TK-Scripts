-- @description TK FX BROWSER - Patchbay: Show all tracks
-- @author TouristKiller
-- @version 3.8.0
-- @about Shows all tracks again

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "show_all_tracks", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
