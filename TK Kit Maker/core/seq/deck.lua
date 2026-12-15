-- The sequencer's controls, apart from how they are drawn.
--
-- The lanes, the transport at the foot of the window and the Euclid page all
-- press the same buttons: play, turn the page, load a preset, write the pattern
-- to the project. What those buttons do is here, once.
--
-- M.open gives a "deck": the kit's pattern opened for this frame, with the few
-- facts about it everyone asks for. It is made new each frame and thrown away.

local r = reaper
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local LaneOptions = require("core.seq.lane_options")
local Patterns = require("core.seq.patterns")
local Player = require("core.seq.player")
local Transport = require("core.seq.transport")
local Output = require("core.seq.output")
local Export = require("core.seq.export")
local Euclid = require("core.seq.euclid")
local History = require("core.seq.history")
local GRV = require("core.seq.grooves")
local Engine = require("core.seq.engine")
local Fills = require("core.seq.fills")
local Record = require("core.seq.record")
local LaneSwap = require("core.seq.lane_swap")

local M = {}

local PAGES = Const.PATTERN_SLOTS
local LANES = Const.GRID_SLOTS
local BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local clone = Util.clone_table

M.PAGE_NAMES = { "A", "B", "C", "D" }

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

function M.mode(state) return state.active_mode or state.wanted_mode or "step" end

-- The kit the transport belongs to: the one that is playing, else the one that
-- is shown.
function M.host(state, shown)
  if state.playing then
    local host = Player.host_by_guid(state, state.current_guid)
    if host then return host end
  end
  return shown
end

-- Reads the track again when something other than this program changed the
-- pattern on it -- undo, mostly -- and makes an undo point once an edit is
-- finished. Once a frame, for the kit the transport belongs to.
function M.keep_history(state, parent, busy)
  if not parent then return end
  LaneSwap.follow(state, parent)
  local what = History.status(parent)
  if what == "external" then
    local guid = Util.track_guid(parent)
    if state.step_cache_guid == guid then state.step_cache_guid = nil end
    if state.euclid_cache_guid == guid then state.euclid_cache_guid = nil end
    if state.working_patterns_by_guid and state.working_patterns_by_guid[guid] then
      state.working_patterns_by_guid[guid][0] = nil
    end
    if state.scratch_dirty_guid == guid then state.scratch_dirty_guid = nil end
    History.adopt(parent)
    Player.refresh_playback_params(state, guid)
    return
  end
  -- (what you play in is one thing to undo, from the first hit to the last)
  if what ~= "edited" or busy or Record.on(state) then return end
  -- A song turns its own pages, and that is not something to undo.
  if state.playing and state.song_mode then History.mark(parent) return end
  History.point(parent, "Kit Maker: edit pattern")
end

function M.open(state, parent)
  local guid = Util.track_guid(parent)
  local mode = M.mode(state)
  local D = { state = state, parent = parent, guid = guid, mode = mode }
  if mode == "euclid" then
    D.data = Transport.open_euclid(state, parent, guid)
  else
    D.data = Transport.open_step(state, parent, guid)
    D.seq = D.data
    D.steps = Patterns.normalize_steps(D.seq.steps)
    D.preset = Transport.selected_preset(state, D.seq)
    state.pattern_slot_by_guid = state.pattern_slot_by_guid or {}
    D.slot = clamp(math.floor(tonumber(state.pattern_slot_by_guid[guid]) or 1), 1, PAGES)
    state.pattern_slot_by_guid[guid] = D.slot
  end
  D.follow = D.data.host_transport == true
  D.playing = state.playing and state.current_guid == guid
  return D
end

function M.lanes(D)
  if not D.lane_tracks then
    D.output = Output.output_config(D.state, D.parent, D.guid)
    D.lane_tracks = Output.output_lanes(D.parent, D.output)
  end
  return D.lane_tracks
end

function M.save(D)
  if D.mode == "euclid" then
    Euclid.euclid_save(D.parent, D.data)
  else
    Patterns.save_sequence(D.parent, D.seq)
  end
  if D.playing then Player.refresh_playback_params(D.state, D.guid) end
end

-- A frame of the step sequencer while its page is up. (While it is not,
-- Transport.tick does this; the Euclid page has its own.)
function M.run(D)
  local state = D.state
  Player.process_preview_note_offs(state)
  D.slot = Transport.run_step(state, D.parent, D.guid, D.seq, D.preset, D.slot, D.steps)
  D.steps = Patterns.normalize_steps(D.seq.steps)
  D.playing = state.playing and state.current_guid == D.guid
  if D.follow or D.playing then
    Player.engine_sync(state, D.seq, D.parent, M.solo_map(D), M.any_solo(D), D.steps, M.lanes(D), D.follow)
  end
  -- A step that was tried out leaves its pitch and level on the sampler. Once
  -- it has rung out the pads go back to how they were set up.
  if state.step_tried_at then
    if state.playing then
      state.step_tried_at = nil
    elseif now() - state.step_tried_at > 2 then
      state.step_tried_at = nil
      Player.stop_playback(state, D.parent)
    end
  end
end

-- ---------------------------------------------------------------------------
-- Playing it in, and fills
-- ---------------------------------------------------------------------------

function M.recording(D) return Record.on(D.state) and D.state.recording.guid == D.guid end

-- Where the beat is, in steps since it started, or nil.
function M.position(D) return D.playing and Engine.engine_position() or nil end

function M.record(D, on)
  if on then
    Record.start(D.state, D.guid)
  elseif Record.on(D.state) then
    if M.recording(D) and Record.commit(D.state, D.seq, D.slot, true) then M.save(D) end
    Record.stop(D.state)
  end
end

-- A pad was struck, by hand. Nothing happens unless we are recording.
function M.struck(D, lane, velocity, age)
  if D.mode ~= "step" or not D.playing or not M.recording(D) then return end
  Record.hit(D.state, D.seq, D.steps, D.slot, lane, velocity, age)
end

function M.record_tick(D)
  -- Stopped, or another kit: that is the end of the take.
  if not M.recording(D) or (not D.playing and D.state.recording.started) then return M.record(D, false) end
  if D.playing then D.state.recording.started = true end
  if Record.commit(D.state, D.seq, D.slot) then M.save(D) end
end

function M.new_notes(D) return Record.new_notes(D.state) end

-- Writes a fill over the last `length` steps. `roles` is the kind of drum on
-- each lane. Returns false when there is nothing to play one on.
function M.make_fill(D, roles, length)
  for lane = 1, LANES do M.lane_cfg(D, lane) end
  if not Fills.make(D.seq, roles, length) then return false end
  M.save(D)
  return true
end

function M.clear_fill(D)
  for lane = 1, LANES do M.lane_cfg(D, lane) end
  Fills.clear(D.seq)
  M.save(D)
end

function M.has_fill(D) return Fills.has(D.seq) end

-- Asks for a fill now. Too late for this round, it comes in the next.
function M.fill(D, down)
  local state, at = D.state, M.position(D)
  if down and not state.fill_down and at then
    local first = Fills.first(D.seq) or 1
    state.fill_held = true
    state.fill_round = at // D.steps + (at % D.steps > first and 1 or 0)
  end
  state.fill_down = down
end

function M.in_fill(D) return D.playing and Engine.engine_in_fill() end

-- What to tell someone whose beat plays and makes no sound, or nil.
function M.trouble(state)
  if not state.playing or (state.engine_dead_frames or 0) <= 45 then return nil end
  if not state.engine_fx_present then
    return "The sequencer plugin could not be loaded on the kit track."
  end
  return "The sequencer plugin is not running. Is it bypassed on the kit track?"
end

-- ---------------------------------------------------------------------------
-- Transport
-- ---------------------------------------------------------------------------

function M.play(D, song)
  if D.follow then return end
  -- The first play may come from a page without a sequencer on it.
  Transport.switch_mode(D.state, D.mode)
  if D.state.playing then Player.stop_playback(D.state, D.parent) end
  Player.start_playback(D.state, D.guid, song == true and D.mode == "step", D.parent)
end

-- Pressed while nothing plays it still silences everything and puts the pads
-- back as they were set up: trying out steps leaves their settings behind.
function M.stop(D)
  if D.follow and D.state.playing then return end
  Player.stop_playback(D.state, D.parent)
end

function M.follow(D, on)
  D.data.host_transport = on
  D.follow = on
  M.save(D)
  Transport.switch_mode(D.state, D.mode)
  if on and D.state.playing and ((r.GetPlayState and r.GetPlayState() or 0) & 1) ~= 1 then
    Player.stop_playback(D.state, D.parent)
  elseif not on and not D.state.playing then
    -- The plugin would go on waiting for REAPER's Play otherwise.
    Player.stop_playback(D.state, D.parent)
  end
end

function M.set_repeat(D, on)
  D.data.repeat_enabled = on
  if D.mode == "step" then D.state.repeat_enabled = on end
  M.save(D)
end

-- The groove of the whole kit. Only lanes that follow it are moved by it, and
-- out of the box none does -- so the first one you choose takes every lane along
-- that has no groove of its own. Once some follow, who does is your business.
function M.set_groove(D, name)
  D.seq.groove = name
  if name then
    if (tonumber(D.seq.groove_amount) or 0) <= 0 then D.seq.groove_amount = 0.5 end
    if M.groove_lanes(D) == 0 then
      for lane = 1, LANES do
        local cfg = M.lane_cfg(D, lane)
        if cfg.groove == nil then cfg.groove = GRV.GLOBAL end
      end
    end
  end
  M.save(D)
end

function M.groove_lanes(D)
  local n = 0
  for lane = 1, LANES do
    local cfg = D.seq.lane_settings[lane]
    if cfg and cfg.groove == GRV.GLOBAL then n = n + 1 end
  end
  return n
end

-- Writes the pattern, or the song, to the project as MIDI at the edit cursor.
function M.export(D, song, times)
  local seq = D.seq
  if D.mode == "euclid" then
    song = false
    seq = Euclid.euclid_build_seq(D.data)
  else
    Patterns.stash_working_pattern(D.state, D.guid, D.preset, D.slot, seq)
  end
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local ok = Export.export_sequence_to_midi(D.parent, seq, {
    song_mode = song == true,
    section_repeat_count = times or (song and 1 or LaneOptions.sequence_export_repeat_count(seq)),
    state = D.state,
    guid = D.guid,
    patterns = D.mode == "step" and D.state.pattern_library or nil,
    selected_pattern_index = D.preset,
    current_slot = D.slot,
    lane_tracks = M.lanes(D),
  })
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("TK Kit Maker: " .. (song and "Song" or "Pattern") .. " to MIDI item"
    .. (ok and "" or " (failed)"), -1)
  return ok == true
end

-- ---------------------------------------------------------------------------
-- Pages
-- ---------------------------------------------------------------------------

local function restart(D)
  D.state.song_page_started_at = now()
  Player.restart_playback_synced(D.state, D.guid)
end

function M.page(D, slot)
  if slot == D.slot then return end
  local state = D.state
  Patterns.stash_working_pattern(state, D.guid, D.preset, D.slot, D.seq)
  D.slot = slot
  state.pattern_slot_by_guid[D.guid] = slot
  if Patterns.load_pattern_for_editing(state, D.guid, state.pattern_library or {}, D.preset, D.seq, slot) then
    Patterns.save_sequence(D.parent, D.seq)
    restart(D)
  end
end

-- Whether a page has anything on it, without opening it.
function M.page_used(D, slot)
  local pattern
  if slot == D.slot then
    pattern = D.seq.pattern
  else
    local by = D.state.working_patterns_by_guid and D.state.working_patterns_by_guid[D.guid]
    local page = by and by[D.preset] and by[D.preset][slot]
    if not page and D.preset > 0 then
      local entry = (D.state.pattern_library or {})[D.preset]
      page = entry and entry.patterns and entry.patterns[slot]
    end
    pattern = page and page.pattern
  end
  for lane = 1, LANES do
    local row = pattern and pattern[lane]
    for step = 1, row and #row or 0 do
      if row[step] == 1 then return true end
    end
  end
  return false
end

function M.copy_page(D)
  D.state.page_clipboard = { steps = D.steps, pattern = clone(D.seq.pattern), lane_settings = clone(D.seq.lane_settings) }
end

function M.paste_page(D)
  local clip = D.state.page_clipboard
  if not clip then return end
  local clean = Patterns.sanitize_sequence({
    steps = clip.steps, host_transport = D.follow, pattern = clip.pattern, lane_settings = clip.lane_settings,
  })
  D.seq.steps, D.steps = clean.steps, clean.steps
  D.seq.pattern = clone(clean.pattern)
  D.seq.lane_settings = clone(clean.lane_settings)
  M.save(D)
  Patterns.stash_working_pattern(D.state, D.guid, D.preset, D.slot, D.seq)
end

-- One bar, or two, three or four.
function M.set_length(D, steps)
  if not Patterns.set_length(D.seq, steps) then return end
  D.steps = D.seq.steps
  M.save(D)
end

-- A bar of the pattern by itself: its steps and what they were given. What a
-- lane as a whole does is not part of it.
function M.copy_bar(D, bar)
  local clip, from = {}, (bar - 1) * BAR
  for lane = 1, LANES do
    local cfg, out = M.lane_cfg(D, lane), { on = {} }
    for i = 1, BAR do out.on[i] = D.seq.pattern[lane][from + i] end
    for name in pairs(Patterns.STEP_FIELDS) do
      out[name] = {}
      for i = 1, BAR do out[name][i] = cfg[name][from + i] end
    end
    clip[lane] = out
  end
  D.state.bar_clipboard = clip
end

function M.paste_bar(D, bar)
  local clip, from = D.state.bar_clipboard, (bar - 1) * BAR
  if not clip then return end
  for lane = 1, LANES do
    local cfg = M.lane_cfg(D, lane)
    for i = 1, BAR do D.seq.pattern[lane][from + i] = clip[lane].on[i] end
    for name in pairs(Patterns.STEP_FIELDS) do
      for i = 1, BAR do cfg[name][from + i] = clip[lane][name][i] end
    end
  end
  M.save(D)
end

function M.clear_bar(D, bar)
  for lane = 1, LANES do
    for i = 1, BAR do D.seq.pattern[lane][(bar - 1) * BAR + i] = 0 end
  end
  M.save(D)
end

-- The steps go, the settings of the lanes stay.
function M.clear_page(D)
  for lane = 1, LANES do
    D.seq.pattern[lane] = D.seq.pattern[lane] or {}
    for step = 1, D.steps do D.seq.pattern[lane][step] = 0 end
  end
  M.save(D)
  if D.playing then Player.stop_notes(D.state) end
end

-- ---------------------------------------------------------------------------
-- Lanes
-- ---------------------------------------------------------------------------

function M.lane_cfg(D, lane)
  local cfg = D.seq.lane_settings[lane]
  if not cfg then
    cfg = Patterns.new_sequence(D.steps).lane_settings[lane]
    D.seq.lane_settings[lane] = cfg
  end
  Patterns.ensure_lane_step_params(cfg, D.steps)
  return cfg
end

function M.copy_lane(D, lane)
  D.state.lane_clipboard = {
    steps = D.steps, pattern = clone(D.seq.pattern[lane] or {}), settings = clone(D.seq.lane_settings[lane] or {}),
  }
end

function M.paste_lane(D, lane)
  local clip = D.state.lane_clipboard
  if not clip then return end
  -- It may come from a pattern of another length: then it is made to fit, as it
  -- would have been there.
  local seq = Patterns.new_sequence(clip.steps)
  seq.pattern[lane], seq.lane_settings[lane] = clone(clip.pattern), clone(clip.settings)
  Patterns.set_length(seq, D.steps)
  D.seq.pattern[lane], D.seq.lane_settings[lane] = seq.pattern[lane], seq.lane_settings[lane]
  M.lane_cfg(D, lane)
  M.save(D)
end

function M.clear_lane(D, lane)
  local blank = Patterns.new_sequence(D.steps)
  D.seq.pattern[lane] = blank.pattern[lane]
  D.seq.lane_settings[lane] = blank.lane_settings[lane]
  M.save(D)
  if D.playing then Player.stop_notes(D.state) end
end

function M.mute(D, lane)
  local cfg = M.lane_cfg(D, lane)
  cfg.muted = cfg.muted ~= true
  M.save(D)
  if D.playing then Player.stop_notes(D.state) end
end

function M.solo_map(D)
  local key = D.mode == "euclid" and "euclid_solo_by_guid" or "step_solo_by_guid"
  D.state[key] = D.state[key] or {}
  D.state[key][D.guid] = D.state[key][D.guid] or {}
  return D.state[key][D.guid]
end

function M.any_solo(D)
  for _, on in pairs(M.solo_map(D)) do if on == true then return true end end
  return false
end

function M.solo(D, lane)
  local map = M.solo_map(D)
  map[lane] = map[lane] ~= true
  Player.stop_notes(D.state)
end

-- ---------------------------------------------------------------------------
-- Presets
-- ---------------------------------------------------------------------------

function M.preset_name(D, index)
  local entry = (D.state.pattern_library or {})[index]
  return entry and Patterns.normalize_pattern_name(entry.name, index) or nil
end

local function choose(D, index)
  D.preset = index
  D.seq.selected_pattern_index = index
  D.state.selected_pattern_index = index
end

function M.load_preset(D, index)
  local state = D.state
  Patterns.stash_working_pattern(state, D.guid, D.preset, D.slot, D.seq)
  choose(D, index)
  Patterns.clear_working_preset(state, D.guid, index)
  if Patterns.load_pattern_from_library(state.pattern_library or {}, index, D.seq, D.slot) then
    Patterns.save_sequence(D.parent, D.seq)
    restart(D)
  end
end

-- Other kits that play this preset pick the change up by its revision number.
local function bump(state, guid, index)
  state.preset_rev = state.preset_rev or {}
  state.preset_rev[index] = (state.preset_rev[index] or 0) + 1
  state.preset_rev_seen_by_guid = state.preset_rev_seen_by_guid or {}
  state.preset_rev_seen_by_guid[guid] = state.preset_rev_seen_by_guid[guid] or {}
  state.preset_rev_seen_by_guid[guid][index] = state.preset_rev[index]
end

function M.save_preset(D, as_new)
  local state = D.state
  local library, index = Patterns.save_pattern_to_library(state.pattern_library or {}, D.preset, D.seq,
    as_new == true, D.slot, state, D.guid)
  state.pattern_library = library
  choose(D, index)
  Patterns.clear_working_preset_everywhere(state, index)
  bump(state, D.guid, index)
  Patterns.save_sequence(D.parent, D.seq)
  Patterns.save_global_patterns(library)
  return index
end

function M.new_preset(D)
  local state = D.state
  Patterns.stash_working_pattern(state, D.guid, D.preset, D.slot, D.seq)
  local library = Patterns.normalize_global_patterns(state.pattern_library)
  local index = #library + 1
  library[index] = { name = "Preset " .. Patterns.next_preset_number(library), patterns = {} }
  for slot = 1, PAGES do library[index].patterns[slot] = Patterns.blank_pattern_snapshot() end
  state.pattern_library = library
  choose(D, index)
  D.slot = 1
  state.pattern_slot_by_guid[D.guid] = 1
  if Patterns.load_pattern_from_library(library, index, D.seq, 1) then
    Patterns.save_sequence(D.parent, D.seq)
    restart(D)
  end
  Patterns.save_global_patterns(library)
end

function M.rename_preset(D, index, name)
  local library = Patterns.normalize_global_patterns(D.state.pattern_library)
  if not library[index] then return end
  library[index].name = Patterns.normalize_pattern_name(name, index)
  D.state.pattern_library = library
  Patterns.save_global_patterns(library)
end

-- The steps on screen stay: what is deleted is the preset, not the pattern. Its
-- four pages move to the place for patterns that belong to no preset.
function M.delete_preset(D, index)
  local state = D.state
  local library = Patterns.normalize_global_patterns(state.pattern_library)
  if not library[index] then return end
  local all = state.working_patterns_by_guid or {}
  state.working_patterns_by_guid = all
  if D.preset == index then
    Patterns.stash_working_pattern(state, D.guid, index, D.slot, D.seq)
    local mine = all[D.guid]
    local pages = mine[index] or {}
    for slot = 1, PAGES do pages[slot] = pages[slot] or clone(library[index].patterns[slot]) end
    mine[0] = pages
    state.scratch_dirty_guid = D.guid
  end
  -- Unsaved edits are kept by place in the list, and every place after this one
  -- moves up.
  for _, by_index in pairs(all) do
    for n = index, #library do by_index[n] = by_index[n + 1] end
  end
  table.remove(library, index)
  state.pattern_library = library
  if D.preset == index then choose(D, 0) elseif D.preset > index then choose(D, D.preset - 1) end
  Patterns.save_sequence(D.parent, D.seq)
  Patterns.save_global_patterns(library)
end

return M
