-- The drawing kit of the Machine page, the top bar and the transport.
--
-- Everything here draws at a place it is given, in screen pixels, instead of
-- wherever ImGui's cursor happens to be: these screens are laid out like an
-- instrument, and a label that moves because the one before it grew is how a
-- front panel stops being one. The mouse is caught by invisible buttons.
--
-- The look is the one TK GTR2MIDI and TK ChordGun have.

local r = reaper
local Theme = require("core.theme")

local S = {}

local ctx, dl
local widths, width_count = {}, 0
local heights = {}

-- Called once a frame, and again after every BeginChild: a draw list belongs to
-- the window it came from.
function S.use(context)
  ctx = context
  dl = r.ImGui_GetWindowDrawList(ctx)
  return Theme.colors
end

function S.clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end
local clamp = S.clamp

S.mix = Theme.mix

-- A colour with another opacity.
function S.fade(c, a)
  return (c & 0xFFFFFF00) | math.floor(clamp(a, 0, 1) * 255 + 0.5)
end

-- ---------------------------------------------------------------------------
-- Shapes
-- ---------------------------------------------------------------------------

function S.rect(x1, y1, x2, y2, c, rnd, corners)
  if x2 <= x1 or y2 <= y1 then return end
  r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, c, rnd or 0, corners or 0)
end

function S.frame(x1, y1, x2, y2, c, rnd, th)
  if x2 <= x1 or y2 <= y1 then return end
  r.ImGui_DrawList_AddRect(dl, x1 + 0.5, y1 + 0.5, x2 - 0.5, y2 - 0.5, c, rnd or 0, 0, th or 1)
end

function S.line(x1, y1, x2, y2, c, th)
  r.ImGui_DrawList_AddLine(dl, x1, y1, x2, y2, c, th or 1)
end

function S.disc(x, y, rad, c) r.ImGui_DrawList_AddCircleFilled(dl, x, y, rad, c) end
function S.ring(x, y, rad, c, th) r.ImGui_DrawList_AddCircle(dl, x, y, rad, c, 0, th or 1) end
function S.tri(a, b, c2, d, e, f, c) r.ImGui_DrawList_AddTriangleFilled(dl, a, b, c2, d, e, f, c) end

function S.arc(x, y, rad, from, to, c, th)
  if to <= from then return end
  r.ImGui_DrawList_PathArcTo(dl, x, y, rad, from, to, 0)
  r.ImGui_DrawList_PathStroke(dl, c, 0, th or 1)
end

function S.card(x, y, w, h)
  local C = Theme.colors
  S.rect(x, y, x + w, y + h, C.card_bg, 8)
  S.frame(x, y, x + w, y + h, C.card_border, 8)
end

function S.clip(x1, y1, x2, y2)
  r.ImGui_DrawList_PushClipRect(dl, x1, y1, math.max(x1, x2), math.max(y1, y2), true)
end
function S.unclip() r.ImGui_DrawList_PopClipRect(dl) end

-- ---------------------------------------------------------------------------
-- Text
-- ---------------------------------------------------------------------------

-- Everything measured so far, when the size of the window's contents changes.
function S.forget()
  widths, width_count, heights = {}, 0, {}
end

local function measure(key, s)
  local pushed = Theme.push_face(ctx, key)
  local w, h = r.ImGui_CalcTextSize(ctx, s)
  Theme.pop_font(ctx, pushed)
  return tonumber(w) or 0, tonumber(h) or 0
end

-- The height of a line. Measured rather than taken from the font size, which
-- means the line in one version of ReaImGui and the letter in the next.
function S.line_h(key)
  local h = heights[key]
  if not h then
    h = select(2, measure(key, "A"))
    if h <= 0 then h = Theme.font(key).size * 1.2 end
    heights[key] = h
  end
  return h
end

function S.tw(key, s)
  s = tostring(s or "")
  if s == "" then return 0 end
  local id = key .. "\1" .. s
  local w = widths[id]
  if not w then
    w = (measure(key, s))
    -- Every sample name that was ever on screen passes through here.
    if width_count > 4000 then widths, width_count = {}, 0 end
    widths[id], width_count = w, width_count + 1
  end
  return w
end

-- For the tests, which run several contexts in one Lua state.
function S.forget() widths, width_count, heights = {}, 0, {} end

function S.text(key, x, y, c, s)
  s = tostring(s or "")
  if s == "" then return end
  local f = Theme.font(key)
  if f and f.font and r.ImGui_DrawList_AddTextEx then
    r.ImGui_DrawList_AddTextEx(dl, f.font, f.size, x, y, c, s)
  else
    r.ImGui_DrawList_AddText(dl, x, y, c, s)
  end
end

-- Where a line starts when its capitals have to sit in the middle of a box.
function S.mid(key, y, h)
  local f = Theme.font(key)
  local m = f and f.metrics and f.metrics.mid or 0.5
  return math.floor(y + h / 2 - m * S.line_h(key) + 0.5)
end

-- Where a line starts when it has to stand on a given baseline: two sizes of
-- text next to each other line up on their feet, not on their middles.
function S.on_base(key, y)
  local f = Theme.font(key)
  local b = f and f.metrics and f.metrics.base or 0.8
  return math.floor(y - b * S.line_h(key) + 0.5)
end

-- Cut to fit, with dots, never inside a UTF-8 character.
local fits, fit_count = {}, 0
function S.fit(key, s, max_w)
  s = tostring(s or "")
  if max_w <= 0 then return "" end
  if S.tw(key, s) <= max_w then return s end
  local id = key .. "\1" .. math.floor(max_w) .. "\1" .. s
  local hit = fits[id]
  if hit then return hit end
  local lo, hi = 0, #s
  while lo < hi do
    local n = (lo + hi + 1) // 2
    if measure(key, s:sub(1, n) .. "..") <= max_w then lo = n else hi = n - 1 end
  end
  while lo > 0 and (s:byte(lo + 1) or 0) & 0xC0 == 0x80 do lo = lo - 1 end
  local out = lo > 0 and (s:sub(1, lo):gsub("%s+$", "") .. "..") or ""
  if fit_count > 2000 then fits, fit_count = {}, 0 end
  fits[id], fit_count = out, fit_count + 1
  return out
end

-- Left-aligned in a box, vertically centred, cut to fit when a width is given.
function S.label(key, x, y, h, c, s, max_w)
  if max_w then s = S.fit(key, s, max_w) end
  S.text(key, x, S.mid(key, y, h), c, s)
  return S.tw(key, s)
end

function S.centre(key, x, y, w, h, c, s, pad)
  s = S.fit(key, s, w - (pad or 0))
  S.text(key, math.floor(x + (w - S.tw(key, s)) / 2 + 0.5), S.mid(key, y, h), c, s)
end

function S.right(key, x, y, h, c, s)
  S.text(key, math.floor(x - S.tw(key, s) + 0.5), S.mid(key, y, h), c, s)
end

-- Several lines of running text, broken on spaces. Returns the height used.
function S.paragraph(key, x, y, w, c, s)
  local lh = S.line_h(key)
  local top = y
  for part in (tostring(s) .. "\n"):gmatch("(.-)\n") do
    local row = ""
    for word in part:gmatch("%S+") do
      local try = row == "" and word or (row .. " " .. word)
      if row ~= "" and S.tw(key, try) > w then
        S.text(key, x, y, c, row)
        y, row = y + lh, word
      else
        row = try
      end
    end
    S.text(key, x, y, c, row)
    y = y + lh
  end
  return y - top
end

-- ---------------------------------------------------------------------------
-- Icons, drawn in a box of 24 by 24
-- ---------------------------------------------------------------------------

function S.icon(name, x, y, size, c)
  local k = size / 24
  local th = math.max(1.2, 2 * k)
  local function L(a, b, d, e) S.line(x + a * k, y + b * k, x + d * k, y + e * k, c, th) end
  if name == "close" then L(6, 6, 18, 18) L(18, 6, 6, 18)
  elseif name == "pin" then
    L(8, 3, 16, 3) L(9, 3, 9, 10) L(15, 3, 15, 10) L(9, 10, 5, 15) L(15, 10, 19, 15) L(5, 15, 19, 15) L(12, 15, 12, 22)
  elseif name == "lock" or name == "unlock" then
    S.frame(x + 4 * k, y + 11 * k, x + 20 * k, y + 21 * k, c, 2 * k, th)
    local lift = name == "unlock" and 3 or 0
    S.arc(x + 12 * k, y + (8 - lift) * k, 4.5 * k, math.pi, 2 * math.pi, c, th)
    L(7.5, 8 - lift, 7.5, 11)
    if name == "lock" then L(16.5, 8, 16.5, 11) end
  elseif name == "sliders" then
    L(3, 6, 13, 6) L(17, 6, 21, 6) S.ring(x + 15 * k, y + 6 * k, 2 * k, c, th)
    L(3, 12, 7, 12) L(11, 12, 21, 12) S.ring(x + 9 * k, y + 12 * k, 2 * k, c, th)
    L(3, 18, 15, 18) L(19, 18, 21, 18) S.ring(x + 17 * k, y + 18 * k, 2 * k, c, th)
  elseif name == "search" then S.ring(x + 11 * k, y + 11 * k, 6.5 * k, c, th) L(16, 16, 20.5, 20.5)
  elseif name == "caret" then L(6, 9, 12, 15) L(12, 15, 18, 9)
  elseif name == "left" then L(15, 6, 9, 12) L(9, 12, 15, 18)
  elseif name == "right" then L(9, 6, 15, 12) L(15, 12, 9, 18)
  elseif name == "up" then L(6, 15, 12, 9) L(12, 9, 18, 15)
  elseif name == "down" then L(6, 9, 12, 15) L(12, 15, 18, 9)
  elseif name == "bin" then
    L(4, 7, 20, 7) L(9, 7, 9, 4) L(9, 4, 15, 4) L(15, 4, 15, 7) L(6, 7, 7, 20) L(7, 20, 17, 20) L(17, 20, 18, 7)
    L(10, 11, 10, 16) L(14, 11, 14, 16)
  elseif name == "plus" then L(6, 12, 18, 12) L(12, 6, 12, 18)
  elseif name == "dots" then for i = 0, 2 do S.disc(x + (6 + 6 * i) * k, y + 12 * k, 1.8 * k, c) end
  elseif name == "grid" then
    for gy = 0, 1 do for gx = 0, 1 do
      S.frame(x + (4 + 9 * gx) * k, y + (4 + 9 * gy) * k, x + (11 + 9 * gx) * k, y + (11 + 9 * gy) * k, c, 1.5 * k, th)
    end end
  elseif name == "steps" then -- four lanes of steps
    for i = 0, 2 do for j = 0, 3 do
      S.rect(x + (3 + j * 4.8) * k, y + (5 + i * 5.2) * k, x + (6.4 + j * 4.8) * k, y + (8.6 + i * 5.2) * k, c, 0.8 * k)
    end end
  elseif name == "panel" then -- a window with its right-hand column
    S.frame(x + 3 * k, y + 4 * k, x + 21 * k, y + 20 * k, c, 2 * k, th) L(14, 4, 14, 20)
  elseif name == "stop" then S.rect(x + 5 * k, y + 5 * k, x + 19 * k, y + 19 * k, c, 1.5 * k)
  elseif name == "record" then S.disc(x + 12 * k, y + 12 * k, 7 * k, c)
  elseif name == "play" then S.tri(x + 7 * k, y + 4 * k, x + 20 * k, y + 12 * k, x + 7 * k, y + 20 * k, c)
  elseif name == "undo" or name == "redo" then
    local function X(v) return name == "redo" and 24 - v or v end
    L(X(9), 5, X(4), 10) L(X(4), 10, X(9), 15) L(X(4), 10, X(14), 10)
    local px, py = 14, 10
    for i = 1, 6 do
      local a = -math.pi / 2 + i * math.pi / 6
      local nx, ny = 14 + 5 * math.cos(a), 15 + 5 * math.sin(a)
      L(X(px), py, X(nx), ny)
      px, py = nx, ny
    end
    L(X(14), 20, X(8), 20)
  elseif name == "loop" then
    L(4, 13, 4, 10) L(4, 10, 7, 7) L(7, 7, 19, 7) L(16, 4, 19, 7) L(19, 7, 16, 10)
    L(20, 11, 20, 14) L(20, 14, 17, 17) L(17, 17, 5, 17) L(8, 14, 5, 17) L(5, 17, 8, 20)
  elseif name == "insert" then L(12, 3, 12, 15) L(7, 10, 12, 15) L(12, 15, 17, 10) L(4, 21, 20, 21)
  elseif name == "dice" then
    S.frame(x + 3 * k, y + 3 * k, x + 21 * k, y + 21 * k, c, 4 * k, th)
    for _, p in ipairs({ { 8, 8 }, { 16, 8 }, { 12, 12 }, { 8, 16 }, { 16, 16 } }) do
      S.disc(x + p[1] * k, y + p[2] * k, 1.7 * k + 0.2, c)
    end
  elseif name == "speaker" then
    S.tri(x + 12 * k, y + 4 * k, x + 12 * k, y + 20 * k, x + 4 * k, y + 12 * k, c)
    S.rect(x + 3 * k, y + 9 * k, x + 8 * k, y + 15 * k, c, 0)
    S.arc(x + 12 * k, y + 12 * k, 5 * k, -0.9, 0.9, c, th)
    S.arc(x + 12 * k, y + 12 * k, 9 * k, -0.9, 0.9, c, th)
  end
end

-- ---------------------------------------------------------------------------
-- Controls
-- ---------------------------------------------------------------------------

function S.hit(id, x, y, w, h, flags)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local clicked = r.ImGui_InvisibleButton(ctx, id, math.max(1, w), math.max(1, h), flags or 0)
  return clicked, r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
end

function S.tip(s)
  if s and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, s) end
end

function S.right_clicked() return r.ImGui_IsItemClicked(ctx, 1) end

-- style: nil = plain, "on" = chosen, "fill" = the one thing to press,
-- "line" = outlined in the accent, "dim" = quiet until pointed at,
-- "off" = cannot be pressed now.
function S.pill(id, x, y, w, h, label, style, tip, key, icon)
  local C = Theme.colors
  local clicked, hov, act = S.hit(id, x, y, w, h)
  local bg, bd, fg = C.frame_bg, C.border, C.text
  if style == "fill" then
    bg = act and S.mix(C.accent, 0x000000FF, 0.12) or (hov and C.accent_hover or C.accent)
    bd, fg = bg, C.on_accent
  elseif style == "on" then
    bg, bd, fg = C.accent_dim, C.accent, C.accent
  elseif style == "line" then
    bg, bd, fg = hov and C.accent_dim or C.card_bg, C.accent, C.accent
  elseif style == "off" then
    fg, hov = C.text_faint, false
  elseif hov then
    bg, bd, fg = C.frame_hover, S.mix(C.border, C.text, 0.25), C.bright
  elseif style == "dim" then
    fg = C.text_dim
  end
  S.rect(x, y, x + w, y + h, bg, 6)
  S.frame(x, y, x + w, y + h, bd, 6)
  key = key or (style == "fill" and "bold" or "body")
  if icon then
    local size = math.floor(math.min(h * 0.56, 16))
    local tw = label ~= "" and S.tw(key, label) or 0
    local total = size + (tw > 0 and 6 + tw or 0)
    local ix = math.floor(x + (w - total) / 2 + 0.5)
    S.icon(icon, ix, math.floor(y + (h - size) / 2 + 0.5), size, fg)
    if tw > 0 then S.text(key, ix + size + 6, S.mid(key, y, h), fg, label) end
  elseif label ~= "" then
    S.centre(key, x, y, w, h, fg, label, 8)
  end
  S.tip(tip)
  return clicked and style ~= "off", hov
end

function S.iconbtn(id, x, y, size, icon, on, tip, colour)
  local C = Theme.colors
  local clicked, hov = S.hit(id, x, y, size, size)
  if on or hov then S.rect(x, y, x + size, y + size, on and C.seg_on or C.frame_bg, 6) end
  local isz = math.floor(size * 0.58)
  S.icon(icon, math.floor(x + (size - isz) / 2 + 0.5), math.floor(y + (size - isz) / 2 + 0.5), isz,
    colour or ((on or hov) and C.bright or C.text_dim))
  S.tip(tip)
  return clicked
end

-- items = { { label =, tip =, w = } }. Returns the number that was picked when
-- that changed, and the width.
function S.seg(id, x, y, h, items, selected, key)
  local C = Theme.colors
  key = key or "body"
  local total = 4
  for _, it in ipairs(items) do
    it.px = it.w or math.ceil(S.tw("bold", it.label) + 24)
    total = total + it.px
  end
  S.rect(x, y, x + total, y + h, C.well, 7)
  S.frame(x, y, x + total, y + h, C.border, 7)
  local cx, picked = x + 2, nil
  for i, it in ipairs(items) do
    local clicked, hov = S.hit(id .. i, cx, y + 2, it.px, h - 4)
    if i == selected then
      S.rect(cx, y + 2, cx + it.px, y + h - 2, C.seg_on, 5)
      S.centre(key == "body" and "bold" or key, cx, y, it.px, h, C.bright, it.label, 4)
    else
      S.centre(key, cx, y, it.px, h, hov and C.bright or C.text_dim, it.label, 4)
      if clicked then picked = i end
    end
    S.tip(it.tip)
    cx = cx + it.px
  end
  return picked, total
end

-- A button that says what is chosen and opens a list. `open` is the popup's id.
function S.drop(id, x, y, w, h, label, tip, key, dim)
  local C = Theme.colors
  local clicked, hov = S.hit(id, x, y, w, h)
  S.rect(x, y, x + w, y + h, hov and C.frame_hover or C.frame_bg, 6)
  S.frame(x, y, x + w, y + h, hov and S.mix(C.border, C.text, 0.25) or C.border, 6)
  S.label(key or "body", x + 10, y, h, dim and C.text_dim or C.text, label, w - 32)
  S.icon("caret", x + w - 20, y + (h - 12) / 2, 12, C.text_dim)
  S.tip(tip)
  if clicked then r.ImGui_OpenPopup(ctx, id .. "_list") end
  return clicked
end

-- The main window, from top to bottom: lists stay inside it.
local win_top, win_bottom
function S.window(y, h)
  win_top, win_bottom = y, y + h
end

local LIST_MAX = 460
local lists = {}

-- BeginPopup for S.drop, placed under its button, or above it when there is no
-- room below. Ends with ImGui_EndPopup.
function S.drop_list(id, x, y, w, h)
  local list = lists[id]
  if not list then
    -- A guess, for the first time it opens.
    list = { height = 300 }
    lists[id] = list
  end
  if r.ImGui_IsPopupOpen and not r.ImGui_IsPopupOpen(ctx, id .. "_list") then
    list.up = nil
    return false
  end
  local below = win_bottom and win_bottom - (y + h) - 12 or LIST_MAX
  local above = win_top and y - win_top - 12 or 0
  -- Settled once for as long as it is open, or it could jump to the other side.
  if list.up == nil then list.up = below < list.height and above > below end
  if list.up then
    r.ImGui_SetNextWindowPos(ctx, x, y - 4, 0, 0, 1)
  else
    r.ImGui_SetNextWindowPos(ctx, x, y + h + 4)
  end
  local most = math.min(LIST_MAX, math.max(120, list.up and above or below))
  if r.ImGui_SetNextWindowSizeConstraints then
    r.ImGui_SetNextWindowSizeConstraints(ctx, w, 0, 480, most)
  end
  if not r.ImGui_BeginPopup(ctx, id .. "_list") then return false end
  local _, now = r.ImGui_GetWindowSize(ctx)
  list.height = now >= most - 1 and LIST_MAX or now
  return true
end

function S.input(id, x, y, w, h, value, hint, pad_left)
  local C = Theme.colors
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local pushed = Theme.push_face(ctx, "body")
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), pad_left or 10, math.max(0, (h - S.line_h("body")) / 2))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.well)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), C.well)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), C.well)
  r.ImGui_SetNextItemWidth(ctx, math.max(1, w))
  local changed, next_value = r.ImGui_InputTextWithHint(ctx, id, hint or "", value or "")
  local active = r.ImGui_IsItemActive(ctx)
  r.ImGui_PopStyleColor(ctx, 3)
  r.ImGui_PopStyleVar(ctx, 1)
  Theme.pop_font(ctx, pushed)
  if active then S.frame(x, y, x + w, y + h, C.accent, 6) end
  return changed, next_value, active
end

local function fine()
  if not r.ImGui_GetKeyMods or not r.ImGui_Mod_Shift then return false end
  return (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0
end
S.fine = fine

-- Dragging is added up here: a value that only takes whole steps would
-- otherwise swallow every movement smaller than one.
local drag = { id = nil, at = 0 }

-- A knob over 0..1. `centre` is where its arc starts, for values that go both
-- ways. Returns the new position when it moved, and whether it is held.
-- Double-click asks for the reset: the second value is then "reset".
function S.knob(id, x, y, w, h, pos, label, value_text, opts)
  opts = opts or {}
  local C = Theme.colors
  local _, hov, act = S.hit(id, x, y, w, h)
  local out, why = nil, nil
  if not opts.off then
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      why, drag.id = "reset", nil
    elseif act then
      if drag.id ~= id then drag.id, drag.at = id, pos end
      local dx, dy = r.ImGui_GetMouseDelta(ctx)
      local move = ((tonumber(dx) or 0) - (tonumber(dy) or 0)) * (fine() and 0.001 or 0.006)
      if move ~= 0 then
        drag.at = clamp(drag.at + move, 0, 1)
        out = drag.at
      end
    elseif drag.id == id then
      drag.id = nil
    end
    if hov and not act then
      local wheel = tonumber((r.ImGui_GetMouseWheel(ctx))) or 0
      if wheel ~= 0 then out = clamp(pos + wheel * (opts.notch or 0.02), 0, 1) end
      S.wheel_used = true
    end
  end

  local rad = opts.radius or 16
  local cx, cy = x + w / 2, y + rad + 3
  local a0, a1 = math.pi * 0.75, math.pi * 2.25
  local shown = out or pos
  local at = a0 + (a1 - a0) * shown
  local from = a0 + (a1 - a0) * (opts.centre or 0)
  local live = opts.off and C.text_faint or (opts.colour or C.accent)
  S.arc(cx, cy, rad, a0, a1, C.step_a, 3)
  S.arc(cx, cy, rad, math.min(at, from), math.max(at, from), live, 3)
  S.disc(cx, cy, rad - 4.5, (hov or act) and C.frame_active or C.frame_hover)
  S.line(cx + math.cos(at) * (rad - 11), cy + math.sin(at) * (rad - 11),
    cx + math.cos(at) * (rad - 6), cy + math.sin(at) * (rad - 6), opts.off and C.text_faint or C.bright, 2)
  -- Pointing at a knob shows its value where its name is: there is no room for
  -- both under each, and the name is what you need before you touch it.
  local ty = cy + rad + 1
  S.centre("small", x, ty, w, 16, (hov or act) and C.bright or C.text_dim, (hov or act) and value_text or label)
  if hov and opts.tip then r.ImGui_SetTooltip(ctx, opts.tip) end
  return out, why, act
end

-- A value you drag sideways, scroll, or double-click back.
function S.dragval(id, x, y, w, h, value, lo, hi, text, tip, reset, speed, off)
  local C = Theme.colors
  local _, hov, act = S.hit(id, x, y, w, h)
  local out = nil
  if not off then
    if hov and reset and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      out, drag.id = reset, nil
    elseif act then
      if drag.id ~= id then drag.id, drag.at = id, value end
      local dx = tonumber((r.ImGui_GetMouseDelta(ctx))) or 0
      drag.at = clamp(drag.at + dx * (speed or (hi - lo) / 200) * (fine() and 0.2 or 1), lo, hi)
      out = drag.at
    else
      if drag.id == id then drag.id = nil end
      if hov then
        local wheel = tonumber((r.ImGui_GetMouseWheel(ctx))) or 0
        if wheel ~= 0 then out = clamp(value + wheel * math.max((hi - lo) / 100, speed or 0), lo, hi) end
        S.wheel_used = true
      end
    end
    if hov or act then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW()) end
  end
  S.rect(x, y, x + w, y + h, C.well, 6)
  local k = clamp((value - lo) / math.max(1e-9, hi - lo), 0, 1)
  if not off and k > 0 then
    S.clip(x, y, x + w * k, y + h)
    S.rect(x, y, x + w, y + h, (hov or act) and S.mix(C.accent_soft, C.accent, 0.2) or C.accent_dim, 6)
    S.unclip()
  end
  S.frame(x, y, x + w, y + h, act and C.accent or C.border, 6)
  S.centre("small", x, y, w, h, off and C.text_faint or C.text, text, 6)
  S.tip(tip)
  if out and out ~= value then return out end
end

-- The outline core/peaks.lua makes, as bars around a middle line.
-- `from` and `to` grey out what lies outside them.
function S.wave(points, n, x, y, w, h, c, dim, from, to)
  if not points or (n or 0) < 1 then return end
  local mid, half = y + h / 2, h / 2
  local bar = w / n
  for i = 1, n do
    local v = clamp(points[i] or 0, 0, 1)
    local len = math.max(0.5, v * half)
    local at = (i - 0.5) / n
    local bx = x + (i - 1) * bar
    local inside = (not from or at >= from) and (not to or at <= to)
    r.ImGui_DrawList_AddRectFilled(dl, bx, mid - len, bx + math.max(1, bar - (bar >= 3 and 1 or 0)), mid + len,
      inside and c or dim or c)
  end
end

-- Keeps ImGui's idea of the window size in step with what was drawn by hand.
-- Without it a child ends at its last invisible button.
function S.finish(x, y, w, h)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_Dummy(ctx, math.max(1, w), math.max(1, h))
end

return S
