local r = reaper
local Dialogs = require("core.dialogs")
local Engine = require("core.engine")
local Exporter = require("core.exporter")
local SeqBus = require("core.seq_bus")
local Theme = require("core.theme")
local Store = require("core.browser_store")
local Relink = require("core.relink")
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local Rack = require("core.rack")
local Lane = require("core.lane")
local Pads = require("core.padnames")

local M = {}

local GRID_COLS = 4
local GRID_ROWS = 4
local GRID_SLOTS = GRID_COLS * GRID_ROWS
local DEFAULT_BASE_NOTE = 36
local COVER_EXT_KEY = "P_EXT:TK_KIT_MAKER_COVER"
local MIDI_INPUT_EXT_KEY = "P_EXT:TK_KIT_MAKER_MIDI_INPUT"
local PAD_AUTO_NAME_EXT_KEY = "P_EXT:TK_KIT_MAKER_PAD_AUTO_NAME"

local function save(app)
  if app.browser then
    Store.save(app.browser)
  end
end

local function file_leaf(path)
  return tostring(path or ""):match("([^/\\]+)$") or tostring(path or "")
end

local function file_stem(path)
  return file_leaf(path):gsub("%.[%w]+$", "")
end

local function normalized_path(path)
  return Exporter.normalize(path or "")
end

local function parent_folder_name(path)
  local normalized = normalized_path(path)
  local parent = normalized:match("^(.*)/[^/]+$") or ""
  return parent:match("([^/]+)$") or ""
end

local function file_ext(path)
  local ext = tostring(path or ""):match("(%.[%w]+)$")
  return ext or ""
end

local AUDIO_EXT = {
  wav = true,
  wave = true,
  aif = true,
  aiff = true,
  flac = true,
  mp3 = true,
  ogg = true,
  opus = true,
  m4a = true,
  wv = true,
}

local DROP_PAYLOAD_TYPES = {
  "TK_WORKBENCH_MEDIA_FILE",
  "REAPER_MEDIAFOLDER",
  "text/uri-list",
  "UTF8_STRING",
  "TEXT",
  "FILE_PATH",
  "FILES",
}

local function decode_file_uri(uri)
  local s = tostring(uri or "")
  if s == "" then return "" end
  s = s:gsub("^<", ""):gsub(">$", "")
  s = s:gsub("^file://", "")
  s = s:gsub("^localhost/", "")
  s = s:gsub("^/([A-Za-z]:)", "%1")
  s = s:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
  return s
end

local function is_audio_file_path(path)
  local p = tostring(path or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if p == "" then return false end
  p = p:gsub('^"', ""):gsub('"$', "")
  local ext = p:match("%.([%w]+)$")
  ext = ext and ext:lower() or ""
  if ext == "" then return false end
  return AUDIO_EXT[ext] == true
end

local function extract_sample_path_from_payload(payload)
  local text = tostring(payload or "")
  if text == "" then return nil end
  text = text:gsub("%z", "\n")
  text = text:gsub("\r", "")
  for line in text:gmatch("[^\n]+") do
    local candidate = tostring(line or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if candidate ~= "" then
      candidate = candidate:gsub('^"', ""):gsub('"$', "")
      if candidate:lower():match("^file://") or candidate:match("^<file://") then
        candidate = decode_file_uri(candidate)
      end
      if is_audio_file_path(candidate) then
        return candidate
      end
    end
  end
  if is_audio_file_path(text) then
    return text
  end
  return nil
end

local function accept_dropped_sample_path(ctx)
  if r.ImGui_AcceptDragDropPayloadFiles and r.ImGui_GetDragDropPayloadFile then
    local ok_files, count = r.ImGui_AcceptDragDropPayloadFiles(ctx)
    if ok_files and tonumber(count) and tonumber(count) > 0 then
      for i = 0, tonumber(count) - 1 do
        local ok_file, file_path = r.ImGui_GetDragDropPayloadFile(ctx, i)
        if ok_file then
          local sample_path = extract_sample_path_from_payload(file_path)
          if sample_path then return sample_path end
        end
      end
    end
  end

  if not r.ImGui_AcceptDragDropPayload then return nil end

  for _, payload_type in ipairs(DROP_PAYLOAD_TYPES) do
    local ok_payload, payload = r.ImGui_AcceptDragDropPayload(ctx, payload_type)
    if ok_payload then
      local sample_path = extract_sample_path_from_payload(payload)
      if sample_path then return sample_path end
    end
  end

  if r.ImGui_GetDragDropPayload then
    local ok_type, payload_type = r.ImGui_GetDragDropPayload(ctx)
    if ok_type and payload_type and payload_type ~= "" then
      local ok_payload, payload = r.ImGui_AcceptDragDropPayload(ctx, payload_type)
      if ok_payload then
        local sample_path = extract_sample_path_from_payload(payload)
        if sample_path then return sample_path end
      end
    end
  end

  return nil
end

local function safe_filename(text)
  local s = tostring(text or ""):gsub("[<>:\"/\\|%?%*]", "_"):gsub("%s+$", "")
  s = s:gsub("^%s+", "")
  return s ~= "" and s or "Untitled"
end

local function global_mouse_pos(ctx)
  if r.GetMousePosition and r.ImGui_PointConvertNative then
    local sx, sy = r.GetMousePosition()
    local ok, mx, my = pcall(r.ImGui_PointConvertNative, ctx, sx, sy)
    if ok and mx and my then
      return mx, my
    end
  end
  return r.ImGui_GetMousePos(ctx)
end

local function point_in_rect(mx, my, x1, y1, x2, y2)
  return mx >= x1 and mx <= x2 and my >= y1 and my <= y2
end

local function now_seconds()
  return r.time_precise and r.time_precise() or os.clock()
end

local function flash_pads_from_recent_midi(manager, grid_base_note)
  if not manager or not r.MIDI_GetRecentInputEvent then return end
  if manager.midi_last_retval == nil then
    manager.midi_last_retval = r.MIDI_GetRecentInputEvent(0) or 0
    return
  end
  manager.pad_click_flash = manager.pad_click_flash or {}
  local now = now_seconds()
  local first_retval = nil
  for idx = 0, 127 do
    local retval, msg = r.MIDI_GetRecentInputEvent(idx)
    if idx == 0 then first_retval = retval end
    if retval == 0 or retval == manager.midi_last_retval then break end
    if msg and #msg >= 3 then
      local status = string.byte(msg, 1) or 0
      local data1 = string.byte(msg, 2) or 0
      local data2 = string.byte(msg, 3) or 0
      local msg_type = status & 0xF0
      if msg_type == 0x90 and data2 > 0 then
        local slot = (math.floor(data1 + 0.5) - math.floor(grid_base_note + 0.5)) + 1
        if slot >= 1 and slot <= GRID_SLOTS then
          manager.pad_click_flash[slot] = math.max(manager.pad_click_flash[slot] or 0, now + 0.16)
        end
      end
    end
  end
  if first_retval and first_retval ~= 0 then
    manager.midi_last_retval = first_retval
  end
end

local function lane_allowed_by_solo(solo_map, any_solo, lane)
  if any_solo ~= true then return true end
  return type(solo_map) == "table" and solo_map[lane] == true
end

-- Lights a pad while a note that belongs to it is sounding in an item on its
-- track, so playing an exported pattern shows the same thing the sequencer does.
--
-- Which note belongs to which pad only became a question with container racks.
-- On a folder rack each pad has a track of its own and a note filter in front of
-- it, so any note playing on that track is that pad by construction. Sixteen
-- pads sharing one track have no such luck: the first version asked "is anything
-- sounding here", and every note lit all sixteen.
--
-- A pad blinks on the HIT, not for as long as the note lasts. It used to light
-- while the note was sounding, which was fine when exported notes were a step
-- long and wrong as soon as they were not: a one-shot lane exports a note that
-- runs to the next hit, so a kick on step 1 with the next on step 9 held its pad
-- lit for eight steps. The sequencer's own indicator has always worked off the
-- moment of the trigger, and this now matches it.
--
-- Scanned once per TRACK rather than once per row. Sixteen container pads are
-- sixteen rows over one track and one item, so the old shape re-read every note
-- in the pattern sixteen times a frame.
local function flash_pads_from_playing_items(manager, rows, solo_map, any_solo)
  if not manager or type(rows) ~= "table" then return end
  local play_state = math.floor(tonumber((r.GetPlayState and r.GetPlayState()) or 0) or 0)
  if (play_state & 1) ~= 1 then return end
  if not r.GetPlayPosition or not r.CountTrackMediaItems or not r.GetTrackMediaItem then return end
  if not r.GetMediaItemInfo_Value or not r.GetActiveTake or not r.TakeIsMIDI then return end
  if not r.MIDI_GetPPQPosFromProjTime or not r.MIDI_CountEvts or not r.MIDI_GetNote then return end
  if not r.MIDI_GetProjTimeFromPPQPos then return end

  -- How recently a note must have started to count as a hit. Wide enough that a
  -- slow frame cannot step over it, short enough to read as a blink.
  local HIT_WINDOW = 0.12

  local now = now_seconds()
  local play_pos = tonumber(r.GetPlayPosition()) or 0
  manager.pad_click_flash = manager.pad_click_flash or {}

  -- track -> { any = bool, [pitch] = true }
  local sounding = {}

  local function scan(tr)
    local found = sounding[tr]
    if found then return found end
    found = { any = false }
    sounding[tr] = found

    local item_count = r.CountTrackMediaItems(tr)
    for item_idx = 0, item_count - 1 do
      local item = r.GetTrackMediaItem(tr, item_idx)
      if item then
        local item_pos = tonumber(r.GetMediaItemInfo_Value(item, "D_POSITION") or 0) or 0
        local item_len = tonumber(r.GetMediaItemInfo_Value(item, "D_LENGTH") or 0) or 0
        if play_pos >= item_pos and play_pos < (item_pos + item_len) then
          local take = r.GetActiveTake(item)
          if take and r.TakeIsMIDI(take) then
            local ppq = tonumber(r.MIDI_GetPPQPosFromProjTime(take, play_pos) or 0) or 0
            local _, note_count = r.MIDI_CountEvts(take)
            for note_idx = 0, (note_count or 0) - 1 do
              local ok, _, muted, start_ppq, _, _, pitch = r.MIDI_GetNote(take, note_idx)
              if not ok then break end
              local st = tonumber(start_ppq or 0) or 0
              -- Notes come back in start order, so nothing after this one has
              -- begun yet.
              if st > ppq then break end
              if not muted then
                local st_time = tonumber(r.MIDI_GetProjTimeFromPPQPos(take, st)) or nil
                local age = st_time and (play_pos - st_time) or nil
                if age and age >= 0 and age <= HIT_WINDOW then
                  found.any = true
                  local p = math.floor(tonumber(pitch) or -1)
                  if p >= 0 then found[p] = true end
                end
              end
            end
          end
        end
      end
    end
    return found
  end

  for i = 1, #rows do
    local row = rows[i]
    local slot = row and (row.slot or row.grid_slot) or nil
    local tr = row and row.track or nil
    if slot and slot >= 1 and slot <= GRID_SLOTS and tr and lane_allowed_by_solo(solo_map, any_solo, slot) then
      local found = scan(tr)
      local lane_active
      if row.container then
        -- The pad answers to one note, so that is the only one that lights it.
        local note = row.note and math.floor(row.note) or nil
        lane_active = (note ~= nil) and found[note] == true
      else
        lane_active = found.any
      end
      if lane_active then
        manager.pad_click_flash[slot] = math.max(manager.pad_click_flash[slot] or 0, now + 0.08)
      end
    end
  end
end

local stop_preview
local play_preview
local stop_track_audition
local get_selected_rack_parent_track
local collect_rows
local pad_release_note_off_enabled
local ensure_pad_note_filter
local find_rs5k_fx
local remove_all_rs5k_fx
local sync_manager_bus_routing

local function lane_tracks_from_rows(rows)
  local ordered = {}
  for i = 1, #(rows or {}) do
    local row = rows[i]
    if row and row.track then
      ordered[#ordered + 1] = row.track
    end
  end
  table.sort(ordered, function(a, b)
    local ai = r.GetMediaTrackInfo_Value(a, "IP_TRACKNUMBER") or 0
    local bi = r.GetMediaTrackInfo_Value(b, "IP_TRACKNUMBER") or 0
    return ai < bi
  end)
  local out = {}
  for i = 1, #ordered do
    out[#out + 1] = ordered[i]
  end
  return out
end

local function direct_midi_note_on(note, vel)
  if not r.StuffMIDIMessage then return false end
  local n = math.max(0, math.min(127, math.floor(tonumber(note) or 0)))
  local v = math.max(1, math.min(127, math.floor(tonumber(vel) or 127)))
  r.StuffMIDIMessage(0, 0x90, n, v)
  return true
end

local function direct_midi_note_off(note)
  if not r.StuffMIDIMessage then return false end
  local n = math.max(0, math.min(127, math.floor(tonumber(note) or 0)))
  r.StuffMIDIMessage(0, 0x80, n, 0)
  return true
end

local function fx_looks_like_rs5k(track, fx)
  return RS5K.looks_like(track, fx)
end

local function fx_looks_like_instrument(track, fx)
  if not track or fx == nil or fx < 0 then return false end
  local ok, name = r.TrackFX_GetFXName(track, fx, "")
  if not ok or not name then return false end
  local lower_name = name:lower()
  if lower_name:find("vsti:", 1, true) then return true end
  if lower_name:find("vst3i:", 1, true) then return true end
  if lower_name:find("clapi:", 1, true) then return true end
  if lower_name:find("aui:", 1, true) then return true end
  if lower_name:find("dxi:", 1, true) then return true end
  if lower_name:find("instrument", 1, true) then return true end
  return false
end

local function instrument_display_name(raw_name)
  local s = tostring(raw_name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local lower = s:lower()
  local prefixes = { "vsti:", "vst3i:", "clapi:", "aui:", "dxi:" }
  for i = 1, #prefixes do
    local p = prefixes[i]
    if lower:find(p, 1, true) == 1 then
      s = s:sub(#p + 1)
      break
    end
  end
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function find_non_rs5k_instrument_name(track)
  if not track or not r.TrackFX_GetCount then return nil end
  local count = r.TrackFX_GetCount(track)
  for fx = 0, count - 1 do
    if fx_looks_like_instrument(track, fx) and not fx_looks_like_rs5k(track, fx) then
      local ok, name = r.TrackFX_GetFXName(track, fx, "")
      local display = instrument_display_name(ok and name or "")
      if display ~= "" then return display end
    end
  end
  if r.TrackFX_GetRecCount then
    local rec_count = r.TrackFX_GetRecCount(track)
    for i = 0, rec_count - 1 do
      local fx = 0x1000000 + i
      if fx_looks_like_instrument(track, fx) and not fx_looks_like_rs5k(track, fx) then
        local ok, name = r.TrackFX_GetFXName(track, fx, "")
        local display = instrument_display_name(ok and name or "")
        if display ~= "" then return display end
      end
    end
  end
  return nil
end

local function maybe_auto_name_pad_track(track, instrument_name)
  if not track or not instrument_name or instrument_name == "" then return false end
  if not r.GetSetMediaTrackInfo_String then return false end
  local _, current_name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  local _, last_auto_name = r.GetSetMediaTrackInfo_String(track, PAD_AUTO_NAME_EXT_KEY, "", false)
  current_name = tostring(current_name or "")
  last_auto_name = tostring(last_auto_name or "")
  local is_default_pad = current_name:lower():match("^pad%s*%d+$") ~= nil
  local can_overwrite = current_name == "" or is_default_pad or (last_auto_name ~= "" and current_name == last_auto_name)
  if not can_overwrite then return false end
  if current_name ~= instrument_name then
    r.GetSetMediaTrackInfo_String(track, "P_NAME", instrument_name, true)
  end
  r.GetSetMediaTrackInfo_String(track, PAD_AUTO_NAME_EXT_KEY, instrument_name, true)
  return true
end

local function apply_synth_pad_setup(track, midi_note)
  if not track then return false end
  local synth_name = find_non_rs5k_instrument_name(track)
  remove_all_rs5k_fx(track)
  ensure_pad_note_filter(track, midi_note)
  if synth_name and synth_name ~= "" then
    maybe_auto_name_pad_track(track, synth_name)
  end
  return true
end

local function track_has_non_rs5k_instrument(track)
  if not track or not r.TrackFX_GetCount then return false end
  local count = r.TrackFX_GetCount(track)
  for fx = 0, count - 1 do
    if fx_looks_like_instrument(track, fx) and not fx_looks_like_rs5k(track, fx) then
      return true
    end
  end
  if r.TrackFX_GetRecCount then
    local rec_count = r.TrackFX_GetRecCount(track)
    for i = 0, rec_count - 1 do
      local fx = 0x1000000 + i
      if fx_looks_like_instrument(track, fx) and not fx_looks_like_rs5k(track, fx) then
        return true
      end
    end
  end
  return false
end

local function play_track_audition(current, manager, note, obey_note_off, parent, lane_tracks)
  if not current or not current.track then return false end
  local midi_note = math.max(0, math.min(127, math.floor(tonumber(note) or 0)))
  if not current.container and track_has_non_rs5k_instrument(current.track) then
    apply_synth_pad_setup(current.track, midi_note)
  end
  -- The drum engine can be struck directly, whether the kit is armed or not.
  local ok
  if Drum.is(current.fx) and current.sample_path then
    ok = Drum.hit(current.track, current.fx, 127)
    manager.direct_audition_pad = ok and { track = current.track, fx = current.fx } or nil
  else
    ok = direct_midi_note_on(midi_note, 127)
    if ok then
      manager.direct_audition_note = midi_note
    end
  end
  if ok then
    manager.audition_parent = parent
    manager.audition_lane_tracks = lane_tracks
    manager.preview_path = (current.sample_path and current.sample_path ~= "") and current.sample_path or (current.track_name or "")
    manager.track_audition_note = midi_note
    manager.track_audition_track = current.track
    manager.track_audition_slot = current.slot or current.grid_slot
    return true
  end
  return false
end

stop_track_audition = function(manager, parent, lane_tracks)
  local sent = false
  if manager and manager.direct_audition_note then
    sent = direct_midi_note_off(manager.direct_audition_note) == true
  end
  local pad = manager and manager.direct_audition_pad
  if pad and (not r.ValidatePtr2 or r.ValidatePtr2(0, pad.track, "MediaTrack*")) then
    sent = Drum.let_go(pad.track, pad.fx)
  end
  if manager then
    manager.direct_audition_pad = nil
    manager.direct_audition_note = nil
    manager.audition_parent = nil
    manager.audition_lane_tracks = nil
    manager.track_audition_note = nil
    manager.track_audition_track = nil
    manager.track_audition_slot = nil
    manager.preview_path = nil
  end
  return sent
end

local function audition_selected_sample(app, current, parent, lane_tracks)
  if not current or not current.track then return false end

  local manager = app.rs5k_manager
  local slot = current.slot or current.grid_slot
  local note = current.note or (DEFAULT_BASE_NOTE + ((current.grid_slot or 1) - 1))
  local ok = play_track_audition(current, manager, note, pad_release_note_off_enabled(current), parent, lane_tracks)
  if ok then
    manager.track_audition_slot = slot
  end
  return ok
end

local function open_row_rs5k(row)
  if not row or not row.track or not row.has_rs5k or not row.fx or row.fx < 0 then return false end
  local track, fx = row.track, row.fx
  if Drum.is(fx) then track, fx = Drum.locate(track) end
  if not track then return false end
  if r.TrackFX_Show then
    pcall(r.TrackFX_Show, track, fx, 3)
  end
  if r.TrackFX_SetOpen then
    pcall(r.TrackFX_SetOpen, track, fx, true)
  end
  return true
end

local function selected_collection_cover(app)
  local state = app.browser
  if not state then return nil end
  local collections = state.browser_mode == "kits" and state.kit_collections or state.collections
  local selected_id = state.browser_mode == "kits" and state.kit_selected_id or state.sample_selected_id
  for _, col in ipairs(collections or {}) do
    if col.id == selected_id then
      return col.cover_path
    end
  end
  return nil
end

local function selected_kit_collection_cover(app)
  local state = app.browser
  if not state then return nil end
  for _, col in ipairs(state.kit_collections or {}) do
    if col.id == state.kit_selected_id then
      return col.cover_path
    end
  end
  return nil
end

local function selected_collection_name(app)
  local state = app.browser
  if not state then return nil end
  local collections = state.browser_mode == "kits" and state.kit_collections or state.collections
  local selected_id = state.browser_mode == "kits" and state.kit_selected_id or state.sample_selected_id
  for _, col in ipairs(collections or {}) do
    if col.id == selected_id then
      return col.name or file_leaf(col.path)
    end
  end
  return nil
end

local function track_cover_path(track)
  if not track then return nil end
  local ok, value = r.GetSetMediaTrackInfo_String(track, COVER_EXT_KEY, "", false)
  if not ok then return nil end
  value = normalized_path(value)
  return value ~= "" and value or nil
end

local function rows_have_samples(rows)
  for _, row in ipairs(rows or {}) do
    if row.sample_path and row.sample_path ~= "" then
      return true
    end
  end
  return false
end

local function track_guid(track)
  if not track or not r.GetTrackGUID then return nil end
  return r.GetTrackGUID(track)
end

local function resolve_cover_path(app, parent, rows)
  local cover_path = track_cover_path(parent)
  if cover_path and cover_path ~= "" then
    return cover_path
  end
  if rows_have_samples(rows) then
    local manager = app and app.rs5k_manager
    local guid = track_guid(parent)
    if manager and guid then
      manager.cover_fallback_by_track = manager.cover_fallback_by_track or {}
      local remembered = manager.cover_fallback_by_track[guid]
      if remembered and remembered ~= "" then
        return remembered
      end
      local fallback = selected_kit_collection_cover(app)
      if fallback and fallback ~= "" then
        manager.cover_fallback_by_track[guid] = fallback
        return fallback
      end
      return nil
    end
    return selected_kit_collection_cover(app) or selected_collection_cover(app)
  end
  return nil
end

local function track_midi_input_value(track)
  if not track then return 6112 end
  local ok, value = r.GetSetMediaTrackInfo_String(track, MIDI_INPUT_EXT_KEY, "", false)
  if ok and value and value ~= "" then
    local stored = tonumber(value)
    if stored then return stored end
  end
  local rec_input = math.floor(r.GetMediaTrackInfo_Value(track, "I_RECINPUT") or -1)
  if rec_input >= 4096 then
    return rec_input
  end
  return 6112
end

local function set_track_midi_input_value(track, value)
  if not track then return false end
  local stored = math.floor(tonumber(value) or 6112)
  r.GetSetMediaTrackInfo_String(track, MIDI_INPUT_EXT_KEY, tostring(stored), true)
  r.SetMediaTrackInfo_Value(track, "I_RECINPUT", stored)
  return true
end

local function midi_input_options()
  local options = {
    { value = 6112, label = "All MIDI" },
  }
  if r.GetNumMIDIInputs and r.GetMIDIInputName then
    local count = r.GetNumMIDIInputs()
    for index = 0, count - 1 do
      local ok, name = r.GetMIDIInputName(index, "")
      if ok and name and name ~= "" then
        options[#options + 1] = {
          value = 4096 + (index * 32),
          label = name,
        }
      end
    end
  end
  return options
end

local function rack_all_armed(parent, rows)
  if not parent then return false end
  local target = SeqBus.find_bus(parent) or parent
  return math.floor(r.GetMediaTrackInfo_Value(target, "I_RECARM") or 0) == 1
end

local function apply_rack_midi_input(parent, rows, value)
  if not parent then return false end
  local stored = math.floor(tonumber(value) or 6112)
  local target = SeqBus.find_bus(parent) or parent
  set_track_midi_input_value(target, stored)
  return true
end

local function set_rack_arm_state(parent, rows, armed, midi_value)
  if not parent then return false end
  local target = SeqBus.find_bus(parent) or parent
  local arm_value = armed and 1 or 0
  local monitor_value = armed and 2 or 0
  local input_value = math.floor(tonumber(midi_value) or track_midi_input_value(target))
  if armed then
    apply_rack_midi_input(parent, rows, input_value)
  end
  r.SetMediaTrackInfo_Value(parent, "I_RECARM", target == parent and arm_value or 0)
  r.SetMediaTrackInfo_Value(parent, "I_RECMON", target == parent and monitor_value or 0)
  r.SetMediaTrackInfo_Value(parent, "I_RECMODE", 0)
  r.SetMediaTrackInfo_Value(target, "I_RECARM", arm_value)
  r.SetMediaTrackInfo_Value(target, "I_RECMON", monitor_value)
  r.SetMediaTrackInfo_Value(target, "I_RECMODE", 0)
  for _, row in ipairs(rows or {}) do
    if row.track and not row.container then
      r.SetMediaTrackInfo_Value(row.track, "I_RECARM", 0)
      r.SetMediaTrackInfo_Value(row.track, "I_RECMON", 0)
      r.SetMediaTrackInfo_Value(row.track, "I_RECMODE", 0)
    end
  end
  if armed then
    set_track_midi_input_value(target, input_value)
  end
  return true
end

local function track_name(track)
  local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  if name and name ~= "" then return name end
  local idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 0
  return "Track " .. tostring(math.floor(idx + 0.5))
end

local function sync_rename_state(app, parent)
  local state = app.rs5k_manager
  if not state then return end
  local guid = parent and r.GetTrackGUID and r.GetTrackGUID(parent) or nil
  if state.rename_track_guid ~= guid then
    state.rename_track_guid = guid
    state.rename_buffer = parent and track_name(parent) or ""
  end
end

local function rename_kit_track(app, parent)
  local state = app.rs5k_manager
  if not state or not parent then return false end
  local new_name = tostring(state.rename_buffer or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if new_name == "" then return false end
  r.GetSetMediaTrackInfo_String(parent, "P_NAME", new_name, true)
  return true
end

local function suggest_manager_kit_name(app, rows)
  local kitdef = { slots = {} }
  local pools = {}
  local alias = selected_collection_name(app) or "Kit"
  local folders = {}
  local seen_folders = {}

  for _, row in ipairs(rows or {}) do
    if row.sample_path and row.sample_path ~= "" then
      local folder = parent_folder_name(row.sample_path)
      if folder ~= "" and not seen_folders[folder:lower()] then
        seen_folders[folder:lower()] = true
        folders[#folders + 1] = folder
      end
    end
  end

  pools.main = {
    alias = alias,
    folders = folders,
  }

  for _, row in ipairs(rows or {}) do
    kitdef.slots[#kitdef.slots + 1] = {
      type_label = "Pad",
      keyword = "",
    }
  end

  return Engine.suggest_kit_name(kitdef, pools, app.script_path, app.rs5k_manager.rename_seed)
end

local function open_rename_popup(app, parent)
  sync_rename_state(app, parent)
  app.rs5k_manager.rename_popup_open = true
end

local function draw_rename_popup(app, parent, rows)
  local ctx = app.ctx
  local state = app.rs5k_manager
  if state.rename_popup_open then
    r.ImGui_OpenPopup(ctx, "Rename kit##kit_manager_rename_popup")
    state.rename_popup_open = false
  end

  local visible = r.ImGui_BeginPopupModal(ctx, "Rename kit##kit_manager_rename_popup", true, r.ImGui_WindowFlags_AlwaysAutoResize())
  if not visible then return end

  r.ImGui_SetNextItemWidth(ctx, 280)
  local rename_changed, rename_value = r.ImGui_InputText(ctx, "Kit name##kit_manager_popup_name", state.rename_buffer or "")
  if rename_changed then
    state.rename_buffer = rename_value
  end

  r.ImGui_SetNextItemWidth(ctx, 180)
  local seed_changed, seed_value = r.ImGui_InputTextWithHint(ctx, "Start word##kit_manager_popup_seed", "optional", state.rename_seed or "")
  if seed_changed then
    state.rename_seed = tostring(seed_value or ""):gsub("^%s+", ""):gsub("%s+$", "")
  end

  r.ImGui_SameLine(ctx)
  if Theme.ghost_button(ctx, "Generate##kit_manager_popup_generate", 86, 0) then
    state.rename_buffer = suggest_manager_kit_name(app, rows)
  end

  if Theme.ghost_button(ctx, "Cancel##kit_manager_popup_cancel", 90, 0) then
    sync_rename_state(app, parent)
    r.ImGui_CloseCurrentPopup(ctx)
  end
  r.ImGui_SameLine(ctx)
  if Theme.primary_button(ctx, "Apply##kit_manager_popup_apply", 90, 0) then
    rename_kit_track(app, parent)
    r.ImGui_CloseCurrentPopup(ctx)
  end

  r.ImGui_EndPopup(ctx)
end

-- How far a pad's start/end offsets must sit from the ends before the pad
-- counts as trimmed. RS5K hands these back as floats, so an untouched pad is
-- not reliably exactly 0 and 1; a thousandth of a two-second file is two
-- milliseconds, well below anything worth writing a separate file for.
local TRIM_EPSILON = 0.001

-- Returns the pad's range, or nil when it plays its file whole.
local function trimmed_range(row)
  if not row.track or not row.has_rs5k or not row.fx or row.fx < 0 then return nil end
  local start01, stop01 = RS5K.get_range(row.track, row.fx)
  if not start01 or not stop01 then return nil end
  if stop01 <= start01 then return nil end
  if start01 <= TRIM_EPSILON and stop01 >= 1 - TRIM_EPSILON then return nil end
  return start01, stop01
end

-- Takes off a slot number this kit put on last time, so saving a kit twice does
-- not give you 010_010_Cymbal, and a sample dragged in from another kit does not
-- arrive as 010_013_Cymbal.
--
-- Only a number that could be one of ours. Save kit writes "%03d_" with a slot
-- from 1 to GRID_SLOTS, so anything outside that range was never a prefix and is
-- part of the name: 808_kick keeps its 808, 909_snare its 909, 101_bass its 101.
--
-- This is the writing half of a rule that already exists for reading.
-- create_rs5k_drum_rack_from_collection reads a leading number off a filename to
-- decide which pad a sample belongs on, and throws it away when it falls outside
-- the rack's slots -- which is why building a rack from a folder of 808 samples
-- does not try to put one on pad 808. Same test, the other way round.
local function strip_slot_prefix(name)
  local digits, rest = tostring(name or ""):match("^(%d+)_(.*)$")
  if not digits or rest == "" then return name end
  local n = tonumber(digits)
  if not n or n < 1 or n > GRID_SLOTS then return name end
  return rest
end

local function save_current_kit(app, parent, rows)
  local state = app.rs5k_manager
  if not state or not parent then return false end
  local destination = state.save_dir
  if not destination or destination == "" then
    destination = Dialogs.browse_folder("Save kit to folder", r.GetResourcePath() .. "/TrackTemplates", "template")
    if not destination or destination == "" then return false end
    state.save_dir = destination
    if app.browser then
      app.browser.manager_save_dir = destination
      save(app)
    end
  end

  Dialogs.set_last_export_folder(destination)

  local kit_name = tostring(state.rename_buffer or track_name(parent) or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if kit_name == "" then kit_name = "Untitled Kit" end
  local dest_dir, final_name = Exporter.make_folder(destination, safe_filename(kit_name))
  local saved = 0
  local results = {}
  local trimmed = 0
  local warnings = {}

  for _, row in ipairs(rows or {}) do
    if row.sample_path and row.sample_path ~= "" then
      local base = strip_slot_prefix(row.track_name ~= "" and row.track_name or file_stem(row.sample_path))
      local prefix = row.grid_slot and string.format("%03d_", row.grid_slot) or ""
      local ext = file_ext(row.sample_path)
      local filename = prefix .. safe_filename(base) .. ext

      -- A pad playing part of its file gets that part written out; everything
      -- else is copied byte for byte, as it always was.
      local out_name, trim
      local start01, stop01 = trimmed_range(row)
      if start01 and ext:lower() == ".wav" then
        -- Second return is what got written on success, and why not on failure.
        local info
        out_name, info = Exporter.copy_slice(row.sample_path, dest_dir, filename, start01, stop01)
        if out_name then
          trimmed = trimmed + 1
          trim = info
        else
          warnings[#warnings + 1] = base .. ": " .. tostring(info) .. ", copied whole"
        end
      elseif start01 then
        -- Only WAV can be trimmed here; trimming an mp3 or a flac would mean
        -- decoding and re-encoding it, which is a different job and a lossy
        -- one. Copied whole, and said out loud -- the pad will sound different
        -- in the exported kit than it does on the rack.
        warnings[#warnings + 1] = base .. " (" .. ext .. "): only WAV can be trimmed, copied whole"
      end
      if not out_name then
        out_name = Exporter.copy(row.sample_path, dest_dir, filename)
      end

      if out_name then
        saved = saved + 1
        results[#results + 1] = {
          slot = {
            midi_note = row.note or (DEFAULT_BASE_NOTE + ((row.grid_slot or 1) - 1)),
            pad = row.grid_slot or row.slot or saved,
            number = row.grid_slot or row.slot or saved,
          },
          sample = row.sample_path,
          out_name = out_name,
          trim = trim,
        }
      end
    end
  end

  local cover_path = resolve_cover_path(app, parent, rows)
  if cover_path and cover_path ~= "" then
    Exporter.copy(cover_path, dest_dir, "Cover" .. file_ext(cover_path))
  end

  if #results > 0 then
    Exporter.write_midilog(dest_dir, final_name, results)
    Exporter.write_sourcelog(dest_dir, final_name, results)
  end

  -- Said before the folder opens, or Explorer takes the focus and the warning
  -- ends up behind it. Silence on a clean save is deliberate: the folder
  -- opening is the confirmation, and a box on every save would train the habit
  -- of clicking it away.
  if #warnings > 0 and r.ShowMessageBox then
    local text = string.format("Saved %d sample%s to:\n%s\n\n",
      saved, saved == 1 and "" or "s", dest_dir)
    if trimmed > 0 then
      text = text .. string.format("%d pad%s exported as trimmed slice%s.\n\n",
        trimmed, trimmed == 1 and "" or "s", trimmed == 1 and "" or "s")
    end
    text = text .. string.format(
      "%d pad%s could not be trimmed, and play the whole file in the exported kit:\n\n%s",
      #warnings, #warnings == 1 and "" or "s", table.concat(warnings, "\n"))
    r.ShowMessageBox(text, "Save kit", 0)
  end

  if saved > 0 then
    if r.CF_ShellExecute then
      r.CF_ShellExecute(dest_dir)
    end
    return true
  end
  return false
end

stop_preview = function(state)
  if state.preview and r.CF_Preview_Stop then
    pcall(r.CF_Preview_Stop, state.preview)
  end
  if state.preview_source and r.PCM_Source_Destroy then
    pcall(r.PCM_Source_Destroy, state.preview_source)
  end
  state.preview = nil
  state.preview_source = nil
  state.preview_path = nil
  state.preview_slot = nil
end

play_preview = function(state, path, slot)
  if not path or path == "" then return false end
  if not r.CF_CreatePreview or not r.CF_Preview_Play then return false end

  stop_preview(state)

  local source = r.PCM_Source_CreateFromFile(path)
  if not source then return false end
  local preview = r.CF_CreatePreview(source)
  if not preview then
    if r.PCM_Source_Destroy then r.PCM_Source_Destroy(source) end
    return false
  end
  if r.CF_Preview_SetValue then
    r.CF_Preview_SetValue(preview, "D_VOLUME", math.max(0, math.min(2, tonumber(state.preview_volume) or 1.0)))
    r.CF_Preview_SetValue(preview, "B_LOOP", 0)
    r.CF_Preview_SetValue(preview, "D_POSITION", 0)
  end
  r.CF_Preview_Play(preview)
  state.preview = preview
  state.preview_source = source
  state.preview_path = path
  state.preview_slot = slot
  return true
end

local function load_sample_into_rs5k(track, sample_path, midi_note)
  local fx = RS5K.ensure(track, midi_note)
  if fx < 0 or not RS5K.load(track, fx, sample_path) then return false end
  if midi_note ~= nil then RS5K.set_note(track, fx, midi_note) end
  return true
end

local function create_empty_rs5k(track, midi_note)
  local fx = r.TrackFX_AddByName(track, "ReaSamplOmatic5000 (Cockos)", false, -1)
  if fx < 0 then return false end
  if midi_note ~= nil then
    local note = math.max(0, math.min(127, math.floor(tonumber(midi_note) or 0)))
    local normalized = note / 127
    r.TrackFX_SetParamNormalized(track, fx, 3, normalized)
    r.TrackFX_SetParamNormalized(track, fx, 4, normalized)
  end
  return true
end

-- An empty kit on the drum engine: a track per pad, or everything on one.
-- Returns the kit's track, or nil and a reason.
local function create_engine_rack(one_track)
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local parent, why = Rack.build_engine({ name = "Empty Kit", tracks = not one_track })
  if parent then
    local rows = collect_rows(parent)
    apply_rack_midi_input(parent, rows, 6112)
    set_rack_arm_state(parent, rows, false, 6112)
    r.SetOnlyTrackSelected(parent)
  end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  r.Undo_EndBlock("TK Kit Maker: Create empty kit", parent and -1 or 0)
  return parent, why
end

local function create_empty_rack(app, quiet, one_track)
  local state = app.browser
  if not state then return false end

  if Rack.use_engine() then
    local parent, why = create_engine_rack(one_track)
    if not parent then
      r.ShowMessageBox("The kit could not be made.\n\n" .. tostring(why), "TK Kit Maker", 0)
      return false
    end
    if app.rs5k_manager then
      app.rs5k_manager.selected_slot = nil
      stop_preview(app.rs5k_manager)
    end
    save(app)
    return true
  end

  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)

  if one_track then
    local track, why = Rack.build_container({ name = "Empty Kit" })
    if track then r.SetOnlyTrackSelected(track) end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock("TK Kit Maker: Create empty kit", -1)
    if not track then r.ShowMessageBox("The kit could not be made.\n\n" .. tostring(why), "TK Kit Maker", 0) end
    save(app)
    return track ~= nil
  end

  local insert_idx = r.CountTracks(0)
  r.InsertTrackAtIndex(insert_idx, true)
  local parent = r.GetTrack(0, insert_idx)
  if not parent then
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock("TK Kit Maker: Create empty kit rack (failed)", -1)
    return false
  end

  r.GetSetMediaTrackInfo_String(parent, "P_NAME", "Empty Kit", true)
  r.SetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH", 1)

  for i = 1, GRID_SLOTS do
    r.InsertTrackAtIndex(insert_idx + i, true)
    local child = r.GetTrack(0, insert_idx + i)
    if child then
      r.GetSetMediaTrackInfo_String(child, "P_NAME", string.format("Pad %02d", i), true)
      create_empty_rs5k(child, DEFAULT_BASE_NOTE + (i - 1))
      r.SetMediaTrackInfo_Value(child, "I_FOLDERDEPTH", i == GRID_SLOTS and -1 or 0)
    end
  end

  Rack.size_tracks(parent)
  Rack.made = parent
  local rows = collect_rows(parent)
  sync_manager_bus_routing(parent, lane_tracks_from_rows(rows), true)
  apply_rack_midi_input(parent, rows, 6112)
  set_rack_arm_state(parent, rows, false, 6112)

  r.SetOnlyTrackSelected(parent)
  if app.rs5k_manager then
    app.rs5k_manager.selected_slot = nil
    stop_preview(app.rs5k_manager)
  end

  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  r.Undo_EndBlock("TK Kit Maker: Create empty kit rack", -1)
  save(app)
  return true
end

find_rs5k_fx = function(track)
  return RS5K.find(track)
end

remove_all_rs5k_fx = function(track)
  if not track or not r.TrackFX_Delete then return 0 end
  local removed = 0
  local guard = 0
  local fx = find_rs5k_fx and find_rs5k_fx(track) or -1
  while fx and fx >= 0 and guard < 64 do
    if RS5K.remove(track) then
      removed = removed + 1
    else
      break
    end
    guard = guard + 1
    fx = find_rs5k_fx and find_rs5k_fx(track) or -1
  end
  return removed
end

local function find_note_filter_fx(track)
  if not track then return -1 end
  local function normalize_name(name)
    local lower = (name or ""):lower()
    return lower:gsub("[^a-z0-9]", "")
  end

  local function is_note_filter_name(name)
    local lower = (name or ""):lower()
    if lower:find("midi_note_filter", 1, true) then return true end
    if lower:find("midi note filter", 1, true) then return true end
    local normalized = normalize_name(lower)
    return normalized:find("midinotefilter", 1, true) ~= nil
  end

  local count = r.TrackFX_GetCount(track)
  for i = 0, count - 1 do
    local ok, name = r.TrackFX_GetFXName(track, i, "")
    if ok and is_note_filter_name(name) then
      return i
    end
  end
  return -1
end

local function get_note_filter_note(track, fx)
  if not track or fx == nil or fx < 0 or not r.TrackFX_GetParamNormalized then return nil end
  local value = r.TrackFX_GetParamNormalized(track, fx, 0)
  if value == nil then return nil end
  return math.max(0, math.min(127, math.floor((tonumber(value) or 0) * 128 + 0.5)))
end

ensure_pad_note_filter = function(track, midi_note)
  if not track then return false end
  local note = math.max(0, math.min(127, math.floor(tonumber(midi_note) or 0)))
  local fx = find_note_filter_fx(track)
  if fx < 0 then
    local candidates = {
      "JS: midi/midi_note_filter",
      "midi_note_filter",
    }
    for i = 1, #candidates do
      fx = r.TrackFX_AddByName(track, candidates[i], false, 0)
      if fx and fx >= 0 then break end
    end
    if not fx or fx < 0 then
      for i = 1, #candidates do
        fx = r.TrackFX_AddByName(track, candidates[i], false, -1000)
        if fx and fx >= 0 then break end
      end
    end
    if (not fx or fx < 0) then
      fx = find_note_filter_fx(track)
    elseif find_note_filter_fx(track) >= 0 then
      fx = find_note_filter_fx(track)
    end
  end
  if not fx or fx < 0 then return false end
  local normalized = note / 128
  r.TrackFX_SetParamNormalized(track, fx, 0, normalized)
  r.TrackFX_SetParamNormalized(track, fx, 1, normalized)
  return true
end

local function get_rs5k_note(track, fx)
  return RS5K.note(track, fx)
end

local function get_rs5k_file(track, fx)
  return RS5K.file(track, fx)
end

local rs5k_obeys_note_off = RS5K.obeys_note_off

local function set_row_rs5k_obey_note_off(row, enabled)
  if not row or not row.track or row.fx == nil or row.fx < 0 then return false end
  return RS5K.set_obey_note_off(row.track, row.fx, enabled)
end

pad_release_note_off_enabled = function(row)
  if row and row.track and row.fx and row.fx >= 0 then
    return rs5k_obeys_note_off(row.track, row.fx)
  end
  return true
end

local function clamp_byte(v)
  return math.max(0, math.min(255, math.floor((tonumber(v) or 0) + 0.5)))
end

local function rgba_to_rgb_components(rgba)
  local c = math.floor(tonumber(rgba) or 0)
  local rr = (c >> 24) & 0xFF
  local gg = (c >> 16) & 0xFF
  local bb = (c >> 8) & 0xFF
  return rr, gg, bb
end

local function rgb_to_rgba(rr, gg, bb)
  return ((clamp_byte(rr) & 0xFF) << 24) | ((clamp_byte(gg) & 0xFF) << 16) | ((clamp_byte(bb) & 0xFF) << 8) | 0xFF
end

local function blend_rgba(rgba_a, rgba_b, t)
  local a_r, a_g, a_b = rgba_to_rgb_components(rgba_a)
  local b_r, b_g, b_b = rgba_to_rgb_components(rgba_b)
  local k = math.max(0, math.min(1, tonumber(t) or 0))
  local rr = a_r + ((b_r - a_r) * k)
  local gg = a_g + ((b_g - a_g) * k)
  local bb = a_b + ((b_b - a_b) * k)
  return rgb_to_rgba(rr, gg, bb)
end

local function apply_track_color(track, rgba)
  if not track or not r.ColorToNative then return false end
  local rr, gg, bb = rgba_to_rgb_components(rgba)
  local native = (r.ColorToNative(rr, gg, bb) or 0) | 0x1000000
  r.SetMediaTrackInfo_Value(track, "I_CUSTOMCOLOR", native)
  return true
end

local function apply_rack_colors(parent, rows, base_color, gradient)
  if not parent then return 0 end
  local opaque_base = ((math.floor(tonumber(base_color) or 0) >> 8) << 8) | 0xFF
  local changed = 0
  if apply_track_color(parent, opaque_base) then
    changed = changed + 1
  end
  local count = #rows
  for i, row in ipairs(rows or {}) do
    if row and row.track and not row.container then
      local child_color = opaque_base
      if gradient and count > 1 then
        local t = (i - 1) / (count - 1)
        local eased_t = t ^ 0.70
        local whiten = 0.22 + (0.66 * eased_t)
        child_color = blend_rgba(opaque_base, 0xFFFFFFFF, whiten)
      elseif gradient then
        child_color = blend_rgba(opaque_base, 0xFFFFFFFF, 0.30)
      end
      if apply_track_color(row.track, child_color) then
        changed = changed + 1
      end
    end
  end
  return changed
end

local function get_track_index0(track)
  return math.floor((r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 1) - 1)
end

local function each_child_track(parent, fn)
  if not parent then return end
  local parent_depth = r.GetTrackDepth(parent)
  local parent_idx = get_track_index0(parent)
  local track_count = r.CountTracks(0)
  local child_pos = 0
  for i = parent_idx + 1, track_count - 1 do
    local tr = r.GetTrack(0, i)
    if r.GetTrackDepth(tr) <= parent_depth then
      break
    end
    local is_bus = false
    if r.GetSetMediaTrackInfo_String then
      local ok, v = r.GetSetMediaTrackInfo_String(tr, "P_EXT:TK_KIT_MAKER_SEQ_BUS", "", false)
      is_bus = ok and v ~= nil and v ~= ""
    end
    if not is_bus then
      child_pos = child_pos + 1
      fn(tr, i, child_pos)
    end
  end
end

get_selected_rack_parent_track = function()
  return Rack.selected_host()
end

collect_rows = function(parent)
  local rows = {}

  -- A container rack has no child tracks: its pads are FX inside one container
  -- on the rack track itself. The rows come out in the same shape, so
  -- everything downstream that reads row.track and row.fx is untouched.
  local desc = Rack.of(parent)
  if desc and desc.style == "container" then
    local order = Rack.pad_order(desc.track)
    local names = Rack.pad_names(desc.track, desc.container)
    local lanes = Lane.container_rack(desc.track, desc.guid, order,
      Lane.container_count(desc.track, desc.container))
    for i = 1, #lanes do
      local fx = Lane.fx(lanes, i)
      local note = fx >= 0 and get_rs5k_note(desc.track, fx) or nil
      local slot = note and note >= DEFAULT_BASE_NOTE and ((note - DEFAULT_BASE_NOTE) + 1) or nil
      rows[#rows + 1] = {
        track = desc.track,
        fx = fx,
        -- A container pad is told apart by its own note range, so there is no
        -- note filter in front of it and nothing to read one from.
        note_filter_fx = -1,
        note = note,
        slot = slot,
        child_pos = i,
        track_idx = i,
        -- The pad's own name, not the track's -- all sixteen share one track.
        track_name = (names[i] and names[i] ~= "") and names[i]
          or (fx >= 0 and file_stem(get_rs5k_file(desc.track, fx) or "") or "")
          or "",
        sample_path = fx >= 0 and get_rs5k_file(desc.track, fx) or nil,
        has_rs5k = fx >= 0,
        pad_guid = order[i],
        container = true,
      }
    end
    return rows
  end

  each_child_track(parent, function(tr, track_idx, child_pos)
    local fx = find_rs5k_fx(tr)
    local note_filter_fx = find_note_filter_fx(tr)
    local filter_note = note_filter_fx >= 0 and get_note_filter_note(tr, note_filter_fx) or nil
    local note = fx >= 0 and get_rs5k_note(tr, fx) or filter_note
    local slot = note and note >= DEFAULT_BASE_NOTE and ((note - DEFAULT_BASE_NOTE) + 1) or nil
    rows[#rows + 1] = {
      track = tr,
      fx = fx,
      note_filter_fx = note_filter_fx,
      note = note,
      slot = slot,
      child_pos = child_pos,
      track_idx = track_idx,
      track_name = track_name(tr),
      sample_path = fx >= 0 and get_rs5k_file(tr, fx) or nil,
      has_rs5k = fx >= 0,
    }
  end)
  table.sort(rows, function(a, b)
    local as = a.slot or 9999
    local bs = b.slot or 9999
    if as == bs then
      return a.track_name:lower() < b.track_name:lower()
    end
    return as < bs
  end)
  return rows
end

local function detect_grid_base_note(rows)
  local min_note = nil
  for _, row in ipairs(rows) do
    if row.note then
      if not min_note or row.note < min_note then
        min_note = row.note
      end
    end
  end
  return min_note or DEFAULT_BASE_NOTE
end

local function rows_by_slot(rows, base_note)
  local map = {}
  local extras = {}
  for i, row in ipairs(rows) do
    local slot = nil
    if row.note then
      slot = (row.note - base_note) + 1
    end
    local fallback_slot = math.floor(tonumber(row.child_pos) or i)
    if (not slot or slot < 1 or slot > GRID_SLOTS) and fallback_slot >= 1 and fallback_slot <= GRID_SLOTS then
      slot = fallback_slot
    end
    row.grid_slot = slot
    if not row.slot and slot and slot >= 1 and slot <= GRID_SLOTS then
      row.slot = slot
    end
    if slot and slot >= 1 and slot <= GRID_SLOTS and not map[slot] then
      map[slot] = row
    else
      extras[#extras + 1] = row
    end
  end
  return map, extras
end

local function sync_rack_note_filters(rows)
  for i = 1, #(rows or {}) do
    local row = rows[i]
    -- Never for a container rack: that track is the rack, and this strips
    -- every RS5K off the track it is given. A pad there is a plugin inside a
    -- container, told apart by its own note range, so there is no note filter
    -- to put in front of it and nothing here that applies.
    if row and row.track and row.note and not row.container
        and track_has_non_rs5k_instrument(row.track) then
      apply_synth_pad_setup(row.track, row.note)
    end
  end
  return rows
end

-- A container rack has no bus and wants none: its pads are FX on the rack track
-- itself, so the engine sits on that track above the container and its MIDI
-- reaches them down the chain. There is nothing to route to.
--
-- Guarded here rather than at the call sites because this runs every frame the
-- Kit Manager is open, with create_if_missing set. On a container rack that was
-- building a bus track, sixteen sends to one track, and -- because creating a
-- bus makes its parent a folder -- quietly turning the rack track into a folder
-- as well. The sequencer then had two engines to arbitrate between and reported
-- itself as not running.
sync_manager_bus_routing = function(parent, lane_tracks, create_if_missing)
  if not parent then return nil, 0 end
  local desc = Rack.of(parent)
  if desc and desc.style == "container" then return nil, 0 end
  local bus = SeqBus.find_bus(parent)
  if not bus and create_if_missing == true then
    bus = SeqBus.create_bus(parent)
  end
  if not bus then return nil, 0 end
  local sends = SeqBus.ensure_bus_sends(bus, lane_tracks or {})
  return bus, sends
end

-- Puts a sample on a pad and names it.
--
-- A pad on a child track has its own sampler to search for and its own track
-- name to write. A pad inside a container has neither: sixteen share one track,
-- so the row has to say which sampler, and the name goes in the pad blob.
-- Three callers needed this and two of them were doing the track version to a
-- container rack -- loading into whichever sampler came first and renaming the
-- whole rack.
local function load_sample_into_row(row, sample_path, note)
  if not row or not row.track or not sample_path or sample_path == "" then return false end

  if row.container then
    if not row.fx or row.fx < 0 or not RS5K.load(row.track, row.fx, sample_path) then return false end
    if note ~= nil then RS5K.set_note(row.track, row.fx, note) end
    if row.pad_guid then
      Drum.along(function() Pads.suggest(row.track, row.pad_guid, file_stem(sample_path)) end)
    end
    return true
  end

  if not load_sample_into_rs5k(row.track, sample_path, note) then return false end
  r.GetSetMediaTrackInfo_String(row.track, "P_NAME", file_leaf(sample_path), true)
  return true
end

local function rack_prefix_map(app)
  app.browser.relink_prefixes = app.browser.relink_prefixes or {}
  return app.browser.relink_prefixes
end

-- Where the pad this item belongs to is NOW.
--
-- A relink item outlives the frame that made it: the modal stays open while the
-- user browses for a folder, and a stored fx index is only true of the chain it
-- was worked out in. Inside a container that is an address rather than a handle,
-- so it is re-derived from the pad's own GUID here. Nothing else in this feature
-- keeps one either.
local function relink_live_fx(it)
  if not it or not it.track then return -1 end
  if Drum.is(it.fx) then return it.fx end
  if not it.pad_guid or it.pad_guid == "" then return it.fx or -1 end

  local desc = Rack.of(it.track)
  if not desc or desc.style ~= "container" then return it.fx or -1 end
  local count = Lane.container_count(desc.track, desc.container)
  local lanes = Lane.container_rack(desc.track, desc.guid, Rack.pad_order(desc.track), count)
  for i = 1, count do
    local fx = Lane.fx(lanes, i)
    if fx >= 0 and r.TrackFX_GetFXGUID
        and r.TrackFX_GetFXGUID(desc.track, fx) == it.pad_guid then
      return fx
    end
  end
  return -1
end

local function relink_set_file(track, fx, new_path)
  return RS5K.load(track, fx, new_path)
end

local function relink_resolved_count(rl)
  local n = 0
  for _, it in ipairs(rl.items) do
    if it.resolved then n = n + 1 end
  end
  return n
end

-- Collects rack pads whose RS5K sample file no longer exists on disk.
-- When auto_apply is set, remembered prefix remaps are applied silently first,
-- so only genuinely lost samples end up in the returned list.
local function scan_rack_missing(app, parent, auto_apply)
  local items = {}
  local auto_fixed = 0
  if not parent then return items, auto_fixed end
  local rows = collect_rows(parent)
  local prefix_map = rack_prefix_map(app)
  r.PreventUIRefresh(1)
  for _, row in ipairs(rows) do
    local path = row.sample_path
    if row.has_rs5k and row.fx and row.fx >= 0 and path and path ~= "" and not Relink.file_exists(path) then
      local remapped = auto_apply and Relink.apply_prefix_map(path, prefix_map) or nil
      if remapped and relink_set_file(row.track, row.fx, remapped) then
        auto_fixed = auto_fixed + 1
      else
        items[#items + 1] = {
          track = row.track,
          fx = row.fx,
          pad_guid = row.pad_guid,
          note = row.note,
          old_path = path,
          basename = Relink.basename(path),
          new_path = nil,
          resolved = false,
        }
      end
    end
  end
  r.PreventUIRefresh(-1)
  if auto_fixed > 0 then
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
  end
  return items, auto_fixed
end

local function relink_try_folder(app, folder)
  local rl = app.rs5k_manager.relink
  local prefix_map = rack_prefix_map(app)
  local found = 0
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  for _, it in ipairs(rl.items) do
    if not it.resolved then
      local hit = Relink.search_recursive(folder, it.basename, 6000)
      if hit and relink_set_file(it.track, relink_live_fx(it), hit) then
        it.resolved = true
        it.new_path = hit
        found = found + 1
        local pair = Relink.derive_prefix_pair(it.old_path, hit)
        if pair then Relink.remember_prefix(prefix_map, pair.old, pair.new) end
      end
    end
  end
  for _, it in ipairs(rl.items) do
    if not it.resolved then
      local remapped = Relink.apply_prefix_map(it.old_path, prefix_map)
      if remapped and relink_set_file(it.track, relink_live_fx(it), remapped) then
        it.resolved = true
        it.new_path = remapped
        found = found + 1
      end
    end
  end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  if found > 0 then
    Drum.end_block("TK Kit Maker: Relink samples")
    save(app)
  else
    r.Undo_EndBlock("TK Kit Maker: Relink samples (none found)", -1)
  end
  rl.last_search_dir = folder
  rl.status = string.format("%d of %d relinked", relink_resolved_count(rl), #rl.items)
end

local function relink_item_browse(app, it)
  local rl = app.rs5k_manager.relink
  local start = rl.last_search_dir or Relink.dirname(it.old_path)
  local pick = Dialogs.browse_file("Locate " .. it.basename, start, "", "source")
  if pick and Relink.file_exists(pick) then
    if relink_set_file(it.track, relink_live_fx(it), pick) then
      it.resolved = true
      it.new_path = pick
      rl.last_search_dir = Relink.dirname(pick)
      local pair = Relink.derive_prefix_pair(it.old_path, pick)
      if pair then Relink.remember_prefix(rack_prefix_map(app), pair.old, pair.new) end
      save(app)
      r.TrackList_AdjustWindows(false)
      r.UpdateArrange()
      rl.status = string.format("%d of %d relinked", relink_resolved_count(rl), #rl.items)
    end
  end
end

local function draw_relink_modal(app)
  local ctx = app.ctx
  local rl = app.rs5k_manager.relink
  if rl.request_open then
    rl.request_open = false
    r.ImGui_OpenPopup(ctx, "Missing samples##kit_manager_relink")
  end
  if r.ImGui_SetNextWindowSize then
    r.ImGui_SetNextWindowSize(ctx, 560, 420, r.ImGui_Cond_FirstUseEver())
  end
  local visible, keep = r.ImGui_BeginPopupModal(ctx, "Missing samples##kit_manager_relink", true, r.ImGui_WindowFlags_AlwaysAutoResize())
  if not visible then return end

  local total = #rl.items
  local resolved = relink_resolved_count(rl)
  if total == 0 then
    r.ImGui_TextColored(ctx, Theme.colors.accent, "No missing samples")
    Theme.label(ctx, rl.status or "All pads in this kit point to existing files.")
    r.ImGui_Dummy(ctx, 1, 4)
    if r.ImGui_Button(ctx, "Close##relink_close_empty", 100, 0) then
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
    if keep == false then
      r.ImGui_CloseCurrentPopup(ctx)
    end
    return
  end
  r.ImGui_TextColored(ctx, Theme.colors.accent, string.format("%d sample(s) could not be found on disk", total))
  Theme.label(ctx, "Pick the folder where the samples now live, or locate them one by one. Remembered locations relink future racks automatically.")
  r.ImGui_Dummy(ctx, 1, 4)

  if r.ImGui_Button(ctx, "Locate folder\226\128\166##relink_folder", 150, 0) then
    local start = rl.last_search_dir or (total > 0 and Relink.dirname(rl.items[1].old_path)) or ""
    local folder = Dialogs.browse_folder("Search folder for missing samples", start, "source")
    if folder then relink_try_folder(app, folder) end
  end
  r.ImGui_SameLine(ctx, 0, 8)
  if r.ImGui_Button(ctx, "Re-scan##relink_rescan", 100, 0) then
    local parent = app.kit and app.kit.track or get_selected_rack_parent_track()
    if parent then
      local items = scan_rack_missing(app, parent, true)
      rl.items = items
      rl.status = (#items == 0) and "All samples resolved" or nil
    end
  end
  if rl.status then
    r.ImGui_SameLine(ctx, 0, 10)
    Theme.label(ctx, rl.status)
  end

  r.ImGui_Dummy(ctx, 1, 4)
  local child_h = math.min(330, 30 + total * 104)
  if r.ImGui_BeginChild(ctx, "##relink_list", 0, child_h, 1) then
    for i, it in ipairs(rl.items) do
      r.ImGui_PushID(ctx, "relink_item_" .. tostring(i))
      if it.resolved then
        r.ImGui_TextColored(ctx, 0x66DD88FF, "OK  " .. it.basename)
      else
        r.ImGui_TextColored(ctx, 0xFF8866FF, "??  " .. it.basename)
      end
      Theme.label(ctx, it.resolved and (it.new_path or "") or it.old_path)
      if not it.resolved then
        if r.ImGui_Button(ctx, "Locate\226\128\166##relink_one", 90, 0) then
          relink_item_browse(app, it)
        end
      end
      r.ImGui_Dummy(ctx, 1, 4)
      r.ImGui_PopID(ctx)
    end
    r.ImGui_EndChild(ctx)
  end

  r.ImGui_Dummy(ctx, 1, 2)
  if r.ImGui_Button(ctx, "Close##relink_close", 100, 0) then
    r.ImGui_CloseCurrentPopup(ctx)
  end
  if resolved >= total and total > 0 then
    r.ImGui_SameLine(ctx, 0, 8)
    Theme.label(ctx, "All samples relinked - you can close this dialog.")
  end

  r.ImGui_EndPopup(ctx)
  if keep == false then
    r.ImGui_CloseCurrentPopup(ctx)
  end
end

function M.init(app)
  app.rs5k_manager = {
    selected_slot = nil,
    preview = nil,
    preview_source = nil,
    preview_path = nil,
    preview_slot = nil,
    midi_last_retval = nil,
    preview_volume = 1.0,
    cover_cache = {},
    cover_fallback_by_track = {},
    rename_buffer = "",
    rename_seed = "",
    rename_track_guid = nil,
    rename_popup_open = false,
    save_dir = app.browser and app.browser.manager_save_dir or nil,
    relink = {
      items = {},
      open = false,
      request_open = false,
      scanned_guid = nil,
      status = nil,
      last_search_dir = nil,
    },
  }
end


-- What the Machine page shares with this window. Both show the same kit, and a
-- second copy of "which sampler is pad 7" is how two windows end up disagreeing
-- about it.
M.model = {
  accept_dropped_sample_path = accept_dropped_sample_path,
  is_audio_file_path = is_audio_file_path,
  apply_rack_colors = apply_rack_colors,
  apply_rack_midi_input = apply_rack_midi_input,
  audition = audition_selected_sample,
  collect_rows = collect_rows,
  create_empty_rack = create_empty_rack,
  detect_grid_base_note = detect_grid_base_note,
  draw_relink_modal = draw_relink_modal,
  draw_rename_popup = draw_rename_popup,
  flash_from_items = flash_pads_from_playing_items,
  flash_from_midi = flash_pads_from_recent_midi,
  global_mouse_pos = global_mouse_pos,
  lane_tracks_from_rows = lane_tracks_from_rows,
  load_sample_into_row = load_sample_into_row,
  midi_input_options = midi_input_options,
  open_rename_popup = open_rename_popup,
  open_row_rs5k = open_row_rs5k,
  point_in_rect = point_in_rect,
  rack_all_armed = rack_all_armed,
  rows_by_slot = rows_by_slot,
  save_current_kit = save_current_kit,
  scan_rack_missing = scan_rack_missing,
  set_rack_arm_state = set_rack_arm_state,
  set_row_note_off = set_row_rs5k_obey_note_off,
  row_note_off = rs5k_obeys_note_off,
  stop_audition = stop_track_audition,
  strip_slot_prefix = strip_slot_prefix,
  sync_bus = sync_manager_bus_routing,
  sync_note_filters = sync_rack_note_filters,
  sync_rename_state = sync_rename_state,
  track_midi_input_value = track_midi_input_value,
}

return M
