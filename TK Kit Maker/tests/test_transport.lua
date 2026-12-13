-- The beat that keeps playing while the sequencer is not on screen.
--
-- Everything a playing beat needs per frame used to sit inside the functions
-- that draw the Step and Euclid pages. core/seq/transport.lua has it now, and
-- this drives it the way ui/main_window.lua does, without drawing anything.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local fail = 0
local function check(label, ok, got)
  if not ok then
    fail = fail + 1
    print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")")
  end
end

-- ---------------------------------------------------------------------------
-- A project with two racks of two pads
-- ---------------------------------------------------------------------------

local now, play_state, selected = 100, 0, nil
local tracks, gmem = {}, {}
local function add(name, parent, folder)
  local t = { name = name, parent = parent, guid = "{" .. name .. "}", ext = {}, fx = {}, params = {} }
  t.values = { I_FOLDERDEPTH = folder and 1 or 0 }
  tracks[#tracks + 1] = t
  return t
end
local function add_rack(name)
  local rack = add(name, nil, true)
  for pad = 1, 2 do
    local t = add(name .. pad, rack)
    t.fx[1] = "VSTi: ReaSamplOmatic5000 (Cockos)"
  end
  return rack
end
local rack_a, rack_b = add_rack("A"), add_rack("B")

local PARAMS = { "Volume", "Pan", "Pitch offset", "Attack", "Release", "Obey note-offs" }
reaper = {
  time_precise = function() return now end,
  GetPlayState = function() return play_state end,
  Master_GetTempo = function() return 120 end,
  CountTracks = function() return #tracks end,
  GetNumTracks = function() return #tracks end,
  GetTrack = function(_, i) return tracks[i + 1] end,
  GetTrackGUID = function(t) return t.guid end,
  GetTrackDepth = function(t) return t.parent and 1 or 0 end,
  GetParentTrack = function(t) return t.parent end,
  GetSelectedTrack = function() return selected end,
  ValidatePtr2 = function(_, t)
    for _, x in ipairs(tracks) do if x == t then return true end end
    return false
  end,
  GetMediaTrackInfo_Value = function(t, k)
    if k == "IP_TRACKNUMBER" then
      for i, x in ipairs(tracks) do if x == t then return i end end
    end
    return t.values[k] or 0
  end,
  SetMediaTrackInfo_Value = function(t, k, v) t.values[k] = v return true end,
  GetSetMediaTrackInfo_String = function(t, k, v, set)
    if k == "P_NAME" then if set then t.name = v end return true, t.name end
    if set then t.ext[k] = v return true, v end
    return t.ext[k] ~= nil, t.ext[k] or ""
  end,
  TrackFX_GetCount = function(t) return #t.fx end,
  TrackFX_GetFXName = function(t, i) return t.fx[i + 1] ~= nil, t.fx[i + 1] or "" end,
  TrackFX_GetFXGUID = function(t, i) return t.guid .. i end,
  TrackFX_GetNumParams = function() return #PARAMS end,
  TrackFX_GetParamName = function(_, _, p) return true, PARAMS[p + 1] or "" end,
  TrackFX_GetParamNormalized = function(t, _, p) return t.params[p] or 0.5 end,
  TrackFX_SetParamNormalized = function(t, _, p, v) t.params[p] = v return true end,
  TrackFX_GetParamEx = function(t, _, p) return t.params[p] or 0.5, 0, 1, 0.5 end,
  TrackFX_GetFormattedParamValue = function() return true, "0" end,
  TrackFX_GetNamedConfigParm = function() return false, "" end,
  gmem_attach = function() end,
  gmem_write = function(i, v) gmem[i] = v end,
  gmem_read = function(i) return gmem[i] or 0 end,
  GetExtState = function() return "" end,
  SetExtState = function() end,
  GetResourcePath = function() return "Z:/nowhere" end,
  StuffMIDIMessage = function() end,
}

-- The engine itself is a JSFX on a track of its own, which is another test's
-- business. Here it is enough that the bus is there.
local SeqBus = require("core.seq_bus")
SeqBus.ensure_installed = function() return true end
SeqBus.ensure_attached = function() return true end
SeqBus.ensure_bus = function() return rack_a, 2 end

local Transport = require("core.seq.transport")
local Player = require("core.seq.player")
local Engine = require("core.seq.engine")

local G_RUN, G_ACTIVE, LANE1_ON = 1, 9, 1024

local function fresh()
  play_state, selected, gmem = 0, rack_a, {}
  return {
    playing = false, page_open = false, active_mode = "step",
    active_notes = {}, preview_note_offs = {}, lane_play_steps = {}, lane_applied_step = {},
    step_cache = {}, euclid_cache = {}, euclid_seq_cache = {},
    pattern_slot_by_guid = {}, working_patterns_by_guid = {},
    step_solo_by_guid = {}, euclid_solo_by_guid = {}, vsti_output_by_guid = {},
    pattern_library = {},
  }
end
local function frames(state, count)
  for _ = 1, count do now = now + 0.033 Transport.tick(state) end
end

-- ---------------------------------------------------------------------------

print("a beat started on Step")
local state = fresh()
local seq = Transport.open_step(state, rack_a, rack_a.guid)
seq.pattern[1][1] = 1
Player.start_playback(state, rack_a.guid, nil, rack_a)
frames(state, 200)
check("keeps playing with no page on screen", state.playing == true, state.playing)
check("and the engine is told to run", gmem[G_RUN] == 1, gmem[G_RUN])
check("with the pattern in shared memory", gmem[LANE1_ON] % 2 == 1, gmem[LANE1_ON])

selected = rack_b.guid and tracks[5]
frames(state, 5)
check("selecting a pad of another rack does not end it", state.playing and state.current_guid == rack_a.guid, state.current_guid)
selected = nil
frames(state, 5)
check("nor does selecting nothing", state.playing == true, state.playing)

seq.pattern[1][1] = 0
state.engine_dirty = true
frames(state, 1)
check("a change that was announced is there at once", gmem[LANE1_ON] % 2 == 0, gmem[LANE1_ON])
seq.pattern[1][1] = 1
frames(state, 16)
check("and one that was not, half a second later", gmem[LANE1_ON] % 2 == 1, gmem[LANE1_ON])
seq.pattern[1][1] = 0
frames(state, 16)
check("the pattern is still read live", gmem[LANE1_ON] % 2 == 0, gmem[LANE1_ON])

print("changing page while it plays")
Transport.open_euclid(state, rack_a, rack_a.guid)
local started = state.started_at
Transport.switch_mode(state, "euclid")
check("hands over to the other pattern", state.playing == true and state.active_mode == "euclid", state.playing)
check("without starting the bar over", state.started_at == started and state.engine_restart_pending ~= true, state.started_at)
frames(state, 3)
check("and Euclid's pattern is what the engine gets", state.euclid_seq_cache[rack_a.guid] ~= nil, nil)
state.euclid_cache[rack_a.guid].host_transport = true
play_state = 1
Transport.switch_mode(state, "step")
check("but not between two different clocks", state.playing == false, state.playing)

print("stopping")
state = fresh()
Transport.open_step(state, rack_a, rack_a.guid)
Player.start_playback(state, rack_a.guid, nil, rack_a)
frames(state, 2)
local set_pan = require("core.seq.rs5k_params").set_rs5k_pan_percent
set_pan(tracks[2], 0, 80)
set_pan(tracks[5], 0, 80)
Player.stop_playback(state, rack_b)
check("puts back the rack that played", tracks[2].params[1] == 0.5, tracks[2].params[1])
check("and leaves the selected one alone", tracks[5].params[1] == 0.9, tracks[5].params[1])
check("the engine goes quiet", gmem[G_RUN] == 0 and gmem[G_ACTIVE] == 0, gmem[G_RUN])
gmem[G_ACTIVE] = 7
set_pan(tracks[2], 0, 60)
frames(state, 50)
check("an idle sequencer writes nothing", gmem[G_ACTIVE] == 7 and tracks[2].params[1] == 0.8, tracks[2].params[1])

print("leaving the pages")
state.page_open = true
frames(state, 1)
check("puts a tried-out step back once", tracks[2].params[1] == 0.5, tracks[2].params[1])
set_pan(tracks[2], 0, 60)
frames(state, 5)
check("and only once", tracks[2].params[1] == 0.8, tracks[2].params[1])

print("repeat off")
state = fresh()
seq = Transport.open_step(state, rack_a, rack_a.guid)
seq.repeat_enabled = false
Player.start_playback(state, rack_a.guid, nil, rack_a)
frames(state, 30)
check("still playing halfway the bar", state.playing == true, state.playing)
frames(state, 40)
check("stops after one bar in the background too", state.playing == false, state.playing)

print("song")
state = fresh()
seq = Transport.open_step(state, rack_a, rack_a.guid)
seq.song_slots = { { page = 1, repeats = 1 }, { page = 2, repeats = 1 } }
Player.start_playback(state, rack_a.guid, true, rack_a)
frames(state, 30)
check("starts on page 1", state.pattern_slot_by_guid[rack_a.guid] == 1, state.pattern_slot_by_guid[rack_a.guid])
frames(state, 40)
check("turns the page in the background", state.pattern_slot_by_guid[rack_a.guid] == 2, state.pattern_slot_by_guid[rack_a.guid])

print("following REAPER")
state = fresh()
seq = Transport.open_step(state, rack_a, rack_a.guid)
seq.host_transport = true
frames(state, 3)
check("waits while REAPER is stopped", state.playing == false, state.playing)
play_state = 1
frames(state, 3)
check("starts with it", state.playing == true, state.playing)
check("and needs no stop button of its own", Transport.running_free(state) == false, true)
play_state = 0
frames(state, 1)
check("stops with it", state.playing == false, state.playing)

print("a rack that is gone")
state = fresh()
Transport.open_step(state, rack_a, rack_a.guid)
Player.start_playback(state, rack_a.guid, nil, rack_a)
frames(state, 2)
check("free running means a stop button", Transport.running_free(state) == true, false)
for _ = 1, 3 do table.remove(tracks, 1) end
frames(state, 1)
check("ends the beat", state.playing == false, state.playing)

-- ---------------------------------------------------------------------------
-- The sequencer is spread over many small files that pull names out of each
-- other at load time. A name that is not there is nil without a word, and only
-- shows when the button that needs it is pressed.
-- ---------------------------------------------------------------------------

print("wiring")
local FILES = {
  "core/seq/const", "core/seq/util", "core/seq/grooves", "core/seq/lane_options",
  "core/seq/tracks", "core/seq/rs5k_params", "core/seq/patterns", "core/seq/engine",
  "core/seq/player", "core/seq/output", "core/seq/export", "core/seq/euclid",
  "core/seq/transport", "ui/seq/grid_shade", "ui/seq/groove_menu", "ui/seq/widgets",
  "ui/seq/output_bar", "ui/seq/euclid_page", "ui/sequencer_view",
  "core/seq/deck", "core/seq/fills", "core/seq/record", "core/seq/pad_base", "core/seq/history", "ui/studio", "ui/transport_bar",
  "ui/machine/kit", "ui/machine/lanes", "ui/machine/lane_settings", "ui/machine/pads",
  "ui/machine/strip", "ui/machine/pad_editor", "ui/machine/page",
}
local names = 0
for _, file in ipairs(FILES) do
  local f = assert(io.open(KIT .. file .. ".lua", "rb"), file)
  local src = f:read("*a")
  f:close()
  local mods = {}
  for name, path in src:gmatch('local ([%w_]+) = require%("([%w_%.]+)"%)') do
    local ok, mod = pcall(require, path)
    check(file .. " can load " .. path, ok, mod)
    mods[name] = ok and mod or nil
  end
  for name, mod in pairs(mods) do
    if type(mod) == "table" then
      for field in src:gmatch("%f[%w_]" .. name .. "%.([%a_][%w_]*)") do
        -- A groove table keeps its folder listing empty until it is first read.
        if not (name == "GRV" and (field == "names" or field == "dir" or field == "tree")) then
          names = names + 1
          check(file .. ": " .. name .. "." .. field .. " exists", mod[field] ~= nil, nil)
        end
      end
    end
  end
end
print("  " .. names .. " names looked up")

print()
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " CHECK(S) FAILED"))

TEST_FAILED = fail
