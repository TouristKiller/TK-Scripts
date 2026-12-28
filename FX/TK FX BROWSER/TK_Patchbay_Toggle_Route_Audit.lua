-- @description TK FX BROWSER - Patchbay: Route Audit on or off
-- @author TouristKiller
-- @version 3.8.0
-- @about Opens or closes the Route Audit

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "toggle_route_audit", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
