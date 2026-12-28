-- @noindex
-- TK Actions: solo for items. Mutes every item except the selected ones; run it again and all items
-- get their own mute back. With another selection it goes straight to those items.

local r = reaper
local EXT, KEY = "TK_ITEM_SOLO", "state"

local items, selection = {}, {}
for i = 0, r.CountMediaItems(0) - 1 do
  local item = r.GetMediaItem(0, i)
  local _, guid = r.GetSetMediaItemInfo_String(item, "GUID", "", false)
  items[guid] = item
  if r.IsMediaItemSelected(item) then selection[#selection + 1] = guid end
end
table.sort(selection)
local wanted = table.concat(selection, ",")

local function muted(item) return r.GetMediaItemInfo_Value(item, "B_MUTE") == 1 end

-- what the last solo changed: "guid=mute before,...;soloed guids"
local _, state = r.GetProjExtState(0, EXT, KEY)
local before, soloed = state:match("^(.*);(.*)$")
local restore = {}
for guid, mute in (before or ""):gmatch("({[^}]+})=(%d)") do
  local item = items[guid]
  if item and muted(item) ~= (mute == "1") then restore[#restore + 1] = { item, tonumber(mute) } end
end

-- nothing left to put back: that solo was undone in another way
local active = #restore > 0
if not active and #selection == 0 then
  r.MB("Select one or more items first.", "TK Actions: item solo", 0)
  return
end

r.Undo_BeginBlock()
r.PreventUIRefresh(1)
for _, entry in ipairs(restore) do r.SetMediaItemInfo_Value(entry[1], "B_MUTE", entry[2]) end
state = ""
local solo = #selection > 0 and not (active and wanted == soloed)
if solo then
  local keep, changed = {}, {}
  for _, guid in ipairs(selection) do keep[guid] = true end
  for guid, item in pairs(items) do
    local mute = muted(item)
    if mute == (keep[guid] == true) then
      changed[#changed + 1] = guid .. "=" .. (mute and 1 or 0)
      r.SetMediaItemInfo_Value(item, "B_MUTE", keep[guid] and 0 or 1)
    end
  end
  state = table.concat(changed, ",") .. ";" .. wanted
end
r.SetProjExtState(0, EXT, KEY, state)
r.PreventUIRefresh(-1)
r.UpdateArrange()
r.Undo_EndBlock(solo and "Solo selected items" or "End item solo", -1)
