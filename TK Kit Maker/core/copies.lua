-- A copy of a kit is a kit of its own.
--
-- Duplicate a track, paste it or insert a track template twice, and REAPER gives
-- the plug-ins in the copy new GUIDs. What a kit on one track wrote down about
-- itself goes by the old ones, so the copy did not look like a kit any more. And
-- every copy came with the number its sequencer listens to, so that one Play
-- started them all.
--
-- Both are put right here: the first once REAPER says that something in the
-- project changed, the second when a kit is about to sound.

local r = reaper
local json = require("core.json")
local Lane = require("core.lane")
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local SeqBus = require("core.seq_bus")
local PadNames = require("core.padnames")
local PadBase = require("core.seq.pad_base")
local Rack = require("core.rack")

local M = {}

local BASE_NOTE = 36

-- The container of a copy: what holds samplers, or nil.
local function samplers_in(track)
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    if Lane.container_count(track, fx) > 0 and RS5K.looks_like(track, Lane.container_child_address(track, fx, 1)) then return fx end
  end
end

-- Which sampler is which pad. The list that said so has the old GUIDs, but every
-- sampler still has the note of its pad. Where the notes do not say, by place.
local function order_by_note(track, fx)
  local guids, notes, lowest = Rack.pad_guids(track, fx), {}, 127
  for i = 1, #guids do
    notes[i] = RS5K.note(track, Lane.container_child_address(track, fx, i))
    if not notes[i] then return guids end
    lowest = math.min(lowest, notes[i])
  end
  local base = lowest < BASE_NOTE and lowest or BASE_NOTE
  local order, last = {}, 0
  for i, guid in ipairs(guids) do
    local pad = notes[i] - base + 1
    if order[pad] then return guids end
    order[pad], last = guid, math.max(last, pad)
  end
  if last > math.max(#guids, Drum.PADS) then return guids end
  for pad = 1, last do order[pad] = order[pad] or "" end
  return order
end

-- What was kept by the GUID of a sampler, under its new one.
local function rename_keys(track, key, was, order)
  local ok, raw = r.GetSetMediaTrackInfo_String(track, key, "", false)
  if not ok or not raw or raw == "" then return end
  local fine, kept = pcall(json.decode, raw)
  if not fine or type(kept) ~= "table" then return end
  local out = {}
  for name, value in pairs(kept) do out[name] = value end
  for pad, old in ipairs(was) do
    local new = order[pad]
    if old ~= "" and new and new ~= "" and kept[old] ~= nil then
      out[old] = nil
      out[new] = kept[old]
    end
  end
  r.GetSetMediaTrackInfo_String(track, key, json.encode(out), true)
end

-- Gives a kit on one track its mark back. Returns whether it needed that. A kit
-- whose sampler was taken away by hand has nothing to mark, and stays as it is.
function M.recognise(track)
  if Rack.container_guid(track) == "" or Rack.container_fx(track) >= 0 then return false end
  local fx = Drum.engine_fx(track)
  local engine = fx >= 0
  if not engine then fx = samplers_in(track) end
  if not fx then return false end
  if not engine then
    local was, order = Rack.pad_order(track), order_by_note(track, fx)
    if #was > 0 then
      rename_keys(track, PadNames.KEY, was, order)
      rename_keys(track, PadBase.KEY, was, order)
      PadBase.forget()
      Rack.set_pad_order(track, order)
    end
  end
  return Rack.mark_container(track, fx)
end

local owner_of = {} -- the kit a number belonged to when we last looked

-- Every number with the kits that have it, in the order of the project.
local function numbers()
  local with, order = {}, {}
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    local id = SeqBus.engine_id(track)
    if id > 0 then
      if not with[id] then with[id], order[#order + 1] = {}, id end
      with[id][#with[id] + 1] = track
    end
  end
  return with, order
end

local function keeper(id, kits)
  for _, track in ipairs(kits) do if track == owner_of[id] then return track end end
  return kits[1]
end

-- After every change in the project. None of this shows up as something to undo.
function M.tidy()
  for i = 0, r.CountTracks(0) - 1 do M.recognise(r.GetTrack(0, i)) end
  local with, order = numbers()
  for _, id in ipairs(order) do owner_of[id] = keeper(id, with[id]) end
end

-- When a kit is about to sound: no two kits listen to one number any more. The
-- kit that had it first keeps it.
--
-- Not sooner. The number is a parameter of a plug-in, and moving one makes an
-- undo point: right after pasting a kit it would sit between you and undoing
-- that. For the same reason it waits while you are going back and forth.
local looked, renewed = nil, false
function M.own_numbers()
  local count = r.GetProjectStateChangeCount(0)
  if count == looked then return end
  looked = count
  if renewed and r.Undo_CanRedo2(0) then return end
  local with, order = numbers()
  local copies = {}
  for _, id in ipairs(order) do
    local keeps = keeper(id, with[id])
    owner_of[id] = keeps
    for _, track in ipairs(with[id]) do if track ~= keeps then copies[#copies + 1] = track end end
  end
  if #copies == 0 then return end
  r.Undo_BeginBlock()
  for _, track in ipairs(copies) do
    SeqBus.renew_engine_id(track, owner_of)
    owner_of[SeqBus.engine_id(track)] = track
  end
  r.Undo_EndBlock("TK Kit Maker: Copy of a kit plays by itself", -1)
  renewed = true
end

SeqBus.before_number = M.own_numbers

return M
