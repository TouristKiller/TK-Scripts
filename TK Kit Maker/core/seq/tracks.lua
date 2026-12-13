-- The rack as the sequencer sees it: which track or pad belongs to which lane,
-- what a lane is called, and which note it answers to.

local r = reaper
local RS5K = require("core.rs5k")
local Lane = require("core.lane")
local Rack = require("core.rack")
local Const = require("core.seq.const")
local Util = require("core.seq.util")

local M = {}

local BASE_NOTE = Const.BASE_NOTE
local BUS_MARKER = Const.BUS_MARKER
local GRID_SLOTS = Const.GRID_SLOTS
local clamp = Util.clamp
local file_stem = Util.file_stem

local function get_track_index0(track)
  return math.floor((r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 1) - 1)
end

local function track_is_seq_bus(track)
  if not track or not r.GetSetMediaTrackInfo_String then return false end
  local ok, v = r.GetSetMediaTrackInfo_String(track, BUS_MARKER, "", false)
  return ok and v ~= nil and v ~= ""
end

local function each_child_track(parent, fn)
  if not parent then return end
  local parent_depth = r.GetTrackDepth(parent)
  local parent_idx = get_track_index0(parent)
  local track_count = r.CountTracks(0)
  for i = parent_idx + 1, track_count - 1 do
    local tr = r.GetTrack(0, i)
    if r.GetTrackDepth(tr) <= parent_depth then
      break
    end
    if not track_is_seq_bus(tr) then
      fn(tr, i)
    end
  end
end

-- One rule, in core/rs5k.lua. The sequencer, the Browser and the Kit Manager each
-- had their own, and where they disagreed the Browser stacked a second RS5K on
-- a pad instead of replacing its sample.
local function get_rs5k_file(track, fx)
  if not track or fx == nil or fx < 0 then return nil end
  return RS5K.file(track, fx)
end

local function track_name(track)
  if not track or not r.GetSetMediaTrackInfo_String then return "" end
  local ok, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  if ok and name and name ~= "" then
    return tostring(name)
  end
  return ""
end

local function detect_lane_role_name(text)
  local raw = tostring(text or ""):lower()
  local compact = raw:gsub("[^%w]+", "")
  local words = " " .. raw:gsub("[^%w]+", " ") .. " "
  local function has_word(token)
    return words:find(" " .. token .. " ", 1, true) ~= nil
  end
  local function has_any_word(tokens)
    for i = 1, #tokens do
      if has_word(tokens[i]) then return true end
    end
    return false
  end
  local function has_any_compact(tokens)
    for i = 1, #tokens do
      if compact:find(tokens[i], 1, true) then return true end
    end
    return false
  end

  local has_hh_core = has_any_compact({ "hihat", "hat", "hh" }) or has_any_word({ "hihat", "hat", "hats", "hh" })
  local has_hh_open = has_any_compact({ "openhihat", "openhat", "hihatopen", "hhopen", "ohh" }) or has_any_word({ "openhihat", "openhat", "openhh", "ohh" })
  local has_hh_closed = has_any_compact({ "closedhihat", "closedhat", "hihatclosed", "hhclosed", "chh" }) or has_any_word({ "closedhihat", "closedhat", "closedhh", "chh" })
  if has_hh_open or ((has_word("open") or has_word("opened")) and has_hh_core) then
    return "Hihat(o)"
  end
  if has_hh_closed or ((has_word("closed") or has_word("close")) and has_hh_core) then
    return "Hihat(c)"
  end
  if has_hh_core then
    return "Hihat(c)"
  end
  if has_any_compact({ "kick", "bassdrum", "bassdr", "808kick", "909kick" }) or has_any_word({ "kick", "bd", "kik", "kck" }) then
    return "Kick"
  end
  if has_any_compact({ "snare", "rimsnare" }) or has_any_word({ "snare", "snr", "sd", "rim" }) then
    return "Snare"
  end
  if has_any_compact({ "clap" }) or has_any_word({ "clap", "handclap" }) then
    return "Clap"
  end
  if has_any_compact({ "tom", "floor", "hightom", "lowtom" }) or has_any_word({ "tom", "toms" }) then
    return "Tom"
  end
  if has_any_compact({ "pad", "ambientpad", "atmospad", "texturepad" }) or has_any_word({ "pad", "pads" }) then
    return "Pad"
  end
  if has_any_compact({ "bass", "subbass", "reese", "bassline", "sub" }) or has_any_word({ "bass", "sub", "reese" }) then
    return "Bass"
  end
  if has_any_compact({ "guitar", "gtr" }) or has_any_word({ "guitar", "gtr", "gt" }) then
    return "Guitar"
  end
  if has_any_compact({ "synth", "poly", "lead", "pluck" }) or has_any_word({ "synth", "poly", "lead", "pluck" }) then
    return "Synth"
  end
  if has_any_compact({ "perc", "percussion", "shaker", "tamb", "conga", "bongo", "cowbell" }) or has_any_word({ "perc", "percussion", "shaker", "tamb", "conga", "bongo", "cowbell" }) then
    return "Perc"
  end
  if has_any_compact({ "crash" }) or has_any_word({ "crash" }) then
    return "Crash"
  end
  if has_any_compact({ "splash" }) or has_any_word({ "splash" }) then
    return "Splash"
  end
  if has_any_compact({ "ride" }) or has_any_word({ "ride" }) then
    return "Ride"
  end
  if has_any_compact({ "china" }) or has_any_word({ "china" }) then
    return "China"
  end
  if has_any_compact({ "cymbal" }) or has_any_word({ "cym", "cymbal" }) then
    return "Cymbal"
  end
  if has_any_compact({ "fx", "sfx", "impact", "noise", "sweep" }) or has_any_word({ "fx", "sfx", "impact", "noise", "sweep" }) then
    return "FX"
  end
  -- Last: "Cowbell 808" is a cowbell, and only a sample that says no more than
  -- 808 is called that.
  if has_any_compact({ "808", "tr808" }) or has_any_word({ "808" }) then
    return "808"
  end
  return "Other"
end

local function build_lane_auto_names(lane_tracks)
  local out = {}
  -- A container rack's pads have no track to take a name from -- all sixteen
  -- share one -- so the fallback is the pad name stored on the rack. Read once
  -- for the whole rack rather than per lane: it is one blob either way.
  local pad_names = nil
  if Lane.style(lane_tracks) == "container" and lane_tracks[1] then
    local host = lane_tracks[1]
    pad_names = Rack.pad_names(host, Rack.container_fx(host))
  end
  for lane = 1, GRID_SLOTS do
    local lane_track = lane_tracks and lane_tracks[lane] or nil
    local source = ""
    if lane_track then
      local lane_fx = Lane.fx(lane_tracks, lane)
      local sample_file = lane_fx >= 0 and get_rs5k_file(lane_track, lane_fx) or nil
      if sample_file and sample_file ~= "" then
        source = file_stem(sample_file)
      end
      if source == "" then
        source = pad_names and (pad_names[lane] or "") or track_name(lane_track)
      end
    end
    out[lane] = string.format("%02d %s", lane, detect_lane_role_name(source))
  end
  return out
end

-- The lanes of the rack under `parent`, as an array indexed by lane.
--
-- Tagged with the rack style on the way out, which is what Lane.fx reads to
-- decide where a lane's sampler is. It is a plain array otherwise, exactly as
-- it always was -- every `#lane_tracks` and `lane_tracks[i]` in the sequencer is
-- untouched by the tag, and that is the point of putting it there rather than
-- changing the shape.
local function collect_lane_tracks(parent)
  local out = {}
  if not parent then return Lane.track_rack(out, parent) end

  -- A container rack is one track, so there are no children to walk: the pads
  -- are FX inside it. Asked of the host track rather than passed in, so all six
  -- callers stay as they are.
  local desc = Rack.of(parent)
  if desc and desc.style == "container" then
    local pads = math.min(GRID_SLOTS, Lane.container_count(desc.track, desc.container))
    return Lane.container_rack(desc.track, desc.guid, Rack.pad_order(desc.track), pads)
  end

  local parent_depth = r.GetTrackDepth(parent)
  local direct_depth = parent_depth + 1
  local parent_idx = get_track_index0(parent)
  local track_count = r.CountTracks(0)
  for i = parent_idx + 1, track_count - 1 do
    local tr = r.GetTrack(0, i)
    local depth = r.GetTrackDepth(tr)
    if depth <= parent_depth then
      break
    end
    if depth == direct_depth then
      if not track_is_seq_bus(tr) then
        out[#out + 1] = tr
        if #out >= GRID_SLOTS then
          break
        end
      end
    end
  end
  return Lane.track_rack(out, parent)
end

-- Which lane a track IS, for keeping the lane selection in step with the track
-- selection in the arrange view.
--
-- A container rack has no answer to this and must not invent one: all sixteen
-- lanes are the same track, so the first match is always lane 1. Returning it
-- would pin the selection to lane 1 on every frame and make the other fifteen
-- unselectable -- the lane you clicked would spring back before you let go.
-- With no answer the selection is simply internal, which is what it has to be
-- when there is only one track to select.
local function lane_index_for_track(lane_tracks, track)
  if not lane_tracks or not track then return nil end
  if Lane.style(lane_tracks) ~= "tracks" then return nil end
  for lane = 1, #lane_tracks do
    if lane_tracks[lane] == track then
      return lane
    end
  end
  return nil
end

local function find_note_filter_fx(track)
  if not track then return -1 end
  local function normalize_name(name)
    local lower = (name or ""):lower()
    return lower:gsub("[^a-z0-9]", "")
  end

  local function is_note_filter_name(name)
    local lower = (name or ""):lower()
    if lower:find("midi_note_filter", 1, true) then return true end
    if lower:find("midi note filter", 1, true) then return true end
    local normalized = normalize_name(lower)
    return normalized:find("midinotefilter", 1, true) ~= nil
  end

  local count = r.TrackFX_GetCount(track)
  for i = 0, count - 1 do
    local ok, name = r.TrackFX_GetFXName(track, i, "")
    if ok and is_note_filter_name(name) then
      return i
    end
  end
  return -1
end

local function get_note_filter_note(track, fx)
  if not track or fx == nil or fx < 0 or not r.TrackFX_GetParamNormalized then return nil end
  local value = r.TrackFX_GetParamNormalized(track, fx, 0)
  if value == nil then return nil end
  return clamp(math.floor((tonumber(value) or 0) * 128 + 0.5), 0, 127)
end

local function rs5k_note_for_track(track, fallback_note, fx_hint)
  local fallback = clamp(math.floor(tonumber(fallback_note) or BASE_NOTE), 0, 127)
  local fx = (fx_hint and fx_hint >= 0) and fx_hint or RS5K.find(track)
  local n = RS5K.note(track, fx)
  return n and clamp(n, 0, 127) or fallback
end

-- Which note a lane's pad answers to, for the MIDI export.
--
-- `fx_hint` is the pad we already know about, and it beats anything found by
-- searching the track. It has to: in a container rack all sixteen pads sit on
-- one track, so a search there answers the same for every lane -- and the first
-- top-level FX it would find is the container or the engine, neither of which
-- has a note range to read. Without the hint the export would be reading
-- parameter 3 of the wrong plugin and calling it a note.
local function track_note_for_export(track, fallback_note, fx_hint)
  if fx_hint and fx_hint >= 0 then
    return rs5k_note_for_track(track, fallback_note, fx_hint)
  end
  local note_filter_fx = find_note_filter_fx(track)
  local note_filter_note = note_filter_fx >= 0 and get_note_filter_note(track, note_filter_fx) or nil
  if note_filter_note ~= nil then
    return note_filter_note
  end
  local fx = RS5K.find(track)
  if fx >= 0 then
    return rs5k_note_for_track(track, fallback_note)
  end
  return clamp(math.floor(tonumber(fallback_note) or BASE_NOTE), 0, 127)
end

M.each_child_track = each_child_track
M.track_name = track_name
M.detect_lane_role_name = detect_lane_role_name
M.build_lane_auto_names = build_lane_auto_names
M.detect_lane_role_name = detect_lane_role_name
M.collect_lane_tracks = collect_lane_tracks
M.lane_index_for_track = lane_index_for_track
M.track_note_for_export = track_note_for_export

return M
