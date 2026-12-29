-- @noindex
-- Studio view (TK Theme Bit, Inspector): the same inspector laid out as Studio Pro's, for TK Theme Pro: one
-- narrow strip with the track, the clip, the inserts and sends and the channel's fader under each other, each
-- block with its own arrow to fold it. Only the frame is drawn here: the rows, the menus and what they do are
-- the Inspector's own; the fader, the pan, the keys and the sends are the Devices panel's (TK_Theme_Bit_Studio_View.lua).
-- Which view: SK.view("inspector") in TK_Theme_Bit_Skin.lua (Automatic: this one with TK Theme Pro loaded).
local r = reaper
local I = { TOP = 23, ROW = 28, BAR = 25, CHMIN = 330, CHLOW = 210, GRIP = 9, LIST = 21, GAP = 6 }
local ctx, font, bold, IC, IU, e
local V, G
local S = { off = 0 }                         -- (what this view keeps, the strip's own state too)

-- the Devices panel's greys: what the strip is drawn in
local C = {
  accent = 0xFF6000FF, text = 0xE6E6E6FF, dim = 0x8A8A8AFF, label = 0xB9B4B4FF, headtext = 0xCFCFCFFF,
  seg_hi = 0x444444FF, key_top = 0x363636FF, dev = 0x242424FF, dev_strip = 0x1A1A1AFF, icon = 0x9A9A9AFF,
}
-- Studio Pro's greys, whatever tint the theme has (SK.neutral in TK_Theme_Bit_Skin.lua); the light look keeps its own
local GREYS = { id = "insp", base = "1C1D1F", panel = "2B2D2F", raised = "46494D", glass = "0C0D0F", dim = "72767B",
  soft = "B2B6BA", text = "E0E3E6", ink = "FFFFFF" }
-- what stands on them: the ground the rows lie on, a box and its outline
local function greys()
  local SK = r.TKBIT_SKIN
  if SK and SK.on and SK.light then C.body, C.box, C.line, C.over = 0x1A1A1AFF, 0x282828FF, 0x444444FF, 0x9A9A9AFF
  else C.body, C.box, C.line, C.over = 0x2D2D2DFF, 0x222222FF, 0x141414FF, 0x6A6A6AFF end
end
local U, H = {}, {}
function U.mixc(a, b, t)
  local function ch(c, s) return (c >> s) & 0xFF end
  local o = 0
  for _, s in ipairs({ 24, 16, 8, 0 }) do
    o = o | (math.floor(ch(a, s) + (ch(b, s) - ch(a, s)) * t + 0.5) << s)
  end
  return o
end
function U.text_col(col, s)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), col)
  r.ImGui_Text(ctx, s)
  r.ImGui_PopStyleColor(ctx)
end
function U.mhead(s)
  r.ImGui_PushFont(ctx, bold, 11)
  U.text_col(C.accent, (s or ""):upper())
  r.ImGui_PopFont(ctx)
end
function U.mi(label, short, sel, enabled, keep)
  local vis = label:gsub("##.*$", "")
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_PushFont(ctx, bold, 13)
  local tw = r.ImGui_CalcTextSize(ctx, vis)
  r.ImGui_PopFont(ctx)
  local w = math.max(34 + tw, (r.ImGui_GetContentRegionAvail(ctx)), 150)
  local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
  if enabled == false then r.ImGui_BeginDisabled(ctx) end
  local flag = keep and (r.ImGui_SelectableFlags_NoAutoClosePopups or r.ImGui_SelectableFlags_DontClosePopups)() or 0
  local hit = r.ImGui_Selectable(ctx, "##mi" .. label, false, flag, w, 20)
  if enabled == false then r.ImGui_EndDisabled(ctx) end
  if sel then
    r.ImGui_DrawList_AddLine(dl, x0 + 5, y0 + 10, x0 + 8.5, y0 + 14, C.accent, 2)
    r.ImGui_DrawList_AddLine(dl, x0 + 8.5, y0 + 14, x0 + 15, y0 + 5, C.accent, 2)
  end
  r.ImGui_DrawList_AddTextEx(dl, bold, 13, x0 + 24, y0 + 3, enabled == false and 0x5A5A5AFF or C.text, vis)
  return hit and enabled ~= false
end
function U.power(dl, cx, cy, col)
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, 4.5, -math.pi * 0.3, math.pi * 1.3, 12)
  r.ImGui_DrawList_PathStroke(dl, col, 0, 1.5)
  r.ImGui_DrawList_AddLine(dl, cx, cy - 6, cx, cy - 1, col, 1.5)
end
function H.mods()
  local m = r.ImGui_GetKeyMods(ctx)
  return (m & r.ImGui_Mod_Shift()) ~= 0, (m & r.ImGui_Mod_Ctrl()) ~= 0, (m & r.ImGui_Mod_Alt()) ~= 0
end
function H.later(fn) r.defer(fn) end           -- (outside this frame)

function I.init(env)
  e = env
  ctx, font, bold, IC, IU = e.ctx, e.font, e.bold, e.C, e.U
  local ok, v = pcall(dofile, e.dir .. "TK_Theme_Bit_Studio_View.lua")
  if not ok or type(v) ~= "table" or not v.G then return false end
  V, G = v, v.G
  V.init({ notes = e.U.NT, M = {}, F = {}, S = S, H = H, U = U, D = {}, C = C, RC = {}, GAP = 14,
    ctx = function() return ctx end, fonts = function() return font, bold end })
  local SK = r.TKBIT_SKIN
  if SK then SK.neutral = function() return I.on() and r.GetExtState("TK Theme Bit", "studio_greys") ~= "theme" and GREYS end end
  return true
end
function I.on()
  local SK = r.TKBIT_SKIN
  return V ~= nil and SK ~= nil and SK.view ~= nil and SK.view("inspector") == "studio"
end

---------------------------------------------------------------- what is open, and what is shown
local folds
local function load_folds()
  folds = {}
  for k, v in (r.GetExtState(IU.EXT, "insp_folds") or ""):gmatch("(%w+)=(%d)") do folds[k] = v == "1" end
end
local function get(k, default)
  if not folds then load_folds() end
  if folds[k] == nil then return default end
  return folds[k]
end
local function put(k, v)
  if not folds then load_folds() end
  folds[k] = v
  local out = {}
  for n, on in pairs(folds) do out[#out + 1] = n .. "=" .. (on and 1 or 0) end
  table.sort(out)
  r.SetExtState(IU.EXT, "insp_folds", table.concat(out, ","), true)
end

---------------------------------------------------------------- pieces
local function bar(dl, x0, y, x1)                -- a block's bar: dark on the ground, a line over and under it
  G.rect(dl, x0, y, x1, y + I.BAR, 0x0A0A0AFF)
  G.rect(dl, x0, y + 1, x1, y + I.BAR - 1, 0x1A1A1AFF)
end
-- what a track or a clip is: a wave, keys or a folder
local function kind_icon(dl, kind, cx, cy, col)
  if kind == "midi" then
    G.rect(dl, cx - 7, cy - 4.5, cx + 7, cy + 4.5, col, 1)
    for k = -1, 1 do G.rect(dl, cx + k * 3.5 - 1, cy - 4.5, cx + k * 3.5 + 1, cy + 1, 0x141414FF) end
  elseif kind == "folder" then
    G.rect(dl, cx - 6.5, cy - 5, cx - 1, cy, col, 1)
    G.rect(dl, cx - 6.5, cy - 3.5, cx + 6.5, cy + 4.5, col, 1)
  else
    local px, py
    for k, h in ipairs({ 0, 3, -2, 5.5, -4, 5.5, -2, 3, 0 }) do
      local nx, ny = cx - 8 + (k - 1) * 2, cy + 1.5 - h
      if px then G.line(dl, px, py, nx, ny, col, 1.3) end
      px, py = nx, ny
    end
  end
end
-- a tick box at the right of its row
local function tick_row(label, id, on, tip, set)
  e.row(label, function(w)
    r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + w - 18)
    if IU.tick(id, nil, on) then set() end
    if tip and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end
  end)
end
-- a block: its bar with an arrow, and its rows when it is open. key: whose parts and actions a right-click offers;
-- col: a clip's colour at the left; bare: without a bar (the track's: its row at the top has the arrow)
local function rows(id, key, draw)
  IU.ctx_key, IU.nohead = key, true
  e.block("##si" .. id, draw)
  IU.nohead, IU.only = false, nil
end
local function section(id, title, open, key, draw, extra, extra_tip, col)
  open = get(id, open)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  bar(dl, x, y, x + w)
  local room = w
  if extra then
    local ew = G.tw(extra, 11) + 14
    room = w - ew - 8
    local hit, hov = G.area("##six" .. id, x + room, y + 4, ew, 17, extra_tip)
    G.rect(dl, x + room, y + 4, x + room + ew, y + 21, hov and C.seg_hi or C.key_top, 2)
    G.edge(dl, x + room, y + 4, x + room + ew, y + 21, C.line, 2)
    G.text(dl, x + room + ew / 2, y + 13, extra, C.text, 11, false, "c")
    if hit then H.later(IU.MED.open) end
  end
  local hit, hov = G.area("##sih" .. id, x, y, room, I.BAR - 1)
  if hit then open = not open put(id, open) end
  if hov and r.ImGui_IsMouseClicked(ctx, 1) then S.mkey, IU.want_menu = key, true end
  local ic = hov and C.text or C.label
  local ax = x
  if col then G.rect(dl, x, y + 1, x + 8, y + I.BAR - 1, col) ax = x + 7 end
  if open then G.down(dl, ax + 12, y + 12.5, ic)
  else r.ImGui_DrawList_AddTriangleFilled(dl, ax + 10, y + 8.5, ax + 10, y + 16.5, ax + 14.5, y + 12.5, ic) end
  G.text(dl, ax + 23, y + 12.5, G.fit(title, room - (ax - x) - 28, 12), hov and C.text or C.headtext, 12)
  r.ImGui_SetCursorScreenPos(ctx, x, y)          -- (the bars lie against each other)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 8, 0)
  r.ImGui_Dummy(ctx, w, I.BAR - 1)
  r.ImGui_PopStyleVar(ctx)
  if open then rows(id, key, draw) end
end
-- one of the clip's own parts at a time (draw_clip is the Inspector's)
local function clip_part(item, only)
  IU.only = only
  e.draw_clip(item)
  IU.only = nil
end

---------------------------------------------------------------- the track
local AUTO = { [0] = "Trim/Read", "Read", "Touch", "Write", "Latch", "Latch Preview" }
local BASE = { { -1, "Project default" }, { 1, "Beats" }, { 2, "Beats (position only)" }, { 0, "Time" } }
local function pick_row(label, id, now, list, set)
  e.row(label, function(w)
    local cur, at = "?", 1
    for k, o in ipairs(list) do if o[1] == now then cur, at = o[2], k end end
    e.combo_box(id, cur, w, function()
      for _, o in ipairs(list) do if r.ImGui_Selectable(ctx, o[2], o[1] == now) then set(o[1]) end end
    end, function(d)
      local o = list[math.max(1, math.min(#list, at + d))]
      if o[1] ~= now then set(o[1]) end
    end)
  end)
end
local function track_rows(tr, master)
  local list = {}
  for k = 0, 5 do list[k + 1] = { k, AUTO[k] } end
  pick_row("Automation", "siauto", math.floor(r.GetMediaTrackInfo_Value(tr, "I_AUTOMODE")), list, function(v)
    r.SetTrackAutomationMode(tr, v)
    e.undo("automation mode")
  end)
  if master then return end
  pick_row("Timebase", "sibase", math.floor(r.GetMediaTrackInfo_Value(tr, "C_BEATATTACHMODE")), BASE, function(v)
    r.SetMediaTrackInfo_Value(tr, "C_BEATATTACHMODE", v)
    e.undo("track timebase")
  end)
  e.row("Delay", function()
    local flag = math.floor(r.GetMediaTrackInfo_Value(tr, "I_PLAY_OFFSET_FLAG"))      -- (&1: off, &2: in samples)
    local v = r.GetMediaTrackInfo_Value(tr, "D_PLAY_OFFSET")
    local rate = r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)
    if flag & 2 ~= 0 then v = v / (rate > 0 and rate or 48000) end
    if flag & 1 ~= 0 then v = 0 end
    local steps, typed, reset, done = e.dragbox("sidelay", ("%.1f ms"):format(v * 1000), { can_reset = true, step_px = 3 })
    local new
    if steps ~= 0 then new = v + steps * (H.mods() and 0.0001 or 0.001) end
    local n = typed and tonumber((typed:gsub(",", "."):match("[-+]?%d*%.?%d+")))
    if n then new = n / 1000 end
    if reset then new = 0 end
    if new then
      new = math.max(-2, math.min(2, new))
      if math.abs(new) < 0.00005 then new = 0 end
      r.SetMediaTrackInfo_Value(tr, "D_PLAY_OFFSET", new)
      r.SetMediaTrackInfo_Value(tr, "I_PLAY_OFFSET_FLAG", new == 0 and 1 or 0)
    end
    if done then e.undo("track delay") end
    if r.ImGui_IsItemHovered(ctx) and not r.ImGui_IsMouseDown(ctx, 0) then
      r.ImGui_SetTooltip(ctx, "This track plays later (or earlier, below 0).\nDrag (Shift: fine), double-click: type, right-click: 0")
    end
  end)
  if IU.KEY and not IU.hidden["track.key"] then e.row("Key", function(w) IU.key_row(tr, w) end) end
  if IU.GR and not IU.hidden["track.groove"] then e.row("Groove", function(w) IU.groove_row(tr, w) end) end
  if (tonumber(r.GetAppVersion():match("^(%d+)")) or 0) >= 7 then
    local on = math.floor(r.GetMediaTrackInfo_Value(tr, "I_FREEMODE")) == 2
    tick_row("Lanes", "silanes", on, "Fixed item lanes: takes and versions under each other", function()
      r.SetMediaTrackInfo_Value(tr, "I_FREEMODE", on and 0 or 2)
      r.UpdateTimeline()
      e.undo("fixed lanes")
    end)
  end
  if V.has_notes() then                         -- (the track's notes over the whole width, as Studio Pro's)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w = r.ImGui_GetContentRegionAvail(ctx)
    local sw = V.note_both(tr) and V.NSW + 6 or 0       -- (the room for: TK Notes' or REAPER's)
    G.rect(dl, x, y, x + w, y + 20, C.box, 2)
    if sw > 0 then V.note_switch(dl, tr, x + 4, y + 3, V.NSW) end
    local note, tip = V.note(tr)
    local first = note:match("[^\r\n]+") or ""
    local hit, hov = G.area("##sinote", x + sw, y, w - sw, 20, tip)
    G.edge(dl, x, y, x + w, y + 20, hov and C.over or C.line, 2)
    local ic = hov and C.text or C.label
    if sw == 0 then                             -- (a sheet and a pencil)
      G.edge(dl, x + 6, y + 5, x + 15, y + 16, ic, 1, 1.2)
      G.line(dl, x + 10, y + 11.5, x + 17, y + 4.5, ic, 1.8)
    end
    G.text(dl, x + w - 7, y + 10.5, G.fit(first ~= "" and first or "Notes", w - (sw > 0 and sw + 14 or 32), 12), first ~= "" and C.text or C.dim, 12, false, "r")
    if hit then S.note_row = true r.ImGui_OpenPopup(ctx, "##svnotes") end
    if S.note_row then V.note_menu(tr) end
  end
end

---------------------------------------------------------------- the clip
local function clip_rows(item, take)
  clip_part(item, { time = true })
  e.row("Volume", function()
    local v = r.GetMediaItemInfo_Value(item, "D_VOL")
    local t, moved, done = e.vbox("sivol", e.amp_to_t(v), e.amp_db(v), { default = e.amp_to_t(1), parse = e.parse_db })
    if moved then e.for_items(function(it) r.SetMediaItemInfo_Value(it, "D_VOL", e.t_to_amp(t)) end) end
    if done then e.undo("clip volume") end
  end)
  if take then
    e.row("Transpose", function()
      local p = r.GetMediaItemTakeInfo_Value(take, "D_PITCH")
      local s = (math.abs(p - math.floor(p + 0.5)) < 0.005 and "%+d st" or "%+.2f st"):format(math.abs(p - math.floor(p + 0.5)) < 0.005 and math.floor(p + 0.5) or p)
      if s == "+0 st" then s = "0 st" end
      local steps, typed, reset, done = e.dragbox("sipitch", s, { can_reset = true })
      local n = typed and tonumber((typed:gsub(",", "."):match("[-+]?%d*%.?%d+")))
      local d = steps ~= 0 and steps * (H.mods() and 0.1 or 1) or nil
      if reset then n = 0 end
      if d or n then
        e.for_items(function(_, tk)
          if tk then
            local v = n or r.GetMediaItemTakeInfo_Value(tk, "D_PITCH") + d
            r.SetMediaItemTakeInfo_Value(tk, "D_PITCH", math.max(-96, math.min(96, v)))
          end
        end)
      end
      if done then e.undo("clip transpose") end
    end)
  end
  clip_part(item, { fades = true })
  local loop = r.GetMediaItemInfo_Value(item, "B_LOOPSRC") ~= 0
  tick_row("Loop", "siloop", loop, "Repeat the source when the clip is longer", function()
    e.for_items(function(it) r.SetMediaItemInfo_Value(it, "B_LOOPSRC", loop and 0 or 1) end)
    e.undo("clip loop")
  end)
end
local function clip_sections(item, take)
  local midi = take and r.TakeIsMIDI(take)
  local key = midi and "midi" or "audio"
  local on = function(part) return not IU.hidden[key .. "." .. part] end
  local count = r.CountSelectedMediaItems(0)
  local name = take and r.GetTakeName(take) or ""
  local nc = r.GetDisplayedMediaItemColor(item)  -- (its own, or its track's)
  local face = 0x7F7F7FFF
  if nc ~= 0 then
    local R, Gr, Bl = r.ColorFromNative(nc & 0xFFFFFF)
    face = (R << 24) | (Gr << 16) | (Bl << 8) | 0xFF
    local SK = r.TKBIT_SKIN
    if SK and SK.keep then SK.keep(face) end
  end
  section("clip", count > 1 and count .. " clips" or name ~= "" and name or "Clip", true, key,
    function() clip_rows(item, take) end, midi and IU.MED and "Editor" or nil, "Open in the MIDI editor", face)
  if #IU.actions[key] > 0 or IU.pick and IU.pick.key == key then section("clipacts", "Clip actions", true, key, IU.draw_actions) end
  section("clipmore", "Clip details", false, key, function()
    clip_part(item, { colour = true, signature = true, loop = true, state = true })
  end)
  if not take then return end
  if on("fx") then
    local n = r.TakeFX_GetCount(take)
    section("clipfx", n > 0 and ("Item FX (" .. n .. ")") or "Item FX", false, key, function() IU.draw_fx(take) end)
  end
  if not midi then
    if on("event") then section("clipaudio", "Audio event", false, key, function() e.draw_audio_event(item, take) end) end
    return
  end
  local _, notes = r.MIDI_CountEvts(take)
  if notes == 0 then return end
  if on("notes") then section("clipnotes", "Notes (" .. notes .. ")", false, key, function() e.draw_notes(take) end) end
  if on("ops") and IU.NM then section("clipops", "Operators", false, key, function() IU.draw_ops(take) end) end
  if on("expr") then section("clipexpr", "Expressions", false, key, function() e.draw_expressions(take) end) end
end

---------------------------------------------------------------- inserts
local function fx_name(tr, i)
  local _, n = r.TrackFX_GetFXName(tr, i, "")
  return (n:gsub("^%w+:%s*", ""):gsub("%s*%(.-%)$", ""))
end
local function add_fx(tr)                       -- REAPER's FX browser adds to the selected track
  H.later(function()
    if not r.ValidatePtr(tr, "MediaTrack*") then return end
    if not r.IsTrackSelected(tr) or r.CountSelectedTracks2(0, true) > 1 then V.select(tr) end
    r.Main_OnCommand(40271, 0)                  -- View: Show FX browser window
  end)
end
-- the head of a list: its power key, its name, an arrow and a plus (as Studio Pro's Inserts and Sends)
local function list_head(dl, id, x, y, w, name, on, power_tip, arrow_tip, plus_tip)
  local h = I.LIST
  G.rect(dl, x, y, x + w, y + h, 0x232323FF)
  local pw = G.area("##si" .. id .. "en", x + 1, y, 18, h, power_tip)
  U.power(dl, x + 11, y + 11, on and C.accent or C.dim)
  G.text(dl, x + 21, y + 10.5, G.fit(name, w - 60, 12), C.headtext, 12)
  local ar, ahov
  if arrow_tip then
    ar, ahov = G.area("##si" .. id .. "menu", x + w - 36, y, 17, h, arrow_tip)
    G.down(dl, x + w - 27, y + 11, ahov and C.text or C.dim)
  end
  local pl, phov
  if plus_tip then
    pl, phov = G.area("##si" .. id .. "add", x + w - 18, y, 18, h, plus_tip)
    G.plus(dl, x + w - 10, y + 10.5, phov and C.text or C.label, 4)
  end
  return pw, ar, pl
end
local function inserts(tr, x, y, w, h, dl)
  local on = r.GetMediaTrackInfo_Value(tr, "I_FXEN") >= 0.5
  local pw, ar, pl = list_head(dl, "fx", x, y, w, "Inserts", on, on and "Switch all inserts off" or "Switch the inserts on",
    "The FX chain", "Add a device: REAPER's FX browser")
  if pw then
    r.SetMediaTrackInfo_Value(tr, "I_FXEN", on and 0 or 1)
    e.undo("inserts on / off")
  end
  if ar then r.ImGui_OpenPopup(ctx, "##siaddm") end
  if pl then add_fx(tr) end
  local n, ROW = r.TrackFX_GetCount(tr), I.LIST
  y, h = y + ROW, h - ROW
  local rows = math.max(1, math.floor(h / ROW))
  local first = math.max(0, math.min(S.fxoff or 0, n - rows))
  if n > rows and r.ImGui_IsMouseHoveringRect(ctx, x, y, x + w, y + h) then
    local wv = r.ImGui_GetMouseWheel(ctx)
    if wv and wv ~= 0 then first = math.max(0, math.min(n - rows, first + (wv > 0 and -1 or 1))) end
  end
  S.fxoff = first
  local move, menu
  for k = 1, math.min(rows, n) do
    local i, cy = first + k - 1, y + (k - 1) * ROW
    local name = fx_name(tr, i)
    local fon, off = r.TrackFX_GetEnabled(tr, i), r.TrackFX_GetOffline(tr, i)
    if G.area("##sifxon" .. i, x + 1, cy, 18, ROW, fon and "Bypass" or "Switch on") then
      r.TrackFX_SetEnabled(tr, i, not fon)
      e.undo("FX bypass")
    end
    local fhit, fhov = G.area("##sifx" .. i, x + 19, cy, w - 19 - 18, ROW,
      name .. (off and "  (offline)" or "") .. "\nClick: its window, drag: another place, right-click: menu")
    local want = fhov and r.ImGui_IsMouseClicked(ctx, 1)
    if fhit then r.TrackFX_Show(tr, i, r.TrackFX_GetOpen(tr, i) and 2 or 3) end
    if r.ImGui_BeginDragDropSource(ctx) then
      r.ImGui_SetDragDropPayload(ctx, "TKBIT_FX", tostring(i))
      r.ImGui_Text(ctx, name)
      r.ImGui_EndDragDropSource(ctx)
    end
    if r.ImGui_BeginDragDropTarget(ctx) then
      local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, "TKBIT_FX")
      if ok then move = { tonumber(payload), i } end
      r.ImGui_EndDragDropTarget(ctx)
    end
    local ahit, ahov = G.area("##sifxm" .. i, x + w - 18, cy, 18, ROW, "Menu")
    if ahit or want then menu = { tr = tr, i = i, g = r.TrackFX_GetFXGUID(tr, i), name = name } end
    G.rect(dl, x, cy, x + w, cy + ROW, (fhov or ahov) and 0x363636FF or 0x2C2C2CFF)
    G.line(dl, x, cy + ROW - 0.5, x + w, cy + ROW - 0.5, 0x1A1A1AFF, 1)
    if r.TrackFX_GetOpen(tr, i) then G.rect(dl, x, cy, x + 2, cy + ROW - 1, C.accent) end
    U.power(dl, x + 11, cy + 11, fon and not off and C.accent or C.dim)
    G.text(dl, x + 21, cy + 10, G.fit(name, w - 21 - 18, 11), fon and not off and C.text or C.dim, 11)
    G.down(dl, x + w - 10, cy + 11, ahov and C.text or 0x6A6A6AFF)
  end
  if n > rows then G.text(dl, x + w - 40, y - 10, ("%d/%d"):format(first + rows, n), C.dim, 9, false, "r") end
  if move then e.fxmove.move(tr, move[1], move[2]) end
  if menu then IU.devm = menu r.ImGui_OpenPopup(ctx, "##idevmenu") end
  IU.devmenu()
  if r.ImGui_BeginPopup(ctx, "##siaddm") then
    U.mhead("Inserts")
    if U.mi("Add device...") then add_fx(tr) end
    if U.mi("FX chain window") then H.later(function() r.TrackFX_Show(tr, 0, 1) end) end
    if U.mi("Save as FX chain...", nil, nil, n > 0) then H.later(function() e.save_chain(tr) end) end
    if n > 0 then
      r.ImGui_Separator(ctx)
      local active = false
      for i = 0, n - 1 do if not r.TrackFX_GetOffline(tr, i) then active = true end end
      if U.mi("Active (off: no CPU)", nil, active) then
        for i = 0, n - 1 do r.TrackFX_SetOffline(tr, i, active) end
        e.undo(active and "devices offline" or "devices online")
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end
local function sends(tr, x, y, w, h, dl)
  local master = tr == r.GetMasterTrack(0)
  local n, on = 0, false
  local function each(fn)
    for cat = 0, 1 do
      for i = 0, r.GetTrackNumSends(tr, cat) - 1 do fn(cat, i) end
    end
  end
  each(function(cat, i)
    n = n + 1
    if r.GetTrackSendInfo_Value(tr, cat, i, "B_MUTE") < 0.5 then on = true end
  end)
  local pw, _, pl = list_head(dl, "sn", x, y, w, "Sends", on, on and "Mute all sends" or "Switch the sends on", nil, not master and "New send" or nil)
  if pw and n > 0 then
    each(function(cat, i) r.SetTrackSendInfo_Value(tr, cat, i, "B_MUTE", on and 1 or 0) end)
    e.undo("sends on / off")
  end
  if pl then r.ImGui_OpenPopup(ctx, "##svsend") end
  if h >= I.LIST + 42 then V.sends(tr, x + 1, y + I.LIST + 3, w - 2, h - I.LIST - 3, dl, true)
  elseif not master then V.send_new(tr) end
end

---------------------------------------------------------------- the channel
-- from the top: input, output, pan, the keys, the level, the meter with its scale beside the fader, automation,
-- number and notes. In a low one the automation goes first, then input and output, then the number
local KEY = 0x00000050
local function channel_in(tr, x, y, w, h, dl)
  local master = tr == r.GetMasterTrack(0)
  local L = x + 5
  local bw = math.min(w - 10, 150)
  if bw < w - 10 then L = math.floor(x + (w - bw) / 2) end
  local mid = math.floor(x + w / 2)
  local cy, foot = y + 6, y + h - 4
  local free = foot - cy - 172
  local row_auto = free >= 24 if row_auto then free = free - 24 end
  local row_io = not master and free >= 42 if row_io then free = free - 42 end
  local row_num = free >= 22
  local function field(id, s, popup, tip)
    local hit, hov = G.area(id, L, cy, bw, 17, tip)
    G.rect(dl, L, cy, L + bw, cy + 17, 0x000000A0, 3)
    if hov then G.edge(dl, L, cy, L + bw, cy + 17, C.label, 3) end
    G.text(dl, L + bw / 2, cy + 9, G.fit(s, bw - 8, 11), C.text, 11, false, "c")
    if hit then r.ImGui_OpenPopup(ctx, popup) end
    cy = cy + 21
  end
  if row_io then
    field("##svinb", V.input_name(math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))), "##svin", "Record input")
    V.input_menu(tr)
    field("##svoutb", r.GetMediaTrackInfo_Value(tr, "B_MAINSEND") >= 0.5 and G.parent(tr) or "No output", "##svout", "Output")
    V.output_menu(tr)
  end
  G.pan(tr, dl, L, cy, bw)
  cy = cy + 38
  local half = math.min(math.floor((bw - 6) / 2), 44)
  local kx = mid - half
  local mute, solo = r.GetMediaTrackInfo_Value(tr, "B_MUTE") >= 0.5, r.GetMediaTrackInfo_Value(tr, "I_SOLO") > 0
  if G.key(dl, "##svm", kx, cy, half, "M", mute, G.RED, "Mute", KEY) then r.SetTrackUIMute(tr, mute and 0 or 1, 2) end
  if G.key(dl, "##svs", kx + half, cy, half, "S", solo, G.GOLD, "Solo", KEY) then r.SetTrackUISolo(tr, solo and 0 or 1, 2) end
  cy = cy + 21
  if not master then
    local arm, mon = r.GetMediaTrackInfo_Value(tr, "I_RECARM") >= 0.5, math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECMON"))
    if G.key(dl, "##svr", kx, cy, half, function(a, b, ink) r.ImGui_DrawList_AddCircleFilled(dl, a, b, 4.5, ink, 16) end, arm, G.REC, "Record arm", KEY) then
      r.SetTrackUIRecArm(tr, arm and 0 or 1, 2)
    end
    if G.key(dl, "##svi", kx + half, cy, half, function(a, b, ink)
      r.ImGui_DrawList_AddCircle(dl, a, b, 4.5, ink, 16, 1.2)
      r.ImGui_DrawList_PathArcTo(dl, a, b, 4.5, math.pi / 2, math.pi * 1.5, 10)
      r.ImGui_DrawList_PathFillConvex(dl, ink)
      if mon == 2 then G.text(dl, a + 8, b, "A", ink, 10) end
    end, mon > 0, G.MON, "Monitor the input: " .. ({ [0] = "off", "on", "auto (not while playing)" })[mon], KEY) then
      r.SetTrackUIInputMonitor(tr, (mon + 1) % 3, 2)
    end
    cy = cy + 21
  end
  -- from below: number and notes, automation
  if row_num then
    foot = foot - 20
    if not master then G.text(dl, L + 13, foot + 11, tostring(math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER"))), C.text, 12, true, "c") end
    if V.has_notes() and not master then
      local note, tip = V.note(tr)
      local nx = L + bw - 15
      local hit, hov = G.area("##svnote", nx - 10, foot + 1, 20, 20, tip)
      local ic = (hov or note ~= "") and C.text or C.dim
      G.edge(dl, nx - 5, foot + 5, nx + 5, foot + 17, ic, 1, 1.2)
      for k = 0, 2 do G.line(dl, nx - 2.5, foot + 8 + k * 3, nx + (k == 2 and 0.5 or 2.5), foot + 8 + k * 3, ic, 1) end
      if hit then S.note_row = false r.ImGui_OpenPopup(ctx, "##svnotes") end
      if not S.note_row then V.note_menu(tr) end
    end
  end
  if row_auto then
    foot = foot - 24
    local mode = math.floor(r.GetMediaTrackInfo_Value(tr, "I_AUTOMODE"))
    local hit, hov = G.area("##svauto", L + 2, foot + 4, bw - 4, 17, "Automation mode")
    G.rect(dl, L + 2, foot + 4, L + bw - 2, foot + 21, 0x00000080, 1)
    if hov then G.edge(dl, L + 2, foot + 4, L + bw - 2, foot + 21, C.label, 1) end
    G.text(dl, L + bw / 2, foot + 13, "Auto: " .. (G.AUTO[mode] or "?"), mode > 0 and C.text or C.label, 11, false, "c")
    if hit then r.ImGui_OpenPopup(ctx, "##svautom") end
    V.auto_menu(tr, mode)
  end
  V.mfader(tr, dl, x, w, cy + 4, foot - 3)
end
local function channel(tr, x, y, w, h, dl, col)
  V.ink(col, function() channel_in(tr, x, y, w, h, dl) end)
end

---------------------------------------------------------------- the title and the menu
local MODES = { { "auto", "Automatic" }, { "bitwig", "Bitwig" }, { "studio", "Studio Pro" } }
function I.layout_items()                       -- (in this menu and in the Bitwig view's)
  local SK = r.TKBIT_SKIN
  U.mhead("Layout of the Inspector")
  for _, m in ipairs(MODES) do
    if U.mi(m[2] .. "##siv", nil, SK.view_mode("inspector") == m[1]) then SK.view_set(m[1], "inspector") end
    if m[1] == "auto" and r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "As Studio Pro with TK Theme Pro loaded, else as Bitwig")
    end
  end
  if e.U.NT then
    r.ImGui_Separator(ctx)
    e.U.NT.menu(U.mhead, U.mi, ctx)
  end
end
local function menu(has_clip)
  if not r.ImGui_BeginPopup(ctx, "##simenu") then return end
  U.mhead("Show")
  for _, p in ipairs({ { "track", "Track" }, { "clip", "Clip" }, { "lists", "Inserts and sends", true }, { "channel", "Channel", true } }) do
    local on = get("show" .. p[1], true) and (not p[3] or get("showbottom", true))
    if U.mi(p[2], nil, on, nil, true) then
      put("show" .. p[1], not on)
      if p[3] and not on then put("showbottom", true) end
    end
  end
  r.ImGui_Separator(ctx)
  if U.mi("Parts and actions for tracks...") then S.mkey, IU.want_menu = "track", true end
  if has_clip and U.mi("Parts and actions for clips...") then S.mkey, IU.want_menu = has_clip, true end
  r.ImGui_Separator(ctx)
  I.layout_items()
  r.ImGui_Separator(ctx)
  U.mhead("Open")
  for _, f in ipairs(e.FOOTER) do
    if f[2] and U.mi((f[3]:gsub(":.*$", "")) .. "##sif") then
      if f[1] == "studio" and IU.STUDIO then S.studio = true else H.later(function() r.Main_OnCommand(f[2], 0) end) end
    end
  end
  r.ImGui_EndPopup(ctx)
end
-- the top: a bar with the window's name and its keys, and under it the track: its colour, number, name and kind.
-- Inside TK Workbench, which has a bar of its own, only the track's row. Returns how high it is
local function title(tr, x, y, w, dl, has_clip)
  local top = e.host and 0 or I.TOP
  local h = top + I.ROW
  local right, iy = x + w - 5, y + (e.host and I.ROW or top) / 2
  local function icon(id, tip, draw)
    right = right - 20
    local hit, hov = G.area(id, right, iy - 10, 20, 20, tip)
    draw(right + 10, iy, hov and C.text or C.label)
    return hit
  end
  if top > 0 then
    G.rect(dl, x, y, x + w, y + top, 0x1E1E1EFF)
    if icon("##siclose", "Close the inspector", function(cx, cy, c)
      G.line(dl, cx - 3.5, cy - 3.5, cx + 3.5, cy + 3.5, c, 1.4) G.line(dl, cx + 3.5, cy - 3.5, cx - 3.5, cy + 3.5, c, 1.4)
    end) then e.close() end
    if icon("##sidock", IU.docked and "Float the inspector" or "Dock the inspector (in REAPER's first docker)", function(cx, cy, c)
      G.edge(dl, cx - 5, cy - 4.5, cx + 5, cy + 4.5, c, 1)
      if IU.docked then G.rect(dl, cx - 5, cy - 4.5, cx - 2, cy + 4.5, C.accent) end
    end) then e.dock(IU.docked and 0 or -1) end
  end
  if top == 0 then G.rect(dl, x, y, x + w, y + I.ROW, 0x202020FF) end
  if icon("##simore", "What to show, the layout, windows", function(cx, cy, c)
    for k = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, cx + k * 4, cy, 1.5, c, 6) end
  end) then r.ImGui_OpenPopup(ctx, "##simenu") end
  menu(has_clip)
  if top > 0 then
    local chan, clip = get("showbottom", true), get("showclip", true)
    if icon("##sitchan", chan and "Hide the channel" or "Show the channel", function(cx, cy, c)
      c = chan and c or C.dim
      G.edge(dl, cx - 6, cy - 5, cx + 6, cy + 5, c, 1)
      G.line(dl, cx - 1, cy - 5, cx - 1, cy + 5, c, 1)
      G.rect(dl, cx - 5, cy - 1.5, cx - 2, cy + 1, c)
      G.line(dl, cx + 1, cy - 2, cx + 4.5, cy - 2, c, 1)
      G.line(dl, cx + 1, cy + 1.5, cx + 4.5, cy + 1.5, c, 1)
    end) then
      put("showbottom", not chan)
      if not chan and not get("showchannel", true) and not get("showlists", true) then put("showchannel", true) put("showlists", true) end
    end
    if icon("##sitclip", clip and "Hide the clip" or "Show the clip", function(cx, cy, c)
      c = clip and c or C.dim
      G.edge(dl, cx - 6, cy - 5, cx + 6, cy + 5, c, 1)
      G.line(dl, cx - 3, cy + 1.5, cx + 3, cy + 1.5, c, 1.4)
    end) then put("showclip", not clip) end
    G.text(dl, x + 9, y + 12, G.fit("Inspector", right - x - 12, 12), C.text, 12)
    right = x + w - 5
    y = y + top
    G.line(dl, x, y + 0.5, x + w, y + 0.5, 0x0A0A0AFF, 1)
    G.rect(dl, x, y + 1, x + w, y + I.ROW, 0x202020FF)
  end
  local mid = y + I.ROW / 2 + 0.5
  G.line(dl, x, y + I.ROW - 0.5, x + w, y + I.ROW - 0.5, 0x0A0A0AFF, 1)
  if not tr then G.text(dl, x + 12, mid, G.fit("No track selected", right - x - 16, 13), C.label, 13) return h end
  local master = tr == r.GetMasterTrack(0)
  local at = x + 12
  if not master then                            -- (its colour and its number: click for another colour)
    local num = tostring(math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")))
    local cw = 10 + math.max(26, G.tw(num, 12) + 14)
    local hit, hov = G.area("##sicol", x, y + 1, cw, I.ROW - 2, "The track's colour: click to change it")
    local face, SK = G.own(tr) or 0x7F7F7FFF, r.TKBIT_SKIN
    G.rect(dl, x + 10, y + 1, x + cw, y + I.ROW - 1, hov and 0x2A2A2AFF or 0x181818FF)
    local was = SK and SK.off
    if SK then SK.off = true end                -- (its real colour in every look)
    G.rect(dl, x, y + 1, x + 10, y + I.ROW - 1, face)
    if SK then SK.off = was end
    G.text(dl, x + 10 + (cw - 10) / 2, mid, num, C.text, 12, false, "c")
    at = x + cw + 9
    if hit then r.ImGui_OpenPopup(ctx, "##sicolp") end
    r.ImGui_SetNextWindowSize(ctx, 226, 0)
    if r.ImGui_BeginPopup(ctx, "##sicolp") then
      local now = e.native_rgb(r.GetTrackColor(tr))
      local pick = e.colour_block("sitcol", now, "", nil, now, "track")
      if pick ~= nil then
        r.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", pick and e.rgb_native(pick) or 0)
        e.undo("track colour")
      end
      if U.mi("More colours...") then
        H.later(function()
          local ok, c = r.GR_SelectColor(r.GetMainHwnd(), r.GetTrackColor(tr) & 0xFFFFFF)
          if ok ~= 0 and r.ValidatePtr(tr, "MediaTrack*") then r.SetTrackColor(tr, c | 0x1000000) e.undo("track colour") end
        end)
      end
      r.ImGui_EndPopup(ctx)
    end
    local input = math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))
    kind_icon(dl, r.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") >= 1 and "folder"
      or (r.TrackFX_GetInstrument(tr) >= 0 or input >= 0 and input & 4096 ~= 0) and "midi" or "audio", right - 9, mid, C.text)
    right = right - 22
  end
  if get("showtrack", true) then                -- (the arrow folds the track's rows)
    local open = get("track", true)
    local hit, hov = G.area("##sihtrack", right - 18, y + 3, 18, I.ROW - 6, open and "Fold the track's settings" or "Show the track's settings")
    local ic = hov and C.text or C.dim
    if open then G.down(dl, right - 9, mid, ic)
    else r.ImGui_DrawList_AddTriangleFilled(dl, right - 11, mid - 4, right - 11, mid + 4, right - 6.5, mid, ic) end
    if hit then put("track", not open) end
    if hov and r.ImGui_IsMouseClicked(ctx, 1) then S.mkey, IU.want_menu = "track", true end
    right = right - 18
  end
  V.title(tr, dl, x, mid - 17, right + 32, at, 13)
  if r.ImGui_IsMouseHoveringRect(ctx, at - 9, y + 1, x + w, y + I.ROW) and r.ImGui_IsWindowHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
    S.mkey, IU.want_menu = "track", true
  end
  return h
end

---------------------------------------------------------------- the window
-- what: { mode, item, tr, env }, as the Inspector found them
function I.frame(what)
  V.use()
  greys()
  local item, env = what.item or nil, what.env or nil
  local tr
  if item then tr = r.GetMediaItem_Track(item)
  elseif env then
    local t = r.GetEnvelopeInfo_Value(env, "P_TRACK")
    if t and t ~= 0 and r.ValidatePtr(t, "MediaTrack*") then tr = t end
  end
  tr = tr or r.GetSelectedTrack2(0, 0, true)
  if not item and not env then                  -- (a clip of this track that is selected too)
    local it = r.GetSelectedMediaItem(0, 0)
    if it and tr and r.GetMediaItem_Track(it) == tr then item = it end
  end
  local take = item and r.GetActiveTake(item)
  local ckey = item and (take and r.TakeIsMIDI(take) and "midi" or "audio") or nil
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetWindowPos(ctx)
  local w, h = r.ImGui_GetWindowSize(ctx)
  r.ImGui_PushClipRect(ctx, x, y, x + w, y + h, false)
  G.rect(dl, x, y, x + w, y + h, C.body)
  local head = title(tr, x, y, w, dl, ckey)
  IU.dev_run()

  -- how high: the blocks what they need, the channel with its inserts and sends the rest, or what the user
  -- dragged; a window too low for both has only the blocks
  local top, room = y + head, h - head
  local below = tr and get("showbottom", true)
  local chan, lists = below and get("showchannel", true), below and get("showlists", true)
  if S.chh == nil then S.chh = tonumber(r.GetExtState(IU.EXT, "insp_channel")) or false end
  local most = room - 90                       -- (the blocks keep 90)
  local low = (chan or lists) and most >= I.CHLOW
  local ch = 0
  if low then
    if S.chh then ch = S.chh
    else ch = math.max(math.min(I.CHMIN, math.floor(room * 0.6)), room - (S.need or 9999)) end
    ch = math.max(I.CHLOW, math.min(most, ch))
  end
  local sh = room - ch
  r.ImGui_SetCursorScreenPos(ctx, x, top)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 9)
  local vis = r.ImGui_BeginChild(ctx, "##sibody", w, sh, 0, IU.whold and r.ImGui_WindowFlags_NoScrollWithMouse() or 0)
  r.ImGui_PopStyleVar(ctx, 2)
  if vis then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 8, I.GAP)
    r.ImGui_PushFont(ctx, font, 12)
    local value, bg, field = IC.value, IC.bg, IC.field
    IC.value, IC.bg, IC.field, IU.studio = IC.text, C.body, C.box, C     -- (white figures in the middle of an outlined box)
    if tr and get("showtrack", true) then
      if get("track", true) then rows("track", "track", function() track_rows(tr, tr == r.GetMasterTrack(0)) end) end
      if #IU.actions.track > 0 or IU.pick and IU.pick.key == "track" then section("trackacts", "Track actions", true, "track", IU.draw_actions) end
    end
    if env then
      section("env", "Automation lane", true, "env", function() e.draw_lane(env) end)
      if #IU.actions.env > 0 or IU.pick and IU.pick.key == "env" then section("envacts", "Automation actions", true, "env", IU.draw_actions) end
      IU.ctx_key = "env"
      local ais = IU.on("ai") and e.E.items(env)
      if ais and #ais > 0 then section("envai", "Automation items", true, "env", function() e.draw_ai(env, ais) end) end
      local pts = IU.on("points") and e.E.selected(env)
      if pts and #pts > 0 then section("envpts", "Points (" .. #pts .. ")", true, "env", function() e.draw_points(env, pts) end) end
    elseif item and get("showclip", true) then clip_sections(item, take) end
    section("range", "Time range", not tr, "range", e.draw_time_range)
    if #IU.actions.range > 0 or IU.pick and IU.pick.key == "range" then section("rangeacts", "Time range actions", true, "range", IU.draw_actions) end
    IC.value, IC.bg, IC.field, IU.studio = value, bg, field, false
    r.ImGui_PopFont(ctx)
    r.ImGui_PopStyleVar(ctx)
    S.need = r.ImGui_GetCursorPosY(ctx)
    r.ImGui_EndChild(ctx)
  end
  local cy = top + sh
  if low then
    -- the grip over it: drag for its height, double-click: by itself again
    local _, hov, act = G.area("##sigrip", x, cy, w, I.GRIP)
    local _, my = r.ImGui_GetMousePos(ctx)
    if r.ImGui_IsItemActivated(ctx) then S.grip = { y = my, h = y + h - cy } end
    local g = S.grip
    if act and g and (g.moved or math.abs(my - g.y) >= 2) then
      g.moved = true
      S.chh = math.floor(math.max(I.CHLOW, math.min(most, g.h + g.y - my)))
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if g and g.moved then r.SetExtState(IU.EXT, "insp_channel", tostring(S.chh), true) end
      S.grip = nil
    end
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      S.chh, S.grip = false, nil
      r.DeleteExtState(IU.EXT, "insp_channel", true)
    end
    if hov or act then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS()) end
    if hov and not act then r.ImGui_SetTooltip(ctx, "Drag: the channel's height, double-click: automatic") end
    G.rect(dl, x + w / 2 - 19, cy + 4, x + w / 2 + 19, cy + I.GRIP - 1, act and C.accent or hov and C.label or 0x505050FF, 1.5)
    G.rect(dl, x, cy + I.GRIP - 1, x + w, cy + I.GRIP, 0x0A0A0AFF)
    -- the channel at the left, its inserts over its sends at the right, on the track's colour; its name under it
    local col = G.own(tr)
    local SK = r.TKBIT_SKIN
    local y0, y1 = cy + I.GRIP, y + h
    local name = y1 - y0 >= 230 and 17 or 0
    y1 = y1 - name
    G.rect(dl, x, y0, x + w, y1, col and G.shade(col) or C.dev)
    G.rect(dl, x, y0, x + w, y0 + 3, col or C.icon)
    local cw = chan and (lists and math.max(92, math.min(112, math.floor(w * 0.42))) or w) or 0
    if chan then channel(tr, x, y0 + 3, cw, y1 - y0 - 3, dl, col) end
    if lists then
      local lx, lw = x + cw + (chan and 2 or 0), w - cw - (chan and 2 or 0)
      if chan then G.rect(dl, x + cw, y0 + 3, lx, y1, 0x050506FF) end
      local n = r.GetTrackNumSends(tr, 0) + r.GetTrackNumSends(tr, 1)
      local all = y1 - y0 - 3
      local sh2 = math.min(math.floor(all * 0.5), math.max(math.floor(all * 0.27), I.LIST + 4 + math.min(3, n) * 40))
      inserts(tr, lx, y0 + 3, lw, all - sh2 - 4, dl)
      G.rect(dl, lx, y1 - sh2 - 4, lx + lw, y1 - sh2, 0x050506FF)
      sends(tr, lx, y1 - sh2, lw, sh2, dl)
    end
    if name > 0 then
      local face = col or 0x4A4A4AFF
      local lum = 0.3 * (face >> 24 & 255) + 0.59 * (face >> 16 & 255) + 0.11 * (face >> 8 & 255)
      local was = SK and SK.off
      if SK and col then SK.off = true end
      G.rect(dl, x, y1, x + w, y + h, 0x0C0D0EFF)
      r.ImGui_DrawList_AddRectFilled(dl, x, y1 + 1, x + w, y + h, face, 4, r.ImGui_DrawFlags_RoundCornersBottom())
      G.text(dl, x + w / 2, y1 + 9, G.fit(select(2, r.GetTrackName(tr)), w - 16, 12), col and (lum > 140 and 0x101010FF or 0xFFFFFFFF) or C.text, 12, false, "c")
      if SK then SK.off = was end
    end
  end
  if IU.dev_msg and r.time_precise() - IU.dev_msg_t < 6 then
    local s = G.fit(IU.dev_msg, w - 24, 11)
    G.rect(dl, x + 4, cy - 24, x + w - 4, cy - 3, C.dev_strip, 3)
    G.edge(dl, x + 4, cy - 24, x + w - 4, cy - 3, C.accent, 3)
    G.text(dl, x + 12, cy - 13, s, C.text, 11)
  end
  r.ImGui_PopClipRect(ctx)
  IU.studio_poll()
  if S.studio then S.studio = nil IU.studio_run() end
  IU.ctx_key = S.mkey or ckey or "track"         -- (whose parts the menu shows)
end

return I
