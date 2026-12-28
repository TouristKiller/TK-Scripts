-- @noindex
-- TK Actions: keeps one FX window open, your channel strip for example, and shows the one of the track
-- you touch. Run it again to stop. The first time it asks for the FX; TK_FX_Follow_Track_Settings changes it.

local r = reaper
local settings = dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKFollowTrack.lua")
local MARGIN, STEP, WAIT = 12, 32, 0.05

local set = settings.read()
if not set.names then
  if not settings.ask() then return end
  set = settings.read()
end

local _, _, section, command = r.get_action_context()
if r.set_action_options then
  r.set_action_options(1 | 4) -- run again = stop; button on
else
  r.SetToggleCommandState(section, command, 1)
  r.RefreshToolbar2(section, command)
end

local current, opened = nil, {} -- the track and the GUIDs of the FX shown for it
local message_shown, focus_window, next_time, next_read = false, false, 0, 0

local function focus_main()
  if r.JS_Window_SetFocus then r.JS_Window_SetFocus(r.GetMainHwnd()) end
end

local function matches(name)
  name = name:lower()
  for _, part in ipairs(set.names) do
    if name:find(part:lower(), 1, true) then return true end
  end
  return false
end

local function find_fx(track)
  local list = {}
  for i = 0, r.TrackFX_GetCount(track) - 1 do
    local ok, name = r.TrackFX_GetFXName(track, i)
    if ok and matches(name) then list[#list + 1] = i end
  end
  return list
end

local function close_opened()
  if current and r.ValidatePtr2(0, current, "MediaTrack*") then
    for i = 0, r.TrackFX_GetCount(current) - 1 do
      if opened[r.TrackFX_GetFXGUID(current, i) or ""] then r.TrackFX_Show(current, i, 2) end
    end
  end
  opened = {}
end

local function place(window, step)
  local get, move = r.JS_Window_GetRect, r.JS_Window_Move
  if not (get and move) then return end
  local ok, left, top, right, bottom = get(r.GetMainHwnd())
  local ok2, l, t, rr, b = get(window)
  if not (ok and ok2) then return end
  -- macOS counts from the bottom up
  local down = bottom >= top
  local x = math.max(right - (rr - l) - MARGIN, left + MARGIN)
  local height = math.abs(b - t)
  if down then
    move(window, x - step * STEP, math.max(bottom - height - MARGIN, top + MARGIN) - step * STEP)
  else
    move(window, x - step * STEP, bottom + MARGIN + step * STEP)
  end
end

local function tooltip(text)
  if text then
    local x, y = r.GetMousePosition()
    r.TrackCtl_SetToolTip(text, x + 16, y + 16, true)
    message_shown = true
  elseif message_shown then -- clear only our own text, not the tooltips of REAPER
    r.TrackCtl_SetToolTip("", 0, 0, true)
    message_shown = false
  end
end

local function show_for(track)
  local list = find_fx(track)
  if #list == 0 and set.insert and track ~= r.GetMasterTrack(0) then
    r.Undo_BeginBlock()
    local fx = r.TrackFX_AddByName(track, set.names[1], false, -1)
    r.Undo_EndBlock("Add " .. set.names[1], 2)
    if fx >= 0 then list = { fx } end
  end
  for step, fx in ipairs(list) do
    if not r.TrackFX_GetFloatingWindow(track, fx) then r.TrackFX_Show(track, fx, 3) end
    opened[r.TrackFX_GetFXGUID(track, fx)] = true
    local window = r.TrackFX_GetFloatingWindow(track, fx)
    if window and set.corner then place(window, step - 1) end
  end
  if #list > 0 then focus_main() end
  return #list > 0
end

local function fx_has_focus()
  if not (current and r.ValidatePtr2(0, current, "MediaTrack*")) or not r.JS_Window_GetFocus then return false end
  local window = r.JS_Window_GetFocus()
  local windows = {}
  for i = 0, r.TrackFX_GetCount(current) - 1 do
    if opened[r.TrackFX_GetFXGUID(current, i) or ""] then
      local shown = r.TrackFX_GetFloatingWindow(current, i)
      if shown then windows[tostring(shown)] = true end
    end
  end
  for _ = 1, 12 do
    if not window then return false end
    if windows[tostring(window)] then return true end
    window = r.JS_Window_GetParent(window)
  end
  return false
end

local function draw_focus()
  if not set.focus then
    if focus_window then gfx.quit() focus_window = false end
    return
  end
  if not focus_window then
    gfx.init("FX Focus", 180, 32, 0, 100, 100)
    gfx.setfont(1, "Arial", 16)
    focus_window = true
    focus_main()
  end
  local focused = fx_has_focus()
  gfx.set(0.12, 0.12, 0.12, 1)
  gfx.rect(0, 0, gfx.w, gfx.h, 1)
  if focused then gfx.set(0.2, 0.85, 0.2, 1) else gfx.set(0.9, 0.25, 0.25, 1) end
  local text = focused and "FX has focus" or "FX has no focus"
  local w, h = gfx.measurestr(text)
  gfx.x, gfx.y = (gfx.w - w) / 2, (gfx.h - h) / 2
  gfx.drawstr(text)
  gfx.update()
end

local function loop()
  local now = r.time_precise()
  if now >= next_time then
    next_time = now + WAIT
    if now >= next_read then
      next_read = now + 1
      local new = settings.read()
      if new.names then
        if table.concat(new.names, ";") ~= table.concat(set.names, ";") then close_opened() current = nil end
        set = new
      end
    end
    local track = r.GetLastTouchedTrack() or r.GetSelectedTrack(0, 0)
    if track ~= current then
      close_opened()
      current = track
      local found = not track or show_for(track)
      tooltip(not found and "No FX on this track with: " .. table.concat(set.names, ", ") or nil)
    end
    draw_focus()
  end
  r.defer(loop)
end

r.atexit(function()
  close_opened()
  tooltip(nil)
  if focus_window then gfx.quit() end
  if r.set_action_options then
    r.set_action_options(8)
  else
    r.SetToggleCommandState(section, command, 0)
    r.RefreshToolbar2(section, command)
  end
end)

loop()
