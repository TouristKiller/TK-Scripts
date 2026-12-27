-- TK Screenshot Maker: the window. Ships with TK_Screenshot_Engine.lua and follows the
-- same rule: the newest copy runs for every script, so keep open() as it is and raise
-- VERSION with every change.

local VERSION = 10
local r = reaper

return function(E, dir)

local W = { VERSION = VERSION }
local SEP = package.config:sub(1, 1)
local EXT = "TK Screenshot Maker"
local TITLE = "TK Screenshot Maker"
local ctx, dl, F
local floor, max, min = math.floor, math.max, math.min

local C = {} -- filled by colours()

-- ---------------------------------------------------------------------------
-- What is chosen, kept for the next time
-- ---------------------------------------------------------------------------

local set = { mode = "shot", save = "pictures", width = 0, count = 0, tab = "plugins", area = "" }
for key, default in pairs(set) do
    local v = r.GetExtState(EXT, key)
    if v ~= "" then
        if type(default) == "number" then v = tonumber(v) end
        if v then set[key] = v end
    end
end
for key, value in pairs(E.settings()) do set[key] = value end
local function choose(key, value)
    set[key] = value
    r.SetExtState(EXT, key, tostring(value), true)
end

-- ---------------------------------------------------------------------------
-- Colours: the window's own, or those of the theme that REAPER has loaded
-- ---------------------------------------------------------------------------

local function mix(a, b, t)
    local out = 0
    for s = 24, 8, -8 do
        local x, y = (a >> s) & 255, (b >> s) & 255
        out = out | (floor(x + (y - x) * t + 0.5) << s)
    end
    return out | 255
end
local function fade(c, a) return (c & 0xFFFFFF00) | a end
local function luma(c) return (0.299 * ((c >> 24) & 255) + 0.587 * ((c >> 16) & 255) + 0.114 * ((c >> 8) & 255)) / 255 end
local BLACK, WHITE = 0x000000FF, 0xFFFFFFFF

local function from_palette(p)
    local ink = p.light and BLACK or WHITE
    local win, field = p.panel, p.raised
    local card = p.light and mix(win, WHITE, 0.45) or p.base
    -- some looks have buttons so bright that the one that is chosen would stand out least
    local far = math.abs(luma(field) - luma(card))
    if not p.light and far > 0.1 then field = mix(card, field, 0.1 / far) end
    local dim = p.soft or mix(p.text, card, 0.35)
    return { win = win, card = card, field = field, on = mix(field, ink, 0.08), press = mix(field, ink, 0.14), line = mix(card, ink, p.light and 0.12 or 0.08),
        border = mix(field, ink, p.light and 0.14 or 0.09), well = p.glass, text = p.text, dim = dim, faint = mix(dim, card, 0.35), accent = p.accent,
        good = p.light and 0x1F7A45FF or 0x8FD4A8FF, warn = p.warn or p.light and 0xA85A10FF or 0xE0904AFF, bad = p.danger or p.light and 0xC03038FF or 0xE5484DFF,
        hover = mix(card, ink, 0.03), box = mix(field, ink, 0.25), edge = mix(field, ink, 0.18), light = p.light }
end

local STUDIO = { win = 0x161719FF, card = 0x1D1F22FF, field = 0x202226FF, on = 0x2B2D31FF, press = 0x34373CFF, line = 0x2A2C30FF, border = 0x2E3135FF, well = 0x121315FF,
    text = 0xEBE7DFFF, dim = 0x9A9CA1FF, faint = 0x76797FFF, accent = 0xF0A43AFF, good = 0x8FD4A8FF, warn = 0xE0904AFF, bad = 0xE5484DFF, soft = 0x4A3A25FF,
    ink = 0x1A1306FF, hover = 0x212327FF, box = 0x4A4E55FF, edge = 0x3A3E44FF }

local STYLE = {}
local colours_at
-- Every frame. With a theme to follow it is looked at twice a second.
local function colours(now)
    if colours_at and (set.colors ~= "theme" or now - colours_at < 0.5) then return end
    colours_at = now
    local new = STUDIO
    if set.colors == "theme" then
        new = from_palette(E.theme_palette())
    end
    for k in pairs(C) do C[k] = nil end
    for k, v in pairs(new) do C[k] = v end
    C.soft = C.soft or mix(C.card, C.accent, C.light and 0.30 or 0.24)
    C.ink = C.ink or luma(C.accent) > 0.51 and 0x1A1306FF or WHITE
    C.sel = fade(C.accent, 0x26)
    STYLE[1] = nil
end

-- ---------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------

-- Barlow has the Latin letters; a name with others is drawn in the system's font.
local fits_barlow = {}
local function face(font, text)
    if not text:find("[\195-\255]") then return font end
    local ok = fits_barlow[text]
    if ok == nil then
        ok = utf8.len(text) ~= nil
        if ok then for _, c in utf8.codes(text) do if c > 0x17F and not (c >= 0x2010 and c <= 0x203A) then ok = false break end end end
        fits_barlow[text] = ok
    end
    return ok and font or F.other
end

local widths = {}
local function measure(font, size, text)
    font = face(font, text)
    local by_font = widths[font] or {}
    widths[font] = by_font
    local by_size = by_font[size] or {}
    by_font[size] = by_size
    local v = by_size[text]
    if not v then
        r.ImGui_PushFont(ctx, font, size)
        v = { r.ImGui_CalcTextSize(ctx, text) }
        r.ImGui_PopFont(ctx)
        by_size[text] = v
    end
    return v[1], v[2]
end

-- The text, cut with "..." when it is wider than w.
local cuts = {}
local function fit(font, size, text, w)
    if measure(font, size, text) <= w then return text end
    local key = text .. "\0" .. size .. "\0" .. floor(w)
    if not cuts[key] then
        local lo, hi = 0, utf8.len(text) or #text
        while lo < hi do
            local mid = (lo + hi + 1) // 2
            local part = text:sub(1, (utf8.len(text) and utf8.offset(text, mid + 1) or mid + 1) - 1)
            r.ImGui_PushFont(ctx, face(font, text), size)
            local pw = r.ImGui_CalcTextSize(ctx, part .. "...")
            r.ImGui_PopFont(ctx)
            if pw <= w then lo = mid else hi = mid - 1 end
        end
        cuts[key] = text:sub(1, (utf8.len(text) and utf8.offset(text, lo + 1) or lo + 1) - 1):gsub("%s+$", "") .. "..."
    end
    return cuts[key]
end

-- Text in a row of height h, centred on it. Answers its width.
local function text(x, y, h, s, color, opt)
    local font, size = opt and opt.bold and F.bold or F.text, opt and opt.size or 15
    if opt and opt.w then s = fit(font, size, s, opt.w) end
    local tw, th = measure(font, size, s)
    if opt and opt.right then x = x - tw elseif opt and opt.center then x = x + (opt.center - tw) / 2 end
    r.ImGui_DrawList_AddTextEx(dl, face(font, s), size, floor(x + 0.5), floor(y + (h - th) / 2 + 1.5), color or C.text, s) -- Barlow sits a little high in its line
    return tw
end

-- Several lines within w; answers the height.
local function lines(x, y, w, s, color, size, center)
    size = size or 14
    local row, total, out = "", 0, {}
    for word in s:gmatch("%S+") do
        local try = row == "" and word or row .. " " .. word
        if row ~= "" and measure(F.text, size, try) > w then out[#out + 1], row = row, word else row = try end
    end
    if row ~= "" then out[#out + 1] = row end
    for _, l in ipairs(out) do
        text(x, y + total, size + 5, l, color, { size = size, w = w, center = center and w or nil })
        total = total + size + 5
    end
    return total
end

local function rect(x, y, w, h, color, round) r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, color, round or 0) end
local function frame(x, y, w, h, color, round) r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, color, round or 0) end
local function line(x1, y1, x2, y2, color, t) r.ImGui_DrawList_AddLine(dl, x1, y1, x2, y2, color, t or 1) end

local icons = {}
function icons.camera(x, y, s, c)
    local u = s / 20
    local p = { 2.5, 6.5, 5.5, 6.5, 7, 4.5, 13, 4.5, 14.5, 6.5, 17.5, 6.5, 17.5, 16, 2.5, 16 }
    r.ImGui_DrawList_PathClear(dl)
    for i = 1, #p, 2 do r.ImGui_DrawList_PathLineTo(dl, x + p[i] * u, y + p[i + 1] * u) end
    r.ImGui_DrawList_PathStroke(dl, c, r.ImGui_DrawFlags_Closed(), max(1.2, 1.5 * u))
    r.ImGui_DrawList_AddCircle(dl, x + 10 * u, y + 11 * u, 3 * u, c, 0, max(1.2, 1.5 * u))
end
function icons.sliders(x, y, s, c)
    local u = s / 20
    for _, l in ipairs({ { 3, 6, 10 }, { 14, 6, 17 }, { 3, 14, 6 }, { 10, 14, 17 } }) do line(x + l[1] * u, y + l[2] * u, x + l[3] * u, y + l[2] * u, c, 1.5) end
    r.ImGui_DrawList_AddCircle(dl, x + 12 * u, y + 6 * u, 2 * u, c, 0, 1.5)
    r.ImGui_DrawList_AddCircle(dl, x + 8 * u, y + 14 * u, 2 * u, c, 0, 1.5)
end
function icons.close(x, y, s, c)
    local u = s / 20
    line(x + 5 * u, y + 5 * u, x + 15 * u, y + 15 * u, c, 1.5)
    line(x + 15 * u, y + 5 * u, x + 5 * u, y + 15 * u, c, 1.5)
end
local function tick(x, y, s, c)
    local u = s / 12
    r.ImGui_DrawList_PathClear(dl)
    r.ImGui_DrawList_PathLineTo(dl, x + 2 * u, y + 6.5 * u)
    r.ImGui_DrawList_PathLineTo(dl, x + 4.7 * u, y + 9.2 * u)
    r.ImGui_DrawList_PathLineTo(dl, x + 10 * u, y + 3.5 * u)
    r.ImGui_DrawList_PathStroke(dl, c, 0, 2)
end
local function chevron(x, y, c)
    line(x, y, x + 4, y + 4, c, 1.5)
    line(x + 4, y + 4, x + 8, y, c, 1.5)
end

-- An area that can be clicked: clicked, hovered, held.
local function hit(id, x, y, w, h)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, max(1, w), max(1, h))
    return clicked, r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
end

local function tip(s)
    if not r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_DelayNormal()) then return end
    r.ImGui_SetTooltip(ctx, s)
end

local function button_w(label) return floor(measure(F.text, 15, label) + 24.5) end

-- opt: w, go (the filled one), off
local function button(id, x, y, label, opt)
    opt = opt or {}
    local w, h = opt.w or (opt.go and floor(measure(F.bold, 15, label) + 34.5) or button_w(label)), 28
    local clicked, hovered, held = false, false, false
    if not opt.off then clicked, hovered, held = hit(id, x, y, w, h) end
    local fill = opt.go and (held and mix(C.accent, BLACK, 0.1) or hovered and mix(C.accent, WHITE, 0.17) or C.accent) or (held and C.press or hovered and C.on or C.field)
    if opt.off then fill = (fill & ~255) | 0x60 end
    rect(x, y, w, h, fill, 5)
    if not opt.go then frame(x, y, w, h, C.border, 5) end
    text(x, y, h, label, opt.off and (opt.go and fade(C.ink, 0xB0) or fade(C.text, 0x60)) or opt.go and C.ink or C.text, { center = w, bold = opt.go })
    return clicked, w
end

local function icon_button(id, x, y, icon, on, hint)
    local clicked, hovered = hit(id, x, y, 28, 28)
    if on then rect(x, y, 28, 28, C.on, 5) end
    icons[icon](x + 5.5, y + 5.5, 17, (hovered or on) and C.text or C.dim)
    tip(hint)
    return clicked
end

-- One of a few: list = { { value, label, off }, ... }. Answers the value and the width.
local function segments(id, x, y, list, value)
    local total, h, at = 0, 28, x
    for _, s in ipairs(list) do total = total + button_w(s[2]) end
    rect(x, y, total, h, C.field, 5)
    for i, s in ipairs(list) do
        local w = button_w(s[2])
        local clicked, hovered = false, false
        if not s[3] then clicked, hovered = hit(id .. tostring(s[1]), at, y, w, h) end
        local on = s[1] == value
        if on or hovered then
            local flags = #list == 1 and r.ImGui_DrawFlags_RoundCornersAll() or i == 1 and r.ImGui_DrawFlags_RoundCornersLeft() or i == #list and r.ImGui_DrawFlags_RoundCornersRight() or r.ImGui_DrawFlags_RoundCornersNone()
            r.ImGui_DrawList_AddRectFilled(dl, at, y, at + w, y + h, on and C.soft or C.on, 5, flags)
        end
        if i > 1 then line(at + 0.5, y + 1, at + 0.5, y + h - 1, C.border) end
        text(at, y, h, s[2], s[3] and fade(C.faint, 0x70) or on and C.text or C.dim, { center = w })
        if clicked then value = s[1] end
        at = at + w
    end
    frame(x, y, total, h, C.border, 5)
    return value, total
end

local function segments_w(list)
    local w = 0
    for _, s in ipairs(list) do w = w + button_w(s[2]) end
    return w
end

-- A list to pick from: items = { { value, label }, ... }
local function dropdown(id, x, y, w, items, value)
    local clicked, hovered = hit(id, x, y, w, 28)
    rect(x, y, w, 28, C.well, 5)
    frame(x, y, w, 28, hovered and C.box or C.border, 5)
    local label = items[1][2]
    for _, it in ipairs(items) do if it[1] == value then label = it[2] end end
    text(x + 10, y, 28, label, C.text, { w = w - 34 })
    chevron(x + w - 18, y + 12, C.dim)
    if clicked then r.ImGui_OpenPopup(ctx, id .. "menu") end
    r.ImGui_SetNextWindowPos(ctx, x, y + 31)
    r.ImGui_SetNextWindowSizeConstraints(ctx, w, 0, 420, 380)
    if r.ImGui_BeginPopup(ctx, id .. "menu") then
        for i, it in ipairs(items) do
            if r.ImGui_Selectable(ctx, it[2]:gsub("#", "\u{FF03}") .. "##" .. id .. i, it[1] == value) then value = it[1] end
        end
        r.ImGui_EndPopup(ctx)
    end
    return value
end

local function checkbox(x, y, on, off)
    rect(x, y, 16, 16, on and (off and C.box or C.accent) or C.well, 3)
    if on then tick(x + 2, y + 2, 12, C.ink) else frame(x, y, 16, 16, C.box, 3) end
end

local function spinner(x, y, c)
    local a = r.time_precise() * 5
    r.ImGui_DrawList_PathClear(dl)
    r.ImGui_DrawList_PathArcTo(dl, x, y, 6, a, a + 4.4)
    r.ImGui_DrawList_PathStroke(dl, c, 0, 2)
end

-- ---------------------------------------------------------------------------
-- Pictures on screen
-- ---------------------------------------------------------------------------
-- Few at a time: reading a PNG takes a while, and a context holds a limited number.

local images = { list = {}, count = 0, frame = 0, budget = 0, old = {} }

local function drop(key)
    local it = images.list[key]
    if not it then return end
    images.list[key], images.count = nil, images.count - 1
    -- It can be part of the frame that is being drawn: let go of it two frames later
    if it.img then images.old[#images.old + 1] = { img = it.img, frame = images.frame } end
end

local function keep(key, img)
    local w, h = 0, 0
    if img then
        r.ImGui_Attach(ctx, img)
        w, h = r.ImGui_Image_GetSize(img)
    end
    images.list[key], images.count = { img = img, w = w, h = h, used = images.frame }, images.count + 1
    return images.list[key]
end

local function picture(path)
    local it = images.list[path]
    if not it then
        if images.budget <= 0 then return nil end
        images.budget = images.budget - 1
        local ok, img = pcall(r.ImGui_CreateImage, path)
        it = keep(path, ok and img or nil)
    end
    it.used = images.frame
    return it.img and it or nil
end

local function images_frame()
    images.frame, images.budget = images.frame + 1, 2
    while images.old[1] and images.frame - images.old[1].frame > 2 do
        local it = table.remove(images.old, 1)
        if r.ImGui_ValidatePtr(it.img, "ImGui_Image*") then r.ImGui_Detach(ctx, it.img) end
    end
    if images.count > 90 then
        for key, it in pairs(images.list) do if images.frame - it.used > 30 then drop(key) end end
    end
end

-- The picture in a box: whole, or filling it from the top.
local function draw_picture(it, x, y, w, h, fill, round)
    if fill then
        local u, v = 1, 1
        if it.w / it.h > w / h then u = (w / h) / (it.w / it.h) else v = (it.w / it.h) / (w / h) end
        local u0 = (1 - u) / 2
        r.ImGui_DrawList_AddImageRounded(dl, it.img, x, y, x + w, y + h, u0, 0, u0 + u, v, 0xFFFFFFFF, round or 0)
    else
        local s = min(w / it.w, h / it.h, 1)
        local iw, ih = floor(it.w * s), floor(it.h * s)
        x, y = floor(x + (w - iw) / 2), floor(y + (h - ih) / 2)
        r.ImGui_DrawList_AddImage(dl, it.img, x, y, x + iw, y + ih)
    end
end

-- ---------------------------------------------------------------------------
-- The plugins
-- ---------------------------------------------------------------------------

local P, by_name, folders, types = {}, {}, {}, {}
local view = { q = "", show = "miss", type = "", folder = "", list = {}, dirty = true, missing = 0, on = 0 }
local sel, run, done, notice
local track = { rows = {}, sel = 1 }
local shoot -- a picture of a window or the screen: { win, at = when, hidden = since when }

local function look_up(p)
    p.shot, p.kind = E.find(p.name, true)
    p.icon = E.find_icon(p.name)
end

local function load_plugins()
    E.refresh()
    local on = {}
    for _, p in ipairs(P) do on[p.name] = p.on end
    P, by_name = E.plugins(), {}
    local hidden, seen = E.hidden(), {}
    types = { { "", "All types" } }
    for _, p in ipairs(P) do
        look_up(p)
        p.on, p.hidden, p.search = on[p.name], hidden[p.name], (p.name .. " " .. p.maker):lower()
        by_name[p.name] = p
        if not seen[p.type] then seen[p.type] = true types[#types + 1] = { p.type, p.type } end
    end
    table.sort(types, function(a, b) return a[1] < b[1] end)
    folders = { { "", "All folders" } }
    for _, f in ipairs(E.fx_folders(P)) do folders[#folders + 1] = { f.name, f.name, has = f.has } end
    for _, f in ipairs(E.browser_folders()) do folders[#folders + 1] = { "TK " .. f.name, "TK: " .. f.name, has = f.has } end
    view.dirty = true
end

local function need(p)
    if set.mode == "shot" then return not p.shot end
    if set.mode == "icon" then return not p.icon end
    return not (p.shot and p.icon)
end

local function what(n)
    if set.mode == "both" then return n > 1 and "of both" or "both" end
    return (set.mode == "shot" and "screenshot" or "track icon") .. (n > 1 and "s" or "")
end

local function status(p)
    if p.st == "wait" then return "Waiting", C.faint
    elseif p.st == "now" then return "Taking picture...", C.accent
    elseif p.st == "bad" then return "Failed", C.bad
    elseif p.st == "ok" then return "Done", C.good
    elseif need(p) and E.crashed()[p.name] then return "Crashed REAPER", C.bad
    elseif p.hidden then return "Skipped", C.faint
    elseif not need(p) then return "", C.faint
    elseif set.mode == "icon" then return "No icon", C.warn
    elseif set.mode == "shot" or p.icon then return "No screenshot", C.warn
    elseif p.shot then return "No icon", C.warn end
    return "Nothing yet", C.warn
end

-- What Missing counts: not what you skip, nor what crashed REAPER.
local function missing(p) return need(p) and not p.hidden and not E.crashed()[p.name] end

-- The plugins you skip, also when another script changes the list while this is open.
local skips
local function follow_skips()
    if run or E.hidden() == skips then return end
    skips = E.hidden()
    local function put(p)
        if skips[p.name] and not p.hidden then p.on = false end
        p.hidden = skips[p.name]
    end
    for _, p in ipairs(P) do put(p) end
    for _, row in ipairs(track.rows) do put(row.p) end
    view.dirty = true
end

local function skip(list, on)
    local names = {}
    for i, p in ipairs(list) do names[i], p.on = p.name, false end
    if not E.skip(names, on) then notice = "The list of skipped plugins could not be written in TK Scripts/Shared." end
    follow_skips()
end

local function update_view()
    view.dirty = false
    local words, folder = {}, nil
    for w in view.q:lower():gmatch("%S+") do words[#words + 1] = w end
    for _, f in ipairs(folders) do if f[1] == view.folder and f.has then folder = f.has end end
    local list, n, on = {}, 0, 0
    for _, p in ipairs(P) do
        local miss = missing(p)
        if miss then n = n + 1 end
        if p.on then on = on + 1 end
        local show = p.st or view.show == "all" or (view.show == "miss" and miss) or (view.show == "have" and not need(p)) or (view.show == "skip" and p.hidden)
        if show and view.type ~= "" then show = p.type == view.type end
        if show and folder then show = folder[p.name] end
        if show then for _, w in ipairs(words) do if not p.search:find(w, 1, true) then show = false break end end end
        if show then list[#list + 1] = p end
    end
    view.list, view.missing, view.on = list, n, on
    if not sel then sel = list[1] end
end

local function forget_status()
    for _, p in ipairs(P) do p.st, p.why = nil, nil end
    for _, row in ipairs(track.rows) do row.p.st, row.p.why = nil, nil end
    done, view.dirty = nil, true
end

-- items: { p = plugin, item = what the engine gets }
local by_hand -- further down
local told = {} -- what open() was given
local function start(items, force, hand)
    if run or #items == 0 then return end
    forget_status()
    local list = {}
    for i, it in ipairs(items) do
        it.p.st = "wait"
        list[i] = it.item or { name = it.p.name }
        list[i].row = it
    end
    local failed = {}
    run = { n = #items, failed = failed, hand = hand }
    run.job = E.run(list, { shot = set.mode ~= "icon", icon = set.mode ~= "shot", size = set.size, source = set.source, wait = set.wait, force = force, by_hand = hand and by_hand or nil,
        on_item = function(item, state, why)
            local it = item.row
            local p = it.p
            p.st, p.why = state, why
            if state == "now" then
                if item.track then track.follow = it else sel, view.follow = p, true end
            else
                if item.shot_path then drop(item.shot_path) end
                if item.icon_path then drop(item.icon_path) end
                look_up(p)
                if told.on_saved and state == "ok" then told.on_saved(p.name) end
                if state == "ok" then if it.item then it.on = false else p.on = false end else failed[#failed + 1] = it end
            end
            view.dirty = true
        end })
end

local function finish()
    for _, it in ipairs(run.job.items) do if it.row.p.st == "wait" or it.row.p.st == "now" then it.row.p.st = nil end end
    done = { ok = run.job.ok, bad = run.job.bad, stopped = run.job.stopped, failed = run.failed, error = run.job.error }
    for _, it in ipairs(run.job.items) do it.row = nil end
    local called_off = run.called_off
    run, view.dirty = nil, true
    if called_off then forget_status() end
end

local function chosen_plugins()
    local out = {}
    for _, p in ipairs(P) do if p.on then out[#out + 1] = { p = p } end end
    return out
end

local function chosen_rows()
    local out = {}
    for _, row in ipairs(track.rows) do if row.on then out[#out + 1] = row end end
    return out
end

local function open_folder(path)
    E.ensure_folder(path)
    path = path:gsub("[/\\]+$", "")
    if r.CF_ShellExecute then r.CF_ShellExecute(path)
    elseif r.GetOS():find("Win") then r.ExecProcess('explorer.exe "' .. path .. '"', -1)
    elseif r.GetOS():find("OSX") or r.GetOS():find("macOS") then os.execute('open "' .. path .. '"')
    else os.execute('xdg-open "' .. path .. '" &') end
end

local function choose_file(p)
    local ok, path
    if r.JS_Dialog_BrowseForOpenFiles then
        local n
        n, path = r.JS_Dialog_BrowseForOpenFiles("Choose a picture for " .. p.label, "", "", "Pictures (*.png, *.jpg)\0*.png;*.jpg;*.jpeg\0\0", false)
        ok = n == 1
    else
        ok, path = r.GetUserFileNameForRead("", "Choose a picture", "png")
    end
    if not ok or not path or path == "" then return end
    forget_status()
    local good, why = E.use_file(p.name, path, { shot = set.mode ~= "icon", icon = set.mode ~= "shot", size = set.size })
    look_up(p)
    if p.shot then drop(p.shot) end
    if p.icon then drop(p.icon) end
    p.st, p.why = good and "ok" or "bad", why
end

-- ---------------------------------------------------------------------------
-- The list, the panel next to it and the bar below, for the first two tabs
-- ---------------------------------------------------------------------------

local ROW = 46

local function begin_child(id, x, y, w, h, scroll)
    rect(x, y, w, h, C.card, 6)
    frame(x, y, w, h, C.line, 6)
    r.ImGui_SetCursorScreenPos(ctx, x + 1, y + 1)
    local open = r.ImGui_BeginChild(ctx, id, w - 2, h - 2, 0, scroll and 0 or r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
    if open then dl = r.ImGui_GetWindowDrawList(ctx) end
    return open
end
local function end_child()
    r.ImGui_EndChild(ctx)
    dl = r.ImGui_GetWindowDrawList(ctx)
end

local function thumb(p, x, y)
    rect(x, y, 58, 35, C.well, 3)
    local path = set.mode == "icon" and p.icon or set.mode ~= "icon" and p.shot
    local it = path and picture(path)
    if it then draw_picture(it, x, y, 58, 35, set.mode ~= "icon", 3) else icons.camera(x + 20, y + 9, 17, C.faint) end
end

-- rows: count, and get(i) = plugin, whether it is ticked, whether it is chosen.
local function plugin_list(id, x, y, w, h, n, get, on_tick, on_choose, follow, empty, on_menu)
    if not begin_child(id, x, y, w, h, true) then return end
    local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
    local width = r.ImGui_GetContentRegionAvail(ctx)
    if follow then
        local top = (follow - 1) * ROW
        if top < r.ImGui_GetScrollY(ctx) or top + ROW > r.ImGui_GetScrollY(ctx) + h then r.ImGui_SetScrollY(ctx, max(0, top - h / 2)) end
    end
    if n == 0 then lines(x0 + 20, y0 + 28, width - 40, empty, C.dim, 15, true) end
    local first = max(1, floor(r.ImGui_GetScrollY(ctx) / ROW) + 1)
    for i = first, min(n, first + floor(h / ROW) + 1) do
        local p, on, chosen = get(i)
        local ry = y0 + (i - 1) * ROW
        local clicked, hovered = hit(id .. "row" .. i, x0, ry, width, ROW)
        if on_menu and not run and r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then on_menu(p) end
        if chosen then rect(x0, ry, width, ROW, C.sel) elseif hovered then rect(x0, ry, width, ROW, C.hover) end
        checkbox(x0 + 11, ry + 15, on, run ~= nil)
        thumb(p, x0 + 39, ry + 5)
        local s, color = status(p)
        local sw = s ~= "" and text(x0 + width - 11, ry, ROW, s, color, { right = true, size = 14 }) or 0
        if p.st == "now" then spinner(x0 + width - 24 - sw, ry + ROW / 2, C.accent) sw = sw + 22 end
        local tw = width - 107 - 11 - sw - 10
        text(x0 + 107, ry + 4, 20, p.label, C.text, { w = tw })
        text(x0 + 107, ry + 22, 19, p.maker ~= "" and p.type .. " \u{B7} " .. p.maker or p.type, C.faint, { w = tw, size = 14 })
        line(x0, ry + ROW - 0.5, x0 + width, ry + ROW - 0.5, C.line)
        if clicked then
            if r.ImGui_GetMousePos(ctx) < x0 + 36 then if not run then on_tick(i) end else on_choose(i) end
        end
    end
    r.ImGui_SetCursorScreenPos(ctx, x0, y0)
    r.ImGui_Dummy(ctx, 1, n * ROW)
    end_child()
end

local function checker(x, y, size)
    for i = 0, 7 do for j = 0, 7 do rect(x + i * size / 8, y + j * size / 8, size / 8, size / 8, (i + j) % 2 == 0 and mix(C.well, C.text, 0.09) or mix(C.well, C.text, 0.035)) end end
end

local function use_as_icon(row)
    if row.p.icon then
        E.set_track_icon(row.item.track, row.p.icon)
        return
    end
    if run then return end
    -- No icon yet: make it first, whatever is chosen under Make
    local mode = set.mode
    set.mode = "icon"
    start({ row })
    if run then run.icon_for = row end
    set.mode = mode
end

local function side(p, row, x, y, w, h)
    if not begin_child("side", x, y, w, h, true) then return end
    if not p then
        lines(x + 12, y + h / 2 - 10, w - 24, row == false and "" or "Choose a plugin", C.faint, 15, true)
        end_child()
        return
    end
    local cx, cy, cw = x + 13, y + 13 - r.ImGui_GetScrollY(ctx), w - 26
    rect(cx, cy, cw, 212, C.well, 4)
    local it = p.shot and picture(p.shot)
    if it then draw_picture(it, cx, cy, cw, 212)
    else
        icons.camera(cx + cw / 2 - 12, cy + 78, 24, C.faint)
        text(cx, cy + 106, 20, p.st == "now" and "Taking picture..." or p.shot and "" or "No screenshot yet", C.faint, { center = cw })
    end
    cy = cy + 221
    text(cx, cy, 20, p.label, C.text, { bold = true, size = 16, w = cw })
    text(cx, cy + 21, 19, p.maker ~= "" and p.type .. " \u{B7} " .. p.maker or p.type, C.dim, { w = cw })
    cy = cy + 49
    checker(cx, cy, 64)
    local icon = p.icon and picture(p.icon)
    if icon then
        local s = 64 / max(icon.w, icon.h)
        r.ImGui_DrawList_AddImage(dl, icon.img, cx + 32 - icon.w * s / 2, cy + 32 - icon.h * s / 2, cx + 32 + icon.w * s / 2, cy + 32 + icon.h * s / 2)
    else icons.camera(cx + 23, cy + 23, 18, C.faint) end
    text(cx + 76, cy + (row and 6 or 22), 20, p.icon and "Track icon" or "No track icon yet", C.dim, { size = 14 })
    if row then
        local used = p.icon and track.icon == p.icon
        if button("use", cx + 76, cy + 31, used and "Used on this track" or "Use as track icon", { off = used or run ~= nil }) then use_as_icon(row) end
    end
    cy = cy + 74
    if p.st == "bad" and p.why then cy = cy + lines(cx, cy, cw, p.why .. (p.why:find("blank") and ". Try a longer wait, or take it from the screen (Settings)." or "."), C.bad) + 5
    elseif p.kind == "own" and set.mode ~= "icon" then cy = cy + lines(cx, cy, cw, "This is your own picture from FX/CustomImages. It goes before the screenshot.", C.faint) + 5
    elseif E.crashed()[p.name] then cy = cy + lines(cx, cy, cw, "REAPER crashed when this plugin was opened for its picture, so it is skipped. You can still make it on its own here.", C.faint) + 5
    elseif p.hidden then cy = cy + lines(cx, cy, cw, "Skipped: not in Missing or Select all.", C.faint) + 5 end
    local label = (p.st == "bad" and "Try again" or (need(p) and "Make " or "Remake ") .. what(1))
    local clicked, bw = button("one", cx, cy, label, { off = run ~= nil })
    if clicked then start({ row or { p = p } }, true) end
    if button("skip", cx + bw + 8, cy, p.hidden and "Don't skip" or "Skip", { off = run ~= nil }) then skip({ p }, not p.hidden) end
    if not run and not p.hidden then tip("Leaves this plugin out of Missing and Select all, in all TK scripts") end
    cy = cy + 36
    clicked, bw = button("file", cx, cy, "Choose a file...", { off = run ~= nil })
    if clicked then choose_file(p) end
    if button("area", cx + bw + 8, cy, "Select area...", { off = run ~= nil or shoot ~= nil }) then start({ row or { p = p } }, true, true) end
    if not run then tip("Opens the plugin, and you drag a frame around the part you want") end
    r.ImGui_SetCursorScreenPos(ctx, cx, cy + 28)
    r.ImGui_Dummy(ctx, 1, 12)
    end_child()
end

local MODES = { { "shot", "Screenshot" }, { "icon", "Track icon" }, { "both", "Both" } }

local function foot(x, y, w, get_chosen, n)
    line(x, y + 0.5, x + w, y + 0.5, C.line)
    y = y + 11
    if run then
        text(x + 13, y, 28, max(1, run.job.i) .. " of " .. run.n)
        local bad = run.job.bad > 0 and run.job.bad .. " failed" or ""
        local right = x + w - 13 - button_w("Stop")
        local bw = bad ~= "" and measure(F.text, 15, bad) + 12 or 0
        local x1 = x + 110
        local pw = right - 14 - bw - x1
        rect(x1, y + 11, pw, 6, C.well, 3)
        local part = (run.job.ok + run.job.bad) / run.n
        if part > 0 then rect(x1, y + 11, max(6, pw * part), 6, C.accent, 3) end
        if bad ~= "" then text(right - 12, y, 28, bad, C.dim, { right = true }) end
        if button("stop", right, y, "Stop") then run.job:stop() end
        return
    end
    local at = x + 13
    if done then
        at = at + text(at, y, 28, done.ok .. " saved" .. (done.bad > 0 and ", " or ""))
        if done.bad > 0 then at = at + text(at, y, 28, done.bad .. " failed", C.bad) end
        if done.stopped then at = at + text(at, y, 28, ", stopped") end
        if done.bad > 0 then if button("again", at + 12, y, "Try failed again") then start(done.failed) return end end
    end
    local label = n > 0 and "Make " .. n .. " " .. what(n) or set.mode == "both" and "Make both" or "Make " .. what(2)
    local gw = floor(measure(F.bold, 15, label) + 34.5)
    at = x + w - 13 - gw
    if button("go", at, y, label, { go = true, off = n == 0 }) then start(get_chosen()) return end
    at = at - 10 - button_w("Open folder")
    if button("folder", at, y, "Open folder") then open_folder(E.folder(set.mode == "icon" and "icons" or "shots")) end
    local sw = segments_w(MODES)
    at = at - 10 - sw
    local mode = segments("mode", at, y, MODES, set.mode)
    if mode ~= set.mode then choose("mode", mode) forget_status() end
    text(at - 10, y, 28, "Make", C.dim, { right = true })
end

-- ---------------------------------------------------------------------------
-- The tabs
-- ---------------------------------------------------------------------------

local last_tick
local function tick_row(list, i, get, put)
    local on = not get(list[i])
    local a, b = i, i
    if last_tick and last_tick <= #list and r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift()) then a, b = min(i, last_tick), max(i, last_tick) end
    for k = a, b do if k == i or view.show == "skip" or not (on and list[k].hidden) then put(list[k], on) end end
    last_tick, view.dirty = i, true
    if done then forget_status() end
end

-- Right-click on a plugin: for all that are ticked when it is one of them.
local row_menu, row_menu_open
local function skip_menu()
    if row_menu_open then row_menu_open = nil r.ImGui_OpenPopup(ctx, "rowmenu") end
    if not r.ImGui_BeginPopup(ctx, "rowmenu") then return end
    local list = { row_menu }
    if row_menu.on then
        list = {}
        for _, p in ipairs(P) do if p.on then list[#list + 1] = p end end
    end
    local which = #list > 1 and "these " .. #list .. " plugins" or "this plugin"
    local some, all = false, true
    for _, p in ipairs(list) do if p.hidden then some = true else all = false end end
    if not all and r.ImGui_Selectable(ctx, "Skip " .. which .. "##skip") then skip(list, true) end
    if some and r.ImGui_Selectable(ctx, "Don't skip " .. which .. "##noskip") then skip(list, false) end
    r.ImGui_EndPopup(ctx)
end

local function plugins_page(x, y, w, h)
    if notice then
        rect(x + 12, y + 8, w - 24, 32, C.soft, 5)
        text(x + 24, y + 8, 32, notice, C.text, { w = w - 80 })
        if icon_button("nx", x + w - 43, y + 10, "close", false, "Close this message") then notice = nil end
        y, h = y + 40, h - 40
    end
    -- The bar
    local at, by = x + 12, y + 10
    r.ImGui_SetCursorScreenPos(ctx, at, by)
    r.ImGui_SetNextItemWidth(ctx, 170)
    local changed, q = r.ImGui_InputTextWithHint(ctx, "##q", "Search", view.q)
    if changed then view.q, view.dirty = q, true end
    at = at + 178
    local show, sw = segments("show", at, by, { { "miss", "Missing (" .. view.missing .. ")" }, { "all", "All" }, { "have", "Done" }, { "skip", "Skipped" } }, view.show)
    if show ~= view.show then
        -- What was ticked among the skipped ones would be out of sight
        if view.show == "skip" then for _, p in ipairs(P) do if p.hidden then p.on = false end end end
        view.show = show
        if not run then forget_status() end
        view.dirty = true last_tick = nil
    end
    at = at + sw + 8
    local some, all_on = false, true -- what you skip is left out, except in the list of just those
    local function may(p) return view.show == "skip" or not p.hidden end
    for _, p in ipairs(view.list) do
        if p.on or may(p) then some = true end
        if not p.on and may(p) then all_on = false end
    end
    all_on = some and all_on
    local right = x + w - 12 - button_w("Select none")
    local free = right - 8 - at - 8
    local t = dropdown("type", at, by, min(110, free * 0.42), types, view.type)
    if t ~= view.type then view.type, view.dirty, last_tick = t, true, nil end
    at = at + min(110, free * 0.42) + 8
    local f = dropdown("folder_", at, by, min(170, free * 0.58), folders, view.folder)
    if f ~= view.folder then view.folder, view.dirty, last_tick = f, true, nil end
    if button("all", right, by, all_on and "Select none" or "Select all", { w = button_w("Select none"), off = run ~= nil or not some }) then
        for _, p in ipairs(view.list) do if all_on or may(p) then p.on = not all_on end end
        if done then forget_status() end
        view.dirty = true
    end
    if view.dirty then update_view() end
    -- The list and the panel
    local top, bottom = by + 38, y + h - 50
    local follow
    if view.follow then view.follow = nil for i, p in ipairs(view.list) do if p == sel then follow = i break end end end
    plugin_list("list", x + 12, top, w - 24 - 326, bottom - top - 10, #view.list, function(i) local p = view.list[i] return p, p.on, p == sel end,
        function(i) tick_row(view.list, i, function(p) return p.on end, function(p, on) p.on = on end) end,
        function(i) sel = view.list[i] end, follow,
        (view.q ~= "" or view.type ~= "" or view.folder ~= "") and "Nothing found." or view.show == "miss" and "Nothing is missing. Every plugin in this list is done." or view.show == "skip" and "You skip no plugins. Right-click a plugin to skip it." or "Nothing here yet.",
        function(p) sel = p row_menu, row_menu_open = p, true end)
    skip_menu()
    side(sel, nil, x + w - 328, top, 316, bottom - top - 10)
    foot(x, bottom, w, chosen_plugins, view.on)
end

local function update_track()
    local now = r.time_precise()
    if run or (track.checked and now - track.checked < 0.4) then return end
    track.checked = now
    local t = r.GetSelectedTrack2(0, 0, true)
    track.icon = t and select(2, r.GetSetMediaTrackInfo_String(t, "P_ICON", "", false)) or nil
    local list = t and E.track_fx(t) or {}
    local sig = tostring(t)
    for _, it in ipairs(list) do sig = sig .. it.guid end
    if sig == track.sig then
        for i, it in ipairs(list) do track.rows[i].item.fx = it.fx end
        return
    end
    local keep_on = {}
    for _, row in ipairs(track.rows) do keep_on[row.item.guid] = row.on end
    if track.track ~= t then track.sel = 1 end
    track.sig, track.track, track.rows = sig, t, {}
    for i, it in ipairs(list) do
        local p = by_name[it.name]
        if not p then
            p = E.describe(it.name)
            p.search = p.name:lower()
            look_up(p)
            p.hidden = E.hidden()[p.name]
            by_name[it.name] = p
        end
        track.rows[i] = { p = p, item = it, on = keep_on[it.guid] }
    end
end

-- P_ICON is a path, or a name in REAPER's own Data/track_icons.
local function icon_file(name)
    if not name or name == "" then return nil end
    if r.file_exists(name) then return name end
    local own = r.GetResourcePath() .. SEP .. "Data" .. SEP .. "track_icons" .. SEP .. name
    return r.file_exists(own) and own or nil
end

local function track_page(x, y, w, h)
    update_track()
    local by, at, t = y + 10, x + 14, track.track
    if t and r.ValidatePtr2(0, t, "MediaTrack*") then
        local native = r.GetTrackColor(t)
        local color = C.dim
        if native ~= 0 then local cr, cg, cb = r.ColorFromNative(native) color = (cr << 24) | (cg << 16) | (cb << 8) | 255 end
        rect(at, by + 4, 4, 20, color, 2)
        at = at + 12
        local path = icon_file(track.icon)
        local icon = path and picture(path)
        if icon then
            local s = 22 / max(icon.w, icon.h)
            r.ImGui_DrawList_AddImage(dl, icon.img, at + 11 - icon.w * s / 2, by + 14 - icon.h * s / 2, at + 11 + icon.w * s / 2, by + 14 + icon.h * s / 2)
            at = at + 30
        end
        local n = floor(r.GetMediaTrackInfo_Value(t, "IP_TRACKNUMBER"))
        local _, name = r.GetTrackName(t)
        if n > 0 and name ~= "Track " .. n then name = n .. " - " .. name end
        at = at + text(at, by, 28, n <= 0 and "Master" or name, C.text, { bold = true, w = w - 460 }) + 10
        text(at, by, 28, "follows the selected track", C.dim)
    else
        track.rows = {}
        text(at, by, 28, "No track selected", C.dim)
    end
    local rows, all_on, any = track.rows, #track.rows > 0, false
    for _, row in ipairs(rows) do
        if not row.on then all_on = false end
        if need(row.p) then any = true end
    end
    local right = x + w - 12 - button_w("Select none")
    if button("tall", right, by, all_on and "Select none" or "Select all", { w = button_w("Select none"), off = run ~= nil or #rows == 0 }) then
        for _, row in ipairs(rows) do row.on = not all_on end
        if done then forget_status() end
    end
    if button("tmiss", right - 8 - button_w("Select missing"), by, "Select missing", { off = run ~= nil or not any }) then
        for _, row in ipairs(rows) do row.on = need(row.p) end
        if done then forget_status() end
    end
    local top, bottom = by + 38, y + h - 50
    local follow
    if track.follow then for i, row in ipairs(rows) do if row == track.follow then follow, track.sel = i, i end end track.follow = nil end
    plugin_list("tlist", x + 12, top, w - 24 - 326, bottom - top - 10, #rows, function(i) return rows[i].p, rows[i].on, i == track.sel end,
        function(i) tick_row(rows, i, function(row) return row.on end, function(row, on) row.on = on end) end,
        function(i) track.sel = i end, follow, t and "There are no plugins on this track." or "Select a track to see its plugins.")
    local row = rows[track.sel]
    side(row and row.p, row or #rows > 0 and nil, x + w - 328, top, 316, bottom - top - 10)
    foot(x, bottom, w, chosen_rows, #chosen_rows())
end

-- The area chosen last, as { x, y, w, h } on the screen.
local function last_area()
    local x, y, w, h = set.area:match("^(%-?%d+),(%-?%d+),(%d+),(%d+)$")
    return x and { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) } or nil
end

local ABOUT = { reaper = "The main window", screen = "The monitor REAPER is on", window = "Open window", area = "Drag a frame on the screen", again = "The frame you dragged last" }

local windows = { list = {}, sel = 1 }

local function update_windows(again)
    local now = r.time_precise()
    if not again and windows.checked and now - windows.checked < 1 then return end
    windows.checked = now
    local was = windows.list[windows.sel]
    local list, all = {}, E.windows()
    table.insert(all, 3, { kind = "area", title = "Select an area" })
    local area = last_area()
    if area then table.insert(all, 4, { kind = "again", title = "Same area again", w = area.w, h = area.h }) end
    for _, win in ipairs(all) do
        if win.title ~= TITLE then
            win.key = win.kind .. (win.kind == "window" and r.JS_Window_AddressFromHandle(win.hwnd) or "") .. (win.w or "") .. "x" .. (win.h or "")
            list[#list + 1] = win
        end
    end
    windows.list, windows.sel = list, 1
    for i, win in ipairs(list) do if was and win.kind == was.kind and win.hwnd == was.hwnd then windows.sel = i end end
end

-- What the window shows, taken once; a new one when its size changes or it is chosen.
local function preview(win)
    if win.kind == "area" or win.kind == "again" then return windows.last and picture(windows.last) end
    local key = "win:" .. win.key
    local it = images.list[key]
    if not it then
        if images.budget <= 0 then return nil end
        images.budget = 0
        local bmp = E.take(win, true)
        local ok, img = false, nil
        if bmp then
            ok, img = pcall(r.ImGui_CreateImageFromLICE, bmp)
            r.JS_LICE_DestroyBitmap(bmp)
        end
        it = keep(key, ok and img or nil)
    end
    it.used = images.frame
    return it.img and it or nil
end

local function windows_page(x, y, w, h)
    update_windows()
    local list = windows.list
    local win = list[windows.sel]
    local top, bottom = y + 10, y + h - 50
    if begin_child("wlist", x + 12, top, w - 24 - 326, bottom - top - 10, true) then
        local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
        local width = r.ImGui_GetContentRegionAvail(ctx)
        for i, it in ipairs(list) do
            local ry = y0 + (i - 1) * ROW
            local clicked, hovered = hit("wrow" .. i, x0, ry, width, ROW)
            if it == win then rect(x0, ry, width, ROW, C.sel) elseif hovered then rect(x0, ry, width, ROW, C.hover) end
            r.ImGui_DrawList_AddCircleFilled(dl, x0 + 19, ry + 23, 8, it == win and C.accent or C.box)
            r.ImGui_DrawList_AddCircleFilled(dl, x0 + 19, ry + 23, it == win and 3 or 7, C.well)
            rect(x0 + 39, ry + 5, 58, 35, C.well, 3)
            local pic = preview(it)
            if pic then draw_picture(pic, x0 + 39, ry + 5, 58, 35, true, 3) else icons.camera(x0 + 59, ry + 14, 17, C.faint) end
            local sw = text(x0 + width - 11, ry, ROW, it.w and it.w .. " x " .. it.h or "", C.faint, { right = true, size = 14 })
            text(x0 + 107, ry + 4, 20, it.title, C.text, { w = width - 128 - sw })
            text(x0 + 107, ry + 22, 19, ABOUT[it.kind], C.faint, { size = 14 })
            line(x0, ry + ROW - 0.5, x0 + width, ry + ROW - 0.5, C.line)
            if clicked then windows.sel, windows.msg = i, nil drop("win:" .. it.key) end
        end
        r.ImGui_SetCursorScreenPos(ctx, x0, y0)
        r.ImGui_Dummy(ctx, 1, #list * ROW)
        end_child()
    end
    win = list[windows.sel]
    local script = win and win.kind ~= "reaper" and win.kind ~= "screen"
    local save = script and set.save or "pictures"
    local sx = x + w - 328
    if begin_child("wside", sx, top, 316, bottom - top - 10, true) then
        local cx, cy, cw = sx + 13, top + 13 - r.ImGui_GetScrollY(ctx), 290
        rect(cx, cy, cw, 212, C.well, 4)
        local pic = win and preview(win)
        if pic then draw_picture(pic, cx, cy, cw, 212)
        else
            icons.camera(cx + cw / 2 - 12, cy + 78, 24, C.faint)
            text(cx, cy + 106, 20, "No preview", C.faint, { center = cw })
        end
        text(cx, cy + 221, 20, win and win.title or "", C.text, { bold = true, size = 16, w = cw })
        cy = cy + 252
        for _, o in ipairs({
            { "Save as", "save", { { "pictures", "Picture" }, { "thumbs", "Script thumbnail", not script } }, save },
            { "Size", "width", { { 0, "Original" }, { 1000, "1000" }, { 500, "500" } }, set.width },
            { "Countdown", "count", { { 0, "Off" }, { 3, "3 s" }, { 5, "5 s" } }, set.count } }) do
            text(cx, cy, 28, o[1], C.dim)
            local v = segments("w" .. o[2], cx + 86, cy, o[3], o[4])
            if v ~= o[4] then choose(o[2], v) end
            cy = cy + 37
        end
        cy = cy + lines(cx, cy, cw, save == "thumbs" and "Goes to Shared/ScriptThumbnails. Choose it there as the thumbnail in FX Browser or Workbench." or "Goes to Shared/REAPER Screenshots.", C.faint)
        r.ImGui_SetCursorScreenPos(ctx, cx, cy)
        r.ImGui_Dummy(ctx, 1, 12)
        end_child()
    end
    line(x, bottom + 0.5, x + w, bottom + 0.5, C.line)
    local fy = bottom + 11
    local gw = floor(measure(F.bold, 15, "Take picture") + 34.5)
    local fx = x + w - 13 - gw
    if button("take", fx, fy, "Take picture", { go = true, off = shoot ~= nil or run ~= nil or not win }) then
        shoot = { win = win, at = r.time_precise() + set.count, save = save }
        windows.msg = nil
    end
    fx = fx - 10 - button_w("Open folder")
    if button("wfolder", fx, fy, "Open folder") then open_folder(E.folder(save)) end
    local room = fx - 10 - x - 13
    if shoot and shoot.save then text(x + 13, fy, 28, "Taking the picture in " .. max(1, math.ceil(shoot.at - r.time_precise())) .. "...", C.text)
    elseif windows.msg then text(x + 13, fy, 28, windows.msg[1], windows.msg[2] and C.good or C.bad, { w = room })
    else text(x + 13, fy, 28, win and win.kind == "area" and "This window hides itself, then you drag a frame. Esc stops it." or "This window hides itself while the picture is taken.", C.dim, { w = room }) end
end

-- The screen stands still in a window that covers the monitor, and a frame is dragged on
-- it. Answers nil while that goes on, false when it is called off, or the area in pixels
-- of the bitmap. shoot.frozen = { bmp, w, h, monitor, img }.
local function monitor_rect(m)
    local x1, y1 = r.ImGui_PointConvertNative(ctx, m.x, m.y, false)
    local x2, y2 = r.ImGui_PointConvertNative(ctx, m.x + m.w, m.y + m.h * m.down, false)
    return x1, y1, x2, y2
end

local function drag_area(z)
    local x1, y1, x2, y2 = monitor_rect(z.monitor)
    local w, h = x2 - x1, y2 - y1
    local answer
    dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddImage(dl, z.img, x1, y1, x2, y2)
    r.ImGui_SetCursorScreenPos(ctx, x1, y1)
    r.ImGui_InvisibleButton(ctx, "##drag", w, h)
    local mx, my = r.ImGui_GetMousePos(ctx)
    mx, my = max(x1, min(x2, mx)), max(y1, min(y2, my))
    if r.ImGui_IsItemActivated(ctx) then z.from = { mx, my } end
    local dark = 0x00000080
    if z.from then
        local l, t, rr, b = min(z.from[1], mx), min(z.from[2], my), max(z.from[1], mx), max(z.from[2], my)
        rect(x1, y1, w, t - y1, dark)
        rect(x1, b, w, y2 - b, dark)
        rect(x1, t, l - x1, b - t, dark)
        rect(rr, t, x2 - rr, b - t, dark)
        r.ImGui_DrawList_AddRect(dl, l - 1, t - 1, rr + 1, b + 1, C.accent, 0, 0, 2)
        local sx, sy = z.w / w, z.h / h
        local a = { x = floor((l - x1) * sx + 0.5), y = floor((t - y1) * sy + 0.5), w = floor((rr - l) * sx + 0.5), h = floor((b - t) * sy + 0.5) }
        local label = a.w .. " x " .. a.h
        local lw = measure(F.text, 15, label) + 16
        local lx, ly = min(l, x2 - lw), b + 8
        if ly + 26 > y2 then ly = max(y1, t - 34) end
        rect(lx, ly, lw, 26, C.card, 5)
        text(lx, ly, 26, label, C.text, { center = lw })
        if not r.ImGui_IsItemActive(ctx) then
            if a.w >= 8 and a.h >= 8 then answer = a else z.from = nil end -- a click is no frame
        end
    else
        rect(x1, y1, w, h, dark)
        line(mx + 0.5, y1, mx + 0.5, y2, fade(C.accent, 0x90))
        line(x1, my + 0.5, x2, my + 0.5, fade(C.accent, 0x90))
        local hint = "Drag a frame around what you want. Esc or right-click stops."
        local hw = measure(F.text, 15, hint) + 28
        local hy = my < y1 + 90 and y2 - 90 or y1 + 34
        rect(x1 + (w - hw) / 2, hy, hw, 34, C.card, 6)
        text(x1 + (w - hw) / 2, hy, 34, hint, C.text, { center = hw })
    end
    if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) or r.ImGui_IsMouseClicked(ctx, 1) then answer = false end
    return answer
end

-- A window of its own, one pixel short of the monitor. With OpenGL the main window came back
-- see-through after it had filled the screen itself.
local function area_window(z)
    local x1, y1, x2, y2 = monitor_rect(z.monitor)
    r.ImGui_SetNextWindowPos(ctx, x1, y1)
    r.ImGui_SetNextWindowSize(ctx, x2 - x1, y2 - y1 - 1)
    if not z.shown then z.shown = true r.ImGui_SetNextWindowFocus(ctx) end
    local flags = 0
    for _, f in ipairs({ "NoDecoration", "NoMove", "NoSavedSettings", "NoDocking", "NoNav", "TopMost" }) do
        local get = r["ImGui_WindowFlags_" .. f]
        if get then flags = flags | get() end
    end
    for _, v in ipairs({ "WindowRounding", "WindowBorderSize" }) do r.ImGui_PushStyleVar(ctx, r["ImGui_StyleVar_" .. v](), 0) end
    if r.ImGui_Begin(ctx, TITLE .. " area", nil, flags) then
        dl = r.ImGui_GetWindowDrawList(ctx)
        z.answer = drag_area(z)
        r.ImGui_End(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 2)
end

local function melt()
    if shoot and shoot.frozen then
        drop("frozen")
        r.JS_LICE_DestroyBitmap(shoot.frozen.bmp)
        shoot.frozen = nil
    end
end

-- The chosen part of the screen: nil while busy, false and a reason, or bitmap, w, h.
local function take_by_frame()
    local z = shoot.frozen
    if not z then
        local m = E.mouse_monitor()
        local bmp, w, h = E.take_area(m)
        if not bmp then return false, w end
        local ok, img = pcall(r.ImGui_CreateImageFromLICE, bmp)
        if not ok then r.JS_LICE_DestroyBitmap(bmp) return false, "The screen could not be shown" end
        drop("frozen")
        keep("frozen", img).used = math.huge
        shoot.frozen = { bmp = bmp, w = w, h = h, monitor = m, img = img }
        -- A REAPER menu that is in the picture is still open: close the real one, or it eats the first click
        if r.JS_WindowMessage_Post then r.JS_WindowMessage_Post(r.GetMainHwnd(), "WM_CANCELMODE", 0, 0, 0, 0) end
        return nil
    end
    local a = z.answer
    if a == nil then return nil end
    if not a then melt() return false end
    local m = z.monitor
    local fx, fy = m.w / z.w, m.h / z.h
    choose("area", ("%d,%d,%d,%d"):format(floor(m.x + a.x * fx + 0.5), floor(m.y + a.y * fy * m.down + 0.5), floor(a.w * fx + 0.5), floor(a.h * fy + 0.5)))
    local bmp, w, h = E.crop(z.bmp, a.x, a.y, a.w, a.h)
    melt()
    return bmp, w, h
end

-- For the engine: the plugin is open, its picture is dragged by hand.
function by_hand()
    if not run.asked then
        run.asked = true
        shoot = { win = { kind = "area" }, at = 0 }
    end
    local got = run.got
    if not got then return nil end
    if not got[1] and not got[2] then run.called_off = true end
    return got[1], got[2] or "Called off", got[3]
end

-- True while this window must stay out of the picture.
local function shooting()
    if not shoot then return false end
    local now = r.time_precise()
    if now < shoot.at then return false end
    if not shoot.hidden then
        shoot.hidden = now
        if shoot.win.kind == "window" and r.ValidatePtr(shoot.win.hwnd, "HWND") then r.JS_Window_SetForeground(shoot.win.hwnd) end
    end
    if now - shoot.hidden < 0.4 then return true end
    local kind, bmp, w, h = shoot.win.kind, nil, nil, nil
    if kind == "area" then
        bmp, w, h = take_by_frame()
        if bmp == nil then return true end
        if not shoot.save then -- a plugin's picture: the engine does the rest
            if run then run.got = { bmp, w, h } elseif bmp then r.JS_LICE_DestroyBitmap(bmp) end
            shoot = nil
            return true
        end
        if not bmp and not w then shoot, windows.checked = nil, nil return true end
    elseif kind == "again" then bmp, w, h = E.take_area(last_area())
    else bmp, w, h = E.take(shoot.win) end
    local path, why = nil, w
    if bmp then
        local title = shoot.win.title
        if kind == "area" or kind == "again" then title = shoot.save == "thumbs" and "Area " .. os.date("%Y-%m-%d %H-%M-%S") or "Area" end
        path, why = E.save(bmp, w, h, shoot.save, title, set.width)
        if path and (kind == "area" or kind == "again") then windows.last, windows.checked = path, nil end
        r.JS_LICE_DestroyBitmap(bmp)
    end
    windows.msg = path and { "Saved: " .. path:match("[^/\\]+$"), true } or { (why or "No picture") .. ".", false }
    shoot = nil
    return true
end

local function number_box(id, x, y, value, hint)
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_SetNextItemWidth(ctx, 52)
    local _, v = r.ImGui_DragInt(ctx, "##" .. id, floor(value), 0.5, 0, 500, "%d", r.ImGui_SliderFlags_AlwaysClamp())
    tip(hint .. ". Drag, or double-click to type")
    return v
end

-- The pictures of the old folders, to the shared one. move = { old = what there is, scripts =
-- too old ones, job, h = height, from the frame before }
local move

local function move_open()
    move = { old = E.old_pictures(), scripts = E.old_scripts(), h = 260, open = true }
end

local function plural(n, one) return n .. " " .. one .. (n == 1 and "" or "s") end

local function move_box(px, py, pw, ph)
    if not move then return end
    local w = 460
    if move.open then move.open = nil r.ImGui_OpenPopup(ctx, "move") end
    r.ImGui_SetNextWindowPos(ctx, floor(px + (pw - w) / 2), floor(py + (ph - move.h) / 2))
    r.ImGui_SetNextWindowSize(ctx, w, move.h)
    local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove() | r.ImGui_WindowFlags_NoScrollbar()
    if not r.ImGui_BeginPopupModal(ctx, "move", nil, flags) then
        if not move.job or move.job.ready then move = nil else move.open = true end -- Escape, while it is at work
        return
    end
    local outer = dl
    dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetWindowPos(ctx)
    local cy, job, old, close = y + 14, move.job, move.old, false
    local function row(n, s, hint)
        if n == 0 then return end
        local tw = text(x + 18, cy, 24, plural(n, s), C.text, { bold = true })
        text(x + 26 + tw, cy, 24, hint, C.dim, { size = 14, w = w - 44 - tw })
        cy = cy + 25
    end
    text(x + 18, cy, 24, not job and "Use the shared folder" or job.ready and "Done" or "Moving...", C.text, { bold = true, size = 17 })
    cy = cy + 32
    if job and not job.ready then
        rect(x + 18, cy + 8, w - 36, 6, C.well, 3)
        rect(x + 18, cy + 8, max(6, (w - 36) * job.i / max(1, job.total)), 6, C.accent, 3)
        cy = cy + 24
        text(x + 18, cy, 24, job.i .. " of " .. job.total, C.dim, { size = 14 })
        cy = cy + 36
    elseif job then
        local c = job.count
        row(c.moved, "picture", "moved to Shared")
        row(c.copied, "track icon", "copied to Shared")
        row(c.same, "picture", "already there, the old copy is gone")
        row(c.double, "picture", "double: newest kept, the other in Shared/Duplicates")
        row(#job.failed, "file", "left where they were:")
        for i = 1, min(4, #job.failed) do
            text(x + 18, cy, 20, job.failed[i].name .. ": " .. job.failed[i].why, C.bad, { size = 14, w = w - 36 })
            cy = cy + 20
        end
        if job.total == 0 and #job.failed == 0 then cy = cy + lines(x + 18, cy, w - 36, "New screenshots go to Shared/Screenshots from now on.", C.dim) end
        cy = cy + 4
        cy = cy + lines(x + 18, cy, w - 36, "The TK scripts that are open find them in the new place by themselves.", C.dim) + 14
        local bw = button_w("Close")
        close = button("moveclose", x + w - 18 - bw, cy, "Close")
        if #job.failed > 0 and button("moveagain", x + w - 28 - bw - button_w("Try again"), cy, "Try again") then move.job = E.move_pictures() end
        cy = cy + 44
    else
        cy = cy + lines(x + 18, cy, w - 36, "All TK scripts then find and keep their pictures in one place: TK Scripts/Shared.", C.dim) + 10
        row(old.shots, "screenshot", "from FX/Screenshots")
        row(old.thumbs, "script thumbnail", "from FX BROWSER and Workbench")
        row(old.icons, "track icon", "copy, because your projects use the old ones")
        if old.total > 0 then
            cy = cy + 6
            cy = cy + lines(x + 18, cy, w - 36, "Nothing is written over. When a name is in both places the newest stays, and the other goes to Shared/Duplicates. An old folder is removed when it is empty.", C.faint) + 6
        end
        local blocked = #move.scripts > 0
        if blocked then
            cy = cy + 4
            cy = cy + lines(x + 18, cy, w - 36, "Update these first, they do not look in the shared folder yet: " .. table.concat(move.scripts, ", ") .. ".", C.bad) + 4
        end
        cy = cy + 10
        local label = old.total > 0 and "Move" or "Use it"
        local gw = floor(measure(F.bold, 15, label) + 34.5)
        if button("movego", x + w - 18 - gw, cy, label, { go = true, off = blocked }) then
            move.job, move.scripts = E.move_pictures()
            move.scripts = move.scripts or {}
        end
        close = button("movecancel", x + w - 28 - gw - button_w("Cancel"), cy, "Cancel")
        cy = cy + 44
    end
    move.h = cy - y
    if close then r.ImGui_CloseCurrentPopup(ctx) end
    r.ImGui_EndPopup(ctx)
    dl = outer
    if close then move = nil end
end

local MENU_W, MENU_H = 412, 350
local folder_state -- what the old folders have, looked up when the settings open
local function settings_menu(x, y)
    r.ImGui_SetNextWindowPos(ctx, x - MENU_W, y)
    r.ImGui_SetNextWindowSize(ctx, MENU_W, MENU_H)
    if not r.ImGui_BeginPopup(ctx, "settings", r.ImGui_WindowFlags_NoScrollbar()) then folder_state = nil return end
    folder_state = folder_state or E.old_pictures()
    local outer = dl
    dl = r.ImGui_GetWindowDrawList(ctx)
    local wx, wy = r.ImGui_GetWindowPos(ctx)
    text(wx + 15, wy + 11, 20, "Plugin pictures", C.text, { bold = true })
    text(wx + MENU_W - 15, wy + 11, 20, "Engine " .. E.VERSION, C.faint, { size = 14, right = true })
    local cy = wy + 41
    local function row(label, key, list, hint)
        text(wx + 15, cy, 28, label, C.dim)
        local v, w = segments("s" .. key, wx + 112, cy, list, set[key])
        if hint then text(wx + 122 + w, cy, 28, hint, C.faint, { size = 14 }) end
        if v ~= set[key] then choose(key, v) end
        cy = cy + 37
    end
    row("Size", "size", { { 500, "500 wide" }, { 0, "Original" } })
    row("Take from", "source", { { "window", "Window" }, { "screen", "Screen" } }, "Screen if it is blank")
    row("Wait at least", "wait", { { 0.5, "0.5 s" }, { 1, "1 s" }, { 2, "2 s" }, { 4, "4 s" } })
    text(wx + 15, cy, 28, "Cut off", C.dim)
    local at = wx + 112
    for _, o in ipairs({ { "srcx", "Left", "Pixels cut off at the left" }, { "srcy", "Top", "Pixels cut off at the top: REAPER's own bar is 27" }, { "bottom", "Bottom", "Pixels cut off at the bottom" } }) do
        at = at + text(at, cy, 28, o[2], C.dim) + 7
        local v = number_box(o[1], at, cy, set[o[1]], o[3])
        if v ~= set[o[1]] then choose(o[1], v) end
        at = at + 64
    end
    cy = cy + 37
    row("In the menus", "quick", { { "shot", "Screenshot" }, { "icon", "Track icon" } })
    text(wx + 15, cy - 3, 22, "What Make Screenshot in the menus of TK FX BROWSER makes.", C.faint, { size = 14 })
    cy = cy + 25
    line(wx + 15, cy + 0.5, wx + MENU_W - 15, cy + 0.5, C.line)
    cy = cy + 9
    local colors = set.colors
    row("Colours", "colors", { { "studio", "Studio" }, { "theme", "REAPER theme" } }, "also TK Theme")
    if set.colors ~= colors then colours_at = nil end
    text(wx + 15, cy, 28, "Folder", C.dim)
    local old = folder_state
    if old.shared and old.total == 0 then
        text(wx + 112, cy, 28, "TK Scripts/Shared")
    else
        local label = old.total > 0 and "Move..." or "Use shared..."
        if button("move", wx + MENU_W - 15 - button_w(label), cy, label) then
            r.ImGui_CloseCurrentPopup(ctx)
            move_open()
        end
        text(wx + 112, cy, 28, old.total > 0 and plural(old.total, "picture") .. " in the old folders" or "FX/Screenshots", C.text, { w = MENU_W - 142 - button_w(label) })
    end
    r.ImGui_EndPopup(ctx)
    dl = outer
end

local TABS = { { "plugins", "Plugins" }, { "track", "Track FX" }, { "windows", "Windows" } }

local function needs_js(x, y, w, h)
    icons.camera(x + w / 2 - 18, y + h / 2 - 90, 36, C.faint)
    text(x, y + h / 2 - 40, 24, "js_ReaScriptAPI is needed", C.text, { center = w, bold = true, size = 17 })
    lines(x + w / 2 - 210, y + h / 2 - 10, 420, "REAPER can only take pictures with this extension. Install it with ReaPack and restart REAPER.", C.dim, 15, true)
    if r.ReaPack_BrowsePackages then
        local bw = floor(measure(F.bold, 15, "Show it in ReaPack") + 34.5)
        if button("reapack", x + (w - bw) / 2, y + h / 2 + 44, "Show it in ReaPack", { go = true }) then r.ReaPack_BrowsePackages("js_ReaScriptAPI") end
    end
end

local function page(no_js)
    dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetWindowPos(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    icons.camera(x + 13, y + 11, 18, C.accent)
    text(x + 39, y, 40, TITLE, C.text, { bold = true, size = 16 })
    local open = not icon_button("close", x + w - 36, y + 6, "close", false, "Close")
    if no_js then needs_js(x, y + 40, w, h - 40) return open end
    if icon_button("cog", x + w - 66, y + 6, "sliders", r.ImGui_IsPopupOpen(ctx, "settings"), "Settings") then r.ImGui_OpenPopup(ctx, "settings") end
    settings_menu(x + w - 8, y + 40)
    move_box(x, y, w, h)
    local at = x + 16
    line(x, y + 72.5, x + w, y + 72.5, C.line)
    for _, t in ipairs(TABS) do
        local tw = measure(F.text, 15, t[2])
        local clicked, hovered = hit("tab" .. t[1], at - 2, y + 40, tw + 4, 32)
        local on = set.tab == t[1]
        text(at, y + 40, 32, t[2], (on or hovered) and C.text or C.dim)
        if on then rect(at - 2, y + 71, tw + 4, 2, C.accent) end
        if clicked and not shoot then
            if not on and done and not run then forget_status() end
            choose("tab", t[1])
            track.checked, last_tick = nil, nil
        end
        at = at + tw + 22
    end
    local n = E.count()
    text(x + w - 16, y + 40, 32, n .. (n == 1 and " screenshot" or " screenshots"), C.faint, { right = true, size = 14 })
    local body = set.tab == "track" and track_page or set.tab == "windows" and windows_page or plugins_page
    body(x, y + 73, w, h - 73)
    return open or (move and move.job and not move.job.ready) or false
end

local function push_style()
    if not STYLE[1] then
        STYLE[1] = { { "WindowBg", C.win }, { "ChildBg", 0 }, { "PopupBg", C.card }, { "Border", C.edge }, { "Text", C.text }, { "TextDisabled", C.faint }, { "FrameBg", C.well }, { "FrameBgHovered", C.well },
            { "FrameBgActive", C.well }, { "ScrollbarBg", 0 }, { "ScrollbarGrab", C.press }, { "ScrollbarGrabHovered", C.box }, { "ScrollbarGrabActive", C.box }, { "Header", C.soft }, { "HeaderHovered", C.on },
            { "HeaderActive", C.press }, { "TextSelectedBg", fade(C.accent, 0x55) }, { "ResizeGrip", 0 }, { "ResizeGripHovered", C.box }, { "ResizeGripActive", C.accent }, { "NavCursor", 0 } }
        STYLE[2] = { { "WindowPadding", 0, 0 }, { "WindowRounding", 8 }, { "WindowBorderSize", 1 }, { "PopupRounding", 7 }, { "FrameRounding", 5 }, { "FrameBorderSize", 1 }, { "FramePadding", 10, 5 }, { "ScrollbarSize", 11 }, { "ItemSpacing", 0, 0 } }
    end
    local n = 0
    for _, s in ipairs(STYLE[1]) do
        local id = r["ImGui_Col_" .. s[1]]
        if id then r.ImGui_PushStyleColor(ctx, id(), s[2]) n = n + 1 end
    end
    for _, s in ipairs(STYLE[2]) do r.ImGui_PushStyleVar(ctx, r["ImGui_StyleVar_" .. s[1]](), s[2], s[3]) end
    return n, #STYLE[2]
end

-- opts.tab: "plugins", "track" or "windows"; leave it out for the last one used.
-- opts.on_saved(name) after each picture of a plugin, opts.on_close() when the window has gone.
function W.open(opts)
    told = opts or {}
    if told.tab then set.tab = told.tab end
    local flags = 0
    ctx = r.ImGui_CreateContext(TITLE)
    local function font(file, name)
        local path = dir .. "fonts" .. SEP .. file
        local f = r.file_exists(path) and r.ImGui_CreateFontFromFile(path) or r.ImGui_CreateFont(name)
        r.ImGui_Attach(ctx, f)
        return f
    end
    F = { text = font("BarlowSemiCondensed-Medium-TKFXB.ttf", "sans-serif"), bold = font("BarlowSemiCondensed-SemiBold-TKFXB.ttf", "sans-serif"), other = font("", "sans-serif") }
    for _, f in ipairs({ "NoTitleBar", "NoCollapse", "NoScrollbar", "NoScrollWithMouse", "NoDocking" }) do flags = flags | r["ImGui_WindowFlags_" .. f]() end
    local no_js = E.missing() ~= nil
    E.to_native = function(x, y) return r.ImGui_PointConvertNative(ctx, x, y, false) end
    if not no_js then
        local name = E.check_crash()
        if name then notice = "REAPER closed while a picture was taken of " .. name .. ". That plugin is skipped from now on." end
        load_plugins()
    end
    r.atexit(function()
        r.DeleteExtState("TK Screenshots", "window", false)
        if run then run.job:stop() end
        if shoot and shoot.frozen then r.JS_LICE_DestroyBitmap(shoot.frozen.bmp) end
    end)

    if not no_js and E.move_unfinished() then
        move_open()
        move.job, move.scripts = E.move_pictures()
        move.scripts = move.scripts or {}
    end

    local OFF, place = -30000, {} -- where this window goes for a picture, and where it was
    r.DeleteExtState("TK Screenshots", "show", false)
    local function loop()
        images_frame()
        if not no_js then follow_skips() end
        if move and move.job and not move.job.ready and move.job:tick() then load_plugins() windows.checked, track.checked = nil, nil end
        r.SetExtState("TK Screenshots", "window", tostring(r.time_precise()), false) -- see E.maker_open
        if run then
            if run.job:tick() then
                local row, ok = run.icon_for, run.job.bad == 0 and not run.job.stopped
                finish()
                if row and ok and row.p.icon then E.set_track_icon(row.item.track, row.p.icon) done = nil row.p.st = nil track.checked = nil end
            end
        end
        -- For a picture this window goes off the screen. It is not closed: doing that again
        -- and again brought REAPER down after some ten times.
        local away = not no_js and shooting()
        local frozen = away and shoot and shoot.frozen
        if away then
            place.away = true
            r.ImGui_SetNextWindowPos(ctx, OFF, OFF)
            r.ImGui_SetNextWindowSize(ctx, place.w or 920, place.h or 640)
        elseif place.away then
            place.away = nil
            if place.x then r.ImGui_SetNextWindowPos(ctx, place.x, place.y) end
            r.ImGui_SetNextWindowSize(ctx, place.w or 920, place.h or 640)
        else
            r.ImGui_SetNextWindowSize(ctx, 920, 640, r.ImGui_Cond_FirstUseEver())
            r.ImGui_SetNextWindowSizeConstraints(ctx, 860, 480, 4000, 3000)
        end
        if not away and r.GetExtState("TK Screenshots", "show") ~= "" then
            r.DeleteExtState("TK Screenshots", "show", false)
            r.ImGui_SetNextWindowFocus(ctx)
        end
        colours(r.time_precise())
        r.ImGui_PushFont(ctx, F.text, 15)
        local colors, vars = push_style()
        local visible, open = r.ImGui_Begin(ctx, TITLE, true, flags)
        if visible then
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 6)
            if not away then
                local x, y = r.ImGui_GetWindowPos(ctx)
                if x <= OFF / 2 then place.away = true -- REAPER was closed during a picture
                else place.x, place.y = x, y place.w, place.h = r.ImGui_GetWindowSize(ctx) end
                if not page(no_js) then open = false end
            end
            r.ImGui_PopStyleVar(ctx)
            r.ImGui_End(ctx)
        end
        if frozen then area_window(frozen) end
        r.ImGui_PopStyleVar(ctx, vars)
        r.ImGui_PopStyleColor(ctx, colors)
        r.ImGui_PopFont(ctx)
        if away then open = true end
        if open then return r.defer(loop) end
        r.DeleteExtState("TK Screenshots", "window", false)
        if run then run.job:stop() end
        if told.on_close then told.on_close() end
    end
    r.defer(loop)
end

return W
end
