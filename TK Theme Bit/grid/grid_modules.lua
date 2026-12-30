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
  set = { note = "on" }, togs = { { "note", "NOTE", "Starts with every note, without a cable" }, { "loop", "LOOP", "Goes round while the note is held: Attack, Decay to Sustain, and Attack again" } }, hears = on "note", voiced = on "note", tick = L.adsr[1].tick,
  code = function(c)
    if c.right then return "S:out = I:in * L:env;" end
    local n = c.voice and not c.fx or c.fx and c.set.note == "on"
    local g = n and c.set.note == "on" and (c.has("gate") and "max(S:vc_gate, I:gate)" or "S:vc_gate") or "I:gate"
    local shape = L.adsr[1].code { has = function() return false end }
    if c.set.loop == "on" then shape = shape:gsub("G:dc; %)", "G:dc;  S:e - K:s <= 0.001 * (1 - K:s) ? S:st = 1; )") end -- (as long as Decay says, then up again)
    return "t1 = " .. g .. ";\n" .. shape:gsub("I:gate", "t1"):gsub("S:out = S:e;", n and "S:env = S:e * (1 - K:vel + K:vel * S:vc_vel);" or "S:env = S:e;") .. "\nS:out = " .. (c.has("in") and "I:in * S:env" or "S:env") .. ";"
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
-- the same, and the window can see how loud the Grid is (grid_gen.lua: gmem 60 and 61)
def("out", 4, { name = "Out", chan = true, mono = "poly", audio = true, ins = { "in" }, outs = {}, knobs = L.out[3].knobs, tick = L.out[3].tick, code = L.out[3].code, meter = true, tall = 42 })
def("modout", 1, { name = "Modulator Out", ins = { "in" }, outs = {}, knobs = { { "val", "Output", .5, 0, 1, .0001, out = true }, { "lag", "Smooth (ms)", 10, 0, 1000, 1 } },
  code = function(c) if c.right then return "0;" end return (not c.voice and "" or c.fx and "S:vc_key < 0.5 ? " or "S:vc_key == lastv ? ") .. "H:v = I:in;" end,
  block = [[H:o += (H:v - H:o) * (K:lag < 1 ? 1 : 1 - exp(-samplesblock / (K:lag * 0.001 * srate)));
P:val = min(max(H:o * 0.5 + 0.5, 0), 1);  sliderchange(P:val);]] })

-- notes for what comes after the Grid on the track. S:n: the note that sounds now (1 + channel * 128 + note), 0 = none.
-- What sounds is let go in every case: gate shut, voice taken or ended, another file (no_* in grid_gen.lua, `bye` = when a voice goes).
def("nout", 1, { name = "Note Out", lib = "nout", ins = { "pitch", "gate", "vel" }, outs = {}, show = "S:n", bye = "S:n > 0 ? ( no_off(S:n);  S:n = 0; );",
  knobs = { { "sh", "Shift (st)", 0, -60, 60, 1 }, { "vel", "Velocity", 1, 0, 2, .01 }, { "ch", "Channel", 1, 1, 16, 1 }, { "len", "Length (ms)", 120, 1, 10000, 1, LOG(300), when = function(set) return set.mode == "time" end } },
  set = { key = "on", mode = "gate" }, opts = { { "mode", { "gate", "time" } } },
  togs = { { "key", "KEYS", "Follows the keys you play: their pitch, velocity and how long. With a cable at gate: that rhythm, as long as you hold a key. Off: only what the cables say", synth = true }, fxn("NOTES", "Also starts with the notes on this track, at their pitch. They themselves go on to the next plug-in too"), { "play", "PLAY", "Only while REAPER plays or records; at stop every note is let go. Off: always" } },
  hears = on "fxn", voiced = on "key", holds = function(set) return set.mode == "time" and "S:n > 0" end, tick = "G:len = K:len * 0.001 * SR;",
  code = function(c)
    if c.right then return "0;" end
    local key = not c.fx and c.voice and c.set.key == "on" or c.fx and c.set.fxn == "on" local own = key and not c.has("pitch")
    local g = not key and "I:gate > 0.5" or c.fx and "I:gate > 0.5" or c.has("gate") and "I:gate > 0.5 && S:vc_gate > 0.5" or "S:vc_gate > 0.5"
    local run = c.set.play == "on" if run then g = "(play_state & 1) && " .. g end
    local n = own and "S:vc_note + K:sh" or c.has("pitch") and "60 + K:sh + 12 * I:pitch" or "60 + K:sh"
    local v = c.has("vel") and "I:vel" or key and "S:vc_vel" or "0.787"
    local s = "t1 = " .. g .. ";\nt1 && (!S:g" .. (own and " || S:k != S:vc_note" or "") .. ") ? ( S:n = no_on(S:n, " .. n .. ", " .. v .. " * K:vel, K:ch - 1);  S:t = 0;" .. (own and "  S:k = S:vc_note;" or "") .. " );\nS:g = t1;\n"
      .. (c.set.mode == "time" and "S:n > 0 ? ( S:t += 1;  S:t > G:len" .. (run and " || !(play_state & 1)" or "") .. " ? ( no_off(S:n);  S:n = 0; ); );" or "S:n > 0 && !t1 ? ( no_off(S:n);  S:n = 0; );")
    return c.fx and c.voice and "S:vc_key < 0.5 ? (\n" .. s .. "\n);" or s end })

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

-- a cloud of grains: short pieces of a sound, up to 12 at once per note, each from its own place, a little out of tune and
-- somewhere from left to right. The sound: a file, or one of LIB.sounds, which the plug-in works out itself (grid_gen.lua).
-- The left side works out both; the right one takes what is ready. In an effect without notes or a gate: while playing.
L.sounds = { list = { "Choir", "Strings", "Brass", "Organ", "Glass", "Bells", "Breath", "Metal" } }
local GRAINS, GG = 12, { soft = 1.57, flat = 1.15, pluck = 1.8, swell = 1.8 }
def("grain", 1, { name = "Granular", audio = true, chan = true, lib = "grain", file = "file", sound = "sound", ins = { "pitch", "gate" }, outs = { "out" },
  knobs = { { "pos", "Position", .3, 0, 1, .0001 }, { "size", "Size (ms)", 180, 10, 1000, .1, LOG(120) }, { "dens", "Density", 4, .25, 10, .01, LOG(3) }, { "spray", "Spray", .06, 0, 1, .0001, LOG(.1) }, { "speed", "Speed", 0, -2, 2, .001 },
    { "tune", "Tune (st)", 0, -48, 48, .01 }, { "rnd", "Detune (cents)", 6, 0, 100, .01 }, { "width", "Width", .7, 0, 1, .001, when = on "stereo" }, { "root", "Root (note)", 60, 0, 127, 1, synth = true, when = function(set) return set.file ~= "" end } },
  set = { file = "", sound = "Choir", shape = "soft", jump = "off", key = "on", even = "off", rev = "off", stereo = "on" },
  opts = { { "shape", { "soft", "flat", "pluck", "swell" } }, { "jump", { "off", "oct", "5+8" }, "Jumps" } },
  togs = { { "key", "KEYS", "Follows the pitch of the notes. Off: every note the same pitch", synth = true }, { "even", "EVEN", "The grains start at regular times: short ones make a tone or a pulse of their own. Off: a little at random" }, { "rev", "REV", "Every grain backwards" },
    { "stereo", "ST", "The grains spread from left to right (knob Width). Off: all in the middle", synth = true }, fxn("NOTES", "Sounds while a note is held and follows its pitch. Off: sounds while the project plays") }, hears = on "fxn",
  voiced = always, stereo = on "stereo", show = "S:at", nest = (function() local t = {} for i = 1, GRAINS do t["g" .. i] = { "ph", "dp", "ps", "nc", "lv", "ga", "gb", "wi", "dw", "st", "pb" } end return t end)(),
  tick = function(c) return ("G:oct = K:tune / 12 + F:hd[31];  G:r = F:hd[2] / SR;  G:len = K:size * 0.001 * SR;  G:g = %g / sqrt(max(K:dens, 1));  G:tv = F:hd[0] > 0 ? 8 * K:speed * G:r / F:hd[0] : 0;"):format(GG[c.set.shape]) end,
  block = function(c) return c.fx and not c.has("gate") and "H:playing = play_state & 1;" end,
  code = function(c)
    local s = c.set if c.right then return "S:out = L:r;" end
    local st, o = s.stereo == "on", {} local function w(x) o[#o + 1] = x end
    local t = {} if c.voice and not c.fx and s.key == "on" or c.fx and s.fxn == "on" then t[1] = "S:vc_pitch + bend" .. (s.file ~= "" and " + (60 - K:root) / 12" or "") end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    w((c.audio("pitch") and "( " or "tf || S:inc == 0 ? ( ") .. "S:inc = min(G:r * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056), 64); );")
    -- a new note or gate: from the knob Position again, and at once as full as it will be
    if c.has("gate") then w("t2 = I:gate > 0.5;  t2 && !S:was ? S:on = 0;  S:was = t2;") elseif c.fx then w("t2 = H:playing;  t2 && !S:was ? S:on = 0;  S:was = t2;") else w("t2 = 1;") end
    local jump = s.jump == "oct" and " * (rand(1) < 0.33 ? 2 : 1)" or s.jump == "5+8" and " * (t3 = rand(1);  t3 < 0.25 ? 1.5 : t3 < 0.5 ? 2 : 1)" or ""
    local new = "gr_new(F:hd, S:at + (rand(1) - 0.5) * K:spray, S:inc, exp((rand(2) - 1) * K:rnd * 0.00057762265)" .. jump .. ", G:len, " .. (st and "(rand(2) - 1) * K:width" or "0") .. ", %s, " .. (s.rev == "on" and "1" or "0") .. ");"
    w("tf ? ( S:tv += G:tv;  S:tv -= floor(S:tv);  S:at = K:pos + S:tv;  S:at > 1 ? S:at -= 1; );")
    w("S:on == 0 " .. (c.fx and "&& t2 " or "") .. "? (\n  S:on = 1;  S:tv = 0;  S:at = K:pos;  S:nx = G:len / K:dens;  S:up = 0;")
    if s.shape == "soft" or s.shape == "flat" then for i = 1, GRAINS - 2 do w(("  %d < K:dens && N:g%d.ph <= 0 ? N:g%d."):format(i - 1, i, i) .. new:format(("%d / K:dens"):format(i - 1))) end else w("  S:nx = 0;") end
    w(");\nS:nx -= 1;")
    local free = {} for i = 1, GRAINS do free[i] = ("N:g%d.ph <= 0 ? N:g%d."):format(i, i) .. new:format("0"):gsub(";$", "") end
    w("S:nx <= 0 " .. (c.fx and "&& t2 " or "") .. "? (\n  " .. table.concat(free, "\n  : ") .. ";\n  S:nx " .. (s.even == "on" and "+= G:len / K:dens;  S:nx < 0 ? S:nx = 0;" or "= G:len / K:dens * (0.5 + rand(1));") .. "\n);")
    w("gr_l = gr_r = 0;  t9 = F:hd[1];  t8 = tf || S:ep != GRE;  S:ep = GRE;")
    local sh = ({ soft = 0, flat = 1, pluck = 2, swell = 3 })[s.shape]
    for i = 1, GRAINS do w(("N:g%d.ph > 0 ? ( t8 ? N:g%d.gr_tick(F:hd, S:inc, %d);  N:g%d.gr_run(t9); );"):format(i, i, sh, i)) end
    w("S:up < 1 ? S:up = min(S:up + 300 / SR, 1);  t1 = G:g * S:up;")
    if c.fx then w(st and "S:out = (C:ch ? gr_r : gr_l) * t1;" or "S:out = (gr_l + gr_r) * 0.5 * t1;")
    elseif st then w("S:out = gr_l * t1;  S:r = gr_r * t1;") else w("S:out = (gr_l + gr_r) * 0.5 * t1;") end
    return table.concat(o, "\n")
  end })

-- Live Grains: the same cloud, of what comes in at this moment. The last four seconds (two at 2x) are kept in a ring; frozen,
-- nothing new goes in. The left side decides when and where a grain starts (H:), so both sides read the same places.
def("lgrain", 1, { name = "Live Grains", mono = "poly", audio = true, lib = "lgrain", ins = { "in", "pitch", "freeze" }, outs = { "out" }, mem = 196608, stereo = always, freeze = true,
  knobs = { { "mix", "Mix", .5, 0, 1, .001 }, { "back", "Back (ms)", 200, 0, 3000, .1, LOG(300) }, { "spray", "Spray (ms)", 120, 0, 3000, .1, LOG(200) }, { "size", "Size (ms)", 140, 10, 1000, .1, LOG(120) }, { "dens", "Density", 4, .25, 10, .01, LOG(3) }, { "tune", "Pitch (st)", 0, -24, 24, .01 },
    { "rnd", "Detune (cents)", 4, 0, 100, .01 }, { "fb", "Feedback", .2, 0, 1, .001 }, { "width", "Width", .7, 0, 1, .001 }, { "frz", "Freeze", 0, 0, 1, 1, pic = true } },
  set = { shape = "soft", jump = "off", way = "fwd", even = "off" }, opts = { { "shape", { "soft", "flat", "pluck", "swell" } }, { "way", { "fwd", "rev", "both" }, "Play" }, { "jump", { "off", "oct", "5+8" }, "Jumps" } },
  togs = { { "even", "EVEN", "The grains start at regular times: short ones make a tone or a pulse of their own. Off: a little at random" } },
  nest = (function() local t = {} for i = 1, GRAINS do t["g" .. i] = { "ph", "dp", "ps", "nc", "ga", "wi", "dw", "st" } end return t end)(),
  tick = function(c) return ("G:len = K:size * 0.001 * SR;  G:g = %g / sqrt(max(K:dens, 1));  G:hp = 1 - exp(-6.2831853 * 20 / SR);"):format(GG[c.set.shape]) end,
  code = function(c)
    local s, o = c.set, {} local function w(x) o[#o + 1] = x end
    local jump = s.jump == "oct" and " * (rand(1) < 0.33 ? 2 : 1)" or s.jump == "5+8" and " * (t3 = rand(1);  t3 < 0.25 ? 1.5 : t3 < 0.5 ? 2 : 1)" or ""
    -- Back: how long ago; never so close that a grain would run into what is not there yet, nor so far that it is written over
    w("C:ch < 0.5 ? (\n  H:fz = K:frz > 0.5" .. (c.has("freeze") and " || I:freeze > 0.5" or "") .. ";  H:nw = 0;  S:nx -= 1;\n  S:nx <= 0 ? (\n    H:nw = 1;  H:c = exp(((K:tune" .. (c.has("pitch") and " / 12 + I:pitch) * 12" or ")") .. " + (rand(2) - 1) * K:rnd * 0.01) * 0.057762265)" .. jump .. ";")
    w("    H:len = max(min(G:len, 196000 / (H:c + 1) - 32), 16);  t1 = H:c * H:len;  H:rv = " .. (s.way == "rev" and "1" or s.way == "both" and "rand(1) < 0.5" or "0") .. ";")
    w("    t2 = (K:back + rand(1) * K:spray) * 0.001 * SR;  H:at = min(max(t2, H:rv ? 8 : max(t1 - (H:fz ? 0 : H:len), 0) + 8), 196560 - H:len - (H:rv ? t1 : 0));  H:pn = (rand(2) - 1) * K:width;")
    w("    S:nx " .. (s.even == "on" and "+= H:len / K:dens;  S:nx < 0 ? S:nx = 0;" or "= H:len / K:dens * (0.5 + rand(1));") .. "\n  );\n);")
    -- in it goes, with what comes back; at a freeze the end is made smooth
    w("S:wg = H:fz ? max(S:wg - 300 / SR, 0) : min(S:wg + 300 / SR, 1);\nS:wg > 0 ? ( M:b[S:w] = (I:in + S:bk * K:fb) * S:wg;  S:w += 1;  S:w >= 196608 ? S:w = 0; );")
    local free = {} for i = 1, GRAINS do free[i] = ("N:g%d.ph <= 0 ? N:g%d.lg_new(S:w - H:at, H:len, H:c, H:rv, C:ch < 0.5 ? 1 - H:pn : 1 + H:pn)"):format(i, i) end
    w("H:nw ? (\n  " .. table.concat(free, "\n  : ") .. ";\n);\nlg_o = 0;")
    local sh = ({ soft = 0, flat = 1, pluck = 2, swell = 3 })[s.shape]
    for i = 1, GRAINS do w(("N:g%d.ph > 0 ? ( tf ? N:g%d.lg_tick(%d, S:w, H:fz);  N:g%d.lg_run(M:b); );"):format(i, i, sh, i)) end
    w("t1 = lg_o * G:g;  t2 = min(max(t1, -1.5), 1.5);  t2 -= t2 * t2 * t2 * 0.148148;  S:hp += (t2 - S:hp) * G:hp;  S:bk = t2 - S:hp;")
    w("S:out = I:in * (1 - K:mix) + t1 * K:mix;")
    return table.concat(o, "\n")
  end })

-- a wavetable: waves in a row, `pos` goes through them. `table`: a built-in one (Gen.TABLES) by name, or a file: a .wav with
-- `size` points per wave. Every wave is there 18 times, each half an octave duller, so a high note never folds back.
-- UNI: 1..7 copies, `det` = how far the outer ones are off, `width` = how far they are apart in stereo.
local UNI = { ["1"] = { { 0, 0 } }, ["3"] = { { 0, 0 }, { -1, -1 }, { .97, 1 } }, ["5"] = { { 0, 0 }, { -1, -1 }, { .97, 1 }, { -.47, .6 }, { .51, -.6 } },
  ["7"] = { { 0, 0 }, { -1, -1 }, { .97, 1 }, { -.64, .75 }, { .67, -.75 }, { -.31, -.45 }, { .29, .45 } } }
local function uni(set) return UNI[set.uni] or UNI["1"] end
local function wide(set) return #uni(set) > 1 and set.stereo == "on" end
def("wtable", 1, { name = "Wavetable", audio = true, lib = "wtable", table = "table", ins = { "pitch", "fm", "pm" }, outs = { "out" },
  knobs = { { "pos", "Position", 0, 0, 1, .0001 }, { "tune", "Tune (st)", 0, -48, 48, .01 }, { "det", "Detune (cents)", 18, 0, 100, .01 }, { "width", "Width", .8, 0, 1, .001 }, { "fm", "FM", 0, 0, 16, .001 }, { "pm", "PM", 0, 0, 4, .001 } },
  set = { table = "Basic shapes", size = "2048", uni = "1", key = "on", free = "on", stereo = "on" }, opts = { { "uni", { "1", "3", "5", "7" } } },
  togs = { { "key", "KEYS", "Follows the notes, without a cable" }, { "free", "FREE", "On: starts anywhere in its wave. Off: every note starts the same", synth = true },
    { "stereo", "WIDE", "The copies spread from left to right (knob Width)", when = function(set) return set.uni ~= "1" end } },
  hears = on "key", fxchan = wide, voiced = on "key", stereo = wide,
  tick = function(c)
    local t, n = { "G:base = 261.6255653 / SR;  G:oct = K:tune / 12;" }, #uni(c.set) local g = 1 / math.sqrt(n)
    for i, q in ipairs(uni(c.set)) do
      if n > 1 then t[#t + 1] = ("G:r%d = exp(K:det * %.9g);"):format(i, q[1] * math.log(2) / 1200) end
      if wide(c.set) then t[#t + 1] = ("G:a%d = %.9g * sqrt(1 - K:width * %.9g);  G:b%d = %.9g * sqrt(1 + K:width * %.9g);"):format(i, g, q[2], i, g, q[2]) end
    end
    return table.concat(t, "\n")
  end,
  code = function(c)
    local copies = uni(c.set) local n, w = #copies, wide(c.set)
    -- left works out right too, unless something that comes in is not the same there
    local own = c.st "pitch" or c.st "fm" or c.st "pm" or c.st "k_pos" or c.st "k_tune" or c.st "k_det" or c.st "k_width"
    if c.right and not own then return "S:out = L:r;" end
    local both = c.two and w and not own
    local o = {} local function add(x) o[#o + 1] = x end
    local t = {} if hears(c, "key") then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    add((c.audio("pitch") and "( " or "tf || S:inc == 0 ? ( ") .. "S:inc = min(G:base * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056), 0.45);  t1 = min(max(ceil(2.88539008178 * log(1024 * S:inc)), 0), 17);  t1 != S:lv ? ( S:lv = t1;  S:wv = -1; ); );")
    local p = {} for i = 1, n do p[i] = c.right and ("S:p%d = L:p%d - S:inc%s;"):format(i, i, n > 1 and " * G:r" .. i or "") or (c.voice and not c.fx and c.set.free == "on") and ("S:p%d = rand(1);"):format(i) or ("S:p%d = %.9g;"):format(i, (i - 1) * .3819660113 % 1) end
    add("S:on == 0 ? ( S:on = 1;  " .. table.concat(p, "  ") .. " );")
    -- the two waves around the position. S:ep: the memory these belong to (after a hand-over it is another)
    add("t3 = min(max(K:pos, 0), 1) * (T:hd[0] - 1);  t4 = floor(t3);  t3 -= t4;")
    add("t4 != S:wv || S:ep != WTE ? ( S:wv = t4;  S:ep = WTE;  S:n = WTL[18 + S:lv];  S:b = T:hd[2] + t4 * WTS + WTL[S:lv];  S:d = t4 + 1 < T:hd[0] ? WTS : 0;  wt_need(T:hd, t4, S:lv);  S:d ? wt_need(T:hd, t4 + 1, S:lv); );")
    add(c.has("fm") and "t2 = S:inc * (1 + I:fm * K:fm);" or "t2 = S:inc;")
    if c.has("pm") then add "t1 = I:pm * K:pm;" end
    add("t9 = 0;" .. (both and "  S:r = 0;" or ""))
    for i = 1, n do
      local s = ("S:p%d += t2%s;  "):format(i, n > 1 and " * G:r" .. i or "") .. (c.has("fm") and ("S:p%d -= floor(S:p%d);"):format(i, i) or ("S:p%d >= 1 ? S:p%d -= 1;"):format(i, i))
      s = s .. (c.has("pm") and ("  t5 = S:p%d + t1;  t5 = (t5 - floor(t5)) * S:n;"):format(i) or ("  t5 = S:p%d * S:n;"):format(i))
      s = s .. "  t6 = floor(t5);  t5 -= t6;  t6 += S:b;\nt7 = t6[0];  t7 += (t6[1] - t7) * t5;  t6 += S:d;  t8 = t6[0];  t8 += (t6[1] - t8) * t5;  t7 += (t8 - t7) * t3;"
      if both then s = s .. ("  t9 += t7 * G:a%d;  S:r += t7 * G:b%d;"):format(i, i)
      elseif w then s = s .. ("  t9 += t7 * (C:ch ? G:b%d : G:a%d);"):format(i, i)
      else s = s .. "  t9 += t7;" end
      add(s)
    end
    add("S:out = t9" .. (n > 1 and not w and (" * %.9g"):format(1 / math.sqrt(n)) or "") .. ";")
    return table.concat(o, "\n")
  end })

-- Unison: 3, 5 or 7 copies, as in Wavetable. One copy is version 2, to the letter. The step of saw and pulse is rounded per copy.
do local O2 = L.osc[2] local function many(set) return #uni(set) > 1 end local function spread(set) return many(set) and set.wide == "on" end
local function side(set) return spread(set) or not many(set) and set.stereo == "on" end
local knobs = {} for i, k in ipairs(O2.knobs) do knobs[i] = k end
knobs[6] = { "det", "Stereo (Hz)", .6, 0, 20, .001, when = function(set) return not many(set) end }
knobs[7] = { "cents", "Detune (cents)", 18, 0, 100, .01, when = many } knobs[8] = { "width", "Width", .8, 0, 1, .001, when = spread }
def("osc", 3, { name = "Oscillator", audio = true, ins = O2.ins, outs = O2.outs, knobs = knobs, set = { wave = "saw", key = "on", free = "on", stereo = "off", uni = "1", wide = "on" },
  opts = { { "wave", { "sine", "tri", "saw", "pulse" } }, { "uni", { "1", "3", "5", "7" } } },
  togs = { O2.togs[1], O2.togs[2], { "stereo", "STEREO", "Left a little higher, right a little lower (knob Stereo)", when = function(set) return not many(set) end }, { "wide", "WIDE", "The copies spread from left to right (knob Width)", when = many } },
  hears = on "key", fxchan = side, voiced = on "key", stereo = side,
  tick = function(c) if not many(c.set) then return O2.tick end
    local t, l = { O2.tick }, uni(c.set) local g = 1 / math.sqrt(#l)
    for i, q in ipairs(l) do t[#t + 1] = ("G:r%d = exp(K:cents * %.9g);"):format(i, q[1] * math.log(2) / 1200)
      if spread(c.set) then t[#t + 1] = ("G:a%d = %.9g * sqrt(1 - K:width * %.9g);  G:b%d = %.9g * sqrt(1 + K:width * %.9g);"):format(i, g, q[2], i, g, q[2]) end end
    return table.concat(t, "\n") end,
  code = function(c) if not many(c.set) then return O2.code(c) end
    local l, w, wv = uni(c.set), spread(c.set), c.set.wave local n = #l
    local own = c.st "pitch" or c.st "fm" or c.st "pm" or c.st "pw" for _, k in ipairs(knobs) do own = own or c.st("k_" .. k[1]) end
    if c.right and not own then return "S:out = L:r;" end
    local both = c.two and w and not own local o = {} local function add(x) o[#o + 1] = x end
    local t = {} if hears(c, "key") then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    add((c.audio("pitch") and "" or "tf || S:inc == 0 ? ") .. "S:inc = min(G:base * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056), 0.45);")
    local ph = {} for i = 1, n do ph[i] = c.right and ("S:p%d = L:p%d - S:inc * G:r%d;"):format(i, i, i) or (c.voice and not c.fx and c.set.free == "on") and ("S:p%d = rand(1);"):format(i) or ("S:p%d = %.9g;"):format(i, (i - 1) * .3819660113 % 1) end
    add("S:on == 0 ? ( S:on = 1;  " .. table.concat(ph, "  ") .. " );")
    local fm, pm, step = c.has("fm"), c.has("pm"), wv == "saw" or wv == "pulse"
    add(fm and "t2 = S:inc * (1 + I:fm * K:fm);" or "t2 = S:inc;")
    if pm then add("t1 = I:pm * K:pm;" .. (step and "  S:dp = t1 - S:lp;  S:dp -= floor(S:dp + 0.5);  S:lp = t1;" or "")) end
    if wv == "pulse" then add "t6 = min(max(K:pw + I:pw, 0.02), 0.98);" end
    add("t9 = 0;" .. (both and "  S:r = 0;" or ""))
    for i = 1, n do
      local s = ("t3 = t2 * G:r%d;  S:p%d += t3;  "):format(i, i) .. (fm and ("S:p%d -= floor(S:p%d);"):format(i, i) or ("S:p%d >= 1 ? S:p%d -= 1;"):format(i, i))
      s = s .. (pm and ("  t5 = S:p%d + t1;  t5 -= floor(t5);"):format(i) or ("  t5 = S:p%d;"):format(i))
      if step and (fm or pm) then s = s .. "  t3 = min(max(abs(t3" .. (pm and " + S:dp" or "") .. "), 0.000001), 0.5);" end
      if wv == "sine" then s = s .. "  t8 = sin(t5 * 6.28318530718);" elseif wv == "tri" then s = s .. "  t8 = 1 - 4 * abs(t5 - 0.5);"
      elseif wv == "saw" then s = s .. "  t8 = 2 * t5 - 1;\nt5 < t3 ? ( t5 = t5 / t3 - 1;  t8 += t5 * t5; ) : t5 > 1 - t3 ? ( t5 = (t5 - 1) / t3 + 1;  t8 -= t5 * t5; );"
      else s = s .. "  t8 = t5 < t6 ? 1 : -1;  t7 = t5 - t6;  t7 < 0 ? t7 += 1;\nt5 < t3 ? ( t5 = t5 / t3 - 1;  t8 -= t5 * t5; ) : t5 > 1 - t3 ? ( t5 = (t5 - 1) / t3 + 1;  t8 += t5 * t5; );\nt7 < t3 ? ( t7 = t7 / t3 - 1;  t8 += t7 * t7; ) : t7 > 1 - t3 ? ( t7 = (t7 - 1) / t3 + 1;  t8 -= t7 * t7; );" end
      add(s .. (both and ("  t9 += t8 * G:a%d;  S:r += t8 * G:b%d;"):format(i, i) or w and ("  t9 += t8 * (C:ch ? G:b%d : G:a%d);"):format(i, i) or "  t9 += t8;"))
    end
    add("S:out = t9" .. (w and "" or (" * %.9g"):format(1 / math.sqrt(n))) .. ";")
    return table.concat(o, "\n")
  end }) end

-- Warp: the way through the wave is bent. S:w = how far, on its way to the knob in a line of 8 samples. S:s1 (S:s2): how much
-- faster than normal the wave goes by at most (in its second part): that much duller a version is read, so nothing folds back.
-- sync: starts over S:w times as fast; the jump at the end of every turn is rounded (S:j: half of how far it jumps).
-- sync, bend and mirror begin at a quarter of the wave: most waves jump at their start, and a turn on a jump folds back.
-- off is version 1, to the letter. What a warped wave is off centre is taken out (10 Hz).
do local W1 = L.wtable[1] local function warped(set) return set.warp ~= "off" end
local knobs = {} for i, k in ipairs(W1.knobs) do knobs[i] = k end knobs[7] = { "amt", "Warp", 0, -1, 1, .0001, when = warped }
local WARP = { sync = { id = 1, to = "exp(K:amt * 2.07944154168)", s1 = "%s" }, bend = { id = 2, to = "K:amt * (K:amt > 0 ? 1.9 : 0.95)", s1 = "(%s > 0 ? sqr(1 + %s) : 1 - 0.5 * %s)" },
  pwm = { id = 3, to = "0.5 + 0.45 * K:amt", s1 = "0.5 / %s", s2 = "0.5 / (1 - %s)" }, mirror = { id = 4, to = "0.5 + 0.4 * K:amt", s1 = "1 / %s", s2 = "1 / (1 - %s)" } }
def("wtable", 2, { name = "Wavetable", audio = true, lib = "wtable", table = "table", ins = W1.ins, outs = W1.outs, knobs = knobs,
  set = { table = "Basic shapes", size = "2048", uni = "1", key = "on", free = "on", stereo = "on", warp = "off" }, opts = { W1.opts[1], { "warp", { "off", "sync", "bend", "pwm", "mirror" } } }, togs = W1.togs,
  hears = on "key", fxchan = wide, voiced = on "key", stereo = wide,
  tick = function(c) return W1.tick(c) .. (warped(c.set) and "\nG:dc = 1 - exp(-62.8318530718 / SR);" or "") end,
  code = function(c) if not warped(c.set) then return W1.code(c) end
    local copies, kind, q = uni(c.set), c.set.warp, WARP[c.set.warp] local n, w, two, fast = #copies, wide(c.set), q.s2 ~= nil, c.audio("k_amt")
    local own = c.st "pitch" or c.st "fm" or c.st "pm" for _, k in ipairs(knobs) do own = own or c.st("k_" .. k[1]) end
    if c.right and not own then return "S:out = L:r;" end
    local both = c.two and w and not own local fm, pm = c.has("fm"), c.has("pm")
    local o = {} local function add(x) o[#o + 1] = x end
    -- how far the warp is
    local at = "t5" local function slopes(v) return "S:s1 = " .. q.s1:gsub("%%s", v) .. ";" .. (two and "  S:s2 = " .. q.s2:gsub("%%s", v) .. ";" or "") end
    if fast then add("S:w = " .. q.to .. ";  " .. slopes "S:w")
    else add(("tf || S:wi != %d ? ( t5 = %s;  S:wi != %d ? ( S:wi = %d;  S:w = t5; );  S:dw = (t5 - S:w) * 0.125;  %s );\nS:w += S:dw;"):format(q.id, q.to, q.id, q.id, slopes(at))) end
    local t = {} if hears(c, "key") then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    local function lev(s, lv) return ("t1 = min(max(ceil(2.88539008178 * log(1024 * S:inc * %s)), 0), 17);  t1 != %s ? ( %s = t1;  S:wv = -1; );"):format(s, lv, lv) end
    add(((c.audio("pitch") or fast) and "( " or "tf || S:inc == 0 ? ( ") .. "S:inc = min(G:base * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056), 0.45);  " .. lev("S:s1", "S:lv") .. (two and "  " .. lev("S:s2", "S:l2") or "") .. " );")
    local p = {} for i = 1, n do p[i] = c.right and ("S:p%d = L:p%d - S:inc%s;"):format(i, i, n > 1 and " * G:r" .. i or "") or (c.voice and not c.fx and c.set.free == "on") and ("S:p%d = rand(1);"):format(i) or ("S:p%d = %.9g;"):format(i, (i - 1) * .3819660113 % 1) end
    add("S:on == 0 ? ( S:on = 1;  S:wv = -1;  " .. table.concat(p, "  ") .. " );")
    add("t3 = min(max(K:pos, 0), 1) * (T:hd[0] - 1);  t4 = floor(t3);  t3 -= t4;")
    add("t4 != S:wv || S:ep != WTE ? ( S:wv = t4;  S:ep = WTE;  t5 = T:hd[2] + t4 * WTS;  S:n = WTL[18 + S:lv];  S:b = t5 + WTL[S:lv];  S:d = t4 + 1 < T:hd[0] ? WTS : 0;  wt_need(T:hd, t4, S:lv);  S:d ? wt_need(T:hd, t4 + 1, S:lv);"
      .. (two and "\nS:n2 = WTL[18 + S:l2];  S:b2 = t5 + WTL[S:l2];  wt_need(T:hd, t4, S:l2);  S:d ? wt_need(T:hd, t4 + 1, S:l2);" or "") .. (kind == "sync" and "  S:jo = 0;" or "") .. " );")
    local READ = "  t6 = floor(t5);  t5 -= t6;  t6 += %s;\nt7 = t6[0];  t7 += (t6[1] - t7) * t5;  t6 += S:d;  t8 = t6[0];  t8 += (t6[1] - t8) * t5;  t7 += (t8 - t7) * t3;"
    if kind == "sync" then add("tf || S:jo == 0 ? ( S:jo = 1;  t5 = S:w + 0.25;  t5 = (t5 - floor(t5)) * S:n;" .. READ:format("S:b") .. "  t6 = S:b + S:n * 0.25;  t8 = t6[0];  S:j = 0.5 * (t8 + (t6[S:d] - t8) * t3 - t7); );")
    elseif two then add "S:i1 = 1 / S:w;  S:i2 = 1 / (1 - S:w);" end
    add(fm and "t2 = S:inc * (1 + I:fm * K:fm);" or "t2 = S:inc;")
    if pm then add("t1 = I:pm * K:pm;" .. (kind == "sync" and "  S:dp = t1 - S:lp;  S:dp -= floor(S:dp + 0.5);  S:lp = t1;" or "")) end
    add("t9 = 0;" .. (both and "  S:r = 0;" or ""))
    for i = 1, n do
      local step = "t2" .. (n > 1 and " * G:r" .. i or "")
      local s = ("S:p%d += %s;  "):format(i, step) .. (fm and ("S:p%d -= floor(S:p%d);"):format(i, i) or ("S:p%d >= 1 ? S:p%d -= 1;"):format(i, i))
      s = s .. (pm and ("  t5 = S:p%d + t1;  t5 -= floor(t5);"):format(i) or ("  t5 = S:p%d;"):format(i))
      if kind == "sync" then s = s .. "  t4 = t5;  t5 = t5 * S:w + 0.25;  t5 = (t5 - floor(t5)) * S:n;" .. READ:format("S:b")
        s = s .. "\nt8 = " .. ((fm or pm) and "min(max(abs(" .. step .. (pm and " + S:dp" or "") .. "), 0.000001), 0.5)" or step) .. ";  t4 < t8 ? ( t4 = t4 / t8 - 1;  t7 -= t4 * t4 * S:j; ) : t4 > 1 - t8 ? ( t4 = (t4 - 1) / t8 + 1;  t7 += t4 * t4 * S:j; );"
      elseif kind == "bend" then s = s .. "  t5 += S:w * t5 * (1 - t5) * (1 - 2 * t5);  t5 += S:w * t5 * (1 - t5) * (1 - 2 * t5) + 0.25;  t5 >= 1 ? t5 -= 1;  t5 *= S:n;" .. READ:format("S:b")
      else s = s .. (kind == "pwm" and "  t5 < S:w ? ( t5 *= 0.5 * S:i1 * S:n;  t4 = S:b; ) : ( t5 = (0.5 + 0.5 * (t5 - S:w) * S:i2) * S:n2;  t4 = S:b2; );" or "  t5 < S:w ? ( t5 = t5 * S:i1 + 0.25;  t5 >= 1 ? t5 -= 1;  t5 *= S:n;  t4 = S:b; ) : ( t5 = (1 - t5) * S:i2 + 0.25;  t5 >= 1 ? t5 -= 1;  t5 *= S:n2;  t4 = S:b2; );") .. READ:format("t4") end
      add(s .. (both and ("  t9 += t7 * G:a%d;  S:r += t7 * G:b%d;"):format(i, i) or w and ("  t9 += t7 * (C:ch ? G:b%d : G:a%d);"):format(i, i) or "  t9 += t7;"))
    end
    add("S:out = t9" .. (n > 1 and not w and (" * %.9g"):format(1 / math.sqrt(n)) or "") .. " - S:dc;  S:dc += S:out * G:dc;" .. (both and "  S:r -= S:dr;  S:dr += S:r * G:dc;" or ""))
    return table.concat(o, "\n")
  end }) end

-- after the voices, once for all notes (in an effect: worked out when the right side comes by, for both) ---------------
-- Reverb: predelay, four all-passes per side, then eight lines that feed each other (Hadamard), with an all-pass in each.
-- Decay is the time to -60 dB, Damp makes the highs go sooner. Shimmer: two of the lines come back an octave higher.
-- All lines lie in one ring. Each has a place in it (ms): written there, read `d` behind it. RVF: samples per ms.
local RV = { N = 196608, line = { 37.13, 41.87, 47.41, 53.93, 61.07, 67.31, 73.69, 83.9 }, ap = { 11.3, 8.9, 13.1, 7.7, 9.7, 12.1, 8.3, 10.7 }, dl = { 4.77, 3.6, 12.73, 9.31 }, dr = { 4.61, 3.79, 12.41, 9.47 }, at = {}, segs = {} }
do local p = 1 local function put(name, ms) p = p + ms + 2 RV.at[name] = p RV.segs[#RV.segs + 1] = p end
  put("pl", 250) put("pr", 250) for i = 1, 4 do put("dl" .. i, RV.dl[i]) put("dr" .. i, RV.dr[i]) end
  for i = 1, 8 do put("ln" .. i, RV.line[i] * 1.6 + 2) put("ap" .. i, RV.ap[i] * 1.6) end put("sa", 90) put("sb", 90) RV.len = p end
def("reverb", 1, { name = "Reverb", chan = true, mono = "poly", audio = true, lib = "reverb", ins = { "in" }, outs = { "out" }, mem = RV.N, segs = RV.segs, stereo = always,
  knobs = { { "mix", "Mix", .3, 0, 1, .001 }, { "decay", "Decay (s)", 3, .2, 60, .01, LOG(4) }, { "size", "Size", .6, 0, 1, .001 }, { "pre", "Predelay (ms)", 12, 0, 250, .1, LOG(40) }, { "damp", "Damp", .45, 0, 1, .001 }, { "lc", "Low cut (Hz)", 120, 20, 1000, 1, LOG(150) },
    { "mod", "Movement", .35, 0, 1, .001 }, { "shim", "Shimmer", 0, 0, 1, .001 }, { "width", "Width", 1, 0, 1, .001 } },
  tick = function()
    local t = { "G:sz = 0.25 + 1.35 * K:size;  G:pre = floor(K:pre * RVF);  G:lc = 1 - exp(-6.2831853 * K:lc / SR);  G:r1 = 6.2831853 * 0.47 / SR;  G:r2 = 6.2831853 * 0.71 / SR;  G:md = K:mod * 1.2 * RVF;  G:ad = 0;" }
    local function add(x) t[#t + 1] = x end
    for n, p in pairs(RV.at) do add(("G:p_%s = floor(%.6g * RVF);"):format(n, p)) end table.sort(t, function(a, b) return a:sub(1, 4) == "G:sz" and b:sub(1, 4) ~= "G:sz" or b:sub(1, 4) ~= "G:sz" and a < b end)
    for i = 1, 4 do add(("G:dl%d = floor(%.6g * RVF);  G:dr%d = floor(%.6g * RVF);"):format(i, RV.dl[i], i, RV.dr[i])) end
    -- each line: its length, how much is left after it, and the same for the highs
    for i = 1, 8 do add(("G:n%d = floor(%.6g * G:sz * RVF);  G:a%d = floor(%.6g * G:sz * RVF);  G:g%d = exp(-6.9077553 * (G:n%d + G:a%d) / SR / K:decay);  G:q%d = exp(-6.9077553 * (G:n%d + G:a%d) / SR / K:decay * (exp(3.4 * K:damp) - 1));  G:q%d = (1 - G:q%d) / (1 + G:q%d);  G:ad += G:g%d;"):format(i, RV.line[i], i, RV.ap[i], i, i, i, i, i, i, i, i, i, i)) end
    add("G:ad = G:ad / 8;  G:lv = 0.6 * (1 - G:ad * G:ad) ^ 0.35;  G:sw = floor(90 * RVF);  G:sl = 1 - exp(-6.2831853 * min(6500, SR * 0.2) / SR);")
    return table.concat(t, "\n")
  end,
  code = function(c)
    if not c.fx and c.right then return "S:out = I:in * (1 - K:mix) + L:wr * K:mix;" end
    local o = {} local function add(x) o[#o + 1] = x end
    local function at(n) return "S:w + G:p_" .. n end
    add("S:w += 1;  S:w >= RVN ? S:w = 0;")
    add("rv_wr(M:b, " .. at "pl" .. ", S:il);  rv_wr(M:b, " .. at "pr" .. ", S:ir);  S:xl = rv_rd(M:b, " .. at "pl" .. " - G:pre);  S:xr = rv_rd(M:b, " .. at "pr" .. " - G:pre);")
    add("S:hl += (S:xl - S:hl) * G:lc;  S:xl -= S:hl;  S:hr += (S:xr - S:hr) * G:lc;  S:xr -= S:hr;")
    for i = 1, 4 do for _, q in ipairs { { "dl", "xl" }, { "dr", "xr" } } do local g = i < 3 and .75 or .625
      add(("t1 = rv_rd(M:b, %s - G:%s%d);  t2 = S:%s - %g * t1;  rv_wr(M:b, %s, t2);  S:%s = t1 + %g * t2;"):format(at(q[1] .. i), q[1], i, q[2], g, at(q[1] .. i), q[2], g)) end end
    add("S:c1 == 0 && S:s1 == 0 ? S:c1 = S:c2 = 1;  S:c1 -= S:s1 * G:r1;  S:s1 += S:c1 * G:r1;  S:c2 -= S:s2 * G:r2;  S:s2 += S:c2 * G:r2;")
    local mv = { "S:s1", "S:c2", "S:c1", "S:s2" }
    for i = 1, 8 do
      add((i <= 4 and ("t1 = rv_cu(M:b, %s - G:n%d - (1.001 + %s) * G:md);"):format(at("ln" .. i), i, mv[i]) or ("t1 = rv_rd(M:b, %s - G:n%d);"):format(at("ln" .. i), i))
        .. ("  S:y%d = t1 * G:g%d * (1 - G:q%d) + S:y%d * G:q%d;"):format(i, i, i, i, i))
    end
    add("S:vl = S:y1 + S:y3 - S:y5 + S:y7;  S:vr = S:y2 - S:y4 + S:y6 + S:y8;")
    for i = 1, 8 do add(("S:z%d = S:y%d;"):format(i, i)) end
    add("S:sn += 1;  S:sn >= G:sw ? S:sn = 0;")
    add("K:shim > 0.0005 ? (\n  t3 = 0.5 - 0.5 * cos(6.2831853 * S:sn / G:sw);  t4 = S:sn + floor(G:sw * 0.5);  t4 >= G:sw ? t4 -= G:sw;")
    for i, q in ipairs { "sa", "sb" } do add(("  S:e%d += (S:y%d - S:e%d) * G:sl;  S:f%d += (S:e%d - S:f%d) * G:sl;  rv_wr(M:b, %s, S:f%d);  t5 = rv_rd(M:b, %s - G:sw + S:sn) * t3 + rv_rd(M:b, %s - G:sw + t4) * (1 - t3);  S:z%d += (t5 - S:y%d) * K:shim;"):format(i, i, i, i, i, i, at(q), i, at(q), at(q), i, i)) end
    add(");")
    -- everything into everything, as loud as before
    for _, s in ipairs { 1, 2, 4 } do for i = 1, 8 do if (i - 1) // s % 2 == 0 then add(("t1 = S:z%d;  S:z%d = t1 + S:z%d;  S:z%d = t1 - S:z%d;"):format(i, i, i + s, i + s, i + s)) end end end
    for i = 1, 8 do
      local x = i % 2 == 1 and "S:xl" or "S:xr"
      add(("t1 = rv_rd(M:b, %s - G:a%d);  t2 = S:z%d * 0.35355339059 %s %s - 0.5 * t1;  rv_wr(M:b, %s, t2);  rv_wr(M:b, %s, t1 + 0.5 * t2);"):format(at("ap" .. i), i, i, (i == 3 or i == 4 or i == 7) and "-" or "+", x, at("ap" .. i), at("ln" .. i)))
    end
    add("t1 = (S:vl + S:vr) * 0.5;  t2 = (S:vl - S:vr) * 0.5 * K:width;")
    local core = table.concat(o, "\n")
    if not c.fx then return "S:il = I:in;  S:ir = O:in;\n" .. core .. "\nS:wr = (t1 - t2) * G:lv;  S:out = I:in * (1 - K:mix) + (t1 + t2) * G:lv * K:mix;" end
    return "C:ch < 0.5 ? (\nS:out = I:in * (1 - K:mix) + H:ol * K:mix;  H:il = I:in;\n) : (\nS:out = I:in * (1 - K:mix) + H:or * K:mix;  S:il = H:il;  S:ir = I:in;\n" .. core .. "\nH:ol = (t1 + t2) * G:lv;  H:or = (t1 - t2) * G:lv;\n);"
  end })

-- Chorus: `n` moving copies per side. A short Delay with Feedback: a flanger
def("chorus", 1, { name = "Chorus", chan = true, mono = "poly", audio = true, lib = "reverb", ins = { "in", "mod" }, outs = { "out" }, mem = 16384, stereo = always,
  knobs = { { "mix", "Mix", .5, 0, 1, .001 }, { "rate", "Rate (Hz)", .55, .02, 10, .01, LOG(1) }, { "depth", "Depth (ms)", 2.4, 0, 12, .01, LOG(3) }, { "ms", "Delay (ms)", 8, .1, 40, .01, LOG(10) }, { "fb", "Feedback", 0, -.95, .95, .001 }, { "width", "Width", 1, 0, 1, .001 } },
  set = { n = "3" }, opts = { { "n", { "1", "2", "3", "4" } } },
  tick = "G:i = K:rate / SR;  G:f = min(SR, 200000) * 0.001;  G:d = K:ms * G:f + 2;  G:w = min(K:depth * G:f, 16000 - G:d);  G:l = sqrt(1 - K:fb * K:fb);",
  code = function(c)
    local n = tonumber(c.set.n) or 3
    local o = { "S:ph += G:i;  S:ph >= 1 ? S:ph -= 1;  S:w += 1;  S:w >= 16384 ? S:w = 0;  M:b[S:w] = I:in + S:last * K:fb;  t2 = 0;" }
    for i = 0, n - 1 do o[#o + 1] = ("t1 = S:w - G:d - G:w * (0.5 + 0.5 * sin(6.2831853 * (S:ph + %.6g + C:ch * K:width * %.6g)));%s  t1 < 1 ? t1 += 16384;  t2 += ch_cu(M:b, t1);"):format(i / n, n == 1 and .25 or .5 / n, c.has("mod") and "  t1 -= max(I:mod, -1) * G:w;  t1 = min(max(t1, S:w - 16000), S:w - 2);" or "") end
    o[#o + 1] = ("t2 *= %.6g;  S:last = t2;  S:out = I:in * (1 - K:mix) + t2 * G:l * K:mix;"):format(n == 1 and 1 or 1 / math.sqrt(n))
    return table.concat(o, "\n")
  end })

-- Pluck: a string (or a bar) as a loop: a delay as long as one wave, a filter that takes the highs away, all-passes that
-- set the higher harmonics apart (Stiff), and as much loss as Decay asks. The length makes up for what the filters delay,
-- so it stays in tune. Decay is the time to -60 dB at middle C, longer below it and shorter above. Position: the place
-- where the string is struck, heard as a comb. Cable on `in`: any other sound strikes the string.
def("pluck", 1, { name = "Pluck", audio = true, lib = "pluck", ins = { "pitch", "gate", "in" }, outs = { "out" }, mem = 8192,
  knobs = { { "tune", "Tune (st)", 0, -48, 48, .01 }, { "decay", "Decay (s)", 3, .05, 30, .01, LOG(3) }, { "damp", "Damp", .4, 0, 1, .001 }, { "hard", "Hardness", .6, 0, 1, .001 }, { "pos", "Position", .2, .02, .5, .001 }, { "stiff", "Stiffness", 0, 0, 1, .001 }, { "rel", "Release (ms)", 150, 5, 5000, 1, LOG(200) }, { "vel", "Velocity", .6, 0, 1, .001 } },
  set = { hit = "pick", key = "on", ring = "off" }, opts = { { "hit", { "pick", "noise" } } },
  togs = { { "key", "KEYS", "Every note strikes the string and sets its pitch, without a cable" }, { "ring", "RING", "On: rings on after the note is let go. Off: goes out in the time of Release" } },
  hears = on "key", voiced = on "key", holds = "S:lv > 0.00005 && S:off < 1.6 * max(K:decay, K:rel * 0.001) * SR / 8",
  tick = "G:oct = K:tune / 12;",
  code = function(c)
    local note, noise = hears(c, "key"), c.set.hit == "noise"
    local o = {} local function add(x) o[#o + 1] = x end
    local t = {} if note then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "G:oct"
    local held = note and c.set.ring ~= "on"
    -- struck: the start of a note, or a gate that goes up
    add("t9 = 0;")
    if note then add("S:vc_gate > 0.5 ? ( S:was < 0.5 ? t9 = 1;  S:was = 1; ) : S:was = 0;") end
    if c.has("gate") then add("I:gate > 0.5 ? ( S:wg < 0.5 ? t9 = 1;  S:wg = 1; ) : S:wg = 0;") end
    add((c.audio("pitch") and "" or "tf || t9 || S:per == 0 ? ") .. "(\n  t1 = " .. table.concat(t, " + ") .. ";  t2 = K:damp + K:decay * 7 + K:stiff * 131" .. (held and " + (S:vc_gate < 0.5) * (977 + K:rel)" or "") .. ";\n  t1 != S:pv || t2 != S:sv ? ( S:pv = t1;  S:sv = t2;")
    add("    S:per = min(max(SR / (261.6255653 * exp(t1 * 0.69314718056)), 6), 8180);  t3 = 6.28318530718 / S:per;  t4 = max(K:decay * exp(-0.277 * t1), 0.02);  t5 = S:per / SR * 6.90775528;")
    add("    t6 = exp(-t5 / t4 * (exp(6.2 * K:damp) - 1));  S:q = (1 - t6) / (1 + t6);" .. (held and "  S:vc_gate < 0.5 ? t4 = min(t4, K:rel * 0.001);" or ""))
    add("    t7 = cos(t3);  t8 = sin(t3);  S:q = min(S:q, 0.985);  S:g = min(exp(-t5 / t4) * sqrt(1 - 2 * S:q * t7 + S:q * S:q) / (1 - S:q), 0.99999);")
    add("    t6 = 0.11 * S:per;  S:a = K:stiff > 0.0005 ? max(-0.97 * sqrt(K:stiff), (1 - t6) / (1 + t6)) : 0;  S:a > -0.001 ? S:a = 0;")
    add("    S:d = S:per - atan2(S:q * t8, 1 - S:q * t7) / t3 - (S:a < 0 ? 4 * (1 - 2 * atan2(S:a * t8, 1 + S:a * t7) / t3) : 0);  S:d = min(max(S:d, 2.001), 8180);" .. (c.has("in") and "  S:ig = min(1.5 * sqrt(1 - min(exp(-t5 / t4), 0.99999)), 1);" or ""))
    add("  );\n);")
    -- (a new string is still: the memory may hold an older note. Struck again: it goes on under it)
    add("S:on == 0 ? ( S:on = 1;  S:w = 0;  memset(M:b + 8192 - ceil(S:per) - 8, 0, ceil(S:per) + 8);  memset(M:b, 0, 8); );")
    local vel = note and "S:vc_vel" or "1"
    add("t9 ? (\n  t1 = min(max(K:hard + (" .. vel .. " - 0.7) * 0.6 * K:vel, 0), 1);  S:e = 0;  S:amp = 1 - K:vel + K:vel * " .. vel .. ";")
    if noise then add("  S:len = S:per;  S:hf = 1 - exp(-6.2831853 * min(250 * exp(4.4 * t1), SR * 0.45) / SR);  S:amp *= 0.38 / sqrt(S:hf / (2 - S:hf)) ^ 0.7;\n);")
    else add("  S:len = min(max(0.005 * exp(-3.9 * t1) * SR, 2.5), 0.9 * S:per);  S:amp *= 0.55 * (S:per / S:len) ^ 0.1;\n);") end
    -- (what comes in strikes it as long as the note is held)
    if c.has("in") and note then add("S:ix += ((S:vc_gate > 0.5) - S:ix) * 0.004;") end
    add("t5 = " .. (c.has("in") and "I:in * S:ig" .. (note and " * S:ix" or "") or "0") .. ";")
    if noise then add("S:amp > 0 ? ( S:nf += ((S:e < S:len ? rand(2) - 1 : 0) - S:nf) * S:hf;  t5 += S:nf * S:amp;  S:e += 1;  S:e > S:len * 3 + 200 ? S:amp = S:nf = 0; );")
    else add("S:amp > 0 ? ( S:e += 1;  S:e < S:len ? t5 += S:amp * (0.5 - 0.5 * cos(6.2831853 * S:e / S:len)) : S:amp = 0; );") end
    add("t1 = pl_cu(M:b, S:w + 8192 - S:d);  S:f = t1 + (S:f - t1) * S:q;  t1 = S:f;")
    local ap = {} for i = 1, 4 do ap[i] = ("t2 = S:a * t1 + S:z%d;  S:z%d = t1 - S:a * t2;  t1 = t2;"):format(i, i) end
    add("S:a < 0 ? ( " .. table.concat(ap, "  ") .. " );")
    add("t1 = t1 * S:g + t5;  M:b[S:w] = t1;")
    add("S:out = t1 - pl_cu(M:b, S:w + 8192 - max(K:pos * S:per, 2.001));  S:w = (S:w + 1) & 8191;")
    add("t1 = abs(S:out);  S:lv = max(t1, S:lv * (1 - 12 / SR));" .. (note and "  tf ? ( S:vc_gate < 0.5 ? S:off += 1 : S:off = 0; );" or ""))
    return table.concat(o, "\n")
  end })

-- Glide: how the keys are played, for all modules at once (no cables). It moves vc_pitch, the pitch every module reads.
-- poly: as many notes as Voices. mono: one, each starts again. legato: one, a note played while another is held goes on in
-- the same sound. The note stack for mono and legato is in grid_gen.lua. Glide is a time, the same for near and far notes.
def("glide", 1, { name = "Glide", keys = true, ins = {}, outs = {}, voiced = always,
  knobs = { { "time", "Glide (ms)", 80, 0, 5000, .1, LOG(200) }, { "bend", "Bend range (st)", 2, 0, 48, 1 } },
  set = { mode = "poly", tied = "off" }, opts = { { "mode", { "poly", "mono", "legato" } } },
  togs = { { "tied", "TIED ONLY", "On: glides only to a note played while another is held. Off: always" } },
  code = function(c)
    if c.right then return "0;" end
    return "S:on == 0 ? ( S:on = 1;  S:nt = S:vc_note;  S:gn = S:gl = H:on" .. (c.set.tied == "on" and " && ntie" or "") .. [[ ? H:p - (S:vc_note - 60) / 12 : 0; )
: S:nt != S:vc_note ? ( S:nt = S:vc_note;  S:gn = S:gl = S:vc_pitch - (S:vc_note - 60) / 12; );
S:gl != 0 ? ( t1 = max(K:time, 0) * 0.001 * SR;  abs(S:gl) * t1 <= abs(S:gn) * 1.000001 ? S:gl = 0 : S:gl -= S:gn / t1; );
S:vc_pitch = (S:vc_note - 60) / 12 + S:gl;
S:vc_key == lastv ? ( H:p = S:vc_pitch;  H:on = 1; );]] end })

-- a row of values, one after the other. S:ph counts steps; the clock, the place in the song and the swing are those of the LFO.
-- A knob with pic = true has its place in the picture instead of a knob. gate: open for the first part of every step
-- (Length); a step all the way down is a rest. NOTES: whole semitones, 1 = an octave, and a rest keeps the last pitch.
do local SK = { { "rate", "Rate", 1, .02, 40, .01, LOG(1) }, { "glide", "Glide", 0, 0, 1, .001 }, { "len", "Length", .5, 0, 1, .001 }, { "swing", "Swing", 0, -1, 1, .01 } }
for i, v in ipairs { 1, .3, .6, .3, .8, .3, .6, .1, 1, .3, .6, .3, .8, .5, .3, .1 } do SK[#SK + 1] = { "s" .. i, "Step " .. i, v, 0, 1, .001, pic = true } end
-- item number `x` (from a) of a row of knobs
local function nth(x, name, a, b) if a == b then return "K:" .. name .. a end local m = (a + b) // 2 return ("(%s < %d ? %s : %s)"):format(x, m, nth(x, name, a, m), nth(x, name, m + 1, b)) end
def("steps", 1, { name = "Steps", chan = true, ins = { "gate", "rate", "phase" }, outs = { "out", "gate" }, keyed = { gate = true }, knobs = SK,
  set = { n = "16", clock = "1/16", feel = "straight", dir = "fwd", note = "off", bi = "off", semi = "off", once = "off" },
  opts = { { "n", { "4", "8", "12", "16" }, "Steps" }, { "clock", { "hz", "1/2", "1/4", "1/8", "1/16", "1/32" } }, { "feel", { "straight", "dotted", "triplet" }, when = function(set) return set.clock ~= "hz" end }, { "dir", { "fwd", "back", "ping", "random" } } },
  togs = { { "note", "NOTE", "On: every note its own, from the first step. Off: one for all; in note values it follows the song", synth = true }, { "bi", "+ / -", "On: from -1 to 1. Off: from 0 to 1" }, { "semi", "SEMI", "Whole semitones, for a cable to pitch: 12 up, and with + / - also 12 down" }, { "once", "ONCE", "Goes through once and stays at the last step" }, fxn("NOTE", "Starts again with every note") },
  hears = on "fxn", voiced = on "note", tick = function(c) return lfo_inc(c) end, show = "S:ix",
  block = function(c) return c.set.clock ~= "hz" and lfo_inc(c) .. (lfo_lock(c) and "\nH:bk += 1;  H:bt = (play_state & 1) ? beat_position * K:rate / (" .. lfo_beats(c.set) .. ") : -1;" or "") end,
  code = function(c) local n, dir, own = tonumber(c.set.n), c.set.dir, lfo_note(c) or c.has("gate") local s = {} local function add(x) s[#s + 1] = x end
    if c.has("gate") then add "I:gate > 0.5 && S:g <= 0.5 ? S:ph = S:go = 0;  S:g = I:gate;" end
    if lfo_lock(c) then add "S:sk != H:bk ? ( S:sk = H:bk;  H:bt >= 0 ? S:ph = H:bt; );" end
    add "t1 = S:ph + 0.000001;"
    if c.set.clock ~= "hz" then add "abs(K:swing) > 0.001 ? ( t2 = 2 * floor(t1 * 0.5);  t1 -= t2;  t3 = 1 + 0.5 * K:swing;  t1 = t2 + (t1 < t3 ? t1 / t3 : 1 + (t1 - t3) / (2 - t3)); );" end
    if c.has("phase") then add(("t1 += I:phase * %d;"):format(n)) end
    if c.set.once == "on" then add(("t1 = min(t1, %d - 0.000001);"):format(n)) end
    add "t2 = floor(t1);  t3 = t1 - t2;"
    -- which one is step number `x`
    local function which(x) if dir == "random" then return ("t4 = sin((%s) * 12.9898 + 4.1) * 43758.5453;  t4 = floor((t4 - floor(t4)) * %d);"):format(x, n) end
      local per = dir == "ping" and 2 * n - 2 or n
      return ("t4 = %s;  t4 -= %d * floor(t4 / %d);"):format(x, per, per) .. (dir == "back" and ("  t4 = %d - t4;"):format(n - 1) or dir == "ping" and ("  t4 >= %d ? t4 = %d - t4;"):format(n, per) or "") end
    local semi, bi = c.set.semi == "on", c.set.bi == "on"
    local function form(x) local y = bi and "(2 * " .. x .. " - 1)" or x return semi and "floor(" .. y .. " * 12 + 0.5) / 12" or y end
    add("tf || S:go == 0 || S:nr != t2 ? (\n  " .. which("t2 - 1") .. "  t5 = " .. nth("t4", "s", 1, n) .. ";\n  " .. (semi and "t5 > 0.004 ? S:pv = " or "S:pv = ") .. form("t5") .. ";")
    add("  " .. which("t2") .. "  S:ix = t4;  t5 = " .. nth("t4", "s", 1, n) .. ";\n  S:on = t5 > 0.004;  " .. (semi and "S:on ? S:cu = " or "S:cu = ") .. form("t5") .. (semi and " : S:cu = S:pv;" or ";"))
    add("  " .. (own and "t2 < 1 || " or "") .. "S:go == 0 ? S:pv = S:cu;  S:go = 1;  S:nr = t2;\n);")
    add "S:out = t3 < K:glide ? S:pv + (S:cu - S:pv) * t3 / K:glide : S:cu;"
    add("S:gate = S:on && (t3 < K:len || K:len >= 0.999)" .. (lfo_note(c) and " && S:vc_gate > 0.5" or "") .. (c.set.once == "on" and (" && t1 < %d - 0.00001"):format(n) or "") .. ";")
    add("S:ph += G:inc" .. (c.has("rate") and " * exp(I:rate * 0.69314718056)" or "") .. ";")
    return table.concat(s, "\n") end })

-- an envelope with 2 to 8 points of its own. S:i = the point it is going to, S:p how far, S:b where it came from.
-- hold: waits at point `at` until the note is let go; loop: goes round up to there; once: goes through whatever the note does.
-- After the last point it stays there while the note lasts, then falls to 0 in 10 ms, so a voice never stops with a click.
local PK = { { "time", "Speed", 1, .1, 10, .001, LOG(1) }, { "vel", "Velocity", .6, 0, 1, .001 } }
local dt, dl, dc = { 5, 140, 260, 400, 200, 200, 200, 200 }, { 1, .45, .7, 0, 0, 0, 0, 0 }, { 0, -.5, 0, -.5, 0, 0, 0, 0 }
for i = 1, 8 do PK[#PK + 1] = { "t" .. i, "Time " .. i .. " (ms)", dt[i], .1, 10000, .1, LOG(300), pic = true } end
for i = 1, 8 do PK[#PK + 1] = { "l" .. i, "Level " .. i, dl[i], 0, 1, .001, pic = true } end
for i = 1, 8 do PK[#PK + 1] = { "c" .. i, "Curve " .. i, dc[i], -1, 1, .001, pic = true } end
def("points", 1, { name = "Envelope", ins = { "in", "gate" }, outs = { "out", "env" }, pass = { "in" }, slow = { env = true }, same = { env = true }, holds = "S:st > 0", knobs = PK,
  set = { n = "4", at = "3", mode = "hold", note = "on" },
  opts = { { "mode", { "hold", "loop", "once" } }, { "n", { "2", "3", "4", "5", "6", "7", "8" }, "Points" }, { "at", { "1", "2", "3", "4", "5", "6", "7", "8" }, "Hold at", when = function(set) return set.mode ~= "once" end } },
  togs = { { "note", "NOTE", "Starts with every note, without a cable" } }, hears = on "note", voiced = on "note", tick = "G:sp = 1000 * K:time / SR;  G:fd = 100 / SR;", show = "S:st > 0 ? S:i + S:p : 0",
  code = function(c)
    if c.right then return "S:out = I:in * L:env;" end
    local note, n, mode = c.set.note == "on", tonumber(c.set.n), c.set.mode local at = mode == "once" and n or math.min(tonumber(c.set.at), n)
    local g = note and (c.has("gate") and "max(S:vc_gate, I:gate)" or "S:vc_gate") or "I:gate"
    local s = {} local function add(x) s[#s + 1] = x end
    add("t1 = " .. g .. ";\nt1 > 0.5 ? ( S:g <= 0.5 ? ( S:st = 1;  S:i = 1;  S:p = 0;  S:b = S:e;  S:j = 0; ); )")
    if mode ~= "once" then add((": S:g > 0.5 && S:st > 0 && S:st < 4 && S:i <= %d ? ( S:p = 0;  S:b = S:e;  %s );"):format(at, at < n and ("S:i = %d;  S:st = 1;"):format(at + 1) or "S:st = 4;")) else add ";" end
    add "S:g = t1;"
    add("S:st == 1 ? (\n  tf || S:j != S:i ? ( S:j = S:i;  t2 = S:i - 1;  S:d = G:sp / " .. nth("t2", "t", 1, n) .. ";  S:l = " .. nth("t2", "l", 1, n) .. ";  S:c = " .. nth("t2", "c", 1, n) .. "; );")
    add("  S:p += S:d;\n  S:p >= 1 ? ( S:e = S:b = S:l;  S:p = 0;")
    add(("    S:i == %d%s ? ( %s ) : S:i >= %d ? S:st = 3 : S:i += 1;"):format(at, mode == "once" and " && 0" or " && S:g > 0.5", mode == "loop" and "S:i = 1;" or "S:st = 2;", n))
    add("  ) : (\n    t2 = S:p;  S:c > 0.001 ? t2 = t2 ^ (1 + 5 * S:c) : S:c < -0.001 ? t2 = 1 - (1 - t2) ^ (1 - 5 * S:c);  S:e = S:b + (S:l - S:b) * t2;\n  );")
    add(") : S:st == 2 || S:st == 3 ? (\n  tf ? ( t2 = S:i - 1;  S:l = " .. nth("t2", "l", 1, n) .. "; );  S:e += (S:l - S:e) * G:fd * 4;" .. "  S:st == 3 && S:g <= 0.5 ? S:st = 4;")
    add(") : S:st == 4 ? ( S:e -= G:fd;  S:e <= 0 ? ( S:e = 0;  S:st = 0; ); );")
    add((note and "S:env = S:e * (1 - K:vel + K:vel * S:vc_vel);" or "S:env = S:e;") .. "\nS:out = " .. (c.has("in") and "I:in * S:env" or "S:env") .. ";")
    return table.concat(s, "\n") end })
end

-- More shapes and colours --------------------------------------------------------------------------------------------
-- Folder: what goes over the top is folded back. Worked out as the mean over the way from the last sample to this one
-- (a known way against aliasing), so it stays clean without 2x. A slow high-pass takes out what Bias shifts.
def("fold", 1, { name = "Wavefolder", audio = true, ins = { "in", "mod" }, outs = { "out" },
  knobs = { { "fold", "Fold", 3, 0, 16, .001, LOG(3) }, { "mod", "Mod", 4, -16, 16, .001 }, { "bias", "Bias", 0, -1, 1, .001 }, { "mix", "Mix", 1, 0, 1, .001 } },
  set = { shape = "sine" }, opts = { { "shape", { "sine", "tri" } } }, tick = "G:r = 1 - 31.4159 / SR;",
  code = function(c)
    local o = "t1 = I:in * " .. (c.has("mod") and "max(K:fold + I:mod * K:mod, 0)" or "K:fold") .. " + K:bias;  S:go == 0 ? S:u = t1;\n"
    if c.set.shape == "sine" then o = o .. "t2 = (t1 + S:u) * 0.785398163397;  t3 = (t1 - S:u) * 0.785398163397;  S:u = t1;  t4 = sin(t2);  abs(t3) > 0.0001 ? t4 *= sin(t3) / t3;"
    else o = o .. [[
t2 = (t1 + 1) * 0.25;  t2 = (t2 - floor(t2)) * 4 - 1;  t3 = t2 <= 1 ? t2 * t2 * 0.5 : 1 - (2 - t2) * (2 - t2) * 0.5;  t5 = t1 - S:u;
abs(t5) > 0.0001 && S:go ? t4 = (t3 - S:p) / t5 : t4 = t2 <= 1 ? t2 : 2 - t2;
S:u = t1;  S:p = t3;]] end
    return o .. "\nS:go == 0 ? ( S:go = 1;  S:x = t4; );  S:y = t4 - S:x + S:y * G:r;  S:x = t4;\nS:out = S:y * K:mix + (I:in + S:d) * 0.5 * (1 - K:mix);  S:d = I:in;"
  end })

-- Ring Mod: ring and AM with its own sine or with what comes in at `by`. up / down: every harmonic the same number of Hz
-- higher or lower; for that two rows of all-passes make a copy that lags a quarter turn
local HA, HB = { .6923878, .9360654322959, .9882295226860, .9987488452737 }, { .4021921162426, .8561710882420, .9722909545651, .9952884791278 }
def("ring", 1, { name = "Ring Mod", audio = true, ins = { "in", "by", "mod" }, outs = { "out" },
  knobs = { { "hz", "Frequency (Hz)", 220, .1, 8000, .01, LOG(200), when = function(s) return s.key ~= "on" end }, { "ratio", "Ratio", 1.5, .125, 16, .001, LOG(2), when = function(s) return s.key == "on" end }, { "mod", "Mod (oct)", 1, -8, 8, .01 }, { "mix", "Mix", 1, 0, 1, .001 } },
  set = { mode = "ring", key = "off" }, opts = { { "mode", { "ring", "am", "up", "down" } } }, togs = { { "key", "KEYS", "The frequency follows the notes: the note times Ratio" } },
  hears = on "key", voiced = on "key",
  code = function(c)
    local m, key = c.set.mode, hears(c, "key") local shift = m == "up" or m == "down" local by = c.has("by") and not shift local o = {}
    if not by then
      local t = {} if key then t[1] = NOTE end if c.has("mod") then t[#t + 1] = "I:mod * K:mod" end
      local f = (c.set.key == "on" and "261.6255653 * K:ratio" or "K:hz") .. " / SR" .. (#t > 0 and " * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056)" or "")
      o[1] = (c.audio("mod") and "S:inc = " .. f or "tf || S:go == 0 ? ( S:go = 1;  S:inc = " .. f .. "; )") .. ";  S:ph += S:inc;  S:ph -= floor(S:ph);  t1 = S:ph * 6.28318530718;" end
    if not shift then o[#o + 1] = "t2 = I:in * " .. (m == "am" and (by and "(0.5 + 0.5 * I:by)" or "(0.5 + 0.5 * sin(t1))") or by and "I:by" or "sin(t1)") .. ";"
    else for _, q in ipairs { { "a", HA }, { "b", HB } } do local n = q[1] o[#o + 1] = "t3 = I:in;"
        for i = 1, 4 do local a, b = "S:" .. n .. (i - 1), "S:" .. n .. i o[#o + 1] = ("t4 = %.13g * (t3 + %sy) - %sx;  "):format(q[2][i] ^ 2, b, a) .. (i == 1 and ("%sx = %sw;  %sw = t3;  "):format(a, a, a) or "%s")
          -- (what one stage remembers of its input is what the stage before it gave)
          o[#o] = i == 1 and o[#o] .. ("t5 = %sy;  %sy = %sz;  %sz = t4;  t3 = t4;"):format(b, b, b, b) or (("t4 = %.13g * (t3 + %sy) - t5;  t5 = %sy;  %sy = %sz;  %sz = t4;  t3 = t4;"):format(q[2][i] ^ 2, b, b, b, b, b)) end
        o[#o + 1] = n == "a" and "t6 = S:l;  S:l = t3;" or "t7 = t3;" end
      o[#o + 1] = "t2 = t6 * cos(t1) " .. (m == "up" and "+" or "-") .. " t7 * sin(t1);" end
    o[#o + 1] = "S:out = I:in * (1 - K:mix) + t2 * K:mix;" return table.concat(o, "\n")
  end })

-- Comb: a tuned echo of one wave long. In tune: the delay makes up for what Damp adds. odd: turned over every round, which
-- leaves the odd harmonics (hollow, like a tube)
def("comb", 1, { name = "Comb", audio = true, lib = "pluck", ins = { "in", "mod" }, outs = { "out" }, mem = 8192,
  knobs = { { "hz", "Frequency (Hz)", 261.63, 20, 8000, .01, LOG(400) }, { "fb", "Feedback", .9, 0, .999, .001 }, { "damp", "Damp", .25, 0, 1, .001 }, { "mod", "Mod (oct)", 1, -8, 8, .01 }, { "mix", "Mix", .7, 0, 1, .001 } },
  set = { sort = "all", key = "on" }, opts = { { "sort", { "all", "odd" } } }, togs = { { "key", "KEYS", "Follows the notes. Frequency is then the one at middle C" } },
  hears = on "key", voiced = on "key", tick = "G:q = exp(-6.28318530718 * min(20000 * exp(-4.6 * K:damp), SR * 0.45) / SR);",
  code = function(c)
    local odd, t = c.set.sort == "odd", {} if hears(c, "key") then t[1] = NOTE end if c.has("mod") then t[#t + 1] = "I:mod * K:mod" end
    return (c.audio("mod") and "" or "tf || S:go == 0 ? ") .. "(\n  t1 = K:hz" .. (#t > 0 and " * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056)" or "") .. ";  t2 = min(max(t1, SR / 8000), SR * 0.24) / SR;  t3 = t2 * 6.28318530718;  t4 = cos(t3);\n" ..
      "  S:g = min(K:fb * sqrt(1 - 2 * G:q * t4 + G:q * G:q) / (1 - G:q), 0.9995);  S:to = max(" .. (odd and "0.5" or "1") .. " / t2 - atan2(G:q * sin(t3), 1 - G:q * t4) / t3, 2.001);  S:l = sqrt(1 - S:g);\n);\n" ..
      "S:go == 0 ? ( S:go = 1;  S:d = S:to;  memset(M:b, 0, 8192); );  S:d += (S:to - S:d) * " .. (c.audio("mod") and "1" or "0.03") .. ";\n" ..
      "t1 = pl_cu(M:b, S:w + 8192 - S:d);  S:f = t1 + (S:f - t1) * G:q;  t2 = I:in " .. (odd and "-" or "+") .. " S:f * S:g;  M:b[S:w] = t2;  S:w = (S:w + 1) & 8191;\nS:out = I:in * (1 - K:mix) + t2 * S:l * K:mix;"
  end })

-- Resonator: a body that rings along with what comes in, or that every note strikes when nothing does. A row of partials, each
-- a decaying sine (LIB_TEXT.reson). Tones: how many bodies, tuned to the key; `last`: how fast the material goes out by itself.
local BODY = { string = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, last = 1 }, tube = { 1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, last = .7 },
  wood = { 1, 3.93, 9.24, 2.01, 16.3, 5.9, 25.4, 12.1, 36.5, 20.2, 30.8, 42, last = .22, g = { 1, .7, .4, .15, .3, .1, .2, .1, .15, .1, .1, .1 } },
  glass = { 1, 1.004, 2.32, 2.328, 4.25, 4.265, 6.63, 6.65, 9.38, 9.41, 12.22, 15.5, last = 1.3, g = { 1, .7, .8, .6, .6, .45, .5, .35, .4, .3, .3, .25 } },
  bell = { 1, 2, 1.183, .5, 1.506, 2.514, 3.011, 2.662, 4.166, 5.433, 6.796, 8.215, last = 1.6, g = { 1, .9, .8, .6, .45, .5, .5, .35, .4, .3, .25, .2 } },
  drum = { 1, 1.593, 2.135, 2.295, 2.653, 2.917, 3.155, 3.5, 3.598, 4.06, 4.6, 5.13, last = .16 } }
L.bodies = BODY
local TONES = { one = { 1, 12 }, ["5th"] = { 2, 7 }, chord = { 4, 6 }, scale = { 7, 4 } }
def("reson", 1, { name = "Resonator", audio = true, lib = "reson", scale = true, wide = 196, ins = { "in", "pitch", "gate" }, outs = { "out" },
  knobs = { { "tune", "Tune (st)", 0, -48, 48, .01 }, { "decay", "Decay (s)", 3, .05, 30, .01, LOG(3) }, { "damp", "Damp", .35, 0, 1, .001 }, { "tone", "Tone", .6, 0, 1, .001 }, { "pos", "Position", .27, .02, .5, .001 }, { "warp", "Stretch", 0, -1, 1, .001 },
    { "mix", "Mix", 1, 0, 1, .001 }, { "width", "Width", .6, 0, 1, .001 }, { "rel", "Release (ms)", 300, 5, 5000, 1, LOG(200), when = function(set) return set.key == "on" and set.ring ~= "on" end },
    { "mask", "Tones", 2741, 0, 4095, 1, pic = true }, { "root", "Root", 0, 0, 11, 1, pic = true }, { "follow", "Project key", 1, 0, 1, 1, pic = true } },
  set = { body = "string", tones = "one", key = "on", ring = "off", stereo = "on" }, opts = { { "body", { "string", "tube", "wood", "glass", "bell", "drum" } }, { "tones", { "one", "5th", "chord", "scale" }, "Tones" } },
  togs = { { "key", "KEYS", "Follows the notes. Off: tuned to the root of the key below" }, { "ring", "RING", "On: rings on after the note is let go. Off: goes out in the time of Release", when = on "key" }, { "stereo", "ST", "The partials spread from left to right (knob Width)", synth = true } },
  hears = on "key", voiced = on "key", stereo = on "stereo", holds = "S:lv > 0.00005 && S:off < 1.6 * max(K:decay, K:rel * 0.001) * SR / 8",
  nest = (function() local t = {} for i = 1, 7 do for k = 1, 12 do t["m" .. i .. "x" .. k] = { "a", "b", "c", "s", "gi", "gs", "pl", "pr" } end end return t end)(),
  code = function(c)
    local s, o = c.set, {} local function w(x) o[#o + 1] = x end if c.right and not c.fx then return "S:out = L:r;" end
    local note, body, nt = hears(c, "key"), BODY[s.body] or BODY.string, TONES[s.tones] or TONES.one local st = s.stereo == "on" or c.fx
    local hit, held = not c.has("in") or c.has("gate"), note and s.ring ~= "on"
    w("t9 = 0;")
    if hit and note and not c.has("in") then w("S:vc_gate > 0.5 ? ( S:was < 0.5 ? t9 = 1;  S:was = 1; ) : S:was = 0;") end
    if c.has("gate") then w("I:gate > 0.5 ? ( S:wg < 0.5 ? t9 = 1;  S:wg = 1; ) : S:wg = 0;") end
    local t = { note and "(" .. NOTE .. ") * 12" or "P:root - 12" } if c.has("pitch") then t[#t + 1] = "I:pitch * 12" end t[#t + 1] = "K:tune"
    -- where every partial is: only worked out again when something changed
    w("tf || S:go == 0 ? (\n  t1 = " .. table.concat(t, " + ") .. ";  t2 = K:damp + K:decay * 7 + K:tone * 131 + K:pos * 1171 + K:warp * 9733 + K:width * 71777 + P:mask * 13.7" .. (held and " + (S:vc_gate < 0.5) * (977777 + K:rel)" or "") .. ";\n  t1 != S:pv || t2 != S:sv || S:go == 0 ? ( S:pv = t1;  S:sv = t2;  S:go = 1;")
    w("    t3 = max(K:decay * exp(-0.0231 * t1), 0.02) * " .. body.last .. ";" .. (held and "  S:vc_gate < 0.5 ? t3 = min(t3, K:rel * 0.001);" or ""))
    if nt[1] > 2 then w("    t5 = floor(t1 + 0.5);  t6 = floor(P:mask + 0.5) & 4095;  t6 == 0 ? t6 = 4095;") end
    local deg = 0 local function climb(n) for _ = 1, n do w("    t7 = 0;  loop(12, t7 ? 0 : ( t5 += 1;  t6 & (1 << (t5 - 12 * floor(t5 / 12))) ? t7 = 1; ));") end end
    w("    rs_sum = 0;")
    for i = 1, nt[1] do
      if i == 1 then w("    t4 = t1;") elseif nt[1] == 2 then w("    t4 = t1 + 7;") elseif nt[1] == 4 and i == 4 then w("    t4 = t1 + 12;") else climb(nt[1] == 4 and 2 or 1) w("    t4 = t5 + (t1 - floor(t1 + 0.5));") end
      w("    t8 = 1643.8351788 * exp(t4 * 0.057762265) / SR;")
      for k = 1, nt[2] do local side = ((i + k) % 2 == 0 and 1 or -1) * (k == 1 and nt[1] == 1 and 0 or 1)
        w(("    N:m%dx%d.rs_set(t8, %.6g, %.6g, %.6g, t3, K:damp, K:tone, K:pos, K:warp, %s);"):format(i, k, body[k], s.body == "string" and body[k] or s.body == "tube" and body[k] or k, (body.g or {})[k] or 1, st and side ~= 0 and ("%d * K:width"):format(side) or "0")) end end
    w(("    S:sc = %.6g / sqrt(max(rs_sum, 0.0001));\n  );\n);"):format(0.62))
    -- struck: a short soft push, shorter and so brighter with Tone and with a harder touch
    if hit then
      w("t9 ? ( S:e = 0;  S:amp = " .. (note and "0.25 + 0.75 * S:vc_vel" or "1") .. ";  S:len = max(0.004 * exp(-3.6 * min(K:tone" .. (note and " + (S:vc_vel - 0.7) * 0.5" or "") .. ", 1)) * SR, 3); );")
      w("t6 = 0;  S:amp > 0 ? ( S:e += 1;  S:e < S:len ? t6 = S:amp * (1 - cos(6.2831853 * S:e / S:len)) / S:len : S:amp = 0; );")
    end
    if c.has("in") and note then w("S:ix += ((S:vc_gate > 0.5) - S:ix) * 0.004;") end
    local dry = c.has("in") and (c.voice and not c.fx and c.st("in") and "(I:in + O:in) * 0.5" or "I:in")
    w("t5 = " .. (dry and dry .. (note and " * S:ix" or "") or "0") .. ";  rs_l = rs_r = 0;")
    for i = 1, nt[1] do for k = 1, nt[2] do w(("N:m%dx%d.rs_%s;"):format(i, k, not dry and "hit(t6)" or hit and "both(t5, t6)" or "run(t5)")) end end
    -- (a tone that hits a partial exactly builds up a lot: rounded off above 0.5, never over 1)
    local function lim(a, b) return ("%s = %s * S:sc;  t2 = abs(%s);  t2 > 0.5 ? %s = (%s > 0 ? 1 : -1) * (0.5 + (t2 - 0.5) / (1 + (t2 - 0.5) * 2));"):format(a, b, a, a, a) end
    if c.fx then w(lim("t1", "(C:ch ? rs_r : rs_l)")) else w(lim("t1", "rs_l")) if st then w(lim("t3", "rs_r")) end end
    local mix = dry and " * (1 - K:mix) + " or nil
    w("S:out = " .. (mix and "I:in" .. mix .. "t1 * K:mix" or "t1") .. ";") if st and not c.fx then w("S:r = " .. (mix and (c.st("in") and "O:in" or "I:in") .. mix .. "t3 * K:mix" or "t3") .. ";") end
    w("t1 = abs(t1)" .. (st and not c.fx and " + abs(t3)" or "") .. ";  S:lv = max(t1, S:lv * (1 - 12 / SR));" .. (note and "  tf ? ( S:vc_gate < 0.5 ? S:off += 1 : S:off = 0; );" or ""))
    return table.concat(o, "\n")
  end })

-- Formant: three band-passes where a mouth has them, for a e i o u and everything in between
local VOW = { low = { { 600, 1040, 2250, -4, -5 }, { 400, 1620, 2400, -6, -5 }, { 250, 1750, 2600, -14, -8 }, { 400, 750, 2400, -6, -11 }, { 350, 600, 2400, -9, -16 } },
  mid = { { 650, 1080, 2650, -3, -4 }, { 400, 1700, 2600, -7, -6 }, { 290, 1870, 2800, -8, -9 }, { 400, 800, 2600, -5, -7 }, { 350, 600, 2700, -9, -9 } },
  high = { { 800, 1150, 2900, -3, -14 }, { 350, 2000, 2800, -9, -8 }, { 270, 2140, 2950, -6, -12 }, { 450, 800, 2830, -6, -11 }, { 325, 700, 2700, -8, -16 } } }
L.vowels = VOW
def("formant", 1, { name = "Formant", audio = true, ins = { "in", "mod" }, outs = { "out" },
  knobs = { { "vow", "Vowel", 0, 0, 4, .001 }, { "size", "Shift (st)", 0, -24, 24, .01 }, { "sharp", "Sharpness", .5, 0, 1, .001 }, { "mod", "Mod", 2, -4, 4, .001 }, { "mix", "Mix", 1, 0, 1, .001 } },
  set = { voice = "mid" }, opts = { { "voice", { "low", "mid", "high" } } }, tick = "G:s = exp(K:size * 0.057762265);  G:k = 0.16 * exp(1.386 * (1 - 2 * K:sharp));",
  code = function(c)
    local v, o = VOW[c.set.voice] or VOW.mid, {} local function pick(k, f) local t = "" for i = 1, 4 do t = t .. ("t2 == %d ? %.6g : "):format(i - 1, f(v[i][k])) end return t .. ("%.6g"):format(f(v[5][k])) end
    -- a value between two vowels: the first plus so much of the step
    local function between(k, f) local a, d = pick(k, f), "" for i = 1, 3 do d = d .. ("t2 == %d ? %.6g : "):format(i - 1, f(v[i + 1][k]) - f(v[i][k])) end return "(" .. a .. ") + t3 * (" .. d .. ("%.6g)"):format(f(v[5][k]) - f(v[4][k])) end
    o[1] = "tf || S:go == 0 ? ( S:go = 1;  t1 = min(max(K:vow" .. (c.has("mod") and " + I:mod * K:mod" or "") .. ", 0), 4);  t2 = min(floor(t1), 3);  t3 = t1 - t2;"
    for i = 1, 3 do o[#o + 1] = ("  t4 = tan(3.14159265359 * min(exp(%s) * G:s, SR * 0.4) / SR);  S:k%d = G:k%s;  S:a%d = 1 / (1 + t4 * (t4 + S:k%d));  S:b%d = t4 * S:a%d;  S:c%d = t4 * S:b%d;%s"):format(between(i, math.log), i, ({ " * 1.2", " * 0.8", " * 0.6" })[i], i, i, i, i, i, i,
      i > 1 and ("  S:v%d = exp(%s);"):format(i, between(i + 2, function(x) return x * math.log(10) / 20 end)) or "") end
    o[#o + 1] = ");\nt9 = 0;"
    for i = 1, 3 do o[#o + 1] = ("t1 = I:in - S:q%d;  t2 = S:a%d * S:p%d + S:b%d * t1;  t3 = S:q%d + S:b%d * S:p%d + S:c%d * t1;  S:p%d = 2 * t2 - S:p%d;  S:q%d = 2 * t3 - S:q%d;  t9 += t2 * S:k%d%s;"):format(i, i, i, i, i, i, i, i, i, i, i, i, i, i > 1 and " * S:v" .. i or "") end
    o[#o + 1] = "S:out = I:in * (1 - K:mix) + t9 * 2 * K:mix;" return table.concat(o, "\n")
  end })

-- Phaser: a row of all-passes that move together, mixed with the sound itself: notches that wander
def("phaser", 1, { name = "Phaser", chan = true, mono = "poly", audio = true, ins = { "in", "mod" }, outs = { "out" }, stereo = always,
  knobs = { { "mix", "Mix", .5, 0, 1, .001 }, { "rate", "Rate (Hz)", .3, .01, 10, .01, LOG(1) }, { "depth", "Depth (oct)", 1.5, 0, 4, .01 }, { "hz", "Centre (Hz)", 800, 40, 8000, 1, LOG(800) }, { "fb", "Feedback", .4, -.95, .95, .001 }, { "width", "Width", .5, 0, 1, .001 } },
  set = { n = "6" }, opts = { { "n", { "4", "6", "8", "12" }, "Stages" } }, tick = "G:i = 8 * K:rate / SR;  G:l = sqrt(1 - K:fb * K:fb);",
  code = function(c)
    local n = tonumber(c.set.n) or 6 local o = { "tf || S:go == 0 ? ( S:ph += G:i;  S:ph -= floor(S:ph);  t1 = tan(3.14159265359 * min(max(K:hz * exp((K:depth * sin(6.28318530718 * (S:ph + C:ch * K:width * 0.5))" .. (c.has("mod") and " + I:mod * 2" or "") .. ") * 0.69314718056), 15), SR * 0.45) / SR);  t1 = t1 / (1 + t1);  S:go == 0 ? ( S:go = 1;  S:g = t1; );  S:dg = (t1 - S:g) * 0.125; );",
      "S:g += S:dg;  t1 = I:in + S:last * K:fb;" }
    for i = 1, n do o[#o + 1] = ("t2 = (t1 - S:s%d) * S:g;  t3 = t2 + S:s%d;  S:s%d = t3 + t2;  t1 = 2 * t3 - t1;"):format(i, i, i) end
    o[#o + 1] = "S:last = t1;  S:out = I:in * (1 - K:mix) + t1 * G:l * K:mix;" return table.concat(o, "\n")
  end })

-- EQ: two shelves and two bells, once for all notes together
local EQK, EQC = {}, {}
for r, q in ipairs { { "f", " (Hz)", { 110, 420, 2400, 7500 }, 20, 20000, 1, LOG(632.456) }, { "g", " gain (dB)", { 0, 0, 0, 0 }, -18, 18, .1 }, { "q", " Q", { .7, 1, 1, .7 }, .2, 10, .01, LOG(1) } } do
  for i, n in ipairs { "Low", "Low mid", "High mid", "High" } do EQK[#EQK + 1] = { q[1] .. i, n .. q[2], q[3][i], q[4], q[5], q[6], q[7], short = r == 1 and ({ "Low", "Lo mid", "Hi mid", "High" })[i] or r == 2 and "Gain" or "Q" } end end
for i = 1, 4 do local shelf, hi = i == 1 or i == 4, i == 4
  EQC[1] = (EQC[1] or "") .. (("G:j# = 10 ^ (K:g# / 40);  t1 = tan(3.14159265359 * min(K:f# / SR, 0.45))" .. (shelf and (hi and " * sqrt(G:j#)" or " / sqrt(G:j#)") or "") .. ";  G:k# = 1 / (K:q#" .. (shelf and "" or " * G:j#") .. ");  G:a# = 1 / (1 + t1 * (t1 + G:k#));  G:b# = t1 * G:a#;  G:c# = t1 * G:b#;  G:n# = " ..
    (hi and "G:k# * (1 - G:j#) * G:j#" or shelf and "G:k# * (G:j# - 1)" or "G:k# * (G:j# * G:j# - 1)") .. (shelf and (hi and ";  G:m# = 1 - G:j# * G:j#" or ";  G:m# = G:j# * G:j# - 1") or "") .. ";\n"):gsub("#", i))
  EQC[2] = (EQC[2] or "") .. (("t2 = t1 - S:q#;  t3 = G:a# * S:p# + G:b# * t2;  t4 = S:q# + G:b# * S:p# + G:c# * t2;  S:p# = 2 * t3 - S:p#;  S:q# = 2 * t4 - S:q#;  t1 = " .. (hi and "G:j# * G:j# * t1" or "t1") .. " + G:n# * t3" .. (shelf and " + G:m# * t4" or "") .. ";\n"):gsub("#", i)) end
def("eq", 1, { name = "EQ", chan = true, mono = "poly", audio = true, ins = { "in" }, outs = { "out" }, stereo = always, knobs = EQK, cols = 4, wide = 196, tall = 72, tick = EQC[1],
  code = function() return "t1 = I:in;\n" .. EQC[2] .. "S:out = t1;" end })

-- Sub: a simple wave one or two octaves below the note. Sound at `in` goes through, so it can sit in a cable
def("sub", 1, { name = "Sub", audio = true, ins = { "in", "pitch" }, outs = { "out" }, pass = { "in" },
  knobs = { { "level", "Level", .6, 0, 1, .001 }, { "tune", "Tune (st)", 0, -12, 12, .01 } },
  set = { wave = "sine", oct = "-1", key = "on" }, opts = { { "wave", { "sine", "tri", "pulse" } }, { "oct", { "0", "-1", "-2" }, "Octave" } }, togs = { { "key", "KEYS", "Follows the notes, without a cable" } },
  hears = on "key", voiced = on "key",
  code = function(c)
    local t = {} if hears(c, "key") then t[1] = NOTE end if c.has("pitch") then t[#t + 1] = "I:pitch" end t[#t + 1] = "K:tune / 12" t[#t + 1] = c.set.oct
    local w = c.set.wave
    return (c.audio("pitch") and "" or "tf || S:inc == 0 ? ") .. "S:inc = 261.6255653 / SR * exp((" .. table.concat(t, " + ") .. ") * 0.69314718056);\nS:ph += S:inc;  S:ph >= 1 ? S:ph -= 1;\n" ..
      (w == "sine" and "t1 = sin(S:ph * 6.28318530718);" or w == "tri" and "t2 = S:ph + 0.25;  t2 >= 1 ? t2 -= 1;  t1 = 1 - 4 * abs(t2 - 0.5);" or
        -- (both steps rounded off over two samples)
        "t3 = min(max(S:inc, 0.000001), 0.25);  t2 = S:ph < 0.5 ? S:ph * 2 : S:ph * 2 - 1;  t3 *= 2;  t4 = t2 < t3 ? ( t5 = t2 / t3 - 1;  -t5 * t5 ) : t2 > 1 - t3 ? ( t5 = (t2 - 1) / t3 + 1;  -t5 * t5 ) : 0;\nt1 = t2 < t3 ? ( S:ph < 0.5 ? 1 + t4 : -1 - t4 ) : t2 > 1 - t3 ? ( S:ph < 0.5 ? 1 + t4 : -1 - t4 ) : S:ph < 0.5 ? 1 : -1;") ..
      "\nS:out = " .. (c.has("in") and "I:in + " or "") .. "t1 * K:level;"
  end })

-- Macros: four knobs that move others, each with as many cables as you like
def("macro", 1, { name = "Macros", ins = {}, outs = { "m1", "m2", "m3", "m4" }, knobs = { { "m1", "Macro 1", 0, 0, 1, .0001, short = "1" }, { "m2", "Macro 2", 0, 0, 1, .0001, short = "2" }, { "m3", "Macro 3", 0, 0, 1, .0001, short = "3" }, { "m4", "Macro 4", 0, 0, 1, .0001, short = "4" } },
  code = function() return "S:m1 = K:m1;  S:m2 = K:m2;  S:m3 = K:m3;  S:m4 = K:m4;" end })

-- four states of all knobs in the corners of a square, and X and Y go between them. The mixing itself is in grid_gen.lua
-- (Gen.morph), here is only where it stands; so X and Y can be moved by a cable like any knob.
def("morph", 1, { name = "Morph", mono = true, ins = {}, outs = {}, knobs = { { "x", "X", 0, 0, 1, .0001 }, { "y", "Y", 1, 0, 1, .0001 } },
  code = function() return "tf ? ( S:px = K:x;  S:py = K:y; );" end })

-- signals that are held or smoothed ------------------------------------------------------------------------------
-- a new value of `in` at every gate; without a gate, at its own Rate. The first one right away.
def("hold", 1, { name = "Sample / Hold", ins = { "in", "gate" }, outs = { "out" }, pass = { "gate" },
  knobs = { { "rate", "Rate (Hz)", 6, .05, 200, .01, LOG(6) } },
  set = { mode = "hold" }, opts = { { "mode", { "hold", "track" } } }, togs = { fxn("NOTE", "A new value with every note") }, hears = on "fxn",
  tick = [[G:i = K:rate / SR;]],
  code = function(c)
    local own = not c.has("gate")
    if c.set.mode == "track" then -- (own clock: open for the first half of every turn)
      return (own and "S:ph += G:i;  S:ph -= floor(S:ph);\n" or "") .. "S:on == 0 || " .. (own and "S:ph < 0.5" or "I:gate > 0.5") .. " ? ( S:out = I:in;  S:on = 1; );" end
    if own then return "S:ph += G:i;\nS:ph >= 1 || S:on == 0 ? ( S:ph -= floor(S:ph);  S:out = I:in;  S:on = 1; );" end
    return "t1 = I:gate > 0.5;\n(t1 && S:g == 0) || S:on == 0 ? ( S:out = I:in;  S:on = 1; );\nS:g = t1;"
  end })

-- curve: a time is how long 95 % of the way takes. line: how long it takes to move by 1 (at a pitch: an octave)
def("lag", 1, { name = "Lag", ins = { "in" }, outs = { "out" }, pass = { "in" },
  knobs = { { "up", "Up (ms)", 100, 0, 10000, .1, LOG(200) }, { "down", "Down (ms)", 100, 0, 10000, .1, LOG(200), when = function(s) return s.link ~= "on" end } },
  set = { shape = "curve", link = "off" }, opts = { { "shape", { "curve", "line" } } }, togs = { { "link", "LINK", "Down takes as long as Up" } },
  tick = function(c)
    local dn = c.set.link == "on" and "K:up" or "K:down"
    if c.set.shape == "line" then return "G:u = 1000 / (max(K:up, 0.001) * SR);  G:d = 1000 / (max(" .. dn .. ", 0.001) * SR);" end
    return "G:u = 1 - exp(-3000 / (max(K:up, 0.001) * SR));  G:d = 1 - exp(-3000 / (max(" .. dn .. ", 0.001) * SR));" end,
  code = function(c)
    local s = "t1 = I:in;\nS:on == 0 ? ( S:out = t1;  S:on = 1; );\n"
    if c.set.shape == "line" then return s .. "S:out = t1 > S:out ? min(t1, S:out + G:u) : max(t1, S:out - G:d);" end
    return s .. "S:out += (t1 - S:out) * (t1 > S:out ? G:u : G:d);"
  end })

-- Pitch Quantize: to the nearest tone of a scale. `mask`: the twelve tones as bits (C = 1); root and follow are only for the
-- windows. KEYS: works out where the played note and `in` together land, and gives what must be added to the note, so it fits
-- pitch of an oscillator that follows the notes too. Halfway between two tones it stays where it was. gate: shut for 2 ms at
-- every new tone. No tones at all: goes through untouched.
def("quant", 1, { name = "Pitch Quantize", scale = true, ins = { "in" }, outs = { "out", "gate" }, keyed = { gate = true },
  knobs = { { "range", "Range (oct)", 1, -4, 4, .01 }, { "shift", "Shift (st)", 0, -24, 24, .01 }, { "mask", "Tones", 2741, 0, 4095, 1, pic = true }, { "root", "Root", 0, 0, 11, 1, pic = true }, { "follow", "Project key", 1, 0, 1, 1, pic = true } },
  set = { key = "on" }, togs = { { "key", "KEYS", "On: in is added to the played note, and the two together land in the scale. For an oscillator with KEYS on. Off: only what comes in, from middle C" } }, hears = on "key", voiced = on "key",
  code = function(c) local key = hears(c, "key")
    return "tf || S:on == 0 ? (\n  t1 = (" .. (key and NOTE .. " + " or "") .. "I:in * K:range) * 12 + K:shift;  t2 = floor(P:mask + 0.5) & 4095;"
      .. "\n  t2 ? (\n    t3 = floor(t1);  loop(12, t2 & (1 << (t3 - 12 * floor(t3 / 12))) ? 0 : t3 -= 1);\n    t4 = floor(t1) + 1;  loop(12, t2 & (1 << (t4 - 12 * floor(t4 / 12))) ? 0 : t4 += 1);"
      .. "\n    t5 = t1 - t3 <= t4 - t1 ? t3 : t4;\n    S:on && abs(t1 - S:q) < abs(t1 - t5) + 0.1 && S:q == floor(S:q) && (t2 & (1 << (S:q - 12 * floor(S:q / 12)))) ? t5 = S:q;"
      .. "\n    S:on && t5 != S:q ? S:cl = ceil(SR * 0.002);\n  ) : t5 = t1;\n  S:q = t5;  S:on = 1;  S:out = t5 / 12" .. (key and " - " .. NOTE or "") .. ";\n);\nS:cl > 0 ? ( S:cl -= 1;  S:gate = 0; ) : S:gate = " .. ((key or c.voice and not c.fx) and "S:vc_gate > 0.5" or "1") .. ";"
  end })

-- gates ----------------------------------------------------------------------------------------------------------
-- open is above 0.5. What counts gates (S:n, from 1) starts again when the project starts to play (H:rs).
local START = "(play_state & 1) != H:pl ? ( H:pl = play_state & 1;  H:rs += H:pl; );"
local AGAIN = "S:rs != H:rs ? ( S:rs = H:rs;  S:n = 0; );\n"
-- every gate goes to yes or to no. loop: the same choices come back after that many; Pattern: which ones
def("chance", 1, { name = "Chance", ins = { "gate" }, outs = { "yes", "no" }, keyed = { yes = true, no = true },
  knobs = { { "chance", "Chance", .5, 0, 1, .001 }, { "pat", "Pattern", 1, 1, 99, 1, when = function(set) return set.loop ~= "off" end } },
  set = { loop = "off" }, opts = { { "loop", { "off", "4", "8", "16", "32" }, "Loop" } }, togs = { fxn("NOTE", "Every note is a gate") }, hears = on "fxn",
  block = function(c) if c.set.loop ~= "off" then return START end end,
  code = function(c) local n = tonumber(c.set.loop)
    return (n and AGAIN or "") .. "t1 = I:gate > 0.5;\nt1 && !S:g ? ( "
      .. (n and ("S:n += 1;  t2 = (S:n - 1) %% %d;  t2 = sin((t2 + 1) * 12.9898 + floor(K:pat + 0.5) * 78.233) * 43758.5453;  t2 -= floor(t2);"):format(n) or "t2 = rand(1);")
      .. "  S:w = t2 < K:chance || K:chance > 0.9999; );\nS:g = t1;  S:yes = t1 && S:w;  S:no = t1 && !S:w;" end })

-- so many hits, spread as evenly as can be over so many steps. A cable at clock: a step at every gate, as long as that is open.
-- Without: its own clock, as in Steps. gate: from the first step again.
def("euclid", 1, { name = "Rhythm", chan = true, wide = 196, ins = { "clock", "gate" }, outs = { "out", "rest" }, keyed = { out = true, rest = true },
  knobs = { { "rate", "Rate", 1, .02, 40, .01, LOG(1) }, { "steps", "Steps", 16, 1, 32, 1 }, { "hits", "Hits", 5, 0, 32, 1 }, { "turn", "Turn", 0, 0, 31, 1 }, { "len", "Length", .5, 0, 1, .001 } },
  set = { clock = "1/16", feel = "straight", note = "off" }, opts = { { "clock", { "hz", "1/2", "1/4", "1/8", "1/16", "1/32" } }, { "feel", { "straight", "dotted", "triplet" }, when = function(set) return set.clock ~= "hz" end } },
  togs = { { "note", "NOTE", "On: every note its own, from the first step. Off: one for all; it follows the song", synth = true }, fxn("NOTE", "Starts again with every note") },
  hears = on "fxn", voiced = on "note", tick = function(c) return lfo_inc(c) end, show = "S:ix",
  block = function(c) if c.has("clock") then return START end return c.set.clock ~= "hz" and lfo_inc(c) .. (lfo_lock(c) and "\nH:bk += 1;  H:bt = (play_state & 1) ? beat_position * K:rate / (" .. lfo_beats(c.set) .. ") : -1;" or "") end,
  code = function(c) local s, ext = {}, c.has("clock") local function add(x) s[#s + 1] = x end
    if ext then add(AGAIN .. (c.has("gate") and "I:gate > 0.5 && S:g <= 0.5 ? S:n = 0;  S:g = I:gate;\n" or "") .. "t1 = I:clock > 0.5;  t1 && !S:c ? S:n += 1;  S:c = t1;  t2 = S:n - 1;  t3 = t1 && S:n > 0;")
    else if c.has("gate") then add "I:gate > 0.5 && S:g <= 0.5 ? S:ph = 0;  S:g = I:gate;" end
      if lfo_lock(c) then add "S:sk != H:bk ? ( S:sk = H:bk;  H:bt >= 0 ? S:ph = H:bt; );" end
      add("t1 = S:ph + 0.000001;  t2 = floor(t1);  t3 = " .. (lfo_note(c) and "S:vc_gate > 0.5 && " or "") .. "(t1 - t2 < K:len || K:len > 0.999);") end
    add "t4 = max(floor(K:steps + 0.5), 1);  t5 = floor(K:hits + 0.5);  t2 = max(t2, 0);  S:ix = t2 - t4 * floor(t2 / t4);"
    add "t2 = (S:ix + floor(K:turn + 0.5)) * t5;  t2 -= t4 * floor(t2 / t4);  t2 = t2 < t5;\nS:out = t3 && t2;  S:rest = t3 && !t2;"
    if not ext then add("S:ph += G:inc" .. ";") end
    return table.concat(s, "\n") end })

-- over: is a higher than b, or without a cable there than Level. flip: every gate at a turns it over, one at b shuts it
def("logic", 1, { name = "Logic", ins = { "a", "b" }, outs = { "out", "not" }, keyed = { out = true, ["not"] = true }, knobs = { { "lev", "Level", .5, -4, 4, .001, when = function(set) return set.op == "over" end } },
  set = { op = "and" }, opts = { { "op", { "and", "or", "xor", "over", "flip" } } },
  code = function(c) local op, v = c.set.op, c.voice and not c.fx and "S:vc_gate > 0.5 && " or ""
    local x = op == "over" and "S:q = I:a > " .. (c.has("b") and "I:b" or "K:lev") .. ";" or "t1 = I:a > 0.5;  t2 = I:b > 0.5;  "
      .. ({ ["and"] = "S:q = t1 && t2;", ["or"] = "S:q = t1 || t2;", xor = "S:q = t1 != t2;", flip = "t1 && !S:ga ? S:q = !S:q;  t2 && !S:gb ? S:q = 0;  S:ga = t1;  S:gb = t2;" })[op]
    return x .. "\nS:out = " .. v .. "S:q;  S:not = " .. v .. "!S:q;" end })

-- one gate becomes Times gates. level falls by Fade at every one
def("ratchet", 1, { name = "Repeat", wide = 196, ins = { "gate" }, outs = { "gate", "level" }, keyed = { gate = true },
  knobs = { { "n", "Times", 4, 1, 16, 1 }, { "ms", "Every (ms)", 60, 2, 2000, .1, LOG(120), when = function(set) return set.clock == "ms" end }, { "len", "Length", .5, 0, 1, .001 }, { "fade", "Fade", .25, 0, 1, .001 } },
  set = { clock = "1/32", open = "off" }, opts = { { "clock", { "ms", "1/8", "1/16", "1/32", "1/64" } } }, togs = { { "open", "WHILE OPEN", "Stops as soon as the gate that comes in shuts" }, fxn("NOTE", "Every note is a gate") }, hears = on "fxn",
  tick = function(c) return "G:per = max(" .. (c.set.clock == "ms" and "K:ms * 0.001" or ("240 / max(tempo, 1) / %d"):format(tonumber(c.set.clock:sub(3)))) .. " * SR, 2);" end,
  block = function(c) if c.set.clock ~= "ms" then return ("G:per = max(240 / max(tempo, 1) / %d * SR, 2);"):format(tonumber(c.set.clock:sub(3))) end end,
  code = function(c) return "t1 = I:gate > 0.5;\nt1 && !S:g ? ( S:k = floor(K:n + 0.5);  S:t = 0;  S:level = 1; );  S:g = t1;" .. (c.set.open == "on" and "\n!t1 ? S:k = 0;" or "")
    .. "\nS:k > 0 ? (\n  S:gate = S:t < min(max(G:per * K:len, 1), G:per - 1);  S:t += 1;\n  S:t >= G:per ? ( S:t -= G:per;  S:k -= 1;  S:k > 0 ? S:level *= 1 - K:fade; );\n) : S:gate = 0;" end })

-- what other tracks send to channels 3 and 4 of this one. env: how loud (both sides together, so left and right duck alike),
-- duck: the reverse, straight for the gain of a VCA. gate: open above Level, shut 3 dB under it
def("side", 1, { name = "Sidechain In", chan = true, audio = true, side = true, ins = {}, outs = { "out", "duck", "env", "gate" }, stereo = function() return true end,
  knobs = { { "gain", "Gain (dB)", 6, -24, 48, .1 }, { "a", "Attack (ms)", 2, .1, 500, .1, LOG(30) }, { "r", "Release (ms)", 160, 1, 3000, 1, LOG(200) }, { "depth", "Duck", .8, 0, 1, .001 }, { "lev", "Level", .3, .001, 1, .001 } },
  tick = [[G:g = 10 ^ (K:gain / 20);  G:a = 1 - exp(-1000 / (K:a * SR));  G:r = 1 - exp(-1000 / (K:r * SR));]], show = "S:env",
  code = function() return [[
S:out = (C:ch < 0.5 ? side_l : side_r) * G:g;  t1 = min(max(abs(side_l), abs(side_r)) * G:g, 1);
S:env += (t1 - S:env) * (t1 > S:env ? G:a : G:r);  S:duck = 1 - S:env * K:depth;
S:gate = S:env > K:lev || S:gate && S:env > K:lev * 0.7;]] end })

-- Filter, two more models: sem (Oberheim: 12 dB, sweeps from low-pass over notch to high-pass, and a loud peak damps itself)
-- and 303 (a ladder of diodes, 24 dB, only low-pass). Clean also has a notch; the rest of the first three is version 2
local old = function(set) return set.model ~= "sem" and set.model ~= "303" end
local function sem(set) return set.model == "sem" end
def("filter", 3, { name = "Filter", audio = true, ins = L.filter[2].ins, outs = { "out" }, lib = "diode",
  knobs = (function() local t = {} for i, k in ipairs(L.filter[2].knobs) do t[i] = k end t[#t + 1] = { "morph", "Low - High", 0, 0, 1, .001, when = function(set) return sem(set) and set.sweep == "sweep" end } return t end)(),
  set = { model = "clean", mode = "lp", slope = "off", sweep = "sweep" }, opts = { { "model", { "clean", "ladder", "ms20", "sem", "303" } }, { "mode", { "lp", "bp", "hp" }, when = function(set) return set.model == "ladder" or set.model == "ms20" end }, { "mode", { "lp", "bp", "hp", "notch" }, when = function(set) return set.model == "clean" end }, { "sweep", { "sweep", "bp" }, when = sem } },
  togs = { { "slope", "24 dB", "On: 24 dB per octave. Off: 12", when = function(set) return set.model == "clean" or set.model == "ladder" end }, L.filter[2].togs[2] }, hears = on "fxn",
  nest = { f = { "y1", "y2", "y3", "y4", "s1", "s2", "s3", "s4", "o1", "o2", "o3", "o4", "g", "h", "i1", "i2", "i3", "i4", "b2", "b3", "b4", "bb", "lo", "dc" } },
  tick = L.filter[2].tick .. "  G:hc = 1 - exp(-942.4778 / SR);",
  code = function(c)
    local md = c.set.model
    local notch = c.set.mode == "notch" if old(c.set) and not notch then return L.filter[2].code(c) end
    -- (the band-pass of version 2, with its last line for something else)
    local set = {} for k, v in pairs(c.set) do set[k] = v end set.mode = (md == "ladder" or md == "ms20") and "lp" or "bp" if not old(set) then set.model = "ladder" end
    local s = L.filter[2].code(setmetatable({ set = set }, { __index = c }))
    if md == "clean" then return (s:gsub("t2 = t4 %* t6;", "t2 -= t6 * t4;")) end if old(c.set) then return s end
    s = s:gsub("\n[^\n]*\n[^\n]*$", "\n") -- (only how the cutoff is worked out)
    if md == "303" then return s:gsub("S:g = t1;", "t2 = 1 - K:res;  N:f.di_set(t1 * 1.41421356 * (1 + t2 * t2 * t2));") .. "S:out = N:f.di_step(I:in * G:dr * 0.25, 16.5 * K:res, G:hc) * G:q * 4 * (1 + 4 * K:res);" end
    return s .. [[
t6 = 2 - 1.93 * K:res + min(S:sa1 * S:sa1, 4) * 0.3 * K:res;  t2 = I:in;  G:da > 0 ? t2 += (ml_th(t2 * G:dr) / sqrt(G:dr) - t2) * G:da;
t3 = t2 - S:sa2;  t7 = 1 / (1 + S:g * (S:g + t6));  t4 = t7 * (S:sa1 + S:g * t3);  t5 = S:sa2 + S:g * t4;
S:sa1 = 2 * t4 - S:sa1;  S:sa2 = 2 * t5 - S:sa2;
]] .. (set.sweep == "bp" and "S:out = t4 * (0.7 + 0.3 * t6);" or "t7 = 2 * min(max(K:morph, 0), 1);  S:out = t5 * min(2 - t7, 1) + (t2 - t6 * t4 - t5) * min(t7, 1);")
  end })

-- Filter 4 = 3 with a ladder and ms20 that do not howl when their cutoff goes above 18 kHz
do local d = {} for k, v in pairs(L.filter[3]) do d[k] = v end d.lib = "safe" d.code = function(c) return (L.filter[3].code(c):gsub("ld_step", "ld_safe"):gsub("ms_step", "ms_safe")) end def("filter", 4, d) end

-- Compressor: once for all notes together, left and right by the same amount. In dB: what is over Threshold, less by Ratio,
-- a round corner of Knee dB. First a peak that falls back with Release, then smoothed by Attack. key: another sound decides.
-- gr: how much is taken off, 24 dB = 1
def("comp", 1, { name = "Compressor", chan = true, mono = "poly", audio = true, ins = { "in", "key" }, outs = { "out", "gr" }, slow = { gr = true }, show = "S:gr",
  knobs = { { "thr", "Threshold (dB)", -18, -60, 12, .1 }, { "ratio", "Ratio", 4, 1, 20, .1, LOG(4) }, { "a", "Attack (ms)", 8, .1, 500, .1, LOG(30) }, { "r", "Release (ms)", 120, 1, 3000, 1, LOG(200) }, { "knee", "Knee (dB)", 6, 0, 24, .1 }, { "gain", "Gain (dB)", 0, -12, 36, .1 }, { "mix", "Mix", 1, 0, 1, .001 } },
  set = { sort = "peak", auto = "on" }, opts = { { "sort", { "peak", "rms" } } }, togs = { { "auto", "AUTO", "Makes up for about half of what Threshold and Ratio take off" } },
  tick = function(c) return "G:a = 1 - exp(-1000 / (K:a * SR));  G:r = 1 - exp(-1000 / (K:r * SR));  G:s = 1 - 1 / K:ratio;  G:kn = max(K:knee, 0.01);  G:w = 1 - exp(-100 / SR);  G:mk = 10 ^ ((K:gain" .. (c.set.auto == "on" and " - 0.5 * min(K:thr, 0) * G:s" or "") .. ") / 20);" end,
  code = function(c) return "t1 = abs(I:" .. (c.has("key") and "key" or "in") .. [[);
C:ch < 0.5 ? (
  t2 = max(t1, H:b);  ]] .. (c.set.sort == "rms" and "H:e += (t2 * t2 - H:e) * G:w;  t2 = sqrt(2 * max(H:e, 0));  " or "") .. [[t2 = t2 > 0.000001 ? 8.685889638 * log(t2) - K:thr : -200;
  t2 = t2 <= -0.5 * G:kn ? 0 : G:s * (t2 >= 0.5 * G:kn ? t2 : (t2 + 0.5 * G:kn) * (t2 + 0.5 * G:kn) / (2 * G:kn));
  H:p = max(t2, H:p + (t2 - H:p) * G:r);  H:g += (H:p - H:g) * G:a;  H:m = exp(-0.115129255 * H:g) * G:mk;
) : H:b = t1;
S:gr = min(H:g / 24, 1);  S:out = I:in * (1 - K:mix + K:mix * H:m);]] end })

return L
