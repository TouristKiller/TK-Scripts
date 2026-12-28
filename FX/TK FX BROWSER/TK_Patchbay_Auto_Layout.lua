-- @description TK FX BROWSER - Patchbay: Auto layout
-- @author TouristKiller
-- @version 3.8.0
-- @about Places the nodes of the open Patchbay

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "auto_layout", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
