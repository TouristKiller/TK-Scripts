-- Decor for TK Transport (added in 2.3.0): ready-made decorative elements that are
-- custom buttons of their own kind (button.decor = kind id). They are drawn here
-- with the draw list, so they stay sharp at any size, never react to a click and
-- follow TK Theme where that makes sense. Wood and label tape keep their own look.
--
-- Button fields: decor (kind id), decor_style (1-based), decor_text, decor_ghost,
-- decor_gloss, decor_bezel (0 none / 1 thin / 2 bezel), decor_screws, decor_count,
-- decor_lit, decor_theme (false = own colours while following TK Theme), plus the
-- usual width, height, position, z_order, visible, group and draw_behind (nil = behind).
--
-- Kinds marked `live` (VU meter, LED strip) are not offered as decor: they only mean
-- something when they move, so the Displays on the Transport side draw them with
-- live values: vu_value (needle, 0..1 of the arc; Decor.VUPos turns dB into it),
-- vu_peak (peak lamp), vu_label; led_lit (list of booleans), led_cols (list of
-- RGBA), led_labels (list of strings).
local r = reaper
local Decor = { gallery_open = false }

-- where a level in VU (dB, 0 VU = the reference) sits on the VU arc, 0..1.
-- A VU needle moves with the voltage, so the scale runs -20 .. +3 like a real meter.
local VU_LO, VU_HI = 10 ^ (-20 / 20), 10 ^ (3 / 20)
function Decor.VUPos(db)
  db = tonumber(db)
  if not db or db ~= db or db < -200 then return 0 end
  local p = (10 ^ (math.min(db, 20) / 20) - VU_LO) / (VU_HI - VU_LO)
  return math.max(0, math.min(1, p))
end

---------------------------------------------------------------- colours
local function rgba(rgb, a) return ((rgb & 0xFFFFFF) << 8) | (a or 0xFF) end
local function alpha(c, a) return (c & 0xFFFFFF00) | (a & 0xFF) end
-- f > 0 lightens toward white, f < 0 darkens toward black
local function shade(c, f)
  local function m(v)
    if f >= 0 then return math.floor(v + (255 - v) * f + 0.5) end
    return math.floor(v * (1 + f) + 0.5)
  end
  return (m(c >> 24 & 0xFF) << 24) | (m(c >> 16 & 0xFF) << 16) | (m(c >> 8 & 0xFF) << 8) | (c & 0xFF)
end
local function luma(c) return (0.299 * (c >> 24 & 0xFF) + 0.587 * (c >> 16 & 0xFF) + 0.114 * (c >> 8 & 0xFF)) / 255 end
-- a palette role as RGBA, nil when not following
local function role(pal, key, fallback)
  local v = pal and pal[key]
  if v then return rgba(v) end
  return fallback
end

---------------------------------------------------------------- text
-- the font of the text on an element: b.decor_font (nil = Courier New) in bold
-- unless b.decor_font_bold is false (added in 2.3.1; before that always Courier New bold)
Decor.DEFAULT_FONT = "Courier New"
local fonts = {}
local function mono(ctx, b)
  local name = b and type(b.decor_font) == "string" and b.decor_font ~= "" and b.decor_font or Decor.DEFAULT_FONT
  local bold = not (b and b.decor_font_bold == false)
  local per_ctx = fonts[ctx]
  if not per_ctx then per_ctx = {}; fonts[ctx] = per_ctx end
  local key = name .. (bold and "|b" or "|r")
  local f = per_ctx[key]
  if not f then
    local flags = bold and r.ImGui_FontFlags_Bold and r.ImGui_FontFlags_Bold() or 0
    f = r.ImGui_CreateFont(name, flags)
    r.ImGui_Attach(ctx, f)
    per_ctx[key] = f
  end
  return f
end
-- the biggest size (at most max_h) at which str fits in max_w; nil when even the
-- smallest readable size (6 px) does not fit, so the text is left out
local function fit_size(ctx, font, str, max_w, max_h)
  local size = math.floor(max_h)
  if size < 6 or max_w <= 0 then return nil end
  r.ImGui_PushFont(ctx, font, size)
  local w = r.ImGui_CalcTextSize(ctx, str)
  r.ImGui_PopFont(ctx)
  if w > max_w and w > 0 then size = math.floor(size * max_w / w) end
  if size < 6 then return nil end
  return size
end
local function text_at(ctx, dl, font, size, str, cx, cy, col)
  r.ImGui_PushFont(ctx, font, size)
  local w, h = r.ImGui_CalcTextSize(ctx, str)
  r.ImGui_DrawList_AddText(dl, cx - w / 2, cy - h / 2, col, str)
  r.ImGui_PopFont(ctx)
end
-- "12:34.5" -> "88:88.8", for the unlit segments
local function ghost_of(str) return (str:gsub("[^%s:%.,%-]", "8")) end

---------------------------------------------------------------- shared parts
local function screw(dl, cx, cy, rad, base, kind)
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, shade(base, -0.55))
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad * 0.84, base)
  r.ImGui_DrawList_AddCircleFilled(dl, cx - rad * 0.22, cy - rad * 0.22, rad * 0.45, alpha(0xFFFFFFFF, 0x26))
  local dark, t = shade(base, -0.65), math.max(1, rad * 0.22)
  local s = rad * 0.6
  if kind == 3 then
    r.ImGui_DrawList_AddNgonFilled(dl, cx, cy, rad * 0.4, dark, 6)
  elseif kind == 2 then
    local dx, dy = s * 0.87, s * 0.5
    r.ImGui_DrawList_AddLine(dl, cx - dx, cy - dy, cx + dx, cy + dy, dark, t)
  else
    local dx, dy = s * 0.94, s * 0.34
    r.ImGui_DrawList_AddLine(dl, cx - dx, cy - dy, cx + dx, cy + dy, dark, t)
    r.ImGui_DrawList_AddLine(dl, cx + dy, cy - dx, cx - dy, cy + dx, dark, t)
  end
end

-- a screen: frame, face, unlit segments, text, gloss. Returns nothing.
local function screen(ctx, dl, x1, y1, x2, y2, b, face, ink, opts)
  local w, h = x2 - x1, y2 - y1
  local bez = b.decor_bezel or 2
  local t = bez == 2 and math.max(2, math.floor(math.min(w, h) * 0.1)) or (bez == 1 and math.max(1, math.floor(math.min(w, h) * 0.04)) or 0)
  local rnd = math.min(6, math.min(w, h) * 0.14)
  if t > 0 then
    r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, 0x121314FF, rnd)
    if bez == 2 then r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, 0x4A4C50FF, rnd, 0, 1) end
  end
  local sx1, sy1, sx2, sy2 = x1 + t, y1 + t, x2 - t, y2 - t
  if sx2 - sx1 < 2 or sy2 - sy1 < 2 then return end
  local srnd = math.max(0, rnd - t * 0.5)
  r.ImGui_DrawList_AddRectFilled(dl, sx1, sy1, sx2, sy2, face, srnd)
  -- the face sits a little deeper than the frame
  r.ImGui_DrawList_AddLine(dl, sx1 + srnd, sy1 + 0.5, sx2 - srnd, sy1 + 0.5, alpha(0x000000FF, 0x66), 1)
  local str = b.decor_text or ""
  local font = str ~= "" and mono(ctx, b) or nil
  local size = font and fit_size(ctx, font, opts.ghost_text and ghost_of(str) or str, (sx2 - sx1) * 0.88, (sy2 - sy1) * 0.72)
  if size then
    local cx, cy = (sx1 + sx2) / 2, (sy1 + sy2) / 2
    if b.decor_ghost ~= false and opts.ghost_text then
      text_at(ctx, dl, font, size, ghost_of(str), cx, cy, alpha(ink, luma(face) > 0.5 and 0x18 or 0x22))
    end
    if opts.glow then
      local halo = alpha(ink, 0x38)
      text_at(ctx, dl, font, size, str, cx - 1, cy, halo)
      text_at(ctx, dl, font, size, str, cx + 1, cy, halo)
      text_at(ctx, dl, font, size, str, cx, cy - 1, halo)
      text_at(ctx, dl, font, size, str, cx, cy + 1, halo)
    end
    text_at(ctx, dl, font, size, str, cx, cy, ink)
  end
  if b.decor_gloss ~= false then
    r.ImGui_DrawList_AddRectFilled(dl, sx1, sy1, sx2, sy1 + (sy2 - sy1) * 0.45, alpha(0xFFFFFFFF, 0x10), srnd, r.ImGui_DrawFlags_RoundCornersTop())
  end
end

-- a flat panel with a lit top edge and a shadowed bottom edge
local function panel(dl, x1, y1, x2, y2, fill, rnd)
  r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, fill, rnd)
  r.ImGui_DrawList_AddLine(dl, x1 + rnd, y1 + 1, x2 - rnd, y1 + 1, shade(fill, 0.22), 1)
  r.ImGui_DrawList_AddLine(dl, x1 + rnd, y2 - 1, x2 - rnd, y2 - 1, shade(fill, -0.35), 1)
  r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, shade(fill, -0.5), rnd, 0, 1)
end

---------------------------------------------------------------- the elements
-- each: id, name, group, w, h (default size), styles, text (default), uses = { ... },
-- draw(ctx, dl, x1, y1, x2, y2, b, pal). `themed` = follows TK Theme.
local KINDS = {
  { id = "lcd", name = "LCD", group = "Screens", w = 160, h = 48, text = "", themed = true,
    styles = { "Green", "Blue", "Amber", "Grey" }, uses = { text = true, ghost = true, gloss = true, bezel = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local faces = { { 0x1D3A22FF, 0x9FF0A0FF }, { 0x0F1F3AFF, 0x7FC4FFFF }, { 0x2D1D08FF, 0xFFB84DFF }, { 0xC9CEB8FF, 0x20261CFF } }
      local f = faces[b.decor_style or 1] or faces[1]
      screen(ctx, dl, x1, y1, x2, y2, b, role(pal, "glass", f[1]), role(pal, "accent", f[2]), { ghost_text = true })
    end },
  { id = "led", name = "LED display", group = "Screens", w = 140, h = 44, text = "", themed = true,
    styles = { "Amber", "Red", "Green", "Blue" }, uses = { text = true, ghost = true, gloss = true, bezel = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local faces = { { 0x1E1206FF, 0xFFB84DFF }, { 0x1E0808FF, 0xFF4A3DFF }, { 0x081E0CFF, 0x5CFF7AFF }, { 0x08121EFF, 0x5CB8FFFF } }
      local f = faces[b.decor_style or 1] or faces[1]
      screen(ctx, dl, x1, y1, x2, y2, b, role(pal, "base", f[1]), role(pal, "accent", f[2]), { ghost_text = true, glow = true })
    end },
  { id = "glass", name = "Glass", group = "Screens", w = 180, h = 50, text = "", themed = true,
    styles = { "Dark", "Blue", "Smoke" }, uses = { text = true, gloss = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local fills = { 0x0F1C24FF, 0x10243CFF, 0x1A1A1CFF }
      local fill = role(pal, "glass", fills[b.decor_style or 1] or fills[1])
      local w, h = x2 - x1, y2 - y1
      local rnd = math.min(8, math.min(w, h) * 0.16)
      r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, alpha(fill, 0xEE), rnd)
      if b.decor_gloss ~= false then
        r.ImGui_DrawList_PushClipRect(dl, x1, y1, x2, y2, true)
        r.ImGui_DrawList_AddTriangleFilled(dl, x1, y1, x1 + w * 0.55, y1, x1, y1 + h * 1.1, alpha(0xFFFFFFFF, 0x0E))
        r.ImGui_DrawList_PopClipRect(dl)
      end
      r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, shade(fill, 0.28), rnd, 0, 1)
      r.ImGui_DrawList_AddLine(dl, x1 + rnd, y1 + 1, x2 - rnd, y1 + 1, alpha(0xFFFFFFFF, 0x30), 1)
      local str = b.decor_text or ""
      if str ~= "" then
        local font = mono(ctx, b)
        local size = fit_size(ctx, font, str, w * 0.88, h * 0.6)
        if size then text_at(ctx, dl, font, size, str, (x1 + x2) / 2, (y1 + y2) / 2, role(pal, "text", shade(fill, 0.7))) end
      end
    end },
  { id = "vu", name = "VU meter", group = "Screens", w = 110, h = 70, themed = true, live = true,
    styles = { "Cream", "Black", "Amber" }, uses = { bezel = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local looks = { { 0xEFE6CCFF, 0x3A2F1AFF }, { 0x1A1A1AFF, 0xD8D8D8FF }, { 0xF2C56AFF, 0x3A2600FF } }
      local lk = looks[b.decor_style or 1] or looks[1]
      local face, ink, red = role(pal, "raised", lk[1]), role(pal, "text", lk[2]), role(pal, "danger", 0xC03030FF)
      local bez = b.decor_bezel or 2
      local t = bez == 2 and math.max(2, math.floor(math.min(x2 - x1, y2 - y1) * 0.08)) or (bez == 1 and 1 or 0)
      local rnd = math.min(6, (y2 - y1) * 0.1)
      if t > 0 then r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, 0x121314FF, rnd) end
      local fx1, fy1, fx2, fy2 = x1 + t, y1 + t, x2 - t, y2 - t
      if fx2 - fx1 < 4 or fy2 - fy1 < 4 then return end
      r.ImGui_DrawList_AddRectFilled(dl, fx1, fy1, fx2, fy2, face, math.max(0, rnd - t * 0.5))
      local w, h = fx2 - fx1, fy2 - fy1
      local cx, cy = (fx1 + fx2) / 2, fy2 - h * 0.12
      local rad = math.max(2, math.min(w * 0.44, h * 0.78))
      local a1, a2 = math.rad(-150), math.rad(-30)
      local th = math.max(1, rad * 0.03)
      local zero = Decor.VUPos(0)
      r.ImGui_DrawList_PathArcTo(dl, cx, cy, rad, a1, a1 + (a2 - a1) * zero, 24)
      r.ImGui_DrawList_PathStroke(dl, ink, 0, th)
      r.ImGui_DrawList_PathArcTo(dl, cx, cy, rad, a1 + (a2 - a1) * zero, a2, 12)
      r.ImGui_DrawList_PathStroke(dl, red, 0, th * 2.2)
      -- the marks of a real VU scale: -20 -10 -7 -5 -3 -2 -1 0 +1 +2 +3
      for _, db in ipairs({ -20, -10, -7, -5, -3, -2, -1, 0, 1, 2, 3 }) do
        local a = a1 + (a2 - a1) * Decor.VUPos(db)
        local major = db == -20 or db == -10 or db == -5 or db == 0 or db == 3
        local len = major and rad * 0.14 or rad * 0.08
        local col = db >= 0 and red or ink
        r.ImGui_DrawList_AddLine(dl, cx + math.cos(a) * rad, cy + math.sin(a) * rad,
          cx + math.cos(a) * (rad + len), cy + math.sin(a) * (rad + len), col, th)
      end
      local v = tonumber(b.vu_value) or 0.42
      if v ~= v then v = 0 end -- NaN
      v = math.max(-0.03, math.min(1.04, v)) -- the needle rests just past the ends
      local na = a1 + (a2 - a1) * v
      r.ImGui_DrawList_AddLine(dl, cx, cy, cx + math.cos(na) * rad * 1.08, cy + math.sin(na) * rad * 1.08, ink, math.max(1, th * 0.9))
      r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, math.max(2, rad * 0.07), ink)
      local font = mono(ctx, b)
      local label = b.vu_label or "VU"
      local vs = label ~= "" and fit_size(ctx, font, label, rad * 0.8, rad * 0.26)
      if vs then text_at(ctx, dl, font, vs, label, cx, cy - rad * 0.42, ink) end
      if b.vu_peak ~= nil and w >= 20 and h >= 16 then
        local pr = math.max(1.5, math.min(w, h) * 0.045)
        local px, py = fx2 - pr * 2.4, fy1 + pr * 2.4
        if b.vu_peak then
          r.ImGui_DrawList_AddCircleFilled(dl, px, py, pr * 1.8, alpha(red, 0x40))
          r.ImGui_DrawList_AddCircleFilled(dl, px, py, pr, red)
        else
          r.ImGui_DrawList_AddCircleFilled(dl, px, py, pr, shade(red, -0.65))
        end
      end
      r.ImGui_DrawList_AddRectFilled(dl, fx1, fy1, fx2, fy1 + h * 0.4, alpha(0xFFFFFFFF, 0x0C), math.max(0, rnd - t * 0.5), r.ImGui_DrawFlags_RoundCornersTop())
    end },

  { id = "plate", name = "Plate", group = "Panels", w = 320, h = 90, themed = true,
    styles = { "Black", "Silver", "Gunmetal", "White" }, uses = { screws = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local fills = { 0x2A2B2EFF, 0xA9ABAFFF, 0x4A4E54FF, 0xE4E4E2FF }
      local fill = role(pal, "panel", fills[b.decor_style or 1] or fills[1])
      local m = math.min(x2 - x1, y2 - y1)
      local rnd = math.min(8, m * 0.1)
      panel(dl, x1, y1, x2, y2, fill, rnd)
      if b.decor_screws ~= false and m >= 14 then
        local rad = math.max(2.5, math.min(7, m * 0.06))
        local in_ = rad * 2.2
        local sc = role(pal, "soft", shade(fill, luma(fill) > 0.5 and -0.25 or 0.25))
        for _, p in ipairs({ { x1 + in_, y1 + in_ }, { x2 - in_, y1 + in_ }, { x1 + in_, y2 - in_ }, { x2 - in_, y2 - in_ } }) do
          screw(dl, p[1], p[2], rad, sc, 1)
        end
      end
    end },
  { id = "well", name = "Inset well", group = "Panels", w = 200, h = 60, themed = true,
    styles = { "Dark", "Mid", "Light" }, uses = {},
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local fills = { 0x18191BFF, 0x2E3034FF, 0x55585DFF }
      local fill = role(pal, "base", fills[b.decor_style or 1] or fills[1])
      local rnd = math.min(6, math.min(x2 - x1, y2 - y1) * 0.12)
      r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, fill, rnd)
      local dark, lit = shade(fill, -0.55), shade(fill, 0.3)
      r.ImGui_DrawList_AddLine(dl, x1 + rnd, y1 + 1, x2 - rnd, y1 + 1, dark, 2)
      r.ImGui_DrawList_AddLine(dl, x1 + 1, y1 + rnd, x1 + 1, y2 - rnd, dark, 2)
      r.ImGui_DrawList_AddLine(dl, x1 + rnd, y2 - 0.5, x2 - rnd, y2 - 0.5, lit, 1)
      r.ImGui_DrawList_AddLine(dl, x2 - 0.5, y1 + rnd, x2 - 0.5, y2 - rnd, lit, 1)
    end },
  { id = "brushed", name = "Brushed metal", group = "Panels", w = 300, h = 80, themed = true,
    styles = { "Silver", "Dark", "Gold" }, uses = { screws = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local fills = { 0xA9ABAFFF, 0x55585DFF, 0xB9975BFF }
      local fill = role(pal, "soft", fills[b.decor_style or 1] or fills[1])
      local m = math.min(x2 - x1, y2 - y1)
      local rnd = math.min(6, m * 0.08)
      r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, fill, rnd)
      r.ImGui_DrawList_PushClipRect(dl, x1 + 1, y1 + 1, x2 - 1, y2 - 1, true)
      local y, k = y1 + 1, 0
      while y < y2 - 1 do
        k = k + 1
        local n = (k * 7919) % 23 -- a fixed pattern, so it does not shimmer
        local col = (n % 2 == 0) and alpha(0xFFFFFFFF, 0x08 + n) or alpha(0x000000FF, 0x06 + n // 2)
        r.ImGui_DrawList_AddLine(dl, x1, y, x2, y, col, 1)
        y = y + 2
      end
      r.ImGui_DrawList_PopClipRect(dl)
      r.ImGui_DrawList_AddLine(dl, x1 + rnd, y1 + 1, x2 - rnd, y1 + 1, shade(fill, 0.35), 1)
      r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, shade(fill, -0.45), rnd, 0, 1)
      if b.decor_screws == true and m >= 14 then
        local rad = math.max(2.5, math.min(7, m * 0.06))
        local in_ = rad * 2.2
        for _, p in ipairs({ { x1 + in_, y1 + in_ }, { x2 - in_, y1 + in_ }, { x1 + in_, y2 - in_ }, { x2 - in_, y2 - in_ } }) do
          screw(dl, p[1], p[2], rad, shade(fill, -0.15), 3)
        end
      end
    end },
  { id = "wood", name = "Wood", group = "Panels", w = 40, h = 120,
    styles = { "Walnut", "Oak", "Cherry", "Ebony" }, uses = {},
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local fills = { 0x6B4226FF, 0xA87B4FFF, 0x8A3B24FF, 0x2E2018FF }
      local fill = fills[b.decor_style or 1] or fills[1]
      local w, h = x2 - x1, y2 - y1
      local rnd = math.min(4, math.min(w, h) * 0.08)
      r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, fill, rnd)
      -- the grain runs along the long side
      local along_x = w >= h
      local len, across = along_x and w or h, along_x and h or w
      local lines = math.max(3, math.floor(across / 5))
      r.ImGui_DrawList_PushClipRect(dl, x1, y1, x2, y2, true)
      for k = 1, lines do
        local base = (k - 0.5) / lines * across
        local amp = across / lines * 0.45
        local ph, fr = k * 1.7, (2 + (k % 3)) * math.pi / math.max(1, len)
        local col = (k % 3 == 0) and alpha(shade(fill, 0.14), 0x90) or alpha(shade(fill, -0.3), 0x90)
        local steps = math.max(4, math.floor(len / 8))
        for s = 0, steps do
          local p = s / steps * len
          local q = base + math.sin(p * fr + ph) * amp
          if along_x then r.ImGui_DrawList_PathLineTo(dl, x1 + p, y1 + q) else r.ImGui_DrawList_PathLineTo(dl, x1 + q, y1 + p) end
        end
        r.ImGui_DrawList_PathStroke(dl, col, 0, 1)
      end
      r.ImGui_DrawList_PopClipRect(dl)
      r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, shade(fill, -0.45), rnd, 0, 1)
    end },

  { id = "screw", name = "Screw", group = "Details", w = 16, h = 16, themed = true,
    styles = { "Phillips", "Slot", "Hex" }, uses = {},
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local rad = math.max(1.5, math.min(x2 - x1, y2 - y1) / 2 - 0.5)
      screw(dl, (x1 + x2) / 2, (y1 + y2) / 2, rad, role(pal, "soft", 0x8A8C90FF), b.decor_style or 1)
    end },
  { id = "ledstrip", name = "LED strip", group = "Details", w = 90, h = 22, themed = true, live = true,
    styles = { "Red", "Green", "Amber", "Blue" }, uses = { leds = true, bezel = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local cols = { 0xE24B4AFF, 0x4CD964FF, 0xFFB84DFF, 0x4A9CFFFF }
      local col = role(pal, "accent", cols[b.decor_style or 1] or cols[1])
      local w, h = x2 - x1, y2 - y1
      local along_x = w >= h
      local len, across = along_x and w or h, along_x and h or w
      if (b.decor_bezel or 1) ~= 0 then
        r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, 0x1B1C1EFF, math.min(5, across * 0.3))
      end
      local n = math.max(1, math.min(32, math.floor(b.decor_count or 4)))
      local lit = math.max(0, math.min(n, math.floor(b.decor_lit or 1)))
      local step = len / n
      local labels = along_x and type(b.led_labels) == "table" and b.led_labels or nil
      local font = labels and mono(ctx, b) or nil
      local rad = math.max(1, math.min(across * 0.3, step * 0.32))
      if labels then rad = math.max(1, math.min(across * 0.26, step * 0.14)) end
      for k = 1, n do
        local p = (k - 0.5) * step
        local cx, cy = along_x and (x1 + p) or (x1 + across / 2), along_x and (y1 + across / 2) or (y1 + p)
        local lab = labels and labels[k]
        local size = lab and lab ~= "" and fit_size(ctx, font, lab, step - rad * 4.2, across * 0.55)
        if size then cx = x1 + (k - 1) * step + rad * 1.9 end -- LED at the left of its cell, label after it
        local on
        if type(b.led_lit) == "table" then on = b.led_lit[k] and true or false else on = k <= lit end
        local c = (type(b.led_cols) == "table" and b.led_cols[k]) or col
        if on then
          r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad * 1.7, alpha(c, 0x30))
          r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, c)
          r.ImGui_DrawList_AddCircleFilled(dl, cx - rad * 0.3, cy - rad * 0.3, rad * 0.35, alpha(0xFFFFFFFF, 0x70))
        else
          r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, shade(c, -0.72))
        end
        if size then
          r.ImGui_PushFont(ctx, font, size)
          local _, th = r.ImGui_CalcTextSize(ctx, lab)
          r.ImGui_DrawList_AddText(dl, cx + rad * 1.9, cy - th / 2, on and (b.led_text or 0xE8E8E8FF) or (b.led_dim or 0x8A8C90FF), lab)
          r.ImGui_PopFont(ctx)
        end
      end
    end },
  { id = "groove", name = "Groove", group = "Details", w = 200, h = 6, themed = true,
    styles = { "Dark", "Light" }, uses = {},
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local looks = { { 0x151617FF, 0x3C3E42FF }, { 0x6A6C70FF, 0xE0E0E0FF } }
      local lk = looks[b.decor_style or 1] or looks[1]
      local dark, lit = lk[1], lk[2]
      if pal then dark, lit = shade(role(pal, "panel", dark), -0.5), shade(role(pal, "panel", lit), 0.18) end
      if x2 - x1 >= y2 - y1 then
        local y = math.floor((y1 + y2) / 2)
        r.ImGui_DrawList_AddLine(dl, x1, y, x2, y, dark, 2)
        r.ImGui_DrawList_AddLine(dl, x1, y + 1.5, x2, y + 1.5, lit, 1)
      else
        local x = math.floor((x1 + x2) / 2)
        r.ImGui_DrawList_AddLine(dl, x, y1, x, y2, dark, 2)
        r.ImGui_DrawList_AddLine(dl, x + 1.5, y1, x + 1.5, y2, lit, 1)
      end
    end },
  { id = "tape", name = "Label tape", group = "Details", w = 150, h = 22, text = "STUDIO A",
    styles = { "Cream", "White", "Black", "Red", "Yellow" }, uses = { text = true },
    draw = function(ctx, dl, x1, y1, x2, y2, b, pal)
      local looks = { { 0xE9DFC4FF, 0x4A3F2AFF }, { 0xF2F2F0FF, 0x222222FF }, { 0x1A1A1AFF, 0xF0F0F0FF },
        { 0xB52A2AFF, 0xFFFFFFFF }, { 0xE8C23AFF, 0x2A2208FF } }
      local style = b.decor_style or 1
      local lk = looks[style] or looks[1]
      r.ImGui_DrawList_AddRectFilled(dl, x1 + 1, y1 + 1, x2 + 1, y2 + 1, alpha(0x000000FF, 0x50), 2)
      r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, lk[1], 2)
      r.ImGui_DrawList_AddLine(dl, x1 + 2, y1 + 0.5, x2 - 2, y1 + 0.5, shade(lk[1], 0.25), 1)
      local str = b.decor_text or ""
      local font = str ~= "" and mono(ctx, b) or nil
      local size = font and fit_size(ctx, font, str, (x2 - x1) * 0.9, (y2 - y1) * 0.72)
      if size then
        local cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
        if style == 3 or style == 4 then -- embossed tape: the letters are pressed out
          text_at(ctx, dl, font, size, str, cx + 1, cy + 1, shade(lk[1], -0.5))
        end
        text_at(ctx, dl, font, size, str, cx, cy, lk[2])
      end
    end },
}
local BY_ID = {}
for i, k in ipairs(KINDS) do k.order = i; BY_ID[k.id] = k end
Decor.KINDS = KINDS
Decor.GROUPS = { "Screens", "Panels", "Details" }

function Decor.Kind(id) return BY_ID[id] end

-- the size a decor button is drawn at when it has no size of its own
function Decor.DefaultSize(id)
  local k = BY_ID[id]
  if not k then return 60, 30 end
  return k.w, k.h
end

-- draws one decor element in the rect; pal = the TK Theme palette or nil
function Decor.Draw(ctx, dl, x1, y1, x2, y2, b, pal)
  local k = BY_ID[b.decor]
  if not k or x2 - x1 < 1 or y2 - y1 < 1 then return false end
  if not k.themed or b.decor_theme == false then pal = nil end
  k.draw(ctx, dl, x1, y1, x2, y2, b, pal)
  return true
end

-- makes `button` (fresh from CreateNewButton) a decor element of kind `id`
function Decor.Apply(button, id)
  local k = BY_ID[id]
  if not k then return button end
  button.decor = id
  button.name = k.name
  button.width, button.height = k.w, k.h
  button.decor_style = 1
  button.decor_text = k.text
  button.show_border = false
  button.draw_behind = true
  if k.uses.leds then button.decor_count, button.decor_lit = 4, 1 end
  if id == "ledstrip" then button.decor_bezel = 1 end
  return button
end

---------------------------------------------------------------- editor
-- Font and Bold rows (2.3.1). name nil = Courier New, bold nil = bold.
-- on_change(name, bold) gets nil back for the defaults, so nothing new is saved
-- until something is chosen. Decor.font_combo(ctx, id, current, on_pick) is set by
-- TK_TRANSPORT.lua (its font list, with the system fonts); without it a short list.
local FALLBACK_FONTS = { "Courier New", "Consolas", "Arial", "Verdana", "Tahoma", "Segoe UI", "Impact" }
-- keys (optional): { font_key, bold_key } for the changed dots of the Settings window
function Decor.FontRows(ctx, SUI, id, name, bold, on_change, keys)
  local cur = type(name) == "string" and name ~= "" and name or Decor.DEFAULT_FONT
  local function pick(new)
    if new == Decor.DEFAULT_FONT then new = nil end
    on_change(new, bold)
  end
  local w = SUI.row(ctx, "Font", "Courier New is the classic display look", keys and { { keys[1], Decor.DEFAULT_FONT } } or nil)
  if Decor.font_combo then
    if type(w) == "number" then r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 52)) end -- room for Sys
    Decor.font_combo(ctx, "##" .. id .. "_font", cur, pick)
  elseif r.ImGui_BeginCombo(ctx, "##" .. id .. "_font", cur) then
    for _, f in ipairs(FALLBACK_FONTS) do
      if r.ImGui_Selectable(ctx, f .. "##" .. id .. "_font_" .. f, f == cur) then pick(f) end
    end
    r.ImGui_EndCombo(ctx)
  end
  SUI.row(ctx, "Bold", nil, keys and { { keys[2], true } } or nil)
  local rv, v = r.ImGui_Checkbox(ctx, "##" .. id .. "_font_bold", bold ~= false)
  if rv then
    local nb -- nil = bold (the default), false = regular
    if not v then nb = false end
    on_change(name, nb)
  end
end

-- the Decor card of the button editor. SUI = SettingsUI, save() saves the buttons.
-- Returns true when the button was deleted.
function Decor.EditorCard(ctx, SUI, button, save, delete)
  local k = BY_ID[button.decor] or KINDS[1]
  local rv
  if not SUI.begin_card(ctx, "Decor", "be_decor") then return false end
  SUI.row(ctx, "Visible")
  rv, button.visible = r.ImGui_Checkbox(ctx, "##decor_visible", button.visible ~= false)
  if rv then save() end
  SUI.row(ctx, "Name", "Only shown in the button list")
  local rvn, name = r.ImGui_InputText(ctx, "##decor_name", button.name or k.name)
  if rvn then button.name = name; save() end

  SUI.row(ctx, "Element")
  if r.ImGui_BeginCombo(ctx, "##decor_kind", k.name) then
    for _, g in ipairs(Decor.GROUPS) do
      r.ImGui_SeparatorText(ctx, g)
      for _, kk in ipairs(KINDS) do
        if kk.group == g and (not kk.live or kk.id == k.id) and r.ImGui_Selectable(ctx, kk.name .. "##decor_kind_" .. kk.id, kk.id == k.id) then
          if kk.id ~= k.id then
            button.decor = kk.id
            button.decor_style = 1
            if kk.text and (button.decor_text == nil or button.decor_text == "" or button.decor_text == k.text) then button.decor_text = kk.text end
            if kk.uses.leds and not button.decor_count then button.decor_count, button.decor_lit = 4, 1 end
            if button.name == k.name then button.name = kk.name end
            save()
          end
        end
      end
    end
    r.ImGui_EndCombo(ctx)
  end
  k = BY_ID[button.decor] or k

  SUI.row(ctx, "Style")
  local picked = SUI.segmented(ctx, "decor_style", k.styles, math.min(#k.styles, button.decor_style or 1))
  if picked then button.decor_style = picked; save() end

  if k.uses.text then
    SUI.row(ctx, "Text", k.uses.ghost and "Digits look best on an LCD or LED display: 12:34, 120.0" or nil)
    local rvt, txt = r.ImGui_InputText(ctx, "##decor_text", button.decor_text or "")
    if rvt then button.decor_text = txt; save() end
  end
  if k.uses.text then
    Decor.FontRows(ctx, SUI, "decor", button.decor_font, button.decor_font_bold, function(name, bold)
      button.decor_font, button.decor_font_bold = name, bold
      save()
    end)
  end
  if k.uses.ghost then
    SUI.row(ctx, "Unlit segments", "The faint 8s behind the text, as on a real display")
    rv, button.decor_ghost = r.ImGui_Checkbox(ctx, "##decor_ghost", button.decor_ghost ~= false)
    if rv then save() end
  end
  if k.uses.gloss then
    SUI.row(ctx, "Gloss")
    rv, button.decor_gloss = r.ImGui_Checkbox(ctx, "##decor_gloss", button.decor_gloss ~= false)
    if rv then save() end
  end
  if k.uses.bezel then
    if k.uses.leds then
      SUI.row(ctx, "Backing")
      rv, button.decor_bezel = r.ImGui_Checkbox(ctx, "##decor_backing", (button.decor_bezel or 1) ~= 0)
      if rv then button.decor_bezel = button.decor_bezel and 1 or 0; save() end
    else
      SUI.row(ctx, "Frame")
      picked = SUI.segmented(ctx, "decor_bezel", { "None", "Thin", "Bezel" }, (button.decor_bezel or 2) + 1)
      if picked then button.decor_bezel = picked - 1; save() end
    end
  end
  if k.uses.screws then
    SUI.row(ctx, "Screws", "A screw in each corner")
    local on = button.decor_screws
    if on == nil then on = k.id == "plate" end
    rv, on = r.ImGui_Checkbox(ctx, "##decor_screws", on)
    if rv then button.decor_screws = on; save() end
  end
  if k.uses.leds then
    SUI.row(ctx, "LEDs")
    local rvc, count = r.ImGui_SliderInt(ctx, "##decor_count", button.decor_count or 4, 1, 32)
    if rvc then button.decor_count = count; save() end
    SUI.row(ctx, "Lit")
    local rvl, lit = r.ImGui_SliderInt(ctx, "##decor_lit", math.min(button.decor_lit or 1, button.decor_count or 4), 0, button.decor_count or 4)
    if rvl then button.decor_lit = lit; save() end
  end

  SUI.row(ctx, "Layer", "Behind everything: under the transport and all buttons (the Background Buttons layer in Z-order).\nWith the buttons: among the buttons, by its Z-order number.")
  picked = SUI.segmented(ctx, "decor_layer", { "Behind everything", "With the buttons" }, button.draw_behind == false and 2 or 1)
  if picked then button.draw_behind = picked == 1; save() end
  if k.themed then
    SUI.row(ctx, "Follow TK Theme", "Use the TK Theme colours while Follow TK Theme is on (Settings > Base style)")
    rv, button.decor_theme = r.ImGui_Checkbox(ctx, "##decor_theme", button.decor_theme ~= false)
    if rv then save() end
  else
    SUI.hint(ctx, k.name .. " keeps its own colours with TK Theme.")
  end

  local deleted = false
  r.ImGui_SetCursorPosX(ctx, SUI.LABEL_W)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SUI.col(SUI.mix(SUI.c.raised, SUI.c.danger, 0.45)))
  if r.ImGui_Button(ctx, "Delete##decor_delete") then deleted = true; delete() end
  r.ImGui_PopStyleColor(ctx)
  SUI.end_card(ctx)
  return deleted
end

-- the gallery: a live preview of every element; a click calls on_pick(kind id)
function Decor.Gallery(ctx, SUI, on_pick)
  local avail = r.ImGui_GetContentRegionAvail(ctx)
  local cols, gap = 4, 8
  local tile_w = math.max(60, math.floor((avail - gap * (cols - 1)) / cols))
  local prev_h = math.floor(tile_w * 0.55)
  local label_h = r.ImGui_GetTextLineHeight(ctx) + 4
  local dl = r.ImGui_GetWindowDrawList(ctx)
  for _, g in ipairs(Decor.GROUPS) do
    SUI.text(ctx, "dim", g)
    local col = 0
    for _, k in ipairs(KINDS) do
      if k.group == g and not k.live then
        if col > 0 then r.ImGui_SameLine(ctx, 0, gap) end
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_InvisibleButton(ctx, "##decor_tile_" .. k.id, tile_w, prev_h + label_h) then on_pick(k.id) end
        local hov = r.ImGui_IsItemHovered(ctx)
        r.ImGui_DrawList_AddRectFilled(dl, x, y, x + tile_w, y + prev_h + label_h, SUI.col(hov and SUI.c.raised or SUI.c.base), 6)
        if hov then r.ImGui_DrawList_AddRect(dl, x, y, x + tile_w, y + prev_h + label_h, SUI.col(SUI.c.accent), 6, 0, 1) end
        -- the element at its own shape, fitted in the tile
        local pw, ph = tile_w - 16, prev_h - 12
        local s = math.min(pw / k.w, ph / k.h, 2)
        local ew, eh = math.max(4, k.w * s), math.max(4, k.h * s)
        local ex, ey = x + (tile_w - ew) / 2, y + 6 + (ph - eh) / 2
        local sample = Decor.Apply({}, k.id)
        Decor.Draw(ctx, dl, ex, ey, ex + ew, ey + eh, sample, nil)
        local tw = r.ImGui_CalcTextSize(ctx, k.name)
        r.ImGui_DrawList_AddText(dl, x + (tile_w - tw) / 2, y + prev_h + 1, SUI.col(SUI.c.text), k.name)
        if hov then r.ImGui_SetTooltip(ctx, "Add " .. k.name) end
        col = col + 1
      end
    end
    r.ImGui_Dummy(ctx, 0, 6)
  end
end

return Decor
