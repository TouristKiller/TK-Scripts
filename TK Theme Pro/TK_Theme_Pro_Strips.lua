-- @noindex
-- TK Theme Pro: Studio Pro's two strips at the track list. Above it (in the place of REAPER's main
-- toolbar): the options, automation, the global tracks (ruler, marker, arranger), the track manager and
-- a plus; next to the lanes of the ruler their names. Below it (over REAPER's line of information): all
-- mutes, all solos, all effects, and the height of the tracks.
-- Drawn over REAPER's own windows with js_ReaScriptAPI, so they stay in their place by themselves.
-- Started by tools/arrange.lua (Settings, Workspace) and with REAPER by one line in __startup.lua.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local now = r.time_precise
if not (r.JS_Composite and r.JS_WindowMessage_Intercept) then return end
local A = dofile(HERE .. "tools/arrange.lua")
if A.running() then return end
local PAL = dofile(HERE .. "TK_Theme_Pro_Palette.lua")
local LOOK = dofile(HERE .. "tools/look.lua")
local T = dofile(HERE .. "tools/tools.lua")
local VIEWS = dofile(HERE .. "tools/tracks.lua")
local MENU = "TK Theme Pro Menu"

local function on(id) return r.GetToggleCommandStateEx(0, id) == 1 end
local function cmd(id) r.Main_OnCommandEx(id, 0, 0) end
local function info(key, v) return r.GetSetProjectInfo(0, key, v or 0, v ~= nil) end

-- ---------------------------------------------------------------- colours, icons, letters

local PLAIN = { face = 0x1F2226, foot = 0x202327, band = 0x2F3840, edge = 0x0D0D0D, cell = 0x16181A, icon = 0x9C9DA0, lit = 0xF0F2F4,
  hover = 0xC9CCD0, text = 0xB4B7BB }
local BLUE, RED, YELLOW = 0x3891DE, 0xE0524C, 0xE8C34A
local C, look_rev = {}, nil
local function dress()
  look_rev = r.GetExtState(LOOK.EXT, "rev")
  local v = LOOK.get()
  local map = LOOK.mapper(v, "background")
  for k, c in pairs(PLAIN) do C[k] = LOOK.hex(map, c) end
  C.light = v.light == 1
end
local function argb(c) return 0xFF000000 | c end

local scale, sheet = nil, 100
local function px(v) return math.floor(v * scale + 0.5) end
local ICONS, CELL = { "wrench", "curve", "ruler", "flag", "blocks", "list", "plus", "minus", "power", "down", "more" }, 22    -- as in tk_pro_bar.py
local shape, shapes = {}, {}                  -- name -> the dots of an icon: x, y, how much; those of each sheet
local fonts = {}
local function no_fonts()
  for _, f in pairs(fonts) do r.JS_LICE_DestroyFont(f.lice) r.JS_GDI_DeleteObject(f.gdi) end
  fonts = {}
end
local function real_scale() return (tonumber((select(2, r.ThemeLayout_GetLayout("tcp", -3)))) or 256) / 256 end
local function load_scale(s)
  if s == scale then return end
  scale, sheet = s, nil
  for _, n in ipairs({ 100, 125, 150, 200 }) do sheet = sheet or n >= s * 100 - 1 and n end
  sheet = sheet or 200
  shape = shapes[sheet]
  if shape then return end
  shape = {}
  shapes[sheet] = shape
  local png = r.JS_LICE_LoadPNG(HERE .. "toolbar/strip" .. sheet .. ".png")
  if png then
    local n = math.floor(CELL * sheet / 100 + 0.5)
    for i, name in ipairs(ICONS) do
      local dots = { n = n }
      for y = 0, n - 1 do for x = 0, n - 1 do
        local a = math.floor(r.JS_LICE_GetPixel(png, (i - 1) * n + x, y)) >> 24 & 255
        if a > 8 then dots[#dots + 1] = { x, y, a / 255 } end
      end end
      shape[name] = dots
    end
    r.JS_LICE_DestroyBitmap(png)
  end
end
local function letters(size)
  local h = px(size)
  if not fonts[h] then
    local gdi = r.JS_GDI_CreateFont(h, 400, 0, false, false, false, "Arial")
    local lice = r.JS_LICE_CreateFont()
    r.JS_LICE_SetFontFromGDI(lice, gdi, "")
    fonts[h] = { gdi = gdi, lice = lice, h = h }
  end
  return fonts[h]
end
local ROUGH = { M = .83, S = .67 }            -- how wide the letters are, for 1 of height
local function wide(text, size)
  local w = 0
  for ch in text:gmatch(".") do w = w + (ROUGH[ch] or ch:find("[A-Z]") and .67 or ch:find("[iljt%-]") and .28 or ch == "m" and .8 or .54) end
  return w * px(size) * 0.88
end

local B                                       -- the bitmap that is drawn in
local function fill(x, y, w, h, c) if w > 0 and h > 0 then r.JS_LICE_FillRect(B, x, y, w, h, argb(c), 1, "COPY") end end
local function icon(name, cx, cy, c)
  local dots = shape[name]
  if not dots then return end
  local x0, y0 = math.floor(cx - dots.n / 2 + 0.5), math.floor(cy - dots.n / 2 + 0.5)
  for _, d in ipairs(dots) do r.JS_LICE_PutPixel(B, x0 + d[1], y0 + d[2], argb(c), d[3], "COPY") end
end
local function write(text, x, cy, w, size, c, middle)
  local f = letters(size)
  r.JS_LICE_SetFontColor(f.lice, argb(c))
  if middle then x = x + math.max(0, (w - wide(text, size)) // 2) end
  r.JS_LICE_DrawText(B, f.lice, text, #text, math.floor(x), math.floor(cy - f.h / 2), math.floor(x + w), math.floor(cy - f.h / 2) + f.h + 2)
end

-- ---------------------------------------------------------------- REAPER's windows they are drawn on

local MAIN = r.GetMainHwnd()
local CATCH = { "WM_LBUTTONDOWN", "WM_LBUTTONUP", "WM_LBUTTONDBLCLK", "WM_RBUTTONDOWN", "WM_RBUTTONUP", "WM_MOUSEMOVE", "WM_CONTEXTMENU" }
local SETTEXT = "0x000C"                      -- WM_SETTEXT: REAPER writes what is under the mouse on its line, right over the strip
local SS_NOTIFY = 0x100                       -- without it a line of text lets the mouse through
local STRIP = { head = { name = "head", on = {} }, foot = { name = "foot", on = {} } }

local function rect(h)
  local ok, x, y, x2, y2 = r.JS_Window_GetRect(h)
  if ok then return x, math.min(y, y2), x2 - x, math.abs(y2 - y) end
end
local function windows()
  local t = {}
  local _, all = r.JS_Window_ListAllChild(MAIN)
  local list, tcp, tx, ty = {}, nil, nil, nil
  for a in (all or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(a)
    if h and r.JS_Window_GetParent(h) == MAIN and r.JS_Window_IsVisible(h) then
      local class = r.JS_Window_GetClassName(h)
      if class == "REAPERTCPDisplay" then
        local x, y = rect(h)
        if not tcp then tcp, tx, ty = h, x, y elseif y < ty then tx, ty = x, y end       -- (pinned tracks have one of their own)
      elseif class == "REAPERTimeDisplay" then t.time = h
      elseif class == "REAPERRulerHeader" then t.names = h
      elseif class == "REAPERVirtWndDlgHost" then list[#list + 1] = h
      elseif r.JS_Window_GetLong(h, "ID") == 1259 then t.foot = h end
    end
  end
  if tcp and t.time then                      -- the toolbar right above the track list, next to the ruler
    local _, ry, _, rh = rect(t.time)
    for _, h in ipairs(list) do
      local x, y, _, hh = rect(h)
      if math.abs(x - tx) < 8 and y >= ry - 8 and y + hh <= math.max(ty, ry + rh) + 8 then t.bar = h end
    end
  end
  return t
end

local function let_go(s)                      -- everything of a strip as it was
  for _, w in ipairs(s.on) do
    if r.JS_Window_IsWindow(w.h) then
      for _, m in ipairs(CATCH) do r.JS_WindowMessage_Release(w.h, m) end
      if s.bmp then r.JS_Composite_Unlink(w.h, s.bmp, true) end
      if w.line then r.JS_WindowMessage_Release(w.h, SETTEXT) end
      if w.style then r.JS_Window_SetLong(w.h, "STYLE", w.style) end
      r.JS_Window_InvalidateRect(w.h, 0, 0, w.w, w.hh, true)
    end
  end
  if s.bmp then r.JS_LICE_DestroyBitmap(s.bmp) end
  s.on, s.bmp, s.shown, s.items = {}, nil, nil, {}
end
-- hs: the windows next to each other, from the left
local function take(s, hs)
  local key, W, H, list = {}, 0, 0, {}
  for _, h in ipairs(hs) do
    local _, w, hh = r.JS_Window_GetClientSize(h)
    key[#key + 1] = ("%s:%d:%d"):format(tostring(h), w, hh)
    list[#list + 1] = { h = h, x = W, w = w, hh = hh }
    W, H = W + w, math.max(H, hh)
  end
  key = table.concat(key, " ")
  if key == s.key and s.bmp then return end
  let_go(s)
  s.key = key
  if W < 60 or H < 10 then return end
  s.w, s.h, s.bmp, s.on = W, H, r.JS_LICE_CreateBitmap(true, W, H), list
  for _, w in ipairs(list) do
    r.JS_Composite(w.h, 0, 0, w.w, w.hh, s.bmp, w.x, 0, w.w, w.hh, true)
    for _, m in ipairs(CATCH) do r.JS_WindowMessage_Intercept(w.h, m, false) end
    w.seen = {}
    if s == STRIP.foot then
      w.line, w.text = true, r.JS_Window_GetTitle(w.h)
      r.JS_WindowMessage_Intercept(w.h, SETTEXT, false)
      local style = math.floor(r.JS_Window_GetLong(w.h, "STYLE") or 0)
      if style & SS_NOTIFY == 0 then w.style = style r.JS_Window_SetLong(w.h, "STYLE", style | SS_NOTIFY) end
    end
  end
end

-- ---------------------------------------------------------------- the menus (tools/TK_Theme_Pro_Menu.lua)

local pending, pending_at
local function menu(rows, sx, sy, lift)       -- rows as in the tool bar: { text, function or command id, checked, greyed, head =, sub = rows }, false = a line
  local id = T.menu_id()
  if id == 0 then return end
  local lines, acts = {}, {}
  local function add(row)
    if not row then lines[#lines + 1] = "s\t\t\t\t"
    elseif row.sub then
      lines[#lines + 1] = "u\t\t\t\t" .. row[1]
      for _, one in ipairs(row.sub) do add(one) end
      lines[#lines + 1] = "e\t\t\t\t"
    else
      local n = ""
      if not row.head then acts[#acts + 1] = row[2] or false n = #acts end
      lines[#lines + 1] = (row.head and "h" or "r") .. "\t" .. n .. "\t" .. (row[3] and "c" or "") .. (row[4] and "g" or "") .. "\t\t" .. row[1]
    end
  end
  for _, row in ipairs(rows) do add(row) end
  for k, v in pairs({ rows = table.concat(lines, "\n"), at = ("%d %d %d"):format(sx, sy, lift or 0), scale = scale, sheet = sheet, pictures = LOOK.pictures() or "" }) do
    r.SetExtState(MENU, k, tostring(v), false)
  end
  r.DeleteExtState(MENU, "pick", false)
  pending, pending_at = acts, now()
  cmd(id)
end
local function menu_answer()
  if not pending then return end
  local pick = r.GetExtState(MENU, "pick")
  if pick == "" then
    if r.GetExtState(MENU, "open") == "" and now() - pending_at > 1.5 then pending = nil end
    return
  end
  r.DeleteExtState(MENU, "pick", false)
  local act = pending[tonumber(pick) or 0]
  pending = nil
  if type(act) == "function" then act() elseif act then cmd(act) end
  r.SetCursorContext(1)
  return true
end

-- ---------------------------------------------------------------- what the keys do

local function undo(text, act, flags)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  act()
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, text, flags or 1)
end
local function tracks() local i, n = -1, r.CountTracks(0) return function() i = i + 1 if i < n then return r.GetTrack(0, i) end end end

-- Everything of one kind off with a click; the next click gives back what was on
local kept = {}
local function all_of(kind, key, off, is, text)
  local project = tostring(r.EnumProjects(-1))
  local id = kind .. project
  local list = {}
  for tr in tracks() do if is(tr) then list[#list + 1] = { r.GetTrackGUID(tr), r.GetMediaTrackInfo_Value(tr, key) } end end
  if #list > 0 then
    kept[id] = list
    undo("All tracks: " .. text .. " off", function() for tr in tracks() do if is(tr) then r.SetMediaTrackInfo_Value(tr, key, off) end end end)
  elseif kept[id] then
    local was = {}
    for _, t in ipairs(kept[id]) do was[t[1]] = t[2] end
    undo("All tracks: " .. text .. " as it was", function()
      for tr in tracks() do local v = was[r.GetTrackGUID(tr)] if v then r.SetMediaTrackInfo_Value(tr, key, v) end end
    end)
  elseif kind == "fx" then
    undo("All tracks: effects on", function() for tr in tracks() do r.SetMediaTrackInfo_Value(tr, key, 1) end end)
  end
end
local function muted(tr) return r.GetMediaTrackInfo_Value(tr, "B_MUTE") > 0 end
local function soloed(tr) return r.GetMediaTrackInfo_Value(tr, "I_SOLO") > 0 end
local function effects(tr) return r.GetMediaTrackInfo_Value(tr, "I_FXEN") > 0 and r.TrackFX_GetCount(tr) > 0 end

-- Studio Pro's names; the heights are the ones where this theme shows more
local SIZES = { { "Minimal", 24 }, { "Tiny", 34 }, { "Small", 44 }, { "Normal", 60 }, { "Medium", 90 }, { "Large", 130 }, { "X-Large", 200 } }
local function set_size(h)
  r.PreventUIRefresh(1)                       -- (REAPER has no undo for the height of a track)
  for tr in tracks() do
    if r.GetMediaTrackInfo_Value(tr, "B_HEIGHTLOCK") == 0 then r.SetMediaTrackInfo_Value(tr, "I_HEIGHTOVERRIDE", px(h)) end
  end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
end

-- the lanes of the ruler: bit 1 = new regions go there (the Arranger), bit 2 = new markers
local function lane_of(bit)
  for i = 0, math.min(47, info("RULER_LANE_COUNT") - 1) do
    if math.floor(info("RULER_LANE_DEFAULT:" .. i)) & bit ~= 0 then return i end
  end
end
local function lane_on(bit)
  local i = lane_of(bit)
  return i ~= nil and info("RULER_LANE_HIDDEN:" .. i) == 0
end
local function show_lane(i, yes)
  info("RULER_LANE_HIDDEN:" .. i, yes and 0 or 1)
  cmd(43711)                                  -- as high as its lanes need
  r.UpdateTimeline()
end
local function toggle_lane(bit) local i = lane_of(bit) if i then show_lane(i, not lane_on(bit)) end end

local SECTIONS = { { "Intro", 0x28965A }, { "Verse", 0x286EAA }, { "Chorus", 0xAA501E }, { "Bridge", 0x7A4AA8 }, { "Solo", 0xA8841E }, { "Outro", 0x56616C } }
-- the sections of a lane: { what REAPER has, start, end }
local function sections(lane)
  local t, get = {}, r.GetRegionOrMarkerInfo_Value
  for i = 0, r.GetNumRegionsOrMarkers(0) - 1 do
    local m = r.GetRegionOrMarker(0, i, "")
    if m and get(0, m, "B_ISREGION") ~= 0 and get(0, m, "I_LANENUMBER") == lane then
      t[#t + 1] = { m = m, a = get(0, m, "D_STARTPOS"), b = get(0, m, "D_ENDPOS") }
    end
  end
  return t
end
-- A section starts at the edit cursor and is four bars long, or as long as the time selection when the cursor
-- stands at its start (one that was left somewhere else doesn't count). They never lie over each other: the one
-- the cursor is in ends there, the new one ends where the next begins, and one that starts there already gets
-- the new name.
local NEAR = 0.002
local function new_section(name, colour, lane)
  local a = r.GetCursorPosition()
  local _, bar = r.TimeMap2_timeToBeats(0, a + NEAR)
  local b = r.TimeMap2_beatsToTime(0, 0, bar + 4)
  local ta, tb = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  if tb - ta > NEAR and math.abs(ta - a) < NEAR then b = tb end
  local native = colour and r.ColorToNative(colour >> 16, colour >> 8 & 255, colour & 255) | 0x1000000 or 0
  undo("New section: " .. name, function()
    local same
    for _, s in ipairs(sections(lane)) do
      if math.abs(s.a - a) < NEAR then same = same or s
      elseif s.a > a then b = math.min(b, s.a)
      elseif s.b > a + NEAR then r.SetRegionOrMarkerInfo_Value(0, s.m, "D_ENDPOS", a) end
    end
    if same then
      r.GetSetRegionOrMarkerInfo_String(0, same.m, "P_NAME", name, true)
      r.SetRegionOrMarkerInfo_Value(0, same.m, "I_CUSTOMCOLOR", native)
    else r.AddProjectMarker2(0, true, a, b, name, -1, native) end
  end, 8)
  r.UpdateTimeline()
end
local function remove_section(lane)            -- the one the edit cursor is in (of several: the one that starts last)
  local at, hit = r.GetCursorPosition(), nil
  for _, s in ipairs(sections(lane)) do
    if s.a <= at + NEAR and s.b > at + NEAR and (not hit or s.a >= hit.a) then hit = s end
  end
  if not hit then return end
  undo("Remove section", function()
    r.DeleteProjectMarkerByIndex(0, math.floor(r.GetRegionOrMarkerInfo_Value(0, hit.m, "I_INDEX")))
  end, 8)
  r.UpdateTimeline()
end
local function section_menu(lane, x, y)
  local rows = { { "New section at the cursor", head = true } }
  for _, s in ipairs(SECTIONS) do rows[#rows + 1] = { s[1], function() new_section(s[1], s[2], lane) end } end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Another name...", function()
    local ok, text = r.GetUserInputs("New section", 1, "Name,extrawidth=80", "")
    if ok and text ~= "" then new_section(text, nil, lane) end
  end }
  menu(rows, x, y)
end
local function lane_menu(i, x, y)
  menu({ { "Hide", function() show_lane(i, false) end }, { "Rename...", function()
      local _, name = r.GetSetProjectInfo_String(0, "RULER_LANE_NAME:" .. i, "", false)
      local ok, text = r.GetUserInputs("Name", 1, "Name,extrawidth=80", name)
      if ok then r.GetSetProjectInfo_String(0, "RULER_LANE_NAME:" .. i, text, true) r.UpdateTimeline() end
    end }, false, { "One more lane...", 43540 }, { "All lanes...", 43542 } }, x, y)
end

local function options(x, y, lift)
  menu({ { "Names inside the items", function() A.set_names(not A.names()) end, A.names() },
    { "Buttons on the items", function() A.set_buttons(not A.buttons()) end, A.buttons(), not A.can_buttons },
    { "Only bars in the ruler (this project)", function() A.set_bars(not A.bars()) end, A.bars() },
    { "Master on the right in the mixer (this project)", function() A.set_master(not A.master()) end, A.master() }, false,
    { "This strip (off: REAPER's toolbar)", function() A.set_strip("head", not A.strip("head")) end, A.strip("head") },
    { "The strip below the tracks", function() A.set_strip("foot", not A.strip("foot")) end, A.strip("foot") }, false,
    { "TK Theme Pro settings...", function()
      local id = r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Settings.lua", true)
      if id ~= 0 then r.Main_OnCommand(id, 0) end
    end } }, x, y, lift)
end
local function add_menu(x, y)
  menu({ { "Track", 40001 }, { "Several tracks...", 41067 }, { "Instrument on a new track...", 40701 }, { "Track from a template...", 46000 } }, x, y)
end
local function views_menu(x, y, lift) menu(VIEWS.rows(), x, y, lift) end
local function size_menu(x, y, lift)
  local rows = {}
  for _, s in ipairs(SIZES) do rows[#rows + 1] = { s[1], function() set_size(s[2]) end, STRIP.foot.size == s[1] } end
  menu(rows, x, y, lift)
end

-- ---------------------------------------------------------------- where the lanes of the ruler are

-- REAPER doesn't tell how high a lane is: the lines between them are found in the picture of the ruler
local function lanes(time)
  local list = {}
  for i = 0, math.min(47, info("RULER_LANE_COUNT") - 1) do
    if info("RULER_LANE_VISIBLE:" .. i) ~= 0 then list[#list + 1] = { i = i, kind = math.floor(info("RULER_LANE_DEFAULT:" .. i)) } end
  end
  if #list == 0 then return list end
  local _, w, h = r.JS_Window_GetClientSize(time)
  h = math.min(h, 1200)
  local line, back = r.GetThemeColor("marker_lane_bg", 0), r.GetThemeColor("region_lane_bg", 0)
  if line == back or w < 40 or h < 10 then return {} end
  local lr, lg, lb = r.ColorFromNative(line)
  local want = lr << 16 | lg << 8 | lb
  local bmp = r.JS_LICE_CreateBitmap(true, 3, h)
  local dc = r.JS_GDI_GetClientDC(time)
  for k, at in ipairs({ .97, .61, .29 }) do r.JS_GDI_Blit(r.JS_LICE_GetDC(bmp), k - 1, 0, dc, math.floor(w * at), 0, 1, h) end
  r.JS_GDI_ReleaseDC(time, dc)
  local at = {}
  for y = 0, h - 1 do
    for k = 0, 2 do
      if math.floor(r.JS_LICE_GetPixel(bmp, k, y)) & 0xFFFFFF == want then
        if at[#at] ~= y - 1 then at[#at + 1] = y end
        break
      end
    end
  end
  r.JS_LICE_DestroyBitmap(bmp)
  if #at < #list + 1 then return nil end      -- not to be seen now: as it was
  for k, l in ipairs(list) do l.y, l.h = at[k], at[k + 1] - at[k] end
  return list
end

-- ---------------------------------------------------------------- drawing

local hot                                     -- the item under the mouse
local function key(s, x, y, w, h, t) t.x, t.y, t.w, t.h, t.s = x, y, w, h, s s.items[#s.items + 1] = t return t end
local function ink(t, c) return hot and hot.id == t.id and hot.s == t.s and (c == C.icon and C.hover or C.lit) or c end

local function draw_head(s)
  s.items = {}
  B = s.bmp
  local W, H, y0 = s.w, s.h, 0
  fill(0, 0, W, H, C.face)
  for _, l in ipairs(s.lanes or {}) do
    local y, h = l.y - s.off, l.h
    fill(0, y, W, h, C.band)
    fill(0, y, W, 1, C.edge)
    y0 = y + h
    local arr = l.kind & 1 ~= 0
    local cy = y + (h + 1) / 2
    key(s, 0, y, W, h, { id = "lane" .. l.i, tip = "Right-click: hide, rename, more lanes", menu = function(x, yy) lane_menu(l.i, x, yy) end })
    local right = W - px(28)
    if l.kind > 0 then
      if h >= px(15) then icon(arr and "blocks" or "flag", W - px(16), cy, C.icon) end     -- (a low ruler has no room for it)
      if W >= px(170) then
        local plus = key(s, W - px(76), y, px(22), h, { id = "plus" .. l.i, menu_too = true, tip = arr and "New section at the edit cursor: four bars, or the time selection that starts there" or "Marker at the cursor",
          act = arr and function(x, yy) section_menu(l.i, x, yy) end or function() cmd(40157) end })
        local minus = key(s, W - px(54), y, px(22), h, { id = "minus" .. l.i, tip = arr and "Remove the section the edit cursor is in" or "Remove the marker near the cursor",
          act = arr and function() remove_section(l.i) end or function() cmd(40613) end })
        icon("more", plus.x + px(11), cy, ink(plus, C.text))
        icon("minus", minus.x + px(11), cy, ink(minus, C.text))
        right = W - px(78)
      end
    end
    write(l.name, px(11), cy, right - px(11), 14, C.text)
  end
  if y0 > 0 then fill(0, y0, W, 1, C.edge) y0 = y0 + 1 end
  -- the keys
  local L = { { id = "wrench", icon = "wrench", act = options, tip = "Options of the arrangement" },
    { id = "curve", icon = "curve", lit = s.auto, act = function() cmd(40926) end, tip = "Show automation: the active envelopes of all tracks" },
    { id = "ruler", icon = "ruler", gap = true, lit = s.second, tip = "Ruler: the time as well, under the bars",
      act = function() cmd(on(42360) and A.SECONDS or 42360) end },
    { id = "flag", icon = "flag", lit = s.flag, act = function() toggle_lane(2) end, tip = "Marker track" },
    { id = "blocks", icon = "blocks", lit = s.blocks, act = function() toggle_lane(1) end, tip = "Arranger track: the regions, as the sections of the song" } }
  local gone = s.hidden or 0
  local R = { { id = "list", icon = "list", lit = s.list, colour = gone > 0 and BLUE, act = views_menu, menu = function() cmd(40906) end,
      tip = "Which tracks are shown" .. (gone > 0 and (" (" .. gone .. " hidden)") or "") .. ". Right-click: REAPER's track manager" },
    { id = "add", icon = "plus", act = add_menu, tip = "Add tracks" } }
  local step, gap = px(28), px(16)
  for _, name in ipairs({ "list", "ruler", "curve", "blocks", "flag" }) do      -- what goes first in a narrow panel
    if (#L + #R) * step + gap <= W then break end
    for _, t in ipairs({ L, R }) do for i, k in ipairs(t) do if k.id == name then table.remove(t, i) break end end end
  end
  local cy = y0 + (H - y0) // 2
  local x = px(4)
  local function put(k, at)
    local more = k.w0 or 0
    key(s, at - more, y0, step + more, H - y0, k)
    icon(k.icon, at + step / 2, cy, ink(k, k.lit and C.lit or k.colour or C.icon))
  end
  local gapped
  for _, k in ipairs(L) do
    if not gapped and (k.gap or k.id == "flag") then x, gapped = x + gap, true end
    put(k, x) x = x + step
  end
  local count = R[1].id == "list" and gone > 0 and tostring(gone)
  if count then                                -- how many are hidden, before the icon when there is room
    local at, w = W - px(2) - #R * step, math.ceil(wide(count, 13)) + px(3)
    if at - w >= x then
      R[1].w0 = w
      write(count, at - w + px(3), cy, w, 13, ink(R[1], BLUE))
    end
  end
  for i, k in ipairs(R) do put(k, W - px(2) - (#R - i + 1) * step) end
end

local function draw_foot(s)
  s.items = {}
  B = s.bmp
  local W, H = s.w, s.h
  local real = scale
  load_scale(math.min(scale, H / 16))         -- REAPER doesn't always make its line as high as the rest
  fill(0, 0, W, H, C.foot)
  local cell = math.min(px(49), W // 6)
  local function part(i, t)
    key(s, (i - 1) * cell, 0, cell, H, t)
    fill(i * cell - 1, 0, 1, H, C.cell)
    return (i - 1) * cell
  end
  local m = { id = "mute", tip = s.mute and "Mute off on all tracks" or "Mute: back on the tracks that had it", act = function() all_of("mute", "B_MUTE", 0, muted, "mute") end }
  write("M", part(1, m), H / 2, cell, 14, s.mute and RED or ink(m, C.icon), true)
  local o = { id = "solo", tip = s.solo and "Solo off on all tracks" or "Solo: back on the tracks that had it", act = function() all_of("solo", "I_SOLO", 0, soloed, "solo") end }
  write("S", part(2, o), H / 2, cell, 14, s.solo and YELLOW or ink(o, C.icon), true)
  local f = { id = "fx", tip = s.fx and "All effects off" or "The effects on again", act = function() all_of("fx", "I_FXEN", 0, effects, "effects") end }
  icon("power", part(3, f) + cell / 2, H / 2, s.fx and BLUE or ink(f, C.icon))
  local z = key(s, 3 * cell, 0, W - 3 * cell, H, { id = "size", tip = "Height of the tracks", act = size_menu })
  write(s.size, 3 * cell, H / 2, W - 3 * cell - px(20), 14, ink(z, C.text), true)
  icon("down", W - px(16), H / 2, ink(z, C.icon))
  load_scale(real)
end

-- ---------------------------------------------------------------- what there is to show

local state_seen, state_at = nil, 0
local function read_tracks(s, t)
  local n = r.GetProjectStateChangeCount(0)
  if n == state_seen and t < state_at then return end
  state_seen, state_at = n, t + 1
  s.solo = r.AnyTrackSolo(0)
  s.mute, s.fx = false, false
  local h, same
  for tr in tracks() do
    s.mute = s.mute or muted(tr)
    s.fx = s.fx or effects(tr)
    if r.GetMediaTrackInfo_Value(tr, "B_SHOWINTCP") == 1 then
      local v = r.GetMediaTrackInfo_Value(tr, "I_TCPH")
      if v > px(20) then                      -- (a folder that is closed makes its tracks lower)
        if same == nil then h, same = v, true elseif v ~= h then same = false end
      end
    end
  end
  s.size = same == false and "Several" or "Custom"
  if h == nil then s.size = "Normal" end
  if same then for _, z in ipairs(SIZES) do if math.abs(px(z[2]) - h) <= 1 then s.size = z[1] end end end
end
local function read_head(s, W)
  s.auto, s.second, s.list = on(40926), not on(42360), on(40906)
  s.flag, s.blocks = lane_on(2), lane_on(1)
  local n, t = r.GetProjectStateChangeCount(0), now()
  if n ~= s.hidden_n or t > s.hidden_t then s.hidden, s.hidden_n, s.hidden_t = (VIEWS.hidden()), n, t + 1 end
  local _, by = rect(W.bar)
  local _, ty = rect(W.time)
  s.off = by - ty
  local found = lanes(W.time)
  if found then
    for _, l in ipairs(found) do
      local _, name = r.GetSetProjectInfo_String(0, "RULER_LANE_NAME:" .. l.i, "", false)
      l.name = name ~= "" and name or l.kind & 1 ~= 0 and "Arranger" or l.kind & 2 ~= 0 and "Marker" or "Lane " .. l.i + 1
    end
    s.lanes = found
  end
end
local function shown_as(s)
  local t = { s.key, look_rev, hot and hot.s == s and hot.id or "" }
  if s == STRIP.head then
    for _, v in ipairs({ s.auto, s.second, s.list, s.flag, s.blocks, s.hidden }) do t[#t + 1] = tostring(v) end
    for _, l in ipairs(s.lanes or {}) do t[#t + 1] = ("%d %d %d %d %s"):format(l.i, l.kind, l.y - s.off, l.h, l.name) end
  else for _, v in ipairs({ s.mute, s.solo, s.fx, s.size }) do t[#t + 1] = tostring(v) end end
  return table.concat(t, "|")
end
local function show(s)
  if not s.bmp then return end
  local want = shown_as(s)
  if want == s.shown then return end
  s.shown = want
  if s == STRIP.head then draw_head(s) else draw_foot(s) end
  for _, w in ipairs(s.on) do r.JS_Window_InvalidateRect(w.h, 0, 0, w.w, w.hh, false) end
end

-- ---------------------------------------------------------------- the mouse

local function under(s, x, y)
  for i = #(s.items or {}), 1, -1 do
    local t = s.items[i]
    if x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.h then return t end
  end
end
local down, tip_at, tip_for
local hot_on, handled, by_button = nil, 0, false      -- the window of the item under the mouse; when a click was last done, and by which of the two
local function open(f, w, t)                  -- a menu under its key (sy: the bottom, lift: how high the key is)
  local x, y = r.JS_Window_ClientToScreen(w.h, t.x - w.x, t.y + t.h)
  f(x, y, t.h)
end
local function clicks()
  local acted
  for _, s in pairs(STRIP) do
    for _, w in ipairs(s.on) do
      if not w.seen then break end
      for _, m in ipairs({ "WM_LBUTTONDOWN", "WM_LBUTTONDBLCLK", "WM_LBUTTONUP", "WM_RBUTTONUP" }) do
        local ok, _, time, _, _, x, y = r.JS_WindowMessage_Peek(w.h, m)
        if ok and time ~= 0 and time ~= w.seen[m] then
          w.seen[m] = time
          local t = under(s, x + w.x, y)
          if m == "WM_RBUTTONUP" then
            if t and t.menu then open(t.menu, w, t)
            else local sx, sy = r.JS_Window_ClientToScreen(w.h, x, y) options(sx, sy) end
            acted = true
          elseif m ~= "WM_LBUTTONUP" then down = t and t.id
          else
            if t and t.act and down == t.id and not (by_button and now() - handled < 0.5) then open(t.act, w, t) acted = true end
            down = nil
          end
          if acted then handled, by_button = now(), false return true end       -- the windows may be others now
        end
      end
    end
  end
end
-- The button of the mouse itself, for a click whose message does not reach the window: a moment later, and
-- only when clicks() has not done it
local held, press, waiting = false, nil, nil
local function button(t)
  local is = r.JS_Mouse_GetState(1) & 1 == 1
  if is and not held then press = hot and hot.act and { t = hot, w = hot_on, at = t } or nil
  elseif held and not is and press then
    if hot and hot.id == press.t.id and hot.s == press.t.s then waiting = { t = hot, w = hot_on, at = press.at, till = t + 0.15 } end
    press = nil
  end
  held = is
  if waiting and not by_button and handled >= waiting.at - 0.5 then waiting = nil end
  if waiting and t >= waiting.till then
    local c = waiting
    waiting, down = nil, nil
    if r.JS_Window_IsWindow(c.w.h) then handled, by_button = t, true open(c.t.act, c.w, c.t) return true end
  end
end
local function hover(t)
  local x, y = r.GetMousePosition()
  local found
  for _, s in pairs(STRIP) do
    for _, w in ipairs(s.on) do
      local wx, wy, ww, wh = rect(w.h)
      if wx and x >= wx and x < wx + ww and y >= wy and y < wy + wh and r.JS_Window_FromPoint(x, y) == w.h then
        local cx, cy = r.JS_Window_ScreenToClient(w.h, x, y)
        found = under(s, cx + w.x, cy)
        if found then hot_on = w end
      end
    end
  end
  if (found and found.id .. found.s.name) ~= (hot and hot.id .. hot.s.name) then
    if tip_for then r.TrackCtl_SetToolTip("", 0, 0, true) end
    hot, tip_at, tip_for = found, t + 0.6, nil
    return true
  end
  if hot and not tip_for and not pending and t > tip_at and hot.tip then
    tip_for = hot
    r.TrackCtl_SetToolTip(hot.tip, x + 14, y + 20, true)
  end
end

-- ---------------------------------------------------------------- the loop

local function quit()
  for _, s in pairs(STRIP) do let_go(s) end
  no_fonts()
  r.DeleteExtState(A.EXT, "alive", false)
end
local next_at, find_at, W = 0, 0, {}
local function gone()
  for _, s in pairs(STRIP) do for _, w in ipairs(s.on) do if not r.JS_Window_IsWindow(w.h) or not r.JS_Window_IsVisible(w.h) then return true end end end
end
local function loop()
  local t = now()
  local acted = clicks()
  if menu_answer() then acted = true end
  if hover(t) then acted = true end
  if button(t) then acted = true end
  if acted or t >= next_at then
    next_at = t + 0.2
    local head, foot = A.strip("head"), A.strip("foot")
    if not head and not foot then return end  -- atexit cleans up
    r.SetExtState(A.EXT, "alive", tostring(t), false)
    if not PAL.loaded() then                  -- another theme: REAPER's own again
      for _, s in pairs(STRIP) do s.key = nil let_go(s) end
      W = {}
    else
      load_scale(real_scale())
      if r.GetExtState(LOOK.EXT, "rev") ~= look_rev then dress() end
      if t >= find_at or gone() then W, find_at = windows(), t + 1 end
      if head and W.bar and W.time then
        local list = { W.bar }
        if W.names then
          local x, y, w = rect(W.bar)
          local nx, ny = rect(W.names)
          if math.abs(nx - x - w) < 4 and math.abs(ny - y) < 4 then list[2] = W.names end
        end
        take(STRIP.head, list)
        if STRIP.head.bmp then read_head(STRIP.head, W) show(STRIP.head) end
      elseif STRIP.head.bmp then STRIP.head.key = nil let_go(STRIP.head) end
      if foot and W.foot then
        take(STRIP.foot, { W.foot })
        read_tracks(STRIP.foot, acted and t + 9 or t)
        local w = STRIP.foot.on[1]
        local text = w and r.JS_Window_GetTitle(w.h)
        if w and text ~= w.text then w.text, STRIP.foot.shown = text, nil end        -- written over after all: drawn again
        show(STRIP.foot)
      elseif STRIP.foot.bmp then STRIP.foot.key = nil let_go(STRIP.foot) end
    end
  end
  r.defer(loop)
end
dress()
r.atexit(quit)
loop()
