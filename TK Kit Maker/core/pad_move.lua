-- A pad that goes to another place in its kit, or gets a copy there.
--
-- What a pad is made of depends on the kind of kit:
--
--   a track per pad     the track with everything on it: fader, effects, sends,
--                       automation. It really moves, so the order of the tracks
--                       stays the order of the pads. With RS5k the sampler is
--                       on it too; a pad of the drum engine has its sample and
--                       its settings on the kit's bus, and those go to the
--                       other pad there.
--   everything on one   RS5k: the sampler gets another note and another place in
--   track               the list of pads. The drum engine: sample, settings and
--                       name go to the other pad.
--
-- The steps are not done here; core/seq/lane_swap.lua has those. Nor is the undo
-- block: that is for whoever asks.
--
-- A pad is what ui/machine/kit.lua makes of it: { slot, note, path, row }.

local r = reaper
local Drum = require("core.drum")
local PadBase = require("core.seq.pad_base")
local PadNames = require("core.padnames")
local Params = require("core.seq.rs5k_params")
local Rack = require("core.rack")
local RS5K = require("core.rs5k")
local SeqBus = require("core.seq_bus")
local Tracks = require("core.seq.tracks")

local M = {}

local AUTO_NAME = "P_EXT:TK_KIT_MAKER_PAD_AUTO_NAME"
-- These travel with the file, so that it never sounds at another pad's level.
local WITH_FILE = { "Volume", "End", "Start" }

local function position(track) return math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1 end
local function engine_pad(note) return Drum.address(note - Drum.FIRST_NOTE + 1) end

-- ---------------------------------------------------------------------------
-- A pad of the drum engine
-- ---------------------------------------------------------------------------

-- `output` too on one track: where a pad comes out is part of it there. With a
-- track per pad the output says which track hears it, and that is the place.
local function settings(row, output)
  local out = {}
  for _, p in ipairs(Drum.E.PAD) do
    if p[1] ~= "Output" or output then out[p[1]] = Drum.get(row.track, row.fx, p[1]) end
  end
  return out
end

local function send_file(row, fx, path, values)
  Drum.quietly(function()
    Drum.load(row.track, fx, path or "")
    for _, name in ipairs(WITH_FILE) do Drum.set(row.track, fx, name, values[name]) end
  end)
end

local function set_rest(row, fx, values)
  -- (the end first: a start behind it would not be taken)
  for _, name in ipairs(WITH_FILE) do Drum.set(row.track, fx, name, values[name]) end
  for name, value in pairs(values) do
    if name ~= "Volume" and name ~= "Start" and name ~= "End" then Drum.set(row.track, fx, name, value) end
  end
end

-- ---------------------------------------------------------------------------
-- Tracks
-- ---------------------------------------------------------------------------

local function selection()
  local out = {}
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if r.GetMediaTrackInfo_Value(track, "I_SELECTED") == 1 then out[#out + 1] = track end
  end
  return out
end

local function select_all(list)
  r.SetOnlyTrackSelected(list[1])
  for i = 2, #list do r.SetMediaTrackInfo_Value(list[i], "I_SELECTED", 1) end
end

-- Two tracks that change places. Which track closes a folder goes by place, so
-- that is put back afterwards as it was.
local function swap_tracks(a, b)
  if position(a) > position(b) then a, b = b, a end
  local from, to = position(a), position(b)
  local depths = {}
  for i = from, to do depths[i] = r.GetMediaTrackInfo_Value(r.GetTrack(0, i), "I_FOLDERDEPTH") end
  local chosen = selection()
  r.SetOnlyTrackSelected(a)
  r.ReorderSelectedTracks(to, 0)
  r.SetOnlyTrackSelected(b)
  r.ReorderSelectedTracks(from, 0)
  for i = from, to do
    local track = r.GetTrack(0, i)
    if r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") ~= depths[i] then
      r.SetMediaTrackInfo_Value(track, "I_FOLDERDEPTH", depths[i])
    end
  end
  select_all(chosen)
  return position(a) == to and position(b) == from
end

-- The notes of the items on a pad's own track follow the pad: they were made
-- for this sampler, and it listens to another note from now on.
local function move_notes(track, from, to)
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local item = r.GetTrackMediaItem(track, i)
    for t = 0, r.CountTakes(item) - 1 do
      local take = r.GetTake(item, t)
      if take and r.TakeIsMIDI(take) then
        local _, count = r.MIDI_CountEvts(take)
        local changed = false
        for n = 0, count - 1 do
          local ok, _, _, _, _, _, pitch = r.MIDI_GetNote(take, n)
          if ok and pitch == from then
            r.MIDI_SetNote(take, n, nil, nil, nil, nil, nil, to, nil, true)
            changed = true
          end
        end
        if changed then r.MIDI_Sort(take) end
      end
    end
  end
end

local function set_note(row, from, to)
  if row.container then
    RS5K.set_note(row.track, row.fx, to)
    return
  end
  for fx = 0, r.TrackFX_GetCount(row.track) - 1 do
    if RS5K.looks_like(row.track, fx) and RS5K.note(row.track, fx) == from then RS5K.set_note(row.track, fx, to) end
  end
  -- Another instrument has a filter in front of it that picks the pad's note.
  local filter = row.note_filter_fx or -1
  if filter >= 0 then
    r.TrackFX_SetParamNormalized(row.track, filter, 0, to / 128)
    r.TrackFX_SetParamNormalized(row.track, filter, 1, to / 128)
  end
end

-- What the piano roll calls the two notes.
local function swap_note_names(host, a, b)
  if not r.GetTrackMIDINoteNameEx or not r.SetTrackMIDINoteNameEx then return end
  for _, track in ipairs({ host, SeqBus.find_bus(host) }) do
    local at_a, at_b = r.GetTrackMIDINoteNameEx(0, track, a, 0), r.GetTrackMIDINoteNameEx(0, track, b, 0)
    if at_a ~= at_b then
      r.SetTrackMIDINoteNameEx(0, track, a, -1, at_b or "")
      r.SetTrackMIDINoteNameEx(0, track, b, -1, at_a or "")
    end
  end
end

-- ---------------------------------------------------------------------------
-- Changing places
-- ---------------------------------------------------------------------------

-- Why these two cannot, or nil.
function M.why_not(a, b)
  for _, pad in ipairs({ a, b }) do
    local row = pad.row
    if row and not row.container then
      if r.GetMediaTrackInfo_Value(row.track, "I_FOLDERDEPTH") > 0 then
        return "Pad " .. pad.slot .. " has tracks inside it, so it stays where it is"
      end
      if not r.ReorderSelectedTracks then return "This needs a newer REAPER" end
    end
  end
  if a.row and b.row and not a.row.container and r.GetTrackDepth(a.row.track) ~= r.GetTrackDepth(b.row.track) then
    return "These pads are not in the same folder"
  end
end

-- Both pads exist, empty or not. `after` is called once everything is there: a
-- sample takes the drum engine a moment.
function M.swap(host, a, b, after)
  local one_track = a.row.container == true
  local kept = {}
  for _, pair in ipairs({ { a, b }, { b, a } }) do
    local pad, goes = pair[1], pair[2]
    if Drum.is(pad.row.fx) then
      kept[#kept + 1] = { pad = pad, fx = engine_pad(goes.note), values = settings(pad.row, one_track), other = goes }
    end
  end
  for _, k in ipairs(kept) do
    send_file(k.pad.row, k.fx, k.pad.path, k.values)
    -- The other one has a sampler of its own, so nothing comes back here.
    if #kept == 1 then Drum.quietly(function() Drum.load(k.pad.row.track, k.pad.row.fx, "") end) end
  end

  Drum.along(function()
    r.PreventUIRefresh(1)
    for _, k in ipairs(kept) do
      set_rest(k.pad.row, k.fx, k.values)
      if not one_track then Drum.mark(k.pad.row.track, Drum.pad(k.fx)) end
    end
    if one_track and #kept > 0 then
      local names = PadNames.load(host)
      local ga, gb = a.row.pad_guid or "", b.row.pad_guid or ""
      names[ga], names[gb] = names[gb], names[ga]
      PadNames.save(host, names)
    elseif one_track then
      local desc = Rack.of(host)
      local order = Rack.pad_order(host)
      if #order == 0 then order = Rack.pad_guids(host, desc.container) end
      local ga, gb = r.TrackFX_GetFXGUID(host, a.row.fx), r.TrackFX_GetFXGUID(host, b.row.fx)
      for i, guid in ipairs(order) do
        if guid == ga then order[i] = gb elseif guid == gb then order[i] = ga end
      end
      Rack.set_pad_order(host, order)
    end
    for _, pair in ipairs({ { a, b }, { b, a } }) do
      local pad, goes = pair[1], pair[2]
      if not Drum.is(pad.row.fx) then
        set_note(pad.row, pad.note, goes.note)
        if not one_track then move_notes(pad.row.track, pad.note, goes.note) end
      end
    end
    if not one_track then
      swap_tracks(a.row.track, b.row.track)
      local bus = SeqBus.find_bus(host)
      if bus then SeqBus.ensure_bus_sends(bus, Tracks.collect_lane_tracks(host)) end
    end
    swap_note_names(host, a.note, b.note)
    if after then after() end
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
  end)
end

-- ---------------------------------------------------------------------------
-- A copy
-- ---------------------------------------------------------------------------

local FADER = { "D_VOL", "D_PAN", "D_WIDTH", "I_PANMODE", "D_DUALPANL", "D_DUALPANR", "B_PHASE", "I_NCHAN" }
local SEND = { "D_VOL", "D_PAN", "B_MUTE", "B_PHASE", "B_MONO", "I_SENDMODE", "I_SRCCHAN", "I_DSTCHAN", "I_MIDIFLAGS" }

-- How a track sounds: its fader, its effects and where it is sent to.
local function copy_track(a, b)
  for _, key in ipairs(FADER) do r.SetMediaTrackInfo_Value(b, key, r.GetMediaTrackInfo_Value(a, key)) end
  for fx = r.TrackFX_GetCount(b) - 1, 0, -1 do r.TrackFX_Delete(b, fx) end
  for fx = 0, r.TrackFX_GetCount(a) - 1 do r.TrackFX_CopyToTrack(a, fx, b, fx, false) end
  for i = r.GetTrackNumSends(b, 0) - 1, 0, -1 do r.RemoveTrackSend(b, 0, i) end
  for i = 0, r.GetTrackNumSends(a, 0) - 1 do
    local dest = r.GetTrackSendInfo_Value(a, 0, i, "P_DESTTRACK")
    local at = dest ~= b and r.CreateTrackSend(b, dest) or -1
    if at >= 0 then
      for _, key in ipairs(SEND) do r.SetTrackSendInfo_Value(b, 0, at, key, r.GetTrackSendInfo_Value(a, 0, i, key)) end
    end
  end
end

local function copy_text(a, b, key)
  local _, text = r.GetSetMediaTrackInfo_String(a, key, "", false)
  r.GetSetMediaTrackInfo_String(b, key, text or "", true)
end

-- One RS5k as another, inside a container: there it cannot simply be copied
-- over, because every pad after it would change address.
local function copy_sampler(track, from, to)
  local function ask(key)
    local ok, v = r.TrackFX_GetNamedConfigParm(track, from, key)
    return ok and v ~= "" and v or nil
  end
  r.TrackFX_SetNamedConfigParm(track, to, "-FILE*", "")
  local n = 0
  while ask("FILE" .. n) and n < 128 do
    r.TrackFX_SetNamedConfigParm(track, to, "+FILE" .. n, ask("FILE" .. n))
    n = n + 1
  end
  r.TrackFX_SetNamedConfigParm(track, to, "DONE", "")
  for _, key in ipairs({ "MODE", "RSMODE" }) do
    if ask(key) then r.TrackFX_SetNamedConfigParm(track, to, key, ask(key)) end
  end
  for i = 0, r.TrackFX_GetNumParams(track, from) - 1 do
    -- (3 and 4 are the note, and that stays)
    if i ~= 3 and i ~= 4 then r.TrackFX_SetParamNormalized(track, to, i, (r.TrackFX_GetParamNormalized(track, from, i))) end
  end
end

-- The sampler may be standing on what a step asked of it. `playing` says so.
local function copy_base(from, to, playing)
  for kind in pairs(PadBase.KINDS) do
    local value = PadBase.stored(from.track, from.fx, kind)
    if value or playing then Params.set_pad_base(to.track, to.fx, kind, value or 0) end
  end
end

function M.why_no_copy(a, b)
  if a.row and b.row and Drum.is(a.row.fx) ~= Drum.is(b.row.fx) then
    return "These two pads do not have the same sampler"
  end
  -- (a sampler among the input effects)
  if a.row and not a.row.container and not Drum.is(a.row.fx) and a.row.fx >= 0x1000000 then
    return "The sampler of this pad is in the input effects, and cannot be copied"
  end
end

function M.copy(host, a, b, playing, after)
  local one_track, engine = a.row.container == true, Drum.is(a.row.fx)
  local values = engine and settings(a.row, one_track)
  if engine then send_file(b.row, b.row.fx, a.path, values) end

  Drum.along(function()
    r.PreventUIRefresh(1)
    if engine then set_rest(b.row, b.row.fx, values) end
    if one_track then
      if not engine then
        copy_sampler(host, a.row.fx, b.row.fx)
        copy_base(a.row, b.row, playing)
      end
      local names = PadNames.load(host)
      local name = names[a.row.pad_guid or ""]
      names[b.row.pad_guid or ""] = name and { name = name.name, auto = name.auto } or nil
      PadNames.save(host, names)
    else
      copy_track(a.row.track, b.row.track)
      copy_text(a.row.track, b.row.track, "P_NAME")
      copy_text(a.row.track, b.row.track, AUTO_NAME)
      if not engine then
        copy_text(a.row.track, b.row.track, PadBase.KEY)
        PadBase.forget()
        -- (its effects are those of the other track now, in the same order)
        local row = { track = b.row.track, note_filter_fx = a.row.note_filter_fx }
        set_note(row, a.note, b.note)
        row.fx = RS5K.find(row.track)
        if row.fx >= 0 then copy_base(a.row, row, playing) end
      end
    end
    if r.GetTrackMIDINoteNameEx then
      for _, track in ipairs({ host, SeqBus.find_bus(host) }) do
        r.SetTrackMIDINoteNameEx(0, track, b.note, -1, r.GetTrackMIDINoteNameEx(0, track, a.note, 0) or "")
      end
    end
    if after then after() end
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
  end)
end

return M
