-- @description TK FX BROWSER - Snapshot FX
-- @author TouristKiller
-- @version 1.1
-- @about
--   Standalone action: make screenshots of the FX on the selected track.
--   Opens TK Screenshot Maker on its Track FX tab.

local r = reaper

if not (r.ImGui_CreateContext and r.ImGui_CreateFontFromFile) then
    r.ShowMessageBox("Snapshot FX needs ReaImGui 0.10 or newer.\n\nInstall 'ReaImGui: ReaScript binding for Dear ImGui' with\nExtensions > ReaPack > Browse packages, and restart REAPER.", "TK Snapshot FX", 0)
    return
end

local folder = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local shots = dofile(folder .. "TK_Screenshot_Load.lua")(folder)
if not shots.engine.maker_open(true) then shots.window().open({ tab = "track" }) end
