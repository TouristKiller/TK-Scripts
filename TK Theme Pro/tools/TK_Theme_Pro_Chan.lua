-- @noindex
-- TK Theme Pro: the channel key (Studio Pro: the Channel Overview) of the transport. Opens what TK Theme Pro's settings chose
-- for it (Transport card); REAPER's own window when that is not installed. A theme can only put a
-- fixed action on a key: this script is that action, the transport shows it only once it is chosen.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local T = dofile(HERE .. "tools.lua")
T.press_key("Chan")
r.defer(function() end)                       -- no undo point
