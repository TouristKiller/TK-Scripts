-- TK Grid: how things look. Colours, icons, knobs, sockets, cables and the small pictures in the modules. Only drawing:
-- nothing in here knows about patches or REAPER. All icons are own line drawings.
return function(ImGui, font, bold)
local K = { BG = 0x0B0B0BFF, LINE = 0x151515FF, BOX = 0x191919FF, BOX2 = 0x222222FF, WELL = 0x0E0E0EFF, EDGE = 0x2C2C2CFF, TXT = 0xE6E6E6FF, DIM = 0x8E8E8EFF, OFF = 0x5A5A5AFF, WHITE = 0xFFFFFFFF, PLATE = 0x1E1E1EFF, TILE = 0x1F1F1FFF, RING = 0x333333FF, CAP = 0x383838FF, RIM = 0x434343FF }
-- (TK Theme Bit draws its windows in the colours of your theme: greys and this accent change, a colour with a meaning stays.
-- What it takes for the accent is an orange of hue 17.5 - 27.5: so Filter has a slightly other one)
local ACCENT = 0xFF8126FF
local RED, ORANGE, AMBER, GREEN, BLUE, PURPLE, TEAL, GREY = 0xFF3348FF, 0xFF8C26FF, 0xFFB52EFF, 0x20C27CFF, 0x38A3FFFF, 0xB57BFFFF, 0x27C7C7FF, 0xB9BEC6FF
K.BLUE, K.ORANGE = BLUE, ACCENT
-- categories: name, colour, modules
K.CATS = {
  { "I/O", GREY, { "note", "glide", "audioin", "side", "out", "nout", "modout", "macro", "morph" } }, { "Oscillator", RED, { "osc", "sub", "wtable", "pluck", "sampler", "grain", "tone", "noise" } }, { "Filter", ORANGE, { "filter", "formant", "comb", "reson", "eq", "allpass" } },
  { "Shaper", AMBER, { "drive", "fold", "ring", "crush" } }, { "Space", TEAL, { "delay", "lgrain", "chorus", "phaser", "reverb" } }, { "Mix", PURPLE, { "mix", "blend", "vca", "pan", "join", "cross", "comp" } },
  { "Envelope", GREEN, { "adsr", "points", "follow" } }, { "LFO", BLUE, { "lfo", "steps", "random" } }, { "Math", GREY, { "scale", "hold", "lag", "quant" } }, { "Gates", 0xFFD83BFF, { "chance", "euclid", "logic", "ratchet" } }, { "My modules", 0xA9B8D8FF, {} },
}
K.COL = {} for _, c in ipairs(K.CATS) do for _, t in ipairs(c[3]) do K.COL[t] = c[2] end end K.COL.modout = BLUE K.COL.nout = BLUE
K.KIND = { pitch = ORANGE, gate = 0xFFD83BFF, fm = PURPLE, pm = PURPLE } -- sockets with a signal of their own
-- knobs that say how much something else does: dark, as they do nothing by themselves
K.DARK = { osc = { fm = 1, pm = 1 }, wtable = { fm = 1, pm = 1 }, tone = { fm = 1 }, filter = { mod = 1, mod2 = 1, key = 1 }, sampler = { smod = 1 }, delay = { mod = 1 }, allpass = { mod = 1 }, chorus = { mod = 1 }, crush = { mod = 1 }, blend = { mod = 1 }, pan = { mod = 1 }, adsr = { vel = 1 }, points = { vel = 1 }, fold = { mod = 1 }, ring = { mod = 1 }, comb = { mod = 1 }, formant = { mod = 1 }, modout = { lag = 1 } }

local function fade(c, a) return c & 0xFFFFFF00 | a end
-- Granular: a built-in sound as a picture (a file has its own), the piece of it the grains come from, and where they are now
function K.cloud(dl, x, y, w, h, z, col, sound, pos, spray, now)
  local n, a = 60, 0 if sound then for i = 1, #sound do a = a + sound:byte(i) * i end
    for i = 0, n - 1 do local q = i / (n - 1) local v = (.38 + .2 * math.sin(q * (5 + a % 4) + a) + .14 * math.sin(q * (17 + a % 9) + a) + .1 * math.sin(i * 2.4 + a)) * h * .5
      local px = x + (i + .5) / n * w ImGui.DrawList_AddLine(dl, px, y + h / 2 - v, px, y + h / 2 + v, math.abs(q - pos) <= spray / 2 + .01 and col or 0x5A5A5AFF, math.max(1, 1.5 * z)) end end
  local l, r = math.max(0, pos - spray / 2), math.min(1, pos + spray / 2)
  ImGui.DrawList_AddRectFilled(dl, x + l * w, y, x + math.max(r * w, l * w + 1), y + h, fade(col, 0x30))
  ImGui.DrawList_AddLine(dl, x + pos * w, y, x + pos * w, y + h, 0xE6E6E6FF, 1.4)
  if now and math.abs(now - pos) > .002 then ImGui.DrawList_AddLine(dl, x + now * w, y, x + now * w, y + h, col, 2) end
end
K.fade = fade
-- Morph: the square with its four corners, where the spot is (and where a cable has it at this moment)
function K.pad(dl, x, y, w, h, z, col, px, py, lx, ly, over, name)
  local a, b = 9 * z, 9 * z local iw, ih = w - 2 * a, h - 2 * b
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, 0x101010FF, 5 * z)
  for i = 1, 3 do local gx, gy = x + a + iw * i / 4, y + b + ih * i / 4 ImGui.DrawList_AddLine(dl, gx, y + b, gx, y + h - b, 0x242424FF, 1) ImGui.DrawList_AddLine(dl, x + a, gy, x + w - a, gy, 0x242424FF, 1) end
  local cx, cy = x + a + (lx or px) * iw, y + b + (1 - (ly or py)) * ih
  for i = 1, 4 do local ix, iy = (i - 1) % 2, (i - 1) // 2 local qx, qy = x + a + ix * iw, y + b + iy * ih local u, v = lx or px, 1 - (ly or py)
    local wt = (ix == 1 and u or 1 - u) * (iy == 1 and v or 1 - v)
    ImGui.DrawList_AddLine(dl, qx, qy, cx, cy, fade(col, math.floor(20 + 180 * wt)), (1 + 2 * wt) * z)
    ImGui.DrawList_AddCircleFilled(dl, qx, qy, 8 * z, over == i and 0x5A5A5AFF or 0x2E2E2EFF) if wt > .02 then ImGui.DrawList_AddCircleFilled(dl, qx, qy, 8 * z, fade(col, math.floor(150 * wt))) end
    name(i, (a + ix * iw) / w, (b + iy * ih) / h, wt > .5 and 0xFFFFFFFF or 0xC4C4C4FF) end
  if lx or ly then ImGui.DrawList_AddCircle(dl, x + a + px * iw, y + b + (1 - py) * ih, 6 * z, 0x9A9A9AFF, 20, 1.4 * z) end
  ImGui.DrawList_AddCircleFilled(dl, cx, cy, 6.5 * z, 0xF2F2F2FF) ImGui.DrawList_AddCircle(dl, cx, cy, 6.5 * z, col, 20, 2 * z)
end
-- a line through many points in one call (one call per piece took most of the time of a frame)
local ARR = {}
local function poly(dl, t, c, th) local n = #t if n < 4 then return end local a = ARR[n] if not a then a = reaper.new_array(n) ARR[n] = a end a.copy(t) ImGui.DrawList_AddPolyline(dl, a, c, 0, th) end
local function line(dl, pts, c, th) local t = {} for i = 1, #pts do local p = pts[i] t[i * 2 - 1], t[i * 2] = p[1], p[2] end poly(dl, t, c, th) end
K.poly, K.line = poly, line
local function text(dl, x, y, c, t, size, b) ImGui.DrawList_AddTextEx(dl, b and bold or font, size, x, y, c, t) end
K.text = text
local WID, wn = {}, 0 function K.width(ctx, t, size) local w = WID[t] if not w then if wn > 2000 then WID, wn = {}, 0 end w = ImGui.CalcTextSize(ctx, t) WID[t] = w wn = wn + 1 end return w * size / 13 end
function K.mid(ctx, dl, x, y, c, t, size, b) text(dl, x - K.width(ctx, t, size) / 2 * (b and 1.03 or 1), y, c, t, size, b) end

-- icons: lines in a square of -1 .. 1 ---------------------------------------------------------------------------------
local function curve(f, n) local t = {} n = n or 20 for i = 0, n do local x = -1 + 2 * i / n t[#t + 1] = { x, f(x) } end return t end
local sin, pi, exp = math.sin, math.pi, math.exp
local WAVE = {
  sine = { curve(function(x) return -.75 * sin(pi * (x + 1)) end) }, tri = { { { -1, .6 }, { 0, -.7 }, { 1, .6 } } }, saw = { { { -1, .7 }, { -1, -.7 }, { 1, .7 }, { 1, .7 } } },
  rise = { { { -1, .7 }, { 1, -.7 }, { 1, .7 } } }, rsquare = { { { -1, .6 }, { 0, .6 }, { 0, -.6 }, { 1, -.6 } } }, random = { { { -1, .1 }, { -.5, .1 }, { -.5, -.6 }, { 0, -.6 }, { 0, .6 }, { .5, .6 }, { .5, -.2 }, { 1, -.2 } } },
  pulse = { { { -1, -.6 }, { -.35, -.6 }, { -.35, .6 }, { .35, .6 }, { .35, -.6 }, { 1, -.6 } } }, square = { { { -1, -.6 }, { 0, -.6 }, { 0, .6 }, { 1, .6 } } },
}
local function bars(t) local o = {} for i, h in ipairs(t) do local x = -1 + 2 * (i - .5) / #t o[i] = { { x, -h }, { x, h } } end return o end
local ICON = {
  osc = { { { -1, .5 }, { -1, -.6 }, { 0, .5 }, { 0, -.6 }, { 1, .5 } } }, wtable = { { { -1, .8 }, { -.6, .1 }, { -.2, .8 }, { .2, .5 }, { .5, .8 } }, { { -.8, .3 }, { -.35, -.5 }, { .05, .3 }, { .4, 0 }, { .75, .3 } }, { { -.6, -.2 }, { -.1, -1 }, { .3, -.2 }, { .65, -.5 }, { 1, -.2 } } }, sampler = bars { .15, .5, .95, .6, .8, .35, .5, .2, .1 }, tone = WAVE.sine,
  grain = (function() local o = {} for _, q in ipairs { { -.85, .1, .3 }, { -.5, -.45, .5 }, { -.35, .5, .35 }, { 0, 0, .6 }, { .3, -.6, .3 }, { .45, .45, .45 }, { .85, -.1, .35 } } do o[#o + 1] = { { q[1], q[2] - q[3] / 2 }, { q[1], q[2] + q[3] / 2 } } end return o end)(),
  reson = { { { -1, .9 }, { -1, -.9 } }, { { -.6, .9 }, { -.6, -.2 } }, { { -.2, .9 }, { -.2, -.6 } }, { { .2, .9 }, { .2, .1 } }, { { .6, .9 }, { .6, .35 } }, { { 1, .9 }, { 1, .6 } } },
  lgrain = (function() local o = { { { 1, -.9 }, { 1, .9 } } } for _, q in ipairs { { -.95, .1, .3 }, { -.6, -.4, .5 }, { -.45, .45, .35 }, { -.05, 0, .7 }, { .3, -.5, .4 }, { .5, .4, .5 } } do o[#o + 1] = { { q[1], q[2] - q[3] / 2 }, { q[1], q[2] + q[3] / 2 } } end return o end)(),
  glide = { { { -1, .7 }, { -.45, .7 }, { .35, -.7 }, { 1, -.7 } } },
  pluck = { { { -1, 0 }, { -.35, .8 }, { 1, 0 } }, { { -1, 0 }, { -.35, -.8 }, { 1, 0 } } },
  noise = { { { -1, .1 }, { -.8, -.6 }, { -.6, .5 }, { -.45, -.2 }, { -.25, .8 }, { -.1, -.8 }, { .1, .3 }, { .3, -.5 }, { .45, .7 }, { .65, -.3 }, { .8, .4 }, { 1, -.1 } } },
  filter = { { { -1, -.2 }, { -.2, -.2 }, { .05, -.35 }, { .25, -.7 }, { .4, -.3 }, { .65, .4 }, { .9, .8 } } }, allpass = { curve(function(x) return .7 * x / (.25 + math.abs(x)) end), { { -1, 0 }, { 1, 0 } } },
  drive = { curve(function(x) return -.8 * (x * 2.4) / (1 + math.abs(x * 2.4)) * 1.3 end) }, crush = { { { -1, .7 }, { -.6, .7 }, { -.6, .25 }, { -.2, .25 }, { -.2, -.2 }, { .2, -.2 }, { .2, -.5 }, { .6, -.5 }, { .6, -.8 }, { 1, -.8 } } },
  chorus = { curve(function(x) return .55 * math.sin(3.6 * x) + .3 end), curve(function(x) return .55 * math.sin(3.6 * x + .9) - .3 end) },
  reverb = { { { -1, .9 }, { -1, -.9 } }, { { -.6, .9 }, { -.6, -.4 } }, { { -.2, .9 }, { -.2, 0 } }, { { .2, .9 }, { .2, .3 } }, { { .6, .9 }, { .6, .55 } }, { { 1, .9 }, { 1, .75 } } },
  delay = { { { -.8, .8 }, { -.8, -.9 } }, { { -.25, .8 }, { -.25, -.35 } }, { { .3, .8 }, { .3, .15 } }, { { .8, .8 }, { .8, .5 } } }, mix = { { { -1, -.8 }, { -.2, 0 }, { 1, 0 } }, { { -1, -.27 }, { -.2, 0 } }, { { -1, .27 }, { -.2, 0 } }, { { -1, .8 }, { -.2, 0 } } },
  blend = { { { -1, .7 }, { 1, -.7 } }, { { -1, -.7 }, { 1, .7 } } }, vca = { { { -.7, -.8 }, { .8, 0 }, { -.7, .8 }, { -.7, -.8 } } }, comp = { { { -1, .8 }, { -.05, -.15 }, { 1, -.5 } }, { { .35, -1 }, { .65, -.68 }, { .95, -1 } } }, pan = { { { -1, 0 }, { 1, 0 } }, { { -.6, -.4 }, { -1, 0 }, { -.6, .4 } }, { { .6, -.4 }, { 1, 0 }, { .6, .4 } } },
  join = { { { -1, -.7 }, { -.3, -.7 }, { .1, 0 }, { 1, 0 } }, { { -1, .7 }, { -.3, .7 }, { .1, 0 } } }, cross = { { { -1, -.6 }, { -.4, -.6 }, { .4, .6 }, { 1, .6 } }, { { -1, .6 }, { -.4, .6 }, { .4, -.6 }, { 1, -.6 } } },
  fold = { { { -1, .8 }, { -.6, -.7 }, { -.35, .1 }, { -.1, -.7 }, { .15, .7 }, { .4, -.1 }, { .65, .7 }, { 1, -.8 } } }, ring = { curve(function(x) return -.85 * sin(pi * x * 3) * math.cos(pi * x / 2) end, 40), },
  comb = { { { -1, .8 }, { -.75, -.8 }, { -.5, .7 }, { -.2, -.55 }, { .05, .7 }, { .35, -.3 }, { .6, .7 }, { .85, -.05 }, { 1, .7 } } }, formant = { { { -1, .8 }, { -.65, -.7 }, { -.35, .3 }, { 0, -.45 }, { .3, .5 }, { .6, -.1 }, { 1, .8 } } },
  phaser = { { { -1, -.6 }, { -.6, -.6 }, { -.45, .8 }, { -.3, -.6 }, { .2, -.6 }, { .35, .8 }, { .5, -.6 }, { 1, -.6 } } }, eq = { { { -.7, -.9 }, { -.7, .9 } }, { { 0, -.9 }, { 0, .9 } }, { { .7, -.9 }, { .7, .9 } }, { { -1, .3 }, { -.4, .3 } }, { { -.3, -.4 }, { .3, -.4 } }, { { .4, .1 }, { 1, .1 } } },
  sub = { curve(function(x) return -.8 * sin(pi * x) end) }, morph = { { { -.8, -.8 }, { .8, -.8 }, { .8, .8 }, { -.8, .8 }, { -.8, -.8 } }, { { .1, -.35 }, { .4, -.05 }, { .1, .25 }, { -.2, -.05 }, { .1, -.35 } } }, macro = { curve(function(x) return -.8 * math.sqrt(math.max(0, 1 - x * x)) end), curve(function(x) return .8 * math.sqrt(math.max(0, 1 - x * x)) end), { { 0, 0 }, { .5, -.5 } } },
  steps = { { { -1, .8 }, { -1, -.1 }, { -.5, -.1 }, { -.5, -.8 }, { 0, -.8 }, { 0, .3 }, { .5, .3 }, { .5, -.4 }, { 1, -.4 }, { 1, .8 } } },
  points = { { { -1, .8 }, { -.65, -.7 }, { -.3, .2 }, { .15, -.45 }, { 1, .8 } }, { { -.65, -.95 }, { -.65, -.55 } }, { { .15, -.7 }, { .15, -.2 } } },
  adsr = { { { -1, .8 }, { -.6, -.8 }, { -.2, -.1 }, { .4, -.1 }, { 1, .8 } } }, follow = { bars { .3, .8, .5, .3, .7, .2 }[1], bars { .3, .8, .5, .3, .7, .2 }[3], bars { .3, .8, .5, .3, .7, .2 }[5], curve(function(x) return -.55 - .35 * sin(pi * (x * 1.3 + .7)) end) }, lfo = { curve(function(x) return -.8 * sin(pi * (x + 1) * .75) end) },
  hold = { { { -1, .5 }, { -.5, .5 }, { -.5, -.3 }, { 0, -.3 }, { 0, -.75 }, { .5, -.75 }, { .5, .1 }, { 1, .1 } }, { { -.5, .95 }, { -.5, .8 } }, { { 0, .95 }, { 0, .8 } }, { { .5, .95 }, { .5, .8 } } },
  lag = { { { -1, .7 }, { -.6, -.05 }, { -.25, -.45 }, { .1, -.62 }, { .1, -.62 }, { .35, .1 }, { .65, .5 }, { 1, .68 } } },
  quant = { { { -1, .75 }, { -.5, .75 }, { -.5, .25 }, { 0, .25 }, { 0, -.25 }, { .5, -.25 }, { .5, -.75 }, { 1, -.75 } }, { { -1, .95 }, { 1, -.95 } } },
  side = { { { -1, -.75 }, { -.4, -.75 }, { -.4, .1 } }, { { -.7, -.2 }, { -.4, .15 }, { -.1, -.2 } }, { { -1, .75 }, { -.55, .75 }, { -.4, .35 }, { .3, .75 }, { 1, .75 } } },
  chance = { { { -1, 0 }, { -.3, 0 }, { .3, -.7 }, { 1, -.7 } }, { { -.3, 0 }, { .3, .7 }, { .5, .7 } }, { { .75, .7 }, { 1, .7 } } },
  euclid = { { { -1, .7 }, { -1, -.7 } }, { { -.6, .7 }, { -.6, .3 } }, { { -.2, .7 }, { -.2, .3 } }, { { .2, .7 }, { .2, -.7 } }, { { .6, .7 }, { .6, .3 } }, { { 1, .7 }, { 1, -.7 } } },
  logic = { { { -.4, -.8 }, { -.4, .8 }, { .1, .8 }, { .55, .45 }, { .65, 0 }, { .55, -.45 }, { .1, -.8 }, { -.4, -.8 } }, { { -1, -.4 }, { -.4, -.4 } }, { { -1, .4 }, { -.4, .4 } }, { { .65, 0 }, { 1, 0 } } },
  ratchet = { { { -.9, .8 }, { -.9, -.8 } }, { { -.3, .8 }, { -.3, -.4 } }, { { .3, .8 }, { .3, 0 } }, { { .9, .8 }, { .9, .4 } } },
  random = { { { -1, .2 }, { -.6, .2 }, { -.6, -.7 }, { -.2, -.7 }, { -.2, .6 }, { .2, .6 }, { .2, -.2 }, { .6, -.2 }, { .6, .4 }, { 1, .4 } } }, scale = { { { -.9, -.45 }, { -.1, .45 } }, { { -.9, .45 }, { -.1, -.45 } }, { { .2, 0 }, { 1, 0 } }, { { .6, -.4 }, { .6, .4 } } },
  note = { { { -.9, -.7 }, { .9, -.7 }, { .9, .7 }, { -.9, .7 }, { -.9, -.7 } }, { { -.3, -.7 }, { -.3, .7 } }, { { .3, -.7 }, { .3, .7 } } }, audioin = { { { -1, 0 }, { .5, 0 } }, { { .1, -.45 }, { .55, 0 }, { .1, .45 } }, { { 1, -.8 }, { 1, .8 } } },
  out = { { { -1, 0 }, { -.8, 0 }, { -.65, -.9 }, { -.45, .9 }, { -.25, -.7 }, { -.05, .6 }, { .15, -.4 }, { .35, .3 }, { .55, -.15 }, { .7, 0 }, { 1, 0 } } }, modout = { { { -.4, 0 }, { .9, 0 } }, { { .5, -.4 }, { .95, 0 }, { .5, .4 } } },
  nout = { { { -1, -.75 }, { .1, -.75 }, { .1, .75 }, { -1, .75 }, { -1, -.75 } }, { { -.63, -.75 }, { -.63, .1 } }, { { -.27, -.75 }, { -.27, .1 } }, { { .3, 0 }, { 1, 0 } }, { { .65, -.4 }, { 1, 0 }, { .65, .4 } } },
}
local function strokes(dl, l, x, y, rx, ry, c, th) for _, s in ipairs(l) do local t = {} for i, p in ipairs(s) do t[i] = { x + p[1] * rx, y + p[2] * ry } end line(dl, t, c, th) end end
function K.lines(t) return ICON[t] end
function K.icon(dl, t, x, y, r, c, th) if ICON[t] then strokes(dl, ICON[t], x, y, r, r * .8, c, th) end if t == "modout" then ImGui.DrawList_AddCircleFilled(dl, x - r * .6, y, r * .34, c) end end
function K.power(dl, x, y, r, c, th) ImGui.DrawList_PathArcTo(dl, x, y, r, -math.pi / 2 + .75, math.pi * 1.5 - .75, 18) ImGui.DrawList_PathStroke(dl, c, 0, th) ImGui.DrawList_AddLine(dl, x, y - r * 1.2, x, y - r * .1, c, th) end
function K.wave(dl, w, x, y, r, c, th) if WAVE[w] then strokes(dl, WAVE[w], x, y, r, r * .8, c, th) end return WAVE[w] ~= nil end

-- a knob: x, y middle, r its body. v 0..1, zero = where the coloured ring starts, live = the place now while modulated
local A0, A1 = 2.36, 7.07
function K.knob(dl, x, y, r, z, v, zero, live, col, dark, lit)
  local R, a, b = r + 4 * z, A0 + (A1 - A0) * v, A0 + (A1 - A0) * zero
  ImGui.DrawList_PathArcTo(dl, x, y, R, A0, A1, 28) ImGui.DrawList_PathStroke(dl, K.RING, 0, 2.6 * z)
  if math.abs(a - b) > .01 then ImGui.DrawList_PathArcTo(dl, x, y, R, math.min(a, b), math.max(a, b), 28) ImGui.DrawList_PathStroke(dl, col, 0, 2.6 * z) end
  local SK = reaper.TKBIT_SKIN if SK and SK.knob_light() then -- (a light theme: a white cap, and a grey one for what is dark otherwise)
    if dark then ImGui.DrawList_AddCircleFilled(dl, x, y, r, 0x464646FF, 28) local c, s = math.cos(a), math.sin(a) ImGui.DrawList_AddLine(dl, x + c * r * .3, y + s * r * .3, x + c * r * .92, y + s * r * .92, 0xE6E6E6FF, 2.2 * z)
    else SK.knob_cap(dl, x, y, r, lit) SK.knob_hand(dl, x, y, r, a) end
    if live then local q = A0 + (A1 - A0) * live ImGui.DrawList_AddCircleFilled(dl, x + math.cos(q) * R, y + math.sin(q) * R, 2.8 * z, 0xFFFFFFFF) end return end
  ImGui.DrawList_AddCircleFilled(dl, x, y + 1.2 * z, r, 0x000000A0, 28)
  ImGui.DrawList_AddCircleFilled(dl, x, y, r, dark and (lit and 0x5A5A5AFF or K.RIM) or lit and 0xFFFFFFFF or 0xC4C4C4FF, 28)
  ImGui.DrawList_AddCircleFilled(dl, x, y - .8 * z, r - 1.4 * z, dark and K.CAP or lit and 0xFAFAFAFF or 0xE4E4E4FF, 28)
  local c, s = math.cos(a), math.sin(a) ImGui.DrawList_AddLine(dl, x + c * r * .3, y + s * r * .3, x + c * r * .92, y + s * r * .92, dark and 0xD0D0D0FF or 0x101010FF, 2.6 * z)
  if live then local q = A0 + (A1 - A0) * live ImGui.DrawList_AddCircleFilled(dl, x + math.cos(q) * R, y + math.sin(q) * R, 2.8 * z, 0xFFFFFFFF) end
end
-- how far a cable moves a knob: a thin arc around it, from its place v to v + amount
function K.reach(dl, x, y, R, z, v, a, col)
  local p, q = A0 + (A1 - A0) * v, A0 + (A1 - A0) * math.max(0, math.min(1, v + a)) if math.abs(p - q) < .03 then return end
  ImGui.DrawList_PathArcTo(dl, x, y, R, math.min(p, q), math.max(p, q), 24) ImGui.DrawList_PathStroke(dl, col, 0, 1.6 * z)
end
-- a socket: a ring, filled when something is plugged in
function K.port(dl, x, y, z, c, full, lit, bg)
  ImGui.DrawList_AddCircleFilled(dl, x, y, (lit and 7 or 5.6) * z, bg, 18)
  if full then ImGui.DrawList_AddCircleFilled(dl, x, y, 3 * z, fade(c, 0x90), 16) end
  ImGui.DrawList_AddCircle(dl, x, y, (lit and 5.6 or 4.2) * z, lit and 0xFFFFFFFF or c, 18, 2 * z)
end
function K.arrow(dl, x, y, z, c) ImGui.DrawList_AddTriangleFilled(dl, x - 5 * z, y, x - 14 * z, y - 5.5 * z, x - 14 * z, y + 5.5 * z, c) end

-- the pictures. x, y, w, h: the place on screen. v(key) = the value of a knob, set = the module's settings
local function frame(dl, x, y, w, h, z) ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, K.WELL, 3 * z) ImGui.DrawList_AddLine(dl, x, y + h / 2, x + w, y + h / 2, 0x262626FF) ImGui.DrawList_AddLine(dl, x + w / 2, y, x + w / 2, y + h, 0x262626FF) end
local function plot(dl, x, y, w, h, z, c, f, n) local t = {} n = n or 44 for i = 0, n do t[#t + 1] = { x + 3 * z + (w - 6 * z) * i / n, y + h / 2 - math.max(-1, math.min(1, f(i / n))) * (h / 2 - 4 * z) } end line(dl, t, c, 1.7 * z) end
local function shape(w, p, pw) p = p % 1
  if w == "sine" then return sin(2 * pi * p) elseif w == "tri" then return 1 - 4 * math.abs((p + .25) % 1 - .5) elseif w == "saw" then return 1 - 2 * p end return p < (pw or .5) and 1 or -1 end
local PIC = {
  osc = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z)
    -- (copies: a little shorter and longer, more so with Detune)
    local n = tonumber(set.uni) or 1 if n > 1 then local d = .03 + (v "cents" or 0) / 100 * .22 for i = 1, n - 1 do local q = (i % 2 == 0 and 1 or -1) * math.ceil(i / 2) / ((n - 1) / 2) plot(dl, x, y, w, h, z, fade(c, 0x58), function(p) return .85 * shape(set.wave, p * 2 * (1 + d * q), v "pw") end, 90) end end
    plot(dl, x, y, w, h, z, c, function(p) return .85 * shape(set.wave, p * 2, v "pw") end, 90) end,
  -- (the same sums as in the module: one turn, two with swing)
  lfo = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z)
    local wv, tilt, curve, sw, tm = set.wave, v "tilt" or 0, v "curve" or 0, set.clock and set.clock ~= "hz" and v "swing" or 0, 0 tm = .5 + .49 * tilt
    local old, turns = not set.clock, wv == "random" and 6 or math.abs(sw) > .001 and 2 or 1
    local function warp(p) p = p % 1 return p < tm and .5 * p / tm or .5 + .5 * (p - tm) / (1 - tm) end
    plot(dl, x, y, w, h, z, c, function(p) p = p * turns * .9999
      if math.abs(sw) > .001 then local a, s = 2 * (p // 2), 1 + .5 * sw p = p - a p = a + (p < s and p / s or 1 + (p - s) / (2 - s)) end
      p = p + (v "phase" or 0) local q
      if wv == "random" then q = sin(math.floor(p) * 12.9898 + 5) * 43758.5453 % 1
      elseif wv == "sine" then q = .5 + .5 * sin(2 * pi * (warp(p + .25) - .25))
      else p = warp(p) q = wv == "tri" and (old and math.abs(2 * p - 1) or p < .5 and 2 * p or 2 - 2 * p) or wv == "saw" and p or wv == "rsaw" and 1 - p or (p < .5) == (wv == "square") and 1 or 0 end
      if curve > .001 then q = q ^ (1 + 3 * curve) elseif curve < -.001 then q = 1 - (1 - q) ^ (1 - 3 * curve) end
      if set.bi == "off" then return .9 * q end return .85 * (2 * q - 1) end, 96) end,
  tone = function(dl, x, y, w, h, z, c) frame(dl, x, y, w, h, z) plot(dl, x, y, w, h, z, c, function(p) return .85 * sin(4 * pi * p) end) end,
  random = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z) local s = { .3, -.6, .8, -.1, -.8, .5, .1 } local g = math.max(v "glide" or 0, .02) plot(dl, x, y, w, h, z, c, function(p) local i = math.min(5, math.floor(p * 6)) return s[i + 1] + (s[i + 2] - s[i + 1]) * math.min(1, (p * 6 - i) / g) end, 90) end,
  -- eight gates: which would go to yes (up) and to no (down). With a loop: the real ones of the first eight
  -- two octaves of keys, and the one that goes out now
  nout = function(dl, x, y, w, h, z, c, v, set, at) frame(dl, x, y, w, h, z) at = at and at > 0 and (at - 1) % 128 or nil
    local kw, k = (w - 8 * z) / 14, at and at % 24 local y1, y2 = y + 5 * z, y + h - 5 * z
    for i = 0, 13 do local s = ({ 0, 2, 4, 5, 7, 9, 11 })[i % 7 + 1] + (i > 6 and 12 or 0) ImGui.DrawList_AddRectFilled(dl, x + 4 * z + i * kw, y1, x + 4 * z + (i + 1) * kw - 1 * z, y2, k == s and c or 0x3C3C3CFF, 1 * z) end
    for i = 0, 13 do local s = ({ 1, 3, false, 6, 8, 10, false })[i % 7 + 1] if s then s = s + (i > 6 and 12 or 0) local q = x + 4 * z + (i + 1) * kw - .5 * z ImGui.DrawList_AddRectFilled(dl, q - kw * .32, y1, q + kw * .32, y1 + (y2 - y1) * .6, k == s and c or K.WELL, 1 * z) end end end,
  chance = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local n = tonumber(set.loop) local p, k = math.floor((v "pat" or 1) + .5), math.min(n or 12, 16)
    for i = 0, k - 1 do local q = n and (sin((i + 1) * 12.9898 + p * 78.233) * 43758.5453) % 1 or (i * .6180339 + .31) % 1 local yes, a = q < (v "chance" or .5), x + w * (i + .22) / k + 1
      ImGui.DrawList_AddRectFilled(dl, a, yes and y + 4 * z or y + h / 2 + 2 * z, a + w * .56 / k, yes and y + h / 2 - 2 * z or y + h - 4 * z, yes and c or fade(c, 0x48), 1.5 * z) end end,
  euclid = function(dl, x, y, w, h, z, c, v, set, at) frame(dl, x, y, w, h, z) local n, k, t = math.max(math.floor((v "steps" or 16) + .5), 1), math.floor((v "hits" or 5) + .5), math.floor((v "turn" or 0) + .5)
    for i = 0, n - 1 do local a, b = x + 3 * z + (w - 6 * z) * i / n, x + 3 * z + (w - 6 * z) * (i + 1) / n - math.min(1.5 * z, w / n * .3) local hit = ((i + t) * k) % n < k
      ImGui.DrawList_AddRectFilled(dl, a, hit and y + 6 * z or y + h - 11 * z, b, y + h - 5 * z, at == i and 0xFFFFFFFF or hit and c or fade(c, 0x40), 1.5 * z) end end,
  -- a hit and what duck makes of it; the bar on the right: how loud it is now
  side = function(dl, x, y, w, h, z, c, v, set, at) frame(dl, x, y, w, h, z) local a, rl, d = v "a" or 2, v "r" or 160, v "depth" or .8 local W = w - 10 * z
    local function e(p) local t = (p - .15) * 700 return t < 0 and 0 or t < 40 and 1 - math.exp(-t / a) or (1 - math.exp(-40 / a)) * math.exp(-(t - 40) / rl) end
    plot(dl, x, y, W, h, z, fade(c, 0x60), function(p) return e(p) * 1.6 - .8 end, 90) plot(dl, x, y, W, h, z, c, function(p) return .8 - 1.6 * d * e(p) end, 90)
    ImGui.DrawList_AddRectFilled(dl, x + w - 9 * z, y + 4 * z, x + w - 4 * z, y + h - 4 * z, fade(c, 0x30), 1.5 * z) if at and at > .005 then ImGui.DrawList_AddRectFilled(dl, x + w - 9 * z, y + h - 4 * z - (h - 8 * z) * math.min(at, 1), x + w - 4 * z, y + h - 4 * z, at > (v "lev" or .3) and 0xFFD83BFF or c, 1.5 * z) end end,
  -- two gates and what comes of them
  logic = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local op, q, la, lb = set.op, false, false, false
    local function A(p) return (p * 4) % 1 < .5 end local function B(p) return (p * 2.4 + .1) % 1 < .5 end
    if op == "over" then plot(dl, x, y, w, h * .62, z, fade(c, 0x70), function(p) return .8 * sin(4 * pi * p) end, 48) else plot(dl, x, y, w, h * .34, z, fade(c, 0x70), function(p) return A(p) and .6 or -.6 end, 120) plot(dl, x, y + h * .3, w, h * .34, z, fade(c, 0x70), function(p) return B(p) and .6 or -.6 end, 120) end
    plot(dl, x, y + h * .62, w, h * .36, z, c, function(p) local a, b = A(p), B(p) local o if op == "and" then o = a and b elseif op == "or" then o = a or b elseif op == "xor" then o = a ~= b elseif op == "over" then o = .8 * sin(4 * pi * p) > .3 else if a and not la then q = not q end if b and not lb then q = false end la, lb = a, b o = q end return o and .7 or -.7 end, 160) end,
  ratchet = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z) local n, l, f, e = math.max(math.floor((v "n" or 4) + .5), 1), math.max(v "len" or .5, .06), v "fade" or 0, 1
    for i = 0, n - 1 do local a, b = x + 4 * z + (w - 8 * z) * i / n, (w - 8 * z) / n * math.min(l, .94) ImGui.DrawList_AddRectFilled(dl, a, y + h - 5 * z - (h - 11 * z) * math.max(e, .04), a + b, y + h - 5 * z, fade(c, math.floor(0x60 + 0x9F * e)), 1.5 * z) e = e * (1 - f) end end,
  -- a wave with what is held of it; track: open for the first half of every turn
  hold = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local function f(p) return .8 * sin(2 * pi * p * 1.25 + .4) end
    plot(dl, x, y, w, h, z, fade(c, 0x50), f, 48) plot(dl, x, y, w, h, z, c, function(p) local i = math.floor(p * 7) / 7 if set.mode == "track" then return f(math.min(p, i + .5 / 7)) end return f(i) end, 140) end,
  -- a block as it comes out, half a second up and half a second down
  lag = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local up = math.max(v "up" or 0, .001) / 1000 local dn = set.link == "on" and up or math.max(v "down" or 0, .001) / 1000
    local function go(t, T) if set.shape == "line" then return math.min(t / T, 1) end return 1 - exp(-3 * t / T) end local top = go(.5, up)
    plot(dl, x, y, w, h, z, fade(c, 0x50), function(p) return (p > .05 and p < .5) and .8 or -.8 end, 140)
    plot(dl, x, y, w, h, z, c, function(p) local q if p <= .05 then q = 0 elseif p < .5 then q = go((p - .05) / .9, up) elseif set.shape == "line" then q = math.max(0, top - (p - .5) / .9 / dn) else q = top * exp(-3 * (p - .5) / .9 / dn) end return 1.6 * q - .8 end, 140) end,
  drive = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z) local g = 10 ^ ((v "db" or 0) / 20) local top = (exp(2 * g) - 1) / (exp(2 * g) + 1) if top ~= top then top = 1 end plot(dl, x, y, w, h, z, c, function(p) local q = math.max(-20, math.min(20, (p * 2 - 1) * g)) return .9 * (exp(2 * q) - 1) / (exp(2 * q) + 1) / top end) end,
  crush = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z) local n = math.max(2, math.min(24, 2 ^ ((v "bits" or 8) / 2))) plot(dl, x, y, w, h, z, c, function(p) return .85 * math.floor(sin(2 * pi * math.floor(p * 24) / 24) * n + .5) / n end, 96) end,
  delay = function(dl, x, y, w, h, z, c, v) ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, K.WELL, 3 * z) local fb, e, n = math.abs(v "fb" or 0), 1, 7 if fb > 1.5 then fb = fb / 100 end
    for i = 0, n - 1 do local q = x + w * (i + .7) / (n + .4) ImGui.DrawList_AddLine(dl, q, y + h - 4 * z, q, y + h - 4 * z - math.max(e * (h - 9 * z), 1), fade(c, math.floor(0x50 + 0xAF * math.min(e, 1))), 3 * z) e = e * math.min(fb, 1) end end,
  -- a string that dies away: Position and Hardness set its harmonics, Damp how soon the high ones go
  pluck = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z)
    local dec, damp, pos, hard, a, top = math.max(v "decay" or 3, .05), v "damp" or 0, v "pos" or .2, v "hard" or .6, {}, 0
    for n = 1, 9 do a[n] = math.abs(sin(pi * n * pos)) * exp(-n * n * .12 * (1 - hard) ^ 2 - (n - 1) * .1) top = top + a[n] end
    plot(dl, x, y, w, h, z, c, function(p) local q = 0 for n = 1, 9 do q = q + a[n] * exp(-p * (1.6 / dec ^ .6 + n * n * .5 * damp)) * sin(2 * pi * n * p * 6) end return 1.5 * q / (top + .4) end, 150) end,
  -- what was heard: now is on the right. The grains, as long as they are, from the stretch they are taken from
  lgrain = function(dl, x, y, w, h, z, c, v, set) ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, K.WELL, 3 * z)
    local back, spray, size, n = v "back" or 200, v "spray" or 120, v "size" or 140, math.floor(math.max(3, math.min(10, (v "dens" or 4) + 1))) local frozen = (v "frz" or 0) > .5
    local function at(ms) return x + w - 4 * z - (w - 8 * z) * math.min(1, (math.max(ms, 0) / 3000) ^ .5) end
    ImGui.DrawList_AddRectFilled(dl, at(back + spray), y + 2 * z, math.max(at(back), at(back + spray) + 2 * z), y + h - 2 * z, fade(c, 0x28))
    for i = 1, n do local ms = back + spray * ((i * .618) % 1) local px, py = at(ms), y + 5 * z + (h - 10 * z) * ((i * .382 + .1) % 1) ImGui.DrawList_AddLine(dl, px, py, math.min(px + math.max(3 * z, size / 1000 * w * .6), x + w - 3 * z), py, frozen and 0xE6E6E6FF or c, 2 * z) end
    ImGui.DrawList_AddLine(dl, x + w - 3 * z, y + 2 * z, x + w - 3 * z, y + h - 2 * z, frozen and K.BLUE or 0xE6E6E6FF, 1.6) end,
  -- the partials: how high (left to right), how loud, and lighter when they go out sooner
  reson = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local b = K.bodies[set.body] or K.bodies.string
    local damp, tone, pos, warp, a, top = v "damp" or .35, v "tone" or .6, v "pos" or .27, v "warp" or 0, {}, .01 local same = set.body == "string" or set.body == "tube"
    for i = 1, 12 do local l = math.log(b[i]) * (1 + .3 * warp) local g = (b.g and b.g[i] or 1) * exp(-math.max(l, 0) * 1.3 * (1 - tone)) * (.12 + .88 * math.abs(sin(pi * pos * (same and b[i] or i)))) a[i] = { l, g, exp(-math.max(l, 0) * 2 * damp) } top = math.max(top, g) end
    for i = 1, 12 do local px = x + (.1 + .84 * math.min(1, math.max(0, (a[i][1] + .7) / 4.6))) * w ImGui.DrawList_AddLine(dl, px, y + h - 3 * z, px, y + h - 3 * z - (h - 7 * z) * (a[i][2] / top) ^ .6, fade(c, math.floor(90 + 165 * a[i][3])), 2 * z) end end,
  -- how the sound dies away: the whole of it, and the highs in front. Shimmer: lighter towards the end
  reverb = function(dl, x, y, w, h, z, c, v) ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, K.WELL, 3 * z)
    local dec, damp, n = math.max(v "decay" or 3, .05), v "damp" or 0, 44 local p0, sh = math.min((v "pre" or 0) / 1000 / 6, .1), v "shim" or 0
    for i = 0, n - 1 do local p = i / n if p >= p0 then local t = (p - p0) * 6 local q = x + w * (i + .7) / (n + .4)
      local a = math.max(1 - t / dec, 0) * (.8 + .2 * sin(i * 12.9898) * sin(i * 4.1)) local b = math.max(1 - t / dec * exp(3.4 * damp) ^ .6, 0) * a
      if a > 0 then ImGui.DrawList_AddLine(dl, q, y + h - 3 * z, q, y + h - 3 * z - a * (h - 8 * z), fade(c, math.floor(0x48 + 0x60 * sh * p)), 1.6 * z) end
      if b > 0 then ImGui.DrawList_AddLine(dl, q, y + h - 3 * z, q, y + h - 3 * z - b * (h - 8 * z), fade(c, 0xE0), 1.6 * z) end end end end,
  -- the copies as they move
  chorus = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local n = tonumber(set.n) or 3 local d = math.min((v "depth" or 0) / 6, 1) * .75
    for i = 0, n - 1 do plot(dl, x, y, w, h, z, fade(c, i == 0 and 0xFF or 0x80), function(p) return .85 - d * 1.1 + d * sin(2 * pi * (p * 1.5 + i / n)) - .2 end, 48) end end,
  -- a sine as it comes out
  fold = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local g, b, m = v "fold" or 0, v "bias" or 0, v "mix" or 1
    plot(dl, x, y, w, h, z, c, function(p) local s = sin(2 * pi * p) local u = s * g + b if set.shape == "sine" then u = sin(pi / 2 * u) else u = ((u + 1) / 4 % 1) * 4 - 1 if u > 1 then u = 2 - u end end return .85 * (u * m + s * (1 - m)) end, 130) end,
  ring = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local s = set.mode == "up" or set.mode == "down"
    if s then local d = set.mode == "up" and 5 or -5 for i = 1, 6 do local q, a = x + w * i / 7, (h - 12 * z) * (1 - i * .12) ImGui.DrawList_AddLine(dl, q, y + h - 4 * z, q, y + h - 4 * z - a, fade(c, 0x40), 1.5 * z) ImGui.DrawList_AddLine(dl, q + d * z, y + h - 4 * z, q + d * z, y + h - 4 * z - a, c, 2 * z) end return end
    plot(dl, x, y, w, h, z, c, function(p) local a, b = sin(20 * pi * p), sin(2 * pi * p) return .85 * a * (set.mode == "am" and .5 + .5 * b or b) end, 120) end,
  sub = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) plot(dl, x, y, w, h, z, c, function(p) return .85 * (v "level" or 1) * shape(set.wave == "tri" and "tri" or set.wave, p * 4 * 2 ^ tonumber(set.oct)) end, 96) end,
  -- the answers of these four are worked out as in the module, over 20 Hz .. 20 kHz, 48 dB high
  comb = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local f0, g, odd, m = v "hz" or 260, v "fb" or 0, set.sort == "odd", v "mix" or 1 local dc = 20000 * exp(-4.6 * (v "damp" or 0))
    plot(dl, x, y, w, h, z, c, function(p) local f = 20 * 1000 ^ p local a = 2 * pi * f / f0 / (odd and 2 or 1) local k = g / math.sqrt(1 + (f / dc) ^ 2) * (odd and -1 or 1) local re, im = 1 - k * math.cos(a), k * sin(a) local q, l = re * re + im * im, (1 - math.min(g, .9995)) ^ .5 * m
      local A, B = (1 - m) + l * re / q, -l * im / q return (10 * math.log(A * A + B * B + 1e-9, 10) + 14) / 24 end, 150) end,
  formant = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local t = K.vowels[set.voice] or K.vowels.mid local q = math.min(math.max(v "vow" or 0, 0), 4) local i = math.min(math.floor(q), 3) local s, k0 = 2 ^ ((v "size" or 0) / 12), .16 * exp(1.386 * (1 - 2 * (v "sharp" or .5))) q = q - i
    local function at(k, l) local a, b = t[i + 1][k], t[i + 2][k] return l and a * (b / a) ^ q or a + (b - a) * q end local F = { at(1, true) * s, at(2, true) * s, at(3, true) * s } local G = { 1, 10 ^ (at(4) / 20), 10 ^ (at(5) / 20) }
    plot(dl, x, y, w, h, z, c, function(p) local f, R, I = 100 * 80 ^ p, 0, 0 for n = 1, 3 do local k, u = k0 * ({ 1.2, .8, .6 })[n], f / F[n] local re, im = 1 - u * u, k * u local d = re * re + im * im R, I = R + G[n] * im * im / d, I + G[n] * im * re / d end return (10 * math.log(R * R + I * I + 1e-9, 10) + 18) / 20 end, 90)
    for n, a in ipairs { "a", "e", "i", "o", "u" } do local lit = math.abs((v "vow" or 0) - n + 1) < .5 K.text(dl, x + w * (n - .5) / 5 - 3 * z, y + h - 13 * z, lit and 0xFFFFFFFF or 0x707070FF, a, 10 * z) end end,
  phaser = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local f0, fb, m, n = v "hz" or 800, v "fb" or 0, v "mix" or .5, tonumber(set.n) or 6 local l = math.sqrt(1 - fb * fb) * m
    plot(dl, x, y, w, h, z, c, function(p) local a = -2 * n * math.atan(20 * 1000 ^ p / f0) local R, I = math.cos(a), sin(a) local re, im = 1 - fb * R, -fb * I local d = re * re + im * im local A, B = 1 - m + l * (R * re + I * im) / d, l * (I * re - R * im) / d return (10 * math.log(A * A + B * B + 1e-9, 10) + 10) / 20 end, 130) end,
  eq = function(dl, x, y, w, h, z, c, v) frame(dl, x, y, w, h, z)
    plot(dl, x, y, w, h, z, c, function(p) local f, db = 20 * 1000 ^ p, 0
      for i = 1, 4 do local A, q, u = 10 ^ ((v("g" .. i) or 0) / 40), v("q" .. i) or 1, f / (v("f" .. i) or 1000) local s = math.sqrt(A) / q * u local n, d if i == 1 then n, d = A * A * ((A - u * u) ^ 2 + s * s), (1 - A * u * u) ^ 2 + s * s elseif i == 4 then n, d = A * A * ((1 - A * u * u) ^ 2 + s * s), (A - u * u) ^ 2 + s * s else n, d = (1 - u * u) ^ 2 + (u * A / q) ^ 2, (1 - u * u) ^ 2 + (u / A / q) ^ 2 end db = db + 10 * math.log(n / d, 10) end return db / 20 end, 80) end,
  -- (an idea of the curve: Clean's own formula, also for the other two models)
  comp = function(dl, x, y, w, h, z, c, v, set, at) frame(dl, x, y, w, h, z) local T, R, N, m = v "thr" or -18, 1 - 1 / (v "ratio" or 4), math.max(v "knee" or 0, .01), v "mix" or 1 local W = w - 9 * z
    plot(dl, x, y, W, h, z, 0x4A4A4AFF, function(p) return 2 * p - 1 end, 2)
    plot(dl, x, y, W, h, z, c, function(p) local d = 72 * p - 60 local o = d - T o = o <= -N / 2 and 0 or R * (o >= N / 2 and o or (o + N / 2) ^ 2 / (2 * N)) o = d + 20 * math.log(1 - m + m * 10 ^ (-o / 20), 10) return (o + 24) / 36 end, 60)
    -- (what is taken off now: from the top down)
    ImGui.DrawList_AddRectFilled(dl, x + w - 9 * z, y + 4 * z, x + w - 4 * z, y + h - 4 * z, fade(c, 0x30), 1.5 * z) if at and at > .005 then ImGui.DrawList_AddRectFilled(dl, x + w - 9 * z, y + 4 * z, x + w - 4 * z, y + 4 * z + (h - 8 * z) * math.min(at, 1), 0xFFB52EFF, 1.5 * z) end end,
  filter = function(dl, x, y, w, h, z, c, v, set) frame(dl, x, y, w, h, z) local cut, k = v "cut" or 1000, 2 - 1.9 * (v "res" or 0)
    if set.model == "303" then local res = v "res" or 0 local g, top = 16.5 * res, 1 + 4 * res cut = cut * 1.414 * (1 + (1 - res) ^ 3) -- (the ladder of diodes: every stage hangs on the next)
      return plot(dl, x, y, w, h, z, c, function(p) local q = 20 * 1000 ^ p / cut local A, B, Re, Im = 0, 0, 1, 0 for i = 1, 4 do local n = i < 4 and .5 or 1 local a, b = 1 - n * A, q - n * B local d = a * a + b * b local e = i < 4 and .5 or 1 A, B = e * a / d, -e * b / d Re, Im = Re * A - Im * B, Re * B + Im * A end
        return (20 * math.log(top * math.sqrt((Re * Re + Im * Im) / ((1 + g * Re) ^ 2 + (g * Im) ^ 2)) + 1e-9, 10) + 8) / 32 end, 60) end
    if set.model == "sem" then local bp, t = set.sweep == "bp", 2 * (v "morph" or 0) local lo, hi = math.min(2 - t, 1), math.min(t, 1)
      return plot(dl, x, y, w, h, z, c, function(p) local q = 20 * 1000 ^ p / cut local a = (bp and q * (.7 + .3 * k) or math.abs(lo - hi * q * q)) / math.sqrt((1 - q * q) ^ 2 + (k * q) ^ 2 + 1e-9) return (20 * math.log(a + 1e-9, 10) + 8) / 32 end, 90) end
    plot(dl, x, y, w, h, z, c, function(p) local q = 20 * 1000 ^ p / cut local a = 1 / math.sqrt((1 - q * q) ^ 2 + (k * q) ^ 2 + 1e-9) if set.mode == "hp" then a = a * q * q elseif set.mode == "bp" then a = a * q * k elseif set.mode == "notch" then a = a * math.abs(1 - q * q) end if set.slope == "on" and set.model ~= "ms20" then a = a * math.min(a, 1) end return (20 * math.log(a + 1e-9, 10) + 8) / 32 end, 60) end,
}
K.PIC = PIC
-- a wavetable: its waves one behind the other, the one at place v lit (and at `live`, while something moves it)
-- an octave of keys: the tones of a scale lit, the root with a dot. K.keyat: which one is under the mouse (0 .. 11)
local WHITE, BLACK = { 0, 2, 4, 5, 7, 9, 11 }, { [1] = 1, [3] = 2, [6] = 4, [8] = 5, [10] = 6 }
function K.keys(dl, x, y, w, h, z, c, mask, root, over) local kw = w / 7
  local function key(n, x0, y0, x1, y1, black) local on = mask & 1 << n ~= 0 ImGui.DrawList_AddRectFilled(dl, x0, y0, x1, y1, on and c or black and 0x0A0A0AFF or 0x4A4A4AFF, 2 * z) if black then ImGui.DrawList_AddRect(dl, x0, y0, x1, y1, 0x191919FF, 2 * z, 0, 1.4 * z) end
    if over == n then ImGui.DrawList_AddRect(dl, x0, y0, x1, y1, 0xFFFFFFFF, 2 * z, 0, 1.4) end if n == root then ImGui.DrawList_AddCircleFilled(dl, (x0 + x1) / 2, y1 - 5 * z, 2.4 * z, on and 0x101010FF or 0xD0D0D0FF) end end
  for i, n in ipairs(WHITE) do key(n, x + (i - 1) * kw + z * .6, y, x + i * kw - z * .6, y + h) end for n, i in pairs(BLACK) do key(n, x + (i - .32) * kw, y, x + (i + .32) * kw, y + h * .58, true) end end
function K.keyat(x, y, w, h) if x < 0 or y < 0 or x >= w or y > h then return end local q = x / w * 7 if y < h * .58 then for n, i in pairs(BLACK) do if math.abs(q - i) < .32 then return n end end end return WHITE[math.floor(q) + 1] end
-- Warp as in the module: from the place in the turn to the place in the wave. nil: untouched
function K.warp(set, a) local kind = set.warp if not kind or kind == "off" or not a then return end
  if kind == "sync" then local s = 8 ^ a return function(p) return p * s + .25 end
  elseif kind == "bend" then local k = a * (a > 0 and 1.9 or .95) return function(p) p = p + k * p * (1 - p) * (1 - 2 * p) return p + k * p * (1 - p) * (1 - 2 * p) + .25 end
  elseif kind == "pwm" then local m = .5 + .45 * a return function(p) return p < m and .5 * p / m or .5 + .5 * (p - m) / (1 - m) end end
  local m = .5 + .4 * a return function(p) return (p < m and p / m or (1 - p) / (1 - m)) + .25 end end
function K.table(dl, x, y, w, h, z, c, t, v, live, map)
  local n = math.min(#t, 10) local dx, dy = (n > 1 and w * .22 / (n - 1) or 0), (n > 1 and h * .52 / (n - 1) or 0) local ww, a = w * (n > 1 and .74 or .94), h * (n > 1 and .19 or .4)
  local x0, y0 = x + w * .02, y + h * (n > 1 and .76 or .5)
  local function wave(p, col, th) local q = p * (#t - 1) local i = math.min(math.floor(q), #t - 1) local f = q - i local A, B, o = t[i + 1], t[math.min(i + 2, #t)], {} local s = p * (n - 1)
    if map and col & 0xFF > 0x50 then local N, L = 120, #A - 1 -- (the row behind it stays as the table is)
      for k = 0, N do local u = map(k / N) % 1 * L local j = math.min(math.floor(u), L - 1) u = u - j local a1, b1 = A[j + 1] + (A[j + 2] - A[j + 1]) * u, B[j + 1] + (B[j + 2] - B[j + 1]) * u o[k * 2 + 1], o[k * 2 + 2] = x0 + s * dx + ww * k / N, y0 - s * dy - (a1 + (b1 - a1) * f) * a end return poly(dl, o, col, th) end
    for k = 1, #A do o[k * 2 - 1], o[k * 2] = x0 + s * dx + ww * (k - 1) / (#A - 1), y0 - s * dy - (A[k] + (B[k] - A[k]) * f) * a end poly(dl, o, col, th) end
  if n > 1 then for i = n, 1, -1 do wave((i - 1) / (n - 1), fade(c, 0x48), 1.1 * z) end end
  if live then wave(v, fade(c, 0xA0), 1.3 * z) wave(live, 0xFFFFFFFF, 1.8 * z) else wave(v, c, 2 * z) end
end
-- the envelope: places of its three handles, then the drawing. a, d, s, r = knob places 0..1
function K.env(x, y, w, h, a, d, s, r) local L = w * .27 local x1 = x + 4 + a * (L - 4) local x2 = x1 + 5 + d * (L - 5) local x3 = x + w * .72 local x4 = x3 + 4 + r * (L - 6) local top, bot = y + 7, y + h - 6 return { { x1, top }, { x2, bot - s * (bot - top) }, { x4, bot }, hold = x3, bot = bot, top = top, L = L } end
function K.envdraw(dl, x, y, w, h, z, X, Y, e, c, lit, live)
  -- live: the shape right now, while a modulator moves a knob; the set one stays behind it, dim, with its dots
  if live ~= true then ImGui.DrawList_AddRectFilled(dl, X(x), Y(y), X(x + w), Y(y + h), K.WELL, 3 * z) end
  local full = c if live and live ~= true then c = fade(c, 0x58) end
  if live ~= true then for i = 0, 4 do local q = Y(e.top + (e.bot - e.top) * i / 4) ImGui.DrawList_AddLine(dl, X(x + 3), q, X(x + w - 3), q, 0x232323FF) end end
  local t = { { X(x + 4), Y(e.bot) }, { X(e[1][1]), Y(e.top) } }
  for i = 1, 12 do local q = i / 12 t[#t + 1] = { X(e[1][1] + (e[2][1] - e[1][1]) * q), Y(e[2][2] + (e.top - e[2][2]) * (exp(-3.5 * q) - exp(-3.5)) / (1 - exp(-3.5))) } end line(dl, t, c, 1.8 * z)
  local a, b, yy = X(e[2][1]), X(e.hold), Y(e[2][2]) local q = a
  if e.loop then -- (once more up and down, as wide as there is room for)
    t = { { a, yy }, { a + (b - a) * .4, Y(e.top) } } for i = 1, 10 do local s = i / 10 t[#t + 1] = { a + (b - a) * (.4 + .6 * s), Y(e[2][2] + (e.top - e[2][2]) * (exp(-3.5 * s) - exp(-3.5)) / (1 - exp(-3.5))) } end line(dl, t, fade(c, live == true and 0xB0 or 0x90), 1.4 * z) q = b
  end
  while q < b do ImGui.DrawList_AddLine(dl, q, yy, math.min(q + 5 * z, b), yy, c, 1.5 * z) q = q + 9 * z end
  t = {} for i = 0, 12 do local s = i / 12 t[#t + 1] = { X(e.hold + (e[3][1] - e.hold) * s), Y(e.bot + (e[2][2] - e.bot) * (exp(-3.5 * s) - exp(-3.5)) / (1 - exp(-3.5))) } end line(dl, t, c, 1.8 * z)
  if live == true then return elseif live then K.envdraw(dl, x, y, w, h, z, X, Y, live, full, nil, true) end
  for i = 1, 3 do ImGui.DrawList_AddCircleFilled(dl, X(e[i][1]), Y(e[i][2]), (lit == i and 5.5 or 4) * z, lit == i and 0xFFFFFFFF or full, 16) end
end
-- a row of steps: n of them, v(i) = how high 0..1, live(i) = how high now, at = the one that sounds, lit = under the mouse
function K.steps(dl, x, y, w, h, z, c, n, v, live, at, lit, mid, semi)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, K.WELL, 3 * z) local sw, y0, H = (w - 4 * z) / n, y + h - 3 * z, h - 6 * z
  if semi and z > .55 then local k = mid and 24 or 12 for i = 0, k do local q = y0 - H * i / k ImGui.DrawList_AddLine(dl, x + 2 * z, q, x + w - 2 * z, q, i % 12 == 0 and 0x343434FF or 0x1C1C1CFF) end end
  local base = mid and y0 - H / 2 or y0
  for i = 1, n do local a, b, p = x + 2 * z + (i - 1) * sw, x + 2 * z + i * sw - 1.5 * z, v(i) local q = y0 - H * p
    if i == lit then ImGui.DrawList_AddRectFilled(dl, a, y + 2 * z, b, y + h - 2 * z, 0xFFFFFF12, 2 * z) end
    if (i - 1) % 4 == 0 and i > 1 then ImGui.DrawList_AddLine(dl, a - .75 * z, y + 2 * z, a - .75 * z, y + h - 2 * z, 0x3A3A3AFF) end
    ImGui.DrawList_AddRectFilled(dl, a, math.min(q, base), b, math.max(q, base), fade(c, at == i and 0xB0 or 0x55), 1.5 * z)
    ImGui.DrawList_AddRectFilled(dl, a, q - 1.2 * z, b, q + 1.2 * z, (at == i or lit == i) and 0xFFFFFFFF or c)
    if live(i) then local t = y0 - H * live(i) ImGui.DrawList_AddRectFilled(dl, a, t - 1 * z, b, t + 1 * z, 0xFFFFFFC0) end end
  if mid then ImGui.DrawList_AddLine(dl, x + 2 * z, base, x + w - 2 * z, base, 0x5A5A5AFF) end
end
-- an envelope with points: where they are (and the middles of the lines between), in the units of the window. A line takes
-- as much room as its time knob is turned open, so a point stays under the mouse and nothing else changes its size
local function bent(p, c) return c > .001 and p ^ (1 + 5 * c) or c < -.001 and 1 - (1 - p) ^ (1 - 5 * c) or p end
function K.pts(x, y, w, h, n, t, l, c) local e = { n = n, U = (w - 12) / n - 5, top = y + 7, bot = y + h - 7, x0 = x + 6, c = {} } local px, pl = e.x0, 0 local H = e.bot - e.top
  for i = 1, n do local qx = px + 5 + t(i) * e.U local cv = 2 * c(i) - 1 e.c[i] = cv e[i] = { qx, e.bot - l(i) * H, px, e.bot - (pl + (l(i) - pl) * bent(.5, cv)) * H, e.bot - pl * H } e[i].mx = (px + qx) / 2 px, pl = qx, l(i) end return e end
function K.ptsdraw(dl, x, y, w, h, z, X, Y, e, c, lit, bend, at, mode, now, live)
  if not live then ImGui.DrawList_AddRectFilled(dl, X(x), Y(y), X(x + w), Y(y + h), K.WELL, 3 * z)
    for i = 0, 4 do local q = Y(e.top + (e.bot - e.top) * i / 4) ImGui.DrawList_AddLine(dl, X(x + 3), q, X(x + w - 3), q, 0x232323FF) end
    -- where it waits, or from where it goes round
    if at then local q = X(e[at][1]) local yy = Y(e.top - 4) while yy < Y(e.bot) do ImGui.DrawList_AddLine(dl, q, yy, q, math.min(yy + 4 * z, Y(e.bot)), 0xFFFFFF70, 1.2 * z) yy = yy + 7 * z end
      if mode == "loop" then ImGui.DrawList_AddRectFilled(dl, X(e.x0), Y(e.bot + 2.5), q, Y(e.bot + 4.5), 0xFFFFFF60) end end end
  local t = {} for i = 1, e.n do local q = e[i] for s = i == 1 and 0 or 1, 12 do local p = s / 12 t[#t + 1] = { X(q[3] + (q[1] - q[3]) * p), Y(q[5] + (q[2] - q[5]) * bent(p, e.c[i])) } end end line(dl, t, live and 0xFFFFFFA0 or c, (live and 1.2 or 1.8) * z) if live then return end
  for i = 1, e.n do local q = e[i]
    if q[1] - q[3] > 9 then ImGui.DrawList_AddCircle(dl, X(q.mx), Y(q[4]), (bend == i and 4 or 2.6) * z, bend == i and 0xFFFFFFFF or fade(c, 0xB0), 12, 1.3 * z) end
    ImGui.DrawList_AddCircleFilled(dl, X(q[1]), Y(q[2]), (lit == i and 5.5 or 4) * z, lit == i and 0xFFFFFFFF or c, 16) end
  if now and now >= 1 then local i = math.min(math.floor(now), e.n) local p, q = math.min(now - i, 1), e[i] if q then ImGui.DrawList_AddCircleFilled(dl, X(q[3] + (q[1] - q[3]) * p), Y(q[5] + (q[2] - q[5]) * bent(p, e.c[i])), 3 * z, 0xFFFFFFFF, 12) end end
end
return K
end
