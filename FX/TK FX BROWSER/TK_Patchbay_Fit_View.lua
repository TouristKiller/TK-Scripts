-- @description TK FX BROWSER - Patchbay: Fit view
-- @author TouristKiller
-- @version 3.8.0
-- @about Shows everything in the open Patchbay

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "fit_view", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
