-- @noindex
-- TK Theme Pro: the Scratch Pad window, after Studio Pro's. A row for every track, level with the
-- track in the arrangement (dock it right of the arrange view), ideas as blocks in them.
--   Drag items from the arrangement in here: kept here (copied). Drag ideas out onto a track:
--   copied there. Drag them about in here, Ctrl: a copy. Double-click: rename. Del: away.
--   Play (or Space): all of the pad, in its own loop (the first four bars until you set it: drag in
--   the ruler; drag its ends or the middle). Click the ruler: play from there.
-- It draws only when something changed. Run again (or the key of the tool bar): it closes.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EXT = "TK Theme Pro Scratch"
if r.set_action_options then r.set_action_options(1 | 4) end
local S = dofile(HERE .. "scratch.lua")
local LOOK = dofile(HERE .. "look.lua")
local T = dofile(HERE .. "tools.lua")
local JS = r.JS_Window_Find ~= nil

local _, _, section, cmd_id = r.get_action_context()
local function state(v)
  if cmd_id and cmd_id > 0 then r.SetToggleCommandState(section, cmd_id, v) r.RefreshToolbar2(section, cmd_id) end
end

-- ---------------------------------------------------------------- colours, as the menus and the Quantize panel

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
local wx, wy = r.GetExtState(EXT, "x"), r.GetExtState(EXT, "y")
local ww, wh = r.GetExtState(EXT, "w"), r.GetExtState(EXT, "h")
gfx.init("Scratch Pad", tonumber(ww) or 420, tonumber(wh) or 360, tonumber(r.GetExtState(EXT, "dock")) or 0, tonumber(wx) or 300, tonumber(wy) or 200)
local hwnd = JS and r.JS_Window_Find("Scratch Pad", true)
r.SetExtState(EXT, "open", "1", false)
state(1)
S.tidy()

local s = 1
local function px(v) return math.floor(v * s + 0.5) end
local TABS, RULER = 28, 20
local function head() return px(TABS + RULER) end

-- the view of the pad: pixels a second, and where it starts
local zoom, left = 40, 0
local pad, ideas, seen_rev, seen_proj = nil, {}, nil, nil
local sel = {}                                 -- the selected ideas (the tables themselves)
local view_pad, view_proj, vz, vl, view_due  -- the view as stored for which pad; a change is stored a moment later
local function load()
  pad = S.current()
  if pad ~= view_pad or r.EnumProjects(-1) ~= view_proj then    -- another pad (or project): its own zoom and place
    if view_due and r.EnumProjects(-1) == view_proj then S.set_view(view_pad, zoom, left) end
    zoom, left = S.view(pad)
    view_pad, view_proj, vz, vl, view_due = pad, r.EnumProjects(-1), zoom, left, nil
  end
  ideas = pad and S.ideas(pad) or {}
  local keep = {}
  for _, d in ipairs(ideas) do for o in pairs(sel) do if o.chunk == d.chunk and o.pos == d.pos then keep[d] = true end end end
  sel = keep
  seen_rev, seen_proj = S.rev(), r.EnumProjects(-1)
end
local function save() if pad then S.save(pad, ideas) seen_rev = S.rev() end end

-- ---------------------------------------------------------------- tracks, level with the arrangement

local arrange = JS and r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
local rows = {}                                -- { tr, guid, y, h, color } in window pixels
local function read_rows()
  rows = {}
  local off = 0
  if arrange and hwnd then
    local _, _, at = r.JS_Window_GetRect(arrange)
    local _, me = r.JS_Window_ClientToScreen(hwnd, 0, 0)
    if at and me then off = at - me end
  end
  local y = head()
  for k = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, k)
    if r.IsTrackVisible(tr, false) then
      local h = r.GetMediaTrackInfo_Value(tr, "I_TCPH")
      local ty = arrange and off + r.GetMediaTrackInfo_Value(tr, "I_TCPY") or y
      if h > 0 then rows[#rows + 1] = { tr = tr, guid = r.GetTrackGUID(tr), y = ty, h = h, color = r.GetTrackColor(tr) } end
      y = y + px(40)
    end
  end
end
local function row_of(guid) for k, w in ipairs(rows) do if w.guid == guid then return k end end end
local function row_at(y) for k, w in ipairs(rows) do if y >= w.y and y < w.y + w.h then return k end end end

-- ---------------------------------------------------------------- time

local function bpm() local b = r.TimeMap_GetDividedBpmAtTime(0) return b > 0 and b or 120 end
local function beat() return 60 / bpm() end
local function bar_len() local _, n = r.TimeMap_GetTimeSigAtTime(0, 0) return beat() * (n > 0 and n or 4) end
local function x_of(t) return math.floor((t - left) * zoom * s + 0.5) end
local function t_of(x) return left + x / (zoom * s) end
-- the scroll bar along the bottom: how far the pad goes, and where the thumb is
local function sb_h() return px(12) end
local function sb_span()
  local seen = gfx.w / (zoom * s)
  local stop = left + seen
  for _, d in ipairs(ideas) do stop = math.max(stop, d.pos + d.len + seen * 0.25) end
  local _, lb = S.loop(pad)
  return math.max(stop, lb + seen * 0.25), seen
end
local function sb_thumb()
  local span, seen = sb_span()
  local w = math.max(px(30), math.floor(gfx.w * seen / span))
  local x = math.floor((gfx.w - w) * left / math.max(1e-9, span - seen))
  return math.min(x, gfx.w - w), w, span, seen
end
local function snap(t, free) if free then return math.max(0, t) end return math.max(0, math.floor(t / beat() + 0.5) * beat()) end

-- ---------------------------------------------------------------- what an idea looks like: peaks or notes, made once

local looks = setmetatable({}, { __mode = "k" })
local shapes = 0                               -- goes up when a late picture came in: draw again
local function chunk_value(chunk, key) return chunk:match("\n%s*" .. key .. " ([^\n]*)") end
local function shape(d)
  local had = looks[d]
  if had and not (had.again and r.time_precise() >= had.again) then return had end
  local l = {}
  looks[d] = l
  local file = d.chunk:match('<SOURCE %u+%s*\n%s*FILE "([^"]+)"') or d.chunk:match("<SOURCE %u+%s*\n%s*FILE (%S+)")
  if d.chunk:find("<SOURCE MIDI") then
    -- the notes: E lines, ticks since the last event, in hex
    local ppq = tonumber((d.chunk:match("HASDATA %d+ (%d+)"))) or 960
    local ticks, open, lo, hi = 0, {}, 127, 0
    l.notes = {}
    for delta, st, n, v in d.chunk:gmatch("\n%s*[Ee] (%d+) (%x%x) (%x%x) (%x%x)") do
      ticks = ticks + tonumber(delta)
      local status, note, vel = tonumber(st, 16), tonumber(n, 16), tonumber(v, 16)
      local kind = status & 0xF0
      if kind == 0x90 and vel > 0 then open[note] = ticks
      elseif (kind == 0x80 or kind == 0x90) and open[note] then
        l.notes[#l.notes + 1] = { open[note] / ppq * beat(), ticks / ppq * beat(), note }
        lo, hi = math.min(lo, note), math.max(hi, note)
        open[note] = nil
      end
    end
    l.lo, l.hi = lo, math.max(hi, lo + 6)
  elseif file then
    if not file:find("^%a:") and not file:find("^[\\/]") then file = r.GetProjectPath("") .. "/" .. file end
    local src = r.PCM_Source_CreateFromFile(file)
    if src and r.GetMediaSourceLength(src) > 0 then        -- (asking its length opens the file; peaks come back nil before)
      local offs = tonumber(chunk_value(d.chunk, "SOFFS")) or 0
      local rate = tonumber((chunk_value(d.chunk, "PLAYRATE") or ""):match("^(%S+)")) or 1
      local n = 300
      local buf = r.new_array(n * 2)
      local ok = r.PCM_Source_GetPeaks(src, n / (d.len * rate), offs, 1, n, 0, buf)
      if (ok or 0) & 0xFFFFF == 0 and r.PCM_Source_BuildPeaks(src, 0) ~= 0 then    -- no peaks yet: make them
        for _ = 1, 2000 do if r.PCM_Source_BuildPeaks(src, 1) == 0 then break end end
        r.PCM_Source_BuildPeaks(src, 2)
        ok = r.PCM_Source_GetPeaks(src, n / (d.len * rate), offs, 1, n, 0, buf)
      end
      if ok and ok & 0xFFFFF > 0 then
        local t = buf.table()
        l.peaks = {}
        for k = 1, n do l.peaks[k] = { t[k] or 0, t[n + k] or 0 } end
        if had then shapes = shapes + 1 end
      elseif not had or (had.tries or 0) < 20 then  -- REAPER may still be making the peaks of a new file: again soon
        l.again, l.tries = r.time_precise() + 1, (had and had.tries or 0) + 1
      end
    end
    if src then r.PCM_Source_Destroy(src) end
  end
  return l
end

-- ---------------------------------------------------------------- drawing

local function ink(c, a) gfx.set((c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, a or 1) end
local function native(c)                       -- REAPER's colour (with its "set" bit) to 0xRRGGBB
  if not c or c == 0 then return nil end
  local rr, gg, bb = r.ColorFromNative(c & 0xFFFFFF)
  return (rr << 16) | (gg << 8) | bb
end
local function mix(c, d, k)
  local function ch(x, sh) return (x >> sh) & 255 end
  local function m(sh) return math.floor(ch(c, sh) * (1 - k) + ch(d, sh) * k + 0.5) end
  return (m(16) << 16) | (m(8) << 8) | m(0)
end
local function text(t, x, y, w, h, c, align)
  ink(c)
  local tw, th = gfx.measurestr(t)
  if tw > w then
    while #t > 1 and gfx.measurestr(t .. "…") > w do t = t:sub(1, -2) end
    t = t .. "…"
    tw = gfx.measurestr(t)
  end
  gfx.x = align == "c" and x + (w - tw) // 2 or x
  gfx.y = y + (h - th) // 2
  gfx.drawstr(t)
end

local hot, drag, tabs_at = nil, nil, {}
local sdrag                                    -- dragging the thumb of the scroll bar
local rdrag                                    -- dragging in the ruler: the loop (a new one, an end, or all of it)
local function loop_now()                      -- the loop of the pad shown, or what it is being dragged to
  if rdrag and rdrag.a then return rdrag.a, rdrag.b end
  return S.loop(pad)
end
local listen_at                                -- where the play cursor is in the pad, while listening
local function block(d, x, y, w, h, ghost)
  local base = native(d.color) or 0x6A7480
  local body = mix(base, C.face, C.light and 0.15 or 0.35)
  if sel[d] then body = mix(body, 0xFFFFFF, 0.25) end
  ink(body, ghost and 0.5 or 1)
  gfx.rect(x, y, w, h)
  ink(base, ghost and 0.5 or 1)
  gfx.rect(x, y, w, math.min(h, px(14)))      -- a name bar on top, as items have
  local l = shape(d)
  local top, low = y + px(14), y + h - px(2)
  local ink_c = C.light and 0x20262C or 0xE8ECF0
  if l.peaks and low - top > 4 then
    ink(ink_c, ghost and 0.3 or 0.7)
    local mid, half = (top + low) / 2, (low - top) / 2
    local n = #l.peaks
    for i = 0, w - 1 do
      local p = l.peaks[math.floor(i / w * n) + 1]
      if p then gfx.line(x + i, mid - p[1] * half, x + i, mid - p[2] * half) end
    end
  elseif l.notes and low - top > 4 then
    ink(ink_c, ghost and 0.3 or 0.8)
    local span = l.hi - l.lo + 1
    for _, n in ipairs(l.notes) do
      local nx = x + math.floor(n[1] * zoom * s)
      local nw = math.max(1, math.floor((n[2] - n[1]) * zoom * s))
      local ny = low - math.floor((n[3] - l.lo + 1) / span * (low - top))
      if nx < x + w then gfx.rect(nx, ny, math.min(nw, x + w - nx), math.max(1, px(2))) end
    end
  end
  ink(0x000000, 0.35)
  gfx.rect(x, y, w, 1) gfx.rect(x, y + h - 1, w, 1) gfx.rect(x, y, 1, h) gfx.rect(x + w - 1, y, 1, h)
  gfx.setfont(2)
  text(d.name ~= "" and d.name or "(no name)", x + px(4), y, w - px(8), px(14), C.light and 0x101418 or 0xF4F6F6)
end

local BUTTONS = { { "play" }, { "add" } }
local function buttons_at()                   -- right in the tab row: play, take the selected items in
  local list, x = {}, gfx.w - px(6)
  for k = #BUTTONS, 1, -1 do
    x = x - px(28)
    list[BUTTONS[k][1]] = { x = x, y = px(4), w = px(26), h = px(TABS - 8) }
  end
  return list
end

local function draw()
  ink(C.face)
  gfx.rect(0, 0, gfx.w, gfx.h)
  -- rows
  for k, w in ipairs(rows) do
    if w.y + w.h > head() and w.y < gfx.h then
      ink(k % 2 == 0 and C.lane2 or C.lane)
      gfx.rect(0, w.y, gfx.w, w.h - 1)
      ink(C.rim)
      gfx.rect(0, w.y + w.h - 1, gfx.w, 1)
    end
  end
  -- grid: bars and beats
  local b, bl = beat(), bar_len()
  local t = math.floor(left / b) * b
  while x_of(t) < gfx.w do
    local x = x_of(t)
    local is_bar = math.abs(t / bl - math.floor(t / bl + 0.5)) < 1e-6
    if b * zoom * s >= 8 or is_bar then
      ink(is_bar and C.bar or C.grid)
      gfx.rect(x, head(), 1, gfx.h - head())
    end
    t = t + b
  end
  -- the loop, faint over the lanes
  do
    local la, lb = loop_now()
    local xa, xb = x_of(la), x_of(lb)
    ink(C.blue, 0.07)
    gfx.rect(xa, head(), xb - xa, gfx.h - head())
    ink(C.blue, 0.5)
    gfx.rect(xa, head(), 1, gfx.h - head()) gfx.rect(xb - 1, head(), 1, gfx.h - head())
  end
  -- ideas
  for _, d in ipairs(ideas) do
    local k = row_of(d.guid)
    local w = rows[k or #rows]
    if w and not (drag and drag.moving and sel[d] and drag.inside) then
      local x, xw = x_of(d.pos), math.max(px(6), math.floor(d.len * zoom * s + 0.5))
      if x < gfx.w and x + xw > 0 and w.y + w.h > head() then block(d, x, w.y + 1, xw, w.h - 3) end
    end
  end
  -- what is being dragged, where it would land
  if drag and drag.moving and drag.inside then
    for d in pairs(sel) do
      local k = (row_of(d.guid) or #rows) + drag.rows
      local w = rows[math.max(1, math.min(#rows, k))]
      if w then block(d, x_of(d.pos + drag.dt), w.y + 1, math.max(px(6), math.floor(d.len * zoom * s + 0.5)), w.h - 3, true) end
    end
  end
  -- something coming in from the arrangement
  if drag and drag.incoming then
    ink(C.blue, 0.25)
    gfx.rect(0, head(), gfx.w, gfx.h - head())
    ink(C.blue)
    gfx.rect(drag.incoming, head(), 2, gfx.h - head())
  end
  -- the play cursor while listening
  if listen_at then
    ink(0xFFFFFF)
    gfx.rect(x_of(listen_at), head(), 1, gfx.h - head())
  end
  if #rows == 0 then gfx.setfont(1) text("No tracks", 0, head(), gfx.w, px(40), C.dim, "c") end
  if #ideas == 0 and #rows > 0 then
    gfx.setfont(1)
    text("Drag items here to keep them for later", 0, head() + px(8), gfx.w, px(20), C.dim, "c")
  end
  -- the scroll bar
  do
    local tx, tw = sb_thumb()
    local y, h = gfx.h - sb_h(), sb_h()
    ink(C.face)
    gfx.rect(0, y, gfx.w, h)
    ink(C.rim)
    gfx.rect(0, y, gfx.w, 1)
    ink((sdrag or hot == "hscroll") and C.hover or C.edge)
    gfx.rect(tx + 1, y + px(3), tw - 2, h - px(5))
  end
  -- the ruler
  ink(C.key)
  gfx.rect(0, px(TABS), gfx.w, px(RULER))
  ink(C.rim)
  gfx.rect(0, head() - 1, gfx.w, 1)
  gfx.setfont(2)
  local n = math.floor(left / bl)
  while x_of(n * bl) < gfx.w do
    local x = x_of(n * bl)
    if x >= 0 then
      ink(C.dim)
      gfx.rect(x, px(TABS + RULER - 7), 1, px(7))
      if bl * zoom * s >= px(24) or n % 4 == 0 then
        ink(C.text)
        gfx.x, gfx.y = x + px(3), px(TABS + 3)
        gfx.drawstr(tostring(n + 1))
      end
    end
    n = n + 1
  end
  do                                           -- the loop in the ruler: blue while this pad plays
    local la, lb = loop_now()
    local xa, xb = x_of(la), x_of(lb)
    local lit = S.listen_pad() == pad
    ink(lit and C.blue or mix(C.blue, C.key, 0.45), (hot == "ruler" or rdrag) and 1 or 0.85)
    gfx.rect(xa, px(TABS + RULER - 7), xb - xa, px(6))
  end
  -- the tabs
  ink(C.face)
  gfx.rect(0, 0, gfx.w, px(TABS))
  gfx.setfont(1)
  tabs_at = {}
  local x = px(6)
  for k, name in ipairs(S.pads()) do
    local tw = math.min(px(140), gfx.measurestr(name) + px(20))
    local on = k == pad
    ink(on and C.blue or (hot == "tab" .. k) and C.hover or C.key)
    gfx.rect(x, px(4), tw, px(TABS - 8))
    text(name, x + px(10), px(4), tw - px(20), px(TABS - 8), on and C.on or C.text)
    tabs_at[k] = { x = x, w = tw }
    x = x + tw + px(3)
  end
  ink(hot == "newtab" and C.hover or C.key)
  gfx.rect(x, px(4), px(22), px(TABS - 8))
  text("+", x, px(4), px(22), px(TABS - 8), C.text, "c")
  tabs_at.new = { x = x, w = px(22) }
  for name, b in pairs(buttons_at()) do
    local lit = name == "play" and S.listening()
    ink(lit and C.blue or hot == name and C.hover or C.key)
    gfx.rect(b.x, b.y, b.w, b.h)
    if name == "play" then
      ink(lit and C.on or C.text)
      local cx, cy = b.x + b.w // 2, b.y + b.h // 2
      if lit then gfx.rect(cx - px(4), cy - px(4), px(8), px(8))
      else gfx.triangle(cx - px(3), cy - px(5), cx - px(3), cy + px(5), cx + px(5), cy) end
    else text("+", b.x, b.y, b.w, b.h, C.text, "c") end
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

local function selected_list()
  local list = {}
  for _, d in ipairs(ideas) do if sel[d] then list[#list + 1] = d end end
  return list
end
local function rename(d)
  local ok, name = r.GetUserInputs("Scratch Pad", 1, "Name:,extrawidth=150", d.name or "")
  if ok then d.name = name save() end
end
local function remove(list)
  local gone = {}
  for _, d in ipairs(list) do gone[d] = true end
  local keep = {}
  for _, d in ipairs(ideas) do if not gone[d] then keep[#keep + 1] = d end end
  ideas, sel = keep, {}
  save()
end
local function duplicate(list)
  local stop = 0
  for _, d in ipairs(list) do stop = math.max(stop, d.pos + d.len) end
  local first = math.huge
  for _, d in ipairs(list) do first = math.min(first, d.pos) end
  sel = {}
  for _, d in ipairs(list) do
    local c = { pos = d.pos + stop - first, len = d.len, guid = d.guid, color = d.color, name = d.name, chunk = d.chunk }
    ideas[#ideas + 1] = c
    sel[c] = true
  end
  save()
end
local function play(from)                      -- all of the pad, as Studio Pro; again: stop
  if S.listening() and not from then S.stop() return end
  if pad then S.play(pad, from) end
end
local function new_pad()
  local ok, name = r.GetUserInputs("New Scratch Pad", 1, "Name:,extrawidth=150", "Scratch Pad " .. (#S.pads() + 1))
  if ok then S.add(name ~= "" and name or nil) load() end
end
local function take_selected(move)
  local items = S.selected()
  if #items == 0 then return end
  if not pad then pad = S.ensure() end
  S.take_in(items, pad, nil, move)
  load()
end
local function pad_menu(k, x, y)
  menu({ { S.pads()[k] or "", head = true }, { "Rename...", function()
    local ok, name = r.GetUserInputs("Scratch Pad", 1, "Name:,extrawidth=150", S.pads()[k] or "")
    if ok and name ~= "" then S.rename(k, name) load() end
  end }, { "Delete", function()
    if #S.ideas(k) == 0 or r.ShowMessageBox("Delete \"" .. S.pads()[k] .. "\" and the ideas in it?", "Scratch Pad", 1) == 1 then S.delete(k) load() end
  end }, false, { "New Scratch Pad...", new_pad } }, x, y)
end
local function idea_menu(d, x, y)
  if not sel[d] then sel = { [d] = true } end
  local list = selected_list()
  menu({ { #list == 1 and (d.name ~= "" and d.name or "Idea") or (#list .. " ideas"), head = true },
    { "Play from here", function() play(d.pos) end },
    { "Into the arrangement, at the edit cursor", function() S.put_out(list, r.GetCursorPosition(), nil) end },
    false, { "Rename...", function() rename(d) end, false, #list > 1 }, { "Duplicate", function() duplicate(list) end },
    { "Delete", function() remove(list) end } }, x, y)
end
local function empty_menu(x, y)
  local none = r.CountSelectedMediaItems(0) == 0
  local docked = gfx.dock(-1) & 1 == 1
  menu({ { "Scratch Pad", head = true }, { "Copy the selected items in", function() take_selected(false) end, false, none },
    { "Move the selected items in", function() take_selected(true) end, false, none }, false,
    { S.listening() and "Stop" or "Play the pad", function() play() end, false, not pad }, false,
    { "New Scratch Pad...", new_pad }, false,
    { docked and "Float the window" or "Dock the window", function() gfx.dock(docked and 0 or 1) end } }, x, y)
end

-- ---------------------------------------------------------------- the mouse

local function under(x, y)                    -- what is at a place in the window
  if y < px(TABS) then
    for name, b in pairs(buttons_at()) do if x >= b.x and x < b.x + b.w then return name end end
    for k, t in pairs(tabs_at) do if x >= t.x and x < t.x + t.w then return k == "new" and "newtab" or "tab" .. k end end
    return nil
  end
  if y < head() then return "ruler" end
  if y >= gfx.h - sb_h() then return "hscroll" end
  for i = #ideas, 1, -1 do
    local d = ideas[i]
    local w = rows[row_of(d.guid) or #rows]
    if w and y >= w.y and y < w.y + w.h and x >= x_of(d.pos) and x < x_of(d.pos) + math.max(px(6), d.len * zoom * s) then return d end
  end
  return "empty"
end

local was, last_click, last_what = 0, 0, nil
-- from the arrangement: a press on an item there, and where the selected items were then
local outside
local function screen_mouse() return r.GetMousePosition() end
local function over_me(x, y)                  -- this window (or a part of it) under a point on the screen
  if not hwnd then return false end
  local w = r.JS_Window_FromPoint(x, y)
  for _ = 1, 4 do
    if not w then return false end
    if w == hwnd then return true end
    w = r.JS_Window_GetParent(w)
  end
  return false
end
local function watch_arrange()
  if not (JS and hwnd and arrange) then return end
  local down = r.JS_Mouse_GetState(1) == 1
  local x, y = screen_mouse()
  if down and not outside then
    local w = r.JS_Window_FromPoint(x, y)
    if w == arrange then
      local it = r.GetItemFromPoint(x, y, false)
      if it then
        local list = {}
        local items = r.IsMediaItemSelected(it) and S.selected() or { it }
        for _, i in ipairs(items) do
          list[#list + 1] = { it = i, pos = r.GetMediaItemInfo_Value(i, "D_POSITION"), tr = r.GetMediaItemTrack(i) }
        end
        outside = { items = list }
      else outside = { none = true } end
    else outside = { none = true } end
  elseif down and outside and not outside.none then
    if over_me(x, y) then
      local cx = select(1, r.JS_Window_ScreenToClient(hwnd, x, y))
      drag = drag or {}
      drag.incoming = cx
    elseif drag and drag.incoming then drag.incoming = nil end
  elseif not down and outside then
    local o = outside
    outside = nil
    if drag and drag.incoming then drag.incoming = nil end
    if o.none or not over_me(x, y) then return end
    -- dropped on the pad: the items go back where they were (REAPER moved them while dragging), a copy comes here
    r.PreventUIRefresh(1)
    local items = {}
    for _, e in ipairs(o.items) do
      if r.ValidatePtr2(0, e.it, "MediaItem*") then
        if r.GetMediaItemTrack(e.it) ~= e.tr then r.MoveMediaItemToTrack(e.it, e.tr) end
        r.SetMediaItemInfo_Value(e.it, "D_POSITION", e.pos)
        items[#items + 1] = e.it
      end
    end
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
    local cx = select(1, r.JS_Window_ScreenToClient(hwnd, x, y))
    if not pad then pad = S.ensure() end
    S.take_in(items, pad, snap(t_of(cx), gfx.mouse_cap & 8 == 8), false)
    load()
  end
end

local function mouse()
  local x, y, cap = gfx.mouse_x, gfx.mouse_y, gfx.mouse_cap
  local inside = x >= 0 and y >= 0 and x < gfx.w and y < gfx.h
  local what = inside and under(x, y) or nil
  hot = type(what) == "string" and what or nil
  local left_down, right_down = cap & 1 == 1, cap & 2 == 2
  local pressed, rpressed = left_down and was & 1 == 0, right_down and was & 2 == 0
  local released = not left_down and was & 1 == 1
  was = cap
  if pending then return end
  if pressed and inside then
    local now = r.time_precise()
    local double = now - last_click < 0.3 and last_what == what
    last_click, last_what = now, what
    if what == "play" then play()
    elseif what == "hscroll" then
      local tx, tw, span, seen = sb_thumb()
      if x >= tx and x < tx + tw then sdrag = { x = x, left = left, per = (span - seen) / math.max(1, gfx.w - tw) }
      else left = math.max(0, left + (x < tx and -1 or 1) * seen * 0.9) end    -- beside the thumb: a page
    elseif what == "ruler" then
      local la, lb = S.loop(pad)
      local xa, xb = x_of(la), x_of(lb)
      local mode = math.abs(x - xa) <= px(5) and "a" or math.abs(x - xb) <= px(5) and "b" or (x > xa and x < xb) and "move" or "new"
      rdrag = { x = x, t = t_of(x), mode = mode, la = la, lb = lb }
    elseif what == "add" then take_selected(false)
    elseif what == "newtab" then new_pad()
    elseif type(what) == "string" and what:find("^tab") then
      local k = tonumber(what:sub(4))
      if double then pad_menu(k, x, y) elseif k ~= pad then S.choose(k) load() end
    elseif type(what) == "table" then
      if double then rename(what) return end
      local was_sel = sel[what]
      if cap & 4 == 4 then sel[what] = true     -- Ctrl: add; a click without a drag takes it off again
      elseif not was_sel then sel = { [what] = true } end
      drag = { x = x, y = y, grab = what, dt = 0, rows = 0, off = t_of(x) - what.pos,    -- off: where in the idea it was grabbed
        untick = cap & 4 == 4 and was_sel }
    elseif what == "empty" then
      sel = {}
      if double then take_selected(false) end
    end
  elseif rpressed and inside then
    if type(what) == "table" then idea_menu(what, x, y)
    elseif type(what) == "string" and what:find("^tab") then pad_menu(tonumber(what:sub(4)), x, y)
    else empty_menu(x, y) end
  end
  if sdrag then
    if left_down then left = math.max(0, sdrag.left + (x - sdrag.x) * sdrag.per) else sdrag = nil end
  end
  if rdrag and left_down then
    if not rdrag.moved and math.abs(x - rdrag.x) > 3 then rdrag.moved = true end
    if rdrag.moved and pad then
      local free, b1 = cap & 8 == 8, beat()
      local t = snap(t_of(x), free)
      local m, la, lb = rdrag.mode, rdrag.la, rdrag.lb
      if m == "a" then rdrag.a, rdrag.b = math.min(t, lb - b1), lb
      elseif m == "b" then rdrag.a, rdrag.b = la, math.max(t, la + b1)
      elseif m == "move" then
        local d = snap(la + t_of(x) - rdrag.t, free) - la
        d = math.max(d, -la)
        rdrag.a, rdrag.b = la + d, lb + d
      else
        local t1 = snap(rdrag.t, free)
        if t == t1 then t = t1 + b1 end
        rdrag.a, rdrag.b = math.min(t, t1), math.max(t, t1)
      end
    end
  elseif rdrag and not left_down then
    local d = rdrag
    rdrag = nil
    if d.moved and d.a then S.set_loop(pad, d.a, d.b)
    elseif not d.moved then play(snap(d.t, cap & 8 == 8)) end    -- a click: play from there
  end
  if drag and drag.grab and left_down then
    if not drag.moving and (math.abs(x - drag.x) > 3 or math.abs(y - drag.y) > 3) then drag.moving = true end
    if drag.moving then
      drag.inside = inside
      local t = snap(drag.grab.pos + (x - drag.x) / (zoom * s), cap & 8 == 8)
      drag.dt = t - drag.grab.pos
      local from, to = row_of(drag.grab.guid), row_at(y)
      drag.rows = from and to and to - from or 0
    end
  elseif drag and drag.grab and released then
    local d = drag
    drag = nil
    if not d.moving then
      if d.untick then sel[d.grab] = nil end
      return
    end
    local list = selected_list()
    if d.inside then
      if cap & 4 == 4 then                     -- Ctrl: a copy
        local copies = {}
        for _, o in ipairs(list) do
          local c = { pos = o.pos, len = o.len, guid = o.guid, color = o.color, name = o.name, chunk = o.chunk }
          ideas[#ideas + 1] = c
          copies[#copies + 1] = c
        end
        list, sel = copies, {}
        for _, c in ipairs(copies) do sel[c] = true end
      end
      for _, o in ipairs(list) do
        o.pos = math.max(0, o.pos + d.dt)
        local k = row_of(o.guid)
        if k and d.rows ~= 0 then o.guid = rows[math.max(1, math.min(#rows, k + d.rows))].guid end
      end
      save()
    elseif JS then                              -- out of the window: onto a track in the arrangement?
      local sx, sy = r.GetMousePosition()
      local w = r.JS_Window_FromPoint(sx, sy)
      if w == arrange then
        local tr = r.GetTrackFromPoint(sx, sy)
        local t = T.time_at(sx)
        if t then t = math.max(0, t - d.off) end
        if t and r.GetToggleCommandState(1157) == 1 then t = r.SnapToGrid(0, t) end
        local first = math.huge
        for _, o in ipairs(list) do first = math.min(first, o.pos) end
        table.sort(list, function(a, b) return a == d.grab or (b ~= d.grab and a.pos < b.pos) end)    -- the grabbed one leads the tracks
        if tr and t then S.put_out(list, math.max(0, t - (d.grab.pos - first)), tr) end
      end
    end
  end
  if gfx.mouse_wheel ~= 0 and inside then
    local wv = gfx.mouse_wheel > 0 and 1 or -1
    if cap & 4 == 4 then                       -- Ctrl: zoom around the mouse
      local t = t_of(x)
      zoom = math.max(4, math.min(800, zoom * (wv > 0 and 1.25 or 0.8)))
      left = math.max(0, t - x / (zoom * s))
    elseif cap & 8 == 8 then                   -- Shift: along
      left = math.max(0, left - wv * 80 / (zoom * s) * s)
    else r.CSurf_OnScroll(0, -wv * 2) end      -- up and down: with the arrangement
    gfx.mouse_wheel = 0
  end
  if gfx.mouse_hwheel and gfx.mouse_hwheel ~= 0 then
    left = math.max(0, left + (gfx.mouse_hwheel > 0 and 1 or -1) * 80 / zoom)
    gfx.mouse_hwheel = 0
  end
end

-- ---------------------------------------------------------------- the keys

local function keys(c)
  if c == 6579564 or c == 8 then               -- Del, Backspace
    local list = selected_list()
    if #list > 0 then remove(list) end
  elseif c == 32 then play() end
end

-- ---------------------------------------------------------------- the loop

local shown, shown_look, next_rows, t_find = nil, nil, 0, 0
local function quit()
  S.stop()
  if view_due and r.EnumProjects(-1) == view_proj then S.set_view(view_pad, zoom, left) end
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
load()

local function loop()
  local c = gfx.getchar()
  if c == -1 then return end
  if r.GetExtState(EXT, "close") ~= "" then r.DeleteExtState(EXT, "close", false) return gfx.quit() end
  if JS and not (hwnd and r.JS_Window_IsWindow(hwnd)) and t_find <= r.time_precise() then    -- docked or floated again: a new window
    hwnd, t_find = r.JS_Window_Find("Scratch Pad", true), r.time_precise() + 0.5
  end
  s = gfx.ext_retina or 1
  gfx.setfont(1, "Arial", px(13))
  gfx.setfont(2, "Arial", px(11))
  if r.GetExtState(LOOK.EXT, "now") ~= (shown_look or "") then shown_look = r.GetExtState(LOOK.EXT, "now") colours() shown = nil end
  if S.rev() ~= seen_rev or r.EnumProjects(-1) ~= seen_proj then load() end
  local t = r.time_precise()
  if t >= next_rows or drag then read_rows() next_rows = t + 0.1 end
  if menu_answer() then shown = nil end
  keys(c)
  mouse()
  watch_arrange()
  S.watch()
  listen_at = nil
  if S.listen_pad() == pad then listen_at = r.GetPlayPosition() - (S.listen_start() or 0) end
  if pad and (zoom ~= vz or left ~= vl) then vz, vl, view_due = zoom, left, t + 0.5 end
  if view_due and t >= view_due then S.set_view(pad, zoom, left) view_due = nil end
  -- draw only when something changed
  for _, d in ipairs(ideas) do local l = looks[d] if l and l.again and t >= l.again then shape(d) end end
  local sig = { shapes, gfx.w, gfx.h, pad or 0, seen_rev or "", tostring(hot), zoom, left, tostring(listen_at and math.floor(listen_at * zoom * s)) }
  for _, w in ipairs(rows) do sig[#sig + 1] = w.y .. "," .. w.h .. "," .. w.color end
  for d in pairs(sel) do sig[#sig + 1] = tostring(d) end
  local la, lb = loop_now()
  sig[#sig + 1] = ("%.4f %.4f %s"):format(la, lb, tostring(S.listen_pad()))
  sig[#sig + 1] = tostring(sdrag ~= nil)
  if drag then sig[#sig + 1] = tostring(drag.dt) .. tostring(drag.rows) .. tostring(drag.inside) .. tostring(drag.incoming) .. tostring(drag.moving) end
  local want = table.concat(sig, " ")
  if want ~= shown then shown = want draw() end
  r.defer(loop)
end
loop()
