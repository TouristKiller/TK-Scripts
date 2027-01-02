-- @noindex
-- TK Theme Bit: its windows in the colours of TK Theme Dark or Light, or of any REAPER theme (Settings >
-- Window > Panel colours: "Follow TK Theme" or "Any theme"; Bit's own by default). One layer between the scripts and ImGui's drawing: Bit's greys
-- go along the theme's roles, Bit's orange becomes the theme's accent, colours with a meaning of
-- their own (blue = modulation, a track's colour) stay. With Bit's own theme, or a
-- theme that is not followed, nothing changes. Every Bit window loads this right after "local r = reaper".
local r = reaper
if r.TKBIT_SKIN then return r.TKBIT_SKIN end
local SK = { EXT = "TK Theme Bit", KEY = "panel_colours", on = false, light = false, off = false }
r.TKBIT_SKIN = SK

local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local ok, PAL = pcall(dofile, here .. "TK_Theme_Bit_Palette.lua")
if not ok or type(PAL) ~= "table" or not PAL.theme_text then PAL = nil end

local P, curve, caches, ncache = nil, nil, { {}, {}, {}, {} }, 0
-- colours that keep their own look: categories, meters, the colour pickers' oranges
local KEEP = { [0xE8822F] = true, [0xF07A1A] = true, [0xFF6A00] = true, [0xF27C46] = true, [0xE2541C] = true }
local kept = {}                                   -- (the theme's own colours, SK.keep)
local own = {}                                    -- (track colours seen: { hue, saturation })
-- piano keys, in greys nothing else has: white, white of a device that is off, black
local KEYS = { [0xC8C8C7] = 0xFBFCFC, [0x8A8A89] = 0xD4D7DA, [0x161617] = 0x2A3036,
  [0xD0D0CF] = 0xFBFCFC, [0x9A9A99] = 0xD4D7DA, [0x4A4A49] = 0xB2B8BE, [0x2A2A29] = 0x8A9298 }   -- (and keys a filter stops)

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
-- a colour turned round the colour wheel by deg degrees (the accent's hue setting)
local function turn(c, deg)
  local h, s, v = hsv(c[1], c[2], c[3])
  h = (h + deg) % 360
  local k = function(n) local q = (n + h / 60) % 6 return v * 255 * (1 - s * math.max(0, math.min(q, 4 - q, 1))) end
  return { k(5), k(3), k(1) }
end

local function forget() caches, ncache = { {}, {}, {}, {} }, 0 end
local function lum(c) return (c[1] * 299 + c[2] * 587 + c[3] * 114) / 1000 end
local function pack(o, A)
  return (math.floor(o[1] + .5) << 24) | (math.floor(o[2] + .5) << 16) | (math.floor(o[3] + .5) << 8) | A
end
-- a track's own colour, or a shade of it
local function is_own(h, s, v)
  for _, t in ipairs(own) do
    if math.abs(t[1] - h) < 0.8 and (math.abs(t[2] - s) < 0.03 or v >= 0.9 and s < t[2] - 0.1) then return true end
  end
end
-- a light theme: greys the other way round, through the curve; dark tints of a colour become pale
-- ones; a light colour as text or line gets dark enough to read. kind as below
local function calc_light(c, kind)
  local R, G, B, A = (c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255, c & 255
  local hex = c >> 8 & 0xFFFFFF
  local mx, mn = math.max(R, G, B), math.min(R, G, B)
  if A == 0 or kept[hex] then return c end
  if KEYS[hex] then return KEYS[hex] << 8 | A end
  if mx == 0 and A < 255 then return A // 3 end      -- (a shadow: lighter)
  if mx - mn <= 10 then
    local v = (R * 299 + G * 587 + B * 114) / 1000
    if kind == 4 and v < 48 then                     -- (dark text stands on the accent or another bright colour)
      return (lum(P.accent) > 150 and 0x10181C00 or 0xFFFFFF00) | A
    end
    if kind == 4 and v < 110 then v = 90 + (v - 48) * 0.35 end
    return pack(grey(v), A)
  end
  local h, s, v = hsv(R, G, B)
  local o = { R, G, B }
  local mine = is_own(h, s, v)
  if orange(h, s) and not KEEP[hex] and not mine then
    o = mix(P.panel, P.accent, math.min(1, v * 1.05))
  elseif not mine and v < 0.62 and s > 0.2 then      -- (a dark tint: the colour itself, thinned with the panel)
    if kind == 4 then o = mix(P.panel, o, 0.75)
    else o = mix(P.panel, { R / v, G / v, B / v }, math.min(1, 0.12 + v * 0.75)) end
  end
  local most = kind == 4 and 112 or kind == 2 and 140 or kind == 1 and 150 or mine and 172 or 200
  local l = lum(o)
  if l > most then o = mix({ 0, 0, 0 }, o, most / l) end
  return pack(o, A)
end
-- kind: 1 = anything, 2 = a line (dark ones a little lighter: the theme's dark greys lie closer
-- together than Bit's), 3 = a filled box (light ones, such as piano keys, with less of the tint),
-- 4 = text
local function calc(c, kind)
  if SK.light then return calc_light(c, kind) end
  local R, G, B, A = (c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255, c & 255
  local mx, mn = math.max(R, G, B), math.min(R, G, B)
  if A == 0 or mx == 0 and A < 255 or KEEP[c >> 8 & 0xFFFFFF] or kept[c >> 8 & 0xFFFFFF] then return c end   -- (black with alpha: a shadow)
  local o
  if mx - mn <= 10 then
    local v = (R * 299 + G * 587 + B * 114) / 1000
    if kind == 2 and v >= 16 and v < 70 then v = v + 22 end
    o = (kind == 4 and v < 48 and P.deep) or grey(v)     -- (dark text stands on a bright colour)
    if kind == 3 and v > 120 then o = mix(o, { v, v, v }, 0.7) end
  else
    local h, s, v = hsv(R, G, B)
    if not orange(h, s) then return c end
    if is_own(h, s, v) then return c end
    o = mix({ 0, 0, 0 }, P.accent, math.min(1, v))     -- (also its dark tints)
  end
  return pack(o, A)
end
local function map(c, kind)
  if not c then return c end
  if SK.modc and (math.floor(c) >> 8 & 0xFFFFFF) == 0x5FB8FF then c = SK.modc << 8 | (math.floor(c) & 255) end   -- (modulation's own colour)
  if not SK.on or SK.off then return c end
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
-- drawings with colours of their own (the browser's icons) stay as they are on a light theme
function SK.art(on) SK.off = on and SK.light end
-- a knob on a light theme: one white cap with a soft shadow and a thin rim for all of them (Bit's
-- two kinds turned round would give a dark and a white one, with the sheen upside down)
function SK.knob_light() return SK.on and SK.light and not SK.off end
function SK.knob_ring(dl, w)                       -- (the empty part of the ring, after PathArcTo)
  SK.off = true
  r.ImGui_DrawList_PathStroke(dl, pack(mix(P.panel, P.soft, 0.22), 255), 0, w)
  SK.off = false
end
function SK.knob_cap(dl, cx, cy, rad, hov)
  SK.off = true
  local K, W = { 0x18, 0x24, 0x2C }, { 255, 255, 255 }
  local disc = r.ImGui_DrawList_AddCircleFilled
  disc(dl, cx, cy + 1.6, rad + 0.6, pack(K, 0x14), 40)
  disc(dl, cx, cy + 1, rad + 0.2, pack(K, 0x22), 40)
  disc(dl, cx, cy, rad, pack(mix(P.panel, P.soft, 0.62), 255), 40)
  local top, bot = mix(P.raised, W, hov and 1 or 0.85), mix(P.raised, P.panel, hov and 0.2 or 0.6)
  for k = 0, 7 do
    local t = k / 7
    local ri = (rad - 1) * (1 - 0.3 * t)
    disc(dl, cx, cy - (rad - 1 - ri) * 0.9, ri, pack(mix(bot, top, t), 255), 40)
  end
  SK.off = false
end
function SK.knob_hand(dl, cx, cy, rad, an)
  SK.off = true
  local ca, sa = math.cos(an), math.sin(an)
  r.ImGui_DrawList_AddLine(dl, cx + ca * rad * 0.3, cy + sa * rad * 0.3, cx + ca * (rad - 2.5), cy + sa * (rad - 2.5),
    pack(P.ink, 255), 2)
  SK.off = false
end
-- a colour that came from the theme itself already (the MIDI editor's, in Note Modulation)
function SK.keep(c)
  c = c >> 8 & 0xFFFFFF
  if not kept[c] then kept[c] = true; forget() end
end

-- Colours that belong to a look (Panel colours: "Look"). deep = what is darkest: fields, graphs, the row's background
SK.LOOKS = {
  hardware = "deep=#0B0C0E base=#2C2E31 panel=#3A3C40 raised=#4B4E53 glass=#0B0C0E dim=#9A9DA1 soft=#B9BCC0 text=#E8E8E8 ink=#FFFFFF accent=#FFB02E",
  console = "deep=#101315 base=#434C54 panel=#4D565E raised=#626C75 glass=#101315 dim=#AEB7BE soft=#C8D0D5 text=#F0F2F3 ink=#FFFFFF accent=#F2B824",
}
function SK.look() return r.GetExtState(SK.EXT, SK.KEY) == "look" end

-- Studio Pro's own greys, whatever tint the theme has: for a window that sets SK.neutral, a function that says
-- when (the Devices panel in its Studio Pro view). The accent stays the theme's; a light theme stays as it is
local NEUTRAL = { base = "0B0C0E", panel = "1D1E21", raised = "3C3F44", glass = "060708", dim = "6A6E74", soft = "A4A9B0",
  text = "E0E4E8", ink = "FFFFFF" }
-- (it may also give greys of its own: a table as NEUTRAL, with a name in id)
local function neutral()
  local n = SK.neutral and SK.neutral()
  return n == true and NEUTRAL or type(n) == "table" and n or nil
end
function SK.load(text)
  P, kept = {}, {}
  for k, v in text:gmatch("(%w+)=#(%x%x%x%x%x%x)") do P[k] = rgb(v) end
  local own_greys = neutral()
  if own_greys and not text:find("mode=light", 1, true) then
    for k, v in pairs(own_greys) do if k ~= "id" then P[k] = rgb(v) end end
  end
  if P.accent and (SK.hue or 0) ~= 0 then P.accent = turn(P.accent, SK.hue) end
  local K, W = { 0, 0, 0 }, { 255, 255, 255 }
  SK.light = text:find("mode=light", 1, true) ~= nil
  SK.panel = pack(P.panel, 255)
  if SK.light then
    curve = { { 0, mix(P.panel, K, 0.08) }, { 14, mix(P.panel, K, 0.03) }, { 23, mix(P.panel, W, 0.2) }, { 36, mix(P.panel, W, 0.45) },
      { 54, mix(P.panel, W, 0.75) }, { 68, mix(P.panel, K, 0.18) }, { 94, mix(P.dim, P.soft, 0.3) }, { 154, mix(P.soft, P.text, 0.35) },
      { 230, P.text }, { 255, P.ink } }
  else curve = { { 0, mix(P.base, K, 0.5) }, { 10, mix(P.base, P.glass, 0.5) }, { 23, P.base }, { 36, P.panel },
    { 54, P.raised }, { 94, P.dim }, { 154, P.soft }, { 230, P.text }, { 255, P.ink } }
  end
  if P.deep and not SK.light then                    -- (a lighter plate, the fields stay dark)
    curve[1], curve[2] = { 0, mix(P.deep, K, 0.35) }, { 9, P.deep }
    table.insert(curve, 3, { 16, mix(P.deep, P.base, 0.75) })
  end
  forget()
end

-- twice a second: is following on, and which theme is loaded (its colours may have changed)
local next_at, seen, busy = 0, nil, false
function SK.any() return r.GetExtState(SK.EXT, SK.KEY) == "any" end
-- TK Theme Pro loaded, and never a choice made: its colours come by themselves
function SK.pro_default() return r.GetExtState(SK.EXT, SK.KEY) == "" and SK.is_pro() end
local pro, pro_at = false, 0
function SK.is_pro()
  local now = r.time_precise()
  if now >= pro_at then
    pro_at = now + 0.5
    pro = ((r.GetLastColorThemeFile() or ""):match("([^\\/]+)$") or ""):find("TK Theme Pro", 1, true) ~= nil
  end
  return pro
end
-- How a window is laid out: "bitwig", or "studio" (as Studio Pro, for TK Theme Pro). The setting (ExtState
-- "TK Theme Bit" / "view"): those two, or "auto" (the default): what suits the theme that is loaded.
-- A window without a view of its own for it takes no notice. which: "inspector" has a setting of its own
-- ("view_inspector"); without it, the Devices panel's.
SK.VIEWS = { "auto", "bitwig", "studio" }
function SK.view_mode(which)
  local v = r.GetExtState(SK.EXT, which and "view_" .. which or "view")
  return (v == "bitwig" or v == "studio") and v or "auto"
end
function SK.view(which)
  local v = SK.view_mode(which)
  if v == "auto" then return SK.is_pro() and "studio" or "bitwig" end
  return v
end
function SK.view_set(v, which) r.SetExtState(SK.EXT, which and "view_" .. which or "view", v, true); next_at = 0 end
function SK.follow() return r.GetExtState(SK.EXT, SK.KEY) == "follow" or SK.any() or SK.pro_default() end
function SK.mode() return SK.look() and "look" or SK.any() and "any" or SK.follow() and "follow" or "bit" end
function SK.set(mode) r.SetExtState(SK.EXT, SK.KEY, mode, true); next_at = 0 end       -- "bit", "follow", "any" or "look"
function SK.watch()
  local now = r.time_precise()
  if now < next_at then return end
  next_at = now + 0.5
  local text
  local other = false
  if SK.look() then
    text = SK.LOOKS[r.GetExtState(SK.EXT, "look")]
  elseif PAL and SK.follow() then
    local theme = (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme") or ""
    if theme:find("TK Theme", 1, true) and not theme:find(PAL.NAME, 1, true) then
      busy = true
      text = PAL.theme_text(theme)
      busy = false
    elseif SK.any() and not theme:find(PAL.NAME, 1, true) then
      busy = true
      text, other = PAL.any_text(theme), true
      busy = false
    end
  end
  SK.other = other                                   -- (a theme that is no TK Theme is followed)
  local hue = tonumber(r.GetExtState(SK.EXT, "accent_hue")) or 0
  local mc = r.GetExtState(SK.EXT, "mod_colour")
  local key = (text or "") .. "|" .. hue .. "|" .. mc .. (neutral() and "|n" .. (neutral().id or "") or "")
  if key == seen then return end
  seen = key
  SK.hue = hue
  if text then SK.load(text) end
  SK.on = text ~= nil
  SK.modc = SK.mod_for(mc)
  forget()
end
-- modulation's colour (forum, tonalstates 2026-12-18: with a blue accent the two looked alike).
-- Auto: Bitwig's blue, or orange when the accent itself is blue-ish
SK.MODS = { "auto", "blue", "orange", "green", "purple", "pink", "yellow" }
SK.MODC = { blue = false, orange = 0xF0A040, green = 0x4FD1A0, purple = 0xB48CFF, pink = 0xFF70B8, yellow = 0xE8C547 }
function SK.mod_for(mc)
  if SK.MODC[mc] ~= nil then return SK.MODC[mc] or nil end
  if not (SK.on and P and P.accent) then return nil end
  local h, s = hsv(P.accent[1], P.accent[2], P.accent[3])
  local d = math.abs(h - 206)
  if d > 180 then d = 360 - d end
  return (s > 0.25 and d < 40) and 0xF0A040 or nil
end
function SK.mod_sel() local v = r.GetExtState(SK.EXT, "mod_colour") return v ~= "" and v or "auto" end
-- key: "mod_colour" or "accent_hue"; keep = false while a slider is dragged (not written to disk each frame)
function SK.set_look(key, v, keep)
  r.SetExtState(SK.EXT, key, tostring(v), keep ~= false)
  next_at = 0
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
      elseif p == 4 then r[k] = function(d, a, b, c, ...) return f(d, a, b, map(c, 4), ...) end
      elseif p == 5 then r[k] = function(d, a, b, e, c, ...) return f(d, a, b, e, map(c), ...) end
      elseif p == 6 then
        local kind = n == "AddLine" and 2 or n == "AddRectFilled" and 3 or n == "AddTextEx" and 4 or 1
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
      return iq(d, im, x1, y1, x2, y2, x3, y3, x4, y4, u1, v1, u2, v2, u3, v3, u4, v4, map(c, 4))
    end
  end
  local ps, tc = r.ImGui_PushStyleColor, r.ImGui_TextColored
  local TXT = r.ImGui_Col_Text()
  r.ImGui_PushStyleColor = function(c, i, col) return ps(c, i, map(col, i == TXT and 4 or SK.light and 3 or 1)) end
  r.ImGui_TextColored = function(c, col, s) return tc(c, map(col, 4), s) end

  -- a track or item keeps its colour, also in lighter and darker shades (on a dark theme only orange ones would change)
  local cn = r.ColorFromNative
  r.ColorFromNative = function(v)
    local R, G, B = cn(v)
    if SK.on and not busy then
      local h, s = hsv(R, G, B)
      if (orange(h, s) or SK.light and s > 0.1) and not (math.abs(h - 22.6) < 0.8 and s > 0.95) then
        local known = false
        for _, t in ipairs(own) do known = known or math.abs(t[1] - h) < 0.1 and math.abs(t[2] - s) < 0.01 end
        if not known and #own < 200 then own[#own + 1] = { h, s }; forget() end
      end
    end
    return R, G, B
  end
  local df = r.defer
  r.defer = function(f) SK.watch() return df(f) end
  SK.watch()
end
return SK
