-- TK Theme Bit - shared popup menu for the transport's FILE / ADD / EDIT buttons, drawn as
-- Bitwig's menus: a dark panel, an icon per entry, the name, the shortcut on the right (read
-- live from REAPER, so your own key bindings show), thin separators, a light bar under the
-- mouse. It closes on a choice, a click elsewhere, Escape, or another click on its button.
-- Without ReaImGui it falls back to a plain system menu.
--
-- An item is { command id, icon, label } (the label may be left out: REAPER's own name is
-- used then; a fourth value false shows it greyed out), a bare command id, 0 for a separator,
-- or { head = "NAME" } for a small heading. { sub = function, icon, label } opens a submenu to the
-- right while the mouse is on it: the function returns its entries, each { label = ..., act =
-- function, tip = text shown under the mouse, off = true for greyed out }.
-- An action REAPER reports as a switch (on/off) gets a switch on the right; clicking it leaves
-- the menu open (the PLAY menu).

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
local M = {}

local function reaper_label(id)
  local name = r.kbd_getTextFromCmd(id, 0) or ""
  name = name:gsub("^[^:]+:%s*", "")          -- "File: Save project" -> "Save project"
  if name == "" then name = "Command " .. id end
  return name
end

local function norm(item)
  if item == 0 then return nil end
  if type(item) == "table" and item.head then return { head = item.head } end
  if type(item) == "table" and item.sub then return { id = 0, sub = item.sub, icon = item[1], label = item[2] } end
  if type(item) == "number" then return { id = item, label = reaper_label(item) } end
  return { id = item[1], icon = item[2], label = item[3] or reaper_label(item[1]), off = item[4] == false }
end

-- the shortcut REAPER has for an action now (the first one), or ""
local main_section = r.SectionFromUniqueID and r.SectionFromUniqueID(0)
local function shortcut(id)
  if not (main_section and r.CountActionShortcuts) then return "" end
  for i = 0, r.CountActionShortcuts(main_section, id) - 1 do
    local ok, desc = r.GetActionShortcutDesc(main_section, id, i, "")
    if ok and desc and desc ~= "" then return desc end
  end
  return ""
end

-- greyed out when it can do nothing (as Bitwig's menus)
local function enabled(id)
  if id == 40029 then return r.Undo_CanUndo2(0) ~= nil end
  if id == 40030 then return r.Undo_CanRedo2(0) ~= nil end
  return true
end

---------------------------------------------------------------- the old menu
local function system_menu(items)
  local parts, ids = {}, {}
  for _, it in ipairs(items) do
    local n = norm(it)
    if not n then
      parts[#parts + 1] = ""
    elseif n.head then
      parts[#parts + 1] = "#" .. n.head
      ids[#ids + 1] = false
    elseif n.sub then                              -- a submenu: ">name|entries|<last"
      local subs = n.sub()
      parts[#parts + 1] = ">" .. n.label:gsub("[|#!<>&]", "")
      if #subs == 0 then subs = { { label = "(empty)", off = true } } end
      for k, e in ipairs(subs) do
        parts[#parts + 1] = (k == #subs and "<" or "") .. (e.off and "#" or "") .. e.label:gsub("[|#!<>&]", "")
        ids[#ids + 1] = not e.off and e.act or false
      end
    else
      parts[#parts + 1] = (n.off and "#" or r.GetToggleCommandState(n.id) == 1 and "!" or "") .. n.label:gsub("[|#!<>&]", "")
      ids[#ids + 1] = n.id
    end
  end
  local x, y = r.GetMousePosition()
  gfx.init("TK Theme Bit menu", 0, 0, 0, x, y)
  gfx.x, gfx.y = 0, 0
  local choice = gfx.showmenu(table.concat(parts, "|"))
  gfx.quit()
  local pick = choice > 0 and ids[choice]
  if type(pick) == "function" then pick() elseif pick then r.Main_OnCommand(pick, 0) end
end

---------------------------------------------------------------- icons
-- 14 x 14, drawn in col with its top left at x, y
local function rect(dl, x1, y1, x2, y2, col, w) r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, col, 1, 0, w or 1.3) end
local function fill(dl, x1, y1, x2, y2, col) r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, col, 1) end
local function line(dl, x1, y1, x2, y2, col, w) r.ImGui_DrawList_AddLine(dl, x1, y1, x2, y2, col, w or 1.3) end
local function tri(dl, x1, y1, x2, y2, x3, y3, col) r.ImGui_DrawList_AddTriangleFilled(dl, x1, y1, x2, y2, x3, y3, col) end

local function page(dl, x, y, col)              -- a page with a folded corner
  rect(dl, x + 3, y + 1, x + 11, y + 13, col)
  tri(dl, x + 8, y + 1, x + 11, y + 1, x + 11, y + 4, col)
end

local C_BG = 0x1E1E1EFF                          -- (the panel, for the metronome's arm)
local ICONS = {
  new = function(dl, x, y, col)
    page(dl, x, y, col)
    line(dl, x + 7, y + 6, x + 7, y + 11, col); line(dl, x + 4.5, y + 8.5, x + 9.5, y + 8.5, col)
  end,
  open = function(dl, x, y, col)                 -- a folder
    fill(dl, x + 1, y + 3, x + 6, y + 5, col)
    rect(dl, x + 1, y + 4, x + 13, y + 12, col)
  end,
  save = function(dl, x, y, col)                 -- a disk
    rect(dl, x + 1.5, y + 1.5, x + 12.5, y + 12.5, col)
    fill(dl, x + 4, y + 1.5, x + 10, y + 5, col)
    fill(dl, x + 4, y + 8, x + 10, y + 12.5, col)
  end,
  saveas = function(dl, x, y, col)               -- a disk with a pencil
    rect(dl, x + 1.5, y + 1.5, x + 10.5, y + 10.5, col)
    fill(dl, x + 3.5, y + 1.5, x + 8.5, y + 4.5, col)
    line(dl, x + 7, y + 13, x + 13, y + 7, col, 2)
  end,
  render = function(dl, x, y, col)               -- out of a box
    rect(dl, x + 1.5, y + 6, x + 12.5, y + 13, col)
    line(dl, x + 7, y + 1, x + 7, y + 9, col, 1.6)
    tri(dl, x + 3.5, y + 4, x + 10.5, y + 4, x + 7, y + 0.5, col)
  end,
  settings = function(dl, x, y, col)             -- three sliders
    for k = 0, 2 do
      local yy = y + 3 + k * 4
      line(dl, x + 1, yy, x + 13, yy, col, 1.1)
      fill(dl, x + 3 + k * 3, yy - 1.5, x + 6 + k * 3, yy + 1.5, col)
    end
  end,
  prefs = function(dl, x, y, col)                -- a gear
    r.ImGui_DrawList_AddCircle(dl, x + 7, y + 7, 3.2, col, 0, 1.6)
    for k = 0, 7 do
      local a = k * math.pi / 4
      line(dl, x + 7 + math.cos(a) * 4.2, y + 7 + math.sin(a) * 4.2, x + 7 + math.cos(a) * 6.2, y + 7 + math.sin(a) * 6.2, col, 2)
    end
  end,
  track = function(dl, x, y, col)                -- Bitwig's audio track glyph: a wave on a bar
    line(dl, x + 2, y + 2, x + 2, y + 12, col, 1.6)
    for k, h in ipairs({ 4, 8, 5, 10, 6, 3 }) do
      line(dl, x + 3.5 + k * 1.6, y + 7 - h / 2, x + 3.5 + k * 1.6, y + 7 + h / 2, col, 1)
    end
  end,
  instrument = function(dl, x, y, col)           -- Bitwig's instrument glyph: keys
    rect(dl, x + 1, y + 2, x + 13, y + 12, col)
    for k = 1, 3 do line(dl, x + 1 + k * 3, y + 2, x + 1 + k * 3, y + 12, col, 1) end
    for k = 1, 3 do fill(dl, x + k * 3 - 0.2, y + 2, x + k * 3 + 2.2, y + 7.5, col) end
  end,
  media = function(dl, x, y, col)                -- a page with a wave
    page(dl, x, y, col)
    for k, h in ipairs({ 2, 5, 3, 4 }) do line(dl, x + 4 + k * 1.3, y + 8 - h / 2, x + 4 + k * 1.3, y + 8 + h / 2, col, 1) end
  end,
  marker = function(dl, x, y, col)               -- Bitwig's cue marker flag
    line(dl, x + 3, y + 1, x + 3, y + 13, col, 1.6)
    tri(dl, x + 3, y + 1.5, x + 11, y + 4.5, x + 3, y + 7.5, col)
  end,
  region = function(dl, x, y, col)               -- a range with ends
    line(dl, x + 1.5, y + 3, x + 1.5, y + 11, col, 1.6)
    line(dl, x + 12.5, y + 3, x + 12.5, y + 11, col, 1.6)
    fill(dl, x + 3, y + 5.5, x + 11, y + 8.5, col)
  end,
  undo = function(dl, x, y, col)
    r.ImGui_DrawList_PathArcTo(dl, x + 7.5, y + 8, 4.5, math.pi * 1.1, math.pi * 2.2)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.6)
    tri(dl, x + 0.5, y + 7, x + 6, y + 7, x + 3, y + 2.5, col)
  end,
  recnormal = function(dl, x, y, col)            -- a record dot
    r.ImGui_DrawList_AddCircleFilled(dl, x + 7, y + 7, 4.5, col)
  end,
  punch = function(dl, x, y, col)                -- a record dot between two brackets
    line(dl, x + 1.5, y + 2, x + 1.5, y + 12, col, 1.4); line(dl, x + 12.5, y + 2, x + 12.5, y + 12, col, 1.4)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 7, y + 7, 3.2, col)
  end,
  punchitem = function(dl, x, y, col)            -- a record dot in a clip
    rect(dl, x + 1, y + 2.5, x + 13, y + 11.5, col)
    r.ImGui_DrawList_AddCircleFilled(dl, x + 7, y + 7, 2.6, col)
  end,
  tape = function(dl, x, y, col)                 -- a clip cut off by the new one
    rect(dl, x + 1, y + 3, x + 8, y + 11, col)
    fill(dl, x + 6, y + 3, x + 13, y + 11, col)
  end,
  preroll = function(dl, x, y, col)              -- a run-up to a bar line
    line(dl, x + 11, y + 1, x + 11, y + 13, col, 1.6)
    for k = 0, 2 do fill(dl, x + 1 + k * 3, y + 6, x + 2.6 + k * 3, y + 8, col) end
  end,
  metro = function(dl, x, y, col)                -- a metronome
    tri(dl, x + 7, y + 1, x + 1.5, y + 13, x + 12.5, y + 13, col)
    line(dl, x + 7, y + 10, x + 11.5, y + 2, C_BG, 1.6)
  end,
  loop = function(dl, x, y, col)                 -- two arrows round
    r.ImGui_DrawList_PathArcTo(dl, x + 7, y + 7, 4.8, math.pi * 0.15, math.pi * 1.0)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.5)
    r.ImGui_DrawList_PathArcTo(dl, x + 7, y + 7, 4.8, math.pi * 1.15, math.pi * 2.0)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.5)
    tri(dl, x + 9.5, y + 5, x + 13.5, y + 5, x + 11.5, y + 8.5, col)
    tri(dl, x + 0.5, y + 9, x + 4.5, y + 9, x + 2.5, y + 5.5, col)
  end,
  follow = function(dl, x, y, col)               -- the playhead with an arrow
    line(dl, x + 4, y + 1, x + 4, y + 13, col, 1.6)
    line(dl, x + 6, y + 7, x + 12, y + 7, col, 1.4)
    tri(dl, x + 10, y + 4, x + 13.5, y + 7, x + 10, y + 10, col)
  end,
  envfollow = function(dl, x, y, col)            -- a clip and the curve under it
    fill(dl, x + 1, y + 1.5, x + 13, y + 5.5, col)
    line(dl, x + 1, y + 12, x + 5, y + 8, col, 1.4); line(dl, x + 5, y + 8, x + 9, y + 11, col, 1.4)
    line(dl, x + 9, y + 11, x + 13, y + 8, col, 1.4)
  end,
  menubar = function(dl, x, y, col)              -- a window with its menu row
    rect(dl, x + 1, y + 2, x + 13, y + 12, col)
    fill(dl, x + 1, y + 2, x + 13, y + 5, col)
  end,
  recent = function(dl, x, y, col)               -- a clock
    r.ImGui_DrawList_AddCircle(dl, x + 7, y + 7, 5.6, col, 0, 1.4)
    line(dl, x + 7, y + 3.5, x + 7, y + 7.3, col, 1.4); line(dl, x + 7, y + 7, x + 9.8, y + 8.6, col, 1.4)
  end,
  newtab = function(dl, x, y, col)               -- a tab with a plus
    rect(dl, x + 1, y + 4, x + 13, y + 12.5, col)
    fill(dl, x + 1, y + 1.5, x + 7, y + 4, col)
    line(dl, x + 7, y + 6, x + 7, y + 11, col, 1.2); line(dl, x + 4.5, y + 8.5, x + 9.5, y + 8.5, col, 1.2)
  end,
  closetab = function(dl, x, y, col)             -- a tab with a cross
    rect(dl, x + 1, y + 4, x + 13, y + 12.5, col)
    fill(dl, x + 1, y + 1.5, x + 7, y + 4, col)
    line(dl, x + 5, y + 6.5, x + 9, y + 10.5, col, 1.2); line(dl, x + 9, y + 6.5, x + 5, y + 10.5, col, 1.2)
  end,
  version = function(dl, x, y, col)              -- a disk with a plus
    rect(dl, x + 1.5, y + 1.5, x + 10.5, y + 10.5, col)
    fill(dl, x + 3.5, y + 1.5, x + 8.5, y + 4.5, col)
    line(dl, x + 11, y + 8, x + 11, y + 14, col, 1.3); line(dl, x + 8, y + 11, x + 14, y + 11, col, 1.3)
  end,
  midi = function(dl, x, y, col)                 -- a MIDI socket
    r.ImGui_DrawList_AddCircle(dl, x + 7, y + 7, 6, col, 0, 1.3)
    for k = 0, 4 do
      local a = math.pi * (0.75 + k * 0.375)
      r.ImGui_DrawList_AddCircleFilled(dl, x + 7 + math.cos(a) * 3.4, y + 7 - math.sin(a) * 3.4, 0.9, col)
    end
  end,
  redo = function(dl, x, y, col)
    r.ImGui_DrawList_PathArcTo(dl, x + 6.5, y + 8, 4.5, math.pi * 0.8, math.pi * 1.9)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.6)
    tri(dl, x + 8, y + 7, x + 13.5, y + 7, x + 11, y + 2.5, col)
  end,
  cut = function(dl, x, y, col)                  -- scissors
    r.ImGui_DrawList_AddCircle(dl, x + 3.5, y + 10.5, 2.2, col, 0, 1.3)
    r.ImGui_DrawList_AddCircle(dl, x + 10.5, y + 10.5, 2.2, col, 0, 1.3)
    line(dl, x + 5, y + 9, x + 11, y + 1, col); line(dl, x + 9, y + 9, x + 3, y + 1, col)
  end,
  copy = function(dl, x, y, col)                 -- two pages
    rect(dl, x + 1.5, y + 1.5, x + 9, y + 9.5, col)
    fill(dl, x + 5, y + 4.5, x + 12.5, y + 12.5, col)
  end,
  paste = function(dl, x, y, col)                -- a clipboard
    rect(dl, x + 2, y + 2.5, x + 12, y + 13, col)
    fill(dl, x + 4.5, y + 1, x + 9.5, y + 4, col)
  end,
  delete = function(dl, x, y, col)               -- a cross in a circle, as Bitwig's
    r.ImGui_DrawList_AddCircle(dl, x + 7, y + 7, 6, col, 0, 1.4)
    line(dl, x + 4.5, y + 4.5, x + 9.5, y + 9.5, col, 1.5); line(dl, x + 9.5, y + 4.5, x + 4.5, y + 9.5, col, 1.5)
  end,
  selclips = function(dl, x, y, col)             -- clips in a dashed frame
    for k = 0, 3 do
      line(dl, x + 1 + k * 3.4, y + 1, x + 2.8 + k * 3.4, y + 1, col, 1)
      line(dl, x + 1 + k * 3.4, y + 13, x + 2.8 + k * 3.4, y + 13, col, 1)
    end
    fill(dl, x + 2, y + 4, x + 7, y + 10, col); fill(dl, x + 8, y + 4, x + 12, y + 10, col)
  end,
  seltracks = function(dl, x, y, col)            -- stacked track rows
    for k = 0, 2 do fill(dl, x + 1, y + 1.5 + k * 4, x + 13, y + 4 + k * 4, col) end
  end,
  split = function(dl, x, y, col)                -- a clip cut in two
    fill(dl, x + 1, y + 4, x + 6, y + 10, col); fill(dl, x + 8, y + 4, x + 13, y + 10, col)
    line(dl, x + 7, y + 0.5, x + 7, y + 13.5, col, 1.2)
  end,
  duplicate = function(dl, x, y, col)            -- a clip and its copy with a plus
    fill(dl, x + 1, y + 3, x + 7, y + 11, col)
    rect(dl, x + 8, y + 3, x + 13, y + 11, col)
    line(dl, x + 10.5, y + 5, x + 10.5, y + 9, col, 1.1); line(dl, x + 8.5, y + 7, x + 12.5, y + 7, col, 1.1)
  end,
}

---------------------------------------------------------------- the Bitwig menu
-- colours measured from Bitwig's menus: panel 30, the bar under the mouse 70, separators
-- 58, text white, shortcuts grey, icons light grey
local C = {
  bg = 0x1E1E1EFF, border = 0x3A3A3AFF, hover = 0x464646FF, sep = 0x3A3A3AFF,
  text = 0xEEEEEEFF, dim = 0x6E6E6EFF, keys = 0x9E9E9EFF, icon = 0xC4C4C4FF,
}
local ROW, SEP_H, HEAD_H = 24, 9, 18
C.on = 0xFF8000FF                                 -- a switch that is on: Bit's orange (TK Theme: your accent)
C.off = 0x4A4A4AFF
local SW_W = 22                                   -- the switch on the right of a row

local function imgui_ok()
  if not r.ImGui_CreateContext or not r.ImGui_GetVersion then return false end
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  return major and (tonumber(major) > 0 or tonumber(minor) >= 10)    -- PushFont with a size: 0.10+
end

function M.show(items)
  if not imgui_ok() then return system_menu(items) end
  if r.set_action_options then r.set_action_options(1) end   -- a click on the button again closes it

  local list = {}
  for _, it in ipairs(items) do
    local n = norm(it)
    if n and not n.head then
      n.keys = shortcut(n.id)
      n.on = not n.off and enabled(n.id)
      n.sw = not n.off and r.GetToggleCommandState(n.id) >= 0
    end
    list[#list + 1] = n or false
  end

  local ctx = r.ImGui_CreateContext("TK Theme Bit menu")
  local font = bit_font()
  r.ImGui_Attach(ctx, font)
  local mx, my = r.GetMousePosition()
  mx, my = r.ImGui_PointConvertNative(ctx, mx, my)
  local frame = 0
  local sub                                       -- the open submenu: { row, entries, x, y }

  local run_fn
  local function loop()
    frame = frame + 1
    r.ImGui_PushFont(ctx, font, 13)
    -- width: the longest name and shortcut
    local lw, kw = 0, 0
    local sws = false
    for _, n in ipairs(list) do
      if n and not n.head then
        lw = math.max(lw, (r.ImGui_CalcTextSize(ctx, n.label)))
        kw = math.max(kw, (r.ImGui_CalcTextSize(ctx, n.keys)))
        sws = sws or n.sw
      end
    end
    local swx = sws and SW_W + 10 or 0
    local w = math.max(200, 34 + lw + 36 + kw + 14 + swx)
    local h = 8
    for _, n in ipairs(list) do h = h + (n and (n.head and HEAD_H or ROW) or SEP_H) end

    r.ImGui_SetNextWindowPos(ctx, mx, my + 2, r.ImGui_Cond_Appearing())
    r.ImGui_SetNextWindowSize(ctx, w, h, r.ImGui_Cond_Always())
    if frame == 1 then r.ImGui_SetNextWindowFocus(ctx) end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), C.bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), C.border)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 3)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 1)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 0, 0)
    local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove()
      | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoSavedSettings() | r.ImGui_WindowFlags_NoDocking()
      | r.ImGui_WindowFlags_TopMost()
    local visible, open = r.ImGui_Begin(ctx, "TK Theme Bit menu", true, flags)
    local run, focused
    if visible then
      local dl = r.ImGui_GetWindowDrawList(ctx)
      for i, n in ipairs(list) do
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        if not n then
          r.ImGui_Dummy(ctx, w, SEP_H)
          r.ImGui_DrawList_AddLine(dl, x + 8, y + SEP_H / 2, x + w - 8, y + SEP_H / 2, C.sep, 1)
        elseif n.head then                        -- a small grey heading, as Bitwig's PLAY menu
          r.ImGui_Dummy(ctx, w, HEAD_H)
          r.ImGui_PushFont(ctx, font, 10)
          local _, th = r.ImGui_CalcTextSize(ctx, n.head)
          r.ImGui_DrawList_AddText(dl, x + 12, y + (HEAD_H - th) / 2 + 1, C.dim, n.head)
          r.ImGui_PopFont(ctx)
        else
          local hit = r.ImGui_InvisibleButton(ctx, "##m" .. i, w, ROW)
          local hov = r.ImGui_IsItemHovered(ctx) and n.on
          if r.ImGui_IsItemHovered(ctx) then        -- the mouse on a row opens its submenu, another row closes it
            if n.sub and not (sub and sub.row == i) then
              sub = { row = i, entries = n.sub(), x = x + w - 4, y = y - 4 }
            elseif not n.sub then sub = nil end
          end
          hov = hov or (sub and sub.row == i)
          if hov then r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 1, x + w - 3, y + ROW - 1, C.hover, 2) end
          local tc = n.on and C.text or C.dim
          local st = n.sw and r.GetToggleCommandState(n.id) == 1
          if n.icon and ICONS[n.icon] then ICONS[n.icon](dl, x + 10, y + 5, st and C.on or n.on and C.icon or C.dim) end
          if n.sw then                            -- the switch: a pill, orange with its knob right when on
            local sx, sy = x + w - 12 - SW_W, y + (ROW - 12) / 2
            r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + SW_W, sy + 12, st and C.on or C.off, 6)
            r.ImGui_DrawList_AddCircleFilled(dl, st and sx + SW_W - 6 or sx + 6, sy + 6, 4.2, st and C.text or C.keys)
          end
          local _, th = r.ImGui_CalcTextSize(ctx, n.label)
          r.ImGui_DrawList_AddText(dl, x + 34, y + (ROW - th) / 2, tc, n.label)
          if n.sub then                           -- an arrow on the right, as every submenu
            local ax, ay = x + w - 16, y + ROW / 2
            tri(dl, ax, ay - 4, ax + 4, ay, ax, ay + 4, C.keys)
          end
          if n.keys and n.keys ~= "" then
            local kw2 = r.ImGui_CalcTextSize(ctx, n.keys)
            r.ImGui_DrawList_AddText(dl, x + w - 14 - (n.sw and swx or 0) - kw2, y + (ROW - th) / 2, n.on and C.keys or C.dim, n.keys)
          end
          if hit and n.on and not n.sub then
            if n.sw then r.Main_OnCommand(n.id, 0) else run = n.id end   -- a switch: the menu stays
          end
        end
      end
      if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then open = false end
      focused = r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
      r.ImGui_End(ctx)
    end
    -- the submenu: a second panel to the right of its row
    if sub and open then
      local sw, en = 0, sub.entries
      if #en == 0 then en = { { label = "(empty)", off = true } } end
      for _, e in ipairs(en) do sw = math.max(sw, (r.ImGui_CalcTextSize(ctx, e.label))) end
      sw = math.max(160, sw + 34)
      r.ImGui_SetNextWindowPos(ctx, sub.x, sub.y, r.ImGui_Cond_Always())
      r.ImGui_SetNextWindowSize(ctx, sw, #en * ROW + 8, r.ImGui_Cond_Always())
      local sv = r.ImGui_Begin(ctx, "TK Theme Bit submenu", true, flags | r.ImGui_WindowFlags_NoFocusOnAppearing())
      if sv then
        local dl = r.ImGui_GetWindowDrawList(ctx)
        for k, e in ipairs(en) do
          local x, y = r.ImGui_GetCursorScreenPos(ctx)
          local hit = r.ImGui_InvisibleButton(ctx, "##s" .. k, sw, ROW)
          local hov = r.ImGui_IsItemHovered(ctx) and not e.off
          if hov then
            r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 1, x + sw - 3, y + ROW - 1, C.hover, 2)
            if e.tip then r.ImGui_SetTooltip(ctx, e.tip) end
          end
          local _, th = r.ImGui_CalcTextSize(ctx, e.label)
          r.ImGui_DrawList_AddText(dl, x + 14, y + (ROW - th) / 2, e.off and C.dim or C.text, e.label)
          if hit and not e.off then run_fn = e.act end
        end
        focused = focused or r.ImGui_IsWindowFocused(ctx)
        r.ImGui_End(ctx)
      end
    end
    -- a click elsewhere (focus gone from the menu and its submenu) closes it, as a menu
    if frame > 2 and not focused then open = false end
    r.ImGui_PopStyleVar(ctx, 4)
    r.ImGui_PopStyleColor(ctx, 2)
    r.ImGui_PopFont(ctx)
    if run then
      r.Main_OnCommand(run, 0)
      return
    end
    if run_fn then run_fn() return end
    if open then r.defer(loop) end
  end
  r.defer(loop)
end

return M
