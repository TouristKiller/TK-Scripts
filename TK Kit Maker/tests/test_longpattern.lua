-- Patterns longer than a bar, steps that do not play every time, fills, and
-- playing it in. No REAPER needed: this is all arithmetic on tables.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local fail = 0
local function check(label, ok, got)
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end

local gmem, latency = { [17] = 1 }, 0
local midi = {}
reaper = {
  gmem_read = function(i) return gmem[i] or 0 end,
  gmem_write = function(i, v) gmem[i] = v end,
  gmem_attach = function() end,
  Master_GetTempo = function() return 120 end,
  GetOutputLatency = function() return latency end,
  GetAudioDeviceInfo = function() return true, "48000" end,
  MIDI_GetRecentInputEvent = function(i) local e = midi[i + 1] if not e then return 0 end return e[1], e[2], e[3] end,
  GetExtState = function() return "" end, SetExtState = function() end,
  GetResourcePath = function() return "Z:/nowhere" end,
  time_precise = function() return 0 end,
}

local json = require("core.json")
local Patterns = require("core.seq.patterns")
local LaneOptions = require("core.seq.lane_options")
local Fills = require("core.seq.fills")
local Record = require("core.seq.record")

print("length")
local seq = Patterns.new_sequence()
check("a new one is a bar", seq.steps == 16 and #seq.pattern[1] == 16, seq.steps)
seq.pattern[1][1], seq.pattern[1][5] = 1, 1
seq.lane_settings[1].step_velocity[5] = 60
seq.lane_settings[2].cycle_steps = 12
Patterns.set_length(seq, 32)
check("longer repeats what there was", seq.pattern[1][17] == 1 and seq.pattern[1][21] == 1 and seq.pattern[1][18] == 0, seq.pattern[1][17])
check("with what the steps were given", seq.lane_settings[1].step_velocity[21] == 60, seq.lane_settings[1].step_velocity[21])
check("a lane of twelve keeps its pace", seq.lane_settings[2].cycle_steps == 24, seq.lane_settings[2].cycle_steps)
check("a full lane stays full", seq.lane_settings[1].cycle_steps == 32, seq.lane_settings[1].cycle_steps)
for _, n in ipairs({ 48, 64 }) do Patterns.set_length(seq, n) check(n .. " steps", #seq.pattern[16] == n and #seq.lane_settings[16].step_when == n, #seq.pattern[16]) end
Patterns.set_length(seq, 16)
check("back to a bar", #seq.pattern[1] == 16 and seq.lane_settings[1].cycle_steps == 16 and seq.lane_settings[1].step_velocity[17] == nil, #seq.pattern[1])

print("what is kept on the track")
Patterns.set_length(seq, 64)
seq.pattern[3][60], seq.lane_settings[3].step_filter[60], seq.lane_settings[3].step_when[60] = 1, -40, 6
seq.lane_settings[3].tight, seq.humanize_time, seq.humanize_vel, seq.fill_every = true, 0.4, 0.2, 4
local text = json.encode(Patterns.compact(seq))
local back = Patterns.sanitize_sequence(json.decode(text))
local function same(a, b, at)
  if type(a) ~= "table" then return a == b, at end
  if type(b) ~= "table" then return false, at end
  for k, v in pairs(a) do
    local ok, where = same(v, b[k], (at or "") .. "/" .. tostring(k))
    if not ok then return false, where end
  end
  return true
end
local ok, where = same(seq, back)
check("comes back as it was", ok, where)
check("without the twelve thousand numbers nobody set", #text < 12000, #text)
check("the pattern itself was left alone", type(seq.lane_settings[5].step_pan) == "table", nil)
local old = Patterns.sanitize_sequence({ pattern = { { 1, 0, 0, 0, 1 } }, lane_settings = { { step_velocity = { 90 } } } })
check("one from before this is a bar", old.steps == 16 and old.pattern[1][5] == 1 and old.lane_settings[1].step_velocity[1] == 90, old.steps)

print("when a step plays")
local function line(when, fill)
  local out = {}
  for round = 0, 7 do out[#out + 1] = LaneOptions.plays_now(when, round, fill and round % fill == fill - 1 or false) and "x" or "." end
  return table.concat(out)
end
for _, t in ipairs({ { 0, nil, "xxxxxxxx" }, { 1, 4, "...x...x" }, { 2, 4, "xxx.xxx." }, { 1, nil, "........" }, { 2, nil, "xxxxxxxx" },
  { 3, nil, "x.x.x.x." }, { 4, nil, ".x.x.x.x" }, { 5, nil, "x...x..." }, { 8, nil, "...x...x" } }) do
  check("when " .. t[1], line(t[1], t[2]) == t[3], line(t[1], t[2]))
end
local c = Patterns.new_sequence()
check("a plain pattern is written out once", LaneOptions.sequence_export_repeat_count(c) == 1, LaneOptions.sequence_export_repeat_count(c))
c.pattern[1][1], c.lane_settings[1].step_when[1] = 1, 4
check("every other round: twice", LaneOptions.sequence_export_repeat_count(c) == 2, LaneOptions.sequence_export_repeat_count(c))
c.fill_every = 8
check("fills that are not there do not count", LaneOptions.sequence_export_repeat_count(c) == 2, LaneOptions.sequence_export_repeat_count(c))
c.pattern[2][16], c.lane_settings[2].step_when[16] = 1, 1
check("a fill every eighth: eight times", LaneOptions.sequence_export_repeat_count(c) == 8, LaneOptions.sequence_export_repeat_count(c))

print("fills")
local roles = { "kick", "snare", "hihat_closed", "tom", "tom", "crash" }
local function drums()
  local s = Patterns.new_sequence(32)
  for step = 1, 32, 2 do s.pattern[3][step] = 1 end
  for step = 1, 32, 8 do s.pattern[1][step], s.pattern[2][step + 4] = 1, 1 end
  return s
end
local seen = {}
for try = 1, 200 do
  math.randomseed(try)
  local s, before = drums(), drums()
  local length = ({ 4, 8, 16 })[try % 3 + 1]
  check("there is a kit to play it on", Fills.make(s, roles, length), false)
  local hits = 0
  for lane = 1, 16 do
    for step = 1, 32 do
      local on, when = s.pattern[lane][step], s.lane_settings[lane].step_when[step]
      if step <= 32 - length then
        check("nothing before the fill is touched", on == before.pattern[lane][step] and when == 0, lane .. ":" .. step)
      elseif before.pattern[lane][step] == 1 then
        check("what was there is still there, always or outside the fill", on == 1 and (when == 0 or when == 2), when)
      elseif on == 1 then
        check("what is new only plays in a fill", when == 1, when)
      end
      if on == 1 and when == 1 then hits = hits + 1 end
    end
  end
  seen[hits] = true
  check("it is something to hear", hits >= length / 4, hits)
  check("and is found again", Fills.has(s) and Fills.first(s) > 32 - length, Fills.first(s))
  Fills.make(s, roles, 4)
  Fills.clear(s)
  local same_again, at = same(before, s)
  check("taking it out leaves no trace", same_again, at)
end
local kinds = 0
for _ in pairs(seen) do kinds = kinds + 1 end
check("they are not all the same", kinds > 4, kinds)
check("no pads, no fill", Fills.make(drums(), {}, 8) == false, true)
check("a kick alone is not enough", Fills.make(drums(), { "kick" }, 8) == false, true)

print("playing it in")
local rec = Patterns.new_sequence(32)
local cfg = rec.lane_settings[1]
for _, t in ipairs({ { 0.1, 1 }, { 3.4, 4 }, { 3.6, 5 }, { 31.4, 32 }, { 31.7, 1 }, { 40, 9 } }) do
  local step = Record.nearest(rec, cfg, 32, t[1])
  check("step at " .. t[1], step == t[2], step)
end
cfg.cycle_steps = 8
check("a lane of eight over two bars", Record.nearest(rec, cfg, 32, 9) == 3, Record.nearest(rec, cfg, 32, 9))
cfg.cycle_steps, cfg.direction = 32, "bw"
check("a lane that runs backwards", Record.nearest(rec, cfg, 32, 2) == 30, Record.nearest(rec, cfg, 32, 2))
cfg.direction = "fw"

local state = {}
Record.start(state, "{kit}")
latency = 0.05 -- at 120 bpm a step is an eighth of a second
gmem[24] = 4.5
Record.hit(state, rec, 32, 1, 1, 100, 0)
check("you play to what you hear", state.recording.pending[1].step == 5, state.recording.pending[1].step)
check("it is not written while it can still be played", not Record.commit(state, rec, 1) and rec.pattern[1][5] == 0, rec.pattern[1][5])
gmem[24] = 4.7
check("but right after", Record.commit(state, rec, 1) and rec.pattern[1][5] == 1 and cfg.step_velocity[5] == 100, rec.pattern[1][5])
gmem[24] = 8.6
Record.hit(state, rec, 32, 1, 2, 80, 0)
gmem[24] = 0.1 -- started over in the meantime
check("a beat that starts over does not lose it", Record.commit(state, rec, 1) and rec.pattern[2][9] == 1, rec.pattern[2][9])
Record.hit(state, rec, 32, 1, 3, 80, 0)
check("nor does another page get it", not Record.commit(state, rec, 2, true) and rec.pattern[3][1] == 0, rec.pattern[3][1])

midi = { { 7, "\x99\x24\x50", 0 } }
Record.forget_input(state)
check("what was played before is not recorded", #Record.new_notes(state) == 0, nil)
midi = { { 9, "\x90\x26\x40", -480 }, { 8, "\x90\x24\x7f", -960 }, { 7, "\x99\x24\x50", -9000 } }
local notes = Record.new_notes(state)
check("new notes, oldest first", #notes == 2 and notes[1].note == 36 and notes[2].note == 38 and notes[2].velocity == 64, #notes)
check("with how long ago", math.abs(notes[1].age - 0.02) < 1e-9, notes[1] and notes[1].age)
check("and only once", #Record.new_notes(state) == 0, nil)

print()
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " CHECK(S) FAILED"))
TEST_FAILED = fail
