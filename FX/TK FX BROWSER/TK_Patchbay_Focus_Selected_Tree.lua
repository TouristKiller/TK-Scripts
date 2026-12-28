-- @description TK FX BROWSER - Patchbay: Focus selected tree
-- @author TouristKiller
-- @version 3.8.0
-- @about Shows the whole folder tree of the selected tracks

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "focus_selected_tree", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
