-- @noindex
-- Studio view (TK Theme Bit, Devices panel): the same panel laid out as Studio Pro's Channel Overview, for
-- TK Theme Pro: a channel strip with a fader on the left, the name of every device above it, eight knobs for
-- a plug-in without a picture and the channels as tabs along the bottom. Only the frame is drawn here: the
-- devices, their pictures, menus, modulators and containers are the panel's own.
-- Which view: SK.view() in TK_Theme_Bit_Skin.lua (Automatic: this one with TK Theme Pro loaded).
local r = reaper
local V = { HEAD = 34, SW = 212, CW = 112, TH = 27, ADD = 60, KW = 304 }
local M, F, S, H, U, D, C, RC, GAP, getctx, fonts
local ctx, font, bold
local N                                        -- (a track's notes: TK_Theme_Bit_Notes.lua)
function V.init(e)
  M, F, S, H, U, D, C, RC, GAP, getctx, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.RC, e.GAP, e.ctx, e.fonts
  N = e.notes
  if not N then
    local ok, n = pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Notes.lua")
    N = ok and type(n) == "table" and n or nil
  end
end
function V.has_notes() return N ~= nil end
-- the room above and below the devices, as in Studio Pro; spare = what the row has over its lowest height
function V.pads(spare)
  local k = math.max(0, math.min(1, spare / 18))
  return math.floor(12 * k), math.floor(6 * k)
end
function V.on()
  local SK = r.TKBIT_SKIN
  return SK ~= nil and SK.view ~= nil and SK.view() == "studio"
end

---------------------------------------------------------------- drawing
local RED, GOLD, REC, MON, TICK = 0xA62A28FF, 0xD9B244FF, 0xFA5A5AFF, 0x68BCD4FF, 0x2BB9E4FF
local widths, nwidths, wfont = {}, 0, nil
local function tw(s, size, b)
  if wfont ~= font or nwidths > 1500 then widths, nwidths, wfont = {}, 0, font end
  local k = (b and "b" or "r") .. size .. s
  local w = widths[k]
  if not w then
    r.ImGui_PushFont(ctx, b and bold or font, size)
    w = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_PopFont(ctx)
    widths[k], nwidths = w, nwidths + 1
  end
  return w
end
local function fit(s, w, size, b)
  if tw(s, size, b) <= w then return s end
  while #s > 1 and tw(s .. ".", size, b) > w do
    s = s:sub(1, (utf8.offset(s, -1) or #s) - 1)
  end
  return s .. "."
end
local function text(dl, x, y, s, col, size, b, where)    -- (y: the middle; where: "c" centred, "r" ends at x)
  size = size or 12
  if where == "c" then x = x - tw(s, size, b) / 2 elseif where == "r" then x = x - tw(s, size, b) end
  r.ImGui_DrawList_AddTextEx(dl, b and bold or font, size, math.floor(x), math.floor(y - size * 0.62), col, s)
end
local function rect(dl, x0, y0, x1, y1, col, round, top)        -- top: only the upper corners round
  r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x1, y1, col, round or 0, top and r.ImGui_DrawFlags_RoundCornersTop() or 0)
end
local function edge(dl, x0, y0, x1, y1, col, round, th) r.ImGui_DrawList_AddRect(dl, x0, y0, x1, y1, col, round or 0, 0, th or 1) end
local function line(dl, x0, y0, x1, y1, col, th) r.ImGui_DrawList_AddLine(dl, x0, y0, x1, y1, col, th or 1) end
local function down(dl, x, y, col) r.ImGui_DrawList_AddTriangleFilled(dl, x - 4, y - 2, x + 4, y - 2, x, y + 2.5, col) end
local function plus(dl, x, y, col, k, th) k = k or 4.5 line(dl, x - k, y, x + k, y, col, th or 1.6) line(dl, x, y - k, x, y + k, col, th or 1.6) end
local function area(id, x, y, w, h, tip)      -- an invisible key: clicked, hovered, held
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local hit = r.ImGui_InvisibleButton(ctx, id, math.max(1, w), math.max(1, h))
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov and tip and not r.ImGui_IsMouseDown(ctx, 0) then r.ImGui_SetTooltip(ctx, tip) end
  return hit, hov, r.ImGui_IsItemActive(ctx)
end
-- a track's colour thinned with the panel's grey; the colour layer leaves it alone
local function tint(col, t)
  local SK = r.TKBIT_SKIN
  local g = SK and SK.on and SK.light and 0xF2F3F4FF or 0x222426FF
  local c = U.mixc(g, col, t)
  if SK and SK.keep then SK.keep(c) end
  return c
end
local function own(tr)                         -- the track's colour, nil without one
  local nc = r.GetTrackColor(tr)
  if nc and nc & 0x1000000 ~= 0 then
    local R, G, B = r.ColorFromNative(nc & 0xFFFFFF)
    local c = (R << 24) | (G << 16) | (B << 8) | 0xFF
    local SK = r.TKBIT_SKIN
    if SK and SK.keep then SK.keep(c) end
    return c
  end
end
local function undo(what) r.Undo_OnStateChangeEx2(0, "Channel: " .. what, 1, -1) end
local function is_master(tr) return tr == r.GetMasterTrack(0) end

---------------------------------------------------------------- the channel strip
local function amp_db(a) return a < 0.0000003 and -150 or 20 * math.log(a, 10) end
local function db_text(db) return db <= -149 and "-inf dB" or ("%+.2f dB"):format(db):gsub("%+0%.00", "0.00") end
local function pos_of(db) return math.max(0, math.min(1, r.DB2SLIDER(db) / 1000)) end
local function db_at(t) return t <= 0 and -150 or r.SLIDER2DB(t * 1000) end

function V.input_name(v)
  if v < 0 then return "No input" end
  if v & 4096 ~= 0 then
    local dev, chan = (v >> 5) & 63, v & 31
    local ok, name = r.GetMIDIInputName(dev, "")
    local d = dev == 63 and "All" or dev == 62 and "Keyboard" or (ok and name ~= "" and name or "input " .. dev + 1)
    return "MIDI: " .. d .. (chan == 0 and "" or " ch " .. chan)
  end
  local ch = v & 1023
  local a = r.GetInputChannelName(ch) or ("In " .. ch + 1)
  if v & 1024 ~= 0 then return a .. " / " .. (r.GetInputChannelName(ch + 1) or ch + 2) end
  return a
end
function V.input_menu(tr)
  if not r.ImGui_BeginPopup(ctx, "##svin") then return end
  local cur = math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))
  local function item(v)
    if U.mi(V.input_name(v) .. "##in" .. v, nil, v == cur) then
      r.SetMediaTrackInfo_Value(tr, "I_RECINPUT", v)
      undo("input")
    end
  end
  item(-1)
  r.ImGui_Separator(ctx)
  item(4096 + (63 << 5))
  item(4096 + (62 << 5))
  for d = 0, math.min(61, r.GetNumMIDIInputs() - 1) do
    local ok, name = r.GetMIDIInputName(d, "")
    if ok and name ~= "" then item(4096 + (d << 5)) end
  end
  r.ImGui_Separator(ctx)
  local n = r.GetNumAudioInputs()
  for k = 0, n - 1 do item(k) end
  if n > 1 then r.ImGui_Separator(ctx) end
  for k = 0, n - 2, 2 do item(1024 + k) end
  r.ImGui_EndPopup(ctx)
end
local function parent_name(tr)
  local p = r.GetParentTrack(tr)
  if not p then return "Master" end
  local _, n = r.GetTrackName(p)
  return n
end
function V.output_menu(tr)
  if not r.ImGui_BeginPopup(ctx, "##svout") then return end
  local on = r.GetMediaTrackInfo_Value(tr, "B_MAINSEND") >= 0.5
  if U.mi(parent_name(tr), nil, on) then r.SetMediaTrackInfo_Value(tr, "B_MAINSEND", on and 0 or 1) undo("output") end
  r.ImGui_Separator(ctx)
  if U.mi("Routing...") then H.later(function() r.Main_OnCommand(40293, 0) end) end
  r.ImGui_EndPopup(ctx)
end

-- the metal cap of TK Theme Pro's mixer; its greys are its own in every look. { from, to, top, bottom }: rows
-- counted from the dark line in its middle
local CAP = { { -17, -13, 0x424242FF, 0x86868AFF }, { -13, -11, 0xC4C4C8FF }, { -11, -9, 0x444444FF }, { -9, -8, 0x9E9EA2FF },
  { -8, -2, 0x6B6B6FFF, 0xD5D5D9FF }, { -2, 0, 0xF9F9F9FF }, { 1, 2, 0xFBFBFBFF }, { 2, 3, 0xD2D2D6FF }, { 3, 5, 0xF1F1F1FF, 0xE1E1E5FF },
  { 5, 10, 0xC4C4C8FF, 0xA7A7ABFF }, { 10, 12, 0xE2E2E2FF, 0xD1D1D5FF }, { 12, 17, 0x271818FF, 0x3C3131FF } }
local function fader_cap(dl, x, y, hot, blue)
  local SK = r.TKBIT_SKIN
  local was = SK and SK.off
  if SK then SK.off = true end
  x, y = math.floor(x), math.floor(y)
  rect(dl, x - 9, y - 16, x + 10, y + 20, 0x00000038, 3)
  rect(dl, x - 8, y - 18, x + 9, y + 18, 0x1C1C1EFF, 1.5)
  for _, b in ipairs(CAP) do
    local c, d = b[3], b[4] or b[3]
    if blue then c, d = U.mixc(c, 0x2A8FC0FF, 0.55), U.mixc(d, 0x2A8FC0FF, 0.55) end
    if hot then c, d = U.mixc(c, 0xFFFFFFFF, 0.14), U.mixc(d, 0xFFFFFFFF, 0.14) end
    if c == d then rect(dl, x - 7, y + b[1], x + 8, y + b[2], c)
    else r.ImGui_DrawList_AddRectFilledMultiColor(dl, x - 7, y + b[1], x + 8, y + b[2], c, c, d, d) end
  end
  if SK then SK.off = was end
end

local function track_db(tr)
  local ok, vol = r.GetTrackUIVolPan(tr)
  if not ok then vol = r.GetMediaTrackInfo_Value(tr, "D_VOL") end
  return amp_db(vol)
end
local function fvalue(tr, dl, x0, x1, y0, db, s, size)
  -- the value: double-click to type one
  local vx, w = (x0 + x1) / 2, x1 - x0
  local _, vh = area("##svdb", x0, y0, w, 18, "Double-click: type a value")
  text(dl, vx, y0 + 9, s or db_text(db), C.text, size or 12, false, "c")
  if vh and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    S.sv_vol = db <= -149 and "-inf" or ("%.2f"):format(db)
    r.ImGui_OpenPopup(ctx, "##svvol")
  end
  if r.ImGui_BeginPopup(ctx, "##svvol") then
    if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
    r.ImGui_SetNextItemWidth(ctx, 70)
    local done, s = r.ImGui_InputText(ctx, "dB##svvolt", S.sv_vol or "", r.ImGui_InputTextFlags_EnterReturnsTrue() | r.ImGui_InputTextFlags_AutoSelectAll())
    if done then
      local v = s:find("inf") and -150 or tonumber((s:gsub(",", "."):match("[-+]?%d*%.?%d+")))
      if v then
        v = math.min(v, db_at(1))
        r.SetTrackUIVolume(tr, v <= -149 and 0 or 10 ^ (v / 20), false, true, 2)
      end
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
end
-- a and b: where the middle of the cap can be. Returns the level, and is it under the mouse
local function fdrag(tr, fx, fy0, fy1, a, b, db)
  local _, hov, act = area("##svfader", fx - 16, fy0, 32, fy1 - fy0)
  local _, my = r.ImGui_GetMousePos(ctx)
  if r.ImGui_IsItemActivated(ctx) then S.sv_fd = { y = my, t = pos_of(db), moved = false } end
  local d = S.sv_fd
  if act and d then
    local dy = d.y - my
    if dy ~= 0 then
      d.t = math.max(0, math.min(1, d.t + dy / math.max(1, b - a) * (H.mods() and 0.15 or 1)))
      d.y, d.moved = my, true
      local v = db_at(d.t)
      r.SetTrackUIVolume(tr, v <= -149 and 0 or 10 ^ (v / 20), false, false, 2)
      db = v
    end
    r.ImGui_SetTooltip(ctx, db_text(db))
  end
  if r.ImGui_IsItemDeactivated(ctx) and d then
    if d.moved then
      local v = db_at(d.t)
      r.SetTrackUIVolume(tr, v <= -149 and 0 or 10 ^ (v / 20), false, true, 2)
    end
    S.sv_fd = nil
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    r.SetTrackUIVolume(tr, 1, false, true, 2)
    S.sv_fd = nil
  elseif hov and not act then r.ImGui_SetTooltip(ctx, db_text(db) .. "\nDrag (Shift: fine), double-click: 0 dB") end
  return db, hov or act
end
-- a level bar on the fader's own scale, its peak held 1.5 s; at(db): the height of a level
local STOPS = { { -90, 0x123A0CFF }, { -40, 0x1E6A12FF }, { -20, 0x5DB31AFF }, { -12, 0x8CC21EFF }, { -8, 0xF2C12EFF },
  { -4, 0xFF6A00FF }, { 0, 0xFF3A1EFF } }
local function mcol(db)
  if db <= STOPS[1][1] then return STOPS[1][2] end
  for k = 2, #STOPS do
    if db <= STOPS[k][1] then
      local a, b = STOPS[k - 1], STOPS[k]
      return U.mixc(a[2], b[2], (db - a[1]) / (b[1] - a[1]))
    end
  end
  return STOPS[#STOPS][2]
end
local held = {}
local function bar(dl, x0, y0, x1, y1, db, k, at)
  if db > -90 then
    local lv, lo = math.min(db, 12), -90
    for n = 2, #STOPS do
      local top = math.min(lv, n == #STOPS and 12 or STOPS[n][1])
      if top > lo then
        local cb, ct = mcol(lo), mcol(top)
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0, at(top), x1, at(lo), ct, ct, cb, cb)
        lo = top
      end
      if lo >= lv then break end
    end
  end
  local now, hd = r.time_precise(), held[k]
  if not hd or db >= hd.v or now - hd.t > 1.5 then hd = { v = db, t = now } held[k] = hd end
  if hd.v > -90 then
    local py = at(math.min(hd.v, 12))
    rect(dl, x0, py, x1, py + 2, U.mixc(mcol(hd.v), 0xFFFFFFFF, 0.2))
  end
end
local MARKS = { 12, 6, 0, -6, -12, -24, -36, -48, -72 }
-- the level, and under it scale, meter and fader on one scale, with the phase at its foot
function V.mfader(tr, dl, x, w, y, y1)
  local mid = math.floor(x + w / 2)
  local g = math.max(mid, math.floor(x) + 49)  -- (the fader's line; its scale needs 49 at the left)
  local db = track_db(tr)
  fvalue(tr, dl, mid - 28, mid + 28, y, db, db <= -149 and "-inf" or (("%.1f"):format(db):gsub("^%-0%.0$", "0.0")), 12)
  local y0 = y + 21
  local a, b = y0 + 19, y1 - 19
  local function at(d) return b - (b - a) * pos_of(d) end
  local function level(d) return d <= -89 and y1 - 1 or math.max(y0 + 1, math.min(y1 - 1, at(d))) end
  local mx = g - 28
  rect(dl, mx, y0, mx + 15, y1, 0x141414FF, 2)
  for ch = 0, 1 do
    bar(dl, mx + 1 + ch * 6.75, y0 + 1, mx + 7.25 + ch * 6.75, y1 - 1, amp_db(r.Track_GetPeakInfo(tr, ch)), ch, level)
  end
  local fy = math.floor(at(db))
  local last
  for _, m in ipairs(MARKS) do
    local my = math.floor(at(m)) + 0.5
    line(dl, mx + 3, my, mx + 12, my, m == 0 and 0xC8D8E490 or 0x58A8C850, 1)
    if not last or my - last >= 10 then
      line(dl, g - 6, my, g + 6, my, 0xFFFFFF38, 1)
      text(dl, mx - 3, my, (m > 0 and "+" or "") .. m, C.text, 9, false, "r")
      last = my
    end
  end
  rect(dl, g - 7, fy, g + 7, y1, 0xFFFFFF20, 1)        -- (lighter under the cap)
  rect(dl, g - 1, a - 12, g + 1, b + 12, 0x141414FF)
  local hot
  db, hot = fdrag(tr, g, y0, y1, a, b, db)
  fader_cap(dl, g, at(db), hot, is_master(tr))
  local px, ph = g + 26, r.GetMediaTrackInfo_Value(tr, "B_PHASE") >= 0.5
  local hit, hov = area("##svph", px - 10, y1 - 21, 20, 20, "Phase")
  r.ImGui_DrawList_AddCircleFilled(dl, px, y1 - 11, 8.5, ph and 0x4F7FB0FF or hov and 0xFFFFFF50 or 0xFFFFFF30, 20)
  r.ImGui_DrawList_AddCircle(dl, px, y1 - 11, 4, C.text, 14, 1.2)
  line(dl, px - 5, y1 - 6, px + 5, y1 - 16, C.text, 1.2)
  if hit then
    r.SetMediaTrackInfo_Value(tr, "B_PHASE", ph and 0 or 1)
    undo("phase")
  end
end

local function key(dl, id, x, y, w, face, on, oncol, tip, off)     -- off: its colour while it is off
  local hit, hov = area(id, x, y, w, 21, tip)
  rect(dl, x, y, x + w, y + 21, on and oncol or off or 0x00000070, 1)      -- (a dark shade of the track's colour, as the fields)
  edge(dl, x, y, x + w, y + 21, hov and C.label or 0x00000090, 1)
  local ink = on and 0xFFFFFFFF or C.text
  if on and r.TKBIT_SKIN and r.TKBIT_SKIN.keep then r.TKBIT_SKIN.keep(0xFFFFFFFF) end
  if type(face) == "string" then text(dl, x + w / 2, y + 10.5, face, ink, 12, false, "c") else face(x + w / 2, y + 10.5, ink) end
  return hit
end

local function pan_box(tr, dl, L, cy, bw)
  local _, _, pan = r.GetTrackUIVolPan(tr)
  pan = pan or 0
  local R = L + bw
  local _, ph, pact = area("##svpan", L, cy, bw, 17)
  rect(dl, L, cy, R, cy + 17, 0x101010FF, 1)
  local mid = (L + R) / 2
  r.ImGui_DrawList_AddTriangleFilled(dl, L + 3, cy + 2, mid, cy + 8.5, L + 3, cy + 15, 0x2A2A2AFF)
  r.ImGui_DrawList_AddTriangleFilled(dl, R - 3, cy + 2, mid, cy + 8.5, R - 3, cy + 15, 0x2A2A2AFF)
  if r.ImGui_IsItemActivated(ctx) then S.sv_pan = { x = r.ImGui_GetMousePos(ctx), v = pan, moved = false } end
  local pd = S.sv_pan
  if pact and pd then
    local mx = r.ImGui_GetMousePos(ctx)
    if mx ~= pd.x then
      pd.v = math.max(-1, math.min(1, pd.v + (mx - pd.x) / (bw / 2) * (H.mods() and 0.15 or 1)))
      pd.x, pd.moved = mx, true
      pan = pd.v
      r.SetTrackUIPan(tr, pan, false, false, 2)
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) and pd then
    if pd.moved then r.SetTrackUIPan(tr, pd.v, false, true, 2) end
    S.sv_pan = nil
  end
  if ph and r.ImGui_IsMouseDoubleClicked(ctx, 0) then r.SetTrackUIPan(tr, 0, false, true, 2) S.sv_pan = nil pan = 0
  elseif ph and not pact then r.ImGui_SetTooltip(ctx, "Pan: drag (Shift: fine), double-click: center") end
  local px = mid + (bw / 2 - 3) * pan
  rect(dl, px - 1, cy + 1, px + 1, cy + 16, TICK)
  local n = math.floor(math.abs(pan) * 100 + 0.5)
  text(dl, mid, cy + 26, n == 0 and "<C>" or (pan < 0 and "L" or "R") .. n, C.text, 11, false, "c")
end

local AUTO = { [0] = "Trim", "Read", "Touch", "Write", "Latch", "Preview" }
-- the number and the name over the strip; e: its right edge (the last 34 px are another key's)
-- at: where the name starts, for who draws the number itself; size: smaller, and not bold
function V.title(tr, dl, x, y, e, at, size)
  local master = is_master(tr)
  local _, name = r.GetTrackName(tr)
  local num = master and "" or tostring(math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")))
  local nx = at or x + 12
  if num ~= "" and not at then text(dl, nx, y + 17, num, C.text, 12, true) nx = nx + tw(num, 12, true) + 9 end
  local _, nh = area("##svname", nx, y + 6, e - 34 - nx, 22, not master and "Double-click: rename" or nil)
  text(dl, nx, y + 17, fit(name, e - 36 - nx, size or 14, not size), C.text, size or 14, not size)
  if nh and not master and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    S.sv_name = select(2, r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false))
    r.ImGui_OpenPopup(ctx, "##svren")
  end
  if r.ImGui_BeginPopup(ctx, "##svren") then
    if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
    r.ImGui_SetNextItemWidth(ctx, 160)
    local done, s = r.ImGui_InputText(ctx, "##svrent", S.sv_name or "", r.ImGui_InputTextFlags_EnterReturnsTrue() | r.ImGui_InputTextFlags_AutoSelectAll())
    if done then
      r.GetSetMediaTrackInfo_String(tr, "P_NAME", s, true)
      undo("name")
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
end
function V.auto_menu(tr, mode)
  if not r.ImGui_BeginPopup(ctx, "##svautom") then return end
  for k = 0, 5 do if U.mi(AUTO[k], nil, k == mode) then r.SetTrackAutomationMode(tr, k) undo("automation mode") end end
  r.ImGui_EndPopup(ctx)
end
function V.note(tr) return N.get(tr).plain, N.tip(tr) end   -- the track's notes and the tooltip for them
-- the notes in a box, with their bold and larger letters (smaller than in TK Notes, in proportion)
local nl = {}
local function note_lines(raw, base, w)
  if nl.raw == raw and nl.base == base and nl.w == w and nl.font == font then return nl end
  nl = { raw = raw, base = base, w = w, font = font }
  local ln
  local function newline() ln = { w = 0, h = 11 } nl[#nl + 1] = ln end
  local function put(s, size, b)
    local l = ln[#ln]
    if l and l.size == size and l.b == b then l.s = l.s .. s
    else l = { s = s, size = size, b = b, x = ln.w } ln[#ln + 1] = l end
    ln.w, ln.h = l.x + tw(l.s, size, b), math.max(ln.h, size)
  end
  newline()
  for _, q in ipairs(N.runs(raw)) do
    local size = q.size and math.max(9, math.min(17, math.floor(11 * q.size / base + 0.5))) or 11
    for part, nlc in q.s:gmatch("([^\n]*)(\n?)") do
      for word, sp in part:gmatch("([^ \t]*)([ \t]*)") do
        if word ~= "" then
          if ln.w > 0 and ln.w + tw(word, size, q.bold) > w then newline() end
          if tw(word, size, q.bold) <= w then put(word, size, q.bold)
          else                                  -- (wider than the box: broken where it ends)
            for c in word:gmatch("[^\x80-\xBF][\x80-\xBF]*") do
              if ln.w > 0 and ln.w + tw(c, size, q.bold) > w then newline() end
              put(c, size, q.bold)
            end
          end
        end
        if sp ~= "" then put(sp, size, q.bold) end
      end
      if nlc ~= "" then newline() end
    end
  end
  return nl
end
function V.note_draw(dl, tr, x, y, w, y1)
  local n = N.get(tr)
  for _, l in ipairs(note_lines(n.text, math.max(6, n.size or 14), w)) do
    if y >= y1 then break end
    for _, q in ipairs(l) do
      r.ImGui_DrawList_AddTextEx(dl, q.b and bold or font, q.size, math.floor(x + q.x), math.floor(y + (l.h - q.size) * 0.8), C.text, q.s)
    end
    y = y + l.h + (l.h > 11 and 2 or 0)
  end
end
function V.note_both(tr) return N.get(tr).other ~= nil end
-- a track with a note in both places: which one is shown (TK Notes' or REAPER's own). True when it was changed
V.NSW = 66
function V.note_switch(dl, tr, x, y, w)
  local n = N.get(tr)
  if not n.other then return false end
  local h, k = 14, math.floor(w * 0.36)
  local did = false
  for i, o in ipairs({ { "tk", "TK", x, k, "The note of TK Notes / TK Workbench" }, { "reaper", "REAPER", x + k, w - k, "REAPER's own track note" } }) do
    local on = n.where == o[1]
    local hit, hov = area("##svnsw" .. i, o[3], y, o[4], h, o[5])
    if on then rect(dl, o[3], y, o[3] + o[4], y + h, (C.text & 0xFFFFFF00) | 0x38, 2) end
    text(dl, o[3] + o[4] / 2, y + h / 2 + 0.5, o[2], (on or hov) and C.text or C.label, 9, on, "c")
    if hit and not on then did = o[1] end
  end
  edge(dl, x, y, x + w, y + h, 0x00000060, 2)
  if did then N.show(tr, did) end
  return did ~= false
end
local function note_save()                     -- what was typed goes to the note it was typed in
  if S.sv_dirty and r.ValidatePtr(S.sv_dirty, "MediaTrack*") then N.set(S.sv_dirty, S.sv_edit, S.sv_from) end
  S.sv_dirty = nil
end
function V.note_menu(tr)
  if r.ImGui_BeginPopup(ctx, "##svnotes") then
    local new = r.ImGui_IsWindowAppearing(ctx) or not S.sv_from or S.sv_from.track ~= tr
    if N.get(tr).other then
      local x, y = r.ImGui_GetCursorScreenPos(ctx)
      if V.note_switch(r.ImGui_GetWindowDrawList(ctx), tr, x, y, 90) then new = true end
      r.ImGui_SetCursorScreenPos(ctx, x, y + 18)
    end
    if new then                                 -- (what it was when the writing began)
      note_save()
      S.sv_from = N.get(tr)
      S.sv_edit = S.sv_from.plain
      r.ImGui_SetKeyboardFocusHere(ctx)
    end
    local ch, s = r.ImGui_InputTextMultiline(ctx, "##svnotet" .. (S.sv_from.where or "") .. S.sv_from.guid, S.sv_edit, 260, 120)
    if ch then S.sv_edit, S.sv_dirty = s, tr end
    r.ImGui_EndPopup(ctx)
  end
  if S.sv_from and not r.ImGui_IsPopupOpen(ctx, "##svnotes") then
    note_save()
    S.sv_from = nil
  end
end
local KEY = 0x00000050
-- The strip: what the channel is at the left (inputs, pan, notes), what you play it with at the right
local function strip_in(tr, dl, x, y, w, h)
  local master = is_master(tr)
  V.title(tr, dl, x, y, x + w)
  -- out of the docker, or back in
  local hit, hov = area("##svdock", x + w - 28, y + 6, 22, 22, S.docked and "Float the panel" or "Dock the panel")
  local ax, ay, ac = x + w - 17, y + 17, hov and C.text or C.label
  if S.docked then line(dl, ax - 4, ay + 4, ax + 4, ay - 4, ac, 1.4) line(dl, ax - 2, ay - 4, ax + 4, ay - 4, ac, 1.4) line(dl, ax + 4, ay - 4, ax + 4, ay + 2, ac, 1.4)
  else line(dl, ax - 4, ay - 4, ax + 4, ay + 4, ac, 1.4) line(dl, ax + 4, ay - 2, ax + 4, ay + 4, ac, 1.4) line(dl, ax + 4, ay + 4, ax - 2, ay + 4, ac, 1.4) end
  if hit then S.dock_to = S.docked and 0 or -1 end

  local top, foot = y + 34, y + h - 7
  local L, bw = x + 8, 98
  local cy = top
  local function field(id, s, popup, tip)
    local a, hv = area(id, L, cy, bw, 19, tip)
    rect(dl, L, cy, L + bw, cy + 19, 0x000000A0, 2)
    if hv then edge(dl, L, cy, L + bw, cy + 19, C.label, 2) end
    text(dl, L + bw / 2, cy + 10, fit(s, bw - 8, 11), C.text, 11, false, "c")
    if a then r.ImGui_OpenPopup(ctx, popup) end
    cy = cy + 23
  end
  if not master and foot - top >= 92 then
    field("##svinb", V.input_name(math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))), "##svin", "Record input")
    V.input_menu(tr)
    field("##svoutb", r.GetMediaTrackInfo_Value(tr, "B_MAINSEND") >= 0.5 and parent_name(tr) or "No output", "##svout", "Output")
    V.output_menu(tr)
  end
  rect(dl, L, cy, L + bw, cy + 42, 0x000000A0, 2)
  pan_box(tr, dl, L + 4, cy + 5, bw - 8)
  cy = cy + 46
  -- the notes (the Inspector's Comment)
  if N and not master and foot - cy >= 36 then
    if N.get(tr).other then V.note_switch(dl, tr, L, cy, bw) cy = cy + 16 end
    local note, tip = V.note(tr)
    local nhit, nhov = area("##svnote", L, cy, bw, foot - cy, tip)
    rect(dl, L, cy, L + bw, foot, 0x00000038, 2)
    edge(dl, L, cy, L + bw, foot, nhov and C.label or 0x00000040, 2)
    if note == "" then text(dl, L + 6, cy + 10, "Notes", C.label, 10)
    else
      r.ImGui_DrawList_PushClipRect(dl, L + 4, cy + 3, L + bw - 4, foot - 3, true)
      V.note_draw(dl, tr, L + 6, cy + 5, bw - 12, foot)
      r.ImGui_DrawList_PopClipRect(dl)
    end
    if nhit then r.ImGui_OpenPopup(ctx, "##svnotes") end
    V.note_menu(tr)
  end

  -- mute, solo, record, monitor; level, meter and fader; automation
  local X, W = x + 112, w - 118
  rect(dl, X, top, X + W, foot, 0x00000030, 4)
  edge(dl, X, top, X + W, foot, 0x00000048, 4)
  local half = 39
  local kx = math.floor(X + W / 2) - half
  cy = top + 5
  local mute, solo = r.GetMediaTrackInfo_Value(tr, "B_MUTE") >= 0.5, r.GetMediaTrackInfo_Value(tr, "I_SOLO") > 0
  if key(dl, "##svm", kx, cy, half, "M", mute, RED, "Mute", KEY) then r.SetTrackUIMute(tr, mute and 0 or 1, 2) end
  if key(dl, "##svs", kx + half, cy, half, "S", solo, GOLD, "Solo", KEY) then r.SetTrackUISolo(tr, solo and 0 or 1, 2) end
  cy = cy + 21
  if not master then
    local arm, mon = r.GetMediaTrackInfo_Value(tr, "I_RECARM") >= 0.5, math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECMON"))
    if key(dl, "##svr", kx, cy, half, function(a, b, ink) r.ImGui_DrawList_AddCircleFilled(dl, a, b, 4.5, ink, 16) end, arm, REC, "Record arm", KEY) then
      r.SetTrackUIRecArm(tr, arm and 0 or 1, 2)
    end
    if key(dl, "##svi", kx + half, cy, half, function(a, b, ink)
      r.ImGui_DrawList_AddCircle(dl, a, b, 4.5, ink, 16, 1.2)
      r.ImGui_DrawList_PathArcTo(dl, a, b, 4.5, math.pi / 2, math.pi * 1.5, 10)
      r.ImGui_DrawList_PathFillConvex(dl, ink)
      if mon == 2 then text(dl, a + 8, b, "A", ink, 10) end
    end, mon > 0, MON, "Monitor the input: " .. ({ [0] = "off", "on", "auto (not while playing)" })[mon], KEY) then
      r.SetTrackUIInputMonitor(tr, (mon + 1) % 3, 2)
    end
    cy = cy + 21
  end
  foot = foot - 5
  if foot - cy >= 130 then
    local mode = math.floor(r.GetMediaTrackInfo_Value(tr, "I_AUTOMODE"))
    local ahit, ahov = area("##svauto", kx, foot - 17, half * 2, 17, "Automation mode")
    rect(dl, kx, foot - 17, kx + half * 2, foot, 0x00000070, 1)
    if ahov then edge(dl, kx, foot - 17, kx + half * 2, foot, C.label, 1) end
    text(dl, kx + half, foot - 8, fit("Auto: " .. (AUTO[mode] or "?"), half * 2 - 6, 11), mode > 0 and C.text or C.label, 11, false, "c")
    if ahit then r.ImGui_OpenPopup(ctx, "##svautom") end
    V.auto_menu(tr, mode)
    foot = foot - 22
  end
  V.mfader(tr, dl, X, W, cy + 4, foot)
end
-- white on a track's colour, but not on the light look's pale one
function V.ink(col, fn)
  local SK, was = r.TKBIT_SKIN, C.text
  if col and not (SK and SK.on and SK.light) then
    C.text = 0xF2F4F6FF
    if SK and SK.keep then SK.keep(C.text) end
  end
  fn()
  C.text = was
end
local function shade(col)                      -- (how much of its colour a strip has)
  local SK = r.TKBIT_SKIN
  return tint(col, SK and SK.on and SK.light and 0.46 or 0.6)
end
function V.strip(tr, x, y, w, h, wdl)
  local col = own(tr)
  rect(wdl, x, y, x + w, y + h, col and shade(col) or C.dev)
  V.ink(col, function() strip_in(tr, wdl, x, y, w, h) end)
end

-- for TK_Theme_Bit_Studio_Inspector.lua, which draws a channel from the same pieces
function V.use()
  ctx = getctx()
  font, bold = fonts()
end
V.G = { text = text, fit = fit, tw = tw, rect = rect, edge = edge, line = line, down = down, plus = plus, area = area, tint = tint, own = own,
  key = key, pan = pan_box, shade = shade, parent = parent_name,
  RED = RED, GOLD = GOLD, REC = REC, MON = MON, AUTO = AUTO }

---------------------------------------------------------------- the channel in the Bitwig layout
-- The same channel in Bit's own look, at the left of the devices and always in sight: "slim" (pan, the keys, fader
-- and meter) or "full" (input, output, pan and width, notes too). Off until it is asked for: ExtState
-- "TK Bit Devices" / "channel", the key at the left of the panel's head and its "..." menu.
V.CHW = { slim = 120, full = 222 }
V.CHM = { { "off", "Off", "No channel panel" }, { "slim", "Narrow", "Pan, mute, solo, record, monitor, fader and meter" },
  { "full", "Full", "Input, output, pan and width, notes, fader and meter" } }
function V.chan_mode()
  if not S.chanm then
    local m = r.GetExtState("TK Bit Devices", "channel")
    S.chanm = V.CHW[m] and m or "off"
  end
  return S.chanm
end
function V.chan_set(m)
  S.chanm = m
  r.SetExtState("TK Bit Devices", "channel", m == "off" and "" or m, true)
end
-- the key in the panel's head: off, narrow, full, off
function V.chan_key(dl, x, y)
  V.use()
  local m = V.chan_mode()
  local hit, hov = area("##chkey", x, y, 22, 16, "Channel panel: " .. ({ off = "off", slim = "narrow", full = "full" })[m]
    .. "\nClick: " .. ({ off = "narrow", slim = "full", full = "off" })[m])
  local c = m ~= "off" and C.accent or hov and C.text or C.dim
  for k = 0, 2 do
    local fx, fy = x + 6 + k * 5, y + ({ 10, 5.5, 8 })[k + 1]
    line(dl, fx, y + 3, fx, y + 13, c, 1)
    rect(dl, fx - 2, fy - 1.5, fx + 2, fy + 1.5, c, 0.5)
  end
  if hit then V.chan_set(({ off = "slim", slim = "full", full = "off" })[m]) end
end
-- how it is shown in a panel this wide: narrower, or not at all, when the devices would have no room left
function V.chan_fit(aw)
  local m = V.chan_mode()
  if m == "full" and aw < V.CHW.full + 180 then m = "slim" end
  if m == "slim" and aw < V.CHW.slim + 130 then m = "off" end
  return m
end

local PANM = { { -1, "Project default" }, { 3, "Stereo balance / mono pan" }, { 5, "Stereo pan (with width)" }, { 6, "Dual pan" }, { 0, "REAPER 3.x balance" } }
local function pan_menu(tr)
  if not r.ImGui_BeginPopup(ctx, "##chpm") then return end
  U.mhead("Pan of this track")
  local cur = math.floor(r.GetMediaTrackInfo_Value(tr, "I_PANMODE"))
  for _, q in ipairs(PANM) do
    if U.mi(q[2], nil, q[1] == cur) then r.SetMediaTrackInfo_Value(tr, "I_PANMODE", q[1]) undo("pan mode") end
  end
  r.ImGui_EndPopup(ctx)
end
-- a knob from -1 to 1: drag (Shift: fine), double-click: reset, right-click: the kind of pan. set(v, done)
local function chan_knob(dl, id, cx, cy, v, label, val, reset, set, tip)
  local _, hov, act = area(id, cx - 14, cy - 14, 28, 28)
  if r.ImGui_IsItemActivated(ctx) then S.ch_k = { id = id, v = v } end
  local d = S.ch_k and S.ch_k.id == id and S.ch_k
  if act and d then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    if dy and dy ~= 0 then
      d.v = math.max(-1, math.min(1, d.v - dy / 80 * (H.mods() and 0.1 or 1)))
      d.moved = true
      set(d.v, false)
    end
    v = d.v
  end
  if r.ImGui_IsItemDeactivated(ctx) and d then
    if d.moved then set(d.v, true) end
    S.ch_k = nil
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then set(reset, true) S.ch_k, v = nil, reset end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##chpm") end
  local t = (v + 1) / 2
  U.knob(dl, cx, cy, 11, t, t, false, hov, nil, nil, { org = 0.5, light = true })
  if act then r.ImGui_SetTooltip(ctx, val(v))
  elseif hov then r.ImGui_SetTooltip(ctx, tip .. ": " .. val(v) .. "\nDrag (Shift: fine), double-click: reset, right-click: kind of pan") end
  text(dl, cx, cy + 22, label, C.label, 11, false, "c")
  return v
end
local function pan_text(v)
  local n = math.floor(math.abs(v) * 100 + 0.5)
  return n == 0 and "C" or n .. (v < 0 and " L" or " R")
end
local function width_text(v) return ("%d %%"):format(math.floor(v * 100 + (v < 0 and -0.5 or 0.5))) end
-- the first knob, and with two = true the second one (width, or the right side of a dual pan)
local function chan_pans(tr, dl, x1, x2, cy, vals)
  local ok, p1, p2, mode = r.GetTrackUIPan(tr)
  if not ok then p1, p2, mode = 0, 1, 3 end
  local function at(cx, v, f) if vals then text(dl, cx, cy + 35, f(v), C.text, 10, false, "c") end end
  if mode == 6 then
    local function dual(key, what)
      return function(v, done) r.SetMediaTrackInfo_Value(tr, key, v) if done then undo(what) end end
    end
    at(x1, chan_knob(dl, "##chp1", x1, cy, p1, x2 and "Left" or "Pan L", pan_text, -1, dual("D_DUALPANL", "pan left"), "Pan of the left side"), pan_text)
    if x2 then at(x2, chan_knob(dl, "##chp2", x2, cy, p2, "Right", pan_text, 1, dual("D_DUALPANR", "pan right"), "Pan of the right side"), pan_text) end
  else
    at(x1, chan_knob(dl, "##chp1", x1, cy, p1, "Pan", pan_text, 0, function(v, done) r.SetTrackUIPan(tr, v, false, done, 2) end, "Pan"), pan_text)
    if x2 and mode == 5 then
      at(x2, chan_knob(dl, "##chp2", x2, cy, p2, "Width", width_text, 1, function(v, done) r.SetTrackUIWidth(tr, v, false, done, 2) end, "Width"), width_text)
    elseif x2 then                              -- (this kind of pan has no width: a click gives the kinds)
      local hit, hov = area("##chp2", x2 - 14, cy - 14, 28, 28, "This track's kind of pan has no width.\nClick: choose Stereo pan to get it")
      r.ImGui_DrawList_AddCircle(dl, x2, cy, 11, hov and C.label or C.track, 24, 1.4)
      line(dl, x2 - 4, cy, x2 + 4, cy, hov and C.text or C.dim, 1.4)
      text(dl, x2, cy + 22, "Width", C.dim, 11, false, "c")
      if hit then r.ImGui_OpenPopup(ctx, "##chpm") end
    end
  end
  pan_menu(tr)
end
local BSTOPS = { { -90, 0x2F7A25FF }, { -40, 0x43982FFF }, { -18, 0x55B53EFF }, { -8, 0xE8C34AFF }, { -2, 0xF08A24FF }, { 0, 0xFF3A1EFF } }
-- meter and fader in one lane, as Bitwig's: the handle lies over the meter. full: with numbers
local function chan_fader(tr, dl, x, y0, y1, full)
  local w = 20
  local a, b = y0 + 10, y1 - 10
  local function at(d) return b - (b - a) * pos_of(d) end
  local function level(d) return d <= -89 and y1 - 3 or math.max(y0 + 2, math.min(y1 - 3, at(d))) end
  rect(dl, x, y0, x + w, y1, C.field, 3)
  local was = STOPS
  STOPS = BSTOPS
  for ch = 0, 1 do bar(dl, x + 3 + ch * 7.5, y0 + 2, x + 9.5 + ch * 7.5, y1 - 2, amp_db(r.Track_GetPeakInfo(tr, ch)), ch, level) end
  STOPS = was
  local lk = M.LK and M.LK.on
  if lk then M.LK.lamps(dl, x + 2, y0 + 2, x + w - 2, y1 - 2, C.field) end
  local last
  for _, m in ipairs({ 6, 0, -6, -12, -24, -48 }) do
    local my = math.floor(at(m)) + 0.5
    if not last or my - last >= 9 then
      line(dl, x + w + 3, my, x + w + 7, my, m == 0 and C.text or 0x5A5A5AFF, 1)
      if full then text(dl, x + w + 11, my, (m > 0 and "+" or "") .. m, m == 0 and C.text or C.dim, 9) end
      last = my
    end
  end
  local db, hot = fdrag(tr, x + w / 2, y0, y1, a, b, track_db(tr))
  local fy = math.floor(at(db))
  if lk then return M.LK.handle(dl, x - 5, x + w + 5, fy, hot, M.LK.trackcol(tr)) end
  local SK = r.TKBIT_SKIN
  local off = SK and SK.off
  if SK then SK.off = true end                  -- (the cap has its own greys in every look)
  rect(dl, x - 6, fy - 5, x + w + 6, fy + 9, 0x00000070, 4)
  rect(dl, x - 6, fy - 7, x + w + 6, fy + 7, hot and 0xF0F0F0FF or 0xD2D2D2FF, 3)
  rect(dl, x - 6, fy, x + w + 6, fy + 7, hot and 0xD4D4D4FF or 0xB4B4B4FF, 3)
  if SK then SK.off = off end
  rect(dl, x - 4, fy - 1, x + w + 4, fy + 1, C.accent)
end
-- mute, solo, record, monitor: two by two, or under each other
local function chan_keys(tr, dl, x, y, w, down1)
  local function face(on, bg, f)
    return function(d, cx, cy, ink)
      if on and bg and not (M.LK and M.LK.on) then rect(d, cx - w / 2 + 1, cy - 9, cx + w / 2 - 1, cy + 9, bg, 2) end
      f(d, cx, cy, ink)
    end
  end
  local function letter(s) return function(d, cx, cy, ink) text(d, cx, cy + 0.5, s, ink, 11, true, "c") end end
  local mute, solo = r.GetMediaTrackInfo_Value(tr, "B_MUTE") >= 0.5, r.GetMediaTrackInfo_Value(tr, "I_SOLO") > 0
  local n = 0
  local function k(id, f, on, tip, bg)
    local kx, ky = x + (down1 and 0 or n % 2 * (w + 3)), y + (down1 and n * 23 or n // 2 * 23)
    n = n + 1
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    U.keycol = bg                                 -- (the Hardware look: its lamp)
    return U.key(id, f, on, w, 20, tip)
  end
  if k("chm", face(mute, nil, letter("M")), mute, "Mute") then r.SetTrackUIMute(tr, mute and 0 or 1, 2) undo("mute") end
  if k("chs", face(solo, 0xE8C34AFF, letter("S")), solo, "Solo", 0xE8C34AFF) then r.SetTrackUISolo(tr, solo and 0 or 1, 2) undo("solo") end
  if not is_master(tr) then
    local arm, mon = r.GetMediaTrackInfo_Value(tr, "I_RECARM") >= 0.5, math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECMON"))
    if k("chr", face(arm, 0xD8372AFF, function(d, cx, cy) r.ImGui_DrawList_AddCircleFilled(d, cx, cy, 4.2, arm and 0xFFFFFFFF or 0xC03A2EFF, 18) end), arm, "Record arm", 0xD8372AFF) then
      r.SetTrackUIRecArm(tr, arm and 0 or 1, 2)
      undo("record arm")
    end
    if k("chi", face(mon > 0, nil, function(d, cx, cy, ink)
      r.ImGui_DrawList_AddCircle(d, cx, cy, 4.4, ink, 18, 1.3)
      r.ImGui_DrawList_PathArcTo(d, cx, cy, 4.4, math.pi / 2, math.pi * 1.5, 12)
      r.ImGui_DrawList_PathFillConvex(d, ink)
      if mon == 2 then text(d, cx + 9, cy, "A", ink, 9, true, "c") end
    end), mon > 0, "Monitor the input: " .. ({ [0] = "off", "on", "auto (not while playing)" })[mon]) then
      r.SetTrackUIInputMonitor(tr, (mon + 1) % 3, 2)
      undo("input monitor")
    end
  end
  return y + (down1 and n * 23 or (n + 1) // 2 * 23)
end
local function chan_field(dl, id, x, y, w, lab, s, popup, tip)
  local hit, hov = area(id, x, y, w, 20, tip)
  rect(dl, x, y, x + w, y + 20, C.field, 3)
  if hov then edge(dl, x, y, x + w, y + 20, C.track, 3) end
  local tx = x + (lab and 28 or 5)
  if lab then text(dl, x + 6, y + 10.5, lab, C.dim, 10) end
  local e = lab and x + w - 15 or x + w - 5
  local f = fit(s, e - tx, 11)
  if lab then text(dl, tx, y + 10.5, f, C.text, 11) down(dl, x + w - 9, y + 10, C.icon) else text(dl, x + w / 2, y + 10.5, f, C.text, 11, false, "c") end
  if hit then r.ImGui_OpenPopup(ctx, popup) end
end
local function chan_auto(tr, dl, x, y, w, lab)
  local mode = math.floor(r.GetMediaTrackInfo_Value(tr, "I_AUTOMODE"))
  chan_field(dl, "##chauto", x, y, w, lab, AUTO[mode] or "?", "##svautom", "Automation mode: " .. (AUTO[mode] or "?"))
  V.auto_menu(tr, mode)
end
local function chan_notes(tr, dl, x, y, w, y1)
  if N.get(tr).other then V.note_switch(dl, tr, x, y, w) y = y + 17 end
  local note, tip = V.note(tr)
  local hit, hov = area("##chnote", x, y, w, y1 - y, tip)
  rect(dl, x, y, x + w, y1, C.field, 3)
  if hov then edge(dl, x, y, x + w, y1, C.track, 3) end
  text(dl, x + 6, y + 9, "NOTES", note ~= "" and C.accent or C.dim, 9, true)
  if note ~= "" then
    r.ImGui_DrawList_PushClipRect(dl, x + 4, y + 16, x + w - 4, y1 - 2, true)
    V.note_draw(dl, tr, x + 6, y + 18, w - 12, y1)
    r.ImGui_DrawList_PopClipRect(dl)
  end
  if hit then r.ImGui_OpenPopup(ctx, "##svnotes") end
  V.note_menu(tr)
end
-- the panel, m = "slim" or "full"; the lower it is, the fewer parts it shows
function V.chan(tr, m, x, y, h)
  V.use()
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local w, master = V.CHW[m], is_master(tr)
  r.ImGui_PushID(ctx, "bitchan" .. r.GetTrackGUID(tr))
  D.plate(dl, x, y, x + w, y + h)
  D.trackstrip(tr, x, y, h)
  D.pane(dl, x + 27, y + 2, x + w - 2, y + h - 2)
  local t, f = y + 8, y + h - 8
  local db = track_db(tr)
  local num = db <= -149 and "-inf" or (("%.1f"):format(db):gsub("^%-0%.0$", "0.0"))
  if m == "full" then
    local L, cw, cy = x + 34, 98, t
    if not master and f - t >= 92 then
      chan_field(dl, "##chin", L, cy, cw, "In", V.input_name(math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))), "##svin", "Record input")
      V.input_menu(tr)
      chan_field(dl, "##chout", L, cy + 23, cw, "Out", r.GetMediaTrackInfo_Value(tr, "B_MAINSEND") >= 0.5 and parent_name(tr) or "None", "##svout", "Output")
      V.output_menu(tr)
      cy = cy + 50
    end
    chan_pans(tr, dl, L + 26, L + 72, cy + 16, true)
    cy = cy + 60
    if N and not master and f - cy >= 34 then chan_notes(tr, dl, L, cy, cw, f) end
    line(dl, L + cw + 7.5, t, L + cw + 7.5, f, C.line, 1)
    local R = L + cw + 15
    cy = chan_keys(tr, dl, R, t, 31, false)
    if f - cy >= 126 then
      chan_auto(tr, dl, R, f - 20, 65, nil)
      f = f - 25
    end
    if f - cy >= 56 then
      fvalue(tr, dl, R, R + 65, cy - 1, db, num .. " dB", 11)
      chan_fader(tr, dl, R + 11, cy + 19, f, true)
    end
  else
    local L = x + 34
    chan_pans(tr, dl, L + 15, nil, t + 15, false)
    fvalue(tr, dl, L + 36, L + 80, t + 1, db, num, 12)
    text(dl, L + 58, t + 25, "dB", C.dim, 10, false, "c")
    local cy = t + 47
    if f - cy >= 56 then chan_fader(tr, dl, L + 5, cy, f, false) end
    local ky = chan_keys(tr, dl, L + 42, cy, 34, true)
    if f - 20 >= ky then chan_auto(tr, dl, L + 42, f - 20, 34, nil) end
  end
  r.ImGui_PopID(ctx)
end

---------------------------------------------------------------- inserts and sends
-- the sends of a track; REAPER counts its hardware outputs apart
local function sends(tr)
  local t = {}
  for i = 0, r.GetTrackNumSends(tr, 0) - 1 do
    local d = r.GetTrackSendInfo_Value(tr, 0, i, "P_DESTTRACK")
    local n = d and r.ValidatePtr(d, "MediaTrack*") and select(2, r.GetTrackName(d)) or "Send " .. i + 1
    t[#t + 1] = { cat = 0, i = i, name = n, dest = d }
  end
  for i = 0, r.GetTrackNumSends(tr, 1) - 1 do
    local ch = math.floor(r.GetTrackSendInfo_Value(tr, 1, i, "I_DSTCHAN")) & 1023
    t[#t + 1] = { cat = 1, i = i, name = r.GetOutputChannelName(ch) or "Out " .. ch + 1 }
  end
  return t
end
function V.send_new(tr)
  if not r.ImGui_BeginPopup(ctx, "##svsend") then return end
  U.mhead("Send to")
  local n = 0
  for i = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, i)
    if t ~= tr then
      n = n + 1
      if U.mi(i + 1 .. "  " .. select(2, r.GetTrackName(t)) .. "##sv" .. i) then
        H.later(function()
          r.Undo_BeginBlock2(0)
          r.CreateTrackSend(tr, t)
          r.Undo_EndBlock2(0, "Channel: add send", -1)
        end)
      end
    end
  end
  if n == 0 then U.text_col(C.dim, "No other tracks") end
  r.ImGui_EndPopup(ctx)
end
local MODES = { { "Post-fader", 0 }, { "Pre-fader (after the FX)", 3 }, { "Pre-FX", 1 } }
function V.sends(tr, x, y, w, h, dl, bare)     -- bare: only the list
  local master = is_master(tr)
  if not bare then
  text(dl, x + 6, y + 10, "Sends", C.text, 12)
  if not master then
    local hit, hov = area("##svsadd", x + w - 24, y, 22, 20, "New send")
    plus(dl, x + w - 13, y + 10, hov and C.text or C.label)
    if hit then r.ImGui_OpenPopup(ctx, "##svsend") end
  end
  end
  local list = sends(tr)
  if not bare and not master and #list == 0 and h >= 60 then
    local hit, hov = area("##svsfirst", x + 2, y + 24, w - 4, 30, "New send")
    edge(dl, x + 2, y + 24, x + w - 2, y + 54, hov and C.icon or 0x5A5A5AFF, 3)
    text(dl, x + w / 2, y + 39, "Add send", hov and C.text or C.dim, 11, false, "c")
    if hit then r.ImGui_OpenPopup(ctx, "##svsend") end
  end
  if not master then V.send_new(tr) end
  if not bare then y, h = y + 24, h - 24 end
  local rows = math.max(0, math.floor(h / 40))
  local first = 0
  if #list > rows then                           -- (the wheel walks through them)
    first = math.min(S.sv_sfirst or 0, #list - rows)
    if r.ImGui_IsMouseHoveringRect(ctx, x, y, x + w, y + h) then
      local wv = r.ImGui_GetMouseWheel(ctx)
      if wv and wv ~= 0 then first = math.max(0, math.min(#list - rows, first + (wv > 0 and -1 or 1))) end
    end
    S.sv_sfirst = first
  end
  for k = 1, math.min(rows, #list) do
    local e = list[k + first]
    local id, cy = "sv" .. e.cat .. "_" .. e.i, y + (k - 1) * 40
    r.ImGui_PushID(ctx, id)
    rect(dl, x + 2, cy, x + w - 2, cy + 36, C.dev, 3)
    edge(dl, x + 2, cy, x + w - 2, cy + 36, 0x101010FF, 3)
    local on = r.GetTrackSendInfo_Value(tr, e.cat, e.i, "B_MUTE") < 0.5
    local vol = r.GetTrackSendInfo_Value(tr, e.cat, e.i, "D_VOL")
    local db = amp_db(vol)
    if area("##pow", x + 2, cy, 20, 20, on and "Mute this send" or "Switch on") then
      r.SetTrackSendInfo_Value(tr, e.cat, e.i, "B_MUTE", on and 1 or 0)
      undo("send mute")
    end
    U.power(dl, x + 12, cy + 11, on and C.accent or C.dim)
    local dbt = db <= -149 and "-inf" or ("%.1f"):format(db)
    text(dl, x + 23, cy + 11, fit(e.name, w - 34 - tw(dbt, 10), 11), on and C.text or C.dim, 11)
    text(dl, x + w - 6, cy + 11, dbt, C.dim, 10, false, "r")
    local bx, bw2 = x + 8, w - 16
    local _, hov, act = area("##lev", bx, cy + 18, bw2, 16)
    local mx = r.ImGui_GetMousePos(ctx)
    if r.ImGui_IsItemActivated(ctx) then S.sv_sd = { x = mx, t = pos_of(db) } end
    local d = S.sv_sd
    if act and d and mx ~= d.x then
      d.t = math.max(0, math.min(1, d.t + (mx - d.x) / bw2 * (H.mods() and 0.15 or 1)))
      d.x, d.moved = mx, true
      db = db_at(d.t)
      r.SetTrackSendInfo_Value(tr, e.cat, e.i, "D_VOL", db <= -149 and 0 or 10 ^ (db / 20))
    end
    if r.ImGui_IsItemDeactivated(ctx) and d then if d.moved then undo("send level") end S.sv_sd = nil end
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      r.SetTrackSendInfo_Value(tr, e.cat, e.i, "D_VOL", 1)
      undo("send level")
      S.sv_sd = nil
    elseif hov and not act then r.ImGui_SetTooltip(ctx, e.name .. "  " .. db_text(db) .. "\nDrag (Shift: fine), double-click: 0 dB, right-click: menu") end
    if hov and r.ImGui_IsMouseClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##smenu") end
    if r.ImGui_BeginPopup(ctx, "##smenu") then
      U.mhead(e.name)
      local mode = math.floor(r.GetTrackSendInfo_Value(tr, e.cat, e.i, "I_SENDMODE"))
      for _, m in ipairs(MODES) do
        if U.mi(m[1], nil, m[2] == mode) then r.SetTrackSendInfo_Value(tr, e.cat, e.i, "I_SENDMODE", m[2]) undo("send mode") end
      end
      r.ImGui_Separator(ctx)
      if e.dest and U.mi("Show that channel") then H.later(function() V.select(e.dest) end) end
      if U.mi("Remove") then H.later(function()
        r.Undo_BeginBlock2(0)
        r.RemoveTrackSend(tr, e.cat, e.i)
        r.Undo_EndBlock2(0, "Channel: remove send", -1)
      end) end
      r.ImGui_EndPopup(ctx)
    end
    rect(dl, bx, cy + 24, bx + bw2, cy + 29, 0x0C0D0EFF, 1)
    rect(dl, bx, cy + 24, bx + bw2 * pos_of(db), cy + 29, on and C.accent or C.icon, 1)
    r.ImGui_PopID(ctx)
  end
  if #list > rows then text(dl, x + w / 2, y + h - 3, ("%d of %d"):format(rows, #list), C.dim, 9, false, "c") end
end
function V.column(tr, x, y, w, h, dl)
  local on = r.GetMediaTrackInfo_Value(tr, "I_FXEN") >= 0.5
  rect(dl, x + 2, y + 6, x + 108, y + 28, 0x1A1A1AFF, 11)
  edge(dl, x + 2, y + 6, x + 108, y + 28, 0x303030FF, 11)
  if area("##svfx", x + 2, y + 6, 22, 22, on and "Switch all inserts off" or "Switch the inserts on") then
    r.SetMediaTrackInfo_Value(tr, "I_FXEN", on and 0 or 1)
    undo("inserts on / off")
  end
  U.power(dl, x + 13, y + 18, on and C.accent or C.dim)
  local hit, hov = area("##svins", x + 25, y + 6, 58, 22, "FX chains: load one, or save this one")
  text(dl, x + 26, y + 17, "Inserts", hov and C.text or C.headtext, 12)
  down(dl, x + 74, y + 18, C.dim)
  if hit then
    S.qc = { track = r.GetTrackGUID(tr), t = { kind = "top", pos = r.TrackFX_GetCount(tr) }, q = "", first = true }
    S.qc_open = true                             -- (opened in the row, where its popup lives)
  end
  hit, hov = area("##svadd", x + 84, y + 6, 24, 22, "Add a device at the end")
  plus(dl, x + 96, y + 17, hov and C.text or C.label)
  if hit then M.browse(tr, { kind = "top", pos = r.TrackFX_GetCount(tr) }) end
  -- at the foot: what Bitwig's track strip has
  local fy = y + h - 24
  local n = 0
  local function icon(id, ic, lit, tip)
    n = n + 1
    return D.sicon(id, x + 4 + (n - 1) * 26, fy, ic, lit, tip, dl)
  end
  if icon("##svrem", U.i_remote, S.rem.open, "Remotes: eight knobs for this track,\neight for the whole project") then
    S.rem.open = not S.rem.open
    r.SetExtState("TK Bit Devices", "track_remotes", S.rem.open and "1" or "0", true)
  end
  if M.SCN and icon("##svscn", M.SCN.icon, M.SCN.st.open, "Scenes: up to eight sounds of the whole chain,\nand a morph from one to another") then M.SCN.toggle() end
  if M.NM and icon("##svnm", M.NM.icon, M.NM.st.open, "Note modulation: notes that move knobs,\neach note with its own amount or curve") then
    if M.NM.st.open then M.NM.tool(false) M.NM.st.open = false else M.NM.tool(true) end
  end
  if icon("##svmod", U.i_mod, S.vm.TRACK, (is_master(tr) and "Project" or "Track") .. " modulators\n(route them to other tracks too)") then S.vm.TRACK = not S.vm.TRACK end
  V.sends(tr, x, y + V.HEAD + 4, w, h - V.HEAD - 34, dl)
end

---------------------------------------------------------------- a device: its name above it
-- draw(x, y, h) is the panel's own drawing; ct = a container
function V.item(tr, i, guid, ct, x, y, h, draw)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local name = F.name(tr, i)
  local on, offline = r.TrackFX_GetEnabled(tr, i), r.TrackFX_GetOffline(tr, i)
  local folded = D.folded(tr, guid)
  local w = draw(x, y + V.HEAD, h - V.HEAD)
  local SK = r.TKBIT_SKIN
  local top = y + 6
  -- the head, as wide as the device: power, name with its menu, the preset, the device's keys
  local keys = {}
  local open = r.TrackFX_GetOpen(tr, i)
  if not offline then
    keys[1] = { "##win", U.window, open, D.open_tip(tr, i, guid, open), function() r.TrackFX_Show(tr, i, open and 2 or 3) end }
    if ct == "drum" then
      keys[#keys + 1] = { "##fold", U.folder, false, "Kits (save this Drum Machine, load one) and Select the pad you play", function() r.ImGui_OpenPopup(ctx, "##kitmenu") end }
    end
    if M.LV and not ct and M.LV.kind(tr, i) then
      keys[#keys + 1] = { "##large", M.LV.icon, M.LV.shows(guid), M.LV.TIP, function() M.LV.toggle(tr, guid) end }
    end
    if type(ct) == "string" and M.SC.can(tr, i, ct) then keys[#keys + 1] = "sc" end
    if not folded then
      keys[#keys + 1] = { "##vr", U.i_remote, S.vr[guid], "Choose the knobs: pages of eight,\neach slot learns a parameter", function() S.vr[guid] = not S.vr[guid] end }
      keys[#keys + 1] = { "##mod", U.i_mod, S.vm[guid], "Modulators", function() S.vm[guid] = not S.vm[guid] end }
      if S.sv_plain[guid] then
        keys[#keys + 1] = { "##lst", V.i_list, S.smplist[guid], S.smplist[guid] and "Show eight knobs" or "Show all parameters",
          function() S.smplist[guid] = not S.smplist[guid] or nil end }
      end
    end
  end
  -- (a narrow one, such as an empty container: the name and its menu first, which has the others too)
  while #keys > 1 and w - 54 - #keys * 21 < 24 do keys[#keys] = nil end
  local kw = #keys * 21
  local nw = tw(name, 12)
  if folded then                                -- (folded: only the name, over an empty panel)
    w = math.min(nw + 58, 260)
    kw, keys = 0, {}
    rect(dl, x, y + V.HEAD, x + w, y + h, C.dev, 5)
    local hit, hov = area("##svunf" .. guid, x, y + V.HEAD, w, h - V.HEAD, "Unfold")
    text(dl, x + w / 2, y + V.HEAD + (h - V.HEAD) / 2, "...", hov and C.text or C.dim, 14, true, "c")
    if hit then D.set_fold(tr, guid, false) end
  end
  if not on and not offline and not folded then
    rect(dl, x + 1, y + V.HEAD + 1, x + w - 1, y + h - 1, 0x00000059, 5)
  end
  rect(dl, x, top, x + w, y + V.HEAD, C.dev, 6, true)
  rect(dl, x, y + V.HEAD - 1, x + 7, y + V.HEAD + 6, C.dev)          -- (the body's own round corners)
  rect(dl, x + w - 7, y + V.HEAD - 1, x + w, y + V.HEAD + 6, C.dev)
  r.ImGui_PushID(ctx, guid)                     -- (the device's own scope: its popups work from here too)
  V.pick(tr, i, guid, ct, x, top, w, y + h - top)
  local sel = guid == S.guid
  edge(dl, x, top, x + w, y + h, sel and (C.accent & 0xFFFFFF00 | 0xB0) or 0x343434FF, 6)
  local cy = y + 20
  if area("##pow", x + 2, cy - 11, 22, 22, on and "Bypass" or "Switch on") then r.TrackFX_SetEnabled(tr, i, not on) end
  U.power(dl, x + 15, cy + 1, on and not offline and C.accent or C.dim)
  -- the preset gets what the name leaves; without 60 px for it it is a key too
  local pre = not offline and not ct and not folded
  local free = w - 28 - 20 - kw - 6
  local pw = pre and math.min(130, free - nw - 8) or 0
  if pre and pw < 60 then
    pw = 0
    table.insert(keys, 2, { "##pre", U.folder, false, "Presets", function() r.ImGui_OpenPopup(ctx, "##preset") end })
    kw, free = kw + 21, free - 21
  end
  nw = math.min(nw, free - (pw > 0 and pw + 8 or 0))
  local hit, hov = area("##name", x + 25, cy - 11, nw + 3, 22)
  if hit then S.guid = guid end
  D.drag_src(guid, name)
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then r.TrackFX_Show(tr, i, open and 2 or 3) end
  if hov and r.ImGui_IsMouseClicked(ctx, 1) then S.guid = guid r.ImGui_OpenPopup(ctx, "##devmenu") end
  if hov and not S.dnd then r.ImGui_SetTooltip(ctx, name .. "\nDouble-click: the plug-in's window, drag: another place, right-click: menu") end
  text(dl, x + 27, cy, fit(name, nw, 12), on and not offline and C.text or C.dim, 12)
  local ahit, ahov = area("##arr", x + 28 + nw, cy - 11, 18, 22, "Menu")
  down(dl, x + 37 + nw, cy + 1, ahov and C.text or C.dim)
  if ahit then S.guid = guid r.ImGui_OpenPopup(ctx, "##devmenu") end
  D.devmenu(tr, i, guid, name, ct and true or false, false)
  local ix = x + w - 24
  for _, k in ipairs(keys) do
    if k == "sc" then D.sc_key(tr, i, guid, ct, ix, cy - 8, dl)
    elseif D.sicon(k[1], ix, cy - 9, k[2], k[3], k[4], dl) then k[5]() end
    ix = ix - 21
  end
  if pw > 0 then
    local px1 = x + w - 6 - kw
    local px0 = px1 - pw
    local phit, phov = area("##pre", px0, cy - 9, pw, 18, "Presets")
    rect(dl, px0, cy - 9, px1, cy + 9, 0x111111FF, 3)
    if phov then edge(dl, px0, cy - 9, px1, cy + 9, C.dim, 3) end
    text(dl, px0 + pw / 2, cy, fit(V.preset(tr, i, guid), pw - 12, 11), C.label, 11, false, "c")
    if phit then r.ImGui_OpenPopup(ctx, "##preset") end
  end
  if pre then D.preset_menu(tr, i) end
  -- the rest of the head is a place to take the device by too (drawn last: the keys come first)
  local bhit, bhov = area("##head", x, top, w, y + V.HEAD - top)
  if bhit then S.guid = guid end
  D.drag_src(guid, name)
  if bhov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then r.TrackFX_Show(tr, i, open and 2 or 3) end
  if bhov and r.ImGui_IsMouseClicked(ctx, 1) then S.guid = guid r.ImGui_OpenPopup(ctx, "##devmenu") end
  r.ImGui_PopID(ctx)
  local f = r.ImGui_GetFrameCount(ctx)
  if S.sv_at ~= f then S.sv_at, S.sv_items = f, {} end
  S.sv_items[#S.sv_items + 1] = { x, x + w, i, y + (ct and not folded and V.HEAD or h) }
  return w
end
-- where a dragged device may be let go: not only in the narrow gaps, also on a device itself: its left half is
-- the place before it, its right half the one after. A container only has its head for that (what is under it has
-- places of its own). n: the last place
local function drop_wide(n, y, h)
  if not (S.dnd or S.xfx_on) or S.sv_at ~= r.ImGui_GetFrameCount(ctx) then return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  local g = GAP / 2
  for k, d in ipairs(S.sv_items) do
    local nxt, mid = S.sv_items[k + 1], (d[1] + d[2]) / 2
    for _, z in ipairs({ { d[1] - g, mid, d[3], d[1] - g }, { mid, d[2] + g, nxt and nxt[3] or n, d[2] + g } }) do
      local t = { kind = "top", pos = z[3] }
      if S.xfx_on then S.fxslots[#S.fxslots + 1] = { z[1], y, z[2], d[4], t, H.tkey(t) } end
      if S.dnd and not S.drop_hit and mx >= z[1] and mx < z[2] and my >= y and my <= d[4] then
        S.drop_hit = t
        rect(r.ImGui_GetWindowDrawList(ctx), z[4] - 1.5, y + 6, z[4] + 1.5, y + h, C.accent, 1)
      end
    end
  end
end
-- a click anywhere in a device selects it, also one on a knob; not while a click means something else (routing,
-- learning). The panel keeps devices on the track itself as selected only: one inside a container (its strip
-- clicked) selects that container, where it would jump to the first device
function V.pick(tr, i, guid, ct, x, y, w, h)
  if ct and S.guid and S.guid ~= guid and not F.index(tr, S.guid) then
    local at = F.at(tr, S.guid)
    if at and at >= 0x2000000 and (at - 0x2000000) % (r.TrackFX_GetCount(tr) + 1) - 1 == i then S.guid = guid end
  end
  if guid == S.guid or S.route or S.route_src or S.learn or not r.ImGui_IsMouseClicked(ctx, 0) then return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  if mx < x or mx >= x + w or my < y or my >= y + h then return end
  if not r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_ChildWindows() | r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem()) then return end
  S.guid = guid
end
-- the preset on show, asked twice a second; a star: changed since
function V.preset(tr, i, guid)
  S.sv_pre = S.sv_pre or {}
  local e, now = S.sv_pre[guid], r.time_precise()
  if not e or now - e.t > 0.5 or e.b ~= (S.bpcur and S.bpcur[guid]) then
    local same, n = r.TrackFX_GetPreset(tr, i, "")
    local b = S.bpcur and S.bpcur[guid]
    n = b or n
    local VP = not b and M.FC and M.FC.VP
    local v = VP and VP.plug(tr, i) and VP.cur(tr, guid)   -- (one of Valhalla's own)
    if v then n, same = v:match("([^/]+)$"), not VP.changed(tr, i, guid) end
    e = { t = now, b = b, s = n == "" and "Presets" or n .. ((same or b) and "" or "*") }
    S.sv_pre[guid] = e
  end
  return e.s
end
function V.i_list(dl, cx, cy, col)
  for k = -4, 4, 4 do
    r.ImGui_DrawList_AddCircleFilled(dl, cx - 5, cy + k, 1.2, col, 6)
    line(dl, cx - 2, cy + k, cx + 6, cy + k, col, 1.4)
  end
end

-- eight knobs: the page of remote controls on show, else the plug-in's first eight parameters
local function first8(tr, i, guid)
  S.sv_first = S.sv_first or {}
  local n = r.TrackFX_GetNumParams(tr, i)
  local c = S.sv_first[guid]
  if c and c.n == n then return c end
  c = { n = n }
  local skip = {}
  for _, id in ipairs({ ":bypass", ":wet", ":delta" }) do
    local p = r.TrackFX_GetParamFromIdent(tr, i, id)
    if p and p >= 0 then skip[p] = true end
  end
  for p = 0, n - 1 do
    if not skip[p] then
      c[#c + 1] = { p = p, n = select(2, r.TrackFX_GetParamName(tr, i, p, "")) }
      if #c == 8 then break end
    end
  end
  S.sv_first[guid] = c
  return c
end
-- The names under the knobs. What all of them start with goes when the page's name says it already ("Osc 1
-- Pan", "Osc 1 Volume" on the page OSC1: Pan, Volume), the tip keeps the whole name; a long one takes two
-- lines. Kept per page and width
local function words(s)
  local t = {}
  for a, b in s:gmatch("([^%s_:]+)([%s_:]*)") do t[#t + 1] = { a, b } end
  return t
end
local function join(t, a, b)
  local s = ""
  for k = a, b do s = s .. t[k][1] .. (k < b and t[k][2] or "") end
  return s
end
local labels, nlabels = {}, 0
local function names(slots, w, page)
  local all, n = "", 0
  for k = 1, 8 do local s = slots[k] if s then all = all .. s.n n = n + 1 end all = all .. "\0" end
  local key = math.floor(w) .. "\0" .. page .. "\0" .. all
  local c = labels[key]
  if c and c.font == font then return c end
  if nlabels > 300 then labels, nlabels = {}, 0 end
  c = { font = font, lines = 1 }
  local parts, same = {}, 99
  for k = 1, 8 do
    if slots[k] then
      parts[k] = words(slots[k].n)
      same = math.min(same, #parts[k] - 1)          -- (a name keeps one word at least)
    end
  end
  local first
  for k = 1, 8 do
    local t = parts[k]
    if t then
      first = first or t
      for q = 1, same do if t[q][1] ~= first[q][1] then same = q - 1 break end end
    end
  end
  local bare = function(s) return (s:lower():gsub("[%s%p]", "")) end
  while same > 0 and n > 1 and not bare(page):find(bare(join(first, 1, same)), 1, true) do same = same - 1 end
  if n < 2 then same = 0 end
  for k = 1, 8 do
    local t = parts[k]
    if t then
      local s = #t > 0 and join(t, same + 1, #t) or slots[k].n
      if tw(s, 11) <= w then c[k] = { s }
      else
        local at = same + 1                          -- (as many words as fit on the first line)
        while at < #t - 1 and tw(join(t, same + 1, at + 1), 11) <= w do at = at + 1 end
        if at < #t then
          c[k], c.lines = { fit(join(t, same + 1, at), w, 11), fit(join(t, at + 1, #t), w, 11) }, 2
        else c[k] = { fit(s, w, 11) } end
      end
    end
  end
  labels[key], nlabels = c, nlabels + 1
  return c
end
-- where a knob's blue arc starts: at the parameter's default, so an untouched one has none (asked once a
-- second; nil: not known, the arc starts at the left)
function V.def(tr, i, guid, p)
  S.sv_def = S.sv_def or {}
  local t, now = S.sv_def[guid], r.time_precise()
  if not t or now - t.t > 1 then t = { t = now } S.sv_def[guid] = t end
  if t[p] == nil then t[p] = F.pdef(tr, i, p) or false end
  return t[p] or nil
end
function V.knobs(tr, i, guid, x, y, w, h, dl)
  local pl, list = RC.entries(tr, i, guid)
  local e = list[RC.sel(guid, pl, list)]
  local slots
  if e and e.kind == "p" then
    slots = {}
    for k = 1, 8 do
      local s = pl.pages[e.k].slots[k]
      local p = s and RC.resolve(tr, i, guid, s)
      slots[k] = p and { p = p, n = s.label or s.n } or false
    end
  else slots = first8(tr, i, guid) end
  local pages = pl and #pl.pages or 0
  local top = 6
  if e and e.kind == "p" and pages > 1 then      -- its pages: before, name, next
    top = 24
    local a, ah = area("##svpb", x + 8, y + 5, 22, 18, "Page before")
    local b, bh = area("##svpn", x + w - 30, y + 5, 22, 18, "Next page")
    local cy = y + 14
    r.ImGui_DrawList_AddTriangleFilled(dl, x + 21, cy - 4, x + 21, cy + 4, x + 16, cy, ah and C.text or C.dim)
    r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 21, cy - 4, x + w - 21, cy + 4, x + w - 16, cy, bh and C.text or C.dim)
    local pn = fit(e.name or "", w - 100, 11)
    local half = tw(pn, 11) / 2
    local c, ch = area("##svpl", x + w / 2 - half - 6, y + 5, half * 2 + 24, 18, "Page " .. e.k .. " of " .. pages .. ": click for the list")
    text(dl, x + w / 2, cy, pn, ch and C.text or C.label, 11, false, "c")
    down(dl, x + w / 2 + half + 9, cy, ch and C.text or C.dim)
    if c then r.ImGui_OpenPopup(ctx, "##svpages") end
    if r.ImGui_BeginPopup(ctx, "##svpages") then
      for k = 1, pages do
        if U.mi((pl.pages[k].name or "Page " .. k) .. "##svpg" .. k, nil, k == e.k) then RC.go(guid, { kind = "p", k = k }) end
      end
      r.ImGui_Separator(ctx)
      if U.mi("Choose the knobs...") then S.vr[guid] = true end
      r.ImGui_EndPopup(ctx)
    end
    if a or b then RC.go(guid, { kind = "p", k = (e.k - 1 + (a and -1 or 1)) % pages + 1 }) end
  end
  local cw, chh = (w - 12) / 4, (h - top - 6) / 2
  local lab = names(slots, cw - 6, e and e.kind == "p" and pages > 1 and e.name or "")
  local more = (lab.lines - 1) * 12
  if chh - 36 - more < 30 then more = 0 end          -- (a low panel: one line)
  local rb = math.max(9, math.min(20, (chh - 38 - more) / 2.6))
  for k = 1, 8 do
    local s = slots[k]
    if s then
      local cx = math.floor(x + 6 + cw * ((k - 1) % 4 + 0.5))
      local cy = math.floor(y + top + chh * ((k - 1) // 4) + (chh - (2.6 * rb + 34 + more)) / 2 + 17 + more + 1.3 * rb)
      local val = select(2, r.TrackFX_GetFormattedParamValue(tr, i, s.p, ""))
      D.bwknob(tr, i, s.p, "svk" .. k, dl, cx, cy, rb, "studio", s.n, function() return s.n .. ": " .. val end, nil, nil, nil, V.def(tr, i, guid, s.p))
      local a, b = lab[k][1], lab[k][2]
      if b and more == 0 then a, b = fit(a .. " " .. b, cw - 6, 11), nil end
      local ly = cy - 1.3 * rb - 9
      text(dl, cx, ly - (b and 12 or 0), a, C.label, 11, false, "c")
      if b then text(dl, cx, ly, b, C.label, 11, false, "c") end
      text(dl, cx, cy + 1.3 * rb + 10, fit(val, cw - 4, 12), C.text, 12, false, "c")
    end
  end
  if not slots[1] and #slots == 0 then text(dl, x + w / 2, y + h / 2, "No parameters", C.dim, 12, false, "c") end
end

-- the last place in the row: a big plus
function V.add(n, x, y, h, tr)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  D.drop_slot(x + 2, y, h, { kind = "top", pos = n })
  if S.dnd and not S.drop_hit then              -- (the whole big plus)
    local mx, my = r.ImGui_GetMousePos(ctx)
    if mx >= x and mx < x + V.ADD and my >= y and my <= y + h then
      S.drop_hit = { kind = "top", pos = n }
      rect(dl, x - GAP / 2 - 1.5, y + 6, x - GAP / 2 + 1.5, y + h, C.accent, 1)
    end
  end
  drop_wide(n, y, h)
  y, h = y + 6, h - 6
  local bx, bw = x + GAP / 2 + 4, V.ADD - GAP
  local ky = y + h / 2 + 10                     -- (the FX chains' key under it, when that is on; it comes first)
  local chain = h >= 60 and D.chainkey_on()
  local khit, khov
  if chain then
    khit, khov = area("##svaddch", bx, ky, bw, 24, "FX chains: load one here\n(Shift+click in the menu: inside a container named after it)")
  end
  local hit, hov = area("##svaddbig", bx, y, bw, h, "Add a device: click for the browser, right-click for the quick menu")
  edge(dl, bx, y, bx + bw, y + h, hov and C.icon or 0x303030FF, 6)
  plus(dl, bx + bw / 2, y + h / 2 - 8, hov and C.text or C.dim, 7, 2)
  if chain then
    U.chainicon(dl, bx + bw / 2, ky + 12, khov and C.text or C.dim)
    if khit then
      S.qc = { track = r.GetTrackGUID(tr), t = { kind = "top", pos = n }, q = "", first = true }
      S.qc_open = true
    end
  end
  if hit then M.browse(tr, { kind = "top", pos = n }) end
  if hov and r.ImGui_IsMouseClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##svaddm") end
  if r.ImGui_BeginPopup(ctx, "##svaddm") then
    U.mhead("Add a device")
    if U.mi("Browse...") then M.browse(tr, { kind = "top", pos = n }) end
    if U.mi("REAPER's FX browser") then r.Main_OnCommand(40271, 0) end
    D.add_items(tr, { kind = "top", pos = n })
    r.ImGui_EndPopup(ctx)
  end
  return V.ADD
end

---------------------------------------------------------------- the channels, as tabs
function V.select(tr)
  r.PreventUIRefresh(1)
  r.SetOnlyTrackSelected(tr)
  if is_master(tr) then r.SetTrackSelected(tr, true) end
  r.PreventUIRefresh(-1)
end
local function channels()                      -- the tracks the mixer shows
  local n, now = r.GetProjectStateChangeCount(0), r.time_precise()
  local c = S.sv_ch
  if not c or c.n ~= n or now - c.t > 1 or c.proj ~= r.EnumProjects(-1) then
    c = { n = n, t = now, proj = r.EnumProjects(-1) }
    for i = 0, r.CountTracks(0) - 1 do
      local t = r.GetTrack(0, i)
      if r.IsTrackVisible(t, true) then c[#c + 1] = { t = t, i = i + 1, name = select(2, r.GetTrackName(t)) } end
    end
    S.sv_ch = c
  end
  return c
end
function V.tab(tr, cur, x, y, w, h, num, name, dl)
  local col = own(tr)
  local on = tr == cur
  local hit, hov = area("##svtab" .. num, x, y, w - 3, h)
  local SK = r.TKBIT_SKIN
  local light = SK and SK.on and SK.light
  local ink, soft = on and C.text or C.label, on and C.text or C.dim
  local was = SK and SK.off
  if light or not col then
    rect(dl, x, y + 3, x + w - 3, y + h, col and tint(col, on and 0.5 or hov and 0.34 or 0.2) or on and 0x4A4A4AFF or hov and 0x333333FF or C.dev, 2)
    rect(dl, x, y + 3, x + w - 3, y + 5, col or C.icon)
  else                                           -- (the open one its full colour, the others a shade of it)
    local lum = 0.3 * (col >> 24 & 255) + 0.59 * (col >> 16 & 255) + 0.11 * (col >> 8 & 255)
    rect(dl, x, y + 3, x + w - 3, y + h, on and col or tint(col, hov and 0.7 or 0.56), 2)
    ink = on and lum > 150 and 0x101010FF or 0xF2F4F6FF
    soft = ink
    if SK then SK.off = true end
  end
  local mx = w >= 84 and 34 or 6
  local tx = x + 7
  if num ~= "M" and w >= 70 then text(dl, tx, y + h / 2 + 2, num, soft, 10) tx = tx + math.max(13, tw(num, 10) + 6) end
  text(dl, tx, y + h / 2 + 2, fit(name, x + w - mx - 3 - tx, 11), ink, 11)
  if SK then SK.off = was end
  if mx > 6 then
    local bx, by = x + w - 34, y + h / 2 - 1
    rect(dl, bx, by, bx + 25, by + 5, 0x0C0D0EFF, 1)
    local a = math.max(r.Track_GetPeakInfo(tr, 0), r.Track_GetPeakInfo(tr, 1))
    local t = math.max(0, math.min(1, (amp_db(a) + 60) / 60))
    if t > 0.01 then rect(dl, bx, by + 1, bx + 25 * t, by + 4, a >= 1 and 0xF04A3AFF or 0x68CD60FF, 1) end
  end
  if hov then r.ImGui_SetTooltip(ctx, name) end
  if hit then H.later(function() if r.ValidatePtr(tr, "MediaTrack*") then V.select(tr) end end) end
end
function V.tabs(cur, x, y, w, h, dl)
  rect(dl, x, y, x + w, y + h, 0x0E0F10FF)
  local master = r.GetMasterTrack(0)
  local right = x + w - 46
  local list = channels()
  V.tab(master, cur, right - 104, y, 104, h - 1, "M", "Master", dl)
  local x0, x1 = x + 3, right - 110
  local room = x1 - x0
  if room > 40 and #list > 0 then
    local tabw = math.max(62, math.min(112, math.floor(room / #list)))
    local most = math.max(0, #list * tabw - room)
    local off = S.sv_off or 0
    if S.sv_seen ~= cur or S.sv_room ~= room then        -- (another channel: its tab comes into view)
      S.sv_seen, S.sv_room = cur, room
      for k, e in ipairs(list) do
        if e.t == cur then
          if (k - 1) * tabw < off then off = (k - 1) * tabw elseif k * tabw > off + room then off = k * tabw - room end
        end
      end
    end
    if most > 0 and r.ImGui_IsMouseHoveringRect(ctx, x0, y, x1, y + h) then
      local wv, wh = r.ImGui_GetMouseWheel(ctx)
      local d = (wv ~= 0 and wv or -(wh or 0))
      if d ~= 0 then off = off - d * tabw end
    end
    off = math.max(0, math.min(most, off))
    S.sv_off = off
    r.ImGui_PushClipRect(ctx, x0, y, x1, y + h, true)
    for k = math.floor(off / tabw) + 1, math.min(#list, math.ceil((off + room) / tabw)) do
      local e = list[k]
      if r.ValidatePtr(e.t, "MediaTrack*") then V.tab(e.t, cur, x0 + (k - 1) * tabw - off, y, tabw, h - 1, tostring(e.i), e.name, dl) end
    end
    r.ImGui_PopClipRect(ctx)
  end
  -- the panel's own menu and the cross
  local hit, hov = area("##pset", right + 2, y + 4, 20, 20, "Help, look, controller knobs, plug-in screenshots")
  for k = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, right + 12 + k * 4, y + 14, 1.5, hov and C.text or C.dim, 6) end
  if hit then r.ImGui_OpenPopup(ctx, "##psetp") end
  D.settings_popup()
  hit, hov = area("##close", right + 23, y + 4, 20, 20, "Close the panel")
  local cx, cy, ic = right + 33, y + 14, hov and C.text or C.dim
  line(dl, cx - 3.5, cy - 3.5, cx + 3.5, cy + 3.5, ic, 1.4)
  line(dl, cx + 3.5, cy - 3.5, cx - 3.5, cy + 3.5, ic, 1.4)
  if hit then S.close = true end
end

---------------------------------------------------------------- the window
-- row: the panel's own row of devices; note: what the panel has to say (a refusal, learning, routing)
function V.frame(tr, note, row)
  ctx = getctx()
  font, bold = fonts()
  S.sv_plain = S.sv_plain or {}
  S.docked = r.ImGui_IsWindowDocked(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetWindowPos(ctx)
  local w, h = r.ImGui_GetWindowSize(ctx)
  r.ImGui_PushClipRect(ctx, x, y, x + w, y + h, false)
  local ih = h - V.TH
  if tr then
    local sx, col = x, own(tr) or C.icon
    if w >= 520 then
      V.strip(tr, sx, y + 3, V.SW, ih - 6, dl)
      sx = sx + V.SW + 3
    end
    rect(dl, sx, y, x + w, y + ih, 0x171717FF)
    rect(dl, x, y, x + w, y + 3, col)
    rect(dl, x, y + ih - 3, x + w, y + ih, col)
    V.column(tr, sx, y + 3, V.CW, ih - 6, dl)
    sx = sx + V.CW
    r.ImGui_SetCursorScreenPos(ctx, sx, y + 3)
    row(math.max(40, x + w - sx), ih - 6)
    if note then
      local nw = tw(note, 12) + 20
      local nx = math.max(sx, x + w - nw - 8)
      local fdl = r.ImGui_GetForegroundDrawList(ctx)
      rect(fdl, nx, y + 5, nx + nw, y + 29, C.dev_strip, 4)
      edge(fdl, nx, y + 5, nx + nw, y + 29, C.accent, 4)
      text(fdl, nx + 10, y + 17, note, C.text, 12)
    end
  else
    rect(dl, x, y, x + w, y + ih, C.dev_strip)
    text(dl, x + w / 2, y + ih / 2, "No channel selected: click one below", C.label, 12, false, "c")
  end
  V.tabs(tr, x, y + ih, w, V.TH, dl)
  r.ImGui_PopClipRect(ctx)
end

return V
