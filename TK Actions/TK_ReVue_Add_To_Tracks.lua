-- @noindex
-- TK Actions: adds the reVUe meter (Blenheim Sound) to the selected tracks, shown in the mixer strip.

local r = reaper
local TITLE = "TK Actions: add reVUe"
local lib = dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKActions.lua")

local tracks = {}
for i = 0, r.CountSelectedTracks(0) - 1 do tracks[#tracks + 1] = r.GetSelectedTrack(0, i) end
if #tracks == 0 then
  r.MB("Select one or more tracks first.", TITLE, 0)
  return
end

r.Undo_BeginBlock()
r.PreventUIRefresh(1)
local name, added = lib.revue_name(), 0
if name then
  for _, track in ipairs(tracks) do
    if lib.revue_add(track, name) then added = added + 1 end
  end
end
r.PreventUIRefresh(-1)
r.TrackList_AdjustWindows(false)
r.UpdateArrange()
r.Undo_EndBlock("Add reVUe to " .. added .. " track(s)", -1)
if not name then r.MB("The plug-in reVUe by Blenheim Sound was not found.", TITLE, 0) end
