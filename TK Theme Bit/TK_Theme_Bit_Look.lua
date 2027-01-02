-- @noindex
-- TK Theme Bit: the looks of the Devices panel (Settings > Window > Look of Devices, and the panel's "..." menu).
-- A look changes how knobs, keys, frames, faders and meters are drawn; never where they are or how big they are.
-- The colours come from the window's own (Bit, Follow TK Theme, Any theme: TK_Theme_Bit_Skin.lua). "bit" = Bit's
-- own drawing, this file then does nothing; the Studio Pro layout has a look of its own.
local r = reaper
local LK = { on = false, EXT = "TK Theme Bit", KEY = "look", LOOKS = { "bit", "hardware", "console" } }
local M, S, C, U, getctx
local A0, SWEEP = math.pi * 0.75, math.pi * 1.5
local cos, sin, min, max, floor = math.cos, math.sin, math.min, math.max, math.floor

function LK.init(e) M, S, C, U, getctx = e.M, e.S, e.C, e.U, e.ctx end
function LK.sel()
  local v = r.GetExtState(LK.EXT, LK.KEY)
  return (v == "hardware" or v == "console") and v or "bit"
end
function LK.set(v)
  r.SetExtState(LK.EXT, LK.KEY, (v == "hardware" or v == "console") and v or "", true)
  LK.at = nil
  local SK = r.TKBIT_SKIN
  if SK and SK.look and SK.look() then SK.set("look") end     -- (the colours that go with it, right away)
end

---------------------------------------------------------------- colours
-- worked out from the window's colours, once per frame; drawn as they are (SK.off)
local P = {}
local function mix(a, b, t)
  local o = 0
  for s = 24, 8, -8 do
    local x, y = (a >> s) & 255, (b >> s) & 255
    o = o | (floor(x + (y - x) * t + 0.5) << s)
  end
  return o | 0xFF
end
local function lighter(c, t) return mix(c, 0xFFFFFFFF, t) end
local function darker(c, t) return mix(c, 0x000000FF, t) end
local function alpha(c, a) return (c & 0xFFFFFF00) | a end
local function mapped(c, kind)
  local SK = r.TKBIT_SKIN
  return SK and SK.map and SK.map(c, kind) or c
end
local seen
function LK.frame()                                -- (each frame, before anything is drawn)
  local now = r.time_precise()
  if not LK.at or now > LK.at then LK.at = now + 0.5 LK.kind = LK.sel() LK.want = LK.kind ~= "bit" end
  LK.on = LK.want and not S.sv
  LK.console = LK.on and LK.kind == "console"
  LK.blue = false
  LK.screen_end()
  if not LK.on then return end
  local SK = r.TKBIT_SKIN
  local dev, acc, key = mapped(C.dev, 3), mapped(C.accent), mapped(0x3A3A3AFF, 3)
  local id = LK.kind .. dev .. "|" .. acc .. "|" .. key
  if id == seen then return end
  seen = id
  local light = SK and SK.on and SK.light or false
  P = { light = light, acc = acc, dev = dev,
    dev_t = lighter(dev, light and 0.45 or 0.13), dev_b = darker(dev, light and 0.05 or 0.16),
    dev_e = darker(dev, light and 0.48 or 0.72), dev_h = lighter(dev, light and 0.85 or 0.30),
    strip = mapped(C.dev_strip, 3), pane = mapped(C.pane, 3),
    key_t = lighter(key, light and 0.75 or 0.24), key_b = darker(key, light and 0.06 or 0.26), key_e = darker(key, light and 0.52 or 0.74),
    lamp0 = darker(key, light and 0.30 or 0.58), dot0 = light and darker(dev, 0.24) or darker(dev, 0.55) }
  P.tick = mapped(0x7A7A7AFF)
  P.cap_t = light and mix(dev, 0x20262BFF, 0.55) or 0x4A5056FF
  P.ckey = (light or SK and SK.on and SK.look and SK.look()) and 0xD9DCD9FF or mix(key, 0xE6E6E6FF, 0.62)
  P.pane_t, P.pane_b = lighter(P.pane, light and 0.2 or 0.055), darker(P.pane, light and 0.03 or 0.14)
end
-- f draws with colours that are the window's already
local function raw(f, ...)
  local SK = r.TKBIT_SKIN
  if not SK then return f(...) end
  local was = SK.off
  SK.off = true
  f(...)
  SK.off = was
end

---------------------------------------------------------------- pictures
local pics
local function load_pics()
  local ctx = getctx()
  if pics and pics.ctx == ctx then return pics end
  pics = { ctx = ctx }
  if not r.ImGui_CreateImageFromMem then return pics end
  local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
  local ok, art = pcall(dofile, dir .. "TK_Theme_Bit_Look_Art.lua")
  if not ok or type(art) ~= "table" then return pics end
  local function image(b64)
    local good, im = pcall(function()
      local i = r.ImGui_CreateImageFromMem(M.b64_dec(b64))
      r.ImGui_Attach(ctx, i)
      return i
    end)
    return good and im or nil
  end
  for _, k in ipairs({ "steel", "mid", "gun", "skirt", "dome" }) do
    local t = {}
    for _, e in ipairs(art[k] or {}) do
      local im = image(e[2])
      if im then t[#t + 1] = { e[1], im } end
    end
    pics[k] = #t > 0 and t or nil
  end
  pics.stripes = image(art.stripes)
  return pics
end
local function cap(dl, kind, cx, cy, rad, hov, tint)
  local t = load_pics()[kind]
  if not t then                                    -- (no pictures: a plain round cap)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, 0x101010FF, 32)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad * 0.78, kind == "steel" and 0xB0B2B4FF or kind == "mid" and 0x808284FF or tint or 0x54565AFF, 32)
    return
  end
  local half = rad * 1.35
  local scale = r.ImGui_GetWindowDpiScale and r.ImGui_GetWindowDpiScale(getctx()) or 1
  local want = half * 2 * scale * 0.97
  local im = t[#t]
  for k = 1, #t do if t[k][1] >= want then im = t[k] break end end
  r.ImGui_DrawList_AddImage(dl, im[2], cx - half, cy - half, cx + half, cy + half, 0, 0, 1, 1, tint or hov and 0xFFFFFFFF or 0xE6E6E6FF)
  if LK.spy then LK.spy(("cap_%s_%d"):format(kind, im[1]), cx - half, cy - half, half * 2, half * 2, tint) end
end

---------------------------------------------------------------- a knob
-- ring = the radius where Bit's arc would run: the lamps are there. base = the value, cur = the value now (modulated),
-- lo..hi = what the modulation sweeps. o: org = where the lamps start, kind = the metal, col = the lamps' colour,
-- tick = a mark at org, hand = where the pointer is (base), target = every knob is a target (Note Modulation)
local function knob(dl, cx, cy, ring, base, cur, modded, hov, lo, hi, o)
  local disc, line = r.ImGui_DrawList_AddCircleFilled, r.ImGui_DrawList_AddLine
  local n = ring < 14 and 9 or ring < 19 and 11 or ring < 27 and 15 or 21
  local dr = max(0.95, min(2.1, ring * 0.075))
  local rl = ring + 0.5
  local org = o.org or 0
  local acc = o.col and mapped(o.col) or P.acc
  local mod = mapped(C.mod)
  local step = 1 / (n - 1)
  local function part(t, a, b)                     -- (how much of a lamp at t is lit by a..b: the last one dims)
    if b - a <= 0.002 then return 0 end
    return max(0, min(1, (b - t) / step + 1)) * max(0, min(1, (t - a) / step + 1))
  end
  local a1, a2 = min(org, base), max(org, base)
  local m1, m2 = min(base, cur), max(base, cur)
  for k = 0, n - 1 do
    local t = k * step
    local an = A0 + SWEEP * t
    local x, y = cx + rl * cos(an), cy + rl * sin(an)
    local v, col = part(t, a1, a2), acc
    local q = modded and math.abs(cur - base) > 0.005 and part(t, m1, m2) or 0
    if q > 0.3 then v, col = q, mod
    elseif modded and lo and v < 0.3 then
      local s = part(t, lo, hi)
      if s > 0 then v, col = s * 0.45, mod end
    end
    if v > 0.55 and not P.light then disc(dl, x, y, dr * 2, alpha(col, 0x38), 10) end
    disc(dl, x, y, dr, v > 0 and mix(P.dot0, P.light and col or lighter(col, 0.18), v) or P.dot0, 10)
  end
  if o.tick then
    local an = A0 + SWEEP * org
    local c, s = cos(an), sin(an)
    line(dl, cx + c * (rl + dr + 0.5), cy + s * (rl + dr + 0.5), cx + c * (rl + dr + 3), cy + s * (rl + dr + 3), 0xE0262EFF, 2)
  end
  local rad = ring - dr - 1.6
  cap(dl, o.kind or "mid", cx, cy, rad, hov)
  if o.target then disc(dl, cx, cy, rad * 0.8, alpha(mod, hov and 0x90 or 0x58), 32) end
  local an = A0 + SWEEP * (o.hand or base)
  local c, s = cos(an), sin(an)
  local w = max(1.5, rad * 0.12)
  line(dl, cx + c * rad * 0.28, cy + s * rad * 0.28, cx + c * rad * 0.96, cy + s * rad * 0.96, 0x0A0A0AFF, w + 1.8)
  line(dl, cx + c * rad * 0.34, cy + s * rad * 0.34, cx + c * rad * 0.91, cy + s * rad * 0.91, 0xFFFFFFFF, w)
  if modded then
    local ac = A0 + SWEEP * cur
    disc(dl, cx + cos(ac) * rl, cy + sin(ac) * rl, max(2.4, dr + 0.9), mod, 10)
  end
end

-- Console: a black foot with a coloured cap, its colour says what the knob does (as on a mixing desk):
-- red = level, blue = tone, green = time, yellow = how much goes through, grey = everything else
local RED, BLUE, GREEN, YELLOW, GREY = 0xD0432FFF, 0x3F86D2FF, 0x3FA35EFF, 0xE8B02AFF, 0xD2D5D3FF
LK.CAPS = { red = RED, blue = BLUE, green = GREEN, yellow = YELLOW, grey = GREY }
local WORDS = {
  { YELLOW, { "%f[%a]mix", "%f[%a]wet", "%f[%a]dry", "feedb", "%f[%a]fb%f[%A]", "%f[%a]send", "depth", "amount", "%f[%a]width", "spread", "blend", "diffus" } },
  { RED, { "thresh", "gain", "level", "%f[%a]out", "%f[%a]input", "%f[%a]in%f[%A]", "make", "drive", "ceiling", "volume", "%f[%a]vol%f[%A]",
    "%f[%a]trim", "range", "limit", "satur" } },
  { BLUE, { "freq", "%f[%a]cut", "%a%-?cut", "tone", "tilt", "ratio", "knee", "reso", "^q$", "pitch", "tune", "semi", "cent%f[%A]", "shift",
    "%f[%a]low", "%f[%a]high", "%f[%a]bass", "treble", "damp", "colou?r", "filter", "transp" } },
  { GREEN, { "^[adsrh]$", "attack", "release", "decay", "sustain", "%f[%a]hold", "%f[%a]time", "timing", "delay", "%f[%a]rate", "speed",
    "%f[%a]size", "length", "ahead", "glide", "fade", "relax", "tempo" } },
}
local cap_of, ncap = {}, 0
function LK.cap_colour(name)
  if not name or name == "" then return GREY end
  local c = cap_of[name]
  if c then return c end
  local s = tostring(name):lower()
  for _, g in ipairs(WORDS) do
    for _, w in ipairs(g[2]) do if not c and s:find(w) then c = g[1] end end
  end
  if ncap > 2000 then cap_of, ncap = {}, 0 end
  cap_of[name], ncap = c or GREY, ncap + 1
  return c or GREY
end
local function desk(dl, cx, cy, ring, base, cur, modded, hov, lo, hi, o)
  local line = r.ImGui_DrawList_AddLine
  local mod = mapped(C.mod)
  local n = ring < 16 and 6 or 10
  local r1 = ring - 0.9
  for k = 0, n do
    local an = A0 + SWEEP * k / n
    local c, s = cos(an), sin(an)
    local r2 = ring + (k % (n // 2) == 0 and 3 or 1.6)
    line(dl, cx + c * r1, cy + s * r1, cx + c * r2, cy + s * r2, P.tick, 1)
  end
  if o.tick then
    local an = A0 + SWEEP * (o.org or 0)
    local c, s = cos(an), sin(an)
    line(dl, cx + c * r1, cy + s * r1, cx + c * (ring + 4), cy + s * (ring + 4), 0xE0262EFF, 2)
  end
  local function arc(a, b, col, w)
    if b - a < 0.003 then return end
    r.ImGui_DrawList_PathArcTo(dl, cx, cy, ring + 0.8, A0 + SWEEP * a, A0 + SWEEP * b, 0)
    r.ImGui_DrawList_PathStroke(dl, col, 0, w)
  end
  if modded then
    if lo then arc(max(0, lo), min(1, hi), alpha(mod, 0x60), 2.4) end
    arc(min(base, cur), max(base, cur), mod, 2.4)
  end
  local rad = ring - 2.6
  cap(dl, "skirt", cx, cy, rad, hov, P.light and 0xFFFFFFFF or hov and 0xFFFFFFFF or 0xEAEAEAFF)
  local col = LK.cap_colour(o.name)
  cap(dl, "dome", cx, cy, rad, hov, lighter(col, hov and 0.34 or 0.2))
  if o.target then r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad * 0.66, alpha(mod, hov and 0x90 or 0x58), 32) end
  local an = A0 + SWEEP * (o.hand or base)
  local c, s = cos(an), sin(an)
  local w = max(1.6, rad * 0.11)
  if col == GREY or col == YELLOW then             -- (a white line needs an edge on a light cap)
    line(dl, cx + c * rad * 0.1, cy + s * rad * 0.1, cx + c * rad * 0.66, cy + s * rad * 0.66, 0x202326FF, w)
    line(dl, cx + c * rad * 0.68, cy + s * rad * 0.68, cx + c * rad * 0.97, cy + s * rad * 0.97, 0xFFFFFFFF, w)
  else line(dl, cx + c * rad * 0.12, cy + s * rad * 0.12, cx + c * rad * 0.97, cy + s * rad * 0.97, 0xFFFFFFFF, w) end
  if modded then
    local ac = A0 + SWEEP * cur
    r.ImGui_DrawList_AddCircleFilled(dl, cx + cos(ac) * (ring + 0.8), cy + sin(ac) * (ring + 0.8), 2.6, mod, 10)
  end
end
function LK.knob(...) raw(LK.console and desk or knob, ...) end

---------------------------------------------------------------- a key: raised, with a lamp along its foot
local function key(dl, x, y, x1, y1, on, col, hov, act)
  local w, h = x1 - x, y1 - y
  local rect = r.ImGui_DrawList_AddRectFilled
  local lamp = on and (col and mapped(col) or P.acc)
  local t, b = P.key_t, P.key_b
  if hov then t, b = lighter(t, 0.12), lighter(b, 0.08) end
  if on then t, b = mix(t, lamp, 0.16), mix(b, lamp, 0.30) end
  if act then t, b = b, t end
  rect(dl, x, y, x1, y1, P.key_e, 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x1 - 1, y1 - 1, t, t, b, b)
  if h >= 12 and w >= 12 then
    local e = w >= 26 and 4 or 3
    if lamp and not P.light then rect(dl, x + e - 2, y1 - 5, x1 - e + 2, y1 - 1, alpha(lamp, 0x50), 2) end
    rect(dl, x + e, y1 - 4, x1 - e, y1 - 2, lamp and (P.light and lamp or lighter(lamp, 0.25)) or P.lamp0, 1)
  elseif lamp then
    rect(dl, x + 2, y1 - 2.5, x1 - 2, y1 - 1, lamp)
  end
end
-- Console: a light cap with dark letters, in its colour when it is on
local function dkey(dl, x, y, x1, y1, on, col, hov, act)
  local rect = r.ImGui_DrawList_AddRectFilled
  local c = on and (col and mapped(col) or P.acc) or P.ckey
  if hov then c = lighter(c, 0.22) end
  local t, b = lighter(c, 0.24), darker(c, 0.13)
  if act then t, b = b, t end
  rect(dl, x, y + 1, x1, y1, 0x00000090, 2)
  rect(dl, x, y, x1, y1 - 1, darker(c, 0.55), 2)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x1 - 1, y1 - 2, t, t, b, b)
end
-- returns the text's colour and how far it moves up (the lamp is under it)
function LK.key(dl, x, y, x1, y1, on, col, hov, act)
  if LK.console then
    raw(dkey, dl, x, y, x1, y1, on, col, hov, act)
    return P.light and not on and 0xF0F0F0FF or 0x141414FF, y1 - y >= 12 and 0.5 or 0
  end
  raw(key, dl, x, y, x1, y1, on, col, hov, act)
  return on and 0xFFFFFFFF or hov and 0xF0F0F0FF or 0xCFCFCFFF, y1 - y >= 12 and 1 or 0
end

---------------------------------------------------------------- a device: a metal plate with its edge
local function plate(dl, x, y, x1, y1)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x1, y1, P.dev, 4)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 2, x1 - 1, y1 - 2, P.dev_t, P.dev_t, P.dev_b, P.dev_b)
end
function LK.plate(...) raw(plate, ...) end
local function rim(dl, x, y, x1, y1)
  r.ImGui_DrawList_AddRect(dl, x, y, x1, y1, P.dev_e, 4, 0, 1.5)
  r.ImGui_DrawList_AddLine(dl, x + 4, y + 2, x1 - 4, y + 2, P.dev_h, 1)
end
function LK.rim(...) raw(rim, ...) end
local function strip(dl, x, y, x1, y1, sel, dev)
  if dev and LK.console then                       -- (a device's strip, when it is on: blue, white letters)
    local c = sel and 0x4F94DEFF or 0x356FAEFF
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 2, x1, y1 - 2, lighter(c, 0.08), lighter(c, 0.08), darker(c, 0.1), darker(c, 0.1))
    return
  end
  local c = sel and lighter(P.strip, P.light and 0.6 or 0.22) or P.strip
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 2, x1, y1 - 2, lighter(c, 0.06), lighter(c, 0.06), darker(c, 0.12), darker(c, 0.12))
  r.ImGui_DrawList_AddLine(dl, x1 - 0.5, y + 3, x1 - 0.5, y1 - 2, P.dev_e, 1)
end
function LK.strip(dl, x, y, x1, y1, sel, dev)
  LK.blue = dev and LK.console or false
  raw(strip, dl, x, y, x1, y1, sel, dev)
end
-- an icon or a name on the blue strip (or the track's own colour): white or dark, dimmer when it is off
function LK.on_blue(f, lit, hov)
  if LK.blue == "dark" then return raw(f, (lit or hov) and 0x101214FF or 0x101214A0) end
  raw(f, (lit or hov) and 0xFFFFFFFF or LK.blue == "light" and 0xFFFFFFB0 or 0xCFE2F6C8)
end
---------------------------------------------------------------- Console: the track's own colour on its strip and fader
function LK.trackcol(tr)                           -- (nil: it has none)
  if not LK.console or not tr then return nil end
  local nc = r.GetTrackColor(tr)
  if not nc or nc & 0x1000000 == 0 then return nil end
  local R, G, B = r.ColorFromNative(nc & 0xFFFFFF)
  return (R << 24) | (G << 16) | (B << 8) | 0xFF
end
local function bright(c) return ((c >> 24 & 255) * 299 + (c >> 16 & 255) * 587 + (c >> 8 & 255) * 114) / 1000 > 140 end
function LK.track(dl, x, y, x1, y1, tr)            -- (true: drawn, and LK.blue says what ink reads on it)
  local c = LK.trackcol(tr)
  if not c then return false end
  raw(function()
    local t, b = lighter(c, 0.08), darker(c, 0.14)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, x, y, x1, y1, t, t, b, b)
    r.ImGui_DrawList_AddLine(dl, x1 - 0.5, y, x1 - 0.5, y1, darker(c, 0.45), 1)
  end)
  LK.blue = bright(c) and "dark" or "light"
  return true
end
-- a part let into the plate
local function pane(dl, x, y, x1, y1)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x1, y1, P.dev_e, 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x1 - 1, y1 - 1, P.pane_t, P.pane_t, P.pane_b, P.pane_b)
  r.ImGui_DrawList_AddLine(dl, x + 3, y1 + 0.5, x1 - 3, y1 + 0.5, alpha(P.dev_h, 0x70), 1)
end
function LK.pane(...) raw(pane, ...) end

---------------------------------------------------------------- meter and fader
-- the gaps between a meter's lamps, over its bar: one picture (a line every 4 pixels), in the colour of what is under it
function LK.lamps(dl, x, y, x1, y1, bg)
  local im = load_pics().stripes
  y, y1 = floor(y), floor(y1)
  if not im or y1 - y < 30 then return end
  local c = mapped(bg, 3)
  raw(function()
    r.ImGui_DrawList_AddImage(dl, im, x, y, x1, y1, 0, 1 - min(1, (y1 - y) / 1024), 1, 1, c)
    if LK.spy then LK.spy("stripes", x, y, x1 - x, y1 - y, c) end
  end)
end
local function handle(dl, x, x1, y, hot, own)          -- (y = its middle)
  local rect, line, grad = r.ImGui_DrawList_AddRectFilled, r.ImGui_DrawList_AddLine, r.ImGui_DrawList_AddRectFilledMultiColor
  rect(dl, x, y - 7, x1, y + 13, 0x00000068, 4)
  rect(dl, x, y - 10, x1, y + 10, 0x141517FF, 3)
  local a, b, c = 0xC9CBCEFF, 0x7C7F83FF, 0x9EA1A5FF
  if hot then a, b, c = lighter(a, 0.25), lighter(b, 0.15), lighter(c, 0.2) end
  local top = own or RED                           -- (Console: in the track's colour, red when it has none)
  if LK.console then a, b, c = lighter(top, hot and 0.42 or 0.28), lighter(top, hot and 0.15 or 0), darker(top, hot and 0 or 0.1) end
  grad(dl, x + 1, y - 9, x1 - 1, y - 3, a, a, c, c)
  grad(dl, x + 1, y - 3, x1 - 1, y + 3, b, b, c, c)
  grad(dl, x + 1, y + 3, x1 - 1, y + 9, c, c, darker(b, 0.3), darker(b, 0.3))
  for _, q in ipairs({ -6.5, -4.5, 4.5, 6.5 }) do line(dl, x + 3, y + q, x1 - 3, y + q, 0x00000066, 1) end
  rect(dl, x + 1, y - 1, x1 - 1, y + 1, LK.console and (bright(top) and 0x101214FF or 0xFFFFFFFF) or P.acc)
end
function LK.handle(...) raw(handle, ...) end

---------------------------------------------------------------- Hardware: a graph as the screen of an old scope
-- LK.screen draws the glass in the place of the graph's background. From there to the end of the graph's clip
-- (its PopClipRect) everything grey or white becomes green, and the bright lines glow. What has a colour of
-- its own (markers, bands, modulation) keeps it. Not on a light theme: there is no glow on a light screen
local SCR = { at = nil, depth = 0, seen = {}, n = 0 }
local function phos(c)
  local q = SCR.seen[c]
  if q then return q end
  local i = floor(c)
  local R, G, B = (i >> 24) & 255, (i >> 16) & 255, (i >> 8) & 255
  local mx, mn = max(R, G, B), min(R, G, B)
  q = i
  if mx - mn <= 12 and mx > 0 then
    local v = (R + G + B) / 3
    local a, b, d
    if v >= 0x80 then a, b, d = 0x8D * v / 255, 255 * (0.35 + 0.65 * v / 255), 0x8A * v / 255
    else a, b, d = v * 0.5, v * 1.12 + 6, v * 0.62 end
    q = (floor(a) << 24) | (floor(min(255, b)) << 16) | (floor(d) << 8) | (i & 255)
  end
  if SCR.n > 600 then SCR.seen, SCR.n = {}, 0 end
  SCR.seen[c], SCR.n = q, SCR.n + 1
  return q
end
local function glows(c, w)
  c = floor(c)
  return (w or 1) >= 1.5 and (c & 255) > 0xC0 and min((c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255) >= 0xB0
end
function LK.screen_end()
  local o = SCR.at
  if not o then return end
  SCR.at = nil
  for k, f in pairs(o) do r[k] = f end
end
-- true: it is a screen; false: draw the background as always. glass: only the glass, what follows keeps its colours
function LK.screen(dl, x0, y0, x1, y1, glass)
  if not LK.on or LK.console or P.light then return false end
  LK.screen_end()
  raw(function()
    local grad = r.ImGui_DrawList_AddRectFilledMultiColor
    r.ImGui_DrawList_AddRectFilled(dl, x0 - 1, y0 - 1, x1 + 1, y1 + 1, 0x020302FF, 3)
    r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x1, y1, 0x07100AFF, 2)
    local my = (y0 + y1) / 2
    grad(dl, x0 + 1, y0 + 1, x1 - 1, my, 0x12301A00, 0x12301A00, 0x12301AC0, 0x12301AC0)
    grad(dl, x0 + 1, my, x1 - 1, y1 - 1, 0x12301AC0, 0x12301AC0, 0x12301A00, 0x12301A00)
  end)
  if glass then return true end
  local o = {}
  local function swap(n, f)
    local k = "ImGui_DrawList_" .. n
    local was = r[k]
    if was then o[k] = was; r[k] = f(was) end
  end
  swap("AddLine", function(f) return function(d, a, b, c, e, col, w)
    local p = phos(col)
    if glows(col, w) then
      local g = p & 0xFFFFFF00
      f(d, a, b, c, e, g | 0x16, w + 9)
      f(d, a, b, c, e, g | 0x30, w + 4)
    end
    return f(d, a, b, c, e, p, w)
  end end)
  for _, n in ipairs({ "AddRectFilled", "AddRect", "AddTextEx" }) do
    swap(n, function(f) return function(d, a, b, c, e, col, ...) return f(d, a, b, c, e, phos(col), ...) end end)
  end
  swap("AddCircleFilled", function(f) return function(d, a, b, c, col, ...) return f(d, a, b, c, phos(col), ...) end end)
  swap("AddQuadFilled", function(f) return function(d, a, b, c, e, g, h, i, j, col) return f(d, a, b, c, e, g, h, i, j, phos(col)) end end)
  swap("AddRectFilledMultiColor", function(f) return function(d, a, b, c, e, p, q, s, t)
    return f(d, a, b, c, e, phos(p), phos(q), phos(s), phos(t))
  end end)
  SCR.depth = 0
  swap("PushClipRect", function(f) return function(...) SCR.depth = SCR.depth + 1 return f(...) end end)
  swap("PopClipRect", function(f) return function(...)
    f(...)
    SCR.depth = SCR.depth - 1
    if SCR.depth <= 0 then LK.screen_end() end
  end end)
  SCR.at = o
  return true
end
return LK
