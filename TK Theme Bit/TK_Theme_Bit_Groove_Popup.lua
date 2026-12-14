-- TK Theme Bit - Groove: the project's shuffle and accent in a small window at the mouse, opened by the
-- notes icon in the transport display, and Groove on / off for the selected tracks or every instrument
-- track. It closes on a click elsewhere, Escape, or another click on its icon.

local r = reaper
-- Follow TK Theme: every colour drawn below goes through this (a missing file: Bit's own colours)
pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Skin.lua")
local here = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "")
local ok, GR = pcall(dofile, here .. "TK_Theme_Bit_Groove.lua")
if not ok or type(GR) ~= "table" then
  r.ShowMessageBox("TK_Theme_Bit_Groove.lua is missing next to this script.", "TK Theme Bit", 0)
  return
end
if not r.ImGui_CreateContext then
  r.ShowMessageBox("Groove needs ReaImGui (install it through ReaPack).", "TK Theme Bit", 0)
  return
end
do
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  if not major or (tonumber(major) == 0 and tonumber(minor) < 10) then
    r.ShowMessageBox("Groove needs ReaImGui 0.10 or newer.", "TK Theme Bit", 0)
    return
  end
end
if r.set_action_options then r.set_action_options(1 | 4) end   -- run again: close; lit while open

local function bit_font()
  local file = here .. "fonts/Lato-Regular.ttf"
  if r.ImGui_CreateFontFromFile and r.file_exists(file) then
    local okf, f = pcall(r.ImGui_CreateFontFromFile, file)
    if okf and f then return f end
  end
  return r.ImGui_CreateFont("Inter", 0)
end

-- the inspector's colours and keys
local C = {
  bg = 0x1E1E1EFF, border = 0x3A3A3AFF, text = 0xE6E6E6FF, dim = 0x8A8A8AFF, field = 0x0F0F0FFF, fill = 0x8A3A08FF,
  key_top = 0x363636FF, key_bot = 0x292929FF, key_edge = 0x0A0A0AFF, hi = 0x444444FF,
  on_top = 0xFF6000FF, on_bot = 0xF85D00FF,
}
local KEY_H, W = 20, 228

local ctx = r.ImGui_CreateContext("TK Theme Bit groove")
local font = bit_font()
r.ImGui_Attach(ctx, font)
local mx, my = r.GetMousePosition()
mx, my = r.ImGui_PointConvertNative(ctx, mx, my)
local frame = 0

local function key(id, text, on, w)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, "##" .. id, math.max(1, w), KEY_H)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local top, bot = C.key_top, C.key_bot
  if on then top, bot = C.on_top, C.on_bot elseif hov then top, bot = C.hi, 0x333333FF end
  if act then top, bot = bot, top end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + KEY_H, C.key_edge, 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x + w - 1, y + KEY_H - 1, top, top, bot, bot)
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + (KEY_H - th) / 2, on and 0x141414FF or C.text, text)
  return hit
end

-- one key for a list of tracks: all on, some, or off
local function tracks_key(id, label, list)
  local on = 0
  for _, tr in ipairs(list) do if GR.is_on(tr) then on = on + 1 end end
  local all = on == #list
  r.ImGui_TextColored(ctx, C.dim, label)
  r.ImGui_SameLine(ctx)
  r.ImGui_SetCursorPosX(ctx, 8 + W - 90)
  if key(id, all and "On" or (on > 0 and "On (some)" or "Off"), all, 90) then
    r.Undo_BeginBlock2(0)
    for _, tr in ipairs(list) do if all then GR.off(tr) else GR.add(tr) end end
    r.Undo_EndBlock2(0, all and "Groove off" or "Groove on", -1)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "On: these tracks' notes follow the project's groove\n(TK Bit Groove, first in the track's FX).")
  end
end

-- what is on the tracks, read again ten times a second
local sel, ins, read_at = {}, {}, 0
local function read()
  if r.time_precise() - read_at < 0.1 then return end
  read_at = r.time_precise()
  sel = {}
  for i = 0, r.CountSelectedTracks(0) - 1 do sel[#sel + 1] = r.GetSelectedTrack(0, i) end
  ins = GR.instruments()
end

local function loop()
  frame = frame + 1
  GR.watch()
  read()
  for _, l in ipairs({ sel, ins }) do
    for i = #l, 1, -1 do if not r.ValidatePtr2(0, l[i], "MediaTrack*") then table.remove(l, i) end end
  end
  r.ImGui_PushFont(ctx, font, 13)
  r.ImGui_SetNextWindowPos(ctx, mx - W / 2, my + 8, r.ImGui_Cond_Appearing())
  if frame == 1 then r.ImGui_SetNextWindowFocus(ctx) end
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), C.bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), C.border)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.text)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 1)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 1, 3)
  local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove()
    | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoSavedSettings() | r.ImGui_WindowFlags_NoDocking()
    | r.ImGui_WindowFlags_TopMost() | r.ImGui_WindowFlags_AlwaysAutoResize()
  local visible, open = r.ImGui_Begin(ctx, "TK Theme Bit groove", true, flags)
  if visible then
    r.ImGui_TextColored(ctx, C.dim, "PROJECT GROOVE")
    GR.controls({ ctx = ctx, w = W, key = key, dim = C.dim, text = C.text, field = C.field, fill = C.fill })
    r.ImGui_Dummy(ctx, W, 4)
    if #sel == 0 then
      r.ImGui_TextColored(ctx, C.dim, "Select tracks to switch Groove on.")
    else
      tracks_key("sel", #sel == 1 and "Selected track" or (#sel .. " selected tracks"), sel)
    end
    if #ins > 0 then tracks_key("ins", #ins == 1 and "Instrument track" or ("All " .. #ins .. " instruments"), ins) end
    if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then open = false end
    if frame > 2 and not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then open = false end
    r.ImGui_End(ctx)
  end
  r.ImGui_PopStyleVar(ctx, 4)
  r.ImGui_PopStyleColor(ctx, 3)
  r.ImGui_PopFont(ctx)
  if open then r.defer(loop) end
end
r.defer(loop)
