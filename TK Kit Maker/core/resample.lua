-- What a kit plays, as a sample of its own.
--
-- REAPER does the work: the pattern is put behind the end of the project as MIDI,
-- that piece is rendered with only the kit in it, and everything is put back.
-- So it sounds exactly as the pattern does when it is written to the project.
--
-- Left out is what the result will go through again when it is played from a pad
-- of the same kit: the fader and the effects of the kit's own track, or one would
-- hear those twice.

local r = reaper
local Stitcher = require("core.stitcher")
local Drum = require("core.drum")
local RS5K = require("core.rs5k")
local Rack = require("core.rack")
local PadOutput = require("core.pad_output")
local Export = require("core.seq.export")
local Engine = require("core.seq.engine")

local M = {}

local RENDER_NOW = 42230 -- with the settings as they are, and close the window
-- 32-bit floating point: a full kit may go over 0 dB without being cut off
local FLOAT_WAV = "ZXZhdyAAAA=="

local NEUTRAL = { D_VOL = 1, D_PAN = 0, D_WIDTH = 1, D_DUALPANL = -1, D_DUALPANR = 1, D_PANLAW = 1, B_MUTE = 0, B_PHASE = 0, I_FXEN = 1 }
local ENVELOPES = { "<VOLENV", "<PANENV", "<WIDTHENV", "<VOLENV2", "<PANENV2", "<WIDTHENV2", "<VOLENV3", "<MUTEENV" }

local STRINGS = { "RENDER_FILE", "RENDER_PATTERN", "RENDER_FORMAT", "RENDER_FORMAT2" }
local NUMBERS = { "RENDER_SETTINGS", "RENDER_BOUNDSFLAG", "RENDER_CHANNELS", "RENDER_SRATE", "RENDER_STARTPOS", "RENDER_ENDPOS",
  "RENDER_TAILFLAG", "RENDER_TAILMS", "RENDER_ADDTOPROJ", "RENDER_DITHER", "RENDER_NORMALIZE" }

local function valid(track) return track ~= nil and r.ValidatePtr2(0, track, "MediaTrack*") == true end

-- ---------------------------------------------------------------------------
-- A name that is free, next to the project's other files
-- ---------------------------------------------------------------------------

local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close() end
  return f ~= nil
end

function M.folder()
  local sep = package.config:sub(1, 1)
  local dir = r.GetProjectPath() .. sep .. "TK Kit Maker"
  r.RecursiveCreateDirectory(dir, 0)
  return dir .. sep
end

-- `$` starts a wildcard in the name of a render, and some characters are not
-- allowed in a file's.
local function clean(name)
  name = tostring(name):gsub('[%c<>:"/\\|?*$]', " "):gsub("%s+", " "):gsub("^[%s.]+", ""):gsub("[%s.]+$", "")
  return name ~= "" and name:sub(1, 60) or "Kit"
end

local function free_name(dir, name)
  name = clean(name)
  local n = 1
  while true do
    local try = string.format("%s %02d", name, n)
    if not exists(dir .. try .. ".wav") and not exists(dir .. try .. " raw.wav") then return try end
    n = n + 1
  end
end

-- ---------------------------------------------------------------------------
-- Things that are changed and put back. Every change adds its own way back, and
-- they are walked in reverse, also when something went wrong halfway.
-- ---------------------------------------------------------------------------

local function ledger()
  local L = { steps = {} }
  function L.add(fn) L.steps[#L.steps + 1] = fn end
  function L.back()
    for i = #L.steps, 1, -1 do pcall(L.steps[i]) end
    L.steps = {}
  end
  return L
end

local function set_value(L, track, key, value)
  local was = r.GetMediaTrackInfo_Value(track, key)
  if was == value then return end
  r.SetMediaTrackInfo_Value(track, key, value)
  L.add(function() if valid(track) then r.SetMediaTrackInfo_Value(track, key, was) end end)
end

-- Faders that were automated hold their last value from the end of the project
-- on, and a song tends to end in a fade.
local function rest_envelopes(L, track)
  if not r.GetSetEnvelopeInfo_String then return end
  for _, chunk in ipairs(ENVELOPES) do
    local env = r.GetTrackEnvelopeByChunkName(track, chunk)
    local ok, active = false, nil
    if env then ok, active = r.GetSetEnvelopeInfo_String(env, "ACTIVE", "", false) end
    if ok and active == "1" then
      r.GetSetEnvelopeInfo_String(env, "ACTIVE", "0", true)
      L.add(function() if valid(track) then r.GetSetEnvelopeInfo_String(env, "ACTIVE", "1", true) end end)
    end
  end
end

-- The last thing on a track that makes sound, or plays what does. What comes
-- before it works on notes; what comes after it, on audio.
local function last_source(track)
  local last = -1
  local container = Rack.container_fx(track)
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    if fx == container or Drum.is_engine(track, fx) or RS5K.looks_like(track, fx) then last = fx end
  end
  return last
end

local function neutral(L, track)
  for key, value in pairs(NEUTRAL) do set_value(L, track, key, value) end
  for fx = last_source(track) + 1, r.TrackFX_GetCount(track) - 1 do
    if r.TrackFX_GetEnabled(track, fx) and not Drum.is_engine(track, fx) then
      local guid = r.TrackFX_GetFXGUID(track, fx)
      local ok, name = r.TrackFX_GetFXName(track, fx, "")
      if not (ok and name:lower():find("tk kit maker sequencer", 1, true)) then
        r.TrackFX_SetEnabled(track, fx, false)
        L.add(function() if valid(track) and r.TrackFX_GetFXGUID(track, fx) == guid then r.TrackFX_SetEnabled(track, fx, true) end end)
      end
    end
  end
end

-- The steps' own pitch, pan and so on reach an RS5k as envelopes. One that was
-- not there before would hold its knob from now on, and there is no call to take
-- an envelope away again, so such a track gets back all of what it was. This has
-- to come last: the items on it are other ones afterwards.
local function guard_samplers(L, tracks)
  for _, track in ipairs(tracks) do
    local sampler = false
    for fx = 0, r.TrackFX_GetCount(track) - 1 do
      sampler = sampler or fx == Rack.container_fx(track) or RS5K.looks_like(track, fx)
    end
    local ok, before
    if sampler then ok, before = r.GetTrackStateChunk(track, "", false) end
    if ok then
      L.add(function()
        if not valid(track) then return end
        local got, after = r.GetTrackStateChunk(track, "", false)
        if got and after ~= before then r.SetTrackStateChunk(track, before, false) end
      end)
    end
  end
end

local function kit_tracks(kit_track, rows, bus)
  local list, seen = {}, {}
  local function gather(track)
    if valid(track) and not seen[track] then seen[track] = true list[#list + 1] = track end
  end
  gather(kit_track)
  gather(bus)
  for _, row in ipairs(rows) do gather(row.track) end
  return list
end

-- ---------------------------------------------------------------------------

-- o.track, o.rows, o.lanes: the kit. o.seq: the sequence to play. o.rounds: how
-- many times it takes before everything in it was heard. o.loop: for something
-- that goes round; it is played twice and the second time kept, so what rings on
-- over the end is at the beginning. Without it one hit, until it is silent.
-- o.neutral: more tracks whose fader and effects should be left out. o.name.
-- Returns the file, or nil and why not.
function M.render(o)
  local L = ledger()
  local dir = M.folder()
  local name = free_name(dir, o.name)
  local raw, final = dir .. name .. " raw.wav", dir .. name .. ".wav"

  local function work()
    Engine.engine_deactivate()
    if r.GetPlayState() ~= 0 then r.OnStopButton() end

    local bus = Drum.folder_bus(o.track)
    local tracks = kit_tracks(o.track, o.rows, bus)

    local cursor = r.GetCursorPosition()
    L.add(function() r.SetEditCurPos(cursor, false, false) end)
    local start = math.ceil(r.GetProjectLength(0)) + 4

    -- At the tempo the beat plays at now, which need not be the one the project
    -- ends with.
    local tempo = r.Master_GetTempo()
    if r.TimeMap_GetDividedBpmAtTime and math.abs(r.TimeMap_GetDividedBpmAtTime(start) - tempo) > 0.0005 then
      r.SetTempoTimeSigMarker(0, -1, start, -1, -1, tempo, 0, 0, false)
      L.add(function()
        local i = r.FindTempoTimeSigMarker(0, start + 0.001)
        local ok, at = r.GetTempoTimeSigMarker(0, i)
        if ok and math.abs(at - start) < 0.0005 then r.DeleteTempoTimeSigMarker(0, i) end
      end)
    end

    guard_samplers(L, tracks)
    local there = {}
    for _, track in ipairs(tracks) do
      for i = 0, r.CountTrackMediaItems(track) - 1 do there[r.GetTrackMediaItem(track, i)] = true end
    end
    L.add(function()
      for _, track in ipairs(tracks) do
        for i = valid(track) and r.CountTrackMediaItems(track) - 1 or -1, 0, -1 do
          local item = r.GetTrackMediaItem(track, i)
          if not there[item] then r.DeleteTrackMediaItem(track, item) end
        end
      end
    end)

    r.SetEditCurPos(start, false, false)
    local rounds = o.loop and o.rounds or 1
    local ok, notes = Export.export_sequence_to_midi(o.track, o.seq, {
      section_repeat_count = o.loop and rounds * 2 or 1, lane_tracks = o.lanes,
    })
    if not ok or notes == 0 then return nil, "There is nothing to play" end
    local function after(steps) return r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, start) + steps / 4) end
    local stop = o.loop and start + 2 * (after(o.seq.steps * rounds) - start) or start + (o.seconds or 10)

    for i = 0, r.CountTracks(0) - 1 do set_value(L, r.GetTrack(0, i), "I_SOLO", 0) end
    for _, track in ipairs(tracks) do rest_envelopes(L, track) end
    neutral(L, o.track)
    -- Only the kit's own track is rendered, so pads that go to another one come
    -- out here for as long as it takes.
    for _, row in ipairs(o.rows) do
      local pair = PadOutput.can(row) and PadOutput.of(row) or 0
      if pair > 0 then
        Drum.set(row.track, row.fx, "Output", 0)
        L.add(function() if valid(row.track) then Drum.set(row.track, row.fx, "Output", pair) end end)
      end
    end
    for _, track in ipairs(o.neutral or {}) do if valid(track) and track ~= o.track then neutral(L, track) end end

    local selected = {}
    for i = 0, r.CountSelectedTracks(0) - 1 do selected[#selected + 1] = r.GetSelectedTrack(0, i) end
    r.SetOnlyTrackSelected(o.track)
    L.add(function()
      for i = 0, r.CountTracks(0) - 1 do r.SetTrackSelected(r.GetTrack(0, i), false) end
      for _, track in ipairs(selected) do if valid(track) then r.SetTrackSelected(track, true) end end
    end)

    local strings, numbers = {}, {}
    for _, key in ipairs(STRINGS) do
      local got, text = r.GetSetProjectInfo_String(0, key, "", false)
      strings[key] = got and text or ""
    end
    for _, key in ipairs(NUMBERS) do numbers[key] = r.GetSetProjectInfo(0, key, 0, false) end
    L.add(function()
      for _, key in ipairs(STRINGS) do r.GetSetProjectInfo_String(0, key, strings[key], true) end
      for _, key in ipairs(NUMBERS) do r.GetSetProjectInfo(0, key, numbers[key], true) end
    end)
    local rate = r.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) > 0 and r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false) or 0
    if rate <= 0 then
      local got, text = r.GetAudioDeviceInfo("SRATE", "")
      rate = got and tonumber(text) or 48000
    end
    for key, text in pairs({ RENDER_FILE = dir:sub(1, -2), RENDER_PATTERN = name .. " raw", RENDER_FORMAT = FLOAT_WAV, RENDER_FORMAT2 = "" }) do
      r.GetSetProjectInfo_String(0, key, text, true)
    end
    for key, value in pairs({ RENDER_SETTINGS = 2, RENDER_BOUNDSFLAG = 0, RENDER_CHANNELS = 2, RENDER_SRATE = rate, RENDER_STARTPOS = start,
      RENDER_ENDPOS = stop, RENDER_TAILFLAG = 0, RENDER_ADDTOPROJ = 0, RENDER_DITHER = 0, RENDER_NORMALIZE = 0 }) do
      r.GetSetProjectInfo(0, key, value, true)
    end
    r.Main_OnCommand(RENDER_NOW, 0)
    if not exists(raw) then return nil, "REAPER did not render it" end

    local cut, why
    if o.loop then
      cut, why = Stitcher.write_slice(raw, final, 0.5, 1)
    else
      cut, why = Stitcher.trim_tail(raw, final)
    end
    if not cut then return nil, why end
    return final
  end

  local ok, path, why = xpcall(work, debug.traceback)
  L.back()
  if exists(raw) then os.remove(raw) end
  if not ok then
    r.ShowConsoleMsg("TK Kit Maker, resample: " .. tostring(path) .. "\n")
    return nil, "Something went wrong; see the console"
  end
  return path, why
end

return M
