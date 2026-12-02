-- @description TK Bit Browser
-- @author TouristKiller
-- @about Bitwig's browser on its own: plug-ins, TK Theme Bit's devices, FX chains and track
--   templates by kind, category, creator, your REAPER FX folders and collections. What you pick
--   goes on the selected track (after the FX selected in its open FX window, else at the end).
--   Works without the Devices panel and without the theme.
--
-- It is the Devices panel's browser (the same code, one place): this loads that script in its
-- browser-only mode, which draws the browser and nothing else.
TKBIT_BROWSER = true
local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
dofile(dir .. "TK_Theme_Bit_Devices_Panel.lua")
