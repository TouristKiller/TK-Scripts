-- @description TK_Trackname_Settings_Toggle
-- @author TouristKiller
-- @version 1.2
-- @changelog:
--   v1.2: Starts TK_Trackname_in_Arrange when it is not running, and then opens Settings
-- @about Open or close the Settings window of TK Trackname in Arrange

local r = reaper
local SECTION = "TK_TRACKNAMES"
local ALIVE = 1.5 -- seconds, the same limit as InstanceGuard in the main script

local main_path = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Trackname_in_Arrange.lua"

-- The main script writes a heartbeat: id|start|beat|version|path
local function HasHeartbeat()
    local beat = r.GetExtState(SECTION, "instance"):match("^[^|]*|[^|]*|([^|]*)|")
    local age = beat and tonumber(beat) and r.time_precise() - tonumber(beat)
    return age ~= nil and age >= 0 and age < ALIVE
end

local function ToggleSettings()
    local shown = r.GetExtState(SECTION, "settings_visible") == "1"
    r.SetExtState(SECTION, "settings_visible", shown and "0" or "1", false)
end

local function Main()
    if HasHeartbeat() then return ToggleSettings() end

    if not r.file_exists(main_path) then
        r.ShowMessageBox("TK_Trackname_in_Arrange is not running, and the script was not found here:\n\n"
            .. main_path .. "\n\nPlease reinstall TK_Trackname_in_Arrange with ReaPack.", "TK Trackname", 0)
        return
    end

    local cmd = r.AddRemoveReaScript(true, 0, main_path, true)
    -- no heartbeat but the action is on: a version older than 2.4.3 is still running
    if cmd ~= 0 and r.GetToggleCommandState(cmd) == 1 then return ToggleSettings() end

    if cmd == 0 then
        r.ShowMessageBox("TK_Trackname_in_Arrange is not running and could not be started.\n\n"
            .. "Please run it from the Actions list first.", "TK Trackname", 0)
        return
    end

    -- "hidden" can only be left over from an earlier run: without this the script would start invisibly
    r.SetExtState(SECTION, "overlay_visible", "1", false)
    r.SetExtState(SECTION, "settings_visible", "1", false)
    r.Main_OnCommand(cmd, 0)
end

Main()
