-- A copy of a kit with its samplers in a container.
--
-- REAPER gives every plug-in in a copy a new GUID, while the notes on the track
-- still speak of the old ones: which container is the kit, which sampler is
-- which pad, the names, the sound of a pad. All of it has to end up with the
-- right sampler, also when pads changed places. The window tests do the rest.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local fail = 0
local function check(label, ok, got)
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end

-- One plug-in in front, then a container. Addresses as REAPER makes them.
local BASE = 0x2000000
local tracks
local function find(track, fx)
  if fx < BASE then return track.fx[fx + 1] end
  local at = fx - BASE
  local top = #track.fx + 1
  local outer = track.fx[(at - 1) % top + 1]
  local child = (at - 1) // top
  if child == 0 then return outer end
  return outer and outer.inside and outer.inside[child]
end

reaper = {
  CountTracks = function() return #tracks end,
  GetTrack = function(_, i) return tracks[i + 1] end,
  GetProjectStateChangeCount = function() return 1 end,
  Undo_BeginBlock = function() end,
  Undo_EndBlock = function() end,
  TrackFX_GetCount = function(t) return #t.fx end,
  TrackFX_GetFXGUID = function(t, i) local f = find(t, i) return f and f.guid end,
  TrackFX_GetFXName = function(t, i) local f = find(t, i) return f ~= nil, f and f.name or "" end,
  TrackFX_GetNamedConfigParm = function(t, i, key)
    local f = find(t, i)
    if key == "container_count" and f and f.inside then return true, tostring(#f.inside) end
    if key == "fx_ident" and f then return true, f.ident or "" end
    return false, ""
  end,
  TrackFX_GetParamNormalized = function(t, i, p) local f = find(t, i) return p == 3 and f and f.note / 127 or 0 end,
  GetSetMediaTrackInfo_String = function(t, key, value, set)
    if set then t.ext[key] = value return true end
    return true, t.ext[key] or ""
  end,
}

local json = require("core.json")
local Rack = require("core.rack")
local Copies = require("core.copies")
local Pads = require("core.padnames")
local PadBase = require("core.seq.pad_base")

local function kit(prefix, notes)
  local inside = {}
  for i, note in ipairs(notes) do
    inside[i] = { name = "VSTi: ReaSamplOmatic5000 (Cockos)", ident = "reasamplomatic.dll", guid = prefix .. i, note = note }
  end
  return { ext = {}, fx = { { name = "VST: ReaEQ (Cockos)", guid = prefix .. "eq" }, { name = "Container", guid = prefix .. "box", inside = inside } } }
end
local function copy_of(track, prefix, notes)
  local copy = kit(prefix, notes)
  for key, value in pairs(track.ext) do copy.ext[key] = value end
  return copy
end

-- Pads 1 and 3 changed places: the list knows, and so do the notes.
local notes = { 38, 37, 36 }
local first = kit("a", notes)
tracks = { first }
Rack.mark_container(first, 1)
Rack.set_pad_order(first, { "a3", "a2", "a1" })
Pads.set(first, "a3", "One") Pads.set(first, "a2", "Two") Pads.set(first, "a1", "Three")
first.ext[PadBase.KEY] = json.encode({ a2 = { pitch = 7 } })

local copy = copy_of(first, "b", notes)
tracks = { first, copy }
check("the copy is no kit yet", Rack.container_fx(copy) == -1, Rack.container_fx(copy))
Copies.tidy()
check("the copy is a kit", Rack.container_fx(copy) == 1, Rack.container_fx(copy))
check("its pads in order", table.concat(Rack.pad_order(copy), " ") == "b3 b2 b1", table.concat(Rack.pad_order(copy), " "))
check("their names", table.concat(Rack.pad_names(copy, 1), " ") == "One Two Three", table.concat(Rack.pad_names(copy, 1), " "))
local base = json.decode(copy.ext[PadBase.KEY])
check("the sound of a pad", base.b2 and base.b2.pitch == 7 and base.a2 == nil, copy.ext[PadBase.KEY])
check("the first is as it was", Rack.container_fx(first) == 1 and table.concat(Rack.pad_order(first), " ") == "a3 a2 a1", table.concat(Rack.pad_order(first), " "))

-- A kit with fewer pads, not beginning at the first.
local short = kit("c", { 36, 39 })
Rack.mark_container(short, 1) Rack.set_pad_order(short, { "c1", "", "", "c2" }) Pads.set(short, "c2", "Fourth")
local short_copy = copy_of(short, "d", { 36, 39 })
tracks = { short, short_copy }
Copies.tidy()
check("pads that are not there", table.concat(Rack.pad_order(short_copy), "|") == "d1|||d2", table.concat(Rack.pad_order(short_copy), "|"))
check("the name of the fourth", Pads.get(short_copy, "d2") == "Fourth", Pads.get(short_copy, "d2"))

-- Its container taken away by hand: nothing to find, nothing to change.
local gone = copy_of(first, "e", notes)
table.remove(gone.fx, 2)
local before = gone.ext[Rack.MARKER]
tracks = { gone }
Copies.tidy()
check("a kit without samplers stays that way", gone.ext[Rack.MARKER] == before and Rack.container_fx(gone) == -1, gone.ext[Rack.MARKER])

-- A track that was never a kit.
local loose = kit("f", notes)
tracks = { loose }
Copies.tidy()
check("a container of your own is left alone", next(loose.ext) == nil, next(loose.ext))

print(fail == 0 and "ALL CHECKS PASSED" or fail .. " FAILED")
TEST_FAILED = fail
