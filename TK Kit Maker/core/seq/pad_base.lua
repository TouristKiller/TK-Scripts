-- The sound a pad starts from: its own pitch, pan, volume, attack and release.
--
-- The sequencer drives those five by writing them on the sampler, step by step,
-- and puts them at zero when it stops. So a pad turned down by hand was loud
-- again after one bar, and there was no such thing as "this snare, two
-- semitones lower". What is kept here is added to every value the sequencer
-- writes: a step at zero means "as the pad is", not "at zero".
--
-- A pad of the drum engine keeps these itself: a step's own values travel with
-- its note and never touch the pad. So there they are simply read and written.
--
-- Nothing stored means nothing added, which is what every rack made before this
-- has -- those play exactly as they did.

local r = reaper
local json = require("core.json")
local Drum = require("core.drum")

local M = {}

M.KEY = "P_EXT:TK_KIT_MAKER_PAD_BASE"
M.KINDS = { pitch = true, pan = true, volume = true, attack = true, release = true }

-- Undo and a project reload change the track behind our back, so what was read
-- is read again after this long. Short enough that nobody sees it, long enough
-- that sixteen lanes asking for five values do not decode JSON every frame.
local FRESH = 0.4

local cache = {}

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

-- Pads of a container rack share one track, so there the plugin itself is the
-- key. On a rack of tracks every pad has a track to itself and the key is
-- constant: a plugin gets a new GUID when a saved kit is loaded again, and its
-- settings should not be lost to that.
local function key_of(track, fx)
  if fx and fx >= 0x2000000 and r.TrackFX_GetFXGUID then
    return r.TrackFX_GetFXGUID(track, fx)
  end
  return "pad"
end

local function read(track)
  local entry = cache[track]
  local t = now()
  if entry and t - entry.at < FRESH and t >= entry.at then return entry.pads end
  if not r.GetSetMediaTrackInfo_String then return {} end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, M.KEY, "", false)
  raw = (ok and type(raw) == "string") and raw or ""
  if entry and entry.raw == raw then
    entry.at = t
    return entry.pads
  end
  local pads = {}
  if raw ~= "" then
    local decoded_ok, decoded = pcall(json.decode, raw)
    if decoded_ok and type(decoded) == "table" then pads = decoded end
  end
  cache[track] = { raw = raw, pads = pads, at = t }
  return pads
end

-- The stored value, or nil when this pad never had one.
function M.stored(track, fx, kind)
  if not track or not fx or fx < 0 then return nil end
  if Drum.is(fx) then return Drum.get(track, fx, Drum.KINDS[kind]) end
  local key = key_of(track, fx)
  local pad = key and read(track)[key]
  return type(pad) == "table" and tonumber(pad[kind]) or nil
end

function M.get(track, fx, kind)
  return M.stored(track, fx, kind) or 0
end

function M.set(track, fx, kind, value)
  if not track or not fx or fx < 0 or not M.KINDS[kind] then return false end
  if Drum.is(fx) then return Drum.set(track, fx, Drum.KINDS[kind], tonumber(value)) end
  local key = key_of(track, fx)
  if not key or not r.GetSetMediaTrackInfo_String then return false end
  local pads = read(track)
  local pad = type(pads[key]) == "table" and pads[key] or {}
  pads[key] = pad
  pad[kind] = tonumber(value)
  local ok, encoded = pcall(json.encode, pads)
  if not ok then return false end
  r.GetSetMediaTrackInfo_String(track, M.KEY, encoded, true)
  cache[track] = { raw = encoded, pads = pads, at = now() }
  return true
end

function M.forget()
  cache = {}
end

return M
