-- @description TK Theme Dark: keep the transport's metronome button and grid box in step
-- @author TouristKiller
-- @version 0.9.99.2
-- A theme can't read whether the metronome, count-in or snap is on, or what the grid is,
-- so this background script passes them on as theme parameters: tkTransMetroOn,
-- tkCountInOn (TK_Theme_Count.lua), and
-- tkGridV, tkGridA and tkSnapOn for the grid box. It also keeps the grid box's
-- adaptive grid in step with the zoom, and switches between Light and Dark by the
-- time of day when that's on (TK_Theme_Auto.lua), and passes a newly loaded theme's
-- colours on to the other TK scripts (TK_Theme_Palette.lua). Started by the metronome button,
-- the grid box and the snap button; run it from __startup.lua to have them right
-- from the start.
local r = reaper
local TOGGLE, PARAM = 40364, "tkTransMetroOn"
local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])")
local Grid = dofile(here .. "TK_Theme_Grid.lua")
local Auto = dofile(here .. "TK_Theme_Auto.lua")
-- the count-in button (0.9.99.2), as tkCountInOn; an older theme has no such parameter
local Count = dofile(here .. "TK_Theme_Count.lua")
local count_shown
local Palette = dofile(here .. "TK_Theme_Palette.lua")

-- running this again replaces the running copy, without REAPER's dialog
if r.set_action_options then r.set_action_options(3) end

local function find_param()
    local i = 0
    while true do
        local name = r.ThemeLayout_GetParameter(i)
        if not name then return nil end
        if name == PARAM then return i end
        i = i + 1
    end
end

local idx, shown
local next_check, next_beat, next_auto = 0, 0, 0

-- the settings script, without its window, changes the look as its Look page would
local function switch_look(theme)
    local path = here .. "TK_Theme_Settings.lua"
    local f = io.open(path, "rb")
    if not f then return false end
    f:close()
    local cmd = r.AddRemoveReaScript(true, 0, path, true)
    if not cmd or cmd <= 0 then return false end
    Auto.request(theme)
    r.Main_OnCommand(cmd, 0)
    return true
end

local function loop()
    -- "Back to normal REAPER" on the settings' Reset page
    if r.GetExtState("TK_Theme_Watch", "quit") ~= "" then
        for _, key in ipairs({ "quit", "beat", "version" }) do r.DeleteExtState("TK_Theme_Watch", key, false) end
        return
    end
    local now = r.time_precise()
    -- parameter numbers change with the theme: look it up again now and then
    if now >= next_check then
        next_check = now + 2
        if not idx or r.ThemeLayout_GetParameter(idx) ~= PARAM then
            idx = find_param()
            shown, count_shown = nil, nil
            Grid.forget()
        end
    end
    if now >= next_beat then
        next_beat = now + 1
        Grid.beat()
        r.SetExtState("TK_Theme_Watch", "version", Auto.WATCHER, false)
    end
    -- once a minute, and every few seconds while a switch waits for the transport to stop
    if now >= next_auto then
        local done = Auto.step(switch_look)
        next_auto = now + (done == "waiting" and 3 or 60)
        if done == "switched" then
            idx, next_check = nil, 0
            Grid.forget()
        end
    end
    if idx then
        local on = r.GetToggleCommandState(TOGGLE) == 1 and 1 or 0
        if on ~= shown then
            shown = on
            r.ThemeLayout_SetParameter(idx, on, false)
            r.ThemeLayout_RefreshAll()
        end
        local ci = Count.param(Count.ON_PARAM)
        if ci then
            local on = Count.on() and 1 or 0
            if on ~= count_shown then
                count_shown = on
                r.ThemeLayout_SetParameter(ci, on, false)
                r.ThemeLayout_RefreshAll()
            end
        end
    end
    Palette.watch()
    Grid.adapt()
    Grid.show(Grid.read())
    r.defer(loop)
end

loop()
