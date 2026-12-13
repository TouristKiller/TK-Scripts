-- Writing a pattern or a song to MIDI items.

local r = reaper
local Lane = require("core.lane")
local Drum = require("core.drum")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local GRV = require("core.seq.grooves")
local LaneOptions = require("core.seq.lane_options")
local Tracks = require("core.seq.tracks")
local Params = require("core.seq.rs5k_params")
local PadBase = require("core.seq.pad_base")
local Patterns = require("core.seq.patterns")

local M = {}

local BASE_NOTE = Const.BASE_NOTE
local DEFAULT_STEP_VELOCITY = Const.DEFAULT_STEP_VELOCITY
local GRID_SLOTS = Const.GRID_SLOTS
local PATTERN_SLOTS = Const.PATTERN_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local parse_param_display_number = Util.parse_param_display_number
local qn_to_time = Util.qn_to_time
local table_step_value = Util.table_step_value
local time_to_qn = Util.time_to_qn
local track_guid = Util.track_guid
local echo_velocity_for_index = LaneOptions.echo_velocity_for_index
local lane_direction_step = LaneOptions.lane_direction_step
local lane_echo_interval_steps = LaneOptions.lane_echo_interval_steps
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local normalize_lane_echo_count = LaneOptions.normalize_lane_echo_count
local normalize_lane_echo_mode = LaneOptions.normalize_lane_echo_mode
local normalize_lane_echo_step = LaneOptions.normalize_lane_echo_step
local normalize_lane_speed = LaneOptions.normalize_lane_speed
local seq_step_pitch = LaneOptions.seq_step_pitch
local collect_lane_tracks = Tracks.collect_lane_tracks
local track_note_for_export = Tracks.track_note_for_export
local rs5k_obeys_note_off = Params.rs5k_obeys_note_off
local rs5k_pitch_param_cache = Params.rs5k_pitch_param_cache
local set_rs5k_attack_ms = Params.set_rs5k_attack_ms
local set_rs5k_pan_percent = Params.set_rs5k_pan_percent
local set_rs5k_release_ms = Params.set_rs5k_release_ms
local set_rs5k_volume_db = Params.set_rs5k_volume_db
local ensure_lane_step_params = Patterns.ensure_lane_step_params
local resolve_slot_sequence_for_export = Patterns.resolve_slot_sequence_for_export
local sanitize_sequence = Patterns.sanitize_sequence

local function export_sequence_to_midi(track, seq, opts)
  if not track then return false, 0 end
  opts = type(opts) == "table" and opts or nil
  local song_mode = opts and opts.song_mode == true
  local current_slot = clamp(math.floor(tonumber(opts and opts.current_slot) or 1), 1, PATTERN_SLOTS)
  local section_repeat_count = math.max(1, math.floor(tonumber(opts and opts.section_repeat_count) or 1))
  local section_plan = {}

  local function build_lane_events(section_seq, lane, section_steps, rs5k_note_off, base_pitch, use_pitch_as_note_offset, phase, round)
    local cfg = section_seq.lane_settings and section_seq.lane_settings[lane] or { mode = "gate", cycle_steps = section_steps, speed = 1, direction = "fw", retrigger = true }
    ensure_lane_step_params(cfg, section_steps, DEFAULT_STEP_VELOCITY)
    if cfg.muted == true then
      return {}, phase
    end
    local mode = tostring(cfg.mode or "gate")
    if mode ~= "gate" and mode ~= "oneshot" then
      mode = "gate"
    end
    local echo_enabled = cfg.echo_enabled == true
    local echo_count = normalize_lane_echo_count(cfg.echo_count)
    local echo_vel_mode = normalize_lane_echo_mode(cfg.echo_vel_mode)
    local echo_vel_step = normalize_lane_echo_step(cfg.echo_vel_step)
    local echo_interval_steps = lane_echo_interval_steps(cfg.echo_rate)
    local cycle_steps = clamp(math.floor(tonumber(cfg.cycle_steps) or section_steps), 1, section_steps)
    local lane_speed = normalize_lane_speed(cfg.speed)
    local direction = normalize_lane_direction(cfg.direction)
    local lane_period_steps = (section_steps / cycle_steps) / lane_speed
    local step_epsilon = 1e-7
    local events = {}
    local triggers = {}
    local step_mode_mask = LaneOptions.normalize_step_mode_mask(cfg.step_mode_mask)
    -- The groove has to be applied here as well as in the engine, or the export
    -- becomes the one place it goes missing: you would hear a shuffle, write it
    -- out, and get a straight pattern back with nothing on screen to say why.
    local grv_name, grv_amount = GRV.resolve(section_seq, cfg)
    local grv_groove = grv_amount > 0 and GRV.get(grv_name) or nil

    -- As in the plug-in: which round of the pattern this is decides about a fill,
    -- and a player is at most a quarter of a step off.
    local fill_every = math.floor(tonumber(section_seq.fill_every) or 0)
    local in_fill = fill_every > 0 and (round or 0) % fill_every == fill_every - 1
    local loose = cfg.tight ~= true
    local hum_time = loose and tonumber(section_seq.humanize_time) or 0
    local hum_vel = loose and tonumber(section_seq.humanize_vel) or 0
    local function off() return math.random() + math.random() - 1 end

    local lane_tick = math.max(0, math.floor(tonumber(phase and phase.tick_index) or 0))
    local lane_step_start = tonumber(phase and phase.next_step_start) or 0
    while lane_step_start < (section_steps - step_epsilon) do
      local lane_step = lane_direction_step(cycle_steps, direction, lane_tick)
      local cycle_index = math.floor(lane_tick / math.max(1, cycle_steps))
      if LaneOptions.step_mode_mask_allows(step_mode_mask, cycle_index) and section_seq.pattern and section_seq.pattern[lane] and section_seq.pattern[lane][lane_step] == 1
          and LaneOptions.plays_now(table_step_value(cfg.step_when, lane_step, 0), cycle_index, in_fill) then
        local step_vel = clamp(math.floor(tonumber(table_step_value(cfg.step_velocity, lane_step, 100)) or 100), 1, 127)
        local step_gate = clamp(math.floor(tonumber(table_step_value(cfg.step_gate, lane_step, 100)) or 100), 1, 100)
        local step_len = clamp(math.floor(tonumber(table_step_value(cfg.step_length, lane_step, 1)) or 1), 1, section_steps)
        local step_substeps = clamp(math.floor(tonumber(table_step_value(cfg.step_substeps, lane_step, 1)) or 1), 1, 8)
        local step_prob = clamp(math.floor(tonumber(table_step_value(cfg.step_probability, lane_step, 100)) or 100), 0, 100)
        local chance_ok = step_prob >= 100 or (step_prob > 0 and (math.random() * 100) <= step_prob)
        if chance_ok then
          -- One shifted start, from which substeps, echoes and the gate end all
          -- follow -- the same shape the engine has, where everything hangs off
          -- a single time. The grid position itself is untouched, so the next
          -- step still comes when it should.
          --
          -- A fraction of a LANE step, matching the engine: a lane at half speed
          -- swings by proportionally more, and the feel stays the feel.
          local grv_start = lane_step_start
          if grv_groove then
            grv_start = grv_start + GRV.lib.step_offset(grv_groove, lane_step, grv_amount) * lane_period_steps
            -- A pushed note on the first step would land before the item, where
            -- REAPER cannot put it. It sits on the boundary instead: one note
            -- per section, and the alternative is losing it.
            if grv_start < 0 then grv_start = 0 end
            step_vel = clamp(math.floor(step_vel * GRV.lib.step_velocity(grv_groove, lane_step, grv_amount) + 0.5), 1, 127)
          end
          if hum_time > 0 then grv_start = math.max(0, grv_start + off() * hum_time * 0.25) end
          if hum_vel > 0 then step_vel = clamp(math.floor(step_vel + off() * hum_vel * 40 + 0.5), 1, 127) end
          local sub_period_steps = lane_period_steps / step_substeps
          local gate_steps = step_substeps > 1 and (sub_period_steps * (step_gate / 100)) or (step_len * (step_gate / 100))
          local pitch_offset = seq_step_pitch(cfg, lane, lane_step)
          -- Carried on the event so the export can put them on an envelope.
          -- The engine applies these to the sampler live; without them here an
          -- exported pattern is silent about pan and volume entirely.
          local pan_value = clamp(math.floor(tonumber(table_step_value(cfg.step_pan, lane_step, 0)) or 0), -100, 100)
          local volume_value = clamp(math.floor(tonumber(table_step_value(cfg.step_volume, lane_step, 0)) or 0), -24, 6)
          -- Per LANE in practice rather than per step -- only the Euclid page
          -- offers them, and it writes one value to every step -- but carried
          -- per event anyway, so the export does not have to care which.
          local attack_value = clamp(math.floor(tonumber(table_step_value(cfg.step_attack, lane_step, 0)) or 0), 0, 2000)
          local filter_value = tonumber(table_step_value(cfg.step_filter, lane_step, 0)) or 0
          local release_value = clamp(math.floor(tonumber(table_step_value(cfg.step_release, lane_step, 0)) or 0), 0, 2000)
          if gate_steps <= 0 then
            gate_steps = math.min(1, sub_period_steps)
          end

          for sub_idx = 1, step_substeps do
            local start_steps = grv_start + ((sub_idx - 1) * sub_period_steps)
            if start_steps < (section_steps - step_epsilon) then
              if (not rs5k_note_off) or mode == "oneshot" then
                triggers[#triggers + 1] = {
                  start_steps = start_steps,
                  vel = step_vel,
                  pitch = clamp(base_pitch + (use_pitch_as_note_offset and pitch_offset or 0), 0, 127),
                  pitch_offset = pitch_offset,
                  pan = pan_value,
                  volume = volume_value,
                  attack = attack_value,
                  release = release_value,
                  filter = filter_value,
                }
              else
                local end_steps = start_steps + gate_steps
                if end_steps > section_steps then end_steps = section_steps end
                events[#events + 1] = {
                  start_steps = start_steps,
                  end_steps = end_steps,
                  vel = step_vel,
                  pitch = clamp(base_pitch + (use_pitch_as_note_offset and pitch_offset or 0), 0, 127),
                  pitch_offset = pitch_offset,
                  pan = pan_value,
                  volume = volume_value,
                  attack = attack_value,
                  release = release_value,
                  filter = filter_value,
                }
              end
            end
          end

          if echo_enabled then
            for echo_idx = 1, echo_count do
              local echo_start = grv_start + (echo_idx * echo_interval_steps)
              if echo_start < (section_steps - step_epsilon) then
                local echo_vel = echo_velocity_for_index(step_vel, echo_idx, echo_vel_mode, echo_vel_step)
                if (not rs5k_note_off) or mode == "oneshot" then
                  triggers[#triggers + 1] = {
                    start_steps = echo_start,
                    vel = echo_vel,
                    pitch = clamp(base_pitch + (use_pitch_as_note_offset and pitch_offset or 0), 0, 127),
                    pitch_offset = pitch_offset,
                  pan = pan_value,
                  volume = volume_value,
                  attack = attack_value,
                  release = release_value,
                  filter = filter_value,
                  }
                else
                  local echo_end = echo_start + gate_steps
                  if echo_end > section_steps then echo_end = section_steps end
                  events[#events + 1] = {
                    start_steps = echo_start,
                    end_steps = echo_end,
                    vel = echo_vel,
                    pitch = clamp(base_pitch + (use_pitch_as_note_offset and pitch_offset or 0), 0, 127),
                    pitch_offset = pitch_offset,
                  pan = pan_value,
                  volume = volume_value,
                  attack = attack_value,
                  release = release_value,
                  filter = filter_value,
                  }
                end
              end
            end
          end
        end
      end
      lane_tick = lane_tick + 1
      lane_step_start = lane_step_start + lane_period_steps
    end

    -- One-shot: a note runs until the next hit on this lane, because that is
    -- exactly what the engine does. It schedules no note-off of its own
    -- (act_off = 0), so the sounding voice is only cut when the NEXT hit sends
    -- its note-off first. A shorter note would cut the sample early wherever
    -- the sampler obeys note-offs; a longer one cannot exist.
    if #triggers > 0 then
      table.sort(triggers, function(a, b) return a.start_steps < b.start_steps end)
      for i = 1, #triggers do
        local cur = triggers[i]
        local nxt = triggers[i + 1]
        local end_steps = nxt and nxt.start_steps or section_steps
        if end_steps <= cur.start_steps then
          end_steps = cur.start_steps + (1 / 64)
        end
        events[#events + 1] = {
          start_steps = cur.start_steps,
          end_steps = math.min(end_steps, section_steps),
          vel = cur.vel,
          pitch = cur.pitch,
          pitch_offset = cur.pitch_offset,
          pan = cur.pan,
          volume = cur.volume,
          attack = cur.attack,
          release = cur.release,
          filter = cur.filter,
        }
      end
    end

    -- Every hit gets its own note-on, always, because that is what the engine
    -- does: it sends a note-off and then a note-on for every step it plays,
    -- unconditionally. Without this a gate of 100%, a swung note pulled early,
    -- or the one-shot stitching above all produce notes that touch at the same
    -- pitch -- and a touching pair articulates once, not twice.
    Lane.separate_notes(events, 1 / 64)

    local next_step_start = lane_step_start - section_steps
    if math.abs(next_step_start) < step_epsilon then
      next_step_start = 0
    end

    return events, {
      tick_index = lane_tick,
      next_step_start = next_step_start,
    }
  end

  local function pitch_norm_for_semitones(track_ref, fx_ref, pitch_idx_ref, semitones)
    if not track_ref or fx_ref == nil or fx_ref < 0 or pitch_idx_ref == nil or pitch_idx_ref < 0 then return nil end
    -- On top of the pad's own pitch, as in playback.
    local semis = (tonumber(semitones) or 0) + PadBase.get(track_ref, fx_ref, "pitch")

    local display_min, display_max = nil, nil
    if r.TrackFX_FormatParamValueNormalized then
      local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track_ref, fx_ref, pitch_idx_ref, 0, "")
      local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track_ref, fx_ref, pitch_idx_ref, 1, "")
      local n0 = ok0 and parse_param_display_number(txt0) or nil
      local n1 = ok1 and parse_param_display_number(txt1) or nil
      if n0 and n1 and n1 > n0 + 0.000001 then
        display_min, display_max = n0, n1
      end
    end

    if display_min and display_max then
      local target = clamp(semis, display_min, display_max)
      return clamp((target - display_min) / (display_max - display_min), 0, 1)
    end

    if not r.TrackFX_GetParamEx then return nil end
    local _, min_v, max_v = r.TrackFX_GetParamEx(track_ref, fx_ref, pitch_idx_ref)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return nil end
    local target = clamp(semis, min_num, max_num)
    return clamp((target - min_num) / (max_num - min_num), 0, 1)
  end

  if song_mode then
    local slots = type(seq.song_slots) == "table" and seq.song_slots or {}
    for song_slot = 1, 8 do
      local entry = slots[song_slot]
      local page = type(entry) == "table" and clamp(math.floor(tonumber(entry.page) or 0), 0, PATTERN_SLOTS) or 0
      local repeats = type(entry) == "table" and clamp(math.floor(tonumber(entry.repeats) or 1), 1, 8) or 1
      if page > 0 then
        local page_seq = resolve_slot_sequence_for_export(opts and opts.state, opts and opts.guid, opts and opts.patterns, opts and opts.selected_pattern_index, page, seq, current_slot, seq)
        local page_steps = clamp(math.floor(tonumber(page_seq.steps) or STEPS_PER_BAR), 4, STEPS_PER_BAR * 4)
        for _ = 1, repeats do
          section_plan[#section_plan + 1] = {
            seq = page_seq,
            steps = page_steps,
            page = page,
          }
        end
      end
    end
  end

  if #section_plan == 0 then
    local fallback_seq = song_mode
      and resolve_slot_sequence_for_export(opts and opts.state, opts and opts.guid, opts and opts.patterns, opts and opts.selected_pattern_index, current_slot, seq, current_slot, seq)
      or sanitize_sequence(seq)
    local fallback_steps = clamp(math.floor(tonumber(fallback_seq.steps) or STEPS_PER_BAR), 4, STEPS_PER_BAR * 4)
    for _ = 1, section_repeat_count do
      section_plan[#section_plan + 1] = {
        seq = fallback_seq,
        steps = fallback_steps,
      }
    end
  end

  local total_steps = 0
  for i = 1, #section_plan do
    total_steps = total_steps + section_plan[i].steps
  end
  if total_steps <= 0 then
    total_steps = STEPS_PER_BAR
  end

  local step_cursor = 0
  for i = 1, #section_plan do
    -- Playing, another page starts every lane over; the same one again goes on.
    local before = section_plan[i - 1]
    section_plan[i].round = before and before.page == section_plan[i].page and before.round + 1 or 0
    section_plan[i].start_steps = step_cursor
    step_cursor = step_cursor + section_plan[i].steps
  end

  local lane_tracks = (opts and opts.lane_tracks) or collect_lane_tracks(track)
  if #lane_tracks == 0 then return false, 0 end
  local cursor_time = (r.GetCursorPositionEx and r.GetCursorPositionEx(0)) or r.GetCursorPosition()
  local start_qn = time_to_qn(cursor_time)

  local inserted = 0

  -- A container rack's lanes all live on one track, so they share one item per
  -- section instead of getting one each. Without this the export would stack
  -- sixteen items on top of each other -- which plays correctly and is
  -- unreadable, and unreadable is the whole thing an export is for.
  --
  -- Keyed by section rather than by lane, and created by whichever lane reaches
  -- the section first.
  local rack_items = (Lane.style(lane_tracks) ~= "tracks") and {} or nil

  -- The same goes for the pads of a folder rack that play through the drum
  -- engine: that sits on the rack's bus, so that is where their notes belong. A
  -- pad with a sampler of its own in such a rack keeps its own item.
  local drum_bus = not rack_items and Drum.folder_bus(track) or nil
  local drum_items = drum_bus and {} or nil

  for lane = 1, GRID_SLOTS do
    local lane_track = lane_tracks[lane]
    if lane_track then
      -- The pad first, then its note: in a container rack the track alone
      -- cannot say which of sixteen pads this lane is.
      local lane_fx = Lane.fx(lane_tracks, lane)
      local drum_pad = Drum.pad(lane_fx)
      local shared_items = rack_items or (drum_pad and drum_items) or nil
      local item_track = drum_pad and drum_bus or lane_track
      local mapped_pitch = Lane.note(lane_tracks, lane, BASE_NOTE + (lane - 1))
      local base_pitch = Lane.style(lane_tracks) == "external" and mapped_pitch or track_note_for_export(lane_track, mapped_pitch, lane_fx)
      -- Whether this pad's sampler obeys note-offs at all, which is what
      -- decides whether a note length means anything.
      --
      -- Written out rather than chained. `a and b or true` cannot return false:
      -- a false answer falls straight through to the `or` and comes back true.
      -- So this test never did anything, and the export wrote gate lengths for
      -- every pad -- including ones that ignore note-offs, where a length is
      -- meaningless at the time and starts cutting samples the moment someone
      -- turns Note-off on. True when the pad cannot be read at all, which is
      -- what the chain was reaching for.
      local rs5k_note_off = true
      if lane_track and lane_fx >= 0 then
        rs5k_note_off = rs5k_obeys_note_off(lane_track, lane_fx)
      end
      -- (a pad of the drum engine has its step's values sent along with the note)
      local use_pitch_as_note_offset = not drum_pad
      local lane_pitch_env = nil
      -- Pan and volume travel the same way pitch does. Without them a step's
      -- pan and volume can be programmed and heard and then do nothing at all
      -- in an exported pattern: they live on the sampler, and a MIDI note
      -- cannot carry them.
      local lane_pan_env, lane_volume_env = nil, nil
      local lane_attack_env, lane_release_env = nil, nil
      local lane_pitch_param_idx = nil
      local inserted_pitch_points = false
      if lane_track and lane_fx >= 0 and not drum_pad and r.GetFXEnvelope and r.InsertEnvelopePoint then
        local key = (track_guid(lane_track) or tostring(lane_track)) .. "#" .. tostring(lane_fx)
        local cached_pitch_idx = rs5k_pitch_param_cache[key]
        if cached_pitch_idx == nil or cached_pitch_idx < 0 then
          cached_pitch_idx = -1
          if r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
            local pcount = r.TrackFX_GetNumParams(lane_track, lane_fx)
            for pi = 0, (pcount or 0) - 1 do
              local ok, pname = r.TrackFX_GetParamName(lane_track, lane_fx, pi, "")
              local lower = ok and pname and tostring(pname):lower() or ""
              if lower:find("pitch adjust", 1, true) or lower:find("pitch offset", 1, true) then
                cached_pitch_idx = pi
                break
              end
            end
            if cached_pitch_idx < 0 then
              for pi = 0, (pcount or 0) - 1 do
                local ok, pname = r.TrackFX_GetParamName(lane_track, lane_fx, pi, "")
                local lower = ok and pname and tostring(pname):lower() or ""
                if lower == "pitch" or lower:find("coarse", 1, true) then
                  cached_pitch_idx = pi
                  break
                end
              end
            end
          end
          if cached_pitch_idx >= 0 then
            rs5k_pitch_param_cache[key] = cached_pitch_idx
          else
            rs5k_pitch_param_cache[key] = nil
          end
        end
        lane_pitch_param_idx = cached_pitch_idx
        local base_norm = pitch_norm_for_semitones(lane_track, lane_fx, lane_pitch_param_idx, 0)
        if base_norm ~= nil and lane_pitch_param_idx ~= nil and lane_pitch_param_idx >= 0 then
          use_pitch_as_note_offset = false
        end
      end
      local lane_phase = { tick_index = 0, next_step_start = 0 }

      for section_idx = 1, #section_plan do
        local section = section_plan[section_idx]
        local section_start_qn = start_qn + ((section.start_steps or 0) / 4)
        local section_end_qn = section_start_qn + (section.steps / 4)
        local section_start_time = qn_to_time(section_start_qn)
        local section_end_time = qn_to_time(section_end_qn)
        if not section_start_time then section_start_time = cursor_time end
        if not section_end_time or section_end_time <= section_start_time then
          section_end_time = section_start_time + 1.0
        end

        local sec_item = shared_items and shared_items[section_idx] or nil
        if not sec_item then
          sec_item = r.CreateNewMIDIItemInProj(item_track, section_start_time, section_end_time, false)
          if shared_items then shared_items[section_idx] = sec_item end
        end
        if sec_item then
          local take = r.GetActiveTake(sec_item)
          if take and r.TakeIsMIDI(take) then
            if section.round == 0 then lane_phase = { tick_index = 0, next_step_start = 0 } end
            local events, next_phase = build_lane_events(section.seq, lane, section.steps, rs5k_note_off, base_pitch, use_pitch_as_note_offset, lane_phase, section.round)
            lane_phase = next_phase or lane_phase
            local inserted_lane = 0
            for _, ev in ipairs(events) do
              local note_start_qn = section_start_qn + (ev.start_steps / 4)
              local note_end_qn = section_start_qn + (ev.end_steps / 4)
              if note_end_qn <= note_start_qn then
                note_end_qn = note_start_qn + (1 / 64)
              end
              local note_start_time = qn_to_time(note_start_qn)
              local note_end_time = qn_to_time(note_end_qn)
              local start_ppq = r.MIDI_GetPPQPosFromProjTime(take, note_start_time)
              local end_ppq = r.MIDI_GetPPQPosFromProjTime(take, note_end_time)
              if end_ppq <= start_ppq then
                end_ppq = start_ppq + 1
              end
              if drum_pad then
                local values = Drum.step_values(lane_track, lane_fx, {
                  pitch = clamp(math.floor(tonumber(ev.pitch_offset) or 0), -24, 24),
                  pan = ev.pan, volume = ev.volume, attack = ev.attack, release = ev.release, filter = ev.filter,
                })
                for k, kind in ipairs(Drum.STEP) do
                  if values[kind] ~= Drum.NEUTRAL[kind] then
                    r.MIDI_InsertCC(take, false, false, start_ppq, 0xB0, drum_pad - 1, Drum.FIRST_CC + k - 1, values[kind])
                  end
                end
              end
              local ok = r.MIDI_InsertNote(take, false, false, start_ppq, end_ppq, 0, ev.pitch or base_pitch, ev.vel, true)
              if ok then
                inserted_lane = inserted_lane + 1
                inserted = inserted + 1
                if lane_pitch_param_idx and lane_pitch_param_idx >= 0 and r.InsertEnvelopePoint then
                  local semis = clamp(math.floor(tonumber(ev.pitch_offset) or 0), -24, 24)
                  -- A step with NO offset writes its point too, once the
                  -- envelope exists. An envelope holds its last value until the
                  -- next point, so skipping the zeros meant one step at -18 sent
                  -- every step after it down with it -- right to the end of the
                  -- pattern, where the single reset point sat.
                  --
                  -- This is what playback has always done: set_rs5k_pitch_semitones
                  -- is called for every step it triggers, zero included. The export
                  -- was the one that disagreed, so an exported pattern did not
                  -- sound like the one you had just been listening to.
                  --
                  -- Still nothing until the first real offset, so a lane that
                  -- never touches pitch does not get an envelope it has no use
                  -- for.
                  if (semis ~= 0 or lane_pitch_env) and note_start_time then
                    if not lane_pitch_env then
                      lane_pitch_env = r.GetFXEnvelope(lane_track, lane_fx, lane_pitch_param_idx, true)
                    end
                    if lane_pitch_env then
                      local norm = pitch_norm_for_semitones(lane_track, lane_fx, lane_pitch_param_idx, semis)
                      if norm ~= nil then
                        r.InsertEnvelopePoint(lane_pitch_env, note_start_time, norm, 1, 0, false, true)
                        inserted_pitch_points = true
                      end
                    end
                  end
                end

                -- Pan and volume, on the same rule as pitch: nothing until the
                -- first step that asks for something, and from then on a point
                -- per note so a step back at centre actually returns there.
                --
                -- The value comes from the same code that sets it live, asked
                -- not to write -- working the number out a second time here is
                -- how the live sound and the exported one would drift apart.
                if not drum_pad and note_start_time and r.InsertEnvelopePoint and r.GetFXEnvelope then
                  local pan_v = clamp(math.floor(tonumber(ev.pan) or 0), -100, 100)
                  if pan_v ~= 0 or lane_pan_env then
                    local ok_pan, pan_idx, pan_norm = set_rs5k_pan_percent(lane_track, lane_fx, pan_v, true)
                    if ok_pan and pan_idx and pan_idx >= 0 and pan_norm then
                      if not lane_pan_env then
                        lane_pan_env = r.GetFXEnvelope(lane_track, lane_fx, pan_idx, true)
                      end
                      if lane_pan_env then
                        r.InsertEnvelopePoint(lane_pan_env, note_start_time, pan_norm, 1, 0, false, true)
                      end
                    end
                  end

                  local vol_v = clamp(math.floor(tonumber(ev.volume) or 0), -24, 6)
                  if vol_v ~= 0 or lane_volume_env then
                    local ok_vol, vol_idx, vol_norm = set_rs5k_volume_db(lane_track, lane_fx, vol_v, true)
                    if ok_vol and vol_idx and vol_idx >= 0 and vol_norm then
                      if not lane_volume_env then
                        lane_volume_env = r.GetFXEnvelope(lane_track, lane_fx, vol_idx, true)
                      end
                      if lane_volume_env then
                        r.InsertEnvelopePoint(lane_volume_env, note_start_time, vol_norm, 1, 0, false, true)
                      end
                    end
                  end

                  -- Attack and release. Set on the Euclid page and applied live
                  -- on every step, so without this an exported Euclid pattern
                  -- lost the shape it was written with -- and stopping the
                  -- sequencer wiped it from the sampler too.
                  local atk_v = clamp(math.floor(tonumber(ev.attack) or 0), 0, 2000)
                  if atk_v ~= 0 or lane_attack_env then
                    local ok_atk, atk_idx, atk_norm = set_rs5k_attack_ms(lane_track, lane_fx, atk_v, true)
                    if ok_atk and atk_idx and atk_idx >= 0 and atk_norm then
                      if not lane_attack_env then
                        lane_attack_env = r.GetFXEnvelope(lane_track, lane_fx, atk_idx, true)
                      end
                      if lane_attack_env then
                        r.InsertEnvelopePoint(lane_attack_env, note_start_time, atk_norm, 1, 0, false, true)
                      end
                    end
                  end

                  local rel_v = clamp(math.floor(tonumber(ev.release) or 0), 0, 2000)
                  if rel_v ~= 0 or lane_release_env then
                    local ok_rel, rel_idx, rel_norm = set_rs5k_release_ms(lane_track, lane_fx, rel_v, true)
                    if ok_rel and rel_idx and rel_idx >= 0 and rel_norm then
                      if not lane_release_env then
                        lane_release_env = r.GetFXEnvelope(lane_track, lane_fx, rel_idx, true)
                      end
                      if lane_release_env then
                        r.InsertEnvelopePoint(lane_release_env, note_start_time, rel_norm, 1, 0, false, true)
                      end
                    end
                  end
                end
              end
            end
            if inserted_lane > 0 then
              r.MIDI_Sort(take)
            elseif not shared_items then
              r.DeleteTrackMediaItem(item_track, sec_item)
            end
            -- A shared item is not thrown away by the first lane that had
            -- nothing to add to it: fifteen others still have their turn. The
            -- ones that stay empty are cleared up after the loop.
          elseif not shared_items then
            r.DeleteTrackMediaItem(item_track, sec_item)
          end
        end
      end
      if lane_pitch_env and inserted_pitch_points and r.InsertEnvelopePoint and r.Envelope_SortPoints then
        local final_qn = start_qn + (total_steps / 4)
        local final_time = qn_to_time(final_qn)
        local reset_norm = pitch_norm_for_semitones(lane_track, lane_fx, lane_pitch_param_idx, 0)
        if final_time and reset_norm ~= nil then
          r.InsertEnvelopePoint(lane_pitch_env, final_time, reset_norm, 1, 0, false, true)
        end
        r.Envelope_SortPoints(lane_pitch_env)
      end

      -- Back to neutral after the pattern, so the rack is not left panned or
      -- turned down by a kit you exported an hour ago.
      if r.InsertEnvelopePoint and r.Envelope_SortPoints then
        local final_time = qn_to_time(start_qn + (total_steps / 4))
        if lane_pan_env and final_time then
          local _, _, pan_zero = set_rs5k_pan_percent(lane_track, lane_fx, 0, true)
          if pan_zero then r.InsertEnvelopePoint(lane_pan_env, final_time, pan_zero, 1, 0, false, true) end
          r.Envelope_SortPoints(lane_pan_env)
        end
        if lane_volume_env and final_time then
          local _, _, vol_zero = set_rs5k_volume_db(lane_track, lane_fx, 0, true)
          if vol_zero then r.InsertEnvelopePoint(lane_volume_env, final_time, vol_zero, 1, 0, false, true) end
          r.Envelope_SortPoints(lane_volume_env)
        end
        if lane_attack_env and final_time then
          local _, _, atk_zero = set_rs5k_attack_ms(lane_track, lane_fx, 0, true)
          if atk_zero then r.InsertEnvelopePoint(lane_attack_env, final_time, atk_zero, 1, 0, false, true) end
          r.Envelope_SortPoints(lane_attack_env)
        end
        if lane_release_env and final_time then
          local _, _, rel_zero = set_rs5k_release_ms(lane_track, lane_fx, 0, true)
          if rel_zero then r.InsertEnvelopePoint(lane_release_env, final_time, rel_zero, 1, 0, false, true) end
          r.Envelope_SortPoints(lane_release_env)
        end
      end
    end
  end

  -- Sections that no lane played leave an empty item behind, which a folder
  -- rack deletes as it goes. A shared one can only be judged once every lane
  -- has had its turn.
  for _, kept in ipairs({ { rack_items, lane_tracks[1] }, { drum_items, drum_bus } }) do
    for _, item in pairs(kept[1] or {}) do
      local take = item and r.GetActiveTake(item)
      local notes = 0
      if take and r.MIDI_CountEvts then
        notes = select(2, r.MIDI_CountEvts(take)) or 0
      end
      if item and notes == 0 and r.DeleteTrackMediaItem then
        r.DeleteTrackMediaItem(kept[2], item)
      end
    end
  end

  return true, inserted
end

M.export_sequence_to_midi = export_sequence_to_midi

return M
