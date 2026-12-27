-- Shows only the tracks that have a note (button in the Notes module).
--
-- What the filter hid is written on the hidden track itself, so switching it off
-- brings back exactly those tracks: also after a restart, after undo, and
-- without touching tracks that were hidden by hand or by Track Tags.
-- Track Tags calls release() before it changes the visibility itself.

local r = reaper
local M = {}

local MARK = "P_EXT:TK_WB_NOTE_FILTER"   -- bits: 1 = hidden in the TCP, 2 = hidden in the mixer
local LOOK_INTERVAL = 0.5
local seen = {}

local function get_mark(track)
  local ok, value = r.GetSetMediaTrackInfo_String(track, MARK, "", false)
  return ok and tonumber(value) or 0
end

local function change(proj, name, work)
  r.Undo_BeginBlock2(proj)
  r.PreventUIRefresh(1)
  local ok, err = pcall(work)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  r.Undo_EndBlock2(proj, name, -1)
  seen = {}
  if not ok then error(err, 0) end
end

function M.active(proj)
  proj = proj or 0
  local moment = r.time_precise()
  if seen.proj == proj and seen.at and moment - seen.at < LOOK_INTERVAL then return seen.active end
  local active = false
  for index = 0, r.CountTracks(proj) - 1 do
    if get_mark(r.GetTrack(proj, index)) ~= 0 then active = true; break end
  end
  seen = { proj = proj, at = moment, active = active }
  return active
end

-- has_note(track) decides; the folders a noted track is in stay as well.
-- Returns the number of tracks with a note and the number hidden.
function M.apply(proj, has_note)
  proj = proj or 0
  M.release(proj)
  local keep, noted, hide = {}, 0, {}
  local total = r.CountTracks(proj)
  for index = 0, total - 1 do
    local track = r.GetTrack(proj, index)
    if has_note(track) then
      noted = noted + 1
      local current = track
      while current and not keep[current] do
        keep[current] = true
        current = r.GetParentTrack(current)
      end
    end
  end
  if noted == 0 then return 0, 0 end
  for index = 0, total - 1 do
    local track = r.GetTrack(proj, index)
    if not keep[track] then
      local bits = (r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") > 0 and 1 or 0)
        + (r.GetMediaTrackInfo_Value(track, "B_SHOWINMIXER") > 0 and 2 or 0)
      if bits ~= 0 then hide[#hide + 1] = { track = track, bits = bits } end
    end
  end
  if #hide == 0 then return noted, 0 end
  change(proj, "Show only tracks with a note", function()
    for _, entry in ipairs(hide) do
      r.GetSetMediaTrackInfo_String(entry.track, MARK, tostring(entry.bits), true)
      r.SetMediaTrackInfo_Value(entry.track, "B_SHOWINTCP", 0)
      r.SetMediaTrackInfo_Value(entry.track, "B_SHOWINMIXER", 0)
      -- a selected track you cannot see is easily deleted by accident
      r.SetTrackSelected(entry.track, false)
    end
  end)
  return noted, #hide
end

function M.release(proj)
  proj = proj or 0
  local hidden = {}
  for index = 0, r.CountTracks(proj) - 1 do
    local track = r.GetTrack(proj, index)
    local bits = get_mark(track)
    if bits ~= 0 then hidden[#hidden + 1] = { track = track, bits = bits } end
  end
  if #hidden == 0 then return 0 end
  change(proj, "Show the tracks without a note again", function()
    for _, entry in ipairs(hidden) do
      if entry.bits % 2 == 1 then r.SetMediaTrackInfo_Value(entry.track, "B_SHOWINTCP", 1) end
      if entry.bits >= 2 then r.SetMediaTrackInfo_Value(entry.track, "B_SHOWINMIXER", 1) end
      r.GetSetMediaTrackInfo_String(entry.track, MARK, "", true)
    end
  end)
  return #hidden
end

return M
