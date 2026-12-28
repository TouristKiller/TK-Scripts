-- TK Grid: Dice. Makes a new Grid by chance, but one that can be played: every die picks one part (the sound, its colour, its
-- shape, what moves, the space), out of what suits the mood. No REAPER and no drawing in here. A part comes out of its own
-- seed, so one die can be thrown again while the others stay as they are.
return function(LIB)
local D = {}
local VER = { osc = 3, wtable = 2, adsr = 2, filter = 2, lfo = 4, mix = 1, reverb = 1, chorus = 1, pluck = 1, glide = 1, delay = 3, blend = 1, pan = 1, random = 2, vca = 1, drive = 1, crush = 1, grain = 1,
  out = 3, steps = 1, points = 1, fold = 1, ring = 1, comb = 1, formant = 1, phaser = 1, sub = 1, reson = 1, lgrain = 1, euclid = 1, lag = 1, audioin = 2 }
-- chance with a memory: the same seed gives the same row of numbers, on every computer
local function chance(seed) local s = seed % 2147483646 + 1 local R = {}
  function R.x() s = s * 48271 % 2147483647 return s / 2147483647 end for _ = 1, 3 do R.x() end
  function R.yes(p) return R.x() < p end
  function R.of(l) return l[math.floor(R.x() * #l) + 1] end
  local function neat(v) return tonumber(("%.3g"):format(v)) end
  function R.lin(a, b) return neat(a + (b - a) * R.x()) end
  function R.log(a, b) return neat(a * (b / a) ^ R.x()) end
  -- one of { name = weight }
  function R.pick(w) local n, sum = {}, 0 for k, v in pairs(w) do n[#n + 1] = k sum = sum + v end table.sort(n) local x = R.x() * sum for _, k in ipairs(n) do x = x - w[k] if x <= 0 then return k end end return n[#n] end
  return R
end
D.chance = chance

-- the dice, their moods and what suits each mood -------------------------------------------------------------------------
D.PARTS = { synth = { "sound", "colour", "shape", "move", "space" }, fx = { "colour", "shape", "move", "space" } }
D.NAMES = { sound = "Sound", colour = "Colour", shape = "Shape", move = "Motion", space = "Space" }
D.MOODS = { synth = { "Bass", "Lead", "Keys", "Pluck", "Pad", "Rhythm", "Strange" }, fx = { "Gentle", "Moving", "Rhythmic", "Strange" } }
local SUIT = { synth = {
  Bass = { sound = { osc = 5, wtable = 4, fm = 3, pluck = 2 }, colour = { filter = 6, fold = 2, drive = 2, formant = 1 }, shape = { adsr = 5, points = 1 }, move = { adsr = 5, lfo = 2, steps = 1 }, space = { chorus = 3, reverb = 2, delay = 1 } },
  Lead = { sound = { osc = 4, wtable = 5, fm = 2, reson = 1 }, colour = { filter = 5, formant = 2, drive = 2, fold = 1, comb = 1 }, shape = { adsr = 5, points = 1 }, move = { adsr = 3, lfo = 4, random = 1 }, space = { delay = 5, reverb = 3, chorus = 2, phaser = 1 } },
  Keys = { sound = { fm = 5, wtable = 4, osc = 3, pluck = 2, grain = 1 }, colour = { filter = 5, drive = 2, comb = 1 }, shape = { adsr = 5, points = 1 }, move = { adsr = 4, lfo = 2, random = 1 }, space = { chorus = 4, reverb = 3, phaser = 2, delay = 2 } },
  Pluck = { sound = { pluck = 5, reson = 4, wtable = 3, fm = 3, osc = 2 }, colour = { filter = 5, comb = 2, fold = 1, drive = 1 }, shape = { adsr = 1 }, move = { adsr = 5, random = 2, lfo = 1 }, space = { reverb = 5, delay = 5, chorus = 1, lgrain = 1 } },
  Pad = { sound = { wtable = 5, grain = 4, osc = 4, fm = 2, reson = 1 }, colour = { filter = 6, formant = 2, comb = 1 }, shape = { adsr = 4, points = 2 }, move = { lfo = 5, random = 3, points = 2 }, space = { reverb = 6, chorus = 3, phaser = 2, lgrain = 1, delay = 1 } },
  Rhythm = { sound = { osc = 4, wtable = 4, pluck = 3, fm = 3, reson = 2 }, colour = { filter = 6, fold = 1, comb = 1, crush = 1, formant = 1 }, shape = { euclid = 3, steps = 2 }, move = { steps = 5, random = 2, adsr = 2, lfo = 1 }, space = { delay = 5, reverb = 3, phaser = 1, chorus = 1 } },
  Strange = { sound = { grain = 3, reson = 3, wtable = 3, fm = 3, osc = 1, pluck = 1 }, colour = { ring = 3, comb = 3, formant = 2, crush = 2, fold = 2, filter = 2 }, shape = { points = 3, adsr = 2, euclid = 2, steps = 1 }, move = { random = 3, steps = 3, points = 3, lfo = 2 }, space = { lgrain = 4, phaser = 2, delay = 3, reverb = 3 } } },
  fx = {
  Gentle = { colour = { filter = 5, drive = 3, comb = 1, reson = 1 }, shape = { pan = 4, lfo = 3 }, move = { lfo = 5, random = 2, follow = 2 }, space = { reverb = 5, chorus = 4, delay = 3 } },
  Moving = { colour = { filter = 5, formant = 3, comb = 2, fold = 1 }, shape = { pan = 4, lfo = 3, steps = 1 }, move = { lfo = 4, random = 3, points = 2, follow = 2 }, space = { phaser = 4, chorus = 3, delay = 3, reverb = 2 } },
  Rhythmic = { colour = { filter = 5, crush = 2, formant = 2, ring = 1, comb = 1 }, shape = { euclid = 5, steps = 4, lfo = 1 }, move = { steps = 6, random = 2, lfo = 1 }, space = { delay = 6, reverb = 2, phaser = 1 } },
  Strange = { colour = { ring = 3, reson = 3, comb = 3, crush = 2, formant = 2, fold = 2 }, shape = { euclid = 2, steps = 2, pan = 2, lfo = 1 }, move = { random = 4, steps = 3, points = 2, follow = 1 }, space = { lgrain = 5, reverb = 2, delay = 2, phaser = 1 } } } }
-- what a die can show: all it has in any mood
D.FACES = { synth = {}, fx = {} } for kind, moods in pairs(SUIT) do for _, part in ipairs(D.PARTS[kind]) do local on, l = {}, {} for _, m in ipairs(D.MOODS[kind]) do for t in pairs(moods[m][part]) do if not on[t] then on[t] = true l[#l + 1] = t end end end table.sort(l) D.FACES[kind][part] = l end end
D.ICON = { fm = "osc" } -- (made of: the icon on the die)
D.LABEL = { fm = "FM", follow = "Follower", pan = "Auto-pan", lfo = "LFO" }
function D.label(t) return D.LABEL[t] or LIB[t] and LIB[t][VER[t] or 1].name or t end

-- the parts -------------------------------------------------------------------------------------------------------------
-- q: r (chance), m (mood), add(n, type, knobs, set) -> id, wire(from, to); q.out = where the sound comes out now; q.gates = the
-- sockets that want to hear the rhythm; q.goals = knobs worth moving: { id, knob, how far (part of its range) }
local TUNE = { Bass = -12 }
local PADS = { "Soft to bright", "Choir", "Organ", "Glass", "Vowels", "Comb", "Basic shapes" }
local SOUND = {}
function SOUND.osc(q) local R, m = q.r, q.m local low = TUNE[m] or 0
  local wave = R.of(m == "Keys" and { "tri", "pulse", "saw" } or { "saw", "saw", "pulse", "tri" }) local uni = m == "Bass" and R.of { "1", "1", "3" } or R.of { "1", "3", "3", "5" }
  local a = q.add(1, "osc", { tune = low, pw = wave == "pulse" and R.lin(.15, .5) or nil, cents = uni ~= "1" and R.lin(8, 26) or nil, width = uni ~= "1" and (m == "Bass" and .4 or R.lin(.6, 1)) or nil }, { wave = wave, uni = uni })
  q.wide = uni ~= "1"
  if wave == "pulse" then q.goals[#q.goals + 1] = { a, "pw", .3 } end
  local out = a .. ".out" if wave == "pulse" then local h = q.add(4, "filter", { cut = 25, res = 0, mod = 0, key = 0 }, { mode = "hp" }) q.wire(out, h .. ".in") out = h .. ".out" end -- (a narrow pulse is not in the middle)
  if R.yes(.55) then local b
    if m == "Bass" then b = q.add(2, "osc", { tune = -12 }, { wave = "sine", uni = "1", free = "off" }) else b = q.add(2, "osc", { tune = low + R.of { 12, 7, -12, .07, 12 } }, { wave = R.of { "tri", "sine", "pulse", "saw" }, uni = "1" }) end
    local x = q.add(3, "mix", { a = .65, b = R.lin(.2, .45) }) q.wire(out, x .. ".a") q.wire(b .. ".out", x .. ".b") q.out = x .. ".out"
  else q.out = out end return wave end
function SOUND.wtable(q) local R, m = q.r, q.m local tab = R.of(m == "Pad" and PADS or m == "Strange" and { "Metal", "Vowels", "Sweep", "Comb", "Glass", "Choir" } or { "Soft to bright", "Sweep", "Organ", "Glass", "Vowels", "Comb", "Basic shapes", "Pulse width", "Choir" })
  local uni = m == "Bass" and R.of { "1", "3" } or R.of { "1", "3", "3", "5" } local warp = R.yes(m == "Strange" and .6 or .2) and R.of { "sync", "bend", "pwm", "mirror" } or "off"
  local a = q.add(1, "wtable", { tune = TUNE[m] or 0, pos = R.lin(.1, tab == "Sweep" and .4 or .75), det = R.lin(6, 24), width = m == "Bass" and .4 or R.lin(.6, 1), amt = warp == "sync" and R.lin(.05, .5) or warp ~= "off" and R.lin(-.5, .5) or nil }, { table = tab, uni = uni, warp = warp })
  q.goals[#q.goals + 1] = { a, "pos", .45 } if warp ~= "off" then q.goals[#q.goals + 1] = { a, "amt", .3 } end q.wide = uni ~= "1" q.out = a .. ".out" return tab end
function SOUND.fm(q) local R, m = q.r, q.m local ratio = R.of(m == "Bass" and { 1, 2, .5, 3 } or m == "Pad" and { 1, 2, 3, .5 } or m == "Strange" and { 1.41, 2.76, 3.5, 5.4, .73 } or { 1, 2, 3, 4, 7, 14, 3.5 })
  local slow = m == "Pad" or m == "Strange" local mo = q.add(1, "osc", { tune = TUNE[m] or 0, ratio = ratio }, { wave = "sine", uni = "1", free = "off" })
  local e = q.add(2, "adsr", slow and { a = R.log(200, 1500), d = R.log(800, 3000), s = R.lin(.3, .7), r = 1500, vel = .4 } or { a = 1, d = R.log(120, 1600), s = R.lin(0, .3), r = 400, vel = R.lin(.5, .9) })
  local c = q.add(3, "osc", { tune = TUNE[m] or 0, pm = R.lin(.2, m == "Bass" and .7 or .55) / (ratio > 5 and 3 or 1), cents = R.lin(4, 12), width = m == "Bass" and .3 or .8 }, { wave = "sine", uni = m ~= "Bass" and "3" or "1", free = "off" })
  q.wire(mo .. ".out", e .. ".in") q.wire(e .. ".out", c .. ".pm") q.gates[#q.gates + 1] = e q.goals[#q.goals + 1] = { c, "pm", .12 } q.wide = m ~= "Bass" q.out = c .. ".out" return ratio end
function SOUND.pluck(q) local R, m = q.r, q.m
  local a = q.add(1, "pluck", { tune = TUNE[m] or 0, decay = R.log(m == "Pad" and 6 or 1, 9), damp = R.lin(.2, .6), hard = R.lin(.25, .9), pos = R.lin(.08, .45), stiff = R.yes(.35) and R.lin(.05, .6) or 0, rel = R.log(90, 700) }, { hit = R.yes(.25) and "noise" or "pick", ring = m ~= "Bass" and R.yes(.4) and "on" or "off" })
  q.gates[#q.gates + 1] = a q.natural = true q.out = a .. ".out" return "pluck" end
function SOUND.reson(q) local R, m = q.r, q.m local body = R.of(m == "Pad" and { "string", "tube", "glass", "bell" } or { "string", "tube", "wood", "glass", "bell", "drum" })
  local a = q.add(1, "reson", { decay = R.log(m == "Pad" and 6 or 1, m == "Pad" and 14 or 7), damp = R.lin(.15, .5), tone = R.lin(.35, .85), pos = R.lin(.08, .45), warp = m == "Strange" and R.lin(-.6, .6) or 0, mix = 1, width = R.lin(.4, 1), rel = R.log(200, 1500) }, { body = body, tones = R.of { "one", "one", m == "Strange" and "chord" or "5th" } })
  q.gates[#q.gates + 1] = a q.natural = true q.wide = true if q.byid[a].set.tones == "one" then q.goals[#q.goals + 1] = { a, "tone", .3 } end q.out = a .. ".out" return body end
function SOUND.grain(q) local R, m = q.r, q.m local snd = R.of { "Choir", "Strings", "Brass", "Organ", "Glass", "Bells", "Breath", "Metal" }
  local a = q.add(1, "grain", { pos = R.lin(.1, .8), size = R.log(m == "Strange" and 25 or 110, 420), dens = R.lin(2.5, 5), spray = R.lin(.02, .3), speed = m == "Strange" and R.lin(-.6, .6) or 0, rnd = R.lin(2, m == "Strange" and 30 or 10), width = R.lin(.6, 1) }, { sound = snd, shape = R.of { "soft", "soft", "swell", "pluck" }, jump = R.yes(.25) and R.of { "oct", "5+8" } or "off" })
  q.gates[#q.gates + 1] = a q.wide = true q.goals[#q.goals + 1] = { a, "pos", .4 } q.out = a .. ".out" return snd end

local COLOUR = {}
-- the filter: opened by q.sweep, which the motion fills in
function COLOUR.filter(q) local R, m, fx = q.r, q.m, q.fx local model = R.of { "clean", "clean", "ladder", "ms20" } if q.wide and m ~= "Bass" then model = "clean" end -- (in stereo, for every voice, the other two are most of the CPU)
  local mode if q.v > 1 then mode = (m == "Strange" or fx) and R.yes(.35) and "bp" or "lp" end -- (throws of version 1: always low pass)
  local a = q.add(1, "filter", { cut = fx and R.log(500, 3500) or R.log(m == "Bass" and 450 or m == "Pad" and 900 or 1300, m == "Bass" and 1800 or m == "Pad" and 3500 or 6000), res = R.lin(.05, m == "Pad" and .3 or .55), drive = model ~= "clean" and R.lin(0, 8) or 0, mod = 0, key = fx and 0 or R.lin(.2, .6) }, { model = model, mode = mode, slope = R.yes(.4) and "on" or "off" })
  q.sweep = a q.thru(a) return mode end
function COLOUR.formant(q) local R = q.r local a = q.add(1, "formant", { vow = R.lin(0, 4), size = R.lin(-5, 5), sharp = R.lin(.35, .7), mod = 0, mix = R.lin(.6, .95) }, { voice = q.m == "Bass" and "low" or R.of { "low", "mid", "high" } }) q.goals[#q.goals + 1] = { a, "vow", .5, first = true } q.thru(a) end
function COLOUR.comb(q) local R = q.r local a = q.add(1, "comb", { hz = 261.63 * R.of { 1, 1.5, 2, .5 }, fb = R.lin(.45, q.m == "Pad" and .7 or .85), damp = R.lin(.2, .6), mod = q.fx and 0 or 1, mix = R.lin(.35, .65) }, { sort = R.of { "all", "odd" }, key = q.fx and "off" or "on" }) if q.fx then q.goals[#q.goals + 1] = { a, "hz", .2, first = true } else q.goals[#q.goals + 1] = { a, "mix", .3 } end q.thru(a) end
function COLOUR.fold(q) local R = q.r local a = q.add(1, "fold", { fold = R.lin(.6, 2.6), mod = 0, bias = R.lin(-.25, .25), mix = R.lin(.6, 1) }, { shape = R.of { "sine", "tri" } }) q.goals[#q.goals + 1] = { a, "fold", .14, first = true } q.soft(a) end
function COLOUR.ring(q) local R = q.r local a = q.add(1, "ring", q.fx and { hz = R.log(30, 900), mix = R.lin(.35, .7) } or { ratio = R.of { .5, 1.5, 2, 2.5, 3.5, .75 }, mix = R.lin(.3, .7) }, { mode = R.of { "ring", "am", "ring", "up" }, key = q.fx and "off" or "on" }) q.goals[#q.goals + 1] = q.fx and { a, "hz", .12, first = true } or { a, "mix", .3, first = true } q.soft(a) end
function COLOUR.crush(q) local R = q.r local a = q.add(1, "crush", { rate = R.log(3500, 20000), bits = R.lin(6, 12) }) q.goals[#q.goals + 1] = { a, "rate", .25, first = true } q.soft(a) end
function COLOUR.drive(q) local R = q.r local a = q.add(1, "drive", { db = R.lin(4, 16) }) q.goals[#q.goals + 1] = { a, "db", .25 } q.soft(a) end
function COLOUR.reson(q) local R = q.r local a = q.add(1, "reson", { decay = R.log(.6, 6), damp = R.lin(.2, .5), tone = R.lin(.4, .8), pos = R.lin(.1, .45), mix = R.lin(.2, .45), width = 1 }, { body = R.of { "string", "tube", "wood", "glass", "bell" }, tones = R.of { "chord", "scale", "5th" }, key = "off" }) q.goals[#q.goals + 1] = { a, "warp", .2, first = true } q.thru(a) end

-- the envelope in milliseconds, by mood
local ENV = { Bass = { 1, 6, 300, 1400, .3, .95, 60, 220 }, Lead = { 2, 25, 300, 1200, .6, 1, 120, 450 }, Keys = { 1, 6, 700, 2600, .1, .5, 200, 700 }, Pluck = { .5, 2, 250, 1300, 0, .1, 250, 1200 }, Pad = { 250, 1400, 1200, 3500, .65, 1, 900, 3200 }, Rhythm = { 1, 4, 90, 420, 0, .35, 60, 260 }, Strange = { 1, 700, 300, 3000, .2, .9, 200, 2500 } }
local SHAPE, FXSHAPE = {}, {}
local function env(q, n, gate) local R, e = q.r, ENV[q.m] local fast = q.m == "Strange" and gate and ENV.Rhythm or e
  local a = q.natural and { a = q.m == "Pad" and R.log(30, 220) or .5, d = 1000, s = 1, r = R.log(e[7], e[8]) + 60, vel = 0 } or { a = R.log(fast[1], fast[2]), d = R.log(fast[3], fast[4]), s = R.lin(fast[5], fast[6]), r = R.log(fast[7], fast[8]), vel = R.lin(.25, .7) }
  local id = q.add(n, "adsr", a, gate and { note = "off" } or nil) if gate then q.wire(gate, id .. ".gate") for _, g in ipairs(q.gates) do q.wire(gate, g .. ".gate") q.off[g] = true end end q.thru(id) q.last = id return id end
function SHAPE.adsr(q) env(q, 1) end
function SHAPE.points(q) local R, e = q.r, ENV[q.m] local slow = (q.m == "Pad" or q.m == "Strange") and not q.natural
  local k = slow and { t1 = R.log(200, 1500), l1 = 1, c1 = R.lin(-.3, .4), t2 = R.log(300, 1500), l2 = R.lin(.35, .7), t3 = R.log(300, 1500), l3 = R.lin(.6, .95), t4 = R.log(700, 2500), l4 = 0 } or { t1 = R.log(1, 8), l1 = 1, t2 = R.log(50, 200), l2 = R.lin(.3, .7), t3 = R.log(150, 700), l3 = R.lin(.5, .9), t4 = R.log(e[7], e[8]), l4 = 0 }
  k.vel = R.lin(.3, .6) q.thru(q.add(1, "points", k, { n = "4", at = "3" })) end
function SHAPE.euclid(q) local R = q.r local steps = R.of { 8, 16, 16, 12 } local g = q.add(1, "euclid", { steps = steps, hits = math.floor(steps * R.lin(.32, .68) + .5), turn = R.of { 0, 0, 2, 3 }, len = R.lin(.3, .7) }, { clock = steps == 8 and R.of { "1/8", "1/16" } or "1/16" }) env(q, 2, g .. ".out") end
local function row(R, n, low, rest) local k = {} for i = 1, n do k["s" .. i] = rest and R.yes(rest) and 0 or R.lin(low, 1) end return k end
function SHAPE.steps(q) local R = q.r local n = R.of { 8, 16 } local k = row(R, n, .5, .35) k.s1 = 1 k.len = R.lin(.35, .75) local g = q.add(1, "steps", k, { n = tostring(n), clock = "1/16" }) env(q, 2, g .. ".gate") end
-- of an effect: what the loudness does
local function chop(q, from, up, down) local l = q.add(2, "lag", { up = up, down = down }) local v = q.add(3, "vca", {}) q.wire(from, l .. ".in") q.wire(l .. ".out", v .. ".gain") local b, dry = q.add(4, "blend", { mix = q.r.lin(.55, .95) }), q.out q.thru(v) q.wire(dry, b .. ".dry") q.wire(q.out, b .. ".wet") q.out = b .. ".out" end
function FXSHAPE.pan(q) local R = q.r local l = q.add(1, "lfo", { rate = R.log(.08, 1.2), stereo = .5 }, { wave = R.of { "sine", "tri" }, bi = "off" }) local v, dry = q.add(2, "vca", {}), q.out q.wire(l .. ".out", v .. ".gain") q.thru(v) -- (right is loud while left is soft)
  local b = q.add(3, "blend", { mix = R.lin(.45, .9) }) q.wire(dry, b .. ".dry") q.wire(q.out, b .. ".wet") q.out = b .. ".out" end
function FXSHAPE.lfo(q) local R = q.r local l = q.add(1, "lfo", { rate = 1 }, { clock = R.of { "1/4", "1/8", "1/8", "1/16" }, wave = R.of { "sine", "tri", "rsaw" }, bi = "off" }) chop(q, l .. ".out", 5, 20) end
function FXSHAPE.euclid(q) local R = q.r local n = R.of { 8, 16, 16 } local g = q.add(1, "euclid", { steps = n, hits = math.floor(n * R.lin(.4, .75) + .5), turn = R.of { 0, 0, 2 }, len = R.lin(.4, .85) }, { clock = n == 8 and "1/8" or "1/16", note = "off" }) chop(q, g .. ".out", 3, R.lin(15, 70)) end
function FXSHAPE.steps(q) local R = q.r local k = row(R, 16, .4, .25) k.s1 = 1 local g = q.add(1, "steps", k, { n = "16", clock = "1/16", note = "off" }) chop(q, g .. ".out", 3, R.lin(10, 60)) end

-- what moves: a source, put on the filter when there is one, and on one or two other knobs
local MOVE = {}
local function sweep(q, from, low, oct) if q.sweep then local f = q.byid[q.sweep] f.k.cut = tonumber(("%.3g"):format(math.max(q.natural and (q.m == "Bass" and 420 or 800) or q.m == "Bass" and 130 or 240, f.k.cut * low))) f.k.mod = oct q.wire(from, q.sweep .. ".mod") end end
local function goals(q, from, much) local R, l = q.r, {} for _, g in ipairs(q.goals) do if g.first then table.insert(l, 1, g) else l[#l + 1] = g end end
  for i, g in ipairs(l) do if i <= 2 and (i == 1 and not q.sweep or R.yes(.55)) then local m = q.byid[g[1]] m.k[from .. ">" .. g[2]] = tonumber(("%.3g"):format(g[3] * much * (R.yes(.8) and 1 or -1))) q.wire(from, g[1] .. ".k_" .. g[2]) q.moved = true end end end
local function still(q, from) if not q.sweep and not q.moved then if q.fx then local f = q.add(8, "filter", { cut = q.r.log(700, 2500), mod = q.r.lin(.8, 2), key = 0, res = .2 }) q.wire(from, f .. ".mod") return q.thru(f) end local p = q.add(8, "pan", { mod = q.r.lin(.3, .7) }) q.wire(from, p .. ".mod") q.thru(p) end end
function MOVE.adsr(q) local R = q.r local d = ENV[q.m] local a = q.add(1, "adsr", { a = R.log(1, q.m == "Pad" and 900 or 12), d = R.log(90, q.m == "Bass" and 500 or 1200), s = R.lin(0, .4), r = R.log(100, 500), vel = R.lin(.4, .9) }) if q.beat then q.byid[a].set = { note = "off" } q.wire(q.beat, a .. ".gate") end
  sweep(q, a .. ".env", R.lin(.12, .3), R.lin(2.2, 4)) goals(q, a .. ".env", 1) still(q, a .. ".env") end
function MOVE.lfo(q) local R, m = q.r, q.m local beat = (m == "Bass" or m == "Rhythm" or m == "Rhythmic") or R.yes(.25)
  local a = q.add(1, "lfo", { rate = beat and 1 or (m == "Pad" or m == "Gentle" or m == "Moving") and R.log(.06, .5) or R.log(.2, 6), stereo = R.yes(.4) and .25 or 0, fade = m == "Lead" and R.lin(200, 900) or 0 }, { wave = R.of { "sine", "tri", "sine", beat and "rsaw" or "sine" }, clock = beat and R.of { "1/4", "1/8", "1/2" } or "hz", stereo = "off" })
  sweep(q, a .. ".out", .6, R.lin(.7, 1.9)) goals(q, a .. ".out", .6) still(q, a .. ".out") end
function MOVE.random(q) local R = q.r local fast = q.m == "Rhythm" or q.m == "Rhythmic" or q.m == "Strange" local a = q.add(1, "random", { rate = fast and R.log(2, 9) or R.log(.15, 1.2), glide = fast and R.lin(0, .4) or R.lin(.7, 1) }) sweep(q, a .. ".out", .65, R.lin(.7, 1.9)) goals(q, a .. ".out", .7) still(q, a .. ".out") end
function MOVE.steps(q) local R = q.r local n = R.of { 8, 16, 16 } local k = row(R, n, 0) k.glide = R.yes(.4) and R.lin(.1, .5) or .04 local a = q.add(1, "steps", k, { n = tostring(n), clock = R.of { "1/16", "1/16", "1/8" }, note = q.fx and "off" or nil }) sweep(q, a .. ".out", R.lin(.2, .4), R.lin(1.8, 3.2)) goals(q, a .. ".out", 1) still(q, a .. ".out") end
function MOVE.points(q) local R = q.r local k = {} for i = 1, 5 do k["t" .. i] = R.log(150, 1600) k["l" .. i] = i == 5 and 0 or R.lin(.1, 1) k["c" .. i] = R.lin(-.6, .6) end k.vel = 0 local a = q.add(1, "points", k, { n = "5", mode = "loop" }) sweep(q, a .. ".env", R.lin(.25, .4), R.lin(1.6, 2.8)) goals(q, a .. ".env", 1) still(q, a .. ".env") end
function MOVE.follow(q) local R = q.r local a = q.add(1, "follow", { gain = 9, a = R.lin(3, 20), r = R.lin(80, 400) }) q.wire("inp.out", a .. ".in") sweep(q, a .. ".out", .35, R.lin(1.5, 2.8)) goals(q, a .. ".out", .8) still(q, a .. ".out") end

local SPACE = {}
local function room(q, n, mix, k) local R = q.r k = k or {} k.mix, k.decay, k.size, k.damp = mix, R.log(q.m == "Pad" and 3 or 1.2, q.m == "Pad" and 9 or 4.5), R.lin(.4, .9), R.lin(.25, .6) q.thru(q.add(n, "reverb", k)) end
local function wet(q, a, b) if q.m == "Bass" then return q.r.lin(.05, .12) end return q.r.lin(a, b) end
function SPACE.reverb(q) local R = q.r if q.m == "Pad" and R.yes(.4) then q.thru(q.add(1, "chorus", { mix = R.lin(.25, .5), rate = R.log(.1, .8) })) end room(q, 2, q.m == "Pad" and R.lin(.35, .55) or wet(q, .18, .42), { shim = (q.m == "Pad" or q.m == "Strange") and R.yes(.35) and R.lin(.2, .5) or 0 }) end
function SPACE.chorus(q) local R = q.r q.thru(q.add(1, "chorus", { mix = q.m == "Bass" and R.lin(.12, .3) or R.lin(.35, .6), rate = R.log(.12, 1.2), depth = R.lin(1, 4) }, { n = R.of { "2", "3", "4" } })) if q.m ~= "Bass" and R.yes(.6) then room(q, 2, R.lin(.12, .3)) end end
function SPACE.phaser(q) local R = q.r q.thru(q.add(1, "phaser", { mix = R.lin(.35, .5), rate = R.log(.05, .8), depth = R.lin(1, 2.5), fb = R.lin(.1, .65) }, { n = R.of { "4", "6", "8" } })) if q.m ~= "Bass" and R.yes(.6) then room(q, 2, R.lin(.12, .3)) end end
function SPACE.delay(q) local R = q.r local a = q.add(1, "delay", { ms = R.of { 187.5, 250, 281, 375, 375, 500 }, mod = 0, fb = R.lin(.25, .55), spread = R.lin(60, 100) }) local b = q.add(2, "blend", { mix = wet(q, .16, .34) }) q.wire(q.out, a .. ".in") q.wire(q.out, b .. ".dry") q.wire(a .. ".out", b .. ".wet") q.out = b .. ".out" if q.m ~= "Bass" and R.yes(.5) then room(q, 3, R.lin(.12, .28)) end end
function SPACE.lgrain(q) local R = q.r q.thru(q.add(1, "lgrain", { mix = R.lin(.3, .55), back = R.lin(50, 500), spray = R.lin(100, 700), size = R.log(60, 380), dens = R.lin(3, 5), tune = R.of { 0, 0, 12, 7, -12 }, fb = R.lin(.1, .4), width = 1 }, { shape = R.of { "soft", "pluck", "swell" }, way = R.of { "fwd", "rev", "both" } })) room(q, 2, R.lin(.15, .35)) end

-- numbers that say something about how loud it gets, each about -2 .. 2
local function numbers(p, q)
  local n = {} local function add(k, v) n[k] = (n[k] or 0) + v end local function lg(v, a) return math.log(v / a, 2) end
  for _, m in ipairs(p.mods) do local k, t = m.k, m.type
    if t == "filter" and (m.set or {}).mode ~= "hp" then add("cut", math.max(-3, math.min(3, lg(k.cut, 1200)))) add("oct", k.mod / 2) add("res", k.res) if (m.set or {}).slope == "on" then add("slope", 1) end if (m.set or {}).model == "ladder" then add("ladder", 1) elseif (m.set or {}).model == "ms20" then add("ms20", 1) end add("drive", (k.drive or 0) / 6)
    elseif t == "drive" then add("db", k.db / 8) elseif t == "fold" then add("fold", k.fold * k.mix / 2) elseif t == "comb" then add("comb", k.fb * k.mix * 2) elseif t == "ring" then add("ring", k.mix) if m.set.mode ~= "ring" then add("ring" .. m.set.mode, k.mix) end elseif t == "formant" then add("vow", k.vow / 4) add("sharp", k.sharp * k.mix)
    elseif t == "pluck" then add("pdecay", lg(k.decay, 3)) add("pdamp", k.damp * 2) add("phard", k.hard) add("ppos", k.pos * 2) if m.set.hit == "noise" then add("pnoise", 1) end elseif t == "reson" then add("rdecay", lg(k.decay, 3)) add("rdamp", k.damp * 2) add("rtone", k.tone) add("rmix", k.mix) if m.set.tones ~= "one" then add("rmore", 1) end
    elseif t == "adsr" and m.id == q.last then add("ed", lg(k.d, 600) / 2) add("es", k.s) add("ea", lg(k.a, 10) / 5) elseif t == "points" and m.id == "dsh1" then add("pa", lg(k.t1 or 10, 10) / 5) elseif t == "grain" then add("gsize", lg(k.size, 200)) add("gdens", k.dens / 4) elseif t == "euclid" then add("hits", k.hits / k.steps) elseif t == "reverb" then add("rev", k.mix) add("revlong", k.mix * lg(k.decay, 2)) elseif t == "mix" then add("two", 1) elseif t == "blend" then add("wet", k.mix) elseif t == "lgrain" then add("lgmix", k.mix)
    elseif t == "osc" and k.pm then add("pm", k.pm * 2) elseif t == "crush" then add("rate", lg(k.rate, 8000)) end
    if (m.set or {}).uni and m.set.uni ~= "1" then add("uni", tonumber(m.set.uni) / 4) end end
  return n
end
-- how loud the choices are, in dB: measured over some hundreds of throws (see tests/dice_*.lua). The volume makes up for it
local GAIN = {
  synth = { all = -7.8, ["colour.comb"] = -0.4, ["colour.crush"] = -0.8, ["colour.drive"] = -0.9, ["colour.filter.bp"] = 4.0, ["colour.fold"] = -1.4, ["colour.formant"] = 1.3, ["colour.ring"] = 2.0, ["mood.Bass"] = 3.3, ["mood.Keys"] = -2.4, ["mood.Lead"] = 3.6, ["mood.Pad"] = -1.1, ["mood.Pluck"] = -2.1, ["mood.Rhythm"] = -1.7, ["mood.Strange"] = 0.4, ["move.adsr"] = 1.0, ["move.points"] = -0.5, ["n.db"] = 2.5, ["n.drive"] = 0.8, ["n.es"] = -5.7, ["n.fold"] = -1.0, ["n.gdens"] = 3.3, ["n.gsize"] = 0.6, ["n.ladder"] = 4.4, ["n.lgmix"] = 1.4, ["n.ms20"] = -0.4, ["n.pa"] = -3.4, ["n.pdamp"] = -0.3, ["n.pdecay"] = 0.4, ["n.phard"] = 3.6, ["n.pm"] = -1.8, ["n.pnoise"] = 4.6, ["n.ppos"] = -1.0, ["n.rdamp"] = 1.2, ["n.res"] = -1.7, ["n.rev"] = 4.0, ["n.revlong"] = 0.4, ["n.ring"] = 1.3, ["n.ringup"] = -1.0, ["n.rmix"] = 0.8, ["n.rmore"] = -0.6, ["n.sharp"] = 1.7, ["n.slope"] = 0.7, ["n.two"] = 0.8, ["n.uni"] = -1.2, ["n.vow"] = 0.8, ["n.wet"] = -2.7, ["shape.adsr"] = 2.2, ["shape.steps"] = -2.1, ["sound.fm"] = -2.6, ["sound.fm.1"] = -1.0, ["sound.fm.14"] = -0.4, ["sound.fm.3"] = 0.4, ["sound.fm.3.5"] = -0.9, ["sound.fm.4"] = -0.9, ["sound.fm.5.4"] = -0.4, ["sound.fm.7"] = 0.5, ["sound.grain"] = 2.9, ["sound.grain.Bells"] = -2.2, ["sound.grain.Brass"] = 2.3, ["sound.grain.Breath"] = 2.1, ["sound.grain.Glass"] = 1.9, ["sound.grain.Metal"] = -0.7, ["sound.grain.Organ"] = -0.3, ["sound.osc"] = -1.8, ["sound.osc.pulse"] = -1.0, ["sound.osc.saw"] = -0.7, ["sound.pluck"] = 1.5, ["sound.pluck.pluck"] = 1.5, ["sound.reson"] = 0.8, ["sound.reson.bell"] = -0.8, ["sound.reson.drum"] = 0.3, ["sound.reson.glass"] = -1.2, ["sound.reson.string"] = 0.8, ["sound.reson.tube"] = 0.5, ["sound.reson.wood"] = 1.2, ["sound.wtable"] = -0.9, ["sound.wtable.Basic shapes"] = -1.4, ["sound.wtable.Comb"] = -2.8, ["sound.wtable.Glass"] = -0.4, ["sound.wtable.Metal"] = 1.8, ["sound.wtable.Organ"] = -0.6, ["sound.wtable.Pulse width"] = 3.3, ["sound.wtable.Soft to bright"] = -2.8, ["sound.wtable.Sweep"] = 1.5, ["sound.wtable.Vowels"] = 0.5, ["space.chorus"] = 1.1, ["space.delay"] = -1.9, ["space.lgrain"] = 1.4, ["space.phaser"] = 0.4, ["space.reverb"] = -0.9 },
  fx = { all = 2.5, ["colour.comb"] = -0.6, ["colour.crush"] = -0.8, ["colour.drive"] = -1.8, ["colour.filter"] = 2.2, ["colour.filter.bp"] = 4.7, ["colour.filter.lp"] = -2.5, ["colour.fold"] = -2.5, ["colour.formant"] = 4.3, ["colour.reson"] = -0.9, ["mood.Moving"] = -0.3, ["mood.Rhythmic"] = 0.6, ["move.follow"] = 0.6, ["move.lfo"] = 0.3, ["move.points"] = -0.3, ["move.steps"] = -0.7, ["n.cut"] = -0.4, ["n.db"] = -1.1, ["n.drive"] = -0.6, ["n.fold"] = -1.5, ["n.hits"] = -0.8, ["n.ladder"] = 2.2, ["n.lgmix"] = 0.8, ["n.ms20"] = -2.0, ["n.oct"] = -0.6, ["n.rate"] = -0.3, ["n.rdamp"] = -0.5, ["n.res"] = 1.0, ["n.rev"] = 1.6, ["n.revlong"] = -1.5, ["n.ringam"] = 0.4, ["n.rmix"] = -0.3, ["n.rmore"] = -0.9, ["n.rtone"] = -0.6, ["n.sharp"] = 2.8, ["n.slope"] = -0.3, ["n.vow"] = 1.5, ["n.wet"] = 1.0, ["shape.euclid"] = -0.7, ["shape.lfo"] = 1.1, ["shape.pan"] = -0.8, ["shape.steps"] = 0.4, ["space.chorus"] = 0.6, ["space.delay"] = -1.5, ["space.lgrain"] = 1.2, ["space.phaser"] = -0.8, ["space.reverb"] = 0.5 } }
D.gain = GAIN

-- names -----------------------------------------------------------------------------------------------------------------
local FIRST = { reverb = { "Distant", "Velvet", "Hollow", "Moonlit", "Cathedral" }, delay = { "Echoing", "Wandering", "Skipping", "Faraway", "Restless" }, chorus = { "Silken", "Drifting", "Watery", "Golden", "Gentle" }, phaser = { "Swirling", "Turning", "Liquid", "Magnetic", "Hazy" }, lgrain = { "Scattered", "Frozen", "Dusty", "Crumbling", "Misty" } }
local LAST = { Bass = { "engine", "cellar", "mole", "tractor", "whale", "boot", "tunnel" }, Lead = { "comet", "kite", "swallow", "laser", "siren", "arrow", "torch" }, Keys = { "parlour", "lantern", "postcard", "teacup", "ballroom", "window", "attic" }, Pluck = { "raindrop", "cricket", "marble", "needle", "acorn", "icicle", "pebble" },
  Pad = { "horizon", "cloud", "tide", "aurora", "meadow", "harbour", "valley" }, Rhythm = { "clockwork", "typewriter", "parade", "machine", "woodpecker", "dancer", "train" }, Strange = { "satellite", "jellyfish", "puppet", "mirror", "riddle", "octopus", "planet" },
  Gentle = { "curtain", "breeze", "pillow", "shade", "ribbon" }, Moving = { "river", "carousel", "pendulum", "flock", "windmill" }, Rhythmic = { "shutter", "ladder", "stairs", "gears", "fence" } }

local function sorted(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end
-- a throw ---------------------------------------------------------------------------------------------------------------
-- t: { kind = "synth" / "fx", mood, seeds = { part = number }, moods = { part = the mood it was thrown in } }
function D.throw(kind, mood, seed) local R = chance(seed) mood = mood ~= "Any" and mood or R.of(D.MOODS[kind]) local t = { kind = kind, mood = mood, seeds = {}, v = D.V } for _, p in ipairs(D.PARTS[kind]) do t.seeds[p] = math.floor(R.x() * 2147483000) end return t end
function D.mood(t, part) return t.moods and t.moods[part] or t.mood end
function D.pick(t, part) return chance(t.seeds[part]).pick(SUIT[t.kind][D.mood(t, part)][part]) end
-- the version of all rules in here. A throw kept in a Grid is only of use as long as the same numbers give the same Grid
-- 1: until 0.9.56, the filter was never a band pass. 2: it can be. A Grid keeps the version its colour die was thrown with
D.V = 2
function D.ok(t, kind) if type(t) ~= "table" or t.v ~= 1 and t.v ~= D.V or t.kind ~= kind or type(t.seeds) ~= "table" or not (SUIT[kind] or {})[t.mood] then return false end
  for _, p in ipairs(D.PARTS[kind]) do if type(t.seeds[p]) ~= "number" or not SUIT[kind][D.mood(t, p)] then return false end end return true end
-- throw again: old may be nil; only: this one die; keep: { part = true } stays. Another mood is for the dice that are thrown
function D.again(old, kind, mood, seed, only, keep) local t = D.throw(kind, mood, seed) t.v, t.moods = D.V, {} if not old then for _, p in ipairs(D.PARTS[kind]) do t.moods[p] = t.mood end return t end
  if only then t.mood = old.mood end if only and only ~= "colour" or not only and keep and keep.colour then t.v = old.v end
  if only and old.bare then t.bare = {} for p in pairs(old.bare) do if p ~= only then t.bare[p] = 1 end end end
  for i, p in ipairs(D.PARTS[kind]) do if only and p ~= only or not only and keep and keep[p] then if old.say and old.say[p] then t.say = t.say or {} t.say[p] = old.say[p] end t.seeds[p], t.moods[p] = old.seeds[p], D.mood(old, p) else t.moods[p] = t.mood
    if only then t.moods[p] = D.mood(old, p) local was = D.pick(old, p) for n = 1, 6 do if D.pick(t, p) ~= was then break end t.seeds[p] = (t.seeds[p] * 31 + n * 7919) % 2147483000 end end end end return t end
-- p, a new Grid: what was turned by hand in the parts that stay goes along. was: the Grid as the dice made it, now: as it is
function D.carry(p, was, now, stays) local a, b = {}, {} for _, m in ipairs(was.mods) do a[m.id] = m end for _, m in ipairs(now.mods) do b[m.id] = m end
  for _, m in ipairs(p.mods) do local o, n = a[m.id], b[m.id] if o and n and o.type == m.type and n.type == m.type and (m.id == "outp" or stays(m.id)) then
    for _, k in ipairs(LIB[m.type][m.v].knobs or {}) do local x, y = o.k[k[1]] or k[3], (n.k or {})[k[1]] if x and y and math.abs(x - y) > math.max(.006 * math.abs(x), (k[5] - k[4]) * 1e-4) then
      m.k[k[1]] = m.id == "outp" and k[1] == "vol" and math.max(k[4], math.min(k[5], (m.k.vol or 0) + y - x)) or y end end
    for k, v in pairs(n.set or {}) do local x = (o.set or {})[k] if x ~= nil and x ~= v then m.set[k] = v end end end end end
-- the Grid of a throw, and the part every module belongs to. Build (grid_wizard.lua) puts two more things in a throw: bare = { part = 1 }: that part is not in it
-- yet; say = { part = card }: D.push makes that card stronger, before the volume is worked out
D.push = nil
function D.build(t)
  local p, fx = { fmt = 1, engine = 1, mods = {}, cables = {}, fx = t.kind == "fx" and 1 or nil }, t.kind == "fx" local of, tags = {}, {}
  local q = { v = t.v or D.V, m = t.mood, fx = fx, gates = {}, goals = {}, byid = {}, off = {} } local short
  function q.wire(a, b) p.cables[#p.cables + 1] = a .. ">" .. b end
  function q.add(n, type, k, set) local m = { id = short .. n, type = type, v = VER[type] or 1, k = k or {}, set = set } p.mods[#p.mods + 1] = m q.byid[m.id] = m of[m.id] = q.part return m.id end
  function q.thru(id) q.wire(q.out, id .. ".in") q.out = id .. ".out" end
  function q.soft(id) q.thru(id) if q.r.yes(.6) then local f = q.add(2, "filter", { cut = q.r.log(q.m == "Bass" and 700 or 1800, q.m == "Bass" and 2500 or 7000), res = q.r.lin(.05, .3), mod = 0, key = fx and 0 or .4 }) q.sweep = f q.thru(f) end end -- (what makes it sharp gets a filter behind it, often)
  if fx then p.mods[1] = { id = "inp", type = "audioin", v = 2, k = {} } q.byid.inp = p.mods[1] q.out = "inp.out" end
  if not fx then p.poly = ({ Bass = 4, Pad = 6, Strange = 6 })[t.mood] or 8 end
  for _, part in ipairs(D.PARTS[t.kind]) do if not (t.bare and t.bare[part]) then local choice = D.pick(t, part) q.part, q.m, q.r, short = part, D.mood(t, part), chance(t.seeds[part]), "d" .. part:sub(1, 2) q.r.x()
    local F = part == "sound" and SOUND or part == "colour" and COLOUR or part == "shape" and (fx and FXSHAPE or SHAPE) or part == "move" and MOVE or SPACE
    if part == "shape" then local at = #p.cables F[choice](q) if not fx and (choice == "euclid" or choice == "steps") then q.beat = short .. "1." .. (choice == "steps" and "gate" or "out") end
    else local sort = F[choice](q) if sort then tags[#tags + 1] = part .. "." .. choice .. "." .. tostring(sort) end end tags[#tags + 1] = part .. "." .. choice end end
  local extra = 0 if t.say and D.push then extra = D.push(t, p, of) end -- (dB)
  q.m = t.mood for id in pairs(q.off) do local m = q.byid[id] if m.type == "adsr" then m.set = m.set or {} m.set.note = "off" end end
  if not fx and (t.mood == "Bass" or t.mood == "Lead") then local R = chance(t.seeds.sound + 7) if R.yes(.6) then p.mods[#p.mods + 1] = { id = "dsgl", type = "glide", v = 1, k = { time = R.log(30, 130) }, set = { mode = "legato" } } of.dsgl = "sound" end end
  tags[#tags + 1] = "mood." .. t.mood local db = extra + (GAIN[t.kind] and GAIN[t.kind].all or (fx and 0 or -9)) local nums = numbers(p, q) for _, g in ipairs(tags) do db = db + (GAIN[t.kind] and GAIN[t.kind][g] or 0) end for _, g in ipairs(sorted(nums)) do db = db + nums[g] * (GAIN[t.kind] and GAIN[t.kind]["n." .. g] or 0) end
  p.mods[#p.mods + 1] = { id = "outp", type = "out", v = 3, k = { vol = math.floor(math.max(-30, math.min(10, db)) * 2 + .5) / 2 } } q.wire(q.out, "outp.in")
  local R = chance(t.seeds.space + t.seeds.move) p.name = R.of(FIRST[D.pick(t, "space")]) .. " " .. R.of(LAST[t.mood]) return p, of, tags, nums
end
return D
end
