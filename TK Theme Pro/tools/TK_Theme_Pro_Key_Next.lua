-- @noindex
-- TK Theme Pro: a key of the transport that runs the action you chose for it (settings, Transport)
local HERE, NAME = debug.getinfo(1, "S").source:match("^@?(.*[\\/])TK_Theme_Pro_Key_(%w+)%.lua$")
dofile(HERE .. "transport.lua").press(NAME)
reaper.defer(function() end)                       -- no undo point
