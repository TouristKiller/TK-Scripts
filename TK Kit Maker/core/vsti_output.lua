local r = reaper
local json = require("core.json")

local M = {}

M.EXT_KEY = "P_EXT:TK_KIT_MAKER_VSTI_OUTPUT"
M.BASE_NOTE = 36
M.LANES = 16

function M.default()
  local notes = {}
  for lane = 1, M.LANES do
    notes[lane] = M.BASE_NOTE + lane - 1
  end
  return {
    enabled = false,
    target_guid = "",
    notes = notes,
  }
end

function M.sanitize(data)
  local out = M.default()
  if type(data) ~= "table" then return out end
  out.enabled = data.enabled == true
  out.target_guid = type(data.target_guid) == "string" and data.target_guid or ""
  if type(data.notes) == "table" then
    for lane = 1, M.LANES do
      local note = data.notes[lane]
      if note == nil then note = data.notes[tostring(lane)] end
      if note ~= nil then
        out.notes[lane] = math.max(0, math.min(127, math.floor(tonumber(note) or out.notes[lane])))
      end
    end
  end
  return out
end

function M.note(config, lane)
  local index = math.max(1, math.min(M.LANES, math.floor(tonumber(lane) or 1)))
  local notes = config and config.notes
  local note = notes and (notes[index] ~= nil and notes[index] or notes[tostring(index)])
  return math.max(0, math.min(127, math.floor(tonumber(note) or (M.BASE_NOTE + index - 1))))
end

function M.track_guid(track)
  if not track or not r.GetTrackGUID then return "" end
  return r.GetTrackGUID(track) or ""
end

function M.find_track(guid)
  if type(guid) ~= "string" or guid == "" or not r.CountTracks or not r.GetTrack then return nil end
  for index = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, index)
    if M.track_guid(track) == guid then return track end
  end
  return nil
end

function M.target(config)
  if not config or config.enabled ~= true then return nil end
  return M.find_track(config.target_guid)
end

function M.load(host)
  if not host or not r.GetSetMediaTrackInfo_String then return M.default() end
  local ok, raw = r.GetSetMediaTrackInfo_String(host, M.EXT_KEY, "", false)
  if not ok or not raw or raw == "" then return M.default() end
  local decoded_ok, data = pcall(json.decode, raw)
  if not decoded_ok then return M.default() end
  return M.sanitize(data)
end

function M.save(host, config)
  if not host or not r.GetSetMediaTrackInfo_String then return false end
  local encoded_ok, raw = pcall(json.encode, M.sanitize(config))
  if not encoded_ok then return false end
  r.GetSetMediaTrackInfo_String(host, M.EXT_KEY, raw, true)
  return true
end

function M.track_name(track)
  if not track or not r.GetSetMediaTrackInfo_String then return "" end
  local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  name = tostring(name or "")
  if name ~= "" then return name end
  local number = math.floor(tonumber(r.GetMediaTrackInfo_Value and r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 0) or 0)
  return number > 0 and ("Track " .. tostring(number)) or "Unnamed track"
end

return M