-- @description TK FX BROWSER - Patchbay: Cable Shop on or off
-- @author TouristKiller
-- @version 3.8.0
-- @about Opens or closes the Cable Shop

local r = reaper
r.SetExtState("TK_PATCHBAY_ACTIONS", "command", "toggle_cable_shop", false)
r.SetExtState("TK_PATCHBAY_ACTIONS", "serial", tostring(r.time_precise()), false)
