local r = reaper
local Theme = require("core.theme")
local UI = require("core.ui")
local UIScale = require("core.ui_scale")
local json = require("core.json")
local Selection = require("core.selection")
local NoteFilter = require("core.note_filter")
-- Shared with the standalone TK Notes script: both ship their own copy of this
-- file and agree on the note format, not on one installed file.
local ok_store, Store = pcall(require, "core.notes_store")
if not ok_store then Store = nil end

local M = {
  id = "notes",
  title = "Notes",
  icon = "NOT",
  version = "0.4.0"
}

local EXT_NAMESPACE = "TK_WORKBENCH_NOTES"
local DEFAULT_NOTE_COLOR = 0x2A303AFF
local DEFAULT_TEXT_COLOR = 0xE6EDF3FF
local DEFAULT_FONT_SIZE = 14
local DEFAULT_FONT_FAMILY = "sans-serif"

local FONT_FAMILIES = {
  "sans-serif",
  "serif",
  "monospace",
  "cursive",
  "Arial",
  "Courier New",
  "Times New Roman",
  "Verdana",
  "Georgia",
  "Comic Sans MS"
}

local TEXT_COLOR_PRESETS = {
  { name = "White", color = 0xFFFFFFFF },
  { name = "Black", color = 0x000000FF },
  { name = "Red", color = 0xFF4444FF },
  { name = "Orange", color = 0xFF9933FF },
  { name = "Yellow", color = 0xFFDD33FF },
  { name = "Green", color = 0x44CC66FF },
  { name = "Cyan", color = 0x44BBDDFF },
  { name = "Blue", color = 0x5588EEFF },
  { name = "Purple", color = 0xAA55DDFF },
  { name = "Pink", color = 0xFF66AAFF },
  { name = "Gray", color = 0x999999FF },
  { name = "Brown", color = 0xAA7744FF }
}

local defaults = {
  active_context = "project",
  auto_context = true,
  auto_save_interval = 1.0,
  show_empty_contexts = true,
  block_height = 120,
  track_note_indicator = "off",
  track_note_char = "\xE2\x80\xA2"
}

local MIN_BLOCK_HEIGHT = 70
local MAX_BLOCK_HEIGHT = 1200
local MIN_FONT_SIZE = 10
local MAX_FONT_SIZE = 32
local FONT_SIZE_STEP = 2
local EDITOR_BASELINE_RATIO = 0.8

local LIST_MODES = { none = true, bullet = true, numbered = true, checkbox = true }
local NOTE_STATUS_MESSAGES = { ["Could not save notes"] = true, ["Notes saved"] = true }

local state = {
  context_id = nil,
  context_info = nil,
  blocks = {},
  dirty = false,
  last_edit_time = 0,
  next_id = 1,
  loaded = false,
  font_cache = {},
  shared_rev = 0,
  shared_checked_at = 0,
  -- Freehand drawing, ported from TK Notes. The mode is a property of the panel,
  -- not of a block, so switching it does not count as an edit to the note.
  drawing_enabled = false,
  eraser_enabled = false,
  drawing_color = { r = 1.0, g = 0.25, b = 0.25, a = 1.0 },
  drawing_thickness = 2.0,
  drawing_block = nil,
  current_stroke = {}
}

local selection_recency = {
  seq = 0,
  item_seq = 0,
  track_seq = 0,
  region_seq = 0,
  item_sig = nil,
  track_sig = nil,
  region_sig = nil
}

local function bump_recency(kind, sig)
  local sig_key = kind .. "_sig"
  if selection_recency[sig_key] == sig then return end
  selection_recency[sig_key] = sig
  if sig == nil then return end
  selection_recency.seq = selection_recency.seq + 1
  selection_recency[kind .. "_seq"] = selection_recency.seq
end

local function request_keyboard_capture(ctx)
  if not r.ImGui_SetNextFrameWantCaptureKeyboard then return end
  local ok = pcall(r.ImGui_SetNextFrameWantCaptureKeyboard, ctx, true)
  if not ok then pcall(r.ImGui_SetNextFrameWantCaptureKeyboard, ctx) end
end

local function copy_default(value)
  if type(value) ~= "table" then return value end
  local target = {}
  for key, child in pairs(value) do target[key] = copy_default(child) end
  return target
end

local function ensure_settings(app)
  app.settings.notes = app.settings.notes or {}
  local settings = app.settings.notes
  local changed = false
  for key, value in pairs(defaults) do
    if settings[key] == nil then
      settings[key] = copy_default(value)
      changed = true
    end
  end
  if settings.active_context ~= "global" and settings.active_context ~= "project" and settings.active_context ~= "track" and settings.active_context ~= "item" and settings.active_context ~= "region" then settings.active_context = "project" end
  settings.auto_save_interval = math.max(0.2, math.min(10, tonumber(settings.auto_save_interval) or defaults.auto_save_interval))
  settings.block_height = math.max(70, math.min(260, tonumber(settings.block_height) or defaults.block_height))
  if settings.track_note_indicator ~= "suffix" then settings.track_note_indicator = "off" end
  settings.track_note_char = tostring(settings.track_note_char or defaults.track_note_char)
  if settings.track_note_char:match("^%s*$") then settings.track_note_char = defaults.track_note_char end
  if changed and app.save_settings then app.save_settings() end
  return settings
end

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

local function clear_note_status(app)
  if app and NOTE_STATUS_MESSAGES[app.status] then app.status = "Ready" end
end

local function native_color_to_u32(native, alpha)
  native = tonumber(native) or 0
  if native == 0 then return nil end
  alpha = alpha or 0x66
  if r.ColorFromNative then
    local ok, red, green, blue = pcall(r.ColorFromNative, native & 0xFFFFFF)
    if ok and red and green and blue then return ((red & 0xFF) << 24) | ((green & 0xFF) << 16) | ((blue & 0xFF) << 8) | (alpha & 0xFF) end
  end
  local red = native & 0xFF
  local green = (native >> 8) & 0xFF
  local blue = (native >> 16) & 0xFF
  return (red << 24) | (green << 16) | (blue << 8) | (alpha & 0xFF)
end

local function track_color(track)
  if not track or not r.GetTrackColor then return nil end
  return native_color_to_u32(r.GetTrackColor(track), 0x66)
end

local function item_color(item)
  if not item then return nil end
  if r.GetDisplayedMediaItemColor then return native_color_to_u32(r.GetDisplayedMediaItemColor(item), 0x66) end
  return native_color_to_u32(r.GetMediaItemInfo_Value(item, "I_CUSTOMCOLOR"), 0x66)
end

local function read_proj_ext_state(project, key)
  if r.GetSetProjExtState then
    local _, value = r.GetSetProjExtState(project or 0, EXT_NAMESPACE, key, "")
    return value or ""
  end
  if r.GetProjExtState then
    local ok, value = r.GetProjExtState(project or 0, EXT_NAMESPACE, key)
    if (ok == true or ok == 1) and value then return value end
  end
  return ""
end

local function write_proj_ext_state(project, key, value)
  if r.GetSetProjExtState then
    r.GetSetProjExtState(project or 0, EXT_NAMESPACE, key, value or "")
    return true
  end
  if r.SetProjExtState then
    local ok = r.SetProjExtState(project or 0, EXT_NAMESPACE, key, value or "")
    return ok == true or ok == 1
  end
  return false
end

local function read_ext_state(key)
  if r.HasExtState and r.HasExtState(EXT_NAMESPACE, key) then return r.GetExtState(EXT_NAMESPACE, key) or "" end
  return ""
end

local function write_ext_state(key, value)
  r.SetExtState(EXT_NAMESPACE, key, value or "", true)
  return true
end

local function project_label(selection)
  local project = selection.project or {}
  return project.name or "Project Notes"
end

local function track_label(selection)
  local track = selection.track
  if not track then return "No track selected" end
  return string.format("%02d - %s", track.index or 0, track.name or "Track")
end

local function item_label(selection)
  local item = selection.item
  if not item then return "No item selected" end
  return item.take_name or "Item"
end

local function marker_region_color(color)
  color = tonumber(color) or 0
  if color == 0 then return nil end
  return native_color_to_u32(color & 0xFFFFFF, 0x66)
end

local function notes_cursor_position(project)
  local proj = project or 0
  local playing = false
  if r.GetPlayStateEx then playing = (r.GetPlayStateEx(proj) & 1) == 1
  elseif r.GetPlayState then playing = (r.GetPlayState() & 1) == 1 end
  if playing then
    if r.GetPlayPositionEx then return r.GetPlayPositionEx(proj) end
    if r.GetPlayPosition then return r.GetPlayPosition() end
  end
  if r.GetCursorPositionEx then return r.GetCursorPositionEx(proj) end
  if r.GetCursorPosition then return r.GetCursorPosition() end
  return 0
end

local function project_is_playing(project)
  local proj = project or 0
  if r.GetPlayStateEx then return (r.GetPlayStateEx(proj) & 1) == 1 end
  if r.GetPlayState then return (r.GetPlayState() & 1) == 1 end
  return false
end

local function marker_region_ui_selected(proj, enum_index)
  if not r.GetRegionOrMarker or not r.GetRegionOrMarkerInfo_Value then return false end
  local marker = r.GetRegionOrMarker(proj, enum_index, "")
  if not marker then return false end
  local ok, selected = pcall(r.GetRegionOrMarkerInfo_Value, proj, marker, "B_UISEL")
  return ok and selected == 1
end

local function selected_marker_region(proj)
  if not r.GetRegionOrMarker or not r.GetRegionOrMarkerInfo_Value or not r.CountProjectMarkers then return nil end
  local _, marker_count, region_count = r.CountProjectMarkers(proj)
  local total = (marker_count or 0) + (region_count or 0)
  local marker_hit
  for index = 0, total - 1 do
    local retval, isrgn, pos, _, name, num, color = r.EnumProjectMarkers3(proj, index)
    if retval and retval ~= 0 and marker_region_ui_selected(proj, index) then
      local hit = { type = isrgn and "region" or "marker", number = num, name = name or "", color = color, pos = pos }
      if isrgn then return hit end
      marker_hit = marker_hit or hit
    end
  end
  return marker_hit
end

local function marker_region_at_cursor(proj)
  if not r.GetLastMarkerAndCurRegion or not r.EnumProjectMarkers3 then return nil end
  local cursor = notes_cursor_position(proj)
  local mark_idx, rgn_idx = r.GetLastMarkerAndCurRegion(proj, cursor)
  if rgn_idx and rgn_idx >= 0 then
    local retval, isrgn, pos, _, name, num, color = r.EnumProjectMarkers3(proj, rgn_idx)
    if retval and retval ~= 0 and isrgn then
      return { type = "region", number = num, name = name or "", color = color, pos = pos }
    end
  end
  if mark_idx and mark_idx >= 0 then
    local retval, isrgn, pos, _, name, num, color = r.EnumProjectMarkers3(proj, mark_idx)
    if retval and retval ~= 0 and not isrgn then
      return { type = "marker", number = num, name = name or "", color = color, pos = pos }
    end
  end
  return nil
end

local function region_at_cursor(proj)
  if not r.GetLastMarkerAndCurRegion or not r.EnumProjectMarkers3 then return nil end
  local cursor = notes_cursor_position(proj)
  local _, rgn_idx = r.GetLastMarkerAndCurRegion(proj, cursor)
  if rgn_idx and rgn_idx >= 0 then
    local retval, isrgn, pos, _, name, num, color = r.EnumProjectMarkers3(proj, rgn_idx)
    if retval and retval ~= 0 and isrgn then
      return { type = "region", number = num, name = name or "", color = color, pos = pos }
    end
  end
  return nil
end

local function selected_marker(proj)
  if not r.EnumProjectMarkers3 or not r.CountProjectMarkers then return nil end
  local _, marker_count, region_count = r.CountProjectMarkers(proj)
  local total = (marker_count or 0) + (region_count or 0)
  for index = 0, total - 1 do
    local retval, isrgn, pos, _, name, num, color = r.EnumProjectMarkers3(proj, index)
    if retval and retval ~= 0 and not isrgn and marker_region_ui_selected(proj, index) then
      return { type = "marker", number = num, name = name or "", color = color, pos = pos }
    end
  end
  return nil
end

local function current_marker_region(project)
  if not r.EnumProjectMarkers3 then return nil end
  local proj = project or 0
  -- During playback regions follow the play cursor first: a region has duration, a marker is only a point
  if project_is_playing(proj) then
    local play_region = region_at_cursor(proj)
    if play_region then return play_region end
  end
  -- Markers are a point in time and stay click-only: a selected (clicked) marker wins so its notes stay visible
  local marker = selected_marker(proj)
  if marker then return marker end
  -- Regions follow the edit/play cursor - no click needed, even if another region is still selected
  local at_cursor = region_at_cursor(proj)
  if at_cursor then return at_cursor end
  -- Fallback: a selected region when the cursor is outside every region
  local sel = selected_marker_region(proj)
  if sel and sel.type == "region" then return sel end
  return nil
end

local function resolve_context(app, settings)
  local selection = app.selection or {}
  local project = Selection.valid_project(selection.project and selection.project.pointer or 0)
  local proj_tag = tostring(project)
  local context = settings.active_context or "project"
  -- Checked rather than trusted. A pointer that outlived the thing it names is
  -- still a non-nil value, so "if item then" lets it straight through to
  -- BR_GetMediaItemGUID, which rejects it by throwing.
  local sel_item = Selection.valid_item(selection.item and selection.item.pointer or nil)
  local sel_track = Selection.valid_track(selection.track and selection.track.pointer or nil)
  local region_hit = selected_marker_region(project)
  local item_sig = (sel_item and r.BR_GetMediaItemGUID) and r.BR_GetMediaItemGUID(sel_item) or nil
  local track_sig = (sel_track and r.GetTrackGUID) and r.GetTrackGUID(sel_track) or (sel_track and tostring(sel_track)) or nil
  local region_sig = region_hit and (region_hit.type .. "::" .. tostring(region_hit.number)) or nil
  bump_recency("item", item_sig)
  bump_recency("track", track_sig)
  bump_recency("region", region_sig)
  if settings.auto_context then
    local play_region = project_is_playing(project) and region_at_cursor(project) or nil
    local region_fresh = region_sig ~= nil
      and selection_recency.region_seq > selection_recency.item_seq
      and selection_recency.region_seq > selection_recency.track_seq
    if play_region then
      context = "region"
    elseif region_fresh then
      context = "region"
    elseif sel_item and r.BR_GetMediaItemGUID then
      context = "item"
    elseif sel_track then
      context = "track"
    elseif region_sig ~= nil then
      context = "region"
    else
      context = "project"
    end
  end
  if context == "global" then
    return { id = "global|GLOBAL", storage = "global", key = "GLOBAL::blocks", label = "Global Notes", can_edit = true, kind = "global" }
  end
  if context == "project" then
    return { id = "project|" .. proj_tag .. "|PROJECT", storage = "project", project = project, key = "PROJECT::blocks", label = project_label(selection), can_edit = true, kind = "project" }
  end
  if context == "track" then
    local track = Selection.valid_track(selection.track and selection.track.pointer or nil)
    local guid = track and r.GetTrackGUID and r.GetTrackGUID(track) or nil
    if not guid or guid == "" then return { id = "track|none", storage = "project", project = project, key = "", label = "No track selected", can_edit = false, kind = "track" } end
    return { id = "track|" .. proj_tag .. "|" .. guid, storage = "track", project = project, key = guid .. "::blocks", label = track_label(selection), can_edit = true, kind = "track", track = track, context_color = track_color(track) }
  end
  if context == "item" then
    if not r.BR_GetMediaItemGUID then return { id = "item|nosws", storage = "project", project = project, key = "", label = "SWS required for item notes", can_edit = false, kind = "item" } end
    local item = Selection.valid_item(selection.item and selection.item.pointer or nil)
    local guid = item and r.BR_GetMediaItemGUID(item) or nil
    if not guid or guid == "" then return { id = "item|none", storage = "project", project = project, key = "", label = "No item selected", can_edit = false, kind = "item" } end
    return { id = "item|" .. proj_tag .. "|" .. guid, storage = "project", project = project, key = "ITEM::" .. guid .. "::blocks", label = item_label(selection), can_edit = true, kind = "item", item = item, context_color = item_color(item) }
  end
  if context == "region" then
    if not r.GetLastMarkerAndCurRegion or not r.EnumProjectMarkers3 then return { id = "region|unsupported", storage = "project", project = project, key = "", label = "Marker/Region notes not supported", can_edit = false, kind = "region" } end
    local mr = current_marker_region(project)
    if not mr then return { id = "region|none", storage = "project", project = project, key = "", label = "No region/marker at cursor", can_edit = false, kind = "region" } end
    local prefix = mr.type == "region" and "RGN" or "MARK"
    local short = mr.type == "region" and "R" or "M"
    local name_suffix = (mr.name ~= "") and (" - " .. mr.name) or ""
    return { id = "region|" .. proj_tag .. "|" .. prefix .. "|" .. tostring(mr.number), storage = "project", project = project, key = prefix .. "::" .. tostring(mr.number) .. "::blocks", label = short .. tostring(mr.number) .. name_suffix, can_edit = true, kind = "region", context_color = marker_region_color(mr.color) }
  end
  return { id = "project|" .. proj_tag .. "|PROJECT", storage = "project", project = project, key = "PROJECT::blocks", label = project_label(selection), can_edit = true, kind = "project" }
end

local function new_block(title, body)
  local id = "block_" .. tostring(state.next_id)
  state.next_id = state.next_id + 1
  local use_context_color = state.context_info and (state.context_info.kind == "track" or state.context_info.kind == "item" or state.context_info.kind == "region") or false
  return { id = id, title = title or "Notes", body = body or "", collapsed = false, use_context_color = use_context_color, note_color = DEFAULT_NOTE_COLOR, text_color = DEFAULT_TEXT_COLOR, line_colors = {}, font_size = DEFAULT_FONT_SIZE, font_family = DEFAULT_FONT_FAMILY, align = "left", strokes = {}, list_mode = "none", checkbox_lines = {}, images = {}, height = defaults.block_height, created_at = os.time(), updated_at = os.time() }
end

local function normalize_color(value, fallback)
  value = tonumber(value)
  if not value then return fallback end
  return math.floor(value) & 0xFFFFFFFF
end

local function opaque_color(value, fallback)
  return (normalize_color(value, fallback) & 0xFFFFFF00) | 0xFF
end

local function normalize_font_size(value)
  return math.max(MIN_FONT_SIZE, math.min(MAX_FONT_SIZE, math.floor((tonumber(value) or DEFAULT_FONT_SIZE) + 0.5)))
end

local function normalize_font_family(value)
  value = tostring(value or DEFAULT_FONT_FAMILY)
  for _, family in ipairs(FONT_FAMILIES) do
    if value == family then return family end
  end
  return DEFAULT_FONT_FAMILY
end

local function normalize_strokes(value)
  local out = {}
  if type(value) ~= "table" then return out end
  for _, stroke in ipairs(value) do
    if type(stroke) == "table" and type(stroke.points) == "table" and #stroke.points > 1 then
      local points = {}
      for _, point in ipairs(stroke.points) do
        if tonumber(point.x) and tonumber(point.y) then
          points[#points + 1] = { x = tonumber(point.x), y = tonumber(point.y) }
        end
      end
      if #points > 1 then
        local colour = type(stroke.color) == "table" and stroke.color or {}
        out[#out + 1] = {
          color = { r = tonumber(colour.r) or 1, g = tonumber(colour.g) or 0,
                    b = tonumber(colour.b) or 0, a = tonumber(colour.a) or 1 },
          thickness = math.max(1, math.min(12, tonumber(stroke.thickness) or 2)),
          points = points
        }
      end
    end
  end
  return out
end

local function normalize_align(value)
  if value == "center" or value == "right" then return value end
  return "left"
end

local function normalize_list_mode(value)
  value = tostring(value or "none")
  return LIST_MODES[value] and value or "none"
end

local function normalize_line_colors(line_colors)
  local result = {}
  if type(line_colors) ~= "table" then return result end
  for key, value in pairs(line_colors) do
    local line = tonumber(key)
    if line and line >= 1 and tonumber(value) then result[math.floor(line)] = opaque_color(value, DEFAULT_TEXT_COLOR) end
  end
  return result
end

local function encode_line_colors(line_colors)
  local result = {}
  for line, color in pairs(normalize_line_colors(line_colors)) do result[tostring(line)] = opaque_color(color, DEFAULT_TEXT_COLOR) end
  return result
end

local function copy_line_colors(line_colors)
  local result = {}
  for line, color in pairs(normalize_line_colors(line_colors)) do result[line] = color end
  return result
end

local function normalize_checkbox_lines(lines)
  local result = {}
  if type(lines) ~= "table" then return result end
  for key, value in pairs(lines) do
    local line = tonumber(key)
    if line and line >= 1 and value == true then result[math.floor(line)] = true end
  end
  return result
end

local function encode_checkbox_lines(lines)
  local result = {}
  for line in pairs(normalize_checkbox_lines(lines)) do result[tostring(line)] = true end
  return result
end

local function copy_checkbox_lines(lines)
  local result = {}
  for line in pairs(normalize_checkbox_lines(lines)) do result[line] = true end
  return result
end

local function normalize_images(images)
  local result = {}
  if type(images) ~= "table" then return result end
  for _, image in ipairs(images) do
    if type(image) == "table" then
      local path = tostring(image.path or "")
      if path ~= "" then
        result[#result + 1] = {
          id = tonumber(image.id) or #result + 1,
          path = path,
          width = math.max(1, tonumber(image.width) or 150),
          height = math.max(1, tonumber(image.height) or 100),
          pos_x = math.max(0, tonumber(image.pos_x) or 10),
          pos_y = math.max(0, tonumber(image.pos_y) or 10),
          scale = math.max(10, math.min(200, math.floor((tonumber(image.scale) or 100) + 0.5)))
        }
      end
    end
  end
  return result
end

local function encode_images(images)
  local result = {}
  for _, image in ipairs(images or {}) do
    if type(image) == "table" and image.path and image.path ~= "" then
      result[#result + 1] = {
        id = tonumber(image.id) or #result + 1,
        path = tostring(image.path),
        width = math.max(1, tonumber(image.width) or 150),
        height = math.max(1, tonumber(image.height) or 100),
        pos_x = math.max(0, tonumber(image.pos_x) or 10),
        pos_y = math.max(0, tonumber(image.pos_y) or 10),
        scale = math.max(10, math.min(200, math.floor((tonumber(image.scale) or 100) + 0.5)))
      }
    end
  end
  return result
end

local function copy_images(images)
  return encode_images(images)
end

local function destroy_image_texture(image)
  if not image or not image.texture then return end
  if r.ImGui_DestroyImage then pcall(r.ImGui_DestroyImage, image.texture) end
  image.texture = nil
end

local function clear_block_images(block)
  if not block then return end
  for _, image in ipairs(block.images or {}) do destroy_image_texture(image) end
  block.images = {}
  block.selected_image_id = nil
end

local function release_blocks_images(blocks)
  for _, block in ipairs(blocks or {}) do
    for _, image in ipairs(block.images or {}) do destroy_image_texture(image) end
  end
end

local function prepare_block(block, info)
  if block.use_context_color == nil then block.use_context_color = info and (info.kind == "track" or info.kind == "item") or false end
  if tonumber(block.note_color) == nil then block.note_color = DEFAULT_NOTE_COLOR end
  if tonumber(block.text_color) == nil then block.text_color = DEFAULT_TEXT_COLOR end
  block.line_colors = normalize_line_colors(block.line_colors)
  block.font_size = normalize_font_size(block.font_size)
  block.font_family = normalize_font_family(block.font_family)
  block.align = normalize_align(block.align)
  block.strokes = normalize_strokes(block.strokes)
  block.list_mode = normalize_list_mode(block.list_mode)
  block.checkbox_lines = normalize_checkbox_lines(block.checkbox_lines)
  if type(block.images) ~= "table" then block.images = {} end
  block.height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, tonumber(block.height) or defaults.block_height))
end

local function effective_note_color(block, info)
  if block.use_context_color and info and info.context_color then return info.context_color end
  return normalize_color(block.note_color, DEFAULT_NOTE_COLOR)
end

local function normalize_blocks(blocks)
  local result = {}
  if type(blocks) == "table" then
    for _, block in ipairs(blocks) do
      if type(block) == "table" then
        local clean = {
          id = tostring(block.id or "block_" .. tostring(state.next_id)),
          title = tostring(block.title or "Notes"),
          body = tostring(block.body or ""),
          collapsed = block.collapsed == true,
          use_context_color = block.use_context_color,
          note_color = normalize_color(block.note_color, DEFAULT_NOTE_COLOR),
          text_color = opaque_color(block.text_color, DEFAULT_TEXT_COLOR),
          line_colors = normalize_line_colors(block.line_colors),
          font_size = normalize_font_size(block.font_size),
          font_family = normalize_font_family(block.font_family),
          align = normalize_align(block.align),
          strokes = normalize_strokes(block.strokes),
          list_mode = normalize_list_mode(block.list_mode),
          checkbox_lines = normalize_checkbox_lines(block.checkbox_lines),
          images = normalize_images(block.images),
          height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, tonumber(block.height) or defaults.block_height)),
          created_at = tonumber(block.created_at) or os.time(),
          updated_at = tonumber(block.updated_at) or os.time()
        }
        result[#result + 1] = clean
        local number = tonumber(clean.id:match("block_(%d+)"))
        if number and number >= state.next_id then state.next_id = number + 1 end
      end
    end
  end
  if #result == 0 then result[1] = new_block("Notes", "") end
  return result
end

local TRACK_PEXT_KEY = "TK_WB_NOTE"
local B64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function base64_encode(s)
  if not s or s == "" then return "" end
  local out, acc, bits = {}, 0, 0
  for i = 1, #s do
    acc = acc * 256 + s:byte(i)
    bits = bits + 8
    while bits >= 6 do
      bits = bits - 6
      local idx = math.floor(acc / (2 ^ bits)) % 64
      out[#out + 1] = B64_ALPHABET:sub(idx + 1, idx + 1)
      acc = acc % (2 ^ bits)
    end
  end
  if bits > 0 then
    local idx = math.floor((acc * (2 ^ (6 - bits))) % 64)
    out[#out + 1] = B64_ALPHABET:sub(idx + 1, idx + 1)
  end
  while #out % 4 ~= 0 do out[#out + 1] = "=" end
  return table.concat(out)
end

local function base64_decode(s)
  if not s or s == "" then return "" end
  local dec = {}
  for i = 1, #B64_ALPHABET do dec[B64_ALPHABET:sub(i, i)] = i - 1 end
  local out, acc, bits = {}, 0, 0
  for c in s:gmatch(".") do
    local v = dec[c]
    if v then
      acc = acc * 64 + v
      bits = bits + 6
      if bits >= 8 then
        bits = bits - 8
        out[#out + 1] = string.char(math.floor(acc / (2 ^ bits)) % 256)
        acc = acc % (2 ^ bits)
      end
    end
  end
  return table.concat(out)
end

local function get_track_pext_note(track)
  if not track or not r.GetSetMediaTrackInfo_String then return "" end
  local ok, value = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. TRACK_PEXT_KEY, "", false)
  if not ok or not value or value == "" then return "" end
  local first = value:sub(1, 1)
  if first == "[" or first == "{" then return value end
  local decoded = base64_decode(value)
  return decoded or ""
end

local function set_track_pext_note(track, value)
  if not track or not r.GetSetMediaTrackInfo_String then return end
  local stored = (value and value ~= "") and base64_encode(value) or ""
  r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. TRACK_PEXT_KEY, stored, true)
end

local function blocks_have_content(blocks)
  if type(blocks) ~= "table" then return false end
  for _, block in ipairs(blocks) do
    if type(block) == "table" then
      if type(block.body) == "string" and block.body:match("%S") then return true end
      if type(block.images) == "table" and #block.images > 0 then return true end
      if type(block.title) == "string" and block.title ~= "" and block.title ~= "Notes" then return true end
    end
  end
  return false
end

-- For the track marker: text, an image or a drawing. A title alone does not
-- count, or every empty TK Notes tab would mark its track.
local function blocks_have_note(blocks)
  if type(blocks) ~= "table" then return false end
  for _, block in ipairs(blocks) do
    -- REAPER's own track note does not count for the marker, as before
    if type(block) == "table" and not (Store and Store.is_reaper(block)) then
      if type(block.body) == "string" and block.body:match("%S") then return true end
      if type(block.images) == "table" and #block.images > 0 then return true end
      if type(block.strokes) == "table" and #block.strokes > 0 then return true end
    end
  end
  return false
end

local function strip_track_marker(name, char)
  local base = tostring(name or "")
  if char == nil or char == "" then return (base:gsub("%s+$", "")) end
  while true do
    local trimmed = base:gsub("%s+$", "")
    if #char > 0 and trimmed:sub(-#char) == char then
      base = trimmed:sub(1, #trimmed - #char)
    else
      return trimmed
    end
  end
end

local function apply_track_marker(track, has_note, want_suffix, char)
  if not track or not r.GetSetMediaTrackInfo_String then return end
  local ok, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  if not ok then return end
  name = name or ""
  local base = strip_track_marker(name, char)
  local desired = base
  if want_suffix and has_note and char ~= "" then
    desired = (base == "") and char or (base .. " " .. char)
  end
  if desired ~= name then r.GetSetMediaTrackInfo_String(track, "P_NAME", desired, true) end
end

local STORE_OWNER = "workbench"

-- Maps this module's context descriptor onto the shared store's. Returns nil for
-- anything the shared store does not cover -- marker and region notes keep their
-- existing storage untouched -- so those paths fall through unchanged below.
local function store_context(info)
  if not Store or not Store.has_json or not Store.has_json() then return nil end
  if not info or not info.can_edit then return nil end
  if info.kind == "global" then return { kind = "global" } end
  if info.kind == "project" then return { kind = "project", project = info.project } end
  if info.kind == "track" then
    if not info.track then return nil end
    local guid = info.key and info.key:match("^(.+)::blocks$") or nil
    if not guid or guid == "" then return nil end
    return { kind = "track", project = info.project, guid = guid, track = info.track, reaper_note = true }
  end
  if info.kind == "item" then
    local guid = info.key and info.key:match("^ITEM::(.+)::blocks$") or nil
    if not guid or guid == "" then return nil end
    -- The item pointer lets the shared store rebuild the identifier TK Notes
    -- used to file this item under, so its existing note is found and adopted.
    return { kind = "item", project = info.project, guid = guid, item = info.item }
  end
  return nil
end

local function read_blocks(info)
  if not info or not info.can_edit then return { new_block("Notes", "") } end
  local shared_ctx = store_context(info)
  if shared_ctx then
    local ok, doc = pcall(Store.ensure, shared_ctx, STORE_OWNER)
    if ok and doc then
      state.shared_rev = doc.rev or 0
      state.shared_signature = Store.content_signature(doc, "tk")
      state.shared_known_ids = Store.block_ids(doc)
      local blocks = normalize_blocks(Store.to_workbench(doc))
      if #blocks > 0 then return blocks end
      return { new_block("Notes", "") }
    end
  end
  local raw
  if info.storage == "track" then
    if not info.track then return { new_block("Notes", "") } end
    raw = get_track_pext_note(info.track)
    if raw == "" and info.key and info.key ~= "" then
      local legacy = read_proj_ext_state(info.project, info.key)
      if legacy ~= "" then set_track_pext_note(info.track, legacy); raw = legacy end
    end
  elseif not info.key or info.key == "" then
    return { new_block("Notes", "") }
  elseif info.storage == "global" then
    raw = read_ext_state(info.key)
  else
    raw = read_proj_ext_state(info.project, info.key)
  end
  if raw == "" then return { new_block("Notes", "") } end
  local ok, decoded = pcall(json.decode, raw)
  if not ok then return { new_block("Notes", "") } end
  return normalize_blocks(decoded)
end

local function encode_blocks(blocks)
  local clean = {}
  for _, block in ipairs(blocks or {}) do
    clean[#clean + 1] = {
      id = tostring(block.id or "block"),
      title = tostring(block.title or "Notes"),
      body = tostring(block.body or ""),
      collapsed = block.collapsed == true,
      use_context_color = block.use_context_color == true,
      note_color = normalize_color(block.note_color, DEFAULT_NOTE_COLOR),
      text_color = opaque_color(block.text_color, DEFAULT_TEXT_COLOR),
      line_colors = encode_line_colors(block.line_colors),
      font_size = normalize_font_size(block.font_size),
      font_family = normalize_font_family(block.font_family),
      align = normalize_align(block.align),
      strokes = normalize_strokes(block.strokes),
      list_mode = normalize_list_mode(block.list_mode),
      checkbox_lines = encode_checkbox_lines(block.checkbox_lines),
      images = encode_images(block.images),
      height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, tonumber(block.height) or defaults.block_height)),
      created_at = tonumber(block.created_at) or os.time(),
      updated_at = tonumber(block.updated_at) or os.time()
    }
  end
  local ok, encoded = pcall(json.encode, clean)
  if not ok or not encoded then return nil end
  return encoded
end

local function write_blocks(info, blocks)
  if not info or not info.can_edit then return false end
  local shared_ctx = store_context(info)
  if shared_ctx then
    local ok, result = pcall(function()
      local stored = Store.load(shared_ctx, STORE_OWNER)
      -- apply, not merge: what this module shows is the full membership, so a
      -- block deleted here must not come back from the stored copy. The stored
      -- copy only supplies the bits TK Notes owns and this module cannot show.
      local doc, carried = Store.apply(Store.from_workbench(blocks, STORE_OWNER), stored, STORE_OWNER, state.shared_known_ids)
      -- A save that changes nothing is not made: it would only push this view
      -- over whatever the other window may have written in the meantime.
      local signature = Store.own_signature(doc, carried, "tk")
      if signature and signature == state.shared_signature then return true end
      local written = Store.save(shared_ctx, doc, STORE_OWNER)
      state.shared_signature = signature
      state.shared_known_ids = Store.block_ids(doc)
      -- Remember what we just wrote, so our own save is not mistaken for someone
      -- else's change on the next poll. If the save carried over notes this panel
      -- is not showing, the revision is left behind on purpose so the next poll
      -- fetches them.
      if (carried or 0) == 0 then state.shared_rev = doc.rev or state.shared_rev end
      return written
    end)
    if ok and result then return true end
  end
  if info.storage == "track" then
    if not info.track then return false end
    if blocks_have_content(blocks) then
      local encoded = encode_blocks(blocks)
      if not encoded then return false end
      set_track_pext_note(info.track, encoded)
    else
      set_track_pext_note(info.track, "")
    end
    return true
  end
  if not info.key or info.key == "" then return false end
  local encoded = encode_blocks(blocks)
  if not encoded then return false end
  if info.storage == "global" then return write_ext_state(info.key, encoded) end
  return write_proj_ext_state(info.project, info.key, encoded)
end

local function update_active_track_marker(app)
  local info = state.context_info
  if not info or info.kind ~= "track" or not info.track then return end
  local settings = app and app.settings and app.settings.notes
  if not settings or settings.track_note_indicator ~= "suffix" then return end
  apply_track_marker(info.track, blocks_have_note(state.blocks), true, settings.track_note_char or defaults.track_note_char)
end

-- Optional plain-text copy of the note in the project folder. Shared with the
-- standalone TK Notes: one switch for both (ExtState TK_NOTES/txt_export) and
-- the same file name and layout, so whichever app saved last wrote the same
-- file. A TK Notes tab is a block here, so blocks become "=== title ==="
-- sections exactly as tabs do there. Global notes and never-saved projects
-- have no project folder and are skipped. Keep in step with TxtExport in
-- FX/TK_NOTES.lua.
local NoteTxt = { last_written = {} }

function NoteTxt.enabled()
  return r.GetExtState("TK_NOTES", "txt_export") == "1"
end

function NoteTxt.set_enabled(on)
  r.SetExtState("TK_NOTES", "txt_export", on and "1" or "0", true)
  NoteTxt.last_written = {}
end

function NoteTxt.project_location(proj)
  if not proj or not r.EnumProjects then return nil end
  local i = 0
  while true do
    local p, fn = r.EnumProjects(i, "")
    if not p then return nil end
    if p == proj then
      if not fn or fn == "" then return nil end
      local dir, file = fn:match("^(.*)[/\\]([^/\\]+)$")
      if not dir then return nil end
      return dir, (file:gsub("%.[Rr][Pp][Pp]%-?%w*$", ""))
    end
    i = i + 1
  end
end

function NoteTxt.safe_name(s)
  s = tostring(s or ""):gsub('[<>:"/\\|%?%*%c]', "_"):gsub("^%s+", ""):gsub("[%s%.]+$", "")
  if #s > 60 then s = s:sub(1, 60) end
  return s
end

function NoteTxt.plain(text)
  return (tostring(text or ""):gsub("{s=%d+}", ""):gsub("{/s}", ""):gsub("%*%*", ""))
end

-- Path of the .txt for the context on screen and its folder, or nil.
function NoteTxt.target(info)
  if not info or not info.can_edit or info.kind == "global" then return nil end
  local proj = info.project
  if proj == 0 or proj == nil then proj = r.EnumProjects(-1, "") end
  local dir, proj_name = NoteTxt.project_location(proj)
  if not dir then return nil end
  local suffix
  if info.kind == "project" then
    suffix = ""
  elseif info.kind == "track" and info.track then
    local _, name = r.GetTrackName(info.track, "")
    suffix = " - Track - " .. NoteTxt.safe_name((name and name ~= "") and name or "Track")
  elseif info.kind == "item" and info.item then
    local name = "Item"
    local take = r.GetActiveTake(info.item)
    if take then
      local _, tn = r.GetTakeName(take)
      if tn and tn ~= "" then name = tn:gsub("%.%w+$", "") end
    end
    local guid = r.BR_GetMediaItemGUID and r.BR_GetMediaItemGUID(info.item) or ""
    suffix = " - Item - " .. NoteTxt.safe_name(name) .. " " .. tostring(guid):gsub("[{}%-]", ""):sub(1, 6)
  elseif info.kind == "region" then
    -- Workbench only: TK Notes has no region notes.
    suffix = " - Region - " .. NoteTxt.safe_name(info.label or "Region")
  else
    return nil
  end
  return dir .. "/" .. proj_name .. " - Notes" .. suffix .. ".txt", dir
end

function NoteTxt.write(info, blocks)
  if not NoteTxt.enabled() then return end
  local path = NoteTxt.target(info)
  if not path then return end
  local body
  if #blocks > 1 then
    local parts = {}
    for idx, block in ipairs(blocks) do
      parts[#parts + 1] = "=== " .. (block.title or ("Tab " .. idx)) .. " ===\n" .. NoteTxt.plain(block.body)
    end
    body = table.concat(parts, "\n\n")
  else
    body = NoteTxt.plain(blocks[1] and blocks[1].body or "")
  end
  if NoteTxt.last_written[path] == body then return end
  if body:match("^%s*$") and not r.file_exists(path) then return end
  local file = io.open(path, "w")
  if not file then return end
  file:write(body)
  file:close()
  NoteTxt.last_written[path] = body
end

-- Opens the file manager on the .txt (selected), or on the project folder if
-- the file is not there yet. Linux file managers cannot select a file.
function NoteTxt.reveal(info)
  local path, dir = NoteTxt.target(info)
  if not path then return end
  local os_name = r.GetOS()
  local exists = r.file_exists(path)
  if os_name:match("^Win") then
    path, dir = path:gsub("/", "\\"), dir:gsub("/", "\\")
    r.ExecProcess(exists and ('explorer.exe /select,"' .. path .. '"') or ('explorer.exe "' .. dir .. '"'), -1)
  elseif os_name:match("^OSX") or os_name:match("^macOS") then
    r.ExecProcess(exists and ('/usr/bin/open -R "' .. path .. '"') or ('/usr/bin/open "' .. dir .. '"'), -1)
  else
    r.ExecProcess('xdg-open "' .. dir .. '"', -1)
  end
end

local function save_current(app)
  if not state.dirty then clear_note_status(app); return true end
  if not write_blocks(state.context_info, state.blocks) then return false end
  NoteTxt.write(state.context_info, state.blocks)
  update_active_track_marker(app)
  state.dirty = false
  clear_note_status(app)
  return true
end

local function mark_dirty(block)
  if block then block.updated_at = os.time() end
  state.dirty = true
  state.last_edit_time = now()
end

-- Picks up edits made in the standalone TK Notes while this panel is open. Only
-- runs when nothing here is waiting to be saved: unsaved typing always wins over
-- a refresh, otherwise a slow poll could undo what someone is in the middle of.
local SHARED_POLL_INTERVAL = 0.75

local function refresh_from_shared_store(app)
  if state.dirty or not state.loaded then return end
  local info = state.context_info
  local shared_ctx = info and store_context(info)
  if not shared_ctx then return end
  local moment = now()
  if moment - (state.shared_checked_at or 0) < SHARED_POLL_INTERVAL then return end
  state.shared_checked_at = moment
  local ok, rev = pcall(Store.peek, shared_ctx)
  local own_changed = ok and Store.reaper_changed(shared_ctx)
  if not ok or not rev or (rev == (state.shared_rev or 0) and not own_changed) then return end
  release_blocks_images(state.blocks)
  state.blocks = read_blocks(info)
  state.dirty = false
  if app then app.status = own_changed and "Notes updated from REAPER" or "Notes updated from TK Notes" end
end

local function load_context(app, info)
  save_current(app)
  release_blocks_images(state.blocks)
  state.context_id = info.id
  state.context_info = info
  state.blocks = read_blocks(info)
  state.dirty = false
  state.loaded = true
end

local function ensure_context(app)
  local settings = ensure_settings(app)
  local info = resolve_context(app, settings)
  local reload = (not state.loaded) or (state.context_id ~= info.id)
  if not reload and info.kind == "track" and info.track and state.context_info and state.context_info.track ~= info.track then
    reload = true
  end
  if reload then load_context(app, info) else state.context_info = info end
  return settings, info
end

local function add_block()
  state.blocks[#state.blocks + 1] = new_block("Notes", "")
  mark_dirty(state.blocks[#state.blocks])
end

local function duplicate_block(index)
  local source = state.blocks[index]
  if not source then return end
  local block = new_block(source.title .. " Copy", source.body)
  block.collapsed = false
  block.height = source.height
  block.use_context_color = source.use_context_color
  block.note_color = source.note_color
  block.text_color = source.text_color
  block.line_colors = copy_line_colors(source.line_colors)
  block.font_size = normalize_font_size(source.font_size)
  block.font_family = normalize_font_family(source.font_family)
  block.list_mode = normalize_list_mode(source.list_mode)
  block.checkbox_lines = copy_checkbox_lines(source.checkbox_lines)
  block.images = copy_images(source.images)
  table.insert(state.blocks, index + 1, block)
  mark_dirty(block)
end

local function remove_block(index)
  if Store and Store.is_reaper(state.blocks[index])
    and r.MB("This is REAPER's own track note. Deleting it here also deletes it in REAPER.", "Notes", 1) ~= 1 then return end
  if #state.blocks <= 1 then
    state.blocks[1].body = ""
    state.blocks[1].title = "Notes"
    state.blocks[1].collapsed = false
    state.blocks[1].line_colors = {}
    state.blocks[1].font_size = DEFAULT_FONT_SIZE
    state.blocks[1].font_family = DEFAULT_FONT_FAMILY
    state.blocks[1].list_mode = "none"
    state.blocks[1].checkbox_lines = {}
    -- Drawings and alignment belong to the note's content, so they go with it.
    -- Leaving the strokes behind would clear the text and keep the doodle on top
    -- of the empty note.
    state.blocks[1].align = "left"
    state.blocks[1].strokes = {}
    clear_block_images(state.blocks[1])
    mark_dirty(state.blocks[1])
    return
  end
  clear_block_images(state.blocks[index])
  table.remove(state.blocks, index)
  mark_dirty()
end

local function context_button(ctx, app, settings, id, label, active, enabled, width)
  if enabled == false and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
  local active_bg = Theme.colors.accent & 0xFFFFFFAA
  if active then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), active_bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.text_for_background(active_bg, Theme.colors.text, nil, 4.5))
  end
  if r.ImGui_Button(ctx, label, width or 0, 0) then
    save_current(app)
    if id == "auto" then
      settings.auto_context = not settings.auto_context
    else
      settings.auto_context = false
      settings.active_context = id
    end
    state.loaded = false
    if app.save_settings then app.save_settings() end
  end
  if active then r.ImGui_PopStyleColor(ctx, 2) end
  if enabled == false and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
end

local CONTEXT_ITEMS = {
  { id = "auto", label = "Auto" },
  { id = "global", label = "Global" },
  { id = "project", label = "Project" },
  { id = "track", label = "Track" },
  { id = "item", label = "Item" },
  { id = "region", label = "Region" },
}

local function draw_context_bar(app, settings, info, width)
  local ctx = app.ctx
  local gap = UIScale.gap(4)
  local panel_w = width or UIScale.round(320)

  -- How narrow a button may get is decided by the longest label, measured rather
  -- than assumed so it still holds at another font size or UI scale. The old
  -- floor was a flat 48px, which six buttons could not honour below a 308px
  -- panel: they simply carried on past the edge.
  local label_w = 0
  for _, item in ipairs(CONTEXT_ITEMS) do
    local w = r.ImGui_CalcTextSize and r.ImGui_CalcTextSize(ctx, item.label) or (#item.label * UIScale.round(7))
    if (w or 0) > label_w then label_w = w end
  end
  local pad = UIScale.round(8)
  if r.ImGui_GetStyleVar and r.ImGui_StyleVar_FramePadding then
    local px = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
    if px and px > 0 then pad = px end
  end
  local min_button = label_w + pad * 2 + UIScale.round(2)

  -- As many as fit on a row, the rest wrap onto the next. A notes panel has
  -- vertical room going spare and no horizontal room at all, and switching
  -- context is the thing you do most here - so wrapping beats hiding them
  -- behind a menu, which would cost a click every time.
  local columns = math.floor((panel_w + gap) / (min_button + gap))
  columns = math.max(1, math.min(#CONTEXT_ITEMS, columns))
  -- Spread evenly over however many rows that takes. Fitting as many as possible
  -- on the first row would leave a 5 and a 1, which reads as something broken
  -- rather than as a deliberate second row.
  local rows = math.ceil(#CONTEXT_ITEMS / columns)
  columns = math.ceil(#CONTEXT_ITEMS / rows)
  local button_w = math.max(UIScale.round(24), (panel_w - gap * (columns - 1)) / columns)

  local active_for = {
    auto = settings.auto_context == true,
    global = settings.auto_context ~= true and settings.active_context == "global",
    project = info.kind == "project",
    track = info.kind == "track",
    item = info.kind == "item",
    region = info.kind == "region",
  }
  local enabled_for = {
    item = r.BR_GetMediaItemGUID ~= nil,
    region = r.GetLastMarkerAndCurRegion ~= nil,
  }
  for index, item in ipairs(CONTEXT_ITEMS) do
    -- every column but the first continues the row; the first starts a new one
    if index > 1 and (index - 1) % columns ~= 0 then r.ImGui_SameLine(ctx, 0, gap) end
    context_button(ctx, app, settings, item.id, item.label, active_for[item.id],
      enabled_for[item.id] ~= false, button_w)
  end
end

local function info_text(settings, info)
  local mode = settings.auto_context and "Auto" or "Manual"
  local status = state.dirty and "unsaved" or "saved"
  local blocks = tostring(#state.blocks) .. " block" .. (#state.blocks == 1 and "" or "s")
  return mode .. " | " .. tostring(info.label or "Notes") .. " | " .. blocks .. " | " .. status
end

local function push_note_style(ctx, note_color, text_color)
  local count = 0
  if r.ImGui_Col_FrameBg then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), note_color); count = count + 1 end
  if r.ImGui_Col_FrameBgHovered then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), note_color); count = count + 1 end
  if r.ImGui_Col_FrameBgActive then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), note_color); count = count + 1 end
  if r.ImGui_Col_Text then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text_color); count = count + 1 end
  return count
end

local function pop_note_style(ctx, count)
  if count and count > 0 then r.ImGui_PopStyleColor(ctx, count) end
end

local function draw_color_popup(ctx, block, info)
  if not r.ImGui_BeginPopup(ctx, "##note_colors") then return end
  local changed = false
  if info and (info.kind == "track" or info.kind == "item") then
    local c, value = r.ImGui_Checkbox(ctx, "Use context color", block.use_context_color == true)
    if c then block.use_context_color = value; changed = true end
  end
  local flags = r.ImGui_ColorEditFlags_NoInputs and r.ImGui_ColorEditFlags_NoInputs() or 0
  local disabled = block.use_context_color == true and info and info.context_color ~= nil
  if disabled and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
  local c, value = r.ImGui_ColorEdit4(ctx, "Note", block.note_color or DEFAULT_NOTE_COLOR, flags)
  if c then block.note_color = value; block.use_context_color = false; changed = true end
  if disabled and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
  local text_color = opaque_color(block.text_color, DEFAULT_TEXT_COLOR)
  c, value = r.ImGui_ColorEdit4(ctx, "Text", text_color, flags)
  if c then block.text_color = opaque_color(value, DEFAULT_TEXT_COLOR); changed = true end
  if changed then mark_dirty(block) end
  r.ImGui_EndPopup(ctx)
end

-- Strokes keep their colour as four 0..1 floats, the way TK Notes writes them,
-- so both apps read the same numbers straight from the note.
local function pack_stroke_color(colour)
  local function byte(value, fallback)
    local number = tonumber(value)
    if not number then number = fallback end
    if number < 0 then number = 0 elseif number > 1 then number = 1 end
    return math.floor(number * 255 + 0.5)
  end
  return (byte(colour.r, 1) << 24) | (byte(colour.g, 0) << 16) | (byte(colour.b, 0) << 8) | byte(colour.a, 1)
end

-- Drawing controls, matching what TK Notes offers: the mode itself, a colour,
-- a thickness, an eraser, and a way to wipe this note's drawings.
local function draw_drawing_popup(ctx, block)
  if not r.ImGui_BeginPopup(ctx, "##note_draw") then return end
  local changed_mode, drawing = r.ImGui_Checkbox(ctx, "Drawing", state.drawing_enabled == true)
  if changed_mode then
    state.drawing_enabled = drawing
    if drawing then state.eraser_enabled = false end
    state.drawing_block, state.current_stroke = nil, {}
  end
  local changed_eraser, eraser = r.ImGui_Checkbox(ctx, "Eraser", state.eraser_enabled == true)
  if changed_eraser then
    state.eraser_enabled = eraser
    if eraser then state.drawing_enabled = false end
    state.drawing_block, state.current_stroke = nil, {}
  end

  r.ImGui_Separator(ctx)
  if r.ImGui_ColorEdit4 then
    local flags = r.ImGui_ColorEditFlags_NoInputs and r.ImGui_ColorEditFlags_NoInputs() or 0
    local packed = pack_stroke_color(state.drawing_color)
    local ok, value = r.ImGui_ColorEdit4(ctx, "Color", packed, flags)
    if ok then
      state.drawing_color = {
        r = ((value >> 24) & 0xFF) / 255, g = ((value >> 16) & 0xFF) / 255,
        b = ((value >> 8) & 0xFF) / 255, a = (value & 0xFF) / 255
      }
    end
  end
  r.ImGui_SetNextItemWidth(ctx, UIScale.round(120))
  local size_ok, size = r.ImGui_SliderDouble(ctx, "Thickness", state.drawing_thickness, 1, 12, "%.0f px")
  if size_ok then state.drawing_thickness = size end

  if #(block.strokes or {}) > 0 then
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Clear Drawings On This Note") then
      block.strokes = {}
      mark_dirty(block)
    end
  end
  r.ImGui_EndPopup(ctx)
end

local function draw_font_size_popup(ctx, block)
  if not r.ImGui_BeginPopup(ctx, "##font_size") then return end
  local value = normalize_font_size(block.font_size)
  local family = normalize_font_family(block.font_family)
  local changed = false
  if r.ImGui_Button(ctx, "-", UIScale.round(24), 0) then value = normalize_font_size(value - 1); changed = true end
  r.ImGui_SameLine(ctx)
  r.ImGui_SetNextItemWidth(ctx, UIScale.round(120))
  local slider_changed, slider_value = r.ImGui_SliderInt(ctx, "##font_size_slider", value, MIN_FONT_SIZE, MAX_FONT_SIZE, "%d px")
  if slider_changed then value = normalize_font_size(slider_value); changed = true end
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "+", UIScale.round(24), 0) then value = normalize_font_size(value + 1); changed = true end
  r.ImGui_Separator(ctx)
  r.ImGui_Text(ctx, "Font")
  for _, option in ipairs(FONT_FAMILIES) do
    if r.ImGui_MenuItem(ctx, option, nil, option == family) then family = option; changed = true end
  end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "Reset", nil, false, value ~= DEFAULT_FONT_SIZE or family ~= DEFAULT_FONT_FAMILY) then value = DEFAULT_FONT_SIZE; family = DEFAULT_FONT_FAMILY; changed = true end
  if changed then block.font_size = value; block.font_family = family; mark_dirty(block) end
  r.ImGui_EndPopup(ctx)
end

local function clamp_caret(text, caret)
  caret = tonumber(caret) or 0
  if caret < 0 then return 0 end
  local length = #(text or "")
  if caret > length then return length end
  return caret
end

local function ensure_body_editor(block)
  block.editor = block.editor or { caret = #(block.body or ""), active = false, preferred_x = nil, selection_start = #(block.body or ""), selection_end = #(block.body or ""), selection_anchor = #(block.body or ""), mouse_selecting = false, scroll_y = 0, scrollbar_dragging = false, scrollbar_drag_offset = 0, last_caret = #(block.body or "") }
  block.editor.scroll_y = tonumber(block.editor.scroll_y) or 0
  block.editor.caret = clamp_caret(block.body or "", block.editor.caret)
  block.editor.selection_start = clamp_caret(block.body or "", block.editor.selection_start or block.editor.caret)
  block.editor.selection_end = clamp_caret(block.body or "", block.editor.selection_end or block.editor.caret)
  block.editor.selection_anchor = clamp_caret(block.body or "", block.editor.selection_anchor or block.editor.caret)
  return block.editor
end

local function clear_selection(editor, caret)
  caret = caret or editor.caret or 0
  editor.selection_start = caret
  editor.selection_end = caret
  editor.selection_anchor = caret
end

local function selection_range(editor)
  if not editor or editor.selection_start == editor.selection_end then return nil end
  local start_pos = editor.selection_start or 0
  local end_pos = editor.selection_end or start_pos
  if end_pos < start_pos then start_pos, end_pos = end_pos, start_pos end
  return start_pos, end_pos
end

local function selected_text(text, editor)
  local start_pos, end_pos = selection_range(editor)
  if not start_pos or end_pos <= start_pos then return nil end
  return text:sub(start_pos + 1, end_pos)
end

local function delete_selection(text, editor)
  local start_pos, end_pos = selection_range(editor)
  if not start_pos then return text, editor.caret or 0, false end
  local new_text = (start_pos > 0 and text:sub(1, start_pos) or "") .. text:sub(end_pos + 1)
  editor.caret = start_pos
  clear_selection(editor, start_pos)
  return new_text, start_pos, true
end

local function bold_candidate(text, editor)
  text = tostring(text or "")
  local start_pos, end_pos = selection_range(editor)
  if not start_pos then
    local caret = clamp_caret(text, editor.caret or 0)
    local new_text = (caret > 0 and text:sub(1, caret) or "") .. "****" .. text:sub(caret + 1)
    return new_text, caret + 2, caret + 2, caret + 2
  end
  local selected = text:sub(start_pos + 1, end_pos)
  if #selected >= 4 and selected:sub(1, 2) == "**" and selected:sub(-2) == "**" then
    local inner = selected:sub(3, -3)
    local new_text = (start_pos > 0 and text:sub(1, start_pos) or "") .. inner .. text:sub(end_pos + 1)
    return new_text, start_pos + #inner, start_pos, start_pos + #inner
  end
  if start_pos >= 2 and end_pos + 2 <= #text and text:sub(start_pos - 1, start_pos) == "**" and text:sub(end_pos + 1, end_pos + 2) == "**" then
    local new_text = text:sub(1, start_pos - 2) .. selected .. text:sub(end_pos + 3)
    return new_text, end_pos - 2, start_pos - 2, end_pos - 2
  end
  local new_text = (start_pos > 0 and text:sub(1, start_pos) or "") .. "**" .. selected .. "**" .. text:sub(end_pos + 1)
  return new_text, end_pos + 2, start_pos + 2, end_pos + 2
end

local function build_bold_lookup(text)
  local lookup = {}
  local active = false
  local index = 1
  text = tostring(text or "")
  while index <= #text do
    if index < #text and text:sub(index, index + 1) == "**" then
      active = not active
      index = index + 2
    else
      local next_index = utf8.offset(text, 2, index) or (#text + 1)
      if active then
        for pos = index, next_index - 1 do lookup[pos] = true end
      end
      index = next_index
    end
  end
  return lookup
end

local function set_clipboard(ctx, text)
  if not text or text == "" then return end
  if r.ImGui_SetClipboardText then
    local ok = pcall(r.ImGui_SetClipboardText, ctx, text)
    if ok then return end
  end
  if r.CF_SetClipboard then pcall(r.CF_SetClipboard, text) end
end

local function get_clipboard(ctx)
  if r.ImGui_GetClipboardText then
    local ok, value = pcall(r.ImGui_GetClipboardText, ctx)
    if ok and value then return value end
  end
  if r.CF_GetClipboard then
    local ok, value = pcall(r.CF_GetClipboard)
    if ok and value then return value end
  end
  return ""
end

local function insert_at(text, caret, value)
  local prefix = caret > 0 and text:sub(1, caret) or ""
  local suffix = text:sub(caret + 1)
  return prefix .. value .. suffix, caret + #value
end

local function trim_blank_tail_for_input(text, caret, value)
  if not value or value:match("^%s*$") then return text, caret end
  text = tostring(text or "")
  caret = clamp_caret(text, caret)
  local prefix = caret > 0 and text:sub(1, caret) or ""
  local suffix = text:sub(caret + 1)
  if suffix:match("^%s*$") and suffix:find("[\r\n]") then suffix = "" end
  return prefix .. suffix, caret
end

local function size_tag_len_at(text, pos)
  if pos < 1 or pos > #text or text:byte(pos) ~= 123 then return nil end
  local open = text:match("^{s=%d+}", pos)
  if open then return #open end
  if text:sub(pos, pos + 3) == "{/s}" then return 4 end
  return nil
end

local function size_tag_ending_at(text, caret)
  for start = math.max(1, caret - 10), caret do
    local len = size_tag_len_at(text, start)
    if len and start + len - 1 == caret then return start, len end
  end
  return nil
end

local function size_stack_at(text, pos)
  local stack = {}
  local sub = text:sub(1, pos)
  local i = 1
  local len = #sub
  while i <= len do
    local o = sub:match("^{s=(%d+)}", i)
    if o then
      stack[#stack + 1] = normalize_font_size(tonumber(o))
      i = i + #o + 4
    elseif sub:sub(i, i + 3) == "{/s}" then
      if #stack > 0 then table.remove(stack) end
      i = i + 4
    else
      i = i + 1
    end
  end
  return stack
end

local function delete_previous(text, caret)
  if caret <= 0 then return text, caret end
  local tag_start = size_tag_ending_at(text, caret)
  if tag_start then return text:sub(1, tag_start - 1) .. text:sub(caret + 1), tag_start - 1 end
  local start_pos = utf8.offset(text, -1, caret + 1) or caret
  return text:sub(1, start_pos - 1) .. text:sub(caret + 1), math.max(0, start_pos - 1)
end

local function delete_next(text, caret)
  local tag_len = size_tag_len_at(text, caret + 1)
  if tag_len then return text:sub(1, caret) .. text:sub(caret + tag_len + 1), caret end
  local start_pos = utf8.offset(text, 1, caret + 1)
  if not start_pos then return text, caret end
  local end_pos = utf8.offset(text, 2, caret + 1) or (#text + 1)
  return text:sub(1, start_pos - 1) .. text:sub(end_pos), caret
end

local function move_left(text, caret)
  if caret <= 0 then return 0 end
  local tag_start = size_tag_ending_at(text, caret)
  if tag_start then return tag_start - 1 end
  local start_pos = utf8.offset(text, -1, caret + 1)
  return start_pos and (start_pos - 1) or math.max(0, caret - 1)
end

local function move_right(text, caret)
  if caret >= #text then return #text end
  local tag_len = size_tag_len_at(text, caret + 1)
  if tag_len then return caret + tag_len end
  local end_pos = utf8.offset(text, 2, caret + 1)
  return end_pos and (end_pos - 1) or #text
end

-- Word-wise caret movement and deletion (Ctrl+arrows, Ctrl+Backspace/Delete),
-- behaving like a Windows text box. The text holds hidden formatting tags
-- ({s=N}, {/s} and **); those are treated as transparent here so a word jump
-- never stops inside one and a word delete never removes half of a pair.
-- Grouped in one table to spare top-level local slots.
-- Copied from the standalone TK Notes (FX/TK_NOTES.lua); keep the two the same.
local NoteWords = {}

function NoteWords.tokens(text)
  local toks = {}
  local len = #text
  local i = 1
  while i <= len do
    local b = text:byte(i)
    local e, cls
    if b == 123 then
      local open = text:match("^{s=%d+}", i)
      if open then
        e, cls = i + #open - 1, "fmt"
      elseif text:match("^{/s}", i) then
        e, cls = i + 3, "fmt"
      end
    elseif b == 42 and i < len and text:byte(i + 1) == 42 then
      e, cls = i + 1, "fmt"
    end
    if not e then
      local nxt = utf8.offset(text, 2, i)
      e = (nxt or (len + 1)) - 1
      if b == 10 then
        cls = "nl"
      elseif b == 32 or b == 9 or b == 13 then
        cls = "space"
      elseif b >= 128 or b == 39 or b == 95 or text:sub(i, i):match("%w") then
        -- Non-ASCII counts as a letter, and so does the apostrophe, so
        -- "don't" and "café" are one word each.
        cls = "word"
      else
        cls = "punct"
      end
    end
    toks[#toks + 1] = { s = i, e = e, cls = cls }
    i = e + 1
  end
  return toks
end

-- Caret position (0-based byte offset) of the start of the word before caret.
function NoteWords.left(text, caret)
  local toks = NoteWords.tokens(text)
  local k = #toks
  while k >= 1 and toks[k].e > caret do k = k - 1 end
  local skipped_space = false
  while k >= 1 and (toks[k].cls == "fmt" or toks[k].cls == "space") do
    if toks[k].cls == "space" then skipped_space = true end
    k = k - 1
  end
  if k < 1 then return 0 end
  if toks[k].cls == "nl" then
    -- Blanks at the start of a line stop at that line start; from the line
    -- start itself one more press steps back over the line break.
    if skipped_space then return toks[k].e end
    return toks[k].s - 1
  end
  local cls = toks[k].cls
  local start = toks[k].s
  while k >= 1 and (toks[k].cls == cls or toks[k].cls == "fmt") do
    if toks[k].cls == cls then start = toks[k].s end
    k = k - 1
  end
  return start - 1
end

-- Caret position of the start of the next word after caret (the word itself
-- and the blanks behind it are passed, as in Notepad and Word).
function NoteWords.right(text, caret)
  local toks = NoteWords.tokens(text)
  local n = #toks
  local k = 1
  while k <= n and toks[k].s <= caret do k = k + 1 end
  while k <= n and toks[k].cls == "fmt" do k = k + 1 end
  if k > n then return #text end
  if toks[k].cls == "nl" then return toks[k].e end
  local pos = caret
  local cls = toks[k].cls
  if cls ~= "space" then
    while k <= n and (toks[k].cls == cls or toks[k].cls == "fmt") do
      if toks[k].cls == cls then pos = toks[k].e end
      k = k + 1
    end
  end
  while k <= n and (toks[k].cls == "space" or toks[k].cls == "fmt") do
    if toks[k].cls == "space" then pos = toks[k].e end
    k = k + 1
  end
  return pos
end

-- Caret position of the end of the next word: blanks first, then the word,
-- stopping right after it. Used for Ctrl+Right and Ctrl+Shift+Right so a word
-- selection does not drag the trailing space along (Ctrl+Delete still uses
-- NoteWords.right and takes the space with it).
function NoteWords.word_end(text, caret)
  local toks = NoteWords.tokens(text)
  local n = #toks
  local k = 1
  while k <= n and toks[k].s <= caret do k = k + 1 end
  local pos = caret
  local skipped_space = false
  while k <= n and (toks[k].cls == "space" or toks[k].cls == "fmt") do
    if toks[k].cls == "space" then pos = toks[k].e; skipped_space = true end
    k = k + 1
  end
  if k > n then return #text end
  if toks[k].cls == "nl" then
    -- Trailing blanks stop at the line end; from the line end itself one
    -- more press steps over the line break.
    if skipped_space then return pos end
    return toks[k].e
  end
  local cls = toks[k].cls
  while k <= n and (toks[k].cls == cls or toks[k].cls == "fmt") do
    if toks[k].cls == cls then pos = toks[k].e end
    k = k + 1
  end
  return pos
end

-- Removes the visible text between two caret positions but keeps any
-- formatting tags inside the range, so bold and size pairs stay matched.
-- Returns new_text, the caret (= range start), the number of line breaks
-- removed (for shifting line colours), the range end after widening and the
-- tags that were kept in place.
function NoteWords.delete_range(text, a, b)
  if a > b then a, b = b, a end
  if a == b then return text, a, 0 end
  local kept = {}
  local removed_nl = 0
  for _, t in ipairs(NoteWords.tokens(text)) do
    if t.e > a and t.s <= b then
      -- A caret parked inside a tag widens the range to the whole tag.
      if t.s <= a then a = t.s - 1 end
      if t.e > b then b = t.e end
      if t.cls == "fmt" then
        kept[#kept + 1] = text:sub(t.s, t.e)
      elseif t.cls == "nl" then
        removed_nl = removed_nl + 1
      end
    end
  end
  return text:sub(1, a) .. table.concat(kept) .. text:sub(b + 1), a, removed_nl, b, table.concat(kept)
end

local function count_newlines(value)
  local count = 0
  for _ in tostring(value or ""):gmatch("\n") do count = count + 1 end
  return count
end

local function get_source_line_from_byte(text, byte_pos)
  text = tostring(text or "")
  byte_pos = tonumber(byte_pos) or 0
  if byte_pos <= 0 then return 1 end
  local count = 1
  for index = 1, math.min(byte_pos, #text) do
    if text:byte(index) == 10 then count = count + 1 end
  end
  return count
end

local function count_source_lines(text)
  return get_source_line_from_byte(text, #(text or ""))
end

local function selected_line_range(text, editor)
  local start_pos, end_pos = selection_range(editor)
  if not start_pos then
    local line = get_source_line_from_byte(text, editor and editor.caret or 0)
    return line, line
  end
  local end_byte = math.max(start_pos, end_pos - 1)
  return get_source_line_from_byte(text, start_pos), get_source_line_from_byte(text, end_byte)
end

local function shift_line_colors(line_colors, from_line, delta)
  if type(line_colors) ~= "table" or delta == 0 then return end
  local shifted = {}
  for line, color in pairs(line_colors) do
    if line >= from_line then
      local new_line = line + delta
      if new_line >= 1 then shifted[new_line] = color end
    else
      shifted[line] = color
    end
  end
  for line in pairs(line_colors) do line_colors[line] = nil end
  for line, color in pairs(shifted) do line_colors[line] = color end
end

local function shift_checkbox_lines(lines, from_line, delta)
  if type(lines) ~= "table" or delta == 0 then return end
  local shifted = {}
  for line, value in pairs(lines) do
    if line >= from_line then
      local new_line = line + delta
      if new_line >= 1 and value == true then shifted[new_line] = true end
    elseif value == true then
      shifted[line] = true
    end
  end
  for line in pairs(lines) do lines[line] = nil end
  for line, value in pairs(shifted) do lines[line] = value end
end

local function prune_line_colors(line_colors, text)
  if type(line_colors) ~= "table" then return end
  local max_line = count_source_lines(text)
  for line in pairs(line_colors) do
    if line < 1 or line > max_line then line_colors[line] = nil end
  end
end

local function prune_checkbox_lines(lines, text)
  if type(lines) ~= "table" then return end
  local max_line = count_source_lines(text)
  for line in pairs(lines) do
    if line < 1 or line > max_line then lines[line] = nil end
  end
end

local function update_line_colors_after_replace(block, old_text, replace_start, replace_end, insert_value, new_text)
  block.line_colors = normalize_line_colors(block.line_colors)
  block.checkbox_lines = normalize_checkbox_lines(block.checkbox_lines)
  local deleted_lines = count_newlines(tostring(old_text or ""):sub((replace_start or 0) + 1, replace_end or replace_start or 0))
  local inserted_lines = count_newlines(insert_value)
  if deleted_lines > 0 then
    local start_line = get_source_line_from_byte(old_text, replace_start or 0)
    for line = start_line + 1, start_line + deleted_lines do block.line_colors[line] = nil end
    for line = start_line + 1, start_line + deleted_lines do block.checkbox_lines[line] = nil end
    shift_line_colors(block.line_colors, start_line + deleted_lines + 1, -deleted_lines)
    shift_checkbox_lines(block.checkbox_lines, start_line + deleted_lines + 1, -deleted_lines)
  end
  if inserted_lines > 0 then
    local start_line = get_source_line_from_byte(old_text, replace_start or 0)
    shift_line_colors(block.line_colors, start_line + 1, inserted_lines)
    shift_checkbox_lines(block.checkbox_lines, start_line + 1, inserted_lines)
  end
  prune_line_colors(block.line_colors, new_text)
  prune_checkbox_lines(block.checkbox_lines, new_text)
end

local function apply_line_color(block, text, editor, color)
  block.line_colors = normalize_line_colors(block.line_colors)
  local start_line, end_line = selected_line_range(text, editor)
  for line = start_line, end_line do block.line_colors[line] = color and opaque_color(color, DEFAULT_TEXT_COLOR) or nil end
  mark_dirty(block)
end

local function has_line_color(line_colors, start_line, end_line)
  if type(line_colors) ~= "table" then return false end
  for line = start_line, end_line do
    if line_colors[line] then return true end
  end
  return false
end

local function source_line_bounds(text, source_line)
  text = tostring(text or "")
  source_line = math.max(1, tonumber(source_line) or 1)
  local line = 1
  local start_pos = 1
  local index = 1
  while index <= #text do
    if line == source_line then break end
    if text:byte(index) == 10 then line = line + 1; start_pos = index + 1 end
    index = index + 1
  end
  local end_pos = #text
  index = start_pos
  while index <= #text do
    if text:byte(index) == 10 then end_pos = index - 1; break end
    index = index + 1
  end
  return start_pos, end_pos
end

local function split_source_lines(text)
  text = tostring(text or "")
  local lines = {}
  local index = 1
  while index <= #text do
    local newline = text:find("\n", index, true)
    if newline then
      lines[#lines + 1] = { text = text:sub(index, newline - 1), newline = true }
      index = newline + 1
    else
      lines[#lines + 1] = { text = text:sub(index), newline = false }
      index = #text + 1
    end
  end
  if text:sub(-1) == "\n" then lines[#lines + 1] = { text = "", newline = false } end
  if #lines == 0 then lines[1] = { text = "", newline = false } end
  return lines
end

local function strip_list_prefix(line_text)
  line_text = tostring(line_text or "")
  local stripped = line_text:gsub("^•%s+", "", 1)
  if stripped ~= line_text then return stripped end
  stripped = line_text:gsub("^%d+%.%s+", "", 1)
  if stripped ~= line_text then return stripped end
  stripped = line_text:gsub("^%[[ xX]%]%s+", "", 1)
  return stripped
end

local function list_prefix_length(line_text)
  line_text = tostring(line_text or "")
  local prefix = line_text:match("^•%s+") or line_text:match("^%d+%.%s+") or line_text:match("^%[[ xX]%]%s+")
  return prefix and #prefix or 0
end

local function numbered_start_for_line(lines, source_line)
  for line = source_line - 1, 1, -1 do
    local number = lines[line] and lines[line].text:match("^(%d+)%.%s+")
    if number then return tonumber(number) + 1 end
  end
  return 1
end

local function marker_for_mode(mode, number)
  if mode == "bullet" then return "• " end
  if mode == "numbered" then return tostring(number or 1) .. ". " end
  if mode == "checkbox" then return "[ ] " end
  return ""
end

local function list_mode_from_line(line_text)
  if tostring(line_text or ""):match("^•%s+") then return "bullet" end
  if tostring(line_text or ""):match("^%d+%.%s+") then return "numbered" end
  if tostring(line_text or ""):match("^%[[ xX]%]%s+") then return "checkbox" end
  return "none"
end

local function next_list_marker(text, caret, mode)
  mode = normalize_list_mode(mode)
  local start_pos, end_pos = source_line_bounds(text, get_source_line_from_byte(text, caret))
  local line_text = tostring(text or ""):sub(start_pos, end_pos)
  if mode == "none" then mode = list_mode_from_line(line_text) end
  if mode == "numbered" then
    local number = tonumber(line_text:match("^(%d+)%.%s+")) or 0
    return marker_for_mode(mode, number + 1)
  end
  return marker_for_mode(mode, 1)
end

local function apply_list_mode_to_selection(block, text, editor, mode)
  mode = normalize_list_mode(mode)
  local lines = split_source_lines(text)
  local start_line, end_line = selected_line_range(text, editor)
  local number = numbered_start_for_line(lines, start_line)
  local caret_line = get_source_line_from_byte(text, editor.caret or 0)
  local caret_line_start = source_line_bounds(text, caret_line)
  local caret_column = (editor.caret or 0) - (caret_line_start - 1)
  local old_prefix_len = lines[caret_line] and list_prefix_length(lines[caret_line].text) or 0
  local content_column = math.max(0, caret_column - old_prefix_len)
  local new_caret_column = content_column
  for line = start_line, end_line do
    if lines[line] then
      local body = strip_list_prefix(lines[line].text)
      if mode == "none" then
        lines[line].text = body
        if line == caret_line then new_caret_column = math.min(#body, content_column) end
      else
        local prefix = marker_for_mode(mode, number)
        lines[line].text = prefix .. body
        if line == caret_line then new_caret_column = #prefix + math.min(#body, content_column) end
        if mode == "numbered" then number = number + 1 end
      end
    end
  end
  local parts = {}
  local new_caret = 0
  for line, entry in ipairs(lines) do
    if line < caret_line then new_caret = new_caret + #entry.text + (entry.newline and 1 or 0) end
    parts[#parts + 1] = entry.text
    if entry.newline then parts[#parts + 1] = "\n" end
  end
  if lines[caret_line] then new_caret = new_caret + math.min(#lines[caret_line].text, math.max(0, new_caret_column)) end
  block.list_mode = mode
  return table.concat(parts), new_caret
end

local function toggle_checkbox_line(block, line)
  local text = tostring(block.body or "")
  local start_pos, end_pos = source_line_bounds(text, line)
  local line_text = text:sub(start_pos, end_pos)
  local toggled = line_text
  if line_text:match("^%[[xX]%]%s+") then
    toggled = line_text:gsub("^%[[xX]%](%s+)", "[ ]%1", 1)
  elseif line_text:match("^%[ %]%s+") then
    toggled = line_text:gsub("^%[ %](%s+)", "[x]%1", 1)
  else
    toggled = "[x] " .. strip_list_prefix(line_text)
  end
  block.body = text:sub(1, start_pos - 1) .. toggled .. text:sub(end_pos + 1)
  mark_dirty(block)
end

local function get_note_font(ctx, family, font_size)
  if state.font_cache_ctx ~= ctx then
    state.font_cache = {}
    state.font_cache_ctx = ctx
  end
  local key = font_size and (family .. "|" .. font_size) or family
  local cached = state.font_cache[key]
  if cached then return cached end
  local ok, font
  if font_size then
    ok, font = pcall(r.ImGui_CreateFont, family, font_size)
  else
    ok, font = pcall(r.ImGui_CreateFont, family)
  end
  if not ok or not font then return nil end
  r.ImGui_Attach(ctx, font)
  state.font_cache[key] = font
  return font
end

local function file_exists(path)
  path = tostring(path or "")
  if path == "" then return false end
  if r.file_exists then return r.file_exists(path) end
  local file = io.open(path, "rb")
  if file then file:close(); return true end
  return false
end

local function validate_image_texture(texture)
  return texture ~= nil
end

local function load_note_image(ctx, image)
  if not image or image.path == "" then return false end
  if validate_image_texture(image.texture) then return true end
  image.texture = nil
  if not file_exists(image.path) or not r.ImGui_CreateImage then return false end
  local ok, texture = pcall(r.ImGui_CreateImage, image.path)
  if not ok or not validate_image_texture(texture) then return false end
  if r.ImGui_Attach then
    local attached = pcall(r.ImGui_Attach, ctx, texture)
    if not attached then return false end
  end
  image.texture = texture
  if r.ImGui_Image_GetSize then
    local size_ok, width, height = pcall(r.ImGui_Image_GetSize, texture)
    if size_ok and width and height and width > 0 and height > 0 then
      image.width = 150
      image.height = math.max(1, math.floor((height / width) * 150))
    end
  end
  return true
end

local function next_image_id(block)
  local id = 1
  for _, image in ipairs(block.images or {}) do
    local value = tonumber(image.id) or 0
    if value >= id then id = value + 1 end
  end
  return id
end

local function add_note_image(ctx, block, path)
  if not block or not path or path == "" then return nil end
  block.images = block.images or {}
  local image = { id = next_image_id(block), path = path, width = 150, height = 100, pos_x = 10 + (#block.images * 20), pos_y = 10 + (#block.images * 20), scale = 100 }
  if not load_note_image(ctx, image) then return nil end
  block.images[#block.images + 1] = image
  block.selected_image_id = image.id
  return image
end

local function remove_note_image(block, image_id)
  for index, image in ipairs(block.images or {}) do
    if image.id == image_id then
      destroy_image_texture(image)
      table.remove(block.images, index)
      if block.selected_image_id == image_id then block.selected_image_id = block.images[1] and block.images[1].id or nil end
      if block.dragging_image_id == image_id then block.dragging_image_id = nil end
      return true
    end
  end
  return false
end

local function choose_image_file()
  local function first_existing_path(value)
    value = tostring(value or "")
    if value == "" then return nil end
    if file_exists(value) then return value end
    local parts = {}
    for path in value:gmatch("[^\0\r\n]+") do
      parts[#parts + 1] = path
      if file_exists(path) then return path end
    end
    if #parts >= 2 then
      local base = parts[1]
      local separator = base:match("[\\/]$") and "" or "\\"
      for idx = 2, #parts do
        local full_path = base .. separator .. parts[idx]
        if file_exists(full_path) then return full_path end
      end
    end
    return value
  end
  if r.JS_Dialog_BrowseForOpenFiles then
    local ok, selected, path = pcall(r.JS_Dialog_BrowseForOpenFiles, "Select Image", "", "*.png;*.jpg;*.jpeg;*.bmp;*.gif", "Images", false)
    if ok and selected and path and path ~= "" then return first_existing_path(path) end
  end
  if r.GetUserFileNameForRead then
    local ok, path = r.GetUserFileNameForRead("", "Select Image", "png;bmp;jpg;jpeg;gif")
    if ok and path and path ~= "" then return first_existing_path(path) end
  end
  return nil
end

local function image_display_size(image)
  local base_w = math.max(1, tonumber(image.width) or 150)
  local base_h = math.max(1, tonumber(image.height) or 100)
  if base_w > 150 then
    local scale = 150 / base_w
    base_w = 150
    base_h = base_h * scale
  end
  local user_scale = math.max(10, math.min(200, tonumber(image.scale) or 100)) / 100
  return base_w * user_scale, base_h * user_scale
end

local function collect_image_rects(ctx, block)
  local rects = {}
  for _, image in ipairs(block.images or {}) do
    if load_note_image(ctx, image) then
      local width, height = image_display_size(image)
      rects[#rects + 1] = { image = image, x1 = tonumber(image.pos_x) or 0, y1 = tonumber(image.pos_y) or 0, x2 = (tonumber(image.pos_x) or 0) + width, y2 = (tonumber(image.pos_y) or 0) + height, width = width, height = height }
    end
  end
  return rects
end

local function image_content_height(block)
  local bottom = 0
  for _, image in ipairs(block.images or {}) do
    local _, height = image_display_size(image)
    bottom = math.max(bottom, (tonumber(image.pos_y) or 0) + height)
  end
  return bottom
end

local function draw_note_images(ctx, draw_list, block, rects, origin_x, origin_y, text_color)
  for _, rect in ipairs(rects or {}) do
    local image = rect.image
    if image and validate_image_texture(image.texture) then
      local x1 = origin_x + rect.x1
      local y1 = origin_y + rect.y1
      local x2 = origin_x + rect.x2
      local y2 = origin_y + rect.y2
      local drawn = false
      if r.ImGui_DrawList_AddImage then drawn = pcall(r.ImGui_DrawList_AddImage, draw_list, image.texture, x1, y1, x2, y2, 0, 0, 1, 1, 0xFFFFFFFF) end
      if not drawn and r.ImGui_Image and r.ImGui_SetCursorScreenPos then
        r.ImGui_SetCursorScreenPos(ctx, x1, y1)
        pcall(r.ImGui_Image, ctx, image.texture, rect.width, rect.height)
      end
      if block.selected_image_id == image.id then r.ImGui_DrawList_AddRect(draw_list, x1 - 2, y1 - 2, x2 + 2, y2 + 2, Theme.colors.accent or text_color, 0, 0, 2) end
    end
  end
end

local function build_body_layout(ctx, text, wrap_width, line_height, font_size, font_family, legacy_font)
  local lines = {}
  local current_chars = {}
  local current_width = 0
  local last_break_idx = nil
  local line_start_byte = 1
  local index = 1
  local checkbox_checked = nil
  local current_size = font_size
  local size_stack = {}
  text = tostring(text or "")

  local bold_lookup = build_bold_lookup(text)
  local run_text, run_size, run_bold, run_width = "", nil, nil, 0
  local measured_size
  -- Measure each prefix of the text that will be drawn together. CalcTextSize
  -- rounds its result, so summing individual measurements drifts across a line.
  local function measure_char(info)
    if info.is_format then return end
    if info.size ~= run_size or info.bold ~= run_bold then
      run_text, run_size, run_bold, run_width = "", info.size, info.bold, 0
    end
    if measured_size ~= run_size then
      if measured_size then r.ImGui_PopFont(ctx) end
      if legacy_font then
        r.ImGui_PushFont(ctx, get_note_font(ctx, font_family, run_size) or r.ImGui_GetFont(ctx))
      else
        r.ImGui_PushFont(ctx, get_note_font(ctx, font_family), run_size)
      end
      measured_size = run_size
    end
    run_text = run_text .. info.char
    local width = r.ImGui_CalcTextSize(ctx, run_text)
    info.width = width - run_width
    run_width = width
  end

  local function recalc_width()
    run_size = nil
    current_width = 0
    last_break_idx = nil
    for idx, info in ipairs(current_chars) do
      measure_char(info)
      current_width = current_width + info.width
      if info.char == " " or info.char == "\t" then last_break_idx = idx end
    end
  end

  local function finalize_line(start_byte, chars, newline_byte)
    local line = { start_byte = start_byte, newline_byte = newline_byte, source_line = get_source_line_from_byte(text, start_byte - 1), checkbox = checkbox_checked ~= nil, checked = checkbox_checked == true, chars = {}, fragments = {}, width = 0, text = "" }
    local parts = {}
    local fragment
    local x = 0
    local max_size = font_size
    for idx, info in ipairs(chars) do
      local entry = { byte_start = info.byte_start, byte_end = info.byte_end, char = info.char, width = info.width, x0 = x, x1 = x + info.width, size = info.size, is_format = info.is_format }
      line.chars[idx] = entry
      if not info.is_format then
        parts[#parts + 1] = info.char
        if not fragment or fragment.size ~= info.size or fragment.bold ~= info.bold then
          fragment = { x = x, size = info.size, bold = info.bold, parts = {} }
          line.fragments[#line.fragments + 1] = fragment
        end
        fragment.parts[#fragment.parts + 1] = info.char
        max_size = math.max(max_size, info.size)
      end
      x = x + info.width
    end
    line.width = x
    line.end_byte = #chars > 0 and chars[#chars].byte_end or start_byte - 1
    line.text = table.concat(parts)
    line.max_size = max_size
    line.height = line_height * (max_size / math.max(1, font_size))
    lines[#lines + 1] = line
    checkbox_checked = nil
  end

  while index <= #text do
    local byte = text:byte(index)
    if byte == 13 then
      index = index + 1
    elseif byte == 10 then
      finalize_line(line_start_byte, current_chars, index)
      run_size = nil
      current_chars = {}
      current_width = 0
      last_break_idx = nil
      line_start_byte = index + 1
      index = index + 1
    elseif byte == 123 and text:match("^{s=%d+}", index) then
      local open = text:match("^{s=(%d+)}", index)
      local taglen = #("{s=" .. open .. "}")
      size_stack[#size_stack + 1] = current_size
      current_size = UIScale.round(normalize_font_size(tonumber(open)))
      current_chars[#current_chars + 1] = { char = "", width = 0, byte_start = index, byte_end = index + taglen - 1, is_format = true, size = current_size }
      index = index + taglen
    elseif byte == 123 and text:sub(index, index + 3) == "{/s}" then
      if #size_stack > 0 then current_size = table.remove(size_stack) else current_size = font_size end
      current_chars[#current_chars + 1] = { char = "", width = 0, byte_start = index, byte_end = index + 3, is_format = true, size = current_size }
      index = index + 4
    elseif index == line_start_byte and index + 3 <= #text and text:sub(index, index + 3):match("^%[[ xX]%]%s") then
      local mark = text:sub(index + 1, index + 1)
      checkbox_checked = mark == "x" or mark == "X"
      line_start_byte = index + 4
      index = index + 4
    elseif index < #text and text:sub(index, index + 1) == "**" then
      index = index + 2
    else
      local next_index = utf8.offset(text, 2, index) or (#text + 1)
      local char = text:sub(index, next_index - 1)
      local info = { char = char, byte_start = index, byte_end = next_index - 1, size = current_size, bold = bold_lookup[index] }
      measure_char(info)
      current_chars[#current_chars + 1] = info
      current_width = current_width + info.width
      if char == " " or char == "\t" then last_break_idx = #current_chars end
      if wrap_width > 0 and current_width > wrap_width and #current_chars > 1 then
        local break_idx = last_break_idx or (#current_chars - 1)
        local line_chars = {}
        for idx = 1, break_idx do line_chars[#line_chars + 1] = current_chars[idx] end
        while #line_chars > 0 and line_chars[#line_chars].char:match("%s") do table.remove(line_chars) end
        finalize_line(line_start_byte, line_chars, nil)
        local leftover = {}
        for idx = break_idx + 1, #current_chars do leftover[#leftover + 1] = current_chars[idx] end
        current_chars = leftover
        line_start_byte = #current_chars > 0 and current_chars[1].byte_start or next_index
        recalc_width()
      end
      index = next_index
    end
  end

  finalize_line(line_start_byte, current_chars, nil)
  if measured_size then r.ImGui_PopFont(ctx) end
  local acc_y = 0
  for _, line in ipairs(lines) do
    line.y = acc_y
    acc_y = acc_y + (line.height or line_height)
  end
  return { lines = lines, line_height = line_height, total_height = math.max(line_height, acc_y) }
end

local function caret_at_line_position(line, target_x)
  if not line then return 0 end
  local caret = (line.start_byte or 1) - 1
  for _, char in ipairs(line.chars or {}) do
    if not char.is_format then
      local middle = char.x0 + (char.width * 0.5)
      if target_x < middle then return caret end
    end
    caret = char.byte_end
  end
  if line.newline_byte then return line.newline_byte - 1 end
  return caret
end

local function locate_caret(layout, text, caret)
  caret = clamp_caret(text, caret)
  for idx, line in ipairs(layout.lines) do
    local line_y = line.y or ((idx - 1) * layout.line_height)
    if caret < line.start_byte then return idx, 0, line_y, line end
    if line.end_byte >= line.start_byte and caret <= line.end_byte then
      for _, char in ipairs(line.chars or {}) do
        if caret < char.byte_start then return idx, char.x0, line_y, line end
        if caret <= char.byte_end then return idx, char.x1, line_y, line end
      end
      return idx, line.width, line_y, line
    end
    if line.newline_byte and caret == line.newline_byte then
      local next_line = layout.lines[idx + 1]
      if next_line then return idx + 1, 0, next_line.y or (idx * layout.line_height), next_line end
      return idx, line.width, line_y, line
    end
  end
  local last_idx = math.max(1, #layout.lines)
  local line = layout.lines[last_idx]
  return last_idx, line and line.width or 0, (line and line.y) or ((last_idx - 1) * layout.line_height), line
end

local function draw_body_editor(ctx, block, width, height, note_color, text_color)
  local editor = ensure_body_editor(block)
  local text = tostring(block.body or "")
  local scale = UIScale.value()
  local font_size = UIScale.round(normalize_font_size(block.font_size))
  local font_family = normalize_font_family(block.font_family)
  local _, _, reaimgui_version = r.ImGui_GetVersion()
  local minor_version = tonumber(reaimgui_version:match("^0%.(%d+)"))
  local legacy_font = minor_version and minor_version < 10
  local font = not legacy_font and get_note_font(ctx, font_family) or nil
  local checkbox_indent = math.max(UIScale.round(16), font_size + UIScale.round(4))
  local line_height = font_size + UIScale.round(6)
  local padding_x = UIScale.round(8)
  local padding_y = UIScale.round(6)
  local child_w = width or UIScale.round(320)
  local child_h = height or UIScale.round(120)
  local style_count = 0
  if r.ImGui_Col_ChildBg then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), note_color); style_count = style_count + 1 end
  if r.ImGui_Col_Border then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), Theme.colors.border or 0x444444FF); style_count = style_count + 1 end
  local child_flags = 0
  if r.ImGui_WindowFlags_NoScrollbar then child_flags = child_flags | r.ImGui_WindowFlags_NoScrollbar() end
  if r.ImGui_WindowFlags_NoScrollWithMouse then child_flags = child_flags | r.ImGui_WindowFlags_NoScrollWithMouse() end
  local visible = r.ImGui_BeginChild(ctx, "##body_editor", child_w, child_h, 1, child_flags)
  if visible then
    local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
    avail_w = math.max(UIScale.round(40), avail_w or child_w)
    avail_h = math.max(UIScale.round(40), avail_h or child_h)
    local wrap_width = math.max(UIScale.round(24), avail_w - padding_x * 2 - checkbox_indent)
    local layout = build_body_layout(ctx, text, wrap_width, line_height, font_size, font_family, legacy_font)
    local image_rects = collect_image_rects(ctx, block)
    local fit_margin = line_height + padding_y
    local content_height = math.max(layout.total_height, image_content_height(block))
    block.body_fit_height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, (content_height + padding_y * 2 + fit_margin) / math.max(0.01, scale)))
    local max_scroll = math.max(0, content_height + padding_y * 2 - avail_h)
    editor.scroll_y = math.max(0, math.min(max_scroll, tonumber(editor.scroll_y) or 0))
    local origin_x, origin_y = r.ImGui_GetCursorScreenPos(ctx)
    local function is_first_visual_line(idx)
      local line = layout.lines[idx]
      local previous = layout.lines[idx - 1]
      return line and (not previous or previous.source_line ~= line.source_line)
    end
    -- Checkbox indent plus the alignment offset. Every place that maps between
    -- a character and a screen position goes through here -- drawing, the caret
    -- and the mouse -- so alignment lands in all of them at once instead of
    -- being applied in one and forgotten in another.
    local align_mode = block.align
    if align_mode ~= "center" and align_mode ~= "right" then align_mode = "left" end
    local function line_indent(line)
      local indent = (line and line.checkbox) and checkbox_indent or 0
      if align_mode ~= "left" and line then
        local slack = wrap_width - (line.width or 0)
        if slack > 0 then
          indent = indent + ((align_mode == "center") and math.floor(slack * 0.5) or slack)
        end
      end
      return indent
    end
    local function caret_from_mouse()
      local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
      local local_y = mouse_y - origin_y - padding_y + editor.scroll_y
      local line_idx = #layout.lines
      for idx, line in ipairs(layout.lines) do
        local top = line.y or ((idx - 1) * line_height)
        if local_y < top + (line.height or line_height) then line_idx = idx break end
      end
      line_idx = math.max(1, math.min(#layout.lines, line_idx))
      local line = layout.lines[line_idx]
      local local_x = mouse_x - origin_x - padding_x - line_indent(line)
      return caret_at_line_position(line, local_x)
    end
    local function checkbox_line_from_mouse()
      local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
      local marker_x = origin_x + padding_x
      local size = math.max(10, math.min(16, font_size * 0.85))
      for idx, line in ipairs(layout.lines) do
        if line.checkbox and is_first_visual_line(idx) then
          local line_y = origin_y + padding_y + (line.y or (idx - 1) * line_height) - editor.scroll_y
          local box_y = line_y + ((line.height or line_height) - size) * 0.5
          if mouse_x >= marker_x and mouse_x <= marker_x + size and mouse_y >= box_y and mouse_y <= box_y + size then return line.source_line end
        end
      end
      return nil
    end
    local function image_at_mouse()
      local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
      local local_x = mouse_x - origin_x
      local local_y = mouse_y - origin_y + editor.scroll_y
      for idx = #image_rects, 1, -1 do
        local rect = image_rects[idx]
        if local_x >= rect.x1 and local_x <= rect.x2 and local_y >= rect.y1 and local_y <= rect.y2 then return rect.image, rect end
      end
      return nil, nil
    end
    local function image_by_id(image_id)
      for _, image in ipairs(block.images or {}) do
        if image.id == image_id then return image end
      end
      return nil
    end
    local mouse_button = r.ImGui_MouseButton_Left and r.ImGui_MouseButton_Left() or 0
    local function update_image_drag()
      local image = image_by_id(block.dragging_image_id)
      if not image then block.dragging_image_id = nil; return end
      if r.ImGui_IsMouseDown and r.ImGui_IsMouseDown(ctx, mouse_button) then
        local delta_x, delta_y = 0, 0
        if r.ImGui_GetMouseDragDelta then delta_x, delta_y = r.ImGui_GetMouseDragDelta(ctx, mouse_button, 0) end
        if (delta_x or 0) ~= 0 or (delta_y or 0) ~= 0 then
          local width, height = image_display_size(image)
          local new_x = math.max(0, math.min(math.max(0, avail_w - width), (tonumber(image.pos_x) or 0) + (delta_x or 0)))
          local new_y = math.max(0, math.min(math.max(0, avail_h - height), (tonumber(image.pos_y) or 0) + (delta_y or 0)))
          if new_x ~= image.pos_x or new_y ~= image.pos_y then
            image.pos_x = new_x
            image.pos_y = new_y
            mark_dirty(block)
            image_rects = collect_image_rects(ctx, block)
          end
          if r.ImGui_ResetMouseDragDelta then r.ImGui_ResetMouseDragDelta(ctx, mouse_button) end
        end
      else
        block.dragging_image_id = nil
      end
    end
    r.ImGui_InvisibleButton(ctx, "##body_capture", avail_w, avail_h)
    local hovered = r.ImGui_IsItemHovered(ctx)

    -- Freehand drawing. Runs before the text input below and takes the mouse for
    -- itself while active, so a drag draws a line instead of selecting text.
    -- Nothing here paints: the draw list does not exist yet and the text is
    -- laid down further below anyway. The cursor ring is handed to the drawing
    -- pass at the end of the block, where it lands on top like the images do.
    local drawing_here, eraser_ring = false, nil
    local can_edit_here = state.context_info == nil or state.context_info.can_edit ~= false
    if (state.drawing_enabled or state.eraser_enabled) and can_edit_here then
      drawing_here = true
      local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
      local down = r.ImGui_IsMouseDown(ctx, 0)
      local local_x = mouse_x - origin_x
      local local_y = mouse_y - origin_y + editor.scroll_y

      if state.eraser_enabled then
        local radius = UIScale.round(10)
        if hovered then eraser_ring = { x = mouse_x, y = mouse_y, radius = radius } end
        if hovered and down then
          -- Erasing splits a stroke rather than dropping it whole, so rubbing
          -- out the middle of a line leaves both ends behind.
          local kept, changed = {}, false
          for _, stroke in ipairs(block.strokes or {}) do
            local run = {}
            for _, point in ipairs(stroke.points or {}) do
              local dx, dy = point.x - local_x, point.y - local_y
              if (dx * dx + dy * dy) > radius * radius then
                run[#run + 1] = point
              else
                changed = true
                if #run > 1 then
                  kept[#kept + 1] = { points = run, color = stroke.color, thickness = stroke.thickness }
                end
                run = {}
              end
            end
            if #run > 1 then
              kept[#kept + 1] = { points = run, color = stroke.color, thickness = stroke.thickness }
            end
          end
          if changed then
            block.strokes = kept
            mark_dirty(block)
          end
        end
      else
        if hovered and down and state.drawing_block == nil then
          state.drawing_block = block.id
          state.current_stroke = { { x = local_x, y = local_y } }
        end
        if state.drawing_block == block.id then
          if down then
            local last = state.current_stroke[#state.current_stroke]
            if not last or math.abs(local_x - last.x) > 1 or math.abs(local_y - last.y) > 1 then
              state.current_stroke[#state.current_stroke + 1] = { x = local_x, y = local_y }
            end
          else
            if #state.current_stroke > 1 then
              block.strokes = block.strokes or {}
              block.strokes[#block.strokes + 1] = {
                points = state.current_stroke,
                color = { r = state.drawing_color.r, g = state.drawing_color.g,
                          b = state.drawing_color.b, a = state.drawing_color.a },
                thickness = state.drawing_thickness
              }
              mark_dirty(block)
            end
            state.drawing_block = nil
            state.current_stroke = {}
          end
        end
      end
    end
    if max_scroll > 0 and hovered and not editor.scrollbar_dragging and r.ImGui_GetMouseWheel then
      local wheel = select(1, r.ImGui_GetMouseWheel(ctx))
      if wheel and wheel ~= 0 then
        editor.scroll_y = math.max(0, math.min(max_scroll, editor.scroll_y - wheel * line_height * 3))
      end
    end
    local scrollbar = nil
    local scrollbar_active = false
    if max_scroll > 0 then
      local sb_width = UIScale.round(7)
      local sb_margin = UIScale.round(3)
      local sb_x2 = origin_x + avail_w - sb_margin
      local sb_x1 = sb_x2 - sb_width
      local sb_y1 = origin_y + sb_margin
      local sb_y2 = origin_y + avail_h - sb_margin
      local track_h = sb_y2 - sb_y1
      if track_h > UIScale.round(12) then
        local content_h = avail_h + max_scroll
        local thumb_h = math.max(UIScale.round(20), track_h * (avail_h / content_h))
        if thumb_h > track_h then thumb_h = track_h end
        local denom = track_h - thumb_h
        local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
        local hot_x1 = sb_x1 - UIScale.round(4)
        local ratio = max_scroll > 0 and (editor.scroll_y / max_scroll) or 0
        local thumb_y1 = sb_y1 + denom * ratio
        local thumb_y2 = thumb_y1 + thumb_h
        local over_thumb = mouse_x >= hot_x1 and mouse_x <= sb_x2 + 2 and mouse_y >= thumb_y1 and mouse_y <= thumb_y2
        local over_track = mouse_x >= hot_x1 and mouse_x <= sb_x2 + 2 and mouse_y >= sb_y1 and mouse_y <= sb_y2
        if r.ImGui_IsMouseClicked(ctx, 0) then
          if over_thumb then
            editor.scrollbar_dragging = true
            editor.scrollbar_drag_offset = mouse_y - thumb_y1
          elseif over_track then
            editor.scrollbar_dragging = true
            editor.scrollbar_drag_offset = thumb_h * 0.5
            local tr = denom > 0 and ((mouse_y - thumb_h * 0.5 - sb_y1) / denom) or 0
            editor.scroll_y = math.max(0, math.min(max_scroll, tr * max_scroll))
          end
        end
        if editor.scrollbar_dragging then
          if r.ImGui_IsMouseDown(ctx, 0) then
            local new_y1 = mouse_y - (editor.scrollbar_drag_offset or 0)
            local tr = denom > 0 and ((new_y1 - sb_y1) / denom) or 0
            editor.scroll_y = math.max(0, math.min(max_scroll, tr * max_scroll))
          else
            editor.scrollbar_dragging = false
          end
        end
        scrollbar_active = editor.scrollbar_dragging or over_thumb or over_track
        scrollbar = { x1 = sb_x1, x2 = sb_x2, y1 = sb_y1, y2 = sb_y2, thumb_h = thumb_h, track_h = track_h, hover = over_thumb or editor.scrollbar_dragging }
      end
    else
      editor.scrollbar_dragging = false
    end
    local hovered_image = hovered and not scrollbar_active and image_at_mouse() or nil
    if hovered_image and r.ImGui_MouseCursor_Hand then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_Hand()) end
    if hovered_image and r.ImGui_SetTooltip then r.ImGui_SetTooltip(ctx, "Drag to move | Right-click for options") end
    update_image_drag()
    if r.ImGui_IsItemClicked(ctx, 0) and not scrollbar_active and not drawing_here then
      if hovered_image then
        block.selected_image_id = hovered_image.id
        block.dragging_image_id = hovered_image.id
        editor.active = false
        editor.mouse_selecting = false
      else
        local checkbox_line = checkbox_line_from_mouse()
        if checkbox_line then
        toggle_checkbox_line(block, checkbox_line)
        editor.active = true
        editor.mouse_selecting = false
        else
          block.selected_image_id = nil
        editor.caret = caret_from_mouse()
        editor.active = true
        editor.preferred_x = nil
        editor.mouse_selecting = true
        clear_selection(editor, editor.caret)
        end
      end
    elseif r.ImGui_IsItemClicked(ctx, 1) then
      if hovered_image then
        block.selected_image_id = hovered_image.id
        editor.active = false
        editor.mouse_selecting = false
        r.ImGui_OpenPopup(ctx, "##image_context_" .. tostring(hovered_image.id))
      else
        editor.active = true
        if not selection_range(editor) then
          editor.caret = caret_from_mouse()
          clear_selection(editor, editor.caret)
        end
        r.ImGui_OpenPopup(ctx, "##body_context")
      end
    elseif r.ImGui_IsMouseClicked(ctx, 0) and not hovered then
      editor.active = false
    end
    if editor.mouse_selecting and r.ImGui_IsMouseDown and r.ImGui_IsMouseDown(ctx, mouse_button) then
      local caret = caret_from_mouse()
      editor.caret = caret
      editor.selection_start = editor.selection_anchor or editor.caret
      editor.selection_end = caret
    elseif editor.mouse_selecting then
      editor.mouse_selecting = false
    end

    local changed = false
    local function apply_text(new_text, new_caret)
      text = new_text
      editor.caret = clamp_caret(text, new_caret)
      clear_selection(editor, editor.caret)
      changed = true
    end
    local max_text_height = math.max(line_height, avail_h - padding_y * 2)
    local function apply_candidate(new_text, new_caret, selection_start, selection_end)
      text = new_text
      editor.caret = clamp_caret(text, new_caret)
      editor.selection_start = clamp_caret(text, selection_start or editor.caret)
      editor.selection_end = clamp_caret(text, selection_end or editor.selection_start)
      editor.selection_anchor = editor.selection_start
      changed = true
      return true
    end
    local function try_insert(value)
      local old_text = text
      local base_text = old_text
      local base_caret = editor.caret
      local replace_start = editor.caret
      local replace_end = editor.caret
      local sel_start, sel_end = selection_range(editor)
      if sel_start then
        replace_start = sel_start
        replace_end = sel_end
        base_text = (sel_start > 0 and old_text:sub(1, sel_start) or "") .. old_text:sub(sel_end + 1)
        base_caret = sel_start
      end
      base_text, base_caret = trim_blank_tail_for_input(base_text, base_caret, value)
      local candidate_text, candidate_caret = insert_at(base_text, base_caret, value)
      update_line_colors_after_replace(block, old_text, replace_start, replace_end, value, candidate_text)
      apply_text(candidate_text, candidate_caret)
      return true
    end
    local function try_bold()
      local new_text, new_caret, selection_start, selection_end = bold_candidate(text, editor)
      return apply_candidate(new_text, new_caret, selection_start, selection_end)
    end
    local function try_size(delta)
      local sel_start, sel_end = selection_range(editor)
      if not sel_start or not sel_end or sel_end <= sel_start then return false end
      local base = normalize_font_size(block.font_size)
      local region_start, region_end = sel_start, sel_end

      local before_open = text:sub(1, region_start):match("({s=%d+})$")
      local after_close = text:sub(region_end + 1):match("^({/s})")
      if before_open and after_close then
        region_start = region_start - #before_open
        region_end = region_end + #after_close
      end

      local sel = text:sub(region_start + 1, region_end)
      local stack_start = size_stack_at(text, region_start)
      local stack_end = size_stack_at(text, region_end)
      local context_size = stack_start[#stack_start] or base

      local wrapped_size = nil
      local lead = sel:match("^{s=(%d+)}")
      if lead and sel:match("{/s}$") then wrapped_size = normalize_font_size(tonumber(lead)) end

      local current = wrapped_size or context_size
      local new_size = normalize_font_size(current + delta)
      local visible = sel:gsub("{s=%d+}", ""):gsub("{/s}", "")

      local replacement, inner_offset
      if new_size == context_size then
        replacement = visible
        inner_offset = 0
      else
        local open_tag = "{s=" .. new_size .. "}"
        replacement = open_tag .. visible .. "{/s}"
        inner_offset = #open_tag
      end

      local common = 0
      while common < #stack_start and common < #stack_end and stack_start[common + 1] == stack_end[common + 1] do
        common = common + 1
      end
      local comp = string.rep("{/s}", #stack_start - common)
      for k = common + 1, #stack_end do
        comp = comp .. "{s=" .. stack_end[k] .. "}"
      end

      local new_text = text:sub(1, region_start) .. replacement .. comp .. text:sub(region_end + 1)
      local new_sel_start = region_start + inner_offset
      local new_sel_end = new_sel_start + #visible
      return apply_candidate(new_text, new_sel_end, new_sel_start, new_sel_end)
    end
    if editor.active then
      request_keyboard_capture(ctx)
      local ctrl_down = false
      if r.ImGui_IsKeyDown and r.ImGui_Key_LeftCtrl and r.ImGui_Key_RightCtrl then ctrl_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightCtrl()) end
      local shift_down = false
      if r.ImGui_IsKeyDown and r.ImGui_Key_LeftShift and r.ImGui_Key_RightShift then shift_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightShift()) end
      if ctrl_down and r.ImGui_Key_A and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_A(), false) then
        editor.selection_start = 0
        editor.selection_end = #text
        editor.selection_anchor = 0
        editor.caret = #text
      end
      if ctrl_down and r.ImGui_Key_B and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_B(), false) then try_bold() end
      if ctrl_down and shift_down and r.ImGui_Key_Period and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Period(), false) then try_size(FONT_SIZE_STEP) end
      if ctrl_down and shift_down and r.ImGui_Key_Comma and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Comma(), false) then try_size(-FONT_SIZE_STEP) end
      if ctrl_down and r.ImGui_Key_C and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_C(), false) then set_clipboard(ctx, selected_text(text, editor)) end
      if ctrl_down and r.ImGui_Key_X and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_X(), false) then
        set_clipboard(ctx, selected_text(text, editor))
        local old_text = text
        local sel_start, sel_end = selection_range(editor)
        local new_text, new_caret, did_delete = delete_selection(text, editor)
        if did_delete then update_line_colors_after_replace(block, old_text, sel_start, sel_end, "", new_text); apply_text(new_text, new_caret) end
      end
      if r.ImGui_Key_Enter and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then try_insert("\n" .. next_list_marker(text, editor.caret, block.list_mode)) end
      if r.ImGui_Key_KeypadEnter and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false) then try_insert("\n" .. next_list_marker(text, editor.caret, block.list_mode)) end
      if ctrl_down and r.ImGui_Key_V and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_V(), false) and r.ImGui_GetClipboardText then
        local clip = get_clipboard(ctx)
        if clip and clip ~= "" then try_insert(clip:gsub("\r\n", "\n"):gsub("\r", "\n")) end
      elseif r.ImGui_GetInputQueueCharacter then
        for idx = 0, math.huge do
          local primary, secondary = r.ImGui_GetInputQueueCharacter(ctx, idx)
          if not primary or primary == 0 then break end
          local codepoint = secondary or primary
          if codepoint >= 32 and not ctrl_down then
            local ok_char, char = pcall(utf8.char, codepoint)
            if ok_char and char and char ~= "" then try_insert(char) end
          end
        end
      end
      -- Ctrl+Backspace / Ctrl+Delete with nothing selected remove the word
      -- before / after the caret; with a selection the normal handlers below
      -- delete the selection.
      local function delete_word(forward)
        local a, b
        if forward then a, b = editor.caret, NoteWords.right(text, editor.caret)
        else a, b = NoteWords.left(text, editor.caret), editor.caret end
        if a == b then return end
        local old_text = text
        local new_text, new_caret, _, wide_end, kept = NoteWords.delete_range(text, a, b)
        update_line_colors_after_replace(block, old_text, new_caret, wide_end, kept, new_text)
        apply_text(new_text, new_caret)
      end
      local no_selection = selection_range(editor) == nil
      local word_backspace = ctrl_down and no_selection and r.ImGui_Key_Backspace and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Backspace(), true)
      local word_delete = ctrl_down and no_selection and r.ImGui_Key_Delete and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Delete(), true)
      if word_backspace then delete_word(false) end
      if word_delete then delete_word(true) end
      if not word_backspace and r.ImGui_Key_Backspace and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Backspace(), true) then
        local old_text = text
        local sel_start, sel_end = selection_range(editor)
        local new_text, new_caret, did_delete = delete_selection(text, editor)
        if did_delete then update_line_colors_after_replace(block, old_text, sel_start, sel_end, "", new_text); apply_text(new_text, new_caret) else local old_caret = editor.caret; new_text, new_caret = delete_previous(text, editor.caret); if new_text ~= text then update_line_colors_after_replace(block, old_text, new_caret, old_caret, "", new_text); apply_text(new_text, new_caret) end end
      end
      if not word_delete and r.ImGui_Key_Delete and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Delete(), true) then
        local old_text = text
        local sel_start, sel_end = selection_range(editor)
        local new_text, new_caret, did_delete = delete_selection(text, editor)
        if did_delete then update_line_colors_after_replace(block, old_text, sel_start, sel_end, "", new_text); apply_text(new_text, new_caret) else local delete_end = utf8.offset(text, 2, editor.caret + 1); delete_end = delete_end and (delete_end - 1) or #text; new_text, new_caret = delete_next(text, editor.caret); if new_text ~= text then update_line_colors_after_replace(block, old_text, editor.caret, delete_end, "", new_text); apply_text(new_text, new_caret) end end
      end
      -- Arrow keys: Shift extends the selection from its anchor, Ctrl moves by
      -- word (Ctrl+Right to the next word's start, Ctrl+Shift+Right to the end
      -- of the word so the selection carries no trailing space). A plain arrow
      -- with a selection collapses it to that side, as text boxes do.
      local function move_caret_to(new_caret, extend)
        new_caret = clamp_caret(text, new_caret)
        if extend then
          editor.selection_anchor = editor.selection_anchor or editor.caret
          editor.selection_start = editor.selection_anchor
          editor.selection_end = new_caret
          editor.caret = new_caret
        else
          editor.caret = new_caret
          clear_selection(editor, new_caret)
        end
      end
      if r.ImGui_Key_LeftArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_LeftArrow(), true) then
        local sel_start = selection_range(editor)
        if ctrl_down then move_caret_to(NoteWords.left(text, editor.caret), shift_down)
        elseif sel_start and not shift_down then move_caret_to(sel_start, false)
        else move_caret_to(move_left(text, editor.caret), shift_down) end
        editor.preferred_x = nil
      end
      if r.ImGui_Key_RightArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_RightArrow(), true) then
        local sel_start, sel_end = selection_range(editor)
        if ctrl_down then
          move_caret_to(shift_down and NoteWords.word_end(text, editor.caret) or NoteWords.right(text, editor.caret), shift_down)
        elseif sel_start and not shift_down then move_caret_to(sel_end, false)
        else move_caret_to(move_right(text, editor.caret), shift_down) end
        editor.preferred_x = nil
      end
      if r.ImGui_Key_UpArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow(), true) then
        local line_idx, caret_x = locate_caret(layout, text, editor.caret)
        editor.preferred_x = editor.preferred_x or caret_x
        local target = layout.lines[math.max(1, (line_idx or 1) - 1)]
        if target then move_caret_to(caret_at_line_position(target, editor.preferred_x), shift_down) end
      end
      if r.ImGui_Key_DownArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow(), true) then
        local line_idx, caret_x = locate_caret(layout, text, editor.caret)
        editor.preferred_x = editor.preferred_x or caret_x
        local target = layout.lines[math.min(#layout.lines, (line_idx or 1) + 1)]
        if target then move_caret_to(caret_at_line_position(target, editor.preferred_x), shift_down) end
      end
    end

    if r.ImGui_BeginPopup(ctx, "##body_context") then
      local has_selection = selection_range(editor) ~= nil
      if r.ImGui_MenuItem(ctx, "Bold", "Ctrl+B", false, true) then try_bold() end
      if r.ImGui_MenuItem(ctx, "Increase Text Size", "Ctrl+Shift+.", false, has_selection) then try_size(FONT_SIZE_STEP) end
      if r.ImGui_MenuItem(ctx, "Decrease Text Size", "Ctrl+Shift+,", false, has_selection) then try_size(-FONT_SIZE_STEP) end
      if r.ImGui_MenuItem(ctx, "Add Image") then
        local path = choose_image_file()
        if path and add_note_image(ctx, block, path) then mark_dirty(block); image_rects = collect_image_rects(ctx, block) end
      end
      if #(block.images or {}) > 0 then
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Remove All Images") then clear_block_images(block); mark_dirty(block); image_rects = {} end
      end
      -- Same three choices TK Notes offers, and stored on the block so the two
      -- show the note the same way round.
      if r.ImGui_BeginMenu(ctx, "Alignment") then
        local current = block.align
        if current ~= "center" and current ~= "right" then current = "left" end
        for _, option in ipairs({ { "Left", "left" }, { "Center", "center" }, { "Right", "right" } }) do
          if r.ImGui_MenuItem(ctx, option[1], nil, current == option[2]) and current ~= option[2] then
            block.align = option[2]
            mark_dirty(block)
          end
        end
        r.ImGui_EndMenu(ctx)
      end
      if r.ImGui_BeginMenu(ctx, "List Mode") then
        local mode = normalize_list_mode(block.list_mode)
        local function try_list_mode(new_mode)
          local new_text, new_caret = apply_list_mode_to_selection(block, text, editor, new_mode)
          if apply_candidate(new_text, new_caret, new_caret, new_caret) then block.list_mode = new_mode; mark_dirty(block) end
        end
        if r.ImGui_MenuItem(ctx, "None", nil, mode == "none") then try_list_mode("none") end
        if r.ImGui_MenuItem(ctx, "Bullet (•)", nil, mode == "bullet") then try_list_mode("bullet") end
        if r.ImGui_MenuItem(ctx, "Numbered (1. 2. 3.)", nil, mode == "numbered") then try_list_mode("numbered") end
        if r.ImGui_MenuItem(ctx, "Checkbox ([ ])", nil, mode == "checkbox") then try_list_mode("checkbox") end
        if text:find("%[[xX]%]%s") then
          r.ImGui_Separator(ctx)
          if r.ImGui_MenuItem(ctx, "Clear Checked Boxes") then apply_candidate(text:gsub("^%[[xX]%](%s+)", "[ ]%1"):gsub("\n%[[xX]%](%s+)", "\n[ ]%1"), editor.caret, editor.selection_start, editor.selection_end); mark_dirty(block) end
        end
        r.ImGui_EndMenu(ctx)
      end
      if r.ImGui_BeginMenu(ctx, "Line Color") then
        local line_start, line_end = selected_line_range(text, editor)
        r.ImGui_Text(ctx, line_start == line_end and ("Line " .. tostring(line_start)) or ("Lines " .. tostring(line_start) .. "-" .. tostring(line_end)))
        r.ImGui_Separator(ctx)
        for _, preset in ipairs(TEXT_COLOR_PRESETS) do
          local active = has_line_color({ [line_start] = block.line_colors and block.line_colors[line_start] }, line_start, line_start) and block.line_colors[line_start] == preset.color
          if r.ImGui_MenuItem(ctx, preset.name, nil, active, true) then apply_line_color(block, text, editor, preset.color) end
        end
        if has_line_color(block.line_colors, line_start, line_end) then
          r.ImGui_Separator(ctx)
          if r.ImGui_MenuItem(ctx, line_start == line_end and "Reset Line Color" or "Reset Selected Line Colors") then apply_line_color(block, text, editor, nil) end
        end
        if next(block.line_colors or {}) then
          if r.ImGui_MenuItem(ctx, "Reset All Line Colors") then block.line_colors = {}; mark_dirty(block) end
        end
        r.ImGui_EndMenu(ctx)
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Copy", nil, false, has_selection) then set_clipboard(ctx, selected_text(text, editor)) end
      if r.ImGui_MenuItem(ctx, "Cut", nil, false, has_selection) then
        set_clipboard(ctx, selected_text(text, editor))
        local old_text = text
        local sel_start, sel_end = selection_range(editor)
        local new_text, new_caret, did_delete = delete_selection(text, editor)
        if did_delete then update_line_colors_after_replace(block, old_text, sel_start, sel_end, "", new_text); apply_text(new_text, new_caret) end
      end
      if r.ImGui_MenuItem(ctx, "Paste", nil, false, true) then
        local clip = get_clipboard(ctx)
        if clip and clip ~= "" then try_insert(clip:gsub("\r\n", "\n"):gsub("\r", "\n")) end
      end
      if r.ImGui_MenuItem(ctx, "Delete", nil, false, has_selection) then
        local old_text = text
        local sel_start, sel_end = selection_range(editor)
        local new_text, new_caret, did_delete = delete_selection(text, editor)
        if did_delete then update_line_colors_after_replace(block, old_text, sel_start, sel_end, "", new_text); apply_text(new_text, new_caret) end
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Select All", nil, false, #text > 0) then
        editor.selection_start = 0
        editor.selection_end = #text
        editor.selection_anchor = 0
        editor.caret = #text
      end
      r.ImGui_EndPopup(ctx)
    end

    for _, image in ipairs(block.images or {}) do
      if r.ImGui_BeginPopup(ctx, "##image_context_" .. tostring(image.id)) then
        r.ImGui_Text(ctx, "Image " .. tostring(image.id))
        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Image Size:")
        r.ImGui_PushItemWidth(ctx, 200)
        local scale_changed, new_scale = r.ImGui_SliderInt(ctx, "##image_scale_" .. tostring(image.id), tonumber(image.scale) or 100, 10, 200, "%d%%")
        r.ImGui_PopItemWidth(ctx)
        if scale_changed and new_scale ~= image.scale then image.scale = new_scale; mark_dirty(block); image_rects = collect_image_rects(ctx, block) end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Remove This Image") then remove_note_image(block, image.id); mark_dirty(block); image_rects = collect_image_rects(ctx, block) end
        if #(block.images or {}) > 1 then
          r.ImGui_Separator(ctx)
          if r.ImGui_MenuItem(ctx, "Remove All Images") then clear_block_images(block); mark_dirty(block); image_rects = {} end
        end
        r.ImGui_EndPopup(ctx)
      end
    end

    if changed then
      block.body = text
      mark_dirty(block)
      layout = build_body_layout(ctx, text, wrap_width, line_height, font_size, font_family, legacy_font)
    end

    content_height = math.max(layout.total_height, image_content_height(block))
    max_scroll = math.max(0, content_height + padding_y * 2 - avail_h)
    if editor.active and editor.caret ~= editor.last_caret then
      editor.scroll_to_caret = true
      editor.last_caret = editor.caret
    end
    if editor.scroll_to_caret then
      local _, _, caret_y, caret_line = locate_caret(layout, text, editor.caret)
      local caret_top = caret_y + padding_y
      local caret_bottom = caret_top + ((caret_line and caret_line.height) or line_height)
      if caret_top < editor.scroll_y then editor.scroll_y = caret_top end
      if caret_bottom > editor.scroll_y + avail_h then editor.scroll_y = caret_bottom - avail_h end
      editor.scroll_to_caret = false
    end
    editor.scroll_y = math.max(0, math.min(max_scroll, editor.scroll_y))
    local scroll_y = editor.scroll_y

    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_PushClipRect(draw_list, origin_x, origin_y, origin_x + avail_w, origin_y + avail_h, true)
    local sel_start, sel_end = selection_range(editor)
    image_rects = collect_image_rects(ctx, block)
    if sel_start and sel_end and sel_end > sel_start then
      local highlight = Theme.colors.accent_soft or 0x2B4B78FF
      highlight = (highlight & 0xFFFFFF00) | 0x99
      for idx, line in ipairs(layout.lines) do
        local line_y = origin_y + padding_y + (line.y or (idx - 1) * line_height) - scroll_y
        local lh = line.height or line_height
        if line_y > origin_y - lh and line_y < origin_y + avail_h then
          local indent = line_indent(line)
          local active = false
          local start_x = 0
          local end_x = 0
          for _, char in ipairs(line.chars or {}) do
            if char.byte_end >= sel_start + 1 and char.byte_start <= sel_end then
              if not active then
                active = true
                start_x = char.x0
              end
              end_x = char.x1
            elseif active then
              r.ImGui_DrawList_AddRectFilled(draw_list, origin_x + padding_x + indent + start_x, line_y, origin_x + padding_x + indent + end_x, line_y + lh, highlight)
              active = false
            end
          end
          if active then r.ImGui_DrawList_AddRectFilled(draw_list, origin_x + padding_x + indent + start_x, line_y, origin_x + padding_x + indent + end_x, line_y + lh, highlight) end
          if line.newline_byte and line.newline_byte >= sel_start + 1 and line.newline_byte <= sel_end then
            r.ImGui_DrawList_AddRectFilled(draw_list, origin_x + padding_x + indent + line.width, line_y, origin_x + padding_x + indent + line.width + math.max(UIScale.round(6), line_height * 0.4), line_y + lh, highlight)
          end
        end
      end
    end
    for idx, line in ipairs(layout.lines) do
      local line_y = origin_y + padding_y + (line.y or (idx - 1) * line_height) - scroll_y
      local lh = line.height or line_height
      if line_y > origin_y - lh and line_y < origin_y + avail_h then
        local draw_color = (block.line_colors and line.source_line and block.line_colors[line.source_line]) or text_color
        if line.checkbox and is_first_visual_line(idx) then
          local size = math.max(UIScale.round(10), math.min(UIScale.round(16), font_size * 0.85))
          local box_x = origin_x + padding_x
          local box_y = line_y + (lh - size) * 0.5
          r.ImGui_DrawList_AddRect(draw_list, box_x, box_y, box_x + size, box_y + size, draw_color, UIScale.px(2), 0, UIScale.px(1.2))
          if line.checked then
            r.ImGui_DrawList_AddLine(draw_list, box_x + size * 0.22, box_y + size * 0.52, box_x + size * 0.42, box_y + size * 0.74, draw_color, UIScale.px(1.8))
            r.ImGui_DrawList_AddLine(draw_list, box_x + size * 0.42, box_y + size * 0.74, box_x + size * 0.82, box_y + size * 0.26, draw_color, UIScale.px(1.8))
          end
        end
        local indent = line_indent(line)
        for _, fragment in ipairs(line.fragments) do
          local size = fragment.size
          local x = origin_x + padding_x + indent + fragment.x
          local frag_h = line_height * (size / font_size)
          local y = line_y + EDITOR_BASELINE_RATIO * (lh - frag_h)
          if legacy_font then
            r.ImGui_PushFont(ctx, get_note_font(ctx, font_family, size) or r.ImGui_GetFont(ctx))
          else
            r.ImGui_PushFont(ctx, font, size)
          end
          local fragment_text = table.concat(fragment.parts)
          r.ImGui_DrawList_AddText(draw_list, x, y, draw_color, fragment_text)
          if fragment.bold then
            r.ImGui_DrawList_AddText(draw_list, x + math.max(UIScale.px(0.7), size * 0.05), y, draw_color, fragment_text)
          end
          r.ImGui_PopFont(ctx)
        end
      end
    end
    draw_note_images(ctx, draw_list, block, image_rects, origin_x, origin_y - scroll_y, text_color)

    -- Freehand drawings, in the same coordinates TK Notes stores them in:
    -- relative to the top-left of the body, scrolling with the text.
    for _, stroke in ipairs(block.strokes or {}) do
      if stroke.points and #stroke.points > 1 then
        local colour = stroke.color or {}
        local packed = pack_stroke_color(colour)
        for index = 1, #stroke.points - 1 do
          local p1, p2 = stroke.points[index], stroke.points[index + 1]
          r.ImGui_DrawList_AddLine(draw_list,
            origin_x + p1.x, origin_y + p1.y - scroll_y,
            origin_x + p2.x, origin_y + p2.y - scroll_y,
            packed, stroke.thickness or 2.0)
        end
      end
    end

    -- The line being drawn right now is not in block.strokes until the mouse
    -- comes up, so it is painted here to follow the pointer.
    if state.drawing_block == block.id and #(state.current_stroke or {}) > 1 then
      local packed = pack_stroke_color(state.drawing_color)
      for index = 1, #state.current_stroke - 1 do
        local p1, p2 = state.current_stroke[index], state.current_stroke[index + 1]
        r.ImGui_DrawList_AddLine(draw_list,
          origin_x + p1.x, origin_y + p1.y - scroll_y,
          origin_x + p2.x, origin_y + p2.y - scroll_y,
          packed, state.drawing_thickness)
      end
    end
    if eraser_ring then
      r.ImGui_DrawList_AddCircle(draw_list, eraser_ring.x, eraser_ring.y, eraser_ring.radius,
        0xFF4D4DCC, 0, UIScale.px(2))
    end
    if editor.active then
      local _, caret_x, caret_y, caret_line = locate_caret(layout, text, editor.caret)
      local x = origin_x + padding_x + line_indent(caret_line) + caret_x
      local y = origin_y + padding_y + caret_y - scroll_y
      local ch = (caret_line and caret_line.height) or line_height
      if y >= origin_y - ch and y <= origin_y + avail_h then r.ImGui_DrawList_AddLine(draw_list, x, y, x, y + ch, text_color, UIScale.px(1.4)) end
    end
    r.ImGui_DrawList_PopClipRect(draw_list)
    if scrollbar then
      local ratio = max_scroll > 0 and (editor.scroll_y / max_scroll) or 0
      local thumb_y1 = scrollbar.y1 + (scrollbar.track_h - scrollbar.thumb_h) * ratio
      local thumb_y2 = thumb_y1 + scrollbar.thumb_h
      local sb_round = (scrollbar.x2 - scrollbar.x1) * 0.5
      local track_color = (0xFFFFFF00) | 0x12
      local thumb_color = scrollbar.hover and ((0xFFFFFF00) | 0x8C) or ((0xFFFFFF00) | 0x47)
      r.ImGui_DrawList_AddRectFilled(draw_list, scrollbar.x1, scrollbar.y1, scrollbar.x2, scrollbar.y2, track_color, sb_round)
      r.ImGui_DrawList_AddRectFilled(draw_list, scrollbar.x1, thumb_y1, scrollbar.x2, thumb_y2, thumb_color, sb_round)
    end
    r.ImGui_EndChild(ctx)
  end
  if style_count > 0 then r.ImGui_PopStyleColor(ctx, style_count) end

  local handle_x, handle_y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_InvisibleButton(ctx, "##body_resize", child_w, UIScale.round(8))
  local handle_active = r.ImGui_IsItemActive(ctx)
  local handle_hovered = r.ImGui_IsItemHovered(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local handle_color = handle_active and (Theme.colors.accent or 0x7AA2F7FF) or (handle_hovered and (Theme.colors.text_dim or 0xA0A0A0FF) or (Theme.colors.border or 0x444444FF))
  r.ImGui_DrawList_AddLine(draw_list, handle_x + UIScale.round(12), handle_y + UIScale.round(4), handle_x + child_w - UIScale.round(12), handle_y + UIScale.round(4), handle_color, handle_active and UIScale.px(2.0) or UIScale.px(1.0))
  if handle_hovered then r.ImGui_SetTooltip(ctx, "Drag to resize note | Double-click to fit") end
  local mouse_button = r.ImGui_MouseButton_Left and r.ImGui_MouseButton_Left() or 0
  local fit_clicked = handle_hovered and r.ImGui_IsMouseDoubleClicked and r.ImGui_IsMouseDoubleClicked(ctx, mouse_button)
  if fit_clicked then
    local new_height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, block.body_fit_height or (child_h / math.max(0.01, scale))))
    if math.floor(new_height + 0.5) ~= math.floor((block.height or child_h) + 0.5) then
      block.height = new_height
      mark_dirty(block)
    end
  elseif handle_active and r.ImGui_GetMouseDragDelta then
    if not block.resize_start_height then block.resize_start_height = block.height or (child_h / math.max(0.01, scale)) end
    local _, drag_y = r.ImGui_GetMouseDragDelta(ctx, mouse_button, 0)
    local new_height = math.max(MIN_BLOCK_HEIGHT, math.min(MAX_BLOCK_HEIGHT, (block.resize_start_height or (child_h / math.max(0.01, scale))) + ((drag_y or 0) / math.max(0.01, scale))))
    if math.floor(new_height + 0.5) ~= math.floor((block.height or child_h) + 0.5) then
      block.height = new_height
      mark_dirty(block)
    end
  else
    block.resize_start_height = nil
  end
end

local function draw_block(app, settings, block, index, width)
  local ctx = app.ctx
  prepare_block(block, state.context_info)
  local note_color = effective_note_color(block, state.context_info)
  local text_color = opaque_color(block.text_color, DEFAULT_TEXT_COLOR)
  r.ImGui_PushID(ctx, block.id or tostring(index))
  local arrow = block.collapsed and ">" or "v"
  local icon_button_w = UIScale.round(22)
  if r.ImGui_Button(ctx, arrow, icon_button_w, 0) then block.collapsed = not block.collapsed; mark_dirty(block) end
  r.ImGui_SameLine(ctx)
  -- Room for the buttons on this row, counted rather than guessed. This used to
  -- be a fixed 154px that matched the five buttons of the day, so adding the
  -- drawing button pushed the last one off the edge of the panel.
  local header_buttons = 6                        -- collapse, C, A, pencil, D, x
  local spacing = UIScale.round(8)
  if r.ImGui_GetStyleVar and r.ImGui_StyleVar_ItemSpacing then
    local sx = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    if sx and sx > 0 then spacing = sx end
  end
  local buttons_w = header_buttons * icon_button_w + header_buttons * spacing
  -- Below this the title field would be too small to read what is in it, so the
  -- buttons fold into one menu instead of running off the edge of the panel.
  local title_min = UIScale.round(90)
  local panel_w = width or UIScale.round(320)
  local overflow = (panel_w - buttons_w) < title_min
  local collapsed_w = 2 * icon_button_w + 2 * spacing   -- the arrow and the menu
  r.ImGui_PushItemWidth(ctx, math.max(UIScale.round(40),
    panel_w - (overflow and collapsed_w or buttons_w)))
  local style_count = push_note_style(ctx, note_color, text_color)
  local title_changed, title = r.ImGui_InputText(ctx, "##title", block.title or "Notes")
  pop_note_style(ctx, style_count)
  if title_changed then block.title = title; mark_dirty(block) end
  if Store and Store.is_reaper(block) and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "REAPER's own track note") end
  r.ImGui_PopItemWidth(ctx)

  local drawing_on = state.drawing_enabled or state.eraser_enabled
  local drawing_tip = state.eraser_enabled and "Eraser on -- drag over a line to rub it out"
    or (state.drawing_enabled and "Drawing on -- drag to draw" or "Drawing")
  local delete_label = #state.blocks <= 1 and "Clear" or "Delete"
  -- A popup cannot be opened from inside another one, so the menu records what
  -- was picked and it is acted on below, once the menu has closed.
  local want_colors, want_font, want_draw, want_duplicate, want_delete = false, false, false, false, false

  if overflow then
    r.ImGui_SameLine(ctx)
    if drawing_on then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.colors.accent) end
    if r.ImGui_Button(ctx, "...", icon_button_w, 0) then r.ImGui_OpenPopup(ctx, "##note_overflow") end
    if drawing_on then r.ImGui_PopStyleColor(ctx, 1) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "More") end
    if r.ImGui_BeginPopup(ctx, "##note_overflow") then
      if r.ImGui_MenuItem(ctx, "Colors") then want_colors = true end
      if r.ImGui_MenuItem(ctx, "Font") then want_font = true end
      if r.ImGui_MenuItem(ctx, drawing_on and "Drawing (on)" or "Drawing") then want_draw = true end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Duplicate") then want_duplicate = true end
      if r.ImGui_MenuItem(ctx, delete_label) then want_delete = true end
      r.ImGui_EndPopup(ctx)
    end
  else
    r.ImGui_SameLine(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), note_color)
    if r.ImGui_Button(ctx, "C", icon_button_w, 0) then want_colors = true end
    r.ImGui_PopStyleColor(ctx)
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Colors") end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "A", icon_button_w, 0) then want_font = true end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, normalize_font_family(block.font_family) .. " | " .. tostring(normalize_font_size(block.font_size)) .. " px") end
    r.ImGui_SameLine(ctx)
    -- Freehand drawing, the same feature TK Notes has. The mode belongs to the
    -- panel rather than the block, so the button reads "on" on every note.
    if drawing_on then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.colors.accent) end
    if r.ImGui_Button(ctx, "\xE2\x9C\x8E", icon_button_w, 0) then want_draw = true end
    if drawing_on then r.ImGui_PopStyleColor(ctx, 1) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, drawing_tip) end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "D", icon_button_w, 0) then want_duplicate = true end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Duplicate") end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "x", icon_button_w, 0) then want_delete = true end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, delete_label) end
  end

  if want_colors then r.ImGui_OpenPopup(ctx, "##note_colors") end
  if want_font then r.ImGui_OpenPopup(ctx, "##font_size") end
  if want_draw then r.ImGui_OpenPopup(ctx, "##note_draw") end
  -- Drawn whichever layout is in use, so a popup opened from the menu behaves
  -- exactly as it does from the button.
  draw_color_popup(ctx, block, state.context_info)
  draw_font_size_popup(ctx, block)
  draw_drawing_popup(ctx, block)
  if want_duplicate then duplicate_block(index) end
  if want_delete then remove_block(index); r.ImGui_PopID(ctx); return end
  if not block.collapsed then
    draw_body_editor(ctx, block, width or UIScale.round(320), UIScale.round(block.height or settings.block_height), note_color, text_color)
  end
  r.ImGui_Spacing(ctx)
  r.ImGui_PopID(ctx)
end

-- Focus toggle between Notes and the arrange view, driven by the module action
-- TK_Workbench_Notes_Toggle_focus.lua so the user picks the shortcut. From
-- REAPER the action arrives through handle_action. While typing here the
-- editor captures the keyboard and REAPER never sees the shortcut, so the keys
-- bound to that action are read from reaper-kb.ini and watched for here too.
-- The same idea as NotesFocus in the standalone TK Notes.
local NoteFocus = {
  ACTION_FILE = "tk_workbench_notes_toggle_focus.lua",
  chords = {},
  kb_next_read = 0,
  focused = false,
  drawn_at = 0,
  ignore_until = 0,
  block_id = nil,
}

NoteFocus.VK = {
  [8] = "Backspace", [9] = "Tab", [13] = "Enter", [27] = "Escape", [32] = "Space",
  [33] = "PageUp", [34] = "PageDown", [35] = "End", [36] = "Home",
  [37] = "LeftArrow", [38] = "UpArrow", [39] = "RightArrow", [40] = "DownArrow",
  [45] = "Insert", [46] = "Delete",
  [106] = "KeypadMultiply", [107] = "KeypadAdd", [109] = "KeypadSubtract",
  [110] = "KeypadDecimal", [111] = "KeypadDivide",
  [186] = "Semicolon", [187] = "Equal", [188] = "Comma", [189] = "Minus",
  [190] = "Period", [191] = "Slash", [192] = "GraveAccent",
  [219] = "LeftBracket", [220] = "Backslash", [221] = "RightBracket", [222] = "Apostrophe",
}

function NoteFocus.imgui_key(vk)
  local name = NoteFocus.VK[vk]
  if not name then
    if (vk >= 65 and vk <= 90) or (vk >= 48 and vk <= 57) then name = string.char(vk)
    elseif vk >= 96 and vk <= 105 then name = "Keypad" .. (vk - 96)
    elseif vk >= 112 and vk <= 123 then name = "F" .. (vk - 111) end
  end
  local fn = name and r["ImGui_Key_" .. name]
  return fn and fn() or nil
end

-- Re-read every few seconds so a newly assigned shortcut works without a restart.
function NoteFocus.read_keymap()
  local t = now()
  if t < NoteFocus.kb_next_read then return end
  NoteFocus.kb_next_read = t + 3
  NoteFocus.chords = {}
  if not (r.ImGui_IsKeyChordPressed and r.ImGui_Mod_Ctrl and r.GetResourcePath) then return end
  local file = io.open(r.GetResourcePath() .. "/reaper-kb.ini", "r")
  if not file then return end
  local id
  local keys = {}
  for line in file:lines() do
    local head = line:sub(1, 4)
    if head == "SCR " and not id then
      local section, sid, path = line:match('^SCR%s+%d+%s+(%d+)%s+(%S+)%s+"[^"]*"%s+"?([^"]+)"?')
      if section == "0" and path then
        local norm = path:gsub("\\", "/"):lower()
        if norm:sub(-#NoteFocus.ACTION_FILE - 1) == "/" .. NoteFocus.ACTION_FILE or norm == NoteFocus.ACTION_FILE then id = sid end
      end
    elseif head == "KEY " then
      local mods, key, cmd, section = line:match("^KEY%s+(%d+)%s+(%d+)%s+(%S+)%s+(%d+)")
      if section == "0" then keys[#keys + 1] = { tonumber(mods), tonumber(key), cmd } end
    end
  end
  file:close()
  if not id then return end
  for _, k in ipairs(keys) do
    local mods, key, cmd = k[1], k[2], k[3]
    if cmd == "_" .. id and mods < 128 then
      if mods & 1 == 0 then key = string.char(key % 256):upper():byte() end
      local ikey = NoteFocus.imgui_key(key)
      if ikey then
        local chord = ikey
        if mods & 4 ~= 0 then chord = chord | r.ImGui_Mod_Shift() end
        if mods & 8 ~= 0 then chord = chord | r.ImGui_Mod_Ctrl() end
        if mods & 16 ~= 0 then chord = chord | r.ImGui_Mod_Alt() end
        if mods & 32 ~= 0 and r.ImGui_Mod_Super then chord = chord | r.ImGui_Mod_Super() end
        NoteFocus.chords[#NoteFocus.chords + 1] = chord
      end
    end
  end
end

function NoteFocus.find_block()
  for _, block in ipairs(state.blocks) do
    if block.id == NoteFocus.block_id then return block end
  end
  return state.blocks[1]
end

-- Notes -> arrange: the editors stop taking keys and Workbench hands the
-- keyboard back to REAPER's main window.
function NoteFocus.release(app)
  for _, block in ipairs(state.blocks) do
    if block.editor and block.editor.active then
      NoteFocus.block_id = block.id
      block.editor.active = false
    end
  end
  if app.release_keyboard then app.release_keyboard() end
end

-- Arrange -> Notes: brings the Notes view forward, puts the caret back in the
-- block that had it and asks Workbench for the real keyboard focus.
function NoteFocus.take(app)
  if app.set_active_view and app.settings.active_module ~= M.id and app.settings.split_module ~= M.id then
    app.set_active_view(M.id)
  end
  app.cache.focus_window = true
  local block = NoteFocus.find_block()
  if block and not block.collapsed then
    local editor = ensure_body_editor(block)
    editor.active = true
  end
  if app.request_keyboard then app.request_keyboard() end
end

-- Called from M.draw while the Notes view is on screen.
function NoteFocus.watch(app)
  local ctx = app.ctx
  NoteFocus.drawn_at = now()
  NoteFocus.focused = r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) == true
  for _, block in ipairs(state.blocks) do
    if block.editor and block.editor.active then NoteFocus.block_id = block.id end
  end
  NoteFocus.read_keymap()
  if not NoteFocus.focused or #NoteFocus.chords == 0 then return end
  for _, chord in ipairs(NoteFocus.chords) do
    if r.ImGui_IsKeyChordPressed(ctx, chord) then
      NoteFocus.ignore_until = now() + 0.3
      NoteFocus.release(app)
      return
    end
  end
end

function M.handle_action(app, verb)
  verb = tostring(verb or ""):lower()
  if verb == "toggle_focus" then
    if now() < NoteFocus.ignore_until then return end
    local on_screen = now() - NoteFocus.drawn_at < 0.5
    if on_screen and NoteFocus.focused then NoteFocus.release(app) else NoteFocus.take(app) end
  else
    app.status = "Notes does not know the action: " .. tostring(verb)
  end
end

function M.init(app)
  ensure_settings(app)
end

local last_track_marker_sync = 0
local TRACK_NOTE_MARKERS = { "\xE2\x80\xA2", "\xE2\x97\x8F", "*", "[note]", "\xE2\x99\xAA" }

local function clear_all_track_markers(app, char)
  if not r.CountTracks or not r.GetTrack then return end
  local proj = Selection.valid_project((app.selection and app.selection.project and app.selection.project.pointer) or 0)
  for i = 0, r.CountTracks(proj) - 1 do
    local track = r.GetTrack(proj, i)
    if track then apply_track_marker(track, false, false, char) end
  end
end

-- What the marker scan knows of each track, so a note is decoded only when it
-- changed: [track] = { guid, raw, shared, legacy, legacy_at, has }
local marker_seen = {}
local LEGACY_LOOK_INTERVAL = 30
-- Reading many notes at once (a big project just opened) is spread over frames.
local MARKER_SCAN_BUDGET = 0.01

-- Notes from before the shared store, for tracks that have no shared note yet.
local function legacy_track_note(proj, track, guid)
  local raw = get_track_pext_note(track)
  if raw == "" and guid ~= "" then
    local legacy = read_proj_ext_state(proj, guid .. "::blocks")
    if legacy ~= "" then set_track_pext_note(track, legacy); raw = legacy end
  end
  if raw ~= "" then
    local ok, decoded = pcall(json.decode, raw)
    if ok and blocks_have_note(decoded) then return true end
  end
  if Store and guid ~= "" then
    local ok, doc = pcall(Store.read_legacy_tk, { kind = "track", project = proj, guid = guid, track = track }, STORE_OWNER)
    if ok and doc and blocks_have_note(doc.blocks) then return true end
  end
  return false
end

-- Returns whether the track has a note, and whether a marker may be taken off:
-- only where a note was before, so a name that happens to end in the marker
-- character is left alone on other tracks. Third result: this track has to wait
-- for the next frame, the time for this one is used up.
local function scan_track_note(proj, track, moment)
  local guid = r.GetTrackGUID and r.GetTrackGUID(track) or ""
  local known = marker_seen[track]
  if not known or known.guid ~= guid then
    known = { guid = guid }
    marker_seen[track] = known
  end
  local raw = ""
  if Store and Store.has_json() then
    local ok, value = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. Store.TRACK_PEXT_KEY, "", false)
    raw = ok and value or ""
  end
  local changed = known.raw ~= raw
  local look = changed or (raw == "" and moment - (known.legacy_at or 0) >= LEGACY_LOOK_INTERVAL)
  if look and now() - moment > MARKER_SCAN_BUDGET then return known.has == true, false, true end
  local has
  if raw ~= "" then
    if changed then
      local ok, doc = pcall(Store.load, { kind = "track", project = proj, guid = guid, track = track }, STORE_OWNER)
      -- A note that cannot be read is no reason to touch the name.
      if ok and doc then known.shared = blocks_have_note(doc.blocks) else known.shared = nil end
    end
    has = known.shared
  else
    if look then
      known.legacy, known.legacy_at = legacy_track_note(proj, track, guid), moment
    end
    has = known.legacy
  end
  local gone = has == false and (known.has == true or (raw ~= "" and changed))
  known.raw, known.has = raw, has
  return has == true, gone
end

local function sync_track_note_indicators(app, settings)
  if settings.track_note_indicator ~= "suffix" then return end
  if not r.CountTracks or not r.GetTrack or not r.GetSetMediaTrackInfo_String then return end
  local t = now()
  if t - last_track_marker_sync < 1.5 then return end
  last_track_marker_sync = t
  local proj = Selection.valid_project((app.selection and app.selection.project and app.selection.project.pointer) or 0)
  local char = settings.track_note_char or defaults.track_note_char
  for i = 0, r.CountTracks(proj) - 1 do
    local track = r.GetTrack(proj, i)
    if track then
      local has, gone, waits = scan_track_note(proj, track, t)
      if waits then last_track_marker_sync = 0 end
      if has or gone then apply_track_marker(track, has, true, char) end
    end
  end
end

-- For the filter button: the same tracks as the note icon of ReaDecorator, so
-- REAPER's own track notes count too. Leaves marker_seen to the marker scan.
local function track_has_note(proj, track)
  local ok, own = r.GetSetMediaTrackInfo_String(track, "P_NOTES", "", false)
  if ok and own and own:match("%S") then return true end
  local guid = r.GetTrackGUID and r.GetTrackGUID(track) or ""
  if Store and Store.has_json() then
    local has_raw, raw = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. Store.TRACK_PEXT_KEY, "", false)
    if has_raw and raw and raw ~= "" then
      local known = marker_seen[track]
      if known and known.guid == guid and known.raw == raw and known.shared ~= nil then return known.shared end
      local loaded, doc = pcall(Store.load, { kind = "track", project = proj, guid = guid, track = track }, STORE_OWNER)
      -- one that cannot be read is still a note: do not hide its track
      if not loaded or not doc then return true end
      return blocks_have_note(doc.blocks)
    end
  end
  return legacy_track_note(proj, track, guid)
end

local function draw_note_filter_button(app, width)
  local ctx = app.ctx
  local proj = Selection.valid_project((app.selection and app.selection.project and app.selection.project.pointer) or 0)
  local active = NoteFilter.active(proj)
  if active then
    local active_bg = Theme.colors.accent & 0xFFFFFFAA
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), active_bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.text_for_background(active_bg, Theme.colors.text, nil, 4.5))
  end
  local clicked = r.ImGui_Button(ctx, "Filter##note_filter", width, 0)
  if active then r.ImGui_PopStyleColor(ctx, 2) end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, active and "Only tracks with a note are shown.\nClick: show the other tracks again"
      or "Show only the tracks that have a note, with the folders they are in")
  end
  if not clicked then return end
  if active then
    app.status = "Notes: " .. NoteFilter.release(proj) .. " tracks shown again"
    return
  end
  save_current(app)
  local noted, hidden = NoteFilter.apply(proj, function(track) return track_has_note(proj, track) end)
  if noted == 0 then app.status = "Notes: no track has a note"
  elseif hidden == 0 then app.status = "Notes: nothing to hide"
  else app.status = "Notes: " .. noted .. " tracks with a note, " .. hidden .. " hidden" end
end

local function draw_notes_settings_popup(app, settings)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##notes_settings") then return end
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Track note indicator")
  local enabled = settings.track_note_indicator == "suffix"
  local changed, value = r.ImGui_Checkbox(ctx, "Mark tracks that have a note", enabled)
  if changed then
    if value then
      settings.track_note_indicator = "suffix"
      last_track_marker_sync = 0
    else
      settings.track_note_indicator = "off"
      clear_all_track_markers(app, settings.track_note_char or defaults.track_note_char)
    end
    if app.save_settings then app.save_settings() end
  end
  r.ImGui_PushItemWidth(ctx, UIScale.round(90))
  if r.ImGui_BeginCombo(ctx, "Marker", settings.track_note_char or defaults.track_note_char) then
    for _, marker in ipairs(TRACK_NOTE_MARKERS) do
      if r.ImGui_Selectable(ctx, marker, marker == settings.track_note_char) and marker ~= settings.track_note_char then
        clear_all_track_markers(app, settings.track_note_char or defaults.track_note_char)
        settings.track_note_char = marker
        last_track_marker_sync = 0
        if app.save_settings then app.save_settings() end
      end
    end
    r.ImGui_EndCombo(ctx)
  end
  r.ImGui_PopItemWidth(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Shown after the track name. Travels with track templates and copies.")
  r.ImGui_Separator(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Text file")
  local txt_changed, txt_on = r.ImGui_Checkbox(ctx, "Auto-save TXT in project folder", NoteTxt.enabled())
  if txt_changed then
    NoteTxt.set_enabled(txt_on)
    if txt_on then NoteTxt.write(state.context_info, state.blocks) end
  end
  local has_target = NoteTxt.target(state.context_info) ~= nil
  if not has_target then r.ImGui_BeginDisabled(ctx, true) end
  if r.ImGui_Button(ctx, "Show TXT in project folder") then NoteTxt.reveal(state.context_info) end
  if not has_target then r.ImGui_EndDisabled(ctx) end
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "A plain-text copy next to the .rpp, updated as you type.\nShared with TK Notes. Global notes and unsaved projects are skipped.")
  r.ImGui_EndPopup(ctx)
end

function M.update(app)
  local settings, info = ensure_context(app)
  if state.dirty and now() - (state.last_edit_time or 0) >= settings.auto_save_interval then save_current(app) end
  sync_track_note_indicators(app, settings)
end

function M.draw(app)
  local ctx = app.ctx
  local settings, info = ensure_context(app)
  refresh_from_shared_store(app)
  NoteFocus.watch(app)
  local width = r.ImGui_GetContentRegionAvail(ctx)
  draw_context_bar(app, settings, info, width)
  local settings_btn_w = UIScale.round(30)
  local add_gap = UIScale.gap(4)
  local filter_btn_w = UIScale.round(56)
  local add_w = math.max(UIScale.round(56), (width or UIScale.round(320)) - settings_btn_w - filter_btn_w - add_gap * 2)
  if info.can_edit then
    if r.ImGui_Button(ctx, "+ Note", add_w, 0) then add_block() end
  else
    r.ImGui_BeginDisabled(ctx, true)
    r.ImGui_Button(ctx, "+ Note", add_w, 0)
    r.ImGui_EndDisabled(ctx)
  end
  r.ImGui_SameLine(ctx, 0, add_gap)
  draw_note_filter_button(app, filter_btn_w)
  r.ImGui_SameLine(ctx, 0, add_gap)
  if r.ImGui_Button(ctx, "...##notes_settings_btn", settings_btn_w, 0) then r.ImGui_OpenPopup(ctx, "##notes_settings") end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Notes settings") end
  draw_notes_settings_popup(app, settings)
  r.ImGui_Separator(ctx)
  local _, remaining_h = r.ImGui_GetContentRegionAvail(ctx)
  local list_h = math.max(UIScale.round(40), (remaining_h or UIScale.round(200)) - UI.info_line_height(ctx))
  local child_visible = r.ImGui_BeginChild(ctx, "##notes_blocks", 0, list_h, 0)
  if child_visible then
    if info.can_edit then
      -- Measured in here, not handed down from outside. Once the list is long
      -- enough to scroll, the scrollbar takes a slice of this child that the
      -- outer measurement knows nothing about - and how wide that slice is
      -- depends on the theme and on the "Hide scrollbars" setting, which sets it
      -- to zero. Asking for what is left covers every one of those cases.
      local list_w = select(1, r.ImGui_GetContentRegionAvail(ctx))
      list_w = math.max(UIScale.round(120), (list_w or width or UIScale.round(320)) - UIScale.round(4))
      for index, block in ipairs(state.blocks) do draw_block(app, settings, block, index, list_w) end
    else
      r.ImGui_TextColored(ctx, Theme.colors.warning, info.label or "Context unavailable")
    end
    r.ImGui_EndChild(ctx)
  end
  UI.draw_info_line(ctx, info_text(settings, info))
end

function M.shutdown(app)
  save_current(app)
  release_blocks_images(state.blocks)
end

return M