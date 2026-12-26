-- TK Theme Bit - Studio: what you hear and how you record, in one panel. The monitors (the master
-- track's hardware outputs) with their level, mono, dim and mute; the master's meter; how loud the
-- other tracks stay while one is soloed; the metronome, count-in and pre-roll.
-- Opened by the speaker icon at the foot of the inspector, as a tab beside it when that is docked.
-- Run the action again to close it.
-- Level, Mono, Dim and Mute act on the hardware outputs only: a render does not change.

local r = reaper
-- Follow TK Theme: every colour drawn below goes through this (a missing file: Bit's own colours)
pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Skin.lua")
local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""

if not r.ImGui_CreateContext then
  r.ShowMessageBox("Studio needs ReaImGui (install it through ReaPack).", "TK Theme Bit", 0)
  return
end
do
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  if not major or (tonumber(major) == 0 and tonumber(minor) < 10) then
    r.ShowMessageBox("Studio needs ReaImGui 0.10 or newer.", "TK Theme Bit", 0)
    return
  end
end
if r.set_action_options then r.set_action_options(1 | 4) end   -- run again: close; lit while open

local function bit_font(bold)
  local file = here .. "fonts/Lato-" .. (bold and "Semibold" or "Regular") .. ".ttf"
  if r.ImGui_CreateFontFromFile and r.file_exists(file) then
    local ok, f = pcall(r.ImGui_CreateFontFromFile, file)
    if ok and f then return f end
  end
  return r.ImGui_CreateFont("Inter", bold and r.ImGui_FontFlags_Bold and r.ImGui_FontFlags_Bold() or 0)
end

local ctx = r.ImGui_CreateContext("TK Theme Bit studio")
local font, font_bold = bit_font(), bit_font(true)
r.ImGui_Attach(ctx, font)
r.ImGui_Attach(ctx, font_bold)

-- the inspector's colours
local C = {
  bg = 0x121212FF, empty = 0x0A0A0AFF, field = 0x040404FF, line = 0x242424FF, accent = 0xFF6000FF,
  fill = 0x3E1A04FF, text = 0xE6E6E6FF, dim = 0x8A8A8AFF, label = 0xB9B4B4FF, value = 0xF75D07FF,
  headbar = 0x242424FF, headtext = 0xCFCFCFFF, seg = 0x363636FF, seg_hi = 0x444444FF,
  key_top = 0x363636FF, key_bot = 0x292929FF, key_edge = 0x0A0A0AFF, on_top = 0xFF6000FF, on_bot = 0xF85D00FF,
  off = 0x555555FF, card = 0x181818FF, card_on = 0x2A1406FF, icon = 0x9A9A9AFF,
}
local EXT, ROW_H, PAD, LABEL_W = "TK Theme Bit", 20, 10, 82
local SWS = r.SNM_SetIntConfigVar and r.SNM_SetDoubleConfigVar and true or false
local NEED_SWS = "Needs the SWS extension (sws-extension.org)"

-- the docker to open in: the inspector's (it leaves its number), unless you put the panel elsewhere
local function inspector_dock() return tonumber(r.GetExtState(EXT, "studio_dock")) end

local S = { edit = {}, wheel_rest = 0, meter = { -150, -150 }, t = r.time_precise(), close = false }

---------------------------------------------------------------- REAPER's side
local function db(a) return a < 0.0000001 and -150 or 20 * math.log(a, 10) end
local function amp(d) return d <= -150 and 0 or 10 ^ (d / 20) end
local function r1(v) return math.floor(v * 10 + 0.5) / 10 + 0.0 end               -- (no "-0.0")
local function db_text(a) return a < 0.0000001 and "-inf dB" or ("%.1f dB"):format(r1(db(a))) end
local function amp_to_t(a)
  if a < 0.0000001 then return 0 end
  return math.max(0, math.min(1, r.DB2SLIDER(db(a)) / 1000))
end
local function t_to_amp(t) return t <= 0 and 0 or 10 ^ (r.SLIDER2DB(t * 1000) / 20) end

local function var(name) return tonumber((select(2, r.get_config_var_string(name)))) or 0 end
local function set_int(name, v)
  if SWS then r.SNM_SetIntConfigVar(name, math.floor(v)) end
end
-- a preference (not the project's): also written to reaper.ini, so it is there the next time
local function set_pref(name, v, save)
  set_int(name, v)
  if save and r.BR_Win32_WritePrivateProfileString then
    r.BR_Win32_WritePrivateProfileString("REAPER", name, tostring(math.floor(v)), r.get_ini_file())
  end
end
local function set_num(name, v)
  if SWS then r.SNM_SetDoubleConfigVar(name, v + 0.0) end
  r.MarkProjectDirty(0)
end
local function bit(name, b) return var(name) & b ~= 0 end
local function flip(name, b)
  set_int(name, var(name) ~ b)
  r.MarkProjectDirty(0)
end

-- the monitors: the master track's audio hardware outputs. "dst" is REAPER's own channel number
-- (+1024: one channel). What is a speaker, what a headphone, and its name are kept per dst.
local OUT = {}
local function master() return r.GetMasterTrack(0) end
local function out_channels(dst, width)
  local ch = dst & 511
  if dst & 1024 ~= 0 then return tostring(ch + 1) end
  return ("%d / %d"):format(ch + 1, ch + (width or 2))
end
function OUT.info(dst)
  local kind, name = r.GetExtState(EXT, "studio_out_" .. dst):match("^(%a+)|(.*)$")
  return kind, name
end
function OUT.store(dst, kind, name)
  r.SetExtState(EXT, "studio_out_" .. dst, kind .. "|" .. (name or ""):gsub("[\r\n|]", " "), true)
end
function OUT.fresh()
  local m, list = master(), {}
  for i = 0, r.GetTrackNumSends(m, 1) - 1 do
    local src = r.GetTrackSendInfo_Value(m, 1, i, "I_SRCCHAN")
    if src >= 0 then
      local dst = math.floor(r.GetTrackSendInfo_Value(m, 1, i, "I_DSTCHAN"))
      local pairs2 = math.floor(src) >> 10
      local kind, name = OUT.info(dst)
      list[#list + 1] = {
        i = i, dst = dst, kind = kind or (#list == 0 and "spk" or "ph"), name = name ~= "" and name or nil,
        chans = out_channels(dst, pairs2 > 1 and pairs2 * 2 or 2),
        on = r.GetTrackSendInfo_Value(m, 1, i, "B_MUTE") == 0,
        mono = r.GetTrackSendInfo_Value(m, 1, i, "B_MONO") ~= 0,
        vol = r.GetTrackSendInfo_Value(m, 1, i, "D_VOL"),
      }
    end
  end
  for _, o in ipairs(list) do o.title = o.name or (o.kind == "ph" and "Headphones" or "Speakers") end
  return list
end
local seen, seen_at = nil, -1
function OUT.read()                                -- once per drawn frame is enough
  if not seen or seen_at ~= S.frame then seen, seen_at = OUT.fresh(), S.frame end
  return seen
end
function OUT.set(o, key, v) seen = nil r.SetTrackSendInfo_Value(master(), 1, o.i, key, v) end
function OUT.undo(what) r.Undo_OnStateChangeEx2(0, "Studio: " .. what, 1, -1) end

-- Mute and Dim are remembered in the project, with what they replaced. When something else (an undo,
-- the routing window) has changed the outputs since, the note no longer fits and is dropped.
local function pget(key) local ok, v = r.GetProjExtState(0, EXT, key) return ok > 0 and v or "" end
local function pset(key, v) r.SetProjExtState(0, EXT, key, v) end
function OUT.states(list)
  local mute, dim = {}, {}
  local m = pget("studio_mute")
  if m ~= "" then
    for d in m:gmatch("%d+") do mute[tonumber(d)] = true end
    for _, o in ipairs(list) do if o.on then mute = {} end end
    if not next(mute) then pset("studio_mute", "") end
  end
  local d = pget("studio_dim")
  if d ~= "" then
    for dst, before, after in d:gmatch("(%d+):([^:;]+):([^:;]+)") do
      dim[tonumber(dst)] = { tonumber(before) or 1, tonumber(after) or 0 }
    end
    local any = false
    for _, o in ipairs(list) do
      local e = dim[o.dst]
      if e and math.abs(o.vol - e[2]) < 1e-6 + e[2] * 1e-4 then any = true else dim[o.dst] = nil end
    end
    if not any then dim = {} pset("studio_dim", "") end
  end
  return next(mute) and mute or nil, next(dim) and dim or nil
end
function OUT.keep_mute(mute)
  local t = {}
  for d in pairs(mute or {}) do t[#t + 1] = d end
  pset("studio_mute", table.concat(t, ","))
end
function OUT.keep_dim(dim)
  local t = {}
  for d, e in pairs(dim or {}) do t[#t + 1] = ("%d:%.9g:%.9g"):format(d, e[1], e[2]) end
  pset("studio_dim", table.concat(t, ";"))
end
local DIM = 0.1                                   -- -20 dB
function OUT.volume(o, dim, v)                     -- the level without Dim; Dim stays on
  if dim and dim[o.dst] then
    dim[o.dst] = { v, v * DIM }
    OUT.set(o, "D_VOL", v * DIM)
  else
    OUT.set(o, "D_VOL", v)
  end
end
-- which monitors are chosen: lit ones, also while Mute holds them silent
local function chosen(o, mute) if mute then return mute[o.dst] == true end return o.on end
function OUT.choose(list, o, mute, add)
  local want = {}
  for _, q in ipairs(list) do want[q.dst] = chosen(q, mute) or nil end
  if o.kind == "ph" or add then
    want[o.dst] = not want[o.dst] or nil
  else                                             -- one pair of speakers at a time
    for _, q in ipairs(list) do if q.kind == "spk" then want[q.dst] = nil end end
    want[o.dst] = true
  end
  if mute then OUT.keep_mute(want) return end
  for _, q in ipairs(list) do OUT.set(q, "B_MUTE", want[q.dst] and 0 or 1) end
  OUT.undo("monitors")
end
function OUT.mute(list, mute)
  if mute then
    pset("studio_mute", "")
    for _, o in ipairs(list) do if mute[o.dst] then OUT.set(o, "B_MUTE", 0) end end
  else
    local was = {}
    for _, o in ipairs(list) do if o.on then was[o.dst] = true OUT.set(o, "B_MUTE", 1) end end
    if next(was) then OUT.keep_mute(was) end
  end
  OUT.undo("mute monitors")
end
function OUT.dim(list, dim)
  if dim then
    pset("studio_dim", "")
    for _, o in ipairs(list) do if dim[o.dst] then OUT.set(o, "D_VOL", dim[o.dst][1]) end end
  else
    local d = {}
    for _, o in ipairs(list) do
      d[o.dst] = { o.vol, o.vol * DIM }
      OUT.set(o, "D_VOL", o.vol * DIM)
    end
    OUT.keep_dim(d)
  end
  OUT.undo("dim monitors")
end
function OUT.add(dst, kind, first, mono, dim)
  local m = master()
  seen = nil
  r.Undo_BeginBlock2(0)
  local i = r.CreateTrackSend(m, nil)
  if i and i >= 0 then
    local hw = i                                   -- (the index in the list of hardware outputs)
    if hw >= r.GetTrackNumSends(m, 1) then hw = r.GetTrackNumSends(m, 1) - 1 end
    r.SetTrackSendInfo_Value(m, 1, hw, "I_DSTCHAN", dst)
    r.SetTrackSendInfo_Value(m, 1, hw, "B_MUTE", first and 0 or 1)      -- a new one starts silent
    r.SetTrackSendInfo_Value(m, 1, hw, "B_MONO", mono and 1 or 0)
    if dim then
      local v = r.GetTrackSendInfo_Value(m, 1, hw, "D_VOL")
      dim[dst] = { v, v * DIM }
      r.SetTrackSendInfo_Value(m, 1, hw, "D_VOL", v * DIM)
      OUT.keep_dim(dim)
    end
    OUT.store(dst, kind)
  end
  r.Undo_EndBlock2(0, "Studio: add monitor", 1)
end

---------------------------------------------------------------- drawing
-- Text without switching the font for every word, and each text measured once: that was most of what
-- the panel cost.
local function text_at(dl, x, y, col, s, size, bold)
  r.ImGui_DrawList_AddTextEx(dl, bold and font_bold or font, size or 13, x, y, col, s)
end
local widths, nwidths = {}, 0
local function text_w(s, size, bold)
  local k = (bold and "b" or "r") .. (size or 13) .. s
  local e = widths[k]
  if not e then
    if nwidths > 1500 then widths, nwidths = {}, 0 end
    r.ImGui_PushFont(ctx, bold and font_bold or font, size or 13)
    e = { r.ImGui_CalcTextSize(ctx, s) }
    r.ImGui_PopFont(ctx)
    widths[k], nwidths = e, nwidths + 1
  end
  return e[1], e[2]
end
local function clipped(s, w, size, bold)
  if text_w(s, size, bold) <= w then return s end
  local n = utf8.len(s) or #s
  while n > 1 do
    n = n - 1
    local cut = s:sub(1, (utf8.offset(s, n + 1) or n + 1) - 1) .. "..."
    if text_w(cut, size, bold) <= w then return cut end
  end
  return ""
end
local function tip(s)
  if s and r.ImGui_IsItemHovered(ctx) then
    r.ImGui_BeginTooltip(ctx)
    r.ImGui_PushTextWrapPos(ctx, 260)
    r.ImGui_Text(ctx, s)
    r.ImGui_PopTextWrapPos(ctx)
    r.ImGui_EndTooltip(ctx)
  end
end
local function hit(id, w, h) return r.ImGui_InvisibleButton(ctx, "##" .. id, math.max(1, w), math.max(1, h)) end

-- a key; opts: tip, off (greyed out, no click)
local function key(id, text, on, w, opts)
  opts = opts or {}
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local click = hit(id, w, ROW_H) and not opts.off
  local hov, act = r.ImGui_IsItemHovered(ctx) and not opts.off, r.ImGui_IsItemActive(ctx) and not opts.off
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local top, bot = C.key_top, C.key_bot
  if on and not opts.off then top, bot = C.on_top, C.on_bot elseif hov then top, bot = C.seg_hi, 0x333333FF end
  if act then top, bot = bot, top end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.key_edge, 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x + w - 1, y + ROW_H - 1, top, top, bot, bot)
  local s = clipped(text, w - 4)
  local tw, th = text_w(s)
  text_at(dl, x + (w - tw) / 2, y + (ROW_H - th) / 2, opts.off and C.off or (on and 0x141414FF or C.text), s)
  tip(opts.off and type(opts.off) == "string" and opts.off or opts.tip)
  return click
end
-- keys side by side: list of { id, text, on, opts }; returns the id clicked
local function keys(list, w)
  local each, got = (w - (#list - 1) * 2) / #list, nil
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  for i, k in ipairs(list) do
    local a, b = math.floor(x + (i - 1) * (each + 2)), math.floor(x + (i - 1) * (each + 2) + each)
    r.ImGui_SetCursorScreenPos(ctx, a, y)
    if key(k[1], k[2], k[3], b - a, k[4]) then got = k[1] end
  end
  return got
end

local function head(text, extra)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_Dummy(ctx, 1, 3)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x - PAD, y, x + w + PAD, y + 20, C.headbar)
  text_at(dl, x, y + 3, C.headtext, text, 12, true)
  local click
  if extra then
    local tw = text_w(extra, 12)
    r.ImGui_SetCursorScreenPos(ctx, x + w - tw - 4, y)
    click = hit("head" .. text, tw + 8, 20)
    text_at(dl, x + w - tw, y + 3, r.ImGui_IsItemHovered(ctx) and C.text or C.dim, extra, 12)
  end
  r.ImGui_SetCursorScreenPos(ctx, x, y + 24)
  r.ImGui_Dummy(ctx, 1, 1)
  return click
end

-- a row: the label, then draw(width) beside it
local function row(label, draw, off)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  text_at(r.ImGui_GetWindowDrawList(ctx), x, y + 2, off and C.off or C.label, clipped(label, LABEL_W - 4))
  r.ImGui_SetCursorScreenPos(ctx, x + LABEL_W, y)
  draw(math.max(20, w - LABEL_W))
end

local function num(s) return tonumber(((s or ""):gsub(",", "."):match("[%-%+]?%d*%.?%d+"))) end

-- the wheel on a value, once it has rested for a moment (so scrolling the panel changes nothing)
local function wheel()
  if not r.ImGui_IsItemHovered(ctx) or r.time_precise() - S.wheel_rest < 0.35 then return 0 end
  S.hold_now = true
  local v = r.ImGui_GetMouseWheel(ctx) or 0
  if v ~= 0 then S.claimed = true end
  return v
end

-- a value bar: drag (Shift: fine), wheel, double-click to type, right-click for the default.
-- Returns the new t (0..1) or nil, and done = true when the change is complete.
local function bar(id, t, text, w, o)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  if S.edit.id == id and not o.off then
    r.ImGui_SetNextItemWidth(ctx, w)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.value)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 5, 2)
    if S.edit.first then r.ImGui_SetKeyboardFocusHere(ctx) end
    local enter, s = r.ImGui_InputText(ctx, "##ed" .. id, S.edit.buf, r.ImGui_InputTextFlags_EnterReturnsTrue())
    S.edit.buf = s
    local left = not S.edit.first and not r.ImGui_IsItemActive(ctx)
    S.edit.first = false
    r.ImGui_PopStyleVar(ctx)
    r.ImGui_PopStyleColor(ctx, 2)
    if enter or left then
      S.edit = {}
      local v = num(s)
      if v then return math.max(0, math.min(1, o.parse(v))), true end
    end
    return nil
  end
  hit(id, w, ROW_H)
  local new, done
  if not o.off then
    local fine = r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift() ~= 0
    if r.ImGui_IsItemActivated(ctx) then S.drag = t end
    if r.ImGui_IsItemActive(ctx) and S.drag then
      local dx, dy = r.ImGui_GetMouseDelta(ctx)
      if dx ~= dy then
        S.drag = math.max(0, math.min(1, S.drag + (dx - dy) / w * (fine and 0.1 or 1)))
        new = S.drag
      end
    end
    local wh = wheel()
    if wh ~= 0 then new, done = math.max(0, math.min(1, t + wh * (o.step or 0.01) * (fine and 0.1 or 1))), true end
    if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      S.edit = { id = id, buf = (text:gsub("[^%d%.%-%+]", "")), first = true }
    end
    if r.ImGui_IsItemClicked(ctx, 1) then new, done = o.default, true end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then
      if new or S.moved then done = true end
      new, S.drag, S.moved = new or (done and t) or nil, nil, nil
    elseif new and not done then S.moved = true end
  end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.field, 3)
  if not o.off and t > 0 then
    r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 1, x + 1 + math.max(2, (w - 2) * math.min(1, t)), y + ROW_H - 1, C.fill, 2)
  end
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + ROW_H, C.line, 3)
  local tw, th = text_w(text)
  text_at(dl, x + w - 6 - tw, y + (ROW_H - th) / 2, o.off and C.off or C.value, text)
  tip(o.off and type(o.off) == "string" and o.off or o.tip)
  return new, done
end

local function menu(id, preview, w, off, fill)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  if hit(id, w, ROW_H) and not off then r.ImGui_OpenPopup(ctx, "##m" .. id) end
  local hov = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, hov and not off and 0x141414FF or C.field, 3)
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + ROW_H, C.line, 3)
  text_at(dl, x + 7, y + 2, off and C.off or C.text, clipped(preview, w - 26))
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 14, y + 8, x + w - 6, y + 8, x + w - 10, y + 12, off and C.off or C.icon)
  r.ImGui_SetNextWindowPos(ctx, x, y + ROW_H + 1, r.ImGui_Cond_Appearing())
  r.ImGui_SetNextWindowSizeConstraints(ctx, w, 0, 400, 360)
  if r.ImGui_BeginPopup(ctx, "##m" .. id) then
    fill()
    r.ImGui_EndPopup(ctx)
  end
  return hov
end

local function icon(dl, kind, cx, y, c, bg)
  if kind == "spk" then
    for _, q in ipairs({ cx - 15, cx + 3 }) do
      r.ImGui_DrawList_AddRectFilled(dl, q, y, q + 12, y + 20, c, 2)
      r.ImGui_DrawList_AddCircleFilled(dl, q + 6, y + 5, 1.8, bg)
      r.ImGui_DrawList_AddCircleFilled(dl, q + 6, y + 13, 4, bg)
      r.ImGui_DrawList_AddCircleFilled(dl, q + 6, y + 13, 1.6, c)
    end
  elseif kind == "ph" then
    r.ImGui_DrawList_PathArcTo(dl, cx, y + 11, 9, math.pi, 2 * math.pi, 20)
    r.ImGui_DrawList_PathStroke(dl, c, 0, 2.4)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 12, y + 10, cx - 6, y + 20, c, 2)
    r.ImGui_DrawList_AddRectFilled(dl, cx + 6, y + 10, cx + 12, y + 20, c, 2)
  else
    r.ImGui_DrawList_AddRectFilled(dl, cx - 7, y + 9, cx + 7, y + 11, c)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 1, y + 3, cx + 1, y + 17, c)
  end
end

---------------------------------------------------------------- the monitors
local CARD_H = 62
local function add_menu(list, mono, dim)
  local used, outs = {}, r.GetNumAudioOutputs()
  for _, o in ipairs(list) do used[o.dst] = true end
  for _, k in ipairs({ { "spk", "Speakers" }, { "ph", "Headphones" } }) do
    if r.ImGui_BeginMenu(ctx, k[2]) then
      local any = false
      for ch = 0, outs - 1, 2 do
        local dst = ch + 1 < outs and ch or ch + 1024
        if not used[dst] then
          any = true
          local a = r.GetOutputChannelName(ch) or ""
          if r.ImGui_MenuItem(ctx, ("%s   %s##o%d"):format(out_channels(dst), a, dst)) then
            OUT.add(dst, k[1], #list == 0, mono, dim)
          end
        end
      end
      if not any then r.ImGui_TextColored(ctx, C.dim, "No other outputs on this audio device") end
      r.ImGui_EndMenu(ctx)
    end
  end
end

local function cards(list, mute, mono, dim)
  local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local n = math.max(1, math.floor((w + 7) / 73))
  local cw = math.floor((w - (n - 1) * 7) / n)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  for i = 1, #list + 1 do
    local o = list[i]
    local x = x0 + ((i - 1) % n) * (cw + 7)
    local y = y0 + ((i - 1) // n) * (CARD_H + 6)
    if o then                                      -- its own small menu, top right
      r.ImGui_SetCursorScreenPos(ctx, x + cw - 18, y)
      if hit("cm" .. i, 18, 16) then r.ImGui_OpenPopup(ctx, "##cardmenu" .. i) S.name = o.name or "" end
    end
    local mhov = o and r.ImGui_IsItemHovered(ctx)
    if mhov then tip("Kind, name, remove") end
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    -- (the card's button leaves its top right corner to the menu)
    local click = false
    if o then
      click = hit("card" .. i, cw - 18, 16)
      local hov = r.ImGui_IsItemHovered(ctx)
      r.ImGui_SetCursorScreenPos(ctx, x, y + 16)
      click = hit("cardb" .. i, cw, CARD_H - 16) or click
      hov = hov or r.ImGui_IsItemHovered(ctx)
      local on = chosen(o, mute)
      local lit = on and not mute
      local bg = on and C.card_on or C.card
      local c = on and (lit and C.accent or 0xA04A14FF) or (hov and 0xC4C4C4FF or C.icon)
      r.ImGui_DrawList_AddRectFilled(dl, x, y, x + cw, y + CARD_H, bg, 4)
      r.ImGui_DrawList_AddRect(dl, x, y, x + cw, y + CARD_H, on and c or (hov and 0x5A5A5AFF or C.seg), 4)
      icon(dl, o.kind, x + cw / 2, y + 9, c, bg)
      local s = o.title
      if not o.name and o.kind == "ph" and text_w(s, 12, on) > cw - 6 then s = "Phones" end
      s = clipped(s, cw - 6, 12, on)
      local tw = text_w(s, 12, on)
      text_at(dl, x + (cw - tw) / 2, y + 31, on and C.text or C.label, s, 12, on)
      s = clipped("Out " .. o.chans, cw - 6, 11)
      tw = text_w(s, 11)
      text_at(dl, x + (cw - tw) / 2, y + 45, C.dim, s, 11)
      for q = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, x + cw - 9 + q * 3, y + 7, 1.1, mhov and C.text or C.dim) end
      if hov then
        r.ImGui_SetTooltip(ctx, ("%s\n%s"):format(r.GetOutputChannelName(o.dst & 511) or ("Output " .. o.chans),
          o.kind == "ph" and "Click: on / off" or "Click: listen here (one pair of speakers at a time)\nShift+click: add or remove it"))
      end
      if click then OUT.choose(list, o, mute, r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift() ~= 0) end
      if r.ImGui_BeginPopup(ctx, "##cardmenu" .. i) then
        if r.ImGui_MenuItem(ctx, "Speakers", nil, o.kind == "spk") then OUT.store(o.dst, "spk", o.name) end
        if r.ImGui_MenuItem(ctx, "Headphones", nil, o.kind == "ph") then OUT.store(o.dst, "ph", o.name) end
        r.ImGui_Separator(ctx)
        r.ImGui_TextColored(ctx, C.dim, "Name")
        r.ImGui_SetNextItemWidth(ctx, 140)
        local enter, s2 = r.ImGui_InputText(ctx, "##name", S.name or "", r.ImGui_InputTextFlags_EnterReturnsTrue())
        S.name = s2
        if enter or r.ImGui_IsItemDeactivatedAfterEdit(ctx) then OUT.store(o.dst, o.kind, s2) end
        if enter then r.ImGui_CloseCurrentPopup(ctx) end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Remove from the master") then
          r.RemoveTrackSend(master(), 1, o.i)
          OUT.undo("remove monitor")
        end
        r.ImGui_EndPopup(ctx)
      end
    else
      if hit("add", cw, CARD_H) then r.ImGui_OpenPopup(ctx, "##addmenu") end
      local hov = r.ImGui_IsItemHovered(ctx)
      r.ImGui_DrawList_AddRectFilled(dl, x, y, x + cw, y + CARD_H, C.card, 4)
      r.ImGui_DrawList_AddRect(dl, x, y, x + cw, y + CARD_H, hov and 0x5A5A5AFF or C.seg, 4)
      icon(dl, "+", x + cw / 2, y + 9, hov and 0xC4C4C4FF or C.icon)
      local tw = text_w("Add", 12)
      text_at(dl, x + (cw - tw) / 2, y + 31, C.label, "Add", 12)
      tip("Another output for the master: speakers or headphones. It starts switched off.")
      if r.ImGui_BeginPopup(ctx, "##addmenu") then
        add_menu(list, mono, dim)
        r.ImGui_EndPopup(ctx)
      end
    end
  end
  r.ImGui_SetCursorScreenPos(ctx, x0, y0 + (#list // n + 1) * (CARD_H + 6))
  r.ImGui_Dummy(ctx, 1, 1)
end

local function draw_output()
  local list = OUT.read()
  local mute, dim = OUT.states(list)
  local mono = #list > 0
  for _, o in ipairs(list) do mono = mono and o.mono end
  cards(list, mute, mono, dim)
  local act, first = {}, nil
  for _, o in ipairs(list) do if chosen(o, mute) then act[#act + 1] = o end end
  first = act[1]
  local none = #list == 0 and "The master has no output yet: click Add" or (not first and "Choose a monitor above") or nil
  row("Level", function(w)
    local v = first and (dim and dim[first.dst] and dim[first.dst][1] or first.vol) or 0
    local t, done = bar("level", amp_to_t(v), first and db_text(v) or "-", w, { off = none, default = amp_to_t(1),
      parse = function(d) return amp_to_t(amp(d)) end, step = 0.01,
      tip = "How loud you hear it. The mix and a render stay the same." })
    if t then
      local new = t_to_amp(t)
      for _, o in ipairs(act) do
        local q = dim and dim[o.dst] and dim[o.dst][1] or o.vol
        OUT.volume(o, dim, (o == first or v <= 0) and new or q * new / v)
      end
      if dim then OUT.keep_dim(dim) end
      if done then OUT.undo("monitor level") end
    end
  end, none)
  local off = #list == 0 and none or nil
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local k = keys({
    { "mono", "Mono", mono, { off = off, tip = "Left and right together on every monitor. A render stays stereo." } },
    { "dim", "Dim", dim ~= nil, { off = off, tip = "The monitors 20 dB softer" } },
    { "mute", "Mute", mute ~= nil, { off = off or (not mute and not first and none) or nil, tip = "The monitors silent. A render still sounds." } },
  }, w)
  if k == "mono" then
    for _, o in ipairs(list) do OUT.set(o, "B_MONO", mono and 0 or 1) end
    OUT.undo("mono monitors")
  elseif k == "dim" then OUT.dim(list, dim)
  elseif k == "mute" then OUT.mute(list, mute) end
end

---------------------------------------------------------------- the master
local SCALE = { { -72, 0 }, { -48, .15 }, { -24, .45 }, { -12, .68 }, { -6, .8 }, { 0, .93 }, { 6, 1 } }
local function meter_x(d)
  if d <= SCALE[1][1] then return 0 end
  for i = 2, #SCALE do
    local a, b = SCALE[i - 1], SCALE[i]
    if d <= b[1] then return a[2] + (b[2] - a[2]) * (d - a[1]) / (b[1] - a[1]) end
  end
  return 1
end
local function draw_master()
  local m, dl = master(), r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local now = r.time_precise()
  local fall = (now - S.t) * 30
  S.t = now
  if hit("meter", w, 32) then
    r.Track_GetPeakHoldDB(m, 0, true) r.Track_GetPeakHoldDB(m, 1, true)
  end
  tip("The master's meter. Click: forget the highest peak.")
  for i = 1, 2 do
    local d = math.max(db(r.Track_GetPeakInfo(m, i - 1)), S.meter[i] - fall)
    S.meter[i] = d
    local yy, f = y + (i - 1) * 10, meter_x(d)
    r.ImGui_DrawList_AddRectFilled(dl, x, yy, x + w, yy + 8, C.field, 1)
    for _, z in ipairs({ { 0, meter_x(-15), 0x4FB64FFF }, { meter_x(-15), meter_x(-3), 0xD8B62CFF }, { meter_x(-3), 1, 0xE0402AFF } }) do
      local b = math.min(f, z[2])
      if b > z[1] then r.ImGui_DrawList_AddRectFilled(dl, x + w * z[1], yy + 1, x + w * b, yy + 7, z[3]) end
    end
  end
  for _, d in ipairs({ -48, -24, -12, -6, 0 }) do
    local s = tostring(d)
    text_at(dl, x + w * meter_x(d) - text_w(s, 10) / 2, y + 20, C.dim, s, 10)
  end
  local peak = math.max(r.Track_GetPeakHoldDB(m, 0, false), r.Track_GetPeakHoldDB(m, 1, false)) * 100
  -- (channel 1024: the loudness, whatever REAPER's own master meter shows)
  local l = db(r.Track_GetPeakInfo(m, 1024))
  local yy = y + 35
  text_at(dl, x, yy, C.label, "Peak")
  text_at(dl, x + 34, yy, peak > 0 and 0xE0402AFF or C.value, peak <= -150 and "-inf dB" or ("%.1f dB"):format(r1(peak)))
  local s = l <= -100 and "-inf LUFS" or ("%.1f LUFS"):format(r1(l))
  local tw = text_w(s)
  text_at(dl, x + w - tw, yy, C.value, s)
  local lw = text_w("Loudness")
  if w - tw - lw - 8 > 92 then text_at(dl, x + w - tw - lw - 8, yy, C.label, "Loudness") end
  r.ImGui_SetCursorScreenPos(ctx, x, yy + 20)
  row("Volume", function(bw)
    local v = r.GetMediaTrackInfo_Value(m, "D_VOL")
    local t, done = bar("mvol", amp_to_t(v), db_text(v), bw, { default = amp_to_t(1),
      parse = function(d) return amp_to_t(amp(d)) end, tip = "The master fader: this one is in your render too." })
    if t then
      r.SetMediaTrackInfo_Value(m, "D_VOL", t_to_amp(t))
      if done then r.Undo_OnStateChangeEx2(0, "Studio: master volume", 1, -1) end
    end
  end)
end

---------------------------------------------------------------- solo, metronome, count-in, pre-roll
local function draw_solo()
  local soft = var("solodimen") ~= 0
  row("Other tracks", function(w)
    local k = keys({ { "silent", "Silent", not soft, { tip = "Solo: only the soloed tracks sound" } },
      { "softer", "Softer", soft, { tip = "Solo: the other tracks stay, softer (REAPER's Solo in front). For all projects." } } }, w)
    if (k == "silent" and soft) or (k == "softer" and not soft) then r.Main_OnCommand(40745, 0) end   -- Options: Solo in front
  end)
  local off = not SWS and NEED_SWS or (not soft and "Used with Softer") or nil
  row("Softer by", function(w)
    local d = math.max(-60, math.min(-1, var("solodimdb10") / 10))
    local t, done = bar("solodim", (d + 60) / 59, ("%.0f dB"):format(d), w, { off = off, default = 42 / 59, step = 1 / 59,
      parse = function(v) return (60 - math.abs(v)) / 59 end })
    if t then set_pref("solodimdb10", math.floor(t * 59 - 60 + .5) * 10, done) end
  end, off)
end

local function draw_metronome()
  local sws = not SWS and NEED_SWS or nil
  local on = r.GetToggleCommandState(40364) == 1
  row("Metronome", function(w)
    local k = keys({ { "met", on and "On" or "Off", on, { tip = "The metronome" } },
      { "mplay", "Play", bit("projmetroen", 2), { off = sws, tip = "Clicks while playing (with the metronome on)" } },
      { "mrec", "Record", bit("projmetroen", 4), { off = sws, tip = "Clicks while recording (with the metronome on)" } } }, w)
    if k == "met" then r.Main_OnCommand(40364, 0)                                  -- Options: Toggle metronome
    elseif k == "mplay" then flip("projmetroen", 2)
    elseif k == "mrec" then flip("projmetroen", 4) end
  end)
  -- REAPER keeps two levels: the first beat's and the others'. Volume moves both.
  local a, b = var("projmetrov1"), var("projmetrov2")
  local ratio = (a > 0 and b > 0) and a / b or S.ratio or 2
  S.ratio = ratio
  row("Volume", function(w)
    local t = bar("metvol", amp_to_t(a), db_text(a), w, { off = sws, default = amp_to_t(0.25),
      parse = function(d) return amp_to_t(amp(d)) end, tip = "The first beat's level; the other beats go along" })
    if t then
      local v = t_to_amp(t)
      set_num("projmetrov1", v) set_num("projmetrov2", v / ratio)
    end
  end, sws)
  row("First beat", function(w)
    local d = db(ratio)
    local t = bar("metacc", (d + 6) / 24, ("%+.1f dB"):format(d), w, { off = sws, default = 12 / 24, step = 0.5 / 24,
      parse = function(v) return (v + 6) / 24 end, tip = "How much louder than the other beats" })
    if t then
      S.ratio = 10 ^ ((t * 24 - 6) / 20)
      set_num("projmetrov2", a / S.ratio)
    end
  end, sws)
  row("Output", function(w)
    local cur, list = math.floor(var("metronome_defout")), OUT.read()
    local function name(dst)
      if dst < 0 then return "As the master" end
      for _, o in ipairs(list) do if o.dst == dst then return o.title .. "  " .. o.chans end end
      return "Out " .. out_channels(dst)
    end
    local hov = menu("metout", name(cur), w, sws, function()
      local seen = {}
      local function item(dst)
        if seen[dst] then return end
        seen[dst] = true
        if r.ImGui_MenuItem(ctx, name(dst) .. "##mo" .. dst, nil, dst == cur) then set_pref("metronome_defout", dst, true) end
      end
      item(-1)
      for _, o in ipairs(list) do if o.dst & 512 == 0 then item(o.dst) end end
      r.ImGui_Separator(ctx)
      local n = r.GetNumAudioOutputs()
      for ch = 0, n - 1, 2 do item(ch + 1 < n and ch or ch + 1024) end
    end)
    if hov then
      r.ImGui_SetTooltip(ctx, sws or "Where the click goes, for all projects. A project with its own\nmetronome outputs (More...) keeps those.")
    end
  end, sws)
end

local function bars(id, name, off)
  local v = var(name)
  row("Bars", function(w)
    local l = {}
    for i = 1, 4 do l[i] = { i, tostring(i), math.abs(v - i) < 0.001, { off = off, tip = ("Now: %g"):format(v) } } end
    for _, k in ipairs(l) do k[1] = id .. k[1] end
    local k = keys(l, w)
    if k then set_num(name, tonumber(k:match("%d$"))) end
  end, off)
end
local function draw_countin()
  local sws = not SWS and NEED_SWS or nil
  local p, c = bit("projmetroen", 8), bit("projmetroen", 16)
  row("Before", function(w)
    local k = keys({ { "cplay", "Play", p, { off = sws, tip = "Counts before playback starts" } },
      { "crec", "Record", c, { off = sws, tip = "Counts before recording starts" } } }, w)
    if k then flip("projmetroen", k == "cplay" and 8 or 16) end
  end, sws)
  bars("cb", "projmetrocountin", sws)
  if (p or c) and r.GetToggleCommandState(40364) ~= 1 then
    r.ImGui_PushTextWrapPos(ctx, 0)
    r.ImGui_TextColored(ctx, C.dim, "Counts only with the metronome on. Only the count: switch its Play and Record off.")
    r.ImGui_PopTextWrapPos(ctx)
  end
end
local function draw_preroll()
  row("Before", function(w)
    local k = keys({ { "pplay", "Play", r.GetToggleCommandState(41818) == 1, { tip = "Starts playing a little earlier" } },
      { "prec", "Record", r.GetToggleCommandState(41819) == 1, { tip = "Plays the bars before it, then records" } } }, w)
    if k then r.Main_OnCommand(k == "pplay" and 41818 or 41819, 0) end    -- Pre-roll: Toggle pre-roll on play / record
  end)
  bars("pb", "prerollmeas", not SWS and NEED_SWS or nil)
end

---------------------------------------------------------------- the window
local function title()
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  text_at(dl, x, y + 3, C.text, "STUDIO", 13, true)
  local docked = S.docked                          -- (asked in the window itself: in its scrolling part it says no)
  r.ImGui_SetCursorScreenPos(ctx, x + w - 38, y + 3)
  if hit("dock", 16, 16) then
    S.dock_to = docked and 0 or inspector_dock() or -1
  end
  local c = r.ImGui_IsItemHovered(ctx) and C.text or C.dim
  tip(docked and "Float the panel" or "Dock the panel (beside the inspector when that is docked)")
  r.ImGui_DrawList_AddRect(dl, x + w - 36, y + 5, x + w - 24, y + 16, c, 1)
  r.ImGui_DrawList_AddRectFilled(dl, x + w - 36, y + 5, x + w - 32, y + 16, c)
  r.ImGui_SetCursorScreenPos(ctx, x + w - 16, y + 3)
  if hit("close", 16, 16) then S.close = true end
  c = r.ImGui_IsItemHovered(ctx) and C.text or C.dim
  tip("Close")
  r.ImGui_DrawList_AddLine(dl, x + w - 12, y + 7, x + w - 4, y + 15, c, 1.5)
  r.ImGui_DrawList_AddLine(dl, x + w - 4, y + 7, x + w - 12, y + 15, c, 1.5)
  r.ImGui_SetCursorScreenPos(ctx, x, y + 20)
  r.ImGui_Dummy(ctx, 1, 1)
end

---------------------------------------------------------------- the keys at the foot
-- The inspector's row (its FOOTER and foot_icon), at the same spot of the window: as a tab beside it
-- the icons stay where they are. Change both together.
local FOOT_H, FOOT_PAD = 30, 3
local FOOTER = {
  { "browser", 50124, "Browser (Media Explorer)" },
  { "project", 40021, "Project settings" },
  { "studio", nil, "Close Studio" },
  { "hand", nil, "(not used yet)" },
  { "sep" },
  { "keys", 40377, "Keyboard (virtual MIDI keyboard)" },
}

-- Bitwig's footer icons: light and filled, 16 px
local function foot_icon(dl, kind, x, y, col)
  local bg = C.empty
  if kind == "browser" then
    r.ImGui_DrawList_AddCircle(dl, x + 6.5, y + 6.5, 4.5, col, 0, 2)
    r.ImGui_DrawList_AddLine(dl, x + 10, y + 10, x + 14.5, y + 14.5, col, 2.4)
  elseif kind == "project" then
    -- a page with its top-right corner folded
    r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 1, x + 13, y + 15, col, 1)
    r.ImGui_DrawList_AddTriangleFilled(dl, x + 9, y + 1, x + 13.5, y + 0.5, x + 13.5, y + 5, bg)
    r.ImGui_DrawList_AddTriangleFilled(dl, x + 9, y + 1, x + 9, y + 5, x + 13, y + 5, 0x9A9A9AFF)
  elseif kind == "studio" then
    -- a speaker: body, tweeter, woofer
    r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 0.5, x + 13, y + 15.5, col, 2)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 8, y + 4.2, 1.6, bg)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 8, y + 10.2, 3.6, bg)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 8, y + 10.2, 1.4, col)
  elseif kind == "hand" then
    -- a pointing hand: finger up, palm, knuckles, thumb
    r.ImGui_DrawList_AddRectFilled(dl, x + 6, y + 0.5, x + 8.6, y + 9, col, 1.3)
    r.ImGui_DrawList_AddRectFilled(dl, x + 8.8, y + 5.5, x + 10.8, y + 9, col, 1)
    r.ImGui_DrawList_AddRectFilled(dl, x + 11, y + 6.5, x + 13, y + 9.5, col, 1)
    r.ImGui_DrawList_AddRectFilled(dl, x + 3.2, y + 8.5, x + 6, y + 12, col, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, x + 5, y + 8, x + 13, y + 15.5, col, 2.5)
  elseif kind == "keys" then
    -- a keyboard: white keys with seams, black keys on top
    r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 1, x + 15, y + 15, col, 1)
    for k = 1, 3 do r.ImGui_DrawList_AddLine(dl, x + 1 + k * 3.5, y + 1, x + 1 + k * 3.5, y + 15, bg, 1) end
    for k = 1, 3 do
      local cx = x + 1 + k * 3.5
      r.ImGui_DrawList_AddRectFilled(dl, cx - 1.2, y + 1, cx + 1.2, y + 9, bg)
    end
  end
end

local function footer(x, y, w)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddLine(dl, x, y, x + w, y, C.line, 1)
  r.ImGui_SetCursorScreenPos(ctx, x + FOOT_PAD, y + 5)
  for i, f in ipairs(FOOTER) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 6) end
    local bx, by = r.ImGui_GetCursorScreenPos(ctx)
    if f[1] == "sep" then
      r.ImGui_Dummy(ctx, 2, 20)
      r.ImGui_DrawList_AddLine(dl, bx + 1, by + 3, bx + 1, by + 17, 0x5A5A5AFF, 1)
    else
      if r.ImGui_InvisibleButton(ctx, "##foot" .. i, 20, 20) then
        if f[1] == "studio" then S.close = true
        elseif f[2] then r.defer(function() r.Main_OnCommand(f[2], 0) end) end
      end
      local hov = r.ImGui_IsItemHovered(ctx)
      local on = f[1] == "studio" or f[2] and r.GetToggleCommandState(f[2]) == 1
      foot_icon(dl, f[1], bx + 2, by + 2, on and C.accent or (hov and 0xFFFFFFFF or 0xC4C4C4FF))
      if hov then r.ImGui_SetTooltip(ctx, f[3]) end
    end
  end
end

local STYLE = {
  { r.ImGui_Col_WindowBg, C.empty }, { r.ImGui_Col_ChildBg, 0x00000000 }, { r.ImGui_Col_Text, C.text }, { r.ImGui_Col_Border, C.line },
  { r.ImGui_Col_FrameBg, C.field }, { r.ImGui_Col_FrameBgHovered, 0x1A1A1AFF }, { r.ImGui_Col_FrameBgActive, 0x222222FF },
  { r.ImGui_Col_Header, C.fill }, { r.ImGui_Col_HeaderHovered, 0x3C3C3CFF }, { r.ImGui_Col_HeaderActive, 0x333333FF },
  { r.ImGui_Col_PopupBg, 0x262626FF }, { r.ImGui_Col_TextSelectedBg, 0x56220299 },
  { r.ImGui_Col_ResizeGrip, 0x00000000 }, { r.ImGui_Col_ResizeGripHovered, C.accent }, { r.ImGui_Col_ResizeGripActive, C.accent },
  { r.ImGui_Col_ScrollbarBg, 0x00000000 }, { r.ImGui_Col_ScrollbarGrab, 0x3A3A3AFF },
  { r.ImGui_Col_ScrollbarGrabHovered, 0x4A4A4AFF }, { r.ImGui_Col_ScrollbarGrabActive, C.accent },
  { r.ImGui_Col_Separator, 0x3A3A3AFF }, { r.ImGui_Col_CheckMark, C.accent },
  { r.ImGui_Col_NavHighlight or r.ImGui_Col_NavCursor, C.accent },
}
for i = #STYLE, 1, -1 do if not STYLE[i][1] then table.remove(STYLE, i) end end

local PAL
do
  local ok, p = pcall(dofile, here .. "TK_Theme_Bit_Palette.lua")
  if ok and type(p) == "table" then PAL = p end
end

-- How often it draws: every time while the mouse is on it or something is being changed, 10 times a
-- second while the master sounds, else 4. In between, reading a setting keeps ReaImGui's window alive
-- (without that it is gone after two empty rounds; measured 2026-12-24).
local KEEP = r.ImGui_GetConfigVar and r.ImGui_ConfigVar_MouseDragThreshold and r.ImGui_ConfigVar_MouseDragThreshold()
local function may_rest(now)
  if not KEEP or not S.box or S.busy or S.dock_to or S.want then return false end
  local mx, my = r.GetMousePosition()
  local b = S.box
  if mx >= b[1] and mx <= b[3] and my >= math.min(b[2], b[4]) and my <= math.max(b[2], b[4]) then
    -- (just arrived: a few rounds to find out whether it is really on this window, not on the tab in front)
    S.arrive = (S.arrive or 4) - 1
    if S.hover or S.arrive > 0 then return false end
  else S.arrive = nil end
  return now - S.drawn < (math.max(S.meter[1], S.meter[2]) > -72 and 0.09 or 0.24)
end

-- (asked for once the window is there: on its first frame ReaImGui undoes it when it was docked already)
if r.GetExtState(EXT, "studio_tab") ~= "0" then S.want = inspector_dock() end

local beat_at = 0
local loop
local function rest()                              -- a round without drawing
  r.ImGui_GetConfigVar(ctx, KEEP)
  r.defer(loop)
end
function loop()
  if may_rest(r.time_precise()) then return rest() end
  S.drawn = r.time_precise()
  if PAL then PAL.watch() end
  local now = r.time_precise()                     -- (the inspector's speaker icon is orange while this runs)
  if now - beat_at > 0.5 then
    beat_at = now
    r.SetExtState(EXT, "studio_open", ("%.3f"):format(now), false)
  end
  S.hold, S.hold_now, S.claimed = S.hold_now, nil, nil
  S.frame = (S.frame or 0) + 1
  r.ImGui_PushFont(ctx, font, 13)
  for _, c in ipairs(STYLE) do r.ImGui_PushStyleColor(ctx, c[1](), c[2]) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), PAD, 4)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 6, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)    -- (the window's own; its scrolling part has PAD)
  r.ImGui_SetNextWindowSize(ctx, 250, 820, r.ImGui_Cond_FirstUseEver())
  r.ImGui_SetNextWindowSizeConstraints(ctx, 190, 120, 600, 4000)
  if S.dock_to then r.ImGui_SetNextWindowDockID(ctx, S.dock_to) S.dock_to = nil end
  local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar()
    | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  local visible, open = r.ImGui_Begin(ctx, "Studio", true, flags)
  r.ImGui_PopStyleVar(ctx)
  if visible then
    S.docked = r.ImGui_IsWindowDocked(ctx)
    local wx, wy = r.ImGui_GetWindowPos(ctx)
    local ww, wh = r.ImGui_GetWindowSize(ctx)
    -- the panel scrolls; the keys stay at the bottom
    if r.ImGui_BeginChild(ctx, "##body", 0, -FOOT_H, r.ImGui_ChildFlags_AlwaysUseWindowPadding(),
        S.hold and r.ImGui_WindowFlags_NoScrollWithMouse() or 0) then
      title()
      head("OUTPUT") draw_output()
      head("MASTER") draw_master()
      head("SOLO") draw_solo()
      if head("METRONOME", "More...") then r.Main_OnCommand(40363, 0) end   -- Options: Show metronome/pre-roll settings
      draw_metronome()
      head("COUNT-IN") draw_countin()
      head("PRE-ROLL") draw_preroll()
      r.ImGui_Dummy(ctx, 1, 2)
      local x, y = r.ImGui_GetCursorScreenPos(ctx)
      local w = r.ImGui_GetContentRegionAvail(ctx)
      r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x - PAD, y - 3, x + w + PAD, y - 2, C.line)
      r.ImGui_SetCursorScreenPos(ctx, x, y + 3)
      local k = keys({ { "matrix", "Routing matrix", r.GetToggleCommandState(40251) == 1 }, { "audio", "Audio settings", false } }, w)
      if k == "matrix" then r.Main_OnCommand(40251, 0)                      -- View: Show routing matrix
      elseif k == "audio" then r.defer(function() r.Main_OnCommand(40099, 0) end) end   -- Audio device configuration...
      r.ImGui_EndChild(ctx)
    end
    footer(wx, wy + wh - FOOT_H + 1, ww)
    local dock = r.ImGui_IsWindowDocked(ctx) and tostring(r.ImGui_GetWindowDockID(ctx)) or ""
    if dock ~= S.dock then
      -- (moved by hand, and the inspector is docked: with it or not is remembered)
      if S.dock and not S.want and inspector_dock() then
        r.SetExtState(EXT, "studio_tab", tonumber(dock) == inspector_dock() and "1" or "0", true)
      end
      S.dock = dock
      r.SetExtState(EXT, "studio_in", dock, false)
    end
    if S.want and S.frame >= 2 then
      if tonumber(dock) ~= S.want then S.dock_to = S.want end
      S.want = nil
    end
    S.hover = r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem() | r.ImGui_HoveredFlags_ChildWindows())
    local ax, ay = r.ImGui_PointConvertNative(ctx, wx - 6, wy - 6, true)
    local bx, by = r.ImGui_PointConvertNative(ctx, wx + ww + 6, wy + wh + 6, true)
    S.box = { ax, ay, bx, by }
    S.busy = S.edit.id or S.drag or r.ImGui_IsAnyItemActive(ctx) or r.ImGui_IsMouseDown(ctx, 0)
      or r.ImGui_IsPopupOpen(ctx, "", r.ImGui_PopupFlags_AnyPopupId() | r.ImGui_PopupFlags_AnyPopupLevel())
    if not S.claimed and (r.ImGui_GetMouseWheel(ctx) or 0) ~= 0 then S.wheel_rest = r.time_precise() end
    r.ImGui_End(ctx)
  end
  if not visible then S.box, S.busy = { -1, -1, -1, -1 }, nil end    -- (behind another tab of its docker)
  r.ImGui_PopStyleVar(ctx, 3)
  r.ImGui_PopStyleColor(ctx, #STYLE)
  r.ImGui_PopFont(ctx)
  if TKBIT_STUDIO_TEST then TKBIT_STUDIO_TEST(ctx, S, OUT) end
  if open and not S.close then r.defer(loop) end
end
r.atexit(function()
  r.DeleteExtState(EXT, "studio_open", false)
  r.DeleteExtState(EXT, "studio_in", false)
end)
r.defer(loop)
