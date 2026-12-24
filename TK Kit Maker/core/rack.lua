-- What a rack IS, and how to find the one you are pointing at.
--
-- Today a rack is a folder track with a pad track under it per slot, and three
-- files each carry their own copy of "walk up until you hit a folder". This is
-- that walk, once -- and the place where a second kind of rack can be
-- recognised without every caller learning about it.
--
-- Nothing creates a container rack yet. The recognition is here first so that
-- when Phase 3 starts building them, every view already knows what it is
-- looking at.

local r = reaper
local Lane = require("core.lane")
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local SeqBus = require("core.seq_bus")
local PadOutput = require("core.pad_output")
local Pads = require("core.padnames")
local json = require("core.json")

local M = {}

-- Written on the TRACK, holding the container's FX GUID. Track ext state is
-- what this project already uses to mark things it owns (the sequencer's bus
-- carries P_EXT:TK_KIT_MAKER_SEQ_BUS the same way) and it survives in the
-- project file.
M.MARKER = "P_EXT:TK_KIT_MAKER_RACK"

-- Which plugin is which pad, in pad order, as FX GUIDs.
--
-- Without this a pad is only "the Nth child of the container", and that is a
-- position: drop an FX inside the container and every pad after it becomes the
-- one next door -- silently, because an address that resolves to the wrong
-- plugin looks exactly like one that resolves to the right plugin.
--
-- It is the third thing in this feature to need writing down for the same
-- reason. The container is found by GUID, pad names are keyed by GUID, and now
-- the pads themselves.
M.PAD_ORDER = "P_EXT:TK_KIT_MAKER_PAD_ORDER"

local function is_folder(track)
  if not track then return false end
  return (r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") or 0) > 0
end

-- ---------------------------------------------------------------------------
-- Folder racks -- what exists today
-- ---------------------------------------------------------------------------

-- The nearest folder at or above `track`.
--
-- The three views used to carry their own copy of this, and the Browser's
-- stopped after one level while the other two walked all the way up. That
-- looked like a difference worth preserving and is not one: GetParentTrack
-- returns the ENCLOSING FOLDER, so a parent is a folder by construction and the
-- one-level check can never fail where the walk would have succeeded. The two
-- answered identically in any project REAPER can produce; only the code
-- disagreed.
function M.folder_parent(track)
  local current = track
  while current do
    if is_folder(current) then return current end
    if not r.GetParentTrack then break end
    current = r.GetParentTrack(current)
  end
  return nil
end

function M.selected_parent()
  return M.folder_parent(r.GetSelectedTrack(0, 0))
end

-- ---------------------------------------------------------------------------
-- Everything on one track: the drum engine, or a container of samplers
-- ---------------------------------------------------------------------------

-- The container that holds this track's pads, or -1.
--
-- Found by GUID, not by index, and the reason is the same one that runs through
-- core/lane.lua: an FX index is a position in a chain, and positions move. A
-- user dropping an EQ at the top of the chain would repoint a stored index at
-- the EQ. An FX GUID is issued once and stays with the plugin, so it is the
-- only thing here worth writing down.
--
-- The scan is over top-level FX only, which is a handful, and it happens on use
-- rather than being cached -- for exactly the same reason.
function M.container_guid(track)
  if not track or not r.GetSetMediaTrackInfo_String then return "" end
  local ok, guid = r.GetSetMediaTrackInfo_String(track, M.MARKER, "", false)
  if not ok or not guid then return "" end
  return guid
end

-- Resolved through core/lane.lua so there is one GUID lookup in the program,
-- not two. A marker that outlives its container -- the user deleted it by hand
-- -- comes back as -1: not an error, just not a container rack any more.
function M.container_fx(track)
  return Lane.fx_index_by_guid(track, M.container_guid(track))
end

function M.mark_container(track, fx)
  if not track or not fx or fx < 0 then return false end
  if not r.TrackFX_GetFXGUID or not r.GetSetMediaTrackInfo_String then return false end
  local guid = r.TrackFX_GetFXGUID(track, fx)
  if not guid or guid == "" then return false end
  r.GetSetMediaTrackInfo_String(track, M.MARKER, guid, true)
  return true
end

function M.clear_container(track)
  if not track or not r.GetSetMediaTrackInfo_String then return false end
  r.GetSetMediaTrackInfo_String(track, M.MARKER, "", true)
  return true
end

-- ---------------------------------------------------------------------------

-- What kind of rack `track` belongs to, or nil for none.
--
--   { style = "container", track = ..., container = fx_index }
--   { style = "tracks",    parent = ... }
--
-- The container test comes first because a container rack is a single track and
-- could perfectly well be sitting inside a folder for tidiness -- in which case
-- the folder is not the rack, and asking about folders first would say it was.
function M.of(track)
  if not track then return nil end

  local cfx = M.container_fx(track)
  if cfx >= 0 then
    -- `container` is where it is right now, for a caller about to use it.
    -- `guid` is the part worth keeping.
    return { style = "container", track = track, container = cfx, guid = M.container_guid(track) }
  end

  local parent = M.folder_parent(track)
  if parent then
    return { style = "tracks", parent = parent }
  end
  return nil
end

function M.selected()
  return M.of(r.GetSelectedTrack(0, 0))
end

-- The track a rack keeps its data on -- its sequence, its patterns, its name.
-- For a folder rack that is the folder; for a container rack the rack IS one
-- track, so it is that track. Everything downstream that says `parent` wants
-- this, and wants it to be the same handle whichever shape the rack is.
function M.host(desc)
  if not desc then return nil end
  if desc.style == "container" then return desc.track end
  return desc.parent
end

function M.selected_host()
  return M.host(M.selected())
end

-- ---------------------------------------------------------------------------
-- Building a container rack
-- ---------------------------------------------------------------------------

-- One track, one marked container, `pads` samplers inside it, each answering to
-- one note from `base_note` upwards.
--
-- Structure only: no samples. Filling pads is the caller's job, exactly as it
-- is for a folder rack -- the Browser fills from a collection, the Kit Manager
-- leaves them empty, and neither wants this function to know about either.
--
-- Returns track, container_fx -- or nil and a reason.
--
-- Every insertion is CHECKED, and that is not defensiveness. Adding an FX at an
-- address REAPER does not understand can succeed at the wrong place: it lands
-- on the track instead of in the container and hands back a perfectly valid
-- index for it. The spike behind this feature was fooled exactly that way. So
-- the test is that the container gained a child, and a rack that cannot be
-- built is abandoned rather than half made.
function M.build_container(opts)
  opts = opts or {}
  local pads = math.max(1, math.floor(tonumber(opts.pads) or 16))
  local base_note = math.floor(tonumber(opts.base_note) or 36)

  if not r.TrackFX_AddByName or not r.TrackFX_GetNamedConfigParm then
    return nil, "this REAPER cannot make FX containers (needs REAPER 7)"
  end

  local index = opts.index
  if index == nil then
    local after = opts.insert_after
    index = after and math.floor(r.GetMediaTrackInfo_Value(after, "IP_TRACKNUMBER") or 0)
      or r.CountTracks(0)
  end

  r.InsertTrackAtIndex(index, true)
  local track = r.GetTrack(0, index)
  if not track then return nil, "could not create a track for the rack" end
  r.GetSetMediaTrackInfo_String(track, "P_NAME", opts.name or "Kit", true)

  local ci = r.TrackFX_AddByName(track, "Container", false, -1)
  if not ci or ci < 0 then
    return nil, "could not add an FX container (needs REAPER 7)"
  end
  if not M.mark_container(track, ci) then
    return nil, "could not mark the container as a rack"
  end

  for j = 1, pads do
    local before = Lane.container_count(track, ci)
    -- Worked out immediately before use, never carried between iterations.
    local addr = Lane.container_child_address(track, ci, j)
    r.TrackFX_AddByName(track, "ReaSamplOmatic5000 (Cockos)", false, -1000 - addr)

    if Lane.container_count(track, ci) ~= before + 1 then
      return nil, string.format("pad %d would not go into the container", j)
    end
    RS5K.set_note(track, Lane.container_child_address(track, ci, j), base_note + j - 1)
  end

  -- Written down while the rack is still exactly as it was built, which is the
  -- only moment position and identity are certainly the same thing.
  M.set_pad_order(track, M.pad_guids(track, ci))

  M.made = track
  return track, ci
end

-- The kit that was made last, until the window has taken note of it: a kit you
-- make is the one you want to see, also when the window was told to stay.
M.made = false

-- Which sampler new kits get. The user's choice; "rs5k" or the engine.
M.sampler = "engine"

-- Whether the tracks of the pads are low in the arrange view. The user's choice.
M.small = false
local SMALL = 24 -- pixels; REAPER makes it more when the theme wants that

function M.size_track(track)
  if M.small and track then r.SetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE", SMALL) end
end

-- The tracks of the pads of a kit, all of them. The track with the MIDI and the
-- drum engine is one to work on, so that one keeps its height. Once the choice
-- is off, only what is as high as we made it goes back.
function M.size_tracks(host)
  if not host or M.container_guid(host) ~= "" or not is_folder(host) then return end
  local depth = r.GetTrackDepth(host)
  for i = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER")), r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    local d = r.GetTrackDepth(track)
    if d <= depth then break end
    if d == depth + 1 and not SeqBus.track_is_seq_bus(track) then
      if M.small then
        M.size_track(track)
      elseif r.GetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE") == SMALL then
        r.SetMediaTrackInfo_Value(track, "I_HEIGHTOVERRIDE", 0)
      end
    end
  end
end

-- Whether the tracks of the pads are out of sight in REAPER. The user's choice.
M.hidden = false
local HIDDEN = "P_EXT:TK_KIT_MAKER_HIDDEN" -- where we took a track away: "tcp", "mcp" or both
local PLACES = { tcp = "B_SHOWINTCP", mcp = "B_SHOWINMIXER" }

function M.show_track(track)
  local _, was = r.GetSetMediaTrackInfo_String(track, HIDDEN, "", false)
  local now = ""
  for _, place in ipairs({ "tcp", "mcp" }) do
    local key, ours = PLACES[place], (was or ""):find(place, 1, true) ~= nil
    if M.hidden and (ours or r.GetMediaTrackInfo_Value(track, key) == 1) then
      r.SetMediaTrackInfo_Value(track, key, 0)
      now = now .. place .. " "
    elseif ours then
      r.SetMediaTrackInfo_Value(track, key, 1)
    end
  end
  if now ~= (was or "") then r.GetSetMediaTrackInfo_String(track, HIDDEN, now, true) end
end

-- Puts the tracks of the pads of a kit away, or back: only what was put away
-- from here. A kit on RS5k keeps them, as the notes are on those very tracks.
function M.show_tracks(host)
  if not host then return end
  if M.container_guid(host) ~= "" then
    for _, track in ipairs(PadOutput.own_tracks(host)) do M.show_track(track) end
    return
  end
  if not is_folder(host) then return end
  local depth = r.GetTrackDepth(host)
  for i = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER")), r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    local d = r.GetTrackDepth(track)
    if d <= depth then break end
    if d == depth + 1 and Drum.marked(track) then M.show_track(track) end
  end
end

-- The engine has sixteen pads, and more parameters than REAPER 6 can show a
-- plug-in to have.
function M.use_engine(pads)
  local version = tonumber(((r.GetAppVersion and r.GetAppVersion()) or ""):match("^%d+")) or 0
  return M.sampler ~= "rs5k" and (pads or Drum.PADS) <= Drum.PADS and version >= 7
end

-- A kit on the drum engine.
--
--   opts.tracks   a track per pad under a folder, else everything on one track
--   opts.pads     pad -> { sample_path, sample_name, range } for what goes on it
--   opts.name, opts.index, opts.insert_after
--
-- Returns the kit's track, or nil and a reason. Like the one below it is
-- checked as it goes, and whatever was made is taken away again when it fails:
-- half a kit is worse than none.
function M.build_engine(opts)
  opts = opts or {}
  local pads = opts.pads or {}
  local index = opts.index
  if index == nil then
    local after = opts.insert_after
    index = after and math.floor(r.GetMediaTrackInfo_Value(after, "IP_TRACKNUMBER") or 0) or r.CountTracks(0)
  end

  r.InsertTrackAtIndex(index, true)
  local host = r.GetTrack(0, index)
  if not host then return nil, "could not create a track for the kit" end
  r.GetSetMediaTrackInfo_String(host, "P_NAME", opts.name or "Kit", true)

  local made = { host }
  local function fail(why)
    for i = #made, 1, -1 do r.DeleteTrack(made[i]) end
    return nil, why or "could not add the drum engine"
  end

  SeqBus.ensure_installed()
  local player = host
  if opts.tracks then
    r.SetMediaTrackInfo_Value(host, "I_FOLDERDEPTH", 1)
    for pad = 1, Drum.PADS do
      r.InsertTrackAtIndex(index + pad, true)
      local track = r.GetTrack(0, index + pad)
      if not track then return fail("could not create the pad tracks") end
      made[#made + 1] = track
      local item = pads[pad]
      r.GetSetMediaTrackInfo_String(track, "P_NAME", item and item.sample_name or string.format("Pad %02d", pad), true)
      Drum.mark(track, pad)
      r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", pad == Drum.PADS and -1 or 0)
    end
    player = SeqBus.create_bus(host)
    if not player then return fail("could not create the kit's MIDI track") end
    r.GetSetMediaTrackInfo_String(player, "P_NAME", "Drum engine", true)
    r.SetMediaTrackInfo_Value(player, "D_VOL", 1) -- (whatever new tracks start at)
    made[#made + 1] = player
  end

  SeqBus.add_fx_at(player, SeqBus.engine_id_for(host), 0)
  local fx, why = Drum.add(player)
  if fx < 0 then return fail(why) end
  if not opts.tracks then M.mark_container(player, fx) end

  local paths = {}
  for pad = 1, Drum.PADS do
    local item = pads[pad]
    if item then
      paths[pad] = item.sample_path
      if item.range then
        Drum.set(player, Drum.address(pad), "End", item.range[2])
        Drum.set(player, Drum.address(pad), "Start", item.range[1])
      end
    end
    if opts.tracks then Drum.set(player, Drum.address(pad), "Output", pad - 1) end
  end
  Drum.fill(player, paths)

  if opts.tracks then
    SeqBus.ensure_bus_sends(player, { table.unpack(made, 2, Drum.PADS + 1) })
    M.size_tracks(host)
    M.show_tracks(host)
  else
    M.set_pad_order(player, M.pad_guids(player, Drum.engine_fx(player)))
    for pad = 1, Drum.PADS do
      local item = pads[pad]
      Pads.suggest(player, "pad" .. pad, item and item.sample_name or string.format("Pad %02d", pad))
    end
  end
  M.made = host
  return host
end

-- One more pad for a kit that has a track per pad: a track with an empty
-- sampler, or with a pad of the engine when the folder plays through that.
--
-- It goes in front of the track `before`, or at the end of the folder. Where it
-- goes matters: the sequencer counts the tracks of the folder to know which is
-- which lane. Returns the track, or nil.
function M.add_track_pad(host, pad, note, before)
  local level = r.GetTrackDepth(host) + 1
  local index, last
  if before then
    index = math.floor(r.GetMediaTrackInfo_Value(before, "IP_TRACKNUMBER")) - 1
  else
    index = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER"))
    while index < r.CountTracks(0) and r.GetTrackDepth(r.GetTrack(0, index)) >= level do
      last = r.GetTrack(0, index)
      index = index + 1
    end
    if not last then return nil end
  end
  local deep = last and r.GetTrackDepth(last)
  r.InsertTrackAtIndex(index, true)
  local track = r.GetTrack(0, index)
  if not track then return nil end
  if last then
    -- The last track closes this folder, and maybe others around it. It goes on
    -- closing what is inside this one; the rest is for the new last track.
    local closes = r.GetMediaTrackInfo_Value(last, "I_FOLDERDEPTH")
    r.SetMediaTrackInfo_Value(last, "I_FOLDERDEPTH", level - deep)
    r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", closes - (level - deep))
  end
  r.GetSetMediaTrackInfo_String(track, "P_NAME", string.format("Pad %02d", pad), true)
  M.size_track(track)
  local fx = RS5K.ensure(track, note)
  if fx < 0 then
    if last then r.SetMediaTrackInfo_Value(last, "I_FOLDERDEPTH", r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") + level - deep) end
    r.DeleteTrack(track)
    return nil
  end
  RS5K.set_note(track, fx, note)
  return track
end

-- One more pad for a kit on one track: an empty sampler at the end of its
-- container, written down as pad `pad`. Returns whether it is there.
function M.add_container_pad(desc, pad, note)
  local track, ci = desc.track, desc.container
  if Drum.is_engine(track, ci) then return false end
  local before = Lane.container_count(track, ci)
  -- A kit from before the order was written down goes by position until now.
  local order = M.pad_order(track)
  if #order == 0 then order = M.pad_guids(track, ci) end
  r.TrackFX_AddByName(track, RS5K.NAME, false, -1000 - Lane.container_child_address(track, ci, before + 1))
  if Lane.container_count(track, ci) ~= before + 1 then return false end
  local fx = Lane.container_child_address(track, ci, before + 1)
  RS5K.set_note(track, fx, note)
  local guid = r.TrackFX_GetFXGUID(track, fx)
  for i = #order + 1, pad do order[i] = "" end
  order[pad] = guid
  M.set_pad_order(track, order)
  Pads.suggest(track, guid, string.format("Pad %02d", pad))
  return true
end

-- The FX GUIDs of a container rack's pads, in pad order. This is what pad names
-- are keyed by, and what prunes the ones whose pad has gone.
function M.pad_guids(track, container_fx)
  local out = {}
  if not track or not container_fx or container_fx < 0 then return out end
  if not r.TrackFX_GetFXGUID then return out end
  if Drum.is_engine(track, container_fx) then
    -- Pads of the engine cannot move, so their number is all the name they need.
    for j = 1, Drum.PADS do out[j] = "pad" .. j end
    return out
  end
  for j = 1, Lane.container_count(track, container_fx) do
    out[j] = r.TrackFX_GetFXGUID(track, Lane.container_child_address(track, container_fx, j))
  end
  return out
end

-- The recorded pad order, or an empty table. Callers treat an empty one as
-- "fall back to position", which is what a rack built before this existed has.
function M.pad_order(track)
  if not track or not r.GetSetMediaTrackInfo_String then return {} end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, M.PAD_ORDER, "", false)
  if not ok or not raw or raw == "" then return {} end
  local decoded_ok, decoded = pcall(json.decode, raw)
  if not decoded_ok or type(decoded) ~= "table" then return {} end

  local out = {}
  for i, guid in ipairs(decoded) do
    out[i] = type(guid) == "string" and guid or ""
  end
  return out
end

function M.set_pad_order(track, guids)
  if not track or not r.GetSetMediaTrackInfo_String then return false end
  local clean = {}
  for i, guid in ipairs(guids or {}) do
    clean[i] = type(guid) == "string" and guid or ""
  end
  local ok, encoded = pcall(json.encode, clean)
  if not ok or not encoded then return false end
  r.GetSetMediaTrackInfo_String(track, M.PAD_ORDER, encoded, true)
  return true
end

-- The stored name of each pad, in pad order, "" where none is stored.
--
-- Here rather than left to the caller because it is two lookups that belong
-- together: the GUIDs, and then the names keyed by them.
function M.pad_names(track, container_fx)
  local out = {}
  -- Which sampler is which pad is written down; where it sits in the container
  -- only says so for a kit from before that was done.
  local order = M.pad_order(track)
  for j, guid in ipairs(#order > 0 and order or M.pad_guids(track, container_fx)) do
    out[j] = Pads.get(track, guid)
  end
  return out
end

return M
