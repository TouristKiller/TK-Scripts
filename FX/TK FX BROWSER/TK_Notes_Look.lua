-- @noindex
-- How TK Notes looks: the Studio look of TK FX BROWSER (its colours, fonts and icons come from TKFXBStudio.lua),
-- with the buttons, groups and tabs of the notes window. Only drawing: what a button does is in TK_NOTES.lua.
local r = reaper
local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EXT = "TK_NOTES"
local L = { C = {} }

-- TKFXBStudio.lua reads its choices from a global `config` and draws in a global `ctx`
config = { studio_look = true, studio_font = true }
TKS = dofile(dir .. "TKFXBStudio.lua")
local S = TKS

local engine
local function theme_engine()
    if engine == nil then
        local ok, shots = pcall(function() return dofile(dir .. "TK_Screenshot_Load.lua")(dir) end)
        engine = ok and shots and shots.engine and shots.engine.theme_palette and shots.engine or false
    end
    return engine and true
end
function TKThemeRev() return theme_engine() and engine.theme_palette().key or "" end
function TKThemeReadPalette()
    if not theme_engine() then return nil end
    local p = {}
    for role, c in pairs(engine.theme_palette()) do
        if math.type(c) == "integer" then p[role] = c >> 8 elseif role == "light" then p.light = c end
    end
    return p
end

function L.load()
    config.follow_tk_theme = r.GetExtState(EXT, "look_colors") == "theme"
    config.studio_accent = tonumber(r.GetExtState(EXT, "look_accent"))
end
function L.set_theme(on)
    r.SetExtState(EXT, "look_colors", on and "theme" or "studio", true)
    L.load()
end
function L.set_accent(c)
    if c then r.SetExtState(EXT, "look_accent", tostring((c & 0xFFFFFF00) | 0xFF), true) else r.DeleteExtState(EXT, "look_accent", true) end
    L.load()
end

-- ---------------------------------------------------------------------------
-- Once a frame, around the window
-- ---------------------------------------------------------------------------
local ctx, font, bold
local SIZE = 13                                -- (drawn 1.17 times larger, see TKFXBStudio.lua)
local vars, cols = 0, 0
function L.start(c)
    if ctx ~= c then
        ctx, _G.ctx = c, c
        font, bold = S.make_font("medium", "Arial", SIZE), S.make_font("bold", "Arial", SIZE)
        r.ImGui_Attach(c, font)
        r.ImGui_Attach(c, bold)
        L.load()
    end
end
function L.font(size, heavy) S.push_font(ctx, heavy and bold or font, size or SIZE) end
function L.font_end() r.ImGui_PopFont(ctx) end

function L.push(c)
    L.start(c)
    S.palette()
    L.C = S.C
    local C = L.C
    S.push(ctx)
    vars, cols = 0, 0
    local function var(id, ...) r.ImGui_PushStyleVar(ctx, id(), ...) vars = vars + 1 end
    local function col(id, v) if id then r.ImGui_PushStyleColor(ctx, id(), v) cols = cols + 1 end end
    var(r.ImGui_StyleVar_WindowPadding, 8, 8)
    var(r.ImGui_StyleVar_ItemSpacing, 8, 6)
    var(r.ImGui_StyleVar_FramePadding, 7, 4)
    col(r.ImGui_Col_WindowBg, C.win)
    col(r.ImGui_Col_PopupBg, C.card)
    col(r.ImGui_Col_ChildBg, 0)
    col(r.ImGui_Col_Text, C.text)
    col(r.ImGui_Col_Button, C.field)
    col(r.ImGui_Col_ButtonHovered, C.on)
    col(r.ImGui_Col_FrameBg, C.well)
    col(r.ImGui_Col_FrameBgHovered, C.field)
    col(r.ImGui_Col_FrameBgActive, C.field)
    col(r.ImGui_Col_SliderGrab, C.accent)
    col(r.ImGui_Col_SliderGrabActive, C.accent)
    col(r.ImGui_Col_CheckMark, C.accent)
    col(r.ImGui_Col_ResizeGrip, C.on)
    col(r.ImGui_Col_ResizeGripHovered, C.press)
    col(r.ImGui_Col_ResizeGripActive, C.accent)
    col(r.ImGui_Col_TitleBg, C.card)
    col(r.ImGui_Col_TitleBgActive, C.card)
    L.font()
end
function L.pop()
    L.font_end()
    r.ImGui_PopStyleColor(ctx, cols)
    r.ImGui_PopStyleVar(ctx, vars)
    S.pop(ctx)
end

-- ---------------------------------------------------------------------------
-- Colours
-- ---------------------------------------------------------------------------
local function luma(c) return 0.299 * ((c >> 24) & 255) + 0.587 * ((c >> 16) & 255) + 0.114 * ((c >> 8) & 255) end
function L.readable(back, text) return math.abs(luma(back) - luma(text)) >= 70 end
-- the paper of a note without a colour of its own: the window's, unless that would hide the text
function L.paper(text)
    if L.readable(L.C.well, text) then return L.C.well end
    return luma(text) > 128 and 0x121315FF or 0xECEAE6FF
end

-- ---------------------------------------------------------------------------
-- Icons, in a box of 24 by 24; those of TKFXBStudio.lua and these
-- ---------------------------------------------------------------------------
local OWN = {}
local function icon(name, x, y, size, c)
    if not OWN[name] then return S.icon(r.ImGui_GetWindowDrawList(ctx), name, x, y, size, c) end
    local dl, k = r.ImGui_GetWindowDrawList(ctx), size / 24
    local th = math.max(1.1, 1.8 * k)
    OWN[name](function(...)
        local t = { ... }
        for i = 1, #t - 3, 2 do r.ImGui_DrawList_AddLine(dl, x + t[i] * k, y + t[i + 1] * k, x + t[i + 2] * k, y + t[i + 3] * k, c, th) end
    end, function(a, b, rad) r.ImGui_DrawList_AddCircleFilled(dl, x + a * k, y + b * k, rad * k, c) end,
    function(a, b, rad, from, to)
        r.ImGui_DrawList_PathArcTo(dl, x + a * k, y + b * k, rad * k, from, to, 14)
        r.ImGui_DrawList_PathStroke(dl, c, 0, th)
    end)
end
L.icon = icon
function OWN.auto(P, _, arc)
    arc(12, 12, 7.5, -2.9, -0.35) arc(12, 12, 7.5, 0.25, 2.8)
    P(19.5, 4.5, 19.3, 9.6, 14.3, 9.2) P(4.5, 19.5, 4.7, 14.4, 9.7, 14.8)
end
function OWN.pin(P) P(8.5, 3.5, 15.5, 3.5) P(9.5, 3.5, 9, 10.5, 6, 14, 18, 14, 15, 10.5, 14.5, 3.5) P(12, 14, 12, 21) end
function OWN.pen(P) P(4.5, 19.5, 5.7, 14.8, 16.2, 4.3, 19.7, 7.8, 9.2, 18.3, 4.5, 19.5) P(13.6, 6.9, 17.1, 10.4) end
function OWN.eraser(P) P(9, 19.5, 4, 14.5, 13.5, 5, 20, 11.500, 12, 19.5, 9, 19.5) P(8.8, 9.7, 15.3, 16.2) P(12, 19.5, 20, 19.5) end
function OWN.left_lines(P) P(4, 6, 20, 6) P(4, 12, 14, 12) P(4, 18, 17, 18) end
function OWN.center_lines(P) P(4, 6, 20, 6) P(7, 12, 17, 12) P(5.5, 18, 18.5, 18) end
function OWN.right_lines(P) P(4, 6, 20, 6) P(10, 12, 20, 12) P(7, 18, 20, 18) end
function OWN.checks(P) P(3.5, 6.5, 5.5, 8.5, 9, 4.5) P(3.5, 16.5, 5.5, 18.5, 9, 14.5) P(12.500, 6.5, 21, 6.5) P(12.500, 16.5, 21, 16.5) end
function OWN.numbers(P) P(4, 5.500, 5.500, 4.500, 5.500, 10) P(4, 14.500, 7, 14.500, 7, 16.500, 4, 19.500, 7.200, 19.500) P(11, 7, 21, 7) P(11, 17, 21, 17) end
function OWN.more(_, dot) dot(5.500, 12, 1.700) dot(12, 12, 1.700) dot(18.500, 12, 1.700) end

-- ---------------------------------------------------------------------------
-- Pieces. Each is one InvisibleButton at a given place on the screen; they answer: clicked, right-clicked
-- ---------------------------------------------------------------------------
local function text(x, y, h, c, s, size, heavy)
    L.font(size, heavy)
    local tw, th = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), x, math.floor(y + (h - th) / 2 + 0.5), c, s)
    L.font_end()
    return tw
end
L.text = text
function L.width(s, size, heavy)
    L.font(size, heavy)
    local w = r.ImGui_CalcTextSize(ctx, s)
    L.font_end()
    return w
end
-- as much of s as fits in w
function L.cut(s, w, size, heavy)
    if L.width(s, size, heavy) <= w then return s end
    local n = utf8.len(s)
    if not n then return s end
    while n > 1 do
        n = n - 1
        local short = s:sub(1, utf8.offset(s, n + 1) - 1):gsub("%s+$", "") .. "..."
        if L.width(short, size, heavy) <= w then return short end
    end
    return ""
end
local function spot(id, x, y, w, h, tip)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, math.max(1, w), h)
    local over = r.ImGui_IsItemHovered(ctx)
    if over and tip then r.ImGui_SetTooltip(ctx, tip) end
    return clicked, over and r.ImGui_IsMouseClicked(ctx, 1), over
end

-- an icon without a box: the title bar
function L.bare(id, name, x, y, size, tip, lit)
    local C = L.C
    local clicked, right, over = spot(id, x, y, size, size, tip)
    icon(name, x + size / 2 - 8, y + size / 2 - 8, 16, lit and C.accent or over and C.bright or C.dim)
    return clicked, right
end

-- { id, icon = | label = , w, on, off, tip, color } in one box; answers which was clicked and which right-clicked
function L.group_width(items)
    local w = 2
    for _, one in ipairs(items) do w = w + one.w end
    return w
end
function L.group(x, y, h, items)
    local C, dl, hit, right = L.C, r.ImGui_GetWindowDrawList(ctx), nil, nil
    local w = L.group_width(items)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.field, 7)
    r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.border, 7)
    local at = x + 1
    for _, one in ipairs(items) do
        local a, b, over = spot(one.id, at, y + 1, one.w, h - 2, one.tip)
        if a and not one.off then hit = one.id end
        if b then right = one.id end
        one.x, one.y = at, y + h + 4
        local ink = one.off and C.faint or one.color or one.on and C.accent or over and C.bright or C.text
        if one.on then r.ImGui_DrawList_AddRectFilled(dl, at + 1, y + 2, at + one.w - 1, y + h - 2, C.soft, 5)
        elseif over and not one.off then r.ImGui_DrawList_AddRectFilled(dl, at + 1, y + 2, at + one.w - 1, y + h - 2, C.on, 5) end
        if one.swatch then
            local mx, my = at + one.w / 2, y + h / 2
            r.ImGui_DrawList_AddRectFilled(dl, mx - 8, my - 8, mx + 8, my + 8, one.swatch | 0xFF, 4)
            r.ImGui_DrawList_AddRect(dl, mx - 8, my - 8, mx + 8, my + 8, S.mix(one.swatch, C.text, 0.45), 4)
            text(mx - L.width("A", 10, true) / 2, y, h, one.ink | 0xFF, "A", 10, true)
        elseif one.icon then
            local size = one.icon == "down" and 11 or 16
            icon(one.icon, at + (one.w - size) / 2, y + (h - size) / 2, size, ink)
        else
            local tail = one.down and 16 or 0
            text(at + (one.w - tail - L.width(one.label, nil, one.heavy)) / 2, y, h, ink, one.label, nil, one.heavy)
            if one.down then icon("down", at + one.w - 18, y + (h - 11) / 2, 11, C.dim) end
        end
        at = at + one.w
    end
    return hit, right
end

-- a row of choices, one of them on: { key, label }
function L.choice_width(list)
    local w = 4
    for _, one in ipairs(list) do w = w + math.ceil(L.width(one[2])) + 20 end
    return w
end
function L.choice(id, x, y, h, list, current, down)
    local C, dl, hit = L.C, r.ImGui_GetWindowDrawList(ctx), nil
    local w = L.choice_width(list) + (down and 14 or 0)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.well, 7)
    r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.border, 7)
    local at = x + 2
    for _, one in ipairs(list) do
        local bw = math.ceil(L.width(one[2])) + 20 + (down and 14 or 0)
        local a, _, over = spot(id .. one[1], at, y + 2, bw, h - 4, one[3])
        if a then hit = one[1] end
        local on = one[1] == current
        if on or over then r.ImGui_DrawList_AddRectFilled(dl, at, y + 2, at + bw, y + h - 2, on and C.accent or C.field, 5) end
        text(at + 10, y, h, on and C.on_accent or over and C.bright or C.dim, one[2])
        if down then icon("down", at + bw - 20, y + (h - 11) / 2, 11, on and C.on_accent or C.dim) end
        at = at + bw
    end
    return hit
end

function L.tab_width(name) return math.max(44, math.min(170, math.ceil(L.width(name)) + 26)) end
function L.tab(id, name, x, y, w, h, on, tip)
    local C, dl = L.C, r.ImGui_GetWindowDrawList(ctx)
    local a, b, over = spot(id, x, y, w, h, tip)
    local shown = L.cut(name, w - 18)
    if over and not on then r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 2, x + w - 2, y + h - 4, C.field, 5) end
    text(x + (w - L.width(shown)) / 2, y, h - 2, on and C.bright or over and C.text or C.dim, shown)
    if on then r.ImGui_DrawList_AddRectFilled(dl, x, y + h - 2, x + w, y + h, C.accent, 1) end
    return a, b
end

function L.card(x, y, w, h, strip)
    local C, dl = L.C, r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.card, 8)
    r.ImGui_DrawList_AddRectFilled(dl, x + 10, y + 9, x + 14, y + h - 9, strip or C.accent, 2)
end
function L.line(x1, x2, y) r.ImGui_DrawList_AddLine(r.ImGui_GetWindowDrawList(ctx), x1, y + 0.5, x2, y + 0.5, L.C.line, 1) end

-- the heading of a part of a menu
function L.heading(s)
    L.font(11)
    r.ImGui_TextColored(ctx, L.C.faint, s)
    L.font_end()
end
-- under a button: the menu that belongs to it
function L.popup(id, x, y)
    if x then r.ImGui_SetNextWindowPos(ctx, x, y, r.ImGui_Cond_Appearing()) end
    return r.ImGui_BeginPopup(ctx, id)
end
return L
