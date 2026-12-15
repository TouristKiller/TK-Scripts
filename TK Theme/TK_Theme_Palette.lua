-- @noindex
-- TK Theme's colours by role for the other TK scripts (those with "Follow TK Theme"), in
-- Data/TK Theme/palette.txt, with a counter in an ExtState that they can watch cheaply.
-- Used by the settings window, and by the watcher (TK_Theme_Metronome_Watch.lua) so the file
-- also follows a theme loaded while that window is closed. For every theme with "TK Theme" in
-- its name but TK Theme Bit, which writes its own (TK_Theme_Bit_Palette.lua). TK Theme Pro
-- does the same sums (TK_Theme_Pro_Palette.lua): both write the same text.
local r = reaper
local PAL = { SECTION = "TK Theme Palette" }

local function path() return r.GetResourcePath() .. "/Data/TK Theme/palette.txt" end

local function read()
    local f = io.open(path(), "rb")
    if not f then return "" end
    local s = f:read("a") or ""
    f:close()
    return s
end

local function mix(a, b, t)
    local out = 0
    for s = 16, 0, -8 do
        local x, y = (a >> s) & 255, (b >> s) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out
end

local function rgb(key, fallback)
    local c = r.GetThemeColor(key, 0)
    if not c or c == -1 then return fallback end
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    return (R << 16) | (G << 8) | B
end

-- the loaded theme's colours by role, 0xRRGGBB; the settings window paints itself with them too
function PAL.roles()
    local c = {
        panel = rgb("col_main_bg2", 0x252930), base = rgb("col_tracklistbg", 0x16191E),
        raised = rgb("col_seltrack", 0x2F343C), glass = rgb("col_main_editbk", 0x0A1115),
        ink = rgb("genlist_selfg", 0xC6F1FF), text = rgb("genlist_fg", 0xA3CAD8),
        dim = rgb("col_tl_fg2", 0x3A5662), accent = rgb("genlist_hilite", 0x36B9FF),
        warn = 0xFFB22E, danger = rgb("col_vuclip", 0xFF3B6B),
    }
    c.soft = mix(c.dim, c.ink, 0.45)
    return c
end

-- the loaded theme's name when this writes for it, else nil
function PAL.theme()
    local theme = (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme") or ""
    if theme:find("TK Theme", 1, true) and not theme:find("TK Theme Bit", 1, true) then return theme end
    return nil
end

-- written: the file's text as last seen, rev: the counter it belongs to (another script that
-- wrote the file moved the counter: then it's read again)
local written, rev
function PAL.publish(c)
    local theme = PAL.theme()
    if not theme then return false end
    c = c or PAL.roles()
    local now = r.GetExtState(PAL.SECTION, "rev")
    if written == nil or now ~= rev then written, rev = read(), now end
    local p = c.panel
    local lum = (((p >> 16) & 255) * 299 + ((p >> 8) & 255) * 587 + (p & 255) * 114) / 1000
    local lines = { "theme=" .. theme, "mode=" .. (lum > 128 and "light" or "dark") }
    for _, k in ipairs({ "panel", "base", "raised", "glass", "ink", "text", "dim", "soft", "accent", "warn", "danger" }) do
        lines[#lines + 1] = string.format("%s=#%06x", k, c[k] & 0xFFFFFF)
    end
    local text = table.concat(lines, "\n") .. "\n"
    if text == written then return false end
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    local f = io.open(path(), "wb")
    if not f then return false end
    f:write(text)
    f:close()
    written, rev = text, tostring(r.time_precise())
    r.SetExtState(PAL.SECTION, "rev", rev, false)
    return true
end

-- For a background script, cheap to call every frame: twice a second it looks whether another
-- theme was loaded, or another script wrote the file for another theme. Once per change, so
-- two writers can't keep each other busy.
local next_at, seen_theme, seen_rev = 0, nil, nil
function PAL.watch()
    local now = r.time_precise()
    if now < next_at then return end
    next_at = now + 0.5
    local file, count = r.GetLastColorThemeFile() or "", r.GetExtState(PAL.SECTION, "rev")
    if file == seen_theme and count == seen_rev then return end
    local theme = PAL.theme()
    if theme and (file ~= seen_theme or read():match("^theme=([^\r\n]*)") ~= theme) then PAL.publish() end
    seen_theme, seen_rev = file, r.GetExtState(PAL.SECTION, "rev")
end

return PAL
