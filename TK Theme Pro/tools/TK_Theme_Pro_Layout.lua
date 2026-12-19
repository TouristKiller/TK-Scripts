-- @noindex
-- TK Theme Pro: Studio Pro's layout for REAPER's windows. The transport at the bottom of the main
-- window, the tool bar in a docker on top, the mixer (Studio Pro's Console) and the MIDI editor in a
-- docker below the arrangement, the browser (Media Explorer) in a docker on the right.
-- Only the places: what was closed stays closed, unless you ask to see it at the end.
-- What it changes is written down first (ExtState "TK Theme Pro Layout", key "before"), so that
-- TK_Theme_Pro_Layout_Back.lua (or "Back to my layout") puts all of it back. Screensets are not touched.
-- Moving a docker to a side needs js_ReaScriptAPI (a window in it must have the focus); without it
-- the windows still go into their dockers, the dockers stay where they are.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EXT = "TK Theme Pro Layout"
local BAR, BAR_TITLE = "TK Theme Pro Toolbar", "TK Theme Pro tool bar"
local TITLE = "TK Theme Pro"
local SIDE = { [0] = 41598, 41599, 41600, 41601 }          -- docker to the bottom, left, top, right
local TRANSPORT = { 41603, 41604, 41605, 41606, 41608 }    -- below the arrangement, above the ruler, bottom, top, in a docker
local MIXER, MIXER_DOCK, EXPLORER, SHOW_TRANSPORT = 40078, 40083, 50124, 40259
local EXPLORER_DOCK = 40008                                -- in the Media Explorer's own section (32063)
local JS = r.JS_Window_Find ~= nil and r.JS_Window_ListAllChild ~= nil

local what = r.GetExtState(EXT, "do")
r.DeleteExtState(EXT, "do", false)
if what ~= "back" then what = "apply" end

local function on(id, sec) return r.GetToggleCommandStateEx(sec or 0, id) == 1 end
local function wait(s) local t = r.time_precise() + s repeat coroutine.yield() until r.time_precise() >= t end
local function find(title) return JS and r.JS_Window_Find(title, true) or nil end
local function dock_of(h) return h and r.DockIsChildOfDock(h) or -1 end
local function bar_open() return (tonumber(r.GetExtState(BAR, "alive")) or -9) > r.time_precise() - 1 end

-- a docker goes to a side: a window in it gets the focus (a child of it), then REAPER's own action
local function side(h, s)
  if not (JS and h and s and SIDE[s]) then return end
  r.JS_Window_SetFocus(r.JS_Window_GetRelated(h, "CHILD") or h)
  wait(0.15)
  r.Main_OnCommand(SIDE[s], 0)
  wait(0.2)
end

-- dockers with a window in them now (as the tool bar's free_top)
local function taken()
  local t = {}
  if not JS then return t end
  local _, all = r.JS_Window_ListAllChild(r.GetMainHwnd())
  for a in (all or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(a)
    local d = dock_of(h)
    if d >= 0 and r.JS_Window_GetTitle(h) ~= "REAPER_dock" and r.JS_Window_GetClassName(h) ~= "WDLTabCtrl" then t[d] = true end
  end
  return t
end
local function free(busy, avoid)
  for i = 0, 15 do if not busy[i] and not avoid[i] then return i end end
  for i = 0, 15 do if not avoid[i] then return i end end
end

-- the explorer: open, docked in docker d (Dock_UpdateDockID only counts from the next opening)
local function explorer_in(d, docked)
  if not on(EXPLORER) then r.Main_OnCommand(EXPLORER, 0) wait(0.6) end
  local ex = find("Media Explorer")
  if not ex then return nil end
  local is = dock_of(ex) >= 0
  if is ~= docked then r.JS_WindowMessage_Send(ex, "WM_COMMAND", EXPLORER_DOCK, 0, 0, 0) wait(0.4) ex = find("Media Explorer") end
  if docked and dock_of(ex) ~= d then
    r.Main_OnCommand(EXPLORER, 0) wait(0.3) r.Main_OnCommand(EXPLORER, 0) wait(0.6)
    ex = find("Media Explorer")
  end
  return ex
end
local function mixer_in(d, docked)
  r.Dock_UpdateDockID("mixer", d)
  if on(MIXER_DOCK) ~= docked then r.Main_OnCommand(MIXER_DOCK, 0) wait(0.2) end
  if not on(MIXER) then r.Main_OnCommand(MIXER, 0) wait(0.4) end
  local mx = find("Mixer")
  if docked and mx and dock_of(mx) ~= d then
    r.Main_OnCommand(MIXER, 0) wait(0.2) r.Main_OnCommand(MIXER, 0) wait(0.4)
    mx = find("Mixer")
  end
  return mx
end
local function start_bar()
  local id = r.AddRemoveReaScript(true, 0, HERE .. "../TK_Theme_Pro_Toolbar.lua", true)
  if id ~= 0 then r.Main_OnCommand(id, 0) end
end

-- what is written down: key=value lines
local function write(t)
  local out = {}
  for k, v in pairs(t) do out[#out + 1] = k .. "=" .. tostring(v) end
  r.SetExtState(EXT, "before", table.concat(out, "\n"), true)
end
local function read()
  local t = {}
  for k, v in r.GetExtState(EXT, "before"):gmatch("([%w_]+)=([^\n]*)") do t[k] = v end
  return next(t) and t or nil
end
local function num(v) return tonumber(v) or -1 end
-- was the explorer docked? Its own toggle knows while it is open (or after it was): -1 otherwise,
-- then reaper.ini (written when REAPER last saved it); docked is REAPER's default
local function explorer_docked(ex)
  if ex then return dock_of(ex) >= 0 end
  local s = r.GetToggleCommandStateEx(32063, EXPLORER_DOCK)
  if s >= 0 then return s == 1 end
  local f = io.open(r.get_ini_file())
  if f then
    local inside, v = false, nil
    for line in f:lines() do
      if line:find("^%[") then inside = line == "[reaper_explorer]" elseif inside then v = v or line:match("^docked=(%d)") end
    end
    f:close()
    if v then return v == "1" end
  end
  return true
end

-- ---------------------------------------------------------------- Studio Pro's layout
local function apply()
  local busy = taken()
  local bar_h = find(BAR_TITLE)
  -- which dockers: the ones the windows are in already where that can stay, else empty ones
  local avoid = {}
  local d_mix = r.GetConfigWantsDock("mixer")
  if not (on(MIXER_DOCK) and d_mix >= 0) then d_mix = free(busy, avoid) end
  avoid[d_mix] = true
  local d_br = r.GetConfigWantsDock("explorer")
  local ex_now = on(EXPLORER) and find("Media Explorer")
  if not (d_br >= 0 and not avoid[d_br] and (not ex_now or dock_of(ex_now) == d_br)) then d_br = free(busy, avoid) end
  avoid[d_br] = true
  local d_bar = dock_of(bar_h)
  if d_bar < 0 or avoid[d_bar] then d_bar = free(busy, avoid) end

  -- written down once: a second time would write down Studio Pro's layout
  if not read() then
    local t = { mixer_dock = r.GetConfigWantsDock("mixer"), mixer_docked = on(MIXER_DOCK) and 1 or 0, mixer_open = on(MIXER) and 1 or 0,
      explorer_dock = r.GetConfigWantsDock("explorer"), explorer_open = on(EXPLORER) and 1 or 0,
      explorer_docked = explorer_docked(ex_now) and 1 or 0,
      midi_dock = r.GetConfigWantsDock("midiedit"), transport_shown = on(SHOW_TRANSPORT) and 1 or 0,
      bar_open = bar_open() and 1 or 0, bar_place = r.GetExtState(BAR, "place"):gsub(" ", "_"),
      d_mix = d_mix, d_br = d_br, d_bar = d_bar,
      pos_mix = r.DockGetPosition(d_mix), pos_br = r.DockGetPosition(d_br), pos_bar = r.DockGetPosition(d_bar) }
    for _, id in ipairs(TRANSPORT) do if on(id) then t.transport = id break end end
    write(t)
  end
  local was = read()

  -- the transport at the bottom of the main window
  if not on(SHOW_TRANSPORT) then r.Main_OnCommand(SHOW_TRANSPORT, 0) end
  r.Main_OnCommand(41605, 0)
  -- the mixer (Console) below, the MIDI editor with it
  side(mixer_in(d_mix, true), 0)
  r.Dock_UpdateDockID("midiedit", d_mix)
  -- the browser on the right
  r.Dock_UpdateDockID("explorer", d_br)
  side(explorer_in(d_br, true), 3)
  -- the tool bar on top
  local want = 1 | d_bar << 8
  if bar_open() then
    r.SetExtState(BAR, "dock_to", tostring(want), false)
  else
    local _, x, y, w, h = r.GetExtState(BAR, "place"):match("(%d+) (%-?%d+) (%-?%d+) (%d+) (%d+)")
    r.SetExtState(BAR, "place", ("%d %d %d %d %d"):format(want, x or 80, y or 80, w or 1400, h or 46), true)
    start_bar()
  end
  wait(0.8)
  side(find(BAR_TITLE), 2)

  -- only the places: closed again what was closed, unless it is wanted now
  local show = r.ShowMessageBox("Studio Pro's layout is set: the transport at the bottom, the tool bar on top, "
    .. "the mixer below and the browser on the right.\n\nShow the mixer and the browser now?\n"
    .. "(No: they open in their places with the keys on the right of the transport.)", TITLE, 4) == 6
  if not show then
    if was.mixer_open == "0" and on(MIXER) then r.Main_OnCommand(MIXER, 0) end
    if was.explorer_open == "0" and on(EXPLORER) then r.Main_OnCommand(EXPLORER, 0) end
  end
end

-- ---------------------------------------------------------------- back to what it was
local function back()
  local t = read()
  if not t then
    r.ShowMessageBox("There is no layout of your own to go back to: the Studio Pro layout was not used (or you went back already).", TITLE, 0)
    return
  end
  -- the dockers back to their sides, while the windows are still in them
  local d_mix, d_br, d_bar = num(t.d_mix), num(t.d_br), num(t.d_bar)
  if num(t.pos_mix) ~= r.DockGetPosition(d_mix) then side(mixer_in(d_mix, true), num(t.pos_mix)) end
  if num(t.pos_br) ~= r.DockGetPosition(d_br) then side(explorer_in(d_br, true), num(t.pos_br)) end
  if num(t.pos_bar) ~= r.DockGetPosition(d_bar) and bar_open() then side(find(BAR_TITLE), num(t.pos_bar)) end
  -- the windows back in their own dockers, or floating
  if num(t.mixer_dock) >= 0 then r.Dock_UpdateDockID("mixer", num(t.mixer_dock)) end
  if on(MIXER) or t.mixer_open == "1" then mixer_in(math.max(0, num(t.mixer_dock)), t.mixer_docked == "1")
  elseif on(MIXER_DOCK) ~= (t.mixer_docked == "1") then r.Main_OnCommand(MIXER_DOCK, 0) end
  if num(t.explorer_dock) >= 0 then r.Dock_UpdateDockID("explorer", num(t.explorer_dock)) end
  explorer_in(math.max(0, num(t.explorer_dock)), t.explorer_docked == "1")
  if num(t.midi_dock) >= 0 then r.Dock_UpdateDockID("midiedit", num(t.midi_dock)) end
  if t.mixer_open == "0" and on(MIXER) then r.Main_OnCommand(MIXER, 0) end
  if t.mixer_open == "1" and not on(MIXER) then r.Main_OnCommand(MIXER, 0) end
  if t.explorer_open == "0" and on(EXPLORER) then r.Main_OnCommand(EXPLORER, 0) end
  -- the transport
  if tonumber(t.transport) then r.Main_OnCommand(tonumber(t.transport), 0) end
  if (t.transport_shown == "1") ~= on(SHOW_TRANSPORT) then r.Main_OnCommand(SHOW_TRANSPORT, 0) end
  -- the tool bar: where it was, or closed again
  local place = (t.bar_place or ""):gsub("_", " ")
  if t.bar_open == "1" then
    local dock = place:match("^(%d+)")
    if bar_open() then r.SetExtState(BAR, "dock_to", dock or "0", false)
    else if place ~= "" then r.SetExtState(BAR, "place", place, true) end start_bar() end
  elseif bar_open() then
    r.SetExtState(BAR, "quit", "1", false)
    local till = r.time_precise() + 2
    repeat wait(0.1) until not bar_open() or r.time_precise() > till
    wait(0.2)                                    -- it writes its place when it stops: ours after that
    if place ~= "" then r.SetExtState(BAR, "place", place, true) else r.DeleteExtState(BAR, "place", true) end
  end
  r.DeleteExtState(EXT, "before", true)
end

local co = coroutine.create(what == "back" and back or apply)
local function step()
  local ok, err = coroutine.resume(co)
  if not ok then r.ShowConsoleMsg("TK Theme Pro layout: " .. tostring(err) .. "\n") return end
  if coroutine.status(co) ~= "dead" then r.defer(step) end
end
step()
