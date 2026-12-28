-- @description TK FX BROWSER - Patchbay: Center view
-- @author TouristKiller
-- @version 3.8.0
-- @about Centers the view of the open Patchbay

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "center_view", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
