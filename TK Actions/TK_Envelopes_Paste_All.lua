-- @noindex
-- TK Actions: pastes the envelopes of TK_Envelopes_Copy_All on the selected tracks, at the edit cursor.

local r = reaper

local function read(text)
  local tracks = {}
  for part in text:gmatch("[^|]+") do
    local fields, track, at = {}, {}, 2
    for field in part:gmatch("[^;]+") do fields[#fields + 1] = field end
    for _ = 1, tonumber(fields[1]) or 0 do
      local count, first, last, length = fields[at]:match("([^,]+),([^,]+),([^,]+),([^,]+)")
      local env = { first = tonumber(first), last = tonumber(last), length = tonumber(length), points = {} }
      at = at + 1
      for _ = 1, tonumber(count) do
        local time, value, shape, tension = fields[at]:match("([^,]+),([^,]+),([^,]+),([^,]+)")
        env.points[#env.points + 1] = { tonumber(time), tonumber(value), tonumber(shape), tonumber(tension) }
        at = at + 1
      end
      track[#track + 1] = env
    end
    tracks[#tracks + 1] = track
  end
  return tracks
end

local text = r.GetExtState("TK_CopyAllEnvelopes", "CopiedData")
if text == "" then
  r.MB("Nothing copied yet. Use TK_Envelopes_Copy_All first.", "TK Actions: paste envelopes", 0)
  return
end

local copied, cursor = read(text), r.GetCursorPosition()
r.Undo_BeginBlock()
for i = 1, math.min(r.CountSelectedTracks(0), #copied) do
  local track = r.GetSelectedTrack(0, i - 1)
  for j = 1, math.min(r.CountTrackEnvelopes(track), #copied[i]) do
    local env, data = r.GetTrackEnvelope(track, j - 1), copied[i][j]
    local _, name = r.GetEnvelopeName(env)
    local on_off = name:lower():find("mute", 1, true) or name:lower():find("on/off", 1, true)
    local stop = cursor + data.length
    local function add(time, value, shape, tension) r.InsertEnvelopePoint(env, time, value, shape or 0, tension or 0, false, true) end
    -- two points on both edges keep the envelope outside the pasted part as it was
    local _, before = r.Envelope_Evaluate(env, cursor, 0, 0)
    local _, after = r.Envelope_Evaluate(env, stop, 0, 0)
    if not on_off then
      add(cursor, before)
      add(cursor, data.first)
    end
    for _, point in ipairs(data.points) do add(cursor + point[1], point[2], math.floor(point[3]), point[4]) end
    if not on_off then
      add(stop, data.last)
      add(stop, after)
    end
    r.Envelope_SortPoints(env)
  end
end
r.Undo_EndBlock("Paste all envelopes", -1)
r.UpdateArrange()
