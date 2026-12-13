-- What has to happen on every frame while a beat plays, apart from drawing it:
-- loading the rack's pattern, walking the song, stopping after one cycle,
-- following REAPER's transport, and pushing the pattern to the engine.
--
-- This used to sit inside the two page functions, so a beat only lived as long
-- as its page was on screen. The pages call the same steps from here, and
-- M.tick runs them when neither page is being drawn.

local r = reaper
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local Params = require("core.seq.rs5k_params")
local Patterns = require("core.seq.patterns")
local Player = require("core.seq.player")
local Output = require("core.seq.output")
local Euclid = require("core.seq.euclid")

local M = {}

local PATTERN_SLOTS = Const.PATTERN_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local ensure_rack_velocity_response = Params.ensure_rack_velocity_response
local new_sequence = Patterns.new_sequence
local load_sequence = Patterns.load_sequence
local save_sequence = Patterns.save_sequence
local sequence_snapshot = Patterns.sequence_snapshot
local normalize_global_patterns = Patterns.normalize_global_patterns
local load_global_patterns = Patterns.load_global_patterns
local load_pattern_from_library = Patterns.load_pattern_from_library
local stash_working_pattern = Patterns.stash_working_pattern
local load_pattern_for_editing = Patterns.load_pattern_for_editing
local scratch = Patterns.scratch
local start_playback = Player.start_playback
local stop_playback = Player.stop_playback
local restart_playback_synced = Player.restart_playback_synced
local resolve_song_playhead = Player.resolve_song_playhead
local process_preview_note_offs = Player.process_preview_note_offs
local engine_sync = Player.engine_sync
local euclid_load = Euclid.euclid_load
local euclid_new = Euclid.euclid_new
local euclid_build_seq = Euclid.euclid_build_seq

local function any_lane(solo_map)
  for _, on in pairs(solo_map or {}) do
    if on == true then return true end
  end
  return false
end

-- A beat belongs to the rack it was started on. Showing another rack ends it;
-- showing another page does not.
local function claim_rack(state, parent, guid)
  state.shown_guid = guid
  if state.playing and state.current_guid ~= guid then
    stop_playback(state, parent)
  end
end

local function stop_after_cycle(state, parent, total_steps)
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  local step_duration = (60 / tempo) / 4
  if step_duration <= 0 then step_duration = 0.125 end
  local cycle_duration = total_steps * step_duration
  local elapsed = (r.time_precise and r.time_precise() or os.clock()) - (state.started_at or 0)
  if elapsed >= cycle_duration then
    stop_playback(state, parent)
  end
end

local function follow_host(state, parent, guid)
  local play_state = math.floor(tonumber((r.GetPlayState and r.GetPlayState()) or 0) or 0)
  local host_playing = (play_state & 1) == 1
  if host_playing then
    if (not state.playing) or state.current_guid ~= guid then
      start_playback(state, guid, nil, parent)
    end
  elseif state.playing then
    stop_playback(state, parent)
  end
end

-- ---------------------------------------------------------------------------
-- Step
-- ---------------------------------------------------------------------------

function M.open_step(state, parent, guid)
  claim_rack(state, parent, guid)
  if state.step_cache_guid ~= guid then
    state.step_cache_guid = guid
    state.step_cache[guid] = load_sequence(parent)
    local slot = scratch.load(parent, state, guid, sequence_snapshot(state.step_cache[guid]))
    if slot then
      state.pattern_slot_by_guid = state.pattern_slot_by_guid or {}
      state.pattern_slot_by_guid[guid] = slot
    end
  end

  -- Written a frame after the change rather than at every stash site: the page
  -- is already safe in memory by then, and this way one place covers all of
  -- them instead of a dozen easily-missed hooks. The page you are ON counts as
  -- a change too, or closing on page 4 would come back as page 1.
  state.scratch_slot_seen = state.scratch_slot_seen or {}
  local slot_now = state.pattern_slot_by_guid and state.pattern_slot_by_guid[guid]
  local slot_seen = state.scratch_slot_seen[guid]
  if slot_seen == nil then
    -- Opening a kit is not a change to it.
    state.scratch_slot_seen[guid], slot_seen = slot_now, slot_now
  end
  if state.scratch_dirty_guid == guid or slot_seen ~= slot_now then
    state.scratch_dirty_guid = nil
    state.scratch_slot_seen[guid] = slot_now
    scratch.save(parent, state, guid)
  end

  state.velocity_ready_by_guid = state.velocity_ready_by_guid or {}
  if not state.velocity_ready_by_guid[guid] then
    ensure_rack_velocity_response(parent)
    state.velocity_ready_by_guid[guid] = true
  end

  local seq = state.step_cache[guid] or new_sequence()
  state.step_cache[guid] = seq
  if seq.repeat_enabled == nil then
    seq.repeat_enabled = true
  end
  state.repeat_enabled = seq.repeat_enabled ~= false
  return seq
end

function M.selected_preset(state, seq)
  if state.pattern_library == nil then
    state.pattern_library = load_global_patterns()
  end
  -- (once for a library: this is asked every frame, and it reads every step)
  if state.library_checked ~= state.pattern_library then
    state.pattern_library = normalize_global_patterns(state.pattern_library)
    state.library_checked = state.pattern_library
  end
  local selected_pattern_index = math.floor(tonumber(seq.selected_pattern_index) or 0)
  if #state.pattern_library == 0 then
    selected_pattern_index = 0
  else
    -- 0 is a pattern that belongs to no preset yet. It used to be pushed up to
    -- 1, so Save on a new kit wrote over the first preset in the list.
    selected_pattern_index = clamp(selected_pattern_index, 0, #state.pattern_library)
  end
  seq.selected_pattern_index = selected_pattern_index
  state.selected_pattern_index = selected_pattern_index
  return selected_pattern_index
end

-- Returns the pattern page that is current afterwards: a song turns pages.
function M.run_step(state, parent, guid, seq, selected_pattern_index, current_slot, total_steps)
  local host_enabled = seq.host_transport == true
  state.preset_rev = state.preset_rev or {}
  state.preset_rev_seen_by_guid = state.preset_rev_seen_by_guid or {}
  local preset_rev_seen = state.preset_rev_seen_by_guid[guid] or {}
  state.preset_rev_seen_by_guid[guid] = preset_rev_seen
  if selected_pattern_index > 0 then
    local global_rev = state.preset_rev[selected_pattern_index] or 0
    local seen_rev = preset_rev_seen[selected_pattern_index]
    if seen_rev == nil then
      preset_rev_seen[selected_pattern_index] = global_rev
    elseif seen_rev ~= global_rev then
      preset_rev_seen[selected_pattern_index] = global_rev
      if load_pattern_from_library(state.pattern_library or {}, selected_pattern_index, seq, current_slot) then
        save_sequence(parent, seq)
        state.step_cache[guid] = seq
        if state.playing and state.current_guid == guid then
          restart_playback_synced(state, guid)
        end
      end
    end
  end

  state.song_playhead = nil
  if state.playing and state.song_mode then
    local song_info = resolve_song_playhead(state, seq, function(page)
      return Patterns.page_steps(state, guid, selected_pattern_index, page, current_slot, seq)
    end)
    state.song_playhead = song_info
    if song_info and song_info.ended then
      stop_playback(state, parent)
    elseif song_info and song_info.active and song_info.page and song_info.page ~= current_slot then
      stash_working_pattern(state, guid, selected_pattern_index, current_slot, seq)
      current_slot = clamp(math.floor(tonumber(song_info.page) or current_slot), 1, PATTERN_SLOTS)
      state.pattern_slot_by_guid[guid] = current_slot
      if load_pattern_for_editing(state, guid, state.pattern_library or {}, selected_pattern_index, seq, current_slot) then
        state.step_cache[guid] = seq
        state.song_page_started_at = r.time_precise and r.time_precise() or os.clock()
        restart_playback_synced(state, guid)
      end
    end
  end

  if state.playing and not host_enabled and not state.song_mode and not state.repeat_enabled then
    stop_after_cycle(state, parent, total_steps)
  end
  if host_enabled then follow_host(state, parent, guid) end
  return current_slot
end

-- ---------------------------------------------------------------------------
-- Euclid
-- ---------------------------------------------------------------------------

function M.open_euclid(state, parent, guid)
  claim_rack(state, parent, guid)
  if state.euclid_cache_guid ~= guid then
    state.euclid_cache_guid = guid
    state.euclid_cache[guid] = euclid_load(parent)
  end
  local edata = state.euclid_cache[guid] or euclid_new()
  state.euclid_cache[guid] = edata
  return edata
end

function M.run_euclid(state, parent, guid, edata, solo_map, any_solo, total_steps, lane_tracks)
  local host_enabled = edata.host_transport == true
  if state.playing and not host_enabled and edata.repeat_enabled == false then
    stop_after_cycle(state, parent, total_steps)
  end
  if host_enabled then follow_host(state, parent, guid) end

  local seq = euclid_build_seq(edata)
  state.cache = state.cache or {}
  state.euclid_seq_cache = state.euclid_seq_cache or {}
  state.euclid_seq_cache[guid] = seq
  if host_enabled or (state.playing and state.current_guid == guid) then
    engine_sync(state, seq, parent, solo_map, any_solo, total_steps, lane_tracks, host_enabled)
  end
  return seq
end

-- ---------------------------------------------------------------------------
-- Both
-- ---------------------------------------------------------------------------

local function open_mode(state, mode, parent, guid)
  if mode == "euclid" then return M.open_euclid(state, parent, guid) end
  return M.open_step(state, parent, guid)
end

-- Which of the two pages is in charge. They hold separate patterns, so changing
-- page while a beat plays hands the running clock to the other pattern: what
-- you see is what you hear, and the bar does not start over.
--
-- The exception is when one of them follows REAPER's transport and the other
-- does not. Those are two different clocks, and carrying on would leave a beat
-- running that REAPER's stop button no longer reaches.
function M.switch_mode(state, mode)
  local from = state.active_mode
  if from == mode then return end
  state.active_mode = mode
  if from == nil then return end
  if not state.playing then
    stop_playback(state, Player.host_by_guid(state, state.shown_guid))
    return
  end

  local guid = state.current_guid
  local parent = Player.host_by_guid(state, guid)
  if not parent then
    stop_playback(state, nil)
    return
  end
  local a = open_mode(state, from, parent, guid)
  local b = open_mode(state, mode, parent, guid)
  if (a.host_transport == true) ~= (b.host_transport == true) then
    stop_playback(state, parent)
    return
  end
  state.lane_applied_step = {}
  state.lane_applied_step_init = {}
end

-- The sequencer's share of a frame in which neither of its pages is drawn.
--
-- It follows the rack the beat was started on rather than the selected track.
-- Browsing for samples and building racks move the selection all the time, and
-- losing the beat to that is what this is here to prevent.
function M.tick(state)
  process_preview_note_offs(state)

  -- Just left the pages with nothing playing: put the pads back once, since
  -- trying out a step leaves that step's pitch and volume on its sampler.
  if state.page_open then
    state.page_open = false
    if not state.playing then
      stop_playback(state, Player.host_by_guid(state, state.shown_guid))
    end
  end

  local mode = state.active_mode
  local guid = state.playing and state.current_guid or state.shown_guid
  if not mode or not guid then return end

  local cache = mode == "euclid" and state.euclid_cache or state.step_cache
  local data = cache and cache[guid]
  if not state.playing and not (data and data.host_transport == true) then return end

  local parent = Player.host_by_guid(state, guid)
  if not parent then
    if state.playing then stop_playback(state, nil) end
    return
  end

  data = open_mode(state, mode, parent, guid)
  local total_steps = mode == "euclid" and STEPS_PER_BAR or Patterns.normalize_steps(data.steps)
  local lane_tracks = Output.output_lanes(parent, Output.output_config(state, parent, guid))

  if mode == "euclid" then
    local solo_map = (state.euclid_solo_by_guid or {})[guid] or {}
    M.run_euclid(state, parent, guid, data, solo_map, any_lane(solo_map), total_steps, lane_tracks)
    return
  end

  local preset = M.selected_preset(state, data)
  state.pattern_slot_by_guid = state.pattern_slot_by_guid or {}
  local slot = clamp(math.floor(tonumber(state.pattern_slot_by_guid[guid]) or 1), 1, PATTERN_SLOTS)
  state.pattern_slot_by_guid[guid] = slot
  M.run_step(state, parent, guid, data, preset, slot, total_steps)

  local host_enabled = data.host_transport == true
  if host_enabled or state.playing then
    local solo_map = (state.step_solo_by_guid or {})[guid] or {}
    engine_sync(state, data, parent, solo_map, any_lane(solo_map), total_steps, lane_tracks, host_enabled)
  end
end

-- True while a beat plays that REAPER's own transport does not control.
function M.running_free(state)
  if not state.playing then return false end
  local cache = state.active_mode == "euclid" and state.euclid_cache or state.step_cache
  local data = cache and cache[state.current_guid]
  return not (data and data.host_transport == true)
end

return M
