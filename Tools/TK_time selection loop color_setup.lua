-- @description TK_time selection loop color_setup (now part of ReaDecorator)
-- @author TouristKiller
-- @version 3.0
-- @changelog
--   + This script is now part of ReaDecorator. Starting it tells you where to find it
-- @about Only tells where this went. It will be removed later

local r = reaper
local OLD, ACTION, PAGE = "TK time selection loop color", "TK_ReaDecorator_Time_Selection", "6"
local SECTION, MAIN = "TK_TRACKNAMES", "TK_ReaDecorator.lua"
local IS_MAIN = false

-- Once per REAPER session is enough; this may be a startup action
if not IS_MAIN then
    if r.GetExtState(SECTION, "moved_" .. OLD) == "1" then return end
    r.SetExtState(SECTION, "moved_" .. OLD, "1", false)
end

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
-- (no ".." in the path: REAPER would list the same script twice)
local parent, sep = dir:match("^(.*[\\/])[^\\/]+([\\/])$")
local path = (parent or "") .. "Track" .. (sep or "/") .. MAIN
if not r.file_exists(path) then path = r.GetResourcePath() .. "/Scripts/TK Scripts/Track/" .. MAIN end

if not r.file_exists(path) then
    local text = OLD .. " has moved.\n\nIt is now part of ReaDecorator, the new name of TK Trackname in Arrange."
    if r.ReaPack_BrowsePackages then
        if r.ShowMessageBox(text .. "\n\nOpen it in ReaPack?", "TK Scripts", 4) == 6 then
            r.ReaPack_BrowsePackages('"TK ReaDecorator"')
        end
    else
        r.ShowMessageBox(text .. "\n\nYou find it in ReaPack as TK ReaDecorator.", "TK Scripts", 0)
    end
    return
end

-- Which copy runs now: ReaDecorator, an older Trackname that was not restarted yet, or none
local beat, running = r.GetExtState(SECTION, "instance"):match("^[^|]*|[^|]*|([^|]*)|[^|]*|(.*)$")
local age = tonumber(beat or "") and r.time_precise() - tonumber(beat)
if not age or age < 0 or age >= 1.5 then running = nil end
local own = running and running:sub(-#MAIN) == MAIN

local text, title = nil, "ReaDecorator"
if IS_MAIN then
    text = "TK Trackname in Arrange is now called ReaDecorator. Your settings and presets are still there.\n\n"
        .. "The action is now: " .. ACTION .. "\nUse it for your toolbar button, shortcut or startup action; this old one will disappear.\n\n"
        .. (own and "ReaDecorator is running. Open its Settings?" or "Start ReaDecorator now?")
else
    text = OLD .. " is now part of ReaDecorator.\n\n"
        .. (ACTION ~= "" and "The action is now: " .. ACTION .. "\n\n" or "")
        .. "Open its page in the ReaDecorator Settings?"
end
if r.ShowMessageBox(text, title, 4) ~= 6 then return end

if running and not own then
    r.ShowMessageBox("An older TK Trackname in Arrange is still running.\n\nRestart REAPER, then start " .. "TK_ReaDecorator.", title, 0)
    return
end
if own or not IS_MAIN then
    r.SetExtState(SECTION, "open_page", PAGE, false)
    r.SetExtState(SECTION, "settings_visible", "1", false)
end
if not own then
    local cmd = r.AddRemoveReaScript(true, 0, path, true)
    if cmd ~= 0 then r.Main_OnCommand(cmd, 0) end
end
