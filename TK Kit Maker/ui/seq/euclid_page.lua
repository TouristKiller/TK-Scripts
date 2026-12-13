-- The Euclid page.

local r = reaper
local Theme = require("core.theme")
local Naming = require("core.naming")
local Lane = require("core.lane")
local Drum = require("core.drum")
local RS5K = require("core.rs5k")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local GRV = require("core.seq.grooves")
local LaneOptions = require("core.seq.lane_options")
local Tracks = require("core.seq.tracks")
local Params = require("core.seq.rs5k_params")
local Patterns = require("core.seq.patterns")
local Player = require("core.seq.player")
local Transport = require("core.seq.transport")
local Output = require("core.seq.output")
local Export = require("core.seq.export")
local Euclid = require("core.seq.euclid")
local GrooveMenu = require("ui.seq.groove_menu")
local Widgets = require("ui.seq.widgets")
local OutputBar = require("ui.seq.output_bar")
local Kit = require("ui.machine.kit")

local M = {}

local BASE_NOTE = Const.BASE_NOTE
local ECHO_MAX_COUNT = Const.ECHO_MAX_COUNT
local GRID_SLOTS = Const.GRID_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local blend_rgb = Util.blend_rgb
local clamp = Util.clamp
local db_to_linear = Util.db_to_linear
local linear_to_db = Util.linear_to_db
local track_guid = Util.track_guid
local ECHO_MODE_ITEMS = LaneOptions.ECHO_MODE_ITEMS
local ECHO_RATE_ITEMS = LaneOptions.ECHO_RATE_ITEMS
local ECHO_STEP_ITEMS = LaneOptions.ECHO_STEP_ITEMS
local euclid_pitch_rand_range = LaneOptions.euclid_pitch_rand_range
local lane_direction_label = LaneOptions.lane_direction_label
local lane_echo_mode_label = LaneOptions.lane_echo_mode_label
local lane_echo_rate_label = LaneOptions.lane_echo_rate_label
local next_lane_direction = LaneOptions.next_lane_direction
local normalize_lane_echo_count = LaneOptions.normalize_lane_echo_count
local normalize_lane_echo_mode = LaneOptions.normalize_lane_echo_mode
local normalize_lane_echo_rate = LaneOptions.normalize_lane_echo_rate
local normalize_lane_echo_step = LaneOptions.normalize_lane_echo_step
local sequence_export_repeat_count = LaneOptions.sequence_export_repeat_count
local build_lane_auto_names = Tracks.build_lane_auto_names
local collect_lane_tracks = Tracks.collect_lane_tracks
local lane_index_for_track = Tracks.lane_index_for_track
local rs5k_obeys_note_off = Params.rs5k_obeys_note_off
local set_rs5k_obey_note_off = Params.set_rs5k_obey_note_off
local normalize_pattern_name = Patterns.normalize_pattern_name
local process_preview_note_offs = Player.process_preview_note_offs
local refresh_playback_params = Player.refresh_playback_params
local restart_playback_synced = Player.restart_playback_synced
local start_playback = Player.start_playback
local stop_notes = Player.stop_notes
local stop_playback = Player.stop_playback
local export_sequence_to_midi = Export.export_sequence_to_midi
local EUCLID_SPEEDS = Euclid.EUCLID_SPEEDS
local euclid_build_seq = Euclid.euclid_build_seq
local euclid_default_seed = Euclid.euclid_default_seed
local euclid_empty_lane = Euclid.euclid_empty_lane
local euclid_init_lane_params = Euclid.euclid_init_lane_params
local euclid_load_library = Euclid.euclid_load_library
local euclid_new = Euclid.euclid_new
local euclid_normalize_entry = Euclid.euclid_normalize_entry
local euclid_normalize_library = Euclid.euclid_normalize_library
local euclid_pattern = Euclid.euclid_pattern
local euclid_pattern_snapshot = Euclid.euclid_pattern_snapshot
local euclid_sanitize = Euclid.euclid_sanitize
local euclid_save = Euclid.euclid_save
local euclid_save_library = Euclid.euclid_save_library
local euclid_speed_index = Euclid.euclid_speed_index
local euclid_knob = Widgets.euclid_knob
local euclid_ring_radius = Widgets.euclid_ring_radius
-- The colour a lane has on its pad and in the steps.
local pads_now
local function lane_color(lane)
  local pad = pads_now and pads_now[lane]
  return pad and Theme.colors.family[pad.family] or Theme.colors.accent
end
local lane_direction_button = Widgets.lane_direction_button
local lane_toggle_button = Widgets.lane_toggle_button
local pitch_rand_draw_options = Widgets.pitch_rand_draw_options
local solo_map_has_active_lane = Widgets.solo_map_has_active_lane
local sync_manager_slot_from_lane = Widgets.sync_manager_slot_from_lane
local toggle_lane_solo = Widgets.toggle_lane_solo
local transport_icon_button = Widgets.transport_icon_button
local transport_text_button = Widgets.transport_text_button

-- What draw_euclid defines while it draws. Kept on a table: the function sits
-- close to the Lua limit of 200 locals.
local parts = {}

local function draw_euclid(app)
  local ctx = app.ctx
  local state = app.sequencer
  process_preview_note_offs(state)
  local parent = Kit.host(app)
  if not parent then
    if state.playing then stop_playback(state, nil) end
    r.ImGui_TextColored(ctx, Theme.colors.warning, "Select a kit folder track to use the sequencer.")
    return
  end

  local guid = track_guid(parent)
  local edata = Transport.open_euclid(state, parent, guid)
  if state.euclid_library == nil then
    state.euclid_library = euclid_load_library()
  end
  state.euclid_library = euclid_normalize_library(state.euclid_library)
  local patterns = state.euclid_library
  local selected_pattern_index = math.floor(tonumber(edata.selected_preset) or 0)
  if #patterns == 0 then
    selected_pattern_index = 0
  else
    selected_pattern_index = clamp(selected_pattern_index, 0, #patterns)
  end
  edata.selected_preset = selected_pattern_index
  if state.euclid_pattern_name_target ~= selected_pattern_index then
    local selected_name = selected_pattern_index > 0 and normalize_pattern_name(patterns[selected_pattern_index] and patterns[selected_pattern_index].name, selected_pattern_index) or ""
    state.euclid_pattern_name_edit = selected_name
    state.euclid_pattern_name_target = selected_pattern_index
  end

  local lane_tracks = collect_lane_tracks(parent)
  -- The lane you are on is the pad you are on.
  local selected_lane = Kit.selected(app)
  local kit = Kit.open(app)
  pads_now = kit and kit.pads
  edata.selected_lane = selected_lane
  local output_config = OutputBar.draw_output_controls(ctx, state, parent, guid, selected_lane)
  lane_tracks = Output.output_lanes(parent, output_config, lane_tracks)
  local selected_track = r.GetSelectedTrack(0, 0)
  local sel_lane_track = lane_index_for_track(lane_tracks, selected_track)
  local hinted = state.hinted_lane
  state.hinted_lane = sel_lane_track
  if sel_lane_track and sel_lane_track ~= hinted and sel_lane_track ~= selected_lane then
    selected_lane = sel_lane_track
    edata.selected_lane = selected_lane
    sync_manager_slot_from_lane(app, selected_lane)
  end
  state.euclid_solo_by_guid = state.euclid_solo_by_guid or {}
  local connect_lines = edata.connect_lines == true
  local solo_map = state.euclid_solo_by_guid[guid] or {}
  state.euclid_solo_by_guid[guid] = solo_map
  local any_solo = solo_map_has_active_lane(solo_map)
  state.lane_auto_names_by_guid = state.lane_auto_names_by_guid or {}
  local lane_auto_names = state.lane_auto_names_by_guid[guid]
  if type(lane_auto_names) ~= "table" then
    lane_auto_names = {}
    state.lane_auto_names_by_guid[guid] = lane_auto_names
  end
  local lane_auto_mode = true
  edata.lane_auto_name_enabled = true
  lane_auto_names = build_lane_auto_names(lane_tracks)
  state.lane_auto_names_by_guid[guid] = lane_auto_names

  local total_steps = STEPS_PER_BAR
  local host_enabled = edata.host_transport == true
  local repeat_enabled = edata.repeat_enabled ~= false

  local seq = Transport.run_euclid(state, parent, guid, edata, solo_map, any_solo, total_steps, lane_tracks)

  local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
  local preset_combo_w = 100
  local preset_w = 60
  local preset_gap = 4
  local preset_controls_w = preset_combo_w + (preset_w * 4) + (preset_gap * 4)
  local transport_h = 44
  local main_h = math.max(160, avail_h - transport_h - 12)
  local main_flags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()

  -- Stacked in a low window the buttons end up below the edge; then it scrolls.
  local page_flags = state.euclid_overflow and 0 or main_flags
  if r.ImGui_BeginChild(ctx, "##tk_euclid_main", 0, main_h, 1, page_flags) then
    local main_x = r.ImGui_GetCursorPosX(ctx)
    local main_y = r.ImGui_GetCursorPosY(ctx)

    local inner_w = select(1, r.ImGui_GetContentRegionAvail(ctx)) or 0
    local knob_size = 42
    local knob_gap = 6
    local knob_count = 7
    local knob_rows = 3
    local knob_row_h = knob_size + 14
    local knob_row_gap = 3
    local knobs_total_w = (knob_size * knob_count) + (knob_gap * (knob_count - 1))
    local frame_pad = 8
    local clear_h = 22
    local right_w = knobs_total_w + (frame_pad * 2)
    local lane_gap = 4
    local lane_panel_w = knobs_total_w
    local lane_cols = 8
    local lane_rows = 2
    local lane_cell_size = (lane_panel_w - (lane_gap * (lane_cols - 1))) / lane_cols
    local lane_grid_content_h = (lane_cell_size * lane_rows) + (lane_gap * (lane_rows - 1))
    -- The pads beside this page choose the lane. Only when the window is too
    -- narrow for them does the page need buttons of its own.
    local show_lane_grid = app.pads_in_view ~= true
    local lane_panel_h = show_lane_grid and lane_grid_content_h + 34 or 6
    local right_h = frame_pad + (knob_row_h * knob_rows) + (knob_row_gap * (knob_rows - 1)) + 8 + 1 + 8 + lane_panel_h + 8 + clear_h + frame_pad + 54
    local ring_gap = 12
    local ring_bottom_padding = 24
    local stack_gap = 8
    local stack_layout = inner_w < (right_w + ring_gap + 160)
    local right_bottom_safe_pad = 0
    local right_h_draw = right_h
    local ring_h_limit = stack_layout and (main_h - right_h - stack_gap - right_bottom_safe_pad) or (main_h - ring_bottom_padding)
    local ring_w_limit = stack_layout and (inner_w - (frame_pad * 2)) or (inner_w - right_w - ring_gap)
    local ring_fit = math.min(ring_h_limit, ring_w_limit)
    local ring_size = stack_layout and clamp(ring_fit, 120, 2000) or math.max(160, ring_fit)
    state.euclid_overflow = stack_layout and ring_size + stack_gap + right_h > main_h
    local ring_x = stack_layout and (main_x + math.max(0, (inner_w - ring_size) * 0.5)) or main_x
    local right_x = stack_layout and (main_x + math.max(0, (inner_w - right_w) * 0.5)) or (main_x + math.max(0, inner_w - right_w))

    r.ImGui_SetCursorPosX(ctx, ring_x)
    r.ImGui_SetCursorPosY(ctx, main_y)

    local rx, ry = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "##tk_euclid_ring", ring_size, ring_size)
    local ring_clicked = r.ImGui_IsItemClicked(ctx, 0)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local cx, cy = rx + ring_size * 0.5, ry + ring_size * 0.5
    local outer = ring_size * 0.5 - 6
    local inner = outer * 0.16
    local is_light_theme = Theme.colors.light == true
    local ring_border_col = is_light_theme and blend_rgb(Theme.colors.border, 0x000000FF, 0.48) or blend_rgb(Theme.colors.border, 0xFFFFFFFF, 0.20)
    local dot_outline_col = is_light_theme and blend_rgb(Theme.colors.border, 0x000000FF, 0.55) or nil
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, outer + 4, blend_rgb(Theme.colors.frame_bg, 0x000000FF, 0.25), 48)
    r.ImGui_DrawList_AddCircle(dl, cx, cy, outer + 4, ring_border_col, 64, 1.5)

    if ring_clicked then
      local mx, my = r.ImGui_GetMousePos(ctx)
      local dx, dy = mx - cx, my - cy
      local dist = math.sqrt(dx * dx + dy * dy)
      local best, bestd = nil, 1e9
      for lane = 1, GRID_SLOTS do
        local d = math.abs(dist - euclid_ring_radius(lane, outer, inner))
        if d < bestd then bestd = d; best = lane end
      end
      local ring_step = (outer - inner) / math.max(1, (GRID_SLOTS - 1))
      if best and bestd <= ring_step * 0.6 then
        selected_lane = best
        edata.selected_lane = best
        sync_manager_slot_from_lane(app, best)
        if lane_tracks[best] then r.SetOnlyTrackSelected(lane_tracks[best]) end
        euclid_save(parent, edata)
      end
    end

    for lane = 1, GRID_SLOTS do
      local L = edata.lanes[lane]
      local steps = clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)
      local pulses = clamp(math.floor(tonumber(L.pulses) or 0), 0, steps)
      local pat = euclid_pattern(steps, pulses, L.rotation)
      local rr = euclid_ring_radius(lane, outer, inner)
      local is_sel = lane == selected_lane
      local lane_col = lane_color(lane)
      local play_step = (state.playing and state.lane_play_steps) and state.lane_play_steps[lane] or nil
      if is_sel then
        r.ImGui_DrawList_AddCircle(dl, cx, cy, rr, blend_rgb(lane_col, 0xFFFFFFFF, 0.15), 64, 1.5)
      end
      if connect_lines then
        local points = {}
        for i = 1, steps do
          if pat[i] == 1 then
            local ang = -math.pi * 0.5 + (i - 1) / steps * math.pi * 2
            local px = cx + math.cos(ang) * rr
            local py = cy + math.sin(ang) * rr
            points[#points + 1] = { px, py }
          end
        end
        if #points >= 2 then
          local line_col = is_sel and blend_rgb(lane_col, 0xFFFFFFFF, 0.35) or blend_rgb(lane_col, Theme.colors.frame_bg, 0.35)
          local line_th = is_sel and 1.6 or 1.1
          for p = 1, #points - 1 do
            local a = points[p]
            local b = points[p + 1]
            r.ImGui_DrawList_AddLine(dl, a[1], a[2], b[1], b[2], line_col, line_th)
          end
          if #points >= 3 then
            local a = points[#points]
            local b = points[1]
            r.ImGui_DrawList_AddLine(dl, a[1], a[2], b[1], b[2], line_col, line_th)
          end
        end
      end
      for i = 1, steps do
        local ang = -math.pi * 0.5 + (i - 1) / steps * math.pi * 2
        local px = cx + math.cos(ang) * rr
        local py = cy + math.sin(ang) * rr
        local on = pat[i] == 1
        local active = play_step == i
        local dot_col, dot_r
        if on then
          dot_col = is_sel and blend_rgb(lane_col, 0xFFFFFFFF, 0.10) or blend_rgb(Theme.colors.frame_bg, lane_col, 0.70)
          dot_r = is_sel and 4.5 or 3.2
        else
          dot_col = is_sel and blend_rgb(Theme.colors.border, lane_col, 0.30) or blend_rgb(Theme.colors.frame_bg, 0xFFFFFFFF, 0.06)
          dot_r = is_sel and 2.2 or 1.5
        end
        if active and on then
          r.ImGui_DrawList_AddCircleFilled(dl, px, py, dot_r + 2.5, blend_rgb(lane_col, 0xFFFFFFFF, 0.50), 16)
          dot_col = 0xFFFFFFFF
        end
        r.ImGui_DrawList_AddCircleFilled(dl, px, py, dot_r, dot_col, 16)
        if dot_outline_col then
          r.ImGui_DrawList_AddCircle(dl, px, py, dot_r + 0.15, dot_outline_col, 16, 1.0)
        end
      end
    end
    if state.playing and state.lane_play_steps then
      local L = edata.lanes[selected_lane]
      local steps = clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)
      local ps = state.lane_play_steps[selected_lane]
      if ps then
        local ang = -math.pi * 0.5 + (ps - 1) / steps * math.pi * 2
        local rr = euclid_ring_radius(selected_lane, outer, inner)
        r.ImGui_DrawList_AddLine(dl, cx, cy, cx + math.cos(ang) * rr, cy + math.sin(ang) * rr, blend_rgb(Theme.colors.accent, 0xFFFFFFFF, 0.20), 1.5)
      end
    end

    local right_y
    if stack_layout then
      right_y = main_y + ring_size + stack_gap
    else
      right_y = main_y
    end

    r.ImGui_SetCursorPosX(ctx, right_x)
    r.ImGui_SetCursorPosY(ctx, right_y)
    if r.ImGui_BeginChild(ctx, "##tk_euclid_right", right_w, right_h_draw, 1, main_flags) then
      local L = edata.lanes[selected_lane]
      local steps = clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)
      local pulses = clamp(math.floor(tonumber(L.pulses) or 0), 0, steps)
      local rotation = clamp(math.floor(tonumber(L.rotation) or 0), 0, math.max(0, steps - 1))
      local substeps = clamp(math.floor(tonumber(L.substeps) or 1), 1, 8)
      local velocity = clamp(math.floor(tonumber(L.velocity) or 100), 1, 127)
      local length = clamp(math.floor(tonumber(L.length) or 1), 1, steps)
      local pitch = clamp(math.floor(tonumber(L.pitch) or 0), -24, 24)
      local volume = clamp(math.floor(tonumber(L.volume) or 0), -24, 6)
      local probability = clamp(math.floor(tonumber(L.probability) or 100), 0, 100)
      local gate = clamp(math.floor(tonumber(L.gate) or 100), 1, 100)
      local pan = clamp(math.floor(tonumber(L.pan) or 0), -100, 100)
      local attack = clamp(math.floor(tonumber(L.attack) or 0), 0, 2000)
      local release = clamp(math.floor(tonumber(L.release) or 0), 0, 2000)
      local vel_rand_level = clamp(math.floor(tonumber(L.vel_rand_level) or 2), 0, 3)
      local vel_rand_seed = math.max(0, math.floor(tonumber(L.vel_rand_seed) or euclid_default_seed()))
      local pitch_rand_level = clamp(math.floor(tonumber(L.pitch_rand_level) or ((tonumber(L.pitch_human) or 0) <= 0 and 0 or ((tonumber(L.pitch_human) or 0) >= 9 and 3 or ((tonumber(L.pitch_human) or 0) >= 4 and 2 or 1)))), 0, 3)
      local pitch_rand_seed = math.max(0, math.floor(tonumber(L.pitch_rand_seed) or euclid_default_seed()))
      local volume_rand_level = clamp(math.floor(tonumber(L.volume_rand_level) or ((tonumber(L.volume_human) or 0) <= 0 and 0 or ((tonumber(L.volume_human) or 0) >= 9 and 3 or ((tonumber(L.volume_human) or 0) >= 4 and 2 or 1)))), 0, 3)
      local volume_rand_seed = math.max(0, math.floor(tonumber(L.volume_rand_seed) or euclid_default_seed()))
      local echo_enabled = L.echo_enabled == true
      -- The title is what the user reads; everything after ## is the id, so this
      -- can be renamed without breaking the popup it opens.
      local echo_popup_id = "Echo & Groove##tk_euclid_echo_popup_" .. tostring(selected_lane)
      local step_popup_id = "Step mode##tk_euclid_step_popup_" .. tostring(selected_lane)
      local step_mode_mask = LaneOptions.normalize_step_mode_mask(L.step_mode_mask)
      local direction_label = lane_direction_label(L.direction)
      local lane_col = lane_color(selected_lane)
      local lane_track_sel = lane_tracks and lane_tracks[selected_lane] or nil
      local lane_fx_sel = lane_track_sel and Lane.fx(lane_tracks, selected_lane) or -1
      local lane_has_rs5k = lane_track_sel and lane_fx_sel >= 0
      local lane_has_pitch = lane_has_rs5k or Lane.style(lane_tracks) == "external"
      local changed_any = false
      function parts.draw_one(id, label, val, vmin, vmax, disp, reset_val, draw_col)
        r.ImGui_BeginGroup(ctx)
        local start_x = r.ImGui_GetCursorPosX(ctx)
        local start_y = r.ImGui_GetCursorPosY(ctx)
        local ch, nv, hovered = euclid_knob(ctx, state, id, val, vmin, vmax, knob_size, draw_col or lane_col, disp, reset_val)
        local label_y = start_y + knob_size - 1
        local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
        r.ImGui_SetCursorPosX(ctx, start_x + math.max(0, (knob_size - lw) * 0.5))
        r.ImGui_SetCursorPosY(ctx, label_y)
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
        r.ImGui_EndGroup(ctx)
        return ch, nv, hovered
      end
      function parts.draw_toggle(id, button_text, label, active, tip)
        r.ImGui_BeginGroup(ctx)
        local sx = r.ImGui_GetCursorPosX(ctx)
        local sy = r.ImGui_GetCursorPosY(ctx)
        local btn_h = 20
        local btn_y = sy + math.floor((knob_size - btn_h) * 0.5) - 2
        r.ImGui_SetCursorPosX(ctx, sx)
        r.ImGui_SetCursorPosY(ctx, btn_y)
        local clicked = lane_toggle_button(ctx, id, button_text, knob_size, btn_h, active)
        if tip and r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, tip)
        end
        local label_y = sy + knob_size - 1
        local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
        r.ImGui_SetCursorPosX(ctx, sx + math.max(0, (knob_size - lw) * 0.5))
        r.ImGui_SetCursorPosY(ctx, label_y)
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
        r.ImGui_EndGroup(ctx)
        return clicked
      end
      function parts.draw_direction(id, label, direction, tip)
        r.ImGui_BeginGroup(ctx)
        local sx = r.ImGui_GetCursorPosX(ctx)
        local sy = r.ImGui_GetCursorPosY(ctx)
        local btn_h = 20
        local btn_y = sy + math.floor((knob_size - btn_h) * 0.5) - 2
        r.ImGui_SetCursorPosX(ctx, sx)
        r.ImGui_SetCursorPosY(ctx, btn_y)
        local clicked = lane_direction_button(ctx, id, direction, knob_size, btn_h)
        if tip and r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, tip)
        end
        local label_y = sy + knob_size - 1
        local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
        r.ImGui_SetCursorPosX(ctx, sx + math.max(0, (knob_size - lw) * 0.5))
        r.ImGui_SetCursorPosY(ctx, label_y)
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
        r.ImGui_EndGroup(ctx)
        return clicked
      end
      function parts.draw_rand_dice(id, label, level, seed, kind, blocked, lane_data)
        r.ImGui_BeginGroup(ctx)
        local sx = r.ImGui_GetCursorPosX(ctx)
        local sy = r.ImGui_GetCursorPosY(ctx)
        r.ImGui_InvisibleButton(ctx, "##" .. id, knob_size, knob_size)
        local hovered = r.ImGui_IsItemHovered(ctx)
        local held = r.ImGui_IsItemActive(ctx)
        local left_clicked = r.ImGui_IsItemClicked(ctx, 0)
        local right_clicked = r.ImGui_IsItemClicked(ctx, 1)
        local popup_id = "##" .. id .. "_menu"
        if right_clicked and not blocked then
          r.ImGui_OpenPopup(ctx, popup_id)
        end

        local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
        local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
        local dl = r.ImGui_GetWindowDrawList(ctx)
        local box = math.floor(math.min(knob_size - 8, 28))
        local bx = min_x + math.floor(((max_x - min_x) - box) * 0.5)
        local by = min_y + math.floor(((max_y - min_y) - box) * 0.5) - 1
        local b2x = bx + box
        local b2y = by + box

        local bg = Theme.colors.frame_bg
        local border = Theme.colors.border
        if level > 0 then
          bg = blend_rgb(Theme.colors.frame_bg, Theme.colors.accent, 0.24)
          border = blend_rgb(Theme.colors.border, Theme.colors.accent, 0.42)
        end
        if blocked then
          bg = blend_rgb(Theme.colors.frame_bg, Theme.colors.border, 0.22)
          border = blend_rgb(Theme.colors.border, Theme.colors.frame_bg, 0.25)
        end
        if held then
          bg = blend_rgb(bg, Theme.colors.accent_hover, 0.28)
        elseif hovered then
          bg = blend_rgb(bg, Theme.colors.frame_hover, 0.45)
        end

        r.ImGui_DrawList_AddRectFilled(dl, bx, by, b2x, b2y, bg, 6)
        r.ImGui_DrawList_AddRect(dl, bx, by, b2x, b2y, border, 6, 0, 1)

        local face = ((math.abs(math.floor(tonumber(seed) or 0)) % 6) + 1)
        local pip_col = (blocked and Theme.colors.text_dim) or (level > 0 and Theme.colors.accent or Theme.colors.text_dim)
        local px1 = bx + box * 0.28
        local px2 = bx + box * 0.50
        local px3 = bx + box * 0.72
        local py1 = by + box * 0.28
        local py2 = by + box * 0.50
        local py3 = by + box * 0.72
        local pr = math.max(2, math.floor(box * 0.08))
        local function pip(x, y)
          r.ImGui_DrawList_AddCircleFilled(dl, x, y, pr, pip_col, 12)
        end

        if face == 1 or face == 3 or face == 5 then pip(px2, py2) end
        if face >= 2 then pip(px1, py1); pip(px3, py3) end
        if face >= 4 then pip(px3, py1); pip(px1, py3) end
        if face == 6 then pip(px1, py2); pip(px3, py2) end

        if blocked then
          r.ImGui_DrawList_AddLine(dl, bx + 3, by + 3, b2x - 3, b2y - 3, blend_rgb(Theme.colors.border, 0xFFFFFFFF, 0.15), 2)
        end

        if hovered and not blocked then
          local tip_name = (kind == "pitch" and "pitch") or (kind == "volume" and "volume") or "velocity"
          r.ImGui_SetTooltip(ctx, "Left click: reroll " .. tip_name .. " randomization\nRight click: choose intensity or reset")
        end

        local changed_level = false
        local new_level = level
        local reset_clicked = false
        local opts_changed = false
        if (not blocked) and r.ImGui_BeginPopup(ctx, popup_id) then
          local light_text = "Light (+/-12)"
          local medium_text = "Medium (+/-24)"
          local heavy_text = "Heavy (+/-60)"
          local reset_text = "Reset to lane Velocity"
          if kind == "pitch" then
            light_text = "Light (+/-2 st)"
            medium_text = "Medium (+/-6 st)"
            heavy_text = "Heavy (+/-12 st)"
            reset_text = "Reset to lane Pitch"
          elseif kind == "volume" then
            light_text = "Light (+/-3 dB)"
            medium_text = "Medium (+/-6 dB)"
            heavy_text = "Heavy (+/-12 dB)"
            reset_text = "Reset to lane Volume"
          end
          if r.ImGui_Selectable(ctx, "Off (no random)##" .. id, level == 0) then
            new_level = 0
            changed_level = true
          end
          if r.ImGui_Selectable(ctx, light_text .. "##" .. id, level == 1) then
            new_level = 1
            changed_level = true
          end
          if r.ImGui_Selectable(ctx, medium_text .. "##" .. id, level == 2) then
            new_level = 2
            changed_level = true
          end
          if r.ImGui_Selectable(ctx, heavy_text .. "##" .. id, level == 3) then
            new_level = 3
            changed_level = true
          end
          r.ImGui_Separator(ctx)
          if r.ImGui_Selectable(ctx, reset_text .. "##" .. id, false) then
            new_level = 0
            changed_level = true
            reset_clicked = true
          end
          if kind == "pitch" and changed_level and not reset_clicked and type(lane_data) == "table" and new_level > 0 then
            local preset = euclid_pitch_rand_range(new_level)
            lane_data.pitch_rand_down = preset
            lane_data.pitch_rand_up = preset
            opts_changed = true
          end
          if kind == "pitch" and type(lane_data) == "table" then
            if pitch_rand_draw_options(ctx, id, lane_data, level) then
              opts_changed = true
            end
          end
          r.ImGui_EndPopup(ctx)
        end

        local label_y = sy + knob_size - 1
        local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
        r.ImGui_SetCursorPosX(ctx, sx + math.max(0, (knob_size - lw) * 0.5))
        r.ImGui_SetCursorPosY(ctx, label_y)
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
        r.ImGui_EndGroup(ctx)
        return left_clicked, changed_level, new_level, reset_clicked, opts_changed
      end

function parts.draw_init_button(ctx, id, label, size, tip)
  r.ImGui_BeginGroup(ctx)
  local sx = r.ImGui_GetCursorPosX(ctx)
  local sy = r.ImGui_GetCursorPosY(ctx)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, size, size)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  if tip and hovered then
    r.ImGui_SetTooltip(ctx, tip)
  end

  local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
  local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local box = math.floor(math.min(size - 8, 28))
  local bx = min_x + math.floor(((max_x - min_x) - box) * 0.5)
  local by = min_y + math.floor(((max_y - min_y) - box) * 0.5) - 1
  local b2x = bx + box
  local b2y = by + box

  local bg = Theme.colors.frame_bg
  local border = Theme.colors.border
  if held then
    bg = blend_rgb(bg, Theme.colors.accent_hover, 0.28)
    border = Theme.colors.accent
  elseif hovered then
    bg = blend_rgb(bg, Theme.colors.frame_hover, 0.45)
  end

  r.ImGui_DrawList_AddRectFilled(dl, bx, by, b2x, b2y, bg, 6)
  r.ImGui_DrawList_AddRect(dl, bx, by, b2x, b2y, border, 6, 0, 1)

  local label_y = sy + size - 1
  local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
  r.ImGui_SetCursorPosX(ctx, sx + math.max(0, (size - lw) * 0.5))
  r.ImGui_SetCursorPosY(ctx, label_y)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
  r.ImGui_EndGroup(ctx)
  return clicked
end

      function parts.draw_dummy(label)
        r.ImGui_BeginGroup(ctx)
        local sx = r.ImGui_GetCursorPosX(ctx)
        local sy = r.ImGui_GetCursorPosY(ctx)
        r.ImGui_Dummy(ctx, knob_size, knob_size)
        local label_y = sy + knob_size - 1
        local lw = select(1, r.ImGui_CalcTextSize(ctx, label)) or 0
        r.ImGui_SetCursorPosX(ctx, sx + math.max(0, (knob_size - lw) * 0.5))
        r.ImGui_SetCursorPosY(ctx, label_y)
        r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
        r.ImGui_EndGroup(ctx)
      end
      local int_disp = function(v) return tostring(v) end
      local speed_disp = function(v) return tostring(EUCLID_SPEEDS[clamp(v, 1, 3)]) .. "x" end
      local sub_disp = function(v) return tostring(v) .. "x" end
      local pitch_disp = function(v)
        if v > 0 then return "+" .. tostring(v) end
        return tostring(v)
      end
      local volume_disp = function(v)
        if v > 0 then return "+" .. tostring(v) .. "dB" end
        return tostring(v) .. "dB"
      end
      local percent_disp = function(v) return tostring(v) .. "%" end
      local ms_disp = function(v) return tostring(v) .. "ms" end
      local pan_disp = function(v)
        if v > 0 then return "R" .. tostring(v) end
        if v < 0 then return "L" .. tostring(math.abs(v)) end
        return "C"
      end
      local content_x = math.floor(math.max(0, (right_w - knobs_total_w) * 0.5))

      r.ImGui_SetCursorPosX(ctx, content_x)

      local cs, ns = parts.draw_one("euclid_steps_" .. selected_lane, "Steps", steps, 1, STEPS_PER_BAR, int_disp, 16)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cp, np = parts.draw_one("euclid_pulse_" .. selected_lane, "Pulse", pulses, 0, steps, int_disp, 0)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cr, nr = parts.draw_one("euclid_rot_" .. selected_lane, "Rotate", rotation, 0, math.max(0, steps - 1), int_disp, 0)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local csp, nsp = parts.draw_one("euclid_speed_" .. selected_lane, "Speed", euclid_speed_index(L.speed), 1, 3, speed_disp, 2)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local csub, nsub = parts.draw_one("euclid_substeps_" .. selected_lane, "Sub", substeps, 1, 8, sub_disp, 1)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local clen, nlen = parts.draw_one("euclid_length_" .. selected_lane, "Len", length, 1, steps, int_disp, 1)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cprob, nprob = parts.draw_one("euclid_prob_" .. selected_lane, "Prob", probability, 0, 100, percent_disp, 100)

      r.ImGui_Dummy(ctx, 0, 0)
      r.ImGui_SetCursorPosX(ctx, content_x)
      local cvel, nvel = parts.draw_one("euclid_velocity_" .. selected_lane, "Vel", velocity, 1, 127, int_disp, 100)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      if not lane_has_pitch and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      local cpi, npi = parts.draw_one("euclid_pitch_" .. selected_lane, "Pitch", pitch, -24, 24, pitch_disp, 0, lane_has_pitch and lane_col or Theme.colors.border)
      if not lane_has_pitch and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      if not lane_has_rs5k and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      local cvol, nvol = parts.draw_one("euclid_volume_" .. selected_lane, "Vol", volume, -24, 6, volume_disp, 0, lane_has_rs5k and lane_col or Theme.colors.border)
      if not lane_has_rs5k and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cgate, ngate, hgate = parts.draw_one("euclid_gate_" .. selected_lane, "Gate", gate, 1, 100, percent_disp, 100)
      if hgate then
        local gate_value = cgate and ngate or gate
        local gate_tip = "Gate: " .. tostring(gate_value) .. "%\nControls note length in Gate mode."
        local gate_track = lane_tracks[selected_lane]
        local gate_fx = gate_track and Lane.fx(lane_tracks, selected_lane) or -1
        if gate_fx >= 0 then
          if rs5k_obeys_note_off(gate_track, gate_fx) then
            gate_tip = gate_tip .. "\nNote-off is on, so Gate can shorten notes."
          else
            gate_tip = gate_tip .. "\nNote-off is off, so Gate will not shorten notes."
          end
        end
        r.ImGui_SetTooltip(ctx, gate_tip)
      end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      if not lane_has_rs5k and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      local cpan, npan = parts.draw_one("euclid_pan_" .. selected_lane, "Pan", pan, -100, 100, pan_disp, 0, lane_has_rs5k and lane_col or Theme.colors.border)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cattack, nattack, hattack = parts.draw_one("euclid_attack_" .. selected_lane, "Attack", attack, 0, 2000, ms_disp, 0, lane_has_rs5k and lane_col or Theme.colors.border)
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local crelease, nrelease, hrelease = parts.draw_one("euclid_release_" .. selected_lane, "Release", release, 0, 2000, ms_disp, 0, lane_has_rs5k and lane_col or Theme.colors.border)
      if not lane_has_rs5k and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end

      r.ImGui_Dummy(ctx, 0, 0)
      r.ImGui_SetCursorPosX(ctx, content_x)
      local cvel_dice, cvel_dice_level, n_vel_dice_level, cvel_dice_reset = parts.draw_rand_dice(
        "tk_euclid_vel_dice_" .. tostring(selected_lane),
        "VelRnd",
        vel_rand_level,
        vel_rand_seed,
        "velocity"
      )
      r.ImGui_SameLine(ctx, 0, knob_gap)
      if not lane_has_pitch and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      local cpit_dice, cpit_dice_level, n_pit_dice_level, cpit_dice_reset, cpit_dice_opts = parts.draw_rand_dice(
        "tk_euclid_pitch_dice_" .. tostring(selected_lane),
        "PitRnd",
        pitch_rand_level,
        pitch_rand_seed,
        "pitch",
        not lane_has_pitch,
        L
      )
      if not lane_has_pitch and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      if not lane_has_rs5k and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      local cvol_dice, cvol_dice_level, n_vol_dice_level, cvol_dice_reset = parts.draw_rand_dice(
        "tk_euclid_vol_dice_" .. tostring(selected_lane),
        "VolRnd",
        volume_rand_level,
        volume_rand_seed,
        "volume",
        not lane_has_rs5k
      )
      if not lane_has_rs5k and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cdirection = parts.draw_direction(
        "tk_euclid_direction_" .. tostring(selected_lane),
        "",
        L.direction,
        "Direction: " .. direction_label .. "\nClick to cycle FW -> BW -> PND"
      )
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cstep = parts.draw_toggle(
        "tk_euclid_step_inline_" .. tostring(selected_lane),
        "Step",
        "",
        step_mode_mask ~= "xxxx",
        "Open Step Mode settings (" .. step_mode_mask .. ")"
      )
      if cstep then
        r.ImGui_OpenPopup(ctx, step_popup_id)
      end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cecho = parts.draw_toggle(
        "tk_euclid_echo_inline_" .. tostring(selected_lane),
        "Echo",
        "",
        echo_enabled,
        "Open echo and groove settings"
      )
      if cecho then
        r.ImGui_OpenPopup(ctx, echo_popup_id)
      end
      r.ImGui_SameLine(ctx, 0, knob_gap)
      local cinit = parts.draw_toggle(
        "tk_euclid_init_" .. tostring(selected_lane),
        "Init",
        "",
        false,
        "Reset lane parameter knobs to defaults"
      )
      if cinit then
        euclid_init_lane_params(L)
        euclid_save(parent, edata)
        refresh_playback_params(state, guid)
      end
      if hattack then
        r.ImGui_SetTooltip(ctx, "Shift + drag: faster adjustment")
      elseif hrelease then
        r.ImGui_SetTooltip(ctx, "Shift + drag: faster adjustment")
      end

      if cs then
        L.steps = ns
        L.pulses = clamp(math.floor(tonumber(L.pulses) or 0), 0, ns)
        L.rotation = clamp(math.floor(tonumber(L.rotation) or 0), 0, math.max(0, ns - 1))
        L.length = clamp(math.floor(tonumber(L.length) or 1), 1, ns)
        changed_any = true
      end
      if cp then L.pulses = clamp(np, 0, clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)); changed_any = true end
      if cr then L.rotation = clamp(nr, 0, math.max(0, clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR) - 1)); changed_any = true end
      if csp then L.speed = EUCLID_SPEEDS[clamp(nsp, 1, 3)]; changed_any = true end
      if csub then L.substeps = clamp(nsub, 1, 8); changed_any = true end
      if cvel then L.velocity = clamp(nvel, 1, 127); changed_any = true end
      if clen then L.length = clamp(nlen, 1, clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)); changed_any = true end
      if lane_has_pitch and cpi then L.pitch = clamp(npi, -24, 24); changed_any = true end
      if lane_has_rs5k and cvol then L.volume = clamp(nvol, -24, 6); changed_any = true end
      if cprob then L.probability = clamp(nprob, 0, 100); changed_any = true end
      if cgate then L.gate = clamp(ngate, 1, 100); changed_any = true end
      if lane_has_rs5k and cpan then L.pan = clamp(npan, -100, 100); changed_any = true end
      if lane_has_rs5k and cattack then L.attack = clamp(nattack, 0, 2000); changed_any = true end
      if lane_has_rs5k and crelease then L.release = clamp(nrelease, 0, 2000); changed_any = true end
      if cvel_dice then
        local t = (r.time_precise and r.time_precise()) or os.clock()
        L.vel_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        changed_any = true
      end
      if cvel_dice_level then
        L.vel_rand_level = clamp(math.floor(tonumber(n_vel_dice_level) or vel_rand_level), 0, 3)
        if L.vel_rand_level > 0 and (tonumber(L.vel_rand_seed) or 0) <= 0 then
          local t = (r.time_precise and r.time_precise()) or os.clock()
          L.vel_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        end
        changed_any = true
      end
      if cvel_dice_reset then
        L.vel_rand_seed = 0
        changed_any = true
      end
      if lane_has_pitch and cpit_dice then
        local t = (r.time_precise and r.time_precise()) or os.clock()
        L.pitch_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        changed_any = true
      end
      if lane_has_pitch and cpit_dice_level then
        L.pitch_rand_level = clamp(math.floor(tonumber(n_pit_dice_level) or pitch_rand_level), 0, 3)
        if L.pitch_rand_level > 0 and (tonumber(L.pitch_rand_seed) or 0) <= 0 then
          local t = (r.time_precise and r.time_precise()) or os.clock()
          L.pitch_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        end
        changed_any = true
      end
      if lane_has_pitch and cpit_dice_reset then
        L.pitch_rand_seed = 0
        changed_any = true
      end
      if lane_has_pitch and cpit_dice_opts then
        changed_any = true
      end
      if lane_has_rs5k and cvol_dice then
        local t = (r.time_precise and r.time_precise()) or os.clock()
        L.volume_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        changed_any = true
      end
      if lane_has_rs5k and cvol_dice_level then
        L.volume_rand_level = clamp(math.floor(tonumber(n_vol_dice_level) or volume_rand_level), 0, 3)
        if L.volume_rand_level > 0 and (tonumber(L.volume_rand_seed) or 0) <= 0 then
          local t = (r.time_precise and r.time_precise()) or os.clock()
          L.volume_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
        end
        changed_any = true
      end
      if lane_has_rs5k and cvol_dice_reset then
        L.volume_rand_seed = 0
        changed_any = true
      end
      if cdirection then
        L.direction = next_lane_direction(L.direction)
        changed_any = true
      end

      if changed_any then
        euclid_save(parent, edata)
        refresh_playback_params(state, guid)
      end

      local divider_pad = 2
      local bottom_gap = 6
      local top_button_w = math.max(36, math.floor((lane_panel_w - (bottom_gap * 3)) / 4))
      local bottom_button_w = math.max(36, math.floor((lane_panel_w - (bottom_gap * 3)) / 4))
      local top_row_x = 8
      r.ImGui_Dummy(ctx, 0, divider_pad + 1)
      if r.ImGui_BeginPopupModal(ctx, echo_popup_id, true, r.ImGui_WindowFlags_AlwaysAutoResize()) then
        local popup_echo_enabled = L.echo_enabled == true
        local popup_echo_count = normalize_lane_echo_count(L.echo_count)
        local popup_echo_mode = normalize_lane_echo_mode(L.echo_vel_mode)
        local popup_echo_rate = normalize_lane_echo_rate(L.echo_rate)
        local popup_echo_step = normalize_lane_echo_step(L.echo_vel_step)
        local popup_changed = false

        if lane_toggle_button(ctx, "tk_euclid_echo_popup_enabled", "Echo", 92, 22, popup_echo_enabled) then
          L.echo_enabled = not popup_echo_enabled
          popup_changed = true
        end

        -- Groove sits in this popup rather than in the knob row, which is full,
        -- and it belongs with Echo: both are lane-wide, both change how a lane
        -- sits in time rather than what it plays.
        r.ImGui_Separator(ctx)
        Theme.label(ctx, "Groove")
        local eg_name = L.groove
        local eg_amt = clamp(tonumber(L.groove_amount) or 0, 0, 1)

        r.ImGui_SetNextItemWidth(ctx, 200)
        if r.ImGui_BeginCombo(ctx, "##tk_euclid_groove_pick", eg_name or "(none)") then
          if r.ImGui_Selectable(ctx, "(none)##tk_euclid_groove_none", eg_name == nil) then
            L.groove = nil
            L.groove_amount = 0
            popup_changed = true
          end
          local gnames = GRV.list()
          local picked = GrooveMenu.draw_builtins(ctx, eg_name, "euclid")
          local from_tree = GRV.tree and GrooveMenu.draw_tree(ctx, GRV.tree, eg_name, "euclid") or nil
          picked = from_tree or picked
          if picked then
            L.groove = picked
            if (tonumber(L.groove_amount) or 0) <= 0 then L.groove_amount = 0.5 end
            popup_changed = true
          end
          if #gnames == 0 then
            r.ImGui_TextColored(ctx, Theme.colors.text_faint, "no grooves found")
          end
          GrooveMenu.draw_footer(ctx, "euclid")
          r.ImGui_EndCombo(ctx)
        end
        if r.ImGui_IsItemHovered(ctx) then
          local eg = GRV.get(eg_name)
          if eg then
            r.ImGui_SetTooltip(ctx, eg_name .. "\n" .. GRV.lib.summary(eg)
              .. "\n\n" .. GRV.lib.shape(eg)
              .. "\n> late    < early    . not moved"
              .. "\n\nA lane that only plays where the dots are will not change.")
          else
            r.ImGui_SetTooltip(ctx, "Pulls this lane off the grid.\nDrop .mid grooves into " .. GRV.folder()
              .. "\nSubfolders are read too.")
          end
        end

        r.ImGui_SetNextItemWidth(ctx, 200)
        r.ImGui_BeginDisabled(ctx, eg_name == nil)
        local eg_changed, eg_value = r.ImGui_SliderInt(ctx, "##tk_euclid_groove_amt",
          math.floor(eg_amt * 100 + 0.5), 0, 100, "Amount %d%%")
        if eg_changed then
          L.groove_amount = clamp(eg_value / 100, 0, 1)
          popup_changed = true
        end
        r.ImGui_EndDisabled(ctx)
        r.ImGui_Separator(ctx)

        r.ImGui_Dummy(ctx, 0, 4)
        r.ImGui_SetNextItemWidth(ctx, 120)
        if r.ImGui_BeginCombo(ctx, "##tk_euclid_echo_popup_count", "x" .. tostring(popup_echo_count)) then
          for n = 1, ECHO_MAX_COUNT do
            if r.ImGui_Selectable(ctx, "x" .. tostring(n) .. "##tk_euclid_echo_popup_count_" .. tostring(n), popup_echo_count == n) then
              L.echo_count = n
              popup_changed = true
            end
          end
          r.ImGui_EndCombo(ctx)
        end

        r.ImGui_SetNextItemWidth(ctx, 120)
        if r.ImGui_BeginCombo(ctx, "##tk_euclid_echo_popup_mode", lane_echo_mode_label(popup_echo_mode)) then
          for i = 1, #ECHO_MODE_ITEMS do
            local item = ECHO_MODE_ITEMS[i]
            if r.ImGui_Selectable(ctx, item.label .. "##tk_euclid_echo_popup_mode_" .. tostring(i), popup_echo_mode == item.value) then
              L.echo_vel_mode = item.value
              popup_changed = true
            end
          end
          r.ImGui_EndCombo(ctx)
        end

        r.ImGui_SetNextItemWidth(ctx, 120)
        if r.ImGui_BeginCombo(ctx, "##tk_euclid_echo_popup_rate", lane_echo_rate_label(popup_echo_rate)) then
          for i = 1, #ECHO_RATE_ITEMS do
            local item = ECHO_RATE_ITEMS[i]
            if r.ImGui_Selectable(ctx, item .. "##tk_euclid_echo_popup_rate_" .. tostring(i), popup_echo_rate == item) then
              L.echo_rate = item
              popup_changed = true
            end
          end
          r.ImGui_EndCombo(ctx)
        end

        r.ImGui_SetNextItemWidth(ctx, 120)
        if r.ImGui_BeginCombo(ctx, "##tk_euclid_echo_popup_step", tostring(popup_echo_step)) then
          for i = 1, #ECHO_STEP_ITEMS do
            local item = ECHO_STEP_ITEMS[i]
            if r.ImGui_Selectable(ctx, tostring(item) .. "##tk_euclid_echo_popup_step_" .. tostring(i), popup_echo_step == item) then
              L.echo_vel_step = item
              popup_changed = true
            end
          end
          r.ImGui_EndCombo(ctx)
        end

        if popup_changed then
          euclid_save(parent, edata)
          refresh_playback_params(state, guid)
        end

        r.ImGui_Dummy(ctx, 0, 6)
        if r.ImGui_Button(ctx, "Close##tk_euclid_echo_popup_close", 92, 0) then
          r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_EndPopup(ctx)
      end
      if r.ImGui_BeginPopupModal(ctx, step_popup_id, true, r.ImGui_WindowFlags_AlwaysAutoResize()) then
        local popup_step_mask = LaneOptions.normalize_step_mode_mask(L.step_mode_mask)
        local popup_step_changed = false

        r.ImGui_Text(ctx, "Step mask per loop")
        r.ImGui_Dummy(ctx, 0, 4)
        for i = 1, 10 do
          local mask = ({ "xxxx", "x...", ".x..", "..x.", "...x", ".x.x", "x.x.", "x..x", "xx..", "..xx" })[i]
          if r.ImGui_Selectable(ctx, mask .. "##tk_euclid_step_mask_" .. tostring(i), popup_step_mask == mask) then
            L.step_mode_mask = mask
            popup_step_changed = true
          end
          if popup_step_mask == mask then
            r.ImGui_SetItemDefaultFocus(ctx)
          end
        end

        if popup_step_changed then
          euclid_save(parent, edata)
          refresh_playback_params(state, guid)
        end

        r.ImGui_Dummy(ctx, 0, 6)
        if r.ImGui_Button(ctx, "Close##tk_euclid_step_popup_close", 92, 0) then
          r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_EndPopup(ctx)
      end
      r.ImGui_SetCursorPosX(ctx, top_row_x)
      local _, btn_min_y = r.ImGui_GetItemRectMin(ctx)
      local _, btn_max_y = r.ImGui_GetItemRectMax(ctx)
      if lane_toggle_button(ctx, "tk_euclid_lines", "Lines", top_button_w, clear_h, connect_lines) then
        edata.connect_lines = not connect_lines
        connect_lines = edata.connect_lines == true
        euclid_save(parent, edata)
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Toggle lane connection lines")
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      if transport_text_button(ctx, "tk_euclid_clear_lane", "Clear", top_button_w, clear_h) then
        edata.lanes[selected_lane] = euclid_empty_lane()
        euclid_save(parent, edata)
        if state.playing then
          stop_notes(state)
          refresh_playback_params(state, guid)
        end
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Clear selected lane")
      end
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      if transport_text_button(ctx, "tk_euclid_clear_all", "Clear All", top_button_w, clear_h) then
        for lane = 1, GRID_SLOTS do
          edata.lanes[lane] = euclid_empty_lane()
        end
        edata.selected_preset = 0
        selected_pattern_index = 0
        euclid_save(parent, edata)
        if state.playing then
          stop_notes(state)
          restart_playback_synced(state, guid)
        end
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Clear all lanes")
      end
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      local lane_track = lane_tracks and lane_tracks[selected_lane] or nil
      local lane_fx = lane_track and Lane.fx(lane_tracks, selected_lane) or -1
      local on_engine = Drum.is(lane_fx)
      if on_engine then
        local obeys = rs5k_obeys_note_off(lane_track, lane_fx)
        if lane_toggle_button(ctx, "tk_euclid_note_off", "Note-off", top_button_w, clear_h, obeys) then
          RS5K.set_obey_note_off(lane_track, lane_fx, not obeys)
        end
      elseif transport_text_button(ctx, "tk_euclid_open_rs5k", "RS5K", top_button_w, clear_h) then
        if lane_track and lane_fx >= 0 and r.TrackFX_Show then
          r.TrackFX_Show(lane_track, lane_fx, 3)
        end
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, on_engine and "On: the pad stops when its note ends, so Gate can shorten it.\nOff: every hit rings out."
          or "Open RS5K for selected lane")
      end

      r.ImGui_SetCursorPosY(ctx, (select(2, r.ImGui_GetItemRectMax(ctx)) - select(2, r.ImGui_GetWindowPos(ctx))) + 2)
      r.ImGui_SetCursorPosX(ctx, content_x)
      local oneshot_enabled = tostring(L.mode or "gate") == "oneshot"
      if lane_toggle_button(ctx, "tk_euclid_lane_oneshot", "OneShot", bottom_button_w, clear_h, oneshot_enabled) then
        L.mode = oneshot_enabled and "gate" or "oneshot"
        euclid_save(parent, edata)
        refresh_playback_params(state, guid)
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      local noteoff_track = lane_tracks and lane_tracks[selected_lane] or nil
      local noteoff_fx = noteoff_track and Lane.fx(lane_tracks, selected_lane) or -1
      local noteoff_enabled = noteoff_track and noteoff_fx >= 0 and rs5k_obeys_note_off(noteoff_track, noteoff_fx) or false
      if lane_toggle_button(ctx, "tk_euclid_lane_noteoff", "NoteOff", bottom_button_w, clear_h, noteoff_enabled) and noteoff_track and noteoff_fx >= 0 then
        set_rs5k_obey_note_off(noteoff_track, noteoff_fx, not noteoff_enabled)
        euclid_save(parent, edata)
        refresh_playback_params(state, guid)
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      local lane_muted = L.muted == true
      if lane_toggle_button(ctx, "tk_euclid_lane_mute", "Mute", bottom_button_w, clear_h, lane_muted) then
        L.muted = not lane_muted
        euclid_save(parent, edata)
        if state.playing then
          stop_notes(state)
          refresh_playback_params(state, guid)
        end
      end
      r.ImGui_SameLine(ctx, 0, bottom_gap)
      if lane_toggle_button(ctx, "tk_euclid_lane_solo", "Solo", bottom_button_w, clear_h, solo_map[selected_lane] == true) then
        if toggle_lane_solo(solo_map, selected_lane) then
          stop_notes(state)
        end
        any_solo = solo_map_has_active_lane(solo_map)
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Hear only this lane, and the others that are on solo")
      end
      btn_min_y = math.min(btn_min_y, select(2, r.ImGui_GetItemRectMin(ctx)))
      btn_max_y = math.max(btn_max_y, select(2, r.ImGui_GetItemRectMax(ctx)))

      do
        local dl_div = r.ImGui_GetWindowDrawList(ctx)
        local win_x = select(1, r.ImGui_GetWindowPos(ctx))
        local top_line_y = btn_min_y - divider_pad
        local bottom_line_y = btn_max_y + divider_pad + 8
        r.ImGui_DrawList_AddLine(dl_div, win_x + 1, top_line_y, win_x + right_w - 1, top_line_y, Theme.colors.border, 1)
        if show_lane_grid then
          r.ImGui_DrawList_AddLine(dl_div, win_x + 1, bottom_line_y, win_x + right_w - 1, bottom_line_y, Theme.colors.border, 1)
        end
      end

      r.ImGui_Dummy(ctx, 0, divider_pad + 1)

      local lane_panel_h_draw = lane_panel_h
      if show_lane_grid then r.ImGui_SetCursorPosX(ctx, content_x) end
      if show_lane_grid and r.ImGui_BeginChild(ctx, "##tk_euclid_lanegrid", lane_panel_w, lane_panel_h_draw, 0, main_flags) then
        local cols = lane_cols
        local rows = lane_rows
        local gap = lane_gap
        local cell_size = lane_cell_size
        for lane = 1, GRID_SLOTS do
          local is_sel = lane == selected_lane
          local is_solo = solo_map[lane] == true
          if is_sel then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), Theme.colors.accent)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), Theme.colors.accent_hover)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), Theme.colors.accent_hover)
          else
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), Theme.colors.frame_bg)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), Theme.colors.frame_hover)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), Theme.colors.border)
          end
          if r.ImGui_Button(ctx, string.format("%02d##tk_euclid_lane_grid_%d", lane, lane), cell_size, cell_size) then
            selected_lane = lane
            edata.selected_lane = lane
            sync_manager_slot_from_lane(app, lane)
            if lane_tracks[lane] then r.SetOnlyTrackSelected(lane_tracks[lane]) end
            euclid_save(parent, edata)
          end
          if is_solo then
            local btn_min_x, btn_min_y = r.ImGui_GetItemRectMin(ctx)
            local btn_max_x = select(1, r.ImGui_GetItemRectMax(ctx))
            local btn_dl = r.ImGui_GetWindowDrawList(ctx)
            r.ImGui_DrawList_AddCircleFilled(btn_dl, btn_max_x - 6, btn_min_y + 6, 4, Theme.colors.danger, 16)
          end
          if r.ImGui_IsItemClicked(ctx, 1) then
            if toggle_lane_solo(solo_map, lane) then
              stop_notes(state)
            end
            any_solo = solo_map_has_active_lane(solo_map)
          end
          if r.ImGui_IsItemHovered(ctx) then
            local lane_name = tostring(lane_auto_names[lane] or Naming.note_name(BASE_NOTE + lane - 1))
            r.ImGui_SetTooltip(ctx, lane_name .. "\nLeft click: select lane | Right click: toggle solo on/off")
          end
          r.ImGui_PopStyleColor(ctx, 3)
          if (lane % cols) ~= 0 then
            r.ImGui_SameLine(ctx, 0, gap)
          end
        end
        r.ImGui_Dummy(ctx, 0, math.max(0, lane_panel_h_draw - (rows * cell_size) - ((rows - 1) * gap) - 5))
        r.ImGui_EndChild(ctx)
      end

      r.ImGui_EndChild(ctx)
    end
    r.ImGui_EndChild(ctx)
  end

  local transport_gap = 6
  local avail_h_after_main = select(2, r.ImGui_GetContentRegionAvail(ctx)) or 0
  local euclid_layout_top_y = r.ImGui_GetCursorPosY(ctx)
  local euclid_transport_y = euclid_layout_top_y + math.max(0, avail_h_after_main - transport_h)
  r.ImGui_SetCursorPosY(ctx, euclid_transport_y)

  local tflags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  if r.ImGui_BeginChild(ctx, "##tk_euclid_transport", 0, transport_h, 1, tflags) then
    local button_h = 24
    local preset_pad_y = 2
    local child_inner_w = select(1, r.ImGui_GetContentRegionAvail(ctx)) or 0
    local child_inner_h = select(2, r.ImGui_GetContentRegionAvail(ctx)) or transport_h
    local preset_x = r.ImGui_GetCursorPosX(ctx) + math.floor(math.max(0, child_inner_w - preset_controls_w) * 0.5)
    local pattern_y = r.ImGui_GetCursorPosY(ctx) + math.floor(math.max(0, child_inner_h - button_h) * 0.5)

    local preset_label = selected_pattern_index > 0 and normalize_pattern_name(patterns[selected_pattern_index] and patterns[selected_pattern_index].name, selected_pattern_index) or "No preset"
    r.ImGui_SetCursorPosX(ctx, preset_x)
    r.ImGui_SetCursorPosY(ctx, pattern_y)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 8, preset_pad_y)
    r.ImGui_SetNextItemWidth(ctx, preset_combo_w)
    if r.ImGui_BeginCombo(ctx, "##tk_euclid_preset_slot", preset_label) then
      if #patterns == 0 then
        r.ImGui_Selectable(ctx, "(no presets)", false)
      end
      for i = 1, #patterns do
        local n = normalize_pattern_name(patterns[i] and patterns[i].name, i)
        if r.ImGui_Selectable(ctx, n .. "##tk_euclid_preset_slot_" .. tostring(i), selected_pattern_index == i) then
          selected_pattern_index = i
          edata.selected_preset = i
          local clean = euclid_sanitize({ lanes = patterns[i].lanes })
          edata.lanes = clean.lanes
          euclid_save(parent, edata)
          if state.playing and state.current_guid == guid then
            restart_playback_synced(state, guid)
          end
        end
      end
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopStyleVar(ctx, 1)

    r.ImGui_SameLine(ctx, 0, preset_gap)
    if transport_text_button(ctx, "tk_euclid_pattern_save", "Save", preset_w, button_h) then
      local updated = euclid_normalize_library(patterns)
      local idx = selected_pattern_index
      local snap = euclid_pattern_snapshot(edata)
      if idx <= 0 then
        idx = #updated + 1
      end
      local entry_name = updated[idx] and updated[idx].name or ("Preset " .. tostring(idx))
      updated[idx] = euclid_normalize_entry({
        name = entry_name,
        lanes = snap.lanes,
      }, idx)
      state.euclid_library = updated
      selected_pattern_index = idx
      edata.selected_preset = idx
      euclid_save(parent, edata)
      euclid_save_library(updated)
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Save current Euclid pattern to selected preset")
    end

    r.ImGui_SameLine(ctx, 0, preset_gap)
    if transport_text_button(ctx, "tk_euclid_pattern_new", "New", preset_w, button_h) then
      local updated = euclid_normalize_library(patterns)
      local new_idx = #updated + 1
      local blank = euclid_new()
      updated[new_idx] = euclid_normalize_entry({
        name = "Preset " .. tostring(new_idx),
        lanes = blank.lanes,
      }, new_idx)
      state.euclid_library = updated
      selected_pattern_index = new_idx
      edata.selected_preset = new_idx
      edata.lanes = euclid_sanitize({ lanes = updated[new_idx].lanes }).lanes
      euclid_save(parent, edata)
      euclid_save_library(updated)
      if state.playing and state.current_guid == guid then
        restart_playback_synced(state, guid)
      end
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Create a new blank Euclid preset")
    end

    r.ImGui_SameLine(ctx, 0, preset_gap)
    if transport_text_button(ctx, "tk_euclid_pattern_rename", "Rename", preset_w, button_h) then
      if selected_pattern_index > 0 and patterns[selected_pattern_index] then
        state.euclid_pattern_name_edit = normalize_pattern_name(patterns[selected_pattern_index].name, selected_pattern_index)
        state.euclid_pattern_name_target = selected_pattern_index
        state.euclid_pattern_name_popup_open = true
      end
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Rename selected preset")
    end

    r.ImGui_SameLine(ctx, 0, preset_gap)
    if transport_text_button(ctx, "tk_euclid_pattern_delete", "Delete", preset_w, button_h) then
      if selected_pattern_index > 0 and patterns[selected_pattern_index] then
        state.euclid_pattern_delete_target = selected_pattern_index
        state.euclid_pattern_delete_name = normalize_pattern_name(patterns[selected_pattern_index].name, selected_pattern_index)
        state.euclid_pattern_delete_popup_open = true
      end
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Delete selected preset")
    end

    if state.euclid_pattern_name_popup_open then
      r.ImGui_OpenPopup(ctx, "Rename Euclid preset##tk_euclid_pattern_name_popup")
      state.euclid_pattern_name_popup_open = false
    end
    if r.ImGui_BeginPopupModal(ctx, "Rename Euclid preset##tk_euclid_pattern_name_popup", true, r.ImGui_WindowFlags_AlwaysAutoResize()) then
      r.ImGui_SetNextItemWidth(ctx, 240)
      local name_changed, next_name = r.ImGui_InputText(ctx, "Name##tk_euclid_pattern_name_input", state.euclid_pattern_name_edit or "")
      if name_changed then
        state.euclid_pattern_name_edit = next_name
      end
      if r.ImGui_Button(ctx, "Cancel##tk_euclid_pattern_name_cancel", 90, 0) then
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_SameLine(ctx, 0, 6)
      if r.ImGui_Button(ctx, "Apply##tk_euclid_pattern_name_apply", 90, 0) then
        local idx = math.floor(tonumber(state.euclid_pattern_name_target) or 0)
        local updated = euclid_normalize_library(state.euclid_library)
        if idx >= 1 and idx <= #updated then
          updated[idx].name = normalize_pattern_name(state.euclid_pattern_name_edit, idx)
          state.euclid_library = updated
          selected_pattern_index = idx
          edata.selected_preset = idx
          euclid_save(parent, edata)
          euclid_save_library(updated)
        end
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end

    if state.euclid_pattern_delete_popup_open then
      r.ImGui_OpenPopup(ctx, "Delete Euclid preset##tk_euclid_pattern_delete_popup")
      state.euclid_pattern_delete_popup_open = false
    end
    if r.ImGui_BeginPopupModal(ctx, "Delete Euclid preset##tk_euclid_pattern_delete_popup", true, r.ImGui_WindowFlags_AlwaysAutoResize()) then
      local delete_name = tostring(state.euclid_pattern_delete_name or "")
      if delete_name == "" then
        delete_name = "this preset"
      end
      r.ImGui_Text(ctx, "Delete preset: " .. delete_name .. "?")
      if r.ImGui_Button(ctx, "Cancel##tk_euclid_pattern_delete_cancel", 90, 0) then
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_SameLine(ctx, 0, 6)
      if r.ImGui_Button(ctx, "Delete##tk_euclid_pattern_delete_apply", 90, 0) then
        local idx = math.floor(tonumber(state.euclid_pattern_delete_target) or 0)
        local updated = euclid_normalize_library(state.euclid_library)
        if idx >= 1 and idx <= #updated then
          table.remove(updated, idx)
          state.euclid_library = updated
          if #updated == 0 then
            selected_pattern_index = 0
            edata.selected_preset = 0
            state.euclid_pattern_name_edit = ""
            state.euclid_pattern_name_target = 0
          else
            local next_idx = clamp(idx, 1, #updated)
            selected_pattern_index = next_idx
            edata.selected_preset = next_idx
            state.euclid_pattern_name_edit = normalize_pattern_name(updated[next_idx] and updated[next_idx].name, next_idx)
            state.euclid_pattern_name_target = next_idx
          end
          euclid_save(parent, edata)
          euclid_save_library(updated)
        end
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end
    r.ImGui_EndChild(ctx)
  end
end

M.draw_euclid = draw_euclid

return M
