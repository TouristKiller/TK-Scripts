-- @noindex
-- Large view (TK Theme Bit, Devices panel): one device's panel in a window of its own, over the arrange (as
-- TK Grid can lie there) or loose / docked. The picture grows, the keys and numbers keep their size. It shows
-- the device you choose in the row, or stays on one with PIN. TK Grid is not needed for it, nor the other way round.
local r = reaper
local LV = { st = { last = {} } }
local st = LV.st
local M, F, S, H, U, D, C, ctx, fonts
local EXT = "TK Bit Devices"
local OV = { can = r.JS_Window_FindChildByID and r.JS_Window_GetRect and r.JS_Window_GetRelated and r.JS_Window_SetPosition and true or false, at = 0 }
OV.on = OV.can and r.GetExtState(EXT, "large_over") ~= "0"
function LV.init(e)
  M, F, S, H, U, D, C, ctx, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.ctx, e.fonts
end
-- the devices it can show: those with a picture (a panel of knobs alone gains nothing). The Bit devices by
-- kind, other makers' plug-ins by their face's kind
local OWNK = { anlz = true, eq = true, smp = true, comp = true, afilt = true, grains = true, delay = true }
local FACE = { eq = true, comp = true, delay = true, deess = true, pror = true, lim = true, xcomp = true, ott = true, verb = true, snap = true, valhalla = true }
-- what it is: a kind, and the face of another maker's plug-in
function LV.kind(tr, i)
  if not i or r.TrackFX_GetOffline(tr, i) then return nil end
  if F.is_eq(tr, i) then return "eq" end
  if F.is_rs5k(tr, i) then return "smp" end
  if F.is_steps(tr, i) then return nil end
  local k = M.devkind(tr, i)
  if k then return OWNK[k] and r.TrackFX_GetNumParams(tr, i) >= 6 and k or nil end
  if F.is_lfo(tr, i) or not M.FC then return nil end
  local g = r.TrackFX_GetFXGUID(tr, i)
  if M.GP and M.GP.get(tr, i, g) then return nil end
  local c = M.FC.get(tr, i, g)
  if c and FACE[c.map.kind] then return "face", c end
end
-- it is never drawn narrower than in the row: then you scroll
local function least(k, c, tr, i)
  if k == "face" then return M.FC.width(c) end
  if k == "smp" then return M.SMPW + (M.smp_own(tr, i) and 100 or 0) end
  return k == "comp" and M.COMPW or k == "afilt" and M.FILTW or M.NFXW[k] or 330
end
local function body(k, c, tr, i, g, x, y, w, h, dl)
  if k == "face" then M.FC.draw(c, tr, i, g, x, y, w, h, dl)
  else D[k .. "_body"](tr, i, g, x, y, w, h, dl) end
end
function LV.icon(dl, cx, cy, col)
  local function l(a, b, c, d) r.ImGui_DrawList_AddLine(dl, cx + a, cy + b, cx + c, cy + d, col, 1.3) end
  l(1, -5, 5, -5); l(5, -5, 5, -1); l(5, -5, 1, -1)
  l(-1, 5, -5, 5); l(-5, 5, -5, 1); l(-5, 5, -1, 1)
end
function LV.shows(g) return st.open and st.g == g or false end
function LV.close() st.open, st.pin = false, nil end
function LV.open(tr, g)
  st.open, st.g, st.tk, st.front = true, g, tr, true
  if st.pin then st.pin = nil end
  st.last[r.GetTrackGUID(tr)] = g
  S.guid = g
end
function LV.toggle(tr, g) if LV.shows(g) then LV.close() else LV.open(tr, g) end end
LV.TIP = "Large view: this device over the arrange, or in a window of its own"

-- where the arrange is, in this window's coordinates; nothing while it is hidden or too small
function OV.place()
  local X = ctx()
  if not OV.arr or not r.JS_Window_IsWindow(OV.arr) then OV.arr = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000) end
  if not OV.arr or not r.JS_Window_IsVisible(OV.arr) then return end
  local ok, a, b, c, d = r.JS_Window_GetRect(OV.arr)
  if not ok then return end
  a, b = r.ImGui_PointConvertNative(X, a, b, false)
  c, d = r.ImGui_PointConvertNative(X, c, d, false)
  local x, y, w, h = math.min(a, c), math.min(b, d), math.abs(c - a), math.abs(d - b)
  if w >= 420 and h >= 200 then return x, y, w, h end
end
-- a click brings a window to the front; this one goes back to right above REAPER (and TK Grid, when that lies
-- there too), so plug-ins and dialogs stay on it. Windows that let the mouse through go under it
local function under(h, above) r.JS_Window_SetPosition(h, 0, 0, 0, 0, tostring(above), "NOMOVE,NOSIZE,NOACTIVATE") end
local function exs(h) return math.floor(tonumber(r.JS_Window_GetLong(h, "EXSTYLE")) or 0) end
local function through(h) return exs(h) & 0x20 ~= 0 end
local function overlay(h)
  if exs(h) & 0x8 ~= 0 then return false end
  local o = r.JS_Window_GetRelated(h, "OWNER")
  return not o or o == r.GetMainHwnd()
end
function OV.order()
  local now = r.time_precise()
  if now < OV.at then return end
  OV.at = now + 0.1
  if not OV.me or not r.JS_Window_IsWindow(OV.me) then OV.me = r.JS_Window_Find("TK Bit Large View", true) end
  if not OV.me or r.ImGui_IsMouseDown(ctx(), 0) then return end
  local h, n = r.JS_Window_GetRelated(r.GetMainHwnd(), "PREV"), 0
  while h and n < 200 do
    if h == OV.me then
      while h and n < 200 do
        h, n = r.JS_Window_GetRelated(h, "PREV"), n + 1
        if h and r.JS_Window_IsVisible(h) and r.JS_Window_GetClassName(h) == "reaper_imgui_context" and through(h) and overlay(h) then
          under(h, OV.me)
          return
        end
      end
      return
    end
    if r.JS_Window_IsVisible(h) and not through(h) and r.JS_Window_GetTitle(h) ~= "TK Grid" then under(OV.me, h) return end
    h, n = r.JS_Window_GetRelated(h, "PREV"), n + 1
  end
end
function OV.set(on)
  OV.on, OV.me = on, nil
  r.SetExtState(EXT, "large_over", on and "1" or "0", true)
end

-- which device now: with PIN the one it has; else the chosen one of this track, or the last one shown there
local function pick()
  if st.pin then
    local tr = st.tk
    if not (tr and r.ValidatePtr2(0, tr, "MediaTrack*")) then LV.close() return end
    local i = F.find(tr, st.g)
    if not i then LV.close() return end
    return tr, i, st.g
  end
  local tr = F.track()
  if not tr then return end
  local key = r.GetTrackGUID(tr)
  for _, g in ipairs({ S.guid or false, st.last[key] or false }) do
    local i = g and F.find(tr, g)
    if i and LV.kind(tr, i) then
      st.g, st.tk, st.last[key] = g, tr, g
      return tr, i, g
    end
  end
  -- (nothing to show here: it waits. But the device it had is gone: closed)
  local old = st.tk
  if not (old and r.ValidatePtr2(0, old, "MediaTrack*") and F.find(old, st.g)) then LV.close() end
end

-- REAPER's shortcuts do not get through while this window has the keyboard: the common ones by hand
local function keys()
  local X = ctx()
  if not r.ImGui_IsWindowFocused(X, r.ImGui_FocusedFlags_RootAndChildWindows()) or r.ImGui_IsAnyItemActive(X)
    or r.ImGui_IsPopupOpen(X, "", r.ImGui_PopupFlags_AnyPopupId() | r.ImGui_PopupFlags_AnyPopupLevel()) then return end
  local shf, ctl = H.mods()
  if r.ImGui_IsKeyPressed(X, r.ImGui_Key_Space(), false) and r.ImGui_GetKeyMods(X) == 0 then
    H.later(function() r.Main_OnCommand(H.space_cmd(), 0) end)
  elseif r.ImGui_IsKeyPressed(X, r.ImGui_Key_Z(), false) and ctl then
    H.later(function() r.Main_OnCommand(shf and 40030 or 40029, 0) end)
  elseif r.ImGui_IsKeyPressed(X, r.ImGui_Key_Escape(), false) then LV.close() end
end

local HEAD = 30
local function draw(tr, i, g, over)
  local X = ctx()
  local font, bold = fonts()
  local dl = r.ImGui_GetWindowDrawList(X)
  local x, y = r.ImGui_GetWindowPos(X)
  local w, h = r.ImGui_GetWindowSize(X)
  if not over then
    local cx, cy = r.ImGui_GetCursorScreenPos(X)
    w, h = r.ImGui_GetContentRegionAvail(X)
    x, y = cx, cy
  end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.dev)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + HEAD, C.headbar)
  -- the bar: on / off, which device of which track, the keys at the right
  local on = r.TrackFX_GetEnabled(tr, i)
  if D.nhit("##lvpow", x + 4, y + 4, 22, 22, on and "Bypass" or "Switch on") then r.TrackFX_SetEnabled(tr, i, not on) end
  U.power(dl, x + 15, y + 15, on and C.accent or C.dim)
  local name = F.name(tr, i)
  local _, tn = r.GetTrackName(tr)
  local num = math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER"))
  tn = num > 0 and (num .. ": " .. tn) or "Master"
  r.ImGui_DrawList_AddTextEx(dl, bold, 14, x + 32, y + 7, C.text, name)
  r.ImGui_PushFont(X, bold, 14)
  local nw = r.ImGui_CalcTextSize(X, name)
  r.ImGui_PopFont(X)
  r.ImGui_DrawList_AddTextEx(dl, font, 12, x + 42 + nw, y + 8.5, C.dim, tn)
  local kx = x + w - 8
  local function key(id, label, kw, lit, tip)
    kx = kx - kw
    local hit = D.nbtn(dl, id, kx, y + 6, kw, 18, label, lit, C.accent, tip)
    kx = kx - 4
    return hit
  end
  if key("##lvx", "CLOSE", 46, false, "Close the large view (Esc)") then LV.close() end
  if OV.can and key("##lvov", "OVER ARRANGE", 92, OV.on, OV.on and "It lies over the arrange\nClick: a window of its own, which can be docked" or "Lay it over the arrange") then st.want = not OV.on end
  if key("##lvpin", "PIN", 34, st.pin, st.pin and "It stays on this device\nClick: follow the device you choose again" or "Follows the device you choose in the row\nClick: stay on this one, also on other tracks") then
    st.pin = not st.pin or nil
  end
  r.ImGui_PushID(X, g)
  S.inbig = true
  local k, c = LV.kind(tr, i)
  local lw = k and least(k, c, tr, i) or 0
  if k and w - 4 >= lw then body(k, c, tr, i, g, x + 2, y + HEAD, w - 4, h - HEAD - 2, dl)
  elseif k then
    r.ImGui_SetCursorScreenPos(X, x + 2, y + HEAD)
    if r.ImGui_BeginChild(X, "##lvscroll", w - 4, h - HEAD - 2, 0, r.ImGui_WindowFlags_HorizontalScrollbar()) then
      local cx, cy = r.ImGui_GetCursorScreenPos(X)
      r.ImGui_Dummy(X, lw, 1)
      body(k, c, tr, i, g, cx, cy, lw, h - HEAD - 14, r.ImGui_GetWindowDrawList(X))
      r.ImGui_EndChild(X)
    end
  end
  S.inbig = nil
  D.param_menu(tr, i, g)
  r.ImGui_PopID(X)
  if not on then r.ImGui_DrawList_AddRectFilled(dl, x, y + HEAD, x + w, y + h, 0x00000040) end
end

-- every frame, after the panel's own window
function LV.window()
  if not st.open then st.grid = nil return end
  -- (TK Grid opened over the arrange: that is what you want to see then)
  local now = r.time_precise()
  if M.GP and now > (st.gt or 0) then
    st.gt = now + 0.2
    local gon = M.GP.is_open() and r.GetExtState("TK Grid", "over") == "1"
    if gon and st.grid == false and OV.on then LV.close() st.grid = nil return end
    st.grid = gon
  end
  if st.want ~= nil then OV.set(st.want); st.want = nil end
  local tr, i, g = pick()
  if not tr or not LV.kind(tr, i) then return end
  local X = ctx()
  local x, y, w, h
  if OV.on then
    x, y, w, h = OV.place()
    if not x then return end
  end
  if st.front then st.front = nil; r.ImGui_SetNextWindowFocus(X) end
  U.win_push(0x1E1E1EFF)
  r.ImGui_PushStyleVar(X, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  local vis, open = false, true
  if x then
    r.ImGui_SetNextWindowPos(X, x, y)
    r.ImGui_SetNextWindowSize(X, w, h)
    r.ImGui_PushStyleVar(X, r.ImGui_StyleVar_WindowRounding(), 0)
    r.ImGui_PushStyleVar(X, r.ImGui_StyleVar_WindowBorderSize(), 0)
    vis = r.ImGui_Begin(X, "TK Bit Large View###tkbitlargeover", nil, r.ImGui_WindowFlags_NoDecoration() | r.ImGui_WindowFlags_NoMove()
      | r.ImGui_WindowFlags_NoDocking() | r.ImGui_WindowFlags_NoSavedSettings())
    r.ImGui_PopStyleVar(X, 2)
  else
    r.ImGui_SetNextWindowSize(X, 1000, 560, r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSizeConstraints(X, 420, 240, 16000, 16000)
    vis, open = r.ImGui_Begin(X, "TK Bit Large View###tkbitlarge", true, r.ImGui_WindowFlags_NoCollapse()
      | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
  end
  r.ImGui_PopStyleVar(X)
  U.win_pop()
  if vis then
    keys()
    if x then OV.order() end
    draw(tr, i, g, x ~= nil)
    r.ImGui_End(X)
  end
  if not open then LV.close() end
end
return LV
