-- TK Theme Bit - Inspector: Bitwig's inspector panel for REAPER, meant to be docked at the
-- left. It shows what you touched last: a track (name, colour, volume, pan, mute / solo /
-- arm / monitoring, input, output, sends, FX) or a clip (name, colour, position, gain,
-- pan, fades, pitch, rate, mute / loop / reverse, source). TRACK | CLIP at the top picks
-- one by hand; it follows the selection again when you click elsewhere.
--
-- Laid out as Bitwig's: a header bar per selection, the colour chip and name over a 3 x 8
-- palette, rows with a grey label and a black value box with orange figures.
-- Values: drag a box up / right (Shift = fine), double-click to type, right-click for the
-- default.
-- Clip edits go to every selected clip. Run the action again to close the panel.
-- Right-click a header bar: hide parts and add your own actions, per kind of selection.

local r = reaper
-- Follow TK Theme: every colour drawn below goes through this (a missing file: Bit's own colours)
pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Skin.lua")
-- the interface font: Lato (Bitwig's own), shipped in fonts/ next to this script (SIL Open Font
-- License, fonts/OFL.txt); Inter by name when the file is missing or ReaImGui is too old for it
local function bit_font(bold)
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "fonts/Lato-"
    .. (bold and "Semibold" or "Regular") .. ".ttf"
  if r.ImGui_CreateFontFromFile and r.file_exists(file) then
    local ok, f = pcall(r.ImGui_CreateFontFromFile, file)
    if ok and f then return f end
  end
  return r.ImGui_CreateFont("Inter", bold and r.ImGui_FontFlags_Bold and r.ImGui_FontFlags_Bold() or 0)
end
if not r.ImGui_CreateContext then
  r.ShowMessageBox("The inspector needs ReaImGui (install it through ReaPack).", "TK Theme Bit", 0)
  return
end
do
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  if not major or (tonumber(major) == 0 and tonumber(minor) < 10) then
    r.ShowMessageBox("The inspector needs ReaImGui 0.10 or newer.", "TK Theme Bit", 0)
    return
  end
end

-- run again: close (toggle state on while open, for a toolbar button)
if r.set_action_options then r.set_action_options(1 | 4) end
local _, _, section_id, cmd_id = r.get_action_context()

local ctx = r.ImGui_CreateContext(TKBIT_OPS and "TK Theme Bit operators" or "TK Theme Bit inspector")
-- a very narrow panel (docked and dragged small) leaves widths of 0 or less, and ImGui
-- stops the script on a zero-size InvisibleButton: every one is at least 1 x 1 (this
-- changes the function for this script only)
do
  local invisible = r.ImGui_InvisibleButton
  r.ImGui_InvisibleButton = function(c, id, w, h, ...)
    return invisible(c, id, math.max(1, w), math.max(1, h), ...)
  end
end
local font = bit_font()
r.ImGui_Attach(ctx, font)
-- the header bars' bold face
local font_bold = bit_font(true)
r.ImGui_Attach(ctx, font_bold)

local mode = "track"      -- "track" or "clip"
local last_context        -- REAPER's cursor context the last time it changed
local edit_name = {}      -- name fields being typed in, by id
local dock_to             -- set by the dock key: applied before the next Begin
local bottom_h            -- the bottom block's height, measured the frame before

local function undo(desc) r.Undo_OnStateChangeEx2(0, "Inspector: " .. desc, -1, -1) end

-- FX order by dragging in DEVICES. Moving FX renumbers them, and a parameter link (plink.effect)
-- holds a number: every link is noted by GUID before the move and put right after it.
local fxmove = {}
function fxmove.cfg(tr, i, p, key)
  local ok, v = r.TrackFX_GetNamedConfigParm(tr, i, "param." .. p .. "." .. key)
  return ok and tonumber(v) or nil
end
function fxmove.snap(tr)
  local out, n = {}, r.TrackFX_GetCount(tr)
  for i = 0, n - 1 do
    local g = r.TrackFX_GetFXGUID(tr, i)
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      if (fxmove.cfg(tr, i, p, "plink.active") or 0) ~= 0 then
        local e = fxmove.cfg(tr, i, p, "plink.effect") or -1
        if e >= 0 and e < n then out[#out + 1] = { tgt = g, p = p, src = r.TrackFX_GetFXGUID(tr, e) } end
      end
    end
  end
  return out
end
function fxmove.index(tr, guid)
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if r.TrackFX_GetFXGUID(tr, i) == guid then return i end
  end
end
function fxmove.move(tr, from, to)
  if not from or from == to then return end
  local snap = fxmove.snap(tr)
  r.Undo_BeginBlock2(0)
  r.TrackFX_CopyToTrack(tr, from, tr, to, true)
  for _, e in ipairs(snap) do
    local ti, si = fxmove.index(tr, e.tgt), fxmove.index(tr, e.src)
    if ti and si and fxmove.cfg(tr, ti, e.p, "plink.effect") ~= si then
      r.TrackFX_SetNamedConfigParm(tr, ti, "param." .. e.p .. ".plink.effect", tostring(si))
    end
  end
  r.Undo_EndBlock2(0, "Inspector: move FX", -1)
end

local function amp_db(a)
  if a < 0.0000001 then return "-inf dB" end
  return string.format("%.1f dB", 20 * math.log(a, 10))
end

-- the fader mapping REAPER uses itself (0 .. 1000 over -inf .. +12 dB)
local function amp_to_t(a)
  if a < 0.0000001 then return 0 end
  return math.max(0, math.min(1, r.DB2SLIDER(20 * math.log(a, 10)) / 1000))
end
local function t_to_amp(t)
  if t <= 0 then return 0 end
  return 10 ^ (r.SLIDER2DB(t * 1000) / 20)
end

-- typed values: the first number in what was typed, read for each kind of field
local function num(s) return tonumber((s or ""):match("[%-%+]?%d*%.?%d+")) end
local function parse_db(s)
  local v = num(s)
  return v and amp_to_t(10 ^ (v / 20))
end
local function parse_pan(s)      -- 50 = 50 % right, -50 = left; also "50L" / "50R"
  local v = num(s)
  if not v then return nil end
  if (s or ""):upper():find("L") then v = -math.abs(v) end
  return (math.max(-100, math.min(100, v)) / 100 + 1) / 2
end
local function pan_text(p)
  if math.abs(p) < 0.005 then return "C" end
  return string.format("%d%% %s", math.floor(math.abs(p) * 100 + 0.5), p < 0 and "L" or "R")
end

-- Bitwig's inspector, measured from its panel: a header bar with the selection type, the
-- colour chip with the name beside it over a 3 x 8 palette, then rows with a right-aligned
-- grey label and a black value box with orange figures; groups apart by thin lines;
-- on / off keys grey, orange when on
-- colours measured from Bitwig's inspector (2026-11-24): panel 18, the empty part under it
-- 10, value boxes 4, lines and header bars 36, labels a warm grey 185/180/180, figures
-- 247/93/7, keys a gradient 54 -> 41 (orange 255/96/0 -> 248/93/0)
local C = {
  bg = 0x121212FF, empty = 0x0A0A0AFF, field = 0x040404FF, line = 0x242424FF, accent = 0xFF6000FF,
  accent_hi = 0xFF7A26FF, fill = 0x3E1A04FF, text = 0xE6E6E6FF, dim = 0x8A8A8AFF,
  label = 0xB9B4B4FF, value = 0xF75D07FF, headbar = 0x242424FF, headtext = 0xCFCFCFFF,
  seg = 0x363636FF, seg_hi = 0x444444FF, key_top = 0x363636FF, key_bot = 0x292929FF,
  key_edge = 0x0A0A0AFF, on_top = 0xFF6000FF, on_bot = 0xF85D00FF,
}
-- a Bitwig-like palette, 3 rows of 8 (row 1 muted, row 2 strong, row 3 light); the last
-- cell is "no colour"
local PALETTE = {
  0x3A3A3A, 0x5A5A5A, 0x7E7E7E, 0x5C6B8A, 0x8A6A4A, 0xB08A5A, 0x5450B0, 0x7B5AD0,
  0xD12E2E, 0xE8451C, 0xF07A1A, 0xD99D10, 0x7A8A1C, 0x2A8A3E, 0x1AA28C, 0x2E7FD1,
  0xE0606A, 0xF08A70, 0xF5A850, 0xE8C34A, 0xA6C040, 0x5CC05C, 0x4CC8C0, false,
}
local ROW_H = 18
local edit = {}           -- the value box being typed in: id, buffer, first frame

local U                    -- (filled below)
local function col_w()    -- the label column: about 40 % of the panel
  local w = r.ImGui_GetContentRegionAvail(ctx)
  if U.studio then return math.max(62, math.floor(w * 0.46)) end
  return math.max(68, math.floor(w * 0.43))
end

local function text_col(col, s)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), col)
  r.ImGui_Text(ctx, s)
  r.ImGui_PopStyleColor(ctx)
end

local function label(s) text_col(C.dim, s) end

-- the header bar across the panel: "AUDIO CLIP", "TRACK 3", "NOTES (8)", ... The first
-- one (main) is Bitwig's single bar that changes with the selection; it carries the dock
-- and close icons at its right end.
local want_close = false
-- the user's own layout, per context (track, audio clip, MIDI clip, envelope, time range):
-- parts hidden through the header's right-click menu, and an ACTIONS block of their own
-- actions. ctx_key: the context drawn now; any: something drawn since the main header.
U = { ctx_key = "track", any = false, hidden = {}, actions = {} }
U.OPS = TKBIT_OPS            -- started by TK_Theme_Bit_Operators.lua: only the OPERATORS, in a small window
U.WHAT = U.OPS and "operators" or "inspector"
local function head(title, main)
  if U.nohead then                             -- (the Studio view has a bar of its own over it)
    if main then U.any = false end
    return
  end
  if not main then r.ImGui_Dummy(ctx, 0, 4) end
  if main then U.any = false end
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  -- right-click on any header bar: what to show here, and the actions
  if r.ImGui_IsMouseHoveringRect(ctx, x - 6, y, x + w + 6, y + 20) and r.ImGui_IsMouseClicked(ctx, 1)
    and r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_ChildWindows()) then
    U.want_menu = true
  end
  r.ImGui_DrawList_AddRectFilled(dl, x - 6, y, x + w + 6, y + 20, C.headbar)
  r.ImGui_PushFont(ctx, font_bold, 11)
  local tw, th = r.ImGui_CalcTextSize(ctx, title)
  local room = main and not TKBIT_HOST and w - 40 or w
  r.ImGui_DrawList_AddText(dl, x + math.max(0, (room - tw) / 2), y + (20 - th) / 2, C.headtext, title)
  r.ImGui_PopFont(ctx)
  if main and not TKBIT_HOST then              -- (TKBIT_HOST: shown inside TK Workbench, which has these)
    -- dock / float (a panel, its left part filled when docked), then close
    local docked = U.docked                    -- (the window's own answer: a child window always says no)
    r.ImGui_SetCursorScreenPos(ctx, x + w - 38, y + 2)
    if r.ImGui_InvisibleButton(ctx, "##dock", 16, 16) then dock_to = docked and 0 or -1 end
    local hov = r.ImGui_IsItemHovered(ctx)
    local ic = hov and C.text or C.dim
    r.ImGui_DrawList_AddRect(dl, x + w - 35, y + 5, x + w - 25, y + 14, ic, 1)
    if docked then r.ImGui_DrawList_AddRectFilled(dl, x + w - 35, y + 5, x + w - 32, y + 14, C.accent) end
    if hov then
      r.ImGui_SetTooltip(ctx, docked and "Float the " .. U.WHAT or U.OPS and "Dock the operators (in REAPER's first docker)"
        or "Dock the inspector (in REAPER's first docker; set that docker to the left for Bitwig's place)")
    end
    r.ImGui_SetCursorScreenPos(ctx, x + w - 19, y + 2)
    if r.ImGui_InvisibleButton(ctx, "##close", 16, 16) then want_close = true end
    hov = r.ImGui_IsItemHovered(ctx)
    ic = hov and C.text or C.dim
    r.ImGui_DrawList_AddLine(dl, x + w - 15, y + 6, x + w - 8, y + 13, ic, 1.4)
    r.ImGui_DrawList_AddLine(dl, x + w - 8, y + 6, x + w - 15, y + 13, ic, 1.4)
    if hov then r.ImGui_SetTooltip(ctx, "Close the " .. U.WHAT) end
    r.ImGui_SetCursorScreenPos(ctx, x, y)
  end
  r.ImGui_Dummy(ctx, w, 22)
end

-- a thin line between groups
local function sep()
  r.ImGui_Dummy(ctx, 0, 2)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x - 10, y, x + w + 10, y + 2, C.line)
  r.ImGui_Dummy(ctx, 0, 4)
end


-- one row: the label right-aligned in the left column, then draw(width) in the right one
local function row(text, draw)
  local cw = col_w()
  local x0 = r.ImGui_GetCursorPosX(ctx)
  if U.studio then                             -- (as Studio Pro: the label at the left)
    local sx, sy = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_DrawList_AddTextEx(r.ImGui_GetWindowDrawList(ctx), font, 12, sx + 3, sy + (ROW_H - r.ImGui_GetTextLineHeight(ctx)) / 2, C.label, U.fit(text, cw - 8))
    r.ImGui_SetCursorPosX(ctx, x0 + cw)
    draw((r.ImGui_GetContentRegionAvail(ctx)))
    return
  end
  r.ImGui_PushFont(ctx, font_bold, 12)
  local tw = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_SetCursorPosX(ctx, x0 + cw - 6 - tw)
  r.ImGui_AlignTextToFramePadding(ctx)
  text_col(C.label, text)
  r.ImGui_PopFont(ctx)
  r.ImGui_SameLine(ctx)
  r.ImGui_SetCursorPosX(ctx, x0 + cw)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  draw(w)
end

-- the mouse wheel on a value or a list (Alain). A value only takes the wheel when the wheel was
-- still for a moment before (WHEEL_REST s), so a value that slides under the mouse while you
-- scroll a list does not change. While the mouse rests on a value, the list it is in does not
-- scroll (U.whold, used by that list's flags the next frame). Returns whole notches (+ up).
U.WHEEL_REST = 0.35
function U.wheel()
  if not r.ImGui_IsItemHovered(ctx) then return 0 end
  if r.time_precise() - (U.wscroll or 0) < U.WHEEL_REST then return 0 end
  U.whold_now = true
  local wh, whh = r.ImGui_GetMouseWheel(ctx)
  -- (Shift + wheel can come in as the sideways wheel: macOS)
  if (not wh or wh == 0) and whh and whh ~= 0 and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0 then wh = whh end
  if not wh or wh == 0 then return 0 end
  U.wclaim = true
  -- (a trackpad's small steps add up; what is left over goes when the direction turns or
  -- the wheel has rested, so the next notch always counts)
  if (U.wacc or 0) * wh < 0 or r.time_precise() - (U.wlast or 0) > 0.3 then U.wacc = 0 end
  U.wlast = r.time_precise()
  U.wacc = (U.wacc or 0) + wh
  local n = U.wacc >= 0 and math.floor(U.wacc) or -math.floor(-U.wacc)
  U.wacc = U.wacc - n
  return n
end
-- once a frame, at its end: a wheel no value took was scrolling
function U.wheel_frame()
  local wh = r.ImGui_GetMouseWheel(ctx)
  if wh and wh ~= 0 and not U.wclaim then U.wscroll = r.time_precise(); U.wacc = 0 end
  U.wclaim = nil
  U.whold, U.whold_now = U.whold_now, nil
end

-- a value box: black, the value in orange on the right; for a value with a range a dark
-- fill up to it with a thin orange edge (from the middle when centred). Drag up / right to
-- raise it (Shift: fine), double-click to type a value, right-click for the default, the mouse
-- wheel steps it (opts.step, default 1 %; Ctrl or Shift: a tenth, unless opts.whole).
-- opts: default (t), centred, parse (typed text -> t or nil), plain (no fill), w, step, whole.
-- Returns the new t (0..1), moved, done.
local function vbox(id, t, text, opts)
  opts = opts or {}
  local w = opts.w or r.ImGui_GetContentRegionAvail(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local new, moved, done = t, false, false

  if edit.id == id then
    -- typing: an input field over the box until Enter or leaving it
    r.ImGui_SetNextItemWidth(ctx, w)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.value)
    if edit.first then r.ImGui_SetKeyboardFocusHere(ctx) end
    local enter, s = r.ImGui_InputText(ctx, "##ed" .. id, edit.buf, r.ImGui_InputTextFlags_EnterReturnsTrue())
    edit.buf = s
    local left = not edit.first and not r.ImGui_IsItemActive(ctx)
    edit.first = false
    r.ImGui_PopStyleColor(ctx, 2)
    if enter or left then
      local v = opts.parse and opts.parse(s)
      if v then new, moved, done = math.max(0, math.min(1, v)), true, true end
      edit.id = nil
    end
    return new, moved, done
  end

  r.ImGui_InvisibleButton(ctx, "##" .. id, w, ROW_H)
  if r.ImGui_IsItemActive(ctx) then
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    local d = dx - dy
    if d ~= 0 then
      local fine = (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0
      new = math.max(0, math.min(1, t + d / 200 * (fine and 0.1 or 1)))
      moved = new ~= t
    end
  end
  local wn = U.wheel()
  if wn ~= 0 and not r.ImGui_IsItemActive(ctx) then
    local km = r.ImGui_GetKeyMods(ctx)
    local fine = (km & (r.ImGui_Mod_Shift() | r.ImGui_Mod_Ctrl())) ~= 0 and not opts.whole   -- a tenth
    local step = (opts.step or 0.01) * (fine and 0.1 or 1)
    new = math.max(0, math.min(1, t + wn * step))
    if new ~= t then moved, done = true, true end
  end
  if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) and opts.parse then
    edit = { id = id, buf = (text:gsub("[^%d%.%-%+]", "")), first = true }
  end
  if r.ImGui_IsItemClicked(ctx, 1) and opts.default then new, moved, done = opts.default, true, true end
  if r.ImGui_IsItemDeactivated(ctx) then done = true end

  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.field, 2)
  if U.studio then U.frame_box(dl, x, y, w) end
  if not opts.plain and not U.studio then
    -- as Bitwig: no fill, a short orange tick at the left marks a value you can drag
    r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 4, x + 5, y + ROW_H - 4, C.accent)
  end
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_PushClipRect(dl, x + 2, y, x + w - 2, y + ROW_H, true)
  r.ImGui_DrawList_AddText(dl, U.studio and math.max(x + 4, math.floor(x + (w - tw) / 2)) or math.max(x + 4, x + w - 6 - tw), y + (ROW_H - th) / 2, C.value, text)
  r.ImGui_DrawList_PopClipRect(dl)
  return new, moved, done
end

-- a read-only value box (white text): signature, position, sample rate, ...
local function tbox(text, col)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_Dummy(ctx, w, ROW_H)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.field, 2)
  if U.studio then U.frame_box(dl, x, y, w) end
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_PushClipRect(dl, x + 2, y, x + w - 2, y + ROW_H, true)
  r.ImGui_DrawList_AddText(dl, U.studio and math.max(x + 4, math.floor(x + (w - tw) / 2)) or math.max(x + 4, x + w - 6 - tw), y + (ROW_H - th) / 2, col or C.value, text)
  r.ImGui_DrawList_PopClipRect(dl)
end

-- Studio Pro's boxes, for that view (U.studio, the colours: TK_Theme_Bit_Studio_Inspector.lua): the outline of a
-- value box, a box that opens a menu and a tick box. The last two are asked as a key
function U.frame_box(dl, x, y, w)
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + ROW_H, r.ImGui_IsItemHovered(ctx) and U.studio.over or U.studio.line, 2, 0, 1)
end
function U.drop(id, text, _, w)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, "##k" .. id, w, ROW_H)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.field, 2)
  U.frame_box(dl, x, y, w)
  U.drop_text(dl, x, y, w, text)
  return hit
end
function U.drop_text(dl, x, y, w, text)
  text = U.fit(text, w - 24)
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_AddText(dl, math.floor(x + 5 + math.max(0, w - 21 - tw) / 2), y + (ROW_H - th) / 2, C.value, text)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 13, y + 7, x + w - 5, y + 7, x + w - 9, y + 11.5, C.label)
end
function U.tick(id, _, on)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, "##k" .. id, ROW_H, ROW_H)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + ROW_H, y + ROW_H, C.field, 2)
  U.frame_box(dl, x, y, ROW_H)
  if on then
    r.ImGui_DrawList_AddLine(dl, x + 4.5, y + 9.5, x + 7.5, y + 12.5, C.text, 2)
    r.ImGui_DrawList_AddLine(dl, x + 7.5, y + 12.5, x + 13.5, y + 5, C.text, 2)
  end
  return hit
end

-- a key as Bitwig draws them (and Bit's transport keys): a dark edge, a face running
-- lighter to darker from the top, orange when on. Returns true when clicked.
local function key(id, text, on, w, h, on_col)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, "##k" .. id, w, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local top, bot = C.key_top, C.key_bot
  if on then top, bot = on_col or C.on_top, on_col or C.on_bot end
  if hov and not on then top, bot = C.seg_hi, 0x333333FF end
  if act then top, bot = bot, top end
  if U.studio then bot = top end               -- (flat)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, U.studio and U.studio.line or C.key_edge, U.studio and 2 or 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x + w - 1, y + h - 1, top, top, bot, bot)
  local ink = on and 0x141414FF or C.text      -- as Bitwig: dark on an orange (on) key
  if type(text) == "function" then
    text(dl, x + w / 2, y + h / 2, ink)          -- a drawn icon, centred
  else
    local tw, th = r.ImGui_CalcTextSize(ctx, text)
    r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + (h - th) / 2, ink, text)
  end
  return hit
end

-- Bitwig's loop icon: a lying loop with an arrowhead at its top left
local function loop_icon(dl, cx, cy, col)
  r.ImGui_DrawList_AddRect(dl, cx - 6.5, cy - 3.5, cx + 6.5, cy + 3.5, col, 3.5, 0, 1.5)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - 4.8, cy - 3.5, cx - 1.6, cy - 6.2, cx - 1.6, cy - 0.8, col)
end

-- an on / off key across the value column (Bitwig's Looping / Muted / Shuffle keys)
local function tkey(id, text, on, on_col)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  return key(id, text, on, w, ROW_H, on_col)
end

-- joined keys, the active one orange; returns the index clicked
local function segmented(id, labels, current, width)
  local picked
  local avail = width or r.ImGui_GetContentRegionAvail(ctx)
  local each = (avail - (#labels - 1)) / #labels
  for i, l in ipairs(labels) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 1) end
    if key(id .. i, l, current == i, each, ROW_H) then picked = i end
  end
  return picked
end

-- keys side by side across the panel (mute, solo, ...): each its own state
local function toggles(id, list)
  local avail = r.ImGui_GetContentRegionAvail(ctx)
  local each = (avail - (#list - 1) * 2) / #list
  local clicked
  for i, t in ipairs(list) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 2) end
    if key(id .. i, t.label, t.on, each, ROW_H + 2, t.col) then clicked = i end
  end
  return clicked
end

-- a plain action key across the panel
local function button(id, text, w)
  w = w or r.ImGui_GetContentRegionAvail(ctx)
  return key(id, text, false, w, ROW_H)
end

-- a value box moved in steps (time, length, key): drag up / right adds a step every
-- step_px pixels, double-click types, right-click resets. Plain boxes (no tick) as
-- Bitwig's for musical time. Returns steps, typed text (or nil), reset, done.
local drag_acc = {}
local function dragbox(id, text, opts)
  opts = opts or {}
  local w = opts.w or r.ImGui_GetContentRegionAvail(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  if edit.id == id then
    r.ImGui_SetNextItemWidth(ctx, w)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.value)
    if edit.first then r.ImGui_SetKeyboardFocusHere(ctx) end
    local enter, s = r.ImGui_InputText(ctx, "##ed" .. id, edit.buf, r.ImGui_InputTextFlags_EnterReturnsTrue())
    edit.buf = s
    local left = not edit.first and not r.ImGui_IsItemActive(ctx)
    edit.first = false
    r.ImGui_PopStyleColor(ctx, 2)
    if enter or left then
      edit.id = nil
      return 0, s, false, true
    end
    return 0, nil, false, false
  end
  r.ImGui_InvisibleButton(ctx, "##" .. id, w, ROW_H)
  local steps, reset, done = 0, false, false
  if r.ImGui_IsItemActive(ctx) then
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    local acc = (drag_acc[id] or 0) + dx - dy
    local step = opts.step_px or 6
    steps = acc >= 0 and math.floor(acc / step) or -math.floor(-acc / step)
    drag_acc[id] = acc - steps * step
  else
    drag_acc[id] = 0
  end
  if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    edit = { id = id, buf = opts.edit_text or text, first = true }
  end
  if r.ImGui_IsItemClicked(ctx, 1) and opts.can_reset then reset, done = true, true end
  if r.ImGui_IsItemDeactivated(ctx) then done = true end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW_H, C.field, 2)
  if U.studio then U.frame_box(dl, x, y, w) end
  if opts.tick then r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 4, x + 5, y + ROW_H - 4, C.accent) end
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_PushClipRect(dl, x + 2, y, x + w - 2, y + ROW_H, true)
  r.ImGui_DrawList_AddText(dl, U.studio and math.max(x + 4, math.floor(x + (w - tw) / 2)) or math.max(x + 4, x + w - 6 - tw), y + (ROW_H - th) / 2, opts.col or C.value, text)
  r.ImGui_DrawList_PopClipRect(dl)
  return steps, nil, reset, done
end

-- a drop-down in a black box with a grey arrow, as Bitwig's (fill() lists the choices);
-- onwheel(d), if given, takes the mouse wheel: d = 1 the next choice (wheel down), -1 the one before
local function combo_box(id, preview, w, fill, onwheel)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_SetNextItemWidth(ctx, w)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), 0x141414FF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.value)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, U.studio and (ROW_H - r.ImGui_GetTextLineHeight(ctx)) / 2 or 2)
  local open = r.ImGui_BeginCombo(ctx, "##" .. id, U.studio and "" or preview, r.ImGui_ComboFlags_NoArrowButton())
  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx, 3)
  if onwheel and not open then
    local wn = U.wheel()
    if wn ~= 0 then onwheel(wn > 0 and -1 or 1) end
  end
  if U.studio then
    if not open then U.frame_box(dl, x, y, w) end
    U.drop_text(dl, x, y, w, preview)
  else r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 12, y + 7, x + w - 5, y + 7, x + w - 8.5, y + 11, 0x9A9A9AFF) end
  if open then
    fill()
    r.ImGui_EndCombo(ctx)
  end
end

-- a block: Bitwig's sections stand as panels on the darker ground (sized to their contents)
local function block(id, draw)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), C.bg)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 5)
  local flags = r.ImGui_ChildFlags_AutoResizeY() | r.ImGui_ChildFlags_AlwaysUseWindowPadding()
  local vis = r.ImGui_BeginChild(ctx, id, 0, 0, flags)
  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx)
  if vis then
    draw()
    r.ImGui_EndChild(ctx)
  end
end

---------------------------------------------------------------- the user's layout
-- the parts each context can hide, in the order they are drawn
U.PARTS = {
  track = { { "colour", "Name and colour" }, { "mix", "Volume, pan and keys" }, { "io", "Input and output" },
            { "key", "Key (Bit Key)" }, { "groove", "Groove" }, { "sends", "Sends" }, { "comment", "Comment" }, { "devices", "Devices" } },
  audio = { { "colour", "Name and colour" }, { "signature", "Signature" }, { "time", "Position and length" },
            { "loop", "Looping" }, { "fades", "Fades" }, { "state", "Muted and locked" },
            { "fx", "Item FX" }, { "event", "Audio event" } },
  midi  = { { "colour", "Name and colour" }, { "signature", "Signature" }, { "time", "Position and length" },
            { "loop", "Looping" }, { "fades", "Fades" }, { "state", "Muted, locked, editor" },
            { "fx", "Item FX" }, { "notes", "Notes" }, { "ops", "Operators" }, { "expr", "Expressions" } },
  env   = { { "value", "Name and value" }, { "settings", "Lane settings" }, { "ai", "Automation items" },
            { "points", "Points" } },
  range = {},              -- its header is where the menu opens: always shown
}
U.NAMES = { track = "tracks", audio = "audio clips", midi = "MIDI clips", env = "automation lanes", range = "the time range" }
U.MIDI_SECTION = 32060
U.EXT = "TK Theme Bit"

function U.on(part)
  if U.only and not U.only[part] then return false end       -- (the Studio view: these parts now)
  return not U.hidden[U.ctx_key .. "." .. part]
end

-- the device menu (right-click a device in DEVICES): Bitwig's, as the Devices panel's. Active,
-- Rename, Offline and the window are done here; what needs the Devices panel (its modulators,
-- links, clipboard, views) is asked of it (ExtState insp_cmd) and is greyed out while it is closed.
U.MENU_W = 236
function U.dev_send(k, m)
  r.SetExtState("TK Bit Devices", "insp_cmd", k .. "|" .. r.GetTrackGUID(m.tr) .. "|" .. m.g, false)
end
function U.mi_icon(dl, kind, cx, cy, col, bg)
  if kind == "cut" then
    r.ImGui_DrawList_AddCircle(dl, cx - 3.5, cy + 4, 2.2, col, 10, 1.4)
    r.ImGui_DrawList_AddCircle(dl, cx + 3.5, cy + 4, 2.2, col, 10, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx - 2.2, cy + 2.2, cx + 3, cy - 6, col, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx + 2.2, cy + 2.2, cx - 3, cy - 6, col, 1.4)
  elseif kind == "copy" then
    r.ImGui_DrawList_AddRect(dl, cx - 2, cy - 6, cx + 5, cy + 2, col, 1, 0, 1.3)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 3, cx + 2, cy + 5, col, 1)
  elseif kind == "paste" then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 4, cx + 5, cy + 6, col, 1)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 2.5, cy - 6, cx + 2.5, cy - 2, bg, 1)
    r.ImGui_DrawList_AddRect(dl, cx - 2.5, cy - 6, cx + 2.5, cy - 2, col, 1, 0, 1.2)
  elseif kind == "dupl" then
    r.ImGui_DrawList_AddRect(dl, cx - 2, cy - 6, cx + 5, cy + 1, col, 1, 0, 1.3)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 3, cx + 3, cy + 5, col, 1)
    r.ImGui_DrawList_AddLine(dl, cx - 3.5, cy + 1, cx + 1.5, cy + 1, bg, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx - 1, cy - 1.5, cx - 1, cy + 3.5, bg, 1.4)
  elseif kind == "delete" then
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 6, col, 16)
    r.ImGui_DrawList_AddLine(dl, cx - 2.8, cy - 2.8, cx + 2.8, cy + 2.8, bg, 1.6)
    r.ImGui_DrawList_AddLine(dl, cx + 2.8, cy - 2.8, cx - 2.8, cy + 2.8, bg, 1.6)
  elseif kind == "group" then
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 3.5, cy - 2.5, cx - 0.5, cy + 2.5, col)
    r.ImGui_DrawList_AddRectFilled(dl, cx + 0.5, cy - 2.5, cx + 3.5, cy + 2.5, col)
  elseif kind == "window" then
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy - 5, cx + 6, cy - 2, col)
  elseif kind == "rename" then
    r.ImGui_DrawList_AddLine(dl, cx - 5, cy + 5, cx + 4, cy - 4, col, 2)
    r.ImGui_DrawList_AddLine(dl, cx - 6, cy + 6, cx - 4, cy + 6, col, 1.4)
  end
end
-- the Devices panel's views of this track's devices: { [guid] = "MRO" } and whether it has a clip
function U.dev_view(tr)
  local alive = (r.time_precise() - (tonumber(r.GetExtState("TK Bit Devices", "alive")) or -9)) < 1.5
  local v = r.GetExtState("TK Bit Devices", "dev_view")
  local tg, rest = v:match("^([^;]*);?(.*)$")
  local out = {}
  if alive and tg == r.GetTrackGUID(tr) then
    for g, f in rest:gmatch("([^;=]+)=([^;]*)") do out[g] = f end
  end
  -- (the shared clipboard: stamp|track|device|cut, see H.clip_sync in the Devices panel)
  local ctg = r.GetExtState("TK Bit Devices", "clip"):match("^[^|]*|([^|]*)|")
  return alive and tg == r.GetTrackGUID(tr), out, ctg ~= nil and ctg ~= ""
end
-- Cut / Copy / Paste / Duplicate / Delete / Group / Save: the Devices panel's own code, loaded as a
-- library (TKBIT_LIB), so its modulators and links go along - with the panel closed too. Loaded
-- at the first use; run at the start of the next frame (not in the middle of the list).
U.LIB_FILE = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Devices_Panel.lua"
function U.devlib()
  if U.lib == nil then
    TKBIT_LIB = true
    local ok, L = pcall(dofile, U.LIB_FILE)
    TKBIT_LIB = nil
    U.lib = ok and type(L) == "table" and L or false
    if not U.lib then U.dev_msg, U.dev_msg_t = "Device menu: " .. tostring(L), r.time_precise() end
  end
  return U.lib or nil
end
function U.dev_do(k, m) U.dev_q = { k = k, m = m } end
function U.dev_run()
  local q = U.dev_q
  if not q then return end
  U.dev_q = nil
  local tr, g, k = q.m.tr, q.m.g, q.k
  if not r.ValidatePtr(tr, "MediaTrack*") then return end
  local L = U.devlib()
  if not L then return end
  local M, S, H = L.M, L.S, L.H
  local said = #S.log
  local ok, err = pcall(function()
    H.clip_sync()
    L.F.scan(tr, true)
    if k == "group" then M.group(tr, g)
    elseif k == "chsave" then M.dev_save(tr, g)
    elseif k == "cut" then S.clip = { tr = tr, g = g, cut = true }
    elseif k == "copy" then S.clip = { tr = tr, g = g, cut = false }
    elseif k == "paste" then if S.clip then M.paste(tr, S.clip, M.after(tr, g)) end
    elseif k == "dupl" then M.paste(tr, { tr = tr, g = g, cut = false }, M.after(tr, g))
    elseif k == "delete" then M.delete_fx(tr, g)
    end
    H.run_later()
    H.clip_sync()
  end)
  if not ok then U.dev_msg, U.dev_msg_t = "Device menu: " .. tostring(err), r.time_precise()
  elseif #S.log > said then U.dev_msg, U.dev_msg_t = S.log[#S.log], r.time_precise() end
end
function U.devmenu()
  local m = U.devm
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), 0x262626FF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), 0x3C3C3CFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Separator(), 0x3A3A3AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x3A3A3AFF)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 6, 3)
  if r.ImGui_BeginPopup(ctx, "##idevmenu") then
    local tr, i = m and m.tr, nil
    if m and r.ValidatePtr(tr, "MediaTrack*") then
      for k = 0, r.TrackFX_GetCount(tr) - 1 do if r.TrackFX_GetFXGUID(tr, k) == m.g then i = k end end
    end
    if not i then r.ImGui_CloseCurrentPopup(ctx)
    else
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local W = U.MENU_W
      local panel, view, clip = U.dev_view(tr)
      local vf = view[m.g] or ""
      local why = "Needs the Devices panel (open it, with this track selected)"
      local function item(id, text, check, icon, short, enabled, tip)
        local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
        if enabled == false then r.ImGui_BeginDisabled(ctx) end
        local hit = r.ImGui_Selectable(ctx, "##" .. id, false, id == "rename" and (r.ImGui_SelectableFlags_NoAutoClosePopups or r.ImGui_SelectableFlags_DontClosePopups)() or 0, W, 20)
        if enabled == false then r.ImGui_EndDisabled(ctx) end
        local col = enabled == false and 0x5A5A5AFF or C.text
        if check then
          r.ImGui_DrawList_AddLine(pdl, x0 + 5, y0 + 10, x0 + 8.5, y0 + 14, col, 2)
          r.ImGui_DrawList_AddLine(pdl, x0 + 8.5, y0 + 14, x0 + 15, y0 + 5, col, 2)
        elseif icon then
          U.mi_icon(pdl, icon, x0 + 10, y0 + 10, enabled == false and 0x5A5A5AFF or C.label, 0x262626FF)
        end
        r.ImGui_DrawList_AddTextEx(pdl, font_bold, 13, x0 + 24, y0 + 3, col, text)
        if short then
          local tw = r.ImGui_CalcTextSize(ctx, short)
          r.ImGui_DrawList_AddText(pdl, x0 + W - tw - 4, y0 + 3, C.dim, short)
        end
        local t2 = enabled == false and why or tip
        if t2 and r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then r.ImGui_SetTooltip(ctx, t2) end
        return hit and enabled ~= false
      end
      r.ImGui_PushFont(ctx, font_bold, 11)
      text_col(C.accent, m.name:upper())
      r.ImGui_PopFont(ctx)
      local on = r.TrackFX_GetEnabled(tr, i)
      if item("active", "Active", on) then r.TrackFX_SetEnabled(tr, i, not on); undo("device active") end
      local off = r.TrackFX_GetOffline(tr, i)
      if item("offline", "Offline", off, nil, nil, nil, "Offline: the device is unloaded and uses no CPU") then
        r.TrackFX_SetOffline(tr, i, not off); undo("device offline")
      end
      r.ImGui_Separator(ctx)
      if item("group", "Group into Chain", false, "group", "Ctrl+G") then U.dev_do("group", m) end
      if item("rename", "Rename...", false, "rename") then m.ren, m.buf, m.first = true, m.name, true end
      if item("replace", "Replace...", false, nil, nil, panel) then U.dev_send("replace", m) end
      if item("asmod", "Use as modulator", false, nil, nil, panel,
        "This plug-in becomes a modulator (with the track's own): pick which of its\nparameters are outputs, then route them. Its Wet goes to 0.") then U.dev_send("asmod", m) end
      if item("chsave", "Save as FX chain...", false, nil, nil, nil,
        "This device with its modulators as an FX chain (FXChains folder)") then U.dev_do("chsave", m) end
      if m.ren then
        if m.first then r.ImGui_SetKeyboardFocusHere(ctx); m.first = false end
        r.ImGui_SetNextItemWidth(ctx, W)
        local _, buf = r.ImGui_InputText(ctx, "##idevren", m.buf)
        m.buf = buf
        if r.ImGui_IsItemFocused(ctx) and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false)) then
          r.TrackFX_SetNamedConfigParm(tr, i, "renamed_name", m.buf)
          undo("rename device")
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      r.ImGui_Separator(ctx)
      -- CUT COPY PASTE DUPL. DELETE (the Devices panel's code and clipboard: modulation goes along)
      local bw, bh = (W - 4 * 4) / 5, 38
      local acts = { { "cut", "CUT" }, { "copy", "COPY" }, { "paste", "PASTE" }, { "dupl", "DUPL." }, { "delete", "DELETE" } }
      for n2, a in ipairs(acts) do
        if n2 > 1 then r.ImGui_SameLine(ctx, 0, 4) end
        local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
        local en = a[1] ~= "paste" or clip
        local hit = r.ImGui_InvisibleButton(ctx, "##imi" .. a[1], bw, bh)
        local hov = r.ImGui_IsItemHovered(ctx) and en
        if hov then r.ImGui_DrawList_AddRectFilled(pdl, x0, y0, x0 + bw, y0 + bh, 0x3C3C3CFF, 3) end
        local col = en and (hov and C.text or C.label) or 0x555555FF
        U.mi_icon(pdl, a[1], x0 + bw / 2, y0 + 12, col, hov and 0x3C3C3CFF or 0x262626FF)
        r.ImGui_PushFont(ctx, font_bold, 9)
        local tw = r.ImGui_CalcTextSize(ctx, a[2])
        r.ImGui_PopFont(ctx)
        r.ImGui_DrawList_AddTextEx(pdl, font_bold, 9, x0 + (bw - tw) / 2, y0 + 25, col, a[2])
        if hit and en then U.dev_do(a[1], m); r.ImGui_CloseCurrentPopup(ctx) end
      end
      r.ImGui_Separator(ctx)
      if item("main", "Show Main Panel", vf:find("M", 1, true) ~= nil, nil, nil, panel) then U.dev_send("main", m) end
      if item("remote", "Show Remote Controls", vf:find("R", 1, true) ~= nil, nil, nil, panel) then U.dev_send("remote", m) end
      if item("mods", "Show Modulators", vf:find("O", 1, true) ~= nil, nil, nil, panel) then U.dev_send("mods", m) end
      r.ImGui_Separator(ctx)
      local wopen = r.TrackFX_GetOpen(tr, i)
      if item("window", wopen and "Close Plug-in Window" or "Open Plug-in Window", false, "window") then
        r.TrackFX_Show(tr, i, wopen and 2 or 3)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_PopStyleVar(ctx, 2)
  r.ImGui_PopStyleColor(ctx, 4)
end
-- start a part of the main block: false when hidden; a line above it when something came first
function U.part(part)
  if not U.on(part) then return false end
  if U.any then sep() end
  U.any = true
  return true
end

function U.load()
  for k in (r.GetExtState(U.EXT, "insp_hidden") or ""):gmatch("[^,]+") do U.hidden[k] = true end
  for key_ in pairs(U.PARTS) do
    local list = {}
    for e in (r.GetExtState(U.EXT, "insp_actions_" .. key_) or ""):gmatch("[^\t]+") do
      local sec, cmd, name = e:match("^(%d+)|([^|]+)|(.*)$")
      if sec then list[#list + 1] = { sec = tonumber(sec), cmd = cmd, name = name } end
    end
    U.actions[key_] = list
  end
  U.lay = {}
  for k, v in (r.GetExtState(U.EXT, "insp_layout") or ""):gmatch("(%w+)=(%w+)") do U.lay[k] = v end
end
function U.save_layout()
  local out = {}
  for k, v in pairs(U.lay) do out[#out + 1] = k .. "=" .. v end
  table.sort(out)
  r.SetExtState(U.EXT, "insp_layout", table.concat(out, ","), true)
end
function U.save_hidden()
  local out = {}
  for k, v in pairs(U.hidden) do if v then out[#out + 1] = k end end
  table.sort(out)
  r.SetExtState(U.EXT, "insp_hidden", table.concat(out, ","), true)
end
function U.save_actions(key_)
  local out = {}
  for _, a in ipairs(U.actions[key_]) do
    out[#out + 1] = a.sec .. "|" .. a.cmd .. "|" .. a.name:gsub("[|\t]", " ")
  end
  r.SetExtState(U.EXT, "insp_actions_" .. key_, table.concat(out, "\t"), true)
end

-- the command number now (a script's or SWS's number changes between sessions: its name is kept)
function U.id(a)
  if a.cmd:sub(1, 1) == "_" then return r.NamedCommandLookup(a.cmd) end
  return tonumber(a.cmd) or 0
end
function U.action_name(id, sec)
  local s
  if r.CF_GetCommandText then s = r.CF_GetCommandText(sec, id) end
  if (not s or s == "") and r.kbd_getTextFromCmd and r.SectionFromUniqueID then
    local ok, t = pcall(r.kbd_getTextFromCmd, id, r.SectionFromUniqueID(sec))
    if ok then s = t end
  end
  if not s or s == "" then return "Action " .. id end
  return (s:gsub("^Script: ", ""):gsub("%.lua$", ""):gsub("%.eel$", ""):gsub("%.py$", ""))
end
function U.add(key_, id, sec)
  local named = r.ReverseNamedCommandLookup(id)
  local cmd = named and named ~= "" and ("_" .. named:gsub("^_", "")) or tostring(id)
  local list = U.actions[key_]
  list[#list + 1] = { sec = sec, cmd = cmd, name = U.action_name(id, sec) }
  U.save_actions(key_)
end

-- Pick an action in REAPER's Action List (its picking mode): polled every frame
function U.pick_start(sec)
  if U.pick then r.PromptForAction(-1, 0, U.pick.sec) end
  U.pick = { key = U.ctx_key, sec = sec }
  r.PromptForAction(1, 0, sec)
end
function U.pick_poll()
  if not U.pick then return end
  local id = r.PromptForAction(0, 0, U.pick.sec)
  if id == 0 then return end
  if id > 0 then U.add(U.pick.key, id, U.pick.sec) end
  r.PromptForAction(-1, 0, U.pick.sec)
  U.pick = nil
end

-- which MIDI editor opens: REAPER's, or the one chosen in the settings
do                                       -- a launcher clip's length; without the file: as any item
  local ok, m = pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Clip_Length.lua")
  U.LEN = ok and m or nil
end
U.MED = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Midi.lua")

function U.run(a)
  local id = U.id(a)
  if id == 0 then return end
  if a.sec == U.MIDI_SECTION then
    -- a MIDI editor action needs an editor: the selected clip's is opened when none is
    local ed = r.MIDIEditor_GetActive()
    if not ed then
      r.Main_OnCommand(40153, 0)        -- Item: open in built-in MIDI editor
      ed = r.MIDIEditor_GetActive()
    end
    if ed then r.MIDIEditor_OnCommand(ed, id) end
  else
    r.Main_OnCommand(id, 0)
  end
end

-- a name that fits w pixels, cut with "..."
function U.fit(s, w)
  if r.ImGui_CalcTextSize(ctx, s) <= w then return s end
  while #s > 1 and r.ImGui_CalcTextSize(ctx, s .. "...") > w do
    s = s:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")   -- one whole UTF-8 character
  end
  return s .. "..."
end

-- the ACTIONS block: one key per action, orange while its toggle is on; right-click edits it.
-- Layout per context (Vagelis): list = a key across the panel each; compact = keys as wide
-- as their names, wrapping; grid = equal columns (about 90 px each, at least 2). Compact and
-- grid drop REAPER's "Track: " style prefix; the full name stays in the tooltip.
U.LAYOUTS = { { "list", "List" }, { "compact", "Compact" }, { "grid", "Grid" } }
function U.layout(key_) return U.lay[key_] or "list" end
function U.draw_actions()
  local key_ = U.ctx_key
  local list = U.actions[key_]
  local picking = U.pick and U.pick.key == key_
  local lay = U.layout(key_)
  head("ACTIONS")
  local avail = r.ImGui_GetContentRegionAvail(ctx)
  local cols = math.max(2, math.floor((avail + 3) / 93))
  local cell = math.max(1, math.floor((avail - (cols - 1) * 3) / cols))
  local used = 0                               -- compact: width taken on this line
  for i, a in ipairs(list) do
    local id = U.id(a)
    local on = id ~= 0 and r.GetToggleCommandStateEx(a.sec, id) == 1
    local text = id == 0 and (a.name .. " (missing)") or a.name
    if lay ~= "list" then
      local short = text:match("^[^:]-:%s+(.+)$")
      if short and #text - #short <= 24 then text = short end
    end
    local w = avail
    if lay == "grid" then
      w = cell
      if (i - 1) % cols > 0 then r.ImGui_SameLine(ctx, 0, 3) end
    elseif lay == "compact" then
      w = math.max(1, math.min(avail, math.floor(r.ImGui_CalcTextSize(ctx, text)) + 12))
      if used > 0 and used + 3 + w <= avail then
        r.ImGui_SameLine(ctx, 0, 3)
        used = used + 3 + w
      else
        used = w
      end
    end
    if key("ua" .. i, U.fit(text, w - 8), on, w, ROW_H) then U.run(a) end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, a.name .. (a.sec == U.MIDI_SECTION and "\nMIDI editor action" or "")
        .. "\nRight-click: rename, move or remove")
    end
    if r.ImGui_IsItemClicked(ctx, 1) then U.want_edit = { key = key_, i = i, buf = a.name } end
    if lay == "list" then r.ImGui_Dummy(ctx, 0, 0) end
  end
  if lay ~= "list" and #list > 0 then r.ImGui_Dummy(ctx, 0, 0) end
  if picking then
    label("Pick an action in the Action List,")
    label("then press Select.")
    if button("uacancel", "Cancel") then
      r.PromptForAction(-1, 0, U.pick.sec)
      U.pick = nil
    end
  end
end

-- the header's right-click menu (drawn at window level: the headers sit in child windows)
function U.menu()
  if U.want_menu then
    U.want_menu = nil
    r.ImGui_OpenPopup(ctx, "##uamenu")
  end
  if U.want_edit then
    U.edit = U.want_edit
    U.want_edit = nil
    r.ImGui_OpenPopup(ctx, "##uaedit")
  end
  local key_ = U.ctx_key
  if r.ImGui_BeginPopup(ctx, "##uamenu") then
    if #U.PARTS[key_] > 0 then text_col(C.dim, "Show for " .. U.NAMES[key_]) end
    for _, p in ipairs(U.PARTS[key_]) do
      local k = key_ .. "." .. p[1]
      if r.ImGui_MenuItem(ctx, p[2], nil, not U.hidden[k]) then
        U.hidden[k] = not U.hidden[k] or nil
        U.save_hidden()
      end
    end
    if #U.PARTS[key_] > 0 then r.ImGui_Separator(ctx) end
    text_col(C.dim, "Actions for " .. U.NAMES[key_])
    local can = r.PromptForAction ~= nil
    if r.ImGui_MenuItem(ctx, "Add action...", nil, false, can) then U.pick_start(0) end
    if key_ == "midi" and r.ImGui_MenuItem(ctx, "Add MIDI editor action...", nil, false, can) then
      U.pick_start(U.MIDI_SECTION)
    end
    if #U.actions[key_] > 0 then
      if r.ImGui_BeginMenu(ctx, "Layout") then
        for _, l in ipairs(U.LAYOUTS) do
          if r.ImGui_MenuItem(ctx, l[2], nil, U.layout(key_) == l[1]) then
            U.lay[key_] = l[1] ~= "list" and l[1] or nil
            U.save_layout()
          end
        end
        r.ImGui_EndMenu(ctx)
      end
      text_col(C.dim, "Right-click an action to edit it.")
    end
    if U.SI and not U.SI.on() and not U.OPS then
      r.ImGui_Separator(ctx)
      U.SI.layout_items()
    end
    r.ImGui_EndPopup(ctx)
  end
  if r.ImGui_BeginPopup(ctx, "##uaedit") then
    local e = U.edit
    local list = e and U.actions[e.key]
    local a = list and list[e.i]
    if not a then
      r.ImGui_CloseCurrentPopup(ctx)
    else
      r.ImGui_SetNextItemWidth(ctx, 200)
      local _, s = r.ImGui_InputText(ctx, "##uaname", e.buf)
      e.buf = s
      if r.ImGui_IsItemDeactivatedAfterEdit(ctx) and s ~= "" then
        a.name = s
        U.save_actions(e.key)
      end
      if r.ImGui_MenuItem(ctx, "Move up", nil, false, e.i > 1) then
        list[e.i], list[e.i - 1] = list[e.i - 1], list[e.i]
        e.i = e.i - 1
        U.save_actions(e.key)
      end
      if r.ImGui_MenuItem(ctx, "Move down", nil, false, e.i < #list) then
        list[e.i], list[e.i + 1] = list[e.i + 1], list[e.i]
        e.i = e.i + 1
        U.save_actions(e.key)
      end
      if r.ImGui_MenuItem(ctx, "Reset name") then
        local id = U.id(a)
        if id ~= 0 then a.name = U.action_name(id, a.sec); e.buf = a.name; U.save_actions(e.key) end
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Remove") then
        table.remove(list, e.i)
        U.save_actions(e.key)
        r.ImGui_CloseCurrentPopup(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end
U.load()

---------------------------------------------------------------- Bit Key
-- The project's key (TK_Theme_Bit_Key.lua, shared with TK Bit Devices): a box with the key that
-- opens a popup (root, scale, mode), and per track an On key: TK Bit Key in the track's input
-- FX, so what you play and record stays in the key.
do
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Key.lua"
  if r.file_exists(file) then
    local ok, k = pcall(dofile, file)
    if ok and type(k) == "table" then U.KEY = k end
  end
end
U.KEY_KEEP = r.ImGui_SelectableFlags_NoAutoClosePopups and r.ImGui_SelectableFlags_NoAutoClosePopups()
  or (r.ImGui_SelectableFlags_DontClosePopups and r.ImGui_SelectableFlags_DontClosePopups()) or 0
function U.key_set(root, si, mode)
  U.KEY.set(0, root, si, mode)
  r.MarkProjectDirty(0)
end
function U.key_row(tr, w)
  local K = U.KEY
  local root, si, mode = K.get(0)
  local off = si == K.CHROMATIC
  local lab = K.label(root, si)
  if not off and mode ~= "snap" then lab = lab .. (mode == "white" and ", white keys" or ", block") end
  local bw = math.max(1, w - (U.studio and 22 or 46))
  if (U.studio and U.drop or key)("bitkey", U.studio and lab or U.fit(lab, bw - 8), false, bw, ROW_H) then r.ImGui_OpenPopup(ctx, "##bitkey") end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The project's key, for every track with Key on. Click to change it.")
  end
  r.ImGui_SameLine(ctx, 0, U.studio and 4 or 2)
  local on = K.is_on(tr)
  if (U.studio and U.tick or key)("bitkeyon", on and "On" or "Off", on, 44, ROW_H) then
    if on then K.bypass(tr, true) else K.add(tr) end
    undo(on and "key off" or "key on")
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Keep this track's notes in the key: TK Bit Key in its input FX,\n"
      .. "so what you play and what you record are both in the key.")
  end
  if r.ImGui_BeginPopup(ctx, "##bitkey") then
    text_col(C.dim, "Project key")
    for i = 0, 11 do
      if i % 6 > 0 then r.ImGui_SameLine(ctx, 0, 1) end
      if key("kr" .. i, K.NOTES[i + 1], not off and root == i, 36, ROW_H) then
        U.key_set(i, off and 0 or si, mode)
      end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    for i, sc in ipairs(K.SCALES) do
      local name = i - 1 == K.CHROMATIC and "Off (chromatic)" or sc.name
      if r.ImGui_Selectable(ctx, name, si == i - 1, U.KEY_KEEP) then U.key_set(root, i - 1, mode) end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    local p = segmented("kmode", K.MODE_NAMES, K.mode_index(mode) + 1, 221)
    if p then U.key_set(root, si, K.MODES[p]) end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Snap: a wrong note moves to the nearest note of the key.\n"
        .. "White keys: the white keys play the key from its root; black keys are silent.\n"
        .. "Block: notes outside the key are not played.")
    end
    r.ImGui_EndPopup(ctx)
  end
end

---------------------------------------------------------------- Groove
-- The project's shuffle and accent (TK_Theme_Bit_Groove.lua, shared with the Groove popup): a box that
-- opens the controls, and per track an On key: TK Bit Groove, first in the track's FX.
do
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Groove.lua"
  if r.file_exists(file) then
    local ok, g = pcall(dofile, file)
    if ok and type(g) == "table" then U.GR = g end
  end
end
function U.groove_row(tr, w)
  local G = U.GR
  local bw = math.max(1, w - (U.studio and 22 or 46))
  if (U.studio and U.drop or key)("groove", U.studio and G.label(G.get(0)) or U.fit(G.label(G.get(0)), bw - 8), false, bw, ROW_H) then r.ImGui_OpenPopup(ctx, "##groove") end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The project's shuffle and accent, for every track with Groove on. Click to change it.")
  end
  r.ImGui_SameLine(ctx, 0, U.studio and 4 or 2)
  local on = G.is_on(tr)
  if (U.studio and U.tick or key)("grooveon", on and "On" or "Off", on, 44, ROW_H) then
    r.Undo_BeginBlock2(0)                          -- (adding the device makes a point of its own otherwise)
    if on then G.off(tr) else G.add(tr) end
    r.Undo_EndBlock2(0, on and "Inspector: groove off" or "Inspector: groove on", -1)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "This track's notes follow the project's groove:\nTK Bit Groove, first in the track's FX.")
  end
  if r.ImGui_BeginPopup(ctx, "##groove") then
    text_col(C.dim, "Project groove")
    G.controls({ ctx = ctx, w = 221, dim = C.dim, text = C.text, field = C.field, fill = 0x8A3A08FF,
      key = function(id, text, lit, kw) return key(id, text, lit, kw, ROW_H) end })
    r.ImGui_EndPopup(ctx)
  end
end

-- the colour block: a chip in the current colour with the name beside it, then the
-- palette. Returns the colour picked (0xRRGGBB, or false for none) or nil.
-- the chip's dark glyph for the kind of selection: a note (note clip), a little wave
-- (audio clip) or level bars (track), as Bitwig's clip-type glyph on its colour chip
local function kind_glyph(dl, kind, x, y, col)
  if kind == "midi" then
    r.ImGui_DrawList_AddCircleFilled(dl, x + 3.5, y + 11, 2.4, col)
    r.ImGui_DrawList_AddLine(dl, x + 5.6, y + 11, x + 5.6, y + 3.5, col, 1.4)
    r.ImGui_DrawList_AddLine(dl, x + 5.6, y + 3.8, x + 8.5, y + 5.6, col, 1.4)
  elseif kind == "audio" then
    for k, hgt in ipairs({ 3, 7, 10, 6, 3 }) do
      local cx = x + k * 1.8
      r.ImGui_DrawList_AddLine(dl, cx, y + 8 - hgt / 2, cx, y + 8 + hgt / 2, col, 1.2)
    end
  else
    for k, hgt in ipairs({ 5, 9, 7 }) do
      r.ImGui_DrawList_AddRectFilled(dl, x + k * 2.6, y + 13 - hgt, x + k * 2.6 + 1.6, y + 13, col)
    end
  end
end

-- current: the selection's own colour (nil when it has none); shown: what REAPER draws it
-- in (a clip without its own colour takes its track's); kind: "midi", "audio" or "track"
local function colour_block(id, current, name, apply_name, shown, kind)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local CW = 30
  r.ImGui_Dummy(ctx, CW, ROW_H)
  local fill = shown or current or 0x7F7F7F
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + CW, y + ROW_H, (fill << 8) | 0xFF, 3)
  -- as Bitwig's: a dark glyph for the kind, and a dark menu arrow
  local dark = 0x141414E6
  kind_glyph(dl, kind, x + 3, y + 1, dark)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + CW - 10, y + 8, x + CW - 4, y + 8, x + CW - 7, y + 12, dark)
  if apply_name then
    r.ImGui_SameLine(ctx, 0, 4)
    r.ImGui_SetNextItemWidth(ctx, w - CW - 4)
    local buf = edit_name[id] or name
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.label)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, 2)
    local _, s = r.ImGui_InputText(ctx, "##" .. id, buf)
    r.ImGui_PopStyleVar(ctx, 2)
    r.ImGui_PopStyleColor(ctx, 2)
    if r.ImGui_IsItemActive(ctx) then edit_name[id] = s end
    if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then
      apply_name(s)
      edit_name[id] = nil
    elseif not r.ImGui_IsItemActive(ctx) then
      edit_name[id] = nil
    end
  end
  r.ImGui_Dummy(ctx, 0, 1)
  local gap = 1
  local s = math.floor((w - 7 * gap) / 8)
  local picked
  -- rows as close as the columns: a 1 px seam both ways
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), gap, gap)
  for i, col in ipairs(PALETTE) do
    if (i - 1) % 8 ~= 0 then r.ImGui_SameLine(ctx, 0, gap) end
    local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##pal" .. id .. i, s, s * 0.8) then picked = col end
    local h = s * 0.8
    if col then
      local SK = r.TKBIT_SKIN                        -- (a swatch shows its real colour)
      if SK then SK.off = true end
      r.ImGui_DrawList_AddRectFilled(dl, cx, cy, cx + s, cy + h, (col << 8) | 0xFF)
      if SK then SK.off = false end
    else
      r.ImGui_DrawList_AddRectFilled(dl, cx, cy, cx + s, cy + h, C.field)
      r.ImGui_DrawList_AddLine(dl, cx + 2, cy + h - 2, cx + s - 2, cy + 2, C.dim, 1)
    end
    if (col and col == current) or (not col and current == nil) then
      r.ImGui_DrawList_AddRect(dl, cx, cy, cx + s, cy + h, 0xFFFFFFFF, 0, 0, 1.5)
    end
    if r.ImGui_IsItemHovered(ctx) and not col then r.ImGui_SetTooltip(ctx, "No colour") end
  end
  r.ImGui_PopStyleVar(ctx)
  return picked
end

local function native_rgb(c)
  if not c or c & 0x1000000 == 0 then return nil end
  local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
  return (R << 16) | (G << 8) | B
end

local function rgb_native(rgb)
  return r.ColorToNative((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255) | 0x1000000
end

---------------------------------------------------------------- track
local function input_name(v)
  if v < 0 then return "None" end
  if v & 4096 ~= 0 then
    local dev, chan = (v >> 5) & 63, v & 31
    local d = dev == 63 and "All MIDI" or (select(2, r.GetMIDIInputName(dev, "")) or ("MIDI " .. dev))
    return d .. (chan == 0 and "" or (" ch " .. chan))
  end
  local stereo = v & 1024 ~= 0
  local ch = v & 1023
  local a = r.GetInputChannelName(ch) or ("In " .. (ch + 1))
  if stereo then return a .. " / " .. (r.GetInputChannelName(ch + 1) or ("In " .. (ch + 2))) end
  return a
end

local function input_combo(tr, w)
  local cur = math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))
  combo_box("input", input_name(cur), w, function()
    local function item(v)
      if r.ImGui_Selectable(ctx, input_name(v) .. "##in" .. v, v == cur) then
        r.SetMediaTrackInfo_Value(tr, "I_RECINPUT", v)
        undo("track input")
      end
    end
    item(-1)
    item(4096 + (63 << 5))
    local n = r.GetNumAudioInputs()
    r.ImGui_Separator(ctx)
    for i = 0, n - 1 do item(i) end
    r.ImGui_Separator(ctx)
    for i = 0, n - 2, 2 do item(1024 + i) end
  end)
end

-- Save as FX chain: the track's whole chain as REAPER's own FX chain file (FXChains/<folder>/<name>.RfxChain).
-- The modulation goes with it: REAPER keeps the parameter links in the chain. The Bit browser is told,
-- so the chain is there without a Rescan
local chain_saved                             -- { text, at }: what the last save said, for a moment
local function chain_body(tr)
  local _, chunk = r.GetTrackStateChunk(tr, "", false)
  local inside, depth, out = false, 0, nil
  for line in (chunk or ""):gmatch("[^\r\n]+") do
    local t = line:match("^%s*(.-)%s*$")
    if not inside then
      if t == "<FXCHAIN" or t:match("^<FXCHAIN%s") then inside, depth, out = true, 1, {} end   -- (not FXCHAIN_REC)
    else
      if t:sub(1, 1) == "<" then depth = depth + 1 elseif t == ">" then depth = depth - 1 end
      if depth == 0 then break end
      out[#out + 1] = line
    end
  end
  if not out then return nil end
  for k, line in ipairs(out) do
    if line:match("^%s*BYPASS") then return table.concat(out, "\n", k) .. "\n" end
  end
end
-- the Bit data a chain file does not hold (in the track, by GUID), beside it as <name>.RfxChain.tkbit:
-- the same format the Devices panel writes and its browser reads back (see M.meta_collect there)
local function meta_enc(v) return (v:gsub("%%", "%%25"):gsub("\t", "%%09"):gsub("\r", "%%0D"):gsub("\n", "%%0A")) end
local function chain_meta(tr)
  local map, n = {}, r.TrackFX_GetCount(tr)
  local function cnt(a) local ok, v = r.TrackFX_GetNamedConfigParm(tr, a, "container_count"); return ok and tonumber(v) or nil end
  local function walk(a, path)
    for c = 0, (cnt(a) or 0) - 1 do
      local ok, v = r.TrackFX_GetNamedConfigParm(tr, a, "container_item." .. c)
      local b = ok and tonumber(v)
      if b then
        local g, pth = r.TrackFX_GetFXGUID(tr, b), path .. "." .. c
        if g then map[g] = pth end
        if cnt(b) then walk(b, pth) end
      end
    end
  end
  for i = 0, n - 1 do
    local g = r.TrackFX_GetFXGUID(tr, i)
    if g then map[g] = tostring(i) end
    if cnt(i) then walk(i, tostring(i)) end
  end
  local function sub(v)
    for g, pth in pairs(map) do
      v = v:gsub((g:gsub("%p", "%%%0")), "@B:" .. pth .. "@")
      v = v:gsub((g:gsub("[{}]", ""):gsub("%p", "%%%0")), "@S:" .. pth .. "@")
    end
    return v
  end
  local out = {}
  local _, chunk = r.GetTrackStateChunk(tr, "", false)
  local ext = (chunk or ""):match("\n%s*<EXT\r?\n(.-)\r?\n%s*>")
  for line in (ext or ""):gmatch("[^\r\n]+") do
    local k = line:match("^%s*(TKBIT_%S+)")
    if k then
      local sk = sub(k)
      if sk ~= k then
        local _, v = r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. k, "", false)
        out[#out + 1] = "E\t" .. meta_enc(sk) .. "\t" .. meta_enc(sub(v))
      end
    end
  end
  for i = 0, n - 1 do
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      local ok, a = r.TrackFX_GetNamedConfigParm(tr, i, "param." .. p .. ".plink.active")
      if ok and tonumber(a) and tonumber(a) ~= 0 then
        local ok2, e = r.TrackFX_GetNamedConfigParm(tr, i, "param." .. p .. ".plink.effect")
        e = ok2 and tonumber(e) or -1
        if e >= 0 and e < n then out[#out + 1] = ("L\t%d\t%d\t%d"):format(i, p, e) end
      end
    end
  end
  return table.concat(out, "\n") .. "\n"
end
local function save_chain(tr)
  if not r.ValidatePtr(tr, "MediaTrack*") then return end
  if r.TrackFX_GetCount(tr) == 0 then r.ShowMessageBox("This track has no devices to save.", "Save as FX chain", 0); return end
  local _, tn = r.GetTrackName(tr)
  tn = tn:gsub("|", " ")
  local last = r.GetExtState("TK Bit Inspector", "chain_folder")
  local ok, vals = r.GetUserInputs("Save as FX chain", 2, "Name:,Folder in FXChains (optional):,extrawidth=200,separator=|", tn .. "|" .. last)
  if not ok then return end
  local name, folder = vals:match("^(.-)|(.*)$")
  name = (name or vals):gsub("^%s+", ""):gsub("%s+$", ""):gsub('[\\/:%*%?"<>|]', "_")
  if name == "" then return end
  folder = (folder or ""):gsub("\\", "/"):gsub('[:%*%?"<>|]', "_"):gsub("%.%.", "_"):gsub("/+", "/"):gsub("^[/%s]+", ""):gsub("[/%s]+$", "")
  local dir = r.GetResourcePath() .. "/FXChains" .. (folder ~= "" and ("/" .. folder) or "")
  local path = dir .. "/" .. name .. ".RfxChain"
  if r.file_exists(path) and r.ShowMessageBox("An FX chain called \"" .. name .. "\" exists" .. (folder ~= "" and (" in " .. folder) or "")
    .. ". Replace it?", "Save as FX chain", 4) ~= 6 then return end
  local body = chain_body(tr)
  if not body then r.ShowMessageBox("Could not read the track's FX chain.", "Save as FX chain", 0); return end
  r.RecursiveCreateDirectory(dir, 0)
  local f = io.open(path, "wb")
  if not f then r.ShowMessageBox("Could not write\n" .. path, "Save as FX chain", 0); return end
  f:write(body)
  f:close()
  local mf = io.open(path .. ".tkbit", "wb")         -- (the modulators' devices and the links, for the Bit browser)
  if mf then mf:write(chain_meta(tr)); mf:close() end
  r.SetExtState("TK Bit Inspector", "chain_folder", folder, true)
  r.SetExtState("TK Bit Devices", "chains_changed", tostring(r.time_precise()), false)
  chain_saved = { text = "Saved: " .. (folder ~= "" and (folder .. "/") or "") .. name, at = r.time_precise() }
end

local function draw_track(tr)
  local master = tr == r.GetMasterTrack(0)
  local _, name = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  local num_ = math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER"))

  head(master and "MASTER TRACK" or ("TRACK " .. num_), true)
  if not master and U.part("colour") then
    local tcol = native_rgb(r.GetTrackColor(tr))
    local pick = colour_block("tname", tcol, name, function(s)
      r.GetSetMediaTrackInfo_String(tr, "P_NAME", s, true)
      undo("track name")
    end, tcol, "track")
    if pick ~= nil then
      r.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", pick and rgb_native(pick) or 0)     -- (SetTrackColor makes 0 black)
      undo("track colour")
    end
  end

  if U.part("mix") then
  row("Volume", function()
    local vol = r.GetMediaTrackInfo_Value(tr, "D_VOL")
    local t, moved, done = vbox("vol", amp_to_t(vol), amp_db(vol), { default = amp_to_t(1), parse = parse_db })
    if moved then r.SetMediaTrackInfo_Value(tr, "D_VOL", t_to_amp(t)) end
    if done then undo("track volume") end
  end)
  row("Pan", function()
    local pan = r.GetMediaTrackInfo_Value(tr, "D_PAN")
    local t, moved, done = vbox("pan", (pan + 1) / 2, pan_text(pan), { default = 0.5, centred = true, parse = parse_pan })
    if moved then r.SetMediaTrackInfo_Value(tr, "D_PAN", t * 2 - 1) end
    if done then undo("track pan") end
  end)
  r.ImGui_Dummy(ctx, 0, 1)
  local mute = r.GetMediaTrackInfo_Value(tr, "B_MUTE") ~= 0
  local solo = r.GetMediaTrackInfo_Value(tr, "I_SOLO") ~= 0
  local list = { { label = "M", on = mute, col = 0xE0A000FF }, { label = "S", on = solo, col = 0x2FA8E0FF } }
  if not master then
    list[#list + 1] = { label = "\u{25CF}", on = r.GetMediaTrackInfo_Value(tr, "I_RECARM") ~= 0, col = 0xE0302AFF }
    list[#list + 1] = { label = "\u{00D8}", on = r.GetMediaTrackInfo_Value(tr, "B_PHASE") ~= 0 }
  end
  local c = toggles("tmix", list)
  if c == 1 then r.SetMediaTrackInfo_Value(tr, "B_MUTE", mute and 0 or 1); undo("mute") end
  if c == 2 then r.SetMediaTrackInfo_Value(tr, "I_SOLO", solo and 0 or 2); undo("solo") end
  if c == 3 then r.SetMediaTrackInfo_Value(tr, "I_RECARM", list[3].on and 0 or 1); undo("record arm") end
  if c == 4 then r.SetMediaTrackInfo_Value(tr, "B_PHASE", list[4].on and 0 or 1); undo("phase") end

  -- Bitwig's Active: REAPER can't switch a track off, so this takes its devices offline
  -- (no CPU, no sound from instruments), as Bitwig's deactivated track
  local nfx = r.TrackFX_GetCount(tr)
  if nfx > 0 then
    local active = false
    for i = 0, nfx - 1 do if not r.TrackFX_GetOffline(tr, i) then active = true end end
    row("Active", function()
      if tkey("active", active and "On" or "Off", active) then
        for i = 0, nfx - 1 do r.TrackFX_SetOffline(tr, i, active) end
        undo(active and "devices offline" or "devices online")
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Off takes all of the track's devices offline: they use no CPU.")
      end
    end)
  end
  end

  if not master and U.part("io") then
    row("Input", function(w) input_combo(tr, w) end)
    row("Monitor", function()
      local mon = math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECMON"))
      local p = segmented("mon", { "Off", "On", "Auto" }, mon + 1)
      if p then r.SetMediaTrackInfo_Value(tr, "I_RECMON", p - 1); undo("monitoring") end
    end)
    row("Output", function()
      local main = r.GetMediaTrackInfo_Value(tr, "B_MAINSEND") ~= 0
      local parent = r.GetParentTrack(tr)
      local out_name = "Master"
      if parent then
        local _, pn = r.GetSetMediaTrackInfo_String(parent, "P_NAME", "", false)
        out_name = pn ~= "" and pn or "Parent"
      end
      local p = segmented("out", { out_name, "None" }, main and 1 or 2)
      if p then r.SetMediaTrackInfo_Value(tr, "B_MAINSEND", p == 1 and 1 or 0); undo("output") end
    end)
  end
  if not master and U.KEY and U.on("key") then
    if not U.on("io") and U.any then sep() end
    U.any = true
    row("Key", function(w) U.key_row(tr, w) end)
  end
  if not master and U.GR and U.on("groove") then
    if not U.on("io") and not (U.KEY and U.on("key")) and U.any then sep() end
    U.any = true
    row("Groove", function(w) U.groove_row(tr, w) end)
  end

  local sends = r.GetTrackNumSends(tr, 0)
  if sends > 0 and U.part("sends") then
    for i = 0, sends - 1 do
      local _, sname = r.GetTrackSendName(tr, i, "")
      row(sname, function()
        local sv = r.GetTrackSendInfo_Value(tr, 0, i, "D_VOL")
        local st, smoved, sdone = vbox("send" .. i, amp_to_t(sv), amp_db(sv), { default = amp_to_t(1), parse = parse_db })
        if smoved then r.SetTrackSendInfo_Value(tr, 0, i, "D_VOL", t_to_amp(st)) end
        if sdone then undo("send level") end
      end)
    end
  end

  -- Bitwig's comment field: the track's notes (TK_Theme_Bit_Notes.lua says where those are)
  if not U.part("comment") then
  elseif U.NT then
    local key_ = r.GetTrackGUID(tr)
    local note = U.NT.get(tr)
    if note.other then                          -- (a note in both places: which one is shown)
      local p = segmented("notesw", { "TK Notes", "REAPER" }, note.where == "tk" and 1 or note.where == "reaper" and 2 or 0, r.ImGui_GetContentRegionAvail(ctx))
      if p then U.NT.show(tr, p == 1 and "tk" or "reaper") note = U.NT.get(tr) end
    end
    local buf = edit_name["note" .. key_] or note.plain
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), C.field)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.label)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    local _, s = r.ImGui_InputTextMultiline(ctx, "##tnotes", buf, -1, ROW_H * 3)
    r.ImGui_PopStyleVar(ctx)
    r.ImGui_PopStyleColor(ctx, 2)
    if buf == "" and not r.ImGui_IsItemActive(ctx) then
      local x0, y0 = r.ImGui_GetItemRectMin(ctx)
      r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), x0 + 5, y0 + 3, C.dim, "Comment")
    end
    if r.ImGui_IsItemActive(ctx) then
      edit_name["note" .. key_], edit_name["from" .. key_] = s, edit_name["from" .. key_] or note
    elseif r.ImGui_IsItemHovered(ctx) and buf ~= "" then
      r.ImGui_SetTooltip(ctx, U.NT.tip(tr))
    end
    if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then U.NT.set(tr, s, edit_name["from" .. key_]) end
    if not r.ImGui_IsItemActive(ctx) then edit_name["note" .. key_], edit_name["from" .. key_] = nil, nil end
  end

  if not U.on("devices") then return end
  head("DEVICES")
  U.dev_run()
  local n = r.TrackFX_GetCount(tr)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local move                                  -- { from, to }: done after the list
  for i = 0, n - 1 do
    local _, fx = r.TrackFX_GetFXName(tr, i, "")
    fx = fx:gsub("^%w+:%s*", ""):gsub("%s*%(.-%)$", "")
    if r.TrackFX_GetOffline(tr, i) then fx = fx .. "  (offline)" end
    local on = r.TrackFX_GetEnabled(tr, i)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##fxon" .. i, 14, 18) then
      r.TrackFX_SetEnabled(tr, i, not on)
      undo("FX bypass")
    end
    if on then
      r.ImGui_DrawList_AddCircleFilled(dl, x + 6, y + 9, 4, C.accent)
    else
      r.ImGui_DrawList_AddCircle(dl, x + 6, y + 9, 4, C.dim, 0, 1)
    end
    r.ImGui_SameLine(ctx, 0, 4)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), on and C.text or C.dim)
    if r.ImGui_Selectable(ctx, fx .. "##fx" .. i, false) then
      r.TrackFX_Show(tr, i, r.TrackFX_GetOpen(tr, i) and 2 or 3)
    end
    r.ImGui_PopStyleColor(ctx)
    if r.ImGui_IsItemClicked(ctx, 1) then             -- (Bitwig's device menu)
      U.devm = { tr = tr, i = i, g = r.TrackFX_GetFXGUID(tr, i), name = fx:gsub("  %(offline%)$", "") }
      r.ImGui_OpenPopup(ctx, "##idevmenu")
    end
    if r.ImGui_IsItemHovered(ctx) and not r.ImGui_IsMouseDown(ctx, 0) then
      r.ImGui_SetTooltip(ctx, "Click: open / close its window\nRight-click: the device menu\nDrag onto another device to move it there")
    end
    -- drag a device onto another to put it there
    if r.ImGui_BeginDragDropSource(ctx) then
      r.ImGui_SetDragDropPayload(ctx, "TKBIT_FX", tostring(i))
      r.ImGui_Text(ctx, fx)
      r.ImGui_EndDragDropSource(ctx)
    end
    if r.ImGui_BeginDragDropTarget(ctx) then
      local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, "TKBIT_FX")
      if ok then move = { tonumber(payload), i } end
      r.ImGui_EndDragDropTarget(ctx)
    end
  end
  if move then fxmove.move(tr, move[1], move[2]) end
  U.devmenu()
  if n == 0 then label("No devices") end
  if U.dev_msg and r.time_precise() - U.dev_msg_t < 6 then label(U.dev_msg) end
  r.ImGui_Dummy(ctx, 0, 2)
  local avail = r.ImGui_GetContentRegionAvail(ctx)
  local bw = (avail - 4) / 2
  local side = bw >= r.ImGui_CalcTextSize(ctx, "Save as FX chain...") + 16   -- (narrow: one under the other)
  if not side then bw = avail end
  if button("fxchain", "FX chain", bw) then
    r.TrackFX_Show(tr, 0, 1)
  end
  if side then r.ImGui_SameLine(ctx, 0, 4) end
  if button("fxsave", "Save as FX chain...", bw) then
    r.defer(function() save_chain(tr) end)        -- (the dialog outside this frame)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The track's devices as an FX chain (FXChains folder),\nwith their modulation. It shows in the Bit browser at FX Chains.")
  end
  if chain_saved then
    if r.time_precise() - chain_saved.at < 4 then label(chain_saved.text) else chain_saved = nil end
  end
end

---------------------------------------------------------------- clip
local function for_items(fn)
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local it = r.GetSelectedMediaItem(0, i)
    fn(it, r.GetActiveTake(it))
  end
  r.UpdateArrange()
end

local function shift_down() return (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0 end

-- a time moved by a number of beats (along the project's tempo map)
local function move_beats(t, db)
  local _, _, _, fb = r.TimeMap2_timeToBeats(0, t)
  return r.TimeMap2_beatsToTime(0, fb + db)
end

-- the source's length (loop length) in seconds at the clip's position
local function source_len(take, pos)
  local src = r.GetMediaItemTake_Source(take)
  if not src then return 0 end
  local l, qn = r.GetMediaSourceLength(src)
  if qn then return r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, pos) + l) - pos end
  return l / r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
end

-- a fade: its length box, then Bitwig's two shape keys (linear / S-curve) and a third key
-- with all of REAPER's seven shapes (orange when the fade has one of the other five)
local FADE_SHAPES = { "Linear", "Fast start", "Fast end", "Fast start (steep)", "Fast end (steep)",
  "Slow start/end", "Slow start/end (steep)" }
local function fade_row(item, label_, key_len, key_shape, id, len)
  row(label_, function(w)
    local fmax = math.max(0.001, math.min(len, 10))
    local v = r.GetMediaItemInfo_Value(item, key_len)
    local text = v < 1 and string.format("%.0f ms", v * 1000) or string.format("%.2f s", v)
    local t, moved, done = vbox(id, math.min(1, v / fmax), text, {
      w = w - 62, plain = true, default = 0,
      parse = function(s)
        local n = num(s)
        if not n then return nil end
        local secs = (s:lower():find("ms") or not s:lower():find("s")) and n / 1000 or n
        return secs / fmax
      end })
    if moved then for_items(function(it) r.SetMediaItemInfo_Value(it, key_len, t * fmax) end) end
    if done then undo(label_:lower()) end
    local shape = math.floor(r.GetMediaItemInfo_Value(item, key_shape))
    r.ImGui_SameLine(ctx, 0, 2)
    if key(id .. "lin", "/", shape == 0, 21, ROW_H) then
      for_items(function(it) r.SetMediaItemInfo_Value(it, key_shape, 0) end); undo("fade shape")
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Linear") end
    r.ImGui_SameLine(ctx, 0, 1)
    if key(id .. "s", "S", shape == 5, 21, ROW_H) then
      for_items(function(it) r.SetMediaItemInfo_Value(it, key_shape, 5) end); undo("fade shape")
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "S-curve") end
    r.ImGui_SameLine(ctx, 0, 1)
    local other = shape ~= 0 and shape ~= 5
    local arrow = U.studio and function(dl, cx, cy, ink)
      r.ImGui_DrawList_AddTriangleFilled(dl, cx - 3.5, cy - 2, cx + 3.5, cy - 2, cx, cy + 2.5, ink)
    end
    if key(id .. "more", arrow or "\u{25BE}", other, 15, ROW_H) then r.ImGui_OpenPopup(ctx, "##shapes" .. id) end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, (FADE_SHAPES[shape + 1] or "Shape") .. ". Click for all shapes.")
    end
    if r.ImGui_BeginPopup(ctx, "##shapes" .. id) then
      for i, name in ipairs(FADE_SHAPES) do
        if r.ImGui_Selectable(ctx, name, shape == i - 1) then
          for_items(function(it) r.SetMediaItemInfo_Value(it, key_shape, i - 1) end); undo("fade shape")
        end
      end
      r.ImGui_EndPopup(ctx)
    end
  end)
end

-- Bitwig's ARRANGER CLIP: Signature | Position, Length, Offset | Looping, Start, Length |
-- Fades | Muted (and REAPER's Locked)
-- ITEM FX (as Clip Edit's FX list): one row per take FX. The power key switches it on / off, a
-- click on the name opens / closes its window, drag the name to move it, the box is its wet
-- (mix), x deletes it; right-click: chain, offline, duplicate, delete. "Add / chain" opens
-- REAPER's take FX chain (with its Add FX browser when the chain is empty).
function U.fx_short(take, i)
  local _, n = r.TakeFX_GetFXName(take, i, "")
  n = n:gsub("^%u+%d?i?:%s*", ""):gsub("%s*%([^%)]*%)%s*$", "")
  return n
end
function U.draw_fx(take)
  local n = r.TakeFX_GetCount(take)
  head(n > 0 and ("ITEM FX (" .. n .. ")") or "ITEM FX")
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local act, openm
  local wetw, xw = 40, 16
  for i = 0, n - 1 do
    r.ImGui_PushID(ctx, "ifx" .. i)
    local on = r.TakeFX_GetEnabled(take, i)
    local off = r.TakeFX_GetOffline(take, i)
    if key("pw", function(d, cx, cy, ink)
        r.ImGui_DrawList_AddCircle(d, cx, cy + 1, 4.5, ink, 0, 1.5)
        r.ImGui_DrawList_AddLine(d, cx, cy - 5, cx, cy, ink, 1.5)
      end, on and not off, 18, ROW_H) then act = { "enable", i, not on } end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, on and "On: click to bypass" or "Bypassed: click to switch on") end
    r.ImGui_SameLine(ctx, 0, 2)
    local nw = math.max(20, w - 18 - 2 - wetw - 2 - xw - 2)
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local hit = r.ImGui_InvisibleButton(ctx, "##name", nw, ROW_H)
    local hov = r.ImGui_IsItemHovered(ctx)
    local float = r.TakeFX_GetFloatingWindow(take, i)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + nw, y + ROW_H, hov and C.seg or C.field, 2)
    if float then r.ImGui_DrawList_AddRectFilled(dl, x, y + ROW_H - 2, x + nw, y + ROW_H, C.accent) end
    r.ImGui_DrawList_PushClipRect(dl, x, y, x + nw - 3, y + ROW_H, true)
    local _, th = r.ImGui_CalcTextSize(ctx, "A")
    r.ImGui_DrawList_AddText(dl, x + 5, y + (ROW_H - th) / 2, (on and not off) and C.text or C.dim,
      U.fx_short(take, i) .. (off and "  (offline)" or ""))
    r.ImGui_DrawList_PopClipRect(dl)
    if hov and not U.fx_drag then r.ImGui_SetTooltip(ctx, "Click: open / close its window. Drag: move it. Right-click: more") end
    if r.ImGui_BeginDragDropSource(ctx) then
      U.fx_drag = i
      r.ImGui_SetDragDropPayload(ctx, "TKIN_FX", tostring(i))
      r.ImGui_Text(ctx, U.fx_short(take, i))
      r.ImGui_EndDragDropSource(ctx)
    end
    if r.ImGui_BeginDragDropTarget(ctx) then
      local ok, p = r.ImGui_AcceptDragDropPayload(ctx, "TKIN_FX")
      if ok and tonumber(p) and tonumber(p) ~= i then act = { "move", tonumber(p), i } end
      r.ImGui_EndDragDropTarget(ctx)
    end
    if hit and not U.fx_drag then act = { "float", i, float } end
    if r.ImGui_IsItemClicked(ctx, 1) then U.fx_menu, openm = i, true end
    r.ImGui_SameLine(ctx, 0, 2)
    local wp = r.TakeFX_GetParamFromIdent(take, i, ":wet")
    if wp and wp >= 0 then
      local wv = r.TakeFX_GetParam(take, i, wp)
      local t, moved, done = vbox("ifxwet" .. i, wv, string.format("%d%%", math.floor(wv * 100 + 0.5)), { w = wetw,
        default = 1,
        parse = function(s) local v = tonumber((s or ""):match("[%-%+]?%d*%.?%d+")); return v and v / 100 end })
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Wet (mix): drag, double-click to type, right-click: 100%") end
      if moved then r.TakeFX_SetParam(take, i, wp, t) end
      if done then undo("take FX wet") end
    else
      r.ImGui_Dummy(ctx, wetw, ROW_H)
    end
    r.ImGui_SameLine(ctx, 0, 2)
    if key("del", "x", false, xw, ROW_H) then act = { "delete", i } end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Delete this FX") end
    r.ImGui_PopID(ctx)
  end
  if n == 0 then label("No FX on this clip") end
  if key("ifxchain", n == 0 and "Add FX..." or "FX chain...", false, w, ROW_H) then r.TakeFX_Show(take, 0, 1) end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Open the clip's FX chain (REAPER's window: add, sort, presets)") end
  if openm then r.ImGui_OpenPopup(ctx, "##ifxm") end
  if r.ImGui_BeginPopup(ctx, "##ifxm") then
    local i = U.fx_menu
    if i and i < n then
      local off = r.TakeFX_GetOffline(take, i)
      if r.ImGui_MenuItem(ctx, "Open in the chain") then r.TakeFX_Show(take, i, 1) end
      if r.ImGui_MenuItem(ctx, "Offline", nil, off) then act = { "offline", i, not off } end
      if r.ImGui_MenuItem(ctx, "Duplicate") then act = { "dup", i } end
      if r.ImGui_MenuItem(ctx, "Delete") then act = { "delete", i } end
    end
    r.ImGui_EndPopup(ctx)
  end
  if act then
    local k, i = act[1], act[2]
    if k == "float" then r.TakeFX_Show(take, i, act[3] and 2 or 3)
    elseif k == "enable" then r.TakeFX_SetEnabled(take, i, act[3]); undo(act[3] and "take FX on" or "take FX bypass")
    elseif k == "offline" then r.TakeFX_SetOffline(take, i, act[3]); undo("take FX offline")
    elseif k == "delete" then r.TakeFX_Delete(take, i); undo("delete take FX")
    elseif k == "dup" then r.TakeFX_CopyToTake(take, i, take, i + 1, false); undo("duplicate take FX")
    elseif k == "move" then r.TakeFX_CopyToTake(take, i, take, act[3], true); undo("move take FX")
    end
  end
  -- after the release frame, so a drag that ends on its own row does not count as a click
  if not r.ImGui_IsMouseDown(ctx, 0) and not r.ImGui_IsMouseReleased(ctx, 0) then U.fx_drag = nil end
end

local function draw_clip(item)
  local take = r.GetActiveTake(item)
  local count = r.CountSelectedMediaItems(0)
  local midi = take and r.TakeIsMIDI(take)

  head(count > 1 and ("ARRANGER CLIPS (" .. count .. ")") or "ARRANGER CLIP", true)
  if U.part("colour") then
  local name = ""
  if take then name = select(2, r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)) end
  -- a clip without its own colour is drawn in its track's: the chip shows that
  local own = native_rgb(math.floor(r.GetMediaItemInfo_Value(item, "I_CUSTOMCOLOR")))
  local shown = own or native_rgb(r.GetTrackColor(r.GetMediaItem_Track(item)))
  local pick = colour_block("cname", own, name,
    take and function(s)
      for_items(function(_, tk) if tk then r.GetSetMediaItemTakeInfo_String(tk, "P_NAME", s, true) end end)
      undo("clip name")
    end, shown, midi and "midi" or "audio")
  if pick ~= nil then
    for_items(function(it) r.SetMediaItemInfo_Value(it, "I_CUSTOMCOLOR", pick and rgb_native(pick) or 0) end)
    undo("clip colour")
  end
  end

  local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
  if U.part("signature") then
  row("Signature", function()
    -- REAPER has no signature per clip: the project's, where the clip starts
    local n, d = r.TimeMap_GetTimeSigAtTime(0, pos)
    tbox(string.format("%d/%d", n, d), C.text)
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "The project's time signature at the clip") end
  end)
  end

  local step = function() return shift_down() and 0.0625 or 0.25 end     -- 1/16 or 1/4 beat
  if U.part("time") then
  row("Position", function()
    local steps, typed, _, done = dragbox("cpos", r.format_timestr_pos(pos, "", 2))
    if steps ~= 0 then
      local db = steps * step()
      for_items(function(it)
        local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
        r.SetMediaItemInfo_Value(it, "D_POSITION", math.max(0, move_beats(p, db)))
      end)
    end
    local t = typed and r.parse_timestr_pos(typed, 2)
    if t then
      local d = t - pos
      for_items(function(it)
        r.SetMediaItemInfo_Value(it, "D_POSITION", math.max(0, r.GetMediaItemInfo_Value(it, "D_POSITION") + d))
      end)
    end
    if done then undo("clip position") end
  end)
  row("Length", function()
    -- A clip of the launcher: the clip itself gets longer or shorter (an item's own length
    -- would only repeat it). It counts from the project's start.
    local clip = U.LEN and U.LEN.is_clip(item)
    local at = clip and 0 or pos
    local steps, typed, _, done = dragbox("clen", r.format_timestr_len(len, "", at, 2))
    local function clip_len(it, l)
      local from = r.TimeMap2_timeToQN(0, 0)
      U.LEN.set(it, math.max(0.25, r.TimeMap2_timeToQN(0, math.max(0, l)) - from))
    end
    if steps ~= 0 then
      local db = steps * step()
      for_items(function(it)
        local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
        local l = r.GetMediaItemInfo_Value(it, "D_LENGTH")
        if U.LEN and U.LEN.is_clip(it) then clip_len(it, move_beats(l, db))
        else r.SetMediaItemInfo_Value(it, "D_LENGTH", math.max(0.01, move_beats(p + l, db) - p)) end
      end)
    end
    local l = typed and r.parse_timestr_len(typed, at, 2)
    if l and l > 0 then
      for_items(function(it)
        if U.LEN and U.LEN.is_clip(it) then clip_len(it, l)
        else r.SetMediaItemInfo_Value(it, "D_LENGTH", l) end
      end)
    end
    if done then undo("clip length") end
  end)
  if take then
    row("Offset", function()
      local off = r.GetMediaItemTakeInfo_Value(take, "D_STARTOFFS")
      local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
      local steps, typed, _, done = dragbox("coff", r.format_timestr_len(off / rate, "", pos, 2))
      if steps ~= 0 then
        local dt = move_beats(pos, steps * step()) - pos
        for_items(function(_, tk)
          if tk then
            local rt = r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE")
            r.SetMediaItemTakeInfo_Value(tk, "D_STARTOFFS", r.GetMediaItemTakeInfo_Value(tk, "D_STARTOFFS") + dt * rt)
          end
        end)
      end
      local o = typed and r.parse_timestr_len(typed, pos, 2)
      if o then for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "D_STARTOFFS", o * rate) end end) end
      if done then undo("clip offset") end
    end)
  end
  end

  if U.part("loop") then
  local loop = r.GetMediaItemInfo_Value(item, "B_LOOPSRC") ~= 0
  row("Looping", function()
    if tkey("loop", loop_icon, loop) then
      for_items(function(it) r.SetMediaItemInfo_Value(it, "B_LOOPSRC", loop and 0 or 1) end); undo("clip loop")
    end
  end)
  if take then
    -- the loop is the source from the offset, as long as the source: shown, dim when off
    local dimcol = loop and C.value or U.studio and C.dim or 0x6A3A1AFF
    local off = r.GetMediaItemTakeInfo_Value(take, "D_STARTOFFS") / r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
    row("Start", function() tbox(r.format_timestr_len(off, "", pos, 2), dimcol) end)
    row("Length", function() tbox(r.format_timestr_len(source_len(take, pos), "", pos, 2), dimcol) end)
  end
  end

  if U.part("fades") then
    fade_row(item, "Fade In", "D_FADEINLEN", "C_FADEINSHAPE", "fin", len)
    fade_row(item, "Fade Out", "D_FADEOUTLEN", "C_FADEOUTSHAPE", "fout", len)
  end

  if not U.part("state") then return end
  local mute = r.GetMediaItemInfo_Value(item, "B_MUTE") ~= 0
  local lock = (math.floor(r.GetMediaItemInfo_Value(item, "C_LOCK")) & 1) ~= 0
  row("Muted", function()
    if tkey("mute", "M", mute, 0xE0A000FF) then
      for_items(function(it) r.SetMediaItemInfo_Value(it, "B_MUTE", mute and 0 or 1) end); undo("clip mute")
    end
  end)
  row("Locked", function()
    if tkey("lock", lock and "On" or "Off", lock) then
      for_items(function(it) r.SetMediaItemInfo_Value(it, "C_LOCK", lock and 0 or 1) end); undo("clip lock")
    end
  end)
  if midi then
    r.ImGui_Dummy(ctx, 0, 2)
    if button("openmidi", "Open in editor") then U.MED.open() end
  end
end

---------------------------------------------------------------- audio event
-- Bitwig's AUDIO EVENT, at the bottom for an audio clip: Stretch (REAPER's pitch-shift /
-- stretch algorithms and their variants), Timebase, Rate, the expressions Gain / Pan /
-- Pitch, Reverse, the source
local shifters, submode_cache = nil, {}
local function pitch_shifters()
  if not shifters then
    shifters = {}
    for m = 0, 63 do
      local ok, name = r.EnumPitchShiftModes(m)
      if not ok then break end
      if name and name ~= "" then shifters[#shifters + 1] = { m, name } end
    end
  end
  return shifters
end
local function submodes(m)
  if not submode_cache[m] then
    local out = {}
    for sm = 0, 0xFFFF do
      local name = r.EnumPitchShiftSubModes(m, sm)
      if not name or name == "" then break end
      out[#out + 1] = name
    end
    submode_cache[m] = out
  end
  return submode_cache[m]
end
local TIMEBASES = { { -1, "Project default" }, { 0, "Time" }, { 1, "Beats" }, { 2, "Beats (position only)" } }

-- the variants as settings (TK_Theme_Bit_Stretch.lua, shared with Clip Edit): numbers as a slider
-- that steps through the values, a few short words as keys, longer lists as a box, the on/off
-- flags as keys two a row; without the file the old list
do
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Stretch.lua"
  local ok, P = pcall(dofile, file)
  if ok and type(P) == "table" then U.PM = P end
  U.pm_cache, U.pm_raw = {}, {}
end
function U.pm_get(shifter)
  if not U.PM then return nil end
  if not U.pm_cache[shifter] then U.pm_cache[shifter] = U.PM.model(submodes(shifter)) end
  return U.pm_cache[shifter]
end
function U.pm_rows(model, shifter, sub)
  local P = U.PM
  local cur = model.tup[sub + 1] or model.tup[1]
  local function set(fname, v, noundo)
    local nsub = P.pick(model, sub, fname, v)
    if nsub ~= sub or not noundo then
      for_items(function(_, tk) if tk and not r.TakeIsMIDI(tk) then r.SetMediaItemTakeInfo_Value(tk, "I_PITCHMODE", (shifter << 16) | nsub) end end)
      if not noundo then undo("stretch mode") end
    end
    sub, cur = nsub, model.tup[nsub + 1]
  end
  local flags = {}
  for _, fd in ipairs(model.fields) do
    if fd.kind == "flag" then flags[#flags + 1] = fd
    else
      row(fd.short, function(w)
        local now = cur[fd.name]
        if fd.num then
          local list = P.slider_vals(model, sub, fd)
          local n, idx, di = #list, 1, nil
          for i, v in ipairs(list) do
            if v == now then idx = i end
            if v == model.tup[1][fd.name] then di = i end     -- the default: REAPER's first variant
          end
          local id = "pm" .. shifter .. fd.name
          local t0 = U.pm_raw[id] or (n > 1 and (idx - 1) / (n - 1) or 0)
          local t, moved, done = vbox(id, t0, P.show(model, sub, fd), {
            step = n > 1 and 1 / (n - 1) or 1, whole = true,
            default = di and (n > 1 and (di - 1) / (n - 1) or 0),
            parse = function(s)
              local x = tonumber((s or ""):match("[%-%+]?%d*%.?%d+"))
              if not x then return nil end
              local bi, bd = 1, math.huge
              for i, v in ipairs(list) do
                local d = math.abs((P.num(v) or 0) - x)
                if d < bd then bi, bd = i, d end
              end
              return n > 1 and (bi - 1) / (n - 1) or 0
            end })
          if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, fd.label .. ": drag, double-click to type" .. (di and ", right-click for the default" or ""))
          end
          if moved then
            U.pm_raw[id] = t
            local ni = math.floor(t * (n - 1) + 0.5) + 1
            if list[ni] ~= now then set(fd.name, list[ni], true) end
          end
          if done then U.pm_raw[id] = nil; undo("stretch mode") end
        else
          local nv, fits = #fd.vals, true
          local kw = (w - 2 * (nv - 1)) / nv
          for _, v in ipairs(fd.vals) do if r.ImGui_CalcTextSize(ctx, P.text(fd, v)) > kw - 6 then fits = false end end
          if fits and nv <= 4 then
            for i, v in ipairs(fd.vals) do
              if i > 1 then r.ImGui_SameLine(ctx, 0, 2) end
              local vt = P.text(fd, v)
              if key("pm" .. fd.name .. i, vt, v == now, kw, ROW_H) and v ~= now then set(fd.name, v) end
              if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, fd.label .. ": " .. vt) end
            end
          else
            combo_box("pm" .. fd.name, P.show(model, sub, fd), w, function()
              for i, v in ipairs(fd.vals) do
                if r.ImGui_Selectable(ctx, P.text(fd, v) .. "##pmv" .. i, v == now) and v ~= now then set(fd.name, v) end
              end
            end, function(d)
              local ci = 0
              for i, v in ipairs(fd.vals) do if v == now then ci = i end end
              local v = fd.vals[math.max(1, math.min(#fd.vals, (ci > 0 and ci or 1) + d))]
              if v and v ~= now then set(fd.name, v) end
            end)
          end
        end
      end)
    end
  end
  for i = 1, #flags, 2 do
    row(i == 1 and "Options" or "", function(w)
      local half = (w - 2) / 2
      for j = i, math.min(i + 1, #flags) do
        local fd = flags[j]
        if j > i then r.ImGui_SameLine(ctx, 0, 2) end
        local on = cur[fd.name] == "On"
        if key("pmf" .. fd.name, fd.short, on, half, ROW_H) then set(fd.name, on and "Off" or "On") end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, fd.label .. (on and ": on" or ": off")) end
      end
    end)
  end
end

local function draw_audio_event(item, take)
  head("AUDIO EVENT")
  local pm = math.floor(r.GetMediaItemTakeInfo_Value(take, "I_PITCHMODE"))
  local shifter, sub = pm >= 0 and (pm >> 16) or -1, pm >= 0 and (pm & 0xFFFF) or 0
  row("Stretch", function(w)
    local cur = "Project default"
    for _, s in ipairs(pitch_shifters()) do if s[1] == shifter then cur = s[2] end end
    combo_box("pmode", cur, w, function()
      if r.ImGui_Selectable(ctx, "Project default", shifter < 0) then
        for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "I_PITCHMODE", -1) end end); undo("stretch mode")
      end
      for _, s in ipairs(pitch_shifters()) do
        if r.ImGui_Selectable(ctx, s[2] .. "##pm" .. s[1], s[1] == shifter) then
          for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "I_PITCHMODE", s[1] << 16) end end)
          undo("stretch mode")
        end
      end
    end)
  end)
  if shifter >= 0 then
    local subs = submodes(shifter)
    local pmo = #subs > 1 and U.pm_get(shifter)
    if pmo and #pmo.fields > 0 then
      U.pm_rows(pmo, shifter, math.min(sub, #subs - 1))
    elseif #subs > 1 then
      row("Mode", function(w)
        combo_box("psub", subs[sub + 1] or "?", w, function()
          for i, name in ipairs(subs) do
            if r.ImGui_Selectable(ctx, name .. "##ps" .. i, i - 1 == sub) then
              for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "I_PITCHMODE", (shifter << 16) | (i - 1)) end end)
              undo("stretch mode")
            end
          end
        end)
      end)
    end
  end
  row("Timebase", function(w)
    local tb = math.floor(r.GetMediaItemInfo_Value(item, "C_BEATATTACHMODE"))
    local cur = "Project default"
    for _, t in ipairs(TIMEBASES) do if t[1] == tb then cur = t[2] end end
    combo_box("tbase", cur, w, function()
      for _, t in ipairs(TIMEBASES) do
        if r.ImGui_Selectable(ctx, t[2] .. "##tb" .. t[1], t[1] == tb) then
          for_items(function(it) r.SetMediaItemInfo_Value(it, "C_BEATATTACHMODE", t[1]) end); undo("timebase")
        end
      end
    end)
  end)
  row("Rate", function()
    local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
    local LO, SPAN = 0.25, math.log(16)
    local t, moved, done = vbox("rate", math.log(rate / LO) / SPAN, string.format("%.3fx", rate), {
      default = math.log(1 / LO) / SPAN,
      parse = function(s) local v = num(s); return v and v > 0 and math.log(v / LO) / SPAN end })
    if moved then
      local nr = LO * math.exp(t * SPAN)
      for_items(function(it, tk)
        if tk then
          -- REAPER keeps the source's span: the clip gets shorter / longer with the rate
          local old = r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE")
          local l = r.GetMediaItemInfo_Value(it, "D_LENGTH")
          r.SetMediaItemTakeInfo_Value(tk, "D_PLAYRATE", nr)
          r.SetMediaItemInfo_Value(it, "D_LENGTH", l * old / nr)
        end
      end)
    end
    if done then undo("clip rate") end
  end)
  row("Keep Pitch", function()
    local pp = r.GetMediaItemTakeInfo_Value(take, "B_PPITCH") ~= 0
    if tkey("ppitch", pp and "On" or "Off", pp) then
      for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "B_PPITCH", pp and 0 or 1) end end)
      undo("preserve pitch")
    end
  end)

  -- Bitwig's EXPRESSIONS: gain, pan, pitch, with step keys under gain and pitch
  head("EXPRESSIONS")
  local function steps(id, list, apply)
    row("", function(w)
      local each = (w - (#list - 1)) / #list
      for i, v in ipairs(list) do
        if i > 1 then r.ImGui_SameLine(ctx, 0, 1) end
        if key(id .. i, (v > 0 and "+" or "") .. v, false, each, ROW_H) then apply(v) end
      end
    end)
  end
  row("Gain", function()
    local vol = r.GetMediaItemTakeInfo_Value(take, "D_VOL")
    local t, moved, done = vbox("cgain", amp_to_t(math.abs(vol)), amp_db(math.abs(vol)), { default = amp_to_t(1), parse = parse_db })
    if moved then
      local a = t_to_amp(t)
      for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "D_VOL", a) end end)
    end
    if done then undo("clip gain") end
  end)
  steps("gst", { -6, -1, 1, 6 }, function(db)
    for_items(function(_, tk)
      if tk then r.SetMediaItemTakeInfo_Value(tk, "D_VOL", r.GetMediaItemTakeInfo_Value(tk, "D_VOL") * 10 ^ (db / 20)) end
    end)
    undo("clip gain")
  end)
  row("Pan", function()
    local pan = r.GetMediaItemTakeInfo_Value(take, "D_PAN")
    local t, moved, done = vbox("cpan", (pan + 1) / 2, pan_text(pan), { default = 0.5, centred = true, parse = parse_pan })
    if moved then for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "D_PAN", t * 2 - 1) end end) end
    if done then undo("clip pan") end
  end)
  row("Pitch", function()
    local pitch = r.GetMediaItemTakeInfo_Value(take, "D_PITCH")
    local t, moved, done = vbox("pitch", (pitch + 24) / 48, string.format("%+.2f st", pitch), {
      default = 0.5, centred = true, step = 1 / 48, parse = function(s) local v = num(s); return v and (v + 24) / 48 end })
    if moved then
      local st = t * 48 - 24
      if not shift_down() and not done then st = math.floor(st + 0.5) end
      for_items(function(_, tk) if tk then r.SetMediaItemTakeInfo_Value(tk, "D_PITCH", st) end end)
    end
    if done then undo("clip pitch") end
  end)
  steps("pst", { -12, -1, 1, 12 }, function(st)
    for_items(function(_, tk)
      if tk then r.SetMediaItemTakeInfo_Value(tk, "D_PITCH", r.GetMediaItemTakeInfo_Value(tk, "D_PITCH") + st) end
    end)
    undo("clip pitch")
  end)

  sep()
  -- Reverse swaps the take's source for a new one and frees the old: the action waits until
  -- this block is drawn, so nothing below reads a source that is gone
  local src = r.GetMediaItemTake_Source(take)
  if src and not r.ValidatePtr(src, "PCM_source*") then src = nil end
  local rev, want_reverse = false, false
  if src then rev = select(4, r.PCM_Source_GetSectionInfo(src)) == true end
  row("Reverse", function()
    if tkey("reverse", "\u{21C4}", rev) then want_reverse = true end
  end)
  if src then
    local file = r.GetMediaSourceFileName(src, "")
    if file ~= "" then
      row("File", function()
        tbox(file:match("([^\\/]+)$") or file, C.text)
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, file) end
      end)
    end
    row("Format", function()
      tbox(string.format("%.1f kHz, %d ch", r.GetMediaSourceSampleRate(src) / 1000, r.GetMediaSourceNumChannels(src)), C.text)
    end)
  end
  r.ImGui_Dummy(ctx, 0, 2)
  if button("props", "Properties") then r.Main_OnCommand(40009, 0) end   -- Item properties
  if want_reverse then r.Main_OnCommand(41051, 0) end                     -- Item properties: Toggle take reverse
end

---------------------------------------------------------------- notes
-- Bitwig's NOTES (n) section: the notes selected in the open MIDI editor. Length and the
-- key range as Bitwig shows them; Muted, Channel; Key and Velocity drag the whole
-- selection (transpose / shift the velocities together). Release velocity, spread and
-- per-note expressions have no REAPER counterpart, so they are left out.
local NOTE_NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local function note_name(pitch) return NOTE_NAMES[pitch % 12 + 1] .. (pitch // 12 - 2) end   -- Bitwig: C3 = 60

-- the clip's notes, as Bitwig counts them: the ones selected in the MIDI editor when it
-- shows this clip and has a selection, otherwise all of the clip's notes
local function clip_notes(take)
  local function get(i)
    local _, sel, muted, sppq, eppq, chan, pitch, vel = r.MIDI_GetNote(take, i)
    return { i = i, sel = sel, muted = muted, s = sppq, e = eppq, chan = chan, pitch = pitch, vel = vel }
  end
  local ed = r.MIDIEditor_GetActive()
  if ed and r.MIDIEditor_GetTake(ed) == take then
    local out = {}
    local i = r.MIDI_EnumSelNotes(take, -1)
    while i ~= -1 do
      out[#out + 1] = get(i)
      i = r.MIDI_EnumSelNotes(take, i)
    end
    if #out > 0 then return out end
  end
  local out = {}
  local _, count = r.MIDI_CountEvts(take)
  for i = 0, count - 1 do out[#out + 1] = get(i) end
  return out
end

local function set_notes(take, notes, change)
  for _, n in ipairs(notes) do
    change(n)
    r.MIDI_SetNote(take, n.i, n.sel, n.muted, n.s, n.e, n.chan, n.pitch, n.vel, true)
  end
  r.MIDI_Sort(take)
end

local function notes_undo(take, desc)
  r.Undo_OnStateChange_Item(0, "Inspector: " .. desc, r.GetMediaItemTake_Item(take))
end

local function draw_notes(take)
  local notes = clip_notes(take)
  if #notes == 0 then return end
  head("NOTES (" .. #notes .. ")")

  local n1 = notes[1]
  local same_len, all_muted, any_muted, chan = true, true, false, n1.chan
  local lo, hi, vsum = 127, 0, 0
  for _, n in ipairs(notes) do
    if n.e - n.s ~= n1.e - n1.s then same_len = false end
    if n.muted then any_muted = true else all_muted = false end
    if n.chan ~= chan then chan = nil end
    lo, hi, vsum = math.min(lo, n.pitch), math.max(hi, n.pitch), vsum + n.vel
  end
  local t0 = r.MIDI_GetProjTimeFromPPQPos(take, n1.s)
  local len = r.MIDI_GetProjTimeFromPPQPos(take, n1.e) - t0
  -- one beat (quarter note) in this take's ticks
  local qn0 = r.MIDI_GetProjQNFromPPQPos(take, n1.s)
  local ppq_qn = r.MIDI_GetPPQPosFromProjQN(take, qn0 + 1) - n1.s

  -- Length: drag lengthens / shortens every note by 1/16 (Shift: 1/64), typed sets them all
  row("Length", function()
    local steps, typed, _, done = dragbox("nlen", (same_len and "" or "~ ") .. r.format_timestr_len(len, "", t0, 2),
      { edit_text = r.format_timestr_len(len, "", t0, 2) })
    if steps ~= 0 then
      local d = steps * ppq_qn * ((r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0 and 0.0625 or 0.25)
      set_notes(take, notes, function(n) n.e = math.max(n.s + 1, n.e + d) end)
    end
    local l = typed and r.parse_timestr_len(typed, t0, 2)
    if l and l > 0 then
      set_notes(take, notes, function(n)
        local ts = r.MIDI_GetProjTimeFromPPQPos(take, n.s)
        n.e = math.max(n.s + 1, r.MIDI_GetPPQPosFromProjTime(take, ts + l))
      end)
    end
    if done then notes_undo(take, "note length") end
  end)
  row("Muted", function()
    if tkey("nmute", any_muted and not all_muted and "M  (mixed)" or "M", all_muted, 0xE0A000FF) then
      set_notes(take, notes, function(n) n.muted = not all_muted end)
      notes_undo(take, "note mute")
    end
  end)

  sep()
  row("Channel", function(w)
    combo_box("nchan", chan and tostring(chan + 1) or "(mixed)", w, function()
      for c = 0, 15 do
        if r.ImGui_Selectable(ctx, tostring(c + 1) .. "##ch" .. c, c == chan) then
          set_notes(take, notes, function(n) n.chan = c end)
          notes_undo(take, "note channel")
        end
      end
    end)
  end)
  -- Key: the lowest and highest note in two boxes, as Bitwig's; dragging either moves the
  -- notes by semitones, typing a name moves the low (or high) one there
  local function parse_note(sx)
    local name, oct = (sx or ""):upper():match("^%s*([A-G]#?)%s*(%-?%d+)")
    if not name then return nil end
    for k, nn in ipairs(NOTE_NAMES) do
      if nn == name then return (tonumber(oct) + 2) * 12 + k - 1 end
    end
  end
  local function transpose(d)
    d = math.max(-lo, math.min(127 - hi, d))
    if d ~= 0 then set_notes(take, notes, function(n) n.pitch = n.pitch + d end) end
  end
  row("Key", function(w)
    local half = (w - 4) / 2
    local s1, typed1, _, done1 = dragbox("nklo", note_name(lo), { w = half, step_px = 8 })
    r.ImGui_SameLine(ctx, 0, 4)
    local s2, typed2, _, done2 = dragbox("nkhi", note_name(hi), { w = half, step_px = 8 })
    if s1 + s2 ~= 0 then transpose(s1 + s2) end
    local p1, p2 = parse_note(typed1), parse_note(typed2)
    if p1 then transpose(p1 - lo) elseif p2 then transpose(p2 - hi) end
    if done1 or done2 then notes_undo(take, "transpose notes") end
  end)
  row("Velocity", function()
    local avg = vsum / #notes
    local t, moved, done = vbox("nvel", avg / 127, string.format("%.1f %%", avg / 127 * 100), {
      default = 100 / 127, step = 1 / 127, whole = true,
      parse = function(sx) local v = num(sx); return v and v / 100 end })
    if moved then
      local d = t * 127 - avg
      set_notes(take, notes, function(n) n.vel = math.max(1, math.min(127, math.floor(n.vel + d + 0.5))) end)
    end
    if done then notes_undo(take, "note velocity") end
  end)
end

---------------------------------------------------------------- operators
-- Bitwig's note operators, for the same notes as NOTES above: Chance, Repeats, Occurrence, Recurrence. The data,
-- the JSFX that plays them and the plan it needs are in TK_Theme_Bit_Note_Mod.lua (shared with the Devices panel)
do
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Note_Mod.lua"
  if r.file_exists(file) then
    local ok, m = pcall(dofile, file)
    if ok and type(m) == "table" and m.op_push then U.NM = m end
  end
end
-- the key at the right of OPERATORS: the same in a window of its own (forum, Alain 2026-12-18)
function U.ops_key(x, y)
  local bx, by = r.ImGui_GetCursorPos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local hit = r.ImGui_InvisibleButton(ctx, "##opswin", 16, 16)
  local hov = r.ImGui_IsItemHovered(ctx)
  local dl, col = r.ImGui_GetWindowDrawList(ctx), hov and C.text or C.dim
  r.ImGui_DrawList_AddRect(dl, x + 2, y + 5, x + 10, y + 13, col, 1)
  r.ImGui_DrawList_AddRectFilled(dl, x + 6, y + 2, x + 14, y + 9, C.headbar)
  r.ImGui_DrawList_AddRect(dl, x + 6, y + 2, x + 14, y + 9, col, 1)
  if hov then r.ImGui_SetTooltip(ctx, "Operators in a window of their own, also for over a maximized MIDI editor.\nAs an action: TK_Theme_Bit_Operators, after the first click in the Main\nand the MIDI Editor section of the action list (give it a key)") end
  if hit then
    local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Operators.lua"
    -- (an action in Main and in the MIDI editor's section, so it can have a key in both)
    local there = r.file_exists(file)
    if there then r.AddRemoveReaScript(true, 32060, file, false) end
    local cmd = there and r.AddRemoveReaScript(true, 0, file, true) or 0
    if cmd > 0 then r.Main_OnCommand(cmd, 0) end
  end
  r.ImGui_SetCursorPos(ctx, bx, by)
  r.ImGui_Dummy(ctx, 0, 0)
end
-- the own window: its bar says which notes it works on, with a pin at the left
function U.ops_head(take, count)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local ed = r.MIDIEditor_GetActive()
  local sel = take and ed and r.MIDIEditor_GetTake(ed) == take and r.MIDI_EnumSelNotes(take, -1) ~= -1
  head(count == 0 and "OPERATORS" or ("OPERATORS (%s%d %s)"):format(sel and "" or "ALL ", count, count == 1 and "NOTE" or "NOTES"), true)
  local cx, cy = r.ImGui_GetCursorPos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x - 2, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##pin", 16, 16) then
    U.ops_pin = not U.ops_pin
    r.SetExtState(U.EXT, "ops_pin", U.ops_pin and "1" or "0", true)
  end
  local hov = r.ImGui_IsItemHovered(ctx)
  local dl, col = r.ImGui_GetWindowDrawList(ctx), U.ops_pin and C.accent or hov and C.text or C.dim
  r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 5, x + 9, y + 10, col, 1)
  r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 10, x + 11, y + 12, col)
  r.ImGui_DrawList_AddLine(dl, x + 6, y + 12, x + 6, y + 17, col, 1.4)
  if hov then r.ImGui_SetTooltip(ctx, U.ops_pin and "Pinned: stays in front of other windows. Click: let go" or "Click: keep it in front of other windows") end
  r.ImGui_SetCursorPos(ctx, cx, cy)
  r.ImGui_Dummy(ctx, 0, 0)
end
-- what it works on: the take in the MIDI editor, else the first selected MIDI item
function U.ops_take()
  local ed = r.MIDIEditor_GetActive()
  local take = ed and r.MIDIEditor_GetTake(ed)
  if take and r.ValidatePtr2(0, take, "MediaItem_Take*") then return take end
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    take = r.GetActiveTake(r.GetSelectedMediaItem(0, i))
    if take and r.TakeIsMIDI(take) then return take end
  end
end
-- a moment after the last click the keyboard goes back to the MIDI editor (or the arrange), so its
-- shortcuts and Space keep working. Not while typing or in a menu, and not for a loose window (it would
-- go behind the editor)
function U.ops_focus()
  if r.ImGui_IsAnyMouseDown(ctx) or r.ImGui_IsAnyItemActive(ctx) or r.ImGui_GetKeyMods(ctx) ~= 0
    or r.ImGui_IsPopupOpen(ctx, "", r.ImGui_PopupFlags_AnyPopup()) then
    U.ops_busy = r.time_precise()
    return
  end
  if r.time_precise() - (U.ops_busy or 0) < 0.6 or not (U.ops_pin or r.ImGui_IsWindowDocked(ctx))
    or not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_AnyWindow()) then return end
  U.ops_busy = r.time_precise()
  local ed = r.MIDIEditor_GetActive()
  if not ed then
    r.SetCursorContext(r.GetCursorContext2(true) == 0 and 0 or 1)
    local f = r.JS_Window_SetFocus and r.JS_Window_GetFocus()
    local arr = f and r.JS_Window_GetClassName(f) == "reaper_imgui_context" and r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000)
    if arr then                                      -- (that did not reach the arrange: with js)
      r.JS_Window_SetForeground(r.GetMainHwnd())
      r.JS_Window_SetFocus(arr)
    end
    return
  end
  if not r.JS_Window_SetFocus then return end
  local root = ed
  for _ = 1, 16 do
    local up = r.JS_Window_GetParent(root)
    if not up or not r.JS_Window_IsChild(up, root) then break end
    root = up
  end
  r.JS_Window_SetForeground(root)
  r.JS_Window_SetFocus(ed)
end
function U.draw_ops(take)
  local NM = U.NM
  local notes = clip_notes(take)
  if not NM or #notes == 0 then return end
  local map, keys = NM.op_map(take), {}
  local f, mixed, any, csum, fills = nil, {}, false, 0, false
  for _, n in ipairs(notes) do
    local k = ("%.0f:%d:%d"):format(n.s, n.chan, n.pitch)
    keys[k] = true
    local o = map[k]
    any = any or o ~= nil
    o = o or U.op0
    if not o then U.op0 = NM.op_new(); o = U.op0 end
    f = f or o
    csum = csum + o.ch
    fills = fills or o.occ >= 9
    for _, p in ipairs({ "occ", "rl", "rs", "rp", "cu", "ve", "on" }) do if o[p] ~= f[p] then mixed[p] = true end end
  end
  if U.OPS then U.ops_head(take, #notes)
  else
    local hx, hy = r.ImGui_GetCursorScreenPos(ctx)
    local hw = r.ImGui_GetContentRegionAvail(ctx)
    head("OPERATORS")
    U.ops_key(hx + hw - 18, hy + 6)
  end
  local function edit_ops(fn, done)
    r.PreventUIRefresh(1)
    local tr = NM.op_track(take)
    if not NM.op_dev(tr) then                        -- (the device goes on the track with it: one undo step)
      r.Undo_BeginBlock2(0)
      NM.op_edit(take, keys, fn)
      r.Undo_EndBlock2(0, "Inspector: note operators", -1)
    else NM.op_edit(take, keys, fn) end
    r.PreventUIRefresh(-1)
    if done then notes_undo(take, done) end
  end
  local function tip(s) if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, s) end end
  -- the key at the left of each: off for now, what is set stays
  local function power(bit, w)
    local on = f.on & bit ~= 0
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    if key("opon" .. bit, "", false, 18, ROW_H) then
      edit_ops(function(o) o.on = on and o.on & ~bit or o.on | bit end, "note operators")
    end
    tip(on and "Click: off for now (the settings stay)" or "Off for now. Click: on again")
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 9, y + ROW_H / 2, 3.5, on and C.accent or 0x5A5A5AFF, 12)
    r.ImGui_SameLine(ctx, 0, 2)
    return math.max(1, w - 20), on
  end
  local DIM = 0x707070FF

  row("Chance", function(w)
    w = power(1, w)
    local avg = csum / #notes
    local t, moved, done = vbox("opch", avg / 100, ("%.0f %%"):format(avg), { w = w, default = 1,
      parse = function(s) local v = num(s); return v and v / 100 end })
    if moved and t ~= avg / 100 then
      local d = t * 100 - avg
      edit_ops(function(o) o.ch = math.max(0, math.min(100, o.ch + d)) end)
    end
    if done then notes_undo(take, "note chance") end
    tip("How often these notes play. Right-click: always")
  end)
  row("Repeats", function(w)
    w = power(2, w)
    local half = math.floor((w - 4) / 2)
    local txt = mixed.rp and "(mixed)" or NM.op_rtext(f.rp)
    local st, typed, _, done = dragbox("oprp", txt, { w = half, step_px = 8, edit_text = NM.op_rtext(f.rp) })
    local km = r.ImGui_GetKeyMods(ctx)
    local wn = U.wheel()
    if wn ~= 0 then st, done = st + wn, true end
    if st ~= 0 then edit_ops(function(o) o.rp = NM.op_rep(o.rp, st) end) end
    local v = typed and NM.op_rparse(typed)
    if v then edit_ops(function(o) o.rp = v end) end
    if done then notes_undo(take, "note repeats") end
    if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##oprpm") end
    tip("Drag up: the note in 2, 3, 4 ... pieces. Drag down: a hit every 1/2, 1/3, 1/4 ... note.\nDouble-click: type 5 or 1/16. Right-click: the usual ones")
    if r.ImGui_BeginPopup(ctx, "##oprpm") then
      for _, q in ipairs({ 1, -4, -6, -8, -12, -16, -24, -32, 2, 3, 4, 6, 8 }) do
        if q == 2 then r.ImGui_Separator(ctx) end
        if r.ImGui_Selectable(ctx, (q > 1 and q .. " pieces" or NM.op_rtext(q)) .. "##oprp" .. q, q == f.rp) then
          edit_ops(function(o) o.rp = q end, "note repeats")
        end
      end
      r.ImGui_EndPopup(ctx)
    end
    r.ImGui_SameLine(ctx, 0, 4)
    local t, moved, done2 = vbox("opcu", (f.cu + 1) / 2, ("%+.0f %%"):format(f.cu * 100), { w = w - half - 4, default = 0.5, centred = true,
      parse = function(s) local x = num(s); return x and (x / 100 + 1) / 2 end })
    if moved then edit_ops(function(o) o.cu = math.floor((t * 2 - 1) * 100 + 0.5) / 100 end) end
    if done2 then notes_undo(take, "note repeats") end
    tip("Curve of the repeats: to the left they are closer together at the start,\nto the right at the end. Right-click: even")
  end)
  row("Rep. vel", function(w)
    r.ImGui_Dummy(ctx, 18, ROW_H)
    r.ImGui_SameLine(ctx, 0, 2)
    local t, moved, done = vbox("opve", (f.ve + 1) / 2, ("%+.0f %%"):format(f.ve * 100), { w = math.max(1, w - 20), default = 0.5, centred = true,
      parse = function(s) local x = num(s); return x and (x / 100 + 1) / 2 end })
    if moved then edit_ops(function(o) o.ve = math.floor((t * 2 - 1) * 100 + 0.5) / 100 end) end
    if done then notes_undo(take, "note repeats") end
    tip("Where the velocity of the repeats goes: louder (+) or softer (-) towards the end. Right-click: the same")
  end)
  row("Occurrence", function(w)
    w = power(4, w)
    local function set(v) edit_ops(function(o) o.occ = v end, "note occurrence") end
    combo_box("opocc", mixed.occ and "(mixed)" or NM.OCC[f.occ], w, function()
      for q = 0, #NM.OCC do
        if r.ImGui_Selectable(ctx, NM.OCC[q] .. "##opocc" .. q, q == f.occ and not mixed.occ) then set(q) end
      end
    end, function(d) set(math.max(0, math.min(#NM.OCC, f.occ + d))) end)
    tip("When the notes play: in the clip's first round or not in that one, only when the note before them\ndid (or did not) play, or only with Fill on (or off)")
  end)
  row("Recurrence", function(w)
    w = power(8, w)
    local st, typed, _, done = dragbox("oprl", mixed.rl and "(mixed)" or f.rl > 1 and f.rl .. " rounds" or "Off", { w = w, step_px = 14, edit_text = tostring(f.rl) })
    local wn = U.wheel()
    if wn ~= 0 then st, done = st + wn, true end
    local v = typed and num(typed)
    if st ~= 0 or v then
      edit_ops(function(o)
        o.rl = math.max(1, math.min(8, v and math.floor(v) or o.rl + st))
        if o.rs & ((1 << o.rl) - 1) == 0 then o.rs = 255 end
      end)
    end
    if done then notes_undo(take, "note recurrence") end
    tip("Over how many rounds of the clip the notes count (drag, 1 to 8).\nBelow it: in which of those rounds they play")
  end)
  if f.rl > 1 then
    row("", function(w)
      r.ImGui_Dummy(ctx, 18, ROW_H)
      w = math.max(1, w - 20)
      local kw = math.max(4, (w - (f.rl - 1)) / f.rl)
      for q = 1, f.rl do
        r.ImGui_SameLine(ctx, 0, q == 1 and 2 or 1)
        local on = f.rs & (1 << (q - 1)) ~= 0
        if key("oprs" .. q, tostring(q), on, kw, ROW_H) then
          edit_ops(function(o) o.rs = on and o.rs & ~(1 << (q - 1)) or o.rs | (1 << (q - 1)) end, "note recurrence")
        end
        tip("Round " .. q .. " of every " .. f.rl .. ": " .. (on and "plays" or "rests"))
      end
    end)
  end
  local tr = NM.op_track(take)
  local dev = NM.op_dev(tr)
  if any and not dev then                            -- (copied to a track without the device)
    r.ImGui_Dummy(ctx, 0, 2)
    if button("opadd", "Switch on for this track") then
      r.Undo_BeginBlock2(0)
      NM.op_add(tr)
      r.Undo_EndBlock2(0, "Inspector: note operators on this track", -1)
    end
    tip("These notes have operators, but the track has no TK Bit Note Mod to play them")
  elseif any then
    local dice = NM.op_par(tr, dev, "Dice")
    row("Play", function(w)
      local kw = math.floor((w - 2) / 2)
      local on = NM.st.ofill and true or false
      if key("opfill", "Fill", on, kw, ROW_H) then NM.op_fill(not on) end
      tip("Fill on or off, for the notes whose Occurrence is Fill on / Fill off, on every track" .. (fills and "" or "\n(none of these notes has that now)"))
      r.ImGui_SameLine(ctx, 0, 2)
      local nw = dice and r.TrackFX_GetParam(tr, dev, dice) >= 0.5
      if key("opdice", "New dice", nw, w - kw - 2, ROW_H) and dice then
        r.TrackFX_SetParam(tr, dev, dice, nw and 0 or 1)
        undo("dice")
      end
      tip("Chance on this track. Off: every play gives the same result, and a render is what you heard.\nOn: it falls differently each time you press play")
    end)
  end
end

---------------------------------------------------------------- expressions
-- Bitwig's EXPRESSIONS block, with the one REAPER has per note: Pressure = polyphonic
-- aftertouch (0xA0, its own lane in the MIDI editor). A note's pressure is the first poly
-- aftertouch event for its key and channel from its start to its end; none counts as 0.
-- Dragging moves every note's pressure by the same amount (a note without one gets an
-- event at its start). Only instruments that respond to poly aftertouch will be heard.
local function pressure_map(take)
  local map = {}
  local _, _, ccs = r.MIDI_CountEvts(take)
  for i = 0, ccs - 1 do
    local _, _, _, ppq, chanmsg, chan, msg2, msg3 = r.MIDI_GetCC(take, i)
    if chanmsg == 0xA0 then
      local k = chan * 128 + msg2
      map[k] = map[k] or {}
      map[k][#map[k] + 1] = { i = i, ppq = ppq, val = msg3 }
    end
  end
  return map
end

local function note_pressure(map, n)
  local best
  for _, e in ipairs(map[n.chan * 128 + n.pitch] or {}) do
    if e.ppq >= n.s and e.ppq < n.e and (not best or e.ppq < best.ppq) then best = e end
  end
  return best
end

local function draw_expressions(take)
  local notes = clip_notes(take)
  if #notes == 0 then return end
  head("EXPRESSIONS")
  local map = pressure_map(take)
  local sum = 0
  for _, n in ipairs(notes) do
    local e = note_pressure(map, n)
    sum = sum + (e and e.val or 0)
  end
  local avg = sum / #notes
  row("Pressure", function()
    local t, moved, done = vbox("npress", avg / 127, string.format("%.2f %%", avg / 127 * 100), {
      default = 0, step = 1 / 127, whole = true, parse = function(sx) local v = num(sx); return v and v / 100 end })
    if moved then
      local d = t * 127 - avg
      local inserts = {}
      for _, n in ipairs(notes) do
        local e = note_pressure(map, n)
        local v = math.max(0, math.min(127, math.floor((e and e.val or 0) + d + 0.5)))
        if e then
          local _, sel, mute, ppq, chanmsg, chan, msg2 = r.MIDI_GetCC(take, e.i)
          r.MIDI_SetCC(take, e.i, sel, mute, ppq, chanmsg, chan, msg2, v, true)
        elseif v > 0 then
          inserts[#inserts + 1] = { n.s, n.chan, n.pitch, v }
        end
      end
      -- new events last, so the indices above stayed valid while setting
      for _, ins in ipairs(inserts) do r.MIDI_InsertCC(take, false, false, ins[1], 0xA0, ins[2], ins[3], ins[4]) end
      r.MIDI_Sort(take)
    end
    if done then notes_undo(take, "note pressure") end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Polyphonic aftertouch per note; heard only with instruments that respond to it")
    end
  end)
end

---------------------------------------------------------------- footer
-- Bitwig's window footer keys, here at the foot of the inspector: browser, project, studio
-- I/O, keyboard. Each opens REAPER's nearest window (Studio: Bit's own panel) and is orange while
-- that is open.
local FOOT_H = 30
U.STUDIO = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Studio.lua"
if not r.file_exists(U.STUDIO) then U.STUDIO = nil end
function U.studio_open()
  return r.time_precise() - (tonumber(r.GetExtState(U.EXT, "studio_open")) or -9) < 1.5
end
-- Studio opens as a tab beside the inspector when that is docked; open behind it, it comes to the front
function U.studio_run()
  if not TKBIT_HOST then
    local dock = r.ImGui_IsWindowDocked(ctx) and tostring(r.ImGui_GetWindowDockID(ctx)) or ""
    r.SetExtState(U.EXT, "studio_dock", dock, false)
    -- in the same docker as this panel, which you just clicked: so it is the tab behind. A tab only
    -- comes to the front when it is new: it closes here and opens again (U.studio_poll)
    if dock ~= "" and U.studio_open() and r.GetExtState(U.EXT, "studio_in") == dock then
      U.studio_again = r.time_precise()
    end
  end
  local cmd = r.AddRemoveReaScript(true, 0, U.STUDIO, true)
  if cmd and cmd > 0 then r.Main_OnCommand(cmd, 0) end
end
local FOOTER = {
  { "browser", 50124, "Browser (Media Explorer)" },           -- Media explorer: Show/hide
  { "project", 40021, "Project settings" },                   -- File: Project settings
  { "studio", 40251, "Studio: monitors, master, solo, metronome, count-in and pre-roll" },   -- (or REAPER's routing matrix)
  { "hand", nil, "(not used yet)" },
  { "sep" },
  { "keys", 40377, "Keyboard (virtual MIDI keyboard)" },      -- View: Show virtual MIDI keyboard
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

function U.studio_poll()
  if not U.studio_again then return end
  if r.time_precise() - U.studio_again > 3 then U.studio_again = nil
  elseif not U.studio_open() then
    U.studio_again = nil
    U.studio_run()
  end
end

local function footer()
  U.studio_poll()                                  -- (inside the window: it asks where that is docked)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  r.ImGui_DrawList_AddLine(dl, x - 10, y, x + w + 10, y, C.line, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y + 5)
  for i, f in ipairs(FOOTER) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 6) end
    local bx, by = r.ImGui_GetCursorScreenPos(ctx)
    if f[1] == "sep" then
      r.ImGui_Dummy(ctx, 2, 20)
      r.ImGui_DrawList_AddLine(dl, bx + 1, by + 3, bx + 1, by + 17, 0x5A5A5AFF, 1)
    else
      local own = f[1] == "studio" and U.STUDIO
      if r.ImGui_InvisibleButton(ctx, "##foot" .. i, 20, 20) and f[2] then
        if own then U.studio_run() else r.Main_OnCommand(f[2], 0) end
      end
      local hov = r.ImGui_IsItemHovered(ctx)
      local on
      if own then on = U.studio_open() else on = f[2] and r.GetToggleCommandState(f[2]) == 1 end
      foot_icon(dl, f[1], bx + 2, by + 2, on and C.accent or (hov and 0xFFFFFFFF or 0xC4C4C4FF))
      if hov then r.ImGui_SetTooltip(ctx, f[3]) end
    end
  end
end

---------------------------------------------------------------- automation lane / point
-- Bitwig's AUTOMATION LANE (the selected envelope) at the top and its POINT block (the
-- selected points) at the bottom. Bitwig shows these in two panels; here they share one,
-- laid out as a note clip with its NOTES.
local E = { cache = {} }
E.SHAPES = { "Linear", "Hold", "Slow Start/End", "Fast Start", "Fast End", "Bezier" }
E.MODES = { [0] = "Trim/Read", "Read", "Touch", "Write", "Latch", "Latch Preview" }

local function clamp01(t) return math.max(0, math.min(1, t)) end

-- REAPER's own text for an envelope value ("-2.20 dB", "35%L", "120.00 BPM", ...)
function E.format(env, v)
  local ok, s = pcall(r.Envelope_FormatValue, env, v)
  if ok and type(s) == "string" and s ~= "" then return s end
  return string.format("%.2f", v)
end

-- what the lane is: its name, its owner (FX or the mixer, and the track or clip), how a
-- value maps to the 0..1 of a value box, and the lane's own state from its chunk
function E.build(env)
  local _, name = r.GetEnvelopeName(env)
  local K = { name = name, base = 0 }
  local take, tfx, tpar = r.Envelope_GetParentTake(env)
  local owner
  if take then
    K.take = take
    K.base = r.GetMediaItemInfo_Value(r.GetMediaItemTake_Item(take), "D_POSITION")
    if tfx and tfx >= 0 then
      owner = select(2, r.TakeFX_GetFXName(take, tfx))
      local _, lo, hi = r.TakeFX_GetParamEx(take, tfx, tpar)
      K.lo, K.hi = lo, hi
    else
      owner = "Clip"
    end
    owner = owner .. "  \u{00B7}  " .. select(2, r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false))
  else
    local tr, fx, par = r.Envelope_GetParentTrack(env)
    if tr then
      K.track = tr
      if fx and fx >= 0 then
        owner = select(2, r.TrackFX_GetFXName(tr, fx))
        local _, lo, hi = r.TrackFX_GetParamEx(tr, fx, par)
        K.lo, K.hi = lo, hi
      else
        owner = "Mixer"
      end
      owner = owner .. "  \u{00B7}  " .. select(2, r.GetTrackName(tr))
    end
  end
  K.owner = owner or ""

  -- (what it is, from its own state: a language pack translates the names)
  local _, chunk = r.GetEnvelopeStateChunk(env, "", false)
  local tag = chunk:match("^%s*<(%S+)") or ""
  if K.lo and K.hi and K.hi > K.lo then                      -- an FX parameter: its range
    K.to_t = function(v) return (v - K.lo) / (K.hi - K.lo) end
    K.from_t = function(t) return K.lo + t * (K.hi - K.lo) end
    K.parse = function(s) local n = num(s); return n and (n - K.lo) / (K.hi - K.lo) end
  elseif tag:find("VOLENV") then                             -- volume: the fader's mapping
    local m = r.GetEnvelopeScalingMode(env)
    K.to_t = function(v) return amp_to_t(r.ScaleFromEnvelopeMode(m, v)) end
    K.from_t = function(t) return r.ScaleToEnvelopeMode(m, t_to_amp(t)) end
    K.text = function(v) return amp_db(r.ScaleFromEnvelopeMode(m, v)) end
    K.parse, K.def = parse_db, amp_to_t(1)
  elseif tag:find("PANENV") or tag:find("WIDTHENV") then     -- -1 .. 1 (pan may run reversed)
    local pan = tag:find("PANENV") ~= nil
    local inv = (pan and not E.format(env, 1):upper():find("R")) and -1 or 1
    K.to_t = function(v) return (v * inv + 1) / 2 end
    K.from_t = function(t) return (t * 2 - 1) * inv end
    K.parse = pan and parse_pan or function(s) local n = num(s); return n and (n / 100 + 1) / 2 end
    K.def = 0.5
  else                                                       -- tempo, pitch, mute, ...: the
    local lo, hi = 0, 1                                      -- points' range, with room
    for i = 0, r.CountEnvelopePoints(env) - 1 do
      local _, _, v = r.GetEnvelopePoint(env, i)
      lo, hi = math.min(lo, v), math.max(hi, v)
    end
    if lo < 0 then local m = math.max(-lo, hi); lo, hi = -m, m
    elseif hi > 1 then hi = hi * 1.25 end
    K.to_t = function(v) return (v - lo) / (hi - lo) end
    K.from_t = function(t) return lo + t * (hi - lo) end
    K.parse = function(s) local n = num(s); return n and (n - lo) / (hi - lo) end
  end
  K.text = K.text or function(v) return E.format(env, v) end

  K.act = chunk:match("\nACT (%-?%d+)") ~= "0"
  K.vis = chunk:match("\nVIS (%-?%d+)") ~= "0"
  K.arm = chunk:match("\nARM (%-?%d+)") == "1"
  K.defshape = tonumber(chunk:match("\nDEFSHAPE (%-?%d+)") or "0") or 0
  return K
end

-- the lane, rebuilt when the project changed (not while a value is being dragged: the
-- range of a tempo or pitch lane follows its points)
function E.kind(env)
  local c, cc = E.cache, r.GetProjectStateChangeCount(0)
  if c.env ~= env or (c.count ~= cc and not r.ImGui_IsAnyItemActive(ctx)) then
    c = E.build(env)
    c.env, c.count = env, cc
    E.cache = c
  end
  return c
end

-- a field of the lane's chunk: ACT, VIS, ARM, DEFSHAPE
function E.lane_set(env, key_, val)
  local _, chunk = r.GetEnvelopeStateChunk(env, "", false)
  local new, n = chunk:gsub("\n" .. key_ .. " %-?%d+", "\n" .. key_ .. " " .. val, 1)
  if n == 0 then return end
  r.SetEnvelopeStateChunk(env, new, false)
  E.cache = {}
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
end

-- the selected points: the lane's own (ai -1) and those in its automation items
function E.selected(env)
  local list = {}
  for ai = -1, r.CountAutomationItems(env) - 1 do
    for i = 0, r.CountEnvelopePointsEx(env, ai) - 1 do
      local _, time, v, shape, tension, sel = r.GetEnvelopePointEx(env, ai, i)
      if sel then list[#list + 1] = { ai = ai, i = i, time = time, value = v, shape = shape, tension = tension } end
    end
  end
  return list
end

-- the selected automation items (Bitwig's clips on an automation lane)
function E.items(env)
  local list = {}
  for ai = 0, r.CountAutomationItems(env) - 1 do
    if r.GetSetAutomationItemInfo(env, ai, "D_UISEL", 0, false) ~= 0 then list[#list + 1] = ai end
  end
  return list
end

function E.ai_get(env, ai, key_) return r.GetSetAutomationItemInfo(env, ai, key_, 0, false) end
function E.ai_set(env, list, key_, fn)
  for _, ai in ipairs(list) do r.GetSetAutomationItemInfo(env, ai, key_, fn(E.ai_get(env, ai, key_)), true) end
  r.UpdateArrange()
end

-- Bitwig's lane value: a dark bar filled up to the value with an orange edge
function E.bar(t, tip)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local h = ROW_H + 4
  r.ImGui_Dummy(ctx, w, h)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.field, 2)
  local fx = x + 1 + (w - 2) * t
  r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 1, fx, y + h - 1, C.fill)
  r.ImGui_DrawList_AddRectFilled(dl, math.max(x + 1, fx - 2), y + 1, fx, y + h - 1, C.accent)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 1, y + 1, x + 6, y + 1, x + 1, y + 6, C.accent)
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end
end

-- Bitwig's Hold glyph: a little square with the level running on
function E.hold_icon(dl, cx, cy, col)
  r.ImGui_DrawList_AddRect(dl, cx - 9, cy - 2.5, cx - 4, cy + 2.5, col, 0, 0, 1.2)
  r.ImGui_DrawList_AddLine(dl, cx - 4, cy, cx + 9, cy, col, 1.2)
end

function E.changed(env, desc, sort_pts)
  if sort_pts then
    local done_ = {}
    for _, q in ipairs(sort_pts) do
      if not done_[q.ai] then done_[q.ai] = true; r.Envelope_SortPointsEx(env, q.ai) end
    end
  end
  r.UpdateArrange()
  if desc then undo(desc) end
end

local function draw_lane(env)
  local K = E.kind(env)
  head("AUTOMATION LANE", true)
  if U.part("value") then
  r.ImGui_PushFont(ctx, font_bold, 13)
  text_col(C.text, K.name)
  r.ImGui_PopFont(ctx)
  label(K.owner)

  -- the value now: at the edit cursor, or where it plays
  local now = (r.GetPlayState() & 1) == 1 and r.GetPlayPosition() or r.GetCursorPosition()
  local _, v = r.Envelope_Evaluate(env, now - K.base, 44100, 1)
  r.ImGui_Dummy(ctx, 0, 2)
  E.bar(clamp01(K.to_t(v)), K.text(v) .. ((r.GetPlayState() & 1) == 1 and " (playing)" or " (at the edit cursor)"))

  if K.track then
    -- Bitwig's "When parent is edited": REAPER's option to move points with the clips
    r.ImGui_Dummy(ctx, 0, 2)
    label("When clips are moved:")
    local on = r.GetToggleCommandState(40070) == 1     -- Options: Envelope points move with media items
    combo_box("withclips", on and "Points move with them" or "Points stay in place",
      r.ImGui_GetContentRegionAvail(ctx), function()
        if r.ImGui_Selectable(ctx, "Points move with them", on) and not on then r.Main_OnCommand(40070, 0) end
        if r.ImGui_Selectable(ctx, "Points stay in place", not on) and on then r.Main_OnCommand(40070, 0) end
      end)
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "REAPER's option for every lane") end
  end
  end

  if not U.part("settings") then return end
  row("Lane", function()
    local c = toggles("lane", {
      { label = "On", on = K.act }, { label = "Show", on = K.vis }, { label = "Arm", on = K.arm, col = 0xD03030FF },
    })
    if c == 1 then E.lane_set(env, "ACT", K.act and 0 or 1); undo("lane active")
    elseif c == 2 then E.lane_set(env, "VIS", K.vis and 0 or 1); undo("lane visible")
    elseif c == 3 then E.lane_set(env, "ARM", K.arm and 0 or 1); undo("lane armed") end
  end)
  if K.track then
    row("Automation", function(w)
      local m = r.GetTrackAutomationMode(K.track)
      combo_box("automode", E.MODES[m] or "?", w, function()
        for i = 0, 5 do
          if r.ImGui_Selectable(ctx, E.MODES[i], i == m) then
            r.SetTrackAutomationMode(K.track, i); undo("automation mode")
          end
        end
      end)
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "The track's automation mode") end
    end)
  end
  row("New Points", function(w)
    combo_box("defshape", E.SHAPES[K.defshape + 1] or "?", w, function()
      for i = 0, 5 do
        if r.ImGui_Selectable(ctx, E.SHAPES[i + 1], i == K.defshape) then
          E.lane_set(env, "DEFSHAPE", i); undo("lane point shape")
        end
      end
    end)
  end)
  row("Points", function() tbox(tostring(r.CountEnvelopePoints(env)), C.text) end)
end

-- the selected automation items: Bitwig's clip rows for them, plus REAPER's own
-- baseline / amplitude and the pool they share points with
local function draw_ai(env, list)
  local a = list[1]
  head(#list > 1 and ("AUTOMATION ITEMS (" .. #list .. ")") or "AUTOMATION ITEM")
  local pos, len = E.ai_get(env, a, "D_POSITION"), E.ai_get(env, a, "D_LENGTH")
  local step = function() return shift_down() and 0.0625 or 0.25 end
  row("Position", function()
    local steps, typed, _, done = dragbox("aipos", r.format_timestr_pos(pos, "", 2))
    local d
    if steps ~= 0 then d = move_beats(pos, steps * step()) - pos end
    local t = typed and r.parse_timestr_pos(typed, 2)
    if t then d = t - pos end
    if d and d ~= 0 then E.ai_set(env, list, "D_POSITION", function(p) return math.max(0, p + d) end) end
    if done or t then undo("automation item position") end
  end)
  row("Length", function()
    local steps, typed, _, done = dragbox("ailen", r.format_timestr_len(len, "", pos, 2))
    local l
    if steps ~= 0 then l = math.max(0.01, move_beats(pos + len, steps * step()) - pos) end
    local tl = typed and r.parse_timestr_len(typed, pos, 2)
    if tl and tl > 0 then l = tl end
    if l then E.ai_set(env, list, "D_LENGTH", function() return l end) end
    if done or tl then undo("automation item length") end
  end)
  local loop = E.ai_get(env, a, "D_LOOPSRC") ~= 0
  row("Looping", function()
    if tkey("ailoop", loop_icon, loop) then
      E.ai_set(env, list, "D_LOOPSRC", function() return loop and 0 or 1 end); undo("automation item loop")
    end
  end)
  row("Rate", function()
    local rate = E.ai_get(env, a, "D_PLAYRATE")
    local steps, typed, reset, done = dragbox("airate", string.format("%.2fx", rate),
      { tick = true, step_px = 3, can_reset = true, edit_text = string.format("%.2f", rate) })
    local nr
    if steps ~= 0 then nr = rate + steps * (shift_down() and 0.01 or 0.05) end
    if typed then nr = num(typed) end
    if reset then nr = 1 end
    if nr then E.ai_set(env, list, "D_PLAYRATE", function() return math.max(0.01, nr) end) end
    if done or typed then undo("automation item rate") end
  end)

  sep()
  row("Baseline", function()
    local b = E.ai_get(env, a, "D_BASELINE")
    local t, moved, done = vbox("aibase", b, string.format("%.0f %%", b * 100), {
      default = 0.5, parse = function(s) local n = num(s); return n and n / 100 end,
    })
    if moved then E.ai_set(env, list, "D_BASELINE", function() return t end) end
    if done then undo("automation item baseline") end
  end)
  row("Amplitude", function()
    local am = E.ai_get(env, a, "D_AMPLITUDE")
    local t, moved, done = vbox("aiamp", (am + 1) / 2, string.format("%.0f %%", am * 100), {
      default = 1, parse = function(s) local n = num(s); return n and (n / 100 + 1) / 2 end,
    })
    if moved then E.ai_set(env, list, "D_AMPLITUDE", function() return t * 2 - 1 end) end
    if done then undo("automation item amplitude") end
  end)
  row("Pool", function()
    tbox(string.format("%d", math.floor(E.ai_get(env, a, "D_POOL_ID"))), C.text)
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Items in the same pool share their points") end
  end)
end

local function draw_points(env, pts)
  local K = E.kind(env)
  local p = pts[1]
  head(#pts > 1 and ("POINTS (" .. #pts .. ")") or "POINT")

  row("Position", function()
    local abs = K.base + p.time
    local steps, typed, _, done = dragbox("ppos", r.format_timestr_pos(abs, "", 2))
    local d
    if steps ~= 0 then d = move_beats(abs, steps * (shift_down() and 0.0625 or 0.25)) - abs end
    local t = typed and r.parse_timestr_pos(typed, 2)
    if t then d = t - abs end
    if d and d ~= 0 then
      for _, q in ipairs(pts) do r.SetEnvelopePointEx(env, q.ai, q.i, math.max(0, q.time + d), nil, nil, nil, nil, true) end
      E.changed(env, nil, pts)
    end
    if done or t then undo("point position") end
  end)

  row("Value", function()
    local t0 = clamp01(K.to_t(p.value))
    local t, moved, done = vbox("pval", t0, K.text(p.value), { parse = K.parse, default = K.def })
    if moved then
      local dt = t - t0
      for _, q in ipairs(pts) do
        local v = (q == p or #pts == 1) and K.from_t(t) or K.from_t(clamp01(K.to_t(q.value) + dt))
        r.SetEnvelopePointEx(env, q.ai, q.i, nil, v, nil, nil, nil, true)
      end
      E.changed(env)
    end
    if done then undo("point value") end
  end)

  -- Curvature: REAPER's bezier tension (a point that is not bezier becomes one)
  row("Curvature", function()
    local t0 = (p.tension + 1) / 2
    local t, moved, done = vbox("pcurve", t0, string.format("%.2f %%", p.tension * 100), {
      default = 0.5, parse = function(s) local n = num(s); return n and (n / 100 + 1) / 2 end,
    })
    if moved then
      for _, q in ipairs(pts) do r.SetEnvelopePointEx(env, q.ai, q.i, nil, nil, 5, t * 2 - 1, nil, true) end
      E.changed(env)
    end
    if done then undo("point curvature") end
  end)

  local hold = p.shape == 1
  row("Hold", function()
    if tkey("phold", E.hold_icon, hold) then
      for _, q in ipairs(pts) do r.SetEnvelopePointEx(env, q.ai, q.i, nil, nil, hold and 0 or 1, nil, nil, true) end
      E.changed(env, "point hold")
    end
  end)
  row("Shape", function(w)
    combo_box("pshape", E.SHAPES[p.shape + 1] or "?", w, function()
      for i = 0, 5 do
        if r.ImGui_Selectable(ctx, E.SHAPES[i + 1], i == p.shape) then
          for _, q in ipairs(pts) do r.SetEnvelopePointEx(env, q.ai, q.i, nil, nil, i, nil, nil, true) end
          E.changed(env, "point shape")
        end
      end
    end)
  end)
end

---------------------------------------------------------------- time range
-- Bitwig's TIME RANGE, shown when nothing is selected: REAPER's time selection (From / To
-- editable, as the clip's position), or the edit cursor in both when there is none
local function draw_time_range()
  head("TIME RANGE", true)
  local s, e = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  local none = e <= s
  if none then s = r.GetCursorPosition(); e = s end
  local function set(ns, ne)
    if ne < ns then ns, ne = ne, ns end
    r.GetSet_LoopTimeRange2(0, true, false, math.max(0, ns), math.max(0, ne), false)
  end
  local step = function() return shift_down() and 0.0625 or 0.25 end
  row("From", function()
    local steps, typed = dragbox("trfrom", r.format_timestr_pos(s, "", 2))
    if steps ~= 0 then set(move_beats(s, steps * step()), e) end
    local t = typed and r.parse_timestr_pos(typed, 2)
    if t then set(t, e) end
  end)
  row("To", function()
    local steps, typed = dragbox("trto", r.format_timestr_pos(e, "", 2))
    if steps ~= 0 then set(s, move_beats(e, steps * step())) end
    local t = typed and r.parse_timestr_pos(typed, 2)
    if t then set(s, t) end
  end)
  -- the length as plain text, no box (Bitwig's)
  row("Time", function(w)
    local t = string.format("%.3f s", e - s)
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + w - tw - 6)
    r.ImGui_AlignTextToFramePadding(ctx)
    text_col(C.label, t)
  end)
end

-- "No item selected" in the middle of the empty part under the blocks, as Bitwig's
local function nothing_selected()
  local w, h = r.ImGui_GetContentRegionAvail(ctx)
  local text = "No item selected"
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  local x, y = r.ImGui_GetCursorPos(ctx)
  r.ImGui_SetCursorPos(ctx, x + math.max(0, (w - tw) / 2), y + math.max(0, h * 0.75 - th / 2))
  text_col(C.label, text)
end

---------------------------------------------------------------- what to show
-- the selected track only: with none selected the inspector shows the time range
local function current_track()
  return r.GetSelectedTrack2(0, 0, true)
end

local function follow_selection()
  local c = r.GetCursorContext2(true)
  if c ~= last_context then
    last_context = c
    -- the arrange area: its clips, or the time range when a click there left none selected
    if c == 1 then mode = "clip"
    elseif c == 2 and r.GetSelectedEnvelope(0) then mode = "env"
    elseif c == 0 then mode = "track" end
  end
end

-- every colour ImGui would otherwise draw in its own blue: the floating window's title
-- bar, the resize corner, field hovers, text selection, scrollbars, separators
local STYLE = {
  { r.ImGui_Col_WindowBg, C.empty }, { r.ImGui_Col_ChildBg, 0x00000000 }, { r.ImGui_Col_Text, C.text }, { r.ImGui_Col_Border, C.line },
  { r.ImGui_Col_TitleBg, 0x161616FF }, { r.ImGui_Col_TitleBgActive, 0x262626FF },
  { r.ImGui_Col_TitleBgCollapsed, 0x161616FF },
  { r.ImGui_Col_Button, C.seg }, { r.ImGui_Col_ButtonHovered, C.seg_hi }, { r.ImGui_Col_ButtonActive, C.field },
  { r.ImGui_Col_FrameBg, C.field }, { r.ImGui_Col_FrameBgHovered, 0x1A1A1AFF }, { r.ImGui_Col_FrameBgActive, 0x222222FF },
  { r.ImGui_Col_Header, C.fill }, { r.ImGui_Col_HeaderHovered, 0x2A2A2AFF }, { r.ImGui_Col_HeaderActive, 0x333333FF },
  { r.ImGui_Col_PopupBg, C.field }, { r.ImGui_Col_TextSelectedBg, 0x56220299 },
  { r.ImGui_Col_ResizeGrip, 0x00000000 }, { r.ImGui_Col_ResizeGripHovered, C.accent },
  { r.ImGui_Col_ResizeGripActive, C.accent },
  { r.ImGui_Col_ScrollbarBg, 0x00000000 }, { r.ImGui_Col_ScrollbarGrab, 0x3A3A3AFF },
  { r.ImGui_Col_ScrollbarGrabHovered, 0x4A4A4AFF }, { r.ImGui_Col_ScrollbarGrabActive, C.accent },
  { r.ImGui_Col_Separator, C.line }, { r.ImGui_Col_CheckMark, C.accent },
  { r.ImGui_Col_NavHighlight or r.ImGui_Col_NavCursor, C.accent },   -- renamed in ReaImGui 0.10
}
for i = #STYLE, 1, -1 do                 -- only what this ReaImGui has
  if not STYLE[i][1] then table.remove(STYLE, i) end
end

local beat_at = 0
-- Bit's colours for the other TK scripts, kept right while this window is open
local PAL
do
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Palette.lua"
  local ok, p = pcall(dofile, file)
  if ok and type(p) == "table" then PAL = p end
end

-- Studio view (TK_Theme_Bit_Studio_Inspector.lua): this inspector as Studio Pro's, for TK Theme Pro
if not U.OPS then
  local dir = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
  local nok, nt = pcall(dofile, dir .. "TK_Theme_Bit_Notes.lua")      -- (a track's notes)
  if nok and type(nt) == "table" then U.NT = nt end
  local ok, v = pcall(dofile, dir .. "TK_Theme_Bit_Studio_Inspector.lua")
  if ok and type(v) == "table" and v.init({
    ctx = ctx, font = font, bold = font_bold, C = C, U = U, E = E, dir = dir, host = TKBIT_HOST, FOOTER = FOOTER,
    row = row, vbox = vbox, dragbox = dragbox, key = key, combo_box = combo_box, tkey = tkey, block = block, undo = undo,
    amp_db = amp_db, amp_to_t = amp_to_t, t_to_amp = t_to_amp, parse_db = parse_db, fxmove = fxmove,
    colour_block = colour_block, native_rgb = native_rgb, rgb_native = rgb_native, save_chain = save_chain,
    for_items = for_items, draw_clip = draw_clip, draw_audio_event = draw_audio_event, draw_notes = draw_notes,
    draw_expressions = draw_expressions, draw_lane = draw_lane, draw_ai = draw_ai, draw_points = draw_points,
    draw_time_range = draw_time_range,
    close = function() want_close = true end, dock = function(v2) dock_to = v2 end }) then U.SI = v end
end

local function loop()
  if PAL then PAL.watch() end
  local now = r.time_precise()          -- heartbeat for Clip Edit (see below)
  if now - beat_at > 0.5 then
    beat_at = now
    r.SetExtState("TK Theme Bit", "inspector_open", string.format("%.3f", now), false)
  end
  follow_selection()
  U.pick_poll()
  if U.KEY then U.KEY.watch() end
  if U.GR then U.GR.watch() end
  if U.NM then U.NM.op_push() end
  r.ImGui_PushFont(ctx, font, 13)
  for _, c in ipairs(STYLE) do r.ImGui_PushStyleColor(ctx, c[1](), c[2]) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 3, 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
  r.ImGui_SetNextWindowSize(ctx, 240, 640, r.ImGui_Cond_FirstUseEver())
  if dock_to then
    r.ImGui_SetNextWindowDockID(ctx, dock_to)
    dock_to = nil
  end
  -- no ImGui title bar (its blue): docked, REAPER's docker tab names it; floating, it moves
  -- by any empty spot, and the cross at the top right closes it
  local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar()
  local studio = U.SI and U.SI.on()
  if studio then flags = flags | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() end
  local visible, open = r.ImGui_Begin(ctx, "Inspector", true, flags)
  if visible and studio then
    U.docked = r.ImGui_IsWindowDocked(ctx)
    U.SI.frame({ item = mode == "clip" and r.GetSelectedMediaItem(0, 0), env = mode == "env" and r.GetSelectedEnvelope(0) })
    U.menu()
    U.wheel_frame()
    r.ImGui_End(ctx)
  elseif visible then
    U.docked = r.ImGui_IsWindowDocked(ctx)
    -- the panel scrolls; the footer stays at the bottom. As Bitwig: the selection's block
    -- at the top, its contents (NOTES / AUDIO EVENT) as a block at the bottom
    if r.ImGui_BeginChild(ctx, "##body", 0, -FOOT_H, 0, U.whold and r.ImGui_WindowFlags_NoScrollWithMouse() or 0) then
      local item = mode == "clip" and r.GetSelectedMediaItem(0, 0)
      local tr = mode == "track" and current_track()
      local env = mode == "env" and r.GetSelectedEnvelope(0)
      local take = item and r.GetActiveTake(item)
      local midi = take and r.TakeIsMIDI(take)
      U.ctx_key = (mode == "env" and "env") or (item and (midi and "midi" or "audio")) or (tr and "track") or "range"
      block("##main", function()
        if mode == "env" then
          if env then draw_lane(env) else label("No automation lane selected.") end
        elseif mode == "clip" and item then draw_clip(item)
        elseif mode == "track" and tr then draw_track(tr)
        else draw_time_range() end       -- nothing selected: Bitwig's TIME RANGE
      end)
      local range_only = (mode == "clip" and not item) or (mode == "track" and not tr)
      local ais = env and U.on("ai") and E.items(env)
      if ais and #ais > 0 then block("##ai", function() draw_ai(env, ais) end) end
      if take and U.on("fx") then block("##itemfx", function() U.draw_fx(take) end) end
      if #U.actions[U.ctx_key] > 0 or (U.pick and U.pick.key == U.ctx_key) then
        block("##actions", U.draw_actions)
      end
      local pts = env and U.on("points") and E.selected(env)
      if pts and #pts == 0 then pts = nil end
      local bottom = pts or (take and (midi and (U.on("notes") or U.on("expr") or U.NM and U.on("ops")) and select(2, r.MIDI_CountEvts(take)) > 0)
        or (take and not midi and U.on("event")))
      if bottom then
        local _, avail_h = r.ImGui_GetContentRegionAvail(ctx)
        if bottom_h and avail_h > bottom_h then r.ImGui_Dummy(ctx, 0, avail_h - bottom_h) end
        local y0 = r.ImGui_GetCursorPosY(ctx)
        if pts or not midi or U.on("notes") then
          block("##bottom", function()
            if pts then draw_points(env, pts)
            elseif midi then draw_notes(take) else draw_audio_event(item, take) end
          end)
        end
        if midi and not pts and U.NM and U.on("ops") then block("##ops", function() U.draw_ops(take) end) end
        if midi and not pts and U.on("expr") then block("##expr", function() draw_expressions(take) end) end
        bottom_h = r.ImGui_GetCursorPosY(ctx) - y0
      end
      if range_only then nothing_selected() end
      r.ImGui_EndChild(ctx)
    end
    footer()
    U.menu()
    U.wheel_frame()
    r.ImGui_End(ctx)
  end
  if want_close then open = false end
  r.ImGui_PopStyleVar(ctx, 2)
  r.ImGui_PopStyleColor(ctx, #STYLE)
  r.ImGui_PopFont(ctx)
  if open then r.defer(loop) end
end

-- the OPERATORS window: as wide as you make it, as high as its rows
function U.ops_loop()
  if PAL then PAL.watch() end
  local now = r.time_precise()
  if now - beat_at > 0.3 then
    beat_at = now
    r.SetExtState(U.EXT, "ops_open", ("%.3f"):format(now), false)
  end
  if r.GetExtState(U.EXT, "ops_close") ~= "" then return end           -- (run again from the other section)
  if U.NM then U.NM.op_push() end
  r.ImGui_PushFont(ctx, font, 13)
  for _, c in ipairs(STYLE) do r.ImGui_PushStyleColor(ctx, c[1](), c[2]) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 3, 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
  if not U.ops_docked then r.ImGui_SetNextWindowSize(ctx, math.max(200, U.ops_w), 0) end
  if dock_to then
    r.ImGui_SetNextWindowDockID(ctx, dock_to)
    dock_to = nil
  end
  local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar() | (U.ops_pin and r.ImGui_WindowFlags_TopMost() or 0)
  local visible, open = r.ImGui_Begin(ctx, "Operators", true, flags)
  if visible then
    U.ops_docked = r.ImGui_IsWindowDocked(ctx)
    U.docked = U.ops_docked
    local w = r.ImGui_GetWindowWidth(ctx)
    if not U.ops_docked and w ~= U.ops_w then
      U.ops_w = w
      r.SetExtState(U.EXT, "ops_w", ("%d"):format(w), true)
    end
    U.want_menu = nil
    block("##opsown", function()
      local take = U.ops_take()
      if take and U.NM and select(2, r.MIDI_CountEvts(take)) > 0 then U.draw_ops(take)
      else
        U.ops_head(nil, 0)
        text_col(C.dim, not U.NM and "TK_Theme_Bit_Note_Mod.lua is missing" or take and "No notes in this item" or "Select notes in the MIDI editor")
      end
    end)
    U.want_menu = nil
    U.wheel_frame()
    U.ops_focus()
    r.ImGui_End(ctx)
  end
  if want_close then open = false end
  r.ImGui_PopStyleVar(ctx, 2)
  r.ImGui_PopStyleColor(ctx, #STYLE)
  r.ImGui_PopFont(ctx)
  if open then r.defer(U.ops_loop) end
end

-- the inspector key in the transport is orange while this runs: theme parameter bitInspOn
local function theme_says_open(v)
  local i = 0
  while true do
    local name, _, value = r.ThemeLayout_GetParameter(i)
    if not name then return end
    if name == "bitInspOn" then
      if value ~= v then
        r.ThemeLayout_SetParameter(i, v, false)
        r.ThemeLayout_RefreshAll()
      end
      return
    end
    i = i + 1
  end
end
if not U.OPS and not TKBIT_HOST then theme_says_open(1) end
-- Clip Edit folds its own value column while the inspector runs: the loop writes the
-- time every half second, so a crash (no atexit) does not leave it folded

r.atexit(function()
  if U.NM then pcall(U.NM.op_leave) end
  if U.pick then r.PromptForAction(-1, 0, U.pick.sec) end
  if U.OPS then
    r.DeleteExtState(U.EXT, "ops_open", false)
    r.DeleteExtState(U.EXT, "ops_close", false)
  else
    if not TKBIT_HOST then theme_says_open(0) end
    r.DeleteExtState("TK Theme Bit", "inspector_open", false)
  end
  if cmd_id and cmd_id ~= 0 then
    r.SetToggleCommandState(section_id, cmd_id, 0)
    r.RefreshToolbar2(section_id, cmd_id)
  end
end)
if U.OPS then
  U.ops_pin = r.GetExtState(U.EXT, "ops_pin") ~= "0"
  U.ops_w = tonumber(r.GetExtState(U.EXT, "ops_w")) or 260
  r.DeleteExtState(U.EXT, "ops_close", false)
end
r.defer(U.OPS and U.ops_loop or loop)
