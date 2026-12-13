-- Setting one RS5K from the sequencer: pitch, pan, volume, attack, release,
-- note-off and velocity response.

local r = reaper
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local Lane = require("core.lane")
local Util = require("core.seq.util")
local Tracks = require("core.seq.tracks")
local PadBase = require("core.seq.pad_base")

local M = {}

local clamp = Util.clamp
local parse_param_display_number = Util.parse_param_display_number
local track_guid = Util.track_guid
local collect_lane_tracks = Tracks.collect_lane_tracks
local each_child_track = Tracks.each_child_track

local rs5k_pitch_param_cache = {}
local rs5k_pan_param_cache = {}
local rs5k_volume_param_cache = {}
local rs5k_attack_param_cache = {}
local rs5k_release_param_cache = {}

local rs5k_obeys_note_off = RS5K.obeys_note_off
local set_rs5k_obey_note_off = RS5K.set_obey_note_off

local function find_param_index(track, fx, patterns)
  if not r.TrackFX_GetNumParams or not r.TrackFX_GetParamName then return -1 end
  local pcount = r.TrackFX_GetNumParams(track, fx)
  for pi = 0, (pcount or 0) - 1 do
    local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
    local lower = ok and pname and tostring(pname):lower() or ""
    for _, pattern in ipairs(patterns or {}) do
      if lower:find(pattern, 1, true) then
        return pi
      end
    end
  end
  return -1
end

function M.resolve_rs5k_pitch_param_index(track, fx)
  if not track or fx == nil or fx < 0 or Drum.is(fx) then return -1 end
  local key = (track_guid(track) or tostring(track)) .. "#" .. tostring(fx)
  local pitch_idx = rs5k_pitch_param_cache[key]
  if pitch_idx == nil or pitch_idx < 0 then
    pitch_idx = -1
    if r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
      local pcount = r.TrackFX_GetNumParams(track, fx)
      for pi = 0, (pcount or 0) - 1 do
        local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
        local lower = ok and pname and tostring(pname):lower() or ""
        if lower:find("pitch adjust", 1, true) or lower:find("pitch offset", 1, true) then
          pitch_idx = pi
          break
        end
      end
      if pitch_idx < 0 then
        for pi = 0, (pcount or 0) - 1 do
          local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
          local lower = ok and pname and tostring(pname):lower() or ""
          if lower == "pitch" or lower:find("coarse", 1, true) then
            pitch_idx = pi
            break
          end
        end
      end
    end
    if pitch_idx >= 0 then
      rs5k_pitch_param_cache[key] = pitch_idx
    else
      rs5k_pitch_param_cache[key] = nil
    end
  end
  return pitch_idx
end

local function set_rs5k_pitch_semitones(track, fx, semitones)
  if not track or fx == nil or fx < 0 then return false end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamEx then return false end
  local pitch_idx = M.resolve_rs5k_pitch_param_index(track, fx)
  if pitch_idx < 0 then return false end

  local semis = tonumber(semitones) or 0

  local display_min, display_max = nil, nil
  if r.TrackFX_FormatParamValueNormalized then
    local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track, fx, pitch_idx, 0, "")
    local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track, fx, pitch_idx, 1, "")
    local n0 = ok0 and parse_param_display_number(txt0) or nil
    local n1 = ok1 and parse_param_display_number(txt1) or nil
    if n0 and n1 and n1 > n0 + 0.000001 then
      display_min, display_max = n0, n1
    end
  end

  local norm
  if display_min and display_max then
    local target = clamp(semis, display_min, display_max)
    norm = (target - display_min) / (display_max - display_min)
  else
    local _, min_v, max_v = r.TrackFX_GetParamEx(track, fx, pitch_idx)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return false end
    local target = clamp(semis, min_num, max_num)
    norm = (target - min_num) / (max_num - min_num)
  end

  r.TrackFX_SetParamNormalized(track, fx, pitch_idx, clamp(norm, 0, 1))
  return true
end

-- Hands a parameter back and forth between its envelope and the sequencer.
--
-- An exported pattern drives the sampler through envelopes; the sequencer
-- drives it by writing the parameters directly. Both at once and the envelope
-- wins, so the sequencer would appear to have no effect on any pad you had ever
-- exported. The envelope is switched off while the sequencer plays and back on
-- when it stops -- `create = false`, so a pad that has never been exported is
-- left alone rather than given an envelope it has no use for.
function M.set_rs5k_param_envelope_active(track, fx, param_idx, active)
  if not track or fx == nil or fx < 0 or not param_idx or param_idx < 0 then return false end
  if not r.GetFXEnvelope or not r.GetSetEnvelopeInfo_String then return false end
  local env = r.GetFXEnvelope(track, fx, param_idx, false)
  if not env then return false end
  r.GetSetEnvelopeInfo_String(env, "ACTIVE", active and "1" or "0", true)
  return true
end

function M.set_rs5k_pitch_envelope_active(track, fx, active)
  if not track or fx == nil or fx < 0 then return false end
  return M.set_rs5k_param_envelope_active(track, fx, M.resolve_rs5k_pitch_param_index(track, fx), active)
end

  -- `dry` computes the value without writing it, for the MIDI export: it needs
  -- the same number to put on an envelope, and working it out a second time
  -- somewhere else is how the two would drift apart.
local function set_rs5k_pan_percent(track, fx, pan_percent, dry)
  if not track or fx == nil or fx < 0 then return false end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamEx then return false end
  local key = (track_guid(track) or tostring(track)) .. "#" .. tostring(fx)
  local pan_idx = rs5k_pan_param_cache[key]
  if pan_idx == nil then
    pan_idx = -1
    if r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
      local pcount = r.TrackFX_GetNumParams(track, fx)
      for pi = 0, (pcount or 0) - 1 do
        local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
        local lower = ok and pname and tostring(pname):lower() or ""
        if lower == "pan" or lower:find("pan adjust", 1, true) then
          pan_idx = pi
          break
        end
      end
      if pan_idx < 0 then
        for pi = 0, (pcount or 0) - 1 do
          local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
          local lower = ok and pname and tostring(pname):lower() or ""
          if lower:find("pan", 1, true) or lower:find("balance", 1, true) then
            pan_idx = pi
            break
          end
        end
      end
    end
    rs5k_pan_param_cache[key] = pan_idx
  end
  if pan_idx < 0 then return false end
  local value = tonumber(pan_percent) or 0

  local display_min, display_max = nil, nil
  if r.TrackFX_FormatParamValueNormalized then
    local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track, fx, pan_idx, 0, "")
    local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track, fx, pan_idx, 1, "")
    local n0 = ok0 and parse_param_display_number(txt0) or nil
    local n1 = ok1 and parse_param_display_number(txt1) or nil
    if n0 and n1 and n1 > n0 + 0.000001 then
      display_min, display_max = n0, n1
    end
  end

  local norm
  if display_min and display_max then
    local target = value
    if display_min >= -0.001 and display_max <= 1.001 then
      target = (clamp(value, -100, 100) + 100) / 200
    end
    target = clamp(target, display_min, display_max)
    norm = (target - display_min) / (display_max - display_min)
  else
    local _, min_v, max_v = r.TrackFX_GetParamEx(track, fx, pan_idx)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return false end
    local target = value
    if min_num >= -0.001 and max_num <= 1.001 then
      target = (clamp(value, -100, 100) + 100) / 200
    end
    target = clamp(target, min_num, max_num)
    norm = (target - min_num) / (max_num - min_num)
  end

  norm = clamp(norm, 0, 1)
  if not dry then
    r.TrackFX_SetParamNormalized(track, fx, pan_idx, norm)
  end
  return true, pan_idx, norm
end

local function set_rs5k_volume_db(track, fx, volume_db, dry)
  if not track or fx == nil or fx < 0 then return false end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamEx then return false end
  local key = (track_guid(track) or tostring(track)) .. "#" .. tostring(fx)
  local volume_idx = rs5k_volume_param_cache[key]

  local function get_display_range(idx)
    if not r.TrackFX_FormatParamValueNormalized then return nil, nil end
    local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 0, "")
    local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 1, "")
    local n0 = ok0 and parse_param_display_number(txt0) or nil
    local n1 = ok1 and parse_param_display_number(txt1) or nil
    if n0 and n1 and n1 > n0 + 0.000001 then
      return n0, n1
    end
    return nil, nil
  end

  local function looks_like_volume_db(min_v, max_v)
    if not min_v or not max_v then return false end
    local span = max_v - min_v
    if span < 10 then return false end
    if max_v < 1 or max_v > 18 then return false end
    if min_v > -12 then return false end
    return true
  end

  if volume_idx ~= nil and volume_idx >= 0 then
    local cmin, cmax = get_display_range(volume_idx)
    if not looks_like_volume_db(cmin, cmax) then
      volume_idx = -1
      rs5k_volume_param_cache[key] = -1
    end
  end

  if volume_idx == nil then
    volume_idx = -1
  end
  if volume_idx < 0 and r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
    local best_idx = -1
    local best_span = -1
    local pcount = r.TrackFX_GetNumParams(track, fx)
    for pi = 0, (pcount or 0) - 1 do
      local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
      local lower = ok and pname and tostring(pname):lower() or ""
      if (lower == "volume" or lower:find("volume", 1, true) or lower:find("gain", 1, true) or lower:find("trim", 1, true)) and not lower:find("velocity", 1, true) then
        local dmin, dmax = get_display_range(pi)
        if looks_like_volume_db(dmin, dmax) then
          local span = dmax - dmin
          if span > best_span then
            best_span = span
            best_idx = pi
          end
        end
      end
    end
    volume_idx = best_idx
    rs5k_volume_param_cache[key] = volume_idx
  end

  if volume_idx < 0 and r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
    local best_idx = -1
    local best_span = -1
    local pcount = r.TrackFX_GetNumParams(track, fx)
    for pi = 0, (pcount or 0) - 1 do
      local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
      local lower = ok and pname and tostring(pname):lower() or ""
      if (not lower:find("velocity", 1, true)) and (lower:find("db", 1, true) or lower:find("gain", 1, true) or lower:find("volume", 1, true)) then
        local dmin, dmax = get_display_range(pi)
        if looks_like_volume_db(dmin, dmax) then
          local span = dmax - dmin
          if span > best_span then
            best_span = span
            best_idx = pi
          end
        end
      end
    end
    if best_idx >= 0 then
      volume_idx = best_idx
      rs5k_volume_param_cache[key] = volume_idx
    end
  end

  if volume_idx == nil then
    volume_idx = -1
  end
  if volume_idx < 0 then return false end

  local value = tonumber(volume_db) or 0

  local function get_display_at_norm(idx, norm)
    if not r.TrackFX_FormatParamValueNormalized then return nil end
    local ok, txt = r.TrackFX_FormatParamValueNormalized(track, fx, idx, clamp(norm, 0, 1), "")
    if not ok then return nil end
    return parse_param_display_number(txt)
  end

  local display_min, display_max = get_display_range(volume_idx)
  local norm
  if display_min and display_max and looks_like_volume_db(display_min, display_max) then
    local target = clamp(value, display_min, display_max)
    local lo = 0.0
    local hi = 1.0
    local ascending = display_max >= display_min
    local found = nil
    for _ = 1, 20 do
      local mid = (lo + hi) * 0.5
      local cur = get_display_at_norm(volume_idx, mid)
      if not cur then break end
      found = mid
      if ascending then
        if cur < target then
          lo = mid
        else
          hi = mid
        end
      else
        if cur > target then
          lo = mid
        else
          hi = mid
        end
      end
    end
    norm = found or ((target - display_min) / (display_max - display_min))
  else
    local _, min_v, max_v = r.TrackFX_GetParamEx(track, fx, volume_idx)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return false end
    local target = clamp(value, min_num, max_num)
    norm = (target - min_num) / (max_num - min_num)
  end

  norm = clamp(norm, 0, 1)
  if not dry then
    r.TrackFX_SetParamNormalized(track, fx, volume_idx, norm)
  end
  return true, volume_idx, norm
end

local function set_rs5k_attack_ms(track, fx, attack_ms, dry)
  if not track or fx == nil or fx < 0 then return false end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamEx then return false end
  local key = (track_guid(track) or tostring(track)) .. "#" .. tostring(fx)
  local idx = rs5k_attack_param_cache[key]
  if idx == nil then
    idx = -1
    if r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
      local pcount = r.TrackFX_GetNumParams(track, fx)
      for pi = 0, (pcount or 0) - 1 do
        local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
        local lower = ok and pname and tostring(pname):lower() or ""
        if lower == "attack" or lower:find("attack", 1, true) then
          idx = pi
          break
        end
      end
    end
    rs5k_attack_param_cache[key] = idx
  end
  if idx < 0 then return false end

  local value = math.max(0, tonumber(attack_ms) or 0)
  local display_min, display_max = nil, nil
  if r.TrackFX_FormatParamValueNormalized then
    local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 0, "")
    local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 1, "")
    local n0 = ok0 and parse_param_display_number(txt0) or nil
    local n1 = ok1 and parse_param_display_number(txt1) or nil
    if n0 and n1 and n1 > n0 + 0.000001 then
      display_min, display_max = n0, n1
    end
  end

  local norm
  if display_min and display_max then
    local target = clamp(value, display_min, display_max)
    norm = (target - display_min) / (display_max - display_min)
  else
    local _, min_v, max_v = r.TrackFX_GetParamEx(track, fx, idx)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return false end
    local target = clamp(value, min_num, max_num)
    norm = (target - min_num) / (max_num - min_num)
  end
  norm = clamp(norm, 0, 1)
  if not dry then
    r.TrackFX_SetParamNormalized(track, fx, idx, norm)
  end
  return true, idx, norm
end

local function set_rs5k_release_ms(track, fx, release_ms, dry)
  if not track or fx == nil or fx < 0 then return false end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamEx then return false end
  local key = (track_guid(track) or tostring(track)) .. "#" .. tostring(fx)
  local idx = rs5k_release_param_cache[key]
  if idx == nil then
    idx = -1
    if r.TrackFX_GetNumParams and r.TrackFX_GetParamName then
      local pcount = r.TrackFX_GetNumParams(track, fx)
      for pi = 0, (pcount or 0) - 1 do
        local ok, pname = r.TrackFX_GetParamName(track, fx, pi, "")
        local lower = ok and pname and tostring(pname):lower() or ""
        if lower == "release" or lower:find("release", 1, true) then
          idx = pi
          break
        end
      end
    end
    rs5k_release_param_cache[key] = idx
  end
  if idx < 0 then return false end

  local value = math.max(0, tonumber(release_ms) or 0)
  local display_min, display_max = nil, nil
  if r.TrackFX_FormatParamValueNormalized then
    local ok0, txt0 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 0, "")
    local ok1, txt1 = r.TrackFX_FormatParamValueNormalized(track, fx, idx, 1, "")
    local n0 = ok0 and parse_param_display_number(txt0) or nil
    local n1 = ok1 and parse_param_display_number(txt1) or nil
    if n0 and n1 and n1 > n0 + 0.000001 then
      display_min, display_max = n0, n1
    end
  end

  local norm
  if display_min and display_max then
    local target = clamp(value, display_min, display_max)
    norm = (target - display_min) / (display_max - display_min)
  else
    local _, min_v, max_v = r.TrackFX_GetParamEx(track, fx, idx)
    local min_num = tonumber(min_v)
    local max_num = tonumber(max_v)
    if not min_num or not max_num or max_num <= min_num then return false end
    local target = clamp(value, min_num, max_num)
    norm = (target - min_num) / (max_num - min_num)
  end
  norm = clamp(norm, 0, 1)
  if not dry then
    r.TrackFX_SetParamNormalized(track, fx, idx, norm)
  end
  return true, idx, norm
end

-- Opens every sampler's velocity range so the rack answers how hard a step was
-- hit.
--
-- A fresh RS5K can arrive with its minimum volume at the top, which makes every
-- note come out at full level whatever velocity it carries -- so the step
-- velocities the engine sends are correct and inaudible, which is the most
-- confusing shape a bug can take.
--
-- The child-track walk is kept for folder racks rather than replaced by the
-- lane walk, and the difference is real: a folder rack may have more pads than
-- the sequencer's sixteen lanes, and those extra pads are still played by hand
-- and still want their velocity opened.
local function ensure_rack_velocity_response(parent)
  if not parent then return end
  if not r.TrackFX_SetParamNormalized or not r.TrackFX_GetParamNormalized then return end

  local function open(track, fx)
    if not track or fx < 0 or Drum.is(fx) then return end

    local min_gain_idx = find_param_index(track, fx, {
      "minimum velocity",
      "min velocity",
      "velocity minimum",
      "velocity min",
    })
    if min_gain_idx < 0 then
      min_gain_idx = 0
    end

    local min_vel_idx = find_param_index(track, fx, {
      "minimum velocity",
      "min velocity",
      "velocity min",
    })
    local max_vel_idx = find_param_index(track, fx, {
      "maximum velocity",
      "max velocity",
      "velocity max",
    })

    local current = r.TrackFX_GetParamNormalized(track, fx, min_gain_idx)
    if current ~= nil and (tonumber(current) or 0) > 0.98 then
      r.TrackFX_SetParamNormalized(track, fx, min_gain_idx, 0.0)
    end

    if min_vel_idx >= 0 then
      local min_now = r.TrackFX_GetParamNormalized(track, fx, min_vel_idx)
      if min_now ~= nil and (tonumber(min_now) or 0) > 0.01 then
        r.TrackFX_SetParamNormalized(track, fx, min_vel_idx, 0.0)
      end
    end
    if max_vel_idx >= 0 then
      local max_now = r.TrackFX_GetParamNormalized(track, fx, max_vel_idx)
      if max_now ~= nil and (tonumber(max_now) or 0) < 0.99 then
        r.TrackFX_SetParamNormalized(track, fx, max_vel_idx, 1.0)
      end
    end
  end

  local lanes = collect_lane_tracks(parent)
  if Lane.style(lanes) == "container" then
    for lane = 1, #lanes do
      open(Lane.resolve(lanes, lane))
    end
    return
  end

  each_child_track(parent, function(track)
    open(track, RS5K.find(track))
  end)
end

M.rs5k_pitch_param_cache = rs5k_pitch_param_cache
M.rs5k_obeys_note_off = rs5k_obeys_note_off
M.set_rs5k_obey_note_off = set_rs5k_obey_note_off

-- Everything the sequencer asks of these five is relative to the pad's own
-- setting: a step at zero is the pad as it was set up. Added here, at the one
-- door both playback and the export go through, so the two cannot disagree.
local function on_base(kind, write)
  return function(track, fx, value, dry)
    -- The drum engine gets a step's values with its note, from the sequencer
    -- itself. There is nothing to write beforehand and nothing to put back.
    if Drum.is(fx) then return false end
    local base = PadBase.get(track, fx, kind)
    if base ~= 0 then value = (tonumber(value) or 0) + base end
    return write(track, fx, value, dry)
  end
end
M.set_rs5k_pitch_semitones = on_base("pitch", set_rs5k_pitch_semitones)
M.set_rs5k_pan_percent = on_base("pan", set_rs5k_pan_percent)
M.set_rs5k_volume_db = on_base("volume", set_rs5k_volume_db)
M.set_rs5k_attack_ms = on_base("attack", set_rs5k_attack_ms)
M.set_rs5k_release_ms = on_base("release", set_rs5k_release_ms)

-- The pad's own value changes while a step may be sounding on top of it, so
-- what goes to the sampler is the new base plus whatever offset is there now.
local WRITERS = {
  pitch = M.set_rs5k_pitch_semitones,
  pan = M.set_rs5k_pan_percent,
  volume = M.set_rs5k_volume_db,
  attack = M.set_rs5k_attack_ms,
  release = M.set_rs5k_release_ms,
}
function M.set_pad_base(track, fx, kind, value, offset)
  if not PadBase.set(track, fx, kind, value) then return false end
  if Drum.is(fx) then return true end
  return WRITERS[kind](track, fx, offset or 0)
end
M.ensure_rack_velocity_response = ensure_rack_velocity_response

local function param_of(kind, track, fx)
  if kind == "pitch" then return M.resolve_rs5k_pitch_param_index(track, fx) end
  local ask = ({ pan = M.set_rs5k_pan_percent, volume = M.set_rs5k_volume_db,
    attack = M.set_rs5k_attack_ms, release = M.set_rs5k_release_ms })[kind]
  local ok, idx = ask(track, fx, 0, true)
  return ok and idx or -1
end

-- What a pad is set to. One that was set up in the sampler itself shows what is
-- there, until it is turned here. While a beat plays that may be a step's value,
-- so then it is not asked.
function M.pad_value(track, fx, kind, playing)
  local v = PadBase.stored(track, fx, kind)
  if v then return v end
  if playing then return 0 end
  local idx = param_of(kind, track, fx)
  if idx < 0 or not r.TrackFX_GetFormattedParamValue then return 0 end
  -- RS5K shows its pan as 0..1 with 0.50 in the middle, which cannot be told
  -- from a little to the right. Where it stands can.
  if kind == "pan" then
    return math.floor((tonumber(r.TrackFX_GetParamNormalized(track, fx, idx)) or 0.5) * 2000 + 0.5) / 10 - 100
  end
  local ok, text = r.TrackFX_GetFormattedParamValue(track, fx, idx, "")
  return ok and parse_param_display_number(text) or 0
end

return M
