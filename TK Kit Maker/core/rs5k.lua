-- The sampler of a pad: recognising it, and the few things everybody asks of it.
--
-- That is a ReaSamplOmatic, or a pad in the drum engine. Both come as a track
-- and an FX number; core/drum.lua says which numbers are the engine's. Nobody
-- outside this file has to know which of the two a pad has.
--
-- ---------------------------------------------------------------------------
--
-- This used to live in two places with two different rules: the Kit Manager
-- matched the plugin name, probed FILE0 to catch renamed instances, and also
-- scanned record-input FX; the Browser matched the name and nothing else. A pad
-- whose RS5K had been renamed was therefore invisible to the Browser, which
-- responded by adding a SECOND instance beside it -- and still reported the pad
-- as filled, because loading into the fresh instance succeeded.
--
-- One rule, one place. Both views call this.

local r = reaper
local Drum = require("core.drum")
local M = {}

M.NAME = "ReaSamplOmatic5000 (Cockos)"

-- Record-input FX live in their own index space.
local REC_FX_BASE = 0x1000000

local function fx_name(track, fx)
  local a, b = r.TrackFX_GetFXName(track, fx, "")
  -- Older bindings return just the name, newer ones return retval + buffer.
  if type(a) == "string" then return a end
  if a and type(b) == "string" then return b end
  return nil
end
M.fx_name = fx_name

function M.looks_like(track, fx)
  if not track or fx == nil or fx < 0 then return false end
  if Drum.is(fx) then return true end

  local name = fx_name(track, fx)
  local lower = name and name:lower() or ""
  if lower:find("reasamplomatic", 1, true) or lower:find("rs5k", 1, true) then
    return true
  end

  -- Renamed instances keep answering to FILE0, which nothing else does.
  if r.TrackFX_GetNamedConfigParm then
    local ok, path = r.TrackFX_GetNamedConfigParm(track, fx, "FILE0")
    if ok and path ~= nil then return true end
  end
  return false
end

-- Names a note on the track that carries the rack's MIDI, so the piano roll
-- reads "Kick" rather than C2. Only called with a role we actually know: with
-- no name set REAPER keeps showing the pad track's own name, which is the
-- sample filename -- a better fallback than anything we could invent.
function M.set_note_name(track, note, name)
  if not track or not name or name == "" then return false end
  if not r.SetTrackMIDINoteNameEx then return false end
  return r.SetTrackMIDINoteNameEx(0, track, math.floor(note), -1, name) == true
end

-- FX index of the first RS5K on the track, or -1. Record-input FX are searched
-- too, since a rack pad may carry its sampler there.
-- Parameter lookup by name, cached per instance.
--
-- RS5K's parameter numbers are not a promise, so they are found by name and
-- remembered. The names are matched loosely because they have been spelled
-- differently across versions, and a wrong index would set some other control
-- entirely -- pitch, or volume -- with no error to show for it.
local param_cache = {}

-- Exact name first, and only then a loose match -- because RS5K has more than
-- one parameter whose name ends in "start offset":
--
--     Sample start offset    0.000        <- a fraction of the file
--     Loop start offset      0.00 ms      <- a time
--
-- A loose search for "start offs" matches both, and today it happens to find
-- the right one only because that one is listed first. Setting the other would
-- put a fraction into a millisecond field and leave the slice where it was,
-- with nothing to show that anything went wrong.
function M.param_index(track, fx, exact, loose)
  if not track or not fx or fx < 0 or Drum.is(fx) then return -1 end
  if not r.TrackFX_GetNumParams or not r.TrackFX_GetParamName then return -1 end
  local key = tostring(track) .. "#" .. tostring(fx) .. "#" .. exact
  local hit = param_cache[key]
  if hit ~= nil then return hit end

  local names = {}
  local count = r.TrackFX_GetNumParams(track, fx) or 0
  for i = 0, count - 1 do
    local ok, name = r.TrackFX_GetParamName(track, fx, i, "")
    names[i] = ok and tostring(name):lower() or ""
  end

  local found = -1
  for i = 0, count - 1 do
    if names[i] == exact then found = i break end
  end
  if found < 0 and loose then
    -- The fallback still refuses anything about looping, which is the one
    -- family of names this could collide with.
    for i = 0, count - 1 do
      if names[i]:find(loose, 1, true) and not names[i]:find("loop", 1, true) then
        found = i
        break
      end
    end
  end

  param_cache[key] = found
  return found
end

-- Where in the file a pad starts and stops, as 0..1.
--
-- This is what makes slicing a loop cost nothing: the same file goes on every
-- pad and only these two numbers differ. They stay adjustable afterwards, which
-- is the point -- a loop with swing never lands on an even division, so the
-- slice has to be movable by hand after the fact.
function M.set_range(track, fx, start01, stop01)
  if Drum.is(fx) then
    start01 = math.max(0, math.min(1, tonumber(start01) or 0))
    stop01 = math.max(0, math.min(1, tonumber(stop01) or 1))
    if stop01 <= start01 then return false, "the slice has no length" end
    return Drum.set(track, fx, "End", stop01) and Drum.set(track, fx, "Start", start01)
  end
  local a = M.param_index(track, fx, "sample start offset", "start offs")
  local b = M.param_index(track, fx, "sample end offset", "end offs")
  if a < 0 or b < 0 then return false, "this RS5K has no start/end offset parameters" end
  if not r.TrackFX_SetParamNormalized then return false, "cannot set FX parameters" end

  start01 = math.max(0, math.min(1, tonumber(start01) or 0))
  stop01 = math.max(0, math.min(1, tonumber(stop01) or 1))
  if stop01 <= start01 then return false, "the slice has no length" end

  -- End first. Moving the start past the old end would be rejected or clamped
  -- by the plugin, and the pad would come out silent.
  r.TrackFX_SetParamNormalized(track, fx, b, stop01)
  r.TrackFX_SetParamNormalized(track, fx, a, start01)
  return true
end

-- The one note a pad answers to.
--
-- Parameters 3 and 4 are the note range, low and high, and setting both to the
-- same value is what makes an instance a pad rather than a keyboard split. They
-- are addressed by number rather than by name, as every other caller in this
-- program does -- the two have never moved, and the loose name search that
-- protects the start/end offsets is not worth the risk of matching some other
-- range parameter here.
--
-- This is also what separates the pads of a container rack, where sixteen
-- instances share one track and one MIDI stream: each takes its own note and
-- ignores the rest.
function M.set_note(track, fx, note)
  -- Pads of the engine follow each other from C1 up; which note is which pad is
  -- not something to set.
  if Drum.is(fx) then return Drum.note(fx) == note end
  if not track or not fx or fx < 0 or not r.TrackFX_SetParamNormalized then return false end
  local n = math.max(0, math.min(127, math.floor(tonumber(note) or 0))) / 127
  r.TrackFX_SetParamNormalized(track, fx, 3, n)
  r.TrackFX_SetParamNormalized(track, fx, 4, n)
  return true
end

function M.get_range(track, fx)
  if Drum.is(fx) then return Drum.get(track, fx, "Start"), Drum.get(track, fx, "End") end
  local a = M.param_index(track, fx, "sample start offset", "start offs")
  local b = M.param_index(track, fx, "sample end offset", "end offs")
  if a < 0 or b < 0 or not r.TrackFX_GetParamNormalized then return nil end
  return r.TrackFX_GetParamNormalized(track, fx, a),
         r.TrackFX_GetParamNormalized(track, fx, b)
end

function M.find(track)
  if not track then return -1 end

  local count = r.TrackFX_GetCount(track)
  for i = 0, count - 1 do
    if M.looks_like(track, i) then return i end
  end

  if r.TrackFX_GetRecCount then
    local rec_count = r.TrackFX_GetRecCount(track)
    for i = 0, rec_count - 1 do
      local fx = REC_FX_BASE + i
      if M.looks_like(track, fx) then return fx end
    end
  end
  -- No sampler of its own, but perhaps a pad in the engine of its folder.
  return Drum.find(track)
end

-- The file on a pad, or nil.
function M.file(track, fx)
  if not track or fx == nil or fx < 0 then return nil end
  if Drum.is(fx) then return Drum.file(track, fx) end
  if not r.TrackFX_GetNamedConfigParm then return nil end
  local ok, path = r.TrackFX_GetNamedConfigParm(track, fx, "FILE0")
  if ok and path and path ~= "" then return tostring(path) end
  return nil
end

function M.load(track, fx, path)
  if not track or not fx or fx < 0 or not path then return false end
  if Drum.is(fx) then return Drum.load(track, fx, path) end
  if not r.TrackFX_SetNamedConfigParm(track, fx, "FILE0", path) then return false end
  r.TrackFX_SetNamedConfigParm(track, fx, "DONE", "")
  return true
end

-- Takes the file off a pad.
function M.unload(track, fx)
  if not track or not fx or fx < 0 then return false end
  if Drum.is(fx) then return Drum.load(track, fx, "") end
  if not r.TrackFX_SetNamedConfigParm(track, fx, "-FILE*", "") then return false end
  r.TrackFX_SetNamedConfigParm(track, fx, "DONE", "")
  return true
end

-- The note a pad answers to, or nil.
function M.note(track, fx)
  if not track or not fx or fx < 0 then return nil end
  if Drum.is(fx) then return Drum.note(fx) end
  local n = r.TrackFX_GetParamNormalized and r.TrackFX_GetParamNormalized(track, fx, 3)
  return n and math.floor(n * 127 + 0.5) or nil
end

-- Whether the sample stops when the note does.
function M.obeys_note_off(track, fx)
  if not track or not fx or fx < 0 then return false end
  if Drum.is(fx) then return Drum.obeys_note_off(track, fx) end
  if not r.TrackFX_GetParamNormalized then return false end
  return (tonumber(r.TrackFX_GetParamNormalized(track, fx, 11)) or 0) > 0.5
end

function M.set_obey_note_off(track, fx, on)
  if not track or not fx or fx < 0 then return false end
  if Drum.is(fx) then return Drum.set_play(track, fx, on == true, Drum.reversed(track, fx)) end
  if not r.TrackFX_SetParamNormalized then return false end
  r.TrackFX_SetParamNormalized(track, fx, 11, on and 1 or 0)
  return true
end

-- The sampler of a pad track, put there when it has none. In a kit that plays
-- through the engine that is the pad of this note, when no other track has it.
function M.ensure(track, note)
  local fx = M.find(track)
  if fx >= 0 or not track then return fx end
  local parent = r.GetParentTrack and r.GetParentTrack(track)
  local bus = Drum.folder_bus(parent)
  local pad = note and math.floor(note) - Drum.FIRST_NOTE + 1
  if bus and pad and pad >= 1 and pad <= Drum.PADS then
    local taken = false
    for i = 0, r.CountTracks(0) - 1 do
      local other = r.GetTrack(0, i)
      if other ~= track and r.GetParentTrack(other) == parent and Drum.marked(other) == pad then taken = true end
    end
    if not taken then
      Drum.mark(track, pad)
      return M.find(track)
    end
  end
  return r.TrackFX_AddByName(track, M.NAME, false, -1)
end

-- Takes the sampler off a track. Returns whether there was one.
function M.remove(track)
  local fx = M.find(track)
  if fx < 0 then return false end
  if Drum.is(fx) then
    Drum.load(track, fx, "")
    Drum.mark(track, nil)
    return true
  end
  return r.TrackFX_Delete(track, fx) == true
end

return M
