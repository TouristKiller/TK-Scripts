-- TK Theme Bit - Launcher repair: a project saved while the clip launcher played holds the
-- launcher's mutes on the arrangement's items and the clips that were sounding. This puts such
-- a project right when it is opened, also when the launcher itself stays closed.
--
-- Loaded by Scripts/__startup.lua (the launcher asks before it adds that line; its Q menu changes it).
-- It looks at one small value of the active project twice a second. While the launcher is open
-- it keeps out of the way: the launcher looks after its own project.
--
-- It also keeps Bit's colours for the other TK scripts right while Bit's windows are closed
-- (TK_Theme_Bit_Palette.lua): they do it themselves while one is open.

local r = reaper
if TK_BIT_LAUNCHER_REPAIR then return end
TK_BIT_LAUNCHER_REPAIR = true

local EXT, TAG, GRID = "TK_BIT_LAUNCHER", "P_EXT:TK_BIT_LAUNCHER", "P_EXT:TK_BIT_LAUNCHER_GRID"

local function read(s)
  local fn = s and s ~= "" and load("return " .. s, "data", "t", {})
  local ok, v = pcall(fn or error)
  return ok and type(v) == "table" and v or nil
end

-- automation items have no delete of their own: the line goes out of the envelope's chunk
local function remove_pool(env, pool)
  local ok, chunk = r.GetEnvelopeStateChunk(env, "", false)
  if not ok then return end
  local out, gone = {}, false
  for line in (chunk .. "\n"):gmatch("(.-)\n") do
    if tonumber(line:match("^%s*POOLEDENVINST%s+(%S+)")) == pool then gone = true
    else out[#out + 1] = line end
  end
  if gone then r.SetEnvelopeStateChunk(env, table.concat(out, "\n"), false) end
end

local function repair(restore)
  r.PreventUIRefresh(1)
  local mute = {}
  for _, e in ipairs(read(restore) or {}) do if e.guid then mute[e.guid] = tonumber(e.mute) or 0 end end
  local pools = {}                                -- the automation clips that were sounding
  local _, voices = r.GetProjExtState(0, EXT, "voices")
  for _, e in ipairs(read(voices) or {}) do
    if e.tg and tonumber(e.pool) then pools[e.tg] = pools[e.tg] or {} table.insert(pools[e.tg], e.pool) end
  end
  -- the clips themselves stay; without a readable grid nothing is deleted, only muted
  local _, s = r.GetSetMediaTrackInfo_String(r.GetMasterTrack(0), GRID, "", false)
  local grid, clips = read(s), {}
  for _, lane in pairs(grid and grid.lanes or {}) do
    for _, slot in pairs(lane.slots or {}) do if slot.guid then clips[slot.guid] = true end end
  end
  for t = -1, r.CountTracks(0) - 1 do
    local track = t < 0 and r.GetMasterTrack(0) or r.GetTrack(0, t)
    for _, pool in ipairs(pools[r.GetTrackGUID(track)] or {}) do
      for e = 0, r.CountTrackEnvelopes(track) - 1 do remove_pool(r.GetTrackEnvelope(track, e), pool) end
    end
    local _, ours = r.GetSetMediaTrackInfo_String(track, TAG, "", false)
    for i = r.CountTrackMediaItems(track) - 1, 0, -1 do
      local item = r.GetTrackMediaItem(track, i)
      local _, guid = r.GetSetMediaItemInfo_String(item, "GUID", "", false)
      if t >= 0 and ours == "1" then
        if grid and not clips[guid] then r.DeleteTrackMediaItem(track, item)
        else r.SetMediaItemInfo_Value(item, "B_MUTE", 1) end
      elseif mute[guid] then
        r.SetMediaItemInfo_Value(item, "B_MUTE", mute[guid])
      end
    end
  end
  r.SetProjExtState(0, EXT, "restore", "")
  r.SetProjExtState(0, EXT, "running", "")
  r.SetProjExtState(0, EXT, "voices", "")
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
end

local PAL
do
  local ok, v = pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Palette.lua")
  PAL = ok and type(v) == "table" and v or nil
end

local at, dirty = 0, nil
local function watch()
  local t = r.time_precise()
  if t - at > 0.5 then
    at = t
    if r.GetExtState("TK Theme Bit", "launcher_repair") == "0" then return end   -- switched off: the next start too
    if PAL then PAL.watch() end
    if r.GetExtState("TK Theme Bit", "launcher_open") ~= "1" then
      local _, running = r.GetProjExtState(0, EXT, "running")
      local _, restore = r.GetProjExtState(0, EXT, "restore")
      if running ~= "" or restore ~= "" then
        repair(restore)
        dirty = { path = select(2, r.EnumProjects(-1)), at = t + 1 }
      end
    end
  end
  -- the file on disk is still the old one, so the project counts as changed. REAPER clears
  -- that mark again just after loading, hence a little later
  if dirty and t > dirty.at then
    if dirty.path == select(2, r.EnumProjects(-1)) then r.MarkProjectDirty(0) end
    dirty = nil
  end
  r.defer(watch)
end
watch()
