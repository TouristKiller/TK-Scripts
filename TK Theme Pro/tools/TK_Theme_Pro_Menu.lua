-- @noindex
-- TK Theme Pro: the menus of the tool bar, drawn in the look of Studio Pro's (a dark box with a
-- double edge, rows of 26 px, a blue bar under the mouse, icons on the left). The bar starts it
-- with the rows in ExtState "TK Theme Pro Menu" and reads "pick" back: a row's number, or 0.
-- A window of its own (gfx, made borderless with js_ReaScriptAPI); there is no use in running it
-- by hand or putting it on a key.
local r = reaper
local EXT = "TK Theme Pro Menu"
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local TITLE = "TK Theme Pro menu"
if r.set_action_options then r.set_action_options(1) end    -- started again while open: just close

local function bye(pick)
  r.SetExtState(EXT, "pick", tostring(pick or 0), false)
  r.DeleteExtState(EXT, "open", false)
  gfx.quit()
end
if not (r.JS_Window_Find and r.JS_Window_SetStyle) then return bye(0) end

-- ---------------------------------------------------------------- what to show

-- one row a line: kind (r row, s line, h header, u a menu in the menu starts, e it ends),
-- number, flags (c checked, g greyed), icon, text; tab between
local function read_rows()
  local root, stack = { rows = {} }, {}
  local cur = root
  for line in (r.GetExtState(EXT, "rows") .. "\n"):gmatch("(.-)\n") do
    local kind, id, flags, icon, text = line:match("^(%a)\t(%-?%d*)\t(%a*)\t([%w_]*)\t(.*)$")
    if kind == "u" then
      local row = { text = text, sub = { rows = {} } }
      cur.rows[#cur.rows + 1] = row
      stack[#stack + 1] = cur
      cur = row.sub
    elseif kind == "e" then cur = table.remove(stack) or root
    elseif kind == "s" then cur.rows[#cur.rows + 1] = { line = true }
    elseif kind then
      cur.rows[#cur.rows + 1] = { id = tonumber(id), text = text, head = kind == "h", checked = flags:find("c") ~= nil,
        grey = flags:find("g") ~= nil, icon = icon ~= "" and icon or nil }
    end
  end
  return root
end
local ROOT = read_rows()
local s = tonumber(r.GetExtState(EXT, "scale")) or 1
local sheet = tonumber(r.GetExtState(EXT, "sheet")) or 100
local pictures = r.GetExtState(EXT, "pictures")
local ax, ay = r.GetExtState(EXT, "at"):match("(%-?%d+) (%-?%d+)")
local lift = tonumber(r.GetExtState(EXT, "at"):match("%S+ %S+ (%d+)"))        -- how high the key above it is, in real pixels
ax, ay = tonumber(ax) or 0, tonumber(ay) or 0
local function px(v) return math.floor(v * s + 0.5) end

-- colours: Studio Pro's, measured, through the look of the theme (light or dark)
local LOOK = dofile(HERE .. "look.lua")
local v = LOOK.get()
local bg, frame = LOOK.mapper(v, "background"), LOOK.mapper(v, "frame")
local light = v.light == 1
local C = {
  face = LOOK.hex(bg, 0x1F2226), rim = LOOK.hex(frame, 0x181B1E), edge = LOOK.hex(bg, 0x373C42),
  text = LOOK.hex(bg, 0xC7CFD8), grey = LOOK.hex(bg, 0x65696F), line = LOOK.hex(frame, 0x2B2F34),
  blue = light and 0x0B89FF or 0x005EB5, on = 0xF4F6F6, key = 0xFF00FF,      -- key: not drawn (see through)
}
local MAP = dofile(HERE .. "../toolbar/map.lua")[sheet] or {}
local fscale = s * 100 / sheet
gfx.loadimg(1, HERE .. "../toolbar/" .. sheet .. ".png")
local inks = pictures ~= "" and gfx.loadimg(3, pictures .. sheet .. "ink.png") >= 0

-- ---------------------------------------------------------------- sizes

local ROW, LINE, RIM, ICON_X, TEXT_X = 26, 9, 4, 19.5, 36
gfx.setfont(1, "Arial", px(15))
local function measure(m)
  local w, y = 0, RIM
  m.wide = false
  for _, row in ipairs(m.rows) do
    row.y = y
    if row.line then y = y + LINE
    else
      y = y + ROW
      w = math.max(w, gfx.measurestr(row.text) / s + (row.head and 2 * TEXT_X or TEXT_X + (row.sub and 34 or 22)))
    end
  end
  m.w, m.h = math.max(150, math.ceil(w)), y + RIM
end
local function all(m) measure(m) for _, row in ipairs(m.rows) do if row.sub then all(row.sub) end end end
all(ROOT)

-- where everything is, in pixels of the window: the menu, and an open menu in the menu next to it
local open                                    -- the row whose menu is open
local function boxes()
  local list = { { m = ROOT, x = 0, y = 0 } }
  if open then
    local sub = open.sub
    list[2] = { m = sub, x = px(ROOT.w) - px(RIM), y = math.max(0, px(open.y - RIM)) }
  end
  return list
end
local function size()
  local w, h = 0, 0
  for _, b in ipairs(boxes()) do
    w, h = math.max(w, b.x + px(b.m.w)), math.max(h, b.y + px(b.m.h))
  end
  return w, h
end

-- keep it on the screen it opens on
local W, H = size()
local L, T, R, B = r.my_getViewport(0, 0, 0, 0, ax, ay, ax + 1, ay + 1, true)
local wx, wy = math.max(L, math.min(ax, R - W - px(ROOT.w))), ay
if wy + px(ROOT.h) > B then wy = math.max(T, ay - px(ROOT.h) - (lift or px(40))) end

gfx.init(TITLE, W, H, 0, -30000, -30000)
local hwnd = r.JS_Window_Find(TITLE, true)
if not hwnd then return bye(0) end
r.JS_Window_SetStyle(hwnd, "POPUP")
if r.JS_Window_SetOpacity then r.JS_Window_SetOpacity(hwnd, "COLOR", C.key) end
r.JS_Window_SetZOrder(hwnd, "TOPMOST")
local function place()
  local w, h = size()
  r.JS_Window_SetPosition(hwnd, wx, wy, w, h)
end
place()
r.JS_Window_SetForeground(hwnd)
r.SetExtState(EXT, "open", "1", false)

-- ---------------------------------------------------------------- drawing

local function ink(c) gfx.set((c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, 1) end
local function round_rect(x, y, w, h, rad)
  gfx.rect(x + rad, y, w - 2 * rad, h)
  gfx.rect(x, y + rad, rad, h - 2 * rad)
  gfx.rect(x + w - rad, y + rad, rad, h - 2 * rad)
  for _, c in ipairs({ { x + rad, y + rad }, { x + w - rad - 1, y + rad }, { x + rad, y + h - rad - 1 }, { x + w - rad - 1, y + h - rad - 1 } }) do
    gfx.circle(c[1], c[2], rad, true, false)        -- no soft edge: it would mix with the see-through colour
  end
end
local function icon(name, cx, cy, on)
  local m = MAP[on and name .. "_on" or not inks and name .. "_hover" or name]    -- dark: a little lighter, as Studio Pro's
  if not m then return end
  local k = 0.76 * fscale                       -- the bar's icons, a little smaller (Studio Pro's are 12 px)
  local w, h = math.floor(m[3] * k + 0.5), math.floor(m[4] * k + 0.5)
  gfx.blit(not on and inks and 3 or 1, 1, 0, m[1], m[2], m[3], m[4], math.floor(cx - w / 2 + 0.5), math.floor(cy - h / 2 + 0.5), w, h)
end
local function tick(cx, cy, col)              -- a check mark
  ink(col)
  local a = px(1.4)
  for d = -a / 2, a / 2, 0.5 do
    gfx.line(cx - px(4), cy + d, cx - px(1.5), cy + px(2.5) + d, 1)
    gfx.line(cx - px(1.5), cy + px(2.5) + d, cx + px(4), cy - px(3) + d, 1)
  end
end

local hot                                     -- { box, row } under the mouse or picked with the keys
local function draw()
  ink(C.key)
  gfx.rect(0, 0, gfx.w, gfx.h)
  for _, b in ipairs(boxes()) do
    local m, x0, y0 = b.m, b.x, b.y
    local w, h = px(m.w), px(m.h)
    ink(C.edge) round_rect(x0, y0, w, h, px(3))
    ink(C.rim) gfx.rect(x0 + 1, y0 + 1, w - 2, h - 2)
    ink(C.face) gfx.rect(x0 + px(RIM), y0 + px(RIM), w - 2 * px(RIM), h - 2 * px(RIM))
    for _, row in ipairs(m.rows) do
      local y = y0 + px(row.y)
      if row.line then
        ink(C.line)
        gfx.rect(x0 + px(10), y + px(LINE) // 2, w - px(20), 1)
      else
        local lit = hot and hot.row == row or open == row and b.m == ROOT
        local cy = y + px(ROW) // 2
        if lit then ink(C.blue) round_rect(x0 + px(RIM), y, w - 2 * px(RIM), px(ROW), px(3)) end
        gfx.setfont(1)
        local tw, th = gfx.measurestr(row.text)
        ink(row.grey and not row.head and C.grey or lit and C.on or C.text)
        if row.head then gfx.x = x0 + (w - tw) // 2 else gfx.x = x0 + px(TEXT_X) end
        gfx.y = cy - th // 2
        gfx.drawstr(row.text)
        if row.icon then
          icon(row.icon, x0 + px(ICON_X), cy, lit)
          if row.checked then
            ink(lit and C.on or 0x0B89FF)
            gfx.rect(x0 + px(ICON_X - 6), cy + px(8), px(12), math.max(2, px(2)))
          end
        elseif row.checked then tick(x0 + px(ICON_X), cy, row.grey and C.grey or lit and C.on or C.text) end
        if row.sub then
          ink(lit and C.on or C.text)
          local ex = x0 + w - px(15)
          gfx.triangle(ex, cy - px(4), ex, cy + px(4), ex + px(4), cy)
        end
      end
    end
  end
  gfx.update()
end

-- ---------------------------------------------------------------- the mouse and the keys

local function usable(row) return row and not row.line and not row.head and not row.grey end
local function at(x, y)                        -- the row under a place in the window
  local list = boxes()
  for i = #list, 1, -1 do
    local b = list[i]
    if x >= b.x and x < b.x + px(b.m.w) and y >= b.y and y < b.y + px(b.m.h) then
      for _, row in ipairs(b.m.rows) do
        local top = b.y + px(row.y)
        if not row.line and y >= top and y < top + px(ROW) then return { box = b, row = row } end
      end
      return { box = b }
    end
  end
end
local function choose(row)
  if row.sub then
    open = row
    place()
    return
  end
  bye(row.id)
end
local function move(by)                       -- up and down with the keys, in the menu that is last open
  local m = open and open.sub or ROOT
  local list = {}
  for _, row in ipairs(m.rows) do if usable(row) then list[#list + 1] = row end end
  if #list == 0 then return end
  local i = 0
  for k, row in ipairs(list) do if hot and hot.row == row then i = k end end
  i = (i - 1 + by) % #list + 1
  hot = { row = list[i] }
end

local was_down = r.JS_Mouse_GetState(3) ~= 0  -- the press that opened it doesn't count
local down_row, sub_at, shown = nil, 0, nil
local main = r.GetMainHwnd()
local function reapers(h)                     -- a window of REAPER's own: the main one, the bar, a docker...
  if not h or h == hwnd or h == main then return true end
  if r.JS_Window_GetParent and r.JS_Window_GetParent(h) == main then return true end
  return r.JS_Window_GetRelated ~= nil and r.JS_Window_GetRelated(h, "OWNER") == main
end
local function loop()
  local c = gfx.getchar()
  if c == -1 then return bye(0) end
  if r.GetExtState(EXT, "close") ~= "" then r.DeleteExtState(EXT, "close", false) return bye(0) end
  if c == 27 then
    if open then open, hot = nil, nil place() else return bye(0) end
  elseif c == 30064 then move(-1)                                                                -- up
  elseif c == 1685026670 then move(1)                                                            -- down
  elseif c == 1919379572 and hot and hot.row and hot.row.sub then open = hot.row place() move(1)  -- right
  elseif c == 1818584692 and open then hot = { row = open } open = nil place()                   -- left
  elseif (c == 13 or c == 32) and hot and usable(hot.row) then return choose(hot.row) end

  local mx, my = r.GetMousePosition()
  local left, top = r.JS_Window_ClientToScreen(hwnd, 0, 0)
  local under = at(mx - left, my - top)
  local buttons = r.JS_Mouse_GetState(3)
  local pressed = buttons ~= 0 and not was_down
  was_down = buttons ~= 0
  local now = r.time_precise()
  if under and usable(under.row) then
    if not hot or hot.row ~= under.row then hot, sub_at = under, now end
    -- a menu in the menu opens after a moment under the mouse; another row of the first menu closes it
    if under.row.sub and open ~= under.row and now - sub_at > 0.25 then open = under.row place()
    elseif open and under.box.m == ROOT and not under.row.sub and now - sub_at > 0.25 then open = nil place() end
  elseif under and hot and hot.box then hot = nil end
  if pressed then
    if not under then return bye(0) end       -- a click somewhere else: nothing
    down_row = under.row
  elseif buttons == 0 and down_row then       -- a row picks when the button comes up on it, as in Windows
    local row = down_row
    down_row = nil
    if under and under.row == row and usable(row) then return choose(row) end
  end
  if not reapers(r.JS_Window_GetForeground()) then return bye(0) end    -- gone to another program
  local want = tostring(hot and hot.row) .. tostring(open) .. gfx.w .. gfx.h
  if want ~= shown then shown = want draw() end
  r.defer(loop)
end
r.atexit(function()
  if r.GetExtState(EXT, "open") ~= "" then
    r.SetExtState(EXT, "pick", "0", false)
    r.DeleteExtState(EXT, "open", false)
  end
end)
loop()
