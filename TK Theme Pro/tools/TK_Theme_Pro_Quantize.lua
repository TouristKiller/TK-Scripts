-- @noindex
-- TK Theme Pro: the Quantize panel, after Studio Pro's. The note value and its kind (Straight with
-- Swing, Triplet, Quintuplet, Septuplet), Start, End, Velocity and Range, five presets, and the
-- buttons Quantize and Restore Timing. The Q key of the tool bar opens and closes it; run again,
-- it closes.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EXT = "TK Theme Pro Quantize"
if r.set_action_options then r.set_action_options(1 | 4) end    -- run again: close; toggle state on
local G = dofile(HERE .. "grid.lua")
local T = dofile(HERE .. "tools.lua")
local LOOK = dofile(HERE .. "look.lua")

local _, _, section, id = r.get_action_context()
local function state(v)
  if id and id > 0 then r.SetToggleCommandState(section, id, v) r.RefreshToolbar2(section, id) end
end

-- ---------------------------------------------------------------- colours, as the menus

local C
local function colours()
  local v = LOOK.get()
  local bg, frame = LOOK.mapper(v, "background"), LOOK.mapper(v, "frame")
  local light = v.light == 1
  C = {
    face = LOOK.hex(bg, 0x1F2226), rim = LOOK.hex(frame, 0x181B1E), edge = LOOK.hex(bg, 0x373C42),
    key = LOOK.hex(bg, 0x2B2F34), hover = LOOK.hex(bg, 0x353A40), text = LOOK.hex(bg, 0xC7CFD8),
    dim = LOOK.hex(bg, 0x7D848C), grey = LOOK.hex(bg, 0x55595F),
    blue = light and 0x0B89FF or 0x005EB5, fill = light and 0x7DBEFA or 0x1D4A75, on = 0xF4F6F6,
  }
end
colours()

-- ---------------------------------------------------------------- what is set

local VALUES = { 1, 1 / 2, 1 / 4, 1 / 8, 1 / 16, 1 / 32, 1 / 64 }
local KINDS = { "Straight", "Triplet", "Quintuplet", "Septuplet" }
local function kind_of(name) for _, k in ipairs(G.KINDS) do if k[1] == name then return k end end end

local function slot() return math.tointeger(tonumber(r.GetExtState(EXT, "slot"))) or 1 end
local function save_slot()                    -- what is set now goes into the preset that is on
  local g, s = G.value(), T.qset()
  r.SetExtState(EXT, "slot" .. slot(), ("%.12g %d %.6g %g %g %g %g"):format(g.div, g.swing, g.amount, s.start, s["end"], s.range, s.velocity), true)
end
local function load_slot(n)
  local div, swing, amount, a, b, c, d = r.GetExtState(EXT, "slot" .. n):match("^(%S+) (%d) (%S+) (%S+) (%S+) (%S+) (%S+)$")
  r.SetExtState(EXT, "slot", tostring(n), true)
  if not div then return save_slot() end      -- an empty one starts as what is set now
  G.set(tonumber(div), tonumber(swing), tonumber(amount))
  T.set_qset({ start = tonumber(a), ["end"] = tonumber(b), range = tonumber(c), velocity = tonumber(d) })
end

local function set_value(base)
  local g = G.value()
  local k = g.kind or G.KINDS[1]
  if k[1] == "Swing" then G.set(base, 1, g.amount) return end
  G.set(math.min(base, k[1] == "Straight" and 4 or 1) * k[2], 0, g.amount)
end
local function set_kind(name)
  local g, k = G.value(), kind_of(name)
  G.set(math.min(g.base or g.div, name == "Straight" and 4 or 1) * k[2], 0, g.amount)
end
local function swing() local g = G.value() return g.swing == 1 and g.amount * 100 or 0 end
local function set_swing(v)
  local g = G.value()
  local base = math.min(1, g.base or g.div)
  if v <= 0 then G.set(base, 0, 0) else G.set(base, 1, v / 100) end
end
local function param(name) return function() return T.qset()[name] end end
local function set_param(name)
  return function(v)
    local s = T.qset()
    s[name] = v
    T.set_qset(s)
  end
end
local function can() return r.CountSelectedMediaItems(0) > 0 or T.notes() ~= nil end

-- ---------------------------------------------------------------- the parts, in pixels at 100 %

local ROW1, ROW2, H = 10, 42, 24
local parts = {}
local function add(p) parts[#parts + 1] = p return p end
for i, v in ipairs(VALUES) do
  add({ kind = "button", x = 10 + (i - 1) * 38, y = ROW1, w = 37, text = "1/" .. math.floor(1 / v + 0.5),
    lit = function() local g = G.value() return g.base and math.abs(g.base - v) < 1e-9 and (g.kind or {})[1] ~= "Dotted" end,
    act = function() set_value(v) end, tip = "Note value" })
end
for i, k in ipairs(KINDS) do
  add({ kind = "button", x = 10 + (i - 1) * 66.5, y = ROW2, w = 65.5, text = k,
    lit = function() local g = G.value() local n = g.kind and g.kind[1] return n == k or k == "Straight" and n == "Swing" end,
    act = function() set_kind(k) end })
end
local function slider(x, y, label, get, set, default, grey)
  return add({ kind = "slider", x = x, y = y, w = 150, text = label, get = get, set = set, default = default, grey = grey })
end
slider(296, ROW1, "Swing", swing, set_swing, 0, function() local g = G.value() return g.swing ~= 1 and (g.kind or {})[1] ~= "Straight" end)
slider(296, ROW2, "Velocity", param("velocity"), set_param("velocity"), 0)
slider(456, ROW1, "Start", param("start"), set_param("start"), 100)
slider(456, ROW2, "End", param("end"), set_param("end"), 0)
slider(616, ROW1, "Range", param("range"), set_param("range"), 100)
add({ kind = "button", x = 616, y = ROW2, w = 150, text = "Quantize", strong = true, grey = function() return not can() end,
  act = function() T.quantize() end })
for i = 1, 5 do
  add({ kind = "button", x = 786 + (i - 1) * 28, y = ROW1, w = 27, text = tostring(i), lit = function() return slot() == i end,
    act = function() if slot() ~= i then save_slot() load_slot(i) end end })
end
add({ kind = "button", x = 786, y = ROW2, w = 139, text = "Restore Timing", grey = function() return not can() end,
  act = function() T.restore() end })
local LINES = { 286, 606 + 0, 776 }
local W = 935

-- ---------------------------------------------------------------- the window

local function at()
  local x, y = r.GetExtState(EXT, "x"), r.GetExtState(EXT, "y")
  if x ~= "" then return tonumber(x), tonumber(y) end
  local ax, ay = r.GetExtState(EXT, "at"):match("(%-?%d+) (%-?%d+)")
  return tonumber(ax) or 200, tonumber(ay) or 200
end
gfx.ext_retina = 1
local wx, wy = at()
gfx.init("Quantize", W, 76, tonumber(r.GetExtState(EXT, "dock")) or 0, wx, wy)
local s = gfx.ext_retina or 1
if s ~= 1 then gfx.quit() gfx.init("Quantize", math.floor(W * s), math.floor(76 * s), tonumber(r.GetExtState(EXT, "dock")) or 0, wx, wy) end
local function px(v) return math.floor(v * s + 0.5) end
r.SetExtState(EXT, "open", "1", false)
state(1)

local function ink(c) gfx.set((c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, 1) end
local function box(x, y, w, h, c)
  ink(c)
  gfx.rect(x + 1, y, w - 2, h)
  gfx.rect(x, y + 1, 1, h - 2)
  gfx.rect(x + w - 1, y + 1, 1, h - 2)
end
local function text_in(t, x, y, w, h, c, align)
  ink(c)
  local tw, th = gfx.measurestr(t)
  gfx.x = align == "l" and x or align == "r" and x + w - tw or x + (w - tw) // 2
  gfx.y = y + (h - th) // 2
  gfx.drawstr(t)
end

local hot, drag, last_click, shown_look = nil, nil, 0, nil
local function draw()
  ink(C.face)
  gfx.rect(0, 0, gfx.w, gfx.h)
  ink(C.edge)
  for _, x in ipairs(LINES) do gfx.rect(px(x + 5), px(ROW1), 1, px(ROW2 + H - ROW1)) end
  gfx.setfont(1, "Arial", px(13))
  for _, p in ipairs(parts) do
    local x, y, w, h = px(p.x), px(p.y), px(p.x + p.w) - px(p.x), px(H)
    local grey = p.grey and p.grey()
    if p.kind == "button" then
      local lit = p.lit and p.lit()
      box(x, y, w, h, lit and C.blue or (hot == p and not grey) and C.hover or p.strong and C.edge or C.key)
      text_in(p.text, x, y, w, h, grey and C.grey or lit and C.on or C.text)
    else
      local v = p.get()
      box(x, y, w, h, C.rim)
      if not grey and v > 0 then
        ink(drag and drag.p == p and C.blue or C.fill)
        gfx.rect(x + 1, y + 1, math.max(1, math.floor((w - 2) * v / 100 + 0.5)), h - 2)
      end
      text_in(p.text, x + px(8), y, w - px(16), h, grey and C.grey or C.dim, "l")
      text_in(("%d %%"):format(math.floor(v + 0.5)), x + px(8), y, w - px(16), h, grey and C.grey or (hot == p or drag) and C.on or C.text, "r")
    end
  end
  gfx.update()
end

local function under(x, y)
  for _, p in ipairs(parts) do
    if x >= px(p.x) and x < px(p.x + p.w) and y >= px(p.y) and y < px(p.y + H) then return p end
  end
end

local was, shown = 0, nil
local function quit()
  local dock, x, y = gfx.dock(-1, 0, 0, 0, 0)
  r.SetExtState(EXT, "dock", tostring(dock), true)
  if dock == 0 then
    r.SetExtState(EXT, "x", tostring(math.floor(x)), true)
    r.SetExtState(EXT, "y", tostring(math.floor(y)), true)
  end
  r.DeleteExtState(EXT, "open", false)
  state(0)
end
r.atexit(quit)

local function loop()
  local c = gfx.getchar()
  if c == -1 or c == 27 then return gfx.quit() end
  if r.GetExtState(EXT, "close") ~= "" then r.DeleteExtState(EXT, "close", false) return gfx.quit() end
  if r.GetExtState(LOOK.EXT, "now") ~= (shown_look or "") then shown_look = r.GetExtState(LOOK.EXT, "now") colours() shown = nil end
  local x, y, cap = gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap
  local p = under(x, y)
  hot = p
  local down = cap & 1 == 1
  if down and was & 1 == 0 and p and not (p.grey and p.grey()) then
    if p.kind == "button" then p.act() save_slot()
    else
      local now = r.time_precise()
      if now - last_click < 0.3 then p.set(p.default) save_slot() last_click = 0
      else drag = { p = p, x = x, v = p.get() } last_click = now end
    end
  end
  if drag and down then
    local v = math.max(0, math.min(100, drag.v + (x - drag.x) / (px(drag.p.w) - 2) * 100 * (cap & 4 == 4 and 0.1 or 1)))
    if math.floor(v + 0.5) ~= math.floor(drag.p.get() + 0.5) then drag.p.set(math.floor(v + 0.5)) end
  elseif drag then drag = nil save_slot() end
  if gfx.mouse_wheel ~= 0 then
    if p and p.kind == "slider" and not (p.grey and p.grey()) then
      p.set(math.max(0, math.min(100, math.floor(p.get() + 0.5) + (gfx.mouse_wheel > 0 and 1 or -1) * (cap & 4 == 4 and 1 or 5))))
      save_slot()
    end
    gfx.mouse_wheel = 0
  end
  was = cap
  local g = G.value()
  local want = table.concat({ g.div, g.swing, g.amount, r.GetExtState(T.EXT, "qset"), slot(), tostring(hot), tostring(drag and drag.p),
    tostring(can()), gfx.w, gfx.h }, " ")
  if want ~= shown then shown = want draw() end
  r.defer(loop)
end
loop()
