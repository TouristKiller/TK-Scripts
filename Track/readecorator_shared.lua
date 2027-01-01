-- Shared by TK_ReaDecorator and its separate actions: where the settings live, whether the
-- main script runs, and the on/off state of the toolbar buttons.

local r = reaper
local M = {}

M.dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""

-- The settings of TK Trackname in Arrange, as this script was called before 3.0.0
M.section = "TK_TRACKNAMES"
-- The heartbeat is shared with TK Trackname in Arrange: only one of them can run
M.guard_section = "TK_TRACKNAMES"
M.main_file = "TK_ReaDecorator.lua"

local ALIVE = 1.5 -- seconds, the same limit as InstanceGuard in the main script

-- "own" when ReaDecorator runs, "other" when a Trackname runs, nil when neither does
function M.running()
    local beat, path = r.GetExtState(M.guard_section, "instance"):match("^[^|]*|[^|]*|([^|]*)|[^|]*|(.*)$")
    local age = tonumber(beat or "") and r.time_precise() - tonumber(beat)
    if not age or age < 0 or age >= ALIVE then return nil end
    return path:sub(-#M.main_file) == M.main_file and "own" or "other"
end

-- ---------------------------------------------------------------- toolbar buttons

local shown = {}

local function light(cmd, on)
    r.SetToggleCommandState(0, cmd, on and 1 or 0)
    r.RefreshToolbar2(0, cmd)
end

-- Called by a separate action: remembers which command it is, so the main script can
-- keep its button right when the setting is changed in the Settings window
function M.register(name)
    local _, _, _, cmd = r.get_action_context()
    if not cmd or cmd <= 0 then return end
    local id = r.ReverseNamedCommandLookup(cmd)
    if id then r.SetExtState(M.section, "action_" .. name, "_" .. id, true) end
    return cmd
end

-- The actions whose button lights up, and when. Main script, every so often.
function M.show_states(settings, item_buttons)
    M.show_state("settings", r.GetExtState(M.section, "settings_visible") == "1")
    M.show_state("overlay", r.GetExtState(M.section, "overlay_visible") ~= "0")
    M.show_state("labels", r.GetExtState(M.section, "labels_hidden_v2") ~= "1")
    M.show_state("dark_parent", settings.darker_parent_tracks)
    M.show_state("parent_names", settings.show_parent_tracks)
    M.show_state("child_names", settings.show_child_tracks)
    M.show_state("normal_names", settings.show_normal_tracks)
    M.show_state("grid", settings.overlay_grid_enabled)
    M.show_state("time_selection", settings.timesel_enabled)
    if item_buttons ~= nil then M.show_state("item_buttons", item_buttons) end
end

-- When the main script stops. The item buttons are REAPER's own setting: that one stays.
function M.dim_states()
    for _, name in ipairs({ "settings", "overlay", "labels", "dark_parent", "parent_names", "child_names",
        "normal_names", "grid", "time_selection" }) do
        M.show_state(name, false)
    end
end

-- Lights or dims the button of an action (only when something changed)
function M.show_state(name, on)
    on = on and true or false
    if shown[name] == on then return end
    local id = r.GetExtState(M.section, "action_" .. name)
    if id == "" then return end
    local cmd = r.NamedCommandLookup(id)
    if cmd == 0 then return end
    light(cmd, on)
    shown[name] = on
end

-- ---------------------------------------------------------------- switching from an action

-- Starts the main script. False when it could not be found.
function M.start()
    local path = M.dir .. M.main_file
    local cmd = r.file_exists(path) and r.AddRemoveReaScript(true, 0, path, true) or 0
    if cmd == 0 then
        r.ShowMessageBox("ReaDecorator could not be started. The script was not found here:\n\n" .. path, "ReaDecorator", 0)
        return false
    end
    -- "hidden" can only be left over from an earlier run
    r.SetExtState(M.section, "overlay_visible", "1", false)
    r.Main_OnCommand(cmd, 0)
    return true
end

function M.other_runs()
    r.ShowMessageBox("TK Trackname in Arrange is running now.\n\nStop it first; then use this action again to start ReaDecorator.",
        "ReaDecorator", 0)
end

-- One separate on/off action. Running: the main script switches the setting itself.
-- Not running: the function is turned on and ReaDecorator starts.
function M.toggle_action(name, key)
    M.register(name)
    local state = M.running()
    if state == "own" then
        r.SetExtState(M.section, "request", r.GetExtState(M.section, "request") .. key .. "|", false)
        return
    end
    if state == "other" then return M.other_runs() end
    r.SetExtState(M.section, "request", "on:" .. key .. "|", false)
    if not M.start() then r.SetExtState(M.section, "request", "", false) end
end

-- "labels": everything written or drawn on the tracks at once, the track colors stay. What was
-- on is remembered. The same settings as the old TK_Trackname_Labels_Toggle.
local LABEL_KEYS = {
    "show_label", "show_track_icons", "show_info_line", "label_border", "show_track_numbers", "show_parent_label",
    "show_first_fx", "show_envelope_names", "show_lane_names", "folder_border", "track_border", "show_freeze_icon", "show_note_icon", "show_note_text", "text_hover_enabled",
    "text_hover_hide", "text_opacity", "envelope_text_opacity", "icon_opacity", "label_alpha", "border_opacity",
    "label_border_opacity",
}

function M.toggle_labels(settings, only_on)
    local hidden = r.GetExtState(M.section, "labels_hidden_v2") == "1"
    if hidden then
        local saved = r.GetExtState(M.section, "labels_saved_v2")
        local ok, values = pcall(M.json.decode, saved)
        if saved ~= "" and ok and type(values) == "table" then
            for _, key in ipairs(LABEL_KEYS) do
                if values[key] ~= nil then settings[key] = values[key] end
            end
        end
    elseif only_on then
        return false
    else
        local saved = {}
        for _, key in ipairs(LABEL_KEYS) do saved[key] = settings[key] end
        r.SetExtState(M.section, "labels_saved_v2", M.json.encode(saved), true)
        for _, key in ipairs(LABEL_KEYS) do
            local kind = type(settings[key])
            if kind == "boolean" then settings[key] = false elseif kind == "number" then settings[key] = 0.0 end
        end
    end
    settings.hide_all_labels = false
    r.SetExtState(M.section, "labels_hidden_v2", hidden and "0" or "1", true)
    return true
end

-- Main script: carries out what the separate actions asked for. True when a setting changed.
function M.take_requests(settings)
    local request = r.GetExtState(M.section, "request")
    if request == "" then return false end
    r.SetExtState(M.section, "request", "", false)
    local changed = false
    for word in request:gmatch("[^|]+") do
        local key = word:match("^on:(.+)$")
        if (key or word) == "labels" then
            changed = M.toggle_labels(settings, key ~= nil) or changed
        elseif key then
            if type(settings[key]) == "boolean" then settings[key], changed = true, true end
        elseif type(settings[word]) == "boolean" then
            settings[word], changed = not settings[word], true
        end
    end
    return changed
end

return M
