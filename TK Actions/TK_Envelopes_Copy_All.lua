-- @noindex
-- TK Actions: copies the points of all envelopes of the selected tracks inside the time selection.
-- Paste them with TK_Envelopes_Paste_All.

local r = reaper
local TITLE = "TK Actions: copy envelopes"

local from, to = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
if from == to then
  r.MB("Make a time selection first.", TITLE, 0)
  return
end
if r.CountSelectedTracks(0) == 0 then
  r.MB("Select one or more tracks first.", TITLE, 0)
  return
end

local function round(time) return math.floor(time * 100000000 + 0.5) / 100000000 end
from, to = round(from), round(to)

local function value_at(env, time)
  local _, value = r.Envelope_Evaluate(env, time, 0, 0)
  return value
end

local out = {}
for i = 0, r.CountSelectedTracks(0) - 1 do
  local track = r.GetSelectedTrack(0, i)
  out[#out + 1] = r.CountTrackEnvelopes(track) .. ";"
  for j = 0, r.CountTrackEnvelopes(track) - 1 do
    local env, points = r.GetTrackEnvelope(track, j), {}
    for k = 0, r.CountEnvelopePoints(env) - 1 do
      local _, time, value, shape, tension = r.GetEnvelopePoint(env, k)
      if time >= from and time <= to then
        points[#points + 1] = (time - from) .. "," .. value .. "," .. shape .. "," .. tension .. ";"
      end
    end
    out[#out + 1] = #points .. "," .. value_at(env, from) .. "," .. value_at(env, to) .. "," .. (to - from) .. ";"
    out[#out + 1] = table.concat(points)
  end
  out[#out + 1] = "|"
end
r.SetExtState("TK_CopyAllEnvelopes", "CopiedData", table.concat(out), false)
