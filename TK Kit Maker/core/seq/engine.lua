-- Everything that talks to the JSFX engine: installing it, the bus it sits on,
-- and the shared memory the pattern goes through. The other half of that memory
-- map is data/seq_engine_jsfx.lua; tests/test_gmemmap.lua checks they agree.

local r = reaper
local SeqBus = require("core.seq_bus")
local Lane = require("core.lane")
local Drum = require("core.drum")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local GRV = require("core.seq.grooves")
local LaneOptions = require("core.seq.lane_options")
local Params = require("core.seq.rs5k_params")

local M = {}

local BASE_NOTE = Const.BASE_NOTE
local GRID_SLOTS = Const.GRID_SLOTS
local STEPS_PER_BAR = Const.STEPS_PER_BAR
local clamp = Util.clamp
local table_step_value = Util.table_step_value
local echo_rate_code = LaneOptions.echo_rate_code
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local normalize_lane_echo_count = LaneOptions.normalize_lane_echo_count
local normalize_lane_echo_step = LaneOptions.normalize_lane_echo_step
local normalize_lane_speed = LaneOptions.normalize_lane_speed
local seq_step_pitch = LaneOptions.seq_step_pitch
local rs5k_obeys_note_off = Params.rs5k_obeys_note_off

local G_EPOCH, G_RUN, G_SYNC, G_TEMPO, G_TOTAL, G_SOLO, G_RESTART, G_NLANES, G_BASE, G_ACTIVE = 0, 1, 2, 3, 4, 5, 6, 7, 8, 9
local G_ALIVE, G_PH, G_LANEPH = 16, 17, 32
local G_NOTES = 18
local G_FILL, G_FILL_EVERY, G_HUM_TIME, G_HUM_VEL, G_POS, G_FILL_ON = 20, 21, 22, 23, 24, 25
local LANE_BASE, LANE_STRIDE = 128, 32
local L_CYCLE, L_SPEED, L_SOLO, L_MODE, L_RETRIG, L_NOTE, L_OBEY, L_DIRECTION = 0, 1, 2, 3, 4, 5, 6, 7
local L_ECHO_ON, L_ECHO_COUNT, L_ECHO_MODE, L_ECHO_STEP, L_ECHO_RATE = 8, 9, 10, 11, 12
local L_DRUM, L_MUTED, L_TIGHT = 15, 16, 17
local STEP_BASE, STEP_STRIDE = 1024, 128

local engine_attached = false
local engine_installed = false
local refreshed = {} -- kits whose sequencer was put in afresh by this run
local engine_parent_cleaned = false
local engine_restart_seq = 0
local engine_epoch = 0

local function engine_ensure_installed()
  local ok = SeqBus.ensure_installed()
  engine_installed = ok == true
  return engine_installed
end

local function engine_ensure_attached()
  if engine_attached then return true end
  engine_attached = SeqBus.ensure_attached() == true
  return engine_attached
end

local function engine_id_for(parent)
  return SeqBus.engine_id_for(parent)
end

local function engine_find_fx(track)
  if not track or not r.TrackFX_GetCount then return -1 end
  local count = r.TrackFX_GetCount(track)
  for i = 0, count - 1 do
    local ok, name = r.TrackFX_GetFXName(track, i, "")
    if ok and name and name:lower():find("tk kit maker sequencer", 1, true) then
      return i
    end
  end
  return -1
end

local function engine_cleanup_parent(parent, lane_tracks)
  if not parent then return end
  local guard = 0
  local fx = engine_find_fx(parent)
  while fx >= 0 and r.TrackFX_Delete and guard < 8 do
    r.TrackFX_Delete(parent, fx)
    fx = engine_find_fx(parent)
    guard = guard + 1
  end
  if r.GetTrackNumSends and r.RemoveTrackSend then
    local num = r.GetTrackNumSends(parent, 0)
    for i = num - 1, 0, -1 do
      local dest = r.GetTrackSendInfo_Value(parent, 0, i, "P_DESTTRACK")
      local srcchan = math.floor((r.GetTrackSendInfo_Value(parent, 0, i, "I_SRCCHAN") or 0) + 0.5)
      local is_lane = false
      for lane = 1, #lane_tracks do
        if lane_tracks[lane] and dest == lane_tracks[lane] then
          is_lane = true
          break
        end
      end
      if is_lane and srcchan == -1 then
        r.RemoveTrackSend(parent, 0, i)
      end
    end
  end
end

local function engine_cleanup_lane_fx(lane_tracks)
  if not lane_tracks then return end
  for lane = 1, #lane_tracks do
    local tr = lane_tracks[lane]
    if tr then
      local guard = 0
      local fx = engine_find_fx(tr)
      while fx >= 0 and r.TrackFX_Delete and guard < 8 do
        r.TrackFX_Delete(tr, fx)
        fx = engine_find_fx(tr)
        guard = guard + 1
      end
    end
  end
end

local function engine_find_bus(parent)
  return SeqBus.find_bus(parent)
end

local function engine_create_bus(parent)
  return SeqBus.create_bus(parent)
end

local function engine_ensure_bus_sends(bus, lane_tracks)
  return SeqBus.ensure_bus_sends(bus, lane_tracks)
end

local function engine_ensure_bus(parent, lane_tracks)
  engine_ensure_installed()

  -- A container rack needs no bus and no sends. Everything the engine has to
  -- reach is on this one track, so the engine goes on it too -- at the TOP of
  -- the chain, above the container, because MIDI flows downwards and the pads
  -- are below. That is the same path a MIDI controller already takes into this
  -- track, which is how we know it arrives.
  --
  -- Returned early, before any cleanup. The two cleanup passes below delete
  -- engine FX from the parent and from every lane track -- and here the parent
  -- IS a lane track and IS where the engine lives, so running them would remove
  -- the thing this function exists to install.
  if Lane.style(lane_tracks) == "container" then
    local old_bus = engine_find_bus(parent)
    local old_bus_fx = old_bus and engine_find_fx(old_bus) or -1
    if old_bus_fx >= 0 and r.TrackFX_Delete then
      r.TrackFX_Delete(old_bus, old_bus_fx)
    end
    local fx = engine_find_fx(parent)
    if fx >= 0 and not refreshed[engine_id_for(parent)] and r.TrackFX_Delete then
      r.TrackFX_Delete(parent, fx)
      fx = -1
    end
    if fx < 0 then
      fx = SeqBus.add_fx_at(parent, engine_id_for(parent), 0)
    else
      SeqBus.set_bus_owner(parent, fx, engine_id_for(parent))
    end
    if fx and fx >= 0 then
      refreshed[engine_id_for(parent)] = true
      return parent, 0
    end
    return nil, 0
  end

  if Lane.style(lane_tracks) == "external" then
    local host_fx = engine_find_fx(parent)
    if host_fx >= 0 and r.TrackFX_Delete then
      r.TrackFX_Delete(parent, host_fx)
    end
  end

  if not engine_parent_cleaned then
    engine_cleanup_parent(parent, lane_tracks)
    engine_cleanup_lane_fx(lane_tracks)
    engine_parent_cleaned = true
  end
  local bus = engine_find_bus(parent)
  if not bus then
    bus = engine_create_bus(parent)
  end
  if not bus then return nil, 0 end
  local fx = engine_find_fx(bus)
  if fx >= 0 and not refreshed[engine_id_for(parent)] and r.TrackFX_Delete then
    r.TrackFX_Delete(bus, fx)
    fx = -1
  end
  if fx < 0 then
    fx = SeqBus.add_fx_end(bus, engine_id_for(parent))
  else
    SeqBus.set_bus_owner(bus, fx, engine_id_for(parent))
  end
  if fx and fx >= 0 then
    refreshed[engine_id_for(parent)] = true
  end
  local sends = engine_ensure_bus_sends(bus, lane_tracks)
  return bus, sends
end

local function engine_write_feel(seq, fill_held)
  if not r.gmem_write then return end
  r.gmem_write(G_FILL, fill_held and 1 or 0)
  r.gmem_write(G_FILL_EVERY, math.floor(tonumber(seq.fill_every) or 0))
  r.gmem_write(G_HUM_TIME, tonumber(seq.humanize_time) or 0)
  r.gmem_write(G_HUM_VEL, tonumber(seq.humanize_vel) or 0)
end

local function engine_write_globals(sync_mode, running, total_steps, any_solo, tempo, active_id)
  if not r.gmem_write then return end
  r.gmem_write(G_SYNC, sync_mode or 0)
  r.gmem_write(G_RUN, running and 1 or 0)
  r.gmem_write(G_TOTAL, total_steps or STEPS_PER_BAR)
  r.gmem_write(G_SOLO, any_solo and 1 or 0)
  r.gmem_write(G_TEMPO, tempo or 0)
  r.gmem_write(G_NLANES, GRID_SLOTS)
  r.gmem_write(G_BASE, BASE_NOTE)
  r.gmem_write(G_ACTIVE, active_id or 0)
  engine_epoch = engine_epoch + 1
  r.gmem_write(G_EPOCH, engine_epoch)
end

local function engine_bump_restart()
  if not r.gmem_write then return end
  engine_restart_seq = engine_restart_seq + 1
  r.gmem_write(G_RESTART, engine_restart_seq)
end

-- What a step has of its own: five things the grid can set, as controllers. The
-- drum engine takes them with the note, so every hit keeps its own until it has
-- rung out, and none can be late. RS5k cannot, which is what player.lua is for.
local own = {}
local function step_values(lane, step, cfg, track, fx)
  own.pitch = clamp(seq_step_pitch(cfg, lane, step), -63, 63)
  own.pan = tonumber(table_step_value(cfg.step_pan, step, 0)) or 0
  own.volume = tonumber(table_step_value(cfg.step_volume, step, 0)) or 0
  own.attack = tonumber(table_step_value(cfg.step_attack, step, 0)) or 0
  own.release = tonumber(table_step_value(cfg.step_release, step, 0)) or 0
  own.filter = tonumber(table_step_value(cfg.step_filter, step, 0)) or 0
  if own.pitch == 0 and own.pan == 0 and own.volume == 0 and own.attack == 0 and own.release == 0 and own.filter == 0 then
    return 0
  end
  local values, word = Drum.step_values(track, fx, own), 0
  for k = #Drum.STEP, 1, -1 do
    local kind = Drum.STEP[k]
    local v = values[kind]
    word = word * 256 + (v ~= Drum.NEUTRAL[kind] and v + 1 or 0)
  end
  return word
end

-- A step as one number; the plug-in takes it apart again. See the map there.
local function step_word(on, vel, gate, len, sub, prob, pitch, when)
  return on + vel * 2 + gate * 0x100 + len * 0x8000 + sub * 0x400000 + prob * 0x4000000
    + (pitch + 64) * 0x200000000 + when * 0x10000000000
end
M.step_word = step_word

-- `full` writes every step of every lane. Otherwise one lane a frame gets its
-- turn, so that whatever nobody announced is there within half a second too.
-- What belongs to a lane as a whole is written every time.
local turn = 0
local function engine_write_pattern(seq, solo_map, total_steps, lane_tracks, lane_fx_list, full)
  if not r.gmem_write then return end
  local lane_settings = seq.lane_settings or {}
  turn = turn % GRID_SLOTS + 1
  for lane = 1, GRID_SLOTS do
    local LB = LANE_BASE + (lane - 1) * LANE_STRIDE
    local cfg = lane_settings[lane] or {}
    local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or total_steps), 1, total_steps)
    local speed = normalize_lane_speed(cfg.speed)
    local direction = normalize_lane_direction(cfg.direction)
    local muted = cfg.muted == true
    local mode = (cfg.mode == "gate") and 1 or 0
    local retrig = (cfg.retrigger ~= false) and 1 or 0
    local note = Lane.note(lane_tracks, lane, BASE_NOTE + (lane - 1))
    local lane_track = lane_tracks and lane_tracks[lane] or nil
    local lane_fx = lane_fx_list and lane_fx_list[lane] or -1
    local obey = 1
    if lane_track and lane_fx >= 0 then
      obey = rs5k_obeys_note_off(lane_track, lane_fx) and 1 or 0
    end
    local solo = (solo_map and solo_map[lane] == true) and 1 or 0
    r.gmem_write(LB + L_CYCLE, cycle)
    r.gmem_write(LB + L_SPEED, speed)
    r.gmem_write(LB + L_SOLO, solo)
    r.gmem_write(LB + L_MODE, mode)
    r.gmem_write(LB + L_RETRIG, retrig)
    r.gmem_write(LB + L_NOTE, note)
    r.gmem_write(LB + L_OBEY, obey)
    r.gmem_write(LB + L_DIRECTION, direction == "bw" and 1 or (direction == "pendulum" and 2 or 0))
    r.gmem_write(LB + L_ECHO_ON, cfg.echo_enabled == true and 1 or 0)
    r.gmem_write(LB + L_ECHO_COUNT, normalize_lane_echo_count(cfg.echo_count))
    r.gmem_write(LB + L_ECHO_MODE, cfg.echo_vel_mode == "up" and 1 or (cfg.echo_vel_mode == "down" and 2 or 0))
    r.gmem_write(LB + L_ECHO_STEP, normalize_lane_echo_step(cfg.echo_vel_step))
    r.gmem_write(LB + L_ECHO_RATE, echo_rate_code(cfg.echo_rate))
    local loop_len, loop_bits = LaneOptions.step_mode_mask_to_bits(cfg.step_mode_mask)
    r.gmem_write(LB + 13, loop_len)
    r.gmem_write(LB + 14, loop_bits)
    local drum_pad = Drum.pad(lane_fx)
    r.gmem_write(LB + L_DRUM, drum_pad or 0)
    r.gmem_write(LB + L_MUTED, muted and 1 or 0)
    r.gmem_write(LB + L_TIGHT, cfg.tight == true and 1 or 0)
    local steps_too = full ~= false or lane == turn

    -- Groove. Written every time the pattern is pushed, which is also every
    -- time the amount knob moves -- that is what makes it audible while it
    -- plays rather than on the next restart.
    --
    -- The header is cleared even when there is no groove, so switching one off
    -- actually switches it off instead of leaving the last table in memory.
    local GH = GRV.HDR + (lane - 1) * GRV.HDR_STRIDE
    local grv_name, amount = GRV.resolve(seq, cfg)
    local groove = amount > 0 and GRV.get(grv_name) or nil
    if groove and not steps_too then
      r.gmem_write(GH + 1, amount)
    elseif groove then
      local steps = math.min(groove.steps, GRV.MAX_STEPS)
      local GB = GRV.BASE + (lane - 1) * GRV.STRIDE
      for i = 1, GRV.MAX_STEPS do
        local o = (i <= steps) and (groove.offset[i] or 0) or 0
        local v = (i <= steps) and (groove.velocity[i] or 1) or 1
        r.gmem_write(GB + (i - 1), o)
        r.gmem_write(GB + GRV.MAX_STEPS + (i - 1), v)
      end
      r.gmem_write(GH + 0, 1)
      r.gmem_write(GH + 1, amount)
      r.gmem_write(GH + 2, steps)
      -- How far ahead a step can be pulled, worked out here so the audio thread
      -- never has to scan the table to find out.
      r.gmem_write(GH + 3, GRV.lib.max_lead(groove, amount))
    else
      r.gmem_write(GH + 0, 0)
      r.gmem_write(GH + 1, 0)
      r.gmem_write(GH + 2, 0)
      r.gmem_write(GH + 3, 0)
    end
    local pattern_lane = seq.pattern and seq.pattern[lane] or nil
    local external = Lane.style(lane_tracks) == "external"
    local SB = STEP_BASE + (lane - 1) * STEP_STRIDE
    local default = Const.DEFAULT_STEP_VELOCITY
    for step = 1, steps_too and total_steps or 0 do
      local on = pattern_lane and pattern_lane[step] == 1 and 1 or 0
      -- (a step that is off says nothing, and most of them are)
      local word, values = 0, 0
      if on == 1 then
        word = step_word(1,
          clamp(math.floor(tonumber(table_step_value(cfg.step_velocity, step, default)) or default), 1, 127),
          clamp(math.floor(tonumber(table_step_value(cfg.step_gate, step, 100)) or 100), 1, 100),
          clamp(math.floor(tonumber(table_step_value(cfg.step_length, step, 1)) or 1), 1, total_steps),
          clamp(math.floor(tonumber(table_step_value(cfg.step_substeps, step, 1)) or 1), 1, 8),
          clamp(math.floor(tonumber(table_step_value(cfg.step_probability, step, 100)) or 100), 0, 100),
          external and clamp(seq_step_pitch(cfg, lane, step), -63, 63) or 0,
          clamp(math.floor(tonumber(table_step_value(cfg.step_when, step, 0)) or 0), 0, 8))
        if drum_pad then values = step_values(lane, step, cfg, lane_track, lane_fx) end
      end
      r.gmem_write(SB + (step - 1) * 2, word)
      r.gmem_write(SB + (step - 1) * 2 + 1, values)
    end
  end
end

-- Where the beat is, in steps since it started, or nil when it stands still.
local function engine_position()
  if not r.gmem_read or (tonumber(r.gmem_read(G_PH)) or 0) < 1 then return nil end
  return tonumber(r.gmem_read(G_POS)) or 0
end

local function engine_in_fill()
  return r.gmem_read ~= nil and (tonumber(r.gmem_read(G_FILL_ON)) or 0) >= 0.5
end

local function engine_read_lane_step(lane)
  if not r.gmem_read then return nil end
  local v = math.floor((tonumber(r.gmem_read(G_LANEPH + (lane - 1))) or 0) + 0.5)
  if v < 1 then return nil end
  return v
end

local function engine_deactivate()
  if not r.gmem_write then return end
  r.gmem_write(G_RUN, 0)
  r.gmem_write(G_ACTIVE, 0)
end

M.G_PH = G_PH
M.G_ALIVE = G_ALIVE
M.G_NOTES = G_NOTES
M.engine_ensure_attached = engine_ensure_attached
M.engine_id_for = engine_id_for
M.engine_ensure_bus = engine_ensure_bus
M.engine_write_globals = engine_write_globals
M.engine_write_feel = engine_write_feel
M.engine_position = engine_position
M.engine_in_fill = engine_in_fill
M.engine_bump_restart = engine_bump_restart
M.engine_write_pattern = engine_write_pattern
M.engine_read_lane_step = engine_read_lane_step
M.engine_deactivate = engine_deactivate

return M
