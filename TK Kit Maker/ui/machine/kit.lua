-- The kit on the Machine page: which one it is, what is on its pads, and
-- putting something else there.

local r = reaper
local json = require("core.json")
local Categories = require("core.categories")
local Picker = require("core.picker")
local Rack = require("core.rack")
local Copies = require("core.copies")
local NoteNames = require("core.note_names")
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local Deck = require("core.seq.deck")
local SeqBus = require("core.seq_bus")
local PadBase = require("core.seq.pad_base")
local History = require("core.seq.history")
local Tracks = require("core.seq.tracks")
local Lane = require("core.lane")
local Patterns = require("core.seq.patterns")
local LaneOptions = require("core.seq.lane_options")
local Player = require("core.seq.player")
local Euclid = require("core.seq.euclid")
local Params = require("core.seq.rs5k_params")
local Resample = require("core.resample")
local Duration = require("core.duration")
local Loudness = require("core.loudness")
local PadNames = require("core.padnames")
local PadMove = require("core.pad_move")
local PadOutput = require("core.pad_output")
local LaneSwap = require("core.seq.lane_swap")
local EngineFile = require("data.drum_engine_jsfx")
local Manager = require("ui.rs5k_manager_view")
local Browser = require("ui.browser_view")

local Model = Manager.model
local M = {}

M.PADS = 16
local BASE_NOTE = 36
local LOCK_KEY = "P_EXT:TK_KIT_MAKER_PAD_LOCKS"
-- A project says when it changed; this is for the few things it does not count,
-- such as another script writing on a track.
local REFRESH = 0.5

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

local function valid(track)
  if not track then return false end
  if not r.ValidatePtr2 then return true end
  return r.ValidatePtr2(0, track, "MediaTrack*") == true
end

local function state_of(app)
  app.kit = app.kit or { rows = {}, pads = {}, locks = {}, kits = {}, armed = false }
  return app.kit
end

-- ---------------------------------------------------------------------------
-- Which kit
-- ---------------------------------------------------------------------------

-- Selecting a vocal to turn it down should not take the kit off the screen, nor
-- stop the beat, so a folder only counts when its tracks are pads. What is in a
-- folder inside it says nothing. Pads do not have to be samplers: with `by_hand`
-- any instrument will do, for a folder you point out yourself.
local function is_kit(host, by_hand)
  local desc = Rack.of(host)
  if not desc then return false end
  if desc.style == "container" then return true end
  if desc.parent ~= host then return false end
  if SeqBus.find_bus(host) then return true end
  local depth = r.GetTrackDepth(host)
  for i = math.floor(r.GetMediaTrackInfo_Value(host, "IP_TRACKNUMBER") or 1), r.CountTracks(0) - 1 do
    local child = r.GetTrack(0, i)
    local level = child and r.GetTrackDepth(child) or depth
    if level <= depth then break end
    if level == depth + 1 then
      if RS5K.find(child) >= 0 then return true end
      if by_hand and r.TrackFX_GetInstrument and r.TrackFX_GetInstrument(child) >= 0 then return true end
    end
  end
  return false
end

local function list_kits()
  local out = {}
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if track and is_kit(track, false) then out[#out + 1] = track end
  end
  return out
end

-- The kit this window stays with, whatever you select. Kept in the project, so
-- it is still so tomorrow. Nil when there is none, or when it is gone.
local SECTION, STAY = "TK_Kit_Maker", "stay_with_kit"

local function stay_with(track)
  if r.SetProjExtState then r.SetProjExtState(0, SECTION, STAY, track and r.GetTrackGUID(track) or "") end
end

local function staying()
  if not r.GetProjExtState then return nil end
  local _, guid = r.GetProjExtState(0, SECTION, STAY)
  if not guid or guid == "" then return nil end
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    if r.GetTrackGUID(track) == guid then return is_kit(track, true) and track or nil end
  end
end

function M.stays(app) return state_of(app).stays == true end

function M.stay(app, on)
  local k = state_of(app)
  stay_with(on and valid(k.track) and k.track or nil)
  k.stays = on
  k.seen_count = nil
end

-- The selected folder, when it is no kit by itself but has instruments in it
-- that could be the pads of one.
function M.candidate(app)
  local track = state_of(app).candidate
  return valid(track) and track or nil
end

-- The kit to show: the one this window stays with, else the one you selected,
-- else the last one that was, else the first one there is.
function M.host(app)
  local k = state_of(app)
  local count = r.GetProjectStateChangeCount and r.GetProjectStateChangeCount(0) or 0
  local selected = Rack.selected_host()
  if count ~= k.seen_count or selected ~= k.seen_selected then
    k.seen_count = count
    k.stale = true
    Copies.tidy()
    selected = Rack.selected_host()
    k.seen_selected = selected
    k.kits = list_kits()
    local stays = staying()
    if stays and valid(Rack.made) then
      stays = Rack.made
      stay_with(stays)
    end
    Rack.made = false
    k.stays = stays ~= nil
    local kit = selected ~= nil and is_kit(selected, false)
    k.candidate = selected and not kit and is_kit(selected, true) and selected or nil
    if stays then
      k.track = stays
    elseif kit then
      k.track = selected
    end
    if not valid(k.track) or not Rack.of(k.track) then k.track = k.kits[1] or k.candidate end
  end
  if not valid(k.track) then k.track = nil end
  return k.track
end

function M.kits(app) return state_of(app).kits end

function M.show(app, track)
  if not valid(track) then return end
  if M.stays(app) then stay_with(track) end
  state_of(app).track = track
  state_of(app).stale = true
  r.SetOnlyTrackSelected(track)
end

-- ---------------------------------------------------------------------------
-- What is on the pads
-- ---------------------------------------------------------------------------

local name_cache = {}

-- "007_Kick_Deep 02.wav" reads as "Kick Deep 02" on a pad two fingers wide.
function M.clean_name(raw)
  local hit = name_cache[raw]
  if hit then return hit end
  local s = raw:gsub("%.[%w][%w][%w]?[%w]?$", "")
  s = Model.strip_slot_prefix(s)
  s = s:gsub("_", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then s = raw end
  name_cache[raw] = s
  return s
end

-- What is on a pad in a word: Kick, Snare, Hihat(c). A sample whose name says
-- nothing keeps that name.
local auto_names = {}
function M.auto_name(pad)
  if pad.empty then return pad.name end
  local from = pad.path and pad.path:match("([^/\\]+)$") or pad.name
  local role = auto_names[from]
  if not role then
    role = Tracks.detect_lane_role_name((from:gsub("%.%w+$", "")))
    auto_names[from] = role
  end
  return role == "Other" and pad.name or role
end

-- Most particular first: an open hat is a hihat too, and would never get its
-- own answer behind it.
local ROLE_ORDER = {
  "hihat_open", "hihat_closed", "kick", "snare", "clap", "rim", "tom", "crash", "ride", "hihat",
  "shaker", "cymbal", "perc", "808", "bass", "vocal", "fx",
}
local FAMILY = {
  kick = "kick", ["808"] = "kick", bass = "kick",
  snare = "snare", clap = "snare", rim = "snare",
  hihat = "hat", hihat_open = "hat", hihat_closed = "hat", crash = "hat", ride = "hat", cymbal = "hat",
  tom = "tom",
}
local role_cache = {}

-- What kind of drum a file is, by its name: one of the category ids, or nil.
function M.role(path)
  if not path or path == "" then return nil end
  local hit = role_cache[path]
  if hit == nil then
    hit = false
    for _, id in ipairs(ROLE_ORDER) do
      if Categories.has(path, id) then hit = id break end
    end
    role_cache[path] = hit
  end
  return hit or nil
end

-- Whether a file counts as this kind of drum. "808" says which machine as often
-- as which drum, so there the rest of the name decides: an 808 hat is a hat.
function M.is(path, id)
  return Categories.has(path, id) and (id ~= "808" or M.role(path) == "808")
end

local function read_locks(track)
  local ok, raw = r.GetSetMediaTrackInfo_String(track, LOCK_KEY, "", false)
  local out = {}
  if ok and raw and raw ~= "" then
    local decoded_ok, list = pcall(json.decode, raw)
    if decoded_ok and type(list) == "table" then
      for _, slot in ipairs(list) do out[math.floor(tonumber(slot) or 0)] = true end
    end
  end
  return out
end

-- The note of the first pad. A kit whose first pads are missing still starts at
-- C1, because that is where the sequencer starts; only one that has notes
-- outside those sixteen is a kit that begins somewhere else.
local function first_note(rows)
  for _, row in ipairs(rows) do
    if row.note and (row.note < BASE_NOTE or row.note >= BASE_NOTE + M.PADS) then return Model.detect_grid_base_note(rows) end
  end
  return BASE_NOTE
end

local function refresh(app, track)
  local k = state_of(app)
  local t = now()
  if not k.stale and k.rows_of == track and t - (k.read_at or 0) < REFRESH then return k end
  k.stale, k.rows_of, k.read_at = false, track, t

  k.rows = Model.collect_rows(track)
  k.base_note = first_note(k.rows)
  local map = Model.rows_by_slot(k.rows, k.base_note)
  k.pads = {}
  for slot = 1, M.PADS do
    local row = map[slot]
    local path = row and row.sample_path
    if path == "" then path = nil end
    local raw = row and row.track_name or ""
    local from, to
    if path then
      local fx = Drum.is(row.fx) and row.fx or (row.container and row.fx or RS5K.find(row.track))
      if fx and fx >= 0 then from, to = RS5K.get_range(row.track, fx) end
    end
    local role = M.role(path) or (row and M.role(raw)) or nil
    k.pads[slot] = {
      slot = slot,
      row = row,
      path = path,
      from = from,
      to = to,
      role = role,
      family = role and (FAMILY[role] or "perc") or "perc",
      name = raw ~= "" and M.clean_name(raw) or string.format("Pad %02d", slot),
      empty = row == nil or (path == nil and not (row.note_filter_fx and row.note_filter_fx >= 0)),
      note = row and row.note or (k.base_note + slot - 1),
    }
  end
  k.locks = read_locks(track)
  k.armed = Model.rack_all_armed(track, k.rows)
  k.lanes = Model.lane_tracks_from_rows(k.rows)
  Model.sync_note_filters(k.rows)
  if not k.trial then
    -- The names on the pads, in the MIDI editor as well. A pad without a sound or
    -- a name of its own leaves the note as it is: C#2 says more than Pad 02.
    local names = {}
    for slot = M.PADS, 1, -1 do
      local pad = k.pads[slot]
      local nameless = pad.empty and (not pad.row or pad.name:match("^Pad %d+$"))
      names[math.floor(pad.note)] = nameless and "" or (app.pad_auto_name and M.auto_name(pad) or pad.name)
    end
    NoteNames.set(track, names)
    NoteNames.set(SeqBus.find_bus(track), names)
  end
  return k
end

-- The kit as it stands, or nil when the project has none.
function M.open(app)
  local track = M.host(app)
  if not track then return nil end
  return refresh(app, track), track
end

function M.touch(app) state_of(app).stale = true end

-- ---------------------------------------------------------------------------
-- Selecting
-- ---------------------------------------------------------------------------

function M.selected(app)
  local slot = math.floor(tonumber(app.rs5k_manager and app.rs5k_manager.selected_slot) or 1)
  return math.max(1, math.min(M.PADS, slot))
end

function M.select(app, slot)
  app.rs5k_manager.selected_slot = slot
  local pad = state_of(app).pads[slot]
  if pad and pad.row and valid(pad.row.track) then r.SetOnlyTrackSelected(pad.row.track) end
end

-- ---------------------------------------------------------------------------
-- Hearing a pad
-- ---------------------------------------------------------------------------

-- Armed, a click goes to the sampler as a note, and you hear the pad as it will
-- be in the track. Not armed, REAPER throws that note away -- so the file is
-- played instead, at the pad's own level and pitch, rather than nothing at all.
function M.play(app, slot)
  local k = state_of(app)
  local pad = k.pads[slot]
  if not pad or not pad.row or pad.empty then return end
  local manager = app.rs5k_manager
  manager.pad_click_flash = manager.pad_click_flash or {}
  manager.pad_click_flash[slot] = now() + 0.16
  -- A pad of the drum engine always sounds as it will in the track.
  if k.armed or Drum.is(pad.row.fx) then
    Model.audition(app, pad.row, k.track, k.lanes)
    return
  end
  if not pad.path or not Browser.model.play_preview(app, pad.path) then return end
  local state, row = app.browser, pad.row
  if not r.CF_Preview_SetValue or not state.preview then return end
  local from, to = RS5K.get_range(row.track, row.fx)
  local length = r.GetMediaSourceLength and state.preview_source
    and tonumber((r.GetMediaSourceLength(state.preview_source))) or 0
  local db = PadBase.get(row.track, row.fx, "volume")
  r.CF_Preview_SetValue(state.preview, "D_VOLUME", 10 ^ (db / 20))
  r.CF_Preview_SetValue(state.preview, "D_PAN", PadBase.get(row.track, row.fx, "pan") / 100)
  r.CF_Preview_SetValue(state.preview, "D_PITCH", PadBase.get(row.track, row.fx, "pitch"))
  if from and to and length > 0 then
    r.CF_Preview_SetValue(state.preview, "D_POSITION", from * length)
    k.preview_path = pad.path
    k.preview_end = to < 0.999 and to * length or nil
  end
end

-- You struck a pad: you hear it, and while recording it goes into the pattern.
function M.strike(app, D, slot)
  M.select(app, slot)
  M.play(app, slot)
  if D then Deck.struck(D, slot, 127, 0) end
end

-- Recording needs the pads to answer to a keyboard, so it arms the kit. However
-- the take ends, it is put back here.
function M.disarm(app)
  local was = app.armed_to_record
  if not was then return end
  app.armed_to_record = nil
  if not valid(was.track) then return end
  local rows = {}
  for _, row in ipairs(was.rows) do if row.track and valid(row.track) then rows[#rows + 1] = row end end
  Model.set_rack_arm_state(was.track, rows, false, nil)
  state_of(app).stale = true
end

function M.record(app, D, on)
  local k = state_of(app)
  Deck.record(D, on)
  if on and not k.armed and (r.GetNumMIDIInputs and r.GetNumMIDIInputs() or 0) > 0 then
    M.arm(app, true)
    app.armed_to_record = { track = k.track, rows = k.rows }
  elseif not on then
    M.disarm(app)
  end
end

-- The same as striking a pad, from a MIDI keyboard. The sound comes from the
-- track by itself, so this only has to write it down. `D` may be nil.
function M.listen(app, D)
  state_of(app).D = D
  local state = app.sequencer
  if not state.recording then return M.disarm(app) end
  if not D or D.mode ~= "step" then
    state.recording = nil
    return M.disarm(app)
  end
  local k = state_of(app)
  for _, hit in ipairs(Deck.new_notes(D)) do
    for slot, pad in pairs(k.pads) do
      if math.floor(pad.note) == hit.note then Deck.struck(D, slot, hit.velocity, hit.age) end
    end
  end
  Deck.record_tick(D)
end

-- The kind of drum on each pad, for what has to choose between them.
function M.roles(app)
  local out = {}
  for slot, pad in pairs(state_of(app).pads) do
    if not pad.empty then out[slot] = pad.role or "perc" end
  end
  return out
end

function M.open_sampler(app, slot)
  local pad = state_of(app).pads[slot]
  if pad and pad.row then Model.open_row_rs5k(pad.row) end
end

function M.release(app, slot)
  local manager, k = app.rs5k_manager, state_of(app)
  if manager.track_audition_slot == slot then
    Model.stop_audition(manager, k.track, k.lanes)
  end
end

-- A pad of the drum engine lights up whenever it sounds, whoever struck it: the
-- beat, an item in the project or your keyboard.
local function light_struck_pads(app, k)
  local manager = app.rs5k_manager
  if not manager then return end
  k.hits = k.hits or {}
  for slot, pad in pairs(k.pads) do
    local row = pad.row
    if row and Drum.is(row.fx) and valid(row.track) then
      local hits = Drum.activity(row.track, row.fx)
      local seen = k.hits[slot]
      if seen and seen[1] == row.track and hits > seen[2] then
        manager.pad_click_flash = manager.pad_click_flash or {}
        manager.pad_click_flash[slot] = now() + 0.12
      end
      k.hits[slot] = { row.track, hits }
    end
  end
end

-- Also: a pad that plays part of its file has to stop there in the preview too.
function M.tick(app)
  local k = state_of(app)
  M.resample_now(app)
  M.trial_tick(app)
  M.move_now(app)
  light_struck_pads(app, k)
  local state = app.browser
  if not k.preview_end or not state then return end
  if not state.preview or state.preview_path ~= k.preview_path then
    k.preview_end = nil
    return
  end
  local ok, at = r.CF_Preview_GetValue(state.preview, "D_POSITION")
  if ok and at and at >= k.preview_end then
    Browser.model.stop_preview(state)
    k.preview_end = nil
  end
end

function M.arm(app, on)
  local k = state_of(app)
  Model.sync_bus(k.track, k.lanes, true)
  Model.set_rack_arm_state(k.track, k.rows, on, nil)
  k.stale = true
end

-- ---------------------------------------------------------------------------
-- Changing what is on a pad
-- ---------------------------------------------------------------------------

-- The pad itself is there, whether it has a sound or not.
local function exists(pad) return pad.row ~= nil and not (pad.row.container and pad.row.fx < 0) end

-- A kit does not always have all sixteen. Puts in what is missing up to and
-- with this pad, so that it has its place and the sequencer finds it there.
-- Returns the pad, or nil. Part of the undo point of whoever asks.
local function make(app, slot)
  local k = state_of(app)
  if exists(k.pads[slot]) then return k.pads[slot] end
  for n = 1, slot do
    if not exists(k.pads[n]) then
      local desc, note = Rack.of(k.track), k.base_note + n - 1
      if not desc then return nil end
      if desc.style == "container" then
        if not Rack.add_container_pad(desc, n, note) then return nil end
      elseif not Rack.add_track_pad(k.track, n, note, Tracks.collect_lane_tracks(k.track)[n]) then
        return nil
      end
      k.stale = true
      refresh(app, k.track)
      if not exists(k.pads[n]) then return nil end
    end
  end
  Model.sync_bus(k.track, k.lanes, false)
  r.TrackList_AdjustWindows(false)
  return k.pads[slot]
end

local function sampler(row) return row.container and row.fx or RS5K.find(row.track) end

-- What the volume of a pad may be, in dB, and how far it is moved to make up
-- for another sample. One that was next to silent is no measure for the rest.
local LOWEST, HIGHEST, FURTHEST = -60, 6, 18

-- What a pad was given, so that a limit it ran into once is not carried on from
-- sample to sample until nothing is left of its level.
local levels = {}

local function level_key(row) return tostring(r.GetTrackGUID(row.track)) .. "|" .. tostring(row.pad_guid or row.fx) end

-- How loud a pad sounds now: { target =, volume =, ceiling = }, or nil when that
-- cannot be said or is not wanted.
local function level_of(app, pad)
  local row = pad.row
  if app.match_level == false or not pad.path or not row then return nil end
  local fx = sampler(row)
  if fx < 0 then return nil end
  local volume = Params.pad_value(row.track, fx, "volume", app.sequencer and app.sequencer.playing == true)
  local known = levels[level_key(row)]
  if known and known.path == pad.path and (math.abs(known.volume - volume) < 0.06 or Drum.loading()) then
    return { target = known.target, volume = known.from, ceiling = known.ceiling }
  end
  local m = Loudness.of(pad.path, RS5K.get_range(row.track, fx))
  return m and { target = m.loud + volume, volume = volume, ceiling = m.peak + volume } or nil
end

-- Gives the pad the volume at which `path`, or the part `cut` of it, sounds as
-- loud as what was there.
local function keep_level(row, path, level, cut)
  local fx = sampler(row)
  local m = level and fx >= 0 and Loudness.of(path, cut and cut.from, cut and cut.to)
  if not m then return end
  local v = Loudness.volume(m, level.target, math.max(LOWEST, level.volume - FURTHEST),
    math.min(HIGHEST, level.volume + FURTHEST), level.ceiling)
  levels[level_key(row)] = { path = path, volume = v, from = level.volume, target = level.target, ceiling = level.ceiling }
  Drum.along(function() Params.set_pad_base(row.track, fx, "volume", v) end)
end

-- What a pad is called after a part of a file went on it.
local function call(row, name)
  if row.container then
    if row.pad_guid then PadNames.suggest(row.track, row.pad_guid, name) end
  else
    r.GetSetMediaTrackInfo_String(row.track, "P_NAME", name, true)
  end
end

-- `level` when it is known already, false to leave the volume alone. `cut` is
-- { from =, to =, name = } for a part of the file.
local function put(app, pad, path, level, cut)
  pad = make(app, pad.slot)
  local row = pad and pad.row
  if not row or not valid(row.track) then return false end
  local had = pad.path
  if level == nil and (had ~= path or cut) then level = level_of(app, pad) end
  if not Model.load_sample_into_row(row, path, state_of(app).base_note + pad.slot - 1) then return false end
  -- Start and end were set on the sample that was there. Anything else about
  -- the pad -- pitch, pan, envelope -- belongs to the pad and stays. Its volume
  -- follows, so that it sounds as loud as it did.
  if cut or had and had ~= path then
    local fx = sampler(row)
    if fx >= 0 then Drum.along(function() RS5K.set_range(row.track, fx, cut and cut.from or 0, cut and cut.to or 1) end) end
  end
  if cut then Drum.along(function() call(row, cut.name) end) end
  if level then keep_level(row, path, level, cut) end
  return true
end

-- ---------------------------------------------------------------------------
-- Trying samples on a pad, while the beat goes on
--
-- What is tried is really on the pad, so it sounds as it will: in time, at the
-- pad's own pitch and through its own effects. Only there is nothing to undo
-- yet. Keeping it makes one point, however many you went through, and putting
-- it back leaves none.
-- (That is so in a kit on the drum engine. With RS5k REAPER notes every sample
-- that goes into it, and nothing here can keep it from doing so.)
-- ---------------------------------------------------------------------------

function M.trial(app) return state_of(app).trial end

local function same(a, b) return (a or ""):gsub("\\", "/") == (b or ""):gsub("\\", "/") end

local function trial_pad(app)
  local k = state_of(app)
  local t = k.trial
  return t and t.track == k.track and k.pads[t.slot] or nil
end

-- Takes what is on the pad now for the answer.
function M.keep(app)
  local k = state_of(app)
  local t = k.trial
  if not t then return false end
  k.trial, k.trial_ended = nil, now()
  if not valid(t.track) or not valid(t.row.track) or t.path == t.old.path then return false end
  local what = "TK Kit Maker: Load sample on pad " .. t.slot
  if Drum.is(t.row.fx) then
    Drum.point(t.row.track, what)
  else
    -- REAPER makes a point by itself whenever the file or the volume of an RS5k
    -- changes. Then there is nothing left here for it to make one of.
    r.Undo_BeginBlock()
    r.Undo_EndBlock(what, -1)
  end
  k.stale = true
  return true
end

local function restore(app, t)
  local row, old = t.row, t.old
  local fx = sampler(row)
  if fx < 0 then return end
  Drum.quietly(function()
    if old.path then RS5K.load(row.track, fx, old.path) else RS5K.unload(row.track, fx) end
    Drum.along(function()
      if old.from and old.to then RS5K.set_range(row.track, fx, old.from, old.to) end
      Params.set_pad_base(row.track, fx, "volume", old.volume)
      if row.container then
        local pads = PadNames.load(row.track)
        pads[row.pad_guid or ""] = old.label
        PadNames.save(row.track, pads)
      else
        r.GetSetMediaTrackInfo_String(row.track, "P_NAME", old.name, true)
      end
    end)
  end)
  state_of(app).stale = true
end

-- Puts back what was there before the first one was tried.
function M.put_back(app)
  local k = state_of(app)
  local t = k.trial
  if not t then return false end
  k.trial, k.trial_ended = nil, now()
  if valid(t.track) and valid(t.row.track) and t.path ~= t.old.path then restore(app, t) end
  return true
end

-- Puts a sample on a pad to hear it there. `hear` plays it once when the beat
-- does not come by this pad.
function M.try(app, slot, path, hear)
  local k = state_of(app)
  local t = k.trial
  if t and (t.slot ~= slot or t.track ~= k.track) then
    M.keep(app)
    t = nil
  end
  local pad = k.pads[slot]
  if not pad or not path or path == "" then return false end
  if not exists(pad) then
    -- The place itself is worth a point of its own: it stays when the sample goes.
    r.Undo_BeginBlock()
    pad = make(app, slot)
    r.Undo_EndBlock("TK Kit Maker: Add pad " .. slot, -1)
    if not pad then return false end
  end
  local row = pad.row
  local fx = sampler(row)
  if fx < 0 and not t then return M.load(app, slot, path) end
  if not t then
    local from, to = RS5K.get_range(row.track, fx)
    t = { slot = slot, track = k.track, row = row, path = pad.path, level = level_of(app, pad) or false, old = {
      path = pad.path, from = from, to = to,
      volume = Params.pad_value(row.track, fx, "volume", app.sequencer.playing == true),
      name = select(2, r.GetSetMediaTrackInfo_String(row.track, "P_NAME", "", false)),
      label = row.container and PadNames.load(row.track)[row.pad_guid or ""] or nil,
    } }
  end
  if path ~= t.path then
    if path == t.old.path then
      restore(app, t)
    else
      local ok
      local level = level_of(app, pad) or t.level
      Drum.quietly(function() ok = put(app, pad, path, level) end)
      if not ok then return false end
    end
    t.path = path
    k.trial = t
    k.stale = true
    refresh(app, k.track)
  end
  k.hear = hear and { slot = slot, at = now() } or nil
  return true
end

-- Enter and Esc while something is being tried. A second press of either, right
-- after, does nothing: Esc would have closed the window.
function M.trial_keys(app, enter, escape)
  local k = state_of(app)
  if not enter and not escape then return false end
  if k.trial then
    if enter then M.keep(app) else M.put_back(app) end
    return true
  end
  return now() - (k.trial_ended or -10) < 1
end

-- Whether the beat that plays strikes this pad.
local function in_beat(app, slot)
  local D, state = state_of(app).D, app.sequencer
  if not D or not state.playing or not D.playing then return false end
  if Deck.any_solo(D) and not Deck.solo_map(D)[slot] then return false end
  local seq = D.mode == "euclid" and (state.euclid_seq_cache or {})[D.guid] or D.seq
  if not seq or not seq.pattern or not seq.pattern[slot] then return false end
  if seq.lane_settings and seq.lane_settings[slot] and seq.lane_settings[slot].muted then return false end
  for _, on in pairs(seq.pattern[slot]) do if on == 1 then return true end end
  return false
end

-- Every frame: plays what was asked for once it is there, and notices when the
-- pad, the kit or the page is no longer the one it was about.
function M.trial_tick(app)
  local k = state_of(app)
  local h = k.hear
  if h then
    local pad = k.pads[h.slot]
    if not pad or not pad.row or now() - h.at > 3 then
      k.hear = nil
    elseif not Drum.is(pad.row.fx) or Drum.status(pad.row.track, pad.row.fx) == "ready" then
      k.hear = nil
      if not in_beat(app, h.slot) then M.play(app, h.slot) end
    end
  end
  local t = k.trial
  if not t then return end
  if not valid(t.track) or not valid(t.row.track) then
    k.trial = nil
  elseif t.track ~= k.track or M.selected(app) ~= t.slot or app.view ~= "machine" then
    M.keep(app)
  elseif not k.stale and not Drum.loading() then
    -- Undone, or changed from somewhere else.
    local pad = trial_pad(app)
    if not pad or not same(pad.path, t.path) then k.trial = nil end
  end
end

function M.load(app, slot, path, cut)
  local k = state_of(app)
  local t = k.trial
  M.keep(app)
  if t and t.slot == slot and t.track == k.track and same(t.path, path) and not cut then return true end
  local pad = k.pads[slot]
  if not pad or not path or path == "" then return false end
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local ok = put(app, pad, path, nil, cut)
  r.PreventUIRefresh(-1)
  Drum.end_block("TK Kit Maker: Load " .. (cut and "slice" or "sample") .. " on pad " .. slot)
  k.stale = true
  return ok
end

-- Takes the sound off a pad of the drum engine. The pad keeps its settings.
function M.empty(app, slot)
  M.keep(app)
  local k = state_of(app)
  local row = k.pads[slot] and k.pads[slot].row
  if not row or not Drum.is(row.fx) then return false end
  r.Undo_BeginBlock()
  local ok = Drum.load(row.track, row.fx, "")
  Drum.end_block("TK Kit Maker: Empty pad " .. slot)
  k.stale = true
  return ok
end

-- ---------------------------------------------------------------------------
-- Resampling: what the kit plays becomes the sample on a pad
-- ---------------------------------------------------------------------------

-- A pad as it was made, for a sound that has everything in it already. Its
-- output and its choke group say where it belongs in the kit, so those stay.
local function plain(pad, cut)
  local row = pad.row
  if Drum.is(row.fx) then
    for _, p in ipairs(EngineFile.PAD) do
      if p[1] ~= "Output" and p[1] ~= "Choke" and not (cut and (p[1] == "Start" or p[1] == "End")) then Drum.set(row.track, row.fx, p[1], tonumber(p[2]:match("^(-?[%d.]+)<"))) end
    end
    return
  end
  local fx = row.container and row.fx or RS5K.find(row.track)
  if fx < 0 then return end
  for kind in pairs(PadBase.KINDS) do Params.set_pad_base(row.track, fx, kind, 0) end
  if not cut then RS5K.set_range(row.track, fx, 0, 1) end
  Params.set_rs5k_obey_note_off(row.track, fx, false)
end

-- A cut loop on the pads that are there: `slices` as core/slice.lua makes them.
-- The pads get the settings of a new one, or the loop would not sound as it did
-- when its slices are played in a row. Returns how many are on.
function M.load_slices(app, path, slices, name_of)
  local k = state_of(app)
  if not k.track then return 0 end
  M.keep(app)
  local done = 0
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  for _, s in ipairs(slices) do
    local pad = k.pads[s.pad]
    local cut = { from = s.start01, to = s.stop01, name = name_of(s) }
    if pad and put(app, pad, path, false, cut) then
      done = done + 1
      Drum.along(function() plain(k.pads[s.pad], cut) end)
    end
  end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  Drum.end_block("TK Kit Maker: Slices on the pads")
  k.stale = true
  return done
end

-- Nothing of ours to render when the kit plays another instrument.
function M.can_resample(D) return D ~= nil and Lane.style(D.lane_tracks or Deck.lanes(D)) ~= "external" end

-- How many rounds the pattern takes before it has all been heard, and its bars.
function M.pattern_rounds(D)
  if D.mode ~= "step" then return 1 end
  local rounds = LaneOptions.sequence_export_repeat_count(D.seq)
  return rounds, rounds * D.steps // 16
end

-- Asked for now and done between two frames: rendering keeps REAPER busy, and
-- the window should say so first. `from` is a pad, or nil for the pattern.
function M.resample(app, D, from, to)
  M.keep(app)
  app.resampling = { D = D, from = from, to = to, frames = 0 }
  app.foot_note, app.foot_note_at = "Resampling...", now()
end

function M.resample_now(app)
  local job = app.resampling
  if not job then return end
  job.frames = job.frames + 1
  if job.frames < 3 then return end
  app.resampling = nil
  local k, D = state_of(app), job.D
  local target, source = k.pads[job.to], job.from and k.pads[job.from]
  local function say(text) app.foot_note, app.foot_note_at = text, now() end
  if D.parent ~= k.track or not target then return say("The kit changed") end
  M.disarm(app)
  app.sequencer.recording = nil
  Player.stop_playback(app.sequencer, D.parent)

  local o = { track = k.track, rows = k.rows, lanes = Deck.lanes(D) }
  if source then
    local seq = Patterns.new_sequence(64)
    seq.pattern[job.from][1] = 1
    seq.lane_settings[job.from].step_length[1] = 64
    o.seq, o.name = seq, source.name
    -- (as long as the sample itself, however low it is tuned, and some to ring out)
    local length = source.path and Duration.seconds(source.path) or 4
    o.seconds = math.min(60, length * 2 ^ (math.max(0, -PadBase.get(source.row.track, source.row.fx, "pitch")) / 12) + 4)
    if job.from == job.to then o.neutral = { source.row.track } end
  else
    o.loop, o.rounds = true, (M.pattern_rounds(D))
    o.seq = D.mode == "euclid" and Euclid.euclid_build_seq(D.data) or D.seq
    o.name = (D.mode == "step" and D.preset > 0 and Deck.preset_name(D, D.preset) or select(2, r.GetSetMediaTrackInfo_String(k.track, "P_NAME", "", false)))
      .. (D.mode == "step" and " " .. Deck.PAGE_NAMES[D.slot] or " Euclid")
  end

  -- (rendering puts everything back, so it is not part of what can be undone)
  r.PreventUIRefresh(1)
  local path, why = Resample.render(o)
  r.Undo_BeginBlock()
  local ok = path and put(app, target, path, false)
  target = k.pads[job.to]
  if ok then Drum.along(function() plain(target) end) end
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  Drum.end_block(source and "TK Kit Maker: Resample pad " .. job.from or "TK Kit Maker: Resample pattern to pad " .. job.to)
  k.stale = true
  M.select(app, job.to)
  say(ok and "On pad " .. job.to or why or "Not loaded")
end

function M.locked(app, slot) return state_of(app).locks[slot] == true end

local function write_locks(k)
  local list = {}
  for n = 1, M.PADS do if k.locks[n] then list[#list + 1] = n end end
  r.GetSetMediaTrackInfo_String(k.track, LOCK_KEY, #list > 0 and json.encode(list) or "", true)
end

function M.lock(app, slot, on)
  local k = state_of(app)
  k.locks[slot] = on or nil
  write_locks(k)
  History.note(k.track, "Kit Maker: lock pad")
end

-- ---------------------------------------------------------------------------
-- Pads that change places, and copies
-- ---------------------------------------------------------------------------

-- Asked for now and done as soon as no sample is on its way any more: until
-- then a pad is not yet what it is going to be. `copy`: what is on `from` goes
-- on `to` as well, else the two change places and their steps go along.
function M.move(app, from, to, copy)
  if from == to then return end
  M.keep(app)
  state_of(app).move = { track = state_of(app).track, from = from, to = to, copy = copy == true }
  M.move_now(app)
end

-- Whether there is anything on this pad to move or copy.
function M.can_move(app, slot)
  local pad = state_of(app).pads[slot]
  return pad ~= nil and exists(pad) and not pad.empty
end

-- Where a pad of a kit on one track comes out: `pair` 0 is the track of the kit,
-- "new" makes a track for it.
function M.output(app, slot, pair)
  local k = state_of(app)
  local pad = k.pads[slot]
  if not pad or not PadOutput.can(pad.row) then return end
  M.keep(app)
  r.Undo_BeginBlock()
  if pair == "new" then
    local taken = {}
    for _, other in ipairs(k.pads) do if PadOutput.can(other.row) then taken[PadOutput.of(other.row)] = true end end
    r.PreventUIRefresh(1)
    local track = PadOutput.new_track(pad.row, pad.empty and "Pad " .. slot or pad.name, taken)
    r.PreventUIRefresh(-1)
    if track then Rack.show_track(track) else app.foot_note, app.foot_note_at = "All fifteen outputs are in use", now() end
  else
    PadOutput.set(pad.row, pair)
  end
  Drum.end_block("TK Kit Maker: Output of pad " .. slot)
  k.stale = true
end

-- The track with the effects of a pad, and how many there are, leaving out what
-- makes the sound. No track, and true, when one can be made. In a kit of RS5k's
-- on one track a pad has no effects of its own.
function M.effects(pad)
  local row = pad and pad.row
  if not row or not valid(row.track) then return nil, false, 0 end
  local track = row.track
  if PadOutput.can(row) then
    local pair = PadOutput.of(row)
    track = PadOutput.tracks(row.track)[pair]
    if pair == 0 or not valid(track) then return nil, true, 0 end
  elseif row.container then
    return nil, false, 0
  end
  local count = 0
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    if fx ~= row.note_filter_fx and not RS5K.looks_like(track, fx) then count = count + 1 end
  end
  return track, false, count
end

-- Opens the effects of a pad in REAPER's own window.
function M.open_effects(app, slot)
  local pad = state_of(app).pads[slot]
  local track, can_make = M.effects(pad)
  if can_make then
    M.output(app, slot, "new")
    track = M.effects(pad)
  end
  if track then r.TrackFX_Show(track, 0, 1) end
end

function M.move_now(app)
  local k = state_of(app)
  local job = k.move
  if not job or Drum.loading() then return end
  k.move = nil
  if not valid(job.track) or job.track ~= k.track then return end
  k.stale = true
  refresh(app, k.track)
  local function say(text) app.foot_note, app.foot_note_at = text, now() end
  if not M.can_move(app, job.from) then return end

  r.Undo_BeginBlock()
  local a, b = k.pads[job.from], make(app, job.to)
  local why = not b and "Could not make pad " .. job.to or (job.copy and PadMove.why_no_copy or PadMove.why_not)(a, b)
  if why then
    r.Undo_EndBlock("TK Kit Maker: Add pad " .. job.to, b and -1 or 0)
    return say(why)
  end
  -- (making a pad can have moved the others)
  a = k.pads[job.from]
  local swapped = not b.empty
  local what = job.copy and "Copy pad " .. job.from .. " to " .. job.to
    or (swapped and "Swap pads " .. job.from .. " and " .. job.to or "Move pad " .. job.from .. " to " .. job.to)

  -- What still sounds would not hear that its note ends.
  Player.stop_notes(app.sequencer)
  M.release(app, job.from)
  local function done()
    if not job.copy then
      k.locks[job.from], k.locks[job.to] = k.locks[job.to], k.locks[job.from]
      write_locks(k)
      LaneSwap.swap(app.sequencer, k.track, job.from, job.to)
    end
    app.rs5k_manager.selected_slot = job.to
    r.SetOnlyTrackSelected((job.copy and b or a).row.track)
    k.stale = true
  end
  if job.copy then
    PadMove.copy(k.track, a, b, app.sequencer.playing == true, done)
  else
    PadMove.swap(k.track, a, b, done)
  end
  Drum.end_block("TK Kit Maker: " .. what)
  k.stale = true
  if job.copy then say("Pad " .. job.from .. " is on pad " .. job.to .. " too")
  elseif swapped then say("Pads " .. job.from .. " and " .. job.to .. " changed places, and their steps too")
  else say("Pad " .. job.from .. " is pad " .. job.to .. " now, steps and all") end
end

-- ---------------------------------------------------------------------------
-- New sounds
-- ---------------------------------------------------------------------------

-- Files that could take this pad's place: the same kind of drum from the chosen
-- collection. A pad whose name says nothing gets a neighbour from its own
-- folder, which is the best guess there is.
--
-- What was found for a kind is kept for as long as the collection is the same.
local function candidates(app, pad)
  local files = app.browser.files or {}
  local k = state_of(app)
  if k.pools_of ~= files then k.pools_of, k.pools = files, {} end
  local pools = k.pools
  local role = pad.role
  if role then
    if not pools[role] then
      local list = {}
      for _, f in ipairs(files) do
        if M.is(f, role) then list[#list + 1] = f end
      end
      pools[role] = list
    end
    return pools[role]
  end
  local folder = (pad.path or ""):gsub("\\", "/"):match("^(.*)/")
  local list = {}
  if folder then
    for _, f in ipairs(files) do
      if f:gsub("\\", "/"):match("^(.*)/") == folder then list[#list + 1] = f end
    end
  end
  return list
end

-- Returns how many pads changed, and how many had nothing to change to.
function M.roll(app, only_slot)
  M.keep(app)
  local k = state_of(app)
  local changed, dry = 0, 0
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  for slot = 1, M.PADS do
    local pad = k.pads[slot]
    local wanted = only_slot and slot == only_slot or (not only_slot and not k.locks[slot])
    if wanted and pad and pad.row and pad.path then
      local list = candidates(app, pad)
      local pick
      for _ = 1, 12 do
        pick = Picker.pick({ files = list })
        if pick ~= pad.path then break end
      end
      if pick and pick ~= pad.path and put(app, pad, pick) then changed = changed + 1 else dry = dry + 1 end
    end
  end
  r.PreventUIRefresh(-1)
  Drum.end_block(only_slot and "TK Kit Maker: New sound on pad " .. only_slot
    or "TK Kit Maker: New sounds")
  k.stale = true
  return changed, dry
end

return M
