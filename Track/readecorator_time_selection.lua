-- Colors of the time selection and the loop, while ReaDecorator runs.
-- Replaces the separate script "TK_time selection loop color".

local r = reaper
local M = {}

M.defaults = {
    timesel_enabled      = false,
    timesel_color        = 0xFFFFFFFF,  -- RGBA: loop (repeat) is off
    timesel_loop_color   = 0x0000FFFF,  -- loop is on
    timesel_target       = 1,           -- 1 = both, 2 = loop area only, 3 = time selection only
    timesel_midi_enabled = false,
    timesel_midi_color   = 0xFF0000FF,  -- MIDI editor, loop is on
    timesel_disco        = false,
}

local OLD = "TK_time selection loop color"
local KEYS = { "col_tl_bgsel", "col_tl_bgsel2", "midi_selbg" }
local THEME = -1        -- SetThemeColor: back to the color of the theme
local DISCO_STEP = 0.05 -- seconds

local applied = {}      -- [theme key] = the color this script put there; nil = the theme's own
local theme_file, theme_at = nil, 0
local hue, hue_at = 0, 0

local function native(rgba)
    return r.ColorToNative((rgba >> 24) & 0xFF, (rgba >> 16) & 0xFF, (rgba >> 8) & 0xFF)
end

local function rainbow(now)
    if now - hue_at >= DISCO_STEP or now < hue_at then
        hue, hue_at = (hue + 0.02) % 1, now
    end
    local function part(shift)
        local x = math.abs(((hue + shift) % 1) * 6 - 3) - 1
        return math.floor(math.max(0, math.min(1, x)) * 255)
    end
    return r.ColorToNative(part(0), part(2 / 3), part(1 / 3))
end

local function put(want)
    local changed = false
    for i, key in ipairs(KEYS) do
        local color = want[i]
        if (applied[key] or THEME) ~= color then
            r.SetThemeColor(key, color, 0)
            applied[key] = color ~= THEME and color or nil
            changed = true
        end
    end
    if changed then
        r.UpdateArrange()
        r.UpdateTimeline()
    end
end

-- Every frame
function M.update(S)
    if not S.timesel_enabled then
        if next(applied) then put({ THEME, THEME, THEME }) end
        return
    end
    local now = r.time_precise()
    if now - theme_at > 1 or now < theme_at then
        theme_at = now
        local file = r.GetLastColorThemeFile()
        if theme_file and file ~= theme_file then
            -- another theme brings its own colors: put ours there again
            for key in pairs(applied) do applied[key] = "old theme" end
        end
        theme_file = file
    end
    local looping = r.GetSetRepeat(-1) == 1
    local color
    if not looping then
        color = native(S.timesel_color)
    elseif S.timesel_disco then
        color = rainbow(now)
    else
        color = native(S.timesel_loop_color)
    end
    put({
        S.timesel_target ~= 2 and color or THEME,
        S.timesel_target ~= 3 and color or THEME,
        S.timesel_midi_enabled and native(looping and S.timesel_midi_color or S.timesel_color) or THEME,
    })
end

-- When the script stops: only what was changed here goes back
function M.release()
    if next(applied) then put({ THEME, THEME, THEME }) end
end

-- Once: the colors chosen in the separate script
function M.import(S, section)
    if r.GetExtState(section, "timesel_imported") == "1" then return end
    r.SetExtState(section, "timesel_imported", "1", true)
    local function color(old_key, key)
        local value = tonumber(r.GetExtState(OLD, old_key))
        if not value then return end
        local red, green, blue = r.ColorFromNative(math.floor(value) & 0xFFFFFF)
        S[key] = (red << 24) | (green << 16) | (blue << 8) | 0xFF
    end
    local function on(old_key) return r.GetExtState(OLD, old_key) == "1" end
    color("loop_color", "timesel_loop_color")
    color("default_color", "timesel_color")
    color("midi_color", "timesel_midi_color")
    if r.HasExtState(OLD, "only_loop") then
        S.timesel_target = on("only_loop") and 2 or on("only_arrange") and 3 or 1
        S.timesel_midi_enabled = on("enable_midi")
        S.timesel_disco = on("disco_mode")
    end
end

-- The command of the separate script when it runs now, else nil
local old_cmd
function M.old_running()
    if old_cmd == nil then
        local path = r.GetResourcePath() .. "/Scripts/TK Scripts/Tools/" .. OLD .. ".lua"
        old_cmd = r.file_exists(path) and r.AddRemoveReaScript(true, 0, path, true) or 0
    end
    if old_cmd ~= 0 and r.GetToggleCommandState(old_cmd) == 1 then return old_cmd end
end

return M
