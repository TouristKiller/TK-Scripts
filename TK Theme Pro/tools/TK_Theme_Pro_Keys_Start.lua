-- @noindex
-- TK Theme Pro: puts Studio Pro's shortcuts on when REAPER starts (Settings, Shortcuts). Started by one
-- line in Scripts/__startup.lua; there is no use in running it by hand.
dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "keys.lua").startup()
