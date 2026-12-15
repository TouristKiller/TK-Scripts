-- The Euclidean generator's data: lanes, presets, and turning them into a
-- pattern the same engine plays.

local r = reaper
local json = require("core.json")
local Scales = require("core.scales")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local LaneOptions = require("core.seq.lane_options")
local Patterns = require("core.seq.patterns")
local History = require("core.seq.history")

local M = {}

local GLOBAL_PATTERN_SECTION = Const.GLOBAL_PATTERN_SECTION
local GRID_SLOTS = Const.GRID_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local euclid_rand_unit = Util.euclid_rand_unit
local euclid_pitch_rand_range = LaneOptions.euclid_pitch_rand_range
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local normalize_lane_echo_count = LaneOptions.normalize_lane_echo_count
local normalize_lane_echo_mode = LaneOptions.normalize_lane_echo_mode
local normalize_lane_echo_rate = LaneOptions.normalize_lane_echo_rate
local normalize_lane_echo_step = LaneOptions.normalize_lane_echo_step
local normalize_lane_speed = LaneOptions.normalize_lane_speed
local pitch_rand_apply = LaneOptions.pitch_rand_apply
local new_sequence = Patterns.new_sequence
local normalize_pattern_name = Patterns.normalize_pattern_name

local EUCLID_EXT_KEY = "P_EXT:TK_KIT_MAKER_EUCLID"
local EUCLID_PRESET_KEY = "EUCLID_PRESETS"
local EUCLID_SPEEDS = { 0.5, 1, 2 }

local function euclid_default_seed()
  local t = (r.time_precise and r.time_precise()) or os.clock()
  return math.floor((t or 0) * 1000000) % 2147483647
end

local function euclid_vel_rand_range(level)
  local l = clamp(math.floor(tonumber(level) or 2), 0, 3)
  if l <= 0 then return 0 end
  if l == 1 then return 12 end
  if l == 3 then return 60 end
  return 24
end

local function euclid_volume_rand_range(level)
  local l = clamp(math.floor(tonumber(level) or 2), 0, 3)
  if l <= 0 then return 0 end
  if l == 1 then return 3 end
  if l == 3 then return 12 end
  return 6
end

local function euclid_pitch_bias_label(amount)
  local a = tonumber(amount) or 0
  if a <= -0.66 then return "Lowest notes" end
  if a < -0.15 then return "Lean low" end
  if a <= 0.15 then return "Around root" end
  if a < 0.66 then return "Lean high" end
  return "Highest notes"
end

local function euclid_pattern(steps, pulses, rotation)
  steps = clamp(math.floor(tonumber(steps) or STEPS_PER_BAR), 1, STEPS_PER_BAR)
  pulses = clamp(math.floor(tonumber(pulses) or 0), 0, steps)
  local pat = {}
  for i = 1, steps do pat[i] = 0 end
  if pulses > 0 then
    local bucket = steps - pulses
    for i = 1, steps do
      bucket = bucket + pulses
      if bucket >= steps then
        bucket = bucket - steps
        pat[i] = 1
      end
    end
  end
  local rot = math.floor(tonumber(rotation) or 0) % steps
  if rot ~= 0 then
    local rotated = {}
    for i = 1, steps do
      rotated[i] = pat[((i - 1 - rot) % steps) + 1]
    end
    pat = rotated
  end
  return pat, steps
end

local function euclid_new()
  local d = { host_transport = false, repeat_enabled = true, lane_auto_name_enabled = false, selected_lane = 1, selected_preset = 0, connect_lines = false, lanes = {} }
  for lane = 1, GRID_SLOTS do
    d.lanes[lane] = {
      steps = 16,
      pulses = lane == 1 and 4 or 0,
      rotation = 0,
      speed = 1,
      direction = "fw",
      substeps = 1,
      velocity = 127,
      length = 1,
      pitch = 0,
      volume = 0,
      probability = 100,
      accent = 0,
      gate = 100,
      pan = 0,
      attack = 0,
      release = 0,
      vel_human = 0,
      vel_rand_level = 2,
      vel_rand_seed = euclid_default_seed(),
      pitch_human = 0,
      pitch_rand_level = 0,
      pitch_rand_seed = euclid_default_seed(),
      pitch_rand_down = 6,
      pitch_rand_up = 6,
      pitch_scale = "chromatic",
      pitch_bias = 0,
      pitch_bias_focus = 0,
      volume_human = 0,
      volume_rand_level = 0,
      volume_rand_seed = euclid_default_seed(),
      echo_enabled = false,
      echo_count = 2,
      echo_vel_mode = "flat",
      echo_vel_step = 6,
      echo_rate = "1/16",
      groove = nil,
      groove_amount = 0,
      step_mode_mask = "xxxx",
      mode = "gate",
      retrigger = true,
      muted = false,
    }
  end
  return d
end

local function euclid_empty_lane()
  return {
    steps = 16,
    pulses = 0,
    rotation = 0,
    speed = 1,
    direction = "fw",
    substeps = 1,
    velocity = 127,
    length = 1,
    pitch = 0,
    volume = 0,
    probability = 100,
    accent = 0,
    gate = 100,
    pan = 0,
    attack = 0,
    release = 0,
    vel_human = 0,
    vel_rand_level = 0,
    vel_rand_seed = 0,
    pitch_human = 0,
    pitch_rand_level = 0,
    pitch_rand_seed = 0,
    pitch_rand_down = 6,
    pitch_rand_up = 6,
    pitch_scale = "chromatic",
    pitch_bias = 0,
    pitch_bias_focus = 0,
    volume_human = 0,
    volume_rand_level = 0,
    volume_rand_seed = 0,
    echo_enabled = false,
    echo_count = 2,
    echo_vel_mode = "flat",
    echo_vel_step = 6,
    echo_rate = "1/16",
    groove = nil,
    groove_amount = 0,
    step_mode_mask = "xxxx",
    mode = "gate",
    retrigger = true,
    muted = false,
  }
end

local function euclid_sanitize(data)
  local out = euclid_new()
  if type(data) ~= "table" then return out end
  out.host_transport = data.host_transport == true
  out.repeat_enabled = data.repeat_enabled ~= false
  out.lane_auto_name_enabled = data.lane_auto_name_enabled == true
  out.connect_lines = data.connect_lines == true
  out.selected_lane = clamp(math.floor(tonumber(data.selected_lane) or 1), 1, GRID_SLOTS)
  out.selected_preset = math.max(0, math.floor(tonumber(data.selected_preset) or 0))
  if type(data.lanes) == "table" then
    for lane = 1, GRID_SLOTS do
      local s = data.lanes[lane]
      if type(s) == "table" then
        local steps = clamp(math.floor(tonumber(s.steps) or 16), 1, STEPS_PER_BAR)
        local phum = tonumber(s.pitch_human) or 0
        local prl = clamp(math.floor(tonumber(s.pitch_rand_level) or (phum <= 0 and 0 or (phum >= 9 and 3 or (phum >= 4 and 2 or 1)))), 0, 3)
        local prange = prl > 0 and euclid_pitch_rand_range(prl) or 6
        out.lanes[lane] = {
          steps = steps,
          pulses = clamp(math.floor(tonumber(s.pulses) or 0), 0, steps),
          rotation = clamp(math.floor(tonumber(s.rotation) or 0), 0, steps - 1),
          speed = normalize_lane_speed(s.speed),
          direction = normalize_lane_direction(s.direction),
          substeps = clamp(math.floor(tonumber(s.substeps) or 1), 1, 8),
          velocity = clamp(math.floor(tonumber(s.velocity) or 127), 1, 127),
          length = clamp(math.floor(tonumber(s.length) or 1), 1, steps),
          pitch = clamp(math.floor(tonumber(s.pitch) or 0), -24, 24),
          volume = clamp(math.floor(tonumber(s.volume) or 0), -24, 6),
          probability = clamp(math.floor(tonumber(s.probability) or 100), 0, 100),
          accent = clamp(math.floor(tonumber(s.accent) or 0), 0, 27),
          gate = clamp(math.floor(tonumber(s.gate) or 100), 1, 100),
          pan = clamp(math.floor(tonumber(s.pan) or 0), -100, 100),
          attack = clamp(math.floor(tonumber(s.attack) or 0), 0, 2000),
          release = clamp(math.floor(tonumber(s.release) or 0), 0, 2000),
          vel_human = clamp(math.floor(tonumber(s.vel_human) or 0), 0, 40),
          vel_rand_level = clamp(math.floor(tonumber(s.vel_rand_level) or ((tonumber(s.vel_human) or 0) >= 26 and 3 or ((tonumber(s.vel_human) or 0) >= 10 and 2 or 1))), 0, 3),
          vel_rand_seed = math.max(0, math.floor(tonumber(s.vel_rand_seed) or euclid_default_seed())),
          pitch_human = clamp(math.floor(tonumber(s.pitch_human) or 0), 0, 12),
          pitch_rand_level = prl,
          pitch_rand_seed = math.max(0, math.floor(tonumber(s.pitch_rand_seed) or euclid_default_seed())),
          pitch_rand_down = clamp(math.floor(tonumber(s.pitch_rand_down) or prange), 0, 24),
          pitch_rand_up = clamp(math.floor(tonumber(s.pitch_rand_up) or prange), 0, 24),
          pitch_scale = Scales.normalize(s.pitch_scale),
          pitch_bias = clamp(tonumber(s.pitch_bias) or 0, -1, 1),
          pitch_bias_focus = clamp(tonumber(s.pitch_bias_focus) or 0, 0, 1),
          volume_human = clamp(math.floor(tonumber(s.volume_human) or 0), 0, 12),
          volume_rand_level = clamp(math.floor(tonumber(s.volume_rand_level) or ((tonumber(s.volume_human) or 0) <= 0 and 0 or ((tonumber(s.volume_human) or 0) >= 9 and 3 or ((tonumber(s.volume_human) or 0) >= 4 and 2 or 1)))), 0, 3),
          volume_rand_seed = math.max(0, math.floor(tonumber(s.volume_rand_seed) or euclid_default_seed())),
          echo_enabled = s.echo_enabled == true,
          echo_count = normalize_lane_echo_count(s.echo_count),
          echo_vel_mode = normalize_lane_echo_mode(s.echo_vel_mode),
          echo_vel_step = normalize_lane_echo_step(s.echo_vel_step),
          echo_rate = normalize_lane_echo_rate(s.echo_rate),
          -- Euclid keeps its own lanes and copies a chosen few fields into the
          -- shared lane settings on every sync. Anything not listed there is
          -- inherited from whatever the Step page last left behind, so a new
          -- per-lane setting has to be carried explicitly or the two pages
          -- quietly share one value.
          groove = (type(s.groove) == "string" and s.groove ~= "") and s.groove or nil,
          groove_amount = clamp(tonumber(s.groove_amount) or 0, 0, 1),
          step_mode_mask = LaneOptions.normalize_step_mode_mask(s.step_mode_mask),
          mode = tostring(s.mode or "gate") == "oneshot" and "oneshot" or "gate",
          retrigger = s.retrigger ~= false,
          muted = s.muted == true,
          rand_lane = LaneOptions.normalize_rand_lane(s.rand_lane),
        }
      end
    end
  end
  return out
end

local function euclid_init_lane_params(L)
  if type(L) ~= "table" then return end
  L.velocity = 127
  L.pitch = 0
  L.volume = 0
  L.probability = 100
  L.gate = 100
  L.pan = 0
  L.attack = 0
  L.release = 0
  L.accent = 0
  L.vel_human = 0
  L.vel_rand_level = 0
  L.vel_rand_seed = 0
  L.pitch_human = 0
  L.pitch_rand_level = 0
  L.pitch_rand_seed = 0
  L.pitch_rand_down = 6
  L.pitch_rand_up = 6
  L.pitch_scale = "chromatic"
  L.pitch_bias = 0
  L.pitch_bias_focus = 0
  L.volume_human = 0
  L.volume_rand_level = 0
  L.volume_rand_seed = 0
end

local function euclid_load(track)
  if not track then return euclid_new() end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, EUCLID_EXT_KEY, "", false)
  if not ok or not raw or raw == "" then return euclid_new() end
  local decoded_ok, decoded = pcall(json.decode, raw)
  if not decoded_ok then return euclid_new() end
  return euclid_sanitize(decoded)
end

local function euclid_save(track, data)
  if not track then return false end
  local payload = euclid_sanitize(data)
  local ok, encoded = pcall(json.encode, payload)
  if not ok or not encoded then return false end
  r.GetSetMediaTrackInfo_String(track, EUCLID_EXT_KEY, encoded, true)
  History.wrote(track, EUCLID_EXT_KEY, encoded)
  return true
end

local function euclid_build_seq(edata)
  local seq = new_sequence()
  seq.host_transport = edata.host_transport == true
  for lane = 1, GRID_SLOTS do
    local L = edata.lanes[lane] or {
      steps = 16,
      pulses = 0,
      rotation = 0,
      speed = 1,
      direction = "fw",
      substeps = 1,
      velocity = 127,
      length = 1,
      pitch = 0,
      volume = 0,
      probability = 100,
      accent = 0,
      gate = 100,
      pan = 0,
      attack = 0,
      release = 0,
      vel_human = 0,
      vel_rand_level = 2,
      vel_rand_seed = euclid_default_seed(),
      pitch_human = 0,
      pitch_rand_level = 0,
      pitch_rand_seed = euclid_default_seed(),
      volume_human = 0,
      volume_rand_level = 0,
      volume_rand_seed = euclid_default_seed(),
      echo_enabled = false,
      echo_count = 2,
      echo_vel_mode = "flat",
      echo_vel_step = 6,
      echo_rate = "1/16",
      groove = nil,
      groove_amount = 0,
      mode = "gate",
      retrigger = true,
      muted = false,
    }
    local steps = clamp(math.floor(tonumber(L.steps) or 16), 1, STEPS_PER_BAR)
    local pulses = clamp(math.floor(tonumber(L.pulses) or 0), 0, steps)
    local substeps = clamp(math.floor(tonumber(L.substeps) or 1), 1, 8)
    local velocity = clamp(math.floor(tonumber(L.velocity) or 127), 1, 127)
    local length = clamp(math.floor(tonumber(L.length) or 1), 1, steps)
    local pitch = clamp(math.floor(tonumber(L.pitch) or 0), -24, 24)
    local volume = clamp(math.floor(tonumber(L.volume) or 0), -24, 6)
    local probability = clamp(math.floor(tonumber(L.probability) or 100), 0, 100)
    local gate = clamp(math.floor(tonumber(L.gate) or 100), 1, 100)
    local pan = clamp(math.floor(tonumber(L.pan) or 0), -100, 100)
    local attack = clamp(math.floor(tonumber(L.attack) or 0), 0, 2000)
    local release = clamp(math.floor(tonumber(L.release) or 0), 0, 2000)
    local vel_rand_level = clamp(math.floor(tonumber(L.vel_rand_level) or 2), 0, 3)
    local vel_rand_seed = math.max(0, math.floor(tonumber(L.vel_rand_seed) or 0))
    local vel_rand_range = euclid_vel_rand_range(vel_rand_level)
    local pitch_rand_level = clamp(math.floor(tonumber(L.pitch_rand_level) or ((tonumber(L.pitch_human) or 0) <= 0 and 0 or ((tonumber(L.pitch_human) or 0) >= 9 and 3 or ((tonumber(L.pitch_human) or 0) >= 4 and 2 or 1)))), 0, 3)
    local pitch_rand_seed = math.max(0, math.floor(tonumber(L.pitch_rand_seed) or 0))
    local volume_rand_level = clamp(math.floor(tonumber(L.volume_rand_level) or ((tonumber(L.volume_human) or 0) <= 0 and 0 or ((tonumber(L.volume_human) or 0) >= 9 and 3 or ((tonumber(L.volume_human) or 0) >= 4 and 2 or 1)))), 0, 3)
    local volume_rand_seed = math.max(0, math.floor(tonumber(L.volume_rand_seed) or 0))
    local volume_rand_range = euclid_volume_rand_range(volume_rand_level)
    local pat = euclid_pattern(steps, pulses, L.rotation)
    for step = 1, STEPS_PER_BAR do
      local is_on = (L.muted ~= true) and (step <= steps and pat[step] == 1)
      seq.pattern[lane][step] = is_on and 1 or 0
      local vel = velocity
      local step_pitch = pitch
      local step_volume = volume
      local step_pan = pan
      local step_probability = probability
      if is_on then
        local rv = euclid_rand_unit(L.rand_lane or lane, step, 1, vel_rand_seed)
        local rdb = euclid_rand_unit(L.rand_lane or lane, step, 3, volume_rand_seed)
        local vel_offset = math.floor((rv * vel_rand_range) + ((rv >= 0) and 0.5 or -0.5))
        vel = clamp(velocity + vel_offset, 1, 127)
        step_pitch = pitch_rand_apply(L, lane, step, pitch, pitch_rand_level)
        step_volume = clamp(volume + math.floor((rdb * volume_rand_range) + 0.5), -24, 6)
      else
        step_pan = 0
        step_probability = 0
      end
      seq.lane_settings[lane].step_velocity[step] = vel
      seq.lane_settings[lane].step_gate[step] = gate
      seq.lane_settings[lane].step_length[step] = length
      seq.lane_settings[lane].step_pan[step] = step_pan
      seq.lane_settings[lane].step_probability[step] = step_probability
      seq.lane_settings[lane].step_substeps[step] = substeps
      seq.lane_settings[lane].step_pitch[step] = step_pitch
      seq.lane_settings[lane].step_volume[step] = step_volume
      seq.lane_settings[lane].step_attack[step] = attack
      seq.lane_settings[lane].step_release[step] = release
    end
    seq.lane_settings[lane].cycle_steps = steps
    seq.lane_settings[lane].speed = normalize_lane_speed(L.speed)
    seq.lane_settings[lane].direction = normalize_lane_direction(L.direction)
    seq.lane_settings[lane].echo_enabled = L.echo_enabled == true
    seq.lane_settings[lane].echo_count = normalize_lane_echo_count(L.echo_count)
    seq.lane_settings[lane].echo_vel_mode = normalize_lane_echo_mode(L.echo_vel_mode)
    seq.lane_settings[lane].echo_vel_step = normalize_lane_echo_step(L.echo_vel_step)
    seq.lane_settings[lane].echo_rate = normalize_lane_echo_rate(L.echo_rate)
    seq.lane_settings[lane].groove = (type(L.groove) == "string" and L.groove ~= "") and L.groove or nil
    seq.lane_settings[lane].groove_amount = clamp(tonumber(L.groove_amount) or 0, 0, 1)
    seq.lane_settings[lane].step_mode_mask = LaneOptions.normalize_step_mode_mask(L.step_mode_mask)
    seq.lane_settings[lane].mode = tostring(L.mode or "gate") == "oneshot" and "oneshot" or "gate"
    seq.lane_settings[lane].retrigger = L.retrigger ~= false
  end
  return seq
end

local function euclid_pattern_snapshot(edata)
  local clean = euclid_sanitize({ lanes = edata and edata.lanes or nil })
  return {
    lanes = clean.lanes,
  }
end

local function euclid_normalize_entry(item, idx)
  local clean = euclid_sanitize({ lanes = type(item) == "table" and item.lanes or nil })
  return {
    name = normalize_pattern_name(type(item) == "table" and item.name or nil, idx),
    lanes = clean.lanes,
  }
end

local function euclid_normalize_library(raw)
  local out = {}
  if type(raw) ~= "table" then return out end
  for _, item in ipairs(raw) do
    if type(item) == "table" then
      out[#out + 1] = euclid_normalize_entry(item, #out + 1)
    end
  end
  return out
end

local function euclid_load_library()
  if not r.GetExtState then return {} end
  local raw = r.GetExtState(GLOBAL_PATTERN_SECTION, EUCLID_PRESET_KEY)
  if not raw or raw == "" then return {} end
  local ok, dec = pcall(json.decode, raw)
  if not ok or type(dec) ~= "table" then return {} end
  local src = type(dec.presets) == "table" and dec.presets or dec
  return euclid_normalize_library(src)
end

local function euclid_save_library(patterns)
  if not r.SetExtState then return false end
  local payload = { presets = euclid_normalize_library(patterns) }
  local ok, encoded = pcall(json.encode, payload)
  if not ok or not encoded then return false end
  r.SetExtState(GLOBAL_PATTERN_SECTION, EUCLID_PRESET_KEY, encoded, true)
  return true
end

local function euclid_speed_index(speed)
  local s = normalize_lane_speed(speed)
  if s == 0.5 then return 1 end
  if s == 2 then return 3 end
  return 2
end

M.EUCLID_SPEEDS = EUCLID_SPEEDS
M.euclid_default_seed = euclid_default_seed
M.euclid_pitch_bias_label = euclid_pitch_bias_label
M.euclid_pattern = euclid_pattern
M.euclid_new = euclid_new
M.euclid_empty_lane = euclid_empty_lane
M.euclid_sanitize = euclid_sanitize
M.euclid_init_lane_params = euclid_init_lane_params
M.euclid_load = euclid_load
M.euclid_save = euclid_save
M.euclid_build_seq = euclid_build_seq
M.euclid_pattern_snapshot = euclid_pattern_snapshot
M.euclid_normalize_entry = euclid_normalize_entry
M.euclid_normalize_library = euclid_normalize_library
M.euclid_load_library = euclid_load_library
M.euclid_save_library = euclid_save_library
M.euclid_speed_index = euclid_speed_index

return M
