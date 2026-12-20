-- @description TK Theme Pro - tool bar
-- @author TouristKiller
-- A tool bar in the look of TK Theme Pro, made to sit in a docker at the top of REAPER: the last
-- touched parameter, mouse tools, quantize, time base, snap, ripple, scrolling and windows. Drawn
-- with REAPER's own gfx window, and only when something changed. The tools (tools/tools.lua) leave
-- your mouse modifiers alone. Right-click on an empty place: your own buttons (tools/own.lua), which
-- boxes there are, dock, start with REAPER, close.
-- Pictures: toolbar/, made by tk_pro_bar.py.
local r = reaper
local TITLE, EXT = "TK Theme Pro tool bar", "TK Theme Pro Toolbar"
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local now = r.time_precise

-- Once only: run again while it is open closes it, also when REAPER's start opened it.
local started = (select(2, r.get_action_context()) or ""):find("Toolbar", 1, true) ~= nil
if (tonumber(r.GetExtState(EXT, "alive")) or -9) > now() - 1 then
  r.SetExtState(EXT, "quit", "1", false)
  return
end
r.DeleteExtState(EXT, "quit", false)
if started and r.set_action_options then r.set_action_options(1 | 4) end

local PAL = dofile(HERE .. "TK_Theme_Pro_Palette.lua")
PAL.renew_start()
local watch = not PAL.at_start()              -- otherwise TK_Theme_Pro_Watch.lua does it
local MAP = dofile(HERE .. "toolbar/map.lua")
local T = dofile(HERE .. "tools/tools.lua")
local G = dofile(HERE .. "tools/grid.lua")
local V = dofile(HERE .. "tools/view.lua")
local SP = dofile(HERE .. "tools/scratch.lua")
local OWN = dofile(HERE .. "tools/own.lua")
local tool = "Arrow"                          -- the one that is on
local linked = false                          -- the arrow and the range together (the bracket)
local held, spent                             -- the alternative tool while Ctrl is held; spent: until Ctrl is let go
local paused                                  -- the tool put aside while Alt is held (the arrow for that time)

local LOOK = dofile(HERE .. "tools/look.lua")  -- the background colours of the settings window
local PLAIN = { bar = 0x202224, line = 0x1A1C1E, text = 0xCBCFD3, value = 0xFFFFFF,
  band_top = 0x06080A, band = 0x0E0F11, band_foot = 0x000000 }    -- the dark band under it, measured in Studio Pro
local C, BOXES, look_rev = {}, { box = true, ball = true, tile = true, tile_hover = true }, nil
local function dress()
  look_rev = r.GetExtState(LOOK.EXT, "rev")
  local v = LOOK.get()
  local map = LOOK.mapper(v, "background")
  for k, c in pairs(PLAIN) do C[k] = LOOK.hex(map, c) end
  C.line = LOOK.hex(LOOK.mapper(v, "frame"), PLAIN.line)    -- on the face of a box
  C.light = v.light == 1
  C.pictures = LOOK.pictures()                -- its boxes and icons are in pictures of their own then
  gfx.clear = (C.bar & 255) << 16 | C.bar & 0xFF00 | C.bar >> 16
end
dress()

local function cmd(id) r.Main_OnCommandEx(id, 0, 0) end
local function on(id) return r.GetToggleCommandStateEx(0, id) == 1 end
local function items() return r.CountSelectedMediaItems(0) > 0 end

-- ---------------------------------------------------------------- menus

-- rows: { "text", function or command id, checked, greyed, icon = a key's icon, head = a header },
-- false = a line, { "text", sub = rows } = a menu in the menu
local function native_menu(rows, x, y)        -- Windows' own, without js_ReaScriptAPI
  local text, acts = {}, {}
  local function add(list, last)              -- last: these close a menu in the menu
    for i, row in ipairs(list) do
      if not row then
        if #text > 0 and text[#text] ~= "" then text[#text + 1] = "" end
      elseif row.sub then
        text[#text + 1] = ">" .. row[1]
        add(row.sub, true)
      else
        text[#text + 1] = (last and i == #list and "<" or "") .. ((row[4] or row.head) and "#" or "") .. (row[3] and "!" or "") .. row[1]
        acts[#acts + 1] = row[2] or false
      end
    end
  end
  add(rows)
  gfx.x, gfx.y = x, y
  local act = acts[gfx.showmenu(table.concat(text, "|"))]
  if type(act) == "function" then act() elseif act then cmd(act) end
end
-- In Studio Pro's look: a window of its own (tools/TK_Theme_Pro_Menu.lua), which answers later;
-- the loop then does what was picked (menu_answer). Until then the bar takes no clicks.
local MENU = "TK Theme Pro Menu"
local pending, pending_at, swallow
local scale, sheet, map, fscale = 1, nil, nil, 1    -- set by load_scale()
local function menu(rows, x, y)
  local id = r.JS_Window_SetStyle and r.JS_Window_SetOpacity and T.menu_id() or 0
  if id == 0 then return native_menu(rows, x, y) end
  local lines, acts = {}, {}
  local function add(list)
    for _, row in ipairs(list) do
      if not row then lines[#lines + 1] = "s\t\t\t\t"
      elseif row.sub then
        lines[#lines + 1] = "u\t\t\t\t" .. row[1]
        add(row.sub)
        lines[#lines + 1] = "e\t\t\t\t"
      else
        local n = ""
        if not row.head then acts[#acts + 1] = row[2] or false n = #acts end
        lines[#lines + 1] = (row.head and "h" or "r") .. "\t" .. n .. "\t" .. (row[3] and "c" or "") .. (row[4] and "g" or "") .. "\t"
          .. (row.icon or "") .. "\t" .. (row[1]:gsub("[\t\n]", " "))
      end
    end
  end
  add(rows)
  local sx, sy = gfx.clienttoscreen(x, y)
  r.SetExtState(MENU, "rows", table.concat(lines, "\n"), false)
  r.SetExtState(MENU, "at", ("%d %d"):format(sx, sy), false)
  r.SetExtState(MENU, "scale", tostring(scale), false)
  r.SetExtState(MENU, "sheet", tostring(sheet), false)
  r.SetExtState(MENU, "pictures", C.pictures or "", false)
  r.DeleteExtState(MENU, "pick", false)
  pending, pending_at = acts, now()
  cmd(id)
end
local function menu_answer()
  if not pending then return end
  local pick = r.GetExtState(MENU, "pick")
  if pick == "" then
    if r.GetExtState(MENU, "open") == "" and now() - pending_at > 1.5 then pending = nil end    -- it never came
    return
  end
  r.DeleteExtState(MENU, "pick", false)
  local act = pending[tonumber(pick) or 0]
  pending, swallow = nil, true
  if type(act) == "function" then act() elseif act then cmd(act) end
  r.SetCursorContext(1)
  return true
end

local function toggle(label, id) return { label, id, on(id) } end

-- ---------------------------------------------------------------- the last touched parameter

local P = { kind = "vol" }                    -- kind: vol, pan or fx
local function valid(tr) return tr and r.ValidatePtr2(0, tr, "MediaTrack*") end

local function fx_touched()
  if not r.GetTouchedOrFocusedFX then return nil end
  local ok, t, item, take, fx, parm = r.GetTouchedOrFocusedFX(0)
  if not ok then return nil end
  local tr = t == -1 and r.GetMasterTrack(0) or r.GetTrack(0, t)
  if not tr then return nil end
  local obj, api = tr, "TrackFX_"
  if item >= 0 then
    local it = r.GetTrackMediaItem(tr, item)
    obj, api = it and r.GetMediaItemTake(it, take), "TakeFX_"
    if not obj then return nil end
  end
  return { obj = obj, fx = fx, parm = parm, api = api, track = tr,
    key = table.concat({ t, item, take, fx, parm, r.GetTrackGUID(tr) }, "/") }
end
local function fx_call(f, name, ...) return r[f.api .. name](f.obj, f.fx, ...) end

local seen = {}
local function read_param()
  local tr = r.GetLastTouchedTrack()
  if not valid(tr) then tr = r.GetSelectedTrack(0, 0) or r.GetTrack(0, 0) end
  local vol = tr and r.GetMediaTrackInfo_Value(tr, "D_VOL")
  local pan = tr and r.GetMediaTrackInfo_Value(tr, "D_PAN")
  local f = fx_touched()
  local fv = f and fx_call(f, "GetParamNormalized", f.parm)
  local still = r.GetPlayState() & 1 == 0     -- while playing, automation moves values too
  if seen.ready then
    if f and (f.key ~= seen.key or still and fv ~= seen.fv) then P.kind = "fx"
    elseif tr and tr == seen.tr then
      if vol ~= seen.vol then P.kind = "vol" elseif pan ~= seen.pan then P.kind = "pan" end
    end
  end
  seen = { ready = true, tr = tr, vol = vol, pan = pan, key = f and f.key, fv = fv }
  if P.kind == "fx" and not f then P.kind = "vol" end
  P.f, P.track = f, tr
  if P.kind == "fx" then
    P.track = f.track
    local _, name = fx_call(f, "GetParamName", f.parm)
    local _, fxname = fx_call(f, "GetFXName")
    local _, value = fx_call(f, "GetFormattedParamValue", f.parm)
    P.name = name
    P.where = (fxname or ""):gsub("^%w+i?:%s*", ""):gsub("%s*%(.-%)%s*$", "")
    P.value = value ~= "" and value or ("%.2f"):format(fv)
  elseif tr then
    P.name = P.kind == "vol" and "Volume" or "Pan"
    local _, name = r.GetTrackName(tr)
    P.where = tr == r.GetMasterTrack(0) and "Master" or name
    if P.kind == "vol" then
      P.value = vol < 1e-7 and "-inf" or (("%.1f"):format(20 * math.log(vol, 10)):gsub("^%-0%.0$", "0.0"))
    else
      local n = math.floor(math.abs(pan) * 100 + 0.5)
      P.value = n == 0 and "C" or n .. (pan < 0 and "L" or "R")
    end
  else
    P.name, P.where, P.value = "Parameter", "", ""
  end
end

-- by: steps of one pixel; the undo point comes from finish_param
local function move_param(by)
  if P.kind == "fx" then
    local v = fx_call(P.f, "GetParamNormalized", P.f.parm)
    fx_call(P.f, "SetParamNormalized", P.f.parm, math.max(0, math.min(1, v + by * 0.005)))
  elseif valid(P.track) and P.kind == "vol" then
    local v = r.GetMediaTrackInfo_Value(P.track, "D_VOL")
    local s = r.DB2SLIDER(v < 1e-7 and -150 or 20 * math.log(v, 10)) + by * 3
    s = math.max(0, math.min(1000, s))
    r.SetMediaTrackInfo_Value(P.track, "D_VOL", s <= 0 and 0 or 10 ^ (r.SLIDER2DB(s) / 20))
  elseif valid(P.track) then
    local v = r.GetMediaTrackInfo_Value(P.track, "D_PAN") + by * 0.01
    r.SetMediaTrackInfo_Value(P.track, "D_PAN", math.max(-1, math.min(1, v)))
  end
end
local function finish_param()
  if P.kind == "fx" then fx_call(P.f, "EndParamEdit", P.f.parm) end
  r.Undo_OnStateChangeEx2(0, "Tool bar: " .. P.name, P.kind == "fx" and (P.f.api == "TakeFX_" and 4 or 2) or 1, -1)
end

-- a number as people type it and plug-ins write it: "-6", "1,5 dB", "1.2k", "-inf"
local function number(text)
  text = tostring(text or ""):lower():gsub(",", ".")
  if text:find("inf") then return text:find("-", 1, true) and -1000 or 1000 end
  local n, rest = text:match("([%+%-]?%d*%.?%d+)%s*(%a*)")
  n = tonumber(n)
  return n and n * (rest:sub(1, 1) == "k" and 1000 or 1)
end
-- the place (0 to 1) where a plug-in's parameter shows what was typed; nil: it can't tell
local function fx_find(f, text)
  local function shown(v)
    local ok, t = fx_call(f, "FormatParamValueNormalized", f.parm, v, "")
    return ok and t or ""
  end
  if shown(0) == "" or shown(0) == shown(1) then return nil end
  local want = number(text)
  if not want then
    local word = text:lower():match("^%s*(.-)%s*$")
    for i = 0, 200 do if word ~= "" and shown(i / 200):lower():find(word, 1, true) then return i / 200 end end
    return nil
  end
  local best, off, from, step = nil, math.huge, 0, 1 / 200
  for _ = 1, 4 do
    for i = 0, 200 do
      local v = from + i * step
      local n = v >= 0 and v <= 1 and number(shown(v))
      if n and math.abs(n - want) < off then best, off = v, math.abs(n - want) end
    end
    if not best then return nil end
    from, step = best - step, step / 100
  end
  return best
end
local function set_param(text)
  if text:match("^%s*$") then return end
  if P.kind == "fx" then
    local v = fx_find(P.f, text)
    if not v then return r.ShowMessageBox("This plug-in doesn't say which place belongs to \"" .. text .. "\".", TITLE, 0) end
    fx_call(P.f, "SetParamNormalized", P.f.parm, v)
  else
    local n = number(text)
    if P.kind == "vol" and n then
      n = math.min(n, r.SLIDER2DB(1000))
      r.SetMediaTrackInfo_Value(P.track, "D_VOL", n <= -150 and 0 or 10 ^ (n / 20))
    elseif P.kind == "pan" then
      local side = text:lower():match("%d%s*%%?%s*([lr])") or text:lower():match("^%s*([lr])")
      if not n then if text:lower():match("^%s*c") then n = 0 else return end end
      if side then n = math.abs(n) * (side == "l" and -1 or 1) end
      r.SetMediaTrackInfo_Value(P.track, "D_PAN", math.max(-1, math.min(1, n / 100)))
    else return end
  end
  finish_param()
end
local function type_param()
  if not P.track then return end
  local ok, text = r.GetUserInputs(P.name .. (P.where ~= "" and " - " .. P.where or ""), 1,
    (P.kind == "vol" and "dB" or P.kind == "pan" and "Pan (30L, C, 30R)" or "Value") .. ",extrawidth=60", P.value)
  if ok then set_param(text) end
end
local function reset_param()                  -- a plug-in doesn't tell its default
  if P.kind == "fx" or not valid(P.track) then return end
  r.SetMediaTrackInfo_Value(P.track, P.kind == "vol" and "D_VOL" or "D_PAN", P.kind == "vol" and 1 or 0)
  finish_param()
end

local function on_track(id)                   -- these actions work on the selected tracks
  return function()
    if not valid(P.track) then return end
    local keep = {}
    for i = 0, r.CountSelectedTracks2(0, true) - 1 do keep[#keep + 1] = r.GetSelectedTrack2(0, i, true) end
    r.PreventUIRefresh(1)
    r.SetOnlyTrackSelected(P.track)
    cmd(id)
    r.SetTrackSelected(P.track, false)
    for _, t in ipairs(keep) do r.SetTrackSelected(t, true) end
    r.PreventUIRefresh(-1)
  end
end
local function open_fx()                      -- the plug-in, or the track's FX chain
  if P.kind == "fx" then fx_call(P.f, "Show", 3)
  elseif valid(P.track) then r.TrackFX_Show(P.track, math.max(0, r.TrackFX_GetChainVisible(P.track)), r.TrackFX_GetChainVisible(P.track) == -1 and 1 or 0) end
end
local function param_menu(x, y)
  if P.kind == "fx" then
    menu({ { "Type a value...", type_param }, { "Open the plug-in", open_fx }, false, { "Show envelope", 41142 }, { "Show as track control", 41141 },
      { "Parameter modulation / link...", 41143 }, { "MIDI learn...", 41144 }, { "Set alias...", 41145 } }, x, y)
  else
    local vol, none = P.kind == "vol", not P.track
    menu({ { "Volume", function() P.kind = "vol" end, vol }, { "Pan", function() P.kind = "pan" end, not vol }, false,
      { "Volume envelope", on_track(40406), false, none }, { "Pan envelope", on_track(40407), false, none }, false,
      { "Type a value...", type_param, false, none }, { "Reset to " .. (vol and "0 dB" or "centre"), reset_param, false, none } }, x, y)
  end
end

-- Edit Automation: the envelope of the parameter in the box next to it, on and in view, or away again
local function envelope(create)
  if not valid(P.track) then return nil end
  if P.kind == "fx" then
    local f = P.f
    if f.api == "TakeFX_" then return r.TakeFX_GetEnvelope(f.obj, f.fx, f.parm, create) end
    return r.GetFXEnvelope(f.obj, f.fx, f.parm, create)
  end
  return r.GetTrackEnvelopeByChunkName(P.track, P.kind == "vol" and "<VOLENV2" or "<PANENV2")
end
local function env_is(e, key) return e ~= nil and select(2, r.GetSetEnvelopeInfo_String(e, key, "", false)) == "1" end
local function env_set(e, key, yes) r.GetSetEnvelopeInfo_String(e, key, yes and "1" or "0", true) end
local function env_shown() return env_is(envelope(false), "VISIBLE") end
local function can_automate()                 -- input and monitoring FX have no envelopes
  return valid(P.track) and not (P.kind == "fx" and P.f.api == "TrackFX_" and P.f.fx & 0x1000000 ~= 0)
end
-- scroll the arrange view to the track, and on to the lane of the envelope when that is below it
local function bring_in_view(e)
  on_track(40913)()
  if not (e and r.JS_Window_FindChildByID) or r.GetEnvelopeInfo_Value(e, "P_TRACK") == 0 then return end
  local view = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  local ok, _, high = r.JS_Window_GetClientSize(view)
  if not ok then return end
  local top = r.GetMediaTrackInfo_Value(P.track, "I_TCPY")
  local low = top + r.GetEnvelopeInfo_Value(e, "I_TCPY") + r.GetEnvelopeInfo_Value(e, "I_TCPH")
  local by = math.min(low - high, top)        -- the track's own top stays in view
  if by > 0 then
    local has, pos = r.JS_Window_GetScrollInfo(view, "v")
    if has then r.JS_Window_SetScrollPos(view, "v", pos + math.ceil(by)) end
  end
end
local function set_automation(show)
  if not can_automate() then return end
  if show and env_shown() and env_is(envelope(false), "ACTIVE") then return bring_in_view(envelope(false)) end
  r.Undo_BeginBlock2(0)
  if env_shown() == show then                 -- there, but off: only on again
  elseif P.kind == "fx" then
    local e = envelope(true)
    if e then
      env_set(e, "VISIBLE", show)
      -- never drawn in: hidden it would still hold the parameter in its place
      if not show and r.CountEnvelopePoints(e) < 2 and r.CountAutomationItems(e) == 0 then env_set(e, "ACTIVE", false) end
    end
  else on_track(P.kind == "vol" and 40406 or 40407)() end
  if show then
    local e = envelope(false)
    if e and not env_is(e, "ACTIVE") then env_set(e, "ACTIVE", true) end
    local seen_in = r.GetMasterTrackVisibility()
    if P.track == r.GetMasterTrack(0) and seen_in & 1 == 0 then r.SetMasterTrackVisibility(seen_in | 1) end
  end
  r.TrackList_AdjustWindows(false)
  if show then bring_in_view(envelope(false)) end
  r.UpdateArrange()
  r.Undo_EndBlock2(0, ("Tool bar: %s automation of %s"):format(show and "show" or "hide", P.name), -1)
end
local function edit_automation() set_automation(not env_shown()) end

-- The hand, dragged to a track. Volume and pan: every track has them, so the envelope of the track
-- it lands on is shown. A plug-in's parameter lives on one track only; elsewhere the hand says which.
local function over_track()                   -- may it land here, what to say about it, and the track
  local x, y = r.GetMousePosition()
  local track = r.GetTrackFromPoint(x, y)
  local function named(tr) return tr == r.GetMasterTrack(0) and "the master" or (select(2, r.GetTrackName(tr))) end
  if not can_automate() then return false, P.name .. " can't be automated" end
  if track and (P.kind ~= "fx" or track == P.track) then
    return true, ("Show the %s automation of %s"):format(P.name, named(track)), track
  end
  return false, P.name .. ": drop it on " .. (P.kind == "fx" and named(P.track) or "a track")
end
local function drop_hand()
  local ok, _, track = over_track()
  if not ok then return end
  P.track = track                             -- it is the last touched one now: the box shows it, and
  set_automation(true)                        -- the A next to it takes the envelope away again
end

local MODES = { { 0, "Trim / read" }, { 1, "Read" }, { 2, "Touch" }, { 4, "Latch" }, { 5, "Latch preview" }, { 3, "Write" } }
local function auto_tip()
  local mode = valid(P.track) and r.GetTrackAutomationMode(P.track)
  local name = "-"
  for _, m in ipairs(MODES) do if m[1] == mode then name = m[2] end end
  return (can_automate() and "Edit automation: show or hide the envelope of " .. P.name or "Edit automation: this parameter can't be automated") ..
    "\nRight-click: automation mode of this track (now: " .. name .. ")"
end
local function auto_menu(x, y)
  local rows, tr = {}, P.track
  local mode = tr and r.GetTrackAutomationMode(tr)
  for _, m in ipairs(MODES) do
    rows[#rows + 1] = { m[2], function()
      r.Undo_BeginBlock2(0)
      r.SetTrackAutomationMode(tr, m[1])
      r.Undo_EndBlock2(0, "Tool bar: automation mode", 1)
    end, mode == m[1], not tr }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = toggle("Bypass all automation", 40908)
  menu(rows, x, y)
end

-- ---------------------------------------------------------------- quantize, time base, snap

local function grid_menu(x, y) menu(G.menu(), x, y) end

local BASES = { { "Bars", "Bars and beats", 40367 }, { "Bars", "Bars and beats, with minutes and seconds", 40366 }, { "Bars", "Bars and beats (minimal)", 41916 },
  { "Bars", "Bars and beats (minimal), with minutes and seconds", 41918 }, { "Bars", "Bars and fractions", 43205 }, false,
  { "Seconds", "Minutes and seconds", 40365 }, { "Seconds", "Minutes and seconds (minimal)", 43204 }, { "Seconds", "Seconds", 40368 }, false,
  { "Samples", "Samples", 40369 }, { "Frames", "Hours, minutes, seconds, frames", 40370 }, { "Frames", "Frames", 41973 } }
local function base_name()
  for _, b in ipairs(BASES) do if b and on(b[3]) then return b[1] end end
  return "Bars"
end
-- the ruler's second line is a setting of its own: REAPER keeps it when only the unit changes
local SECOND = { { "None", 42360 }, false, { "Minutes and seconds", 42361 }, { "Minutes and seconds (minimal)", 43705 }, { "Seconds", 42362 },
  { "Samples", 42363 }, { "Hours, minutes, seconds, frames", 42364 }, { "Frames", 42365 } }
local function base_menu(x, y)
  local rows, second = {}, {}
  local both = { [40367] = 40366, [41916] = 41918 }      -- with minutes and seconds next to it
  local is_both = { [40366] = true, [41918] = true }
  for i, b in ipairs(BASES) do
    rows[i] = b and { b[2], function()
      cmd(b[3])
      if not is_both[b[3]] and not on(SECOND[1][2]) then cmd(SECOND[1][2]) end
    end, on(b[3]) and not (both[b[3]] and on(both[b[3]])) }
  end
  for i, v in ipairs(SECOND) do second[i] = v and { v[1], v[2], on(v[2]) } end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Second line", sub = second }
  menu(rows, x, y)
end

local function snap_menu(x, y) menu(G.snap_menu(), x, y) end

-- ---------------------------------------------------------------- TK Theme Bit's clip launcher

local L = { dir = HERE:gsub("[^\\/]+[\\/]$", "") .. "TK Theme Bit/" }
function L.there()                            -- looked up now and then: it may be installed meanwhile
  if now() >= (L.next_at or 0) then L.next_at, L.found = now() + 5, r.file_exists(L.dir .. "TK_Theme_Bit_Launcher.lua") end
  return L.found
end
function L.open() return r.GetExtState("TK Theme Bit", "launcher_open") == "1" end
function L.run(file)                          -- the action it has already, or a new one in the action list
  return function()
    local id = L.there() and r.AddRemoveReaScript(true, 0, L.dir .. file, true) or 0
    if id ~= 0 then cmd(id) end
  end
end
L.toggle = L.run("TK_Theme_Bit_Launcher.lua")  -- run again: it closes
function L.menu(x, y)
  if not L.there() then return menu({ { "The clip launcher comes with TK Theme Bit, which isn't installed", nil, false, true } }, x, y) end
  menu({ { "Clip launcher", L.toggle, L.open() }, false, { "Settings and help (TK Theme Bit)...", L.run("TK_Theme_Bit_Settings.lua") } }, x, y)
end

-- ---------------------------------------------------------------- what is on the bar

-- In the pixels of the measured bar: 1919 wide. A key: icon, middle, width, action (function or
-- command id), tooltip, then: on = lit, tile = a blue tile when lit, use = whether it can do
-- anything now, menu = for the right button, corner = a triangle that opens the menu too.
local function key(icon, x, w, act, tip, t)
  t = t or {}
  t.icon, t.x, t.w, t.act, t.tip = icon, x, w, act, tip
  return t
end
local function toggles(icon, x, w, id, tip, t)
  t = t or {}
  t.on, t.tile = t.on or function() return on(id) end, true
  return key(icon, x, w, id, tip, t)
end
local function list(label, x, w, drop, value, open, tip, wheel)
  return { label = label, x = x, w = w, drop = drop, value = value, act = open, menu = open, tip = tip, wheel = wheel }
end

local function ripple_menu(x, y) menu({ { "Ripple Edit", head = true }, toggle("Off", 40309), toggle("Per track", 40310), toggle("All tracks", 40311) }, x, y) end
-- Studio Pro's Autoscroll [F]: on or off; the triangle and the right button: how
local function scroll_menu(x, y)
  local m = V.scroll_mode()
  local rows = { { "Autoscroll", head = true } }
  for _, s in ipairs(V.SCROLLS) do
    rows[#rows + 1] = { s[2], function() V.set_scroll(s[1]) end, m == s[1], s[1] == "left" and not r.JS_Window_FindChildByID }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = toggle("Also while recording", 40262)
  menu(rows, x, y)
end
-- Cursor Follows Edit Position: the edit cursor to the start of what is selected
local function cfe_menu(x, y)
  local rows = { { "Cursor Follows Edit Position", head = true } }
  for _, f in ipairs(V.FOLLOWS) do rows[#rows + 1] = { f[2], function() V.toggle_cfe_what(f[1]) end, V.cfe_what(f[1]) } end
  menu(rows, x, y)
end
-- Auto Zoom: on or off; the right button: which, and the zoom commands
local function fit_menu(x, y)
  local m = V.zoom_mode()
  local rows = { { "Auto Zoom", head = true } }
  for _, z in ipairs(V.ZOOMS) do rows[#rows + 1] = { z[2], function() V.set_zoom_mode(z[1]) end, V.auto_zoom() and m == z[1] } end
  rows[#rows + 1] = false
  for _, z in ipairs({ { "Zoom Full", 40295 }, { "Zoom to the time selection", 40031 }, { "Zoom to the selected items (again: back)", 41622 }, false,
    { "Undo Zoom", 40848 }, { "Redo Zoom", 40762 }, false, { "Toggle Zoom [Z]", V.toggle_zoom }, { "Store Zoom [Shift+Z]", V.store_zoom } }) do
    rows[#rows + 1] = z
  end
  menu(rows, x, y)
end
local function track_menu(x, y)
  menu({ { "New track", 40001 }, { "New track at the end", 40702 }, { "Instrument on a new track...", 40701 }, { "From a track template...", 46000 }, false,
    { "Track manager", 40906 } }, x, y)
end
-- Studio Pro's Scratch Pad: a window of its own (tools/TK_Theme_Pro_Scratch.lua)
local SCRATCH = "TK Theme Pro Scratch"
local function scratch_open() return r.GetExtState(SCRATCH, "open") ~= "" end
local function toggle_scratch()
  if scratch_open() then r.SetExtState(SCRATCH, "close", "1", false) return end
  r.DeleteExtState(SCRATCH, "close", false)
  local id = T.scratch_id()
  if id ~= 0 then cmd(id) end
end
local function scratch_menu(x, y)
  local now, rows = SP.current(), { { "Scratch Pad", head = true } }
  for k, name in ipairs(SP.pads()) do
    rows[#rows + 1] = { name, function() SP.choose(k) if not scratch_open() then toggle_scratch() end end, k == now }
  end
  if #rows > 1 then rows[#rows + 1] = false end
  rows[#rows + 1] = { "Add Scratch Pad", function() SP.add() if not scratch_open() then toggle_scratch() end end }
  rows[#rows + 1] = { "Delete Scratch Pad" .. (now and (" \"" .. SP.pads()[now] .. "\"") or ""), function()
    if #SP.ideas(now) == 0 or r.ShowMessageBox("Delete \"" .. SP.pads()[now] .. "\" and the ideas in it?", "Scratch Pad", 1) == 1 then SP.delete(now) end
  end, false, not now }
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Copy the selected items to the Scratch Pad", function() SP.take_in(SP.selected(), nil, nil, false) end, false, not items() }
  rows[#rows + 1] = { "Move the selected items to the Scratch Pad", function() SP.take_in(SP.selected(), nil, nil, true) end, false, not items() }
  menu(rows, x, y)
end
local function can_quantize() return items() or T.notes() ~= nil end
-- Studio Pro's Quantize panel (tools/TK_Theme_Pro_Quantize.lua): a window of its own
local PANEL = "TK Theme Pro Quantize"
local function panel_open() return r.GetExtState(PANEL, "open") ~= "" end
local function toggle_panel(x, y)
  if panel_open() then r.SetExtState(PANEL, "close", "1", false) return end
  if x then r.SetExtState(PANEL, "at", ("%d %d"):format(gfx.clienttoscreen(x, y)), false) end
  r.DeleteExtState(PANEL, "close", false)
  local id = T.panel_id()
  if id ~= 0 then cmd(id) end
end
local function q_menu(x, y)
  local ed, none = r.MIDIEditor_GetActive(), not can_quantize()
  menu({ { "Quantize to " .. G.name() .. " [Q]", function() T.quantize() end, false, none },
    { "Quantize 50 % [Alt+Q]", function() T.quantize(0.5) end, false, none },
    { "Restore Timing [Shift+Q]", function() T.restore() end, false, none }, false,
    { "Quantize panel", function() toggle_panel(x, y) end, panel_open() }, false,
    { "REAPER: items to the grid...", 40316 }, { "REAPER: notes in the MIDI editor...", function() r.MIDIEditor_OnCommand(ed, 40009) end, false, not ed } }, x, y)
end
-- IQ: Studio Pro's Auto: a new Quantize value quantizes the notes selected in the MIDI editor
local function auto() return T.get("auto") ~= nil end
local function toggle_auto() T.set("auto", auto() and "" or "1") end
local function iq_menu(x, y)
  menu({ { "Auto: a new Quantize value quantizes the selected notes", toggle_auto, auto() }, false,
    { "Input quantize (recording)", head = true },
    toggle("On for the selected tracks", 42033), toggle("On for all tracks", 42034),
    { "To the grid, for the selected tracks", 42060 }, { "Recording settings of the last touched track...", 40604 } }, x, y)
end
local auto_was                                -- the Quantize value Auto saw last
local function auto_watch()
  local g = G.value()
  local now = ("%.9g %d %.4g"):format(g.div, g.swing, g.amount)
  if auto_was and now ~= auto_was and auto() and T.notes() then T.quantize() end
  auto_was = now
end
-- Studio Pro's Audio Bend panel, as a menu: transients, bend markers (REAPER: stretch markers), slices
local function markers_at_transients()
  local list, cur = {}, r.GetCursorPosition()
  for i = 0, r.CountSelectedMediaItems(0) - 1 do list[#list + 1] = r.GetSelectedMediaItem(0, i) end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for _, it in ipairs(list) do
    local take = r.GetActiveTake(it)
    if take and not r.TakeIsMIDI(take) then
      r.SelectAllMediaItems(0, false)
      r.SetMediaItemSelected(it, true)
      local a = r.GetMediaItemInfo_Value(it, "D_POSITION")
      local b = a + r.GetMediaItemInfo_Value(it, "D_LENGTH")
      r.SetEditCurPos(a, false, false)
      local was = a
      for _ = 1, 5000 do
        cmd(40375)                            -- the next transient
        local at = r.GetCursorPosition()
        if at <= was + 1e-6 or at >= b - 1e-6 then break end
        cmd(41842)                            -- a stretch marker there
        was = at
      end
    end
  end
  r.SelectAllMediaItems(0, false)
  for _, it in ipairs(list) do r.SetMediaItemSelected(it, true) end
  r.SetEditCurPos(cur, false, false)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, "Bend markers at the transients", 4)
end
local function bend_menu(x, y)
  local none = not items()
  menu({ { "Audio Bend", head = true },
    { "Detect Transients", 42028, false, none }, { "Clear the transients", 42027, false, none }, { "Detection: sensitivity and threshold...", 41208 }, false,
    { "Bend Markers at the transients", markers_at_transients, false, none },
    { "Quantize the Bend Markers", 41846, false, none }, { "Remove all Bend Markers", 41844, false, none }, false,
    { "Slice at the transients...", 40760, false, none }, { "Slice again, as last time", 42951, false, none } }, x, y)
end
-- ---------------------------------------------------------------- the right end, after Studio Pro's
-- Profile = About REAPER (version, licence), Studio Assistant = the Action list (or ReaAssist, in the
-- settings), Transfers = check for a new REAPER, Home = Start, Quick Switch = the open projects.
local function run_script(file)
  local id = r.AddRemoveReaScript(true, 0, HERE .. file, true)
  if id ~= 0 then cmd(id) end
end
local function web(url)
  if r.CF_ShellExecute then r.CF_ShellExecute(url)
  elseif r.GetOS():find("Win") then os.execute('start "" "' .. url .. '"')
  else os.execute('open "' .. url .. '"') end
end
local function setup_menu(x, y)
  menu({ { "Settings", head = true }, { "Preferences...", 40016 }, { "TK Theme Pro settings...", function() run_script("TK_Theme_Pro_Settings.lua") end },
    false, { "Mouse modifiers...", 41356 }, { "Customize menus...", 1528 }, { "Customize toolbars...", 40905 }, false,
    { "About REAPER", 40007 } }, x, y)
end

local function assist_on() return T.get("assist") == "1" and T.reaassist() ~= 0 end
local function help_key() if assist_on() then cmd(T.reaassist()) else cmd(40605) end end
local function help_lit()
  local id = assist_on() and T.reaassist() or 40605
  return r.GetToggleCommandState(id) == 1
end
local function help_tip()
  return (assist_on() and "ReaAssist: ask REAPER questions (AI help, by mbriggs)" or "Action list: type what you want to do, and find it")
    .. "\nRight-click: help"
end
local function help_menu(x, y)
  local has = T.reaassist() ~= 0
  menu({ { "Help", head = true }, { "Action list", 40605, r.GetToggleCommandState(40605) == 1 },
    { has and "ReaAssist" or "ReaAssist (not installed: ReaPack, mbriggs)", has and T.reaassist() or nil, false, not has }, false,
    { "Mouse modifiers and shortcuts", 40308 }, { "Mouse editing help (Info View)", 41345, r.GetToggleCommandState(41345) == 1 }, false,
    { "REAPER User Guide (web)", function() web("https://www.reaper.fm/userguide.php") end },
    { "REAPER forum (web)", function() web("https://forum.cockos.com/forumdisplay.php?f=20") end } }, x, y)
end

local function reapack(name) local id = r.NamedCommandLookup(name) return id ~= 0 and id or nil end
local function exchange_menu(x, y)
  local sync, browse = reapack("_REAPACK_SYNC"), reapack("_REAPACK_BROWSE")
  menu({ { "Transfers", head = true }, { "Check for a new REAPER", 40442 }, false,
    { "Insert media file...", 40018 }, { "Render to disk...", 40015 }, { "Render queue...", 40929 },
    { "Add project to render queue", 41823 }, false,
    { sync and "ReaPack: synchronize packages" or "ReaPack: synchronize packages (needs ReaPack)", sync, false, not sync },
    { "ReaPack: browse packages...", browse, false, not browse } }, x, y)
end

-- projects from the list of recent ones in reaper.ini, and the templates
local function recent_rows()
  local rows, ini = {}, r.get_ini_file()
  local f = io.open(ini)
  if f then
    local inside, list = false, {}
    for line in f:lines() do
      local sec = line:match("^%[(.-)%]")
      if sec then inside = sec == "Recent" elseif inside then
        local n, path = line:match("^recent(%d+)=(.+)$")
        if n then list[#list + 1] = { tonumber(n), path } end
      end
    end
    f:close()
    table.sort(list, function(a, b) return a[1] < b[1] end)
    for _, e in ipairs(list) do
      local g = io.open(e[2])
      if g then
        g:close()
        local path = e[2]
        rows[#rows + 1] = { (path:match("([^\\/]+)%.[Rr][Pp][Pp]$") or path), function() r.Main_openProject(path) end }
        if #rows == 15 then break end
      end
    end
  end
  if #rows == 0 then rows[1] = { "(none)", nil, false, true } end
  return rows
end
local function template_rows()
  local rows, dir = {}, r.GetResourcePath() .. "/ProjectTemplates"
  local function scan(d, depth)
    local k = 0
    while true do
      local f = r.EnumerateFiles(d, k)
      if not f then break end
      if f:lower():match("%.rpp$") then
        local path = d .. "/" .. f
        rows[#rows + 1] = { f:gsub("%.[Rr][Pp][Pp]$", ""), function() r.Main_openProject("template:" .. path) end }
      end
      k = k + 1
    end
    if depth > 0 then
      k = 0
      while true do
        local sub = r.EnumerateSubdirectories(d, k)
        if not sub then break end
        scan(d .. "/" .. sub, depth - 1)
        k = k + 1
      end
    end
  end
  scan(dir, 1)
  if #rows == 0 then rows[1] = { "(none in ProjectTemplates)", nil, false, true } end
  return rows
end
local function home_menu(x, y)
  menu({ { "Start", head = true }, { "New project", 40023 }, { "New project tab", 40859 }, { "New from template", sub = template_rows() },
    false, { "Open project...", 40025 }, { "Recent projects", sub = recent_rows() }, false,
    { "Save", 40026 }, { "Save as...", 40022 }, { "Save new version", 41895 }, false, { "Project settings...", 40021 } }, x, y)
end
-- Studio Pro's Home: the Start window (tools/TK_Theme_Pro_Start.lua)
local START = "TK Theme Pro Start"
local function start_open() return r.GetExtState(START, "open") ~= "" end
local function toggle_start()
  if start_open() then r.SetExtState(START, "close", "1", false) return end
  local id = T.start_id()
  if id ~= 0 then cmd(id) end
end
local function recent_menu(x, y)
  local rows = recent_rows()
  table.insert(rows, 1, { "Recent projects", head = true })
  menu(rows, x, y)
end

local function project_name(p)
  local name = r.GetProjectName(p, "")
  if name == "" then return "(unsaved project)" end
  return (name:gsub("%.[Rr][Pp][Pp]$", ""))
end
local function tabs_menu(x, y)
  local rows, now = { { "Open projects", head = true } }, r.EnumProjects(-1)
  local k = 0
  while true do
    local p = r.EnumProjects(k)
    if not p then break end
    rows[#rows + 1] = { project_name(p) .. (r.IsProjectDirty(p) == 1 and " *" or ""), function() r.SelectProjectInstance(p) end, p == now }
    k = k + 1
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "New project tab", 40859 }
  rows[#rows + 1] = { "Close project tab", 40860 }
  menu(rows, x, y)
end

local function in_strip() return linked and tool == "Arrow" end    -- the blue of the bracket is under it already
local function pick(name, icon, x, tip, t)
  t = t or {}
  if name == "Arrow" or name == "Range" then t.joined = in_strip end
  t.name = name
  t.on, t.tile = t.on or function() return tool == name end, true
  return key(icon, x, 33, function() T.pick(name) end, tip, t)
end
local function toggle_link()
  local on = not linked
  T.set("link", on and "1" or "")
  T.link(on)
  linked = T.linked()
  if linked and tool ~= "Arrow" then T.pick("Arrow") end    -- that is what it is for
end
-- the triangle: Studio Pro's menu; the right button: that, and what the key did before
local TOOL_NAME = { Range = "Range Tool", Split = "Split Tool", Eraser = "Eraser Tool", Pencil = "Paint Tool", Mute = "Mute Tool", Bend = "Bend Tool", Listen = "Listen Tool" }
local TOOL_ICON = { Range = "range", Split = "knife", Eraser = "eraser", Pencil = "pencil", Mute = "mute", Bend = "bend", Listen = "listen" }
local function alt_rows()
  local now, can = T.get("alt", "Range"), r.JS_Mouse_GetState ~= nil
  local rows = { { can and "Select Alternative Tool [Ctrl]" or "Alternative Tool (needs js_ReaScriptAPI)", head = true } }
  for _, n in ipairs(T.NAMES) do
    if n ~= "Arrow" then rows[#rows + 1] = { TOOL_NAME[n], function() T.set("alt", n) end, now == n, not can, icon = TOOL_ICON[n] } end
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "No Alternative Tool (Ctrl as in REAPER)", function() T.set("alt", "none") end, now == "none", not can }
  return rows
end
local function alt_menu(x, y) menu(alt_rows(), x, y) end
local function arrow_menu(x, y)
  local rows = alt_rows()
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Select nothing", function() cmd(40289) cmd(40635) end }
  rows[#rows + 1] = { "Select all items", 40182 }
  menu(rows, x, y)
end
local function arrow_tip()
  local a = r.JS_Mouse_GetState and T.alt()
  return "Arrow: the mouse as you set it in REAPER\n" .. (a and "Hold Ctrl: " .. a .. ", the alternative tool (the triangle chooses it)"
    or "The triangle: an alternative tool, for while Ctrl is held")
end

-- Ctrl held with the arrow, over the arrange view: the alternative tool, until Ctrl is let go. Alt
-- held with another tool: the arrow, until Alt is let go (both as in Studio Pro). Never in the
-- middle of a click or drag; Ctrl+Alt stays REAPER's.
local arrange
local function over_arrange()
  arrange = arrange and r.ValidatePtr(arrange, "HWND*") and arrange or r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
  local x, y = r.GetMousePosition()
  return arrange ~= nil and r.JS_Window_FromPoint(x, y) == arrange
end
local function alternative()
  if not r.JS_Mouse_GetState then return end
  local s = r.JS_Mouse_GetState(1 | 4 | 16)
  if s & 1 ~= 0 then return end
  local ctrl, alt = s & 4 ~= 0 and s & 16 == 0, s & 16 ~= 0 and s & 4 == 0
  if paused then
    if alt and T.current() == "Arrow" then return end
    if T.current() == "Arrow" then T.pick(paused) end    -- another tool picked meanwhile: that one stays
    paused = nil
    return true
  end
  if held then
    if ctrl and T.current() == held then return end
    if T.current() == held then T.pick("Arrow") else spent = ctrl end    -- Esc or another tool meanwhile
    held = nil
    return true
  end
  if alt then
    local now = T.current()
    if now ~= "Arrow" and over_arrange() then
      paused = now
      T.pick("Arrow")
      return true
    end
    return
  end
  if not ctrl then spent = nil return end
  local a = not spent and T.alt()
  if a and T.current() == "Arrow" and over_arrange() then
    T.pick(a)
    held = a
    return true
  end
end
local function range_menu(x, y)
  local now = T.get("range", "area")
  local function kind(text, k) return { text, function()
    local was = T.current() == "Range"
    T.set("range", k)
    if was then T.pick("Arrow") end
    T.pick("Range")
  end, now == k } end
  menu({ kind("Dragging selects an area", "area"), kind("Dragging selects items", "items"), kind("Dragging selects time", "time"), false,
    { "Time selection around the selected items", 40290, false, not items() } }, x, y)
end
local function pencil_menu(x, y)
  local rows, now = {}, T.get("pencil", "1")
  for _, l in ipairs({ { "1", "New items of 1 bar" }, { "2", "2 bars" }, { "4", "4 bars" }, { "8", "8 bars" }, { "grid", "One step of the grid" } }) do
    rows[#rows + 1] = { l[2], function() T.set("pencil", l[1]) end, now == l[1] }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "New MIDI item in the time selection", 40214 }
  menu(rows, x, y)
end
-- what the key did before it was a tool, for everything that is selected
local function once(...)
  local all = { ... }                         -- { text, command, true = needs selected items }
  return function(x, y)
    local rows = {}
    for i, a in ipairs(all) do rows[i] = { a[1], a[2], false, a[3] and not items() } end
    menu(rows, x, y)
  end
end
local ESC = "\nAgain, or Esc: back to the arrow" .. (r.JS_Mouse_GetState and "\nHold Alt: the arrow for a moment" or "")

-- ---------------------------------------------------------------- your own buttons

local function own_edit(i)                    -- the window: text, action, picture
  if not r.ImGui_CreateContext then           -- without ReaImGui only the text
    local ok, text = r.GetUserInputs(TITLE, 1, "Text on the button:,extrawidth=120", OWN.list[i].text)
    if ok then OWN.list[i].text = text OWN.save() OWN.rev = nil end
    return
  end
  r.SetExtState(EXT, "own_edit", tostring(i), false)
  if (tonumber(r.GetExtState(EXT, "own_open")) or -9) < now() - 1 then run_script("tools/TK_Theme_Pro_Button.lua") end
end
local function own_add()
  if #OWN.list >= OWN.MOST then return end
  if not OWN.ask() then r.ShowMessageBox("This needs a newer REAPER.", TITLE, 0) end
end
local function own_do(go) return function(...) go(...) OWN.rev = nil end end    -- rev: the bar looks again
-- where their box stands: after the box that starts there (in GROUPS)
local OWN_AT = { { "left", "Left of the tools", 5 }, { "tools", "Right of the tools", 351 }, { "snap", "Right of Snap", 655 },
  { "right", "At the right, after the Scratch Pad", 1476 } }
local function own_at_rows()
  local rows, at = {}, T.get("own_at", "right")
  for k, a in ipairs(OWN_AT) do rows[k] = { a[2], own_do(function() T.set("own_at", a[1]) end), at == a[1] } end
  return rows
end
local function own_menu(i)
  return function(x, y)
    menu({ { OWN.list[i].text, head = true }, { "Edit: text, action, picture...", function() own_edit(i) end }, false,
      { "Move to the left", own_do(function() OWN.move(i, -1) end), false, i == 1 },
      { "Move to the right", own_do(function() OWN.move(i, 1) end), false, i == #OWN.list }, false,
      { "Place of your own buttons", sub = own_at_rows() },
      { "Add a button...", own_add }, { "Remove this button", own_do(function() OWN.remove(i) end) } }, x, y)
  end
end
local own_out = {}                            -- the numbers of those there was no room for
local function own_more(x, y)
  local rows, edit = { { "More of your own buttons", head = true } }, {}
  for k, i in ipairs(own_out) do
    local b = OWN.list[i]
    rows[k + 1] = { b.text, function() OWN.run(b) end, OWN.on(b), OWN.id(b) == 0 }
    edit[k] = { b.text, function() own_edit(i) end }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Edit", sub = edit }
  rows[#rows + 1] = { "Add a button...", own_add }
  menu(rows, x, y)
end
local OWN_BOX = { 1536, 1536, els = {} }
local function own_width(b)                   -- in pixels of the measured bar
  local pic = OWN.image(b.icon, scale, C.light)
  if pic then return math.max(34, math.min(96, 30 * pic.w / pic.h + 4)) end
  gfx.setfont(2)
  return math.max(34, math.min(112, math.ceil(gfx.measurestr(b.text) / scale) + 14))
end
-- the box in this much room: as many as fit, the rest under a triangle
local OWN_LEAST = 22
local function own_place(room)
  local list, els, x = OWN.list, {}, OWN_BOX[1] + 2
  local all, last = 4, OWN_BOX[1] + room - 2
  for _, b in ipairs(list) do b.w = own_width(b) all = all + b.w end
  if all > room then last = last - 18 end
  own_out = {}
  for i, b in ipairs(list) do
    if #own_out > 0 or x + b.w > last then own_out[#own_out + 1] = i
    else
      els[#els + 1] = { own = b, x = x + b.w / 2, w = b.w, act = function() OWN.run(b) end, menu = own_menu(i),
        on = function() return OWN.on(b) end, use = function() return OWN.id(b) ~= 0 end,
        tip = function()
          local title = OWN.title(b)
          return (title and (title:find(b.text, 1, true) and title or b.text .. "\n" .. title) or b.text .. "\nThis action is not there any more")
            .. "\nDrag: another place; right-click: edit, move, remove"
        end }
      x = x + b.w
    end
  end
  if #own_out > 0 then
    els[#els + 1] = { arrow = true, x = x + 9, w = 18, act = own_more, menu = own_more, tip = "More of your own buttons" }
    x = x + 18
  end
  OWN_BOX.els, OWN_BOX[2] = els, x + 2
end

-- drop: the order in which a narrow bar loses its boxes (1 first); none: always there
-- name: can be hidden, in the menu of the bar
local GROUPS = {
  { 5, 244, side = "l", drop = 7, name = "Last touched parameter", els = {
    key("auto", 24, 28, edit_automation, auto_tip, { on = env_shown, use = can_automate, menu = auto_menu, tile = 28 }),
    key("hand", 51, 24, open_fx, "Drag to a track: show its volume or pan automation (a plug-in's parameter: on its own track)\nClick: open its plug-in, or the FX chain of the track", { carry = over_track, drop = drop_hand }),
    { param = true, x = 153, w = 174, menu = param_menu, tip = "Last touched parameter\nDrag up or down, or turn the wheel (Ctrl: finer)\nDouble-click: type a value; Alt+click: volume to 0 dB, pan to the centre" },
  } },
  { 351, 648, els = {
    key("bracket", 364.5, 22, toggle_link, "Link Arrow and Range Tools\nOn: with the arrow, drag in the top half of an item to select a range; the bottom half moves it",
      { on = function() return linked end, link = 443 }),
    pick("Arrow", "arrow", 391.5, arrow_tip, { menu = arrow_menu, corner_menu = alt_menu, corner = true }),
    pick("Range", "range", 426, "Range: drag over the tracks to select an area\nRight-click: select items or time instead" .. ESC,
      { menu = range_menu, on = function() return tool == "Range" or linked and tool == "Arrow" end }),
    pick("Split", "knife", 458.5, "Split: click an item to cut it there" .. ESC, { menu = once({ "Split at the cursor", 40012 }, { "Split at the time selection", 40061 }) }),
    pick("Eraser", "eraser", 492.5, "Eraser: click an item to remove it (one of the selected: all of them)\nDrag: remove every item the mouse goes over" .. ESC, { menu = once({ "Remove the selected items", 40006, true }) }),
    pick("Pencil", "pencil", 527.5, "Pencil: click an empty place on a track for a new MIDI item, or drag for its length\nRight-click: the length of a click" .. ESC, { menu = pencil_menu, corner = true }),
    pick("Mute", "mute", 562, "Mute: click an item to mute or unmute it (one of the selected: all of them)\nDrag: the same for every item the mouse goes over" .. ESC, { menu = once({ "Mute or unmute the selected items", 40175, true }, { "Unmute all items", 40870 }) }),
    pick("Bend", "bend", 594, "Bend: click an audio item to put a stretch marker there" .. ESC,
      { menu = once({ "Stretch marker at the cursor", 41842, true }, { "Stretch markers to the grid", 41846, true }, { "Remove all stretch markers", 41844, true }) }),
    pick("Listen", "listen", 628, "Listen: press and hold on a track to hear only that track, from there; let go to stop" .. ESC, { menu = once({ "Play only the selected items", 43354, true }) }),
  } },
  { 655, 1129, els = {
    key("transient", 674, 34, bend_menu, "Audio Bend: transients, Bend Markers (REAPER's stretch markers) and slices\nRight-click: slice at the transients (dynamic split)...",
      { menu = function() cmd(40760) end }),
    key("silence", 708.5, 34, 40315, "Strip Silence: remove what is quiet from the selected items...\nRight-click: the same with REAPER's dynamic split", { use = items, menu = once({ "Strip silence...", 40315, true }, { "Dynamic split (gate)...", 40760, true }) }),
    key("q", 742, 34, toggle_panel, "Quantize panel: note value, Swing, Start, End, Velocity, Range, presets\nRight-click: Quantize, 50 %, Restore Timing\n(The actions are in the action list: TK Theme Pro Quantize Now, 50, Restore Timing)",
      { on = panel_open, tile = true, menu = q_menu }),
    toggles("hat", 777, 36, G.swing, "Swing in the Quantize value", { on = G.swings }),
    key("iq", 820, 36, toggle_auto, "Auto: a new Quantize value quantizes the notes selected in the MIDI editor\nRight-click: input quantize for recording", { on = auto, tile = true, menu = iq_menu }),
    { line = true, x = 800 }, { line = true, x = 844 }, { line = true, x = 927 }, { line = true, x = 1008 },
    list("Quantize", 886, 80, 907.5, G.name, grid_menu, "The note value the Q key moves things to\nWheel: finer or coarser", G.step),
    list("Timebase", 968, 78, 991.5, base_name, base_menu, "Units of the ruler"),
    list("Snap", 1050, 80, 1083, G.snap, snap_menu, "What things stick to while you drag: lines that follow the zoom, bars, the Quantize value or frames"),
    toggles("snap", 1110, 34, 1157, "Snap on or off", { menu = snap_menu }),
  } },
  { 1136, 1283, drop = 6, name = "Ripple, Autoscroll and Auto Zoom", els = {
    toggles("ripple", 1155, 34, 1162, "Ripple Edit: remove something and what follows moves up; put something in and what follows makes room\nRight-click: per track or all tracks",
      { menu = ripple_menu, on = function() return not on(40309) end }),
    key("follow", 1192, 34, V.toggle_scroll, function() return "Autoscroll (" .. V.SCROLLS[({ turn = 1, center = 2, left = 3 })[V.scroll_mode()]][2] .. "): the view follows the play cursor\nTriangle or right-click: Turn Over, Continuous Center, Continuous Left" end,
      { on = V.scrolling, tile = true, menu = scroll_menu, corner = true }),
    key("centre", 1228, 34, V.toggle_cfe, "Cursor Follows Edit Position: the cursor goes to the start of what you select\nRight-click: items, notes, time selection",
      { on = V.cfe, tile = true, menu = cfe_menu }),
    key("fit", 1264, 34, V.toggle_auto_zoom, "Auto Zoom: everything stays in view, also after changes; zooming by hand turns it off\nTriangle or right-click: vertical, horizontal or full, and the zoom commands",
      { on = V.auto_zoom, tile = true, menu = fit_menu, corner = true }),
  } },
  { 1290, 1365, drop = 3, name = "Overview and Info View", els = {
    toggles("chip", 1310, 34, 40268, "Overview: the whole project, with a box for what is in view; drag or click it to go there (REAPER's navigator; dock it above the arrangement if you like)\nRight-click: routing matrix",
      { menu = once({ "Overview (navigator)", 40268 }, { "Routing matrix", 40251 }) }),
    toggles("help", 1346, 32, 41345, "Info View: what the mouse does where it is, with which keys (REAPER's mouse editing help, below the track panels)"),
  } },
  { 1372, 1411, drop = 2, name = "Video", els = { toggles("film", 1391.5, 34, 50125, "Video window") } },
  { 1418, 1469, drop = 4, name = "Clip launcher", els = {
    key("pads", 1437, 34, function(x, y) if L.there() then L.toggle() else L.menu(x, y) end end, "Clip launcher (of TK Theme Bit)", { menu = L.menu, on = L.open, tile = true, faint = function() return not L.there() end }),
    { arrow = true, x = 1460.5, w = 13, act = L.menu, tip = "Clip launcher" },
  } },
  { 1476, 1529, drop = 5, name = "Scratch Pad", els = {
    key("list", 1497, 34, toggle_scratch, "Scratch Pad: keep ideas (items) for later, in a window of its own; drag items in and out\nRight-click: new tracks",
      { menu = track_menu, on = scratch_open, tile = true }),
    { arrow = true, x = 1520.5, w = 13, act = scratch_menu, tip = "Scratch Pads: choose, add, delete; selected items in" },
  } },
  OWN_BOX,
  { 1715, 1757, side = "r", ball = true, drop = 1, name = "About and settings", els = { key("user", 1736, 36, 40007,
    "About REAPER: version, licence, who it is registered to\nRight-click: preferences and settings", { menu = setup_menu }) } },
  { 1767, 1914, side = "r", drop = 1, name = "Help, Transfers, Start and projects", els = {
    key("pick", 1787, 35, help_key, help_tip, { on = help_lit, menu = help_menu }),
    key("sync", 1823, 35, 40442, "Check for a new version of REAPER\nRight-click: bring in media, render, ReaPack", { menu = exchange_menu }),
    key("home", 1859, 35, toggle_start, "Start: new, open, templates, recent projects (pin them), all your projects, your setup\nRight-click: the Start menu (quick)",
      { menu = home_menu, on = start_open }),
    key("page", 1895, 35, tabs_menu, "Open projects: switch to another project tab\nRight-click: project bay", { menu = once({ "Project bay", 41157 }) }),
  } },
}

-- ---------------------------------------------------------------- scale and places

local hidden = {}                             -- the boxes taken out by name, kept as "|name|name|"
for n in T.get("hidden", ""):gmatch("[^|]+") do hidden[n] = true end
local width                                   -- the window's when the boxes got their places; nil: do it again
local function hide(name)
  hidden[name] = not hidden[name] or nil
  local t = {}
  for _, g in ipairs(GROUPS) do if hidden[g.name] then t[#t + 1] = g.name end end
  T.set("hidden", table.concat(t, "|"))
  width = nil
end
local function dpi() return (tonumber((select(2, r.ThemeLayout_GetLayout("tcp", -3)))) or 256) / 256 end
local function load_scale()
  local s = dpi()
  if s == scale and sheet then return false end
  scale, sheet = s, nil
  for _, n in ipairs({ 100, 125, 150, 200 }) do sheet = sheet or (n >= s * 100 - 1 and n) end
  sheet = sheet or 200
  OWN.forget()
  map, fscale = MAP[sheet], s * 100 / sheet   -- fscale: 1 at the four usual scales
  gfx.loadimg(1, HERE .. "toolbar/" .. sheet .. ".png")
  if C.pictures and (gfx.loadimg(2, C.pictures .. sheet .. "box.png") < 0 or gfx.loadimg(3, C.pictures .. sheet .. "ink.png") < 0) then C.pictures = nil end
  for i, f in ipairs({ { 14 }, { 15 }, { 15, "b" }, { 14, "b" } }) do
    gfx.setfont(i, "Arial", math.floor(f[1] * s + 0.5), f[2] and f[2]:byte() or 0)
  end
  return true
end

local WIDE, HIGH, GAP, LAST = 1919, 40, 7, 7
local function px(v) return math.floor(v * scale + 0.5) end
-- Studio Pro's bar ends in a dark band of 9 px (1 + 7 + 1); a low docker gets less of it, never the boxes
local function band() return math.max(0, math.min(px(9), gfx.h - px(HIGH) - 2)) end

-- where each box goes in a window this wide: g.dx, or g.hide
local function own_put()                      -- the box in its place in the row
  local at, from = T.get("own_at", "right"), nil
  for _, a in ipairs(OWN_AT) do if a[1] == at then from = a[3] end end
  for i, g in ipairs(GROUPS) do if g == OWN_BOX then table.remove(GROUPS, i) break end end
  for i, g in ipairs(GROUPS) do if g[1] == (from or 1476) then table.insert(GROUPS, i + 1, OWN_BOX) break end end
end
local function place(width)
  local room = width / scale
  own_put()
  OWN_BOX[2] = OWN_BOX[1] + OWN_LEAST
  local function gone(g, level) return g == OWN_BOX and #OWN.list == 0 or g.drop and g.drop <= level or hidden[g.name] end
  local function need(level)
    local sum = 10 - GAP
    for _, g in ipairs(GROUPS) do if not gone(g, level) then sum = sum + g[2] - g[1] + GAP end end
    return sum
  end
  local level = 0
  while level < LAST and need(level) > room do level = level + 1 end
  -- your own buttons get what is left, but the bar keeps its other boxes
  own_place(OWN_LEAST + math.max(0, room - need(level) - 3))
  local left, right, mid, w = 5, room - 5, {}, -GAP
  for i = #GROUPS, 1, -1 do
    local g = GROUPS[i]
    g.hide = gone(g, level)
    if not g.hide and g.side == "r" then
      g.dx = math.min(right + (right < room - 5 and GAP - 10 or 0), room - 5) - g[2]
      right = g[1] + g.dx - GAP
    end
  end
  for _, g in ipairs(GROUPS) do if not g.hide then
    if g.side == "l" then g.dx, left = 0, g[2] + GAP
    elseif not g.side then mid[#mid + 1], w = g, w + g[2] - g[1] + GAP end
  end end
  -- the middle ones keep their distances: where they were measured, or as near as it goes
  local before = mid[1] == OWN_BOX and OWN_BOX[2] - OWN_BOX[1] + GAP or 0      -- at the left: the tools stay where they were
  local x = math.max(left, math.min(right - w, 351 + (room - WIDE) / 2 - before))
  for _, g in ipairs(mid) do g.dx, x = x - g[1], x + g[2] - g[1] + GAP end
end

-- ---------------------------------------------------------------- drawing

local function ink(hex) gfx.set((hex >> 16) / 255, ((hex >> 8) & 255) / 255, (hex & 255) / 255, 1) end
-- which picture has it: 1 the bar's own (the white on blue is the same in every look), 2 the
-- boxes and the blue keys and 3 the icons of another look
local function sheet_of(name, on_blue)
  if not C.pictures or on_blue then return 1 end
  return BOXES[name] and 2 or 3
end
local function blit(name, x, y, w, h, on_blue)
  local m = map[name]
  gfx.blit(sheet_of(name, on_blue), 1, 0, m[1], m[2], m[3], m[4], x, y, w or math.floor(m[3] * fscale + 0.5), h or math.floor(m[4] * fscale + 0.5))
end
local function centred(name, cx, cy, on_blue)
  local m = map[name]
  blit(name, math.floor(cx * scale - m[3] * fscale / 2 + 0.5), math.floor(cy - m[4] * fscale / 2 + 0.5), nil, nil, on_blue)
end
-- a picture with corners that keep their size
local function sliced(name, x, y, w, h, corner)
  local m, c = map[name], px(corner)
  local s, from = math.floor(c / fscale + 0.5), sheet_of(name)
  local X = { { 0, s, 0, c }, { s, m[3] - 2 * s, c, w - 2 * c }, { m[3] - s, s, w - c, c } }
  local Y = { { 0, s, 0, c }, { s, m[4] - 2 * s, c, h - 2 * c }, { m[4] - s, s, h - c, c } }
  for _, a in ipairs(X) do for _, b in ipairs(Y) do
    if a[4] > 0 and b[4] > 0 then gfx.blit(from, 1, 0, m[1] + a[1], m[2] + b[1], a[2], b[2], x + a[3], y + b[3], a[4], b[4]) end
  end end
end
local function shorten(text, w)
  if gfx.measurestr(text) <= w then return text end
  while text ~= "" and gfx.measurestr(text .. "...") > w do text = text:sub(1, (utf8.offset(text, -1) or #text) - 1) end
  return text .. "..."
end
local function say(text, x, y, align, w)      -- y: the middle of the capitals
  text = shorten((tostring(text or ""):gsub("%c", " ")), w)
  local tw, th = gfx.measurestr(text)
  gfx.x, gfx.y = math.floor(x - tw * align + 0.5), math.floor(y - th / 2 + 0.5)
  gfx.drawstr(text)
end

local hot                                     -- the element under the mouse
local function draw()
  local b = band()
  local cy = math.floor((gfx.h - b) / 2)
  local bh = math.min(px(HIGH), gfx.h - b - 1)
  local top = cy - math.floor(bh / 2)
  local row = math.min(px(8), math.floor(bh / 4))
  local th = math.min(px(34), bh - 2)
  local function tile(name, cx, w) sliced(name, math.floor((cx - w / 2) * scale + 0.5), cy - math.floor(th / 2), px(w), th, 7) end
  ink(C.bar)
  gfx.rect(0, 0, gfx.w, gfx.h)
  if b > 0 then
    ink(C.band) gfx.rect(0, gfx.h - b, gfx.w, b)
    ink(C.band_top) gfx.rect(0, gfx.h - b, gfx.w, 1)
    if b > 2 then ink(C.band_foot) gfx.rect(0, gfx.h - 1, gfx.w, 1) end
  end
  for _, g in ipairs(GROUPS) do if not g.hide then
    local x0, x1 = px(g[1] + g.dx), px(g[2] + g.dx)
    if g.ball then
      local d = math.min(px(42), gfx.h - band())
      blit("ball", math.floor((x0 + x1 - d) / 2), cy - math.floor(d / 2), d, d)
    else sliced("box", x0, top, x1 - x0, bh, 9) end
    for _, e in ipairs(g.els) do
      local x = e.x + g.dx
      local lit, over, useless = e.on and e.on(), hot == e, e.use and not e.use() or e.faint and e.faint()
      if e.line then
        ink(C.line)
        gfx.rect(px(x), top + px(3), 1, bh - px(6))
      elseif e.pic then centred(e.pic, x, cy)
      elseif e.link then                      -- lit with the arrow: one blue tile up to the end of the range key
        local a, b = x - e.w / 2, in_strip() and e.link + g.dx or x + e.w / 2
        if lit then tile(over and b == x + e.w / 2 and "tile_hover" or "tile", (a + b) / 2, b - a) end
        if over then tile(lit and "tile_hover" or "glow", x, e.w) end
        centred(e.icon, x, cy, lit)
      elseif e.icon then
        if lit and e.tile and not (e.joined and e.joined() and not over) then tile(over and "tile_hover" or "tile", x, math.min(e.w, e.tile == true and 34 or e.tile))
        elseif over and not useless and not g.ball then tile("glow", x, e.w) end
        -- light: what has nothing to work on is the same icon, only softer
        gfx.a = C.light and useless and 0.8 or 1
        centred(e.icon .. (useless and (C.light and "" or "_off") or lit and "_on" or over and "_hover" or ""), x, cy, lit and e.tile)
        gfx.a = 1
        if e.corner then centred(lit and "corner_on" or "corner", x + 10.5, cy + math.floor(th / 2) - px(6.5), lit and e.tile) end
        if e.name and not lit and e.name == T.alt() and (tool == "Arrow" or held) and r.JS_Mouse_GetState then    -- the alternative tool
          ink(0x0B89FF)
          gfx.rect(px(x - 7), cy + math.floor(th / 2) - px(4), px(14), math.max(2, px(2)))
        end
      elseif e.own then
        if lit then tile(over and "tile_hover" or "tile", x, e.w) elseif over and not useless then tile("glow", x, e.w) end
        local pic = OWN.image(e.own.icon, scale, C.light and not lit)
        gfx.a = useless and 0.35 or 1
        if pic then
          local k = math.min(px(30) / pic.h, px(e.w - 2) / pic.w)
          local iw, ih = math.floor(pic.w * k + 0.5), math.floor(pic.h * k + 0.5)
          gfx.blit(pic.n, 1, 0, (pic.parts == 3 and (lit and 2 or over and 1) or 0) * pic.w, 0, pic.w, pic.h,
            math.floor(x * scale - iw / 2 + 0.5), math.floor(cy - ih / 2 + 0.5), iw, ih)
        else
          gfx.setfont(2)
          ink(lit and 0xFFFFFF or over and C.value or C.text)
          gfx.a = useless and 0.35 or 1
          say(e.own.text, x * scale, cy, 0.5, px(e.w - 8))
        end
        gfx.a = 1
      elseif e.arrow then centred(over and "drop_hover" or "drop", x, cy)
      elseif e.label then
        if over then tile("glow", x, e.w) end
        local mid = e.drop + g.dx - 29
        gfx.setfont(1)
        ink(C.text)
        say(e.label, px(mid), cy - row, 0.5, px(64))
        gfx.setfont(2)
        ink(C.value)
        say(e.value(), px(mid), cy + row, 0.5, px(52))
        centred(over and "drop_hover" or "drop", e.drop + g.dx, cy + row)
      elseif e.param then
        if over then tile("glow", x, e.w) end
        local a, b = px(67 + g.dx), px(227 + g.dx)
        ink(C.value)
        gfx.setfont(3)
        say(P.name, a, cy - row, 0, b - a)
        gfx.setfont(4)
        say(P.value, b, cy + row, 1, px(80))
        say(P.where, a, cy + row, 0, b - a - px(8) - math.min(px(80), (gfx.measurestr(P.value))))
        centred("drop_hover", 234 + g.dx, cy + row)
      end
    end
  end end
  gfx.update()
end

-- everything the picture depends on, as one text
local function picture()
  local t = { gfx.w, gfx.h, scale, P.name, P.where, P.value, P.kind, T.alt() or "" }
  for _, g in ipairs(GROUPS) do
    t[#t + 1] = g.hide and "-" or g.dx or ""
    for _, e in ipairs(g.els) do
    if e.on then t[#t + 1] = e.on() and 1 or 0 end
    if e.use then t[#t + 1] = e.use() and 1 or 0 end
    if e.faint then t[#t + 1] = e.faint() and 1 or 0 end
    if e.value then t[#t + 1] = e.value() end
    end
  end
  for i, v in ipairs(t) do t[i] = tostring(v) end
  return table.concat(t, "\1")
end

-- ---------------------------------------------------------------- docking

-- A docker at the top with nothing in it, so that the bar never becomes a tab next to another
-- window. Without js_ReaScriptAPI there is no telling: nil, and the bar starts in its own window.
local function free_top()
  if not (r.JS_Window_ListAllChild and r.JS_Window_HandleFromAddress) then return nil end
  local taken = {}
  local _, all = r.JS_Window_ListAllChild(r.GetMainHwnd())
  for a in (all or ""):gmatch("[^,]+") do
    local h = r.JS_Window_HandleFromAddress(a)
    local d = h and r.DockIsChildOfDock(h) or -1
    -- every docker has these two of its own
    if d >= 0 and r.JS_Window_GetTitle(h) ~= "REAPER_dock" and r.JS_Window_GetClassName(h) ~= "WDLTabCtrl" then taken[d] = true end
  end
  for i = 0, 15 do if r.DockGetPosition(i) == 2 and not taken[i] then return i end end
end

local function main_menu(x, y)
  local dock = math.floor(gfx.dock(-1))
  local boxes = {}
  for _, g in ipairs(GROUPS) do if g.name then boxes[#boxes + 1] = { g.name, function() hide(g.name) end, not hidden[g.name] } end end
  local rows = { { "Add a button...", own_add, false, #OWN.list >= OWN.MOST }, { "Show in the bar", sub = boxes }, false,
    { "In a window of its own", function() gfx.dock(0) end, dock & 1 == 0 } }
  for i = 0, 15 do
    local at = r.DockGetPosition(i)
    if at == 2 or dock == 1 | i << 8 then
      rows[#rows + 1] = { ("Docker %d%s"):format(i + 1, at == 2 and " (top)" or ""), function() gfx.dock(1 | i << 8) end, dock == 1 | i << 8 }
    end
  end
  if #OWN.list > 0 then table.insert(rows, 3, { "Place of your own buttons", sub = own_at_rows() }) end
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Studio Pro layout", function() T.layout() end }
  rows[#rows + 1] = { "Back to my layout", function() T.layout(true) end, false, not T.layout_kept() }
  rows[#rows + 1] = false
  rows[#rows + 1] = { "Start with REAPER", function()
    local ok, why = PAL.set_at_start(not PAL.at_start("bar"), "bar")
    if not ok then r.ShowMessageBox(why, TITLE, 0) end
  end, PAL.at_start("bar") }
  rows[#rows + 1] = { "Close", function() r.SetExtState(EXT, "quit", "1", false) end }
  menu(rows, x, y)
end

-- ---------------------------------------------------------------- the mouse

local function find(x, y)
  if x < 0 or y < 0 or x >= gfx.w or y >= gfx.h then return nil end
  for _, g in ipairs(GROUPS) do if not g.hide then
    for _, e in ipairs(g.els) do
      if e.w then
        local a = px(e.x + g.dx - e.w / 2)
        if x >= a and x < a + px(e.w) then return e, g end
      end
    end
  end end
end

local tip_at, tip_shown = 0, nil
local function tooltip(e)
  local text = e and e.tip
  if type(text) == "function" then text = text() end
  if text == tip_shown then return end
  if not text then
    r.TrackCtl_SetToolTip("", 0, 0, true)
    tip_shown = nil
  elseif now() >= tip_at then
    local x, y = r.GetMousePosition()
    r.TrackCtl_SetToolTip(text, x + 12, y + 22, true)
    tip_shown = text
  end
end

local clicked_at = -9                         -- the last click on the parameter: two make a double click
local last_cap, down, drag = 0, nil, nil      -- down: what was pressed; drag: the parameter being moved
local carry                                   -- the hand on its way to a track
local carry_tip
local function carry_on(e)                    -- the text and the pointer go along with the mouse
  local ok, text = e.carry()
  local x, y = r.GetMousePosition()
  local at = x .. "," .. y .. text
  if at ~= carry_tip then
    r.TrackCtl_SetToolTip(text, x + 16, y + 22, true)
    carry_tip, tip_shown = at, text
  end
  if r.JS_Mouse_LoadCursor then r.JS_Mouse_SetCursor(r.JS_Mouse_LoadCursor(ok and 32649 or 32648)) end
end
local shift                                   -- one of your own buttons on its way to another place
local function shift_to(x)
  local els, at = OWN_BOX.els, nil
  for i, e in ipairs(els) do if e.own == shift then at = i end end
  if not at then return end
  local e, by = els[at], 0
  local after, before = els[at + 1], els[at - 1]
  -- over the next one only when the mouse is on the button again there, or wide and narrow ones would jump to and fro
  local m = x / scale - OWN_BOX.dx
  if after and after.own and m > e.x - e.w / 2 + math.max(e.w, after.w) then by = 1
  elseif before and m < before.x - before.w / 2 + math.min(e.w, before.w) then by = -1 end
  if by ~= 0 then
    local list = OWN.list                     -- the first ones are those in the box
    list[at], list[at + by] = list[at + by], list[at]
    place(gfx.w)
    hot = OWN_BOX.els[at + by]
    shift_to(x)
  end
end
local function mouse()
  if pending or swallow then                  -- a menu is open, or the press that closed it is still down
    last_cap, gfx.mouse_wheel = gfx.mouse_cap, 0
    if not pending and gfx.mouse_cap & 3 == 0 then swallow = nil end
    return false
  end
  local cap, x, y = gfx.mouse_cap, gfx.mouse_x, gfx.mouse_y
  local flags = math.floor(gfx.getchar(65536))
  local inside = flags & 1 == 0 or flags & 8 ~= 0
  local e, g
  if inside then e, g = find(x, y) end
  if drag then e, g = drag.e, drag.g end
  if shift then
    if cap & 1 ~= 0 then shift_to(x) else shift, down = nil, nil OWN.save() end
    last_cap = cap
    return not shift
  elseif down and down.e and down.e.own and cap & 1 ~= 0 and math.abs(x - down.x) > px(6) then
    shift, hot = down.e.own, down.e
    tooltip(nil)
    return false
  end
  if e ~= hot and not (down and cap & 1 ~= 0) then
    hot, tip_at = e, now() + 0.6
    tooltip(nil)
  end
  if down and down.e and down.e.carry and cap & 1 ~= 0 and (carry or math.abs(x - down.x) + math.abs(y - down.y) > 5) then
    carry = down.e
    carry_on(carry)
  else tooltip(cap == 0 and hot or nil) end

  -- menus open under the key they belong to
  local function under() return px(e.x + g.dx - e.w / 2), gfx.h end
  local left, was = cap & 1 ~= 0, last_cap & 1 ~= 0
  local right, rwas = cap & 2 ~= 0, last_cap & 2 ~= 0
  last_cap = cap
  local done
  if left and not was then
    if inside then down = { e = e, x = x, y = y } end
    if inside and e and e.param and cap & 16 ~= 0 then reset_param() down = nil
    elseif inside and e and e.param then drag = { e = e, g = g, y = y, at = now() } end
  elseif left and drag then
    local by = drag.y - y
    if by ~= 0 and P.track then
      move_param(cap & 4 ~= 0 and by / 5 or by)
      drag.y, drag.moved = y, true
      read_param()
    end
  elseif was and not left and down then
    local e0, moved, at = down.e, drag and drag.moved, drag and drag.at
    local carried = carry
    down, drag, carry, carry_tip = nil, nil, nil, nil
    if moved then finish_param()
    elseif carried and not (inside and e == e0) then
      tooltip(nil)
      if not inside then carried.drop() end
    elseif e0 and e0 == e and not (e.use and not e.use()) then
      if e.param and x < px(226 + g.dx) then
        if at - clicked_at < 0.5 then clicked_at = -9 type_param() else clicked_at = at end
      elseif e.param or e.corner and x >= px(e.x + g.dx + 6) and y > (gfx.h - band()) / 2 + px(5) then (e.corner_menu or e.menu)(under())
      elseif type(e.act) == "number" then cmd(e.act)
      else e.act(under()) end
    end
    done = true
  elseif right and not rwas and inside and not left then
    if e and e.menu then e.menu(under()) elseif not e then main_menu(x, y) end
    done = true
  end
  if gfx.mouse_wheel ~= 0 then
    local by = gfx.mouse_wheel / 120
    gfx.mouse_wheel = 0
    if e and e.param and P.track then
      move_param(by * (cap & 4 ~= 0 and 0.8 or 4))
      read_param()
      finish_param()
    elseif e and e.wheel then e.wheel(by) end
    done = true
  end
  if done then
    last_cap = gfx.mouse_cap
    if not pending then r.SetCursorContext(1) end    -- the keyboard back to the arrange view (a menu keeps it)
  end
  return done
end

-- ---------------------------------------------------------------- the loop

local function quit()
  OWN.stop()
  if pending then r.SetExtState(MENU, "close", "1", false) end
  if T.current() ~= "Arrow" then T.pick("Arrow") end
  T.link(false)                               -- the mouse as it was; it comes back with the bar
  local dock, x, y, w, h = gfx.dock(-1, 0, 0, 0, 0)
  if sheet and w > 0 then r.SetExtState(EXT, "place", ("%d %d %d %d %d"):format(dock, x, y, w, h), true) end
  r.DeleteExtState(EXT, "alive", false)
  r.DeleteExtState(EXT, "quit", false)
  if started and r.set_action_options then r.set_action_options(8) end
end

local next_at, shown, hot_shown = 0, nil, nil
local function loop()
  if gfx.getchar() == -1 or r.GetExtState(EXT, "quit") ~= "" then
    quit()
    return gfx.quit()
  end
  if watch then PAL.watch() end
  local dock_to = r.GetExtState(EXT, "dock_to")          -- asked by the Studio Pro layout (tools/TK_Theme_Pro_Layout.lua)
  if dock_to ~= "" then r.DeleteExtState(EXT, "dock_to", false) gfx.dock(tonumber(dock_to) or 0) end
  if r.GetExtState(EXT, "own_add") ~= "" then r.DeleteExtState(EXT, "own_add", false) own_add() end    -- from the settings
  local id = OWN.answer()
  if id then own_edit(OWN.add(id)) width = nil end
  if OWN.changed() then OWN.load() OWN.forget() width = nil end
  if not width then                           -- the first time: places first, the mouse may be here already
    load_scale()
    read_param()
    width = gfx.w
    place(width)
    next_at, shown = 0, nil
  end
  if alternative() then next_at = 0 end
  if menu_answer() then next_at = 0 end
  T.tick()                                    -- a drag with a tool (tools/tools.lua)
  V.tick()                                    -- Autoscroll left, Cursor Follows Edit Position, Auto Zoom (tools/view.lua)
  local acted, t = mouse(), now()
  if acted or drag or t >= next_at then
    next_at = t + 0.1
    r.SetExtState(EXT, "alive", tostring(t), false)
    if r.GetExtState(LOOK.EXT, "rev") ~= look_rev then dress() sheet = nil end
    if load_scale() then shown, width = nil, nil end
    if not drag and not carry then read_param() end
    tool = T.current()
    linked = T.linked()
    if not linked and T.get("link") then T.set("link", "") end    -- taken away in the preferences
    G.watch()
    auto_watch()
    if gfx.w ~= width then width = gfx.w place(width) end
    local want = picture()
    if want ~= shown then shown, hot_shown = want, false end
  end
  if hot ~= hot_shown then
    hot_shown = hot
    draw()
  end
  r.defer(loop)
end

local dock, x, y, w, h = r.GetExtState(EXT, "place"):match("(%d+) (%-?%d+) (%-?%d+) (%d+) (%d+)")
if not dock then
  local free, s = free_top(), dpi()
  dock, x, y, w, h = free and 1 | free << 8 or 0, 80, 80, math.floor(1400 * s), math.floor(46 * s)
end
T.register()
if T.get("link") then T.link(true) linked = T.linked() end
gfx.init(TITLE, tonumber(w), tonumber(h), tonumber(dock), tonumber(x), tonumber(y))
r.atexit(quit)
loop()
