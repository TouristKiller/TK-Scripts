-- @description TK_ReaDecorator_Settings
-- @author TouristKiller
-- @version 3.0.0
-- @about Open or close the Settings window. Starts ReaDecorator when it is not running

local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local Shared = dofile(dir .. "readecorator_shared.lua")
local r = reaper
local state = Shared.running()

Shared.register("settings")
if state == "other" then
    Shared.other_runs()
    return
elseif state == "own" then
    local shown = r.GetExtState(Shared.section, "settings_visible") == "1"
    r.SetExtState(Shared.section, "settings_visible", shown and "0" or "1", false)
    if shown then return end
else
    r.SetExtState(Shared.section, "settings_visible", "1", false)
    if not Shared.start() then return end
end

-- Somebody who cannot see the Settings window cannot reach its Help page either. So look
-- whether it really comes, and offer the report when it does not. Pressing the action again
-- must not ask about a running script: that needs REAPER 7.03 or newer.
if not r.set_action_options then return end
r.set_action_options(3)
local began, running_since = r.time_precise(), nil

local function watch()
    local now = r.time_precise()
    if (tonumber(r.GetExtState(Shared.section, "settings_drawn")) or 0) > began then return end
    if r.GetExtState(Shared.section, "settings_visible") ~= "1" then return end
    running_since = running_since or (Shared.running() == "own" and now) or nil
    if running_since and now - running_since > 4 then
        local answer = r.ShowMessageBox("The Settings window did not open.\n\nMake a report for the forum? It opens in REAPER's "
            .. "console, ready to copy. Nothing is sent.", "ReaDecorator", 4)
        if answer == 6 then
            local Report = dofile(dir .. "readecorator_report.lua")
            r.ClearConsole()
            r.ShowConsoleMsg(Report.build({ section = Shared.section, guard_section = Shared.guard_section }))
        end
        return
    end
    if now - began < 30 then r.defer(watch) end
end
r.defer(watch)
