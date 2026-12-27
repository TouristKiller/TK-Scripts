-- @noindex
-- TK Theme Pro: Start, after Studio Pro's Start page. New, open, templates; your recent projects
-- (pin the ones you keep coming back to), all projects in your project folder, and your setup.
-- It stays open until you close it: Esc, its close box, or run it again (the house on the tool bar).
-- It draws only when something changed.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EXT = "TK Theme Pro Start"
if r.set_action_options then r.set_action_options(1 | 4) end
local LOOK = dofile(HERE .. "look.lua")
local T = dofile(HERE .. "tools.lua")
local PAL = dofile(HERE .. "../TK_Theme_Pro_Palette.lua")
PAL.renew_start()
local at_start = PAL.at_start("start")         -- read once: it is a file
local WIN = r.GetOS():find("Win") ~= nil

local _, _, section, cmd_id = r.get_action_context()
local function state(v)
  if cmd_id and cmd_id > 0 then r.SetToggleCommandState(section, cmd_id, v) r.RefreshToolbar2(section, cmd_id) end
end

-- ---------------------------------------------------------------- colours, as the menus and the Scratch Pad

local C
local function colours()
  local v = LOOK.get()
  local bg, frame = LOOK.mapper(v, "background"), LOOK.mapper(v, "frame")
  local light = v.light == 1
  C = {
    face = LOOK.hex(bg, 0x1F2226), lane = LOOK.hex(bg, 0x24282C), lane2 = LOOK.hex(bg, 0x212528), rim = LOOK.hex(frame, 0x181B1E),
    edge = LOOK.hex(bg, 0x373C42), key = LOOK.hex(bg, 0x2B2F34), hover = LOOK.hex(bg, 0x353A40), text = LOOK.hex(bg, 0xC7CFD8),
    dim = LOOK.hex(bg, 0x7D848C), grid = LOOK.hex(bg, 0x2E3338), bar = LOOK.hex(bg, 0x3A4047),
    blue = light and 0x0B89FF or 0x005EB5, on = 0xF4F6F6, light = light,
  }
end
colours()

-- ---------------------------------------------------------------- the window

gfx.ext_retina = 1
if r.GetExtState(EXT, "layout") ~= "2" then          -- the Studio Pro layout needs more room than the first one
  r.DeleteExtState(EXT, "w", true) r.DeleteExtState(EXT, "h", true) r.SetExtState(EXT, "layout", "2", true)
end
-- never in the docker of the tool bar: it would be a narrow tab there (and an older version could
-- leave Start in that docker)
local dock = math.tointeger(tonumber(r.GetExtState(EXT, "dock"))) or 0
local bar_dock = math.tointeger(tonumber(r.GetExtState("TK Theme Pro Toolbar", "place"):match("^%d+"))) or 0
if dock & 1 == 1 and bar_dock & 1 == 1 and dock >> 8 & 15 == bar_dock >> 8 & 15 then dock = 0 end
gfx.init("Start", tonumber(r.GetExtState(EXT, "w")) or 1120, tonumber(r.GetExtState(EXT, "h")) or 780,
  dock, tonumber(r.GetExtState(EXT, "x")) or 260, tonumber(r.GetExtState(EXT, "y")) or 140)
r.SetExtState(EXT, "open", "1", false)
state(1)
local s = 1
local function px(v) return math.floor(v * s + 0.5) end

-- ---------------------------------------------------------------- the projects

local function list_of(key)                    -- a list of paths kept in the ExtState
  local t = {}
  for p in (r.GetExtState(EXT, key) .. "\n"):gmatch("([^\n|]*)[\n|]") do if p ~= "" then t[#t + 1] = p end end
  return t
end
local function keep(key, t) r.SetExtState(EXT, key, table.concat(t, "|"), true) end      -- (reaper.ini keeps one line only)
local function same(p) return WIN and p:gsub("/", "\\"):lower() or p end    -- one spelling of a path, to compare
local function has(t, p) p = same(p) for k, v in ipairs(t) do if same(v) == p then return k end end end
local function exists(p) local f = io.open(p) if f then f:close() return true end end
local function name_of(p) return (p:match("([^\\/]+)$") or p):gsub("%.[Rr][Pp][Pp]$", "") end
local function folder_of(p) return p:match("^(.*)[\\/][^\\/]*$") or "" end

local function recent()                        -- REAPER's list, newest first; pinned ones on top
  local list, f = {}, io.open(r.get_ini_file())
  if f then
    local inside = false
    for line in f:lines() do
      local sec = line:match("^%[(.-)%]")
      if sec then inside = sec == "Recent"
      elseif inside then
        local n, p = line:match("^recent(%d+)=(.+)$")
        if n then list[#list + 1] = { tonumber(n), p } end
      end
    end
    f:close()
  end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  local pins, hidden, out, seen = list_of("pins"), list_of("hidden"), {}, {}
  for _, p in ipairs(pins) do if exists(p) then out[#out + 1] = p seen[same(p)] = true end end
  for _, e in ipairs(list) do
    local p = e[2]
    if not seen[same(p)] and not has(hidden, p) and exists(p) then out[#out + 1] = p seen[same(p)] = true end
  end
  return out
end

local function scan(dir, depth, out, limit)
  local k = 0
  while #out < limit do
    local f = r.EnumerateFiles(dir, k)
    if not f then break end
    if f:lower():match("%.rpp$") then out[#out + 1] = dir .. (WIN and "\\" or "/") .. f end
    k = k + 1
  end
  if depth > 0 then
    k = 0
    while #out < limit do
      local sub = r.EnumerateSubdirectories(dir, k)
      if not sub then break end
      if not sub:match("^%.") and sub:lower() ~= "backups" then scan(dir .. (WIN and "\\" or "/") .. sub, depth - 1, out, limit) end
      k = k + 1
    end
  end
  return out
end
local function project_folder()
  local p = r.get_config_var_string and select(2, r.get_config_var_string("defsavepath")) or ""
  if p == "" then p = (os.getenv("USERPROFILE") or os.getenv("HOME") or "") .. "/Documents/REAPER Media" end
  return (p:gsub("[\\/]+$", ""))
end
local function projects()
  local list = scan(project_folder(), 3, {}, 3000)
  table.sort(list, function(a, b) return name_of(a):lower() < name_of(b):lower() end)
  return list
end
local function templates()
  local list = scan(r.GetResourcePath() .. (WIN and "\\" or "/") .. "ProjectTemplates", 2, {}, 500)
  table.sort(list, function(a, b) return name_of(a):lower() < name_of(b):lower() end)
  return list
end

-- what a project is: when it changed, its tempo and sample rate (from its first lines), made once
local facts = {}
local function fact(p)
  if facts[p] then return facts[p] end
  local t = {}
  if r.JS_File_Stat then
    local ok, _, _, modified = r.JS_File_Stat(p)
    if ok == 0 and modified then
      t.when = modified:sub(1, 16):gsub("^(%d+)%.(%d+)%.(%d+)", "%3-%2-%1")
      local Y, Mo, D, h, mi, se = modified:match("^(%d+)%.(%d+)%.(%d+) (%d+):(%d+):(%d+)")
      if Y then t.time = os.time({ year = tonumber(Y), month = tonumber(Mo), day = tonumber(D), hour = tonumber(h), min = tonumber(mi), sec = tonumber(se) }) end
    end
  end
  local f = io.open(p)
  if f then
    for _ = 1, 150 do
      local line = f:read("l")
      if not line or line:find("^%s*<TRACK") then break end
      local bpm, a, b = line:match("^%s*TEMPO ([%d%.]+) (%d+) (%d+)")
      if bpm then t.bpm = ("%g BPM %s/%s"):format(math.floor(tonumber(bpm) * 100 + 0.5) / 100, a, b) end
      local sr = line:match("^%s*SAMPLERATE (%d+)")
      if sr and tonumber(sr) > 0 then t.rate = ("%g kHz"):format(tonumber(sr) / 1000) end
    end
    f:close()
  end
  facts[p] = t
  return t
end

-- ---------------------------------------------------------------- drawing: Studio Pro's Start page, measured
-- Three columns (36 / 34 / 30 %) of panels (1D2227) with 4 px black seams under a 95 px head;
-- tabs 38 px (blue 005EB5, else 232526), list rows 24 px. No maker's logo: a word mark of our own.

local function ink(c, a) gfx.set((c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, a or 1) end
local function text(t, x, y, w, h, c, align)
  ink(c)
  local tw, th = gfx.measurestr(t)
  if tw > w then
    while #t > 1 and gfx.measurestr(t .. "…") > w do t = t:sub(1, -2) end
    t = t .. "…"
    tw = gfx.measurestr(t)
  end
  gfx.x = align == "c" and x + (w - tw) // 2 or align == "r" and x + w - tw or x
  gfx.y = y + (h - th) // 2
  gfx.drawstr(t)
end
local function box(x, y, w, h, c, a) ink(c, a) gfx.rect(x, y, w, h) end
local function mix(c, d, k)
  local function m(sh) return math.floor(((c >> sh) & 255) * (1 - k) + ((d >> sh) & 255) * k + 0.5) end
  return (m(16) << 16) | (m(8) << 8) | m(0)
end

-- Studio Pro's own greys, moved with the look like everything else
local S_
local function shades()
  local v = LOOK.get()
  local bg = LOOK.mapper(v, "background")
  S_ = {
    seam = LOOK.hex(bg, 0x0B0F13), head = LOOK.hex(bg, 0x1D252D), head2 = LOOK.hex(bg, 0x1D242B), panel = LOOK.hex(bg, 0x1D2227),
    tab = LOOK.hex(bg, 0x232526), field = LOOK.hex(bg, 0x1A2025), cell = LOOK.hex(bg, 0x272B30), row = LOOK.hex(bg, 0x262C32),
    blue = C.blue, white = C.light and 0x15191D or 0xF0F2F4, text = C.text, dim = C.dim,
  }
end

local TABS = { "Recent Files", "Projects", "Templates" }
local tab = tonumber(r.GetExtState(EXT, "tab")) or 1
local mtab = 1                                 -- Details / Notes
local search, typing = "", false
local scroll, scroll2 = 0, 0                   -- the list; the right column
local lists = {}                               -- what each tab shows, read when it is first needed
local function rows_of(k)
  if not lists[k] then lists[k] = k == 1 and recent() or k == 2 and projects() or templates() end
  if search == "" then return lists[k] end
  local out, q = {}, search:lower()
  for _, p in ipairs(lists[k]) do if name_of(p):lower():find(q, 1, true) then out[#out + 1] = p end end
  return out
end

local hot, places = nil, {}                    -- what the mouse is over; what is where (filled by draw)
local focus                                    -- the project the details are about: the last one the mouse was on
local hover_at, hover_on = 0, nil              -- for the tip with the date
local function place(name, x, y, w, h, data) places[#places + 1] = { name = name, x = x, y = y, w = w, h = h, data = data } end

-- dates in English, whatever language the system has (os.date follows it)
local DAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local function long_date(t, seconds)
  local d = os.date("*t", t)
  return ("%s, %s %d %d %02d:%02d%s"):format(DAYS[d.wday], MONTHS[d.month], d.day, d.year, d.hour, d.min, seconds and (":%02d"):format(d.sec) or "")
end
-- when it changed, as Studio Pro says it
local function ago(t)
  if not t then return "" end
  local now = os.time()
  local days = math.floor((os.time(os.date("*t", now)) - t) / 86400)
  local a, b = os.date("*t", t), os.date("*t", now)
  local months = (b.year - a.year) * 12 + b.month - a.month
  if days < 1 and a.day == b.day then return "Today" end
  if days < 2 then return "Yesterday" end
  if days < 31 then return days .. " days ago" end
  if months < 12 then return months <= 1 and "Last month" or months .. " months ago" end
  local years = b.year - a.year
  return years <= 1 and "Last year" or years .. " years ago"
end

-- the details of a project, read once: tracks and notes need the whole file
local details = {}
local function detail(p)
  if details[p] then return details[p] end
  local d = { tracks = 0, notes = {} }
  local f = io.open(p)
  if f then
    local in_notes = false
    for line in f:lines() do
      if line:find("^%s*<TRACK") then d.tracks = d.tracks + 1 end
      if in_notes then
        local n = line:match("^%s*|(.*)$")
        if n then d.notes[#d.notes + 1] = n else in_notes = false end
      elseif line:find("^%s*<NOTES") then in_notes = true end
    end
    f:close()
  end
  details[p] = d
  return d
end

-- icons, drawn: nothing taken from Studio Pro
local function icon_plus(cx, cy, c) ink(c) local a = px(11) gfx.rect(cx - a, cy - 1, 2 * a + 1, 2) gfx.rect(cx - 1, cy - a, 2, 2 * a + 1) end
local function icon_folder(cx, cy, c)
  ink(c)
  local w, h = px(24), px(17)
  local x, y = cx - w // 2, cy - h // 2 + px(1)
  gfx.roundrect(x, y, w, h, px(2), true)
  gfx.line(x + px(1), y - px(3), x + px(8), y - px(3)) gfx.line(x + px(8), y - px(3), x + px(10), y)
  gfx.line(x, y - px(2), x, y)
end
local function icon_template(cx, cy, c)
  ink(c)
  local w, h = px(17), px(21)
  gfx.roundrect(cx - w // 2 + px(3), cy - h // 2 - px(3), w, h, px(2), true)
  box(cx - w // 2 - px(1), cy - h // 2 + px(1), w + 1, h, S_.head)
  ink(c) gfx.roundrect(cx - w // 2 - px(1), cy - h // 2 + px(1), w, h, px(2), true)
  gfx.rect(cx - px(5), cy - px(2), px(8), 1) gfx.rect(cx - px(5), cy + px(2), px(8), 1) gfx.rect(cx - px(5), cy + px(6), px(5), 1)
end
local function icon_tab(cx, cy, c)
  ink(c)
  local w, h = px(24), px(17)
  local x, y = cx - w // 2, cy - h // 2 + px(2)
  gfx.roundrect(x, y, w, h, px(2), true)
  gfx.line(x, y - px(4), x + px(10), y - px(4)) gfx.line(x, y - px(4), x, y) gfx.line(x + px(10), y - px(4), x + px(10), y)
  gfx.rect(cx - px(5), y + h // 2, px(11), 1) gfx.rect(cx, y + h // 2 - px(5), 1, px(11))
end
local function icon_file(x, y, c)              -- a page with a folded corner
  ink(c)
  local w, h = px(10), px(13)
  gfx.line(x, y, x + w - px(3), y) gfx.line(x + w - px(3), y, x + w, y + px(3)) gfx.line(x + w, y + px(3), x + w, y + h)
  gfx.line(x + w, y + h, x, y + h) gfx.line(x, y + h, x, y)
  gfx.line(x + w - px(3), y, x + w - px(3), y + px(3)) gfx.line(x + w - px(3), y + px(3), x + w, y + px(3))
  box(x + px(2), y + px(6), px(5), 1, c, 0.6) box(x + px(2), y + px(9), px(6), 1, c, 0.6)
end
local function icon_bulb(cx, y, c)
  ink(c)
  gfx.circle(cx, y + px(6), px(6), false)
  box(cx - px(3), y + px(13), px(7), 1, c) box(cx - px(2), y + px(15), px(5), 1, c)
end
local function icon_device(cx, cy, c)          -- an audio interface: a box with knobs and lights
  local w, h = px(116), px(36)
  local x, y = cx - w // 2, cy - h // 2
  ink(c) gfx.roundrect(x, y, w, h, px(4), true) gfx.roundrect(x + 1, y + 1, w - 2, h - 2, px(4), true)
  gfx.line(x + px(6), y - px(3), x + w - px(6), y - px(3))
  for k = 0, 3 do box(x + px(14), y + px(9) + k * px(5), px(8), px(2), c) end
  for k = 0, 2 do box(x + px(32) + k * px(5), y + px(9), px(2), px(18), c, 0.8) end
  gfx.circle(x + px(64), cy, px(7), true) gfx.circle(x + px(82), cy, px(7), true)
  gfx.circle(x + px(100), cy, px(5), false)
  box(x + px(97), cy - 1, px(6), px(2), c)
end
local function pin(x, y, on)                   -- a push pin: head and needle
  ink(on and S_.blue or S_.dim)
  gfx.circle(x, y - px(2), px(4), true)
  gfx.line(x, y + px(2), x, y + px(6))
end

local function tabs_row(list, now, x, y, w, prefix, single)
  local n = #list
  local each = math.floor((w - (n - 1) * px(2)) / n)
  gfx.setfont(4)
  for k, name in ipairs(list) do
    local bx = x + (k - 1) * (each + px(2))
    local bw = k == n and x + w - bx or each
    local on = single or k == now
    box(bx, y, bw, px(38), (on and not single) and S_.blue or (hot == prefix .. k and mix(S_.tab, 0xFFFFFF, 0.06) or S_.tab))
    text(name, bx, y, bw, px(38), (on and not single) and 0xFFFFFF or S_.text, "c")
    if not single then place(prefix .. k, bx, y, bw, px(38), k) end
  end
end
local function strip_link(name, label, x, y, w, h, align)
  gfx.setfont(5)
  text(label, x, y, w, h, hot == name and S_.white or S_.text, align)
  local tw = gfx.measurestr(label)              -- (it gives the height too: not inside math.min)
  tw = math.min(w, tw)
  place(name, align == "r" and x + w - tw or x, y, tw, h)
end

local HELP = {
  { "layout", "Studio Pro layout", "The transport at the bottom, the tool bar on top, the mixer below, as in Studio Pro. Back to your own: TK Theme Pro settings." },
  { "prefs", "Preferences", "All of REAPER's settings: audio, MIDI, editing, paths, plug-ins." },
  { "theme", "TK Theme Pro settings", "Colours and looks (dark or light), the tool bar, the tracks, the transport." },
  { "mouse", "Mouse modifiers", "What a click or a drag does where, with which keys." },
  { "customize", "Customize menus and toolbars", "Make REAPER's menus and toolbars your own." },
  { "guide", "REAPER User Guide", "The full manual, on reaper.fm (opens in your browser)." },
  { "forum", "REAPER forum", "Questions, tips and news from other users (opens in your browser)." },
  { "reapack", "ReaPack", "Find and install scripts, themes and effects; keep them up to date." },
}

local ROW = 24
local x3_at = 1e9                               -- where the right column starts (for the wheel)
local function draw()
  places = {}
  if not S_ then shades() end
  local W, H = gfx.w, gfx.h
  box(0, 0, W, H, S_.seam)
  local m, g = px(7), px(4)
  -- the head: New, Open, Template, New tab; our word mark in the middle
  local hh = px(95)
  for k = 0, hh - 1 do box(m, m + k, W - 2 * m, 1, mix(S_.head, S_.head2, k / hh)) end
  local tasks = { { "new", "New...", icon_plus }, { "open", "Open...", icon_folder }, { "fromtemplate", "Template...", icon_template },
    { "newtab", "New tab...", icon_tab } }
  for k, t in ipairs(tasks) do
    local cx = m + px(42) + (k - 1) * px(77)
    local c = hot == t[1] and 0xFFFFFF or S_.text
    t[3](cx, m + px(37), c)
    gfx.setfont(5)
    text(t[2], cx - px(38), m + px(60), px(76), px(18), c, "c")
    place(t[1], cx - px(36), m + px(10), px(72), px(74))
  end
  gfx.setfont(6)                               -- our own word mark: TK THEME in white, PRO in the lighter blue
  local w1 = gfx.measurestr("TK THEME ")
  gfx.setfont(7)
  local w2 = gfx.measurestr("PRO")
  local wx = math.max(m + px(340), (W - w1 - w2) // 2)
  gfx.setfont(6) text("TK THEME ", wx, m, w1, hh, S_.white)
  gfx.setfont(7) text("PRO", wx + w1, m + px(2), w2, hh, C.light and 0x0B6FD8 or 0x0083FF)
  -- the columns
  local top = m + hh + g
  local inner = W - 2 * m - 2 * g
  local c1 = math.floor(inner * 0.359)
  local c2 = math.floor(inner * 0.341)
  local x1, x2 = m, m + c1 + g
  local x3 = x2 + c2 + g
  local c3 = W - m - x3
  x3_at = x3
  local bottom = H - m
  -- 1: the files
  tabs_row(TABS, tab, x1, top, c1, "tab")
  local y = top + px(38) + px(2)
  box(x1, y, c1, bottom - y, S_.panel)
  local fy = y + px(5)
  box(x1 + px(38), fy, c1 - px(76), px(18), typing and mix(S_.field, 0xFFFFFF, 0.05) or S_.field)
  gfx.setfont(5)
  if search == "" and not typing then text("Search", x1 + px(38), fy, c1 - px(76), px(18), S_.dim, "c")
  else
    text(search, x1 + px(44), fy, c1 - px(88), px(18), S_.text)
    if typing then box(x1 + px(44) + math.min(gfx.measurestr(search), c1 - px(88)) + 1, fy + px(3), 1, px(12), S_.text) end
  end
  ink(S_.dim)                                   -- a magnifying glass
  gfx.circle(x1 + c1 - px(24), fy + px(8), px(5), false)
  gfx.line(x1 + c1 - px(20), fy + px(12), x1 + c1 - px(16), fy + px(16))
  place("search", x1 + px(38), fy, c1 - px(38), px(18))
  local lt, lb = fy + px(30), bottom - px(4)
  local list = rows_of(tab)
  local h = px(ROW)
  local most = math.max(0, #list * h - (lb - lt))
  scroll = math.max(0, math.min(scroll, most))
  local pins = list_of("pins")
  for k = math.floor(scroll / h) + 1, #list do
    local ry = lt + (k - 1) * h - scroll
    if ry + h > lb then break end
    local p = list[k]
    if hot == "row" .. k or hot == "pin" .. k then box(x1, ry, c1, h, S_.row) end
    local pinned = has(pins, p)
    if tab ~= 3 and (pinned or hot == "row" .. k or hot == "pin" .. k) then pin(x1 + px(26), ry + h // 2, pinned) end
    icon_file(x1 + px(40), ry + px(5), S_.dim)
    gfx.setfont(5)
    local f = fact(p)
    local when = ago(f.time)
    local dw = math.min(px(110), math.floor(c1 * 0.28))
    text(name_of(p), x1 + px(57), ry, c1 - px(57) - dw - px(10), h, S_.text)
    text(when, x1 + c1 - dw - px(10), ry, dw, h, S_.text)
    place("pin" .. k, x1, ry, px(36), h, p)
    place("row" .. k, x1 + px(36), ry, c1 - px(36), h, p)
  end
  if #list == 0 then
    gfx.setfont(5)
    text(search ~= "" and "Nothing found" or tab == 1 and "No recent projects yet" or tab == 2 and ("No projects in " .. project_folder())
      or "No templates yet (File > Project templates > Save project as template)", x1 + px(16), lt, c1 - px(32), px(24), S_.dim)
  end
  if most > 0 then
    local th = math.max(px(30), (lb - lt) * (lb - lt) / (#list * h))
    box(x1 + c1 - px(6), lt + (lb - lt - th) * scroll / most, px(4), th, mix(S_.panel, 0xFFFFFF, 0.2))
  end
  -- 2: details of a project (Studio Pro: artist profile) above, setup below
  local setup_h = math.min(px(450), math.floor((bottom - top) * 0.58))
  local d_bottom = bottom - setup_h - g
  tabs_row({ "Details", "Notes" }, mtab, x2, top, c2, "mtab")
  y = top + px(38) + px(2)
  box(x2, y, c2, d_bottom - y, S_.panel)
  local sh = px(19)                            -- the strip at its foot: open, in a new tab, show
  local sy = d_bottom - sh
  local cells = { { "d_open", tab == 3 and "New from it" or "Open" }, { "d_tab", "In a new tab" }, { "d_show", "Show in folder" } }
  local cw = math.floor((c2 - px(2) * 2) / 3)
  for k, cell in ipairs(cells) do
    local cx = x2 + (k - 1) * (cw + px(2))
    local wv = k == 3 and x2 + c2 - cx or cw
    box(cx, sy, wv, sh, focus and hot == cell[1] and mix(S_.tab, 0xFFFFFF, 0.08) or S_.tab)
    gfx.setfont(5)
    text(cell[2], cx, sy, wv, sh, focus and (hot == cell[1] and 0xFFFFFF or S_.text) or S_.dim, "c")
    if focus then place(cell[1], cx, sy, wv, sh) end
  end
  local dx, dy, dw2 = x2 + px(18), y + px(16), c2 - px(36)
  if not focus then
    gfx.setfont(5)
    text("Point at a project to see what is in it", dx, dy, dw2, px(20), S_.dim)
  elseif mtab == 1 then
    local f, dt = fact(focus), detail(focus)
    gfx.setfont(8)
    text(name_of(focus), dx, dy, dw2, px(26), S_.white)
    dy = dy + px(34)
    local lines = {
      { "Changed", f.time and long_date(f.time) or "" },
      { "Tempo", f.bpm or "" }, { "Sample rate", f.rate or "" },
      { "Tracks", tostring(dt.tracks) }, { "Folder", folder_of(focus) },
    }
    for _, l in ipairs(lines) do
      if l[2] ~= "" then
        gfx.setfont(5)
        text(l[1], dx, dy, px(90), px(20), S_.dim)
        text(l[2], dx + px(96), dy, dw2 - px(96), px(20), S_.text)
        dy = dy + px(22)
        if dy > sy - px(22) then break end
      end
    end
  else
    local dt = detail(focus)
    gfx.setfont(5)
    if #dt.notes == 0 then text("No project notes (View > Project notes)", dx, dy, dw2, px(20), S_.dim) end
    for _, n in ipairs(dt.notes) do
      text(n, dx, dy, dw2, px(18), S_.text)
      dy = dy + px(18)
      if dy > sy - px(20) then break end
    end
  end
  -- setup
  local st = d_bottom + g
  local strip = px(40)
  tabs_row({ "Setup" }, 1, x2, st, c2, "setup", true)
  local sb = bottom - strip - g
  box(x2, st + px(38) + px(2), c2, sb - st - px(40), S_.panel)
  local _, mode = r.GetAudioDeviceInfo("MODE")
  local _, rate = r.GetAudioDeviceInfo("SRATE")
  local _, size = r.GetAudioDeviceInfo("BSIZE")
  local _, out = r.GetAudioDeviceInfo("IDENT_OUT")
  local ix = x2 + px(10)
  local iw = c2 - px(20)
  local midy = st + px(40) + math.max(px(24), (sb - st - px(40) - px(150)) // 2)
  icon_device(x2 + c2 // 2, midy + px(26), S_.white)
  local by = midy + px(64)
  box(ix, by, iw, px(20), S_.cell)
  gfx.setfont(5)
  text(out ~= "" and out or (mode ~= "" and mode or "No audio device"), ix, by, iw, px(20), S_.white, "c")
  by = by + px(27)
  local half = (iw - px(6)) // 2
  box(ix, by, half, px(20), S_.cell)
  box(ix + half + px(6), by, iw - half - px(6), px(20), S_.cell)
  text(tonumber(rate) and ("%g kHz"):format(tonumber(rate) / 1000) or "audio closed", ix, by, half, px(20), S_.white, "c")
  text(tonumber(size) and (size .. " samples") or "", ix + half + px(6), by, iw - half - px(6), px(20), S_.white, "c")
  by = by + px(30)
  strip_link("audio", "Configure Audio Device...", ix, by, iw, px(20))
  strip_link("midi", "Configure MIDI Devices...", ix, by + px(20), iw, px(20))
  box(x2, bottom - strip, c2, strip, S_.panel)
  strip_link("update", "Check for Updates", x2 + px(10), bottom - strip, c2 // 2 - px(10), strip)
  strip_link("about", "About REAPER", x2 + c2 // 2, bottom - strip, c2 // 2 - px(10), strip, "r")
  -- 3: settings and help (Studio Pro: news feed); open with REAPER at its foot
  tabs_row({ "Settings & Help" }, 1, x3, top, c3, "help", true)
  y = top + px(38) + px(2)
  local hb = bottom - strip - g
  box(x3, y, c3, hb - y, S_.panel)
  local hy = y + px(18) - scroll2
  local has_reapack = r.NamedCommandLookup("_REAPACK_BROWSE") ~= 0
  for _, it in ipairs(HELP) do
    if it[1] ~= "reapack" or has_reapack then
      local ix3, iw3 = x3 + px(48), c3 - px(66)
      gfx.setfont(5)
      local _, lh = gfx.measurestr("Ag")
      -- the description, wrapped
      local words, lines, line = {}, {}, ""
      for wd in it[3]:gmatch("%S+") do words[#words + 1] = wd end
      for _, wd in ipairs(words) do
        local try = line == "" and wd or line .. " " .. wd
        if gfx.measurestr(try) > iw3 and line ~= "" then lines[#lines + 1] = line line = wd else line = try end
      end
      if line ~= "" then lines[#lines + 1] = line end
      local ih = px(26) + #lines * (lh + px(1)) + px(22)
      if hy + ih > y and hy < hb then
        -- only what fits wholly in the panel is drawn: nothing over the tab above or the strip below
        local function fits(ty, th) return ty >= y + px(4) and ty + th <= hb - px(4) end
        local over = hot == it[1]
        if fits(hy, px(24)) then icon_bulb(x3 + px(26), hy + px(4), over and S_.blue or S_.text) end
        gfx.setfont(8)
        if fits(hy, px(24)) then text(it[2], ix3, hy, iw3, px(24), over and 0xFFFFFF or S_.white) end
        gfx.setfont(5)
        for k, l in ipairs(lines) do
          local ly = hy + px(26) + (k - 1) * (lh + px(1))
          if fits(ly, lh) then text(l, ix3, ly, iw3, lh, S_.text) end
        end
        local py = math.max(y, hy - px(6))
        local ph = math.min(hb, hy - px(6) + ih - px(10)) - py
        if ph > 0 then place(it[1], x3, py, c3, ph) end
      end
      hy = hy + ih
    end
  end
  local most2 = math.max(0, hy + scroll2 - hb)
  scroll2 = math.max(0, math.min(scroll2, most2))
  box(x3, hb + g - g, c3, g, S_.seam)
  box(x3, bottom - strip, c3, strip, S_.panel)
  local on = at_start
  local tx, ty = x3 + c3 // 2 - px(70), bottom - strip + (strip - px(16)) // 2
  box(tx, ty, px(32), px(16), on and S_.blue or (hot == "atstart" and mix(S_.cell, 0xFFFFFF, 0.08) or S_.cell))
  ink(on and 0xFFFFFF or S_.dim)
  gfx.circle(on and tx + px(24) or tx + px(8), ty + px(8), px(5), true)
  gfx.setfont(5)
  text("Open with REAPER", tx + px(42), bottom - strip, px(130), strip, hot == "atstart" and S_.white or S_.text)
  place("atstart", tx, bottom - strip, px(172), strip)
  -- the tip with the date, after a moment on a row
  if hover_on and r.time_precise() - hover_at > 0.6 then
    local f = fact(hover_on.data)
    if f.time then
      gfx.setfont(5)
      local tip = long_date(f.time, true)
      local tw, th = gfx.measurestr(tip)
      local tx2 = math.min(gfx.mouse_x + px(14), W - tw - px(14))
      local ty2 = gfx.mouse_y + px(16)
      box(tx2, ty2, tw + px(10), th + px(6), 0xF4F4F4)
      box(tx2, ty2 + th + px(6), tw + px(10), 1, 0x9A9A9A)
      ink(0x202020) gfx.x, gfx.y = tx2 + px(5), ty2 + px(3) gfx.drawstr(tip)
    end
  end
  gfx.update()
end

-- ---------------------------------------------------------------- the menus: Studio Pro's look, as the tool bar's

local MENU = "TK Theme Pro Menu"
local pending
local function menu(list, x, y)
  local id = r.JS_Window_SetOpacity and T.menu_id() or 0
  local acts = {}
  if id == 0 then                              -- Windows' own
    local t = {}
    for _, row in ipairs(list) do
      if not row then t[#t + 1] = "" else
        t[#t + 1] = ((row[4] or row.head) and "#" or "") .. (row[3] and "!" or "") .. row[1]
        acts[#acts + 1] = row[2] or false
      end
    end
    gfx.x, gfx.y = x, y
    local a = acts[gfx.showmenu(table.concat(t, "|"))]
    if a then a() end
    return
  end
  local lines = {}
  for _, row in ipairs(list) do
    if not row then lines[#lines + 1] = "s\t\t\t\t"
    else
      local n = ""
      if not row.head then acts[#acts + 1] = row[2] or false n = #acts end
      lines[#lines + 1] = (row.head and "h" or "r") .. "\t" .. n .. "\t" .. (row[3] and "c" or "") .. (row[4] and "g" or "") .. "\t\t" .. row[1]
    end
  end
  local sx, sy = gfx.clienttoscreen(x, y)
  r.SetExtState(MENU, "rows", table.concat(lines, "\n"), false)
  r.SetExtState(MENU, "at", ("%d %d"):format(sx, sy), false)
  r.SetExtState(MENU, "scale", tostring(s), false)
  r.SetExtState(MENU, "sheet", "100", false)
  r.SetExtState(MENU, "pictures", "", false)
  r.DeleteExtState(MENU, "pick", false)
  pending = { acts = acts, at = r.time_precise() }
  r.Main_OnCommand(id, 0)
end
local function menu_answer()
  if not pending then return end
  local pick = r.GetExtState(MENU, "pick")
  if pick == "" then
    if r.GetExtState(MENU, "open") == "" and r.time_precise() - pending.at > 1.5 then pending = nil end
    return
  end
  r.DeleteExtState(MENU, "pick", false)
  local a = pending.acts[tonumber(pick) or 0]
  pending = nil
  if a then a() end
  return true
end


-- ---------------------------------------------------------------- doing things

local function close() r.SetExtState(EXT, "close", "1", false) end
local function open(p, newtab)
  if newtab then r.Main_OnCommand(40859, 0) end
  r.Main_openProject((tab == 3 and "template:" or "") .. p)
end
local function web(url)
  if r.CF_ShellExecute then r.CF_ShellExecute(url)
  elseif WIN then os.execute('start "" "' .. url .. '"')
  else os.execute('open "' .. url .. '"') end
end
local function locate(p)
  if r.CF_LocateInExplorer then r.CF_LocateInExplorer(p)
  elseif WIN then os.execute('explorer /select,"' .. p:gsub("/", "\\") .. '"')
  else os.execute('open -R "' .. p .. '"') end
end
local function toggle_pin(p)
  local pins = list_of("pins")
  local k = has(pins, p)
  if k then table.remove(pins, k) else table.insert(pins, 1, p) end
  keep("pins", pins)
  lists[1] = nil
end
local function hide(p)
  local hidden, pins = list_of("hidden"), list_of("pins")
  if not has(hidden, p) then hidden[#hidden + 1] = p end
  local k = has(pins, p)
  if k then table.remove(pins, k) keep("pins", pins) end
  keep("hidden", hidden)
  lists[1] = nil
end
local function row_menu(p, x, y)
  local pinned = has(list_of("pins"), p) ~= nil
  local rows = { { name_of(p), head = true }, { tab == 3 and "New from this template" or "Open", function() open(p) end },
    { tab == 3 and "New from this template, in a new tab" or "Open in a new tab", function() open(p, true) end }, false,
    { "Show in " .. (WIN and "Explorer" or "Finder"), function() locate(p) end } }
  if tab ~= 3 then
    rows[#rows + 1] = false
    rows[#rows + 1] = { pinned and "Unpin" or "Pin to the top of Recent", function() toggle_pin(p) end }
    if tab == 1 then rows[#rows + 1] = { "Remove from this list", function() hide(p) end } end
  end
  menu(rows, x, y)
end
local function run(name)
  if name == "new" then r.Main_OnCommand(40023, 0)
  elseif name == "newtab" then r.Main_OnCommand(40859, 0)
  elseif name == "open" then r.Main_OnCommand(40025, 0)
  elseif name == "fromtemplate" then tab, scroll = 3, 0
  elseif name == "search" then typing = true
  elseif name == "audio" then r.Main_OnCommand(40099, 0)
  elseif name == "midi" then r.ViewPrefs(153, "")          -- the page MIDI Devices (found by trying: names do not work)
  elseif name == "prefs" then r.Main_OnCommand(40016, 0)
  elseif name == "update" then r.Main_OnCommand(40442, 0)
  elseif name == "about" then r.Main_OnCommand(40007, 0)
  elseif name == "layout" then T.layout()
  elseif name == "mouse" then r.Main_OnCommand(41356, 0)
  elseif name == "customize" then r.Main_OnCommand(1528, 0)
  elseif name == "guide" then web("https://www.reaper.fm/userguide.php")
  elseif name == "forum" then web("https://forum.cockos.com/forumdisplay.php?f=20")
  elseif name == "reapack" then local id = r.NamedCommandLookup("_REAPACK_BROWSE") if id ~= 0 then r.Main_OnCommand(id, 0) end
  elseif name == "d_open" and focus then open(focus)
  elseif name == "d_tab" and focus then open(focus, true)
  elseif name == "d_show" and focus then locate(focus)
  elseif name == "theme" then
    local id = r.AddRemoveReaScript(true, 0, HERE .. "../TK_Theme_Pro_Settings.lua", true)
    if id ~= 0 then r.Main_OnCommand(id, 0) end
  elseif name == "atstart" then PAL.set_at_start(not at_start, "start") at_start = PAL.at_start("start")
  end
end

-- ---------------------------------------------------------------- the mouse and the keys

local was = 0
local function under(x, y)
  for i = #places, 1, -1 do
    local p = places[i]
    if x >= p.x and x < p.x + p.w and y >= p.y and y < p.y + p.h then return p end
  end
end
local function mouse()
  local x, y, cap = gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap
  local inside = x >= 0 and y >= 0 and x < gfx.w and y < gfx.h
  local at = inside and under(x, y) or nil
  local was_hot = hot
  hot = at and at.name or nil
  if hot ~= was_hot then
    hover_at, hover_on = r.time_precise(), (hot and hot:find("^row")) and at or nil
  end
  if at and (at.name:find("^row") or at.name:find("^pin")) then focus = at.data end
  local pressed, rpressed = cap & 1 == 1 and was & 1 == 0, cap & 2 == 2 and was & 2 == 0
  was = cap
  if pending then return end
  if pressed and inside then
    if hot ~= "search" then typing = false end
    if not at then return end
    local n = at.name
    if n:find("^mtab") then mtab = at.data
    elseif n:find("^tab") then tab, scroll = at.data, 0 r.SetExtState(EXT, "tab", tostring(tab), true)
    elseif n:find("^pin") and tab ~= 3 then toggle_pin(at.data)
    elseif n:find("^row") then open(at.data, cap & 4 == 4)          -- Ctrl: in a new tab
    else run(n) end
  elseif rpressed and at and (at.name:find("^row") or at.name:find("^pin")) then row_menu(at.data, x, y) end
  if gfx.mouse_wheel ~= 0 then
    if x >= x3_at then scroll2 = scroll2 - gfx.mouse_wheel / 120 * px(40)
    else scroll = scroll - gfx.mouse_wheel / 120 * px(ROW) * 3 end
    gfx.mouse_wheel = 0
  end
end
local function keys(c)
  if c <= 0 then return end
  if typing then
    if c == 8 then search = search:sub(1, -2) scroll = 0
    elseif c == 27 then if search ~= "" then search = "" else typing = false end scroll = 0
    elseif c == 13 then local list = rows_of(tab) if list[1] then open(list[1]) end
    elseif c >= 32 and c < 127 then search = search .. string.char(c) scroll = 0 end
  elseif c == 27 then close()
  elseif c >= 32 and c < 127 then typing, search, scroll = true, string.char(c), 0      -- just type: it searches
  end
end

-- ---------------------------------------------------------------- the loop

local shown, shown_look
local function quit()
  local dock, x, y, w, h = gfx.dock(-1, 0, 0, 0, 0)
  r.SetExtState(EXT, "dock", tostring(dock), true)
  if dock & 1 == 0 then
    r.SetExtState(EXT, "x", tostring(math.floor(x)), true)
    r.SetExtState(EXT, "y", tostring(math.floor(y)), true)
    r.SetExtState(EXT, "w", tostring(math.floor(w)), true)
    r.SetExtState(EXT, "h", tostring(math.floor(h)), true)
  end
  r.DeleteExtState(EXT, "open", false)
  state(0)
end
r.atexit(quit)
r.DeleteExtState(EXT, "close", false)

-- it stays open: what is opened, saved or closed meanwhile shows in the lists (looked at twice a second)
local seen, seen_at = nil, 0
local function watch_projects()
  local now = r.time_precise()
  if now - seen_at < 0.5 then return end
  seen_at = now
  local t, i = {}, 0
  while true do
    local p, path = r.EnumProjects(i)
    if not p then break end
    t[#t + 1] = path .. (r.IsProjectDirty(p) == 1 and "*" or "")
    i = i + 1
  end
  local sig = table.concat(t, "|")
  if seen and sig ~= seen then lists, facts, details = {}, {}, {} end
  seen = sig
end

local function loop()
  local c = gfx.getchar()
  if c == -1 then return end
  if r.GetExtState(EXT, "close") ~= "" then r.DeleteExtState(EXT, "close", false) return gfx.quit() end
  s = gfx.ext_retina or 1
  gfx.setfont(1, "Arial", px(14))
  gfx.setfont(2, "Arial", px(11))
  gfx.setfont(3, "Arial", px(22), string.byte("b"))
  gfx.setfont(4, "Arial", px(15))
  gfx.setfont(5, "Arial", px(13))
  gfx.setfont(6, "Arial", px(32), string.byte("b"))
  gfx.setfont(7, "Arial", px(32))
  gfx.setfont(8, "Arial", px(16))
  if r.GetExtState(LOOK.EXT, "now") ~= (shown_look or "") then shown_look = r.GetExtState(LOOK.EXT, "now") colours() S_ = nil shown = nil end
  if menu_answer() then shown = nil end
  keys(c)
  mouse()
  watch_projects()
  local tip = hover_on and r.time_precise() - hover_at > 0.6
  local sig = table.concat({ gfx.w, gfx.h, tostring(hot), tab, search, tostring(typing), scroll, scroll2, mtab, tostring(focus), tostring(tip),
    tip and (gfx.mouse_x .. "," .. gfx.mouse_y) or "", r.GetExtState(EXT, "pins"),
    r.GetExtState(EXT, "hidden"), tostring(lists[1] ~= nil), tostring(at_start) }, "|")
  if sig ~= shown then shown = sig draw() end
  r.defer(loop)
end
loop()
