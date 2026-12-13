-- Starting, stopping and following playback. Timing itself is the JSFX engine's;
-- this decides what it plays and keeps the pads' parameters in step with it.

local r = reaper
local SeqBus = require("core.seq_bus")
local Lane = require("core.lane")
local Drum = require("core.drum")
local VSTi = require("core.vsti_output")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local LaneOptions = require("core.seq.lane_options")
local Tracks = require("core.seq.tracks")
local Params = require("core.seq.rs5k_params")
local Engine = require("core.seq.engine")

local M = {}

local BASE_NOTE = Const.BASE_NOTE
local DEFAULT_STEP_VELOCITY = Const.DEFAULT_STEP_VELOCITY
local GRID_SLOTS = Const.GRID_SLOTS
local PATTERN_SLOTS = Const.PATTERN_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local track_guid = Util.track_guid
local table_step_value = Util.table_step_value
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local seq_step_pitch = LaneOptions.seq_step_pitch
local collect_lane_tracks = Tracks.collect_lane_tracks
local set_rs5k_attack_ms = Params.set_rs5k_attack_ms
local set_rs5k_pan_percent = Params.set_rs5k_pan_percent
local set_rs5k_pitch_semitones = Params.set_rs5k_pitch_semitones
local set_rs5k_release_ms = Params.set_rs5k_release_ms
local set_rs5k_volume_db = Params.set_rs5k_volume_db
local G_ALIVE = Engine.G_ALIVE
local G_NOTES = Engine.G_NOTES
local G_PH = Engine.G_PH
local engine_bump_restart = Engine.engine_bump_restart
local engine_deactivate = Engine.engine_deactivate
local engine_ensure_attached = Engine.engine_ensure_attached
local engine_ensure_bus = Engine.engine_ensure_bus
local engine_id_for = Engine.engine_id_for
local engine_read_lane_step = Engine.engine_read_lane_step
local engine_write_globals = Engine.engine_write_globals
local engine_write_pattern = Engine.engine_write_pattern

local function send_note_off(note)
  if not r.StuffMIDIMessage then return false end
  local ok1 = pcall(r.StuffMIDIMessage, 0, 0x80, note, 0)
  local ok2 = pcall(r.StuffMIDIMessage, 0, 0x90, note, 0)
  return ok1 or ok2
end

local function send_note_on(note, vel)
  if not r.StuffMIDIMessage then return false end
  local ok = pcall(r.StuffMIDIMessage, 0, 0x90, note, vel)
  return ok == true
end

local function stop_notes(state)
  if not r.StuffMIDIMessage then return end
  for _, entry in pairs(state.active_notes or {}) do
    if entry and entry.note then
      send_note_off(entry.note)
    end
  end
  for note, _ in pairs(state.preview_note_offs or {}) do
    send_note_off(note)
  end
  state.active_notes = {}
  state.preview_note_offs = {}
end

-- The rack a beat was started on, wherever the selection has gone since. The
-- track is remembered, but only trusted while it is still that track.
local function host_by_guid(state, guid)
  if not guid or guid == "" then return nil end
  local track = state.host_track
  if track and r.ValidatePtr2 and r.ValidatePtr2(0, track, "MediaTrack*") and track_guid(track) == guid then
    return track
  end
  track = VSTi.find_track(guid)
  state.host_track = track
  return track
end

local function start_playback(state, guid, song_mode, parent)
  state.playing = true
  state.song_mode = song_mode == true
  state.current_guid = guid
  state.last_trigger_at_by_guid = state.last_trigger_at_by_guid or {}
  state.last_trigger_at_by_guid[guid] = {}
  state.last_step = nil
  state.lane_clocks = {}
  state.pending_events = {}
  state.lane_play_steps = {}
  state.lane_applied_step = {}
  state.lane_applied_step_init = {}
  state.engine_restart_pending = true
  local now = r.time_precise and r.time_precise() or os.clock()
  state.started_at = now
  state.song_page_started_at = now
  if parent then
    local lane_tracks = collect_lane_tracks(parent)
    for lane = 1, #lane_tracks do
      local lane_track = lane_tracks[lane]
      local lane_fx = lane_track and Lane.fx(lane_tracks, lane) or -1
      if lane_track and lane_fx >= 0 then
        Params.set_rs5k_pitch_envelope_active(lane_track, lane_fx, false)
        local _, pan_idx = set_rs5k_pan_percent(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, pan_idx, false)
        local _, vol_idx = set_rs5k_volume_db(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, vol_idx, false)
        local _, atk_idx = set_rs5k_attack_ms(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, atk_idx, false)
        local _, rel_idx = set_rs5k_release_ms(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, rel_idx, false)
      end
    end
  end
end

-- `parent` is only a fallback. The pads to put back are the ones that were
-- played, and by now another rack may be selected -- or none.
local function stop_playback(state, parent)
  if state.playing then
    parent = host_by_guid(state, state.current_guid) or parent
  end
  state.playing = false
  state.song_mode = false
  state.song_playhead = nil
  state.last_step = nil
  state.song_page_started_at = nil
  state.lane_clocks = {}
  state.pending_events = {}
  state.lane_play_steps = {}
  state.lane_applied_step = {}
  state.lane_applied_step_init = {}
  engine_deactivate()
  stop_notes(state)
  if parent then
    local lane_tracks = collect_lane_tracks(parent)
    for lane = 1, #lane_tracks do
      local lane_track = lane_tracks[lane]
      local lane_fx = lane_track and Lane.fx(lane_tracks, lane) or -1
      if lane_track and lane_fx >= 0 then
        Params.set_rs5k_pitch_envelope_active(lane_track, lane_fx, true)
        local _, pan_idx = set_rs5k_pan_percent(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, pan_idx, true)
        local _, vol_idx = set_rs5k_volume_db(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, vol_idx, true)
        local _, atk_idx = set_rs5k_attack_ms(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, atk_idx, true)
        local _, rel_idx = set_rs5k_release_ms(lane_track, lane_fx, 0, true)
        Params.set_rs5k_param_envelope_active(lane_track, lane_fx, rel_idx, true)
        set_rs5k_pitch_semitones(lane_track, lane_fx, 0)
        set_rs5k_pan_percent(lane_track, lane_fx, 0)
        set_rs5k_volume_db(lane_track, lane_fx, 0)
        set_rs5k_attack_ms(lane_track, lane_fx, 0)
        set_rs5k_release_ms(lane_track, lane_fx, 0)
      end
    end
  end
end

-- `steps_of(page)` says how long a page is: they need not be equally long.
local function resolve_song_playhead(state, seq, steps_of)
  local slots = type(seq and seq.song_slots) == "table" and seq.song_slots or {}
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  local step_duration = (60 / tempo) / 4
  if step_duration <= 0 then step_duration = 0.125 end
  local elapsed = (r.time_precise and r.time_precise() or os.clock()) - (state.started_at or 0)
  if elapsed < 0 then elapsed = 0 end

  local total_pages, total_time = 0, 0
  for slot = 1, 8 do
    local item = slots[slot]
    local page = type(item) == "table" and clamp(math.floor(tonumber(item.page) or 0), 0, PATTERN_SLOTS) or 0
    local repeats = type(item) == "table" and clamp(math.floor(tonumber(item.repeats) or 1), 1, 8) or 1
    if page > 0 then
      total_pages = total_pages + repeats
      total_time = total_time + repeats * steps_of(page) * step_duration
    end
  end

  if total_pages <= 0 then
    return {
      active = true,
      slot = 1,
      page = 1,
      repeat_index = 1,
      elapsed = elapsed,
      total_pages = 1,
    }
  end

  local at = elapsed
  if at >= total_time then
    if seq and seq.repeat_enabled ~= false then
      at = at % total_time
    else
      return {
        active = false,
        ended = true,
        elapsed = elapsed,
        total_pages = total_pages,
      }
    end
  end

  for slot = 1, 8 do
    local item = slots[slot]
    local page = type(item) == "table" and clamp(math.floor(tonumber(item.page) or 0), 0, PATTERN_SLOTS) or 0
    local repeats = type(item) == "table" and clamp(math.floor(tonumber(item.repeats) or 1), 1, 8) or 1
    if page > 0 then
      local duration = steps_of(page) * step_duration
      if at < repeats * duration then
        return {
          active = true,
          slot = slot,
          page = page,
          repeat_index = math.floor(at / duration) + 1,
          elapsed = elapsed,
          total_pages = total_pages,
        }
      end
      at = at - repeats * duration
    end
  end

  return {
    active = false,
    ended = true,
    elapsed = elapsed,
    total_pages = total_pages,
  }
end

local function restart_playback_synced(state, guid)
  if not state.playing then return end
  stop_notes(state)
  state.last_step = nil
  state.lane_clocks = {}
  state.pending_events = {}
  state.lane_play_steps = {}
  state.lane_applied_step = {}
  state.lane_applied_step_init = {}
  state.engine_restart_pending = true
  if state.song_mode then
    state.song_page_started_at = r.time_precise and r.time_precise() or os.clock()
  end
end

local function refresh_playback_params(state, guid)
  if not state or not state.playing then return end
  if guid and state.current_guid ~= guid then return end
  state.lane_applied_step = {}
  state.engine_dirty = true
end

local function process_preview_note_offs(state)
  local pending = state.preview_note_offs or {}
  if not next(pending) then return end
  local now = r.time_precise and r.time_precise() or os.clock()
  for note, off_at in pairs(pending) do
    if (tonumber(off_at) or 0) <= now then
      send_note_off(note)
      pending[note] = nil
    end
  end
  state.preview_note_offs = pending
end

local function trigger_step_preview(state, parent, lane_tracks, lane, lane_step, lane_cfg, lane_track, lane_fx, rs5k_note_off, total_steps)
  local external = Lane.style(lane_tracks) == "external"
  if not external and not Drum.is(lane_fx) and not r.StuffMIDIMessage then return end
  local base_note = Lane.note(lane_tracks, lane, BASE_NOTE + (lane - 1))
  local step_pitch = seq_step_pitch(lane_cfg, lane, lane_step)
  local step_pan = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_pan, lane_step, 0)) or 0), -100, 100)
  local step_volume = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_volume, lane_step, 0)) or 0), -24, 24)
    local step_attack = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_attack, lane_step, 0)) or 0), 0, 2000)
    local step_release = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_release, lane_step, 0)) or 0), 0, 2000)
  local note = clamp(base_note + (external and step_pitch or 0), 0, 127)
  local default_vel = DEFAULT_STEP_VELOCITY
  local step_vel = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_velocity, lane_step, default_vel)) or default_vel), 1, 127)
  local step_gate = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_gate, lane_step, 100)) or 100), 1, 100)
  local step_len = clamp(math.floor(tonumber(table_step_value(lane_cfg.step_length, lane_step, 1)) or 1), 1, total_steps)
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  local step_duration = (60 / tempo) / 4
  if step_duration <= 0 then step_duration = 0.125 end
  local length_time = step_len * step_duration
  local gate_time = length_time * (step_gate / 100)
  if gate_time <= 0 then gate_time = step_duration * 0.5 end

  if Drum.is(lane_fx) then
    Drum.hit(lane_track, lane_fx, step_vel, {
      pitch = step_pitch, pan = step_pan, volume = step_volume, attack = step_attack, release = step_release,
      gate = rs5k_note_off and (lane_cfg.mode or "gate") == "gate" and gate_time or 0,
    })
    return
  end

  if lane_track and lane_fx and lane_fx >= 0 then
    set_rs5k_pitch_semitones(lane_track, lane_fx, step_pitch)
    set_rs5k_pan_percent(lane_track, lane_fx, step_pan)
    set_rs5k_volume_db(lane_track, lane_fx, step_volume)
    set_rs5k_attack_ms(lane_track, lane_fx, step_attack)
    set_rs5k_release_ms(lane_track, lane_fx, step_release)
  end

  if external then
    local obey = (lane_cfg.mode or "gate") == "gate"
    if not SeqBus.audition_on(parent, lane_tracks, note, step_vel, gate_time, obey, lane_track, false) then return end
  else
    send_note_off(note)
    if not send_note_on(note, step_vel) then return end
  end

  state.preview_note_offs = state.preview_note_offs or {}
  if external then
    state.preview_note_offs[note] = nil
  elseif rs5k_note_off and (lane_cfg.mode or "gate") == "gate" then
    local now = r.time_precise and r.time_precise() or os.clock()
    state.preview_note_offs[note] = now + gate_time
  else
    state.preview_note_offs[note] = nil
  end
end

local function engine_sync(state, seq, parent, solo_map, any_solo, total_steps, lane_tracks, host_enabled, running_override)
  if not parent then return end
  engine_ensure_attached()

  local id = engine_id_for(parent)
  if state.engine_setup_id ~= id or state.engine_restart_pending then
    if r.PreventUIRefresh then r.PreventUIRefresh(1) end
    local bus, sends = engine_ensure_bus(parent, lane_tracks)
    if r.PreventUIRefresh then r.PreventUIRefresh(-1) end
    state.engine_bus_ok = bus ~= nil
    state.engine_send_count = sends or 0
    if bus then
      state.engine_setup_id = id
    end
  end
  state.engine_fx_present = state.engine_bus_ok == true

  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  if tempo <= 0 then tempo = 120 end
  local sync_mode = host_enabled and 1 or 0
  local running = running_override
  if running == nil then
    running = state.playing == true
  end

  local lane_fx_list = {}
  for lane = 1, GRID_SLOTS do
    local lane_track = lane_tracks and lane_tracks[lane] or nil
    lane_fx_list[lane] = lane_track and Lane.fx(lane_tracks, lane) or -1
  end

  local full = state.engine_dirty ~= false or state.engine_restart_pending == true or state.engine_seq ~= seq
  state.engine_dirty, state.engine_seq = false, seq
  engine_write_pattern(seq, solo_map, total_steps, lane_tracks, lane_fx_list, full)
  -- A fill you asked for lasts until the round is over, or as long as you hold.
  if state.fill_held and not state.fill_down then
    local at = Engine.engine_position()
    if not at or not running or at // total_steps > (state.fill_round or 0) then state.fill_held = nil end
  end
  Engine.engine_write_feel(seq, state.fill_held == true)
  engine_write_globals(sync_mode, running, total_steps, any_solo, tempo, id)

  if state.engine_restart_pending then
    engine_bump_restart()
    state.engine_restart_pending = false
  end

  state.lane_play_steps = state.lane_play_steps or {}
  state.lane_applied_step = state.lane_applied_step or {}
  local lane_settings = seq.lane_settings or {}
  for lane = 1, GRID_SLOTS do
    local cur = nil
    if running then
      cur = engine_read_lane_step(lane)
      state.lane_play_steps[lane] = cur
    elseif not state.playing then
      state.lane_play_steps[lane] = nil
    else
      cur = state.lane_play_steps[lane]
    end
    if running and cur then
      local cfg = lane_settings[lane]
      if cfg and state.lane_applied_step[lane] ~= cur then
        -- Kept before it is overwritten: which way a pendulum lane is travelling
        -- can only be read from where it has just been.
        local prev = state.lane_applied_step[lane]
        state.lane_applied_step[lane] = cur
        local lane_track = lane_tracks and lane_tracks[lane] or nil
        local lane_fx = lane_fx_list[lane] or -1
        -- (a pad of the drum engine has its steps' values sent along with the notes)
        if lane_track and lane_fx >= 0 and not Drum.is(lane_fx) then
          local cycle_steps = clamp(math.floor(tonumber(cfg.cycle_steps) or total_steps), 1, total_steps)

          -- The step to PREPARE, while the current one is still sounding. These
          -- are plugin parameters, not values carried by a note, so they have to
          -- be in place before the note that wants them is struck.
          --
          -- Which step comes next depends on the lane's direction, and this used
          -- to assume forwards -- so a backward or pendulum lane was handed the
          -- wrong step's pitch, not merely a late one.
          local first = not (state.lane_applied_step_init and state.lane_applied_step_init[lane])
          state.lane_applied_step_init = state.lane_applied_step_init or {}
          state.lane_applied_step_init[lane] = true

          local apply_step
          local dir = normalize_lane_direction(cfg.direction)
          if first then
            -- Nothing has been prepared yet, so the current step's own values
            -- are the best available -- late for its note, right for its tail.
            apply_step = cur
          elseif dir == "bw" then
            apply_step = (cur <= 1) and cycle_steps or (cur - 1)
          elseif dir == "pendulum" and cycle_steps > 1 then
            local ascending = (prev == nil) or (cur > prev)
            if cur >= cycle_steps then
              apply_step = cycle_steps - 1
            elseif cur <= 1 then
              apply_step = 2
            else
              apply_step = ascending and (cur + 1) or (cur - 1)
            end
          else
            apply_step = (cur % cycle_steps) + 1
          end

          -- Only when that step is actually going to be struck.
          --
          -- One parameter is shared by every note the pad plays, so writing it
          -- bends whatever is still ringing. Preparing a step that has no hit on
          -- it therefore spends the tail of the note you just heard on a value
          -- nothing is going to use. Skipping those leaves each hit holding its
          -- own pitch for as long as it rings, which is what the exported
          -- envelope does and why the export sounds cleaner.
          local lane_pattern = seq.pattern and seq.pattern[lane] or nil
          local will_play = (lane_pattern and lane_pattern[apply_step] == 1) or false

          if will_play then
            local step_pitch = seq_step_pitch(cfg, lane, apply_step)
            local step_pan = clamp(math.floor(tonumber(table_step_value(cfg.step_pan, apply_step, 0)) or 0), -100, 100)
            local step_volume = clamp(math.floor(tonumber(table_step_value(cfg.step_volume, apply_step, 0)) or 0), -24, 6)
            local step_attack = clamp(math.floor(tonumber(table_step_value(cfg.step_attack, apply_step, 0)) or 0), 0, 2000)
            local step_release = clamp(math.floor(tonumber(table_step_value(cfg.step_release, apply_step, 0)) or 0), 0, 2000)
            set_rs5k_pitch_semitones(lane_track, lane_fx, step_pitch)
            set_rs5k_pan_percent(lane_track, lane_fx, step_pan)
            set_rs5k_volume_db(lane_track, lane_fx, step_volume)
            set_rs5k_attack_ms(lane_track, lane_fx, step_attack)
            set_rs5k_release_ms(lane_track, lane_fx, step_release)
          end
        end
      end
    elseif not state.playing then
      state.lane_applied_step[lane] = nil
    end
  end

  local alive_now = (r.gmem_read and math.floor((tonumber(r.gmem_read(G_ALIVE)) or 0) + 0.5)) or 0
  if alive_now ~= (state.engine_alive_last or -1) then
    state.engine_alive_last = alive_now
    state.engine_dead_frames = 0
  else
    state.engine_dead_frames = (state.engine_dead_frames or 0) + 1
  end

  local on_steps = 0
  for lane = 1, GRID_SLOTS do
    local pl = seq.pattern and seq.pattern[lane]
    if pl then
      for step = 1, total_steps do
        if pl[step] == 1 then on_steps = on_steps + 1 end
      end
    end
  end
  state.dbg = {
    bus = state.engine_bus_ok and 1 or 0,
    snd = state.engine_send_count or 0,
    alive = alive_now,
    live = (state.engine_dead_frames or 0) < 3,
    run = running and 1 or 0,
    sync = sync_mode,
    ph = math.floor(((r.gmem_read and tonumber(r.gmem_read(G_PH))) or 0) + 0.5),
    on = on_steps,
    solo = any_solo and 1 or 0,
    nt = math.floor(((r.gmem_read and tonumber(r.gmem_read(G_NOTES))) or 0) + 0.5),
  }
end

M.stop_notes = stop_notes
M.start_playback = start_playback
M.stop_playback = stop_playback
M.resolve_song_playhead = resolve_song_playhead
M.restart_playback_synced = restart_playback_synced
M.refresh_playback_params = refresh_playback_params
M.process_preview_note_offs = process_preview_note_offs
M.trigger_step_preview = trigger_step_preview
M.engine_sync = engine_sync
M.host_by_guid = host_by_guid

return M
