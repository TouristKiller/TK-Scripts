-- The pattern itself: a new one, reading and writing it on the kit track, the
-- four pages, and the preset library.

local r = reaper
local json = require("core.json")
local Scales = require("core.scales")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local GRV = require("core.seq.grooves")
local LaneOptions = require("core.seq.lane_options")
local History = require("core.seq.history")

local M = {}

local DEFAULT_STEP_VELOCITY = Const.DEFAULT_STEP_VELOCITY
local EXT_KEY = Const.EXT_KEY
local GLOBAL_PATTERN_KEY = Const.GLOBAL_PATTERN_KEY
local GLOBAL_PATTERN_SECTION = Const.GLOBAL_PATTERN_SECTION
local GRID_SLOTS = Const.GRID_SLOTS
local PATTERN_SLOTS = Const.PATTERN_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local MAX_STEPS = Const.MAX_STEPS
local clamp = Util.clamp
local clone_table = Util.clone_table
local table_step_value = Util.table_step_value
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local normalize_lane_echo_count = LaneOptions.normalize_lane_echo_count
local normalize_lane_echo_mode = LaneOptions.normalize_lane_echo_mode
local normalize_lane_echo_rate = LaneOptions.normalize_lane_echo_rate
local normalize_lane_echo_step = LaneOptions.normalize_lane_echo_step
local normalize_lane_speed = LaneOptions.normalize_lane_speed

-- What a step can have of its own: its lowest and highest value, and what it is
-- until someone sets it. A length is measured against the pattern as well.
local STEP_FIELDS = {
  step_velocity = { 1, 127, DEFAULT_STEP_VELOCITY },
  step_gate = { 1, 100, 100 },
  step_length = { 1, MAX_STEPS, 1 },
  step_substeps = { 1, 8, 1 },
  step_pitch = { -24, 24, 0 },
  step_pan = { -100, 100, 0 },
  step_volume = { -24, 6, 0 },
  step_attack = { 0, 2000, 0 },
  step_release = { 0, 2000, 0 },
  step_probability = { 0, 100, 100 },
  step_filter = { -100, 100, 0 },
  -- 0 always, 1 in a fill, 2 not in a fill, 3 and 4 first or second of two
  -- rounds, 5 to 8 one of four
  step_when = { 0, 8, 0 },
}
local PARAM_MODES = {
  velocity = true, substeps = true, gate = true, length = true, pitch = true, pan = true, volume = true,
  probability = true, filter = true, when = true,
}

-- One bar, or two, three or four.
local function normalize_steps(value)
  local bars = math.floor((tonumber(value) or STEPS_PER_BAR) / STEPS_PER_BAR + 0.5)
  return clamp(bars, 1, MAX_STEPS // STEPS_PER_BAR) * STEPS_PER_BAR
end

local function clean_field(src, field, total)
  local lo, hi, default = field[1], field[2], field[3]
  if hi == MAX_STEPS then hi = total end
  local out = {}
  if type(src) ~= "table" then
    for step = 1, total do out[step] = default end
    return out
  end
  for step = 1, total do
    out[step] = clamp(math.floor(tonumber(table_step_value(src, step, default)) or default), lo, hi)
  end
  return out
end

local function new_lane(total)
  local cfg = {
    mode = "gate",
    note_off_mode = "follow",
    cycle_steps = total,
    speed = 1,
    direction = "fw",
    muted = false,
    tight = false,
    retrigger = true,
    echo_enabled = false,
    echo_count = 2,
    echo_vel_mode = "flat",
    echo_vel_step = 6,
    echo_rate = "1/16",
    groove = nil,
    groove_amount = 0,
    step_mode_mask = "xxxx",
    param_mode = "velocity",
    pitch_rand_level = 0,
    pitch_rand_seed = 0,
    pitch_rand_down = 6,
    pitch_rand_up = 6,
    pitch_scale = "chromatic",
    pitch_bias = 0,
    pitch_bias_focus = 0,
  }
  for name, field in pairs(STEP_FIELDS) do cfg[name] = clean_field(nil, field, total) end
  return cfg
end

local function new_sequence(steps)
  local total = normalize_steps(steps)
  local data = {
    steps = total,
    velocity = DEFAULT_STEP_VELOCITY,
    host_transport = false,
    repeat_enabled = true,
    lane_auto_name_enabled = false,
    selected_pattern_index = 0,
    -- The kit-wide groove. Lanes set to GROOVE_GLOBAL follow these two, so one
    -- picker and one knob shuffle the whole pattern instead of sixteen.
    groove = nil,
    groove_amount = 0.5,
    -- How loosely it is played, 0 to 1, and after how many rounds a fill comes
    -- by itself; 0 is only when asked for.
    humanize_time = 0,
    humanize_vel = 0,
    fill_every = 0,
    pattern = {},
    lane_settings = {},
    song_slots = {},
  }
  for lane = 1, GRID_SLOTS do
    data.pattern[lane] = {}
    for step = 1, total do data.pattern[lane][step] = 0 end
    data.lane_settings[lane] = new_lane(total)
  end
  for slot = 1, 8 do
    data.song_slots[slot] = {
      page = slot == 1 and 1 or 0,
      repeats = 1,
    }
  end
  return data
end

local FILL_EVERY = { [0] = true, [2] = true, [4] = true, [8] = true, [16] = true }

local function clean_lane(src, total)
  local mode = tostring(src.mode or "gate")
  if mode ~= "gate" and mode ~= "oneshot" then
    mode = "gate"
  end
  local out = {
    mode = mode,
    note_off_mode = (src.note_off_mode == "none" or src.note_off_mode == "length") and src.note_off_mode or "follow",
    cycle_steps = clamp(math.floor(tonumber(src.cycle_steps) or total), 1, total),
    speed = normalize_lane_speed(src.speed),
    direction = normalize_lane_direction(src.direction),
    muted = src.muted == true,
    tight = src.tight == true,
    retrigger = src.retrigger ~= false,
    echo_enabled = src.echo_enabled == true,
    echo_count = normalize_lane_echo_count(src.echo_count),
    echo_vel_mode = normalize_lane_echo_mode(src.echo_vel_mode),
    echo_vel_step = normalize_lane_echo_step(src.echo_vel_step),
    echo_rate = normalize_lane_echo_rate(src.echo_rate),
    -- The groove is stored by NAME, not by index: a list of .mid files
    -- reorders itself the moment one is added, and an index would then
    -- point at a different feel with nothing to show for it.
    groove = (type(src.groove) == "string" and src.groove ~= "") and src.groove or nil,
    groove_amount = clamp(tonumber(src.groove_amount) or 0, 0, 1),
    step_mode_mask = LaneOptions.normalize_step_mode_mask(src.step_mode_mask),
    param_mode = PARAM_MODES[src.param_mode] and src.param_mode or "velocity",
    pitch_rand_level = clamp(math.floor(tonumber(src.pitch_rand_level) or 0), 0, 3),
    pitch_rand_seed = math.max(0, math.floor(tonumber(src.pitch_rand_seed) or 0)),
    pitch_rand_down = clamp(math.floor(tonumber(src.pitch_rand_down) or 6), 0, 24),
    pitch_rand_up = clamp(math.floor(tonumber(src.pitch_rand_up) or 6), 0, 24),
    pitch_scale = Scales.normalize(src.pitch_scale),
    pitch_bias = clamp(tonumber(src.pitch_bias) or 0, -1, 1),
    pitch_bias_focus = clamp(tonumber(src.pitch_bias_focus) or 0, 0, 1),
    rand_lane = LaneOptions.normalize_rand_lane(src.rand_lane),
  }
  for name, field in pairs(STEP_FIELDS) do out[name] = clean_field(src[name], field, total) end
  return out
end

local function sanitize_sequence(data)
  if type(data) ~= "table" then
    return new_sequence()
  end
  local total = normalize_steps(data.steps)
  local out = {
    steps = total,
    velocity = DEFAULT_STEP_VELOCITY,
    host_transport = data.host_transport == true,
    repeat_enabled = data.repeat_enabled ~= false,
    lane_auto_name_enabled = data.lane_auto_name_enabled == true,
    selected_pattern_index = math.max(0, math.floor(tonumber(data.selected_pattern_index) or 0)),
    groove = (type(data.groove) == "string" and data.groove ~= "" and data.groove ~= GRV.GLOBAL) and data.groove or nil,
    groove_amount = clamp(tonumber(data.groove_amount) or 0.5, 0, 1),
    humanize_time = clamp(tonumber(data.humanize_time) or 0, 0, 1),
    humanize_vel = clamp(tonumber(data.humanize_vel) or 0, 0, 1),
    fill_every = FILL_EVERY[tonumber(data.fill_every)] and math.floor(tonumber(data.fill_every)) or 0,
    pattern = {},
    lane_settings = {},
    song_slots = {},
  }
  local rows = type(data.pattern) == "table" and data.pattern or {}
  local settings = type(data.lane_settings) == "table" and data.lane_settings or {}
  for lane = 1, GRID_SLOTS do
    local src = type(rows[lane]) == "table" and rows[lane] or {}
    local row = {}
    for step = 1, total do
      local v = src[step]
      row[step] = (v == 1 or v == true) and 1 or 0
    end
    out.pattern[lane] = row
    out.lane_settings[lane] = type(settings[lane]) == "table" and clean_lane(settings[lane], total) or new_lane(total)
  end

  local source_slots = type(data.song_slots) == "table" and data.song_slots or nil
  for slot = 1, 8 do
    local src = source_slots and source_slots[slot] or nil
    local page = slot == 1 and 1 or 0
    local repeats = 1
    if type(src) == "table" then
      page = clamp(math.floor(tonumber(src.page) or page), 0, PATTERN_SLOTS)
      repeats = clamp(math.floor(tonumber(src.repeats) or repeats), 1, 8)
    end
    out.song_slots[slot] = {
      page = page,
      repeats = repeats,
    }
  end

  return out
end

-- The same sequence without what reading it back fills in anyway: a list in
-- which every step is as it was made, and a lane with nothing on it. Four bars
-- of sixteen lanes are twelve thousand numbers, nearly all of them the default,
-- and they are written on every edit.
local function compact(seq)
  local out = {}
  for k, v in pairs(seq) do out[k] = v end
  out.pattern, out.lane_settings = {}, {}
  for lane = 1, GRID_SLOTS do
    local row, used = seq.pattern[lane], false
    for step = 1, row and #row or 0 do if row[step] == 1 then used = true break end end
    out.pattern[lane] = used and row or false
    local cfg = {}
    for k, v in pairs(seq.lane_settings[lane]) do
      local field = STEP_FIELDS[k]
      if field then
        for step = 1, #v do if v[step] ~= field[3] then cfg[k] = v break end end
      else
        cfg[k] = v
      end
    end
    out.lane_settings[lane] = cfg
  end
  return out
end

local function load_sequence(track)
  if not track then return new_sequence() end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, EXT_KEY, "", false)
  if not ok or not raw or raw == "" then
    return new_sequence()
  end
  local decoded_ok, decoded = pcall(json.decode, raw)
  if not decoded_ok then
    return new_sequence()
  end
  return sanitize_sequence(decoded)
end

local function save_sequence(track, seq)
  if not track then return false end
  local payload = compact(sanitize_sequence(seq))
  local ok, encoded = pcall(json.encode, payload)
  if not ok or not encoded then return false end
  r.GetSetMediaTrackInfo_String(track, EXT_KEY, encoded, true)
  History.wrote(track, EXT_KEY, encoded)
  return true
end

-- The pattern pages you edit WITHOUT a preset used to live in memory only, so
-- they were gone after a restart. They are kept in their own track key beside
-- the sequence rather than inside it: save_sequence runs its payload through
-- sanitize_sequence, which drops anything it does not recognise, and widening
-- the sequence format to carry four more patterns is a far bigger change than
-- this is worth.
local scratch = { KEY = "P_EXT:TK_KIT_MAKER_SEQ_SCRATCH" }

-- Which page was on screen is stored alongside them. Without it the page you
-- were editing comes back as page 1: it is the only one NOT in the bucket --
-- it lives in `seq` and goes to the track as the sequence itself -- so on
-- reload it lands under whatever slot happens to be current.
function scratch.save(track, state, guid)
  if not track or not guid then return end
  local by_guid = state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  local bucket = by_guid and by_guid[0]

  local pages = {}
  for slot = 1, PATTERN_SLOTS do
    -- false rather than nil: a hole in a Lua array does not survive JSON.
    pages[slot] = (bucket and type(bucket[slot]) == "table") and compact(bucket[slot]) or false
  end

  local current = clamp(math.floor(tonumber(
    state.pattern_slot_by_guid and state.pattern_slot_by_guid[guid] or 1) or 1), 1, PATTERN_SLOTS)

  local ok, encoded = pcall(json.encode, { pages = pages, current = current })
  if ok and encoded then
    r.GetSetMediaTrackInfo_String(track, scratch.KEY, encoded, true)
    History.wrote(track, scratch.KEY, encoded)
  end
end

-- `live` is a snapshot of the sequence just read off the track, which IS the
-- page that was on screen. Returns the slot to go back to, or nil when this
-- track has no scratch pages.
function scratch.load(track, state, guid, live)
  if not track or not guid then return nil end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, scratch.KEY, "", false)
  if not ok or not raw or raw == "" then return nil end
  local decoded_ok, decoded = pcall(json.decode, raw)
  if not decoded_ok or type(decoded) ~= "table" or type(decoded.pages) ~= "table" then return nil end

  local current = clamp(math.floor(tonumber(decoded.current) or 1), 1, PATTERN_SLOTS)

  local bucket = {}
  for slot = 1, PATTERN_SLOTS do
    local page = decoded.pages[slot]
    if type(page) == "table" then bucket[slot] = sanitize_sequence(page) end
  end
  -- Put the live page back where it belongs before anything reads the bucket.
  if live then bucket[current] = live end

  state.working_patterns_by_guid = state.working_patterns_by_guid or {}
  state.working_patterns_by_guid[guid] = state.working_patterns_by_guid[guid] or {}
  state.working_patterns_by_guid[guid][0] = bucket
  return current
end

-- A copy of everything that belongs to a page. That includes the groove: a lane
-- set to follow it would otherwise arrive in a saved preset, or in a song-mode
-- export, pointing at a groove that is no longer there -- and come out straight.
local function sequence_snapshot(seq)
  return sanitize_sequence(seq)
end

local function normalize_pattern_name(name, idx)
  local n = tostring(name or "")
  n = n:gsub("^%s+", ""):gsub("%s+$", "")
  if n == "" then
    n = "Preset " .. tostring(idx)
  end
  return n
end

local function preset_number_from_name(name)
  local value = tonumber(tostring(name or ""):match("^Preset%s+(%d+)$"))
  return value
end

local function next_preset_number(patterns)
  local used = {}
  for i = 1, #(patterns or {}) do
    local num = preset_number_from_name(patterns[i] and patterns[i].name)
    if num and num >= 1 then
      used[num] = true
    end
  end
  for num = 1, #(patterns or {}) + 1 do
    if not used[num] then
      return num
    end
  end
  return #(patterns or {}) + 1
end

local function blank_pattern_snapshot()
  return sequence_snapshot(new_sequence())
end

local function normalize_preset_entry(item, idx)
  local out = {
    name = normalize_pattern_name(type(item) == "table" and item.name or nil, idx),
    patterns = {},
  }
  local source_patterns = type(item) == "table" and type(item.patterns) == "table" and item.patterns or nil
  if source_patterns then
    for slot = 1, PATTERN_SLOTS do
      local src = source_patterns[slot]
      if type(src) == "table" then
        out.patterns[slot] = sanitize_sequence(src)
      else
        out.patterns[slot] = blank_pattern_snapshot()
      end
    end
  else
    local snap = type(item) == "table" and type(item.snapshot) == "table" and sanitize_sequence(item.snapshot) or blank_pattern_snapshot()
    out.patterns[1] = snap
    for slot = 2, PATTERN_SLOTS do
      out.patterns[slot] = blank_pattern_snapshot()
    end
  end
  return out
end

local function normalize_global_patterns(raw)
  local out = {}
  if type(raw) ~= "table" then return out end
  for _, item in ipairs(raw) do
    if type(item) == "table" then
      out[#out + 1] = normalize_preset_entry(item, #out + 1)
    end
  end
  return out
end

local function load_global_patterns()
  if not r.GetExtState then return {} end
  local raw = r.GetExtState(GLOBAL_PATTERN_SECTION, GLOBAL_PATTERN_KEY)
  if not raw or raw == "" then return {} end
  local ok, decoded = pcall(json.decode, raw)
  if not ok or type(decoded) ~= "table" then return {} end
  local source = type(decoded.presets) == "table" and decoded.presets or (type(decoded.patterns) == "table" and decoded.patterns or decoded)
  return normalize_global_patterns(source)
end

local function save_global_patterns(patterns)
  if not r.SetExtState then return false end
  local presets = normalize_global_patterns(patterns)
  for _, item in ipairs(presets) do
    for slot = 1, PATTERN_SLOTS do item.patterns[slot] = compact(item.patterns[slot]) end
  end
  local payload = { presets = presets }
  local ok, encoded = pcall(json.encode, payload)
  if not ok or not encoded then return false end
  r.SetExtState(GLOBAL_PATTERN_SECTION, GLOBAL_PATTERN_KEY, encoded, true)
  return true
end

local function resolve_pattern_slot_for_save(state, guid, patterns, selected_idx, slot_idx, current_slot, current_seq)
  local slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  local current = clamp(math.floor(tonumber(current_slot) or 1), 1, PATTERN_SLOTS)
  if current_seq and slot == current then
    return sanitize_sequence(current_seq)
  end

  local idx = math.floor(tonumber(selected_idx) or 0)
  local by_guid = state and state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  local by_idx = by_guid and by_guid[idx]
  local snap = by_idx and by_idx[slot]
  if type(snap) == "table" then
    return sanitize_sequence(snap)
  end

  local lib = normalize_global_patterns(patterns)
  local item = idx >= 1 and idx <= #lib and lib[idx] or nil
  local src = item and type(item.patterns) == "table" and item.patterns[slot] or nil
  if type(src) == "table" then
    return sanitize_sequence(src)
  end

  return blank_pattern_snapshot()
end

local function save_pattern_to_library(patterns, selected_idx, seq, as_new, slot_idx, state, guid)
  local lib = normalize_global_patterns(patterns)
  local idx = math.floor(tonumber(selected_idx) or 0)
  -- Where the edited pages actually live, which is NOT where they are about to
  -- be written: saving as new (or saving the first preset) moves idx to a fresh
  -- entry below, and looking the pages up under that new number finds an empty
  -- slot and silently stores blanks over pages 2-4.
  local source_idx = idx
  local current_slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  if as_new or idx < 1 or idx > #lib then
    -- The free number is for the name. It used to be the place in the list as
    -- well, and a library whose first preset had been renamed has number 1 free:
    -- the new preset landed on top of it.
    local number = next_preset_number(lib)
    idx = #lib + 1
    lib[idx] = {
      name = "Preset " .. tostring(number),
      patterns = {},
    }
  end
  lib[idx] = lib[idx] or { name = "Preset " .. tostring(idx), patterns = {} }
  lib[idx].name = normalize_pattern_name(lib[idx].name, idx)
  lib[idx].patterns = type(lib[idx].patterns) == "table" and lib[idx].patterns or {}
  local shared_song = clone_table(seq.song_slots or {})
  local shared_auto = seq.lane_auto_name_enabled == true
  local shared_repeat = seq.repeat_enabled ~= false
  for slot = 1, PATTERN_SLOTS do
    local slot_seq = resolve_pattern_slot_for_save(state, guid, lib, source_idx, slot, current_slot, seq)
    local snap = sequence_snapshot(slot_seq)
    snap.song_slots = clone_table(shared_song)
    snap.lane_auto_name_enabled = shared_auto
    snap.repeat_enabled = shared_repeat
    lib[idx].patterns[slot] = snap
  end
  return lib, idx
end

-- Copies a snapshot into the live sequence. Shared by every load path so they
-- cannot drift apart.
local function apply_sequence_snapshot(seq, src)
  local clean = sanitize_sequence(src)
  seq.steps = clean.steps
  seq.host_transport = clean.host_transport == true
  seq.repeat_enabled = clean.repeat_enabled ~= false
  seq.lane_auto_name_enabled = clean.lane_auto_name_enabled == true
  seq.groove = clean.groove
  seq.groove_amount = clean.groove_amount
  seq.humanize_time, seq.humanize_vel = clean.humanize_time, clean.humanize_vel
  seq.fill_every = clean.fill_every
  seq.pattern = clone_table(clean.pattern)
  seq.lane_settings = clone_table(clean.lane_settings)
  seq.song_slots = clone_table(clean.song_slots)
end

local function load_pattern_from_library(patterns, selected_idx, seq, slot_idx)
  local lib = normalize_global_patterns(patterns)
  local idx = math.floor(tonumber(selected_idx) or 0)
  if idx < 1 or idx > #lib then return false end
  local item = lib[idx]
  if type(item) ~= "table" then return false end
  local slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  local src = type(item.patterns) == "table" and item.patterns[slot] or nil
  if type(src) ~= "table" then src = blank_pattern_snapshot() end
  apply_sequence_snapshot(seq, src)
  return true
end

-- Index 0 is a real bucket, not "nowhere": it is the scratch space used while
-- no preset is selected. Without it the four pattern pages have no storage at
-- all until the user happens to save a preset, and every page ends up editing
-- the same live sequence.
local function stash_working_pattern(state, guid, selected_idx, slot_idx, seq)
  local idx = math.floor(tonumber(selected_idx) or 0)
  if idx < 0 then return end
  -- Bucket 0 is the only one that is not already held in a preset, so it is the
  -- only one worth writing to the track. Flagged rather than written here: this
  -- runs from a dozen places and none of them has the track to hand.
  if idx == 0 then state.scratch_dirty_guid = guid end
  local slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  state.working_patterns_by_guid = state.working_patterns_by_guid or {}
  state.working_patterns_by_guid[guid] = state.working_patterns_by_guid[guid] or {}
  state.working_patterns_by_guid[guid][idx] = state.working_patterns_by_guid[guid][idx] or {}
  state.working_patterns_by_guid[guid][idx][slot] = sequence_snapshot(seq)
end

local function load_working_pattern(state, guid, selected_idx, seq, slot_idx)
  local idx = math.floor(tonumber(selected_idx) or 0)
  if idx < 0 then return false end
  local slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  local by_guid = state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  local by_idx = by_guid and by_guid[idx]
  local snap = by_idx and by_idx[slot]
  if type(snap) ~= "table" then return false end
  apply_sequence_snapshot(seq, snap)
  return true
end

local function clear_working_preset(state, guid, selected_idx)
  local idx = math.floor(tonumber(selected_idx) or 0)
  if idx < 1 then return end
  local by_guid = state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  if not by_guid then return end
  by_guid[idx] = nil
end

local function clear_working_preset_everywhere(state, selected_idx)
  local idx = math.floor(tonumber(selected_idx) or 0)
  if idx < 1 then return end
  local all = state.working_patterns_by_guid or {}
  for _, by_guid in pairs(all) do
    if type(by_guid) == "table" then
      by_guid[idx] = nil
    end
  end
end

local function load_pattern_for_editing(state, guid, patterns, selected_idx, seq, slot_idx)
  local shared_song = seq.song_slots
  local shared_auto = seq.lane_auto_name_enabled
  local shared_repeat = seq.repeat_enabled
  local ok
  if load_working_pattern(state, guid, selected_idx, seq, slot_idx) then
    ok = true
  else
    ok = load_pattern_from_library(patterns, selected_idx, seq, slot_idx)
    -- With no preset selected there is no library entry to fall back on, so a
    -- page that has never been edited has to come up empty. Without this the
    -- previous page's contents simply stay on screen, which is what made all
    -- four pages look -- and behave -- like a single pattern.
    if not ok and math.floor(tonumber(selected_idx) or 0) < 1 then
      apply_sequence_snapshot(seq, blank_pattern_snapshot())
      ok = true
    end
  end
  seq.song_slots = shared_song
  seq.lane_auto_name_enabled = shared_auto
  seq.repeat_enabled = shared_repeat
  return ok
end

local function resolve_slot_sequence_for_export(state, guid, patterns, selected_idx, slot_idx, fallback_seq, current_slot, current_seq)
  local slot = clamp(math.floor(tonumber(slot_idx) or 1), 1, PATTERN_SLOTS)
  local idx = math.floor(tonumber(selected_idx) or 0)
  local snap = nil

  if current_seq and slot == clamp(math.floor(tonumber(current_slot) or 1), 1, PATTERN_SLOTS) then
    return sanitize_sequence(current_seq)
  end

  local by_guid = state and state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  local by_idx = by_guid and by_guid[idx]
  if by_idx and type(by_idx[slot]) == "table" then
    snap = by_idx[slot]
  end

  if not snap and idx >= 1 and type(patterns) == "table" and type(patterns[idx]) == "table" and type(patterns[idx].patterns) == "table" and type(patterns[idx].patterns[slot]) == "table" then
    snap = patterns[idx].patterns[slot]
  end

  if type(snap) == "table" then
    return sanitize_sequence(snap)
  end
  return sanitize_sequence(fallback_seq)
end

-- The lanes ask this sixteen times a frame, so one whose lists are still the
-- ones that were looked at last time is left alone. (Remembered beside the
-- table, not in it: what is in it gets saved.)
local ensured = setmetatable({}, { __mode = "k" })
local function ensure_lane_step_params(cfg, total_steps)
  local seen = ensured[cfg]
  if seen and seen.total == total_steps then
    local same = true
    for name in pairs(STEP_FIELDS) do if cfg[name] ~= seen[name] then same = false break end end
    if same then return end
  end
  cfg.speed = normalize_lane_speed(cfg.speed)
  cfg.direction = normalize_lane_direction(cfg.direction)
  cfg.echo_enabled = cfg.echo_enabled == true
  cfg.echo_count = normalize_lane_echo_count(cfg.echo_count)
  cfg.echo_vel_mode = normalize_lane_echo_mode(cfg.echo_vel_mode)
  cfg.echo_vel_step = normalize_lane_echo_step(cfg.echo_vel_step)
  cfg.echo_rate = normalize_lane_echo_rate(cfg.echo_rate)
  cfg.step_mode_mask = LaneOptions.normalize_step_mode_mask(cfg.step_mode_mask)
  if not PARAM_MODES[cfg.param_mode] then cfg.param_mode = "velocity" end
  seen = { total = total_steps }
  for name, field in pairs(STEP_FIELDS) do
    cfg[name] = clean_field(cfg[name], field, total_steps)
    seen[name] = cfg[name]
  end
  ensured[cfg] = seen
end

-- Makes a pattern longer or shorter. What is there is played again in the new
-- bars, so making it longer changes nothing you hear until you do. A lane keeps
-- its pace: twelve steps in one bar are twenty-four in two.
local function set_length(seq, steps)
  local old, total = normalize_steps(seq.steps), normalize_steps(steps)
  if old == total then return false end
  for lane = 1, GRID_SLOTS do
    local cfg, row = seq.lane_settings[lane], seq.pattern[lane]
    local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or old), 1, old)
    local new_cycle = clamp(math.floor(cycle * total / old + 0.5), 1, total)
    local function again(list)
      local out = {}
      for step = 1, total do
        -- (past the end of a short lane lies what it had there)
        local from = step <= new_cycle and (step - 1) % cycle + 1 or math.min(step, old)
        out[step] = list[from]
      end
      return out
    end
    seq.pattern[lane] = again(row)
    for name in pairs(STEP_FIELDS) do cfg[name] = again(cfg[name]) end
    cfg.cycle_steps = new_cycle
  end
  seq.steps = total
  return true
end

-- How long another page of this preset is, without opening it.
local function page_steps(state, guid, selected_idx, slot, current_slot, seq)
  if slot == current_slot then return normalize_steps(seq.steps) end
  local idx = math.floor(tonumber(selected_idx) or 0)
  local by_guid = state.working_patterns_by_guid and state.working_patterns_by_guid[guid]
  local page = by_guid and by_guid[idx] and by_guid[idx][slot]
  if not page and idx > 0 then
    local entry = (state.pattern_library or {})[idx]
    page = entry and entry.patterns and entry.patterns[slot]
  end
  return normalize_steps(page and page.steps)
end

M.STEP_FIELDS = STEP_FIELDS
M.normalize_steps = normalize_steps
M.set_length = set_length
M.page_steps = page_steps
M.compact = compact
M.new_sequence = new_sequence
M.sanitize_sequence = sanitize_sequence
M.load_sequence = load_sequence
M.save_sequence = save_sequence
M.scratch = scratch
M.sequence_snapshot = sequence_snapshot
M.normalize_pattern_name = normalize_pattern_name
M.next_preset_number = next_preset_number
M.blank_pattern_snapshot = blank_pattern_snapshot
M.normalize_global_patterns = normalize_global_patterns
M.load_global_patterns = load_global_patterns
M.save_global_patterns = save_global_patterns
M.save_pattern_to_library = save_pattern_to_library
M.load_pattern_from_library = load_pattern_from_library
M.stash_working_pattern = stash_working_pattern
M.clear_working_preset = clear_working_preset
M.clear_working_preset_everywhere = clear_working_preset_everywhere
M.load_pattern_for_editing = load_pattern_for_editing
M.resolve_slot_sequence_for_export = resolve_slot_sequence_for_export
M.ensure_lane_step_params = ensure_lane_step_params

return M
