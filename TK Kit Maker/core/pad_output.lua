-- Where a pad comes out, in a kit on the drum engine with everything on one track.
--
-- Output 1/2 is the track of the kit. The other fifteen pairs go to tracks of
-- their own over a send, so a pad, or a few of them together, can have a fader
-- and effects apart from the rest. What a pair goes to is read from the sends
-- every time: they are ordinary REAPER sends, for you to change.

local r = reaper
local Drum = require("core.drum")

local M = {}

local PAIRS = 15
local MARK = "P_EXT:TK_KIT_MAKER_PAD_OUT"

function M.can(row) return row ~= nil and row.container == true and Drum.is(row.fx) end

-- 0 is the track of the kit, 1..15 the other pairs.
function M.of(row) return math.floor((Drum.get(row.track, row.fx, "Output") or 0) + 0.5) end

-- The tracks the pairs go to: { [pair] = track }.
function M.tracks(host)
  local out = {}
  for i = 0, r.GetTrackNumSends(host, 0) - 1 do
    local from = math.floor(r.GetTrackSendInfo_Value(host, 0, i, "I_SRCCHAN") + 0.5)
    local pair = from >= 0 and (from & 1023) // 2 or 0
    if pair >= 1 and pair <= PAIRS and not out[pair] then out[pair] = r.GetTrackSendInfo_Value(host, 0, i, "P_DESTTRACK") end
  end
  return out
end

-- The ones that were made for pads, and not a track of yours that a send was
-- pointed at. Those from before they were marked stand right under the kit.
function M.own_tracks(host)
  local mine, out = {}, {}
  for _, track in pairs(M.tracks(host)) do mine[track] = true end
  local index, near = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER")), true
  for i = index, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    near = near and mine[track] == true
    local _, marked = r.GetSetMediaTrackInfo_String(track, MARK, "", false)
    if mine[track] and (near or marked == "1") then out[#out + 1] = track end
  end
  return out
end

function M.name(track)
  local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  if name and name ~= "" then return name end
  return "Track " .. math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
end

-- A plug-in on a track with two channels may have its other outputs unconnected.
local function connect(host, pair)
  if r.GetMediaTrackInfo_Value(host, "I_NCHAN") < pair * 2 + 2 then
    r.SetMediaTrackInfo_Value(host, "I_NCHAN", pair * 2 + 2)
  end
  local fx = Drum.engine_fx(host)
  for pin = pair * 2, pair * 2 + 1 do
    local low = pin < 32 and 1 << pin or 0
    if r.TrackFX_GetPinMappings(host, fx, 1, pin) ~= low then r.TrackFX_SetPinMappings(host, fx, 1, pin, low, 0) end
  end
end

function M.set(row, pair)
  if pair > 0 then connect(row.track, pair) end
  Drum.set(row.track, row.fx, "Output", pair)
end

local function free_pair(host, taken)
  local used = M.tracks(host)
  for pair = 1, PAIRS do if not used[pair] and not taken[pair] then return pair end end
end

-- A new track under the kit, and the pad to it. `taken` has the pairs that pads
-- are on. Returns the track, or nil when all fifteen are in use.
function M.new_track(row, name, taken)
  local host = row.track
  local pair = free_pair(host, taken)
  if not pair then return nil end
  local mine = {}
  for _, track in pairs(M.tracks(host)) do mine[track] = true end
  local index = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER"))
  local last = host
  -- (behind the ones that are there already, as long as they stand together)
  while r.GetMediaTrackInfo_Value(last, "I_FOLDERDEPTH") == 0 and index < r.CountTracks(0) and mine[r.GetTrack(0, index)] do
    last = r.GetTrack(0, index)
    index = index + 1
  end
  r.InsertTrackAtIndex(index, true)
  local track = r.GetTrack(0, index)
  if not track then return nil end
  -- The last one of a folder closes it, and that is the new one now.
  local depth = r.GetMediaTrackInfo_Value(last, "I_FOLDERDEPTH")
  if depth < 0 then
    r.SetMediaTrackInfo_Value(last, "I_FOLDERDEPTH", 0)
    r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", depth)
  end
  r.GetSetMediaTrackInfo_String(track, "P_NAME", name, true)
  r.GetSetMediaTrackInfo_String(track, MARK, "1", true)
  local colour = r.GetMediaTrackInfo_Value(host, "I_CUSTOMCOLOR")
  if colour ~= 0 then r.SetMediaTrackInfo_Value(track, "I_CUSTOMCOLOR", colour) end
  -- (as loud as it was: new tracks and sends may start anywhere)
  r.SetMediaTrackInfo_Value(track, "D_VOL", 1)
  local send = r.CreateTrackSend(host, track)
  for key, value in pairs({ I_SRCCHAN = pair * 2, I_DSTCHAN = 0, I_MIDIFLAGS = 31, I_SENDMODE = 0, D_VOL = 1, D_PAN = 0 }) do
    r.SetTrackSendInfo_Value(host, 0, send, key, value)
  end
  M.set(row, pair)
  r.TrackList_AdjustWindows(false)
  return track
end

return M
