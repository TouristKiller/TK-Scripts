-- Small helpers the sequencer modules share.

local r = reaper

local M = {}

local function clamp(v, mn, mx)
  return math.max(mn, math.min(mx, v))
end

local function linear_to_db(v)
  local n = tonumber(v) or 1
  if n <= 0.000001 then
    return -60
  end
  return 20 * (math.log(n) / math.log(10))
end

local function db_to_linear(db)
  local n = tonumber(db) or 0
  return 10 ^ (n / 20)
end

local function clamp_byte(v)
  return clamp(math.floor((tonumber(v) or 0) + 0.5), 0, 255)
end

local function parse_param_display_number(text)
  local s = tostring(text or ""):lower()
  if s:find("inf", 1, true) then
    if s:find("-", 1, true) then
      return -150
    end
    return 150
  end
  return tonumber(s:match("[-+]?%d+%.?%d*"))
end

local function unpack_rgb(c)
  local n = math.floor(tonumber(c) or 0)
  return (n >> 24) & 0xFF, (n >> 16) & 0xFF, (n >> 8) & 0xFF
end

local function pack_rgb(r8, g8, b8)
  return ((clamp_byte(r8) & 0xFF) << 24) | ((clamp_byte(g8) & 0xFF) << 16) | ((clamp_byte(b8) & 0xFF) << 8) | 0xFF
end

local function blend_rgb(a, b, t)
  local k = clamp(tonumber(t) or 0, 0, 1)
  local ar, ag, ab = unpack_rgb(a)
  local br, bg, bb = unpack_rgb(b)
  return pack_rgb(ar + (br - ar) * k, ag + (bg - ag) * k, ab + (bb - ab) * k)
end

local function clone_table(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do
    out[k] = clone_table(v)
  end
  return out
end

local function file_leaf(path)
  return tostring(path or ""):match("([^/\\]+)$") or tostring(path or "")
end

local function file_stem(path)
  return file_leaf(path):gsub("%.[%w]+$", "")
end

local function time_to_qn(t)
  if r.TimeMap2_timeToQN then
    return r.TimeMap2_timeToQN(0, t)
  end
  if r.TimeMap_timeToQN then
    return r.TimeMap_timeToQN(t)
  end
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  return (t * tempo) / 60
end

local function qn_to_time(qn)
  if r.TimeMap2_QNToTime then
    return r.TimeMap2_QNToTime(0, qn)
  end
  if r.TimeMap_QNToTime then
    return r.TimeMap_QNToTime(qn)
  end
  local tempo = tonumber(r.Master_GetTempo and r.Master_GetTempo() or 120) or 120
  return (qn * 60) / tempo
end

local function table_step_value(tbl, idx, default)
  if type(tbl) ~= "table" then return default end
  local v = tbl[idx]
  if v == nil then
    v = tbl[tostring(idx)]
  end
  if v == nil then
    return default
  end
  return v
end

local function track_guid(track)
  if not track or not r.GetTrackGUID then return nil end
  return r.GetTrackGUID(track)
end

local function euclid_rand_unit(lane, step, salt, seed)
  local seed_term = (tonumber(seed) or 0) * 0.001
  local x = math.sin((lane * 12.9898) + (step * 78.233) + (salt * 37.719) + seed_term) * 43758.5453
  return ((x - math.floor(x)) * 2) - 1
end

M.clamp = clamp
M.linear_to_db = linear_to_db
M.db_to_linear = db_to_linear
M.parse_param_display_number = parse_param_display_number
M.pack_rgb = pack_rgb
M.blend_rgb = blend_rgb
M.track_guid = track_guid
M.clone_table = clone_table
M.file_stem = file_stem
M.time_to_qn = time_to_qn
M.qn_to_time = qn_to_time
M.table_step_value = table_step_value
M.euclid_rand_unit = euclid_rand_unit

return M
