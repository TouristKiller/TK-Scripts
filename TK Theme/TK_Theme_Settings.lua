-- @description TK Theme: settings
-- @author TouristKiller
-- @version 0.9.21
-- The theme's own settings window, in place of the Default 7 Theme Adjuster
-- (rtconfig.txt names it with adjuster_script). Its colours are read from the
-- loaded theme, so it follows whatever the theme looks like.
--   Layout pages   ThemeLayout parameters, applied live
--   Colours        SetThemeColor live, written to the .ReaperTheme on Save
--   Dark mode      win32_darkmode(_colors) in reaper.ini, read by REAPER at startup
--   Reset          everything above back to how the theme comes, and undoing that
local r = reaper

-- run by the watcher to change the look by the time of day: no window, no message
local Auto = dofile(debug.getinfo(1, "S").source:match("^@(.*[\\/])") .. "TK_Theme_Auto.lua")
local AUTO_LOOK = Auto.take_request()

if not r.ImGui_CreateContext then
    if AUTO_LOOK then return end
    r.ShowMessageBox("This window needs ReaImGui (install it with ReaPack).", "TK Theme Settings", 0)
    return
end

-- PushFont takes a size since ReaImGui 0.10; older versions would stop with an error
do
    local _, _, version = r.ImGui_GetVersion()
    local major, minor = tostring(version):match("^(%d+)%.(%d+)")
    if not major or tonumber(major) == 0 and tonumber(minor) < 10 then
        if AUTO_LOOK then return end
        r.ShowMessageBox("This window needs ReaImGui 0.10 or newer (found " .. tostring(version)
            .. "). Update it with ReaPack.", "TK Theme Settings", 0)
        return
    end
end

local SCRIPT = "TK Theme Settings"
-- set by TK_Theme_Metronome_Watch.lua as things change: no settings, so presets and undo leave them
local LIVE = { tkTransMetroOn = true, tkGridV = true, tkGridA = true, tkSnapOn = true, tkCountInOn = true }
local IS_WINDOWS = r.GetOS():find("Win", 1, true) ~= nil    -- dark mode colours exist only there
local here = debug.getinfo(1, "S").source:match("^@(.*[\\/])")
local ini = r.get_ini_file()
local undo_dir = r.GetResourcePath() .. "/Data/TK Theme/last_reset"
local LISTS_SECTION = "TK_Theme_TCP_Lists"      -- shared with TK_Theme_Toggle_TCP_Lists.lua
local THEME_DARKMODE = "252930 2f343c a3cad8 3a5662 252930 252930 16191e 0a1115 a3cad8 567581 050608 "
    .. "2f343c 2f343c 252930 a3cad8 c6f1ff 16191e 2f343c 252930 21516d 2f343c 1f2329 36b9ff"

local ctx = r.ImGui_CreateContext(SCRIPT)
local font = r.ImGui_CreateFont(IS_WINDOWS and "Bahnschrift" or "sans-serif")
r.ImGui_Attach(ctx, font)

-- ---------------------------------------------------------------- files

local function read_all(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    return s
end

local function write_all(path, s)
    local f = io.open(path, "wb")
    if not f then return false end
    f:write(s)
    f:close()
    return true
end

local function ini_get(key)
    return (read_all(ini) or ""):match("[\r\n]" .. key .. "=([^\r\n]*)")
end

-- value nil removes the key; a new key goes straight under [reaper]
local function ini_set(key, value)
    local s = read_all(ini)
    if not s then return false end
    local line = "([\r\n])" .. key .. "=[^\r\n]*"
    if s:find(line) then
        if value then
            s = s:gsub(line, function(c) return c .. key .. "=" .. value end, 1)
        else
            s = s:gsub("[\r\n]+" .. key .. "=[^\r\n]*", "", 1)
        end
    elseif value then
        local eol = s:find("\r\n", 1, true) and "\r\n" or "\n"
        local _, stop = s:lower():find("%[reaper%][\r\n]+")
        if not stop then return false end
        s = s:sub(1, stop) .. key .. "=" .. value .. eol .. s:sub(stop + 1)
    end
    local ok = write_all(ini, s)
    -- the dark mode colours this window wrote last ("-": REAPER's original), so colours another
    -- theme or script put there can be told from yours (dark.notice_wanted)
    if ok and key == "win32_darkmode_colors" then r.SetExtState(SCRIPT, "dark_written", value or "-", true) end
    return ok
end

-- the theme's editable colour file; a zip can't be written, its loose copy can
local function theme_file()
    local path = r.GetLastColorThemeFile() or ""
    path = path:gsub("Zip$", "")
    if path:match("%.ReaperTheme$") and read_all(path) then return path end
    return nil
end

-- ---------------------------------------------------------------- colours

local function rgba(rgb, a)
    return (rgb << 8) | (a or 255)
end

local function rgb_from_hex(hex)
    return tonumber(hex, 16) or 0
end

local function native_to_rgb(c)
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    return (R << 16) | (G << 8) | B
end

local function rgb_to_native(rgb)
    return r.ColorToNative((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255)
end

-- A .ReaperTheme holds red in its low byte on every system. Native colours only do on
-- Windows: on Mac and Linux red and blue are the other way around.
local function file_to_native(value)
    return r.ColorToNative(value & 255, (value >> 8) & 255, (value >> 16) & 255) & 0xFFFFFF
end

local function native_to_file(c)
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    return R | (G << 8) | (B << 16)
end

local function mix(a, b, t)
    local out = 0
    for shift = 16, 0, -8 do
        local x, y = (a >> shift) & 255, (b >> shift) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << shift)
    end
    return out
end

local function theme_rgb(key, fallback)
    local c = r.GetThemeColor(key, 0)
    if not c or c == -1 then return fallback end
    return native_to_rgb(c)
end

local UI = {}

-- this window's own colours by role, from the loaded theme, also written for the other TK
-- scripts that follow TK Theme (TK_Theme_Palette.lua)
local Palette = dofile(here .. "TK_Theme_Palette.lua")

local function refresh_palette()
    for k, v in pairs(Palette.roles()) do UI[k] = v end
    Palette.publish(UI)
end

local function push_theme()
    local c = {
        WindowBg = UI.panel, ChildBg = UI.base, PopupBg = UI.base, Border = UI.raised,
        FrameBg = UI.glass, FrameBgHovered = mix(UI.glass, UI.ink, 0.08), FrameBgActive = mix(UI.glass, UI.ink, 0.14),
        TitleBg = UI.panel, TitleBgActive = UI.panel, TitleBgCollapsed = UI.panel,
        Text = UI.text, TextDisabled = UI.soft,
        -- the blinking cursor in a text field: white by default, lost on Light's fields (2026-12-03)
        InputTextCursor = UI.text,
        Button = UI.raised, ButtonHovered = mix(UI.raised, UI.ink, 0.15), ButtonActive = mix(UI.raised, UI.accent, 0.4),
        SliderGrab = UI.ink, SliderGrabActive = UI.accent,
        Header = UI.raised, HeaderHovered = mix(UI.raised, UI.ink, 0.1), HeaderActive = mix(UI.raised, UI.accent, 0.3),
        ScrollbarBg = UI.base, ScrollbarGrab = UI.raised, ScrollbarGrabHovered = mix(UI.raised, UI.ink, 0.15),
        ScrollbarGrabActive = UI.accent, Separator = UI.raised, CheckMark = UI.accent,
        ResizeGrip = UI.raised, ResizeGripHovered = mix(UI.raised, UI.ink, 0.15), ResizeGripActive = UI.accent,
        -- tabs as the page list: quiet, the open one raised with a thin accent line on top
        -- (TabActive/TabUnfocused* in older ReaImGui, TabSelected/TabDimmed* in newer)
        Tab = UI.base, TabHovered = mix(UI.raised, UI.ink, 0.1),
        TabActive = UI.raised, TabSelected = UI.raised, TabSelectedOverline = UI.accent,
        TabUnfocused = UI.base, TabUnfocusedActive = UI.raised, TabDimmed = UI.base, TabDimmedSelected = UI.raised,
        TabDimmedSelectedOverline = UI.accent,
    }
    local n = 0
    for name, col in pairs(c) do
        local fn = r["ImGui_Col_" .. name]
        if fn then
            r.ImGui_PushStyleColor(ctx, fn(), rgba(col))
            n = n + 1
        end
    end
    local v = {
        { r.ImGui_StyleVar_WindowRounding(), 6 }, { r.ImGui_StyleVar_ChildRounding(), 6 },
        { r.ImGui_StyleVar_FrameRounding(), 4 }, { r.ImGui_StyleVar_GrabRounding(), 8 },
        { r.ImGui_StyleVar_GrabMinSize(), 12 }, { r.ImGui_StyleVar_ScrollbarSize(), 10 },
        { r.ImGui_StyleVar_TabRounding(), 4 },
    }
    for _, sv in ipairs(v) do r.ImGui_PushStyleVar(ctx, sv[1], sv[2]) end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 8, 7)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 7, 4)
    return n, #v + 2
end

-- ---------------------------------------------------------------- parameters

local P, order = {}, {}
local function load_params()
    P, order = {}, {}
    local i = 0
    while true do
        local name, desc, value, def, min, max = r.ThemeLayout_GetParameter(i)
        if not name then break end
        P[name] = { idx = i, desc = desc, value = value or 0, def = def or 0, min = min or 0, max = max or 1 }
        order[#order + 1] = name
        i = i + 1
    end
end

-- the track panel and mixer pages set one layout at a time, chosen at the top of the page
local THIS_LAYOUT = "*"
local tcp_layout = "A"

local function expand(param, layouts, also)
    if not layouts then return { param } end
    local out = {}
    for lay in (layouts == THIS_LAYOUT and tcp_layout or layouts):gmatch(layouts == THIS_LAYOUT and ".+" or ".") do
        out[#out + 1] = "Layout" .. lay .. "-" .. param
        for _, more in ipairs(also or {}) do out[#out + 1] = "Layout" .. lay .. "-" .. more end
    end
    return out
end

local state = { page = 1, restart = false, msg = nil, confirm = nil, factory_dark = false }

-- the layouts: A, B and C in the track panel and the mixer; VCA, Bus and Return (2026-12-15)
-- only in the mixer, each with a fader cap in its own colour
state.LAYOUTS = { "A", "B", "C" }
state.MIXER_LAYOUTS = { "A", "B", "C", "VCA", "Bus", "Return" }

-- the next item beside the last one when w fits there, else on a new row at x left
function state.next_to(w, gap, left)
    r.ImGui_SameLine(ctx, 0, gap)
    if r.ImGui_GetContentRegionAvail(ctx) < w then
        r.ImGui_NewLine(ctx)
        r.ImGui_Dummy(ctx, 0, 2)
        if left then r.ImGui_SetCursorPosX(ctx, left) end
    end
end
-- what opening the window did, step by step (Data/TK Theme/open_log.txt), to find what is slow
-- (only with "openlog" in Data/TK Theme/dev.txt)
do
    local f = io.open(r.GetResourcePath() .. "/Data/TK Theme/dev.txt", "rb")
    local dev = f and f:read("a") or ""
    if f then f:close() end
    -- "Rebuilding theme..." in a window of its own crashed REAPER on Linux at every change that
    -- rebuilds the theme (since 0.9.50, when it came; found 2026-11-17 on a Linux laptop): it
    -- never showed there, and was closed again while REAPER was busy. Off Windows it is a bar
    -- at the top of the settings window. "busywindow" in dev.txt brings the own window back
    -- there, "busyinside" puts the bar on Windows too
    state.busy_inside = dev:find("busyinside", 1, true) ~= nil or (not IS_WINDOWS and not dev:find("busywindow", 1, true))
    if dev:find("openlog", 1, true) then
        state.log_t0 = r.time_precise()
        state.log_file = r.GetResourcePath() .. "/Data/TK Theme/open_log.txt"
        local g = io.open(state.log_file, "wb")
        if g then g:write("") g:close() end
    end
end
function state.log(msg)
    if not state.log_t0 or r.time_precise() - state.log_t0 > 120 then return end
    local f = io.open(state.log_file, "ab")
    if f then f:write(string.format("%7.2f s  %s\n", r.time_precise() - state.log_t0, msg)) f:close() end
end

-- Rebuilding the theme (writing its zip, reloading it) holds the window still for a moment.
-- A change started in the window waits two frames while "Rebuilding theme..." shows, then
-- runs; what it calls on the way runs at once. Outside the window's drawing (opening, day and
-- night, tests) everything runs at once. See deferred() and the loop.
local busy = { queue = {}, ui = false, running = false, shown = 0, frames = 0 }
local function deferred(fn)
    return function(...)
        if busy.ui and not busy.running then
            local args = table.pack(...)
            busy.queue[#busy.queue + 1] = function() return fn(table.unpack(args, 1, args.n)) end
            busy.shown, busy.frames = 0, 0
            return true
        end
        return fn(...)
    end
end

-- A long rebuild (a ready-made look or a roll of the dice: minutes with metals) runs as a
-- coroutine (busy.co, see the loop). Between slices of about a fifth of a second it gives
-- REAPER and the window a frame, so "Rebuilding theme..." shows what it does and that it still
-- works, and REAPER doesn't look hung. busy.pause(what) is such a point: only where the work is
-- whole (never inside a zip write that isn't finished, or between PreventUIRefresh's two
-- calls). now: give the frame at once, so what comes (a reload: seconds without frames) shows
-- first. Outside the coroutine (the opening, tests, day and night) it only notes what
function busy.pause(what, now)
    if what then busy.what = what end
    local co = busy.co
    if co and not busy.finishing and coroutine.running() == co and (now or r.time_precise() - busy.slice > 0.2) then
        coroutine.yield()
    end
end

function busy.step()
    busy.slice = r.time_precise()
    local ok, err = coroutine.resume(busy.co)
    if not ok then      -- (the jobs catch their own errors: this would be the runner's)
        state.msg = "Something went wrong while rebuilding the theme: " .. tostring(err)
        r.ShowConsoleMsg("TK Theme: " .. tostring(err) .. "\n")
    end
    if coroutine.status(busy.co) == "dead" then busy.co, busy.running, busy.what = nil, false, nil end
end

-- the script stops (closed by REAPER, run again) while a rebuild waits between two slices:
-- the rest runs now, in one go, so the theme is never left half written
function busy.finish_now()
    busy.finishing = true
    while busy.co do busy.step() end
end

local function set_param(name, value, persist)
    local p = P[name]
    if not p then return end
    p.value = value
    r.ThemeLayout_SetParameter(p.idx, value, persist)
end

-- ---------------------------------------------------------------- pages

local start_watcher     -- further down, with the startup line it shares the watcher with
local rewrite_meters    -- further down, with the parts: the meters' images again, after a switch
local plate_name        -- further down, with the parts: your own name on the transport plate
local patina            -- further down, with the plate's name: wear and a coffee ring on the plates
local function S(label, param, layouts, hint) return { kind = "slider", label = label, param = param, layouts = layouts, hint = hint } end
-- one slider for a setting that exists once more for selected and armed strips
local function Grow(label, param, also) return { kind = "slider", label = label, param = param, layouts = THIS_LAYOUT, also = also } end
local function T(label, param, layouts, hint, invert) return { kind = "toggle", label = label, param = param, layouts = layouts, hint = hint, invert = invert } end
-- a transport button that can run an action of the user's choice instead
local function B(label, key, free) return { kind = "button", label = label, param = "tkBtn_" .. key, key = key, free = free } end
-- a transport button with a fixed action: off, or in the left or right window
local function N(label, key, hint) return { kind = "place", label = label, param = "tkBtn_" .. key, hint = hint } end
local ALL = "ABC"

-- a setting that doesn't count with the choices above it is hidden (the card says how many)
local function Off(when, item)
    item.off = when
    return item
end
-- one that doesn't count only at the moment (as the mixer's width decides) shows grey, so it
-- can still be found and read
local function Grey(when, item)
    item.off, item.grey = when, true
    return item
end
-- one that a choice on another page switches on shows grey too, saying why, with a key to that
-- page (why and go may be functions); one that can never count stays hidden (Off)
function state.Elsewhere(when, why, go, item)
    item.off, item.grey, item.why, item.go = when, true, why, go
    return item
end
-- a setting that belongs to what this card is about but lives on another page: a link to it,
-- not a second control for the same thing
function state.See(text, page, card)
    return { kind = "see", label = "See also", text = text, page = page, card = card }
end
local function lay_value(name)
    local p = P["Layout" .. tcp_layout .. "-" .. name]
    return p and p.value ~= 0
end
local function global_value(name)
    local p = P[name]
    return p and p.value ~= 0
end
local function lay_on(...)
    local names = { ... }
    return function()
        for _, n in ipairs(names) do
            if lay_value(n) then return true end
        end
        return false
    end
end
-- off while `need` is off, or while `other` is on
local function lay_off_or(need, other)
    return function() return not lay_value(need) or lay_value(other) end
end
local function lay_all_or(all, other)
    return function()
        if lay_value(other) then return true end
        for _, n in ipairs(all) do
            if not lay_value(n) then return false end
        end
        return true
    end
end
local function no_sidebar()
    return not (lay_value("mcpSidebar") or lay_value("mcpSidebarSel") or lay_value("mcpSidebarRecarm"))
end
-- 1 narrow, 2 intermediate, 3 normal: the width decides, as in the theme
local function not_form(form)
    return function()
        local p = P["Layout" .. tcp_layout .. "-mcpWidth"]
        local width = p and p.value or 0
        -- the mixer's plate changes form at other widths (as its layout does)
        local narrow, wide = 52, 88
        if global_value("tkMcpPlate") then narrow, wide = 76, 100 end
        local current = width < narrow and 1 or width < wide and 2 or 3
        return current ~= form
    end
end
-- off while a track panel plate is on (it lays the panel out itself), or when `when` says so
local function plate_or(when)
    local fn = function() return global_value("tkTcpPlate") or (when ~= nil and when()) end
    -- remembered, so the card can say it is the plate that hides them
    state.plate_gated = state.plate_gated or {}
    state.plate_gated[fn] = true
    return fn
end
local function global_on(...)
    local names = { ... }
    return function()
        for _, n in ipairs(names) do
            if global_value(n) then return true end
        end
        return false
    end
end
local function global_off_or(need, other)
    return function() return not global_value(need) or global_value(other) end
end
-- why grey on the mixer's other strip forms: the width decides which form a strip has
function state.form_why(form, plate_too)
    local names = { "narrow", "intermediate", "normal" }
    return function()
        if plate_too and global_value("tkMcpPlate") and not not_form(form)() then return "Not with a plate: it has its own." end
        return "Only on " .. names[form] .. " strips: this layout's Width (Per layout) makes it another one now."
    end
end

local KNOB_CHOICE = { "Auto", "Sliders", "Knobs" }
local SLIDER_HANDLES = { { "dot", "Dot" }, { "ring", "Ring" }, { "bar", "Bar" }, { "cap", "Cap" }, { "classic", "Classic" }, { "classic_accent", "Accent" } }

-- both panels Basic: no glass anywhere, so what lights or colours the glass does nothing
local function all_basic()
    return global_value("tkTcpBasic") and not global_value("tkTcpPlate") and global_value("tkMcpBasic") and not global_value("tkMcpPlate")
end

-- on the plates, whichever shows one (Materials page, On the plates): one setting each for
-- the track panel and the mixer together
-- (kept on state, not as locals: the main chunk is at Lua's limit of 200)
state.any_plate = function() return global_value("tkTcpPlate") or global_value("tkMcpPlate") end
state.PLATE_ITEMS = {
    Off(function() return not state.any_plate() end, { kind = "choice", label = "Wear", param = "tkPatina",
      choices = { "Off", "Light", "Used", "Road-worn" }, after = function() patina.ensure() end,
      hint = "Scratches, rubbed edges and corners, on the plates of the track panel and the mixer. Drawn for you alone: no one else has the same." }),
    Off(function() return not (state.any_plate() and global_value("tkPatina")) end, { kind = "rescratch", label = "" }),
    Off(function() return not state.any_plate() end, { kind = "coffee", label = "Coffee ring" }),
    Off(function() return not state.any_plate() end, { kind = "fly", label = "Fly" }),
    Off(function() return not state.any_plate() end, { kind = "choice", label = "Graffiti", param = "tkGraffiti",
      choices = { "Off", "Light", "Wild" }, after = function() patina.graffiti_ensure() end,
      hint = "Spray paint, splats with drips and doodles on the plates of the track panel and the mixer, every track its own. Drawn for you alone." }),
    Off(function() return not (state.any_plate() and global_value("tkGraffiti")) end, { kind = "choice", label = "Graffiti colours", param = "tkGrafColours",
      choices = { "Neon", "Accent" }, after = function() patina.graffiti_ensure() end,
      hint = "Neon: pink, yellow, cyan, green, orange and violet. Accent: your accent colour, lighter and darker, with white and black." }),
    Off(function() return not (state.any_plate() and global_value("tkGraffiti")) end, (function()
        local item = T("Name stickers", "tkGrafSticker", nil, "Each track's name on a torn sticker over its window, in the graffiti's colours; the name dark on it.")
        item.after = function() patina.graffiti_ensure() end
        return item
    end)()),
    Off(function() return not (state.any_plate() and global_value("tkGraffiti") and global_value("tkGrafSticker")) end, { kind = "choice", label = "Sticker colour",
      param = "tkGrafStkCol", choices = { "Graffiti", "Track colour" }, after = function() patina.graffiti_ensure() end,
      hint = "Track colour: white sticker paper with the track's colour printed on it, the name dark or white to match. A track without a colour keeps the graffiti's." }),
    Off(function() return not (state.any_plate() and global_value("tkGraffiti")) end, { kind = "regraffiti", label = "" }),
}

-- what a plate covers: the panel's track colour fill, the selection's overlay and the lines on
-- sliders it has no sliders for. Hidden when both the track panel and the mixer have a plate
state.both_plates = function() return global_value("tkTcpPlate") and global_value("tkMcpPlate") end

local PAGES = {
    { title = "Look", draw = "look" },
    { title = "General", cards = {
        { "Meters", {
            { kind = "meter", label = "Type", hint = "Standing meters in the track panel, the mixer and the master. Medium and Large segments grow with the meter." },
            (function()
                local item = T("Unlit segments", "tkMeterNoUnlit", nil, "Off: only what lights up shows, on the meter's background. Every meter, in every style.", true)
                item.after = function() rewrite_meters() end
                return item
            end)(),
            Off(function() return not global_value("tkTcpPlate") end, state.See("Meter in the plate", "Track panel", "All tracks")),
        } },
        { "Displays", {
            -- (look is a local further down: the loaded theme's name says the same)
            -- the Dark look has dark glass anyway: hidden there; in Light grey without a plate
            (function()
                -- grey without a plate, and while the track LCDs show (Display colour or Like the
                -- transport, with a display other than Standard): the glass is dark then, the
                -- display's, whatever this says (parts.write light_glass, 2026-12-01)
                local function no_plate() return not (global_value("tkTcpPlate") or global_value("tkMcpPlate")) end
                local item = state.Elsewhere(function() return no_plate() or state.lcd_shown() end,
                    function()
                        if no_plate() then return "Only with a plate: Style on the Track panel or the Mixer page." end
                        return "Track LCDs on: the windows take the display's colour, which is dark in every display skin. With the track LCDs As now, or the display Standard, the glass is chosen here."
                    end,
                    function() return no_plate() and "Track panel" or nil end,
                    { kind = "part", part = "light_glass", label = "Glass", choices = { { "light", "Light" }, { "dark", "Dark" } },
                      hint = "Light look with a plate: light display windows, or dark as in the Dark look." })
                item.hide = function() return not (r.GetLastColorThemeFile() or ""):find("TK Theme Light", 1, true) end
                return item
            end)(),
            state.Elsewhere(all_basic, "Both panels are Basic, which has no display windows: Style on the Track panel or the Mixer page.", "Track panel",
              { kind = "part", part = "display_light", label = "Light", choices = { { "off", "Off" }, { "soft", "Soft" }, { "bright", "Bright" } },
              hint = "A faint light from the bottom edge of the display windows. Basic has none." }),
            state.See("Display skin", "Look", "Display"),
            state.Elsewhere(all_basic, "Both panels are Basic, which has no display windows: Style on the Track panel or the Mixer page.", "Track panel",
              T("Unselected tracks dimmed", "tkLcdDim", nil,
              "The display windows of the tracks and strips that aren't selected go darker, with their text. REAPER's own small buttons on them keep their light. Basic has none.")),
        } },
        { "Tracks and strips", {
            state.Elsewhere(state.both_plates, "Both panels have a plate, which shows this its own way: Style on the Track panel or the Mixer page.", "Track panel", S("Track colour strength", "customColorDepthParam", nil, "How much of the track colour tints panels and rims. Not on a plate: there the track colour is the stripe on the number.")),
            state.Elsewhere(state.both_plates, "Both panels have a plate, which shows this its own way: Style on the Track panel or the Mixer page.", "Track panel", T("Volume line in track colour", "tkLineVolTrk", nil, "The line on the volume slider and the mixer's fader. Off: neutral. A plate's knobs and caps have none.")),
            state.Elsewhere(state.both_plates, "Both panels have a plate, which shows this its own way: Style on the Track panel or the Mixer page.", "Track panel", T("Pan line in track colour", "tkLinePanTrk", nil, "The lines on pan and width. Off: neutral. A plate's knobs have none.")),
            state.Elsewhere(state.both_plates, "Both panels have a plate, which shows this its own way: Style on the Track panel or the Mixer page.", "Track panel", S("Selection strength", "selectStrength", nil, "How much a selected track stands out.")),
            Off(function() return not global_value("tkTcpPlate") end, state.See("Selected track on a plate", "Track panel", "All tracks")),
            T("Track names in track colour", "colorTrackLabels", nil, "On Basic up to a Track colour strength of 30; on a stronger tint the panel is the track colour itself, so the names stay plain to stay readable."),
            T("Track names in accent colour", "tkNameAccent", nil, "Goes before the track colour."),
            { kind = "choice", label = "Selection dot", param = "selDot", choices = { "Off", "Large", "Small" },
              hint = "The dot at the track number that shows which tracks are selected. Large stands out more, also on light track colours." },
            Off(function() return not global_value("selDot") end, { kind = "choice", label = "Selection dot colour", param = "tkSelDotCol", choices = { "White", "Accent" },
              hint = "The dot of a selected track: white, or in the accent colour." }),
            { kind = "part", part = "send_tint", label = "Send colours", choices = { { "off", "Off" }, { "subtle", "Subtle" }, { "medium", "Medium" } },
              hint = "Sends in the colour of the track they go to." },
            S("Text brightness", "textBrightness"),
        } },
        { "Items", {
            { kind = "part", part = "items", label = "Items", choices = { { "classic", "Classic" }, { "reversed", "Reversed" } },
              hint = "Classic: items in the track colour, a dark waveform. Reversed: dark items, the waveform in the track colour." },
        } },
        { "MIDI editor", {
            { kind = "part", part = "midi_keys", label = "Key seams", choices = { { "accent", "Accent" }, { "grey", "Grey" }, { "black", "Black" } },
              hint = "The lines between the white keys of the piano roll. REAPER gives the key under the mouse the same colour: with Black it turns black, with Grey a light grey." },
        } },
        { "Window and toolbars", {
            { kind = "menubar", label = "Menu bar", hint = "TK_Theme_Toggle_Menu_Bar does this from a shortcut." },
            { kind = "part", part = "toolbar_blank", label = "Text buttons", choices = { { "plain", "Plain" }, { "cell", "Cell" } },
              hint = "A quiet cell behind toolbar buttons that show text." },
            { kind = "part", part = "toolbar_text", label = "Text size", choices = { { "small", "Small" }, { "normal", "Normal" }, { "large", "Large" } } },
            -- (2026-11-26) the window scrollbars are an image sheet, so choices, not a colour
            { kind = "part", part = "scrollbar", label = "Scrollbars", choices = { { "own", "Auto" }, { "light", "Light" }, { "dark", "Dark" }, { "grey", "Grey" } },
              hint = "REAPER's scrollbars in the arrange, mixer and other windows. Auto: this look's own; Light or Dark: either look's; Grey: a neutral grey for both looks. A dragged scrollbar shows in your accent colour." },
            { kind = "part", part = "ruler_font", label = "Ruler and markers", choices = { { "inter", "Inter" }, { "arial", "Arial" } },
              hint = "The font of the ruler and the marker and region labels. Inter is the one REAPER ships with, as Default 7 uses. Arial: for when the ruler or the markers show wrong characters, which a copy of Inter you installed yourself can cause." },
        } },
        -- (2026-12-05) the handles REAPER draws from the theme in its own windows
        { "REAPER's windows", {
            { kind = "genthumb", label = "Slider handles",
              hint = "The handles of the sliders in REAPER's own windows: FX windows (JSFX and plug-ins without a look of their own, ReaEQ), Item properties and the routing window. Same as track panel: its slider handle, or its fader cap when it has a plate. The metal caps (Console, Chrome, Round top, Studio) take the metal chosen under Hardware on the Materials page (Fader caps). With a hardware cap the FX windows' small wet knob is a machined knob too (Knobs on the Materials page colours it)." },
        } },
    } },
    { title = "Track panel", tabs = {
        { "All tracks", { "All tracks", "Layouts from another theme" } },
        { "Per layout", { "Per layout", "Set track height" }, layout = true },
        { "Master", { "Master" } },
        { "Envelope lanes", { "Envelope lanes" } },
    }, cards = {
        { "All tracks", {
            -- Standard, Basic or Material; Material is Silver, Black or a material of your own,
            -- shown on the line under it (see patina.draw_plate). The values stay as they were:
            -- tkTcpPlate 0 none, 1 Silver, 2 Black; tkTcpBasic for Basic
            { kind = "plate", plate = "tcp", label = "Style", param = "tkTcpPlate", extra = "tkTcpBasic", part = "tcp_hw",
              hint = "Basic: no windows, the controls on the panel. Material: a brushed plate with hardware knobs and caps, made for the Dark look." },
            Off(function() return not global_value("tkTcpPlate") end, { kind = "plate_material", plate = "tcp", label = "Material" }),
            Off(function() return not global_value("tkTcpPlate") end, (function()
                local item = T("Screw strips", "tkTcpNoEars", nil,
                    "The strips with the screws at the plate's left and right. Off: the plate without them, and the room they took goes to the controls and windows. The master too.", true)
                item.after = function() patina.forge.ensure() end
                return item
            end)()),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "choice", label = "Rails", param = "tkWood", pic = "rails", choices = { "Off", "Walnut", "Teak", "Material" },
              after = function() patina.forge.rails_changed() end,
              hint = "With a plate: the number column as a rail, the track colour as a stripe on it. Walnut and Teak are the theme's own; Material uses one from the Materials page." }),
            Off(function() return not (global_value("tkTcpPlate") and P.tkWood and P.tkWood.value == 3) end, { kind = "plate_material", plate = "rails", label = "Rail material" }),
            Off(function() return not (global_value("tkTcpPlate") and global_value("tkWood")) end, T("Right rail", "tkRailRight", nil, "A second rail on the right.")),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "part", part = "tcp_recarm", label = "Record arm",
              choices = { { "cap", "Cap" }, { "lamp", "Lamp" }, { "glass_white", "Glass white" }, { "glass_red", "Glass red" } } }),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "part", part = "tcp_keys", label = "Keys",
              choices = { { "own", "Hardware" }, { "metal", "Metal" }, { "round", "Round" }, { "backlit", "Backlit" }, { "silicone", "Silicone" },
                { "keycap", "Keycap" }, { "lens", "Lens" }, { "push", "Pushbutton" }, { "push_black", "Pushbutton black" } },
              hint = "R, M and S on the plate. Metal takes the metal chosen under Hardware on the Materials page (Keys); a Record arm other than Cap goes over its R." }),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "part", part = "tcp_knob", label = "Knobs",
              choices = { { "classic", "Classic" }, { "chicken", "Chicken head" }, { "machined", "Machined" }, { "fluted", "Fluted" },
                { "collet", "Collet" }, { "ledring", "LED ring" }, { "walnut", "Walnut" } },
              hint = "The plate's knobs: volume, pan, width, FX parameters and the envelope lanes. Classic and Machined take the metal chosen under Hardware on the Materials page." }),
            Off(function() return not global_value("tkTcpPlate") end, T("Selected track: LED", "tkSelLed", nil,
              "A lit strip in the accent colour, in the wooden rail (without wood: on the plate's edge).")),
            Off(function() return not global_value("tkTcpPlate") end, T("Selected track: plate lit", "tkSelLit", nil,
              "The selected track's plate a step lighter; the mixer's strips too.")),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "see_materials", label = "Wear and paint" }),
            Off(function() return not global_value("tkTcpPlate") end, T("Meter in the plate", "tkPlMeterIn", nil,
              "The meter lies in the plate between the controls.")),
            Off(function() return not global_value("tkTcpPlate") end, state.See("Meter type", "General", "Meters")),
            Off(function() return not (global_value("tkTcpPlate") and global_value("tkPlMeterIn")) end,
              { kind = "choice", label = "Lying meter", param = "tkPlMeterShort", pic = "lying", choices = { "Long", "Short", "Fill" },
                -- the lamps can't stretch: Fill is grey with them
                grey_choice = function(i) return i == 3 and P.tkPlLamps ~= nil and P.tkPlLamps.value ~= 0 end,
                hint = "Short stays in the plate on narrower panels. Short lamps are 6. Fill: as long as the room between the controls allows (not the lamps).",
                -- the lamps have a strip per length
                after = function() rewrite_meters(true) end }),
            T("Layout button", "tkTcpLayBtn", nil, "Shows the track's layout (A, B, C); click for the next. Selected tracks go along."),
            Off(function() return global_value("tkTcpPlate") and global_value("tkWood") end, { kind = "choice", label = "Track number", param = "tkNumStyle", pic = "number", choices = { "Colour", "Stripe" },
              hint = "Colour fills the number column; Stripe is a thin line of the track colour." }),
            -- (2026-11-25) the column REAPER draws for track icons, beside the panel, and the
            -- envelope lanes' background
            { kind = "part", part = "icon_bg", label = "Icon background",
              choices = { { "own", "Auto" }, { "light", "Light" }, { "dark", "Dark" }, { "track", "Track colour" }, { "white", "White" }, { "grey", "Grey" }, { "black", "Black" } },
              hint = "The column beside the track panel where track icons sit (mixer too). Auto: this look's panel over the track colour, as the windows' rims; Light or Dark: either look's panel that way; Track colour: the track colour as it is; White, Grey and Black: one colour for every track (Grey fits Light and keeps white icons clear). Envelope lanes leave this column free." },
            -- a plate has knobs: then the handle is only the envelope lanes' (on their tab)
            Off(function() return global_value("tkTcpPlate") end,
                { kind = "part", part = "tcp_thumb", label = "Slider handle", choices = SLIDER_HANDLES, hint = "For volume, pan and width, also on the master and in envelope lanes." }),
            Off(function() return not global_value("tkTcpPlate") end, { kind = "tcpcap", label = "Fader cap",
              hint = "The cap of the fader on the plate (Volume as Fader or Fader row, per layout). Same as mixer: the one chosen on the Mixer page (Console where the mixer has no plate). Colour cap, Knurled and Glow are in your accent colour; the metal ones take the metal under Hardware on the Materials page." }),
            S("Section margins", "sectionMargin", nil, "Space around and between the windows (6 as it comes). On a plate: between the display, the FX and IO window and the meter, and at the panel's edges without screw strips; the screw strips keep 20 there."),
            S("Folder indent", "tcpfolderIndentSize"),
        } },
        { "Per layout", {
            { kind = "layout", label = "Layout", hint = "For the tracks on this layout. Set a track's layout in its right-click menu." },
            T("Name only", "tkNameOnly", THIS_LAYOUT, "Just the name, large: a divider or a folder."),
            Off(lay_on("tkNameOnly"), T("Volume", "tkHideVol", THIS_LAYOUT, nil, true)),
            Off(function() return not global_value("tkTcpPlate") or lay_value("tkNameOnly") or lay_value("tkHideVol") end,
                { kind = "choice", label = "Volume as", param = "tkPlFader", layouts = THIS_LAYOUT, choices = { "Knob", "Fader", "Fader row" },
                  hint = "With a plate, on tall tracks: the volume as a lying fader (its cap: Fader cap under All tracks). Fader: in the knob's place; where it would be shorter than 110 (the meter in the plate goes first) it stays the knob. Fader row: on a row of its own across the plate, between the glass and R M S; it goes before the glass's input and button rows, and a track too low for it beside the name row gets Fader. The lowest tracks keep the knob." }),
            Off(lay_on("tkNameOnly"), T("Pan", "tkHidePan", THIS_LAYOUT, nil, true)),
            Off(plate_or(lay_on("tkNameOnly")), T("Volume and pan on the first row", "tkTopSliders", THIS_LAYOUT, "Beside the name, also on the lowest tracks.")),
            Off(plate_or(lay_off_or("tkTopSliders", "tkNameOnly")), S("Name width", "tkNameW", THIS_LAYOUT, "The sliders take the rest.")),
            Off(plate_or(lay_on("tkNameOnly")), { kind = "choice", label = "Volume and pan as", param = "tkKnobs", pic = "tcp_knobs", layouts = THIS_LAYOUT, choices = KNOB_CHOICE,
                hint = "Auto: a knob where a slider has no room." }),
            Off(lay_on("tkNameOnly"), T("Input row", "tkHideInput", THIS_LAYOUT, nil, true)),
            Off(lay_on("tkNameOnly"), T("Button row", "tkHideButtons", THIS_LAYOUT, nil, true)),
            Off(lay_on("tkNameOnly"), T("Mute and solo", "tkHideMs", THIS_LAYOUT, nil, true)),
            Off(lay_on("tkNameOnly", "tkHideMs"), { kind = "choice", label = "Mute and solo", param = "tkMsLeft", pic = "ms", layouts = THIS_LAYOUT,
              choices = { "Right", "Left", "Far right" },
              hint = "Right: beside the name. Far right: at the row's end, in the same place at every track height. On a plate Far right puts R, M and S at the right in every form, the knobs left of them; Left there is as Right." }),
            Off(lay_on("tkNameOnly"), T("Record arm and monitor", "tkHideArm", THIS_LAYOUT, nil, true)),
            Off(plate_or(lay_on("tkNameOnly")), T("Record arm and monitor on the left", "tkArmLeft", THIS_LAYOUT, "At the start of the first row.")),
            Off(lay_on("tkNameOnly"), T("FX column", "tkNoFxCol", THIS_LAYOUT, "Without it, the FX button moves to the first row.", true)),
            Off(lay_on("tkNameOnly"), T("IO column", "tkNoIoCol", THIS_LAYOUT, "Without it, the IO button moves to the first row.", true)),
            -- the buttons sit on the first row without their column, or with the column in
            -- columns (2 or more), whose lowest tracks have no header
            Off(function() return lay_value("tkNameOnly") or (lay_value("tkNoFxCol") and lay_value("tkNoIoCol")) end, T("Lists on the lowest tracks", "tkLowNoLists", THIS_LAYOUT,
                "The FX and send columns on the lowest tracks (a plate's lowest form). Off: none there, their buttons go to the first row.", true)),
            Off(function() return lay_value("tkNameOnly") or (lay_value("tkNoFxCol") and lay_value("tkNoIoCol")) end, T("List headers", "tkNoListHead", THIS_LAYOUT,
                "The FX and IO buttons above the lists. Off: the lists start at the top, the buttons go to the first row (FX button, IO button below).", true)),
            Off(lay_on("tkNameOnly"), T("FX button", "tkHideFxBtn", THIS_LAYOUT,
                "On the first row: without the FX column, without list headers, or on the lowest tracks.", true)),
            Off(lay_on("tkNameOnly"), T("IO button", "tkHideIoBtn", THIS_LAYOUT,
                "On the first row: without the IO column, without list headers, or on the lowest tracks.", true)),
            Off(lay_on("tkNoFxCol", "tkNameOnly"), S("FX column width", "sectionRightW", THIS_LAYOUT)),
            Off(lay_on("tkNoIoCol", "tkNameOnly"), S("IO column width", "tkIoW", THIS_LAYOUT, "0: as the FX column.")),
            { kind = "part", part = "tcp_lists", label = "Lists", choices = { { "boxes", "Boxes" }, { "plain", "Plain" } },
              hint = "The FX and send lists: each in its own box, or the names straight on the window." },
            state.See("The mixer's lists", "Mixer", "FX and send lists"),
            Off(lay_on("tkNoFxCol", "tkNameOnly"), S("FX columns", "tkFxCols", THIS_LAYOUT,
                "FX side by side; give the FX column the width. The lowest tracks show the first FX: the FX button moves to the first row.")),
            Off(lay_on("tkNoIoCol", "tkNameOnly"), S("Send columns", "tkSendCols", THIS_LAYOUT,
                "Sends side by side; give the IO column the width. The lowest tracks show the first sends: the IO button moves to the first row.")),
            Off(lay_on("tkNameOnly"), T("FX parameters", "tkHideParms", THIS_LAYOUT, "The FX parameters shown in track controls.", true)),
            Off(lay_on("tkNameOnly"), T("Embedded FX", "tkHideEmbed", THIS_LAYOUT, "An FX's embedded UI under the controls.", true)),
            Off(lay_on("tkNameOnly"), T("Meter", "tkHideMeter", THIS_LAYOUT, nil, true)),
            Off(lay_on("tkNameOnly", "tkHideMeter"), T("Meter on the left", "tkMeterLeft", THIS_LAYOUT,
                "With Meter in the plate (above): a track without room for it in the plate has no meter.")),
            Off(lay_on("tkNameOnly", "tkHideMeter"), S("Meter width", "tcpMeterWidth", THIS_LAYOUT,
                "With Meter in the plate (above): only where the plate has no room for it.")),
            -- on a plate, with the meter standing in its own window (0.9.98)
            Off(function() return not global_value("tkTcpPlate") or global_value("tkPlMeterIn") or lay_value("tkNameOnly") or lay_value("tkHideMeter") end,
                T("Meter full height", "tkPlMeterFull", THIS_LAYOUT, "With a plate: the meter's window from the plate's top to its bottom.")),
            Off(function() return not global_value("tkTcpPlate") or lay_value("tkNameOnly") or lay_value("tkHideMeter") end,
                S("Meter padding", "tkPlMeterPad", THIS_LAYOUT, "With a plate: the room between the meter and its window's edge (4 as it comes), also round the meter lying in the plate.")),
            Off(function() return not (global_value("tkTcpPlate") and global_value("tkPlMeterIn")) or lay_value("tkNameOnly") or lay_value("tkHideMeter") end,
                S("Lying meter height", "tkPlMeterHt", THIS_LAYOUT, "The height of the lying meter's window (22 as it comes). Meter padding is the room inside it: the meter gets thinner or thicker, the window stays. The lamps keep their own height.")),
            Off(lay_on("tkNameOnly", "tkHideMeter"), T("Peak value", "tkPeakVal", THIS_LAYOUT,
                "The peak level as a number in the box at the meter's top. REAPER shows it only where the meter is wide enough: about 40 (Meter width).")),
            Off(lay_on("tkNameOnly"), S("Name size", "tcpLabelSize", THIS_LAYOUT)),
            Off(lay_on("tkNameOnly"), S("Minimum name width", "tkNameMin", THIS_LAYOUT,
                "The name keeps this much on a narrow panel: the FX and IO columns give way first. 0: as before. On a plate it also says when the meter comes in: the lowest tracks keep this for the name (0: 40), so less brings the meter in sooner.")),
            Off(lay_on("tkNameOnly", "tkHideInput"), S("Input text size", "tcpInputFontSize", THIS_LAYOUT)),
        } },
        { "Set track height", {
            { kind = "tracks", hint = "A fixed height for the selected tracks, saved in the project. Make divider needs Name only on that layout." },
        } },
        { "Layouts from another theme", {
            { kind = "foreign_layouts", label = "Layouts",
              hint = "Tracks keep the layout they were given, saved in the project: from another theme that is a name TK Theme doesn't have. This sets every track with such a name (track panel and mixer, the master too, in all open projects) back to TK Theme's own; the window also offers it when it finds them. Layouts of TK Theme you chose stay, and so do REAPER's default layouts (Options > Layouts), which other themes keep for when you switch back. One undo step." },
        } },
        { "Master", {
            T("Only a meter", "tkMasterMeterOnly", nil, "The whole master becomes one big meter."),
            Off(plate_or(), T("Rack screws", "tkMasterScrews", nil, "On the left of the master, as on the transport.")),
            Off(global_on("tkMasterMeterOnly"), T("Meter", "tkMasterHideMeter", nil, nil, true)),
            Off(global_on("tkMasterMeterOnly"), T("Volume", "tkMasterHideVol", nil, nil, true)),
            Off(function() return not global_value("tkTcpPlate") or global_value("tkMasterMeterOnly") or global_value("tkMasterHideVol") end,
                { kind = "choice", label = "Volume as", param = "tkMasterPlFader", choices = { "Knob", "Fader" },
                  hint = "With a plate, on a master tall enough for its controls under the glass: the volume as a lying fader in the knob's place, after MONO (its cap: Fader cap under All tracks). Where it would be shorter than 110 it stays the knob, and a low master keeps the knob." }),
            Off(global_on("tkMasterMeterOnly"), T("Pan", "tkMasterHidePan", nil, nil, true)),
            Off(plate_or(global_on("tkMasterMeterOnly")), { kind = "choice", label = "Volume and pan as", param = "tkMasterKnobs", pic = "tcp_knobs", choices = KNOB_CHOICE,
                hint = "Auto: a knob where a slider has no room." }),
            Off(global_on("tkMasterMeterOnly"), T("Mute and solo", "tkMasterHideMs", nil, nil, true)),
            Off(global_on("tkMasterMeterOnly"), T("FX column", "tkMasterNoFx", nil, "Without it, the FX button moves to the first row.", true)),
            Off(global_on("tkMasterMeterOnly"), T("IO column", "tkMasterNoIo", nil, "Without it, the IO button moves to the first row.", true)),
            Off(global_off_or("tkMasterNoFx", "tkMasterMeterOnly"), T("FX button", "tkMasterHideFxBtn", nil, nil, true)),
            Off(global_off_or("tkMasterNoIo", "tkMasterMeterOnly"), T("IO button", "tkMasterHideIoBtn", nil, nil, true)),
            Off(global_on("tkMasterMeterOnly"), T("FX parameters", "tkMasterHideParms", nil, nil, true)),
            Off(global_on("tkMasterMeterOnly"), T("Embedded FX", "tkMasterHideEmbed", nil, "It takes the FX parameters' place.", true)),
            Off(global_on("tkMasterMeterOnly", "tkMasterHideMeter"), T("Meter on the left", "tkMasterMeterLeft")),
            Off(global_on("tkMasterMeterOnly", "tkMasterHideMeter"), S("Meter width", "tkMasterMeterW", nil, "0: as the tracks on layout A.")),
        } },
        { "Envelope lanes", {
            -- (2026-11-25/26; in their own card since 2026-11-26, the user)
            { kind = "choice", label = "Background", param = "tkEnvBg", choices = { "Auto", "Light", "Dark", "Track colour", "Plate" },
              after = function() patina.forge.ensure() end,
              hint = "The background of envelope lanes. Auto as the look has it (on a plate in Light with dark glass, Dark's); Track colour: the panel with the track colour in it; Plate: the track panel's plate, in its material (with a plate on). The lane's display stays as it is." },
            Off(function() return not (global_value("tkTcpPlate") and P.tkEnvBg and math.floor(P.tkEnvBg.value) == 4) end, (function()
                local item = T("Screw strips", "tkEnvNoEars", nil,
                    "The plate's screw strips on envelope lanes too. Off: the plate without them there (the tracks keep theirs, set on the Track panel page).", true)
                item.after = function() patina.forge.ensure() end
                return item
            end)()),
            T("Show value", "showEnvValue"), T("Follow the track's indent", "indentEnvcp"),
            S("Name length", "envcpLabelLength"), S("Fader length", "envcpFaderLength"), S("Name size", "envcpFontSize"),
            Off(function() return not global_value("tkTcpPlate") end,
                { kind = "part", part = "tcp_thumb", label = "Fader handle", choices = SLIDER_HANDLES,
                  hint = "With a plate the track panel has knobs, so this is only the envelope lanes' fader." }),
        } },
    } },
    { title = "Mixer", tabs = {
        { "All strips", { "Style", "Handles", "FX and send lists", "All strips" } },
        { "Per layout", { "Per layout", "Sidebar", "Buttons", "Meter", "Normal strip", "Intermediate strip", "Narrow strip" }, layout = true },
        { "Master", { "Master" } },
    }, cards = {
        { "Style", {
            { kind = "plate", plate = "mcp", label = "Style", param = "tkMcpPlate", extra = "tkMcpBasic", part = "mcp_hw", mixer_plate = true,
              hint = "Basic: no windows. Material: a brushed plate with hardware knobs, caps and fader slots, made for the Dark look." },
            Off(function() return not global_value("tkMcpPlate") end, { kind = "plate_material", plate = "mcp", label = "Material" }),
            Off(function() return not global_value("tkMcpPlate") end, (function()
                local item = T("Screw strips", "tkMcpNoEars", nil,
                    "The strips with the screws at the top and bottom of each strip's plate. Off: the plate without them, and the room they took goes to the controls. The master too.", true)
                item.after = function() patina.forge.ensure() end
                return item
            end)()),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "choice", label = "Rails", param = "tkMcpWood", pic = "armrest", choices = { "Off", "Walnut", "Teak", "Material" },
              after = function() patina.forge.rails_changed() end,
              hint = "With a plate: an armrest along the bottom, with the numbers on it. Walnut and Teak are the theme's own; Material uses one from the Materials page (the same as the track panels' rails)." }),
            Off(function() return not (global_value("tkMcpPlate") and P.tkMcpWood and P.tkMcpWood.value == 3) end, { kind = "plate_material", plate = "rails", label = "Rail material" }),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "part", part = "mcp_recarm", label = "Record arm",
              choices = { { "cap", "Cap" }, { "lamp", "Lamp" }, { "glass_white", "Glass white" }, { "glass_red", "Glass red" } } }),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "part", part = "mcp_keys", label = "Keys",
              choices = { { "own", "Hardware" }, { "metal", "Metal" }, { "round", "Round" }, { "backlit", "Backlit" }, { "silicone", "Silicone" },
                { "keycap", "Keycap" }, { "lens", "Lens" }, { "push", "Pushbutton" }, { "push_black", "Pushbutton black" } },
              hint = "R, M and S on the plate. Metal takes the metal chosen under Hardware on the Materials page (Keys); a Record arm other than Cap goes over its R." }),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "choice", label = "Hardware keys", param = "tkMcHwKeys",
              combo = true, choices = { "Off", "Hardware", "Metal", "Round", "Backlit", "Silicone", "Keycap", "Lens", "Pushbutton",
                "Pushbutton black" }, after = function() state.side_sync() end,
              hint = "FX, bypass, IO, automation, phase and monitor as keys on the metal, in a style of their own (Keys is R, M and S). Hardware keys have no glass: REAPER has one image for each in the whole mixer, so this is every strip and the master too. Above the knobs they sit in rows under the window, beside the fader they fill the column. Metal takes the metal chosen under Hardware on the Materials page (Keys)." }),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "part", part = "mcp_knob", label = "Knobs",
              choices = { { "classic", "Classic" }, { "chicken", "Chicken head" }, { "machined", "Machined" }, { "fluted", "Fluted" },
                { "collet", "Collet" }, { "ledring", "LED ring" }, { "walnut", "Walnut" } },
              hint = "The plate's pan and width knobs. Classic and Machined take the metal chosen under Hardware on the Materials page." }),
            Off(function() return not global_value("tkMcpPlate") end, T("Selected strip: plate lit", "tkSelLit", nil,
              "The selected strip's plate a step lighter; the track panel's too.")),
            Off(function() return not global_value("tkMcpPlate") end, { kind = "see_materials", label = "Wear and paint" }),
        } },
        { "Handles", {
            Off(function() return global_value("tkMcpPlate") end, { kind = "handle", label = "Fader", hint = "For layouts A, B and C. VCA, Bus and Return have a cap of their own." }),
            { kind = "choice", label = "Fader line", param = "tkMcFadThin", choices = { "Normal", "Thin" },
              hint = "The fader's line (on a plate its slot) thinner." },
            Off(function() return not global_value("tkMcpPlate") end, { kind = "part", part = "mcp_volthumb", label = "Fader cap",
              choices = { { "hw", "Console" }, { "hw_long", "Long throw" }, { "hw_chrome", "Chrome" }, { "hw_colour", "Colour cap" },
                          { "hw_round", "Round top" }, { "hw_wide", "Wide grip" }, { "hw_studio", "Studio" },
                          { "hw_vintage", "Vintage" }, { "hw_knurled", "Knurled" }, { "hw_glow", "Glow" },
                          { "hw_walnut", "Walnut" }, { "hw_ceramic", "Ceramic" }, { "hw_anodised", "Anodised" }, { "hw_carbon", "Carbon" },
                          { "hw_sculpted", "Sculpted" }, { "hw_pro", "Pro" } },
              hint = "The fader's cap on a plate. Colour cap, Knurled's line, Glow's light, Anodised and Sculpted's line are in your accent colour. The metal ones (Console, Chrome, Round top, Studio) take the metal chosen under Hardware on the Materials page." }),
            Off(function() return global_value("tkMcpPlate") end, { kind = "part", part = "mcp_pan", label = "Pan and width", choices = SLIDER_HANDLES,
              hint = "For all layouts and the master." }),
        } },
        { "FX and send lists", {
            { kind = "part", part = "mcp_extmixbg", label = "Lists", choices = { { "grid", "Boxes" }, { "filled", "Boxes on glass" }, { "plain", "Plain" } },
              hint = "The FX and send lists above the strips: each in its own box, the empty places as a grid, or the names straight on the background. Boxes on glass: the boxes on the windows' own colour instead of the background, dark under dark glass and the display's with the track LCDs Like the transport." },
            state.See("The track panel's lists", "Track panel", "Per layout"),
        } },
        { "All strips", {
            T("Layout key", "tkMcpLayBtn", nil, "Shows the strip's layout (A, B, C); click for the next. Selected tracks go along. VCA, Bus and Return have no key."),
            Off(function() return global_value("tkMcpPlate") and global_value("tkMcpWood") end, { kind = "choice", label = "Track number", param = "tkMcpNumStyle", pic = "number", choices = { "Colour", "Stripe" },
              hint = "Colour fills the number; Stripe is a thin line of the track colour." }),
            S("Folder indent", "mcpfolderIndentSize"),
            Off(function() return global_value("tkMcpPlate") or global_value("tkMcpBasic") end,
              S("Window margins", "tkMcpGlassM", nil, "Space between the windows and the strip's edges.")),
        } },
        { "Per layout", {
            { kind = "layout", label = "Layout", hint = "For the strips on this layout: A standard, B narrow, C with a sidebar. VCA, Bus and Return are for those tracks, each with a fader cap in its own colour: green, blue and red. Set it in a track's right-click menu, or select tracks and use the button here." },
            T("Name only", "tkMcpNameOnly", THIS_LAYOUT, "Just the name, large: a divider. In a narrow strip (Width) it stands upright."),
            Off(lay_on("tkMcpNameOnly"), T("Name across the strip", "tkMcNameW", THIS_LAYOUT, "The name's window across the whole strip, 2 from its sides, so a long name shows more of itself.")),
            Off(function() return lay_value("tkMcpNameOnly") or not global_value("tkMcpPlate") end,
                { kind = "choice", label = "Keys", param = "tkMcpKeys", pic = "keys", layouts = THIS_LAYOUT,
                  choices = { "Above", "Beside fader", "Auto" },
                  hint = "With a plate, on wide strips and intermediate ones from 84: the keys (FX, bypass, IO, automation, phase, monitor) above the pan knobs, or in a column beside the fader, which leaves the meter more height. Auto: beside where the strip is low. On a low strip the last keys go first." }),
            Off(function() return lay_value("tkMcpNameOnly") or not global_value("tkMcpPlate") or not lay_value("tkMcpKeys") end,
                { kind = "choice", label = "Meter", param = "tkMcMtrGrow", layouts = THIS_LAYOUT, choices = { "Fixed", "Grow" },
                  hint = "With the keys beside the fader. Fixed: the meter keeps its width and the fader stays in the middle of the strip, the plate wider round them. Grow: the meter takes the width left over (4 from the sides), the keys stay close to the fader, which then sits a little right of the middle." }),
            S("Width", "mcpWidth", THIS_LAYOUT, "Under 52 a narrow strip, under 88 an intermediate one (with a plate 76 and 100)."),
            S("Width when selected", "mcpWidthSel", THIS_LAYOUT), S("Width when armed", "mcpWidthRecarm", THIS_LAYOUT),
            Grow("Wider per channel", "mcpNchanGrow", { "mcpNchanGrowSel", "mcpNchanGrowRecarm" }),
            S("Name size", "mcpLabelSize", THIS_LAYOUT),
            T("More values", "verboseMcp", THIS_LAYOUT, "Such as the volume in dB above the fader."),
            Off(lay_on("tkMcpNameOnly"), T("Record arm and input", "tkMcNoArm", THIS_LAYOUT, "Off: no record arm, monitor or input, for tracks you never record on.", true)),
            Off(lay_on("tkMcpNameOnly"), T("Meter", "tkMcNoMtr", THIS_LAYOUT, "Off: the fader alone, in the middle. A VCA has no sound of its own to show.", true)),
            Off(lay_on("tkMcpNameOnly"), T("Pan and width", "tkMcNoPan", THIS_LAYOUT, nil, true)),
        } },
        { "Sidebar", {
            T("Sidebar", "mcpSidebar", THIS_LAYOUT, "The FX and send lists beside the strip instead of above it."),
            T("Sidebar when selected", "mcpSidebarSel", THIS_LAYOUT), T("Sidebar when armed", "mcpSidebarRecarm", THIS_LAYOUT),
            Off(no_sidebar, S("Sidebar width", "sidebarWidth", THIS_LAYOUT)),
            Off(no_sidebar, S("Sidebar columns", "tkSidebarCols", THIS_LAYOUT, "More columns need a wider sidebar.")),
            Off(no_sidebar, T("Sidebar on the right", "tkSidebarRight", THIS_LAYOUT)),
        } },
        { "Buttons", {
            T("I/O button", "mcpNormalShowRoute", THIS_LAYOUT), T("FX buttons", "mcpNormalShowSecFx", THIS_LAYOUT),
            T("Envelope button", "mcpNormalShowEnv", THIS_LAYOUT), T("Phase button", "mcpNormalShowPhase", THIS_LAYOUT),
        } },
        { "Meter", {
            T("Peak readout", "mcpMeterReadout", THIS_LAYOUT), T("Scale", "mcpMeterVals", THIS_LAYOUT),
            T("Scale when selected", "mcpMeterValsSel", THIS_LAYOUT), T("Scale when armed", "mcpMeterValsRecarm", THIS_LAYOUT),
        } },
        { "Normal strip", {
            state.Elsewhere(not_form(3), state.form_why(3), nil, S("Show input from height", "mcpNormalShowSecIn", THIS_LAYOUT, "A lower mixer drops the input window. On a plate at least 280, so the meter and fader keep room: less does nothing there.")),
            state.Elsewhere(not_form(3), state.form_why(3), nil, S("Show pan from height", "mcpNormalShowSecPan", THIS_LAYOUT, "A lower mixer drops the pan window. On a plate at least 340, so the meter and fader keep room: less does nothing there.")),
            state.Elsewhere(function() return not_form(3)() or global_value("tkMcpPlate") end, state.form_why(3, true), nil, { kind = "choice", label = "Pan and width as", param = "tkMcpKnobs", pic = "mcp_knobs", layouts = THIS_LAYOUT, choices = { "Sliders", "Knobs" },
                hint = "Dual pan keeps its sliders; a plate has knobs of its own." }),
        } },
        { "Intermediate strip", {
            state.Elsewhere(not_form(2), state.form_why(2), nil, S("Show input from height", "mcpInterShowSecIn", THIS_LAYOUT, "A lower mixer drops the input window. On a plate at least 280 to 300 (by the strip's width): less does nothing there.")),
            state.Elsewhere(function() return not_form(2)() or global_value("tkMcpPlate") end, state.form_why(2, true), nil, S("Show buttons from height", "mcpInterShowSecButtons", THIS_LAYOUT)),
            state.Elsewhere(not_form(2), state.form_why(2), nil, S("Show pan from height", "mcpInterShowSecPan", THIS_LAYOUT, "A lower mixer drops the pan window. On a plate at least 330 to 352 (by the strip's width): less does nothing there.")),
        } },
        { "Narrow strip", {
            state.Elsewhere(not_form(1), state.form_why(1), nil, T("FX and send lists", "mcpStripHideExtmixer", THIS_LAYOUT, nil, true)),
        } },
        { "Master", {
            { kind = "master_place", label = "Master shown", words = "dock docked floating window separate right left side hide",
              hint = "REAPER's own setting, not the theme's: it stays when you change themes. Own window floats; Own docked window sits in a docker." },
            S("Width", "masterMcpWidth"), T("Volume and pan values", "masterMcpVals"),
            T("Name", "masterMcpLabels"), T("Meter values", "masterMcpMeterVals"),
            T("Pan", "tkMasterMcpHidePan", nil, "Off gives the meter and fader the room.", true),
            Off(function() return not global_value("tkMcpPlate") end,
                { kind = "choice", label = "Keys", param = "tkMasterMcpKeys", pic = "keys", choices = { "Above", "Beside fader", "Auto" },
                  hint = "With a plate: the master's keys above the pan knobs, or in a column beside the fader, which leaves the meter more height. Auto: beside where the mixer is low. Apart from the strips' Keys." }),
            Off(function() return global_value("tkMcpPlate") end, { kind = "choice", label = "Pan and width as", param = "tkMasterMcpKnobs", pic = "mcp_knobs", choices = { "Sliders", "Knobs" },
              hint = "Dual pan keeps its sliders." }),
            { kind = "choice", label = "List columns", param = "tkMasterListCols", choices = { "Auto", "1", "2", "3", "4" },
              hint = "The FX and send lists over the master. Auto: as many as fit." },
            { kind = "choice", label = "Side column", param = "tkMasterSideCol", pic = "side", choices = { "Off", "Left", "Right" },
              hint = "The strip in a narrow column; the lists and plugins get the rest." },
        } },
    } },
    { title = "Transport", cards = {
        { "Plate and grid", {
            -- Standard or Material (Black, Silver or a material of your own); tkTransPlate stays
            -- 0 none, 1 Black, 2 Silver
            { kind = "plate", plate = "trans", label = "Plate", param = "tkTransPlate", styles = { "standard", "material" } },
            Off(function() return not global_value("tkTransPlate") end, { kind = "plate_material", plate = "trans", label = "Material" }),
            Off(function() return not global_value("tkTransPlate") end, T("Rate as a knob", "tkRateKnob", nil, "On the right of the plate. Off keeps the slider in the display.")),
            Off(function() return not (global_value("tkTransPlate") and global_value("tkRateKnob")) end, { kind = "part", part = "trans_knob", label = "Rate knob",
              choices = { { "classic", "Classic" }, { "chicken", "Chicken head" }, { "machined", "Machined" }, { "fluted", "Fluted" },
                { "collet", "Collet" }, { "ledring", "LED ring" }, { "walnut", "Walnut" } },
              hint = "As the plates' knobs. Classic and Machined take the metal chosen under Hardware on the Materials page (Knobs)." }),
            Off(function() return not global_value("tkTransPlate") end, { kind = "choice", label = "Plate logo", param = "tkPlateLogo", pic = "logo", choices = { "TK-S73", "Red Devil", "Blue Angel", "Black Metal", "Quicksilver", "Own name" },
              after = function(v) if v == 5 then plate_name.ensure() end end }),
            Off(function() return not (global_value("tkTransPlate") and P.tkPlateLogo and math.floor(P.tkPlateLogo.value) == 5) end,
              { kind = "platename", label = "Your name" }),
            { kind = "toggle", label = "Grid box", param = "tkGridBox", after = function(on) if on then start_watcher() end end,
              hint = "The grid on the display: click it to choose the grid, or an adaptive one." },
            { kind = "startup", label = "Metronome and grid at startup",
              hint = "Shows the metronome's and the grid's state from the start, and keeps Day and night running and the colours of the other TK scripts up to date." },
        } },
        { "Time display", {
            { kind = "timefont", label = "Font" },
        } },
        { "Button windows", {
            T("Rack screws", "tkTransScrews", nil, "Screws at both ends, as if mounted in a rack."),
            T("Left window at the far left", "tkBtnLeftEdge", nil, "Otherwise beside the transport buttons. Only with the transport centred."),
            T("Right window at the far right", "tkBtnRightEdge", nil, "Otherwise beside the readouts."),
        } },
        { "Transport", {
            N("Metronome", "metro", "With a small arrow for the metronome and pre-roll settings."),
            N("Count-in", "countin", "1234: the metronome's count-in on or off, lit while on. Needs the SWS extension: REAPER itself has no action for it."),
            { kind = "choice", label = "Count-in before", param = "tkCountInMode", choices = { "Recording", "Playback" },
              hint = "Which count-in the 1234 button switches." },
        } },
        { "Project", {
            N("New project", "new"), N("Open project", "open"), N("Save project", "save"),
            N("Render", "render"), N("Project settings", "projset"), N("Preferences", "prefs"),
            N("Quit REAPER", "quit"),
        } },
        { "Windows", {
            B("Mixer", "mixer"), B("Media Explorer", "explorer"), B("FX Browser", "fxbrowser"),
            B("Track Manager", "trackmgr"), B("Project Bay", "bay"), B("Big clock", "clock"),
            B("Actions", "actions"), B("Routing matrix", "routing"), B("Region/marker manager", "regions"),
            B("Virtual MIDI keyboard", "vkb"), N("Master track in the track panel", "master"),
        } },
        { "Your own actions", {
            B("Button 1", "free1", true), B("Button 2", "free2", true), B("Button 3", "free3", true),
        } },
        { "Editing", {
            N("Cycle ripple editing", "ripple"), N("Undo", "undo"), N("Redo", "redo"),
        } },
    } },
    { title = "Colours", draw = "colours" },
    { title = "Colour processing", draw = "processing" },
    { title = "Dark mode", draw = "darkmode" },
    { title = "Presets", draw = "presets" },
    { title = "Reset", draw = "reset" },
    { title = "Guide", draw = "guide" },
}
-- the Materials page (TK Material Forge, TK_Theme_Forge.lua), after Transport
for i, page in ipairs(PAGES) do
    if page.title == "Transport" then
        table.insert(PAGES, i + 1, { title = "Materials", draw = "materials" })
        break
    end
end
if not IS_WINDOWS then
    for i, page in ipairs(PAGES) do
        if page.draw == "darkmode" then
            table.remove(PAGES, i)
            break
        end
    end
end

-- ---------------------------------------------------------------- widgets

local LABEL_W, CONTROL_W = 230, 280

local function hint_text(hint)
    -- explanations off (the i key in the title row): only the settings themselves show
    if not hint then return end
    if state.hints_off then
        -- a caller that moved the cursor for the text (SetCursorPosX) needs an item there, or
        -- ImGui stops at the card's end; a zero-sized one only where the cursor was moved
        if r.ImGui_GetCursorPosX(ctx) > 24 then r.ImGui_Dummy(ctx, 0, 0) end
        return
    end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
    r.ImGui_TextWrapped(ctx, hint)
    r.ImGui_PopStyleColor(ctx)
end

local function toggle(id, on)
    local W, H = 36, 18
    r.ImGui_PushID(ctx, id)
    local clicked = r.ImGui_InvisibleButton(ctx, "##switch", W, H)
    r.ImGui_PopID(ctx)
    local hovered = r.ImGui_IsItemHovered(ctx)
    local x, y = r.ImGui_GetItemRectMin(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local back = on and UI.accent or (hovered and mix(UI.raised, UI.ink, 0.15) or UI.raised)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + W, y + H, rgba(back), H / 2)
    local knob = on and (x + W - H / 2) or (x + H / 2)
    r.ImGui_DrawList_AddCircleFilled(dl, knob, y + H / 2, H / 2 - 3, rgba(on and UI.glass or UI.ink))
    return clicked
end

-- a choice that reloads the theme gets a small round arrow after its label (the Guide says
-- what it means; pointing at it says so too)
local reload_mark = false
local function row_label(label)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, label)
    if state.mark_item then
        local item = state.mark_item
        state.mark_item = nil
        state.draw_changed_dot(item, reload_mark)
    end
    if reload_mark then
        reload_mark = false
        local x1, y1 = r.ImGui_GetItemRectMin(ctx)
        local x2, y2 = r.ImGui_GetItemRectMax(ctx)
        local cx, cy, rr = x2 + 10, (y1 + y2) / 2, 4
        local dl = r.ImGui_GetWindowDrawList(ctx)
        local col = rgba(UI.soft)
        r.ImGui_DrawList_PathArcTo(dl, cx, cy, rr, math.rad(-70), math.rad(220))
        r.ImGui_DrawList_PathStroke(dl, col, 0, 1.4)
        local ax, ay = cx + rr * math.cos(math.rad(-70)), cy + rr * math.sin(math.rad(-70))
        r.ImGui_DrawList_AddTriangleFilled(dl, ax - 2.6, ay - 2.2, ax + 2.4, ay - 0.6, ax - 0.4, ay + 2.6, col)
        if r.ImGui_IsMouseHoveringRect(ctx, cx - 7, cy - 7, cx + 7, cy + 7) then
            r.ImGui_SetTooltip(ctx, "Reloads the theme: the screen may blink.")
        end
    end
    r.ImGui_SameLine(ctx, LABEL_W)
end

-- the metronome button's watcher in Scripts/__startup.lua, so the button is right
-- from the moment REAPER starts; only our own lines are ever added or removed
local startup_file = r.GetResourcePath() .. "/Scripts/__startup.lua"
local startup = {}

local function watcher_id()
    local path = here .. "TK_Theme_Metronome_Watch.lua"
    if not read_all(path) then return nil end
    local cmd = r.AddRemoveReaScript(true, 0, path, true)
    if not cmd or cmd <= 0 then return nil end
    local name = r.ReverseNamedCommandLookup(cmd)
    return name and ("_" .. name), cmd
end

local function load_startup()
    local id = watcher_id()
    startup.id = id
    startup.on = id ~= nil and (read_all(startup_file) or ""):find(id, 1, true) ~= nil
end

-- the grid box and day and night need the watcher, also before the first click on the
-- metronome; one still running from before an update is restarted with the new code
start_watcher = function()
    if Auto.watcher_current() then return end
    local _, cmd = watcher_id()
    if cmd then r.Main_OnCommand(cmd, 0) end
end

local function set_startup(on)
    local id, cmd = watcher_id()
    if not id then
        state.msg = "TK_Theme_Metronome_Watch.lua wasn't found next to this script."
        return
    end
    local s = read_all(startup_file) or ""
    local eol = s:find("\r\n", 1, true) and "\r\n" or "\n"
    if on then
        if not s:find(id, 1, true) then
            if s ~= "" and not s:find("[\r\n]$") then s = s .. eol end
            s = s .. "-- TK Theme: keeps the transport's metronome button and grid box up to date" .. eol
                .. 'reaper.Main_OnCommand(reaper.NamedCommandLookup("' .. id .. '"), 0)' .. eol
        end
    else
        local out = {}
        for line, sep in s:gmatch("([^\r\n]*)(\r?\n?)") do
            if line:find(id, 1, true) then
                if #out > 0 and out[#out]:find("^%-%- TK Theme") then out[#out] = nil end
            elseif line ~= "" or sep ~= "" then
                out[#out + 1] = line .. sep
            end
        end
        s = table.concat(out)
    end
    if write_all(startup_file, s) then
        startup.on = on
        if on then r.Main_OnCommand(cmd, 0) end     -- no need to wait for a restart
    else
        state.msg = "Could not write __startup.lua."
    end
end

-- what a button runs instead of its standard action: its command name, kept per
-- REAPER install, for slots/TK_Theme_Slot_<key>.lua to run
local BUTTONS_SECTION = "TK_Theme_Buttons"
local SLOT_KEYS = { "actions", "bay", "clock", "explorer", "fxbrowser", "mixer", "regions", "routing", "trackmgr", "vkb", "free1", "free2", "free3" }

local function poll_action_picker()
    if not state.pick then return end
    local cmd = r.PromptForAction(0, 0, 0)
    if cmd == 0 then return end
    local item = state.pick
    state.pick = nil
    r.PromptForAction(-1, 0, 0)
    if cmd < 0 then return end
    local name = r.ReverseNamedCommandLookup(cmd)
    local text = r.kbd_getTextFromCmd(cmd, r.SectionFromUniqueID(0))
    r.SetExtState(BUTTONS_SECTION, item.key, name and ("_" .. name) or tostring(cmd), true)
    r.SetExtState(BUTTONS_SECTION, item.key .. "_name", text or "", true)
    if not item.free then set_param("tkAlt_" .. item.key, 1, true) end
    r.ThemeLayout_RefreshAll()
    -- its name is the hover text, unless you typed one (behind "Rebuilding theme...", as from the pages)
    busy.ui = true
    state.tips.apply()
    busy.ui = false
end

-- off, or the left or right button window (the parameter's 0, 2 or 1)
local PLACES = { { "Off", 0 }, { "Left", 2 }, { "Right", 1 } }
local function draw_place(item, id)
    local p = P[item.param]
    row_label(item.label)
    r.ImGui_PushID(ctx, id)
    for i, place in ipairs(PLACES) do
        if i > 1 then r.ImGui_SameLine(ctx, 0, 2) end
        local active = math.floor(p.value) == place[2]
        if active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        end
        local clicked = r.ImGui_Button(ctx, place[1], 46, 0)
        if active then r.ImGui_PopStyleColor(ctx, 2) end
        if clicked and not active then
            set_param(item.param, place[2], true)
            r.ThemeLayout_RefreshAll()
        end
    end
    r.ImGui_PopID(ctx)
end

local function draw_button_row(item, id)
    local p = P[item.param]
    if not p then return end
    draw_place(item, id)
    local chosen = r.GetExtState(BUTTONS_SECTION, item.key)
    local alt = P["tkAlt_" .. item.key]
    local own = chosen ~= "" and (item.free or (alt and alt.value ~= 0))
    r.ImGui_SameLine(ctx, LABEL_W + 156)
    r.ImGui_PushID(ctx, id)
    if not state.pick and r.ImGui_Button(ctx, "Choose...") then
        state.pick = item
        r.PromptForAction(1, 0, 0)
    elseif state.pick == item then
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_Text(ctx, "Choose in the action list...")
    end
    if own then
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, item.free and "Clear" or "Standard") then
            r.DeleteExtState(BUTTONS_SECTION, item.key, true)
            r.DeleteExtState(BUTTONS_SECTION, item.key .. "_name", true)
            state.tips.clear(item.key)
            if not item.free then set_param("tkAlt_" .. item.key, 0, true) end
            r.ThemeLayout_RefreshAll()
            state.tips.apply()
            own = false
        end
    end
    -- its icon (0.9.99): the theme's own, a TK icon or a toolbar icon (TK_Theme_Icons.lua)
    if state.icons then
        r.ImGui_SameLine(ctx)
        state.icons.button(item.key, item.label)
        state.icons.draw(item.key)
    end
    r.ImGui_PopID(ctx)
    if own then
        r.ImGui_SetCursorPosX(ctx, LABEL_W)
        hint_text(r.GetExtState(BUTTONS_SECTION, item.key .. "_name"))
        -- what shows when you point at it (TK_Theme_Tips.lua)
        r.ImGui_SetCursorPosX(ctx, LABEL_W)
        r.ImGui_PushID(ctx, id)
        state.tips.draw(item.key)
        r.ImGui_PopID(ctx)
    end
end

-- Up to 1.0.2 the mixer's dot was a layout of its own: A, B and C each had a twin, "A Dot" and so
-- on. Now it is a fader handle as the others are (the part mcp_volthumb) and those layouts are
-- gone. REAPER still has their names in its own setting and in projects: both go to the plain
-- one. state.undot_tracks: the tracks of one project; returns how many
function state.undot_tracks(project)
    local moved = 0
    for i = -1, r.CountTracks(project) - 1 do
        local track = i < 0 and r.GetMasterTrack(project) or r.GetTrack(project, i)
        local _, name = r.GetSetMediaTrackInfo_String(track, "P_MCP_LAYOUT", "", false)
        local plain = (name or ""):match("^(.*[ABC]) Dot$")
        if plain then
            r.GetSetMediaTrackInfo_String(track, "P_MCP_LAYOUT", plain, true)
            moved = moved + 1
        end
    end
    return moved
end

-- REAPER's own setting; returns whether the mixer had the dot
function state.undot_default()
    local had = false
    for _, section in ipairs({ "mcp", "master_mcp" }) do
        local ok, name = r.ThemeLayout_GetLayout(section, -1)
        local plain = ok and (name or ""):match("^(.*[ABC]) Dot$")
        if plain then
            r.ThemeLayout_SetLayout(section, plain)
            had = had or section == "mcp"
        end
    end
    return had
end

-- the mixer's plate brings hardware handles (fader, pan and width) and keeps the ones chosen
-- before, to give them back with Standard
local MIXER_HANDLES = "mixer_handles_before_plate"
-- the hardware caps a plate can have (Mixer page, Fader cap): Console and the six more
local function is_hw_cap(v) return (v or ""):sub(1, 2) == "hw" end
local HW_CAP_KEPT = "mixer_hw_cap"
local function mixer_plate_handles(parts, i)
    local now = parts.chosen.mcp_volthumb or ""
    if i > 1 then
        if not is_hw_cap(now) then
            local vol = parts.chosen.mcp_volthumb or parts.default.mcp_volthumb
            r.SetExtState("TK Theme", MIXER_HANDLES, vol .. "|" .. (parts.chosen.mcp_pan or parts.default.mcp_pan), true)
        end
        -- the hardware cap chosen last (Console the first time)
        local cap = is_hw_cap(now) and now or r.GetExtState("TK Theme", HW_CAP_KEPT)
        return { { "mcp_volthumb", is_hw_cap(cap) and cap or "hw" }, { "mcp_pan", "hw" } }
    end
    if is_hw_cap(now) then r.SetExtState("TK Theme", HW_CAP_KEPT, now, true) end
    local saved = r.GetExtState("TK Theme", MIXER_HANDLES)
    if saved == "" and not is_hw_cap(now) then return {} end
    r.DeleteExtState("TK Theme", MIXER_HANDLES, true)
    local vol, pan = saved:match("^([^|]*)|(.*)$")
    return { { "mcp_volthumb", (vol and vol ~= "" and not is_hw_cap(vol)) and vol or parts.default.mcp_volthumb },
             { "mcp_pan", (pan and pan ~= "" and pan ~= "hw") and pan or parts.default.mcp_pan } }
end

-- Parts: images no parameter or layout can reach. The chosen variant is written into
-- the theme's zip and the theme reloaded. parts.txt keeps the choice, so it can come
-- back when an update has replaced the zip.
local Zip = dofile(here .. "TK_Theme_Zip.lua")
Zip.pause = busy.pause      -- (a frame now and then in a long rebuild)
local parts = { file = r.GetResourcePath() .. "/Data/TK Theme/parts.txt", chosen = {}, images = {},
    default = { basic = "off", midi_keys = "accent", items = "classic", tcp_hw = "standard", mcp_hw = "standard", mcp_volthumb = "cap", mcp_kinds = "flat", meter = "segment", meter_lying = "same", display_light = "off", light_glass = "light", tcp_thumb = "dot", mcp_pan = "dot", accent = "blue", display = "standard", mcp_extmixbg = "grid", tcp_lists = "boxes", toolbar_blank = "plain", toolbar_text = "normal", send_tint = "off", shade = "standard", tcp_recarm = "cap", mcp_recarm = "cap", tcp_knob = "classic", mcp_knob = "classic", trans_knob = "classic", tcp_keys = "own", mcp_keys = "own", mcp_side = "off", fly = "v0", tcp_volcap = "off", track_lcd = "own", time_font = "standard", ruler_font = "inter", icon_bg = "own", scrollbar = "own", gen_thumb = "dot", gen_knob = "own" },
    images_of = { tcp_thumb = { "tcp_volthumb", "tcp_panthumb", "tcp_widththumb", "envcp_fader" }, mcp_pan = { "mcp_panthumb", "mcp_widththumb" },
        -- the track panel's list slots (Lists: Boxes or Plain; its FX slots its own since 0.9.97)
        tcp_lists = { "tcp_fxlist_norm", "tcp_fxlist_byp", "tcp_fxlist_off", "tcp_fxlist_empty", "tcp_sendlist_norm",
            "tcp_sendlist_norm2", "tcp_sendlist_mute", "tcp_sendlist_mute2", "tcp_sendlist_empty", "tcp_sendlist_midihw" },
        -- the glass of the track panel's and the mixer's displays (meters have glass of their own)
        display_light = { "tcpGlass", "tcpGlassRound" },
        -- record arm on the plates (Lamp, Glass): only the R; Cap is the hardware part's own
        tcp_recarm = { "track_recarm_off_ol", "track_recarm_on_ol", "track_recarm_norec_ol", "track_recarm_auto_ol",
            "track_recarm_auto_on_ol", "track_recarm_auto_norec_ol" },
        mcp_recarm = { "mcp_recarm_off_ol", "mcp_recarm_on_ol", "mcp_recarm_norec_ol", "mcp_recarm_auto_ol",
            "mcp_recarm_auto_on_ol", "mcp_recarm_auto_norec_ol" },
        -- the plate's knobs in another style (Classic: the hardware part's own)
        tcp_knob = { "tcp_vol_knob_stack", "tcp_pan_knob_stack", "tcp_wid_knob_stack", "tcp_fxparm_knob_stack", "envcp_knob_stack" },
        mcp_knob = { "mcp_vol_knob_stack", "mcp_pan_knob_stack", "mcp_wid_knob_stack" },
        -- the transport's rate knob on a plate (0.9.98)
        trans_knob = { "transRateKnob" },
        -- the track icon column, track panel and mixer (0.9.99.3)
        icon_bg = { "tcp_iconbg", "tcp_iconbgsel", "mcp_iconbg", "mcp_iconbgsel" },
        -- the plate's R / M / S in another style (0.9.98)
        tcp_keys = { "track_mute_off_ol", "track_mute_on", "track_solo_off_ol", "track_solo_on", "track_recarm_off_ol", "track_recarm_on_ol",
            "track_recarm_norec_ol", "track_recarm_auto_ol", "track_recarm_auto_on_ol", "track_recarm_auto_norec_ol", "track_mono",
            "track_stereo_ol", "envcp_arm_off_ol", "envcp_arm_on" },
        mcp_keys = { "mcp_mute_off_ol", "mcp_mute_on", "mcp_solo_off_ol", "mcp_solo_on", "mcp_recarm_off_ol", "mcp_recarm_on_ol",
            "mcp_recarm_norec_ol", "mcp_recarm_auto_ol", "mcp_recarm_auto_on_ol", "mcp_recarm_auto_norec_ol" },
        -- the mixer's FX, IO, phase and monitor as hardware keys (Hardware keys, 0.9.98): off (the
        -- look's own), the hardware's own for each plate (own_silver, own_black), or a Keys style.
        -- Not chosen by hand: it follows the switch, the plate and Keys (parts.side_want)
        mcp_side = { "mcp_fx_norm", "mcp_fx_empty", "mcp_fx_dis", "mcp_phase_norm_ol", "mcp_phase_inv", "mcp_monitor_off", "mcp_monitor_on", "mcp_monitor_auto", "mcp_io_ol", "mcp_io_dis_ol", "mcp_io_r_ol", "mcp_io_r_dis_ol", "mcp_io_s_ol", "mcp_io_s_dis_ol", "mcp_io_s_r_ol", "mcp_io_s_r_dis_ol", "track_fxon_v_ol", "track_fxoff_v_ol", "track_fxempty_v_ol", "mcp_env_ol", "mcp_env_read_ol", "mcp_env_touch_ol", "mcp_env_latch_ol", "mcp_env_write_ol", "mcp_env_preview_ol",
            -- the master's mono and menu (2026-12-03)
            "mcp_stereo_ol", "mcp_mono_ol", "mixer_menu_ol", "mixer_menu" },
        -- the fly on one track's plate (0.9.98): eight turns of it, v0..v7
        fly = { "tcpFly" },
        -- the track panel's fader on a plate (0.9.99): the mixer's cap, lying. Not chosen by hand:
        -- it follows the plate and the mixer's cap (parts.volcap_want); off is the slider handle's
        tcp_volcap = { "tcp_volthumb" },
        -- the caps of the mixer's VCA, Bus and Return layouts (2026-12-15), each in the image folder
        -- of its layout: flat, or hardware on a plate. Not chosen by hand (parts.kinds_want)
        mcp_kinds = { "_tk_vca/mcp_volthumb", "_tk_bus/mcp_volthumb", "_tk_return/mcp_volthumb" },
        -- the slider handles in REAPER's own windows (2026-12-05): FX windows, Item properties,
        -- routing. Not chosen by hand: it follows tkGenThumb (parts.gen_want)
        gen_thumb = { "gen_volthumb_horz", "gen_panthumb_horz", "gen_volthumb_vert" },
        -- and their small knob (wet): the ring, or Machined with the hardware caps (it follows them)
        gen_knob = { "gen_knob_bg_small" },
        -- the track panel's knobs and R / M / S: the theme's own, or hardware for the plate (the first differs per variant)
        mcp_hw = { "mcp_vol_knob_stack", "mcp_pan_knob_stack", "mcp_wid_knob_stack", "mcp_mute_off_ol", "mcp_mute_on",
            "mcp_solo_off_ol", "mcp_solo_on", "mcp_recarm_off_ol", "mcp_recarm_on_ol", "mcp_recarm_norec_ol",
            "mcp_recarm_auto_ol", "mcp_recarm_auto_on_ol", "mcp_recarm_auto_norec_ol" },
        tcp_hw = { "tcp_vol_knob_stack", "tcp_pan_knob_stack", "tcp_wid_knob_stack", "tcp_fxparm_knob_stack", "track_mute_off_ol", "track_mute_on",
            "track_solo_off_ol", "track_solo_on", "track_recarm_off_ol", "track_recarm_on_ol", "track_recarm_norec_ol",
            "track_recarm_auto_ol", "track_recarm_auto_on_ol", "track_recarm_auto_norec_ol", "track_mono", "track_stereo_ol",
            "envcp_arm_off_ol", "envcp_arm_on", "envcp_knob_stack" } } }
-- parts that only count on a plate and go over its hardware: the record arm (0.9.95) and the
-- knobs (0.9.97). Their first choice is the hardware's own (OWN): then the hardware is written
parts.RECARM_HW = { tcp_recarm = "tcp_hw", mcp_recarm = "mcp_hw", tcp_knob = "tcp_hw", mcp_knob = "mcp_hw",
    tcp_keys = "tcp_hw", mcp_keys = "mcp_hw" }
parts.HW_OWN = { tcp_recarm = "cap", mcp_recarm = "cap", tcp_knob = "classic", mcp_knob = "classic", tcp_keys = "own", mcp_keys = "own" }
-- over the hardware in this order: the keys' style first, the record arm's own R over it
parts.HW_OVER = { "tcp_keys", "mcp_keys", "tcp_recarm", "mcp_recarm", "tcp_knob", "mcp_knob" }
parts.KEYS_RECARM = { tcp_keys = "tcp_recarm", mcp_keys = "mcp_recarm" }
parts.ICON_BG_PARAM = { own = 0, light = 1, dark = 2, track = 3, white = 4, black = 5, grey = 6 }
-- a look is a theme file of its own, with its own images, colours and parts
local look = { list = { { name = "Dark", theme = "TK Theme Dark" }, { name = "Light", theme = "TK Theme Light" } } }

function look.current()
    local base = (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme")
    for _, entry in ipairs(look.list) do
        if entry.theme == base then return entry end
    end
    return nil
end

function parts.load()
    for part, variant in (read_all(parts.file) or ""):gmatch("([%w_]+)=([%w_]+)") do
        parts.chosen[part] = variant
    end
    -- Lamps were a meter type of their own (lying in the plate, LED medium standing)
    if parts.chosen.meter == "lamps" then
        parts.chosen.meter, parts.chosen.meter_lying = "led_m", "lamps"
    end
    -- a chosen meter type: the lying one (Same, by default) is restored with it after an update
    if parts.chosen.meter and not parts.chosen.meter_lying then parts.chosen.meter_lying = "same" end
end

function parts.save()
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    local lines = {}
    for part, variant in pairs(parts.chosen) do lines[#lines + 1] = part .. "=" .. variant end
    write_all(parts.file, table.concat(lines, "\n") .. "\n")
end

-- REAPER takes the TK_ toolbar icons from Data/toolbar_icons, whatever the theme holds,
-- so each look puts its own there. An update puts Dark's back, which the check spots.
function look.apply_icons(entry)
    local pack = here .. "dist/look_icons/" .. entry.theme .. ".zip"
    local data = r.GetResourcePath() .. "/Data/toolbar_icons/"
    if Zip.same_files(pack, data) then return false end
    for _, sub in ipairs({ "150", "200" }) do r.RecursiveCreateDirectory(data .. sub, 0) end
    return Zip.extract(pack, data) == true
end

function parts.zip_path()
    return ((r.GetLastColorThemeFile() or ""):gsub("Zip$", "")) .. "Zip"
end

-- One pack per look and accent colour holds everything to choose from: what the accent
-- changes, keys.txt with its colour lines, and under parts/ every part in that colour.
parts.packs = {}
function parts.pack(zip, accent)
    accent = accent or parts.chosen.accent or parts.default.accent
    local dir = here .. "dist/accents/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/"
    local path = dir .. accent .. ".zip"
    if parts.packs[path] == nil then
        -- the accent's own files over what every accent shares (common.zip, not in older packs)
        local own = Zip.read_stored(path)
        local common = own and Zip.read_stored(dir .. "common.zip")
        parts.packs[path] = own and (common and Zip.merge_stored(common, own) or own) or false
        -- the FX, send and parameter lists' text in the accent, as the look has it for the play
        -- cursor (bright in Dark, darker in Light): one more line each in the accent's colour
        -- lines. Dark kept the glass's ink for it, Light one blue (2026-11-25)
        local pk = parts.packs[path]
        local keys = pk and pk["keys.txt"]
        local cursor = keys and (keys:match("[\r\n]playcursor_color=(%-?%d+)") or keys:match("^playcursor_color=(%-?%d+)"))
        if cursor and not keys:find("mcp_fx_normal=", 1, true) then
            pk["keys.txt"] = keys .. (keys:sub(-1) == "\n" and "" or "\n") .. "mcp_fx_normal=" .. cursor
                .. "\nmcp_sends_normal=" .. cursor .. "\nmcp_fxparm_normal=" .. cursor .. "\n"
        end
    end
    return parts.packs[path]
end

-- Ruler and markers (Window and toolbars): tl_font, REAPER's "Timeline font", which the ruler and
-- the marker and region labels use (tried with a loud font, 2026-11-18). Arial swaps only its
-- face: Myke Robinson's ruler and markers showed wrong characters with this theme and not with
-- Default 7, Inter installed by hand beside the one REAPER ships (not reproduced here). Arial
-- is on Windows and macOS (Linux maps it to Liberation Sans), as Horizon uses
-- a LOGFONTA in hex (60 bytes and a checksum) with another face
function parts.font_with_face(hex, face)
    if #hex < 122 then return hex end
    local b, sum = {}, 0
    for i = 1, 120, 2 do b[#b + 1] = tonumber(hex:sub(i, i + 1), 16) or 0 end
    for i = 29, 60 do b[i] = 0 end
    for i = 1, math.min(#face, 31) do b[28 + i] = face:byte(i) end
    for i = 1, 60 do sum = sum + b[i] b[i] = string.format("%02X", b[i]) end
    return table.concat(b) .. string.format("%02X", sum % 256)
end

-- the colour file's tl_font line for a choice: the look's own (its factory colour file), Arial in it
function parts.ruler_font_keys(variant, zip)
    local theme = (zip or parts.zip_path()):match("([^\\/]+)%.ReaperThemeZip$") or ""
    local own = (read_all(here .. "dist/" .. theme .. ".factory.ReaperTheme") or ""):match("[\r\n]tl_font=(%x+)")
    if not own then return nil end
    return "tl_font=" .. (variant == "arial" and parts.font_with_face(own, "Arial") or own) .. "\n"
end

function parts.read(zip, accent, part, variant, file)
    if part == "time_font" then return file == "keys.txt" and parts.time_font_keys(variant, zip) or nil end
    if part == "ruler_font" then return file == "keys.txt" and parts.ruler_font_keys(variant, zip) or nil end
    if part == "track_lcd" then
        local _, _, shown = parts.lcd_on()
        local display = parts.display_pack(zip, shown)
        return display and display["tracks/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/" .. file]
    end
    if part == "display" then
        local display = parts.display_pack(zip, variant)
        return display and display[file]
    end
    if part == "meter_lying" then
        if file == "keys.txt" then return nil end
        part, variant = "meter", parts.lying_type(variant)
        -- the lamps lying Short: a strip of 6 (the 11 would squash)
        if variant == "lamps" and file ~= "preview.png" and P.tkPlMeterShort and math.floor(P.tkPlMeterShort.value) == 1 then variant = "lamps_s" end
    end
    -- Unlit segments off (General > Meters): each type's images with the unlit half see-through
    if part == "meter" and file ~= "preview.png" and global_value("tkMeterNoUnlit") then variant = variant .. "_nu" end
    -- the mixer's Lists under Light's dark glass (or the track LCDs on it): the slots as dark as
    -- the track panel's, from glass.zip. Writing and the in-place check both read through here,
    -- so the choice can't fight the glass. Before, the slots stayed light while the list text
    -- went bright for the dark track panel (2026-11-30)
    -- Lists, Boxes on glass: Boxes' slots on Plain's background, so each glass and the track
    -- LCDs give theirs as below (a light background around dark boxes, 2026-12-01)
    if part == "mcp_extmixbg" and variant == "filled" and file ~= "preview.png" then
        variant = file == "mcp_extmixbg.png" and "plain" or "grid"
    end
    -- and under the track LCDs Like the transport: in the display's LCD, from its pack (extmix/),
    -- as the track panel's lists are then (2026-12-01). Boxes keeps the background behind
    -- them, so that one comes from below
    if part == "mcp_extmixbg" and file ~= "preview.png" and state.lcd_full() then
        local _, _, shown = parts.lcd_on()
        local display = parts.display_pack(zip, shown)
        local data = display and display["tracks/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/extmix/"
            .. variant:gsub("_dark$", "") .. "/" .. file]
        if data then return data end
    end
    if part == "mcp_extmixbg" and file ~= "preview.png" and not variant:find("_dark$") and parts.glass_dark(zip) then
        local data = parts.glass_get(zip, accent, "parts/mcp_extmixbg/" .. variant .. "_dark/" .. file)
        if data then return data end
    end
    local pack = parts.pack(zip, accent)
    if not pack then return nil end
    if part == "light_glass" then
        -- the light ones that differ per accent are the pack's own
        local data = parts.glass_get(zip, accent, "parts/light_glass/" .. variant .. "/" .. file)
        -- dark glass's FX, send and parameter list text: the accent, as Light has it for the play
        -- cursor (made for light grounds, and the lists are on both), not one blue for every
        -- accent (2026-11-25). The glass pack is the same for every accent
        if data and file == "keys.txt" then     -- (light glass too: its own was a teal ink)
            local cursor = (pack["keys.txt"] or ""):match("[\r\n]playcursor_color=(%-?%d+)") or (pack["keys.txt"] or ""):match("^playcursor_color=(%-?%d+)")
            if cursor then
                data = data:gsub("(mcp_fx_normal=)%-?%d+", "%1" .. cursor):gsub("(mcp_sends_normal=)%-?%d+", "%1" .. cursor)
                    :gsub("(mcp_fxparm_normal=)%-?%d+", "%1" .. cursor)
            end
        end
        if data or file == "keys.txt" then return data end
        return variant == "light" and pack[file] or nil
    end
    -- the track LCDs in a display's colour bring their own glass: the display light's images
    if part == "display_light" and file ~= "preview.png" and file ~= "keys.txt" and parts.lcd_on() then
        local glass = parts.read(zip, accent, "track_lcd", nil, file)
        if glass then return glass end
    end
    -- the meter and the display light on dark glass, when Light has it
    if (part == "meter" or part == "display_light") and parts.glass_dark(zip) then
        local dark = parts.glass_get(zip, accent, "parts/dg_" .. part .. "/" .. variant .. "/" .. file)
        if dark then return dark end
    end
    return pack["parts/" .. part .. "/" .. variant .. "/" .. file]
end

-- the Hardware keys switch (Mixer page): the side keys written as they should be now
function state.side_sync() parts.choose("mcp_side", parts.side_want()) end
function state.volcap_sync() parts.choose("tcp_volcap", parts.volcap_want()) end
function state.gen_sync() parts.choose("gen_thumb", parts.gen_want()) end

-- the parts that follow switches (theme parameters), not chosen by hand: Basic's images, the
-- Basic R / M / S, the mixer's side keys and the track panel's lying fader cap. Each that
-- differs from what its switches want, as { part, variant }. At opening, and after a theme
-- code or preset set the switches: a code holds no side keys (they follow Hardware keys), so
-- Metal side keys only came at the next opening (2026-11-23)
function parts.switch_choices()
    local want = parts.basic_want()
    local list = {}
    if (parts.chosen.basic or parts.default.basic) ~= want then list[#list + 1] = { "basic", want } end
    -- the mixer's R / M / S follow the mixer's own choice
    local hw = parts.chosen.mcp_hw or parts.default.mcp_hw
    if global_value("tkMcpBasic") and not global_value("tkMcpPlate") and hw ~= "basic" then list[#list + 1] = { "mcp_hw", "basic" }
    elseif not global_value("tkMcpBasic") and hw == "basic" then list[#list + 1] = { "mcp_hw", "standard" } end
    -- and the track panel's knobs and R / M / S its own
    local thw = parts.chosen.tcp_hw or parts.default.tcp_hw
    if global_value("tkTcpBasic") and not global_value("tkTcpPlate") and thw ~= "basic" then list[#list + 1] = { "tcp_hw", "basic" }
    elseif not global_value("tkTcpBasic") and thw == "basic" then list[#list + 1] = { "tcp_hw", "standard" } end
    -- the mixer's side keys as Hardware keys, the plate and Keys want them
    local sw = parts.side_want()
    if (parts.chosen.mcp_side or parts.default.mcp_side) ~= sw then list[#list + 1] = { "mcp_side", sw } end
    local cw = parts.volcap_want()
    if (parts.chosen.tcp_volcap or parts.default.tcp_volcap) ~= cw then list[#list + 1] = { "tcp_volcap", cw } end
    local nw = parts.kinds_want()
    if (parts.chosen.mcp_kinds or parts.default.mcp_kinds) ~= nw then list[#list + 1] = { "mcp_kinds", nw } end
    local gw = parts.gen_want(cw)
    if (parts.chosen.gen_thumb or parts.default.gen_thumb) ~= gw then list[#list + 1] = { "gen_thumb", gw } end
    local kw = parts.gen_knob_want(gw)
    if (parts.chosen.gen_knob or parts.default.gen_knob) ~= kw then list[#list + 1] = { "gen_knob", kw } end
    return list
end

-- the track panel's lying fader cap: the mixer's hardware cap (Console where the mixer has
-- none) while the track panel has a plate (Silver or Black); else off: the slider handle's
-- its own cap (Track panel page, Fader cap, global tkTcpCap): 0 Same as mixer, then these
state.TCP_CAPS = { "hw", "hw_long", "hw_chrome", "hw_colour", "hw_round", "hw_wide", "hw_studio", "hw_vintage", "hw_knurled", "hw_glow",
    "hw_walnut", "hw_ceramic", "hw_anodised", "hw_carbon", "hw_sculpted", "hw_pro" }
function parts.volcap_want()
    local hw = parts.chosen.tcp_hw or parts.default.tcp_hw
    if hw ~= "silver" and hw ~= "black" then return "off" end
    local own = P.tkTcpCap and state.TCP_CAPS[math.floor(P.tkTcpCap.value)]
    if own then return own end
    return parts.volcap_mixer()
end
-- the VCA, Bus and Return caps: hardware while the mixer has a plate
function parts.kinds_want()
    local hw = parts.chosen.mcp_hw or parts.default.mcp_hw
    return (hw == "silver" or hw == "black") and "hw" or "flat"
end
-- Same as mixer: the mixer's hardware cap, Console where it has none
function parts.volcap_mixer()
    local cap = parts.chosen.mcp_volthumb or parts.default.mcp_volthumb
    return cap:sub(1, 2) == "hw" and cap or "hw"
end
state.TCP_CAP_NAMES = { "Console", "Long throw", "Chrome", "Colour cap", "Round top", "Wide grip", "Studio", "Vintage", "Knurled", "Glow",
    "Walnut", "Ceramic", "Anodised", "Carbon", "Sculpted", "Pro" }

-- the slider handles in REAPER's own windows (General page; global tkGenThumb): 0 Same as track
-- panel, then the track panel's handle shapes and the mixer's hardware caps, in this order
state.GEN_THUMBS = { "dot", "ring", "bar", "cap", "classic", "classic_accent", "hw", "hw_long", "hw_chrome", "hw_colour",
    "hw_round", "hw_wide", "hw_studio", "hw_vintage", "hw_knurled", "hw_glow", "hw_walnut", "hw_ceramic", "hw_anodised", "hw_carbon",
    "hw_sculpted", "hw_pro" }
state.GEN_THUMB_NAMES = { "Dot", "Ring", "Bar", "Cap", "Classic", "Accent", "Console", "Long throw", "Chrome", "Colour cap",
    "Round top", "Wide grip", "Studio", "Vintage", "Knurled", "Glow", "Walnut", "Ceramic", "Anodised", "Carbon", "Sculpted", "Pro" }
function parts.gen_want(cap)
    local own = P.tkGenThumb and state.GEN_THUMBS[math.floor(P.tkGenThumb.value)]
    return own or parts.gen_follow(cap)
end
-- the windows' small knob: Machined with a hardware cap as the handle, else the theme's ring
function parts.gen_knob_want(handle)
    handle = handle or parts.gen_want()
    return handle:sub(1, 2) == "hw" and "machined" or "own"
end
-- Same as track panel: its fader cap on a plate, else its slider handle
function parts.gen_follow(cap)
    cap = cap or parts.volcap_want()
    if cap ~= "off" then return cap end
    return parts.chosen.tcp_thumb or parts.default.tcp_thumb
end

-- what the side keys should be: off unless Hardware keys has a style and the mixer has a
-- plate (Silver or Black); Hardware is the hardware's own for that plate
function parts.side_want()
    local hw = parts.chosen.mcp_hw or parts.default.mcp_hw
    local v = P.tkMcHwKeys and math.floor(P.tkMcHwKeys.value) or 0
    if v < 1 or (hw ~= "silver" and hw ~= "black") then return "off" end
    return ({ "own_" .. hw, "metal", "round", "backlit", "silicone", "keycap", "lens", "push", "push_black" })[v] or "off"
end

-- the layout's lines for dark glass: "line number<TAB>line", numbered from 0
function parts.glass_layout(text, pack, zip, accent)
    local fix = pack and pack["parts/light_glass/lines.txt"]
    if not fix and zip then fix = parts.glass_get(zip, accent, "parts/light_glass/lines.txt") end
    if not fix or not text then return text end
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
    for idx, line in fix:gmatch("(%d+)\t([^\n]*)") do
        local at = tonumber(idx) + 1
        if out[at] then out[at] = line .. (out[at]:sub(-1) == "\r" and "\r" or "") end
    end
    if text:sub(-1) ~= "\n" then return table.concat(out, "\n"):sub(1, -1) end
    out[#out] = nil
    return table.concat(out, "\n") .. "\n"
end

-- the type the lying meter shows: Same as standing is the meter's type (Lamps only lie)
function parts.lying_type(variant)
    if variant ~= "same" then return variant end
    return parts.chosen.meter or parts.default.meter
end

-- A display skin is one set for every look, in a pack of its own: the images, keys.txt, and
-- lines.txt with the layout's lines that hold its colours. Standard is per look.
function parts.display_pack(zip, variant)
    local name = variant == "standard" and (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. " standard" or variant
    local path = here .. "dist/display/" .. name .. ".zip"
    if parts.packs[path] == nil then parts.packs[path] = Zip.read_stored(path) or false end
    return parts.packs[path]
end

-- Dark glass in the Light look: only Light's packs have it
function parts.is_light(zip)
    return (zip or ""):find("TK Theme Light", 1, true) ~= nil
end

-- what all accents share of dark glass is in glass.zip beside the accents' packs
function parts.glass_get(zip, accent, path)
    local pack = parts.pack(zip, accent)
    local data = pack and pack[path]
    if data then return data end
    local theme = (zip:match("([^\\/]+)%.ReaperThemeZip$") or "")
    local gpath = here .. "dist/accents/" .. theme .. "/glass.zip"
    if parts.packs[gpath] == nil then parts.packs[gpath] = Zip.read_stored(gpath) or false end
    return parts.packs[gpath] and parts.packs[gpath][path] or nil
end

function parts.glass_dark(zip)
    return parts.is_light(zip) and ((parts.glass_now or parts.chosen.light_glass or parts.default.light_glass) == "dark" or (parts.lcd_on()))
end

-- Track LCDs (Look page, Display): whether the track panels' and strips' glass is in the
-- display's colours now, the choice (own, display, full) and the display. A write in progress
-- (parts.lcd_now, parts.display_now) counts over what is chosen: that is noted after the write
parts.LCD_ACCENT = { red = "red", blue = "blue", amber = "orange", violet = "violet", green = "green", ice = "graphite" }
parts.ACCENT_LCD = { red = "red", blue = "blue", orange = "amber", violet = "violet", green = "green", graphite = "ice" }
function parts.lcd_on(shown)
    local mode = parts.lcd_now or parts.chosen.track_lcd or parts.default.track_lcd
    local display = shown or parts.display_now or parts.chosen.display or parts.default.display
    return mode ~= "own" and display ~= "standard", mode, display
end

-- the track LCDs showing at all (Light's Glass greys out: the glass is dark then)
function state.lcd_shown() return (parts.lcd_on()) end

-- the track LCDs Like the transport: everything on the glass in the display's LCD, the mixer's
-- Lists too (see parts.read)
function state.lcd_full()
    local on, mode = parts.lcd_on()
    return on and mode == "full"
end

-- the track LCD images the display's pack has for this look and choice: only the glass for
-- "Display colour", everything on it too for "Like the transport"
function parts.lcd_files(zip, display, mode)
    local dir = "tracks/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/"
    local list = {}
    if mode == "display" then
        for rel in (display[dir .. "glass.txt"] or ""):gmatch("[^\r\n]+") do list[#list + 1] = rel end
    elseif mode == "full" then
        for name in pairs(display) do
            local sub = name:sub(#dir + 1, #dir + 4)
            -- (not extmix/: the mixer's Lists, Boxes or Plain, which that part writes, see parts.read)
            if name:sub(1, #dir) == dir and name:find("%.png$") and sub ~= "own/" and sub:sub(1, 3) ~= "hw/" and sub ~= "extm" then
                list[#list + 1] = name:sub(#dir + 1)
            end
        end
        table.sort(list)
    end
    return list, dir
end

-- In "Display colour" and "Like the transport" the display and the accent go together: a
-- display chosen brings its accent, an accent its display (Standard has no colour: the accent
-- stays). Choices that name both (a preset) are left as they are.
function parts.couple(choices)
    local want = {}
    for _, c in ipairs(choices) do want[c[1]] = c[2] end
    local mode = want.track_lcd or parts.chosen.track_lcd or parts.default.track_lcd
    if mode == "own" or (want.accent and want.display) then return choices end
    local out = {}
    local accent_now = parts.chosen.accent or parts.default.accent
    if want.display or want.track_lcd then
        -- the accent first: writing it writes every part again
        local a = parts.LCD_ACCENT[want.display or parts.chosen.display or parts.default.display]
        if a and a ~= accent_now and not want.accent then out[#out + 1] = { "accent", a } end
        for _, c in ipairs(choices) do out[#out + 1] = c end
    elseif want.accent then
        for _, c in ipairs(choices) do out[#out + 1] = c end
        local d = parts.ACCENT_LCD[want.accent]
        if d and d ~= (parts.chosen.display or parts.default.display) then out[#out + 1] = { "display", d } end
    else
        return choices
    end
    return out
end

-- the images of a part, as they are named in the theme. Meters have no scaled versions
function parts.files(part, zip, accent)
    if part == "track_lcd" then
        zip = zip or parts.zip_path()
        local on, mode, shown = parts.lcd_on()
        local display = on and parts.display_pack(zip, shown)
        if not display then return {} end
        return (parts.lcd_files(zip, display, mode))
    end
    if part == "light_glass" then
        -- the panels' glass and what's on it, as the generator found them in this look's pack
        zip = zip or parts.zip_path()
        local pack = parts.pack(zip, accent)
        local files, seen, prefix = {}, {}, "parts/light_glass/dark/"
        parts.glass_get(zip, accent, "")       -- loads glass.zip
        local theme = (zip:match("([^\\/]+)%.ReaperThemeZip$") or "")
        local shared = parts.packs[here .. "dist/accents/" .. theme .. "/glass.zip"]
        for _, src in ipairs({ pack or {}, shared or {} }) do
            for name in pairs(src) do
                if name:sub(1, #prefix) == prefix and not name:find("preview%.png$") and not name:find("keys%.txt$") then
                    local rel = name:sub(#prefix + 1)
                    if not seen[rel] then seen[rel] = true; files[#files + 1] = rel end
                end
            end
        end
        table.sort(files)
        return files
    end
    if part == "basic" then
        local pack = parts.pack(zip or parts.zip_path(), accent) or {}
        local files, prefix = {}, "parts/basic/on/"
        for name in pairs(pack) do
            if name:sub(1, #prefix) == prefix and not name:find("preview%.png$") then files[#files + 1] = name:sub(#prefix + 1) end
        end
        table.sort(files)
        return files
    end
    if part == "display" then return { "transSectionBg.png" } end     -- what parts.in_zip compares
    -- REAPER's scrollbars: one sheet, only at 100% (Default 7 has no 150/200 ones), and its
    -- light-window copy
    if part == "scrollbar" then return { "scrollbar.png", "scrollbar_3.png" } end
    if part == "mcp_extmixbg" then
        -- the background above the strips (only at 100%, in Default 7 too), and the mixer's list
        -- slots: Lists, Boxes or Plain, as the track panel's (0.9.97)
        local files = { "mcp_extmixbg.png" }
        for _, name in ipairs({ "mcp_fxlist_norm", "mcp_fxlist_byp", "mcp_fxlist_off", "mcp_fxlist_empty", "mcp_sendlist_norm", "mcp_sendlist_mute", "mcp_sendlist_empty", "mcp_sendlist_midihw" }) do
            for _, sub in ipairs({ "", "150/", "200/" }) do files[#files + 1] = sub .. name .. ".png" end
        end
        return files
    end
    if part == "toolbar_text" or part == "send_tint" or part == "shade" or part == "items" or part == "midi_keys" or part == "time_font" or part == "ruler_font" then return {} end  -- lines in the colour file only
    if part ~= "meter" and part ~= "meter_lying" then
        local files = {}
        for _, name in ipairs(parts.images_of[part] or { part }) do
            for _, sub in ipairs({ "", "150/", "200/" }) do files[#files + 1] = sub .. name .. ".png" end
        end
        return files
    end
    -- the first is what parts.in_zip compares: the strip, which differs per type. Standing
    -- meters (the meter part) and the one lying in the plate (meter_lying) are separate files
    local o = part == "meter" and "v" or "h"
    local files = {}
    for _, name in ipairs({ "meter_strip_" .. o, "meter_strip_" .. o .. "_rms", "meter_strip_" .. o .. "_gr", "meter_clip_" .. o }) do
        files[#files + 1] = name .. ".png"
    end
    if o == "v" then files[#files + 1] = "meter_clip_v_rms2.png" end
    return files
end

-- Every value a part's colour lines can have in this look: from each of its choices in
-- each accent colour, and the look's own, which an update puts back.
parts.known_cache = {}
function parts.known(zip, part)
    local theme = zip:match("([^\\/]+)%.ReaperThemeZip$") or ""
    local id = theme .. "|" .. part
    if parts.known_cache[id] then return parts.known_cache[id] end
    local known = {}
    local function add(text)
        for key, value in (text or ""):gmatch("([%w_]+)=(%-?%w+)") do
            known[key] = known[key] or {}
            known[key][value] = true
        end
    end
    if part == "time_font" then
        add(parts.time_font_keys("standard", zip))
        add("trans_font=" .. parts.TIME_FONT_LCD)
    elseif part == "ruler_font" then
        add(parts.ruler_font_keys("inter", zip))
        add(parts.ruler_font_keys("arial", zip))
    elseif part == "display" then
        for _, choice in ipairs(parts.variants.display) do
            local pack = parts.display_pack(zip, choice[1])
            add(pack and pack["keys.txt"])
        end
    else
        local prefix = "parts/" .. part .. "/"
        for _, choice in ipairs(parts.variants.accent) do
            local pack = parts.pack(zip, choice[1])
            for name, data in pairs(pack or {}) do
                if part == "accent" and name == "keys.txt"
                    or name:sub(1, #prefix) == prefix and name:match("^[^/]+/keys%.txt$", #prefix + 1) then
                    add(data)
                end
            end
        end
    end
    for key, value in (read_all(here .. "dist/" .. theme .. ".factory.ReaperTheme") or ""):gmatch("([%w_]+)=(%-?%w+)") do
        if known[key] then known[key][value] = true end
    end
    parts.known_cache[id] = known
    return known
end

-- every value any part's colour lines can have in this look (Light's meter under dark glass too)
function parts.known_all(zip)
    local id = (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "|*"
    if parts.known_cache[id] then return parts.known_cache[id] end
    local known = {}
    local function learn(part)
        for key, values in pairs(parts.known(zip, part)) do
            known[key] = known[key] or {}
            for v in pairs(values) do known[key][v] = true end
        end
    end
    for part in pairs(parts.default) do learn(part) end
    learn("dg_meter")
    parts.known_cache[id] = known
    return known
end

-- A part can also need lines in the theme's colour file: keys.txt beside its images.
-- Returns whether that file already has them, and the text it should hold. With
-- parts.keep_own, a colour you set yourself (one no choice of this part has) stays.
function parts.keys(keys, zip, part)
    local loose = zip:gsub("Zip$", "")
    local text = read_all(loose)
    if not keys or not text then return true end
    local known = parts.keep_own and part and parts.known(zip, part)
    local same = true
    for key, value in keys:gmatch("([%w_]+)=(%-?%w+)") do
        text = text:gsub("([\r\n]" .. key .. "=)(%-?%w+)", function(head, old)
            if old == value then return nil end
            if known and not (known[key] and known[key][old]) then return nil end
            same = false
            return head .. value
        end, 1)
    end
    return same, text, loose
end

-- Reversed items: REAPER tints the waveform with the track colour, not the item's background.
-- tinttcp in the layout overrides REAPER's own "Tint media item" preferences: 298 is Default
-- 7's (backgrounds), 2 the waveform. And the hover texts of the buttons with an action of yours.
function parts.layout_fix(text, items)
    items = items or parts.chosen.items or parts.default.items
    local value = items == "reversed" and "2" or "298"
    text = text:gsub("([\r\n])tinttcp %d+", "%1tinttcp " .. value, 1)
    return state.tips.any() and state.tips.fix(text) or text
end

-- REAPER's own toolbar icons, drawn in this look and accent: the package TK Theme Icons, whose
-- files come beside these (dist/icons). Without it the theme keeps the ones it was built with.
-- Only the set last asked for is kept: one is some 5 MB
parts.icon_set = {}
function parts.icon_path(zip, accent)
    local dir = here .. "dist/icons/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/"
    return dir .. (accent or parts.chosen.accent or parts.default.accent) .. ".zip", dir .. "common.zip"
end

function parts.icons_installed()
    local f = io.open((parts.icon_path(parts.zip_path())), "rb")
    if f then f:close() end
    return f ~= nil
end

function parts.icons(zip, accent)
    local path, shared = parts.icon_path(zip, accent)
    if parts.icon_set.path ~= path then
        local own = Zip.read_stored(path)
        local common = own and Zip.read_stored(shared)
        if not common then return nil end
        parts.icon_set = { path = path, files = Zip.merge_stored(common, own) }
    end
    return parts.icon_set.files
end

-- writes what the theme doesn't have of them yet. Returns whether there was any, or nil and why
function parts.write_icons(zip, accent)
    local root, icons = Zip.root(zip), parts.icons(zip, accent)
    if not root or not icons then return false end
    local files = {}
    for name, data in pairs(icons) do
        if Zip.crc_of(zip, root .. "/" .. name) ~= Zip.stored_crc(icons, name) then files[root .. "/" .. name] = data end
    end
    if not next(files) then return false end
    local ok, err = Zip.replace(zip, files)
    if not ok then return nil, err end
    return true
end

-- the meter comes from the pack too, so an accent writes the chosen type in its own colour,
-- and the other parts go back over what it holds
function parts.write_accent(variant, zip, root)
    local pack = parts.pack(zip, variant)
    if not pack then return nil, "this colour is missing" end
    local files = {}
    for name, data in pairs(pack) do
        if name ~= "keys.txt" and name:sub(1, 6) ~= "parts/" and name:sub(1, 6) ~= "icons/" then
            files[root .. "/" .. name] = name == "rtconfig.txt" and parts.layout_fix(data) or data
        end
    end
    local ok, err = Zip.replace(zip, files)
    if not ok then return nil, err end
    local icons_ok, icons_err = parts.write_icons(zip, variant)
    if icons_ok == nil then return nil, icons_err end
    local same, text, loose = parts.keys(pack["keys.txt"], zip, "accent")
    if not same then
        ok, err = Zip.save(loose, text)
        if not ok then return nil, err end
    end
    ok, err = parts.write("meter", parts.chosen.meter or parts.default.meter, zip, variant)
    if not ok then return nil, err end
    ok, err = parts.write("meter_lying", parts.chosen.meter_lying or parts.default.meter_lying, zip, variant)
    if not ok then return nil, err end
    local basic = parts.chosen.basic or parts.default.basic
    if basic == "off" then parts.write("basic", "off", zip, variant) end
    for part, chosen in pairs(parts.chosen) do
        if part ~= "accent" and part ~= "meter" and part ~= "meter_lying" and part ~= "basic" then parts.write(part, chosen, zip, variant) end
    end
    if basic and basic ~= "off" then parts.write("basic", basic, zip, variant) end
    return true
end

-- the layout as the glass, the track LCDs, the display and Items want it
function parts.layout_text(zip, pack, display, dir, accent)
    local on, mode = parts.lcd_on()
    local base = pack["rtconfig.txt"] or ""
    if parts.glass_dark(zip) then base = parts.glass_layout(base, pack, zip, accent) end
    if on then
        -- the layout's lines for the track LCDs: numbered from 0, as the light glass's
        local fix = display[dir .. "lines_" .. mode .. ".txt"]
        if fix then
            local out = {}
            for line in (base .. "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
            for idx, line in fix:gmatch("(%d+)\t([^\n]*)") do
                local at = tonumber(idx) + 1
                if out[at] then out[at] = line .. (out[at]:sub(-1) == "\r" and "\r" or "") end
            end
            out[#out] = nil
            base = table.concat(out, "\n") .. "\n"
        end
    end
    local layout = "\n" .. base
    for name, line in (display["lines.txt"] or ""):gmatch("([^\t\n]+)\t([^\n]*)") do
        layout = layout:gsub("\n[ \t]*set " .. name:gsub("%p", "%%%0") .. "[ \t][^\r\n]*", function() return "\n" .. line end, 1)
    end
    return parts.layout_fix(layout:sub(2), parts.items_now)
end

-- Standard is the look in the chosen accent colour, so the accent's own images go over it.
-- The layout comes from the accent's pack, as it's the only copy Lua can read.
function parts.write_display(variant, zip, root, accent)
    local display = parts.display_pack(zip, variant)
    local pack = parts.pack(zip, accent)
    if not display or not pack then return nil, "this display is missing" end
    local files = {}
    for name, data in pairs(display) do
        if name:find("%.png$") and name ~= "preview.png" and name:sub(1, 7) ~= "tracks/" and name:sub(1, 6) ~= "icons/" then
            files[root .. "/" .. name] = variant == "standard" and pack[name] or data
        end
    end
    -- the track LCDs: Dark's own glass images back where a display's are (the accent's own
    -- over them), then the display's when they are on. Light's own come from its light_glass
    -- part, which writes them before it comes here
    local on, mode = parts.lcd_on(variant)
    local list, dir = parts.lcd_files(zip, display, on and mode or "own")
    local restored = false
    if not parts.is_light(zip) then
        local std = parts.display_pack(zip, "standard") or {}
        local own = dir .. "own/"
        local probe = std[own .. "tcpGlass.png"]
        if probe and Zip.crc_of(zip, root .. "/tcpGlass.png") ~= Zip.crc32(probe) or (on and mode == "display") then
            for name, data in pairs(std) do
                if name:sub(1, #own) == own and name:sub(#own + 1, #own + 3) ~= "hw/" then
                    local rel = name:sub(#own + 1)
                    files[root .. "/" .. rel] = pack[rel] or data
                    restored = true
                end
            end
        end
    elseif not (on and mode == "full") then
        -- Light: the images on the glass its light_glass part doesn't hold (the mixer's menu key,
        -- the info block's icons, the pinned divider, the input icon), its own again where the
        -- display's are. They kept the display's colour when the track LCDs went off, some until
        -- the next opening, the input icon for good (2026-12-01). Only what differs
        local std = parts.display_pack(zip, "standard") or {}
        local own = dir .. "own/"
        -- (never what the light_glass part holds: that one decides those, light or dark)
        local glass = {}
        for _, n in ipairs(parts.files("light_glass", zip, accent)) do glass[n] = true end
        -- (nor the mixer's hardware keys, the master's menu among them, while those are on)
        if (parts.chosen.mcp_side or parts.default.mcp_side) ~= "off" then
            for _, n in ipairs(parts.files("mcp_side", zip, accent)) do glass[n] = true end
        end
        for name, data in pairs(std) do
            if name:sub(1, #own) == own and name:sub(#own + 1, #own + 3) ~= "hw/" and not glass[name:sub(#own + 1)] then
                local rel = name:sub(#own + 1)
                local want = pack[rel] or data
                if Zip.crc_of(zip, root .. "/" .. rel) ~= Zip.crc32(want) then
                    files[root .. "/" .. rel] = want
                    restored = true
                end
            end
        end
    end
    if on then
        for _, rel in ipairs(list) do
            local data = display[dir .. rel]
            if data then files[root .. "/" .. rel] = data end
        end
    end
    -- Standard's M, S and mono keys (hw/): in the display's colours with "Like the transport",
    -- else their own, and only on a panel whose hardware is Standard: a plate's (or Basic's)
    -- are its own (0.9.97)
    do
        local full = on and mode == "full"
        local from = full and display or (parts.display_pack(zip, "standard") or {})
        local hwdir = full and (dir .. "hw/") or (dir .. "own/hw/")
        for name, data in pairs(from) do
            if name:sub(1, #hwdir) == hwdir then
                local rel = name:sub(#hwdir + 1)
                local hwp = rel:match("^[%d/]*mcp_") and "mcp_hw" or "tcp_hw"
                if (parts.chosen[hwp] or parts.default[hwp]) == "standard" then files[root .. "/" .. rel] = data end
            end
        end
    end
    if pack["rtconfig.txt"] then files[root .. "/rtconfig.txt"] = parts.layout_text(zip, pack, display, dir, accent) end
    local ok, err = Zip.replace(zip, files)
    if not ok then return nil, err end
    -- Basic's buttons go over the glass's own that came back
    local b_now = parts.basic_now or parts.chosen.basic
    if restored and b_now and b_now ~= "off" then
        parts.in_glass = true
        ok, err = parts.write("basic", b_now, zip, accent)
        parts.in_glass = nil
        if not ok then return nil, err end
    end
    -- the track panel's Plain lists over the slots the display brought (Basic writes them
    -- again itself, above)
    if (parts.lists_now or parts.chosen.tcp_lists or parts.default.tcp_lists) == "plain" and not (restored and b_now and b_now ~= "off") then
        ok, err = parts.write("tcp_lists", "plain", zip, accent)
        if not ok then return nil, err end
    end
    -- the mixer's Lists, Boxes too: in the display's LCD with the track LCDs Like the transport,
    -- else the look's own again (see parts.read)
    if not (restored and b_now and b_now ~= "off") then
        ok, err = parts.write("mcp_extmixbg", parts.chosen.mcp_extmixbg or parts.default.mcp_extmixbg, zip, accent)
        if not ok then return nil, err end
    end
    -- the glass that came back (or the display's) with the display light chosen
    local glow = parts.chosen.display_light or parts.default.display_light
    if (restored or on) and glow ~= parts.default.display_light then
        ok, err = parts.write("display_light", glow, zip, accent)
        if not ok then return nil, err end
    end
    local same, text, loose = parts.keys(display["keys.txt"], zip, "display")
    if same then return true end
    return Zip.save(loose, text)
end

-- Basic's images, for the panels that are Basic (0.9.97): "on" both, "tcp" only the track
-- panel's (and the envelope lanes'), "mixer" only the mixer's, else "off". The other panel
-- keeps its own keys, a plate's its glass ones
function parts.basic_want()
    local t, m = global_value("tkTcpBasic"), global_value("tkMcpBasic")
    if t and m then return "on" end
    if t then return "tcp" end
    if m then return "mixer" end
    return "off"
end

-- the variant a Basic image comes from: with "mixer" or "tcp", on for that panel's, off for
-- the other's
function parts.basic_from(name, variant, zip)
    local v = variant
    if variant == "mixer" or variant == "tcp" then
        -- (the mixer has no bypass image of its own: REAPER draws the track panel's standing one)
        -- (and the master's menu key, i, is the mixer's though not named so)
        local mixer = name:match("^[%d/]*mcp_") ~= nil or name:match("^[%d/]*track_fxon_v") ~= nil
            or name:match("^[%d/]*mixer_menu") ~= nil
        if variant == "mixer" then v = mixer and "on" or "off" else v = mixer and "off" or "on" end
    end
    -- Light under dark glass: the meter's well as Dark's Basic has it (0.9.97; only Light's
    -- packs have on_dg)
    if v == "on" and (name:match("meter_bg_[hv]%.png$") or name:match("tcpGlass%a*Meter%.png$"))
        and parts.glass_dark(zip or parts.zip_path()) then
        v = "on_dg"
    end
    return v
end

function parts.write(part, variant, zip, accent)
    zip = zip or parts.zip_path()
    local root = Zip.root(zip)
    if not root then return nil, "the loaded theme has no zip" end
    if part == "accent" then return parts.write_accent(variant, zip, root) end
    -- the track panel's lying cap off: the slider handle's own images, which it has none of. (This
    -- came after the files were read, so "off" was never reached: the cap stayed chosen, and a
    -- metal leaving the caps drew it on a panel without a plate. Found 2026-12-05)
    if part == "tcp_volcap" and variant == "off" then
        return parts.write("tcp_thumb", parts.chosen.tcp_thumb or parts.default.tcp_thumb, zip, accent)
    end
    if part == "display" or part == "track_lcd" then
        if part == "display" then parts.display_now = variant else parts.lcd_now = variant end
        local ok, err
        if parts.is_light(zip) then
            ok, err = parts.write("light_glass", parts.chosen.light_glass or parts.default.light_glass, zip, accent)
        else
            ok, err = parts.write_display(parts.display_now or parts.chosen.display or parts.default.display, zip, root, accent)
        end
        parts.display_now, parts.lcd_now = nil, nil
        return ok, err
    end
    if part == "items" then
        -- its colours, then the layout with its tinttcp (from the pack, with the display's lines)
        local same, text, loose = parts.keys(parts.read(zip, accent, part, variant, "keys.txt"), zip, part)
        if not same then
            local ok, err = Zip.save(loose, text)
            if not ok then return nil, err end
        end
        parts.items_now = variant
        local ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        parts.items_now = nil
        return ok, err
    end
    if part == "light_glass" then
        if not parts.is_light(zip) then return true end       -- only Light has it
        -- the track LCDs in a display's colour are on dark glass
        if parts.lcd_on() then variant = "dark" end
        parts.glass_now = variant
        local files = {}
        for _, name in ipairs(parts.files(part, zip, accent)) do
            local data = parts.read(zip, accent, part, variant, name)
            if not data then parts.glass_now = nil return nil, "the images of this choice are missing" end
            files[root .. "/" .. name] = data
        end
        local ok, err = true, nil
        if next(files) then ok, err = Zip.replace(zip, files) end
        if ok then
            local same, text, loose = parts.keys(parts.read(zip, accent, part, variant, "keys.txt"), zip, part)
            if not same then ok, err = Zip.save(loose, text) end
        end
        if ok then ok, err = parts.write_display(parts.display_now or parts.chosen.display or parts.default.display, zip, root, accent) end
        -- (the mixer's Lists too: dark or light with the glass, see parts.read)
        for _, p in ipairs({ "meter", "meter_lying", "display_light", "mcp_extmixbg" }) do
            if ok then ok, err = parts.write(p, parts.chosen[p] or parts.default[p], zip, accent) end
        end
        -- Basic's buttons and lists go over the glass's (with this glass still the one that
        -- counts, and only Basic's own panel: the other's is the glass's now)
        local b_now = parts.basic_now or parts.chosen.basic
        if ok and b_now and b_now ~= "off" then
            parts.in_glass = true
            ok, err = parts.write("basic", b_now, zip, accent)
            parts.in_glass = nil
        end
        parts.glass_now = nil
        return ok, err
    end
    -- record arm on the plates: Cap is the hardware part's own R, so that part is written
    -- again for it; Lamp and Glass only count on a plate (the hardware Silver or Black)
    -- the icon column: the envelope lanes' field under it takes the same colour, which the
    -- layout learns from tkIconBg (0 own, 1 light, 2 dark, 3 track colour)
    if part == "icon_bg" then
        local want = parts.ICON_BG_PARAM[variant] or 0
        if P.tkIconBg and math.floor(P.tkIconBg.value) ~= want then set_param("tkIconBg", want, true) end
    end
    local recarm_hw = parts.RECARM_HW[part]
    if recarm_hw then
        -- the layout can't see an image: it learns from this that the R is a lamp (a round shadow)
        local lp = (part == "tcp_recarm" and "tkTcpRecLamp") or (part == "mcp_recarm" and "tkMcpRecLamp") or nil
        local want = variant == "lamp" and 1 or 0
        -- keys Round: the layout leaves out the caps' square shadows (the keys bring round ones)
        if part == "tcp_keys" or part == "mcp_keys" then
            lp, want = part == "tcp_keys" and "tkTcpKeysRound" or "tkMcpKeysRound", variant == "round" and 1 or 0
        end
        if lp and P[lp] and math.floor(P[lp].value) ~= want then set_param(lp, want, true) end
        local hw = parts.chosen[recarm_hw] or parts.default[recarm_hw]
        if hw ~= "silver" and hw ~= "black" then return true end
        if variant == parts.HW_OWN[part] then
            -- only this part goes back to the hardware's own: the others chosen over the
            -- hardware go on again. Skipping them all, Keys: Hardware also took the record arm
            -- and the knobs back to the hardware's until the next opening (2026-11-23)
            parts.recarm_skip = part
            local ok, err = parts.write(recarm_hw, hw, zip, accent)
            parts.recarm_skip = nil
            return ok, err
        end
    end
    local files = {}
    local arm = parts.KEYS_RECARM[part]
    local keep_r = arm and (parts.chosen[arm] or parts.default[arm]) ~= parts.HW_OWN[arm]
    for _, name in ipairs(parts.files(part, zip, accent)) do
        local from = part == "basic" and parts.basic_from(name, variant, zip) or variant
        if not (keep_r and name:find("recarm", 1, true)) and not (part == "basic" and parts.in_glass and from == "off" and (variant == "mixer" or variant == "tcp")) then
            local data = parts.read(zip, accent, part, from, name)
            if not data then return nil, "the images of this choice are missing" end
            files[root .. "/" .. name] = data
        end
    end
    -- the hardware brings its own R: a chosen Lamp or Glass goes over it again
    if (part == "tcp_hw" or part == "mcp_hw") and (variant == "silver" or variant == "black") then
        for _, rp in ipairs(parts.HW_OVER) do
            local hwp = parts.RECARM_HW[rp]
            local rv = parts.chosen[rp] or parts.default[rp]
            if hwp == part and rp ~= parts.recarm_skip and rv ~= parts.HW_OWN[rp] then
                for _, name in ipairs(parts.files(rp, zip, accent)) do
                    local data = parts.read(zip, accent, rp, rv, name)
                    if data then files[root .. "/" .. name] = data end
                end
            end
        end
    end
    if next(files) then
        local ok, err = Zip.replace(zip, files)
        if not ok then return nil, err end
    end
    -- Basic on one panel only: the other panel's images just went back to the look's own as
    -- built, over Light's dark glass or the track LCDs (the plate's meter, keys and lists
    -- turned light, and the shared meter background with them). Those go on again, then this
    -- panel's Basic images over them (0.9.97)
    if part == "basic" and (variant == "mixer" or variant == "tcp") and not parts.basic_inner and not parts.in_glass
        and (parts.glass_dark(zip) or parts.lcd_on()) then
        parts.basic_inner, parts.basic_now = true, "off"
        local ok, err
        if parts.is_light(zip) then
            ok, err = parts.write("light_glass", parts.chosen.light_glass or parts.default.light_glass, zip, accent)
        else
            ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        end
        parts.basic_now = nil
        if ok then
            local again = {}
            for _, name in ipairs(parts.files("basic", zip, accent)) do
                local v = parts.basic_from(name, variant, zip)
                if v ~= "off" then
                    local data = parts.read(zip, accent, "basic", v, name)
                    if data then again[root .. "/" .. name] = data end
                end
            end
            if next(again) then ok, err = Zip.replace(zip, again) end
        end
        parts.basic_inner = nil
        if not ok then return nil, err end
    end
    if part == "basic" and (parts.chosen.tcp_lists or parts.default.tcp_lists) == "plain" then
        local ok, err = parts.write("tcp_lists", "plain", zip, accent)
        if not ok then return nil, err end
    end
    if part == "basic" and (parts.chosen.mcp_extmixbg or parts.default.mcp_extmixbg) == "plain" then
        local ok, err = parts.write("mcp_extmixbg", "plain", zip, accent)
        if not ok then return nil, err end
    end
    if (part == "tcp_hw" or part == "mcp_hw") and variant == "standard" then
        local ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        if not ok then return nil, err end
    end
    -- Boxes chosen under the track LCDs or the dark glass: their slots back over the look's own
    if part == "tcp_lists" and variant ~= "plain" and (parts.glass_dark(zip) or parts.lcd_on()) then
        parts.lists_now = variant
        local ok, err
        if parts.is_light(zip) then
            ok, err = parts.write("light_glass", parts.chosen.light_glass or parts.default.light_glass, zip, accent)
        else
            ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        end
        parts.lists_now = nil
        if not ok then return nil, err end
    end
    if part == "mcp_side" and variant == "off" then
        local ok, err = true, nil
        if parts.glass_dark(zip) then
            ok, err = parts.write("light_glass", parts.chosen.light_glass or parts.default.light_glass, zip, accent)
        elseif parts.lcd_on() then
            ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        end
        if not ok then return nil, err end
    end
    if part == "basic" and variant == "off" and parts.is_light(zip) and ((parts.chosen.light_glass or parts.default.light_glass) == "dark" or parts.lcd_on()) then
        -- Basic's off images are the light glass's: the dark glass (or the track LCDs on it)
        -- goes back over them
        parts.basic_now = "off"
        local ok, err = parts.write("light_glass", parts.chosen.light_glass or parts.default.light_glass, zip, accent)
        parts.basic_now = nil
        if not ok then return nil, err end
    elseif part == "basic" and variant == "off" and not parts.basic_inner and parts.lcd_on() then
        -- Dark: Basic's off images are the look's own as built, and the track LCDs (the
        -- display's keys, lists and meter well) go back over them. Without this a plate's
        -- Style or material (Silver to Black, which writes Basic off) left the look's own keys
        -- and meter well until another accent was chosen (2026-11-30)
        parts.basic_now = "off"
        local ok, err = parts.write_display(parts.chosen.display or parts.default.display, zip, root, accent)
        parts.basic_now = nil
        if not ok then return nil, err end
    end
    -- Basic's images hold R / M / S too (the theme's own): on a plate its hardware goes back
    -- over them, with the record arm chosen for it. Without this a Basic written as the window
    -- opened left the plate with the round buttons until the next opening
    if part == "basic" then
        for _, hwp in ipairs({ "tcp_hw", "mcp_hw" }) do
            local hv = parts.chosen[hwp] or parts.default[hwp]
            if hv == "silver" or hv == "black" then
                local ok, err = parts.write(hwp, hv, zip, accent)
                if not ok then return nil, err end
            end
        end
    end
    local same, text, loose = parts.keys(parts.read(zip, accent, part, variant, "keys.txt"), zip, part)
    if same then return true end
    return Zip.save(loose, text)
end

-- What the theme should hold with the choices made, worked out in one fixed order: every image a
-- part can touch, its layout and its colour lines. Whatever differs is put right. The parts'
-- own writing takes care of what a choice changes; this, after it, at opening and at a look
-- switch, of all the rest, so nothing hangs on the order in which things were chosen (2026-12-04:
-- up to then each part was judged by one image of it, with an exception per case)
function parts.expected(zip)
    local F, pack = {}, parts.pack(zip)
    local function now(part) return parts.chosen[part] or parts.default[part] end
    local display = pack and parts.display_pack(zip, now("display"))
    local std = pack and parts.display_pack(zip, "standard")
    if not (display and std) then return nil end
    local theme = zip:match("([^\\/]+)%.ReaperThemeZip$") or ""
    local dir, light = "tracks/" .. theme .. "/", parts.is_light(zip)
    local on, mode = parts.lcd_on()
    local full, basic, b_want = on and mode == "full", now("basic"), nil
    local function put(part, variant, only)
        for _, name in ipairs(parts.files(part, zip)) do
            if not only or only(name) then
                local data = parts.read(zip, nil, part, variant or now(part), name)
                if data then F[name] = data end
            end
        end
    end
    -- the accent's own, the toolbar icons, the look's own where Basic and the glass change it
    for name, data in pairs(pack) do
        if name ~= "keys.txt" and name ~= "rtconfig.txt" and name:sub(1, 6) ~= "parts/" and name:sub(1, 6) ~= "icons/" then F[name] = data end
    end
    for name, data in pairs(parts.icons(zip) or {}) do F[name] = data end
    put("basic", "off")
    local own = dir .. "own/"
    for name, data in pairs(std) do
        if name:sub(1, #own) == own then
            local rel = name:sub(#own + 1)
            if rel:sub(1, 3) ~= "hw/" then F[rel] = pack[rel] or data end
        end
    end
    -- what shares nothing with another part
    for _, part in ipairs({ "midi_keys", "toolbar_blank", "scrollbar", "icon_bg", "fly", "trans_knob", "mcp_volthumb", "mcp_kinds", "mcp_pan", "tcp_thumb", "gen_thumb", "gen_knob" }) do put(part) end
    put("tcp_lists", "boxes")
    -- the panels' hardware where it is not a plate's, with the display's keys for Standard's
    for _, hw in ipairs({ "tcp_hw", "mcp_hw" }) do
        local v = now(hw)
        put(hw, (v == "silver" or v == "black") and "standard" or v)
    end
    if light then put("light_glass", parts.glass_dark(zip) and "dark" or "light") end
    -- the display, and the track LCDs
    for name, data in pairs(display) do
        if name:find("%.png$") and name ~= "preview.png" and name:sub(1, 7) ~= "tracks/" and name:sub(1, 6) ~= "icons/" then
            F[name] = now("display") == "standard" and pack[name] or data
        end
    end
    if on then
        for _, rel in ipairs((parts.lcd_files(zip, display, mode))) do F[rel] = display[dir .. rel] or F[rel] end
    end
    local from, hwdir = full and display or std, full and dir .. "hw/" or dir .. "own/hw/"
    for name, data in pairs(from) do
        if name:sub(1, #hwdir) == hwdir then
            local rel = name:sub(#hwdir + 1)
            if now(rel:match("^[%d/]*mcp_") and "mcp_hw" or "tcp_hw") == "standard" then F[rel] = data end
        end
    end
    for _, part in ipairs({ "meter", "meter_lying", "display_light", "mcp_extmixbg" }) do put(part) end
    -- Basic, on its own panels
    if basic ~= "off" then
        for _, name in ipairs(parts.files("basic", zip)) do
            local v = parts.basic_from(name, basic, zip)
            local data = v ~= "off" and parts.read(zip, nil, "basic", v, name)
            if data then F[name] = data end
        end
    end
    if now("tcp_lists") == "plain" then put("tcp_lists") end
    if basic ~= "off" and now("mcp_extmixbg") == "plain" then put("mcp_extmixbg") end
    -- the plates' hardware, with the keys, the record arm and the knobs over it
    for _, hw in ipairs({ "tcp_hw", "mcp_hw" }) do
        local v = now(hw)
        if v == "silver" or v == "black" then
            put(hw)
            for _, rp in ipairs(parts.HW_OVER) do
                if parts.RECARM_HW[rp] == hw and now(rp) ~= parts.HW_OWN[rp] then put(rp) end
            end
        end
    end
    if now("mcp_side") ~= "off" then put("mcp_side") end
    if now("tcp_volcap") ~= "off" then put("tcp_volcap") end
    F["rtconfig.txt"] = parts.layout_text(zip, pack, display, dir)
    -- the colour lines, of what was chosen
    local K, order = {}, {}
    local function lines(text)
        for key, value in (text or ""):gmatch("([%w_]+)=(%-?%w+)") do K[key] = value end
    end
    if parts.chosen.accent then lines(pack["keys.txt"]) end
    for _, part in ipairs({ "items", "send_tint", "toolbar_text", "ruler_font", "time_font", "midi_keys", "shade" }) do
        if parts.chosen[part] then lines(parts.read(zip, nil, part, parts.chosen[part], "keys.txt")) end
    end
    -- (the glass's, once it, the accent or the display was chosen: the list text is the look's own up to then)
    if light and (parts.chosen.light_glass or parts.chosen.accent or parts.chosen.display) then lines(parts.read(zip, nil, "light_glass", parts.glass_dark(zip) and "dark" or "light", "keys.txt")) end
    lines(parts.read(zip, nil, "meter", now("meter"), "keys.txt"))
    if parts.chosen.display then lines(display["keys.txt"]) end
    return F, K
end

-- puts right what differs from that. Colours you set yourself stay. Inside a batch. Returns
-- whether the colour file was written (the images are the batch's to tell)
function parts.settle(zip)
    local root = Zip.root(zip)
    local F, K = nil, nil
    if root then F, K = parts.expected(zip) end
    if not F then return false end
    local mine = patina and patina.forge and patina.forge.hw_mine and patina.forge.hw_mine(zip) or {}
    local files, n = {}, 0
    for rel, data in pairs(F) do
        local name = root .. "/" .. rel
        if not mine[name] and Zip.crc_of(zip, name) ~= Zip.crc_data(data) then
            files[name] = data
            n = n + 1
            if n <= 8 and state.log then state.log("settle: " .. rel) end
        end
    end
    -- the accent pack's button icons are the window's, never the theme's: older versions put them in
    for name in pairs(Zip.crc_map(zip)) do
        if name:sub(#root + 2, #root + 7) == "icons/" then files[name] = false end
    end
    if next(files) then Zip.replace(zip, files) end
    if state.icons then state.icons.ensure(zip) end
    local loose = zip:gsub("Zip$", "")
    local text = read_all(loose)
    if not text then return false end
    local changed
    for key, old in text:gmatch("[\r\n]([%w_]+)=(%-?%w+)") do
        if K[key] and K[key] ~= old then changed = true break end
    end
    if not changed then return false end
    local known = parts.known_all(zip)
    changed = false
    text = text:gsub("([\r\n])([%w_]+)=(%-?%w+)", function(nl, key, old)
        local want = K[key]
        if not want or want == old or not (known[key] and known[key][old]) then return nil end
        changed = true
        if state.log then state.log("settle: " .. key) end
        return nl .. key .. "=" .. want
    end)
    return changed and Zip.save(loose, text) and true or false
end

function parts.accent_in_zip(variant, zip, root)
    local pack = parts.pack(zip, variant)
    if not pack then return true end
    local crcs = Zip.crc_map(zip)
    -- a display skin has its own images, and its colours in the layout
    local chosen = parts.chosen.display or parts.default.display
    local display = chosen ~= parts.default.display and parts.display_pack(zip, chosen)
    local glass = {}
    if parts.glass_dark(zip) then
        for _, name in ipairs(parts.files("light_glass", zip, variant)) do glass[name] = true end
        glass["rtconfig.txt"] = true
    end
    -- files a part chosen other than its default puts in their place (the hardware knobs over
    -- the accent's own, say): the part's own check sees to them. Compared here they always
    -- differed, and the accent was written again, with every part, at each opening
    local by_part = {}
    for part, v in pairs(parts.chosen) do
        if part ~= "accent" and part ~= "display" and v ~= parts.default[part] then
            for _, name in ipairs(parts.files(part, zip, variant)) do by_part[name] = true end
        end
    end
    -- (the toolbar icons of an accent pack from before the icon package: that one's go over them)
    local icons = parts.icons(zip, variant) or {}
    for name, data in pairs(pack) do
        local skinned = (display and (display[name] or name == "rtconfig.txt")) or glass[name] or by_part[name] or icons[name]
        local want = Zip.stored_crc(pack, name)
        if name == "rtconfig.txt" and ((parts.chosen.items or parts.default.items) ~= parts.default.items or state.tips.any()) then
            want = Zip.crc32(parts.layout_fix(data))     -- Reversed items: the layout has its own tinttcp; and hover texts
        end
        if name ~= "keys.txt" and name:sub(1, 6) ~= "parts/" and not skinned and crcs[root .. "/" .. name] ~= want then return false end
    end
    return (parts.keys(pack["keys.txt"], zip, "accent"))
end

function parts.in_zip(part, variant, zip)
    zip = zip or parts.zip_path()
    -- the track LCDs on: the glass is dark whatever was chosen, and the display's own check sees
    -- to its images. Its colour lines still count: the list text follows the accent since
    -- 0.9.99.3, and without this check a theme from before kept the old blue (2026-11-25)
    if part == "light_glass" and parts.is_light(zip) and parts.lcd_on() then
        return (parts.keys(parts.read(zip, nil, "light_glass", "dark", "keys.txt"), zip, part))
    end
    if part == "mcp_side" and variant == "off" then
        -- off: the glass's or the track LCDs' own keys. Up to 0.9.99.8 a metal on Hardware > Keys
        -- put the look's own over them: exactly that is out of place, nothing else is judged
        local root, b = Zip.root(zip), parts.chosen.basic or parts.default.basic
        if not root or (b ~= "off" and b ~= "tcp") then return true end
        local file = "mcp_fx_empty.png"
        local look_own, want = parts.read(zip, nil, "mcp_side", "off", file), nil
        if state.lcd_full() then
            local _, _, shown = parts.lcd_on()
            local display = parts.display_pack(zip, shown)
            want = display and display["tracks/" .. (zip:match("([^\\/]+)%.ReaperThemeZip$") or "") .. "/" .. file]
        elseif parts.glass_dark(zip) then
            want = parts.read(zip, nil, "light_glass", "dark", file)
        end
        if not want or not look_own or want == look_own then return true end
        return Zip.crc_of(zip, root .. "/" .. file) ~= Zip.crc32(look_own)
    end
    -- the track panel's Boxes under the track LCDs or Light's dark glass: those bring their own
    -- slots (parts.write puts them back). Compared with the look's own boxes it was never in
    -- place, and white boxes went over the LCD's at every opening (2026-11-23)
    if part == "tcp_lists" and variant ~= "plain" and (parts.lcd_on() or parts.glass_dark(zip)) then return true end
    if part == "tcp_volcap" and variant == "off" then return true end
    if part == "track_lcd" and not parts.lcd_on() then return true end
    if parts.RECARM_HW[part] then
        local hw = parts.chosen[parts.RECARM_HW[part]] or parts.default[parts.RECARM_HW[part]]
        if hw ~= "silver" and hw ~= "black" then return true end
        -- Keys: Hardware and Record arm: Cap are the hardware's own images (Cap: the R of the keys
        -- chosen). Always called in place, a look that still had other keys kept them at a switch:
        -- Keys changed to Hardware in Light stayed Metal in Dark (the user, 2026-12-03)
        if variant == parts.HW_OWN[part] then
            local keys = part:find("keys", 1, true) ~= nil
            if not keys and not part:find("recarm", 1, true) then return true end
            local zroot, pre = Zip.root(zip), part:sub(1, 3) == "tcp" and "track" or "mcp"
            local file = pre .. (keys and "_mute_off_ol.png" or "_recarm_on_ol.png")
            local from, fv = parts.RECARM_HW[part], hw
            if not keys then
                local kp = part:sub(1, 3) .. "_keys"
                local kv = parts.chosen[kp] or parts.default[kp]
                if kv ~= parts.HW_OWN[kp] then from, fv = kp, kv end
                -- keys in a metal bring their R in it: the metal's own check sees to that
                if fv == "metal" and patina and patina.forge.hw_metal and patina.forge.hw_metal("hw_keys") then return true end
            end
            local data = zroot and parts.read(zip, nil, from, fv, file)
            if not data then return true end
            local now = Zip.crc_of(zip, zroot .. "/" .. file) == Zip.crc32(data)
            if not now and state.log then state.log("in_zip " .. part .. "=" .. variant .. ": " .. file .. " is another's") end
            return now
        end
    end
    local root = Zip.root(zip)
    if part == "accent" then return not root or parts.accent_in_zip(variant, zip, root) end
    -- Basic off under Light's dark glass: its off images are the light glass's, which the dark
    -- glass, the track LCDs, keys and knobs go over, so there's no image of its own to find. It
    -- is in place when none of Basic's own images is left. Compared with its off images, it
    -- never was, and it was written again, with a reload, at every opening (found 2026-11-23)
    if part == "basic" and variant == "off" and parts.glass_dark(zip) then
        local pack = parts.pack(zip)
        if not root or not pack then return true end
        local crcs = Zip.crc_map(zip)
        for _, name in ipairs(parts.files("basic", zip)) do
            local have = crcs[root .. "/" .. name]
            for _, v in ipairs({ "on", "on_dg" }) do
                local key = "parts/basic/" .. v .. "/" .. name
                local off = pack["parts/basic/off/" .. name] and Zip.stored_crc(pack, "parts/basic/off/" .. name)
                if pack[key] and have == Zip.stored_crc(pack, key) and have ~= off then
                    if state.log then state.log("in_zip basic=off: " .. name .. " is still Basic's") end
                    return false
                end
            end
        end
        return true
    end
    -- Basic's images (and the mixer's Basic keys): every file, so one remade on its own
    -- (tk_theme_parts.py) comes in too. Not under Light's dark glass, which has its own.
    if (part == "basic" or (part == "mcp_hw" or part == "tcp_hw") and variant == "basic") and not parts.glass_dark(zip) then
        local pack = parts.pack(zip)
        if not root or not pack then return true end
        local crcs = Zip.crc_map(zip)
        -- Basic off shares files with the hardware (R, M, S, the knobs): a hardware part
        -- chosen puts its own there, and its own check sees to them. Compared here they always
        -- differed, so Basic was written again over the hardware at each opening
        local by_part = {}
        if part == "basic" and variant ~= "on" then
            for other, v in pairs(parts.chosen) do
                if other ~= "basic" and other ~= "accent" and other ~= "display" and v ~= parts.default[other] then
                    for _, name in ipairs(parts.files(other, zip)) do by_part[name] = true end
                end
            end
        end
        for _, name in ipairs(parts.files(part, zip)) do
            local from = part == "basic" and parts.basic_from(name, variant, zip) or variant
            local key = "parts/" .. part .. "/" .. from .. "/" .. name
            -- (one panel Basic under dark glass or track LCDs: the other panel's images are
            -- the glass's or the display's, not Basic's off; see parts.write)
            local other = part == "basic" and (variant == "mixer" or variant == "tcp") and from == "off"
                and (parts.glass_dark(zip) or parts.lcd_on())
            if not other and not by_part[name] and pack[key] and crcs[root .. "/" .. name] ~= Zip.stored_crc(pack, key) then
                if state.log then state.log("in_zip " .. part .. "=" .. variant .. ": " .. name .. " differs") end
                return false
            end
        end
        return true
    end
    -- the mixer's side keys with the master's mono and menu among them (2026-12-03): a theme from
    -- before has those two in glass still, and neither the first file nor the metal's own check
    -- sees them. The menu's empty base image tells: no metal is drawn over it
    if part == "mcp_side" then
        local menu = parts.read(zip, nil, part, variant, "mixer_menu.png")
        if root and menu and Zip.crc_of(zip, root .. "/mixer_menu.png") ~= Zip.crc32(menu) then return false end
    end
    -- recoloured in a metal (Materials page, Hardware) and still as drawn: that is in place
    if patina and patina.forge.hw_owns(zip, part) then return (parts.keys(parts.read(zip, nil, part, variant, "keys.txt"), zip, part)) end
    local name = parts.files(part, zip)[1]
    -- the mixer's Lists by a slot: under the track LCDs Boxes keeps the look's background, so
    -- that alone said "in place" with the glass's slots still there
    if part == "mcp_extmixbg" then name = "mcp_fxlist_norm.png" end
    -- the slider handles under a plate's lying fader cap (0.9.99): their volume handle is the
    -- cap's now, so the envelope's handle tells (else both were written at every opening)
    if part == "tcp_thumb" and (parts.chosen.tcp_volcap or parts.default.tcp_volcap) ~= "off" then name = "envcp_fader.png" end
    -- Basic on goes over what it shares with other parts (Track LCDs share 290 files with it):
    -- judged by such a file, that part was written again at one opening and Basic at the next,
    -- turn and turn about (seen 2026-11-18). Its first file of its own decides; none, Basic's
    -- own check sees to them
    local b_now = parts.chosen.basic or parts.default.basic
    if part ~= "basic" and b_now and b_now ~= "off" then
        local mine = {}
        for _, n in ipairs(parts.files("basic", zip)) do mine[n] = true end
        name = nil
        for _, n in ipairs(parts.files(part, zip)) do
            if not mine[n] then name = n break end
        end
        if not name then return (parts.keys(parts.read(zip, nil, part, variant, "keys.txt"), zip, part)) end
    end
    -- a plate's hardware under Keys, Knobs or a record arm of another style: those go over its
    -- images, so it is judged by a file none of them covers. Judged by its first file (a knob),
    -- it was never in place with other knobs, and it and all over it were written again, with
    -- a reload, at every opening (found 2026-11-23). All covered: theirs decide
    if (part == "tcp_hw" or part == "mcp_hw") and (variant == "silver" or variant == "black") then
        local skip = {}
        for _, rp in ipairs(parts.HW_OVER) do
            if parts.RECARM_HW[rp] == part and (parts.chosen[rp] or parts.default[rp]) ~= parts.HW_OWN[rp] then
                for _, n in ipairs(parts.files(rp, zip)) do skip[n] = true end
            end
        end
        if part ~= "basic" and b_now and b_now ~= "off" then
            for _, n in ipairs(parts.files("basic", zip)) do skip[n] = true end
        end
        name = nil
        for _, n in ipairs(parts.files(part, zip)) do
            if not skip[n] then name = n break end
        end
    end
    if not name then return (parts.keys(parts.read(zip, nil, part, variant, "keys.txt"), zip, part)) end
    local data = parts.read(zip, nil, part, variant, name)
    if not root or not data then return true end
    return Zip.crc_of(zip, root .. "/" .. name) == Zip.crc32(data) and (parts.keys(parts.read(zip, nil, part, variant, "keys.txt"), zip, part))
end

-- REAPER keeps the images of the theme that is already loaded, so step off it first:
-- onto a copy of this theme, or Default 7 if that can't be made. Colours live in the
-- loose .ReaperTheme, so that's what loads, also when the zip itself was chosen.
function parts.loaded_theme()
    local current = r.GetLastColorThemeFile() or ""
    local loose = current:gsub("Zip$", "")
    if loose ~= current and read_all(loose) then return loose, true end
    return current, false
end

-- The theme opened again shows the images just written into its zip: tested in REAPER on
-- 2026-11-15 (tests/TK_Theme_Reload_Probe2.lua), at half the time of the old way. The old
-- way, a full copy loaded first as a stand-in, stays: "standin" in Data/TK Theme/dev.txt
function parts.reload()
    -- (a frame first, so the notice says so: a load is seconds without frames)
    busy.pause("Reloading the theme: REAPER holds still for a moment", true)
    state.log("RELOAD, asked by:" .. (debug.traceback("", 2):gsub("\n%s*", " | "):sub(1, 400)))
    local current = parts.loaded_theme()
    r.PreventUIRefresh(1)
    if parts.standin == nil then
        parts.standin = ((read_all(r.GetResourcePath() .. "/Data/TK Theme/dev.txt") or ""):find("standin", 1, true)) ~= nil
    end
    if parts.standin then
        local config = r.GetResourcePath() .. "/reaper-themeconfig.ini"
        local step = Zip.make_stand_in(current, config)
            or r.GetResourcePath() .. "/ColorThemes/Default_7.0.ReaperThemeZip"
        if read_all(step) then r.OpenColorThemeFile(step) end
        r.OpenColorThemeFile(current)
        Zip.remove_stand_in(current, config)
    else
        r.OpenColorThemeFile(current)
    end
    r.PreventUIRefresh(-1)
    load_params()
    refresh_palette()
    r.ThemeLayout_RefreshAll()
    r.UpdateArrange()
    r.TrackList_AdjustWindows(false)
    r.DockWindowRefresh()
end

-- fn's steps (wear, parts, ...) each write the zip and reload the theme; run together they
-- write it once and reload once. A Style change did both, at twice the wait
function parts.together(fn)
    if not look.current() then return fn() end
    local real, again = parts.reload, false
    parts.reload = function() again = true end
    local ok, res, err = pcall(Zip.batch, parts.zip_path(), function()
        local a, b = fn()
        -- parts written over the hardware's metal (a Style, an accent): drawn again; and what
        -- the metal's leaving put back, seen to (the forge doesn't know the track LCDs' keys)
        if patina and patina.forge and patina.forge.hw_ensure and patina.forge.hw_ensure() then
            parts.settle(parts.zip_path())
        end
        return a, b
    end)
    parts.reload = real
    if not ok then state.msg = "Could not change the theme file: " .. tostring(res) .. "."
    elseif res == nil and err then state.msg = "Could not change the theme file: " .. tostring(err) .. "." end
    if again then real() end
end

-- writes each choice into the zip, in order, and notes it as chosen; returns how many
function parts.write_choices(choices, zip)
    local made, meter = 0, false
    for _, choice in ipairs(choices) do
        local wrote, why = parts.write(choice[1], choice[2], zip)
        if wrote then
            parts.chosen[choice[1]] = choice[2]
            made = made + 1
            if choice[1] == "meter" then meter = true end
        else
            state.msg = "Could not change the theme file: " .. tostring(why) .. "."
        end
    end
    -- the side keys follow Hardware keys, the plate and Keys, and go back over what an accent,
    -- a display or the glass wrote over them
    local side_now, side_given = parts.chosen.mcp_side or parts.default.mcp_side, false
    for _, choice in ipairs(choices) do if choice[1] == "mcp_side" then side_given = true end end
    if not side_given and look.current() then
        local sw = parts.side_want()
        if sw ~= side_now or (sw ~= "off" and not parts.in_zip("mcp_side", sw, zip)) then
            if parts.write("mcp_side", sw, zip) then parts.chosen.mcp_side = sw made = made + 1 end
        end
    end
    local cap_given = false
    for _, choice in ipairs(choices) do if choice[1] == "tcp_volcap" then cap_given = true end end
    if not cap_given and look.current() then
        local cw = parts.volcap_want()
        local cap_now = parts.chosen.tcp_volcap or parts.default.tcp_volcap
        if cw ~= cap_now or (cw ~= "off" and not parts.in_zip("tcp_volcap", cw, zip)) then
            if parts.write("tcp_volcap", cw, zip) then parts.chosen.tcp_volcap = cw made = made + 1 end
        end
    end
    -- the VCA, Bus and Return caps follow the mixer's plate
    if look.current() then
        local nw = parts.kinds_want()
        if nw ~= (parts.chosen.mcp_kinds or parts.default.mcp_kinds) or not parts.in_zip("mcp_kinds", nw, zip) then
            if parts.write("mcp_kinds", nw, zip) then parts.chosen.mcp_kinds = nw made = made + 1 end
        end
    end
    -- the handles in REAPER's own windows follow the track panel's (or their own choice)
    local gen_given = false
    for _, choice in ipairs(choices) do if choice[1] == "gen_thumb" then gen_given = true end end
    if not gen_given and look.current() then
        local gw = parts.gen_want()
        if gw ~= (parts.chosen.gen_thumb or parts.default.gen_thumb) or not parts.in_zip("gen_thumb", gw, zip) then
            if parts.write("gen_thumb", gw, zip) then parts.chosen.gen_thumb = gw made = made + 1 end
        end
    end
    -- and their small knob, after the handle (also when the handle itself was the choice)
    if look.current() then
        local kw = parts.gen_knob_want(parts.chosen.gen_thumb or parts.default.gen_thumb)
        if kw ~= (parts.chosen.gen_knob or parts.default.gen_knob) or not parts.in_zip("gen_knob", kw, zip) then
            if parts.write("gen_knob", kw, zip) then parts.chosen.gen_knob = kw made = made + 1 end
        end
    end
    -- the transport icons go back over the buttons a display, the look or an accent wrote
    if state.icons and look.current() and state.icons.ensure(zip) then made = made + 1 end
    -- a lying meter that is the same as standing follows a new standing type, in whatever
    -- order the choices came (presets and undo bring them in any order)
    if meter and (parts.chosen.meter_lying or parts.default.meter_lying) == "same" then
        parts.write("meter_lying", "same", zip)
    end
    return made
end

-- choices: { { part, variant }, ... }, written in that order, as one change to the zip and
-- one reload. Returns whether any of them was made.
function parts.choose_many(choices, forced)
    if #choices == 0 then return false end
    choices = parts.couple(choices)
    if not look.current() then
        state.msg = "Load one of TK Theme's looks first."
        return false
    end
    if not forced and parts.colours_unsaved() then
        state.msg = "Save or undo your colour changes first: this reloads the theme."
        return false
    end
    local zip = parts.zip_path()
    local before, made = {}, 0
    for part, variant in pairs(parts.chosen) do before[part] = variant end
    local ok, err = Zip.batch(zip, function()
        made = parts.write_choices(choices, zip)
        if made > 0 then parts.settle(zip) end
        -- parts written over the hardware's metal (an accent the display brought along, say):
        -- drawn again, as parts.together does, and settled again after it
        if made > 0 and patina and patina.forge and patina.forge.hw_ensure and patina.forge.hw_ensure() then
            parts.settle(zip)
        end
        return true
    end)
    if not ok then
        for part in pairs(parts.chosen) do parts.chosen[part] = before[part] end
        state.msg = "Could not change the theme file: " .. tostring(err) .. "."
        return false
    end
    if made == 0 then return false end
    parts.save()
    parts.reload()
    parts.forget_factory()
    return true
end

function parts.mixer_plate_handles(i) return mixer_plate_handles(parts, i) end

function parts.choose(part, variant, forced)
    return parts.choose_many({ { part, variant } }, forced)
end

-- after an update the zip holds the standard images again
function parts.restore()
    parts.load()
    if not look.current() then return end
    local zip = parts.zip_path()
    Zip.hold(function()
        local wrote = false
        parts.keep_own = true
        local ok = Zip.batch(zip, function()
            wrote = parts.settle(zip)
            if patina and patina.forge and patina.forge.hw_into and patina.forge.hw_into(zip) then parts.settle(zip) end
            if Zip.changed(zip) then wrote = true end
            return true
        end)
        parts.keep_own = nil
        parts.icons_seen = parts.icons_installed()
        local changed = wrote and ok
        if look.apply_icons(look.current()) then changed = true state.log("restore: the icons written again") end
        if changed then parts.reload() end
    end)
end

-- the meters' images again, after a switch that picks other ones (Unlit segments; Short,
-- which only the lamps lying have a strip for: lamps_only)
rewrite_meters = function(lamps_only)
    if not look.current() then return end
    local lying = parts.chosen.meter_lying or parts.default.meter_lying
    if lamps_only then
        if parts.lying_type(lying) == "lamps" then parts.choose("meter_lying", lying) end
        return
    end
    parts.choose_many({ { "meter", parts.chosen.meter or parts.default.meter }, { "meter_lying", lying } })
end

-- Your own name on the transport plate (Plate logo: Own name, 5). TK_Theme_Plate.lua sets the
-- two lines in the build's letters (dist/plate_font.bin) and writes the images
-- transPlateOwnBlack / Silver at every scale into the theme; the lines are kept in
-- Data/TK Theme/plate_name.txt, so they come back after an update or in the other look.
local Plate = dofile(here .. "TK_Theme_Plate.lua")
plate_name = { file = r.GetResourcePath() .. "/Data/TK Theme/plate_name.txt", top = "", name = "", loaded = false }

function plate_name.load()
    if plate_name.loaded then return end
    plate_name.loaded = true
    local s = read_all(plate_name.file)
    if s then
        plate_name.top = s:match("top=([^\n]*)") or ""
        plate_name.name = s:match("name=([^\n]*)") or ""
    end
    if plate_name.top == "" and plate_name.name == "" then plate_name.top, plate_name.name = "REAPER SYSTEMS", "TK-S73" end
end

function plate_name.save()
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    write_all(plate_name.file, "top=" .. plate_name.top .. "\nname=" .. plate_name.name .. "\n")
end

function plate_name.font()
    if plate_name.f == nil then plate_name.f = Plate.load(here .. "dist/plate_font.bin") or false end
    return plate_name.f
end

-- the theme's images (or nil), named as in the zip
function plate_name.files(root)
    local font = plate_name.font()
    if not font then return nil end
    local out = {}
    for rel, png in pairs(Plate.images(font, plate_name.top, plate_name.name, Zip.crc32)) do out[root .. "/" .. rel] = png end
    return out
end

-- puts the images in the loaded look's theme when Own name is chosen and they are not
-- there yet (or differ); force: write them anyway. Returns true when it wrote them
function plate_name.ensure(force)
    plate_name.load()
    if not P.tkPlateLogo or math.floor(P.tkPlateLogo.value) ~= 5 or not look.current() then return false end
    local zip = parts.zip_path()
    local root = Zip.root(zip)
    local files = root and plate_name.files(root)
    if not files then return false end
    if not force then
        local same = true
        for name, png in pairs(files) do
            if Zip.crc_of(zip, name) ~= Zip.crc32(png) then same = false break end
        end
        if same then return false end
    end
    local ok, err = Zip.replace(zip, files)
    if not ok then
        state.msg = "Could not write the plate: " .. tostring(err) .. "."
        return false
    end
    parts.reload()
    return true
end

-- the preview: the 200% image on the plate's colour, made again when the text changes
function plate_name.preview()
    local silver = P.tkTransPlate and math.floor(P.tkTransPlate.value) == 2
    local key = (silver and "S" or "B") .. "|" .. plate_name.top .. "|" .. plate_name.name
    if plate_name.key ~= key then
        plate_name.key = key
        if plate_name.img and r.ImGui_Detach then pcall(r.ImGui_Detach, ctx, plate_name.img) end
        plate_name.img = nil
        local font = plate_name.font()
        if font then
            local A, W, H = Plate.coverage(font, plate_name.top, plate_name.name, 2)
            local png = Plate.png(W, H, Plate.rgba(A, W, H, Plate.PLATES[silver and "Silver" or "Black"], 2), Zip.crc32)
            local ok, img = pcall(r.ImGui_CreateImageFromMem, png)
            if ok and img then
                r.ImGui_Attach(ctx, img)
                plate_name.img = img
            end
        end
    end
    return plate_name.img, silver
end

-- Wear on the plates (Wear: Light, Used, Road-worn) and a coffee ring on one track. Nothing
-- of it ships: TK_Theme_Patina.lua draws it from your own seed (Data/TK Theme/patina.txt) for
-- the plates in use, and it goes into the loaded look's theme. tk_patina.txt in the theme
-- says what was drawn, so nothing is drawn again until a choice changes
patina = { lib = dofile(here .. "TK_Theme_Patina.lua"), file = r.GetResourcePath() .. "/Data/TK Theme/patina.txt" }
-- TK Material Forge (proof of concept, the Materials page): your own finish on the plates.
-- Its page is Materials, after Transport; see TK_Theme_Forge.lua
patina.forge = dofile(here .. "TK_Theme_Forge.lua")
patina.forge.pause = busy.pause

-- The plates' Style: Standard, Basic or Material, Material being Silver, Black or a material
-- of your own (the Materials page). What each means is spelled out here, not taken from where
-- its button sits: the parameter values, the hardware part and the mixer's fader handles
patina.STYLE = {
    standard = { value = 0, basic = 0, part = "standard", handles = 1 },
    basic = { value = 0, basic = 1, part = "basic", handles = 1 },
    silver = { value = 1, basic = 0, part = "silver", handles = 2 },
    black = { value = 2, basic = 0, part = "black", handles = 3 },
}

-- the Style item of the track panel ("tcp") or the mixer ("mcp")
function patina.plate_item(kind)
    for _, page in ipairs(PAGES) do
        for _, card in ipairs(page.cards or {}) do
            for _, it in ipairs(card[2]) do
                if it.kind == "plate" and it.plate == kind then return it end
            end
        end
    end
end

function patina.style_of(item)
    local v = P[item.param] and math.floor(P[item.param].value) or 0
    if item.plate == "trans" then           -- the transport counts the other way: 1 Black, 2 Silver
        return v == 2 and "silver" or v == 1 and "black" or "standard"
    end
    if v == 1 then return "silver" elseif v == 2 then return "black" end
    if item.extra and global_value(item.extra) then return "basic" end
    return "standard"
end

-- the Style set: its parameters, then the images that go with it (the hardware, the mixer's
-- handles, Basic's buttons). Callers run it inside parts.together
function patina.set_style(kind, key)
    local item = patina.plate_item(kind)
    local S = patina.STYLE[key]
    if not item or not S or not P[item.param] then return end
    if patina.style_of(item) == key then return end
    if kind == "trans" then
        -- the transport's plate is one parameter, no images go with it
        set_param(item.param, key == "silver" and 2 or key == "black" and 1 or 0, true)
        r.ThemeLayout_RefreshAll()
        return
    end
    set_param(item.param, S.value, true)
    if item.extra then set_param(item.extra, S.basic, true) end
    r.ThemeLayout_RefreshAll()
    if not look.current() then return end
    local list = { { item.part, S.part } }
    if item.mixer_plate then
        for _, more in ipairs(parts.mixer_plate_handles(S.handles)) do list[#list + 1] = more end
    end
    -- Basic's buttons and lists: on with a Basic track panel, or a Basic mixer beside a
    -- track panel without a plate; off goes first, on last
    -- (off only when it was on: written again, Basic off put the look's own images back over
    -- the track LCDs, 2026-11-30)
    local want = parts.basic_want()
    if want == "off" then
        if (parts.chosen.basic or parts.default.basic) ~= "off" then table.insert(list, 1, { "basic", "off" }) end
    else
        list[#list + 1] = { "basic", want }
    end
    parts.choose_many(list)
end

-- REAPER keeps the Style (a parameter) per theme, parts.txt holds one set of parts for both
-- looks. A look loaded from REAPER's own menu, or put back by an update, could so have a plate
-- with the other look's flat knobs and caps, or the hardware ones without a plate (2026-12-15).
-- The Style counts: the hardware and the mixer's handles are chosen to go with it. Nothing is
-- written here; returns whether a choice changed
function patina.match_plates()
    local changed = false
    for _, kind in ipairs({ "tcp", "mcp" }) do
        local item = patina.plate_item(kind)
        if item and P[item.param] then
            local S = patina.STYLE[patina.style_of(item)]
            if (parts.chosen[item.part] or parts.default[item.part]) ~= S.part then
                parts.chosen[item.part] = S.part
                if item.mixer_plate then
                    for _, more in ipairs(parts.mixer_plate_handles(S.handles)) do parts.chosen[more[1]] = more[2] end
                end
                changed = true
            end
        end
    end
    -- what follows the hardware (side keys, lying cap, VCA caps, REAPER's sliders, and those each
    -- other) with it, so it is all in one write and one reload
    for _ = 1, changed and 2 or 0 do
        for _, c in ipairs(parts.switch_choices()) do parts.chosen[c[1]] = c[2] end
    end
    return changed
end

patina.STYLE_NAMES = { { "standard", "Standard" }, { "basic", "Basic" }, { "material", "Material" } }

function patina.draw_plate(item, id)
    if not P[item.param] then return end
    row_label(item.label)
    r.ImGui_PushID(ctx, id)
    local now = patina.style_of(item)
    local shown = (now == "silver" or now == "black") and "material" or now
    local first = true
    for _, s in ipairs(patina.STYLE_NAMES) do
        local offered = not item.styles
        for _, k in ipairs(item.styles or {}) do if k == s[1] then offered = true end end
        if not offered then goto next_style end
        if not first then r.ImGui_SameLine(ctx, 0, 2) end
        first = false
        local active = shown == s[1]
        if active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        end
        -- with its picture: the part's own, as Fader cap and Record arm have (TK_Theme_Pics.lua)
        local clicked = state.pics.button("style", s[2], s[1], math.max(96, state.pics.WIDTH), active, item)
        if active then r.ImGui_PopStyleColor(ctx, 2) end
        if clicked and not active then
            if s[1] == "material" then
                -- the material this plate had last, or Silver
                patina.forge.use_now(item.plate)
            else
                parts.together(function()
                    patina.set_style(item.plate, s[1])
                    patina.forge.off(item.plate)
                    patina.ensure()
                end)
            end
        end
        ::next_style::
    end
    r.ImGui_PopID(ctx)
end

-- the line under Style when it is Material: which material, and where to change it
function patina.draw_plate_material(item, id)
    local F = patina.forge
    local current
    if item.plate == "rails" then current = F.rail_current() else current = F.current(item.plate) end
    if not current then return end
    row_label(item.label)
    r.ImGui_PushID(ctx, id)
    local page
    for i, pg in ipairs(PAGES) do
        if pg.draw == "materials" then page = i end
    end
    if page then
        local m, name = F.get(F.applied, current)
        local img = F.thumb(m)
        if img then
            r.ImGui_Image(ctx, img, 120, 28)
            r.ImGui_SameLine(ctx)
        end
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_Text(ctx, name or "?")
        r.ImGui_SameLine(ctx, 0, 12)
        if r.ImGui_Button(ctx, "Change...") then
            F.select(current)
            state.page, state.confirm, state.msg = page, nil, nil
        end
    elseif item.plate ~= "rails" then
        -- without the Materials page: the theme's own two
        for i, key in ipairs({ "Silver", "Black" }) do
            if i > 1 then r.ImGui_SameLine(ctx, 0, 2) end
            local active = current == "base:" .. key
            if active then
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
            end
            local clicked = r.ImGui_Button(ctx, key, 96, 0)
            if active then r.ImGui_PopStyleColor(ctx, 2) end
            if clicked and not active then F.use_now(item.plate, "base:" .. key) end
        end
    end
    r.ImGui_PopID(ctx)
end

function patina.load()
    if patina.seed then return end
    local s = read_all(patina.file)
    patina.seed = s and tonumber(s:match("seed=(%d+)"))
    if not patina.seed then patina.new_seed() end
end

function patina.new_seed()
    patina.seed = math.floor(r.time_precise() * 1000) % 999983 + 1
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    write_all(patina.file, "seed=" .. patina.seed .. "\n")
end

-- Graffiti (Track panel and Mixer pages): TK_Theme_Graffiti.lua draws seven variants per plate
-- from a seed of its own (Data/TK Theme/graffiti.txt); tk_graffiti.txt in the theme says what
-- was drawn. Off, or without plates, its images go out of the theme again
patina.graffiti = { lib = dofile(here .. "TK_Theme_Graffiti.lua"), file = r.GetResourcePath() .. "/Data/TK Theme/graffiti.txt" }

function patina.graffiti_seed(new)
    local G = patina.graffiti
    if not new and G.seed then return G.seed end
    local s = not new and read_all(G.file)
    G.seed = s and tonumber(s:match("seed=(%d+)"))
    if not G.seed then
        G.seed = math.floor(r.time_precise() * 1000) % 999979 + 1
        r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
        write_all(G.file, "seed=" .. G.seed .. "\n")
    end
    return G.seed
end

function patina.graffiti_ensure(force)
    if not look.current() or not P.tkGraffiti then return false end
    local G = patina.graffiti
    local zip = parts.zip_path()
    local root = Zip.root(zip)
    if not root then return false end
    local key_name = root .. "/tk_graffiti.txt"
    local level = math.floor(P.tkGraffiti.value)
    local kinds = { tcp = P.tkTcpPlate ~= nil and P.tkTcpPlate.value > 0, mcp = P.tkMcpPlate ~= nil and P.tkMcpPlate.value > 0 }
    if level == 0 or not (kinds.tcp or kinds.mcp) then
        if not Zip.crc_of(zip, key_name) then return false end
        local files = { [key_name] = false }
        for _, n in ipairs(G.lib.names()) do
            if Zip.crc_of(zip, root .. "/" .. n) then files[root .. "/" .. n] = false end
        end
        Zip.replace(zip, files)
        parts.reload()
        return true
    end
    -- the colours: neon, or the accent's (as the look shows it)
    local palette, pal_key = G.lib.PALETTES.neon, "neon"
    if P.tkGrafColours and P.tkGrafColours.value > 0 then
        local want, rgb = parts.chosen.accent or parts.default.accent, 0x36B9FF
        for _, a in ipairs(parts.variants.accent or {}) do
            if a[1] == want then rgb = look.current().name == "Dark" and a[3] or a[4] end
        end
        palette = G.lib.accent_palette({ rgb >> 16 & 255, rgb >> 8 & 255, rgb & 255 })
        pal_key = string.format("%06x", rgb)
    end
    local seed = patina.graffiti_seed()
    local stickers = P.tkGrafSticker ~= nil and P.tkGrafSticker.value > 0
    local sticker_track = stickers and P.tkGrafStkCol ~= nil and P.tkGrafStkCol.value > 0
    local key = string.format("graffiti 2|%d|%d|%s|%s|%s|%s", level, seed, kinds.tcp and "tcp" or "-", kinds.mcp and "mcp" or "-", pal_key,
        stickers and (sticker_track and "stickers track" or "stickers") or "-")
    if not force and Zip.crc_of(zip, key_name) == Zip.crc32(key) then return false end
    local files = { [key_name] = key }
    local made = G.lib.images(patina.lib.util, { level = level, seed = seed, palette = palette, kinds = kinds, stickers = stickers, sticker_track = sticker_track, png = patina.forge.png_packed }, Zip.crc32)
    for rel, png in pairs(made) do files[root .. "/" .. rel] = png end
    -- a plate without graffiti now: its old images out
    for _, n in ipairs(G.lib.names()) do
        if not made[n] and Zip.crc_of(zip, root .. "/" .. n) then files[root .. "/" .. n] = false end
    end
    local ok, err = Zip.replace(zip, files)
    if not ok then
        state.msg = "Could not write the graffiti: " .. tostring(err) .. "."
        return false
    end
    parts.reload()
    return true
end

function patina.draw_regraffiti(item, id)
    if not look.current() then return end
    r.ImGui_PushID(ctx, id)
    row_label(item.label)
    if r.ImGui_Button(ctx, "New graffiti") then
        patina.graffiti_seed(true)
        parts.together(function() patina.graffiti_ensure(true) end)
    end
    r.ImGui_PopID(ctx)
end

-- draws the images into the loaded look's theme when they are wanted and not there yet;
-- force: draw them anyway (the wear only: the graffiti has its own button). Returns true
-- when it wrote them
function patina.ensure(force)
    local graffiti = patina.graffiti_ensure()
    return patina.wear_ensure(force) or graffiti
end

function patina.wear_ensure(force)
    if not look.current() or not P.tkPatina then return false end
    patina.load()
    local grade = math.floor(P.tkPatina.value)
    local coffee = P.tkCoffee ~= nil and P.tkCoffee.value > 0
    local o = { grade = grade, seed = patina.seed, coffee = coffee,
                tcp = patina.lib.plate(P.tkTcpPlate and P.tkTcpPlate.value), mcp = patina.lib.plate(P.tkMcpPlate and P.tkMcpPlate.value) }
    if (grade == 0 and not coffee) or not (o.tcp or o.mcp) then return false end
    local zip = parts.zip_path()
    local root = Zip.root(zip)
    if not root then return false end
    local key = string.format("wear 1|%d|%d|%s|%s|%s", grade, patina.seed, o.tcp or "-", o.mcp or "-", coffee and "coffee" or "-")
    -- on a plate with your own finish the wear takes its colour (Materials page)
    o.looks = patina.forge.wear_looks()
    for _, kind in ipairs({ "tcp", "mcp" }) do
        local own = o.looks and o.looks[kind]
        if own then key = key .. string.format("|%s %d %d %d %s", kind, own.wear[1], own.wear[2], own.wear[3], own.style or "metal") end
    end
    local key_name = root .. "/tk_patina.txt"
    if not force and Zip.crc_of(zip, key_name) == Zip.crc32(key) then return false end
    local files = { [key_name] = key }
    for rel, png in pairs(patina.lib.images(o, Zip.crc32)) do files[root .. "/" .. rel] = png end
    local ok, err = Zip.replace(zip, files)
    if not ok then
        state.msg = "Could not write the wear: " .. tostring(err) .. "."
        return false
    end
    parts.reload()
    return true
end

-- the coffee on another track than now: one of the project's, at random
function patina.spill()
    local count = r.CountTracks(0)
    local now = P.tkCoffee and math.floor(P.tkCoffee.value) or 0
    local pick = 1
    if count > 1 then
        repeat pick = math.random(1, count) until pick ~= now
    end
    return pick
end

function parts.picture(path)
    if parts.images[path] == nil then
        local ok, image = pcall(r.ImGui_CreateImage, path)
        if ok and image then r.ImGui_Attach(ctx, image) end
        parts.images[path] = ok and image or false
    end
    return parts.images[path]
end

function parts.image(part, variant)
    local zip = parts.zip_path()
    local accent = parts.chosen.accent or parts.default.accent
    local key = zip .. "|" .. accent .. "|" .. part .. "|" .. variant
    if part == "meter_lying" then key = key .. "|" .. parts.lying_type(variant) end   -- Same follows the standing type
    if parts.images[key] == nil then
        local data = parts.read(zip, accent, part, variant, "preview.png")
        -- ReaImGui reports unusable data in REAPER's error window, pcall or not
        local ok, image = false, nil
        if data and data ~= "" then ok, image = pcall(r.ImGui_CreateImageFromMem, data) end
        if ok and image then r.ImGui_Attach(ctx, image) end
        parts.images[key] = ok and image or false
    end
    return parts.images[key]
end

-- Some parameters hold the look's own panel colours, as their defaults: the backgrounds
-- of the transport, track panels and mixer. They are no settings, and must never follow
-- from another look or a preset, so they always stay at this look's default.
function look.own_colours()
    local changed = false
    for _, n in ipairs(order) do
        if (n:find("BgCol[RGB]$") or n:find("StatusCol[RGB]$")) and P[n].value ~= P[n].def then
            set_param(n, math.floor(P[n].def), true)
            changed = true
        end
    end
    return changed
end

-- for presets and undo: what's chosen now, and bringing it back
function look.save_lines(lines)
    local entry = look.current()
    if entry then lines[#lines + 1] = "look=" .. entry.theme end
    for part, variant in pairs(parts.chosen) do lines[#lines + 1] = "part:" .. part .. "=" .. variant end
    -- the materials on the plates, rails and hardware (Materials page)
    if patina and patina.forge then patina.forge.saved_lines(lines) end
end

-- after a preset or undo has set its parameters: its materials, the plates' images and the
-- wear drawn for them now, in one write (the window used to need reopening for it)
function look.materials_from_saved(text, label)
    parts.together(function()
        patina.forge.from_saved(text, label)
        patina.forge.ensure()
        patina.ensure()
        -- the switches come back after the parts were written (presets, undo), and some pick
        -- other images: the lying lamps Short, Unlit segments. Put right here, in this write and
        -- reload, as the next opening's settle would (it did, with a reload of its own: 2026-12-06)
        if look.current() then
            local zip = parts.zip_path()
            if parts.settle(zip) or Zip.changed(zip) then parts.reload() end
        end
    end)
end

-- with_mood: the colour setting goes along to another look (no caller asks for it since the
-- ready-made looks set their own); a preset, code, ready-made look or undo brings its own colours
function look.apply_saved(text, with_mood)
    local theme = text:match("[\r\n]look=([^\r\n]*)") or look.list[1].theme     -- older ones were all Dark
    local target
    for _, entry in ipairs(look.list) do
        if entry.theme == theme then target = entry end
    end
    local choices, pending = {}, {}
    -- one from 1.0.2 or older with the dot, then a layout: now the fader handle
    local was_dot = text:find("[\r\n]handle=dot") ~= nil
    if was_dot and not text:find("[\r\n]part:mcp_volthumb=") then text = text .. "\npart:mcp_volthumb=dot\n" end
    for part, variant in text:gmatch("[\r\n]part:([%w_]+)=([%w_]+)") do
        if was_dot and part == "mcp_volthumb" and not is_hw_cap(variant) then variant = "dot" end
        if (pending[part] or parts.chosen[part] or parts.default[part]) ~= variant then
            choices[#choices + 1] = { part, variant }
            pending[part] = variant
        end
    end
    -- to another look: its zip gets the parts as it's loaded, so there's nothing to reload
    if target and look.current() ~= target and look.switch(target, true, choices, not with_mood) then return end
    parts.choose_many(choices, true)
end

local HANDLE_PART = "mcp_volthumb"
local HANDLES = { { "cap", "Cap" }, { "classic", "Classic" }, { "classic_accent", "Accent" }, { "slim", "Slim" }, { "ring", "Ring" }, { "dot", "Dot" } }

-- a row of picture buttons; returns the key of the one clicked, if it wasn't on already
-- (image_of: the variant whose picture a key shows, when that is another one)
-- on a choice picked but not applied yet: a small clock in its corner
function parts.wait_badge(x2, y1)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local cx, cy = x2 - 7, y1 + 7
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 8, rgba(UI.warn))
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx, cy - 5, rgba(UI.base), 1.5)
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx + 4, cy, rgba(UI.base), 1.5)
end

function parts.buttons(id, part, choices, current, image_of)
    if parts.GALLERY and parts.GALLERY[part] and #choices > 6 and not parts.text_buttons[part] then
        return parts.gallery(id, part, choices, current, image_of)
    end
    local picked
    local left = r.ImGui_GetCursorPosX(ctx)
    local last_w = 0
    r.ImGui_PushID(ctx, id)
    for i, choice in ipairs(choices) do
        local key, name = choice[1], choice[2]
        if i > 1 then
            r.ImGui_SameLine(ctx, 0, 6)
            -- what doesn't fit goes on a next row, under the first button
            if r.ImGui_GetContentRegionAvail(ctx) < last_w then
                r.ImGui_NewLine(ctx)
                r.ImGui_Dummy(ctx, 0, 2)
                r.ImGui_SetCursorPosX(ctx, left)
            end
        end
        r.ImGui_BeginGroup(ctx)
        local active = key == current
        if active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
        end
        local x = r.ImGui_GetCursorPosX(ctx)
        local image = not parts.text_buttons[part] and parts.image(part, image_of and image_of(key) or key)
        local clicked
        if parts.text_buttons[part] then
            clicked = r.ImGui_Button(ctx, name .. "##" .. key, 0, 30)
        elseif image then
            local w, h = r.ImGui_Image_GetSize(image)
            clicked = r.ImGui_ImageButton(ctx, "##" .. key, image, w, h)
        else
            clicked = r.ImGui_Button(ctx, "?##" .. key, 55, 52)
        end
        if active then r.ImGui_PopStyleColor(ctx) end
        local width = r.ImGui_GetItemRectSize(ctx)
        if active and parts.pending and parts.pending[part] == key then
            local bx2 = r.ImGui_GetItemRectMax(ctx)
            local _, by1 = r.ImGui_GetItemRectMin(ctx)
            parts.wait_badge(bx2, by1)
            if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Picked: waits for Apply, at the bottom of the window.") end
        end
        if not parts.text_buttons[part] then
            r.ImGui_SetCursorPosX(ctx, x + (width - r.ImGui_CalcTextSize(ctx, name)) / 2)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(active and UI.ink or UI.text))
            r.ImGui_Text(ctx, name)
            r.ImGui_PopStyleColor(ctx)
        end
        r.ImGui_EndGroup(ctx)
        last_w = r.ImGui_GetItemRectSize(ctx)
        if clicked and not active then picked = key end
    end
    r.ImGui_PopID(ctx)
    return picked
end

-- The many hardware styles (after 1.0.0): a part with more than six choices shows one line, the
-- chosen picture, its name and family and Change...; Change... opens a gallery of all of them,
-- grouped by family, each with a line about it on hover. Picking works as the buttons did.
parts.CAP_GROUPS = { { "Metal", { "hw", "hw_chrome", "hw_round", "hw_studio", "hw_knurled", "hw_anodised" } },
    { "Moulded", { "hw_long", "hw_wide", "hw_colour", "hw_pro", "hw_sculpted" } },
    { "Natural and special", { "hw_vintage", "hw_ceramic", "hw_walnut", "hw_carbon", "hw_glow" } } }
parts.KNOB_GROUPS = { { "Metal", { "classic", "machined", "fluted" } }, { "Colour and light", { "collet", "ledring" } },
    { "Vintage and wood", { "chicken", "walnut" } } }
parts.KEY_GROUPS = { { "Hardware", { "own", "metal", "round", "backlit" } }, { "Pads and caps", { "silicone", "keycap", "lens" } },
    { "Push buttons", { "push", "push_black" } } }
parts.GALLERY = {
    mcp_volthumb = { title = "Fader cap", groups = parts.CAP_GROUPS },
    tcp_volcap = { title = "Fader cap", groups = parts.CAP_GROUPS, rest = "" },
    gen_thumb = { title = "Slider handles", groups = parts.CAP_GROUPS, rest = "Shapes" },
    tcp_knob = { title = "Knobs", groups = parts.KNOB_GROUPS }, mcp_knob = { title = "Knobs", groups = parts.KNOB_GROUPS },
    trans_knob = { title = "Rate knob", groups = parts.KNOB_GROUPS },
    tcp_keys = { title = "Keys", groups = parts.KEY_GROUPS }, mcp_keys = { title = "Keys", groups = parts.KEY_GROUPS },
}
parts.NEW = { hw_walnut = true, hw_ceramic = true, hw_anodised = true, hw_carbon = true, hw_sculpted = true, hw_pro = true,
    fluted = true, collet = true, ledring = true, walnut = true, silicone = true, keycap = true, lens = true, push = true,
    push_black = true }
parts.INFO = {
    hw = "The console's own cap, brushed metal.", hw_chrome = "Polished chrome, bands of reflection down its length.",
    hw_round = "A metal cylinder lying across the slot.", hw_studio = "Machined aluminium with a finger dish and grip grooves.",
    hw_knurled = "Black anodised, diamond knurling, an accent line.", hw_anodised = "Anodised in your accent colour, a polished chamfer, the line cut to bare metal.",
    hw_long = "Tall and slim, black, ribbed all the way.", hw_wide = "Wide and low, two thumb grips.",
    hw_colour = "Dark, with a top insert in your accent colour.", hw_pro = "A large console's cap: grip ridges, a concave middle, its front showing.",
    hw_sculpted = "Waisted soft-touch rubber, two finger rests, an accent line.", hw_vintage = "Ivory, as on old broadcast desks.",
    hw_ceramic = "Glossy white with a deep finger dish.", hw_walnut = "Oiled walnut with a brass inlay line; goes with the Walnut knob.",
    hw_carbon = "Carbon fibre weave under a clear coat.", hw_glow = "Smoked acrylic, a light inside in your accent colour.",
    classic = "The plate's own knob.", machined = "Machined aluminium, a turned top and a knurled skirt.",
    fluted = "Black phenolic with flutes round its side and an aluminium insert.", collet = "A glossy cap in your accent colour on a knurled grey body.",
    ledring = "A rubber knob in a ring of LEDs that light to the value (pan and width from the middle).",
    chicken = "A chicken-head pointer in ivory, as on old tube gear.", walnut = "Turned walnut with a brass disc and dot; goes with the Walnut cap.",
    own = "The hardware's own keys.", metal = "Brushed metal with a small LED.", round = "A domed button in a lit ring.",
    backlit = "A frosted pad lit from inside.", silicone = "A soft translucent rubber pad that glows from inside.",
    keycap = "A sculpted keyboard keycap; its legend and a light bar shine through.", lens = "A glass lens in a brushed bezel.",
    push = "An illuminated push button in a housing; the whole ivory face lights.",
    push_black = "An illuminated push button with a black face; only the letters light.",
}

function parts.gallery_family(G, key)
    for _, grp in ipairs(G.groups) do
        for _, k in ipairs(grp[2]) do if k == key then return grp[1] end end
    end
    return G.rest
end

function parts.gallery(id, part, choices, current, image_of)
    local G = parts.GALLERY[part]
    local picked
    local name_of = {}
    for _, c in ipairs(choices) do name_of[c[1]] = c[2] end
    r.ImGui_PushID(ctx, id)
    -- the line: the chosen one, its name and family, Change...
    local img = parts.image(part, image_of and image_of(current) or current)
    if img then
        local w, h = r.ImGui_Image_GetSize(img)
        r.ImGui_Image(ctx, img, w, h)
    else
        r.ImGui_Dummy(ctx, 55, 44)
    end
    if parts.pending and parts.pending[part] == current then
        local bx2 = r.ImGui_GetItemRectMax(ctx)
        local _, by1 = r.ImGui_GetItemRectMin(ctx)
        parts.wait_badge(bx2, by1)
    end
    r.ImGui_SameLine(ctx, 0, 10)
    r.ImGui_BeginGroup(ctx)
    r.ImGui_Text(ctx, name_of[current] or current)
    local fam = parts.gallery_family(G, current)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
    r.ImGui_Text(ctx, ((fam and fam ~= "") and (fam .. "  -  ") or "") .. #choices .. " to choose from")
    r.ImGui_PopStyleColor(ctx)
    if r.ImGui_SmallButton(ctx, "Change...") then r.ImGui_OpenPopup(ctx, "gallery") end
    r.ImGui_EndGroup(ctx)
    if r.ImGui_BeginPopup(ctx, "gallery") then
        r.ImGui_Text(ctx, G.title)
        r.ImGui_SameLine(ctx, 0, 14)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
        r.ImGui_Text(ctx, "Click one to pick it. Hover for a line about it.")
        r.ImGui_PopStyleColor(ctx)
        -- the groups, and what no group has (Same as..., the plain shapes) first
        local seen, rest = {}, {}
        for _, grp in ipairs(G.groups) do for _, k in ipairs(grp[2]) do seen[k] = true end end
        for _, c in ipairs(choices) do if not seen[c[1]] then rest[#rest + 1] = c[1] end end
        local list = {}
        if #rest > 0 then list[#list + 1] = { G.rest or "", rest } end
        for _, grp in ipairs(G.groups) do list[#list + 1] = grp end
        local TILE, PER_ROW = 104, 6
        local dl = r.ImGui_GetWindowDrawList(ctx)
        for gi, grp in ipairs(list) do
            local n = 0
            for _, key in ipairs(grp[2]) do
                if name_of[key] then
                    if n == 0 then
                        r.ImGui_Dummy(ctx, 0, gi == 1 and 2 or 6)
                        if grp[1] ~= "" then
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
                            r.ImGui_Text(ctx, grp[1]:upper())
                            r.ImGui_PopStyleColor(ctx)
                            r.ImGui_Separator(ctx)
                        end
                    elseif n % PER_ROW ~= 0 then
                        r.ImGui_SameLine(ctx, 0, 6)
                    end
                    n = n + 1
                    local active = key == current
                    r.ImGui_BeginGroup(ctx)
                    local x = r.ImGui_GetCursorPosX(ctx)
                    if active then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55))) end
                    local im = parts.image(part, image_of and image_of(key) or key)
                    local clicked
                    if im then
                        local w, h = r.ImGui_Image_GetSize(im)
                        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), math.max(2, (TILE - w) / 2), 6)
                        clicked = r.ImGui_ImageButton(ctx, "##" .. key, im, w, h)
                        r.ImGui_PopStyleVar(ctx)
                    else
                        clicked = r.ImGui_Button(ctx, "?##" .. key, TILE, 56)
                    end
                    if active then r.ImGui_PopStyleColor(ctx) end
                    local hovered = r.ImGui_IsItemHovered(ctx)
                    local bx1, by1 = r.ImGui_GetItemRectMin(ctx)
                    local bx2 = r.ImGui_GetItemRectMax(ctx)
                    local bw = bx2 - bx1
                    if parts.NEW[key] then
                        r.ImGui_DrawList_AddRectFilled(dl, bx2 - 30, by1 + 3, bx2 - 3, by1 + 16, rgba(UI.accent), 4)
                        r.ImGui_DrawList_AddText(dl, bx2 - 27, by1 + 2, rgba(UI.base), "new")
                    end
                    local name = name_of[key]
                    r.ImGui_SetCursorPosX(ctx, x + math.max(0, (bw - r.ImGui_CalcTextSize(ctx, name)) / 2))
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(active and UI.ink or UI.text))
                    r.ImGui_Text(ctx, name)
                    r.ImGui_PopStyleColor(ctx)
                    r.ImGui_EndGroup(ctx)
                    if hovered and parts.INFO[key] then r.ImGui_SetTooltip(ctx, name .. ": " .. parts.INFO[key]) end
                    if clicked and not active then
                        picked = key
                        r.ImGui_CloseCurrentPopup(ctx)
                    end
                end
            end
        end
        r.ImGui_EndPopup(ctx)
    end
    r.ImGui_PopID(ctx)
    return picked
end

-- a text choice with many names (Hardware keys): one dropdown instead of rows of buttons
function parts.combo_choice(item, id, p, names)
    r.ImGui_PushID(ctx, id)
    local cur = math.floor(p.value)
    r.ImGui_SetNextItemWidth(ctx, 220)
    if r.ImGui_BeginCombo(ctx, "##combo", item.choices[cur + 1] or "?") then
        for i, name in ipairs(item.choices) do
            if r.ImGui_Selectable(ctx, name .. "##" .. i, cur == i - 1) and cur ~= i - 1 then
                for _, n in ipairs(names) do set_param(n, i - 1, true) end
                r.ThemeLayout_RefreshAll()
                parts.together(function() if item.after then item.after(i - 1) end end)
            end
        end
        r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopID(ctx)
end

local function draw_handle(item, id)
    if not look.current() then return end
    row_label(item.label)
    local picked = parts.buttons(id, HANDLE_PART, HANDLES, parts.chosen[HANDLE_PART] or parts.default[HANDLE_PART])
    if picked then parts.choose(HANDLE_PART, picked) end
end

local METERS = { { "segment", "Segment" }, { "colour", "Colour" }, { "led", "LED" }, { "solid", "Solid" }, { "mono", "Mono" }, { "heat", "Heat" } }
local LYING = { { "same", "Same" }, { "lamps", "Lamps" } }
local WITH_SEGMENTS = { segment = true, colour = true, led = true }

-- a type with segments and its size are one folder: led, led_m, led_l
local function draw_meter(item, id)
    if not look.current() then return end       -- only a look has parts to choose from
    row_label(item.label)
    local current = parts.chosen.meter or parts.default.meter
    local kind, size = current:match("^(%a+)(.*)$")
    local lying = parts.chosen.meter_lying or parts.default.meter_lying
    -- a new standing type: a lying meter that is the same follows it
    local function choose(standing)
        local list = { { "meter", standing } }
        if lying == "same" then list[2] = { "meter_lying", "same" } end
        parts.choose_many(list)
    end
    local picked = parts.buttons(id, "meter", METERS, kind)
    if picked then choose(picked .. (WITH_SEGMENTS[picked] and size or "")) end
    if WITH_SEGMENTS[kind] then
        r.ImGui_Dummy(ctx, 0, 2)
        row_label("Segments")
        local sizes = { { kind, "Fine" }, { kind .. "_m", "Medium" }, { kind .. "_l", "Large" } }
        picked = parts.buttons(id .. "_size", "meter", sizes, current)
        if picked then choose(picked) end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    row_label("Lying")
    picked = parts.buttons(id .. "_lying", "meter_lying", LYING, lying)
    if picked then
        -- the layout can't see an image: it learns from this whether the lamps are lying (no
        -- longer used by the layout, which gives the lamps a short strip of their own)
        if P.tkPlLamps then set_param("tkPlLamps", picked == "lamps" and 1 or 0, true) end
        parts.choose("meter_lying", picked)
    end
    hint_text("The meter lying in the track panel's plate (Plate and Meter in the plate, Track panel page): the same type as standing, or round lamps as on old hi-fi gear.")
end

-- TK Native Helper does this on Windows; without it, say what's missing
local function draw_menubar(item, id)
    if not IS_WINDOWS then return end
    row_label(item.label)
    if r.TK_SetMainMenuVisible then
        local on = r.TK_IsMainMenuVisible()
        if toggle(id, on) then
            if not r.TK_SetMainMenuVisible(not on) then state.msg = "Could not change the menu bar." end
        end
    else
        hint_text("Hiding it needs TK Native Helper 1.1.0 or newer (install it with ReaPack, then restart REAPER).")
    end
end

local function draw_layout_choice(item, id)
    row_label(item.label)
    r.ImGui_PushID(ctx, id)
    for i, lay in ipairs(state.layouts_of(PAGES[state.page])) do
        if i > 1 then r.ImGui_SameLine(ctx, 0, 2) end
        local active = tcp_layout == lay
        if active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        end
        local clicked = r.ImGui_Button(ctx, lay, 46, 0)
        if active then r.ImGui_PopStyleColor(ctx, 2) end
        if clicked then tcp_layout = lay end
    end
    r.ImGui_PopID(ctx)
end

-- a height for the selected tracks; a theme can't set one itself. A divider also
-- gets the layout chosen above. TK_Theme_Make_Divider.lua does the same from an action.
local track_height = tonumber(r.GetExtState(SCRIPT, "track_height")) or 40
local track_lock = r.GetExtState(SCRIPT, "track_lock") ~= "0"

local function apply_to_tracks(tracks, layout, undo_name)
    local count = #tracks
    if count == 0 then
        state.msg = undo_name and "No tracks on this layout." or "Select one or more tracks first."
        return
    end
    r.Undo_BeginBlock()
    for _, track in ipairs(tracks) do
        if layout then r.GetSetMediaTrackInfo_String(track, "P_TCP_LAYOUT", layout, true) end
        -- a locked height has to be released first; REAPER wants the height set before locking
        r.SetMediaTrackInfo_Value(track, "B_HEIGHTLOCK", 0)
        r.SetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE", track_height)
        r.SetMediaTrackInfo_Value(track, "B_HEIGHTLOCK", track_lock and 1 or 0)
    end
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock(undo_name or (layout and "TK Theme: make dividers") or "TK Theme: set track height", -1)
    state.msg = count .. (count == 1 and " track" or " tracks") .. " changed."
end

-- Layouts from another theme (forum, 2026-12-01: after iLogic the tracks still asked for its
-- layouts): a track (track panel or mixer, the master too) on a layout name this theme doesn't
-- have. Only the tracks, never REAPER's default layouts (Options > Layouts, kept in reaper.ini
-- for every theme): measured 2026-12-01, a name another theme doesn't know does no harm there
-- (it shows its own default) and the theme that has it gets it back when you return to it, so
-- clearing it would only cost a theme-switcher their setting. TK Theme's own names stay.
-- the layout names the loaded theme has: read from its rtconfig.txt (Layout "A" ...), as
-- REAPER's ThemeLayout_GetLayout lists none (measured 2026-12-01: 0 for TK Theme and nvk alike).
-- One set for every section; kept per rtconfig checksum
function state.theme_layout_names()
    local zip = parts.zip_path()
    local root = zip and Zip.root(zip)
    local crc = root and Zip.crc_of(zip, root .. "/rtconfig.txt")
    if not crc then return nil end
    if state.layout_names_crc ~= crc then
        local data, method = Zip.read_entry(zip, root .. "/rtconfig.txt")
        local text = data and patina.forge.unzip(data, method)
        if not text then return nil end
        local names = {}
        for name in ("\n" .. text):gmatch('\n%s*Layout%s+"([^"]+)"') do names[name] = true end
        state.layout_names, state.layout_names_crc = names, crc
    end
    return state.layout_names
end

-- (apply, only): the tracks of project only (or every open project) on such a layout, and with
-- apply each back to the theme's own (""). Returns the tracks and the names found
function state.foreign_layouts(apply, only)
    -- (no layout file to read, or one without layouts: nothing can be told apart, nothing counts)
    local known = state.theme_layout_names()
    if not known or next(known) == nil then return 0, {} end
    local tracks, found = 0, {}
    local p = 0
    while true do
        local project = only or r.EnumProjects(p)
        if not project then break end
        local list = { r.GetMasterTrack(project) }
        for i = 0, r.CountTracks(project) - 1 do list[#list + 1] = r.GetTrack(project, i) end
        for _, track in ipairs(list) do
            local hit = false
            for _, key in ipairs({ "P_TCP_LAYOUT", "P_MCP_LAYOUT" }) do
                local _, name = r.GetSetMediaTrackInfo_String(track, key, "", false)
                if name and name ~= "" and not known[name] then
                    found[name] = true
                    hit = true
                    if apply then r.GetSetMediaTrackInfo_String(track, key, "", true) end
                end
            end
            if hit then tracks = tracks + 1 end
        end
        if only then break end
        p = p + 1
    end
    return tracks, found
end

-- the button (Track panel page) and the notice: every open project. Returns the message to show
function state.reset_foreign_layouts()
    if not look.current() then return "Load one of TK Theme's looks first." end
    r.Undo_BeginBlock()
    local tracks = state.foreign_layouts(true)
    r.Undo_EndBlock("TK Theme: tracks on another theme's layouts back to TK Theme's", -1)
    state.layout_notice = nil
    if tracks == 0 then return "No tracks on layouts of another theme: all are TK Theme's." end
    r.ThemeLayout_RefreshAll()
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    return string.format("Back to TK Theme's layouts: %d %s.", tracks, tracks == 1 and "track" or "tracks")
end

-- "Not now" is kept per project and per set of names (Data/TK Theme/layouts_later.txt): the
-- same project asks again only when other foreign names come in. Written nowhere in the project
-- itself, so the project isn't marked as changed
state.layouts_later_file = r.GetResourcePath() .. "/Data/TK Theme/layouts_later.txt"

function state.layout_key(found)
    local _, path = r.EnumProjects(-1)
    local names = {}
    for name in pairs(found) do names[#names + 1] = name end
    table.sort(names)
    return ((path ~= nil and path ~= "") and path or "(unsaved project)") .. "\t" .. table.concat(names, "|")
end

-- at opening, and when another project comes up while the window is open: a notice when this
-- project has tracks on layouts of another theme, unless put off for these
function state.check_layouts()
    state.layout_proj = r.EnumProjects(-1)
    state.layout_notice = nil
    if not look.current() then return end
    if state.undot_tracks(state.layout_proj) > 0 then
        r.ThemeLayout_RefreshAll()
        r.TrackList_AdjustWindows(false)
    end
    local tracks, found = state.foreign_layouts(false, state.layout_proj)
    if tracks == 0 then return end
    local key = state.layout_key(found)
    for line in ((read_all(state.layouts_later_file) or "") .. "\n"):gmatch("([^\n]*)\n") do
        if line == key then return end
    end
    state.layout_notice = { tracks = tracks, key = key }
end

function state.draw_layout_notice()
    local n = state.layout_notice
    if not n then return end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.warn))
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, n.tracks .. (n.tracks == 1 and " track in this project is" or " tracks in this project are") .. " on a layout of another theme.")
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Back to TK Theme's layouts##notice") then state.msg = state.reset_foreign_layouts() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Not now##layouts") then
        r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
        local f = io.open(state.layouts_later_file, "ab")
        if f then f:write(n.key, "\n") f:close() end
        state.layout_notice = nil
    end
end

local function selected_tracks()
    local tracks = {}
    for i = 0, r.CountSelectedTracks(0) - 1 do tracks[#tracks + 1] = r.GetSelectedTrack(0, i) end
    return tracks
end

-- a track on the default layout has no name stored, and that's layout A
local function tracks_on_layout(lay)
    local tracks = {}
    for i = 0, r.CountTracks(0) - 1 do
        local track = r.GetTrack(0, i)
        local _, name = r.GetSetMediaTrackInfo_String(track, "P_TCP_LAYOUT", "", false)
        if name == lay or name:match("_" .. lay .. "$") or (name == "" and lay == "A") then
            tracks[#tracks + 1] = track
        end
    end
    return tracks
end

local function draw_selected_tracks(id)
    row_label("Height")
    r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
    r.ImGui_PushID(ctx, id)
    local changed, v = r.ImGui_SliderInt(ctx, "##height", track_height, 20, 400)
    r.ImGui_PopID(ctx)
    if changed then
        track_height = v
        r.SetExtState(SCRIPT, "track_height", tostring(v), true)
    end
    row_label("Lock height")
    if toggle(id .. "_lock", track_lock) then
        track_lock = not track_lock
        r.SetExtState(SCRIPT, "track_lock", track_lock and "1" or "0", true)
    end
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    if r.ImGui_Button(ctx, "Set height##" .. id) then apply_to_tracks(selected_tracks()) end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Set height on layout " .. tcp_layout .. "##" .. id) then
        apply_to_tracks(tracks_on_layout(tcp_layout), nil, "TK Theme: set height on layout " .. tcp_layout)
    end
    r.ImGui_SameLine(ctx)
    local no_name_only = not lay_value("tkNameOnly")
    if no_name_only then r.ImGui_BeginDisabled(ctx, true) end
    if r.ImGui_Button(ctx, "Make divider on layout " .. tcp_layout .. "##" .. id) then
        apply_to_tracks(selected_tracks(), tcp_layout)
    end
    if no_name_only then r.ImGui_EndDisabled(ctx) end
end

-- Plate logo: Own name. Two lines (the small one may stay empty), icons that go into the
-- name as [star] and the like, the plate as it will look, and Apply, which writes it
local function draw_plate_name(item, id)
    if not look.current() then return end
    plate_name.load()
    r.ImGui_PushID(ctx, id)
    row_label("Top line")
    r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
    local ch1, v1 = r.ImGui_InputText(ctx, "##top", plate_name.top)
    if ch1 then plate_name.top = v1:sub(1, 40) end
    row_label("Name")
    r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
    local ch2, v2 = r.ImGui_InputText(ctx, "##name", plate_name.name)
    if ch2 then plate_name.name = v2:sub(1, 60) end
    row_label("Icons")
    for i, icon in ipairs(Plate.ICONS) do
        if i > 1 and (i - 1) % 5 ~= 0 then r.ImGui_SameLine(ctx, 0, 2) elseif i > 1 then r.ImGui_SetCursorPosX(ctx, LABEL_W) end
        if r.ImGui_Button(ctx, icon .. "##icon", 54, 0) then plate_name.name = plate_name.name .. "[" .. icon .. "]" end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Adds [" .. icon .. "] to the name.") end
    end
    row_label("Preview")
    local img, silver = plate_name.preview()
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local pw, ph = Plate.W * 2 + 16, Plate.H * 2 + 12
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + pw, y + ph, rgba(silver and 0x9EA1A5 or 0x2C2E31), 4)
    if img then
        r.ImGui_SetCursorScreenPos(ctx, x + 8, y + 6)
        r.ImGui_Image(ctx, img, Plate.W * 2, Plate.H * 2)
    else
        r.ImGui_Dummy(ctx, pw, ph)
        r.ImGui_Text(ctx, "plate_font.bin is missing: update TK Theme.")
    end
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    if r.ImGui_Button(ctx, "Put on the plate##plate") then
        plate_name.save()
        plate_name.ensure(true)
    end
    r.ImGui_PopID(ctx)
    hint_text("Long lines get smaller to fit the plate. Icons: [star], [heart], [note] and the rest, typed or with the buttons.")
end

-- Wear: other scratches, from a new seed
function patina.draw_rescratch(item, id)
    if not look.current() then return end
    r.ImGui_PushID(ctx, id)
    row_label(item.label)
    if r.ImGui_Button(ctx, "New scratches") then
        patina.new_seed()
        patina.ensure(true)
    end
    r.ImGui_PopID(ctx)
end

-- a fly on one track's plate (0.9.98): on a track at random, somewhere on it, turned any
-- way; again elsewhere, or shooed off. Its turn is the part fly (v0..v7)
function patina.draw_fly(item, id)
    local p = P.tkFly
    if not p or not look.current() then return end
    r.ImGui_PushID(ctx, id)
    row_label(item.label)
    local on = math.floor(p.value)
    local function land(v)
        set_param("tkFly", v, true)
        if v > 0 then
            set_param("tkFlyPX", math.random(4, 96), true)
            set_param("tkFlyPY", math.random(8, 92), true)
            parts.choose("fly", "v" .. math.random(0, 7), true)
        end
        r.ThemeLayout_RefreshAll()
    end
    local function elsewhere()
        local count = r.CountTracks(0)
        local pick = 1
        if count > 1 then
            repeat pick = math.random(1, count) until pick ~= on
        end
        return pick
    end
    if on == 0 then
        if r.ImGui_Button(ctx, "Let one in") then land(elsewhere()) end
    else
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_Text(ctx, "On track " .. on)
        r.ImGui_SameLine(ctx, 0, 8)
        if r.ImGui_Button(ctx, "Fly off") then land(elsewhere()) end
        r.ImGui_SameLine(ctx, 0, 2)
        if r.ImGui_Button(ctx, "Shoo") then land(0) end
    end
    r.ImGui_PopID(ctx)
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    hint_text("A house fly on one track's plate, somewhere at random; in the mixer too.")
end

-- a coffee ring on one track's plate: spilt on a track at random, again, or wiped off
function patina.draw_coffee(item, id)
    local p = P.tkCoffee
    if not p or not look.current() then return end
    r.ImGui_PushID(ctx, id)
    row_label(item.label)
    local on = math.floor(p.value)
    local function set(v)
        set_param("tkCoffee", v, true)
        r.ThemeLayout_RefreshAll()
        if v > 0 then patina.ensure() end
    end
    if on == 0 then
        if r.ImGui_Button(ctx, "Spill") then set(patina.spill()) end
    else
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_Text(ctx, "On track " .. on)
        r.ImGui_SameLine(ctx, 0, 8)
        if r.ImGui_Button(ctx, "Spill again") then set(patina.spill()) end
        r.ImGui_SameLine(ctx, 0, 2)
        if r.ImGui_Button(ctx, "Wipe off") then set(0) end
    end
    r.ImGui_PopID(ctx)
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    hint_text("A dried mug ring on one track's plate, picked at random; in the mixer too.")
end

local function draw_setting(item, id)
    state.mark_item = state.changed(item) and item or nil
    state.row_y = select(2, r.ImGui_GetCursorScreenPos(ctx))
    reload_mark = item.kind == "part" or item.kind == "tcpcap" or item.kind == "genthumb" or item.kind == "meter" or item.kind == "handle" or item.kind == "plate" or (item.kind == "choice" and item.part ~= nil)
    if item.kind == "layout" then
        draw_layout_choice(item, id)
    elseif item.kind == "tracks" then
        draw_selected_tracks(id)
    elseif item.kind == "menubar" then
        draw_menubar(item, id)
        if not r.TK_SetMainMenuVisible then return end
    elseif item.kind == "handle" then
        draw_handle(item, id)
    elseif item.kind == "timefont" then
        state.draw_timefont(item, id)
    elseif item.kind == "meter" then
        draw_meter(item, id)
    elseif item.kind == "platename" then
        draw_plate_name(item, id)
    elseif item.kind == "rescratch" then
        patina.draw_rescratch(item, id)
    elseif item.kind == "master_place" then
        state.mastermix.draw(id)
    elseif item.kind == "see" then
        row_label(item.label)
        r.ImGui_PushID(ctx, id)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), rgba(UI.raised))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.accent))
        local where = item.page .. (item.card and item.card ~= item.page and ("  >  " .. item.card) or "")
        if r.ImGui_Button(ctx, item.text .. "    " .. where .. "  \u{2192}") then
            state.go_to(item.page, item.card)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        r.ImGui_PopID(ctx)
    elseif item.kind == "foreign_layouts" then
        row_label(item.label)
        r.ImGui_PushID(ctx, id)
        if r.ImGui_Button(ctx, "Back to TK Theme's layouts") then state.msg = state.reset_foreign_layouts() end
        r.ImGui_PopID(ctx)
    elseif item.kind == "see_materials" then
        row_label(item.label)
        r.ImGui_PushID(ctx, id)
        if r.ImGui_Button(ctx, "Wear, coffee ring, graffiti: Materials page") then
            for i, pg in ipairs(PAGES) do
                if pg.draw == "materials" then state.page, state.confirm, state.msg = i, nil, nil end
            end
        end
        r.ImGui_PopID(ctx)
    elseif item.kind == "regraffiti" then
        patina.draw_regraffiti(item, id)
    elseif item.kind == "coffee" then
        patina.draw_coffee(item, id)
    elseif item.kind == "fly" then
        patina.draw_fly(item, id)
    elseif item.kind == "plate" then
        patina.draw_plate(item, id)
    elseif item.kind == "plate_material" then
        patina.draw_plate_material(item, id)
    elseif item.kind == "choice" then
        local names = expand(item.param, item.layouts)
        local p = P[names[1]]
        if not p then return end
        row_label(item.label)
        if item.combo then
            parts.combo_choice(item, id, p, names)
        else
        r.ImGui_PushID(ctx, id)
        local extra = item.extra and P[item.extra]
        local extra_on = extra and math.floor(extra.value) == 1
        -- one width for every button of the row, wide enough for its longest name (at least
        -- 66); a row too wide for the window goes over evenly filled lines under each other
        local bw = 66
        for _, name in ipairs(item.choices) do
            local tw = r.ImGui_CalcTextSize(ctx, name)
            if tw + 16 > bw then bw = math.ceil(tw + 16) end
        end
        -- a choice of where something goes: a drawn picture over its name (TK_Theme_Pics.lua)
        local pic = item.pic and state.pics.has(item.pic) and item.pic
        if pic then bw = math.max(bw, state.pics.WIDTH) end
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        local per_row = #item.choices
        if per_row * (bw + 2) - 2 > avail then
            local rows = math.ceil(per_row * (bw + 2) / math.max(bw + 2, avail + 2))
            per_row = math.max(1, math.ceil(#item.choices / rows))
        end
        for i, name in ipairs(item.choices) do
            if i > 1 then
                if (i - 1) % per_row == 0 then r.ImGui_SetCursorPosX(ctx, LABEL_W) else r.ImGui_SameLine(ctx, 0, 2) end
            end
            local is_extra = extra and i == #item.choices
            local active
            if is_extra then active = extra_on
            else active = math.floor(p.value) == i - 1 and not extra_on end
            if active then
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
            end
            local grey = item.grey_choice and item.grey_choice(i)
            if grey then r.ImGui_BeginDisabled(ctx, true) end
            local clicked
            if pic then clicked = state.pics.button(pic, name, i, bw, active, item)
            else clicked = r.ImGui_Button(ctx, name, bw, 0) end
            if grey then r.ImGui_EndDisabled(ctx) end
            if active then r.ImGui_PopStyleColor(ctx, 2) end
            if clicked and not active then
                for _, n in ipairs(names) do set_param(n, is_extra and 0 or i - 1, true) end
                if extra then set_param(item.extra, is_extra and 1 or 0, true) end
                r.ThemeLayout_RefreshAll()
                -- what follows (the wear for this plate, the part that goes with the choice)
                -- goes into the theme in one write and one reload
                parts.together(function()
                    if item.after then item.after(i - 1) end
                    -- a choice that also needs images: the part that goes with it
                    if item.part and item.parts[i] and look.current() then
                        local list = { { item.part, item.parts[i] } }
                        if item.mixer_plate then
                            for _, more in ipairs(parts.mixer_plate_handles(is_extra and 1 or i)) do list[#list + 1] = more end
                        end
                        if extra then
                            -- Basic's buttons and lists: on with a Basic track panel, or a Basic mixer
                            -- beside a track panel without a plate; off goes first, on last
                            local want = parts.basic_want()
                            if want == "off" then table.insert(list, 1, { "basic", "off" }) else list[#list + 1] = { "basic", want } end
                        end
                        parts.choose_many(list)
                    end
                end)
            end
        end
        r.ImGui_PopID(ctx)
        end
    elseif item.kind == "part" then
        if not look.current() then return end
        row_label(item.label)
        local picked = parts.buttons(id, item.part, item.choices, parts.chosen[item.part] or parts.default[item.part])
        if picked then parts.choose(item.part, picked) end
    elseif item.kind == "tcpcap" then
        -- the track panel's fader cap (global tkTcpCap): Same as mixer, then the ten caps, as
        -- pictures of the lying caps; Same as mixer shows the mixer's
        if not look.current() or not P.tkTcpCap then return end
        row_label(item.label)
        local choices = { { "same", "Same as mixer" } }
        for i, key in ipairs(state.TCP_CAPS) do choices[#choices + 1] = { key, state.TCP_CAP_NAMES[i] } end
        local now = state.TCP_CAPS[math.floor(P.tkTcpCap.value)] or "same"
        local picked = parts.buttons(id, "tcp_volcap", choices, now,
            function(key) return key == "same" and parts.volcap_mixer() or key end)
        if picked then
            local v = 0
            for i, key in ipairs(state.TCP_CAPS) do if key == picked then v = i end end
            set_param("tkTcpCap", v, true)
            r.ThemeLayout_RefreshAll()
            state.volcap_sync()
        end
    elseif item.kind == "genthumb" then
        -- the handles in REAPER's own windows (global tkGenThumb): Same as track panel, then the
        -- sixteen; Same as track panel shows what that is now
        if not look.current() or not P.tkGenThumb then return end
        row_label(item.label)
        local choices = { { "same", "Same as track panel" } }
        for i, key in ipairs(state.GEN_THUMBS) do choices[#choices + 1] = { key, state.GEN_THUMB_NAMES[i] } end
        local now = state.GEN_THUMBS[math.floor(P.tkGenThumb.value)] or "same"
        local picked = parts.buttons(id, "gen_thumb", choices, now,
            function(key) return key == "same" and parts.gen_follow() or key end)
        if picked then
            local v = 0
            for i, key in ipairs(state.GEN_THUMBS) do if key == picked then v = i end end
            set_param("tkGenThumb", v, true)
            r.ThemeLayout_RefreshAll()
            state.gen_sync()
        end
    elseif item.kind == "button" then
        draw_button_row(item, id)
    elseif item.kind == "place" then
        if P[item.param] then draw_place(item, id) end
    elseif item.kind == "startup" then
        row_label(item.label)
        if toggle(id, startup.on) then set_startup(not startup.on) end
    else
        local names = expand(item.param, item.layouts, item.also)
        local p = P[names[1]]
        if not p then return end
        row_label(item.label)
        if item.kind == "toggle" then
            local on = p.value ~= 0
            if item.invert then on = not on end
            if toggle(id, on) then
                local v = (on == not item.invert) and 0 or 1
                for _, n in ipairs(names) do set_param(n, v, true) end
                r.ThemeLayout_RefreshAll()
                if item.after then item.after(v ~= 0) end
            end
        else
            r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
            r.ImGui_PushID(ctx, id)
            local changed, v = r.ImGui_SliderInt(ctx, "##value", math.floor(p.value), math.floor(p.min), math.floor(p.max))
            local done = r.ImGui_IsItemDeactivatedAfterEdit(ctx)
            local reset = r.ImGui_IsItemClicked(ctx, 1)
            r.ImGui_PopID(ctx)
            if reset then
                changed, done, v = true, true, math.floor(p.def)
            end
            if changed or done then
                for _, n in ipairs(names) do set_param(n, v, done) end
                r.ThemeLayout_RefreshAll()
            end
        end
    end
    if item.hint and not state.hints_off then
        r.ImGui_SetCursorPosX(ctx, LABEL_W)
        hint_text(item.hint)
    elseif item.hint then
        -- explanations off (the i key in the title row): it shows when you point at the setting
        local wx = r.ImGui_GetWindowPos(ctx)
        local ww = r.ImGui_GetWindowSize(ctx)
        local _, y2 = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_IsWindowHovered(ctx) and not r.ImGui_IsAnyItemActive(ctx)
            and r.ImGui_IsMouseHoveringRect(ctx, wx, state.row_y, wx + ww, y2) then
            r.ImGui_BeginTooltip(ctx)
            r.ImGui_PushTextWrapPos(ctx, 380)
            r.ImGui_Text(ctx, item.hint)
            r.ImGui_PopTextWrapPos(ctx)
            r.ImGui_EndTooltip(ctx)
        end
    end
end

local CHILD_FLAGS = (r.ImGui_ChildFlags_AutoResizeY and r.ImGui_ChildFlags_AutoResizeY() or 0)
    | (r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0)

local function begin_card(title, id)
    reload_mark = false
    local flash = state.flash and state.flash.card == title and state.flash
    if flash and flash.scroll then
        r.ImGui_SetScrollHereY(ctx, 0)
        flash.scroll = nil
    end
    if not r.ImGui_BeginChild(ctx, "##card" .. id, 0, 0, CHILD_FLAGS) then return false end
    if flash then
        local age = r.time_precise() - flash.t
        if age > 1.6 then
            state.flash = nil
        else
            local x, y = r.ImGui_GetWindowPos(ctx)
            local w, h = r.ImGui_GetWindowSize(ctx)
            local a = math.floor(255 * math.min(1, (1.6 - age) / 0.6))
            r.ImGui_DrawList_AddRect(r.ImGui_GetWindowDrawList(ctx), x + 1, y + 1, x + w - 1, y + h - 1, rgba(UI.accent, a), 6, 0, 2)
        end
    end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
    r.ImGui_Text(ctx, title)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_Dummy(ctx, 0, 2)
    return true
end

local function page_params(page)
    local out = {}
    for _, card in ipairs(page.cards or {}) do
        for _, item in ipairs(card[2]) do
            if item.param then
                for _, n in ipairs(expand(item.param, item.layouts, item.also)) do out[#out + 1] = n end
            end
        end
    end
    return out
end

-- a second click within the same page confirms; returns true on that click
local function confirm_button(id, label, sure)
    local armed = state.confirm == id
    if r.ImGui_Button(ctx, (armed and sure or label) .. "##" .. id) then
        if armed then
            state.confirm = nil
            return true
        end
        state.confirm = id
    end
    return false
end

-- ---------------------------------------------------------------- changed, and why grey

-- a setting not at the theme's default: its parameters (this layout's, on a per-layout page)
-- or its part
function state.changed(item)
    local part = item.part
    if part and parts.default[part] ~= nil and (parts.chosen[part] or parts.default[part]) ~= parts.default[part] then
        return true
    end
    if item.param then
        for _, n in ipairs(expand(item.param, item.layouts, item.also)) do
            local p = P[n]
            if p and math.floor(p.value + 0.5) ~= math.floor(p.def + 0.5) then return true end
        end
    end
    local e = item.extra and P[item.extra]
    if e and math.floor(e.value + 0.5) ~= math.floor(e.def + 0.5) then return true end
    return false
end

-- a dot in the accent colour after a changed setting's label; a click sets its parameters back
function state.draw_changed_dot(item, after_reload)
    local _, y1 = r.ImGui_GetItemRectMin(ctx)
    local x2, y2 = r.ImGui_GetItemRectMax(ctx)
    local cx, cy = x2 + (after_reload and 24 or 9), (y1 + y2) / 2
    r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), cx, cy, 3, rgba(UI.accent))
    if r.ImGui_IsMouseHoveringRect(ctx, cx - 6, cy - 6, cx + 6, cy + 6) then
        local params = item.param and not item.part and item.kind ~= "plate"
        r.ImGui_SetTooltip(ctx, params and "Changed. Click: back to the theme's default."
            or "Changed: not the theme's default.")
        if params and r.ImGui_IsMouseClicked(ctx, 0) then
            for _, n in ipairs(expand(item.param, item.layouts, item.also)) do
                if P[n] then set_param(n, math.floor(P[n].def + 0.5), true) end
            end
            if item.after then item.after() end
            r.ThemeLayout_RefreshAll()
        end
    end
end

-- to a page, the tab that holds the card, and the card itself (scrolled to, lit a moment)
function state.go_to(title, card)
    for i, pg in ipairs(PAGES) do
        if pg.title == title then
            state.page, state.confirm, state.msg = i, nil, nil
            state.search.clear()
            if card then
                state.tab_want = card
                state.flash = { card = card, t = r.time_precise(), scroll = true }
            end
        end
    end
end

-- under a grey setting: why, and a key to the page that switches it on
function state.draw_why(item, id)
    local why = item.why
    if type(why) == "function" then why = why() end
    if not why then return end
    if state.hints_off then
        -- no text: why it is grey shows when you point at it
        local wx = r.ImGui_GetWindowPos(ctx)
        local ww = r.ImGui_GetWindowSize(ctx)
        local _, y2 = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_IsWindowHovered(ctx) and r.ImGui_IsMouseHoveringRect(ctx, wx, state.row_y or y2, wx + ww, y2) then
            r.ImGui_BeginTooltip(ctx)
            r.ImGui_PushTextWrapPos(ctx, 380)
            r.ImGui_Text(ctx, why)
            r.ImGui_PopTextWrapPos(ctx)
            r.ImGui_EndTooltip(ctx)
        end
        return
    end
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    hint_text(why)
    local go = item.go
    if type(go) == "function" then go = go() end
    for i, pg in ipairs(go and PAGES or {}) do
        if pg.title == go and i ~= state.page then
            r.ImGui_SetCursorPosX(ctx, LABEL_W)
            if r.ImGui_SmallButton(ctx, "Go to " .. go .. "##why" .. id) then
                state.page, state.confirm, state.msg = i, nil, nil
                state.search.clear()
            end
        end
    end
end

-- what the page shows of a card's item: "hidden", "grey" or "on"; with Only changed, an
-- unchanged one is "skip"
function state.item_show(item)
    if state.only_changed and not state.changed(item) then return "skip" end
    if item.hide and item.hide() then return "hidden" end
    local off = item.off and item.off()
    if off then return item.grey and "grey" or "hidden" end
    return "on"
end

-- the tabs of a page that has them; returns the open tab. A tab with a changed setting has a
-- dot. state.tab_want (a card's title, from the search) opens the tab with that card
function state.draw_tabs(page)
    local open
    if not r.ImGui_BeginTabBar(ctx, "##tabs" .. page.title) then return nil end
    for _, t in ipairs(page.tabs) do
        local has, changed = {}, false
        for _, title in ipairs(t[2]) do has[title] = true end
        for _, card in ipairs(page.cards) do
            if has[card[1]] then
                for _, item in ipairs(card[2]) do
                    if not changed and state.changed(item) then changed = true end
                end
            end
        end
        local flags = 0
        if state.tab_want and has[state.tab_want] then flags = r.ImGui_TabItemFlags_SetSelected() end
        if r.ImGui_BeginTabItem(ctx, t[1] .. (changed and "  \u{2022}" or "") .. "###tab" .. t[1], nil, flags) then
            open = t
            open.has = has
            r.ImGui_EndTabItem(ctx)
        end
    end
    r.ImGui_EndTabBar(ctx)
    state.tab_want = nil
    return open
end

-- the mixer's layouts, also from here: the selected tracks' strips on the layout shown
function state.draw_put_on_layout()
    local n = r.CountSelectedTracks(0)
    local text = n == 1 and "Put the selected track on " or "Put the selected tracks on "
    state.next_to(r.ImGui_CalcTextSize(ctx, text .. tcp_layout) + 24, 12, 0)
    if n == 0 then r.ImGui_BeginDisabled(ctx, true) end
    if r.ImGui_Button(ctx, text .. tcp_layout .. "##putlayout") then
        r.Undo_BeginBlock()
        for i = 0, n - 1 do
            r.GetSetMediaTrackInfo_String(r.GetSelectedTrack(0, i), "P_MCP_LAYOUT", tcp_layout, true)
        end
        r.Undo_EndBlock("TK Theme: mixer layout " .. tcp_layout, -1)
        r.TrackList_AdjustWindows(false)
        state.msg = n .. (n == 1 and " track" or " tracks") .. " on mixer layout " .. tcp_layout .. "."
    end
    if n == 0 then r.ImGui_EndDisabled(ctx) end
end

-- the layouts a page offers (the mixer's own only when the loaded theme has them: one from
-- before them can still be loaded beside these scripts)
function state.layouts_of(page)
    return page and page.title == "Mixer" and P["LayoutVCA-mcpWidth"] and state.MIXER_LAYOUTS or state.LAYOUTS
end

-- on top of a per-layout tab: which layout the settings under it are for
function state.draw_layout_switch(page)
    local hint
    for _, card in ipairs(page.cards) do
        for _, item in ipairs(card[2]) do
            if item.kind == "layout" then hint = item.hint end
        end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, "Settings for layout")
    for _, lay in ipairs(state.layouts_of(page)) do
        r.ImGui_SameLine(ctx, 0, lay == "A" and 12 or 2)
        local active = tcp_layout == lay
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(active and UI.accent or UI.raised))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(active and UI.base or UI.text))
        if r.ImGui_Button(ctx, lay .. "##layswitch", 56, 0) then tcp_layout = lay end
        r.ImGui_PopStyleColor(ctx, 2)
    end
    if page.title == "Mixer" then state.draw_put_on_layout() end
    hint_text(hint)
    r.ImGui_Dummy(ctx, 0, 4)
end

local function draw_param_page(page)
    -- VCA, Bus and Return are the mixer's only
    if #tcp_layout > 1 and #state.layouts_of(page) == 3 then tcp_layout = "A" end
    -- Only changed: the settings not at the theme's default, the cards without one left out
    local n_changed = 0
    for _, card in ipairs(page.cards) do
        for _, item in ipairs(card[2]) do
            if state.changed(item) then n_changed = n_changed + 1 end
        end
    end
    local oc_changed, oc = r.ImGui_Checkbox(ctx, "Only what I changed (" .. n_changed .. ")##onlychanged", state.only_changed or false)
    if oc_changed then state.only_changed = oc end
    r.ImGui_Dummy(ctx, 0, 2)
    if state.only_changed and n_changed == 0 then
        hint_text("Nothing on this page differs from the theme's defaults.")
    end
    local tab = page.tabs and state.draw_tabs(page)
    if tab and tab.layout then state.draw_layout_switch(page) end
    for ci, card in ipairs(page.cards) do
        local any = not state.only_changed
        for _, item in ipairs(card[2]) do
            if not any and state.changed(item) then any = true end
        end
        if tab and not tab.has[card[1]] then any = false end
        if any and begin_card(card[1], ci) then
            local hidden, by_plate = 0, 0
            for ii, item in ipairs(card[2]) do
                local show = state.item_show(item)
                if tab and item.kind == "layout" then show = "skip" end
                local off = show == "grey"
                if show == "skip" then
                    -- not changed, with Only changed on
                elseif show == "hidden" then
                    hidden = hidden + 1
                    if state.plate_gated and state.plate_gated[item.off] and global_value("tkTcpPlate") then
                        by_plate = by_plate + 1
                    end
                else
                    if off then r.ImGui_BeginDisabled(ctx, true) end
                    draw_setting(item, ci .. "_" .. ii)
                    state.mark_item = nil    -- a kind without a label leaves it
                    if off then
                        r.ImGui_EndDisabled(ctx)
                        state.draw_why(item, ci .. "_" .. ii)
                    end
                end
            end
            if by_plate > 0 then
                hint_text((by_plate == 1 and "1 setting is" or by_plate .. " settings are")
                    .. " hidden by the plate: it places volume, pan, mute, solo and record arm itself,"
                    .. " also on the lowest tracks (pan when the name keeps room).")
                hidden = hidden - by_plate
            end
            if hidden > 0 then
                hint_text(hidden == 1 and "1 setting is hidden: it doesn't apply with the choices above."
                    or hidden .. " settings are hidden: they don't apply with the choices above.")
            end
            r.ImGui_EndChild(ctx)
        end
        if any then r.ImGui_Dummy(ctx, 0, 2) end
    end
    if confirm_button("reset" .. state.page, "Reset this page", "Click again to reset") then
        for _, n in ipairs(page_params(page)) do
            if P[n] then set_param(n, math.floor(P[n].def), true) end
        end
        r.ThemeLayout_RefreshAll()
    end
    r.ImGui_SameLine(ctx)
    hint_text("Right-click a slider for its default.")
end

-- ---------------------------------------------------------------- colours page

local COLOUR_GROUPS = {
    { "Arrange", {
        { "Empty area", { "col_arrangebg" } }, { "Empty area under the track panels", { "col_tracklistbg" } },
        { "Track lanes", { "col_tr1_bg", "col_tr2_bg" } },
        -- (2026-11-25; were only kept, as ARRANGE_EXTRA)
        { "Track lanes, selected", { "selcol_tr1_bg", "selcol_tr2_bg" } },
        { "Lines between tracks", { "col_tr1_divline", "col_tr2_divline" } },
        { "Grid, measures", { "col_gridlines2" } }, { "Grid, beats", { "col_gridlines3" } }, { "Grid, between beats", { "col_gridlines" } },
        { "Edit cursor", { "col_cursor", "col_cursor2" } }, { "Play cursor", { "playcursor_color" } },
        { "Area selection", { "areasel_fill" } },
    } },
    { "Timeline", {
        { "Background", { "col_tl_bg" } }, { "Numbers", { "col_tl_fg" } }, { "Numbers, in between", { "col_tl_fg2" } },
        { "Time selection", { "col_tl_bgsel", "col_tl_bgsel2" } },
    } },
    { "Markers and regions", {
        { "Markers", { "marker" } }, { "Regions", { "region" } },
        -- (a probe in REAPER, 2026-11-26: region_lane_bg is the ground of the marker AND region
        -- lanes, marker_lane_bg only the lines between them; they were named "Region lane" and
        -- "Marker lane". The tempo lane is the strip above the timeline)
        { "Marker and region lanes", { "region_lane_bg" } }, { "Lines between the lanes", { "marker_lane_bg" } },
        { "Tempo lane", { "ts_lane_bg" } },
    } },
    { "Media items", {
        { "Items without a colour", { "col_mi_bg", "col_mi_bg2" } },
        -- (2026-11-23)
        { "Items without a colour, selected", { "col_tr1_itembgsel", "col_tr2_itembgsel" } },
        { "Waveform", { "col_tr1_peaks", "col_tr2_peaks" } },
        { "Waveform when selected", { "col_tr1_ps2", "col_tr2_ps2" } },
        { "Item name", { "col_mi_label" } }, { "Item name when selected", { "col_mi_label_sel" } },
    } },
    { "Mixer", { { "Empty area", { "col_mixerbg" } } } },
    { "Lists in themed windows", {
        { "Background", { "genlist_bg" } }, { "Text", { "genlist_fg" } }, { "Selected row", { "genlist_selbg" } },
        { "Selected text", { "genlist_selfg" } }, { "Highlight", { "genlist_hilite" } },
    } },
}

-- The Inverted colour setting takes the arrange from the other look, with what has to
-- contrast with it. These aren't on the page above, so they are reset along with it.
local ARRANGE_EXTRA = { "selcol_tr1_bg", "selcol_tr2_bg", "arrange_vgrid", "col_mi_label_float", "col_mi_label_float_sel" }

-- The Advanced tab: every colour REAPER draws itself, with REAPER's own names
-- (TK_Theme_ColourList.lua, written by tk_theme_colour_list.py). Not the ones a choice of
-- the theme sets (meters, light glass), which would fight it. The request was one more colour
-- at a time; the user wanted them all, behind a tab (2026-11-26)
state.colour_list = dofile(here .. "TK_Theme_ColourList.lua")

-- every colour the page keeps (saved, remembered over an update, in presets, codes and
-- resets), each key once: some are on both tabs, and the selected lanes in ARRANGE_EXTRA too
local function colour_keys(fn)
    local seen = {}
    local function once(key)
        if not seen[key] then seen[key] = true fn(key) end
    end
    for _, group in ipairs(COLOUR_GROUPS) do
        for _, entry in ipairs(group[2]) do
            for _, key in ipairs(entry[2]) do once(key) end
        end
    end
    for _, key in ipairs(ARRANGE_EXTRA) do once(key) end
    for _, group in ipairs(state.colour_list) do
        for _, entry in ipairs(group[2]) do once(entry[1]) end
    end
end

local changed_colours = {}
function parts.colours_unsaved() return next(changed_colours) ~= nil end

local remember_colours     -- further down, once the factory colours are known

local function save_colours()
    local path = theme_file()
    local s = path and read_all(path)
    if not s then return false end
    for key, native in pairs(changed_colours) do
        s = s:gsub("([\r\n]" .. key .. "=)(-?%d+)", function(head, old)
            local v = (tonumber(old) & 0xFF000000) | native_to_file(native)
            if v >= 0x80000000 then v = v - 0x100000000 end
            return head .. v
        end, 1)
    end
    if not write_all(path, s) then return false end
    changed_colours = {}
    remember_colours()
    return true
end

-- REAPER only repaints some windows (the mixer's background, for one) when told to
local function repaint_after_colour()
    r.UpdateArrange()
    r.UpdateTimeline()
    r.TrackList_AdjustWindows(false)
    r.ThemeLayout_RefreshAll()
    r.DockWindowRefresh()
    -- an open MIDI editor has the new colours but isn't drawn again by any of these
    -- (2026-12-03; measured in a test REAPER). Its active row set to what it is draws the notes,
    -- ruler and piano keys again, and changes or moves nothing
    local editor = r.MIDIEditor_GetActive and r.MIDIEditor_GetActive()
    if editor then
        r.MIDIEditor_SetSetting_int(editor, "active_note_row", r.MIDIEditor_GetSetting_int(editor, "active_note_row"))
    end
end

-- Save colours in the bar at the bottom, and back to the theme file's on the Colours page
function parts.save_colours()
    if not parts.colours_unsaved() then return true end
    local ok = save_colours()
    state.msg = ok and "Colours saved." or "Could not write the theme file."
    return ok
end

function parts.undo_colours()
    local path = theme_file()
    if not path then return end
    changed_colours = {}
    r.OpenColorThemeFile(path)
    refresh_palette()
    repaint_after_colour()
end

-- the colours as the theme comes, from the file a factory reset uses
local factory_colours
local function factory_colour(key)
    if not factory_colours then
        factory_colours = {}
        local path = theme_file()
        local base = path and path:match("([^\\/]+)%.ReaperTheme$")
        local text = base and read_all(here .. "dist/" .. base .. ".factory.ReaperTheme") or ""
        for name, value in text:gmatch("([%w_]+)=(-?%d+)") do
            factory_colours[name] = file_to_native(tonumber(value) & 0xFFFFFF)
        end
        -- an accent colour changes some of what the look comes with, and darkness goes over that
        local zip = parts.zip_path()
        local pack = parts.pack(zip)
        local shade = parts.read(zip, nil, "shade", parts.chosen.shade or parts.default.shade, "keys.txt")
        for _, keys in ipairs({ pack and pack["keys.txt"] or "", shade or "" }) do
            for name, value in keys:gmatch("([%w_]+)=(-?%d+)") do
                factory_colours[name] = file_to_native(tonumber(value) & 0xFFFFFF)
            end
        end
    end
    return factory_colours[key]
end
function parts.forget_factory() factory_colours = nil end

-- a ReaPack update replaces the theme's colour file. The colours that differ from the
-- theme's own are kept here too, and come back when this window opens after an update
local function my_colours_file()
    local entry = look.current()
    return r.GetResourcePath() .. "/Data/TK Theme/my_colours" .. (entry and entry.name ~= "Dark" and "_" .. entry.name or "") .. ".txt"
end

-- a value one of the choices gives this colour (Reversed items, say): the choice's, not yours.
-- Kept as yours, it came back at every opening after Classic was chosen again
function parts.part_colour(key, native)
    local zip = parts.zip_path()
    local known = zip and parts.known_all(zip)[key]
    if not known then return false end
    for v in pairs(known) do
        local n = tonumber(v)
        if n and file_to_native(n & 0xFFFFFF) == native then return true end
    end
    return false
end

remember_colours = function()
    local lines = {}
    colour_keys(function(key)
        local factory = factory_colour(key)
        local current = r.GetThemeColor(key, 0) & 0xFFFFFF
        if factory and factory ~= current and not parts.part_colour(key, current) then
            lines[#lines + 1] = key .. "=" .. current
        end
    end)
    if #lines == 0 then
        os.remove(my_colours_file())
    else
        r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
        write_all(my_colours_file(), table.concat(lines, "\n") .. "\n")
    end
end

-- only a colour that's back at the theme's own: anything else was changed on purpose
local function restore_my_colours()
    local text = read_all(my_colours_file())
    if not text or not look.current() then return end
    local restored = false
    for key, value in text:gmatch("([%w_]+)=(%d+)") do
        local mine, factory = tonumber(value), factory_colour(key)
        local current = r.GetThemeColor(key, 0) & 0xFFFFFF
        if factory and current == factory and mine ~= current and not parts.part_colour(key, mine) then
            r.SetThemeColor(key, mine, 1)
            changed_colours[key] = mine
            restored = true
        end
    end
    if restored and save_colours() then
        repaint_after_colour()
        state.msg = "Your saved colours were restored after the update."
    end
end

-- What REAPER's own theme editor saves beside the colours of these lists: the fonts, the blend
-- modes and the meters' colours (a forum question, 2026-12-03). Lines of the colour file, kept
-- as they are there. What the parts write there is theirs: of that only the fonts and the meter
-- colours count, with a value none of the choices has
parts.MORE_PART = { lb_font = "toolbar_text", tl_font = "ruler_font", trans_font = "time_font" }
function parts.more_file(zip)
    local theme = zip:match("([^\\/]+)%.ReaperThemeZip$") or ""
    return r.GetResourcePath() .. "/Data/TK Theme/my_colours_more" .. (theme:find("Light", 1, true) and "_Light" or "") .. ".txt", theme
end
-- a font as its 28 bytes and its face's name: what stands after the name's end is whatever was in memory
function parts.more_value(value)
    if #value < 120 or value:find("[^%x]") then return value end
    local face = value:sub(57, 120):gsub("(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
    return (value:sub(1, 56) .. "|" .. face:match("^%Z*")):upper()
end
function parts.more_stamp()
    local f = io.open(here .. "TK_Theme_Settings.lua", "rb")
    local size = f and f:seek("end") or 0
    if f then f:close() end
    return tostring(size)
end
-- the colour file exactly as it comes: an update replaced it and nothing was written since
function parts.more_fresh(zip)
    local _, theme = parts.more_file(zip)
    local own, text = read_all(here .. "dist/" .. theme .. ".factory.ReaperTheme"), read_all((zip:gsub("Zip$", "")))
    return own ~= nil and text ~= nil and own:gsub("\r", "") == text:gsub("\r", "")
end
-- the lines that count: the theme's own value of each, and the values its choices write there
function parts.more_base(zip)
    local _, theme = parts.more_file(zip)
    local own, listed, written = {}, {}, {}
    colour_keys(function(key) listed[key] = true end)
    local function add(text)
        for key, value in (text or ""):gmatch("([%w_]+)=(%-?%w+)") do
            written[key] = written[key] or {}
            written[key][parts.more_value(value)] = true
        end
    end
    for name, data in pairs(parts.pack(zip) or {}) do
        if name:match("keys%.txt$") then add(data) end
    end
    for part, default in pairs(parts.default) do add(parts.read(zip, nil, part, parts.chosen[part] or default, "keys.txt")) end
    local display = parts.display_pack(zip, parts.chosen.display or parts.default.display)
    add(display and display["keys.txt"])
    add(parts.ruler_font_keys("inter", zip))
    add(parts.ruler_font_keys("arial", zip))
    add("trans_font=" .. parts.TIME_FONT_LCD)
    for key, value in (read_all(here .. "dist/" .. theme .. ".factory.ReaperTheme") or ""):gmatch("[\r\n]([%w_]+)=([%-%w]+)") do
        if key ~= "ui_img" and not listed[key] and (not written[key] or parts.MORE_PART[key] or key:sub(1, 6) == "col_vu") then
            own[key] = value
        end
    end
    return own, written
end
function parts.more_remember(zip)
    local own, written = parts.more_base(zip)
    local text, lines = read_all((zip:gsub("Zip$", ""))), {}
    if not text or not next(own) then return end
    for key, value in text:gmatch("[\r\n]([%w_]+)=([%-%w]+)") do
        local v = parts.more_value(value)
        if own[key] and v ~= parts.more_value(own[key]) and not (written[key] and written[key][v]) then
            lines[#lines + 1] = key .. "=" .. value
        end
    end
    local path = parts.more_file(zip)
    if #lines == 0 then os.remove(path) return end
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    write_all(path, "stamp=" .. parts.more_stamp() .. "\n" .. table.concat(lines, "\n") .. "\n")
end
-- after an update only: the colour file as it comes, or a newer window, and every line noted is
-- the theme's own again (one changed back by hand is meant). Returns whether it wrote any
function parts.more_restore(zip, fresh)
    local notes = read_all((parts.more_file(zip)))
    local loose = zip:gsub("Zip$", "")
    local text = notes and read_all(loose)
    if not text or not fresh and notes:match("^stamp=(%w+)") == parts.more_stamp() then return false end
    local own, written = parts.more_base(zip)
    local now = {}
    for key, value in text:gmatch("[\r\n]([%w_]+)=([%-%w]+)") do now[key] = parts.more_value(value) end
    local put = {}
    for key, value in notes:gmatch("[\r\n]([%w_]+)=([%-%w]+)") do
        if own[key] and now[key] and now[key] ~= parts.more_value(value) then
            if now[key] ~= parts.more_value(own[key]) and not (written[key] and written[key][now[key]]) then return false end
            put[#put + 1] = { key, value }
        end
    end
    if #put == 0 then return false end
    for _, p in ipairs(put) do
        text = text:gsub("([\r\n]" .. p[1] .. "=)[%-%w]+", function(head) return head .. p[2] end, 1)
        state.log("your own " .. p[1] .. " put back after an update")
    end
    return Zip.save(loose, text) and true or false
end

local function set_colour(entry, native)
    for _, key in ipairs(entry[2]) do
        r.SetThemeColor(key, native, 1)
        changed_colours[key] = native
    end
end

local function reset_colours()
    colour_keys(function(key)
        local native = factory_colour(key)
        if native and native ~= r.GetThemeColor(key, 0) & 0xFFFFFF then set_colour({ key, { key } }, native) end
    end)
    repaint_after_colour()
end

-- one row of the Advanced list: the swatch, REAPER's name for it, and Reset where it differs
function state.draw_colour_key(key, label, factory, changed)
    local flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel()
    r.ImGui_PushID(ctx, key)
    local rgb = theme_rgb(key, 0)
    local cc, value = r.ImGui_ColorEdit3(ctx, "##colour", rgb, flags)
    if cc then
        set_colour({ key, { key } }, rgb_to_native(value))
        repaint_after_colour()
    end
    r.ImGui_SameLine(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, label)
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, key) end
    if changed then
        r.ImGui_SameLine(ctx)
        if r.ImGui_SmallButton(ctx, "Reset") then
            set_colour({ key, { key } }, factory)
            repaint_after_colour()
        end
    end
    r.ImGui_PopID(ctx)
end

-- one row of the Basic tab: its name, the swatch, and Reset where it differs
function state.draw_colour_entry(entry, id)
    r.ImGui_PushID(ctx, id)
    row_label(entry[1])
    local rgb = theme_rgb(entry[2][1], 0)
    local flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel()
    local changed, value = r.ImGui_ColorEdit3(ctx, "##colour", rgb, flags)
    if changed then
        set_colour(entry, rgb_to_native(value))
        repaint_after_colour()
    end
    local factory = factory_colour(entry[2][1])
    if factory and factory ~= rgb_to_native(rgb) then
        r.ImGui_SameLine(ctx)
        if r.ImGui_SmallButton(ctx, "Reset") then
            set_colour(entry, factory)
            repaint_after_colour()
        end
    end
    r.ImGui_PopID(ctx)
end

-- The colours a search finds (TK_Theme_Search.lua; 2026-12-03): the Basic tab's by their
-- name, group and key, then the Advanced list's, without the keys Basic already shows
state.FOUND_MAX = 40
function state.find_colours(words, hits)
    local function text(...)
        local t = table.concat({ ... }, " "):lower()
        return t .. " " .. t:gsub("color", "colour")
    end
    local basic, adv, seen = {}, {}, {}
    for gi, group in ipairs(COLOUR_GROUPS) do
        for ii, entry in ipairs(group[2]) do
            if hits(text(group[1], entry[1], table.concat(entry[2], " ")), words) then
                basic[#basic + 1] = { entry, gi .. "_" .. ii, group[1] }
                for _, key in ipairs(entry[2]) do seen[key] = true end
            end
        end
    end
    for _, group in ipairs(state.colour_list) do
        for _, entry in ipairs(group[2]) do
            if not seen[entry[1]] and hits(text(group[1], entry[2], entry[1]), words) then
                seen[entry[1]] = true
                adv[#adv + 1] = { entry[1], entry[2], group[1] }
            end
        end
    end
    return basic, adv
end

function state.draw_found_colours(words, hits)
    local basic, adv = state.find_colours(words, hits)
    local function open_page()
        r.ImGui_Dummy(ctx, 0, 2)
        if r.ImGui_SmallButton(ctx, "Go to Colours") then
            for i, pg in ipairs(PAGES) do if pg.title == "Colours" then state.page = i end end
            state.search.clear()
        end
    end
    if #basic > 0 then
        if begin_card("Colours  >  Basic", "search_colours") then
            for _, b in ipairs(basic) do state.draw_colour_entry(b[1], "found" .. b[2]) end
            open_page()
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_Dummy(ctx, 0, 2)
    end
    if #adv > 0 then
        if begin_card("Colours  >  Advanced", "search_colours_adv") then
            for i = 1, math.min(#adv, state.FOUND_MAX) do
                local key, label, group = adv[i][1], adv[i][2], adv[i][3]
                local factory = factory_colour(key)
                state.draw_colour_key(key, group .. ": " .. label, factory, factory and factory ~= r.GetThemeColor(key, 0) & 0xFFFFFF)
            end
            if #adv > state.FOUND_MAX then
                hint_text((#adv - state.FOUND_MAX) .. " more: add a word, or see the Colours page, Advanced.")
            end
            open_page()
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_Dummy(ctx, 0, 2)
    end
    return #basic + #adv
end

-- Advanced: the whole list, in groups that open on a click; a search opens the groups it
-- finds something in. The swatch goes first, as REAPER's names are long
function state.draw_colours_advanced()
    r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
    local ch, text = r.ImGui_InputTextWithHint(ctx, "##colour_find", "Search, e.g. ruler or midi", state.colour_find or "")
    if ch then state.colour_find = text end
    r.ImGui_SameLine(ctx, 0, 12)
    local och, only = r.ImGui_Checkbox(ctx, "Only what I changed##colour_only", state.colour_only or false)
    if och then state.colour_only = only end
    r.ImGui_Dummy(ctx, 0, 2)
    local find = (state.colour_find or ""):lower()
    local shown = 0
    for gi, group in ipairs(state.colour_list) do
        local rows = {}
        for _, entry in ipairs(group[2]) do
            local key, label = entry[1], entry[2]
            local factory = factory_colour(key)
            local changed = factory and factory ~= r.GetThemeColor(key, 0) & 0xFFFFFF
            local match = find == "" or label:lower():find(find, 1, true) or key:find(find, 1, true) or group[1]:lower():find(find, 1, true)
            if match and (changed or not state.colour_only) then rows[#rows + 1] = { key, label, factory, changed } end
        end
        if #rows > 0 then
            shown = shown + #rows
            if find ~= "" or state.colour_only then r.ImGui_SetNextItemOpen(ctx, true) end
            if r.ImGui_CollapsingHeader(ctx, group[1] .. "  (" .. #rows .. ")###cadv" .. gi) then
                for _, row in ipairs(rows) do
                    local key, label, factory, changed = row[1], row[2], row[3], row[4]
                    state.draw_colour_key(key, label, factory, changed)
                end
                r.ImGui_Dummy(ctx, 0, 4)
            end
        end
    end
    if shown == 0 then
        hint_text(state.colour_only and find == "" and "No colour differs from the theme's own." or "Nothing found.")
    end
end

local function draw_colours()
    hint_text("Colours REAPER draws itself. Panels, the glass windows and icons are images in the theme, so they keep their colours.")
    r.ImGui_Dummy(ctx, 0, 2)
    if confirm_button("colours_all", "Reset all colours", "Click again to reset all colours") then
        reset_colours()
        state.msg = "Colours reset. Click Save colours to keep them."
    end
    r.ImGui_Dummy(ctx, 0, 2)
    local advanced = false
    if r.ImGui_BeginTabBar(ctx, "##colourtabs") then
        if r.ImGui_BeginTabItem(ctx, "Basic###colourbasic") then r.ImGui_EndTabItem(ctx) end
        if r.ImGui_BeginTabItem(ctx, "Advanced###colouradv") then
            advanced = true
            r.ImGui_EndTabItem(ctx)
        end
        r.ImGui_EndTabBar(ctx)
    end
    if advanced then
        hint_text("Every colour REAPER draws itself, with REAPER's own names. Point at a name for its key in the theme file. The meters' colours come with the meter type you choose, so they're not here.")
        r.ImGui_Dummy(ctx, 0, 2)
        state.draw_colours_advanced()
    end
    for gi, group in ipairs(advanced and {} or COLOUR_GROUPS) do
        if begin_card(group[1], "c" .. gi) then
            for ii, entry in ipairs(group[2]) do
                state.draw_colour_entry(entry, gi .. "_" .. ii)
            end
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_Dummy(ctx, 0, 2)
    end
    local dirty = next(changed_colours) ~= nil
    local path = theme_file()
    if not path then
        hint_text("Saving needs the theme's .ReaperTheme file next to its zip; it wasn't found.")
    elseif dirty then
        if r.ImGui_Button(ctx, "Undo changes") then parts.undo_colours() end
        hint_text("Not saved yet: Save colours is at the bottom of the window.")
    else
        hint_text("No unsaved changes.")
    end
end

-- ---------------------------------------------------------------- colour processing

-- REAPER's own colour controls for the whole theme, images included, as in Default 7's
-- adjuster: parameter numbers below zero, shown on the same scales as there
local PROCESSING = {
    { -1000, "Gamma", 25, 200, "%d" }, { -1003, "Highlights", -100, 100, "%d" }, { -1002, "Midtones", -100, 100, "%d" },
    { -1001, "Shadows", -100, 100, "%d" }, { -1004, "Saturation", 0, 200, "%d%%" }, { -1005, "Tint", -180, 180, "%d\u{B0}" },
}
local PROCESS_CUSTOM = -1006    -- also affect project custom colours

local function processing_ids()
    local ids = { PROCESS_CUSTOM }
    for _, c in ipairs(PROCESSING) do ids[#ids + 1] = c[1] end
    return ids
end

local function reset_processing()
    for _, id in ipairs(processing_ids()) do
        local name, _, _, def = r.ThemeLayout_GetParameter(id)
        if name then r.ThemeLayout_SetParameter(id, def, true) end
    end
    r.ThemeLayout_RefreshAll()
end

local function draw_processing()
    hint_text("REAPER's own colour controls. They work on the whole theme, images included. Right-click a slider for its default.")
    r.ImGui_Dummy(ctx, 0, 2)
    if begin_card("Colour processing", "cp") then
        for i, c in ipairs(PROCESSING) do
            local id, label, lo, hi, format = c[1], c[2], c[3], c[4], c[5]
            local name, _, value, def, min, max = r.ThemeLayout_GetParameter(id)
            if name and max ~= min then
                row_label(label)
                local shown = math.floor(lo + (value - min) / (max - min) * (hi - lo) + 0.5)
                r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
                r.ImGui_PushID(ctx, "cp" .. i)
                local changed, v = r.ImGui_SliderInt(ctx, "##value", shown, lo, hi, format)
                local done = r.ImGui_IsItemDeactivatedAfterEdit(ctx)
                local reset = r.ImGui_IsItemClicked(ctx, 1)
                r.ImGui_PopID(ctx)
                if reset then
                    r.ThemeLayout_SetParameter(id, def, true)
                    r.ThemeLayout_RefreshAll()
                elseif changed or done then
                    local raw = math.floor(min + (v - lo) / (hi - lo) * (max - min) + 0.5)
                    r.ThemeLayout_SetParameter(id, raw, done)
                    r.ThemeLayout_RefreshAll()
                end
            end
        end
        local name, _, value = r.ThemeLayout_GetParameter(PROCESS_CUSTOM)
        if name then
            row_label("Also affect track colours")
            if toggle("cp_custom", value ~= 0) then
                r.ThemeLayout_SetParameter(PROCESS_CUSTOM, value ~= 0 and 0 or 1, true)
                r.ThemeLayout_RefreshAll()
            end
        end
        r.ImGui_Dummy(ctx, 0, 2)
        if r.ImGui_Button(ctx, "Reset all##cp") then reset_processing() end
        r.ImGui_EndChild(ctx)
    end
end

-- ---------------------------------------------------------------- dark mode page

local DARK_GROUPS = {
    { "Lists", { { 7, "Background" }, { 9, "Text" }, { 10, "Disabled text" }, { 22, "Grid lines" }, { 20, "Selected row" }, { 21, "Selected row, inactive" }, { 16, "Selected text" } } },
    { "Column headers", { { 14, "Background" }, { 15, "Text" } } },
    { "Fields and boxes", { { 8, "Edit fields and dropdowns" }, { 12, "Borders" }, { 13, "Group boxes" }, { 23, "Focus" } } },
    { "Windows", { { 5, "Title bar" }, { 11, "Window border" }, { 6, "Main" }, { 19, "System windows" } } },
    { "Menu bar", { { 1, "Background" }, { 2, "Hover" }, { 3, "Text" }, { 4, "Disabled text" } } },
    { "Tabs", { { 17, "Background" }, { 18, "Selected" } } },
}

local dark = {}

local function parse_dark(value)
    local out = {}
    for hex in (value or ""):gmatch("%x%x%x%x%x%x") do out[#out + 1] = rgb_from_hex(hex) end
    return #out == 23 and out or nil
end

local function format_dark(slots)
    local out = {}
    for i, c in ipairs(slots) do out[i] = string.format("%06x", c) end
    return table.concat(out, " ")
end

local function theme_dark_value()
    local value = read_all(here .. "dist/darkmode_colors.txt") or read_all(here .. "darkmode_colors.txt")
    return parse_dark(value) and value:match("^[%x ]+") or THEME_DARKMODE
end

local function load_dark()
    dark.on = ini_get("win32_darkmode") ~= "0"
    dark.saved = ini_get("win32_darkmode_colors")
    dark.slots = parse_dark(dark.saved) or parse_dark(theme_dark_value())
    dark.dirty = false
end

-- The dark mode colours are one REAPER setting for every theme: TK Theme Bit writes its
-- Bitwig greys there, other themes and scripts their own. While colours this window didn't
-- write are in under one of TK Theme's looks, a bar at the top of every page offers TK
-- Theme's back, as Bit's own settings do the other way round (at the bottom of the Look page,
-- and for Bit only, it went unseen: the user, 2026-11-23). Yours are the theme's own set or
-- the last one this window wrote (ini_set keeps it). "Keep as is" hides the bar until the
-- colours change again
dark.BIT_SETS = {
    "1e1e1e 3a3a3a d2d2d2 6e6e6e 1e1e1e 242424 020202 0e0e0e c8c8c8 6e6e6e 0a0a0a 3a3a3a 3a3a3a 262626 a0a0a0 ffffff 1e1e1e 3a3a3a 242424 562202 333333 202020 ff8000",
    "1e1e1e 3a3a3a d2d2d2 6e6e6e 1e1e1e 242424 161616 0e0e0e c8c8c8 6e6e6e 0a0a0a 3a3a3a 3a3a3a 262626 a0a0a0 ffffff 1e1e1e 3a3a3a 242424 562202 333333 202020 ff8000",
}
function dark.norm(v) return ((v or ""):lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end

function dark.is_bit()
    local cur = dark.norm(dark.saved)
    if cur == "" then return false end
    for _, v in ipairs({ r.GetExtState("TK Theme Bit", "applied_darkmode"), table.unpack(dark.BIT_SETS) }) do
        if v ~= "" and cur == dark.norm(v) then return true end
    end
    return false
end

function dark.notice_wanted()
    if not IS_WINDOWS or not look.current() or not dark.on or state.restart then return false end
    local cur = dark.norm(dark.saved)
    -- none in reaper.ini: REAPER's original (the welcome card offers the theme's)
    if cur == "" then return false end
    if cur == dark.norm(theme_dark_value()) or cur == dark.norm(r.GetExtState(SCRIPT, "dark_written")) then return false end
    return r.GetExtState(SCRIPT, "dark_keep") ~= cur
end

-- the colours "Use TK Theme's colours" brings back: the last ones this window wrote, else
-- the ones in use before Bit's (Bit keeps them), else the theme's own
function dark.tk_slots()
    return parse_dark(r.GetExtState(SCRIPT, "dark_written"))
        or (dark.is_bit() and parse_dark(r.GetExtState("TK Theme Bit", "prev_darkmode")))
        or parse_dark(theme_dark_value())
end

local function apply_dark()
    local ok = ini_set("win32_darkmode", dark.on and "1" or "0")
    ok = ini_set("win32_darkmode_colors", format_dark(dark.slots)) and ok
    if ok then
        dark.saved, dark.dirty = format_dark(dark.slots), false
        state.restart = true
        r.SetExtState(SCRIPT, "restart", "1", false)
    end
    state.msg = ok and "Written to reaper.ini. Restart REAPER to see it." or "Could not write reaper.ini."
end

-- the bar itself, under the page's title; after "Use TK Theme's colours" the restart line
-- under it offers "Restart REAPER now", as Bit's bar does
function dark.draw_bit_bar()
    if not dark.notice_wanted() then return end
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 34, rgba(mix(UI.panel, UI.warn, 0.18)), 3)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + 3, y + 34, rgba(UI.warn))
    r.ImGui_SetCursorScreenPos(ctx, x + 12, y + 9)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
    r.ImGui_Text(ctx, dark.is_bit() and "Window colours: still TK Theme Bit's." or "Window colours: from another theme.")
    r.ImGui_PopStyleColor(ctx)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "REAPER's lists, menus and borders (Windows dark mode) use colours another theme or script\nwrote. TK Theme's back: Use TK Theme's colours, then restart REAPER. Its factory ones:\nDark mode page, Theme colours, Apply.")
    end
    r.ImGui_SetCursorScreenPos(ctx, x + w - 166 - 4 - 84 - 2, y + 6)
    if r.ImGui_Button(ctx, "Use TK Theme's colours##bitbar", 166, 22) then
        dark.slots = dark.tk_slots()
        dark.on = true
        apply_dark()
    end
    r.ImGui_SameLine(ctx, 0, 4)
    if r.ImGui_Button(ctx, "Keep as is##bitbar", 84, 22) then
        r.SetExtState(SCRIPT, "dark_keep", dark.norm(dark.saved), true)
    end
    r.ImGui_SetCursorScreenPos(ctx, x, y + 42)
    r.ImGui_Dummy(ctx, 1, 0)
end

local function draw_darkmode()
    hint_text("Windows dark mode colours lists, menus, title bars and borders. REAPER reads these colours when it starts, so changes appear after a restart. They belong to this REAPER, not to the theme file.")
    r.ImGui_Dummy(ctx, 0, 2)
    if begin_card("Dark mode", "dm") then
        row_label("Use dark mode")
        if toggle("dm_on", dark.on) then
            dark.on, dark.dirty = not dark.on, true
        end
        r.ImGui_SetCursorPosX(ctx, LABEL_W)
        hint_text("Without it, lists follow the Colours page but scrollbars turn white.")
        r.ImGui_EndChild(ctx)
    end
    r.ImGui_Dummy(ctx, 0, 2)
    for gi, group in ipairs(DARK_GROUPS) do
        if begin_card(group[1], "d" .. gi) then
            for _, entry in ipairs(group[2]) do
                r.ImGui_PushID(ctx, entry[1])
                row_label(entry[2])
                local flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel()
                local changed, value = r.ImGui_ColorEdit3(ctx, "##colour", dark.slots[entry[1]], flags)
                if changed then
                    dark.slots[entry[1]], dark.dirty = value, true
                end
                r.ImGui_PopID(ctx)
            end
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_Dummy(ctx, 0, 2)
    end
    if r.ImGui_Button(ctx, dark.dirty and "Save (restart needed)" or "Save") then apply_dark() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Theme colours") then
        dark.slots, dark.dirty = parse_dark(theme_dark_value()), true
    end
    r.ImGui_SameLine(ctx)
    if confirm_button("dark_default", "Back to REAPER's original", "Click again to restore REAPER's original") then
        if ini_set("win32_darkmode_colors", nil) then
            load_dark()
            state.restart = true
            r.SetExtState(SCRIPT, "restart", "1", false)
            state.msg = "Removed from reaper.ini. Restart REAPER to see it."
        end
    end
    hint_text(dark.saved and "reaper.ini now holds custom colours. Back to REAPER's original removes them, as if this window never set any."
        or "reaper.ini holds no custom colours: REAPER uses its original ones. The colours above are the theme's, ready to apply.")
end

-- ---------------------------------------------------------------- reset

-- what a factory reset is about to change, for undoing it
local function save_undo()
    r.RecursiveCreateDirectory(undo_dir, 0)
    local lines = { "date=" .. os.date("%Y-%m-%d %H:%M") }
    for _, key in ipairs({ "win32_darkmode", "win32_darkmode_colors" }) do
        local v = ini_get(key)
        if v then lines[#lines + 1] = key .. "=" .. v end
    end
    for _, n in ipairs(order) do
        lines[#lines + 1] = "param:" .. n .. "=" .. tostring(math.floor(P[n].value))
    end
    for _, key in ipairs(SLOT_KEYS) do
        for _, k in ipairs({ key, key .. "_name" }) do
            local v = r.GetExtState(BUTTONS_SECTION, k)
            if v ~= "" then lines[#lines + 1] = "button:" .. k .. "=" .. v end
        end
    end
    state.tips.save_lines(lines)
    for lay in ALL:gmatch(".") do
        for _, kind in ipairs({ "Fx", "Send" }) do
            local k = "Layout" .. lay .. "-tcp" .. kind .. "Location"
            local v = r.GetExtState(LISTS_SECTION, k)
            if v ~= "" then lines[#lines + 1] = "lists:" .. k .. "=" .. v end
        end
    end
    for _, id in ipairs(processing_ids()) do
        local name, _, value = r.ThemeLayout_GetParameter(id)
        if name then lines[#lines + 1] = "processing:" .. id .. "=" .. tostring(math.floor(value)) end
    end
    look.save_lines(lines)
    lines[#lines + 1] = "startup=" .. (startup.on and "1" or "0")
    local path = theme_file()
    local theme = path and read_all(path)
    os.remove(undo_dir .. "/theme.ReaperTheme")
    if theme then write_all(undo_dir .. "/theme.ReaperTheme", theme) end
    return write_all(undo_dir .. "/settings.txt", table.concat(lines, "\n") .. "\n")
end

local function undo_date()
    return (read_all(undo_dir .. "/settings.txt") or ""):match("^date=([^\r\n]*)")
end

local function clear_undo()
    os.remove(undo_dir .. "/settings.txt")
    os.remove(undo_dir .. "/theme.ReaperTheme")
end

local function clear_buttons_and_lists()
    for _, key in ipairs(SLOT_KEYS) do
        r.DeleteExtState(BUTTONS_SECTION, key, true)
        r.DeleteExtState(BUTTONS_SECTION, key .. "_name", true)
        state.tips.clear(key)
    end
    for lay in ALL:gmatch(".") do
        r.DeleteExtState(LISTS_SECTION, "Layout" .. lay .. "-tcpFxLocation", true)
        r.DeleteExtState(LISTS_SECTION, "Layout" .. lay .. "-tcpSendLocation", true)
        r.DeleteExtState(LISTS_SECTION, "shown-" .. lay, true)
    end
    r.DeleteExtState(LISTS_SECTION, "shown-master", true)
end

local function needs_restart()
    state.restart = true
    r.SetExtState(SCRIPT, "restart", "1", false)
end

local function undo_reset()
    local s = read_all(undo_dir .. "/settings.txt")
    if not s then return false end
    local values = {}
    patina.forge.hw_held = true         -- (the metal drawn once, at the end: see load_preset)
    state.tips.from_saved(s)        -- (first: what is written below then has the hover texts)
    look.apply_saved(s)
    clear_buttons_and_lists()
    state.tips.from_saved(s)
    for line in s:gmatch("[^\r\n]+") do
        local param, v = line:match("^param:(.-)=(-?%d+)$")
        local button, text = line:match("^button:(.-)=(.*)$")
        local lists, pos = line:match("^lists:(.-)=(.*)$")
        local process, amount = line:match("^processing:(-%d+)=(-?%d+)$")
        if process then r.ThemeLayout_SetParameter(tonumber(process), tonumber(amount), true) end
        if button then
            r.SetExtState(BUTTONS_SECTION, button, text, true)
        elseif lists then
            r.SetExtState(LISTS_SECTION, lists, pos, true)
        elseif param then
            if P[param] then
                P[param].value = tonumber(v)
                r.ThemeLayout_SetParameter(P[param].idx, tonumber(v), true)
            end
        else
            local key, val = line:match("^([%w_]+)=(.*)$")
            if key then values[key] = val end
        end
    end
    look.own_colours()
    r.ThemeLayout_RefreshAll()
    if (values.startup == "1") ~= startup.on then set_startup(values.startup == "1") end
    local dm, colours = values.win32_darkmode, values.win32_darkmode_colors
    if dm ~= ini_get("win32_darkmode") or colours ~= ini_get("win32_darkmode_colors") then
        if dm then ini_set("win32_darkmode", dm) end
        ini_set("win32_darkmode_colors", colours)
        needs_restart()
    end
    local theme = read_all(undo_dir .. "/theme.ReaperTheme")
    local path = theme_file()
    if theme and path and write_all(path, theme) then
        changed_colours = {}
        r.OpenColorThemeFile(path)
        remember_colours()
    end
    clear_undo()
    load_params()
    patina.forge.hw_held = nil
    look.materials_from_saved(s, "undo")
    state.tips.apply()
    load_dark()
    refresh_palette()
    return true
end

local function factory_reset()
    if not save_undo() then
        state.msg = "Nothing was reset: couldn't save the current settings for undo."
        return
    end
    for _, n in ipairs(order) do
        if not LIVE[n] then
            P[n].value = P[n].def
            r.ThemeLayout_SetParameter(P[n].idx, math.floor(P[n].def), true)
        end
    end
    reset_processing()
    r.ThemeLayout_RefreshAll()
    clear_buttons_and_lists()
    if startup.on then set_startup(false) end
    local choices = {}
    for part, default in pairs(parts.default) do
        if (parts.chosen[part] or default) ~= default then choices[#choices + 1] = { part, default } end
    end
    parts.choose_many(choices, true)
    local notes = {}
    local path = theme_file()
    local base = path and path:match("([^\\/]+)%.ReaperTheme$")
    local factory = base and read_all(here .. "dist/" .. base .. ".factory.ReaperTheme")
    if factory and write_all(path, factory) then
        changed_colours = {}
        os.remove(my_colours_file())
        os.remove((parts.more_file(parts.zip_path())))
        r.OpenColorThemeFile(path)
    else
        notes[#notes + 1] = "The theme's colour file couldn't be reset."
    end
    if state.factory_dark and ini_get("win32_darkmode_colors") then
        ini_set("win32_darkmode_colors", nil)
        needs_restart()
        notes[#notes + 1] = "Restart REAPER to see the dark mode colours go."
    end
    load_params()
    load_dark()
    refresh_palette()
    state.tips.apply()
    state.msg = "Factory settings restored. " .. table.concat(notes, " ")
end

-- ---------------------------------------------------------------- presets

-- a preset is one text file: every setting, colour, chosen action, the colour
-- processing, the look, the meter type and the fader handle. Not what belongs to a project or to REAPER as a whole; dark mode colours
-- only if asked for, as they apply to all of REAPER and need a restart.
local preset_dir = r.GetResourcePath() .. "/Data/TK Theme/presets"

local function preset_path(name) return preset_dir .. "/" .. name .. ".txt" end

local function preset_names()
    if state.presets then return state.presets end
    local names, i = {}, 0
    while true do
        local file = r.EnumerateFiles(preset_dir, i)
        if not file then break end
        local name = file:match("^(.*)%.txt$")
        if name then names[#names + 1] = name end
        i = i + 1
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    state.presets = names
    return names
end

local function save_preset(name, with_dark)
    r.RecursiveCreateDirectory(preset_dir, 0)
    local lines = { "tk_theme_preset=1", "date=" .. os.date("%Y-%m-%d %H:%M") }
    for _, n in ipairs(order) do
        if not LIVE[n] then
            lines[#lines + 1] = "param:" .. n .. "=" .. tostring(math.floor(P[n].value))
        end
    end
    for _, key in ipairs(SLOT_KEYS) do
        for _, k in ipairs({ key, key .. "_name" }) do
            local v = r.GetExtState(BUTTONS_SECTION, k)
            if v ~= "" then lines[#lines + 1] = "button:" .. k .. "=" .. v end
        end
    end
    state.tips.save_lines(lines)
    colour_keys(function(key)
        lines[#lines + 1] = "colour:" .. key .. "=" .. tostring(native_to_file(r.GetThemeColor(key, 0)))
    end)
    for _, id in ipairs(processing_ids()) do
        local name, _, value = r.ThemeLayout_GetParameter(id)
        if name then lines[#lines + 1] = "processing:" .. id .. "=" .. tostring(math.floor(value)) end
    end
    look.save_lines(lines)
    if with_dark and ini_get("win32_darkmode_colors") then
        lines[#lines + 1] = "win32_darkmode_colors=" .. ini_get("win32_darkmode_colors")
    end
    state.presets = nil
    return write_all(preset_path(name), table.concat(lines, "\n") .. "\n")
end

local function load_preset(name, with_dark)
    local s = read_all(preset_path(name))
    if not s or not s:find("^tk_theme_preset=") then
        state.msg = "This isn't a TK Theme preset."
        return
    end
    if not save_undo() then
        state.msg = "Nothing was loaded: couldn't save the current settings for undo."
        return
    end
    local params, colours, values = {}, {}, {}
    -- the hardware's metal drawn once, by materials_from_saved at the end, for the parts and
    -- metals the preset ends with (see ready.apply); the busy runner lets go after a job too
    patina.forge.hw_held = true
    state.tips.from_saved(s)        -- (first: what is written below then has the hover texts)
    look.apply_saved(s)
    clear_buttons_and_lists()
    state.tips.from_saved(s)
    reset_processing()      -- what the preset holds comes right back
    local missing = 0
    for line in s:gmatch("[^\r\n]+") do
        local process, amount = line:match("^processing:(-%d+)=(-?%d+)$")
        if process then r.ThemeLayout_SetParameter(tonumber(process), tonumber(amount), true) end
        local param, v = line:match("^param:(.-)=(-?%d+)$")
        local button, text = line:match("^button:(.-)=(.*)$")
        local colour, native = line:match("^colour:(.-)=(%d+)$")
        if param then
            params[param] = tonumber(v)
        elseif button then
            r.SetExtState(BUTTONS_SECTION, button, text, true)
            if not button:find("_name$") and not tonumber(text) and r.NamedCommandLookup(text) == 0 then
                missing = missing + 1
            end
        elseif colour then
            colours[colour] = file_to_native(tonumber(native))
        else
            local key, val = line:match("^([%w_]+)=(.*)$")
            if key then values[key] = val end
        end
    end
    -- a setting the preset doesn't know, from a newer version, goes to its default
    for _, n in ipairs(order) do
        if not LIVE[n] then
            local v = params[n] or math.floor(P[n].def)
            P[n].value = v
            r.ThemeLayout_SetParameter(P[n].idx, v, true)
        end
    end
    look.own_colours()
    r.ThemeLayout_RefreshAll()
    local notes = {}
    changed_colours = {}
    -- a colour the preset doesn't hold (one from before it was kept: ARRANGE_EXTRA, the
    -- selected items of 2026-11-23, the Advanced tab of 2026-11-26) goes to the theme's own
    colour_keys(function(key)
        colours[key] = colours[key] or factory_colour(key)
    end)
    for key, native in pairs(colours) do
        r.SetThemeColor(key, native, 1)
        changed_colours[key] = native
    end
    if not save_colours() then notes[#notes + 1] = "Its colours are shown, but couldn't be saved to the theme file." end
    if with_dark and values.win32_darkmode_colors then
        ini_set("win32_darkmode_colors", values.win32_darkmode_colors)
        needs_restart()
    end
    if missing > 0 then
        notes[#notes + 1] = missing .. (missing == 1 and " chosen action isn't" or " chosen actions aren't") .. " on this computer, so those buttons do nothing."
    end
    load_params()
    -- the parts that follow the switches just set: a preset from before a part existed (the
    -- side keys, 0.9.98) brought its default, which its switches may not want
    if look.current() and P.tkTcpBasic then
        local follow = parts.switch_choices()
        if #follow > 0 then parts.choose_many(follow, true) end
    end
    patina.forge.hw_held = nil
    look.materials_from_saved(s, name)
    state.tips.apply()
    load_dark()
    refresh_palette()
    repaint_after_colour()
    state.msg = 'Loaded "' .. name .. '". ' .. table.concat(notes, " ")
end

-- ---------------------------------------------------------------- theme codes

-- A theme code (Presets page, Share) is the look as one line of text: what differs from the
-- defaults and from the look's factory colours, the parts, colour processing, fader handle
-- and your name on the plate (TK_Theme_Code.lua packs it). Not the transport buttons'
-- actions, which are numbers on one computer, nor the dark mode colours, which are REAPER's.
local Code = dofile(here .. "TK_Theme_Code.lua")

local function code_data()
    local data = { params = {}, colours = {}, parts = {}, processing = {} }
    local entry = look.current()
    if entry then data.look = entry.theme end
    for _, n in ipairs(order) do
        if not LIVE[n] and math.floor(P[n].value) ~= math.floor(P[n].def) then data.params[n] = math.floor(P[n].value) end
    end
    for part, def in pairs(parts.default) do
        local v = parts.chosen[part] or def
        if v ~= def and part ~= "mcp_side" and part ~= "tcp_volcap" and part ~= "mcp_kinds" then data.parts[part] = v end
    end
    colour_keys(function(key)
        local now, fac = r.GetThemeColor(key, 0), factory_colour(key)
        if now and now ~= -1 and fac and (now & 0xFFFFFF) ~= (fac & 0xFFFFFF) then data.colours[key] = native_to_file(now) end
    end)
    for _, id in ipairs(processing_ids()) do
        local name, _, value, def = r.ThemeLayout_GetParameter(id)
        if name and math.floor(value) ~= math.floor(def) then data.processing[id] = math.floor(value) end
    end
    -- the dot goes in a code as it always did, so a version from 1.0.2 or older knows it too
    data.handle = data.parts.mcp_volthumb == "dot" and "dot" or "cap"
    if data.handle == "dot" then data.parts.mcp_volthumb = nil end
    if P.tkPlateLogo and math.floor(P.tkPlateLogo.value) == 5 then
        plate_name.load()
        data.plate = { top = plate_name.top, name = plate_name.name }
    end
    data.materials = patina.forge.code_materials()
    return data
end

-- the code's look in full: what it doesn't hold goes back to its default, as with a preset
local function apply_code(code)
    local data, why = Code.decode(code, Zip.crc32)
    if not data then
        state.msg = why
        return
    end
    if not look.current() then
        state.msg = "Load one of TK Theme's looks first."
        return
    end
    if not save_undo() then
        state.msg = "Nothing was applied: couldn't save the current settings for undo."
        return
    end
    local unknown = data.unknown or 0
    if data.handle == "dot" and not is_hw_cap(data.parts.mcp_volthumb) then data.parts.mcp_volthumb = "dot" end
    local lines = { "" }
    if data.look then lines[#lines + 1] = "look=" .. data.look end
    for part, def in pairs(parts.default) do lines[#lines + 1] = "part:" .. part .. "=" .. (data.parts[part] or def) end
    for part in pairs(data.parts) do
        if not parts.default[part] then unknown = unknown + 1 end
    end
    -- everything that writes the theme (the parts, your name, the wear, the materials) in one
    -- write and one reload: each on its own reloaded it, up to four times
    local notes = {}
    patina.forge.hw_held = true         -- (the metal drawn once, at the end: see ready.apply)
    parts.together(function()
        look.apply_saved(table.concat(lines, "\n") .. "\n")
        parts.forget_factory()          -- the look may be the other one now
        reset_processing()
        for _, id in ipairs(processing_ids()) do
            if data.processing[id] then r.ThemeLayout_SetParameter(id, data.processing[id], true) end
        end
        for _, n in ipairs(order) do
            if not LIVE[n] then
                local v = data.params[n] or math.floor(P[n].def)
                v = math.max(math.floor(P[n].min), math.min(math.floor(P[n].max), v))
                P[n].value = v
                r.ThemeLayout_SetParameter(P[n].idx, v, true)
            end
        end
        for n in pairs(data.params) do
            if not P[n] then unknown = unknown + 1 end
        end
        look.own_colours()
        r.ThemeLayout_RefreshAll()
        changed_colours = {}
        colour_keys(function(key)
            local native = data.colours[key] and file_to_native(data.colours[key]) or factory_colour(key)
            if native then
                r.SetThemeColor(key, native, 1)
                changed_colours[key] = native
            end
        end)
        if not save_colours() then notes[#notes + 1] = "Its colours are shown, but couldn't be saved to the theme file." end
        if data.plate then
            plate_name.load()
            plate_name.top, plate_name.name = data.plate.top:sub(1, 40), data.plate.name:sub(1, 60)
            plate_name.save()
        end
        load_params()
        -- the parts that follow the switches just set (the side keys, Basic, the lying cap):
        -- a code holds none of them, so they stayed at their defaults until the next opening
        if P.tkTcpBasic then
            local follow = parts.switch_choices()
            if #follow > 0 then parts.choose_many(follow, true) end
        end
        refresh_palette()
        repaint_after_colour()
        -- the plates' own materials: kept as saved materials, then drawn
        patina.forge.from_code(data.materials)
        plate_name.ensure()
        patina.ensure()
        patina.forge.hw_held = nil
        patina.forge.ensure()
    end)
    patina.forge.hw_held = nil
    if unknown > 0 then
        notes[#notes + 1] = unknown .. (unknown == 1 and " setting is" or " settings are") .. " from a newer TK Theme and left out."
    end
    state.msg = "Theme code applied. " .. table.concat(notes, " ")
end

local function draw_share()
    if not begin_card("Share", "sh") then return end
    hint_text("A theme code is your look as one line of text: post it, and others paste it here. Your transport buttons' actions and the dark mode colours stay out.")
    row_label("Your look")
    if r.ImGui_Button(ctx, "Copy code") then
        local code = Code.encode(code_data(), Zip.crc32)
        r.ImGui_SetClipboardText(ctx, code)
        state.msg = "Copied your theme code (" .. #code .. " characters): paste it where you like."
    end
    row_label("A code to use")
    r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
    local changed, text = r.ImGui_InputText(ctx, "##code_in", state.code_in or "")
    if changed then state.code_in = text end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Paste") then state.code_in = r.ImGui_GetClipboardText(ctx) or "" end
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    if confirm_button("code_apply", "Apply code", "Click again to apply") then apply_code(state.code_in) end
    r.ImGui_SetCursorPosX(ctx, LABEL_W)
    hint_text("Undo brings back what you had. Save it as a preset to keep it.")
    r.ImGui_EndChild(ctx)
end

local function draw_undo_card()
    local date = undo_date()
    if not date then return end
    r.ImGui_Dummy(ctx, 0, 2)
    if begin_card("Undo", "u") then
        hint_text("Brings back everything as it was before the reset or preset of " .. date .. ".")
        if confirm_button("undo", "Undo", "Click again to undo") then
            state.msg = undo_reset() and "Undone." or "Could not read the saved settings."
        end
        r.ImGui_EndChild(ctx)
    end
end

-- ---------------------------------------------------------------- ready-made looks

-- The looks in TK_Theme_Looks.lua, each in full: the gallery on the Presets page and the quick
-- start at the first opening. Apply sets what makes the look and leaves what is yours (sizes,
-- widths, what shows where, the transport buttons' actions; and these parts, KEEP).
local ready = { list = dofile(here .. "TK_Theme_Looks.lua"), tile_w = 0 }
ready.KEEP = { toolbar_text = true, ruler_font = true, items = true, midi_keys = true, fly = true,
    mcp_side = true, tcp_volcap = true, mcp_kinds = true, gen_thumb = true, gen_knob = true }      -- (the last five follow the switches)
-- the style switches a look sets: what it doesn't name goes to its default
ready.PARAMS = { "tkTransPlate", "tkPlateLogo", "tkRateKnob", "tkTransScrews", "tkTcpPlate", "tkMcpPlate", "tkTcpNoEars",
    "tkMcpNoEars", "tkEnvNoEars", "tkWood", "tkMcpWood", "tkRailRight", "tkTcpBasic", "tkMcpBasic", "tkMcHwKeys",
    "tkMcFadThin", "tkTcpCap", "tkSelLed", "tkSelLit", "tkPlMeterIn", "tkPlMeterShort", "tkMeterNoUnlit", "tkLcdDim",
    "tkNumStyle", "tkMcpNumStyle", "tkTcpLayBtn", "tkMcpLayBtn", "tkMasterScrews", "tkEnvBg", "customColorDepthParam",
    "tkNameAccent", "colorTrackLabels", "tkLineVolTrk", "tkLinePanTrk", "tkPatina", "tkGraffiti", "tkGrafColours",
    "tkGrafSticker", "tkGrafStkCol", "tkGenThumb" }

-- the switches that tell the layout what the parts are (the lying lamps, the lamp record arm,
-- Round keys, the icon column); also at every opening (startup_checks)
function ready.sync_switches()
    local function chosen(part) return parts.chosen[part] or parts.default[part] end
    local function put(name, want)
        if P[name] and math.floor(P[name].value) ~= want then set_param(name, want, true) end
    end
    put("tkPlLamps", chosen("meter_lying") == "lamps" and 1 or 0)
    for rp, lp in pairs({ tcp_recarm = "tkTcpRecLamp", mcp_recarm = "tkMcpRecLamp", tcp_keys = "tkTcpKeysRound", mcp_keys = "tkMcpKeysRound" }) do
        put(lp, chosen(rp) == (rp:find("keys", 1, true) and "round" or "lamp") and 1 or 0)
    end
    put("tkIconBg", parts.ICON_BG_PARAM[chosen("icon_bg")] or 0)
end

function ready.picture(L)
    return parts.picture(here .. "dist/gallery/" .. L.id .. ".png")
end

-- whether L is what shows now: applied last, and its look, parts and switches still as it set them
function ready.is_on(L)
    if r.GetExtState(SCRIPT, "ready_look") ~= L.id then return false end
    local entry = look.current()
    if not entry or entry.theme ~= L.look then return false end
    for part, v in pairs(L.parts) do
        if (parts.chosen[part] or parts.default[part]) ~= v then return false end
    end
    for _, n in ipairs(ready.PARAMS) do
        local p = P[n]
        if p and math.floor(p.value) ~= (L.params[n] or math.floor(p.def)) then return false end
    end
    return true
end

-- like a theme code (apply_code): everything that writes the theme in one write and one reload
function ready.apply(L)
    if not look.current() then
        state.msg = "Load TK Theme Dark or Light first (Options > Themes)."
        return
    end
    if not save_undo() then
        state.msg = "Nothing changed: couldn't save the current settings for undo."
        return
    end
    local lines = { "", "look=" .. L.look }
    for part, def in pairs(parts.default) do
        if not ready.KEEP[part] then lines[#lines + 1] = "part:" .. part .. "=" .. (L.parts[part] or def) end
    end
    local notes = {}
    -- the hardware's metal is drawn once, by Forge.ensure at the end, for the parts and metals
    -- this look ends with: drawn after each step it was drawn up to four times (in the old metal
    -- first), a minute and a half of a look's four minutes
    patina.forge.hw_held = true
    parts.together(function()
        busy.pause("Writing the look's parts")
        look.apply_saved(table.concat(lines, "\n") .. "\n")
        parts.forget_factory()          -- the look may be the other one now
        reset_processing()
        for _, n in ipairs(ready.PARAMS) do
            local p = P[n]
            if p then
                local v = L.params[n] or math.floor(p.def)
                set_param(n, math.max(math.floor(p.min), math.min(math.floor(p.max), v)), true)
            end
        end
        ready.sync_switches()
        look.own_colours()
        r.ThemeLayout_RefreshAll()
        -- every colour as the look comes; the colour setting goes over them below
        changed_colours = {}
        colour_keys(function(key)
            local native = factory_colour(key)
            if native then
                r.SetThemeColor(key, native, 1)
                changed_colours[key] = native
            end
        end)
        if not save_colours() then notes[#notes + 1] = "Its colours are shown, but couldn't be saved to the theme file." end
        load_params()
        -- the parts that follow the switches just set (Basic, the side keys, the lying cap)
        if P.tkTcpBasic then
            local follow = parts.switch_choices()
            if #follow > 0 then parts.choose_many(follow, true) end
        end
        busy.pause("Choosing the materials")
        patina.forge.from_look(L.materials or {}, L.mat_label or L.name)
        patina.ensure()
        patina.forge.hw_held = nil
        patina.forge.ensure()
    end)
    patina.forge.hw_held = nil          -- (also when the write failed)
    -- once more after the write: inside it the chosen parts aren't noted yet, so the lying fader
    -- cap of a look with plates stayed with one without (found by the gallery's own test)
    load_params()
    if P.tkTcpBasic then
        local follow = parts.switch_choices()
        if #follow > 0 then parts.choose_many(follow, true) end
    end
    -- and what the next opening would put right, now: a metal leaving the knobs (Copper rack to
    -- Black Metal) put the plate's own knobs back over Chicken head, which the Forge still held
    -- as its own during the write (found by the gallery's own test)
    do
        busy.pause("Checking the result")
        local zip, wrote = parts.zip_path(), false
        Zip.batch(zip, function()
            wrote = parts.settle(zip)
            if patina.forge.hw_into and patina.forge.hw_into(zip) then parts.settle(zip) end
            if Zip.changed(zip) then wrote = true end
            return true
        end)
        if wrote then parts.reload() end
    end
    local entry, mood = look.current(), look.mood_named(L.mood or "Standard")
    if entry and mood then look.apply_mood(entry, mood) end
    r.SetExtState(SCRIPT, "ready_look", L.id, true)
    load_params()
    refresh_palette()
    repaint_after_colour()
    r.ThemeLayout_RefreshAll()
    state.msg = L.name .. " is on. Undo, on this page, brings back what you had. " .. table.concat(notes, " ")
end

-- one look: its picture, name, line and (big) an Apply button; returns whether it was clicked
-- (small: the quick start, where a click picks it). on: the look that shows now, or the one picked
function ready.tile(L, w, big, on)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local image = ready.picture(L)
    local iw, ih = 1476, 853
    if image then iw, ih = r.ImGui_Image_GetSize(image) end
    local pad = 6
    local th = math.floor((w - pad * 2) * ih / iw)
    local line_h = r.ImGui_GetTextLineHeight(ctx)
    local h = pad + th + 6 + line_h + (big and (4 + line_h * 2 + 8 + r.ImGui_GetFrameHeight(ctx)) or 0) + pad
    -- (between the card and the buttons, so an Apply button on it shows as one)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, rgba(mix(UI.glass, UI.raised, 0.4)), 6)
    r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, rgba(on and UI.accent or mix(UI.raised, UI.ink, 0.12)), 6, 0, on and 2 or 1)
    r.ImGui_PushID(ctx, L.id)
    r.ImGui_SetCursorScreenPos(ctx, x + pad, y + pad)
    local clicked = false
    if image then
        if big then
            r.ImGui_Image(ctx, image, w - pad * 2, th)
        else
            clicked = r.ImGui_InvisibleButton(ctx, "##pick", w, h)
            r.ImGui_DrawList_AddImage(dl, image, x + pad, y + pad, x + w - pad, y + pad + th)
            if r.ImGui_IsItemHovered(ctx) and not on then
                r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, rgba(mix(UI.raised, UI.accent, 0.5)), 6, 0, 1)
            end
        end
    else
        r.ImGui_DrawList_AddRectFilled(dl, x + pad, y + pad, x + w - pad, y + pad + th, rgba(UI.base), 4)
        if not big then clicked = r.ImGui_InvisibleButton(ctx, "##pick", w, h) end
    end
    r.ImGui_DrawList_AddText(dl, x + pad + 4, y + pad + th + 6, rgba(UI.ink), L.name)
    if on and big then
        local nw = r.ImGui_CalcTextSize(ctx, "now")
        r.ImGui_DrawList_AddText(dl, x + w - pad - 4 - nw, y + pad + th + 6, rgba(UI.accent), "now")
    end
    if big then
        r.ImGui_SetCursorScreenPos(ctx, x + pad + 4, y + pad + th + 6 + line_h + 4)
        r.ImGui_PushTextWrapPos(ctx, r.ImGui_GetCursorPosX(ctx) + w - pad * 2 - 8)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
        r.ImGui_Text(ctx, L.line)
        r.ImGui_PopStyleColor(ctx)
        r.ImGui_PopTextWrapPos(ctx)
        r.ImGui_SetCursorScreenPos(ctx, x + pad + 4, y + h - pad - r.ImGui_GetFrameHeight(ctx))
        clicked = confirm_button("ready_" .. L.id, "Apply", "Click again to apply")
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, L.hint .. "\n\nYour sizes, widths and what shows where stay as they are; your own colours go. Undo brings back what you had.\n\nThis takes a minute or two, longer with metals; REAPER waits meanwhile.")
        end
    end
    r.ImGui_PopID(ctx)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_Dummy(ctx, w, h)
    return clicked
end

-- tiles in as many columns as fit (at least min_w wide each); fn(L, w) draws one
function ready.grid(min_w, gap, fn)
    local avail = r.ImGui_GetContentRegionAvail(ctx)
    local cols = math.max(1, math.min(#ready.list, math.floor((avail + gap) / (min_w + gap))))
    -- (never below 60: a narrow dock gave items no width, which stops the script)
    local w = math.max(60, math.floor((avail - gap * (cols - 1)) / cols))
    local left = r.ImGui_GetCursorPosX(ctx)
    for i, L in ipairs(ready.list) do
        if (i - 1) % cols ~= 0 then
            r.ImGui_SameLine(ctx, 0, gap)
        elseif i > 1 then
            r.ImGui_Dummy(ctx, 0, gap - 7)
            r.ImGui_SetCursorPosX(ctx, left)
        end
        fn(L, w)
    end
end

-- The quick start: the first time the window opens with one of the looks loaded, in place of
-- the page. Pick a look and use it, or keep what you have; either way it doesn't come back
function ready.quick_done()
    state.quick = false
    r.SetExtState(SCRIPT, "quick_start", "1", true)
end

function ready.draw_quick()
    r.ImGui_PushTextWrapPos(ctx, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.text))
    r.ImGui_Text(ctx, "Pick a look to start from. Each sets the whole look at once: parts, plates, materials and colours. Everything can be changed afterwards on the pages on the left, and you'll find these looks again on the Presets page.")
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_PopTextWrapPos(ctx)
    r.ImGui_Dummy(ctx, 0, 4)
    ready.grid(150, 10, function(L, w)
        if ready.tile(L, w, false, state.quick_pick == L) then state.quick_pick = L end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, L.line) end
    end)
    r.ImGui_Dummy(ctx, 0, 6)
    local L = state.quick_pick
    hint_text(L and (L.name .. ": " .. L.hint) or "Click a picture to pick a look.")
    r.ImGui_Dummy(ctx, 0, 4)
    if L then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55)))
        local use = r.ImGui_Button(ctx, "Use " .. L.name)
        r.ImGui_PopStyleColor(ctx)
        if use then
            ready.quick_done()
            ready.apply(L)
        end
        r.ImGui_SameLine(ctx)
    end
    if r.ImGui_Button(ctx, "Keep as it is") then
        ready.quick_done()
        state.msg = "The looks are on the Presets page, whenever you like."
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Where things are: the Guide") then
        ready.quick_done()
        for i, page in ipairs(PAGES) do
            if page.draw == "guide" then state.page = i end
        end
    end
    r.ImGui_Dummy(ctx, 0, 6)
    hint_text("Tip: choices on the Look page wait for Apply at the bottom; the other pages act at once. Undo, on the Presets page, brings back what you had before a look.")
end

-- ---------------------------------------------------------------- the dice

-- Surprise me (Presets page): a look put together at random from the theme's own parts, in the
-- form of the ready-made looks, so ready.apply puts it on and Undo takes it off again. A roll
-- writes nothing: it shows at once, from the parts' own preview pictures; only Try it writes the
-- theme (one reload, as a ready-made look). It stays in the look that's on (Dark or Light). A
-- group clicked is kept at the next roll. Only what the ready-made looks show to work: with the
-- track LCDs on the accent and the display go together, Light's track LCDs only under its dark
-- glass, Light's plates Silver
local dice = { kept = {}, make = {},
    GROUPS = { { "colours", "Colours" }, { "panels", "Panels" }, { "hardware", "Hardware" }, { "meters", "Meters" } },
    MOODS = { "Standard", "Standard", "Warm", "Cool", "Neutral" },
    PAIR = { red = "red", blue = "blue", orange = "amber", violet = "violet", green = "green", graphite = "ice" },
    METALS = { "Gunmetal", "Titanium", "Copper", "Brass", "Bronze", "Anodized", "Anodized red", "Anodized black" },
    HW_METALS = { "Gunmetal", "Titanium", "Copper", "Brass", "Bronze", "Anodized", "Anodized red" },
    NOUNS = { plates = { "Rack", "Console", "Desk", "Deck", "Bench", "Station" }, standard = { "Studio", "Room", "Session", "Booth" },
              basic = { "Sketch", "Draft", "Page", "Paper" } },
    NAMES = { chicken = "Chicken head", own = "Hardware", glass_white = "Glass white", glass_red = "Glass red",
              classic_accent = "Accent", hw = "Console", hw_long = "Long throw", hw_chrome = "Chrome", hw_colour = "Colour cap",
              hw_round = "Round top", hw_wide = "Wide grip", hw_studio = "Studio", hw_vintage = "Vintage", hw_knurled = "Knurled",
              hw_glow = "Glow", led = "LED", hw_walnut = "Walnut", hw_ceramic = "Ceramic", hw_anodised = "Anodised",
              hw_carbon = "Carbon", hw_sculpted = "Sculpted", hw_pro = "Pro", ledring = "LED ring", push = "Pushbutton",
              push_black = "Pushbutton black" },
    -- the pips of each face on a 3 x 3 grid, row by row
    PIPS = { { 5 }, { 3, 7 }, { 3, 5, 7 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } } }

function dice.pick(t) return t[math.random(1, #t)] end
function dice.chance(p) return math.random() < p end
function dice.word(v)
    if dice.NAMES[v] then return dice.NAMES[v] end
    local w = v:gsub("_", " ")
    return w:sub(1, 1):upper() .. w:sub(2)
end

function dice.accent(id)
    for _, a in ipairs(parts.variants.accent) do
        if a[1] == id then return a end
    end
    return parts.variants.accent[1]
end

-- each group made whole, for both looks; dice.look takes what its look and panels use
function dice.make.colours()
    local accent = dice.pick(parts.variants.accent)[1]
    local lcd = dice.pick({ "own", "own", "display", "full" })
    return { accent = accent, lcd = lcd, mood = dice.pick(dice.MOODS),
        display = lcd ~= "own" and dice.PAIR[accent] or dice.pick({ "standard", "standard", "ice", "amber", "green", "red", "blue", "violet" }),
        font = dice.pick({ "standard", "lcd" }), light = dice.pick({ "off", "off", "soft" }),
        shade = dice.pick({ "standard", "black" }), scrollbar = dice.pick({ "own", "dark" }),
        names = dice.chance(0.6) and 1 or 0, dim = dice.chance(0.4) and 1 or 0 }
end

function dice.make.panels(dark)
    local g = { style = dice.pick({ "plates", "plates", "plates", "standard", "basic" }), glass = dice.pick({ "light", "dark" }),
        plate = dark and dice.pick({ 1, 2 }) or 1, wood = dice.pick({ 0, 1, 2 }), right = dice.chance(0.5) and 1 or 0,
        ears = dice.chance(0.3) and 1 or 0, logo = dice.pick({ 0, 0, 1, 2, 3, 4 }), screws = dice.chance(0.5) and 1 or 0,
        sel = dice.pick({ "tkSelLed", "tkSelLit" }), wear = dice.chance(0.15) and 1 or 0,
        metal = dark and dice.chance(0.35) and dice.pick(dice.METALS) or nil,
        -- the transport plate: 1 Black, 2 Silver (the track plates count the other way round)
        trans = dark and dice.pick({ 0, 1, 2 }) or dice.pick({ 0, 2 }) }
    -- a rack has its transport, in its own colour
    if g.style == "plates" then g.trans = g.plate == 2 and 1 or 2 end
    return g
end

function dice.make.hardware()
    return { knob = dice.pick({ "classic", "chicken", "machined", "fluted", "collet", "ledring", "walnut" }),
        keys = dice.pick({ "own", "metal", "round", "backlit", "silicone", "keycap", "lens", "push", "push_black" }),
        arm = dice.pick({ "cap", "lamp", "glass_white", "glass_red" }), cap = dice.pick(state.TCP_CAPS),
        side = dice.pick({ 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }), metal = dice.chance(0.4) and dice.pick(dice.HW_METALS) or nil,
        handle = dice.pick({ "cap", "cap", "dot" }), fader = dice.pick({ "cap", "classic", "classic_accent", "slim", "ring" }),
        thumb = dice.pick(SLIDER_HANDLES)[1], pan = dice.pick(SLIDER_HANDLES)[1] }
end

function dice.make.meters()
    return { meter = dice.pick(METERS)[1], lying = dice.pick({ "same", "lamps" }), inside = dice.chance(0.6) and 1 or 0,
        short = dice.pick({ 0, 1 }) }
end

-- the roll as a ready-made look (the fields of TK_Theme_Looks.lua)
function dice.look(roll)
    local c, pn, h, m = roll.colours, roll.panels, roll.hardware, roll.meters
    local dark = roll.theme ~= "TK Theme Light"
    local p, q, mat = {}, {}, {}
    local lcd = (dark or pn.glass == "dark") and c.lcd or "own"
    p.accent, p.display, p.track_lcd, p.meter = c.accent, c.display, lcd, m.meter
    p.time_font = lcd ~= "own" and "lcd" or c.font
    q.tkNameAccent, q.tkLcdDim = c.names, lcd ~= "own" and c.dim or 0
    if dark then
        p.shade, p.scrollbar = c.shade, c.scrollbar
        if lcd ~= "own" then p.display_light = c.light end
    else
        p.light_glass = pn.glass
    end
    q.tkTransPlate = pn.trans
    if pn.trans > 0 then q.tkPlateLogo, q.tkRateKnob, p.trans_knob = pn.logo, 1, h.knob end
    local function metal(finish)
        return finish and { finish = finish, gloss = 0.5, contrast = 0.5, corrosion = 0 } or nil
    end
    q.customColorDepthParam = 0
    if pn.style == "plates" then
        local hw = pn.plate == 2 and "black" or "silver"
        p.basic, p.tcp_hw, p.mcp_hw = "off", hw, hw
        q.tkTcpPlate, q.tkMcpPlate = pn.plate, pn.plate
        q.tkWood, q.tkMcpWood, q.tkRailRight = pn.wood, pn.wood, pn.wood > 0 and pn.right or 0
        q.tkTcpNoEars, q.tkMcpNoEars, q.tkTransScrews, q.tkMasterScrews = pn.ears, pn.ears, pn.screws, pn.screws
        q[pn.sel] = 1
        q.tkPatina = dark and pn.wear or 0
        p.tcp_recarm, p.mcp_recarm, p.tcp_keys, p.mcp_keys = h.arm, h.arm, h.keys, h.keys
        p.tcp_knob, p.mcp_knob = h.knob, h.knob
        p.mcp_volthumb, p.mcp_pan, q.tkMcHwKeys = h.cap, "hw", h.side
        p.meter_lying, q.tkPlMeterIn, q.tkPlMeterShort = m.lying, m.inside, m.short
        local plate = metal(pn.metal)
        if plate then
            mat.tcp, mat.mcp = plate, plate
            if pn.trans > 0 then mat.trans = plate end
        end
        local hwm = dark and metal(h.metal) or nil      -- (Light: as it comes, like Light glass)
        if hwm then
            for _, k in ipairs({ "hw_knobs", "hw_caps", "hw_keys", "hw_screws", "hw_brackets" }) do mat[k] = hwm end
        end
    else
        if pn.style == "basic" then
            p.basic, p.tcp_hw, p.mcp_hw = "on", "basic", "basic"
            q.tkTcpBasic, q.tkMcpBasic, q.tkTcpLayBtn, q.tkMcpLayBtn, q.tkNumStyle, q.tkMcpNumStyle = 1, 1, 1, 1, 0, 0
            q.customColorDepthParam = 30
        else
            p.mcp_volthumb = h.fader
        end
        p.tcp_thumb, p.mcp_pan = h.thumb, h.pan
    end
    if pn.style == "basic" or (pn.style == "standard" and h.handle == "dot") then p.mcp_volthumb = "dot" end
    return { id = "dice", look = roll.theme, mood = c.mood,
        parts = p, params = q, materials = mat,
        -- its metals saved under one name, not a new one at every roll
        mat_label = "Surprise" }
end

function dice.name(roll)
    local pn = roll.panels
    local first = dice.accent(roll.colours.accent)[2]
    if pn.style == "plates" then
        if pn.metal then
            first = pn.metal:match("^(%S+)")
        elseif pn.wood > 0 and dice.chance(0.5) then
            first = pn.wood == 1 and "Walnut" or "Teak"
        end
    end
    return first .. " " .. dice.pick(dice.NOUNS[pn.style])
end

function dice.line(roll)
    local pn, h, L = roll.panels, roll.hardware, roll.L
    local out = {}
    if pn.style == "plates" then
        out[1] = (pn.metal or (pn.plate == 2 and "Black" or "Silver")) .. " plates" .. ({ "", ", walnut rails", ", teak rails" })[pn.wood + 1]
        if L.materials.hw_knobs then out[#out + 1] = h.metal:lower() .. " hardware" end
    else
        out[1] = pn.style == "basic" and "Basic panels" or "No plates"
        if pn.trans > 0 then out[#out + 1] = (pn.trans == 1 and "black" or "silver") .. " transport plate" end
    end
    out[#out + 1] = dice.accent(L.parts.accent)[2]:lower() .. " accent"
    if L.mood ~= "Standard" then out[#out + 1] = L.mood:lower() .. " colours" end
    if L.parts.track_lcd ~= "own" then out[#out + 1] = "track LCDs" end
    if L.parts.light_glass == "dark" then out[#out + 1] = "dark glass" end
    local mw = dice.word(L.parts.meter)
    out[#out + 1] = (mw == mw:upper() and mw or mw:lower()) .. " meter"
    return table.concat(out, ", ")
end

function dice.roll()
    local entry = look.current()
    if not entry then
        state.msg = "Load TK Theme Dark or Light first (Options > Themes)."
        return
    end
    local dark = entry.theme ~= "TK Theme Light"
    local old = dice.now and dice.now.theme == entry.theme and dice.now or nil
    local roll = { theme = entry.theme }
    for _, g in ipairs(dice.GROUPS) do
        local key = g[1]
        roll[key] = old and dice.kept[key] and old[key] or dice.make[key](dark)
    end
    roll.name = (old and dice.kept.panels and dice.kept.colours) and old.name or dice.name(roll)
    roll.L = dice.look(roll)
    roll.L.name = roll.name
    roll.line = dice.line(roll)
    dice.now = roll
    dice.face = math.random(1, 6)
    dice.spin = r.time_precise() + 0.45
    state.confirm = nil
end

function dice.try()
    local roll = dice.now
    if not roll then return end
    local before = state.msg
    ready.apply(roll.L)
    if state.msg ~= before and (state.msg or ""):sub(1, #roll.name) == roll.name then
        state.msg = state.msg:gsub("%s+$", "") .. " Share, below, gives its code."
    end
end

-- what a group shows: a preview picture of a part, a finish, a colour or a word, each with its name
function dice.items(roll, key)
    local L, pn, h, m = roll.L, roll.panels, roll.hardware, roll.meters
    local p, out = L.parts, {}
    local function add(t) out[#out + 1] = t end
    if key == "colours" then
        local a = dice.accent(p.accent)
        add({ rgb = roll.theme == "TK Theme Light" and a[4] or a[3], label = a[2] })
        add({ part = "display", v = p.display, label = dice.word(p.display) .. (p.track_lcd ~= "own" and " LCDs" or "") })
    elseif key == "panels" then
        if pn.style == "plates" then
            if pn.metal then
                add({ finish = pn.metal, label = pn.metal })
            else
                add({ part = "tcp_hw", v = pn.plate == 2 and "black" or "silver", label = pn.plate == 2 and "Black" or "Silver" })
            end
            if pn.wood > 0 then add({ finish = pn.wood == 1 and "Walnut" or "Teak", label = pn.wood == 1 and "Walnut" or "Teak" }) end
        else
            add({ part = "tcp_hw", v = pn.style, label = pn.style == "basic" and "Basic" or "No plates" })
        end
        if pn.trans > 0 then add({ finish = L.materials.trans and pn.metal or (pn.trans == 1 and "Black" or "Silver"), label = "Transport" }) end
        if p.light_glass == "dark" then add({ rgb = 0x1C1F24, label = "Dark glass" }) end
    elseif key == "hardware" then
        if pn.style == "plates" then
            add({ part = "tcp_knob", v = h.knob, label = dice.word(h.knob) })
            add({ part = "tcp_keys", v = h.keys, label = dice.word(h.keys) })
            add({ part = "tcp_recarm", v = h.arm, label = dice.word(h.arm) })
            add({ part = "mcp_volthumb", v = h.cap, label = dice.word(h.cap) })
            if L.materials.hw_knobs then add({ finish = h.metal, label = h.metal }) end
        else
            add({ part = "tcp_thumb", v = p.tcp_thumb, label = "Track" })
            add({ part = "mcp_volthumb", v = p.mcp_volthumb, label = "Fader" })
            add({ part = "mcp_pan", v = p.mcp_pan, label = "Pan" })
            if pn.trans > 0 then add({ part = "trans_knob", v = h.knob, label = "Rate" }) end
        end
    else
        add({ part = "meter", v = m.meter, label = dice.word(m.meter) })
        if pn.style == "plates" and m.inside == 1 then
            if m.lying == "lamps" then
                add({ part = "meter", v = "lamps", label = "Lamps" })
            else
                add({ text = m.short == 1 and "Short" or "Long", label = "Lying" })
            end
        end
    end
    return out
end

-- one item th high at x, y with its name under it; measure only (draw false) gives its width
function dice.item(dl, x, y, th, it, draw)
    local image = it.part and parts.image(it.part, it.v)
    local pw, ph = th * 1.2, th
    if image then
        local iw, ih = r.ImGui_Image_GetSize(image)
        local s = math.min(th / ih, th * 1.8 / iw)
        pw, ph = iw * s, ih * s
    elseif it.text then
        pw = r.ImGui_CalcTextSize(ctx, it.text) + 12
    end
    local lw = r.ImGui_CalcTextSize(ctx, it.label)
    local w = math.max(pw, lw)
    if not draw then return w end
    local px, py = x + (w - pw) / 2, y + (th - ph) / 2
    if image then
        r.ImGui_DrawList_AddImage(dl, image, px, py, px + pw, py + ph)
    elseif it.finish then
        -- its ramp, dark at the bottom left to light at the top right: reads as the metal or wood
        local ramp = patina.forge.finish(it.finish).ramp
        local function c(k) return rgba((ramp[k][1] << 16) | (ramp[k][2] << 8) | ramp[k][3]) end
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, px, py, px + pw, py + ph, c(2), c(3), c(2), c(1))
        r.ImGui_DrawList_AddRect(dl, px, py, px + pw, py + ph, rgba(mix(UI.raised, UI.ink, 0.2)), 0, 0, 1)
    elseif it.rgb then
        r.ImGui_DrawList_AddRectFilled(dl, px, py, px + pw, py + ph, rgba(it.rgb), 5)
        r.ImGui_DrawList_AddRect(dl, px, py, px + pw, py + ph, rgba(mix(UI.raised, UI.ink, 0.2)), 5, 0, 1)
    else
        r.ImGui_DrawList_AddRectFilled(dl, px, py, px + pw, py + ph, rgba(UI.raised), 5)
        if it.text then
            local tw, tht = r.ImGui_CalcTextSize(ctx, it.text)
            r.ImGui_DrawList_AddText(dl, px + (pw - tw) / 2, py + (ph - tht) / 2, rgba(UI.ink), it.text)
        end
    end
    r.ImGui_DrawList_AddText(dl, x + (w - lw) / 2, y + th + 3, rgba(UI.soft), it.label)
    return w
end

-- a group's box, as wide as what it shows (its width: dice.group_w); a click keeps it at the
-- next roll, or lets it go again
function dice.group_w(roll, g, th)
    local w = r.ImGui_CalcTextSize(ctx, g[2] .. "   kept")
    local items = 0
    for i, it in ipairs(dice.items(roll, g[1])) do
        items = items + (i > 1 and 10 or 0) + dice.item(nil, 0, 0, th, it, false)
    end
    return math.ceil(math.max(w, items)) + 16
end

function dice.group(roll, g, x, y, w, h, th, spinning)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local key, kept = g[1], dice.kept[g[1]]
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    if r.ImGui_InvisibleButton(ctx, "##dice_" .. key, w, h) then dice.kept[key] = not kept or nil end
    local hover = r.ImGui_IsItemHovered(ctx)
    if hover then
        r.ImGui_SetTooltip(ctx, kept and "Kept at the next roll. Click to roll it again." or "Click to keep these at the next roll.")
    end
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, rgba(mix(UI.glass, UI.raised, 0.4)), 6)
    local edge = kept and UI.accent or (hover and mix(UI.raised, UI.accent, 0.5) or mix(UI.raised, UI.ink, 0.12))
    r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, rgba(edge), 6, 0, kept and 2 or 1)
    local line_h = r.ImGui_GetTextLineHeight(ctx)
    r.ImGui_DrawList_AddText(dl, x + 8, y + 6, rgba(UI.ink), g[2])
    if kept then
        local kw = r.ImGui_CalcTextSize(ctx, "kept")
        r.ImGui_DrawList_AddText(dl, x + w - 8 - kw, y + 6, rgba(UI.accent), "kept")
    end
    if spinning and not kept then return end
    local ix, iy = x + 8, y + 6 + line_h + 5
    for _, it in ipairs(dice.items(roll, key)) do
        local iw = dice.item(dl, ix, iy, th, it, false)
        if ix + iw > x + w - 8 then break end      -- what doesn't fit stays out (a narrow window)
        dice.item(dl, ix, iy, th, it, true)
        ix = ix + iw + 10
    end
end

function dice.die(dl, x, y, size, face)
    r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 3, x + size + 2, y + size + 3, rgba(0x000000, 70), size * 0.2)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + size, y + size, rgba(0xF4F1EA), size * 0.2)
    r.ImGui_DrawList_AddRect(dl, x, y, x + size, y + size, rgba(0xB9B4A8), size * 0.2, 0, 1)
    local pip = face == 1 and 0xD8262E or 0x22252A
    for _, n in ipairs(dice.PIPS[face]) do
        local col, row = (n - 1) % 3, (n - 1) // 3
        r.ImGui_DrawList_AddCircleFilled(dl, x + size * (0.25 + col * 0.25), y + size * (0.25 + row * 0.25), size * (face == 1 and 0.11 or 0.085), rgba(pip))
    end
end

function dice.draw()
    if not begin_card("Surprise me", "dice") then
        r.ImGui_Dummy(ctx, 0, 2)
        return
    end
    local entry = look.current()
    if dice.now and (not entry or dice.now.theme ~= entry.theme) then dice.now = nil end
    local roll = dice.now
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local now = r.time_precise()
    local spinning = dice.spin and now < dice.spin
    local size = 46
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##die", size, size + 4) then dice.roll() end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Roll") end
    local hop = spinning and math.abs(math.sin((dice.spin - now) * 21)) * 5 or 0
    dice.die(dl, x, y + 4 - hop, size, spinning and (math.floor(now * 14) % 6 + 1) or (dice.face or 5))
    r.ImGui_SameLine(ctx, 0, 14)
    r.ImGui_BeginGroup(ctx)
    r.ImGui_PushTextWrapPos(ctx, 0)
    if roll and not spinning then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        r.ImGui_Text(ctx, roll.name)
        r.ImGui_PopStyleColor(ctx)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
        r.ImGui_Text(ctx, roll.line)
        r.ImGui_PopStyleColor(ctx)
    else
        r.ImGui_Text(ctx, roll and "..." or "A look at random, from the theme's own parts.")
        r.ImGui_Text(ctx, "")
    end
    r.ImGui_PopTextWrapPos(ctx)
    if not entry then r.ImGui_BeginDisabled(ctx) end
    if r.ImGui_Button(ctx, roll and "Roll again" or "Roll the dice") then dice.roll() end
    if not entry then r.ImGui_EndDisabled(ctx) end
    if roll then
        r.ImGui_SameLine(ctx)
        if spinning then r.ImGui_BeginDisabled(ctx) end
        if confirm_button("dice_try", "Try it", "Click again to put it on") then dice.try() end
        if spinning then r.ImGui_EndDisabled(ctx) end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Puts it on as a ready-made look. Your sizes, widths and what shows where stay as they are; your own colours go. Undo brings back what you had.\n\nThis takes a minute or two, longer with metals; REAPER waits meanwhile.")
        end
    end
    r.ImGui_EndGroup(ctx)
    if roll then
        r.ImGui_Dummy(ctx, 0, 4)
        -- the groups side by side, each as wide as it needs, on as many rows as it takes
        -- (never below 60 wide: a narrow dock gave items no width, which stops the script)
        local avail = math.max(60, r.ImGui_GetContentRegionAvail(ctx))
        local gap, th, line_h = 10, 40, r.ImGui_GetTextLineHeight(ctx)
        local gh = 6 + line_h + 5 + th + 3 + line_h + 7
        local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
        local gx, gy = 0, 0
        for _, g in ipairs(dice.GROUPS) do
            local gw = math.max(60, math.min(avail, dice.group_w(roll, g, th)))
            if gx > 0 and gx + gw > avail then gx, gy = 0, gy + gh + gap end
            dice.group(roll, g, x0 + gx, y0 + gy, gw, gh, th, spinning)
            gx = gx + gw + gap
        end
        r.ImGui_SetCursorScreenPos(ctx, x0, y0)
        r.ImGui_Dummy(ctx, avail, gy + gh)
    end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("Roll as often as you like: nothing changes until Try it, which puts it on as a ready-made look (a minute or two). Click a group to keep it at the next roll. Undo, on this page, brings back what you had; Share gives the code of what's on.")
    r.ImGui_EndChild(ctx)
    r.ImGui_Dummy(ctx, 0, 2)
end

local function draw_signatures()
    if begin_card("Ready-made looks", "ready") then
        hint_text("Each sets the whole look: parts, plates, materials, hardware and colours. Your sizes, widths and what shows where stay as they are. Undo brings back what you had.")
        r.ImGui_Dummy(ctx, 0, 2)
        ready.grid(150, 10, function(L, w)
            if ready.tile(L, w, true, ready.is_on(L)) then ready.apply(L) end
        end)
        r.ImGui_EndChild(ctx)
    end
    r.ImGui_Dummy(ctx, 0, 2)
end

local function draw_presets()
    hint_text("A preset holds every setting, colour, the colour processing, chosen actions, the look, the meter type and the fader handle. Track heights belong to a project, and the metronome light at startup and the menu bar stay as they are.")
    r.ImGui_Dummy(ctx, 0, 2)
    dice.draw()
    draw_signatures()
    draw_share()
    r.ImGui_Dummy(ctx, 0, 2)
    if begin_card("Save as a new preset", "ps") then
        row_label("Name")
        r.ImGui_SetNextItemWidth(ctx, CONTROL_W)
        local changed, name = r.ImGui_InputText(ctx, "##preset_name", state.preset_name or "")
        if changed then state.preset_name = name end
        if IS_WINDOWS then
            row_label("With dark mode colours")
            if toggle("preset_dark_save", state.preset_dark_save) then state.preset_dark_save = not state.preset_dark_save end
        end
        r.ImGui_SetCursorPosX(ctx, LABEL_W)
        if r.ImGui_Button(ctx, "Save preset") then
            local clean = (state.preset_name or ""):gsub('[\\/:*?"<>|]', ""):match("^%s*(.-)%s*$")
            if clean == "" then
                state.msg = "Give the preset a name first."
            elseif read_all(preset_path(clean)) then
                state.msg = 'There already is a preset "' .. clean .. '". Use its Overwrite button, or choose another name.'
            elseif save_preset(clean, state.preset_dark_save) then
                state.preset_name = ""
                state.msg = 'Saved "' .. clean .. '".'
            else
                state.msg = "Could not write the preset."
            end
        end
        r.ImGui_EndChild(ctx)
    end
    r.ImGui_Dummy(ctx, 0, 2)
    if begin_card("Presets", "pl") then
        local names = preset_names()
        if #names == 0 then hint_text("No presets yet.") end
        if IS_WINDOWS and #names > 0 then
            row_label("Load dark mode colours too")
            if toggle("preset_dark_load", state.preset_dark_load) then state.preset_dark_load = not state.preset_dark_load end
            r.ImGui_SetCursorPosX(ctx, LABEL_W)
            hint_text("Only for a preset saved with them. They apply to all of REAPER, after a restart.")
            r.ImGui_Dummy(ctx, 0, 2)
        end
        for i, name in ipairs(names) do
            r.ImGui_PushID(ctx, "preset" .. i)
            row_label(name)
            if r.ImGui_Button(ctx, "Load") then load_preset(name, state.preset_dark_load) end
            r.ImGui_SameLine(ctx)
            if confirm_button("over" .. i, "Overwrite", "Click again to overwrite") then
                state.msg = save_preset(name, state.preset_dark_save) and ('Saved "' .. name .. '".') or "Could not write the preset."
            end
            r.ImGui_SameLine(ctx)
            if confirm_button("del" .. i, "Delete", "Click again to delete") then
                os.remove(preset_path(name))
                state.presets = nil
                state.msg = 'Deleted "' .. name .. '".'
            end
            r.ImGui_PopID(ctx)
        end
        r.ImGui_Dummy(ctx, 0, 2)
        hint_text("To share a preset, copy its file from " .. preset_dir .. ". A copied file shows up the next time this window opens.")
        r.ImGui_EndChild(ctx)
    end
    draw_undo_card()
end

local function draw_reset()
    state.back.draw()
    if begin_card("Factory reset", "f") then
        hint_text("Puts every setting, colour, transport button and chosen action back to how the theme comes, and removes the metronome line from __startup.lua.")
        if IS_WINDOWS then
            row_label("Also dark mode colours")
            if toggle("factory_dark", state.factory_dark) then state.factory_dark = not state.factory_dark end
            r.ImGui_SetCursorPosX(ctx, LABEL_W)
            hint_text("Back to REAPER's original ones: lists turn grey again. Dark mode itself stays as it is.")
        end
        if confirm_button("factory", "Reset to factory settings", "Click again to reset everything") then
            factory_reset()
        end
        r.ImGui_EndChild(ctx)
    end
    draw_undo_card()
end

-- ---------------------------------------------------------------- look

-- REAPER keeps layout settings per theme name, so they go along to the new look, and so
-- does the colour setting. Colours you set yourself stay with each look. choices, from a
-- preset, go into the new look's zip too; own_colours: the caller sets the colours itself.
function look.switch(entry, forced, choices, own_colours)
    local from = look.current()
    if from == entry then return true end
    if not forced and parts.colours_unsaved() then
        state.msg = "Save or undo your colour changes first: they belong to this look."
        return false
    end
    local carry = from and not own_colours and look.current_mood(from)
    local folder = r.GetResourcePath() .. "/ColorThemes/"
    local zip, loose = folder .. entry.theme .. ".ReaperThemeZip", folder .. entry.theme .. ".ReaperTheme"
    if not Zip.root(zip) then
        state.msg = "This look isn't installed: " .. entry.theme .. "."
        return false
    end
    if not read_all(loose) then
        local factory = read_all(here .. "dist/" .. entry.theme .. ".factory.ReaperTheme")
        if factory then write_all(loose, factory) end
    end
    local fresh = parts.more_fresh(zip)
    local coming = {}
    for _, choice in ipairs(choices or {}) do coming[choice[1]] = true end
    local before, made = {}, 0
    for part, variant in pairs(parts.chosen) do before[part] = variant end
    local ok, err = Zip.batch(zip, function()
        made = parts.write_choices(choices or {}, zip)
        parts.settle(zip)
        if patina and patina.forge and patina.forge.hw_into and patina.forge.hw_into(zip) then parts.settle(zip) end
        return true
    end)
    parts.keep_own = nil
    if not ok then
        for part in pairs(parts.chosen) do parts.chosen[part] = before[part] end
        made = 0
        if choices and #choices > 0 then state.msg = "Could not change the theme file: " .. tostring(err) .. "." end
    end
    if made > 0 then parts.save() end
    look.apply_icons(entry)
    -- this look's own fonts and blend modes, after an update; then as they are now
    parts.more_restore(zip, fresh)
    parts.more_remember(zip)

    local on_look, values, processing, layouts = look.current(), {}, {}, {}
    if on_look then
        for _, n in ipairs(order) do
            if not LIVE[n] then values[n] = math.floor(P[n].value) end
        end
        for _, id in ipairs(processing_ids()) do
            local name, _, value = r.ThemeLayout_GetParameter(id)
            if name then processing[id] = math.floor(value) end
        end
        for _, section in ipairs({ "tcp", "master_tcp", "envcp", "trans" }) do
            local ok, name = r.ThemeLayout_GetLayout(section, -1)
            if ok and name ~= "" then layouts[section] = name end
        end
    end

    r.PreventUIRefresh(1)
    r.OpenColorThemeFile(read_all(loose) and loose or zip)
    changed_colours, factory_colours = {}, nil
    load_params()
    for n, v in pairs(values) do set_param(n, v, true) end
    for id, v in pairs(processing) do r.ThemeLayout_SetParameter(id, v, true) end
    for section, name in pairs(layouts) do r.ThemeLayout_SetLayout(section, name) end
    look.own_colours()
    r.PreventUIRefresh(-1)
    load_params()
    refresh_palette()
    if look.current() == entry then
        restore_my_colours()
        if carry then
            look.apply_mood(entry, carry, look.mood_owned(entry))
        elseif not own_colours then
            look.refresh_mood(entry)
        end
    end
    repaint_after_colour()
    if not dark.dirty then load_dark() end
    -- the other look's theme has your name on its plate too, and your wear
    plate_name.ensure()
    patina.ensure()
    patina.forge.ensure()
    return true
end

look.invert_keys = { col_arrangebg = true, col_tr1_bg = true, col_gridlines2 = true, col_gridlines3 = true,
    col_gridlines = true, col_cursor = true }
look.mood_keys = { col_arrangebg = true, col_tracklistbg = true, col_tr1_bg = true, col_gridlines2 = true, col_gridlines3 = true,
    col_gridlines = true, col_mixerbg = true, genlist_bg = true, genlist_selbg = true }

-- colours from the Colours page or a preset stay with a look, which can look like a
-- look that didn't change all the way, so this page says so
-- whether all that differs from the look's own is what a colour setting changes
function look.only_mood_colours()
    -- what a colour setting changes: a page row whose first key it has (with the row's other
    -- keys, the even tracks), and ARRANGE_EXTRA
    if not look.set_keys then
        look.set_keys = {}
        for _, group in ipairs(COLOUR_GROUPS) do
            for _, item in ipairs(group[2]) do
                if look.mood_keys[item[2][1]] or look.invert_keys[item[2][1]] then
                    for _, key in ipairs(item[2]) do look.set_keys[key] = true end
                end
            end
        end
        for _, key in ipairs(ARRANGE_EXTRA) do look.set_keys[key] = true end
    end
    local only = true
    colour_keys(function(key)
        local factory = factory_colour(key)
        if only and factory and not look.set_keys[key] and factory ~= r.GetThemeColor(key, 0) & 0xFFFFFF then only = false end
    end)
    return only
end

function look.has_own_colours()
    local own = false
    colour_keys(function(key)
        local factory = factory_colour(key)
        if factory and factory ~= r.GetThemeColor(key, 0) & 0xFFFFFF then own = true end
    end)
    return own
end

-- Colour settings: the look's own background colours, warmer, cooler or without colour,
-- keeping how light they are. Each has a hue and a saturation (per look) of its own, in HSL:
-- a dark colour then turns as warm or cool as a light one (a factor on red and blue barely
-- moved Dark's near-black backgrounds). They live in the colour file like any other colour,
-- and presets keep them.
local MOODS = { { "Standard" }, { "Warm", hue = 34, dark = 0.26, light = 0.42 }, { "Cool", hue = 214, dark = 0.30, light = 0.42 },
    { "Neutral", hue = 0, dark = 0, light = 0 } }
-- Inverted is a switch over them: each has a twin with the other look's arrange, in that
-- colour setting ("Inverted" is Standard's, the name it had when it was a setting of its own)
for i = 1, 4 do
    local m = MOODS[i]
    local twin = { i == 1 and "Inverted" or (m[1] .. " inverted"), hue = m.hue, dark = m.dark, light = m.light, invert = true }
    m.twin, twin.twin, m.base, twin.base = twin, m, m, m
    MOODS[#MOODS + 1] = twin
end
local MOOD_KEYS = look.mood_keys

function look.mood_named(name)
    for _, m in ipairs(MOODS) do
        if m[1] == name then return m end
    end
end

local function hue_rgb(p, q, t)
    if t < 0 then t = t + 1 elseif t > 1 then t = t - 1 end
    if t < 1 / 6 then return p + (q - p) * 6 * t end
    if t < 1 / 2 then return q end
    if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
    return p
end

function look.mood_colour(native, mood, amount)
    if not mood.hue then return native end
    local rgb = native_to_rgb(native)
    local R, G, B = (rgb >> 16 & 255) / 255, (rgb >> 8 & 255) / 255, (rgb & 255) / 255
    local l = (math.max(R, G, B) + math.min(R, G, B)) / 2     -- the lightness stays
    local s, h = amount, mood.hue / 360
    local out
    if s == 0 then
        local v = math.floor(l * 255 + 0.5)
        out = v << 16 | v << 8 | v
    else
        local q = l < 0.5 and l * (1 + s) or l + s - l * s
        local p = 2 * l - q
        local function ch(t) return math.max(0, math.min(255, math.floor(hue_rgb(p, q, t) * 255 + 0.5))) end
        out = ch(h + 1 / 3) << 16 | ch(h) << 8 | ch(h - 1 / 3)
    end
    return rgb_to_native(out)
end

-- the saturation: Dark's backgrounds need a little more to show as much
function look.mood_amount(entry, mood)
    if not mood.hue then return 0 end
    return entry.name == "Dark" and mood.dark or mood.light
end

-- the same for the other look's arrange (Inverted): its own amount
function look.other_amount(entry, mood)
    if not mood.hue then return 0 end
    return entry.name == "Dark" and mood.light or mood.dark
end

-- the other look's colours as it comes, from the file a factory reset uses
look.other_colours = {}
function look.other_colour(entry, key)
    local other = entry.name == "Dark" and look.list[2] or look.list[1]
    local colours = look.other_colours[other.theme]
    if not colours then
        colours = {}
        local text = read_all(here .. "dist/" .. other.theme .. ".factory.ReaperTheme") or ""
        for name, value in text:gmatch("([%w_]+)=(-?%d+)") do colours[name] = file_to_native(tonumber(value) & 0xFFFFFF) end
        look.other_colours[other.theme] = colours
    end
    return colours[key]
end

-- calls fn for each colour setting a mood changes, with its colour in that mood. All of
-- them, in every mood: Inverted's have to go back when another is chosen
function look.each_mood_colour(entry, mood, fn)
    for _, group in ipairs(COLOUR_GROUPS) do
        for _, item in ipairs(group[2]) do
            local key = item[2][1]
            local factory = (MOOD_KEYS[key] or look.invert_keys[key]) and factory_colour(key)
            if factory then
                local value = look.mood_colour(factory, MOOD_KEYS[key] and mood or MOODS[1], look.mood_amount(entry, mood))
                if mood.invert and look.invert_keys[key] then
                    -- the other look's arrange, in this colour setting
                    local other = look.other_colour(entry, key)
                    value = other and look.mood_colour(other, MOOD_KEYS[key] and mood or MOODS[1], look.other_amount(entry, mood)) or factory
                end
                fn(item, value)
            end
        end
    end
    for _, key in ipairs(ARRANGE_EXTRA) do
        local factory = factory_colour(key)
        if factory then fn({ key, { key } }, mood.invert and look.other_colour(entry, key) or factory) end
    end
end

function look.current_mood(entry)
    for _, mood in ipairs(MOODS) do
        local same = true
        look.each_mood_colour(entry, mood, function(item, value)
            if r.GetThemeColor(item[2][1], 0) & 0xFFFFFF ~= value & 0xFFFFFF then same = false end
        end)
        if same then return mood end
    end
    return nil
end

-- A colour setting goes along to the other look, in that look's version of it. Which one
-- is on is kept with the colours it gave, so they can be told from colours you set yourself.
function look.mood_file(entry)
    return r.GetResourcePath() .. "/Data/TK Theme/mood_" .. entry.name .. ".txt"
end

-- the colours a colour setting may have given this look: any of them now, or the last one
-- chosen, over an accent or darkness since changed. Anything else you set yourself.
function look.mood_owned(entry)
    local owned = {}
    local function add(key, value)
        owned[key] = owned[key] or {}
        owned[key][value & 0xFFFFFF] = true
    end
    for _, mood in ipairs(MOODS) do
        look.each_mood_colour(entry, mood, function(item, value)
            for _, key in ipairs(item[2]) do add(key, value) end
        end)
    end
    for key, value in (read_all(look.mood_file(entry)) or ""):gmatch("[\r\n]([%w_]+)=(%w+)") do
        local v = value == "base" and factory_colour(key) or tonumber(value)
        if v then add(key, v) end
    end
    return owned
end

-- owned: only colours in it change, so your own stay
function look.apply_mood(entry, mood, owned)
    local lines = { "mood=" .. mood[1] }
    look.each_mood_colour(entry, mood, function(item, value)
        if owned then
            for _, key in ipairs(item[2]) do
                if not (owned[key] and owned[key][r.GetThemeColor(key, 0) & 0xFFFFFF]) then return end
            end
        end
        set_colour(item, value)
        for _, key in ipairs(item[2]) do
            local base = (factory_colour(key) or -1) == value & 0xFFFFFF
            lines[#lines + 1] = key .. "=" .. (base and "base" or (value & 0xFFFFFF))
        end
    end)
    repaint_after_colour()
    if not save_colours() then return false end
    r.RecursiveCreateDirectory(r.GetResourcePath() .. "/Data/TK Theme", 0)
    write_all(look.mood_file(entry), table.concat(lines, "\n") .. "\n")
    return true
end

-- without a colour setting to bring along: the last one of this look, if its colours are
-- still what it gave
function look.refresh_mood(entry)
    local text = read_all(look.mood_file(entry))
    local name = text and text:match("^mood=([^\r\n]+)")
    local mood
    for _, m in ipairs(MOODS) do
        if m[1] == name then mood = m end
    end
    if not mood or mood == MOODS[1] or look.current_mood(entry) == mood then return end
    for key, value in text:gmatch("[\r\n]([%w_]+)=(%w+)") do
        local want = value == "base" and factory_colour(key) or tonumber(value)
        if r.GetThemeColor(key, 0) & 0xFFFFFF ~= want then return end
    end
    look.apply_mood(entry, mood)
end

-- Runs fn, which changes the look's own colours (darkness, say), and puts the colour
-- setting that was on back over them; your own colours are then noted against the new ones.
function look.keep_mood(fn, ...)
    local entry = look.current()
    local mood = entry and look.current_mood(entry)
    local res = table.pack(fn(...))
    if res[1] == false then return table.unpack(res, 1, res.n) end
    parts.forget_factory()
    if entry and look.current() == entry and mood and mood ~= MOODS[1] then
        look.apply_mood(entry, mood)
    elseif look.current() then
        remember_colours()
    end
    return table.unpack(res, 1, res.n)
end

local function draw_moods(current)
    local active = look.current_mood(current)
    local inverted = active and active.invert or false
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Colour setting", "lkm") then return end
    local left = r.ImGui_GetCursorPosX(ctx)
    for i = 1, 4 do
        local mood = inverted and MOODS[i].twin or MOODS[i]
        if i > 1 then state.next_to(90, 6, left) end
        local on = mood == active
        local sample
        if inverted then
            sample = look.other_colour(current, "col_tr1_bg")
            sample = sample and look.mood_colour(sample, mood, look.other_amount(current, mood))
        else
            sample = factory_colour("col_tr1_bg")
            sample = sample and look.mood_colour(sample, mood, look.mood_amount(current, mood))
        end
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(on and mix(UI.raised, UI.accent, 0.55) or sample and native_to_rgb(sample) or UI.raised))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        local clicked = r.ImGui_Button(ctx, mood.base[1] .. "##mood", 90, 30)
        r.ImGui_PopStyleColor(ctx, 2)
        if clicked and not on then
            state.msg = look.apply_mood(current, mood) and (mood[1] .. " is on.") or "Could not write the theme file."
        end
    end
    -- the switch: the other look's arrange, in the colour setting that is on (Standard if none)
    state.next_to(100, 16, left)
    r.ImGui_SetCursorPosY(ctx, r.ImGui_GetCursorPosY(ctx) + 5)
    local changed, inv = r.ImGui_Checkbox(ctx, "Inverted##moodinv", inverted)
    if changed then
        local base = active and active.base or MOODS[1]
        local mood = inv and base.twin or base
        state.msg = look.apply_mood(current, mood) and (inv and ("Inverted: " .. (current.name == "Dark" and "Light" or "Dark") .. "'s arrange, " .. base[1] .. ".")
            or (base[1] .. " is on.")) or "Could not write the theme file."
    end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("The colours REAPER draws itself: arrange, grid, mixer background and lists. Inverted switches to the other look's arrange, in the colour setting you pick.")
    r.ImGui_EndChild(ctx)
end

-- the accent's own colour per look, for its button
-- orange shows as Amber, the name of the display it goes with (its id stays: presets, codes)
local ACCENTS = { { "blue", "Blue", 0x36B9FF, 0x0A7FD0 }, { "orange", "Amber", 0xFF9F2E, 0xC96A00 }, { "violet", "Violet", 0xB388FF, 0x6A3FD6 }, { "red", "Red", 0xE8303A, 0xC41A24 }, { "green", "Green", 0x3FD88A, 0x1F9A57 }, { "graphite", "Graphite", 0xA8AEB8, 0x5C6370 } }

local DISPLAYS = { { "standard", "Standard" }, { "ice", "Ice" }, { "amber", "Amber" }, { "green", "Green" }, { "red", "Red" }, { "blue", "Blue" }, { "violet", "Violet" } }
parts.variants = { accent = ACCENTS, display = DISPLAYS,
    track_lcd = { { "own", "As now" }, { "display", "Display colour" }, { "full", "Like the transport" } },
    time_font = { { "standard", "Standard" }, { "lcd", "LCD" } } }
parts.text_buttons = { track_lcd = true, time_font = true, ruler_font = true }

-- The transport's time in an LCD font (Transport page, Time display): TK LCD, DSEG14 Classic Bold
-- by keshikan with its glyphs at 65.5% of its line (tk_theme_lcd_font.py: REAPER picks the time's
-- line height itself, and DSEG's digits fill the whole line), free under the SIL Open Font License (dist/fonts, licence beside it). A theme can't
-- bring a font, so a button puts it in the user's own font folder (no admin rights); REAPER
-- sees it after a restart. trans_font is the transport's own font: only the big time changes
parts.TIME_FONT_FILE = "TKLCD-Bold.ttf"
parts.TIME_FONT_LCD = "ECFFFFFF000000000000000000000000BC0200000000000003020122544B204C4344000000000000000000000000000000000000000000000000000061"
function parts.font_dirs()
    local test = os.getenv("TK_TEST_FONT_DIR")
    if test then return { test } end
    local home = os.getenv("HOME") or os.getenv("USERPROFILE") or ""
    if IS_WINDOWS then
        return { (os.getenv("LOCALAPPDATA") or (home .. "\\AppData\\Local")) .. "\\Microsoft\\Windows\\Fonts",
                 (os.getenv("WINDIR") or "C:\\Windows") .. "\\Fonts" }
    elseif r.GetOS():find("OSX", 1, true) or r.GetOS():find("mac", 1, true) then
        return { home .. "/Library/Fonts", "/Library/Fonts" }
    end
    return { home .. "/.local/share/fonts", home .. "/.fonts", "/usr/share/fonts/truetype", "/usr/local/share/fonts" }
end

function parts.time_font_installed()
    for _, dir in ipairs(parts.font_dirs()) do
        local f = io.open(dir .. "/" .. parts.TIME_FONT_FILE, "rb")
        if f then f:close() return true end
    end
    return false
end

-- the colour file's line for a choice: Standard is the look's own (its factory colour file),
-- and LCD only where the font is installed (a preset from another computer keeps Standard)
function parts.time_font_keys(variant, zip)
    if variant == "lcd" and parts.time_font_installed() then return "trans_font=" .. parts.TIME_FONT_LCD .. "\n" end
    local theme = (zip or parts.zip_path()):match("([^\\/]+)%.ReaperThemeZip$") or ""
    local own = (read_all(here .. "dist/" .. theme .. ".factory.ReaperTheme") or ""):match("[\r\n]trans_font=(%x+)")
    return own and ("trans_font=" .. own .. "\n") or nil
end

function parts.install_time_font()
    local data = read_all(here .. "dist/fonts/" .. parts.TIME_FONT_FILE)
    if not data then return nil, "the font file is missing from TK Theme's folder" end
    local dir = parts.font_dirs()[1]
    r.RecursiveCreateDirectory(dir, 0)
    local path = dir .. (IS_WINDOWS and "\\" or "/") .. parts.TIME_FONT_FILE
    if not write_all(path, data) then return nil, "could not write " .. path end
    if IS_WINDOWS then
        -- registered for this user only, as Windows' own "Install" does without admin rights
        r.ExecProcess('reg add "HKCU\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Fonts" /v "TK LCD Bold (TrueType)" /t REG_SZ /d "'
            .. path .. '" /f', 10000)
    elseif not (r.GetOS():find("OSX", 1, true) or r.GetOS():find("mac", 1, true)) then
        r.ExecProcess('fc-cache -f "' .. dir .. '"', 30000)
    end
    state.time_font_fresh = true
    return true
end

-- Transport page, Time display: Install first, then Standard or LCD
state.draw_timefont = function(item, id)
    if not look.current() then return end
    row_label(item.label)
    local chosen = parts.chosen.time_font or parts.default.time_font
    if not parts.time_font_installed() then
        r.ImGui_PushID(ctx, id)
        if r.ImGui_Button(ctx, "Install LCD font") then
            local ok, err = parts.install_time_font()
            state.msg = ok and "LCD font installed: choose LCD here. If the time keeps the standard font, restart REAPER." or ("Could not install the font: " .. tostring(err) .. ".")
        end
        r.ImGui_PopID(ctx)
        hint_text("TK LCD, made from DSEG14 by keshikan (free, SIL Open Font License): the transport's time as on a hardware display. It goes into your own font folder, no admin rights needed. Usually it works at once; otherwise after restarting REAPER.")
        if chosen == "lcd" then
            hint_text("LCD is chosen (by a preset or code), but the font isn't installed here: the time shows the standard font.")
        end
        return
    end
    local picked = parts.buttons(id, "time_font", parts.variants.time_font, chosen)
    if picked and parts.choose("time_font", picked) then state.msg = "Time display changed." end
    if state.time_font_fresh then
        hint_text("Installed just now: if LCD shows the standard font, restart REAPER.")
    end
    hint_text("LCD: TK LCD (from DSEG14), as on a hardware display. Only the big time; the selection and BPM keep the theme's font. The font has no square brackets, which REAPER puts around the play state. Reloads the theme.")
end

-- Accent colour, display, track LCDs and darkness (all the Look page's choices but the look
-- itself; darkness since 2026-12-03) are picked first and applied together: one rebuild,
-- however many of them change. What Apply will bring shows at once, the accent or display that
-- goes along with the track LCDs too (parts.couple)
parts.pending = {}
parts.PENDING = { "accent", "display", "track_lcd", "shade" }
function parts.shown(part)
    return parts.pending[part] or parts.chosen[part] or parts.default[part]
end

function parts.stage(part, variant)
    local p = parts.pending
    p[part] = variant
    if part ~= "shade" and parts.shown("track_lcd") ~= "own" then
        if part == "accent" then
            p.display = parts.ACCENT_LCD[variant] or p.display
        else
            p.accent = parts.LCD_ACCENT[parts.shown("display")] or p.accent
        end
    end
    for _, k in ipairs(parts.PENDING) do
        if p[k] == (parts.chosen[k] or parts.default[k]) then p[k] = nil end
    end
end

-- the accent, display and track LCDs waiting, as choices, and whether they show nothing (the
-- track LCDs while the display is Standard): those are only noted
function parts.pending_list()
    local p, list = parts.pending, {}
    for _, k in ipairs(parts.PENDING) do
        if p[k] then list[#list + 1] = { k, p[k] } end
    end
    local mode = p.track_lcd or parts.chosen.track_lcd or parts.default.track_lcd
    local shown = p.display or parts.chosen.display or parts.default.display
    return list, #list == 1 and p.track_lcd ~= nil and not parts.lcd_on() and (mode == "own" or shown == "standard")
end

function parts.apply_pending()
    local p = parts.pending
    local list, noted = parts.pending_list()
    if #list == 0 then return false end
    if noted then
        parts.chosen.track_lcd = p.track_lcd
        parts.save()
        parts.pending = {}
        return true
    end
    local ok = look.keep_mood(parts.choose_many, list)
    if ok then parts.pending = {} end
    return ok
end

-- what waits for Apply on the Look page, by name ("accent Red", ...), or nil when nothing does
function parts.pending_names()
    local p = parts.pending
    if not (p.accent or p.display or p.track_lcd or p.shade) then return nil end
    local function label(list, key)
        for _, c in ipairs(list) do if c[1] == key then return c[2] end end
        return key
    end
    local names = {}
    if p.accent then names[#names + 1] = "accent " .. label(ACCENTS, p.accent) end
    if p.display then names[#names + 1] = "display " .. label(DISPLAYS, p.display) end
    if p.track_lcd then names[#names + 1] = "track LCDs " .. label(parts.variants.track_lcd, p.track_lcd) end
    if p.shade then names[#names + 1] = "darkness " .. label(parts.variants.shade, p.shade) end
    return names
end

-- everything that waits for Apply, the Look page's and the Materials page's, or nil. The one
-- Apply is in the bar at the bottom of the window (Search.footer), so it's there on every page:
-- below the Materials page it was missed (eddieC, 2026-12-02)
function parts.waiting()
    if not look.current() then return nil end
    local names = {}
    for _, n in ipairs(parts.pending_names() or {}) do names[#names + 1] = n end
    for _, n in ipairs(patina.forge.waiting()) do names[#names + 1] = n end
    return #names > 0 and names or nil
end

-- with something waiting on both pages, the theme is written and reloaded once for all of it
function parts.apply_all()
    local names = parts.waiting()
    if not names then return end
    if not parts.save_colours() then return end
    local list, noted = parts.pending_list()
    local materials = #patina.forge.waiting() > 0
    local ok = true
    if #list > 0 and not noted and materials then
        ok = look.keep_mood(function()
            local done = false
            parts.together(function()
                done = parts.choose_many(list)
                if done ~= false then
                    parts.pending = {}
                    patina.forge.apply()
                end
            end)
            return done
        end)
    else
        if #list > 0 then ok = parts.apply_pending() end
        if ok ~= false and materials then patina.forge.apply() end
    end
    if ok ~= false then state.msg = "Applied: " .. table.concat(names, ", ") .. "." end
end

function parts.drop_waiting()
    parts.pending = {}
    patina.forge.discard()
end

-- closing the window with something not applied: asked first, as the choice was lost without
-- a word (2026-11-23: "the accent is forgotten on reopening")
function parts.draw_close_ask()
    local id = "Not applied yet##closeask"
    if state.ask_close then
        r.ImGui_OpenPopup(ctx, id)
        state.ask_close = nil
    end
    if not r.ImGui_BeginPopupModal(ctx, id, nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then return end
    local names, colours = parts.waiting(), parts.colours_unsaved()
    if not names and not colours then
        r.ImGui_CloseCurrentPopup(ctx)
        r.ImGui_EndPopup(ctx)
        return
    end
    r.ImGui_PushTextWrapPos(ctx, 460)
    if names then r.ImGui_Text(ctx, "Not applied yet: " .. table.concat(names, ", ") .. ".") end
    if colours then r.ImGui_Text(ctx, "Your colour changes are not saved yet.") end
    r.ImGui_PopTextWrapPos(ctx)
    r.ImGui_Text(ctx, names and "Without Apply these choices are lost when the window closes."
        or "Without saving they are lost when the theme is loaded again.")
    r.ImGui_Dummy(ctx, 0, 6)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(UI.accent))
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.base))
    local apply = r.ImGui_Button(ctx, names and "Apply and close" or "Save and close", 130, 28)
    r.ImGui_PopStyleColor(ctx, 2)
    r.ImGui_SameLine(ctx, 0, 6)
    local drop = r.ImGui_Button(ctx, names and "Close without applying" or "Close without saving", 170, 28)
    r.ImGui_SameLine(ctx, 0, 6)
    local stay = r.ImGui_Button(ctx, "Keep open", 90, 28)
    if apply then
        -- the rebuild waits for "Rebuilding theme..." (busy queue); the window closes after it
        -- (not saved: the window stays, with why in the bar)
        if parts.save_colours() then
            if names then parts.apply_all() end
            state.close_after = true
        end
        r.ImGui_CloseCurrentPopup(ctx)
    elseif drop then
        parts.drop_waiting()
        if colours then parts.undo_colours() end
        state.close_after = true
        r.ImGui_CloseCurrentPopup(ctx)
    elseif stay then
        r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
end

function parts.draw_apply(id)
    local names = parts.pending_names()
    if not names then return end
    r.ImGui_Dummy(ctx, 0, 4)
    local undo = r.ImGui_Button(ctx, "Cancel##cancel" .. id, 70, 28)
    r.ImGui_SameLine(ctx, 0, 8)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.accent))
    r.ImGui_Text(ctx, "Waiting: " .. table.concat(names, ", ") .. ". Press Apply at the bottom.")
    r.ImGui_PopStyleColor(ctx)
    if undo then parts.pending = {} end
end

local function draw_display()
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Display", "lkv") then return end
    local picked = parts.buttons("display", "display", DISPLAYS, parts.shown("display"))
    if picked then parts.stage("display", picked) end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("The transport's glass in one colour, as on hardware. Standard follows the accent colour.")
    r.ImGui_Dummy(ctx, 0, 4)
    r.ImGui_Text(ctx, "Track LCDs")
    local lcd = parts.buttons("track_lcd", "track_lcd", parts.variants.track_lcd, parts.shown("track_lcd"))
    if lcd then parts.stage("track_lcd", lcd) end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("The display windows of the track panels and the mixer. Display colour: in the display's colour, and the accent goes with the display (Ice with Graphite; Standard keeps your accent). Like the transport: their buttons in it too, dimmed when off. Unselected tracks dimmed: General page, Displays.")
    parts.draw_apply("display")
    r.ImGui_EndChild(ctx)
end

local SHADES = { { "standard", "Standard" }, { "black", "Black" } }
parts.variants.shade = SHADES      -- its name in the bar (parts.pending_names)

-- Light by day, Dark by night: the watcher switches when the schedule turns
local function draw_auto()
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Day and night", "lka") then return end
    local on = Auto.on()
    row_label("Switch by the time of day")
    if toggle("auto_on", on) then
        on = not on
        Auto.enable(on)
        if on then
            start_watcher()
            state.msg = "Day and night is on: the look follows the time of day."
        end
    end
    local light, dark = Auto.times()
    for _, t in ipairs({ { "light", "Light from", light }, { "dark", "Dark from", dark } }) do
        local key, label, minute = t[1], t[2], t[3]
        row_label(label)
        r.ImGui_SetNextItemWidth(ctx, 70)
        local shown = state["auto_" .. key] or string.format("%02d:%02d", minute // 60, minute % 60)
        local changed, text = r.ImGui_InputText(ctx, "##auto_" .. key, shown)
        if changed then state["auto_" .. key] = text end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then
            if Auto.set_time(key, state["auto_" .. key]) then
                state.msg = label .. " " .. select(2, Auto.parse(state["auto_" .. key])) .. "."
            else
                state.msg = "Not a time: use hours and minutes, like 08:00 or 19:30."
            end
            state["auto_" .. key] = nil
        end
    end
    row_label("Note it in the console")
    local notify = r.GetExtState(Auto.SECTION, "notify") ~= "0"
    if toggle("auto_notify", notify) then r.SetExtState(Auto.SECTION, "notify", notify and "0" or "1", true) end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("Switches Light and Dark at these times, never while REAPER plays or records. Needs \"Metronome and grid at startup\" on the Transport page.")
    if on and light == dark then
        hint_text("Light and Dark start at the same time, so nothing switches.")
    end
    r.ImGui_EndChild(ctx)
end

local function draw_shade()
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Darkness", "lks") then return end
    local picked = parts.buttons("shade", "shade", SHADES, parts.shown("shade"))
    if picked then parts.stage("shade", picked) end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("Black takes the arrange, lanes, lists, mixer and MIDI editor close to black.")
    parts.draw_apply("shade")
    r.ImGui_EndChild(ctx)
end

local function draw_accents(current)
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Accent colour", "lka") then return end
    local chosen = parts.shown("accent")
    local left = r.ImGui_GetCursorPosX(ctx)
    for i, accent in ipairs(ACCENTS) do
        if i > 1 then state.next_to(90, 6, left) end
        local colour = current.name == "Dark" and accent[3] or accent[4]
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(colour))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), rgba(mix(colour, 0xFFFFFF, 0.15)))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(current.name == "Dark" and 0x0A1115 or 0xFFFFFF))
        local clicked = r.ImGui_Button(ctx, accent[2] .. "##accent", 90, 30)
        r.ImGui_PopStyleColor(ctx, 3)
        if accent[1] == chosen then
            local x, y = r.ImGui_GetItemRectMin(ctx)
            local x2, y2 = r.ImGui_GetItemRectMax(ctx)
            r.ImGui_DrawList_AddRect(r.ImGui_GetWindowDrawList(ctx), x - 2, y - 2, x2 + 2, y2 + 2, rgba(UI.ink), 3, 0, 2)
            if parts.pending.accent == accent[1] then
                parts.wait_badge(x2, y)
                if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Picked: waits for Apply, at the bottom of the window.") end
            end
        elseif clicked then
            parts.stage("accent", accent[1])
        end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    hint_text("The colour of what's on: selections, FX, highlights, meters. Mute, solo, record and play keep theirs.")
    parts.draw_apply("accent")
    r.ImGui_EndChild(ctx)
end

-- the icon package: installed or not, looked up now and then, and put in when it comes while
-- this window is open (else at its next opening)
function parts.draw_icons()
    r.ImGui_Dummy(ctx, 0, 2)
    if not begin_card("Toolbar icons", "lkt") then return end
    local now = r.time_precise()
    if not parts.icons_at or now - parts.icons_at > 2 then
        parts.icons_at, parts.icons_here = now, parts.icons_installed()
    end
    if not parts.icons_here then
        hint_text("REAPER's own toolbar icons, all of them, drawn in this look and following the accent colour. They are a package of their own, TK Theme Icons, in the same ReaPack repository (some 70 MB). Without it the theme has about a hundred of them, in blue.")
        if r.ReaPack_BrowsePackages then
            if r.ImGui_Button(ctx, "Install with ReaPack##icons") then r.ReaPack_BrowsePackages("TK Theme Icons") end
        else
            hint_text("Install it with ReaPack: Extensions > ReaPack > Browse packages.")
        end
    elseif parts.icons_seen == false then
        hint_text("TK Theme Icons is installed.")
        if r.ImGui_Button(ctx, "Use the icons##icons") then
            local zip = parts.zip_path()
            local wrote, err
            local ok, berr = Zip.batch(zip, function()
                wrote, err = parts.write_icons(zip)
                return wrote ~= nil, err
            end)
            if not ok then
                state.msg = "Could not change the theme file: " .. tostring(err or berr) .. "."
            else
                parts.icons_seen = true
                if wrote then parts.reload() end
                state.msg = "The toolbar icons are in."
            end
        end
    else
        hint_text("TK Theme Icons is installed: REAPER's own toolbar icons are drawn in this look and follow the accent colour. Choose them with Customize toolbar, Icon.")
    end
    r.ImGui_EndChild(ctx)
end

local function draw_look()
    hint_text("A look sets the theme's colours and images. Your settings and choices below go along.")
    hint_text("A look loads at once. Accent, display, track LCDs and darkness are put together first: press Apply, at the bottom of the window, and the theme is rebuilt once for all of them.")
    r.ImGui_Dummy(ctx, 0, 2)
    local current = look.current()
    if begin_card("Look", "lk") then
        for _, entry in ipairs(look.list) do
            r.ImGui_PushID(ctx, entry.name)
            local active = current == entry
            if active then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), rgba(mix(UI.raised, UI.accent, 0.55))) end
            local image = parts.picture(here .. "dist/looks/" .. entry.theme .. ".png")
            local clicked
            if image then
                local w, h = r.ImGui_Image_GetSize(image)
                clicked = r.ImGui_ImageButton(ctx, "##look", image, w, h)
            else
                clicked = r.ImGui_Button(ctx, "?##look", 120, 52)
            end
            if active then r.ImGui_PopStyleColor(ctx) end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_AlignTextToFramePadding(ctx)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(active and UI.ink or UI.text))
            r.ImGui_Text(ctx, entry.name)
            r.ImGui_PopStyleColor(ctx)
            if clicked and not active and look.switch(entry) then
                state.msg = entry.name .. " is on."
            end
            r.ImGui_PopID(ctx)
        end
        if not current then
            hint_text("Another theme is loaded now. Choosing a look loads TK Theme, with its settings as you last left them.")
        elseif look.has_own_colours() and not (look.current_mood(current) and look.only_mood_colours()) then
            r.ImGui_Dummy(ctx, 0, 2)
            hint_text("This look uses your own colours, from the Colours page or a preset. They are why it can differ from the picture above.")
            if confirm_button("look_colours", "Back to the colours of " .. current.name, "Click again to replace your colours") then
                reset_colours()
                state.msg = save_colours() and ("Back to the colours of " .. current.name .. ".") or "Could not write the theme file."
            end
        end
        r.ImGui_EndChild(ctx)
    end
    if current then
        draw_moods(current)
        draw_accents(current)
        parts.draw_icons()
        if current.name == "Dark" then draw_shade() end
        draw_display()
        draw_auto()
    end
    local wants_dark = current and current.name == "Dark"
    if IS_WINDOWS and current and dark.on ~= wants_dark then
        r.ImGui_Dummy(ctx, 0, 2)
        if begin_card("Dark mode", "lkd") then
            hint_text(wants_dark and "Dark mode is off, so scrollbars and window frames stay light beside this dark look."
                or "Dark mode is on, so menus, lists and scrollbars stay dark beside this light look. Whether you like that is up to you.")
            if r.ImGui_Button(ctx, (wants_dark and "Turn dark mode on" or "Turn dark mode off") .. " (restart needed)") then
                dark.on = wants_dark
                apply_dark()
            end
            r.ImGui_EndChild(ctx)
        end
    end
    -- TK Theme Bit's dark mode colours: a bar at the top of every page (dark.draw_bit_bar)
end

-- ---------------------------------------------------------------- guide

local GUIDE = {
    { "Look", {
        "What you put together waits for Apply, what you set acts at once. On the Look page (accent colour, display, track LCDs, darkness) and the Materials page you pick first, and the theme is rebuilt once when you press Apply, in the bar at the bottom of the window. A small clock on a button means: picked, not applied yet. On all other pages a choice acts at once, also one that reloads the theme. The bar is there on every page and says what waits; Apply lights up with how many, and does them in one go. Discard drops them. Save colours, beside it, keeps the colours you changed on the Colours page; Apply saves them too.",
        "A small round arrow after a setting's name means that choosing it reloads the theme at once, which takes some seconds. Point at the arrow to read it. If items don't change straight away after choosing Classic or Reversed, restart REAPER.",
        "The Look page chooses Dark or Light. A look changes colours and images only: your layout settings go along. Colours you changed are kept per look, and a preset remembers which look it was saved with. When a look uses your own colours, this page says so and can take it back to the look's own.",
        "A transport plate, on the Transport page, puts brushed metal, with screws and a maker's plate, behind the whole transport, which gets a little taller. It goes with any look and display skin.",
        "A display skin gives the transport's glass and what's on it one colour of its own, in every look. The accent colour doesn't reach it.",
        "The same page chooses an accent colour: Blue, Orange, Violet, Red or Graphite (a calm grey), for selections, FX buttons, highlights, meters and the theme's icons. Mute, solo, record and play keep their own colours, and so do the TK_ icons on your own toolbars.",
        "Day and night, on the Look page, switches to Light and Dark at the times you set. It waits while REAPER plays, records or is paused, and while this window is open, and a look you choose yourself stays until the next switch. It needs the metronome and grid watcher, which \"Metronome and grid at startup\" starts with REAPER.",
        "In Options > Themes the looks are listed as TK Theme Dark and TK Theme Light. Choosing one there works too, but your settings only go along when you change the look on this page.",
    } },
    { "Transport", {
        "The gear at the end of the transport opens this window.",
        "The metronome button lights up while the metronome is on. Its small arrow opens the metronome settings. To have the light right before your first click, turn on \"Metronome and grid at startup\" on the Transport page.",
        "The grid box, on the Transport page, shows the grid on the display beside the time signature. Click it for a menu to choose the grid: the division, triplet, dotted, swing, frame, measure, or an adaptive grid. Adaptive (Narrow, Medium or Wide) picks the division for the zoom as you zoom, keeping triplet, dotted or swing, and shows an A before the grid. Choosing a division yourself turns it off. The magnet turns snap on and off and lights while it's on; the dots open REAPER's snap/grid settings. Use one adaptive grid at a time: another script that sets the grid as you zoom, or REAPER's own adaptive grid, turns this one off.",
        "Extra buttons sit in a window to the left or right of the transport. Choose them on the Transport page, where a button can also run an action of your own. Pointing at such a button shows the action's name, or the text you type under it. When the transport gets too narrow, these windows move to a second row.",
    } },
    { "Track panel", {
        "Style: Standard has glass windows. Basic leaves them out: the name and controls stand on the panel, and the name stays readable on any track colour. Material puts the track panel and the master on a brushed plate (Silver or Black): tall tracks get a low glass band (name, level, input and the small buttons) with R, M, S and the knobs as hardware under it, middle tracks a one-row band, low tracks one row. FX parameter knobs turn hardware too, and the section margins are 10; the envelope lanes keep yours. The plates are made for the Dark look.",
        "Meter in the plate lays the meter in the plate, between R, M, S and the knobs, on low tracks between the name and R. Narrow panels keep it standing on the right. Its type is Lying, under Meters on the General page.",
        "The buttons on the lowest row are, from the left: automation mode, phase, fixed item lanes, FX and IO columns, meter, freeze and unfreeze, and the layout button when it's on. Buttons that don't fit are left out, so make the panel wider or the track taller to see them.",
        "The layout button shows the track's layout and takes it to the next one: A, B, C and round to A. Click it on one of several selected tracks and they all go along. The mixer has a layout key of its own, on the Mixer page, for the mixer layout.",
        "The columns and meter buttons work on all tracks with the same layout as the one you click; the master's buttons only on the master. The columns button hides the FX and IO columns, and brings back the ones that were shown. It also turns on REAPER's options to show FX and sends in the track panel. The FX and IO buttons are the headers of those columns; without a column, they move to the first row. Set the columns' width on the Track panel page.",
        "A track with fixed item lanes has a blue strip at the left of its window, whether the lanes are open or closed.",
        "To add a knob for an FX parameter: in the FX window, choose Param > FX parameter list > Show in track controls. It appears under the controls, so the track has to be tall enough. FX parameters and Embedded FX on the Track panel page hide them per layout, without taking them out of the project.",
        "An FX with an embedded UI shows under the controls too, once it's turned on: right-click the FX in the FX chain. Make the track taller to see it.",
    } },
    { "Master", {
        "The master has the same windows as a track. Show it with View > Master track. Its hardware outputs are in the IO column; click the IO button to add one. It can do without volume, pan or columns, have a wider meter, or be nothing but one big meter: see the Master settings on the Track panel page.",
    } },
    { "Layouts", {
        "Each track can use layout A, B or C. In the track panel they look the same until you change one on the Track panel page, for example to give your busses only a name, FX, mute and solo, with a wide meter on the left. Settings that don't count at the moment show grey. Name only turns a track into a divider: its name, large and centred, growing with the track's height.",
        "Under Set track height you set a fixed height and lock it, or make dividers in one go. The action TK_Theme_Make_Divider does the same from a shortcut. The height stays when you select other tracks and doesn't follow the selection (a theme can't resize tracks by itself); moving the slider changes nothing until you click a button. Layout A includes tracks on the default layout, and REAPER's zoom actions leave a locked height alone.",
        "Volume and pan on the first row puts them beside the name, so they also show on the lowest track height. Name width then sets the room for the name. Volume and pan as chooses Sliders, Knobs or Auto, which shows knobs when a slider wouldn't have the room. Knobs sit side by side, and on the first row the name takes the room they leave.",
        "The first row runs from the name to mute and solo, then record arm and monitor next to the meter. Record arm and monitor on the left moves those to the start of the row, so the knobs, mute and solo end up next to the meter; Mute and solo on the left moves those to the start instead.",
    } },
    { "Mixer", {
        "Style on the Mixer page works as in the track panel, on its own. On a plate the fader, pan and width are slots with hardware handles; the handles you chose come back with Standard or Basic. Wood adds an armrest with the numbers on it, and folders hang on rack rails under their strips.",
        "Basic's keys and lists are images the track panel and the mixer share: a Basic mixer beside a track panel without a plate gives that track panel Basic's keys too.",
        "Choose the fader handle on the Mixer page, for layouts A, B and C. VCA, Bus and Return are mixer layouts for those tracks, with a cap of their own whatever you choose: green, blue and red, flat or hardware with the plate. A VCA strip has no record arm, input, meter or pan, a bus and a return no record arm and input; each has its own settings under Per layout. Put a track on one in its right-click menu, or with the button on that page.",
        "The handles of the pan and width sliders have their own choice there, and the Track panel page has one for its volume, pan and width sliders. Layouts A, B and C each have their own settings. The width decides the form: a narrow strip under 52, an intermediate one under 88, a normal one from 88. What doesn't count for the current form shows grey. A sidebar puts the FX and send lists beside the strip.",
        "Turn on the FX and send lists by right-clicking the mixer. An FX's embedded UI shows in that list when the strip is tall enough.",
    } },
    { "Colours", {
        "The Look page also has colour settings: Standard, Warm, Cool and Neutral. They change the arrange, grid, mixer background and lists. The Inverted switch beside them gives a look the other look's arrange, in whichever of the four you pick. Panels and glass windows are images, so they stay as they are. A colour setting goes along when you change the look, in that look's version of it.",
        "A colour that differs from the theme's own gets a Reset button, and Reset all colours does them all. A change is temporary until you click Save colours, at the bottom of the window; Undo changes goes back to the last saved colours.",
        "An update of the theme replaces its colour file. Colours you saved come back by themselves the next time you open this window.",
        "Colour processing changes the whole theme at once, images included: gamma, highlights, midtones, shadows, saturation and tint.",
        "The General page chooses the meter type and the size of its segments, for the track panel and the mixer. The colour steps assume REAPER's standard meter range of -60 to +6 dB: with another range they fall elsewhere.",
    } },
    { "Dark mode and the menu bar", windows = true, {
        "The Dark mode page sets the colours of REAPER's lists, menus and borders. REAPER reads them when it starts, so changes show after a restart. It keeps your own colours, and can go back to REAPER's original ones. Popup menus, buttons and dropdowns in REAPER's windows keep their own grey: none of REAPER's colour settings changes them.",
        "Hiding the menu bar needs TK Native Helper 1.1.0 or newer, from ReaPack. Give the action TK_Theme_Toggle_Menu_Bar a shortcut to do it from the keyboard. The menu bar comes back when REAPER restarts.",
    } },
    { "Toolbar icons", {
        "REAPER's own toolbar icons, the ones Customize toolbar offers, are drawn by the theme too. The package TK Theme Icons (Look page, Toolbar icons) has all of them, in every accent colour; they follow the accent and the look by themselves.",
        "ReaPack also installs a set of TK_ icons for toolbars and menus you make yourself, in Data/toolbar_icons in REAPER's resource folder. Right-click a toolbar, choose Customize toolbar, select a button and click Icon. A button that toggles has an _off and an _on file: choose _off.",
    } },
    { "Presets", {
        "The ready-made looks at the top of the Presets page (also offered the first time this window opens) each set a whole look in one go: Dark or Light, the accent and display, the plates and their materials, the hardware's metals, keys, knobs, fader caps, the meter and the colours. Sizes, widths, what shows where and your transport buttons stay as they are; colours you changed yourself go. Undo, on the same page, brings back what you had.",
        "The Presets page saves all your settings and colours under a name, to go back to or to share as a file. Loading one can be undone on that same page.",
    } },
    { "Going back", {
        "Each page has a Reset button for its own settings; on the Track panel and Mixer pages it also takes only the chosen layout. The Reset page puts the whole theme back as it comes, and can undo the last reset.",
    } },
}

local function draw_guide()
    for i, section in ipairs(GUIDE) do
        if (IS_WINDOWS or not section.windows) and begin_card(section[1], "guide" .. i) then
            for j, text in ipairs(section[2]) do
                if j > 1 then r.ImGui_Dummy(ctx, 0, 2) end
                r.ImGui_TextWrapped(ctx, text)
            end
            r.ImGui_EndChild(ctx)
        end
        if IS_WINDOWS or not section.windows then r.ImGui_Dummy(ctx, 0, 2) end
    end
end

-- ---------------------------------------------------------------- window

local DRAWERS = { look = draw_look, colours = draw_colours, darkmode = draw_darkmode, reset = draw_reset, presets = draw_presets, processing = draw_processing, guide = draw_guide }
DRAWERS.materials = function() patina.forge.draw() end
patina.forge.bind({ r = r, ctx = ctx, UI = UI, rgba = rgba, mix = mix, params = function() return P end,
    set_param = set_param, set_style = function(...) return patina.set_style(...) end,
    together = function(fn) return parts.together(fn) end, Zip = Zip,
    parts = parts, look = look, state = state, patina = patina, begin_card = begin_card,
    row_label = row_label, hint_text = hint_text, LABEL_W = LABEL_W,
    -- the On the plates card (wear, coffee ring, graffiti): drawn as on the other pages
    plate_items = state.PLATE_ITEMS, draw_setting = function(item, id) return draw_setting(item, id) end })

-- the explanations under the settings: on, or off (shown when pointed at); the title row's i key
state.hints_off = r.GetExtState("TK Theme", "settings_hints_off") == "1"

-- where the mixer shows the master (REAPER's own options, through its actions)
state.mastermix = dofile(here .. "TK_Theme_MasterMix.lua")
state.mastermix.bind({ r = r, ctx = ctx, UI = UI, rgba = rgba, mix = mix, state = state, row_label = row_label, LABEL_W = LABEL_W })

-- back to normal REAPER for another theme (Reset page), in a file of its own too. The dark mode
-- colours there were are noted before this window's go in
state.back = dofile(here .. "TK_Theme_Back.lua")
do
    local write = ini_set
    ini_set = function(key, value)
        if key:find("^win32_darkmode") then state.back.note_dark(ini_get("win32_darkmode_colors"), ini_get("win32_darkmode")) end
        return write(key, value)
    end
end
state.back.bind({ r = r, ctx = ctx, windows = IS_WINDOWS, Auto = Auto, startup = startup, set_startup = set_startup,
    start_watcher = start_watcher, master = state.mastermix, dark = dark, load_dark = load_dark,
    norm = dark.norm, parse_dark = parse_dark, theme_dark = theme_dark_value, ini_set = ini_set, needs_restart = needs_restart,
    watching = function()
        local beat = tonumber(r.GetExtState("TK_Theme_Watch", "beat"))
        return beat ~= nil and r.time_precise() - beat < 3
    end,
    is_bit = function(colours)
        for _, v in ipairs(dark.BIT_SETS) do if dark.norm(colours) == dark.norm(v) then return true end end
        return false
    end,
    begin_card = begin_card, hint_text = hint_text, confirm_button = confirm_button })

-- the drawn pictures on choice buttons, in a file of its own too
state.pics = dofile(here .. "TK_Theme_Pics.lua")
state.pics.bind({ r = r, ctx = ctx, UI = UI, rgba = rgba, mix = mix,
    -- the pictures made from the theme's own images (rails, plate logos, styles)
    Zip = Zip, zip_path = function() return parts.zip_path() end,
    unzip = function(data, method) return patina.forge.unzip(data, method) end,
    part_image = function(part, key) return look.current() and parts.image(part, key) or nil end,
    trans_silver = function() return P.tkTransPlate and math.floor(P.tkTransPlate.value) == 2 end,
    own_logo = function() return (plate_name.preview()) end })

-- the transport buttons' icons (Transport page, 0.9.99), in a file of its own too
state.icons = dofile(here .. "TK_Theme_Icons.lua")
state.icons.bind({ r = r, ctx = ctx, parts = parts, Zip = Zip,
    decode = function(data) return patina.forge.decode(data) end,
    png = function(W, H, rgba, crc32) return patina.forge.png_packed(W, H, rgba, crc32) end })

-- the hover texts of the transport buttons with an action of your own, in a file of its own too
state.tips = dofile(here .. "TK_Theme_Tips.lua")
state.tips.bind({ r = r, ctx = ctx, parts = parts, Zip = Zip, state = state, script = SCRIPT, UI = UI, rgba = rgba,
    section = BUTTONS_SECTION, keys = SLOT_KEYS, look_loaded = function() return look.current() ~= nil end,
    unzip = function(data, method) return patina.forge.unzip(data, method) end })

-- searching every setting (Ctrl+F), in a file of its own (this one is near Lua's 200 locals)
state.search = dofile(here .. "TK_Theme_Search.lua")
state.search.bind({ r = r, ctx = ctx, PAGES = PAGES, draw_setting = draw_setting, begin_card = begin_card,
    hint_text = hint_text, state = state, UI = UI, rgba = rgba, mix = mix,
    -- the bar at the bottom: what waits, applying or dropping it, your own colours, and
    -- whether a rebuild is under way
    find_colours = function(words, hits) return state.draw_found_colours(words, hits) end,
    waiting = function() return parts.waiting() end, apply = function() parts.apply_all() end,
    drop = function() parts.drop_waiting() end, busy = function() return #busy.queue > 0 or busy.running end,
    colours = function() return parts.colours_unsaved() end, save_colours = function() parts.save_colours() end,
    mono = r.ImGui_CreateFont(IS_WINDOWS and "Consolas" or "monospace") })
r.ImGui_Attach(ctx, state.search.E.mono)

-- the page list in groups; a page not named here goes in the last
state.NAV_GROUPS = {
    { "LOOK AND COLOUR", { "Look", "Colours", "Colour processing", "Dark mode", "Materials" } },
    { "PANELS", { "General", "Track panel", "Mixer", "Transport" } },
    { "KEEP AND LEARN", { "Presets", "Reset", "Guide" } },
}
function state.nav_order()
    local out, seen = {}, {}
    for gi, g in ipairs(state.NAV_GROUPS) do
        out[#out + 1] = { head = g[1] }
        for _, title in ipairs(g[2]) do
            for i, page in ipairs(PAGES) do
                if page.title == title and not seen[i] then out[#out + 1] = i; seen[i] = true end
            end
        end
        if gi == #state.NAV_GROUPS then
            for i in ipairs(PAGES) do
                if not seen[i] then out[#out + 1] = i; seen[i] = true end
            end
        end
    end
    return out
end

local function draw_nav()
    if r.ImGui_BeginChild(ctx, "##nav", 170, -state.search.FOOTER_H, r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0) then
        for _, i in ipairs(state.nav_order()) do
          if type(i) == "table" then
            r.ImGui_Dummy(ctx, 0, i.head == state.NAV_GROUPS[1][1] and 0 or 6)
            r.ImGui_PushFont(ctx, font, 11)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.dim))
            r.ImGui_Text(ctx, i.head)
            r.ImGui_PopStyleColor(ctx)
            r.ImGui_PopFont(ctx)
          else
            local page = PAGES[i]
            local selected = state.page == i
            r.ImGui_PushID(ctx, i)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(selected and UI.ink or UI.text))
            if r.ImGui_Selectable(ctx, page.title, selected, 0, 0, 22) and (not selected or state.search.active() or state.quick) then
                if state.quick then ready.quick_done() end      -- a page picked: keep as it is
                state.page = i
                state.confirm, state.msg = nil, nil
                state.search.clear()
            end
            r.ImGui_PopStyleColor(ctx)
            if selected then
                local x, y = r.ImGui_GetItemRectMin(ctx)
                local _, y2 = r.ImGui_GetItemRectMax(ctx)
                r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x - 2, y, x + 1, y2, rgba(UI.accent), 1)
            end
            r.ImGui_PopID(ctx)
          end
        end
        r.ImGui_EndChild(ctx)
    end
end

-- the first time on Windows, without custom colours yet: lists are grey until
-- the dark mode colours are applied, and nothing else tells a new user that
local function draw_welcome()
    if not state.welcome then return end
    if begin_card("REAPER's dark mode colours", "welcome") then
        r.ImGui_TextWrapped(ctx, "For lists, menus and borders to match the theme, REAPER's dark mode needs the theme's colours. These apply to this REAPER, and show after a restart.")
        r.ImGui_Dummy(ctx, 0, 2)
        if r.ImGui_Button(ctx, "Apply the theme's colours") then
            dark.slots = parse_dark(theme_dark_value())
            apply_dark()
            state.welcome = false
            r.SetExtState(SCRIPT, "welcomed", "1", true)
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Not now") then
            state.welcome = false
            r.SetExtState(SCRIPT, "welcomed", "1", true)
        end
        r.ImGui_SameLine(ctx)
        hint_text("You can always do this on the Dark mode page.")
        r.ImGui_EndChild(ctx)
    end
    r.ImGui_Dummy(ctx, 0, 2)
end

local function draw_content()
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), rgba(UI.panel))
    local visible = r.ImGui_BeginChild(ctx, "##content", 0, -state.search.FOOTER_H, 0)
    r.ImGui_PopStyleColor(ctx)
    if not visible then return end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), rgba(UI.glass))   -- the cards
    local page = PAGES[state.page]
    local searching = state.search.active()
    r.ImGui_PushFont(ctx, font, 20)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
    r.ImGui_Text(ctx, searching and "Search" or (state.quick and "Welcome to TK Theme") or page.title)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_PopFont(ctx)
    dark.draw_bit_bar()
    if state.restart then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.warn))
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_Text(ctx, "Restart REAPER to see the dark mode changes.")
        r.ImGui_PopStyleColor(ctx)
        r.ImGui_SameLine(ctx)
        -- REAPER has no restart action. On Windows (where dark mode lives) a hidden
        -- PowerShell waits until REAPER has closed and starts it again; then "File: Quit
        -- REAPER" (40004), which asks to save as always. Cancelled there, REAPER stays open
        -- and the helper gives up after 2 minutes. Elsewhere: quit only.
        if r.ImGui_Button(ctx, IS_WINDOWS and "Restart REAPER now" or "Quit REAPER") then
            if IS_WINDOWS then
                local exe = (r.GetExePath() .. "\\reaper.exe"):gsub("'", "''")
                local ps = "$p = Get-Process -Name reaper -ErrorAction SilentlyContinue; "
                    .. "if ($p) { $p | Wait-Process -Timeout 120 -ErrorAction SilentlyContinue }; "
                    .. "Start-Sleep -Milliseconds 500; "
                    .. "if (-not (Get-Process -Name reaper -ErrorAction SilentlyContinue)) { Start-Process -FilePath '" .. exe .. "' }"
                r.ExecProcess('powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -Command "' .. ps .. '"', -2)
            end
            r.Main_OnCommand(40004, 0)      -- File: Quit REAPER
        end
    end
    if not state.checking then state.draw_layout_notice() end
    r.ImGui_Dummy(ctx, 0, 2)
    if state.checking then
        hint_text("Checking the theme...")
        r.ImGui_PopStyleColor(ctx)
        r.ImGui_EndChild(ctx)
        return
    end
    -- the quick start, once: only with one of the looks loaded, which it needs
    if state.quick == nil then state.quick = look.current() ~= nil and r.GetExtState(SCRIPT, "quick_start") == "" end
    if searching then
        state.search.draw()
    elseif state.quick then
        ready.draw_quick()
    else
        draw_welcome()
        if page.draw then
            DRAWERS[page.draw]()
        else
            draw_param_page(page)
        end
    end
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_EndChild(ctx)
end

-- after an update, putting your choices back can take a moment: the window shows first
local function startup_checks()
    state.log("checks start")
    -- the zip chosen itself: its colours are the theme's own, not the ones kept here
    local loose, from_zip = parts.loaded_theme()
    if from_zip and look.current() then
        state.log("the zip itself was loaded: its loose colour file opened")
        r.OpenColorThemeFile(loose)
        load_params()
    end
    -- after an update: your parts, your name on the plate, your wear and your metals back, in one
    -- write and ONE reload (each did its own: two reloads, some 30 s, the user 2026-11-22)
    local fresh = look.current() and parts.more_fresh(parts.zip_path())
    parts.together(function()
        -- the dot from 1.0.2 or older, when it was a layout: the fader handle now (a plate has its own)
        if look.current() and state.undot_default() then
            parts.load()        -- (restore reads them too, but this is before it)
            if not is_hw_cap(parts.chosen.mcp_volthumb) then
                parts.chosen.mcp_volthumb = "dot"
                parts.save()
            end
        end
        -- the hardware as the loaded look's plates want it, before it is written
        if look.current() then
            parts.load()
            if patina.match_plates() then
                parts.save()
                state.log("the hardware matched to the plates")
            end
        end
        parts.restore()
        state.log("parts.restore done")
        -- the fonts and blend modes from REAPER's own theme editor, after the parts' own lines
        if look.current() and parts.more_restore(parts.zip_path(), fresh) then parts.reload() end
        -- your own name on the plate and your wear, when the theme lost them (an update, the other look)
        plate_name.ensure()
        state.log("plate_name.ensure done")
        patina.ensure()
        state.log("patina.ensure done (wear, graffiti)")
        patina.forge.ensure()
        state.log("forge.ensure done")
        -- the hover texts of the transport buttons with an action of yours
        if look.current() and state.tips.ensure() then
            parts.reload()
            state.log("the hover texts put into the layout")
        end
    end)
    state.log("restored, one reload at most")
    -- REAPER keeps the layout it loaded: a newer one in the zip (an update, a build) only counts
    -- after a reload. When the opening wrote nothing it didn't reload, and settings the new layout
    -- has were missing from this window (the count-in, 2026-11-23). So: does the loaded theme know
    -- every parameter the zip's layout defines? Read once per layout (~0.2 s), kept across
    -- sessions: a REAPER start loads the zip as it is, so a layout checked once stays checked
    -- (no parameters at all: not a theme with a layout of ours loaded, nothing to compare)
    if look.current() and next(P) then
        local zip = parts.zip_path()
        local root = Zip.root(zip)
        local crc = root and Zip.crc_of(zip, root .. "/rtconfig.txt")
        if crc and r.GetExtState(SCRIPT, "layout_known") ~= tostring(crc) then
            local data, method = Zip.read_entry(zip, root .. "/rtconfig.txt")
            local text = data and patina.forge.unzip(data, method)
            if text then
                for name in text:gmatch("\ndefine_parameter%s+([%w_%-]+)") do
                    if not P[name] then
                        state.log("the loaded layout lacks " .. name .. ": reloaded")
                        parts.reload()
                        break
                    end
                end
                r.SetExtState(SCRIPT, "layout_known", tostring(crc), true)
            end
        end
    end
    -- a colour setting chosen before its colours were worked out anew: as it is now
    -- (only when the colours are still exactly what it gave: refresh_mood checks)
    if look.current() then look.refresh_mood(look.current()) end
    state.log("refresh_mood done")
    -- the switches that tell the layout what the parts are: the lying lamps (see draw_meter), the
    -- record arm's lamp (its round shadow), Round keys, the icon column's colour (envelope lanes)
    ready.sync_switches()
    -- Basic's buttons and lists follow its switches, also when those were set before the
    -- images came (or by hand in REAPER's own theme adjuster)
    if look.current() and P.tkTcpBasic then
        local list = parts.switch_choices()
        if #list > 0 then parts.choose_many(list, true) end
        -- the transport icons (0.9.99), where an update or another script put the buttons back
        if state.icons then
            local wrote = false
            parts.together(function() wrote = state.icons.ensure() end)
            state.log("icons.ensure done" .. (wrote and " (wrote)" or ""))
            if wrote then parts.reload() state.log("reloaded for the icons") end
        end
    end
    state.log("switches done")
    if look.current() and look.own_colours() then r.ThemeLayout_RefreshAll() state.log("own colours: layout refreshed") end
    restore_my_colours()
    -- and the colours as they are now noted, however they were set: only the Colours page's
    -- Save noted them, so colours saved in REAPER's own colour editor were gone after an
    -- update (2026-12-01)
    if look.current() and not parts.colours_unsaved() then remember_colours() end
    if look.current() then parts.more_remember(parts.zip_path()) end
    -- tracks still on layouts of another theme: a notice with one click
    state.check_layouts()
    refresh_palette()
    state.log("checks end")
    if P.tkGridBox and P.tkGridBox.value ~= 0 or Auto.on() then start_watcher() end
end

-- the first frames: only this, so the window is there at once; the checks and the first
-- full page (which can take a while: the packs are read) come after it, with this still
-- on screen meanwhile
local function draw_loading()
    local w, h = r.ImGui_GetContentRegionAvail(ctx)
    local title, sub = "TK Theme", "Loading settings..."
    r.ImGui_PushFont(ctx, font, 24)
    local tw, th = r.ImGui_CalcTextSize(ctx, title)
    r.ImGui_SetCursorPos(ctx, (w - tw) / 2, h / 2 - th)
    r.ImGui_Text(ctx, title)
    r.ImGui_PopFont(ctx)
    local sw = r.ImGui_CalcTextSize(ctx, sub)
    r.ImGui_SetCursorPosX(ctx, (w - sw) / 2)
    r.ImGui_TextDisabled(ctx, sub)
end

-- while a change waits to rebuild the theme: a small window of its own, always on top and
-- centred over the settings window (busy.at: its centre, kept while that was drawn), so it
-- shows over the pages and over any other window. Returns whether it was drawn
local function draw_rebuilding()
    local cx, cy = table.unpack(busy.at or { 400, 300 })
    r.ImGui_SetNextWindowPos(ctx, cx, cy, r.ImGui_Cond_Always(), 0.5, 0.5)
    local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove()
        | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_AlwaysAutoResize() | r.ImGui_WindowFlags_NoSavedSettings()
        | r.ImGui_WindowFlags_NoScrollbar() | (r.ImGui_WindowFlags_NoDocking and r.ImGui_WindowFlags_NoDocking() or 0)
        | (r.ImGui_WindowFlags_TopMost and r.ImGui_WindowFlags_TopMost() or 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), rgba(UI.raised))
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), rgba(UI.accent))
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 1.5)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 26, 16)
    local visible = r.ImGui_Begin(ctx, "TK Theme rebuilding##busy", false, flags)
    if visible then
        r.ImGui_PushFont(ctx, font, 20)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.ink))
        r.ImGui_Text(ctx, "Rebuilding theme...")
        r.ImGui_PopStyleColor(ctx)
        r.ImGui_PopFont(ctx)
        busy.body(360)
        r.ImGui_End(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 3)
    r.ImGui_PopStyleColor(ctx, 2)
    return visible
end

-- under "Rebuilding theme...": what it does now and for how long, and a bar that moves while it
-- works (it stands still only during a reload, a few seconds without frames)
function busy.body(w)
    local now = r.time_precise()
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
    r.ImGui_Text(ctx, busy.what or "One moment: the theme is written and reloaded.")
    r.ImGui_PopStyleColor(ctx)
    if not busy.co then
        r.ImGui_Dummy(ctx, w, 0)        -- (as wide as it will be: no jump when it starts)
        return
    end
    r.ImGui_Dummy(ctx, 0, 2)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local secs = math.floor(now - busy.t0)
    local clock = string.format("%d:%02d", secs // 60, secs % 60)
    local cw = r.ImGui_CalcTextSize(ctx, clock)
    local bw = w - cw - 12
    r.ImGui_DrawList_AddRectFilled(dl, x, y + 5, x + bw, y + 11, rgba(mix(UI.raised, UI.ink, 0.12)), 3)
    local pos = (now * 0.55) % 1.35 - 0.35
    local a, b = x + bw * math.max(0, pos), x + bw * math.min(1, pos + 0.35)
    if b > a then r.ImGui_DrawList_AddRectFilled(dl, a, y + 5, b, y + 11, rgba(UI.accent), 3) end
    r.ImGui_DrawList_AddText(dl, x + bw + 12, y, rgba(UI.soft), clock)
    r.ImGui_Dummy(ctx, w, 16)
end

-- the same notice as a bar at the top of the settings window (see state.busy_inside)
state.draw_busy_bar = function()
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    local text = "Rebuilding theme...   One moment: the theme is written and reloaded."
    if busy.co then
        local secs = math.floor(r.time_precise() - busy.t0)
        text = string.format("Rebuilding theme...   %s   %d:%02d", busy.what or "", secs // 60, secs % 60)
    end
    local tw = r.ImGui_CalcTextSize(ctx, text)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 30, rgba(UI.accent), 6)
    if busy.co then
        -- (a lighter block moving along it: it still works)
        local pos = (r.time_precise() * 0.55) % 1.35 - 0.35
        local a, b = x + w * math.max(0, pos), x + w * math.min(1, pos + 0.35)
        if b > a then r.ImGui_DrawList_AddRectFilled(dl, a, y + 26, b, y + 30, 0xFFFFFF90, 2) end
    end
    r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + 7, 0xFFFFFFFF, text)
    r.ImGui_Dummy(ctx, w, 34)
end

local frame = 0
local function loop()
    frame = frame + 1
    -- tells the day and night switch that this window is open, so it waits
    if frame % 20 == 1 then r.SetExtState(SCRIPT, "open", tostring(r.time_precise()), false) end
    -- (a new window is often not drawn on its first frame: the checks wait until the
    -- loading screen has been on screen twice, or half a second in a hidden dock tab)
    local loading = state.checking
    if state.checking and ((state.loading_shown or 0) >= 2 or frame > 30) then
        state.checking = false
        loading = false
        startup_checks()
    end
    -- a change that waited until "Rebuilding theme..." was on screen (twice, or half a second
    -- in a hidden dock tab): now it runs, with that still showing
    busy.frames = busy.frames + 1
    if busy.co then
        busy.step()
    elseif #busy.queue > 0 and (busy.shown >= 2 or busy.frames > 30) then
        local queue = busy.queue
        busy.queue = {}
        busy.running = true
        state.log(#queue .. " waiting job(s) run")
        busy.t0, busy.what = r.time_precise(), nil
        busy.co = coroutine.create(function()
            for _, job in ipairs(queue) do
                local ok, err = pcall(job)
                patina.forge.hw_held = nil      -- (a job that stopped half way lets go of the metal)
                if not ok then
                    state.msg = "Something went wrong while rebuilding the theme: " .. tostring(err)
                    r.ShowConsoleMsg("TK Theme: " .. tostring(err) .. "\n")
                end
            end
        end)
        busy.step()
    end
    -- (while a rebuild waits between slices nothing else may start: the pages aren't drawn and
    -- what the loop does by itself waits too)
    local working = busy.co ~= nil
    if not working then poll_action_picker() end
    -- dark glass in Light goes with a plate: with none left, the glass goes back to light (once)
    if frame % 30 == 0 and not working then
        local cur = look.current()
        local plated = global_value("tkTcpPlate") or global_value("tkMcpPlate")
        if plated then state.glass_back_tried = nil end
        if cur and cur.name == "Light" and not plated and parts.chosen.light_glass == "dark" and not state.glass_back_tried then
            state.glass_back_tried = true
            parts.choose("light_glass", "light")
        end
    end
    if frame % 60 == 0 and not working and not r.ImGui_IsAnyItemActive(ctx) then
        load_params()     -- the panel's own buttons change these too
        refresh_palette()
    end
    -- another project tab or a project opened while the window is open: its layouts checked
    if frame % 30 == 0 and not working and not state.checking and r.EnumProjects(-1) ~= state.layout_proj then state.check_layouts() end
    local colours, vars = push_theme()
    r.ImGui_PushFont(ctx, font, 15)
    r.ImGui_SetNextWindowSize(ctx, 780, 640, r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSizeConstraints(ctx, 660, 480, 100000, 100000)
    -- the title row is the window's own (Search.header); the dock key docks and floats it
    if state.dock_toggle then
        r.ImGui_SetNextWindowDockID(ctx, state.docked and 0 or -1)
        state.dock_toggle = nil
    end
    local visible, open = r.ImGui_Begin(ctx, SCRIPT, true,
        r.ImGui_WindowFlags_NoCollapse() | (state.docked and 0 or r.ImGui_WindowFlags_NoTitleBar()))
    if visible then
        state.docked = r.ImGui_IsWindowDocked(ctx)
        if loading then
            draw_loading()
            state.loading_shown = (state.loading_shown or 0) + 1
        elseif working then
            -- only the notice: the pages read what the rebuild is changing
            if state.busy_inside then
                state.draw_busy_bar()
            else
                r.ImGui_Dummy(ctx, 0, 40)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rgba(UI.soft))
                local text = "Rebuilding theme..."
                r.ImGui_SetCursorPosX(ctx, (r.ImGui_GetWindowWidth(ctx) - r.ImGui_CalcTextSize(ctx, text)) / 2)
                r.ImGui_Text(ctx, text)
                r.ImGui_PopStyleColor(ctx)
            end
            local wx, wy = r.ImGui_GetWindowPos(ctx)
            local ww, wh = r.ImGui_GetWindowSize(ctx)
            busy.at = { wx + ww / 2, wy + wh / 2 }
        else
            busy.ui = true
            if #busy.queue > 0 and state.busy_inside then
                state.draw_busy_bar()
                busy.shown = busy.shown + 1
            end
            state.search.header()
            draw_nav()
            r.ImGui_SameLine(ctx)
            draw_content()
            state.search.footer()
            parts.draw_close_ask()
            busy.ui = false
            local wx, wy = r.ImGui_GetWindowPos(ctx)
            local ww, wh = r.ImGui_GetWindowSize(ctx)
            busy.at = { wx + ww / 2, wy + wh / 2 }
        end
        r.ImGui_End(ctx)
    end
    if (#busy.queue > 0 or working) and not state.busy_inside and draw_rebuilding() then busy.shown = busy.shown + 1 end
    r.ImGui_PopFont(ctx)
    r.ImGui_PopStyleVar(ctx, vars)
    r.ImGui_PopStyleColor(ctx, colours)
    if state.close then open = false end
    state.close = nil
    -- (closing waits for a rebuild under way: the rest of it would never run)
    if not open and busy.co then open, state.close_after = true, true end
    -- something not applied: ask before closing (parts.draw_close_ask);
    -- after its answer the window closes once a rebuild it started has run
    if not open and not state.close_after and visible and not loading
        and (parts.waiting() or parts.colours_unsaved()) then
        open, state.ask_close = true, true
    end
    if state.close_after and #busy.queue == 0 and not busy.running then open = false end
    if open then
        r.defer(loop)
    else
        -- (a choice made meanwhile, such as Toolbar text, can have taken a font's place)
        if look.current() and not loading then parts.more_remember(parts.zip_path()) end
        r.DeleteExtState(SCRIPT, "open", false)
    end
end

-- what rebuilds or reloads the theme, started in the window: "Rebuilding theme..." first
-- (deferred, at the top). Everything else goes through these, so a part, a look, a preset,
-- a code, a reset or undo and your plate's name all show it
parts.choose_many = deferred(parts.choose_many)
parts.together = deferred(parts.together)
parts.apply_all = deferred(parts.apply_all)
look.switch = deferred(look.switch)
plate_name.ensure = deferred(plate_name.ensure)
patina.ensure = deferred(patina.ensure)
patina.forge.ensure = deferred(patina.forge.ensure)
patina.forge.apply = deferred(patina.forge.apply)
load_preset = deferred(load_preset)
apply_code = deferred(apply_code)
ready.apply = deferred(ready.apply)
dice.try = deferred(dice.try)       -- (its message after the look's own, once that has run)
factory_reset = deferred(factory_reset)
undo_reset = deferred(undo_reset)

-- the theme's buttons call these scripts by action ID, which only exists once
-- they are in the action list; once per install location is enough
local function register_helpers()
    if r.GetExtState(SCRIPT, "registered7") == here then return end
    local files = { "TK_Theme_Settings.lua", "TK_Theme_Toggle_TCP_Lists.lua", "TK_Theme_Toggle_TCP_Meter.lua", "TK_Theme_Cycle_Layout.lua",
        "TK_Theme_Metronome.lua", "TK_Theme_Metronome_Watch.lua", "TK_Theme_Toggle_Menu_Bar.lua", "TK_Theme_Make_Divider.lua",
        "TK_Theme_Grid_Menu.lua", "TK_Theme_Snap.lua", "TK_Theme_CountIn.lua" }
    for _, key in ipairs(SLOT_KEYS) do files[#files + 1] = "slots/TK_Theme_Slot_" .. key .. ".lua" end
    local ok = true
    for i, file in ipairs(files) do
        local path = here .. file
        if read_all(path) then
            ok = r.AddRemoveReaScript(true, 0, path, i == #files) > 0 and ok
        else
            ok = false
        end
    end
    if ok then r.SetExtState(SCRIPT, "registered7", here, true) end
end

-- REAPER's Theme Adjuster action (the gear in the transport) only looks directly
-- in Scripts/, so a small script there opens this one; put back if it's missing
local function ensure_launcher()
    local path = r.GetResourcePath() .. "/Scripts/TK_Theme_Dark_theme_adjuster.lua"
    local rel = here:gsub("\\", "/"):match("/Scripts/(.*)$")
    if not rel or read_all(path) then return end
    write_all(path, "-- Opens the TK Theme settings window. REAPER's Theme Adjuster action looks for\n"
        .. "-- this file in the Scripts folder; rtconfig.txt names it with adjuster_script.\n"
        .. 'dofile(reaper.GetResourcePath() .. "/Scripts/' .. rel .. 'TK_Theme_Settings.lua")\n')
end

register_helpers()
ensure_launcher()
load_startup()
refresh_palette()
load_params()
load_dark()

if AUTO_LOOK then
    -- only between the schedule's checks: the watcher made sure nothing plays and this window is shut
    local entry
    for _, e in ipairs(look.list) do
        if e.theme == AUTO_LOOK then entry = e end
    end
    if entry and look.current() and look.current() ~= entry and r.GetPlayState() == 0 then
        parts.load()
        if look.switch(entry, true) and r.GetExtState(Auto.SECTION, "notify") ~= "0" then
            r.ShowConsoleMsg("TK Theme: " .. entry.name .. " look, by the time of day.\n")
        end
    end
    return
end

state.checking = true
state.restart = r.GetExtState(SCRIPT, "restart") == "1"
state.welcome = IS_WINDOWS and not dark.saved and r.GetExtState(SCRIPT, "welcomed") == ""
-- (a rebuild under way when the script stops: its rest, now; see busy.finish_now)
r.atexit(function() if busy.co then busy.finish_now() end end)
r.defer(loop)
