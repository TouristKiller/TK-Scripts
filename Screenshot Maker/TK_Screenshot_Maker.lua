-- @description TK Screenshot Maker
-- @author TouristKiller
-- @version 1.0.0
-- @changelog:
--   v1.0.0:
--       + First release. Makes the plugin screenshots and track icons that the TK Scripts show, and takes pictures of REAPER, a part of your screen or a script window.
--       + Plugins: all plugins that REAPER knows, with what is missing. Tick one or a thousand and make their screenshot, track icon or both. Right-click a plugin to skip it.
--       + Track FX: the plugins on the selected track. Pictures are taken as you have set them up, and an icon can go on the track right away.
--       + Windows: a picture of any script window, of REAPER, or of an area you drag, with a countdown if you want.
--       + Colours: its own, or those of your REAPER theme.
--       + One folder for all TK scripts: Move... in the settings brings your existing screenshots to TK Scripts/Shared. Nothing is written over, and it waits until your other TK scripts are up to date.
--       + Needs ReaImGui 0.10 or newer and js_ReaScriptAPI.
-- @about
--   Makes the plugin screenshots and track icons that the TK Scripts show, and takes
--   pictures of REAPER, your screen or a script window.
--   Needs ReaImGui and js_ReaScriptAPI.

local r = reaper

if not (r.ImGui_CreateContext and r.ImGui_CreateFontFromFile) then
    r.ShowMessageBox("TK Screenshot Maker needs ReaImGui 0.10 or newer.\n\nInstall 'ReaImGui: ReaScript binding for Dear ImGui' with\nExtensions > ReaPack > Browse packages, and restart REAPER.", "TK Screenshot Maker", 0)
    return
end

local folder = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local shots = dofile(folder .. "TK_Screenshot_Load.lua")(folder)
if not shots.engine.maker_open(true) then shots.window().open() end
