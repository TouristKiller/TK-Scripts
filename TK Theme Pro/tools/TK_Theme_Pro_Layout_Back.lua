-- @noindex
-- TK Theme Pro: back to your own layout, as it was before the Studio Pro layout (TK_Theme_Pro_Layout.lua).
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
reaper.SetExtState("TK Theme Pro Layout", "do", "back", false)
dofile(HERE .. "TK_Theme_Pro_Layout.lua")
