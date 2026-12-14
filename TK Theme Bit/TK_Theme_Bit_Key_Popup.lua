-- TK Theme Bit - Key: the project's key (Bit Key) in a small window at the mouse, opened by
-- the KEY icon in the transport display. Root, scale and how notes are kept in the key, and
-- Key on / off for the selected tracks (TK Bit Key in their input FX). It closes on a click
-- elsewhere, Escape, or another click on its icon.

local r = reaper
-- Follow TK Theme: every colour drawn below goes through this (a missing file: Bit's own colours)
pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Skin.lua")
local here = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "")
local ok, KEY = pcall(dofile, here .. "TK_Theme_Bit_Key.lua")
if not ok or type(KEY) ~= "table" then
  r.ShowMessageBox("TK_Theme_Bit_Key.lua is missing next to this script.", "TK Theme Bit", 0)
  return
end
if not r.ImGui_CreateContext then
  r.ShowMessageBox("Bit Key needs ReaImGui (install it through ReaPack).", "TK Theme Bit", 0)
  return
end
do
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  if not major or (tonumber(major) == 0 and tonumber(minor) < 10) then
    r.ShowMessageBox("Bit Key needs ReaImGui 0.10 or newer.", "TK Theme Bit", 0)
    return
  end
end
if r.set_action_options then r.set_action_options(1 | 4) end   -- run again: close; lit while open

local function bit_font(bold)
  local file = here .. "fonts/Lato-" .. (bold and "Semibold" or "Regular") .. ".ttf"
  if r.ImGui_CreateFontFromFile and r.file_exists(file) then
    local okf, f = pcall(r.ImGui_CreateFontFromFile, file)
    if okf and f then return f end
  end
  return r.ImGui_CreateFont("Inter", 0)
end

-- the inspector's colours and keys
local C = {
  bg = 0x1E1E1EFF, border = 0x3A3A3AFF, text = 0xE6E6E6FF, dim = 0x8A8A8AFF,
  key_top = 0x363636FF, key_bot = 0x292929FF, key_edge = 0x0A0A0AFF, hi = 0x444444FF,
  on_top = 0xFF6000FF, on_bot = 0xF85D00FF, sel = 0x464646FF,
}
local KEY_H, W = 20, 228

local ctx = r.ImGui_CreateContext("TK Theme Bit key")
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

local function set(root, si, mode)
  KEY.set(0, root, si, mode)
  r.MarkProjectDirty(0)
end

-- the selected tracks: all on, all off, or mixed
local function tracks_state()
  local n, on = r.CountSelectedTracks(0), 0
  for i = 0, n - 1 do if KEY.is_on(r.GetSelectedTrack(0, i)) then on = on + 1 end end
  return n, on
end

local function loop()
  frame = frame + 1
  KEY.watch()
  r.ImGui_PushFont(ctx, font, 13)
  r.ImGui_SetNextWindowPos(ctx, mx - W / 2, my + 8, r.ImGui_Cond_Appearing())
  if frame == 1 then r.ImGui_SetNextWindowFocus(ctx) end
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), C.bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), C.border)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.text)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), C.sel)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), C.hi)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), C.hi)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 1)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 1, 3)
  local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove()
    | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoSavedSettings() | r.ImGui_WindowFlags_NoDocking()
    | r.ImGui_WindowFlags_TopMost() | r.ImGui_WindowFlags_AlwaysAutoResize()
  local visible, open = r.ImGui_Begin(ctx, "TK Theme Bit key", true, flags)
  if visible then
    local root, si, mode = KEY.get(0)
    local off = si == KEY.CHROMATIC
    r.ImGui_TextColored(ctx, C.dim, "PROJECT KEY")
    r.ImGui_SameLine(ctx)
    local lab = KEY.label(root, si)
    local lw = r.ImGui_CalcTextSize(ctx, lab)
    r.ImGui_SetCursorPosX(ctx, 8 + W - lw)
    r.ImGui_Text(ctx, lab)
    local kw = (W - 5) / 6
    for i = 0, 11 do
      if i % 6 > 0 then r.ImGui_SameLine(ctx, 0, 1) end
      if key("r" .. i, KEY.NOTES[i + 1], not off and root == i, kw) then set(i, off and 0 or si, mode) end
    end
    r.ImGui_Dummy(ctx, W, 2)
    for i, sc in ipairs(KEY.SCALES) do
      local name = i - 1 == KEY.CHROMATIC and "Off (chromatic)" or sc.name
      if r.ImGui_Selectable(ctx, name, si == i - 1, 0, W, 0) then set(root, i - 1, mode) end
    end
    r.ImGui_Dummy(ctx, W, 2)
    local mw = (W - 2) / 3
    for i, name in ipairs(KEY.MODE_NAMES) do
      if i > 1 then r.ImGui_SameLine(ctx, 0, 1) end
      if key("m" .. i, name, mode == KEY.MODES[i], mw) then set(root, si, KEY.MODES[i]) end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, ({ "A note outside the key moves to the nearest note of the key.",
          "The white keys play the key from its root; black keys are silent.",
          "Notes outside the key are not played." })[i])
      end
    end
    r.ImGui_Dummy(ctx, W, 4)
    local n, on = tracks_state()
    if n == 0 then
      r.ImGui_TextColored(ctx, C.dim, "Select tracks to switch Key on.")
    else
      r.ImGui_TextColored(ctx, C.dim, n == 1 and "Selected track" or (n .. " selected tracks"))
      r.ImGui_SameLine(ctx)
      r.ImGui_SetCursorPosX(ctx, 8 + W - 90)
      local all = on == n
      if key("tr", all and "Key on" or (on > 0 and "Key on (some)" or "Key off"), all, 90) then
        r.Undo_BeginBlock2(0)
        for i = 0, n - 1 do
          local tr = r.GetSelectedTrack(0, i)
          if all then KEY.bypass(tr, true) else KEY.add(tr) end
        end
        r.Undo_EndBlock2(0, all and "Bit Key off" or "Bit Key on", -1)
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "TK Bit Key in the input FX of the selected tracks:\n"
          .. "what you play and what you record are both in the key.")
      end
    end
    if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then open = false end
    if frame > 2 and not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then open = false end
    r.ImGui_End(ctx)
  end
  r.ImGui_PopStyleVar(ctx, 4)
  r.ImGui_PopStyleColor(ctx, 6)
  r.ImGui_PopFont(ctx)
  if open then r.defer(loop) end
end
r.defer(loop)
