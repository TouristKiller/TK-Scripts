-- Moving an RS5k kit over to the drum engine.
--
-- In two parts. plan() only looks: it says which pads can go, which stay as they
-- are and why, and works out beforehand what every note needs. run() does it, as
-- one thing to undo.
--
-- The rule for what goes is that it must sound the same. A pad that uses
-- something the engine does not have -- a loop, layers, a velocity split --
-- keeps its RS5k, and the kit plays on with both: the engine passes every note
-- along to the tracks that have a sampler of their own.

local r = reaper
local Drum = require("core.drum")
local Lane = require("core.lane")
local Pads = require("core.padnames")
local PadBase = require("core.seq.pad_base")
local Rack = require("core.rack")
local RS5K = require("core.rs5k")
local SeqBus = require("core.seq_bus")
local Tracks = require("core.seq.tracks")

local M = {}

local E = Drum.E

-- ---------------------------------------------------------------------------
-- Reading one RS5k
-- ---------------------------------------------------------------------------

local function db(gain) return gain <= 0.001 and -60 or 20 * math.log(gain, 10) end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- RS5k's parameters by name: which of the pad's own it is, and what its value
-- means. `at` gets the value as it is in an envelope too.
local READ = {
  ["volume"] = { "volume", function(v) return db(v) end },
  ["pan"] = { "pan", function(v) return v * 200 - 100 end },
  ["pitch adjust"] = { "pitch", function(v) return (v - 0.5) * 160 end },
  ["attack"] = { "attack", function(v) return v * 2000 end },
  ["release"] = { "release", function(v) return v * 2000 end },
  ["gain for minimum velocity"] = { "soft", function(v) return db(v) end },
  ["sample start offset"] = { "start", function(v) return v end },
  ["sample end offset"] = { "stop", function(v) return v end },
  ["decay"] = { "decay", function(v) return 10 + v * 14990 end },
  ["sustain"] = { "sustain", function(v) return db(v) end },
  ["obey note-offs"] = { "gate", function(v) return v > 0.5 end },
  ["note range start"] = { "low", function(v) return math.floor(v * 127 + 0.5) end },
  ["note range end"] = { "high", function(v) return math.floor(v * 127 + 0.5) end },
}

-- What must be at rest, and what to say when it is not.
local REST = {
  { "loop (", function(v) return v < 0.5 end, "it loops" },
  { "midi channel", function(v) return v < 0.001 end, "it listens to one MIDI channel" },
  { "minimum velocity", function(v) return v < 0.009 end, "it only plays at some velocities" },
  { "maximum velocity", function(v) return v > 0.99 end, "it only plays at some velocities" },
  { "probability", function(v) return v > 0.99 end, "it does not always play" },
  { "use note-off release", function(v) return v < 0.5 end, "it has a second release" },
  { "portamento", function(v) return v < 0.001 end, "it glides" },
  { "wet", function(v) return v > 0.99 end, "its sampler is mixed with something else" },
  { "bypass", function(v) return v < 0.5 end, "its sampler is switched off" },
  { "delta", function(v) return v < 0.5 end, "its sampler is mixed with something else" },
}

local STEP_KINDS = { pitch = true, pan = true, volume = true, attack = true, release = true }

local function config(track, fx, key)
  local ok, v = r.TrackFX_GetNamedConfigParm(track, fx, key)
  return ok and v or ""
end

local function live(env)
  if not env then return false end
  if r.CountEnvelopePoints(env) < 1 and (not r.CountAutomationItems or r.CountAutomationItems(env) < 1) then return false end
  local ok, on = r.GetSetEnvelopeInfo_String(env, "ACTIVE", "", false)
  return not ok or on ~= "0"
end

-- Returns the pad as { file, pad, volume, ..., env = { kind = envelope } }, or
-- nil and the reason it has to stay.
local function read_pad(track, fx)
  local p = { env = {} }
  for i = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
    local _, name = r.TrackFX_GetParamName(track, fx, i, "")
    name = tostring(name or ""):lower()
    local value = tonumber((r.TrackFX_GetParam(track, fx, i))) or 0
    local known = READ[name]
    local env = r.GetFXEnvelope(track, fx, i, false)
    local moves = live(env)
    if known then
      p[known[1]] = known[2](value)
      if moves then
        if not STEP_KINDS[known[1]] then return nil, "its " .. name .. " is automated" end
        -- The knob stands wherever the envelope has put it, so ask elsewhere.
        p.env[known[1]] = { env = env, value = known[2] }
        p[known[1]] = PadBase.get(track, fx, known[1])
      end
    else
      for _, rest in ipairs(REST) do
        if name:sub(1, #rest[1]) == rest[1] then
          if moves then return nil, "its " .. name .. " is automated" end
          if not rest[2](value) then return nil, rest[3] end
        end
      end
    end
  end
  for _, need in ipairs({ "volume", "pan", "pitch", "attack", "release", "start", "stop", "low", "high", "gate" }) do
    if p[need] == nil then return nil, "this RS5k has no " .. need .. " to read" end
  end
  if config(track, fx, "FILE1") ~= "" then return nil, "it has more than one sample" end
  local mode = tonumber(config(track, fx, "MODE"))
  p.file = RS5K.file(track, fx)
  if p.file and mode and mode ~= 1 then return nil, "its pitch follows the note" end
  if p.low ~= p.high then return nil, "it plays on more than one note" end
  p.pad = p.low - Drum.FIRST_NOTE + 1
  if p.pad < 1 or p.pad > Drum.PADS then return nil, "its note is outside the sixteen pads" end
  if math.abs(p.pitch) > 48 then return nil, "it is pitched more than four octaves" end
  if (p.sustain or 0) > 0.05 then return nil, "its sustain is above 0 dB" end
  if p.stop <= p.start then return nil, "it plays nothing" end
  -- 0 dB is how RS5k starts out. Pressing Play here has always set it to
  -- silent-at-the-softest, so that is what it means.
  if not p.soft or math.abs(p.soft) < 0.05 then p.soft = -60 end
  return p
end

-- ---------------------------------------------------------------------------
-- Notes
-- ---------------------------------------------------------------------------

local function plays(item)
  local track = r.GetMediaItemTrack and r.GetMediaItemTrack(item)
  if track and r.GetMediaTrackInfo_Value(track, "I_FREEMODE") == 2
      and r.GetMediaItemInfo_Value(item, "C_LANEPLAYS") == 0 then return false end
  return true
end

-- Every note of an item as it is heard, loops written out: { from, to, pitch,
-- vel, index, round }.
local function notes_of(item)
  local take = r.GetActiveTake(item)
  if not take or not r.TakeIsMIDI(take) then return nil end
  local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local stop = pos + r.GetMediaItemInfo_Value(item, "D_LENGTH")
  local rate = r.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
  local length, in_beats = r.GetMediaSourceLength(r.GetMediaItemTake_Source(take))
  local out, round_ppq, rounds = {}, 0, 1
  if r.GetMediaItemInfo_Value(item, "B_LOOPSRC") == 1 and in_beats and length > 0 then
    local q0 = r.MIDI_GetProjQNFromPPQPos(take, 0)
    local per_beat = r.MIDI_GetPPQPosFromProjQN(take, q0 + 1) - r.MIDI_GetPPQPosFromProjQN(take, q0)
    round_ppq = length * per_beat / (rate > 0 and rate or 1)
    rounds = math.max(1, math.ceil(r.MIDI_GetPPQPosFromProjTime(take, stop) / round_ppq - 1e-6))
  end
  local _, count = r.MIDI_CountEvts(take)
  for round = 1, math.min(rounds, 4096) do
    for i = 0, count - 1 do
      local ok, _, muted, s, e, _, pitch, vel = r.MIDI_GetNote(take, i)
      if ok and not muted then
        local add = (round - 1) * round_ppq
        local from = r.MIDI_GetProjTimeFromPPQPos(take, s + add)
        if from > pos - 1e-6 and from < stop - 1e-6 then
          out[#out + 1] = {
            from = from, to = math.min(stop, r.MIDI_GetProjTimeFromPPQPos(take, e + add)),
            pitch = pitch, vel = vel, round = round, ppq = s,
          }
        end
      end
    end
  end
  return out, take
end

-- What a note has to bring along, because an envelope on the sampler said so at
-- that moment. Nil and a reason when controllers cannot say it.
local ROUND = { pitch = 0.02, pan = 0.9, volume = 0.3, attack = 8, release = 8 }
local function values_at(p, time)
  local out
  for kind, e in pairs(p.env) do
    local _, raw = r.Envelope_Evaluate(e.env, time, 48000, 1)
    local want = e.value(raw)
    local own = p[kind]
    local absolute = kind == "attack" or kind == "release"
    local v = absolute and want or want - own
    if math.abs(want - own) > 1e-3 then
      local cc, value = E.step_cc(kind, v)
      if not absolute then
        local span = kind == "volume" and 31.5 or (kind == "pan" and 100 or 63)
        local back = kind == "pitch" and value - 64 or (kind == "pan" and (value - 64) / 0.63 or (value - 64) / 2)
        if math.abs(v) > span + ROUND[kind] or math.abs(back - v) > ROUND[kind] then
          return nil, "its " .. kind .. " automation is finer than a step can hold"
        end
      end
      out = out or {}
      out[cc] = value
    end
  end
  return out or {}
end

local function has_env(p) return next(p.env) ~= nil end

-- ---------------------------------------------------------------------------
-- Looking
-- ---------------------------------------------------------------------------

local function name_of(track)
  local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  return name ~= "" and name or "Track " .. math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
end

local function count_rs5k(track)
  local n, first, sound_before = 0, -1, false
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    if RS5K.looks_like(track, fx) then
      n = n + 1
      if first < 0 then first = fx end
    elseif first < 0 and SeqBus.find_engine_fx(track) ~= fx then
      local _, name = r.TrackFX_GetFXName(track, fx, "")
      -- The filter this program puts in front itself only picks the pad's note.
      if not tostring(name):lower():find("midi.?note.?filter") then sound_before = true end
    end
  end
  return n, first, sound_before
end

local function other_instrument(track)
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    local _, name = r.TrackFX_GetFXName(track, fx, "")
    if not RS5K.looks_like(track, fx) and tostring(name):match("^%w+i: ") then return true end
  end
  return false
end

local function read_notes(plan, track, only)
  for i = 0, r.CountTrackMediaItems(track) - 1 do
    local item = r.GetTrackMediaItem(track, i)
    local notes = plays(item) and notes_of(item)
    if notes then
      local mine = {}
      for _, n in ipairs(notes) do
        local p = plan.by_pad[n.pitch - Drum.FIRST_NOTE + 1]
        if p and (not only or p == only) then
          local cc, why = {}, nil
          if has_env(p) then cc, why = values_at(p, n.from) end
          if not cc then return why end
          n.cc, n.pad = cc, p.pad
          mine[#mine + 1] = n
        end
      end
      if #mine > 0 then plan.items[#plan.items + 1] = { item = item, notes = mine, track = track, pad = only } end
    end
  end
end

local function common_gain(list)
  local count, best = {}, nil
  for _, p in ipairs(list) do
    local key = math.floor(p.soft * 10 + 0.5) / 10
    count[key] = (count[key] or 0) + 1
    if not best or count[key] > count[best] then best = key end
  end
  return best or -60
end

-- Whether this kit is one to convert at all: it has RS5k pads.
function M.can(track)
  if not Rack.use_engine or not track then return false end
  local version = tonumber(((r.GetAppVersion and r.GetAppVersion()) or ""):match("^%d+")) or 0
  if version < 7 then return false end
  local desc = Rack.of(track)
  if not desc then return false end
  if desc.style == "container" then return not Drum.is_engine(desc.track, desc.container) end
  local found = false
  for _, t in ipairs(Tracks.collect_lane_tracks(track)) do
    local n = count_rs5k(t)
    if n > 0 then found = true end
  end
  return found
end

--   { style, track, move = { pad... }, stay = { { name, why } }, items = {...} }
-- `refuse` says why the kit as a whole cannot go.
function M.plan(track)
  local desc = Rack.of(track)
  local plan = { track = track, move = {}, stay = {}, items = {}, by_pad = {}, style = desc and desc.style }
  if not desc then plan.refuse = "This is not a kit." return plan end

  if desc.style == "container" then
    local lanes = Tracks.collect_lane_tracks(track)
    local names = Rack.pad_names(track, desc.container)
    if #lanes > Drum.PADS then plan.refuse = "It has more than sixteen pads." end
    for i = 1, Lane.container_count(track, desc.container) do
      local fx = Lane.container_child_address(track, desc.container, i)
      if not RS5K.looks_like(track, fx) then
        plan.refuse = "There are other effects between the pads, inside the container."
        return plan
      end
    end
    for i = 1, #lanes do
      local fx = Lane.fx(lanes, i)
      local p, why = read_pad(track, fx)
      local label = names[i] and names[i] ~= "" and names[i] or "Pad " .. i
      if p and plan.by_pad[p.pad] then p, why = nil, "another pad has the same note" end
      if p then
        -- A pad without a name of its own shows that of its sample.
        p.auto = p.file and p.file:gsub("\\", "/"):match("([^/]+)$"):gsub("%.%w+$", "") or ""
        p.name = names[i] and names[i] ~= "" and names[i] or (p.auto ~= "" and p.auto or label)
        plan.move[#plan.move + 1] = p
        plan.by_pad[p.pad] = p
      else
        plan.stay[#plan.stay + 1] = { name = label, why = why }
      end
    end
    plan.container = desc.guid
    plan.soft = common_gain(plan.move)
    for _, p in ipairs(plan.move) do
      if math.abs(p.soft - plan.soft) > 0.5 then
        plan.stay[#plan.stay + 1] = { name = p.name, why = "soft notes have a loudness of their own" }
      end
    end
    local why = #plan.stay == 0 and read_notes(plan, track)
    if why then plan.stay[#plan.stay + 1] = { name = "A pad", why = why } end
    -- All pads are in one container, so they go together or not at all.
    if #plan.stay > 0 and not plan.refuse then
      plan.refuse = "All pads of a one-track kit have to go together, and these cannot:"
    end
    return plan
  end

  local taken = {}
  for _, t in ipairs(Tracks.collect_lane_tracks(track)) do
    local n, fx, before = count_rs5k(t)
    if n > 0 then
      local p, why
      if n > 1 then why = "it has more than one sampler"
      elseif other_instrument(t) then why = "there is another instrument on its track"
      elseif before then why = "there is an effect in front of its sampler"
      else
        p, why = read_pad(t, fx)
        if p and taken[p.pad] then p, why = nil, "another pad has the same note" end
      end
      if p then
        p.track, p.fx, p.name = t, fx, name_of(t)
        taken[p.pad] = true
        plan.move[#plan.move + 1] = p
      else
        plan.stay[#plan.stay + 1] = { name = name_of(t), why = why }
      end
    end
  end
  plan.soft = common_gain(plan.move)
  local going = {}
  for _, p in ipairs(plan.move) do
    local why = math.abs(p.soft - plan.soft) > 0.5 and "soft notes have a loudness of their own" or nil
    if not why then
      plan.by_pad = { [p.pad] = p }
      local before = #plan.items
      why = read_notes(plan, p.track, p)
      if why then while #plan.items > before do table.remove(plan.items) end end
    end
    if why then plan.stay[#plan.stay + 1] = { name = p.name, why = why } else going[#going + 1] = p end
  end
  plan.move, plan.by_pad = going, {}
  for _, p in ipairs(going) do plan.by_pad[p.pad] = p end
  local bus = SeqBus.find_bus(track)
  if bus then
    local why = read_notes(plan, bus)
    if why then plan.refuse = "The kit's own MIDI track has notes for a pad that cannot take its automation along." end
  end
  if #going == 0 then plan.refuse = plan.refuse or "None of its pads can play through the drum engine:" end
  return plan
end

-- ---------------------------------------------------------------------------
-- Doing
-- ---------------------------------------------------------------------------

local function put_notes(item, notes)
  local take = r.GetActiveTake(item)
  local at = r.MIDI_GetPPQPosFromProjTime
  for _, n in ipairs(notes) do
    local s = math.floor(at(take, n.from) + 0.5)
    for cc, value in pairs(n.cc) do r.MIDI_InsertCC(take, false, false, s, 0xB0, n.pad - 1, cc, value) end
    r.MIDI_InsertNote(take, false, false, s, math.max(s + 1, math.floor(at(take, n.to) + 0.5)), 0, n.pitch, n.vel, true)
  end
  r.MIDI_Sort(take)
end

-- The notes of sixteen tracks on one: what stood at the same place becomes one
-- item, loops written out.
local function move_items(plan, bus)
  local spots, order = {}, {}
  for _, it in ipairs(plan.items) do
    if it.pad then
      local pos = r.GetMediaItemInfo_Value(it.item, "D_POSITION")
      local len = r.GetMediaItemInfo_Value(it.item, "D_LENGTH")
      local mute = r.GetMediaItemInfo_Value(it.item, "B_MUTE")
      local key = string.format("%.5f %.5f %d", pos, len, mute)
      local spot = spots[key]
      if not spot then
        spot = { pos = pos, len = len, mute = mute, notes = {}, items = {} }
        spots[key] = spot
        order[#order + 1] = spot
      end
      for _, n in ipairs(it.notes) do spot.notes[#spot.notes + 1] = n end
      spot.items[#spot.items + 1] = it
    end
  end
  for _, spot in ipairs(order) do
    local item = r.CreateNewMIDIItemInProj(bus, spot.pos, spot.pos + spot.len, false)
    if not item then return false end
    put_notes(item, spot.notes)
    r.SetMediaItemInfo_Value(item, "B_MUTE", spot.mute)
    for _, it in ipairs(spot.items) do r.DeleteTrackMediaItem(it.track, it.item) end
  end
  return true
end

-- Items that are already where the engine is only get their values. Copies that
-- share their notes are one, and a loop is written once.
local function add_values(plan)
  local seen = {}
  for _, it in ipairs(plan.items) do
    if not it.pad then
      local take = r.GetActiveTake(it.item)
      local _, chunk = r.GetItemStateChunk(it.item, "", false)
      local pool = chunk:match("POOLEDEVTS (%b{})") or tostring(it.item)
      if not seen[pool] then
        seen[pool] = true
        local any = false
        for _, n in ipairs(it.notes) do
          if n.round == 1 then
            for cc, value in pairs(n.cc) do
              r.MIDI_InsertCC(take, false, false, n.ppq, 0xB0, n.pad - 1, cc, value)
              any = true
            end
          end
        end
        if any then r.MIDI_Sort(take) end
      end
    end
  end
end

-- A track that plays the kit with MIDI from outside played each pad by itself.
-- Now it plays the bus, which passes everything on.
local function move_receives(plan, bus, tracks)
  local done = {}
  for _, t in ipairs(tracks) do
    for i = r.GetTrackNumSends(t, -1) - 1, 0, -1 do
      local source = r.GetTrackSendInfo_Value(t, -1, i, "P_SRCTRACK")
      local flags = math.floor(r.GetTrackSendInfo_Value(t, -1, i, "I_MIDIFLAGS") + 0.5)
      local sound = math.floor(r.GetTrackSendInfo_Value(t, -1, i, "I_SRCCHAN") + 0.5)
      if source ~= bus and sound == -1 and flags & 31 ~= 31 then
        if done[source] == nil then
          local send = r.CreateTrackSend(source, bus)
          done[source] = send ~= nil and send >= 0
          if done[source] then
            r.SetTrackSendInfo_Value(source, 0, send, "I_SRCCHAN", -1)
            r.SetTrackSendInfo_Value(source, 0, send, "I_MIDIFLAGS", flags)
          end
        end
        if done[source] then r.RemoveTrackSend(t, -1, i) end
      end
    end
  end
end

local function move_arm(tracks, bus)
  for _, t in ipairs(tracks) do
    local input = r.GetMediaTrackInfo_Value(t, "I_RECINPUT")
    if r.GetMediaTrackInfo_Value(t, "I_RECARM") == 1 and input >= 4096 then
      if r.GetMediaTrackInfo_Value(bus, "I_RECARM") == 0 then
        r.SetMediaTrackInfo_Value(bus, "I_RECINPUT", input)
        r.SetMediaTrackInfo_Value(bus, "I_RECARM", 1)
        r.SetMediaTrackInfo_Value(bus, "I_RECMON", r.GetMediaTrackInfo_Value(t, "I_RECMON"))
      end
      r.SetMediaTrackInfo_Value(t, "I_RECARM", 0)
    end
  end
end

-- `own_outputs`: every pad on a pair of channels of its own.
local function set_up(plan, host, own_outputs)
  local function set(pad, name, value)
    r.TrackFX_SetParam(host, Drum.engine_fx(host), E.param(pad, name), value)
  end
  local paths = {}
  for _, p in ipairs(plan.move) do
    paths[p.pad] = p.file
    set(p.pad, "Volume", clamp(p.volume, -60, 12))
    set(p.pad, "Pan", clamp(p.pan, -100, 100))
    set(p.pad, "Pitch", p.pitch)
    set(p.pad, "End", p.stop)
    set(p.pad, "Start", p.start)
    set(p.pad, "Attack", p.attack)
    set(p.pad, "Release", p.release)
    if p.decay then set(p.pad, "Decay", p.decay) end
    if p.sustain then set(p.pad, "Sustain", math.min(0, p.sustain)) end
    set(p.pad, "Play", p.gate and 1 or 0)
  end
  if own_outputs then for pad = 1, Drum.PADS do set(pad, "Output", pad - 1) end end
  set(0, "Gain At Lowest Velocity", plan.soft)
  return Drum.fill(host, paths)
end

local function run_tracks(plan)
  local parent = plan.track
  local children = Tracks.collect_lane_tracks(parent)
  local bus = SeqBus.find_bus(parent) or SeqBus.create_bus(parent)
  if not bus then return false, "could not make the kit's MIDI track" end
  if SeqBus.find_engine_fx(bus) < 0 then SeqBus.add_fx_at(bus, SeqBus.engine_id_for(parent), 0) end
  local fx, why = Drum.add(bus, r.TrackFX_GetCount(bus))
  if fx < 0 then return false, why end
  if name_of(bus) == "TK Seq Engine" then r.GetSetMediaTrackInfo_String(bus, "P_NAME", "Drum engine", true) end
  -- These did nothing while it only carried notes.
  r.SetMediaTrackInfo_Value(bus, "D_VOL", 1)
  r.SetMediaTrackInfo_Value(bus, "D_PAN", 0)
  for _, p in ipairs(plan.move) do
    r.TrackFX_Delete(p.track, p.fx)
    Drum.mark(p.track, p.pad)
    r.GetSetMediaTrackInfo_String(p.track, PadBase.KEY, "", true)
  end
  PadBase.forget()
  if not set_up(plan, bus, true) then return false, "could not put the samples on the pads" end
  local all = {}
  for i, t in ipairs(children) do all[i] = t end
  SeqBus.ensure_bus_sends(bus, all)
  move_receives(plan, bus, all)
  move_arm(all, bus)
  add_values(plan)
  if not move_items(plan, bus) then return false, "could not move the notes" end
  return true
end

local function run_container(plan)
  local track = plan.track
  local at = Lane.fx_index_by_guid(track, plan.container)
  if at < 0 then return false, "the container is gone" end
  if SeqBus.find_engine_fx(track) < 0 then
    SeqBus.add_fx_at(track, SeqBus.engine_id_for(track), 0)
    at = Lane.fx_index_by_guid(track, plan.container)
  end
  local fx, why = Drum.add(track, at)
  if fx < 0 then return false, why end
  r.TrackFX_Delete(track, Lane.fx_index_by_guid(track, plan.container))
  r.GetSetMediaTrackInfo_String(track, PadBase.KEY, "", true)
  PadBase.forget()
  if not set_up(plan, track, false) then return false, "could not put the samples on the pads" end
  fx = Drum.engine_fx(track)
  Rack.mark_container(track, fx)
  Rack.set_pad_order(track, Rack.pad_guids(track, fx))
  local names = {}
  for pad = 1, Drum.PADS do
    local p = plan.by_pad[pad]
    names["pad" .. pad] = { name = p and p.name or string.format("Pad %02d", pad), auto = p and p.auto or "" }
  end
  Pads.save(track, names)
  add_values(plan)
  return true
end

-- Carries out a plan. When something goes wrong halfway everything is put back.
function M.run(plan)
  if plan.refuse then return false, plan.refuse end
  SeqBus.ensure_installed()
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local fine, ok, why = pcall(plan.style == "container" and run_container or run_tracks, plan)
  if not fine then ok, why = false, ok end
  if ok and Rack.hidden then Rack.show_tracks(plan.track) end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  r.UpdateArrange()
  r.Undo_EndBlock("TK Kit Maker: Convert kit to the drum engine", -1)
  if not ok then r.Undo_DoUndo2(0) end
  return ok, why
end

return M
