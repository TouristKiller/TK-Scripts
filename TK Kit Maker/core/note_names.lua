-- What the MIDI editor calls the notes of a kit: the names of its pads.
--
-- REAPER keeps such names per track. They go on the track of the kit and on the
-- one with its MIDI, and follow the pads. A name you typed yourself is not
-- touched: what was put there from here is written down beside it, and only
-- that is ever changed.

local r = reaper
local json = require("core.json")
local Categories = require("core.categories")

local M = {}

M.KEY = "P_EXT:TK_KIT_MAKER_NOTE_NAMES"

-- Before this was written down the notes got the kind of drum. In a kit from
-- then, those are ours.
local KINDS = {}
for _, c in ipairs(Categories.list) do KINDS[c.label] = true end

local function read(track)
  local ok, raw = r.GetSetMediaTrackInfo_String(track, M.KEY, "", false)
  if not ok or not raw or raw == "" then return nil, "" end
  local fine, names = pcall(json.decode, raw)
  return fine and type(names) == "table" and names or {}, raw
end

local function name_of(track, note)
  return r.GetTrackMIDINoteNameEx(0, track, note, 0) or ""
end

-- The kind of drum, for a kit that is being made and has not been on screen yet.
function M.first(track, note, name)
  if not track or not name or name == "" or not r.SetTrackMIDINoteNameEx then return end
  if read(track) then return end
  r.SetTrackMIDINoteNameEx(0, track, math.floor(note), -1, name)
end

-- `names` has a name for every note it is about, "" for none.
function M.set(track, names)
  if not track or not r.SetTrackMIDINoteNameEx or not r.GetTrackMIDINoteNameEx then return end
  local had, raw = read(track)
  local ours = had and {} or KINDS
  for _, name in pairs(had or {}) do ours[name] = true end
  -- A pad that moved took its name along, so a name counts wherever it is now.
  local kept = {}
  for note, name in pairs(had or {}) do if not names[tonumber(note)] then kept[note] = name end end
  for note, name in pairs(names) do
    local now = name_of(track, note)
    if now == "" or ours[now] or now == name then
      if now ~= name then r.SetTrackMIDINoteNameEx(0, track, note, -1, name) end
      if name ~= "" and (now ~= name or ours[now]) then kept[tostring(note)] = name end
    end
  end
  local same = had ~= nil
  for note, name in pairs(kept) do if not had or had[note] ~= name then same = false end end
  for note in pairs(had or {}) do if not kept[note] then same = false end end
  if not same and (raw ~= "" or next(kept)) then
    r.GetSetMediaTrackInfo_String(track, M.KEY, next(kept) and json.encode(kept) or "{}", true)
  end
end

return M
