-- TK Transport - look and frame of the Settings window.
--
-- Only how the Settings window is drawn lives here: colours, title row,
-- page tabs, the grouped page list and the footer. It never reads or writes
-- transport settings or presets, so existing presets keep working unchanged.

local r = reaper

local SUI = {}

local PREF_SECTION = "TK_TRANSPORT_SETTINGS_UI"

-- Colour roles, the same names TK Theme publishes in palette.txt
-- (panel, base, raised, glass, ink, text, dim, soft, accent, warn, danger).
-- These defaults are TK Transport's own neutral dark look.
local OWN = {
    panel = 0x1E1E1E, base = 0x161616, raised = 0x2D2D2D, glass = 0x262626,
    ink = 0xFFFFFF, text = 0xD6D6D6, dim = 0x6E6E6E, soft = 0x9A9A9A,
    accent = 0x2D7FE6, warn = 0xE89A3A, danger = 0xE04848,
}

-- Looks to choose from in the window menu. Graphite is TK Transport's own
-- look (OWN above). While "Follow TK Theme colours" is on and a TK Theme is
-- loaded, TK Theme's palette wins; otherwise the chosen look is used.
SUI.THEMES = {
    { id = "graphite", name = "Graphite", c = OWN },
    { id = "midnight", name = "Midnight", c = {
        panel = 0x141821, base = 0x0F121A, raised = 0x222A3A, glass = 0x181D29,
        ink = 0xEAF0FF, text = 0xC3CBE0, dim = 0x56617F, soft = 0x8A94B3,
        accent = 0x5B8CFF, warn = 0xF0A43A, danger = 0xE5534B } },
    { id = "ember", name = "Ember", c = {
        panel = 0x1C1715, base = 0x15110F, raised = 0x2E2521, glass = 0x211A17,
        ink = 0xFFF3E8, text = 0xE2D3C6, dim = 0x6D5C51, soft = 0xA48F80,
        accent = 0xFF8A3D, warn = 0xFFC04D, danger = 0xE5484D } },
    { id = "forest", name = "Forest", c = {
        panel = 0x151B18, base = 0x101512, raised = 0x22312A, glass = 0x18211C,
        ink = 0xECF7EF, text = 0xC6D9CC, dim = 0x4F6B5A, soft = 0x87A593,
        accent = 0x3FBF7F, warn = 0xE3B341, danger = 0xE05D5D } },
    { id = "dusk", name = "Dusk", c = {
        panel = 0x18151F, base = 0x120F18, raised = 0x292236, glass = 0x1C1727,
        ink = 0xF4EEFF, text = 0xD3C9EA, dim = 0x5C5078, soft = 0x9888BD,
        accent = 0xB388FF, warn = 0xFFB86B, danger = 0xFF5C8A } },
    { id = "studio", name = "Studio grey", c = {
        panel = 0x2B2D30, base = 0x232528, raised = 0x3A3D42, glass = 0x1E2023,
        ink = 0xFFFFFF, text = 0xDADDE1, dim = 0x6B7078, soft = 0xA0A6AE,
        accent = 0x4FB3D9, warn = 0xF2B544, danger = 0xEF5B5B } },
    { id = "paper", name = "Paper (light)", c = {
        panel = 0xECEAE6, base = 0xF8F7F4, raised = 0xD8D4CD, glass = 0xFFFFFF,
        ink = 0x1C1C1E, text = 0x3A3A3E, dim = 0x85817A, soft = 0x6E6A64,
        accent = 0x2D6FD6, warn = 0xB8761A, danger = 0xC93C37 } },
}

local function theme_by_id(id)
    for _, t in ipairs(SUI.THEMES) do
        if t.id == id then return t end
    end
    return SUI.THEMES[1]
end
SUI.theme_by_id = theme_by_id

SUI.c = {}
for k, v in pairs(OWN) do SUI.c[k] = v end
SUI.following = false

-- ---------------------------------------------------------------- prefs

SUI.prefs = {
    follow_tk_theme = r.GetExtState(PREF_SECTION, "follow_tk_theme") ~= "0",
    theme = r.GetExtState(PREF_SECTION, "theme") ~= "" and r.GetExtState(PREF_SECTION, "theme") or "graphite",
}

function SUI.set_pref(key, value)
    SUI.prefs[key] = value
    local stored = value
    if type(value) == "boolean" then stored = value and "1" or "0" end
    r.SetExtState(PREF_SECTION, key, tostring(stored), true)
    SUI.last_check = nil
end

-- ---------------------------------------------------------------- palette

local function mix(a, b, t)
    local function ch(c, s) return (c >> s) & 0xFF end
    local function m(s) return math.floor(ch(a, s) + (ch(b, s) - ch(a, s)) * t + 0.5) end
    return (m(16) << 16) | (m(8) << 8) | m(0)
end
SUI.mix = mix

-- 0xRRGGBB plus alpha -> 0xRRGGBBAA
function SUI.col(role_or_rgb, alpha)
    local rgb = type(role_or_rgb) == "string" and (SUI.c[role_or_rgb] or 0xFF00FF) or role_or_rgb
    return (rgb << 8) | (alpha or 0xFF)
end

local function tk_theme_active()
    if not r.GetLastColorThemeFile then return false end
    local file = r.GetLastColorThemeFile() or ""
    return file:find("TK Theme", 1, true) ~= nil
end

local function read_palette()
    local path = r.GetResourcePath() .. "/Data/TK Theme/palette.txt"
    local f = io.open(path, "r")
    if not f then return nil end
    local pal = {}
    for line in f:lines() do
        local key, hex = line:match("^%s*([%w_]+)%s*=%s*#(%x%x%x%x%x%x)")
        if key then pal[key] = tonumber(hex, 16) end
    end
    f:close()
    for k in pairs(OWN) do
        if not pal[k] then return nil end
    end
    return pal
end

-- Cheap enough to call every frame: it only looks again once a second
-- or when TK Theme reports a new palette revision.
function SUI.refresh()
    local now = r.time_precise()
    local rev = r.GetExtState("TK Theme Palette", "rev")
    if SUI.last_check and now - SUI.last_check < 1.0 and rev == SUI.last_rev then return end
    SUI.last_check, SUI.last_rev = now, rev

    local pal = SUI.prefs.follow_tk_theme and tk_theme_active() and read_palette() or nil
    SUI.following = pal ~= nil
    local chosen = theme_by_id(SUI.prefs.theme).c
    for k, v in pairs(OWN) do SUI.c[k] = pal and pal[k] or chosen[k] or v end
end

-- The TK Theme palette for the transport bar itself ("Follow TK Theme" on the Base
-- style page; separate from the Settings window's own preference). nil while no
-- TK Theme is loaded. Looks again once a second or when TK Theme reports a new
-- revision, so it is cheap enough to call every frame.
function SUI.transport_palette()
    local now = r.time_precise()
    local rev = r.GetExtState("TK Theme Palette", "rev")
    if SUI.tp_check and now - SUI.tp_check < 1.0 and rev == SUI.tp_rev then return SUI.tp_pal end
    SUI.tp_check, SUI.tp_rev = now, rev
    SUI.tp_pal = tk_theme_active() and read_palette() or nil
    return SUI.tp_pal
end

-- Small colour strip of a look (for the menu)
function SUI.draw_swatches(ctx, colours, x, y, size)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local keys = { "panel", "raised", "text", "accent" }
    for i, k in ipairs(keys) do
        local cx = x + (i - 1) * (size + 2)
        r.ImGui_DrawList_AddRectFilled(dl, cx, y, cx + size, y + size, ((colours[k] or 0) << 8) | 0xFF, 2)
    end
    r.ImGui_DrawList_AddRect(dl, x - 1, y - 1, x + 4 * (size + 2) - 1, y + size + 1, SUI.col("dim"), 2)
end

-- ---------------------------------------------------------------- style

-- Pushes the window look; returns the counts for SUI.pop
function SUI.push(ctx)
    local c = SUI.c
    local colors = {
        WindowBg = c.panel, ChildBg = 0x000000, PopupBg = c.base, Border = c.raised,
        TitleBg = c.base, TitleBgActive = c.raised, TitleBgCollapsed = c.base,
        FrameBg = c.glass, FrameBgHovered = mix(c.glass, c.ink, 0.08), FrameBgActive = mix(c.glass, c.ink, 0.14),
        Text = c.text, TextDisabled = c.soft,
        Button = c.raised, ButtonHovered = mix(c.raised, c.ink, 0.15), ButtonActive = mix(c.raised, c.accent, 0.4),
        SliderGrab = c.accent, SliderGrabActive = mix(c.accent, c.ink, 0.25),
        CheckMark = c.accent,
        Header = c.raised, HeaderHovered = mix(c.raised, c.ink, 0.1), HeaderActive = mix(c.raised, c.accent, 0.3),
        Separator = c.raised, SeparatorHovered = mix(c.raised, c.ink, 0.2), SeparatorActive = c.accent,
        ScrollbarBg = 0x000000, ScrollbarGrab = c.raised,
        ScrollbarGrabHovered = mix(c.raised, c.ink, 0.15), ScrollbarGrabActive = c.accent,
        ResizeGrip = c.raised, ResizeGripHovered = mix(c.raised, c.ink, 0.15), ResizeGripActive = c.accent,
        TableBorderLight = c.raised, TableBorderStrong = c.raised,
        TextSelectedBg = mix(c.panel, c.accent, 0.45),
        Tab = c.base, TabHovered = mix(c.raised, c.ink, 0.1),
        TabActive = c.raised, TabSelected = c.raised, TabSelectedOverline = c.accent,
    }
    local transparent = { ChildBg = true, ScrollbarBg = true }
    local n_col = 0
    for name, rgb in pairs(colors) do
        local fn = r["ImGui_Col_" .. name]
        if fn then
            r.ImGui_PushStyleColor(ctx, fn(), SUI.col(rgb, transparent[name] and 0 or 0xFF))
            n_col = n_col + 1
        end
    end
    local vars = {
        { "WindowRounding", 8 }, { "ChildRounding", 6 }, { "FrameRounding", 4 },
        { "PopupRounding", 4 }, { "GrabRounding", 4 }, { "GrabMinSize", 10 },
        { "WindowBorderSize", 1 }, { "FrameBorderSize", 0 }, { "ScrollbarSize", 10 },
        { "TabRounding", 4 },
    }
    local n_var = 0
    for _, v in ipairs(vars) do
        local fn = r["ImGui_StyleVar_" .. v[1]]
        if fn then
            r.ImGui_PushStyleVar(ctx, fn(), v[2])
            n_var = n_var + 1
        end
    end
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, 3)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
    return n_col, n_var + 2
end

function SUI.pop(ctx, n_col, n_var)
    if n_col and n_col > 0 then r.ImGui_PopStyleColor(ctx, n_col) end
    if n_var and n_var > 0 then r.ImGui_PopStyleVar(ctx, n_var) end
end

-- ---------------------------------------------------------------- helpers

local function text_col(ctx, role, text)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col(role))
    r.ImGui_Text(ctx, text)
    r.ImGui_PopStyleColor(ctx)
end
SUI.text = text_col

local function rect(ctx, x1, y1, x2, y2, role, rounding, alpha)
    r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x1, y1, x2, y2,
        SUI.col(role, alpha), rounding or 0)
end

-- A child with padding: SUI.push sets WindowPadding 0 for the frame, so the
-- areas that hold content ask for their own padding.
function SUI.begin_area(ctx, id, w, h, pad_x, pad_y, bg_role)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), pad_x or 10, pad_y or 8)
    if bg_role then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), SUI.col(bg_role)) end
    local flags = r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0
    local visible = r.ImGui_BeginChild(ctx, id, w, h, flags)
    if bg_role then r.ImGui_PopStyleColor(ctx) end
    r.ImGui_PopStyleVar(ctx)
    return visible
end

-- ---------------------------------------------------------------- title row

SUI.TITLE_H = 34

-- opts: version, instance, search (string). Returns close_clicked, search
function SUI.title_row(ctx, opts)
    local c = SUI.c
    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
    local win_w = r.ImGui_GetWindowWidth(ctx)
    local h = SUI.TITLE_H
    local close = false

    -- (the window has no native title bar; its empty background drags it)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddLine(dl, win_x, win_y + h, win_x + win_w, win_y + h, SUI.col("raised"), 1)

    -- Name plate
    local frame_h = r.ImGui_GetFrameHeight(ctx)
    local y = math.floor((h - frame_h) / 2)
    r.ImGui_SetCursorPos(ctx, 10, y)
    local px, py = r.ImGui_GetCursorScreenPos(ctx)
    local tk_w = r.ImGui_CalcTextSize(ctx, "TK ")
    local name_w = r.ImGui_CalcTextSize(ctx, "TRANSPORT")
    rect(ctx, px, py, px + tk_w + name_w + 16, py + frame_h, "glass", 4)
    r.ImGui_SetCursorPos(ctx, 18, y + 3)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("danger"))
    r.ImGui_Text(ctx, "TK")
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx, 0, 4)
    text_col(ctx, "ink", "TRANSPORT")
    r.ImGui_SameLine(ctx, 0, 14)
    text_col(ctx, "dim", "v" .. tostring(opts.version or ""))
    if opts.instance and opts.instance ~= "" then
        r.ImGui_SameLine(ctx, 0, 8)
        text_col(ctx, "soft", "(" .. opts.instance .. ")")
    end

    -- Search field, centred-right
    local search_w = math.min(240, math.max(140, win_w * 0.32))
    local right_x = win_w - 10
    local close_w = frame_h
    local menu_w = frame_h
    r.ImGui_SetCursorPos(ctx, right_x - close_w - menu_w - 8 - search_w - 6, y)
    if opts.focus_search then r.ImGui_SetKeyboardFocusHere(ctx) end
    r.ImGui_SetNextItemWidth(ctx, search_w)
    local _, search = r.ImGui_InputTextWithHint(ctx, "##sui_search", "Search settings (Ctrl+F)", opts.search or "")
    if (r.ImGui_IsItemActive(ctx) or r.ImGui_IsItemDeactivated(ctx))
        and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then
        search = ""
    end

    -- Window menu
    r.ImGui_SameLine(ctx, 0, 6)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0)
    if r.ImGui_Button(ctx, "\u{2261}##sui_menu", menu_w, frame_h) then
        r.ImGui_OpenPopup(ctx, "##sui_window_menu")
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Look of this window, window size") end
    r.ImGui_SameLine(ctx, 0, 8)
    -- Close
    local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_Button(ctx, "##sui_close", close_w, frame_h) then close = true end
    local hovered = r.ImGui_IsItemHovered(ctx)
    r.ImGui_PopStyleColor(ctx)
    local s = 4.5
    local mx, my = cx + close_w / 2, cy + frame_h / 2
    local xcol = hovered and SUI.col("danger") or SUI.col("soft")
    r.ImGui_DrawList_AddLine(dl, mx - s, my - s, mx + s, my + s, xcol, 1.6)
    r.ImGui_DrawList_AddLine(dl, mx - s, my + s, mx + s, my - s, xcol, 1.6)

    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
    if r.ImGui_BeginPopup(ctx, "##sui_window_menu") then
        text_col(ctx, "dim", "LOOK OF THIS WINDOW")
        local changed, follow = r.ImGui_Checkbox(ctx, "Follow TK Theme colours", SUI.prefs.follow_tk_theme)
        if changed then SUI.set_pref("follow_tk_theme", follow) end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, SUI.following and "Using the colours of the loaded TK Theme.\nThe look below is used when no TK Theme is loaded."
                or "Takes effect while a TK Theme is loaded in REAPER")
        end
        if SUI.following then
            text_col(ctx, "soft", "TK Theme is loaded: its colours are in use")
        end
        r.ImGui_Dummy(ctx, 0, 2)

        -- the looks, each with a small colour strip
        local sw, line_h = 10, r.ImGui_GetTextLineHeight(ctx)
        local strip_w = 4 * (sw + 2) + 8
        for _, t in ipairs(SUI.THEMES) do
            local x, y = r.ImGui_GetCursorScreenPos(ctx)
            local selected = SUI.prefs.theme == t.id
            if r.ImGui_Selectable(ctx, "##look_" .. t.id, selected, 0, 200, 0) then
                SUI.set_pref("theme", t.id)
            end
            SUI.draw_swatches(ctx, t.c, x + 2, y + (line_h - sw) / 2, sw)
            r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), x + strip_w, y,
                SUI.col(selected and "ink" or "text"), t.name)
        end

        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Reset window size") then
            SUI.reset_size = true
        end
        r.ImGui_EndPopup(ctx)
    end
    r.ImGui_PopStyleVar(ctx)

    r.ImGui_SetCursorPos(ctx, 0, h + 1)
    return close, search
end

-- ---------------------------------------------------------------- page tabs

-- defs: { {label=, idx=}, ... }. Returns the clicked idx or active
-- defs: { {label=, idx=, dot=true when that part has unsaved changes}, ... }
-- right: optional { label=, enabled=, tip= } for a button at the right end of
-- the row. Returns the clicked or active idx, and whether the right button was clicked.
function SUI.tabs(ctx, defs, active, right)
    local new_active = active
    local right_clicked = false
    local start_x, start_y = r.ImGui_GetCursorPos(ctx)
    r.ImGui_SetCursorPos(ctx, 10, start_y + 6)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 14, 5)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 2, 0)
    for i, t in ipairs(defs) do
        if i > 1 then r.ImGui_SameLine(ctx) end
        local is_active = active == t.idx
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), is_active and SUI.col("raised") or 0)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SUI.col(is_active and "raised" or mix(SUI.c.panel, SUI.c.raised, 0.6)))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), SUI.col("raised"))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col(is_active and "ink" or "soft"))
        -- room for the unsaved dot after the label
        local label = t.label .. (t.dot and "   " or "")
        if r.ImGui_Button(ctx, label .. "##sui_tab" .. t.idx) then new_active = t.idx end
        r.ImGui_PopStyleColor(ctx, 4)
        local x1, y1 = r.ImGui_GetItemRectMin(ctx)
        local x2, y2b = r.ImGui_GetItemRectMax(ctx)
        if is_active then
            r.ImGui_DrawList_AddRectFilled(dl, x1 + 1, y1, x2 - 1, y1 + 2, SUI.col("accent"), 1)
        end
        if t.dot then
            r.ImGui_DrawList_AddCircleFilled(dl, x2 - 14, (y1 + y2b) / 2, 3.5, SUI.col("warn"))
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, t.label .. ": unsaved changes in the preset")
            end
        end
    end
    r.ImGui_PopStyleVar(ctx, 2)
    local _, y2 = r.ImGui_GetItemRectMax(ctx)

    if right then
        local frame_h = r.ImGui_GetFrameHeight(ctx)
        local bw = r.ImGui_CalcTextSize(ctx, right.label) + 20
        r.ImGui_SameLine(ctx)
        local win_w = r.ImGui_GetWindowWidth(ctx)
        r.ImGui_SetCursorPosX(ctx, math.max(r.ImGui_GetCursorPosX(ctx) + 8, win_w - 10 - bw))
        local _, cy = r.ImGui_GetCursorPos(ctx)
        r.ImGui_SetCursorPosY(ctx, cy + 1)
        if right.enabled then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SUI.col(mix(SUI.c.raised, SUI.c.warn, 0.45)))
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SUI.col(mix(SUI.c.raised, SUI.c.warn, 0.6)))
        end
        r.ImGui_BeginDisabled(ctx, not right.enabled)
        if r.ImGui_Button(ctx, right.label .. "##sui_tabs_right", bw, frame_h) then right_clicked = true end
        r.ImGui_EndDisabled(ctx)
        if right.enabled then r.ImGui_PopStyleColor(ctx, 2) end
        if right.tip and r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
            r.ImGui_SetTooltip(ctx, right.tip)
        end
    end

    local win_x = r.ImGui_GetWindowPos(ctx)
    local win_w = r.ImGui_GetWindowWidth(ctx)
    r.ImGui_DrawList_AddLine(dl, win_x, y2, win_x + win_w, y2, SUI.col("raised"), 1)
    r.ImGui_SetCursorScreenPos(ctx, win_x, y2 + 1)
    return new_active, right_clicked
end

-- ---------------------------------------------------------------- page list

local function matches(item, filter)
    if filter == "" then return true end
    local hay = (item.label .. " " .. (item.keywords or "")):lower()
    for word in filter:lower():gmatch("%S+") do
        if not hay:find(word, 1, true) then return false end
    end
    return true
end
SUI.matches = matches

-- groups: { {head=, items={ {id=, label=, keywords=, vis_key=}, ... }}, ... }
-- opts: selected, filter, is_visible(key), toggle_visible(key)
-- Returns the newly selected id (or nil)
function SUI.nav(ctx, groups, opts)
    local picked
    local filter = opts.filter or ""
    local line_h = r.ImGui_GetTextLineHeight(ctx)
    local row_h = math.floor(line_h + 8)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local any = false
    for gi, g in ipairs(groups) do
        local shown, hits_for = {}, {}
        for _, it in ipairs(g.items) do
            local hits = (filter ~= "" and opts.index) and SUI.search_hits(opts.index[it.id], filter) or nil
            if matches(it, filter) or (hits and #hits > 0) then
                shown[#shown + 1] = it
                hits_for[it.id] = hits
            end
        end
        if #shown > 0 then
            any = true
            if gi > 1 then r.ImGui_Dummy(ctx, 0, 4) end
            r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + 4)
            text_col(ctx, "dim", g.head)
            for _, it in ipairs(shown) do
                local selected = opts.selected == it.id
                local x, y = r.ImGui_GetCursorScreenPos(ctx)
                local avail_w = r.ImGui_GetContentRegionAvail(ctx)
                local dot_w = 18
                r.ImGui_PushID(ctx, it.id)
                -- visibility dot (components only); drawn after the row background
                local dot_on
                if it.vis_key then
                    if r.ImGui_InvisibleButton(ctx, "##vis", dot_w, row_h) then
                        opts.toggle_visible(it.vis_key)
                    end
                    dot_on = opts.is_visible(it.vis_key)
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, dot_on and "Visible - click to hide" or "Hidden - click to show")
                    end
                else
                    r.ImGui_Dummy(ctx, dot_w, row_h)
                end
                r.ImGui_SameLine(ctx, 0, 0)
                local bx, by = r.ImGui_GetCursorScreenPos(ctx)
                local bw = math.max(1, avail_w - dot_w)
                if r.ImGui_InvisibleButton(ctx, "##item", bw, row_h) then picked = it.id end
                local hovered = r.ImGui_IsItemHovered(ctx)
                if selected then
                    r.ImGui_DrawList_AddRectFilled(dl, x, by, bx + bw, by + row_h, SUI.col("raised"), 4)
                    r.ImGui_DrawList_AddRectFilled(dl, x, by + 3, x + 3, by + row_h - 3, SUI.col("accent"), 1)
                elseif hovered then
                    r.ImGui_DrawList_AddRectFilled(dl, x, by, bx + bw, by + row_h, SUI.col("raised", 0x80), 4)
                end
                r.ImGui_DrawList_AddText(dl, bx + 2, by + (row_h - line_h) / 2,
                    SUI.col(selected and "ink" or "text"), it.label)
                if dot_on ~= nil then
                    local cx, cy = x + dot_w / 2 + 2, y + row_h / 2
                    if dot_on then
                        r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 3.5, 0x4CC24CFF)
                    else
                        r.ImGui_DrawList_AddCircle(dl, cx, cy, 3.5, SUI.col("dim"), 0, 1.4)
                    end
                end
                -- settings on this page that match the search: click jumps there
                local hits = hits_for[it.id]
                if hits and #hits > 0 then
                    for hi = 1, math.min(#hits, 4) do
                        local hx, hy = r.ImGui_GetCursorScreenPos(ctx)
                        local sub_h = row_h - 4
                        if r.ImGui_InvisibleButton(ctx, "##hit" .. hi, math.max(1, avail_w), sub_h) then
                            picked = it.id
                            SUI.flash_to(it.id, hits[hi])
                        end
                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_DrawList_AddRectFilled(dl, hx, hy, hx + avail_w, hy + sub_h, SUI.col("raised", 0x80), 4)
                        end
                        r.ImGui_DrawList_AddText(dl, hx + dot_w + 10, hy + (sub_h - line_h) / 2,
                            SUI.col("soft"), hits[hi])
                    end
                    if #hits > 4 then
                        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + dot_w + 10)
                        text_col(ctx, "dim", string.format("+%d more", #hits - 4))
                    end
                    -- a click on the page name itself goes to its first match
                    if picked == it.id and not SUI.flash then SUI.flash_to(it.id, hits[1]) end
                end
                r.ImGui_PopID(ctx)
            end
        end
    end
    if not any then
        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + 4)
        text_col(ctx, "soft", "Nothing found")
    end
    return picked
end

-- Page heading at the top of the content area. When settings on this page
-- differ from their defaults (seen on the previous frame), a "Reset page"
-- button shows on the right; it asks for a second click.
function SUI.page_title(ctx, text, hint)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("ink"))
    r.ImGui_Text(ctx, text)
    r.ImGui_PopStyleColor(ctx)
    if hint and hint ~= "" then
        r.ImGui_SameLine(ctx, 0, 10)
        text_col(ctx, "soft", hint)
    end

    local changed = SUI.changed_rows(SUI.page_id)
    if #changed > 0 then
        local armed = SUI.reset_armed and SUI.reset_armed.page == SUI.page_id
            and r.time_precise() - SUI.reset_armed.t < 3
        local label = armed and "Click again to reset" or "Reset page"
        local bw = r.ImGui_CalcTextSize(ctx, label) + 16
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_SameLine(ctx, 0, 10)
        local cx = r.ImGui_GetCursorPosX(ctx)
        local room = avail - (cx - r.ImGui_GetCursorStartPos(ctx))
        r.ImGui_SetCursorPosX(ctx, math.max(cx, cx + room - bw - 2))
        if armed then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SUI.col(mix(SUI.c.raised, SUI.c.danger, 0.45)))
        end
        if r.ImGui_Button(ctx, label .. "##sui_reset_page", bw, 0) then
            if armed then
                local keys = {}
                for _, row in ipairs(changed) do
                    for _, k in ipairs(row) do keys[#keys + 1] = k end
                end
                SUI.reset_keys(keys)
                SUI.reset_armed = nil
            else
                SUI.reset_armed = { page = SUI.page_id, t = r.time_precise() }
            end
        end
        if armed then r.ImGui_PopStyleColor(ctx) end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, string.format("%d setting(s) on this page differ from the defaults.\nResets them to what a fresh install has.", #changed))
        end
    end
    r.ImGui_Dummy(ctx, 0, 2)
end

-- ---------------------------------------------------------------- defaults, reset, search

-- The Settings window tells this module how to read settings and defaults:
--   api.get(key), api.default(key), api.reset(list of { key, value })
SUI.api = nil
function SUI.bind(api) SUI.api = api end

local function differs(a, b)
    if type(a) == "number" and type(b) == "number" then return math.abs(a - b) > 1e-6 end
    return a ~= b
end

-- A row's keys: { { key, inline_default }, ... }. The default is what a fresh
-- install has: default_settings when it lists the key, else the row's own.
local function key_default(k)
    local d = SUI.api and SUI.api.default(k[1])
    if d == nil then d = k[2] end
    return d
end

local function key_changed(k)
    if not SUI.api then return false end
    local v = SUI.api.get(k[1])
    if v == nil or type(v) == "table" then return false end
    local d = key_default(k)
    if d == nil or type(d) == "table" then return false end
    return differs(v, d)
end

function SUI.reset_keys(keys)
    if not SUI.api then return end
    local list = {}
    for _, k in ipairs(keys) do
        local d = key_default(k)
        if d ~= nil and type(d) ~= "table" then list[#list + 1] = { key = k[1], value = d } end
    end
    if #list > 0 then SUI.api.reset(list) end
end

-- Rows of the page drawn last frame that differ from their defaults
SUI.page_rows = {}
function SUI.changed_rows(page)
    local out = {}
    for _, row in ipairs(SUI.page_rows[page or ""] or {}) do
        local ch = {}
        for _, k in ipairs(row) do
            if key_changed(k) then ch[#ch + 1] = k end
        end
        if #ch > 0 then out[#out + 1] = ch end
    end
    return out
end

-- ShowSettings brackets each page so rows know which page they are on
function SUI.begin_page(id)
    SUI.page_id = id
    SUI.collect = {}
    -- a jump whose target was never drawn (e.g. hidden behind a switch) expires
    if SUI.flash and r.time_precise() - SUI.flash.t > 3 then SUI.flash = nil end
end
function SUI.end_page()
    if SUI.page_id then SUI.page_rows[SUI.page_id] = SUI.collect end
    SUI.collect = nil
end

-- Search: jump to a setting and light it up for a moment
function SUI.flash_to(page, label)
    SUI.flash = { page = page, label = label:lower(), t = r.time_precise(), scroll = true }
end

-- Scrolls the current window so the flashed row is in view (call before EndChild
-- of a scrolling area; the first scrolling window that sees the row takes it)
function SUI.apply_flash_scroll(ctx)
    local f = SUI.flash
    if not (f and f.scroll and f.target_y) then return end
    local _, wy = r.ImGui_GetWindowPos(ctx)
    local _, wh = r.ImGui_GetWindowSize(ctx)
    local sy = r.ImGui_GetScrollY(ctx)
    r.ImGui_SetScrollY(ctx, math.max(0, sy + (f.target_y - wy) - wh * 0.3))
    f.scroll = nil
end

-- Labels of the settings on a page that contain every search word
function SUI.search_hits(labels, filter)
    if not labels or filter == "" then return nil end
    local out, seen = {}, {}
    for _, label in ipairs(labels) do
        local low = label:lower()
        local ok = true
        for word in filter:lower():gmatch("%S+") do
            if not low:find(word, 1, true) then ok = false break end
        end
        if ok and not seen[low] then
            seen[low] = true
            out[#out + 1] = label
        end
    end
    return out
end

-- Builds { page_id = { labels } } from the script's own source, so the index
-- can never drift from the pages. `dispatch` lists "id -> function name" pairs
-- as found in the source; helper functions a page calls add their labels too.
function SUI.build_index(source)
    local funcs = {}
    local pos = 1
    while true do
        local s, e, name = source:find("\nfunction ([%w_]+)%(", pos)
        if not s then break end
        local stop = source:find("\nend\n", e, true) or #source
        funcs[name] = source:sub(e, stop)
        pos = e
    end
    local function own_labels(body)
        local out = {}
        for pattern in pairs({
            ['SettingsUI%.row%(ctx, "([^"]+)"'] = 1,
            ['[%w_]+Row%("([^"]+)"'] = 1,          -- SettingsCheckRow, ModeColorRow, ...
            ['axis%("([^"]+)"'] = 1, ['px_row%("([^"]+)"'] = 1,
            ['SettingsUI%.begin_card%(ctx, "([^"]+)"'] = 1,
            ['%{ "[%w_]+", 0x%x+, "([^"]+)" %}'] = 1,
        }) do
            for label in body:gmatch(pattern) do out[#out + 1] = label end
        end
        return out
    end
    local function labels_of(name, seen)
        seen = seen or {}
        if seen[name] or not funcs[name] then return {} end
        seen[name] = true
        local body = funcs[name]
        local out = own_labels(body)
        for helper in pairs(funcs) do
            if helper ~= name and helper:match("^Settings") and body:find(helper .. "(", 1, true) then
                for _, l in ipairs(labels_of(helper, seen)) do out[#out + 1] = l end
            end
        end
        return out
    end
    local index = {}
    for id, fname in source:gmatch('component_id == "([%w_]+)" then%s+(Show[%w_]+)%(') do
        index[id] = labels_of(fname)
    end
    for id, fname in source:gmatch('selected_transport_component == "([%w_]+)" then%s+(Show[%w_]+)%(') do
        index[id] = labels_of(fname)
    end
    return index
end

-- ---------------------------------------------------------------- cards and rows

SUI.LABEL_W = 150     -- where the controls start, measured from the card's left edge
SUI.CONTROL_W = 320   -- widest a slider or field gets

local function card_flags()
    return (r.ImGui_ChildFlags_AutoResizeY and r.ImGui_ChildFlags_AutoResizeY() or 0)
        | (r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0)
end

-- A card grows with its content. Use as:
--   if SUI.begin_card(ctx, "Font", "tempo_font") then ... SUI.end_card(ctx) end
function SUI.begin_card(ctx, title, id)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), SUI.col("base"))
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 12, 10)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ChildRounding(), 6)
    local visible = r.ImGui_BeginChild(ctx, "##card_" .. (id or title), 0, 0, card_flags())
    r.ImGui_PopStyleVar(ctx, 2)
    r.ImGui_PopStyleColor(ctx)
    if visible and title and title ~= "" then
        -- a search hit can be a card title: light up the title line
        local f = SUI.flash
        local low = title:lower()
        if f and f.page == SUI.page_id and (low == f.label or low:sub(1, #f.label + 2) == f.label .. " (") then
            local age = r.time_precise() - f.t
            local _, ty = r.ImGui_GetCursorScreenPos(ctx)
            if age <= 1.8 then
                f.target_y = f.target_y or ty
                local a = math.floor(0x90 * math.min(1, (1.8 - age) / 0.8))
                local wx = r.ImGui_GetWindowPos(ctx)
                local ww = r.ImGui_GetWindowWidth(ctx)
                r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), wx + 4, ty - 2,
                    wx + ww - 4, ty + r.ImGui_GetTextLineHeight(ctx) + 2, SUI.col("accent", a), 4)
            else
                SUI.flash = nil
            end
        end
        text_col(ctx, "ink", title)
        r.ImGui_Dummy(ctx, 0, 1)
    end
    return visible
end

function SUI.end_card(ctx)
    r.ImGui_EndChild(ctx)
    r.ImGui_Dummy(ctx, 0, 2)
end

-- Label on the left; the next control starts at LABEL_W. Returns the width
-- the control should use (also set as the next item width).
-- keys (optional): the setting(s) this row edits, as "key" or a list of
-- "key" / { key, inline_default }. They give the row its changed dot (click
-- it to reset the row) and make "Reset page" include it.
local function norm_keys(keys)
    if keys == nil then return nil end
    if type(keys) == "string" then return { { keys } } end
    local out = {}
    for _, k in ipairs(keys) do
        out[#out + 1] = type(k) == "string" and { k } or k
    end
    return out
end

function SUI.row(ctx, label, tip, keys)
    keys = norm_keys(keys)
    if keys and SUI.collect then SUI.collect[#SUI.collect + 1] = keys end

    r.ImGui_AlignTextToFramePadding(ctx)
    local lx, ly = r.ImGui_GetCursorScreenPos(ctx)

    -- search target: light the row up and let the scrolling area bring it into view
    local f = SUI.flash
    if f and f.page == SUI.page_id and f.label == label:lower() then
        local age = r.time_precise() - f.t
        if age > 1.8 then
            SUI.flash = nil
        else
            f.target_y = f.target_y or ly
            local a = math.floor(0x90 * math.min(1, (1.8 - age) / 0.8))
            local win_x = r.ImGui_GetWindowPos(ctx)
            local win_w = r.ImGui_GetWindowWidth(ctx)
            r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), win_x + 4, ly - 2,
                win_x + win_w - 4, ly + r.ImGui_GetFrameHeight(ctx) + 2, SUI.col("accent", a), 4)
        end
    end

    r.ImGui_Text(ctx, label)
    if tip and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end

    -- changed dot after the label; click resets this row to its defaults
    if keys then
        local changed = {}
        for _, k in ipairs(keys) do
            if key_changed(k) then changed[#changed + 1] = k end
        end
        if #changed > 0 then
            r.ImGui_SameLine(ctx, 0, 4)
            local fh = r.ImGui_GetFrameHeight(ctx)
            local dx, dy = r.ImGui_GetCursorScreenPos(ctx)
            if r.ImGui_InvisibleButton(ctx, "##changed_" .. label, 12, fh) then
                SUI.reset_keys(changed)
            end
            local hov = r.ImGui_IsItemHovered(ctx)
            r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), dx + 6, dy + fh / 2,
                hov and 4 or 3, SUI.col("accent"))
            if hov then r.ImGui_SetTooltip(ctx, "Changed from the default - click to reset") end
        end
    end

    local x2 = r.ImGui_GetItemRectMax(ctx)
    local win_x = r.ImGui_GetWindowPos(ctx)
    if (x2 - win_x) + 8 > SUI.LABEL_W then
        r.ImGui_SameLine(ctx, 0, 8)
    else
        r.ImGui_SameLine(ctx, SUI.LABEL_W)
    end
    local avail = r.ImGui_GetContentRegionAvail(ctx)
    local w = math.max(60, math.min(avail, SUI.CONTROL_W))
    r.ImGui_SetNextItemWidth(ctx, w)
    return w
end

-- Width an InputInt needs to show `sample` (e.g. "-00000") next to its - and +
-- buttons, so larger numbers do not run under the buttons
function SUI.int_input_width(ctx, sample)
    local text_w = r.ImGui_CalcTextSize(ctx, sample or "-00000")
    local frame_h = r.ImGui_GetFrameHeight(ctx)
    local pad_x = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
    local spacing = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemInnerSpacing())
    return math.ceil(text_w + pad_x * 2 + (frame_h + spacing) * 2)
end

-- Row of buttons where one is the current choice. Returns the clicked index or nil
function SUI.segmented(ctx, id, labels, active)
    local clicked
    local _, spacing_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 2, spacing_y)
    for i, label in ipairs(labels) do
        if i > 1 then r.ImGui_SameLine(ctx) end
        local on = i == active
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SUI.col(on and mix(SUI.c.raised, SUI.c.accent, 0.55) or SUI.c.raised))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SUI.col(mix(SUI.c.raised, SUI.c.accent, on and 0.65 or 0.25)))
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col(on and "ink" or "text"))
        if r.ImGui_Button(ctx, label .. "##" .. id .. i) then clicked = i end
        r.ImGui_PopStyleColor(ctx, 3)
    end
    r.ImGui_PopStyleVar(ctx)
    return clicked
end

-- Small explanation under a row, lined up with the controls
function SUI.hint(ctx, text)
    r.ImGui_SetCursorPosX(ctx, SUI.LABEL_W)
    r.ImGui_PushTextWrapPos(ctx, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("soft"))
    r.ImGui_TextWrapped(ctx, text)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_PopTextWrapPos(ctx)
end

-- Quiet text right after a control (units, captions under swatches)
function SUI.after(ctx, text, gap)
    r.ImGui_SameLine(ctx, 0, gap or 6)
    r.ImGui_AlignTextToFramePadding(ctx)
    text_col(ctx, "soft", text)
end

-- Note text at full width (above the cards)
function SUI.note(ctx, text)
    r.ImGui_PushTextWrapPos(ctx, 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("soft"))
    r.ImGui_TextWrapped(ctx, text)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_PopTextWrapPos(ctx)
end

-- ---------------------------------------------------------------- change tracking

-- Copy of the plain values in a table, to see afterwards whether drawing a
-- page changed any of them. Values that were nil before are left out, so a
-- page filling in a missing default does not count as a change.
function SUI.snapshot(t)
    local s = {}
    for k, v in pairs(t) do
        if type(v) ~= "table" then s[k] = v end
    end
    return s
end

function SUI.changed_since(t, snap)
    for k, v in pairs(snap) do
        -- "x" next to "x_px" is recalculated from the pixel value on every
        -- draw, so it is derived, not edited
        if t[k] ~= v and t[k .. "_px"] == nil then return true end
    end
    return false
end

-- ---------------------------------------------------------------- footer

function SUI.footer_height(ctx)
    return math.floor(r.ImGui_GetFrameHeight(ctx) + 16)
end

-- Starts the footer strip at the bottom of the window; end with SUI.end_footer
function SUI.begin_footer(ctx)
    local h = SUI.footer_height(ctx)
    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
    local win_w = r.ImGui_GetWindowWidth(ctx)
    local win_h = r.ImGui_GetWindowHeight(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddLine(dl, win_x, win_y + win_h - h, win_x + win_w, win_y + win_h - h, SUI.col("raised"), 1)
    r.ImGui_SetCursorPos(ctx, 10, win_h - h + 8)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 6, 6)
end

function SUI.end_footer(ctx)
    r.ImGui_PopStyleVar(ctx)
end

-- Label in front of a footer control; with unsaved = true a warning-coloured
-- dot follows it, so it is clear the preset itself still needs Resave
function SUI.footer_label(ctx, text, unsaved)
    r.ImGui_AlignTextToFramePadding(ctx)
    text_col(ctx, "soft", text)
    if unsaved then
        r.ImGui_SameLine(ctx, 0, 6)
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        local fh = r.ImGui_GetFrameHeight(ctx)
        r.ImGui_Dummy(ctx, 8, fh)
        r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), x + 4, y + fh / 2, 3.5, SUI.col("warn"))
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Unsaved changes: click Resave to keep them in this preset")
        end
    end
    r.ImGui_SameLine(ctx)
end

-- Note on cards whose changes are saved at once (no Resave needed)
function SUI.saved_note(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("dim"))
    r.ImGui_Text(ctx, "Saved straight away")
    r.ImGui_PopStyleColor(ctx)
end

-- ---------------------------------------------------------------- window size

SUI.MIN_W, SUI.MIN_H = 640, 520
SUI.DEFAULT_W, SUI.DEFAULT_H = 760, 720

function SUI.saved_size()
    local w = tonumber(r.GetExtState(PREF_SECTION, "win_w"))
    local h = tonumber(r.GetExtState(PREF_SECTION, "win_h"))
    if not w or not h then return SUI.DEFAULT_W, SUI.DEFAULT_H end
    return math.max(SUI.MIN_W, w), math.max(SUI.MIN_H, h)
end

-- Call before Begin
function SUI.next_window_size(ctx)
    local w, h = SUI.saved_size()
    local cond = r.ImGui_Cond_Appearing()
    if SUI.reset_size then
        w, h, cond = SUI.DEFAULT_W, SUI.DEFAULT_H, r.ImGui_Cond_Always()
        SUI.reset_size = nil
    end
    r.ImGui_SetNextWindowSize(ctx, w, h, cond)
    r.ImGui_SetNextWindowSizeConstraints(ctx, SUI.MIN_W, SUI.MIN_H, 4000, 4000)
end

-- Call inside the window; stores the size once the user stops resizing
function SUI.remember_size(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    w, h = math.floor(w), math.floor(h)
    if w == SUI.stored_w and h == SUI.stored_h then return end
    if r.ImGui_IsMouseDown(ctx, 0) then return end
    SUI.stored_w, SUI.stored_h = w, h
    r.SetExtState(PREF_SECTION, "win_w", tostring(w), true)
    r.SetExtState(PREF_SECTION, "win_h", tostring(h), true)
end

return SUI
