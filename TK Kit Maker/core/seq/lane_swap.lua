-- Two lanes that change places, because their pads did.
--
-- A kit keeps its steps in several places: the page on screen, the other pages
-- (in memory, and on the track when they belong to no preset), the pages of the
-- chosen preset, the Euclid rings, and which lanes are on solo. They all go
-- together, or the beat would sound right on one page and wrong on the next.
-- The presets themselves are shared by all kits, so those stay as they are.
--
-- What is on the track comes back with REAPER's undo. Solo and the pages of a
-- preset live in memory only, so every swap is written down on the track as
-- well: when that list turns out shorter than the one we knew, the swap that is
-- gone from it is taken back here too.

local r = reaper
local json = require("core.json")
local VSTi = require("core.vsti_output")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local Patterns = require("core.seq.patterns")
local Euclid = require("core.seq.euclid")
local History = require("core.seq.history")

local M = {}

M.KEY = "P_EXT:TK_KIT_MAKER_SEQ_SWAPS"
local REMEMBERED = 64
local PAGES = Const.PATTERN_SLOTS

local function read(track, key)
  local ok, raw = r.GetSetMediaTrackInfo_String(track, key, "", false)
  return ok and type(raw) == "string" and raw or ""
end

-- { { id, preset, a, b }, ... }
local function decode(raw)
  if raw == "" then return {} end
  local ok, list = pcall(json.decode, raw)
  return ok and type(list) == "table" and list or {}
end

local function swap(t, a, b)
  if t then t[a], t[b] = t[b], t[a] end
end

-- What a lane draws by chance depends on its number. One that moves keeps the
-- number it had, or it would draw something else in its new place.
local function swap_lanes(t, a, b)
  if not t then return end
  for _, n in ipairs({ a, b }) do
    if t[n] then t[n].rand_lane = t[n].rand_lane or n end
  end
  swap(t, a, b)
  for _, n in ipairs({ a, b }) do
    if t[n] and t[n].rand_lane == n then t[n].rand_lane = nil end
  end
end

local function swap_page(seq, a, b)
  swap(seq.pattern, a, b)
  swap_lanes(seq.lane_settings, a, b)
end

-- The part that is in memory only.
local function in_memory(state, guid, preset, a, b)
  swap((state.step_solo_by_guid or {})[guid], a, b)
  swap((state.euclid_solo_by_guid or {})[guid], a, b)
  local pages = preset > 0 and ((state.working_patterns_by_guid or {})[guid] or {})[preset]
  for slot = 1, PAGES do
    if pages and type(pages[slot]) == "table" then swap_page(pages[slot], a, b) end
  end
  -- (read again from the track when it is asked for)
  if state.vsti_output_by_guid then state.vsti_output_by_guid[guid] = nil end
end

-- Every frame, for the kit on screen: notices a swap that was undone or redone.
function M.follow(state, parent)
  if not parent then return end
  local guid = Util.track_guid(parent)
  state.swaps_by_guid = state.swaps_by_guid or {}
  local raw, known = read(parent, M.KEY), state.swaps_by_guid[guid]
  if raw == known then return end
  state.swaps_by_guid[guid] = raw
  if not known then return end
  local was, is = decode(known), decode(raw)
  local here, common = {}, 0
  for _, s in ipairs(is) do here[s[1]] = true end
  for _, s in ipairs(was) do if here[s[1]] then common = math.max(common, s[1]) end end
  for i = #was, 1, -1 do
    if was[i][1] > common then in_memory(state, guid, was[i][2], was[i][3], was[i][4]) end
  end
  for _, s in ipairs(is) do
    if s[1] > common then in_memory(state, guid, s[2], s[3], s[4]) end
  end
end

local function write_down(state, parent, guid, preset, a, b)
  local list = decode(read(parent, M.KEY))
  local id = math.max(state.swap_id or 0, #list > 0 and tonumber(list[#list][1]) or 0) + 1
  state.swap_id = id
  list[#list + 1] = { id, preset, a, b }
  while #list > REMEMBERED do table.remove(list, 1) end
  local raw = json.encode(list)
  r.GetSetMediaTrackInfo_String(parent, M.KEY, raw, true)
  state.swaps_by_guid[guid] = raw
end

-- Part of the undo block of whoever moves the pads.
function M.swap(state, parent, a, b)
  local guid = Util.track_guid(parent)
  M.follow(state, parent)
  local preset = 0

  local open = state.step_cache_guid == guid and state.step_cache[guid] or nil
  if open or read(parent, Const.EXT_KEY) ~= "" then
    local seq = open or Patterns.load_sequence(parent)
    state.pattern_slot_by_guid = state.pattern_slot_by_guid or {}
    if not open then
      local slot = Patterns.scratch.load(parent, state, guid, Patterns.sequence_snapshot(seq))
      state.pattern_slot_by_guid[guid] = slot or state.pattern_slot_by_guid[guid]
    end
    local now = math.max(1, math.min(PAGES, math.floor(tonumber(state.pattern_slot_by_guid[guid]) or 1)))
    state.working_patterns_by_guid = state.working_patterns_by_guid or {}
    local mine = state.working_patterns_by_guid[guid] or {}
    state.working_patterns_by_guid[guid] = mine

    preset = math.max(0, math.floor(tonumber(seq.selected_pattern_index) or 0))
    local entry = preset > 0 and (state.pattern_library or {})[preset] or nil
    if not entry then
      preset = 0
    else
      -- The pages that were not opened yet still come from the preset, so this
      -- kit gets its own copy of them, as it does when you change a step.
      local pages = mine[preset] or {}
      mine[preset] = pages
      for slot = 1, PAGES do
        if slot == now then
          pages[slot] = Patterns.sequence_snapshot(seq)
        elseif type(pages[slot]) ~= "table" and type((entry.patterns or {})[slot]) == "table" then
          pages[slot] = Patterns.sanitize_sequence(entry.patterns[slot])
        end
      end
    end

    for slot = 1, PAGES do
      if mine[0] and type(mine[0][slot]) == "table" then swap_page(mine[0][slot], a, b) end
    end
    swap_page(seq, a, b)
    Patterns.save_sequence(parent, seq)
    if mine[0] then
      Patterns.scratch.save(parent, state, guid)
      if state.scratch_dirty_guid == guid then state.scratch_dirty_guid = nil end
    end
  end

  local rings = state.euclid_cache_guid == guid and state.euclid_cache[guid] or nil
  if rings or read(parent, History.KEYS.euclid[1]) ~= "" then
    rings = rings or Euclid.euclid_load(parent)
    swap_lanes(rings.lanes, a, b)
    Euclid.euclid_save(parent, rings)
  end

  -- Playing another instrument, a lane has a note of its own there.
  local output = VSTi.load(parent)
  if output.enabled then
    swap(output.notes, a, b)
    VSTi.save(parent, output)
  end

  in_memory(state, guid, preset, a, b)
  write_down(state, parent, guid, preset, a, b)

  if state.playing and state.current_guid == guid then
    swap(state.lane_play_steps, a, b)
    swap(state.lane_applied_step, a, b)
    swap(state.lane_applied_step_init, a, b)
    state.engine_dirty = true
  end
  -- It is in the undo point of the pads, so it needs none of its own.
  History.mark(parent)
end

return M
