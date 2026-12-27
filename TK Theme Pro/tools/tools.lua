-- @noindex
-- The tools of TK Theme Pro's tool bar. Two things of REAPER's own carry them, so that nobody's
-- mouse modifiers have to be changed:
--   an armed action (TK_Theme_Pro_Tool_Click.lua), which REAPER runs on every click
--   one of the override sets of the arrange view (Mouse modifiers: Set override A, B, D). The range
--   uses A (items) or B (an area); D does nothing on a drag, so with D the tool bar does the drag
--   itself (T.tick): erase or mute what the mouse goes over, draw an item, select time, listen.
--   Bend has none: stretch markers stay draggable.
-- What is on is always asked from REAPER, so Esc (it disarms) or another script can't confuse it.
local r = reaper
local T = { EXT = "TK Theme Pro Toolbar" }
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local CLICK = "TK_Theme_Pro_Tool_Click.lua"
T.NAMES = { "Arrow", "Range", "Split", "Eraser", "Pencil", "Mute", "Bend", "Listen" }
local OV = { A = { 42615, 42616 }, B = { 42617, 42618 }, D = { 42632, 42633 } }    -- set, toggle (for its state)
local RANGE_OV = { area = "B", items = "A", time = "D" }
local USES = { Split = "D", Eraser = "D", Pencil = "D", Mute = "D", Listen = "D" }
local ARMED = { Split = true, Eraser = true, Pencil = true, Mute = true, Bend = true }      -- Listen: only the drag
local CLEAR = 42621

local function cmd(id) r.Main_OnCommandEx(id, 0, 0) end
function T.get(key, default)
  local v = r.GetExtState(T.EXT, key)
  return v ~= "" and v or default
end
function T.set(key, v) r.SetExtState(T.EXT, key, v, true) end

-- ReaAssist (mbriggs, via ReaPack), an AI help for REAPER: its action, if it is installed; 0 if not
local assist
function T.reaassist()
  if assist and (assist == 0 or r.ReverseNamedCommandLookup(assist)) then return assist end
  assist = 0
  local f = io.open(r.GetResourcePath() .. "/reaper-kb.ini")
  if not f then return 0 end
  for line in f:lines() do
    local name = line:match('^SCR %d+ %d+ (%S+) ".-" "?[^"]-[/\\]?ReaAssist%.lua"?%s*$')
    if name then
      local id = r.NamedCommandLookup("_" .. name)
      if id ~= 0 then assist = id break end
    end
  end
  f:close()
  return assist
end

-- ---------------------------------------------------------------- three keys of the transport
-- The i key, the channel key and the folder key can open another script than REAPER's own window, chosen in the
-- settings: the theme parameter (proInfoBy / proChanBy / proMediaBy) says which, 0 = REAPER's own. Per choice:
-- name, and REAPER's action or the script's file name and where it usually is (under Scripts/).
T.KEYS = {
  Info = { param = "proInfoBy",
    { "Project settings", 40021 },
    { "TK Theme Bit Inspector", "TK_Theme_Bit_Inspector.lua", "TK Scripts/TK Theme Bit/TK_Theme_Bit_Inspector.lua" } },
  Chan = { param = "proChanBy",
    { "FX chain", 40291 },
    { "Channel Overview (Bit)", "TK_Theme_Bit_Devices_Panel.lua", "TK Scripts/TK Theme Bit/TK_Theme_Bit_Devices_Panel.lua" } },
  Media = { param = "proMediaBy",
    { "Media Explorer", 50124 },
    { "TK Media Browser", "TK_MEDIA_BROWSER(SA).lua", "TK Scripts/Media/TK_MEDIA_BROWSER(SA).lua", title = "TK Media Browser" },
    { "TK Workbench", "TK_Workbench.lua", "TK Scripts/TK Workbench/TK_Workbench.lua" } },
}
local found, where = {}, {}
-- its action in REAPER's action list, wherever ReaPack put it. REAPER keeps the action of a script that was
-- deleted by hand: then it is not there
local function in_list(file)
  local id, w = found[file], where[file]
  local now = r.time_precise()
  if w and now - w.t > 2 then w.t, w.ok = now, r.file_exists(w.path) end
  if w and not w.ok then return 0 end
  if id and (id == 0 or r.ReverseNamedCommandLookup(id)) then return id end
  id = 0
  local f = io.open(r.GetResourcePath() .. "/reaper-kb.ini")
  if f then
    for line in f:lines() do
      local name, path = line:match('^SCR %d+ 0 (%S+) ".-" (.+)$')
      path = path and path:gsub('^"', ""):gsub('"%s*$', "")
      if name and (path:match("[^/\\]+$") or ""):lower() == file:lower() then
        if not path:match("^[/\\]") and not path:match("^%a:") then path = r.GetResourcePath() .. "/Scripts/" .. path end
        local n = r.NamedCommandLookup("_" .. name)
        if n ~= 0 and r.file_exists(path) then
          id, where[file] = n, { path = path, t = now, ok = true }
          break
        end
      end
    end
    f:close()
  end
  found[file] = id
  return id
end
local function on_disk(c) local f = io.open(r.GetResourcePath() .. "/Scripts/" .. c[3]) if f then f:close() return true end end
-- the action of a choice; 0 when it is not there. add: a script on disk that is not in the action
-- list yet goes in it
function T.choice_id(c, add)
  if type(c[2]) == "number" then return c[2] end
  local id = in_list(c[2])
  if id == 0 and add and on_disk(c) then
    id = r.AddRemoveReaScript(true, 0, r.GetResourcePath() .. "/Scripts/" .. c[3], true)
    found[c[2]] = id
  end
  return id
end
-- is it open? Its toggle state, or (for a script that does not keep one) its window
function T.choice_on(c)
  local id = T.choice_id(c)
  if id ~= 0 and r.GetToggleCommandStateEx(0, id) == 1 then return true end
  return c.title ~= nil and r.JS_Window_Find ~= nil and r.JS_Window_Find(c.title, true) ~= nil
end
function T.available(c) return type(c[2]) == "number" or in_list(c[2]) ~= 0 or on_disk(c) == true end
local function param(name)
  for i = 0, 300 do
    local n, _, value = r.ThemeLayout_GetParameter(i)
    if not n then return nil end
    if n == name then return i, value end
  end
end
function T.key_by(key)                        -- the chosen one, 1 = REAPER's own
  local _, v = param(T.KEYS[key].param)
  return math.floor(v or 0) + 1
end
local function key_by(key, n)                 -- also puts the script that passes the key on in the action list
  local i = param(T.KEYS[key].param)
  if not i then return false end
  if n > 1 then
    r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_" .. key .. ".lua", true)
    T.choice_id(T.KEYS[key][n], true)
  end
  r.ThemeLayout_SetParameter(i, n - 1, true)
  r.ThemeLayout_RefreshAll()
  return true
end
-- The i key opens Bit's Inspector and the channel key the Channel Overview by themselves as soon as TK Theme
-- Bit is there, until the user chose something for that key in the settings. TK_Theme_Pro_State.lua asks
-- this now and then
local AUTO = { Info = 2, Chan = 2 }             -- (which of the key's choices)
function T.set_key_by(key, n)                 -- the user's choice
  if AUTO[key] then T.set(key:lower() .. "_chosen", "1") end
  return key_by(key, n)
end
function T.keys_auto()
  for key, n in pairs(AUTO) do
    if T.get(key:lower() .. "_chosen") ~= "1" then
      local i, v = param(T.KEYS[key].param)
      if i and v == 0 and T.available(T.KEYS[key][n]) then key_by(key, n) end
    end
  end
end
function T.keys_reset() for key in pairs(AUTO) do T.set(key:lower() .. "_chosen", "") end end
-- Studio Pro's layout for REAPER's windows (TK_Theme_Pro_Layout.lua), and back to the user's own
local LAYOUT = "TK Theme Pro Layout"
function T.layout(back)
  local id = r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Layout" .. (back and "_Back" or "") .. ".lua", true)
  if id ~= 0 then r.Main_OnCommand(id, 0) end
end
function T.layout_kept()                       -- there is a layout to go back to
  local s = r.GetExtState(LAYOUT, "before")
  return s:find("d_mix=", 1, true) ~= nil and s:find("pos_mix=", 1, true) ~= nil
end
function T.press_key(key)
  local k = T.KEYS[key]
  local id = T.choice_id(k[T.key_by(key)] or k[1], true)
  r.Main_OnCommand(id ~= 0 and id or k[1][2], 0)
end

-- the actions in REAPER's action list: one for each tool, to put on a key, and the click itself
local function script_id(file, key)
  local name = T.get(key)
  local id = name and r.NamedCommandLookup(name) or 0
  if id == 0 then
    id = r.AddRemoveReaScript(true, 0, HERE .. file, true)
    if id ~= 0 then T.set(key, "_" .. r.ReverseNamedCommandLookup(id)) end
  end
  return id
end
local function click_id() return script_id(CLICK, "click") end
function T.menu_id() return script_id("TK_Theme_Pro_Menu.lua", "menu_script") end     -- the menus of the bar
function T.panel_id() return script_id("TK_Theme_Pro_Quantize.lua", "panel") end          -- the Quantize panel
function T.scratch_id() return script_id("TK_Theme_Pro_Scratch.lua", "scratch") end        -- the Scratch Pad
function T.start_id() return script_id("TK_Theme_Pro_Start.lua", "start") end              -- Start
local EXTRA = { "Quantize", "Quantize_Now", "Quantize_50", "Restore_Timing",       -- the panel, and Studio Pro's Q, Alt+Q, Shift+Q
  "Toggle_Zoom", "Store_Zoom", "Scratch", "Start",                                             -- Z, Shift+Z, the Scratch Pad
  "Info", "Chan", "Media",                                                                     -- three keys of the transport
  "Layout", "Layout_Back" }                                                                    -- Studio Pro's layout, and back
function T.register()
  if T.get("actions") == HERE .. "|8" then return end
  for _, n in ipairs(T.NAMES) do r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Tool_" .. n .. ".lua", false) end
  for _, n in ipairs(EXTRA) do r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_" .. n .. ".lua", false) end
  T.set("click", "")
  T.set("panel", "")
  T.set("scratch", "")
  T.set("start", "")
  if click_id() ~= 0 then T.set("actions", HERE .. "|8") end
end

local function ours()                        -- the override set this bar put on, if it is still on
  local ov = r.GetExtState(T.EXT, "ov")
  return OV[ov] and r.GetToggleCommandStateEx(0, OV[ov][2]) == 1 and ov or nil
end
function T.current()
  local tool = T.get("tool", "Split")
  local armed, section = r.GetArmedCommand()
  if armed ~= 0 and section == "" and armed == click_id() then return tool end
  local ov = ours()
  if not ov then return "Arrow" end
  if tool == "Range" or tool == "Listen" then return tool end
  cmd(CLEAR)                                  -- Esc took the armed action away: its override goes too
  r.DeleteExtState(T.EXT, "ov", false)
  return "Arrow"
end

-- the tool that is on already: back to the arrow
function T.pick(name)
  local now = T.current()
  if now ~= "Arrow" then
    if (r.GetArmedCommand()) == click_id() then r.ArmCommand(0, "") end
    if ours() then cmd(CLEAR) end
    r.DeleteExtState(T.EXT, "ov", false)
  end
  if name == now or name == "Arrow" then return end
  r.SetExtState(T.EXT, "tool", name, false)
  local ov = name == "Range" and (RANGE_OV[T.get("range", "area")] or "B") or USES[name]
  if ov then
    cmd(OV[ov][1])
    r.SetExtState(T.EXT, "ov", ov, false)
  end
  if ARMED[name] then
    local id = click_id()
    if id ~= 0 then r.ArmCommand(id, "") end
  end
end

-- where the mouse is: the arrange view, and the time under a screen x
local arrange
local function arrange_view()
  if not (arrange and r.ValidatePtr(arrange, "HWND*")) then arrange = r.JS_Window_FindChildByID and r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000) end
  return arrange
end
function T.over_arrange(x, y)
  local av = r.JS_Window_FromPoint and arrange_view()
  return av ~= nil and r.JS_Window_FromPoint(x, y) == av
end
function T.time_at(x)
  local av = r.JS_Window_ClientToScreen and arrange_view()
  if not av then return (r.GetSet_ArrangeView2(0, false, x, x + 1)) end
  local left = r.JS_Window_ClientToScreen(av, 0, 0)
  return (r.GetSet_ArrangeView2(0, false, 0, 0)) + (x - left) / r.GetHZoomLevel()
end

-- the alternative tool: the one the arrow becomes while Ctrl is held (Studio Pro's), or nil
function T.alt()
  local a = T.get("alt", "Range")
  return a ~= "none" and a or nil
end
function T.next_alt()                         -- the arrow's key again, while the arrow is on: the next one
  local now, list, i = T.get("alt", "Range"), {}, 0
  for _, n in ipairs(T.NAMES) do if n ~= "Arrow" then list[#list + 1] = n end end
  for k, n in ipairs(list) do if n == now then i = k end end
  T.set("alt", list[i % #list + 1])
end

-- ---------------------------------------------------------------- link: arrow and range together

-- As in Studio Pro: with the arrow, dragging in the top half of an item selects a range (razor
-- edit), in the bottom half it moves the item as always. REAPER's own contexts carry it, "Media
-- item left drag" and "Media item bottom half left drag", without modifier keys. What was there is
-- kept, and put back when the link goes off or the tool bar closes.
local TOP, LOW, RAZOR = "MM_CTX_ITEM", "MM_CTX_ITEMLOWER", "Select razor edit area"
local function bottom_back(top, low)          -- -1: it follows the top half again
  if r.GetMouseModifier(LOW, 0) == top then r.SetMouseModifier(LOW, 0, low == top and "-1" or low) end
end
function T.linked()
  local was = T.get("link_was")
  if not was then return false end
  if r.GetMouseModifier(TOP, 0) == T.get("link_as") then return true end
  bottom_back(was:match("^(.-)\t(.*)$"))     -- the top half was changed in the preferences: theirs
  T.set("link_was", "")
  return false
end
function T.link(on)
  if on == T.linked() then return end
  if on then
    local top, low = r.GetMouseModifier(TOP, 0), r.GetMouseModifier(LOW, 0)
    T.set("link_was", top .. "\t" .. low)
    r.SetMouseModifier(LOW, 0, top)           -- the bottom half: the arrow as it was
    r.SetMouseModifier(TOP, 0, RAZOR)
    T.set("link_as", r.GetMouseModifier(TOP, 0))
  else
    local top, low = T.get("link_was"):match("^(.-)\t(.*)$")
    r.SetMouseModifier(TOP, 0, top)
    bottom_back(top, low)
    T.set("link_was", "")
  end
end

-- ---------------------------------------------------------------- what a click does

local function locked(item) return r.GetMediaItemInfo_Value(item, "C_LOCK") % 2 == 1 end
-- the clicked item, with its group when grouping is on
local function with_group(item)
  local list, g = { item }, r.GetMediaItemInfo_Value(item, "I_GROUPID")
  if g == 0 or r.GetToggleCommandStateEx(0, 1156) ~= 1 then return list end
  for i = 0, r.CountMediaItems(0) - 1 do
    local it = r.GetMediaItem(0, i)
    if it ~= item and r.GetMediaItemInfo_Value(it, "I_GROUPID") == g then list[#list + 1] = it end
  end
  return list
end
local function select_only(list)
  r.SelectAllMediaItems(0, false)
  for _, it in ipairs(list) do r.SetMediaItemSelected(it, true) end
end
-- as in Studio Pro: a click on one of the selected items works on all of them
local function clicked(item)
  if not r.IsMediaItemSelected(item) then return with_group(item) end
  local list = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do list[#list + 1] = r.GetSelectedMediaItem(0, i) end
  return list
end

-- the new item: whole bars, or one step of the grid; never over its neighbours
local function pencil(track, t)
  local length, a, b = T.get("pencil", "1")
  if length == "grid" then
    local qn = r.TimeMap2_timeToQN(0, t)
    a, b = T.grid_around(qn)
    a, b = r.TimeMap2_QNToTime(0, a), r.TimeMap2_QNToTime(0, b)
  else
    local _, bar = r.TimeMap2_timeToBeats(0, t)
    a = r.TimeMap_GetMeasureInfo(0, bar)
    b = r.TimeMap_GetMeasureInfo(0, bar + (tonumber(length) or 1))
  end
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local it = r.GetTrackMediaItem(track, i)
    local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
    local e = p + r.GetMediaItemInfo_Value(it, "D_LENGTH")
    if p <= t and e > t then return false end
    if e <= t then a = math.max(a, e) else b = math.min(b, p) end
  end
  if b - a < 0.001 then return false end
  local item = r.CreateNewMIDIItemInProj(track, a, b, false)
  if item then select_only({ item }) end
  return item ~= nil
end

function T.click()
  if r.GetExtState(T.EXT, "dragged") ~= "" then              -- the tool bar did a drag: REAPER still calls this at mouse-up
    r.DeleteExtState(T.EXT, "dragged", false)
    return r.defer(function() end)
  end
  local tool = T.get("tool", "Split")
  local x, y = r.GetMousePosition()
  local item = r.GetItemFromPoint(x, y, true)
  local t = T.time_at(x)
  local name, done
  if tool ~= "Pencil" and not item then return r.defer(function() end) end      -- no undo point
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  if tool == "Split" then
    name, done = "Split item", r.CountMediaItems(0)
    cmd(42575)                                -- at the mouse, with grouping and snap
    done = r.CountMediaItems(0) ~= done
  elseif tool == "Eraser" then
    local n = r.CountMediaItems(0)
    select_only(clicked(item))
    cmd(40006)                                -- REAPER's own: ripple editing and locks count
    name, done = "Erase item", r.CountMediaItems(0) ~= n
  elseif tool == "Mute" then
    local to = r.GetMediaItemInfo_Value(item, "B_MUTE") == 1 and 0 or 1
    for _, it in ipairs(clicked(item)) do
      if not locked(it) then
        r.SetMediaItemInfo_Value(it, "B_MUTE", to)
        done = true
      end
    end
    name = to == 1 and "Mute item" or "Unmute item"
  elseif tool == "Bend" then
    local take = r.GetActiveTake(item)
    if take and not r.TakeIsMIDI(take) then
      local n = r.GetTakeNumStretchMarkers(take)
      select_only({ item })
      cmd(41848)                              -- at the mouse
      name, done = "Add stretch marker", r.GetTakeNumStretchMarkers(take) ~= n
    end
  elseif tool == "Pencil" and not item then
    local track, info = r.GetTrackFromPoint(x, y)
    if track and info == 0 then name, done = "New MIDI item", pencil(track, t) end
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, name and "Tool: " .. name or "", done and -1 or 0)
  if not done then r.defer(function() end) end
end

-- ---------------------------------------------------------------- dragging with a tool

-- The tool bar calls T.tick on every round of its loop. With override D REAPER does nothing on a
-- drag, so this does what the tool does in Studio Pro; at mouse-up REAPER still runs the armed
-- click, which "dragged" tells to stay out.
local press, was_down
local function snapped(t, up)                 -- to the grid when snap is on
  if r.GetToggleCommandStateEx(0, 1157) ~= 1 then return t end
  local a, b = T.grid_around(r.TimeMap2_timeToQN(0, t))
  return r.TimeMap2_QNToTime(0, up and b or a)
end
local function touched(p, x, y, act)          -- every item between the last place and this one
  local n = math.max(1, math.floor((math.abs(x - p.lx) + math.abs(y - p.ly)) / 3))
  for i = 1, n do
    local item = r.GetItemFromPoint(math.floor(p.lx + (x - p.lx) * i / n + 0.5), math.floor(p.ly + (y - p.ly) * i / n + 0.5), true)
    if item and not p.seen[item] and r.ValidatePtr2(0, item, "MediaItem*") then
      for _, it in ipairs(with_group(item)) do
        if not p.seen[it] and not locked(it) then
          p.seen[it] = true
          act(it)
          p.done = true
        end
      end
    end
  end
  p.lx, p.ly = x, y
end
local function free_room(track, a, b, at)     -- a..b, made smaller where other items are
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local it = r.GetTrackMediaItem(track, i)
    local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
    local e = p + r.GetMediaItemInfo_Value(it, "D_LENGTH")
    if e <= at + 1e-9 then a = math.max(a, e) elseif p >= at - 1e-9 then b = math.min(b, p) end
  end
  return a, b
end

local STEP = {
  Eraser = function(p, x, y) touched(p, x, y, function(it) r.DeleteTrackMediaItem(r.GetMediaItem_Track(it), it) end) end,
  Mute = function(p, x, y)
    touched(p, x, y, function(it)
      if p.to == nil then p.to = r.GetMediaItemInfo_Value(it, "B_MUTE") == 1 and 0 or 1 end      -- the first one decides
      r.SetMediaItemInfo_Value(it, "B_MUTE", p.to)
    end)
  end,
  Pencil = function(p, x)                     -- an empty MIDI item as long as the drag
    if p.item0 or not p.track or p.lane ~= 0 then return end
    local t = T.time_at(x)
    local a, b = snapped(math.min(p.t, t)), snapped(math.max(p.t, t), true)
    if b - a < 0.001 then return end
    a, b = free_room(p.track, a, b, p.t)
    if b - a < 0.001 then return end
    if not p.new then
      p.new = r.CreateNewMIDIItemInProj(p.track, a, b, false)
      if p.new then select_only({ p.new }) p.done = true end
    elseif r.ValidatePtr2(0, p.new, "MediaItem*") then
      r.MIDI_SetItemExtents(p.new, r.TimeMap2_timeToQN(0, a), r.TimeMap2_timeToQN(0, b))
    end
  end,
  Range = function(p, x)                      -- "dragging selects time"
    local t = T.time_at(x)
    r.GetSet_LoopTimeRange2(0, true, false, snapped(math.min(p.t, t)), snapped(math.max(p.t, t), true), false)
  end,
}
local NAME = { Eraser = "Tool: Erase items", Mute = "Tool: Mute items", Pencil = "Tool: New MIDI item" }

-- Listen: as long as the mouse is held, the track alone, from there
local function listen(p)
  if not p.track then return end
  p.solo = {}
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    p.solo[tr] = r.GetMediaTrackInfo_Value(tr, "I_SOLO")
    r.SetMediaTrackInfo_Value(tr, "I_SOLO", tr == p.track and 2 or 0)
  end
  r.SetEditCurPos2(0, p.t, false, false)
  cmd(1007)
end
local function stop_listening(p)
  cmd(1016)
  for tr, v in pairs(p.solo) do
    if r.ValidatePtr2(0, tr, "MediaTrack*") then r.SetMediaTrackInfo_Value(tr, "I_SOLO", v) end
  end
end

function T.tick()
  if not r.JS_Mouse_GetState then return end
  local down = r.JS_Mouse_GetState(1) & 1 ~= 0
  local x, y = r.GetMousePosition()
  if not press then
    local fresh = down and not was_down
    was_down = down
    if not fresh then return end
    local tool = T.current()
    if not USES[tool] and not (tool == "Range" and T.get("range", "area") == "time") then return end    -- the ones with D
    if not T.over_arrange(x, y) then return end
    local track, lane = r.GetTrackFromPoint(x, y)
    press = { tool = tool, x = x, y = y, lx = x, ly = y, t = T.time_at(x), track = track, lane = lane, item0 = r.GetItemFromPoint(x, y, true), seen = {} }
    r.DeleteExtState(T.EXT, "dragged", false)
    if tool == "Listen" then listen(press) end
    return
  end
  local p = press
  if not p.moved and math.abs(x - p.x) + math.abs(y - p.y) > 3 then
    p.moved = true
    if ARMED[p.tool] then r.SetExtState(T.EXT, "dragged", "1", false) end
    if p.tool == "Eraser" or p.tool == "Mute" then p.lx, p.ly = p.x, p.y end
  end
  if p.moved and STEP[p.tool] then
    r.PreventUIRefresh(1)
    STEP[p.tool](p, x, y)
    r.PreventUIRefresh(-1)
    r.UpdateArrange()
  end
  if not down then
    if p.tool == "Listen" and p.solo then stop_listening(p) end
    if p.done and NAME[p.tool] then r.Undo_OnStateChange2(0, NAME[p.tool]) end
    press, was_down = nil, false
  end
end

-- ---------------------------------------------------------------- the grid, and quantize

-- the grid lines (in quarter notes) around a place. They start again at every bar; swing moves
-- every other one. g: another grid than the project's ({ div, swing, amount }).
function T.grid_around(qn, g)
  local _, div, swing, amount = r.GetSetProjectGrid(0, false)
  if g then div, swing, amount = g.div, g.swing, g.amount
  elseif r.GetToggleCommandStateEx(0, 41885) == 1 then      -- frames
    local fps = r.TimeMap_curFrameRate(0)
    local n = math.floor(r.TimeMap2_QNToTime(0, qn) * fps + 1e-6)
    return r.TimeMap2_timeToQN(0, n / fps), r.TimeMap2_timeToQN(0, (n + 1) / fps)
  end
  local bar, from, to = r.TimeMap_QNToMeasures(0, qn)
  if swing == 3 or not g and r.GetToggleCommandStateEx(0, 40725) == 1 then return from, to end      -- the grid is the bar itself
  div = div or 0.25
  if div >= 1 then                            -- whole bars, whatever their length
    local n = math.floor(div + 0.5)
    local first = (bar - 1) // n * n
    return (select(2, r.TimeMap_GetMeasureInfo(0, first))), (select(2, r.TimeMap_GetMeasureInfo(0, first + n)))
  end
  local step = div * 4
  local function line(i)
    local at = from + i * step
    if at > to - 1e-6 then return to end
    return math.min(to, at + (swing == 1 and i % 2 == 1 and amount * step / 2 or 0))
  end
  local i = math.floor((qn - from) / step)
  if line(i) > qn + 1e-9 then i = i - 1 end
  if line(i + 1) <= qn + 1e-9 then i = i + 1 end
  return line(i), line(i + 1)
end

function T.notes()                            -- the take in the MIDI editor, when notes are selected in it
  local ed = r.MIDIEditor_GetActive()
  local take = ed and r.MIDIEditor_GetTake(ed)
  if take and r.ValidatePtr2(0, take, "MediaItem_Take*") and r.MIDI_EnumSelNotes(take, -1) >= 0 then return take end
end

-- ---------------------------------------------------------------- quantize, as Studio Pro's Quantize panel
-- Start: how far starts go to the grid; End: the same for the ends of notes; Range: only what is
-- within that part of the way to the grid moves; Velocity: soft notes move less. In percent.
T.QSET = { "start", "end", "range", "velocity" }
local QDEF = { start = 100, ["end"] = 0, range = 100, velocity = 0 }
function T.qset()
  local s, i = {}, 0
  for n in (T.get("qset", "") .. " "):gmatch("(%-?[%d%.]+)%s") do
    i = i + 1
    if T.QSET[i] then s[T.QSET[i]] = math.max(0, math.min(100, tonumber(n) or 0)) end
  end
  for k, v in pairs(QDEF) do s[k] = s[k] or v end
  return s
end
function T.set_qset(s)
  local t = {}
  for i, k in ipairs(T.QSET) do t[i] = ("%g"):format(math.floor((s[k] or QDEF[k]) + 0.5)) end
  T.set("qset", table.concat(t, " "))
end

-- where a time goes: nil when it is outside the Range
local function target(qn, g, strength, range)
  local a, b = T.grid_around(qn, g)
  local to = qn - a <= b - qn and a or b
  if math.abs(to - qn) > (b - a) / 2 * range + 1e-9 then return nil end
  return qn + (to - qn) * strength
end

-- what the notes and items were before they were quantized, so that Restore Timing can put them back
local KEY = "P_EXT:TKPro_q"
local function key(p, c, a, b) return ("%d:%d:%d:%d"):format(p, c, math.floor(a + 0.5), math.floor(b + 0.5)) end
local function memory(take)
  local m = {}
  local _, text = r.GetSetMediaItemTakeInfo_String(take, KEY, "", false)
  for p, c, s, e, os, oe in text:gmatch("(%d+) (%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+)") do
    m[p .. ":" .. c .. ":" .. s .. ":" .. e] = { tonumber(os), tonumber(oe) }
  end
  return m
end
local function remember(take, m)
  local t = {}
  for k, o in pairs(m) do t[#t + 1] = ("%s %d %d"):format(k:gsub(":", " "), math.floor(o[1] + 0.5), math.floor(o[2] + 0.5)) end
  r.GetSetMediaItemTakeInfo_String(take, KEY, table.concat(t, "\n"), true)
end
local function each_note(take, all, fn)       -- all: every note, else the selected ones
  local i = all and 0 or r.MIDI_EnumSelNotes(take, -1)
  local _, n = r.MIDI_CountEvts(take)
  while i >= 0 and i < n do
    fn(i)
    i = all and i + 1 or r.MIDI_EnumSelNotes(take, i)
    if all and i >= n then break end
  end
end
local function quantize_notes(take, all, s, g, strength)
  local m = memory(take)
  r.MIDI_DisableSort(take)
  each_note(take, all, function(i)
    local _, _, _, a, b, chan, pitch, vel = r.MIDI_GetNote(take, i)
    local k = strength * (1 - s.velocity / 100 + s.velocity / 100 * vel / 127)
    local qa = r.MIDI_GetProjQNFromPPQPos(take, a)
    local to_a = target(qa, g, k, s.range / 100)
    local na = to_a and math.floor(r.MIDI_GetPPQPosFromProjQN(take, to_a) + 0.5) or a
    local nb = b + na - a
    if s["end"] > 0 then
      local to_b = target(r.MIDI_GetProjQNFromPPQPos(take, b), g, s["end"] / 100, s.range / 100)
      if to_b then nb = math.floor(r.MIDI_GetPPQPosFromProjQN(take, to_b) + 0.5) end
      if nb <= na then nb = b + na - a end
    end
    if na ~= a or nb ~= b then
      local was = m[key(pitch, chan, a, b)]
      m[key(pitch, chan, a, b)] = nil
      m[key(pitch, chan, na, nb)] = was or { a, b }
      r.MIDI_SetNote(take, i, nil, nil, na, nb, nil, nil, nil, true)
    end
  end)
  r.MIDI_Sort(take)
  remember(take, m)
end
local function restore_notes(take, all)
  local m, done = memory(take), false
  r.MIDI_DisableSort(take)
  each_note(take, all, function(i)
    local _, _, _, a, b, chan, pitch = r.MIDI_GetNote(take, i)
    local k = key(pitch, chan, a, b)
    if m[k] then
      r.MIDI_SetNote(take, i, nil, nil, m[k][1], m[k][2], nil, nil, nil, true)
      m[k], done = nil, true
    end
  end)
  r.MIDI_Sort(take)
  remember(take, m)
  return done
end
local function midi(item)
  local take = r.GetActiveTake(item)
  return take and r.TakeIsMIDI(take) and take or nil
end
local function touched(take)
  local item = r.GetMediaItemTake_Item(take)
  r.UpdateItemInProject(item)
  r.MarkTrackItemsDirty(r.GetMediaItemTrack(item), item)
end

-- Studio Pro's [Q]: the notes selected in the MIDI editor; else the selected items: a MIDI item
-- with all its notes (a Part), an audio item as a whole. strength: 0 to 1, or the panel's Start;
-- g: the note value, or the Quantize value
function T.quantize(strength, g)
  local s = T.qset()
  strength = strength or s.start / 100
  g = g or dofile(HERE .. "grid.lua").value()
  local take = T.notes()
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  if take then
    quantize_notes(take, false, s, g, strength)
    touched(take)
  else
    for i = 0, r.CountSelectedMediaItems(0) - 1 do
      local it = r.GetSelectedMediaItem(0, i)
      local tk = midi(it)
      if locked(it) then
      elseif tk then quantize_notes(tk, true, s, g, strength) touched(tk)
      else
        local pos = r.GetMediaItemInfo_Value(it, "D_POSITION")
        local at = pos + r.GetMediaItemInfo_Value(it, "D_SNAPOFFSET")
        local to = target(r.TimeMap2_timeToQN(0, at), g, strength, s.range / 100)
        if to then
          local _, was = r.GetSetMediaItemInfo_String(it, KEY, "", false)
          if was == "" then r.GetSetMediaItemInfo_String(it, KEY, ("%.12f"):format(pos), true) end
          r.SetMediaItemInfo_Value(it, "D_POSITION", math.max(0, pos + r.TimeMap2_QNToTime(0, to) - at))
        end
      end
    end
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, "Quantize", 4)
end

-- Studio Pro's Restore Timing [Shift+Q]: back to where they were before they were quantized
function T.restore()
  local take = T.notes()
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  if take then restore_notes(take, false) touched(take)
  else
    for i = 0, r.CountSelectedMediaItems(0) - 1 do
      local it = r.GetSelectedMediaItem(0, i)
      local tk = midi(it)
      if tk then restore_notes(tk, true) touched(tk)
      else
        local _, was = r.GetSetMediaItemInfo_String(it, KEY, "", false)
        if was ~= "" and not locked(it) then
          r.SetMediaItemInfo_Value(it, "D_POSITION", tonumber(was) or r.GetMediaItemInfo_Value(it, "D_POSITION"))
          r.GetSetMediaItemInfo_String(it, KEY, "", true)
        end
      end
    end
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, "Restore timing", 4)
end

return T
