-- @noindex
-- TK Actions: a menu with the send destinations this project already uses, the most used first.
-- The chosen one becomes a send of every selected track.

local r = reaper
local TITLE = "TK Actions: add send"
local lib = dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKActions.lua")

local sources, is_source = {}, {}
for i = 0, r.CountSelectedTracks(0) - 1 do
  local track = r.GetSelectedTrack(0, i)
  sources[#sources + 1], is_source[track] = track, true
end
if #sources == 0 then
  r.MB("Select one or more source tracks first.", TITLE, 0)
  return
end

local used, by_track = {}, {}
for i = 0, r.CountTracks(0) - 1 do
  local track = r.GetTrack(0, i)
  for s = 0, r.GetTrackNumSends(track, 0) - 1 do
    local to = r.GetTrackSendInfo_Value(track, 0, s, "P_DESTTRACK")
    if to and to ~= 0 and not is_source[to] then
      if not by_track[to] then
        by_track[to] = { track = to, count = 0, order = #used }
        used[#used + 1] = by_track[to]
      end
      by_track[to].count = by_track[to].count + 1
    end
  end
end
if #used == 0 then
  r.MB("No existing send destinations found in this project.", TITLE, 0)
  return
end
table.sort(used, function(a, b)
  if a.count ~= b.count then return a.count > b.count end
  return a.order < b.order
end)

local lines = { { text = "Send to:", before = "#" } }
for _, entry in ipairs(used) do
  lines[#lines + 1] = { text = lib.track_name(entry.track) .. "  (" .. entry.count .. "x)", action = entry.track }
end
local to = lib.menu("tk_actions_add_send", lines)
if not to then return end

local function has_send(from)
  for s = 0, r.GetTrackNumSends(from, 0) - 1 do
    if r.GetTrackSendInfo_Value(from, 0, s, "P_DESTTRACK") == to then return true end
  end
  return false
end

r.Undo_BeginBlock()
r.PreventUIRefresh(1)
for _, from in ipairs(sources) do
  if not has_send(from) then r.CreateTrackSend(from, to) end
end
r.PreventUIRefresh(-1)
r.Undo_EndBlock("Add send from selected tracks to " .. lib.track_name(to), -1)
r.TrackList_AdjustWindows(false)
r.UpdateArrange()
