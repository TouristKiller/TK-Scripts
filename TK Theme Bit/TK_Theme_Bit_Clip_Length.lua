-- TK Theme Bit: the length of a clip in the clip launcher. @noindex
-- Shared by the launcher (clip menu > Length) and the inspector (Length). Neither needs the
-- other to run, and both work without this file: then the launcher has no Length menu and the
-- inspector's field sets the item's length, as for any item.
local r = reaper
local M = {}

-- what lies past the end of a shortened clip waits here, with the item
M.cut = "P_EXT:TK_BIT_CUT"

local function midi_take(item)
  local take = item and r.GetActiveTake(item)
  return take and r.TakeIsMIDI(take) and take or nil
end

-- an audio take of a file: the take, its source, the file itself, and the part of it that
-- plays (start, length, reversed). nil without SWS, or for anything that is not a file
local function audio_take(item)
  local take = item and r.CF_PCM_Source_SetSectionInfo and r.GetActiveTake(item)
  if not take or r.TakeIsMIDI(take) then return nil end
  local source = r.GetMediaItemTake_Source(take)
  local file = source
  while file and r.GetMediaSourceParent(file) do file = r.GetMediaSourceParent(file) end
  local path = file and r.GetMediaSourceFileName(file, "") or ""
  local len, is_qn = r.GetMediaSourceLength(source)
  if path == "" or is_qn or not len or len <= 0 then return nil end
  local from, rev = 0, false
  if file ~= source then
    local ok, offs, _, back = r.PCM_Source_GetSectionInfo(source)
    if ok then from, rev = offs, back end
  end
  return take, source, path, from, len, rev
end

-- a clip of the launcher: on one of its tracks, and muted there (what plays is a copy)
function M.is_clip(item)
  if not (midi_take(item) or audio_take(item)) or r.GetMediaItemInfo_Value(item, "B_MUTE") < 0.5 then return false end
  local _, tag = r.GetSetMediaTrackInfo_String(r.GetMediaItemTrack(item), "P_EXT:TK_BIT_LAUNCHER", "", false)
  return tag == "1"
end

-- its length in quarter notes (the source: what repeats)
function M.qn(item)
  local take = midi_take(item)
  if take then
    return (r.GetMediaSourceLength(r.GetMediaItemTake_Source(take))) / r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
  end
  local audio, _, _, _, len = audio_take(item)
  if not audio then return nil end
  return r.TimeMap2_timeToQN(0, len / r.GetMediaItemTakeInfo_Value(audio, "D_PLAYRATE")) - r.TimeMap2_timeToQN(0, 0)
end

-- the length in the source's own unit: for audio another tempo does not change it
function M.span(item)
  if midi_take(item) then return M.qn(item) end
  return (select(5, audio_take(item)))
end

-- Audio: another part of the same file, at the same speed and pitch. Longer shows what the
-- file has there, and is silent past its end; the file itself is never touched.
local function set_audio(item, heard)
  local take, source, path, from, len, rev = audio_take(item)
  if not take then return false end
  local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
  local secs = r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, 0) + heard)
  local want = secs * rate
  -- a clip that starts inside its source: from there on (stretch markers would lose their place)
  local skip = r.GetMediaItemTakeInfo_Value(take, "D_STARTOFFS")
  if math.abs(skip) > 0.0001 and (rev or r.GetTakeNumStretchMarkers(take) > 0) then return false end
  if rev then                                    -- backwards: its start is the part's end
    want = math.min(want, from + len)
    secs = want / rate
    from = from + len - want
  else
    from = math.max(0, from + skip)
  end
  if math.abs(want - len) > 0.00001 or math.abs(skip) > 0.0001 then
    local file = r.PCM_Source_CreateFromFile(path)
    local part = file and r.PCM_Source_CreateFromType("SECTION")
    if not part or not pcall(r.CF_PCM_Source_SetSectionInfo, part, file, from, want, rev) then return false end
    if not r.SetMediaItemTake_Source(take, part) then return false end
    r.PCM_Source_Destroy(source)
    r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", 0)
  end
  r.SetMediaItemInfo_Value(item, "D_LENGTH", secs)
  r.UpdateItemInProject(item)
  return true
end

-- Another length. Longer: empty room behind the notes. Shorter: what lies past the new end is
-- kept (M.cut), and comes back when the clip gets longer. The last event of a MIDI source is
-- its end marker; its place is the source's length. The caller makes the undo step.
function M.set(item, heard)
  local take = midi_take(item)
  if not heard or heard <= 0 then return false end
  if not take then return set_audio(item, heard) end
  local ok, buf = r.MIDI_GetAllEvts(take, "")
  local old_qn = r.GetMediaSourceLength(r.GetMediaItemTake_Source(take))
  local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
  local list, at, tick = {}, 1, 0
  while ok and at <= #buf do
    local delta, flag, msg
    delta, flag, msg, at = string.unpack("i4Bs4", buf, at)
    tick = tick + delta
    list[#list + 1] = { t = tick, f = flag, m = msg }
  end
  local marker = table.remove(list)
  if not marker or marker.t <= 0 or old_qn <= 0 then return false end
  local new_end = math.floor(marker.t / old_qn * heard * rate + 0.5)
  -- first whole again: shortened notes get their own end back, the kept events join in
  local _, kept = r.GetSetMediaItemInfo_String(item, M.cut, "", false)
  for t, f, hex, cut in (kept or ""):gmatch("(%d+):(%d+):(%x*):(%d*);") do
    local e = { t = tonumber(t), f = tonumber(f), m = hex:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end) }
    if cut == "" then list[#list + 1] = e
    else
      for _, o in ipairs(list) do
        if o.t == tonumber(cut) and o.m == e.m then o.t = e.t break end
      end
    end
  end
  for i, e in ipairs(list) do e.i = i end
  table.sort(list, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.i < b.i end)
  -- then cut at the new end
  local out, tail, open, last = {}, {}, {}, 0
  local function put(t, f, m) out[#out + 1] = string.pack("i4Bs4", t - last, f, m) last = t end
  local function keep(e, cut)
    tail[#tail + 1] = string.format("%d:%d:%s:%s;", e.t, e.f, e.m:gsub(".", function(c) return string.format("%02x", c:byte()) end), cut or "")
  end
  for _, e in ipairs(list) do
    local status, key, vel = e.m:byte(1, 3)
    local kind = #e.m == 3 and status >> 4 or 0
    local on, off = kind == 9 and vel > 0, kind == 8 or (kind == 9 and vel == 0)
    local id = (status or 0) % 16 * 128 + (key or 0)
    if e.t < new_end or (off and e.t == new_end and (open[id] or 0) > 0) then
      put(e.t, e.f, e.m)
      if on then open[id] = (open[id] or 0) + 1 elseif off then open[id] = math.max(0, (open[id] or 0) - 1) end
    elseif off and (open[id] or 0) > 0 then       -- a note over the end stops at the end
      put(new_end, e.f, e.m)
      open[id] = open[id] - 1
      keep(e, tostring(new_end))
    else
      keep(e)
    end
  end
  put(new_end, marker.f, marker.m)
  r.MIDI_SetAllEvts(take, table.concat(out))
  r.GetSetMediaItemInfo_String(item, M.cut, table.concat(tail), true)
  -- the launcher counts a clip from the project's start
  r.SetMediaItemInfo_Value(item, "D_LENGTH", r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, 0) + heard))
  r.UpdateItemInProject(item)
  return true
end

return M
