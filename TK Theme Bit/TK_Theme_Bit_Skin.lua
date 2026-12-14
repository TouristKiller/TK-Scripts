-- @noindex
-- TK Theme Bit: its windows in the colours of TK Theme Dark (Settings > Window > Panel colours:
-- "Follow TK Theme", off by default). One layer between the scripts and ImGui's drawing: Bit's greys
-- go along the theme's roles, Bit's orange becomes the theme's accent, colours with a meaning of
-- their own (blue = modulation, a track's colour) stay. With Bit's own theme, TK Theme Light or any
-- other theme nothing changes. Every Bit window loads this right after "local r = reaper".
local r = reaper
if r.TKBIT_SKIN then return r.TKBIT_SKIN end
local SK = { EXT = "TK Theme Bit", KEY = "panel_colours", on = false, off = false }
r.TKBIT_SKIN = SK

local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local ok, PAL = pcall(dofile, here .. "TK_Theme_Bit_Palette.lua")
if not ok or type(PAL) ~= "table" or not PAL.theme_text then PAL = nil end

local P, curve, caches, ncache = nil, nil, { {}, {}, {} }, 0
-- colours that keep their own look: categories, meters, the colour pickers' oranges
local KEEP = { [0xE8822F] = true, [0xF07A1A] = true, [0xFF6A00] = true, [0xF27C46] = true, [0xE2541C] = true }
local kept = {}                                   -- (the theme's own colours, SK.keep)
local own = {}                                    -- (orange track colours seen: { hue, saturation })

local function rgb(h) h = tonumber(h, 16) return { (h >> 16) & 255, (h >> 8) & 255, h & 255 } end
local function mix(a, b, t)
  return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end
local function hsv(R, G, B)
  local mx, mn = math.max(R, G, B), math.min(R, G, B)
  local d, h = mx - mn, 0
  if d > 0 then
    if mx == R then h = ((G - B) / d) % 6 elseif mx == G then h = (B - R) / d + 2 else h = (R - G) / d + 4 end
  end
  return h * 60, mx > 0 and d / mx or 0, mx / 255
end
local function grey(v)
  for k = 2, #curve do
    local a, b = curve[k - 1], curve[k]
    if v <= b[1] then return mix(a[2], b[2], (v - a[1]) / (b[1] - a[1])) end
  end
  return curve[#curve][2]
end
local function orange(h, s) return h >= 17.5 and h <= 27.5 and s >= 0.5 end

local function forget() caches, ncache = { {}, {}, {} }, 0 end
-- kind: 1 = anything, 2 = a line (dark ones a little lighter: the theme's dark greys lie closer
-- together than Bit's), 3 = a filled box (light ones, such as piano keys, with less of the tint)
local function calc(c, kind)
  local R, G, B, A = (c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255, c & 255
  local mx, mn = math.max(R, G, B), math.min(R, G, B)
  if A == 0 or mx == 0 and A < 255 or KEEP[c >> 8 & 0xFFFFFF] or kept[c >> 8 & 0xFFFFFF] then return c end   -- (black with alpha: a shadow)
  local o
  if mx - mn <= 10 then
    local v = (R * 299 + G * 587 + B * 114) / 1000
    if kind == 2 and v >= 16 and v < 70 then v = v + 22 end
    o = grey(v)
    if kind == 3 and v > 120 then o = mix(o, { v, v, v }, 0.7) end
  else
    local h, s, v = hsv(R, G, B)
    if not orange(h, s) then return c end
    for _, t in ipairs(own) do
      if math.abs(t[1] - h) < 0.8 and math.abs(t[2] - s) < 0.03 then return c end
    end
    o = mix({ 0, 0, 0 }, P.accent, math.min(1, v))     -- (also its dark tints)
  end
  return (math.floor(o[1] + .5) << 24) | (math.floor(o[2] + .5) << 16) | (math.floor(o[3] + .5) << 8) | A
end
local function map(c, kind)
  if not SK.on or SK.off or not c then return c end
  kind = kind or 1
  local m = caches[kind][c]
  if not m then
    if ncache > 6000 then forget() end
    m = calc(math.floor(c) & 0xFFFFFFFF, kind)
    caches[kind][c], ncache = m, ncache + 1
  end
  return m
end
SK.map = map
-- a colour that came from the theme itself already (the MIDI editor's, in Note Modulation)
function SK.keep(c)
  c = c >> 8 & 0xFFFFFF
  if not kept[c] then kept[c] = true; forget() end
end

function SK.load(text)
  P, kept = {}, {}
  for k, v in text:gmatch("(%w+)=#(%x%x%x%x%x%x)") do P[k] = rgb(v) end
  local K = { 0, 0, 0 }
  curve = { { 0, mix(P.base, K, 0.5) }, { 10, mix(P.base, P.glass, 0.5) }, { 23, P.base }, { 36, P.panel },
    { 54, P.raised }, { 94, P.dim }, { 154, P.soft }, { 230, P.text }, { 255, P.ink } }
  forget()
end

-- twice a second: is following on, and is a dark TK Theme loaded (its accent may have changed)
local next_at, seen, busy = 0, nil, false
function SK.follow() return r.GetExtState(SK.EXT, SK.KEY) == "follow" end
function SK.set(on) r.SetExtState(SK.EXT, SK.KEY, on and "follow" or "bit", true); next_at = 0 end
function SK.watch()
  local now = r.time_precise()
  if now < next_at then return end
  next_at = now + 0.5
  local text
  if PAL and SK.follow() then
    local theme = (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme") or ""
    if theme:find("TK Theme", 1, true) and not theme:find(PAL.NAME, 1, true) then
      busy = true
      text = PAL.theme_text(theme)
      busy = false
      if not text:find("mode=dark", 1, true) then text = nil end
    end
  end
  if text == seen then return end
  seen = text
  if text then SK.load(text) end
  SK.on = text ~= nil
end

-- the drawing calls, with their colour's place
if r.ImGui_DrawList_AddRectFilled then
  local at = { AddRectFilled = 6, AddLine = 6, AddTextEx = 6, AddRect = 6, AddText = 4, AddCircleFilled = 5,
    AddTriangleFilled = 8, PathStroke = 2, AddCircle = 5, AddQuad = 10, AddQuadFilled = 10, AddPolyline = 3,
    AddConcavePolyFilled = 3, AddConvexPolyFilled = 3, PathFillConvex = 2, PathFillConcave = 2, AddTriangle = 8,
    AddEllipse = 6, AddEllipseFilled = 6, AddNgon = 5, AddNgonFilled = 5, AddBezierCubic = 10, AddBezierQuadratic = 8 }
  for n, p in pairs(at) do
    local k = "ImGui_DrawList_" .. n
    local f = r[k]
    if f then
      if p == 2 then r[k] = function(d, c, ...) return f(d, map(c), ...) end
      elseif p == 3 then r[k] = function(d, a, c, ...) return f(d, a, map(c), ...) end
      elseif p == 4 then r[k] = function(d, a, b, c, ...) return f(d, a, b, map(c), ...) end
      elseif p == 5 then r[k] = function(d, a, b, e, c, ...) return f(d, a, b, e, map(c), ...) end
      elseif p == 6 then
        local kind = n == "AddLine" and 2 or n == "AddRectFilled" and 3 or 1
        r[k] = function(d, a, b, e, g, c, ...) return f(d, a, b, e, g, map(c, kind), ...) end
      elseif p == 8 then r[k] = function(d, a, b, e, g, h, i, c, ...) return f(d, a, b, e, g, h, i, map(c), ...) end
      else r[k] = function(d, a, b, e, g, h, i, j, l, c, ...) return f(d, a, b, e, g, h, i, j, l, map(c), ...) end end
    end
  end
  local mc, iq = r.ImGui_DrawList_AddRectFilledMultiColor, r.ImGui_DrawList_AddImageQuad
  r.ImGui_DrawList_AddRectFilledMultiColor = function(d, a, b, e, g, c1, c2, c3, c4)
    return mc(d, a, b, e, g, map(c1), map(c2), map(c3), map(c4))
  end
  if iq then                                       -- (the devices' names on their side, tinted)
    r.ImGui_DrawList_AddImageQuad = function(d, im, x1, y1, x2, y2, x3, y3, x4, y4, u1, v1, u2, v2, u3, v3, u4, v4, c)
      if c == nil then return iq(d, im, x1, y1, x2, y2, x3, y3, x4, y4, u1, v1, u2, v2, u3, v3, u4, v4) end
      return iq(d, im, x1, y1, x2, y2, x3, y3, x4, y4, u1, v1, u2, v2, u3, v3, u4, v4, map(c))
    end
  end
  local ps, tc = r.ImGui_PushStyleColor, r.ImGui_TextColored
  r.ImGui_PushStyleColor = function(c, i, col) return ps(c, i, map(col)) end
  r.ImGui_TextColored = function(c, col, s) return tc(c, map(col), s) end

  -- an orange track or item keeps its colour, also in lighter and darker shades
  local cn = r.ColorFromNative
  r.ColorFromNative = function(v)
    local R, G, B = cn(v)
    if SK.on and not busy then
      local h, s = hsv(R, G, B)
      if orange(h, s) and not (math.abs(h - 22.6) < 0.8 and s > 0.95) then
        local known = false
        for _, t in ipairs(own) do known = known or math.abs(t[1] - h) < 0.1 and math.abs(t[2] - s) < 0.01 end
        if not known and #own < 40 then own[#own + 1] = { h, s }; forget() end
      end
    end
    return R, G, B
  end
  local df = r.defer
  r.defer = function(f) SK.watch() return df(f) end
  SK.watch()
end
return SK
