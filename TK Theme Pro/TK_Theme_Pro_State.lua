-- @noindex
-- What a theme cannot see for itself: whether the mixer, the metronome, pre-roll and so on are on,
-- the units of the transport's position and the sample rate. Passed on to TK Theme Pro as three
-- theme parameters, so that its transport lights the right keys. Not kept with the theme
-- (SetParameter without persist): without this script the keys are simply never lit.
-- Also the two bars in the mixer that can be dragged: between the inserts and the sends, and above the
-- pan (SPLIT and TALL below).
-- Used through PAL.watch() in TK_Theme_Pro_Palette.lua.
local r = reaper
local STATE = {}

local function on(cmd) return r.GetToggleCommandStateEx(0, cmd) == 1 end
local function any(...)
  for _, cmd in ipairs({ ... }) do if on(cmd) then return true end end
  return false
end

local param
local TOOLS                                                       -- tools/tools.lua, when it is first needed
-- the folder and the channel key can open a script instead (TK Theme Pro's settings): lit when that is on.
-- nil: the key has REAPER's own
local function tools()
  TOOLS = TOOLS or dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools/tools.lua")
  return TOOLS
end
local function chosen(key, name)
  local _, by = param(name)
  if not by or by < 1 then return nil end
  tools()
  local c = TOOLS.KEYS[key][math.floor(by) + 1]
  return c ~= nil and TOOLS.choice_on(c)
end
local function media()
  local is = chosen("Media", "proMediaBy")
  if is == nil then return on(50124) end
  return is
end

-- in the order of T_STATES in tk_pro_gen.py: bit 1, 2, 4, ...
local KEYS = {
  function() return on(40078) end,                                -- mixer
  media,                                                          -- media explorer, or what was chosen
  function() return r.MIDIEditor_GetActive() ~= nil end,
  function()                                                      -- FX chain of the last touched track, or what was chosen
    local is = chosen("Chan", "proChanBy")
    if is ~= nil then return is end
    local tr = r.GetLastTouchedTrack()
    return tr ~= nil and r.TrackFX_GetChainVisible(tr) ~= -1
  end,
  function() return on(40364) end,                                -- metronome
  function() return on(40620) end,                                -- external sync
  function() return on(40076) end,                                -- auto-punch
  function() return on(41819) end,                                -- pre-roll, recording
  function() return on(41818) end,                                -- pre-roll, playing
  function() return on(40041) end,                                -- auto-crossfade
  function() return on(40917) end,                                -- master in mono
}
-- a key with an action of the user's own (tools/transport.lua) is lit by that one; the bits after
-- these are the three buttons of their own
local OWN
local function lit()
  local bits = 0
  OWN = OWN or dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "tools/transport.lua")
  for i, f in ipairs(KEYS) do
    local b = OWN.get(OWN.LIT[i])
    local is
    if b then is = OWN.O.on(b) else is = f() end
    if is then bits = bits | (1 << (i - 1)) end
  end
  for i = 1, OWN.count() do if OWN.O.on(OWN.get("Own" .. i)) then bits = bits | (1 << (#KEYS + i - 1)) end end
  return bits
end

-- 0 bars / seconds, 1 seconds / bars, 2 bars, 3 seconds, 4 anything else
local function units()
  local bars, secs, bars2, secs2
  if on(40379) then                                               -- the transport follows the ruler
    bars, secs = any(40366, 40367, 41916, 41918, 43205), any(40365, 40368, 43204)
    secs2 = any(42361, 42362, 43705)
  else
    bars, secs = any(40411, 40534), any(40410, 40412)
    bars2, secs2 = on(42792), any(42367, 42368) or on(40534)
  end
  if bars then return secs2 and 0 or 2 end
  if secs then return bars2 and 1 or 3 end
  return 4
end

local RATES = { [44100] = 1, [48000] = 2, [88200] = 3, [96000] = 4, [176400] = 5, [192000] = 6 }
local function rate()
  local ok, hz = r.GetAudioDeviceInfo("SRATE", "")
  return ok and RATES[tonumber(hz)] or 0
end

local index = {}
function param(name)
  local i = index[name]
  if not i or r.ThemeLayout_GetParameter(i) ~= name then
    i = 0
    while true do
      local n = r.ThemeLayout_GetParameter(i)
      if not n then index[name] = nil return nil end
      if n == name then break end
      i = i + 1
    end
    index[name] = i
  end
  local _, _, value, _, least, most = r.ThemeLayout_GetParameter(i)
  return i, value, least, most
end

-- ---------------------------------------------------------------- inserts / sends in the mixer
-- REAPER keeps this split per track (F_MCP_SENDRGN_SCALE, the share of the sends) and a theme cannot
-- see it. So all strips get the same one: the theme parameter proSends (0.1 %), by which the theme
-- places the header of the sends. The bar above that header is dragged here; that takes
-- js_ReaScriptAPI (without it: the slider in the settings).
local SPLIT = { want = 500, drag = nil, down = false, at = -9, tall_at = -9, hand = false }
local KEY = "F_MCP_SENDRGN_SCALE"

local function rect(tr, what)
  local ok, t = r.GetSetMediaTrackInfo_String(tr, "P_UI_RECT:mcp." .. what, "", false)
  local x, y, w, h = (ok and t or ""):match("(%-?%d+) (%-?%d+) (%d+) (%d+)")
  if x and tonumber(h) > 0 then return tonumber(x), tonumber(y), tonumber(w), tonumber(h) end
end

-- the height of both lists of a strip together, its scale; nil when the mixer does not show them.
-- 87 is MCP_W in tk_pro_gen.py
local function lists(tr)
  if not rect(tr, "custom.proMidA") then return end
  local _, _, w = rect(tr, "size")
  local _, fy, _, fh = rect(tr, "fx")
  local _, y = rect(tr, "custom.proGapA")         -- the bar under the lists
  if w and fy and y and y > fy + fh then return y - fy - fh, w / 87 end
end

local function every(go)
  go(r.GetMasterTrack(0))
  for i = 0, r.CountTracks(0) - 1 do go(r.GetTrack(0, i)) end
end

-- The share of the sends REAPER has to have for that. It leaves out a list lower than LOW (LIST_MIN
-- in tk_pro_gen.py): the theme lets low sends go on under the pan, and closes inserts that get too
-- low; the sends then have the whole list
-- clip: the inserts end at the bar instead of under the header of the sends
local LOW, OVER = 46, 23                          -- OVER: MGAP + HEAD_H - 3
local MORE = 20                                   -- EMBED_MORE in tk_pro_gen.py
local function share_of(tr, is, clip, embed)
  local h, s = lists(tr)
  if not h then return is / 1000 end
  local sends, low = is / 1000 * h, LOW * s
  if h - sends < low then return 1 end
  local under = math.max(sends, low) + (embed and MORE * s or 0)
  local all = h - sends + under
  if clip and h - sends - OVER * s >= low then under = under + OVER * s end
  return under / all
end

-- FX with their display in the mixer: REAPER draws that over everything, so also over the header of
-- the sends. Where a strip shows no sends its inserts can end at the bar, they then take no room from
-- them. Elsewhere REAPER's part for FX parameters, that comes between the two and is left empty, is
-- put behind the header: the inserts end above it. REAPER leaves that part out when it is lower than
-- 39 px, and the inserts when they are lower than 30 (on every scale). So up to 125 % it takes a little
-- more than the header and the bar: from the inserts, or if they need it from the sends.
-- The mixer's option for it (40910) is switched on here when needed, and off with another theme
local EMPTY = { on = 40910, high = 40, least = 31, key = "F_MCP_FXPARM_SCALE", ext = "TK Theme Pro" }

local function no_sends(tr, is)
  if r.GetTrackNumSends(tr, 1) + (tr == r.GetMasterTrack(0) and 0 or r.GetTrackNumSends(tr, 0)) == 0 then return true end
  local h, s = lists(tr)
  return h and is / 1000 * h <= 5 * s               -- closed
end

function EMPTY.ours() return r.GetExtState(EMPTY.ext, "fxparm") == "1" end

-- its share of what is above the sends, and the share of the sends when they make room for it
function EMPTY.share(tr, is)
  local h, s = lists(tr)
  if not h then return 0 end
  local sends, low = is / 1000 * h, LOW * s
  local above, high = h - sends, math.max(EMPTY.high, (OVER + 1) * s)
  if above < low then return 0 end                    -- the inserts are closed
  if above - OVER * s >= low and no_sends(tr, is) then return 0 end     -- they end at the bar (share_of)
  if above - high >= EMPTY.least then return high / above end
  local all = above + math.max(sends, low) + MORE * s
  above = above + math.max(0, high + 5 - (OVER + 3) * s)
  if above - high >= EMPTY.least and all - above >= low then return high / above, (all - above) / all end
  return 1                                            -- no room for it all: no inserts on this strip
end

EMPTY.now = {}
function EMPTY.apply()
  local on = r.GetToggleCommandState(EMPTY.on) == 1
  local moved, shares = false, {}
  every(function(tr)
    local share = EMPTY.now[tr] or 0
    if share > 0 and not on then
      r.Main_OnCommand(EMPTY.on, 0)
      r.SetExtState(EMPTY.ext, "fxparm", "1", true)
      on = true
    end
    shares[#shares + 1] = { tr, share }
  end)
  if not on then
    if EMPTY.ours() then r.DeleteExtState(EMPTY.ext, "fxparm", true) end    -- switched off by hand
    return false
  end
  local ours = EMPTY.ours()
  for _, t in ipairs(shares) do
    local tr, share = t[1], t[2]
    local is_now = r.GetMediaTrackInfo_Value(tr, EMPTY.key)
    if not ours then share = math.max(share, is_now) end        -- somebody wants to see the parameters
    if math.abs(is_now - share) > 0.0004 then
      r.SetMediaTrackInfo_Value(tr, EMPTY.key, share)
      moved = true
    end
  end
  return moved
end

-- another theme: as it was
function EMPTY.leave()
  if not EMPTY.ours() then return end
  if r.GetToggleCommandState(EMPTY.on) == 1 then r.Main_OnCommand(EMPTY.on, 0) end
  r.DeleteExtState(EMPTY.ext, "fxparm", true)
  every(function(tr) r.SetMediaTrackInfo_Value(tr, EMPTY.key, 0.5) end)
end

-- keep: save it with the theme
function SPLIT.apply(keep)
  local i, old = param("proSends")
  if not i then return end
  if old ~= SPLIT.last then SPLIT.want = old end                  -- the theme loaded, the settings window
  local is = math.floor(SPLIT.want + 0.5)
  if keep then r.ThemeLayout_SetParameter(i, is, true) end
  if is ~= old or keep then
    r.ThemeLayout_SetParameter(i, is, false)
    r.ThemeLayout_RefreshAll()
  end
  SPLIT.last = is
  local moved = false
  EMPTY.now = {}
  local master = r.GetMasterTrack(0)                              -- it has less room: the monitoring FX
  local of_master, of_all, of_clip = share_of(master, is, no_sends(master, is)), nil, nil
  every(function(tr)
    if tr ~= master and not of_all and rect(tr, "custom.proMidA") then of_all, of_clip = share_of(tr, is), share_of(tr, is, true) end
  end)
  every(function(tr)
    local share = tr == master and of_master or of_all and (no_sends(tr, is) and of_clip or of_all) or is / 1000
    if rect(tr, "custom.proEmb") then
      local less
      EMPTY.now[tr], less = EMPTY.share(tr, is)
      share = less or share_of(tr, is, no_sends(tr, is), true)
    end
    if math.abs(r.GetMediaTrackInfo_Value(tr, KEY) - share) > 0.0004 then
      r.SetMediaTrackInfo_Value(tr, KEY, share)
      moved = true
    end
  end)
  if EMPTY.apply() or moved then r.TrackList_AdjustWindows(false) end
end

function SPLIT.set(v, keep)
  SPLIT.apply()                                                   -- first take in what another script chose
  SPLIT.want = math.max(0, math.min(1000, v))
  SPLIT.apply(keep)
end

-- ---------------------------------------------------------------- the height of the faders
-- The bar above the pan: the theme parameter proFader (px on 100 %, 0 = as in the original). The theme
-- itself takes care that the headers above it stay in view; here a drag stops there too.
local TALL = {}

-- how much higher the faders of this strip are now, how much they can be, its scale
function TALL.of(tr)
  local _, y, w, h = rect(tr, "size")
  local _, bar = rect(tr, "custom.proGapA")
  if not (y and bar) then return end
  local s = w / 87
  return (y + h - bar) / s - 290, h / s - 359, s                  -- MCP_LOW, n1 + 19 in tk_pro_gen.py
end

function TALL.set(v, keep)
  local i, old, least, most = param("proFader")
  if not i then return end
  v = math.floor(math.max(least, math.min(most, v)) + 0.5)
  if keep then r.ThemeLayout_SetParameter(i, v, true) end
  if v == old and not keep then return end
  r.ThemeLayout_SetParameter(i, v, false)
  r.ThemeLayout_RefreshAll()
  SPLIT.apply()                                                   -- the lists are higher or lower now
end

local function hand() r.JS_Mouse_SetCursor(r.JS_Mouse_LoadCursor(32645)) end    -- up / down arrows

function SPLIT.mouse(now)
  if not r.JS_Mouse_GetState then return end
  local x, y = r.GetMousePosition()
  local down = r.JS_Mouse_GetState(1) & 1 == 1
  local D = SPLIT.drag
  if D then
    hand()
    if down then
      if y ~= D.y then
        D.y, D.moved = y, true
        if D.tall then
          D.now = math.max(0, math.min(D.most, D.tall + (D.y0 - y) / D.s))
          TALL.set(D.now)
        else SPLIT.set(D.from + (D.y0 - y) / D.h * 1000) end
      end
    else
      SPLIT.drag = nil
      if D.moved then
        if D.tall then TALL.set(D.now, true) else SPLIT.set(SPLIT.last, true) end
      end
    end
  elseif x ~= SPLIT.x or y ~= SPLIT.y or down ~= SPLIT.down then
    SPLIT.hand = false
    if down == SPLIT.down and down then SPLIT.x, SPLIT.y = x, y return end
    local tr, info = r.GetThingFromPoint(x, y)
    local on_strip, top, high, pan, thick = tr and (info or ""):sub(1, 3) == "mcp", nil, nil, nil, nil
    if on_strip then local _ _, top, _, high = rect(tr, "custom.proMidA") end
    if on_strip then local _ _, pan, _, thick = rect(tr, "custom.proGapA") end
    if pan and y >= pan and y < pan + thick then
      SPLIT.hand = true
      if down and not SPLIT.down then
        local tall, most, s = TALL.of(tr)
        if now - SPLIT.tall_at < 0.5 then TALL.set(0, true) SPLIT.tall_at = -9
        elseif tall then SPLIT.drag, SPLIT.tall_at = { y = y, y0 = y, tall = math.max(0, tall), most = math.max(0, most), s = s }, now end
      end
    elseif top and y >= top and y < top + high then
      SPLIT.hand = true
      if down and not SPLIT.down then
        local h, s = lists(tr)
        if now - SPLIT.at < 0.5 then SPLIT.set(500, true) SPLIT.at = -9
        elseif h then
          SPLIT.apply()
          -- (23: the bar as high as it goes, MGAP + HEAD_H - 3 in tk_pro_gen.py)
          SPLIT.drag, SPLIT.at = { y = y, y0 = y, h = h, from = math.min(SPLIT.last or 500, 1000 - 23000 * s / h) }, now
        end
      end
    end
  end
  if SPLIT.hand and not down then hand() end
  SPLIT.down, SPLIT.x, SPLIT.y = down, x, y
end

-- ---------------------------------------------------------------- the least height of the mixer
-- As in Studio Pro the mixer gets no lower than the headers of the inserts and the sends and all that
-- is under them. A theme cannot say that, so the edge of REAPER's docker is held here while it is
-- dragged, and pulled back up when the mixer is too low for another reason. Takes
-- js_ReaScriptAPI; without it the bottom of a lower strip falls out of sight.
local FLOOR = { high = 340, down = false }        -- n1 in tk_pro_gen.py
local MOVE, UP = "WM_MOUSEMOVE", "WM_LBUTTONUP"

-- the height a strip is short of (below 0: to spare), the window of the mixer
local function short()
  local tr = r.GetMasterTrack(0)
  local x, y, w, h = rect(tr, "size")
  for i = 0, r.CountTracks(0) - 1 do
    if x then break end
    x, y, w, h = rect(r.GetTrack(0, i), "size")
  end
  if not x then return end
  local mix = FLOOR.mix
  if not (mix and r.JS_Window_IsWindow(mix)) then
    mix = r.JS_Window_FromPoint(x + 2, y + 2)
    while mix and r.JS_Window_GetClassName(mix) ~= "REAPERMCPDisplay" do mix = r.JS_Window_GetParent(mix) end
    FLOOR.mix = mix
  end
  if not (mix and r.JS_Window_IsVisible(mix)) then return end
  local ok, _, t, _, b = r.JS_Window_GetRect(mix)
  if not ok or math.abs(b - t) > h * 1.6 then return end                  -- strips in two rows: let them be
  return math.ceil(FLOOR.high * math.floor(w / 87 * 4 + 0.5) / 4) - h, mix     -- the scales go by quarters
end

-- the docker under the arrangement that a window is in: the window whose top edge is dragged
local function docker(win)
  local main = r.GetMainHwnd()
  local index = r.DockIsChildOfDock(win)
  if index < 0 or r.DockGetPosition(index) ~= 0 then return end
  while win do
    local up = r.JS_Window_GetParent(win)
    if up == main then return win end
    win = up
  end
end

-- REAPER takes a message sent here as it is; the mouse's own do not reach it while the edge is held
local function follow(msg, button)
  local x, y = r.GetMousePosition()
  local ok, left, top = r.JS_Window_GetRect(FLOOR.held)
  y = math.min(y, FLOOR.lowest)
  if ok and (y ~= FLOOR.y or msg == UP) then
    FLOOR.y = y
    r.JS_WindowMessage_Send(FLOOR.held, msg, button, 0, x - left, y - top)
  end
end

local function let_go()
  if FLOOR.held then
    if r.JS_Window_IsWindow(FLOOR.held) then
      follow(UP, 0)
      r.JS_WindowMessage_Release(FLOOR.held, MOVE .. "," .. UP)
    end
    FLOOR.held = nil
  end
end
r.atexit(let_go)

function FLOOR.watch(now)
  if not (r.JS_Window_FromPoint and r.JS_WindowMessage_Intercept) then return end
  local down = r.JS_Mouse_GetState(1) & 1 == 1
  local held = FLOOR.held
  if held then
    if down and r.JS_Window_IsWindow(held) then follow(MOVE, 1) else let_go() end
  elseif down and not FLOOR.down then
    local x, y = r.GetMousePosition()
    local win = r.JS_Window_FromPoint(x, y)
    local less, mix = short()
    local dock = less and win and docker(mix)
    if dock and win == dock then
      local ok, _, top = r.JS_Window_GetRect(dock)
      if ok and y >= top - 1 and y < top + 5 and r.JS_WindowMessage_Intercept(dock, MOVE, false) == 1 then
        r.JS_WindowMessage_Intercept(dock, UP, false)
        FLOOR.held, FLOOR.y, FLOOR.lowest = dock, y, y - less
      end
    end
  elseif not down and now >= (FLOOR.at or 0) then
    FLOOR.at = now + 0.25
    local less, mix = short()
    if not less or less <= 0 then FLOOR.tried = nil
    elseif less ~= FLOOR.tried then                                       -- once: there may be no room
      FLOOR.tried = less
      local dock = docker(mix)
      if dock then
        r.JS_WindowMessage_Send(dock, "WM_LBUTTONDOWN", 1, 0, 60, 0)
        r.JS_WindowMessage_Send(dock, MOVE, 1, 0, 60, -less)
        r.JS_WindowMessage_Send(dock, UP, 0, 0, 60, 0)
      end
    end
  end
  FLOOR.down = down
end

-- More than one script can keep the keys lit (the settings window, TK_Theme_Pro_Watch.lua, the tool
-- bar). After an update one of them may still run the old code until REAPER restarts; two that see
-- things differently make a key blink. So one of them does it: the newest version, and of those the
-- one that has it (it says so ten times a second; the others take over when it stops).
local REV, ARB = 5, "TK Theme Pro State"
local ID = tostring({}):match("%x+$") .. ("%d"):format(math.floor(r.time_precise() * 1000 % 1e6))
local function newest(now)
  local top, who, at = r.GetExtState(ARB, "rev"):match("^(%d+) (%S+) ([%d.]+)$")
  top, at = tonumber(top), tonumber(at)
  if top and now - at < 1 and (top > REV or top == REV and who ~= ID) then return false end
  r.SetExtState(ARB, "rev", ("%d %s %.3f"):format(REV, ID, now), false)
  return true
end

-- And one that has no such word (from before it): when what we wrote was changed by someone who
-- sees it otherwise, we keep still for a while instead of writing it back (which made it blink).
local mine, quiet_till, quiet = {}, 0, 5

local next_at, ours, keys_at = 0, false, 0
function STATE.watch(now, PAL)
  if ours then
    SPLIT.mouse(now)
    FLOOR.watch(now)
  end
  if now < next_at then return end
  next_at = now + 0.1
  ours = PAL.loaded()
  if not ours then next_at, SPLIT.drag, SPLIT.last = now + 1, nil, nil let_go() EMPTY.leave() return end
  if not SPLIT.drag then SPLIT.apply() end
  if not newest(now) or now < quiet_till then mine = {} return end
  if now >= keys_at then                         -- the i and the channel key: Bit's panels once TK Theme Bit is there
    keys_at = now + 5
    tools().keys_auto()
  end
  local changed
  for name, value in pairs({ proState = lit(), proUnits = units(), proRate = rate() }) do
    local i, old = param(name)
    if i and old ~= value then
      if mine[name] == value then                 -- we wrote this, someone else wrote it over: let them
        quiet_till, quiet, mine = now + quiet, math.min(300, quiet * 2), {}
        return
      end
      r.ThemeLayout_SetParameter(i, value, false)
      changed = true
    end
    mine[name] = value
  end
  if changed then r.ThemeLayout_RefreshAll() end
end

return STATE
