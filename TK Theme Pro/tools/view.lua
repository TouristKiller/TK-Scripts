-- @noindex
-- TK Theme Pro: how the arrange view moves, after Studio Pro.
--   Autoscroll: follow the play cursor, as Turn Over (REAPER's paging), Continuous Center (REAPER's
--     continuous scrolling) or Continuous Left (done here: REAPER has no such thing).
--   Cursor Follows Edit Position: the edit cursor goes to the start of what is selected.
--   Auto Zoom: everything in view, horizontally, vertically or both, again after every change;
--     zooming by hand turns it off, as in Studio Pro.
--   Toggle Zoom / Store Zoom: two zoom states to switch between.
-- The tool bar calls V.tick() all the time.
local r = reaper
local V = { EXT = "TK Theme Pro Toolbar" }
local FOLLOW, CONTINUOUS, TIMESEL = 40036, 41817, 40276
local function cmd(id) r.Main_OnCommandEx(id, 0, 0) end
local function on(id) return r.GetToggleCommandStateEx(0, id) == 1 end
local function get(key, default) local v = r.GetExtState(V.EXT, key) return v ~= "" and v or default end
local function set(key, v) r.SetExtState(V.EXT, key, v or "", true) end
local function playing() return r.GetPlayState() & 1 == 1 end
local function arrange()
  if not r.JS_Window_FindChildByID then return nil end
  return r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
end
local function arrange_size()
  local w = arrange()
  if not w then return nil end
  local _, width, height = r.JS_Window_GetClientSize(w)
  return width, height
end

-- ---------------------------------------------------------------- Autoscroll

V.SCROLLS = { { "turn", "Turn Over" }, { "center", "Continuous Center" }, { "left", "Continuous Left" } }
function V.scroll_mode()
  local m = get("scroll")
  if m == "left" and r.JS_Window_FindChildByID then return "left" end
  if on(FOLLOW) then return on(CONTINUOUS) and "center" or "turn" end
  return m == "center" and "center" or m == "turn" and "turn" or (on(CONTINUOUS) and "center" or "turn")
end
function V.scrolling() return on(FOLLOW) or get("left") ~= nil end
local function scroll_off()
  if on(FOLLOW) then cmd(FOLLOW) end
  set("left", "")
end
local function scroll_on(m)
  if m == "left" then
    if on(FOLLOW) then cmd(FOLLOW) end
    set("left", "1")
  else
    set("left", "")
    if on(CONTINUOUS) ~= (m == "center") then cmd(CONTINUOUS) end
    if not on(FOLLOW) then cmd(FOLLOW) end
  end
end
function V.toggle_scroll()
  if V.scrolling() then scroll_off() else scroll_on(V.scroll_mode()) end
end
function V.set_scroll(m)                      -- choosing a way of scrolling turns it on
  set("scroll", m)
  scroll_on(m)
end
-- REAPER's follow turned on elsewhere: our own left scrolling makes way
local function left_tick()
  if get("left") == nil then return end
  if on(FOLLOW) then set("left", "") set("scroll", on(CONTINUOUS) and "center" or "turn") return end
  if not playing() then return end
  local pos = r.GetPlayPosition()
  local a, b = r.GetSet_ArrangeView2(0, false, 0, 0)
  local width = b - a
  local want = math.max(0, pos - width * 0.1)
  if math.abs(want - a) > width / 2000 then r.GetSet_ArrangeView2(0, true, 0, 0, want, want + width) end
end

-- ---------------------------------------------------------------- Cursor Follows Edit Position

V.FOLLOWS = { { "items", "Items: their start (or snap offset)" }, { "notes", "Notes in the MIDI editor" }, { "time", "Time selection: its start" } }
function V.cfe() return get("cfe") ~= nil end
function V.cfe_what(k) return get("cfe_" .. k, k == "time" and "1" or "1") == "1" end
local function time_follow(want)                -- REAPER's own option for the time selection
  if on(TIMESEL) ~= want then cmd(TIMESEL) end
end
local seen_sel
function V.toggle_cfe()
  local now = not V.cfe()
  seen_sel = nil
  set("cfe", now and "1" or "")
  if V.cfe_what("time") then
    if now then set("cfe_ts_was", on(TIMESEL) and "1" or "0") time_follow(true)
    else time_follow(get("cfe_ts_was") == "1") end
  end
end
function V.toggle_cfe_what(k)
  set("cfe_" .. k, V.cfe_what(k) and "0" or "1")
  if k == "time" and V.cfe() then time_follow(V.cfe_what("time")) end
end
local function selection()                   -- where what is selected starts, and something to see a change by
  local ed = V.cfe_what("notes") and r.MIDIEditor_GetActive()
  local take = ed and r.MIDIEditor_GetTake(ed)
  if take and r.ValidatePtr2(0, take, "MediaItem_Take*") then
    local i = r.MIDI_EnumSelNotes(take, -1)
    if i >= 0 then
      local _, _, _, a = r.MIDI_GetNote(take, i)
      local t = r.MIDI_GetProjTimeFromPPQPos(take, a)
      return t, tostring(take) .. " " .. a
    end
  end
  if not V.cfe_what("items") then return nil end
  local n = r.CountSelectedMediaItems(0)
  if n == 0 then return nil, "none" end
  local first, key = math.huge, { n }
  for i = 0, n - 1 do
    local it = r.GetSelectedMediaItem(0, i)
    local t = r.GetMediaItemInfo_Value(it, "D_POSITION") + r.GetMediaItemInfo_Value(it, "D_SNAPOFFSET")
    if t < first then first = t end
    if i < 4 then key[#key + 1] = tostring(it) end
  end
  key[#key + 1] = ("%.6f"):format(first)
  return first, table.concat(key, " ")
end
local function cfe_tick()
  if not V.cfe() then return end
  local t, key = selection()
  if key ~= seen_sel then
    if t and seen_sel ~= nil then r.SetEditCurPos(t, false, false) end
    seen_sel = key
  end
end

-- ---------------------------------------------------------------- Auto Zoom

V.ZOOMS = { { "v", "Vertical Auto Zoom" }, { "h", "Horizontal Auto Zoom" }, { "full", "Auto Zoom Full" } }
function V.zoom_mode() return get("zoom_mode", "full") end
function V.auto_zoom() return get("auto_zoom") ~= nil end
local done = {}                                -- what Auto Zoom set itself: { zoom, heights, change, size }
local function visible_tracks()
  local list = {}
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    if r.IsTrackVisible(tr, false) then list[#list + 1] = tr end
  end
  return list
end
local function heights()                     -- what the heights are, to see a change by hand
  local t = {}
  for _, tr in ipairs(visible_tracks()) do t[#t + 1] = math.floor(r.GetMediaTrackInfo_Value(tr, "I_TCPH")) end
  return table.concat(t, " ")
end
local function zoom_h()
  local a, b = math.huge, -math.huge
  for i = 0, r.CountMediaItems(0) - 1 do
    local it = r.GetMediaItem(0, i)
    local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
    a, b = math.min(a, p), math.max(b, p + r.GetMediaItemInfo_Value(it, "D_LENGTH"))
  end
  if r.GetSetRepeat(-1) == 1 then
    local la, lb = r.GetSet_LoopTimeRange2(0, false, true, 0, 0, false)
    if lb > la then a, b = math.min(a, la), math.max(b, lb) end
  end
  if a == math.huge then return end
  local pad = math.max(0.5, (b - a) * 0.02)
  a, b = math.max(0, a - pad), b + pad
  local x, y = r.GetSet_ArrangeView2(0, false, 0, 0)
  if math.abs(x - a) > 1e-3 or math.abs(y - b) > 1e-3 then r.GetSet_ArrangeView2(0, true, 0, 0, a, b) end
  done.zoom = r.GetHZoomLevel()
end
local function zoom_v()
  local _, height = arrange_size()
  local list = visible_tracks()
  if not height or #list == 0 then return end
  local h = math.max(24, math.floor((height - 4) / #list))
  local changed = false
  for _, tr in ipairs(list) do
    if r.GetMediaTrackInfo_Value(tr, "I_TCPH") ~= h then
      r.SetMediaTrackInfo_Value(tr, "I_HEIGHTOVERRIDE", h)
      changed = true
    end
  end
  if changed then r.TrackList_AdjustWindows(false) end
  if r.GetMediaTrackInfo_Value(list[1], "I_TCPY") ~= 0 then r.CSurf_OnScroll(0, -100000) end    -- to the top
  done.heights = heights()
end
local function zoom_now()
  local m = V.zoom_mode()
  r.PreventUIRefresh(1)
  if m ~= "v" then zoom_h() end
  if m ~= "h" then zoom_v() end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end
function V.toggle_auto_zoom()
  set("auto_zoom", V.auto_zoom() and "" or "1")
  done = {}
  if V.auto_zoom() then zoom_now() end
end
function V.set_zoom_mode(m)                   -- choosing one turns it on
  set("zoom_mode", m)
  set("auto_zoom", "1")
  done = {}
  zoom_now()
end
local function by_hand(m)                     -- zoomed since Auto Zoom did: by hand
  if m ~= "v" and done.zoom and math.abs(r.GetHZoomLevel() - done.zoom) > done.zoom * 1e-3 then return true end
  if m ~= "h" and done.heights and heights() ~= done.heights then return true end
end
local function zoom_tick(change)
  if not V.auto_zoom() then return end
  local w, h = arrange_size()
  local size = tostring(w) .. "x" .. tostring(h)
  change = change .. " " .. r.CountTracks(0) .. " " .. r.CountMediaItems(0)    -- also what a script adds without undo
  if change == done.change and size == done.size then
    if done.settle then                       -- REAPER has drawn what Auto Zoom set: that is what it looks like now
      done.settle, done.zoom, done.heights = nil, r.GetHZoomLevel(), heights()
    elseif by_hand(V.zoom_mode()) then set("auto_zoom", "") done = {} end
    return
  end
  -- something changed: tracks added, items moved... (a new track's height is not by hand)
  done.change, done.size, done.settle = change, size, true
  zoom_now()
end

-- ---------------------------------------------------------------- Toggle Zoom / Store Zoom (Studio Pro's Z and Shift+Z)

local function zoom_state()
  local a, b = r.GetSet_ArrangeView2(0, false, 0, 0)
  local t = { ("%.9f %.9f"):format(a, b) }
  for _, tr in ipairs(visible_tracks()) do
    t[#t + 1] = r.GetTrackGUID(tr) .. "=" .. math.floor(r.GetMediaTrackInfo_Value(tr, "I_TCPH"))
  end
  return table.concat(t, ";")
end
local function apply(state)
  local a, b = state:match("^(%S+) ([^;]+)")
  if not a then return end
  r.PreventUIRefresh(1)
  for guid, h in state:gmatch("({[^}]+})=(%d+)") do
    local tr = r.BR_GetMediaTrackByGUID and r.BR_GetMediaTrackByGUID(0, guid)
    if not tr then
      for i = 0, r.CountTracks(0) - 1 do
        if r.GetTrackGUID(r.GetTrack(0, i)) == guid then tr = r.GetTrack(0, i) break end
      end
    end
    if tr then r.SetMediaTrackInfo_Value(tr, "I_HEIGHTOVERRIDE", tonumber(h)) end
  end
  r.TrackList_AdjustWindows(false)
  r.GetSet_ArrangeView2(0, true, 0, 0, tonumber(a), tonumber(b))
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end
function V.store_zoom() r.SetProjExtState(0, "TK Theme Pro", "zoom", zoom_state()) end
function V.toggle_zoom()
  local _, stored = r.GetProjExtState(0, "TK Theme Pro", "zoom")
  local now = zoom_state()
  r.SetProjExtState(0, "TK Theme Pro", "zoom", now)
  if stored ~= "" then apply(stored) end
end

-- ---------------------------------------------------------------- all the time

local next_at = 0
function V.tick()
  left_tick()
  local t = r.time_precise()
  if t < next_at then return end
  next_at = t + 0.1
  local change = r.GetProjectStateChangeCount(0)
  cfe_tick()
  zoom_tick(change)
end
return V
