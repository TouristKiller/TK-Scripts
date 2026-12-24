-- TK Grid: the modules. Every module is text; the generator (grid_gen.lua) pastes it in cable order.
-- In the text:  S:x  a state of this module (per voice when the module runs per voice; kept from sample to sample)
--               I:x  what comes in at input x (0 without a cable)      K:x  knob x (smoothed)
--               G:x  a value all voices share, worked out in `tick`     t1..t9  scratch, valid inside this module only
-- `tf` is 1 once every 8 samples (the slow tick).  SR = the rate the patch runs at.
--               H:x  a state all voices share (kept from sample to sample, G: is not carried over at a cable change)
--               vc_key = which voice (effects: 0 left, 1 right)
--               C:ch  0 left, 1 right     L:x  the left side's state (in the right run)     O:x  the other side of input x
--               P:x  the parameter itself of a knob marked `out`; `block` = text that runs once per block
--               N:x  a part with states of its own (a shared function's instance, `nest` names them)
-- `opts` rows of choices, `togs` on/off keys (fields of `set`). `stereo(set)`: left and right differ from here on.
-- `voiced(set)`: runs per voice in a synth without any cable. mono = "poly": once after the voices, in an effect per channel.
-- RULES: a version that has been released is never edited. Another sound = a new version beside it.
--        Knobs are only ever appended.
local L = {}

local function def(type, v, d) L[type] = L[type] or {} d.type, d.v = type, v L[type][v] = d end
local LOG = function(mid) return ":log=" .. mid end

-- notes ---------------------------------------------------------------------------------------------------------
-- pitch in octaves from middle C, gate 0/1, vel 0..1. The voice frame fills vc_*.
def("note", 1, { name = "Note In", voice = true, ins = {}, outs = { "pitch", "gate", "vel" }, knobs = {},
  code = function() return [[
S:pitch = S:vc_pitch + bend;  S:gate = S:vc_gate;  S:vel = S:vc_vel;]] end })

-- sources -------------------------------------------------------------------------------------------------------
-- fm: linear, through zero (audio rate). pm: phase, in cycles (audio rate). pitch: octaves.
def("osc", 1, { name = "Oscillator", audio = true, ins = { "pitch", "fm", "pm", "pw" }, outs = { "out" },
  knobs = { { "tune", "Tune (st)", 0, -48, 48, .01 }, { "ratio", "Ratio", 1, .25, 16, .01, ":log=2" }, { "fm", "FM", 0, 0, 16, .001 }, { "pm", "PM", 0, 0, 4, .001 }, { "pw", "Pulse width", .5, .05, .95, .001 } },
  set = { wave = "saw" }, waves = { "sine", "tri", "saw", "pulse" },
  tick = [[G:oct = K:tune / 12;  G:base = 261.6255653 * K:ratio / SR;]],
  code = function(c)
    local s = {}
    local w = c.set.wave
    local slow = c.has("pitch") and not c.audio("pitch")
    s[#s + 1] = slow and "tf || S:inc == 0 ? S:inc = G:base * exp((I:pitch + G:oct) * 0.69314718056);"
      or "S:inc = G:base * exp((I:pitch + G:oct) * 0.69314718056);"
    if not c.has("pitch") then s[1] = "tf || S:inc == 0 ? S:inc = G:base * exp(G:oct * 0.69314718056);" end
    if c.has("fm") then
      s[#s + 1] = "t2 = S:inc * (1 + I:fm * K:fm);  S:ph += t2;  S:ph -= floor(S:ph);"
    else
      s[#s + 1] = "t2 = S:inc;  S:ph += t2;  S:ph >= 1 ? S:ph -= 1;"
    end
    if c.has("pm") then
      s[#s + 1] = "t1 = S:ph + I:pm * K:pm;  t1 -= floor(t1);"
      if w ~= "sine" then s[#s + 1] = "t2 = t1 - S:lp;  t2 -= floor(t2 + 0.5);  S:lp = t1;" end
    else
      s[#s + 1] = "t1 = S:ph;"
    end
    if w == "sine" then s[#s + 1] = "S:out = sin(t1 * 6.28318530718);"
    elseif w == "tri" then s[#s + 1] = "S:out = 1 - 4 * abs(t1 - 0.5);"
    else
      -- polyBLEP: the step is rounded off over two samples
      s[#s + 1] = "t3 = min(max(abs(t2), 0.000001), 0.5);"
      s[#s + 1] = "t4 = t1 < t3 ? ( t5 = t1 / t3 - 1;  -t5 * t5 ) : t1 > 1 - t3 ? ( t5 = (t1 - 1) / t3 + 1;  t5 * t5 ) : 0;"
      if w == "saw" then s[#s + 1] = "S:out = 2 * t1 - 1 - t4;"
      else
        s[#s + 1] = "t6 = min(max(K:pw + I:pw, 0.02), 0.98);  t7 = t1 - t6;  t7 < 0 ? t7 += 1;"
        s[#s + 1] = "t8 = t7 < t3 ? ( t5 = t7 / t3 - 1;  -t5 * t5 ) : t7 > 1 - t3 ? ( t5 = (t7 - 1) / t3 + 1;  t5 * t5 ) : 0;"
        s[#s + 1] = "S:out = (t1 < t6 ? 1 : -1) + t4 - t8;"
      end
    end
    return table.concat(s, "\n")
  end })

def("noise", 1, { name = "Noise", audio = true, ins = {}, outs = { "out" }, knobs = {},
  code = function() return "S:out = rand(2) - 1;" end })

-- with a cable at gate: starts again with every note, per voice. Without: one LFO for all.
def("lfo", 1, { name = "LFO", ins = { "gate", "rate" }, outs = { "out" },
  knobs = { { "rate", "Rate (Hz)", 4, .02, 40, .01, LOG(3) }, { "phase", "Phase", 0, 0, 1, .001 }, { "fade", "Fade in (ms)", 0, 0, 5000, 1 } },
  set = { wave = "sine" }, waves = { "sine", "tri", "saw", "square" },
  tick = [[G:inc = K:rate / SR;  G:fi = K:fade > 0 ? 1000 / (K:fade * SR) : 1;]],
  code = function(c)
    local w = c.set.wave
    local s = {}
    if c.has("gate") then s[#s + 1] = "I:gate > 0.5 && S:g <= 0.5 ? ( S:ph = 0;  S:f = 0; );  S:g = I:gate;" end
    s[#s + 1] = (c.has("rate") and "S:ph += G:inc * exp(I:rate * 0.69314718056);" or "S:ph += G:inc;") .. "  S:ph >= 1 ? S:ph -= 1;"
    s[#s + 1] = "S:f = min(S:f + G:fi, 1);  t1 = S:ph + K:phase;  t1 >= 1 ? t1 -= 1;"
    s[#s + 1] = "S:out = S:f * " .. (w == "sine" and "sin(t1 * 6.28318530718)" or w == "tri" and "(4 * abs(t1 - 0.5) - 1)" or w == "saw" and "(2 * t1 - 1)" or "(t1 < 0.5 ? 1 : -1)") .. ";"
    return table.concat(s, "\n")
  end })

-- attack straight, decay and release exponential (the knob = the time until -60 dB of the way)
def("adsr", 1, { name = "ADSR", ins = { "gate", "vel" }, outs = { "out" }, holds = "S:st > 0",
  knobs = { { "a", "Attack (ms)", 5, .1, 10000, .1, LOG(200) }, { "d", "Decay (ms)", 400, 1, 20000, 1, LOG(600) }, { "s", "Sustain", .6, 0, 1, .001 }, { "r", "Release (ms)", 300, 1, 20000, 1, LOG(600) } },
  tick = [[G:ai = 1000 / (K:a * SR);  G:dc = exp(-6907.76 / (K:d * SR));  G:rc = exp(-6907.76 / (K:r * SR));]],
  code = function(c) return [[
I:gate > 0.5 ? ( S:g <= 0.5 ? S:st = 1; ) : S:st > 0 ? S:st = 3;
S:g = I:gate;
S:st == 1 ? ( S:e += G:ai;  S:e >= 1 ? ( S:e = 1;  S:st = 2; ); )
: S:st == 2 ? ( S:e = K:s + (S:e - K:s) * G:dc; )
: S:st == 3 ? ( S:e *= G:rc;  S:e < 0.0002 ? ( S:e = 0;  S:st = 0; ); );
]] .. (c.has("vel") and "S:out = S:e * I:vel;" or "S:out = S:e;") end })

-- sound ---------------------------------------------------------------------------------------------------------
-- state variable filter (trapezoid), 12 dB/oct. mod in octaves times Mod. A cable from an audio-rate source
-- makes the generator work the cutoff out for every sample, a slow one every 8 samples.
local FKN = { { "cut", "Cutoff (Hz)", 1200, 20, 20000, 1, LOG(632.456) }, { "res", "Resonance", .2, 0, 1, .001 }, { "mod", "Mod (oct)", 3, -8, 8, .01 }, { "mod2", "Mod 2 (oct)", 0, -8, 8, .01 }, { "key", "Keytrack", 0, 0, 1, .01 } }
def("filter", 1, { name = "Filter", audio = true, ins = { "in", "mod", "mod2", "pitch" }, outs = { "out" }, knobs = FKN,
  set = { mode = "lp" }, modes = { "lp", "bp", "hp" },
  tick = [[G:lc = log(K:cut);  G:k = 2 - 1.95 * K:res;]],
  code = function(c)
    local m, x = c.set.mode, "G:lc"
    if c.has("mod") or c.has("mod2") or c.has("pitch") then
      local t = {}
      if c.has("mod") then t[#t + 1] = "I:mod * K:mod" end
      if c.has("mod2") then t[#t + 1] = "I:mod2 * K:mod2" end
      if c.has("pitch") then t[#t + 1] = "I:pitch * K:key" end
      x = "G:lc + (" .. table.concat(t, " + ") .. ") * 0.69314718056"
    end
    local fast = c.audio("mod") or c.audio("mod2") or c.audio("pitch")
    local co = "t1 = tan(3.14159265359 * min(max(exp(" .. x .. "), 16), SR * 0.45) / SR);\n  S:a1 = 1 / (1 + t1 * (t1 + G:k));  S:a2 = t1 * S:a1;  S:a3 = t1 * S:a2;"
    return (fast and co or "tf || S:a1 == 0 ? (\n  " .. co .. "\n);") .. "\n" .. [[
t2 = I:in;  t3 = t2 - S:s2;
t4 = S:a1 * S:s1 + S:a2 * t3;  t5 = S:s2 + S:a2 * S:s1 + S:a3 * t3;
S:s1 = 2 * t4 - S:s1;  S:s2 = 2 * t5 - S:s2;
S:out = ]] .. (m == "lp" and "t5" or m == "hp" and "t2 - G:k * t4 - t5" or "t4 * G:k") .. ";"
  end })

def("vca", 1, { name = "VCA", ins = { "in", "gain" }, outs = { "out" }, pass = { "in" },
  knobs = { { "level", "Level", 1, 0, 4, .001 } },
  code = function(c) return c.has("gain") and "S:out = I:in * I:gain * K:level;" or "S:out = I:in * K:level;" end })

def("mix", 1, { name = "Mix", ins = { "a", "b", "c", "d" }, outs = { "out" }, pass = { "a", "b", "c", "d" },
  knobs = { { "a", "Level A", .7, 0, 2, .001 }, { "b", "Level B", .7, 0, 2, .001 }, { "c", "Level C", .7, 0, 2, .001 }, { "d", "Level D", .7, 0, 2, .001 } },
  code = function(c)
    local t = {}
    for _, k in ipairs { "a", "b", "c", "d" } do if c.has(k) then t[#t + 1] = ("I:%s * K:%s"):format(k, k) end end
    return "S:out = " .. (#t > 0 and table.concat(t, " + ") or "0") .. ";"
  end })

def("drive", 1, { name = "Drive", audio = true, ins = { "in" }, outs = { "out" }, knobs = { { "db", "Drive (dB)", 6, 0, 36, .1 } },
  tick = [[G:g = 10 ^ (K:db / 20);  G:q = 1 / sqrt(G:g);]],
  code = function() return "t1 = min(max(I:in * G:g, -3), 3);  S:out = t1 * (27 + t1 * t1) / (27 + 9 * t1 * t1) * G:q;" end })

-- after the voices ----------------------------------------------------------------------------------------------
def("delay", 1, { name = "Delay", mono = true, audio = true, ins = { "in", "mod" }, outs = { "out" }, mem = 196608,
  knobs = { { "ms", "Time (ms)", 250, .1, 2000, .01, LOG(300) }, { "mod", "Mod (ms)", 0, 0, 20, .001 } },
  code = function(c) return [[
S:d += (min(max(K:ms, 0.1), 2000) * 0.001 * SR - S:d) * (S:d == 0 ? 1 : 0.0003);
t1 = max(S:d]] .. (c.has("mod") and " + I:mod * K:mod * 0.001 * SR" or "") .. [[, 1);  t2 = floor(t1);  t3 = t1 - t2;
M:buf[S:w] = I:in;
t4 = S:w - t2;  t4 < 0 ? t4 += M:len;  t5 = t4 - 1;  t5 < 0 ? t5 += M:len;
S:out = M:buf[t4] + (M:buf[t5] - M:buf[t4]) * t3;
S:w += 1;  S:w >= M:len ? S:w = 0;]] end })

def("audioin", 1, { name = "Audio In", audio = true, ins = {}, outs = { "l", "r" }, knobs = {},
  code = function() return "S:l = in_l;  S:r = in_r;" end })

def("out", 1, { name = "Out", mono = true, audio = true, ins = { "l", "r" }, outs = {}, knobs = { { "vol", "Volume (dB)", -9, -60, 12, .1 } },
  tick = [[G:g = 10 ^ (K:vol / 20);]],
  code = function(c) return "out_l += I:l * G:g;  out_r += " .. (c.has("r") and "I:r" or "I:l") .. " * G:g;" end })

-- effects (FX Grid) -----------------------------------------------------------------------------------------------
-- A patch with fx = 1 runs every module behind an Audio In twice, once for left and once for right, so one cable
-- carries stereo. `chan` = always per channel. vc_key is the channel there: 0 left, 1 right.
def("audioin", 2, { name = "Audio In", chan = true, audio = true, ins = {}, outs = { "out" }, knobs = { { "gain", "Gain (dB)", 0, -24, 24, .1 } },
  tick = [[G:g = 10 ^ (K:gain / 20);]], code = function() return "S:out = (S:vc_key < 0.5 ? in_l : in_r) * G:g;" end })

def("out", 2, { name = "Out", chan = true, audio = true, ins = { "in" }, outs = {}, knobs = { { "vol", "Volume (dB)", 0, -60, 12, .1 } },
  tick = [[G:g = 10 ^ (K:vol / 20);]],
  code = function() return "S:vc_key < 0.5 ? ( out_l += I:in * G:g; ) : ( out_r += I:in * G:g; );" end })

-- what the other channel had one sample ago: ping-pong and widening
def("cross", 1, { name = "Cross L/R", chan = true, audio = true, ins = { "in" }, outs = { "out" }, knobs = { { "amt", "Amount", 1, 0, 1, .001 } },
  code = function() return [[
S:vc_key < 0.5 ? ( t1 = H:r;  H:pl = H:l;  H:l = I:in; ) : ( t1 = H:pl;  H:r = I:in; );
S:out = I:in + (t1 - I:in) * K:amt;]] end })

-- Delay with a line for each channel (or voice)
def("delay", 2, { name = "Delay", audio = true, ins = { "in", "mod", "fb" }, outs = { "out" }, mem = 196608,
  knobs = { { "ms", "Time (ms)", 350, .1, 2000, .01, LOG(300) }, { "mod", "Mod (ms)", 1, 0, 20, .001 }, { "fb", "Feedback", .4, 0, 1, .001 }, { "spread", "Right time (%)", 100, 25, 100, .1 } },
  code = function(c) return [[
t9 = min(max(K:ms, 0.1), 2000) * 0.001 * SR]] .. (c.fx and " * (S:vc_key < 0.5 ? 1 : K:spread * 0.01)" or "") .. [[;
S:d += (t9 - S:d) * (S:d == 0 ? 1 : 0.0003);
t1 = max(S:d]] .. (c.has("mod") and " + I:mod * K:mod * 0.001 * SR" or "") .. [[, 1);  t2 = floor(t1);  t3 = t1 - t2;
t4 = S:w - t2;  t4 < 0 ? t4 += M:len;  t5 = t4 - 1;  t5 < 0 ? t5 += M:len;
t6 = M:buf[t4] + (M:buf[t5] - M:buf[t4]) * t3;
]] .. (c.has("fb") and "t7 = I:in + I:fb * K:fb;" or "t7 = I:in + t6 * K:fb;") .. [[
M:buf[S:w] = min(max(t7, -8), 8);
S:out = t6;
S:w += 1;  S:w >= M:len ? S:w = 0;]] end })

-- a short delay that turns the phase: one after another a phaser, long ones a diffuser
def("allpass", 1, { name = "All-pass", audio = true, ins = { "in", "mod" }, outs = { "out" }, mem = 24000,
  knobs = { { "ms", "Time (ms)", 12, .02, 100, .001, LOG(10) }, { "amt", "Amount", .6, -.95, .95, .001 }, { "mod", "Mod (oct)", 0, -4, 4, .001 } },
  tick = [[G:t = K:ms * 0.001 * SR;]],
  code = function(c) return "t1 = min(max(G:t" .. (c.has("mod") and " * exp(I:mod * K:mod * 0.69314718056)" or "") .. ", 1), M:len - 4);" .. [[
  t2 = floor(t1);  t3 = t1 - t2;
t4 = S:w - t2;  t4 < 0 ? t4 += M:len;  t5 = t4 - 1;  t5 < 0 ? t5 += M:len;
t6 = M:buf[t4] + (M:buf[t5] - M:buf[t4]) * t3;
t7 = I:in - t6 * K:amt;  M:buf[S:w] = t7;  S:out = t6 + t7 * K:amt;
S:w += 1;  S:w >= M:len ? S:w = 0;]] end })

def("crush", 1, { name = "Crush", audio = true, ins = { "in", "mod" }, outs = { "out" },
  knobs = { { "rate", "Rate (Hz)", 8000, 100, 48000, 1, LOG(4000) }, { "bits", "Bits", 12, 1, 16, .01 }, { "mod", "Mod (oct)", 0, -6, 6, .01 } },
  tick = [[G:i = K:rate / SR;  G:q = 2 ^ (K:bits - 1);]],
  code = function(c) return "S:ph += G:i" .. (c.has("mod") and " * exp(I:mod * K:mod * 0.69314718056)" or "") .. ";\nS:ph >= 1 ? ( S:ph -= floor(S:ph);  S:h = floor(I:in * G:q + 0.5) / G:q; );\nS:out = S:h;" end })

-- dry/wet: `mod` moves the balance
def("blend", 1, { name = "Dry / Wet", ins = { "dry", "wet", "mod" }, outs = { "out" }, pass = { "dry", "wet" }, knobs = { { "mix", "Mix", .35, 0, 1, .001 }, { "mod", "Mod", 0, -1, 1, .001 } },
  code = function(c) return "t1 = " .. (c.has("mod") and "min(max(K:mix + I:mod * K:mod, 0), 1)" or "K:mix") .. ";  S:out = I:dry * (1 - t1) + I:wet * t1;" end })

-- level of the sound, 0..1 and up
def("follow", 1, { name = "Follower", ins = { "in" }, outs = { "out" }, knobs = { { "gain", "Gain (dB)", 6, -24, 48, .1 }, { "a", "Attack (ms)", 5, .1, 500, .1, LOG(30) }, { "r", "Release (ms)", 120, 1, 3000, 1, LOG(200) } },
  tick = [[G:g = 10 ^ (K:gain / 20);  G:a = 1 - exp(-1000 / (K:a * SR));  G:r = 1 - exp(-1000 / (K:r * SR));]],
  code = function() return "t1 = min(abs(I:in) * G:g, 4);  S:e += (t1 - S:e) * (t1 > S:e ? G:a : G:r);  S:out = S:e;" end })

-- LFO with the right channel later in its turn
def("lfo", 2, { name = "LFO", chan = true, ins = { "gate", "rate" }, outs = { "out" },
  knobs = { { "rate", "Rate (Hz)", 1, .02, 40, .01, LOG(3) }, { "phase", "Phase", 0, 0, 1, .001 }, { "fade", "Fade in (ms)", 0, 0, 5000, 1 }, { "stereo", "Right phase", 0, 0, 1, .001 } },
  set = { wave = "sine" }, waves = { "sine", "tri", "saw", "square" }, tick = L.lfo[1].tick,
  code = function(c) return (L.lfo[1].code(c):gsub("t1 = S:ph %+ K:phase;  t1 >= 1 %? t1 %-= 1;", c.fx and "t1 = S:ph + K:phase + S:vc_key * K:stereo;  t1 -= floor(t1);" or "%0")) end })

-- a new value at every turn, `glide` = how much of the turn it takes to get there
def("random", 1, { name = "Random", chan = true, ins = { "rate" }, outs = { "out" }, knobs = { { "rate", "Rate (Hz)", 4, .05, 100, .01, LOG(6) }, { "glide", "Glide", 0, 0, 1, .001 } },
  tick = [[G:i = K:rate / SR;]],
  code = function(c) return "S:ph += G:i" .. (c.has("rate") and " * exp(I:rate * 0.69314718056)" or "") .. ";\nS:ph >= 1 || S:on == 0 ? ( S:ph -= floor(S:ph);  S:a = S:b;  S:b = rand(2) - 1;  S:on = 1; );\nS:out = K:glide > 0.001 ? S:a + (S:b - S:a) * min(S:ph / K:glide, 1) : S:b;" end })

-- in * amount + offset; without a cable a fixed value
def("scale", 1, { name = "Scale", ins = { "in" }, outs = { "out" }, pass = { "in" }, knobs = { { "amt", "Amount", 1, -4, 4, .001 }, { "add", "Offset", 0, -4, 4, .001 } },
  code = function() return "S:out = I:in * K:amt + K:add;" end })

def("tone", 1, { name = "Tone", audio = true, ins = { "fm" }, outs = { "out" }, knobs = { { "hz", "Frequency (Hz)", 220, .1, 12000, .01, LOG(400) }, { "fm", "FM (oct)", 0, -6, 6, .01 } },
  code = function(c) return "S:ph += K:hz / SR" .. (c.has("fm") and " * exp(I:fm * K:fm * 0.69314718056)" or "") .. ";  S:ph -= floor(S:ph);  S:out = sin(S:ph * 6.28318530718);" end })

-- Poly Grid -------------------------------------------------------------------------------------------------------
-- Notes reach a module without a cable where its KEYS / NOTE key is on (`voiced`). STEREO makes left and right differ;
-- everything behind it is then worked out twice.
local function on(k) return function(set) return set[k] == "on" end end
local NOTE = "(S:vc_pitch + bend)"
-- An effect hears one note at a time, the same for left and right. `note` and `key` keys count there too; modules that were in
-- effects before that have a key of their own, off at first: `fxn` (`togs` marked fx = true are only shown in an effect).
-- With it on the notes also come in at gate, if the module has one.
local function hears(c, k) return (c.fx or c.voice) and c.set[k] == "on" end
local function fxn(name, tip) return { "fxn", name, tip, fx = true } end

def("note", 2, { name = "Note In", voice = true, hears = function() return true end, ins = {}, outs = { "pitch", "gate", "vel", "wheel", "touch" }, knobs = {},
  code = function() return "S:pitch = " .. NOTE .. ";  S:gate = S:vc_gate;  S:vel = S:vc_vel;  S:wheel = wheel;  S:touch = touch;" end })

def("osc", 2, { name = "Oscillator", audio = true, ins = { "pitch", "fm", "pm", "pw" }, outs = { "out" },
  knobs = { { "tune", "Tune (st)", 0, -48, 48, .01 }, { "ratio", "Ratio", 1, .25, 16, .01, ":log=2" }, { "fm", "FM", 0, 0, 16, .001 }, { "pm", "PM", 0, 0, 4, .001 }, { "pw", "Pulse width", .5, .05, .95, .001 }, { "det", "Stereo (Hz)", .6, 0, 20, .001 } },
  set = { wave = "saw", key = "on", free = "on", stereo = "off" }, opts = { { "wave", { "sine", "tri", "saw", "pulse" } } },
  togs = { { "key", "KEYS", "Follows the notes, without a cable" }, { "free", "FREE", "On: starts anywhere in its wave. Off: every note starts the same", synth = true }, { "stereo", "STEREO", "Left a little higher, right a little lower (knob Stereo)" } },
  hears = on "key", fxchan = on "stereo", voiced = on "key", stereo = on "stereo", tick = L.osc[1].tick,
  code = function(c)
    local t = {} if hears(c, "key") then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    local s = "S:inc = G:base * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056)" .. (not c.fx and c.set.stereo == "on" and (c.right and " - K:det / SR" or " + K:det / SR") or c.fx and c.set.stereo == "on" and " + (1 - 2 * C:ch) * K:det / SR" or "") .. ";"
    if not c.audio("pitch") then s = "tf || S:inc == 0 ? ( " .. s .. " );" end
    if c.voice and not c.fx and c.set.free == "on" then s = "S:on == 0 ? ( S:on = 1;  S:ph = rand(1); );\n" .. s end
    return s .. "\n" .. L.osc[1].code(c):gsub("^[^\n]*\n", "", 1)
  end })

def("noise", 2, { name = "Noise", audio = true, ins = {}, outs = { "out" }, knobs = { { "level", "Level", 1, 0, 1, .001 } }, chan = true,
  set = { stereo = "off" }, togs = { { "stereo", "STEREO", "Left and right each their own noise", synth = true } }, stereo = on "stereo",
  code = function() return "S:out = (rand(2) - 1) * K:level;" end })

def("lfo", 3, { name = "LFO", chan = true, ins = { "gate", "rate" }, outs = { "out" }, knobs = L.lfo[2].knobs,
  set = { wave = "sine", note = "on", stereo = "off" }, opts = { { "wave", { "sine", "tri", "saw", "square" } } },
  togs = { { "note", "NOTE", "On: every note its own LFO from the start. Off: one for all", synth = true }, { "stereo", "STEREO", "Right later than left (knob Right phase)", synth = true } },
  voiced = on "note", stereo = on "stereo", tick = L.lfo[1].tick,
  code = function(c) local right = c.fx or c.two and c.set.stereo == "on" return (L.lfo[1].code(c):gsub("t1 = S:ph %+ K:phase;  t1 >= 1 %? t1 %-= 1;", right and "t1 = S:ph + K:phase + C:ch * K:stereo;  t1 -= floor(t1);" or "%0")) end })

-- the same waves, clock, tilt, curve, swing, delay and fade as TK Bit LFO. S:ph counts whole turns. In note values it stands where
-- the song is while that plays, unless it belongs to a note or something is plugged into gate or rate.
-- Random is worked out from the number of the turn: left and right agree, and a song gives the same every time.
local function lfo_note(c) return c.voice and not c.fx and c.set.note == "on" end
local function lfo_beats(set) if set.clock == "hz" then return end
  return (set.clock == "bar" and "(ts_num * 4 / max(ts_denom, 1))" or ("%.10g"):format(4 / tonumber(set.clock:sub(3)))) .. (set.feel == "dotted" and " * 1.5" or set.feel == "triplet" and " / 1.5" or "") end
local function lfo_lock(c) return c.set.clock ~= "hz" and not lfo_note(c) and not c.has("gate") and not c.has("rate") and not c.moved("rate") end
local function lfo_inc(c) local b = lfo_beats(c.set) return "G:inc = K:rate" .. (b and " * tempo / (60 * " .. b .. ")" or "") .. " / SR;" end
def("lfo", 4, { name = "LFO", chan = true, ins = { "gate", "rate", "phase" }, outs = { "out" },
  knobs = { { "rate", "Rate", 1, .02, 40, .01, LOG(1) }, { "phase", "Phase", 0, 0, 1, .001 }, { "fade", "Fade in (ms)", 0, 0, 5000, 1 }, { "stereo", "Right phase", 0, 0, 1, .001 },
    { "tilt", "Tilt", 0, -1, 1, .01 }, { "curve", "Curve", 0, -1, 1, .01 }, { "delay", "Delay (ms)", 0, 0, 5000, 1 }, { "swing", "Swing", 0, -1, 1, .01 } },
  set = { wave = "sine", clock = "hz", feel = "straight", note = "on", stereo = "off", bi = "on" },
  opts = { { "wave", { "sine", "tri", "saw", "rsaw", "square", "rsquare", "random" } }, { "clock", { "hz", "bar", "1/2", "1/4", "1/8", "1/16", "1/32" } }, { "feel", { "straight", "dotted", "triplet" }, when = function(set) return set.clock ~= "hz" end } },
  togs = { { "note", "NOTE", "On: every note its own LFO from the start. Off: one for all; in note values it follows the song", synth = true }, { "stereo", "STEREO", "Right later than left (knob Right phase)", synth = true }, { "bi", "+ / -", "On: moves down and up. Off: only up" }, fxn("NOTE", "Starts again with every note") },
  hears = on "fxn", voiced = on "note", stereo = on "stereo",
  tick = function(c) return lfo_inc(c) .. "  G:dl = K:delay * 0.001 * SR;  G:fi = K:fade > 0 ? 1000 / (K:fade * SR) : 1;  G:tm = 0.5 + 0.49 * K:tilt;" end,
  block = function(c) return c.set.clock ~= "hz" and lfo_inc(c) .. (lfo_lock(c) and "\nH:bk += 1;  H:bt = (play_state & 1) ? beat_position * K:rate / (" .. lfo_beats(c.set) .. ") : -1;" or "") end,
  code = function(c)
    local w, s, note = c.set.wave, {}, lfo_note(c) local function add(x) s[#s + 1] = x end
    if note and w == "random" and not c.right then add "S:sd == 0 ? S:sd = 1 + rand(1000);" end
    if c.has("gate") then add "I:gate > 0.5 && S:g <= 0.5 ? ( S:ph = S:w = 0;  S:sd += 1; );  S:g = I:gate;" end
    if lfo_lock(c) then add "S:sk != H:bk ? ( S:sk = H:bk;  H:bt >= 0 ? S:ph = H:bt; );" end
    add "t1 = S:ph;"
    if c.set.clock ~= "hz" then add "abs(K:swing) > 0.001 ? ( t2 = 2 * floor(t1 * 0.5);  t1 -= t2;  t3 = 1 + 0.5 * K:swing;  t1 = t2 + (t1 < t3 ? t1 / t3 : 1 + (t1 - t3) / (2 - t3)); );" end
    add("t1 += K:phase" .. (c.has("phase") and " + I:phase" or "") .. ((c.fx or c.two and c.set.stereo == "on") and " + C:ch * K:stereo" or "") .. ";")
    if w == "random" then
      local seed = 0 for i = 1, #c.id do seed = (seed * 31 + c.id:byte(i)) % 997 end
      add(("t1 = sin((floor(t1) + %d) * 12.9898 + %s * 78.233) * 43758.5453;  t1 -= floor(t1);"):format(seed, c.right and "L:sd" or "S:sd"))
    else
      add("t1 -= floor(t1);")
      if w == "sine" then add "abs(K:tilt) > 0.001 ? ( t1 += 0.25;  t1 >= 1 ? t1 -= 1;  t1 = (t1 < G:tm ? 0.5 * t1 / G:tm : 0.5 + 0.5 * (t1 - G:tm) / (1 - G:tm)) - 0.25; );\nt1 = 0.5 + 0.5 * sin(t1 * 6.28318530718);"
      else add("abs(K:tilt) > 0.001 ? t1 = t1 < G:tm ? 0.5 * t1 / G:tm : 0.5 + 0.5 * (t1 - G:tm) / (1 - G:tm);")
        if w ~= "saw" then add("t1 = " .. ({ tri = "t1 < 0.5 ? 2 * t1 : 2 - 2 * t1", rsaw = "1 - t1", square = "t1 < 0.5 ? 1 : 0", rsquare = "t1 < 0.5 ? 0 : 1" })[w] .. ";") end end
    end
    add "K:curve > 0.001 ? t1 = t1 ^ (1 + 3 * K:curve) : K:curve < -0.001 ? t1 = 1 - (1 - t1) ^ (1 - 3 * K:curve);"
    add("S:out = " .. (c.set.bi == "on" and "(2 * t1 - 1)" or "t1") .. " * (S:w < G:dl ? 0 : min((S:w - G:dl + 1) * G:fi, 1));")
    local go = "S:ph += G:inc" .. (c.has("rate") and " * exp(I:rate * 0.69314718056)" or "") .. ";"
    add(((note or c.has("gate")) and "S:w >= G:dl ? " or "") .. go .. "  S:w += 1;")
    return table.concat(s, "\n")
  end })

def("random", 2, { name = "Random", chan = true, ins = { "rate" }, outs = { "out" }, knobs = L.random[1].knobs, tick = L.random[1].tick, hears = on "fxn",
  code = function(c) return (c.fx and c.set.fxn == "on" and "S:vc_gate > 0.5 && S:g <= 0.5 ? S:ph = S:on = 0;  S:g = S:vc_gate;\n" or "") .. L.random[1].code(c) end,
  set = { note = "on", stereo = "off" }, togs = { { "note", "NOTE", "On: every note its own, new at its start. Off: one for all", synth = true }, { "stereo", "STEREO", "Left and right each their own", synth = true }, fxn("NOTE", "A new value with every note too") },
  voiced = on "note", stereo = on "stereo" })

-- envelope with its own amplifier: sound at in comes out at out, as loud as the envelope
def("adsr", 2, { name = "ADSR", ins = { "in", "gate" }, outs = { "out", "env" }, pass = { "in" }, slow = { env = true }, same = { env = true }, holds = "S:st > 0",
  knobs = { { "a", "Attack (ms)", 5, .1, 10000, .1, LOG(200) }, { "d", "Decay (ms)", 400, 1, 20000, 1, LOG(600) }, { "s", "Sustain", .6, 0, 1, .001 }, { "r", "Release (ms)", 300, 1, 20000, 1, LOG(600) }, { "vel", "Velocity", .6, 0, 1, .001 } },
  set = { note = "on" }, togs = { { "note", "NOTE", "Starts with every note, without a cable" } }, hears = on "note", voiced = on "note", tick = L.adsr[1].tick,
  code = function(c)
    if c.right then return "S:out = I:in * L:env;" end
    local n = c.voice and not c.fx or c.fx and c.set.note == "on"
    local g = n and c.set.note == "on" and (c.has("gate") and "max(S:vc_gate, I:gate)" or "S:vc_gate") or "I:gate"
    return "t1 = " .. g .. ";\n" .. L.adsr[1].code { has = function() return false end }:gsub("I:gate", "t1"):gsub("S:out = S:e;", n and "S:env = S:e * (1 - K:vel + K:vel * S:vc_vel);" or "S:env = S:e;") .. "\nS:out = " .. (c.has("in") and "I:in * S:env" or "S:env") .. ";"
  end })

-- Clean = the filter of version 1; Ladder and MS-20 as in Bit Filter
def("filter", 2, { name = "Filter", audio = true, ins = { "in", "mod", "mod2" }, outs = { "out" }, lib = "models",
  knobs = { { "cut", "Cutoff (Hz)", 1200, 20, 20000, 1, LOG(632.456) }, { "res", "Resonance", .2, 0, 1, .001 }, { "drive", "Drive (dB)", 0, 0, 36, .1 }, { "mod", "Mod (oct)", 3, -8, 8, .01 }, { "mod2", "Mod 2 (oct)", 0, -8, 8, .01 }, { "key", "Keytrack", 0, 0, 1, .01, synth = true } },
  set = { model = "clean", mode = "lp", slope = "off" }, opts = { { "model", { "clean", "ladder", "ms20" } }, { "mode", { "lp", "bp", "hp" } } },
  togs = { { "slope", "24 dB", "On: 24 dB per octave. Off: 12", when = function(set) return set.model ~= "ms20" end }, fxn("KEYS", "The cutoff follows the notes (knob Keytrack)") }, hears = on "fxn",
  nest = { f = { "y1", "y2", "y3", "y4", "s1", "s2", "s3", "s4", "o1", "o2", "o3", "o4" } },
  tick = [[G:lc = log(K:cut);  G:dr = 10 ^ (K:drive / 20);  G:q = 1 / G:dr;  G:da = min(K:drive / 6, 1);]],
  code = function(c)
    local m, md, st = c.set.mode, c.set.model, c.set.slope == "on"
    local t = {}
    if c.has("mod") then t[#t + 1] = "I:mod * K:mod" end if c.has("mod2") then t[#t + 1] = "I:mod2 * K:mod2" end
    if c.voice and not c.fx or c.fx and c.set.fxn == "on" then t[#t + 1] = NOTE .. " * K:key" end
    local g = "t1 = tan(3.14159265359 * min(max(exp(G:lc" .. (#t > 0 and " + (" .. table.concat(t, " + ") .. ") * 0.69314718056" or "") .. "), 16), SR * 0.45) / SR);"
    local fast = c.audio("mod") or c.audio("mod2")
    local function slow(x) return fast and g .. "  " .. x or "tf || S:go == 0 ? ( S:go = 1;  " .. g .. "  " .. x .. " );" end
    if md == "clean" then
      local function svf(n) return ([[
t3 = t2 - S:s2;  t4 = S:a1 * S:s1 + S:a2 * t3;  t5 = S:s2 + S:a2 * S:s1 + S:a3 * t3;
S:s1 = 2 * t4 - S:s1;  S:s2 = 2 * t5 - S:s2;  t2 = ]]):gsub("S:s([12])", "S:s" .. n .. "%1") .. (m == "lp" and "t5" or m == "hp" and "t2 - t6 * t4 - t5" or "t4 * t6") .. ";\n" end
      return slow("t6 = 2 - 1.95 * K:res;  S:a1 = 1 / (1 + t1 * (t1 + t6));  S:a2 = t1 * S:a1;  S:a3 = t1 * S:a2;") ..
        "\nt6 = 2 - 1.95 * K:res;  t2 = I:in;  G:da > 0 ? t2 += (ml_th(t2 * G:dr) / sqrt(G:dr) - t2) * G:da;\n" .. svf("a") .. (st and svf("b") or "") .. "S:out = t2;"
    elseif md == "ladder" then
      local mix = m == "lp" and (st and "N:f.y4" or "N:f.y2") or m == "bp" and (st and "4 * N:f.y2 - 8 * N:f.y3 + 4 * N:f.y4" or "2 * (N:f.y1 - N:f.y2)")
        or "t2 - t3 * N:f.y4 " .. (st and "- 4 * N:f.y1 + 6 * N:f.y2 - 4 * N:f.y3 + N:f.y4" or "- 2 * N:f.y1 + N:f.y2")
      return slow("S:g = t1;") .. "\nt2 = I:in * G:dr;  t3 = 4.4 * K:res;  N:f.ld_step(t2, S:g, t3);\nS:out = (" .. mix .. ") * G:q;"
    end
    return slow("S:g = t1;") .. ("\nS:out = N:f.ms_step(I:in * G:dr * 2.5, S:g, 0.54945 * K:res, %d, %d, %d) * G:q * %s;"):format(m == "lp" and 1 or 0, m == "hp" and 1 or 0, m == "bp" and 1 or 0, m == "bp" and "0.8" or "0.4")
  end })

def("pan", 1, { name = "Pan", chan = true, ins = { "in", "mod" }, outs = { "out" }, pass = { "in" }, knobs = { { "pan", "Pan", 0, -1, 1, .001 }, { "mod", "Mod", .5, -1, 1, .001 } }, stereo = function() return true end,
  code = function(c) return "t1 = min(max(K:pan" .. (c.has("mod") and " + I:mod * K:mod" or "") .. ", -1), 1);  S:out = I:in * min(1 + (C:ch * 2 - 1) * t1, 1);" end })

def("join", 1, { name = "Left + Right", chan = true, ins = { "l", "r" }, outs = { "out" }, pass = { "l", "r" }, knobs = {}, stereo = function() return true end,
  code = function() return "S:out = C:ch < 0.5 ? I:l : I:r;" end })

-- once, after the voices, so an echo goes on when the note is gone
local always = function() return true end
def("delay", 3, { name = "Delay", mono = "poly", audio = true, ins = { "in", "mod", "fb" }, outs = { "out" }, mem = 196608, knobs = L.delay[2].knobs, stereo = always,
  code = function(c) return (L.delay[2].code { fx = true, has = c.has }:gsub("S:vc_key", "C:ch")) end })
def("allpass", 2, { name = "All-pass", mono = "poly", audio = true, ins = L.allpass[1].ins, outs = L.allpass[1].outs, mem = 24000, knobs = L.allpass[1].knobs, tick = L.allpass[1].tick, code = L.allpass[1].code })

def("out", 3, { name = "Out", chan = true, mono = "poly", audio = true, ins = { "in" }, outs = {}, knobs = { { "vol", "Volume (dB)", 0, -60, 12, .1 } }, tick = [[G:g = 10 ^ (K:vol / 20);]],
  code = function(c) if c.fx then return "C:ch < 0.5 ? ( out_l += I:in * G:g; ) : ( out_r += I:in * G:g; );" end
    return c.right and "out_r += I:in * G:g;" or c.two and "out_l += I:in * G:g;" or "t1 = I:in * G:g;  out_l += t1;  out_r += t1;" end })

-- a signal as a parameter of the plug-in, once per block: REAPER's parameter link takes it to a knob of any plug-in on
-- the track (the window makes the links). -1..1 becomes 0..1, so 0.5 = no movement. Of a synth the newest note counts,
-- of an effect the left side.
def("modout", 1, { name = "Modulator Out", ins = { "in" }, outs = {}, knobs = { { "val", "Output", .5, 0, 1, .0001, out = true }, { "lag", "Smooth (ms)", 10, 0, 1000, 1 } },
  code = function(c) if c.right then return "0;" end return (not c.voice and "" or c.fx and "S:vc_key < 0.5 ? " or "S:vc_key == lastv ? ") .. "H:v = I:in;" end,
  block = [[H:o += (H:v - H:o) * (K:lag < 1 ? 1 : 1 - exp(-samplesblock / (K:lag * 0.001 * srate)));
P:val = min(max(H:o * 0.5 + 0.5, 0), 1);  sliderchange(P:val);]] })

-- plays a file. The place is in frames of the file; the right side reads where the left side is, unless something that
-- moves it differs left and right. In an effect it starts by itself, or with every gate.
def("sampler", 1, { name = "Sampler", audio = true, chan = true, lib = "sampler", file = "file", ins = { "pitch", "gate", "start" }, outs = { "out" },
  knobs = { { "tune", "Tune (st)", 0, -48, 48, .01 }, { "root", "Root (note)", 60, 0, 127, 1, synth = true }, { "smod", "Start mod", 1, -1, 1, .001 }, { "start", "Start", 0, 0, 1, .00001 }, { "stop", "End", 1, 0, 1, .00001 }, { "ls", "Loop start", 0, 0, 1, .00001 }, { "xf", "Crossfade (ms)", 0, 0, 2000, .1, LOG(100) } },
  set = { file = "", loop = "off", key = "on", shot = "off", rev = "off", stereo = "on" }, opts = { { "loop", { "off", "on", "ping" } } },
  togs = { { "key", "KEYS", "Follows the pitch of the notes; Root plays it as it is. Off: every note the same pitch", synth = true }, { "shot", "SHOT", "One shot: plays to its end when the note is let go (not in a loop, and not through an ADSR)", synth = true }, { "rev", "REV", "Backwards" }, { "stereo", "ST", "Left and right as in the file. Off: both together in the middle" , synth = true }, fxn("NOTES", "Starts with every note and follows its pitch; Root plays it as it is") }, hears = on "fxn",
  voiced = always, stereo = on "stereo", holds = function(set) return set.shot == "on" and set.loop == "off" and "S:go == 1" end,
  tick = [[G:n = F:hd[0];  G:a = floor(min(K:start, K:stop) * G:n);  G:b = max(floor(max(K:start, K:stop) * G:n + 0.5), min(G:a + 2, G:n));
G:ls = min(max(floor(K:ls * G:n + 0.5), 0), max(G:b - 8, 0));  G:xf = min(min(K:xf * 0.001 * F:hd[2], G:ls), G:b - G:ls);  G:xf < 1 ? G:xf = 0;
G:oct = K:tune / 12;  G:r = F:hd[2] / SR;  G:f = 1000 / F:hd[2];]],
  -- (an effect without a gate: from the start at every Play)
  block = function(c) return c.fx and not c.has("gate") and "(play_state & 1) && !H:playing ? H:plays += 1;  H:playing = play_state & 1;" end,
  code = function(c)
    local s = c.set local back, lp = s.rev == "on", s.loop == "on" and 1 or s.loop == "ping" and 2 or 0
    local get = ("sm_get(F:hd, %s, %%s:rp, %%s:lv, %d, %%s:lp, G:ls, G:b, %s) * %%s:g"):format(c.fx and "C:ch" or c.two and s.stereo == "on" and "C:ch" or "2", lp, lp == 1 and "G:xf" or "0")
    if c.right and not (c.st "pitch" or c.st "gate" or c.st "start") then return "S:out = " .. get:gsub("%%s", "L") .. ";" end
    local t = {} if c.voice and not c.fx and s.key == "on" or c.fx and s.fxn == "on" then t[1] = "S:vc_pitch + bend + (60 - K:root) / 12" end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    local o = {} local function w(x) o[#o + 1] = x end
    local begin = "( S:go = 1;  S:lp = 0;  S:fi = 0;  S:dir = " .. (back and "-1" or "1") .. ";  t1 = G:a" .. (c.has("start") and " + I:start * K:smod * G:n;  t1 = min(max(floor(t1), 0), G:b - 2)" or "") .. ";  S:lo = t1;  S:pos = " .. (back and "G:b - 1" or "t1") .. ";  t1 " .. (back and "= G:b < G:n" or "> 0") .. " ? 0 : S:fi = 1; )"
    if c.has("gate") then w("t2 = I:gate > 0.5;  t2 && !S:was ? S:go = 0;  S:was = t2;") if c.fx then w("S:go == 0 && !t2 ? S:go = 2;") end end
    if c.fx and not c.has("gate") then w("S:seen != H:plays ? ( S:seen = H:plays;  S:go = 0; );") end
    w("S:go == 0 ? " .. begin .. ";")
    w((c.audio("pitch") and "( " or "tf || S:inc == 0 ? ( ") .. "S:inc = min(G:r * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056), 512);  S:lv = S:inc > 1.32 ? min(floor(log(S:inc) * 1.4426950409 + 0.6), max(F:hd[3] - 1, 0)) : 0; );")
    w("S:pos >= G:n || G:n < 2 ? S:go = 2;")
    w("S:go == 1 ? (\n  S:rp = S:pos;  S:g = S:fi;  S:fi < 1 ? S:fi = min(S:fi + 2000 / SR, 1);")
    -- the last millisecond before the end fades out
    if lp == 0 then w("  t1 = (" .. (back and "S:pos - S:lo" or "G:b - S:pos") .. ") * G:f;  t1 < S:inc / G:r ? S:g *= max(t1 * G:r / S:inc, 0);") end
    w("  S:out = " .. get:gsub("%%s", "S") .. ";\n  S:pos += S:inc * S:dir;")
    if lp == 0 then w("  " .. (back and "S:pos < S:lo" or "S:pos >= G:b") .. " ? S:go = 2;")
    elseif lp == 1 then w(back and "  S:pos < G:ls ? ( S:pos += (G:b - G:ls) * ceil((G:ls - S:pos) / (G:b - G:ls));  S:lp = 1; );" or "  S:pos >= G:b ? ( t1 = G:b - G:ls;  S:pos -= t1 * ceil((S:pos - G:b + 0.000001) / t1);  S:pos < G:ls ? S:pos = G:ls;  S:lp = 1; );")
    else w("  S:dir > 0 ? ( S:pos > G:b - 1 ? ( S:pos = max(2 * G:b - 2 - S:pos, G:ls);  S:dir = -1;  S:lp = 1; ); ) : S:pos < G:ls ? ( S:pos = min(2 * G:ls - S:pos, G:b - 1);  S:dir = 1;  S:lp = 1; );") end
    w(") : ( S:out = 0;  S:g = 0; );")
    return table.concat(o, "\n")
  end })

return L
