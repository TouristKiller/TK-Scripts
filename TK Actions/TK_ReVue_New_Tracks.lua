-- @noindex
-- TK Actions: makes new tracks with the reVUe meter (Blenheim Sound), shown in the mixer strip.

local r = reaper
local TITLE = "TK Actions: new tracks with reVUe"
local lib = dofile(debug.getinfo(1, "S").source:match("@?(.*[/\\])") .. "TKActions.lua")

local ok, input = r.GetUserInputs(TITLE, 1, "Number of tracks:,extrawidth=50", "1")
if not ok then return end
local count = math.floor(tonumber(input) or 0)
if count < 1 then
  r.MB("Enter a number of 1 or more.", TITLE, 0)
  return
end

r.Undo_BeginBlock()
r.PreventUIRefresh(1)
local name = lib.revue_name()
if name then
  local selected = r.GetSelectedTrack(0, 0)
  local at = selected and math.floor(r.GetMediaTrackInfo_Value(selected, "IP_TRACKNUMBER")) or r.CountTracks(0)
  for i = 1, count do
    r.InsertTrackAtIndex(at + i - 1, true)
    local track = r.GetTrack(0, at + i - 1)
    if track then
      r.GetSetMediaTrackInfo_String(track, "P_NAME", "ReVue " .. i, true)
      lib.revue_add(track, name)
    end
  end
end
r.PreventUIRefresh(-1)
r.TrackList_AdjustWindows(false)
r.UpdateArrange()
r.Undo_EndBlock("Create " .. count .. " track(s) with reVUe", -1)
if not name then r.MB("The plug-in reVUe by Blenheim Sound was not found.", TITLE, 0) end
