-- The settings of one lane: speed, direction, echo, the step-mode mask and the
-- pitch dice. What values are allowed, what they are called, and what comes next
-- when you click through them.

local r = reaper
local Bias = require("core.bias")
local Scales = require("core.scales")
local Const = require("core.seq.const")
local Util = require("core.seq.util")

local M = {}

local DEFAULT_STEP_VELOCITY = Const.DEFAULT_STEP_VELOCITY
local ECHO_MAX_COUNT = Const.ECHO_MAX_COUNT
local GRID_SLOTS = Const.GRID_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local euclid_rand_unit = Util.euclid_rand_unit
local table_step_value = Util.table_step_value

local function normalize_lane_speed(value)
  local n = tonumber(value) or 1
  if n == 0.5 or n == 2 then
    return n
  end
  return 1
end

function M.normalize_step_mode_mask(value)
  local raw = tostring(value or "")
  local out = ""
  for i = 1, #raw do
    local ch = raw:sub(i, i)
    if ch == "x" or ch == "X" then
      out = out .. "x"
    elseif ch == "." then
      out = out .. "."
    end
    if #out >= 8 then break end
  end
  if out == "" then
    out = "xxxx"
  end
  return out
end

function M.step_mode_mask_to_bits(mask)
  local m = M.normalize_step_mode_mask(mask)
  local bits = 0
  for i = 1, #m do
    if m:sub(i, i) == "x" then
      bits = bits | (1 << (i - 1))
    end
  end
  return #m, bits
end

function M.step_mode_mask_allows(mask, cycle_index)
  local m = M.normalize_step_mode_mask(mask)
  local len = #m
  if len <= 0 then return true end
  local idx = (math.max(0, math.floor(tonumber(cycle_index) or 0)) % len) + 1
  return m:sub(idx, idx) == "x"
end

function M.next_step_mode_mask(mask, reverse)
  local presets = { "xxxx", "x...", ".x..", "..x.", "...x", ".x.x", "x.x.", "x..x", "xx..", "..xx" }
  local current = M.normalize_step_mode_mask(mask)
  local idx = 1
  for i = 1, #presets do
    if presets[i] == current then
      idx = i
      break
    end
  end
  if reverse then
    idx = idx - 1
    if idx < 1 then idx = #presets end
  else
    idx = idx + 1
    if idx > #presets then idx = 1 end
  end
  return presets[idx]
end

local function next_lane_speed(value)
  local n = normalize_lane_speed(value)
  if n == 1 then
    return 0.5
  end
  if n == 0.5 then
    return 2
  end
  return 1
end

local function lane_speed_label(value)
  local n = normalize_lane_speed(value)
  if n == 0.5 then
    return "0.5x"
  end
  if n == 2 then
    return "2x"
  end
  return "1x"
end

local function normalize_lane_direction(value)
  local s = tostring(value or "fw"):lower()
  if s == "bw" or s == "backward" then
    return "bw"
  end
  if s == "pendulum" or s == "pnd" then
    return "pendulum"
  end
  return "fw"
end

local function next_lane_direction(value)
  local dir = normalize_lane_direction(value)
  if dir == "fw" then
    return "bw"
  end
  if dir == "bw" then
    return "pendulum"
  end
  return "fw"
end

local function lane_direction_label(value)
  local dir = normalize_lane_direction(value)
  if dir == "bw" then
    return "BW"
  end
  if dir == "pendulum" then
    return "PND"
  end
  return "FW"
end

local function lane_direction_step(cycle_steps, direction, tick_index)
  local cyc = math.max(1, math.floor(tonumber(cycle_steps) or 1))
  local tick = math.max(0, math.floor(tonumber(tick_index) or 0))
  local dir = normalize_lane_direction(direction)
  if dir == "bw" then
    return cyc - (tick % cyc)
  end
  if dir == "pendulum" and cyc > 1 then
    local period = (cyc * 2) - 2
    local pos = tick % period
    if pos < cyc then
      return pos + 1
    end
    return period - pos + 1
  end
  return (tick % cyc) + 1
end

local function normalize_lane_echo_mode(value)
  local s = tostring(value or "flat"):lower()
  if s == "up" then
    return "up"
  end
  if s == "down" then
    return "down"
  end
  return "flat"
end

local ECHO_MODE_ITEMS = {
  { value = "flat", label = "FLAT" },
  { value = "up", label = "UP" },
  { value = "down", label = "DOWN" },
}

local ECHO_STEP_ITEMS = { 2, 4, 6, 8, 12, 16, 20, 24, 28, 32 }
local ECHO_RATE_ITEMS = { "1/4", "1/4T", "1/8", "1/8T", "1/16", "1/16T", "1/32", "1/32T" }

local function lane_echo_mode_label(value)
  local mode = normalize_lane_echo_mode(value)
  if mode == "up" then
    return "UP"
  end
  if mode == "down" then
    return "DOWN"
  end
  return "FLAT"
end

local function normalize_lane_echo_count(value)
  return clamp(math.floor(tonumber(value) or 2), 1, ECHO_MAX_COUNT)
end

local function normalize_lane_echo_step(value)
  return clamp(math.floor(tonumber(value) or 6), 1, 32)
end

local function normalize_lane_echo_rate(value)
  local s = tostring(value or "1/16")
  for i = 1, #ECHO_RATE_ITEMS do
    if s == ECHO_RATE_ITEMS[i] then
      return s
    end
  end
  return "1/16"
end

local function lane_echo_rate_label(value)
  return normalize_lane_echo_rate(value)
end

local function lane_echo_interval_steps(value)
  local s = normalize_lane_echo_rate(value)
  if s == "1/4" then
    return 4
  end
  if s == "1/4T" then
    return (8 / 3)
  end
  if s == "1/8" then
    return 2
  end
  if s == "1/8T" then
    return (4 / 3)
  end
  if s == "1/16T" then
    return (2 / 3)
  end
  if s == "1/32" then
    return 0.5
  end
  if s == "1/32T" then
    return (1 / 3)
  end
  return 1
end

local function echo_rate_code(value)
  local s = normalize_lane_echo_rate(value)
  if s == "1/4" then return 0 end
  if s == "1/4T" then return 1 end
  if s == "1/8" then return 2 end
  if s == "1/8T" then return 3 end
  if s == "1/16" then return 4 end
  if s == "1/16T" then return 5 end
  if s == "1/32" then return 6 end
  if s == "1/32T" then return 7 end
  return 4
end

local function echo_velocity_for_index(base_vel, echo_index, echo_mode, echo_step)
  local base = clamp(math.floor(tonumber(base_vel) or DEFAULT_STEP_VELOCITY), 1, 127)
  local idx = math.max(1, math.floor(tonumber(echo_index) or 1))
  local step = normalize_lane_echo_step(echo_step)
  local mode = normalize_lane_echo_mode(echo_mode)
  if mode == "up" then
    return clamp(base + (idx * step), 1, 127)
  end
  if mode == "down" then
    return clamp(base - (idx * step), 1, 127)
  end
  return base
end

-- Whether a step that is on sounds this time. `when` is stored with the step:
-- 0 always, 1 in a fill, 2 not in a fill, 3 and 4 the first or second round of
-- two, 5 to 8 one of four.
local WHEN = {
  [0] = { "Always", "" }, { "Only in a fill", "F" }, { "Not in a fill", "F" },
  { "1st time of 2", "1:2" }, { "2nd time of 2", "2:2" },
  { "1st time of 4", "1:4" }, { "2nd time of 4", "2:4" }, { "3rd time of 4", "3:4" }, { "4th time of 4", "4:4" },
}
local function plays_now(when, round, in_fill)
  when = math.floor(tonumber(when) or 0)
  if when <= 0 then return true end
  if when == 1 then return in_fill == true end
  if when == 2 then return not in_fill end
  if when < 5 then return round % 2 == when - 3 end
  return round % 4 == when - 5
end

-- How many rounds it takes before everything in the pattern has been heard.
local function sequence_export_repeat_count(seq)
  local lane_settings = seq and seq.lane_settings or {}
  local max_repeat, fills = 1, false
  for lane = 1, GRID_SLOTS do
    local cfg = lane_settings[lane] or { cycle_steps = STEPS_PER_BAR, speed = 1, direction = "fw" }
    local cycle_steps = math.max(1, math.floor(tonumber(cfg.cycle_steps) or STEPS_PER_BAR))
    local lane_speed = normalize_lane_speed(cfg.speed)
    local direction = normalize_lane_direction(cfg.direction)
    local direction_factor = 1
    if direction == "pendulum" and cycle_steps > 1 then
      direction_factor = 2
    end
    local rounds = M.normalize_step_mode_mask(cfg.step_mode_mask) ~= "xxxx" and 4 or 1
    local row = seq and seq.pattern and seq.pattern[lane]
    for step = 1, row and cfg.step_when and #row or 0 do
      local when = row[step] == 1 and tonumber(cfg.step_when[step]) or 0
      fills = fills or when == 1 or when == 2
      if when >= 5 then rounds = 4 elseif when >= 3 then rounds = math.max(rounds, 2) end
    end
    local lane_repeat = math.max(direction_factor, rounds) / math.max(0.0001, lane_speed)
    if lane_repeat > max_repeat then
      max_repeat = lane_repeat
    end
  end
  if fills then max_repeat = math.max(max_repeat, math.floor(tonumber(seq.fill_every) or 0)) end
  return math.max(1, math.ceil(max_repeat))
end

local function euclid_pitch_rand_range(level)
  local l = clamp(math.floor(tonumber(level) or 2), 0, 3)
  if l <= 0 then return 0 end
  if l == 1 then return 2 end
  if l == 3 then return 12 end
  return 6
end

local function pitch_rand_level_of(cfg)
  return clamp(math.floor(tonumber(cfg and cfg.pitch_rand_level) or 0), 0, 3)
end

local function pitch_rand_choices(cfg, level)
  local range = euclid_pitch_rand_range(level)
  local down = clamp(math.floor(tonumber(cfg.pitch_rand_down) or range), 0, 24)
  local up = clamp(math.floor(tonumber(cfg.pitch_rand_up) or range), 0, 24)
  local offsets = Scales.offsets(cfg.pitch_scale, down, up)
  if #offsets < 2 then return offsets, nil end
  local focus = clamp(tonumber(cfg.pitch_bias_focus) or 0, 0, 1)
  if focus <= 0 then return offsets, nil end
  local center = Bias.center_from_anchor(Scales.root_index(offsets), #offsets, tonumber(cfg.pitch_bias) or 0)
  return offsets, Bias.weights(#offsets, center, focus)
end

-- The number a lane draws by chance with, when it is not its own: it came from
-- another pad and goes on as it was there. Nil for every other lane.
function M.normalize_rand_lane(value)
  local n = math.floor(tonumber(value) or 0)
  return n >= 1 and n <= 16 and n or nil
end

local function pitch_rand_apply(cfg, lane, step, base, level)
  level = level or pitch_rand_level_of(cfg)
  if level <= 0 then return base end
  local offsets, weights = pitch_rand_choices(cfg, level)
  local n = #offsets
  if n < 2 then return base end
  local seed = math.max(0, math.floor(tonumber(cfg.pitch_rand_seed) or 0))
  lane = cfg.rand_lane or lane
  local u = (euclid_rand_unit(lane, step, 2, seed) + 1) * 0.5
  if u >= 1 then u = 0.999999 elseif u < 0 then u = 0 end
  local idx = weights and Bias.pick_weighted(weights, u) or (1 + math.floor(u * n))
  return clamp(base + (offsets[clamp(idx, 1, n)] or 0), -24, 24)
end

local function seq_step_pitch(cfg, lane, step)
  local base = clamp(math.floor(tonumber(table_step_value(cfg.step_pitch, step, 0)) or 0), -24, 24)
  return pitch_rand_apply(cfg, lane, step, base)
end

local function pitch_rand_summary(cfg)
  local level = pitch_rand_level_of(cfg)
  if level <= 0 then return "Off" end
  local range = euclid_pitch_rand_range(level)
  local down = clamp(math.floor(tonumber(cfg.pitch_rand_down) or range), 0, 24)
  local up = clamp(math.floor(tonumber(cfg.pitch_rand_up) or range), 0, 24)
  local scale_id = Scales.normalize(cfg.pitch_scale)
  if scale_id == "chromatic" then
    return string.format("-%d/+%d", down, up)
  end
  return string.format("-%d/+%d %s", down, up, Scales.label(scale_id))
end

local function pitch_rand_new_seed(cfg)
  local t = (r.time_precise and r.time_precise()) or os.clock()
  cfg.pitch_rand_seed = (math.floor((t or 0) * 1000000) + math.random(1, 1000000)) % 2147483647
end

local function pitch_rand_wake(cfg)
  if pitch_rand_level_of(cfg) > 0 then return end
  cfg.pitch_rand_level = 2
  if (tonumber(cfg.pitch_rand_seed) or 0) <= 0 then pitch_rand_new_seed(cfg) end
end

M.normalize_lane_speed = normalize_lane_speed
M.next_lane_speed = next_lane_speed
M.lane_speed_label = lane_speed_label
M.normalize_lane_direction = normalize_lane_direction
M.next_lane_direction = next_lane_direction
M.lane_direction_label = lane_direction_label
M.lane_direction_step = lane_direction_step
M.normalize_lane_echo_mode = normalize_lane_echo_mode
M.ECHO_MODE_ITEMS = ECHO_MODE_ITEMS
M.ECHO_STEP_ITEMS = ECHO_STEP_ITEMS
M.ECHO_RATE_ITEMS = ECHO_RATE_ITEMS
M.lane_echo_mode_label = lane_echo_mode_label
M.normalize_lane_echo_count = normalize_lane_echo_count
M.normalize_lane_echo_step = normalize_lane_echo_step
M.normalize_lane_echo_rate = normalize_lane_echo_rate
M.lane_echo_rate_label = lane_echo_rate_label
M.lane_echo_interval_steps = lane_echo_interval_steps
M.echo_rate_code = echo_rate_code
M.echo_velocity_for_index = echo_velocity_for_index
M.plays_now = plays_now
M.WHEN = WHEN
M.sequence_export_repeat_count = sequence_export_repeat_count
M.pitch_rand_level_of = pitch_rand_level_of
M.pitch_rand_apply = pitch_rand_apply
M.seq_step_pitch = seq_step_pitch
M.pitch_rand_summary = pitch_rand_summary
M.pitch_rand_new_seed = pitch_rand_new_seed
M.pitch_rand_wake = pitch_rand_wake
M.euclid_pitch_rand_range = euclid_pitch_rand_range

return M
