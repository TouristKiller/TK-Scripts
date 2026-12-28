-- @description TK FX BROWSER - Patchbay: Focus selected subtree
-- @author TouristKiller
-- @version 3.8.0
-- @about Shows the selected tracks and the tracks in them

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "focus_selected_subtree", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
