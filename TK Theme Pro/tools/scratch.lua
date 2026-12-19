-- @noindex
-- TK Theme Pro: the Scratch Pads, after Studio Pro's: places to keep ideas (items) for later,
-- stored with the project. This file keeps them; TK_Theme_Pro_Scratch.lua shows them.
-- An idea: { pos (seconds in the pad), len, guid (its track), color, name, chunk (the item) }
-- Project ExtState "TK Theme Pro Scratch": pads (names, tab between), cur, rev, pad1, pad2...
local r = reaper
local S = { SEC = "TK Theme Pro Scratch", MARK = "P_EXT:TKPro_scratch" }

local function pget(key)
  local _, v = r.GetProjExtState(0, S.SEC, key)
  return v
end
local function pset(key, v) r.SetProjExtState(0, S.SEC, key, v or "") end
local function bump() pset("rev", tostring((tonumber(pget("rev")) or 0) + 1)) end
function S.rev() return pget("rev") end

local function esc(s) return (s:gsub("%%", "%%25"):gsub("\n", "%%0A"):gsub("\r", ""):gsub("\t", "%%09")) end
local function unesc(s) return (s:gsub("%%09", "\t"):gsub("%%0A", "\n"):gsub("%%25", "%%")) end

-- ---------------------------------------------------------------- the pads

function S.pads()
  local list = {}
  for name in (pget("pads") .. "\t"):gmatch("([^\t]*)\t") do if name ~= "" then list[#list + 1] = name end end
  return list
end
local function set_pads(list) pset("pads", table.concat(list, "\t")) end
function S.current()
  local n = #S.pads()
  if n == 0 then return nil end
  return math.max(1, math.min(n, math.tointeger(tonumber(pget("cur"))) or 1))
end
function S.choose(i) pset("cur", tostring(i)) bump() end
function S.add(name)
  local list = S.pads()
  list[#list + 1] = name or ("Scratch Pad " .. (#list + 1))
  set_pads(list)
  pset("pad" .. #list, "")
  pset("loop" .. #list, "")
  pset("view" .. #list, "")
  S.choose(#list)
  return #list
end
function S.rename(i, name)
  local list = S.pads()
  if not list[i] then return end
  list[i] = name:gsub("\t", " ")
  set_pads(list)
  bump()
end
function S.delete(i)
  local list = S.pads()
  if not list[i] then return end
  if S.listening() then S.stop() end
  for k = i, #list - 1 do pset("pad" .. k, pget("pad" .. (k + 1))) pset("loop" .. k, pget("loop" .. (k + 1))) pset("view" .. k, pget("view" .. (k + 1))) end
  pset("pad" .. #list, "")
  pset("loop" .. #list, "")
  pset("view" .. #list, "")
  table.remove(list, i)
  set_pads(list)
  pset("cur", tostring(math.max(1, math.min(#list, i))))
  bump()
end
-- how a pad was last seen: pixels a second (at 100 %) and the time at its left edge
function S.view(i)
  local z, l = pget("view" .. (i or 0)):match("^(%S+) (%S+)$")
  return tonumber(z) or 40, tonumber(l) or 0
end
function S.set_view(i, zoom, left) if i then pset("view" .. i, ("%.6g %.6g"):format(zoom, left)) end end
function S.ensure() return S.current() or S.add() end   -- there is always one to put things in

-- ---------------------------------------------------------------- the ideas in a pad

function S.ideas(i)
  local list = {}
  for line in (pget("pad" .. i) .. "\n"):gmatch("([^\n]*)\n") do
    local pos, len, guid, color, name, chunk = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    if pos then
      list[#list + 1] = { pos = tonumber(pos) or 0, len = tonumber(len) or 1, guid = guid, color = tonumber(color) or 0,
        name = unesc(name), chunk = unesc(chunk) }
    end
  end
  return list
end
function S.save(i, list)
  local t = {}
  for _, d in ipairs(list) do
    t[#t + 1] = table.concat({ ("%.9g"):format(d.pos), ("%.9g"):format(d.len), d.guid or "", tostring(d.color or 0), esc(d.name or ""), esc(d.chunk) }, "\t")
  end
  pset("pad" .. i, table.concat(t, "\n"))
  bump()
  if S.listen_pad() == i then S.refresh() end     -- changed while it plays: it plays on with the change
end

-- ---------------------------------------------------------------- items to ideas, and back

local function item_name(it)
  local take = r.GetActiveTake(it)
  if take then
    local _, n = r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)
    if n ~= "" then return n end
  end
  local _, notes = r.GetSetMediaItemInfo_String(it, "P_NOTES", "", false)
  return notes:match("^[^\n]*") or ""
end
local function item_color(it)
  local c = r.GetMediaItemInfo_Value(it, "I_CUSTOMCOLOR")
  local take = r.GetActiveTake(it)
  if take and r.GetMediaItemTakeInfo_Value(take, "I_CUSTOMCOLOR") ~= 0 then c = r.GetMediaItemTakeInfo_Value(take, "I_CUSTOMCOLOR") end
  if c == 0 then c = r.GetTrackColor(r.GetMediaItemTrack(it)) end
  return math.floor(c)
end
-- items (a list) into pad i, the first of them at time at (seconds in the pad); move: take them away
function S.take_in(items, i, at, move)
  if #items == 0 then return end
  i = i or S.ensure()
  local first = math.huge
  for _, it in ipairs(items) do first = math.min(first, r.GetMediaItemInfo_Value(it, "D_POSITION")) end
  local list = S.ideas(i)
  if not at then                              -- after what is there already
    at = 0
    for _, d in ipairs(list) do at = math.max(at, d.pos + d.len) end
    if at > 0 then at = at + 1 end
  end
  for _, it in ipairs(items) do
    local _, chunk = r.GetItemStateChunk(it, "", false)
    list[#list + 1] = { pos = at + r.GetMediaItemInfo_Value(it, "D_POSITION") - first, len = r.GetMediaItemInfo_Value(it, "D_LENGTH"),
      guid = r.GetTrackGUID(r.GetMediaItemTrack(it)), color = item_color(it), name = item_name(it), chunk = chunk }
  end
  S.save(i, list)
  if move then
    r.Undo_BeginBlock2(0)
    for _, it in ipairs(items) do r.DeleteTrackMediaItem(r.GetMediaItemTrack(it), it) end
    r.UpdateArrange()
    r.Undo_EndBlock2(0, "Move items to the Scratch Pad", 4)
  end
end
function S.selected()
  local items = {}
  for k = 0, r.CountSelectedMediaItems(0) - 1 do items[#items + 1] = r.GetSelectedMediaItem(0, k) end
  return items
end

function S.track(guid)
  for k = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, k)
    if r.GetTrackGUID(tr) == guid then return tr end
  end
end
-- a fresh item from an idea: new GUIDs, not pooled with the one it came from
local function fresh(chunk)
  local t = {}
  for line in (chunk .. "\n"):gmatch("([^\n]*)\n") do
    local l = line:match("^%s*(.-)%s*$")
    if not (l:match("^IGUID ") or l:match("^GUID ") or l:match("^POOLEDEVTS ")) then t[#t + 1] = line end
  end
  return table.concat(t, "\n")
end
function S.make(d, tr, pos, mark)
  local it = r.AddMediaItemToTrack(tr)
  r.SetItemStateChunk(it, fresh(d.chunk), false)
  r.SetMediaItemInfo_Value(it, "D_POSITION", pos)
  if mark then r.GetSetMediaItemInfo_String(it, S.MARK, "1", true) end
  return it
end
-- ideas into the arrangement: the first at time at on track tr, the others keep their place to it
-- (in time, and in tracks: as many rows lower)
function S.put_out(list, at, tr)
  if #list == 0 then return end
  local first, top = math.huge, nil
  for _, d in ipairs(list) do first = math.min(first, d.pos) end
  local tracks = {}
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    if r.IsTrackVisible(t, false) then tracks[#tracks + 1] = t end
  end
  local function row(t) for k, x in ipairs(tracks) do if x == t then return k end end end
  local base = tr and row(tr)
  local lead = list[1].guid and row(S.track(list[1].guid) or false)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  r.SelectAllMediaItems(0, false)
  for _, d in ipairs(list) do
    local own = d.guid and S.track(d.guid)
    local target = own
    if base then
      local k = row(own or false)
      target = k and lead and tracks[math.max(1, math.min(#tracks, base + k - lead))] or tr
    end
    target = target or tr or r.GetTrack(0, 0)
    if target then r.SetMediaItemSelected(S.make(d, target, at + d.pos - first), true) end
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, "Scratch Pad: into the arrangement", 4)
end

-- ---------------------------------------------------------------- listening to a pad
-- As Studio Pro: a pad is a timeline of its own with a loop of its own (the first four bars until
-- it is set), and Play plays all of it. Here the pad goes behind the end of the project for a
-- while, its bar 1 on a bar there; when the play stops it goes and the loop, repeat and cursor of
-- the project are as they were.
-- "listen" = start of the pad in the project, loop start, loop end, repeat, cursor (as they were), pad

local function cleanup()
  for k = r.CountMediaItems(0) - 1, 0, -1 do
    local it = r.GetMediaItem(0, k)
    local _, m = r.GetSetMediaItemInfo_String(it, S.MARK, "", false)
    if m ~= "" then r.DeleteTrackMediaItem(r.GetMediaItemTrack(it), it) end
  end
end
function S.listening() return pget("listen") ~= "" end
function S.listen_start()
  local v = pget("listen"):match("^(%S+)")
  return tonumber(v)
end
function S.listen_pad() return tonumber((pget("listen"):match("(%S+)$"))) end

local function bar_len()
  local _, n = r.TimeMap_GetTimeSigAtTime(0, 0)
  local bpm = r.TimeMap_GetDividedBpmAtTime(0)
  return 60 / (bpm > 0 and bpm or 120) * (n > 0 and n or 4)
end
function S.loop(i)                             -- the loop of a pad, seconds in the pad
  local a, b = pget("loop" .. (i or 0)):match("^(%S+) (%S+)$")
  a, b = tonumber(a), tonumber(b)
  if a and b and b > a then return a, b end
  return 0, 4 * bar_len()
end
local function project_loop(i)
  local t0 = S.listen_start()
  local a, b = S.loop(i)
  r.GetSet_LoopTimeRange2(0, true, true, t0 + a, t0 + b, false)
end
function S.set_loop(i, a, b)
  if b <= a then return end
  pset("loop" .. i, ("%.9f %.9f"):format(math.max(0, a), b))
  bump()
  if S.listen_pad() == i then project_loop(i) end
end
local function place(i, t0)
  for _, d in ipairs(S.ideas(i)) do
    local tr = d.guid and S.track(d.guid) or r.GetTrack(0, 0)
    if tr then S.make(d, tr, t0 + d.pos, true) end
  end
end
function S.stop()
  local was = pget("listen")
  if was == "" then return end
  pset("listen", "")
  if r.GetPlayState() ~= 0 then r.OnStopButton() end
  r.PreventUIRefresh(1)
  cleanup()
  local t0, a, b, rep, cur = was:match("^(%S+) (%S+) (%S+) (%S+) (%S+)")
  if a then
    r.GetSet_LoopTimeRange2(0, true, true, tonumber(a), tonumber(b), false)
    r.GetSetRepeat(tonumber(rep))
    r.SetEditCurPos(tonumber(cur), false, false)
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end
function S.play(i, from)                      -- pad i, from a time in it (else from the loop start)
  if S.listening() then S.stop() end
  if not S.pads()[i] then return end
  local last = 0
  for k = 0, r.CountMediaItems(0) - 1 do
    local it = r.GetMediaItem(0, k)
    last = math.max(last, r.GetMediaItemInfo_Value(it, "D_POSITION") + r.GetMediaItemInfo_Value(it, "D_LENGTH"))
  end
  local _, measures = r.TimeMap2_timeToBeats(0, last)
  local t0 = r.TimeMap2_beatsToTime(0, 0, measures + 2)    -- two bars on from the end, on a bar
  local a, b = r.GetSet_LoopTimeRange2(0, false, true, 0, 0, false)
  pset("listen", ("%.9f %.9f %.9f %d %.9f %d"):format(t0, a, b, r.GetSetRepeat(-1), r.GetCursorPosition(), i))
  r.PreventUIRefresh(1)
  place(i, t0)
  project_loop(i)
  r.GetSetRepeat(1)
  r.SetEditCurPos(t0 + (from or (S.loop(i))), false, false)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.OnPlayButton()
end
-- the pad changed while it plays: its items again, the play goes on
function S.refresh()
  local i, t0 = S.listen_pad(), S.listen_start()
  if not (i and t0) then return end
  r.PreventUIRefresh(1)
  cleanup()
  place(i, t0)
  project_loop(i)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end
-- the play stopped, or something left over from a crash: tidy up
function S.watch()
  if S.listening() then
    if r.GetPlayState() == 0 then S.stop() end
  end
end
function S.tidy()
  if not S.listening() then
    local any = false
    for k = 0, r.CountMediaItems(0) - 1 do
      local _, m = r.GetSetMediaItemInfo_String(r.GetMediaItem(0, k), S.MARK, "", false)
      if m ~= "" then any = true break end
    end
    if any then cleanup() r.UpdateArrange() end
  end
end
return S
