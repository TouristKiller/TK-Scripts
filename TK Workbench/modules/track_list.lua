local r = reaper
local UI = require("core.ui")
local Theme = require("core.theme")
local UIScale = require("core.ui_scale")

-- Every track on one line: name, mute, solo, volume and pan. A list of its own,
-- not lined up with the track panel, so it stays readable whatever the track
-- heights in the arrange are. The tracks that receive sends can stand in a
-- block of their own at the bottom that does not scroll away.
local M = {
  id = "track_list",
  title = "Track List",
  icon = "TRK",
  version = "0.1.0"
}

local defaults = {
  returns_at_bottom = true,
  show_master = true,
  indent_folders = true,
  show_numbers = true,
  show_colors = true,
  show_arm = true,
  row_pad = 1,
  only_visible = false
}

local VOL_MIN_DB = -60
local VOL_MAX_DB = 12

local state = {
  rows = {},            -- the tracks of the scrolling list
  bottom = {},          -- returns and the master
  change = -1,
  track_count = -1,
  key = nil,
  search = "",
  last_clicked = nil,   -- track of the last click, the anchor of a Shift range
  return_count = 0,
  reset_hold = false,   -- a double-click reset is on, until the mouse lets go
  rename = nil,         -- { track, text, original, frames } while a name is being typed
  dragged = false       -- the bar being held has moved, so its release is an undo point
}

local function ensure_settings(app)
  app.settings.track_list = app.settings.track_list or {}
  local settings = app.settings.track_list
  local changed = false
  for key, value in pairs(defaults) do
    if settings[key] == nil then
      settings[key] = value
      changed = true
    end
  end
  if changed and app.save_settings then app.save_settings() end
  return settings
end

local function color_from_native(native, fallback)
  if not native or native == 0 or not r.ColorFromNative then return fallback end
  local rr, gg, bb = r.ColorFromNative(native)
  return (rr << 24) | (gg << 16) | (bb << 8) | 0xFF
end

-- A return is a track that gets a send on its first channels. A track that
-- only receives on 3/4 and up is a sidechain target, not a return.
local function is_return(track)
  local count = r.GetTrackNumSends(track, -1) or 0
  for i = 0, count - 1 do
    local dst = r.GetTrackSendInfo_Value(track, -1, i, "I_DSTCHAN") or 0
    if dst >= 0 and (math.floor(dst) & 1023) == 0 then return true end
  end
  return false
end

local function build(settings)
  local rows, bottom = {}, {}
  local needle = state.search:lower()
  local depth = 0
  local returns = 0
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    local _, name = r.GetTrackName(track)
    local folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") or 0
    local row = {
      track = track,
      number = tostring(i + 1),
      name = name or ("Track " .. (i + 1)),
      depth = depth,
      folder = folder == 1,
      color = color_from_native(r.GetTrackColor(track), nil)
    }
    depth = math.max(0, depth + folder)
    local shown = not settings.only_visible or r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1
    if shown and (needle == "" or row.name:lower():find(needle, 1, true)) then
      if settings.returns_at_bottom and is_return(track) then
        row.depth = 0
        bottom[#bottom + 1] = row
        returns = returns + 1
      else
        -- A search result has lost its parents, so the indent would mean nothing.
        if needle ~= "" then row.depth = 0 end
        rows[#rows + 1] = row
      end
    end
  end
  if settings.show_master and (needle == "" or ("master"):find(needle, 1, true)) then
    local master = r.GetMasterTrack(0)
    bottom[#bottom + 1] = { track = master, number = "M", name = "MASTER", depth = 0, master = true,
      color = color_from_native(r.GetTrackColor(master), nil) }
  end
  state.rows, state.bottom, state.return_count = rows, bottom, returns
  state.name_need = nil
end

local function refresh(settings)
  local change = r.GetProjectStateChangeCount and r.GetProjectStateChangeCount(0) or 0
  local count = r.CountTracks(0)
  local key = state.search .. "\31" .. tostring(r.EnumProjects(-1)) .. tostring(settings.returns_at_bottom) .. tostring(settings.show_master) .. tostring(settings.only_visible)
  if change == state.change and count == state.track_count and key == state.key then return end
  state.change, state.track_count, state.key = change, count, key
  build(settings)
end

local function db_from_vol(vol)
  if not vol or vol <= 0.0000001 then return VOL_MIN_DB end
  return math.max(VOL_MIN_DB, math.min(VOL_MAX_DB, 20 * math.log(vol, 10)))
end

local function vol_from_db(db)
  if db <= VOL_MIN_DB + 0.05 then return 0 end
  return 10 ^ (db / 20)
end

local function pan_label(pan)
  local pct = math.floor(math.abs(pan) * 100 + 0.5)
  if pct == 0 then return "C" end
  return (pan < 0 and "L" or "R") .. pct
end

local function undo(text)
  if r.Undo_OnStateChangeEx then r.Undo_OnStateChangeEx("Track List: " .. text, 1, -1) end
end

local function ctrl_down(ctx)
  return r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
end

local function shift_down(ctx)
  return r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
end

-- Click: select only this track. Ctrl: add or remove it. Shift: the range from
-- the last clicked track, in the order of the project.
local function click_track(ctx, row)
  local track = row.track
  if ctrl_down(ctx) then
    r.SetTrackSelected(track, not r.IsTrackSelected(track))
  elseif shift_down(ctx) and state.last_clicked and not row.master
    and r.ValidatePtr2(0, state.last_clicked, "MediaTrack*") then
    local a = r.GetMediaTrackInfo_Value(state.last_clicked, "IP_TRACKNUMBER")
    local b = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
    if a > 0 and b > 0 then
      if a > b then a, b = b, a end
      for i = math.floor(a) - 1, math.floor(b) - 1 do
        local t = r.GetTrack(0, i)
        if t then r.SetTrackSelected(t, true) end
      end
    end
    r.TrackList_AdjustWindows(false)
    return
  else
    r.SetOnlyTrackSelected(track)
  end
  state.last_clicked = track
  r.TrackList_AdjustWindows(false)
end

local function show_in_reaper(row)
  r.SetOnlyTrackSelected(row.track)
  if not row.master then
    r.Main_OnCommand(40913, 0) -- Track: Vertical scroll selected tracks into view
    if r.SetMixerScroll then r.SetMixerScroll(row.track) end
  end
  r.TrackList_AdjustWindows(false)
end

local function begin_rename(row)
  if row.master then return end
  state.rename = { track = row.track, text = row.name, original = row.name, frames = 0 }
end

-- The name as a text field in the row itself. Enter or a click elsewhere keeps
-- the new name, Esc leaves the old one.
local function draw_rename(ctx, row, width)
  local edit = state.rename
  if edit.frames == 0 then r.ImGui_SetKeyboardFocusHere(ctx) end
  edit.frames = edit.frames + 1
  r.ImGui_SetNextItemWidth(ctx, width)
  local changed, text = r.ImGui_InputText(ctx, "##rename", edit.text, r.ImGui_InputTextFlags_AutoSelectAll())
  if changed then edit.text = text end
  local finished = r.ImGui_IsItemDeactivated(ctx)
  -- A field that never got the keyboard would keep the row in edit mode for good.
  if not finished and edit.frames > 3 and not r.ImGui_IsItemActive(ctx) then finished = true end
  if not finished then return end
  local escaped = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false)
  if not escaped and edit.text ~= edit.original and r.ValidatePtr2(0, row.track, "MediaTrack*") then
    r.GetSetMediaTrackInfo_String(row.track, "P_NAME", edit.text, true)
    undo("rename")
    row.name = edit.text
    state.name_need = nil
    r.TrackList_AdjustWindows(false)
  end
  state.rename = nil
end

local function toggle_button(ctx, id, label, on, on_color, w, h)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local clicked = r.ImGui_InvisibleButton(ctx, id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local x1, y1 = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  local bg = on and on_color or (hovered and Theme.colors.frame_hover or Theme.colors.frame_bg)
  local fg = on and Theme.text_for_background(bg, Theme.colors.text, nil, 3) or (hovered and Theme.colors.text or Theme.colors.text_dim)
  r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, bg, UIScale.px(3))
  local tw, th = r.ImGui_CalcTextSize(ctx, label)
  r.ImGui_DrawList_AddText(dl, (x1 + x2 - tw) * 0.5, (y1 + y2 - th) * 0.5, fg, label)
  return clicked
end

-- A bar you drag sideways. Unlike a slider it does not jump to where you click,
-- so a click that was meant to select a row cannot throw a level away. Shift
-- drags five times finer; a double-click gives "reset". from_center draws the
-- fill from the middle outwards, as for pan.
local function bar(ctx, id, w, h, norm, label, from_center, mark)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_InvisibleButton(ctx, id, w, h)
  local hovered, active = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local x1, y1 = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  local bg = (hovered or active) and Theme.colors.frame_hover or Theme.colors.frame_bg
  r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, bg, UIScale.px(3))
  local fill = (Theme.colors.accent & 0xFFFFFF00) | (active and 0xCC or 0x77)
  local vx = x1 + math.max(0, math.min(1, norm)) * (x2 - x1)
  if from_center then
    local cx = (x1 + x2) * 0.5
    if math.abs(vx - cx) >= 1 then
      r.ImGui_DrawList_AddRectFilled(dl, math.min(cx, vx), y1 + 1, math.max(cx, vx), y2 - 1, fill)
    end
    r.ImGui_DrawList_AddLine(dl, cx, y1 + 1, cx, y2 - 1, Theme.colors.text_dim, UIScale.px(1))
  else
    if vx - x1 >= 1 then r.ImGui_DrawList_AddRectFilled(dl, x1, y1 + 1, vx, y2 - 1, fill, UIScale.px(3)) end
    if mark then
      local mx = x1 + mark * (x2 - x1)
      r.ImGui_DrawList_AddLine(dl, mx, y1 + 1, mx, y2 - 1, Theme.colors.text_dim, UIScale.px(1))
    end
  end
  local tw, th = r.ImGui_CalcTextSize(ctx, label)
  if tw <= (x2 - x1) - 4 then
    r.ImGui_DrawList_AddText(dl, (x1 + x2 - tw) * 0.5, (y1 + y2 - th) * 0.5,
      Theme.text_for_background(bg, Theme.colors.text, nil, 3), label)
  end
  local delta, reset = 0, false
  if hovered and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    reset = true
    state.reset_hold = true
  elseif active and not state.reset_hold then
    local dx = r.ImGui_GetMouseDelta(ctx)
    if dx and dx ~= 0 then delta = dx / (x2 - x1) * (shift_down(ctx) and 0.2 or 1) end
  end
  if delta ~= 0 then state.dragged = true end
  -- One undo point for a whole drag, made when the mouse lets go.
  local done = false
  if r.ImGui_IsItemDeactivated(ctx) then
    done = state.dragged == true
    state.dragged = false
  end
  return delta, reset, done
end

-- The columns of a row, worked out once per frame: both blocks use them so the
-- sliders of the returns stand under those of the tracks.
local function layout(ctx, settings, width)
  local gap = UIScale.gap(4)
  local row_h = r.ImGui_GetFrameHeight(ctx)
  local num_w = settings.show_numbers and (UIScale.text_width(ctx, "000") + gap) or 0
  local color_w = settings.show_colors and UIScale.round(4) + gap or 0
  local indent = UIScale.round(10)
  -- Square at the lowest rows; on higher rows the buttons grow in height only,
  -- so the name does not pay for it.
  local btn_w = math.min(row_h, UIScale.round(22))
  local arm_w = settings.show_arm and (btn_w + gap) or 0
  local fixed = color_w + num_w + arm_w + 2 * btn_w + 5 * gap

  -- What the longest name needs, measured once per rebuild of the list.
  if not state.name_need then
    local need = 0
    for _, list in ipairs({ state.rows, state.bottom }) do
      for _, row in ipairs(list) do
        local w = r.ImGui_CalcTextSize(ctx, row.name)
        if settings.indent_folders then w = w + math.min(row.depth, 6) * indent end
        if w > need then need = w end
      end
    end
    state.name_need = need + gap * 2
  end

  -- Everything starts at its smallest. What is left goes to the name first, but
  -- only as far as the longest name needs; then to the bars; and only what is
  -- still over after that widens the name column. So a narrow panel squeezes the
  -- name before it gives up pan, and a wide one does not leave a gap of nothing
  -- between short names and their buttons.
  local name_w, vol_w, pan_w = UIScale.round(48), UIScale.round(56), UIScale.round(36)
  local left = width - fixed - name_w - vol_w - pan_w
  if left < 0 then
    -- Really no room: pan goes, and the name and volume share what there is.
    left = left + pan_w + gap
    pan_w = 0
    fixed = fixed - gap
  end
  local function give(current, target)
    local add = math.max(0, math.min(left, target - current))
    left = left - add
    return current + add
  end
  name_w = give(name_w, math.max(name_w, state.name_need))
  vol_w = give(vol_w, UIScale.round(120))
  if pan_w > 0 then pan_w = give(pan_w, UIScale.round(64)) end
  vol_w = give(vol_w, UIScale.round(220))
  if pan_w > 0 then pan_w = give(pan_w, UIScale.round(110)) end
  name_w = math.max(UIScale.round(30), name_w + math.max(0, left))
  return {
    gap = gap, row_h = row_h, btn_w = btn_w, arm = arm_w > 0, num_w = num_w, color_w = color_w,
    vol_w = math.floor(vol_w), pan_w = math.floor(pan_w), name_w = math.floor(name_w), indent = indent
  }
end

local function draw_row(ctx, settings, row, lay, width)
  local track = row.track
  r.ImGui_PushID(ctx, tostring(track))
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local selected = r.IsTrackSelected(track)
  if selected then
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + width, y + lay.row_h, Theme.colors.accent_soft, UIScale.px(3))
  end

  if settings.show_colors then
    if row.color then
      r.ImGui_DrawList_AddRectFilled(dl, x, y + 1, x + UIScale.round(4), y + lay.row_h - 1, row.color, UIScale.px(2))
    end
    r.ImGui_Dummy(ctx, UIScale.round(4), lay.row_h)
    r.ImGui_SameLine(ctx, 0, lay.gap)
  end

  -- Number and name are one click target: the whole left part selects.
  local nx, ny = r.ImGui_GetCursorScreenPos(ctx)
  local click_w = lay.num_w + lay.name_w
  local indent = settings.indent_folders and math.min(row.depth, 6) * lay.indent or 0
  local renaming = state.rename and state.rename.track == track
  if renaming then
    r.ImGui_Dummy(ctx, lay.num_w + indent, lay.row_h)
    r.ImGui_SameLine(ctx, 0, 0)
    draw_rename(ctx, row, math.max(UIScale.round(30), lay.name_w - indent - lay.gap))
    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_Dummy(ctx, lay.gap, lay.row_h)
  else
    if r.ImGui_InvisibleButton(ctx, "##name", click_w, lay.row_h) then click_track(ctx, row) end
    if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then begin_rename(row) end
    if r.ImGui_BeginPopupContextItem(ctx, "##track_list_row_menu") then
      if r.ImGui_MenuItem(ctx, "Show in arrange and mixer") then show_in_reaper(row) end
      if not row.master and r.ImGui_MenuItem(ctx, "Rename") then begin_rename(row) end
      r.ImGui_EndPopup(ctx)
    end
  end
  local text_y = ny + (lay.row_h - r.ImGui_GetTextLineHeight(ctx)) * 0.5
  if settings.show_numbers then
    r.ImGui_DrawList_AddText(dl, nx, text_y, Theme.colors.text_dim, row.number)
  end
  local name_x = nx + lay.num_w + indent
  if not renaming then
    r.ImGui_DrawList_PushClipRect(dl, name_x, y, nx + click_w - lay.gap, y + lay.row_h, true)
    r.ImGui_DrawList_AddText(dl, name_x, text_y, Theme.colors.text, row.name)
    r.ImGui_DrawList_PopClipRect(dl)
  end
  if row.folder and not renaming then
    -- A folder is told apart by a line under its name, not by a wider font.
    local tw = r.ImGui_CalcTextSize(ctx, row.name)
    local ux2 = math.min(name_x + tw, nx + click_w - lay.gap)
    r.ImGui_DrawList_AddLine(dl, name_x, y + lay.row_h - 2, ux2, y + lay.row_h - 2, Theme.colors.text_dim, UIScale.px(1))
  end

  -- Mute and solo go through the control-surface calls, so grouped tracks and
  -- REAPER's own solo rules behave as they do on the track panel.
  if lay.arm then
    r.ImGui_SameLine(ctx, 0, lay.gap)
    if row.master then
      r.ImGui_Dummy(ctx, lay.btn_w, lay.row_h)
    else
      local armed = r.GetMediaTrackInfo_Value(track, "I_RECARM") == 1
      if toggle_button(ctx, "##arm", "R", armed, Theme.colors.danger, lay.btn_w, lay.row_h) then
        r.CSurf_OnRecArmChangeEx(track, armed and 0 or 1, true)
        undo(armed and "unarm" or "arm")
      end
    end
  end
  r.ImGui_SameLine(ctx, 0, lay.gap)
  local muted = r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1
  if toggle_button(ctx, "##mute", "M", muted, Theme.colors.warning, lay.btn_w, lay.row_h) then
    r.CSurf_OnMuteChangeEx(track, muted and 0 or 1, true)
    undo(muted and "unmute" or "mute")
  end
  r.ImGui_SameLine(ctx, 0, lay.gap)
  local soloed = (r.GetMediaTrackInfo_Value(track, "I_SOLO") or 0) ~= 0
  if toggle_button(ctx, "##solo", "S", soloed, Theme.colors.accent, lay.btn_w, lay.row_h) then
    r.CSurf_OnSoloChangeEx(track, soloed and 0 or 1, true)
    undo(soloed and "unsolo" or "solo")
  end

  r.ImGui_SameLine(ctx, 0, lay.gap)
  local vol = r.GetMediaTrackInfo_Value(track, "D_VOL") or 1
  local db = db_from_vol(vol)
  local span = VOL_MAX_DB - VOL_MIN_DB
  local vol_label = vol <= 0.0000001 and "-inf" or string.format("%.1f dB", db)
  local delta, reset, done = bar(ctx, "##vol", lay.vol_w, lay.row_h, (db - VOL_MIN_DB) / span, vol_label, false, -VOL_MIN_DB / span)
  if reset or delta ~= 0 then
    local new_db = reset and 0 or math.max(VOL_MIN_DB, math.min(VOL_MAX_DB, db + delta * span))
    r.CSurf_OnVolumeChangeEx(track, vol_from_db(new_db), false, true)
  end
  if reset or done then undo("volume") end

  if lay.pan_w > 0 then
    r.ImGui_SameLine(ctx, 0, lay.gap)
    local pan = r.GetMediaTrackInfo_Value(track, "D_PAN") or 0
    delta, reset, done = bar(ctx, "##pan", lay.pan_w, lay.row_h, (pan + 1) * 0.5, pan_label(pan), true)
    if reset or delta ~= 0 then
      local new_pan = reset and 0 or math.max(-1, math.min(1, pan + delta * 2))
      r.CSurf_OnPanChangeEx(track, new_pan, false, true)
    end
    if reset or done then undo("pan") end
  end
  r.ImGui_PopID(ctx)
end

-- Only the rows in view are drawn; the rest is one empty block above and one
-- below, so a project of a few hundred tracks costs the same as one of twenty.
local function draw_rows(ctx, settings, rows, lay, width, view_h)
  local step = lay.row_h + UIScale.round(2)
  local scroll = r.ImGui_GetScrollY(ctx)
  local first = math.max(1, math.floor(scroll / step) + 1)
  local last = math.min(#rows, first + math.ceil(view_h / step) + 1)
  if first > 1 then r.ImGui_Dummy(ctx, 1, (first - 1) * step - UIScale.round(2)) end
  for i = first, last do draw_row(ctx, settings, rows[i], lay, width) end
  if last < #rows then r.ImGui_Dummy(ctx, 1, (#rows - last) * step - UIScale.round(2)) end
end

local function draw_options(ctx, app, settings)
  if not r.ImGui_BeginPopup(ctx, "##track_list_options") then return end
  local function option(label, key)
    local changed, value = r.ImGui_Checkbox(ctx, label, settings[key] == true)
    if changed then
      settings[key] = value
      if app.save_settings then app.save_settings() end
    end
  end
  option("Returns at the bottom", "returns_at_bottom")
  option("Master at the bottom", "show_master")
  r.ImGui_Separator(ctx)
  option("Indent folders", "indent_folders")
  option("Track numbers", "show_numbers")
  option("Track colours", "show_colors")
  option("Record arm", "show_arm")
  r.ImGui_Separator(ctx)
  -- Shown as the height a row gets, stored as the padding that makes it.
  local pad = math.max(1, math.min(14, math.floor(tonumber(settings.row_pad) or 1)))
  local row_px = math.floor(r.ImGui_GetTextLineHeight(ctx) + 2 * UIScale.round(pad) + 0.5)
  r.ImGui_SetNextItemWidth(ctx, UIScale.round(140))
  local pad_changed, new_pad = r.ImGui_SliderInt(ctx, "Row height", pad, 1, 14, tostring(row_px) .. " px")
  if pad_changed then settings.row_pad = new_pad end
  if r.ImGui_IsItemDeactivatedAfterEdit(ctx) and app.save_settings then app.save_settings() end
  r.ImGui_Separator(ctx)
  option("Only tracks shown in the track panel", "only_visible")
  r.ImGui_EndPopup(ctx)
end

function M.init(app)
  ensure_settings(app)
end

function M.draw(app)
  local ctx = app.ctx
  local settings = ensure_settings(app)
  local width, height = r.ImGui_GetContentRegionAvail(ctx)
  width = math.max(UIScale.round(140), width or UIScale.round(320))
  height = math.max(UIScale.round(80), (height or UIScale.round(320)) - UI.info_line_height(ctx))

  local options_w = UIScale.text_button_w(ctx, "Options", UIScale.round(60))
  local gap = UIScale.gap(6)
  local changed, value = UI.search_input(ctx, "##track_list_search", "Search tracks", state.search, width - options_w - gap)
  if changed then state.search = value end
  r.ImGui_SameLine(ctx, 0, gap)
  if r.ImGui_Button(ctx, "Options##track_list", options_w, 0) then r.ImGui_OpenPopup(ctx, "##track_list_options") end
  draw_options(ctx, app, settings)

  refresh(settings)
  local measure_key = tostring(settings.indent_folders) .. tostring(UIScale.value())
  if measure_key ~= state.measure_key then state.measure_key, state.name_need = measure_key, nil end
  -- A double-click resets; the drag that follows while the button is still
  -- down must not move the value away again.
  if state.reset_hold and not r.ImGui_IsMouseDown(ctx, 0) then state.reset_hold = false end

  -- Lower rows than the rest of Workbench: this is a list to read down.
  local pad_x = select(1, r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding()))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), pad_x or UIScale.round(4),
    UIScale.round(math.max(1, math.min(14, math.floor(tonumber(settings.row_pad) or 1)))))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), UIScale.gap(4), UIScale.round(2))
  local ok, err = pcall(function()
    local list_w = width - UIScale.round(12)
    local lay = layout(ctx, settings, list_w)
    local step = lay.row_h + UIScale.round(2)
    local toolbar_h = r.ImGui_GetFrameHeightWithSpacing(ctx) + UIScale.round(6)
    local body_h = math.max(UIScale.round(40), height - toolbar_h)
    -- The bottom block takes what it needs, up to 40% of the room; past that it
    -- scrolls by itself.
    local bottom_h = 0
    if #state.bottom > 0 then
      bottom_h = math.min(#state.bottom * step + UIScale.round(4), math.floor(body_h * 0.4))
      bottom_h = math.max(bottom_h, step + UIScale.round(4))
    end
    local divider_h = bottom_h > 0 and UIScale.round(7) or 0
    local top_h = math.max(UIScale.round(24), body_h - bottom_h - divider_h)
    if r.ImGui_BeginChild(ctx, "##track_list_rows", 0, top_h, 0) then
      if #state.rows == 0 then
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, state.search ~= "" and "No tracks match" or "No tracks")
      else
        draw_rows(ctx, settings, state.rows, lay, list_w, top_h)
      end
      r.ImGui_EndChild(ctx)
    end
    if bottom_h > 0 then
      local dl = r.ImGui_GetWindowDrawList(ctx)
      local x, y = r.ImGui_GetCursorScreenPos(ctx)
      local line_y = y + math.floor(divider_h * 0.5) - UIScale.round(1)
      r.ImGui_DrawList_AddLine(dl, x, line_y, x + width, line_y, Theme.colors.border, UIScale.px(1))
      r.ImGui_Dummy(ctx, 1, divider_h - UIScale.round(2))
      if r.ImGui_BeginChild(ctx, "##track_list_bottom", 0, bottom_h, 0) then
        draw_rows(ctx, settings, state.bottom, lay, list_w, bottom_h)
        r.ImGui_EndChild(ctx)
      end
    end
  end)
  r.ImGui_PopStyleVar(ctx, 2)
  if not ok then error(err, 0) end

  local info = "Track List | " .. tostring(#state.rows + state.return_count) .. " tracks"
  if settings.returns_at_bottom then info = info .. " | " .. tostring(state.return_count) .. " returns" end
  UI.draw_info_line(ctx, info, {
    details = "Click: select | Ctrl/Shift: more | Double-click a name: rename | Drag a bar: change | Shift: fine | Double-click a bar: reset"
  })
end

return M
