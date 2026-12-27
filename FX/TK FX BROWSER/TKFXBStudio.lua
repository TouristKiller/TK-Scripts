-- The Studio look of TK FX BROWSER: its colours, fonts, icons and the few shapes the
-- windows are drawn with. The look TK GTR2MIDI, TK ChordGun and TK Kit Maker have.
--
-- Only drawing lives here. What a button, menu or slider does stays in the script, on the
-- same lines for both looks, so the Classic look (Settings > GUI > Look) is the same
-- program in other clothes. Every function here answers with the Classic value when that
-- look is chosen.

local r = reaper
local S = { C = {} }
local dir = (debug.getinfo(1, "S").source:match([[^@?(.*[\/])[^\/]-$]]) or "")

S.ACCENT = 0xF0A43AFF

local function mix(a, b, t)
    local out = 0
    for s = 24, 8, -8 do
        local x, y = (a >> s) & 255, (b >> s) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out | 255
end
S.mix = mix

local function luma(c) return 0.299 * ((c >> 24) & 255) + 0.587 * ((c >> 16) & 255) + 0.114 * ((c >> 8) & 255) end

function S.fade(c, a) return (c & 0xFFFFFF00) | math.floor(math.max(0, math.min(1, a)) * 255 + 0.5) end

-- the look of the script itself (Settings > GUI > Look)
function S.look() return config ~= nil and config.studio_look ~= false end
-- the look of what is being drawn now: Settings is Studio in both
function S.on() return S.in_settings or S.look() end
function S.font_on() return S.look() and config.studio_font ~= false end
function S.settings_font_on() return config ~= nil and config.studio_font ~= false end

-- ---------------------------------------------------------------------------
-- Colours
-- ---------------------------------------------------------------------------

local function studio(accent)
    return { win = 0x161719FF, card = 0x1D1F22FF, field = 0x202226FF, on = 0x2B2D31FF, press = 0x34373CFF, line = 0x2A2C30FF,
        border = 0x2E3135FF, well = 0x121315FF, text = 0xEBE7DFFF, dim = 0x9A9CA1FF, faint = 0x76797FFF, bright = 0xFFFFFFFF,
        accent = accent, good = 0x8FD4A8FF, warn = 0xE0904AFF, bad = 0xE5484DFF }
end

-- From the REAPER theme's palette (0xRRGGBB by role, see TKThemeReadPalette).
local function from_theme(p)
    local function c(v) return (v << 8) | 255 end
    local light = p.light
    local ink = light and 0x000000FF or 0xFFFFFFFF
    local win, field = c(p.panel), c(p.raised)
    local card = light and mix(win, 0xFFFFFFFF, 0.45) or c(p.base)
    local text = c(p.text)
    local dim = p.soft and c(p.soft) or mix(text, card, 0.35)
    return { win = win, card = card, field = field, on = mix(field, ink, 0.08), press = mix(field, ink, 0.14), line = mix(card, ink, light and 0.12 or 0.08),
        border = mix(field, ink, light and 0.14 or 0.09), well = c(p.glass), text = text, dim = dim, faint = mix(dim, card, 0.35), bright = c(p.ink),
        accent = c(p.accent), good = light and 0x1F7A45FF or 0x8FD4A8FF, warn = p.warn and c(p.warn) or 0xE0904AFF, bad = p.danger and c(p.danger) or 0xE5484DFF }
end

-- From the grey sliders in Settings.
local function from_own(accent)
    local function g(v, d) v = math.max(0, math.min(255, math.floor(tonumber(v) or d))) return (v << 24) | (v << 16) | (v << 8) | 255 end
    local win, field, text = g(config.background_gray, 22), g(config.button_background_gray, 52), g(config.text_gray, 200)
    local ink = luma(win) > 128 and 0x000000FF or 0xFFFFFFFF
    return { win = win, card = mix(win, ink, 0.04), field = field, on = g(config.button_hover_gray, 71), press = g(config.frame_bg_active_gray, 91), line = mix(win, ink, 0.10),
        border = mix(field, ink, 0.08), well = g(config.frame_bg_gray, 16), text = text, dim = mix(text, win, 0.32), faint = mix(text, win, 0.5), bright = mix(text, ink, 0.5),
        accent = accent, good = 0x8FD4A8FF, warn = 0xE0904AFF, bad = 0xE5484DFF }
end

local state = { sig = nil, rev = nil, pal = nil }

-- Fills S.C. Answers what it was made from.
function S.palette()
    local accent = tonumber(config.studio_accent) or S.ACCENT
    local sig
    if config.follow_tk_theme then
        local rev = TKThemeRev()
        if state.rev ~= rev or state.pal == nil then state.rev, state.pal = rev, TKThemeReadPalette() or false end
        sig = state.pal and "tk" .. rev or "studio" .. accent
    elseif config.studio_colors == "own" then
        sig = table.concat({ "own", accent, config.background_gray or 0, config.button_background_gray or 0, config.text_gray or 0, config.button_hover_gray or 0,
            config.frame_bg_active_gray or 0, config.frame_bg_gray or 0 }, ",")
    else
        sig = "studio" .. accent
    end
    if sig ~= state.sig then
        state.sig = sig
        local C = sig:sub(1, 2) == "tk" and from_theme(state.pal) or (sig:sub(1, 3) == "own" and from_own(accent) or studio(accent))
        C.light = luma(C.win) > 128
        C.soft = mix(C.card, C.accent, C.light and 0.30 or 0.22) -- a chosen thing's background
        C.hover = mix(C.field, C.accent, 0.10)
        C.on_accent = luma(C.accent) > 130 and 0x1A1306FF or 0xFFFFFFFF
        C.sel = S.fade(C.accent, 0.19) -- a chosen row or tile
        -- Between sections: from the window and the text, so it shows on any palette (TK
        -- Theme's cards can be darker than its windows), but quieter than Classic's grey.
        C.sep = mix(C.win, C.text, C.light and 0.22 or 0.15)
        C.soft_on = mix(C.soft, C.accent, 0.12)
        C.soft_dim = mix(C.card, C.accent, C.light and 0.16 or 0.11)
        S.C = C
    end
    return sig
end

-- Once a frame, before anything is drawn: hands the colours to the config.*_color fields that
-- the rest of the script draws with. Your own colours are kept as the *_gray values and are
-- never touched.
function S.apply()
    local sig = S.palette()
    local C = S.C
    STRIP_ACCENT, STRIP_WARN = C.accent, C.warn
    if sig:sub(1, 3) == "own" then -- every slider keeps doing what it says
        TKThemeGrayColors()
        config.checkmark_color = C.accent
        return true
    end
    config.background_color = S.fade(C.win, config.window_alpha or 1)
    config.dropdown_bg_color = C.card
    config.text_color = C.text
    config.button_background_color = C.field
    config.button_hover_color = C.on
    config.frame_bg_color = C.well
    config.frame_bg_hover_color = mix(C.well, C.text, 0.05)
    config.frame_bg_active_color = mix(C.well, C.accent, 0.12)
    config.slider_grab_color = C.accent
    config.slider_active_color = mix(C.accent, 0xFFFFFFFF, 0.2)
    config.tab_color = C.field
    config.tab_hovered_color = C.on
    config.checkmark_color = C.accent
    config.tk_border_color = C.border
    config.tk_name_color = C.text
    return true
end

-- The colour of a role here, or the colour the Classic look has in this place.
function S.col(classic, role)
    if not S.on() then return classic end
    return S.C[role] or classic
end

-- The names in the Uniform layout: a colour you chose yourself stays.
function S.uniform_name()
    if S.on() then return S.dflt(config.uniform_name_color, 0xC0C0C0FF, "text") end
    return config.tk_name_color or config.uniform_name_color or 0xC0C0C0FF
end

-- A colour the user can set, whose old default stands for "not set": then the look's own.
function S.dflt(v, classic_default, role)
    v = v or classic_default
    if S.on() and v == classic_default then return S.C[role] end
    return v
end

-- A button that is on: a tint of its own colour, so the text on it stays readable.
function S.lit(classic, role)
    if not S.on() then return classic end
    return mix(S.C.field, S.C[role], S.C.light and 0.40 or 0.45)
end

-- ---------------------------------------------------------------------------
-- The styles of every window, on top of the ones the script pushes itself
-- ---------------------------------------------------------------------------
local pushed = { vars = 0, cols = 0 }

function S.push(ctx)
    S.ready_spare(ctx)
    pushed.vars, pushed.cols = 0, 0
    if not S.on() then
        STRIP_ACCENT, STRIP_WARN = 0x5BA0E0FF, 0xE0A040FF
        return
    end
    local C = S.C
    local function var(id, a, b)
        if not id then return end
        if b then r.ImGui_PushStyleVar(ctx, id(), a, b) else r.ImGui_PushStyleVar(ctx, id(), a) end
        pushed.vars = pushed.vars + 1
    end
    local function col(id, c)
        if not id then return end
        r.ImGui_PushStyleColor(ctx, id(), c)
        pushed.cols = pushed.cols + 1
    end
    var(r.ImGui_StyleVar_FrameRounding, 6)
    var(r.ImGui_StyleVar_ChildRounding, 6)
    var(r.ImGui_StyleVar_PopupRounding, 8)
    var(r.ImGui_StyleVar_WindowRounding, 9)
    var(r.ImGui_StyleVar_ScrollbarRounding, 5)
    var(r.ImGui_StyleVar_ScrollbarSize, 10)
    col(r.ImGui_Col_ButtonActive, C.press)
    col(r.ImGui_Col_Header, C.soft)
    col(r.ImGui_Col_HeaderHovered, C.on)
    col(r.ImGui_Col_HeaderActive, C.press)
    col(r.ImGui_Col_Separator, C.sep)
    col(r.ImGui_Col_Border, C.border)
    col(r.ImGui_Col_TextDisabled, C.faint)
    col(r.ImGui_Col_ScrollbarBg, 0)
    col(r.ImGui_Col_ScrollbarGrab, C.on)
    col(r.ImGui_Col_ScrollbarGrabHovered, C.press)
    col(r.ImGui_Col_ScrollbarGrabActive, C.accent)
end

function S.pop(ctx)
    if pushed.vars > 0 then r.ImGui_PopStyleVar(ctx, pushed.vars) end
    if pushed.cols > 0 then r.ImGui_PopStyleColor(ctx, pushed.cols) end
    pushed.vars, pushed.cols = 0, 0
end

-- ---------------------------------------------------------------------------
-- Fonts: Barlow Semi Condensed (fonts/, SIL Open Font Licence). It runs narrower and
-- smaller than the system faces, so a size asked for is drawn a little larger.
-- ---------------------------------------------------------------------------
-- The -TKFXB copies have their line box moved down (_dev/facelift/make_fonts.py): as it
-- comes, Barlow sits 1.5 pixels low in every button ReaImGui centres. They also have a few signs
-- Barlow lacks and the script puts next to names: stars, pin, dots, triangles, square, arrow.
local FACE = { medium = "BarlowSemiCondensed-Medium-TKFXB.ttf", bold = "BarlowSemiCondensed-SemiBold-TKFXB.ttf" }
local GROW = 1.17
local ours = setmetatable({}, { __mode = "k" })

-- The Settings window has a fixed height and no scrollbar: its font grows less, so that its
-- rows stay as high as they were.
local function size_of(size, settings) return math.max(9, math.floor((size or 12) * (settings and 1.08 or GROW) + 0.5)) end

-- In the place of ImGui_CreateFont: our face, or `name` when it is off or missing.
function S.make_font(face, name, size, settings)
    if not settings then S.own_font = name end -- the spare below
    local path = dir .. "fonts/" .. FACE[face]
    if (settings and S.settings_font_on() or S.font_on()) and r.file_exists(path) then
        local ok, font
        if r.ImGui_CreateFontFromFile then ok, font = pcall(r.ImGui_CreateFontFromFile, path)
        else ok, font = pcall(r.ImGui_CreateFont, path, size_of(size)) end
        if ok and font then ours[font] = settings and "settings" or "main" return font end
    end
    local font = r.ImGui_CreateFont(name, size)
    ours[font] = nil -- it can get the address a font of ours had
    return font
end

-- In the place of ImGui_PushFont.
function S.push_font(ctx, font, size, ...)
    if size and ours[font] then return r.ImGui_PushFont(ctx, font, size_of(size, ours[font] == "settings"), ...) end
    if size == nil then return r.ImGui_PushFont(ctx, font) end
    return r.ImGui_PushFont(ctx, font, size, ...)
end

-- Barlow has the Latin letters and the usual signs. A font from a file borrows nothing from
-- the system, so a star, or a track name in Cyrillic or Japanese, would come out as question
-- marks. A text that holds such a character is drawn in your own font instead: the text
-- functions below look at their strings first. ASCII costs one find.
local COVERED = { 160,275,278,299,301,305,307,311,313,318,320,328,330,333,335,382,399,399,402,402,416,417,431,432,461,462,468,468,485,485,487,487,489,489,495,495,511,511,
    536,539,543,543,552,553,567,567,601,601,658,658,699,700,710,711,713,713,728,733,768,772,774,780,786,787,795,795,803,803,806,808,821,824,916,916,937,937,956,956,960,960,
    7808,7813,7840,7929,8208,8208,8211,8212,8216,8218,8220,8222,8224,8226,8230,8230,8240,8240,8242,8243,8249,8250,8260,8260,8308,8313,8355,8355,8364,8364,8378,8378,8381,8381,
    8467,8467,8482,8482,8486,8486,8494,8494,8539,8542,8594,8594,8706,8706,8710,8710,8719,8719,8721,8722,8725,8725,8729,8730,8734,8734,8747,8747,8776,8776,8800,8800,8804,8805,9632,9632,9654,9654,9660,9660,9674,9675,9679,9679,9733,9734,
    10217,10217,64257,64258, 128204,128204 }
local known, known_n = {}, 0

local function lacks(s)
    local hit = known[s]
    if hit ~= nil then return hit end
    hit = false
    local shown = s:match("^(.-)##") or s
    if not utf8.len(shown) then hit = true
    else
        for _, c in utf8.codes(shown) do
            if c > 127 then
                local ok = false
                for i = 1, #COVERED, 2 do if c >= COVERED[i] and c <= COVERED[i + 1] then ok = true break end end
                if not ok then hit = true break end
            end
        end
    end
    if known_n > 4000 then known, known_n = {}, 0 end
    known[s], known_n = hit, known_n + 1
    return hit
end

local spare = { font = nil, name = nil, on = false, open = {} }

-- Puts your own font in place when one of the strings needs it; says whether it did.
local function borrow(ctx, ...)
    for i = 1, math.min(5, select("#", ...)) do
        local v = select(i, ...)
        if type(v) == "string" and v:find("[\128-\255]") and lacks(v) then
            if not (spare.font and ours[r.ImGui_GetFont(ctx)]) then return false end
            r.ImGui_PushFont(ctx, spare.font, math.floor(r.ImGui_GetFontSize(ctx) / GROW + 0.5))
            return true
        end
    end
    return false
end

local function give_back(ctx, borrowed, ...)
    if borrowed then r.ImGui_PopFont(ctx) end
    return ...
end

-- The script's own copy of the API: no other script sees this.
local function wrap_text_functions()
    for name in ("Text TextColored TextDisabled TextWrapped LabelText BulletText SeparatorText Button SmallButton Checkbox RadioButton RadioButtonEx Selectable MenuItem "
        .. "SetTooltip SetItemTooltip TreeNode TreeNodeEx CollapsingHeader InputText InputTextWithHint InputTextMultiline Combo CalcTextSize"):gmatch("%a+") do
        local f = r["ImGui_" .. name]
        if f then
            r["ImGui_" .. name] = function(ctx, ...)
                if not spare.on then return f(ctx, ...) end
                return give_back(ctx, borrow(ctx, ...), f(ctx, ...))
            end
        end
    end
    local add = r.ImGui_DrawList_AddText
    r.ImGui_DrawList_AddText = function(dl, x, y, c, text, ...)
        if not spare.on then return add(dl, x, y, c, text, ...) end
        local ctx = _G.ctx
        return give_back(ctx, borrow(ctx, text), add(dl, x, y, c, text, ...))
    end
    -- What opens a window of its own keeps the font until it is closed.
    for _, name in ipairs({ "Menu", "Combo" }) do
        local begin, finish = r["ImGui_Begin" .. name], r["ImGui_End" .. name]
        r["ImGui_Begin" .. name] = function(ctx, ...)
            local lent = spare.on and borrow(ctx, ...)
            local open = begin(ctx, ...)
            if open then spare.open[#spare.open + 1] = lent or false
            elseif lent then r.ImGui_PopFont(ctx) end
            return open
        end
        r["ImGui_End" .. name] = function(ctx)
            finish(ctx)
            if table.remove(spare.open) then r.ImGui_PopFont(ctx) end
        end
    end
end

-- Once a frame, before the first window.
function S.ready_spare(ctx)
    spare.open = {}
    spare.on = (S.font_on() or S.in_settings and S.settings_font_on()) and r.ImGui_GetFont ~= nil
    if not spare.on then return end
    local name = S.own_font or "Arial"
    if spare.name ~= name or spare.ctx ~= ctx then
        spare.name, spare.ctx, spare.font = name, ctx, r.ImGui_CreateFont(name, 12)
        r.ImGui_Attach(ctx, spare.font)
    end
end

-- ---------------------------------------------------------------------------
-- Labels
-- ---------------------------------------------------------------------------

-- A text for this look on a widget of the script. The ID is made from the Classic label,
-- behind ##@ (the tests compare the two looks by it).
function S.label(classic, text)
    if not S.on() then return classic end
    return text .. "##@" .. classic
end

-- "FX CHAINS" > "FX chains". Names that are abbreviations keep their capitals.
local KEEP = { FX = true, ["I/O"] = true, VST = true, JS = true, GUI = true }
local cased = {}
function S.sentence(s)
    local hit = cased[s]
    if hit then return hit end
    local first = true
    local out = s:gsub("%S+", function(w)
        local res = KEEP[w] and w or (first and (w:sub(1, 1) .. w:sub(2):lower()) or w:lower())
        first = false
        return res
    end)
    cased[s] = out
    return out
end

-- ---------------------------------------------------------------------------
-- Icons, in a box of 24 by 24
-- ---------------------------------------------------------------------------
function S.icon(dl, name, x, y, size, c)
    local k = size / 24
    local th = math.max(1.1, 1.8 * k)
    local function L(a, b, d, e) r.ImGui_DrawList_AddLine(dl, x + a * k, y + b * k, x + d * k, y + e * k, c, th) end
    local function P(...)
        local t = { ... }
        for i = 1, #t - 3, 2 do L(t[i], t[i + 1], t[i + 2], t[i + 3]) end
    end
    local function box(a, b, d, e, rnd) r.ImGui_DrawList_AddRect(dl, x + a * k, y + b * k, x + d * k, y + e * k, c, (rnd or 0) * k, 0, th) end
    local function ring(a, b, rad) r.ImGui_DrawList_AddCircle(dl, x + a * k, y + b * k, rad * k, c, 0, th) end
    local function disc(a, b, rad) r.ImGui_DrawList_AddCircleFilled(dl, x + a * k, y + b * k, rad * k, c) end
    if name == "close" then L(6, 6, 18, 18) L(18, 6, 6, 18)
    elseif name == "panel" then box(3, 4, 21, 20, 2) L(10, 4, 10, 20)
    elseif name == "eye" or name == "eye_off" then
        for _, s in ipairs({ -1, 1 }) do
            r.ImGui_DrawList_AddBezierCubic(dl, x + 2 * k, y + 12 * k, x + 7 * k, y + (12 + 8.5 * s) * k, x + 17 * k, y + (12 + 8.5 * s) * k, x + 22 * k, y + 12 * k, c, th)
        end
        ring(12, 12, 3)
        if name == "eye_off" then L(5, 20, 19, 4) end
    elseif name == "image" or name == "image_off" then
        box(3, 4, 21, 20, 2) ring(8.5, 9.5, 1.6) P(4, 18, 10, 13, 13, 15.5, 16, 11, 20.5, 16)
        if name == "image_off" then L(3, 22, 21, 2) end
    elseif name == "sliders" then
        L(3, 6, 12, 6) L(17, 6, 21, 6) ring(14.5, 6, 2.2)
        L(3, 12, 6, 12) L(11, 12, 21, 12) ring(8.5, 12, 2.2)
        L(3, 18, 13, 18) L(18, 18, 21, 18) ring(15.5, 18, 2.2)
    elseif name == "search" then ring(10.5, 10.5, 6) L(15, 15, 20, 20)
    elseif name == "left" then P(15, 6, 9, 12, 15, 18)
    elseif name == "right" then P(9, 6, 15, 12, 9, 18)
    elseif name == "down" then P(6, 9, 12, 15, 18, 9)
    elseif name == "plus" then L(6, 12, 18, 12) L(12, 6, 12, 18)
    elseif name == "star" then
        local t = {}
        for i = 0, 10 do
            local a, rad = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and 9.5 or 4.2
            t[#t + 1] = 12 + math.cos(a) * rad t[#t + 1] = 12.5 + math.sin(a) * rad
        end
        P(table.unpack(t))
    elseif name == "folder" then P(3, 19, 3, 5, 9, 5, 11, 8, 21, 8, 21, 19, 3, 19)
    elseif name == "folders" then P(6, 16, 6, 4, 11, 4, 13, 6.5, 21, 6.5, 21, 16, 6, 16) P(3, 9, 3, 20, 17, 20)
    elseif name == "grid" then box(4, 4, 11, 11, 1.5) box(13, 4, 20, 11, 1.5) box(4, 13, 11, 20, 1.5) box(13, 13, 20, 20, 1.5)
    elseif name == "tag" then P(3, 4, 12, 4, 20.5, 12.5, 12.5, 20.5, 3, 12, 3, 4) disc(7.5, 8.5, 1.5)
    elseif name == "person" then ring(12, 8, 3.8) r.ImGui_DrawList_PathArcTo(dl, x + 12 * k, y + 21 * k, 7.5 * k, math.pi, 2 * math.pi, 12) r.ImGui_DrawList_PathStroke(dl, c, 0, th)
    elseif name == "chain" then box(2, 8, 9, 16, 2) box(15, 8, 22, 16, 2) L(9, 12, 15, 12)
    elseif name == "template" then box(4, 4, 20, 20, 2) L(4, 9.5, 20, 9.5) L(4, 14.5, 20, 14.5)
    elseif name == "project" then P(5, 3, 14, 3, 19, 8, 19, 21, 5, 21, 5, 3) P(14, 3, 14, 8, 19, 8)
    elseif name == "send" then P(3, 8, 20, 8) P(16, 4, 20, 8, 16, 12) P(21, 16, 4, 16) P(8, 12.5, 4, 16, 8, 20)
    elseif name == "bolt" then P(13, 3, 5, 14, 11.5, 14, 10.5, 21, 19, 10, 12, 10, 13, 3)
    elseif name == "note" then box(5, 3, 19, 21, 2) L(8.5, 8, 15.5, 8) L(8.5, 12, 15.5, 12) L(8.5, 16, 12.5, 16)
    elseif name == "code" then P(8, 6, 2.5, 12, 8, 18) P(16, 6, 21.5, 12, 16, 18)
    elseif name == "box" then P(12, 3, 20, 7.5, 20, 16.5, 12, 21, 4, 16.5, 4, 7.5, 12, 3) P(4, 7.5, 12, 12, 20, 7.5) L(12, 12, 12, 21)
    elseif name == "film" then box(3, 5, 21, 19, 2) L(8, 5, 8, 19) L(16, 5, 16, 19)
    elseif name == "recent" then ring(12, 12, 8.5) P(12, 7, 12, 12, 15.5, 14)
    elseif name == "list" then for i = 0, 2 do disc(5, 6 + 6 * i, 1.4) L(9.5, 6 + 6 * i, 20, 6 + 6 * i) end
    end
end

-- The buttons of the track header: the icon of DrawIconButton in this look.
local BUTTON_ICON = { plus = "panel", gear = "sliders", trackicon = "image", trackicon_off = "image_off" }
function S.button_icon(dl, kind, x, y, size, hovered, plain_plus)
    local C = S.C
    local name = (kind == "plus" and plain_plus) and "plus" or BUTTON_ICON[kind] or kind
    local i = math.floor(math.min(size * 0.75, 18))
    local at = math.floor((size - i) / 2 + 0.5)
    local c = hovered and (kind == "close" and C.bad or C.bright) or C.dim
    S.icon(dl, name, x + at, y + at, i, c)
end

-- ---------------------------------------------------------------------------
-- Rows with an icon: the menus and entries of the main window. Call row() for the label,
-- draw the widget, then call the function it returned.
-- ---------------------------------------------------------------------------
local ROW = { FAVORITES = "star", CUSTOM = "folder", ["ALL PLUGINS"] = "grid", CATEGORY = "tag", DEVELOPER = "person", FOLDERS = "folders", ["FX CHAINS"] = "chain",
    ["TRACK TEMPLATES"] = "template", CONTAINER = "box", ["VIDEO PROCESSOR"] = "film", PROJECTS = "project", ["SEND/RECEIVE"] = "send", ACTIONS = "bolt", NOTES = "note",
    ["FX CHAIN BUILDER"] = "chain", SCRIPTS = "code", RECENT = "recent" }
local NAME = { ["SEND/RECEIVE"] = "Sends and receives", RECENT = false }
local function nothing() end

-- Menus: ImGui's own arrow is a big triangle in the text colour, so the row is drawn here
-- and the widget underneath keeps its text clear. Selectables draw their own text.
function S.row(ctx, key, classic, text, count, color, active, menu)
    if not S.on() then return classic, nothing end
    local C = S.C
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = (r.ImGui_GetContentRegionAvail(ctx))
    local _, h = r.ImGui_CalcTextSize(ctx, "A")
    local sp = math.max(1, (r.ImGui_CalcTextSize(ctx, "    ")) / 4)
    text = text or NAME[key] or S.sentence(key)
    local pad = math.ceil(23 / sp)
    local label = string.rep(" ", pad) .. text .. "##@" .. classic
    local function draw()
        local size = math.min(15, h)
        S.icon(dl, ROW[key] or "folder", x + 3, y + math.floor((h - size) / 2 + 0.5), size, active and C.accent or color or C.dim)
        if menu then
            r.ImGui_DrawList_AddText(dl, x + pad * sp, y, color or C.text, text)
            S.icon(dl, "right", x + w - 15, y + math.floor((h - 12) / 2 + 0.5), 12, C.faint)
        end
        if count and count > 0 and w > 150 then
            local s = tostring(count)
            local tw = r.ImGui_CalcTextSize(ctx, s)
            r.ImGui_DrawList_AddText(dl, x + w - 22 - tw, y, C.faint, s)
        end
        if active then r.ImGui_DrawList_AddCircleFilled(dl, x + w - 9, y + h / 2, 3, C.accent) end
    end
    if not menu then return label, draw end
    -- Drawn before the widget: once the menu is open the draw list is the menu's own. The
    -- highlight then lies over the text, so it is a thin veil.
    draw()
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), S.fade(C.accent, 0.20))
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), S.fade(C.accent, 0.12))
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), S.fade(C.accent, 0.20))
    return label, function() r.ImGui_PopStyleColor(ctx, 4) end
end

function S.selectable(ctx, key, classic, text, active, ...)
    local label, finish = S.row(ctx, key, classic, text, nil, nil, active)
    local clicked = r.ImGui_Selectable(ctx, label, ...)
    if S.on() then finish() end
    return clicked
end

function S.size(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

-- The name in front of a control.
function S.dim_text(ctx, s)
    if not S.on() then return r.ImGui_Text(ctx, s) end
    r.ImGui_TextColored(ctx, S.C.dim, s)
end

-- The search box: room on the left for its icon.
function S.search_begin(ctx)
    if S.on() then r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 23, 3) end
end
function S.search_end(ctx)
    if not S.on() then return end
    r.ImGui_PopStyleVar(ctx)
    local x, y = r.ImGui_GetItemRectMin(ctx)
    local x2, y2 = r.ImGui_GetItemRectMax(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local active = r.ImGui_IsItemActive(ctx)
    S.icon(dl, "search", x + 6, y + (y2 - y - 14) / 2, 14, active and S.C.accent or S.C.dim)
    if active then r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x2 - 0.5, y2 - 0.5, S.C.accent, 6) end
end

-- Previous and next track.
function S.arrow_button(ctx, classic, icon)
    if not S.on() then return r.ImGui_Button(ctx, classic, 20, 20) end
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    local clicked = r.ImGui_Button(ctx, "##@" .. classic, 22, 22)
    r.ImGui_PopStyleVar(ctx)
    S.icon(r.ImGui_GetWindowDrawList(ctx), icon, x + 4, y + 4, 14, r.ImGui_IsItemHovered(ctx) and S.C.bright or S.C.dim)
    return clicked
end

-- ---------------------------------------------------------------------------
-- Section headers
-- ---------------------------------------------------------------------------

-- A quiet line with the section's name and an arrow.
function S.section(ctx, dl, x, y, w, h, label, open, hovered)
    local C = S.C
    r.ImGui_DrawList_AddLine(dl, x, y + 0.5, x + w, y + 0.5, C.sep)
    local tw, th = r.ImGui_CalcTextSize(ctx, label)
    local c = hovered and C.bright or C.dim
    S.icon(dl, open and "down" or "right", x + 2, y + (h - 12) / 2 + 1, 12, c)
    r.ImGui_DrawList_AddText(dl, x + 20, y + math.floor((h - th) / 2 + 1), c, label)
end

-- One part of TRACK | ITEM | INPUT. `first` and `last` round the outside.
function S.segment(ctx, dl, x, y, w, h, label, open, hovered, thumb_mode)
    local C = S.C
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, open and C.accent or (hovered and C.on or C.field), 6)
    if not open then r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, C.border, 6) end
    local text = S.sentence(label)
    local tw, th = r.ImGui_CalcTextSize(ctx, text)
    local c = open and C.on_accent or (hovered and C.bright or C.dim)
    local icon = open and thumb_mode ~= nil and w > tw + 40
    local tx = math.floor(x + (w - tw - (icon and 18 or 0)) / 2)
    r.ImGui_DrawList_AddText(dl, tx, y + math.floor((h - th) / 2 + 0.5), c, text)
    if icon then S.icon(dl, thumb_mode and "image" or "list", tx + tw + 6, y + (h - 12) / 2, 12, c) end
end

function S.header_height() return S.on() and 22 or 20 end

-- ---------------------------------------------------------------------------
-- The track header
-- ---------------------------------------------------------------------------
S.HEADER_TOP = 24 -- the row of icons
function S.track_header_height(line_h) return S.HEADER_TOP + math.floor(line_h * 2) + 18 end

function S.track_header(ctx, w, h, track_color)
    local C = S.C
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetWindowPos(ctx)
    local a, b = r.ImGui_CalcTextSize(ctx, "TK")
    local bw = r.ImGui_CalcTextSize(ctx, "FX BROWSER")
    local total = a + 4 + bw
    if w - 62 - 42 > total + 8 then
        local tx, ty = math.floor(x + 62 + (w - 104 - total) / 2), y + math.floor((20 - b) / 2)
        r.ImGui_DrawList_AddText(dl, tx, ty, C.bad, "TK")
        r.ImGui_DrawList_AddText(dl, tx + a + 4, ty, C.dim, "FX BROWSER")
    end
    local top = y + S.HEADER_TOP
    r.ImGui_DrawList_AddRectFilled(dl, x, top, x + w, y + h, C.card, 7)
    r.ImGui_DrawList_AddRect(dl, x + 0.5, top + 0.5, x + w - 0.5, y + h - 0.5, C.line, 7)
    r.ImGui_DrawList_AddRectFilled(dl, x + 7, top + 8, x + 11, y + h - 8, track_color, 2)
end

-- ---------------------------------------------------------------------------
-- The screenshot window
-- ---------------------------------------------------------------------------

-- Under the name on a screenshot: dark at the bottom, fading out upwards.
function S.shade(dl, x, y, w, h)
    local top = math.max(0, h * 0.6)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, x, y - top, x + w, y + h, 0x00000000, 0x00000000, 0x000000D8, 0x000000D8)
end

-- The plugin type: a dark chip with the type's colour as text and edge.
function S.badge(dl, x, y, w, h, color, text)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, 0x000000C8, 5)
    r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, S.fade(color, 0.55), 5)
    local tw, th = r.ImGui_CalcTextSize(_G.ctx, text)
    r.ImGui_DrawList_AddText(dl, x + math.floor((w - tw) / 2 + 0.5), y + math.floor((h - th) / 2 + 0.5), color, text)
end

-- A favourite: a star on a dark disc.
function S.favourite(dl, x, y, size)
    local d = math.max(14, size + 4)
    local cx, cy = x + size - d / 2, y + size - d / 2
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, d / 2, 0x000000B8)
    S.icon(dl, "star", cx - d * 0.36, cy - d * 0.38, d * 0.72, S.C.accent)
end

-- The track at the top of the browser panel: a strip in its colour.
function S.strip(ctx, color)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetWindowPos(ctx)
    local h = r.ImGui_GetWindowHeight(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 4, x + 5, y + h - 4, color, 1.5)
end

-- The sections of the browser panel: text on the panel itself, no coloured bar. The rows
-- below them (All plugins, Category...) already ask for a see-through header: those are
-- left alone. Says how many colours to pop afterwards.
function S.quiet_header(ctx, own_text)
    if not S.on() then return nil end
    if r.ImGui_GetStyleColor(ctx, r.ImGui_Col_Header()) & 0xFF == 0 then return nil end
    local C = S.C
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), 0)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), C.on)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), C.press)
    if own_text then return 3 end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.dim)
    return 4
end

-- ---------------------------------------------------------------------------
-- The Settings window: the search and the tabs in a panel on the left, the open tab's
-- sections as cards on the right in a scrolling pane, Save / Close / Reset below.
-- Every control inside is the script's own, on its own lines; only the frame is new. With the
-- Classic look this window is still drawn in Studio: settings_begin and settings_end put its
-- colours and styles around it, and leave the config.*_color fields of the script alone.
local SET = { nav_w = 152, foot_h = 32, body = false, card = nil, heights = {}, tabs = {}, tab = nil }
S.SET = SET

local around = nil -- how many styles settings_begin pushed

function S.settings_begin(ctx)
    S.in_settings = true
    around = nil
    if S.look() then return end
    S.palette()
    local C, n = S.C, 0
    local function col(id, c) r.ImGui_PushStyleColor(ctx, id(), c) n = n + 1 end
    col(r.ImGui_Col_WindowBg, S.fade(C.win, config.window_alpha or 1))
    col(r.ImGui_Col_Text, C.text)
    col(r.ImGui_Col_Button, C.field)
    col(r.ImGui_Col_ButtonHovered, C.on)
    col(r.ImGui_Col_FrameBg, C.well)
    col(r.ImGui_Col_FrameBgHovered, mix(C.well, C.text, 0.05))
    col(r.ImGui_Col_FrameBgActive, mix(C.well, C.accent, 0.12))
    col(r.ImGui_Col_PopupBg, C.card)
    col(r.ImGui_Col_CheckMark, C.accent)
    around = n
    S.push(ctx)
end

function S.settings_end(ctx)
    S.in_settings = false
    if not around then return end
    S.pop(ctx)
    r.ImGui_PopStyleColor(ctx, around)
    around, spare.on = nil, false
end

function S.settings_window(ctx, w, h, flags)
    -- the old pages are laid out for 640 pixels: the pane on the right keeps that
    local min_w = SET.nav_w + 640 + 40
    r.ImGui_SetNextWindowSize(ctx, min_w + 16, h, r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSizeConstraints(ctx, min_w, 420, 4000, 4000)
    return r.ImGui_Begin(ctx, "Settings", true, flags)
end

-- The cross at the top right, level with the title. Answers true when it is clicked.
function S.settings_close(ctx)
    local x, y = r.ImGui_GetCursorPos(ctx)
    local size = 24
    r.ImGui_SetCursorPos(ctx, r.ImGui_GetWindowWidth(ctx) - size - 6, 3)
    local clicked = r.ImGui_InvisibleButton(ctx, "##tkfxb_settings_close", size, size)
    local hovered = r.ImGui_IsItemHovered(ctx)
    local sx, sy = r.ImGui_GetItemRectMin(ctx)
    S.button_icon(r.ImGui_GetWindowDrawList(ctx), "close", sx, sy, size, hovered)
    r.ImGui_SetCursorPos(ctx, x, y)
    return clicked
end

-- the pages, for the panel on the left
function S.settings_tabs(tabs) SET.tabs = tabs end

local TAB_NAME = { ["PLUGIN MGR"] = "Plugin manager", ["SHOTS WINDOW"] = "Screenshots window", ["IMAGES"] = "Images and adding" }
local function sec_name(t) return TAB_NAME[t] or S.sentence((t:gsub(":%s*$", ""))) end

-- the tabs on the left and the start of the pane on the right
function S.settings_body_begin(ctx, tab)
    local C = S.C
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), C.card)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ChildRounding(), 6)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 8)
    if r.ImGui_BeginChild(ctx, "##tkfxb_settings_nav", SET.nav_w, -SET.foot_h, r.ImGui_ChildFlags_AlwaysUseWindowPadding and r.ImGui_ChildFlags_AlwaysUseWindowPadding() or 0) then
        if not S.settings_search(ctx) then
            r.ImGui_Dummy(ctx, 0, 2)
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_SelectableTextAlign(), 0, 0.5)
            for _, t in ipairs(SET.tabs) do
                local on = t == tab
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), C.on)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), C.on)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), C.press)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), on and C.text or C.dim)
                if r.ImGui_Selectable(ctx, "  " .. sec_name(t) .. "##tkfxb_tab_" .. t, on, 0, 0, 24) then _G.settings_active_tab = t end
                r.ImGui_PopStyleColor(ctx, 4)
                if on then
                    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
                    local _, y2 = r.ImGui_GetItemRectMax(ctx)
                    r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x1, y1 + 4, x1 + 2, y2 - 4, C.accent, 1)
                end
            end
            r.ImGui_PopStyleVar(ctx)
        end
        r.ImGui_EndChild(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 2)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx, nil, 8)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0)
    -- a click on a tab or a search result counts from this frame on: the page below reads the
    -- same variable. Every tab has a pane of its own and so keeps its own scroll position.
    SET.tab = _G.settings_active_tab
    SET.body = r.ImGui_BeginChild(ctx, "##tkfxb_settings_body_" .. tostring(SET.tab), 0, -SET.foot_h)
    r.ImGui_PopStyleColor(ctx)
    SET.open_child = true
    -- buttons on a card: the general button colour is the card's own
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), mix(C.card, C.text, 0.13))
    SET.card, SET.n, SET.pend = nil, 0, false
    SET.changed_last, SET.changed = SET.changed, {}
end

local function card_end(ctx)
    local c = SET.card
    if not c then return end
    r.ImGui_Dummy(ctx, 0, 4)
    local _, y = r.ImGui_GetCursorScreenPos(ctx)
    SET.heights[c.key] = y - c.y
    SET.card = nil
end

-- a section of the old pages: its title above a card. The card's height is last frame's.
function S.settings_section(ctx, title)
    if not S.on() or not SET.open_child then return false end
    local C = S.C
    card_end(ctx)
    local key = (SET.tab or "") .. "\0" .. title
    if SET.n > 0 then r.ImGui_Dummy(ctx, 0, 8) end
    SET.n = SET.n + 1
    r.ImGui_SetCursorPosX(ctx, 6)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.dim)
    r.ImGui_Text(ctx, sec_name(title):upper())
    r.ImGui_PopStyleColor(ctx)
    S.settings_reset_link(ctx, key)
    r.ImGui_Dummy(ctx, 0, 1)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    local h = SET.heights[key]
    if h then
        local dl = r.ImGui_GetWindowDrawList(ctx)
        r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.card, 6)
        r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.line, 6)
    end
    SET.card = { key = key, y = y }
    r.ImGui_Dummy(ctx, 0, 4)
    return true
end

-- ---------------------------------------------------------------------------
-- Changed-from-default dots and search. The build wraps every control of the old pages:
--   TKS.mark(key, label, kind, <the control's own call>)
-- and hands back that call's results untouched. key = the config key the control shows
-- (nil if none), label = what the row says, kind: "f" = a control that can be reset by
-- handing the script's own code a change to the default, "g" = the same for a grey
-- slider, "d" = a dot only (combos: their choice is made inside them).
-- A reset never writes config itself: the next frame the control reports "changed, to the
-- default", and the script does exactly what it does when you move it by hand.
S.SETTINGS_INDEX = S.SETTINGS_INDEX or {} -- { tab, section, label[, the row to go to] } from the build
local DEF
local function default_of(key)
    if not DEF then
        local ok, t = pcall(SetDefaultConfig)
        DEF = ok and type(t) == "table" and t or {}
    end
    return DEF[key]
end
local function same(a, b)
    if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-6 end
    if type(a) == "boolean" or type(b) == "boolean" then return (a == true) == (b == true) end
    return a == b
end
local function shown(v)
    if type(v) == "boolean" then return v and "on" or "off" end
    if type(v) == "number" then
        if math.type and math.type(v) == "float" then return (string.format("%.2f", v):gsub("%.?0+$", "")) end
        if v > 0xFFFFFF then return string.format("#%08X", v) end
    end
    return tostring(v)
end
-- "@name": a choice that is more than one option in the config; { get, def(default_of) }
S.VIRTUAL = {}
-- Classic is always made from the grey values, unless it follows REAPER's theme
function S.grey_locked() return config.follow_tk_theme or (S.look() and config.studio_colors ~= "own") end
SET.reset = {}        -- key -> true: hand these controls their default next time they draw
SET.changed = {}      -- card key -> { key = true }, filled this frame
SET.changed_last = {} -- the same, last frame: what the titles show
SET.find = nil        -- a label to scroll to and light up
SET.flash = nil

function S.mark(key, label, kind, ...)
    local box_x = SET.box_x
    SET.box_x = nil
    if not SET.open_child or not S.on() then return ... end
    local ctx = _G.ctx
    -- a row that does not show (a hidden option) must not pull the pane later on
    if SET.find and r.time_precise() - (SET.find_t or 0) > 1.5 then SET.find = nil end
    if label and SET.find == label then
        r.ImGui_SetScrollHereY(ctx, 0.35)
        SET.find = nil
        SET.flash = { label = label, t = r.time_precise() }
    end
    if label and SET.flash and SET.flash.label == label then
        local age = r.time_precise() - SET.flash.t
        if age < 1.6 then
            local x1, y1 = r.ImGui_GetItemRectMin(ctx)
            local x2, y2 = r.ImGui_GetItemRectMax(ctx)
            if SET.row_y and math.abs(y1 - SET.row_y) < 12 then x1 = math.min(x1, SET.row_x) end
            local a = math.floor(0x60 * (1 - age / 1.6))
            r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x1 - 4, y1 - 2, x2 + 4, y2 + 2, (S.C.accent & 0xFFFFFF00) | a, 4)
        else
            SET.flash = nil
        end
    end
    if not key or not config then return ... end
    if kind == "g" and S.grey_locked() then return ... end
    local virtual = S.VIRTUAL[key]
    local def, cur
    if virtual then def, cur = virtual.def(default_of), virtual.get() else def, cur = default_of(key), config[key] end
    if def == nil then return ... end
    if cur == nil or same(cur, def) then SET.reset[key] = nil return ... end
    if SET.reset[key] and kind ~= "d" then
        SET.reset[key] = nil
        return true, def
    end
    local card = SET.card and SET.card.key
    if card and kind ~= "d" then
        SET.changed[card] = SET.changed[card] or {}
        SET.changed[card][key] = true
    end
    local C = S.C
    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
    local _, y2 = r.ImGui_GetItemRectMax(ctx)
    local cx, cy = (box_x or x1) - 7, (y1 + y2) / 2
    local mx, my = r.ImGui_GetMousePos(ctx)
    local over = math.abs(mx - cx) <= 5 and math.abs(my - cy) <= 6 and r.ImGui_IsWindowHovered(ctx)
    r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), cx, cy, over and 3.5 or 2.5, C.accent)
    if over then
        if kind == "d" then
            r.ImGui_SetTooltip(ctx, "Changed. Default: " .. shown(def))
        else
            r.ImGui_SetTooltip(ctx, "Changed. Default: " .. shown(def) .. "\nClick to reset")
            if r.ImGui_IsMouseClicked(ctx, 0) then SET.reset[key] = true end
        end
    end
    return ...
end

-- after a card's title: "Reset section" while something in it is changed (two clicks)
function S.settings_reset_link(ctx, key)
    local keys = SET.changed_last[key]
    if not keys or not next(keys) then return end
    local C = S.C
    local confirm = SET.confirm and SET.confirm.key == key and r.time_precise() - SET.confirm.t < 3
    local text = confirm and "Click again to reset this section" or "Reset section"
    local tw = r.ImGui_CalcTextSize(ctx, text)
    r.ImGui_SameLine(ctx)
    r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + r.ImGui_GetContentRegionAvail(ctx) - tw - 8)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), confirm and C.warn or C.faint)
    r.ImGui_Text(ctx, text)
    r.ImGui_PopStyleColor(ctx)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_Hand())
        if r.ImGui_IsMouseClicked(ctx, 0) then
            if confirm then
                for k in pairs(keys) do SET.reset[k] = true end
                SET.confirm = nil
            else
                SET.confirm = { key = key, t = r.time_precise() }
            end
        end
    end
end

local function search_hits(q)
    q = q:lower()
    local hits = {}
    for _, e in ipairs(S.SETTINGS_INDEX) do
        if e[3]:lower():find(q, 1, true) or e[2]:lower():find(q, 1, true) then
            hits[#hits + 1] = e
            if #hits >= 60 then break end
        end
    end
    return hits
end

-- the field above the tabs; while it has text, the hits take the place of the tabs. The
-- cross or Esc empties it and brings the tabs back.
function S.settings_search(ctx)
    local C = S.C
    SET.query = SET.query or ""
    if r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) and
       r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_F()) then
        r.ImGui_SetKeyboardFocusHere(ctx)
    end
    local clear_w = SET.query ~= "" and 22 or 0
    r.ImGui_SetNextItemWidth(ctx, clear_w > 0 and -(clear_w + 4) or -1)
    local changed, q = r.ImGui_InputTextWithHint(ctx, "##tkfxb_settings_search", "Search  (Ctrl+F)", SET.query, r.ImGui_InputTextFlags_EscapeClearsAll())
    if changed then SET.query = q end
    if clear_w > 0 then
        local h = select(2, r.ImGui_GetItemRectSize(ctx))
        r.ImGui_SameLine(ctx, 0, 4)
        if r.ImGui_InvisibleButton(ctx, "##tkfxb_settings_clear", clear_w, h) then SET.query = "" end
        local x1, y1 = r.ImGui_GetItemRectMin(ctx)
        local x2, y2 = r.ImGui_GetItemRectMax(ctx)
        local over = r.ImGui_IsItemHovered(ctx)
        local cx, cy, dl = (x1 + x2) / 2, (y1 + y2) / 2, r.ImGui_GetWindowDrawList(ctx)
        if over then r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, C.on, 4) end
        S.icon(dl, "close", cx - 7, cy - 7, 14, over and C.text or C.dim)
        if over then r.ImGui_SetTooltip(ctx, "Clear the search (Esc)") end
    end
    if SET.query == "" then return false end
    r.ImGui_Dummy(ctx, 0, 2)
    local hits = search_hits(SET.query)
    if #hits == 0 then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.faint)
        r.ImGui_TextWrapped(ctx, "Nothing found")
        r.ImGui_PopStyleColor(ctx)
        return true
    end
    local last
    for i, e in ipairs(hits) do
        local head = sec_name(e[1]) .. " / " .. sec_name(e[2])
        if head ~= last then
            last = head
            r.ImGui_Dummy(ctx, 0, 2)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.faint)
            r.ImGui_TextWrapped(ctx, head)
            r.ImGui_PopStyleColor(ctx)
        end
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), C.on)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), C.on)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.text)
        if r.ImGui_Selectable(ctx, "  " .. e[3] .. "##tkfxb_hit" .. i, false) then
            _G.settings_active_tab = e[1]
            SET.find, SET.find_t = e[4] or e[3], r.time_precise()
        end
        -- a name too long for the panel
        if r.ImGui_IsItemHovered(ctx) and r.ImGui_CalcTextSize(ctx, "  " .. e[3]) > SET.nav_w - 12 then
            r.ImGui_SetTooltip(ctx, e[3])
        end
        r.ImGui_PopStyleColor(ctx, 3)
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Settings rows, as in TK Transport: one setting per row, its name on the left, the control
-- on one line further right. The old pages place everything in four columns; the build
-- turned those layout calls into TKS.same / TKS.row_at, and a checkbox into TKS.checkbox.
-- Classic gets the old SameLine / SetCursorPosX / Checkbox exactly.
SET.x0, SET.lw, SET.pend = 10, 230, false
local function rows_on() return S.on() and SET.open_child end

-- after a row's name: to the control line (or just after a name too long for it)
local function to_control(ctx)
    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
    local x2 = r.ImGui_GetItemRectMax(ctx)
    local wx = r.ImGui_GetWindowPos(ctx)
    SET.row_x, SET.row_y = x1, y1
    local target = SET.x0 + SET.lw
    if x2 - wx + r.ImGui_GetScrollX(ctx) + 8 > target then
        r.ImGui_SameLine(ctx, 0, 8)
    else
        r.ImGui_SameLine(ctx)
        r.ImGui_SetCursorPosX(ctx, target)
    end
end

function S.same(ctx)
    if rows_on() then SET.pend = true return end
    r.ImGui_SameLine(ctx)
end

-- kind: L a name, C the control of the name before it, B a button next to a button, T a
-- name with its control in the same cell, U a control without a name, N anything else
function S.row_at(ctx, n, x, kind, label)
    local pend = SET.pend
    SET.pend = false
    if not rows_on() then
        if pend then r.ImGui_SameLine(ctx) end
        r.ImGui_SetCursorPosX(ctx, x)
        return
    end
    if kind == "-" then return end
    if pend and kind == "C" then to_control(ctx) return end
    if pend and kind == "B" then r.ImGui_SameLine(ctx, 0, 8) return end
    r.ImGui_SetCursorPosX(ctx, SET.x0)
    if kind == "L" or kind == "T" then r.ImGui_AlignTextToFramePadding(ctx) end
    if kind == "U" then
        if label then
            r.ImGui_AlignTextToFramePadding(ctx)
            r.ImGui_Text(ctx, label)
            to_control(ctx)
        else
            r.ImGui_SetCursorPosX(ctx, SET.x0 + SET.lw)
        end
    end
end

function S.after_label(ctx, ...)
    if not rows_on() then return r.ImGui_SameLine(ctx, ...) end
    to_control(ctx)
    r.ImGui_SetNextItemWidth(ctx, S.item_w())
end

function S.row_name(ctx, text)
    r.ImGui_Text(ctx, rows_on() and (text:gsub(":$", "")) or text)
end

-- something that used to follow on the same line starts a row of its own
function S.new_row(ctx, ...)
    if not rows_on() then return r.ImGui_SameLine(ctx, ...) end
    r.ImGui_SetCursorPosX(ctx, SET.x0)
end

function S.inset(ctx)
    if rows_on() then r.ImGui_SetCursorPosX(ctx, SET.x0) end
end

function S.item_w(w) return rows_on() and 240 or w end

-- at the start of a row: the name on the left (a click on it switches too), then the box.
-- The two are one group, so the script's own tooltip comes up over the name as well.
function S.checkbox(ctx, label, v)
    SET.box_x = nil
    if not rows_on() then return r.ImGui_Checkbox(ctx, label, v) end
    local name = label:match("^(.-)##") or label
    if name == "" or r.ImGui_GetCursorPosX(ctx) > SET.x0 + 1 then return r.ImGui_Checkbox(ctx, label, v) end
    r.ImGui_BeginGroup(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, (name:gsub("^%l", string.upper)))
    local hit = r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 0)
    to_control(ctx)
    local changed, nv = r.ImGui_Checkbox(ctx, "##" .. label, v)
    SET.box_x = r.ImGui_GetItemRectMin(ctx)
    r.ImGui_EndGroup(ctx)
    if hit and not changed then changed, nv = true, not v end
    return changed, nv
end

-- one of a few: buttons side by side, on the next line where they do not fit. items is a
-- list of { value, text }. Answers changed, value.
function S.choice(ctx, id, items, cur, width)
    local changed, value = false, cur
    r.ImGui_BeginGroup(ctx)
    width = width or r.ImGui_GetContentRegionAvail(ctx) - 8
    local used = 0
    for i, item in ipairs(items) do
        local on = item[1] == cur
        local w = math.ceil(r.ImGui_CalcTextSize(ctx, item[2])) + 16
        if i > 1 and used + 4 + w <= width then
            r.ImGui_SameLine(ctx, 0, 4)
            used = used + 4 + w
        else
            used = w
        end
        local n = 0
        if on then
            local lit = S.on() and mix(S.C.card, S.C.accent, 0.3)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), lit or 0x4A6FA5FF)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), lit or 0x5A7FB5FF)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), lit or 0x6A8FC5FF)
            n = 3
        elseif S.on() then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), S.C.dim)
            n = 1
        end
        if r.ImGui_Button(ctx, item[2] .. "##" .. id .. i, w, 0) and not on then changed, value = true, item[1] end
        if n > 0 then r.ImGui_PopStyleColor(ctx, n) end
    end
    r.ImGui_EndGroup(ctx)
    return changed, value
end

-- the end of the pane on the right
function S.settings_body_end(ctx)
    if not SET.open_child then return end
    -- the plugin manager has no cards: its list fills the pane exactly
    if SET.card then
        card_end(ctx)
        r.ImGui_Dummy(ctx, 0, 6)
    end
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_EndChild(ctx)
    SET.open_child = false
end

-- Under every page: Save and Reset at the right. Reset is about all settings, so it asks for
-- a second click; what the buttons did or will do is said beside them.
function S.settings_foot(ctx, save, reset)
    local C, now, w = S.C, r.time_precise(), 76
    local asked = SET.ask_reset and now - SET.ask_reset < 4
    r.ImGui_Separator(ctx)
    local y = r.ImGui_GetCursorPosY(ctx) + 1
    local x = r.ImGui_GetWindowWidth(ctx) - 2 * w - 4 - 12
    local note = asked and "Click again: every setting goes back to its default" or SET.saved and now - SET.saved < 2 and "Saved"
    if note then
        r.ImGui_SetCursorPos(ctx, x - r.ImGui_CalcTextSize(ctx, note) - 10, y)
        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), asked and C.warn or C.dim)
        r.ImGui_Text(ctx, note)
        r.ImGui_PopStyleColor(ctx)
    end
    r.ImGui_SetCursorPos(ctx, x, y)
    if r.ImGui_Button(ctx, "Save", w, 20) then
        save()
        SET.saved, SET.ask_reset = now, nil
    end
    r.ImGui_SameLine(ctx, 0, 4)
    if asked then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.warn) end
    if r.ImGui_Button(ctx, "Reset", w, 20) then
        if asked then
            SET.ask_reset = nil
            reset()
        else
            SET.ask_reset, SET.saved = now, nil
        end
    end
    if asked then r.ImGui_PopStyleColor(ctx) end
    if not asked and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Puts every setting on every page back to its default") end
end

-- ---------------------------------------------------------------------------
-- The meter module's colours
-- ---------------------------------------------------------------------------
local classic_meter
function S.meter_palette(P)
    if not classic_meter then
        classic_meter = {}
        for k, v in pairs(P) do classic_meter[k] = v end
    end
    local C = S.C
    local to = S.on() and { green = C.good, yellow = C.accent, orange = C.warn, red = C.bad, blue = C.accent, amber = C.accent, accent_dark = C.soft, dim_text = C.faint,
        well = C.well, well_border = C.line, readout = C.well, readout_border = C.line } or classic_meter
    for k in pairs(classic_meter) do P[k] = to[k] end
end

-- ---------------------------------------------------------------------------
-- Settings > GUI: which look, whose colours, which accent
-- ---------------------------------------------------------------------------
function S.grey_slider(ctx, ...)
    local locked = S.grey_locked()
    if locked then r.ImGui_BeginDisabled(ctx) end
    local changed, v = r.ImGui_SliderInt(ctx, ...)
    if locked then r.ImGui_EndDisabled(ctx) end
    return changed, v
end

-- The font list in Settings: the look's own font comes first.
function S.font_name(name) return S.font_on() and "Barlow (Studio)" or name end
function S.font_choice(ctx)
    if S.look() and r.ImGui_Selectable(ctx, "Barlow (Studio)", S.font_on()) then
        config.studio_font = true
        needs_font_update = true
        SaveConfig()
    end
end

-- ---------------------------------------------------------------------------
-- System fonts: any font installed on the computer, next to the fixed list. The names
-- come from the registry (Windows), system_profiler (macOS) or fc-list (Linux), the way
-- TK Transport finds them, and are kept between sessions until Rescan.
-- ---------------------------------------------------------------------------
local sysf = { list = nil, query = "", focus = false }
-- Measured in ReaImGui on Windows: a width or weight in the name ("Arial Narrow") is not
-- found as a family and silently draws the default font. No "roman": Times New Roman.
local STYLE = { "bold", "italic", "oblique", "regular", "normal", "book", "thin", "hairline",
    "light", "medium", "semibold", "demibold", "extrabold", "ultrabold", "heavy", "black", "extralight",
    "ultralight", "semilight", "demilight", "extrablack", "ultrablack",
    "condensed", "narrow", "compressed", "cond", "demi", "extra", "ultra", "ext" }
table.sort(STYLE, function(a, b) return #a < #b end) -- longest last, tried first

-- "Segoe UI Semibold Italic (TrueType)" -> "Segoe UI"; "Cambria & Cambria Math" -> both.
local function family_names(raw, add)
    raw = raw:gsub("%s*%((.-)%)%s*$", "")
    for name in (raw .. " & "):gmatch("(.-)%s+&%s+") do
        local words = {}
        for w in name:gmatch("%S+") do words[#words + 1] = w end
        local function style(w) -- "BoldItalic", "SemiBold", "Light" ...
            w = w:lower():gsub("[%-_]", "")
            repeat
                local hit = false
                for i = #STYLE, 1, -1 do
                    if w:sub(1, #STYLE[i]) == STYLE[i] then w, hit = w:sub(#STYLE[i] + 1), true break end
                end
            until not hit or w == ""
            return w == ""
        end
        while #words > 1 and style(words[#words]) do words[#words] = nil end
        local last = words[#words] -- "Academico-BoldItalic"
        local stem, tail = last:match("^(.-)%-(%a+)$")
        if stem and stem ~= "" and style(tail) then words[#words] = stem end
        add(table.concat(words, " "))
    end
end

local function run(cmd)
    if r.GetOS():match("Win") and r.ExecProcess then
        -- ExecProcess shows no console window, unlike io.popen, but stalls on long output:
        -- the list goes through a file instead.
        local tmp = dir .. "system_fonts.tmp"
        r.ExecProcess('cmd.exe /C ' .. cmd .. ' > "' .. tmp .. '"', 15000)
        local f = io.open(tmp, "r")
        if not f then return "" end
        local out = f:read("*a") or ""
        f:close()
        os.remove(tmp)
        return out
    end
    local p = io.popen(cmd .. " 2>/dev/null")
    if not p then return "" end
    local out = p:read("*a") or ""
    p:close()
    return out
end

function S.scan_system_fonts()
    local list, seen = {}, {}
    local function add(name)
        name = (name or ""):match("^%s*(.-)%s*$")
        if #name > 1 and not name:match("^%.") and not seen[name:lower()] then
            seen[name:lower()] = true
            list[#list + 1] = name
        end
    end
    local os_name = r.GetOS()
    if os_name:match("Win") then
        for _, hive in ipairs { "HKLM", "HKCU" } do -- fonts installed for one user sit under HKCU
            local out = run('reg query "' .. hive .. '\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts"')
            for line in out:gmatch("[^\r\n]+") do
                local raw, file = line:match("^%s+(.-)%s+REG_[%u_]+%s*(.-)%s*$")
                if raw and not (file or ""):lower():match("%.fon$") then family_names(raw, add) end -- .fon: bitmap, ImGui cannot draw it
            end
        end
    elseif os_name:match("OSX") or os_name:match("mac") then
        for line in run('system_profiler SPFontsDataType | grep "Family:"'):gmatch("[^\n]+") do
            add(line:match("Family:%s*(.-)%s*$"))
        end
    end
    if #list == 0 then
        for line in run("fc-list : family"):gmatch("[^\n]+") do
            for part in line:gmatch("[^,]+") do add(part) end
        end
    end
    table.sort(list, function(a, b) return a:lower() < b:lower() end)
    sysf.list = list
    r.SetExtState("TK_FX_BROWSER", "system_fonts_2", table.concat(list, "|"), true)
    return list
end

local function system_fonts()
    if not sysf.list then
        local saved = r.GetExtState("TK_FX_BROWSER", "system_fonts_2")
        if saved ~= "" then
            sysf.list = {}
            for name in saved:gmatch("[^|]+") do sysf.list[#sysf.list + 1] = name end
        end
    end
    return sysf.list
end

-- The font the windows use when Barlow is off: a system font, or one of the fixed list.
function S.font_face(list)
    local sys = config and config.system_font
    if type(sys) == "string" and sys ~= "" then return sys end
    return list[config and config.selected_font or 1] or list[1]
end

local function choose(index, sys)
    config.selected_font, config.system_font = index or config.selected_font, sys or ""
    if S.look() then config.studio_font = false end
    needs_font_update = true
    SaveConfig()
end

local function keep_open() -- the name changed in ReaImGui 0.10
    local f = r.ImGui_SelectableFlags_NoAutoClosePopups or r.ImGui_SelectableFlags_DontClosePopups
    return f and f() or 0
end

-- Everything inside the Font combo: Barlow, the fixed list, then the system fonts.
function S.font_items(ctx, list)
    local sys_now = config.system_font or ""
    S.font_choice(ctx)
    for i, name in ipairs(list) do
        if r.ImGui_Selectable(ctx, name, config.selected_font == i and sys_now == "" and not S.font_on()) then choose(i, "") end
    end
    r.ImGui_Separator(ctx)
    local fonts = system_fonts()
    if not fonts then
        if r.ImGui_Selectable(ctx, "Show system fonts...", false, keep_open()) then S.scan_system_fonts() sysf.focus = true end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Lists every font installed on this computer (takes a moment the first time)") end
        return
    end
    if sysf.focus then r.ImGui_SetKeyboardFocusHere(ctx) sysf.focus = false end -- just scanned: straight into the search field
    r.ImGui_SetNextItemWidth(ctx, -1)
    local _, q = r.ImGui_InputTextWithHint(ctx, "##sysfontsearch", "Search " .. #fonts .. " system fonts", sysf.query)
    sysf.query = q
    local needle = q:lower()
    for _, name in ipairs(fonts) do
        if needle == "" or name:lower():find(needle, 1, true) then
            if r.ImGui_Selectable(ctx, name .. "##sys", sys_now == name and not S.font_on()) then choose(nil, name) end
        end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_Selectable(ctx, "Rescan system fonts", false, keep_open()) then S.scan_system_fonts() end
end

function S.settings_row(ctx, x1, x2, x3, x4, w)
    local function tip(t) if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, t) end end
    S.row_at(ctx, 1, x1, "L")
    S.mark(nil, "Look", "f", r.ImGui_Text(ctx, "Look"))
    S.same(ctx)
    S.row_at(ctx, 2, x2, "C")
    r.ImGui_SetNextItemWidth(ctx, S.item_w(w))
    if r.ImGui_BeginCombo(ctx, "##StudioLook", S.look() and "Studio" or "Classic") then
        for _, v in ipairs({ { "Studio", true }, { "Classic", false } }) do
            if r.ImGui_Selectable(ctx, v[1], S.look() == v[2]) then
                config.studio_look = v[2]
                needs_font_update = true
                SaveConfig()
            end
        end
        r.ImGui_EndCombo(ctx)
    end
    tip("Studio: the look of TK GTR2MIDI, TK ChordGun and TK Kit Maker.\nClassic: the look this script had before. Everything works the same in both, and this window stays as it is.")
    S.same(ctx)
    S.row_at(ctx, 3, x3, "L")
    S.mark(nil, "Colours", "f", r.ImGui_Text(ctx, "Colours"))
    S.same(ctx)
    S.row_at(ctx, 4, x4, "C")
    -- Classic has no colours of its own besides your grey values, and no accent
    local studio = S.look()
    r.ImGui_SetNextItemWidth(ctx, S.item_w(w) - (studio and 28 or 0))
    local follow = config.follow_tk_theme == true
    local mine = studio and (config.studio_colors or "studio") or "own"
    if r.ImGui_BeginCombo(ctx, "##StudioColors", follow and "REAPER theme" or (mine == "own" and "Own" or "Studio")) then
        for _, v in ipairs(studio and { { "Studio", "studio" }, { "Own", "own" } } or { { "Own", "own" } }) do
            if r.ImGui_Selectable(ctx, v[1], not follow and mine == v[2]) then
                if studio then config.studio_colors = v[2] end
                config.follow_tk_theme = false
                TKThemeApply(true)
                SaveConfig()
            end
        end
        if r.ImGui_Selectable(ctx, "REAPER theme", follow) then
            config.follow_tk_theme = true
            TKThemeApply(true)
            SaveConfig()
        end
        r.ImGui_EndCombo(ctx)
    end
    tip((studio and "Studio: the look's own colours.\n" or "") .. "Own: made from your grey values below.\nREAPER theme: the colours of the theme you use in REAPER, live. TK Theme gives its own exactly.")
    if not studio then return end
    if config.follow_tk_theme then r.ImGui_BeginDisabled(ctx) end
    r.ImGui_SameLine(ctx, 0, 4)
    local flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel()
    local changed, c = r.ImGui_ColorEdit4(ctx, "##StudioAccent", tonumber(config.studio_accent) or S.ACCENT, flags)
    if changed then config.studio_accent = (c & 0xFFFFFF00) | 0xFF end
    if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then SaveConfig() end
    if r.ImGui_IsItemClicked(ctx, 1) then config.studio_accent = nil SaveConfig() end
    tip("Accent colour. Right-click: back to amber.")
    if config.follow_tk_theme then r.ImGui_EndDisabled(ctx) end
end

-- DROPPING A PLUG-IN ------------------------------------------------------

-- The take whose FX window (the chain, or one plug-in floating) lies under a screen point. REAPER
-- names the track of a track FX window there, but says nothing for the FX of an item. Answers nil
-- and true when it is an FX chain, but more than one item has its chain open and nothing tells
-- them apart. One look per window: it goes past every item with FX.
function S.take_at_fx_window(x, y)
    if not (r.JS_Window_FromPoint and r.JS_Window_GetParent and r.JS_Window_GetTitle and r.TakeFX_GetChainVisible) then return nil end
    local leaf = r.JS_Window_FromPoint(x, y)
    if not leaf then return nil end
    local now, seen = r.time_precise(), S.seen_fx_window
    if seen and seen.leaf == leaf and now - seen.at < 0.5 and (not seen.take or r.ValidatePtr2(0, seen.take, "MediaItem_Take*")) then return seen.take, seen.unsure end
    seen = { leaf = leaf, at = now }
    S.seen_fx_window = seen
    local main, w, over, title = r.GetMainHwnd(), leaf, {}, nil
    for _ = 1, 32 do
        if not w or w == main then break end
        over[#over + 1] = w
        local name = r.JS_Window_GetTitle(w) or ""
        if not title and name:find("^FX: ") then title = name end
        w = r.JS_Window_GetParent(w)
    end
    local function under(h)
        if h then for _, o in ipairs(over) do if o == h then return true end end end
        return false
    end
    local open = {}
    for i = 0, r.CountMediaItems(0) - 1 do
        local item = r.GetMediaItem(0, i)
        for t = 0, r.CountTakes(item) - 1 do
            local take = r.GetTake(item, t)
            local count = take and r.TakeFX_GetCount(take) or 0
            for fx = 0, count - 1 do
                if under(r.TakeFX_GetFloatingWindow(take, fx)) then seen.take = take return take end
            end
            if take and r.CF_GetTakeFXChain then
                if (count > 0 or title) and under(r.CF_GetTakeFXChain(take)) then seen.take = take return take end
            elseif take and title and r.TakeFX_GetChainVisible(take) ~= -1 then
                open[#open + 1] = take
            end
        end
    end
    if #open > 1 then -- several chains open, no SWS: the name in the title may still tell
        local named = {}
        for _, take in ipairs(open) do
            local name = r.GetTakeName(take) or ""
            if name ~= "" and title:find('"' .. name .. '"', 1, true) then named[#named + 1] = take end
        end
        if #named == 1 then open = named end
    end
    if #open == 1 then seen.take = open[1] end
    seen.unsure = #open > 1 or nil
    return seen.take, seen.unsure
end

-- Over the arrange view the keyboard may belong to another window, so ask the OS too.
function S.shift_down(ctx)
    if r.JS_Mouse_GetState and (r.JS_Mouse_GetState(8) & 8) ~= 0 then return true end
    return r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightShift())
end

-- Where a dragged plug-in would land: "item" with its take, "track" with the track, "no item",
-- "no track", or "which item" (see take_at_fx_window). items_too: on an item also without Shift.
function S.drop_target(ctx, items_too)
    local x, y = r.GetMousePosition()
    local shift = S.shift_down(ctx)
    local track, info = r.GetTrackFromPoint(x, y)
    if not track then
        local take, unsure = S.take_at_fx_window(x, y)
        if take then return "item", take end
        if unsure then return "which item" end
    end
    local fx_window = track and ((info or 0) & 2) ~= 0
    if (shift or (items_too and track and not fx_window)) and r.GetItemFromPoint then
        local item = r.GetItemFromPoint(x, y, false)
        local take = item and r.GetActiveTake(item)
        if take then return "item", take end
    end
    if shift then return "no item" end
    if track then return "track", track end
    return "no track"
end

wrap_text_functions()

return S
