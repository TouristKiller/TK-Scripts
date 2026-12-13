-- Playing the pads into the pattern while it goes round.
--
-- A hit lands on the nearest step. Where that is is read off the plug-in's own
-- clock, minus the time the sound needs to get out of the computer: you play to
-- what you hear, not to what is being worked out.

local r = reaper
local Util = require("core.seq.util")
local Engine = require("core.seq.engine")
local GRV = require("core.seq.grooves")
local LaneOptions = require("core.seq.lane_options")

local M = {}

local clamp = Util.clamp

function M.on(state) return state.recording ~= nil end

function M.start(state, guid)
  state.recording = { guid = guid, pending = {}, hits = 0 }
  M.forget_input(state)
end

function M.stop(state) state.recording = nil end

-- The step a moment belongs to. `position` is in steps since the beat started.
-- Returns the step and the moment it is played.
function M.nearest(seq, cfg, total, position)
  local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or total), 1, total)
  local period = total / (cycle * LaneOptions.normalize_lane_speed(cfg.speed))
  local direction = LaneOptions.normalize_lane_direction(cfg.direction)
  local name, amount = GRV.resolve(seq, cfg)
  local groove = amount > 0 and GRV.get(name) or nil
  local best, best_at, best_off
  local near = math.floor(position / period)
  for tick = math.max(0, near - 1), near + 2 do
    local step = LaneOptions.lane_direction_step(cycle, direction, tick)
    local at = tick * period
    if groove then at = at + GRV.lib.step_offset(groove, step, amount) * period end
    local off = math.abs(position - at)
    if not best or off < best_off then best, best_at, best_off = step, at, off end
  end
  return best, best_at
end

-- `age` is how long ago it was played, in seconds.
function M.hit(state, seq, total, slot, lane, velocity, age)
  local rec = state.recording
  local position = rec and Engine.engine_position()
  local cfg = seq.lane_settings[lane]
  if not position or not cfg then return false end
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo()) or 120
  local late = (tonumber(r.GetOutputLatency and r.GetOutputLatency()) or 0) + (age or 0)
  local step, at = M.nearest(seq, cfg, total, math.max(0, position - late * tempo / 15))
  -- Not written yet. You have just heard it, and a step that is still to come
  -- would be played a second time.
  rec.pending[#rec.pending + 1] = { lane = lane, step = step, velocity = clamp(math.floor(velocity), 1, 127),
    after = at + 0.6, from = position, slot = slot }
  rec.hits = rec.hits + 1
  return true
end

-- Writes what has gone by. Returns true when the pattern changed.
function M.commit(state, seq, slot, all)
  local rec = state.recording
  if not rec or #rec.pending == 0 then return false end
  local position, keep, changed = Engine.engine_position(), {}, false
  for _, hit in ipairs(rec.pending) do
    if all or not position or position > hit.after or position < hit.from - 1 then
      local row, cfg = seq.pattern[hit.lane], seq.lane_settings[hit.lane]
      -- (a song may have turned the page in the meantime)
      if hit.slot == slot and row and hit.step <= #row then
        row[hit.step] = 1
        cfg.step_velocity[hit.step] = hit.velocity
        cfg.step_when[hit.step] = 0
        changed = true
      end
    else
      keep[#keep + 1] = hit
    end
  end
  rec.pending = keep
  return changed
end

-- ---------------------------------------------------------------------------
-- A MIDI keyboard
-- ---------------------------------------------------------------------------

function M.forget_input(state)
  state.midi_seen = r.MIDI_GetRecentInputEvent and (r.MIDI_GetRecentInputEvent(0)) or 0
end

-- The notes struck since the last time, oldest first: { note, velocity, age }.
-- REAPER gives them newest first, with how many samples ago they came in.
function M.new_notes(state)
  local out = {}
  if not r.MIDI_GetRecentInputEvent then return out end
  local newest
  local rate = 48000
  if r.GetAudioDeviceInfo then
    local ok, text = r.GetAudioDeviceInfo("SRATE", "")
    rate = ok and tonumber(text) or rate
  end
  for i = 0, 127 do
    local code, msg, ago = r.MIDI_GetRecentInputEvent(i)
    if i == 0 then newest = code end
    if not code or code == 0 or code == state.midi_seen then break end
    if msg and #msg >= 3 then
      local status, note, velocity = msg:byte(1, 3)
      if status & 0xF0 == 0x90 and velocity > 0 then
        table.insert(out, 1, { note = note, velocity = velocity, age = clamp(-(tonumber(ago) or 0) / rate, 0, 0.5) })
      end
    end
  end
  if newest and newest ~= 0 then state.midi_seen = newest end
  return out
end

return M
