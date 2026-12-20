-- @noindex
-- Keeps TK Theme Pro's colours right for the other TK scripts, and the transport's lit keys in
-- step, while REAPER runs, also with the settings window closed. Started by one line in Scripts/__startup.lua; the settings window
-- puts it there and takes it away ("Also when this window is closed").
local PAL = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Pro_Palette.lua")
PAL.renew_start()
local LOOK = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools/look.lua")
-- the theme was installed again: your own background colours (Settings, Appearance) have to come back
if PAL.loaded() and LOOK.lost() and LOOK.apply(LOOK.get()) then PAL.sync() end
-- the tool bar puts the mouse back when it closes; after a crash, and without it, this does
if not PAL.at_start("bar") then dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools/tools.lua").link(false) end
local function loop()
  PAL.watch()
  reaper.defer(loop)
end
loop()
