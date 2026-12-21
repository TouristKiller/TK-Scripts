-- TK Media Browser - icons, and the look and frame of the Settings window.
--
-- Only how things are drawn lives here: the line icons of the top bar and the
-- transport, and the Settings window's title row, grouped page list, cards, rows
-- and footer strip. It never reads or writes the browser's settings itself.
--
-- The frame started as a copy of TK Transport's settings_ui.lua, by way of
-- TK Trackname's; kept as its own file so the scripts never depend on each other.

local r = reaper

local SUI = {}

local PREF_SECTION = "TK_MEDIA_BROWSER_SETTINGS_UI" -- window size only

-- Colour roles, the names TK Theme publishes in palette.txt. The browser fills
-- them each frame from its own colours, or from TK Theme's while it follows one.
SUI.c = {
    panel = 0x1E1E1E, base = 0x161616, raised = 0x2D2D2D, glass = 0x262626,
    ink = 0xFFFFFF, text = 0xD6D6D6, dim = 0x6E6E6E, soft = 0x9A9A9A,
    accent = 0x2D7FE6, warn = 0xE89A3A, danger = 0xE04848,
}
SUI.search = ""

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

-- ---------------------------------------------------------------- icons

-- A polygon with round corners, filled. pts = { x1, y1, x2, y2, ... } clockwise.
local function round_poly(dl, pts, rad, c)
    local n = #pts // 2
    local function P(i) i = (i - 1) % n + 1 return pts[i * 2 - 1], pts[i * 2] end
    for i = 1, n do
        local ax, ay = P(i - 1)
        local bx, by = P(i)
        local cx, cy = P(i + 1)
        local ux, uy, vx, vy = ax - bx, ay - by, cx - bx, cy - by
        local ul, vl = math.sqrt(ux * ux + uy * uy), math.sqrt(vx * vx + vy * vy)
        local t = math.min(rad, ul / 2, vl / 2)
        r.ImGui_DrawList_PathLineTo(dl, bx + ux / ul * t, by + uy / ul * t)
        r.ImGui_DrawList_PathBezierQuadraticCurveTo(dl, bx, by, bx + vx / vl * t, by + vy / vl * t, 5)
    end
    r.ImGui_DrawList_PathFillConvex(dl, c)
end

-- Line icons in a box of 24 by 24, the set FX Browser and Kit Maker use, plus
-- the transport. An unknown name draws nothing.
function SUI.icon(dl, name, x, y, size, c)
    local k = size / 24
    local th = math.max(1.2, 2 * k)
    -- whole pixels: at 16 px a line between two of them turns into a grey smear
    local function X(v) return math.floor(x + v * k + 0.5) end
    local function Y(v) return math.floor(y + v * k + 0.5) end
    -- a line through all points
    local function P(...)
        local t = { ... }
        for i = 1, #t - 3, 2 do
            r.ImGui_DrawList_AddLine(dl, X(t[i]), Y(t[i + 1]), X(t[i + 2]), Y(t[i + 3]), c, th)
        end
    end
    local function box(a, b, d, e, rnd) r.ImGui_DrawList_AddRectFilled(dl, X(a), Y(b), X(d), Y(e), c, rnd * k) end
    local function ring(a, b, rad) r.ImGui_DrawList_AddCircle(dl, X(a) + 0.5, Y(b) + 0.5, rad * k + 0.5, c, 0, th) end
    local function poly(rad, ...)
        local t = { ... }
        for i = 1, #t, 2 do t[i], t[i + 1] = x + t[i] * k, y + t[i + 1] * k end
        round_poly(dl, t, rad * k, c)
    end
    if name == "close" then P(6, 6, 18, 18) P(18, 6, 6, 18)
    elseif name == "menu" then P(4, 7, 20, 7) P(4, 12, 20, 12) P(4, 17, 20, 17)
    elseif name == "sliders" then
        P(3, 6, 12, 6) P(17, 6, 21, 6) ring(14.5, 6, 2.2)
        P(3, 12, 6, 12) P(11, 12, 21, 12) ring(8.5, 12, 2.2)
        P(3, 18, 13, 18) P(18, 18, 21, 18) ring(15.5, 18, 2.2)
    elseif name == "up" then P(6, 15, 12, 9, 18, 15)
    elseif name == "down" then P(6, 9, 12, 15, 18, 9)
    elseif name == "play" then poly(2.6, 6, 3, 21.5, 12, 6, 21)
    elseif name == "pause" then box(5.5, 4, 10, 20, 1.4) box(14, 4, 18.5, 20, 1.4)
    elseif name == "stop" then box(5, 5, 19, 19, 2.6)
    elseif name == "prev" then box(3.5, 5, 6.3, 19, 1.2) poly(2.2, 20.5, 4, 20.5, 20, 7.5, 12)
    elseif name == "next" then poly(2.2, 3.5, 4, 16.5, 12, 3.5, 20) box(17.7, 5, 20.5, 19, 1.2)
    elseif name == "loop" then
        P(17, 1.5, 21, 5.5, 17, 9.5)
        P(7, 14.5, 3, 18.5, 7, 22.5)
        -- AddLine draws through the middle of a pixel, a path through its corner
        local h, rad = 0.5, 4 * k
        local l, t, rt, b = X(3) + h, Y(5.5) + h, X(21) + h, Y(18.5) + h
        r.ImGui_DrawList_PathLineTo(dl, l, Y(11.5) + h)
        r.ImGui_DrawList_PathArcTo(dl, l + rad, t + rad, rad, math.pi, 1.5 * math.pi, 8)
        r.ImGui_DrawList_PathLineTo(dl, rt, t)
        r.ImGui_DrawList_PathStroke(dl, c, 0, th)
        r.ImGui_DrawList_PathLineTo(dl, rt, Y(12.5) + h)
        r.ImGui_DrawList_PathArcTo(dl, rt - rad, b - rad, rad, 0, 0.5 * math.pi, 8)
        r.ImGui_DrawList_PathLineTo(dl, l, b)
        r.ImGui_DrawList_PathStroke(dl, c, 0, th)
    elseif name == "shuffle" then
        P(16, 3.5, 20.5, 3.5, 20.5, 8) P(3.5, 20.5, 20.5, 3.5)
        P(20.5, 16, 20.5, 20.5, 16, 20.5) P(14.5, 14.5, 20.5, 20.5) P(3.5, 3.5, 9, 9)
    end
end

-- An icon that is a button. bg shows behind it under the mouse. Returns clicked, hovered.
function SUI.icon_button(ctx, id, w, h, name, size, colour, hover_colour, bg)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local clicked = r.ImGui_InvisibleButton(ctx, id, w, h)
    local hovered = r.ImGui_IsItemHovered(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    if hovered and bg then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, bg, 4) end
    SUI.icon(dl, name, math.floor(x + (w - size) / 2 + 0.5), math.floor(y + (h - size) / 2 + 0.5), size,
        hovered and hover_colour or colour)
    return clicked, hovered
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
-- Call r.ImGui_EndChild only when this returned true.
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

-- opts: name, version, search (string), focus_search. Returns close_clicked, search
function SUI.title_row(ctx, opts)
    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
    local win_w = r.ImGui_GetWindowWidth(ctx)
    local h = SUI.TITLE_H
    local close = false

    -- (the window has no native title bar; its empty background drags it)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddLine(dl, win_x, win_y + h, win_x + win_w, win_y + h, SUI.col("raised"), 1)

    -- Name plate
    local name = opts.name or ""
    local frame_h = r.ImGui_GetFrameHeight(ctx)
    local y = math.floor((h - frame_h) / 2)
    r.ImGui_SetCursorPos(ctx, 10, y)
    local px, py = r.ImGui_GetCursorScreenPos(ctx)
    local tk_w = r.ImGui_CalcTextSize(ctx, "TK ")
    local name_w = r.ImGui_CalcTextSize(ctx, name)
    rect(ctx, px, py, px + tk_w + name_w + 16, py + frame_h, "glass", 4)
    r.ImGui_SetCursorPos(ctx, 18, y + 3)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SUI.col("danger"))
    r.ImGui_Text(ctx, "TK")
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx, 0, 4)
    text_col(ctx, "ink", name)
    r.ImGui_SameLine(ctx, 0, 14)
    text_col(ctx, "dim", "v" .. tostring(opts.version or ""))

    -- Search field, right side; it gives way when the window is docked narrow
    local close_w = frame_h
    local left = 10 + tk_w + name_w + 16 + 14 + r.ImGui_CalcTextSize(ctx, "v" .. tostring(opts.version or "")) + 14
    local search_x = math.max(left, win_w - 10 - close_w - 6 - 240)
    local search_w = win_w - 10 - close_w - 6 - search_x
    local search = opts.search or ""
    SUI.search_active = false
    if search_w > 60 then
        r.ImGui_SetCursorPos(ctx, search_x, y)
        if opts.focus_search then r.ImGui_SetKeyboardFocusHere(ctx) end
        r.ImGui_SetNextItemWidth(ctx, search_w)
        local _
        _, search = r.ImGui_InputTextWithHint(ctx, "##sui_search", "Search settings (Ctrl+F)", search)
        if r.ImGui_IsItemActive(ctx) or r.ImGui_IsItemDeactivated(ctx) then
            SUI.search_active = true
            if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then search = "" end
        end
    end

    r.ImGui_SetCursorPos(ctx, win_w - 10 - close_w, y)
    local hovered
    close, hovered = SUI.icon_button(ctx, "##sui_close", close_w, frame_h, "close", 16,
        SUI.col("soft"), SUI.col("danger"), SUI.col("raised"))
    if hovered then r.ImGui_SetTooltip(ctx, "Close (Esc)") end

    r.ImGui_SetCursorPos(ctx, 0, h + 1)
    return close, search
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

-- groups: { {head=, items={ {id=, label=, keywords=}, ... }}, ... }
-- opts: selected, filter, index ({ [id] = { labels } }, for search hits)
-- Returns the newly selected id (or nil)
function SUI.nav(ctx, groups, opts)
    local picked
    local filter = opts.filter or ""
    local line_h = r.ImGui_GetTextLineHeight(ctx)
    local row_h = math.floor(line_h + 8)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local any = false
    local pad = 10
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
                local avail_w = r.ImGui_GetContentRegionAvail(ctx)
                r.ImGui_PushID(ctx, tostring(it.id))
                local bx, by = r.ImGui_GetCursorScreenPos(ctx)
                local bw = math.max(1, avail_w)
                if r.ImGui_InvisibleButton(ctx, "##item", bw, row_h) then picked = it.id end
                local hovered = r.ImGui_IsItemHovered(ctx)
                if selected then
                    r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + row_h, SUI.col("raised"), 4)
                    r.ImGui_DrawList_AddRectFilled(dl, bx, by + 3, bx + 3, by + row_h - 3, SUI.col("accent"), 1)
                elseif hovered then
                    r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + row_h, SUI.col("raised", 0x80), 4)
                end
                r.ImGui_DrawList_AddText(dl, bx + pad, by + (row_h - line_h) / 2,
                    SUI.col(selected and "ink" or "text"), it.label)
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
                        r.ImGui_DrawList_AddText(dl, hx + pad + 10, hy + (sub_h - line_h) / 2,
                            SUI.col("soft"), hits[hi])
                    end
                    if #hits > 4 then
                        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + pad + 10)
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

-- The window brackets each page so rows know which page they are on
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

-- ---------------------------------------------------------------- cards and rows

SUI.LABEL_W = 184     -- where the controls start, measured from the card's left edge
SUI.CONTROL_W = 300   -- widest a slider or field gets

local function card_flags()
    return (r.ImGui_ChildFlags_AutoResizeY and r.ImGui_ChildFlags_AutoResizeY() or 0)
        | (r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0)
end

-- A card grows with its content. Use as:
--   if SUI.begin_card(ctx, "Font", "label_font") then ... SUI.end_card(ctx) end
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

-- Only when begin_card returned true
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
    local _, ly = r.ImGui_GetCursorScreenPos(ctx)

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

-- Quiet text right after a control (units, captions)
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

-- Quiet label in front of a footer control
function SUI.footer_label(ctx, text)
    r.ImGui_AlignTextToFramePadding(ctx)
    text_col(ctx, "soft", text)
    r.ImGui_SameLine(ctx)
end

-- ---------------------------------------------------------------- window size

SUI.MIN_W, SUI.MIN_H = 420, 360
SUI.DEFAULT_W, SUI.DEFAULT_H = 760, 690

function SUI.saved_size()
    local w = tonumber(r.GetExtState(PREF_SECTION, "win_w"))
    local h = tonumber(r.GetExtState(PREF_SECTION, "win_h"))
    if not w or not h then return SUI.DEFAULT_W, SUI.DEFAULT_H end
    return math.max(SUI.MIN_W, w), math.max(SUI.MIN_H, h)
end

-- Call before Begin
function SUI.next_window_size(ctx)
    local w, h = SUI.saved_size()
    r.ImGui_SetNextWindowSize(ctx, w, h, r.ImGui_Cond_Appearing())
    r.ImGui_SetNextWindowSizeConstraints(ctx, SUI.MIN_W, SUI.MIN_H, 4000, 4000)
end

-- Call inside the window; stores the size once the user stops resizing
function SUI.remember_size(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    w, h = math.floor(w), math.floor(h)
    if w == SUI.stored_w and h == SUI.stored_h then return end
    if r.ImGui_IsMouseDown(ctx, 0) then return end
    SUI.stored_w, SUI.stored_h = w, h
    -- the first frame only learns the size; nothing is written until it changes
    if SUI.size_known then
        r.SetExtState(PREF_SECTION, "win_w", tostring(w), true)
        r.SetExtState(PREF_SECTION, "win_h", tostring(h), true)
    end
    SUI.size_known = true
end

return SUI
