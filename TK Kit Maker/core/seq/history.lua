-- One undo history, and it is REAPER's.
--
-- A pattern lives on the kit track as ext state, and writing ext state makes no
-- undo point. Undoing anything else -- a sample you swapped, a fader -- puts the
-- whole track back, old pattern included, while the one on screen stayed as it
-- was: the steps you had added since were then in the window and not in the
-- project.
--
-- So every edit gets a point of its own, and a change on the track that did not
-- come from here is read back in. Between them Ctrl+Z in REAPER, the button in
-- the window and what is on the track always tell the same story.
--
-- Writing ext state is cheap and making an undo point is not, so points wait
-- for the mouse to be let go: a drag across sixteen sliders is one thing to
-- undo.

local r = reaper

local M = {}

M.KEYS = {
  step = { "P_EXT:TK_KIT_MAKER_SEQ", "P_EXT:TK_KIT_MAKER_SEQ_SCRATCH" },
  euclid = { "P_EXT:TK_KIT_MAKER_EUCLID" },
}

-- track -> key -> what this program last wrote there
local written = {}
-- track -> key -> what was there when the last undo point was made
local marked = {}

local function read(track, key)
  local ok, raw = r.GetSetMediaTrackInfo_String(track, key, "", false)
  return (ok and type(raw) == "string") and raw or ""
end

function M.wrote(track, key, raw)
  written[track] = written[track] or {}
  written[track][key] = raw
end

-- Takes the track as it is now for the starting point: opening a kit is not an
-- edit.
function M.adopt(track)
  written[track], marked[track] = {}, {}
  for _, keys in pairs(M.KEYS) do
    for _, key in ipairs(keys) do
      local raw = read(track, key)
      written[track][key], marked[track][key] = raw, raw
    end
  end
end

function M.known(track)
  return marked[track] ~= nil
end

-- "external" when the track changed behind our back, "edited" when it holds
-- something of ours no undo point covers yet, nil when there is nothing to do.
function M.status(track)
  if not marked[track] then
    M.adopt(track)
    return nil
  end
  local edited = nil
  for mode, keys in pairs(M.KEYS) do
    for _, key in ipairs(keys) do
      local raw = read(track, key)
      if raw ~= written[track][key] then return "external", mode end
      if raw ~= marked[track][key] then edited = mode end
    end
  end
  if edited then return "edited", edited end
  return nil
end

-- What is on the track now is covered: by the point just made, or because it is
-- not worth one -- a song turning its own pages is not something to undo.
function M.mark(track)
  if not marked[track] then return M.adopt(track) end
  for _, keys in pairs(M.KEYS) do
    for _, key in ipairs(keys) do marked[track][key] = read(track, key) end
  end
end

-- An undo point for something else that was written on this one track.
-- `what_changed` is REAPER's own set of flags: 1 the track's settings, 2 its
-- plugins.
function M.note(track, what, what_changed)
  local index = math.floor((r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 0) - 1)
  if r.Undo_OnStateChangeEx2 then
    r.Undo_OnStateChangeEx2(0, what, what_changed or 1, index)
  elseif r.Undo_OnStateChange2 then
    r.Undo_OnStateChange2(0, what)
  end
end

function M.point(track, what)
  M.mark(track)
  M.note(track, what)
end

return M
