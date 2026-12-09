-- TK Theme Bit - Devices: Bitwig's device panel for REAPER, meant for the bottom docker. It
-- follows the selected track: the track's strip, then every FX as a device. Run the action
-- again to close it.
--
-- A device: power, presets and the name on its strip (window, remote controls and modulators
-- at the bottom); the plug-in's parameters as a list (search, with the magnifier menu:
-- only automated and modulated ones, modulated ones on top, recent searches) and above it
-- the last touched parameter. Drag a knob (Shift: fine), double-click a modulator knob for
-- its default, right-click for remote controls and modulation.
--
-- Remote controls: pages of 8 knobs per plug-in (Data/TK Theme Bit/remote_controls.json).
-- Learn a slot by moving a parameter in the plug-in's window, or make pages from the plug-in's
-- parameter groups (Auto pages). Double-click a page's name to rename it.
--
-- Modulators: LFO, Steps, Random, Envelope Follower, ADSR, MIDI, Keytrack+, Macro, Macro-4,
-- Button and Buttons, each a small JSFX (written to Effects/TK Theme Bit/) linked through
-- REAPER's parameter modulation. Click a modulator's routing arrow, then a parameter, and
-- drag for the amount; select another track to route there too (global modulation, gmem).
-- Click a tile for its editor. The track strip has the track's own modulators (on the master:
-- the project's).
--
-- Containers: "+" between devices > FX Layer makes Bitwig's FX Layer on a REAPER 7 container: its
-- layers (sub-containers, in parallel) each end in a small mixer (volume, pan, mute, solo). Click a
-- layer for its devices, framed in its colour; "+" there opens a plug-in picker.
--
-- What was measured while building it (REAPER 7.86):
--   TrackFX_GetParam returns the modulated value; param.N.mod.baseline is in the
--   parameter's own units; played = norm(baseline) + plink.scale * (source + plink.offset);
--   unlinking leaves no trace. Rapid TrackFX_SetParam with real values on a JSFX log slider
--   crashed REAPER: drags write normalized values.

local r = reaper
-- the interface font: Lato (Bitwig's own), shipped in fonts/ next to this script (SIL Open Font
-- License, fonts/OFL.txt); Inter by name when the file is missing or ReaImGui is too old for it
local function bit_font(bold)
  local file = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "fonts/Lato-"
    .. (bold and "Semibold" or "Regular") .. ".ttf"
  if r.ImGui_CreateFontFromFile and r.file_exists(file) then
    local ok, f = pcall(r.ImGui_CreateFontFromFile, file)
    if ok and f then return f end
  end
  return r.ImGui_CreateFont("Inter", bold and r.ImGui_FontFlags_Bold and r.ImGui_FontFlags_Bold() or 0)
end
if not r.ImGui_CreateContext then
  r.ShowMessageBox("The Devices panel needs ReaImGui (install it through ReaPack).", "TK Theme Bit", 0)
  return
end
do
  local _, _, version = r.ImGui_GetVersion()
  local major, minor = tostring(version):match("^(%d+)%.(%d+)")
  if not major or (tonumber(major) == 0 and tonumber(minor) < 10) then
    r.ShowMessageBox("The Devices panel needs ReaImGui 0.10 or newer.", "TK Theme Bit", 0)
    return
  end
end

-- TKBIT_LIB (the Inspector's device menu): this file as a library: no window, no loop, no action
-- options; it returns its tables so Cut / Copy / Paste / Delete / Group / Save run the same code
if r.set_action_options and not TKBIT_LIB then r.set_action_options(1 | 4) end
local _, _, section_id, cmd_id = r.get_action_context()

local ctx = not TKBIT_LIB and r.ImGui_CreateContext(TKBIT_BROWSER and "TK Bit Browser" or "TK Bit Devices") or nil
-- a docked window dragged very narrow gives sizes of 0 or less, and ImGui then stops the
-- script ("size_arg.x != 0.0f"); docked windows ignore size constraints, so every
-- InvisibleButton of this script gets at least 1 x 1 px
if not TKBIT_LIB then
  local invisible = r.ImGui_InvisibleButton
  r.ImGui_InvisibleButton = function(c, id, w, h, ...)
    return invisible(c, id, math.max(1, w), math.max(1, h), ...)
  end
end
local font = ctx and bit_font()
if ctx then r.ImGui_Attach(ctx, font) end
local font_bold = ctx and bit_font(true)
if ctx then r.ImGui_Attach(ctx, font_bold) end

-- the Bit inspector's colours, plus the modulation blue and the knob greys
local C = {
  bg = 0x000000FF, empty = 0x0A0A0AFF, field = 0x040404FF, line = 0x242424FF, accent = 0xFF6000FF,
  text = 0xE6E6E6FF, dim = 0x8A8A8AFF, label = 0xB9B4B4FF, value = 0xF75D07FF,
  headbar = 0x242424FF, headtext = 0xCFCFCFFF, seg_hi = 0x444444FF,
  key_top = 0x363636FF, key_bot = 0x292929FF, key_edge = 0x0A0A0AFF, on_top = 0xFF6000FF, on_bot = 0xF85D00FF,
  card = 0x171717FF, card_hi = 0x1E1E1EFF, card_off = 0x131313FF, hover = 0x222222FF,
  knob = 0x151515FF, track = 0x3C3C3CFF,
  dev = 0x242424FF, dev_strip = 0x1A1A1AFF, dev_edge = 0x242424FF, dev_sel = 0x3D3D3DFF, row_line = 0x101010FF,
  pane = 0x131313FF, pane_edge = 0x131313FF, headbox = 0x0E0E0EFF,
  env = 0xF0B414FF, env_text = 0x1A1A1AFF, grid = 0x242424FF, meter = 0x8A3A12FF,
  kt = 0xE0262EFF, kt_fill = 0x8A101866, canvas = 0x0E0E0EFF,
  k_body = 0x343434FF, k_body_hi = 0x404040FF, k_edge = 0x0E0E0EFF, k_track = 0x262626FF, box = 0x292929FF,
  pane_head = 0x1F1F1FFF, tile_on = 0x262626FF,
  icon = 0x9A9A9AFF, mod = 0x5FB8FFFF, mod_dim = 0x5FB8FF55, good = 0x7BD36AFF, bad = 0xFF5A4AFF,
}
local STRIP, ROW, SLOT, GAP, SH = 22, 31, 52, 14, 56
local GS = "TK Bit Global"                  -- global modulation: the project's slot table (ProjExtState)
local SHAPES = { "Sine", "Triangle", "Saw", "Square", "Random" }
local LFO_SRC = [[
desc:TK Bit LFO
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit). A modulator for REAPER's parameter
// linking: Output (0..1) is the source; the panel links it to a parameter with param.N.plink.*.
// Audio passes through untouched.
slider1:out=0.5<0,1,0.0001>Output
slider2:rate=1<0.02,20,0.01:log>Rate (Hz)
slider3:shape=0<0,4,1{Sine,Triangle,Saw,Square,Random}>Shape
slider4:phase0=0<0,1,0.01>Phase
slider5:amount=1<0,1,0.01>Amount
slider6:bipolar=1<0,1,1{Off,On}>Bipolar
slider7:sync=0<0,1,1{Free,Sync}>Mode
slider8:tbase=4<0,7,1{4/1,2/1,1/1,1/2,1/4,1/8,1/16,1/32}>Timebase
slider9:curve=0<-1,1,0.01>Curve
options:no_meter

@init
ph = 0;
held = rand(1);

@block
lastph = ph;
beats = 16 / (2 ^ tbase);        // 4/1 = 16 beats ... 1/32 = 0.125
sync >= 0.5 ? (
  // tempo sync: locked to the song position while playing, at the tempo while stopped
  (play_state & 1) ? ( ph = beat_position / beats; ) : ( ph += tempo / 60 / beats * samplesblock / srate; );
) : (
  ph += rate * samplesblock / srate;
);
ph -= floor(ph);
ph < lastph ? ( held = rand(1); );
p = ph + phase0;
p -= floor(p);
shape == 0 ? ( v = 0.5 + 0.5 * sin(2 * $pi * p); ) :
shape == 1 ? ( v = p < 0.5 ? 2 * p : 2 - 2 * p; ) :
shape == 2 ? ( v = p; ) :
shape == 3 ? ( v = p < 0.5 ? 1 : 0; ) :
( v = held; );
// curve bends the shape: > 0 holds it low longer, < 0 high
curve > 0.001 ? ( v = v ^ (1 + 3 * curve); );
curve < -0.001 ? ( v = 1 - (1 - v) ^ (1 - 3 * curve); );
// bipolar: around 0.5 (the routes' offset is -0.5); unipolar: up from 0 (offset 0)
out = bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount : v * amount;
sliderchange(1);
]]

-- the other modulators: the same build as the LFO (Output = slider1 = the plink source, Amount,
-- Bipolar), each its own JSFX in Effects/TK Theme Bit/
local STEPS_SRC = [[
desc:TK Bit Steps
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): a step sequencer for REAPER's
// parameter linking, locked to the song position while playing. Audio passes through.
slider1:out=0.5<0,1,0.0001>Output
slider2:nsteps=8<1,16,1>Steps
slider3:tbase=5<0,7,1{4/1,2/1,1/1,1/2,1/4,1/8,1/16,1/32}>Timebase
slider4:smooth=0<0,1,0.01>Smooth
slider5:amount=1<0,1,0.01>Amount
slider6:bipolar=1<0,1,1{Off,On}>Bipolar
slider7:pos=0<0,15,1>-Position
slider10:st1=0.75<0,1,0.01>-Step 1
slider11:st2=0.25<0,1,0.01>-Step 2
slider12:st3=0.5<0,1,0.01>-Step 3
slider13:st4=1<0,1,0.01>-Step 4
slider14:st5=0.25<0,1,0.01>-Step 5
slider15:st6=0.6<0,1,0.01>-Step 6
slider16:st7=0.9<0,1,0.01>-Step 7
slider17:st8=0.4<0,1,0.01>-Step 8
slider18:st9=0.8<0,1,0.01>-Step 9
slider19:st10=0.3<0,1,0.01>-Step 10
slider20:st11=0.55<0,1,0.01>-Step 11
slider21:st12=0.95<0,1,0.01>-Step 12
slider22:st13=0.2<0,1,0.01>-Step 13
slider23:st14=0.65<0,1,0.01>-Step 14
slider24:st15=0.45<0,1,0.01>-Step 15
slider25:st16=0.85<0,1,0.01>-Step 16
options:no_meter

@init
ph = 0;
cur = slider(10);

@block
beats = 16 / (2 ^ tbase);
(play_state & 1) ? ( ph = beat_position / beats; ) : ( ph += tempo / 60 / beats * samplesblock / srate; );
n = max(1, floor(nsteps + 0.5));
ph > 100000 ? ( ph -= n * floor(ph / n); );
pos = floor(ph) % n;
target = slider(10 + pos);
k = smooth > 0.001 ? min(1, samplesblock / srate / (smooth * 0.2)) : 1;
cur += (target - cur) * k;
out = bipolar >= 0.5 ? 0.5 + (cur - 0.5) * amount : cur * amount;
sliderchange(1 + 64);
]]

local RANDOM_SRC = [[
desc:TK Bit Random
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): random values for REAPER's
// parameter linking. Type: Sample & Hold (held, or gliding by Smooth), Perlin (smooth noise),
// Sine (a half sine from value to value) or Lorenz (the attractor's X). Feedback: how often a
// value of 16 steps ago comes back (all the way: the 16 steps repeat). Trigger: Free, Gate (a
// new value on each note) or Sync (from the start when the song starts). Audio passes through.
slider1:out=0.5<0,1,0.0001>Output
slider2:rate=2<0.02,20,0.01:log>Rate (Hz)
slider3:sync=0<0,1,1{Free,Sync}>Mode
slider4:tbase=5<0,7,1{4/1,2/1,1/1,1/2,1/4,1/8,1/16,1/32}>Timebase
slider5:smooth=0.5<0,1,0.01>Smooth
slider6:amount=1<0,1,0.01>Amount
slider7:bipolar=1<0,1,1{Off,On}>Bipolar
slider8:feedback=0<0,1,0.01>Feedback
slider9:trig=0<0,2,1{Free,Gate,Sync}>Trigger
slider10:kind=0<0,3,1{Sample & Hold,Perlin,Sine,Lorenz}>Type
slider11:clock=-1<-1,19,1{-,Hz,kHz,Bar,1/2,1/4,1/8,1/16,1/32,1/2 dotted,1/4 dotted,1/8 dotted,1/16 dotted,1/32 dotted,1/2 triplet,1/4 triplet,1/8 triplet,1/16 triplet,1/32 triplet,Pitch,Hold}>Clock
options:no_meter

@init
BUF = 100;  i = 0;  loop(16, BUF[i] = rand(1);  i += 1);
bi = 0;  ph = 0;  held = BUF[0];  v = held;  prev = held;  pv2 = rand(1);  nx2 = rand(1);
lx = 0.1;  ly = 0;  lz = 0;  wasplay = 0;
// the next step: from 16 steps ago when Feedback says so, else a new one
function step() (
  bi = (bi + 1) % 16;
  rand(1) >= feedback ? BUF[bi] = rand(1);
  prev = v;  held = BUF[bi];
);
function restart() ( ph = 0;  step(); );
// the clock (Bitwig's): -1 = Mode / Timebase as before; 0 Hz, 1 kHz, 2 bar, 3-7 1/2-1/32, 8-12 dotted,
// 13-17 triplets, 18 the pitch of the latest note, 19 hold. In note values the rate scales it
function clockf() local(c, b) (
  c = floor(clock + 0.5);
  c < 0 ? ( csync = sync >= 0.5;  cbeats = 16 / (2 ^ tbase);  csync ? tempo / 60 / cbeats : rate; )
  : c == 0 ? ( csync = 0;  rate; ) : c == 1 ? ( csync = 0;  rate * 1000; ) : c == 19 ? ( csync = 0;  0; )
  : c == 18 ? ( csync = 0;  440 * 2 ^ ((lastn - 69) / 12) * rate; )
  : (
    b = c == 2 ? ts_num * 4 / max(ts_denom, 1) : c <= 7 ? 2 / 2 ^ (c - 3) : c <= 12 ? 3 / 2 ^ (c - 8) : 4 / 3 / 2 ^ (c - 13);
    csync = 1;  cbeats = b / max(rate, 0.0001);
    tempo / 60 / cbeats;
  );
);

@block
gate = 0;
while (midirecv(o, m1, m2, m3)) (
  (m1 & 0xF0) == 0x90 && m3 > 0 ? ( gate = 1;  lastn = m2; );
  midisend(o, m1, m2, m3);
);
f = clockf();                                      // (steps a second)
pl = play_state & 1;
trig > 0.5 && trig < 1.5 && gate ? restart();
trig > 1.5 && pl && !wasplay ? restart();
wasplay = pl;
lastph = ph;
csync && trig < 0.5 ? (
  pl ? ( ph = beat_position / cbeats; ) : ( ph += f * samplesblock / srate; );
) : (
  ph += f * samplesblock / srate;
);
ph -= floor(ph);
ph < lastph ? step();
// a second, faster row of values for Perlin's detail
p2 = ph * 2;  p2 -= floor(p2);
p2 < lp2 ? ( pv2 = nx2;  nx2 = rand(1); );
lp2 = p2;
kind < 0.5 ? (
  smooth > 0.001 ? (
    t = min(1, ph / smooth);
    t = 0.5 - 0.5 * cos($pi * t);
    v = prev + (held - prev) * t;
  ) : ( v = held; );
) : kind < 1.5 ? (
  t = ph * ph * ph * (ph * (ph * 6 - 15) + 10);
  t2 = p2 * p2 * p2 * (p2 * (p2 * 6 - 15) + 10);
  v = 0.75 * (prev + (held - prev) * t) + 0.25 * (pv2 + (nx2 - pv2) * t2);
) : kind < 2.5 ? (
  v = prev + (held - prev) * (0.5 - 0.5 * cos($pi * ph));
) : (
  // Lorenz: sigma 10, rho 28, beta 8/3, in small steps; the faster the rate, the faster it runs
  n = max(1, ceil(f * samplesblock / srate * 2 / 0.004));
  dt = f * samplesblock / srate * 2 / n;
  loop(n,
    dx = 10 * (ly - lx);  dy = lx * (28 - lz) - ly;  dz = lx * ly - 8 / 3 * lz;
    lx += dx * dt;  ly += dy * dt;  lz += dz * dt;
  );
  v = max(0, min(1, (lx + 20) / 40));
);
out = bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount : v * amount;
sliderchange(1);
]]

local FOLLOWER_SRC = [[
desc:TK Bit Follower
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): an envelope follower for REAPER's
// parameter linking: the level of the track (or sidechain 3/4), -60..0 dB = 0..1.
slider1:out=0<0,1,0.0001>Output
slider2:att=10<0.1,500,0.1:log>Rise (ms)
slider3:rel=200<1,3000,1:log>Fall (ms)
slider4:gain=0<-24,24,0.1>Gain (dB)
slider5:input=0<0,1,1{Main,Sidechain 3/4}>Input
slider6:amount=1<0,1,0.01>Amount
slider7:bipolar=0<0,1,1{Off,On}>Bipolar
slider8:lvl=-120<-120,12,0.1>-Level (dB)
in_pin:left
in_pin:right
in_pin:sidechain left
in_pin:sidechain right
out_pin:left
out_pin:right
options:no_meter

@init
env = 0;

@slider
ga = exp(-1 / max(1, att * 0.001 * srate));
gr = exp(-1 / max(1, rel * 0.001 * srate));
g = 10 ^ (gain / 20);

@sample
x = input >= 0.5 ? max(abs(spl2), abs(spl3)) : max(abs(spl0), abs(spl1));
x *= g;
env = x > env ? ga * env + (1 - ga) * x : gr * env + (1 - gr) * x;

@block
db = env > 0.000001 ? 20 * log10(env) : -120;
v = min(1, max(0, (db + 60) / 60));
out = bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount : v * amount;
lvl = max(-120, db);                // what it hears, for the panel's input meter
sliderchange(1 + 128);
]]

-- Sample and Hold (Bitwig's): takes its Input (route another modulator to it) at each step and holds
-- it; Smoothing glides there over that share of the step. Restart: Free, Gate (on each note), Sync.
local SH_SRC = [[
desc:TK Bit Sample and Hold
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): holds its Input at each step.
slider1:out=0.5<0,1,0.0001>Output
slider2:inp=0.5<0,1,0.0001>Input
slider3:smooth=0<0,1,0.01>Smoothing
slider4:rate=4<0.02,50,0.01:log>Rate (Hz)
slider5:sync=1<0,1,1{Free,Sync}>Mode
slider6:tbase=4<0,7,1{4/1,2/1,1/1,1/2,1/4,1/8,1/16,1/32}>Timebase
slider7:restart=0<0,2,1{Free,Gate,Sync}>Restart
slider8:amount=1<0,1,0.01>Amount
slider9:bipolar=0<0,1,1{Off,On}>Bipolar
slider10:clock=-1<-1,19,1{-,Hz,kHz,Bar,1/2,1/4,1/8,1/16,1/32,1/2 dotted,1/4 dotted,1/8 dotted,1/16 dotted,1/32 dotted,1/2 triplet,1/4 triplet,1/8 triplet,1/16 triplet,1/32 triplet,Pitch,Hold}>Clock
options:no_meter

@init
ph = 0;  held = 0.5;  prev = 0.5;  v = 0.5;  wasplay = 0;
function take() ( prev = v;  held = inp; );
// the clock (Bitwig's): -1 = Mode / Timebase as before; 0 Hz, 1 kHz, 2 bar, 3-7 1/2-1/32, 8-12 dotted,
// 13-17 triplets, 18 the pitch of the latest note, 19 hold. In note values the rate scales it
function clockf() local(c, b) (
  c = floor(clock + 0.5);
  c < 0 ? ( csync = sync >= 0.5;  cbeats = 16 / (2 ^ tbase);  csync ? tempo / 60 / cbeats : rate; )
  : c == 0 ? ( csync = 0;  rate; ) : c == 1 ? ( csync = 0;  rate * 1000; ) : c == 19 ? ( csync = 0;  0; )
  : c == 18 ? ( csync = 0;  440 * 2 ^ ((lastn - 69) / 12) * rate; )
  : (
    b = c == 2 ? ts_num * 4 / max(ts_denom, 1) : c <= 7 ? 2 / 2 ^ (c - 3) : c <= 12 ? 3 / 2 ^ (c - 8) : 4 / 3 / 2 ^ (c - 13);
    csync = 1;  cbeats = b / max(rate, 0.0001);
    tempo / 60 / cbeats;
  );
);

@block
gate = 0;
while (midirecv(o, m1, m2, m3)) (
  (m1 & 0xF0) == 0x90 && m3 > 0 ? ( gate = 1;  lastn = m2; );
  midisend(o, m1, m2, m3);
);
f = clockf();
pl = play_state & 1;
restart > 0.5 && restart < 1.5 && gate ? ( ph = 0;  take(); );
restart > 1.5 && pl && !wasplay ? ( ph = 0;  take(); );
wasplay = pl;
lastph = ph;
csync && restart < 0.5 && pl ? ( ph = beat_position / cbeats; ) : ( ph += f * samplesblock / srate; );
ph -= floor(ph);
ph < lastph ? take();
smooth > 0.001 ? (
  t = min(1, ph / smooth);
  v = prev + (held - prev) * (0.5 - 0.5 * cos($pi * t));
) : ( v = held; );
out = bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount : v * amount;
sliderchange(1);
]]
-- Math (Bitwig's): A and B (route modulators to them) as one: A x B, A + B, A - B, the lower, the
-- higher, or A quantized in steps of B
local MATH_SRC = [[
desc:TK Bit Math
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): two values as one.
slider1:out=0<0,1,0.0001>Output
slider2:a=0.5<0,1,0.0001>A
slider3:b=0.5<0,1,0.0001>B
slider4:op=0<0,5,1{MUL,ADD,SUB,MIN,MAX,QUA}>Operation
slider5:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@block
out = op < 0.5 ? a * b : op < 1.5 ? min(1, a + b) : op < 2.5 ? max(0, a - b) : op < 3.5 ? min(a, b) : op < 4.5 ? max(a, b)
  : ( b > 0.001 ? min(1, floor(a / b + 0.5) * b) : a );
sliderchange(1);
]]
-- Select-4 (Bitwig's): one Position fades over four outputs (0 %: output 1, 100 %: output 2, ...
-- 300 %: output 4; in between two of them share it)
local SEL4_SRC = [[
desc:TK Bit Select-4
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): one position over four outputs.
slider1:o1=1<0,1,0.0001>Output 1
slider2:o2=0<0,1,0.0001>Output 2
slider3:o3=0<0,1,0.0001>Output 3
slider4:o4=0<0,1,0.0001>Output 4
slider5:pos=0<0,3,0.001>Position
slider6:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@block
o1 = max(0, 1 - abs(pos));  o2 = max(0, 1 - abs(pos - 1));  o3 = max(0, 1 - abs(pos - 2));  o4 = max(0, 1 - abs(pos - 3));
sliderchange(15);
]]
-- Mix (Bitwig's): a crossfade from A to B (route modulators to all three)
local MIX_SRC = [[
desc:TK Bit Mix
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): from A to B by Mix.
slider1:out=0<0,1,0.0001>Output
slider2:a=0<0,1,0.0001>A
slider3:b=1<0,1,0.0001>B
slider4:mix=0.5<0,1,0.0001>Mix
slider5:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@block
out = a + (b - a) * mix;
sliderchange(1);
]]
-- Segments (Bitwig's): a shape of up to 16 points, played per note or running. Mode: One shot, Hold
-- (waits at the loop's end while a note is held), Loop (repeats the loop while held), Ping pong (back
-- and forth in the loop while held). Trigger: Note, Free (runs as an LFO), Sync (from the start when
-- the song starts). Smooth: a lag on the output
local SEG_SRC = [[
desc:TK Bit Segments
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): a drawn shape of up to 16 points for
// REAPER's parameter linking, per note or running. It passes the MIDI and the audio on.
slider1:out=0<0,1,0.0001>Output
slider2:rate=1<0.01,20,0.01:log>Rate (Hz)
slider3:clock=2<-1,19,1{-,Hz,kHz,Bar,1/2,1/4,1/8,1/16,1/32,1/2 dotted,1/4 dotted,1/8 dotted,1/16 dotted,1/32 dotted,1/2 triplet,1/4 triplet,1/8 triplet,1/16 triplet,1/32 triplet,Pitch,Hold}>Clock
slider4:mode=0<0,3,1{One shot,Hold,Loop,Ping pong}>Mode
slider5:trig=0<0,2,1{Note,Free,Sync}>Trigger
slider6:single=0<0,1,1{Off,On}>Single
slider7:smooth=1<0,1,1{Off,On}>Smooth
slider8:lag=10<0.1,1000,0.1:log>Lag (ms)
slider9:amount=1<0,1,0.01>Amount
slider10:bipolar=0<0,1,1{Off,On}>Bipolar
slider11:pos=0<0,1,0.0001>-Position
slider12:np=4<2,16,1>-Points
slider13:0<0,1,0.0001>-X1
slider14:0.2<0,1,0.0001>-X2
slider15:0.55<0,1,0.0001>-X3
slider16:1<0,1,0.0001>-X4
slider17:1<0,1,0.0001>-X5
slider18:1<0,1,0.0001>-X6
slider19:1<0,1,0.0001>-X7
slider20:1<0,1,0.0001>-X8
slider21:1<0,1,0.0001>-X9
slider22:1<0,1,0.0001>-X10
slider23:1<0,1,0.0001>-X11
slider24:1<0,1,0.0001>-X12
slider25:1<0,1,0.0001>-X13
slider26:1<0,1,0.0001>-X14
slider27:1<0,1,0.0001>-X15
slider28:1<0,1,0.0001>-X16
slider29:0<0,1,0.0001>-Y1
slider30:1<0,1,0.0001>-Y2
slider31:0.6<0,1,0.0001>-Y3
slider32:0<0,1,0.0001>-Y4
slider33:0<0,1,0.0001>-Y5
slider34:0<0,1,0.0001>-Y6
slider35:0<0,1,0.0001>-Y7
slider36:0<0,1,0.0001>-Y8
slider37:0<0,1,0.0001>-Y9
slider38:0<0,1,0.0001>-Y10
slider39:0<0,1,0.0001>-Y11
slider40:0<0,1,0.0001>-Y12
slider41:0<0,1,0.0001>-Y13
slider42:0<0,1,0.0001>-Y14
slider43:0<0,1,0.0001>-Y15
slider44:0<0,1,0.0001>-Y16
slider45:-0.3<-1,1,0.0001>-Bend 1
slider46:0<-1,1,0.0001>-Bend 2
slider47:0.3<-1,1,0.0001>-Bend 3
slider48:0<-1,1,0.0001>-Bend 4
slider49:0<-1,1,0.0001>-Bend 5
slider50:0<-1,1,0.0001>-Bend 6
slider51:0<-1,1,0.0001>-Bend 7
slider52:0<-1,1,0.0001>-Bend 8
slider53:0<-1,1,0.0001>-Bend 9
slider54:0<-1,1,0.0001>-Bend 10
slider55:0<-1,1,0.0001>-Bend 11
slider56:0<-1,1,0.0001>-Bend 12
slider57:0<-1,1,0.0001>-Bend 13
slider58:0<-1,1,0.0001>-Bend 14
slider59:0<-1,1,0.0001>-Bend 15
slider60:0.2<0,1,0.0001>-Loop start
slider61:0.55<0,1,0.0001>-Loop end
options:no_meter

@init
ph = 0;  dir = 1;  run = 0;  nheld = 0;  wasplay = 0;  vs = -1;
// the shape at x: from point k to k + 1 bent by Bend k (as TK Bit Remap)
function seg(x) local(n, k, xa, xb, ya, yb, t, bd) (
  n = max(2, min(16, floor(np + 0.5)));
  k = 0;
  while (k < n - 2 && x >= slider(14 + k)) ( k += 1; );
  xa = slider(13 + k);  xb = slider(14 + k);  ya = slider(29 + k);  yb = slider(30 + k);
  t = xb > xa ? max(0, min(1, (x - xa) / (xb - xa))) : 1;
  bd = slider(45 + k);
  t = bd >= 0 ? t ^ (8 ^ bd) : 1 - (1 - t) ^ (8 ^ -bd);
  max(0, min(1, ya + (yb - ya) * t));
);
// the clock (Bitwig's): 0 Hz, 1 kHz, 2 bar, 3-7 1/2-1/32, 8-12 dotted, 13-17 triplets, 18 the pitch
// of the latest note, 19 hold. The whole shape takes one; in note values the rate scales it
function clockf() local(c, b) (
  c = floor(clock + 0.5);
  c == 0 ? rate : c == 1 ? rate * 1000 : c == 19 ? 0 : c == 18 ? 440 * 2 ^ ((lastn - 69) / 12) * rate
  : (
    b = c <= 2 ? ts_num * 4 / max(ts_denom, 1) : c <= 7 ? 2 / 2 ^ (c - 3) : c <= 12 ? 3 / 2 ^ (c - 8) : 4 / 3 / 2 ^ (c - 13);
    tempo / 60 / (b / max(rate, 0.0001));
  );
);

@block
start = 0;
while (midirecv(o, m1, m2, m3)) (
  s = m1 & 0xF0;
  s == 0x90 && m3 > 0 ? (
    nheld += 1;  lastn = m2;
    (single < 0.5 || nheld == 1) ? start = 1;
  ) : (s == 0x80 || s == 0x90) ? (
    nheld = max(0, nheld - 1);
  ) : s == 0xB0 && (m2 == 120 || m2 == 123) ? (
    nheld = 0;
  );
  midisend(o, m1, m2, m3);
);
pl = play_state & 1;
trig < 0.5 ? (
  start ? ( ph = 0;  dir = 1;  run = 1; );
  g = nheld > 0;
) : (
  run = 1;
  g = (mode >= 0.5 && mode < 1.5) ? 0 : 1;         // (running, Hold would wait for ever: it plays through)
  trig > 1.5 && pl && !wasplay ? ( ph = 0;  dir = 1; );
);
wasplay = pl;
d = clockf() * samplesblock / srate;
ls = min(slider(60), slider(61));  le = max(slider(60), slider(61));
lp = le - ls > 0.001;
run ? (
  prev = ph;
  mode < 0.5 ? (
    ph += d;
  ) : mode < 1.5 ? (
    g && ph <= le ? ( ph = min(le, ph + d); ) : ( ph += d; );
  ) : mode < 2.5 ? (
    ph += d;
    g && lp && prev <= le && ph > le ? (
      ex = ph - le;  ex -= floor(ex / (le - ls)) * (le - ls);
      ph = ls + ex;
    );
  ) : (
    !g ? dir = 1;
    ph += d * dir;
    g && lp && dir > 0 && prev <= le && ph > le ? ( ph = max(ls, le - (ph - le));  dir = -1; );
    dir < 0 && ph < ls ? ( ph = min(le, ls + (ls - ph));  dir = 1; );
    ph = max(0, ph);
  );
  ph >= 1 ? (
    trig > 0.5 ? ( ph -= floor(ph);  dir = 1; ) : ( ph = 1;  run = 0; );
  );
);
v = seg(max(0, min(1, ph)));
smooth >= 0.5 && lag > 0 ? (
  a = exp(-samplesblock / max(1, lag * 0.001 * srate));
  vs < 0 ? vs = v;
  vs = a * vs + (1 - a) * v;
) : ( vs = v; );
out = bipolar >= 0.5 ? 0.5 + (vs - 0.5) * amount : vs * amount;
pos = ph;
sliderchange(1 + 1024);
]]
local MACRO_SRC = [[
desc:TK Bit Macro
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): one knob (Value, automatable) for
// REAPER's parameter linking. Audio passes through.
slider1:out=0<0,1,0.0001>Output
slider2:value=0<0,1,0.001>Value
slider3:amount=1<0,1,0.01>Amount
slider4:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@slider
out = bipolar >= 0.5 ? 0.5 + (value - 0.5) * amount : value * amount;

@block
out = bipolar >= 0.5 ? 0.5 + (value - 0.5) * amount : value * amount;
sliderchange(1);
]]

-- five more (2026-11-26): ADSR, MIDI and Keytrack read the MIDI notes, so they sit at the START
-- of the chain (an instrument does not pass its MIDI on) and send the MIDI on unchanged
local ADSR_SRC = [[
desc:TK Bit ADSR
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): an ADSR envelope for REAPER's
// parameter linking, played by the MIDI notes. It passes the MIDI and the audio on.
slider1:out=0<0,1,0.0001>Output
slider2:att=10<0.5,5000,0.1:log>Attack (ms)
slider3:dec=300<1,5000,1:log>Decay (ms)
slider4:sus=0.6<0,1,0.01>Sustain
slider5:rel=400<1,10000,1:log>Release (ms)
slider6:vel=0.5<0,1,0.01>Velocity
slider7:single=0<0,1,1{Off,On}>Single
slider8:amount=1<0,1,0.01>Amount
slider9:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@init
env = 0;
stage = 0;
held = 0;
velv = 1;
relrate = 0;

@block
while (midirecv(ofs, m1, m2, m3)) (
  st = m1 & 0xF0;
  st == 0x90 && m3 > 0 ? (
    held += 1;
    (single < 0.5 || held == 1) ? ( stage = 1; velv = m3 / 127; );
  ) : (st == 0x80 || (st == 0x90 && m3 == 0) || (st == 0xB0 && m2 == 123)) ? (
    held = (st == 0xB0) ? 0 : max(0, held - 1);
    held == 0 ? ( stage = 4; relrate = env / max(0.001, rel * 0.001); );
  );
  midisend(ofs, m1, m2, m3);
);
dt = samplesblock / srate;
stage == 1 ? ( env += dt / max(0.0005, att * 0.001); env >= 1 ? ( env = 1; stage = 2; ); );
stage == 2 ? ( env -= dt / max(0.001, dec * 0.001) * (1 - sus); env <= sus ? ( env = sus; stage = 3; ); );
stage == 3 ? ( env = sus; );
stage == 4 ? ( env -= relrate * dt; env <= 0 ? ( env = 0; stage = 0; ); );
v = env * (1 - vel * (1 - velv));
out = bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount : v * amount;
sliderchange(1);
]]

local MIDI_SRC = [[
desc:TK Bit MIDI
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): a CC, pitch bend, aftertouch or
// velocity as a source for REAPER's parameter linking. It passes the MIDI and the audio on.
slider1:out=0<0,1,0.0001>Output
slider2:type=0<0,3,1{CC,Pitch Bend,Aftertouch,Velocity}>Type
slider3:ccn=1<0,127,1>CC
slider4:chan=0<0,16,1{Omni,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16}>Channel
slider5:smooth=0.1<0,1,0.01>Smooth
slider6:amount=1<0,1,0.01>Amount
slider7:bipolar=0<0,1,1{Off,On}>Bipolar
slider8:learn=0<0,1,1{Off,On}>-Learn
options:no_meter

@init
val = type == 1 ? 0.5 : 0;
cur = val;

@block
while (midirecv(ofs, m1, m2, m3)) (
  st = m1 & 0xF0;
  ch = (m1 & 0x0F) + 1;
  // Learn CC: the next CC that comes in becomes the controller
  (learn >= 0.5 && st == 0xB0) ? ( ccn = m2; type = 0; learn = 0; sliderchange(2 + 4 + 128); );
  (chan < 0.5 || ch == chan) ? (
    type == 0 ? ( (st == 0xB0 && m2 == ccn) ? ( val = m3 / 127; ); ) :
    type == 1 ? ( st == 0xE0 ? ( val = (m3 * 128 + m2) / 16383; ); ) :
    type == 2 ? ( st == 0xD0 ? ( val = m2 / 127; ); st == 0xA0 ? ( val = m3 / 127; ); ) :
    ( (st == 0x90 && m3 > 0) ? ( val = m3 / 127; ); );
  );
  midisend(ofs, m1, m2, m3);
);
k = smooth > 0.001 ? min(1, samplesblock / srate / (smooth * 0.3)) : 1;
cur += (val - cur) * k;
out = bipolar >= 0.5 ? 0.5 + (cur - 0.5) * amount : cur * amount;
sliderchange(1);
]]

local KEYTRACK_SRC = [[
desc:TK Bit Keytrack
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the note played (Low note = 0 ..
// High note = 1) as a source for REAPER's parameter linking. Passes the MIDI and audio on.
slider1:out=0<0,1,0.0001>Output
slider2:lo=36<0,127,1>Low note
slider3:hi=96<0,127,1>High note
slider4:glide=0<0,1,0.01>Glide
slider5:amount=1<0,1,0.01>Amount
slider6:bipolar=0<0,1,1{Off,On}>Bipolar
slider7:npts=2<2,8,1>-Points
slider8:kpos=0<0,1,0.001>-Key
slider10:x1=0<0,1,0.001>-P1 x
slider11:y1=0<0,1,0.001>-P1 y
slider12:x2=1<0,1,0.001>-P2 x
slider13:y2=1<0,1,0.001>-P2 y
slider14:x3=0<0,1,0.001>-P3 x
slider15:y3=0<0,1,0.001>-P3 y
slider16:x4=0<0,1,0.001>-P4 x
slider17:y4=0<0,1,0.001>-P4 y
slider18:x5=0<0,1,0.001>-P5 x
slider19:y5=0<0,1,0.001>-P5 y
slider20:x6=0<0,1,0.001>-P6 x
slider21:y6=0<0,1,0.001>-P6 y
slider22:x7=0<0,1,0.001>-P7 x
slider23:y7=0<0,1,0.001>-P7 y
slider24:x8=0<0,1,0.001>-P8 x
slider25:y8=0<0,1,0.001>-P8 y
options:no_meter

@init
note = 60;
cur = 0;

@block
while (midirecv(ofs, m1, m2, m3)) (
  st = m1 & 0xF0;
  (st == 0x90 && m3 > 0) ? ( note = m2; );
  midisend(ofs, m1, m2, m3);
);
t = hi != lo ? (note - lo) / (hi - lo) : 0;
t = min(1, max(0, t));
// the curve: points P1..Pn (x sorted, 0..1), straight between them
n = max(2, min(8, floor(npts + 0.5)));
target = slider(11);
t > slider(10) ? (
  i = 0;
  loop(n - 1,
    xa = slider(10 + 2 * i); ya = slider(11 + 2 * i);
    xb = slider(12 + 2 * i); yb = slider(13 + 2 * i);
    (t >= xa && t <= xb) ? ( target = xb > xa ? ya + (yb - ya) * (t - xa) / (xb - xa) : yb; );
    i += 1;
  );
  t > slider(10 + 2 * (n - 1)) ? ( target = slider(11 + 2 * (n - 1)); );
);
kpos = t;
k = glide > 0.001 ? min(1, samplesblock / srate / (glide * 0.5)) : 1;
cur += (target - cur) * k;
out = bipolar >= 0.5 ? 0.5 + (cur - 0.5) * amount : cur * amount;
sliderchange(1 + 128);
]]

local MACRO4_SRC = [[
desc:TK Bit Macro-4
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): four knobs, each its own source
// for REAPER's parameter linking (automatable). Audio passes through.
slider1:mc1=0<0,1,0.001>Macro 1
slider2:mc2=0<0,1,0.001>Macro 2
slider3:mc3=0<0,1,0.001>Macro 3
slider4:mc4=0<0,1,0.001>Macro 4
slider5:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@block
]]

local BUTTON_SRC = [[
desc:TK Bit Button
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): an on/off button (toggle or
// momentary, with a glide) as a source for REAPER's parameter linking. Audio passes through.
slider1:out=0<0,1,0.0001>Output
slider2:btn=0<0,1,1{Off,On}>Button
slider3:mode=0<0,1,1{Toggle,Momentary}>Mode
slider4:smooth=0<0,1,0.01>Smooth
slider5:amount=1<0,1,0.01>Amount
slider6:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@init
cur = 0;

@block
k = smooth > 0.001 ? min(1, samplesblock / srate / (smooth * 0.5)) : 1;
cur += ((btn >= 0.5 ? 1 : 0) - cur) * k;
out = bipolar >= 0.5 ? 0.5 + (cur - 0.5) * amount : cur * amount;
sliderchange(1);
]]

local BUTTONS_SRC = [[
desc:TK Bit Buttons
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): two on/off buttons, A and B, each
// its own source for REAPER's parameter linking. Audio passes through.
slider1:ba=0<0,1,1{Off,On}>A
slider2:bb=0<0,1,1{Off,On}>B
slider3:mode=0<0,1,1{Toggle,Momentary}>Mode
slider4:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter

@block
]]

-- global modulation (gmem): a Send on the source's track takes the modulator's output (plink,
-- base 0, scale 1) and writes it to slot n of gmem "TKBitGlobal"; a Global on another track
-- reads slot n as its Output, the source of an ordinary plink there. Both are hidden in the row.
local GSEND_SRC = [[
desc:TK Bit Global Send
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): writes In (linked from a modulator)
// to gmem slot Slot, for TK Bit Global on other tracks. Audio passes through.
slider1:inp=0<0,1,0.0001>In
slider2:slot=1<1,64,1>Slot
options:no_meter gmem=TKBitGlobal

@block
gmem[slot] = inp;
]]

local GRECV_SRC = [[
desc:TK Bit Global
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): reads gmem slot Slot (a modulator
// on another track, through TK Bit Global Send) as Output for REAPER's parameter linking.
slider1:out=0<0,1,0.0001>Output
slider2:slot=1<1,64,1>Slot
slider3:bipolar=0<0,1,1{Off,On}>Bipolar
options:no_meter gmem=TKBitGlobal

@block
out = gmem[slot];
sliderchange(1);
]]

-- FX Layer (Bitwig's container): each layer is a REAPER container, parallel with the one before,
-- ending in this small mixer (volume, pan, mute; solo through Gate, set by the panel)
local LAYER_SRC = [[
desc:TK Bit Layer
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the mixer at the end of an FX Layer's
// layer: volume, pan, mute, solo (the panel opens / closes Gate for solo).
slider1:vol=0<-60,12,0.1>Volume (dB)
slider2:pan=0<-1,1,0.01>Pan
slider3:mute=0<0,1,1{Off,On}>Mute
slider4:solo=0<0,1,1{Off,On}>Solo
slider5:gate=1<0,1,1{Off,On}>-Gate
slider6:wgain=0<-60,24,0.1>-Wet Gain
slider7:peak=0<0,1,0.001>-Peak
slider8:mode=0<0,5,1{Layer,Mid,Side,Left,Right,Notes}>-Mode
slider9:sslot=0<0,65535,1>-Sel Slot
slider10:slay=0<0,63,1>-Sel Layer
slider11:dslot=0<0,65535,1>-Drum Slot
slider12:dnote=0<0,127,1>-Drum Note
slider13:xslot=0<0,2000,1>-XY Slot
slider14:xcorner=0<0,4,1>-XY Corner
slider15:wslot=0<0,2000,1>-WG Slot
slider16:wlead=0<0,1,1>-WG Lead
slider17:nslot=0<0,150,1>-Note Slot
slider18:nrole=0<0,2,1>-Note Role
slider19:ncount=0<0,100000,1>-Notes Caught
slider20:cb1=0<0,65535,1>-Choke by 1
slider21:cb2=0<0,65535,1>-Choke by 2
slider22:cb3=0<0,65535,1>-Choke by 3
slider23:cb4=0<0,65535,1>-Choke by 4
slider24:cb5=0<0,65535,1>-Choke by 5
slider25:cb6=0<0,65535,1>-Choke by 6
slider26:cb7=0<0,65535,1>-Choke by 7
slider27:cb8=0<0,65535,1>-Choke by 8
options:no_meter gmem=TKBitSelect

@init
cl = cr = 1;
pk = 0;
son = 1;
chk = 1;
xw = 1;
EV = 0;                           // (a Note FX layer's notes this block, to send in order)
function calc() (
  g = (mute >= 0.5 || gate < 0.5 || son < 0.5 || chk < 0.5 || vol <= -59.9 || wgain <= -59.9) ? 0 : xw * 10 ^ ((vol + wgain) / 20);
  tl = g * min(1, 1 - pan);
  tr = g * min(1, 1 + pan);
);

@slider
sslot < 0.5 ? son = 1;
dslot < 0.5 ? chk = 1;
xslot < 0.5 ? xw = 1;
calc();

@block
// an FX Selector's layer: open only while the selector (gmem[slot]) points at this layer
sslot >= 0.5 ? (
  ns = floor(gmem[sslot] + 0.5) == slay ? 1 : 0;
  ns != son ? ( son = ns; calc(); );
);
// a Drum Machine pad: closed (choked) while another pad of its choke group started a note after
// this pad's last one (the TK Bit Pad at the chain's start writes those times); open at once
dslot >= 0.5 ? (
  db = 200000 + dslot * 300;
  dn = floor(dnote + 0.5);
  grp = floor(gmem[db + 129 + dn] + 0.5);
  nc = grp >= 1 && gmem[db + 270 + grp] != dn && gmem[db + 260 + grp] > gmem[db + 1 + dn] ? 0 : 1;
  // Bitwig's "choked by": the pads (notes, 16 to a slider) that cut this one, when they started a
  // note after this pad's last one
  cbw = 0;
  while (nc && cbw < 8) (
    cbm = floor(slider(20 + cbw) + 0.5);
    cbm > 0 ? (
      cbk = 0;
      loop(16,
        (cbm & (1 << cbk)) && gmem[db + 1 + cbw * 16 + cbk] > gmem[db + 1 + dn] ? nc = 0;
        cbk += 1;
      );
    );
    cbw += 1;
  );
  nc != chk ? (
    chk = nc;
    calc();
    chk ? ( cl = tl; cr = tr; );
  );
);
// Note FX Layer / Selector: its layers run one after the other (parallel layers lost notes:
// REAPER runs them side by side, measured 2026-11-30). The start of each layer puts back the
// original notes and keeps what the layers before it sent (gmem, 810000 + slot * 512: the original
// from + 0, those kept from + 256). This mixer (Role 2) sends those kept and its layer's own, in
// time order, so after the last layer every layer's notes go on.
nrole > 1.5 && nslot >= 0.5 ? (
  nb = 810000 + floor(nslot + 0.5) * 512;
  n = 0;
  while (midirecv(ofs, m1, m2, m3)) (
    n < 63 ? ( EV[n * 4] = ofs;  EV[n * 4 + 1] = m1;  EV[n * 4 + 2] = m2;  EV[n * 4 + 3] = m3;  n += 1; );
  );
  k = 0;
  loop(min(gmem[nb + 256], 63),
    EV[n * 4] = gmem[nb + 257 + k * 4];  EV[n * 4 + 1] = gmem[nb + 258 + k * 4];
    EV[n * 4 + 2] = gmem[nb + 259 + k * 4];  EV[n * 4 + 3] = gmem[nb + 260 + k * 4];
    n += 1;  k += 1;
  );
  i = 1;                                         // in time order (offset)
  loop(max(n - 1, 0),
    j = i;
    while (j > 0 && EV[(j - 1) * 4] > EV[j * 4]) (
      q = 0;
      loop(4, t0 = EV[(j - 1) * 4 + q];  EV[(j - 1) * 4 + q] = EV[j * 4 + q];  EV[j * 4 + q] = t0;  q += 1);
      j -= 1;
    );
    i += 1;
  );
  i = 0;
  loop(n,
    (EV[i * 4 + 1] & 0xF0) == 0x90 && EV[i * 4 + 3] > 0 ? ( ncount += 1;  sliderchange(2 ^ 18); );
    midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);
    i += 1;
  );
);
// Wet Gain: the first layer's mixer leads (it is the one the panel's knob, automation and
// modulation move), the other layers' mixers follow it through gmem
wslot >= 0.5 ? (
  wb = 950000 + floor(wslot + 0.5);
  wlead >= 0.5 ? ( gmem[wb] = wgain; ) : (
    nwg = gmem[wb];
    nwg != wgain ? ( wgain = nwg;  calc(); );
  );
);
// an XY FX / XY Instrument corner (A bottom left, B bottom right, C top left, D top right): its
// share of the X / Y position the TK Bit XY at the start of corner A writes (linear, the four add
// up to 1, so the level stays the same anywhere in the field)
xslot >= 0.5 && xcorner >= 0.5 ? (
  xb = 900000 + floor(xslot + 0.5) * 2;
  xx = min(max(gmem[xb], 0), 1);  yy = min(max(gmem[xb + 1], 0), 1);
  xc = floor(xcorner + 0.5);
  nw = xc == 1 ? (1 - xx) * (1 - yy) : xc == 2 ? xx * (1 - yy) : xc == 3 ? (1 - xx) * yy : xx * yy;
  abs(nw - xw) > 0.0001 ? ( xw = nw;  calc(); );
);
peak = max(min(pk, 1), peak * 0.8);
pk = 0;
sliderchange(64);

@sample
// a Note FX layer after the first: no audio (the first one passes it once), only its notes
// a split's layer: back from its mono part (Mid: L=R=M, Side: L=S R=-S, Left / Right: one side)
mode >= 4.5 ? ( spl0 = 0;  spl1 = 0; ) : mode >= 0.5 ? (
  m = (spl0 + spl1) * 0.5;
  mode < 1.5 ? ( spl0 = m; spl1 = m; ) :
  mode < 2.5 ? ( spl0 = m; spl1 = -m; ) :
  mode < 3.5 ? ( spl0 = m; spl1 = 0; ) : ( spl0 = 0; spl1 = m; );
);
cl += (tl - cl) * 0.002;
cr += (tr - cr) * 0.002;
spl0 *= cl;
spl1 *= cr;
pk = max(pk, max(abs(spl0), abs(spl1)));
]]

-- FX Selector: at the start of its first layer (the audio passes through untouched); its Index
-- says which layer plays, written to gmem for every layer mixer of this selector (one slot each)
local SELECT_SRC = [==[
desc:TK Bit Selector
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): an FX / Instrument Selector.
// One starts every layer of an Instrument Selector (layer 1's only in an FX Selector). Every
// one sees the same notes and runs the same counters and the same pseudo-random sequence, so
// they all pick the same layer for a note whatever order REAPER runs the layers in. An
// Instrument layer lets only its own note-ons through (tails ring on); an FX Selector writes
// the chosen layer to gmem for the layer mixers. Manual's Index goes from layer 1 to the others
// through gmem. The counters start again when playback starts.
slider1:index=0<0,1,0.001>Index
slider2:slot=0<0,65535,1>-Slot
slider3:nlay=2<1,64,1>-Layers
slider4:role=0<0,2,1{FX,Instrument main,Instrument layer}>-Role
slider5:mylay=0<0,63,1>-Layer
slider6:mode=0<0,8,1{Manual,Round-robin,Free-robin,Free Voice,Random,Random Other,Keyswitches,CC,Program Change}>Mode
slider7:last=0<0,63,1>-Last
slider8:ksbase=24<0,127,1>Keyswitch first note
slider9:ccnum=1<0,127,1>Switch CC
slider10:solo=0<0,1,1{Off,On}>Solo Active Layer
slider11:nsl=0<0,150,1>-Note Slot
options:no_meter gmem=TKBitSelect

@init
own = 0;                          // per pitch: the layer that has it (-1 none)
cnt = 200;                        // per layer: notes sounding
held = 300;                       // per pitch: channel + 1 of a note this layer let through (0 none)
EVS = 600;                        // this block's notes to decide on
// every layer starts again together: at load, at playback start, and when the mode or the
// number of layers changes (the panel sets those on every layer in the same moment)
function restart() (
  i = 0; loop(128, own[i] = -1; i += 1);
  memset(held, 0, 128);
  memset(cnt, 0, 64);
  rr = -1; seed = 12345; prev = -1;
);
function rnd(m) ( seed = (seed * 16807) % 2147483647; seed % max(1, m); );
restart();
sel = 0;
pmode = mode; pn = floor(nlay + 0.5);

@slider
mode != pmode || floor(nlay + 0.5) != pn ? (
  restart();
  pmode = mode; pn = floor(nlay + 0.5);
);

@block
n = max(1, floor(nlay + 0.5));
mb = 70000 + slot * 2;
idx = role > 1.5 ? min(n - 1, max(0, floor(gmem[mb] + 0.5))) : min(n - 1, floor(index * n));
mode < 0.5 ? sel = idx;
// the notes to decide on: what comes in; in a Note FX Selector (its layers one after the other) a
// later layer instead keeps what came in (the layers before's, for its mixer to send on) and takes
// the original notes the first layer kept (gmem, 810000 + slot * 512)
ne = 0;
nsl >= 0.5 && role > 1.5 ? (
  nb = 810000 + floor(nsl + 0.5) * 512;
  gmem[nb + 256] = 0;
  while (midirecv(o, a1, a2, a3)) (
    kk = gmem[nb + 256];
    kk < 63 ? (
      gmem[nb + 257 + kk * 4] = o;  gmem[nb + 258 + kk * 4] = a1;  gmem[nb + 259 + kk * 4] = a2;  gmem[nb + 260 + kk * 4] = a3;
      gmem[nb + 256] = kk + 1;
    );
  );
  kk = 0;
  loop(min(gmem[nb], 63),
    EVS[ne * 4] = gmem[nb + 1 + kk * 4];  EVS[ne * 4 + 1] = gmem[nb + 2 + kk * 4];
    EVS[ne * 4 + 2] = gmem[nb + 3 + kk * 4];  EVS[ne * 4 + 3] = gmem[nb + 4 + kk * 4];
    ne += 1;  kk += 1;
  );
) : (
  nsl >= 0.5 ? ( nb = 810000 + floor(nsl + 0.5) * 512;  gmem[nb] = 0;  gmem[nb + 256] = 0; );
  while (midirecv(o, a1, a2, a3)) (
    ne < 63 ? ( EVS[ne * 4] = o;  EVS[ne * 4 + 1] = a1;  EVS[ne * 4 + 2] = a2;  EVS[ne * 4 + 3] = a3;  ne += 1; );
    nsl >= 0.5 ? (
      kk = gmem[nb];
      kk < 63 ? (
        gmem[nb + 1 + kk * 4] = o;  gmem[nb + 2 + kk * 4] = a1;  gmem[nb + 3 + kk * 4] = a2;  gmem[nb + 4 + kk * 4] = a3;
        gmem[nb] = kk + 1;
      );
    );
  );
);
ee = 0;
loop(ne,
  ofs = EVS[ee * 4];  m1 = EVS[ee * 4 + 1];  m2 = EVS[ee * 4 + 2];  m3 = EVS[ee * 4 + 3];
  st = m1 & 0xF0;
  pass = 1;
  st == 0x90 && m3 > 0 ? (
    mode > 5.5 && mode < 6.5 && m2 >= ksbase && m2 < ksbase + n ? (
      sel = m2 - ksbase;
      pass = 0;
    ) : (
      mode < 0.5 ? ( ch = idx ) :
      mode < 1.5 ? ( rr = (rr + 1) % n; ch = rr; ) :
      mode < 2.5 ? (
        f = -1; k = 1;
        loop(n, c = (rr + k) % n; f < 0 && cnt[c] == 0 ? f = c; k += 1);
        rr = f >= 0 ? f : (rr + 1) % n;
        ch = rr;
      ) :
      mode < 3.5 ? (
        f = -1; c = 0;
        loop(n, f < 0 && cnt[c] == 0 ? f = c; c += 1);
        ch = f >= 0 ? f : 0;
      ) :
      mode < 4.5 ? ( ch = rnd(n) ) :
      mode < 5.5 ? ( ch = rnd(n); n > 1 && ch == prev ? ch = (ch + 1 + rnd(n - 1)) % n; ) :
      ( ch = sel );
      ch = min(max(ch, 0), n - 1);
      prev = ch;
      mode > 0.5 && mode < 5.5 ? sel = ch;
      own[m2] >= 0 ? cnt[own[m2]] = max(0, cnt[own[m2]] - 1);
      own[m2] = ch;
      cnt[ch] += 1;
      role > 0.5 ? pass = ch == mylay;
      (role > 0.5 && pass) ? (held[m2] = (m1 & 0x0F) + 1);
    );
  ) : st == 0x80 || st == 0x90 ? (
    own[m2] >= 0 ? ( cnt[own[m2]] = max(0, cnt[own[m2]] - 1); own[m2] = -1; );
    held[m2] = 0;
  ) : st == 0xB0 && mode > 6.5 && mode < 7.5 && m2 == ccnum ? (
    sel = min(n - 1, floor(m3 / 128 * n));
  ) : st == 0xC0 && mode > 7.5 ? (
    sel = m2 % n;
  );
  pass ? midisend(ofs, m1, m2, m3);
  ee += 1;
);
last = sel;
role < 0.5 ? ( slot >= 0.5 ? gmem[slot] = sel; ) : role < 1.5 ? (
  gmem[mb] = idx;
  (solo >= 0.5 && slot >= 0.5) ? (gmem[slot] = sel);   // (an Instrument Selector's mixers gate on it)
);
// Solo Active Layer: a layer that is not the chosen one ends its notes at once
role > 0.5 && solo >= 0.5 && sel != mylay ? (
  i = 0;
  loop(128,
    held[i] > 0 ? ( midisend(0, 0x80 | (held[i] - 1), i, 0);  held[i] = 0; );
    i += 1;
  );
);
]==]

-- The spectrum, measured inside a JSFX (Bit EQ, Multiband FX-3's first band) and shared by the
-- two: the JSFX needs "sslot" (a hidden Spec Slot slider) and options gmem=TKBitSpec, and sets
-- spec_in per sample. An FFT of 2048 points, half overlapping, only while the panel shows it
-- (the panel moves gmem[slot * 200] every frame; a second without that and it stops). Out:
-- gmem[slot * 200 + 1] the sample rate, + 2 a counter, + 8 .. + 135: 128 bands, 20 Hz - 20 kHz
-- (log), in dB of a full-scale sine, falling slowly.
local SPEC = {
  init = [[
N = 2048;  IB = 10000;  FB = 20000;  WN = 30000;  SP = 40000;
i = 0;
loop(N, WN[i] = 0.5 - 0.5 * cos(2 * $pi * i / N); i += 1);
memset(SP, -150, 128);
pos = 0;  lastw = -1;  idle = 1000000000;
function spectrum() local(i, j, k0, k1, k, a, m, mm, d, s, kf) (
  i = 0;
  loop(N, FB[2 * i] = IB[i] * WN[i];  FB[2 * i + 1] = 0;  i += 1);
  fft(FB, N);
  fft_permute(FB, N);
  j = 0;
  loop(128,
    k0 = 20 * 1000 ^ (j / 128) * N / srate;
    k1 = 20 * 1000 ^ ((j + 1) / 128) * N / srate;
    k1 - k0 < 1 ? (
      kf = (k0 + k1) * 0.5;  k = floor(kf);  a = kf - k;
      m = (1 - a) * sqrt(sqr(FB[2 * k]) + sqr(FB[2 * k + 1])) + a * sqrt(sqr(FB[2 * k + 2]) + sqr(FB[2 * k + 3]));
    ) : (
      m = 0;  k = floor(k0);
      while (k <= k1 && k < N / 2) (
        mm = sqrt(sqr(FB[2 * k]) + sqr(FB[2 * k + 1]));
        mm > m ? (m = mm);
        k += 1;
      );
    );
    d = 20 * log10(max(m * 4 / N, 0.0000001));
    s = SP[j];
    s = d > s ? d : s + (d - s) * 0.25;
    SP[j] = s;
    gmem[gb + 8 + j] = s;
    j += 1;
  );
  gmem[gb + 1] = srate;
  gmem[gb + 2] += 1;
);
]],
  block = [[
sslot >= 0.5 ? (
  gb = floor(sslot + 0.5) * 200;
  hb = gmem[gb];
  hb != lastw ? ( lastw = hb;  idle = 0; ) : ( idle += samplesblock; );
  watching = idle < srate;
) : ( watching = 0; );
]],
  sample = [[
watching ? (
  IB[pos] = spec_in;
  pos += 1;
  pos >= N ? (
    spectrum();
    memcpy(IB, IB + N / 2, N / 2);
    pos = N / 2;
  );
);
]],
}

-- Note FX Layer: the start of every layer (they run one after the other). The first keeps the
-- original notes (and lets them through); the others keep what the layers before sent (for the
-- layer's mixer to send on) and put the original notes back
local NOTEIN_SRC = [[
desc:TK Bit Note In
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the start of a Note FX Layer's layer.
slider1:slot=0<0,150,1>-Slot
slider2:role=1<1,2,1>-Role
slider3:got=0<0,100000,1>-Got
options:no_meter gmem=TKBitSelect

@block
slot >= 0.5 ? (
  nb = 810000 + floor(slot + 0.5) * 512;
  role < 1.5 ? (
    gmem[nb] = 0;  gmem[nb + 256] = 0;
    while (midirecv(o, a1, a2, a3)) (
      (a1 & 0xF0) == 0x90 && a3 > 0 ? ( got += 1;  sliderchange(4); );
      k = gmem[nb];
      k < 63 ? (
        gmem[nb + 1 + k * 4] = o;  gmem[nb + 2 + k * 4] = a1;  gmem[nb + 3 + k * 4] = a2;  gmem[nb + 4 + k * 4] = a3;
        gmem[nb] = k + 1;
      );
      midisend(o, a1, a2, a3);
    );
  ) : (
    gmem[nb + 256] = 0;
    while (midirecv(o, a1, a2, a3)) (
      (a1 & 0xF0) == 0x90 && a3 > 0 ? ( got += 1;  sliderchange(4); );
      k = gmem[nb + 256];
      k < 63 ? (
        gmem[nb + 257 + k * 4] = o;  gmem[nb + 258 + k * 4] = a1;  gmem[nb + 259 + k * 4] = a2;  gmem[nb + 260 + k * 4] = a3;
        gmem[nb + 256] = k + 1;
      );
    );
    k = 0;
    loop(min(gmem[nb], 63),
      midisend(gmem[nb + 1 + k * 4], gmem[nb + 2 + k * 4], gmem[nb + 3 + k * 4], gmem[nb + 4 + k * 4]);
      k += 1;
    );
  );
);
]]

-- Note FX Layer / Selector: after the layers (not in parallel), it sends the notes every layer's
-- mixer caught this block, in time order (REAPER itself passes on only the first layer's)
local NOTEMERGE_SRC = [[
desc:TK Bit Note Merge
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the end of a Note FX Layer / Note FX
// Selector. Sends the notes its layers' mixers caught (gmem TKBitSelect, 810000 + slot * 256).
slider1:slot=0<0,300,1>-Slot
slider2:got=0<0,100000,1>-Got
slider3:sent=0<0,100000,1>-Sent
slider4:inc=0<0,100000,1>-In
options:no_meter gmem=TKBitSelect

@init
EV = 0;

@block
while (midirecv(o2, a1, a2, a3)) (
  (a1 & 0xF0) == 0x90 && a3 > 0 ? ( inc += 1;  sliderchange(8); );
  midisend(o2, a1, a2, a3);
);
slot >= 0.5 ? (
  nb = 810000 + floor(slot + 0.5) * 256;
  n = 0;
  k = 0;
  loop(min(gmem[nb], 63),
    EV[n * 4] = gmem[nb + 1 + k * 4];  EV[n * 4 + 1] = gmem[nb + 2 + k * 4];
    EV[n * 4 + 2] = gmem[nb + 3 + k * 4];  EV[n * 4 + 3] = gmem[nb + 4 + k * 4];
    n += 1;  k += 1;
  );
  gmem[nb] = 0;
  i = 1;
  loop(max(n - 1, 0),
    j = i;
    while (j > 0 && EV[(j - 1) * 4] > EV[j * 4]) (
      q = 0;
      loop(4, t0 = EV[(j - 1) * 4 + q];  EV[(j - 1) * 4 + q] = EV[j * 4 + q];  EV[j * 4 + q] = t0;  q += 1);
      j -= 1;
    );
    i += 1;
  );
  i = 0;
  loop(n,
    (EV[i * 4 + 1] & 0xF0) == 0x90 && EV[i * 4 + 3] > 0 ? ( got += 1;  sent += 1; );
    midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);
    i += 1;
  );
  sliderchange(2 + 4);
);
]]

-- XY FX / XY Instrument: at the start of corner A; its X and Y are the container's knobs (mapped),
-- written to gmem for the four corners' mixers (the audio and notes pass untouched)
local XY_SRC = [[
desc:TK Bit XY
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the position of an XY FX / XY
// Instrument. The mixers at the end of its four corners take their share from it.
slider1:x=0.5<0,1,0.001>X
slider2:y=0.5<0,1,0.001>Y
slider3:slot=0<0,2000,1>-Slot
options:no_meter gmem=TKBitSelect

@block
slot >= 0.5 ? (
  b = 900000 + floor(slot + 0.5) * 2;
  gmem[b] = x;
  gmem[b + 1] = y;
);
]]

-- The Sampler's filter, a block like SPEC (its own prefix flt_, its own instances), so it can sit
-- in another JSFX later: a TPT state-variable filter (low / high / band pass), 12 or 24 dB, the
-- cutoff gliding in log every 16 samples (no zipper while dragging or modulating). It reads the
-- sliders on, type, cut, res, slope.
local FLT = {
  init = [[
function flt_coef() local(f, g) (
  f = min(max(exp(flt_lc + flt_mod * 0.693147), 20), srate * 0.45);
  g = tan($pi * f / srate);
  flt_k = 2 - 1.95 * min(max(res, 0), 1);
  flt_a1 = 1 / (1 + g * (g + flt_k));  flt_a2 = g * flt_a1;  flt_a3 = g * flt_a2;
);
function flt_svf(x) instance(s1, s2) local(v1, v2, v3) (
  v3 = x - s2;
  v1 = flt_a1 * s1 + flt_a2 * v3;
  v2 = s2 + flt_a2 * s1 + flt_a3 * v3;
  s1 = 2 * v1 - s1;  s2 = 2 * v2 - s2;
  type < 0.5 ? v2 : type < 1.5 ? x - flt_k * v1 - v2 : v1 * flt_k;
);
flt_lc = log(max(cut, 20));
flt_mod = 0;
flt_cnt = 0;
flt_coef();
]],
  sample = [[
flt_cnt <= 0 ? (
  flt_cnt = 16;
  flt_lc += (log(max(cut, 20)) - flt_lc) * 0.2;
  flt_coef();
);
flt_cnt -= 1;
flt_l = flt_aL.flt_svf(flt_l);  flt_r = flt_aR.flt_svf(flt_r);
slope >= 0.5 ? ( flt_l = flt_bL.flt_svf(flt_l);  flt_r = flt_bR.flt_svf(flt_r); );
]],
}
local FILTER_SRC = [[
desc:TK Bit Filter
//tags: filter
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the filter of a Bit Sampler, right
// after its ReaSamplOmatic5000 (the Sampler view draws it).
slider1:on=0<0,1,1{Off,On}>On
slider2:type=0<0,2,1{Low pass,High pass,Band pass}>Type
slider3:cut=2000<20,20000,1:log=632.456>Cutoff
slider4:res=0.2<0,1,0.01>Resonance
slider5:slope=0<0,1,1{12 dB/oct,24 dB/oct}>Slope
slider6:envamt=0<-6,6,0.01>Env Amount (oct)
slider7:fatt=5<1,2000,1:log=100>Env Attack (ms)
slider8:fdec=300<1,5000,1:log=500>Env Decay (ms)
slider9:kt=0<0,1,0.01>Keytrack
slider10:velamt=0<0,6,0.01>Velocity (oct)
options:no_meter

@init
]] .. FLT.init .. [[
lastnote = 60;  lastvel = 0;  env = 0;  env_st = 0;

@block
// the notes the sampler gets (they pass on): a note-on starts the envelope, keytrack and
// velocity follow the last note
while (midirecv(ofs, m1, m2, m3)) (
  (m1 & 0xF0) == 0x90 && m3 > 0 ? ( lastnote = m2;  lastvel = m3 / 127;  env_st = 1; );
  midisend(ofs, m1, m2, m3);
);
env_ai = 16 / max(1, fatt * 0.001 * srate);
env_dc = exp(-4.6 * 16 / max(1, fdec * 0.001 * srate));

@sample
on >= 0.5 ? (
  flt_cnt <= 0 ? (
    env_st == 1 ? ( env += env_ai;  env >= 1 ? ( env = 1;  env_st = 2; ); )
    : env_st == 2 ? ( env *= env_dc;  env < 0.0001 ? ( env = 0;  env_st = 0; ); );
    flt_mod = envamt * env + kt * (lastnote - 60) / 12 + velamt * lastvel;
  );
  flt_l = spl0;  flt_r = spl1;
]] .. FLT.sample .. [[
  spl0 = flt_l;  spl1 = flt_r;
);
]]

-- TK Bit Step Seq: Bitwig's Stepwise, a step sequencer as a device (the Steps modulator is "TK Bit Steps"). Its pattern lives in the JSFX
-- (saved with the project by @serialize); the panel edits a copy of it in gmem (TKBitSpec,
-- 420000 + slot * 4400) and moves the version, the JSFX copies it in and answers with the same
-- number. The view, the same at mem[i] and gmem[base + 40 + i]: [0] rows, [1] swing, [2] the
-- pattern playing, [3] the pattern asked for; row r's settings at 8 + r * 8 (note, rate,
-- length, mute, solo, level, timing offset), its steps at 160 + r * 64 (velocity, 0 = off),
-- 1184 + r * 64 (skip chance, 0 = always), 2208 + r * 64 (ratchet: extra hits) and 3232 + r * 64
-- (a step's word: condition + 16 * gate + 256 * microtiming. Condition 0 always, 1-9 A:B, 10 first
-- round, 11 not the first, 12 FILL, 13 not FILL; gate 0 = half a step, 1-10 = 10-100 %, 11-13 = 2-4
-- steps; microtiming -48..48 = 96ths of a step: packed into the one word, so the layout, the saves and
-- gmem stay as they were; + 65536 * the step's pitch, -48..48 semitones on the row's note: the
-- melodic steps); row setting + 7: its own swing + 1 (0 = the global one); [5] a pattern to copy to
-- (10 + p) or clear (20 + p), [148..155] two rows each (the odd one times 65536): direction (0
-- forward, 1 backward, 2 back and forth, 3 random) + 8 * humanize (0..100), [139] the chain's length and [140..147] its patterns. Patterns
-- A-D keep their steps at 5000 + p * 4096. gmem[base] version, [+1] answer, [+2] FILL held in the
-- panel, [+3] recording (1 on the grid, 2 with the timing), [+4..6] a pad clicked: note, velocity,
-- counter, [+16 + r] playing.
-- The save starts with a format word (1004; 1003: swing and the rows' levels were no
-- parameters yet, they come over from the view); a save without one is the older layout, moved.
-- Bit Key in a JSFX (TK_Theme_Bit_Key.lua writes the key): kb = where in its gmem (TKBitKey: 0;
-- the mirror in TKBitSpec: 4000000), kt = free memory for the key's tones in a row.
-- kread() each block; kdeg(n, k): note n moved k tones of the key (off the key: from the tone below)
local function KEY_EEL(kb, kt)
  return ([[
function kread() local(i) (
  knt = 0;  i = 0;
  loop(12, gmem[KB + 4 + i] >= 0.5 ? ( KT[knt] = i;  knt += 1; );  i += 1);
  kroot = floor(gmem[KB + 1] + 0.5);
  kon = gmem[KB] > 0 && knt > 0 && knt < 12;
);
function kdeg(n, k) local(rel, oc, pc, i, idx, g, o2) (
  rel = n - kroot;  oc = floor(rel / 12);  pc = rel - oc * 12;
  idx = -1;  i = 0;
  loop(knt, KT[i] <= pc ? idx = i;  i += 1);
  idx < 0 ? ( oc -= 1;  idx = knt - 1; );
  g = oc * knt + idx + k;
  o2 = floor(g / knt);
  max(0, min(127, kroot + o2 * 12 + KT[g - o2 * knt]));
);
]]):gsub("KB", tostring(kb)):gsub("KT", tostring(kt))
end
local STEPSEQ_SRC = [[
desc:TK Bit Step Seq
//tags: MIDI sequencer step drum
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): a step sequencer; the Devices
// panel draws and edits it.
slider1:slot=0<0,400,1>-Slot
]] .. (function()            -- (Euclid per row: real parameters, so modulators can move them)
  local t = {}
  for r = 1, 16 do
    t[#t + 1] = ("slider%d:eh%d=0<0,64,1>Euclid hits %d\nslider%d:er%d=0<0,63,1>Euclid turn %d\n"):format(r * 2, r, r, r * 2 + 1, r, r)
  end
  return table.concat(t)
end)() .. [[
slider34:fill=0<0,1,1{Off,On}>Fill
slider35:swp=0<0,75,0.1>Swing (%)
]] .. (function()            -- (the rows' levels: parameters too)
  local t = {}
  for r = 1, 16 do t[#t + 1] = ("slider%d:lv%d=100<0,100,0.1>Level %d\n"):format(35 + r, r, r) end
  return table.concat(t)
end)() .. [[
slider52:keyf=0<0,1,1{Off,On}>Follow key
options:gmem=TKBitSpec no_meter
in_pin:none
out_pin:none

@init
ext_noinit = 1;
VIEW = 4256;  BANK = 5000;  PS = 4096;  OLD = 40000;
LASTK = 30000;  SC = 30100;  RING = 30200;  RP = 30400;  PQ = 31000;  EV = 34000;
lastslot = -1;  myver = 0;  pub = 1;  clk = 0;  npq = 0;  lastb1 = -1000;
i = 0; loop(16, LASTK[i] = -1000000000;  i += 1);
]] .. KEY_EEL(4000000, 60000) .. [[
i = 0; loop(128, RING[i] = -1000000000;  i += 1);

// the steps a row played lately (their times): a step plays once, also when two blocks overlap a
// hair; no order is assumed, so microtiming and swing may move a step past its neighbour
function played(rr, t) local(j, f) (
  f = 0;  j = 0;
  loop(8, abs(RING[rr * 8 + j] - t) < 0.00001 ? f = 1;  j += 1);
  f;
);
function mark(rr, t) local(q) (
  q = RP[rr];                                    // (no two closing brackets in a row: the Lua string ends there)
  RING[rr * 8 + q] = t;
  RP[rr] = (RP[rr] + 1) % 8;
);
// a new note n at t: a longer note of the same pitch still waiting for its end ends there first
function cut(n, t) local(j) (
  j = 0;
  loop(npq, PQ[j * 4 + 1] == 0x80 && PQ[j * 4 + 2] == n && PQ[j * 4] > t ? PQ[j * 4] = t;  j += 1);
);

// 0..1 from a row's step count: the same every time it is asked, another after a jump (sdz)
function hash(k, rr, z) local(x) ( x = sin(k * 12.9898 + rr * 78.233 + z * 37.719 + sdz * 3.137) * 43758.5453;  x - floor(x); );
function rate_beats(i) (
  i < 0.5 ? 0.125 : i < 1.5 ? 0.25 : i < 2.5 ? 0.5 : i < 3.5 ? 1 : i < 4.5 ? 2
  : i < 5.5 ? ts_num * 4 / max(ts_denom, 1) : i < 6.5 ? 1 / 6 : 1 / 3;
);
function push(t, a, b, c) (
  npq < 500 ? ( PQ[npq * 4] = t;  PQ[npq * 4 + 1] = a;  PQ[npq * 4 + 2] = b;  PQ[npq * 4 + 3] = c;  npq += 1; );
);
function ev(o, a, b, c) (
  ne < 500 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
// pattern p into the view (the view's steps first to the pattern playing)
function play_pattern(p) (
  cur = max(0, min(3, floor(mem[2] + 0.5)));
  memcpy(BANK + cur * PS, 160, PS);
  memcpy(160, BANK + p * PS, PS);
  mem[2] = p;  mem[3] = p;
  pub = 1;
);

// recording: note n (velocity v) heard at beat tt goes on its row's nearest step (md 2: with how early
// or late it was, as microtiming); a note without a row gets a new one. The step is marked as played,
// so it does not sound a second time now
function recnote(n, v, tt, md) local(q, rr, f, p, sl, sw, ph, kk, kb, g, gb2, dd, bd, len, s, w, xw, xo, dn, hm, pp, mi, tb) (
  nr = min(mem[0], 16);
  rr = -1;  q = 0;
  loop(nr, rr < 0 && floor(mem[8 + q * 8] + 0.5) == n ? rr = q;  q += 1);
  rr < 0 && nr < 16 ? (
    rr = nr;  p = 8 + rr * 8;
    mem[p] = n;  mem[p + 1] = 1;  mem[p + 2] = 16;  mem[p + 3] = 0;  mem[p + 4] = 0;  mem[p + 5] = 1;  mem[p + 6] = 0;  mem[p + 7] = 0;
    memset(160 + rr * 64, 0, 64);  memset(1184 + rr * 64, 0, 64);  memset(2208 + rr * 64, 0, 64);  memset(3232 + rr * 64, 0, 64);
    slider(36 + rr) = 100;  sliderchange(2 ^ (35 + rr));
    w = mem[148 + floor(rr / 2)];  xo = floor(w / 65536);
    mem[148 + floor(rr / 2)] = (rr & 1) ? w - xo * 65536 : xo * 65536;
    nr += 1;  mem[0] = nr;
  );
  rr >= 0 ? (
    p = 8 + rr * 8;
    sl = rate_beats(mem[p + 1]);
    len = max(1, min(64, floor(mem[p + 2] + 0.5)));
    sw = mem[p + 7] >= 0.5 ? mem[p + 7] - 1 : swing;
    ph = tt / sl - mem[p + 6];
    kb = floor(ph + 0.5);  bd = 1000;  kk = kb;  gb2 = kb;
    q = -1;
    loop(3,
      g = kb + q + (((kb + q) & 1) ? sw * 0.5 : 0);
      dd = abs(ph - g);
      dd < bd ? ( bd = dd;  kk = kb + q;  gb2 = g; );
      q += 1;
    );
    s = kk - floor(kk / len) * len;
    w = mem[148 + floor(rr / 2)];  xo = floor(w / 65536);
    xw = floor(((rr & 1) ? xo : w - xo * 65536) + 0.5);
    hm = floor(xw / 8);  dn = xw - hm * 8;  hm = min(100, hm) / 100;
    dn == 1 ? ( s = len - 1 - s; )
    : dn == 2 && len > 1 ? ( pp = 2 * len - 2;  s = kk - floor(kk / pp) * pp;  s >= len ? s = pp - s; )
    : dn == 3 ? ( s = min(len - 1, floor(hash(kk, rr, 1) * len)); );
    mi = md > 1.5 ? max(-48, min(48, floor((ph - gb2) * 96 + 0.5))) : 0;
    w = mem[3232 + rr * 64 + s];
    pp = floor((w + 32768) / 65536);                  // (its pitch, condition and gate stay)
    w -= pp * 65536;
    w -= floor(w / 256) * 256;
    mem[160 + rr * 64 + s] = v;
    mem[3232 + rr * 64 + s] = w + 256 * mi + 65536 * pp;
    tb = (kk + mem[p + 6] + mi / 96 + ((kk & 1) ? sw * 0.5 : 0)) * sl;
    hm > 0 ? tb += (hash(kk, rr, 2) - 0.5) * 2 * hm * 0.02 * tempo / 60;
    mark(rr, tb);
    memcpy(BANK + max(0, min(3, floor(mem[2] + 0.5))) * PS, 160, PS);
    pub = 1;
  );
);

@serialize
fmt = 1004;
file_var(0, fmt);
fmt < 1004 ? mig = 1;
fmt >= 1000 ? (
  file_mem(0, 0, VIEW);
  file_mem(0, BANK, 4 * PS);
) : (
  // a save from before the conditions (its first word was the rows): moved into this layout
  mem[0] = fmt;
  file_mem(0, 1, 3231);
  file_mem(0, OLD, 4 * 3072);
  memset(3232, 0, 1024);
  p = 0;
  loop(4,
    memcpy(BANK + p * PS, OLD + p * 3072, 3072);
    memset(BANK + p * PS + 3072, 0, 1024);
    p += 1;
  );
);
pub = 1;

@block
gb = 420000 + slot * 4400;
slot != lastslot ? ( pub = 1;  lastslot = slot; );
// a project from before swing and level were parameters: they take over what it had
mig ? (
  mig = 0;
  swp = max(0, min(75, mem[1] * 100));
  i = 0;  loop(16, slider(36 + i) = i < mem[0] ? max(0, min(100, mem[8 + i * 8 + 5] * 100)) : 100;  i += 1);
  i = 34;  loop(17, sliderchange(2 ^ i);  i += 1);
);
!pub && gmem[gb] != myver ? (
  i = 0; loop(VIEW, mem[i] = gmem[gb + 40 + i];  i += 1);
  myver = gmem[gb];  gmem[gb + 1] = myver;
  // the steps go to the pattern playing; then what the panel asked: copy / clear a pattern,
  // another pattern
  cur = max(0, min(3, floor(mem[2] + 0.5)));
  memcpy(BANK + cur * PS, 160, PS);
  op = floor(mem[5] + 0.5);
  op >= 10 && op < 14 ? ( memcpy(BANK + (op - 10) * PS, 160, PS);  pub = 1; );
  op >= 20 && op < 24 ? (
    memset(BANK + (op - 20) * PS, 0, PS);
    op - 20 == cur ? memset(160, 0, PS);
    pub = 1;
  );
  mem[5] = 0;
  req = max(0, min(3, floor(mem[3] + 0.5)));
  req != cur ? play_pattern(req);
);

ne = 0;
while (midirecv(o, m1, m2, m3)) ( ev(o, m1, m2, m3); );

playing = play_state & 1;
bps = tempo / 60 / srate;
nr = min(mem[0], 16);
b0 = beat_position;  b1 = b0 + samplesblock * bps;
abs(b0 - lastb1) > 0.02 ? (                     // (a jump: loop, seek)
  i = 0; loop(16, LASTK[i] = -1000000000;  i += 1);
  i = 0; loop(128, RING[i] = -1000000000;  i += 1);
  sdz = floor(rand(1000));
);
lastb1 = b1;
swing = swp / 100;

// the chain: pattern after pattern, a round of the longest row each
cl = max(0, min(8, floor(mem[139] + 0.5)));
playing && cl > 0 && bps > 0 ? (
  L = 0;  r = 0;
  loop(nr, L = max(L, max(1, floor(mem[8 + r * 8 + 2] + 0.5)) * rate_beats(mem[8 + r * 8 + 1]));  r += 1);
  L > 0 ? (
    cyc = floor((b1 - 0.000001) / L);
    want = max(0, min(3, floor(mem[140 + (cyc - floor(cyc / cl) * cl)] + 0.5)));
    want != floor(mem[2] + 0.5) ? play_pattern(want);
  );
);

// recording (the panel's REC): the notes played, and the pads clicked in the panel
rec = gmem[gb + 3];
rec >= 0.5 && playing && bps > 0 ? (
  i = 0;
  nin = ne;
  loop(nin,
    (EV[i * 4 + 1] & 0xF0) == 0x90 && EV[i * 4 + 3] > 0 ? recnote(EV[i * 4 + 2], EV[i * 4 + 3], b0 + EV[i * 4] * bps, rec);
    i += 1;
  );
  gmem[gb + 6] != lpad ? recnote(floor(gmem[gb + 4] + 0.5), max(1, min(127, gmem[gb + 5])), b0, rec);
);
lpad = gmem[gb + 6];

pub ? (
  i = 0; loop(VIEW, gmem[gb + 40 + i] = mem[i];  i += 1);
  gmem[gb] = gmem[gb] + 1;
  myver = gmem[gb];  gmem[gb + 1] = myver;
  pub = 0;
);

anysolo = 0;  r = 0;
loop(nr, mem[8 + r * 8 + 4] >= 0.5 ? anysolo = 1;  r += 1);
kread();
kf = keyf >= 0.5 && kon;
fillon = fill >= 0.5 || gmem[gb + 2] >= 0.5;
playing && bps > 0 ? (
  r = 0;
  loop(nr,
    pb = 8 + r * 8;
    note = mem[pb];  len = max(1, min(64, floor(mem[pb + 2] + 0.5)));
    on = mem[pb + 3] < 0.5 && (anysolo == 0 || mem[pb + 4] >= 0.5);
    sl = rate_beats(mem[pb + 1]);
    swr = mem[pb + 7] >= 0.5 ? mem[pb + 7] - 1 : swing;   // (the row's own swing, else the global one)
    kk = floor(b0 / sl) - 2;  kend = ceil(b1 / sl) + 1;
    xw = mem[148 + floor(r / 2)];
    xo = floor(xw / 65536);
    xw = floor(((r & 1) ? xo : xw - xo * 65536) + 0.5);
    hum = floor(xw / 8);  dirn = xw - hum * 8;  hum = min(100, hum) / 100;
    while (kk <= kend) (
      cyc = floor(kk / len);
      s = kk - cyc * len;
      // the direction: backward, back and forth (the ends once), random
      dirn == 1 ? ( s = len - 1 - s; )
      : dirn == 2 && len > 1 ? ( pp = 2 * len - 2;  s = kk - floor(kk / pp) * pp;  s >= len ? s = pp - s; )
      : dirn == 3 ? ( s = min(len - 1, floor(hash(kk, r, 1) * len)); );
      // the step's word: condition, gate, microtiming
      cwd = mem[3232 + r * 64 + s];
      pit = floor((cwd + 32768) / 65536);              // (the step's pitch: the rest of the word as before)
      cwd -= pit * 65536;
      mi = floor(cwd / 256);
      crm = cwd - mi * 256;
      gi = floor(crm / 16);
      c = floor(crm - gi * 16 + 0.5);
      odd = kk - 2 * floor(kk / 2);
      tb = (kk + mem[pb + 6] + mi / 96 + (odd ? swr * 0.5 : 0)) * sl;
      hum > 0 ? tb += (hash(kk, r, 2) - 0.5) * 2 * hum * 0.02 * tempo / 60;   // (humanize: up to 20 ms either way)
      tb >= b0 && tb < b1 && !played(r, tb) ? (
        LASTK[r] < -100000000 ? ( SC[r] = cyc; );   // (the first round since play / a jump)
        LASTK[r] = tb;
        mark(r, tb);
        gmem[gb + 16 + r] = s;
        v = mem[160 + r * 64 + s];
        // Euclid (its parameters, so modulated live): the row plays its hits, at the velocity of the
        // step drawn there (else 100)
        eh = min(len, floor(slider(2 + r * 2) + 0.5));
        eh > 0 ? (
          ii = s + floor(slider(3 + r * 2) + 0.5);
          ii -= floor(ii / len) * len;
          q = ii * eh;
          q -= floor(q / len) * len;
          v = q < eh ? ( v > 0 ? v : 100 ) : 0;
        );
        // the condition: always, A:B (the A-th of every B rounds), first round, not the first, FILL
        // (while FILL is held), not FILL
        ok = 1;
        c >= 1 && c <= 9 ? (
          cA = c == 1 ? 1 : c == 2 ? 2 : c == 3 ? 1 : c == 4 ? 2 : c == 5 ? 3 : c == 6 ? 1 : c == 7 ? 2 : c == 8 ? 3 : 4;
          cB = c <= 2 ? 2 : c <= 5 ? 3 : 4;
          ok = (cyc - floor(cyc / cB) * cB) == cA - 1;
        ) : c == 10 ? ( ok = (cyc - SC[r]) == 0; )
          : c == 11 ? ( ok = (cyc - SC[r]) > 0; )
          : c == 12 ? ( ok = fillon; )
          : c == 13 ? ( ok = !fillon; );
        v > 0 && on && ok && rand() >= mem[1184 + r * 64 + s] ? (
          hits = 1 + max(0, min(3, floor(mem[2208 + r * 64 + s] + 0.5)));
          vel = max(1, min(127, floor(v * slider(36 + r) * 0.01 * (1 + (hash(kk, r, 3) - 0.5) * 2 * hum * 0.3) + 0.5)));
          t0 = clk + (tb - b0) / bps;
          hl = sl / hits / bps;
          // the gate: half a step (0), 10-100 % (1-10), 2-4 steps (11-13); a ratchet's hits stay apart
          gl = gi < 0.5 ? 0.5 : gi < 10.5 ? gi / 10 : gi - 9;
          nl = hits > 1 ? hl * min(gl, 0.95) : hl * gl;
          j = 0;
          loop(hits,
            pn = kf && pit != 0 ? kdeg(note, pit) : max(0, min(127, note + pit));   // (Follow key: pitch in tones of the key)
            cut(pn, t0 + j * hl);
            push(t0 + j * hl, 0x90, pn, vel);
            push(t0 + j * hl + max(1, nl), 0x80, pn, 0);
            j += 1;
          );
        );
      );
      kk += 1;
    );
    r += 1;
  );
) : (
  i = 0; loop(16, gmem[gb + 16 + i] = -1;  LASTK[i] = -1000000000;  i += 1);
  i = 0; loop(128, RING[i] = -1000000000;  i += 1);
  i = 0; loop(npq, PQ[i * 4 + 1] == 0x80 ? ev(0, 0x80, PQ[i * 4 + 2], 0);  i += 1);
  npq = 0;
);
r = nr;  loop(16 - nr, gmem[gb + 16 + r] = -1;  r += 1);

// the queued notes that fall in this block, out; the rest stays
i = 0;  k = 0;
loop(npq,
  PQ[i * 4] < clk + samplesblock ? (
    ev(max(0, floor(PQ[i * 4] - clk)), PQ[i * 4 + 1], PQ[i * 4 + 2], PQ[i * 4 + 3]);
  ) : (
    PQ[k * 4] = PQ[i * 4];  PQ[k * 4 + 1] = PQ[i * 4 + 1];  PQ[k * 4 + 2] = PQ[i * 4 + 2];  PQ[k * 4 + 3] = PQ[i * 4 + 3];
    k += 1;
  );
  i += 1;
);
npq = k;
clk += samplesblock;

// in time order (the notes in, the steps' notes out)
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] > EV[j * 4]) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]

-- Mid-Side / Left-Right Split: the start of each layer, its part of the signal on both channels
-- (the layer mixer at the end puts it back: the two layers summed give the input again)
local SPLIT_SRC = [[
desc:TK Bit Split
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the start of a split's layer.
// Mid = (L+R)/2, Side = (L-R)/2, Left, Right (on both channels), or a Multiband band:
// 4th-order Linkwitz-Riley crossovers, the low band of 3 through the upper crossover's allpass,
// so the bands add up flat again.
slider1:mode=1<1,9,1{Mid,Side,Left,Right,Low of 2,High of 2,Low of 3,Mid of 3,High of 3}>Part
slider2:f1=1000<20,20000,1>Freq 1
slider3:f2=5000<20,20000,1>Freq 2
slider4:sslot=0<0,2000,1>-Spec Slot
slider5:lslot=0<0,2000,1>-Link Slot
slider6:lead=0<0,1,1>-Lead
options:no_meter gmem=TKBitSpec

@init
]] .. SPEC.init .. [[
function bq_set(hp, f) instance(b0, b1, b2, a1, a2) local(w, cw, al, a0) (
  w = 2 * $pi * min(max(f, 10), srate * 0.45) / srate;
  cw = cos(w);
  al = sin(w) / (2 * 0.7071067811865476);
  a0 = 1 + al;
  hp ? ( b0 = (1 + cw) / 2 / a0; b1 = -(1 + cw) / a0; ) : ( b0 = (1 - cw) / 2 / a0; b1 = (1 - cw) / a0; );
  b2 = b0;
  a1 = -2 * cw / a0;
  a2 = (1 - al) / a0;
);
function bq(x) instance(b0, b1, b2, a1, a2, z1, z2) local(y) (
  y = b0 * x + z1;
  z1 = b1 * x - a1 * y + z2;
  z2 = b2 * x - a2 * y;
  y;
);


function upd() (
  l1aL.bq_set(0, f1); l1bL.bq_set(0, f1); l1aR.bq_set(0, f1); l1bR.bq_set(0, f1);
  h1aL.bq_set(1, f1); h1bL.bq_set(1, f1); h1aR.bq_set(1, f1); h1bR.bq_set(1, f1);
  l2aL.bq_set(0, f2); l2bL.bq_set(0, f2); l2aR.bq_set(0, f2); l2bR.bq_set(0, f2);
  h2aL.bq_set(1, f2); h2bL.bq_set(1, f2); h2aR.bq_set(1, f2); h2bR.bq_set(1, f2);
);

@slider
upd();

@block
// a multiband's crossovers: the first band's split leads (its are the ones modulated and
// automated), the other bands follow it through gmem
lslot >= 0.5 ? (
  lb = 960000 + floor(lslot + 0.5) * 2;
  lead >= 0.5 ? ( gmem[lb] = f1;  gmem[lb + 1] = f2; ) : (
    n1 = gmem[lb];  n2 = gmem[lb + 1];
    n1 >= 20 && (n1 != f1 || n2 != f2) ? ( f1 = n1;  f2 = n2;  upd(); );
  );
);
]] .. SPEC.block .. [[
@sample
l = spl0; r = spl1;
spec_in = (l + r) * 0.5;
]] .. SPEC.sample .. [[
mode < 1.5 ? ( spl0 = spl1 = (l + r) * 0.5; ) :
mode < 2.5 ? ( spl0 = spl1 = (l - r) * 0.5; ) :
mode < 3.5 ? ( spl0 = spl1 = l; ) :
mode < 4.5 ? ( spl0 = spl1 = r; ) :
mode < 5.5 ? (
  spl0 = l1bL.bq(l1aL.bq(l)); spl1 = l1bR.bq(l1aR.bq(r));
) : mode < 6.5 ? (
  spl0 = h1bL.bq(h1aL.bq(l)); spl1 = h1bR.bq(h1aR.bq(r));
) : mode < 7.5 ? (
  al = l1bL.bq(l1aL.bq(l)); ar = l1bR.bq(l1aR.bq(r));
  spl0 = l2bL.bq(l2aL.bq(al)) + h2bL.bq(h2aL.bq(al));
  spl1 = l2bR.bq(l2aR.bq(ar)) + h2bR.bq(h2aR.bq(ar));
) : mode < 8.5 ? (
  al = h1bL.bq(h1aL.bq(l)); ar = h1bR.bq(h1aR.bq(r));
  spl0 = l2bL.bq(l2aL.bq(al)); spl1 = l2bR.bq(l2aR.bq(ar));
) : (
  al = h1bL.bq(h1aL.bq(l)); ar = h1bR.bq(h1aR.bq(r));
  spl0 = h2bL.bq(h2aL.bq(al)); spl1 = h2bR.bq(h2aR.bq(ar));
);
]]

-- Drum Machine: the start of a pad's chain
local PAD_SRC = [[
desc:TK Bit Pad
//tags: utility
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): the start of a Drum Machine pad's
// chain. Lets only its own note through (and all that is not a note), silences the audio coming
// in (a Drum Machine takes notes and gives audio), plays a short note when the panel asks
// (Preview), and when it starts a note it writes the time for the pad mixers of its choke group.
// gmem per Drum Machine (slot): [0] counter, [1 + note] its last note-on, [129 + note] its choke
// group, [260 + group] the group's last note-on, [270 + group] which note that was.
slider1:note=36<0,127,1>Note
slider2:slot=0<0,65535,1>-Slot
slider3:choke=0<0,8,1{Off,1,2,3,4,5,6,7,8}>Choke group
slider4:hit=0<0,1,0.01>-Hit
slider5:prev=0<0,127,1>-Preview
slider6:hits=0<0,1000000,1>-Hits
slider7:colour=0<0,16,1>-Colour
options:no_meter gmem=TKBitSelect

@init
poff = -1;
choked = 0;
function start() (
  slot >= 0.5 ? (
    gmem[b] += 1;
    gmem[b + 1 + nt] = gmem[b];
    choke >= 0.5 ? ( gmem[b + 260 + choke] = gmem[b]; gmem[b + 270 + choke] = nt; );
  );
  choked = 0;
  hit = 1;
  hits = hits >= 999999 ? 1 : hits + 1;     // (counted: the panel's "Select the pad you play" never misses one)
  sliderchange(32);
);

@block
b = 200000 + slot * 300;
nt = floor(note + 0.5);
cg = floor(choke + 0.5);
slot >= 0.5 ? gmem[b + 129 + nt] = cg;
prev >= 0.5 ? (
  midisend(0, 0x90, nt, min(127, floor(prev + 0.5)));
  start();
  prev = 0;
  sliderchange(16);
  poff = srate * 0.3;
);
poff >= 0 ? ( poff -= samplesblock; poff < 0 ? midisend(0, 0x80, nt, 0); );
while (midirecv(ofs, m1, m2, m3)) (
  st = m1 & 0xF0;
  st == 0x80 || st == 0x90 || st == 0xA0 ? (
    m2 == nt ? (
      st == 0x90 && m3 > 0 ? start();
      midisend(ofs, m1, m2, m3);
    );
  ) : midisend(ofs, m1, m2, m3);
);
// choked by another pad of the group: a note-off too (for sounds that hold)
slot >= 0.5 && cg >= 1 && !choked && gmem[b + 270 + cg] != nt && gmem[b + 260 + cg] > gmem[b + 1 + nt] ? (
  choked = 1;
  midisend(0, 0x80, nt, 0);
);
hit > 0.02 ? ( hit *= 0.8; sliderchange(8); ) : hit > 0 ? ( hit = 0; sliderchange(8); );

@sample
spl0 = 0;
spl1 = 0;
]]

-- Bit EQ (Bitwig's EQ+): an 8-band EQ with its own spectrum. The JSFX text is built here (the
-- bands' sliders in a loop). Sliders: 1 Gain, 2 Shift, 3 Range, 4 Spec Slot, then per band b
-- (1..8) six: On, Type, Freq, Gain, Q, Slope (parameter 4 + (b - 1) * 6 + k).
local EQ_SRC
do
  local t = { [[
desc:TK Bit EQ
//tags: equalizer
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): an 8-band EQ in the style of Bitwig's
// EQ+, drawn by TK Bit Devices. RBJ biquads; cuts steeper than 12 dB/oct are Butterworth cascades
// (the band's Q on the last stage). Frequency, gain and Q glide and a band fades in and out, so
// nothing clicks while you drag. The spectrum (an FFT of 2048 points, half overlapping) is only
// measured while the panel shows it: the panel moves gmem[slot * 200] every frame.
slider1:ogain=0<-24,24,0.1>Gain (dB)
slider2:shift=0<-24,24,0.01>Shift (st)
slider3:range=0<0,2,1{+-10 dB,+-20 dB,+-30 dB}>Range
slider4:sslot=0<0,2000,1>-Spec Slot
]] }
  local TY = { 3, 1, 0, 0, 0, 0, 2, 4 }
  local FR = { 30, 100, 300, 1000, 3000, 6000, 10000, 18000 }
  for b = 1, 8 do
    local n = 4 + (b - 1) * 6
    t[#t + 1] = ("slider%d:on%d=0<0,1,1{Off,On}>B%d On\n"):format(n + 1, b, b)
    t[#t + 1] = ("slider%d:ty%d=%d<0,6,1{Bell,Low shelf,High shelf,Low cut,High cut,Notch,Band pass}>B%d Type\n")
      :format(n + 2, b, TY[b], b)
    t[#t + 1] = ("slider%d:fr%d=%d<20,20000,1:log=632.456>B%d Freq\n"):format(n + 3, b, FR[b], b)
    t[#t + 1] = ("slider%d:ga%d=0<-30,30,0.1>B%d Gain\n"):format(n + 4, b, b)
    t[#t + 1] = ("slider%d:q%d=0.71<0.1,18,0.01:log=1.3416>B%d Q\n"):format(n + 5, b, b)
    t[#t + 1] = ("slider%d:sl%d=1<0,3,1{12 dB/oct,24 dB/oct,36 dB/oct,48 dB/oct}>B%d Slope\n"):format(n + 6, b, b)
  end
  t[#t + 1] = [[
options:no_meter gmem=TKBitSpec

@init
CO = 1000;  // per stage (band * 4 + k): b0 b1 b2 a1 a2
ZL = 2000;  ZR = 2200;  // per stage: two states per channel
SM = 2400;  // per band: smoothed log frequency, gain, log Q
NS = 2500;  PT = 2520;  PL = 2540;  MX = 2560;
]] .. SPEC.init .. [[
memset(ZL, 0, 64);  memset(ZR, 0, 64);  memset(MX, 0, 8);  memset(PT, -1, 8);
cnt = 0;  first = 1;
og = 10 ^ (ogain / 20);  ogt = og;

function coef(s, t, f, g, q) local(w, cw, sw, al, A, sa, b0, b1, b2, a0, a1, a2, c) (
  w = 2 * $pi * f / srate;  cw = cos(w);  sw = sin(w);  al = sw / (2 * q);  A = 10 ^ (g / 40);
  t == 0 ? (
    b0 = 1 + al * A;  b1 = -2 * cw;  b2 = 1 - al * A;  a0 = 1 + al / A;  a1 = -2 * cw;  a2 = 1 - al / A;
  ) : t == 1 ? (
    sa = 2 * sqrt(A) * al;
    b0 = A * ((A + 1) - (A - 1) * cw + sa);  b1 = 2 * A * ((A - 1) - (A + 1) * cw);  b2 = A * ((A + 1) - (A - 1) * cw - sa);
    a0 = (A + 1) + (A - 1) * cw + sa;  a1 = -2 * ((A - 1) + (A + 1) * cw);  a2 = (A + 1) + (A - 1) * cw - sa;
  ) : t == 2 ? (
    sa = 2 * sqrt(A) * al;
    b0 = A * ((A + 1) + (A - 1) * cw + sa);  b1 = -2 * A * ((A - 1) + (A + 1) * cw);  b2 = A * ((A + 1) + (A - 1) * cw - sa);
    a0 = (A + 1) - (A - 1) * cw + sa;  a1 = 2 * ((A - 1) - (A + 1) * cw);  a2 = (A + 1) - (A - 1) * cw - sa;
  ) : t == 3 ? (
    b0 = (1 + cw) / 2;  b1 = -(1 + cw);  b2 = b0;  a0 = 1 + al;  a1 = -2 * cw;  a2 = 1 - al;
  ) : t == 4 ? (
    b0 = (1 - cw) / 2;  b1 = 1 - cw;  b2 = b0;  a0 = 1 + al;  a1 = -2 * cw;  a2 = 1 - al;
  ) : t == 5 ? (
    b0 = 1;  b1 = -2 * cw;  b2 = 1;  a0 = 1 + al;  a1 = -2 * cw;  a2 = 1 - al;
  ) : (
    b0 = al;  b1 = 0;  b2 = -al;  a0 = 1 + al;  a1 = -2 * cw;  a2 = 1 - al;
  );
  c = CO + s * 5;
  c[0] = b0 / a0;  c[1] = b1 / a0;  c[2] = b2 / a0;  c[3] = a1 / a0;  c[4] = a2 / a0;
);

// band b's stages from its smoothed values
function bandcoef(b) local(t, n, k, qq, f, g, q) (
  t = floor(slider(6 + b * 6) + 0.5);
  f = exp(SM[b * 3]);  g = SM[b * 3 + 1];  q = exp(SM[b * 3 + 2]);
  t == 3 || t == 4 ? (
    n = floor(slider(10 + b * 6) + 0.5) + 1;
    k = 1;
    loop(n,
      qq = n == 1 ? q : 1 / (2 * cos((2 * k - 1) * $pi / (4 * n)));
      (n > 1 && k == n) ? (qq *= q / 0.7071);
      coef(b * 4 + k - 1, t, f, 0, qq);
      k += 1;
    );
  ) : (
    n = 1;
    coef(b * 4, t, f, g, q);
  );
  NS[b] = n;
);

// every 16 samples: each band's values glide to their sliders; new coefficients when they moved
function smooth(b, init) local(f, tf, tg, tq, ch, t, sl) (
  f = slider(7 + b * 6) * 2 ^ (shift / 12);
  f = min(max(f, 10), srate * 0.49);
  tf = log(f);  tg = slider(8 + b * 6);  tq = log(max(0.1, slider(9 + b * 6)));
  init ? (
    SM[b * 3] = tf;  SM[b * 3 + 1] = tg;  SM[b * 3 + 2] = tq;  ch = 1;
  ) : (
    ch = abs(tf - SM[b * 3]) > 0.0002 || abs(tg - SM[b * 3 + 1]) > 0.001 || abs(tq - SM[b * 3 + 2]) > 0.0002;
    SM[b * 3] += (tf - SM[b * 3]) * 0.15;
    SM[b * 3 + 1] += (tg - SM[b * 3 + 1]) * 0.15;
    SM[b * 3 + 2] += (tq - SM[b * 3 + 2]) * 0.15;
  );
  t = floor(slider(6 + b * 6) + 0.5);
  sl = floor(slider(10 + b * 6) + 0.5);
  (t != PT[b] || sl != PL[b]) ? (
    PT[b] = t;  PL[b] = sl;
    memset(ZL + b * 8, 0, 8);  memset(ZR + b * 8, 0, 8);
    ch = 1;
  );
  ch ? bandcoef(b);
  MX[b] += ((slider(5 + b * 6) >= 0.5) - MX[b]) * 0.15;
  MX[b] < 0.0005 && slider(5 + b * 6) < 0.5 ? (
    MX[b] = 0;
    memset(ZL + b * 8, 0, 8);  memset(ZR + b * 8, 0, 8);
  );
);

function biq(s, x, z) local(c, y) (
  c = CO + s * 5;
  y = c[0] * x + z[s * 2];
  z[s * 2] = c[1] * x - c[3] * y + z[s * 2 + 1];
  z[s * 2 + 1] = c[2] * x - c[4] * y;
  y;
);

@slider
ogt = 10 ^ (ogain / 20);

@block
]] .. SPEC.block .. [[

@sample
cnt <= 0 ? (
  cnt = 16;
  b = 0;
  loop(8, smooth(b, first);  b += 1);
  first = 0;
);
cnt -= 1;
xl = spl0;  xr = spl1;
b = 0;
loop(8,
  MX[b] > 0 ? (
    yl = xl;  yr = xr;  k = 0;
    loop(NS[b], yl = biq(b * 4 + k, yl, ZL);  yr = biq(b * 4 + k, yr, ZR);  k += 1);
    xl += (yl - xl) * MX[b];
    xr += (yr - xr) * MX[b];
  );
  b += 1;
);
og += (ogt - og) * 0.002;
spl0 = xl * og;
spl1 = xr * og;
spec_in = (spl0 + spl1) * 0.5;
]] .. SPEC.sample
  EQ_SRC = table.concat(t)
end

-- Bit Note Echo (Bitwig's Note Echo): every note played comes back after Time, Echoes times (or
-- on and on); velocity and pitch change per echo, the time stretches and wanders, the length
-- grows or shrinks; a note outside Min..Max ends its echoes. Polyphony caps the notes echoing
-- (the oldest stops), Mono keeps only the newest, Kill stops them all.
local ECHO_SRC = [[
desc:TK Bit Note Echo
//tags: MIDI echo delay
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Note Echo; the Devices
// panel draws it.
slider1:tnum=3<1,32,1>Time
slider2:tden=2<0,3,1{1/4,1/8,1/16,1/32}>Time grid
slider3:vel=100<0,100,0.1>Velocity (%)
slider4:echoes=3<1,32,1>Echoes
slider5:inf=0<0,1,1{Off,On}>Endless
slider6:dshift=0<-50,50,0.01>Delay stretch (%)
slider7:drand=0<0,50,0.01>Delay random (%)
slider8:glen=0<-50,50,0.01>Length (%)
slider9:vstep=-15<-64,64,1>Velocity step
slider10:pstep=0<-24,24,1>Pitch step
slider11:nmin=0<0,127,1>Min note
slider12:nmax=127<0,127,1>Max note
slider13:poly=128<1,128,1>Polyphony
slider14:mono=0<0,1,1{Off,On}>Mono
slider15:kill=0<0,1,1>-Kill
slider16:act=0<0,128,1>-Active
slider17:nsent=0<0,1000000,1>-Notes sent
slider18:vsent=0<0,127,1>-Velocity sent
slider19:sound=0<0,1,1>-Sounding
slider20:fbm=0<0,1,1{Multiply,Add}>Echo changes
options:no_meter
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// chains (one per note played, 12 words): [0] echoing, [1] channel, [2] note, [3] velocity,
// [4] start, [5] its length (once it ended), [6] echoes made, [7] the next one's time, [8] age,
// [10] the note still held
CN = 1000;  OQ = 4000;  EV = 8000;  WT = 12000;
nq = 0;  nw = 0;  clk = 0;  age = 0;  vht = 0;  vblk = 0;

function ev(o, a, b, c) (
  ne < 600 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
// (before release(), which uses them: EEL knows a function only after it is defined)
// echo k's length from the note's length L, its gap after the delay time T, its velocity from the
// note's v: multiplied per echo (x) or added up (+)
function lenf(L, k) ( fbm >= 0.5 ? L * max(0.05, 1 + glen / 100 * k) : L * pow(1 + glen / 100, k) );
function gapf(T, k) ( fbm >= 0.5 ? T * max(0.05, 1 + dshift / 100 * k) : T * pow(1 + dshift / 100, k) );
function velf(v, k) ( fbm >= 0.5 ? v * vel / 100 + (k - 1) * vstep : v * vel / 100 * pow(max(0, (127 + vstep) / 127), k - 1) );
// a note-off to send at t
function qoff(t, st, n) (
  nq < 1000 ? ( OQ[nq * 3] = t;  OQ[nq * 3 + 1] = st;  OQ[nq * 3 + 2] = n;  nq += 1; );
);
// a new note at t: an older one of the same pitch still waiting for its end ends there
function cutq(st, n, t) local(j) (
  j = 0;
  loop(nq, OQ[j * 3 + 1] == st && OQ[j * 3 + 2] == n && OQ[j * 3] > t ? OQ[j * 3] = t;  j += 1);
);
// chain c's note ended at t: the echoes that started while it was held get their end now
function release(c, t) local(j, k, lk, q) (
  CN[c * 12 + 5] = max(16, t - CN[c * 12 + 4]);
  CN[c * 12 + 10] = 0;
  j = 0;  k = 0;
  loop(nw,
    WT[j * 4] == c ? (
      lk = lenf(CN[c * 12 + 5], WT[j * 4 + 3]);
      q = WT[j * 4 + 1] + max(16, lk);
      qoff(max(t, q), 0x80 + CN[c * 12 + 1], WT[j * 4 + 2]);
    ) : (
      WT[k * 4] = WT[j * 4];  WT[k * 4 + 1] = WT[j * 4 + 1];  WT[k * 4 + 2] = WT[j * 4 + 2];  WT[k * 4 + 3] = WT[j * 4 + 3];
      k += 1;
    );
    j += 1;
  );
  nw = k;
);
function ison(x) ( (EV[x * 4 + 1] & 0xF0) == 0x90 && EV[x * 4 + 3] > 0 );

@block
ne = 0;
spb = srate * 60 / max(tempo, 1);
T = max(1, floor(tnum + 0.5)) / (2 ^ floor(tden + 0.5)) * spb;
P = max(1, min(128, floor(poly + 0.5)));
kill >= 0.5 ? (                                  // Kill Now: every echo stops, every note ends
  c = 0;  loop(128, CN[c * 12] = 0;  c += 1);
  j = 0;
  loop(nw,
    c = WT[j * 4];
    qoff(clk, 0x80 + CN[c * 12 + 1], WT[j * 4 + 2]);
    j += 1;
  );
  nw = 0;
  j = 0;  loop(nq, OQ[j * 3] = clk;  j += 1);
  kill = 0;
  sliderchange(16384);
);
while (midirecv(o, m1, m2, m3)) (
  ev(o, m1, m2, m3);                             // (what is played passes on)
  st = m1 & 0xF0;
  st == 0x90 && m3 > 0 ? ( nsent = nsent >= 999999 ? 1 : nsent + 1;  vblk = max(vblk, m3); );
  st == 0x90 && m3 > 0 ? (
    mono >= 0.5 ? ( c = 0;  loop(128, CN[c * 12] = 0;  c += 1); );
    // a free chain; when Polyphony is reached the oldest stops echoing
    nact = 0;  fc = -1;  oc = -1;  oa = 1000000000000;
    c = 0;
    loop(128,
      CN[c * 12] >= 0.5 ? (
        nact += 1;
        CN[c * 12 + 8] < oa ? ( oa = CN[c * 12 + 8];  oc = c; );
      ) : CN[c * 12 + 10] < 0.5 && fc < 0 ? ( fc = c; );
      c += 1;
    );
    nact >= P && oc >= 0 ? ( CN[oc * 12] = 0; );
    fc >= 0 ? (
      c = fc;
      CN[c * 12] = 1;  CN[c * 12 + 1] = m1 & 15;  CN[c * 12 + 2] = m2;  CN[c * 12 + 3] = m3;
      CN[c * 12 + 4] = clk + o;  CN[c * 12 + 5] = -1;  CN[c * 12 + 6] = 0;
      CN[c * 12 + 7] = clk + o + T;  CN[c * 12 + 8] = age;  CN[c * 12 + 10] = 1;
      age += 1;
    );
  ) : st == 0x80 || (st == 0x90 && m3 == 0) ? (
    c = 0;  done = 0;
    loop(128,
      !done && CN[c * 12 + 10] >= 0.5 && CN[c * 12 + 2] == m2 && CN[c * 12 + 1] == (m1 & 15) ? (
        release(c, clk + o);
        done = 1;
      );
      c += 1;
    );
  );
);
// the echoes that fall in this block
held_ = 0;  c = 0;  loop(128, CN[c * 12 + 10] >= 0.5 ? held_ = 1;  c += 1);
nact = 0;
c = 0;
loop(128,
  CN[c * 12] >= 0.5 ? (
    while (CN[c * 12] >= 0.5 && CN[c * 12 + 7] < clk + samplesblock) (
      k = CN[c * 12 + 6] + 1;
      CN[c * 12 + 6] = k;
      tn = CN[c * 12 + 7];
      pn = CN[c * 12 + 2] + k * floor(pstep + 0.5);
      vv = velf(CN[c * 12 + 3], k);
      pn < nmin || pn > nmax || pn < 0 || pn > 127 || vv < 1 ? ( CN[c * 12] = 0; ) : (
        ch = CN[c * 12 + 1];
        cutq(0x80 + ch, pn, tn);
        ev(max(0, floor(tn - clk)), 0x90 + ch, pn, min(127, floor(vv + 0.5)));
        nsent = nsent >= 999999 ? 1 : nsent + 1;  vblk = max(vblk, min(127, floor(vv + 0.5)));
        CN[c * 12 + 10] < 0.5 ? (
          qoff(tn + max(16, lenf(CN[c * 12 + 5], k)), 0x80 + ch, pn);
        ) : nw < 1024 ? (
          WT[nw * 4] = c;  WT[nw * 4 + 1] = tn;  WT[nw * 4 + 2] = pn;  WT[nw * 4 + 3] = k;
          nw += 1;
        );
        (inf < 0.5 && k >= echoes) || k >= 64 ? ( CN[c * 12] = 0; );
        gap = gapf(T, k) + T * drand / 100 * (2 * rand() - 1);
        CN[c * 12 + 7] = tn + max(16, gap);
      );
    );
    CN[c * 12] >= 0.5 ? nact += 1;
  );
  c += 1;
);
// the note-offs due in this block
j = 0;  k = 0;
loop(nq,
  OQ[j * 3] < clk + samplesblock ? (
    ev(max(0, floor(OQ[j * 3] - clk)), OQ[j * 3 + 1], OQ[j * 3 + 2], 0);
  ) : (
    OQ[k * 3] = OQ[j * 3];  OQ[k * 3 + 1] = OQ[j * 3 + 1];  OQ[k * 3 + 2] = OQ[j * 3 + 2];
    k += 1;
  );
  j += 1;
);
nq = k;
clk += samplesblock;
nact != act ? ( act = nact;  sliderchange(32768); );
vht += samplesblock / srate;                          // (the velocity held 50 ms, for the panel)
vht > 0.05 ? ( vht = 0;  vsent = vblk; ) : vsent = max(vsent, vblk);
vblk = 0;
sound = nq > 0 || nact > 0 || held_ > 0;
sliderchange(458752);
// in time order, a note's end before a new start at the same moment
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] * 2 + ison(j - 1) > EV[j * 4] * 2 + ison(j)) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]

-- Bit Multi-note and Bit Strum (Bitwig's): their JSFX, in one table (the main chunk is near Lua's
-- limit of locals)
local NFX_SRC = {}
-- Multi-note: every note played becomes up to eight, one per unit (on, pitch, velocity, chance).
-- With Live the notes held follow a change of a unit's on or pitch; Learn takes the next chord
NFX_SRC.multi = [[
desc:TK Bit Multi-note
//tags: MIDI chord harmonizer
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Multi-note; the Devices
// panel draws it. Every note played becomes up to eight notes, one per unit.
]] .. (function()
  local t, dp = {}, { 0, 4, 7, 12, -12, 3, 10, 14 }
  for u = 1, 8 do t[#t + 1] = ("slider%d:en%d=%d<0,1,1{Off,On}>Unit %d on\n"):format(u, u, u == 1 and 1 or 0, u) end
  for u = 1, 8 do t[#t + 1] = ("slider%d:pt%d=%d<-48,48,1>Unit %d pitch\n"):format(8 + u, u, dp[u], u) end
  for u = 1, 8 do t[#t + 1] = ("slider%d:vo%d=0<-127,127,1>Unit %d velocity\n"):format(16 + u, u, u) end
  for u = 1, 8 do t[#t + 1] = ("slider%d:cn%d=100<0,100,0.1>Unit %d chance (%%)\n"):format(24 + u, u, u) end
  return table.concat(t)
end)() .. [[
slider33:vspr=0<0,100,0.1>Velocity spread (%)
slider34:live=1<0,1,1{Off,On}>Live note updating
slider35:keyf=0<0,1,1{Off,On}>Follow key
slider36:learn=0<0,1,1>-Learn chord
slider37:held=0<0,128,1>-Held
slider38:lastn=-1<-1,127,1>-Last note
slider39:nsent=0<0,1000000,1>-Notes sent
options:no_meter gmem=TKBitKey
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// per note held (key = channel * 128 + pitch, 8 words): OUT the pitch each unit sounds (-1: none),
// RL its chance came up, OV its velocity. CNT: how many notes hold an output pitch (its note-off
// only when none does). HL: the keys held. LH / LN: the chord being learned
OUT = 1000;  RL = 18000;  OV = 35000;  CNT = 52000;  HL = 55000;  LH = 56000;  LN = 59000;  DS = 59100;  EV = 60000;
nhl = 0;  nln = 0;  lheld = 0;  plearn = 0;
i = 0;  loop(16384, OUT[i] = -1;  i += 1);
]] .. KEY_EEL(0, 90000) .. [[

function ev(o, a, b, c) (
  ne < 600 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
function ison(x) ( (EV[x * 4 + 1] & 0xF0) == 0x90 && EV[x * 4 + 3] > 0 );
function non(c, p, v, t) (
  CNT[c * 128 + p] += 1;
  ev(t, 0x90 + c, p, v);
  nsent = nsent >= 999999 ? 1 : nsent + 1;
);
function noff(c, p, t) (
  CNT[c * 128 + p] -= 1;
  CNT[c * 128 + p] <= 0 ? ( CNT[c * 128 + p] = 0;  ev(t, 0x80 + c, p, 0); );
);
// unit u's pitch for note n (in tones of the key with Follow key); -1 outside MIDI's range
function outp(n, u) local(pt, p) (
  pt = floor(slider(9 + u) + 0.5);
  p = kf && pt != 0 ? kdeg(n, pt) : n + pt;
  p < 0 || p > 127 ? -1 : p;
);
// what a key held should sound now against what it sounds: the differences sent (ends first);
// rel: let go, all end. Two units on one pitch sound it once
function apply(key, t, rel) local(n, c, u, w, p, q) (
  c = floor(key / 128);  n = key - c * 128;
  u = 0;
  loop(8,
    p = -1;
    !rel && slider(1 + u) >= 0.5 && RL[key * 8 + u] >= 0.5 ? ( p = outp(n, u); );
    w = 0;  loop(u, p >= 0 && DS[w] == p ? ( p = -1; );  w += 1);
    DS[u] = p;
    u += 1;
  );
  u = 0;
  loop(8,
    q = OUT[key * 8 + u];
    q >= 0 && q != DS[u] ? ( noff(c, q, t);  OUT[key * 8 + u] = -1; );
    u += 1;
  );
  u = 0;
  loop(8,
    DS[u] >= 0 && OUT[key * 8 + u] < 0 ? ( non(c, DS[u], OV[key * 8 + u], t);  OUT[key * 8 + u] = DS[u]; );
    u += 1;
  );
);
function hfind(key) local(j, f) ( f = -1;  j = 0;  loop(nhl, HL[j] == key ? ( f = j; );  j += 1);  f; );
// a note let go: 1 if it was one of ours
function lift(c, n, t) local(key, j) (
  key = c * 128 + n;
  j = hfind(key);
  j >= 0 ? (
    apply(key, t, 1);
    nhl -= 1;  HL[j] = HL[nhl];
    1;
  ) : 0;
);
// a note played: each unit rolls its chance and gets its velocity now
function press(c, n, v, t) local(key, u, vv) (
  key = c * 128 + n;
  hfind(key) >= 0 ? lift(c, n, t);
  u = 0;
  loop(8,
    RL[key * 8 + u] = rand() * 100 < slider(25 + u);
    vv = v + slider(17 + u) + vspr / 100 * 64 * (2 * rand() - 1);
    OV[key * 8 + u] = max(1, min(127, floor(vv + 0.5)));
    u += 1;
  );
  nhl < 256 ? ( HL[nhl] = key;  nhl += 1; );
  apply(key, t, 0);
  lastn = n;
);
// the chord learned: its notes from the lowest become the units (semitones, so Follow key off)
function lcommit() local(j, k, tmp, lo) (
  j = 1;
  while (j < nln) (
    k = j;
    while (k > 0 && LN[k - 1] > LN[k]) ( tmp = LN[k];  LN[k] = LN[k - 1];  LN[k - 1] = tmp;  k -= 1; );
    j += 1;
  );
  lo = LN[0];
  j = 0;
  loop(8,
    j < nln ? ( slider(9 + j) = max(-48, min(48, LN[j] - lo));  slider(1 + j) = 1; ) : ( slider(1 + j) = 0; );
    j += 1;
  );
  learn = 0;  keyf = 0;  nln = 0;
  sliderchange(65535 + 2 ^ 34 + 2 ^ 35);
);

@block
ne = 0;
kread();
kf = keyf >= 0.5 && kon;
learn >= 0.5 && plearn < 0.5 ? ( nln = 0; );
plearn = learn;
while (midirecv(o, m1, m2, m3)) (
  st = m1 & 0xF0;  c = m1 & 15;  key = c * 128 + m2;
  st == 0x90 && m3 > 0 ? (
    learn >= 0.5 ? (                               // (learning: what is played passes as it is)
      ev(o, m1, m2, m3);
      LH[key] < 0.5 ? ( LH[key] = 1;  lheld += 1; );
      j = 0;  f = 0;  loop(nln, LN[j] == m2 ? ( f = 1; );  j += 1);
      !f && nln < 8 ? ( LN[nln] = m2;  nln += 1; );
    ) : press(c, m2, m3, o);
  ) : st == 0x80 || st == 0x90 ? (
    LH[key] >= 0.5 ? (
      LH[key] = 0;  lheld = max(0, lheld - 1);
      ev(o, m1, m2, m3);
      learn >= 0.5 && lheld == 0 && nln > 0 ? lcommit();
    ) : !lift(c, m2, o) ? ev(o, m1, m2, m3);
  ) : st == 0xB0 && (m2 == 120 || m2 == 123) ? (
    j = nhl - 1;
    loop(nhl, floor(HL[j] / 128) == c ? lift(c, HL[j] - c * 128, o);  j -= 1);
    ev(o, m1, m2, m3);
  ) : ev(o, m1, m2, m3);
);
live >= 0.5 ? ( j = 0;  loop(nhl, apply(HL[j], 0, 0);  j += 1); );
held != nhl ? ( held = nhl;  sliderchange(2 ^ 36); );
sliderchange(2 ^ 37 + 2 ^ 38);
// in time order, a note's end before a new start at the same moment
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] * 2 + ison(j - 1) > EV[j * 4] * 2 + ison(j)) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]
-- Strum: the notes of a chord (all that start within the Grace period) one after the other, Stride
-- at a time, a note every Rate (milliseconds, or a note length at the tempo); up to four steps,
-- each up or down, and every chord takes the next step
NFX_SRC.strum = [[
desc:TK Bit Strum
//tags: MIDI strum guitar
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Strum, plus a Loop that keeps
// strumming the chord held through the steps on the beat; the Devices panel draws it.
slider1:tbase=0<0,1,1{Seconds,Tempo}>Timebase
slider2:rms=30<1,1000,1>Rate (ms)
slider3:rdiv=4<0,5,1{1/4,1/8,1/16,1/32,1/64,1/128}>Rate (tempo)
slider4:nsteps=1<1,8,1>Steps
slider5:d1=0<0,2,1{Up,Down,Rest}>Step 1
slider6:d2=1<0,2,1{Up,Down,Rest}>Step 2
slider7:d3=0<0,2,1{Up,Down,Rest}>Step 3
slider8:d4=1<0,2,1{Up,Down,Rest}>Step 4
slider9:stride=1<1,8,1>Stride
slider10:grace=20<0,100,1>Grace period (ms)
slider11:pos=-1<-1,7,1>-Position
slider12:nsent=0<0,1000000,1>-Notes sent
slider13:tmul=1<0.25,4,0.01>Time (x)
slider14:d5=0<0,2,1{Up,Down,Rest}>Step 5
slider15:d6=1<0,2,1{Up,Down,Rest}>Step 6
slider16:d7=0<0,2,1{Up,Down,Rest}>Step 7
slider17:d8=1<0,2,1{Up,Down,Rest}>Step 8
slider18:lpon=0<0,1,1{Off,On}>Loop
slider19:lrate=2<0,7,1{1/2,1/4,1/8,1/16,1/32,1/4T,1/8T,1/16T}>Loop rate
options:no_meter
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// CL: the chord being collected (channel, pitch, velocity). Q: the notes to come (time, status,
// pitch, velocity). ST per key (channel * 128 + pitch): 0 nothing, 1 waiting for its turn,
// 2 sounding; RL: let go while it waited. QO: note-offs to come (time, key, which play); GN counts
// each key's plays, so an old note-off never ends the same key played again.
// Loop: HK / HV per key: held, and its velocity; every strum plays the keys held at that moment.
CL = 1000;  Q = 2000;  ST = 6000;  RL = 9000;  QO = 12000;  EV = 14000;  GN = 17000;  HK = 20000;  HV = 23000;
ncl = 0;  nq = 0;  nqo = 0;  copen = 0;  cend = 0;  clk = 0;  step = 0;
lpwas = -1;  looping = 0;  nheld = 0;  lastg = 0;  lt0 = 0;  pwas = -1;

function ev(o, a, b, c) (
  ne < 600 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
function ison(x) ( (EV[x * 4 + 1] & 0xF0) == 0x90 && EV[x * 4 + 3] > 0 );
// the time between notes, in samples (Time multiplies either rate, as Bitwig's)
function spd() ( max(0.01, tmul) * (tbase >= 0.5 ? srate * 60 / max(tempo, 1) / (2 ^ floor(rdiv + 0.5)) : max(1, rms) * srate / 1000) );
function qpush(t, a, b, c) (
  nq < 1000 ? ( Q[nq * 4] = t;  Q[nq * 4 + 1] = a;  Q[nq * 4 + 2] = b;  Q[nq * 4 + 3] = c;  nq += 1; );
);
// step k's direction: 0 up, 1 down, 2 rest
function sdir(k) ( floor((k < 4 ? slider(5 + k) : slider(10 + k)) + 0.5) );
function nst() ( max(1, min(8, floor(nsteps + 0.5))) );
// the chord is complete: low to high (up) or high to low (down) from the end of the grace period.
// (Without Loop a Rest step is passed over: every chord sounds.)
function close() local(j, k, tmp, n, d, sp, t0, s2) (
  j = 1;
  while (j < ncl) (
    k = j;
    while (k > 0 && CL[(k - 1) * 3 + 1] > CL[k * 3 + 1]) (
      tmp = CL[k * 3];      CL[k * 3] = CL[(k - 1) * 3];          CL[(k - 1) * 3] = tmp;
      tmp = CL[k * 3 + 1];  CL[k * 3 + 1] = CL[(k - 1) * 3 + 1];  CL[(k - 1) * 3 + 1] = tmp;
      tmp = CL[k * 3 + 2];  CL[k * 3 + 2] = CL[(k - 1) * 3 + 2];  CL[(k - 1) * 3 + 2] = tmp;
      k -= 1;
    );
    j += 1;
  );
  n = nst();
  step >= n ? step = 0;
  k = 0;
  while (k < n && sdir(step) == 2) ( step = (step + 1) % n;  k += 1; );
  d = sdir(step) == 1;
  pos = step;  step = (step + 1) % n;
  sp = spd();  s2 = max(1, floor(stride + 0.5));
  t0 = max(cend, clk);
  j = 0;
  loop(ncl,
    k = d ? ncl - 1 - j : j;
    qpush(t0 + floor(j / s2) * sp, 0x90 + CL[k * 3], CL[k * 3 + 1], CL[k * 3 + 2]);
    j += 1;
  );
  ncl = 0;  copen = 0;
  sliderchange(1024);
);
// everything stops (Loop switched, all notes off): the notes sounding end
function allreset() local(k) (
  k = 0;
  loop(2048,
    ST[k] == 2 ? ev(0, 0x80 + floor(k / 128), k & 127, 0);
    ST[k] = 0;  RL[k] = 0;  HK[k] = 0;
    k += 1;
  );
  nq = 0;  nqo = 0;  ncl = 0;  copen = 0;  looping = 0;  nheld = 0;
);
// Loop: the length of one strum on the grid, in quarter notes
function lqn() local(v) (
  v = floor(lrate + 0.5);
  v == 0 ? 2 : v == 1 ? 1 : v == 2 ? 0.5 : v == 3 ? 0.25 : v == 4 ? 0.125 : v == 5 ? 2 / 3 : v == 6 ? 1 / 3 : 1 / 6;
);
// where sample o of this block is on the strum grid (in strums): the project's beat while it
// plays, else counted from the first strum
function gp(o) ( playing ? (beat_position + o / spb) / lqn() : (clk + o - lt0) / (lqn() * spb) );
// one strum of the keys held, at time t, with grid step g's direction (a Rest plays nothing; the
// first strum of a chord always sounds, with the next step that is not a Rest)
function lstrum(t, g, first) local(n, s, k, d, cnt, j, jj, p, c, key, sp, s2) (
  n = nst();
  s = g - floor(g / n) * n;
  first ? ( k = 0;  while (k < n && sdir(s) == 2) ( s = (s + 1) % n;  k += 1; ); );
  sdir(s) != 2 ? (
    d = sdir(s) == 1;
    nq = 0;                                       // (what the strum before still had to play goes)
    pos = s;  sliderchange(1024);
    sp = spd();  s2 = max(1, floor(stride + 0.5));
    cnt = 0;  k = 0;
    loop(2048, HK[k] ? cnt += 1;  k += 1);
    // (a strum longer than a loop step is pressed together: every note sounds before the next strum)
    k = floor((cnt + s2 - 1) / s2);
    k > 1 ? sp = min(sp, 0.9 * lqn() * spb / (k - 1));
    j = 0;  p = 0;
    loop(128,
      c = 0;
      loop(16,
        key = c * 128 + p;
        HK[key] ? (
          jj = d ? cnt - 1 - j : j;
          qpush(t + floor(jj / s2) * sp, 0x90 + c, p, HV[key]);
          j += 1;
        );
        c += 1;
      );
      p += 1;
    );
  );
);

@block
ne = 0;
lp = lpon >= 0.5;
lp != lpwas ? ( lpwas >= 0 ? allreset();  lpwas = lp; );
playing = (play_state == 1 || play_state == 5);
spb = srate * 60 / max(tempo, 1);
while (midirecv(o, m1, m2, m3)) (
  stat = m1 & 0xF0;  c = m1 & 15;  key = c * 128 + m2;
  lp ? (
    // Loop: the keys held are the chord; it strums on the grid while any is held
    stat == 0x90 && m3 > 0 ? (
      !HK[key] ? ( HK[key] = 1;  nheld += 1; );
      HV[key] = m3;
      !looping && !copen ? ( copen = 1;  cend = clk + o + grace * srate / 1000; );
    ) : stat == 0x80 || stat == 0x90 ? (
      HK[key] ? ( HK[key] = 0;  nheld -= 1; );
      ST[key] == 2 ? ( ev(o, 0x80 + c, m2, 0);  ST[key] = 0; ) : ev(o, m1, m2, m3);
      nheld <= 0 ? ( nheld = 0;  looping = 0;  copen = 0;  nq = 0; );
    ) : stat == 0xB0 && (m2 == 120 || m2 == 123) ? (
      allreset();
      ev(o, m1, m2, m3);
    ) : ev(o, m1, m2, m3);
  ) : (
  stat == 0x90 && m3 > 0 ? (
    copen && clk + o > cend ? close();
    ST[key] == 2 ? ( ev(o, 0x80 + c, m2, 0);  ST[key] = 0; );   // (played again while sounding)
    ST[key] == 0 ? (
      !copen ? ( copen = 1;  cend = clk + o + grace * srate / 1000; );
      ncl < 64 ? ( CL[ncl * 3] = c;  CL[ncl * 3 + 1] = m2;  CL[ncl * 3 + 2] = m3;  ncl += 1;  ST[key] = 1;  RL[key] = 0; );
    ) : ( RL[key] = 0; );                          // (still waiting: now held again)
  ) : stat == 0x80 || stat == 0x90 ? (
    ST[key] == 1 ? ( RL[key] = 1; )
    : ST[key] == 2 ? ( ev(o, m1, m2, m3);  ST[key] = 0; )
    : ev(o, m1, m2, m3);
  ) : stat == 0xB0 && (m2 == 120 || m2 == 123) ? (   // (all notes off: the channel's waiting notes go too)
    j = 0;
    loop(128, ST[c * 128 + j] == 2 ? ev(o, 0x80 + c, j, 0);  ST[c * 128 + j] = 0;  j += 1);
    j = 0;  k = 0;
    loop(nq,
      (Q[j * 4 + 1] & 15) != c ? ( Q[k * 4] = Q[j * 4];  Q[k * 4 + 1] = Q[j * 4 + 1];  Q[k * 4 + 2] = Q[j * 4 + 2];  Q[k * 4 + 3] = Q[j * 4 + 3];  k += 1; );
      j += 1;
    );
    nq = k;
    j = 0;  k = 0;
    loop(ncl,
      CL[j * 3] != c ? ( CL[k * 3] = CL[j * 3];  CL[k * 3 + 1] = CL[j * 3 + 1];  CL[k * 3 + 2] = CL[j * 3 + 2];  k += 1; );
      j += 1;
    );
    ncl = k;  ncl == 0 ? copen = 0;
    ev(o, m1, m2, m3);
  ) : ev(o, m1, m2, m3);
  );
);
lp ? (
  // the transport stopped: the loop stops and its notes end (REAPER does not always send the
  // items' note-offs, and a loop would strum on for keys nobody holds). Started: carry on from
  // here without a double strum
  pwas == 1 && !playing ? allreset();
  playing != pwas ? ( pwas = playing;  !playing ? lt0 = clk;  lastg = floor(gp(0) + 0.000001); );
  // the grace period is over: the first strum now, then every grid step
  copen && cend < clk + samplesblock ? (
    copen = 0;
    nheld > 0 ? (
      o0 = max(0, cend - clk);
      !playing ? lt0 = clk + o0;
      looping = 1;
      lastg = floor(gp(o0) + 0.5);
      lstrum(clk + o0, lastg, 1);
    );
  );
  looping ? (
    playing ? (                                   // (a jump in the project: pick up the grid from here)
      g = gp(0);
      (g < lastg - 1 || g > lastg + 2) ? lastg = -floor(-(g - 0.000001)) - 1;
    );
    g = lastg + 1;
    while (looping && (o2 = (g - gp(0)) * lqn() * spb) < samplesblock) (
      lstrum(clk + floor(max(0, o2) + 0.5), g, 0);
      lastg = g;  g += 1;
    );
  );
) : (
  copen && cend < clk + samplesblock ? close();
);
// the notes due in this block. Without Loop: one let go while it waited ends after its turn (at
// least 30 ms). With Loop: a key still held strikes again (its last note ends first)
j = 0;  k = 0;
loop(nq,
  Q[j * 4] < clk + samplesblock ? (
    t = max(0, floor(Q[j * 4] - clk));
    key = (Q[j * 4 + 1] & 15) * 128 + Q[j * 4 + 2];
    lp ? (
      HK[key] ? (
        ST[key] == 2 ? ev(t, 0x80 + (Q[j * 4 + 1] & 15), Q[j * 4 + 2], 0);
        ev(t, Q[j * 4 + 1], Q[j * 4 + 2], Q[j * 4 + 3]);
        ST[key] = 2;
        nsent = nsent >= 999999 ? 1 : nsent + 1;
      );
    ) : ST[key] == 1 ? (
      ev(t, Q[j * 4 + 1], Q[j * 4 + 2], Q[j * 4 + 3]);
      ST[key] = 2;  GN[key] += 1;
      nsent = nsent >= 999999 ? 1 : nsent + 1;
      RL[key] >= 0.5 && nqo < 500 ? ( RL[key] = 0;  QO[nqo * 3] = clk + t + max(spd(), srate * 0.03);  QO[nqo * 3 + 1] = key;  QO[nqo * 3 + 2] = GN[key];  nqo += 1; );
    );
  ) : (
    Q[k * 4] = Q[j * 4];  Q[k * 4 + 1] = Q[j * 4 + 1];  Q[k * 4 + 2] = Q[j * 4 + 2];  Q[k * 4 + 3] = Q[j * 4 + 3];
    k += 1;
  );
  j += 1;
);
nq = k;
j = 0;  k = 0;
loop(nqo,
  QO[j * 3] < clk + samplesblock ? (
    key = QO[j * 3 + 1];
    ST[key] == 2 && GN[key] == QO[j * 3 + 2] ? ( ev(max(0, floor(QO[j * 3] - clk)), 0x80 + floor(key / 128), key & 127, 0);  ST[key] = 0; );
  ) : (
    QO[k * 3] = QO[j * 3];  QO[k * 3 + 1] = QO[j * 3 + 1];  QO[k * 3 + 2] = QO[j * 3 + 2];  k += 1;
  );
  j += 1;
);
nqo = k;
clk += samplesblock;
sliderchange(2048);
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] * 2 + ison(j - 1) > EV[j * 4] * 2 + ison(j)) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]
-- Note Latch: notes ring on after you let go. Simple: a new chord (pressed with no key down) ends
-- the one before; Toggle: a press starts a note, the next press of that key ends it; Velocity: a
-- press at or over the threshold latches, a softer one ends a latched note (or plays as usual)
NFX_SRC.latch = [[
desc:TK Bit Note Latch
//tags: MIDI latch hold sustain
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Note Latch, plus Mono, a
// Latch switch and Release; the Devices panel draws it. The notes you play ring on after you let go.
slider1:mode=0<0,2,1{Simple,Toggle,Velocity}>Mode
slider2:thr=64<1,127,1>Velocity threshold
slider3:mono=0<0,1,1{Off,On}>Mono
slider4:hold=1<0,1,1{Off,On}>Latch
slider5:stopr=1<0,1,1{Off,On}>Release on stop
slider6:rel=0<0,1,1>-Release all
slider7:lm0=0<0,4294967295,1>-Latched 0-31
slider8:lm1=0<0,4294967295,1>-Latched 32-63
slider9:lm2=0<0,4294967295,1>-Latched 64-95
slider10:lm3=0<0,4294967295,1>-Latched 96-127
slider11:nlat=0<0,2048,1>-Latched notes
options:no_meter
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// per key (channel * 128 + pitch): LT 1 while its note rings latched (ours to end); PH held down;
// SW its note-on was eaten, so its note-off is too. PC: the latched notes per pitch (for the panel)
LT = 1000;  PH = 4000;  SW = 7000;  PC = 10000;
nphys = 0;  dirty = 1;  pwas = -1;  hwas = -1;

function lon(o, key, v) (
  midisend(o, 0x90 + floor(key / 128), key & 127, v);
  LT[key] = 1;  PC[key & 127] += 1;  nlat += 1;  dirty = 1;
);
function loff(o, key) (
  LT[key] ? (
    midisend(o, 0x80 + floor(key / 128), key & 127, 0);
    LT[key] = 0;  PC[key & 127] = max(0, PC[key & 127] - 1);  nlat = max(0, nlat - 1);  dirty = 1;
  );
);
// every latched note ends
function relall(o) local(k) (
  k = 0;  loop(2048, LT[k] ? loff(o, k);  k += 1);
  nlat = 0;
);

@block
playing = play_state == 1 || play_state == 5;
// the project stops (Release on stop), Latch switched off, or Release clicked: all latched notes end
stopr >= 0.5 && pwas == 1 && !playing ? relall(0);
pwas = playing;
hold < 0.5 && hwas >= 0.5 ? ( relall(0);  k = 0;  loop(2048, SW[k] = 0;  k += 1); );
hwas = hold;
rel >= 0.5 ? ( relall(0);  rel = 0;  sliderchange(2 ^ 5); );
md = floor(mode + 0.5);
while (midirecv(o, m1, m2, m3)) (
  stat = m1 & 0xF0;  key = (m1 & 15) * 128 + m2;
  stat == 0x90 && m3 > 0 ? (
    // a press
    PH[key] < 0.5 ? ( PH[key] = 1;  nphys += 1; );
    hold < 0.5 ? midisend(o, m1, m2, m3)
    : md == 1 ? (                                    // Toggle: the key's second press ends it
      LT[key] ? ( loff(o, key);  SW[key] = 1; ) : ( mono >= 0.5 ? relall(o);  lon(o, key, m3); );
    ) : md == 2 ? (                                  // Velocity: hard latches, soft ends (or plays)
      m3 >= thr ? ( mono >= 0.5 ? relall(o);  loff(o, key);  lon(o, key, m3); )
      : LT[key] ? ( loff(o, key);  SW[key] = 1; )
      : midisend(o, m1, m2, m3);
    ) : (                                            // Simple: a new chord ends the one before
      nphys == 1 || mono >= 0.5 ? relall(o);
      loff(o, key);  lon(o, key, m3);
    );
  ) : stat == 0x80 || stat == 0x90 ? (
    // a release: eaten for a latched note (and for a press that was eaten)
    PH[key] >= 0.5 ? ( PH[key] = 0;  nphys = max(0, nphys - 1); );
    SW[key] ? SW[key] = 0 : !LT[key] ? midisend(o, m1, m2, m3);
  ) : stat == 0xB0 && (m2 == 120 || m2 == 123) ? (
    relall(o);
    k = 0;  loop(2048, PH[k] = 0;  SW[k] = 0;  k += 1);
    nphys = 0;
    midisend(o, m1, m2, m3);
  ) : midisend(o, m1, m2, m3);
);
// the panel's keyboard: which pitches ring latched, 32 per slider
dirty ? (
  lm0 = lm1 = lm2 = lm3 = 0;
  j = 0;
  loop(128,
    PC[j] > 0 ? ( j < 32 ? lm0 += 2 ^ j : j < 64 ? lm1 += 2 ^ (j - 32) : j < 96 ? lm2 += 2 ^ (j - 64) : lm3 += 2 ^ (j - 96); );
    j += 1;
  );
  sliderchange(2 ^ 6 + 2 ^ 7 + 2 ^ 8 + 2 ^ 9 + 2 ^ 10);
  dirty = 0;
);
]]
-- Note Length: every note gets one length (milliseconds, or a note value at the tempo, times
-- Time); it starts when you press the key, or when you let go (Trigger), at the velocity played or
-- a fixed one
NFX_SRC.length = [[
desc:TK Bit Note Length
//tags: MIDI note length gate
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Note Length, plus Time; the
// Devices panel draws it. Every note gets the same length, whatever you play.
slider1:tbase=1<0,1,1{Seconds,Tempo}>Timebase
slider2:lms=100<1,5000,1>Length (ms)
slider3:ldiv=9<0,12,1{1/1,1/2,1/2.,1/4,1/4.,1/4T,1/8,1/8.,1/8T,1/16,1/16T,1/32,1/64}>Length (tempo)
slider4:tmul=1<0.25,4,0.01>Time (x)
slider5:vfix=0<0,1,1{Played,Fixed}>Velocity
slider6:vel=100<1,127,1>Fixed velocity
slider7:trig=0<0,1,1{Press,Release}>Trigger
slider8:nsent=0<0,1000000,1>-Notes sent
options:no_meter
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// QO: note-offs to come (time, key, which play); per key (channel * 128 + pitch): SN sounding, GN
// counts its plays (an old note-off never ends the same key struck again), PVL the velocity of a
// key held down (0: not held). DV: the note values in quarter notes
QO = 1000;  SN = 8000;  GN = 11000;  PVL = 14000;  EV = 17000;  DV = 20000;
DV[0] = 4;  DV[1] = 2;  DV[2] = 3;  DV[3] = 1;  DV[4] = 1.5;  DV[5] = 2 / 3;  DV[6] = 0.5;  DV[7] = 0.75;
DV[8] = 1 / 3;  DV[9] = 0.25;  DV[10] = 1 / 6;  DV[11] = 0.125;  DV[12] = 0.0625;
nqo = 0;  clk = 0;

function ev(o, a, b, c) (
  ne < 600 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
function ison(x) ( (EV[x * 4 + 1] & 0xF0) == 0x90 && EV[x * 4 + 3] > 0 );
// the length, in samples
function llen() (
  max(1, max(0.01, tmul) * (tbase >= 0.5 ? srate * 60 / max(tempo, 1) * DV[max(0, min(12, floor(ldiv + 0.5)))]
    : max(1, lms) * srate / 1000));
);
// key starts now (at offset t) and ends a length later; still sounding, it is struck anew
function start(t, key, v) local(c, p) (
  c = floor(key / 128);  p = key & 127;
  SN[key] ? ev(t, 0x80 + c, p, 0);
  GN[key] += 1;  SN[key] = 1;
  ev(t, 0x90 + c, p, v);
  nqo < 2000 ? ( QO[nqo * 3] = clk + t + llen();  QO[nqo * 3 + 1] = key;  QO[nqo * 3 + 2] = GN[key];  nqo += 1; );
  nsent = nsent >= 999999 ? 1 : nsent + 1;
);

@block
ne = 0;
while (midirecv(o, m1, m2, m3)) (
  stat = m1 & 0xF0;  key = (m1 & 15) * 128 + m2;
  stat == 0x90 && m3 > 0 ? (
    vv = vfix >= 0.5 ? max(1, min(127, floor(vel + 0.5))) : m3;
    PVL[key] = vv;
    trig < 0.5 ? start(o, key, vv);
  ) : stat == 0x80 || stat == 0x90 ? (
    // let go: Release starts the note now; the key's own note-off is eaten (a note from before passes)
    PVL[key] > 0 ? (
      trig >= 0.5 ? start(o, key, PVL[key]);
      PVL[key] = 0;
    ) : ev(o, m1, m2, m3);
  ) : stat == 0xB0 && (m2 == 120 || m2 == 123) ? (
    k = 0;
    loop(2048, SN[k] ? ( ev(o, 0x80 + floor(k / 128), k & 127, 0);  SN[k] = 0; );  PVL[k] = 0;  k += 1);
    nqo = 0;
    ev(o, m1, m2, m3);
  ) : ev(o, m1, m2, m3);
);
// the note-offs due in this block
j = 0;
while (j < nqo) (
  QO[j * 3] < clk + samplesblock ? (
    key = QO[j * 3 + 1];
    GN[key] == QO[j * 3 + 2] && SN[key] ? (
      ev(max(0, floor(QO[j * 3] - clk)), 0x80 + floor(key / 128), key & 127, 0);
      SN[key] = 0;
    );
    nqo -= 1;
    QO[j * 3] = QO[nqo * 3];  QO[j * 3 + 1] = QO[nqo * 3 + 1];  QO[j * 3 + 2] = QO[nqo * 3 + 2];
  ) : j += 1;
);
clk += samplesblock;
sliderchange(2 ^ 7);
// in time order, a note's end before a new start at the same moment
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] * 2 + ison(j - 1) > EV[j * 4] * 2 + ison(j)) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]

-- Bit Arpeggiator (Bitwig's Arpeggiator): the notes held play one after the other at Rate, in
-- Mode's order over Octaves; up to 16 steps give each its pitch offset, a skip, a velocity and a
-- gate length (real parameters, so modulators can move them).
local ARP_SRC = [[
desc:TK Bit Arpeggiator
//tags: MIDI arpeggiator
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Arpeggiator; the Devices
// panel draws it.
slider1:mode=0<0,7,1{Up,Down,Up/Down,Down/Up,As played,Random,Chord,Converge}>Mode
slider2:oct=1<1,4,1>Octaves
slider3:retrig=1<0,1,1{Off,On}>Retrigger
slider4:keyvel=1<0,1,1{Off,On}>Key velocity
slider5:rate=4<0,6,1{1/1,1/2,1/4,1/8,1/16,1/32,1/64}>Rate
slider6:rtype=0<0,2,1{Straight,Dotted,Triplet}>Rate type
slider7:shuf=0<0,1,1{Off,On}>Shuffle
slider8:nsteps=8<1,16,1>Steps
slider9:gvel=80<0,100,0.1>Velocity (%)
slider10:ggate=100<1,200,0.1>Gate (%)
]] .. (function()
  local t = {}
  for s = 1, 16 do t[#t + 1] = ("slider%d:sp%d=0<-24,24,1>Step %d pitch\n"):format(10 + s, s, s) end
  for s = 1, 16 do t[#t + 1] = ("slider%d:sk%d=0<0,1,1{Off,On}>Step %d skip\n"):format(26 + s, s, s) end
  for s = 1, 16 do t[#t + 1] = ("slider%d:sv%d=1<0,1,0.001>Step %d velocity\n"):format(42 + s, s, s) end
  for s = 1, 16 do t[#t + 1] = ("slider%d:sg%d=1<0,1,0.001>Step %d gate\n"):format(58 + s, s, s) end
  return table.concat(t)
end)() .. [[
slider75:pos=-1<-1,15,1>-Position
slider76:keyf=0<0,1,1{Off,On}>Follow key
options:no_meter gmem=TKBitKey
in_pin:none
out_pin:none

@init
ext_noinit = 1;
HN = 1000;  SN = 1200;  SQ = 1400;  PQ = 3000;  EV = 6000;
nh = 0;  npq = 0;  clk = 0;  fb = 0;  lastt = -1000000000;  korig = 0;  apos = 0;  lastb1 = -1000;  rst = 1;  ch = 0;
]] .. KEY_EEL(0, 9000) .. [[

function push(t, a, b, c) (
  npq < 500 ? ( PQ[npq * 4] = t;  PQ[npq * 4 + 1] = a;  PQ[npq * 4 + 2] = b;  PQ[npq * 4 + 3] = c;  npq += 1; );
);
function ev(o, a, b, c) (
  ne < 600 ? ( EV[ne * 4] = o;  EV[ne * 4 + 1] = a;  EV[ne * 4 + 2] = b;  EV[ne * 4 + 3] = c;  ne += 1; );
);
function cut(n, t) local(j) (
  j = 0;
  loop(npq, PQ[j * 4 + 1] == 0x80 + ch && PQ[j * 4 + 2] == n && PQ[j * 4] > t ? PQ[j * 4] = t;  j += 1);
);
function ison(x) ( (EV[x * 4 + 1] & 0xF0) == 0x90 && EV[x * 4 + 3] > 0 );
// the notes held, low to high (SN), and the sequence over the octaves (SQ: pitch, velocity)
function build() local(i, j, t, o, v, q) (
  i = 0;  loop(nh, SN[i] = HN[i * 2];  i += 1);
  i = 1;
  while (i < nh) (
    j = i;
    while (j > 0 && SN[j - 1] > SN[j]) ( t = SN[j];  SN[j] = SN[j - 1];  SN[j - 1] = t;  j -= 1; );
    i += 1;
  );
  nsq = 0;  o = 0;
  loop(max(1, floor(oct + 0.5)),
    i = 0;
    loop(nh,
      floor(mode + 0.5) == 4 ? (
        SQ[nsq * 2] = HN[i * 2] + 12 * o;  SQ[nsq * 2 + 1] = HN[i * 2 + 1];
      ) : (
        v = 100;  q = 0;
        loop(nh, HN[q * 2] == SN[i] ? v = HN[q * 2 + 1];  q += 1);
        SQ[nsq * 2] = SN[i] + 12 * o;  SQ[nsq * 2 + 1] = v;
      );
      nsq += 1;  i += 1;
    );
    o += 1;
  );
);
// which entry of the sequence plays at arp position p
function pick(p) local(m, per, i) (
  m = floor(mode + 0.5);
  m == 1 ? ( i = nsq - 1 - (p % nsq); )
  : m == 2 ? ( per = max(1, 2 * nsq - 2);  i = p % per;  i >= nsq ? i = per - i; )
  : m == 3 ? ( per = max(1, 2 * nsq - 2);  i = p % per;  i >= nsq ? i = per - i;  i = nsq - 1 - i; )
  : m == 5 ? ( i = min(nsq - 1, floor(rand(nsq))); )
  : m == 7 ? ( i = p % nsq;  i = (i % 2) == 0 ? i / 2 : nsq - 1 - (i - 1) / 2; )
  : ( i = p % nsq; );
  max(0, min(nsq - 1, i));
);
function play1(n, v) local(pn, vv) (
  pn = kf && tsp != 0 ? kdeg(n, tsp) : max(0, min(127, n + tsp));   // (Follow key: step pitch in tones of the key)
  vv = max(1, min(127, floor((keyvel >= 0.5 ? v : 127) * vs + 0.5)));
  cut(pn, t0);
  push(t0, 0x90 + ch, pn, vv);
  push(t0 + gl, 0x80 + ch, pn, 0);
);

@block
kread();
kf = keyf >= 0.5 && kon;
ne = 0;
bps = tempo / 60 / srate;
while (midirecv(o, m1, m2, m3)) (
  st = m1 & 0xF0;
  st == 0x90 && m3 > 0 ? (
    f = 0;  i = 0;  loop(nh, HN[i * 2] == m2 ? f = 1;  i += 1);
    !f && nh < 64 ? ( HN[nh * 2] = m2;  HN[nh * 2 + 1] = m3;  nh += 1; );
    ch = m1 & 15;
    retrig >= 0.5 || nh == 1 ? rst = 1;           // (a new phrase, or Retrigger: from the first step)
  ) : st == 0x80 || (st == 0x90 && m3 == 0) ? (
    i = 0;  k = 0;
    loop(nh, HN[i * 2] != m2 ? ( HN[k * 2] = HN[i * 2];  HN[k * 2 + 1] = HN[i * 2 + 1];  k += 1; );  i += 1);
    nh = k;
  ) : ev(o, m1, m2, m3);                          // (all but the notes passes on)
);
// the clock: the song's beats while playing, its own while stopped
sl = 4 / (2 ^ floor(rate + 0.5)) * (rtype > 1.5 ? 2 / 3 : rtype > 0.5 ? 1.5 : 1);
b0 = (play_state & 1) ? beat_position : fb;
b1 = b0 + samplesblock * bps;
abs(b0 - lastb1) > 0.02 ? lastt = -1000000000;   // (a jump: loop, seek, play pressed)
lastb1 = b1;  fb = b1;
nh == 0 ? pos = -1;
bps > 0 ? (
  kk = floor(b0 / sl) - 1;  kend = ceil(b1 / sl) + 1;
  while (kk <= kend) (
    odd = kk - 2 * floor(kk / 2);
    tb = (kk + (shuf >= 0.5 && odd ? 0.3 : 0)) * sl;
    tb >= b0 && tb < b1 && tb > lastt + 0.00001 ? (
      lastt = tb;
      nh > 0 ? (
        rst ? ( retrig >= 0.5 ? korig = kk;  apos = 0;  rst = 0; );
        ns = max(1, floor(nsteps + 0.5));
        stp = kk - korig - floor((kk - korig) / ns) * ns;
        pos = stp;
        slider(27 + stp) < 0.5 ? (
          build();
          t0 = clk + (tb - b0) / bps;
          gl = sl / bps * ggate / 100 * slider(59 + stp);
          vs = gvel / 100 * slider(43 + stp);
          tsp = floor(slider(11 + stp) + 0.5);
          gl >= 1 && vs > 0 && nsq > 0 ? (
            floor(mode + 0.5) == 6 ? (
              i = 0;  loop(nsq, play1(SQ[i * 2], SQ[i * 2 + 1]);  i += 1);
            ) : (
              i = pick(apos);
              play1(SQ[i * 2], SQ[i * 2 + 1]);
            );
          );
          apos += 1;
        );
      );
    );
    kk += 1;
  );
);
// the queued notes that fall in this block
i = 0;  k = 0;
loop(npq,
  PQ[i * 4] < clk + samplesblock ? (
    ev(max(0, floor(PQ[i * 4] - clk)), PQ[i * 4 + 1], PQ[i * 4 + 2], PQ[i * 4 + 3]);
  ) : (
    PQ[k * 4] = PQ[i * 4];  PQ[k * 4 + 1] = PQ[i * 4 + 1];  PQ[k * 4 + 2] = PQ[i * 4 + 2];  PQ[k * 4 + 3] = PQ[i * 4 + 3];
    k += 1;
  );
  i += 1;
);
npq = k;
clk += samplesblock;
i = 1;
while (i < ne) (
  j = i;
  while (j > 0 && EV[(j - 1) * 4] * 2 + ison(j - 1) > EV[j * 4] * 2 + ison(j)) (
    t = EV[j * 4];      EV[j * 4] = EV[(j - 1) * 4];          EV[(j - 1) * 4] = t;
    t = EV[j * 4 + 1];  EV[j * 4 + 1] = EV[(j - 1) * 4 + 1];  EV[(j - 1) * 4 + 1] = t;
    t = EV[j * 4 + 2];  EV[j * 4 + 2] = EV[(j - 1) * 4 + 2];  EV[(j - 1) * 4 + 2] = t;
    t = EV[j * 4 + 3];  EV[j * 4 + 3] = EV[(j - 1) * 4 + 3];  EV[(j - 1) * 4 + 3] = t;
    j -= 1;
  );
  i += 1;
);
i = 0;  loop(ne, midisend(EV[i * 4], EV[i * 4 + 1], EV[i * 4 + 2], EV[i * 4 + 3]);  i += 1);
]]

-- Bit Compressor (Bitwig's Compressor+): threshold, ratio, attack, release, a soft knee, input and
-- make-up gain, mix; four characters, Auto Timing (program-dependent release) and Relax (a release
-- that slows down while it compresses hard); Standard or Upward; the detector listens to the
-- device's input or to channels 3/4 (sidechain), through a high-pass when Sidechain FX is on.
-- It writes its meters into hidden sliders 18-23 for the panel.
local COMP_SRC = [[
desc:TK Bit Compressor
//tags: dynamics compressor
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Compressor+; the Devices
// panel draws it.
slider1:thr=-15<-60,0,0.1>Threshold (dB)
slider2:ratio=0.5<0,1,0.0001>Ratio
slider3:att=0.2565<0,1,0.0001>Attack
slider4:rel=0.3794<0,1,0.0001>Release
slider5:ingain=0<-24,24,0.1>Input (dB)
slider6:mkup=0<-24,24,0.1>Make-up (dB)
slider7:kneep=25<0,100,0.1>Knee (%)
slider8:relax=0<0,100,0.1>Relax (%)
slider9:mix=100<0,100,0.1>Mix (%)
slider10:autot=0<0,100,0.1>Auto Timing (%)
slider11:chr=0<0,5,1{Vanilla,Smooth,Over,Glue,Resist,Smash}>Character
slider12:mode=0<0,1,1{Standard,Upward}>Mode
slider13:src=0<0,1,1{Device Input,Sidechain 3/4}>Sidechain
slider14:schp=0<0,1,1{Off,On}>Sidechain FX
slider15:schpk=0.458<0,1,0.0001>Sidechain high-pass
slider16:amk=0<0,1,1{Off,On}>Auto make-up
slider17:lim=0<0,1,1{Off,On}>Limit
slider18:grm=0<-60,60,0.01>-Gain reduction
slider19:inl=-90<-90,12,0.01>-In L
slider20:inr=-90<-90,12,0.01>-In R
slider21:otl=-90<-90,12,0.01>-Out L
slider22:otr=-90<-90,12,0.01>-Out R
slider23:det=-90<-90,12,0.01>-Detector
slider24:color=0<0,3,1{Clear,Prism,Transistor,Saturate}>Color
slider25:osm=0<0,3,1{Off,2x,4x,8x}>Oversampling
in_pin:L
in_pin:R
in_pin:Sidechain L
in_pin:Sidechain R
out_pin:L
out_pin:R
options:no_meter

@init
env = 0;  ef = 0;  es = 0;  rms = 0;  envl = 0;  envh = 0;
hz1 = hz2 = hz3 = hz4 = 0;  rz1 = rz2 = rz3 = rz4 = 0;
pkil = pkir = pkol = pkor = 0;  gmin = 0;  dmax = -140;
// Resist's detector high-pass (150 Hz: the bass does not make it pump)
w = 2 * $pi * 150 / srate;
cw = cos(w);  al = sin(w) / (2 * 0.7071);  a0 = 1 + al;
rb0 = (1 + cw) / 2 / a0;  rb1 = -(1 + cw) / a0;  rb2 = rb0;  ra1 = -2 * cw / a0;  ra2 = (1 - al) / a0;
// one-pole coefficients for the colours (osr: the rate the compressor runs at)
function op(f) ( 1 - exp(-2 * $pi * f / osr) );

// the gain change of a soft-knee compressor at ov dB over the threshold (kn, slope: the block's)
function sgr(o) ( 2 * o < -kn ? 0 : (kn > 0 && 2 * abs(o) <= kn) ? slope * (o + kn / 2) * (o + kn / 2) / (2 * kn) : slope * o );

// Oversampling (2x / 4x / 8x): half-band linear-phase filters, one per doubling (127, 23 and 15 taps;
// the first keeps 0-20 kHz at 44.1 kHz). Half of their taps are 0: one output is an nk-pair FIR, the
// other just a delay. Up and down again delays 63 / 69 / 71 samples, which REAPER is told
function bes(x) local(a q i) ( a = q = 1;  i = 1;  loop(30, q *= (x / 2 / i) * (x / 2 / i);  a += q;  i += 1; );  a );
function hbcoef(n, m) local(i o c t) (
  t = 0;  i = 0;
  loop(n, o = 2 * n - 1 - 2 * i;  c = o / (2 * n - 1);
    c = sin($pi * o / 2) / ($pi * o) * bes(8.96 * sqrt(max(0, 1 - c * c)));  m[i] = c;  t += c;  i += 1; );
  i = 0;  loop(n, m[i] = m[i] * 0.25 / t;  i += 1; );
);
hbcoef(32, 0);  hbcoef(6, 64);  hbcoef(4, 96);
osmem = 1024;
function hb_init(n, h) instance(nk nh nb nc nm np) (
  nk = n;  nh = h;  nm = 2 * n;  nb = osmem;  nc = nb + 4 * n;  np = 0;  osmem += 8 * n;
);
function hb_fir() local(a b h s) instance(nk nh nb nm np) (
  a = nb + np;  b = a + nm - 1;  h = nh;  s = 0;
  loop(nk, s += h[0] * (a[0] + b[0]);  h += 1;  a += 1;  b -= 1; );
  s
);
// one sample in, two out (y0, y1)
function hb_up(x) instance(nk nb nm np y0 y1) (
  np -= 1;  np < 0 ? np = nm - 1;
  nb[np] = x;  nb[np + nm] = x;
  y0 = 2 * this.hb_fir();  y1 = nb[np + nk - 1];
);
// two samples in, one out
function hb_dn(v, w) instance(nk nb nc nm np) (
  np -= 1;  np < 0 ? np = nm - 1;
  nb[np] = v;  nb[np + nm] = v;  nc[np] = w;  nc[np + nm] = w;
  this.hb_fir() + 0.5 * nc[np + nk];
);
// one channel: up into o[], down from o[] (z2, z3: one sample, so the whole delay is whole samples)
function ch_init() ( this.s1.hb_init(32, 0);  this.s2.hb_init(6, 64);  this.s3.hb_init(4, 96);  this.z2 = this.z3 = 0; );
function up4(v, o) (
  this.s3.hb_up(this.z3);  this.z3 = v;
  o[0] = this.s3.y0;  o[1] = this.s3.y1;
);
function up2(v, o) (
  this.s2.hb_up(this.z2);  this.z2 = v;
  os == 4 ? ( o[0] = this.s2.y0;  o[1] = this.s2.y1; ) : ( this.up4(this.s2.y0, o);  this.up4(this.s2.y1, o + 2); );
);
function ch_up(x, o) (
  this.s1.hb_up(x);
  os == 2 ? ( o[0] = this.s1.y0;  o[1] = this.s1.y1; ) : ( this.up2(this.s1.y0, o);  this.up2(this.s1.y1, o + os / 2); );
);
function ch_dn(o) local(a b c e) (
  os == 2 ? ( a = o[0];  b = o[1]; ) : (
    os == 4 ? ( a = o[0];  b = o[1];  c = o[2];  e = o[3]; ) : (
      a = this.s3.hb_dn(o[0], o[1]);  b = this.s3.hb_dn(o[2], o[3]);
      c = this.s3.hb_dn(o[4], o[5]);  e = this.s3.hb_dn(o[6], o[7]);
    );
    a = this.s2.hb_dn(a, b);  b = this.s2.hb_dn(c, e);
  );
  this.s1.hb_dn(a, b)
);
function os_set(n) (
  os = n;  osr = srate * n;
  memset(1024, 0, 8192);  osmem = 1024;
  u_l.ch_init();  u_r.ch_init();  u_s.ch_init();  u_t.ch_init();  d_l.ch_init();  d_r.ch_init();
  k120 = op(120);  k250 = op(250);  k300 = op(300);  k4k = op(4000);  k8k = op(8000);
  pdc_bot_ch = 0;  pdc_top_ch = 2;
  pdc_delay = n == 8 ? 71 : n == 4 ? 69 : n == 2 ? 63 : 0;
);
os_set(2 ^ floor(osm + 0.5));

// the compressor on one (oversampled) sample: xl xr, the detector sl sr -> yl yr
function core() (
  lv = max(abs(sl), abs(sr));
  crms > 0 ? ( rms = crms * rms + (1 - crms) * lv * lv;  lv = sqrt(rms) * 1.414; );
  xdb = lv > 0.0000001 ? 20 * log10(lv) : -140;
  ov = xdb - thr;
  !up ? (
    gt = sgr(ov);
    rx > 0 ? (
      ov > 0 ? gt -= sgr(ov - rd) - sgr(-rd);
    );
  ) : (
    // upward: the quiet parts come up, at most 40 dB under the threshold; near silence stays silent
    gt = slope * max(-40, min(0, ov));
    xdb < -70 ? gt *= max(0, (xdb + 90) / 20);
  );
  // smoothing in dB: towards more gain change at the attack, back at the release
  rr = cr;
  abs(gt) > abs(env) ? env = ca * env + (1 - ca) * gt : env = rr * env + (1 - rr) * gt;
  au > 0 ? (
    r1 = cr1;  r2 = cr2;
    abs(gt) > abs(ef) ? ef = ca * ef + (1 - ca) * gt : ef = r1 * ef + (1 - r1) * gt;
    abs(gt) > abs(es) ? es = ca * es + (1 - ca) * gt : es = r2 * es + (1 - r2) * gt;
    gg = env * (1 - au) + au * (ef + es) * 0.5;
  ) : gg = env;
  g = exp(gg * 0.1151292546) * mk;
  cl = xl * g;  cr_ = xr * g;
  // the colour of the compressed sound (d: how hard it compresses, 0..1)
  d = min(1, abs(gg) / 12);
  co == 1 ? (
    // Prism: the same compression on a low and a high band too, blended half and half
    ll = ll + k250 * (xl - ll);  lr = lr + k250 * (xr - lr);
    lb = max(abs(ll), abs(lr));  hb = max(abs(xl - ll), abs(xr - lr));
    bdl = lb > 0.0000001 ? 20 * log10(lb) : -140;  bdh = hb > 0.0000001 ? 20 * log10(hb) : -140;
    tl = bdl - thr > 0 ? slope * (bdl - thr) : 0;  th = bdh - thr > 0 ? slope * (bdh - thr) : 0;
    abs(tl) > abs(envl) ? envl = ca * envl + (1 - ca) * tl : envl = cr * envl + (1 - cr) * tl;
    abs(th) > abs(envh) ? envh = ca * envh + (1 - ca) * th : envh = cr * envh + (1 - cr) * th;
    gl_ = exp(envl * 0.1151292546) * mk;  gh_ = exp(envh * 0.1151292546) * mk;
    cl = 0.5 * cl + 0.5 * (ll * gl_ + (xl - ll) * gh_);
    cr_ = 0.5 * cr_ + 0.5 * (lr * gl_ + (xr - lr) * gh_);
  ) : co == 2 ? (
    // Transistor: a low bump and softer highs as it compresses, a touch of warmth
    bl = bl + k120 * (cl - bl);  br = br + k120 * (cr_ - br);
    hl = hl + k8k * (cl - hl);  hr = hr + k8k * (cr_ - hr);
    cl = cl + bl * 0.25 * d - (cl - hl) * 0.4 * d;
    cr_ = cr_ + br * 0.25 * d - (cr_ - hr) * 0.4 * d;
    cl = cl / (1 + 0.1 * abs(cl));  cr_ = cr_ / (1 + 0.1 * abs(cr_));
  ) : co == 3 ? (
    // Saturate: tape-like, a bump in the mids and more warmth as it compresses
    m1l = m1l + k4k * (cl - m1l);  m1r = m1r + k4k * (cr_ - m1r);
    m2l = m2l + k300 * (cl - m2l);  m2r = m2r + k300 * (cr_ - m2r);
    cl = cl + (m1l - m2l) * 0.35 * d;  cr_ = cr_ + (m1r - m2r) * 0.35 * d;
    cl = max(-1.5, min(1.5, cl));  cr_ = max(-1.5, min(1.5, cr_));
    cl = cl - (0.05 + 0.1 * d) * cl * cl * cl;  cr_ = cr_ - (0.05 + 0.1 * d) * cr_ * cr_ * cr_;
  );
  yl = xl * (1 - wet) + cl * wet;
  yr = xr * (1 - wet) + cr_ * wet;
  lim >= 0.5 ? (
    yl = yl / (1 + yl * yl * yl * yl) ^ 0.25;
    yr = yr / (1 + yr * yr * yr * yr) ^ 0.25;
  );
  !up ? gmin = min(gmin, gg) : gmin = max(gmin, gg);
  dmax = max(dmax, xdb);
);

@slider
schpf = 20 * 50 ^ schpk;                             // (20 Hz to 1 kHz, logarithmic)
w = 2 * $pi * min(schpf, srate * 0.45) / srate;
cw = cos(w);  al = sin(w) / (2 * 0.7071);  a0 = 1 + al;
hb0 = (1 + cw) / 2 / a0;  hb1 = -(1 + cw) / a0;  hb2 = hb0;  ha1 = -2 * cw / a0;  ha2 = (1 - al) / a0;
ig = 10 ^ (ingain / 20);

@block
// the meters, for the panel: the highest of the blocks over the last 50 ms (it draws ~30 times a
// second and would miss the peaks in between)
vil = pkil > 0.0000001 ? 20 * log10(pkil) : -90;  vir = pkir > 0.0000001 ? 20 * log10(pkir) : -90;
vol = pkol > 0.0000001 ? 20 * log10(pkol) : -90;  vor = pkor > 0.0000001 ? 20 * log10(pkor) : -90;
(2 ^ floor(osm + 0.5)) != os ? os_set(2 ^ floor(osm + 0.5));
mht += samplesblock / srate;
mht > 0.05 ? (
  mht = 0;  inl = vil;  inr = vir;  otl = vol;  otr = vor;  grm = gmin;  det = max(-90, dmax);
) : (
  inl = max(inl, vil);  inr = max(inr, vir);  otl = max(otl, vol);  otr = max(otr, vor);
  abs(gmin) > abs(grm) ? grm = gmin;  det = max(det, dmax);
);
sliderchange(8257536);
pkil = pkir = pkol = pkor = 0;  gmin = 0;  dmax = -140;
knee = kneep * 0.45;
// the character: Vanilla as set; Smooth slow and averaged (RMS), a wide knee; Over quick, for
// heavy compression; Glue a slow attack and quick release (the transients stay); Resist longer,
// its detector deaf to the bass; Smash very quick and harder
ch = floor(chr + 0.5);
attk = 593 * att * att * att * (ch == 1 ? 1.5 : ch == 2 ? 0.3 : ch == 3 ? 2.5 : ch == 4 ? 1.5 : ch == 5 ? 0.2 : 1);
relk = 2200 * rel * rel * rel * (ch == 1 ? 1.6 : ch == 2 ? 0.4 : ch == 3 ? 0.6 : ch == 4 ? 1.5 : ch == 5 ? 0.3 : 1);
kn = ch == 1 ? knee + 8 : ch == 2 ? knee * 0.5 : ch == 3 ? knee + 4 : ch == 4 ? knee + 2 : ch == 5 ? knee * 0.5 : knee;
rmsw = ch == 1 ? 30 : ch == 3 ? 10 : 0;
// (the slope above the threshold: the Ratio knob; Over and Smash push it towards infinite)
rt = min(1, ratio + (1 - ratio) * (ch == 2 ? 0.33 : ch == 5 ? 0.5 : 0));
co = floor(color + 0.5);
ca = exp(-1 / max(1, attk * osr / 1000));
cr = exp(-1 / max(1, relk * osr / 1000));
cr1 = exp(-1 / max(1, relk * 0.3 * osr / 1000));     // (Auto Timing: a fast and a slow release)
cr2 = exp(-1 / max(1, relk * 3 * osr / 1000));
crms = rmsw > 0 ? exp(-1 / (rmsw * osr / 1000)) : 0;
slope = -rt;
mk = 10 ^ ((mkup + (amk >= 0.5 ? -thr * rt * 0.5 : 0)) / 20);
wet = mix / 100;  au = autot / 100;  rx = relax / 100;
rd = 30 * (1 - rx);                                       // (Relax: where the second corner is)
kw = min(1, kn / 45);
up = mode >= 0.5;

@sample
xl = spl0 * ig;  xr = spl1 * ig;
src >= 0.5 ? ( sl = spl2;  sr = spl3; ) : ( sl = xl;  sr = xr; );
schp >= 0.5 ? (
  t = hb0 * sl + hz1;  hz1 = hb1 * sl - ha1 * t + hz2;  hz2 = hb2 * sl - ha2 * t;  sl = t;
  t = hb0 * sr + hz3;  hz3 = hb1 * sr - ha1 * t + hz4;  hz4 = hb2 * sr - ha2 * t;  sr = t;
);
ch == 4 ? (
  t = rb0 * sl + rz1;  rz1 = rb1 * sl - ra1 * t + rz2;  rz2 = rb2 * sl - ra2 * t;  sl = t;
  t = rb0 * sr + rz3;  rz3 = rb1 * sr - ra1 * t + rz4;  rz4 = rb2 * sr - ra2 * t;  sr = t;
);
pkil = max(pkil, abs(xl));  pkir = max(pkir, abs(xr));
os == 1 ? core() : (
  // up (the detector on its own only when it is not the input itself), the compressor, down
  u_l.ch_up(xl, 12288);  u_r.ch_up(xr, 12304);
  sep = src >= 0.5 || schp >= 0.5 || ch == 4;
  sep ? ( u_s.ch_up(sl, 12320);  u_t.ch_up(sr, 12336); );
  oi = 0;
  loop(os,
    xl = 12288[oi];  xr = 12304[oi];
    sep ? ( sl = 12320[oi];  sr = 12336[oi]; ) : ( sl = xl;  sr = xr; );
    core();
    12288[oi] = yl;  12304[oi] = yr;  oi += 1;
  );
  yl = d_l.ch_dn(12288);  yr = d_r.ch_dn(12304);
  lim >= 0.5 ? ( yl = max(-1, min(1, yl));  yr = max(-1, min(1, yr)); );   // (what the filter overshoots)
);
spl0 = yl;  spl1 = yr;
pkol = max(pkol, abs(yl));  pkor = max(pkor, abs(yr));
]]

-- Bit Limiter (Bitwig's Peak Limiter): Input gain, Release, Ceiling. A look-ahead brickwall: the gain
-- it needs over the next 1.5 ms (a running minimum), released smoothly, then averaged over the same
-- 1.5 ms so it is fully down when the peak arrives (the audio is delayed by as much; REAPER is told,
-- so it stays in time). A last clip at the ceiling catches what is left. Meters in hidden sliders.
local LIM_SRC = [[
desc:TK Bit Limiter
//tags: dynamics limiter
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): Bitwig's Peak Limiter; the Devices
// panel draws it.
slider1:ingain=0<-36,36,0.1>Input (dB)
slider2:relk=0.3333<0,1,0.0001>Release
slider3:ceilg=0<-36,0,0.1>Ceiling (dB)
slider4:grm=0<-60,0,0.01>-Gain reduction
slider5:inl=-90<-90,36,0.01>-In L
slider6:inr=-90<-90,36,0.01>-In R
slider7:otl=-90<-90,12,0.01>-Out L
slider8:otr=-90<-90,12,0.01>-Out R
in_pin:L
in_pin:R
out_pin:L
out_pin:R
options:no_meter

@init
L = max(1, floor(srate * 0.0015));
pdc_delay = L;  pdc_bot_ch = 0;  pdc_top_ch = 2;
DLL = 0;  DLR = 8192;  BX = 16384;  DQV = 24576;  DQI = 28672;  DQN = 4096;
memset(0, 0, 32768);
n = 0;  dh = 0;  dt = 0;  dn = 0;  bsum = L;  i = 0;  loop(L, BX[i] = 1;  i += 1);
rg = 1;  pkil = pkir = pkol = pkor = 0;  gmin = 1;

@slider
ig = 10 ^ (ingain / 20);
cl = 10 ^ (ceilg / 20);

@block
vil = pkil > 0.0000001 ? 20 * log10(pkil) : -90;  vir = pkir > 0.0000001 ? 20 * log10(pkir) : -90;
vol = pkol > 0.0000001 ? 20 * log10(pkol) : -90;  vor = pkor > 0.0000001 ? 20 * log10(pkor) : -90;
vgr = gmin < 1 ? 20 * log10(max(gmin, 0.000001)) : 0;
mht += samplesblock / srate;                         // (held 50 ms for the panel, as the compressor's)
mht > 0.05 ? ( mht = 0;  inl = vil;  inr = vir;  otl = vol;  otr = vor;  grm = vgr; )
  : ( inl = max(inl, vil);  inr = max(inr, vir);  otl = max(otl, vol);  otr = max(otr, vor);  grm = min(grm, vgr); );
sliderchange(248);                                   // (sliders 4 to 8)
pkil = pkir = pkol = pkor = 0;  gmin = 1;
rms_ = 10 * 1000 ^ relk;                              // (the release: 10 ms to 10 s, logarithmic)
rc = exp(-1 / max(1, rms_ * srate / 1000));

@sample
xl = spl0 * ig;  xr = spl1 * ig;
pk = max(abs(xl), abs(xr));
req = pk > cl ? cl / pk : 1;
// the running minimum of the gain needed over the last L samples (a monotonic queue)
while (dn > 0 && DQV[(dt - 1 + DQN) % DQN] >= req) ( dt = (dt - 1 + DQN) % DQN;  dn -= 1; );
DQV[dt] = req;  DQI[dt] = n;  dt = (dt + 1) % DQN;  dn += 1;
while (dn > 0 && DQI[dh] <= n - L) ( dh = (dh + 1) % DQN;  dn -= 1; );
m = DQV[dh];
// released smoothly, down at once
rg = m < rg ? m : m + (rg - m) * rc;
// averaged over L, so the gain is fully down when the peak comes out of the delay
bi = n % L;
bsum += rg - BX[bi];  BX[bi] = rg;
g = bsum / L;
// the audio, L samples late
di = n % L;
yl = DLL[di];  yr = DLR[di];
DLL[di] = xl;  DLR[di] = xr;
yl *= g;  yr *= g;
yl = max(-cl, min(cl, yl));  yr = max(-cl, min(cl, yr));
spl0 = yl;  spl1 = yr;
n += 1;
pkil = max(pkil, abs(xl));  pkir = max(pkir, abs(xr));
pkol = max(pkol, abs(yl));  pkor = max(pkor, abs(yr));
gmin = min(gmin, g);
]]

-- the modulators: what the "+" offers, how they are found back in the chain (desc)
local MODS = {
  order = { "lfo", "steps", "random", "sh", "follower", "adsr", "segments", "midi", "keytrack", "macro", "macro4", "macro8", "sel4", "mix", "math",
    "button", "buttons" },
  lfo = { label = "LFO", menu = "LFO", desc = "TK Bit LFO", file = "TK Bit LFO.jsfx", src = LFO_SRC },
  steps = { label = "Steps", menu = "Steps", desc = "TK Bit Steps", file = "TK Bit Steps.jsfx", src = STEPS_SRC },
  random = { label = "Random", menu = "Random", desc = "TK Bit Random", file = "TK Bit Random.jsfx", src = RANDOM_SRC, first = true },
  sh = { label = "S&H", menu = "Sample and Hold", desc = "TK Bit Sample and Hold", file = "TK Bit Sample and Hold.jsfx", src = SH_SRC, first = true },
  math = { label = "Math", menu = "Math", desc = "TK Bit Math", file = "TK Bit Math.jsfx", src = MATH_SRC },
  sel4 = { label = "Select-4", menu = "Select-4", desc = "TK Bit Select-4", file = "TK Bit Select-4.jsfx", src = SEL4_SRC },
  mix = { label = "Mix", menu = "Mix", desc = "TK Bit Mix", file = "TK Bit Mix.jsfx", src = MIX_SRC },
  segments = { label = "Segments", menu = "Segments", desc = "TK Bit Segments", file = "TK Bit Segments.jsfx", src = SEG_SRC, first = true },
  follower = { label = "Follower", menu = "Envelope Follower", desc = "TK Bit Follower", file = "TK Bit Follower.jsfx", src = FOLLOWER_SRC },
  macro = { label = "Macro", menu = "Macro", desc = "TK Bit Macro", file = "TK Bit Macro.jsfx", src = MACRO_SRC },
  layermix = { label = "Layer", menu = "Layer", desc = "TK Bit Layer", file = "TK Bit Layer.jsfx", src = LAYER_SRC },
  splitin = { label = "Split", menu = "Split", desc = "TK Bit Split", file = "TK Bit Split.jsfx", src = SPLIT_SRC },
  selector = { label = "Selector", menu = "Selector", desc = "TK Bit Selector", file = "TK Bit Selector.jsfx",
    src = SELECT_SRC },
  padin = { label = "Pad", menu = "Pad", desc = "TK Bit Pad", file = "TK Bit Pad.jsfx", src = PAD_SRC },
  xyin = { label = "XY", menu = "XY", desc = "TK Bit XY", file = "TK Bit XY.jsfx", src = XY_SRC },
  stepseq = { label = "Bit Step Seq", menu = "Bit Step Seq", desc = "TK Bit Step Seq", file = "TK Bit Step Seq.jsfx",
    src = STEPSEQ_SRC },                         -- (a device, not in MODS.all; "steps" is the modulator)
  smpfilter = { label = "Filter", menu = "Filter", desc = "TK Bit Filter", file = "TK Bit Filter.jsfx", src = FILTER_SRC },
  notein = { label = "Note In", menu = "Note In", desc = "TK Bit Note In", file = "TK Bit Note In.jsfx", src = NOTEIN_SRC },
  notemerge = { label = "Note Merge", menu = "Note Merge", desc = "TK Bit Note Merge", file = "TK Bit Note Merge.jsfx",
    src = NOTEMERGE_SRC },
  eq = { label = "Bit EQ", menu = "Bit EQ", desc = "TK Bit EQ", file = "TK Bit EQ.jsfx", src = EQ_SRC },   -- (a device, not in MODS.all)
  notecho = { label = "Note Echo", menu = "Note Echo", desc = "TK Bit Note Echo", file = "TK Bit Note Echo.jsfx", src = ECHO_SRC },
  multinote = { label = "Multi-note", menu = "Multi-note", desc = "TK Bit Multi-note", file = "TK Bit Multi-note.jsfx", src = NFX_SRC.multi },
  strum = { label = "Strum", menu = "Strum", desc = "TK Bit Strum", file = "TK Bit Strum.jsfx", src = NFX_SRC.strum },
  notelatch = { label = "Note Latch", menu = "Note Latch", desc = "TK Bit Note Latch", file = "TK Bit Note Latch.jsfx", src = NFX_SRC.latch },
  notelength = { label = "Note Length", menu = "Note Length", desc = "TK Bit Note Length", file = "TK Bit Note Length.jsfx", src = NFX_SRC.length },
  arp = { label = "Arpeggiator", menu = "Arpeggiator", desc = "TK Bit Arpeggiator", file = "TK Bit Arpeggiator.jsfx", src = ARP_SRC },
  comp = { label = "Compressor", menu = "Compressor", desc = "TK Bit Compressor", file = "TK Bit Compressor.jsfx", src = COMP_SRC },
  lim = { label = "Limiter", menu = "Limiter", desc = "TK Bit Limiter", file = "TK Bit Limiter.jsfx", src = LIM_SRC },
  adsr = { label = "ADSR", menu = "ADSR", desc = "TK Bit ADSR", file = "TK Bit ADSR.jsfx", src = ADSR_SRC, first = true },
  midi = { label = "MIDI", menu = "MIDI", desc = "TK Bit MIDI", file = "TK Bit MIDI.jsfx", src = MIDI_SRC, first = true },
  keytrack = { label = "Keytrack+", menu = "Keytrack+", desc = "TK Bit Keytrack", file = "TK Bit Keytrack.jsfx",
    src = KEYTRACK_SRC, first = true },
  macro4 = { label = "Macro-4", menu = "Macro-4", desc = "TK Bit Macro-4", file = "TK Bit Macro-4.jsfx", src = MACRO4_SRC },
  macro8 = { label = "Macro-8", menu = "Macro-8", desc = "TK Bit Macro-8", file = "TK Bit Macro-8.jsfx",
    src = (MACRO4_SRC:gsub("Macro%-4", "Macro-8"):gsub("four knobs", "eight knobs")
      :gsub("slider5:bipolar", "slider5:mc5=0<0,1,0.001>Macro 5\nslider6:mc6=0<0,1,0.001>Macro 6\nslider7:mc7=0<0,1,0.001>Macro 7\n"
        .. "slider8:mc8=0<0,1,0.001>Macro 8\nslider9:bipolar")) },
  button = { label = "Button", menu = "Button", desc = "TK Bit Button", file = "TK Bit Button.jsfx", src = BUTTON_SRC },
  buttons = { label = "Buttons", menu = "Buttons", desc = "TK Bit Buttons", file = "TK Bit Buttons.jsfx", src = BUTTONS_SRC },
  -- a plug-in of any kind used as a modulator, its parameters as outputs (marked in the track, not
  -- found by its name: never in MODS.all)
  ext = { label = "Plug-in", menu = "Plug-in as modulator", desc = "", file = "" },
  -- between a modulator and one of its targets: the route's own curve (a hidden FX, M.remap_add)
  remap = { label = "Remap", menu = "Remap", desc = "TK Bit Remap", file = "TK Bit Remap.jsfx", src = [[
desc:TK Bit Remap
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): In (linked from a modulator) through
// a curve to Output, which a parameter is linked to. Audio passes through.
slider1:out=0<0,1,0.0001>Output
slider2:inp=0<0,1,0.0001>In
slider3:np=2<2,8,1>-Points
slider4:0<0,1,0.0001>-X1
slider5:1<0,1,0.0001>-X2
slider6:1<0,1,0.0001>-X3
slider7:1<0,1,0.0001>-X4
slider8:1<0,1,0.0001>-X5
slider9:1<0,1,0.0001>-X6
slider10:1<0,1,0.0001>-X7
slider11:1<0,1,0.0001>-X8
slider12:0<0,1,0.0001>-Y1
slider13:1<0,1,0.0001>-Y2
slider14:1<0,1,0.0001>-Y3
slider15:1<0,1,0.0001>-Y4
slider16:1<0,1,0.0001>-Y5
slider17:1<0,1,0.0001>-Y6
slider18:1<0,1,0.0001>-Y7
slider19:1<0,1,0.0001>-Y8
slider20:0<-1,1,0.0001>-Bend 1
slider21:0<-1,1,0.0001>-Bend 2
slider22:0<-1,1,0.0001>-Bend 3
slider23:0<-1,1,0.0001>-Bend 4
slider24:0<-1,1,0.0001>-Bend 5
slider25:0<-1,1,0.0001>-Bend 6
slider26:0<-1,1,0.0001>-Bend 7
options:no_meter

@block
// the points X1 Y1 .. (sliders 4.. and 12..), from point k to k + 1 bent by Bend k (sliders 20..)
x = max(0, min(1, inp));
n = max(2, min(8, floor(np + 0.5)));
k = 0;
while (k < n - 2 && x >= slider(5 + k)) ( k += 1; );
xa = slider(4 + k);  xb = slider(5 + k);  ya = slider(12 + k);  yb = slider(13 + k);
t = xb > xa ? max(0, min(1, (x - xa) / (xb - xa))) : 1;
bd = slider(20 + k);                                // (below 0: the same bend, mirrored)
t = bd >= 0 ? t ^ (8 ^ bd) : 1 - (1 - t) ^ (8 ^ -bd);
out = max(0, min(1, ya + (yb - ya) * t));
]] },
  -- the browser's live preview: plays a chord into the instrument after it (BR.pv_*), on its own track
  preview = { label = "Preview", menu = "Preview", desc = "TK Bit Preview", file = "TK Bit Preview.jsfx", src = [[
desc:TK Bit Preview
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit): every change of Trigger plays a broken
// chord (C3 E3 G3 C4) into the instrument after it. Only on the browser's preview track.
slider1:trig=0<0,1000,1>Trigger
slider2:vel=96<1,127,1>Velocity
options:no_meter

@init
last = trig;  pos = -1;

@block
trig != last ? (
  last = trig;
  i = 0;  loop(4, midisend(0, 0x80, N[i]);  i += 1; );
  N[0] = 60;  N[1] = 64;  N[2] = 67;  N[3] = 72;
  pos = 0;
);
pos >= 0 ? (
  i = 0;
  loop(4,
    t0 = floor(i * 0.18 * srate);  t1 = floor(1.6 * srate);
    t0 >= pos && t0 < pos + samplesblock ? midisend(t0 - pos, 0x90, N[i] | (floor(vel) << 8));
    t1 >= pos && t1 < pos + samplesblock ? midisend(t1 - pos, 0x80, N[i]);
    i += 1;
  );
  pos += samplesblock;
  pos > 1.7 * srate ? pos = -1;
);
]] },
  gsend = { label = "Global Send", menu = "Global Send", desc = "TK Bit Global Send", file = "TK Bit Global Send.jsfx", src = GSEND_SRC },
  grecv = { label = "Global", menu = "Global", desc = "TK Bit Global", file = "TK Bit Global.jsfx", src = GRECV_SRC },
}


local S = {
  guid = nil,              -- the selected card (FX GUID)
  track = nil, search = "", stress = false,
  dock_to = nil, close = false,
  names = {},              -- per FX GUID: { n = count, list = { {p, name, lower} } }
  filt = {},               -- the filtered list, with its key
  mods = {},               -- per FX GUID: { [param] = true } for modulated parameters
  scan_count = -1, scan_t = 0,
  menu_p = nil, drag = nil,
  txtc = {},               -- per FX GUID: { [param] = { value, text } }
  log = {},
  learn = nil,             -- { guid, page, slot, snap }: a remote slot waiting for a touched parameter
  rckey = {},              -- per FX GUID: the plugin's original name (the key in the remote file)
  rcpage = {},             -- per FX GUID: the page on show
  rcmod = {},              -- per FX GUID: the modulator (LFO GUID) whose page is on show
  rcres = {},              -- "guid|name" -> parameter index (or false), when the stored index moved
  rcmenu = nil,            -- the slot or page menu: { guid, page, slot, open }
  show_list = r.GetExtState("TK Bit Devices", "show_list") ~= "0",
  q = {},                  -- per FX GUID: the device's search text
  vr = {}, vl = {},        -- per FX GUID: remote controls pane shown, parameter list shown
  joker = {},              -- per FX GUID: the last touched parameter (Bitwig's knob above the list)
  touch_snap = "",         -- GetTouchedOrFocusedFX as last seen
  fmod = {},               -- per FX GUID: list shows only automated and modulated parameters
  auto = {},               -- per FX GUID: { [param] = true } for parameters with an envelope
  hist = {},               -- recent searches, newest first
  vm = {},                 -- per FX GUID: the modulators pane shown
  mexp = {},               -- per FX GUID: the modulator (GUID) whose editor is unfolded (">")
  hidden = {},             -- FX GUIDs the row does not show (Global Send / Global)
  fold = {},   -- per device GUID: folded to its strip (double-click on the name)
  lsel = {}, lopen = {},   -- per FX Layer GUID: the selected layer, the layer whose chain is open (0-based)
  pinmod = r.GetExtState("TK Bit Devices", "pin_mod") ~= "0",
  rbadge = r.GetExtState("TK Bit Devices", "route_badge") == "1",  -- (an option: the number of routes on a modulator tile)   -- modulated parameters on top of the list
  route_src = nil,         -- the modulator being routed: { track, lg, out, label } (across tracks)
  route = nil,             -- the LFO (GUID) whose routing button is on
  routes = {},             -- per LFO GUID: { { tgt = FX GUID, p = param } }
  lfo_owner = {},          -- per LFO GUID: the device it belongs to (it is hidden from the row)
  owned = {},              -- per device GUID: its LFOs, in chain order
}

local H, U, F, M, D = {}, {}, {}, {}, {}

---------------------------------------------------------------- helpers
function H.clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
function H.mods()
  local m = r.ImGui_GetKeyMods(ctx)
  return (m & r.ImGui_Mod_Shift()) ~= 0, (m & r.ImGui_Mod_Ctrl()) ~= 0, (m & r.ImGui_Mod_Alt()) ~= 0
end
-- notes: kept in S.log, and (but for the bookkeeping ones) shown for 6 s in the panel's head
-- line, so a refusal is never silent (no console: it would pop REAPER's console window up)
function H.say(s)
  S.log[#S.log + 1] = s
  if #S.log > 200 then table.remove(S.log, 1) end
  if not (s:find("^wrote ") or s:find("^relinked ") or s:find("^name image")) then
    S.msg, S.msg_t = s, r.time_precise()
  end
end
-- text cut to fit w pixels, with a dot. Cached: cutting a long name asks CalcTextSize once
-- per letter, which made the first proof cost ~115 us per knob (2026-11-25 report).
H.fitc, H.fitn = {}, 0
function H.fit(s, w)
  local key = w .. "|" .. s
  local hit = H.fitc[key]
  if hit then return hit end
  local out = ""
  if (r.ImGui_CalcTextSize(ctx, s)) <= w then
    out = s
  else
    for n = #s - 1, 1, -1 do
      local c = s:sub(1, n) .. "."
      if (r.ImGui_CalcTextSize(ctx, c)) <= w then out = c; break end
    end
  end
  if H.fitn > 4000 then H.fitc, H.fitn = {}, 0 end
  H.fitc[key], H.fitn = out, H.fitn + 1
  return out
end
-- deleting an FX mid-frame leaves the rest of the frame drawing an index that is gone
-- ("table index is nil" on LFO delete, 2026-11-25): such actions run after the frame
H.queue = {}
function H.later(fn) H.queue[#H.queue + 1] = fn end
-- the clipboard (Cut / Copy) shared with the Inspector's device menu: ExtState "clip" =
-- stamp|track GUID|device GUID|1 for a cut. Set here: written; set there (a new stamp): taken.
function H.clip_sync()
  if S.clip ~= S.clip_seen then
    S.clip_seen = S.clip
    S.clip_stamp = string.format("%.6f", r.time_precise())
    local c, v = S.clip, S.clip_stamp .. "|||"
    if c and r.ValidatePtr(c.tr, "MediaTrack*") then
      v = S.clip_stamp .. "|" .. r.GetTrackGUID(c.tr) .. "|" .. c.g .. "|" .. (c.cut and "1" or "0")
    end
    r.SetExtState("TK Bit Devices", "clip", v, false)
    return
  end
  local st, tg, g, cut = r.GetExtState("TK Bit Devices", "clip"):match("^([^|]*)|([^|]*)|([^|]*)|(%d?)$")
  if not st or st == "" or st == S.clip_stamp then return end
  S.clip_stamp = st
  local tr
  if tg ~= "" then
    local m = r.GetMasterTrack(0)
    if r.GetTrackGUID(m) == tg then tr = m end
    for k = 0, r.CountTracks(0) - 1 do
      local t = r.GetTrack(0, k)
      if r.GetTrackGUID(t) == tg then tr = t; break end
    end
  end
  S.clip = tr and g ~= "" and { tr = tr, g = g, cut = cut == "1" } or nil
  S.clip_seen = S.clip
end
function H.run_later()
  local q = H.queue
  H.queue = {}
  for _, fn in ipairs(q) do fn() end
end

---------------------------------------------------------------- FX
function F.track()
  local tr = r.GetSelectedTrack(0, 0)
  return tr
end
function F.index(tr, guid)
  if not guid then return nil end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if r.TrackFX_GetFXGUID(tr, i) == guid then return i end
  end
end
-- "VST3: Pro-Q 3 (FabFilter)" -> "Pro-Q 3"
S.namec, S.lfoc = {}, {}
function F.name(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return "" end
  local hit = S.namec[g]
  if hit then return hit end
  local _, n = r.TrackFX_GetFXName(tr, i, "")
  n = n:gsub("^%w+i?:%s*", ""):gsub("%s*%([^%(%)]*%)%s*$", "")
  S.namec[g] = n
  return n
end
-- which of our modulators FX i is ("lfo", "steps", ...), or nil
function F.mod_kind(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return nil end
  local c = S.lfoc[g]
  if c ~= nil then return c or nil end
  local _, ex = r.GetSetMediaTrackInfo_String(tr, M.extkey(g), "", false)
  if ex ~= "" then S.lfoc[g] = "ext"; return "ext" end
  local _, n = r.TrackFX_GetFXName(tr, i, "")
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
  local kind = false
  for _, k in ipairs(MODS.all) do
    local d = MODS[k].desc
    if n:sub(-#d) == d or (ok and id:find("/" .. MODS[k].file, 1, true)) or (ok and id:find("\\" .. MODS[k].file, 1, true))
      or (ok and id == MODS[k].file) then kind = k; break end
  end
  S.lfoc[g] = kind
  return kind or nil
end
function F.is_lfo(tr, i) return F.mod_kind(tr, i) ~= nil end      -- any of our modulators
function F.cfg(tr, i, p, key)
  local ok, v = r.TrackFX_GetNamedConfigParm(tr, i, "param." .. p .. "." .. key)
  return ok and tonumber(v) or nil
end
function F.set(tr, i, p, key, v)
  return r.TrackFX_SetNamedConfigParm(tr, i, "param." .. p .. "." .. key, tostring(v))
end
-- mod.baseline is in the parameter's own units (TrackFX_GetParam's min..max), not 0..1:
-- the second proof run (2026-11-25) on a JSFX "(%)" slider showed REAPER using ~0.009
-- where 0.931 was written as if normalized. These two convert, with the range cached.
S.rng = {}
function F.range(tr, i, p)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return 0, 1 end                 -- (an address gone stale this frame)
  local key = g .. p
  local c = S.rng[key]
  if not c then
    local _, mn, mx = r.TrackFX_GetParam(tr, i, p)
    c = { mn, mx > mn and mx or mn + 1 }
    S.rng[key] = c
  end
  return c[1], c[2]
end
function F.base_get(tr, i, p)
  local b = F.cfg(tr, i, p, "mod.baseline")
  if not b then return nil end
  local mn, mx = F.range(tr, i, p)
  return H.clamp((b - mn) / (mx - mn), 0, 1)
end
function F.base_set(tr, i, p, t)
  local mn, mx = F.range(tr, i, p)
  return F.set(tr, i, p, "mod.baseline", mn + t * (mx - mn))
end
-- the parameter names, asked once per FX (and again when the count changes)
function F.params(tr, i, guid)
  local n = r.TrackFX_GetNumParams(tr, i)
  local c = S.names[guid]
  if c and c.n == n then return c end
  c = { n = n, list = {} }
  for p = 0, n - 1 do
    local _, name = r.TrackFX_GetParamName(tr, i, p, "")
    c.list[#c.list + 1] = { p, name, name:lower() }
  end
  S.names[guid] = c
  return c
end
S.pidx = {}
function F.param_index_c(tr, i, want)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return nil end                  -- (an address gone stale this frame)
  local key = g .. want
  local hit = S.pidx[key]
  if hit == nil then hit = F.param_index(tr, i, want) or false; S.pidx[key] = hit end
  return hit or nil
end
function F.param_index(tr, i, want)
  for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
    local _, name = r.TrackFX_GetParamName(tr, i, p, "")
    if name == want then return p end
  end
end
-- which parameters are modulated, and the LFO link if there is one: on a track change, and
-- (at most once a second) when the project changed, not while a knob is held
function F.scan(tr, force)
  local cnt = r.GetProjectStateChangeCount(0)
  local now = r.time_precise()
  if not force and (cnt == S.scan_count or now - S.scan_t < 1 or S.drag) then return end
  S.scan_count, S.scan_t = cnt, now
  S.mods, S.namec, S.lfoc, S.pidx = {}, {}, {}, {}
  S.routes, S.lfo_owner, S.owned, S.hidden = {}, {}, {}, {}
  S.mtc = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local guid = r.TrackFX_GetFXGUID(tr, i)
    local set, aut = {}, {}
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      if r.GetFXEnvelope(tr, i, p, false) then aut[p] = true end
      if (F.cfg(tr, i, p, "mod.active") or 0) ~= 0 then
        set[p] = true
        if (F.cfg(tr, i, p, "plink.active") or 0) ~= 0 then
          local src = F.cfg(tr, i, p, "plink.effect") or -1
          if src >= 0 and src < r.TrackFX_GetCount(tr) and F.is_lfo(tr, src) then
            local lg = r.TrackFX_GetFXGUID(tr, src)
            S.routes[lg] = S.routes[lg] or {}
            table.insert(S.routes[lg], { tgt = guid, p = p, ord = i * 100000 + p, out = F.cfg(tr, i, p, "plink.param") })
          end
        end
      end
    end
    S.mods[guid] = set
    S.auto[guid] = aut
    if F.ccount(tr, i) then F.scan_maps(tr, i, set) end
  end
  S.nremap = 0
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if F.mod_kind(tr, i) == "remap" then
      local rg = r.TrackFX_GetFXGUID(tr, i)
      S.nremap = S.nremap + 1
      local li, lout = M.remap_src(tr, i)
      local lg = li and r.TrackFX_GetFXGUID(tr, li)
      if lg and lg ~= rg then
        local list = S.routes[lg] or {}
        for k = #list, 1, -1 do if list[k].tgt == rg then table.remove(list, k) end end
        for _, rt in ipairs(S.routes[rg] or {}) do list[#list + 1] = { tgt = rt.tgt, p = rt.p, remap = rg, ord = rt.ord, out = lout } end
        table.sort(list, function(u, v) return u.ord < v.ord end)
        S.routes[lg] = #list > 0 and list or nil
        S.routes[rg] = nil
      end
    end
  end
  -- every LFO belongs to a device: the one stored in the track, else its first target's
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local mk = F.mod_kind(tr, i)
    if mk == "gsend" or mk == "grecv" or mk == "remap" then
      S.hidden[r.TrackFX_GetFXGUID(tr, i)] = true
    elseif mk then
      local lg = r.TrackFX_GetFXGUID(tr, i)
      local _, owner = r.GetSetMediaTrackInfo_String(tr, M.key(lg), "", false)
      if owner ~= "TRACK" and (owner == "" or not (F.index(tr, owner) or F.find(tr, owner))) then
        owner = S.routes[lg] and S.routes[lg][1].tgt or nil
      end
      if owner and owner ~= lg then
        S.lfo_owner[lg] = owner
        S.owned[owner] = S.owned[owner] or {}
        table.insert(S.owned[owner], lg)
      end
    end
  end
end

-- a modulated parameter q of top-level container R that is a mapping of a plug-in's parameter
-- inside it (REAPER's container_map, one level per container): follow it down to that plug-in,
-- mark it modulated there and remember where its modulation really is (S.mtc)
function F.scan_maps(tr, R, set)
  for q in pairs(set) do
    local cur, cp, child, fp = R, q, nil, nil
    for _ = 1, 8 do
      local ok, fi = r.TrackFX_GetNamedConfigParm(tr, cur, "param." .. cp .. ".container_map.fx_index")
      local ok2, pp = r.TrackFX_GetNamedConfigParm(tr, cur, "param." .. cp .. ".container_map.fx_parm")
      fi, pp = ok and tonumber(fi), ok2 and tonumber(pp)
      if not fi or not pp or fi < 0 then break end
      local a = F.citem(tr, cur, fi)
      if not a then break end
      child, fp = a, pp
      if not F.ccount(tr, a) then break end
      cur, cp = a, pp
    end
    if child then
      local g = r.TrackFX_GetFXGUID(tr, child)
      if g then
        S.mods[g] = S.mods[g] or {}
        S.mods[g][fp] = true
        S.mtc[g .. ":" .. fp] = { r.TrackFX_GetFXGUID(tr, R), q }
      end
    end
  end
end
-- where the modulation of parameter p of FX i is: (i, p) itself, or for a plug-in inside a
-- container the top container's parameter it is mapped to
function F.mt(tr, i, p)
  if not i or i < 0x2000000 then return i, p end
  local g = r.TrackFX_GetFXGUID(tr, i)
  local e = g and S.mtc[g .. ":" .. p]
  if e then
    local R = F.index(tr, e[1])
    if R then return R, e[2] end
  end
  return i, p
end
-- where parameter p of FX a is really set: the top container's parameter it is mapped to (that
-- one drives it; setting the plug-in itself snaps back), else itself
function F.owner(tr, a, p)
  if a and a >= 0x2000000 then
    local R = F.root(tr, a)
    if R and R ~= a then
      local ok, q = r.TrackFX_GetNamedConfigParm(tr, R, "container_map.get." .. a .. "." .. p)
      q = ok and tonumber(q)
      if q and q >= 0 then return R, q end
    end
  end
  return a, p
end
-- the value as it plays now (0..1): for a parameter mapped up to its container, read there, where
-- the modulation is (the plug-in inside reports its own, unmodulated value)
function F.played(tr, a, p)
  local oa, op = F.owner(tr, a, p)
  return r.TrackFX_GetParamNormalized(tr, oa, op)
end
-- the normalized value (a modulated parameter: its baseline), and setting it, at its owner
function F.get_norm(tr, a, p)
  local oa, op = F.owner(tr, a, p)
  if (F.cfg(tr, oa, op, "mod.active") or 0) ~= 0 then
    local b = F.base_get(tr, oa, op)
    if b then return b end
  end
  return r.TrackFX_GetParamNormalized(tr, oa, op)
end
function F.set_norm(tr, a, p, v)
  local oa, op = F.owner(tr, a, p)
  if (F.cfg(tr, oa, op, "mod.active") or 0) ~= 0 then F.base_set(tr, oa, op, v)
  else r.TrackFX_SetParamNormalized(tr, oa, op, v) end
end

-- the top-level container that FX address a is in
function F.root(tr, a)
  for _ = 1, 16 do
    local ok, v = r.TrackFX_GetNamedConfigParm(tr, a, "parent_container")
    v = ok and tonumber(v)
    if not v then break end
    a = v
  end
  return a
end
-- map parameter p of plug-in a (inside a container) up to its top container: (R, its parameter)
function M.map_param(tr, a, p)
  local R = F.root(tr, a)
  if not R or R == a then return nil end
  local ok, q = r.TrackFX_GetNamedConfigParm(tr, R, "container_map.add." .. a .. "." .. p)
  q = ok and tonumber(q)
  if not q or q < 0 then return nil end
  return R, q
end

---------------------------------------------------------------- modulation
-- the JSFX goes into Effects/TK Theme Bit/, written again only when its text differs
function M.install(kind)
  local m = MODS[kind or "lfo"]
  local dir = r.GetResourcePath() .. "/Effects/TK Theme Bit"
  local path = dir .. "/" .. m.file
  local f = io.open(path, "rb")
  local cur = f and f:read("*a")
  if f then f:close() end
  if cur == m.src then return true end
  r.RecursiveCreateDirectory(dir, 0)
  f = io.open(path, "wb")
  if not f then return false end
  f:write(m.src)
  f:close()
  H.say("wrote " .. path)
  return true
end

S.out_cache = {}
function F.param_index_cached(tr, li)
  local g = r.TrackFX_GetFXGUID(tr, li)
  local c = S.out_cache[g]
  if not c then
    if F.mod_kind(tr, li) == "ext" then c = M.ext_outs(tr, g)[1] or 0   -- (a plug-in: its first output)
    else c = F.param_index(tr, li, "Output") or 0 end
    if not r.TrackFX_GetOffline(tr, li) then S.out_cache[g] = c end   -- (offline: it has no parameters to find)
  end
  return c
end

---------------------------------------------------------------- widgets (the inspector's)
function U.text_col(col, s)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), col)
  r.ImGui_Text(ctx, s)
  r.ImGui_PopStyleColor(ctx)
end

-- the header bar with the help, dock and close icons at its right end
function U.head(title)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x - 6, y, x + w + 6, y + 20, C.headbar)
  r.ImGui_PushFont(ctx, font_bold, 11)
  local tw, th = r.ImGui_CalcTextSize(ctx, title)
  r.ImGui_DrawList_AddText(dl, x + math.max(0, (w - 40 - tw) / 2), y + (20 - th) / 2, C.headtext, title)
  r.ImGui_PopFont(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x + w - 58, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##help", 16, 16) then S.helpwin = not S.helpwin end
  do                                              -- ?: the devices' Help, in a window of its own
    local gh = r.ImGui_IsItemHovered(ctx)
    local gc = S.helpwin and C.accent or (gh and C.text or C.dim)
    r.ImGui_DrawList_AddCircle(dl, x + w - 50, y + 10, 6.5, gc, 16, 1.3)
    r.ImGui_PushFont(ctx, font_bold, 10)
    local qw = r.ImGui_CalcTextSize(ctx, "?")
    r.ImGui_PopFont(ctx)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + w - 50 - qw / 2, y + 4, gc, "?")
    if gh then r.ImGui_SetTooltip(ctx, "Help: every device, the modulators, the containers") end
  end
  local docked = r.ImGui_IsWindowDocked(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x + w - 38, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##dock", 16, 16) then S.dock_to = docked and 0 or -1 end
  local hov = r.ImGui_IsItemHovered(ctx)
  local ic = hov and C.text or C.dim
  r.ImGui_DrawList_AddRect(dl, x + w - 35, y + 5, x + w - 25, y + 14, ic, 1)
  if docked then r.ImGui_DrawList_AddRectFilled(dl, x + w - 35, y + 11, x + w - 25, y + 14, C.accent) end
  if hov then
    r.ImGui_SetTooltip(ctx, docked and "Float the panel"
      or "Dock the panel (in REAPER's first docker; set that docker to the bottom for Bitwig's place)")
  end
  r.ImGui_SetCursorScreenPos(ctx, x + w - 19, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##close", 16, 16) then S.close = true end
  hov = r.ImGui_IsItemHovered(ctx)
  ic = hov and C.text or C.dim
  r.ImGui_DrawList_AddLine(dl, x + w - 15, y + 6, x + w - 8, y + 13, ic, 1.4)
  r.ImGui_DrawList_AddLine(dl, x + w - 8, y + 6, x + w - 15, y + 13, ic, 1.4)
  if hov then r.ImGui_SetTooltip(ctx, "Close the panel") end
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_Dummy(ctx, w, 22)
end

-- a key as Bitwig draws them: grey, orange when on
function U.key(id, text, on, w, h, tip)
  w, h = math.max(1, math.floor(w)), math.max(1, math.floor(h))   -- ImGui asserts on a 0 size
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, "##k" .. id, w, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local top, bot = C.key_top, C.key_bot
  if on then top, bot = C.on_top, C.on_bot end
  if hov and not on then top, bot = C.seg_hi, 0x333333FF end
  if act then top, bot = bot, top end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.key_edge, 3)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + 1, x + w - 1, y + h - 1, top, top, bot, bot)
  local ink = on and 0x141414FF or C.text
  if type(text) == "function" then
    text(dl, x + w / 2, y + h / 2, ink)
  else
    local tw, th = r.ImGui_CalcTextSize(ctx, text)
    r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + (h - th) / 2, ink, text)
  end
  if hov and tip then r.ImGui_SetTooltip(ctx, tip) end
  return hit
end

-- a knob: the orange arc is the base value, the blue ring runs from the base to the value
-- that plays now (when modulated), with a dot at its end
local A0, A1 = math.pi * 0.75, math.pi * 2.25
-- Bitwig's knob body: a soft sheen, light at the top fading to dark at the bottom (drawn as
-- horizontal lines; the rim drawn over the edge hides their steps)
local KB_TOP, KB_BOT = { 0x62, 0x62, 0x62 }, { 0x24, 0x24, 0x24 }
local KB_LTOP, KB_LBOT = { 0xF4, 0xF4, 0xF4 }, { 0xA6, 0xA6, 0xA6 }   -- the light ones
function U.knob_body(dl, cx, cy, rr, hov, light)
  -- smooth-edged circles stacked upwards, each a step lighter and smaller, all touching the top:
  -- Bitwig's sheen (light at the top), without the ragged edge of drawn lines
  local top, bot = KB_TOP, KB_BOT
  if light then top, bot = KB_LTOP, KB_LBOT end
  local add = hov and (light and 0x08 or 0x10) or 0
  local n = 6
  for k = 0, n - 1 do
    local t = k / (n - 1)
    local col = 0xFF
    for c = 1, 3 do
      local v = math.floor(bot[c] + (top[c] - bot[c]) * t + add)
      col = col | (math.min(255, v) << (32 - 8 * c))
    end
    local ri = rr * (1 - 0.42 * t)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy - (rr - ri) * 0.92, ri, col, 32)
  end
  r.ImGui_DrawList_AddCircle(dl, cx, cy, rr, C.k_edge, 32, 1.2)
end
function U.knob(dl, cx, cy, rad, base, cur, modded, hov, lo, hi, sty)
  -- Bitwig: a grey body with a dark rim, the value as an orange arc OUTSIDE the body, a white
  -- pointer; modulation: the swept range dim blue on the same ring, the value now bright blue.
  -- sty (optional): org = where the arc starts (a dB knob: at 0 dB, so 0 dB shows none), light =
  -- the light body with a dark pointer (Bitwig's volume knobs)
  if sty and sty.view then                       -- (its own scale: a dB knob with 0 dB at the top)
    base, cur = sty.view(base), sty.view(cur)
    if lo then lo, hi = sty.view(lo), sty.view(hi) end
  end
  local org = sty and sty.org or 0
  local light = sty and sty.light
  local ra = rad + 3
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, ra, A0, A1, 24)
  r.ImGui_DrawList_PathStroke(dl, C.k_track, 0, 2.5)
  local ab = A0 + (A1 - A0) * base
  local ao = A0 + (A1 - A0) * org
  if math.abs(base - org) > 0.002 then
    r.ImGui_DrawList_PathArcTo(dl, cx, cy, ra, math.min(ao, ab), math.max(ao, ab), 0)
    r.ImGui_DrawList_PathStroke(dl, C.accent, 0, 2.5)
  end
  if modded and lo then
    lo, hi = H.clamp(lo, 0, 1), H.clamp(hi, 0, 1)
    if hi - lo > 0.002 then
      r.ImGui_DrawList_PathArcTo(dl, cx, cy, ra, A0 + (A1 - A0) * lo, A0 + (A1 - A0) * hi, 0)
      r.ImGui_DrawList_PathStroke(dl, C.mod_dim, 0, 2.5)
    end
  end
  if sty and sty.tick then                       -- Bitwig's red mark at 0 dB
    local ta = A0 + (A1 - A0) * org
    r.ImGui_DrawList_AddLine(dl, cx + math.cos(ta) * (ra - 1.5), cy + math.sin(ta) * (ra - 1.5),
      cx + math.cos(ta) * (ra + 2), cy + math.sin(ta) * (ra + 2), 0xE0262EFF, 2)
  end
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, C.k_edge, 32)
  U.knob_body(dl, cx, cy - 0.5, rad - 1.2, hov, light)
  local ca, sa = math.cos(ab), math.sin(ab)
  r.ImGui_DrawList_AddLine(dl, cx + ca * rad * 0.25, cy + sa * rad * 0.25, cx + ca * (rad - 2), cy + sa * (rad - 2),
    light and 0x1A1A1AFF or C.text, 2)
  if modded then
    local ac = A0 + (A1 - A0) * cur
    if math.abs(ac - ab) > 0.01 then
      r.ImGui_DrawList_PathArcTo(dl, cx, cy, ra, math.min(ab, ac), math.max(ab, ac), 0)
      r.ImGui_DrawList_PathStroke(dl, C.mod, 0, 2.5)
    end
    r.ImGui_DrawList_AddCircleFilled(dl, cx + math.cos(ac) * ra, cy + math.sin(ac) * ra, 2.6, C.mod, 8)
  end
end

-- the FX's power and window icons
function U.power(dl, cx, cy, col)
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, 4.5, -math.pi * 0.3, math.pi * 1.3, 12)
  r.ImGui_DrawList_PathStroke(dl, col, 0, 1.5)
  r.ImGui_DrawList_AddLine(dl, cx, cy - 6, cx, cy - 1, col, 1.5)
end
function U.window(dl, cx, cy, col)
  r.ImGui_DrawList_AddRect(dl, cx - 5, cy - 4, cx + 5, cy + 4, col, 1, 0, 1.2)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 4, cx + 5, cy - 2, col)
end
function U.plus(dl, cx, cy, col)
  r.ImGui_DrawList_AddLine(dl, cx - 6, cy, cx + 6, cy, col, 2)
  r.ImGui_DrawList_AddLine(dl, cx, cy - 6, cx, cy + 6, col, 2)
end

---------------------------------------------------------------- JSON (what the remote file needs)
-- false in an array = an empty slot, written as null
local J = {}
function J.str(v)
  return '"' .. v:gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' elseif c == '\\' then return '\\\\' elseif c == '\n' then return '\\n' end
    return string.format('\\u%04x', c:byte())
  end) .. '"'
end
function J.enc(v, ind)
  ind = ind or ""
  local t = type(v)
  if v == nil or v == false then return "null" end
  if v == true then return "true" end
  if t == "number" then
    if v == math.floor(v) and math.abs(v) < 2 ^ 53 then return string.format("%d", v) end
    return string.format("%.6g", v)
  end
  if t == "string" then return J.str(v) end
  local inner = ind .. "  "
  local out = {}
  if #v > 0 then
    for k = 1, #v do out[k] = inner .. J.enc(v[k], inner) end
    return "[\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "]"
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = tostring(k) end
  if #keys == 0 then return "{}" end
  table.sort(keys)
  for n, k in ipairs(keys) do out[n] = inner .. J.str(k) .. ": " .. J.enc(v[k], inner) end
  return "{\n" .. table.concat(out, ",\n") .. "\n" .. ind .. "}"
end
function J.dec(s)
  local pos = 1
  local function ws() pos = s:find("[^ \t\r\n]", pos) or #s + 1 end
  local function str()
    local out, i = {}, pos + 1
    while true do
      local c = s:sub(i, i)
      if c == "" then error("json: open string") end
      if c == '"' then pos = i + 1; return table.concat(out) end
      if c == "\\" then
        local e = s:sub(i + 1, i + 1)
        if e == "u" then
          out[#out + 1] = utf8.char(tonumber(s:sub(i + 2, i + 5), 16) or 63)
          i = i + 6
        else
          out[#out + 1] = ({ b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" })[e] or e
          i = i + 2
        end
      else
        out[#out + 1] = c
        i = i + 1
      end
    end
  end
  local val
  function val()
    ws()
    local c = s:sub(pos, pos)
    if c == "{" then
      local t = {}
      pos = pos + 1
      ws()
      if s:sub(pos, pos) == "}" then pos = pos + 1; return t end
      while true do
        ws()
        local k = str()
        ws()
        pos = pos + 1                       -- the colon
        t[k] = val()
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == "}" then return t end
        if d ~= "," then error("json: , or } expected at " .. pos) end
      end
    elseif c == "[" then
      local t, n = {}, 0
      pos = pos + 1
      ws()
      if s:sub(pos, pos) == "]" then pos = pos + 1; return t end
      while true do
        n = n + 1
        local v = val()
        if v == nil then v = false end
        t[n] = v
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == "]" then return t end
        if d ~= "," then error("json: , or ] expected at " .. pos) end
      end
    elseif c == '"' then
      return str()
    elseif s:find("^true", pos) then pos = pos + 4; return true
    elseif s:find("^false", pos) then pos = pos + 5; return false
    elseif s:find("^null", pos) then pos = pos + 4; return nil
    end
    local num = s:match("^-?[%d%.eE%+%-]+", pos)
    if not num then error("json: bad value at " .. pos) end
    pos = pos + #num
    return tonumber(num)
  end
  return val()
end

---------------------------------------------------------------- remote controls
-- Pages of 8 knobs per PLUGIN (keyed by its original name, so a renamed FX and every other
-- instance share them), kept in Data/TK Theme Bit/remote_controls.json:
--   { "version": 1, "plugins": { "<original name>": { "pages": [ { "name": "Page 1",
--     "slots": [ { "p": 3, "n": "Frequency" }, null, ... 8 ] } ] } } }
-- A slot holds the parameter's index AND name: when a plugin update moves the index, the
-- name finds it again.
local RC = { file = r.GetResourcePath() .. "/Data/TK Theme Bit/remote_controls.json" }
function RC.load()
  local d
  local f = io.open(RC.file, "rb")
  if f then
    local text = f:read("*a")
    f:close()
    local ok, v = pcall(J.dec, text)
    if ok and type(v) == "table" then d = v else H.say("could not read " .. RC.file .. ": " .. tostring(v)) end
  end
  d = d or {}
  d.version = d.version or 1
  d.plugins = d.plugins or {}
  RC.data = d
end
function RC.save()
  r.RecursiveCreateDirectory(RC.file:match("^(.*)/"), 0)
  local f = io.open(RC.file, "wb")
  if not f then H.say("could not write " .. RC.file); return end
  f:write(J.enc(RC.data), "\n")
  f:close()
  S.rcres = {}
end
---------------------------------------------------------------- modulator presets
-- A modulator as set (its kind and every parameter by name, but its output), saved under a name
-- in Data/TK Theme Bit/mod_presets.json: { "version": 1, "presets": [ { "name", "kind",
-- "values": { "<parameter name>": value } } ] }. They show in the "+" of the modulators.
local MP = { file = r.GetResourcePath() .. "/Data/TK Theme Bit/mod_presets.json" }
function MP.load()
  if MP.data then return MP.data end
  local d
  local f = io.open(MP.file, "rb")
  if f then
    local text = f:read("*a")
    f:close()
    local ok, v = pcall(J.dec, text)
    if ok and type(v) == "table" then d = v else H.say("could not read " .. MP.file .. ": " .. tostring(v)) end
  end
  d = d or {}
  d.version = d.version or 1
  d.presets = d.presets or {}
  MP.data = d
  return d
end
function MP.save()
  r.RecursiveCreateDirectory(MP.file:match("^(.*)/"), 0)
  local f = io.open(MP.file, "wb")
  if not f then H.say("could not write " .. MP.file); return end
  f:write(J.enc(MP.data), "\n")
  f:close()
end
local MP_SKIP = { Wet = true, Bypass = true, Delta = true, Output = true }
-- a plug-in as modulator: its whole state, as REAPER keeps it in the track's FX chain (the li-th FX of
-- it), without what belongs to this project: its id, modulation and automation
function MP.state(tr, li)
  local ok, chunk = r.GetTrackStateChunk(tr, "", false)
  local body = ok and M.chunk_fxchain(chunk)
  if not body then return nil end
  local out, n, depth, skip = {}, -1, 0, nil
  for line in body:gmatch("[^\r\n]+") do
    local t = line:match("^%s*(.-)%s*$")
    if depth == 0 and t:match("^BYPASS") then n = n + 1 end
    if t:sub(1, 1) == "<" then
      if not skip and depth == 0 and (t:match("^<PROGRAMENV") or t:match("^<PARMENV")) then skip = depth end
      depth = depth + 1
    end
    if n == li and not skip and not (depth == 0 and t:match("^FXID")) then out[#out + 1] = line end
    if t == ">" then
      depth = depth - 1
      if skip and depth == skip then skip = nil end
    end
    if n > li then break end
  end
  return #out > 0 and table.concat(out, "\n") .. "\n" or nil
end
-- such a state as a new FX at the end of the track (by a chain file for a moment); returns its index
function MP.from_state(tr, body)
  local dir, name = r.GetResourcePath() .. "/FXChains", "TK Bit modulator preset.RfxChain"
  r.RecursiveCreateDirectory(dir, 0)
  local path = dir .. "/" .. name
  if r.file_exists(path) then os.remove(path) end
  local f = io.open(path, "wb")
  if not f then H.say("could not write " .. path); return nil end
  f:write(body)
  f:close()
  local n0 = r.TrackFX_GetCount(tr)
  r.TrackFX_AddByName(tr, name, false, -1)
  os.remove(path)
  return r.TrackFX_GetCount(tr) == n0 + 1 and n0 or nil
end
-- the modulator li's settings as a preset named name (a preset of that name and kind is replaced)
function MP.store(tr, li, kind, name)
  local d = MP.load()
  local out = F.param_index_cached(tr, li)
  local vals = {}
  local state, outs
  if kind == "ext" then
    state = MP.state(tr, li)
    if not state then H.say("could not read the plug-in's state: preset not saved"); return end
    outs = M.ext_outs(tr, r.TrackFX_GetFXGUID(tr, li))
  end
  for p = 0, kind == "ext" and -1 or r.TrackFX_GetNumParams(tr, li) - 1 do
    local _, pn = r.TrackFX_GetParamName(tr, li, p, "")
    if p ~= out and pn ~= "" and not MP_SKIP[pn] then vals[pn] = r.TrackFX_GetParam(tr, li, p) end
  end
  local bips
  if M.bip_multi(tr, li) then                         -- (per output, as 1 / 0)
    bips = {}
    for p = 0, math.min(r.TrackFX_GetNumParams(tr, li), 2000) - 1 do
      local _, v = r.GetSetMediaTrackInfo_String(tr, M.bip_key(r.TrackFX_GetFXGUID(tr, li), p), "", false)
      if v ~= "" then bips[tostring(p)] = tonumber(v) end
    end
    if not next(bips) then bips = nil end
  end
  for k = #d.presets, 1, -1 do
    if d.presets[k].name == name and d.presets[k].kind == kind then table.remove(d.presets, k) end
  end
  d.presets[#d.presets + 1] = { name = name, kind = kind, values = vals, state = state, outs = outs, plug = state and F.name(tr, li) or nil, bips = bips }
  table.sort(d.presets, function(a, b) return a.name:lower() < b.name:lower() end)
  MP.save()
  H.say("modulator preset saved: " .. name)
end
-- a new modulator of the preset's kind on owner, set as the preset says; returns its index
function MP.put_bips(tr, li, pr)
  local g = r.TrackFX_GetFXGUID(tr, li)
  for p, v in pairs(type(pr.bips) == "table" and pr.bips or {}) do
    if tonumber(p) then r.GetSetMediaTrackInfo_String(tr, M.bip_key(g, math.floor(tonumber(p))), v == 1 and "1" or "0", true) end
  end
end
function MP.add(tr, owner, pr)
  if pr.kind == "ext" and type(pr.state) == "string" then
    r.Undo_BeginBlock2(0)
    local li = MP.from_state(tr, pr.state)
    if li then
      local g = r.TrackFX_GetFXGUID(tr, li)
      local outs = {}
      for _, p in ipairs(pr.outs or {}) do outs[#outs + 1] = math.floor(p) end
      M.ext_set_outs(tr, g, outs)
      MP.put_bips(tr, li, pr)
      r.TrackFX_SetNamedConfigParm(tr, li, "renamed_name", pr.name)   -- (the preset's name on its tile)
      S.namec[g] = nil
      r.GetSetMediaTrackInfo_String(tr, M.key(g), owner, true)
      r.TrackFX_Show(tr, li, 2)
      S.vm[owner] = true
    else
      H.say("could not add " .. tostring(pr.plug or pr.name) .. " (is the plug-in installed?)")
    end
    r.Undo_EndBlock2(0, "Devices: modulator preset " .. pr.name, -1)
    F.scan(tr, true)
    return li
  end
  if not MODS[pr.kind] or pr.kind == "ext" then H.say("unknown modulator kind in the preset: " .. tostring(pr.kind)); return end
  local li = M.add_mod(tr, owner, pr.kind)
  if not li then return end
  MP.apply(tr, li, pr)
  return li
end
-- preset pr on our modulator li of the same kind: its settings, its name on the tile (Alain:
-- the name becomes the preset's); the modulator stays, so its routes stay too
-- a kind's own settings (as a new one has them), from its JSFX's sliders: { [name] = default }
function MP.defaults(kind)
  MP.defc = MP.defc or {}
  if MP.defc[kind] then return MP.defc[kind] end
  local out = {}
  for line in ((MODS[kind] and MODS[kind].src) or ""):gmatch("[^\r\n]+") do
    local def, name = line:match("^slider%d+:([^<]*)<[^>]*>(.*)$")
    local v = def and tonumber(def:match("=%s*(%S+)%s*$") or def)
    if v and name ~= "" then out[(name:gsub("^%-", ""))] = v end
  end
  MP.defc[kind] = out
  return out
end
-- pr.default: back to the kind's own settings and name
function MP.apply(tr, li, pr)
  r.Undo_BeginBlock2(0)
  local out = F.param_index_cached(tr, li)
  local defs = pr.default and MP.defaults(pr.kind)
  for p = 0, r.TrackFX_GetNumParams(tr, li) - 1 do
    local _, pn = r.TrackFX_GetParamName(tr, li, p, "")
    local v
    if defs then v = defs[(pn:gsub("^%-", ""))] else v = pr.values and pr.values[pn] end
    if p ~= out and type(v) == "number" then r.TrackFX_SetParam(tr, li, p, v) end
  end
  local g = r.TrackFX_GetFXGUID(tr, li)
  -- Bipolar per output (Macro-4/8, Select-4): the preset's own, the others back to unset
  if g and M.bip_multi(tr, li) then
    for p = 0, math.min(r.TrackFX_GetNumParams(tr, li), 2000) - 1 do
      local k = M.bip_key(g, p)
      local _, v = r.GetSetMediaTrackInfo_String(tr, k, "", false)
      if v ~= "" then r.GetSetMediaTrackInfo_String(tr, k, "", true) end
    end
  end
  MP.put_bips(tr, li, pr)
  -- the routes follow the new Bipolar (their offset), as a click on +- does
  if g then
    if M.bip_multi(tr, li) then
      local seen = {}
      for _, rt in ipairs(S.routes[g] or {}) do
        if rt.out and not seen[rt.out] then
          seen[rt.out] = true
          M.set_bipolar(tr, g, M.bipolar(tr, li, rt.out), rt.out)
        end
      end
    else
      M.set_bipolar(tr, g, M.bipolar(tr, li))
    end
  end
  r.TrackFX_SetNamedConfigParm(tr, li, "renamed_name", pr.default and "" or pr.name)
  if g then S.namec[g] = nil end
  r.Undo_EndBlock2(0, "Devices: modulator preset " .. pr.name, -1)
end
-- the presets of one kind of modulator (sorted by name, as kept)
function MP.of_kind(kind)
  local out = {}
  for _, pr in ipairs(MP.load().presets) do if pr.kind == kind then out[#out + 1] = pr end end
  return out
end
-- a modulator's name: its own (a preset's, or REAPER's rename) else the kind's
function MP.title(tr, li, kind)
  if kind == "ext" then return F.name(tr, li) end
  local ok, rn = r.TrackFX_GetNamedConfigParm(tr, li, "renamed_name")
  if ok and rn and rn ~= "" then return rn end
  return MODS[kind] and MODS[kind].label or kind
end
-- curve presets (Alain): one file every curve editor shares, Data/TK Theme Bit/curves.json:
--   { "version": 1, "curves": [ { "name": "...", "pts": [ { "x": 0, "y": 0, "b": 0 }, ... ],
--     "ls": 0.2, "le": 0.55 } ] }
-- x and y 0..1, x rising, the first point at x 0 and the last at x 1; b the bend of the line to the
-- next point, -1..1 (t ^ 8^b, as Segments' and Remap's JSFX); ls/le the loop (left out: no loop).
-- An editor takes the curves with no more points than it has (Segments 16, Remap 8).
local CV = { file = r.GetResourcePath() .. "/Data/TK Theme Bit/curves.json" }
function CV.load()
  if CV.data then return CV.data end
  local d
  local f = io.open(CV.file, "rb")
  if f then
    local text = f:read("*a")
    f:close()
    local ok, v = pcall(J.dec, text)
    if ok and type(v) == "table" then d = v else H.say("could not read " .. CV.file .. ": " .. tostring(v)) end
  end
  d = d or {}
  d.version = d.version or 1
  d.curves = d.curves or {}
  CV.data = d
  return d
end
function CV.save()
  r.RecursiveCreateDirectory(CV.file:match("^(.*)/"), 0)
  local f = io.open(CV.file, "wb")
  if not f then H.say("could not write " .. CV.file); return end
  f:write(J.enc(CV.data), "\n")
  f:close()
end
-- a clean copy of points (a file's may lack b, or be out of order)
function CV.copy(pts)
  local out = {}
  for k, e in ipairs(pts or {}) do
    out[k] = { x = H.clamp(tonumber(e.x) or 0, 0, 1), y = H.clamp(tonumber(e.y) or 0, 0, 1), b = H.clamp(tonumber(e.b) or 0, -1, 1), n = k }
  end
  -- (stable: points on the same x, a step, keep their order)
  table.sort(out, function(a, b) if a.x ~= b.x then return a.x < b.x end return a.n < b.n end)
  for _, e in ipairs(out) do e.n = nil end
  if out[1] then out[1].x = 0; out[#out].x = 1; out[#out].b = 0 end
  return out
end
-- the ready shapes then your own, those with at most maxn points; { name, pts, ls, le, factory }
function CV.list(maxn, factory)
  local out = {}
  for _, sh in ipairs(factory or {}) do
    if #sh[2] <= maxn then out[#out + 1] = { name = sh[1], pts = sh[2], ls = sh[3], le = sh[4], factory = true } end
  end
  for _, c in ipairs(CV.load().curves) do
    if type(c.name) == "string" and type(c.pts) == "table" and #c.pts >= 2 and #c.pts <= maxn then out[#out + 1] = c end
  end
  return out
end
-- the curve these points are (nil: none of them); pref: the name taken last, first when it is the
-- same shape (a curve of your own can be a ready shape's copy)
function CV.find(list, pts, ls, le, pref)
  local function near(a, b) return math.abs((a or 0) - (b or 0)) < 0.002 end
  local order = {}
  for k, c in ipairs(list) do if c.name == pref then table.insert(order, 1, k) else order[#order + 1] = k end end
  for _, k in ipairs(order) do
    local c = list[k]
    local same = #c.pts == #pts
    for i = 1, #pts do
      if not same then break end
      local a, b = c.pts[i], pts[i]
      same = near(a.x, b.x) and near(a.y, b.y) and (i == #pts or near(a.b, b.b))
    end
    if same and ls and c.ls and not (near(c.ls, ls) and near(c.le, le)) then same = false end
    if same then return k end
  end
end
function CV.named(name)
  for k, c in ipairs(CV.load().curves) do if c.name == name then return k, c end end
end
-- store these points as name (the same name: it replaces it); false when the name is not allowed
function CV.store(name, pts, ls, le, factory)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return false end
  for _, sh in ipairs(factory or {}) do
    if sh[1]:lower() == name:lower() then H.say(name .. " is a ready shape: give it another name"); return false end
  end
  local c = { name = name, pts = CV.copy(pts) }
  if ls and le and le - ls > 0.001 then c.ls, c.le = ls, le end
  local d = CV.load()
  local k = CV.named(name)
  if k then d.curves[k] = c else d.curves[#d.curves + 1] = c end
  table.sort(d.curves, function(a, b) return a.name:lower() < b.name:lower() end)
  CV.save()
  return true
end
function CV.rename(c, name, factory)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" or name == c.name then return end
  local k = CV.named(name)
  if k then H.say("There is a curve " .. name .. " already"); return end
  for _, sh in ipairs(factory or {}) do
    if sh[1]:lower() == name:lower() then H.say(name .. " is a ready shape: give it another name"); return end
  end
  c.name = name
  table.sort(CV.load().curves, function(a, b) return a.name:lower() < b.name:lower() end)
  CV.save()
end
function CV.delete(c)
  local d = CV.load()
  for k, e in ipairs(d.curves) do if e == c then table.remove(d.curves, k); CV.save(); return end end
end
-- the presets in the "+" menu (click: add; right-click: rename, delete) and their editing popups;
-- onadd(preset) adds one
function D.mp_items(onadd)
  local d = MP.load()
  if #d.presets == 0 then return end
  r.ImGui_Separator(ctx)
  U.text_col(C.dim, "PRESETS")
  for k, pr in ipairs(d.presets) do
    if r.ImGui_MenuItem(ctx, pr.name .. "##mp" .. k, pr.plug or (MODS[pr.kind] and MODS[pr.kind].menu) or pr.kind) then onadd(pr) end
    if r.ImGui_IsItemClicked(ctx, 1) then S.mpedit = { k = k, buf = pr.name }; r.ImGui_OpenPopup(ctx, "##mpedit") end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Click: add this modulator\nRight-click: rename, delete") end
  end
  if r.ImGui_BeginPopup(ctx, "##mpedit") then
    local e = S.mpedit
    local pr = e and d.presets[e.k]
    if pr then
      U.text_col(C.dim, "Rename")
      r.ImGui_SetNextItemWidth(ctx, 180)
      if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
      local chg, buf = r.ImGui_InputText(ctx, "##mpname", e.buf)
      if chg then e.buf = buf end
      if (r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false)) and e.buf ~= "" then
        MP.rename(pr, e.buf)
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Delete " .. pr.name) then
        table.remove(d.presets, e.k)
        MP.save()
        S.mpedit = nil
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

function RC.key(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return "" end                   -- (an address gone stale this frame)
  local k = S.rckey[g]
  if k then return k end
  if M.ct_kind(tr, g) then                      -- a container, at any depth (Bitwig: its own remote controls)
    S.rckey[g] = "CT:" .. g
    return S.rckey[g]
  end
  local ok, n = r.TrackFX_GetNamedConfigParm(tr, i, "original_name")
  if not ok or n == "" then n = select(2, r.TrackFX_GetFXName(tr, i, "")) end
  S.rckey[g] = n
  return n
end
function RC.plugin(tr, i, make)
  local k = RC.key(tr, i)
  local pl = RC.data.plugins[k]
  if not pl and make then
    pl = { pages = {} }
    RC.data.plugins[k] = pl
  end
  return pl
end
function RC.new_page(pl)
  local pg = { name = "Page " .. (#pl.pages + 1), slots = {} }
  for k = 1, 8 do pg.slots[k] = false end
  pl.pages[#pl.pages + 1] = pg
  return #pl.pages
end
function RC.cur(guid, pl)
  local n = pl and #pl.pages or 0
  local c = math.max(1, math.min(S.rcpage[guid] or 1, n))
  S.rcpage[guid] = c
  return c
end
-- the slot's parameter index now: the stored one while its name still matches, else by name
function RC.resolve(tr, i, guid, slot)
  if not slot then return nil end
  local c = F.params(tr, i, guid)
  local e = c.list[(slot.p or -1) + 1]
  if e and e[2] == slot.n then return slot.p end
  local key = guid .. "|" .. tostring(slot.n)
  local hit = S.rcres[key]
  if hit == nil then
    hit = false
    for _, e2 in ipairs(c.list) do
      if e2[2] == slot.n then hit = e2[1]; break end
    end
    S.rcres[key] = hit
  end
  return hit or nil
end
function RC.assign(tr, i, page, k, p)
  local pl = RC.plugin(tr, i, true)
  if #pl.pages == 0 then RC.new_page(pl) end
  page = math.max(1, math.min(page, #pl.pages))
  local name = select(2, r.TrackFX_GetParamName(tr, i, p, ""))
  pl.pages[page].slots[k] = { p = p, n = name }
  RC.save()
  return page
end
-- a parameter onto the first free slot of the page on show (a new page when it is full)
function RC.add(tr, i, guid, p)
  local pl = RC.plugin(tr, i, true)
  if #pl.pages == 0 then RC.new_page(pl) end
  local page = RC.cur(guid, pl)
  for k = 1, 8 do
    if not pl.pages[page].slots[k] then RC.assign(tr, i, page, k, p); return end
  end
  page = RC.new_page(pl)
  S.rcpage[guid] = page
  RC.assign(tr, i, page, 1, p)
end
-- the page filled with the next 8 parameters that are on no page yet
-- the plug-in's parameter groups, as many plug-ins name them: "VCF1:Cutoff", "VCC:Voices" (a
-- prefix before ':'), else a shared first word ("Filter 1 Cutoff", "Env1 Attack") when that
-- gives at least 3 groups of 2 or more. Returns { { name, { {p, name, label} ... } } ... } in
-- the plug-in's order, or nil when there are no groups to speak of.
local SKIP = { Bypass = true, Wet = true, Delta = true }
-- Bitwig's instrument pages by kind: from words in the parameter's name
local CATS = { "OSC1", "OSC2", "OSC3", "OSC4", "OSC", "MIX", "FILTER", "FILTER/EG", "AMP", "Envelope", "LFO", "FX", "Common" }
local function has(n, words)
  for _, w in ipairs(words) do if n:find(w) then return true end end
  return false
end
function RC.category(name)
  local n = " " .. name:lower():gsub("[_%-:/]", " ") .. " "
  local num = n:match("osc%a*%s*(%d)") or n:match("vco%s*(%d)")
  local env = has(n, { "attack", "decay", "sustain", "release", "%f[%a]env", "%f[%a]eg%f[%A]", "adsr", "%f[%a]hold%f[%A]" })
  local filt = has(n, { "filter", "cutoff", "%f[%a]cut%f[%A]", "reso", "%f[%a]res%f[%A]", "vcf", "%f[%a]q%f[%A]",
    "%f[%a][hlb]pf%f[%A]", "%f[%a]hp%f[%A]", "%f[%a]lp%f[%A]" })
  local amp = has(n, { "%f[%a]amp", "vca", "volume", "%f[%a]vol%f[%A]", "%f[%a]gain%f[%A]", "%f[%a]level%f[%A]", "velocity" })
  if filt and env then return "FILTER/EG" end
  if amp and env then return "AMP" end                     -- the amp envelope goes with AMP
  if num and has(n, { "osc", "vco" }) then return "OSC" .. num end
  if has(n, { "osc", "vco", "wave", "pitch", "tune", "detune", "semi", "%f[%a]fine%f[%A]", "unison", "%f[%a]sub%f[%A]",
    "noise", "pulse", "%f[%a]pw%f[%A]", "%f[%a]saw", "square", "%f[%a]sine", "%f[%a]tri%f[%A]", "%f[%a]glide", "porta" }) then
    return "OSC"
  end
  if filt then return "FILTER" end
  if env then return "Envelope" end
  if amp then return "AMP" end
  if has(n, { "lfo", "%f[%a]rate%f[%A]", "depth", "%f[%a]speed%f[%A]" }) then return "LFO" end
  if has(n, { "%f[%a]mix%f[%A]", "%f[%a]wet%f[%A]", "%f[%a]dry%f[%A]", "balance", "blend" }) then return "MIX" end
  if has(n, { "reverb", "delay", "chorus", "phaser", "flanger", "distort", "%f[%a]drive", "%f[%a]fx%f[%A]" }) then return "FX" end
  return "Common"
end
function RC.groups(tr, i, guid)
  local c = F.params(tr, i, guid)
  local function collect(split)
    local order, by, used = {}, {}, 0
    for _, e in ipairs(c.list) do
      if not SKIP[e[2]] then
        local g, rest = split(e[2])
        if g and rest and rest ~= "" then
          if not by[g] then by[g] = {}; order[#order + 1] = g end
          local t = by[g]
          t[#t + 1] = { e[1], e[2], rest }
          used = used + 1
        end
      end
    end
    local big = 0
    for _, g in ipairs(order) do if #by[g] >= 2 then big = big + 1 end end
    return order, by, used, big
  end
  -- 1: a prefix before ':'
  local order, by, used, big = collect(function(n) return n:match("^%s*([^:]+):%s*(.+)$") end)
  if big < 2 or used < #c.list / 2 then
    -- 2: the kind of control (OSC1, FILTER, AMP, Envelope ...), in Bitwig's order
    order, by, used = collect(function(n) return RC.category(n), (n:gsub("^%s*[^:]+:%s*", "")) end)
    local kinds = 0
    for _, g in ipairs(order) do if g ~= "Common" and #by[g] >= 2 then kinds = kinds + 1 end end
    if kinds >= 2 then
      -- a kind with one parameter joins Common (no near-empty pages)
      local common = by.Common or {}
      local keep = {}
      for _, g in ipairs(order) do
        if g ~= "Common" and #by[g] < 2 then
          for _, e in ipairs(by[g]) do common[#common + 1] = e end
        elseif g ~= "Common" then
          keep[#keep + 1] = g
        end
      end
      local rank = {}
      for k, g in ipairs(CATS) do rank[g] = k end
      table.sort(keep, function(a, b) return (rank[a] or 99) < (rank[b] or 99) end)
      local out = {}
      for _, g in ipairs(keep) do out[#out + 1] = { g, by[g] } end
      if #common > 0 then out[#out + 1] = { "Common", common } end
      return out
    end
    -- 3: the first word
    order, by, used, big = collect(function(n)
      local g, rest = n:match("^%s*(%S+%s+%d+)%s+(.+)$")     -- "Osc 1 Level": the group is "Osc 1"
      if g then return g, rest end
      return n:match("^%s*(%S+)%s+(.+)$")
    end)
    if big < 3 or used < #c.list / 2 then return nil end
  end
  local out = {}
  for _, g in ipairs(order) do
    if #by[g] >= 2 then out[#out + 1] = { g, by[g] } end
  end
  return out
end

-- pages from the groups: 8 per page, named after the group ("VCF1", "VCF1 2", ...), the knobs
-- labelled without the prefix. Groups that already have a page (same name) are left alone.
-- Returns the number of pages made.
function RC.autopages(tr, i, guid)
  local groups = RC.groups(tr, i, guid)
  if not groups then return 0 end
  local pl = RC.plugin(tr, i, true)
  local have = {}
  for _, pg in ipairs(pl.pages) do have[pg.name] = true end
  local made = 0
  for _, gr in ipairs(groups) do
    local list = gr[2]
    for start = 1, #list, 8 do
      local name = gr[1] .. (start > 1 and (" " .. ((start - 1) // 8 + 1)) or "")
      if not have[name] and #pl.pages < 64 then
        local pg = { name = name, slots = {} }
        for k = 1, 8 do
          local e = list[start + k - 1]
          pg.slots[k] = e and { p = e[1], n = e[2], label = e[3] } or false
        end
        pl.pages[#pl.pages + 1] = pg
        have[name] = true
        made = made + 1
      end
    end
  end
  if made > 0 then RC.save() end
  return made
end

function RC.fill(tr, i, guid, page)
  local pl = RC.plugin(tr, i, true)
  if #pl.pages == 0 then page = RC.new_page(pl) end
  local used = {}
  for _, pg in ipairs(pl.pages) do
    for k = 1, 8 do
      local sl = pg.slots[k]
      if sl then used[sl.n] = true end
    end
  end
  local c = F.params(tr, i, guid)
  local slots = pl.pages[page].slots
  local at = 1
  for _, e in ipairs(c.list) do
    while at <= 8 and slots[at] do at = at + 1 end
    if at > 8 then break end
    local n = e[2]
    if not used[n] and n ~= "Bypass" and n ~= "Wet" and n ~= "Delta" then
      slots[at] = { p = e[1], n = n }
      used[n] = true
    end
  end
  RC.save()
end

-- learning: a remote slot waits for a parameter touched in the plugin's own window (or a click
-- on a knob in the parameter list); then the next empty slot of that page waits
function RC.touch()
  if r.GetTouchedOrFocusedFX then
    local ok, ti, ii, _, fx, pa = r.GetTouchedOrFocusedFX(0)
    if ok then return ti, ii, fx, pa end
    return nil
  end
  local ok, tn, fx, pa = r.GetLastTouchedFX()      -- older REAPER: tracknumber 1-based, 0 = master
  if ok then return tn - 1, (fx >> 16) > 0 and 0 or -1, fx & 0xFFFF, pa end
end
function RC.snap()
  local a, b, c, d = RC.touch()
  return tostring(a) .. "," .. tostring(b) .. "," .. tostring(c) .. "," .. tostring(d)
end
function RC.learn(guid, page, k)
  S.learn = { guid = guid, page = page, slot = k, snap = RC.snap(), ct = S.ctc[guid] and true or nil }
  S.guid = guid
end
-- a container's slot is learning and parameter p of plug-in i inside it was clicked or touched:
-- map it to the container (REAPER's container_map) and put that on the slot
function D.learn_hit(tr, i, p)
  local L = S.learn
  if not L or not L.ct or not i or i < 0x2000000 then return false end
  local R = F.at(tr, L.guid)
  local ig = r.TrackFX_GetFXGUID(tr, i)
  if not R or not ig or not M.inside(tr, ig, L.guid) then return false end
  -- mapped to the learning container itself (through every level under it), at any depth: a
  -- nested container's remote knob is a parameter of that container, not of the top one
  local ok, q = r.TrackFX_GetNamedConfigParm(tr, R, "container_map.add." .. i .. "." .. p)
  q = ok and tonumber(q)
  if not q or q < 0 then H.say("REAPER could not map this parameter to its container"); return true end
  F.scan(tr, true)
  RC.learned(tr, F.at(tr, L.guid) or R, q)
  return true
end
function RC.learned(tr, i, p)
  local L = S.learn
  local page = RC.assign(tr, i, L.page, L.slot, p)
  local pl = RC.plugin(tr, i)
  for k = L.slot + 1, 8 do
    if not pl.pages[page].slots[k] then
      S.learn = { guid = L.guid, page = page, slot = k, snap = RC.snap(), ct = L.ct }
      return
    end
  end
  S.learn = nil
end
function RC.poll(tr)
  local L = S.learn
  if not L then return end
  local i = F.at(tr, L.guid)                    -- (a container inside a container too)
  if not i then S.learn = nil; return end
  local snap = RC.snap()
  if snap == L.snap then return end
  L.snap = snap
  local ti, ii, fx, pa = RC.touch()
  local my = tr == r.GetMasterTrack(0) and -1 or math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")) - 1
  if ti == my and ii == -1 and fx == i and pa then RC.learned(tr, i, pa)
  elseif ti == my and ii == -1 and fx and pa then D.learn_hit(tr, fx, pa) end
end

-- Modulators live in a device's Modulators pane, as in Bitwig. In REAPER the JSFX sits at the
-- end of the track's chain (plink only works within one track); the device it belongs to is
-- kept in the track (P_EXT), and the row hides it.
function M.key(lg) return "P_EXT:TKBIT_MOD_" .. (lg:gsub("[{}]", "")) end
function M.extkey(g) return "P_EXT:TKBIT_EXTMOD_" .. (g:gsub("[{}]", "")) end
-- a plug-in modulator's outputs (parameter indices, in order)
function M.ext_outs(tr, g)
  local _, v = r.GetSetMediaTrackInfo_String(tr, M.extkey(g), "", false)
  local out = {}
  for n in v:gmatch("%d+") do out[#out + 1] = tonumber(n) end
  return out
end
function M.ext_set_outs(tr, g, outs)
  r.GetSetMediaTrackInfo_String(tr, M.extkey(g), #outs > 0 and table.concat(outs, ",") or "none", true)
  S.out_cache[g], S.lfoc[g] = nil, nil
end
-- plug-in i (on tr) becomes a modulator of owner (a device's GUID, or "TRACK"): its Wet goes to 0,
-- so it changes no sound (bypassed, its parameters would stand still); then pick its outputs
function M.ext_make(tr, i, owner)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return end
  r.Undo_BeginBlock2(0)
  local wp = r.TrackFX_GetParamFromIdent and r.TrackFX_GetParamFromIdent(tr, i, ":wet") or -1
  if wp and wp >= 0 then r.TrackFX_SetParamNormalized(tr, i, wp, 0) end
  r.GetSetMediaTrackInfo_String(tr, M.extkey(g), "none", true)
  r.GetSetMediaTrackInfo_String(tr, M.key(g), owner, true)
  r.TrackFX_Show(tr, i, 2)
  r.Undo_EndBlock2(0, "Devices: plug-in as modulator", -1)
  S.lfoc[g], S.out_cache[g] = nil, nil
  S.vm[owner] = true
  S.extout_open = g                               -- (its tile opens the outputs list)
  F.scan(tr, true)
end
-- a new plug-in (by name) at the end of the chain, as a modulator of owner
function M.ext_add(tr, owner, name)
  local fi = r.TrackFX_AddByName(tr, name, false, -1)
  if fi < 0 then H.say("could not add " .. name); return end
  M.ext_make(tr, fi, owner)
end
-- back to an ordinary plug-in: its routes go, its Wet back to 100 %
function M.ext_unmake(tr, lg)
  local li = F.index(tr, lg)
  r.Undo_BeginBlock2(0)
  for _, rt in ipairs(S.routes[lg] or {}) do
    local ti = F.index(tr, rt.tgt)
    if ti then M.unroute(tr, ti, rt.p, true) end
  end
  if li then
    local wp = r.TrackFX_GetParamFromIdent and r.TrackFX_GetParamFromIdent(tr, li, ":wet") or -1
    if wp and wp >= 0 then r.TrackFX_SetParamNormalized(tr, li, wp, 1) end
  end
  r.GetSetMediaTrackInfo_String(tr, M.extkey(lg), "", true)
  r.GetSetMediaTrackInfo_String(tr, M.key(lg), "", true)
  r.Undo_EndBlock2(0, "Devices: plug-in back as a device", -1)
  S.lfoc[lg], S.out_cache[lg] = nil, nil
  if S.route == lg then S.route = nil end
  F.scan(tr, true)
  M.remap_tidy(tr)
end
function M.add_lfo(tr, owner) return M.add_mod(tr, owner, "lfo") end
-- Every link by GUID (target FX, parameter, source FX), to put plink.effect right again after
-- FX were inserted, moved or deleted: whether or not REAPER renumbers the links itself, the
-- source stays the same FX.
function M.links_snap(tr)
  local out, n = {}, r.TrackFX_GetCount(tr)
  for i = 0, n - 1 do
    local g = r.TrackFX_GetFXGUID(tr, i)
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      if (F.cfg(tr, i, p, "plink.active") or 0) ~= 0 then
        local e = F.cfg(tr, i, p, "plink.effect") or -1
        if e >= 0 and e < n then out[#out + 1] = { tgt = g, p = p, src = r.TrackFX_GetFXGUID(tr, e) } end
      end
    end
  end
  return out
end
function M.links_fix(tr, snap)
  for _, e in ipairs(snap) do
    local ti, si = F.index(tr, e.tgt), F.index(tr, e.src)
    if ti and si and F.cfg(tr, ti, e.p, "plink.effect") ~= si then
      F.set(tr, ti, e.p, "plink.effect", si)
      H.say(("relinked FX #%d param %d to its source, now FX #%d"):format(ti + 1, e.p, si + 1))
    end
  end
end

-- a modulator: at the end of the chain, or (kinds that need the MIDI notes: m.first) at the
-- start, before the instrument eats them
function M.add_mod(tr, owner, kind)
  local m = MODS[kind]
  if not M.install(kind) then H.say("could not write " .. m.file); return end
  local snap = m.first and M.links_snap(tr)
  local pos = m.first and -1000 or -1
  r.Undo_BeginBlock2(0)
  local li = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/" .. m.file, false, pos)
  if li < 0 then li = r.TrackFX_AddByName(tr, "JS:" .. m.desc, false, pos) end
  if snap then M.links_fix(tr, snap) end
  if li >= 0 then
    r.GetSetMediaTrackInfo_String(tr, M.key(r.TrackFX_GetFXGUID(tr, li)), owner, true)
    r.TrackFX_Show(tr, li, 2)                    -- no floating window (when REAPER auto-floats new FX)
  else
    H.say("TrackFX_AddByName could not add " .. m.file)
  end
  r.Undo_EndBlock2(0, "Devices: add " .. m.menu, -1)
  F.scan(tr, true)
  if li >= 0 then return li end
end
-- a bypassed route: its amount (plink.scale) is 0 and the real one waits in the track's P_EXT. Any
-- amount set elsewhere (the ring, a new route) makes it an ordinary route again
function M.rbyp_key(g, p) return "P_EXT:TKBIT_RBYP_" .. (g:gsub("[{}]", "")) .. "_" .. p end
function M.rbyp(tr, g, p, sc)
  if sc ~= 0 then return nil end
  return tonumber((select(2, r.GetSetMediaTrackInfo_String(tr, M.rbyp_key(g, p), "", false))))
end
function M.rbyp_set(tr, g, p, v) r.GetSetMediaTrackInfo_String(tr, M.rbyp_key(g, p), v and ("%.6f"):format(v) or "", true) end
function M.rbyp_clear(tr, ti, p)
  local g = r.TrackFX_GetFXGUID(tr, ti)
  if g and select(2, r.GetSetMediaTrackInfo_String(tr, M.rbyp_key(g, p), "", false)) ~= "" then M.rbyp_set(tr, g, p) end
end
-- a route's amount, also while it is bypassed
function M.ramt(tr, ti, p)
  local sc = F.cfg(tr, ti, p, "plink.scale") or 0
  return M.rbyp(tr, r.TrackFX_GetFXGUID(tr, ti), p, sc) or sc
end
-- route LFO li to parameter p of FX ti: played = base + scale * (lfo - 0.5) (measured formula)
function M.route(tr, li, ti, p, scale, quiet, outp)
  local out = outp or F.param_index_cached(tr, li)
  M.rbyp_clear(tr, ti, p)
  local base = r.TrackFX_GetParamNormalized(tr, ti, p)
  if (F.cfg(tr, ti, p, "mod.active") or 0) ~= 0 then base = F.base_get(tr, ti, p) or base end
  F.set(tr, ti, p, "mod.active", 1)
  F.base_set(tr, ti, p, base)
  F.set(tr, ti, p, "plink.active", 1)
  F.set(tr, ti, p, "plink.effect", li)
  F.set(tr, ti, p, "plink.param", out)
  F.set(tr, ti, p, "plink.scale", scale)
  F.set(tr, ti, p, "plink.offset", M.bipolar(tr, li, out) and -0.5 or 0)
  if not quiet then r.Undo_OnStateChangeEx2(0, "Devices: route LFO", 2, -1) end
  F.scan(tr, true)
  if not quiet then M.remap_tidy(tr) end            -- (it may have replaced a route with a curve)
end
-- after a change on track tr (it may be another one than shown: a Global's): the tables again
function M.rescan(tr)
  F.scan(tr, true)
  local shown = F.track()
  if shown and shown ~= tr then F.scan(shown, true) end
  S.gr = nil
end
-- a modulator's routes to other tracks (through Globals): per "track|modulator" a list of { t (the
-- track), tgt, p, remap, out }. Read again when the project changed, at most once a second
function M.global_routes()
  local now, cnt = r.time_precise(), r.GetProjectStateChangeCount(0)
  local c = S.gr
  if c and (c.cnt == cnt or now - c.at < 1) then return c.map end
  c = { cnt = cnt, at = now, map = {} }
  S.gr = c
  local slots, any = {}, false
  for n = 1, 64 do
    local _, v = r.GetProjExtState(0, GS, "slot" .. n)
    local tg, lg, out = v:match("^(.-)|(.-)|(.-)|")
    if tg then slots[n] = { key = tg .. "|" .. lg, out = tonumber(out) }; any = true end
  end
  if not any then return c.map end
  for k = -1, r.CountTracks(0) - 1 do
    local t = k < 0 and r.GetMasterTrack(0) or r.GetTrack(0, k)
    local recv = {}                                 -- (its Globals, and the remaps behind them: FX index -> slot)
    local nfx = r.TrackFX_GetCount(t)
    for i = 0, nfx - 1 do
      if F.mod_kind(t, i) == "grecv" then
        local sp = F.param_index_c(t, i, "Slot")
        local n = sp and math.floor(r.TrackFX_GetParam(t, i, sp) + 0.5)
        if n and slots[n] then recv[i] = { slot = slots[n] } end
      end
    end
    if next(recv) then
      for i = 0, nfx - 1 do
        if F.mod_kind(t, i) == "remap" then
          local li = M.remap_src(t, i)
          if li and recv[li] and not recv[li].remap then recv[i] = { slot = recv[li].slot, remap = r.TrackFX_GetFXGUID(t, i) } end
        end
      end
      for i = 0, nfx - 1 do
        if not recv[i] or not recv[i].remap then
          for p = 0, r.TrackFX_GetNumParams(t, i) - 1 do
            if (F.cfg(t, i, p, "plink.active") or 0) ~= 0 then
              local q = recv[F.cfg(t, i, p, "plink.effect") or -1]
              if q then
                local l = c.map[q.slot.key] or {}
                c.map[q.slot.key] = l
                l[#l + 1] = { t = t, tgt = r.TrackFX_GetFXGUID(t, i), p = p, remap = q.remap, out = q.slot.out }
              end
            end
          end
        end
      end
    end
  end
  return c.map
end
-- all routes of modulator lg on track tr: its own track's (not the hidden Global Send) and other tracks'
function M.routes_all(tr, lg)
  local out = {}
  for _, rt in ipairs(S.routes[lg] or {}) do
    local ti = F.index(tr, rt.tgt)
    if ti and F.mod_kind(tr, ti) ~= "gsend" then out[#out + 1] = rt end
  end
  for _, rt in ipairs(M.global_routes()[r.GetTrackGUID(tr) .. "|" .. lg] or {}) do
    if r.ValidatePtr2(0, rt.t, "MediaTrack*") then out[#out + 1] = rt end
  end
  return out
end
-- what a remap (FX i) listens to: the modulator's index and output
function M.remap_src(tr, i)
  local pin = F.param_index_c(tr, i, "In")
  if not pin or (F.cfg(tr, i, pin, "plink.active") or 0) == 0 then return nil end
  local e = F.cfg(tr, i, pin, "plink.effect") or -1
  if e < 0 or e >= r.TrackFX_GetCount(tr) then return nil end
  return e, F.cfg(tr, i, pin, "plink.param"), pin
end
-- what drives parameter p of FX i, seen through a remap: index, output, the remap's index (or nil)
function M.psource(tr, i, p)
  if (F.cfg(tr, i, p, "plink.active") or 0) == 0 then return nil end
  local e = F.cfg(tr, i, p, "plink.effect") or -1
  if e >= 0 and e < r.TrackFX_GetCount(tr) and F.mod_kind(tr, e) == "remap" then
    local s2, o2 = M.remap_src(tr, e)
    if s2 then return s2, o2, e end
  end
  return e, F.cfg(tr, i, p, "plink.param")
end
-- a curve between a modulator and parameter p of the FX tgt (GUIDs): the remap FX right after the
-- modulator, the parameter linked to it with the amount it had
function M.remap_add(tr, tgt, p)
  local ti = F.index(tr, tgt)
  if not ti then return end
  local li, out, has = M.psource(tr, ti, p)
  if not li or li < 0 or has then return end
  if not M.install("remap") then H.say("could not write " .. MODS.remap.file); return end
  local lg = r.TrackFX_GetFXGUID(tr, li)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local ri = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/" .. MODS.remap.file, false, -1000 - (li + 1))
  if ri < 0 then ri = r.TrackFX_AddByName(tr, "JS:" .. MODS.remap.desc, false, -1000 - (li + 1)) end
  if ri >= 0 then
    local rg = r.TrackFX_GetFXGUID(tr, ri)
    M.links_fix(tr, snap)
    r.TrackFX_Show(tr, ri, 2)
    ri, li, ti = F.index(tr, rg), F.index(tr, lg), F.index(tr, tgt)
    local pin, pout = F.param_index(tr, ri, "In"), F.param_index(tr, ri, "Output")
    if li and ti and pin and pout then
      F.set(tr, ri, pin, "mod.active", 1)
      F.set(tr, ri, pin, "mod.baseline", 0)
      F.set(tr, ri, pin, "plink.active", 1)
      F.set(tr, ri, pin, "plink.effect", li)
      F.set(tr, ri, pin, "plink.param", out)
      F.set(tr, ri, pin, "plink.scale", 1)
      F.set(tr, ri, pin, "plink.offset", 0)
      F.set(tr, ti, p, "plink.effect", ri)
      F.set(tr, ti, p, "plink.param", pout)
    end
  else
    H.say("could not add " .. MODS.remap.desc)
  end
  r.Undo_EndBlock2(0, "Devices: remap a route", -1)
  M.rescan(tr)
end
-- a remap's points { x, y, b } (b: the bend of the line after it); nil when it has none (an older one)
function M.rm_get(tr, ri)
  local _, nm = r.TrackFX_GetParamName(tr, ri, 2, "")
  if nm:gsub("^%-", "") ~= "Points" then return nil end
  local pts = {}
  for k = 1, math.floor(H.clamp(r.TrackFX_GetParam(tr, ri, 2), 2, 8) + 0.5) do
    pts[k] = { x = r.TrackFX_GetParam(tr, ri, 2 + k), y = r.TrackFX_GetParam(tr, ri, 10 + k),
      b = k < 8 and r.TrackFX_GetParam(tr, ri, 18 + k) or 0 }
  end
  return pts
end
function M.rm_set(tr, ri, pts)
  for k, e in ipairs(pts) do
    r.TrackFX_SetParam(tr, ri, 2 + k, H.clamp(e.x, 0, 1))
    r.TrackFX_SetParam(tr, ri, 10 + k, H.clamp(e.y, 0, 1))
    if k < 8 then r.TrackFX_SetParam(tr, ri, 18 + k, H.clamp(e.b or 0, -1, 1)) end
  end
  r.TrackFX_SetParam(tr, ri, 2, #pts)
end
function M.rm_bend(t, b) return b >= 0 and t ^ (8 ^ b) or 1 - (1 - t) ^ (8 ^ -b) end   -- (as the JSFX)
function M.rm_eval(pts, x)
  local k = 1
  while k < #pts - 1 and x >= pts[k + 1].x do k = k + 1 end
  local a, b = pts[k], pts[k + 1]
  local t = b.x > a.x and H.clamp((x - a.x) / (b.x - a.x), 0, 1) or 1
  return H.clamp(a.y + (b.y - a.y) * M.rm_bend(t, a.b), 0, 1)
end
M.RM_SHAPES = {
  { "Linear", { { x = 0, y = 0, b = 0 }, { x = 1, y = 1, b = 0 } } },
  { "Exp", { { x = 0, y = 0, b = 0.53 }, { x = 1, y = 1, b = 0 } } },
  { "Log", { { x = 0, y = 0, b = -0.53 }, { x = 1, y = 1, b = 0 } } },
  { "S", { { x = 0, y = 0, b = 0.4 }, { x = 0.5, y = 0.5, b = -0.4 }, { x = 1, y = 1, b = 0 } } },
  { "Triangle", { { x = 0, y = 0, b = 0 }, { x = 0.5, y = 1, b = 0 }, { x = 1, y = 0, b = 0 } } },
  { "Steps", { { x = 0, y = 0, b = 0 }, { x = 0.25, y = 0, b = 0 }, { x = 0.25, y = 1 / 3, b = 0 }, { x = 0.5, y = 1 / 3, b = 0 },
    { x = 0.5, y = 2 / 3, b = 0 }, { x = 0.75, y = 2 / 3, b = 0 }, { x = 0.75, y = 1, b = 0 }, { x = 1, y = 1, b = 0 } } },
}
-- Segments: its points { x, y, b } and its loop (params: Position 10, Points 11, X 12.., Y 28..,
-- Bend 44.., Loop start 59, Loop end 60); nil when it is not one
function M.sg_get(tr, li)
  local _, nm = r.TrackFX_GetParamName(tr, li, 11, "")
  if nm:gsub("^%-", "") ~= "Points" then return nil end
  local pts = {}
  for k = 1, math.floor(H.clamp(r.TrackFX_GetParam(tr, li, 11), 2, 16) + 0.5) do
    pts[k] = { x = r.TrackFX_GetParam(tr, li, 11 + k), y = r.TrackFX_GetParam(tr, li, 27 + k),
      b = k < 16 and r.TrackFX_GetParam(tr, li, 43 + k) or 0 }
  end
  return pts, r.TrackFX_GetParam(tr, li, 59), r.TrackFX_GetParam(tr, li, 60)
end
function M.sg_set(tr, li, pts, ls, le)
  for k, e in ipairs(pts) do
    r.TrackFX_SetParam(tr, li, 11 + k, H.clamp(e.x, 0, 1))
    r.TrackFX_SetParam(tr, li, 27 + k, H.clamp(e.y, 0, 1))
    if k < 16 then r.TrackFX_SetParam(tr, li, 43 + k, H.clamp(e.b or 0, -1, 1)) end
  end
  r.TrackFX_SetParam(tr, li, 11, #pts)
  if ls then
    r.TrackFX_SetParam(tr, li, 59, H.clamp(math.min(ls, le), 0, 1))
    r.TrackFX_SetParam(tr, li, 60, H.clamp(math.max(ls, le), 0, 1))
  end
end
-- ready shapes: name, points, loop start, loop end
M.SG_SHAPES = {
  { "Envelope", { { x = 0, y = 0, b = -0.3 }, { x = 0.2, y = 1, b = 0 }, { x = 0.55, y = 0.6, b = 0.3 }, { x = 1, y = 0, b = 0 } }, 0.2, 0.55 },
  { "Pluck", { { x = 0, y = 1, b = -0.5 }, { x = 1, y = 0, b = 0 } }, 1, 1 },
  { "Ramp up", { { x = 0, y = 0, b = 0 }, { x = 1, y = 1, b = 0 } }, 1, 1 },
  { "Ramp down", { { x = 0, y = 1, b = 0 }, { x = 1, y = 0, b = 0 } }, 1, 1 },
  { "Triangle", { { x = 0, y = 0, b = 0 }, { x = 0.5, y = 1, b = 0 }, { x = 1, y = 0, b = 0 } }, 0, 1 },
  { "Swell", { { x = 0, y = 0, b = 0.5 }, { x = 0.7, y = 1, b = -0.4 }, { x = 1, y = 0, b = 0 } }, 1, 1 },
  { "Steps", { { x = 0, y = 0.25, b = 0 }, { x = 0.25, y = 0.25, b = 0 }, { x = 0.25, y = 1, b = 0 }, { x = 0.5, y = 1, b = 0 },
    { x = 0.5, y = 0.5, b = 0 }, { x = 0.75, y = 0.5, b = 0 }, { x = 0.75, y = 0.75, b = 0 }, { x = 1, y = 0.75, b = 0 } }, 0, 1 },
}

-- a remap two routes share (a duplicated device): this route gets its own
function M.remap_own(tr, tgt, p)
  local t0 = F.index(tr, tgt)
  if not t0 then return end
  local _, _, ri = M.psource(tr, t0, p)
  if not ri then return end
  local rg, n = r.TrackFX_GetFXGUID(tr, ri), 0
  for _, e in ipairs(M.links_snap(tr)) do if e.src == rg then n = n + 1 end end
  if n < 2 then return end
  local pts = M.rm_get(tr, ri)
  M.remap_remove(tr, tgt, p)
  M.remap_add(tr, tgt, p)
  local ti = F.index(tr, tgt)
  if not ti then return end
  local _, _, r2 = M.psource(tr, ti, p)
  if r2 and pts then M.rm_set(tr, r2, pts) end
end
-- the curve off again: the parameter on the modulator itself
function M.remap_remove(tr, tgt, p)
  local ti = F.index(tr, tgt)
  if not ti then return end
  local li, out, ri = M.psource(tr, ti, p)
  if not ri then return end
  r.Undo_BeginBlock2(0)
  F.set(tr, ti, p, "plink.effect", li)
  F.set(tr, ti, p, "plink.param", out)
  M.remap_clean(tr)
  r.Undo_EndBlock2(0, "Devices: remove a remap", -1)
  M.rescan(tr)
end
-- remaps no parameter uses any more, and those whose modulator is gone
function M.remap_clean(tr)
  for i = 0, r.TrackFX_GetCount(tr) - 1 do        -- (an offline device has no parameters: its links cannot be seen)
    if r.TrackFX_GetOffline(tr, i) then return end
  end
  local snap = M.links_snap(tr)
  local used = {}
  for _, e in ipairs(snap) do used[e.src] = true end
  local gone = false
  for i = r.TrackFX_GetCount(tr) - 1, 0, -1 do
    if F.mod_kind(tr, i) == "remap" and not used[r.TrackFX_GetFXGUID(tr, i)] then
      r.TrackFX_Delete(tr, i)
      gone = true
    end
  end
  if gone then M.links_fix(tr, snap); M.rescan(tr) end
end
function M.remap_tidy(tr)                         -- (after the frame: deleting moves the addresses)
  if (S.nremap or 0) == 0 and tr == F.track() then return end   -- (counted on the shown track only)
  H.later(function()
    if r.ValidatePtr2(0, tr, "MediaTrack*") then M.remap_clean(tr) end
  end)
end
function M.unroute(tr, ti, p, quiet)
  local base = F.base_get(tr, ti, p)
  F.set(tr, ti, p, "plink.active", 0)
  F.set(tr, ti, p, "plink.effect", -1)
  F.set(tr, ti, p, "mod.active", 0)
  if base then r.TrackFX_SetParamNormalized(tr, ti, p, base) end
  if not quiet then
    r.Undo_OnStateChangeEx2(0, "Devices: remove modulation", 2, -1)
    M.rescan(tr)
    M.remap_tidy(tr)
  end
end
function M.delete_lfo(tr, lg)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  for _, rt in ipairs(S.routes[lg] or {}) do
    local ti = F.index(tr, rt.tgt)
    if ti then M.unroute(tr, ti, rt.p, true) end
  end
  local li = F.index(tr, lg)
  if li then r.TrackFX_Delete(tr, li) end
  for _, n in ipairs(M.gslots_of(tr, lg)) do   -- its global Sends, and their slots
    local si = M.find_slot_fx(tr, "gsend", n)
    if si then r.TrackFX_Delete(tr, si) end
    r.SetProjExtState(0, GS, "slot" .. n, "")
  end
  M.links_fix(tr, snap)                       -- the FX after it moved up one
  r.GetSetMediaTrackInfo_String(tr, M.key(lg), "", true)
  r.GetSetMediaTrackInfo_String(tr, M.extkey(lg), "", true)
  r.Undo_EndBlock2(0, "Devices: delete modulator", -1)
  if S.route == lg then S.route = nil end
  F.scan(tr, true)
  M.remap_tidy(tr)
end
function H.track_by_guid(g)
  local m = r.GetMasterTrack(0)
  if r.GetTrackGUID(m) == g then return m end
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    if r.GetTrackGUID(t) == g then return t end
  end
end
-- one of our JSFX at the end of tr's chain (no scan: tr need not be the track on show)
function M.add_fx(tr, kind)
  local m = MODS[kind]
  if not M.install(kind) then return end
  local fi = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/" .. m.file, false, -1)
  if fi < 0 then fi = r.TrackFX_AddByName(tr, "JS:" .. m.desc, false, -1) end
  if fi >= 0 then
    r.TrackFX_Show(tr, fi, 2)
    return fi
  end
end
-- the slot of a source (track GUID | modulator GUID | output): its own, else (make) the first
-- free one of 64. The entry is "track|modulator|output|label".
function M.gslot(tg, lg, out, label, make)
  local want = tg .. "|" .. lg .. "|" .. tostring(out or "") .. "|"
  local free
  for n = 1, 64 do
    local _, v = r.GetProjExtState(0, GS, "slot" .. n)
    if v ~= "" then
      if v:sub(1, #want) == want then return n end
    elseif not free then
      free = n
    end
  end
  if make and free then
    r.SetProjExtState(0, GS, "slot" .. free, want .. (label or "Global"))
    return free
  end
end
function M.gslot_label(n)
  local _, v = r.GetProjExtState(0, GS, "slot" .. n)
  return v:match("|([^|]*)$") or "Global"
end
function M.find_slot_fx(tr, kind, n)
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if F.mod_kind(tr, i) == kind then
      local sp = F.param_index_c(tr, i, "Slot")
      if sp and math.floor(r.TrackFX_GetParam(tr, i, sp) + 0.5) == n then return i end
    end
  end
end
function M.set_slot(tr, fi, n)
  local sp = F.param_index_c(tr, fi, "Slot")
  if sp then r.TrackFX_SetParamNormalized(tr, fi, sp, (n - 1) / 63) end
end
-- route a modulator on another track (src = { track, lg, out, label }) to parameter p of FX
-- ti on tr: slot, Send there, Global here, then an ordinary route from the Global. Returns
-- the Global's GUID (the routing source on this track from now on).
function M.route_global(src, tr, ti, p)
  local str = H.track_by_guid(src.track)
  local sli = str and F.index(str, src.lg)
  if not sli then return end
  local n = M.gslot(src.track, src.lg, src.out, src.label, true)
  if not n then H.say("all 64 global slots are in use"); return end
  local tg = r.TrackFX_GetFXGUID(tr, ti)
  r.Undo_BeginBlock2(0)
  local si = M.find_slot_fx(str, "gsend", n)
  if not si then
    si = M.add_fx(str, "gsend")
    local pin = si and F.param_index_c(str, si, "In")
    if pin then
      M.set_slot(str, si, n)
      F.set(str, si, pin, "mod.active", 1)
      F.set(str, si, pin, "mod.baseline", 0)
      F.set(str, si, pin, "plink.active", 1)
      F.set(str, si, pin, "plink.effect", F.index(str, src.lg))
      F.set(str, si, pin, "plink.param", src.out or F.param_index_cached(str, F.index(str, src.lg)))
      F.set(str, si, pin, "plink.scale", 1)
      F.set(str, si, pin, "plink.offset", 0)
    end
  end
  local ri = M.find_slot_fx(tr, "grecv", n)
  if not ri then
    ri = M.add_fx(tr, "grecv")
    if ri then
      M.set_slot(tr, ri, n)
      local bp = F.param_index_c(tr, ri, "Bipolar")
      local sli2 = F.index(str, src.lg)
      if bp and sli2 then r.TrackFX_SetParamNormalized(tr, ri, bp, M.bipolar(str, sli2, src.out) and 1 or 0) end
    end
  end
  r.Undo_EndBlock2(0, "Devices: global modulation", -1)
  ti = F.index(tr, tg)
  if not (ri and ti) then return end
  M.route(tr, ri, ti, p, 0, nil, F.param_index_cached(tr, ri))
  return r.TrackFX_GetFXGUID(tr, ri)
end
-- the slots of modulator lg on track tr (as source)
function M.gslots_of(tr, lg)
  local out, want = {}, r.GetTrackGUID(tr) .. "|" .. lg .. "|"
  for n = 1, 64 do
    local _, v = r.GetProjExtState(0, GS, "slot" .. n)
    if v:sub(1, #want) == want then out[#out + 1] = n end
  end
  return out
end

-- the LFO's Bipolar switch (an LFO from before it existed counts as bipolar)
-- Macro-4 / Macro-8 and plug-ins have a polarity per output (P_EXT TKBIT_BIP_<guid>_<parameter>, "1" /
-- "0"; not set: their Bipolar, a plug-in: bipolar). Every other modulator has one, its Bipolar
function M.bip_key(g, out) return "P_EXT:TKBIT_BIP_" .. (g:gsub("[{}]", "")) .. "_" .. ("%d"):format(out) end
function M.bip_multi(tr, li)
  local k = F.mod_kind(tr, li)
  return k == "macro4" or k == "macro8" or k == "ext" or k == "sel4"
end
function M.bipolar(tr, li, out)
  if out and M.bip_multi(tr, li) then
    local _, v = r.GetSetMediaTrackInfo_String(tr, M.bip_key(r.TrackFX_GetFXGUID(tr, li), out), "", false)
    if v ~= "" then return v == "1" end
    if F.mod_kind(tr, li) == "ext" then return true end
  end
  local bp = F.param_index_c(tr, li, "Bipolar")
  return not bp or r.TrackFX_GetParam(tr, li, bp) >= 0.5
end
-- Bipolar on: every route swings around its base (offset -0.5); off: up from it (offset 0)
function M.set_bipolar(tr, lg, on, out)
  local li = F.index(tr, lg)
  if not li then return end
  local multi = M.bip_multi(tr, li)
  if multi then
    if not out then return end
    r.GetSetMediaTrackInfo_String(tr, M.bip_key(lg, out), on and "1" or "0", true)
  else
    local bp = F.param_index_c(tr, li, "Bipolar")
    if not bp then return end
    r.TrackFX_SetParam(tr, li, bp, on and 1 or 0)
  end
  for _, rt in ipairs(S.routes[lg] or {}) do
    local ti = F.index(tr, rt.tgt)
    if ti and (not multi or rt.out == out) then F.set(tr, ti, rt.p, "plink.offset", on and -0.5 or 0) end
  end
  -- its Globals on other tracks follow: their Bipolar and their routes' offset
  for _, n in ipairs(multi and { M.gslot(r.GetTrackGUID(tr), lg, out) } or M.gslots_of(tr, lg)) do
    for k = -1, r.CountTracks(0) - 1 do
      local t = k < 0 and r.GetMasterTrack(0) or r.GetTrack(0, k)
      local ri = M.find_slot_fx(t, "grecv", n)
      if ri then
        local rbp = F.param_index_c(t, ri, "Bipolar")
        if rbp then r.TrackFX_SetParamNormalized(t, ri, rbp, on and 1 or 0) end
        for e = 0, r.TrackFX_GetCount(t) - 1 do
          for q = 0, r.TrackFX_GetNumParams(t, e) - 1 do
            if M.psource(t, e, q) == ri and F.mod_kind(t, e) ~= "remap" then   -- (through a curve too; the curve itself stays 0..1)
              F.set(t, e, q, "plink.offset", on and -0.5 or 0)
            end
          end
        end
      end
    end
  end
  r.Undo_OnStateChangeEx2(0, "Devices: bipolar", -1, -1)
end
-- the LFO's shape, 0..1 over one cycle (as the JSFX computes it)
local RND = { 0.25, 0.8, 0.45, 0.95, 0.1, 0.6, 0.35, 0.7 }
function M.shape(shape, t, curve)
  local v
  if shape == 0 then v = 0.5 + 0.5 * math.sin(2 * math.pi * t)
  elseif shape == 1 then v = t < 0.5 and 2 * t or 2 - 2 * t
  elseif shape == 2 then v = t
  elseif shape == 3 then v = t < 0.5 and 1 or 0
  else v = RND[math.min(8, math.floor(t * 8) + 1)] end
  curve = curve or 0
  if curve > 0.001 then v = v ^ (1 + 3 * curve) elseif curve < -0.001 then v = 1 - (1 - v) ^ (1 - 3 * curve) end
  return v
end
-- an LFO's shape and curve, as its sliders hold them
function M.look(tr, li)
  local shp, cv = F.param_index_c(tr, li, "Shape"), F.param_index_c(tr, li, "Curve")
  return shp and math.floor(r.TrackFX_GetParam(tr, li, shp) + 0.5) or 0, cv and r.TrackFX_GetParam(tr, li, cv) or 0
end
-- the modulation amount of parameter p when an LFO drives it, else nil
-- the range an LFO sweeps on parameter p (0..1), for the knob's dim arc; nil when none
function D.span(modded, tr, i, p, base)
  if not modded or (F.cfg(tr, i, p, "plink.active") or 0) == 0 then return nil end
  local sc, off = F.cfg(tr, i, p, "plink.scale") or 0, F.cfg(tr, i, p, "plink.offset") or 0
  local a, b = base + sc * off, base + sc * (1 + off)
  return math.min(a, b), math.max(a, b)
end
function F.depth(tr, i, p)
  if (F.cfg(tr, i, p, "plink.active") or 0) == 0 then return nil end
  return F.cfg(tr, i, p, "plink.scale")
end

-- the menu items a parameter gets wherever it is right-clicked (the list, the joker, a slot)
function M.menu_items(tr, guid, p, modded)
  local p0 = p
  local ti = F.index(tr, guid)
  local na                                    -- a plug-in inside a container: its address
  if not ti then
    na = F.find(tr, guid)
    if not na then return end
    local mi, mp = F.mt(tr, na, p)
    if mi ~= na then ti, p = mi, mp end
  end
  local src = modded and M.psource(tr, ti, p) or nil
  if src and src >= 0 and src < r.TrackFX_GetCount(tr) then
    U.text_col(C.dim, "MODULATION ROUTINGS")
    local d = F.cfg(tr, ti, p, "plink.scale") or 0
    local sname = F.name(tr, src)
    if F.mod_kind(tr, src) == "grecv" then
      local sp = F.param_index_c(tr, src, "Slot")
      sname = "Global: " .. M.gslot_label(sp and math.floor(r.TrackFX_GetParam(tr, src, sp) + 0.5) or 1)
    end
    if r.ImGui_MenuItem(ctx, ("Remove   %s  (%+d %%)"):format(sname, math.floor(d * 100 + 0.5))) then
      M.unroute(tr, ti, p)
    end
  else
    if modded then U.text_col(C.dim, "(modulated by REAPER's own LFO/ACS)") end
    if r.ImGui_MenuItem(ctx, "Modulate with a new LFO") then
      -- after the frame: a new FX on the track changes the address of everything inside a
      -- container, and the rest of this frame still draws with the old ones
      H.later(function()
        local owner = S.lfo_owner[guid] or guid     -- a modulator's knob: its device owns the new LFO
        local li = M.add_lfo(tr, owner)
        local t2, q = F.index(tr, guid), p0
        if not t2 and na then
          local a = F.find(tr, guid)
          if a then t2, q = M.map_param(tr, a, p0) end  -- (the plug-in's own parameter, mapped up)
        end
        if li and t2 then M.route(tr, li, t2, q, 0.5); S.vm[owner] = true end
      end)
    end
  end
end

---------------------------------------------------------------- the vertical names (a stroke font)
-- ReaImGui can't rotate text, so the device and track names are drawn with lines, reading
-- upwards as Bitwig's: a 4 x 6 grid per letter (upper case, digits, a few signs).
local O_ = { 1,0, 3,0, 4,1, 4,5, 3,6, 1,6, 0,5, 0,1, 1,0 }
local P_ = { 0,6, 0,0, 3,0, 4,1, 4,2, 3,3, 0,3 }
local GLYPH = {
  A = { { 0,6, 0,2, 2,0, 4,2, 4,6 }, { 0,3.5, 4,3.5 } },
  B = { { 0,6, 0,0, 3,0, 4,1, 4,2, 3,3, 0,3 }, { 3,3, 4,4, 4,5, 3,6, 0,6 } },
  C = { { 4,1, 3,0, 1,0, 0,1, 0,5, 1,6, 3,6, 4,5 } },
  D = { { 0,0, 0,6, 3,6, 4,5, 4,1, 3,0, 0,0 } },
  E = { { 4,0, 0,0, 0,6, 4,6 }, { 0,3, 3,3 } },
  F = { { 4,0, 0,0, 0,6 }, { 0,3, 3,3 } },
  G = { { 4,1, 3,0, 1,0, 0,1, 0,5, 1,6, 3,6, 4,5, 4,3, 2,3 } },
  H = { { 0,0, 0,6 }, { 4,0, 4,6 }, { 0,3, 4,3 } },
  I = { { 1,0, 3,0 }, { 2,0, 2,6 }, { 1,6, 3,6 } },
  J = { { 4,0, 4,5, 3,6, 1,6, 0,5 } },
  K = { { 0,0, 0,6 }, { 4,0, 0,4 }, { 1.5,2.6, 4,6 } },
  L = { { 0,0, 0,6, 4,6 } },
  M = { { 0,6, 0,0, 2,3, 4,0, 4,6 } },
  N = { { 0,6, 0,0, 4,6, 4,0 } },
  O = { O_ },
  P = { P_ },
  Q = { O_, { 2.5,4.5, 4,6 } },
  R = { P_, { 2,3, 4,6 } },
  S = { { 4,1, 3,0, 1,0, 0,1, 0,2, 1,3, 3,3, 4,4, 4,5, 3,6, 1,6, 0,5 } },
  T = { { 0,0, 4,0 }, { 2,0, 2,6 } },
  U = { { 0,0, 0,5, 1,6, 3,6, 4,5, 4,0 } },
  V = { { 0,0, 2,6, 4,0 } },
  W = { { 0,0, 1,6, 2,3, 3,6, 4,0 } },
  X = { { 0,0, 4,6 }, { 4,0, 0,6 } },
  Y = { { 0,0, 2,3, 4,0 }, { 2,3, 2,6 } },
  Z = { { 0,0, 4,0, 0,6, 4,6 } },
  ["0"] = { O_, { 4,1, 0,5 } },
  ["1"] = { { 1,1, 2,0, 2,6 }, { 1,6, 3,6 } },
  ["2"] = { { 0,1, 1,0, 3,0, 4,1, 4,2, 0,6, 4,6 } },
  ["3"] = { { 0,1, 1,0, 3,0, 4,1, 4,2, 3,3, 1.5,3 }, { 3,3, 4,4, 4,5, 3,6, 1,6, 0,5 } },
  ["4"] = { { 3,6, 3,0, 0,4, 4,4 } },
  ["5"] = { { 4,0, 0,0, 0,3, 3,3, 4,4, 4,5, 3,6, 0,6 } },
  ["6"] = { { 3,0, 1,0, 0,1, 0,5, 1,6, 3,6, 4,5, 4,4, 3,3, 0,3 } },
  ["7"] = { { 0,0, 4,0, 1.5,6 } },
  ["8"] = { { 1,0, 3,0, 4,1, 4,2, 3,3, 1,3, 0,2, 0,1, 1,0 }, { 1,3, 0,4, 0,5, 1,6, 3,6, 4,5, 4,4, 3,3 } },
  ["9"] = { { 4,3, 1,3, 0,2, 0,1, 1,0, 3,0, 4,1, 4,5, 3,6, 1,6 } },
  ["-"] = { { 0.5,3, 3.5,3 } }, ["."] = { { 2,5.4, 2,6 } }, ["_"] = { { 0,6, 4,6 } },
  ["/"] = { { 0,6, 4,0 } }, ["("] = { { 3,0, 1.5,1.5, 1.5,4.5, 3,6 } }, [")"] = { { 1,0, 2.5,1.5, 2.5,4.5, 1,6 } },
  [":"] = { { 2,1.5, 2,2.1 }, { 2,4.5, 2,5.1 } }, ["+"] = { { 2,1.5, 2,4.5 }, { 0.5,3, 3.5,3 } },
  ["'"] = { { 2,0, 2,1.5 } }, ["&"] = { { 2,1.5, 2,4.5 }, { 0.5,3, 3.5,3 } },
}
-- the name centred between y0 (top) and y1 (bottom), reading upwards
-- The names in the real font, turned as Bitwig's: ReaImGui can't rotate text, so the name is
-- drawn once (white, bold system font) into a LICE bitmap with the JS extension, its black made
-- transparent, and the image drawn on its side with AddImageQuad, tinted. Kept per name. Without
-- the JS extension (or CreateImageFromLICE) the stroke font below is used.
-- On a Mac the names are drawn at twice the size (U.vpx): a Retina screen has two pixels to a point,
-- and an image of one pixel to a point looked blocky there. ExtState TK Bit Devices / name_px overrides
U.vimg, U.vimg_n = {}, 0
U.vpx = math.max(1, math.min(3, math.floor(tonumber(r.GetExtState("TK Bit Devices", "name_px")) or (r.GetOS():find("OSX") or r.GetOS():find("macOS")) and 2 or 1)))
function U.textimg(s)
  local hit = U.vimg[s]
  if hit ~= nil then return hit or nil end
  if not (r.JS_LICE_CreateBitmap and r.JS_GDI_CreateFont and r.ImGui_CreateImageFromLICE) then
    U.vimg[s] = false
    return nil
  end
  local ok, res = pcall(function()
    local m = U.vpx
    if not U.vfont then
      local face = r.GetOS():find("Win") and "Segoe UI" or "Arial"
      U.vgdi = r.JS_GDI_CreateFont(-11 * m, 600, 0, false, false, false, face)
      U.vfont = r.JS_LICE_CreateFont()
      r.JS_LICE_SetFontFromGDI(U.vfont, U.vgdi, "")
      r.JS_LICE_SetFontColor(U.vfont, 0xFFFFFFFF)
    end
    -- letter by letter (so the spacing can be set; Bitwig's is the font's own, 0 extra): each
    -- letter's own width read from a small scratch bitmap
    local TRACK = 0
    local w, h = (10 * #s + 12) * m, 16 * m
    local bm = r.JS_LICE_CreateBitmap(true, w, h)
    r.JS_LICE_Clear(bm, 0xFF000000)
    local one = r.JS_LICE_CreateBitmap(true, 20 * m, h)
    local pen = m
    for k = 1, #s do
      local ch = s:sub(k, k)
      if ch == " " then
        pen = pen + 3 * m + TRACK
      else
        r.JS_LICE_Clear(one, 0xFF000000)
        r.JS_LICE_DrawText(one, U.vfont, ch, 1, 0, 0, 20 * m, h)
        local cw = 0
        for py = 0, h - 1 do
          for px = 0, 20 * m - 1 do
            if ((r.JS_LICE_GetPixel(one, px, py) >> 16) & 0xFF) > 24 and px + 1 > cw then cw = px + 1 end
          end
        end
        r.JS_LICE_DrawText(bm, U.vfont, ch, 1, math.floor(pen + 0.5), 0, w, h)
        pen = pen + math.max(cw, 2 * m) + TRACK
      end
    end
    r.JS_LICE_DestroyBitmap(one)
    -- black -> transparent: white with the brightness as alpha; the text's true width
    local right, top, bot = 0, h, 0
    for py = 0, h - 1 do
      for px = 0, w - 1 do
        local a = (r.JS_LICE_GetPixel(bm, px, py) >> 16) & 0xFF
        r.JS_LICE_PutPixel(bm, px, py, (a << 24) | 0xFFFFFF, 1, "COPY")
        if a > 24 then
          if px > right then right = px end
          if py < top then top = py end
          if py > bot then bot = py end
        end
      end
    end
    local img = r.ImGui_CreateImageFromLICE(bm)
    r.JS_LICE_DestroyBitmap(bm)
    r.ImGui_Attach(ctx, img)
    return { img = img, w = w / m, h = h / m, tw = right / m + 2, mid = (top <= bot and (top + bot + 1) / 2 or h / 2) / m }   -- (in points)
  end)
  if not ok or not res then H.say("name image failed: " .. tostring(res)); res = false end
  if U.vimg_n > 300 then U.vimg, U.vimg_n = {}, 0 end
  U.vimg[s], U.vimg_n = res, U.vimg_n + 1
  return res or nil
end

-- the name centred between y0 (top) and y1 (bottom), reading upwards; x + 4.5 is its centre line
function U.vcenter(dl, x, y0, y1, s, col, sc, th)
  local room = y1 - y0
  s = s:upper()
  local im = room > 8 and U.textimg(s)
  if im then
    -- on whole pixels, one image pixel to one screen pixel: anything in between smears the
    -- letters over two pixels (they looked soft next to Bitwig's)
    local len = math.floor(math.min(room, im.tw))
    local ybot = math.floor((y0 + y1) / 2 + len / 2 + 0.5)
    local u1 = len / im.w                        -- cut at the room when the name is longer
    -- the letters' own middle on the centre line x + 4.5 (the image's top edge faces left)
    local left = math.floor(x + 4.5 - (im.mid or im.h / 2) + 0.5)
    r.ImGui_DrawList_AddImageQuad(dl, im.img,
      left, ybot, left, ybot - len, left + im.h, ybot - len, left + im.h, ybot,
      0, 0, u1, 0, u1, 1, 0, 1, col)
    return
  end
  local len = math.min(room, #s * 5.4 * sc - 1.4 * sc)
  U.vtext(dl, x, (y0 + y1) / 2 + len / 2, room, s, col, sc, th)
end
-- x: the left edge (the letters' tops), y: where the text starts (its bottom), len: room upwards
function U.vtext(dl, x, y, len, s, col, sc, th)
  local adv = 5.4 * sc
  s = s:upper()
  local n = math.floor((len + 1.4 * sc) / adv)
  if n < 1 then return end
  if #s > n then s = s:sub(1, math.max(1, n - 1)) .. "." end
  local pen = 0
  for k = 1, #s do
    local g = GLYPH[s:sub(k, k)]
    if g then
      for _, st in ipairs(g) do
        for m = 1, #st, 2 do r.ImGui_DrawList_PathLineTo(dl, x + st[m + 1] * sc, y - pen - st[m] * sc) end
        r.ImGui_DrawList_PathStroke(dl, col, 0, th)
      end
    end
    pen = pen + adv
  end
end

---------------------------------------------------------------- icons
function U.i_wifi(dl, cx, cy, col)
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy + 5, 1.8, col, 8)
  for k = 1, 3 do
    r.ImGui_DrawList_PathArcTo(dl, cx, cy + 5, 1.5 + k * 3, -math.pi * 0.77, -math.pi * 0.23, 10)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.6)
  end
end
function U.arrow(dl, cx, cy, dir, col)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - 3 * dir, cy - 4, cx - 3 * dir, cy + 4, cx + 3 * dir, cy, col)
end
function U.i_knob(dl, cx, cy, col, on)
  if on then r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 7, col, 16) end
  r.ImGui_DrawList_AddCircle(dl, cx, cy, 6, on and 0x141414FF or col, 16, 1.5)
  r.ImGui_DrawList_AddLine(dl, cx, cy, cx - 3, cy + 3, on and 0x141414FF or col, 1.5)
end
function U.i_list(dl, cx, cy, col)
  for k = -1, 1 do r.ImGui_DrawList_AddLine(dl, cx - 5, cy + k * 3.5, cx + 5, cy + k * 3.5, col, 1.5) end
end

---------------------------------------------------------------- remote controls on a device
-- one remote slot: a knob with its label; empty = "+" (click to learn)
function D.slot(tr, i, guid, pl, page, k, x, y, mods, dl)
  local pg = pl and pl.pages[page]
  local slot = pg and pg.slots[k] or nil
  local p = RC.resolve(tr, i, guid, slot)
  local learning = S.learn and S.learn.guid == guid and S.learn.page == page and S.learn.slot == k
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##s" .. k, SLOT, SH)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local cx, cy, ly = x + SLOT / 2, y + 19, y + 39
  if r.ImGui_IsItemClicked(ctx, 1) then
    S.guid = guid
    S.rcmenu = { guid = guid, page = page, slot = k, p = p, open = true }
  end
  if learning then
    local a = math.floor(140 + 115 * math.sin(r.time_precise() * 8))
    r.ImGui_DrawList_AddCircle(dl, cx, cy, 17, (C.accent & 0xFFFFFF00) | a, 24, 2)
    local tw = r.ImGui_CalcTextSize(ctx, "learn")
    r.ImGui_DrawList_AddText(dl, cx - tw / 2, ly, C.accent, "learn")
    if r.ImGui_IsItemClicked(ctx, 0) then S.learn = nil end
    if hov then r.ImGui_SetTooltip(ctx, "Move a parameter in the plugin's window, or click one in the list.\nClick (or Esc) to stop.") end
    return
  end
  if not slot then
    U.i_wifi(dl, cx, cy, hov and C.text or C.mod)        -- Bitwig marks an unassigned control so
    if r.ImGui_IsItemClicked(ctx, 0) then
      local pl2 = RC.plugin(tr, i, true)
      if #pl2.pages == 0 then RC.new_page(pl2); RC.save() end
      RC.learn(guid, page, k)
    end
    if hov then r.ImGui_SetTooltip(ctx, "Click to learn: then move a parameter in the plugin's window") end
    return
  end
  if not p then
    r.ImGui_DrawList_AddCircle(dl, cx, cy, 14, C.bad, 20, 1)
    local t = H.fit(slot.n or "?", SLOT - 2)
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddText(dl, cx - tw / 2, ly, C.bad, t)
    if hov then r.ImGui_SetTooltip(ctx, (slot.n or "?") .. "\nnot found in this plugin (right-click: learn or clear)") end
    return
  end
  local modded = mods[p]
  local mi, mp = F.mt(tr, i, p)
  local cur = r.TrackFX_GetParamNormalized(tr, i, p)
  local base = modded and (F.base_get(tr, mi, mp) or cur) or cur
  if r.ImGui_IsItemActivated(ctx) then
    S.guid = guid
    D.route_hit(tr, i, p)
  end
  if act then base, cur = D.drag(tr, mi, mp, base, cur, modded, slot.n) end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  U.knob(dl, cx, cy, 14, base, cur, modded, hov, D.span(modded, tr, mi, mp, base))
  local t, col = slot.label or slot.n, modded and C.mod or C.label
  if act or hov then t, col = select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, "")), C.value end
  t = H.fit(t, SLOT - 2)
  local tw = r.ImGui_CalcTextSize(ctx, t)
  r.ImGui_DrawList_AddText(dl, cx - tw / 2, ly, col, t)
  if hov and not act then r.ImGui_SetTooltip(ctx, slot.n .. (modded and "\n(modulated)" or "")) end
end

local RPW = 4 * SLOT + 20            -- the remote controls pane's width (4 x 2, as Bitwig)
-- Bitwig's Remote Controls pane (opened from the strip): the page bar, then 8 slots, 2 x 4
-- the pages the pane can show: the plug-in's own (learned, editable), then one per modulator of
-- this device (fixed controls, as Bitwig's modulator pages)
function RC.entries(tr, i, guid)
  local pl = RC.plugin(tr, i)
  local list = {}
  for k = 1, pl and #pl.pages or 0 do list[#list + 1] = { kind = "p", k = k, name = pl.pages[k].name } end
  local count = {}
  for _, lg in ipairs(S.owned[guid] or {}) do
    local li = F.index(tr, lg)
    local mk = li and F.mod_kind(tr, li) or "lfo"
    count[mk] = (count[mk] or 0) + 1
    -- (every modulator with a page, as Bitwig lists them among the device's pages)
    if M.PAGES[mk] and mk ~= "macro4" and mk ~= "macro8" then list[#list + 1] = { kind = "m", lg = lg, name = MODS[mk].label .. " " .. count[mk] } end
  end
  return pl, list
end
function RC.sel(guid, pl, list)
  local m = S.rcmod[guid]
  if m then
    for n, e in ipairs(list) do if e.kind == "m" and e.lg == m then return n end end
    S.rcmod[guid] = nil
  end
  if pl and #pl.pages > 0 then return RC.cur(guid, pl) end
  for n, e in ipairs(list) do if e.kind == "m" then return n end end    -- no pages: the first modulator
  return 0
end
function RC.go(guid, e)
  if e.kind == "m" then S.rcmod[guid] = e.lg else S.rcmod[guid] = nil; S.rcpage[guid] = e.k end
end

-- a knob on a modulator page: drags the JSFX parameter p
-- (a modulator's knob is a parameter like any other: another modulator can be routed to it,
-- as in Bitwig - click its routing button, then this knob, and drag)
function D.mknob(tr, li, p, label, x, y, dl)
  dl = dl or r.ImGui_GetWindowDrawList(ctx)
  local lg = r.TrackFX_GetFXGUID(tr, li)
  local modded = (S.mods[lg] or {})[p]
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##mk" .. p, SLOT, SH)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local cur = r.TrackFX_GetParamNormalized(tr, li, p)
  local base = modded and (F.base_get(tr, li, p) or cur) or cur
  if r.ImGui_IsItemActivated(ctx) then D.route_hit(tr, li, p) end
  if act then base, cur = D.drag(tr, li, p, base, cur, modded, label) end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) and not S.route then
    local def = ({ Phase = 0, Curve = 0.5, Amount = 1, Smooth = 0, Gain = 0.5, Value = 0, Glide = 0, Velocity = 0.5,
      Sustain = 0.6, ["Macro 1"] = 0, ["Macro 2"] = 0, ["Macro 3"] = 0, ["Macro 4"] = 0 })[label]
    if def then
      if modded then F.base_set(tr, li, p, def) else r.TrackFX_SetParamNormalized(tr, li, p, def) end
    end
  end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##mkmenu" .. p) end
  if r.ImGui_BeginPopup(ctx, "##mkmenu" .. p) then
    U.text_col(C.dim, label)
    r.ImGui_Separator(ctx)
    M.menu_items(tr, lg, p, modded)
    r.ImGui_EndPopup(ctx)
  end
  U.knob(dl, x + SLOT / 2, y + 19, 14, base, cur, modded, hov, D.span(modded, tr, li, p, base))
  local t, col = label, modded and C.mod or C.label
  if hov or act then t, col = select(2, r.TrackFX_GetFormattedParamValue(tr, li, p, "")), C.value end
  t = H.fit(t, SLOT - 2)
  local tw = r.ImGui_CalcTextSize(ctx, t)
  r.ImGui_DrawList_AddText(dl, x + (SLOT - tw) / 2, y + 39, col, t)
end

-- a chooser on a modulator page: a grey box with the choice (text, or draw(dl, x, y, w, h)) and
-- a small triangle; click = the list
function D.mchoose(tr, li, p, label, x, y, items, draw, dl)
  local cur = math.floor(r.TrackFX_GetParam(tr, li, p) + 0.5)
  local bx, by, bw, bh = x + 4, y + 9, SLOT - 8, 20
  r.ImGui_SetCursorScreenPos(ctx, bx, by)
  if r.ImGui_InvisibleButton(ctx, "##mc" .. p, bw, bh) then r.ImGui_OpenPopup(ctx, "##mcp" .. p) end
  local hov = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + bh, hov and C.k_body_hi or C.box, 3)
  if draw then
    draw(dl, bx + 4, by + 3, bw - 16, bh - 6, cur)
  else
    local t = H.fit(items[cur + 1] or "?", bw - 14)
    local _, th = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddText(dl, bx + 5, by + (bh - th) / 2, C.text, t)
  end
  r.ImGui_DrawList_AddTriangleFilled(dl, bx + bw - 10, by + 8, bx + bw - 4, by + 8, bx + bw - 7, by + 12, C.dim)
  local tw = r.ImGui_CalcTextSize(ctx, label)
  r.ImGui_DrawList_AddText(dl, x + (SLOT - tw) / 2, y + 39, C.label, label)
  if hov then r.ImGui_SetTooltip(ctx, label .. ": " .. (items[cur + 1] or "?")) end
  if r.ImGui_BeginPopup(ctx, "##mcp" .. p) then
    for k, nm in ipairs(items) do
      if r.ImGui_MenuItem(ctx, nm, nil, cur == k - 1) then
        r.TrackFX_SetParam(tr, li, p, k - 1)
        r.Undo_OnStateChangeEx2(0, "Devices: LFO " .. label, 2, -1)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- a modulator page, in Bitwig's order: Rate, Mode, Timebase, Phase / Waveform, Bipolar, Curve, Amount
local TBASE = { "4/1", "2/1", "1/1", "1/2", "1/4", "1/8", "1/16", "1/32" }
local CHANS = { "Omni", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16" }
-- Bit Key (TK_Theme_Bit_Key.lua): the project's key for what you play. Its JSFX goes in a track's
-- input FX (not a device here); this panel installs it and keeps gmem "TKBitKey" on the project's key
do
  local kdir = (({ r.get_action_context() })[2] or ""):match("^(.*)[/\\]") or "."
  local ok, v = pcall(dofile, kdir .. "/TK_Theme_Bit_Key.lua")
  M.KEY = (ok and type(v) == "table") and v or nil
  if M.KEY then MODS.bitkey = { label = "Bit Key", menu = "Bit Key", desc = M.KEY.DESC, file = M.KEY.FILE, src = M.KEY.SRC } end
end
MODS.all = { "gsend", "grecv", "remap", "layermix", "splitin", "selector", "padin", "xyin", "notemerge", "notein", "smpfilter" }
for _, k in ipairs(MODS.order) do MODS.all[#MODS.all + 1] = k end
-- each modulator's page: { kind of control, the JSFX parameter's name, the label, (choices) }
local PAGES = {
  lfo = { { "knob", "Rate (Hz)", "Rate" }, { "choose", "Mode", "Mode", { "Free", "Sync" } },
    { "choose", "Timebase", "Timebase", TBASE }, { "knob", "Phase", "Phase" },
    { "wave", "Shape", "Waveform" }, { "bip" }, { "knob", "Curve", "Curve" }, { "knob", "Amount", "Amount" } },
  steps = { { "knob", "Steps", "Steps" }, { "choose", "Timebase", "Timebase", TBASE },
    { "knob", "Smooth", "Smooth" }, { "bip" } },
  random = { { "knob", "Rate (Hz)", "Rate" }, { "clock" }, { "knob", "Smooth", "Smooth" }, { "knob", "Feedback", "FB" },
    { "choose", "Trigger", "Mode", { "Free", "Gate", "Sync" } }, { "bip" }, { "knob", "Amount", "Amount" } },
  sh = { { "knob", "Input", "Input" }, { "knob", "Smoothing", "Smoothing" }, { "knob", "Rate (Hz)", "Rate" }, { "clock" },
    { "choose", "Restart", "Restart", { "Free", "Gate", "Sync" } }, { "bip" }, { "knob", "Amount", "Amount" } },
  math = { { "choose", "Operation", "Operation", { "MUL", "ADD", "SUB", "MIN", "MAX", "QUA" } }, { "knob", "A", "A" }, { "knob", "B", "B" }, { "bip" } },
  sel4 = { { "knob", "Position", "Position" }, { "bip" } },
  mix = { { "knob", "A", "A" }, { "knob", "B", "B" }, { "knob", "Mix", "Mix" }, { "bip" } },
  segments = { { "knob", "Rate (Hz)", "Rate" }, { "clock" }, { "choose", "Single", "SingleTrig", { "Off", "On" } },
    { "choose", "Mode", "Mode", { "One shot", "Hold", "Loop", "Ping pong" } }, { "toggle", "Smooth", "Smooth?" },
    { "knob", "Lag (ms)", "Lag Time" }, { "knob", "Amount", "Amount" }, { "bip" } },
  follower = { { "knob", "Rise (ms)", "Rise" }, { "knob", "Fall (ms)", "Fall" },
    { "knob", "Gain (dB)", "Gain" }, { "choose", "Input", "Input", { "Main", "Sidechain 3/4" } },
    { "bip" }, { "knob", "Amount", "Amount" } },
  macro = { { "knob", "Value", "Value" }, { "bip" }, { "knob", "Amount", "Amount" } },
  adsr = { { "knob", "Attack (ms)", "Attack" }, { "knob", "Decay (ms)", "Decay" }, { "knob", "Sustain", "Sustain" },
    { "knob", "Release (ms)", "Release" }, { "knob", "Velocity", "Velocity" }, { "choose", "Single", "Single", { "Off", "On" } },
    { "bip" }, { "knob", "Amount", "Amount" } },
  midi = { { "choose", "Type", "Type", { "CC", "Pitch Bend", "Aftertouch", "Velocity" } }, { "knob", "CC", "CC" },
    { "choose", "Channel", "Channel", CHANS }, { "knob", "Smooth", "Smooth" }, { "bip" }, { "knob", "Amount", "Amount" } },
  keytrack = { { "knob", "Low note", "Low" }, { "knob", "High note", "High" }, { "knob", "Glide", "Glide" },
    { "bip" }, { "knob", "Amount", "Amount" } },
  macro4 = { { "knob", "Macro 1", "Macro 1" }, { "knob", "Macro 2", "Macro 2" }, { "knob", "Macro 3", "Macro 3" },
    { "knob", "Macro 4", "Macro 4" }, { "bip" } },
  button = { { "toggle", "Button", "Button" }, { "choose", "Mode", "Mode", { "Toggle", "Momentary" } },
    { "knob", "Smooth", "Smooth" }, { "bip" }, { "knob", "Amount", "Amount" } },
}
M.PAGES = PAGES                    -- (for the remote controls' list of pages, above)

-- a modulator page: its controls 4 x 2 in Bitwig's order; Steps gets its step editor below
function D.modpage(tr, lg, x, y, w, dl)
  local li = F.index(tr, lg)
  if not li then return end
  local kind = F.mod_kind(tr, li) or "lfo"
  local sx = x + (w - 4 * SLOT) / 2
  local function at(k) return sx + ((k - 1) % 4) * SLOT, y + ((k - 1) // 4) * (SH + 2) end
  local mode = F.param_index_c(tr, li, "Mode")
  local synced = mode and r.TrackFX_GetParam(tr, li, mode) >= 0.5
  for k, it in ipairs(PAGES[kind]) do
    local cx, cy = at(k)
    local p = it[2] and F.param_index_c(tr, li, it[2])
    if it[1] == "bip" then
      local bp = F.param_index_c(tr, li, "Bipolar")
      if bp then
        local bip = M.bipolar(tr, li)
        r.ImGui_SetCursorScreenPos(ctx, cx + 4, cy + 9)
        if U.key("bip" .. lg, "\u{00B1}", bip, SLOT - 8, 20, bip and "Bipolar: swings around the value" or "Unipolar: goes up from the value") then
          M.set_bipolar(tr, lg, not bip)
        end
        local tw = r.ImGui_CalcTextSize(ctx, "Bipolar")
        r.ImGui_DrawList_AddText(dl, cx + (SLOT - tw) / 2, cy + 39, C.label, "Bipolar")
      else
        r.ImGui_DrawList_AddText(dl, cx + 10, cy + 14, C.dim, "(old)")
      end
    elseif it[1] == "clock" then
      if M.clock(tr, li) then
        D.clock_box(tr, li, "##mclk" .. k, cx + 4, cy + 9, SLOT - 8, 20, dl)
        local tw = r.ImGui_CalcTextSize(ctx, "Timebase")
        r.ImGui_DrawList_AddText(dl, cx + (SLOT - tw) / 2, cy + 39, C.label, "Timebase")
      else
        r.ImGui_DrawList_AddText(dl, cx + 10, cy + 14, C.dim, "(old)")
      end
    elseif not p then
      r.ImGui_DrawList_AddText(dl, cx + 10, cy + 14, C.dim, "(old)")
    elseif it[1] == "knob" then
      D.mknob(tr, li, p, (it[2] == "Rate (Hz)" and synced) and "(Rate)" or it[3], cx, cy, dl)
    elseif it[1] == "choose" then
      D.mchoose(tr, li, p, it[3], cx, cy, it[4], nil, dl)
    elseif it[1] == "toggle" then
      local on = r.TrackFX_GetParam(tr, li, p) >= 0.5
      r.ImGui_SetCursorScreenPos(ctx, cx + 4, cy + 9)
      if U.key("tg" .. lg .. p, on and "On" or "Off", on, SLOT - 8, 20) then
        r.TrackFX_SetParam(tr, li, p, on and 0 or 1)
        r.Undo_OnStateChangeEx2(0, "Devices: " .. it[3], 2, -1)
      end
      local tw = r.ImGui_CalcTextSize(ctx, it[3])
      r.ImGui_DrawList_AddText(dl, cx + (SLOT - tw) / 2, cy + 39, C.label, it[3])
    elseif it[1] == "wave" then
      local _, curve = M.look(tr, li)
      D.mchoose(tr, li, p, it[3], cx, cy, SHAPES, function(d, bx, by, bw, bh, cur)
        for t8 = 0, 16 do
          local t = t8 / 16
          r.ImGui_DrawList_PathLineTo(d, bx + t * bw, by + bh - M.shape(cur, t, curve) * bh)
        end
        r.ImGui_DrawList_PathStroke(d, C.text, 0, 1.4)
      end, dl)
    end
  end
  if kind == "steps" then D.steps_editor(tr, li, sx + 2, y + SH + 4, 4 * SLOT - 4, SH - 6, dl) end
end

-- the Steps modulator's steps: bars to draw with the mouse, the step playing now in orange
function M.steps(tr, li)
  local ns, pp = F.param_index_c(tr, li, "Steps"), F.param_index_c(tr, li, "Position")
  local n = ns and math.max(1, math.floor(r.TrackFX_GetParam(tr, li, ns) + 0.5)) or 8
  local pos = pp and math.floor(r.TrackFX_GetParam(tr, li, pp) + 0.5) or -1
  return n, pos
end
function D.steps_editor(tr, li, x, y, w, h, dl)
  local n, pos = M.steps(tr, li)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.headbox, 3)
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.pane_edge, 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##steps", w, h)
  local bw = (w - 4) / n
  if r.ImGui_IsItemActive(ctx) then
    local mx, my = r.ImGui_GetMousePos(ctx)
    local k = math.max(1, math.min(n, math.floor((mx - x - 2) / bw) + 1))
    local p = F.param_index_c(tr, li, "Step " .. k)
    if p then r.TrackFX_SetParam(tr, li, p, H.clamp(1 - (my - y - 2) / (h - 4), 0, 1)) end
  end
  if r.ImGui_IsItemDeactivated(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: steps", 2, -1) end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Draw the steps with the mouse") end
  if M.bipolar(tr, li) then
    r.ImGui_DrawList_AddLine(dl, x + 2, y + h / 2, x + w - 2, y + h / 2, C.pane_edge, 1)
  end
  for k = 1, n do
    local p = F.param_index_c(tr, li, "Step " .. k)
    local v = p and r.TrackFX_GetParam(tr, li, p) or 0
    local bx = x + 2 + (k - 1) * bw
    r.ImGui_DrawList_AddRectFilled(dl, bx + 1, y + h - 2 - v * (h - 4), bx + bw - 1, y + h - 2,
      k == pos + 1 and C.accent or 0x7A7A7AFF, 1)
  end
end

-- the device's preset: name, and a menu to step through REAPER's presets for it
function D.preset_menu(tr, i)
  if r.ImGui_BeginPopup(ctx, "##preset") then
    local _, name = r.TrackFX_GetPreset(tr, i, "")
    local idx, n = r.TrackFX_GetPresetIndex(tr, i)
    U.text_col(C.dim, (name ~= "" and name or "No preset") .. (n and n > 0 and ("   (" .. (idx + 1) .. " / " .. n .. ")") or ""))
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Next preset") then r.TrackFX_NavigatePresets(tr, i, 1) end
    if r.ImGui_MenuItem(ctx, "Previous preset") then r.TrackFX_NavigatePresets(tr, i, -1) end
    if r.ImGui_MenuItem(ctx, "Open the plug-in window") then r.TrackFX_Show(tr, i, 3) end
    r.ImGui_EndPopup(ctx)
  end
end

function U.folder(dl, cx, cy, col)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy - 4, cx - 1, cy - 2, col, 1)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy - 2.5, cx + 6, cy + 5, col, 1.5)
end

-- Bitwig's Remote Controls pane: the preset row, the page chooser, then 8 controls, 4 x 2.
-- Returns the plug-in's pages and the device page on show (nil on a modulator page).
function D.remote(tr, i, guid, x, y, w, dl)
  local pl, list = RC.entries(tr, i, guid)
  local cur = RC.sel(guid, pl, list)
  local e = list[cur]
  -- the preset row
  r.ImGui_DrawList_AddRectFilled(dl, x - 3, y - 3, x + w + 3, y + 41, C.headbox, 3)
  r.ImGui_DrawList_AddRect(dl, x - 3, y - 3, x + w + 3, y + 41, C.pane_edge, 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x - 3, y - 3)
  if r.ImGui_InvisibleButton(ctx, "##presetrow", w + 6, 22) then r.ImGui_OpenPopup(ctx, "##preset") end
  local prh = r.ImGui_IsItemHovered(ctx)
  U.folder(dl, x + 6, y + 6, prh and C.text or C.icon)
  local _, pname = r.TrackFX_GetPreset(tr, i, "")
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, x + 18, y, prh and C.text or C.headtext, H.fit(pname ~= "" and pname or "init", w - 24))
  if prh then r.ImGui_SetTooltip(ctx, "Preset: next, previous") end
  -- the page chooser
  local py = y + 22
  r.ImGui_SetCursorScreenPos(ctx, x, py)
  -- a click opens the page menu - a moment later, so that a double-click can rename the page
  -- in place instead (Bitwig: double-click a name to rename it)
  local editing = S.pgedit and S.pgedit.guid == guid
  if not editing and r.ImGui_InvisibleButton(ctx, "##page", w, 20) then
    S.guid = guid
    S.pgclick = { guid = guid, t = r.time_precise() }
  end
  local phov = not editing and r.ImGui_IsItemHovered(ctx)
  if phov and r.ImGui_IsMouseDoubleClicked(ctx, 0) and e and e.kind == "p" then
    S.pgclick = nil
    S.pgedit = { guid = guid, k = e.k, buf = e.name, first = true }
    editing = true
  end
  if S.pgclick and S.pgclick.guid == guid and r.time_precise() - S.pgclick.t > 0.28 then
    S.pgclick = nil
    S.rcmenu = { guid = guid, open = true }
  end
  U.i_knob(dl, x + 8, py + 10, phov and C.text or C.icon, false)
  if editing then
    local m = S.pgedit
    r.ImGui_SetCursorScreenPos(ctx, x + 18, py)
    r.ImGui_SetNextItemWidth(ctx, w - 20)
    if m.first then r.ImGui_SetKeyboardFocusHere(ctx) end
    local ch, buf = r.ImGui_InputText(ctx, "##pgedit", m.buf)
    if ch then m.buf = buf end
    if not m.first and not r.ImGui_IsItemActive(ctx) then
      local pg = pl and pl.pages[m.k]
      local name = m.buf:gsub("^%s+", ""):gsub("%s+$", "")
      if pg and name ~= "" and name ~= pg.name then
        pg.name = name
        RC.save()
      end
      S.pgedit = nil
    end
    m.first = false
  else
    local ptxt = H.fit(e and e.name or "No pages", w - 40)
    local _, pth = r.ImGui_CalcTextSize(ctx, ptxt)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, x + 20, py + (20 - pth) / 2, phov and C.text or (e and C.headtext or C.dim), ptxt)
    local tw = r.ImGui_CalcTextSize(ctx, ptxt)
    r.ImGui_DrawList_AddTriangleFilled(dl, x + 24 + tw, py + 9, x + 30 + tw, py + 9, x + 27 + tw, py + 13, C.dim)
  end
  if phov then
    r.ImGui_SetTooltip(ctx, (e and ("Page " .. cur .. " of " .. #list .. "\n") or "")
      .. "Click: choose, new, learn, fill, delete" .. ((e and e.kind == "p") and "\nDouble-click: rename" or ""))
  end
  local sy = py + 26
  if not e then                             -- no pages and no modulators yet
    local t = "No remote control pages"
    local tw2 = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddText(dl, x + (w - tw2) / 2, sy + 10, C.dim, t)
    local kw = math.floor((w - 12) / 2)
    r.ImGui_SetCursorScreenPos(ctx, x + 4, sy + 34)
    if U.key("newpg", "New page", false, kw, 22, "An empty page: click its slots to learn") then
      S.rcpage[guid] = RC.new_page(RC.plugin(tr, i, true))
      RC.save()
    end
    r.ImGui_SetCursorScreenPos(ctx, x + 8 + kw, sy + 34)
    if U.key("autopg", "Auto pages", false, kw, 22, "Pages from the plug-in's parameter groups (VCF1:, Osc ...),\nor else one page with the first 8 parameters") then
      if RC.autopages(tr, i, guid) == 0 then RC.fill(tr, i, guid, 1) end
      S.rcpage[guid], S.rcmod[guid] = 1, nil
    end
    return pl, nil
  end
  if e.kind == "m" then
    D.modpage(tr, e.lg, x, sy, w, dl)
    return pl, nil
  end
  local mods = S.mods[guid] or {}
  local sx = x + (w - 4 * SLOT) / 2
  for k = 1, 8 do
    D.slot(tr, i, guid, pl, e.k, k, sx + ((k - 1) % 4) * SLOT, sy + ((k - 1) // 4) * (SH + 2), mods, dl)
  end
  return pl, e.k
end

-- the slot and page menus of one device (inside its PushID)
function D.card_menus(tr, i, guid, pl, page)
  local m = S.rcmenu
  if m and m.open and m.guid == guid then
    m.open = false
    r.ImGui_OpenPopup(ctx, m.slot and "##slotmenu" or "##pagemenu")
  end
  if r.ImGui_BeginPopup(ctx, "##slotmenu") then
    if m and m.guid == guid and m.slot then
      local pg = pl and pl.pages[m.page]
      local slot = pg and pg.slots[m.slot]
      U.text_col(C.dim, slot and slot.n or ("Slot " .. m.slot))
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Learn") then
        local pl2 = RC.plugin(tr, i, true)
        if #pl2.pages == 0 then RC.new_page(pl2); RC.save() end
        RC.learn(guid, m.page, m.slot)
      end
      if slot and r.ImGui_MenuItem(ctx, "Clear") then pg.slots[m.slot] = false; RC.save() end
      if slot and m.p then
        if r.ImGui_MenuItem(ctx, "Show in the parameter list") then
          S.guid, S.q[guid], S.vl[guid] = guid, slot.n, true
        end
        r.ImGui_Separator(ctx)
        M.menu_items(tr, guid, m.p, (S.mods[guid] or {})[m.p])
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), 0x1E1E1EFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), 0x3A3A3AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), 0x2E2E2EFF)
  local menu_open = r.ImGui_BeginPopup(ctx, "##pagemenu")
  r.ImGui_PopStyleColor(ctx, 3)
  if menu_open then
    local _, list = RC.entries(tr, i, guid)
    local cur = RC.sel(guid, pl, list)
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    local function head(t)
      r.ImGui_PushFont(ctx, font_bold, 11)
      U.text_col(C.accent, t)
      r.ImGui_PopFont(ctx)
    end
    local function item(id, label, selected)
      local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
      local hit = r.ImGui_Selectable(ctx, "      " .. label .. id, selected, 0, 210, 0)
      U.i_remote(pdl, x0 + 8, y0 + 8, C.label, true)
      return hit
    end
    -- the plug-in's pages
    head("DEVICE PAGES")
    local ax, ay = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_Selectable(ctx, "  +   Add New Page##addpg", false, 0, 210, 0) then
      local pl2 = RC.plugin(tr, i, true)
      S.rcpage[guid] = RC.new_page(pl2)
      S.rcmod[guid] = nil
      RC.save()
    end
    r.ImGui_DrawList_AddRectFilled(pdl, ax - 2, ay - 1, ax + 212, ay + 17, 0xFFFFFF12, 3)
    for n, e in ipairs(list) do
      if e.kind == "p" and item("##e" .. n, e.name, n == cur) then RC.go(guid, e) end
    end
    -- the modulators' pages
    local any
    for n, e in ipairs(list) do
      if e.kind == "m" then
        if not any then head("MODULATOR PAGES"); any = true end
        if item("##e" .. n, e.name, n == cur) then RC.go(guid, e) end
      end
    end
    r.ImGui_Separator(ctx)
    local pg = pl and page and pl.pages[page]
    if pg then
      r.ImGui_SetNextItemWidth(ctx, 210)
      local changed, name = r.ImGui_InputTextWithHint(ctx, "##pgname", "Page name", pg.name)
      if changed then pg.name = name end
      if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then RC.save() end
    end
    if r.ImGui_MenuItem(ctx, "Learn this page") then
      local pl2 = RC.plugin(tr, i, true)
      if #pl2.pages == 0 then RC.new_page(pl2); RC.save() end
      local k0 = 1
      for k = 1, 8 do
        if not pl2.pages[RC.cur(guid, pl2)].slots[k] then k0 = k; break end
      end
      S.rcmod[guid] = nil
      RC.learn(guid, RC.cur(guid, pl2), k0)
    end
    if r.ImGui_MenuItem(ctx, "Make pages from groups") then
      local before = #(RC.plugin(tr, i, true).pages)
      if RC.autopages(tr, i, guid) > 0 then S.rcpage[guid], S.rcmod[guid] = before + 1, nil
      else H.say("no parameter groups found in this plug-in") end
    end
    if r.ImGui_MenuItem(ctx, "Fill with the next 8 parameters") then
      RC.fill(tr, i, guid, page or RC.cur(guid, RC.plugin(tr, i, true)))
      S.rcmod[guid] = nil
    end
    if pg and r.ImGui_MenuItem(ctx, "Clear this page") then
      for k = 1, 8 do pg.slots[k] = false end
      RC.save()
    end
    if pg and r.ImGui_MenuItem(ctx, "Delete this page") then
      table.remove(pl.pages, page)
      if #pl.pages == 0 then RC.data.plugins[RC.key(tr, i)] = nil end
      RC.save()
    end
    r.ImGui_EndPopup(ctx)
  end
end

---------------------------------------------------------------- the parameter list in a device
-- Bitwig's plug-in device (user guide, Plug-ins chapter): ONE list with every parameter, a
-- search field whose magnifier is a menu (only automated and modulated parameters; recent
-- searches), and above the list a single knob that follows the last touched parameter.
-- hidden parameters, per plug-in (by name, in the remote controls' file): left out of the list, but
-- never a modulated or automated one; the filter menu shows them again
S.showhid, S.hidver = {}, 0
function RC.hset(guid, make)                    -- { [name] = true }, or nil
  local k = S.rckey[guid]
  if not k then return nil end
  if make then
    RC.data.hidden = RC.data.hidden or {}
    RC.data.hidden[k] = RC.data.hidden[k] or {}
  end
  return RC.data.hidden and RC.data.hidden[k]
end
function RC.hide(guid, names, on)
  local set = RC.hset(guid, true)
  if not set then return end
  for _, n in ipairs(names) do set[n] = on and true or nil end
  if not next(set) then RC.data.hidden[S.rckey[guid]] = nil end
  S.hidver = S.hidver + 1
  RC.save()
end
-- the names alike but for their numbers (MIDI CC 0|1, MIDI CC 0|2, ...)
function RC.alike(guid, name)
  local out, pat, seen = {}, name:gsub("%d+", "#"), {}
  for _, e in ipairs((S.names[guid] or {}).list or {}) do
    if not seen[e[2]] and e[2]:gsub("%d+", "#") == pat then seen[e[2]] = true; out[#out + 1] = e[2] end
  end
  return out
end
function D.filtered(guid, c, q)
  local only = S.fmod[guid] and true or false
  local hset = not S.showhid[guid] and RC.hset(guid) or nil
  local key = c.n .. "|" .. q .. "|" .. tostring(only) .. "|" .. S.scan_count .. "|" .. tostring(S.pinmod)
    .. "|" .. S.hidver .. tostring(S.showhid[guid] or false)
  local hit = S.filt[guid]
  if hit and hit.key == key then return hit.list, hit.npin end
  local out, pinned = {}, {}
  local mods, aut = S.mods[guid] or {}, S.auto[guid] or {}
  local pin = S.pinmod and q == "" and not only
  q = q:lower()
  for _, e in ipairs(c.list) do
    if (q == "" or e[3]:find(q, 1, true)) and (not only or mods[e[1]] or aut[e[1]])
      and not (hset and hset[e[2]] and not mods[e[1]] and not aut[e[1]]) then
      if pin and mods[e[1]] then pinned[#pinned + 1] = e else out[#out + 1] = e end
    end
  end
  -- the modulated ones first (the line under them is drawn by the list)
  for k = #pinned, 1, -1 do table.insert(out, 1, pinned[k]) end
  S.filt[guid] = { key = key, list = out, npin = #pinned }
  return out, #pinned
end

-- a drag on a parameter: its value (the base when modulated), or - while the routing button
-- of an LFO that drives it is on - the modulation amount (Bitwig: click the target, drag)
function D.drag(tr, i, p, base, cur, modded, label)
  -- a stepped parameter (Index, a mode switch) snaps to its nearest step at once: reading it
  -- back each frame would lose every small move. While the drag goes on, it carries on from
  -- its own unsnapped value instead.
  local key, now = tostring(i) .. ":" .. p, r.time_precise()
  local acc = S.dacc
  if acc and acc.key == key and now - acc.t < 0.25 then acc.t = now; base = acc.v else acc = nil end
  local _, dy = r.ImGui_GetMouseDelta(ctx)
  if dy == 0 then return base, cur end
  local k = dy / 160 * (H.mods() and 0.1 or 1)
  local li = S.route and F.index(tr, S.route)
  local ds, dout
  if li then ds, dout = M.psource(tr, i, p) end
  if li and ds == li and dout == (S.route_out or F.param_index_cached(tr, li)) then
    M.rbyp_clear(tr, i, p)
    F.set(tr, i, p, "plink.scale", H.clamp((F.cfg(tr, i, p, "plink.scale") or 0) - 2 * k, -2, 2))
    S.drag = "modulation amount"
    return base, cur
  end
  local nv = H.clamp(base - k, 0, 1)
  if modded then F.base_set(tr, i, p, nv)
  elseif i >= 0x2000000 then F.set_norm(tr, i, p, nv)       -- (inside a container: at its owner)
  else r.TrackFX_SetParamNormalized(tr, i, p, nv) end
  S.dacc = { key = key, v = nv, t = now }
  S.drag = label
  return nv, modded and cur or nv
end
-- a click on a parameter while a routing button is on: route that LFO to it (amount 0, the
-- drag sets it). Returns true when it was a routing click.
-- whether modulator a (its GUID) moves b, through other modulators too
function M.reaches(a, b, seen)
  seen = seen or {}
  if seen[a] then return false end
  seen[a] = true
  for _, rt in ipairs(S.routes[a] or {}) do
    if rt.tgt == b or M.reaches(rt.tgt, b, seen) then return true end
  end
  return false
end
function D.route_hit(tr, i, p)
  if (S.route or S.route_src) and i >= 0x2000000 then
    local R, q = M.map_param(tr, i, p)
    if not R then H.say("REAPER could not map this parameter to its container"); return true end
    i, p = R, q
  end
  local src = S.route_src
  if src and not S.route and src.track ~= r.GetTrackGUID(tr) then   -- a modulator on another track
    local rg = M.route_global(src, tr, i, p)
    if rg then S.route, S.route_out = rg, nil end
    return true
  end
  if not S.route then return false end
  local li = F.index(tr, S.route)
  if not li then S.route = nil; return false end
  if li == i then return true end
  local tg = r.TrackFX_GetFXGUID(tr, i)
  if M.reaches(tg, S.route) then                     -- the target moves this modulator: a loop
    H.say("not routed: it would go round in a loop")
    return true
  end
  local out = S.route_out or F.param_index_cached(tr, li)
  local ps, pout = M.psource(tr, i, p)
  local same = ps == li and pout == out
  if not same then M.route(tr, li, i, p, 0, nil, out) end
  return true
end

-- one parameter row: a knob, the name in white, the value in grey; act = being dragged
function D.prow(tr, i, guid, p, name, x, y, w, hov, act, dl)
  local modded = (S.mods[guid] or {})[p]
  local mi, mp = F.mt(tr, i, p)
  local cur = r.TrackFX_GetParamNormalized(tr, i, p)
  local base = modded and (F.base_get(tr, mi, mp) or cur) or cur
  S.txtc[guid] = S.txtc[guid] or {}
  local tc = S.txtc[guid][p]
  if not tc or tc[1] ~= cur then
    tc = { cur, (select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, ""))) }
    S.txtc[guid][p] = tc
  end
  if act then
    base, cur = D.drag(tr, mi, mp, base, cur, modded, name)
    if S.drag then M.set_joker(tr, guid, p) end
  end
  if hov or act then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + ROW - 1, C.hover) end
  r.ImGui_DrawList_AddLine(dl, x, y + ROW - 0.5, x + w, y + ROW - 0.5, C.pane_edge, 1)
  U.knob(dl, x + 16, y + ROW / 2, 11, base, cur, modded, hov, D.span(modded, tr, mi, mp, base))
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, x + 33, y + 2, modded and C.mod
    or (S.showhid[guid] and (RC.hset(guid) or {})[name] and C.dim) or C.text, H.fit(name, w - 38))
  r.ImGui_DrawList_AddText(dl, x + 33, y + 16, act and C.value or C.label, H.fit(tc[2], w - 38))
  if hov then r.ImGui_SetTooltip(ctx, name .. "\n" .. tc[2] .. (modded and "\n(modulated)" or "")) end
end

-- the joker's parameter per FX, kept in the track (P_EXT) so it is still there after reopening
function M.get_joker(tr, guid)
  local p = S.joker[guid]
  if p == nil then
    local _, v = r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_JOKER_" .. (guid:gsub("[{}]", "")), "", false)
    p = tonumber(v) or false
    S.joker[guid] = p
  end
  return p or nil
end
function M.set_joker(tr, guid, p)
  if S.joker[guid] == p then return end
  S.joker[guid] = p
  r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_JOKER_" .. (guid:gsub("[{}]", "")), tostring(p), true)
end

-- the knob above the list: the last parameter touched on this device (in its window or here)
function D.joker(tr, i, guid, x, y, w, dl)
  local c = F.params(tr, i, guid)
  local p = M.get_joker(tr, guid)
  if not p or p >= c.n then                   -- nothing touched yet: the first modulated one
    p = 0
    local mods = S.mods[guid] or {}
    for _, e in ipairs(c.list) do
      if mods[e[1]] then p = e[1]; break end
    end
  end
  local e = c.list[p + 1]
  if not e then return end
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##joker", w, ROW)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if r.ImGui_IsItemActivated(ctx) then
    S.guid = guid
    if not D.route_hit(tr, i, p) then
      if S.learn and S.learn.guid == guid then RC.learned(tr, i, p) else D.learn_hit(tr, i, p) end
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
    S.menu_p = { fx = guid, p = p, name = e[2], modded = (S.mods[guid] or {})[p], open = true }
  end
  D.prow(tr, i, guid, p, e[2], x, y, w, hov and not act, act and not (S.learn and S.learn.guid == guid), dl)
end

-- GetTouchedOrFocusedFX feeds the joker of the device that was touched (on this track)
function D.touch_poll(tr)
  local snap = RC.snap()
  if snap == S.touch_snap then return end
  S.touch_snap = snap
  local ti, ii, fx, pa = RC.touch()
  local my = tr == r.GetMasterTrack(0) and -1 or math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")) - 1
  if ti == my and ii == -1 and fx and pa and fx < r.TrackFX_GetCount(tr) then
    M.set_joker(tr, r.TrackFX_GetFXGUID(tr, fx), pa)
  end
end

-- the scrolling list; one hit area for the visible rows (a button per row costs ~8 calls)
function D.list(tr, i, guid, x, y, w, h)
  if h < ROW then return end
  local c = F.params(tr, i, guid)
  local list, npin = D.filtered(guid, c, S.q[guid] or "")
  local mods = S.mods[guid] or {}
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if not r.ImGui_BeginChild(ctx, "##list", w, h, 0, 0) then return end
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
  local cw = r.ImGui_GetContentRegionAvail(ctx)
  local _, wy = r.ImGui_GetWindowPos(ctx)
  local first = math.max(0, math.floor((wy - y0) / ROW))
  local last = math.min(#list - 1, math.floor((wy + h - y0) / ROW))
  local hk, active_k
  if last >= first then
    r.ImGui_SetCursorScreenPos(ctx, x0, y0 + first * ROW)
    r.ImGui_InvisibleButton(ctx, "##rows", math.max(1, cw), (last - first + 1) * ROW)
    if r.ImGui_IsItemHovered(ctx) or r.ImGui_IsItemActivated(ctx) then
      local _, my = r.ImGui_GetMousePos(ctx)
      hk = math.floor((my - y0) / ROW) + 1
      if not list[hk] then hk = nil end
    end
    if r.ImGui_IsItemActivated(ctx) then
      -- the drag follows the PARAMETER, not the row: with modulated parameters on top, a
      -- routing click moves the row to the top under the mouse
      S.drag_k = hk and { guid = guid, p = list[hk][1] } or nil
      S.guid = guid
      if hk then M.set_joker(tr, guid, list[hk][1]) end
      if hk and D.route_hit(tr, i, list[hk][1]) then
        -- routing: the drag that follows sets the amount
      elseif hk and S.learn and S.learn.guid == guid then      -- a remote slot is learning: assign
        RC.learned(tr, i, list[hk][1])
        S.drag_k = nil
      elseif hk and D.learn_hit(tr, i, list[hk][1]) then       -- its container's slot is learning
        S.drag_k = nil
      end
    end
    if r.ImGui_IsItemActive(ctx) and S.drag_k and S.drag_k.guid == guid then
      for k, e in ipairs(list) do
        if e[1] == S.drag_k.p then active_k = k; break end
      end
      if active_k and (active_k < first + 1 or active_k > last + 1) then   -- scrolled out of view: drag it anyway
        local e = list[active_k]
        local modded = mods[e[1]]
        local cur = r.TrackFX_GetParamNormalized(tr, i, e[1])
        local mi, mp = F.mt(tr, i, e[1])
        D.drag(tr, mi, mp, modded and (F.base_get(tr, mi, mp) or cur) or cur, cur, modded, e[2])
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
      S.drag, S.drag_k = nil, nil
    end
    if hk and r.ImGui_IsItemClicked(ctx, 1) then
      local e = list[hk]
      S.menu_p = { fx = guid, p = e[1], name = e[2], modded = mods[e[1]], open = true }
    end
    if active_k then hk = nil end
  end
  for k = first + 1, last + 1 do
    local e = list[k]
    D.prow(tr, i, guid, e[1], e[2], x0, y0 + (k - 1) * ROW, cw, k == hk, k == active_k, dl)
    if npin and npin > 0 and k == npin and npin < #list then   -- the end of the modulated ones
      r.ImGui_DrawList_AddLine(dl, x0, y0 + k * ROW - 1, x0 + cw, y0 + k * ROW - 1, C.mod_dim, 2)
    end
  end
  if #list == 0 then
    r.ImGui_DrawList_AddText(dl, x0 + 8, y0 + 8, C.dim, S.fmod[guid] and "No automated or modulated parameters" or "No match")
  end
  r.ImGui_SetCursorScreenPos(ctx, x0, y0 + #list * ROW)
  r.ImGui_Dummy(ctx, 1, 0)
  r.ImGui_EndChild(ctx)
end

-- the parameter menu (the list's and the joker's), in the device's ID scope
function D.param_menu(tr, i, guid)
  local m = S.menu_p
  if m and m.open and m.fx == guid then m.open = false; r.ImGui_OpenPopup(ctx, "##pmenu") end
  if r.ImGui_BeginPopup(ctx, "##pmenu") then
    if m and m.fx == guid then
      U.text_col(C.dim, m.name)
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Add to remote controls") then RC.add(tr, i, guid, m.p); S.vr[guid] = true end
      r.ImGui_Separator(ctx)
      local set = RC.hset(guid)
      local hid = set and set[m.name]
      if r.ImGui_MenuItem(ctx, hid and "Show in the list again" or "Hide in the list") then RC.hide(guid, { m.name }, not hid) end
      if m.alike_of ~= m.name then m.alike_of, m.alike = m.name, RC.alike(guid, m.name) end
      if #m.alike > 1 and r.ImGui_MenuItem(ctx, (hid and "Show" or "Hide") .. " all " .. #m.alike .. " like it") then
        RC.hide(guid, m.alike, not hid)
      end
      if r.ImGui_IsItemHovered(ctx) and #m.alike > 1 then
        r.ImGui_SetTooltip(ctx, "The same name but for its numbers: " .. m.alike[1] .. ", " .. m.alike[2] .. (#m.alike > 2 and ", ..." or "")
          .. "\nFor every instance of this plug-in. Modulated and automated ones stay in the list")
      end
      r.ImGui_Separator(ctx)
      M.menu_items(tr, guid, m.p, m.modded)
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- the search field; its magnifier opens the filter and the recent searches
function D.search(guid, x, y, w, dl)
  local q = S.q[guid] or ""
  -- the magnifier and the cross first: of two overlapping items the first one gets the mouse
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, "##qmenu", 22, 18) then r.ImGui_OpenPopup(ctx, "##qpop") end
  local mh = r.ImGui_IsItemHovered(ctx)
  local xh, xhit = false, false
  local hasq = q ~= ""
  if hasq then
    r.ImGui_SetCursorScreenPos(ctx, x + w - 16, y)
    xhit = r.ImGui_InvisibleButton(ctx, "##qx", 16, 18)
    xh = r.ImGui_IsItemHovered(ctx)
  end
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_SetNextItemWidth(ctx, w)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 24, 2)
  local changed, nq = r.ImGui_InputText(ctx, "##q", q)
  r.ImGui_PopStyleVar(ctx)
  if changed then S.q[guid] = nq; q = nq end
  if r.ImGui_IsItemDeactivated(ctx) and q ~= "" then
    for k = #S.hist, 1, -1 do if S.hist[k] == q then table.remove(S.hist, k) end end
    table.insert(S.hist, 1, q)
    S.hist[9] = nil
  end
  local mc = S.fmod[guid] and C.accent or (mh and C.text or C.icon)
  r.ImGui_DrawList_AddCircle(dl, x + 8, y + 8, 3.5, mc, 12, 1.3)
  r.ImGui_DrawList_AddLine(dl, x + 10.5, y + 10.5, x + 13, y + 13, mc, 1.3)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 15, y + 10, x + 20, y + 10, x + 17.5, y + 13, mc)
  if mh then r.ImGui_SetTooltip(ctx, "Filter and recent searches") end
  if r.ImGui_BeginPopup(ctx, "##qpop") then
    if r.ImGui_MenuItem(ctx, "Show only automated and modulated parameters", nil, S.fmod[guid] == true) then
      S.fmod[guid] = not S.fmod[guid]
    end
    if r.ImGui_MenuItem(ctx, "Modulated parameters on top", nil, S.pinmod) then
      S.pinmod = not S.pinmod
      r.SetExtState("TK Bit Devices", "pin_mod", S.pinmod and "1" or "0", true)
    end
    do                                                -- hiding: what a search finds, and back
      local set = RC.hset(guid)
      local nh = 0
      for _ in pairs(set or {}) do nh = nh + 1 end
      local f = S.filt[guid]
      if q ~= "" and f and #f.list > 0 then
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Hide the " .. #f.list .. " found") then
          local names = {}
          for _, e in ipairs(f.list) do names[#names + 1] = e[2] end
          RC.hide(guid, names, true)
          S.q[guid] = ""
        end
      end
      if nh > 0 then
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Show hidden parameters (" .. nh .. ")", nil, S.showhid[guid] == true) then S.showhid[guid] = not S.showhid[guid] end
        if r.ImGui_MenuItem(ctx, "Unhide all") then
          RC.data.hidden[S.rckey[guid]] = nil
          S.hidver, S.showhid[guid] = S.hidver + 1, nil
          RC.save()
        end
      end
    end
    if #S.hist > 0 then
      r.ImGui_Separator(ctx)
      U.text_col(C.dim, "SEARCH HISTORY")
      for k, h in ipairs(S.hist) do
        if r.ImGui_MenuItem(ctx, h .. "##h" .. k) then S.q[guid] = h end
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  if xhit then S.q[guid] = "" end
  if hasq then
    local xc = xh and C.text or C.icon
    r.ImGui_DrawList_AddLine(dl, x + w - 11, y + 5, x + w - 5, y + 11, xc, 1.4)
    r.ImGui_DrawList_AddLine(dl, x + w - 5, y + 5, x + w - 11, y + 11, xc, 1.4)
  end
end

---------------------------------------------------------------- a device
function U.i_remote(dl, cx, cy, col, on)        -- Bitwig's remote controls button: a filled knob,
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 4.6, col, 20)      -- its pointer a dark notch straight up
  r.ImGui_DrawList_AddLine(dl, cx, cy - 4.8, cx, cy - 0.3, C.dev_strip, 1.4)
end
function U.i_mod(dl, cx, cy, col)             -- a modulation arrow
  r.ImGui_DrawList_AddCircle(dl, cx - 3, cy, 2.5, col, 8, 1.2)
  r.ImGui_DrawList_AddLine(dl, cx - 0.5, cy, cx + 5, cy, col, 1.2)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + 6, cy, cx + 3, cy - 2.5, cx + 3, cy + 2.5, col)
end
-- a strip icon key; returns clicked
function D.sicon(id, x, y, icon, on, tip, dl)
  r.ImGui_SetCursorScreenPos(ctx, x + 2, y)
  local hit = r.ImGui_InvisibleButton(ctx, id, STRIP - 4, 18)
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov then r.ImGui_SetTooltip(ctx, tip) end
  icon(dl, x + STRIP / 2, y + 9, on and C.accent or (hov and C.text or C.icon), on)
  return hit
end

local LW = 176                     -- the parameter list's width
local MPW = 74                     -- the modulators pane's width

-- one LFO tile, as Bitwig's: the curve and the routing button. Click: its controls (the remote
-- controls pane on its page); right-click: more.
-- the output of the last ~2 s (Random, Follower), kept per modulator
S.mh = {}
function M.history(lg, v)
  local h = S.mh[lg]
  if not h then h = { i = 0 }; S.mh[lg] = h end
  h.i = h.i % 64 + 1
  h[h.i] = v
  return h
end

---------------------------------------------------------------- the modulator editors (">")
-- what is not on Bitwig's panel but our JSFX has: under the "..." in the editor's head
local EXTRA = {
  adsr = { { "knob", "Velocity", "Velocity" }, { "choose", "Single", "Single trigger", { "Off", "On" } },
    { "knob", "Amount", "Amount" }, { "bip" } },
  midi = { { "knob", "Smooth", "Smooth" }, { "knob", "Amount", "Amount" }, { "bip" } },
  keytrack = { { "knob", "Glide", "Glide" }, { "knob", "Amount", "Amount" } },
  button = { { "choose", "Mode", "Mode", { "Toggle", "Momentary" } }, { "knob", "Smooth", "Smooth" },
    { "knob", "Amount", "Amount" }, { "bip" } },
  buttons = { { "choose", "Mode", "Mode", { "Toggle", "Momentary" } }, { "bip" } },
  segments = { { "choose", "Single", "Single trigger", { "Off", "On" } }, { "knob", "Amount", "Amount" } },
}
local EXW = { random = 140, sh = 140, segments = 180, adsr = 4 * SLOT + 18, midi = 196, macro4 = 78, macro8 = 152, ext = RPW }   -- the editor's width (else 4 x SLOT)

-- extra settings as plain controls (in a popup)
function D.extra_items(tr, li, lg, list)
  for _, it in ipairs(list) do
    if it[1] == "bip" then
      local bip = M.bipolar(tr, li)
      local ch, nv = r.ImGui_Checkbox(ctx, "Bipolar", bip)
      if ch then M.set_bipolar(tr, lg, nv) end
    else
      local p = F.param_index_c(tr, li, it[2])
      if p and it[1] == "knob" then
        local v = r.TrackFX_GetParamNormalized(tr, li, p)
        local _, txt = r.TrackFX_GetFormattedParamValue(tr, li, p, "")
        r.ImGui_SetNextItemWidth(ctx, 140)
        local ch, nv = r.ImGui_SliderDouble(ctx, it[3] .. "##x" .. p, v, 0, 1, txt:gsub("%%", "%%%%"))
        if ch then r.TrackFX_SetParamNormalized(tr, li, p, nv) end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: " .. it[3], 2, -1) end
      elseif p and it[1] == "choose" then
        local cur = math.floor(r.TrackFX_GetParam(tr, li, p) + 0.5)
        U.text_col(C.dim, it[3])
        for k, nm in ipairs(it[4]) do
          if r.ImGui_MenuItem(ctx, "  " .. nm .. "##c" .. p .. k, nil, cur == k - 1) then r.TrackFX_SetParam(tr, li, p, k - 1) end
        end
      end
    end
  end
end

-- the unfolded editor of modulator lg: its name on top ("..." = the extra settings), then its
-- own layout (ADSR, MIDI, Macro-4) or its controls as on a remote page
-- Random's editor, as Bitwig's: the rate (its value, the knob, the timebase), Smooth (steps to a glide),
-- Feedback (new values to the 16 before, held), Amount and Bipolar, Trigger; Type where Bitwig has POLY
-- the clock (Bitwig's list): its name in the menu, and short in the box
D.CLOCK = { { "Hz", "Hertz" }, { "kHz", "Kilohertz" }, { "Bar", "Bar" }, { "1/2", "Half note" }, { "1/4", "Quarter note" },
  { "1/8", "8th note" }, { "1/16", "16th note" }, { "1/32", "32nd note" }, { "1/2.", "Dotted half note" },
  { "1/4.", "Dotted quarter note" }, { "1/8.", "Dotted 8th note" }, { "1/16.", "Dotted 16th note" }, { "1/32.", "Dotted 32nd note" },
  { "1/2T", "Triplet half note" }, { "1/4T", "Triplet quarter note" }, { "1/8T", "Triplet 8th note" }, { "1/16T", "Triplet 16th note" },
  { "1/32T", "Triplet 32nd note" }, { "Pitch", "Pitch (of current note)" }, { "Hold", "Hold (rate of zero)" } }
-- the clock of modulator li (0..19); one from before (Mode / Timebase) is set over once
function M.clock(tr, li)
  local pc = F.param_index_c(tr, li, "Clock")
  if not pc then return nil end
  local c = math.floor(r.TrackFX_GetParam(tr, li, pc) + 0.5)
  if c >= 0 then return c, pc end
  local pm, pt, pr = F.param_index_c(tr, li, "Mode"), F.param_index_c(tr, li, "Timebase"), F.param_index_c(tr, li, "Rate (Hz)")
  local synced = pm and r.TrackFX_GetParam(tr, li, pm) >= 0.5
  if synced and pt and pr then                      -- (4/1 and 2/1: a bar, slower)
    local tb = math.floor(r.TrackFX_GetParam(tr, li, pt) + 0.5)
    c = tb <= 2 and 2 or tb
    r.TrackFX_SetParam(tr, li, pr, tb == 0 and 0.25 or tb == 1 and 0.5 or 1)
  else c = 0 end
  r.TrackFX_SetParam(tr, li, pc, c)
  return c, pc
end
-- a clock box (the value there, and a menu of Bitwig's list)
function D.clock_box(tr, li, id, x, y, w, h, dl)
  local c, pc = M.clock(tr, li)
  if not c then return end
  local hit, hov = D.nhit(id, x, y, w, h, "Clock: " .. D.CLOCK[c + 1][2] .. "\nThe knob scales it (in Hz: the rate itself)")
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, hov and 0x3A3A3AFF or 0x2C2C2CFF, 2)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + 4, y + (h - 11) / 2, 0xC8C8C8FF, D.CLOCK[c + 1][1])
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 8, y + h / 2 - 1, x + w - 3, y + h / 2 - 1, x + w - 5.5, y + h / 2 + 2, C.dim)
  if hit then r.ImGui_OpenPopup(ctx, id .. "m") end
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    for k, e in ipairs(D.CLOCK) do
      if r.ImGui_MenuItem(ctx, e[2], nil, k - 1 == c) then M.nset(tr, li, pc, k - 1, "clock") end
    end
    r.ImGui_EndPopup(ctx)
  end
end
-- the rate's value as the box shows it
function M.rate_txt(tr, li, prate)
  local v = r.TrackFX_GetParam(tr, li, prate)
  local c = M.clock(tr, li) or 0
  if c == 19 then return "-" end
  if v >= 10 then return ("%.1f"):format(v) end
  return ("%.2f"):format(v)
end
function D.random_editor(tr, li, lg, x, y, w, h, dl)
  local function pidx(n) return F.param_index_c(tr, li, n) end
  local prate, pmode, ptb, psm, pfb, pam, pbip, ptrig, ptype = pidx("Rate (Hz)"), pidx("Mode"), pidx("Timebase"), pidx("Smooth"),
    pidx("Feedback"), pidx("Amount"), pidx("Bipolar"), pidx("Trigger"), pidx("Type")
  if not (prate and pfb and ptrig and ptype) then
    r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 6, y + 10, C.dim, "An older Random:")
    r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 6, y + 24, C.dim, "reopen the project.")
    return
  end
  local cx = x + w / 2
  local rowh = math.max(30, math.min(40, (h - 22) / 4))
  local rad = math.max(9, math.min(12, rowh / 2 - 5))
  local function knob(p, id, ky, tip, orange)
    local v, base, modded, hv = D.tval(tr, li, lg, p, id, cx - rad - 3, ky - rad - 3, 2 * rad + 6, 2 * rad + 6, tip)
    U.knob(dl, cx, ky, rad, base, v, modded, hv, D.span(modded, tr, li, p, base))
  end
  local ink, dim = 0xC8C8C8FF, 0x5A5A5AFF
  -- row 1: the rate's value, the knob, the timebase (Hz, or a note value: synced)
  local y1 = y + 4 + rowh / 2
  local vt = M.rate_txt(tr, li, prate)
  r.ImGui_DrawList_AddRectFilled(dl, x + 4, y1 - 8, x + 34, y1 + 8, 0x1A1A1AFF, 2)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 4, y1 - 8, x + 9, y1 - 8, x + 4, y1 - 3, C.accent)
  local vtw = r.ImGui_CalcTextSize(ctx, vt) * 10 / 11
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + 19 - vtw / 2, y1 - 6, C.accent, vt)
  knob(prate, "##rrate", y1, "Rate " .. vt .. " (in Hz: the rate; in note values: how much faster or slower)", true)
  D.clock_box(tr, li, "##rtb", x + w - 40, y1 - 8, 36, 16, dl)
  -- the icons beside the knobs (dim at the side the knob is away from)
  local function steps(ix, iy, col)
    local pts = { 0, 4, 3, 4, 3, -4, 7, -4, 7, 2, 11, 2, 11, -2, 14, -2 }
    for k = 1, #pts - 2, 2 do r.ImGui_DrawList_AddLine(dl, ix + pts[k], iy + pts[k + 1], ix + pts[k + 2], iy + pts[k + 3], col, 1.3) end
  end
  local function wave(ix, iy, col)
    for k = 0, 13 do
      local a, b = k / 14, (k + 1) / 14
      r.ImGui_DrawList_AddLine(dl, ix + a * 14, iy - math.sin(a * 6.28 * 1.5) * 3.5, ix + b * 14, iy - math.sin(b * 6.28 * 1.5) * 3.5, col, 1.3)
    end
  end
  local function pulses(ix, iy, col)
    for k = 0, 3 do
      local px = ix + k * 3.5
      r.ImGui_DrawList_AddLine(dl, px, iy + 4, px, iy - 4, col, 1.2)
      r.ImGui_DrawList_AddLine(dl, px, iy - 4, px + 1.8, iy - 4, col, 1.2)
      r.ImGui_DrawList_AddLine(dl, px + 1.8, iy - 4, px + 1.8, iy + 4, col, 1.2)
    end
  end
  local function held(ix, iy, col)
    local pts = { 0, 2, 5, 2, 5, -3, 9, -3, 9, 1, 14, 1 }
    for k = 1, #pts - 2, 2 do r.ImGui_DrawList_AddLine(dl, ix + pts[k], iy + pts[k + 1], ix + pts[k + 2], iy + pts[k + 3], col, 1.3) end
  end
  local y2, y3, y4 = y1 + rowh, y1 + 2 * rowh, y1 + 3 * rowh
  local sm, fb = r.TrackFX_GetParam(tr, li, psm), r.TrackFX_GetParam(tr, li, pfb)
  -- (as Bitwig's: the icons light up gradually, the one at the knob's side the brighter)
  local function lit(t) return U.mixc(dim, ink, H.clamp(t, 0, 1)) end
  steps(x + 8, y2, lit(1 - sm))
  wave(x + w - 22, y2, lit(sm))
  knob(psm, "##rsm", y2, ("Smooth %d %%: from steps to a glide"):format(math.floor(sm * 100 + 0.5)))
  pulses(x + 8, y3, lit(1 - fb))
  held(x + w - 22, y3, lit(fb))
  knob(pfb, "##rfb", y3, ("Feedback %d %%: how often a value of 16 steps ago comes back (all the way: they repeat)"):format(math.floor(fb * 100 + 0.5)))
  r.ImGui_DrawList_AddLine(dl, x + 14, y4 - 6, x + 14, y4 + 6, ink, 1.3)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 11, y4 - 4, x + 17, y4 - 4, x + 14, y4 - 8, ink)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 11, y4 + 4, x + 17, y4 + 4, x + 14, y4 + 8, ink)
  knob(pam, "##ram", y4, ("Amount %d %%"):format(math.floor(r.TrackFX_GetParam(tr, li, pam) * 100 + 0.5)))
  local bip = M.bipolar(tr, li)
  r.ImGui_SetCursorScreenPos(ctx, x + w - 38, y4 - 8)
  if U.key("rbip" .. lg, "\u{00B1}", bip, 34, 16, bip and "Bipolar: around the value" or "Unipolar: up from the value") then M.set_bipolar(tr, lg, not bip) end
  -- the bottom: Trigger, and our Type (where Bitwig shows POLY)
  local yb = y + h - 14
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 4, yb - 6, C.label, "Trigger")
  local function drop(id, p, items, dx, dw, tip, desc)
    local cur = math.floor(r.TrackFX_GetParam(tr, li, p) + 0.5)
    local h2, hv = D.nhit(id, dx, yb - 8, dw, 16, tip)
    r.ImGui_DrawList_AddRectFilled(dl, dx, yb - 8, dx + dw, yb + 8, hv and 0x3A3A3AFF or 0x2C2C2CFF, 2)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 4, yb - 6, ink, items[cur + 1] or "?")
    r.ImGui_DrawList_AddTriangleFilled(dl, dx + dw - 9, yb - 1, dx + dw - 4, yb - 1, dx + dw - 6.5, yb + 2, C.dim)
    if h2 then r.ImGui_OpenPopup(ctx, id .. "m") end
    if r.ImGui_BeginPopup(ctx, id .. "m") then
      for k, t in ipairs(items) do
        if r.ImGui_MenuItem(ctx, (desc and desc[k]) or t, nil, k - 1 == cur) then M.nset(tr, li, p, k - 1, "random " .. tip:match("^%a+"):lower()) end
      end
      r.ImGui_EndPopup(ctx)
    end
  end
  drop("##rtrig", ptrig, { "Free", "Gate", "Sync" }, x + 46, 42, "Trigger: Free, Gate (a new value on each note) or Sync (from the start when the song starts)")
  drop("##rtype", ptype, { "S&H", "Perlin", "Sine", "Lorenz" }, x + w - 46, 42, "Type: Sample & Hold, Perlin (smooth noise), Sine (a half sine from value to value) or Lorenz (a chaotic swirl)",
    { "Sample & Hold", "Perlin", "Sine interpolate", "Lorenz" })
  if r.ImGui_BeginPopup(ctx, "##tvmenu") then
    local m = S.tvm
    if m and m.lg == lg then M.menu_items(tr, lg, m.p, m.modded) end
    r.ImGui_EndPopup(ctx)
  end
end
-- Sample and Hold's editor, as Bitwig's: Input and Smoothing (light knobs), the rate (its value, the
-- knob, the timebase with a note), Restart Mode as three keys
function D.sh_editor(tr, li, lg, x, y, w, h, dl)
  local function pidx(n) return F.param_index_c(tr, li, n) end
  local pin, psm, prate, pmode, ptb, prs = pidx("Input"), pidx("Smoothing"), pidx("Rate (Hz)"), pidx("Mode"), pidx("Timebase"), pidx("Restart")
  if not (pin and psm and prate and pmode and ptb and prs) then return end
  local ink = 0xC8C8C8FF
  local function knob(p, id, cx, cy, rad, tip, sty)
    local v, base, modded, hv = D.tval(tr, li, lg, p, id, cx - rad - 3, cy - rad - 3, 2 * rad + 6, 2 * rad + 6, tip)
    local lo, hi = D.span(modded, tr, li, p, base)
    U.knob(dl, cx, cy, rad, base, v, modded, hv, lo, hi, sty)
  end
  local function label(t, cx, ly, col)
    local tw = r.ImGui_CalcTextSize(ctx, t) * 11 / 12
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, cx - tw / 2, ly, col or C.label, t)
  end
  -- Input and Smoothing
  local k1 = y + 4 + 14
  local ix, sx = x + w * 0.28, x + w * 0.72
  knob(pin, "##shin", ix, k1, 13, ("Input %d %% (route a modulator to it: it is taken at each step)"):format(math.floor(r.TrackFX_GetParam(tr, li, pin) * 100 + 0.5)), { light = true })
  label("Input", ix, k1 + 17)
  knob(psm, "##shsm", sx, k1, 13, ("Smoothing %d %%: a glide to the new value"):format(math.floor(r.TrackFX_GetParam(tr, li, psm) * 100 + 0.5)), { light = true })
  label("Smoothing", sx, k1 + 17)
  -- the rate: its value, the knob, the timebase (Hz, or a note value: synced)
  local k2 = y + math.max(78, h * 0.58)
  label("POLY", x + w / 2, k2 - 30, 0x5A5A5AFF)
  local vt = M.rate_txt(tr, li, prate)
  local vtw = r.ImGui_CalcTextSize(ctx, vt) * 11 / 12
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 26 - vtw / 2, k2 - 6, C.accent, vt)
  knob(prate, "##shrate", x + w / 2, k2, 12, "Rate " .. vt .. " (in Hz: the rate; in note values: how much faster or slower)")
  D.clock_box(tr, li, "##shtb", x + w - 42, k2 - 9, 38, 18, dl)
  -- Restart Mode: three keys, the one in use orange
  local ry = y + h - 20
  label("Restart Mode", x + w / 2, ry - 16, ink)
  local cur = math.floor(r.TrackFX_GetParam(tr, li, prs) + 0.5)
  local kw = (w - 12) / 3
  r.ImGui_DrawList_AddRectFilled(dl, x + 6, ry, x + w - 6, ry + 17, 0x0C0C0CFF, 2)
  for k, t in ipairs({ "Free", "Gate", "Sync" }) do
    local kx = x + 6 + (k - 1) * kw
    local hit, hv = D.nhit("##shrs" .. k, kx, ry, kw, 17, ({ "Free: its own clock", "Gate: from the start on each note", "Sync: from the start when the song starts" })[k])
    local tw = r.ImGui_CalcTextSize(ctx, t) * 11 / 12
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, kx + (kw - tw) / 2, ry + 2, cur == k - 1 and C.accent or (hv and C.text or 0x9A9A9AFF), t)
    if hit then M.nset(tr, li, prs, k - 1, "sample and hold restart") end
  end
  if r.ImGui_BeginPopup(ctx, "##tvmenu") then
    local m = S.tvm
    if m and m.lg == lg then M.menu_items(tr, lg, m.p, m.modded) end
    r.ImGui_EndPopup(ctx)
  end
end
-- Segments: the shape with its loop (blue), filled as Bitwig's; pos: where it plays (a dot)
D.SG_Y = 0xE8C547FF
function D.seg_shape(dl, pts, ls, le, gx, gy, gw, gh, on, pos, hseg)
  local function X(v) return gx + gw * v end
  local function Y(v) return gy + gh * (1 - v) end
  if le - ls > 0.001 then r.ImGui_DrawList_AddRectFilled(dl, X(ls), gy, X(le), gy + gh, on and 0x26356EFF or 0x30303AFF) end
  local n = math.max(8, math.floor(gw / 2))
  local fill = on and 0xC8A43C70 or 0x8A8A8A40
  for i = 0, n - 1 do
    local xa, xb = i / n, (i + 1) / n
    r.ImGui_DrawList_AddRectFilled(dl, X(xa), Y(M.rm_eval(pts, (xa + xb) / 2)), X(xb) + 0.5, gy + gh, fill)
  end
  for k = 1, #pts - 1 do                          -- (each line apart, so a step stays upright)
    local a, b = pts[k], pts[k + 1]
    for t8 = 0, 16 do
      local t = t8 / 16
      r.ImGui_DrawList_PathLineTo(dl, X(a.x + (b.x - a.x) * t), Y(a.y + (b.y - a.y) * M.rm_bend(t, a.b)))
    end
    r.ImGui_DrawList_PathStroke(dl, hseg == k and C.text or (on and D.SG_Y or C.dim), 0, hseg == k and 2 or 1.6)
  end
  if pos then
    local p = H.clamp(pos, 0, 1)
    r.ImGui_DrawList_AddCircleFilled(dl, X(p), Y(M.rm_eval(pts, p)), 3, C.text, 10)
  end
end
-- the play modes' icons (Bitwig's): one shot, hold, loop, ping pong
function D.seg_icon(dl, k, cx, cy, col)
  local function head(hx, hy, dir)
    r.ImGui_DrawList_AddLine(dl, hx - 4 * dir, hy - 4, hx, hy, col, 1.4)
    r.ImGui_DrawList_AddLine(dl, hx - 4 * dir, hy + 4, hx, hy, col, 1.4)
  end
  if k == 1 then
    r.ImGui_DrawList_AddLine(dl, cx - 8, cy, cx + 7, cy, col, 1.4)
    head(cx + 7, cy, 1)
  elseif k == 2 then
    r.ImGui_DrawList_PathArcTo(dl, cx, cy + 4, 7, math.pi, 2 * math.pi, 12)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.4)
  elseif k == 3 then
    r.ImGui_DrawList_AddLine(dl, cx - 8, cy - 2, cx + 4, cy - 2, col, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx - 8, cy + 2, cx + 4, cy + 2, col, 1.4)
    head(cx + 7, cy, 1)
  else
    r.ImGui_DrawList_AddLine(dl, cx - 8, cy - 3, cx + 7, cy - 3, col, 1.4)
    head(cx + 7, cy - 3, 1)
    r.ImGui_DrawList_AddLine(dl, cx - 7, cy + 3, cx + 8, cy + 3, col, 1.4)
    head(cx - 7, cy + 3, -1)
  end
end
-- the curves' list in a popup, for any curve editor: the ready shapes, your own (click: take it),
-- Save as, and Rename / Delete for your own curve that is showing. apply(curve) takes one.
-- key: the editor's own (its FX's GUID); it keeps the name taken last there
function D.cv_items(maxn, factory, pts, ls, le, apply, key)
  S.cvlast = S.cvlast or {}
  local list = CV.list(maxn, factory)
  local ci = CV.find(list, pts, ls, le, S.cvlast[key])
  local cur = ci and list[ci]
  if r.ImGui_IsWindowAppearing(ctx) then
    S.cvbuf = cur and not cur.factory and cur.name or ""
    S.cvren = cur and not cur.factory and cur.name or ""
  end
  local mine = false
  for k, c in ipairs(list) do
    if k == 1 and c.factory then U.text_col(C.dim, "READY SHAPES") end
    if not c.factory and not mine then
      mine = true
      if k > 1 then r.ImGui_Separator(ctx) end
      U.text_col(C.dim, "MY CURVES")
    end
    r.ImGui_PushID(ctx, k)
    if r.ImGui_MenuItem(ctx, c.name, nil, k == ci) then S.cvlast[key] = c.name; apply(c) end
    r.ImGui_PopID(ctx)
  end
  r.ImGui_Separator(ctx)
  U.text_col(C.dim, "Save this curve as")
  r.ImGui_SetNextItemWidth(ctx, 150)
  if S.cvfocus then S.cvfocus = nil; r.ImGui_SetKeyboardFocusHere(ctx) end
  local chg, buf = r.ImGui_InputText(ctx, "##cvsave", S.cvbuf or "")
  if chg then S.cvbuf = buf end
  local enter = r.ImGui_IsItemDeactivated(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false)
  r.ImGui_SameLine(ctx)
  local name = (S.cvbuf or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if (U.sbtn("Save") or enter) and name ~= "" then
    if CV.store(name, pts, ls, le, factory) then S.cvlast[key] = name; r.ImGui_CloseCurrentPopup(ctx) end
  end
  if name ~= "" and CV.named(name) then U.text_col(C.dim, "(replaces your curve " .. name .. ")") end
  if cur and not cur.factory then
    r.ImGui_Separator(ctx)
    U.text_col(C.dim, "Rename " .. cur.name)
    r.ImGui_SetNextItemWidth(ctx, 150)
    local rc, rb = r.ImGui_InputText(ctx, "##cvren", S.cvren or "")
    if rc then S.cvren = rb end
    if r.ImGui_IsItemDeactivated(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
      CV.rename(cur, S.cvren, factory)
      S.cvlast[key] = cur.name
    end
    r.ImGui_SameLine(ctx)
    if U.sbtn("Rename") then CV.rename(cur, S.cvren, factory); S.cvlast[key] = cur.name end
    if r.ImGui_MenuItem(ctx, "Delete " .. cur.name) then CV.delete(cur) end
  end
end
-- Segments' curve row under its shape: < the curve's name > (click: the list) and Save
function D.seg_curves(tr, li, pts, ls, le, x, y, w, dl)
  S.cvlast = S.cvlast or {}
  local key = r.TrackFX_GetFXGUID(tr, li) or "sg"
  local list = CV.list(16, M.SG_SHAPES)
  local ci = CV.find(list, pts, ls, le, S.cvlast[key])
  local function take(c)
    S.cvlast[key] = c.name
    r.Undo_BeginBlock2(0)
    M.sg_set(tr, li, CV.copy(c.pts), c.ls or 1, c.le or 1)
    r.Undo_EndBlock2(0, "Devices: segments curve " .. c.name, -1)
  end
  for _, d in ipairs({ -1, 1 }) do
    local ax = d < 0 and x or x + w - 40
    local hit, hv = D.nhit("##sgcva" .. d, ax, y, 12, 16, d < 0 and "The previous curve" or "The next curve")
    local col = hv and C.text or C.dim
    local cx, cy = ax + 6, y + 8
    if d < 0 then r.ImGui_DrawList_AddTriangleFilled(dl, cx + 2.5, cy - 4, cx + 2.5, cy + 4, cx - 2.5, cy, col)
    else r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2.5, cy - 4, cx - 2.5, cy + 4, cx + 2.5, cy, col) end
    if hit then take(list[ci and ((ci - 1 + d) % #list + 1) or (d > 0 and 1 or #list)]) end
  end
  local nx, nw = x + 14, w - 56
  local nh, nhv = D.nhit("##sgcvn", nx, y, nw, 16, "Click: the curves (ready shapes and your own), Save, Rename, Delete")
  r.ImGui_DrawList_AddRectFilled(dl, nx, y, nx + nw, y + 16, nhv and 0x3A3A3AFF or 0x2C2C2CFF, 2)
  local nm = ci and list[ci].name or "Custom"
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, nx + 4, y + 2, ci and C.text or C.dim, H.fit(nm, nw - 8))
  if nh then r.ImGui_OpenPopup(ctx, "##sgcv") end
  local sh, shv = D.nhit("##sgcvs", x + w - 26, y, 26, 16, "Save this curve (for Segments and Remap)")
  r.ImGui_DrawList_AddRectFilled(dl, x + w - 26, y, x + w, y + 16, shv and 0x3A3A3AFF or 0x2C2C2CFF, 2)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + w - 23, y + 2, shv and C.text or C.dim, "Save")
  if sh then S.cvfocus = true; r.ImGui_OpenPopup(ctx, "##sgcv") end
  if r.ImGui_BeginPopup(ctx, "##sgcv") then
    D.cv_items(16, M.SG_SHAPES, pts, ls, le, take, key)
    r.ImGui_EndPopup(ctx)
  end
end
-- Segments' editor, as Bitwig's: the shape (drag points and lines, double-click for a point more or
-- less, drag the loop's edges, right-click: shapes), the play modes and +-, the rate, Smooth with its
-- lag, and our Trigger where Bitwig shows POLY
function D.seg_editor(tr, li, lg, x, y, w, h, dl)
  local pts, ls, le = M.sg_get(tr, li)
  local function pidx(n) return F.param_index_c(tr, li, n) end
  local prate, pmode, ptrig, psm, plag = pidx("Rate (Hz)"), pidx("Mode"), pidx("Trigger"), pidx("Smooth"), pidx("Lag (ms)")
  if not (pts and prate and pmode and ptrig and psm and plag) then
    r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 6, y + 10, C.dim, "Reopen the project.")
    return
  end
  local ink, off = 0xC8C8C8FF, 0x8A8A8AFF
  local gx, gy, gw = x + 6, y + 2, w - 22
  local gh = math.max(36, h - 120)
  local function X(v) return gx + gw * v end
  local function Y(v) return gy + gh * (1 - v) end
  r.ImGui_SetCursorScreenPos(ctx, gx - 4, gy - 2)
  r.ImGui_InvisibleButton(ctx, "##sgg", gw + 8, gh + 4)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near, nd = nil, 8 * 8
  for k, e in ipairs(pts) do
    local dd = (mx - X(e.x)) ^ 2 + (my - Y(e.y)) ^ 2
    if dd < nd then near, nd = k, dd end
  end
  local edge
  if not near then
    if math.abs(mx - X(le)) <= 4 then edge = "le" elseif math.abs(mx - X(ls)) <= 4 then edge = "ls" end
  end
  local fx = H.clamp((mx - gx) / gw, 0, 1)
  local seg = 1
  while seg < #pts - 1 and fx >= pts[seg + 1].x do seg = seg + 1 end
  local function save(desc)
    r.Undo_BeginBlock2(0)
    M.sg_set(tr, li, pts, ls, le)
    r.Undo_EndBlock2(0, "Devices: segments " .. desc, -1)
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if near then
      if near > 1 and near < #pts then table.remove(pts, near); save("shape") end
    elseif #pts < 16 then
      table.insert(pts, seg + 1, { x = fx, y = H.clamp(1 - (my - gy) / gh, 0, 1), b = 0 })
      save("shape")
    else
      H.say("Segments has at most 16 points")
    end
    S.sgdrag = nil
  elseif r.ImGui_IsItemActivated(ctx) then
    S.sgdrag = { k = near, edge = (not near) and edge or nil, seg = seg, moved = false }
    if S.sgdrag.edge then S.sgdrag.v = S.sgdrag.edge == "le" and le or ls end
  end
  local d = S.sgdrag
  if act and d and not (d.k and not pts[d.k]) and pts[(d.seg or 1) + 1] then
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    if dx ~= 0 or dy ~= 0 then
      local fine = H.mods() and 0.1 or 1
      if d.k then
        local e = pts[d.k]
        d.x, d.y = (d.x or e.x) + dx / gw * fine, (d.y or e.y) - dy / gh * fine
        if d.k == 1 then e.x = 0 elseif d.k == #pts then e.x = 1
        else e.x = H.clamp(d.x, pts[d.k - 1].x, pts[d.k + 1].x) end
        e.y = H.clamp(d.y, 0, 1)
      elseif d.edge then
        d.v = H.clamp(d.v + dx / gw * fine, 0, 1)
        local v = d.v
        if fine == 1 then                           -- (it snaps to a point near it; Shift: free)
          for _, e in ipairs(pts) do if math.abs(X(e.x) - X(v)) <= 4 then v = e.x end end
        end
        if d.edge == "le" then le = v else ls = v end
        if ls > le then ls, le = le, ls; d.edge = d.edge == "le" and "ls" or "le" end
      else
        local e = pts[d.seg]
        local up = pts[d.seg + 1].y >= e.y and 1 or -1
        e.b = H.clamp(e.b + dy / 90 * up * fine, -1, 1)
      end
      M.sg_set(tr, li, pts, ls, le)
      d.moved = true
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if d and d.moved then r.Undo_OnStateChangeEx2(0, "Devices: segments shape", 2, -1) end
    S.sgdrag = nil
  end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##sgmenu") end
  r.ImGui_DrawList_AddRectFilled(dl, gx, gy, gx + gw, gy + gh, C.headbox, 2)
  local hseg = (hov and not near and not edge and not act) and seg or (d and not d.k and not d.edge and d.seg) or nil
  D.seg_shape(dl, pts, ls, le, gx, gy, gw, gh, true, r.TrackFX_GetParam(tr, li, 10), hseg)
  for k, e in ipairs(pts) do
    local on = (d and d.k == k) or (not act and near == k and hov)
    r.ImGui_DrawList_AddCircleFilled(dl, X(e.x), Y(e.y), on and 4 or 2.5, on and C.text or D.SG_Y, 10)
  end
  local de = (d and d.edge) or (hov and not act and edge)
  if de then
    local ex = X(de == "le" and le or ls)
    r.ImGui_DrawList_AddLine(dl, ex, gy, ex, gy + gh, C.text, 1.5)
  end
  if hov and not act then
    r.ImGui_SetTooltip(ctx, near and ((near > 1 and near < #pts) and "Drag: move. Double-click: remove" or "Drag: up and down")
      or edge and "Drag: the loop's " .. (edge == "le" and "end" or "start") .. " (it snaps to a point; Shift: free)"
      or "Drag a line: bend it. Double-click: a new point. Right-click: shapes")
  end
  if r.ImGui_BeginPopup(ctx, "##sgmenu") then
    for _, sh in ipairs(M.SG_SHAPES) do
      if r.ImGui_MenuItem(ctx, sh[1]) then
        pts = {}
        for k, e in ipairs(sh[2]) do pts[k] = { x = e.x, y = e.y, b = e.b } end
        ls, le = sh[3], sh[4]
        save("shape")
      end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Invert") then
      for _, e in ipairs(pts) do e.y = 1 - e.y end
      save("shape")
    end
    if r.ImGui_MenuItem(ctx, "Reverse") then
      local np = {}
      for k = #pts, 1, -1 do np[#np + 1] = { x = 1 - pts[k].x, y = pts[k].y, b = k > 1 and -pts[k - 1].b or 0 } end
      pts, ls, le = np, 1 - le, 1 - ls
      save("shape")
    end
    if r.ImGui_MenuItem(ctx, "No loop", nil, le - ls <= 0.001) then ls, le = 1, 1; save("loop") end
    r.ImGui_EndPopup(ctx)
  end
  -- the output, as Bitwig's thin meter at the right
  local ov = r.TrackFX_GetParam(tr, li, 0)
  local mx0 = x + w - 11
  r.ImGui_DrawList_AddRectFilled(dl, mx0, gy, mx0 + 5, gy + gh, 0x1A1A1AFF)
  r.ImGui_DrawList_AddRectFilled(dl, mx0, gy + (1 - ov) * gh, mx0 + 5, gy + gh, 0xC0502AFF)
  r.ImGui_DrawList_AddRectFilled(dl, mx0, gy + (1 - ov) * gh, mx0 + 5, gy + (1 - ov) * gh + 2, 0xF07A5AFF)
  -- the curve presets (Alain)
  D.seg_curves(tr, li, pts, ls, le, x + 6, gy + gh + 4, w - 12, dl)
  -- the play modes and +-
  local ky = gy + gh + 26
  local kw = (w - 12) / 5
  local cur = math.floor(r.TrackFX_GetParam(tr, li, pmode) + 0.5)
  local tips = { "One shot: once through", "Hold: waits at the loop's end while the note is held",
    "Loop: repeats the loop while the note is held", "Ping pong: back and forth in the loop while the note is held" }
  for k = 1, 4 do
    local kx = x + 6 + (k - 1) * kw
    local hit, hv = D.nhit("##sgm" .. k, kx, ky, kw, 16, tips[k])
    D.seg_icon(dl, k, kx + kw / 2, ky + 8, cur == k - 1 and D.SG_Y or (hv and C.text or off))
    if hit then M.nset(tr, li, pmode, k - 1, "segments mode") end
  end
  local bip = M.bipolar(tr, li)
  local bx = x + 6 + 4 * kw
  local bh, bhv = D.nhit("##sgbip", bx, ky, kw, 16, bip and "Bipolar: around the value" or "Unipolar: up from the value")
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 13, bx + kw / 2 - 4, ky + 1, bip and D.SG_Y or (bhv and C.text or off), "\u{00B1}")
  if bh then M.set_bipolar(tr, lg, not bip) end
  local function knob(p, id, cx, cy, rad, tip)
    local v, base, modded, hv = D.tval(tr, li, lg, p, id, cx - rad - 3, cy - rad - 3, 2 * rad + 6, 2 * rad + 6, tip)
    U.knob(dl, cx, cy, rad, base, v, modded, hv, D.span(modded, tr, li, p, base))
  end
  -- the rate: its value, the knob, the clock
  local y2 = ky + 16 + 15
  local vt = M.rate_txt(tr, li, prate)
  local vtw = r.ImGui_CalcTextSize(ctx, vt) * 11 / 12
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 24 - vtw / 2, y2 - 6, C.accent, vt)
  knob(prate, "##sgrate", x + w / 2, y2, 11, "Rate " .. vt .. " (in Hz: the whole shape a second; in note values: how much faster or slower)")
  D.clock_box(tr, li, "##sgclk", x + w - 46, y2 - 8, 42, 16, dl)
  -- Smooth (the slash) with its lag, and the trigger
  local y3 = y2 + 30
  local sm = r.TrackFX_GetParam(tr, li, psm) >= 0.5
  local sh, shv = D.nhit("##sgsm", x + 6, y3 - 9, 22, 18, sm and "Smooth: on (the lag glides the output)" or "Smooth: off")
  r.ImGui_DrawList_AddLine(dl, x + 10, y3 + 6, x + 22, y3 - 6, sm and D.SG_Y or (shv and C.text or off), 1.6)
  if sh then M.nset(tr, li, psm, sm and 0 or 1, "segments smooth") end
  local lx = x + w * 0.42
  local lag = r.TrackFX_GetParam(tr, li, plag)
  knob(plag, "##sglag", lx, y3 - 2, 9, ("Lag Time %.1f ms"):format(lag))
  local lt = lag >= 100 and ("%d ms"):format(math.floor(lag + 0.5)) or ("%.1f ms"):format(lag)
  local ltw = r.ImGui_CalcTextSize(ctx, lt) * 10 / 12
  r.ImGui_DrawList_AddTextEx(dl, font, 10, lx - ltw / 2, y3 + 9, sm and ink or off, lt)
  local tr0 = math.floor(r.TrackFX_GetParam(tr, li, ptrig) + 0.5)
  local tnames = { "Note", "Free", "Sync" }
  local dx0, dw = x + w - 50, 46
  local th, thv = D.nhit("##sgtrig", dx0, y3 - 8, dw, 16, "Trigger: Note (per note), Free (it runs, as an LFO) or Sync (from the start when the song starts)")
  r.ImGui_DrawList_AddRectFilled(dl, dx0, y3 - 8, dx0 + dw, y3 + 8, thv and 0x3A3A3AFF or 0x2C2C2CFF, 2)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx0 + 4, y3 - 6, ink, tnames[tr0 + 1] or "?")
  r.ImGui_DrawList_AddTriangleFilled(dl, dx0 + dw - 9, y3 - 1, dx0 + dw - 4, y3 - 1, dx0 + dw - 6.5, y3 + 2, C.dim)
  if th then r.ImGui_OpenPopup(ctx, "##sgtrigm") end
  if r.ImGui_BeginPopup(ctx, "##sgtrigm") then
    for k, t in ipairs({ "Note (per note)", "Free (runs as an LFO)", "Sync (from the start when the song starts)" }) do
      if r.ImGui_MenuItem(ctx, t, nil, k - 1 == tr0) then M.nset(tr, li, ptrig, k - 1, "segments trigger") end
    end
    r.ImGui_EndPopup(ctx)
  end
  if r.ImGui_BeginPopup(ctx, "##tvmenu") then
    local m = S.tvm
    if m and m.lg == lg then M.menu_items(tr, lg, m.p, m.modded) end
    r.ImGui_EndPopup(ctx)
  end
end
-- a modulator's presets from its name (Alain): a click on the name lists the presets of its kind,
-- the arrows beside it take the previous / next one. tx, tw: the name's place and width.
function D.mpick(tr, li, kind, plist, tx, y, tw, dl)
  local _, cur = r.TrackFX_GetNamedConfigParm(tr, li, "renamed_name")
  -- (the kind's own settings first, so the arrows also go back to it)
  local list = { { name = (MODS[kind] and MODS[kind].label) or kind, kind = kind, default = true } }
  for _, pr in ipairs(plist) do list[#list + 1] = pr end
  local ci = (not cur or cur == "" or cur == list[1].name) and 1 or nil
  for k, pr in ipairs(list) do if k > 1 and pr.name == cur then ci = k end end
  local function take(k) local pr = list[k]; H.later(function() MP.apply(tr, li, pr) end) end
  r.ImGui_SetCursorScreenPos(ctx, tx - 2, y + 1)
  if r.ImGui_InvisibleButton(ctx, "##mpname", math.max(4, tw + 4), 16) then r.ImGui_OpenPopup(ctx, "##mpick") end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_DrawList_AddLine(dl, tx, y + 17, tx + tw, y + 17, C.accent, 1)
    r.ImGui_SetTooltip(ctx, "Click: choose a preset of this " .. ((MODS[kind] and MODS[kind].menu) or kind)
      .. " (" .. #plist .. ", and its own settings)\nThe arrows: the previous / next preset")
  end
  for _, d in ipairs({ -1, 1 }) do
    local ax = d < 0 and tx - 14 or tx + tw + 4
    r.ImGui_SetCursorScreenPos(ctx, ax, y + 2)
    if r.ImGui_InvisibleButton(ctx, "##mpa" .. d, 10, 14) then
      take(ci and ((ci - 1 + d) % #list + 1) or (d > 0 and 1 or #list))
    end
    local col = r.ImGui_IsItemHovered(ctx) and C.text or C.dim
    local cx, cy = ax + 5, y + 9
    if d < 0 then r.ImGui_DrawList_AddTriangleFilled(dl, cx + 2.5, cy - 4, cx + 2.5, cy + 4, cx - 2.5, cy, col)
    else r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2.5, cy - 4, cx - 2.5, cy + 4, cx + 2.5, cy, col) end
  end
  if r.ImGui_BeginPopup(ctx, "##mpick") then
    U.text_col(C.dim, "PRESETS")
    for k, pr in ipairs(list) do
      r.ImGui_PushID(ctx, k)
      if r.ImGui_MenuItem(ctx, pr.name, nil, k == ci) then take(k) end
      r.ImGui_PopID(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
end
function D.mexp(tr, li, lg, kind, x, y, w, h, dl)
  r.ImGui_PushID(ctx, "mexp" .. lg)
  -- the name: a preset's (Alain) else the kind's; with presets of this kind, < > beside it step
  -- through them and a click on it lists them
  local plist = kind ~= "ext" and MP.of_kind(kind) or {}
  local arr = #plist > 0 and 14 or 0
  local title = H.fit(MP.title(tr, li, kind), w - 84 - 2 * arr)
  local tw = r.ImGui_CalcTextSize(ctx, title)
  -- (in a narrow editor to the left, clear of the three dots)
  local ttx = x + (w - tw) / 2
  if EXTRA[kind] then ttx = math.max(x + 2 + arr, math.min(ttx, x + w - 22 - arr - tw * 12 / 11)) end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, ttx, y + 3, C.accent, title)
  if #plist > 0 then D.mpick(tr, li, kind, plist, ttx, y, tw * 12 / 11, dl) end
  if EXTRA[kind] then
    r.ImGui_SetCursorScreenPos(ctx, x + w - 20, y + 2)
    if r.ImGui_InvisibleButton(ctx, "##more", 18, 14) then r.ImGui_OpenPopup(ctx, "##extra") end
    local mh = r.ImGui_IsItemHovered(ctx)
    for k = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, x + w - 11 + k * 4, y + 9, 1.4, mh and C.text or C.dim, 6) end
    if mh then r.ImGui_SetTooltip(ctx, "More settings") end
    if r.ImGui_BeginPopup(ctx, "##extra") then
      D.extra_items(tr, li, lg, EXTRA[kind])
      r.ImGui_EndPopup(ctx)
    end
  end
  local by = y + 20
  if kind == "ext" then
    -- a plug-in: its remote control pages (the same ones it has as a device), its window, its outputs
    local open = r.TrackFX_GetOpen(tr, li)
    local wh, whov = D.nhit("##exwin", x + w - 22, y + 1, 18, 16, open and "Close the plug-in window" or "Open the plug-in window")
    U.window(dl, x + w - 13, y + 9, open and C.accent or (whov and C.text or C.icon), open)
    if wh then r.TrackFX_Show(tr, li, open and 2 or 3) end
    local oh, ohov = D.nhit("##exout", x + 2, y + 2, 42, 14, "Its outputs: which parameters move")
    r.ImGui_DrawList_AddTextEx(dl, font, 10, x + 4, y + 4, ohov and C.text or C.dim, "Outputs")
    if oh then S.extout_open = lg end
    r.ImGui_PushFont(ctx, font, 12)
    local pl, page = D.remote(tr, li, lg, x + 6, by + 5, RPW - 16, dl)
    r.ImGui_PopFont(ctx)
    D.preset_menu(tr, li)
    D.card_menus(tr, li, lg, pl, page)
    if S.guid == lg then                        -- (its device stays the selected one)
      local ow = S.lfo_owner[lg]
      S.guid = ow ~= "TRACK" and ow or nil
    end
  elseif kind == "random" then
    D.random_editor(tr, li, lg, x, by, w, h - 20, dl)
  elseif kind == "sh" then
    D.sh_editor(tr, li, lg, x, by, w, h - 20, dl)
  elseif kind == "segments" then
    D.seg_editor(tr, li, lg, x, by, w, h - 20, dl)
  elseif kind == "adsr" then
    D.adsr_editor(tr, li, x, by, w, h - 20, dl)
  elseif kind == "midi" then
    D.midi_editor(tr, li, x, by, w, h - 20, dl)
  elseif kind == "macro4" or kind == "macro8" then
    D.macro4_editor(tr, li, lg, x, by, w, h - 20, dl, kind == "macro8" and 8 or 4)
  else
    r.ImGui_PushFont(ctx, font, 12)
    D.modpage(tr, lg, x + 4, by + 2, w - 8, dl)
    r.ImGui_PopFont(ctx)
    if kind == "follower" then D.follower_meter(tr, li, x + 8, y + h - 18, w - 16, dl) end
  end
  r.ImGui_PopID(ctx)
end

-- the Follower's input: what it hears, -60..0 dB, with the number (no sound = it stays at 0)
function D.follower_meter(tr, li, x, y, w, dl)
  local lp = F.param_index_c(tr, li, "Level (dB)")
  if not lp then
    r.ImGui_DrawList_AddText(dl, x, y, C.dim, "(reopen the project for the input meter)")
    return
  end
  local db = r.TrackFX_GetParam(tr, li, lp)
  local t = H.clamp((db + 60) / 60, 0, 1)
  local mx = x + 44
  r.ImGui_DrawList_AddText(dl, x, y, C.label, "Input")
  r.ImGui_DrawList_AddRectFilled(dl, mx, y + 3, x + w - 52, y + 11, C.headbox, 2)
  r.ImGui_DrawList_AddRectFilled(dl, mx, y + 3, mx + (x + w - 52 - mx) * t, y + 11, t > 0.95 and C.bad or C.mod, 2)
  local txt = db <= -119 and "silence" or ("%.1f dB"):format(db)
  local tw = r.ImGui_CalcTextSize(ctx, txt)
  r.ImGui_DrawList_AddText(dl, x + w - tw, y, db <= -119 and C.bad or C.text, txt)
end

-- ADSR: the envelope as a graph with A, D, S and R to drag (times on a square-root scale), the
-- output as a meter, and the four knobs under it (as Bitwig's)
function D.adsr_editor(tr, li, x, y, w, h, dl)
  local function P(n) return F.param_index_c(tr, li, n) end
  local pa, pd, ps, pr = P("Attack (ms)"), P("Decay (ms)"), P("Sustain"), P("Release (ms)")
  if not (pa and pd and ps and pr) then return end
  local gx, gy, gw, gh = x + 6, y, w - 26, h - SH - 6
  r.ImGui_DrawList_AddRectFilled(dl, gx, gy, gx + gw, gy + gh, C.headbox, 3)
  for k = 1, 5 do r.ImGui_DrawList_AddLine(dl, gx + k * gw / 6, gy, gx + k * gw / 6, gy + gh, C.grid, 1) end
  for k = 1, 3 do r.ImGui_DrawList_AddLine(dl, gx, gy + k * gh / 4, gx + gw, gy + k * gh / 4, C.grid, 1) end
  -- everything in REAPER's normalized 0..1, as the knobs: the points wrote milliseconds with
  -- TrackFX_SetParam to the JSFX's log sliders, and dragging a point crashed REAPER (2026-11-26)
  local seg, hold = math.max(10, gw * 0.27), gw * 0.19
  local na, nd, su, nr = r.TrackFX_GetParamNormalized(tr, li, pa), r.TrackFX_GetParamNormalized(tr, li, pd),
    r.TrackFX_GetParamNormalized(tr, li, ps), r.TrackFX_GetParamNormalized(tr, li, pr)
  local yt, yb = gy + 10, math.max(gy + 20, gy + gh - 8)
  local xA = gx + na * seg
  local xD = xA + nd * seg
  local ys = yb - su * (yb - yt)
  local xS = xD + hold
  local xR = xS + nr * seg
  r.ImGui_DrawList_PathLineTo(dl, gx, yb)
  r.ImGui_DrawList_PathLineTo(dl, xA, yt)
  r.ImGui_DrawList_PathLineTo(dl, xD, ys)
  r.ImGui_DrawList_PathLineTo(dl, xS, ys)
  r.ImGui_DrawList_PathLineTo(dl, xR, yb)
  r.ImGui_DrawList_PathStroke(dl, C.env, 0, 2)
  -- the handles
  local function handle(id, hx, hy, letter, fn)
    r.ImGui_SetCursorScreenPos(ctx, hx - 8, hy - 8)
    r.ImGui_InvisibleButton(ctx, id, 16, 16)
    local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if act then
      S.drag = "ADSR"                         -- (no modulation scan while dragging)
      local dx, dy = r.ImGui_GetMouseDelta(ctx)
      if dx ~= 0 or dy ~= 0 then fn(dx * (H.mods() and 0.1 or 1), dy * (H.mods() and 0.1 or 1)) end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      S.drag = nil
      r.Undo_OnStateChangeEx2(0, "Devices: ADSR", 2, -1)
    end
    r.ImGui_DrawList_AddCircleFilled(dl, hx, hy, (hov or act) and 7.5 or 6.5, C.env, 16)
    local tw2, th2 = r.ImGui_CalcTextSize(ctx, letter)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, hx - tw2 / 2 + 0.5, hy - th2 / 2 + 1, C.env_text, letter)
    if hov and not act then r.ImGui_SetTooltip(ctx, select(2, r.TrackFX_GetFormattedParamValue(tr, li,
      ({ A = pa, D = pd, S = ps, R = pr })[letter], ""))) end
  end
  local function put(p, v)                    -- a real, finite change only, normalized
    if v ~= v or v == math.huge or v == -math.huge then return end
    v = H.clamp(v, 0, 1)
    if math.abs(r.TrackFX_GetParamNormalized(tr, li, p) - v) > 1e-5 then r.TrackFX_SetParamNormalized(tr, li, p, v) end
  end
  local span = math.max(1, yb - yt)
  handle("##hA", xA, yt, "A", function(dx) put(pa, na + dx / seg) end)
  handle("##hD", xD, ys, "D", function(dx, dy)
    put(pd, nd + dx / seg)
    put(ps, su - dy / span)
  end)
  handle("##hS", xS, ys, "S", function(_, dy) put(ps, su - dy / span) end)
  handle("##hR", xR, yb, "R", function(dx) put(pr, nr + dx / seg) end)
  -- the output, as a meter
  local out = F.param_index_cached(tr, li)
  local v = r.TrackFX_GetParamNormalized(tr, li, out)
  local mx = gx + gw + 6
  r.ImGui_DrawList_AddRectFilled(dl, mx, gy, mx + 8, gy + gh, C.headbox, 2)
  r.ImGui_DrawList_AddRectFilled(dl, mx + 1, gy + gh - v * gh, mx + 7, gy + gh, C.meter, 1)
  r.ImGui_DrawList_AddRectFilled(dl, mx + 1, gy + gh - v * gh, mx + 7, gy + gh - v * gh + 2, C.accent)
  -- the knobs
  local kx = x + (w - 4 * SLOT) / 2
  local ky = y + h - SH
  D.mknob(tr, li, pa, "A", kx, ky, dl)
  D.mknob(tr, li, pd, "D", kx + SLOT, ky, dl)
  D.mknob(tr, li, ps, "S", kx + 2 * SLOT, ky, dl)
  D.mknob(tr, li, pr, "R", kx + 3 * SLOT, ky, dl)
end

-- MIDI: Message (CC / PRESSURE / BEND / VELOCITY), Controller (drag the number, or Learn CC),
-- Channel (All, or one), as Bitwig's
function D.midi_editor(tr, li, x, y, w, h, dl)
  local function P(n) return F.param_index_c(tr, li, n) end
  local pt, pc, pch, pl = P("Type"), P("CC"), P("Channel"), P("Learn")
  if not (pt and pc and pch) then return end
  local lx, vx = x + 8, x + 86
  local function label(t, ly) r.ImGui_DrawList_AddText(dl, lx, ly, C.label, t) end
  -- Message
  label("Message", y + 2)
  local cxm, cym = lx + 16, y + 34                   -- a MIDI socket
  r.ImGui_DrawList_AddCircle(dl, cxm, cym, 9, C.label, 20, 1.4)
  for k = 0, 4 do
    local an = math.pi * (0.95 + k * 0.275)
    r.ImGui_DrawList_AddCircleFilled(dl, cxm + math.cos(an) * 5, cym - math.sin(an) * 5 * -1, 1.2, C.label, 6)
  end
  local t = math.floor(r.TrackFX_GetParam(tr, li, pt) + 0.5)
  local opts = { { 0, "CC" }, { 2, "PRESSURE" }, { 1, "BEND" }, { 3, "VELOCITY" } }
  for n, o in ipairs(opts) do
    local oy = y + 2 + (n - 1) * 15
    local ow = r.ImGui_CalcTextSize(ctx, o[2])
    r.ImGui_SetCursorScreenPos(ctx, vx, oy)
    if r.ImGui_InvisibleButton(ctx, "##msg" .. n, math.max(1, w - (vx - x) - 6), 14) then
      r.TrackFX_SetParam(tr, li, pt, o[1])
      r.Undo_OnStateChangeEx2(0, "Devices: MIDI message", 2, -1)
    end
    local hov = r.ImGui_IsItemHovered(ctx)
    local on = t == o[1]
    local cx = vx + (w - (vx - x) - 6 - ow) / 2
    r.ImGui_DrawList_AddText(dl, cx, oy, on and C.accent or (hov and C.text or C.label), o[2])
    if on then r.ImGui_DrawList_AddLine(dl, cx, oy + 14, cx + ow, oy + 14, C.accent, 1) end
  end
  -- Controller
  local cyy = y + 68
  label("Controller", cyy)
  local cc = math.floor(r.TrackFX_GetParam(tr, li, pc) + 0.5)
  local learning = pl and r.TrackFX_GetParam(tr, li, pl) >= 0.5
  local ctext = learning and "..." or ("CC" .. cc)
  local ctw = r.ImGui_CalcTextSize(ctx, ctext)
  r.ImGui_SetCursorScreenPos(ctx, vx, cyy)
  r.ImGui_InvisibleButton(ctx, "##ccnum", math.max(1, w - (vx - x) - 6), 15)
  if r.ImGui_IsItemActive(ctx) then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    if dy ~= 0 then
      S.ccacc = (S.ccacc or 0) - dy / 4
      local step = S.ccacc >= 1 and math.floor(S.ccacc) or (S.ccacc <= -1 and -math.floor(-S.ccacc) or 0)
      if step ~= 0 then
        S.ccacc = S.ccacc - step
        r.TrackFX_SetParam(tr, li, pc, H.clamp(cc + step, 0, 127))
      end
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then S.ccacc = 0; r.Undo_OnStateChangeEx2(0, "Devices: MIDI controller", 2, -1) end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Drag up or down for the controller number") end
  r.ImGui_DrawList_AddText(dl, vx + (w - (vx - x) - 6 - ctw) / 2, cyy, t == 0 and C.accent or C.dim, ctext)
  if pl then
    r.ImGui_SetCursorScreenPos(ctx, vx, cyy + 20)
    if U.key("learncc", "Learn CC", learning, w - (vx - x) - 6, 22, "The next CC that comes in becomes the controller") then
      r.TrackFX_SetParam(tr, li, pl, learning and 0 or 1)
    end
  end
  -- Channel
  local chy = y + 124
  label("Channel", chy + 3)
  local chan = math.floor(r.TrackFX_GetParam(tr, li, pch) + 0.5)
  local bw = (w - (vx - x) - 10) / 2
  r.ImGui_SetCursorScreenPos(ctx, vx, chy)
  if U.key("chall", "All", chan == 0, bw, 20, "Every channel") then r.TrackFX_SetParam(tr, li, pch, 0) end
  r.ImGui_SetCursorScreenPos(ctx, vx + bw + 4, chy)
  if U.key("chone", "Ch " .. (chan > 0 and chan or S.mchan or 1), chan > 0, bw, 20, "One channel (click: choose)") then
    r.ImGui_OpenPopup(ctx, "##chpop")
  end
  if r.ImGui_BeginPopup(ctx, "##chpop") then
    for k = 1, 16 do
      if r.ImGui_MenuItem(ctx, "Channel " .. k, nil, chan == k) then
        r.TrackFX_SetParam(tr, li, pch, k)
        S.mchan = k
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- Macro-4: the four knobs under each other, each with its name (double-click: rename; kept in
-- the track)
function M.macro_name(tr, lg, k)
  local _, n = r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_MN_" .. (lg:gsub("[{}]", "")) .. "_" .. k, "", false)
  return n ~= "" and n or ("Macro " .. k)
end
function D.macro4_editor(tr, li, lg, x0, y, w0, h, dl, n)   -- (n: 4, or 8 in two columns)
  local rowh = h / 4
  local w = w0 / (n / 4)
  for k = 1, n do
    local p = F.param_index_c(tr, li, "Macro " .. k)
    if p then
      local x = x0 + (k - 1) // 4 * w
      local ry = y + (k - 1) % 4 * rowh
      local cx, cy = x + w / 2, ry + rowh / 2 - 6
      local rad = math.max(7, math.min(12, rowh / 2 - 12))
      -- its polarity, a small plus-minus at the right of the knob (Bitwig's); before the knob: of two
      -- overlapping items the first one gets the mouse
      local bip = M.bipolar(tr, li, p)
      local bh, bhov = D.nhit("##mbip" .. k, cx + rad + 6, cy - 9, 14, 16, bip and "Bipolar: its routes swing around the value\nClick: unipolar"
        or "Unipolar: its routes go up from the value\nClick: bipolar")
      do
        local px, py = cx + rad + 13, cy - 2
        local pc = bip and C.accent or (bhov and C.text or 0x8A8A8AFF)
        r.ImGui_DrawList_AddLine(dl, px - 3.5, py, px + 3.5, py, pc, 1.2)
        r.ImGui_DrawList_AddLine(dl, px, py - 3.5, px, py + 3.5, pc, 1.2)
        r.ImGui_DrawList_AddLine(dl, px - 3.5, py + 6, px + 3.5, py + 6, pc, 1.2)
      end
      if bh then M.set_bipolar(tr, lg, not bip, p) end
      r.ImGui_SetCursorScreenPos(ctx, x + 4, ry)
      r.ImGui_InvisibleButton(ctx, "##mk" .. k, math.max(1, w - 8), math.max(1, rowh - 16))
      local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
      local v = r.TrackFX_GetParam(tr, li, p)
      local modded = (S.mods[lg] or {})[p]
      local base = modded and (F.base_get(tr, li, p) or v) or v
      if r.ImGui_IsItemActivated(ctx) then D.route_hit(tr, li, p) end   -- (another modulator can be routed to it)
      if act then base, v = D.drag(tr, li, p, base, v, modded, "macro " .. k) end
      if r.ImGui_IsItemDeactivated(ctx) and S.drag then
        r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
        S.drag = nil
      end
      if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##mkmenu" .. k) end
      if r.ImGui_BeginPopup(ctx, "##mkmenu" .. k) then
        U.text_col(C.dim, M.macro_name(tr, lg, k))
        r.ImGui_Separator(ctx)
        M.menu_items(tr, lg, p, modded)
        r.ImGui_EndPopup(ctx)
      end
      local lo, hi = D.span(modded, tr, li, p, base)
      U.knob(dl, cx, cy, rad, base, v, modded, hov, lo, hi, bip and { org = 0.5 } or nil)   -- (bipolar: the arc from the middle)
      if hov and not act then r.ImGui_SetTooltip(ctx, ("%d %%"):format(math.floor(v * 100 + 0.5)) .. (modded and "\n(modulated)" or "")) end
      -- the name
      local name = M.macro_name(tr, lg, k)
      local nm = H.fit(name, w - 6)
      local nw = r.ImGui_CalcTextSize(ctx, nm)
      r.ImGui_SetCursorScreenPos(ctx, x + 2, ry + rowh - 16)
      r.ImGui_InvisibleButton(ctx, "##mn" .. k, math.max(1, w - 4), 14)
      if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
        S.mrename = { lg = lg, k = k, buf = name }
        r.ImGui_OpenPopup(ctx, "##mren" .. k)
      end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Double-click: rename") end
      r.ImGui_DrawList_AddText(dl, x + (w - nw) / 2, ry + rowh - 16, C.label, nm)
      if r.ImGui_BeginPopup(ctx, "##mren" .. k) then
        local m = S.mrename
        if m and m.lg == lg and m.k == k then
          if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
          r.ImGui_SetNextItemWidth(ctx, 140)
          local ch, buf = r.ImGui_InputText(ctx, "##mrenbuf", m.buf)
          if ch then m.buf = buf end
          if r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
            r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_MN_" .. (lg:gsub("[{}]", "")) .. "_" .. k,
              m.buf == ("Macro " .. k) and "" or m.buf, true)
            r.ImGui_CloseCurrentPopup(ctx)
          end
        end
        r.ImGui_EndPopup(ctx)
      end
    end
  end
end

---------------------------------------------------------------- Keytrack+: the curve editor
-- The curve lives in the JSFX's hidden sliders ("Points", "P1 x" .. "P8 y"); the window is
-- Bitwig's floating Keytrack+ editor: drag the points, double-click to add or remove one,
-- right-click a point to remove it, shapes, bipolar and snap in the toolbar.
function M.kt_points(tr, li)
  local np = F.param_index_c(tr, li, "Points")
  if not np then return nil end
  local n = math.max(2, math.min(8, math.floor(r.TrackFX_GetParam(tr, li, np) + 0.5)))
  local out = {}
  for k = 1, n do
    local px, py = F.param_index_c(tr, li, "P" .. k .. " x"), F.param_index_c(tr, li, "P" .. k .. " y")
    if not (px and py) then return nil end
    out[k] = { r.TrackFX_GetParam(tr, li, px), r.TrackFX_GetParam(tr, li, py) }
  end
  return out
end
function M.kt_write(tr, li, pts)
  table.sort(pts, function(a, b) return a[1] < b[1] end)
  local function put(p, v)
    if p and math.abs(r.TrackFX_GetParamNormalized(tr, li, p) - v) > 1e-5 then r.TrackFX_SetParamNormalized(tr, li, p, v) end
  end
  put(F.param_index_c(tr, li, "Points"), (#pts - 2) / 6)
  for k = 1, #pts do
    put(F.param_index_c(tr, li, "P" .. k .. " x"), H.clamp(pts[k][1], 0, 1))
    put(F.param_index_c(tr, li, "P" .. k .. " y"), H.clamp(pts[k][2], 0, 1))
  end
end
local NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
function H.note(n) n = math.floor(n + 0.5); return NOTE[n % 12 + 1] .. (n // 12 - 1) end
local KT_SHAPES = {
  { "Ramp up", { { 0, 0 }, { 1, 1 } } },
  { "Ramp down", { { 0, 1 }, { 1, 0 } } },
  { "Triangle", { { 0, 0 }, { 0.5, 1 }, { 1, 0 } } },
  { "Step", { { 0, 0 }, { 0.495, 0 }, { 0.505, 1 }, { 1, 1 } } },
}

-- the devices' Help (TK_Theme_Bit_Devices_Help.lua, shared with the Settings window): the
-- chapters on the left, the page on the right
function D.help_window()
  if not S.helpwin then return end
  if not S.helpdata then
    local dir = (({ r.get_action_context() })[2] or ""):match("^(.*)[/\\]") or "."
    local ok, v = pcall(dofile, dir .. "/TK_Theme_Bit_Devices_Help.lua")
    S.helpdata = (ok and type(v) == "table") and v or { { "Help", { { "p", "Could not read TK_Theme_Bit_Devices_Help.lua: " .. tostring(v) } } } }
    S.helppage = S.helppage or 1
  end
  r.ImGui_SetNextWindowSize(ctx, 760, 520, r.ImGui_Cond_FirstUseEver())
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x1A1A1AFF)
  local vis, open = r.ImGui_Begin(ctx, "TK Bit Devices - Help###tkbithelp", true,
    r.ImGui_WindowFlags_NoCollapse() | (r.ImGui_WindowFlags_NoDocking and r.ImGui_WindowFlags_NoDocking() or 0))
  r.ImGui_PopStyleColor(ctx)
  if vis then
    local chs = S.helpdata
    if r.ImGui_BeginChild(ctx, "##hside", 170, 0) then
      for k, c in ipairs(chs) do
        if r.ImGui_Selectable(ctx, c[1] .. "##hc" .. k, S.helppage == k) then S.helppage = k end
      end
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_BeginChild(ctx, "##hpage", 0, 0) then
      local c = chs[S.helppage] or chs[1]
      r.ImGui_PushFont(ctx, font, 18)
      U.text_col(C.text, c[1])
      r.ImGui_PopFont(ctx)
      r.ImGui_Dummy(ctx, 1, 6)
      r.ImGui_PushFont(ctx, font, 12)
      for _, b in ipairs(c[2]) do
        if b[1] == "h" then
          r.ImGui_Dummy(ctx, 1, 6)
          U.text_col(C.accent, b[2]:upper())
          r.ImGui_Dummy(ctx, 1, 2)
        elseif b[1] == "p" then
          r.ImGui_PushTextWrapPos(ctx, 0)
          U.text_col(C.dim, b[2])
          r.ImGui_PopTextWrapPos(ctx)
          r.ImGui_Dummy(ctx, 1, 4)
        else                                      -- a key (pill) or a name, and what it does
          local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
          local hdl = r.ImGui_GetWindowDrawList(ctx)
          local tw, th = r.ImGui_CalcTextSize(ctx, b[2])
          if b[1] == "k" then r.ImGui_DrawList_AddRectFilled(hdl, x0, y0, x0 + tw + 12, y0 + th + 4, 0x333333FF, 4) end
          r.ImGui_DrawList_AddText(hdl, x0 + (b[1] == "k" and 6 or 0), y0 + 2, C.text, b[2])
          r.ImGui_SetCursorScreenPos(ctx, x0 + 160, y0 + 2)
          r.ImGui_PushTextWrapPos(ctx, 0)
          U.text_col(C.dim, b[3] or "")
          r.ImGui_PopTextWrapPos(ctx)
          r.ImGui_Dummy(ctx, 1, 4)
        end
      end
      r.ImGui_PopFont(ctx)
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_End(ctx)
  end
  if not open then S.helpwin = false end
end
function D.kt_window()
  local lg = S.ktwin
  if not lg then return end
  local tr = F.track()
  local li = tr and F.index(tr, lg)
  if not li or r.TrackFX_GetOffline(tr, li) then S.ktwin = nil; return end
  r.ImGui_SetNextWindowSize(ctx, 460, 310, r.ImGui_Cond_FirstUseEver())
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x1A1A1AFF)
  local vis, open = r.ImGui_Begin(ctx, "Keytrack+  -  " .. F.name(tr, F.index(tr, S.lfo_owner[lg] or lg) or li) .. "###tkbitkt", true,
    r.ImGui_WindowFlags_NoCollapse() | (r.ImGui_WindowFlags_NoDocking and r.ImGui_WindowFlags_NoDocking() or 0))
  r.ImGui_PopStyleColor(ctx)
  if vis then
    D.kt_editor(tr, li, lg)
    r.ImGui_End(ctx)
  end
  if not open then S.ktwin = nil end
end

function D.kt_editor(tr, li, lg)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local aw, ah = r.ImGui_GetContentRegionAvail(ctx)
  local pts = M.kt_points(tr, li)
  if not pts then
    U.text_col(C.dim, "This Keytrack is from before the curve: add a new one, or reopen the project.")
    return
  end
  local cw, ch = aw, math.max(60, ah - 52)
  local pad = 8
  local gx, gy, gw, gh = x + pad, y + pad, cw - 2 * pad, ch - 2 * pad
  local bip = M.bipolar(tr, li)
  local snap = S.ktsnap ~= false
  local function SX(px) return gx + px * gw end
  local function SY(py) return gy + (1 - py) * gh end
  local function snapped(px, py)
    if snap then px, py = math.floor(px * 10 + 0.5) / 10, math.floor(py * 6 + 0.5) / 6 end
    return H.clamp(px, 0, 1), H.clamp(py, 0, 1)
  end
  -- the canvas: grid 10 x 6, the curve filled to its base line (the middle when bipolar)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + cw, y + ch, C.canvas, 3)
  r.ImGui_DrawList_AddRect(dl, x, y, x + cw, y + ch, C.pane_edge, 3, 0, 1)
  for k = 1, 9 do r.ImGui_DrawList_AddLine(dl, SX(k / 10), gy, SX(k / 10), gy + gh, C.grid, 1) end
  for k = 1, 5 do r.ImGui_DrawList_AddLine(dl, gx, SY(k / 6), gx + gw, SY(k / 6), C.grid, 1) end
  local base = SY(bip and 0.5 or 0)
  for k = 1, #pts - 1 do
    local a, b = pts[k], pts[k + 1]
    local steps = 12
    for st = 0, steps - 1 do
      local t1, t2 = st / steps, (st + 1) / steps
      local x1, x2 = SX(a[1] + (b[1] - a[1]) * t1), SX(a[1] + (b[1] - a[1]) * t2)
      local y1, y2 = SY(a[2] + (b[2] - a[2]) * t1), SY(a[2] + (b[2] - a[2]) * t2)
      r.ImGui_DrawList_AddQuadFilled(dl, x1, y1, x2, y2, x2, base, x1, base, C.kt_fill)
    end
  end
  for _, pt in ipairs(pts) do r.ImGui_DrawList_PathLineTo(dl, SX(pt[1]), SY(pt[2])) end
  r.ImGui_DrawList_PathStroke(dl, C.kt, 0, 2)
  -- the key playing now
  local kp = F.param_index_c(tr, li, "Key")
  if kp then
    local kx = SX(r.TrackFX_GetParam(tr, li, kp))
    r.ImGui_DrawList_AddLine(dl, kx, gy, kx, gy + gh, 0xFFFFFF30, 1)
    local out = F.param_index_cached(tr, li)
    local ov = r.TrackFX_GetParamNormalized(tr, li, out)
    r.ImGui_DrawList_AddCircleFilled(dl, kx, SY(H.clamp(ov, 0, 1)), 3, C.mod, 10)
  end
  -- editing: one hit area over the canvas
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##ktcanvas", math.max(1, cw), math.max(1, ch))
  local hov = r.ImGui_IsItemHovered(ctx)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near
  for k, pt in ipairs(pts) do
    local dx, dy = SX(pt[1]) - mx, SY(pt[2]) - my
    if dx * dx + dy * dy < 81 then near = k end
  end
  if r.ImGui_IsItemActivated(ctx) then S.ktdrag = near end
  if r.ImGui_IsItemActive(ctx) and S.ktdrag and pts[S.ktdrag] then
    local k = S.ktdrag
    local px, py = snapped((mx - gx) / gw, 1 - (my - gy) / gh)
    if k == 1 then px = 0 elseif k == #pts then px = 1
    else px = H.clamp(px, pts[k - 1][1] + 0.001, pts[k + 1][1] - 0.001) end
    if px ~= pts[k][1] or py ~= pts[k][2] then
      pts[k] = { px, py }
      M.kt_write(tr, li, pts)
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) and S.ktdrag then
    S.ktdrag = nil
    r.Undo_OnStateChangeEx2(0, "Devices: Keytrack curve", 2, -1)
  end
  local function remove(k)
    if k and k > 1 and k < #pts then
      table.remove(pts, k)
      M.kt_write(tr, li, pts)
      r.Undo_OnStateChangeEx2(0, "Devices: Keytrack point", 2, -1)
    end
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if near then
      remove(near)
    elseif #pts < 8 then
      local px, py = snapped((mx - gx) / gw, 1 - (my - gy) / gh)
      if px > 0 and px < 1 then
        pts[#pts + 1] = { px, py }
        M.kt_write(tr, li, pts)
        r.Undo_OnStateChangeEx2(0, "Devices: Keytrack point", 2, -1)
      end
    end
  end
  if hov and r.ImGui_IsItemClicked(ctx, 1) then remove(near) end
  for k, pt in ipairs(pts) do
    local big = k == near or k == S.ktdrag
    r.ImGui_DrawList_AddCircleFilled(dl, SX(pt[1]), SY(pt[2]), big and 6 or 4.5, C.kt, 12)
    if big then r.ImGui_DrawList_AddCircle(dl, SX(pt[1]), SY(pt[2]), 7, C.text, 12, 1.2) end
  end
  if hov and not r.ImGui_IsItemActive(ctx) then
    r.ImGui_SetTooltip(ctx, near and ("Point " .. near .. (near > 1 and near < #pts and "\nDouble- or right-click: remove" or ""))
      or "Double-click: add a point (8 at most)")
  end
  -- the note range under it: Low ... High (drag sideways, a semitone per 6 px)
  local ny = y + ch + 4
  local function notebox(id, name, bx, align)
    local p = F.param_index_c(tr, li, name)
    if not p then return end
    local v = r.TrackFX_GetParam(tr, li, p)
    local txt = H.note(v)
    local tw = r.ImGui_CalcTextSize(ctx, txt)
    local tx = align == "r" and bx - tw - 8 or bx
    r.ImGui_SetCursorScreenPos(ctx, tx - 4, ny)
    r.ImGui_InvisibleButton(ctx, id, tw + 16, 18)
    if r.ImGui_IsItemActive(ctx) then
      local dx = r.ImGui_GetMouseDelta(ctx)
      S.ktacc = (S.ktacc or 0) + dx / 6
      local step = S.ktacc >= 1 and math.floor(S.ktacc) or (S.ktacc <= -1 and -math.floor(-S.ktacc) or 0)
      if step ~= 0 then
        S.ktacc = S.ktacc - step
        r.TrackFX_SetParamNormalized(tr, li, p, H.clamp(v + step, 0, 127) / 127)
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then S.ktacc = 0; r.Undo_OnStateChangeEx2(0, "Devices: Keytrack range", 2, -1) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, name .. ": drag sideways") end
    r.ImGui_DrawList_AddRectFilled(dl, tx - 4, ny, tx + tw + 12, ny + 18, C.box, 3)
    r.ImGui_DrawList_AddText(dl, tx + 4, ny + 2, C.value, txt)
  end
  notebox("##ktlo", "Low note", x + 4, "l")
  notebox("##kthi", "High note", x + cw, "r")
  local mid = "the key, low to high"
  local midw = r.ImGui_CalcTextSize(ctx, mid)
  r.ImGui_DrawList_AddText(dl, x + (cw - midw) / 2, ny + 2, C.dim, mid)
  -- the toolbar: shapes, bipolar, snap, more
  local ty = ny + 24
  r.ImGui_DrawList_AddText(dl, x + 4, ty + 3, C.dim, "TOOL")
  local bx = x + 44
  for k, sh in ipairs(KT_SHAPES) do
    r.ImGui_SetCursorScreenPos(ctx, bx, ty)
    if r.ImGui_InvisibleButton(ctx, "##kts" .. k, 24, 20) then
      local np = {}
      for n, pt in ipairs(sh[2]) do np[n] = { pt[1], pt[2] } end
      M.kt_write(tr, li, np)
      r.Undo_OnStateChangeEx2(0, "Devices: Keytrack shape", 2, -1)
    end
    local h2 = r.ImGui_IsItemHovered(ctx)
    if h2 then r.ImGui_SetTooltip(ctx, sh[1]) end
    for n, pt in ipairs(sh[2]) do r.ImGui_DrawList_PathLineTo(dl, bx + 4 + pt[1] * 16, ty + 16 - pt[2] * 12) end
    r.ImGui_DrawList_PathStroke(dl, h2 and C.text or C.label, 0, 1.4)
    bx = bx + 28
  end
  bx = bx + 8
  r.ImGui_SetCursorScreenPos(ctx, bx, ty)
  if U.key("ktbip", "\u{00B1}", bip, 26, 20, bip and "Bipolar: around the value" or "Unipolar: up from the value") then
    M.set_bipolar(tr, lg, not bip)
  end
  bx = bx + 34
  r.ImGui_SetCursorScreenPos(ctx, bx, ty)
  if r.ImGui_InvisibleButton(ctx, "##ktsnap", 40, 20) then S.ktsnap = not snap end
  local sh2 = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddText(dl, bx + 2, ty + 3, snap and C.accent or (sh2 and C.text or C.dim), "SNAP")
  if snap then r.ImGui_DrawList_AddLine(dl, bx + 2, ty + 18, bx + 36, ty + 18, C.accent, 1) end
  r.ImGui_DrawList_AddText(dl, bx + 46, ty + 3, C.dim, "10 x 6")
  -- more: glide, amount
  r.ImGui_SetCursorScreenPos(ctx, x + cw - 22, ty)
  if r.ImGui_InvisibleButton(ctx, "##ktmore", 20, 20) then r.ImGui_OpenPopup(ctx, "##ktextra") end
  local mh = r.ImGui_IsItemHovered(ctx)
  for k = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, x + cw - 12 + k * 4, ty + 10, 1.5, mh and C.text or C.dim, 6) end
  if mh then r.ImGui_SetTooltip(ctx, "Glide, Amount") end
  if r.ImGui_BeginPopup(ctx, "##ktextra") then
    D.extra_items(tr, li, lg, EXTRA.keytrack)
    r.ImGui_EndPopup(ctx)
  end
end

-- the ADSR's shape: attack, decay to the sustain level, a held stretch, release (times as
-- square roots, so short and long both read)
function D.adsr_shape(tr, li, x, y, w, h, col, dl)
  local function g(n, d) local p = F.param_index_c(tr, li, n); return p and r.TrackFX_GetParam(tr, li, p) or d end
  local a, d, su, rl = math.sqrt(g("Attack (ms)", 10)), math.sqrt(g("Decay (ms)", 300)), g("Sustain", 0.6), math.sqrt(g("Release (ms)", 400))
  local hold = (a + d + rl) * 0.35 + 1
  local tot = a + d + hold + rl
  local function X(t) return x + t / tot * w end
  r.ImGui_DrawList_PathLineTo(dl, X(0), y + h)
  r.ImGui_DrawList_PathLineTo(dl, X(a), y)
  r.ImGui_DrawList_PathLineTo(dl, X(a + d), y + (1 - su) * h)
  r.ImGui_DrawList_PathLineTo(dl, X(a + d + hold), y + (1 - su) * h)
  r.ImGui_DrawList_PathLineTo(dl, X(tot), y + h)
  r.ImGui_DrawList_PathStroke(dl, col, 0, 1.8)
end

-- a routing arrow button for one source (out = its parameter, nil = Output)
function D.route_btn(id, lg, out, cx, cy, dl, tip, tr, label, hh)   -- (hh: its height, where they stand close)
  local routing = S.route == lg and S.route_out == out
  hh = math.max(1, hh or 16)
  r.ImGui_SetCursorScreenPos(ctx, cx - 11, cy - hh / 2)
  if r.ImGui_InvisibleButton(ctx, id, 22, hh) then
    if routing then S.route, S.route_out, S.route_src = nil, nil, nil
    else
      S.route, S.route_out = lg, out
      S.route_src = { track = r.GetTrackGUID(tr), lg = lg, out = out, label = label }
    end
  end
  local rh = r.ImGui_IsItemHovered(ctx)
  U.i_mod(dl, cx, cy, routing and ((r.time_precise() * 3) % 1 < 0.5 and C.accent or C.mod) or (rh and C.text or C.mod))
  if rh then r.ImGui_SetTooltip(ctx, routing and "Click a parameter and drag. Click here (or Esc) to finish." or tip) end
end

-- a plug-in used as a modulator: its name, then a row per output (its name, a bar with its value,
-- its routing arrow). A click opens the plug-in's window; right-click: its outputs, more.
function D.tile_ext(tr, li, lg, x, y, w, th, dl, owner, on)
  local outs = M.ext_outs(tr, lg)
  local function open_page()                  -- its remote controls, unfolded to the right
    S.mexp[owner] = S.mexp[owner] ~= lg and lg or nil
    S.guid = owner
  end
  local shown = S.mexp[owner] == lg
  if shown then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + th, C.tile_on) end
  local nrt = #M.routes_all(tr, lg)
  local badge = S.rbadge and nrt > 0
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  -- (narrower with the round key at its right: in ImGui the first of two overlapping items wins)
  if r.ImGui_InvisibleButton(ctx, "##tile", math.max(1, w - (badge and 22 or 0)), 16) then open_page() end
  local hov = r.ImGui_IsItemHovered(ctx)
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
  if hov then
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 16, C.hover)
    r.ImGui_SetTooltip(ctx, F.name(tr, li) .. " as a modulator, " .. #outs .. (#outs == 1 and " output" or " outputs")
      .. "\nClick: its knobs. Right-click: its window, its outputs, more")
  end
  r.ImGui_DrawList_AddText(dl, x + 4, y + 2, on and C.label or C.dim, H.fit(F.name(tr, li), w - (badge and 26 or 8)))
  if badge then D.route_badge(tr, lg, x + w - 10, y + 9, nrt, dl) end   -- (the option: all its routes, every output)
  if #outs == 0 then
    r.ImGui_SetCursorScreenPos(ctx, x + 4, y + 20)
    if r.ImGui_InvisibleButton(ctx, "##pickout", math.max(1, w - 8), math.max(1, th - 24)) then S.extout_open = lg end
    local ph = r.ImGui_IsItemHovered(ctx)
    r.ImGui_DrawList_AddText(dl, x + 6, y + 24, ph and C.text or C.accent, "Pick its outputs...")
  end
  local rowh = math.max(14, math.min(22, (th - 20) / math.max(1, #outs)))
  for k, p in ipairs(outs) do
    local cy = y + 18 + (k - 0.5) * rowh
    if cy + rowh / 2 > y + th then break end
    local v = r.TrackFX_GetParamNormalized(tr, li, p)
    local _, pn = r.TrackFX_GetParamName(tr, li, p, "")
    r.ImGui_DrawList_AddTextEx(dl, font, 10, x + 4, cy - 7, C.dim, H.fit(pn, w - 34))
    r.ImGui_DrawList_AddRectFilled(dl, x + 4, cy + 4, x + w - 28, cy + 6, C.k_track, 1)
    r.ImGui_DrawList_AddRectFilled(dl, x + 4, cy + 4, x + 4 + (w - 32) * v, cy + 6, on and C.mod or C.dim, 1)
    D.route_btn("##xo" .. k, lg, p, x + w - 13, cy, dl, "Route " .. pn .. ": click, then a parameter, and drag", tr, pn)
  end
  -- its outputs: every parameter of the plug-in, ticked = an output
  if S.extout_open == lg then S.extout_open = nil; S.extq = ""; r.ImGui_OpenPopup(ctx, "##extouts") end
  r.ImGui_SetNextWindowSize(ctx, 320, 0)
  if r.ImGui_BeginPopup(ctx, "##extouts") then
    U.text_col(C.dim, "OUTPUTS OF " .. F.name(tr, li):upper())
    U.text_col(C.dim, "Tick the parameters that move: each becomes an output with its own routing.")
    if r.ImGui_Button(ctx, "Add the last touched") then
      local ok, ttr, tfx, tp = r.GetTouchedOrFocusedFX and r.GetTouchedOrFocusedFX(0)
      if ok and tfx == li and tp then
        local has = false
        for _, q in ipairs(outs) do if q == tp then has = true end end
        if not has then outs[#outs + 1] = tp; M.ext_set_outs(tr, lg, outs) end
      else
        H.say("move a knob in " .. F.name(tr, li) .. "'s window first")
      end
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Move a knob in the plug-in's window, then click this") end
    r.ImGui_SetNextItemWidth(ctx, -1)
    local _, q = r.ImGui_InputTextWithHint(ctx, "##extq", "Search parameters", S.extq or "")
    S.extq = q
    if r.ImGui_BeginChild(ctx, "##extlist", 0, 260) then
      local set = {}
      for _, o in ipairs(outs) do set[o] = true end
      for p = 0, r.TrackFX_GetNumParams(tr, li) - 1 do
        local _, pn = r.TrackFX_GetParamName(tr, li, p, "")
        if q == "" or pn:lower():find(q:lower(), 1, true) then
          local _, fv = r.TrackFX_GetFormattedParamValue(tr, li, p, "")
          -- (### : the ID is only what follows, so a value that moves does not make it a new item every frame)
          if r.ImGui_Checkbox(ctx, pn .. "  (" .. fv .. ")###eo" .. p, set[p] or false) then
            if set[p] then
              for k = #outs, 1, -1 do if outs[k] == p then table.remove(outs, k) end end
            else
              outs[#outs + 1] = p
            end
            M.ext_set_outs(tr, lg, outs)
          end
        end
      end
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
  D.tile_menu(tr, li, lg, "ext", on, 0, open_page, owner)
end

-- the tiles that are their own control (as Bitwig's): Macro-4 (four routing arrows, its knobs in
-- the editor), Button (one key), Buttons (A and B, each its own routing)
-- a value on a tile: drag up / down (Shift: fine); another modulator being routed: to it. Returns the
-- value now, its base, whether it is modulated and hovered
function D.tval(tr, li, lg, p, id, x, y, w, h, tip, horiz, onclick)
  -- (horiz: dragged left / right; a drag of about its own size covers the range, at least 60 px.
  -- A click that does not move is onclick (on a tile: select it), not a change)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, id, math.max(1, w), math.max(1, h))
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local v = r.TrackFX_GetParamNormalized(tr, li, p)
  local modded = (S.mods[lg] or {})[p]
  local base = modded and (F.base_get(tr, li, p) or v) or v
  if r.ImGui_IsItemActivated(ctx) then
    S.tvd = { id = id, routed = D.route_hit(tr, li, p) and S.route ~= lg, moved = false, acc = 0, v = base }
  end
  local d = S.tvd
  if act and d and d.id == id then
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    local mv = horiz and dx or -dy
    if mv ~= 0 then
      d.acc = d.acc + math.abs(mv)
      if d.acc > 3 then                             -- (past 3 px it is a drag)
        d.moved = true
        if d.routed then
          base, v = D.drag(tr, li, p, base, v, modded, tip:match("^[^\n:]+"))   -- (the route's amount)
        else
          local fine = H.mods() and 0.1 or 1
          local span = (not horiz and w == h) and 160 or math.max(60, horiz and w or h)   -- (a knob: as every knob)
          d.v = H.clamp(d.v + mv / span * fine, 0, 1)
          if modded then F.base_set(tr, li, p, d.v) else r.TrackFX_SetParamNormalized(tr, li, p, d.v) end
          base = d.v
          if not modded then v = d.v end
          S.drag = tip:match("^[^\n:]+")
        end
      end
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
    if d and d.id == id and not d.moved and not d.routed and onclick then onclick() end
    S.drag, S.tvd = nil, nil
  end
  if r.ImGui_IsItemClicked(ctx, 1) then S.tvm = { lg = lg, p = p, modded = modded }; r.ImGui_OpenPopup(ctx, "##tvmenu") end
  if act and d and d.moved then r.ImGui_SetTooltip(ctx, (tip:match("^[^\n]+")))   -- (its value while it is dragged)
  elseif hov and not act then r.ImGui_SetTooltip(ctx, tip .. (modded and "\n(modulated)" or "") .. (horiz and "\nDrag left / right" or "\nDrag up / down") .. ". Right-click: modulation") end
  return v, base, modded, hov or act
end
-- Math, Select-4 and Mix: everything on the tile (as Bitwig's; no editor)
D.MATH_OPS = { { "MUL", "Multiply (A*B)" }, { "ADD", "Add (A+B)" }, { "SUB", "Subtract (A-B)" }, { "MIN", "Minimum of A and B" },
  { "MAX", "Maximum of A and B" }, { "QUA", "Quantize A, with step size B" } }
D.NOEDIT = { math = true, sel4 = true, mix = true }  -- (everything on the tile: selected, no editor)
function D.tile_mod2(tr, li, lg, kind, x, y, w, th, dl, owner, on, shown)
  if shown then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + th, C.tile_on) end
  local nrt = #M.routes_all(tr, lg)
  local badge = S.rbadge and nrt > 0
  if badge then D.route_badge(tr, lg, x + w - 10, y + th - 10, nrt, dl) end
  local function pidx(n) return F.param_index_c(tr, li, n) end
  local function sel() S.mexp[owner] = lg; S.guid = owner end   -- (a click without a drag: select it)
  local lit = on and C.text or C.dim
  if kind == "math" then
    local po = pidx("Operation")
    local op = po and math.floor(r.TrackFX_GetParam(tr, li, po) + 0.5) or 0
    local oh, ohov = D.nhit("##mop", x + 6, y + 3, w - 12, 15, "Operation: " .. D.MATH_OPS[op + 1][2] .. "\nClick: another")
    local t = D.MATH_OPS[op + 1][1]
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + (w - tw) / 2 - 4, y + 4, ohov and C.text or lit, t)
    r.ImGui_DrawList_AddTriangleFilled(dl, x + (w + tw) / 2, y + 9, x + (w + tw) / 2 + 6, y + 9, x + (w + tw) / 2 + 3, y + 12, C.dim)
    if oh then r.ImGui_OpenPopup(ctx, "##mopm") end
    if r.ImGui_BeginPopup(ctx, "##mopm") then
      for k, o in ipairs(D.MATH_OPS) do
        if r.ImGui_MenuItem(ctx, o[1] .. "  " .. o[2], nil, op == k - 1) and po then M.nset(tr, li, po, k - 1, "math operation") end
      end
      r.ImGui_EndPopup(ctx)
    end
    local rad = math.max(7, math.min(10, (th - 40) / 2))
    for k, n in ipairs({ "A", "B" }) do
      local p = pidx(n)
      if p then
        local cx, cy = x + w * (k == 1 and 0.3 or 0.7), y + 20 + rad + 2
        local v, base, modded, hv = D.tval(tr, li, lg, p, "##mv" .. n, cx - rad - 2, cy - rad - 2, 2 * rad + 4, 2 * rad + 4, n .. (" %d %%"):format(math.floor(r.TrackFX_GetParam(tr, li, p) * 100 + 0.5)), nil, sel)
        U.knob(dl, cx, cy, rad, base, v, modded, hv, D.span(modded, tr, li, p, base))
      end
    end
  elseif kind == "sel4" then
    local pp = pidx("Position")
    local fx0, fy0, fx1, fy1 = x + 8, y + 6, x + 26, y + th - 6
    if pp then
      local v, base, modded = D.tval(tr, li, lg, pp, "##s4pos", fx0, fy0, fx1 - fx0, fy1 - fy0,
        ("Position: %d %%"):format(math.floor(r.TrackFX_GetParam(tr, li, pp) * 100 + 0.5)) .. "\n(0 %: the bottom output ... 300 %: the top one)", nil, sel)
      r.ImGui_DrawList_AddRectFilled(dl, fx0, fy0, fx1, fy1, 0x0C0C0CFF, 2)
      local ty = fy1 - (fy1 - fy0) * v
      r.ImGui_DrawList_AddRectFilled(dl, fx0, ty, fx1, fy1, on and 0x7A3A12FF or 0x3A3A3AFF, 2)
      r.ImGui_DrawList_AddRectFilled(dl, fx0, ty - 1, fx1, ty + 2, on and C.accent or C.dim)
      if modded then
        local by = fy1 - (fy1 - fy0) * base
        r.ImGui_DrawList_AddLine(dl, fx1 + 2, by, fx1 + 2, ty, C.mod, 2)
      end
    end
    local rowh = (th - 8) / 4
    for k = 1, 4 do
      local p = pidx("Output " .. k)
      if p then
        local cy = y + 4 + (4 - k + 0.5) * rowh      -- (output 1 at the bottom: the selection goes up with the fader, as Bitwig's)
        local ov = r.TrackFX_GetParam(tr, li, p)
        r.ImGui_DrawList_AddCircleFilled(dl, x + w - 34, cy, 3, U.mixc(0x303030FF, on and 0xF2C94CFF or 0x9A9A9AFF, ov), 10)
        D.route_btn("##s4r" .. k, lg, p, x + w - 18, cy, dl, "Route output " .. k .. ": click, then a parameter, and drag", tr, "Select-4 " .. k, rowh)
      end
    end
  else                                              -- Mix (Bitwig's): A and B fade with the mix, the mix a fader across; A and B as two blocks at their height
    local pa, pb, pm = pidx("A"), pidx("B"), pidx("Mix")
    local mv = pm and r.TrackFX_GetParamNormalized(tr, li, pm) or 0.5
    local function fade(col, t) return on and U.mixc(0x2A2A2AFF, col, 0.25 + 0.75 * t) or C.dim end
    local fx0, fx1 = x + 17, x + w - 17
    if pm then
      local v, base, modded = D.tval(tr, li, lg, pm, "##mxm", fx0 - 4, y + 2, fx1 - fx0 + 8, 15,
        ("Mix: %.1f %% (A to B)"):format(r.TrackFX_GetParam(tr, li, pm) * 100), true, sel)
      mv = v
      r.ImGui_DrawList_AddRectFilled(dl, fx0, y + 4, fx1, y + 14, 0x0C0C0CFF, 1)
      local mx = fx0 + (fx1 - fx0) * v
      r.ImGui_DrawList_AddRectFilled(dl, fx0, y + 4, mx, y + 14, on and 0x7A3A12FF or 0x3A3A3AFF, 1)
      r.ImGui_DrawList_AddRectFilled(dl, mx - 1.5, y + 3, mx + 1.5, y + 15, on and C.accent or C.dim)
      if modded then
        local bx = fx0 + (fx1 - fx0) * base
        r.ImGui_DrawList_AddLine(dl, bx, y + 16, mx, y + 16, C.mod, 2)
      end
    end
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 5, y + 3, fade(0xE0402FFF, 1 - mv), "A")
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + w - 13, y + 3, fade(0x3A8FE8FF, mv), "B")
    local bw = (w - 18) / 2
    local by0, by1 = y + 20, y + th - 20
    for k, pp in ipairs({ pa, pb }) do
      if pp then
        local bx = x + 6 + (k - 1) * (bw + 6)
        local v, base, modded = D.tval(tr, li, lg, pp, "##mxv" .. k, bx, by0, bw, by1 - by0, (k == 1 and "A" or "B") .. (" %d %%"):format(math.floor(r.TrackFX_GetParam(tr, li, pp) * 100 + 0.5)), nil, sel)
        local col = fade(k == 1 and 0xC8302AFF or 0x2A6CC8FF, k == 1 and 1 - mv or mv)
        local yy = by1 - 6 - (by1 - by0 - 6) * v
        r.ImGui_DrawList_AddRectFilled(dl, bx, yy, bx + bw, yy + 6, col, 1)
        if modded then
          local yb = by1 - 6 - (by1 - by0 - 6) * base
          r.ImGui_DrawList_AddLine(dl, bx + bw / 2, yb + 3, bx + bw / 2, yy + 3, C.mod, 2)
        end
      end
    end
  end
  if kind ~= "sel4" then
    local po = F.param_index_cached(tr, li)
    D.route_btn("##m2r", lg, po, x + w / 2, y + th - 9, dl, "Routing: click, then a parameter, and drag", tr, MODS[kind].label)
  end
  -- the rest of the tile: right-click for its menu
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, "##tile", math.max(1, w), math.max(1, th)) then
    S.mexp[owner] = lg                                -- (selected; another's editor folds away)
    S.guid = owner
  end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, MODS[kind].menu .. "\nClick: select it. Drag its values. Right-click: more") end
  if r.ImGui_BeginPopup(ctx, "##tvmenu") then
    local m = S.tvm
    if m and m.lg == lg then M.menu_items(tr, lg, m.p, m.modded) end
    r.ImGui_EndPopup(ctx)
  end
  D.tile_menu(tr, li, lg, kind, on, 0, function()
    S.mexp[owner] = S.mexp[owner] ~= lg and lg or nil
    S.guid = owner
  end, owner)
end
function D.tile_controls(tr, li, lg, kind, x, y, w, th, dl, owner, on, routing, shown)
  local function open_page()
    S.mexp[owner] = S.mexp[owner] ~= lg and lg or nil
    S.guid = owner
  end
  if shown then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + th, C.tile_on) end
  local nrt = #M.routes_all(tr, lg)
  local badge = S.rbadge and nrt > 0
  if kind == "macro8" then
    -- two columns of routing arrows, each with its number; the name and the round key under them
    -- (the arrows and the key first: of two overlapping items the first one wins)
    if badge then D.route_badge(tr, lg, x + w - 10, y + th - 10, nrt, dl) end
    local rowh = (th - 24) / 4
    for k = 1, 8 do
      local p = F.param_index_c(tr, li, "Macro " .. k)
      if p then
        local cx = x + 5 + (k - 1) // 4 * 29
        local cy = y + 4 + ((k - 1) % 4 + 0.5) * rowh
        r.ImGui_DrawList_AddTextEx(dl, font, 10, cx, cy - 6, C.dim, tostring(k))
        D.route_btn("##mr" .. k, lg, p, cx + 16, cy, dl, "Route " .. M.macro_name(tr, lg, k) .. ": click, then a parameter, and drag",
          tr, M.macro_name(tr, lg, k), rowh)
      end
    end
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    if r.ImGui_InvisibleButton(ctx, "##tile", math.max(1, w), math.max(1, th)) then open_page() end
    if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Macro-8\nClick: its knobs. Right-click: more") end
    r.ImGui_DrawList_AddText(dl, x + 5, y + th - 17, on and C.label or C.dim, "Macro-8")
    U.arrow(dl, x + w - 5, y + 4 + 2 * rowh, 1, shown and C.text or C.dim)
  elseif kind == "macro4" then
    -- (first: of two overlapping items the first one wins)
    if badge then D.route_badge(tr, lg, x + (w - 30) / 2 + 2, y + th / 2 + 14, nrt, dl) end
    -- the tile: a click unfolds the editor (the four knobs); one routing arrow per macro
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    if r.ImGui_InvisibleButton(ctx, "##tile", math.max(1, w - 30), math.max(1, th)) then open_page() end
    if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Macro-4\nClick: its knobs. Right-click: more") end
    local rowh = (th - 8) / 4
    for k = 1, 4 do
      local p = F.param_index_c(tr, li, "Macro " .. k)
      if p then
        local cy = y + 4 + (k - 0.5) * rowh
        D.route_btn("##mr" .. k, lg, p, x + w - 22, cy, dl, "Route " .. M.macro_name(tr, lg, k) .. ": click, then a parameter, and drag",
          tr, M.macro_name(tr, lg, k))
      end
    end
    do                                                -- its name, above the round key
      local tx = x + (w - 30) / 2 + 2
      local ny = y + th / 2 - (badge and 23 or 12)
      for k, t in ipairs({ "Macro", "4" }) do
        local tw = r.ImGui_CalcTextSize(ctx, t)
        r.ImGui_DrawList_AddText(dl, tx - tw / 2, ny + (k - 1) * 12, C.label, t)
      end
    end
    U.arrow(dl, x + w - 5, y + th / 2, 1, shown and C.text or C.dim)
  else
    if badge then D.route_badge(tr, lg, x + w - 10, y + th - 10, nrt, dl) end
    local keys = kind == "button" and { { "Button", "Button" } } or { { "A", "A" }, { "B", "B" } }
    local mp = F.param_index_c(tr, li, "Mode")
    local momentary = mp and r.TrackFX_GetParam(tr, li, mp) >= 0.5
    local top = y + 6
    if kind == "buttons" then
      local tw = r.ImGui_CalcTextSize(ctx, "Buttons")
      r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + 3, C.label, "Buttons")
      top = y + 20
    end
    local kw = (w - 12 - (#keys - 1) * 4) / #keys
    local kh = math.min(24, th - (top - y) - 30)
    for n, kd in ipairs(keys) do
      local p = F.param_index_c(tr, li, kd[1])
      local kx = x + 6 + (n - 1) * (kw + 4)
      local ky = top + math.max(0, (th - (top - y) - 30 - kh) / 2)
      if p then
        local st = r.TrackFX_GetParam(tr, li, p) >= 0.5
        r.ImGui_SetCursorScreenPos(ctx, kx, ky)
        r.ImGui_InvisibleButton(ctx, "##key" .. n, math.max(1, kw), math.max(1, kh))
        local hov = r.ImGui_IsItemHovered(ctx)
        if momentary then
          if r.ImGui_IsItemActivated(ctx) then r.TrackFX_SetParam(tr, li, p, 1) end
          if r.ImGui_IsItemDeactivated(ctx) then r.TrackFX_SetParam(tr, li, p, 0) end
        elseif r.ImGui_IsItemClicked(ctx, 0) then
          r.TrackFX_SetParam(tr, li, p, st and 0 or 1)
          r.Undo_OnStateChangeEx2(0, "Devices: " .. kd[2], 2, -1)
        end
        if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
        local top_c, bot_c = C.key_top, C.key_bot
        if st then top_c, bot_c = C.on_top, C.on_bot elseif hov then top_c, bot_c = C.seg_hi, 0x333333FF end
        r.ImGui_DrawList_AddRectFilled(dl, kx, ky, kx + kw, ky + kh, C.key_edge, 3)
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, kx + 1, ky + 1, kx + kw - 1, ky + kh - 1, top_c, top_c, bot_c, bot_c)
        local t = H.fit(kd[2], kw - 4)
        local tw, th2 = r.ImGui_CalcTextSize(ctx, t)
        r.ImGui_DrawList_AddText(dl, kx + (kw - tw) / 2, ky + (kh - th2) / 2, st and 0x141414FF or C.text, t)
        if hov then r.ImGui_SetTooltip(ctx, (momentary and "Hold: on" or "Click: on / off") .. "\nRight-click: mode, smooth, more") end
        D.route_btn("##rt" .. n, lg, kind == "button" and nil or p, kx + kw / 2, ky + kh + 12, dl, "Routing: click, then a parameter, and drag",
          tr, kind == "button" and "Button" or ("Button " .. kd[1]))
      end
    end
  end
  D.tile_menu(tr, li, lg, kind, on, 0, open_page, owner)
end

-- one modulator tile, as Bitwig's: its picture and the routing button. Click: its controls (the
-- remote controls pane on its page); right-click: more. A Macro's tile is its knob: drag it.
function D.tile(tr, lg, x, y, w, th, dl, owner)
  local li = F.index(tr, lg)
  if not li then return end
  local kind = F.mod_kind(tr, li) or "lfo"
  if r.TrackFX_GetOffline(tr, li) then                -- (offline: no parameters to draw)
    local ot = H.fit(F.name(tr, li), w - 8)
    local otw = r.ImGui_CalcTextSize(ctx, ot)
    r.ImGui_DrawList_AddText(dl, x + (w - otw) / 2, y + th / 2 - 13, C.dim, ot)
    otw = r.ImGui_CalcTextSize(ctx, "Offline")
    r.ImGui_DrawList_AddText(dl, x + (w - otw) / 2, y + th / 2 + 1, C.dim, "Offline")
    if D.nhit("##toff", x, y, w, math.max(1, th), "Offline. Click: bring this modulator back") then
      H.later(function()
        local a = F.index(tr, lg)
        if a then
          r.TrackFX_SetOffline(tr, a, false)
          r.Undo_OnStateChangeEx2(0, "Devices: modulator online", 2, -1)
        end
      end)
    end
    return
  end
  local on = r.TrackFX_GetEnabled(tr, li)
  local out = F.param_index_cached(tr, li)
  local v = r.TrackFX_GetParamNormalized(tr, li, out)
  local routing = S.route == lg
  local shown = S.mexp[owner] == lg
  local vp = kind == "macro" and F.param_index_c(tr, li, "Value")
  if kind == "math" or kind == "sel4" or kind == "mix" then return D.tile_mod2(tr, li, lg, kind, x, y, w, th, dl, owner, on, shown) end
  if kind == "macro4" or kind == "macro8" or kind == "button" or kind == "buttons" then
    return D.tile_controls(tr, li, lg, kind, x, y, w, th, dl, owner, on, routing, shown)
  end
  if kind == "ext" then return D.tile_ext(tr, li, lg, x, y, w, th, dl, owner, on) end
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##tile", w, math.max(1, th - 22))
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local function open_page()                  -- its editor, unfolded to the right (Bitwig's ">")
    S.guid = owner
    if kind == "keytrack" then S.ktwin = S.ktwin ~= lg and lg or nil; return end   -- its own window
    S.mexp[owner] = S.mexp[owner] ~= lg and lg or nil
  end
  if vp then                                  -- the Macro: drag = its value, a click = its editor
    if r.ImGui_IsItemActivated(ctx) then
      S.tdrag = 0
      S.trouted = D.route_hit(tr, li, vp)            -- (another modulator being routed: to its value)
    end
    if act then
      local _, dy = r.ImGui_GetMouseDelta(ctx)
      if dy ~= 0 then
        S.tdrag = (S.tdrag or 0) + math.abs(dy)
        local vm = (S.mods[lg] or {})[vp]
        local vc = r.TrackFX_GetParamNormalized(tr, li, vp)
        D.drag(tr, li, vp, vm and (F.base_get(tr, li, vp) or vc) or vc, vc, vm, "macro")
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if (S.tdrag or 0) < 2 and not S.trouted then open_page()
      elseif S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
      S.drag, S.trouted = nil, nil
    end
  elseif r.ImGui_IsItemClicked(ctx, 0) then
    open_page()
  end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##tilemenu") end
  if shown or hov then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + th, shown and C.tile_on or C.hover) end
  local cx0, cy0, cw, ch = x + 6, y + 8, w - 16, th - 34
  local col = on and C.accent or C.dim
  local shape, curve = 0, 0
  if kind == "lfo" then
    shape, curve = M.look(tr, li)
    for k = 0, 32 do
      local t = k / 32
      r.ImGui_DrawList_PathLineTo(dl, cx0 + t * cw, cy0 + (1 - M.shape(shape, t, curve)) * ch)
    end
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.8)
  elseif kind == "steps" then
    local n, pos = M.steps(tr, li)
    local bw = cw / n
    for k = 1, n do
      local p = F.param_index_c(tr, li, "Step " .. k)
      local sv = p and r.TrackFX_GetParam(tr, li, p) or 0
      r.ImGui_DrawList_AddRectFilled(dl, cx0 + (k - 1) * bw + 0.5, cy0 + (1 - sv) * ch, cx0 + k * bw - 0.5, cy0 + ch,
        (k == pos + 1 and on) and C.accent or 0x6A6A6AFF)
    end
  elseif kind == "adsr" then
    D.adsr_shape(tr, li, cx0, cy0, cw, ch, col, dl)
  elseif kind == "keytrack" then
    -- a small keyboard on top, the curve under it (as Bitwig's Keytrack+)
    local kw = math.min(cw, 26)
    local kx0 = cx0 + (cw - kw) / 2
    r.ImGui_DrawList_AddRectFilled(dl, kx0, cy0 - 6, kx0 + kw, cy0 + 2, C.text, 1)
    for k = 1, 5 do
      local bx = kx0 + k * kw / 6
      r.ImGui_DrawList_AddRectFilled(dl, bx - 1.2, cy0 - 6, bx + 1.2, cy0 - 1, C.env_text)
    end
    local kp = M.kt_points(tr, li)
    local gy0, gh = cy0 + 6, ch - 6
    r.ImGui_DrawList_AddRectFilled(dl, cx0, gy0, cx0 + cw, gy0 + gh, C.headbox, 2)
    if kp then
      for _, pt in ipairs(kp) do r.ImGui_DrawList_PathLineTo(dl, cx0 + pt[1] * cw, gy0 + (1 - pt[2]) * gh) end
    else
      r.ImGui_DrawList_PathLineTo(dl, cx0, gy0 + gh)
      r.ImGui_DrawList_PathLineTo(dl, cx0 + cw, gy0)
    end
    r.ImGui_DrawList_PathStroke(dl, on and C.kt or C.dim, 0, 1.6)
  elseif kind == "macro" then
    local mv = vp and r.TrackFX_GetParam(tr, li, vp) or 0
    local vm = vp and (S.mods[lg] or {})[vp]
    local vb = vm and F.base_get(tr, li, vp) or mv
    local rad = math.max(8, math.min(cw, ch) / 2 - 4)
    U.knob(dl, cx0 + cw / 2, cy0 + ch / 2, rad, vb, mv, vm, hov, D.span(vm, tr, li, vp, vb))
  elseif kind == "sh" then                    -- Bitwig's: the output a yellow line with an arrow at its end
    local ly = cy0 + (1 - v) * ch
    local lc = on and 0xE8C547FF or C.dim
    r.ImGui_DrawList_AddLine(dl, cx0, ly, cx0 + cw - 2, ly, lc, 1.5)
    r.ImGui_DrawList_AddLine(dl, cx0 + cw - 6, ly - 4, cx0 + cw - 1, ly, lc, 1.5)
    r.ImGui_DrawList_AddLine(dl, cx0 + cw - 6, ly + 4, cx0 + cw - 1, ly, lc, 1.5)
  elseif kind == "segments" then              -- Bitwig's: the shape, filled, its loop blue
    local pts, ls, le = M.sg_get(tr, li)
    if pts then D.seg_shape(dl, pts, ls, le, cx0, cy0, cw, ch, on, r.TrackFX_GetParam(tr, li, 10)) end
  elseif kind == "random" then                -- Bitwig's: a dice, the output a yellow line across
    local ly = cy0 + (1 - v) * ch
    r.ImGui_DrawList_AddLine(dl, cx0, ly, cx0 + cw, ly, on and 0xE8C547FF or C.dim, 1.5)
    local ds, dcx, dcy = math.min(18, ch * 0.7), cx0 + cw / 2, cy0 + ch / 2
    r.ImGui_DrawList_AddRectFilled(dl, dcx - ds / 2, dcy - ds / 2, dcx + ds / 2, dcy + ds / 2, 0x9A9A9AFF, 3)
    for _, pp in ipairs({ { -0.25, -0.25 }, { 0.25, -0.25 }, { 0, 0 }, { -0.25, 0.25 }, { 0.25, 0.25 } }) do
      r.ImGui_DrawList_AddCircleFilled(dl, dcx + pp[1] * ds, dcy + pp[2] * ds, math.max(1, ds * 0.07), 0x1A1A1AFF, 6)
    end
  else                                        -- Random, Follower, MIDI: the last ~2 s of output
    if kind == "midi" then
      local tp, cc = F.param_index_c(tr, li, "Type"), F.param_index_c(tr, li, "CC")
      local t = tp and math.floor(r.TrackFX_GetParam(tr, li, tp) + 0.5) or 0
      local lbl = ({ "CC " .. (cc and math.floor(r.TrackFX_GetParam(tr, li, cc) + 0.5) or 1), "Bend", "Pressure", "Velocity" })[t + 1]
      r.ImGui_DrawList_AddText(dl, cx0, cy0 - 2, C.label, lbl or "")
    end
    local hst = M.history(lg, v)
    local n = #hst
    for k = 1, n do
      local idx = (hst.i + k - 1) % n + 1
      r.ImGui_DrawList_PathLineTo(dl, cx0 + (k - 1) / math.max(1, 63) * cw, cy0 + (1 - hst[idx]) * ch)
    end
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.6)
  end
  if kind ~= "macro" and kind ~= "random" and kind ~= "sh" and kind ~= "segments" then                     -- the output, a thin meter at the left
    r.ImGui_DrawList_AddRectFilled(dl, x + 2, cy0, x + 4, cy0 + ch, C.k_track)
    r.ImGui_DrawList_AddRectFilled(dl, x + 2, cy0 + (1 - v) * ch, x + 4, cy0 + ch, C.mod)
  end
  U.arrow(dl, x + w - 5, y + (th - 22) / 2, 1, shown and C.text or C.dim)   -- Bitwig's ">"
  local nrt = #M.routes_all(tr, lg)
  local badge = S.rbadge and nrt > 0
  r.ImGui_DrawList_AddText(dl, x + 26, y + th - 19, C.dim, H.fit(MP.title(tr, li, kind), w - (badge and 50 or 30)))
  if badge then D.route_badge(tr, lg, x + w - 12, y + th - 12, nrt, dl) end
  if hov and not act then
    local n = nrt
    r.ImGui_SetTooltip(ctx, MODS[kind].menu .. (kind == "lfo" and (" - " .. SHAPES[shape + 1]) or "") .. ", " .. n
      .. (n == 1 and " target" or " targets") .. (kind == "macro" and "\nDrag: its value. Click: its editor." or "\nClick: its editor.")
      .. " Right-click: more")
  end
  -- the routing button
  local by = y + th - 22
  r.ImGui_SetCursorScreenPos(ctx, x + 2, by)
  if r.ImGui_InvisibleButton(ctx, "##route", 22, 18) then
    S.route, S.route_out = (not routing) and lg or nil, nil
    S.route_src = S.route and { track = r.GetTrackGUID(tr), lg = lg, label = MODS[kind].label } or nil
  end
  local rh = r.ImGui_IsItemHovered(ctx)
  local rc = routing and ((r.time_precise() * 3) % 1 < 0.5 and C.accent or C.mod) or (rh and C.text or C.mod)
  U.i_mod(dl, x + 14, by + 9, rc)
  if rh then
    r.ImGui_SetTooltip(ctx, routing and "Click a parameter and drag up or down for the amount.\nClick here (or Esc) to finish."
      or "Routing: click, then click a parameter and drag")
  end
  D.tile_menu(tr, li, lg, kind, on, shape, open_page, owner)
end
-- a parameter's value at t (0..1) as text: the plug-in's own when it can say it, else its own units
-- (a JSFX), else per cent
function M.vtext(tr, i, p, t)
  t = H.clamp(t, 0, 1)
  local ok, txt = r.TrackFX_FormatParamValueNormalized(tr, i, p, t, "")
  if ok and txt ~= "" then return txt end
  local mn, mx = F.range(tr, i, p)
  if mn == 0 and mx == 1 then return ("%d %%"):format(math.floor(t * 100 + 0.5)) end
  local v = mn + t * (mx - mn)
  return (mx - mn >= 100 and "%.0f" or "%.2f"):format(v)
end
-- a small key in a list, as Bitwig's: dark, the letters in the blue of modulation (grey: off)
function U.sbtn(label, lit)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x2A2A2AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x3A3A3AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x1A1A1AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), lit == false and 0x8A8A8AFF or C.mod)
  local hit = r.ImGui_SmallButton(ctx, label)
  r.ImGui_PopStyleColor(ctx, 4)
  return hit
end
-- the curve of a route: points to drag (double-click: one more / one less), the lines bend by dragging
-- them; the moving dot is where the modulator is
function D.remap_editor(tr, rt)                     -- (tr: the route's own track)
  local ri = rt.remap and F.index(tr, rt.remap)
  if not ri then U.text_col(C.dim, "..."); return end
  local pts = M.rm_get(tr, ri)
  local W, HH = 260, 170
  if not pts then
    U.text_col(C.dim, "An older curve: remove it and add it again.")
  else
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "##rmg", W, HH)
    local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    local gx, gy, gw, gh = x0 + 8, y0 + 8, W - 16, HH - 16
    local function X(v) return gx + gw * v end
    local function Y(v) return gy + gh * (1 - v) end
    local mx, my = r.ImGui_GetMousePos(ctx)
    local near, nd = nil, 9 * 9
    for k, e in ipairs(pts) do
      local d = (mx - X(e.x)) ^ 2 + (my - Y(e.y)) ^ 2
      if d < nd then near, nd = k, d end
    end
    local seg = 1
    local fx = H.clamp((mx - gx) / gw, 0, 1)
    while seg < #pts - 1 and fx >= pts[seg + 1].x do seg = seg + 1 end
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      local ok = false
      if near then
        if near > 1 and near < #pts then table.remove(pts, near); ok = true end
      elseif #pts < 8 then
        table.insert(pts, seg + 1, { x = fx, y = H.clamp(1 - (my - gy) / gh, 0, 1), b = 0 })
        ok = true
      else
        H.say("a curve has at most 8 points")
      end
      if ok then
        r.Undo_BeginBlock2(0)
        M.rm_set(tr, ri, pts)
        r.Undo_EndBlock2(0, "Devices: remap curve", -1)
      end
      S.rmdrag = nil
    elseif r.ImGui_IsItemActivated(ctx) then
      S.rmdrag = { k = near, seg = seg, moved = false }
    end
    local d = S.rmdrag
    if act and d and not (d.k and not pts[d.k]) and pts[(d.seg or 1) + 1] then
      local dx, dy = r.ImGui_GetMouseDelta(ctx)
      if dx ~= 0 or dy ~= 0 then
        local fine = H.mods() and 0.1 or 1
        if d.k then
          local e = pts[d.k]
          d.x, d.y = (d.x or e.x) + dx / gw * fine, (d.y or e.y) - dy / gh * fine   -- (its own place, also past an edge)
          if d.k > 1 and d.k < #pts then e.x = H.clamp(d.x, pts[d.k - 1].x, pts[d.k + 1].x) end
          e.y = H.clamp(d.y, 0, 1)
        else
          local e = pts[d.seg]
          local up = pts[d.seg + 1].y >= e.y and 1 or -1
          e.b = H.clamp(e.b + dy / 90 * up * fine, -1, 1)
        end
        M.rm_set(tr, ri, pts)
        d.moved = true
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if d and d.moved then r.Undo_OnStateChangeEx2(0, "Devices: remap curve", 2, -1) end
      S.rmdrag = nil
    end
    r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x0 + W, y0 + HH, C.headbox, 3)
    for k = 1, 3 do
      r.ImGui_DrawList_AddLine(dl, X(k / 4), gy, X(k / 4), gy + gh, 0xFFFFFF10, 1)
      r.ImGui_DrawList_AddLine(dl, gx, Y(k / 4), gx + gw, Y(k / 4), 0xFFFFFF10, 1)
    end
    for k = 1, #pts - 1 do                          -- (each line apart, so a step stays upright)
      local a, b = pts[k], pts[k + 1]
      for t8 = 0, 24 do
        local t = t8 / 24
        r.ImGui_DrawList_PathLineTo(dl, X(a.x + (b.x - a.x) * t), Y(a.y + (b.y - a.y) * M.rm_bend(t, a.b)))
      end
      r.ImGui_DrawList_PathStroke(dl, (hov and not near and not act and seg == k) and C.text or C.accent, 0, 2)
    end
    for k, e in ipairs(pts) do
      local on = (d and d.k == k) or (not act and near == k and hov)
      r.ImGui_DrawList_AddCircleFilled(dl, X(e.x), Y(e.y), on and 5 or 4, on and C.text or C.accent, 12)
    end
    local xi = H.clamp(r.TrackFX_GetParamNormalized(tr, ri, 1), 0, 1)
    r.ImGui_DrawList_AddLine(dl, X(xi), gy, X(xi), gy + gh, C.mod_dim, 1)
    r.ImGui_DrawList_AddCircleFilled(dl, X(xi), Y(M.rm_eval(pts, xi)), 4, C.mod, 12)
    if hov and not act then
      r.ImGui_SetTooltip(ctx, near and ((near > 1 and near < #pts) and "Drag: move. Double-click: remove" or "Drag: up and down")
        or "Drag a line: bend it. Double-click: a new point")
    end
    for k, sh in ipairs(M.RM_SHAPES) do
      if k > 1 then r.ImGui_SameLine(ctx) end
      if U.sbtn(sh[1]) then
        r.Undo_BeginBlock2(0)
        M.rm_set(tr, ri, sh[2])
        r.Undo_EndBlock2(0, "Devices: remap curve", -1)
      end
    end
    if U.sbtn("Invert") then
      for _, e in ipairs(pts) do e.y = 1 - e.y end
      r.Undo_BeginBlock2(0)
      M.rm_set(tr, ri, pts)
      r.Undo_EndBlock2(0, "Devices: remap curve", -1)
    end
    -- the shared curve presets (Alain): those with at most 8 points, and Save
    r.ImGui_SameLine(ctx)
    if U.sbtn("Curves...") then r.ImGui_OpenPopup(ctx, "##rmcv") end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Your saved curves (the ones from Segments too) and Save") end
    if r.ImGui_BeginPopup(ctx, "##rmcv") then
      D.cv_items(8, M.RM_SHAPES, pts, nil, nil, function(c)
        r.Undo_BeginBlock2(0)
        M.rm_set(tr, ri, CV.copy(c.pts))
        r.Undo_EndBlock2(0, "Devices: remap curve " .. c.name, -1)
      end, r.TrackFX_GetFXGUID(tr, ri) or "rm")
      r.ImGui_EndPopup(ctx)
    end
    r.ImGui_SameLine(ctx)
  end
  if U.sbtn("Remove remap") then
    local tg, tp = rt.tgt, rt.p
    H.later(function() M.remap_remove(tr, tg, tp) end)
    r.ImGui_CloseCurrentPopup(ctx)
  end
end
-- the target's knob in the list of routes: its base (drag it), the range the modulator sweeps (also
-- of a bypassed route, so it can be set before it is on), where it is now. Returns the base
function D.route_knob(tr, ti, p, amt, byp, pts)       -- (pts: its curve, which sets the range)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_InvisibleButton(ctx, "##rk", 34, 36)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local cur = r.TrackFX_GetParamNormalized(tr, ti, p)
  local base = F.base_get(tr, ti, p) or cur
  -- (own drag, not D.drag: with routing on that one sets the amount; here the knob is always the base.
  -- It goes on from its own value: a stepped parameter would lose the small moves)
  if r.ImGui_IsItemActivated(ctx) then S.rkv = base end
  if act and S.rkv then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    if dy ~= 0 then
      S.rkv = H.clamp(S.rkv - dy / 160 * (H.mods() and 0.1 or 1), 0, 1)
      F.base_set(tr, ti, p, S.rkv)
      S.rkmoved = true
    end
    base = S.rkv
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.rkmoved then r.Undo_OnStateChangeEx2(0, "Devices: base value", 2, -1) end
    S.rkv, S.rkmoved = nil, nil
  end
  local off = F.cfg(tr, ti, p, "plink.offset") or 0
  local s0, s1, lo, hi = 0, 1, 0, 1
  if pts then
    s0, s1, lo, hi = pts[1].y, pts[#pts].y, 1, 0
    for _, e in ipairs(pts) do lo, hi = math.min(lo, e.y), math.max(hi, e.y) end
  end
  local a, b = base + amt * (s0 + off), base + amt * (s1 + off)
  local ka, kb = base + amt * (lo + off), base + amt * (hi + off)
  U.knob(r.ImGui_GetWindowDrawList(ctx), x + 17, y + 18, 11, base, byp and base or cur, true, hov, math.min(ka, kb), math.max(ka, kb))
  if hov and not act then r.ImGui_SetTooltip(ctx, "Base value: drag (Shift: fine)\nOrange: the base, dim blue: the range, blue: where it is now") end
  return base, a, b
end
-- the number of a modulator's routes in a small round key (an option); a click lists them, each
-- with its amount to drag, its device to select and a cross to remove it
function D.route_badge(tr, lg, cx, cy, n, dl)
  r.ImGui_SetCursorScreenPos(ctx, cx - 8, cy - 8)
  if r.ImGui_InvisibleButton(ctx, "##rbadge", 16, 16) then r.ImGui_OpenPopup(ctx, "##rlist") end
  local hov = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 7.5, hov and 0x2E2E2EFF or 0x0E0E0EFF, 16)
  r.ImGui_DrawList_AddCircle(dl, cx, cy, 7.5, C.mod, 16, 1)
  local t = tostring(n)
  local tw = r.ImGui_CalcTextSize(ctx, t) * 10 / 13
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, cx - tw / 2, cy - 6, C.mod, t)
  if hov then r.ImGui_SetTooltip(ctx, n .. (n == 1 and " route" or " routes") .. "\nClick: the list (amounts, invert, bypass, remove)") end
  if r.ImGui_BeginPopup(ctx, "##rlist") then
    U.text_col(C.dim, "ROUTES")
    for k, rt in ipairs(M.routes_all(tr, lg)) do
      local rtr = rt.t or tr                        -- (another track: through a Global)
      local ti = F.index(rtr, rt.tgt)
      if ti then
        r.ImGui_PushID(ctx, (rt.t and r.GetTrackGUID(rt.t) or "") .. rt.tgt .. ":" .. rt.p)     -- (not its place: its curve window is open while the list changes)
        local pn = select(2, r.TrackFX_GetParamName(rtr, ti, rt.p, ""))
        local sc = F.cfg(rtr, ti, rt.p, "plink.scale") or 0
        local byp = M.rbyp(rtr, rt.tgt, rt.p, sc)      -- (bypassed: the amount that waits)
        local amt = byp or sc
        local function put(nv)
          if byp then M.rbyp_set(rtr, rt.tgt, rt.p, nv) else F.set(rtr, ti, rt.p, "plink.scale", nv) end
        end
        local kx, ky = r.ImGui_GetCursorScreenPos(ctx)
        local rmi = rt.remap and F.index(rtr, rt.remap)
        local base, ra, rb = D.route_knob(rtr, ti, rt.p, amt, byp, rmi and M.rm_get(rtr, rmi))
        local rtxt = M.vtext(rtr, ti, rt.p, ra) .. "  >  " .. M.vtext(rtr, ti, rt.p, rb) .. "     base " .. M.vtext(rtr, ti, rt.p, base)
        r.ImGui_DrawList_AddText(r.ImGui_GetWindowDrawList(ctx), kx + 118, ky + 20, byp and C.dim or C.mod, H.fit(rtxt, 300))
        r.ImGui_SetCursorScreenPos(ctx, kx + 42, ky + 2)
        if byp then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), C.dim) end
        r.ImGui_SetNextItemWidth(ctx, 70)
        local chg, v = r.ImGui_DragDouble(ctx, "##amt", amt * 100, 0.5, -200, 200, "%.0f %%")
        if chg then put(v / 100); S.rldrag = true end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) and S.rldrag then
          S.rldrag = nil
          r.Undo_OnStateChangeEx2(0, "Devices: modulation amount", -1, -1)
        end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Amount: drag (Shift: fine), double-click: type") end
        r.ImGui_SameLine(ctx)
        local tname = rt.t and (select(2, r.GetTrackName(rt.t)) .. ": ") or ""
        if r.ImGui_Selectable(ctx, H.fit(tname .. F.name(rtr, ti) .. " / " .. pn, 220) .. "##rs", S.guid == rt.tgt and not rt.t, 0, 220, 0) then
          if rt.t then r.SetOnlyTrackSelected(rt.t) end
          S.guid = rt.tgt
        end
        if r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, tname .. F.name(rtr, ti) .. " / " .. pn .. (rt.t and "\nClick: go to that track" or "\nClick: select this device"))
        end
        if byp then r.ImGui_PopStyleColor(ctx) end
        r.ImGui_SameLine(ctx)
        if U.sbtn("inv") and amt ~= 0 then
          r.Undo_BeginBlock2(0)
          put(-amt)
          r.Undo_EndBlock2(0, "Devices: invert modulation", -1)
        end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Invert: what went up goes down") end
        r.ImGui_SameLine(ctx)
        -- up from the base or around it: the source's polarity (Bitwig's), so all routes of this source
        local bi = (F.cfg(rtr, ti, rt.p, "plink.offset") or 0) < -0.25
        local sli = F.index(tr, lg)
        local canbip = sli and (M.bip_multi(tr, sli) or F.param_index_c(tr, sli, "Bipolar"))
        if U.sbtn(bi and "bi###bip" or "uni###bip", bi) and canbip then M.set_bipolar(tr, lg, not bi, rt.out) end
        if r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, (bi and "Bipolar: swings around the base. Click: unipolar" or "Unipolar: goes up from the base. Click: bipolar")
            .. "\n(the source's polarity: all routes of this " .. (sli and M.bip_multi(tr, sli) and "macro or output" or "modulator") .. ")")
        end
        r.ImGui_SameLine(ctx)
        -- (lit while it works; 0 % has nothing to bypass)
        local bhit = U.sbtn(byp and "off###byp" or "on###byp", not byp)
        if bhit and (byp or sc ~= 0) then
          r.Undo_BeginBlock2(0)
          if byp then
            F.set(rtr, ti, rt.p, "plink.scale", byp)
            M.rbyp_set(rtr, rt.tgt, rt.p)
          else
            M.rbyp_set(rtr, rt.tgt, rt.p, sc)
            F.set(rtr, ti, rt.p, "plink.scale", 0)
          end
          r.Undo_EndBlock2(0, byp and "Devices: modulation on" or "Devices: bypass modulation", -1)
        end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, byp and "Bypassed. Click: on again" or "Click: bypass this route (it keeps its amount)") end
        r.ImGui_SameLine(ctx)
        -- its curve (remap): a click makes one (straight) or opens the one it has
        local chit = U.sbtn("curve", rt.remap ~= nil)
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, rt.remap and "Its remap curve. Click: edit it" or "Remap: a curve between the modulator and this parameter") end
        if chit then
          local on, tg, tp = rt.remap, rt.tgt, rt.p
          H.later(function() if on then M.remap_own(rtr, tg, tp) else M.remap_add(rtr, tg, tp) end end)
          r.ImGui_OpenPopup(ctx, "##remap")
        end
        if r.ImGui_BeginPopup(ctx, "##remap") then
          U.text_col(C.dim, "REMAP  " .. pn)
          D.remap_editor(rtr, rt)
          r.ImGui_EndPopup(ctx)
        end
        r.ImGui_SameLine(ctx)
        if U.sbtn("x") then
          local tp = rt.p
          H.later(function() M.unroute(rtr, F.index(rtr, rt.tgt) or ti, tp) end)
        end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Remove this route") end
        r.ImGui_SetCursorScreenPos(ctx, kx, ky + 37)
        r.ImGui_Dummy(ctx, 1, 1)
        r.ImGui_PopID(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end
function D.tile_menu(tr, li, lg, kind, on, shape, open_page, owner)
  if r.ImGui_BeginPopup(ctx, "##tilemenu") then
    if kind == "lfo" then
      local shp = F.param_index_c(tr, li, "Shape")
      for k, nm in ipairs(SHAPES) do
        if r.ImGui_MenuItem(ctx, nm, nil, shape == k - 1) and shp then r.TrackFX_SetParam(tr, li, shp, k - 1) end
      end
      r.ImGui_Separator(ctx)
    end
    if EXTRA[kind] and (kind == "button" or kind == "buttons") then
      D.extra_items(tr, li, lg, EXTRA[kind])
      r.ImGui_Separator(ctx)
    elseif r.ImGui_MenuItem(ctx, kind == "ext" and "Its knobs" or "Its editor", nil, S.mexp[owner] == lg) then
      open_page()
    end
    if M.PAGES[kind] and kind ~= "macro4" and kind ~= "macro8" and owner ~= "TRACK" and r.ImGui_MenuItem(ctx, "Its remote controls page") then
      S.vr[owner], S.rcmod[owner] = true, lg
    end
    if r.ImGui_MenuItem(ctx, "Active", nil, on) then r.TrackFX_SetEnabled(tr, li, not on) end
    if kind == "ext" then
      if r.ImGui_MenuItem(ctx, "Its outputs...") then S.extout_open = lg end
      if r.ImGui_MenuItem(ctx, "Show the plug-in") then r.TrackFX_Show(tr, li, 3) end
      if r.ImGui_MenuItem(ctx, "Back to an ordinary plug-in") then H.later(function() M.ext_unmake(tr, lg) end) end
    elseif r.ImGui_MenuItem(ctx, "Show the JSFX") then r.TrackFX_Show(tr, li, 3) end
    for _, rt in ipairs(M.routes_all(tr, lg)) do
      local rtr = rt.t or tr
      local ti = F.index(rtr, rt.tgt)
      if ti then
        local pn = select(2, r.TrackFX_GetParamName(rtr, ti, rt.p, ""))
        if r.ImGui_MenuItem(ctx, "Remove routing: " .. (rt.t and (select(2, r.GetTrackName(rt.t)) .. ": ") or "") .. F.name(rtr, ti) .. " / " .. pn) then
          local tg, tp = rt.tgt, rt.p
          H.later(function() M.unroute(rtr, F.index(rtr, tg) or ti, tp) end)
        end
      end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Save as preset...") then S.mpsave = { li = li, lg = lg, kind = kind, buf = kind == "ext" and F.name(tr, li) or MP.title(tr, li, kind) }; S.mpsave_open = true end
    if r.ImGui_MenuItem(ctx, "Show the number of routes on the tiles", nil, S.rbadge) then
      S.rbadge = not S.rbadge
      r.SetExtState("TK Bit Devices", "route_badge", S.rbadge and "1" or "0", true)
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Delete") then H.later(function() M.delete_lfo(tr, lg) end) end
    r.ImGui_EndPopup(ctx)
  end
  -- the name for a new preset
  if S.mpsave_open and S.mpsave and S.mpsave.lg == lg then S.mpsave_open = nil; r.ImGui_OpenPopup(ctx, "##mpsave") end
  if r.ImGui_BeginPopup(ctx, "##mpsave") then
    local e = S.mpsave
    if e then
      U.text_col(C.dim, "Save as preset (it shows in the + of the modulators)")
      r.ImGui_SetNextItemWidth(ctx, 200)
      if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
      local chg, buf = r.ImGui_InputText(ctx, "##mpsname", e.buf)
      if chg then e.buf = buf end
      local enter = r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false)
      r.ImGui_SameLine(ctx)
      if (r.ImGui_Button(ctx, "Save") or enter) and e.buf ~= "" then
        local eli = F.index(tr, e.lg) or e.li
        MP.store(tr, eli, e.kind, e.buf)
        S.mpsave = nil
        r.ImGui_CloseCurrentPopup(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- Bitwig's Modulators pane: three slots to start with, three more when they are full
-- (Bitwig: three slots; when they are full a new column of three appears, the pane grows)
function M.mod_cols(guid) return math.floor(#(S.owned[guid] or {}) / 3) + 1 end
function D.mods(tr, guid, x, y, w, h)
  local list = S.owned[guid] or {}
  local cols = M.mod_cols(guid)
  local n = 3 * cols
  local th = math.floor(h / 3)
  local cw = (w - (cols - 1) * 2) / cols
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if not r.ImGui_BeginChild(ctx, "##mods", w, h, 0, r.ImGui_WindowFlags_NoScrollbar()) then return end
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
  for k = 1, n do
    local col, row = (k - 1) // 3, (k - 1) % 3
    local tx, ty = x0 + col * (cw + 2), y0 + row * th
    r.ImGui_PushID(ctx, k)
    if list[k] then
      D.tile(tr, list[k], tx, ty, cw, th - 1, dl, guid)
    else
      r.ImGui_SetCursorScreenPos(ctx, tx, ty)
      if r.ImGui_InvisibleButton(ctx, "##add", cw, th - 1) then M.browse(tr, nil, { mode = "mod", owner = guid }) end
      if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##addmod") end
      local hov = r.ImGui_IsItemHovered(ctx)
      if hov then r.ImGui_DrawList_AddRectFilled(dl, tx, ty, tx + cw, ty + th - 1, C.hover) end
      U.plus(dl, tx + cw / 2, ty + th / 2, hov and C.text or C.dim)
      if hov then r.ImGui_SetTooltip(ctx, "Add a modulator: click for the browser, right-click for the quick menu") end
      if r.ImGui_BeginPopup(ctx, "##addmod") then
        U.text_col(C.dim, "MODULATORS")
        for _, mk in ipairs(MODS.order) do
          if r.ImGui_MenuItem(ctx, MODS[mk].menu) then
            H.later(function()                -- (after the frame, as "Modulate with a new LFO")
              local li = M.add_mod(tr, guid, mk)
              if li then S.vr[guid], S.rcmod[guid] = true, r.TrackFX_GetFXGUID(tr, li) end
            end)
          end
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Plug-in as modulator...") then M.browse(tr, nil, { mode = "mod", owner = guid, kind = "plug" }) end
        if r.ImGui_IsItemHovered(ctx) then
          r.ImGui_SetTooltip(ctx, "Any plug-in (an LFO, a generator, a JSFX of your own): its parameters become outputs\nyou route like any modulator. It changes no sound (its Wet goes to 0).")
        end
        D.mp_items(function(pr)
          H.later(function()
            local li = MP.add(tr, guid, pr)
            if li and pr.kind ~= "ext" then S.vr[guid], S.rcmod[guid] = true, r.TrackFX_GetFXGUID(tr, li) end
          end)
        end)
        r.ImGui_EndPopup(ctx)
      end
    end
    if row < 2 then r.ImGui_DrawList_AddLine(dl, tx, ty + th - 0.5, tx + cw, ty + th - 0.5, C.pane_edge, 1) end
    if col > 0 and row == 0 then r.ImGui_DrawList_AddLine(dl, tx - 1, y0, tx - 1, y0 + 3 * th, C.pane_edge, 1) end
    r.ImGui_PopID(ctx)
  end
  if S.extpick == guid then S.extpick = nil; r.ImGui_OpenPopup(ctx, "##extpick") end
  D.fxpicker(tr, "##extpick", function(name) H.later(function() M.ext_add(tr, guid, name) end) end, false)
  r.ImGui_SetCursorScreenPos(ctx, x0, y0 + 3 * th)
  r.ImGui_Dummy(ctx, 1, 0)
  r.ImGui_EndChild(ctx)
end

function D.pane(dl, x1, y1, x2, y2)
  r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, C.pane, 4)
  r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, C.pane_edge, 4, 0, 1)
end

-- the modulator tiles (a column of 3 per 3) and the unfolded editor of one: their width, and
-- drawing them; owner = a device's GUID, or "TRACK" for the track's own modulators
function D.modpanes_w(tr, owner)
  if not S.vm[owner] then return 0 end
  local ex = S.mexp[owner]
  local exli = ex and F.index(tr, ex)
  if ex and not exli then S.mexp[owner], ex = nil, nil end
  local exkind = ex and not r.TrackFX_GetOffline(tr, exli) and F.mod_kind(tr, exli)
  if D.NOEDIT[exkind] then exkind = nil end         -- (selected, nothing to unfold)
  return MPW * M.mod_cols(owner) + (exkind and (EXW[exkind] or 4 * SLOT + 16) or 0)
end
function D.modpanes(tr, owner, bx, y, h, dl)
  if not S.vm[owner] then return 0 end
  local mpw = MPW * M.mod_cols(owner)
  D.pane(dl, bx + 1, y + 3, bx + mpw - 2, y + h - 3)
  D.mods(tr, owner, bx + 2, y + 4, mpw - 4, h - 8)
  local w = mpw
  local ex = S.mexp[owner]
  local exli = ex and F.index(tr, ex)
  local exkind = exli and not r.TrackFX_GetOffline(tr, exli) and F.mod_kind(tr, exli)
  if D.NOEDIT[exkind] then exkind = nil end
  if exkind then                              -- the unfolded modulator editor, right of the tiles
    local exw = EXW[exkind] or 4 * SLOT + 16
    D.pane(dl, bx + w + 1, y + 3, bx + w + exw - 2, y + h - 3)
    D.mexp(tr, exli, ex, exkind, bx + w + 2, y + 5, exw - 4, h - 10, dl)
    w = w + exw
  end
  return w
end

---------------------------------------------------------------- Bit EQ (Bitwig's EQ+)
-- The device body of a TK Bit EQ instead of the parameter list: Shift, Gain and Range on top,
-- the graph (the grey spectrum, the curve, a numbered node per band), the selected band below.
-- The curve is computed with the JSFX's own formulas from the parameters as they play, so the
-- drawing is the sound. The curve is white where it is flat; where it bends it takes the colour
-- of where it is, red low to light blue high (as in Bitwig's EQ+).
local EQW = 330
local EQ_NAMES = { [0] = "Bell", "Low-shelf", "High-shelf", "Low cut", "High cut", "Notch", "Band-pass" }
local EQ_GAINED = { [0] = true, [1] = true, [2] = true }
S.eqc, S.eqsel, S.eqcurve, S.eqslots, S.eqspec = {}, {}, {}, {}, {}

-- is FX i a Bit EQ (by its original name or its file; cached per GUID)
function F.is_eq(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return false end
  local c = S.eqc[g]
  if c == nil then
    local ok, on = r.TrackFX_GetNamedConfigParm(tr, i, "original_name")
    local ok2, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    c = (ok and on:sub(-9) == "TK Bit EQ") or (ok2 and id:find("TK Bit EQ.jsfx", 1, true) ~= nil) or false
    S.eqc[g] = c
  end
  return c
end
function M.eq_p(b, k) return 4 + (b - 1) * 6 + k end   -- k: 0 on, 1 type, 2 freq, 3 gain, 4 Q, 5 slope

-- a new RS5k feels the velocity (Bitwig's samplers do): its gain at the lowest velocity -30 dB
-- below; RS5k's own default plays soft notes almost as loud as hard ones
function M.smp_velsens(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  local m = g and M.smp_map(tr, i, g)
  if m and m.velmin then F.norm_for(tr, i, m.velmin, -30) end
end
-- Bit Sampler: an RS5k (the Sampler view draws it), playing on the keys around C3 at once, as
-- Bitwig's Sampler does (ROOT; a drum pad's RS5k plays every key at its own pitch instead)
function M.add_sampler(tr, pos)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, "ReaSamplOmatic5000 (Cockos)", false, -1000 - pos)
  if fi >= 0 then
    M.links_fix(tr, snap)
    r.TrackFX_Show(tr, fi, 2)
    local g = r.TrackFX_GetFXGUID(tr, fi)
    M.smp_set_root(tr, fi, M.smp_map(tr, fi, g), g, 48)
    M.smp_velsens(tr, fi)
    S.guid = g
  else
    H.say("could not add ReaSamplOmatic5000")
  end
  r.Undo_EndBlock2(0, "Devices: add Bit Sampler", -1)
  F.scan(tr, true)
end
function M.add_eq(tr, pos)
  if not M.install("eq") then H.say("could not write TK Bit EQ.jsfx"); return end
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/TK Bit EQ.jsfx", false, -1000 - pos)
  if fi < 0 then fi = r.TrackFX_AddByName(tr, "JS:TK Bit EQ", false, -1000 - pos) end
  if fi >= 0 then
    M.links_fix(tr, snap)
    r.TrackFX_SetNamedConfigParm(tr, fi, "renamed_name", "Bit EQ")
    r.TrackFX_SetParam(tr, fi, 3, 0)
    r.TrackFX_Show(tr, fi, 2)
    S.guid = r.TrackFX_GetFXGUID(tr, fi)
  else
    H.say("could not add Bit EQ")
  end
  r.Undo_EndBlock2(0, "Devices: add Bit EQ", -1)
  F.scan(tr, true)
end

-- the JSFX's biquad (RBJ), normalized: b0, b1, b2, a1, a2
function M.eq_coef(t, f, g, q, sr)
  local w = 2 * math.pi * f / sr
  local cw, sw = math.cos(w), math.sin(w)
  local al, A = sw / (2 * q), 10 ^ (g / 40)
  local b0, b1, b2, a0, a1, a2
  if t == 0 then
    b0, b1, b2, a0, a1, a2 = 1 + al * A, -2 * cw, 1 - al * A, 1 + al / A, -2 * cw, 1 - al / A
  elseif t == 1 then
    local sa = 2 * math.sqrt(A) * al
    b0, b1, b2 = A * ((A + 1) - (A - 1) * cw + sa), 2 * A * ((A - 1) - (A + 1) * cw), A * ((A + 1) - (A - 1) * cw - sa)
    a0, a1, a2 = (A + 1) + (A - 1) * cw + sa, -2 * ((A - 1) + (A + 1) * cw), (A + 1) + (A - 1) * cw - sa
  elseif t == 2 then
    local sa = 2 * math.sqrt(A) * al
    b0, b1, b2 = A * ((A + 1) + (A - 1) * cw + sa), -2 * A * ((A - 1) + (A + 1) * cw), A * ((A + 1) + (A - 1) * cw - sa)
    a0, a1, a2 = (A + 1) - (A - 1) * cw + sa, 2 * ((A - 1) - (A + 1) * cw), (A + 1) - (A - 1) * cw - sa
  elseif t == 3 then
    b0, b1, b2, a0, a1, a2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2, 1 + al, -2 * cw, 1 - al
  elseif t == 4 then
    b0, b1, b2, a0, a1, a2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2, 1 + al, -2 * cw, 1 - al
  elseif t == 5 then
    b0, b1, b2, a0, a1, a2 = 1, -2 * cw, 1, 1 + al, -2 * cw, 1 - al
  else
    b0, b1, b2, a0, a1, a2 = al, 0, -al, 1 + al, -2 * cw, 1 - al
  end
  return { b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0 }
end
-- a band's stages, as the JSFX builds them (cuts: Butterworth, the band's Q on the last stage)
function M.eq_stages(t, f, g, q, slope, sr)
  if t == 3 or t == 4 then
    local n, out = slope + 1, {}
    for k = 1, n do
      local qq = n == 1 and q or 1 / (2 * math.cos((2 * k - 1) * math.pi / (4 * n)))
      if n > 1 and k == n then qq = qq * q / 0.7071 end
      out[k] = M.eq_coef(t, f, 0, qq, sr)
    end
    return out
  end
  return { M.eq_coef(t, f, g, q, sr) }
end
-- |H| of a stage in dB at e^jw, given cos/sin of w and 2w
local function biq_db(c, c1, s1, c2, s2)
  local nr, ni = c[1] + c[2] * c1 + c[3] * c2, -(c[2] * s1 + c[3] * s2)
  local dr, di = 1 + c[4] * c1 + c[5] * c2, -(c[4] * s1 + c[5] * s2)
  local num, den = nr * nr + ni * ni, dr * dr + di * di
  return 10 * math.log(math.max(num, 1e-30) / math.max(den, 1e-30), 10)
end

-- the log sliders: position 0..1 <-> Hz (20 Hz - 20 kHz) and Q (0.1 - 18)
function M.eq_hz(n) return 20 * 1000 ^ H.clamp(n, 0, 1) end
function M.eq_hzn(hz) return math.log(H.clamp(hz, 20, 20000) / 20) / math.log(1000) end
function M.eq_qv(n) return 0.1 * 180 ^ H.clamp(n, 0, 1) end
function M.eq_qn(q) return math.log(H.clamp(q, 0.1, 18) / 0.1) / math.log(180) end
-- the bands as they play: { on, t, f (base), fe (shifted), g, q, sl }
function M.eq_bands(tr, i, sr)
  local sh = r.TrackFX_GetParam(tr, i, 1)
  local mul = 2 ^ (sh / 12)
  local out = {}
  for b = 1, 8 do
    local function P(k) return r.TrackFX_GetParam(tr, i, M.eq_p(b, k)) end
    -- (REAPER reports a ":log" JSFX slider as its position 0..1, not its value: frequency and Q
    -- come from that position, with the sliders' own log scale)
    local f = M.eq_hz(r.TrackFX_GetParamNormalized(tr, i, M.eq_p(b, 2)))
    out[b] = { on = P(0) >= 0.5, t = math.floor(P(1) + 0.5), f = f, fe = H.clamp(f * mul, 10, sr * 0.49),
      g = P(3), q = M.eq_qv(r.TrackFX_GetParamNormalized(tr, i, M.eq_p(b, 4))), sl = math.floor(P(5) + 0.5) }
  end
  return out, sh
end

-- a colour from hue / saturation / value (0..1), as 0xRRGGBBFF
function U.hsv(h, s, v)
  local i = math.floor(h * 6)
  local f = h * 6 - i
  local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
  local rr, gg, bb
  i = i % 6
  if i == 0 then rr, gg, bb = v, t, p elseif i == 1 then rr, gg, bb = q, v, p elseif i == 2 then rr, gg, bb = p, v, t
  elseif i == 3 then rr, gg, bb = p, q, v elseif i == 4 then rr, gg, bb = t, p, v else rr, gg, bb = v, p, q end
  return (math.floor(rr * 255) << 24) | (math.floor(gg * 255) << 16) | (math.floor(bb * 255) << 8) | 0xFF
end
local function mix_col(a, b, t)
  local function ch(c, s) return (c >> s) & 0xFF end
  local function m(s) return math.floor(ch(a, s) + (ch(b, s) - ch(a, s)) * t + 0.5) end
  return (m(24) << 24) | (m(16) << 16) | (m(8) << 8) | 0xFF
end
-- the band types' little pictures (Bitwig draws one before the name)
local EQ_ICON = {
  [0] = { -6, 3, -3, 3, -1, -3, 1, -3, 3, 3, 6, 3 },
  [1] = { -6, -3, -2, -3, 2, 3, 6, 3 },
  [2] = { -6, 3, -2, 3, 2, -3, 6, -3 },
  [3] = { -6, 4, -3, -2, -1, -3, 6, -3 },
  [4] = { -6, -3, 1, -3, 3, -2, 6, 4 },
  [5] = { -6, -3, -1, -3, 0, 4, 1, -3, 6, -3 },
  [6] = { -6, 4, -2, -2, 0, -3, 2, -2, 6, 4 },
}
function U.eq_icon(dl, t, cx, cy, col)
  local p = EQ_ICON[t] or EQ_ICON[0]
  for k = 1, #p, 2 do r.ImGui_DrawList_PathLineTo(dl, cx + p[k], cy + p[k + 1]) end
  r.ImGui_DrawList_PathStroke(dl, col, 0, 1.4)
end
function U.fmt_hz(f)
  if f >= 1000 then return (f >= 10000 and "%.1f kHz" or "%.2f kHz"):format(f / 1000) end
  return ("%d Hz"):format(math.floor(f + 0.5))
end

-- a value field (Shift, Gain, the band's frequency, gain, Q): drag up / down (Shift: fine),
-- double-click: reset; with a routing button on it is modulated, while a remote slot learns
-- it is learnt
function D.eqval(tr, i, guid, p, id, x, y, w, text, col, reset)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, id, w, 16)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local modded = (S.mods[guid] or {})[p]
  if r.ImGui_IsItemActivated(ctx) then
    if S.learn and S.learn.guid == guid then D.learn_hit(tr, i, p) else D.route_hit(tr, i, p) end
  end
  if act and not (S.learn and S.learn.guid == guid) then
    local cur = r.TrackFX_GetParamNormalized(tr, i, p)
    D.drag(tr, i, p, modded and (F.base_get(tr, i, p) or cur) or cur, cur, modded, "EQ")
  end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if hov and reset and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if modded then F.base_set(tr, i, p, reset) else r.TrackFX_SetParamNormalized(tr, i, p, reset) end
  end
  if hov then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 16, 0x2A2A2AFF, 2) end
  local tw = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + w - tw - 2, y + 2, modded and C.mod or (col or C.value), text)
  return hov
end

-- the spectrum's slot (parameter p, "Spec Slot"): its own per JSFX (a copied one gets a new one)
function M.eq_slot(tr, i, g, p)
  p = p or 3
  local v, new = M.slot_pick("spec", g, math.floor(r.TrackFX_GetParam(tr, i, p) + 0.5))
  if new then r.TrackFX_SetParam(tr, i, p, v) end
  return v
end
-- the spectrum of slot (key: whose it is) in the box x0..x1, y0..y1: asks for it (the heartbeat)
-- and draws it while its counter moves; returns the sample rate it was measured at (or nil)
function D.spectrum(dl, key, slot, x0, x1, y0, y1)
  if not r.gmem_read then return nil end
  if not S.gmem then r.gmem_attach("TKBitSpec"); S.gmem = true end
  local gb = slot * 200
  S.eqhb = (S.eqhb or 0) + 1
  r.gmem_write(gb, S.eqhb)
  local sp = S.eqspec[key] or { n = -1, t = 0 }
  S.eqspec[key] = sp
  local n = r.gmem_read(gb + 2) or 0
  local now = r.time_precise()
  if n ~= sp.n then sp.n, sp.t = n, now end
  if now - sp.t < 0.5 then
    local px, py
    local w, h = x1 - x0, y1 - y0
    for j = 0, 127 do
      local d = r.gmem_read(gb + 8 + j) or -150
      local sx = x0 + w * (j + 0.5) / 128
      local sy = y1 - H.clamp((d + 90) / 96, 0, 1) * h
      if px then
        r.ImGui_DrawList_AddQuadFilled(dl, px, py, sx, sy, sx, y1, px, y1, 0x1C1C1CFF)
        r.ImGui_DrawList_AddLine(dl, px, py, sx, sy, 0x6A6A6AFF, 1)
      end
      px, py = sx, sy
    end
  end
  local sr = r.gmem_read(gb + 1)
  return (sr and sr >= 8000) and sr or nil
end

function D.eq_body(tr, i, guid, x, y, w, h, dl)
  local slot = M.eq_slot(tr, i, guid)
  if not S.gmem and r.gmem_attach then r.gmem_attach("TKBitSpec"); S.gmem = true end
  local sr = r.gmem_read and r.gmem_read(slot * 200 + 1) or 0
  if not sr or sr < 8000 then sr = 48000 end
  local bands, shift = M.eq_bands(tr, i, sr)
  local range = ({ 10, 20, 30 })[math.floor(r.TrackFX_GetParam(tr, i, 2) + 0.5) + 1] or 10
  local sel = S.eqsel[guid]
  if not sel or not bands[sel] then
    sel = 1
    for b = 1, 8 do if bands[b].on then sel = b break end end
    S.eqsel[guid] = sel
  end
  D.pane(dl, x + 1, y + 3, x + w - 1, y + h - 3)
  local shf, ctrl, alt = H.mods()
  -- the top row: Shift, Gain, Range
  local ty = y + 6
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 8, ty + 2, C.dim, "Shift")
  D.eqval(tr, i, guid, 1, "##eqshift", x + 34, ty, 54, ("%.2f st"):format(shift), C.value, 0.5)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 104, ty + 2, C.dim, "Gain")
  D.eqval(tr, i, guid, 0, "##eqgain", x + 128, ty, 54, ("%.1f dB"):format(r.TrackFX_GetParam(tr, i, 0)), C.value, 0.5)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 196, ty + 2, C.dim, "Range")
  for k, v in ipairs({ 10, 20, 30 }) do
    local rx = x + 228 + (k - 1) * 32
    r.ImGui_SetCursorScreenPos(ctx, rx, ty)
    if r.ImGui_InvisibleButton(ctx, "##eqr" .. k, 30, 16) then
      r.TrackFX_SetParam(tr, i, 2, k - 1)
      r.Undo_OnStateChangeEx2(0, "Devices: EQ range", 2, -1)
    end
    local on = v == range
    local t = (on and "\u{B1}" or "\u{B1}") .. v
    if on then r.ImGui_DrawList_AddLine(dl, rx + 2, ty + 15, rx + 26, ty + 15, C.accent, 1) end
    r.ImGui_DrawList_AddTextEx(dl, font, 11, rx + 3, ty + 2, on and C.accent or C.dim, t)
  end
  -- the graph
  local gx0, gx1, gy0, gy1 = x + 6, x + w - 6, y + 26, y + h - 28
  local gw, gh = gx1 - gx0, math.max(20, gy1 - gy0)
  gy1 = gy0 + gh
  local gmid = gy0 + gh / 2
  local L1000 = math.log(1000)
  local function fx(f) return gx0 + gw * math.log(math.max(f, 20) / 20) / L1000 end
  local function dy(db) return gmid - db / range * (gh / 2) end
  r.ImGui_DrawList_AddRectFilled(dl, gx0, gy0, gx1, gy1, 0x0B0B0BFF, 2)
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
    local lx = fx(f)
    r.ImGui_DrawList_AddLine(dl, lx, gy0, lx, gy1, 0x1A1A1AFF, 1)
  end
  for _, d in ipairs({ -range, -range / 2, range / 2, range }) do
    r.ImGui_DrawList_AddLine(dl, gx0, dy(d), gx1, dy(d), 0x1A1A1AFF, 1)
  end
  for f, t in pairs({ [20] = "20", [100] = "100", [1000] = "1k", [10000] = "10k" }) do
    r.ImGui_DrawList_AddTextEx(dl, font, 10, fx(f) + 2, gy0 + 1, 0x5A5A5AFF, t)
  end
  -- the spectrum (only while the EQ measures)
  D.spectrum(dl, guid, slot, gx0, gx1, gy0, gy1)
  -- the curve (computed again only when a value or the size changed)
  local sig = { gw, gh, range, sr }
  for b = 1, 8 do
    local e = bands[b]
    sig[#sig + 1] = e.on and ("%d:%d:%.2f:%.2f:%.3f:%d"):format(b, e.t, e.fe, e.g, e.q, e.sl) or "-"
  end
  sig = table.concat(sig, "|")
  local cv = S.eqcurve[guid]
  if not cv or cv.sig ~= sig then
    cv = { sig = sig, x = {}, db = {}, dev = {} }
    local stages = {}
    for b = 1, 8 do
      local e = bands[b]
      if e.on then stages[b] = M.eq_stages(e.t, e.fe, e.g, e.q, e.sl, sr) end
    end
    local np = math.floor(gw / 2) + 1
    for k = 0, np - 1 do
      local t = k / (np - 1)
      local f = 20 * 1000 ^ t
      local wv = 2 * math.pi * math.min(f, sr * 0.499) / sr
      local c1, s1, c2, s2 = math.cos(wv), math.sin(wv), math.cos(2 * wv), math.sin(2 * wv)
      local tot, dev = 0, 0
      for b = 1, 8 do
        local st = stages[b]
        if st then
          local bd = 0
          for _, c in ipairs(st) do bd = bd + biq_db(c, c1, s1, c2, s2) end
          tot = tot + bd
          if math.abs(bd) > dev then dev = math.abs(bd) end
        end
      end
      -- (x kept as 0..1 of the graph: the screen position is added when drawn, so a scrolled
      -- row moves the curve with the device without computing it again)
      cv.x[k + 1], cv.db[k + 1], cv.dev[k + 1] = t, tot, dev
    end
    S.eqcurve[guid] = cv
  end
  local ylo, yhi = gy0 - 40, gy1 + 40
  for k = 2, #cv.x do
    local y1 = H.clamp(dy(cv.db[k - 1]), ylo, yhi)
    local y2 = H.clamp(dy(cv.db[k]), ylo, yhi)
    local t = (k - 1) / #cv.x
    local amt = H.clamp(cv.dev[k] / 1.5, 0, 1)
    local col = amt > 0.02 and mix_col(0xE6E6E6FF, U.hsv(0.62 * t, 0.85 - 0.45 * math.max(0, t - 0.75) / 0.25, 0.97), amt) or 0xE6E6E6FF
    r.ImGui_DrawList_AddLine(dl, gx0 + gw * cv.x[k - 1], y1, gx0 + gw * cv.x[k], y2, col, 2)
  end
  -- the nodes: on the gain for bell and shelves, on the curve for the others
  local function curve_at(px)
    local k = math.floor((px - gx0) / gw * (#cv.x - 1) + 0.5) + 1
    return cv.db[H.clamp(k, 1, #cv.db)] or 0
  end
  local nodes = {}
  for b = 1, 8 do
    local e = bands[b]
    if e.on then
      local nx = fx(e.fe)
      local ny = H.clamp(dy(EQ_GAINED[e.t] and e.g or curve_at(nx)), gy0 + 7, gy1 - 7)
      nodes[#nodes + 1] = { b = b, x = nx, y = ny }
    end
  end
  local se = bands[sel]
  if se.on then
    local sx = fx(se.fe)
    r.ImGui_DrawList_AddLine(dl, sx, gy0 + 14, sx, gy1, 0xFFFFFF70, 1)
    U.eq_icon(dl, se.t, sx, gy0 + 8, 0xFFFFFFFF)
  end
  for _, nd in ipairs(nodes) do
    r.ImGui_DrawList_AddCircleFilled(dl, nd.x, nd.y, 6, nd.b == sel and 0xFFFFFFFF or 0xD8D8D8FF, 16)
    local tw = r.ImGui_CalcTextSize(ctx, tostring(nd.b)) * 10 / 11
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, nd.x - tw / 2, nd.y - 6, 0x141414FF, tostring(nd.b))
  end
  r.ImGui_DrawList_PopClipRect(dl)
  -- the mouse in the graph: drag a node (frequency and gain), Alt+drag or wheel (Q), double-click
  -- an empty spot (a new band), right-click a node (its menu)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##eqgraph", gw, gh)
  local ghov = r.ImGui_IsItemHovered(ctx)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near
  for _, nd in ipairs(nodes) do
    local d = (nd.x - mx) ^ 2 + (nd.y - my) ^ 2
    if d < 100 and (not near or d < near.d) then near = { b = nd.b, d = d } end
  end
  local function norm(b, k) return F.get_norm(tr, i, M.eq_p(b, k)) end
  local function setn(b, k, v) F.set_norm(tr, i, M.eq_p(b, k), H.clamp(v, 0, 1)) end
  -- frequency and Q are written as slider positions (their log scale, M.eq_hzn / M.eq_qn)
  local function setf(b, hz) setn(b, 2, M.eq_hzn(hz)) end
  local function setq(b, q) setn(b, 4, M.eq_qn(q)) end
  if r.ImGui_IsItemActivated(ctx) and near then
    S.eqsel[guid], sel = near.b, near.b
    S.eqdrag = { g = guid, b = near.b, mx = mx, my = my, f = bands[near.b].f, gn = norm(near.b, 3), q = bands[near.b].q }
  end
  local d = S.eqdrag
  if d and d.g == guid then
    if r.ImGui_IsItemActive(ctx) then
      local fine = shf and 0.1 or 1
      if alt then
        setq(d.b, d.q * 180 ^ (-(my - d.my) / 200 * fine))
      else
        setf(d.b, d.f * 1000 ^ ((mx - d.mx) / gw * fine))
        if EQ_GAINED[bands[d.b].t] then setn(d.b, 3, d.gn - (my - d.my) / (gh / 2) * range / 60 * fine) end
      end
      S.drag = "EQ band"
      local eb = bands[d.b]
      r.ImGui_SetTooltip(ctx, ("%d  %s%s  Q %.2f"):format(d.b, U.fmt_hz(eb.fe),
        EQ_GAINED[eb.t] and ("  %+.1f dB"):format(eb.g) or "", eb.q))
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      r.Undo_OnStateChangeEx2(0, "Devices: EQ band", 2, -1)
      S.eqdrag, S.drag = nil, nil
    end
  end
  if ghov then
    local wh = r.ImGui_GetMouseWheel(ctx)
    if near and wh and wh ~= 0 then
      setq(near.b, bands[near.b].q * 180 ^ (wh * (shf and 0.005 or 0.03)))
      if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
    end
    if not near and r.ImGui_IsMouseDoubleClicked(ctx, 0) then   -- a new band here (the first one free)
      local free
      for b = 1, 8 do if not bands[b].on then free = b break end end
      if not free then H.say("all 8 bands are in use")
      else
        local hz = 20 * 1000 ^ ((mx - gx0) / gw) / 2 ^ (shift / 12)
        local gdb = H.clamp((gmid - my) / (gh / 2) * range, -30, 30)
        r.TrackFX_SetParam(tr, i, M.eq_p(free, 1), 0)
        setf(free, hz)
        setn(free, 3, (gdb + 30) / 60)
        r.TrackFX_SetParam(tr, i, M.eq_p(free, 0), 1)
        S.eqsel[guid], sel = free, free
        r.Undo_OnStateChangeEx2(0, "Devices: EQ add band", 2, -1)
      end
    end
    if near and r.ImGui_IsMouseClicked(ctx, 1) then
      S.eqsel[guid], sel = near.b, near.b
      S.eqmenu = near.b
      r.ImGui_OpenPopup(ctx, "##eqtype")
    end
    if near and not S.eqdrag then
      local e = bands[near.b]
      r.ImGui_SetTooltip(ctx, ("%d  %s  %s%s  Q %.2f"):format(near.b, EQ_NAMES[e.t], U.fmt_hz(e.fe),
        EQ_GAINED[e.t] and ("  %+.1f dB"):format(e.g) or "", e.q)
        .. "\nDrag: frequency" .. (EQ_GAINED[e.t] and " and gain" or "") .. ", Alt+drag or wheel: Q (Shift: fine)"
        .. "\nRight-click: type, slope, remove")
    end
  end
  -- the bottom bar: the selected band
  local by = gy1 + 4
  local e = bands[sel]
  local function P(k) return M.eq_p(sel, k) end
  r.ImGui_SetCursorScreenPos(ctx, x + 6, by)
  if r.ImGui_InvisibleButton(ctx, "##eqbandsel", 26, 16) then r.ImGui_OpenPopup(ctx, "##eqbands") end
  local bh = r.ImGui_IsItemHovered(ctx)
  if bh then r.ImGui_SetTooltip(ctx, "Choose a band") end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 8, by + 2, bh and C.text or C.value, tostring(sel))
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 20, by + 6, x + 27, by + 6, x + 23.5, by + 10, C.dim)
  r.ImGui_SetCursorScreenPos(ctx, x + 34, by)
  if r.ImGui_InvisibleButton(ctx, "##eqon", 16, 16) then
    r.TrackFX_SetParam(tr, i, P(0), e.on and 0 or 1)
    r.Undo_OnStateChangeEx2(0, "Devices: EQ band on / off", 2, -1)
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, e.on and "Switch this band off" or "Switch this band on") end
  U.power(dl, x + 42, by + 8, e.on and C.accent or C.dim)
  r.ImGui_SetCursorScreenPos(ctx, x + 56, by)
  if r.ImGui_InvisibleButton(ctx, "##eqtypebtn", 92, 16) then S.eqmenu = sel; r.ImGui_OpenPopup(ctx, "##eqtype") end
  local th = r.ImGui_IsItemHovered(ctx)
  if th then r.ImGui_SetTooltip(ctx, "The band's type") end
  U.eq_icon(dl, e.t, x + 64, by + 8, th and C.text or 0xC8C8C8FF)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 74, by + 2, th and C.text or 0xC8C8C8FF, EQ_NAMES[e.t])
  D.eqval(tr, i, guid, P(2), "##eqf", x + 150, by, 62, U.fmt_hz(e.fe), C.value, nil)
  if EQ_GAINED[e.t] then
    D.eqval(tr, i, guid, P(3), "##eqg", x + 214, by, 54, ("%+.1f dB"):format(e.g), C.text, 0.5)
  elseif e.t == 3 or e.t == 4 then
    D.eqval(tr, i, guid, P(5), "##eqs", x + 214, by, 54, (e.sl + 1) * 12 .. " dB", C.text, nil)
  end
  D.eqval(tr, i, guid, P(4), "##eqq", x + 270, by, 52, ("%.2f"):format(e.q), C.text, nil)
  -- the menus: choose a band; a band's type, slope, on, remove
  if r.ImGui_BeginPopup(ctx, "##eqbands") then
    for b = 1, 8 do
      local eb = bands[b]
      if r.ImGui_MenuItem(ctx, ("%d  %s  %s"):format(b, eb.on and EQ_NAMES[eb.t] or "(off)", eb.on and U.fmt_hz(eb.fe) or ""),
        nil, b == sel) then S.eqsel[guid] = b end
    end
    r.ImGui_EndPopup(ctx)
  end
  if r.ImGui_BeginPopup(ctx, "##eqtype") then
    local b = S.eqmenu or sel
    local eb = bands[b]
    U.text_col(C.dim, "Band " .. b)
    r.ImGui_Separator(ctx)
    for t = 0, 6 do
      if r.ImGui_MenuItem(ctx, EQ_NAMES[t], nil, eb.t == t) then
        r.TrackFX_SetParam(tr, i, M.eq_p(b, 1), t)
        if not eb.on then r.TrackFX_SetParam(tr, i, M.eq_p(b, 0), 1) end
        r.Undo_OnStateChangeEx2(0, "Devices: EQ band type", 2, -1)
      end
    end
    if eb.t == 3 or eb.t == 4 then
      r.ImGui_Separator(ctx)
      for s = 0, 3 do
        if r.ImGui_MenuItem(ctx, (s + 1) * 12 .. " dB/oct", nil, eb.sl == s) then
          r.TrackFX_SetParam(tr, i, M.eq_p(b, 5), s)
          r.Undo_OnStateChangeEx2(0, "Devices: EQ slope", 2, -1)
        end
      end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Band on", nil, eb.on) then
      r.TrackFX_SetParam(tr, i, M.eq_p(b, 0), eb.on and 0 or 1)
      r.Undo_OnStateChangeEx2(0, "Devices: EQ band on / off", 2, -1)
    end
    if r.ImGui_MenuItem(ctx, "Reset gain and Q") then
      F.set_norm(tr, i, M.eq_p(b, 3), 0.5)
      F.set_norm(tr, i, M.eq_p(b, 4), M.eq_qn(0.71))
      r.Undo_OnStateChangeEx2(0, "Devices: EQ reset band", 2, -1)
    end
    if eb.on and r.ImGui_MenuItem(ctx, "Remove band") then
      r.TrackFX_SetParam(tr, i, M.eq_p(b, 0), 0)
      r.Undo_OnStateChangeEx2(0, "Devices: EQ remove band", 2, -1)
    end
    r.ImGui_EndPopup(ctx)
  end
end

---------------------------------------------------------------- Bit Sampler (a view over RS5k)
-- ReaSamplOmatic5000 gets a Bitwig-style body instead of the parameter list: the sample's wave
-- with start, end and loop start to drag, the sample's name (click: another file; or drop one on
-- the wave), Loop and Note-off keys, and knobs for pitch, gain, pan, velocity and the envelope.
-- The view talks to a field table, not to RS5k's parameter numbers: each field finds its RS5k
-- parameter by name, so a later own sampler can take the same fields (phase 3, see the Grid note).
local SMPW = 760
local SMP_FIELDS = {
  { key = "volume", name = "volume", label = "Gain" },
  { key = "pan", name = "pan", label = "Pan" },
  { key = "pitch", label = "Pitch",                -- ("Pitch adjust" in REAPER 7, "Pitch offset" before)
    find = function(n) return n == "pitch adjust" or n == "pitch offset" end },
  { key = "velmin", name = "gain for minimum velocity", label = "Vel" },
  { key = "attack", name = "attack", label = "A" },
  { key = "decay", name = "decay", label = "D" },
  { key = "sustain", name = "sustain", label = "S" },
  { key = "release", name = "release", label = "R" },
  { key = "start", name = "sample start offset" },
  { key = "stop", name = "sample end offset" },
  { key = "loopstart", name = "loop start offset" },
  { key = "loop", name = "loop" },
  { key = "noteoff", name = "obey note-offs" },
  { key = "glide", name = "portamento" },
  { key = "pbrange", name = "pitchbend range" },
  { key = "voices", name = "max voices" },
  { key = "xfade", name = "crossfade loop length" },
  { key = "vlo", name = "minimum velocity" },
  { key = "vhi", name = "maximum velocity" },
  { key = "nrel", name = "release (note-off)" },
  { key = "nrelon", name = "use note-off release override" },
  -- (ROOT: the note range and the pitch at its start and end note; found by what the name holds)
  { key = "nstart", find = function(n) return n:find("note", 1, true) and n:find("start", 1, true) and not n:find("pitch", 1, true) end },
  { key = "nend", find = function(n) return n:find("note", 1, true) and n:find("end", 1, true) and not n:find("pitch", 1, true) and not n:find("off", 1, true) end },
  { key = "pstart", find = function(n) return n:find("pitch", 1, true) and n:find("start", 1, true) and not n:find("offset", 1, true) end },
  { key = "pend", find = function(n) return n:find("pitch", 1, true) and n:find("end", 1, true) and not n:find("offset", 1, true) end },
}
S.rsc, S.smap, S.smp, S.smplist = {}, {}, {}, {}

-- is FX i ReaSamplOmatic5000 (cached per GUID)
function F.is_rs5k(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return false end
  local c = S.rsc[g]
  if c == nil then
    local ok, on = r.TrackFX_GetNamedConfigParm(tr, i, "original_name")
    if not ok or on == "" then on = select(2, r.TrackFX_GetFXName(tr, i, "")) end
    c = on:lower():find("reasamplomatic", 1, true) ~= nil
    S.rsc[g] = c
  end
  return c
end
-- the fields of RS5k i: key -> parameter index (by name: exact first, else the name's start)
function M.smp_map(tr, i, g)
  local m = S.smap[g]
  if m then return m end
  m = {}
  local list = F.params(tr, i, g).list
  for _, fd in ipairs(SMP_FIELDS) do
    for _, e in ipairs(list) do
      if (fd.find and fd.find(e[3])) or e[3] == fd.name then m[fd.key] = e[1] break end
    end
    if not m[fd.key] and fd.name then
      for _, e in ipairs(list) do
        if e[3]:sub(1, #fd.name) == fd.name then m[fd.key] = e[1] break end
      end
    end
  end
  S.smap[g] = m
  return m
end
-- a sample file's wave, a max and a min per column (REAPER's peaks, built on first use, a few
-- steps a frame); nil while it is being read
-- a file's cache entry away (its source closed, so the file is free again); a listen to it stops
S.smpwait = {}
function M.smp_drop(file)
  local c = S.smp[file]
  if not c then return end
  if S.listen and S.listen.src == c.src then M.smp_listen_stop() end
  if c.src then r.PCM_Source_Destroy(c.src) end
  S.smp[file] = nil
end
-- (a read that failed, as with a file just rendered: dropped, and tried again a moment later,
-- so it never sticks until the panel restarts)
function M.smp_retry(file)
  M.smp_drop(file)
  S.smpwait[file] = r.time_precise() + 0.3
end
function M.smp_peaks(file, cols)
  local c = S.smp[file]
  if not c then
    local wt = S.smpwait[file]
    if wt and r.time_precise() < wt then return nil end
    S.smpwait[file] = nil
    local src = r.PCM_Source_CreateFromFile(file)
    if not src then return nil end
    c = { src = src, len = r.GetMediaSourceLength(src) or 0, building = r.PCM_Source_BuildPeaks(src, 0) ~= 0,
      nch = math.max(1, math.min(2, r.GetMediaSourceNumChannels(src) or 1)), t0 = r.time_precise() }
    S.smp[file] = c
  end
  if c.building then
    for _ = 1, 20 do
      if r.PCM_Source_BuildPeaks(c.src, 1) == 0 then r.PCM_Source_BuildPeaks(c.src, 2); c.building = false; break end
    end
    if c.building then
      if r.time_precise() - c.t0 > 15 then M.smp_retry(file) end
      return nil
    end
  end
  if c.len <= 0 then M.smp_retry(file) return nil end
  if c.cols ~= cols then
    local rate = math.min(8000, cols / c.len)
    local n = math.max(1, math.floor(c.len * rate))
    local buf = r.new_array(n * c.nch * 2)
    local rv = math.floor(r.PCM_Source_GetPeaks(c.src, rate, 0, c.nch, n, 0, buf))
    local got = rv & 0xFFFFF
    if got < 1 then M.smp_retry(file) return nil end
    local t = buf.table()
    c.mx, c.mn, c.n = {}, {}, got        -- (per channel: c.mx[ch][k])
    for ch = 1, c.nch do
      local mx, mn = {}, {}
      for k = 0, got - 1 do
        mx[k + 1] = t[k * c.nch + ch] or 0
        mn[k + 1] = t[n * c.nch + k * c.nch + ch] or 0
      end
      c.mx[ch], c.mn[ch] = mx, mn
    end
    c.cols = cols
  end
  return c
end
-- a new sample for RS5k i (its file, at its own pitch as a pad's), and the name of a layer it is in
-- Transpose, keep the speed: REAPER renders the original sample with its own pitch shifter
-- (the project's, élastique by default) on a track of its own for a moment (glue), and the
-- sampler gets that copy. The original and the semitones are kept on the track
-- (P_EXT TKBIT_SMPORIG_ / TKBIT_SMPST_ + the RS5k's GUID), so 0 brings the original back and the
-- next render starts from the original again, never from a copy.
function M.smp_xkey(g, what) return "P_EXT:TKBIT_SMP" .. what .. "_" .. (g:gsub("[{}]", "")) end
function M.smp_xpose_of(tr, g)
  local _, st = r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "ST"), "", false)
  return tonumber(st) or 0
end
function M.smp_copy_file(from, to)
  local a = io.open(from, "rb")
  if not a then return false end
  local b = io.open(to, "wb")
  if not b then a:close() return false end
  while true do
    local blk = a:read(1048576)
    if not blk then break end
    b:write(blk)
  end
  a:close(); b:close()
  return true
end
-- what was done to the original: { st = semitones, rev, norm, mono } (P_EXT ST and OPS)
function M.smp_ops_of(tr, g)
  local _, ops = r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "OPS"), "", false)
  return { st = M.smp_xpose_of(tr, g), rev = ops:find("rev", 1, true) ~= nil,
    norm = ops:find("norm", 1, true) ~= nil, mono = ops:find("mono", 1, true) ~= nil }
end
function M.smp_transpose(tr, g, st)
  local o = M.smp_ops_of(tr, g)
  o.st = st
  M.smp_render(tr, g, o)
end
-- one render of the ORIGINAL with all of o (never a copy of a copy); nothing on: the original back
function M.smp_render(tr, g, o)
  local i = F.find(tr, g)
  if not i then return end
  local _, cur = r.TrackFX_GetNamedConfigParm(tr, i, "FILE0")
  local _, orig = r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "ORIG"), "", false)
  if orig == "" then orig = cur or "" end
  if orig == "" then H.say("no sample loaded") return end
  local st = o.st or 0
  local function keep(ops)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "ORIG"), ops and orig or "", true)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "ST"), ops and st ~= 0 and tostring(st) or "", true)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g, "OPS"), ops or "", true)
  end
  if st == 0 and not o.rev and not o.norm and not o.mono then
    r.Undo_BeginBlock2(0)
    M.smp_file(tr, i, orig, true)
    keep(nil)
    r.Undo_EndBlock2(0, "Devices: sampler back to the original", -1)
    return
  end
  if not r.file_exists(orig) then H.say("the original sample is gone: " .. orig) return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  -- (the selection stays as it was)
  local selit = {}
  for k = 0, r.CountSelectedMediaItems(0) - 1 do selit[#selit + 1] = r.GetSelectedMediaItem(0, k) end
  local n = r.CountTracks(0)
  r.InsertTrackAtIndex(n, false)
  local tt = r.GetTrack(0, n)
  local src = r.PCM_Source_CreateFromFile(orig)
  local out
  if tt and src then
    local len = r.GetMediaSourceLength(src)
    local it = r.AddMediaItemToTrack(tt)
    r.SetMediaItemInfo_Value(it, "D_POSITION", 0)
    r.SetMediaItemInfo_Value(it, "D_LENGTH", len)
    r.SetMediaItemInfo_Value(it, "D_FADEINLEN", 0)
    r.SetMediaItemInfo_Value(it, "D_FADEOUTLEN", 0)
    local tk = r.AddTakeToMediaItem(it)
    r.SetMediaItemTake_Source(tk, src)
    r.SetMediaItemTakeInfo_Value(tk, "D_PITCH", st)
    if o.mono then r.SetMediaItemTakeInfo_Value(tk, "I_CHANMODE", 2) end   -- (mono: L + R)
    r.SelectAllMediaItems(0, false)
    r.SetMediaItemSelected(it, true)
    if o.rev then r.Main_OnCommand(41051, 0) end    -- Item properties: Toggle take reverse
    if o.norm then r.Main_OnCommand(40108, 0) end   -- Item properties: Normalize items
    r.Main_OnCommand(40362, 0)                 -- Item: Glue items, ignoring time selection
    local gi = r.GetTrackMediaItem(tt, 0)
    local gt = gi and r.GetActiveTake(gi)
    local gs = gt and r.GetMediaItemTake_Source(gt)
    out = gs and r.GetMediaSourceFileName(gs, "")
  end
  if tt then r.DeleteTrack(tt) end
  r.SelectAllMediaItems(0, false)
  for _, it in ipairs(selit) do if r.ValidatePtr(it, "MediaItem*") then r.SetMediaItemSelected(it, true) end end
  r.PreventUIRefresh(-1)
  if not out or out == "" or not r.file_exists(out) then
    r.Undo_EndBlock2(0, "Devices: sampler render", -1)
    H.say("the render did not work")
    return
  end
  -- a name that says what it is: Piano_C3 (rev, +3 st, norm).wav, next to the render
  local parts, ops = {}, {}
  if o.rev then parts[#parts + 1] = "rev"; ops[#ops + 1] = "rev" end
  if st ~= 0 then parts[#parts + 1] = ("%+d st"):format(st) end
  if o.norm then parts[#parts + 1] = "norm"; ops[#ops + 1] = "norm" end
  if o.mono then parts[#parts + 1] = "mono"; ops[#ops + 1] = "mono" end
  local dir = out:match("^(.*)[/\\]") or ""
  local base = (orig:match("([^/\\]+)$") or orig):gsub("%.[%w]+$", "")
  local nice = dir .. "/" .. base .. " (" .. table.concat(parts, ", ") .. ")" .. (out:match("%.[%w]+$") or ".wav")
  if nice ~= out then
    M.smp_drop(nice); M.smp_drop(out)
    os.remove(nice)
    if M.smp_copy_file(out, nice) then os.remove(out) else nice = out end
  end
  i = F.find(tr, g)
  if i then M.smp_file(tr, i, nice, true) end
  keep(#ops > 0 and table.concat(ops, " ") or "st")
  r.Undo_EndBlock2(0, "Devices: sampler " .. table.concat(parts, ", "), -1)
end
-- a note in a sample's name (Piano_C3.wav, Bass A#1, Pad-Eb2): its number (C4 = 60), the last one
function M.smp_name_root(file)
  local nm = (file:match("([^/\\]+)$") or file):gsub("%.[%w]+$", "")
  local found
  for l, acc, oct in ("_" .. nm .. "_"):gmatch("[^%a]([A-G])([#b]?)(%-?%d)[^%d%a]") do
    local n = ({ C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 })[l] + (acc == "#" and 1 or acc == "b" and -1 or 0)
    n = (tonumber(oct) + 1) * 12 + n
    if n >= 0 and n <= 127 then found = n end
  end
  return found
end
function M.smp_file(tr, i, file, keep_root)
  M.smp_drop(file)
  r.TrackFX_SetNamedConfigParm(tr, i, "FILE0", file)
  r.TrackFX_SetNamedConfigParm(tr, i, "DONE", "")
  local g0 = r.TrackFX_GetFXGUID(tr, i)
  if not keep_root and g0 then   -- (another sample: no longer a transposed copy)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g0, "ORIG"), "", true)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g0, "ST"), "", true)
    r.GetSetMediaTrackInfo_String(tr, M.smp_xkey(g0, "OPS"), "", true)
  end
  local rt = not keep_root and M.smp_name_root(file)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if rt and g then
    M.smp_set_root(tr, i, M.smp_map(tr, i, g), g, rt)
    H.say("root " .. H.note(rt) .. " (from the name)")
  end
  r.Undo_OnStateChangeEx2(0, "Devices: sample", 2, -1)
end

-- the Sampler's filter: a TK Bit Filter right after its RS5k (made when the filter is first
-- switched on; drawn in the sampler, not as a device of its own)
function M.smp_next(tr, g)
  local a, par, j = F.find(tr, g)
  if not a then return nil end
  local b
  if not par then b = j + 1 < r.TrackFX_GetCount(tr) and j + 1 or nil
  else b = F.citem(tr, par, j + 1) end
  return b
end
function M.smp_filter(tr, g)
  local b = M.smp_next(tr, g)
  return (b and F.mod_kind(tr, b) == "smpfilter") and b or nil
end
-- is FX a the filter of the RS5k before it (prev: that one's address, or nil)
function M.smp_tail(tr, prev, a)
  return prev and a and F.mod_kind(tr, a) == "smpfilter" and F.is_rs5k(tr, prev) or false
end
function M.smp_filter_add(tr, g)
  if M.smp_filter(tr, g) then return end
  local j = M.add_fx(tr, "smpfilter")
  if not j then return end
  local fg = r.TrackFX_GetFXGUID(tr, j)
  local t = M.after(tr, g)
  if t and not (t.kind == "top" and t.pos >= r.TrackFX_GetCount(tr) - 1) then M.move_fx(tr, fg, t) end
  local f = F.find(tr, fg)
  if f then r.TrackFX_SetParam(tr, f, 0, 1) end
end

-- ROOT (Bitwig's): the sample played chromatically around a root note, with RS5k's own note
-- range and pitch for its start and end note: the range around the root, the pitch at its ends
-- the distance in semitones. Off (a drum pad's way): every key plays the sample at its own pitch.
function M.smp_val(tr, i, p)
  local _, t = r.TrackFX_GetFormattedParamValue(tr, i, p, "")
  return tonumber((t or ""):match("[-+]?%d+%.?%d*"))
end
-- the root note of RS5k i, or nil when it does not follow the keys
function M.smp_root(tr, i, m)
  if not (m.nstart and m.pstart and m.pend) then return nil end
  local md = M.smp_mode(tr, i)
  if md and md ~= 0 then return nil end          -- (Sample / Note mode: the keys do not follow the root)
  local a, b = M.smp_val(tr, i, m.pstart), M.smp_val(tr, i, m.pend)
  if not a or not b or math.abs(a - b) < 0.5 then return nil end
  local ns = math.floor(r.TrackFX_GetParamNormalized(tr, i, m.nstart) * 127 + 0.5)
  return H.clamp(math.floor(ns - a + 0.5), 0, 127)
end
-- the semitones RS5k's pitch for start / end note reaches (asked once per plug-in)
S.smprange = {}
function M.smp_prange(tr, i, m, g)
  local c = S.smprange[g]
  if c then return c[1], c[2] end
  local keep = r.TrackFX_GetParamNormalized(tr, i, m.pstart)
  r.TrackFX_SetParamNormalized(tr, i, m.pstart, 0)
  local lo = M.smp_val(tr, i, m.pstart) or -48
  r.TrackFX_SetParamNormalized(tr, i, m.pstart, 1)
  local hi = M.smp_val(tr, i, m.pstart) or 48
  r.TrackFX_SetParamNormalized(tr, i, m.pstart, keep)
  lo, hi = math.ceil(math.min(lo, hi)), math.floor(math.max(lo, hi))
  S.smprange[g] = { lo, hi }
  return lo, hi
end
-- RS5k's play mode is no parameter but the named config MODE (measured in REAPER 7.86):
-- 0 = Freely configurable shifted (uses the note range and the pitch for start / end note),
-- 1 = Sample (ignores MIDI note), 2 = Note (Semitone shifted). ROOT needs 0.
function M.smp_mode(tr, i)
  local ok, v = r.TrackFX_GetNamedConfigParm(tr, i, "MODE")
  return ok and tonumber(v) or nil
end
function M.smp_free_mode(tr, i)
  if M.smp_mode(tr, i) ~= 0 then r.TrackFX_SetNamedConfigParm(tr, i, "MODE", "0") end
end
-- root: a note (follow the keys around it) or nil (every key at the sample's own pitch)
function M.smp_set_root(tr, i, m, g, root)
  if not (m.nstart and m.nend and m.pstart and m.pend) then H.say("this RS5k has no note range"); return end
  if root then
    M.smp_free_mode(tr, i)
    local lo, hi = M.smp_prange(tr, i, m, g)
    local ns, ne = math.max(0, root + lo), math.min(127, root + hi)
    r.TrackFX_SetParamNormalized(tr, i, m.nstart, ns / 127)
    r.TrackFX_SetParamNormalized(tr, i, m.nend, ne / 127)
    F.norm_for(tr, i, m.pstart, ns - root)
    F.norm_for(tr, i, m.pend, ne - root)
    S.smproot[g] = root
  else
    r.TrackFX_SetParamNormalized(tr, i, m.nstart, 0)
    r.TrackFX_SetParamNormalized(tr, i, m.nend, 1)
    F.norm_for(tr, i, m.pstart, 0)
    F.norm_for(tr, i, m.pend, 0)
  end
end
S.smproot = {}

local FILTER_NAMES = { [0] = "Low pass", "High pass", "Band pass" }
local SMP_BLUE = 0x5FA8E8FF
-- a time in the sample as Bitwig writes it: 0:01.234
local function smp_time(t)
  t = math.max(0, t or 0)
  return ("%d:%06.3f"):format(math.floor(t / 60), t % 60)
end
-- listening to the sample (SWS's preview: the file itself, from a point, while the mouse is held)
function M.smp_listen(g, c, t)
  M.smp_listen_stop()
  if not r.CF_CreatePreview then H.say("listening needs the SWS extension"); return end
  if not (c and c.src and c.len and c.len > 0) then return end
  local pv = r.CF_CreatePreview(c.src)
  if not pv then return end
  r.CF_Preview_SetValue(pv, "D_POSITION", t * c.len)
  r.CF_Preview_Play(pv)
  S.listen = { pv = pv, g = g, len = c.len, src = c.src }
end
function M.smp_listen_stop()
  if S.listen then r.CF_Preview_Stop(S.listen.pv); S.listen = nil end
end
-- Slice to Drum Machine (Bitwig's): where the slices start, then a Drum Machine with a pad per
-- slice (each an RS5k with the same file, its own start and end), from C2 up.
-- The onsets in a file (seconds): its peaks at 200/s, the rise against the last 20 ms (the same
-- way as TK Bit Clip Edit finds transients), each put where its attack starts (8000/s around it).
S.onsets = {}
function M.smp_onsets(file, c, sens)
  local key = file .. "|" .. sens
  if S.onsets[key] then return S.onsets[key] end
  local R = 200
  local n = math.floor(c.len * R)
  if n < 8 then return {} end
  local buf = r.new_array(n * c.nch * 2)
  local got = math.floor(r.PCM_Source_GetPeaks(c.src, R, 0, c.nch, n, 0, buf)) & 0xFFFFF
  if got < 8 then return {} end
  local t = buf.table()
  local env, gmax = {}, 0
  for k = 1, got do
    local v = 0
    for ch = 1, c.nch do
      v = math.max(v, math.abs(t[(k - 1) * c.nch + ch] or 0), math.abs(t[n * c.nch + (k - 1) * c.nch + ch] or 0))
    end
    env[k] = v
    if v > gmax then gmax = v end
  end
  if gmax <= 0 then return {} end
  local rise = {}
  for k = 1, got do
    local m = 0
    for j = math.max(1, k - 4), k - 1 do m = m + env[j] end
    m = k > 1 and m / math.min(4, k - 1) or 0
    rise[k] = math.max(0, env[k] - m)
  end
  local thr = (0.32 - 0.28 * sens) * gmax
  local list, last = {}, -1
  local FR, W0, W1 = 8000, 0.015, 0.005
  local wn = math.floor((W0 + W1) * FR)
  local wb = r.new_array(wn * c.nch * 2)
  for k = 2, got do
    local d = rise[k]
    if d > thr and env[k] > gmax * 0.05 and (k - last) / R >= 0.06 then
      local peak = true
      for j = math.max(1, k - 3), math.min(got, k + 3) do if rise[j] > d then peak = false end end
      if peak then
        local tt = (k - 1) / R
        local a = tt - W0
        if a > 0 then                           -- (the attack's start, finer)
          local g2 = math.floor(r.PCM_Source_GetPeaks(c.src, FR, a, c.nch, wn, 0, wb)) & 0xFFFFF
          if g2 > 0 then
            local w = wb.table()
            local amp, base, top = {}, 0, 0
            for q = 1, g2 do
              local v = 0
              for ch = 1, c.nch do
                v = math.max(v, math.abs(w[(q - 1) * c.nch + ch] or 0), math.abs(w[wn * c.nch + (q - 1) * c.nch + ch] or 0))
              end
              amp[q] = v
              if q <= 24 and v > base then base = v end
              if v > top then top = v end
            end
            if top > base * 1.5 then
              local lim = base + (top - base) * 0.3
              for q = 1, g2 do if amp[q] >= lim then tt = a + (q - 1) / FR break end end
            end
          end
        end
        list[#list + 1] = tt
        last = k
      end
    end
  end
  S.onsets[key] = list
  return list
end
-- the slices' starts (fractions of the file) between start and end: by "trans" (sens), "grid"
-- (div: 4 = quarter notes, at the project's tempo) or "equal" (n parts); at most 64
function M.smp_slices(file, c, st, en, o)
  local out = { st }
  if o.how == "equal" then
    for k = 1, o.n - 1 do out[#out + 1] = st + (en - st) * k / o.n end
  elseif o.how == "grid" then
    local step = 60 / math.max(1, r.Master_GetTempo()) * 4 / o.div / c.len
    local f = st + step
    while f < en - 0.0005 and #out < 64 do out[#out + 1] = f; f = f + step end
  else
    local gap = 0.06 / c.len
    for _, tt in ipairs(M.smp_onsets(file, c, o.sens)) do
      local f = tt / c.len
      if f > out[#out] + gap and f < en - gap and #out < 64 then out[#out + 1] = f end
    end
  end
  while #out > 64 do out[#out] = nil end
  return out
end
-- the Drum Machine: right after the sampler, a pad per slice from C2 up (each named Slice n);
-- replace: the sampler (and its filter) away afterwards. One undo step.
function M.slice_to_drum(tr, g, file, starts, en, replace)
  if #starts < 1 then return end
  local t = M.after(tr, g)
  if not t then return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  S.guid = nil
  M.add_at(tr, t, function(p) M.add_drum(tr, p) end)
  local cg = S.guid
  local made = 0
  if cg then
    for k, f0 in ipairs(starts) do
      local note = 36 + k - 1
      if note > 127 then break end
      local f1 = starts[k + 1] or en
      if M.pad_load(tr, cg, note, file) then
        local c = F.at(tr, cg)
        local p = c and M.pads(tr, M.layers(tr, c))[note]
        local la = p and F.citem(tr, c, p.k)
        local rs = la and M.rs5k_in(tr, la)
        if rs then
          local rg = r.TrackFX_GetFXGUID(tr, rs)
          local mm = M.smp_map(tr, rs, rg)
          if mm.start then r.TrackFX_SetParamNormalized(tr, rs, mm.start, f0) end
          if mm.stop then r.TrackFX_SetParamNormalized(tr, rs, mm.stop, f1) end
          r.TrackFX_SetNamedConfigParm(tr, la, "renamed_name", "Slice " .. k)
          made = made + 1
        end
      end
    end
    S.dsel[cg] = 36
    M.ct_sync(tr, cg)
  end
  if replace and made > 0 then
    local fa = M.smp_filter(tr, g)
    local fg = fa and r.TrackFX_GetFXGUID(tr, fa)
    if fg then M.delete_fx(tr, fg) end
    M.delete_fx(tr, g)
  end
  if cg then S.guid = cg end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, ("Devices: slice to Drum Machine (%d pads)"):format(made), -1)
  F.scan(tr, true)
  H.say(("%d slices on pads %s - %s"):format(made, H.note(36), H.note(36 + made - 1)))
end
S.slice = {}
S.smpz, S.smpvz = {}, {}
function D.smp_body(tr, i, guid, x, y, w, h, dl)
  local m = M.smp_map(tr, i, guid)
  local _, file = r.TrackFX_GetNamedConfigParm(tr, i, "FILE0")
  file = file or ""
  -- a key as Bitwig's: lit (orange) or dark, its text centred
  local function key(id, txt, on, kx, ky, kw, tip, dim)
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    local hit = r.ImGui_InvisibleButton(ctx, id, kw, 15)
    local hv = r.ImGui_IsItemHovered(ctx)
    if hv and tip then r.ImGui_SetTooltip(ctx, tip) end
    r.ImGui_DrawList_AddRectFilled(dl, kx, ky, kx + kw, ky + 15, on and C.accent or (hv and 0x3E3E3EFF or 0x2C2C2CFF), 2)
    local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 11
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, kx + (kw - tw) / 2, ky + 2,
      on and 0x141414FF or (dim and 0x707070FF or 0xD0D0D0FF), txt)
    return hit
  end
  local function knob(key0, label, cx, cy, reset, rad, off)
    local p = m[key0]
    if not p then return end
    D.pknob(tr, i, p, "##smp" .. key0, dl, cx, cy, rad or 10, label, function()
      return (label ~= "" and label or "Note-off release") .. " " .. select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, ""))
    end, reset or r.TrackFX_GetParamNormalized(tr, i, p), off)
  end
  local function title(tx, ty, txt) r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, tx, ty, C.dim, txt) end
  -- a number box: drag up / down a step per 6 px, double-click its default (lab: dim, in front)
  local function vbox(id, p, bx, by, bw, lab, lo, hi, def, tip)
    if not p then return end
    local v = math.floor((M.smp_val(tr, i, p) or 0) + 0.5)
    r.ImGui_SetCursorScreenPos(ctx, bx, by)
    r.ImGui_InvisibleButton(ctx, id, bw, 15)
    local hv, av = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if r.ImGui_IsItemActivated(ctx) then S.vacc = 0 end
    if av then
      local _, dy = r.ImGui_GetMouseDelta(ctx)
      S.vacc = (S.vacc or 0) - dy / 6
      local st = S.vacc >= 1 and math.floor(S.vacc) or (S.vacc <= -1 and -math.floor(-S.vacc) or 0)
      if st ~= 0 then
        S.vacc = S.vacc - st
        local nv = H.clamp(v + st, lo, hi)
        if nv ~= v then F.norm_for(tr, i, p, nv); v = nv; S.drag = "sampler " .. tip:match("^[^\n]+"):lower() end
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
      S.drag = nil
    end
    if hv and r.ImGui_IsMouseDoubleClicked(ctx, 0) then F.norm_for(tr, i, p, def) end
    if hv or av then r.ImGui_SetTooltip(ctx, tip .. "\nDrag up / down, double-click: " .. def) end
    r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + 15, (hv or av) and 0x2C2C2CFF or 0x1C1C1CFF, 2)
    local tx = bx + 4
    if lab then
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, tx, by + 3, C.dim, lab)
      tx = tx + r.ImGui_CalcTextSize(ctx, lab) * 9 / 11 + 4
    end
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, tx, by + 1, C.value, tostring(v))
  end
  local root = M.smp_root(tr, i, m)

  -- the left column: Single / Sliced, how it plays (Repitch), the voices
  local lx0, lx1 = x + 2, x + 62
  D.pane(dl, lx0, y + 3, lx1, y + h - 3)
  title(lx0 + 6, y + 6, "MODE")
  key("##smpsingle", "SINGLE", true, lx0 + 5, y + 18, 50, "Single: one sample over the keys")
  local sli = S.slice[guid] or { how = "trans", sens = 0.5, div = 16, n = 8, replace = true }
  S.slice[guid] = sli
  if key("##smpsliced", "SLICED", false, lx0 + 5, y + 36, 50,
    "Slice to Drum Machine: cut the sample at its transients, on a beat grid or in equal parts;\na pad per slice") then
    r.ImGui_OpenPopup(ctx, "##smpslice")
  end
  if r.ImGui_BeginPopup(ctx, "##smpslice") then
    r.ImGui_Text(ctx, "Slice to Drum Machine")
    r.ImGui_TextDisabled(ctx, "the part between the start and end flags; a pad per slice")
    r.ImGui_Separator(ctx)
    if r.ImGui_RadioButton(ctx, "Transients", sli.how == "trans") then sli.how = "trans" end
    r.ImGui_SameLine(ctx)
    if r.ImGui_RadioButton(ctx, "Beat grid", sli.how == "grid") then sli.how = "grid" end
    r.ImGui_SameLine(ctx)
    if r.ImGui_RadioButton(ctx, "Equal parts", sli.how == "equal") then sli.how = "equal" end
    if sli.how == "trans" then
      r.ImGui_SetNextItemWidth(ctx, 220)
      local ch, v = r.ImGui_SliderDouble(ctx, "sensitivity##slsens", sli.sens, 0, 1, "%.2f")
      if ch then sli.sens = math.floor(v * 20 + 0.5) / 20 end
    elseif sli.how == "grid" then
      for _, d in ipairs({ 4, 8, 16, 32 }) do
        if r.ImGui_RadioButton(ctx, "1/" .. d, sli.div == d) then sli.div = d end
        r.ImGui_SameLine(ctx)
      end
      r.ImGui_TextDisabled(ctx, ("at %.1f BPM"):format(r.Master_GetTempo()))
    else
      for _, n in ipairs({ 2, 4, 8, 16, 32 }) do
        if r.ImGui_RadioButton(ctx, tostring(n) .. "##sln", sli.n == n) then sli.n = n end
        r.ImGui_SameLine(ctx)
      end
      r.ImGui_NewLine(ctx)
    end
    local cs = file ~= "" and S.smp[file] or nil
    local stv = m.start and r.TrackFX_GetParamNormalized(tr, i, m.start) or 0
    local env0 = m.stop and r.TrackFX_GetParamNormalized(tr, i, m.stop) or 1
    local list = cs and cs.len and cs.len > 0 and not cs.building and M.smp_slices(file, cs, stv, env0, sli) or {}
    S.slpv = { g = guid, list = list, f = r.ImGui_GetFrameCount(ctx) }
    r.ImGui_TextDisabled(ctx, #list > 0 and ("%d slices: pads %s - %s"):format(#list, H.note(36), H.note(math.min(127, 36 + #list - 1)))
      or "no sample read yet")
    local rch, rv = r.ImGui_Checkbox(ctx, "Replace the Sampler (one undo brings it back)", sli.replace)
    if rch then sli.replace = rv end
    if #list > 0 and r.ImGui_Button(ctx, "Make Drum Machine") then
      local st2, en2, rep2 = list, env0, sli.replace
      r.ImGui_CloseCurrentPopup(ctx)
      H.later(function() M.slice_to_drum(tr, guid, file, st2, en2, rep2) end)
    end
    r.ImGui_EndPopup(ctx)
  end
  title(lx0 + 6, y + 60, "PLAY")
  key("##smprepitch", "REPITCH", true, lx0 + 5, y + 72, 50,
    "Repitch: higher notes play the sample faster (RS5k's way)\nStretch comes later, with an own engine")
  title(lx0 + 6, y + 96, "VOICES")
  vbox("##smpvoices", m.voices, lx0 + 5, y + 108, 50, nil, 1, 64, 8, "Voices: how many notes sound at once\n1 = mono")

  -- the right column: Out (pan, velocity, velocity range, the big output knob)
  local rx0, rx1 = x + w - 90, x + w - 2
  D.pane(dl, rx0, y + 3, rx1, y + h - 3)
  title(rx0 + 6, y + 6, "OUT")
  knob("pan", "Pan", rx0 + 22, y + 38, 0.5, 9)
  knob("velmin", "Vel", rx0 + 66, y + 38, nil, 9)
  title(rx0 + 6, y + 66, "VEL RANGE")
  vbox("##smpvlo", m.vlo, rx0 + 5, y + 78, 39, nil, 1, 127, 1, "Lowest velocity that plays")
  vbox("##smpvhi", m.vhi, rx0 + 46, y + 78, 39, nil, 1, 127, 127, "Highest velocity that plays")
  knob("volume", "Out", (rx0 + rx1) / 2, math.max(y + 124, y + h - 42), nil, 17)

  -- the middle: header, wave, play / loop times, sections
  local mx0, mx1 = x + 66, x + w - 94
  local mw = mx1 - mx0
  -- the header: folder + the sample's name in blue (click: another file), ROOT, the list key
  local name = file ~= "" and (file:match("([^/\\]+)$") or file) or "Drop a sample here, or click"
  local rbx = mx1 - 110
  local xops = M.smp_ops_of(tr, guid)
  local xst = xops.st
  local xbx = rbx - 58
  local obx = xbx - 126                          -- (REV NORM MONO)
  r.ImGui_SetCursorScreenPos(ctx, mx0, y + 4)
  if r.ImGui_InvisibleButton(ctx, "##smpname", math.max(1, obx - mx0 - 6), 17) then
    H.later(function()
      local ok, f = r.GetUserFileNameForRead(file, "Sample", "wav")
      if ok and f and f ~= "" then M.smp_file(tr, i, f) end
    end)
  end
  local nh = r.ImGui_IsItemHovered(ctx)
  if nh then r.ImGui_SetTooltip(ctx, (file ~= "" and file or "No sample") .. "\nClick: another sample (or drop one on the wave)") end
  U.folder(dl, mx0 + 8, y + 12, nh and C.text or SMP_BLUE)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, mx0 + 19, y + 6, nh and C.text or SMP_BLUE, H.fit(name, obx - mx0 - 28))
  -- REV / NORM / MONO: each click renders the original again with all that is on
  local function opkey(id, txt, k, kx, tip)
    if key(id, txt, xops[k], kx, y + 5, 38, tip .. (xops[k] and "\nClick: off again" or "\nClick: render it (from the original)")) then
      if file == "" then H.say("no sample loaded") return end
      local o2 = { st = xops.st, rev = xops.rev, norm = xops.norm, mono = xops.mono }
      o2[k] = not o2[k]
      H.later(function() M.smp_render(tr, guid, o2) end)
    end
  end
  opkey("##smprev", "REV", "rev", obx, "Reverse: the sample backwards (a rendered copy)")
  opkey("##smpnorm", "NORM", "norm", obx + 41, "Normalize: the sample as loud as it goes (0 dB peak, a rendered copy)")
  opkey("##smpmono", "MONO", "mono", obx + 82, "Mono: left and right mixed into one (a rendered copy)")
  -- TRANSPOSE (keep the speed): a menu with the semitones and Render
  if key("##smpxp", xst ~= 0 and ("%+d ST"):format(xst) or "TRANSP", xst ~= 0, xbx, y + 5, 52,
    xst ~= 0 and ("Transposed " .. ("%+d"):format(xst) .. " semitones, the speed kept (a rendered copy)\nClick: another amount, or the original")
    or "Transpose the sample, keeping its speed (REAPER renders a copy with its pitch shifter)") then
    S.xpst = xst ~= 0 and xst or 3
    r.ImGui_OpenPopup(ctx, "##smpxpose")
  end
  if r.ImGui_BeginPopup(ctx, "##smpxpose") then
    r.ImGui_Text(ctx, "Transpose, keep the speed")
    r.ImGui_TextDisabled(ctx, "REAPER renders a copy with its pitch shifter")
    r.ImGui_SetNextItemWidth(ctx, 200)
    local ch, v = r.ImGui_SliderInt(ctx, "semitones##xpst", S.xpst or 3, -24, 24, "%+d st")
    if ch then S.xpst = v end
    if r.ImGui_Button(ctx, "Render") then
      local stv = S.xpst or 3
      r.ImGui_CloseCurrentPopup(ctx)
      H.later(function() M.smp_transpose(tr, guid, stv) end)
    end
    if xst ~= 0 then
      r.ImGui_SameLine(ctx)
      if r.ImGui_Button(ctx, "No transpose") then
        r.ImGui_CloseCurrentPopup(ctx)
        H.later(function() M.smp_transpose(tr, guid, 0) end)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  -- ROOT: click = follow the keys or not; drag up / down = the root note
  r.ImGui_SetCursorScreenPos(ctx, rbx, y + 4)
  r.ImGui_InvisibleButton(ctx, "##smproot", 84, 17)
  local rh, ra = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if r.ImGui_IsItemActivated(ctx) then S.rootacc, S.rootmoved = 0, false end
  if ra and root then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    S.rootacc = (S.rootacc or 0) - dy / 6
    local step = S.rootacc >= 1 and math.floor(S.rootacc) or (S.rootacc <= -1 and -math.floor(-S.rootacc) or 0)
    if step ~= 0 then
      S.rootacc, S.rootmoved = S.rootacc - step, true
      root = H.clamp(root + step, 0, 127)
      M.smp_set_root(tr, i, m, guid, root)
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.rootmoved then
      r.Undo_OnStateChangeEx2(0, "Devices: sampler root", 2, -1)
    else
      M.smp_set_root(tr, i, m, guid, not root and (S.smproot[guid] or 48) or nil)
      r.Undo_OnStateChangeEx2(0, root and "Devices: sampler at its own pitch" or "Devices: sampler follows the keys", 2, -1)
      root = M.smp_root(tr, i, m)
    end
    S.rootacc, S.rootmoved = nil, nil
  end
  if rh or ra then
    r.ImGui_SetTooltip(ctx, root and ("Root " .. H.note(root) .. ": that key plays the sample at its own pitch, the keys around it higher and lower" ..
      "\nDrag up / down: another root. Click: every key at the sample's own pitch (as a drum pad)" ..
      "\n(A note in the sample's name, as Piano_C3.wav, sets the root when it loads)")
      or "Every key plays the sample at its own pitch (as a drum pad)\nClick: play it on the keys, around a root (C3)")
  end
  r.ImGui_DrawList_AddRectFilled(dl, rbx, y + 4, rbx + 84, y + 21, (rh or ra) and 0x2C2C2CFF or 0x1C1C1CFF, 3)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, rbx + 6, y + 8, C.dim, "ROOT")
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, rbx + 36, y + 6, root and C.value or 0x707070FF, root and H.note(root) or "off")
  r.ImGui_SetCursorScreenPos(ctx, mx1 - 22, y + 4)
  if r.ImGui_InvisibleButton(ctx, "##smplist", 20, 17) then S.smplist[guid] = true end
  local lh = r.ImGui_IsItemHovered(ctx)
  if lh then r.ImGui_SetTooltip(ctx, "Show all of RS5k's parameters (the list has a key back)") end
  U.i_list(dl, mx1 - 12, y + 12, lh and C.text or C.icon)

  -- the wave (zoomed: S.smpz[guid] = the part on show, 0..1), start / end (yellow flags), loop start
  local secH = 84
  local wx0, wx1, wy0 = mx0, mx1, y + 25
  local wy1 = math.max(wy0 + 10, y + h - secH - 24)
  local ww, wh = wx1 - wx0, wy1 - wy0
  local z = S.smpz[guid] or { 0, 1 }
  local za, zs = z[1], z[2] - z[1]
  local function tx(t) return wx0 + ww * (t - za) / zs end
  local function xt(px) return za + (px - wx0) / ww * zs end
  r.ImGui_DrawList_AddRectFilled(dl, wx0, wy0, wx1, wy1, 0x0B0B0BFF, 2)
  local function nv(key0) return m[key0] and r.TrackFX_GetParamNormalized(tr, i, m[key0]) end
  local st, en, ls = nv("start") or 0, nv("stop") or 1, nv("loopstart")
  local loop = m.loop and r.TrackFX_GetParamNormalized(tr, i, m.loop) >= 0.5
  -- (zoomed in, the peaks come finer: the columns in powers of two, so a zoom step seldom reads them)
  local cols = math.floor(ww * 2 ^ math.ceil(math.log(1 / zs, 2) - 1e-9))
  local c = file ~= "" and M.smp_peaks(file, math.min(32768, math.max(1, cols))) or nil
  local mid = wy0 + wh / 2
  local vz = S.smpvz[guid] or 1                 -- (the height zoom: Ctrl+wheel)
  r.ImGui_DrawList_PushClipRect(dl, wx0, wy0, wx1, wy1, true)
  if c and c.n then
    local lanes = c.nch
    local lh = wh / lanes
    for ch = 1, lanes do
      local lmid = wy0 + lh * (ch - 0.5)
      local cmx, cmn = c.mx[ch], c.mn[ch]
      local amp = lh / 2 * vz - 1
      for px = 0, math.floor(ww) - 1 do
        local t0, t1 = xt(wx0 + px), xt(wx0 + px + 1)
        local k0 = H.clamp(math.floor(t0 * c.n) + 1, 1, c.n)
        local k1 = H.clamp(math.max(k0, math.floor(t1 * c.n)), 1, c.n)
        local a, b = -1, 1
        for k = k0, k1 do
          if cmx[k] > a then a = cmx[k] end
          if cmn[k] < b then b = cmn[k] end
        end
        local t = (t0 + t1) / 2
        r.ImGui_DrawList_AddLine(dl, wx0 + px + 0.5, math.max(lmid - lh / 2, lmid - a * amp),
          wx0 + px + 0.5, math.min(lmid + lh / 2, lmid - b * amp + 1),
          (t >= st and t <= en) and 0xD8D8D8FF or 0x505050FF, 1)
      end
      r.ImGui_DrawList_AddLine(dl, wx0, lmid, wx1, lmid, 0x2A2A2AFF, 1)
      if ch > 1 then r.ImGui_DrawList_AddLine(dl, wx0, wy0 + lh * (ch - 1), wx1, wy0 + lh * (ch - 1), 0x1E1E1EFF, 1) end
    end
    if vz > 1.01 then
      r.ImGui_DrawList_AddTextEx(dl, font, 10, wx1 - 34, wy0 + 2, C.dim, ("x%.1f"):format(vz))
    end
  elseif file ~= "" then
    r.ImGui_DrawList_AddTextEx(dl, font, 10, wx0 + 6, mid - 6, C.dim, "reading the sample...")
  end
  -- outside start .. end dimmed, the loop tinted
  r.ImGui_DrawList_AddRectFilled(dl, wx0, wy0, math.max(wx0, tx(st)), wy1, 0x00000070)
  r.ImGui_DrawList_AddRectFilled(dl, math.min(wx1, tx(en)), wy0, wx1, wy1, 0x00000070)
  local lst = ls and (st + ls * (en - st))
  if loop and lst then r.ImGui_DrawList_AddRectFilled(dl, tx(lst), wy0, tx(en), wy1, 0x5FA8E826) end
  local marks = {}
  local function mark(key0, t, col, label, side, bottom)
    if not m[key0] or not t then return end
    local px = tx(t)
    if px < wx0 - 1 or px > wx1 + 1 then return end
    r.ImGui_DrawList_AddLine(dl, px, wy0, px, wy1, 0xF0F0F0FF, 1.2)
    local fy = bottom and wy1 - 8 or wy0
    r.ImGui_DrawList_AddRectFilled(dl, side > 0 and px or px - 9, fy, side > 0 and px + 9 or px, fy + 8, col, 1)
    marks[#marks + 1] = { key = key0, x = px, label = label }
  end
  mark("start", st, 0xF2C94CFF, "Start", 1)
  mark("stop", en, 0xF2C94CFF, "End", -1)
  if loop and lst then mark("loopstart", lst, SMP_BLUE, "Loop start", 1, true) end
  -- the amplitude envelope over the wave, on the wave's own time from the start flag: attack up,
  -- decay to the sustain level, held; the release (dashed) ends at the end flag, as when the note
  -- is let go that long before the end. Times from RS5k's own texts (ms), sustain from its dB.
  if c and c.len and c.len > 0 and m.attack and m.decay and m.sustain then
    local function ms(p) return p and math.max(0, M.smp_val(tr, i, p) or 0) / 1000 or 0 end
    local A, Dc, R = ms(m.attack), ms(m.decay), ms(m.release)
    local _, stx = r.TrackFX_GetFormattedParamValue(tr, i, m.sustain, "")
    local sdb = tonumber((stx or ""):match("[-+]?%d+%.?%d*"))
    local sus = (stx or ""):find("inf") and 0 or math.min(1, 10 ^ ((sdb or 0) / 20))
    local function ex(sec) return tx(st + sec / c.len) end
    local ey0, ey1 = wy0 + 3, wy1 - 2
    local function ey(lv) return ey1 - lv * (ey1 - ey0) end
    -- (as RS5k draws it: the attack straight, the decay a curve that sinks to the sustain level
    -- (halfway at the decay time, then slower and slower), the release a curve as well)
    local function lvl(sec)
      if sec < A then return A > 0 and sec / A or 1 end
      return sus + (1 - sus) * math.exp(-0.693 * (sec - A) / math.max(Dc, 0.001))
    end
    local pxs = ww / zs / c.len                 -- (pixels per second)
    local xa, xend = ex(0), tx(en)
    local xr = math.max(xa, xend - R * pxs)     -- (where the release starts)
    local ecol = 0xFF6000C0
    local x0 = math.max(xa, wx0 - 2)
    local xstop = math.min(xr, wx1 + 2)
    if xstop > x0 then
      local xk = ex(A)
      local px = x0
      while true do
        if px < xk and px + 2 > xk then px = xk end   -- (the attack's top, exactly)
        r.ImGui_DrawList_PathLineTo(dl, px, ey(lvl((px - xa) / pxs)))
        if px >= xstop then break end
        px = math.min(px + 2, xstop)
      end
      r.ImGui_DrawList_PathStroke(dl, ecol, 0, 1.5)
    end
    if m.release and R > 0 and xr < xend then   -- the release, dashed: from where it starts, down
      local l0 = lvl((xr - xa) / pxs)
      local function rl(px) return l0 * math.exp(-4.6 * (px - xr) / math.max(1, xend - xr)) end
      local px = math.max(xr, wx0 - 6)
      local on = true
      while px < math.min(xend, wx1 + 6) do
        local px2 = math.min(px + 4, xend)
        if on then r.ImGui_DrawList_AddLine(dl, px, ey(rl(px)), px2, ey(rl(px2)), ecol, 1.5) end
        on = not on
        px = px2
      end
    end
  end
  -- the slices while the slice menu is open
  local pv = S.slpv
  if pv and pv.g == guid and pv.f == r.ImGui_GetFrameCount(ctx) then
    for k, f in ipairs(pv.list) do
      local px = tx(f)
      if px >= wx0 - 1 and px <= wx1 + 1 then
        r.ImGui_DrawList_AddLine(dl, px, wy0, px, wy1, 0x2FB3A6FF, 1.2)
        r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, px + 2, wy0 + 1, 0x2FB3A6FF, tostring(k))
      end
    end
  end
  -- the play line while listening
  local L = S.listen
  if L and L.g == guid then
    local ok, pos = r.CF_Preview_GetValue(L.pv, "D_POSITION")
    if ok and pos then
      local px = tx(pos / L.len)
      if px >= wx0 and px <= wx1 then r.ImGui_DrawList_AddLine(dl, px, wy0, px, wy1, C.accent, 1.5) end
    end
  end
  r.ImGui_DrawList_PopClipRect(dl)
  if zs < 0.999 then   -- (zoomed: where the part on show is, a bar at the bottom)
    r.ImGui_DrawList_AddRectFilled(dl, wx0 + ww * za, wy1 - 2, wx0 + ww * (za + zs), wy1, 0x8A8A8AFF)
  end
  r.ImGui_SetCursorScreenPos(ctx, wx0, wy0)
  r.ImGui_InvisibleButton(ctx, "##smpwave", ww, wh)
  local dropped, dhov = H.accept_files()
  if dropped and dropped[1] then
    local f = dropped[1]
    if M.is_sample(f) then H.later(function() M.smp_file(tr, i, f) end) else H.say("only audio files") end
  end
  -- (a sample dragged from TK Media Browser / Workbench: TK_DRAG, checked against this rectangle)
  S.smprects[#S.smprects + 1] = { wx0, wy0, wx1, wy1, guid }
  if dhov or (S.xsmp and S.xsmp[5] == guid) then
    r.ImGui_DrawList_AddRect(dl, wx0 - 1, wy0 - 1, wx1 + 1, wy1 + 1, C.accent, 2, 0, 2)
  end
  local whov, wact = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local mpx = r.ImGui_GetMousePos(ctx)
  local near
  for _, mk in ipairs(marks) do
    local d = math.abs(mk.x - mpx)
    if d < 7 and (not near or d < near.d) then near = { key = mk.key, d = d, label = mk.label } end
  end
  if r.ImGui_IsItemActivated(ctx) then
    if near then
      S.smpdrag = { g = guid, key = near.key, label = near.label }
    else   -- an empty spot: listen from there (held), or pan when zoomed in and dragged
      S.smpdrag = { g = guid, pan = true, x0 = mpx, za = za }
      if c then M.smp_listen(guid, c, H.clamp(xt(mpx), 0, 1)) end
    end
  end
  local sd = S.smpdrag
  if wact and sd and sd.g == guid then
    if sd.pan then
      if zs < 0.999 and math.abs(mpx - sd.x0) > 3 then
        M.smp_listen_stop()
        local na = H.clamp(sd.za - (mpx - sd.x0) / ww * zs, 0, 1 - zs)
        S.smpz[guid] = { na, na + zs }
      end
    else
      local t = H.clamp(xt(mpx), 0, 1)
      if sd.key == "start" then F.set_norm(tr, i, m.start, math.min(t, en - 0.001))
      elseif sd.key == "stop" then F.set_norm(tr, i, m.stop, math.max(t, st + 0.001))
      elseif sd.key == "loopstart" then F.set_norm(tr, i, m.loopstart, H.clamp((t - st) / math.max(en - st, 0.001), 0, 1)) end
      S.drag = "sample " .. sd.key
      r.ImGui_SetTooltip(ctx, sd.label .. ": " .. select(2, r.TrackFX_GetFormattedParamValue(tr, i, m[sd.key], "")))
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.smpdrag and not S.smpdrag.pan and S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
    S.smpdrag, S.drag = nil, nil
    M.smp_listen_stop()
  end
  if S.listen and S.listen.g == guid and not r.ImGui_IsMouseDown(ctx, 0) then M.smp_listen_stop() end
  if whov then
    -- the wheel zooms around the mouse; a double-click shows the whole sample again
    local wl = r.ImGui_GetMouseWheel(ctx)
    local ctrl = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
    if wl and wl ~= 0 and ctrl then
      local nz = H.clamp((S.smpvz[guid] or 1) * 1.25 ^ wl, 1, 32)
      S.smpvz[guid] = nz > 1.01 and nz or nil
      if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
    elseif wl and wl ~= 0 then
      local tm = xt(mpx)
      local ns = H.clamp(zs * 0.8 ^ wl, 0.002, 1)
      local na = H.clamp(tm - (tm - za) * ns / zs, 0, 1 - ns)
      S.smpz[guid] = ns >= 0.999 and nil or { na, na + ns }
      if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
    end
    if not near and r.ImGui_IsMouseDoubleClicked(ctx, 0) then S.smpz[guid], S.smpvz[guid] = nil, nil end
    if not wact then
      r.ImGui_SetTooltip(ctx, near and (near.label .. ": drag") or
        ("Drag the start or end flag (yellow), or the loop start (blue, with Loop on)" ..
        "\nClick and hold: listen from there" .. (r.CF_CreatePreview and "" or " (needs SWS)") ..
        "\nWheel: zoom, Ctrl+wheel: height" .. ((zs < 0.999 or (S.smpvz[guid] or 1) > 1) and ", double-click: back" or "") ..
        (zs < 0.999 and ", drag: move" or "") ..
        "\nDrop a sample here (Explorer, Media Explorer, TK Media Browser, Workbench)"))
    end
  end
  -- under the wave: PLAY start - end, LOOP its start, XF the loop's crossfade, the length
  local iy = wy1 + 4
  local len = c and c.len or (file ~= "" and S.smp[file] and S.smp[file].len) or nil
  local function info(ix, lab, val, on)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, ix, iy + 2, C.dim, lab)
    r.ImGui_DrawList_AddTextEx(dl, font, 11, ix + r.ImGui_CalcTextSize(ctx, lab) * 9 / 11 + 6, iy, on and C.value or 0x606060FF, val)
  end
  if len then
    info(mx0 + 2, "PLAY", smp_time(st * len) .. "  -  " .. smp_time(en * len), true)
    info(mx0 + mw * 0.36, "LOOP", lst and smp_time(lst * len) or "-", loop)
    info(mx1 - 74, "LEN", smp_time((en - st) * len), true)
  end
  if m.xfade then   -- the loop's crossfade: drag up / down
    local xx = mx0 + mw * 0.56
    local xv = r.TrackFX_GetParamNormalized(tr, i, m.xfade)
    r.ImGui_SetCursorScreenPos(ctx, xx, iy - 1)
    r.ImGui_InvisibleButton(ctx, "##smpxf", 80, 15)
    local hv, av = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if av then
      local _, dy = r.ImGui_GetMouseDelta(ctx)
      if dy ~= 0 then
        F.set_norm(tr, i, m.xfade, H.clamp(xv - dy * (H.mods() and 0.001 or 0.005), 0, 1))
        S.drag = "sampler loop crossfade"
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1); S.drag = nil end
    if hv and r.ImGui_IsMouseDoubleClicked(ctx, 0) then F.set_norm(tr, i, m.xfade, 0) end
    if hv or av then r.ImGui_SetTooltip(ctx, "Loop crossfade " .. select(2, r.TrackFX_GetFormattedParamValue(tr, i, m.xfade, "")) ..
      "\nA smooth loop: the end fades into the loop start\nDrag up / down (Shift: fine), double-click: 0") end
    if hv or av then r.ImGui_DrawList_AddRectFilled(dl, xx - 2, iy - 1, xx + 80, iy + 14, 0x2C2C2CFF, 2) end
    info(xx, "XF", select(2, r.TrackFX_GetFormattedParamValue(tr, i, m.xfade, "")), loop and xv > 0)
  end

  -- the sections: Pitch | Filter | Envelope
  local sy0, sy1 = y + h - secH - 2, y + h - 4
  local kcy = sy0 + 40
  local sx = mx0
  local function section(sx0, sx1, txt)
    D.pane(dl, sx0, sy0, sx1, sy1)
    title(sx0 + 5, sy0 + 3, txt)
  end
  -- Pitch: the knob, glide, play on the keys (ROOT), Loop, the pitchbend range
  section(sx, sx + 128, "PITCH")
  knob("pitch", "Pitch", sx + 22, kcy, 0.5, 11)
  knob("glide", "Glide", sx + 56, kcy + 2, 0, 8)
  if key("##smpkeys", "KEYS", root ~= nil, sx + 80, sy0 + 18, 44,
    root and ("Plays on the keys around root " .. H.note(root) .. "\nClick: every key at the sample's own pitch")
    or "Every key plays the sample at its own pitch\nClick: play it on the keys, around a root") then
    M.smp_set_root(tr, i, m, guid, not root and (S.smproot[guid] or 48) or nil)
    r.Undo_OnStateChangeEx2(0, root and "Devices: sampler at its own pitch" or "Devices: sampler follows the keys", 2, -1)
  end
  if m.loop and key("##smploop", "LOOP", loop, sx + 80, sy0 + 38, 44,
    "Loop the sample (from the loop start, the blue flag) while the note is held") then
    F.set_norm(tr, i, m.loop, loop and 0 or 1)
    r.Undo_OnStateChangeEx2(0, "Devices: sampler loop", 2, -1)
  end
  vbox("##smppb", m.pbrange, sx + 80, sy0 + 58, 44, "PB", 0, 12, 2, "Pitchbend range in semitones")
  sx = sx + 130
  -- Filter: on, type and slope (a menu), the envelope's attack and decay, a big cutoff knob,
  -- resonance as a slider, and how far the envelope, the key and the velocity move the cutoff
  section(sx, sx + 250, "FILTER")
  local fa = M.smp_filter(tr, guid)
  local fon = fa and r.TrackFX_GetParam(tr, fa, 0) >= 0.5
  if key("##smpfon", fon and "ON" or "OFF", fon, sx + 212, sy0 + 2, 32, "The filter (a TK Bit Filter right after the sampler)") then
    if fa then F.set_norm(tr, fa, 0, fon and 0 or 1); r.Undo_OnStateChangeEx2(0, "Devices: sampler filter", 2, -1)
    else H.later(function() M.smp_filter_add(tr, guid) end) end
  end
  if fa then
    local offt = not fon and "(the filter is off)" or nil
    local ty = math.floor(r.TrackFX_GetParam(tr, fa, 1) + 0.5)
    local sl = math.floor(r.TrackFX_GetParam(tr, fa, 4) + 0.5)
    if key("##smpfty", (FILTER_NAMES[ty] or "Low pass") .. (sl == 1 and " 24" or " 12"), false, sx + 5, sy0 + 18, 72,
      "The filter's type and slope (click: a menu)") then
      r.ImGui_OpenPopup(ctx, "##smpftype")
    end
    if r.ImGui_BeginPopup(ctx, "##smpftype") then
      for k = 0, 2 do
        if r.ImGui_MenuItem(ctx, FILTER_NAMES[k], nil, ty == k) then
          r.TrackFX_SetParam(tr, fa, 1, k)
          r.Undo_OnStateChangeEx2(0, "Devices: filter type", 2, -1)
        end
      end
      r.ImGui_Separator(ctx)
      for k = 0, 1 do
        if r.ImGui_MenuItem(ctx, k == 1 and "24 dB / oct" or "12 dB / oct", nil, sl == k) then
          r.TrackFX_SetParam(tr, fa, 4, k)
          r.Undo_OnStateChangeEx2(0, "Devices: filter slope", 2, -1)
        end
      end
      r.ImGui_EndPopup(ctx)
    end
    local function fknob(p, id, label, cx, cy, rad, reset, what)
      D.pknob(tr, fa, p, id, dl, cx, cy, rad, label, function()
        return what .. " " .. select(2, r.TrackFX_GetFormattedParamValue(tr, fa, p, ""))
      end, reset, offt)
    end
    local full = r.TrackFX_GetNumParams(tr, fa) >= 10   -- (a filter from before the envelope: reloads later)
    if full then
      fknob(6, "##smpfatt", "Atk", sx + 22, kcy + 14, 8, 0.3, "Filter envelope attack")
      fknob(7, "##smpfdec", "Dec", sx + 60, kcy + 14, 8, 0.5, "Filter envelope decay")
    end
    D.pknob(tr, fa, 2, "##smpfcut", dl, sx + 104, kcy + 2, 15, "Cutoff", function()
      return "Cutoff " .. U.fmt_hz(M.eq_hz(F.played(tr, fa, 2)))
    end, 1, offt)
    -- resonance: a small vertical slider (drag up / down)
    local rsx, ry0, ry1 = sx + 140, sy0 + 22, sy1 - 20
    r.ImGui_SetCursorScreenPos(ctx, rsx - 6, ry0 - 3)
    r.ImGui_InvisibleButton(ctx, "##smpfres", 12, ry1 - ry0 + 6)
    local rv = F.get_norm(tr, fa, 3)
    local hv, av = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if av then
      local _, dy = r.ImGui_GetMouseDelta(ctx)
      if dy ~= 0 then
        rv = H.clamp(rv - dy * (H.mods() and 0.1 or 1) / (ry1 - ry0), 0, 1)
        F.set_norm(tr, fa, 3, rv)
        S.drag = "filter resonance"
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
      S.drag = nil
    end
    if hv and r.ImGui_IsMouseDoubleClicked(ctx, 0) then F.set_norm(tr, fa, 3, 0.2) end
    if hv or av then r.ImGui_SetTooltip(ctx, ("Resonance %d %%\nDrag up / down, double-click: 20 %%"):format(math.floor(rv * 100 + 0.5))) end
    local ly = ry1 - rv * (ry1 - ry0)
    r.ImGui_DrawList_AddRectFilled(dl, rsx - 2, ry0, rsx + 2, ry1, 0x0B0B0BFF, 2)
    r.ImGui_DrawList_AddRectFilled(dl, rsx - 2, ly, rsx + 2, ry1, fon and C.accent or 0x606060FF, 2)
    r.ImGui_DrawList_AddRectFilled(dl, rsx - 5, ly - 1.5, rsx + 5, ly + 1.5, (hv or av) and C.text or 0xC0C0C0FF, 1)
    D.klabel(dl, rsx, sy1 - 17, "Res", fon and 0xDADADAFF or C.dim)
    if full then
      fknob(5, "##smpfenv", "Env", sx + 170, kcy + 4, 9, 0.5, "Envelope amount (octaves)")
      fknob(8, "##smpfkt", "Key", sx + 202, kcy + 4, 9, 0, "Keytrack (1 = an octave per octave, from C4)")
      fknob(9, "##smpfvel", "Vel", sx + 234, kcy + 4, 9, 0, "Velocity amount (octaves at full velocity)")
    end
  else
    r.ImGui_DrawList_AddTextEx(dl, font, 10, sx + 8, kcy - 6, C.dim, "click OFF to add a filter")
  end
  sx = sx + 252
  -- Envelope: Gated (note-offs) or one-shot, A D S R, and NR (its own release on note-off)
  section(sx, mx1, "ENVELOPE")
  if m.noteoff then
    local gated = r.TrackFX_GetParamNormalized(tr, i, m.noteoff) >= 0.5
    if key("##smpnoff", gated and "GATED" or "ONE-SHOT", gated, mx1 - 66, sy0 + 2, 62,
      "Gated: the sample stops when the note ends (with the release)\nOne-shot: it plays to its end") then
      F.set_norm(tr, i, m.noteoff, gated and 0 or 1)
      r.Undo_OnStateChangeEx2(0, "Devices: sampler note-offs", 2, -1)
    end
  end
  local ew = mx1 - sx
  local nk = m.nrel and 5 or 4
  local step = math.min(42, (ew - 16) / nk)
  local ex0 = sx + (ew - step * nk) / 2 + step / 2
  local iy0 = sy0 + 20
  for k, kk in ipairs({ "attack", "decay", "sustain", "release", "nrel" }) do
    if k > nk then break end
    local cx = ex0 + (k - 1) * step
    -- the ramp of each stage, as Bitwig draws it above the knob
    local col = 0x8A8A8AFF
    if k == 1 then r.ImGui_DrawList_AddLine(dl, cx - 6, iy0 + 7, cx + 6, iy0, col, 1.3)
    elseif k == 2 then r.ImGui_DrawList_AddLine(dl, cx - 6, iy0, cx + 6, iy0 + 4, col, 1.3)
    elseif k == 3 then r.ImGui_DrawList_AddLine(dl, cx - 6, iy0 + 4, cx + 6, iy0 + 4, col, 1.3)
    elseif k == 4 then r.ImGui_DrawList_AddLine(dl, cx - 6, iy0 + 4, cx + 6, iy0 + 7, col, 1.3) end
    if k == 5 then
      -- NR: a release of its own when the note ends (RS5k's note-off release override)
      local ovr = m.nrelon and r.TrackFX_GetParamNormalized(tr, i, m.nrelon) >= 0.5
      if m.nrelon and key("##smpnro", "NR", ovr, cx - 12, sy0 + 18, 24,
        "NR: a release of its own when the note ends (RS5k's note-off release)\nClick: on / off") then
        F.set_norm(tr, i, m.nrelon, ovr and 0 or 1)
        r.Undo_OnStateChangeEx2(0, "Devices: sampler note-off release", 2, -1)
      end
      knob(kk, "", cx, kcy + 6, nil, 10, not ovr and "(off: click NR above)" or nil)
    else
      knob(kk, ({ "A", "D", "S", "R" })[k], cx, kcy + 6, nil, 10)
    end
  end
end

---------------------------------------------------------------- Bit Step Seq (Bitwig's Stepwise)
-- A row per note: S M, the note (a Drum Machine pad's name when the steps play one), the rate,
-- the length, the steps, the level, the timing offset, and shift left / right, Flip, dice. The
-- header: a row more, what the wheel sets on a step (velocity, chance, ratchet), swing, the
-- patterns A-D and a MIDI item of the pattern. The pattern is the JSFX's (see STEPS_SRC); here
-- a copy in gmem, read again when its version moves.
local ST_ROWS, ST_MAX = 16, 64
local ST_RATES = { [0] = "1/32", "1/16", "1/8", "1/4", "1/2", "bar", "1/16T", "1/8T" }
local ST_COLS = { 0x3FC8D8FF, 0xB070E8FF, 0x58B030FF, 0xF2C94CFF, 0x3FA88AFF, 0xE8822FFF, 0x5A9CE8FF, 0xE8404AFF }
S.stc, S.stdata, S.stinit, S.stmode = {}, {}, {}, {}
function F.is_steps(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return false end
  local c = S.stc[g]
  if c == nil then
    local ok, on = r.TrackFX_GetNamedConfigParm(tr, i, "original_name")
    local ok2, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    c = (ok and on:sub(-15) == "TK Bit Step Seq") or (ok2 and id:find("TK Bit Step Seq.jsfx", 1, true) ~= nil) or false
    S.stc[g] = c
  end
  return c
end
function M.steps_slot(tr, i, g)
  local v, new = M.slot_pick("steps", g, math.floor(r.TrackFX_GetParam(tr, i, 0) + 0.5))
  if new then r.TrackFX_SetParam(tr, i, 0, v) end
  return v
end
local function st_base(slot) return 420000 + slot * 4400 end
-- the pattern of slot (a table, read again when the JSFX's version moved); nil while the JSFX
-- has not answered yet
function M.steps_read(slot)
  if not S.gmem then r.gmem_attach("TKBitSpec"); S.gmem = true end
  local b = st_base(slot)
  local ver, ack = r.gmem_read(b) or 0, r.gmem_read(b + 1) or 0
  if ack <= 0 then return nil end
  local d = S.stdata[slot]
  if d and d.ver == ver then return d end
  local v0 = b + 40
  d = { ver = ver, rows = {}, swing = r.gmem_read(v0 + 1) or 0, pat = math.floor((r.gmem_read(v0 + 2) or 0) + 0.5),
    chain = {} }
  local cl = math.floor((r.gmem_read(v0 + 139) or 0) + 0.5)
  for c = 1, math.min(8, cl) do d.chain[c] = math.floor((r.gmem_read(v0 + 139 + c) or 0) + 0.5) end
  local n = math.min(ST_ROWS, math.floor((r.gmem_read(v0) or 0) + 0.5))
  for k = 0, n - 1 do
    local p = v0 + 8 + k * 8
    local row = { note = math.floor(r.gmem_read(p) + 0.5), rate = math.floor(r.gmem_read(p + 1) + 0.5),
      len = math.max(1, math.floor(r.gmem_read(p + 2) + 0.5)), mute = r.gmem_read(p + 3) >= 0.5,
      solo = r.gmem_read(p + 4) >= 0.5, level = r.gmem_read(p + 5), off = r.gmem_read(p + 6) or 0,
      sw = r.gmem_read(p + 7) or 0, dir = 0, hum = 0, steps = {}, skip = {}, rat = {}, cond = {}, gate = {}, micro = {}, pitch = {} }
    for s = 0, ST_MAX - 1 do
      row.steps[s] = r.gmem_read(v0 + 160 + k * 64 + s) or 0
      row.skip[s] = r.gmem_read(v0 + 1184 + k * 64 + s) or 0
      row.rat[s] = math.floor((r.gmem_read(v0 + 2208 + k * 64 + s) or 0) + 0.5)
      -- (one word: condition + 16 * gate + 256 * microtiming, see STEPSEQ_SRC)
      local wd = math.floor((r.gmem_read(v0 + 3232 + k * 64 + s) or 0) + 0.5)
      local pt = (wd + 32768) // 65536
      wd = wd - pt * 65536
      row.pitch[s] = pt
      local mi = wd // 256
      local rest = wd - mi * 256
      row.gate[s] = rest // 16
      row.cond[s] = rest - row.gate[s] * 16
      row.micro[s] = mi
    end
    local xw = math.floor((r.gmem_read(v0 + 148 + k // 2) or 0) + 0.5)
    xw = k % 2 == 1 and xw // 65536 or xw % 65536
    row.dir, row.hum = xw % 8, math.min(100, xw // 8)
    d.rows[k + 1] = row
  end
  S.stdata[slot] = d
  return d
end
-- the whole view d back to gmem (req: the pattern to play next, else the one playing), the
-- version up (the JSFX copies it in); an undo step once the JSFX has it (its state is what
-- REAPER keeps)
function M.steps_write(slot, d, undo, req, op)
  local b = st_base(slot)
  local v0 = b + 40
  r.gmem_write(v0, #d.rows)
  r.gmem_write(v0 + 1, d.swing or 0)
  r.gmem_write(v0 + 2, d.pat or 0)
  r.gmem_write(v0 + 3, req or d.pat or 0)
  r.gmem_write(v0 + 5, op or 0)
  local ch = d.chain or {}
  r.gmem_write(v0 + 139, #ch)
  for c = 1, 8 do r.gmem_write(v0 + 139 + c, ch[c] or 0) end
  for q = 0, 7 do
    local ra, rb = d.rows[q * 2 + 1], d.rows[q * 2 + 2]
    local function word(rw) return rw and ((rw.dir or 0) + 8 * (rw.hum or 0)) or 0 end
    r.gmem_write(v0 + 148 + q, word(ra) + 65536 * word(rb))
  end
  for k, row in ipairs(d.rows) do
    local p = v0 + 8 + (k - 1) * 8
    r.gmem_write(p, row.note); r.gmem_write(p + 1, row.rate); r.gmem_write(p + 2, row.len)
    r.gmem_write(p + 3, row.mute and 1 or 0); r.gmem_write(p + 4, row.solo and 1 or 0); r.gmem_write(p + 5, row.level)
    r.gmem_write(p + 6, row.off or 0); r.gmem_write(p + 7, row.sw or 0)
    local gt, mc, ptc = row.gate or {}, row.micro or {}, row.pitch or {}
    for s = 0, ST_MAX - 1 do
      r.gmem_write(v0 + 160 + (k - 1) * 64 + s, row.steps[s] or 0)
      r.gmem_write(v0 + 1184 + (k - 1) * 64 + s, row.skip[s] or 0)
      r.gmem_write(v0 + 2208 + (k - 1) * 64 + s, row.rat[s] or 0)
      r.gmem_write(v0 + 3232 + (k - 1) * 64 + s, (row.cond[s] or 0) + 16 * (gt[s] or 0) + 256 * (mc[s] or 0) + 65536 * (ptc[s] or 0))
    end
  end
  local ver = (r.gmem_read(b) or 0) + 1
  r.gmem_write(b, ver)
  d.ver = ver
  if undo then S.stundo = { b = b, ver = ver, desc = undo } end
end
-- a pad clicked in the panel, to the Step Seqs recording on this track
function M.rec_pad(tr, note)
  for slot, g in pairs(S.strect or {}) do
    if g == r.GetTrackGUID(tr) then
      local b = st_base(slot)
      r.gmem_write(b + 4, note)
      r.gmem_write(b + 5, 100)
      r.gmem_write(b + 6, ((r.gmem_read(b + 6) or 0) + 1) % 100000)
    end
  end
end
function M.rec_off()
  for slot in pairs(S.strec or {}) do r.gmem_write(st_base(slot) + 3, 0) end
  S.strec, S.strect = {}, {}
end
function M.steps_undo_poll()
  local u = S.stundo
  if u and (r.gmem_read(u.b + 1) or 0) >= u.ver then
    r.Undo_OnStateChangeEx2(0, "Devices: steps " .. u.desc, 2, -1)
    S.stundo = nil
  end
end
local function st_row(note)
  local steps, skip, rat = {}, {}, {}
  local cond, gate, micro, pitch = {}, {}, {}, {}
  for s = 0, ST_MAX - 1 do steps[s], skip[s], rat[s], cond[s], gate[s], micro[s], pitch[s] = 0, 0, 0, 0, 0, 0, 0 end
  return { note = note, rate = 1, len = 16, mute = false, solo = false, level = 1, off = 0, sw = 0, dir = 0, hum = 0, steps = steps, skip = skip,
    rat = rat, cond = cond, gate = gate, micro = micro, pitch = pitch }
end
-- which step a row plays at its count k (as the JSFX): 0 forward, 1 backward, 2 back and forth, 3 random
M.ST_DIR = { [0] = "forward", "backward", "back and forth", "random" }
function M.st_at(row, k)
  local len = row.len
  if row.dir == 1 then return len - 1 - k % len
  elseif row.dir == 2 and len > 1 then
    local pp = 2 * len - 2
    local s = k % pp
    return s >= len and pp - s or s
  elseif row.dir == 3 then return math.random(0, len - 1) end
  return k % len
end
-- a step's lanes (shift, flip, copy and clear move them all)
M.ST_LANES = { "steps", "skip", "rat", "cond", "gate", "micro", "pitch" }
-- a gate (0 = half a step, 1-10 = 10-100 %, 11-13 = 2-4 steps) in steps
function M.st_glen(g)
  if g <= 0 then return 0.5 elseif g <= 10 then return g / 10 end
  return g - 9
end
function M.st_gname(g)
  if g <= 0 then return "50 % (default)" elseif g <= 10 then return (g * 10) .. " %" end
  return (g - 9) .. " steps (tied)"
end
-- a row's swing (0..0.75): its own, else the header's
function M.st_swing(row, d)
  if (row.sw or 0) >= 0.5 then return row.sw - 1 end
  return d.swing or 0
end
-- the Drum Machine the steps play (the device right after them), its pads: note -> name
function M.steps_pads(tr, g)
  local nb = M.smp_next(tr, g)
  local ng = nb and r.TrackFX_GetFXGUID(tr, nb)
  if not (ng and M.ct_kind(tr, ng) == "drum") then return nil end
  local out = {}
  for note, p in pairs(M.pads(tr, M.layers(tr, nb))) do out[note] = p.l.name end
  return out
end
-- Bit Step Seq at top-level position pos: rows from the Drum Machine after it, else GM drums
function M.add_steps(tr, pos)
  if not M.install("stepseq") then H.say("could not write TK Bit Step Seq.jsfx"); return end
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/TK Bit Step Seq.jsfx", false, -1000 - pos)
  if fi < 0 then fi = r.TrackFX_AddByName(tr, "JS:TK Bit Step Seq", false, -1000 - pos) end
  if fi >= 0 then
    M.links_fix(tr, snap)
    r.TrackFX_SetNamedConfigParm(tr, fi, "renamed_name", "Bit Step Seq")
    r.TrackFX_Show(tr, fi, 2)
    local g = r.TrackFX_GetFXGUID(tr, fi)
    S.guid = g
    S.stinit[g] = true                           -- (its rows once the JSFX answers)
  else
    H.say("could not add Bit Step Seq")
  end
  r.Undo_EndBlock2(0, "Devices: add Bit Step Seq", -1)
  F.scan(tr, true)
end
function M.steps_first_rows(tr, g)
  local pads = M.steps_pads(tr, g)
  local notes = {}
  if pads then for n in pairs(pads) do notes[#notes + 1] = n end end
  if #notes == 0 then notes = { 36, 37, 38, 39, 41, 42, 46, 49 } end
  table.sort(notes, function(a, b) return a > b end)
  local d = { rows = {}, swing = 0, pat = 0, chain = {} }
  for k = 1, math.min(ST_ROWS, #notes) do d.rows[k] = st_row(notes[k]) end
  return d
end
-- a step's condition (the JSFX's numbers): its name, and whether it plays in round cyc (rel: the
-- round counted from the first one played)
local ST_COND = { [0] = "always", "1:2", "2:2", "1:3", "2:3", "3:3", "1:4", "2:4", "3:4", "4:4", "first", "not first", "FILL",
  "not FILL" }
local ST_CAB = { { 1, 2 }, { 2, 2 }, { 1, 3 }, { 2, 3 }, { 3, 3 }, { 1, 4 }, { 2, 4 }, { 3, 4 }, { 4, 4 } }
function M.steps_cond_ok(c, cyc, rel)
  local ab = ST_CAB[c]
  if ab then return cyc % ab[2] == ab[1] - 1 end
  if c == 10 then return rel == 0 elseif c == 11 then return rel > 0 elseif c == 12 then return false end
  return true                                    -- (13, not FILL: a MIDI item is made without FILL)
end
-- Euclid: k hits spread over n steps as evenly as they go, turned by rot
function M.euclid(k, n, rot)
  local out = {}
  for s = 0, n - 1 do
    local i = (s + rot) % n
    out[s] = k > 0 and (i * k) % n < k or false     -- (the first hit on the first step: x..x..x.)
  end
  return out
end
-- a step's length in quarter notes (as the JSFX: bar = the time signature at the cursor)
local function st_rate_qn(rate)
  if rate == 0 then return 0.125 elseif rate == 1 then return 0.25 elseif rate == 2 then return 0.5
  elseif rate == 3 then return 1 elseif rate == 4 then return 2 elseif rate == 6 then return 1 / 6
  elseif rate == 7 then return 1 / 3 end
  local _, num, den = r.TimeMap_GetTimeSigAtTime(0, r.GetCursorPosition())
  return (num or 4) * 4 / math.max(den or 4, 1)
end
-- the pattern as a MIDI item on the track (at the time selection, else the edit cursor), once
-- round (the longest row); the device is switched off, so the notes do not play twice
function M.steps_render(tr, i, d)
  local qlen = 0
  for _, row in ipairs(d.rows) do qlen = math.max(qlen, row.len * st_rate_qn(row.rate)) end
  if qlen <= 0 then return end
  local ts, te = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  local t0 = te > ts and ts or r.GetCursorPosition()
  local q0 = r.TimeMap2_timeToQN(0, t0)
  r.Undo_BeginBlock2(0)
  local item = r.CreateNewMIDIItemInProj(tr, t0, r.TimeMap2_QNToTime(0, q0 + qlen), false)
  local take = item and r.GetActiveTake(item)
  local nn = 0
  if take then
    r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "Bit Step Seq", true)
    local anysolo = false
    for _, row in ipairs(d.rows) do if row.solo then anysolo = true end end
    for _, row in ipairs(d.rows) do
      if not row.mute and (not anysolo or row.solo) then
        local sl = st_rate_qn(row.rate)
        local ri = 0
        for q, rr in ipairs(d.rows) do if rr == row then ri = q end end
        local eh = math.min(row.len, math.floor(r.TrackFX_GetParam(tr, i, 1 + (ri - 1) * 2) + 0.5))
        local epat = eh > 0 and M.euclid(eh, row.len, math.floor(r.TrackFX_GetParam(tr, i, 2 + (ri - 1) * 2) + 0.5))
        local k = 0
        while k * sl < qlen - 1e-9 do
          local s = M.st_at(row, k)
          local v = row.steps[s] or 0
          if epat then v = epat[s] and (v > 0 and v or 100) or 0 end
          local hum = (row.hum or 0) / 100
          local cyc = k // row.len
          if v > 0 and math.random() >= (row.skip[s] or 0) and M.steps_cond_ok(row.cond[s] or 0, cyc, cyc) then
            local hits = 1 + H.clamp(row.rat[s] or 0, 0, 3)
            local tb = (k + (row.off or 0) + ((row.micro or {})[s] or 0) / 96 + ((k % 2 == 1) and M.st_swing(row, d) * 0.5 or 0)) * sl
            if hum > 0 then                         -- (up to 20 ms either way)
              local bpm = r.TimeMap_GetDividedBpmAtTime(t0)
              tb = math.max(0, tb + (math.random() - 0.5) * 2 * hum * 0.02 * bpm / 60)
            end
            local vel = H.clamp(math.floor(v * row.level * (1 + (math.random() - 0.5) * 2 * hum * 0.3) + 0.5), 1, 127)
            local gl = M.st_glen((row.gate or {})[s] or 0)
            local nl = hits > 1 and sl / hits * math.min(gl, 0.95) or sl * gl
            for j = 0, hits - 1 do
              local a = q0 + tb + j * sl / hits
              local p0 = r.MIDI_GetPPQPosFromProjQN(take, a)
              local p1 = r.MIDI_GetPPQPosFromProjQN(take, a + nl)
              r.MIDI_InsertNote(take, false, false, p0, p1, 0, H.clamp(row.note + ((row.pitch or {})[s] or 0), 0, 127), vel, true)
              nn = nn + 1
            end
          end
          k = k + 1
        end
      end
    end
    r.MIDI_Sort(take)
  end
  r.TrackFX_SetEnabled(tr, i, false)
  r.Undo_EndBlock2(0, "Devices: Bit Step Seq to a MIDI item", -1)
  r.UpdateArrange()
  H.say(("a MIDI item with %d notes; Bit Step Seq is switched off (switch it on to play it again)"):format(nn))
end
-- the device's width: the longest row's steps
function M.steps_w(tr, i, g)
  local slot = math.floor(r.TrackFX_GetParam(tr, i, 0) + 0.5)
  local d = slot > 0 and M.steps_read(slot)
  local n = 16
  for _, row in ipairs(d and d.rows or {}) do n = math.max(n, row.len) end
  S.stw = S.stw or {}
  local cs = S.stw[g] or 16
  -- (the rows' end: EDIT or MIX, one at a time, so the device stays narrow; the header: as wide as
  -- it was last drawn)
  return math.max(156 + n * (cs + 2) + 218, 704, S.sthw and S.sthw[g] or 0)
end
function D.steps_body(tr, i, guid, x, y, w, h, dl)
  if not S.st_inst then S.st_inst = true; M.install("stepseq") end   -- (the JSFX file as this panel has it)
  local slot = M.steps_slot(tr, i, guid)
  M.steps_undo_poll()
  local d = M.steps_read(slot)
  if not d then
    S.stwait = S.stwait or {}
    S.stwait[guid] = S.stwait[guid] or r.time_precise()
    local long = r.time_precise() - S.stwait[guid] > 2
    r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 12, y + 12, C.dim, "starting... (the sequencer answers once audio runs)")
    if long then
      r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 12, y + 30, C.value,
        "No answer: the sequencer was updated. Save the project and open it again (or remove this Bit Step Seq")
      r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 12, y + 44, C.value,
        "and add a new one) - REAPER loads the new version then. Is audio running (an audio device open)?")
    end
    return
  end
  if S.stwait then S.stwait[guid] = nil end
  if S.stinit[guid] and #d.rows == 0 then
    S.stinit[guid] = nil
    local nd = M.steps_first_rows(tr, guid)
    M.steps_write(slot, nd, "first rows")          -- (an undo point: else undoing the next change took the rows too)
    d = nd
    S.stdata[slot] = nd
  end
  local pads = M.steps_pads(tr, guid)
  local b = st_base(slot)
  local n = #d.rows
  -- swing and the rows' levels are parameters (an older instance: values in the pattern)
  local _, swn = r.TrackFX_GetParamName(tr, i, 34)
  local haspar = swn == "Swing (%)"
  if haspar then
    d.swing = r.TrackFX_GetParam(tr, i, 34) / 100
    for q, rw in ipairs(d.rows) do rw.level = r.TrackFX_GetParam(tr, i, 34 + q) / 100 end
  end
  local rowh = H.clamp(math.floor((h - 28) / math.max(n, 6)), 12, 22)
  local cs = rowh - 4
  S.stw = S.stw or {}
  if S.stw[guid] ~= cs then S.stw[guid] = cs end
  local mode = S.stmode[guid] or "vel"
  local function changed(desc) M.steps_write(slot, d, desc) end
  local function key(id, txt, on, kx, ky, kw, kh, tip, col)
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    local hit = r.ImGui_InvisibleButton(ctx, id, kw, kh)
    local hv = r.ImGui_IsItemHovered(ctx)
    if hv and tip then r.ImGui_SetTooltip(ctx, tip) end
    r.ImGui_DrawList_AddRectFilled(dl, kx, ky, kx + kw, ky + kh, on and (col or C.accent) or (hv and 0x3E3E3EFF or 0x2C2C2CFF), 2)
    local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 11
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, kx + (kw - tw) / 2, ky + (kh - 11) / 2, on and 0x141414FF or 0xC8C8C8FF, txt)
    return hit
  end
  local function drag_num(id, kx, ky, kw, kh, val, lo, hi, step_px, set, tip)
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    r.ImGui_InvisibleButton(ctx, id, kw, kh)
    local hv, av = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if r.ImGui_IsItemActivated(ctx) then S.stacc = 0 end
    if av then
      local _, dy = r.ImGui_GetMouseDelta(ctx)
      S.stacc = (S.stacc or 0) - dy / step_px
      local st = S.stacc >= 1 and math.floor(S.stacc) or (S.stacc <= -1 and -math.floor(-S.stacc) or 0)
      if st ~= 0 then
        S.stacc = S.stacc - st
        local nv = H.clamp(val + st, lo, hi)
        if nv ~= val then set(nv); M.steps_write(slot, d); S.stdrag = tip:match("^[^:\n]+") end
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.stdrag then
      S.stundo = { b = b, ver = d.ver, desc = S.stdrag:lower() }
      S.stdrag = nil
    end
    if hv or av then r.ImGui_SetTooltip(ctx, tip .. "\nDrag up / down") end
    return hv or av
  end
  -- the header: a row more, what the wheel sets, swing, patterns, a MIDI item
  local hx, hy = x + 6, y + 3
  if n < ST_ROWS and key("##stadd", "+ ROW", false, hx, hy, 44, 14, "A row more (the next pad of the Drum Machine, or a note lower)") then
    local used, note = {}, nil
    for _, row in ipairs(d.rows) do used[row.note] = true end
    if pads then
      local list = {}
      for nn in pairs(pads) do if not used[nn] then list[#list + 1] = nn end end
      table.sort(list)
      note = list[1]
    end
    if not note then
      note = 60
      for _, row in ipairs(d.rows) do note = math.min(note, row.note - 1) end
      note = math.max(0, note)
    end
    d.rows[#d.rows + 1] = st_row(note)
    if haspar then r.TrackFX_SetParam(tr, i, 34 + #d.rows, 100) end
    changed("add row")
  end
  hx = hx + 52
  local MODES = { { "vel", "VEL", 28, "The wheel on a step sets its velocity" },
    { "chance", "CHANCE", 46, "The wheel on a step sets its chance: how often it plays (an inner square: sometimes)" },
    { "ratch", "RATCH", 40, "The wheel on a step sets its ratchet: 1 to 4 quick hits in the step" },
    { "cond", "COND", 36, "The wheel on a step sets its condition: always, A:B (the A-th of every B rounds),\nfirst round only, not the first, FILL (only while FILL is held) or not FILL (a corner mark)" },
    { "gate", "GATE", 34, "The wheel on a step sets its gate: how long the note lasts,\n10 to 100 % of the step, or tied over 2 to 4 steps (the steps show it while GATE is lit)" },
    { "time", "TIME", 32, "The wheel on a step sets its microtiming: that one step a little earlier or later,\nup to half a step (Shift: fine). A line in the step shows where it falls" },
    { "pitch", "PITCH", 40, "The wheel on a step sets its pitch: semitones up or down from the row's note (Shift: an octave)\nmelodic rows: a bass line, an arp. A step with a pitch has a mark at its top" } }
  for _, md in ipairs(MODES) do
    if key("##stmode" .. md[1], md[2], mode == md[1], hx, hy, md[3], 14, md[4]) then S.stmode[guid] = md[1]; mode = md[1] end
    hx = hx + md[3] + 2
  end
  hx = hx + 6
  local sw = math.floor((d.swing or 0) * 100 + 0.5)
  if haspar then
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, hx, hy + 3, C.dim, "SWING")
    D.pfield(tr, i, 34, "##stswing", dl, hx + 34, hy, 36, 14, sw .. " %", function()
      return "Swing: every second step later, by " .. sw .. " %\n(a row can have its own: MIX, at the rows' end)" end, 0)
  else
  local swh = drag_num("##stswing", hx, hy, 70, 14, sw, 0, 75, 2, function(v) d.swing = v / 100 end,
    "Swing: every second step later, by " .. sw .. " %\n(a row can have its own: MIX, at the rows' end)")
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, hx, hy + 3, C.dim, "SWING")
  r.ImGui_DrawList_AddTextEx(dl, font, 11, hx + 36, hy + 1, swh and C.text or C.value, sw .. " %")
  end
  hx = hx + 78
  for p = 0, 3 do
    local lbl = string.char(65 + p)
    if key("##stpat" .. p, lbl, d.pat == p, hx, hy, 16, 14, "Pattern " .. lbl .. (d.pat == p and " (playing)" or
      "\nClick: play this one (its own steps; the rows' settings are shared)") .. "\nRight-click: copy, clear") then
      if #(d.chain or {}) > 0 or d.pat ~= p then
        d.chain = {}                             -- (a pattern picked by hand: the chain stops)
        M.steps_write(slot, d, "pattern " .. lbl, p)
      end
    end
    if r.ImGui_IsItemClicked(ctx, 1) then S.stpatp = p; r.ImGui_OpenPopup(ctx, "##stpatmenu") end
    hx = hx + 18
  end
  if r.ImGui_BeginPopup(ctx, "##stpatmenu") then
    local p = S.stpatp or 0
    local lbl, cur = string.char(65 + p), string.char(65 + (d.pat or 0))
    if p ~= d.pat and r.ImGui_MenuItem(ctx, "Copy " .. cur .. " (playing) to " .. lbl) then
      M.steps_write(slot, d, "copy pattern " .. cur .. " to " .. lbl, nil, 10 + p)
    end
    if r.ImGui_MenuItem(ctx, "Clear pattern " .. lbl) then
      M.steps_write(slot, d, "clear pattern " .. lbl, nil, 20 + p)
    end
    r.ImGui_EndPopup(ctx)
  end
  hx = hx + 4
  local chain = d.chain or {}
  local ctxt = #chain > 0 and "" or nil
  if ctxt then for c = 1, #chain do ctxt = ctxt .. string.char(65 + chain[c]) end end
  if key("##stchain", ctxt and ("CH " .. ctxt) or "CHAIN", #chain > 0, hx, hy, ctxt and math.max(44, 26 + #chain * 8) or 44, 14,
    "Chain: patterns one after the other, a round of the longest row each (A A A B ...)\nClick: set it up") then
    S.stchain = {}
    for c = 1, 8 do S.stchain[c] = chain[c] end
    r.ImGui_OpenPopup(ctx, "##stchainpop")
  end
  hx = hx + (ctxt and math.max(44, 26 + #chain * 8) or 44) + 6
  if r.ImGui_BeginPopup(ctx, "##stchainpop") then
    r.ImGui_Text(ctx, "Chain: the patterns in turn")
    r.ImGui_TextDisabled(ctx, "a round of the longest row each; empty ends the chain")
    local sc = S.stchain or {}
    for c = 1, 8 do
      r.ImGui_SetNextItemWidth(ctx, 44)
      local ch, v = r.ImGui_Combo(ctx, "##stch" .. c, (sc[c] or -1) + 1, "-\0A\0B\0C\0D\0")
      if ch then sc[c] = v > 0 and v - 1 or nil end
      if c < 8 then r.ImGui_SameLine(ctx) end
    end
    S.stchain = sc
    if r.ImGui_Button(ctx, "Play the chain") then
      local list = {}
      for c = 1, 8 do if sc[c] then list[#list + 1] = sc[c] else break end end
      d.chain = list
      changed(#list > 0 and "chain" or "chain off")
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Off") then
      d.chain = {}
      changed("chain off")
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
  hx = hx + 4
  if key("##strender", "> MIDI", false, hx, hy, 50, 14,
    "The pattern as a MIDI item on this track, once round (at the time selection, else the edit cursor)\nBit Step Seq is switched off afterwards, so the notes do not play twice") then
    local dd = d
    H.later(function() M.steps_render(tr, i, dd) end)
  end
  hx = hx + 56
  -- REC: what you play (and the pads you click in the panel) goes into the steps while it plays
  if haspar then
    S.strec, S.strect = S.strec or {}, S.strect or {}
    local tim = r.GetExtState("TK Bit Devices", "seq_rec_timing") == "1"
    local ron = S.strec[slot]
    if key("##strec", "REC", ron, hx, hy, 30, 14, (ron and "Recording: click to stop" or "Record: while it plays, the notes you play go into the steps")
      .. "\n(the notes must reach this device: record arm the track, monitoring on; or the pads' > keys of the Drum Machine)"
      .. "\nA note without a row gets one. Right-click: " .. (tim and "keep to the grid (now: with your timing)" or "keep your timing (now: on the grid)"),
      0xE0402FFF) then
      ron = not ron or nil
      S.strec[slot], S.strect[slot] = ron, ron and r.GetTrackGUID(tr) or nil
      -- (a point at the start too: undo goes back to the steps as they were, whatever made the point before)
      r.Undo_OnStateChangeEx2(0, ron and "Devices: steps recording on" or "Devices: steps recorded", 2, -1)
    end
    if r.ImGui_IsItemClicked(ctx, 1) then
      tim = not tim
      r.SetExtState("TK Bit Devices", "seq_rec_timing", tim and "1" or "0", true)
    end
    r.gmem_write(b + 3, ron and (tim and 2 or 1) or 0)
    hx = hx + 34
  end
  -- FILL: held = on (steps with the FILL condition play, "not FILL" ones rest), Shift-click = stays
  -- on; its parameter (Fill) does the same, for a MIDI controller (learn it)
  S.stfill, S.stfillon, S.stfillw = S.stfill or {}, S.stfillon or {}, S.stfillw or {}
  local _, fpn = r.TrackFX_GetParamName(tr, i, 33)  -- (an older Step Seq has Wet there: by name)
  local fpar = fpn == "Fill" and r.TrackFX_GetParam(tr, i, 33) >= 0.5
  key("##stfill", "FILL", S.stfillon[guid] or fpar, hx, hy, 32, 14,
    "FILL: hold it down, and the steps with the FILL condition play (\"not FILL\" steps rest)\n" ..
    "Shift-click: stays on until clicked again. The device's Fill parameter does the same (MIDI learn it)", 0xE8C547FF)
  if r.ImGui_IsItemActivated(ctx) then
    if H.mods() then S.stfill[guid] = not S.stfill[guid]; S.stfillsh = true else S.stfillsh = false end
  end
  local fon = S.stfill[guid] or (r.ImGui_IsItemActive(ctx) and not S.stfillsh) or false
  S.stfillon[guid] = fon
  if S.stfillw[slot] ~= fon then S.stfillw[slot] = fon; r.gmem_write(b + 2, fon and 1 or 0) end
  hx = hx + 36
  -- the rows' end: EDIT (shift, flip, dice, Euclid) or MIX (level, timing, swing)
  local page = S.strp and S.strp[guid] or "edit"
  if key("##stpage", "MIX", page == "mix", hx, hy, 28, 14,
    "The rows' end: MIX (lit) shows each row's level, timing and swing;\nunlit: shift, flip, dice and Euclid") then
    S.strp = S.strp or {}
    page = page == "mix" and "edit" or "mix"
    S.strp[guid] = page
  end
  hx = hx + 30
  do                                              -- KEY: the steps' pitch in tones of the project's key (Bit Key)
    local _, kpn = r.TrackFX_GetParamName(tr, i, 51)  -- (an older Step Seq has no such parameter)
    if kpn == "Follow key" then
      local kf = r.TrackFX_GetParam(tr, i, 51) >= 0.5
      local kl = M.KEY and M.KEY.label(M.KEY.get()) or "?"
      if key("##stkey", "KEY", kf, hx, hy, 28, 14, (kf and "Follow key: a step's PITCH counts tones of the project's key (" .. kl .. ")\nClick: semitones"
        or "PITCH in semitones\nClick: in tones of the project's key (" .. kl .. ")") .. "\nA step at 0 keeps the row's note. The key: Bit Key", 0x4AB0E8FF) then
        M.nset(tr, i, 51, kf and 0 or 1, "step seq follow key")
      end
      hx = hx + 30
    end
  end
  S.sthw = S.sthw or {}
  S.sthw[guid] = hx + 4 - x                       -- (the header's end: M.steps_w keeps the device at least that wide)

  local y0 = y + 22
  local stepx = x + 156
  local mx = r.ImGui_GetMousePos(ctx)
  local mxlen = 16
  for _, rr in ipairs(d.rows) do mxlen = math.max(mxlen, rr.len) end
  for k, row in ipairs(d.rows) do
    local ry = y0 + (k - 1) * rowh
    local col = ST_COLS[(k - 1) % #ST_COLS + 1]
    local cy = ry + (rowh - 14) / 2
    -- S M
    if key("##sts" .. k, "S", row.solo, x + 6, cy, 16, 14, "Solo this row", 0xE8C547FF) then row.solo = not row.solo; changed("solo") end
    if key("##stm" .. k, "M", row.mute, x + 24, cy, 16, 14, "Mute this row", 0xE8822FFF) then row.mute = not row.mute; changed("mute") end
    -- the note (a pad's name); drag up / down: another note, right-click: a menu
    local lname = pads and pads[row.note] or H.note(row.note)
    local lhov = drag_num("##stn" .. k, x + 44, cy, 58, 14, row.note, 0, 127, 6, function(v) row.note = v end,
      "Note " .. H.note(row.note) .. (pads and pads[row.note] and (" (" .. pads[row.note] .. ")") or "") .. "\nRight-click: pads, clear, remove")
    if r.ImGui_IsItemClicked(ctx, 1) then S.strow = k; r.ImGui_OpenPopup(ctx, "##strowmenu") end
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 46, cy + 1, lhov and C.text or col, H.fit(lname, 56))
    -- the rate: click = the next, right-click = the one before
    r.ImGui_SetCursorScreenPos(ctx, x + 104, cy)
    if r.ImGui_InvisibleButton(ctx, "##str" .. k, 28, 14) then row.rate = (row.rate + 1) % 8; changed("rate") end
    local rh = r.ImGui_IsItemHovered(ctx)
    if r.ImGui_IsItemClicked(ctx, 1) then row.rate = (row.rate + 7) % 8; changed("rate") end
    if rh then r.ImGui_SetTooltip(ctx, "Rate " .. ST_RATES[row.rate] .. "\nClick: faster / slower in turn, right-click: back") end
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + 106, cy + 2, rh and C.text or col, ST_RATES[row.rate] or "?")
    -- the length
    local lh = drag_num("##stl" .. k, x + 134, cy, 20, 14, row.len, 1, ST_MAX, 6, function(v) row.len = v end,
      "Length: " .. row.len .. " steps (rows of different lengths run against each other)")
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 136, cy + 1, lh and C.text or col, tostring(row.len))
    -- the steps: click = on / off, drag along = the same for the next ones, wheel = what the
    -- header's mode says (velocity, chance, ratchet)
    local play = math.floor((r.gmem_read(b + 16 + (k - 1)) or -1) + 0.5)
    local ehits = math.min(row.len, math.floor(r.TrackFX_GetParam(tr, i, 1 + (k - 1) * 2) + 0.5))
    local epat = ehits > 0 and M.euclid(ehits, row.len, math.floor(r.TrackFX_GetParam(tr, i, 2 + (k - 1) * 2) + 0.5))
    local cw = cs + 2
    local cx0, cy0 = stepx, ry + (rowh - cs) / 2
    r.ImGui_SetCursorScreenPos(ctx, cx0, cy0)
    r.ImGui_InvisibleButton(ctx, "##stc" .. k, math.max(1, row.len * cw), cs)
    local chov, cact = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    local under = math.floor((mx - cx0) / cw)
    if under < 0 or under >= row.len then under = nil end
    if r.ImGui_IsItemActivated(ctx) and under then
      local v = row.steps[under] > 0 and 0 or 100
      S.stpaint = { k = k, v = v }
      row.steps[under] = v
      M.steps_write(slot, d)
    end
    if cact and S.stpaint and S.stpaint.k == k and under and ((row.steps[under] > 0) ~= (S.stpaint.v > 0)) then
      row.steps[under] = S.stpaint.v
      M.steps_write(slot, d)
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.stpaint then
      S.stundo = { b = b, ver = d.ver, desc = "steps" }
      S.stpaint = nil
    end
    if chov and under then
      local wl = r.ImGui_GetMouseWheel(ctx)
      -- (every step that plays: with Euclid on, its hits; a hit keeps its velocity in the step
      -- drawn there, 100 when none was)
      local plays = row.steps[under] > 0 or (epat and epat[under])
      if wl and wl ~= 0 and plays then
        local up = wl > 0
        if mode == "chance" then
          row.skip[under] = H.clamp((row.skip[under] or 0) + (up and -0.1 or 0.1), 0, 0.9)
          row.skip[under] = math.floor(row.skip[under] * 10 + 0.5) / 10
        elseif mode == "ratch" then
          row.rat[under] = H.clamp((row.rat[under] or 0) + (up and 1 or -1), 0, 3)
        elseif mode == "cond" then
          row.cond[under] = ((row.cond[under] or 0) + (up and 1 or -1)) % 14
        elseif mode == "gate" then              -- (0 is 50 %: it sits between 40 and 60)
          local g = row.gate[under] or 0
          local p = g == 0 and 5 or g
          p = H.clamp(p + (up and 1 or -1), 1, 13)
          row.gate[under] = p == 5 and 0 or p
        elseif mode == "pitch" then
          row.pitch[under] = H.clamp((row.pitch[under] or 0) + (up and 1 or -1) * (H.mods() and 12 or 1), -48, 48)
          local nn = row.note + row.pitch[under]   -- (stay in MIDI's range)
          if nn < 0 or nn > 127 then row.pitch[under] = H.clamp(nn, 0, 127) - row.note end
        elseif mode == "time" then
          local fine = H.mods()
          row.micro[under] = H.clamp((row.micro[under] or 0) + (up and 1 or -1) * (fine and 1 or 4), -48, 48)
        else
          local fine = H.mods()
          local v0 = row.steps[under] > 0 and row.steps[under] or 100
          row.steps[under] = H.clamp(v0 + (up and 1 or -1) * (fine and 2 or 16), 1, 127)
        end
        M.steps_write(slot, d, mode == "chance" and "chance" or mode == "ratch" and "ratchet" or mode == "cond" and "condition"
          or mode == "gate" and "gate" or mode == "time" and "microtiming" or mode == "pitch" and "pitch" or "velocity")
        if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
      end
      local v = row.steps[under]
      if epat then v = epat[under] and (v > 0 and v or 100) or 0 end
      local mcu = row.micro[under] or 0
      r.ImGui_SetTooltip(ctx, ("Step %d%s\nClick: on / off (drag along for more), wheel: %s"):format(under + 1,
        v > 0 and ("  velocity %d, chance %d %%, %d hit%s, %s\ngate %s, timing %s"):format(math.floor(v), math.floor((1 - (row.skip[under] or 0)) * 100 + 0.5),
          1 + (row.rat[under] or 0), (row.rat[under] or 0) > 0 and "s" or "", ST_COND[row.cond[under] or 0] or "always",
          M.st_gname(row.gate[under] or 0), mcu == 0 and "on the grid" or ("%+d %% of a step"):format(math.floor(mcu * 100 / 96 + (mcu > 0 and 0.5 or -0.5)))) or "",
        mode == "chance" and "chance" or mode == "ratch" and "ratchet" or mode == "cond" and "condition"
          or mode == "gate" and "gate" or mode == "time" and "microtiming (Shift: fine)" or mode == "pitch" and "pitch (Shift: an octave)" or "velocity")
        .. (((row.pitch or {})[under] or 0) ~= 0 and ("\nplays %s (%+d)"):format(H.note(H.clamp(row.note + row.pitch[under], 0, 127)), row.pitch[under]) or ""))
    end
    for s = 0, row.len - 1 do
      local px = cx0 + s * cw
      local v = row.steps[s]
      if epat then v = epat[s] and (v > 0 and v or 100) or 0 end
      local here = s == play
      if v > 0 then
        r.ImGui_DrawList_AddRectFilled(dl, px, cy0, px + cs, cy0 + cs, here and 0xFFFFFF60 or ((col & 0xFFFFFF00) | 0x48), 2)
        if mode == "gate" then
          -- (GATE lit: the note's length as a fill from the left; tied over more steps: a bar on)
          local gl = M.st_glen(row.gate[s] or 0)
          r.ImGui_DrawList_AddRectFilled(dl, px, cy0, px + cs * math.min(1, gl), cy0 + cs, here and 0xFFFFFFFF or col, 2)
          if gl > 1 then
            local ty = cy0 + cs / 2
            r.ImGui_DrawList_AddRectFilled(dl, px + cs, ty - 1.5, px + cs + (gl - 1) * cw, ty + 1.5, col, 1)
          end
        else
          -- (the velocity as a fill from the bottom: a full step plays at 127)
          local fy = cy0 + cs - cs * math.max(0.15, v / 127)
          r.ImGui_DrawList_AddRectFilled(dl, px, fy, px + cs, cy0 + cs, here and 0xFFFFFFFF or col, 2)
        end
        local sk = row.skip[s] or 0
        if sk > 0 then                           -- (sometimes: a dark inner square, bigger the rarer)
          local m = cs * (0.5 - 0.42 * sk)
          r.ImGui_DrawList_AddRectFilled(dl, px + m, cy0 + m, px + cs - m, cy0 + cs - m, 0x161616E0, 1)
        end
        local cdn = row.cond[s] or 0
        if cdn > 0 then                          -- (a condition: a corner mark, yellow for FILL / not FILL)
          r.ImGui_DrawList_AddTriangleFilled(dl, px + cs - 6, cy0, px + cs, cy0, px + cs, cy0 + 6,
            here and 0x161616FF or (cdn >= 12 and 0xE8C547FF or 0xFFFFFFE0))
        end
        local pt = (row.pitch or {})[s] or 0
        if mode == "pitch" and cs >= 12 then    -- (PITCH lit: the semitones in the step)
          local t = pt == 0 and "0" or ("%+d"):format(pt)
          local tw = r.ImGui_CalcTextSize(ctx, t) * 9 / 11
          r.ImGui_DrawList_AddRectFilled(dl, px + 1, cy0 + cs / 2 - 5, px + cs - 1, cy0 + cs / 2 + 5, 0x101010C0, 2)
          r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, px + (cs - tw) / 2, cy0 + cs / 2 - 5.5, pt == 0 and 0x9A9A9AFF or 0xFFFFFFFF, t)
        elseif pt ~= 0 then                      -- (a pitch: a mark at the top, up or down)
          local mx2 = px + cs / 2
          if pt > 0 then r.ImGui_DrawList_AddTriangleFilled(dl, mx2 - 3, cy0 + 4, mx2 + 3, cy0 + 4, mx2, cy0 + 1, 0x161616FF)
          else r.ImGui_DrawList_AddTriangleFilled(dl, mx2 - 3, cy0 + 1, mx2 + 3, cy0 + 1, mx2, cy0 + 4, 0x161616FF) end
        end
        local mc = row.micro[s] or 0
        if mc ~= 0 or mode == "time" then        -- (microtiming: where the step falls; full height while TIME is lit)
          local lx = px + cs / 2 + mc / 96 * cw
          local tall = mode == "time"
          r.ImGui_DrawList_AddLine(dl, lx, tall and cy0 + 1 or cy0 + cs - 4, lx, cy0 + cs - 1, 0x161616FF, tall and 2 or 2.5)
        end
        local rt = row.rat[s] or 0
        for j = 1, rt do                         -- (ratchet: the hits as dividers)
          local lx = px + cs * j / (rt + 1)
          r.ImGui_DrawList_AddLine(dl, lx, cy0 + 2, lx, cy0 + cs - 2, 0x161616FF, 1.5)
        end
      else
        r.ImGui_DrawList_AddRectFilled(dl, px, cy0, px + cs, cy0 + cs, 0x161616FF, 2)
        r.ImGui_DrawList_AddRect(dl, px, cy0, px + cs, cy0 + cs, here and 0xFFFFFFFF or ((col & 0xFFFFFF00) | 0x70), 2, 0, 1)
      end
      if s % 4 == 0 and s > 0 then r.ImGui_DrawList_AddLine(dl, px - 1.5, cy0 + cs + 1, px - 1.5, cy0 + cs + 2, 0x505050FF, 1) end
    end
    -- the level (velocity scaled), the timing offset, shift left / right, Flip, dice
    local rx = stepx + mxlen * cw + 6
    if page == "mix" then
    local lv = math.floor(row.level * 100 + 0.5)
    if haspar then
      D.pfield(tr, i, 34 + k, "##stv" .. k, dl, rx + 6, cy, 40, 14, lv .. " %", function()
        return "Level: the steps' velocity times " .. lv .. " %" end, 1, col)
      r.ImGui_DrawList_AddRectFilled(dl, rx, cy + 1, rx + 3, cy + 13, 0x2A2A2AFF)
      r.ImGui_DrawList_AddRectFilled(dl, rx, cy + 13 - 12 * row.level, rx + 3, cy + 13, col)
    else
    local lvh = drag_num("##stv" .. k, rx, cy, 50, 14, lv, 0, 100, 2, function(v) row.level = v / 100 end,
      "Level: the steps' velocity times " .. lv .. " %")
    r.ImGui_DrawList_AddRectFilled(dl, rx, cy + 1, rx + 3, cy + 13, 0x2A2A2AFF)
    r.ImGui_DrawList_AddRectFilled(dl, rx, cy + 13 - 12 * row.level, rx + 3, cy + 13, col)
    r.ImGui_DrawList_AddTextEx(dl, font, 11, rx + 7, cy + 1, lvh and C.text or col, lv .. " %")
    end
    local ov = math.floor((row.off or 0) * 100 + 0.5)
    local oh = drag_num("##sto" .. k, rx + 54, cy, 58, 14, ov, -50, 50, 3, function(v) row.off = v / 100 end,
      "Timing: the row " .. (ov >= 0 and "later" or "earlier") .. " by " .. math.abs(ov) .. " % of a step")
    r.ImGui_DrawList_AddLine(dl, rx + 56, cy + 7 - 6 * ov / 50, rx + 56, cy + 7, ov ~= 0 and col or 0x505050FF, 2)
    r.ImGui_DrawList_AddTextEx(dl, font, 11, rx + 60, cy + 1, oh and C.text or (ov ~= 0 and col or 0x808080FF), ("%+d %%"):format(ov))
    -- the row's own swing (G: the header's); right-click: back to G
    local own = (row.sw or 0) >= 0.5
    local rsv = own and math.floor((row.sw - 1) * 100 + 0.5) or -1
    local rsh = drag_num("##stsw" .. k, rx + 116, cy, 54, 14, rsv, -1, 75, 2, function(v) row.sw = v < 0 and 0 or 1 + v / 100 end,
      own and ("Swing for this row: " .. rsv .. " % (right-click: follow the header's SWING)")
        or "Swing: this row follows the header's SWING (G)\nDrag up for its own (a swung hat over a straight kick)")
    if r.ImGui_IsItemClicked(ctx, 1) and own then row.sw = 0; changed("row swing") end
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, rx + 118, cy + 3, C.dim, "SW")
    r.ImGui_DrawList_AddTextEx(dl, font, 11, rx + 134, cy + 1, rsh and C.text or (own and col or 0x808080FF), own and (rsv .. " %") or "G")
    local hu = row.hum or 0
    local huh = drag_num("##sth" .. k, rx + 174, cy, 40, 14, hu, 0, 100, 2, function(v) row.hum = v end,
      "Humanize: " .. hu .. " % (each step a little early or late, up to 20 ms, and louder or softer)")
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, rx + 174, cy + 3, C.dim, "HU")
    r.ImGui_DrawList_AddTextEx(dl, font, 11, rx + 189, cy + 1, huh and C.text or (hu > 0 and col or 0x808080FF), hu .. "%")
    else
    local bx2 = rx
    local function remap(f)                      -- (every lane of step s to step f(s))
      for _, ln in ipairs(M.ST_LANES) do
        local src, t = row[ln], {}
        for s = 0, row.len - 1 do t[f(s)] = src[s] end
        for s = 0, row.len - 1 do src[s] = t[s] or 0 end
      end
    end
    if key("##stl<" .. k, "<", false, bx2, cy, 18, 14, "Shift the row a step left") then remap(function(s2) return (s2 - 1) % row.len end); changed("shift") end
    if key("##stl>" .. k, ">", false, bx2 + 20, cy, 18, 14, "Shift the row a step right") then remap(function(s2) return (s2 + 1) % row.len end); changed("shift") end
    if key("##stf" .. k, "Flip", false, bx2 + 40, cy, 30, 14, "Flip: the row backwards") then
      remap(function(s2) return row.len - 1 - s2 end)
      changed("flip")
    end
    local dhit = key("##std" .. k, "", false, bx2 + 72, cy, 18, 14, "Dice: a new random row (about a third of the steps on)")
    do                                           -- (a die: its outline and five pips)
      local dx, dy, dc = bx2 + 81, cy + 7, r.ImGui_IsItemHovered(ctx) and C.text or col
      r.ImGui_DrawList_AddRect(dl, dx - 5.5, dy - 5.5, dx + 5.5, dy + 5.5, dc, 2, 0, 1.2)
      for _, pp in ipairs({ { -2.8, -2.8 }, { 2.8, -2.8 }, { 0, 0 }, { -2.8, 2.8 }, { 2.8, 2.8 } }) do
        r.ImGui_DrawList_AddCircleFilled(dl, dx + pp[1], dy + pp[2], 1.1, dc, 6)
      end
    end
    if dhit then
      for s = 0, row.len - 1 do
        row.steps[s] = math.random() < 0.33 and math.random(60, 127) or 0
        row.skip[s], row.rat[s], row.cond[s], row.gate[s], row.micro[s], row.pitch[s] = 0, 0, 0, 0, 0, 0
      end
      changed("dice")
    end
    -- Euclid: hits spread evenly over the row and its turn, two knobs that are real parameters
    -- (modulate them, automate them; 0 hits = the steps you drew)
    local eph, ept = 1 + (k - 1) * 2, 2 + (k - 1) * 2
    local ehv = math.floor(r.TrackFX_GetParam(tr, i, eph) + 0.5)
    local etv = math.floor(r.TrackFX_GetParam(tr, i, ept) + 0.5)
    D.pfield(tr, i, eph, "##steh" .. k, dl, bx2 + 94, cy, 28, 14, ehv > 0 and ("E " .. math.min(ehv, row.len)) or "E -",
      function()
        return ehv > 0 and ("Euclid: %d hits over %d steps"):format(math.min(ehv, row.len), row.len)
          or "Euclid off: the row plays the steps you drew\nDrag up: hits spread over the row as evenly as they go"
      end, 0, ehv > 0 and col or 0x707070FF)
    D.pfield(tr, i, ept, "##stet" .. k, dl, bx2 + 124, cy, 26, 14, "T " .. etv,
      function() return ("Euclid turn: %d (rotates the hits)"):format(etv) end, 0, ehv > 0 and col or 0x707070FF)
    -- the direction: an arrow (a click: the next, right-click: the one before)
    local dr = row.dir or 0
    local drx = bx2 + 156
    if key("##stdir" .. k, "", false, drx, cy, 26, 14, "Direction: " .. (M.ST_DIR[dr] or "forward")
      .. "\nClick: forward, backward, back and forth, random. Right-click: back") then row.dir = (dr + 1) % 4; changed("direction") end
    if r.ImGui_IsItemClicked(ctx, 1) then row.dir = (dr + 3) % 4; changed("direction") end
    do
      local ac = dr > 0 and col or 0x9A9A9AFF
      local ax0, ax1, ay = drx + 6, drx + 20, cy + 7
      if dr == 3 then
        r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, drx + 10, cy + 0.5, ac, "?")
      else
        r.ImGui_DrawList_AddLine(dl, ax0, ay, ax1, ay, ac, 1.4)
        if dr ~= 1 then
          r.ImGui_DrawList_AddLine(dl, ax1, ay, ax1 - 3.5, ay - 3, ac, 1.4)
          r.ImGui_DrawList_AddLine(dl, ax1, ay, ax1 - 3.5, ay + 3, ac, 1.4)
        end
        if dr ~= 0 then
          r.ImGui_DrawList_AddLine(dl, ax0, ay, ax0 + 3.5, ay - 3, ac, 1.4)
          r.ImGui_DrawList_AddLine(dl, ax0, ay, ax0 + 3.5, ay + 3, ac, 1.4)
        end
      end
    end
    end
  end
  -- the row menu (right-click a note): pads, clear, remove
  if r.ImGui_BeginPopup(ctx, "##strowmenu") then
    local row = d.rows[S.strow or 0]
    if row then
      if pads and r.ImGui_BeginMenu(ctx, "Pad") then
        local list = {}
        for nn in pairs(pads) do list[#list + 1] = nn end
        table.sort(list, function(a2, b2) return a2 > b2 end)
        for _, nn in ipairs(list) do
          if r.ImGui_MenuItem(ctx, H.note(nn) .. "  " .. pads[nn], nil, row.note == nn) then row.note = nn; changed("note") end
        end
        r.ImGui_EndMenu(ctx)
      end
      if r.ImGui_MenuItem(ctx, "Copy the row") then    -- (its steps with every lane and its length)
        local cp = { len = row.len }
        for _, ln in ipairs(M.ST_LANES) do
          cp[ln] = {}
          for s = 0, ST_MAX - 1 do cp[ln][s] = row[ln][s] or 0 end
        end
        S.strowclip = cp
      end
      local cp = S.strowclip
      if r.ImGui_MenuItem(ctx, "Paste into this row", nil, false, cp ~= nil) and cp then
        row.len = cp.len
        for _, ln in ipairs(M.ST_LANES) do
          for s = 0, ST_MAX - 1 do row[ln][s] = cp[ln][s] or 0 end
        end
        changed("paste row")
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Clear the row") then
        for _, ln in ipairs(M.ST_LANES) do
          for s = 0, ST_MAX - 1 do row[ln][s] = 0 end
        end
        changed("clear row")
      end
      if r.ImGui_MenuItem(ctx, "Remove the row") then
        if haspar then
          for rr = S.strow, ST_ROWS do
            r.TrackFX_SetParam(tr, i, 34 + rr, rr < ST_ROWS and r.TrackFX_GetParam(tr, i, 35 + rr) or 100)
          end
        end
        for rr = S.strow, ST_ROWS - 1 do
          for e = 1, 2 do
            r.TrackFX_SetParam(tr, i, e + (rr - 1) * 2, rr < ST_ROWS and r.TrackFX_GetParam(tr, i, e + rr * 2) or 0)
          end
        end
        r.TrackFX_SetParam(tr, i, 1 + (ST_ROWS - 1) * 2, 0); r.TrackFX_SetParam(tr, i, 2 + (ST_ROWS - 1) * 2, 0)
        table.remove(d.rows, S.strow)
        changed("remove row")
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  if not r.TrackFX_GetEnabled(tr, i) then      -- (switched off, as "> MIDI" leaves it: say so, over the rows)
    local t = "OFF: nothing plays - switch it on (power key)"
    local tw = r.ImGui_CalcTextSize(ctx, t)
    local ox, oy = x + 156, y + h - 22
    r.ImGui_DrawList_AddRectFilled(dl, ox - 4, oy - 2, ox + tw + 6, oy + 15, 0x141414F0, 3)
    r.ImGui_DrawList_AddRect(dl, ox - 4, oy - 2, ox + tw + 6, oy + 15, C.value, 3, 0, 1)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, ox, oy, C.value, t)
  end
end

---------------------------------------------------------------- Bit Note Echo / Bit Arpeggiator
-- Bitwig's two note devices, drawn after the user's Bitwig screenshots. Every value is a real
-- parameter of the JSFX, so the boxes route, learn and show modulation as every other one.
M.ECHOW, M.ARPW = 300, 440
S.ndk = {}
-- "echo", "arp" or false: which of the two a plug-in is (by its original name, cached)
function M.devkind(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return false end
  local c = S.ndk[g]
  if c == nil then
    local ok, on = r.TrackFX_GetNamedConfigParm(tr, i, "original_name")
    local ok2, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    on, id = ok and on or "", ok2 and id or ""
    c = (on:sub(-16) == "TK Bit Note Echo" or id:find("TK Bit Note Echo.jsfx", 1, true)) and "echo"
      or (on:sub(-18) == "TK Bit Arpeggiator" or id:find("TK Bit Arpeggiator.jsfx", 1, true)) and "arp"
      or (on:sub(-17) == "TK Bit Multi-note" or id:find("TK Bit Multi-note.jsfx", 1, true)) and "multi"
      or (on:sub(-12) == "TK Bit Strum" or id:find("TK Bit Strum.jsfx", 1, true)) and "strum"
      or (on:sub(-17) == "TK Bit Note Latch" or id:find("TK Bit Note Latch.jsfx", 1, true)) and "latch"
      or (on:sub(-18) == "TK Bit Note Length" or id:find("TK Bit Note Length.jsfx", 1, true)) and "length"
      or (on:sub(-17) == "TK Bit Compressor" or id:find("TK Bit Compressor.jsfx", 1, true)) and "comp"
      or (on:sub(-14) == "TK Bit Limiter" or id:find("TK Bit Limiter.jsfx", 1, true)) and "lim" or false
    S.ndk[g] = c
  end
  return c
end
local NOTEFX = { echo = { "notecho", "TK Bit Note Echo", "Echo", "Note Echo" }, arp = { "arp", "TK Bit Arpeggiator", "Arpeggiator", "Arpeggiator" },
  multi = { "multinote", "TK Bit Multi-note", "Multi-note", "Multi-note" }, strum = { "strum", "TK Bit Strum", "Strum", "Strum" },
  latch = { "notelatch", "TK Bit Note Latch", "Note Latch", "Note Latch" },
  length = { "notelength", "TK Bit Note Length", "Note Length", "Note Length" },
  comp = { "comp", "TK Bit Compressor", "Compressor", "Compressor" }, lim = { "lim", "TK Bit Limiter", "Peak Limiter", "Limiter" } }
function M.add_notefx(tr, pos, kind)
  local nf = NOTEFX[kind]
  local file = nf[2]
  if not M.install(nf[1]) then H.say("could not write " .. file .. ".jsfx"); return end
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/" .. file .. ".jsfx", false, -1000 - pos)
  if fi < 0 then fi = r.TrackFX_AddByName(tr, "JS:" .. file, false, -1000 - pos) end
  if fi >= 0 then
    M.links_fix(tr, snap)
    r.TrackFX_SetNamedConfigParm(tr, fi, "renamed_name", nf[3])
    r.TrackFX_Show(tr, fi, 2)
    S.guid = r.TrackFX_GetFXGUID(tr, fi)
  else
    H.say("could not add " .. file)
  end
  r.Undo_EndBlock2(0, "Devices: add " .. nf[4], -1)
  F.scan(tr, true)
end
-- a parameter's value as a number
local function pv(tr, i, p) return r.TrackFX_GetParam(tr, i, p) end
-- a value box as Bitwig draws them (grey, the value at the right); the parameter's own box
function D.nbox(tr, i, p, id, dl, x, y, w, h, txt, tip, reset, col)
  D.pfield(tr, i, p, id, dl, x, y, w, h, txt, tip, reset, col or 0x262626FF, "r", S.nboxbg or 0x787878FF)
end
-- a parameter switched by a click (a toggle, or the next value), one undo step
function M.nset(tr, i, p, v, desc)
  r.Undo_BeginBlock2(0)
  r.TrackFX_SetParam(tr, i, p, v)
  r.Undo_EndBlock2(0, "Devices: " .. desc, -1)
end
-- a click area; returns clicked, hovered
function D.nhit(id, x, y, w, h, tip)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local hit = r.ImGui_InvisibleButton(ctx, id, math.max(1, w), math.max(1, h))
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov and tip then r.ImGui_SetTooltip(ctx, tip) end
  return hit, hov
end
-- small icons
function U.i_note(dl, x, y, col, s)                 -- (a quaver: head, stem, flag)
  s = s or 1
  r.ImGui_DrawList_AddCircleFilled(dl, x + 3 * s, y + 9 * s, 2.6 * s, col, 10)
  r.ImGui_DrawList_AddLine(dl, x + 5.3 * s, y + 9 * s, x + 5.3 * s, y + 1 * s, col, 1.3)
  r.ImGui_DrawList_AddLine(dl, x + 5.3 * s, y + 1 * s, x + 8.5 * s, y + 4 * s, col, 1.3)
end
function U.i_dice(dl, cx, cy, col)
  r.ImGui_DrawList_AddRect(dl, cx - 5, cy - 5, cx + 5, cy + 5, col, 2, 0, 1.2)
  for _, pp in ipairs({ { -2.4, -2.4 }, { 2.4, -2.4 }, { 0, 0 }, { -2.4, 2.4 }, { 2.4, 2.4 } }) do
    r.ImGui_DrawList_AddCircleFilled(dl, cx + pp[1], cy + pp[2], 0.9, col, 6)
  end
end
function U.i_lr(dl, cx, cy, col)                    -- (a double arrow)
  r.ImGui_DrawList_AddLine(dl, cx - 6, cy, cx + 6, cy, col, 1.2)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - 7, cy, cx - 3.5, cy - 3, cx - 3.5, cy + 3, col)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + 7, cy, cx + 3.5, cy - 3, cx + 3.5, cy + 3, col)
end
function U.i_pulse(dl, cx, cy, col)                 -- (a gate: a pulse)
  r.ImGui_DrawList_AddPolyline(dl, r.new_array({ cx - 7, cy + 4, cx - 4, cy + 4, cx - 4, cy - 4, cx + 4, cy - 4, cx + 4, cy + 4,
    cx + 7, cy + 4 }), col, 0, 1.2)
end
function U.i_loop(dl, cx, cy, col)                  -- (round and round: endless)
  r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 4, cx + 6, cy + 4, col, 4, 0, 1.3)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + 1, cy - 7, cx + 1, cy - 1, cx + 4.5, cy - 4, col)
end
function U.i_le(dl, x, cy, col)                     -- (at most: < over a line)
  r.ImGui_DrawList_AddLine(dl, x + 6, cy - 5, x, cy - 2, col, 1.2)
  r.ImGui_DrawList_AddLine(dl, x, cy - 2, x + 6, cy + 1, col, 1.2)
  r.ImGui_DrawList_AddLine(dl, x, cy + 4, x + 6, cy + 4, col, 1.2)
end
function U.i_keys(dl, x, y, col)                    -- (a little keyboard)
  for k = 0, 3 do r.ImGui_DrawList_AddRectFilled(dl, x + k * 4, y, x + k * 4 + 3, y + 10, col) end
  for _, k in ipairs({ 2.5, 6.5 }) do r.ImGui_DrawList_AddRectFilled(dl, x + k, y, x + k + 2, y + 6, 0x161616FF) end
end
function U.i_swing(dl, cx, cy, col)                 -- (shuffle: two notes, the second later)
  r.ImGui_DrawList_AddLine(dl, cx - 6, cy + 3, cx + 6, cy + 3, col, 1.2)
  r.ImGui_DrawList_AddLine(dl, cx - 6, cy - 1, cx - 1, cy - 1, col, 1.2)
  r.ImGui_DrawList_AddLine(dl, cx + 1, cy - 5, cx + 6, cy - 5, col, 1.2)
end
-- the Arpeggiator's mode as a small line (its order)
local ARP_MODES = { [0] = "Up", "Down", "Up/Down", "Down/Up", "As played", "Random", "Chord", "Converge" }
function U.i_arp(dl, x, y, m, col)
  local pts = m == 0 and { 0, 9, 4, 6, 8, 3, 12, 0 } or m == 1 and { 0, 0, 4, 3, 8, 6, 12, 9 }
    or m == 2 and { 0, 9, 4, 3, 8, 3, 12, 9 } or m == 3 and { 0, 0, 4, 6, 8, 6, 12, 0 }
    or m == 4 and { 0, 5, 4, 1, 8, 8, 12, 3 } or m == 5 and { 0, 3, 4, 8, 8, 0, 12, 6 }
    or m == 7 and { 0, 9, 4, 0, 8, 6, 12, 3 } or nil
  if m == 6 then                                   -- (a chord: three notes at once)
    for k = 0, 2 do r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + k * 3.5, x + 10, y + k * 3.5 + 2, col) end
    return
  end
  for k = 0, 3 do
    local px, py = x + pts[k * 2 + 1], y + pts[k * 2 + 2]
    r.ImGui_DrawList_AddRectFilled(dl, px, py, px + 3, py + 2, col)
    if k > 0 then
      r.ImGui_DrawList_AddLine(dl, x + pts[k * 2 - 1] + 1.5, y + pts[k * 2] + 1, px + 1.5, py + 1, (col & 0xFFFFFF00) | 0x80, 1)
    end
  end
end

---------------------------------------------------------------- Note Echo
-- the notes the Echo sent, as a ring of 30 steps a second: per step the highest velocity of the
-- notes started in it (0: none) and whether notes sounded; h.any: one still in view
function M.ehist(key, cnt, vel, snd, n)
  S.ehs = S.ehs or {}
  local h = S.ehs[key]
  if not h or h.n ~= n then
    h = { n = n, i = 0, t = 0, c = cnt, v = {}, s = {}, any = false, last = -1e9 }
    for k = 0, n - 1 do h.v[k], h.s[k] = 0, false end
    S.ehs[key] = h
  end
  local now = r.time_precise()
  local steps = h.t == 0 and 1 or math.min(n, math.floor((now - h.t) * 30))
  local nv = cnt ~= h.c and (vel > 0 and vel or 90) or 0
  h.c = cnt
  if steps > 0 then
    for k = 1, steps do h.i = (h.i + 1) % n; h.v[h.i], h.s[h.i] = k == steps and nv or 0, snd end
    h.t = h.t == 0 and now or h.t + steps / 30
    if now - h.t > 1 then h.t = now end
  else
    h.v[h.i] = math.max(h.v[h.i], nv)
    h.s[h.i] = h.s[h.i] or snd
  end
  if nv > 0 or snd then h.last = now end
  h.any = now - h.last < n / 30
  return h
end
-- params: 0 time, 1 grid, 2 velocity, 3 echoes, 4 endless, 5 delay stretch, 6 delay random,
-- 7 length, 8 velocity step, 9 pitch step, 10 min, 11 max, 12 polyphony, 13 mono, 14 kill, 15 active
local ECHO_GRID = { [0] = 4, 8, 16, 32 }
function D.echo_body(tr, i, guid, x, y, w, h, dl)
  if not S.echo_inst then S.echo_inst = true; M.install("notecho") end
  local LBL, LBLB = 0x9A9A9AFF, 0xC8C8C8FF
  local tn, td = math.floor(pv(tr, i, 0) + 0.5), ECHO_GRID[math.floor(pv(tr, i, 1) + 0.5)] or 16
  local vel, ech, inf = pv(tr, i, 2), math.floor(pv(tr, i, 3) + 0.5), pv(tr, i, 4) >= 0.5
  local dsh, drn, gln = pv(tr, i, 5), pv(tr, i, 6), pv(tr, i, 7)
  local vst, pst = math.floor(pv(tr, i, 8) + 0.5), math.floor(pv(tr, i, 9) + 0.5)
  local nmin, nmax = math.floor(pv(tr, i, 10) + 0.5), math.floor(pv(tr, i, 11) + 0.5)
  local poly, mono, act = math.floor(pv(tr, i, 12) + 0.5), pv(tr, i, 13) >= 0.5, math.floor(pv(tr, i, 15) + 0.5)
  -- live (as Bitwig's): notes went through in the last 1.5 s, so the labels take their colours
  -- and the display shows the notes going by
  local nsent, vsent, sounding = pv(tr, i, 16), pv(tr, i, 17), pv(tr, i, 18) >= 0.5
  S.eact = S.eact or {}
  local ea = S.eact[guid]
  if not ea then ea = { n = nsent, t = 0 }; S.eact[guid] = ea end
  if nsent ~= ea.n or sounding then ea.n = nsent; ea.t = r.time_precise() end
  local live = r.TrackFX_GetEnabled(tr, i)         -- (Bitwig: the colours while the device is on, grey when off)
  local CO, CP, CC, CY = 0xF0701AFF, 0xA864F0FF, 0x1EB4E6FF, 0xF0CE37FF
  local BODY, BOXC, DARK, CELL = live and 0x131313FF or C.dev, live and 0xBBBBBBFF or 0x787878FF,
    live and 0x040404FF or 0x111111FF, live and 0x131313FF or 0x1C1C1CFF
  if live then r.ImGui_DrawList_AddRectFilled(dl, x, y + 1, x + w, y + h - 1, BODY) end
  S.nboxbg = BOXC
  -- the display: the echoes of a note at velocity 100 (time across, height = velocity, a dash
  -- for the pitch); lit while notes echo
  local tx0, ty0, tx1, ty1 = x + 6, y + 6, x + w - 24, y + 36
  local fbm = pv(tr, i, 19) >= 0.5
  for k = 0, 1 do                                   -- x and +: the changes per echo multiply or add up
    local kx, ky = x + w - 19, y + 6 + k * 16
    local add = k == 1
    local kh, khov = D.nhit("##efbm" .. k, kx, ky, 14, 14, add and "+: each echo changes by the same step (velocity, delay stretch, length)"
      or "x: each echo is the one before times a factor (velocity, delay stretch, length)")
    local on = fbm == add
    local kc = on and (live and 0xA846FFFF or 0xC8C8C8FF) or (khov and C.text or 0x5A5A5AFF)
    local cx2, cy2 = kx + 7, ky + 7
    if add then
      r.ImGui_DrawList_AddLine(dl, cx2 - 4, cy2, cx2 + 4, cy2, kc, 2)
      r.ImGui_DrawList_AddLine(dl, cx2, cy2 - 4, cx2, cy2 + 4, kc, 2)
    else
      r.ImGui_DrawList_AddLine(dl, cx2 - 3.5, cy2 - 3.5, cx2 + 3.5, cy2 + 3.5, kc, 2)
      r.ImGui_DrawList_AddLine(dl, cx2 - 3.5, cy2 + 3.5, cx2 + 3.5, cy2 - 3.5, kc, 2)
    end
    if kh and not on then M.nset(tr, i, 19, add and 1 or 0, "echo changes " .. (add and "add" or "multiply")) end
  end
  r.ImGui_DrawList_AddRectFilled(dl, tx0 - 2, ty0 - 2, tx1 + 2, ty1 + 2, 0x262626FF, 3)
  r.ImGui_DrawList_AddRectFilled(dl, tx0, ty0, tx1, ty1, DARK, 2)
  local dh = M.ehist(guid, nsent, vsent, sounding, math.floor((tx1 - tx0 - 4) / 2))
  if dh.any then
    for k = 0, dh.n - 1 do
      local j = (dh.i - (dh.n - 1 - k)) % dh.n
      local cx0 = tx0 + 2 + k * 2
      local v = dh.v[j]
      if v > 0 then r.ImGui_DrawList_AddLine(dl, cx0 + 0.5, ty1 - 3, cx0 + 0.5, ty1 - 3 - (ty1 - ty0 - 6) * v / 127, 0xA846FFFF, 1.2) end
      if dh.s[j] then r.ImGui_DrawList_AddRectFilled(dl, cx0, ty1 - 3, cx0 + 2, ty1 - 1, 0x8E3DD6FF) end
    end
  else
    local n = inf and 16 or math.min(ech, 16)
    local ts, t, g = { 0 }, 0, 1
    for k = 1, n do t = t + g; ts[#ts + 1] = t; g = fbm and math.max(0.05, 1 + dsh / 100 * k) or g * (1 + dsh / 100) end
    local span = t + 1
    for k = 0, n do
      local v = k == 0 and 100 or (fbm and 100 * vel / 100 + (k - 1) * vst or 100 * vel / 100 * math.max(0, (127 + vst) / 127) ^ (k - 1))
      local pn = 60 + k * pst
      if k > 0 and (v < 1 or pn < nmin or pn > nmax) then break end
      local bx = tx0 + 6 + (tx1 - tx0 - 14) * ts[k + 1] / span
      local bh = (ty1 - ty0 - 6) * H.clamp(v / 127, 0.05, 1)
      local col = k == 0 and 0x9A9A9AFF or 0x6A4A2AFF
      r.ImGui_DrawList_AddRectFilled(dl, bx, ty1 - 3 - bh, bx + 3, ty1 - 3, col, 1)
    end
  end
  -- the rows: left time / velocity / echoes, right delay stretch / random / length
  local lx, rx = x + 8, x + 152
  local rh, ry = 17, y + 44
  local function lbl(t, px, py, col) r.ImGui_DrawList_AddTextEx(dl, font, 11, px, py + 3, col or LBL, t) end
  U.i_note(dl, lx + 13, ry + 3, live and C.accent or 0x6A6A6AFF)
  D.pfield(tr, i, 0, "##ent", dl, lx + 30, ry, 30, rh, tn .. " /", function()
    return ("Time: %d / %d (the gap before the first echo)"):format(tn, td) end, (3 - 1) / 31, 0x262626FF, "r", BOXC)
  D.pfield(tr, i, 1, "##end", dl, lx + 60, ry, 24, rh, tostring(td), function()
    return "Time grid: 1/" .. td .. " (drag: 1/4, 1/8, 1/16, 1/32)" end, 2 / 3, 0x262626FF, "l", BOXC)
  do                                               -- (the small dark box: its bar lights while notes echo)
    local mx0 = lx + 88
    r.ImGui_DrawList_AddRectFilled(dl, mx0, ry, mx0 + 44, ry + rh, live and 0x030303FF or 0x111111FF, 2)
    local f = H.clamp(act / math.max(1, math.min(poly, 8)), 0, 1)
    r.ImGui_DrawList_AddRectFilled(dl, mx0 + 13, ry + 2, mx0 + 15, ry + rh - 2, live and C.accent or (f > 0 and 0xC8C8C8FF or 0x565656FF))
  end
  ry = ry + rh + 4
  lbl("Velocity", lx, ry, live and CO)
  D.nbox(tr, i, 2, "##evel", dl, lx + 72, ry, 60, rh, ("%d %%"):format(math.floor(vel + 0.5)), function()
    return "Velocity: the echoes play at " .. math.floor(vel + 0.5) .. " % of the note's velocity" end, 1)
  ry = ry + rh + 4
  lbl("Echoes", lx, ry, live and CO)
  local lh, lhov = D.nhit("##einf", lx + 48, ry, 20, rh, inf and "Endless: echoes until the velocity runs out (max 64)\nClick: a set number"
    or "Click: endless (until the velocity runs out)")
  U.i_loop(dl, lx + 58, ry + rh / 2 + 1, inf and 0x5FB8FFFF or (lhov and C.text or 0x8A8A8AFF))
  if lh then M.nset(tr, i, 4, inf and 0 or 1, "echo endless") end
  D.nbox(tr, i, 3, "##eech", dl, lx + 72, ry, 60, rh, inf and "" or tostring(ech), function()
    return inf and "Endless is on (the loop key)" or ("Echoes: at most " .. ech) end, 2 / 31)
  if inf then
    r.ImGui_DrawList_AddCircle(dl, lx + 116, ry + rh / 2, 3, 0x262626FF, 12, 1.3)   -- (endless: a lying eight)
    r.ImGui_DrawList_AddCircle(dl, lx + 122, ry + rh / 2, 3, 0x262626FF, 12, 1.3)
  else
    U.i_le(dl, lx + 112 - 7 * #tostring(ech), ry + rh / 2, 0x262626FF)
  end
  -- right column
  ry = y + 44
  lbl("Delay", rx, ry, live and CP); U.i_lr(dl, rx + 47, ry + rh / 2, live and CP or 0x9A9A9AFF)
  D.nbox(tr, i, 5, "##esh", dl, rx + 66, ry, w - 6 - rx + x - 66 - 2, rh, ("%.2f %%"):format(dsh), function()
    return "Delay stretch: each gap " .. (dsh >= 0 and "longer" or "shorter") .. " than the one before, by " .. ("%.2f"):format(math.abs(dsh)) .. " %" end, 0.5)
  ry = ry + rh + 4
  lbl("Delay", rx, ry, live and CP); U.i_dice(dl, rx + 47, ry + rh / 2, live and CP or 0x9A9A9AFF)
  D.nbox(tr, i, 6, "##ern", dl, rx + 66, ry, w - 6 - rx + x - 66 - 2, rh, ("±%.2f %%"):format(drn), function()
    return "Delay random: each echo up to " .. ("%.2f"):format(drn) .. " % of the time early or late" end, 0)
  ry = ry + rh + 4
  lbl("Length", rx, ry, live and CP); U.i_pulse(dl, rx + 51, ry + rh / 2, live and CP or 0x9A9A9AFF)
  D.nbox(tr, i, 7, "##egl", dl, rx + 66, ry, w - 6 - rx + x - 66 - 2, rh, ("%.2f %%"):format(gln), function()
    return "Length: each echo " .. (gln >= 0 and "longer" or "shorter") .. " than the one before, by " .. ("%.2f"):format(math.abs(gln)) .. " %" end, 0.5)
  -- the lower half: Polyphony (left), Velocity / Pitch / Min-Max (right)
  local py0, py1 = y + 116, y + h - 4
  if py1 - py0 < 60 then py0 = py1 - 60 end
  local mid = x + 146
  r.ImGui_DrawList_AddRectFilled(dl, x + 2, py0, mid - 2, py1, DARK, 2)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 8, py0 + 6, live and CC or LBLB, "Polyphony")
  D.pfield(tr, i, 12, "##epoly", dl, mid - 44, py0 + 3, 38, rh, tostring(poly), function()
    return "Polyphony: at most " .. poly .. " notes echo at once (the oldest stops)" end, 1, live and CC or LBLB, "r", DARK)
  -- the voices: a cell per note echoing (Bitwig's: 7 wide, 3 apart)
  local cy0, cy1 = py0 + 26, math.max(py0 + 36, py1 - 31)
  local cx0, cx1 = x + 6, mid - 6
  local cells = math.floor((cx1 - cx0 + 3) / 10)
  local lit = math.min(cells, act)
  for k = 0, cells - 1 do
    r.ImGui_DrawList_AddRectFilled(dl, cx0 + k * 10, cy0, cx0 + k * 10 + 7, cy1, k < lit and 0xFFCD1FFF or CELL)
  end
  local by = py1 - 24
  local bw = (mid - 2 - x - 2 - 10) / 2
  local function button(id, bx, txt, on, tip)    -- (Bitwig's: dark grey, a lighter top edge)
    local hit, hov = D.nhit(id, bx, by, bw, 20, tip)
    local top = on and C.accent or (hov and 0x363636FF or 0x2C2C2CFF)
    local bot = on and 0xD85200FF or (hov and 0x2E2E2EFF or 0x252525FF)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, bx, by, bx + bw, by + 20, top, top, bot, bot)
    r.ImGui_DrawList_AddLine(dl, bx + 1, by + 0.5, bx + bw - 1, by + 0.5, on and 0xFF8A3AFF or 0x3A3A3AFF, 1)
    local tw2 = r.ImGui_CalcTextSize(ctx, txt)
    r.ImGui_DrawList_AddTextEx(dl, font, 11, bx + (bw - tw2) / 2, by + 4, on and 0x141414FF or 0xB4B4B4FF, txt)
    return hit
  end
  if button("##emono", x + 6, "Mono", mono, mono and "Mono: a new note stops the echoes before it\nClick: off"
    or "Mono: click so a new note stops the echoes before it") then M.nset(tr, i, 13, mono and 0 or 1, "echo mono") end
  local kh = button("##ekill", x + 10 + bw, "Kill Now", false, "Kill Now: every echo stops at once")
  if kh then M.nset(tr, i, 14, 1, "echo kill") end
  local qx, qw = mid + 8, x + w - 10 - (mid + 8)
  local qy = py0 + 6
  local bxw = 62
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, qx, qy + 3, live and CY or LBLB, "Velocity")
  D.nbox(tr, i, 8, "##evst", dl, qx + qw - bxw, qy, bxw, rh, tostring(vst), function()
    return "Velocity per echo: " .. (vst >= 0 and "+" or "") .. vst .. (fbm and " (added each echo)" or (" (each echo times %.2f)"):format(math.max(0, (127 + vst) / 127))) end, (-15 + 64) / 128)
  qy = qy + rh + 6
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, qx, qy + 3, live and CY or LBLB, "Pitch")
  D.nbox(tr, i, 9, "##epst", dl, qx + qw - bxw, qy, bxw, rh, (pst > 0 and "+" or "") .. pst .. " st", function()
    return "Pitch per echo: " .. (pst > 0 and "+" or "") .. pst .. " semitones" end, 0.5)
  qy = qy + rh + 6
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, qx, qy + 3, live and CY or LBLB, "Min/Max")
  D.pfield(tr, i, 10, "##enmin", dl, qx + qw - 74, qy, 32, rh, H.note(nmin), function()
    return "Min: echoes below " .. H.note(nmin) .. " stop" end, 0, LBLB, "r", BODY)
  r.ImGui_DrawList_AddTextEx(dl, font, 10, qx + qw - 39, qy + 3, 0x7A7A7AFF, "to")
  D.pfield(tr, i, 11, "##enmax", dl, qx + qw - 26, qy, 26, rh, H.note(nmax), function()
    return "Max: echoes above " .. H.note(nmax) .. " stop" end, 1, LBLB, "r", BODY)
  S.nboxbg = nil
end

---------------------------------------------------------------- Arpeggiator
-- params: 0 mode, 1 octaves, 2 retrigger, 3 key velocity, 4 rate, 5 rate type, 6 shuffle,
-- 7 steps, 8 velocity, 9 gate, 10 + s pitch, 26 + s skip, 42 + s velocity, 58 + s gate, 74 position
local ARP_RATES = { [0] = "1/1", "1/2", "1/4", "1/8", "1/16", "1/32", "1/64" }
function D.arp_body(tr, i, guid, x, y, w, h, dl)
  if not S.arp_inst then S.arp_inst = true; M.install("arp") end
  local OR, ORD = 0xF27A1EFF, 0x8A4A1AFF
  local mode = math.floor(pv(tr, i, 0) + 0.5)
  local oct, retrig, keyvel = math.floor(pv(tr, i, 1) + 0.5), pv(tr, i, 2) >= 0.5, pv(tr, i, 3) >= 0.5
  local rate, rtype, shuf = math.floor(pv(tr, i, 4) + 0.5), math.floor(pv(tr, i, 5) + 0.5), pv(tr, i, 6) >= 0.5
  local ns, gvel, ggate = math.floor(pv(tr, i, 7) + 0.5), pv(tr, i, 8), pv(tr, i, 9)
  local play = math.floor(pv(tr, i, 74) + 0.5)
  -- the header
  local hy, hh = y + 5, 18
  local mh, mhov = D.nhit("##amode", x + 6, hy, 30, hh, "Mode: " .. ARP_MODES[mode] .. "\nClick: another order")
  U.i_arp(dl, x + 9, hy + 4, mode, mhov and 0xFFA050FF or OR)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 27, hy + 8, x + 33, hy + 8, x + 30, hy + 12, mhov and C.text or 0x8A8A8AFF)
  if mh then r.ImGui_OpenPopup(ctx, "##amodes") end
  if r.ImGui_BeginPopup(ctx, "##amodes") then
    for m = 0, 7 do
      if r.ImGui_MenuItem(ctx, ARP_MODES[m], nil, m == mode) then M.nset(tr, i, 0, m, "arp mode") end
    end
    r.ImGui_EndPopup(ctx)
  end
  local function htxt(px, txt, col) r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, px, hy + 3, col, txt) end
  D.pfield(tr, i, 1, "##aoct", dl, x + 44, hy, 42, hh, oct .. " oct", function()
    return "Octaves: the notes over " .. oct .. " octave" .. (oct > 1 and "s" or "") end, 0, OR, "c", C.dev)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 44, hy, x + 49, hy, x + 44, hy + 5, 0x5FB8FFFF)
  local rh2, rhov = D.nhit("##aret", x + 92, hy, 18, hh, retrig and "Retrigger: every new note starts the steps again\nClick: off (the steps follow the song)"
    or "Retrigger off: the steps follow the song's grid\nClick: every new note starts them again")
  htxt(x + 97, "R", retrig and OR or (rhov and C.text or 0x6A6A6AFF))
  if rh2 then M.nset(tr, i, 2, retrig and 0 or 1, "arp retrigger") end
  local kh, khov = D.nhit("##akv", x + 114, hy, 20, hh, keyvel and "Key velocity: the notes keep the velocity you played\nClick: all at full velocity"
    or "Full velocity\nClick: the notes keep the velocity you played")
  r.ImGui_DrawList_AddRectFilled(dl, x + 114, hy, x + 134, hy + hh, keyvel and OR or (khov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
  U.i_note(dl, x + 120, hy + 3, keyvel and 0x1A1A1AFF or 0x9A9A9AFF)
  if kh then M.nset(tr, i, 3, keyvel and 0 or 1, "arp key velocity") end
  D.pfield(tr, i, 4, "##arate", dl, x + 142, hy, 40, hh, ARP_RATES[rate] or "?", function()
    return "Rate: a note every " .. (ARP_RATES[rate] or "?") .. (rtype == 1 and " dotted" or rtype == 2 and " triplet" or "") end, 4 / 6, OR, "c", C.dev)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + 142, hy, x + 147, hy, x + 142, hy + 5, 0x5FB8FFFF)
  -- straight, dotted, triplet
  for t = 0, 2 do
    local tx = x + 190 + t * 22
    local th, thov = D.nhit("##art" .. t, tx, hy, 20, hh, ({ "Straight", "Dotted (1.5 times as long)", "Triplet (2/3 as long)" })[t + 1])
    local col = rtype == t and OR or (thov and C.text or 0x8A8A8AFF)
    if t == 2 then
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 9, tx + 10, hy + 1, col, "3")
      U.i_note(dl, tx + 2, hy + 3, col, 0.85)
      U.i_note(dl, tx + 7, hy + 3, col, 0.85)
    else
      U.i_note(dl, tx + 6, hy + 3, col)
      if t == 1 then r.ImGui_DrawList_AddCircleFilled(dl, tx + 16, hy + 12, 1.2, col, 6) end
    end
    if rtype == t then r.ImGui_DrawList_AddLine(dl, tx + 2, hy + hh, tx + 18, hy + hh, OR, 2) end
    if th then M.nset(tr, i, 5, t, "arp rate type") end
  end
  local sh, shov = D.nhit("##ashuf", x + 264, hy, 22, hh, shuf and "Shuffle: every second step later\nClick: off" or "Shuffle off\nClick: every second step later")
  U.i_swing(dl, x + 275, hy + hh / 2, shuf and OR or (shov and C.text or 0x8A8A8AFF))
  if sh then M.nset(tr, i, 6, shuf and 0 or 1, "arp shuffle") end
  do                                              -- (Follow key: the steps' pitch in tones of the project's key)
    local _, kpn = r.TrackFX_GetParamName(tr, i, 75)
    if kpn == "Follow key" then
      local kf = r.TrackFX_GetParam(tr, i, 75) >= 0.5
      local kl = M.KEY and M.KEY.label(M.KEY.get()) or "?"
      local kh2, khov2 = D.nhit("##akey", x + 292, hy, 28, hh, (kf and "Follow key: a step's pitch counts tones of the project's key (" .. kl .. ")\nClick: semitones"
        or "Step pitch in semitones\nClick: in tones of the project's key (" .. kl .. ")") .. "\nThe key: Bit Key")
      htxt(x + 295, "KEY", kf and OR or (khov2 and C.text or 0x6A6A6AFF))
      if kh2 then M.nset(tr, i, 75, kf and 0 or 1, "arp follow key") end
    end
  end
  D.pfield(tr, i, 7, "##asteps", dl, x + w - 66, hy, 60, hh, ns .. " steps", function()
    return "Steps: the row is " .. ns .. " steps long" end, 7 / 15, OR, "r", C.dev)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 66, hy, x + w - 61, hy, x + w - 66, hy + 5, 0x5FB8FFFF)
  -- the lanes: pitch, skip, velocity, gate; 16 columns, the first Steps bright
  local gx0, gx1 = x + 74, x + w - 8
  local cw = (gx1 - gx0) / 16
  local top, bot = y + 28, y + h - 6
  local skh = 16
  local free = bot - top - skh - 12
  local ph = math.floor(free * 0.4)
  local vh = math.floor((free - ph) / 2)
  local p0, s0 = top, top + ph + 4
  local v0 = s0 + skh + 4
  local g0 = v0 + vh + 4
  local function col_on(s) return s < ns end
  -- painting a lane: the column under the mouse while the button is held
  local function lane(id, ly, lh, tip, paint)
    r.ImGui_SetCursorScreenPos(ctx, gx0, ly)
    r.ImGui_InvisibleButton(ctx, id, math.max(1, gx1 - gx0), math.max(1, lh))
    local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    local mx, my = r.ImGui_GetMousePos(ctx)
    local s = H.clamp(math.floor((mx - gx0) / cw), 0, 15)
    if act then paint(s, my, r.ImGui_IsItemActivated(ctx)) end
    if r.ImGui_IsItemDeactivated(ctx) and S.adrag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.adrag, 2, -1)
      S.adrag = nil
    end
    if hov then r.ImGui_SetTooltip(ctx, tip(s)) end
    return hov, s
  end
  local function setp(p, v, desc)
    if math.abs(pv(tr, i, p) - v) > 1e-6 then r.TrackFX_SetParam(tr, i, p, v); S.adrag = desc end
  end
  -- pitch: an orange dash per step, at its offset
  r.ImGui_DrawList_AddRectFilled(dl, gx0, p0, gx1, p0 + ph, 0x161616FF, 2)
  U.i_keys(dl, x + 34, p0 + ph / 2 - 5, 0xF27A1EFF)
  local pmid, pscale = p0 + ph / 2, (ph / 2 - 4) / 24
  r.ImGui_DrawList_AddLine(dl, gx0, pmid, gx1, pmid, 0x242424FF, 1)
  lane("##apitch", p0, ph, function(s)
    local v = math.floor(pv(tr, i, 10 + s) + 0.5)
    return ("Step %d: %s%d semitones\nDrag up / down (along for more), double-click: 0"):format(s + 1, v > 0 and "+" or "", v)
  end, function(s, my, first)
    if first and r.ImGui_IsMouseDoubleClicked(ctx, 0) then setp(10 + s, 0, "arp step pitch"); return end
    setp(10 + s, H.clamp(math.floor((pmid - my) / pscale + 0.5), -24, 24), "arp step pitch")
  end)
  for s = 0, 15 do
    local v = pv(tr, i, 10 + s)
    local dy = pmid - v * pscale
    local on = col_on(s) and pv(tr, i, 26 + s) < 0.5
    r.ImGui_DrawList_AddRectFilled(dl, gx0 + s * cw + 2, dy - 1, gx0 + (s + 1) * cw - 3, dy + 1, on and OR or ORD)
  end
  -- skip: a cross per step, red when skipped
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 8, s0 + 2, 0xE0402FFF, "Step Skip")
  lane("##askip", s0, skh, function(s)
    return ("Step %d: %s\nClick: %s (drag along for more)"):format(s + 1, pv(tr, i, 26 + s) >= 0.5 and "skipped" or "plays",
      pv(tr, i, 26 + s) >= 0.5 and "play it" or "skip it")
  end, function(s, _, first)
    if first then S.askip = pv(tr, i, 26 + s) >= 0.5 and 0 or 1 end
    if S.askip then setp(26 + s, S.askip, "arp step skip") end
  end)
  for s = 0, 15 do
    local sk = pv(tr, i, 26 + s) >= 0.5
    local cx, cy = gx0 + (s + 0.5) * cw, s0 + skh / 2
    local col = sk and 0xE0402FFF or (col_on(s) and 0x8A8A8AFF or 0x4A4A4AFF)
    r.ImGui_DrawList_AddLine(dl, cx - 3.5, cy - 3.5, cx + 3.5, cy + 3.5, col, 1.6)
    r.ImGui_DrawList_AddLine(dl, cx - 3.5, cy + 3.5, cx + 3.5, cy - 3.5, col, 1.6)
  end
  -- velocity and gate: bars
  local function bars(id, ly, lh, p, c1, c2, name)
    r.ImGui_DrawList_AddRectFilled(dl, gx0, ly, gx1, ly + lh, 0x161616FF, 2)
    lane(id, ly, lh, function(s)
      return ("Step %d: %s %d %%\nDrag to draw (along for more), double-click: 100 %%"):format(s + 1, name, math.floor(pv(tr, i, p + s) * 100 + 0.5))
    end, function(s, my, first)
      if first and r.ImGui_IsMouseDoubleClicked(ctx, 0) then setp(p + s, 1, "arp step " .. name); return end
      setp(p + s, H.clamp((ly + lh - my) / lh, 0, 1), "arp step " .. name)
    end)
    for s = 0, 15 do
      local v = pv(tr, i, p + s)
      local on = col_on(s) and pv(tr, i, 26 + s) < 0.5
      local bx = gx0 + s * cw + 1
      r.ImGui_DrawList_AddRectFilled(dl, bx, ly + lh - lh * v, bx + cw - 3, ly + lh, on and c1 or c2, 1)
    end
  end
  bars("##avel", v0, vh, 42, 0x3D7CC9FF, 0x1C3350FF, "velocity")
  bars("##agate", g0, vh, 58, 0xC9A227FF, 0x4A3E1AFF, "gate")
  if play >= 0 and play < 16 then                -- (the step playing: a lighter column over the lanes)
    r.ImGui_DrawList_AddRectFilled(dl, gx0 + play * cw, top, gx0 + (play + 1) * cw - 1, bot, 0xFFFFFF16)
  end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 8, v0 + 2, 0x5A9CE8FF, "Velocity")
  D.pfield(tr, i, 8, "##agvel", dl, x + 6, v0 + 16, 60, 16, ("%.1f %%"):format(gvel), function()
    return "Velocity: all steps times " .. ("%.1f"):format(gvel) .. " %" end, 0.8, 0x5A9CE8FF, "l", C.dev)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 8, g0 + 2, 0xE0B030FF, "Gate Len.")
  D.pfield(tr, i, 9, "##aggate", dl, x + 6, g0 + 16, 60, 16, ("%d %%"):format(math.floor(ggate + 0.5)), function()
    return "Gate length: every note " .. math.floor(ggate + 0.5) .. " % of its step (over 100: they overlap)" end, (100 - 1) / 199, 0xE0B030FF, "l", C.dev)
end

---------------------------------------------------------------- Multi-note
-- params: 0-7 unit on, 8-15 pitch, 16-23 velocity, 24-31 chance, 32 velocity spread, 33 live,
-- 34 follow key, 35 learn, 36 notes held, 37 last note, 38 notes sent
M.MULTIW, M.STRUMW = 430, 380
-- note n moved k tones in a key (root, its tones): the JSFX's kdeg, for the display
function M.kdeg(n, k, root, tones)
  local nt = #tones
  local rel = n - root
  local oc = math.floor(rel / 12)
  local pc = rel - oc * 12
  local idx = -1
  for t = 1, nt do if tones[t] <= pc then idx = t - 1 end end
  if idx < 0 then oc, idx = oc - 1, nt - 1 end
  local g = oc * nt + idx + k
  local o2 = math.floor(g / nt)
  return H.clamp(root + o2 * 12 + tones[g - o2 * nt + 1], 0, 127)
end
-- a toggle in a header: its text lit when on
function D.htog(dl, id, x, y, w, h, txt, on, col, tip)
  local hit, hov = D.nhit(id, x, y, w, h, tip)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 3, y + 3, on and col or (hov and C.text or 0x6A6A6AFF), txt)
  return hit
end
-- two or more keys side by side, the one chosen lit
function D.segkeys(dl, id, x, y, h, items, cur, col)
  local pick
  for k, it in ipairs(items) do
    local on = cur == k - 1
    local hit, hov = D.nhit(id .. k, x, y, it[2], h, it[3])
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + it[2], y + h, on and col or (hov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
    local tw = r.ImGui_CalcTextSize(ctx, it[1])
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + (it[2] - tw) / 2, y + 3, on and 0x141414FF or 0xB4B4B4FF, it[1])
    if hit and not on then pick = k - 1 end
    x = x + it[2] + 2
  end
  return pick
end
function D.multi_body(tr, i, guid, x, y, w, h, dl)
  if not S.multi_inst then S.multi_inst = true; M.install("multinote") end
  local OR = 0xF27A1EFF
  local live = r.TrackFX_GetEnabled(tr, i)
  local learning, lnu, kf = pv(tr, i, 35) >= 0.5, pv(tr, i, 33) >= 0.5, pv(tr, i, 34) >= 0.5
  local held, lastn = math.floor(pv(tr, i, 36) + 0.5), math.floor(pv(tr, i, 37) + 0.5)
  local kroot, ksi = 0, nil
  if M.KEY then kroot, ksi = M.KEY.get() end
  local kon = kf and ksi and ksi ~= M.KEY.CHROMATIC
  local kl = M.KEY and M.KEY.label(kroot, ksi) or "?"
  -- the header: Learn Chord, Live, KEY, Spread
  local hy, hh = y + 5, 18
  local lhit, lhov = D.nhit("##mlearn", x + 6, hy, 104, hh, learning
    and "Play a chord: when you let go, its notes become the units (counted from its lowest note)\nClick: cancel"
    or "Learn Chord: the next chord you play sets the units (counted from its lowest note) and switches them on")
  r.ImGui_DrawList_AddRectFilled(dl, x + 6, hy, x + 110, hy + hh, learning and OR or (lhov and 0x3A3A3AFF or 0x2A2A2AFF), 3)
  local lt = learning and "Play a chord..." or "Learn Chord"
  local ltw = r.ImGui_CalcTextSize(ctx, lt)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 58 - ltw / 2, hy + 3, learning and 0x141414FF or 0xC8C8C8FF, lt)
  if lhit then M.nset(tr, i, 35, learning and 0 or 1, "multi-note learn chord") end
  if D.htog(dl, "##mlive", x + 116, hy, 34, hh, "LIVE", lnu, OR, lnu
    and "Live: switching a unit or changing its pitch changes the notes already held too\nClick: only new notes"
    or "Only new notes take a change\nClick: live, the notes held change too") then M.nset(tr, i, 33, lnu and 0 or 1, "multi-note live") end
  if D.htog(dl, "##mkey", x + 152, hy, 30, hh, "KEY", kf, OR, (kf
    and "Follow key: a unit's pitch counts tones of the project's key (" .. kl .. ")\nClick: semitones"
    or "Pitch in semitones\nClick: in tones of the project's key (" .. kl .. ")") .. "\nThe key: Bit Key") then
    M.nset(tr, i, 34, kf and 0 or 1, "multi-note follow key")
  end
  local spr = pv(tr, i, 32)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + w - 124, hy + 3, live and 0x5A9CE8FF or 0x9A9A9AFF, "Spread")
  D.pfield(tr, i, 32, "##mspr", dl, x + w - 76, hy, 70, hh, ("±%.1f %%"):format(spr), function()
    return "Velocity spread: every note's velocity changes at random, by up to " .. ("%.1f"):format(spr) .. " %" end,
    0, 0x5A9CE8FF, "r", 0x1E1E1EFF)
  -- the units: a column each; on, pitch, velocity, chance
  local gx0, gx1 = x + 72, x + w - 4
  local cw = (gx1 - gx0) / 8
  local rh, ry = 17, y + 30
  local names = { "Unit", kf and "Tones" or "Pitch", "Velocity", "Chance" }
  local cols = { 0x9A9A9AFF, OR, 0x5A9CE8FF, 0xE0B030FF }
  for k = 1, 4 do
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 8, ry + (k - 1) * (rh + 4) + 3, live and cols[k] or 0x9A9A9AFF, names[k])
  end
  for u = 0, 7 do
    local cx, bw = gx0 + u * cw, cw - 4
    local on = pv(tr, i, u) >= 0.5
    local uhit, uhov = D.nhit("##mu" .. u, cx, ry, bw, rh, ("Unit %d: %s\nClick: %s"):format(u + 1, on and "on" or "off", on and "off" or "on"))
    local bg = on and (live and (held > 0 and 0xFFA050FF or OR) or 0x9A9A9AFF) or (uhov and 0x3A3A3AFF or 0x2A2A2AFF)
    r.ImGui_DrawList_AddRectFilled(dl, cx, ry, cx + bw, ry + rh, bg, 2)
    local t = tostring(u + 1)
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, cx + (bw - tw) / 2, ry + 3, on and 0x141414FF or 0x9A9A9AFF, t)
    if uhit then M.nset(tr, i, u, on and 0 or 1, "multi-note unit " .. (u + 1)) end
    local pt = math.floor(pv(tr, i, 8 + u) + 0.5)
    local vo = math.floor(pv(tr, i, 16 + u) + 0.5)
    local cn = pv(tr, i, 24 + u)
    local dim = not on and 0x6A6A6AFF or nil
    D.pfield(tr, i, 8 + u, "##mp" .. u, dl, cx, ry + rh + 4, bw, rh, (pt > 0 and "+" or "") .. pt, function()
      return ("Unit %d pitch: %s%d %s"):format(u + 1, pt > 0 and "+" or "", pt, kon and ("tones of the key (" .. kl .. ")") or "semitones") end,
      0.5, dim or OR, "c", 0x1E1E1EFF)
    D.pfield(tr, i, 16 + u, "##mv" .. u, dl, cx, ry + 2 * (rh + 4), bw, rh, (vo > 0 and "+" or "") .. vo, function()
      return ("Unit %d velocity: %s%d on the note played"):format(u + 1, vo > 0 and "+" or "", vo) end,
      0.5, dim or 0x5A9CE8FF, "c", 0x1E1E1EFF)
    D.pfield(tr, i, 24 + u, "##mc" .. u, dl, cx, ry + 3 * (rh + 4), bw, rh, math.floor(cn + 0.5) .. "%", function()
      return ("Unit %d chance: it plays %d %% of the time"):format(u + 1, math.floor(cn + 0.5)) end,
      1, dim or 0xE0B030FF, "c", 0x1E1E1EFF)
  end
  -- a keyboard: what the last note played (or C4) becomes; blue the note played, orange the notes sent
  local ky0, ky1 = ry + 4 * (rh + 4) + 2, y + h - 6
  if ky1 - ky0 >= 14 then
    local base = lastn >= 0 and lastn or 60
    local lo = H.clamp(12 * math.floor(base / 12) - 24, 0, 72)
    local lit = {}
    local tones = kon and M.KEY.SCALES[ksi + 1].tones
    for u = 0, 7 do
      if pv(tr, i, u) >= 0.5 then
        local pt = math.floor(pv(tr, i, 8 + u) + 0.5)
        local p = (tones and pt ~= 0) and M.kdeg(base, pt, kroot, tones) or base + pt
        if p >= 0 and p <= 127 then lit[p] = true end
      end
    end
    local WH = { [0] = true, false, true, false, true, true, false, true, false, true, false, true }
    local nwk, wx = 0, {}
    for p = lo, lo + 47 do if WH[p % 12] then wx[p] = nwk; nwk = nwk + 1 end end
    local x0, x1 = x + 6, x + w - 6
    local kw = (x1 - x0) / nwk
    local LIT = live and (held > 0 and 0xFFA050FF or OR) or 0xBBBBBBFF
    local function kc(p, white)
      if lit[p] then return LIT end
      if p == base then return 0x5FB8FFFF end
      return white and (live and 0xC8C8C8FF or 0x8A8A8AFF) or 0x161616FF
    end
    for p = lo, lo + 47 do
      if wx[p] then
        local kx = x0 + wx[p] * kw
        r.ImGui_DrawList_AddRectFilled(dl, kx, ky0, kx + kw - 1, ky1, kc(p, true), 1)
      end
    end
    for p = lo, lo + 47 do
      if not wx[p] then
        local kx = x0 + wx[p - 1] * kw + kw - kw * 0.3
        r.ImGui_DrawList_AddRectFilled(dl, kx, ky0, kx + kw * 0.6, ky0 + (ky1 - ky0) * 0.6, kc(p, false), 1)
      end
    end
    D.nhit("##mkb", x0, ky0, x1 - x0, ky1 - ky0, "What a played " .. H.note(base) .. " becomes: blue the note played, orange the notes sent"
      .. "\n(the note played sounds only if a unit is on at +0)")
  end
end

---------------------------------------------------------------- Strum
-- params: 0 timebase, 1 rate (ms), 2 rate (tempo), 3 steps (1-8), 4-7 steps 1-4 (0 up, 1 down,
-- 2 rest), 8 stride, 9 grace period, 10 the step used last, 11 notes sent, 12 time (0.25x-4x on
-- the rate), 13-16 steps 5-8, 17 loop, 18 loop rate
M.STRUM_DIV = { [0] = "1/4", "1/8", "1/16", "1/32", "1/64", "1/128" }
M.STRUM_LOOP = { [0] = "1/2", "1/4", "1/8", "1/16", "1/32", "1/4T", "1/8T", "1/16T" }
function M.strum_sp(k) return k < 4 and 4 + k or 9 + k end   -- step k's parameter
function D.strum_body(tr, i, guid, x, y, w, h, dl)
  if not S.strum_inst then S.strum_inst = true; M.install("strum") end
  local OR = 0xF27A1EFF
  local live = r.TrackFX_GetEnabled(tr, i)
  local tb = pv(tr, i, 0) >= 0.5
  local rms, rdiv = math.floor(pv(tr, i, 1) + 0.5), math.floor(pv(tr, i, 2) + 0.5)
  local ns, stride, grace = math.floor(pv(tr, i, 3) + 0.5), math.floor(pv(tr, i, 8) + 0.5), math.floor(pv(tr, i, 9) + 0.5)
  local pos = math.floor(pv(tr, i, 10) + 0.5)
  local tmul = pv(tr, i, 12)
  local lpon, lrate = pv(tr, i, 17) >= 0.5, math.floor(pv(tr, i, 18) + 0.5)
  local rh, ry = 18, y + 5
  local function lbl(t, px, py, col) r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, px, py + 3, live and col or 0x9A9A9AFF, t) end
  -- Speed: seconds or the tempo, the rate and Time
  lbl("Speed", x + 8, ry, OR)
  local pick = D.segkeys(dl, "##sttb", x + 52, ry, rh, { { "Sec", 36, "Timebase: seconds (the rate in milliseconds)" },
    { "Tempo", 48, "Timebase: the project's tempo (the rate as a note length)" } }, tb and 1 or 0, OR)
  if pick then M.nset(tr, i, 0, pick, "strum timebase") end
  if tb then
    D.pfield(tr, i, 2, "##strd", dl, x + 146, ry, 66, rh, M.STRUM_DIV[rdiv] or "?", function()
      return "Rate: a note every " .. (M.STRUM_DIV[rdiv] or "?") .. " times Time (drag: 1/4 to 1/128)" end, 4 / 5, OR, "r", 0x1E1E1EFF)
  else
    D.pfield(tr, i, 1, "##strm", dl, x + 146, ry, 66, rh, rms .. " ms", function()
      return "Rate: a note every " .. rms .. " ms times Time" end, (30 - 1) / 999, OR, "r", 0x1E1E1EFF)
  end
  lbl("Time", x + 222, ry, OR)
  D.pfield(tr, i, 12, "##sttm", dl, x + 256, ry, w - 262, rh, ("%.2fx"):format(tmul), function()
    return ("Time: %.2fx the rate (0.25x to 4x; smaller is faster, double-click is 1.00x)"):format(tmul) end,
    (1 - 0.25) / 3.75, OR, "r", 0x1E1E1EFF)
  ry = ry + rh + 6
  lbl("Stride", x + 8, ry, 0x5A9CE8FF)
  D.pfield(tr, i, 8, "##stst", dl, x + 52, ry, 62, rh, stride .. (stride == 1 and " note" or " notes"), function()
    return "Stride: " .. stride .. " note" .. (stride == 1 and "" or "s") .. " at a time" end, 0, 0x5A9CE8FF, "r", 0x1E1E1EFF)
  lbl("Grace", x + 126, ry, 0xE0B030FF)
  D.pfield(tr, i, 9, "##stgr", dl, x + 168, ry, 62, rh, grace .. " ms", function()
    return "Grace period: the notes that start within " .. grace .. " ms of the first are one chord\n(the strum starts when it is over)" end,
    20 / 100, 0xE0B030FF, "r", 0x1E1E1EFF)
  -- Loop: the chord held strums again and again on the beat, through the steps
  local lw = 40
  local lhit, lhov = D.nhit("##stloop", x + 242, ry, lw, rh, lpon
    and "Loop on: while you hold a chord it strums again every " .. (M.STRUM_LOOP[lrate] or "?") .. ", through the steps,\non the project's beat (stopped: from your first strum)\nClick: off (one strum per chord)"
    or "Loop: while you hold a chord, strum it again and again on the beat, through the steps\nClick: on")
  r.ImGui_DrawList_AddRectFilled(dl, x + 242, ry, x + 242 + lw, ry + rh, lpon and OR or (lhov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
  local ltw = r.ImGui_CalcTextSize(ctx, "Loop")
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 242 + (lw - ltw) / 2, ry + 3, lpon and 0x141414FF or 0xB4B4B4FF, "Loop")
  if lhit then M.nset(tr, i, 17, lpon and 0 or 1, "strum loop") end
  D.pfield(tr, i, 18, "##stlr", dl, x + 286, ry, w - 292, rh, M.STRUM_LOOP[lrate] or "?", function()
    return "Loop rate: a strum every " .. (M.STRUM_LOOP[lrate] or "?") .. (lpon and "" or "\n(Loop is off)") end, 2 / 7,
    lpon and OR or 0x7A7A7AFF, "r", 0x1E1E1EFF)
  ry = ry + rh + 6
  lbl("Steps", x + 8, ry, OR)
  D.pfield(tr, i, 3, "##stns", dl, x + 52, ry, 40, rh, tostring(ns), function()
    return "Steps: a pattern of " .. ns .. " strum" .. (ns == 1 and "" or "s") .. (lpon and "; the loop plays them in turn"
      or "; every chord takes the next one") .. " (1 to 8)" end, 0, OR, "r", 0x1E1E1EFF)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 100, ry + 3, 0x7A7A7AFF, "click a step: up, down or rest")
  -- the steps: four notes as a staircase in the order they sound (Stride: side by side at once)
  local py0, py1 = ry + rh + 6, y + h - 6
  if py1 - py0 < 30 then py0 = py1 - 30 end
  local gap = 4
  local pw = (w - 12 - 7 * gap) / 8
  local NAMES = { [0] = "Up", "Down", "Rest" }
  for k = 0, 7 do
    local px = x + 6 + k * (pw + gap)
    local on = k < ns
    local dir = math.floor(pv(tr, i, M.strum_sp(k)) + 0.5)
    local nxt = (dir + 1) % 3
    local hit, hov = D.nhit("##stdir" .. k, px, py0, pw, py1 - py0, ("Step %d: %s%s\nClick: %s"):format(k + 1,
      dir == 1 and "down (the highest note first)" or dir == 2 and "rest (no strum: the chord rings on)" or "up (the lowest note first)",
      on and "" or ("\n(not used: Steps is " .. ns .. ")"), NAMES[nxt]:lower()))
    r.ImGui_DrawList_AddRectFilled(dl, px, py0, px + pw, py1, 0x161616FF, 3)
    if live and on and pos == k then r.ImGui_DrawList_AddRect(dl, px, py0, px + pw, py1, OR, 3, 0, 1.5)
    elseif hov then r.ImGui_DrawList_AddRect(dl, px, py0, px + pw, py1, 0x4A4A4AFF, 3) end
    local col = on and (live and OR or 0xC8C8C8FF) or 0x3A3A3AFF
    local ih = py1 - py0 - 26
    if dir == 2 then
      local my = py0 + 6 + ih / 2
      r.ImGui_DrawList_AddRectFilled(dl, px + pw / 2 - 7, my - 1, px + pw / 2 + 7, my + 2, on and 0x6A6A6AFF or 0x2E2E2EFF, 1)
    else
      local grp = math.max(1, stride)
      local ng = math.ceil(4 / grp)
      for n = 0, 3 do
        local gi = math.floor(n / grp)
        local nx = px + pw / 2 + (gi - (ng - 1) / 2) * math.min(10, pw / (ng + 1))
        local lev = dir == 1 and (3 - n) or n
        local ny = py0 + 6 + ih - ih * lev / 3
        r.ImGui_DrawList_AddRectFilled(dl, nx - 3, ny, nx + 3, ny + 3, col, 1)
      end
    end
    local t = NAMES[dir] or "Up"
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, px + (pw - tw) / 2, py1 - 15, on and (live and 0xC8C8C8FF or 0x9A9A9AFF) or 0x4A4A4AFF, t)
    if hit then M.nset(tr, i, M.strum_sp(k), nxt, "strum step " .. (k + 1)) end
  end
end

---------------------------------------------------------------- Note Latch
-- params: 0 mode (Simple, Toggle, Velocity), 1 velocity threshold, 2 mono, 3 latch on, 4 release
-- on stop, 5 release all (a trigger), 6-9 the pitches latched (32 bits each), 10 notes latched
M.LATCHW = 300
-- a button with its text centred: lit when on; returns clicked
function D.nbtn(dl, id, x, y, w, h, txt, on, col, tip)
  local hit, hov = D.nhit(id, x, y, w, h, tip)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, on and col or (hov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
  local tw = r.ImGui_CalcTextSize(ctx, txt)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + (w - tw) / 2, y + 3, on and 0x141414FF or 0xB4B4B4FF, txt)
  return hit
end
function D.latch_body(tr, i, guid, x, y, w, h, dl)
  if not S.latch_inst then S.latch_inst = true; M.install("notelatch") end
  local OR = 0xF27A1EFF
  local live = r.TrackFX_GetEnabled(tr, i)
  local md, thr = math.floor(pv(tr, i, 0) + 0.5), math.floor(pv(tr, i, 1) + 0.5)
  local mono, hold, stopr = pv(tr, i, 2) >= 0.5, pv(tr, i, 3) >= 0.5, pv(tr, i, 4) >= 0.5
  local nlat = math.floor(pv(tr, i, 10) + 0.5)
  local rh, ry = 18, y + 5
  local function lbl(t, px, py, col) r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, px, py + 3, live and col or 0x9A9A9AFF, t) end
  -- Mode
  lbl("Mode", x + 8, ry, OR)
  local pick = D.segkeys(dl, "##nlmd", x + 52, ry, rh, {
    { "Simple", 70, "Simple: a note rings on after you let go, until you play a new chord\n(the keys you press while others are down join the chord)" },
    { "Toggle", 70, "Toggle: a press starts a note, the next press of that key ends it" },
    { "Velocity", 70, "Velocity: a press at or over the threshold latches the note;\na softer press ends a latched note (or plays as usual)" } }, md, OR)
  if pick then M.nset(tr, i, 0, pick, "note latch mode") end
  -- Threshold (Velocity), Mono, Stop
  ry = ry + rh + 6
  local vel = md == 2
  lbl("Threshold", x + 8, ry, vel and 0x5A9CE8FF or 0x7A7A7AFF)
  D.pfield(tr, i, 1, "##nlth", dl, x + 70, ry, 52, rh, tostring(thr), function()
    return "Velocity threshold: a press at " .. thr .. " or harder latches, a softer one ends a latched note"
      .. (vel and "" or "\n(only in Velocity mode)") end, (64 - 1) / 126, vel and 0x5A9CE8FF or 0x7A7A7AFF, "r", 0x1E1E1EFF)
  if D.htog(dl, "##nlmono", x + 134, ry, 40, rh, "MONO", mono, OR, mono
    and "Mono: one note at a time; a new one ends the note latched\nClick: off (chords)"
    or "Chords: more notes ring together\nClick: mono, one note at a time") then M.nset(tr, i, 2, mono and 0 or 1, "note latch mono") end
  if D.htog(dl, "##nlstop", x + 178, ry, 40, rh, "STOP", stopr, OR, stopr
    and "Stopping the project ends the notes latched\nClick: they ring on after a stop"
    or "The notes latched ring on when the project stops\nClick: stopping ends them") then M.nset(tr, i, 4, stopr and 0 or 1, "note latch release on stop") end
  -- Latch on or off, Release
  ry = ry + rh + 6
  if D.nbtn(dl, "##nlhold", x + 8, ry, 70, rh, "Latch", hold, OR, hold
    and "Latch on: notes ring on after you let go\nClick: off, notes play as you play them (the latched ones end)"
    or "Latch off: notes play as you play them\nClick: on") then M.nset(tr, i, 3, hold and 0 or 1, "note latch on/off") end
  if D.nbtn(dl, "##nlrel", x + 84, ry, 70, rh, "Release", false, OR,
    "Release: end all the notes latched now" .. (nlat > 0 and "" or "\n(none rings)")) then r.TrackFX_SetParam(tr, i, 5, 1) end
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x + 164, ry + 3, nlat > 0 and (live and OR or 0xC8C8C8FF) or 0x7A7A7AFF,
    nlat > 0 and (nlat .. (nlat == 1 and " note rings" or " notes ring")) or "nothing latched")
  -- a keyboard: the notes ringing latched, lit
  local ky0, ky1 = ry + rh + 8, y + h - 6
  if ky1 - ky0 < 14 then return end
  local lit, lo, hi = {}, nil, nil
  for j = 0, 3 do
    local v = math.floor(pv(tr, i, 6 + j) + 0.5)
    for b = 0, 31 do
      if math.floor(v / 2 ^ b) % 2 == 1 then
        local p = 32 * j + b
        lit[p] = true
        lo, hi = lo and math.min(lo, p) or p, hi and math.max(hi, p) or p
      end
    end
  end
  local k0 = 36
  if lo then
    k0 = 12 * math.floor(lo / 12)
    if hi - k0 < 36 then k0 = k0 - 12 end
    k0 = H.clamp(k0, 0, 72)
  end
  local WH = { [0] = true, false, true, false, true, true, false, true, false, true, false, true }
  local nwk, wx = 0, {}
  for p = k0, k0 + 47 do if WH[p % 12] then wx[p] = nwk; nwk = nwk + 1 end end
  local x0, x1 = x + 6, x + w - 6
  local kw = (x1 - x0) / nwk
  local LIT = live and OR or 0xBBBBBBFF
  for p = k0, k0 + 47 do
    if wx[p] then
      local kx = x0 + wx[p] * kw
      r.ImGui_DrawList_AddRectFilled(dl, kx, ky0, kx + kw - 1, ky1, lit[p] and LIT or (live and 0xC8C8C8FF or 0x8A8A8AFF), 1)
    end
  end
  for p = k0, k0 + 47 do
    if not wx[p] then
      local kx = x0 + wx[p - 1] * kw + kw - kw * 0.3
      r.ImGui_DrawList_AddRectFilled(dl, kx, ky0, kx + kw * 0.6, ky0 + (ky1 - ky0) * 0.6, lit[p] and LIT or 0x161616FF, 1)
    end
  end
  local names = {}
  for p = 0, 127 do if lit[p] and #names < 12 then names[#names + 1] = H.note(p) end end
  D.nhit("##nlkb", x0, ky0, x1 - x0, ky1 - ky0, #names > 0 and ("Ringing latched: " .. table.concat(names, " ")
    .. (nlat > #names and " ..." or "")) or "The notes ringing latched light up here")
end

---------------------------------------------------------------- Note Length
-- params: 0 timebase, 1 length (ms), 2 length (tempo), 3 time (0.25x-4x), 4 velocity (played,
-- fixed), 5 fixed velocity, 6 trigger (press, release), 7 notes sent
M.LENW = 300
M.LEN_DIV = { [0] = "1/1", "1/2", "1/2.", "1/4", "1/4.", "1/4T", "1/8", "1/8.", "1/8T", "1/16", "1/16T", "1/32", "1/64" }
M.LEN_QN = { [0] = 4, 2, 3, 1, 1.5, 2 / 3, 0.5, 0.75, 1 / 3, 0.25, 1 / 6, 0.125, 0.0625 }
function D.length_body(tr, i, guid, x, y, w, h, dl)
  if not S.length_inst then S.length_inst = true; M.install("notelength") end
  local OR = 0xF27A1EFF
  local live = r.TrackFX_GetEnabled(tr, i)
  local tb = pv(tr, i, 0) >= 0.5
  local lms, ldiv, tmul = math.floor(pv(tr, i, 1) + 0.5), math.floor(pv(tr, i, 2) + 0.5), pv(tr, i, 3)
  local vfix, vel, trig = pv(tr, i, 4) >= 0.5, math.floor(pv(tr, i, 5) + 0.5), pv(tr, i, 6) >= 0.5
  local rh, ry = 18, y + 5
  local function lbl(t, px, py, col) r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, px, py + 3, live and col or 0x9A9A9AFF, t) end
  -- Length: seconds or the tempo, the value and Time
  lbl("Length", x + 8, ry, OR)
  local pick = D.segkeys(dl, "##lntb", x + 56, ry, rh, { { "Sec", 36, "Timebase: seconds (the length in milliseconds)" },
    { "Tempo", 48, "Timebase: the project's tempo (the length as a note value)" } }, tb and 1 or 0, OR)
  if pick then M.nset(tr, i, 0, pick, "note length timebase") end
  if tb then
    D.pfield(tr, i, 2, "##lndv", dl, x + 148, ry, 58, rh, M.LEN_DIV[ldiv] or "?", function()
      return "Length: " .. (M.LEN_DIV[ldiv] or "?") .. " times Time (drag: 1/1 to 1/64, dotted and triplets too)" end, 9 / 12, OR, "r", 0x1E1E1EFF)
  else
    D.pfield(tr, i, 1, "##lnms", dl, x + 148, ry, 58, rh, lms .. " ms", function()
      return "Length: " .. lms .. " ms times Time" end, (100 - 1) / 4999, OR, "r", 0x1E1E1EFF)
  end
  lbl("Time", x + 214, ry, OR)
  D.pfield(tr, i, 3, "##lntm", dl, x + 246, ry, w - 252, rh, ("%.2fx"):format(tmul), function()
    return ("Time: %.2fx the length (0.25x to 4x; double-click is 1.00x)"):format(tmul) end,
    (1 - 0.25) / 3.75, OR, "r", 0x1E1E1EFF)
  -- Velocity: as played or fixed
  ry = ry + rh + 6
  lbl("Velocity", x + 8, ry, 0x5A9CE8FF)
  pick = D.segkeys(dl, "##lnvf", x + 56, ry, rh, { { "Played", 48, "Velocity: as you play it" },
    { "Fixed", 44, "Velocity: every note the same (the box after it)" } }, vfix and 1 or 0, 0x5A9CE8FF)
  if pick then M.nset(tr, i, 4, pick, "note length velocity") end
  D.pfield(tr, i, 5, "##lnvl", dl, x + 154, ry, 52, rh, tostring(vel), function()
    return "Fixed velocity: " .. vel .. (vfix and "" or "\n(Velocity is Played)") end, (100 - 1) / 126,
    vfix and 0x5A9CE8FF or 0x7A7A7AFF, "r", 0x1E1E1EFF)
  -- Trigger: on the press or when you let go
  ry = ry + rh + 6
  lbl("Trigger", x + 8, ry, 0xE0B030FF)
  pick = D.segkeys(dl, "##lntr", x + 56, ry, rh, { { "Press", 48, "Trigger: the note starts when you press the key" },
    { "Release", 56, "Trigger: the note starts when you let go of the key" } }, trig and 1 or 0, 0xE0B030FF)
  if pick then M.nset(tr, i, 6, pick, "note length trigger") end
  -- one bar of quarter notes, each as long as a note gets (at the project's tempo)
  local by0, by1 = ry + rh + 8, y + h - 18
  if by1 - by0 < 12 then return end
  local bpm = r.Master_GetTempo()
  local qn = math.max(0.01, tmul) * (tb and (M.LEN_QN[ldiv] or 0.25) or (math.max(1, lms) / 1000 * bpm / 60))
  local x0, x1 = x + 6, x + w - 6
  local bw = (x1 - x0) / 4
  r.ImGui_DrawList_AddRectFilled(dl, x0, by0, x1, by1, 0x161616FF, 3)
  for b = 1, 3 do r.ImGui_DrawList_AddLine(dl, x0 + b * bw, by0, x0 + b * bw, by1, 0x2E2E2EFF, 1) end
  local nh = math.min(14, (by1 - by0) - 8)
  local ny = by0 + ((by1 - by0) - nh) / 2
  for b = 0, 3 do
    local nx0 = x0 + b * bw + 1
    local nx1 = math.min(x1 - 1, nx0 + math.max(2, qn * bw - 1))
    r.ImGui_DrawList_AddRectFilled(dl, nx0, ny, nx1, ny + nh, live and OR or 0x8A8A8AFF, 2)
  end
  local ms = qn * 60000 / bpm
  local t = (tb and (M.LEN_DIV[ldiv] or "?") .. (math.abs(tmul - 1) > 0.005 and ("%s x %.2f"):format("", tmul) or "") .. " = " or "")
    .. (ms >= 1000 and ("%.2f s"):format(ms / 1000) or ("%d ms"):format(math.floor(ms + 0.5))) .. (" at %g BPM"):format(math.floor(bpm * 10 + 0.5) / 10)
  r.ImGui_DrawList_AddTextEx(dl, font, 11, x0, by1 + 3, 0x7A7A7AFF, t)
  D.nhit("##lnbar", x0, by0, x1 - x0, by1 - by0, "One bar of quarter notes played through it: every note " .. t
    .. (qn > 4 and "\n(longer than the bar)" or ""))
end

---------------------------------------------------------------- Bit Compressor (Bitwig's Compressor+)
-- Drawn after the user's Bitwig screenshot, its pixels measured: three panes (Input | the graph and
-- its knobs | Make-up) on the device's grey, each a dark vertical gradient; light, mid-grey and
-- dark knobs with a dark ring; the transfer curve white on black with the threshold as a blue line.
-- Positions are Bitwig's, counted from the pane's top (209 px there) and scaled to the height here.
-- params: 0 threshold, 1 ratio, 2 attack, 3 release, 4 input, 5 make-up, 6 knee, 7 relax, 8 mix,
-- 9 auto timing, 10 character, 11 mode, 12 sidechain source, 13 sidechain FX, 14 its frequency,
-- 15 auto make-up, 16 limit, 17 gain reduction, 18 / 19 in L R, 20 / 21 out L R, 22 detector
M.COMPW = 491
local COMP_CHR = { [0] = "Vanilla", "Smooth", "Over", "Glue", "Resist", "Smash" }
local COMP_CHRD = { [0] = "The knobs exactly as you set them", "Slow and averaged, the least distortion",
  "Quick envelopes, for heavy compression", "Slow attack, quick release: the transients stay",
  "Longer envelopes, the bass does not make it pump", "Very quick and harder" }
local COMP_COL = { [0] = "Clear", "Prism", "Transistor", "Saturate" }
local COMP_COLD = { [0] = "No colouring", "Blend of two-band and full-band compression",
  "Analog feel: a low bump, softer highs as it compresses", "Tape-like warmth, a mid bump as it compresses" }
-- the colour modes' icons (Bitwig's: =, a star of lines, a triangle, a lying eight)
function U.i_ccol(dl, cx, cy, m, col)
  if m == 0 then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 4, cy - 3, cx + 4, cy - 1, col)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 4, cy + 1, cx + 4, cy + 3, col)
  elseif m == 1 then
    r.ImGui_DrawList_AddLine(dl, cx - 5, cy, cx + 5, cy, col, 1.2)
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx - 4, cy - 4, col, 1.2); r.ImGui_DrawList_AddLine(dl, cx, cy, cx + 4, cy - 4, col, 1.2)
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx - 4, cy + 4, col, 1.2); r.ImGui_DrawList_AddLine(dl, cx, cy, cx + 4, cy + 4, col, 1.2)
  elseif m == 2 then
    r.ImGui_DrawList_AddTriangle(dl, cx - 3, cy - 4, cx - 3, cy + 4, cx + 4, cy, col, 1.2)
  else
    r.ImGui_DrawList_AddCircle(dl, cx - 3, cy, 2.8, col, 12, 1.2)
    r.ImGui_DrawList_AddCircle(dl, cx + 3, cy, 2.8, col, 12, 1.2)
  end
end
-- a Bitwig list menu: per row an optional icon, the name bright, its description dim; returns the
-- row picked
function D.bwlist(names, descs, cur, icon)
  local pick
  local dlp = r.ImGui_GetWindowDrawList(ctx)
  for k = 0, #names do
    local nw = r.ImGui_CalcTextSize(ctx, names[k])
    local dw = r.ImGui_CalcTextSize(ctx, descs[k])
    local x0 = icon and 18 or 0
    if r.ImGui_Selectable(ctx, "##bwl" .. k, k == cur, 0, x0 + nw + 8 + dw, 0) then pick = k end
    local ix, iy = r.ImGui_GetItemRectMin(ctx)
    if icon then icon(dlp, ix + 7, iy + 8, k, 0xC8C8C8FF) end
    r.ImGui_DrawList_AddText(dlp, ix + x0, iy, 0xF0F0F0FF, names[k])
    r.ImGui_DrawList_AddText(dlp, ix + x0 + nw + 8, iy, 0x8A8A8AFF, descs[k])
  end
  return pick
end
-- a colour between a and b (0xRRGGBBAA), t 0..1
function U.mixc(a, b, t)
  local function ch(c, s) return (c >> s) & 0xFF end
  local o = 0
  for _, s in ipairs({ 24, 16, 8, 0 }) do
    o = o | (math.floor(ch(a, s) + (ch(b, s) - ch(a, s)) * t + 0.5) << s)
  end
  return o
end
-- a pane: Bitwig's dark vertical gradient
function U.vpane(dl, x0, y0, x1, y1, top, bot)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0, y0 + 2, x1, y1 - 2, top, top, bot, bot)
  r.ImGui_DrawList_AddRectFilled(dl, x0 + 1, y0, x1 - 1, y0 + 2, top)
  r.ImGui_DrawList_AddRectFilled(dl, x0 + 1, y1 - 2, x1 - 1, y1, bot)
end
-- a round body with a vertical gradient (line by line)
function U.gball(dl, cx, cy, rb, top, bot, edge)
  for k = -rb, rb do
    local half = math.sqrt(math.max(0, rb * rb - k * k))
    r.ImGui_DrawList_AddLine(dl, cx - half, cy + k, cx + half, cy + k, U.mixc(top, bot, (k + rb) / (2 * rb)), 1.2)
  end
  r.ImGui_DrawList_AddCircle(dl, cx, cy, rb, edge or U.mixc(top, bot, 0.5), 32, 1)
end
-- Bitwig's knob: the dark ring (with a modulation arc), the body (light, mid or dark) and its
-- pointer; bip: a red mark at the top (0 in the middle). The parameter's own interaction (drag,
-- route, learn, double-click = reset) as every knob of the panel.
local BWK = {
  light = { 0xEBEBEBFF, 0xABABABFF, 0x1A1A1AFF },
  mid = { 0xABABABFF, 0x79797AFF, 0x1A1A1AFF },
  dark = { 0x3A3A3AFF, 0x141414FF, 0xE6E6E6FF },
}
function D.bwknob(tr, i, p, id, dl, cx, cy, rb, sty, label, tip, reset, bip, arcc, aorg)
  local g = r.TrackFX_GetFXGUID(tr, i)
  local modded = (S.mods[g] or {})[p]
  local mi, mp = F.mt(tr, i, p)
  local oa, op = F.owner(tr, i, p)
  local cur = r.TrackFX_GetParamNormalized(tr, oa, op)
  local base = modded and (F.base_get(tr, mi, mp) or cur) or cur
  local rr = rb + 6
  r.ImGui_SetCursorScreenPos(ctx, cx - rr, cy - rr)
  r.ImGui_InvisibleButton(ctx, id, rr * 2, rr * 2)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local learning = S.learn and (S.learn.guid == g or (S.learn.ct and i >= 0x2000000))
  if r.ImGui_IsItemActivated(ctx) then
    if S.learn and S.learn.guid == g then RC.learned(tr, i, p)
    elseif learning then D.learn_hit(tr, i, p)
    else D.route_hit(tr, i, p) end
  end
  if act and not learning then base, cur = D.drag(tr, mi, mp, base, cur, modded, label) end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if modded then F.base_set(tr, mi, mp, reset) else r.TrackFX_SetParamNormalized(tr, i, p, reset) end
  end
  local a0, a1 = math.rad(135), math.rad(405)
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, rr - 1, a0, a1, 40)
  r.ImGui_DrawList_PathStroke(dl, 0x1F1F1FFF, 0, 2.5)
  local lo, hi = D.span(modded, tr, mi, mp, base)
  if lo and hi > lo then
    r.ImGui_DrawList_PathArcTo(dl, cx, cy, rr - 1, a0 + (a1 - a0) * lo, a0 + (a1 - a0) * hi, 24)
    r.ImGui_DrawList_PathStroke(dl, C.mod, 0, 2.5)
  elseif not modded then
    local v0 = aorg or (bip and 0.5 or 0)             -- (where the arc starts: left, the middle, or the right for Threshold)
    local va, vb = math.min(v0, cur), math.max(v0, cur)
    if vb - va > 0.004 then
      r.ImGui_DrawList_PathArcTo(dl, cx, cy, rr - 1, a0 + (a1 - a0) * va, a0 + (a1 - a0) * vb, 24)
      r.ImGui_DrawList_PathStroke(dl, arcc or 0xFF5700FF, 0, 2.5)
    end
  end
  if bip then r.ImGui_DrawList_AddLine(dl, cx, cy - rr - 0.5, cx, cy - rr + 2.5, 0xFF5500FF, 1.5) end
  local k = BWK[sty] or BWK.light
  U.gball(dl, cx, cy, rb, (hov or act) and U.mixc(k[1], 0xFFFFFFFF, 0.08) or k[1], k[2])
  if sty == "dark" then r.ImGui_DrawList_PathArcTo(dl, cx, cy, rb - 0.5, math.rad(200), math.rad(340), 16); r.ImGui_DrawList_PathStroke(dl, 0x555555FF, 0, 1) end
  local an = a0 + (a1 - a0) * cur
  local ca, sa = math.cos(an), math.sin(an)
  r.ImGui_DrawList_AddLine(dl, cx + ca * rb * 0.3, cy + sa * rb * 0.3, cx + ca * (rb - 2), cy + sa * (rb - 2), k[3], sty == "dark" and 3 or 2.5)
  if hov or act then r.ImGui_SetTooltip(ctx, tip() .. (modded and "\n(modulated)" or "") .. "\nDrag up / down (Shift: fine), double-click: default") end
  return hov or act
end
-- the Ratio knob as Bitwig shows it: 1:x, x = 1 / (1 - knob)
function M.ratio_txt(v)
  if v >= 0.9995 then return "1:oo" end
  return ("1:%.2f"):format(1 / (1 - v))
end
-- a label centred under a knob, Bitwig's light grey
function D.bwlabel(dl, cx, ty, txt, col)
  r.ImGui_PushFont(ctx, font, 12)
  local tw = r.ImGui_CalcTextSize(ctx, txt)
  r.ImGui_PopFont(ctx)
  r.ImGui_DrawList_AddTextEx(dl, font, 12, cx - tw / 2, ty, col or 0xB4B4B4FF, txt)
end
-- a meter bar as Bitwig's: level (dB) from the bottom, 0 dB at the top and -range at the bottom,
-- coloured by level (dark green, green, yellow, orange, red), a line where its peak was (held 1.5 s,
-- per key); red at the top over 0 dB
local MSTOPS = { { -90, 0x123A0CFF }, { -40, 0x1E6A12FF }, { -20, 0x5DB31AFF }, { -12, 0x8CC21EFF }, { -8, 0xF2C12EFF },
  { -4, 0xFF6A00FF }, { 0, 0xFF3A1EFF } }
function U.mcol(db)
  if db <= MSTOPS[1][1] then return MSTOPS[1][2] end
  for k = 2, #MSTOPS do
    if db <= MSTOPS[k][1] then
      local a, b = MSTOPS[k - 1], MSTOPS[k]
      return U.mixc(a[2], b[2], (db - a[1]) / (b[1] - a[1]))
    end
  end
  return MSTOPS[#MSTOPS][2]
end
function U.mbar(dl, x0, y0, x1, y1, db, range, key)
  range = range or 60
  r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x1, y1, 0x131313FF)
  local function yy(d) return y1 - (y1 - y0) * H.clamp((d + range) / range, 0, 1) end
  if db and db > -range then
    local lv = math.min(db, 0)
    local lo = -range
    for k = 2, #MSTOPS do                           -- (the fill, stop by stop, each a gradient)
      local d1 = MSTOPS[k][1]
      if d1 > lo then
        local top = math.min(lv, d1)
        if top > lo then
          local cb, ct = U.mcol(lo), U.mcol(top)
          r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0, yy(top), x1, yy(lo), ct, ct, cb, cb)
        end
        lo = d1
        if lo >= lv then break end
      end
    end
    if db > 0 then r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x1, y0 + 3, 0xE0402FFF) end
  end
  if key then                                       -- (the peak line, held 1.5 s)
    S.mhd = S.mhd or {}
    local now, hd = r.time_precise(), S.mhd[key]
    if db and (not hd or db >= hd.v or now - hd.t > 1.5) then hd = { v = db, t = now }; S.mhd[key] = hd end
    if hd and hd.v > -range then
      local py = yy(math.min(hd.v, 0))
      r.ImGui_DrawList_AddRectFilled(dl, x0, py, x1, py + 2, U.mixc(U.mcol(hd.v), 0xFFFFFFFF, 0.2))
    end
  end
end
-- a history of a device's levels (in, out, gain reduction), 30 entries a second whatever the frame
-- rate; returns the ring: h.n entries, h.i the newest
function M.hist(key, a, b, c, n)
  S.lvhist = S.lvhist or {}
  local h = S.lvhist[key]
  if not h or h.n ~= n then
    h = { n = n, i = 0, t = 0, a = {}, b = {}, c = {} }
    for k = 0, n - 1 do h.a[k], h.b[k], h.c[k] = -90, -90, 0 end
    S.lvhist[key] = h
  end
  local now = r.time_precise()
  local steps = h.t == 0 and 1 or math.min(n, math.floor((now - h.t) * 30))
  if steps > 0 then
    for _ = 1, steps do h.i = (h.i + 1) % n; h.a[h.i], h.b[h.i], h.c[h.i] = a, b, c end
    h.t = h.t == 0 and now or h.t + steps / 30
    if now - h.t > 1 then h.t = now end            -- (after a pause, e.g. the panel hidden: catch up)
  else                                              -- (between two steps: the newest keeps the highest)
    h.a[h.i], h.b[h.i] = math.max(h.a[h.i], a), math.max(h.b[h.i], b)
    if math.abs(c) > math.abs(h.c[h.i]) then h.c[h.i] = c end
  end
  return h
end
-- the gain reduction's peak (dB, positive), held 2 s, as Bitwig's blue readout: "-12.9" (-oo: none)
function M.grtxt(key, gr)
  S.grpk = S.grpk or {}
  local now, pk = r.time_precise(), S.grpk[key]
  if not pk or gr > pk.v or now - pk.t > 2 then pk = { v = gr, t = now }; S.grpk[key] = pk end
  return pk.v < 0.05 and "-oo" or ("-%.1f"):format(pk.v)
end
-- the meters fall back slowly (a peak per frame from the JSFX)
function M.mfall(key, v)
  S.mfl = S.mfl or {}
  local now = r.time_precise()
  local o = S.mfl[key]
  if not o or v >= o.v then S.mfl[key] = { v = v, t = now }; return v end
  local f = o.v - (now - o.t) * 30                 -- (30 dB a second)
  if v > f then f = v end
  S.mfl[key] = { v = f, t = now }
  return f
end
D.COMP_OS = { [0] = "off", "2x", "4x", "8x" }
function D.comp_body(tr, i, guid, x, y, w, h, dl)
  if not S.comp_inst then S.comp_inst = true; M.install("comp") end
  local pt, pb = y + 3, y + h - 3
  local sy = (pb - pt) / 209
  local function Y(v) return pt + v * sy end
  local LBL = 0xB4B4B4FF
  local thr, ratio = pv(tr, i, 0), pv(tr, i, 1)
  local col = math.floor(pv(tr, i, 23) + 0.5)
  local knee, chr, mode = pv(tr, i, 6) * 0.45, math.floor(pv(tr, i, 10) + 0.5), math.floor(pv(tr, i, 11) + 0.5)
  local src, schp, amk, lim = pv(tr, i, 12) >= 0.5, pv(tr, i, 13) >= 0.5, pv(tr, i, 15) >= 0.5, pv(tr, i, 16) >= 0.5
  local function db(v) return math.abs(v) < 0.05 and "0.0 dB" or ("%+.1f dB"):format(v) end
  local function ms(v) return v < 10 and ("%.2f ms"):format(v) or v < 100 and ("%.1f ms"):format(v) or ("%d ms"):format(math.floor(v + 0.5)) end
  -- the panes
  local ix0, ix1 = x + 3, x + 76
  local mx0, mx1 = x + 79, x + 412
  local ox0, ox1 = x + 415, x + 488
  U.vpane(dl, ix0, pt, ix1, pb, 0x0F0F0FFF, 0x040404FF)
  U.vpane(dl, mx0, pt, mx1, pb, 0x151515FF, 0x010101FF)
  U.vpane(dl, ox0, pt, ox1, pb, 0x0F0F0FFF, 0x040404FF)
  local m0, m1 = Y(28), Y(150)
  local function ticks(xa, xb)
    for k = 0, 6 do
      local ty = Y(33) + (Y(146) - Y(33)) * k / 6
      r.ImGui_DrawList_AddRectFilled(dl, xa, ty, xb, ty + 2, 0x131313FF)
    end
  end
  ---------------------------------------------------------------- Input
  local inl, inr = M.mfall(guid .. "il", pv(tr, i, 18)), M.mfall(guid .. "ir", pv(tr, i, 19))
  ticks(ix0 + 16, ix0 + 21); ticks(ix0 + 50, ix0 + 55)
  r.ImGui_DrawList_AddRectFilled(dl, ix0 + 28, m0 - 1, ix0 + 49, m1 + 1, 0x030303FF)
  U.mbar(dl, ix0 + 29, m0, ix0 + 38, m1, inl, 60, guid .. "cil")
  U.mbar(dl, ix0 + 39, m0, ix0 + 48, m1, inr, 60, guid .. "cir")
  local ty = m1 - (m1 - m0) * H.clamp((thr + 60) / 60, 0, 1)   -- (the threshold, blue, on both sides)
  r.ImGui_DrawList_AddRectFilled(dl, ix0 + 16, ty - 1, ix0 + 28, ty + 1, 0x25558FFF)
  r.ImGui_DrawList_AddRectFilled(dl, ix0 + 49, ty - 1, ix0 + 61, ty + 1, 0x25558FFF)
  local icx = (ix0 + ix1) / 2
  D.bwknob(tr, i, 4, "##cin", dl, icx, Y(177), 10.5, "dark", "input", function() return "Input " .. db(pv(tr, i, 4)) end, 0.5, true)
  D.bwlabel(dl, icx, Y(193), "Input", LBL)
  ---------------------------------------------------------------- the middle: sidechain, graph, knobs
  -- sidechain: its icon, the source, Sidechain FX
  do
    local sx, sy2 = mx0 + 17, Y(12)
    r.ImGui_DrawList_AddLine(dl, sx - 5, sy2 + 3, sx + 6, sy2 + 3, 0x9A9A9AFF, 1)
    r.ImGui_DrawList_AddLine(dl, sx, sy2 - 5, sx, sy2 + 3, 0x9A9A9AFF, 1)
    r.ImGui_DrawList_AddRect(dl, sx - 2, sy2 + 1, sx + 2, sy2 + 5, 0x9A9A9AFF, 0, 0, 1)
    r.ImGui_DrawList_AddTriangleFilled(dl, sx + 6, sy2 + 1, sx + 6, sy2 + 5, sx + 9, sy2 + 3, 0x9A9A9AFF)
  end
  -- (the boxes keep their height in a tall panel: only the graph and the meters grow)
  local k1 = math.min(1, sy)
  local dx0, dx1, dy0, dy1 = mx0 + 33, mx0 + 131, Y(13) - 9 * k1, Y(13) + 9 * k1
  local dh, dhov = D.nhit("##csrc", dx0, dy0, dx1 - dx0, dy1 - dy0, "Sidechain: what the compressor listens to\nClick: the device's input, or channels 3/4 of the track (send a track there)")
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, dx0, dy0, dx1, dy1, dhov and 0x363636FF or 0x2C2C2CFF, dhov and 0x363636FF or 0x2C2C2CFF, 0x202020FF, 0x202020FF)
  r.ImGui_DrawList_AddLine(dl, dx0 + 1, dy0 + 0.5, dx1 - 1, dy0 + 0.5, 0x5E5E5EFF, 1)
  local dcy = (dy0 + dy1) / 2
  r.ImGui_DrawList_AddLine(dl, dx0 + 6, dcy - 4, dx0 + 14, dcy + 4, 0xB9B9B9FF, 1.2)
  r.ImGui_DrawList_AddLine(dl, dx0 + 6, dcy + 4, dx0 + 14, dcy - 4, 0xB9B9B9FF, 1.2)
  r.ImGui_DrawList_AddTextEx(dl, font, 12, dx0 + 19, dcy - 7, 0xB9B9B9FF, src and "Sidechain 3/4" or "Device Input")
  r.ImGui_DrawList_AddTriangleFilled(dl, dx1 - 12, dcy - 2, dx1 - 6, dcy - 2, dx1 - 9, dcy + 1, 0x8A8A8AFF)
  if dh then r.ImGui_OpenPopup(ctx, "##csrcm") end
  if r.ImGui_BeginPopup(ctx, "##csrcm") then
    if r.ImGui_MenuItem(ctx, "Device Input", nil, not src) then M.nset(tr, i, 12, 0, "compressor sidechain") end
    if r.ImGui_MenuItem(ctx, "Sidechain (channels 3/4)", nil, src) then
      r.Undo_BeginBlock2(0)
      if (r.GetMediaTrackInfo_Value(tr, "I_NCHAN") or 2) < 4 then r.SetMediaTrackInfo_Value(tr, "I_NCHAN", 4) end
      r.TrackFX_SetParam(tr, i, 12, 1)
      r.Undo_EndBlock2(0, "Devices: compressor sidechain", -1)
      H.say("sidechain: send the track that should duck this one to channels 3/4 of this track")
    end
    r.ImGui_EndPopup(ctx)
  end
  local fx0, fx1, fy0, fy1 = mx0 + 141, mx0 + 223, Y(13) - 10 * k1, Y(13) + 9 * k1
  local fh, fhov = D.nhit("##cscfx", fx0, fy0, fx1 - fx0, fy1 - fy0, (schp and "Sidechain FX on" or "Sidechain FX off")
    .. (": a high-pass at %d Hz in front of the detector, so the low end does not pump it"):format(math.floor(20 * 50 ^ pv(tr, i, 14) + 0.5))
    .. "\nClick: on / off, right-click: its frequency")
  r.ImGui_DrawList_AddRectFilled(dl, fx0, fy0, fx1, fy1, fhov and 0x1C1C1CFF or 0x131313FF, 2)
  r.ImGui_DrawList_AddRectFilled(dl, fx0 + 6, fy0 + 3, fx1 - 6, fy0 + 5, schp and 0x3586E5FF or 0x1C4257FF)
  do
    r.ImGui_PushFont(ctx, font_bold, 11)
    local tw = r.ImGui_CalcTextSize(ctx, "Sidechain FX")
    r.ImGui_PopFont(ctx)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, (fx0 + fx1 - tw) / 2, fy0 + 6, schp and 0xFFFFFFFF or 0xC8C8C8FF, "Sidechain FX")
  end
  if fh then M.nset(tr, i, 13, schp and 0 or 1, "compressor sidechain FX") end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##cscf") end
  if r.ImGui_BeginPopup(ctx, "##cscf") then
    r.ImGui_Text(ctx, "Sidechain high-pass")
    r.ImGui_SetNextItemWidth(ctx, 160)
    local chg, v = r.ImGui_SliderDouble(ctx, "##cschpf", 20 * 50 ^ pv(tr, i, 14), 20, 1000, "%.0f Hz", r.ImGui_SliderFlags_Logarithmic())
    if chg then r.TrackFX_SetParam(tr, i, 14, math.log(v / 20) / math.log(50)); S.cschpf = true end
    if r.ImGui_IsItemDeactivatedAfterEdit(ctx) and S.cschpf then
      S.cschpf = nil
      r.Undo_OnStateChangeEx2(0, "Devices: sidechain high-pass", 2, -1)
    end
    r.ImGui_EndPopup(ctx)
  end
  -- the graph: in -60..0 dB across, out -60..0 dB up (as Bitwig: the knee where the threshold is)
  local gx0, gx1, gy0, gy1 = mx0 + 8, mx0 + 228, Y(31), Y(143)
  r.ImGui_DrawList_AddRectFilled(dl, gx0, gy0, gx1, gy1, 0x000000FF, 3)
  local kn = chr == 1 and knee + 8 or (chr == 2 or chr == 5) and knee * 0.5 or chr == 3 and knee + 4 or chr == 4 and knee + 2 or knee
  local slope = -math.min(1, ratio + (1 - ratio) * (chr == 2 and 0.33 or chr == 5 and 0.5 or 0))
  local rx = pv(tr, i, 7) / 100
  local function curve(xdb)
    local ov = xdb - thr
    if mode == 1 then return xdb + slope * math.max(-40, math.min(0, ov)) end
    local function sgr(o)
      if 2 * o < -kn then return 0 end
      if kn > 0 and 2 * math.abs(o) <= kn then return slope * (o + kn / 2) ^ 2 / (2 * kn) end
      return slope * o
    end
    local gd = sgr(ov)
    if rx > 0 and ov > 0 then                       -- (Relax, over the threshold only: a second corner, then 1:1 again)
      local rd = 30 * (1 - rx)
      gd = gd - (sgr(ov - rd) - sgr(-rd))
    end
    return xdb + gd
  end
  local function gxy(xdb, ydb) return gx0 + (gx1 - gx0) * (xdb + 60) / 60, gy1 - (gy1 - gy0) * (ydb + 60) / 60 end
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  -- the history, right = now (as Bitwig's while playing): the output from the bottom (a lighter
  -- gradient with a grey line on top), the input above it in dark grey, the gain reduction hanging
  -- from the top as a band of colours
  local dnow = pv(tr, i, 22)
  local hcw = 2
  local hn = math.floor((gx1 - gx0) / hcw)
  local hs = M.hist(guid .. "c", dnow, math.max(pv(tr, i, 20), pv(tr, i, 21)), pv(tr, i, 17), hn)
  local function hy(d) return gy1 - (gy1 - gy0) * H.clamp((d + 60) / 60, 0, 1) end
  local GRC = { 0xF24A4AFF, 0xF59A2AFF, 0xF2D84AFF, 0x34C88CFF, 0xB46CF0FF }
  local pdb = (gy1 - gy0) / 60
  local ply = nil
  for k = 0, hn - 1 do
    local j = (hs.i - (hn - 1 - k)) % hn
    local cx0 = gx0 + k * hcw
    local iv, ov, gv = hs.a[j], hs.b[j], math.abs(hs.c[j])
    if iv > -60 then r.ImGui_DrawList_AddRectFilled(dl, cx0, hy(iv), cx0 + hcw, gy1, 0x262626FF) end
    if ov > -60 then
      local oy = hy(ov)
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, cx0, oy, cx0 + hcw, gy1, 0x2C2C2CFF, 0x2C2C2CFF, 0x484848FF, 0x484848FF)
      if ply then r.ImGui_DrawList_AddLine(dl, cx0 - hcw / 2, ply, cx0 + hcw / 2, oy, 0x9A9A9AFF, 2) end
      ply = oy
    else ply = nil end
    if gv > 0.05 then
      local th = math.min(gy1 - gy0, gv * pdb * 2)
      for c = 1, 5 do
        r.ImGui_DrawList_AddRectFilled(dl, cx0, gy0 + th * (c - 1) / 5, cx0 + hcw, gy0 + th * c / 5, GRC[c])
      end
    end
  end
  local _, thy = gxy(0, thr)
  r.ImGui_DrawList_AddLine(dl, gx0, thy, gx1, thy, 0x3586E5FF, 2)
  local dv = M.mfall(guid .. "dt", dnow)
  local xcut = dv > -60 and math.min(0, dv) or 1  -- (the curve white up to where the signal is, thin above)
  for k = 0, 59 do
    local xa, xb = -60 + k, -59 + k
    local ax, ay = gxy(xa, curve(xa))
    local bx2, by2 = gxy(xb, curve(xb))
    if xa < xcut then r.ImGui_DrawList_AddLine(dl, ax, ay, bx2, by2, 0xFFFFFFFF, 3)
    else r.ImGui_DrawList_AddLine(dl, ax, ay, bx2, by2, 0x8C7EA8FF, 1.5) end
  end
  r.ImGui_DrawList_PopClipRect(dl)
  -- a compressor still running an older JSFX (other ranges): REAPER loads the new one only for a
  -- new instance or a reopened project; say so instead of showing wrong values
  local _, _, amax = r.TrackFX_GetParamEx(tr, i, 2)
  local _, kname = r.TrackFX_GetParamName(tr, i, 6)
  if (amax and amax > 1.01) or kname ~= "Knee (%)" then
    r.ImGui_DrawList_AddRectFilled(dl, gx0 + 4, gy0 + 4, gx1 - 4, gy0 + 40, 0x2A1A10F0, 3)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, gx0 + 10, gy0 + 8, 0xF7520CFF, "An older version of this compressor.")
    r.ImGui_DrawList_AddTextEx(dl, font, 11, gx0 + 10, gy0 + 22, 0xC8C8C8FF, "Remove it and add it again, or reopen the project.")
  end
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##cgraph", gx1 - gx0, math.max(1, gy1 - gy0))
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, ("Threshold %.1f dB, ratio %s, knee %.1f dB%s\nAcross: in, up: out (-60 to 0 dB). Blue line: the threshold"):format(
      thr, M.ratio_txt(ratio), kn, mode == 1 and ", upward" or ""))
  end
  -- the four knobs under the graph
  local ky, kl = Y(173), Y(193)
  local kxs = { mx0 + 36, mx0 + 88, mx0 + 145, mx0 + 201 }
  D.bwknob(tr, i, 0, "##cthr", dl, kxs[1], ky, 15, "light", "threshold", function() return ("Threshold %.1f dB"):format(pv(tr, i, 0)) end, 0.75, false, 0x3586E5FF, 1)
  D.bwlabel(dl, kxs[1], kl, "Threshold", LBL)
  D.bwknob(tr, i, 1, "##crat", dl, kxs[2], ky, 15, "light", "ratio", function()
    local v = pv(tr, i, 1); return "Ratio " .. M.ratio_txt(v) .. (v >= 0.9995 and " (a limiter)" or "") end, 0.5, false, 0x3586E5FF)
  D.bwlabel(dl, kxs[2], kl, "Ratio", LBL)
  D.bwknob(tr, i, 2, "##catt", dl, kxs[3], ky, 15, "light", "attack", function() return "Attack " .. ms(593 * pv(tr, i, 2) ^ 3) end, 0.2565)
  D.bwlabel(dl, kxs[3], kl, "Attack", LBL)
  D.bwknob(tr, i, 3, "##crel", dl, kxs[4], ky, 15, "light", "release", function() return "Release " .. ms(2200 * pv(tr, i, 3) ^ 3) end, 0.3794)
  D.bwlabel(dl, kxs[4], kl, "Release", LBL)
  -- the right column: character + Auto Timing, Mix, Knee, Relax, mode
  local bx0, bx1 = mx0 + 240, mx0 + 320
  local bcx = (bx0 + bx1) / 2
  r.ImGui_DrawList_AddRectFilled(dl, bx0, Y(3), bx1, Y(91), 0x040404FF, 4)
  local vy = Y(12)
  for dir = -1, 1, 2 do                             -- (the arrows: the character before / after)
    local ax = dir < 0 and bx0 + 6 or bx1 - 12
    local ah, ahov = D.nhit("##cchr" .. dir, ax - 2, vy - 6, 10, 12, "Character: " .. COMP_CHR[chr] .. " (" .. COMP_CHRD[chr] .. ")")
    local ac = ahov and 0xC8C8C8FF or 0x5A5A5AFF
    if dir < 0 then r.ImGui_DrawList_AddTriangleFilled(dl, ax + 5, vy - 4, ax + 5, vy + 4, ax + 1, vy, ac)
    else r.ImGui_DrawList_AddTriangleFilled(dl, ax + 1, vy - 4, ax + 1, vy + 4, ax + 5, vy, ac) end
    if ah then M.nset(tr, i, 10, (chr + dir) % 6, "compressor character") end
  end
  do
    r.ImGui_PushFont(ctx, font, 13)
    local tw = r.ImGui_CalcTextSize(ctx, COMP_CHR[chr])
    r.ImGui_PopFont(ctx)
    r.ImGui_DrawList_AddTextEx(dl, font, 13, bcx - tw / 2, vy - 8, 0x8C5CF5FF, COMP_CHR[chr])
    if D.nhit("##cchrn", bcx - tw / 2 - 2, vy - 8, tw + 4, 16, "Character: " .. COMP_CHR[chr] .. " (" .. COMP_CHRD[chr] .. ")\nClick: all of them") then
      r.ImGui_OpenPopup(ctx, "##cchrm")
    end
  end
  if r.ImGui_BeginPopup(ctx, "##cchrm") then
    local k = D.bwlist(COMP_CHR, COMP_CHRD, chr)
    if k then M.nset(tr, i, 10, k, "compressor character"); r.ImGui_CloseCurrentPopup(ctx) end
    r.ImGui_EndPopup(ctx)
  end
  D.bwknob(tr, i, 9, "##cauto", dl, bcx, Y(53), 15, "dark", "auto timing", function()
    return ("Auto Timing %d %%: the release follows the music (fast after hits, slow on long notes)"):format(math.floor(pv(tr, i, 9) + 0.5)) end, 0)
  D.bwlabel(dl, bcx, Y(70), "Auto Timing", LBL)
  local my = Y(101)
  r.ImGui_DrawList_AddTextEx(dl, font, 12, bx0 + 3, my, LBL, "Mix")
  D.pfield(tr, i, 8, "##cmix", dl, bx0 + 34, my - 2, 48, 17, ("%d %%"):format(math.floor(pv(tr, i, 8) + 0.5)), function()
    return ("Mix: %d %% compressed (lower: parallel compression)"):format(math.floor(pv(tr, i, 8) + 0.5)) end, 1, 0xF7520CFF, "l", 0x070707FF)
  local kny = Y(142)
  D.bwknob(tr, i, 6, "##cknee", dl, bx0 + 18, kny, 12, "mid", "knee", function() return ("Knee %d %% (soft: the compression comes in gradually round the threshold; 100 %% is about 45 dB wide)"):format(math.floor(pv(tr, i, 6) + 0.5)) end, 0.25, false, 0x3586E5FF)
  D.bwlabel(dl, bx0 + 18, Y(158), "Knee", LBL)
  D.bwknob(tr, i, 7, "##crelax", dl, bx1 - 18, kny, 12, "mid", "relax", function()
    return ("Relax %d %%: a second corner over the threshold, past which the reduction stops growing; at 100 %% it sits on the threshold (no compression)"):format(math.floor(pv(tr, i, 7) + 0.5)) end, 0, false, 0x3586E5FF)
  D.bwlabel(dl, bx1 - 18, Y(158), "Relax", LBL)
  local sx0, sx1, sy0, sy1 = bx0 + 4, bx1 - 4, Y(189) - 10 * k1, Y(189) + 10 * k1
  local sh, shov = D.nhit("##cmode", sx0, sy0, sx1 - sx0, sy1 - sy0, "Standard: loud parts come down\nUpward: quiet parts come up")
  r.ImGui_DrawList_AddRectFilled(dl, sx0, sy0, sx1, sy1, shov and 0x303030FF or 0x252525FF, 2)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, sx0 + 6, (sy0 + sy1) / 2 - 7, 0xE6E6E6FF, mode == 1 and "Upward" or "Standard")
  r.ImGui_DrawList_AddTriangleFilled(dl, sx1 - 12, (sy0 + sy1) / 2 - 2, sx1 - 6, (sy0 + sy1) / 2 - 2, sx1 - 9, (sy0 + sy1) / 2 + 1, 0x8A8A8AFF)
  if sh then r.ImGui_OpenPopup(ctx, "##cmodem") end
  if r.ImGui_BeginPopup(ctx, "##cmodem") then
    if r.ImGui_MenuItem(ctx, "Standard", nil, mode == 0) then M.nset(tr, i, 11, 0, "compressor mode") end
    if r.ImGui_MenuItem(ctx, "Upward", nil, mode == 1) then M.nset(tr, i, 11, 1, "compressor mode") end
    r.ImGui_EndPopup(ctx)
  end
  ---------------------------------------------------------------- Make-up
  local ocx = (ox0 + ox1) / 2
  do                                                -- the colour mode: its icon in a dark circle
    local ey = Y(18)
    local eh, ehov = D.nhit("##ccol", ocx - 9, ey - 9, 18, 18, "Color: " .. COMP_COL[col] .. " (" .. COMP_COLD[col] .. ")\nClick: all of them")
    r.ImGui_DrawList_AddCircleFilled(dl, ocx, ey, 9, ehov and 0x141414FF or 0x060606FF, 20)
    U.i_ccol(dl, ocx, ey, col, 0x8C5CF5FF)
    if eh then r.ImGui_OpenPopup(ctx, "##ccolm") end
    if r.ImGui_BeginPopup(ctx, "##ccolm") then
      local k = D.bwlist(COMP_COL, COMP_COLD, col, U.i_ccol)
      if k then M.nset(tr, i, 23, k, "compressor color"); r.ImGui_CloseCurrentPopup(ctx) end
      r.ImGui_EndPopup(ctx)
    end
  end
  local gr = M.mfall(guid .. "gr", math.abs(pv(tr, i, 17)))
  local otl, otr = M.mfall(guid .. "ol", pv(tr, i, 20)), M.mfall(guid .. "or", pv(tr, i, 21))
  ticks(ox0 + 4, ox0 + 7); ticks(ox1 - 7, ox1 - 4)
  -- left: gain reduction (wide, blue, from the top) and the detector; right: the output
  r.ImGui_DrawList_AddRectFilled(dl, ox0 + 8, m0 - 1, ox0 + 25, m1 + 1, 0x030303FF)
  r.ImGui_DrawList_AddRectFilled(dl, ox0 + 9, m0, ox0 + 16, m1, 0x131313FF)
  if gr > 0.05 then
    r.ImGui_DrawList_AddRectFilled(dl, ox0 + 9, m0, ox0 + 16, m0 + (m1 - m0) * H.clamp(gr / 24, 0, 1), 0x3586E5FF)
  end
  local dlv = M.mfall(guid .. "dt2", pv(tr, i, 22))
  U.mbar(dl, ox0 + 17, m0, ox0 + 20, m1, dlv)
  U.mbar(dl, ox0 + 21, m0, ox0 + 24, m1, dlv)
  r.ImGui_DrawList_AddRectFilled(dl, ox1 - 25, m0 - 1, ox1 - 8, m1 + 1, 0x030303FF)
  U.mbar(dl, ox1 - 24, m0, ox1 - 21, m1, otl)
  U.mbar(dl, ox1 - 20, m0, ox1 - 17, m1, otr)
  U.mbar(dl, ox1 - 16, m0, ox1 - 9, m1, math.max(otl, otr), 60, guid .. "cot")
  do                                                -- (the gain reduction's peak, as Bitwig's blue readout)
    local txt = M.grtxt(guid .. "c", gr)
    local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 13
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, ocx - tw / 2, Y(48), 0x2F6FD0FF, txt)
  end
  D.bwknob(tr, i, 5, "##cmk", dl, ocx, Y(177), 10.5, "dark", "make-up", function() return "Make-up " .. db(pv(tr, i, 5)) end, 0.5, true)
  D.bwlabel(dl, ocx - 6, Y(193), "Make-up", LBL)
  do                                                -- L: a limiter at the end (nothing over 0 dB)
    local lx0, ly0 = ox1 - 16, Y(193)
    local lh, lhov = D.nhit("##clim", lx0, ly0, 12, 12, lim and "Limit on: nothing goes over 0 dB\nClick: off" or "Limit off\nClick: nothing goes over 0 dB")
    r.ImGui_DrawList_AddRectFilled(dl, lx0, ly0, lx0 + 12, ly0 + 12, lim and 0x7A7A7AFF or (lhov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, lx0 + 3, ly0 + 0.5, lim and 0x141414FF or 0x9A9A9AFF, "L")
    if lh then M.nset(tr, i, 16, lim and 0 or 1, "compressor limit") end
    do                                              -- top right: oversampling (off, 2x, 4x, 8x)
      local qx0, qx1, qy0 = ox1 - 22, ox1 - 5, Y(18) - 6
      local _, oname = r.TrackFX_GetParamName(tr, i, 24)
      local has = oname == "Oversampling"           -- (an older instance has another parameter there)
      local osv = has and H.clamp(math.floor(pv(tr, i, 24) + 0.5), 0, 3) or 0
      local qh, qhov = D.nhit("##cos", qx0, qy0, qx1 - qx0, 12, not has and "Oversampling: reopen the project (or remove the compressor and add it again) to get it"
        or ("Oversampling " .. D.COMP_OS[osv] .. "\nThe compressor and its colors run at a higher rate: cleaner, for more CPU and a short delay "
          .. "REAPER compensates\nClick: off, 2x, 4x or 8x"))
      r.ImGui_DrawList_AddRectFilled(dl, qx0, qy0, qx1, qy0 + 12, osv > 0 and 0x7A7A7AFF or (qhov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
      local qt = osv > 0 and D.COMP_OS[osv] or "OS"
      r.ImGui_PushFont(ctx, font_bold, 10)
      local qw = r.ImGui_CalcTextSize(ctx, qt)
      r.ImGui_PopFont(ctx)
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, (qx0 + qx1 - qw) / 2, qy0 + 0.5, osv > 0 and 0x141414FF or 0x9A9A9AFF, qt)
      if qh and has then r.ImGui_OpenPopup(ctx, "##cosm") end
      if r.ImGui_BeginPopup(ctx, "##cosm") then
        for k = 0, 3 do
          if r.ImGui_MenuItem(ctx, k == 0 and "Oversampling off" or D.COMP_OS[k], nil, osv == k) then M.nset(tr, i, 24, k, "compressor oversampling") end
        end
        r.ImGui_EndPopup(ctx)
      end
    end
    local ax0, ay0 = ox0 + 6, Y(18) - 6             -- A (top left): auto make-up
    local ah, ahov = D.nhit("##camk", ax0, ay0, 12, 12, amk and "Auto make-up on: the level the compression takes off comes back\nClick: off"
      or "Auto make-up off\nClick: the level the compression takes off comes back by itself")
    r.ImGui_DrawList_AddRectFilled(dl, ax0, ay0, ax0 + 12, ay0 + 12, amk and 0x7A7A7AFF or (ahov and 0x3A3A3AFF or 0x2A2A2AFF), 2)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, ax0 + 3, ay0 + 0.5, amk and 0x141414FF or 0x9A9A9AFF, "A")
    if ah then M.nset(tr, i, 15, amk and 0 or 1, "compressor auto make-up") end
  end
end

---------------------------------------------------------------- Bit Limiter (Bitwig's Peak Limiter)
-- Drawn after the user's Bitwig screenshot, its pixels measured: one dark pane; the input meter
-- (two 10 px bars) with blue marks where limiting starts, the gain reduction meter (13 px) with its
-- -10 / -20 / -30 scale (0 dB at the top, 32 px per 10 dB there), the output peak in blue; Input
-- (dark, 0 in the middle), Release (light, orange) and Ceiling (dark, its blue arc from the right).
-- params: 0 input (-36..36), 1 release (0..1: 10 ms - 10 s, logarithmic), 2 ceiling (-36..0), 3 gain reduction, 4 / 5 in, 6 / 7 out
M.LIMW = 199
function D.lim_body(tr, i, guid, x, y, w, h, dl)
  if not S.lim_inst then S.lim_inst = true; M.install("lim") end
  local pt, pb = y + 3, y + h - 3
  local sy = (pb - pt) / 209
  local function Y(v) return pt + v * sy end
  local LBL = 0xB4B4B4FF
  local px0, px1 = x + 3, x + 196
  U.vpane(dl, px0, pt, px1, pb, 0x040404FF, 0x090909FF)
  local m0, m1 = Y(29), Y(142)
  local RANGE = 35.3                                -- (the meters: 0 dB at the top, -35 at the bottom)
  local function my(db) return m0 + (m1 - m0) * H.clamp(-db / RANGE, 0, 1) end
  local function ticks(xa, xb)
    for k = 1, 3 do
      local ty = my(-10 * k)
      r.ImGui_DrawList_AddRectFilled(dl, xa, ty - 0.5, xb, ty + 1, 0x1A1A1AFF)
    end
  end
  -- the input meter, and blue marks where limiting starts (the ceiling, less the input gain)
  local ing, ceil = pv(tr, i, 0), pv(tr, i, 2)
  local inl, inr = M.mfall(guid .. "li", pv(tr, i, 4)), M.mfall(guid .. "ri", pv(tr, i, 5))
  ticks(px0 + 14, px0 + 17); ticks(px0 + 45, px0 + 48)
  U.mbar(dl, px0 + 20, m0, px0 + 30, m1, inl, RANGE, guid .. "lil")
  U.mbar(dl, px0 + 31, m0, px0 + 41, m1, inr, RANGE, guid .. "lir")
  local ty = my(ceil - ing)
  r.ImGui_DrawList_AddRectFilled(dl, px0 + 8, ty - 1, px0 + 18, ty + 1, 0x25558FFF)
  r.ImGui_DrawList_AddRectFilled(dl, px0 + 44, ty - 1, px0 + 54, ty + 1, 0x25558FFF)
  -- the gain reduction meter, its scale, the output peak
  local gx0, gx1 = px0 + 156, px0 + 169
  local gr = M.mfall(guid .. "lg", -pv(tr, i, 3))
  do                                                -- the history between the meters (Bitwig's while playing)
    local hx0, hx1 = px0 + 62, px0 + 146
    local hcw = 2
    local hn = math.floor((hx1 - hx0) / hcw)
    local hs = M.hist(guid .. "l", math.max(pv(tr, i, 4), pv(tr, i, 5)), math.max(pv(tr, i, 6), pv(tr, i, 7)), -pv(tr, i, 3), hn)
    for k = 0, hn - 1 do
      local j = (hs.i - (hn - 1 - k)) % hn
      local cx0 = hx0 + k * hcw
      local iv, ov, gv = hs.a[j], hs.b[j], hs.c[j]
      if iv > -RANGE then r.ImGui_DrawList_AddRectFilled(dl, cx0, my(iv), cx0 + hcw, m1, 0x2A2A2AFF) end
      if ov > -RANGE then r.ImGui_DrawList_AddRectFilled(dl, cx0, my(ov), cx0 + hcw, m1, 0x5A5A5AFF) end
      if gv > 0.05 then
        r.ImGui_DrawList_AddRectFilled(dl, cx0, m0, cx0 + hcw, my(-gv), 0x5DB0F2FF)
        r.ImGui_DrawList_AddRectFilled(dl, cx0, m0, cx0 + hcw, math.min(my(-gv), m0 + 3), 0x2D5C85FF)
      end
    end
  end
  r.ImGui_DrawList_AddRectFilled(dl, gx0, m0, gx1, m1, 0x131313FF)
  if gr > 0.05 then r.ImGui_DrawList_AddRectFilled(dl, gx0, m0, gx1, my(-gr), 0x3586E5FF) end
  ticks(gx0 - 8, gx0 - 5); ticks(gx1 + 5, gx1 + 8)
  for k = 1, 3 do
    r.ImGui_DrawList_AddTextEx(dl, font, 11, gx1 + 5, my(-10 * k) - 6, 0x8A8A8AFF, tostring(-10 * k))
  end
  do
    local txt = M.grtxt(guid .. "l", gr)
    local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 13
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, (gx0 + gx1) / 2 - tw / 2, Y(10), 0x2F6FD0FF, txt)
  end
  r.ImGui_SetCursorScreenPos(ctx, gx0, m0)
  r.ImGui_InvisibleButton(ctx, "##lgr", gx1 - gx0, math.max(1, m1 - m0))
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, ("Gain reduction %.1f dB"):format(gr)) end
  -- the knobs
  local function db(v) return math.abs(v) < 0.05 and "0.0 dB" or ("%+.1f dB"):format(v) end
  D.bwknob(tr, i, 0, "##lin", dl, px0 + 30, Y(173), 15, "dark", "input", function() return "Input " .. db(pv(tr, i, 0)) .. " (drive into the limiter)" end, 0.5, true)
  D.bwlabel(dl, px0 + 30, Y(193), "Input", LBL)
  D.bwknob(tr, i, 1, "##lrel", dl, px0 + 98, Y(176), 12.5, "light", "release", function()
    local ms = 10 * 1000 ^ pv(tr, i, 1)
    return ms < 100 and ("Release %.1f ms"):format(ms) or ms < 1000 and ("Release %d ms"):format(math.floor(ms + 0.5)) or ("Release %.2f s"):format(ms / 1000)
  end, 1 / 3)
  D.bwlabel(dl, px0 + 98, Y(193), "Release", LBL)
  D.bwknob(tr, i, 2, "##lceil", dl, px0 + 162, Y(173), 15, "dark", "ceiling", function() return "Ceiling " .. db(pv(tr, i, 2)) .. " (nothing goes over it)" end, 1,
    false, 0x3586E5FF, 1)
  D.bwlabel(dl, px0 + 162, Y(193), "Ceiling", LBL)
end

---------------------------------------------------------------- the browser (Bitwig's)
-- One window for every "+": what to add, sorted as Bitwig's browser. Read straight from REAPER's
-- own files (no other script needed): reaper-vstplugins64.ini (VST / VST3, "!!!VSTi" =
-- instrument), reaper-clap-*.ini (per id "flags|name", 1 = instrument), reaper-jsfx.ini (NAME
-- path "JS: name"), reaper-fxtags.ini ([developer] / [category] per plug-in key), reaper-
-- fxfolders.ini (the user's folders: Name/Id, items typed 2 JS path, 3 VST path, 7 CLAP id,
-- 1048576 a search), [HiddenFX] left out.
local BR = {}
-- an ini as sections of key = value (lines kept in order too)
function BR.ini(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local secs, cur = {}, nil
  for line in f:lines() do
    line = line:gsub("\r$", "")
    local sec = line:match("^%[(.-)%]$")
    if sec then cur = { name = sec, kv = {}, order = {} }; secs[sec] = cur
    elseif cur then
      local k, v = line:match("^([^=]+)=(.*)$")
      if k then cur.kv[k] = v; cur.order[#cur.order + 1] = k end
    end
  end
  f:close()
  return secs
end
-- a VST file key / path to compare by: the file name, letters and digits only, lower case; a shell
-- plug-in keeps its "<id"
function BR.vkey(s)
  local base, shell = s:match("^(.-)(<%d+)$")
  base = (base or s):match("([^/\\]+)$") or base or s
  return base:lower():gsub("[^%w]", "") .. (shell or "")
end
function BR.jkey(s) return s:lower():gsub("\\", "/"):gsub("%.jsfx$", "") end
-- the whole catalogue (asked once; "Rescan" asks again)
function BR.load()
  if BR.cat then return BR.cat end
  local res = r.GetResourcePath()
  local list, byv, byj, byc = {}, {}, {}, {}
  local tags = BR.ini(res .. "/reaper-fxtags.ini") or {}
  local dev = tags.developer and tags.developer.kv or {}
  local cats = tags.category and tags.category.kv or {}
  local fold = BR.ini(res .. "/reaper-fxfolders.ini") or {}
  local hidden = {}
  for _, sn in ipairs({ "HiddenFX", "HiddenFX_AutoAdded" }) do
    for _, v in pairs(fold[sn] and fold[sn].kv or {}) do hidden[BR.jkey(v)] = true; hidden[BR.vkey(v)] = true; hidden[v] = true end
  end
  local function split_vendor(name, vendor)
    if vendor and vendor ~= "" then
      local s, e = name:find(" (" .. vendor .. ")", 1, true)
      if s then return (name:sub(1, s - 1) .. name:sub(e + 1)), vendor end
    end
    local base, v = name:match("^(.-)%s*%(([^()]*)%)%s*$")
    if base and v and not v:find("out$") and not v:find("^%d") then return base, v end
    return name, vendor or ""
  end
  local function catlist(key)
    local c = cats[key]
    local out = {}
    if c then for part in c:gmatch("[^|]+") do out[#out + 1] = part end end
    return out
  end
  local function push(e)
    e.nl = (e.name .. " " .. (e.vendor or "")):lower()
    list[#list + 1] = e
    return e
  end
  -- VST / VST3
  local vst = BR.ini(res .. "/reaper-vstplugins64.ini") or BR.ini(res .. "/reaper-vstplugins_arm64.ini") or BR.ini(res .. "/reaper-vstplugins.ini") or {}
  local vc = vst.vstcache
  for _, k in ipairs(vc and vc.order or {}) do
    local v = vc.kv[k]
    local nm = v:match("^[^,]*,[^,]*,(.*)$")
    if nm and nm ~= "" and not nm:find("^<") then
      local inst = nm:find("!!!VSTi", 1, true) ~= nil
      nm = nm:gsub("!!!VSTi", ""):gsub("^#", "")
      local fmt = k:lower():find("%.vst3") and "VST3" or "VST"
      local fkey = k:match("^(.-)<") or k
      if not (hidden[BR.vkey(k)]) then
        local disp, vendor = split_vendor(nm, dev[fkey] or dev[k])
        local e = push({ name = disp, vendor = vendor, fmt = fmt, inst = inst, add = fmt .. (inst and "i" or "") .. ": " .. nm,
          cats = catlist(fkey), file = k })
        byv[BR.vkey(k)] = byv[BR.vkey(k)] or {}
        table.insert(byv[BR.vkey(k)], e)
      end
    end
  end
  -- CLAP
  local cl = BR.ini(res .. "/reaper-clap-win64.ini") or BR.ini(res .. "/reaper-clap-x86_64.ini") or BR.ini(res .. "/reaper-clap-arm64.ini") or {}
  for sn, sec in pairs(cl) do
    for _, id in ipairs(sec.order) do
      if id ~= "_" then
        local fl, nm = sec.kv[id]:match("^(%d+)|(.*)$")
        if nm and not hidden[id] then
          local inst = (tonumber(fl) or 0) & 1 == 1
          local disp, vendor = split_vendor(nm, dev[id])
          byc[id] = push({ name = disp, vendor = vendor, fmt = "CLAP", inst = inst, add = "CLAP" .. (inst and "i" or "") .. ": " .. nm,
            cats = catlist(id), file = sn .. " / " .. id, cfile = sn })
        end
      end
    end
  end
  -- JS
  local jf = io.open(res .. "/reaper-jsfx.ini", "rb")
  if jf then
    for line in jf:lines() do
      line = line:gsub("\r$", "")
      local p, d = line:match('^NAME%s+"([^"]+)"%s+"([^"]*)"')
      if not p then p, d = line:match('^NAME%s+(%S+)%s+"([^"]*)"') end
      if p and not hidden[BR.jkey(p)] then
        local parts = {}
        for seg in p:gmatch("[^/\\]+") do parts[#parts + 1] = seg end
        local folder = #parts > 2 and parts[#parts - 1] or nil
        local e = push({ name = (d:gsub("^JS:%s*", "")), vendor = #parts > 1 and parts[1] or "", fmt = "JS", inst = false,
          add = "JS: " .. p, cats = folder and { folder } or {}, file = p, midi = p:lower():find("midi") ~= nil })
        byj[BR.jkey(p)] = e
      end
    end
    jf:close()
  end
  -- kinds: instruments, note FX (MIDI), audio FX
  for _, e in ipairs(list) do
    local midi = e.midi
    for _, c in ipairs(e.cats) do if c:lower():find("midi") then midi = true end end
    e.kind = e.inst and "inst" or (midi and "note" or "fx")
    e.key = e.add
  end
  -- FX chains and track templates: the files in REAPER's own folders (subfolders too)
  local function walk(root, ext, out, rel)
    local dir = root .. (rel ~= "" and ("/" .. rel) or "")
    local k = 0
    while true do
      local f = r.EnumerateFiles(dir, k)
      if not f then break end
      if f:lower():sub(-#ext) == ext then out[#out + 1] = (rel ~= "" and (rel .. "/") or "") .. f end
      k = k + 1
    end
    k = 0
    while true do
      local sd = r.EnumerateSubdirectories(dir, k)
      if not sd then break end
      walk(root, ext, out, (rel ~= "" and (rel .. "/") or "") .. sd)
      k = k + 1
    end
  end
  local chains, tpls = {}, {}
  if r.EnumerateFiles then
    walk(res .. "/FXChains", ".rfxchain", chains, "")
    walk(res .. "/TrackTemplates", ".rtracktemplate", tpls, "")
  end
  for _, rel in ipairs(chains) do
    local sub = rel:match("^(.*)/[^/]*$")
    local nm = (rel:match("([^/]*)$") or rel):gsub("%.[Rr][Ff][Xx][Cc][Hh][Aa][Ii][Nn]$", "")
    list[#list + 1] = { name = nm, vendor = "", dir = sub or "", fmt = "FX Chain", kind = "chain", cats = { sub or "FX Chains" },
      add = rel, file = rel, loc = "FX Chains", key = "chain:" .. rel, nl = (nm .. " " .. (sub or "")):lower() }
  end
  for _, rel in ipairs(tpls) do
    local sub = rel:match("^(.*)/[^/]*$")
    local nm = (rel:match("([^/]*)$") or rel):gsub("%.[Rr][Tt][Rr][Aa][Cc][Kk][Tt][Ee][Mm][Pp][Ll][Aa][Tt][Ee]$", "")
    list[#list + 1] = { name = nm, vendor = "", dir = sub or "", fmt = "Track Template", kind = "tpl", cats = { sub or "Track Templates" },
      add = res .. "/TrackTemplates/" .. rel, file = rel, loc = "Track Templates", key = "tpl:" .. rel, nl = (nm .. " " .. (sub or "")):lower() }
  end
  table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
  -- the user's folders
  local folders = {}
  local fs = fold.Folders and fold.Folders.kv or {}
  for n = 0, 999 do
    local nm, id = fs["Name" .. n], fs["Id" .. n]
    if not nm then break end
    local sec = fold["Folder" .. (id or n)]
    local items, smart = {}, {}
    if sec then
      local cnt = tonumber(sec.kv.Nb) or 0
      for k = 0, cnt - 1 do
        local it, ty = sec.kv["Item" .. k], tonumber(sec.kv["Type" .. k] or "")
        if it then
          if ty == 2 then local e = byj[BR.jkey(it)]; if e then items[e] = true end
          elseif ty == 3 then for _, e in ipairs(byv[BR.vkey(it)] or {}) do items[e] = true end
          elseif ty == 7 then local e = byc[it]; if e then items[e] = true end
          elseif ty == 1048576 then smart[#smart + 1] = it:lower() end
        end
      end
    end
    folders[#folders + 1] = { name = nm, items = items, smart = smart }
  end
  -- the filter values present
  local catset, venset = {}, {}
  for _, e in ipairs(list) do
    for _, c in ipairs(e.cats) do catset[c] = (catset[c] or 0) + 1 end
    if e.vendor ~= "" then venset[e.vendor] = (venset[e.vendor] or 0) + 1 end
  end
  local function keys(t) local o = {}; for k in pairs(t) do o[#o + 1] = k end; table.sort(o, function(a, b) return a:lower() < b:lower() end); return o end
  BR.cat = { list = list, folders = folders, cats = keys(catset), vendors = keys(venset) }
  return BR.cat
end
-- Folder > Disk: the plug-ins' folders on disk. REAPER's lists keep only file names, so the folders
-- REAPER scans (reaper.ini vstpath64, plus the usual CLAP folders) are walked once, when Disk is
-- first shown, and kept in Data/TK Theme Bit/plugin_dirs.txt (key TAB folder); Rescan reads them again.
-- A folder is "<root>/<sub>/...", the root by its own name ("VST3", "VstPlugins")
BR.dfile = r.GetResourcePath() .. "/Data/TK Theme Bit/plugin_dirs.txt"
function BR.disk_roots()
  local paths, out, seen, names = {}, {}, {}, {}
  -- (every vstpath key: vstpath64, vstpath_arm64 on Apple silicon, vstpath for 32-bit; a folder
  -- read twice is read once. Lines may end in \r, paths may carry spaces or quotes)
  local f = io.open(r.get_ini_file(), "rb")
  local vps = {}
  if f then
    for line in f:lines() do
      local key, v = line:gsub("\r$", ""):match("^(vstpath[%w_]*)=(.*)$")
      if key and not vps[key] then vps[key] = v; vps[#vps + 1] = key end
    end
    f:close()
  end
  table.sort(vps, function(a, b) return (a == "vstpath64" and 0 or a == "vstpath" and 2 or 1) < (b == "vstpath64" and 0 or b == "vstpath" and 2 or 1) end)
  for _, key in ipairs(vps) do
    for pth in (vps[key] .. ";"):gmatch("([^;]*);") do
      pth = pth:match("^%s*\"?(.-)\"?%s*$")
      if pth ~= "" then paths[#paths + 1] = pth end
    end
  end
  local win = r.GetOS():find("Win") ~= nil
  if win then
    paths[#paths + 1] = "%COMMONPROGRAMFILES%/CLAP"
    paths[#paths + 1] = "%LOCALAPPDATA%/Programs/Common/CLAP"
  else
    for _, d in ipairs({ "/Library/Audio/Plug-Ins/VST", "/Library/Audio/Plug-Ins/VST3", "/Library/Audio/Plug-Ins/CLAP" }) do
      paths[#paths + 1] = d; paths[#paths + 1] = (os.getenv("HOME") or "") .. d
    end
  end
  paths[#paths + 1] = r.GetExePath() .. "/Plugins/FX"  -- (REAPER's own: ReaComp, ReaEQ, ...)
  if not win then paths[#paths + 1] = r.GetExePath() .. "/REAPER.app/Contents/Plugins/FX" end
  for _, pth in ipairs(paths) do
    pth = pth:gsub("%%([%w_%(%)]+)%%", function(v) return os.getenv(v) or ("%" .. v .. "%") end):gsub("\\", "/"):gsub("/+$", "")
    local k = win and pth:lower() or pth
    if pth ~= "" and not pth:find("%", 1, true) and not seen[k] then
      seen[k] = true
      local nm = pth:match("([^/]+)$") or pth
      if pth:match("/Plugins/FX$") then nm = "REAPER" end
      if nm:match("^%a:$") then nm = "Drive " .. nm end   -- (a whole drive: "D:")
      if names[nm] then nm = nm .. " (" .. ((pth:match("([^/]+)/[^/]+$")) or "2") .. ")" end
      names[nm] = true
      out[#out + 1] = { path = pth, name = nm }
    end
  end
  return out
end
-- file key -> folder, read from the cache or the disk
-- BR.droots: what was read, { { path, name, n (plug-ins found), ok (the folder could be read) } }
function BR.disk_map()
  if BR.dmap then return BR.dmap end
  local m = {}
  local f = io.open(BR.dfile, "rb")
  if f then
    BR.droots = {}
    for line in f:lines() do
      line = line:gsub("\r$", "")
      local rp, rn, rc, rok = line:match("^#root\t([^\t]*)\t([^\t]*)\t(%d+)\t(%d)$")
      if rp then
        BR.droots[#BR.droots + 1] = { path = rp, name = rn, n = tonumber(rc), ok = rok == "1" }
      else
        local k, d = line:match("^([^\t]+)\t(.*)$")
        if k then m[k] = d end
      end
    end
    f:close()
    BR.dmap = m
    return m
  end
  local n = 0
  local BUNDLE = { vst3 = true, clap = true, vst = true, component = true }
  local PLUG = { dll = true, vst3 = true, clap = true, so = true }
  local function walk(root, rel, depth)
    if depth > 32 or n > 50000 then return end
    local dir = root.path .. (rel ~= "" and ("/" .. rel) or "")
    local here = root.name .. (rel ~= "" and ("/" .. rel) or "")
    local k = 0
    while true do
      local fn = r.EnumerateFiles(dir, k)
      if not fn then break end
      local ext = (fn:match("%.([^.]+)$") or ""):lower()
      if PLUG[ext] then
        local key = BR.vkey(fn)
        if not m[key] then m[key] = here end
        n = n + 1
      end
      k = k + 1
    end
    k = 0
    while true do
      local sd = r.EnumerateSubdirectories(dir, k)
      if not sd then break end
      local ext = (sd:match("%.([^.]+)$") or ""):lower()
      if BUNDLE[ext] then                             -- (a bundle: the plug-in itself, not a folder)
        local key = BR.vkey(sd)
        if not m[key] then m[key] = here end
        n = n + 1
      else
        walk(root, (rel ~= "" and (rel .. "/") or "") .. sd, depth + 1)
      end
      k = k + 1
    end
  end
  BR.droots = {}
  for _, root in ipairs(BR.disk_roots()) do
    r.EnumerateFiles(root.path, -1)                   -- (REAPER keeps a cache: read the folder again)
    local n0 = n
    walk(root, "", 0)
    root.n = n - n0
    root.ok = r.EnumerateFiles(root.path, 0) ~= nil or r.EnumerateSubdirectories(root.path, 0) ~= nil
    BR.droots[#BR.droots + 1] = root
  end
  r.RecursiveCreateDirectory(BR.dfile:match("^(.*)/[^/]+$"), 0)
  local wf = io.open(BR.dfile, "wb")
  if wf then
    for _, rt in ipairs(BR.droots) do wf:write("#root\t", rt.path, "\t", rt.name, "\t", rt.n, "\t", rt.ok and 1 or 0, "\n") end
    for k, d in pairs(m) do wf:write(k, "\t", d, "\n") end
    wf:close()
  end
  BR.dmap = m
  return m
end
-- under Folder > Disk (Alain): how many plug-ins of the list have a folder on disk, and on hover the
-- folders that were read with what each gave, so a missing folder can be seen (and Rescan tried)
function BR.disk_note(vdl, base, y)
  local tot, got = 0, 0
  for _, e in ipairs(base) do
    if e.fmt == "VST" or e.fmt == "VST3" or e.fmt == "CLAP" then
      tot = tot + 1
      if e.ddir then got = got + 1 end
    end
  end
  if tot == 0 or got == tot then return end
  local wx, wy = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_SetCursorPosY(ctx, y + 4)
  local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  r.ImGui_InvisibleButton(ctx, "##brdnote", math.max(1, w - 4), 32)
  local txt = got == 0 and "No plug-in found on disk" or ((tot - got) .. " of " .. tot .. " not found on disk")
  r.ImGui_DrawList_AddTextEx(vdl, font, 11, x0 + 8, y0 + 2, 0xD9A441FF, txt)
  r.ImGui_DrawList_AddTextEx(vdl, font, 10, x0 + 8, y0 + 17, 0x7A7A7AFF, "Hover: the folders read")
  if r.ImGui_IsItemHovered(ctx) then
    local t = { "Folders read (from REAPER's VST paths, Preferences > Plug-ins > VST):" }
    for _, rt in ipairs(BR.droots or {}) do
      t[#t + 1] = ("  %s  -  %s"):format(rt.path, rt.ok and (rt.n .. " plug-ins") or "could not be read")
    end
    if #(BR.droots or {}) == 0 then t[#t + 1] = "  (Rescan to list them)" end
    t[#t + 1] = ""
    t[#t + 1] = "Not found: plug-ins outside these folders. After installing or moving plug-ins: Rescan."
    r.ImGui_SetTooltip(ctx, table.concat(t, "\n"))
  end
  r.ImGui_SetCursorScreenPos(ctx, wx, wy)
end
-- every plug-in of the catalogue its folder on disk (e.ddir; JS: "JS/<its folder>"); nil: not found
function BR.disk_apply(cat)
  if cat.disk then return end
  local m = BR.disk_map()
  for _, e in ipairs(cat.list) do
    if e.fmt == "VST" or e.fmt == "VST3" then e.ddir = m[BR.vkey(e.file:match("^(.-)<%d+$") or e.file)]
    elseif e.fmt == "CLAP" and e.cfile then e.ddir = m[BR.vkey(e.cfile)]
    elseif e.fmt == "JS" and e.file then e.ddir = "JS" .. (e.file:gsub("\\", "/"):match("^(.*)/[^/]*$") and ("/" .. e.file:gsub("\\", "/"):match("^(.*)/[^/]*$")) or "") end
  end
  cat.disk = true
end
-- the user's collections (Bitwig's star and coloured dots) and recent picks, in
-- Data/TK Theme Bit/browser.json: { "version": 1, "coll": { "<key>": [ 1, 3 ] }, "recent": [ "<key>" ] }
BR.file = r.GetResourcePath() .. "/Data/TK Theme Bit/browser.json"
BR.COLL = { { "Favorites", 0xF2C94CFF, true }, { "Red", 0xE8584AFF }, { "Orange", 0xF29A2EFF }, { "Yellow", 0xF2D84AFF },
  { "Green", 0x5CC86AFF }, { "Blue", 0x4AA3E0FF }, { "Purple", 0xB46CF0FF } }
-- a collection's name: your own (browser.json "cname", Bitwig lets you name them), else its colour's
function BR.cname(n)
  local own = (BR.data().cname or {})[tostring(n)]
  return (own and own ~= "") and own or (BR.COLL[n] and BR.COLL[n][1] or "?")
end
function BR.cname_set(n, name)
  local d = BR.data()
  d.cname = d.cname or {}
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  d.cname[tostring(n)] = name ~= "" and name ~= BR.COLL[n][1] and name or nil
  BR.save()
end
function BR.data()
  if BR.dat then return BR.dat end
  local d
  local f = io.open(BR.file, "rb")
  if f then
    local ok, v = pcall(J.dec, f:read("*a"))
    f:close()
    if ok and type(v) == "table" then d = v end
  end
  d = d or {}
  d.version, d.coll, d.recent = d.version or 1, d.coll or {}, d.recent or {}
  BR.dat = d
  return d
end
function BR.save()
  r.RecursiveCreateDirectory(BR.file:match("^(.*)/"), 0)
  local f = io.open(BR.file, "wb")
  if not f then H.say("could not write " .. BR.file); return end
  f:write(J.enc(BR.dat), "\n")
  f:close()
end
function BR.in_coll(key, n)
  for _, c in ipairs(BR.data().coll[key] or {}) do if c == n then return true end end
  return false
end
function BR.toggle_coll(key, n)
  local d = BR.data()
  local l = d.coll[key] or {}
  local found
  for k, c in ipairs(l) do if c == n then found = k end end
  if found then table.remove(l, found) else l[#l + 1] = n; table.sort(l) end
  d.coll[key] = #l > 0 and l or nil
  BR.ver = (BR.ver or 0) + 1
  BR.save()
end
function BR.touch(e)
  local d = BR.data()
  d.count = d.count or {}                         -- (how often it was picked: Most used)
  d.count[e.key] = (d.count[e.key] or 0) + 1
  for k = #d.recent, 1, -1 do if d.recent[k] == e.key then table.remove(d.recent, k) end end
  table.insert(d.recent, 1, e.key)
  while #d.recent > 40 do table.remove(d.recent) end
  BR.ver = (BR.ver or 0) + 1
  BR.save()
end
-- a plug-in's presets without loading it, from the files REAPER keeps in its presets folder: your own
-- ("vst3-Diva(x64).ini": [PresetN] Name=) and the plug-in's programs ("...-builtin.ini": [factory]).
-- Entries as the browser's, with of = the plug-in and preset = the name
function BR.pkey(fmt, stem) return fmt .. "|" .. stem:lower():gsub("[^a-z0-9]", "") end
function BR.preset_files()
  if BR.pfiles then return BR.pfiles end
  local m, k = {}, 0
  local dir = r.GetResourcePath() .. "/presets"
  while true do
    local f = r.EnumerateFiles(dir, k)
    if not f then break end
    local fmt, stem = f:match("^(%a+3?)%-(.*)%.ini$")
    if fmt then
      local fac = stem:match("^(.*)%-builtin$")
      local key = BR.pkey(fmt:lower(), fac or stem)
      m[key] = m[key] or {}
      table.insert(m[key], { path = dir .. "/" .. f, factory = fac ~= nil })
    end
    k = k + 1
  end
  BR.pfiles = m
  return m
end
-- a program list's empty places and MIDI program changes: names a plug-in gives for want of presets
-- (Arturia's "ProgramList Ch1: ProgramChange 1", "Program 12", "MIDI Channel 3: Program 5", "- Empty")
function BR.no_preset(nm)
  local t = nm:lower():gsub("%d+", "#"):gsub("^%s+", ""):gsub("%s+$", "")
  return t == "" or t:find("^%-+$") ~= nil or t:find("programchange", 1, true) ~= nil or t:find("program change", 1, true) ~= nil
    or t:find("midi channel", 1, true) ~= nil or t:find("midi program", 1, true) ~= nil or t:find("channel programs", 1, true) ~= nil
    or t:find("^prog[ram]*%.? ?#$") ~= nil or t:find("^preset ?#$") ~= nil or t:find("^untitled ?#?$") ~= nil or t:find("^set list slot ?#$") ~= nil
    or t:find("empty$") ~= nil or t == "no sound" or t == "unnamed pattern" or t == "unnamed"
end
function BR.presets(e)
  if e.plist then return e.plist end
  local out, seen = {}, {}
  e.plist = out
  if e.loc == "Devices" or e.of or not (e.fmt == "VST" or e.fmt == "VST3" or e.fmt == "JS" or e.fmt == "CLAP") then return out end
  local key
  if e.fmt == "JS" then key = BR.pkey("js", e.file)
  elseif e.fmt == "CLAP" then key = BR.pkey("clap", e.file:match("/ (.*)$") or e.file)
  else
    local stem, shell = e.file:match("^(.-)(<%d+)$")
    stem = (stem or e.file):gsub("%.[Vv][Ss][Tt]3$", ""):gsub("%.[Dd][Ll][Ll]$", ""):gsub("%.vst$", ""):gsub("%.so$", "")
    key = BR.pkey(e.fmt:lower(), stem .. (shell or ""))
  end
  local function add(nm, fac, pos, path)
    if nm == "" or seen[nm] or (fac and BR.no_preset(nm)) then return end
    seen[nm] = true
    out[#out + 1] = { name = nm, preset = nm, of = e, kind = e.kind, fmt = fac and "Factory" or "User", vendor = e.vendor,
      cats = { fac and "Factory" or "User" }, key = e.key, pos = pos, file = e.file, loc = e.loc or "Plug-ins", nl = nm:lower(), plist = {},
      ppath = path }
  end
  for _, pf in ipairs(BR.preset_files()[key] or {}) do
    local secs = BR.ini(pf.path) or {}
    if pf.factory then
      local kv = secs.factory and secs.factory.kv or {}
      local cnt, num = tonumber(kv.preset_cnt) or 0, 0
      for n = 1, cnt do if (kv[("%05d"):format(n)] or ""):find("^%s*%d+%s*$") then num = num + 1 end end
      for n = 1, cnt do
        local nm = kv[("%05d"):format(n)] or ""    -- (only numbers: places, unless one among real names: "303")
        if not (num * 2 > cnt and nm:find("^%s*%d+%s*$")) then add(nm, true, n - 1) end
      end
    else
      local n = secs.General and tonumber(secs.General.kv.NbPresets) or 0
      for k = 0, n - 1 do
        local sec = secs["Preset" .. k]
        if sec and sec.kv.Name then add(sec.kv.Name, false, k, pf.path) end
      end
    end
  end
  table.sort(out, function(a, b)                  -- (your own first)
    if a.fmt ~= b.fmt then return a.fmt == "User" end
    return a.nl < b.nl
  end)
  return out
end
-- Delete in the browser: an FX chain (with its .tkbit) or a track template goes to
-- Data/TK Theme Bit/Deleted (move it back to have it again); one of your own presets goes out of its
-- plug-in's preset file (a copy of that file goes to Deleted first). Factory presets stay
function BR.trash_dir()
  local d = r.GetResourcePath() .. "/Data/TK Theme Bit/Deleted"
  r.RecursiveCreateDirectory(d, 0)
  return d
end
function BR.move(from, to)
  if os.rename(from, to) then return true end
  local f = io.open(from, "rb")                     -- (another drive: copy, then remove)
  local d = f and f:read("a")
  if f then f:close() end
  local o = d and io.open(to, "wb")
  if not o then return false end
  o:write(d); o:close()
  return os.remove(from) and true or false
end
BR.TRASH_INDEX = "index.txt"
function BR.trash_index_read(dir)
  local t = {}
  local f = io.open(dir .. "/" .. BR.TRASH_INDEX, "rb")
  if not f then return t end
  for line in f:read("a"):gmatch("[^\r\n]+") do
    local nm, orig = line:match("^(.-)\t(.+)$")
    if nm then t[nm] = orig end
  end
  f:close()
  return t
end
function BR.trash_index_write(dir, t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  if #keys == 0 then os.remove(dir .. "/" .. BR.TRASH_INDEX); return end
  local f = io.open(dir .. "/" .. BR.TRASH_INDEX, "wb")
  if not f then return end
  for _, k in ipairs(keys) do f:write(k, "\t", t[k], "\n") end
  f:close()
end
-- into Deleted (as name, or its own name; a clash gets the date in it); remembers where it came from.
-- Gives the name it has in Deleted
function BR.trash(path, name)
  local dir = BR.trash_dir()
  name = name or path:match("([^/\\]+)$") or "file"
  if r.file_exists(dir .. "/" .. name) then name = name:gsub("(%.[^.]+)$", os.date(" %Y-%m-%d %H%M%S") .. "%1") end
  if not BR.move(path, dir .. "/" .. name) then return nil end
  local t = BR.trash_index_read(dir)
  t[name] = path
  BR.trash_index_write(dir, t)
  BR.tlist = nil
  return name
end
-- what is in Deleted: { name, path, kind, tkbit = name of its .tkbit or nil, orig = where it came from }
-- (a chain's .tkbit rides along with it)
function BR.trash_kind(nm)
  local x = nm:lower()
  if x:match("%.rfxchain$") then return "FX chain"
  elseif x:match("%.rtracktemplate$") then return "Track template"
  elseif x:match("%.bak$") then return "Preset file (copy)"
  elseif x:match("%.tkbit$") then return "Bit data" end
  return "File"
end
function BR.trash_fold(names, idx)
  local have, out = {}, {}
  for _, nm in ipairs(names) do have[nm] = true end
  for _, nm in ipairs(names) do
    if nm ~= BR.TRASH_INDEX and not (nm:lower():match("%.tkbit$") and have[nm:sub(1, -7)]) then
      out[#out + 1] = { name = nm, kind = BR.trash_kind(nm), orig = idx[nm],
        tkbit = have[nm .. ".tkbit"] and (nm .. ".tkbit") or nil }
    end
  end
  table.sort(out, function(a, c) return a.name:lower() < c.name:lower() end)
  return out
end
function BR.trash_list()
  if BR.tlist then return BR.tlist end
  local dir = BR.trash_dir()
  r.EnumerateFiles(dir, -1)                         -- (REAPER keeps a cache: read the folder again)
  local names, i = {}, 0
  while true do
    local nm = r.EnumerateFiles(dir, i)
    if not nm then break end
    names[#names + 1] = nm
    i = i + 1
  end
  BR.tlist = BR.trash_fold(names, BR.trash_index_read(dir))
  for _, it in ipairs(BR.tlist) do it.path = dir .. "/" .. it.name end
  return BR.tlist
end
-- the bin as entries of the browser's list (kind "bin"; tk = the file in Deleted)
function BR.trash_entries()
  local out = {}
  for _, it in ipairs(BR.trash_list()) do
    local nm = it.name:gsub("%.[Rr][Ff][Xx][Cc][Hh][Aa][Ii][Nn]$", ""):gsub("%.[Rr][Tt][Rr][Aa][Cc][Kk][Tt][Ee][Mm][Pp][Ll][Aa][Tt][Ee]$", "")
    out[#out + 1] = { name = nm, key = "bin:" .. it.name, kind = "bin", tk = it, nl = nm:lower(), cats = { it.kind },
      fmt = it.kind, loc = "Deleted", file = "Deleted/" .. it.name,
      tile = it.kind == "FX chain" and "chain" or it.kind == "Track template" and "tpl" or "bin",
      what = not BR.can_restore(it) and "A copy of a plug-in's preset file, made when you deleted one of its presets: delete it when you no longer need it."
        or ((it.orig and ("From " .. it.orig) or "Where it came from is not known: Restore puts it at the top of its folder.")
        .. (it.tkbit and "\nWith its Bit data (modulators, links)." or "")) }
  end
  return out
end
function BR.trash_changed()
  BR.tlist, BR.cat, BR.pfiles, BR.chinfo, BR.knownidx = nil, nil, nil, nil, nil
  local b = S.br
  if b then
    b.sel = nil
    if b.cA then b.cA.sig = nil end
    if b.cC then b.cC.sig = nil end
  end
end
-- back to where it came from (a chain with its .tkbit). Not a preset file's copy: it would undo
-- what you changed in that plug-in's presets since
function BR.can_restore(it)
  return it.kind == "FX chain" or it.kind == "Track template"
end
function BR.trash_restore(it)
  local res = r.GetResourcePath()
  local to = it.orig or ((it.kind == "FX chain" and (res .. "/FXChains/") or (res .. "/TrackTemplates/")) .. it.name)
  if r.file_exists(to) then
    r.ShowMessageBox("There is already a file at\n" .. to .. "\n\nRename or move that one first.", "Restore", 0)
    return
  end
  local folder = to:match("^(.*)[/\\][^/\\]+$")
  if folder then r.RecursiveCreateDirectory(folder, 0) end
  if not BR.move(it.path, to) then H.say("could not move " .. it.name .. " back"); return end
  if it.tkbit and not r.file_exists(to .. ".tkbit") then BR.move(it.path .. ".tkbit", to .. ".tkbit") end
  local dir = BR.trash_dir()
  local t = BR.trash_index_read(dir)
  t[it.name] = nil
  if it.tkbit then t[it.tkbit] = nil end
  BR.trash_index_write(dir, t)
  BR.trash_changed()
  H.say("restored " .. it.name)
end
function BR.trash_erase(list, ask)
  if #list == 0 then return end
  local msg = #list == 1 and ("Delete \"" .. list[1].name .. "\" for good?")
    or ("Delete all " .. #list .. " files in the bin for good?")
  if ask and r.ShowMessageBox(msg .. "\n\nThis cannot be undone.", "Delete for good", 1) ~= 1 then return end
  local dir = BR.trash_dir()
  local t = BR.trash_index_read(dir)
  for _, it in ipairs(list) do
    os.remove(it.path)
    if it.tkbit then os.remove(it.path .. ".tkbit") end
    t[it.name] = nil
    if it.tkbit then t[it.tkbit] = nil end
  end
  BR.trash_index_write(dir, t)
  BR.tlist = nil
  if S.br then S.br.sel = nil end
end
-- take preset number idx out of a REAPER preset file ([General] NbPresets, [Preset0] ...): the ones
-- after it move up one
function BR.preset_cut(text, idx)
  local crlf = text:find("\r\n", 1, true) and "\r\n" or "\n"
  local blocks, cur = {}, { lines = {} }
  blocks[1] = cur
  for line in (text:gsub("\r\n", "\n") .. "\n"):gmatch("(.-)\n") do
    local h = line:match("^%[(.-)%]%s*$")
    if h then cur = { head = h, lines = {} }; blocks[#blocks + 1] = cur
    else cur.lines[#cur.lines + 1] = line end
  end
  local out, found = {}, false
  for _, bl in ipairs(blocks) do
    local n = bl.head and tonumber(bl.head:match("^Preset(%d+)$"))
    if n == idx then found = true
    else
      if bl.head then out[#out + 1] = "[" .. ((n and n > idx) and ("Preset" .. (n - 1)) or bl.head) .. "]" end
      for _, l in ipairs(bl.lines) do
        if bl.head == "General" then
          local c = l:match("^NbPresets=(%d+)%s*$")
          if c then l = "NbPresets=" .. math.max(0, tonumber(c) - 1) end
        end
        out[#out + 1] = l
      end
    end
  end
  if not found then return nil end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return table.concat(out, crlf) .. crlf
end
function BR.can_delete(e)
  return e and (((e.kind == "chain" or e.kind == "tpl") and not e.of and e.add)
    or (e.of and e.fmt == "User" and e.ppath and e.pos) or e.mpre) and true or false
end
function BR.delete(e)
  local b = S.br
  local what = e.mpre and "your modulator preset" or e.of and ("your preset of " .. e.of.name)
    or e.kind == "chain" and "the FX chain" or "the track template"
  if r.ShowMessageBox("Delete " .. what .. " \"" .. e.name .. "\"?" .. ((e.of or e.mpre) and ""
    or "\n\nIt goes to the bin (Deleted, the bottom tile on the left), where you can restore it."), "Delete", 1) ~= 1 then return end
  local res = r.GetResourcePath()
  if e.mpre then
    local d = MP.load()
    for k, pr in ipairs(d.presets) do if pr == e.mpre then table.remove(d.presets, k); break end end
    MP.save()
  elseif e.of then
    local f = io.open(e.ppath, "rb")
    local text = f and f:read("a")
    if f then f:close() end
    local cut = text and BR.preset_cut(text, e.pos)
    if not cut then H.say("could not find that preset in its file"); return end
    local bk = io.open(BR.trash_dir() .. "/" .. (e.ppath:match("([^/\\]+)$") or "presets.ini") .. os.date(" %Y-%m-%d %H%M%S") .. ".bak", "wb")
    if bk then bk:write(text); bk:close() end
    BR.tlist = nil
    local o = io.open(e.ppath, "wb")
    if not o then H.say("could not write " .. e.ppath); return end
    o:write(cut); o:close()
    e.of.plist = nil
  else
    local path = e.kind == "chain" and (res .. "/FXChains/" .. e.add) or e.add   -- (a template's add is its full path)
    local tn = BR.trash(path)
    if not tn then H.say("could not move " .. e.name); return end
    if e.kind == "chain" and r.file_exists(path .. ".tkbit") then BR.trash(path .. ".tkbit", tn .. ".tkbit") end
    BR.cat, BR.pfiles, BR.chinfo, BR.knownidx = nil, nil, nil, nil
  end
  if b then
    if b.cA then b.cA.sig = nil end
    if b.cC then b.cC.sig = nil end
    if b.sel == e then b.sel = nil end
  end
  BR.mods = nil
  H.say("deleted " .. e.name)
end
-- every FX on the track (in containers too): GUID -> address
function BR.fx_set(tr)
  local set = {}
  local function walk(a)
    local g = r.TrackFX_GetFXGUID(tr, a)
    if g then set[g] = a end
    for j = 0, (F.ccount(tr, a) or 0) - 1 do
      local c = F.citem(tr, a, j)
      if c then walk(c) end
    end
  end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do walk(i) end
  return set
end
-- a preset on a plug-in that was only just loaded: many are not ready yet, or take it and then start
-- with their own. So it is set, looked at after a moment, and set again (by name, then by its number)
BR.pp = {}
function BR.pp_add(tr, g, pr)
  BR.pp[#BR.pp + 1] = { tr = tr, g = g, pr = pr, n = 0, at = 0 }
end
function BR.pp_tick()
  local now = r.time_precise()
  for k = #BR.pp, 1, -1 do
    local q = BR.pp[k]
    if now >= q.at then
      local a = r.ValidatePtr(q.tr, "MediaTrack*") and F.find(q.tr, q.g)
      local pr = q.pr
      local function is()
        local _, nm = r.TrackFX_GetPreset(q.tr, a, "")
        return nm == pr.preset
      end
      if not a then table.remove(BR.pp, k)
      elseif q.n >= 2 and is() then                 -- (it stayed)
        table.remove(BR.pp, k)
        if q.done then q.done() end
      else
        q.n = q.n + 1
        if q.n <= 3 then
          if not (q.n > 1 and is()) then r.TrackFX_SetPreset(q.tr, a, pr.preset) end
        elseif q.n <= 5 and pr.pos then             -- (your own come before the plug-in's in REAPER's list)
          local nu = 0
          for _, o in ipairs(pr.of.plist or {}) do if o.fmt == "User" then nu = nu + 1 end end
          r.TrackFX_SetPresetByIndex(q.tr, a, pr.fmt == "Factory" and q.n == 4 and nu + pr.pos or pr.pos)
        else
          local _, nm = r.TrackFX_GetPreset(q.tr, a, "")
          local _, cnt = r.TrackFX_GetPresetIndex(q.tr, a)
          H.say(("could not load the preset %s (REAPER: %s presets, now \"%s\")"):format(pr.preset, tostring(cnt), nm))
          table.remove(BR.pp, k)
        end
        q.at = now + (q.n == 1 and 0.15 or 0.4)
      end
    end
  end
end
-- the preset pr (an entry of BR.presets) on the FX that came on since before
function BR.put_preset(tr, before, pr)
  for g, a in pairs(BR.fx_set(tr)) do
    if not before[g] then
      local _, nm = r.TrackFX_GetFXName(tr, a, "")
      local ok, on = r.TrackFX_GetNamedConfigParm(tr, a, "original_name")
      if nm:find(pr.of.name, 1, true) or (ok and on:find(pr.of.name, 1, true)) then
        BR.pp_add(tr, g, pr)
        BR.pp_tick()
        return
      end
    end
  end
  H.say("preset " .. pr.preset .. ": the plug-in was not found")
end

-- the live preview: a hidden track with TK Bit Preview (the notes) and the instrument; it goes when the
-- browser closes (one left over by a crash goes when a browser opens)
BR.pv = {}
function BR.pv_track()
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    local _, v = r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PREVIEW", "", false)
    if v == "1" then return t end
  end
end
-- every hidden preview track (a template's preview brings one per track of it)
function BR.pv_tracks()
  local out = {}
  for k = r.CountTracks(0) - 1, 0, -1 do
    local t = r.GetTrack(0, k)
    local _, v = r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PREVIEW", "", false)
    if v == "1" then out[#out + 1] = t end
  end
  return out
end
function BR.pv_stop()
  local was = BR.pv.kind == "tplitems"
  BR.pv = {}
  if was then r.CSurf_OnStop() end
  local ts = BR.pv_tracks()
  if #ts > 0 then
    r.PreventUIRefresh(1)
    for _, t in ipairs(ts) do r.DeleteTrack(t) end   -- (its send from the track goes with it)
    r.PreventUIRefresh(-1)
    r.TrackList_AdjustWindows(false)
  end
  BR.cp_restore()
end
-- when the script ends: first the track's own way out back, then the send off, then the hidden track
-- away, each step on its own (an error in one does not stop the others), without redrawing the lists
function BR.pv_exit()
  local was = BR.pv.kind == "tplitems"
  BR.pv = {}
  if was then pcall(r.CSurf_OnStop) end
  pcall(BR.cp_restore)
  for _, t in ipairs(BR.pv_tracks()) do
    pcall(function()
      for i = r.GetTrackNumSends(t, -1) - 1, 0, -1 do r.RemoveTrackSend(t, -1, i) end
    end)
    pcall(r.DeleteTrack, t)
  end
end
-- the hidden preview track, new (at the end, out of sight, not soloed away)
function BR.pv_new(vol)
  r.PreventUIRefresh(1)
  local n = r.CountTracks(0)
  r.InsertTrackAtIndex(n, false)
  local t = r.GetTrack(0, n)
  r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PREVIEW", "1", true)
  r.GetSetMediaTrackInfo_String(t, "P_NAME", "TK Bit Preview", true)
  r.SetMediaTrackInfo_Value(t, "B_SHOWINTCP", 0)
  r.SetMediaTrackInfo_Value(t, "B_SHOWINMIXER", 0)
  r.SetMediaTrackInfo_Value(t, "B_SOLO_DEFEAT", 1)
  r.SetMediaTrackInfo_Value(t, "D_VOL", vol)
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  return t
end
-- the chain preview: the track's own sound (a send after its FX and fader) through the chain on the
-- hidden track, and the track's own way out (to its parent / the master) off meanwhile. What it was
-- waits in the track's P_EXT, so a crash is put right when a browser opens or closes
function BR.cp_restore()
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    local _, v = r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PVMUTE", "", false)
    if v ~= "" then
      r.SetMediaTrackInfo_Value(t, "B_MAINSEND", tonumber(v) or 1)
      r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PVMUTE", "", true)
    end
    local _, so = r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PVSOLO", "", false)
    if so ~= "" then                                  -- (a template's preview soloed itself: the solo back)
      r.SetMediaTrackInfo_Value(t, "I_SOLO", tonumber(so) or 0)
      r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PVSOLO", "", true)
    end
  end
  local _, tp = r.GetProjExtState(0, "TK Bit preview", "transport")
  if tp ~= "" then                                    -- (the loop, repeat and cursor as they were)
    local ls, le, rep, cur = tp:match("^([%d%.%-e]+) ([%d%.%-e]+) (%d) ([%d%.%-e]+)$")
    if ls then
      r.GetSet_LoopTimeRange2(0, true, true, tonumber(ls), tonumber(le), false)
      r.GetSetRepeat(tonumber(rep))
      r.SetEditCurPos(tonumber(cur), false, false)
    end
    r.SetProjExtState(0, "TK Bit preview", "transport", "")
  end
end
function BR.cp_play(e, src)
  if not src or src == r.GetMasterTrack(0) then H.say("a chain preview needs a track (not the master)"); return end
  local pv = BR.pv
  local t = BR.pv_track()
  if t and pv.kind ~= "chain" then BR.pv_stop(); pv = BR.pv; t = nil end   -- (an instrument was on it)
  local sg = r.GetTrackGUID(src)
  if t and pv.src ~= sg then BR.pv_stop(); pv = BR.pv; t = nil end          -- (another track's)
  if not t then
    t = BR.pv_new(1)
    pv.kind, pv.src, pv.key = "chain", sg, nil
    local si = r.CreateTrackSend(src, t)
    if si < 0 then BR.pv_stop(); H.say("could not send the track to the preview"); return end
    r.SetTrackSendInfo_Value(src, 0, si, "D_VOL", 1)
    pv.si = si
    local _, was = r.GetSetMediaTrackInfo_String(src, "P_EXT:TKBIT_PVMUTE", "", false)
    if was == "" then
      r.GetSetMediaTrackInfo_String(src, "P_EXT:TKBIT_PVMUTE", tostring(math.floor(r.GetMediaTrackInfo_Value(src, "B_MAINSEND") + 0.5)), true)
    end
    r.SetMediaTrackInfo_Value(src, "B_MAINSEND", 0)
  end
  if pv.key ~= e.key then
    r.PreventUIRefresh(1)
    for i = r.TrackFX_GetCount(t) - 1, 0, -1 do r.TrackFX_Delete(t, i) end   -- (counted: never a loop that hangs)
    pv.key = nil
    if e.tpl then BR.tpl_load_chain(t, e.tpl) else r.TrackFX_AddByName(t, e.add, false, -1) end
    for i = 0, r.TrackFX_GetCount(t) - 1 do r.TrackFX_Show(t, i, 2) end
    r.PreventUIRefresh(-1)
    if r.TrackFX_GetCount(t) == 0 then H.say("could not load " .. e.name); return end
    pv.key = e.key
    -- the send: an audio chain gets the track's sound (after its FX and fader: as you hear it, no MIDI);
    -- a chain with an instrument gets the track's MIDI instead (as the items play it, before the FX), no sound
    local si = pv.si
    if si and si < r.GetTrackNumSends(src, 0) then
      local inst = r.TrackFX_GetInstrument(t) >= 0
      r.SetTrackSendInfo_Value(src, 0, si, "I_SENDMODE", inst and 1 or 0)
      r.SetTrackSendInfo_Value(src, 0, si, "I_SRCCHAN", inst and -1 or 0)
      r.SetTrackSendInfo_Value(src, 0, si, "I_MIDIFLAGS", inst and 0 or 31)
      pv.inst = inst
    end
  end
end
-- a track template, read once per file (Rescan reads again): its tracks' states, the FX chain of
-- the first track with FX, and what a preview of it plays (mode): "items" its own items (audio or
-- MIDI, looped, through its own FX and instruments), "chord" a chord on its instrument (no items),
-- "fx" your track through its FX (effects only), "none" (nothing at all)
BR.tplinfo = {}
function BR.tpl_info(e)
  local c = BR.tplinfo[e.key]
  if c then return c end
  c = { mode = "none", parts = {}, n = 0 }
  BR.tplinfo[e.key] = c
  local f = io.open(e.add or "", "rb")
  if not f then return c end
  local text = f:read("a")
  f:close()
  local k = 1
  while true do                                     -- (each <TRACK block: from one to the next)
    local a = text:find("<TRACK", k, true)
    if not a then break end
    local b2 = text:find("<TRACK", a + 6, true)
    c.parts[#c.parts + 1] = text:sub(a, (b2 or #text + 1) - 1)
    if not b2 then break end
    k = b2
  end
  local items, inst = false, false
  for _, tchunk in ipairs(c.parts) do
    local ch = M.chunk_fxchain(tchunk)
    if ch and ch:find("%s*<") and ch:find("BYPASS", 1, true) then
      c.n = c.n + 1
      c.ch = c.ch or ch
      if ch:find('<%u+%s+"%u+%d?i:') then inst = true; c.ich = c.ich or ch end
    end
    if tchunk:find("<ITEM", 1, true) then items = true end
  end
  c.mode = items and "items" or inst and "chord" or c.ch and "fx" or "none"
  return c
end
-- what Preview does for template e, in a line (and whether it can now): for the browser's info
function BR.tpl_says(e, src)
  local c = BR.tpl_info(e)
  if c.mode == "items" then return "Plays its own items (looped)", true end
  if c.mode == "chord" then return "Plays a chord on its instrument", true end
  if c.mode == "none" then return "Makes no sound of its own (no items, no FX)", false end
  if not src or src == r.GetMasterTrack(0) then return "Select a track with audio, then press play", false end
  local _, nm = r.GetTrackName(src)
  return "Your track " .. nm .. " through its FX: press play", true
end
-- a chain written to a scratch file in FXChains for the moment it loads onto track t
function BR.tpl_load_chain(t, ch)
  local name = "__TK Bit template preview__.RfxChain"
  local path = r.GetResourcePath() .. "/FXChains/" .. name
  local f = io.open(path, "wb")
  if not f then H.say("could not write " .. path); return false end
  f:write(ch)
  f:close()
  local ok = r.TrackFX_AddByName(t, name, false, -1) >= 0
  os.remove(path)
  return ok
end
-- the template's tracks on hidden tracks at the end, soloed, looping over their items with the
-- transport; the solos, loop, repeat and cursor as they were wait in P_EXT / the project's ExtState
-- (put back by BR.cp_restore, also after a crash when a browser opens)
function BR.tpl_items(e, c)
  BR.pv_stop()
  local pv = BR.pv
  r.PreventUIRefresh(1)
  local ls, le = r.GetSet_LoopTimeRange2(0, false, true, 0, 0, false)
  r.SetProjExtState(0, "TK Bit preview", "transport", ("%.10g %.10g %d %.10g"):format(ls, le, r.GetSetRepeat(-1), r.GetCursorPosition()))
  for k = 0, r.CountTracks(0) - 1 do                 -- (other solos off meanwhile)
    local t = r.GetTrack(0, k)
    local so = math.floor(r.GetMediaTrackInfo_Value(t, "I_SOLO") + 0.5)
    if so ~= 0 then
      r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PVSOLO", tostring(so), true)
      r.SetMediaTrackInfo_Value(t, "I_SOLO", 0)
    end
  end
  local t0, t1 = math.huge, 0
  for _, tchunk in ipairs(c.parts) do
    -- its own GUIDs and sends to other tracks left out (REAPER gives new ones; a send's number
    -- would point at a track of this project)
    local ch = {}
    for line in tchunk:gmatch("[^\r\n]+") do
      local w = line:match("^%s*(%S+)")
      if w ~= "TRACKID" and w ~= "IGUID" and w ~= "GUID" and w ~= "FXID" and w ~= "AUXRECV" then ch[#ch + 1] = line end
    end
    local n = r.CountTracks(0)
    r.InsertTrackAtIndex(n, false)
    local t = r.GetTrack(0, n)
    r.SetTrackStateChunk(t, table.concat(ch, "\n"), false)
    r.GetSetMediaTrackInfo_String(t, "P_EXT:TKBIT_PREVIEW", "1", true)
    r.SetMediaTrackInfo_Value(t, "B_SHOWINTCP", 0)
    r.SetMediaTrackInfo_Value(t, "B_SHOWINMIXER", 0)
    r.SetMediaTrackInfo_Value(t, "I_SOLO", 2)
    for i = 0, r.TrackFX_GetCount(t) - 1 do r.TrackFX_Show(t, i, 2) end
    for i = 0, r.CountTrackMediaItems(t) - 1 do
      local it = r.GetTrackMediaItem(t, i)
      local p0 = r.GetMediaItemInfo_Value(it, "D_POSITION")
      t0, t1 = math.min(t0, p0), math.max(t1, p0 + r.GetMediaItemInfo_Value(it, "D_LENGTH"))
    end
  end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  if t1 <= t0 then BR.pv_stop(); H.say(e.name .. ": its items could not be read"); return end
  r.GetSet_LoopTimeRange2(0, true, true, t0, t1, false)
  r.GetSetRepeat(1)
  r.SetEditCurPos(t0, false, false)
  r.CSurf_OnPlay()
  pv.kind, pv.key = "tplitems", e.key
end
-- a chord on the template's instrument: its chain after TK Bit Preview on the hidden track
function BR.tpl_chord(e, c)
  local pv = BR.pv
  if pv.kind == "inst" and pv.key == e.key and BR.pv_track() then pv.at = r.time_precise(); return end
  BR.pv_stop()
  pv = BR.pv
  if not M.install("preview") then H.say("could not write " .. MODS.preview.file); return end
  local t = BR.pv_new(0.5)
  pv.kind = "inst"
  local ji = r.TrackFX_AddByName(t, "JS:TK Theme Bit/" .. MODS.preview.file, false, -1)
  if ji < 0 then ji = r.TrackFX_AddByName(t, "JS:" .. MODS.preview.desc, false, -1) end
  if ji < 0 then BR.pv_stop(); H.say("could not add " .. MODS.preview.desc); return end
  r.PreventUIRefresh(1)
  BR.tpl_load_chain(t, c.ich or c.ch)
  for i = 0, r.TrackFX_GetCount(t) - 1 do r.TrackFX_Show(t, i, 2) end
  r.PreventUIRefresh(-1)
  pv.key = e.key
  pv.at = r.time_precise() + 0.35                   -- (time for it to get ready)
end
function BR.tpl_play(e, src)
  local c = BR.tpl_info(e)
  if c.mode == "items" then
    if BR.pv.kind == "tplitems" and BR.pv.key == e.key then return end
    return BR.tpl_items(e, c)
  elseif c.mode == "chord" then return BR.tpl_chord(e, c)
  elseif c.mode == "fx" then
    if not src or src == r.GetMasterTrack(0) then return end   -- (the info says what to do)
    if BR.pv.key == e.key and BR.pv_track() then return end
    BR.cp_play({ key = e.key, add = "__TK Bit template preview__.RfxChain", name = e.name, tpl = c.ch }, src)
  end
end
-- load e (an instrument, or a preset of one) and play it; the same one again only plays
function BR.pv_play(e)
  local ins = e.of or e
  if ins.kind == "chain" or ins.kind == "tpl" then
    local b = S.br
    local src = b and H.track_by_guid(b.track)
    if ins.kind == "tpl" then return BR.tpl_play(ins, src) end
    return BR.cp_play(ins, src)
  end
  local pv = BR.pv
  local t = BR.pv_track()
  if t and (pv.kind == "chain" or pv.kind == "tplitems") then BR.pv_stop(); pv = BR.pv; t = nil end   -- (a chain was on it)
  if not t then
    if not M.install("preview") then H.say("could not write " .. MODS.preview.file); return end
    t = BR.pv_new(0.5)
    pv.kind = "inst"
    local ji = r.TrackFX_AddByName(t, "JS:TK Theme Bit/" .. MODS.preview.file, false, -1)
    if ji < 0 then ji = r.TrackFX_AddByName(t, "JS:" .. MODS.preview.desc, false, -1) end
    if ji < 0 then BR.pv_stop(); H.say("could not add " .. MODS.preview.desc); return end
    r.TrackFX_Show(t, ji, 2)
    pv.key = nil
  end
  local wait = 0.05
  if pv.key ~= ins.key or r.TrackFX_GetCount(t) < 2 then
    for i = r.TrackFX_GetCount(t) - 1, 1, -1 do r.TrackFX_Delete(t, i) end
    pv.key, pv.preset = nil, nil
    local fi = r.TrackFX_AddByName(t, ins.add, false, -1)
    if fi < 0 then H.say("could not load " .. ins.name); return end
    r.TrackFX_Show(t, fi, 2)
    pv.key = ins.key
    wait = 0.35                                     -- (time for it to get ready)
  end
  if e.preset and pv.preset ~= e.preset then
    BR.pp = {}                                      -- (an earlier one still on its way)
    BR.pp_add(t, r.TrackFX_GetFXGUID(t, r.TrackFX_GetCount(t) - 1), e)
    BR.pp[#BR.pp].done = function() pv.at = r.time_precise() end   -- (the notes when it is on)
    pv.preset = e.preset
    wait = 3                                        -- (or at the latest then)
    BR.pp_tick()
  end
  pv.at = r.time_precise() + wait
end
function BR.pv_tick()                             -- (each frame: the notes, once it is ready)
  local pv = BR.pv
  if pv.at and r.time_precise() >= pv.at then
    pv.at = nil
    local t = BR.pv_track()
    if t then r.TrackFX_SetParam(t, 0, 0, (math.floor(r.TrackFX_GetParam(t, 0, 0) + 0.5) + 1) % 1000) end
  end
end
function BR.can_preview(e)
  if not e then return false end
  if e.kind == "chain" or e.kind == "tpl" then return e.add ~= nil and not e.of end
  return e.kind == "inst" and (e.of or e).loc ~= "Devices" and (e.of or e).add ~= nil
end
function BR.cp_on(e) return e and (BR.pv.kind == "chain" or BR.pv.kind == "tplitems") and BR.pv.key == e.key and BR.pv_track() ~= nil end

-- an FX chain's devices for the info block: read from its file once (Rescan reads again), each
-- checked against the plug-ins REAPER knows (a JS: its file), so one that is missing shows
function BR.chain_parse(text)
  local out, stack, byp, off = {}, {}, false, false
  local FX = { VST = true, JS = true, CLAP = true, AU = true, LV2 = true, DX = true, CONTAINER = true, VIDEO_EFFECT = true }
  local function toks(s)
    local t, i = {}, 1
    while i <= #s do
      local c = s:sub(i, i)
      if c == " " or c == "\t" then i = i + 1
      elseif c == '"' or c == "'" or c == "`" then
        local j = s:find(c, i + 1, true) or (#s + 1)
        t[#t + 1] = s:sub(i + 1, j - 1); i = j + 1
      else
        local j = s:find("[ \t]", i) or (#s + 1)
        t[#t + 1] = s:sub(i, j - 1); i = j
      end
    end
    return t
  end
  for line in text:gmatch("[^\r\n]+") do
    local l = line:match("^%s*(.-)%s*$")
    if l:sub(1, 7) == "BYPASS " then
      local a, b = l:match("^BYPASS%s+(%d+)%s+(%d+)")
      byp, off = a == "1", b == "1"
    elseif l == ">" then
      stack[#stack] = nil
    elseif l:sub(1, 1) == "<" then
      local t = toks(l:sub(2))
      local tag = t[1] or ""
      if FX[tag] then
        local lvl = 0
        for _, s in ipairs(stack) do if s == "CONTAINER" then lvl = lvl + 1 end end
        local d = { kind = tag, level = lvl, bypass = byp, offline = off }
        if tag == "CONTAINER" then
          d.name, d.kind = (t[3] ~= nil and t[3] ~= "") and t[3] or "Container", "Container"
        elseif tag == "JS" then
          d.add = "JS: " .. (t[2] or "")
          d.own = t[3] ~= nil and t[3] ~= ""
          d.name = d.own and t[3] or ((t[2] or "?"):match("([^/\\]+)$") or "?"):gsub("%.jsfx$", "")
        else
          local full = t[2] or "?"
          d.add = full
          d.kind = full:match("^(%w+):") or tag
          local own = tag == "VST" and t[5] or tag == "CLAP" and t[4] or nil
          d.name = (own and own ~= "") and own or (full:gsub("^%w+:%s*", ""):gsub("%s*%([^()]*%)%s*$", ""))
        end
        out[#out + 1] = d
        byp, off = false, false
      end
      stack[#stack + 1] = tag
    end
  end
  return out
end
function BR.akey(s) return (s:lower():gsub("\\", "/")) end
function BR.chain_devs(e)
  BR.chinfo = BR.chinfo or {}
  local c = BR.chinfo[e.add]
  if c ~= nil then return c end
  c = false
  local res = r.GetResourcePath()
  local f = io.open(res .. "/FXChains/" .. e.add, "rb")
  if f then
    c = BR.chain_parse(f:read("a") or "")
    f:close()
    if not BR.knownidx then
      BR.knownidx = {}
      for _, k in ipairs(BR.load().list) do if k.add then BR.knownidx[BR.akey(k.add)] = k end end
    end
    for _, d in ipairs(c) do
      if d.add then
        local k = BR.knownidx[BR.akey(d.add)]
        if d.kind == "JS" then
          local p = d.add:gsub("^JS:%s*", "")
          d.missing = not k and not r.file_exists(res .. "/Effects/" .. p)
          if k and not d.own then d.name = k.name end
        else
          d.missing = not k
        end
      end
    end
  end
  BR.chinfo[e.add] = c
  return c
end
-- the list in the info block: indented by container, dim when bypassed / offline, red when not found
function D.chain_devs(dl, e, dx, iy, DW, ymax)
  local c = BR.chain_devs(e)
  if not c or #c == 0 then return iy end
  local n = 0
  for _, d in ipairs(c) do if d.kind ~= "Container" then n = n + 1 end end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 14, iy, 0x8A8A8AFF, ("DEVICES (%d)"):format(n))
  iy = iy + 16
  local rows = math.max(1, math.floor((ymax - iy) / 16))
  for k, d in ipairs(c) do
    if k == rows and #c > rows then
      r.ImGui_DrawList_AddTextEx(dl, font, 11, dx + 14, iy, C.dim, ("+ %d more"):format(#c - rows + 1))
      iy = iy + 16
      break
    end
    local x = dx + 14 + d.level * 12
    local col = d.missing and 0xC07070FF or ((d.bypass or d.offline) and 0x6A6A6AFF or C.text)
    local tag = d.missing and "not found" or d.offline and "offline" or d.bypass and "bypassed" or d.kind
    local tw = r.ImGui_CalcTextSize(ctx, tag) * 10 / 11
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + DW - 14 - tw, iy + 1, d.missing and 0xC07070FF or 0x8A8A8AFF, tag)
    if d.kind == "Container" then
      r.ImGui_DrawList_AddRect(dl, x, iy + 3, x + 8, iy + 11, col, 1, 0, 1)
      x = x + 12
    end
    r.ImGui_DrawList_AddTextEx(dl, font, 12, x, iy, col, H.fit(d.name, dx + DW - 22 - tw - x))
    iy = iy + 16
  end
  return iy + 6
end

-- the collections as folders of REAPER's FX browser: "Bit Favorites", "Bit Red", ... Only these folders
-- are written; every other line of reaper-fxfolders.ini stays (and a backup is made)
function BR.folders_text(text, colls)
  local nl = text:find("\r\n", 1, true) and "\r\n" or "\n"
  local lines = {}
  for line in (text:gsub("\r\n", "\n") .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
  while #lines > 0 and lines[#lines] == "" do table.remove(lines) end
  -- the list of folders, and the highest number in use
  local names, ids, maxid, cur, nb = {}, {}, -1, nil, 0
  for _, line in ipairs(lines) do
    local sec = line:match("^%[(.-)%]$")
    if sec then
      cur = sec
      maxid = math.max(maxid, tonumber(sec:match("^Folder(%d+)$")) or -1)
    elseif cur == "Folders" then
      local n, v = line:match("^Name(%d+)=(.*)$")
      if n then names[tonumber(n)] = v; nb = math.max(nb, tonumber(n) + 1) end
      n, v = line:match("^Id(%d+)=(%d+)")
      if n then ids[tonumber(n)] = tonumber(v); maxid = math.max(maxid, tonumber(v)) end
      local c = line:match("^NbFolders=(%d+)")
      if c then nb = math.max(nb, tonumber(c)) end
    end
  end
  local drop, new, added, rename = {}, {}, {}, {}
  for _, c in ipairs(colls) do
    local at
    for n = 0, nb - 1 do if names[n] == c.name then at = n end end
    if not at and c.old and c.old ~= c.name then   -- (renamed since it was written: that folder, new name)
      for n = 0, nb - 1 do if names[n] == c.old then at = n end end
      if at then rename[at] = c.name end
    end
    local id
    if at then id = ids[at] or at
    elseif #c.items > 0 then
      maxid = maxid + 1
      id = maxid
      added[#added + 1] = { n = nb, id = id, name = c.name }
      nb = nb + 1
    end
    if id then
      drop["Folder" .. id] = true
      local sec = { "[Folder" .. id .. "]" }
      for k, it in ipairs(c.items) do sec[#sec + 1] = "Item" .. (k - 1) .. "=" .. it[1] end
      sec[#sec + 1] = "Nb=" .. #c.items
      for k, it in ipairs(c.items) do sec[#sec + 1] = "Type" .. (k - 1) .. "=" .. it[2] end
      new[#new + 1] = table.concat(sec, nl)
    end
  end
  local out, skip, infold, seen = {}, false, false, false
  local function list_end()
    if infold then
      for _, f in ipairs(added) do
        out[#out + 1] = "Id" .. f.n .. "=" .. f.id
        out[#out + 1] = "Name" .. f.n .. "=" .. f.name
      end
      out[#out + 1] = "NbFolders=" .. nb
      infold = false
    end
  end
  for _, line in ipairs(lines) do
    local sec = line:match("^%[(.-)%]$")
    if sec then
      list_end()
      skip = drop[sec] or false
      if sec == "Folders" then infold, seen = true, true end
    end
    local rn = infold and tonumber(line:match("^Name(%d+)=") or "")
    if rn and rename[rn] then line = "Name" .. rn .. "=" .. rename[rn] end
    if not skip and not (infold and line:match("^NbFolders=")) then out[#out + 1] = line end
  end
  list_end()
  if not seen then
    out[#out + 1] = "[Folders]"
    infold = true
    list_end()
  end
  return table.concat(out, nl) .. nl .. table.concat(new, nl) .. (#new > 0 and nl or "")
end
function BR.write_folders()
  local path = r.GetResourcePath() .. "/reaper-fxfolders.ini"
  -- where each plug-in is (REAPER's list: name -> path or id)
  local ident = {}
  if not r.EnumInstalledFX then H.say("this needs REAPER 6.37 or newer"); return end
  local k = 0
  while true do
    local ok, nm, id = r.EnumInstalledFX(k)
    if not ok then break end
    ident[nm] = id
    k = k + 1
  end
  local colls, total, left = {}, 0, 0
  local wrote = BR.data().cwrote or {}
  for n in ipairs(BR.COLL) do colls[n] = { name = "Bit " .. BR.cname(n), old = wrote[tostring(n)], items = {} } end
  for _, e in ipairs(BR.load().list) do
    for n in ipairs(BR.COLL) do
      if BR.in_coll(e.key, n) then
        local it
        if e.fmt == "JS" then it = { e.file, 2 }
        elseif ident[e.add] and e.fmt == "CLAP" then it = { ident[e.add], 7 }
        elseif ident[e.add] and (e.fmt == "VST" or e.fmt == "VST3") then
          it = { (ident[e.add]:match("^(.-)<") or ident[e.add]) .. (e.file:match("<%d+$") or ""), 3 }
        end
        if it then table.insert(colls[n].items, it); total = total + 1 else left = left + 1 end
      end
    end
  end
  local names = {}
  for _, c in ipairs(colls) do if #c.items > 0 then names[#names + 1] = c.name .. " (" .. #c.items .. ")" end end
  if total == 0 then H.say("no plug-ins in a collection yet"); return end
  if r.ShowMessageBox("Write your collections as folders of REAPER's FX browser?\n\n" .. table.concat(names, "\n")
    .. (left > 0 and ("\n\n" .. left .. " not written (FX chains, templates, or not found)") or "")
    .. "\n\nYour own folders stay as they are; a copy of reaper-fxfolders.ini is kept next to it.\nREAPER reads its folders when it starts: restart REAPER to see them, and leave"
    .. " the folders in its FX browser as they are until then.",
    "TK Bit Browser", 1) ~= 1 then return end
  local f = io.open(path, "rb")
  local text = f and f:read("*a") or ""
  if f then f:close() end
  local new = BR.folders_text(text, colls)
  if text ~= "" then
    local bk = io.open(path .. ".tkbit-backup", "wb")
    if not bk or not bk:write(text) then H.say("could not write the backup: nothing changed"); return end
    bk:close()
  end
  local o = io.open(path, "wb")
  if not o or not o:write(new) then H.say("could not write " .. path); if o then o:close() end; return end
  o:close()
  local d = BR.data()
  d.cwrote = {}
  for n, c in ipairs(colls) do d.cwrote[tostring(n)] = c.name end
  BR.save()
  BR.cat, BR.ver = nil, (BR.ver or 0) + 1
  H.say("collections written as REAPER FX folders: restart REAPER to see them")
end

-- TK FX Browser's screenshot of a plug-in (its file name: the full name, every character but
-- letters, digits, spaces and "-" as "_")
function BR.shot(e)
  if e.shotp ~= nil then return e.shotp or nil end  -- (looked for once; Rescan looks again)
  e.shotp = BR.shot_(e) or false
  return e.shotp or nil
end
function BR.shot_(e)
  if not (e.fmt and (e.fmt == "VST" or e.fmt == "VST3" or e.fmt == "CLAP" or e.fmt == "JS")) then return nil end
  local full = e.fmt == "JS" and ("JS: " .. e.name) or e.add
  local base = r.GetResourcePath() .. "/Scripts/TK Scripts/FX/Screenshots/" .. full:gsub("[^%w%s-]", "_")
  for _, ext in ipairs({ ".png", ".jpg" }) do
    if r.file_exists(base .. ext) then return base .. ext end
  end
end
function D.shot(dl, path, x, y, w, hmax)
  local im = S.brimg
  if not im or im.path ~= path or not (im.img and r.ImGui_ValidatePtr(im.img, "ImGui_Image*")) then
    local ok, img = pcall(r.ImGui_CreateImage, path)
    im = { path = path, img = ok and img or nil }
    S.brimg = im
  end
  if not im.img then return 0 end
  local iw, ih = r.ImGui_Image_GetSize(im.img)
  if not iw or iw <= 0 or ih <= 0 then return 0 end
  local sc = math.min(w / iw, hmax / ih)
  local dw, dh = iw * sc, ih * sc
  r.ImGui_DrawList_AddImage(dl, im.img, x, y, x + dw, y + dh)
  r.ImGui_DrawList_AddRect(dl, x, y, x + dw, y + dh, 0x3A3A3AFF, 0, 0, 1)
  return dh
end
-- in folder f: listed, or matching one of its searches (every word)
-- the folders on disk of FX chains or track templates, as a tree: { path, label, depth, n }, each
-- count with the subfolders in it; path "" = the files in no folder (only when there are folders)
function BR.dirtree(base, field)
  local n, paths, loose = {}, {}, 0
  for _, e in ipairs(base) do
    local p = e[field or "dir"] or ""
    if p == "" then loose = loose + 1 end
    while p ~= "" do                                  -- (its folder and every one above it)
      if not n[p] then n[p] = 0; paths[#paths + 1] = p end
      n[p] = n[p] + 1
      p = p:match("^(.*)/[^/]*$") or ""
    end
  end
  table.sort(paths, function(a, b)                    -- (a folder right before its subfolders)
    local la, lb = a:lower():gsub("/", "\1"), b:lower():gsub("/", "\1")
    if la ~= lb then return la < lb end
    return a < b
  end)
  local out = {}
  for _, p in ipairs(paths) do
    local _, depth = p:gsub("/", "")
    out[#out + 1] = { path = p, label = p:match("([^/]*)$"), depth = depth, n = n[p] }
  end
  for k, d in ipairs(out) do                         -- (kids: it has subfolders, so it folds)
    local nx = out[k + 1]
    d.kids = nx ~= nil and nx.path:sub(1, #d.path + 1) == d.path .. "/"
  end
  if #out > 0 and loose > 0 then table.insert(out, 1, { path = "", label = "(no folder)", depth = 0, n = loose }) end
  return out
end
-- the folders opened (their subfolders shown), per kind (chain, tpl), kept between sessions;
-- at first every folder is closed: only the top ones show
function BR.dir_open(kind)
  S.br_dopen = S.br_dopen or {}                       -- (not S.br_open: that one is "the browser just opened")
  local o = S.br_dopen[kind]
  if not o then
    o = {}
    for p in (r.GetExtState("TK Bit Devices", "browser_open_" .. kind) or ""):gmatch("[^|]+") do o[p] = true end
    S.br_dopen[kind] = o
  end
  return o
end
function BR.dir_fold(kind, path, open, all)
  local o = BR.dir_open(kind)
  if all then                                         -- (Shift: its subfolders the same)
    for p in pairs(o) do if p:sub(1, #path + 1) == path .. "/" then o[p] = nil end end
    if open then for _, d in ipairs(all) do if d.kids and d.path:sub(1, #path + 1) == path .. "/" then o[d.path] = true end end end
  end
  o[path] = open or nil
  local t = {}
  for p in pairs(o) do t[#t + 1] = p end
  table.sort(t)
  r.SetExtState("TK Bit Devices", "browser_open_" .. kind, table.concat(t, "|"), true)
end
-- the folders of the tree that show: those whose every folder above is open
function BR.dir_vis(tree, open)
  local out = {}
  for _, d in ipairs(tree) do
    local p, ok = d.path:match("^(.*)/[^/]*$"), true
    while p do
      if not open[p] then ok = false; break end
      p = p:match("^(.*)/[^/]*$")
    end
    if ok then out[#out + 1] = d end
  end
  return out
end

function BR.in_dir(dir, e, field)
  local p = e[field or "dir"] or ""
  return p == dir or (dir ~= "" and p:sub(1, #dir + 1) == dir .. "/")
end

function BR.in_folder(f, e)
  f.memo = f.memo or {}
  local m = f.memo[e]
  if m ~= nil then return m end
  m = BR.in_folder_(f, e)
  f.memo[e] = m
  return m
end
function BR.in_folder_(f, e)
  if f.items[e] then return true end
  for _, q in ipairs(f.smart) do
    local all = true
    for w in q:gmatch("%S+") do if not e.nl:find(w, 1, true) then all = false; break end end
    if all then return true end
  end
  return false
end

-- our own devices among the plug-ins (Bitwig puts its own in each kind, Location "Devices"):
-- label, kind, category, what it is, its maker (pos -> adds it)
function BR.bitdevs(tr)
  local d = {}
  local function add(label, kind, catg, what, maker)
    d[#d + 1] = { name = label, vendor = "TK Theme Bit", fmt = "Device", kind = kind, cats = { catg }, what = what, maker = maker,
      nl = (label .. " tk theme bit"):lower(), loc = "Devices", box = catg == "Container", key = "bit:" .. label }
  end
  add("Bit EQ", "fx", "EQ", "An EQ of eight bands with the spectrum behind it (Bitwig's EQ+)", function(p) M.add_eq(tr, p) end)
  add("Bit Compressor", "fx", "Dynamics", "Compressor with characters, colours, sidechain and its curve (Bitwig's Compressor+)", function(p) M.add_notefx(tr, p, "comp") end)
  add("Bit Limiter", "fx", "Dynamics", "A look-ahead brickwall limiter (Bitwig's Peak Limiter)", function(p) M.add_notefx(tr, p, "lim") end)
  add("Bit Sampler", "inst", "Sampler", "A sampler on ReaSamplOmatic5000, with its wave, pitch, filter and envelope", function(p) M.add_sampler(tr, p) end)
  add("Bit Step Seq", "note", "Sequencer", "A step sequencer as a device (Bitwig's Stepwise)", function(p) M.add_steps(tr, p) end)
  add("Bit Note Echo", "note", "Delay", "Every note comes back as echoes (Bitwig's Note Echo)", function(p) M.add_notefx(tr, p, "echo") end)
  add("Bit Arpeggiator", "note", "Arpeggiator", "An arpeggiator with a row of steps (Bitwig's Arpeggiator)", function(p) M.add_notefx(tr, p, "arp") end)
  add("Bit Multi-note", "note", "Chord", "Every note becomes up to eight: chords from one key (Bitwig's Multi-note)", function(p) M.add_notefx(tr, p, "multi") end)
  add("Bit Strum", "note", "Chord", "The notes of a chord one after the other, up or down (Bitwig's Strum)", function(p) M.add_notefx(tr, p, "strum") end)
  add("Bit Note Latch", "note", "Hold", "Notes ring on after you let go: chords, toggles or by velocity (Bitwig's Note Latch)", function(p) M.add_notefx(tr, p, "latch") end)
  add("Bit Note Length", "note", "Length", "Every note gets one length, at a fixed or played velocity (Bitwig's Note Length)", function(p) M.add_notefx(tr, p, "length") end)
  add("FX Layer", "fx", "Container", "Parallel layers of effects", function(p) M.add_fxlayer(tr, p) end)
  add("Chain", "fx", "Container", "A serial chain in one box, with Mix", function(p) M.add_chain(tr, p) end)
  add("Mid-Side Split", "fx", "Container", "Mid and side, each with its own chain", function(p) M.add_split(tr, p, "midside") end)
  add("Stereo Split", "fx", "Container", "Left and right, each with its own chain", function(p) M.add_split(tr, p, "leftright") end)
  add("Multiband FX-2", "fx", "Container", "Two bands, each with its own chain", function(p) M.add_split(tr, p, "mb2") end)
  add("Multiband FX-3", "fx", "Container", "Three bands, each with its own chain", function(p) M.add_split(tr, p, "mb3") end)
  add("FX Selector", "fx", "Container", "One of its layers plays at a time", function(p) M.add_selector(tr, p) end)
  add("XY FX", "fx", "Container", "Four effect layers blended with an XY pad", function(p) M.add_xy(tr, p, "xyfx") end)
  add("Drum Machine", "inst", "Container", "A chain per note: pads", function(p) M.add_drum(tr, p) end)
  add("Instrument Layer", "inst", "Container", "Instruments layered", function(p) M.add_fxlayer(tr, p, "instlayer") end)
  add("Instrument Selector", "inst", "Container", "One of its instruments plays at a time", function(p) M.add_selector(tr, p, "instselector") end)
  add("XY Instrument", "inst", "Container", "Four instruments blended with an XY pad", function(p) M.add_xy(tr, p, "xyinst") end)
  add("Note FX Layer", "note", "Container", "Note effects in parallel layers", function(p) M.add_fxlayer(tr, p, "notelayer") end)
  add("Note FX Selector", "note", "Container", "One of its note layers plays at a time", function(p) M.add_selector(tr, p, "noteselector") end)
  return d
end
-- our modulators (Bit only): added to the track's own modulators, under the track strip's arrow
-- the modulators' groups (Bitwig's) and what each one is
BR.MODINFO = {
  lfo = { "LFO", "A wave that moves: shape, rate (free or synced), phase, curve" },
  random = { "LFO", "Random values per step: Sample & Hold, Perlin, Sine or Lorenz, with Smooth and Feedback" },
  steps = { "Sequence", "16 steps of values, synced to the project" },
  sh = { "Modifier", "Holds its Input at each step (route another modulator to it)" },
  math = { "Modifier", "Two values as one: multiply, add, subtract, min, max, quantize" },
  mix = { "Modifier", "A crossfade from A to B" },
  follower = { "Audio", "Follows the level of the track or its sidechain" },
  adsr = { "Envelope", "An envelope per note" },
  segments = { "Envelope", "A shape you draw (up to 16 points), per note or running: one shot, hold, loop or ping pong" },
  midi = { "Note", "A MIDI controller, pitch bend, aftertouch or velocity" },
  keytrack = { "Note", "The key played, through a curve of your own" },
  macro = { "Interface", "One knob to drive many parameters" },
  macro4 = { "Interface", "Four knobs with their own names" },
  macro8 = { "Interface", "Eight knobs with their own names" },
  sel4 = { "Interface", "One fader over four outputs" },
  button = { "Interface", "An on / off key" },
  buttons = { "Interface", "Two on / off keys" },
}
function BR.bitmods()
  if BR.mods then return BR.mods end
  local d = {}
  for _, mk in ipairs(MODS.order) do
    local m = MODS[mk]
    local mi = BR.MODINFO[mk] or { "Modulator", "A modulator" }
    d[#d + 1] = { name = m.menu, vendor = "TK Theme Bit", fmt = "Modulator", kind = "mod", cats = { mi[1] }, mod = mk,
      what = mi[2] .. ". Route it to any parameter.",
      nl = (m.menu .. " modulator " .. mi[1] .. " tk theme bit"):lower(), loc = "Devices", key = "mod:" .. mk,
      ddir = "Modulators/" .. mi[1] }
  end
  BR.mods = d
  return d
end

-- open it for target t ({ kind = "top", pos } / chain / layer / pad), or opt.mode "ext" (a plug-in
-- as a modulator of opt.owner); opt.onpick(name) instead of adding it at t
-- rename a modulator preset (Alain): refused when another preset of its kind has that name; its
-- collections, recent place and count in the browser go with it. Returns true when renamed.
function MP.rename(pr, name)
  name = (name or ""):match("^%s*(.-)%s*$")
  if name == "" or name == pr.name then return false end
  local d = MP.load()
  for _, o in ipairs(d.presets) do
    if o ~= pr and o.kind == pr.kind and o.name == name then H.say("there is already a preset \"" .. name .. "\" of this kind"); return false end
  end
  local old, new = "mpre:" .. tostring(pr.kind) .. ":" .. pr.name, "mpre:" .. tostring(pr.kind) .. ":" .. name
  local bd = BR.data()
  if bd.coll[old] then bd.coll[new], bd.coll[old] = bd.coll[old], nil end
  if bd.count and bd.count[old] then bd.count[new], bd.count[old] = bd.count[old], nil end
  for k, v in ipairs(bd.recent) do if v == old then bd.recent[k] = new end end
  BR.save()
  pr.name = name
  table.sort(d.presets, function(a, b) return a.name:lower() < b.name:lower() end)
  MP.save()
  BR.ver = (BR.ver or 0) + 1
  return true
end
-- the modulators' presets as entries
function BR.modpresets()
  local d = {}
  for _, pr in ipairs(MP.load().presets) do
    local plug = pr.kind == "ext"
    d[#d + 1] = { name = pr.name, vendor = plug and (pr.plug or "Plug-in") or "TK Theme Bit", fmt = "Preset", kind = "mod", cats = { "Presets" },
      mpre = pr, what = "Your preset of " .. (plug and (pr.plug or "a plug-in") or (MODS[pr.kind] and MODS[pr.kind].menu or pr.kind)),
      nl = (pr.name .. " preset " .. (pr.plug or pr.kind or "")):lower(), loc = "Presets", key = "mpre:" .. tostring(pr.kind) .. ":" .. pr.name,
      ddir = "Presets/" .. (plug and ("Plug-ins/" .. (pr.plug or "Plug-in"):gsub("/", "-")) or ((MODS[pr.kind] and MODS[pr.kind].menu or tostring(pr.kind)):gsub("/", "-"))) }
  end
  return d
end
local BR_MKINDS = { { "mod", "Modulators" }, { "plug", "Plug-ins" }, { "recent", "Recent" } }
function M.browse(tr, t, opt)
  opt = opt or {}
  local place, fits = BR.ctx_of(t, opt, tr)
  local kind = opt.kind or (opt.mode == "mod" and "mod") or (opt.inst and "inst") or fits or (S.br_kind or "fx")
  S.br = { track = r.GetTrackGUID(tr), t = t, mode = opt.mode or "add", owner = opt.owner, onpick = opt.onpick,
    kind = kind, q = "", sel = nil, focus = true, replace = opt.replace, rname = opt.name, ctx = place }
  S.br_open = true
  H.later(BR.pv_stop)                               -- (one left over)
end
function BR.pick(e)
  if e and e.tk then                                -- (in the bin: Add = put it back)
    if BR.can_restore(e.tk) then local it = e.tk; H.later(function() BR.trash_restore(it) end) end
    return
  end
  local b = S.br
  local tr = b and H.track_by_guid(b.track)
  if not (b and tr and e) then return end
  if not TKBIT_BROWSER then S.br, S.br_open = nil, nil end   -- (on its own it stays open: pick more, Esc closes)
  local pr = e.of and e or nil                      -- (a preset: its plug-in, then the preset on it)
  e = e.of or e
  BR.touch(e)
  H.later(function()
    BR.pv_stop()
    local before = pr and BR.fx_set(tr)
    if e.kind == "tpl" then                         -- (a track template: its tracks, after the selected track)
      r.Main_openProject(e.add)
      return
    end
    if b.mode == "mod" then                         -- (the modulators' +: one of ours, a preset, or a plug-in)
      local ow = b.owner or "TRACK"
      local li
      if e.mpre then li = MP.add(tr, ow, e.mpre)
      elseif e.mod then li = M.add_mod(tr, ow, e.mod)
      else M.ext_add(tr, ow, e.add) end
      S.vm[ow] = true
      local lg = li and r.TrackFX_GetFXGUID(tr, li)
      if lg and F.mod_kind(tr, li) ~= "ext" then S.mexp[ow] = lg end   -- (as Bitwig: the new one is selected)
      if pr then BR.put_preset(tr, before, pr) end
      return
    end
    if e.mod then                                   -- (a modulator: the track's own)
      local li = M.add_mod(tr, "TRACK", e.mod)
      if li then S.vm.TRACK = true end
      return
    end
    if e.loc == "Devices" then
      if b.t then M.add_at(tr, b.t, e.maker) end
    elseif b.mode == "ext" then M.ext_add(tr, b.owner, e.add)
    elseif b.onpick and not (e.kind == "chain" and b.t and b.t.kind ~= "pad") then b.onpick(e.add)
    elseif b.t then
      if e.kind == "chain" then M.chain_load(tr, b.t, e.add)   -- (with its Bit data, saved beside it)
      else M.add_dropped(tr, b.t, { e.add }) end
    end
    if pr then BR.put_preset(tr, before, pr) end
    if b.replace and F.find(tr, b.replace) then M.delete_fx(tr, b.replace) end   -- (Replace: the old one goes)
  end)
end

-- Bitwig's content icons: a rounded tile in the kind's colour with its picture (measured from the
-- user's screenshots); s = the tile's size
local BR_KINDS = {
  { "all", "Everything" }, { "bit", "Bit" }, { "inst", "Instruments" }, { "fx", "Audio FX" }, { "note", "Note FX" }, { "plug", "Plug-ins" },
  { "chain", "FX Chains" }, { "tpl", "Track Templates" }, { "recent", "Recent" },
}
local BR_TILE = {
  all = { 0x1C1C1CFF, 0x161616FF, 0x5A5A5AFF }, plug = { 0x1C1C1CFF, 0x161616FF, 0x5A5A5AFF },
  inst = { 0x8A7014FF, 0x6A560EFF }, fx = { 0xF27C46FF, 0xE2541CFF }, note = { 0x2A7896FF, 0x1A5A72FF },
  chain = { 0x5A5AA8FF, 0x404088FF }, tpl = { 0x4A8A56FF, 0x346A40FF }, recent = { 0x1C1C1CFF, 0x161616FF, 0x5A5A5AFF },
  bit = { 0xFF7A26FF, 0xE85A00FF }, mod = { 0x4A9AD8FF, 0x2E72AAFF }, bin = { 0x1C1C1CFF, 0x161616FF, 0x5A5A5AFF },
}
function U.i_tile(dl, x, y, s, k, dim)
  local t = BR_TILE[k] or BR_TILE.all
  local rr = math.max(2, s * 0.14)
  local top, bot = t[1], t[2]
  if dim then top, bot = U.mixc(top, 0x000000FF, 0.35), U.mixc(bot, 0x000000FF, 0.35) end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + s, y + s, bot, rr)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + rr * 0.6, x + s - 1, y + s - rr * 0.6, top, top, bot, bot)
  r.ImGui_DrawList_AddRectFilled(dl, x + rr * 0.6, y, x + s - rr * 0.6, y + rr, top)
  if t[3] then r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x + s - 0.5, y + s - 0.5, t[3], rr, 0, 1) end
  local cx, cy, u = x + s / 2, y + s / 2, s / 32       -- (the picture in 32 units)
  if k == "all" then                                -- an asterisk
    local c = 0xE6E6E6FF
    r.ImGui_DrawList_AddLine(dl, cx, cy - 9 * u, cx, cy + 9 * u, c, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx - 8 * u, cy - 4.5 * u, cx + 8 * u, cy + 4.5 * u, c, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx - 8 * u, cy + 4.5 * u, cx + 8 * u, cy - 4.5 * u, c, math.max(1, 1.8 * u))
  elseif k == "inst" then                           -- a little piano: cream keys, three black ones
    local kx0, ky0, kx1, ky1 = cx - 11 * u, cy - 9 * u, cx + 11 * u, cy + 9 * u
    r.ImGui_DrawList_AddRectFilled(dl, kx0 - u, ky0 - u, kx1 + u, ky1 + u, 0x2A2008FF, 2 * u)
    r.ImGui_DrawList_AddRectFilled(dl, kx0, ky0, kx1, ky1, 0xF2E8C8FF, 1.5 * u)
    for j = 1, 3 do
      local lx = kx0 + j * (kx1 - kx0) / 4
      r.ImGui_DrawList_AddLine(dl, lx, ky0 + 9 * u, lx, ky1, 0x8A7A50FF, math.max(1, u))
      r.ImGui_DrawList_AddRectFilled(dl, lx - 2.2 * u, ky0, lx + 2.2 * u, ky0 + 10 * u, 0x2A2008FF)
    end
  elseif k == "fx" then                             -- a stomp box: two knobs, the footswitch below
    local bx0, by0, bx1, by1 = cx - 8 * u, cy - 11 * u, cx + 8 * u, cy + 11 * u
    r.ImGui_DrawList_AddRectFilled(dl, bx0 - 2.4 * u, cy - 2 * u, bx1 + 2.4 * u, cy + 2 * u, 0x1A0A06FF, 1.5 * u)
    r.ImGui_DrawList_AddRectFilled(dl, bx0 - 1.2 * u, by0 - 1.2 * u, bx1 + 1.2 * u, by1 + 1.2 * u, 0x1A0A06FF, 3.5 * u)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, bx0, by0 + 2 * u, bx1, by1 - 2 * u, 0xF5A78CFF, 0xF5A78CFF, 0xF08868FF, 0xF08868FF)
    r.ImGui_DrawList_AddRectFilled(dl, bx0 + 1.5 * u, by0, bx1 - 1.5 * u, by0 + 3 * u, 0xF5A78CFF, 2 * u)
    r.ImGui_DrawList_AddRectFilled(dl, bx0, by0 + 7.5 * u, bx1, by0 + 9 * u, 0xC27058FF)
    r.ImGui_DrawList_AddCircleFilled(dl, cx - 3.5 * u, by0 + 4 * u, 2.6 * u, 0x0C0604FF, 12)
    r.ImGui_DrawList_AddCircleFilled(dl, cx + 3.5 * u, by0 + 4 * u, 2.6 * u, 0x0C0604FF, 12)
    r.ImGui_DrawList_AddRectFilled(dl, bx0 + 1.5 * u, by1 - 9 * u, bx1 - 1.5 * u, by1 - 1.5 * u, 0x4A2820FF, 1.5 * u)
  elseif k == "note" then                           -- note effects: two rows of dashes
    local c = 0xD8EEF5FF
    local wl = math.max(1.5, 3 * u)
    r.ImGui_DrawList_AddLine(dl, cx - 10 * u, cy - 4 * u, cx + 1 * u, cy - 4 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx + 5 * u, cy - 4 * u, cx + 10 * u, cy - 4 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx - 10 * u, cy + 4 * u, cx - 5 * u, cy + 4 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx - 1 * u, cy + 4 * u, cx + 10 * u, cy + 4 * u, c, wl)
  elseif k == "plug" then                           -- a plug with its cable
    local c = 0xE6E6E6FF
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5 * u, cy - 6 * u, cx + 3 * u, cy + 6 * u, c, 3 * u)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 1 * u, cy - 6 * u, cx + 3 * u, cy + 6 * u, c)
    r.ImGui_DrawList_AddLine(dl, cx + 3 * u, cy - 3 * u, cx + 9 * u, cy - 3 * u, c, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx + 3 * u, cy + 3 * u, cx + 9 * u, cy + 3 * u, c, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx - 5 * u, cy, cx - 11 * u, cy, c, math.max(1, 2.2 * u))
  elseif k == "bit" then                            -- ours: "Bit" on the orange
    local fs = math.floor(13 * u * 1.15 + 0.5)
    r.ImGui_PushFont(ctx, font_bold, fs)
    local tw, th = r.ImGui_CalcTextSize(ctx, "Bit")
    r.ImGui_PopFont(ctx)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, fs, cx - tw / 2, cy - th / 2, 0x141414FF, "Bit")
  elseif k == "mod" then                            -- a modulator: a sine
    local c = 0xE6F2FAFF
    for j = 0, 15 do
      local t1, t2 = j / 16, (j + 1) / 16
      r.ImGui_DrawList_AddLine(dl, cx - 10 * u + t1 * 20 * u, cy - math.sin(t1 * 2 * math.pi) * 7 * u,
        cx - 10 * u + t2 * 20 * u, cy - math.sin(t2 * 2 * math.pi) * 7 * u, c, math.max(1, 1.8 * u))
    end
  elseif k == "chain" then                          -- an FX chain: three devices in a row, linked
    local c = 0xE6E6F5FF
    for j = -1, 1 do r.ImGui_DrawList_AddRectFilled(dl, cx + j * 8 * u - 3 * u, cy - 5 * u, cx + j * 8 * u + 3 * u, cy + 5 * u, c, u) end
    r.ImGui_DrawList_AddLine(dl, cx - 5 * u, cy, cx + 5 * u, cy, c, math.max(1, 1.5 * u))
  elseif k == "tpl" then                            -- a track template: track lanes
    local c = 0xE6F5E8FF
    for j = -1, 1 do
      r.ImGui_DrawList_AddRectFilled(dl, cx - 10 * u, cy + j * 6 * u - 2 * u, cx - 6 * u, cy + j * 6 * u + 2 * u, c, u)
      r.ImGui_DrawList_AddRectFilled(dl, cx - 4 * u, cy + j * 6 * u - 1.2 * u, cx + 10 * u, cy + j * 6 * u + 1.2 * u, c)
    end
  elseif k == "recent" then                         -- a clock
    local c = 0xE6E6E6FF
    r.ImGui_DrawList_AddCircle(dl, cx, cy, 9 * u, c, 20, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx, cy - 6 * u, c, math.max(1, 1.8 * u))
    r.ImGui_DrawList_AddLine(dl, cx, cy, cx + 4.5 * u, cy + 2.5 * u, c, math.max(1, 1.8 * u))
  elseif k == "bin" then                            -- the bin: lid with handle, body with ribs
    local c, wl = 0xE6E6E6FF, math.max(1, 1.8 * u)
    r.ImGui_DrawList_AddLine(dl, cx - 10 * u, cy - 7 * u, cx + 10 * u, cy - 7 * u, c, wl)
    r.ImGui_DrawList_AddRect(dl, cx - 3.5 * u, cy - 11 * u, cx + 3.5 * u, cy - 7 * u, c, u, 0, math.max(1, 1.5 * u))
    r.ImGui_DrawList_AddLine(dl, cx - 7.5 * u, cy - 4 * u, cx - 6 * u, cy + 10 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx + 7.5 * u, cy - 4 * u, cx + 6 * u, cy + 10 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx - 6 * u, cy + 10 * u, cx + 6 * u, cy + 10 * u, c, wl)
    r.ImGui_DrawList_AddLine(dl, cx - 2.5 * u, cy - 2 * u, cx - 2 * u, cy + 7 * u, c, math.max(1, 1.4 * u))
    r.ImGui_DrawList_AddLine(dl, cx + 2.5 * u, cy - 2 * u, cx + 2 * u, cy + 7 * u, c, math.max(1, 1.4 * u))
  elseif k == "box" then                            -- a container: a folder
    r.ImGui_DrawList_AddRectFilled(dl, cx - 9 * u, cy - 6 * u, cx - 1 * u, cy - 2 * u, 0x1A0A06FF, u)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 9 * u, cy - 4 * u, cx + 9 * u, cy + 7 * u, 0x1A0A06FF, 1.5 * u)
  end
end
-- an entry's icon: its kind's tile (a container: the kind's colour with a folder)
function U.i_entry(dl, x, y, s, e)
  if e.box then                                     -- (a container: the kind's colour, a folder on it)
    local t = BR_TILE[e.kind] or BR_TILE.fx
    local rr = math.max(2, s * 0.14)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + s, y + s, t[2], rr)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 1, y + rr * 0.6, x + s - 1, y + s - rr * 0.6, t[1], t[1], t[2], t[2])
    r.ImGui_DrawList_AddRectFilled(dl, x + rr * 0.6, y, x + s - rr * 0.6, y + rr, t[1])
    local fc = 0x1A0A06FF
    r.ImGui_DrawList_AddRectFilled(dl, x + s * 0.2, y + s * 0.26, x + s * 0.46, y + s * 0.36, fc, s * 0.03)
    r.ImGui_DrawList_AddRectFilled(dl, x + s * 0.2, y + s * 0.32, x + s * 0.8, y + s * 0.74, fc, s * 0.05)
  else
    U.i_tile(dl, x, y, s, e.tile or e.kind)
  end
end
-- a value's round icon (Bitwig's pink disc with a little folder)
function U.i_disc(dl, cx, cy, rad)
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, 0xF3B1AEFF, 20)
  r.ImGui_DrawList_AddCircle(dl, cx, cy, rad, 0x5C4242FF, 20, 1)
  r.ImGui_DrawList_AddRectFilled(dl, cx - rad * 0.55, cy - rad * 0.2, cx + rad * 0.55, cy + rad * 0.45, 0x5C4242FF, 1)
  r.ImGui_DrawList_AddRectFilled(dl, cx - rad * 0.55, cy - rad * 0.38, cx - rad * 0.05, cy - rad * 0.15, 0x5C4242FF, 1)
end
-- a collection's mark: a dot (filled when in it) or, for Favorites, a star
function U.i_coll(dl, cx, cy, rad, col, filled, star)
  if star then
    local pts = {}
    for k = 0, 9 do
      local a = -math.pi / 2 + k * math.pi / 5
      local rr = (k % 2 == 0) and rad * 1.15 or rad * 0.5
      pts[#pts + 1] = cx + math.cos(a) * rr
      pts[#pts + 1] = cy + math.sin(a) * rr
    end
    local arr = r.new_array(pts)
    if filled then                                  -- (an older ReaImGui has no concave fill: a dot in the middle)
      if r.ImGui_DrawList_AddConcavePolyFilled then r.ImGui_DrawList_AddConcavePolyFilled(dl, arr, col)
      else r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad * 0.6, col, 12) end
    end
    r.ImGui_DrawList_AddPolyline(dl, arr, col, r.ImGui_DrawFlags_Closed(), 1.3)
  else
    if filled then r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, rad, col, 16) end
    r.ImGui_DrawList_AddCircle(dl, cx, cy, rad, col, 16, 1.3)
  end
end
-- an asterisk (Bitwig's "any" in the filter rows)
function U.i_star(dl, cx, cy, rad, col)
  for j = 0, 2 do
    local a = j * math.pi / 3 + math.pi / 2
    r.ImGui_DrawList_AddLine(dl, cx - math.cos(a) * rad, cy - math.sin(a) * rad, cx + math.cos(a) * rad, cy + math.sin(a) * rad, col, 1.4)
  end
end
-- Bitwig's buttons: dark grey, a lighter edge; OK lit
function U.bwbutton(dl, id, txt, x, y, w, h, prime, tip)
  local hit, hov = D.nhit(id, x, y, w, h, tip)
  local bg = hov and 0x3A3A3AFF or 0x2E2E2EFF
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, bg, 3)
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, prime and 0x5A5A5AFF or 0x3A3A3AFF, 3, 0, 1)
  local tw = r.ImGui_CalcTextSize(ctx, txt)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, x + (w - tw) / 2, y + (h - 13) / 2, C.text, txt)
  return hit
end

-- the filters (Bitwig's two columns of rows): where it comes from, its file kind, category,
-- creator, the user's REAPER folders
local BR_TABS = { { "loc", "Location" }, { "fmt", "File Kind" }, { "cat", "Category" }, { "ven", "Creator" }, { "fold", "Folder" },
  { "coll", "Collection" } }
-- Browser contexts, as Bitwig's: where the browser was opened (a chain's +, a pad, a container, the
-- modulators' +, ...) can have its own start: the section, every filter, the open filter tab and the
-- sort. "Use for <place>" under the filter rows saves the current ones for this place (Bitwig: Use
-- current selections for this context); ExtState browser_ctx_<place>. REAPER folders by name.
BR.CTX = { pad = "a drum pad", layer = "a container", layer_inst = "a container (instrument)",
  replace = "replacing a device", mod = "the modulators' +", modplug = "plug-in as modulator", panel = "TK Bit Browser",
  add = "this place", empty_inst = "an empty instrument track", empty_audio = "an empty audio track",
  before_inst = "+ before the instrument", after_inst = "+ after the instrument",
  noinst_end = "+ at the end (no instrument yet)", noinst_mid = "+ between note FX", audio_chain = "+ on an audio track" }
-- the chain's first instrument at the top (a plug-in, or a container with one in it), or nil
BR.INSTCT = { instlayer = true, instselector = true, drum = true, xyinst = true }
function BR.chain_inst(tr)
  local n = r.TrackFX_GetCount(tr)
  local gi = r.TrackFX_GetInstrument(tr)
  if gi >= 0 and gi < n then return gi end
  for i = 0, n - 1 do
    local fg = r.TrackFX_GetFXGUID(tr, i)
    if BR.INSTCT[M.ct_kind(tr, fg) or ""] then return i end
    local _, nm = r.TrackFX_GetFXName(tr, i, "")
    if (nm or ""):match("^%w+i:") then return i end
  end
end
-- where the browser was opened, and (as Bitwig) the section that fits there when no start is saved:
-- before the instrument note FX, after it audio FX, an empty instrument track instruments
function BR.ctx_of(t, opt, tr)
  if TKBIT_BROWSER and not TKBIT_STRIP then return "panel" end   -- (a mixer strip's "+": the chain's places)
  if opt.mode == "mod" then return opt.kind == "plug" and "modplug" or "mod" end
  if t and t.kind == "pad" then return "pad", "inst" end
  if opt.replace then return "replace" end
  if opt.onpick then return opt.inst and "layer_inst" or "layer", opt.inst and "inst" or nil end
  if t and t.kind == "top" and tr then
    local n, shown = r.TrackFX_GetCount(tr), 0
    for i = 0, n - 1 do
      local fg = r.TrackFX_GetFXGUID(tr, i)
      if not (S.lfo_owner or {})[fg] and not (S.hidden or {})[fg] then shown = shown + 1 end
    end
    local midi = D.track_kind(tr) == "instrument"
    if shown == 0 then return midi and "empty_inst" or "empty_audio", midi and "inst" or "fx" end
    local ip = BR.chain_inst(tr)
    if ip then
      if (t.pos or n) <= ip then return "before_inst", "note" end
      return "after_inst", "fx"
    end
    if midi then
      if (t.pos or n) >= n then return "noinst_end", "inst" end
      return "noinst_mid", "note"
    end
    return "audio_chain", "fx"
  end
  return "add"
end
function BR.fdef_pack(f, tab)
  local o = { tab = tab }
  for _, k in ipairs({ "loc", "fmt", "ven", "coll", "ddir", "dir" }) do o[k] = f[k] end
  if f.cat and next(f.cat) then o.cat = {}; for c in pairs(f.cat) do o.cat[#o.cat + 1] = c end; table.sort(o.cat) end
  local cat = BR.cat
  if f.fold and cat and cat.folders[f.fold] then o.fold = cat.folders[f.fold].name end
  return o
end
function BR.fdef_unpack(o)
  local f = {}
  for _, k in ipairs({ "loc", "fmt", "ven", "coll", "ddir", "dir" }) do f[k] = o[k] end
  if type(o.cat) == "table" and #o.cat > 0 then f.cat = {}; for _, c in ipairs(o.cat) do f.cat[c] = true end end
  if o.fold and BR.cat then
    for k2, fo in ipairs(BR.cat.folders) do if fo.name == o.fold then f.fold = k2 break end end
  end
  return f, o.tab
end
-- the saved start of a place: { kind, sort, f = packed filters } or nil
function BR.ctx_get(place)
  local s2 = r.GetExtState("TK Bit Devices", "browser_ctx_" .. (place or "add"))
  if s2 == "" then return nil end
  local ok, o = pcall(J.dec, s2)
  return ok and type(o) == "table" and type(o.kind) == "string" and o or nil
end
function BR.ctx_pack(b)
  return { kind = b.kind, sort = S.br_sort == "used" and "used" or "name", f = BR.fdef_pack(b.f, b.tab) }
end
function BR.ctx_save(b)
  r.SetExtState("TK Bit Devices", "browser_ctx_" .. (b.ctx or "add"), (J.enc(BR.ctx_pack(b)):gsub("[\r\n]+%s*", " ")), true)
end
-- the current selections are this place's saved start (the key shows it)
function BR.ctx_same(b)
  local o = BR.ctx_get(b.ctx)
  return o ~= nil and J.enc(BR.ctx_pack(b)) == J.enc(o)
end
-- opening: the place's start, when one is saved (its sort for this time only)
function BR.ctx_apply(b)
  local o = BR.ctx_get(b.ctx)
  if not o then return false end
  b.kind = o.kind
  local t2
  b.f, t2 = BR.fdef_unpack(o.f or {})
  b.tab = t2 or b.tab
  if o.sort == "used" or o.sort == "name" then S.br_sort = o.sort end
  return true
end
-- a second click on the section you are in (Bitwig: clears the search): back to this place's saved
-- filters when they belong to this section, else every filter and the search off
function BR.kind_again(b)
  local o = BR.ctx_get(b.ctx)
  b.q, b.sel = "", nil
  if o and o.kind == b.kind then
    local t2
    b.f, t2 = BR.fdef_unpack(o.f or {})
    b.tab = t2 or b.tab
  else
    b.f = {}
  end
end
-- Snapshots (Bitwig): a search saved under a name - section, filters, open filter tab, search text,
-- sort - and called back from the magnifier in the search bar. browser.json "snaps", per browser
-- (device / modulator): { name, mod, kind, q, sort, f }
function BR.snaps(b)
  local d = BR.data()
  d.snaps = d.snaps or {}
  local out = {}
  for k, sn in ipairs(d.snaps) do
    if (sn.mod == true) == (b.mode == "mod") then out[#out + 1] = { k = k, sn = sn } end
  end
  return out
end
function BR.snap_save(b, name)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return false end
  local d = BR.data()
  d.snaps = d.snaps or {}
  local sn = { name = name, mod = b.mode == "mod" or nil, kind = b.kind, q = b.q ~= "" and b.q or nil,
    sort = S.br_sort == "used" and "used" or "name", f = BR.fdef_pack(b.f, b.tab) }
  for k, o in ipairs(d.snaps) do              -- (the same name again: that one is replaced)
    if o.name == name and (o.mod == true) == (b.mode == "mod") then d.snaps[k] = sn; BR.save(); return true end
  end
  d.snaps[#d.snaps + 1] = sn
  BR.save()
  return true
end
-- call one back: what this browser has of it (a section it does not have stays as it is)
function BR.snap_load(b, sn, kinds)
  BR.pf_leave(b)
  for _, k in ipairs(kinds) do if k[1] == sn.kind then b.kind = sn.kind end end
  local t2
  b.f, t2 = BR.fdef_unpack(sn.f or {})
  b.tab = t2 or b.tab
  b.q, b.sel = sn.q or "", nil
  if sn.sort == "used" or sn.sort == "name" then S.br_sort = sn.sort end
end
function BR.snap_del(k)
  local d = BR.data()
  if d.snaps and d.snaps[k] then table.remove(d.snaps, k); BR.save() end
end
-- Smart collections (Bitwig): a section and its filters saved as a source of its own, with a name and
-- a colour. Its filters are locked: what it shows is worked out again each time (a new plug-in that
-- fits is in it), and the filter values offered are only those inside it. browser.json "smart":
-- { name, col, mod, kind, f }; b.smart = its number while it is the source.
BR.SMCOL = { 0xE8584AFF, 0xF29A2EFF, 0xF2D84AFF, 0x5CC86AFF, 0x4AC8C0FF, 0x4AA3E0FF, 0xB46CF0FF, 0xE070B8FF }
function BR.smarts(b)
  local d = BR.data()
  d.smart = d.smart or {}
  local out = {}
  for k, sm in ipairs(d.smart) do
    if (sm.mod == true) == (b.mode == "mod") then out[#out + 1] = { k = k, sm = sm } end
  end
  return out
end
function BR.smart_get(k) return k and (BR.data().smart or {})[k] or nil end
function BR.smart_save(b, name, col)
  name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return nil end
  local d = BR.data()
  d.smart = d.smart or {}
  local base = BR.smart_get(b.smart)               -- (from inside one: its locks and these filters together)
  local f = BR.fdef_pack(b.f, b.tab)
  if base then
    for kk, v in pairs(base.f or {}) do if f[kk] == nil then f[kk] = v end end
  end
  local sm = { name = name, col = col or BR.SMCOL[1], mod = b.mode == "mod" or nil, kind = b.kind, f = f }
  for k, o in ipairs(d.smart) do
    if o.name == name and (o.mod == true) == (b.mode == "mod") then d.smart[k] = sm; BR.save(); return k end
  end
  d.smart[#d.smart + 1] = sm
  BR.save()
  return #d.smart
end
function BR.smart_del(k)
  local d = BR.data()
  if d.smart and d.smart[k] then table.remove(d.smart, k); BR.save() end
end
-- e passes the filters f (the list's own test, without the search): a smart collection's locks
function BR.fmatch(e, f, cat)
  if f.cat and next(f.cat) then
    local any = false
    for _, c in ipairs(e.cats or {}) do if f.cat[c] then any = true end end
    if not any then return false end
  end
  if f.ven and e.vendor ~= f.ven then return false end
  if f.fmt and e.fmt ~= f.fmt then return false end
  if f.loc and e.loc ~= f.loc then return false end
  if f.dir and not BR.in_dir(f.dir, e) then return false end
  if f.ddir and not BR.in_dir(f.ddir, e, "ddir") then return false end
  if f.fold and not (cat.folders[f.fold] and BR.in_folder(cat.folders[f.fold], e)) then return false end
  if f.coll and not BR.in_coll(e.key, f.coll) then return false end
  return true
end
-- into a plug-in's presets (the list shows them instead) and back, with the filters it had
function BR.pf_enter(b, e)
  b.pf, b.pf_back = e, { f = b.f, q = b.q, sel = e, tab = b.tab }
  b.f, b.q, b.sel, b.tab = {}, "", nil, "cat"
end
function BR.pf_leave(b)
  if not b.pf then return end
  local k = b.pf_back
  b.f, b.q, b.sel, b.tab = k.f, k.q, k.sel, k.tab
  b.pf, b.pf_back = nil, nil
end
function D.browser()
  if not S.br then return end
  local b = S.br
  local tr = H.track_by_guid(b.track)
  if not tr then S.br = nil; return end
  local cat = BR.load()
  if not b.f then BR.ctx_apply(b) end              -- (just opened: this place's saved start, if any)
  b.tab = b.tab or "cat"
  b.f = b.f or {}
  local W0, H0 = 900, 560
  if S.br_open then
    S.br_open = nil
    local vx, vy = r.ImGui_Viewport_GetCenter(r.ImGui_GetMainViewport(ctx))
    r.ImGui_SetNextWindowPos(ctx, vx, vy, r.ImGui_Cond_Appearing(), 0.5, 0.5)
  end
  r.ImGui_SetNextWindowSize(ctx, W0, H0, r.ImGui_Cond_FirstUseEver())
  -- Bitwig's frame (measured): round corners (10), a 3 px border in 4C4C4C, no title bar (drag it by
  -- an empty spot; Cancel or Esc closes it)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x121212FF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x4C4C4CFF)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 3, 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 10)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 3)
  local title = b.mode == "mod" and "Add a modulator" or b.mode == "ext" and "Plug-in as modulator" or b.replace and ("Replace " .. (b.rname or "device"))
    or (b.t and b.t.kind == "pad") and ("Pad " .. H.note(b.t.note)) or "Add a device"
  local vis, open = r.ImGui_Begin(ctx, title .. "###tkbitbrowser", true,
    r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar()
    | (r.ImGui_WindowFlags_NoDocking and r.ImGui_WindowFlags_NoDocking() or 0) | r.ImGui_WindowFlags_NoScrollbar())
  r.ImGui_PopStyleVar(ctx, 3)
  r.ImGui_PopStyleColor(ctx, 3)
  if vis then
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
    local ww, wh = r.ImGui_GetContentRegionAvail(ctx)
    local AW, BW, DW = 46, 210, 210
    local CW = math.max(180, ww - AW - BW - DW)
    local ax, bx, cx, dx = x0, x0 + AW, x0 + AW + BW, x0 + AW + BW + CW
    local y1 = y0 + wh
    -- our devices only where a place is known (not on a pad, not as a modulator)
    local devs_ok = b.mode ~= "ext" and b.mode ~= "mod" and b.t ~= nil and b.t.kind ~= "pad"
    local kinds = b.mode == "mod" and BR_MKINDS or BR_KINDS
    -- A: the kinds (Bitwig's tiles, low in the column)
    local ky = y0 + 8
    for _, k in ipairs(kinds) do
      -- (FX chains / templates only where devices can go; a template not as a modulator / on a pad)
      local fits = not ((k[1] == "chain" or k[1] == "tpl" or k[1] == "bit") and not devs_ok)
      local on = b.kind == k[1] and not b.smart
      if fits then
      local hit, hov = D.nhit("##brk" .. k[1], ax + 7, ky, 32, 32, on and (k[2] .. "\nClick again: back to this place's saved filters (or all off)") or k[2])
      if on then r.ImGui_DrawList_AddRect(dl, ax + 5, ky - 2, ax + 41, ky + 34, 0xE6E6E6FF, 5, 0, 1.5) end
      U.i_tile(dl, ax + 9, ky + 2, 28, k[1], not on and not hov)
      if hit then
        BR.pf_leave(b)
        if b.kind == k[1] and not b.smart then BR.kind_again(b) else b.kind = k[1]; b.smart = nil; b.sel = nil end
        if b.mode ~= "mod" then S.br_kind = k[1] end
      end
      ky = ky + 40
      end
    end
    for _, it in ipairs(BR.smarts(b)) do             -- (the smart collections: their own sources)
      local sm = it.sm
      local fits = (sm.kind ~= "chain" and sm.kind ~= "tpl" and sm.kind ~= "bit") or devs_ok
      if fits and ky < y1 - 34 then
        local on = b.smart == it.k
        local hit, hov = D.nhit("##brsm" .. it.k, ax + 7, ky, 32, 32, sm.name .. "\nSmart collection")
        if on then r.ImGui_DrawList_AddRect(dl, ax + 5, ky - 2, ax + 41, ky + 34, 0xE6E6E6FF, 5, 0, 1.5) end
        local sc = sm.col or BR.SMCOL[1]
        if not on and not hov then sc = U.mixc(sc, 0x121212FF, 0.35) end
        local tx, ty = ax + 9, ky + 2
        if on then r.ImGui_DrawList_AddRectFilled(dl, tx, ty, tx + 28, ty + 28, U.mixc(sc, 0x121212FF, 0.8), 4) end
        r.ImGui_DrawList_AddRect(dl, tx + 1, ty + 1, tx + 27, ty + 27, sc, 4, 0, 2)
        r.ImGui_DrawList_AddCircle(dl, tx + 12, ty + 12, 5.5, sc, 16, 2)
        r.ImGui_DrawList_AddLine(dl, tx + 16, ty + 16, tx + 21, ty + 21, sc, 2.4)
        if hit then
          BR.pf_leave(b)
          if on then b.f, b.q = {}, "" else b.smart, b.kind, b.f, b.q = it.k, sm.kind, {}, "" end
          b.sel = nil
        end
        ky = ky + 40
      end
    end
    if b.mode ~= "mod" then                         -- the bin, at the bottom: what Delete moved away
      local ny = #BR.trash_list()
      local by2 = math.max(ky + 8, y1 - 44)
      local on = b.kind == "bin"
      local hit, hov = D.nhit("##brkbin", ax + 7, by2, 32, 32, "Deleted" .. (ny == 0 and ": empty"
        or (": " .. ny .. (ny == 1 and " file" or " files") .. "\nRestore them, or delete them for good")))
      if on then r.ImGui_DrawList_AddRect(dl, ax + 5, by2 - 2, ax + 41, by2 + 34, 0xE6E6E6FF, 5, 0, 1.5) end
      U.i_tile(dl, ax + 9, by2 + 2, 28, "bin", not on and not hov)
      if ny > 0 then r.ImGui_DrawList_AddCircleFilled(dl, ax + 35, by2 + 5, 3, 0xE8A33CFF, 8) end
      if hit then BR.tlist = nil; b.kind = "bin"; b.sel = nil; BR.pf_leave(b) end
    end
    if b.mode == "mod" and b.kind ~= "mod" and b.kind ~= "plug" and b.kind ~= "recent" then b.kind = "mod" end
    if not devs_ok and b.mode ~= "mod" and (b.kind == "chain" or b.kind == "tpl" or b.kind == "bit") then b.kind = "fx" end
    -- the entries of this kind: worked out again only when something they depend on changed (CPU:
    -- every frame over 3000+ plug-ins, and the folder counts over all of them, cost ~8-10 %)
    local sigA = table.concat({ b.kind, b.kind == "bin" and tostring(BR.trash_list()) or "", tostring(devs_ok), tostring(cat), tostring(BR.ver or 0), tostring(b.track), b.pf and b.pf.key or "", b.mode, #MP.load().presets, tostring(b.smart), tostring(BR.smver or 0) }, "|")
    b.cA = b.cA or {}
    local base = b.cA.base
    if b.cA.sig ~= sigA then
    base = {}
    local bits = devs_ok and BR.bitdevs(tr) or {}
    if b.pf then                                    -- a plug-in's presets
      for _, e in ipairs(BR.presets(b.pf)) do base[#base + 1] = e end
    elseif b.kind == "mod" then                     -- the modulators, by group, and your presets of them
      for _, e in ipairs(BR.bitmods()) do base[#base + 1] = e end
      for _, e in ipairs(BR.modpresets()) do base[#base + 1] = e end
    elseif b.kind == "bin" then                     -- what Delete moved away
      for _, e in ipairs(BR.trash_entries()) do base[#base + 1] = e end
    elseif b.kind == "bit" then                         -- everything of our own: devices, containers, modulators
      for _, e in ipairs(bits) do base[#base + 1] = e end
      if not TKBIT_BROWSER then for _, e in ipairs(BR.bitmods()) do base[#base + 1] = e end end
    elseif b.kind == "recent" then                      -- the last ones picked, newest first
      local byk = {}
      for _, e in ipairs(bits) do byk[e.key] = e end
      if (devs_ok or b.mode == "mod") and not TKBIT_BROWSER then for _, e in ipairs(BR.bitmods()) do byk[e.key] = e end end
      if b.mode == "mod" then for _, e in ipairs(BR.modpresets()) do byk[e.key] = e end end
      for _, e in ipairs(cat.list) do e.loc = e.loc or "Plug-ins"; byk[e.key] = e end
      for _, key in ipairs(BR.data().recent) do
        local e = byk[key]
        if e and (devs_ok or (e.kind ~= "chain" and e.kind ~= "tpl")) and (b.mode ~= "mod" or e.kind ~= "mod" or e.mod or e.mpre) then
          base[#base + 1] = e
        end
      end
    else
      if b.kind ~= "plug" and b.kind ~= "chain" and b.kind ~= "tpl" then
        for _, e in ipairs(bits) do if b.kind == "all" or e.kind == b.kind then base[#base + 1] = e end end
      end
      for _, e in ipairs(cat.list) do
        e.loc = e.loc or "Plug-ins"
        local ok
        if b.kind == "all" then ok = e.kind ~= "tpl" and (devs_ok or e.kind ~= "chain")
        elseif b.kind == "plug" then ok = e.kind == "inst" or e.kind == "fx" or e.kind == "note"
        else ok = e.kind == b.kind end
        if ok then base[#base + 1] = e end
      end
    end
    local sm = BR.smart_get(b.smart)
    if sm then
      local lf = BR.fdef_unpack(sm.f or {})
      if lf.ddir then BR.disk_apply(cat) end
      local keep = {}
      for _, e in ipairs(base) do if BR.fmatch(e, lf, cat) then keep[#keep + 1] = e end end
      base = keep
    end
    b.cA.sig, b.cA.base = sigA, base
    end
    -- FX chains and track templates: Folder is the folders on disk (b.f.dir), for the others REAPER's
    -- FX folders (b.f.fold). With folders there, Folder opens by itself; leaving puts the tab back
    local dkind = (b.kind == "chain" or b.kind == "tpl") and not b.pf
    if b.dirk ~= b.kind then
      b.dirk, b.f.dir = b.kind, nil
      if b.dirtab then
        if b.tab == "fold" then b.tab = b.dirtab end
        b.dirtab = nil
      end
      if dkind and b.tab ~= "fold" and #BR.dirtree(base) > 0 then b.dirtab, b.tab = b.tab, "fold" end
    end
    -- the plug-in kinds: Folder is REAPER's folders or (Disk) the plug-ins' folders on disk (b.f.ddir)
    local pkind = not dkind and not b.pf and ((b.mode ~= "mod" and (b.kind == "all" or b.kind == "inst" or b.kind == "fx" or b.kind == "note"))
      or b.kind == "plug")
    S.br_fdisk = S.br_fdisk or r.GetExtState("TK Bit Devices", "browser_folders")
    local fdisk = pkind and S.br_fdisk == "disk"
    -- the modulators (Alain): Folder is a tree, Modulators / <group> and Presets / <modulator kind>
    local mtree = b.mode == "mod" and b.kind == "mod" and not b.pf
    local ftree = fdisk or mtree
    if fdisk and (b.tab == "fold" or b.f.ddir) then BR.disk_apply(cat) end
    local function fkey(tab)
      if tab == "fold" and dkind then return "dir" elseif tab == "fold" and ftree then return "ddir" end
      return tab
    end
    -- B: the kind's name and big tile, the filter rows, the values of the one chosen
    local kname = "?"
    for _, k in ipairs(kinds) do if k[1] == b.kind then kname = k[2] end end
    if b.kind == "bin" then kname = "Deleted" end
    if b.pf then kname = H.fit("Presets: " .. b.pf.name, BW - 50) end
    if not b.pf and BR.smart_get(b.smart) then kname = H.fit(BR.smart_get(b.smart).name, BW - 50) end
    do
      r.ImGui_PushFont(ctx, font_bold, 13)
      local tw = r.ImGui_CalcTextSize(ctx, kname)
      r.ImGui_PopFont(ctx)
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 13, bx + (BW - tw) / 2, y0 + 12, C.text, kname)
      if b.replace or b.dest then                   -- (what this browser is for: replacing, or on its own, the track)
        local tt = H.fit(b.replace and title or b.dest, BW - 20)
        local tw2 = r.ImGui_CalcTextSize(ctx, tt)
        r.ImGui_DrawList_AddText(dl, bx + (BW - tw2) / 2, y0 + 98, C.accent, tt)
      end
      U.i_tile(dl, bx + (BW - 60) / 2, y0 + 36, 60, b.kind)
    end
    local function fval(tab)
      if tab == "cat" then
        local cl = {}
        for c in pairs(b.f.cat or {}) do cl[#cl + 1] = c end
        table.sort(cl)
        return #cl > 0 and table.concat(cl, ", ") or nil
      elseif tab == "fold" and dkind then return b.f.dir and (b.f.dir == "" and "(no folder)" or b.f.dir:match("([^/]*)$")) or nil
      elseif tab == "fold" and ftree then return b.f.ddir and (b.f.ddir == "" and "(no folder)" or b.f.ddir:match("([^/]*)$")) or nil
      elseif tab == "fold" then return b.f.fold and cat.folders[b.f.fold] and cat.folders[b.f.fold].name or nil
      elseif tab == "coll" then return b.f.coll and BR.COLL[b.f.coll] and BR.cname(b.f.coll) or nil end
      return b.f[tab]
    end
    local ry = y0 + 108 + ((b.replace or b.dest) and 14 or 0)    -- (room for "Replace ..." / "To: ..." under the big tile)
    for n, tb in ipairs(BR_TABS) do
      local col = (n - 1) % 2
      local rx = bx + 6 + col * (BW - 12) / 2
      local rw = (BW - 12) / 2 - 2
      local on = b.tab == tb[1]
      local val = fval(tb[1])
      local hit, hov = D.nhit("##brt" .. tb[1], rx, ry, rw, 22, val and (tb[2] .. ": " .. val .. "\nRight-click: clear") or ("Show the " .. tb[2]:lower() .. " values"))
      if on then r.ImGui_DrawList_AddRectFilled(dl, rx, ry, rx + rw, ry + 22, 0x000000FF, 3) end
      if val then
        r.ImGui_DrawList_AddCircleFilled(dl, rx + 10, ry + 11, 3, 0x149AF7FF, 10)
      else
        U.i_star(dl, rx + 10, ry + 11, 4.5, 0xB3B3B3FF)
      end
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, rx + 21, ry + 4, on and 0x149AF7FF or (hov and C.text or 0xB3B3B3FF), H.fit(val or tb[2], rw - 24))
      if hit then b.tab = tb[1] end
      if r.ImGui_IsItemClicked(ctx, 1) then
        if tb[1] == "cat" then b.f.cat = nil else b.f[fkey(tb[1])] = nil end
        b.sel = nil
      end
      if col == 1 then ry = ry + 25 end
    end
    if not b.pf and b.kind ~= "bin" then             -- (Bitwig's Use current selections for this context)
      local same = BR.ctx_same(b)
      local place = BR.CTX[b.ctx or "add"] or "this place"
      local sx, sy, sw = bx + 6, ry + 4, BW - 12
      local sh, shov = D.nhit("##brctx", sx, sy, sw, 18, (same and "Saved: " or "")
        .. "When the browser opens from " .. place .. ", it starts here:\nthis section, these filters, the open filter tab and the sort."
        .. (same and "" or "\nClick to save them.") .. "\nClick the section again: back to them (or all off).")
      r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + sw, sy + 18, shov and 0x3A3A3AFF or 0x262626FF, 3)
      local st = H.fit((same and "Start for " or "Use for ") .. place, sw - 12)
      local stw = r.ImGui_CalcTextSize(ctx, st) * 11 / 13
      r.ImGui_DrawList_AddTextEx(dl, font, 11, sx + (sw - stw) / 2, sy + 3, same and 0x149AF7FF or C.text, st)
      if sh and not same then BR.ctx_save(b) end
      ry = ry + 24
    end
    ry = ry + 30
    -- the values: "Any ..." first, then each with its count among the entries of this kind
    r.ImGui_DrawList_AddRectFilled(dl, bx, ry, cx, y1, 0x000000FF)
    local sigB = sigA .. "|" .. b.tab .. (fdisk and "|disk" or "")
    b.cB = b.cB or {}
    local vals, counts = b.cB.vals, b.cB.counts
    if b.cB.sig ~= sigB then
    vals, counts = {}, {}
    local function addv(v) if not counts[v] then counts[v] = 0; vals[#vals + 1] = v end; counts[v] = counts[v] + 1 end
    for _, e in ipairs(base) do
      if b.tab == "cat" then for _, c in ipairs(e.cats) do addv(c) end
      elseif b.tab == "ven" then if (e.vendor or "") ~= "" then addv(e.vendor) end
      elseif b.tab == "fmt" then addv(e.fmt)
      elseif b.tab == "loc" then addv(e.loc) end
    end
    if b.tab == "coll" then
      for n2 = 1, #BR.COLL do
        local c2 = 0
        for _, e in ipairs(base) do if BR.in_coll(e.key, n2) then c2 = c2 + 1 end end
        vals[#vals + 1] = n2; counts[n2] = c2
      end
    elseif b.tab == "fold" and dkind then
      vals = BR.dirtree(base)
    elseif b.tab == "fold" and ftree then
      vals = BR.dirtree(base, "ddir")
    elseif b.tab == "fold" then
      for k2, f in ipairs(cat.folders) do
        local n2 = 0
        for _, e in ipairs(base) do if BR.in_folder(f, e) then n2 = n2 + 1 end end
        if n2 > 0 then vals[#vals + 1] = k2; counts[k2] = n2 end
      end
    else
      table.sort(vals, function(p, q) return tostring(p):lower() < tostring(q):lower() end)
    end
    b.cB.sig, b.cB.vals, b.cB.counts = sigB, vals, counts
    end
    local dtree = b.tab == "fold" and (dkind or ftree) and vals   -- (folders on disk: the closed ones' subfolders hidden)
    local okind = fdisk and "disk" or b.kind
    if dtree then vals = BR.dir_vis(dtree, BR.dir_open(okind)) end
    if b.tab == "fold" and pkind then                -- REAPER's folders, or the plug-ins' folders on disk
      local pick = D.segkeys(dl, "##brfdisk", bx + 8, ry + 3, 18, {
        { "REAPER", 64, "Your folders from REAPER's FX browser" },
        { "Disk", 52, "The plug-ins' folders on disk (VST, VST3, CLAP, JS), as they are installed\n(read once; Rescan reads them again)" } },
        fdisk and 1 or 0, 0x149AF7FF)
      if pick then
        S.br_fdisk = pick == 1 and "disk" or "reaper"
        r.SetExtState("TK Bit Devices", "browser_folders", S.br_fdisk, true)
        b.f.fold, b.f.ddir, b.sel = nil, nil, nil
      end
      ry = ry + 26
    end
    local tname = ({ cat = "Category", ven = "Creator", fmt = "File Kind", loc = "Location", fold = "Folder", coll = "Collection" })[b.tab]
    r.ImGui_SetCursorScreenPos(ctx, bx, ry + 2)
    local cfoot = (b.tab == "coll" and not b.pf) and (b.f.coll and 62 or 34) or 0
    if r.ImGui_BeginChild(ctx, "##brvals", BW - 2, math.max(20, y1 - ry - 4 - cfoot)) then
      local vdl = r.ImGui_GetWindowDrawList(ctx)
      local function vrow(id, label, cnt, on, any, ccol, star, ind)
        ind = math.min(ind or 0, 5) * 12              -- (a subfolder: indented)
        local vx0, vy0 = r.ImGui_GetCursorScreenPos(ctx)
        local hit = r.ImGui_InvisibleButton(ctx, id, BW - 10, 22)
        local hv = r.ImGui_IsItemHovered(ctx)
        if on then r.ImGui_DrawList_AddRectFilled(vdl, vx0, vy0, vx0 + BW - 10, vy0 + 22, 0x0E1921FF)
        elseif hv then r.ImGui_DrawList_AddRectFilled(vdl, vx0, vy0, vx0 + BW - 10, vy0 + 22, 0x0A0F14FF) end
        if any then U.i_star(vdl, vx0 + 16, vy0 + 11, 5, 0xB3B3B3FF)
        elseif ccol then U.i_coll(vdl, vx0 + 16, vy0 + 11, 6, ccol, true, star)
        else U.i_disc(vdl, vx0 + 16 + ind, vy0 + 11, 7) end
        r.ImGui_DrawList_AddTextEx(vdl, font_bold, 12, vx0 + 30 + ind, vy0 + 4, C.text, H.fit(label, BW - 80 - ind))
        local lw = math.min(BW - 80 - ind, r.ImGui_CalcTextSize(ctx, label) * 12 / 11)
        r.ImGui_DrawList_AddTextEx(vdl, font, 10, vx0 + 34 + ind + lw, vy0 + 6, 0x7A7A7AFF, tostring(cnt))
        return hit
      end
      local anyon = (b.tab == "cat" and not (b.f.cat and next(b.f.cat))) or (b.tab ~= "cat" and b.f[fkey(b.tab)] == nil)
      if vrow("##brvany", "Any " .. tname, #base, anyon, true) then
        if b.tab == "cat" then b.f.cat = nil else b.f[fkey(b.tab)] = nil end
        b.sel = nil
      end
      local vfirst = math.max(1, math.floor(r.ImGui_GetScrollY(ctx) / 22))
      local vlast = math.min(#vals, vfirst + math.ceil((y1 - ry) / 22) + 1)
      if vfirst > 1 then r.ImGui_SetCursorPosY(ctx, vfirst * 22) end
      for n = vfirst, vlast do
        local v = vals[n]
        local dv = type(v) == "table" and v or nil     -- (a folder on disk)
        if dv then v = dv.path end
        local dopen = dv and dv.kids and BR.dir_open(okind)[v]
        local label = dv and dv.label or b.tab == "fold" and cat.folders[v].name or b.tab == "coll" and BR.cname(v) or v
        local on = (b.tab == "cat" and b.f.cat and b.f.cat[v]) or (b.tab ~= "cat" and b.f[fkey(b.tab)] == v)
        local cc = b.tab == "coll" and BR.COLL[v]
        local vhit = vrow("##brv" .. n, label, dv and dv.n or counts[v], on, false, cc and cc[2], cc and cc[3], dv and dv.depth)
        if dv and dv.kids then                       -- (a folder with subfolders: an arrow before it folds it)
          local ax, ay = r.ImGui_GetItemRectMin(ctx)
          local ind = math.min(dv.depth or 0, 5) * 12
          local mx = r.ImGui_GetMousePos(ctx)
          local onarrow = r.ImGui_IsItemHovered(ctx) and mx < ax + ind + 9
          local acol = onarrow and C.text or 0x8A8A8AFF
          local cx2, cy2 = ax + ind + 4, ay + 11
          if dopen then
            r.ImGui_DrawList_AddTriangleFilled(vdl, cx2 - 3.5, cy2 - 2, cx2 + 3.5, cy2 - 2, cx2, cy2 + 2.5, acol)
          else
            r.ImGui_DrawList_AddTriangleFilled(vdl, cx2 - 2, cy2 - 3.5, cx2 - 2, cy2 + 3.5, cx2 + 2.5, cy2, acol)
          end
          if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, (dopen and "Arrow: close (hide its subfolders)" or "Arrow: open (show its subfolders)")
              .. "\nShift: its subfolders too; double-click the name: open or close")
          end
          local dbl = r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0)
          if (vhit and onarrow) or dbl then
            BR.dir_fold(okind, v, not dopen, (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0 and dtree or nil)
            vhit = false                             -- (the arrow, or a double-click's second click: no pick)
          end
        end
        if vhit then
          if b.tab == "cat" then                    -- (categories: one, as a file explorer; Ctrl: several)
            b.f.cat = b.f.cat or {}
            if (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0 then
              b.f.cat[v] = (not b.f.cat[v]) or nil
            else
              local only = b.f.cat[v] and next(b.f.cat, nil) and not next(b.f.cat, next(b.f.cat, nil))
              b.f.cat = only and {} or { [v] = true }
            end
          else
            local fk = fkey(b.tab)
            if b.f[fk] ~= v then b.f[fk] = v else b.f[fk] = nil end
          end
          b.sel = nil
        end
      end
      -- (the rows take 22 px plus ImGui's spacing: below the last row as drawn, not as counted)
      local vend = math.max((#vals + 1) * 22, r.ImGui_GetCursorPosY(ctx))
      local drow = 0
      if fdisk and b.tab == "fold" then BR.disk_note(vdl, base, vend + 2); drow = 40 end
      r.ImGui_SetCursorPosY(ctx, vend + drow)
      r.ImGui_Dummy(ctx, 1, 1)
      r.ImGui_EndChild(ctx)
    end
    -- C: the search and the list
    r.ImGui_DrawList_AddRectFilled(dl, cx, y0, dx, y1, 0x000000FF)
    -- (a thin black line inside the grey frame, as Bitwig's)
    do
      local wx, wy = r.ImGui_GetWindowPos(ctx)
      local wsx, wsy = r.ImGui_GetWindowSize(ctx)
      r.ImGui_DrawList_AddRect(dl, wx + 3, wy + 3, wx + wsx - 3, wy + wsy - 3, 0x000000FF, 8, 0, 1)
    end
    do                                              -- (the magnifier: Bitwig's search menu, with the snapshots)
      local mh, mhov = D.nhit("##brsnapk", cx + 4, y0 + 4, 26, 24, "Snapshots: save this search, or call one back")
      local mc = mhov and C.text or 0xB4B4B4FF
      r.ImGui_DrawList_AddCircle(dl, cx + 14, y0 + 14, 5.5, mc, 16, 1.6)
      r.ImGui_DrawList_AddLine(dl, cx + 18, y0 + 18, cx + 22, y0 + 22, mc, 1.8)
      r.ImGui_DrawList_AddTriangleFilled(dl, cx + 22, y0 + 10, cx + 28, y0 + 10, cx + 25, y0 + 13.5, mc)
      if mh then S.brsnap = { buf = "", first = true }; r.ImGui_OpenPopup(ctx, "##brsnapp") end
      if r.ImGui_BeginPopup(ctx, "##brsnapp") then
        local m = S.brsnap or { buf = "" }
        S.brsnap = m
        r.ImGui_TextDisabled(ctx, "SAVE SNAPSHOT")
        if m.first then r.ImGui_SetKeyboardFocusHere(ctx); m.first = false end
        r.ImGui_SetNextItemWidth(ctx, 170)
        local _, buf = r.ImGui_InputTextWithHint(ctx, "##brsnapn", "Name", m.buf)
        m.buf = buf
        local enter = r.ImGui_IsItemFocused(ctx) and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false))
        r.ImGui_SameLine(ctx)
        if (r.ImGui_Button(ctx, "Save") or enter) and BR.snap_save(b, m.buf) then m.buf = "" end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "The section, filters, open filter tab, search text and sort\n(the same name again: replaces that one)") end
        local list = BR.snaps(b)
        r.ImGui_Separator(ctx)
        r.ImGui_TextDisabled(ctx, #list > 0 and "SNAPSHOTS" or "No snapshots yet")
        local del
        for _, it in ipairs(list) do
          r.ImGui_PushID(ctx, it.k)
          if r.ImGui_Selectable(ctx, it.sn.name, false, 0, 170) then BR.snap_load(b, it.sn, kinds); r.ImGui_CloseCurrentPopup(ctx) end
          if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Call it back") end
          r.ImGui_SameLine(ctx, 186)
          if r.ImGui_SmallButton(ctx, "x") then del = it.k end
          if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Delete this snapshot") end
          r.ImGui_PopID(ctx)
        end
        if del then BR.snap_del(del) end
        r.ImGui_Separator(ctx)
        r.ImGui_TextDisabled(ctx, "SAVE SMART COLLECTION")
        r.ImGui_SetNextItemWidth(ctx, 170)
        local _, sbuf = r.ImGui_InputTextWithHint(ctx, "##brsmn", "Name", m.sbuf or "")
        m.sbuf = sbuf
        local senter = r.ImGui_IsItemFocused(ctx) and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false))
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Save##sm") or senter then
          local k = BR.smart_save(b, m.sbuf, BR.SMCOL[m.scol or 1])
          if k then b.smart, b.f, b.q, b.sel = k, {}, "", nil; BR.smver = (BR.smver or 0) + 1; m.sbuf = ""; r.ImGui_CloseCurrentPopup(ctx) end
        end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "This section and its filters as a source of its own (left column):\nits filters stay locked, and new plug-ins that fit are in it") end
        local pdl = r.ImGui_GetWindowDrawList(ctx)
        for ci, cc in ipairs(BR.SMCOL) do
          if ci > 1 then r.ImGui_SameLine(ctx, 0, 4) end
          local qx, qy = r.ImGui_GetCursorScreenPos(ctx)
          if r.ImGui_InvisibleButton(ctx, "##smc" .. ci, 18, 18) then m.scol = ci end
          r.ImGui_DrawList_AddCircleFilled(pdl, qx + 9, qy + 9, 7, cc, 14)
          if (m.scol or 1) == ci then r.ImGui_DrawList_AddCircle(pdl, qx + 9, qy + 9, 8.5, 0xE6E6E6FF, 14, 1.5) end
        end
        local cur = BR.smart_get(b.smart)
        if cur then
          r.ImGui_Separator(ctx)
          if r.ImGui_Selectable(ctx, "Delete smart collection " .. cur.name) then
            BR.smart_del(b.smart); b.smart = nil; BR.smver = (BR.smver or 0) + 1; r.ImGui_CloseCurrentPopup(ctx)
          end
        end
        r.ImGui_EndPopup(ctx)
      end
    end
    r.ImGui_SetCursorScreenPos(ctx, cx + 32, y0 + 6)
    r.ImGui_SetNextItemWidth(ctx, CW - 136)
    if b.focus then r.ImGui_SetKeyboardFocusHere(ctx); b.focus = false end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), 0x000000FF)
    local _, q = r.ImGui_InputTextWithHint(ctx, "##brq", "Search", b.q or "")
    r.ImGui_PopStyleColor(ctx)
    if q ~= b.q then b.q = q; b.sel = nil end
    if (b.q or "") ~= "" then
      local qh, qhov = D.nhit("##brqx", dx - 26, y0 + 8, 18, 18, "Clear the search")
      r.ImGui_DrawList_AddLine(dl, dx - 21, y0 + 13, dx - 13, y0 + 21, qhov and C.text or C.dim, 1.4)
      r.ImGui_DrawList_AddLine(dl, dx - 13, y0 + 13, dx - 21, y0 + 21, qhov and C.text or C.dim, 1.4)
      if qh then b.q = ""; b.sel = nil end
    end
    S.br_sort = S.br_sort or r.GetExtState("TK Bit Devices", "browser_sort")
    local used = S.br_sort == "used"
    if not b.pf and b.kind ~= "recent" then        -- A-Z, or what you pick most on top
      local st = used and "Most used" or "A-Z"
      r.ImGui_PushFont(ctx, font, 11)
      local stw = r.ImGui_CalcTextSize(ctx, st)
      r.ImGui_PopFont(ctx)
      local sh, shov = D.nhit("##brsort", dx - 100, y0 + 8, 70, 18, used and "Sorted by how often you picked it. Click: A-Z" or "Sorted by name. Click: what you pick most first")
      r.ImGui_DrawList_AddTextEx(dl, font, 11, dx - 34 - stw, y0 + 10, used and 0x149AF7FF or (shov and C.text or C.dim), st)
      if sh then
        S.br_sort = used and "name" or "used"
        r.SetExtState("TK Bit Devices", "browser_sort", S.br_sort, true)
      end
    end
    local ql = (b.q or ""):lower()
    local fc = {}
    for c in pairs(b.f.cat or {}) do fc[#fc + 1] = c end
    table.sort(fc)
    local sigC = table.concat({ sigA, ql, table.concat(fc, ","), tostring(b.f.ven), tostring(b.f.fmt), tostring(b.f.loc),
      tostring(b.f.fold), tostring(b.f.coll), tostring(b.f.dir), tostring(used), tostring(b.f.ddir), tostring(ftree) }, "|")
    b.cC = b.cC or {}
    local shown = b.cC.shown
    if b.cC.sig ~= sigC then
    shown = {}
    for _, e in ipairs(base) do
      local ok = true
      if ql ~= "" then for w in ql:gmatch("%S+") do if not e.nl:find(w, 1, true) then ok = false; break end end end
      if ok and b.f.cat and next(b.f.cat) then
        local any = false
        for _, c in ipairs(e.cats) do if b.f.cat[c] then any = true end end
        ok = any
      end
      if ok and b.f.ven and e.vendor ~= b.f.ven then ok = false end
      if ok and b.f.fmt and e.fmt ~= b.f.fmt then ok = false end
      if ok and b.f.loc and e.loc ~= b.f.loc then ok = false end
      if ok and dkind and b.f.dir and not BR.in_dir(b.f.dir, e) then ok = false end
      if ok and ftree and b.f.ddir and not BR.in_dir(b.f.ddir, e, "ddir") then ok = false end
      if ok and not dkind and not ftree and b.f.fold and not (cat.folders[b.f.fold] and BR.in_folder(cat.folders[b.f.fold], e)) then ok = false end
      if ok and b.f.coll and not BR.in_coll(e.key, b.f.coll) then ok = false end
      if ok then shown[#shown + 1] = e end
    end
    if used and not b.pf and b.kind ~= "recent" then
      local cnt, pos = BR.data().count or {}, {}
      for k2, e in ipairs(shown) do pos[e] = k2 end
      table.sort(shown, function(p, q2)
        local cp, cq = cnt[p.key] or 0, cnt[q2.key] or 0
        if cp ~= cq then return cp > cq end
        return pos[p] < pos[q2]
      end)
    end
    b.cC.sig, b.cC.shown = sigC, shown
    end
    if not b.sel or not b.sel.nl then b.sel = shown[1] end
    local kdn = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow())
    local kup = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow())
    -- (not while a preset is being renamed: its popup counts as this window, and Enter / Esc are its own)
    if not S.brren and not r.ImGui_IsPopupOpen(ctx, "##brsnapp") and not r.ImGui_IsPopupOpen(ctx, "##brcrenp")
      and r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then
      local si
      if kdn or kup then for k2, e in ipairs(shown) do if e == b.sel then si = k2 end end end   -- (only on a key)
      if kdn and si and si < #shown then b.sel = shown[si + 1]; b.scrollto = true; b.touched = true end
      if kup and si and si > 1 then b.sel = shown[si - 1]; b.scrollto = true; b.touched = true end
      if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) and b.sel then BR.pick(b.sel) end
      if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then   -- (out of the presets first)
        if b.pf then BR.pf_leave(b) else open = false end
      end
    end
    r.ImGui_SetCursorScreenPos(ctx, cx, y0 + 34)
    if S.br and r.ImGui_BeginChild(ctx, "##brlist", CW, y1 - y0 - 34) then
      local ldl = r.ImGui_GetWindowDrawList(ctx)
      local lh = 23
      local first = math.max(1, math.floor(r.ImGui_GetScrollY(ctx) / lh) + 1)
      local last = math.min(#shown, first + math.ceil((y1 - y0) / lh) + 1)
      r.ImGui_SetCursorPosY(ctx, (first - 1) * lh)
      for k2 = first, last do
        local e = shown[k2]
        local lx0, ly0 = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_InvisibleButton(ctx, "##bre" .. k2, CW - 10, lh) then b.sel = e; b.touched = true end
        if r.ImGui_IsItemActive(ctx) and not S.brdrag and r.ImGui_IsMouseDragging(ctx, 0, 6) and e.kind ~= "tpl" and not e.mod and not e.of and not e.tk and not TKBIT_BROWSER and b.mode ~= "mod" then
          S.brdrag = { e = e, track = b.track }           -- (dropped by D.fx_drag: on a +, in a container, on a pad)
        end
        local hv = r.ImGui_IsItemHovered(ctx)
        if r.ImGui_IsItemClicked(ctx, 1) then b.sel = e; b.rowmenu = e; r.ImGui_OpenPopup(ctx, "##brrow") end
        if hv and r.ImGui_IsMouseDoubleClicked(ctx, 0) then BR.pick(e) end
        if not S.br then break end
        local on = b.sel == e
        if on and b.scrollto then r.ImGui_SetScrollHereY(ctx, 0.5); b.scrollto = false end
        if on then r.ImGui_DrawList_AddRectFilled(ldl, lx0, ly0, lx0 + CW - 10, ly0 + lh, 0x174871FF)
        elseif hv then r.ImGui_DrawList_AddRectFilled(ldl, lx0, ly0, lx0 + CW - 10, ly0 + lh, 0x0E1921FF) end
        U.i_entry(ldl, lx0 + 12, ly0 + 3, 17, e)
        r.ImGui_DrawList_AddTextEx(ldl, font_bold, 12, lx0 + 37, ly0 + 5, C.text, H.fit(e.name, CW - 110))
        local ft = (e.loc == "Devices" or e.kind == "chain" or e.kind == "tpl") and "" or e.fmt
        local fw = r.ImGui_CalcTextSize(ctx, ft)
        r.ImGui_DrawList_AddText(ldl, lx0 + CW - 20 - fw, ly0 + 5, 0x5A5A5AFF, ft)
        local dx2 = lx0 + CW - 28 - fw
        for n2 = #BR.COLL, 1, -1 do               -- (its collections: small dots, the star a small star)
          if BR.in_coll(e.key, n2) then
            U.i_coll(ldl, dx2, ly0 + lh / 2, 3.5, BR.COLL[n2][2], true, BR.COLL[n2][3])
            dx2 = dx2 - 10
          end
        end
      end
      if S.br and r.ImGui_BeginPopup(ctx, "##brrow") then
        local me = b.rowmenu
        if me and me.tk then
          local it = me.tk
          if BR.can_restore(it) and r.ImGui_MenuItem(ctx, "Restore") then H.later(function() BR.trash_restore(it) end) end
          if r.ImGui_MenuItem(ctx, "Delete for good...") then H.later(function() BR.trash_erase({ it }, true) end) end
        elseif me then
          if r.ImGui_MenuItem(ctx, "Add") then BR.pick(me) end
          if me.mpre and r.ImGui_MenuItem(ctx, "Rename...") then S.brren = { pr = me.mpre, buf = me.name, first = true } end
          if BR.can_delete(me) then
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "Delete...") then H.later(function() BR.delete(me) end) end
          elseif me.of and me.fmt == "Factory" then
            r.ImGui_Separator(ctx)
            r.ImGui_MenuItem(ctx, "Delete (a factory preset: no)", nil, false, false)
          end
        end
        r.ImGui_EndPopup(ctx)
      end
      -- renaming a modulator preset: a small field (Enter keeps it, Esc or a click outside drops it)
      if S.br and S.brren and S.brren.first then S.brren.first = false; r.ImGui_OpenPopup(ctx, "##brren") end
      if S.br and r.ImGui_BeginPopup(ctx, "##brren") then
        local rn = S.brren
        if rn then
          U.text_col(C.dim, "Rename the preset")
          r.ImGui_SetNextItemWidth(ctx, 220)
          if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
          local enter, buf = r.ImGui_InputText(ctx, "##brrenf", rn.buf, r.ImGui_InputTextFlags_EnterReturnsTrue())
          rn.buf = buf
          if enter then
            if MP.rename(rn.pr, rn.buf) and b.sel and b.sel.mpre == rn.pr then b.sel = nil end   -- (the list is made again)
            S.brren = nil
            r.ImGui_CloseCurrentPopup(ctx)
          end
        end
        r.ImGui_EndPopup(ctx)
      elseif S.brren and not S.brren.first then
        S.brren = nil
      end
      r.ImGui_SetCursorPosY(ctx, #shown * lh)
      r.ImGui_Dummy(ctx, 1, 1)
      if #shown == 0 then U.text_col(C.dim, b.kind == "bin" and #base == 0 and "   The bin is empty" or "   Nothing matches") end
      r.ImGui_EndChild(ctx)
    end
    -- D: what the chosen one is (Bitwig's: TYPE / CATEGORY / VENDOR, LOCATION)
    local e = S.br and b.sel
    if e then
      local iy = y0 + 12
      U.i_entry(dl, dx + 12, iy, 18, e)
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 13, dx + 38, iy + 1, C.text, H.fit(e.name, DW - 50))
      iy = iy + 32
      if e.what then
        r.ImGui_SetCursorScreenPos(ctx, dx + 12, iy)
        local wpx = r.ImGui_GetWindowPos(ctx)
        r.ImGui_PushTextWrapPos(ctx, dx + DW - 12 - wpx)
        U.text_col(0xC8C8C8FF, e.what)
        r.ImGui_PopTextWrapPos(ctx)
        local _, cy2 = r.ImGui_GetCursorScreenPos(ctx)
        iy = cy2 + 10
      end
      local function info(label, val)
        if not val or val == "" then return end
        r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 14, iy + 2, 0x8A8A8AFF, label)
        r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, dx + 84, iy, C.text, H.fit(val, DW - 96))
        iy = iy + 20
      end
      local kn = e.tk and e.tk.kind or e.mod and "Modulator" or "?"
      for _, k in ipairs(BR_KINDS) do if k[1] == e.kind then kn = k[2] end end
      info("TYPE", kn)
      info("CATEGORY", #e.cats > 0 and table.concat(e.cats, ", ") or nil)
      info("VENDOR", e.vendor)
      info("FOLDER", e.dir)
      info("FILE KIND", e.loc == "Devices" and nil or (e.fmt .. (e.inst and " instrument" or "")))
      iy = iy + 10
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 14, iy, 0x8A8A8AFF, "LOCATION")
      iy = iy + 16
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, dx + 14, iy, C.text, e.loc == "Devices" and "Devices" or H.fit(e.file or "", DW - 28))
      iy = iy + 24
      local inf = {}
      if e.loc ~= "Devices" and not e.of then
        if not e.finf then
          e.finf = {}
          for _, f in ipairs(cat.folders) do if BR.in_folder(f, e) then e.finf[#e.finf + 1] = f.name end end
        end
        inf = e.finf
      end
      if #inf > 0 then
        r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 14, iy, 0x8A8A8AFF, "FOLDERS")
        iy = iy + 16
        r.ImGui_SetCursorScreenPos(ctx, dx + 14, iy)
        local wpx = r.ImGui_GetWindowPos(ctx)
        r.ImGui_PushTextWrapPos(ctx, dx + DW - 12 - wpx)
        U.text_col(0xC8C8C8FF, table.concat(inf, ", "))
        r.ImGui_PopTextWrapPos(ctx)
        local _, cy3 = r.ImGui_GetCursorScreenPos(ctx)
        iy = cy3 + 6
      end
      -- COLLECTIONS: Bitwig's star and coloured dots, a click puts it in or takes it out
      if not e.tk then
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, dx + 14, iy, 0x8A8A8AFF, "COLLECTIONS")
      iy = iy + 16
      for n2, cc in ipairs(BR.COLL) do
        local ccx = dx + 22 + (n2 - 1) * 24
        local inside = BR.in_coll(e.key, n2)
        local ch, chov = D.nhit("##brc" .. n2, ccx - 10, iy - 1, 20, 20, (inside and "In " or "Put it in ") .. BR.cname(n2) .. (inside and "\nClick: take it out" or ""))
        U.i_coll(dl, ccx, iy + 9, 7, (chov and not inside) and U.mixc(cc[2], 0xFFFFFFFF, 0.3) or cc[2], inside, cc[3])
        if ch then BR.toggle_coll(e.key, n2) end
      end
      iy = iy + 28
      if e.kind == "chain" and not e.of then iy = D.chain_devs(dl, e, dx, iy, DW, y1 - 136) end
      -- TK FX Browser's screenshot of it, when there is one
      local sp = BR.shot(e.of or e)
      if sp then iy = iy + D.shot(dl, sp, dx + 12, iy, DW - 24, math.max(40, y1 - 136 - iy)) end
      end
    end
    if S.br then
      local by = y1 - 34
      local se = b.sel
      local plug = b.pf or (se and not se.of and not se.tk and se.loc ~= "Devices" and se)
      local pby = by - 62
      if b.pf then
        if U.bwbutton(dl, "##brpb", "Back to the list", dx + 8, pby, DW - 16, 24, false, "Back (Esc)") then BR.pf_leave(b) end
      elseif plug then
        local np = #BR.presets(plug)
        if np > 0 and U.bwbutton(dl, "##brps", "Presets (" .. np .. ")", dx + 8, pby, DW - 16, 24, false,
          "Show the presets of " .. plug.name .. "\n(your own, and the plug-in's programs REAPER knows)") then BR.pf_enter(b, plug) end
      end
      if BR.can_preview(se) then
        S.br_live = S.br_live == nil and r.GetExtState("TK Bit Devices", "browser_live") == "1" or S.br_live
        local vy = pby - 30
        local hw = (DW - 20) / 2
        local chain = se.kind == "chain" or se.kind == "tpl"
        local pon = chain and BR.cp_on(se)
        -- a template: what Preview will play, said above the keys
        local tsay, tcan, tmode
        if se.kind == "tpl" then
          tsay, tcan = BR.tpl_says(se, H.track_by_guid(b.track))
          tmode = BR.tpl_info(se).mode
          r.ImGui_DrawList_AddTextEx(dl, font, 11, dx + 10, vy - 16, tcan and 0x9A9A9AFF or 0xE0B030FF, H.fit(tsay, DW - 20))
        end
        if U.bwbutton(dl, "##brpv", pon and "Stop preview" or (tmode == "fx" and "Preview on track" or "Preview"), dx + 8, vy, hw, 24, pon, se.kind == "tpl"
          and (tsay .. (tmode == "items" and "\nIts tracks go on hidden tracks and play soloed in a loop; the loop, cursor and solos come back when you stop."
            or tmode == "fx" and "\nIts FX go on a hidden track; play your project to hear the track through them." or "")
            .. "\nAll goes back when you stop, pick something or close the browser.")
          or chain and "Hear the track through this chain: play your project (or the track's input).\nIts sound goes to a hidden track with the chain; its own way out is off meanwhile.\nA chain with an instrument gets the track's MIDI notes instead.\nAll goes back when you stop, pick something or close the browser."
          or "Load it on a hidden track and play a chord\n(that track goes when the browser closes)") then
          if pon then H.later(BR.pv_stop)
          elseif se.kind == "tpl" and not tcan then H.say(tsay)
          else H.later(function() BR.pv_play(se) end) end
        end
        if U.bwbutton(dl, "##brlive", S.br_live and "Live: on" or "Live: off", dx + 12 + hw, vy, hw, 24, S.br_live,
          "Live: play every instrument or preset you select, or hear\nthe track through every FX chain you select\n(a big plug-in takes a moment to load)") then
          S.br_live = not S.br_live
          r.SetExtState("TK Bit Devices", "browser_live", S.br_live and "1" or "0", true)
        end
        if S.br_live then                           -- (only one you stay on: 0.4 s)
          if b.lv ~= se then b.lv, b.lvt = se, r.time_precise()
          elseif b.lvt and r.time_precise() - b.lvt > 0.4 and not r.ImGui_IsMouseDown(ctx, 0) then
            b.lvt = nil
            if b.lvsel then H.later(function() BR.pv_play(se) end) end
          end
          b.lvsel = b.lvsel or b.touched
        end
      end
      if b.tab == "coll" and not b.pf and b.f.coll and BR.COLL[b.f.coll] then
        local cn = b.f.coll
        if U.bwbutton(dl, "##brcren", H.fit("Rename " .. BR.cname(cn) .. "...", BW - 30), bx + 6, y1 - 58, BW - 14, 24, false,
          "Give this collection your own name (empty: its colour's name again)") then
          S.brcren = { n = cn, buf = BR.cname(cn), first = true }
          r.ImGui_OpenPopup(ctx, "##brcrenp")
        end
      end
      if r.ImGui_BeginPopup(ctx, "##brcrenp") then
        local m = S.brcren
        if m then
          r.ImGui_Text(ctx, "Name of the collection")
          if m.first then r.ImGui_SetKeyboardFocusHere(ctx); m.first = false end
          r.ImGui_SetNextItemWidth(ctx, 200)
          local _, buf = r.ImGui_InputText(ctx, "##brcrenf", m.buf)
          m.buf = buf
          local enter = r.ImGui_IsItemFocused(ctx) and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false))
          if enter or r.ImGui_Button(ctx, "OK") then BR.cname_set(m.n, m.buf); S.brcren = nil; r.ImGui_CloseCurrentPopup(ctx) end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, "Cancel") then S.brcren = nil; r.ImGui_CloseCurrentPopup(ctx) end
        end
        r.ImGui_EndPopup(ctx)
      end
      if b.tab == "coll" and not b.pf then
        if U.bwbutton(dl, "##brwf", "Write to REAPER's folders...", bx + 6, y1 - 30, BW - 14, 24, false,
          "Your collections as folders of REAPER's FX browser (Bit Favorites, Bit Red, ...)\nYour own folders stay as they are") then
          H.later(BR.write_folders)
        end
      end
      if b.kind == "bin" and not b.pf then         -- the bin: the chosen one back or away, or all of it away
        local hw = (DW - 20) / 2
        local it = se and se.tk
        if it and BR.can_restore(it) and U.bwbutton(dl, "##brrst", "Restore", dx + 8, pby, hw, 24, false,
          "Put it back where it came from" .. (it.tkbit and " (with its Bit data)" or "")) then
          H.later(function() BR.trash_restore(it) end)
        end
        if it and U.bwbutton(dl, "##brdel", "Delete...", dx + 12 + hw, pby, hw, 24, false, "Delete it for good (cannot be undone)") then
          H.later(function() BR.trash_erase({ it }, true) end)
        end
        local tl = BR.trash_list()
        if #tl > 0 and U.bwbutton(dl, "##brempty", "Empty the bin (" .. #tl .. ")...", dx + 8, pby + 30, DW - 16, 24, false,
          "Delete everything in the bin for good (cannot be undone)") then
          H.later(function() BR.trash_erase(tl, true) end)
        end
      end
      if b.kind ~= "bin" and U.bwbutton(dl, "##brscan", "Rescan", dx + 8, by - 32, DW - 16, 24, false, "Read REAPER's plug-in lists, tags, folders and presets again (after installing plug-ins)") then
        BR.cat, BR.pfiles, BR.chinfo, BR.knownidx, BR.tlist, BR.dmap, BR.tplinfo = nil, nil, nil, nil, nil, nil, {}
        os.remove(BR.dfile)                           -- (Folder > Disk reads the plug-ins' folders again)
      end
      if U.bwbutton(dl, "##brcancel", "Cancel", dx + 6, by, (DW - 16) / 2, 26, false, "Close (Esc)") then open = false end
      if U.bwbutton(dl, "##brok", b.kind == "bin" and "Restore" or "OK", dx + 10 + (DW - 16) / 2, by, (DW - 16) / 2, 26, true, b.kind == "bin" and "Put it back (or double-click it, or Enter)" or "Add it (or double-click it, or Enter)") and b.sel then BR.pick(b.sel) end
    end
    r.ImGui_End(ctx)
  end
  BR.pv_tick()
  local chs = r.GetExtState("TK Bit Devices", "chains_changed")   -- (a chain saved elsewhere: read the lists again)
  if chs ~= "" and chs ~= BR.chstamp then
    if BR.chstamp then BR.cat, BR.pfiles, BR.chinfo, BR.knownidx = nil, nil, nil, nil end
    BR.chstamp = chs
  end
  if not open then
    S.br = nil
    H.later(BR.pv_stop)
  end
end

-- one plug-in device; returns its width (it grows with the panes that are open)
-- Bitwig: one click on the name selects the device (its strip lights up grey, the edge stays),
-- a double-click folds it to the strip / unfolds it
function D.strip_bg(dl, x, y, h, sel)
  -- Bitwig: the strip a shade darker than the device's body (1A1A1A on 242424), lighter selected
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + STRIP, y + h, sel and C.dev_sel or C.dev_strip, 6,
    r.ImGui_DrawFlags_RoundCornersLeft())
end
-- folded or not is kept per project, on the track (P_EXT TKBIT_FOLD_<guid>)
function D.fold_key(guid) return "P_EXT:TKBIT_FOLD_" .. (guid:gsub("[{}]", "")) end
function D.folded(tr, guid)
  local f = S.fold[guid]
  if f == nil then
    local _, v = r.GetSetMediaTrackInfo_String(tr, D.fold_key(guid), "", false)
    f = v == "1"
    S.fold[guid] = f
  end
  return f
end
function D.set_fold(tr, guid, f)
  if (S.fold[guid] or false) == f then return end
  S.fold[guid] = f
  r.GetSetMediaTrackInfo_String(tr, D.fold_key(guid), f and "1" or "", true)
  r.MarkProjectDirty(0)
end
function D.strip_click(tr, guid)
  if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then D.set_fold(tr, guid, not D.folded(tr, guid)) end
end
-- an offline device or container (the Inspector's Active: Off, or REAPER's own offline): it has no
-- parameters then, so nothing of its body can be drawn. Its strip, and a key to bring it back: all of
-- the track's when all are offline (a deactivated track), else this one
function D.offbox(tr, i, x, y, h, nested, ct)
  local guid = r.TrackFX_GetFXGUID(tr, i)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local name = F.name(tr, i)
  local folded = D.folded(tr, guid)
  local w = folded and (STRIP + 1) or (STRIP + 122)
  local all = true
  for k = 0, r.TrackFX_GetCount(tr) - 1 do if not r.TrackFX_GetOffline(tr, k) then all = false; break end end
  local function activate()
    H.later(function()
      r.Undo_BeginBlock2(0)
      if all then
        for k = 0, r.TrackFX_GetCount(tr) - 1 do r.TrackFX_SetOffline(tr, k, false) end
      else
        local a = F.at(tr, guid)
        if a then r.TrackFX_SetOffline(tr, a, false) end
      end
      r.Undo_EndBlock2(0, "Devices: devices online", -1)
      F.scan(tr, true)
    end)
  end
  local tip = all and "Offline: the track is deactivated. Click: bring all of its devices back" or "Offline. Click: bring it back"
  r.ImGui_PushID(ctx, guid)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.dev, 6)
  D.strip_bg(dl, x, y, h, guid == S.guid)
  if D.sicon("##pow", x, y + 4, U.power, false, tip, dl) then activate() end
  local ny0, ny1 = y + 46, y + h - 22
  r.ImGui_SetCursorScreenPos(ctx, x, ny0)
  if r.ImGui_InvisibleButton(ctx, "##strip", STRIP, math.max(1, ny1 - ny0)) then S.guid = guid end
  D.drag_src(guid, name)
  D.strip_click(tr, guid)
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##devmenu") end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, name .. " (offline)") end
  D.devmenu(tr, i, guid, name, ct or false, nested)
  U.vcenter(dl, x + STRIP / 2 - 4.5, ny0, ny1, name, C.dim, 1.5, 1.6)
  if not folded then
    local mx, my = x + STRIP + 61, y + h / 2
    local tw = r.ImGui_CalcTextSize(ctx, "Offline")
    r.ImGui_DrawList_AddText(dl, mx - tw / 2, my - 26, C.dim, "Offline")
    if U.bwbutton(dl, "##act", "Activate", mx - 45, my - 4, 90, 24, false, tip) then activate() end
  end
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.dev_edge, 6, 0, 1.5)
  r.ImGui_PopID(ctx)
  return w
end

function D.device(tr, i, x, y, h, nested)
  if r.TrackFX_GetOffline(tr, i) then return D.offbox(tr, i, x, y, h, nested) end
  local guid = r.TrackFX_GetFXGUID(tr, i)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local on = r.TrackFX_GetEnabled(tr, i)
  local sel = guid == S.guid
  local lfo = F.is_lfo(tr, i)
  local eq = F.is_eq(tr, i)
  local smp = not eq and F.is_rs5k(tr, i)
  local smpv = smp and not S.smplist[guid]      -- (the Bit Sampler view, or RS5k's list)
  local steps = not eq and not smp and F.is_steps(tr, i)
  local kd = not eq and not smp and not steps and M.devkind(tr, i)
  if kd and r.TrackFX_GetNumParams(tr, i) < 6 then kd = false end   -- (its JSFX did not load: the plain list)
  local name = F.name(tr, i)
  local pl0 = RC.plugin(tr, i)
  if S.vr[guid] == nil then S.vr[guid] = false end
  if S.vm[guid] == nil then S.vm[guid] = S.owned[guid] ~= nil end
  local showr, showm = S.vr[guid], S.vm[guid]
  local nmods = #(S.owned[guid] or {})
  local folded = D.folded(tr, guid)
  local w = folded and (STRIP + 1) or (STRIP + D.modpanes_w(tr, guid) + (showr and RPW or 0) + (eq and EQW or smpv and SMPW or steps and M.steps_w(tr, i, guid)
    or kd == "echo" and M.ECHOW or kd == "arp" and M.ARPW or kd == "multi" and M.MULTIW or kd == "strum" and M.STRUMW or kd == "latch" and M.LATCHW or kd == "length" and M.LENW
    or kd == "comp" and M.COMPW or kd == "lim" and M.LIMW or LW) + 2)
  r.ImGui_PushID(ctx, guid)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, C.dev, 6)
  D.strip_bg(dl, x, y, h, sel)
  -- the strip (Bitwig's device header): power and presets at the top, the name upwards, then
  -- the plug-in window, the remote controls and the modulators at the bottom
  if D.sicon("##pow", x, y + 4, U.power, on, on and "Bypass" or "Switch on", dl) then r.TrackFX_SetEnabled(tr, i, not on) end
  if D.sicon("##fold", x, y + 24, U.folder, false, "Presets", dl) then r.ImGui_OpenPopup(ctx, "##preset") end
  D.preset_menu(tr, i)
  local open = r.TrackFX_GetOpen(tr, i)
  local by = y + h - 22
  if D.sicon("##mod", x, by, U.i_mod, showm, "Modulators" .. (nmods > 0 and (" (" .. nmods .. ")") or ""), dl) then
    S.vm[guid] = not showm
  end
  if D.sicon("##vr", x, by - 20, U.i_remote, showr, "Remote controls" ..
    (pl0 and #pl0.pages > 0 and (" (" .. #pl0.pages .. " pages)") or ""), dl) then S.vr[guid] = not showr end
  if D.sicon("##open", x, by - 40, U.window, open, open and "Close the plug-in window" or "Open the plug-in window", dl) then
    r.TrackFX_Show(tr, i, open and 2 or 3)
  end
  local ny0, ny1 = y + 46, by - 44 - (lfo and 14 or 0)
  r.ImGui_SetCursorScreenPos(ctx, x, ny0)
  if r.ImGui_InvisibleButton(ctx, "##strip", STRIP, math.max(1, ny1 - ny0)) then S.guid = guid end
  D.drag_src(guid, name)
  D.strip_click(tr, guid)
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##devmenu") end
  D.devmenu(tr, i, guid, name, false, nested)
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, name .. "\nDouble-click: " .. (folded and "unfold" or "fold") .. ", right-click: menu")
  end
  U.vcenter(dl, x + STRIP / 2 - 4.5, ny0, ny1, name, on and C.text or C.dim, 1.5, 1.6)
  if lfo then r.ImGui_DrawList_AddCircleFilled(dl, x + STRIP / 2, ny1 + 8, 3.5, C.mod, 12) end
  if folded then
    D.param_menu(tr, i, guid)
    r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.dev_edge, 6, 0, 1.5)
    r.ImGui_PopID(ctx)
    return w
  end
  local bx = x + STRIP
  local pl, page = pl0, nil
  -- every pane is its own dark box with a grey edge (Bitwig): remote controls, the modulator
  -- tiles, then the joker and the list under the search field
  if showr then
    D.pane(dl, bx + 1, y + 3, bx + RPW - 2, y + h - 3)
    r.ImGui_PushFont(ctx, font, 12)
    pl, page = D.remote(tr, i, guid, bx + 8, y + 9, RPW - 16, dl)
    r.ImGui_PopFont(ctx)
    bx = bx + RPW
  end
  bx = bx + D.modpanes(tr, guid, bx, y, h, dl)
  if eq then
    D.eq_body(tr, i, guid, bx, y, EQW, h, dl)
  elseif smpv then
    D.smp_body(tr, i, guid, bx, y, SMPW, h, dl)
  elseif steps then
    D.steps_body(tr, i, guid, bx, y, M.steps_w(tr, i, guid), h, dl)
  elseif kd == "echo" then
    D.echo_body(tr, i, guid, bx, y, M.ECHOW, h, dl)
  elseif kd == "arp" then
    D.arp_body(tr, i, guid, bx, y, M.ARPW, h, dl)
  elseif kd == "multi" then
    D.multi_body(tr, i, guid, bx, y, M.MULTIW, h, dl)
  elseif kd == "strum" then
    D.strum_body(tr, i, guid, bx, y, M.STRUMW, h, dl)
  elseif kd == "latch" then
    D.latch_body(tr, i, guid, bx, y, M.LATCHW, h, dl)
  elseif kd == "length" then
    D.length_body(tr, i, guid, bx, y, M.LENW, h, dl)
  elseif kd == "comp" then
    D.comp_body(tr, i, guid, bx, y, M.COMPW, h, dl)
  elseif kd == "lim" then
    D.lim_body(tr, i, guid, bx, y, M.LIMW, h, dl)
  else
    local jy, ly = y + 27, y + 27 + ROW + 5
    D.search(guid, bx + 2, y + 4, LW - (smp and 26 or 4), dl)
    if smp then                                 -- (RS5k's list: a key back to the Sampler view)
      r.ImGui_SetCursorScreenPos(ctx, bx + LW - 22, y + 4)
      if r.ImGui_InvisibleButton(ctx, "##smpback", 20, 18) then S.smplist[guid] = nil end
      local bh = r.ImGui_IsItemHovered(ctx)
      if bh then r.ImGui_SetTooltip(ctx, "Back to the Sampler view") end
      local cx, cy, col = bx + LW - 12, y + 13, bh and C.text or C.icon
      for k = -4, 4, 2 do
        local a = (k == 0 and 5) or (math.abs(k) == 2 and 3) or 1.5
        r.ImGui_DrawList_AddLine(dl, cx + k, cy - a, cx + k, cy + a, col, 1.4)
      end
    end
    D.pane(dl, bx + 1, jy, bx + LW - 1, jy + ROW + 2)
    D.joker(tr, i, guid, bx + 2, jy + 1, LW - 4, dl)
    D.pane(dl, bx + 1, ly, bx + LW - 1, y + h - 3)
    D.list(tr, i, guid, bx + 2, ly + 1, LW - 4, y + h - 4 - (ly + 1))
  end
  D.param_menu(tr, i, guid)
  D.card_menus(tr, i, guid, pl, page)
  r.ImGui_DrawList_AddRect(dl, x, y, x + w, y + h, C.dev_edge, 6, 0, 1.5)
  r.ImGui_PopID(ctx)
  return w
end

---------------------------------------------------------------- containers: FX Layer
-- REAPER 7's containers. An FX inside one has an address: 0x2000000 + (index + 1) on the
-- track, then per level the child's (index + 1) times a scale that starts at (the track's FX
-- count + 1) and grows by (that container's item count + 1) per level (as in REAPER's API notes;
-- BryanChi's FX Devices does the same). A plug-in goes into a container by adding it at the end
-- of the track and moving it there (TrackFX_CopyToTrack).
function F.ccount(tr, a)
  local ok, v = r.TrackFX_GetNamedConfigParm(tr, a, "container_count")
  return ok and tonumber(v) or nil
end
function F.citem(tr, a, k)
  local ok, v = r.TrackFX_GetNamedConfigParm(tr, a, "container_item." .. k)
  return ok and tonumber(v) or nil
end
-- the address of a 1-based path: top-level FX (index + 1), then child (index + 1), ...; a child
-- index one past the last one is the place to append
function F.cpath(tr, ...)
  local path = { ... }
  local sc, rv = r.TrackFX_GetCount(tr) + 1, 0x2000000 + path[1]
  for k = 2, #path do
    local cc = F.ccount(tr, rv)
    if not cc then return nil end
    rv = rv + sc * path[k]
    sc = sc * (1 + cc)
  end
  return rv
end
-- a container at any depth (containers in containers): its address from its GUID, the 1-based
-- path to it from the track (parent_container upwards), and the address of a path inside it
function F.at(tr, g)
  if not g then return nil end
  local i = F.index(tr, g)
  if i then return i end
  return (F.find(tr, g))
end
function F.path(tr, a)
  if a < 0x2000000 then return { a + 1 } end
  local out, cur = {}, a
  for _ = 1, 16 do
    local ok, par = r.TrackFX_GetNamedConfigParm(tr, cur, "parent_container")
    par = ok and tonumber(par)
    if not par then break end
    local k
    for j = 0, (F.ccount(tr, par) or 0) - 1 do
      if F.citem(tr, par, j) == cur then k = j break end
    end
    if not k then return nil end
    table.insert(out, 1, k + 1)
    cur = par
  end
  if cur >= 0x2000000 then return nil end
  table.insert(out, 1, cur + 1)
  return out
end
-- (c may be the container's GUID: then its address is looked up now, which a nested container
-- needs after anything was added to the track: every address inside a container moves then)
function F.cin(tr, c, ...)
  if type(c) == "string" then c = F.at(tr, c) end
  if not c then return nil end
  if c < 0x2000000 then return F.cpath(tr, c + 1, ...) end     -- (on the track: as before)
  local p = F.path(tr, c)
  if not p then return nil end
  for _, v in ipairs({ ... }) do p[#p + 1] = v end
  return F.cpath(tr, table.unpack(p))
end
-- gmem slots. Every kind has its own gmem area, so numbers must be unique within a kind, across all
-- open projects (gmem is shared between project tabs). A new slot takes the lowest free number of its
-- kind (only read again after a project changed, so playing and recording cost nothing); a number already in use stays (working projects don't change), unless another one holds it
-- too: then the first one met (project, track, FX order) keeps it and the others get a free one.
-- The kinds kept in the track (P_EXT TKBIT_<kind>_<guid>) and their upper bounds (which keep each
-- one inside its gmem area); "spec" lives in an FX parameter (Bit EQ's, a Multiband split's).
local SLOTS = {
  sel = { key = "TKBIT_SEL_", max = 20000 },   -- gmem[slot], 70000 + slot * 2
  drum = { key = "TKBIT_DRUM_", max = 2000 },  -- 200000 + slot * 300
  xy = { key = "TKBIT_XY_", max = 2000 },      -- 900000 + slot * 2
  link = { key = "TKBIT_LINK_", max = 2000 },  -- 950000 + slot (TKBitSelect), 960000 + slot * 2 (TKBitSpec)
  note = { key = "TKBIT_NOTE_", max = 150 },   -- 810000 + slot * 512
  spec = { max = 2000 },                       -- slot * 200 (TKBitSpec)
  steps = { max = 120 },                       -- 420000 + slot * 4400 (TKBitSpec), in the JSFX's slider 1
}
S.slots, S.slotn = {}, 0
-- what the open projects are now: their change counters (REAPER moves one on every change that
-- can be undone; playing and recording don't), worked out at most once a frame
function M.slot_sig()
  local now = r.time_precise()
  local sg = S.slotsig
  if sg and now - sg.t < 0.1 then return sg.v end
  local t, pi = {}, 0
  while true do
    local proj = r.EnumProjects(pi)
    if not proj or type(proj) == "number" or pi > 128 then break end
    t[#t + 1] = tostring(r.GetProjectStateChangeCount(proj))
    pi = pi + 1
  end
  S.slotsig = { t = now, v = table.concat(t, ",") }
  return S.slotsig.v
end
-- who holds which number, per kind (in the order met), from every open project; read again only
-- after a project changed (a scan has an id: a slot checked against an older scan is checked again)
function M.slot_scan()
  local sig = M.slot_sig()
  local sc = S.slotscan
  if sc and sc.sig == sig then return sc end
  S.slotn = S.slotn + 1
  sc = { sig = sig, id = S.slotn, owners = {} }
  for kind in pairs(SLOTS) do sc.owners[kind] = {} end
  local function hold(kind, v, g)
    if not v or v < 1 then return end
    local l = sc.owners[kind][v]
    if not l then l = {}; sc.owners[kind][v] = l end
    l[#l + 1] = g
  end
  local pi = 0
  while true do
    local proj = r.EnumProjects(pi)
    if not proj or type(proj) == "number" or pi > 128 then break end   -- (a project is a pointer)
    local tracks = { r.GetMasterTrack(proj) }
    for ti = 0, r.CountTracks(proj) - 1 do tracks[#tracks + 1] = r.GetTrack(proj, ti) end
    for _, tr in ipairs(tracks) do
      local function visit(a, depth)
        local g = r.TrackFX_GetFXGUID(tr, a)
        if not g or depth > 16 then return end
        local n = F.ccount(tr, a)
        if n then                                -- a container: its slots are kept in the track
          local key = g:gsub("[{}]", "")
          for kind, K in pairs(SLOTS) do
            if K.key then
              local _, sv = r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. K.key .. key, "", false)
              hold(kind, tonumber(sv), g)
            end
          end
          for j = 0, n - 1 do
            local b = F.citem(tr, a, j)
            if b then visit(b, depth + 1) end
          end
        elseif F.is_steps(tr, a) then
          hold("steps", math.floor(r.TrackFX_GetParam(tr, a, 0) + 0.5), g)
        elseif F.is_eq(tr, a) then
          hold("spec", math.floor(r.TrackFX_GetParam(tr, a, 3) + 0.5), g)
        elseif F.mod_kind(tr, a) == "splitin" then
          local p = F.param_index_c(tr, a, "Spec Slot")
          if p then hold("spec", math.floor(r.TrackFX_GetParam(tr, a, p) + 0.5), g) end
        end
      end
      for i = 0, r.TrackFX_GetCount(tr) - 1 do visit(i, 0) end
    end
    pi = pi + 1
  end
  S.slotscan = sc
  return sc
end
-- the slot of g of a kind, now v (nil: none yet): v itself when it is g's alone (or g came first),
-- else the lowest free number, written with write(n) and noted in the scan
function M.slot_pick(kind, g, v)
  local K, sc = SLOTS[kind], M.slot_scan()
  local own = sc.owners[kind]
  local c = S.slots[kind] or {}
  S.slots[kind] = c
  local e = c[g]
  if e and e.id == sc.id and e.v == v then return v, false end
  local l = v and own[v]
  if v and v >= 1 and v <= K.max and (not l or l[1] == g) then
    c[g] = { v = v, id = sc.id }
    return v, false
  end
  local n = 1
  while own[n] and n <= K.max do n = n + 1 end
  if n > K.max then n = math.random(1, K.max) end   -- (all taken: share one rather than fail)
  if l then                                       -- (g no longer holds the old number)
    for k = #l, 1, -1 do if l[k] == g then table.remove(l, k) end end
    if #l == 0 then own[v] = nil end
  end
  own[n] = own[n] or {}
  table.insert(own[n], 1, g)
  c[g] = { v = n, id = sc.id }
  return n, true
end
-- a slot kept in the track (P_EXT TKBIT_<kind>_<guid>)
function M.slot(tr, g, kind)
  local key = "P_EXT:" .. SLOTS[kind].key .. (g:gsub("[{}]", ""))
  local e = (S.slots[kind] or {})[g]
  if e and S.slotscan and e.id == S.slotscan.id and S.slotscan.sig == M.slot_sig() then return e.v end
  local _, sv = r.GetSetMediaTrackInfo_String(tr, key, "", false)
  local v, new = M.slot_pick(kind, g, tonumber(sv))
  if new then r.GetSetMediaTrackInfo_String(tr, key, tostring(v), true) end
  return v
end

function M.ct_key(guid) return "P_EXT:TKBIT_CT_" .. (guid:gsub("[{}]", "")) end
S.ctc = {}
-- the fixed-layer splits: title, layer names, split-input part and mixer mode per layer, crossovers
local SPLITS = {
  midside = { title = "Mid-Side Split", names = { "Mid", "Side" }, part = { 1, 2 }, mix = { 1, 2 } },
  leftright = { title = "Stereo Split", names = { "Left", "Right" }, part = { 3, 4 }, mix = { 3, 4 } },
  mb2 = { title = "Multiband FX-2", names = { "Low", "High" }, part = { 5, 6 }, mix = { 0, 0 }, f1 = 1000 },
  mb3 = { title = "Multiband FX-3", names = { "Low", "Mid", "High" }, part = { 7, 8, 9 }, mix = { 0, 0, 0 },
    f1 = 200, f2 = 2000 },
}
-- which of our containers this FX is: "fxlayer", "chain", or false
function M.ct_kind(tr, guid)
  local c = S.ctc[guid]
  if c == nil then
    local _, v = r.GetSetMediaTrackInfo_String(tr, M.ct_key(guid), "", false)
    c = (v == "fxlayer" or v == "chain" or v == "selector" or v == "instlayer" or v == "instselector" or v == "ilfx"
      or v == "notelayer" or v == "noteselector"
      or v == "drum" or v == "xyfx" or v == "xyinst" or SPLITS[v])
      and v or false
    if not c and v == "" then
      -- no mark (a loaded kit, a Drum Machine pasted from another track): its chains tell
      local i = F.at(tr, guid)
      local la = i and F.ccount(tr, i) and F.citem(tr, i, 0)
      local f = la and F.ccount(tr, la) and F.citem(tr, la, 0)
      if f and F.mod_kind(tr, f) == "padin" then
        c = "drum"
        r.GetSetMediaTrackInfo_String(tr, M.ct_key(guid), "drum", true)
      end
    end
    S.ctc[guid] = c
  end
  return c
end
function M.is_fxlayer(tr, guid) return M.ct_kind(tr, guid) == "fxlayer" end

local LAYER_COL = { 0x1C4257FF }   -- (Bitwig gives every new layer the same blue)

-- a layer at the end of FX Layer c (top-level index): a container holding the layer mixer,
-- moved into c and set parallel with the layer before it
-- how many items at the end of container c are no layer: an Instrument Layer's FX chain, a
-- Note FX container's Note Merge
function M.tail(tr, c)
  local n = F.ccount(tr, c) or 0
  local t = 0
  for k = n - 1, math.max(0, n - 2), -1 do
    local a = F.citem(tr, c, k)
    if not a then break end
    if M.ct_kind(tr, r.TrackFX_GetFXGUID(tr, a)) == "ilfx" or F.mod_kind(tr, a) == "notemerge" then t = t + 1 else break end
  end
  return t
end
-- an Instrument Layer's FX chain: the container at the end marked "ilfx" (address, item index)
function M.ilfx(tr, c)
  local n = F.ccount(tr, c) or 0
  local a = n > 0 and F.citem(tr, c, n - 1)
  if a and M.ct_kind(tr, r.TrackFX_GetFXGUID(tr, a)) == "ilfx" then return a, n - 1 end
end
function M.ilfx_add(tr, cg)
  local c = F.at(tr, cg)
  if not c or M.ilfx(tr, c) then return end
  r.Undo_BeginBlock2(0)
  local t = r.TrackFX_AddByName(tr, "Container", false, -1)
  if t >= 0 then
    local g = r.TrackFX_GetFXGUID(tr, t)
    r.TrackFX_SetNamedConfigParm(tr, t, "renamed_name", "FX")
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), "ilfx", true)
    S.ctc[g] = "ilfx"
    local n = F.ccount(tr, c) or 0
    r.TrackFX_CopyToTrack(tr, t, tr, F.cin(tr, cg, n + 1), true)
    local a = F.citem(tr, F.at(tr, cg) or c, n)
    if a then r.TrackFX_SetNamedConfigParm(tr, a, "parallel", "0") end   -- after the layers: their sum
  end
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: Instrument Layer FX", -1)
end
function M.add_layer(tr, c)
  local cg = r.TrackFX_GetFXGUID(tr, c)
  local n = F.ccount(tr, c) or 0
  n = n - M.tail(tr, c)                         -- (a new layer goes before the FX chain / Note Merge)
  local t = r.TrackFX_AddByName(tr, "Container", false, -1)
  if t < 0 then H.say("REAPER could not add a container (REAPER 7 needed)"); return end
  r.TrackFX_SetNamedConfigParm(tr, t, "renamed_name", "Layer " .. (n + 1))
  local j = M.add_fx(tr, "layermix")
  if j then r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, t, 1), true) end
  r.TrackFX_CopyToTrack(tr, t, tr, F.cin(tr, cg, n + 1), true)
  local la = F.citem(tr, F.at(tr, cg) or c, n)
  if la and n > 0 then r.TrackFX_SetNamedConfigParm(tr, la, "parallel", "1") end
  return la
end

-- FX Selector: an FX Layer whose layers play one at a time. The selector JSFX sits at the start
-- of layer 1; its Index is mapped to the container (a knob there, to automate and modulate);
-- the slot in gmem is the container's own, kept in the track (P_EXT TKBIT_SEL_<guid>)
function M.sel_key(g) return "P_EXT:TKBIT_SEL_" .. (g:gsub("[{}]", "")) end
function M.sel_slot(tr, g) return M.slot(tr, g, "sel") end
-- the selector JSFX of selector container c (layer 1's first item), or nil
function M.sel_fx(tr, c)
  local la = F.citem(tr, c, 0)
  local f = la and (F.ccount(tr, la) or 0) > 0 and F.citem(tr, la, 0)
  return (f and F.mod_kind(tr, f) == "selector") and f or nil
end
-- put a selector JSFX at the start of layer 1 (a new selector, or one whose layer 1 was deleted)
function M.sel_add(tr, cg, k)
  k = k or 1
  local c = F.at(tr, cg)
  local la = c and F.citem(tr, c, k - 1)
  if not la then return end
  local f = (F.ccount(tr, la) or 0) > 0 and F.citem(tr, la, 0)
  if f and F.mod_kind(tr, f) == "selector" then return end
  local j = M.add_fx(tr, "selector")
  if not j then return end
  r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, cg, k, 1), true)
  c = F.at(tr, cg)
  la = c and F.citem(tr, c, k - 1)
  local sf = la and F.citem(tr, la, 0)
  if sf then
    r.TrackFX_SetParam(tr, sf, 1, M.sel_slot(tr, cg))
    if k == 1 then M.map_param(tr, sf, 0) end -- Index: a knob of the container
  end
end
-- every layer mixer knows the slot and its own number; the selector knows how many layers
function M.sel_sync(tr, c, cg, ls)
  local slot = M.sel_slot(tr, cg)
  local inst = M.ct_kind(tr, cg) == "instselector" or M.ct_kind(tr, cg) == "noteselector"   -- (each layer decides)
  local function set(a, p, v) if r.TrackFX_GetParam(tr, a, p) ~= v then r.TrackFX_SetParam(tr, a, p, v) end end
  local missing
  for k, l in ipairs(ls) do
    if l.mix then                                -- FX: the mixers gate; Instrument: the notes do
      local ps, pl = F.param_index_c(tr, l.mix, "Sel Slot"), F.param_index_c(tr, l.mix, "Sel Layer")
      -- (an Instrument Selector's mixers gate only with Solo Active Layer on; a Note FX Selector's
      -- never: its first layer carries the audio)
      local s1f = ls[1] and ls[1].sin
      local solo = s1f and r.TrackFX_GetNumParams(tr, s1f) > 12 and r.TrackFX_GetParam(tr, s1f, 9) >= 0.5
      local gate = not inst or (solo and M.ct_kind(tr, cg) == "instselector")
      if ps then set(l.mix, ps, gate and slot or 0) end
      if pl then set(l.mix, pl, k - 1) end
    end
    local f = l.sin and F.mod_kind(tr, l.sin) == "selector" and l.sin
    if f and r.TrackFX_GetNumParams(tr, f) < 12 and not S.sel_old then
      -- an older selector (7 sliders, its layers waiting on layer 1): REAPER loads the new one
      -- (9 sliders, every layer deciding itself) only when the project is opened again
      S.sel_old = true
      H.say("this project still runs an older FX / Instrument Selector: save it and open it again")
    end
    if f then
      set(f, 1, slot)
      set(f, 2, #ls)
      set(f, 3, inst and (k == 1 and 1 or 2) or 0)
      set(f, 4, k - 1)
      if inst and k > 1 and ls[1].sin then        -- every layer decides itself: the same mode
        local m0 = ls[1].sin
        set(f, 5, r.TrackFX_GetParam(tr, m0, 5))
        set(f, 7, r.TrackFX_GetParam(tr, m0, 7))
        set(f, 8, r.TrackFX_GetParam(tr, m0, 8))
        if r.TrackFX_GetNumParams(tr, f) > 12 then set(f, 9, r.TrackFX_GetParam(tr, m0, 9)) end
      end
    elseif k == 1 or inst then
      missing = missing or k
    end
  end
  if missing and not S.selfix then
    S.selfix = true
    H.later(function() S.selfix = nil; M.sel_add(tr, cg, missing) end)
  end
  return M.sel_fx(tr, c)
end
-- which layer plays (0-based), from the selector's Index
function M.sel_active(tr, sf, n)
  if not sf or n < 1 then return nil end
  if r.TrackFX_GetParam(tr, sf, 5) >= 0.5 then                 -- the other modes: the last choice
    return math.min(n - 1, math.floor(r.TrackFX_GetParam(tr, sf, 6) + 0.5))
  end
  local v, _, mx = r.TrackFX_GetParam(tr, sf, 0)
  if mx and mx > 1.5 then
    -- REAPER still runs the selector from before Index became 0..1 (1..16): it loads the new
    -- JSFX only when the project is opened again. Show the truth meanwhile, and say so once.
    if not S.sel_old then
      S.sel_old = true
      H.say("this project still runs the old FX / Instrument Selector: save it and open it again")
    end
    return (math.floor(v + 0.5) - 1) % n
  end
  return math.min(n - 1, math.max(0, math.floor(v * n)))
end
-- the link (Bitwig's chain icon): on, the layer shown follows the one that plays and a click on a
-- layer chooses it; off, a click only shows that layer. Kept per project (P_EXT, "0" = off).
function M.sel_link_key(g) return "P_EXT:TKBIT_SLINK_" .. (g:gsub("[{}]", "")) end
S.slink = {}
S.ilshow = {}                                   -- per Instrument Layer: its FX chain shown
function M.sel_linked(tr, g)
  local v = S.slink[g]
  if v == nil then
    local _, sv = r.GetSetMediaTrackInfo_String(tr, M.sel_link_key(g), "", false)
    v = sv ~= "0"
    S.slink[g] = v
  end
  return v
end
-- choose layer k (0-based): the Index knob (its base when modulated)
function M.sel_choose(tr, c, sf, k)
  if not sf then return end
  local n = math.max(1, math.floor(r.TrackFX_GetParam(tr, sf, 2) + 0.5))
  local v = H.clamp((k + 0.5) / n, 0, 1)       -- the middle of that layer's share
  local g = r.TrackFX_GetFXGUID(tr, sf)
  if (S.mods[g] or {})[0] then
    local mi, mp = F.mt(tr, sf, 0)
    F.base_set(tr, mi, mp, v)
  else
    r.TrackFX_SetParamNormalized(tr, sf, 0, v)
  end
end
function M.add_selector(tr, pos, kind)
  kind = kind or "selector"
  local title = (kind == "instselector" and "Instrument Selector") or (kind == "noteselector" and "Note FX Selector")
    or "FX Selector"
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", title)
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), kind, true)
    S.ctc[g] = kind
    M.add_layer(tr, c)
    M.add_layer(tr, F.index(tr, g))
    M.sel_add(tr, g)
    c = F.index(tr, g)
    if c then M.sel_sync(tr, c, g, M.layers(tr, c)) end
    S.lsel[g], S.lopen[g] = 0, 0
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add " .. title, -1)
  F.scan(tr, true)
end

-- a new FX Layer at top-level position pos (before the FX there), with two layers
function M.add_fxlayer(tr, pos, kind)
  kind = kind or "fxlayer"
  local title = (kind == "instlayer" and "Instrument Layer") or (kind == "notelayer" and "Note FX Layer") or "FX Layer"
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", title)
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), kind, true)
    S.ctc[g] = kind
    M.add_layer(tr, c)
    M.add_layer(tr, c)
    S.lsel[g], S.lopen[g] = 0, 0
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add " .. title, -1)
  F.scan(tr, true)
end

-- the layers of FX Layer c: { addr, name, mixer address (or nil), item count }
function M.layers(tr, c)
  local out = {}
  local nl = F.ccount(tr, c) or 0
  nl = nl - M.tail(tr, c)                        -- (an Instrument Layer's FX chain, a Note Merge: no layer)
  for k = 0, nl - 1 do
    local la = F.citem(tr, c, k)
    if la then
      local n = F.ccount(tr, la) or 0
      local last = n > 0 and F.citem(tr, la, n - 1) or nil
      local mix = last and F.mod_kind(tr, last) == "layermix" and last or nil
      local first = n > 0 and F.citem(tr, la, 0) or nil
      local fk = first and F.mod_kind(tr, first)
      local sin = (fk == "splitin" or fk == "selector" or fk == "padin" or fk == "xyin" or fk == "notein") and first or nil
      local ok, nm = r.TrackFX_GetNamedConfigParm(tr, la, "renamed_name")
      if not ok or nm == "" or nm:match("^Layer %d+$") then
        local f1 = sin and (n > 1 and F.citem(tr, la, 1) or nil) or first
        nm = (f1 and f1 ~= mix) and F.name(tr, f1) or ("Layer " .. (k + 1))
      end
      out[#out + 1] = { addr = la, name = nm, mix = mix, sin = sin, n = n }
    end
  end
  return out
end

-- A layer's input: the channel pair it takes from the FX Layer (a multi-out instrument before it:
-- kick on 1/2, snare on 3/4 ... each through its own layer). Read from the layer container's two
-- input pins: the pair index (0 = 1/2), or nil when they are not one pair side by side
function M.layer_in(tr, la)
  local lo = r.TrackFX_GetPinMappings(tr, la, 0, 0)
  local ro = r.TrackFX_GetPinMappings(tr, la, 0, 1)
  if not lo or lo == 0 then return nil end
  local b = 0
  while b < 31 and (lo >> b) & 1 == 0 do b = b + 1 end
  if b % 2 ~= 0 or lo ~= (1 << b) or ro ~= (1 << (b + 1)) then return nil end
  return b // 2
end
-- set it: the track and the FX Layer get enough channels (the FX Layer's input pins take the
-- track's channels one to one), the layer's L / R pins take the pair. Only for an FX Layer right
-- on the track: inside another container its channels would have to come through that one too.
-- (SetPinMappings alone makes no undo point: rewriting the name marks the FX changed.)
function M.layer_in_set(tr, c, la, pair)
  if c >= 0x2000000 then H.say("Input: only for an FX Layer right on the track (not inside another container)"); return end
  local need = 2 * (pair + 1)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local tn = math.floor(r.GetMediaTrackInfo_Value(tr, "I_NCHAN"))
  if tn < need then r.SetMediaTrackInfo_Value(tr, "I_NCHAN", need) end
  local _, cn = r.TrackFX_GetNamedConfigParm(tr, c, "container_nch")
  local _, ci = r.TrackFX_GetNamedConfigParm(tr, c, "container_nch_in")
  cn, ci = tonumber(cn) or 2, tonumber(ci) or 2
  if cn < need then r.TrackFX_SetNamedConfigParm(tr, c, "container_nch", tostring(need)); cn = need end
  if ci < need then
    r.TrackFX_SetNamedConfigParm(tr, c, "container_nch_in", tostring(need))
    for k = ci, need - 1 do r.TrackFX_SetPinMappings(tr, c, 0, k, 1 << k, 0) end
  end
  r.TrackFX_SetPinMappings(tr, la, 0, 0, 1 << (2 * pair), 0)
  r.TrackFX_SetPinMappings(tr, la, 0, 1, 1 << (2 * pair + 1), 0)
  for _, a in ipairs({ la, c }) do
    local _, nm = r.TrackFX_GetNamedConfigParm(tr, a, "renamed_name")
    r.TrackFX_SetNamedConfigParm(tr, a, "renamed_name", nm or "")
  end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, "Devices: layer input " .. (2 * pair + 1) .. "/" .. (2 * pair + 2), -1)
end

-- an FX Layer made before Wet Gain and the meter existed: REAPER keeps running the old mixer
-- code until the project is reopened, so each old mixer is swapped for a new one (same settings)
S.mixchk = {}
function M.mix_old(tr, mix)
  local g = r.TrackFX_GetFXGUID(tr, mix)
  local v = S.mixchk[g]
  if v == nil then v = F.param_index(tr, mix, "Wet Gain") == nil; S.mixchk[g] = v end
  return v
end
function M.mix_upgrade(tr, cg)
  local c = F.at(tr, cg)
  if not c then return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for k = 1, F.ccount(tr, c) or 0 do
    local la = F.citem(tr, c, k - 1)
    local n = la and F.ccount(tr, la) or 0
    local old = n > 0 and F.citem(tr, la, n - 1) or nil
    if old and F.mod_kind(tr, old) == "layermix" and M.mix_old(tr, old) then
      local og = r.TrackFX_GetFXGUID(tr, old)
      local vals = {}
      for p = 0, 3 do vals[p] = r.TrackFX_GetParamNormalized(tr, old, p) end
      local j = M.add_fx(tr, "layermix")
      if not j then break end
      if F.param_index(tr, j, "Wet Gain") == nil then        -- (REAPER still has the old code)
        r.TrackFX_Delete(tr, j)
        H.say("reopen the project to update the FX Layer mixers")
        break
      end
      r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, cg, k, n + 1), true)
      c = F.at(tr, cg) or c
      la = F.citem(tr, c, k - 1)
      local o2 = la and F.citem(tr, la, n - 1)
      if o2 and r.TrackFX_GetFXGUID(tr, o2) == og then r.TrackFX_Delete(tr, o2) end
      la = F.citem(tr, c, k - 1)
      local nw = la and F.citem(tr, la, (F.ccount(tr, la) or 1) - 1)
      if nw then
        for p = 0, 3 do r.TrackFX_SetParamNormalized(tr, nw, p, vals[p]) end
      end
    end
  end
  M.layer_gates(tr, c)
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: update FX Layer mixers", -1)
end

-- solo: when any layer is solo, only the solo ones sound (each mixer's Gate)
function M.layer_gates(tr, c)
  local ls = M.layers(tr, c)
  local any = false
  for _, l in ipairs(ls) do
    local sp = l.mix and F.param_index_c(tr, l.mix, "Solo")
    if sp and r.TrackFX_GetParam(tr, l.mix, sp) >= 0.5 then any = true end
  end
  for _, l in ipairs(ls) do
    local sp, gp = l.mix and F.param_index_c(tr, l.mix, "Solo"), l.mix and F.param_index_c(tr, l.mix, "Gate")
    if gp then
      local open = not any or (sp and r.TrackFX_GetParam(tr, l.mix, sp) >= 0.5)
      r.TrackFX_SetParamNormalized(tr, l.mix, gp, open and 1 or 0)
    end
  end
end

-- 1 when layer container la starts with a split input (the shown positions skip it)
function M.layer_off(tr, la)
  local f = la and (F.ccount(tr, la) or 0) > 0 and F.citem(tr, la, 0)
  local fk = f and F.mod_kind(tr, f)
  return (fk == "splitin" or fk == "selector" or fk == "padin" or fk == "xyin" or fk == "notein") and 1 or 0
end

-- a Mid-Side ("midside") or Left-Right ("leftright") Split at top-level position pos: an FX
-- Layer with two fixed layers, each starting with its split input and ending in a decoding mixer
function M.add_split(tr, pos, kind)
  local sp = SPLITS[kind]
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", sp.title)
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), kind, true)
    S.ctc[g] = kind
    for k = 1, #sp.names do
      M.add_layer(tr, c)
      c = F.index(tr, g)
      local la = F.citem(tr, c, k - 1)
      if la then
        r.TrackFX_SetNamedConfigParm(tr, la, "renamed_name", sp.names[k])
        local n = F.ccount(tr, la) or 0
        local mix = n > 0 and F.citem(tr, la, n - 1)
        if mix then r.TrackFX_SetParam(tr, mix, 7, sp.mix[k]) end
        local j = M.add_fx(tr, "splitin")
        if j then
          r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, c, k, 1), true)
          la = F.citem(tr, c, k - 1)
          local si = la and F.citem(tr, la, 0)
          if si then
            r.TrackFX_SetParam(tr, si, 0, sp.part[k])
            if sp.f1 then r.TrackFX_SetParam(tr, si, 1, sp.f1) end
            if sp.f2 then r.TrackFX_SetParam(tr, si, 2, sp.f2) end
          end
        end
      end
    end
    S.lsel[g], S.lopen[g] = 0, 0
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add " .. sp.title, -1)
  F.scan(tr, true)
end

-- Drum Machine (Bitwig's): a container whose chains run side by side, one per note that has
-- something on it (made when you add to a pad). A chain: TK Bit Pad (its note only, the audio
-- in silenced, the choke group), the devices, the layer mixer (volume, pan, mute, solo, choke).
-- Its slot in gmem (1..2000, above the selectors' part) is kept in the track (P_EXT TKBIT_DRUM_).
S.dsel, S.dview = {}, {}
function M.drum_slot(tr, g) return M.slot(tr, g, "drum") end
function M.add_drum(tr, pos)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", "Drum Machine")
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), "drum", true)
    S.ctc[g] = "drum"
    M.drum_slot(tr, g)
    S.dsel[g], S.dview[g] = 36, 9
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add Drum Machine", -1)
  F.scan(tr, true)
end
-- the pads that have a chain: note -> { k = chain index (0-based), l = the layer }
function M.pads(tr, ls)
  local out = {}
  for k, l in ipairs(ls) do
    if l.sin and F.mod_kind(tr, l.sin) == "padin" then
      local n = math.floor(r.TrackFX_GetParam(tr, l.sin, 0) + 0.5)
      if not out[n] then out[n] = { k = k - 1, l = l, col = M.pad_col(tr, l.sin) } end
    end
  end
  return out
end
-- pad colours (Bitwig's palette, roughly): 1-16; 0 = none
M.PAD_COLS = { 0xD9534AFF, 0xE8822FFF, 0xF2C94CFF, 0xB5CC4AFF, 0x58B030FF, 0x3FA88AFF, 0x3FC8D8FF, 0x5A9CE8FF,
  0x7A6CE8FF, 0xB070E8FF, 0xE070C0FF, 0xC8A27AFF, 0x9A6A4AFF, 0xA0A0A0FF, 0x6A8A9AFF, 0xE8E8E8FF }
-- the colour of the pad whose TK Bit Pad is at sin (nil: none, or a pad from before the colours);
-- false when the pad cannot keep one yet (its JSFX is older: a project reopen loads the new one)
function M.pad_col(tr, sin)
  local _, pn = r.TrackFX_GetParamName(tr, sin, 6)
  if not (pn and pn:find("Colour", 1, true)) then return false end
  local v = math.floor(r.TrackFX_GetParam(tr, sin, 6) + 0.5)
  return M.PAD_COLS[v] or nil
end
-- Bitwig's choke: a pad's mixer keeps the notes that cut it ("choked by"); "cuts" is the same
-- data read from the other pads. The first mask parameter's index, or nil (a mixer from before)
function M.choke_p0(tr, mix)
  return mix and F.param_index_c(tr, mix, "Choke by 1")
end
function M.choke_has(tr, mix, note)
  local p0 = M.choke_p0(tr, mix)
  if not p0 then return false end
  local w = math.floor(r.TrackFX_GetParam(tr, mix, p0 + note // 16) + 0.5)
  return (w >> (note % 16)) & 1 == 1
end
function M.choke_put(tr, mix, note, on)
  local p0 = M.choke_p0(tr, mix)
  if not p0 then return end
  local w = math.floor(r.TrackFX_GetParam(tr, mix, p0 + note // 16) + 0.5)
  local bit = 1 << (note % 16)
  local nw = on and (w | bit) or (w & ~bit)
  if nw ~= w then r.TrackFX_SetParam(tr, mix, p0 + note // 16, nw) end
end
-- set a choke (pad `by` cuts pad `note`), one undo step; both: the other way round too
function M.choke_set(tr, pads, by, note, on, both)
  r.Undo_BeginBlock2(0)
  if pads[note] then M.choke_put(tr, pads[note].l.mix, by, on) end
  if both and pads[by] then M.choke_put(tr, pads[by].l.mix, note, on) end
  r.Undo_EndBlock2(0, "Devices: pad choke", -1)
end
-- the pads that note cuts and those that cut it (notes, sorted)
function M.choke_lists(tr, pads, note)
  local cuts, by = {}, {}
  local me = pads[note]
  for n, p in pairs(pads) do
    if n ~= note then
      if M.choke_has(tr, p.l.mix, note) then cuts[#cuts + 1] = n end
      if me and M.choke_has(tr, me.l.mix, n) then by[#by + 1] = n end
    end
  end
  table.sort(cuts); table.sort(by)
  return cuts, by
end
function M.pad_set_col(tr, sin, v)
  r.Undo_BeginBlock2(0)
  r.TrackFX_SetParam(tr, sin, 6, v)
  r.Undo_EndBlock2(0, "Devices: pad colour", -1)
end
-- a pad's chain for note (Drum Machine cg), with plug-in fxname on it when given; its index
function M.add_pad(tr, cg, note, fxname)
  local c = F.at(tr, cg)
  if not c then return end
  if not (M.install("padin") and M.install("layermix")) then return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local k = F.ccount(tr, c) or 0
  M.add_layer(tr, c)
  c = F.at(tr, cg)
  local j = c and M.add_fx(tr, "padin")
  if j then r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, cg, k + 1, 1), true) end
  c = F.at(tr, cg)
  local la = c and F.citem(tr, c, k)
  local n = la and F.ccount(tr, la) or 0
  local pf = n > 1 and F.citem(tr, la, 0)
  local slot = M.drum_slot(tr, cg)
  if pf and F.mod_kind(tr, pf) == "padin" then
    r.TrackFX_SetParam(tr, pf, 0, note)
    r.TrackFX_SetParam(tr, pf, 1, slot)
  end
  local mix = n > 0 and F.citem(tr, la, n - 1)
  if mix then
    local ps, pn = F.param_index(tr, mix, "Drum Slot"), F.param_index(tr, mix, "Drum Note")
    if ps then r.TrackFX_SetParam(tr, mix, ps, slot) end
    if pn then r.TrackFX_SetParam(tr, mix, pn, note) end
  end
  if fxname and la then M.add_into_layer(tr, cg, k, 0, fxname) end
  S.dsel[cg] = note
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: Drum Machine pad", -1)
  F.scan(tr, true)
  return k
end
-- the normalized value at which parameter p shows want (its text read as a number), found by
-- halving (for a parameter that grows with its value): RS5K's pitch, whose range is not known
function F.norm_for(tr, i, p, want)
  local lo, hi = 0, 1
  for _ = 1, 24 do
    local mid = (lo + hi) / 2
    r.TrackFX_SetParamNormalized(tr, i, p, mid)
    local _, txt = r.TrackFX_GetFormattedParamValue(tr, i, p, "")
    local v = tonumber((txt or ""):match("[-+]?%d+%.?%d*"))
    if not v then return end
    if math.abs(v - want) < 0.005 then return mid end
    if v < want then lo = mid else hi = mid end
  end
end
-- a sample on a pad: ReaSamplOmatic5000 playing it at its own pitch (RS5K's "Sample (ignores
-- MIDI note)": both pitches 0), the chain named after the file. A pad that has an RS5K already
-- gets the new sample in it; one with other devices gets an RS5K at the start of its chain.
local SAMPLE_EXT = { wav = true, aif = true, aiff = true, flac = true, mp3 = true, ogg = true, opus = true,
  wv = true, w64 = true, rf64 = true, caf = true, m4a = true }
function M.is_sample(path) return SAMPLE_EXT[(path:match("%.(%w+)$") or ""):lower()] or false end
function M.rs5k_in(tr, la)
  for j = 0, (F.ccount(tr, la) or 0) - 1 do
    -- (by its original name: REAPER renames an RS5k after its sample, "Kick (RS5K)")
    local a = F.citem(tr, la, j)
    if a and F.is_rs5k(tr, a) then return a end
  end
end
function M.pad_load(tr, cg, note, file)
  local c = F.at(tr, cg)
  if not c then return false end
  local p = M.pads(tr, M.layers(tr, c))[note]
  local k = p and p.k
  local fresh = false
  if not k then
    k = M.add_pad(tr, cg, note, "ReaSamplOmatic5000 (Cockos)")
    fresh = true
  elseif not M.rs5k_in(tr, p.l.addr) then
    M.add_into_layer(tr, cg, k, 0, "ReaSamplOmatic5000 (Cockos)")
    fresh = true
  end
  c = k and F.at(tr, cg)
  local la = c and F.citem(tr, c, k)
  local rs = la and M.rs5k_in(tr, la)
  if not rs then H.say("could not add ReaSamplOmatic5000"); return false end
  if fresh then M.smp_velsens(tr, rs) end
  r.TrackFX_SetNamedConfigParm(tr, rs, "FILE0", file)
  r.TrackFX_SetNamedConfigParm(tr, rs, "DONE", "")
  for q = 0, r.TrackFX_GetNumParams(tr, rs) - 1 do
    local _, pn = r.TrackFX_GetParamName(tr, rs, q, "")
    pn = (pn or ""):lower()
    if pn:find("pitch", 1, true) and (pn:find("start", 1, true) or pn:find("end", 1, true)) then
      F.norm_for(tr, rs, q, 0)
    end
  end
  local nm = file:match("([^/\\]+)%.[%w]+$") or file:match("([^/\\]+)$")
  if nm then r.TrackFX_SetNamedConfigParm(tr, la, "renamed_name", nm) end
  S.dsel[cg] = note
  M.ct_sync(tr, cg)
  return true
end
function M.pad_sample(tr, cg, note)
  local ok, file = r.GetUserFileNameForRead("", "Sample for pad " .. H.note(note), "wav")
  if not ok or not file or file == "" then return end
  r.Undo_BeginBlock2(0)
  M.pad_load(tr, cg, note, file)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: sample on pad", -1)
end
-- samples dropped on a pad: the first on that pad, the next ones on the pads after it (as
-- Bitwig). The same file dropped twice within a second is one drop (TK Media Browser and
-- Workbench send both their TK_DRAG and an OS drag).
function M.pad_files(tr, cg, note, paths)
  local now = r.time_precise()
  local list = {}
  for _, p in ipairs(paths) do if M.is_sample(p) then list[#list + 1] = p end end
  if #list == 0 then H.say("only audio files go on a pad"); return end
  local ld = S.last_drop
  if ld and ld.path == list[1] and now - ld.t < 1 then return end
  S.last_drop = { path = list[1], t = now }
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local n = 0
  for i, path in ipairs(list) do
    local nt = note + i - 1
    if nt > 127 then break end
    if M.pad_load(tr, cg, nt, path) then n = n + 1 end
  end
  S.dsel[cg] = note
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, n == 1 and "Devices: sample on pad" or "Devices: samples on pads", -1)
  F.scan(tr, true)
end

-- the pads' names as the track's note names, so the MIDI editor shows them (as Bitwig's drum
-- lanes); a pad still called by its note gives none. A name this panel wrote is cleared again
-- when its pad goes or moves, but only while it is still the name the panel wrote (the list is
-- kept in the track: P_EXT TKBIT_DNAMES_<guid>, "note=name" per line).
function M.note_names(tr, cg, pads)
  if not r.SetTrackMIDINoteNameEx then return end
  local key = "P_EXT:TKBIT_DNAMES_" .. (cg:gsub("[{}]", ""))
  local _, old = r.GetSetMediaTrackInfo_String(tr, key, "", false)
  local new, lines = {}, {}
  for note, p in pairs(pads) do
    if not p.l.name:match("^Layer %d+$") then new[note] = p.l.name end
  end
  for line in (old or ""):gmatch("[^\n]+") do
    local n, nm = line:match("^(%d+)=(.*)$")
    n = tonumber(n)
    if n and new[n] ~= nm then
      local cur = r.GetTrackMIDINoteNameEx and r.GetTrackMIDINoteNameEx(0, tr, n, 0)
      if cur == nm then r.SetTrackMIDINoteNameEx(0, tr, n, -1, "") end
    end
  end
  for n, nm in pairs(new) do
    r.SetTrackMIDINoteNameEx(0, tr, n, -1, nm)
    lines[#lines + 1] = n .. "=" .. nm
  end
  table.sort(lines)
  r.GetSetMediaTrackInfo_String(tr, key, table.concat(lines, "\n"), true)
end

-- kits: a whole Drum Machine (pads, samples, plug-ins, choke groups, volumes) as a REAPER FX
-- chain in FXChains/TK Bit Kits. Saving copies the machine onto a scratch track and takes its
-- FX chain from the track's state; loading adds that FX chain. Samples are kept by their path.
function M.kit_dir() return r.GetResourcePath() .. "/FXChains/TK Bit Kits" end
function M.kit_list()
  local out, dir = {}, M.kit_dir()
  r.EnumerateFiles(dir, -1)
  for i = 0, 999 do
    local f = r.EnumerateFiles(dir, i)
    if not f then break end
    if f:lower():match("%.rfxchain$") then out[#out + 1] = f end
  end
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  return out
end
-- the FX inside the first FXCHAIN block of a track's state, as an .RfxChain file holds them
function M.chunk_fxchain(chunk)
  local lines, inside, depth, out = {}, false, 0, nil
  for line in chunk:gmatch("[^\r\n]+") do lines[#lines + 1] = line end
  for _, line in ipairs(lines) do
    local t = line:match("^%s*(.-)%s*$")
    if not inside then
      if t == "<FXCHAIN" or t:match("^<FXCHAIN%s") then inside, depth, out = true, 1, {} end   -- (not FXCHAIN_REC)
    else
      if t:sub(1, 1) == "<" then depth = depth + 1 elseif t == ">" then depth = depth - 1 end
      if depth == 0 then break end
      out[#out + 1] = line
    end
  end
  if not out then return nil end
  for k, line in ipairs(out) do
    if line:match("^%s*BYPASS") then return table.concat(out, "\n", k) .. "\n" end
  end
end
-- Save as FX chain (a device's menu): device g with its modulation as REAPER's FX chain file. On a
-- scratch track go the device, its own modulators and every modulator / remap that feeds them (the
-- links followed), in the track's order; the links are then set to the new places. Links to other
-- tracks (Global) are left out
-- the Bit data a chain file does not hold (it lives in the track, by each FX's GUID): which device a
-- modulator belongs to, plug-ins as modulators, polarity, ...; and the links, their sources by place in
-- the file. Written beside the chain file (<name>.RfxChain.tkbit); the browser puts it back on loading.
-- A GUID becomes its place: @B:j@ (with braces) or @S:j@ (without), j = "2" or "2.0.1" (inside containers)
function M.meta_enc(s) return (s:gsub("%%", "%%25"):gsub("\t", "%%09"):gsub("\r", "%%0D"):gsub("\n", "%%0A")) end
function M.meta_dec(s) return (s:gsub("%%0A", "\n"):gsub("%%0D", "\r"):gsub("%%09", "\t"):gsub("%%25", "%%")) end
function M.meta_guids(tr, tops)                   -- tops: top-level indices in the file's order
  local map = {}
  local function walk(a, path)
    for c = 0, (F.ccount(tr, a) or 0) - 1 do
      local b = F.citem(tr, a, c)
      if b then
        local g, pth = r.TrackFX_GetFXGUID(tr, b), path .. "." .. c
        if g then map[g] = pth end
        if F.ccount(tr, b) then walk(b, pth) end
      end
    end
  end
  for j, i in ipairs(tops) do
    local g = r.TrackFX_GetFXGUID(tr, i)
    if g then map[g] = tostring(j - 1) end
    if F.ccount(tr, i) then walk(i, tostring(j - 1)) end
  end
  return map
end
-- ltr: a track whose FX 0, 1, ... are these in the file's order and hold the links (nil: tr itself)
function M.meta_collect(tr, tops, ltr)
  local map = M.meta_guids(tr, tops)
  local out = {}
  local _, chunk = r.GetTrackStateChunk(tr, "", false)
  local ext = (chunk or ""):match("\n%s*<EXT\r?\n(.-)\r?\n%s*>")
  local function sub(v)
    for g, pth in pairs(map) do
      v = v:gsub((g:gsub("%p", "%%%0")), "@B:" .. pth .. "@")
      v = v:gsub((g:gsub("[{}]", ""):gsub("%p", "%%%0")), "@S:" .. pth .. "@")
    end
    return v
  end
  for line in (ext or ""):gmatch("[^\r\n]+") do
    local k = line:match("^%s*(TKBIT_%S+)")
    if k then
      local sk = sub(k)
      if sk ~= k then                               -- (only what belongs to these FX)
        local _, v = r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. k, "", false)
        out[#out + 1] = "E\t" .. M.meta_enc(sk) .. "\t" .. M.meta_enc(sub(v))
      end
    end
  end
  local lt = ltr or tr
  for j, i in ipairs(tops) do
    local li = ltr and (j - 1) or i
    for p = 0, r.TrackFX_GetNumParams(lt, li) - 1 do
      if (F.cfg(lt, li, p, "plink.active") or 0) ~= 0 then
        local e = F.cfg(lt, li, p, "plink.effect") or -1
        local se
        if ltr then se = e else for jj, ii in ipairs(tops) do if ii == e then se = jj - 1 end end end
        if se and se >= 0 and se < #tops then out[#out + 1] = ("L\t%d\t%d\t%d"):format(j - 1, p, se) end
      end
    end
  end
  return table.concat(out, "\n") .. "\n"
end
function M.meta_write(path, text)
  local f = io.open(path .. ".tkbit", "wb")
  if f then f:write(text); f:close() end
end
-- after a chain file went in at top-level place pos (k FX): its Bit data back, the links set
function M.meta_apply(tr, path, pos, k)
  local f = io.open(path .. ".tkbit", "rb")
  if not f then return end
  local text = f:read("a") or ""
  f:close()
  local tops = {}
  for j = 0, k - 1 do tops[#tops + 1] = pos + j end
  local bypath = {}
  for g, pth in pairs(M.meta_guids(tr, tops)) do bypath[pth] = g end
  local miss
  local function put(v)
    return (v:gsub("@([BS]):([%d%.]+)@", function(kind, pth)
      local g = bypath[pth]
      if not g then miss = true; return "" end
      return kind == "B" and g or (g:gsub("[{}]", ""))
    end))
  end
  r.Undo_BeginBlock2(0)
  for line in text:gmatch("[^\n]+") do
    local a, b, c, d = line:match("^(%u)\t([^\t]*)\t([^\t]*)\t?([^\t]*)$")
    if a == "E" then
      miss = false
      local key, val = put(M.meta_dec(b)), put(M.meta_dec(c))
      if not miss then r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. key, val, true) end
    elseif a == "L" then
      local j, p, se = tonumber(b), tonumber(c), tonumber(d)
      if j and p and se and j < k and se < k then F.set(tr, pos + j, p, "plink.effect", pos + se) end
    end
  end
  for _, g in pairs(bypath) do S.lfoc[g] = nil end   -- (seen before its data was back)
  r.Undo_EndBlock2(0, "Devices: the chain's modulation", -1)
  F.scan(tr, true)
end
-- an FX chain from the browser (add: its path in FXChains) at target t, picked or dragged. With Bit data
-- beside it (.tkbit) the modulation comes back: at the top level in place; into a container the chain
-- goes in at the end of the track first (its data back there), then its devices move into the
-- container with M.move_fx, which carries their links through the container's parameters (as for
-- any device moved in). The modulators stay at the top level, with their devices. Into a container
-- always this way, with or without Bit data: added straight into a container only the chain's first
-- FX went in (the rest stayed at the top level). A pad: as it was
function M.chain_load(tr, t, add)
  local path = r.GetResourcePath() .. "/FXChains/" .. add
  local meta = r.file_exists(path .. ".tkbit")
  local top = t.kind == "top"
  if t.kind == "pad" or (top and not meta) then M.add_dropped(tr, t, { add }); return end
  r.Undo_BeginBlock2(0)
  local n0 = r.TrackFX_GetCount(tr)
  local at = top and math.min(t.pos, n0) or n0
  M.add_dropped(tr, top and t or { kind = "top", pos = n0 }, { add })
  local k = r.TrackFX_GetCount(tr) - n0
  if k > 0 then
    if meta then M.meta_apply(tr, path, at, k) end
    if not top then
      -- a modulator without a stored owner belongs to its first target; inside the container that
      -- would be the container (its links go through the container's parameters), so the device is
      -- written down now, while it is still at the top level
      F.scan(tr, true)
      for j = 0, k - 1 do
        local i = n0 + j
        local lg = F.is_lfo(tr, i) and r.TrackFX_GetFXGUID(tr, i)
        if lg then
          local _, ow = r.GetSetMediaTrackInfo_String(tr, M.key(lg), "", false)
          local rt = S.routes[lg] and S.routes[lg][1]
          if ow == "" and rt and rt.tgt ~= lg then r.GetSetMediaTrackInfo_String(tr, M.key(lg), rt.tgt, true) end
        end
      end
      local devs = {}
      for j = 0, k - 1 do
        if not F.is_lfo(tr, n0 + j) then devs[#devs + 1] = r.TrackFX_GetFXGUID(tr, n0 + j) end
      end
      for j, g in ipairs(devs) do
        M.move_fx(tr, g, { kind = t.kind, cg = t.cg, k = t.k, pos = t.pos + j - 1 })
      end
    end
  end
  r.Undo_EndBlock2(0, "Devices: add FX chain", -1)
end
-- the name and folder (in FXChains) for a new chain file; returns its path, folder, name (nil: cancelled)
function M.chain_ask(name0)
  local last = r.GetExtState("TK Bit Inspector", "chain_folder")
  local ok, vals = r.GetUserInputs("Save as FX chain", 2, "Name:,Folder in FXChains (optional):,extrawidth=200,separator=|",
    name0:gsub("|", " ") .. "|" .. last)
  if not ok then return end
  local name, folder = vals:match("^(.-)|(.*)$")
  name = (name or vals):gsub("^%s+", ""):gsub("%s+$", ""):gsub('[\\/:%*%?"<>|]', "_")
  if name == "" then return end
  folder = (folder or ""):gsub("\\", "/"):gsub('[:%*%?"<>|]', "_"):gsub("%.%.", "_"):gsub("/+", "/"):gsub("^[/%s]+", ""):gsub("[/%s]+$", "")
  local dir = r.GetResourcePath() .. "/FXChains" .. (folder ~= "" and ("/" .. folder) or "")
  local path = dir .. "/" .. name .. ".RfxChain"
  if r.file_exists(path) and r.ShowMessageBox("An FX chain called \"" .. name .. "\" exists" .. (folder ~= "" and (" in " .. folder) or "")
    .. ". Replace it?", "Save as FX chain", 4) ~= 6 then return end
  return path, folder, name, dir
end
-- write a chain file and tell the browser (it reads its lists again)
function M.chain_write(path, dir, folder, name, body, extra)
  r.RecursiveCreateDirectory(dir, 0)
  local f = io.open(path, "wb")
  if not f then H.say("could not write " .. path); return end
  f:write(body)
  f:close()
  r.SetExtState("TK Bit Inspector", "chain_folder", folder, true)
  r.SetExtState("TK Bit Devices", "chains_changed", tostring(r.time_precise()), false)
  H.say("saved FX chain " .. (folder ~= "" and (folder .. "/") or "") .. name .. (extra or ""))
  return true
end
-- Save all devices as FX chain: the track's whole chain (its modulation goes with it)
function M.track_save(tr)
  if r.TrackFX_GetCount(tr) == 0 then H.say("this track has no devices to save"); return end
  local _, tn = r.GetTrackName(tr)
  local path, folder, name, dir = M.chain_ask(tn)
  if not path then return end
  local _, chunk = r.GetTrackStateChunk(tr, "", false)
  local body = chunk and M.chunk_fxchain(chunk)
  if not body then H.say("could not read the track's FX chain"); return end
  local tops = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do tops[#tops + 1] = i end
  local meta = M.meta_collect(tr, tops)
  if M.chain_write(path, dir, folder, name, body) then M.meta_write(path, meta) end
end
function M.dev_save(tr, g)
  local i = F.index(tr, g)
  if not i then H.say("only a device on the track itself can be saved as an FX chain"); return end
  local name0 = F.name(tr, i)
  local path, folder, name, dir = M.chain_ask(name0)
  if not path then return end
  -- what goes: the device, its own modulators, and what feeds any of them (through the links)
  local n = r.TrackFX_GetCount(tr)
  local set = { [i] = true }
  for _, lg in ipairs(S.owned[g] or {}) do
    local li = F.index(tr, lg)
    if li then set[li] = true end
  end
  local grew = true
  while grew do
    grew = false
    for k = 0, n - 1 do
      if set[k] then
        for p = 0, r.TrackFX_GetNumParams(tr, k) - 1 do
          if (F.cfg(tr, k, p, "plink.active") or 0) ~= 0 then
            local e = F.cfg(tr, k, p, "plink.effect") or -1
            local mk = e >= 0 and e < n and F.mod_kind(tr, e)
            if mk and mk ~= "gsend" and mk ~= "grecv" and not set[e] then set[e] = true; grew = true end
          end
        end
      end
    end
  end
  local order, newi = {}, {}
  for k = 0, n - 1 do if set[k] then order[#order + 1] = k; newi[k] = #order - 1 end end
  r.PreventUIRefresh(1)
  local nt = r.CountTracks(0)
  r.InsertTrackAtIndex(nt, false)
  local tmp = r.GetTrack(0, nt)
  local body, meta
  if tmp then
    r.SetMediaTrackInfo_Value(tmp, "B_SHOWINTCP", 0)
    r.SetMediaTrackInfo_Value(tmp, "B_SHOWINMIXER", 0)
    for _, k in ipairs(order) do r.TrackFX_CopyToTrack(tr, k, tmp, r.TrackFX_GetCount(tmp), false) end
    if r.TrackFX_GetCount(tmp) == #order then
      for j, k in ipairs(order) do
        local ni = j - 1
        for p = 0, r.TrackFX_GetNumParams(tmp, ni) - 1 do
          if (F.cfg(tmp, ni, p, "plink.active") or 0) ~= 0 then
            local e = F.cfg(tmp, ni, p, "plink.effect") or -1
            if e >= 0 and newi[e] then F.set(tmp, ni, p, "plink.effect", newi[e])
            elseif e >= 0 then F.set(tmp, ni, p, "plink.active", 0) end   -- (its source stays behind)
          end
        end
      end
      local _, chunk = r.GetTrackStateChunk(tmp, "", false)
      body = chunk and M.chunk_fxchain(chunk)
      meta = M.meta_collect(tr, order, tmp)
    end
    r.DeleteTrack(tmp)
  end
  r.PreventUIRefresh(-1)
  r.TrackList_AdjustWindows(false)
  if not body then H.say("could not read " .. name0); return end
  if M.chain_write(path, dir, folder, name, body, #order > 1 and (" (with " .. (#order - 1) .. " modulator" .. (#order > 2 and "s" or "") .. ")") or nil) and meta then M.meta_write(path, meta) end
end
function M.kit_save(tr, cg)
  local c = F.at(tr, cg)
  if not c then return end
  if next(M.pads(tr, M.layers(tr, c))) == nil then H.say("this Drum Machine has no pads to save yet"); return end
  local cur = F.name(tr, c)
  local ok, name = r.GetUserInputs("Save kit", 1, "Kit name:,extrawidth=160", cur ~= "Drum Machine" and cur or "")
  name = ok and (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub('[\\/:%*%?"<>|]', "_") or ""
  if name == "" then return end
  local dir = M.kit_dir()
  local path = dir .. "/" .. name .. ".RfxChain"
  if r.file_exists(path) and r.ShowMessageBox("A kit called \"" .. name .. "\" exists. Replace it?", "Save kit", 4) ~= 6 then return end
  r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", name)
  S.namec[cg] = nil
  r.PreventUIRefresh(1)
  local n = r.CountTracks(0)
  r.InsertTrackAtIndex(n, false)
  local tmp = r.GetTrack(0, n)
  local body
  if tmp then
    r.TrackFX_CopyToTrack(tr, c, tmp, 0, false)
    local _, chunk = r.GetTrackStateChunk(tmp, "", false)
    body = chunk and M.chunk_fxchain(chunk)
    r.DeleteTrack(tmp)
  end
  r.PreventUIRefresh(-1)
  if not body then H.say("could not read the Drum Machine"); return end
  r.RecursiveCreateDirectory(dir, 0)
  local f = io.open(path, "wb")
  if not f then H.say("could not write " .. path); return end
  f:write(body)
  f:close()
  H.say("saved kit " .. name)
end
-- a kit at top-level position pos; replace = the Drum Machine (GUID) it takes the place of
function M.kit_load(tr, pos, file, replace)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local n0 = r.TrackFX_GetCount(tr)
  local fi = r.TrackFX_AddByName(tr, "TK Bit Kits/" .. file, false, -1000 - pos)
  local g = r.TrackFX_GetCount(tr) > n0 and r.TrackFX_GetFXGUID(tr, pos)
  if g then
    M.links_fix(tr, snap)
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), "drum", true)
    S.ctc[g] = "drum"
    S.dsel[g], S.dview[g] = 36, 9
    if replace then
      local old = F.index(tr, replace)
      if old then r.TrackFX_Delete(tr, old) end
    end
    S.guid = g
  else
    H.say("could not load the kit " .. file .. (fi and "" or ""))
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: load kit", -1)
  F.scan(tr, true)
end
-- the kit list in a menu: a click loads that kit (onpick(file))
function D.kit_items(onpick)
  local list = M.kit_list()
  if #list == 0 then U.text_col(C.dim, "(no kits saved yet)") end
  for _, f in ipairs(list) do
    if r.ImGui_MenuItem(ctx, (f:gsub("%.[Rr][Ff][Xx][Cc][Hh][Aa][Ii][Nn]$", ""))) then onpick(f) end
  end
end
-- the selection follows the pad you play (P_EXT TKBIT_DFOLLOW_<guid> = "1")
S.dfollow, S.lasthit = {}, {}
function M.drum_follow(tr, cg, set)
  local key = "P_EXT:TKBIT_DFOLLOW_" .. (cg:gsub("[{}]", ""))
  if set ~= nil then
    r.GetSetMediaTrackInfo_String(tr, key, set and "1" or "", true)
    S.dfollow[cg] = set
    return set
  end
  local v = S.dfollow[cg]
  if v == nil then
    local _, sv = r.GetSetMediaTrackInfo_String(tr, key, "", false)
    v = sv == "1"
    S.dfollow[cg] = v
  end
  return v
end
-- the Drum Machine's own menu (the folder icon): kits, follow
function D.drum_menu(tr, c, cg)
  if not r.ImGui_BeginPopup(ctx, "##kitmenu") then return end
  U.text_col(C.accent, "KITS")
  if r.ImGui_MenuItem(ctx, "Save kit...") then H.later(function() M.kit_save(tr, cg) end) end
  if r.ImGui_BeginMenu(ctx, "Load kit (replaces this one)") then
    D.kit_items(function(f) H.later(function()
      local ci = F.at(tr, cg)
      if ci then M.kit_load(tr, ci, f, cg) end
    end) end)
    r.ImGui_EndMenu(ctx)
  end
  if r.CF_ShellExecute and r.ImGui_MenuItem(ctx, "Open the kits folder") then
    r.RecursiveCreateDirectory(M.kit_dir(), 0)
    r.CF_ShellExecute(M.kit_dir())
  end
  r.ImGui_Separator(ctx)
  local fo = M.drum_follow(tr, cg)
  if r.ImGui_MenuItem(ctx, "Select the pad you play", nil, fo) then M.drum_follow(tr, cg, not fo) end
  r.ImGui_EndPopup(ctx)
end

-- a pad dragged onto another (as Bitwig): its chain goes to that note; onto a pad that has a
-- chain, the two swap. With Ctrl: a copy (replacing what the other pad had). A pad's note is
-- only its TK Bit Pad's Note, so a move is that one value (the mixers follow, D.drum_body).
function M.pad_move(tr, cg, from, to, copy)
  local c = F.at(tr, cg)
  if not c or from == to then return end
  local pads = M.pads(tr, M.layers(tr, c))
  local a, b = pads[from], pads[to]
  if not a then return end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  if copy then
    if b then
      r.TrackFX_Delete(tr, b.l.addr)
      c = F.at(tr, cg)
      a = c and M.pads(tr, M.layers(tr, c))[from]
    end
    if a then
      local n = F.ccount(tr, c) or 0
      r.TrackFX_CopyToTrack(tr, a.l.addr, tr, F.cin(tr, cg, n + 1), false)
      c = F.at(tr, cg)
      local la = c and F.citem(tr, c, n)
      if la then
        if n > 0 then r.TrackFX_SetNamedConfigParm(tr, la, "parallel", "1") end
        local pf = F.citem(tr, la, 0)
        if pf and F.mod_kind(tr, pf) == "padin" then r.TrackFX_SetParam(tr, pf, 0, to) end
      end
    end
  else
    r.TrackFX_SetParam(tr, a.l.sin, 0, to)
    if b then r.TrackFX_SetParam(tr, b.l.sin, 0, from) end
    for _, p in pairs(pads) do
      local m = p.l.mix
      if M.choke_p0(tr, m) then
        local hf, ht = M.choke_has(tr, m, from), M.choke_has(tr, m, to)
        if hf ~= ht then M.choke_put(tr, m, to, hf); M.choke_put(tr, m, from, ht) end
      end
    end
  end
  S.dsel[cg] = to
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, copy and "Devices: copy pad" or (b and "Devices: swap pads" or "Devices: move pad"), -1)
  F.scan(tr, true)
end

-- the paths a drop carried: newline / NUL separated, quoted, or file:// URIs
function H.payload_paths(payload)
  local paths = {}
  local text = tostring(payload or ""):gsub("\0", "\n"):gsub("\r", "")
  for line in text:gmatch("[^\n]+") do
    local c = (line:match("^%s*(.-)%s*$") or ""):gsub('^"', ""):gsub('"$', "")
    if c:lower():match("^file://") then
      c = c:gsub("^%a+://", ""):gsub("^localhost/", ""):gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
      c = c:gsub("^/(%a:)", "%1")
    end
    if c ~= "" and r.file_exists(c) then paths[#paths + 1] = c end
  end
  return paths
end
-- files dropped on the last item: Windows Explorer gives files, REAPER's Media Explorer a payload
-- of its own, so the named types are asked for too, and failing those whatever type is in flight
-- (the sweep of TK Project Clips and the Bit launcher; it works docked as well). Returns the
-- paths when dropped, and whether a drag hovers the item.
local DROP_TYPES = { "TK_WORKBENCH_MEDIA_FILE", "REAPER_MEDIAFOLDER", "text/uri-list", "UTF8_STRING", "TEXT", "FILE_PATH", "FILES" }
function H.accept_files()
  if not r.ImGui_BeginDragDropTarget(ctx) then return nil, false end
  local paths = {}
  local ok, count = r.ImGui_AcceptDragDropPayloadFiles(ctx)
  if ok and tonumber(count) then
    for i = 0, tonumber(count) - 1 do
      local got, file = r.ImGui_GetDragDropPayloadFile(ctx, i)
      if got and file ~= "" then paths[#paths + 1] = file end
    end
  end
  if #paths == 0 then
    for _, t in ipairs(DROP_TYPES) do
      local got, payload = r.ImGui_AcceptDragDropPayload(ctx, t)
      if got then paths = H.payload_paths(payload) if #paths > 0 then break end end
    end
  end
  if #paths == 0 then
    local any, t = r.ImGui_GetDragDropPayload(ctx)
    if any and t and t ~= "" then
      local got, payload = r.ImGui_AcceptDragDropPayload(ctx, t)
      if got then paths = H.payload_paths(payload) end
    end
  end
  r.ImGui_EndDragDropTarget(ctx)
  return #paths > 0 and paths or nil, true
end
-- a file dragged from TK Media Browser / Workbench (ExtState TK_DRAG + heartbeat, refreshed every
-- frame; the sender clears it on release, which is the drop): the pad under the mouse, from the
-- pads drawn this frame (S.padrects)
function D.tk_drag(tr)
  local path = r.GetExtState("TK_DRAG", "path")
  local beat = tonumber(r.GetExtState("TK_DRAG", "heartbeat") or "")
  if path ~= "" and beat and r.time_precise() - beat < 0.5 then
    S.xdrag = path
    local x, y = r.GetMousePosition()
    if r.ImGui_PointConvertNative then x, y = r.ImGui_PointConvertNative(ctx, x, y, false) end
    S.xpad, S.xsmp = nil, nil
    for _, pr in ipairs(S.padrects or {}) do
      if x >= pr[1] and x < pr[3] and y >= pr[2] and y < pr[4] then S.xpad = pr break end
    end
    for _, sr in ipairs(S.smprects or {}) do  -- (a Bit Sampler's wave)
      if x >= sr[1] and x < sr[3] and y >= sr[2] and y < sr[4] then S.xsmp = sr break end
    end
    -- the claim: while a pad or wave is under the mouse the sender inserts nothing in the
    -- arrange on release (TK Media Browser / Workbench read TK_DRAG/claim)
    if S.xpad or S.xsmp then
      r.SetExtState("TK_DRAG", "claim", tostring(r.time_precise()), false)
      S.claimed = true
    elseif S.claimed then
      r.DeleteExtState("TK_DRAG", "claim", false)
      S.claimed = nil
    end
    return
  end
  if S.claimed then r.DeleteExtState("TK_DRAG", "claim", false); S.claimed = nil end
  if not S.xdrag then return end
  local dropped, pr, sr = S.xdrag, S.xpad, S.xsmp
  S.xdrag, S.xpad, S.xsmp = nil, nil, nil
  if pr then
    local cg, note = pr[5], pr[6]
    H.later(function() M.pad_files(tr, cg, note, { dropped }) end)
  elseif sr then
    local g = sr[5]
    if not M.is_sample(dropped) then H.say("only audio files"); return end
    H.later(function()
      local a = F.find(tr, g)
      if a then M.smp_file(tr, a, dropped) end
    end)
  end
end

-- XY FX / XY Instrument: four fixed layers A B C D (corners: A bottom left, B bottom right, C top
-- left, D top right), TK Bit XY at the start of A with X and Y mapped to the container, a Post FX
-- chain (the "ilfx" container, as an Instrument Layer's FX) after them. Its gmem slot (1..2000) is
-- kept in the track (P_EXT TKBIT_XY_<guid>).
local XY_COL = { 0xE5452FFF, 0x3A8EE6FF, 0xF2A92CFF, 0x9B59D6FF }
local XY_NAMES = { "A", "B", "C", "D" }
function M.xy_slot(tr, g) return M.slot(tr, g, "xy") end
function M.add_xy(tr, pos, kind)
  local title = kind == "xyinst" and "XY Instrument" or "XY FX"
  if not (M.install("xyin") and M.install("layermix")) then return end
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", title)
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), kind, true)
    S.ctc[g] = kind
    for k = 1, 4 do
      M.add_layer(tr, F.index(tr, g))
      local ci = F.index(tr, g)
      local la = ci and F.citem(tr, ci, k - 1)
      if la then r.TrackFX_SetNamedConfigParm(tr, la, "renamed_name", XY_NAMES[k]) end
    end
    local j = M.add_fx(tr, "xyin")
    c = F.index(tr, g)
    if j and c then r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, c, 1, 1), true) end
    c = F.index(tr, g)
    local la = c and F.citem(tr, c, 0)
    local xf = la and F.citem(tr, la, 0)
    if xf and F.mod_kind(tr, xf) == "xyin" then
      r.TrackFX_SetParam(tr, xf, 2, M.xy_slot(tr, g))
      M.map_param(tr, xf, 0)                      -- X and Y: knobs of the container (modulation,
      c = F.index(tr, g)                          -- automation, remote controls)
      la = c and F.citem(tr, c, 0)
      xf = la and F.citem(tr, la, 0)
      if xf then M.map_param(tr, xf, 1) end
    end
    c = F.index(tr, g)
    if c then M.xy_sync(tr, c, g, M.layers(tr, c)) end
    S.lsel[g], S.lopen[g] = 0, 0
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add " .. title, -1)
  F.scan(tr, true)
end
-- every corner's mixer knows the slot and its corner, the XY knows the slot; the XY's address
-- (or nil) and whether a mixer is still the one from before the XY sliders
function M.xy_sync(tr, c, cg, ls)
  local slot = M.xy_slot(tr, cg)
  local function set(a, p, v) if p and r.TrackFX_GetParam(tr, a, p) ~= v then r.TrackFX_SetParam(tr, a, p, v) end end
  local old = false
  for k, l in ipairs(ls) do
    if l.mix and k <= 4 then
      local ps = F.param_index_c(tr, l.mix, "XY Slot")
      if ps then set(l.mix, ps, slot); set(l.mix, F.param_index_c(tr, l.mix, "XY Corner"), k)
      else old = true end
    end
  end
  local xf = ls[1] and ls[1].sin
  if xf and F.mod_kind(tr, xf) == "xyin" then set(xf, 2, slot) else xf = nil end
  return xf, old
end

-- Note FX Layer / Note FX Selector: notes in, notes out. Every layer hears the notes; the audio
-- passes once, through the first layer (the others' mixers on Notes: silent audio). Returns true
-- when a mixer is still the one from before the Notes mode.
-- The notes: REAPER passes on only the last layer's, so the others' mixers catch theirs (Role 1)
-- and the last layer's mixer sends them all (Role 2), through gmem slot (P_EXT TKBIT_NOTE_, 1..300).
function M.note_slot(tr, g) return M.slot(tr, g, "note") end
-- a Note FX container's layers run one after the other; each starts with TK Bit Note In (a Note
-- FX Selector: its selector does that) and ends with its mixer sending (Role 2)
function M.note_sync(tr, ls, cg)
  local old = false
  local slot = cg and M.note_slot(tr, cg)
  local isel = cg and M.ct_kind(tr, cg) == "noteselector"
  local function set(a, p, v) if p and r.TrackFX_GetParam(tr, a, p) ~= v then r.TrackFX_SetParam(tr, a, p, v) end end
  local missing
  for k, l in ipairs(ls) do
    local ok, pv = r.TrackFX_GetNamedConfigParm(tr, l.addr, "parallel")
    if ok and pv ~= "0" then r.TrackFX_SetNamedConfigParm(tr, l.addr, "parallel", "0") end
    if l.mix then
      local ps = F.param_index_c(tr, l.mix, "Note Slot")
      if ps then
        set(l.mix, 7, 0)                         -- (one after the other: the audio passes every layer once)
        set(l.mix, ps, slot or 0)
        set(l.mix, F.param_index_c(tr, l.mix, "Note Role"), 2)
      else
        old = true
      end
    end
    if isel then
      local sf = l.sin
      if sf and r.TrackFX_GetNumParams(tr, sf) > 13 then set(sf, 10, slot or 0) elseif sf then old = true end
    elseif l.sin and F.mod_kind(tr, l.sin) == "notein" then
      set(l.sin, 0, slot or 0)
      set(l.sin, 1, k == 1 and 1 or 2)
    else
      missing = missing or k
    end
  end
  if missing and not old and not S.nifix then
    S.nifix = true
    H.later(function() S.nifix = nil; M.notein_add(tr, cg, missing) end)
  end
  -- a Note Merge at the end (from a build before): no longer used
  local c = cg and F.at(tr, cg)
  local n = c and F.ccount(tr, c) or 0
  local last = n > 0 and F.citem(tr, c, n - 1)
  if last and F.mod_kind(tr, last) == "notemerge" and not S.nmfix then
    S.nmfix = true
    local lg = r.TrackFX_GetFXGUID(tr, last)
    H.later(function()
      S.nmfix = nil
      local a2 = F.find(tr, lg)
      if a2 then r.TrackFX_Delete(tr, a2) end
    end)
  end
  return old
end
function M.notein_add(tr, cg, k)
  local c = F.at(tr, cg)
  local la = c and F.citem(tr, c, k - 1)
  if not la then return end
  local f = (F.ccount(tr, la) or 0) > 0 and F.citem(tr, la, 0)
  if f and F.mod_kind(tr, f) == "notein" then return end
  local j = M.add_fx(tr, "notein")
  if not j then return end
  r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, cg, k, 1), true)
end
function M.note_merge_add(tr, cg)
  local c = F.at(tr, cg)
  if not c then return end
  local n = F.ccount(tr, c) or 0
  local last = n > 0 and F.citem(tr, c, n - 1)
  if last and F.mod_kind(tr, last) == "notemerge" then return end
  local j = M.add_fx(tr, "notemerge")
  if not j then return end
  r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, cg, n + 1), true)
  c = F.at(tr, cg)
  local a = c and F.citem(tr, c, n)
  if a then
    r.TrackFX_SetNamedConfigParm(tr, a, "parallel", "0")      -- after the layers, not beside them
    r.TrackFX_SetParam(tr, a, 0, M.note_slot(tr, cg))
  end
end

-- the link slot of a container (Wet Gain, crossovers), 1..2000, kept in the track
function M.link_slot(tr, g) return M.slot(tr, g, "link") end
-- every layer's mixer (Wet Gain) and split (crossovers) knows the slot and whether it leads
function M.link_sync(tr, cg, ls)
  local slot = M.link_slot(tr, cg)
  local function set(a, p, v) if p and r.TrackFX_GetParam(tr, a, p) ~= v then r.TrackFX_SetParam(tr, a, p, v) end end
  for k, l in ipairs(ls) do
    if l.mix then
      set(l.mix, F.param_index_c(tr, l.mix, "WG Slot"), slot)
      set(l.mix, F.param_index_c(tr, l.mix, "WG Lead"), k == 1 and 1 or 0)
    end
    if l.sin and F.mod_kind(tr, l.sin) == "splitin" then
      set(l.sin, F.param_index_c(tr, l.sin, "Link Slot"), slot)
      set(l.sin, F.param_index_c(tr, l.sin, "Lead"), k == 1 and 1 or 0)
    end
  end
end
-- a plug-in into layer k of FX Layer c, at position pos (0-based; before the layer's mixer)
function M.add_into_layer(tr, cg, k, pos, fxname)
  local c = F.at(tr, cg)
  if not c then return end
  local la = F.citem(tr, c, k)
  local cnt = la and F.ccount(tr, la) or 0
  local off = M.layer_off(tr, la)
  local last = cnt > 0 and F.citem(tr, la, cnt - 1)
  local hasmix = last and F.mod_kind(tr, last) == "layermix"
  pos = math.max(off, math.min(pos + off, hasmix and cnt - 1 or cnt))
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, fxname, false, -1)
  if fi >= 0 then
    r.TrackFX_CopyToTrack(tr, fi, tr, F.cin(tr, cg, k + 1, pos + 1), true)
    local na = F.citem(tr, F.citem(tr, F.at(tr, cg) or c, k) or la, pos)
    if na then r.TrackFX_Show(tr, na, 2) end
  else
    H.say("could not add " .. fxname)
  end
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add to layer", -1)
end

-- the installed plug-ins, for the picker (asked once)
function M.fxlist()
  if not S.fxlist then
    S.fxlist = {}
    if r.EnumInstalledFX then
      local k = 0
      while true do
        local ok, name = r.EnumInstalledFX(k)
        if not ok then break end
        S.fxlist[#S.fxlist + 1] = { name, name:lower() }
        k = k + 1
      end
    end
  end
  return S.fxlist
end
-- an instrument by its name in REAPER's list: "VSTi: ", "VST3i: ", "CLAPi: ", "AUi: ", "LV2i: "
function D.is_instrument(name)
  return name:match("^%w+i:") ~= nil            -- ("VST3i:" too: %w, the 3 is a digit)
end
-- a small plug-in browser (REAPER's own can't add into a container): search, click to add
function D.fxpicker(tr, id, onpick, inst)
  r.ImGui_SetNextWindowSize(ctx, 340, 0)
  if r.ImGui_BeginPopup(ctx, id) then
    if r.ImGui_IsWindowAppearing(ctx) then S.pickq = ""; S.pickinst = inst and true or false; r.ImGui_SetKeyboardFocusHere(ctx) end
    r.ImGui_SetNextItemWidth(ctx, -1)
    local _, q = r.ImGui_InputTextWithHint(ctx, "##pickq", "Search plug-ins", S.pickq or "")
    S.pickq = q
    local ql = q:lower()
    local chi, vi = r.ImGui_Checkbox(ctx, "Instruments only##pickinst", S.pickinst or false)
    if chi then S.pickinst = vi end
    if r.ImGui_BeginChild(ctx, "##picklist", 0, 300, 0, 0) then
      -- every match (it used to stop at 400, before the VST3s came), drawn only where it shows
      local key = ql .. "|" .. tostring(S.pickinst)
      if not S.pickf or S.pickf.key ~= key then
        local l = {}
        for _, e in ipairs(M.fxlist()) do
          if (ql == "" or e[2]:find(ql, 1, true)) and (not S.pickinst or D.is_instrument(e[1])) then l[#l + 1] = e[1] end
        end
        S.pickf = { key = key, list = l }
      end
      local list = S.pickf.list
      local lh = r.ImGui_GetTextLineHeightWithSpacing(ctx)
      local first = math.max(1, math.floor(r.ImGui_GetScrollY(ctx) / lh) + 1)
      local last = math.min(#list, first + math.ceil(300 / lh) + 1)
      r.ImGui_SetCursorPosY(ctx, (first - 1) * lh)
      for k = first, last do
        if r.ImGui_Selectable(ctx, list[k] .. "##pk" .. k, false) then
          onpick(list[k])
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      r.ImGui_SetCursorPosY(ctx, #list * lh)
      r.ImGui_Dummy(ctx, 1, 1)
      if #list == 0 then U.text_col(C.dim, r.EnumInstalledFX and "No match" or "(REAPER 7 needed for the list)") end
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- one layer's row in the FX Layer's list, as Bitwig draws it: a colour bar, the name in a dark
-- box, S and M as light keys, a thin output meter; a click selects the layer and shows its
-- chain; volume and pan are in the right-click menu (Bitwig keeps them in the mixer)
local LAYW, LROW, LCOLW = 176, 27, 66
local SPLITW = 136                 -- a Mid-Side / Stereo Split's body
local MB2W, MB3W = 112, 232        -- Multiband FX-2 / FX-3's bodies
function D.layer_row(tr, c, cg, k, l, x, y, dl)
  local sel = S.lsel[cg] == k
  local col = l.isel and 0x1C4257FF or LAYER_COL[(k % #LAYER_COL) + 1]
  local w = LAYW - 10
  local m = l.mix
  local function P(n) return m and F.param_index_c(tr, m, n) end
  local pv, pp, pm, ps, pk = P("Volume (dB)"), P("Pan"), P("Mute"), P("Solo"), P("Peak")
  local muted = pm and r.TrackFX_GetParam(tr, m, pm) >= 0.5
  local solo = ps and r.TrackFX_GetParam(tr, m, ps) >= 0.5
  local h = LROW - 4
  -- the colour bar and the name box (click: select and show; double-click: rename)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + 6, y + h, col, 1)
  local nx1 = l.note and (x + w - 2) or l.isel and (x + w - 17) or (x + w - 57)
  if l.inp then nx1 = nx1 - 28 end               -- (room for the input pair)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, "##lchain" .. k, math.max(1, nx1 - x), h) then
    S.lsel[cg], S.lopen[cg] = k, k
    if l.pick and not (S.route or S.route_src) and not (S.learn and S.learn.guid == cg) then l.pick() end
  end
  local routing = (S.route or S.route_src) and m and pv
  local vmod = m and pv and (S.mods[r.TrackFX_GetFXGUID(tr, m)] or {})[pv]
  if routing and r.ImGui_IsItemActivated(ctx) then
    D.route_hit(tr, m, pv)
    S.lvr = cg .. ":" .. k
  elseif m and pv and S.learn and S.learn.guid == cg and r.ImGui_IsItemActivated(ctx) then
    D.learn_hit(tr, m, pv)                     -- a remote slot of this container: this layer's volume
  end
  if S.lvr == cg .. ":" .. k then
    if r.ImGui_IsItemActive(ctx) and m and pv then             -- the drag after the click: the amount
      local mi, mp = F.mt(tr, m, pv)
      local cur = r.TrackFX_GetParamNormalized(tr, m, pv)
      D.drag(tr, mi, mp, F.base_get(tr, mi, mp) or cur, cur, true, "layer volume modulation")
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
      S.drag, S.lvr = nil, nil
    end
  end
  local nh = r.ImGui_IsItemHovered(ctx)
  if nh and not l.fixed and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    S.lren = { cg = cg, k = k, buf = l.name }
    r.ImGui_OpenPopup(ctx, "##lren")
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
    S.lsel[cg], S.lopen[cg] = k, k
    r.ImGui_OpenPopup(ctx, "##lmenu" .. k)
  end
  if nh then
    r.ImGui_SetTooltip(ctx, l.name .. (routing and "\nClick: modulate this layer's volume (then drag: the amount)"
      or (vmod and "\nVolume modulated" or "")
      .. (l.fixed and "\nRight-click: volume, pan" or "\nDouble-click: rename, right-click: volume, pan, delete")))
  end
  local tx = x + 11
  if l.isel then                                -- a selector's row (Bitwig): a dot, yellow for the one that plays
    r.ImGui_DrawList_AddRectFilled(dl, x + 7, y, nx1, y + h, sel and 0x333333FF or (nh and 0x262626FF or 0x1A1A1AFF), 2)
    local mx0, my0 = x + 9, y + 2
    r.ImGui_DrawList_AddRectFilled(dl, mx0, my0, mx0 + h - 4, my0 + h - 4, 0x1A1A1AFF, 2)
    local mcx, mcy = mx0 + (h - 4) / 2, my0 + (h - 4) / 2
    r.ImGui_DrawList_AddCircleFilled(dl, mcx, mcy, 4.5, l.active and 0xF2C94CFF or 0x3A3A3AFF, 16)
    r.ImGui_DrawList_AddCircleFilled(dl, mcx + 2.6, mcy - 2.2, 4.0, 0x1A1A1AFF, 16)
    tx = mx0 + h + 1
  else
    r.ImGui_DrawList_AddRectFilled(dl, x + 7, y, x + w, y + h, sel and 0x333333FF or (nh and 0x262626FF or 0x1A1A1AFF), 2)
  end
  r.ImGui_DrawList_AddTextEx(dl, sel and font_bold or font, 11, tx, y + (h - 12) / 2,
    muted and C.dim or (sel and C.text or 0xC8C8C8FF), H.fit(l.name, nx1 - tx - 3))
  if vmod then r.ImGui_DrawList_AddRectFilled(dl, x + 8, y + h - 3, nx1 - 2, y + h - 1, C.mod) end
  if routing and nh then r.ImGui_DrawList_AddRect(dl, x + 6, y, nx1, y + h, C.mod, 2, 0, 1) end
  -- S and M: dark keys with light letters (Bitwig: solo yellow, mute orange when on)
  local function key(id, txt, on, kx, oncol, tip)
    local ky = y + (h - 16) / 2
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    local hit = r.ImGui_InvisibleButton(ctx, id, 18, 16)
    local hov = r.ImGui_IsItemHovered(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, kx, ky, kx + 18, ky + 16, on and oncol or (hov and 0x3E3E3EFF or 0x2C2C2CFF), 2)
    r.ImGui_DrawList_AddRect(dl, kx, ky, kx + 18, ky + 16, on and oncol or 0x4A4A4AFF, 2, 0, 1)
    local tw, th = r.ImGui_CalcTextSize(ctx, txt)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, kx + (18 - tw) / 2, ky + (16 - th) / 2, on and 0x141414FF or 0xF0F0F0FF, txt)
    if hov then r.ImGui_SetTooltip(ctx, tip) end
    return hit
  end
  -- the input pair (an FX Layer's): click for the list. 1/2 is the normal stereo input; another
  -- pair takes that output of a multi-out instrument before the FX Layer
  if l.inp then
    local kx, ky = x + w - 83, y + (h - 16) / 2
    local lab = l.inp >= 0 and ((2 * l.inp + 1) .. "/" .. (2 * l.inp + 2)) or "?"
    r.ImGui_SetCursorScreenPos(ctx, kx, ky)
    local hit = r.ImGui_InvisibleButton(ctx, "##lin" .. k, 26, 16)
    local hov = r.ImGui_IsItemHovered(ctx)
    local alt = l.inp ~= 0
    r.ImGui_DrawList_AddRectFilled(dl, kx, ky, kx + 26, ky + 16, hov and 0x3E3E3EFF or 0x222222FF, 2)
    r.ImGui_DrawList_AddRect(dl, kx, ky, kx + 26, ky + 16, alt and 0x5A9CE8FF or 0x3A3A3AFF, 2, 0, 1)
    local tw = r.ImGui_CalcTextSize(ctx, lab) * 10 / 11
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, kx + (26 - tw) / 2, ky + 2, alt and 0x5A9CE8FF or 0x9A9A9AFF, lab)
    if hov then
      r.ImGui_SetTooltip(ctx, "Input: this layer takes channels " .. lab .. (l.inp == 0 and " (the normal stereo input)" or "")
        .. "\nClick: choose another pair, to give a multi-out instrument's outputs (a drum each)\nits own layer")
    end
    if hit then r.ImGui_OpenPopup(ctx, "##linmenu" .. k) end
    if r.ImGui_BeginPopup(ctx, "##linmenu" .. k) then
      U.text_col(C.dim, "Input channels")
      r.ImGui_Separator(ctx)
      for p = 0, 15 do
        if r.ImGui_Selectable(ctx, (2 * p + 1) .. "/" .. (2 * p + 2) .. "##lip" .. p, l.inp == p) then
          local la, pp = l.addr, p
          H.later(function() M.layer_in_set(tr, c, la, pp) end)
        end
      end
      r.ImGui_EndPopup(ctx)
    end
  end
  if ps and not l.isel and not l.note and key("##ls" .. k, "S", solo, x + w - 54, 0xE8CF3AFF, "Solo this layer") then
    r.TrackFX_SetParam(tr, m, ps, solo and 0 or 1)
    M.layer_gates(tr, c)
    r.Undo_OnStateChangeEx2(0, "Devices: layer solo", 2, -1)
  end
  if pm and not l.isel and not l.note and key("##lm" .. k, "M", muted, x + w - 34, C.accent, "Mute this layer") then
    r.TrackFX_SetParam(tr, m, pm, muted and 0 or 1)
    r.Undo_OnStateChangeEx2(0, "Devices: layer mute", 2, -1)
  end
  -- the volume: a small vertical fader in orange (Bitwig's), the level meter a thin strip beside it
  if pv and not l.note then
    local fx0 = x + w - 13
    local cur = r.TrackFX_GetParamNormalized(tr, m, pv)
    local mi, mp = F.mt(tr, m, pv)
    local base = vmod and (F.base_get(tr, mi, mp) or cur) or cur
    r.ImGui_SetCursorScreenPos(ctx, fx0 - 1, y)
    r.ImGui_InvisibleButton(ctx, "##lvol" .. k, 11, h)
    local fh, fa = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if r.ImGui_IsItemActivated(ctx) then
      if S.learn and S.learn.guid == cg then D.learn_hit(tr, m, pv) else D.route_hit(tr, m, pv) end
    end
    if fa and not (S.learn and S.learn.guid == cg) then
      base, cur = D.drag(tr, mi, mp, base, cur, vmod, "layer volume")
    end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
      S.drag = nil
    end
    if fh and r.ImGui_IsMouseDoubleClicked(ctx, 0) then           -- 0 dB
      if vmod then F.base_set(tr, mi, mp, 60 / 72) else r.TrackFX_SetParamNormalized(tr, m, pv, 60 / 72) end
    end
    if fh or fa then
      local db = r.TrackFX_GetParam(tr, m, pv)
      r.ImGui_SetTooltip(ctx, (db <= -59.9 and "Volume -inf dB" or ("Volume %.1f dB"):format(db))
        .. (vmod and "  (modulated)" or "") .. "\nDrag: volume, double-click: 0 dB")
    end
    r.ImGui_DrawList_AddRectFilled(dl, fx0, y, fx0 + 9, y + h, fh and 0x2A2A2AFF or 0x121212FF, 1)
    r.ImGui_DrawList_AddRect(dl, fx0, y, fx0 + 9, y + h, 0x3A3A3AFF, 1, 0, 1)
    local fy = y + 1 + (h - 2) * (1 - cur)
    r.ImGui_DrawList_AddRectFilled(dl, fx0 + 1, fy, fx0 + 8, y + h - 1, muted and 0x3A2414FF or (vmod and C.mod or 0x562202FF), 1)
    r.ImGui_DrawList_AddLine(dl, fx0 + 1, fy, fx0 + 8, fy, muted and 0x5A3A24FF or 0x9A4410FF, 1)
  end
  if not l.note then
    local mx = x + w - 3
    r.ImGui_DrawList_AddRectFilled(dl, mx, y, mx + 3, y + h, 0x0A0A0AFF)
    if pk then
      local p = r.TrackFX_GetParam(tr, m, pk)
      local t = p > 0.00001 and H.clamp((20 * math.log(p, 10) + 60) / 66, 0, 1) or 0
      if t > 0 then r.ImGui_DrawList_AddRectFilled(dl, mx + 0.5, y + h - h * t, mx + 2.5, y + h, 0xC8C8C8FF) end
    end
  end
  -- its menu: volume, pan, rename, delete
  if r.ImGui_BeginPopup(ctx, "##lmenu" .. k) then
    U.text_col(C.dim, l.name)
    r.ImGui_Separator(ctx)
    if pv then
      local db = r.TrackFX_GetParam(tr, m, pv)
      r.ImGui_SetNextItemWidth(ctx, 160)
      local chg, v = r.ImGui_SliderDouble(ctx, "Volume##lv", db, -60, 12, "%.1f dB")
      if chg and v then r.TrackFX_SetParamNormalized(tr, m, pv, H.clamp((v + 60) / 72, 0, 1)) end
      if r.ImGui_IsItemDeactivated(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: layer volume", 2, -1) end
    end
    if pp then
      local pn = r.TrackFX_GetParam(tr, m, pp)
      r.ImGui_SetNextItemWidth(ctx, 160)
      local chg, v = r.ImGui_SliderDouble(ctx, "Pan##lp", pn, -1, 1, "%.2f")
      if chg and v then r.TrackFX_SetParamNormalized(tr, m, pp, H.clamp((v + 1) / 2, 0, 1)) end
      if r.ImGui_IsItemDeactivated(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: layer pan", 2, -1) end
    end
    if not l.fixed then r.ImGui_Separator(ctx) end
    if not l.fixed and r.ImGui_MenuItem(ctx, "Rename") then S.lren = { cg = cg, k = k, buf = l.name }; S.lren_open = true end
    if not l.fixed and r.ImGui_MenuItem(ctx, "Delete layer") then
      local addr = l.addr
      H.later(function()
        r.Undo_BeginBlock2(0)
        r.TrackFX_Delete(tr, addr)
        M.sync_all(tr)
        r.Undo_EndBlock2(0, "Devices: delete layer", -1)
        S.lsel[cg], S.lopen[cg] = 0, 0
      end)
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- a knob of the FX Layer's right column: drag up / down, double-click = reset; set(t) writes it
function D.lknob(id, dl, cx, cy, rad, t, label, tip, set, reset, sty)
  r.ImGui_SetCursorScreenPos(ctx, cx - rad - 3, cy - rad - 3)
  r.ImGui_InvisibleButton(ctx, id, (rad + 3) * 2, (rad + 3) * 2)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if act then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    if dy and dy ~= 0 then t = H.clamp(t - dy / (H.mods() and 1600 or 160), 0, 1); set(t) end
  end
  if r.ImGui_IsItemDeactivated(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: " .. label, 2, -1) end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then set(reset); t = reset end
  U.knob(dl, cx, cy, rad, t, t, false, hov, nil, nil, sty)
  if hov or act then r.ImGui_SetTooltip(ctx, tip()) end
  D.klabel(dl, cx, cy + rad + 4, label, 0xDADADAFF)
end
-- a knob's label as Bitwig's: bold, light, centred under it
function D.klabel(dl, cx, ty, label, col)
  if not label or label == "" then return end
  r.ImGui_PushFont(ctx, font_bold, 13)
  local tw = r.ImGui_CalcTextSize(ctx, label)
  r.ImGui_PopFont(ctx)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 13, cx - tw / 2, ty, col, label)
end

-- Bitwig's selector head over the layers: "1 - Layer 1" in orange, up / down at the right. The
-- name is the Index parameter: drag it, click it while a routing button is on (modulation) or
-- while a remote slot learns. Returns the height it takes.
function D.sel_head(tr, c, cg, sf, ls, sact, x, y, w, dl)
  local hh = 20
  local l = sact and ls[sact + 1]
  local g = r.TrackFX_GetFXGUID(tr, sf)
  local modded = (S.mods[g] or {})[0]
  local tw = w - 38
  local mo = math.floor(r.TrackFX_GetParam(tr, sf, 5) + 0.5)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##selhead", tw, hh)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if r.ImGui_IsItemActivated(ctx) then
    if S.learn and S.learn.guid == cg then D.learn_hit(tr, sf, 0) else D.route_hit(tr, sf, 0) end
  end
  if act then
    local mi, mp = F.mt(tr, sf, 0)
    local cur = r.TrackFX_GetParamNormalized(tr, sf, 0)
    D.drag(tr, mi, mp, modded and (F.base_get(tr, mi, mp) or cur) or cur, cur, modded, "Index")
  end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if hov then
    r.ImGui_SetTooltip(ctx, (mo == 0 and "Index: drag up / down (or click a layer)" or "The layer of the last note (Index counts in Manual only)")
      .. (modded and "\n(modulated)" or ""))
  end
  -- (Bitwig: the mode's icon before the name, but none in Manual)
  if mo > 0 then U.mode_icon(dl, mo, x + 8, y + hh / 2, C.accent, 0x000000FF) end
  local t = sact and ((sact + 1) .. " - " .. (l and l.name or "?")) or "-"
  local tx0 = mo > 0 and (x + 19) or (x + 5)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 12, tx0, y + 3, modded and C.mod or C.accent, H.fit(t, tw - (tx0 - x) - 4))
  local function arrow(id, ax, up, k)
    r.ImGui_SetCursorScreenPos(ctx, ax, y + 1)
    local hit = r.ImGui_InvisibleButton(ctx, id, 17, 17)
    local ah = r.ImGui_IsItemHovered(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, ax, y + 1, ax + 17, y + 18, ah and 0x4A4A4AFF or 0x3A3A3AFF, 2)
    local cx, cy = ax + 8.5, y + 9.5
    if up then r.ImGui_DrawList_AddTriangleFilled(dl, cx - 4, cy + 2, cx + 4, cy + 2, cx, cy - 3, 0xE6E6E6FF)
    else r.ImGui_DrawList_AddTriangleFilled(dl, cx - 4, cy - 2, cx + 4, cy - 2, cx, cy + 3, 0xE6E6E6FF) end
    if ah then r.ImGui_SetTooltip(ctx, up and "The layer above" or "The layer below") end
    if hit and #ls > 0 then
      M.sel_choose(tr, c, sf, H.clamp(k, 0, #ls - 1))
      r.Undo_OnStateChangeEx2(0, "Devices: selector layer", 2, -1)
    end
  end
  arrow("##selup", x + w - 37, true, (sact or 0) - 1)
  arrow("##seldn", x + w - 18, false, (sact or 0) + 1)
  return hh + 4
end

-- the gear and its menu: how the selector picks a layer (Bitwig's list), and the keyswitch / CC
local SEL_MODES = {
  { "Manual", "Target layer set by user / modulation / automation" },
  { "Round-robin", "New note triggers the next layer" },
  { "Free-robin", "Round-robin, but skips used voices when possible" },
  { "Free Voice", "New note uses the first free layer" },
  { "Random", "New note randomly selects a layer" },
  { "Random Other", "New note randomly selects a different layer" },
  { "Keyswitches", "Designated notes set the target layer" },
  { "CC", "Designated continuous controller sets target layer" },
  { "Program Change", "PC messages set the target layer" },
}
-- a mode's icon, Bitwig's: Manual a gear, Round-robin a bent arrow, Free-robin / Free Voice a
-- plug, Random / Random Other a die, Keyswitches a keyboard, CC / Program Change an input socket
-- with "CC" / "PC" under it. bg = what it is drawn on (the die's pips, the black keys)
function U.mode_icon(dl, mo, cx, cy, col, bg)
  bg = bg or 0x1A1A1AFF
  if mo == 0 then
    for k = 0, 7 do
      local a = k * math.pi / 4
      r.ImGui_DrawList_AddLine(dl, cx + math.cos(a) * 3.5, cy + math.sin(a) * 3.5,
        cx + math.cos(a) * 6.5, cy + math.sin(a) * 6.5, col, 2.3)
    end
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 4.8, col, 16)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 1.9, bg, 12)
  elseif mo == 1 then
    r.ImGui_DrawList_AddLine(dl, cx - 6, cy - 3, cx + 2, cy - 3, col, 2)
    r.ImGui_DrawList_AddLine(dl, cx + 1.5, cy - 4, cx + 1.5, cy + 1, col, 2)
    r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2.5, cy + 0.5, cx + 5.5, cy + 0.5, cx + 1.5, cy + 6, col)
  elseif mo == 2 or mo == 3 then
    r.ImGui_DrawList_AddLine(dl, cx - 6, cy + 6, cx - 2, cy + 2, col, 1.6)
    r.ImGui_DrawList_AddLine(dl, cx - 3, cy + 3, cx + 2, cy - 2, col, 5)
    r.ImGui_DrawList_AddLine(dl, cx + 1, cy - 4, cx + 4, cy - 7, col, 1.5)
    r.ImGui_DrawList_AddLine(dl, cx + 4, cy - 1, cx + 7, cy - 4, col, 1.5)
  elseif mo == 4 or mo == 5 then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5.5, cy - 5.5, cx + 5.5, cy + 5.5, col, 2)
    local pips = mo == 4 and { { -2.6, -2.6 }, { 2.6, 2.6 }, { 0, 0 } }
      or { { -2.6, -2.6 }, { 2.6, 2.6 }, { -2.6, 2.6 }, { 2.6, -2.6 }, { 0, 0 } }
    for _, d in ipairs(pips) do r.ImGui_DrawList_AddCircleFilled(dl, cx + d[1], cy + d[2], 1.1, bg, 6) end
  elseif mo == 6 then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 6.5, cy - 5, cx + 6.5, cy + 5, col, 1)
    for _, kx in ipairs({ -2.2, 2.2 }) do r.ImGui_DrawList_AddLine(dl, cx + kx, cy - 5, cx + kx, cy + 5, bg, 1) end
    for _, kx in ipairs({ -4.4, 0, 4.4 }) do r.ImGui_DrawList_AddRectFilled(dl, cx + kx - 1, cy - 5, cx + kx + 1, cy + 0.5, bg) end
  else
    r.ImGui_DrawList_AddCircle(dl, cx, cy - 3, 3.6, col, 14, 1.5)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy - 3, 1.2, col, 8)
    r.ImGui_DrawList_AddLine(dl, cx, cy - 7, cx, cy - 9, col, 1.4)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 8, cx - 5, cy + 1.5, col, mo == 7 and "CC" or "PC")
  end
end
function D.sel_mode(tr, sf, cx, top, dl, solo_ok)
  local mo = math.floor(r.TrackFX_GetParam(tr, sf, 5) + 0.5)
  r.ImGui_PushFont(ctx, font, 10)
  local lw = r.ImGui_CalcTextSize(ctx, "Mode")
  r.ImGui_PopFont(ctx)
  r.ImGui_DrawList_AddTextEx(dl, font, 10, cx - lw / 2, top + 1, C.label, "Mode")
  local bw, bh = 40, 22
  local bx, by = cx - bw / 2, top + 18
  r.ImGui_SetCursorScreenPos(ctx, bx, by)
  if r.ImGui_InvisibleButton(ctx, "##selgear", bw, bh) then r.ImGui_OpenPopup(ctx, "##selmodes") end
  local gh = r.ImGui_IsItemHovered(ctx)
  if gh then r.ImGui_SetTooltip(ctx, "Mode: " .. (SEL_MODES[mo + 1] or SEL_MODES[1])[1]) end
  r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + bh, gh and 0x4A4A4AFF or 0x3A3A3AFF, 3)
  U.mode_icon(dl, mo, bx + 14, by + bh / 2, C.text, gh and 0x4A4A4AFF or 0x3A3A3AFF)
  r.ImGui_DrawList_AddTriangleFilled(dl, bx + 28, by + 10, bx + 34, by + 10, bx + 31, by + 13, C.label)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), 0x262626FF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), 0x3C3C3CFF)
  if r.ImGui_BeginPopup(ctx, "##selmodes") then
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    for k, m in ipairs(SEL_MODES) do
      local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
      if r.ImGui_Selectable(ctx, "##sm" .. k, k - 1 == mo, 0, 400, 18) then
        r.TrackFX_SetParam(tr, sf, 5, k - 1)
        r.Undo_OnStateChangeEx2(0, "Devices: selector mode", 2, -1)
      end
      r.ImGui_DrawList_AddTextEx(pdl, font_bold, 13, x0 + 4, y0 + 2, C.text, m[1])
      local nw = r.ImGui_CalcTextSize(ctx, m[1])
      r.ImGui_DrawList_AddText(pdl, x0 + 12 + nw, y0 + 2, C.dim, m[2])
    end
    if solo_ok and r.TrackFX_GetNumParams(tr, sf) > 12 then
      r.ImGui_Separator(ctx)
      local on = r.TrackFX_GetParam(tr, sf, 9) >= 0.5
      if r.ImGui_Checkbox(ctx, "Solo Active Layer##solo", on) then
        r.TrackFX_SetParam(tr, sf, 9, on and 0 or 1)
        r.Undo_OnStateChangeEx2(0, "Devices: solo active layer", 2, -1)
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Layers that are not the chosen one go silent and end their notes at once")
      end
    elseif solo_ok then
      r.ImGui_Separator(ctx)
      U.text_col(C.dim, "Solo Active Layer: save and reopen the project")
    end
    if mo == 6 or mo == 7 then
      r.ImGui_Separator(ctx)
      r.ImGui_SetNextItemWidth(ctx, 160)
      if mo == 6 then
        local v = math.floor(r.TrackFX_GetParam(tr, sf, 7) + 0.5)
        local NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
        local chg, nv = r.ImGui_SliderInt(ctx, "Keyswitch: first note##ks", v, 0, 120,
          NOTE[v % 12 + 1] .. (v // 12 - 1) .. "  (one note per layer, up from here)")
        if chg then r.TrackFX_SetParam(tr, sf, 7, nv) end
      else
        local v = math.floor(r.TrackFX_GetParam(tr, sf, 8) + 0.5)
        local chg, nv = r.ImGui_SliderInt(ctx, "Switch CC##cc", v, 0, 127, "CC %d  (its range shared out over the layers)")
        if chg then r.TrackFX_SetParam(tr, sf, 8, nv) end
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_PopStyleColor(ctx, 2)
end
-- the link: two rings; on = the shown layer follows the one that plays
function D.sel_link(tr, cg, cx, top, dl)
  local on = M.sel_linked(tr, cg)
  r.ImGui_SetCursorScreenPos(ctx, cx - 12, top)
  if r.ImGui_InvisibleButton(ctx, "##sellink", 24, 16) then
    on = not on
    S.slink[cg] = on
    r.GetSetMediaTrackInfo_String(tr, M.sel_link_key(cg), on and "" or "0", true)
    r.MarkProjectDirty(0)
  end
  local hv = r.ImGui_IsItemHovered(ctx)
  if hv then
    r.ImGui_SetTooltip(ctx, on and "Linked: the layer shown follows the one that plays, a click on a layer chooses it"
      or "Not linked: a click on a layer only shows it")
  end
  local col = on and (hv and C.text or C.label) or (hv and C.label or 0x5A5A5AFF)
  local cy = top + 8
  r.ImGui_DrawList_AddRect(dl, cx - 8, cy - 3.5, cx + 1, cy + 3.5, col, 3.5, 0, 1.6)
  r.ImGui_DrawList_AddRect(dl, cx - 1, cy - 3.5, cx + 8, cy + 3.5, col, 3.5, 0, 1.6)
end

-- the right column of a container: items { key, "knob" | "big" | "bar" } from top to bottom, the
-- last two Wet Gain and Mix. When they fit: one column, Mix at the bottom, Wet Gain at half
-- height when there is room. When not: a smaller Mix, and the items flow into more columns
-- (the device grows wider) so they never overlap. Returns the columns and per key
-- { column, centre (a bar's top) from the device's top, radius }.
local COLH = { knob = 48, big = 56, bar = 24, modebtn = 46, icon = 24 }
function D.col_layout(h, items)
  local function place(kind, top)
    if kind == "knob" then return top + 18, 12 end
    if kind == "big" then return top + 22, 14 end
    return top + 4, nil
  end
  local pos, n, need = {}, #items, 0
  for _, it in ipairs(items) do need = need + COLH[it[2]] end
  if need <= h - 10 and n >= 2 then
    local top = 6
    local mid = items[n - 1][1] == "wet"
    for k = 1, n - (mid and 2 or 1) do
      local cy, rad = place(items[k][2], top)
      pos[items[k][1]] = { 1, cy, rad }
      top = top + COLH[items[k][2]]
    end
    local mixtop = h - 4 - COLH.big
    local mcy, mrad = place("big", mixtop)
    pos[items[n][1]] = { 1, mcy, mrad }
    if mid then
      local wtop = math.max(top, math.min(math.floor(h * 0.5) - 18, mixtop - COLH.knob))
      pos[items[n - 1][1]] = { 1, wtop + 18, 12 }
    end
    return 1, pos
  end
  local col, top = 1, 6
  for _, it in ipairs(items) do
    local kind = it[2] == "big" and "knob" or it[2]
    if top + COLH[kind] > h - 4 and top > 6 then col, top = col + 1, 6 end
    local cy, rad = place(kind, top)
    pos[it[1]] = { col, cy, rad }
    top = top + COLH[kind]
  end
  return col, pos
end

-- a container's remote controls pane (as a plug-in's), with its card menus
function D.ct_remote(tr, c, cg, x, y, h, dl, rw)
  if rw <= 0 then return end
  D.pane(dl, x + 1, y + 3, x + RPW - 2, y + h - 3)
  r.ImGui_PushFont(ctx, font, 12)
  local pl, page = D.remote(tr, c, cg, x + 8, y + 9, RPW - 16, dl)
  r.ImGui_PopFont(ctx)
  D.param_menu(tr, c, cg)
  D.card_menus(tr, c, cg, pl, page)
end

-- a knob for parameter p of FX i (a container's Mix): drag = value, or the amount while a
-- modulator's routing button is on (a click routes it); blue when modulated
-- parameter p as a small box with its value (txt), for tight rows: drag up / down, double-click
-- resets, it learns and takes modulation as a knob does; modulated, the text turns blue and a bar
-- under it shows the range
function D.pfield(tr, i, p, id, dl, x, y, w, h, txt, tip, reset, col, align, bg)
  local g = r.TrackFX_GetFXGUID(tr, i)
  local modded = (S.mods[g] or {})[p]
  local mi, mp = F.mt(tr, i, p)
  local oa, op = F.owner(tr, i, p)
  local cur = r.TrackFX_GetParamNormalized(tr, oa, op)
  local base = modded and (F.base_get(tr, mi, mp) or cur) or cur
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, id, w, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local learning = S.learn and (S.learn.guid == g or (S.learn.ct and i >= 0x2000000))
  if r.ImGui_IsItemActivated(ctx) then
    if S.learn and S.learn.guid == g then RC.learned(tr, i, p)
    elseif learning then D.learn_hit(tr, i, p)
    else D.route_hit(tr, i, p) end
  end
  if act and not learning then base, cur = D.drag(tr, mi, mp, base, cur, modded, txt) end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if modded then F.base_set(tr, mi, mp, reset) else r.TrackFX_SetParamNormalized(tr, i, p, reset) end
  end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, (hov or act) and (bg and (bg + 0x10101000) or 0x2C2C2CFF) or bg or 0x1C1C1CFF, 2)
  local lo, hi = D.span(modded, tr, mi, mp, base)
  if lo then
    r.ImGui_DrawList_AddRectFilled(dl, x + 1 + (w - 2) * lo, y + h - 2, x + 1 + (w - 2) * hi, y + h, C.mod)
  end
  local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 11
  local tx = align == "r" and (x + w - tw - 5) or align == "l" and (x + 3) or (x + (w - tw) / 2)
  local light = bg and bg >= 0x60606000
  if light then r.ImGui_DrawList_AddLine(dl, x + 1, y + h + 0.5, x + w - 1, y + h + 0.5, 0x171717FF, 1) end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, tx, y + (h - 11) / 2, modded and C.mod or ((hov and not light) and C.text or col or C.value), txt)
  if hov or act then r.ImGui_SetTooltip(ctx, tip() .. (modded and "\n(modulated)" or "") .. "\nDrag up / down, double-click: off") end
end
function D.pknob(tr, i, p, id, dl, cx, cy, rad, label, tip, reset, off, sty)
  -- (i may be a plug-in inside a container, the selector's Index: its modulation is where F.mt says)
  local g = r.TrackFX_GetFXGUID(tr, i)
  local modded = (S.mods[g] or {})[p]
  local mi, mp = F.mt(tr, i, p)
  local oa, op = F.owner(tr, i, p)
  local cur = r.TrackFX_GetParamNormalized(tr, oa, op)
  local base = modded and (F.base_get(tr, mi, mp) or cur) or cur
  r.ImGui_SetCursorScreenPos(ctx, cx - rad - 3, cy - rad - 3)
  r.ImGui_InvisibleButton(ctx, id, (rad + 3) * 2, (rad + 3) * 2)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local learning = S.learn and (S.learn.guid == g or (S.learn.ct and i >= 0x2000000))
  if r.ImGui_IsItemActivated(ctx) then
    if S.learn and S.learn.guid == g then RC.learned(tr, i, p)
    elseif learning then D.learn_hit(tr, i, p)
    else D.route_hit(tr, i, p) end
  end
  if act and not learning then base, cur = D.drag(tr, mi, mp, base, cur, modded, label) end
  if r.ImGui_IsItemDeactivated(ctx) and S.drag then
    r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
    S.drag = nil
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    if modded then F.base_set(tr, mi, mp, reset) else r.TrackFX_SetParamNormalized(tr, i, p, reset) end
  end
  local lo, hi = D.span(modded, tr, mi, mp, base)
  U.knob(dl, cx, cy, rad, base, cur, modded, hov, lo, hi, sty)
  if hov or act then r.ImGui_SetTooltip(ctx, tip() .. (modded and "\n(modulated)" or "") .. (off and ("\n" .. off) or "")) end
  D.klabel(dl, cx, cy + rad + 4, label, off and C.dim or (modded and C.mod or 0xDADADAFF))
end

-- Mid-Side / Stereo Split, as Bitwig draws them: a brace splitting the input, per channel a key
-- (its colour on top; a click shows its chain), a volume knob with its dB and a meter, a brace
-- joining them again; S over the first and under the second.
local BAND_COL = { 0xE0262EFF, 0xE8C547FF, 0x3F8FD9FF }        -- Bitwig's low, mid, high
-- a dB knob as Bitwig shows it: 0 dB at the top, the cut below it, the boost above
local function db_view(lo_db, hi_db)
  return function(nv)
    local db = lo_db + nv * (hi_db - lo_db)
    if db <= 0 then return 0.5 * (db - lo_db) / -lo_db end
    return 0.5 + 0.5 * db / hi_db
  end
end
local K_VOL = { org = 0.5, light = true, tick = true, view = db_view(-60, 12) }   -- a band / channel volume
local K_WET = { org = 0.5, tick = true, view = db_view(-60, 24) }                  -- Wet Gain
function D.split_cols(ck)
  if ck == "midside" then return { C.accent, 0x2FB3A6FF } end
  if ck == "mb2" then return { BAND_COL[1], BAND_COL[3] } end
  if ck == "mb3" then return BAND_COL end
  return { 0xE6E6E6FF, 0xE0262EFF }
end
function D.split_body(tr, c, cg, ck, ls, bx, y, h, dl)
  D.pane(dl, bx + 2, y + 3, bx + SPLITW - 2, y + h - 3)
  local cols = D.split_cols(ck)
  local mid = y + h / 2
  local sp = H.clamp((h - 70) / 4, 16, 26)
  local cys = { mid - sp, mid + sp }
  -- the braces: a nub at the middle, out to both channels
  local function brace(px, dir)                   -- a round curly brace (Bitwig's)
    for _, s2 in ipairs({ -1, 1 }) do
      local cy = cys[s2 < 0 and 1 or 2]
      r.ImGui_DrawList_PathLineTo(dl, px + 7 * dir, cy)
      r.ImGui_DrawList_PathBezierCubicCurveTo(dl, px + 2 * dir, cy, px, cy - 2 * s2, px, cy - 7 * s2, 8)
      r.ImGui_DrawList_PathLineTo(dl, px, mid + 7 * s2)
      r.ImGui_DrawList_PathBezierCubicCurveTo(dl, px, mid + 2 * s2, px - 3 * dir, mid, px - 5 * dir, mid, 8)
      r.ImGui_DrawList_PathStroke(dl, 0x6A6A6AFF, 0, 1.3)
    end
  end
  brace(bx + 12, 1)
  brace(bx + SPLITW - 12, -1)
  for k = 1, 2 do
    local l, cy = ls[k], cys[k]
    if l then
      local m = l.mix
      local sel = S.lsel[cg] == k - 1
      -- the channel's key
      local kx0, kx1 = bx + 20, bx + 66
      r.ImGui_SetCursorScreenPos(ctx, kx0, cy - 15)
      if r.ImGui_InvisibleButton(ctx, "##skey" .. k, kx1 - kx0, 30) then S.lsel[cg], S.lopen[cg] = k - 1, k - 1 end
      local kh = r.ImGui_IsItemHovered(ctx)
      if kh then r.ImGui_SetTooltip(ctx, l.name .. ": click to show its chain") end
      r.ImGui_DrawList_AddRectFilled(dl, kx0, cy - 15, kx1, cy + 15, kh and 0x1E1E1EFF or 0x141414FF, 3)
      r.ImGui_DrawList_AddRect(dl, kx0, cy - 15, kx1, cy + 15, sel and 0x8A8A8AFF or 0x3A3A3AFF, 3, 0, 1)
      r.ImGui_DrawList_AddRectFilled(dl, kx0 + 6, cy - 11, kx1 - 6, cy - 9, cols[k])
      r.ImGui_DrawList_AddRectFilled(dl, kx1 - 8, cy - 11, kx1 - 6, cy - 7, cols[k])
      r.ImGui_DrawList_AddRectFilled(dl, kx0 + 6, cy - 11, kx0 + 8, cy - 7, cols[k])
      local tw = r.ImGui_CalcTextSize(ctx, l.name)
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, (kx0 + kx1) / 2 - tw * 10 / 22, cy - 2, C.text, l.name)
      if m then
        local pv = F.param_index_c(tr, m, "Volume (dB)")
        local ps = F.param_index_c(tr, m, "Solo")
        local pk = F.param_index_c(tr, m, "Peak")
        local kx = bx + 90
        -- the volume knob, its dB above (the first) or under (the second)
        if pv then
          D.pknob(tr, m, pv, "##svol" .. k, dl, kx, cy, 13, "", function()
            local db = r.TrackFX_GetParam(tr, m, pv)
            return l.name .. (db <= -59.9 and " volume -inf dB" or (" volume %.1f dB"):format(db))
          end, 60 / 72, nil, K_VOL)
          local db = r.TrackFX_GetParam(tr, m, pv)
          local t = db <= -59.9 and "-inf dB" or ("%.1f dB"):format(db)
          local w2 = r.ImGui_CalcTextSize(ctx, t)
          r.ImGui_DrawList_AddText(dl, kx - w2 / 2, k == 1 and (cy - 35) or (cy + 20), C.label, t)
        end
        -- the meter
        local mx = bx + 108
        r.ImGui_DrawList_AddRectFilled(dl, mx, cy - 15, mx + 9, cy + 15, 0x0A0A0AFF, 2)
        r.ImGui_DrawList_AddRect(dl, mx, cy - 15, mx + 9, cy + 15, 0x3A3A3AFF, 2, 0, 1)
        if pk then
          local p = r.TrackFX_GetParam(tr, m, pk)
          local lv = p > 0.00001 and H.clamp((20 * math.log(p, 10) + 60) / 66, 0, 1) or 0
          if lv > 0 then r.ImGui_DrawList_AddRectFilled(dl, mx + 2, cy + 13 - 26 * lv, mx + 7, cy + 13, C.accent) end
        end
        -- S: over the first, under the second
        if ps then
          local solo = r.TrackFX_GetParam(tr, m, ps) >= 0.5
          local sx, sy = kx - 7, k == 1 and (cy - 53) or (cy + 38)
          r.ImGui_SetCursorScreenPos(ctx, sx, sy)
          if r.ImGui_InvisibleButton(ctx, "##ssolo" .. k, 14, 13) then
            r.TrackFX_SetParam(tr, m, ps, solo and 0 or 1)
            M.layer_gates(tr, c)
            r.Undo_OnStateChangeEx2(0, "Devices: solo " .. l.name, 2, -1)
          end
          local shv = r.ImGui_IsItemHovered(ctx)
          if shv then r.ImGui_SetTooltip(ctx, "Solo " .. l.name) end
          r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + 14, sy + 13, solo and 0xE8CF3AFF or (shv and 0x3A3A3AFF or 0x2A2A2AFF), 2)
          local sw = r.ImGui_CalcTextSize(ctx, "S")
          r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, sx + 7 - sw * 10 / 26, sy + 1, solo and 0x141414FF or C.dim, "S")
        end
      end
    end
  end
end

-- Bitwig's mark above a container's open chain (in the margin): a bar in its colour with its ends
-- bent down; an empty chain (only its blue "+") gets just a small square above that "+"
function D.chain_bar(dl, fx0, cx, y, col, empty)
  if empty then
    local mx = fx0 + GAP / 2
    r.ImGui_DrawList_AddRectFilled(dl, mx - 3, y - 7, mx + 3, y - 1, col, 1)
    return
  end
  local by = y - 5
  r.ImGui_DrawList_AddRectFilled(dl, fx0 + 2, by, cx, by + 3, col)
  r.ImGui_DrawList_AddRectFilled(dl, fx0 + 2, by, fx0 + 4, y - 1, col)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 2, by, cx, y - 1, col)
end

-- Multiband FX-2 / FX-3, as Bitwig draws them. A band's key (its colour on top; a click shows
-- its chain), its volume knob with S (and M on FX-3); FX-2: the crossover as a value field;
-- FX-3: a frequency view with the two crossovers as lines with handles (the yellow one moves
-- both) over the bands' response curves (Linkwitz-Riley, with each band's volume), the values
-- under it. Then Mix (the container's Wet).
function D.mb_body(tr, c, cg, ck, ls, bx, y, h, dl)
  -- FX-2 (Bitwig's): one pane round it all. FX-3: no pane round it all; each band key a dark box,
  -- the knobs on the device's body, the view with Crossovers and Mix in one near-black pane
  if ck ~= "mb3" then D.pane(dl, bx + 2, y + 3, bx + MB2W - 2, y + h - 3) end
  local three = ck == "mb3"
  local W = three and MB3W or MB2W
  local cols = D.split_cols(ck)
  local s1 = ls[1] and ls[1].sin
  local function pidx(q) return s1 and F.param_index_c(tr, s1, "Freq " .. q) end
  local function hz(q)
    local p = pidx(q)
    return p and (20 + 19980 * F.played(tr, s1, p)) or (q == 1 and 1000 or 5000)   -- (as it plays)
  end
  local function set_hz(q, f)
    if three and q == 1 then f = math.min(f, hz(2) * 0.95) end
    if three and q == 2 then f = math.max(f, hz(1) * 1.05) end
    f = H.clamp(f, 20, 20000)
    for k, l in ipairs(ls) do
      local p = l.sin and F.param_index_c(tr, l.sin, "Freq " .. q)
      -- (the first band's through its owner: mapped and modulated it snaps back when set directly;
      -- the others follow it)
      if p and k == 1 then F.set_norm(tr, l.sin, p, (f - 20) / 19980)
      elseif p then r.TrackFX_SetParamNormalized(tr, l.sin, p, (f - 20) / 19980) end
    end
  end
  local function fmt(f) return f >= 1000 and ("%.2f kHz"):format(f / 1000) or ("%d Hz"):format(math.floor(f + 0.5)) end
  -- routing on: a click on a crossover modulates it (the first band's, which the others follow),
  -- the drag after it sets the amount; true while that goes on
  local function xroute(id, q)
    local p = pidx(q)
    if not p or not s1 or not F.param_index_c(tr, s1, "Link Slot") then return false end
    if r.ImGui_IsItemActivated(ctx) and (S.route or S.route_src) then
      if S.learn then D.learn_hit(tr, s1, p) elseif D.route_hit(tr, s1, p) then S.mbroute = id end
    end
    if S.mbroute ~= id then return false end
    if r.ImGui_IsItemActive(ctx) then
      -- the amount in octaves around the crossover (the slider runs in plain Hz, so a plain amount
      -- would be thousands of Hz a pixel at 71 Hz): 40 px an octave, Shift fine, up to 4 octaves
      local oi, op = F.owner(tr, s1, p)
      if (F.cfg(tr, oi, op, "plink.active") or 0) ~= 0 then
        local base = 20 + 19980 * (F.base_get(tr, oi, op) or F.played(tr, s1, p))
        local sc = F.cfg(tr, oi, op, "plink.scale") or 0
        local oct = (sc < 0 and -1 or 1) * math.log(1 + math.abs(sc) * 19980 / (2 * base)) / math.log(2)
        local _, ddy = r.ImGui_GetMouseDelta(ctx)
        if ddy and ddy ~= 0 then
          oct = H.clamp(oct - ddy / 40 * (H.mods() and 0.1 or 1), -4, 4)
          sc = (oct < 0 and -1 or 1) * 2 * base * (2 ^ math.abs(oct) - 1) / 19980
          F.set(tr, oi, op, "plink.scale", H.clamp(sc, -2, 2))
          S.drag = "crossover modulation amount"
        end
        r.ImGui_SetTooltip(ctx, ("Modulation %s%.2f octaves around %s\nDrag up / down (Shift: fine)")
          :format(oct < 0 and "-" or "+", math.abs(oct), fmt(base)))
      end
    else
      S.mbroute = nil
    end
    return true
  end
  local function lg(f) return math.log(math.max(20, f) / 20) / math.log(1000) end
  -- the band keys
  local n = three and 3 or 2
  local kw = (W - 12 - (n - 1) * 4) / n
  for k = 1, n do
    local l = ls[k]
    if l then
      local kx0 = bx + 6 + (k - 1) * (kw + 4)
      local sel = S.lsel[cg] == k - 1
      r.ImGui_SetCursorScreenPos(ctx, kx0, y + 6)
      if r.ImGui_InvisibleButton(ctx, "##mbkey" .. k, kw, 24) then S.lsel[cg], S.lopen[cg] = k - 1, k - 1 end
      local kh = r.ImGui_IsItemHovered(ctx)
      if kh then r.ImGui_SetTooltip(ctx, l.name .. ": click to show its chain") end
      if ck == "mb3" then
        r.ImGui_DrawList_AddRectFilled(dl, kx0, y + 6, kx0 + kw, y + 30, kh and 0x1A1A1AFF or 0x131313FF, 3)
        r.ImGui_DrawList_AddRect(dl, kx0, y + 6, kx0 + kw, y + 30, sel and 0x7A7A7AFF or 0x0A0A0AFF, 3, 0, 1)
      else
        r.ImGui_DrawList_AddRectFilled(dl, kx0, y + 6, kx0 + kw, y + 30, kh and 0x1E1E1EFF or 0x141414FF, 3)
        r.ImGui_DrawList_AddRect(dl, kx0, y + 6, kx0 + kw, y + 30, sel and 0x8A8A8AFF or 0x333333FF, 3, 0, 1)
      end
      r.ImGui_DrawList_AddRectFilled(dl, kx0 + 5, y + 9, kx0 + kw - 5, y + 11, cols[k])
      r.ImGui_DrawList_AddRectFilled(dl, kx0 + 5, y + 9, kx0 + 7, y + 13, cols[k])
      r.ImGui_DrawList_AddRectFilled(dl, kx0 + kw - 7, y + 9, kx0 + kw - 5, y + 13, cols[k])
      local tw = r.ImGui_CalcTextSize(ctx, l.name)
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, kx0 + kw / 2 - tw * 10 / 22, y + 14, C.text, H.fit(l.name, kw - 4))
    end
  end
  -- a small S / M key on a band's mixer
  local function smkey(id, txt, l, pname, sx, sy, on_col, boxed)
    local p = l.mix and F.param_index_c(tr, l.mix, pname)
    if not p then return end
    local on = r.TrackFX_GetParam(tr, l.mix, p) >= 0.5
    r.ImGui_SetCursorScreenPos(ctx, sx, sy)
    if r.ImGui_InvisibleButton(ctx, id, 13, 12) then
      r.TrackFX_SetParam(tr, l.mix, p, on and 0 or 1)
      if pname == "Solo" then M.layer_gates(tr, c) end
      r.Undo_OnStateChangeEx2(0, "Devices: " .. pname:lower() .. " " .. l.name, 2, -1)
    end
    local hv = r.ImGui_IsItemHovered(ctx)
    if hv then r.ImGui_SetTooltip(ctx, pname .. " " .. l.name) end
    if on or hv or boxed then
      r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + 13, sy + 12, on and on_col or (hv and 0x3A3A3AFF or 0x262626FF), 2)
    end
    local tw = r.ImGui_CalcTextSize(ctx, txt)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, sx + 6.5 - tw * 10 / 26, sy + 1, on and 0x141414FF or 0x9A9A9AFF, txt)
  end
  local function volknob(id, l, kx, ky, rad, label)
    local pv = l.mix and F.param_index_c(tr, l.mix, "Volume (dB)")
    if not pv then return end
    D.pknob(tr, l.mix, pv, id, dl, kx, ky, rad, label or "", function()
      local db = r.TrackFX_GetParam(tr, l.mix, pv)
      return l.name .. (db <= -59.9 and " -inf dB" or (" %.1f dB"):format(db))
    end, 60 / 72, nil, K_VOL)
  end
  local xp = F.param_index_c(tr, c, "Wet")
  if not three then
    -- FX-2: S over each knob, the knobs named by their band, the crossover field, Mix
    for k = 1, 2 do
      local l = ls[k]
      if l then
        local kx = bx + 6 + (k - 1) * (kw + 4) + kw / 2
        smkey("##mbs" .. k, "S", l, "Solo", kx - 6, y + 38, 0xE8CF3AFF, true)
        volknob("##mbv" .. k, l, kx, y + 70, 12, l.name)
      end
    end
    local fy = y + 102
    local fx0, fx1 = bx + 6, bx + W - 6
    r.ImGui_SetCursorScreenPos(ctx, fx0, fy)
    r.ImGui_InvisibleButton(ctx, "##mbx1", fx1 - fx0, 20)
    local fh, fa = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if xroute("##mbx1", 1) then fa = false end
    if fa then
      local dx, dy = r.ImGui_GetMouseDelta(ctx)
      local d = (dx - dy) / 300 * (H.mods() and 0.1 or 1)
      if d ~= 0 then set_hz(1, 20 * 1000 ^ H.clamp(lg(hz(1)) + d, 0, 1)) end
    end
    if r.ImGui_IsItemDeactivated(ctx) then r.Undo_OnStateChangeEx2(0, "Devices: crossover", 2, -1) end
    if fh and r.ImGui_IsMouseDoubleClicked(ctx, 0) then set_hz(1, 1000) end
    if fh or fa then r.ImGui_SetTooltip(ctx, "Crossover " .. fmt(hz(1)) .. "\nDrag: frequency, double-click: 1 kHz") end
    r.ImGui_DrawList_AddRectFilled(dl, fx0, fy, fx1, fy + 20, 0x0E0E0EFF, 2)
    r.ImGui_DrawList_AddRect(dl, fx0, fy, fx1, fy + 20, fh and 0x5A5A5AFF or 0x3A3A3AFF, 2, 0, 1)
    r.ImGui_DrawList_AddRectFilled(dl, fx0 + 3, fy + 3 + 14 * (1 - lg(hz(1))), fx0 + 6, fy + 17, C.accent)
    local t = fmt(hz(1))
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, fx1 - 6 - tw, fy + 3, C.accent, t)
    if xp then
      D.pknob(tr, c, xp, "##mix", dl, bx + W / 2, y + h - 40, 14, "Mix", function()
        return ("Mix %d %%"):format(math.floor(r.TrackFX_GetParamNormalized(tr, c, xp) * 100 + 0.5))
      end, 1, nil, { light = true })
    end
    return
  end
  -- FX-3: a small knob per band with S over M beside it
  for k = 1, 3 do
    local l = ls[k]
    if l then
      local kx = bx + 6 + (k - 1) * (kw + 4) + kw / 2 - 8
      volknob("##mbv" .. k, l, kx, y + 46, 9)
      smkey("##mbs" .. k, "S", l, "Solo", kx + 14, y + 34, 0xE8CF3AFF)
      smkey("##mbm" .. k, "M", l, "Mute", kx + 14, y + 48, C.accent)
    end
  end
  -- the frequency view
  local vx0, vx1, vy0, vy1 = bx + 6, bx + W - 6, y + 64, y + h - 52
  if vy1 - vy0 > 30 then
    r.ImGui_DrawList_AddRectFilled(dl, bx + 3, vy0 - 2, bx + W - 3, y + h - 3, 0x040404FF, 3)   -- (the pane)
    local function fx(f) return vx0 + (vx1 - vx0) * lg(f) end
    for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
      r.ImGui_DrawList_AddLine(dl, fx(f), vy0, fx(f), vy1, 0x2A2A2AFF, 1)
    end
    for k = 1, 3 do
      local gy = vy0 + (vy1 - vy0) * k / 4
      r.ImGui_DrawList_AddLine(dl, vx0, gy, vx1, gy, 0x242424FF, 1)
    end
    -- the input's spectrum, measured by the first band's split (which still has all of it); a
    -- split from before the Spec Slot can't: REAPER loads the new one when the project is opened again
    local sp = s1 and F.param_index_c(tr, s1, "Spec Slot")
    if sp then
      local slot = M.eq_slot(tr, s1, r.TrackFX_GetFXGUID(tr, s1), sp)
      for k = 2, #ls do                           -- (only the first band measures)
        local o = ls[k].sin and F.param_index_c(tr, ls[k].sin, "Spec Slot")
        if o and r.TrackFX_GetParam(tr, ls[k].sin, o) >= 0.5 then r.TrackFX_SetParam(tr, ls[k].sin, o, 0) end
      end
      D.spectrum(dl, cg, slot, vx0, vx1, vy0, vy1)
    elseif s1 then                                -- (said in the view itself: the log is not seen)
      r.ImGui_DrawList_AddTextEx(dl, font, 10, vx0 + 4, vy1 - 14, 0x7A7A7AFF, "Spectrum: save and reopen the project")
    end
    for _, e in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      r.ImGui_DrawList_AddText(dl, fx(e[1]) + 3, vy0 + 2, 0x6A6A6AFF, e[2])
    end
    -- the bands' response: LR4 low / band / high, with each band's volume (0 dB at a quarter down)
    local f1, f2 = hz(1), hz(2)
    -- a band's volume: as set (played = false: the base a drag starts from) or as it plays (a
    -- modulated volume moves the band's curve and its handle, as in Bitwig)
    local function db_of(l, played)
      local pv = l and l.mix and F.param_index_c(tr, l.mix, "Volume (dB)")
      local pm = l and l.mix and F.param_index_c(tr, l.mix, "Mute")
      if pm and r.TrackFX_GetParam(tr, l.mix, pm) >= 0.5 then return -99 end
      if not pv then return 0 end
      return (played and F.played(tr, l.mix, pv) or F.get_norm(tr, l.mix, pv)) * 72 - 60
    end
    local vol = { db_of(ls[1], true), db_of(ls[2], true), db_of(ls[3], true) }
    local vreal = { db_of(ls[1]), db_of(ls[2]), db_of(ls[3]) }   -- (as set: what a drag compares with)
    local ov = S.mbov                             -- a handle being dragged: its band as the mouse has it
    if ov and ov.cg == cg then vol[ov.bk] = ov.db end
    local function yof(g)                         -- linear gain -> y (0 dB at 1/4, -36 dB at the bottom)
      local db = g > 0.000001 and 20 * math.log(g, 10) or -99
      local t = H.clamp((12 - db) / 48, 0, 1)
      return vy0 + (vy1 - vy0) * t
    end
    local steps = 48
    for k = 1, 3 do
      local gain = vol[k] <= -59.9 and 0 or 10 ^ (vol[k] / 20)
      for st = 0, steps do
        local f = 20 * 1000 ^ (st / steps)
        local a, b = (f / f1) ^ 4, (f / f2) ^ 4
        local lp1, hp1 = 1 / (1 + a), a / (1 + a)
        local lp2, hp2 = 1 / (1 + b), b / (1 + b)
        local m = (k == 1 and lp1) or (k == 2 and hp1 * lp2) or (hp1 * hp2)
        r.ImGui_DrawList_PathLineTo(dl, fx(f), yof(m * gain))
      end
      r.ImGui_DrawList_PathStroke(dl, cols[k], 0, 1.4)
    end
    -- the handles (Bitwig's): sideways = frequency (red: the low crossover, blue: the high one,
    -- yellow: both, the mid band), up / down = that band's volume (red low, yellow mid, blue high)
    local function set_db(l, db)
      local pv = l and l.mix and F.param_index_c(tr, l.mix, "Volume (dB)")
      if not pv then return end
      F.set_norm(tr, l.mix, pv, H.clamp((db + 60) / 72, 0, 1))
    end
    local function handle(id, q, hx, col, both, bk)
      local l = ls[bk]
      local db = H.clamp(vol[bk] or 0, -60, 12)
      local hy = H.clamp(yof(db <= -59.9 and 0 or 10 ^ (db / 20)), vy0 + 6, vy1 - 6)
      r.ImGui_SetCursorScreenPos(ctx, hx - 7, hy - 7)
      r.ImGui_InvisibleButton(ctx, id, 14, 14)
      local hh, ha = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
      if not both and xroute(id, q) then ha = false end
      -- the handle stays under the mouse: where it is taken, the offset is kept; frequency and
      -- volume come from where it is, not from summed steps (which drifted away from the mouse)
      if r.ImGui_IsItemActivated(ctx) then
        local mx, my = r.ImGui_GetMousePos(ctx)
        S.mbgrab = { id = id, ox = mx - hx, oy = my - hy }
      end
      local gr = S.mbgrab
      if ha and gr and gr.id == id then
        local mx, my = r.ImGui_GetMousePos(ctx)
        local tx, ty = mx - gr.ox, my - gr.oy
        local t = H.clamp((tx - vx0) / (vx1 - vx0), 0, 1)
        if both then
          local d = t - (lg(hz(1)) + lg(hz(2))) / 2
          local a1, a2 = lg(hz(1)) + d, lg(hz(2)) + d
          if math.abs(d) > 0.0005 and a1 >= 0 and a2 <= 1 then
            if d > 0 then set_hz(2, 20 * 1000 ^ a2); set_hz(1, 20 * 1000 ^ a1)
            else set_hz(1, 20 * 1000 ^ a1); set_hz(2, 20 * 1000 ^ a2) end
          end
        elseif math.abs(t - lg(hz(q))) > 0.0005 then
          set_hz(q, 20 * 1000 ^ t)
        end
        if l then
          local nd = H.clamp(12 - 48 * (ty - vy0) / (vy1 - vy0), -60, 12)
          if math.abs(nd - (vreal[bk] or 0)) > 0.04 then set_db(l, nd) end
          S.mbov = { cg = cg, bk = bk, db = nd }
        end
        hx, hy = H.clamp(tx, vx0, vx1), H.clamp(ty, vy0 + 6, vy1 - 6)   -- drawn where the mouse holds it
      end
      if r.ImGui_IsItemDeactivated(ctx) then
        S.mbgrab, S.mbov = nil, nil
        r.Undo_OnStateChangeEx2(0, "Devices: multiband", 2, -1)
      end
      if hh and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
        if not both then set_hz(q, q == 1 and 200 or 2000) end
        set_db(l, 0)
      end
      if S.mbroute == id then                                       -- (the amount, said by xroute)
      elseif hh and (S.route or S.route_src) and not both then      -- routing: what a click does here
        local linked = s1 and F.param_index_c(tr, s1, "Link Slot")
        r.ImGui_SetTooltip(ctx, linked and ("Click: modulate this crossover (" .. fmt(hz(q)) .. "), then drag up / down for the amount")
          or "To modulate the crossovers: save the project and open it again (the band splits are from before)")
      elseif hh or ha then
        local vt = (db <= -59.9 and "-inf" or ("%.1f"):format(db)) .. " dB"
        r.ImGui_SetTooltip(ctx, (both and ("Mid band " .. vt .. ",  " .. fmt(hz(1)) .. " - " .. fmt(hz(2)))
          or ((q == 1 and "Low band " or "High band ") .. vt .. ",  crossover " .. fmt(hz(q))))
          .. "\nDrag sideways: frequency" .. (both and " (both)" or "") .. ", up / down: volume\nDouble-click: default")
      end
      r.ImGui_DrawList_AddCircleFilled(dl, hx, hy, (hh or ha) and 6 or 5, col, 14)
      if both then
        r.ImGui_DrawList_AddLine(dl, hx - 2.5, hy, hx + 2.5, hy, 0x141414FF, 1.2)
        r.ImGui_DrawList_AddLine(dl, hx, hy - 2.5, hx, hy + 2.5, 0x141414FF, 1.2)
      else
        r.ImGui_DrawList_AddLine(dl, hx - 2.5, hy, hx + 2.5, hy, 0xF0F0F0FF, 1.4)
      end
    end
    local x1, x2 = fx(f1), fx(f2)
    r.ImGui_DrawList_AddLine(dl, x1, vy0, x1, vy1, cols[1], 1.5)
    r.ImGui_DrawList_AddLine(dl, x2, vy0, x2, vy1, cols[3], 1.5)
    handle("##mbx1", 1, x1, cols[1], false, 1)
    handle("##mbx2", 2, x2, cols[3], false, 3)
    handle("##mbxm", 0, (x1 + x2) / 2, cols[2], true, 2)
  end
  -- under the view: "Crossovers" and their values; Mix at the right
  local ty = y + h - 46
  local ct = "Crossovers"
  local cw = r.ImGui_CalcTextSize(ctx, ct)
  r.ImGui_DrawList_AddText(dl, bx + (W - 44) / 2 - cw / 2, ty, C.label, ct)
  local t1, t2 = fmt(hz(1)), fmt(hz(2))
  local w1, w2 = r.ImGui_CalcTextSize(ctx, t1), r.ImGui_CalcTextSize(ctx, t2)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, bx + (W - 44) * 0.27 - w1 / 2, ty + 16, cols[1], t1)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, bx + (W - 44) * 0.73 - w2 / 2, ty + 16, cols[3], t2)
  if xp then
    D.pknob(tr, c, xp, "##mix", dl, bx + W - 24, y + h - 32, 12, "Mix", function()
      return ("Mix %d %%"):format(math.floor(r.TrackFX_GetParamNormalized(tr, c, xp) * 100 + 0.5))
    end, 1)
  end
end

-- the FX Layer device, as Bitwig draws it: its strip, the layer list with "+" under it, a column
-- with Wet Gain and Mix; the selected layer's chain follows it inline under a line in its colour
-- Drum Machine's body: the scroll strip (all 128 notes, the 16 on show lit, a mark where a pad
-- has a chain), 4 x 4 pads (the lowest note at the bottom left, as Bitwig), the selected pad's
-- mixer at the right. Click a pad: select it (its chain shows after the box); an empty one opens
-- the plug-in list. Right-click: sample, preview, choke group, rename, delete.
local PADW, PADG, DSW = 50, 2, 62
local DRUMW = 4 + 10 + 4 + 4 * PADW + 3 * PADG + 6 + DSW + 4
local DRUM_SEL = 0x35C2B0FF                     -- (Bitwig's blue-green edge round the selected pad)
function D.pad_name(l, note)
  if not l then return H.note(note) end
  return l.name:match("^Layer %d+$") and H.note(note) or l.name
end
function D.drum_sel(tr, cg, ls)
  local p = M.pads(tr, ls)[S.dsel[cg] or 36]
  return p and p.k or nil
end
-- a small key (S, M, the preview triangle): on = filled in oncol
function D.dkey(id, txt, on, x, y, w, h, oncol, tip, dl)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, id, w, h)
  local hit = r.ImGui_IsItemActivated(ctx)
  local hov = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, on and oncol or (hov and 0x3E3E3EFF or 0x2C2C2CFF), 2)
  if txt == ">" then
    local cx, cy = x + w / 2, y + h / 2
    r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2.5, cy - 3.5, cx - 2.5, cy + 3.5, cx + 3.5, cy, hov and 0xFFFFFFFF or 0xC8C8C8FF)
  else
    local tw, th = r.ImGui_CalcTextSize(ctx, txt)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, x + (w - tw * 10 / 11) / 2, y + (h - 11) / 2, on and 0x141414FF or 0xE6E6E6FF, txt)
  end
  if hov then r.ImGui_SetTooltip(ctx, tip) end
  return hit
end
function D.pad_solo(tr, c, m, ps)
  r.TrackFX_SetParam(tr, m, ps, r.TrackFX_GetParam(tr, m, ps) >= 0.5 and 0 or 1)
  M.layer_gates(tr, c)
  r.Undo_OnStateChangeEx2(0, "Devices: pad solo", 2, -1)
end
function D.pad_mute(tr, m, pm)
  r.TrackFX_SetParam(tr, m, pm, r.TrackFX_GetParam(tr, m, pm) >= 0.5 and 0 or 1)
  r.Undo_OnStateChangeEx2(0, "Devices: pad mute", 2, -1)
end
function D.pad(tr, c, cg, note, p, x, y, ph, sel, dl)
  local l = p and p.l
  local m = l and l.mix
  local pm = m and F.param_index_c(tr, m, "Mute")
  local ps = m and F.param_index_c(tr, m, "Solo")
  local muted = pm and r.TrackFX_GetParam(tr, m, pm) >= 0.5
  local solo = ps and r.TrackFX_GetParam(tr, m, ps) >= 0.5
  local keys = l and ph >= 34
  local bh = keys and (ph - 15) or ph
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, "##pad" .. note, PADW, math.max(1, bh)) then
    S.dsel[cg] = note
    if not l then M.browse(tr, { kind = "pad", cg = cg, note = note }, { inst = true }) end
  end
  if l and not S.pdrag and r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, 0, 6) == true then
    S.pdrag = { cg = cg, note = note, name = D.pad_name(l, note) }
  end
  local dropped, dhov = H.accept_files()
  local pd = S.pdrag
  if pd and pd.cg == cg then
    local mx, my = r.ImGui_GetMousePos(ctx)
    if mx >= x and mx < x + PADW and my >= y and my < y + ph then
      S.pdrop = note
      if note ~= pd.note then dhov = true end
    end
  end
  if dropped then H.later(function() M.pad_files(tr, cg, note, dropped) end) end
  S.padrects[#S.padrects + 1] = { x, y, x + PADW, y + ph, cg, note }
  dhov = dhov or (S.xpad and S.xpad[5] == cg and S.xpad[6] == note) or S.fxkey == ("pad:" .. cg .. ":" .. note)
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov and l and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    S.pren = { addr = l.addr, buf = D.pad_name(l, note) }
    S.pren_open = true
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
    S.dsel[cg], S.dmenu = note, note
    r.ImGui_OpenPopup(ctx, "##padmenu")
  end
  if hov then
    local ck = ""
    if l and S.dpads then
      local cuts, by = M.choke_lists(tr, S.dpads, note)
      local function names(t)
        local o = {}
        for _, n in ipairs(t) do o[#o + 1] = D.pad_name(S.dpads[n].l, n) end
        return table.concat(o, ", ")
      end
      if #cuts > 0 then ck = ck .. "\nCuts: " .. names(cuts) end
      if #by > 0 then ck = ck .. "\nCut by: " .. names(by) end
    end
    r.ImGui_SetTooltip(ctx, (l and (D.pad_name(l, note) .. "  (" .. H.note(note) .. ")" .. ck) or H.note(note))
      .. (l and "\nClick: show its chain, double-click: rename, right-click: menu\nDrag onto another pad: move (Ctrl: copy)"
        or "\nClick: add a plug-in, right-click: load a sample") .. "\nDrop samples or plug-ins here")
  end
  local bg = l and (sel and 0x3C3C3CFF or (hov and 0x353535FF or 0x2C2C2CFF))
    or (sel and 0x262626FF or (hov and 0x1E1E1EFF or 0x161616FF))
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + PADW, y + ph, bg, 2)
  local pcol = p and p.col
  if pcol then                                   -- (its colour: a tint, and a stripe on the left)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + PADW, y + ph, (pcol & 0xFFFFFF00) | (sel and 0x40 or 0x2C), 2)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + 3, y + ph, pcol, 2, r.ImGui_DrawFlags_RoundCornersLeft())
  end
  local hv = l and l.sin and r.TrackFX_GetParam(tr, l.sin, 3) or 0
  if hv > 0.02 then                              -- a note on this pad: its top lights up
    local a = math.floor(H.clamp(hv, 0, 1) * 255)
    r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 1, x + PADW - 1, y + 4, (0xF2C94C00 | a), 1)
  end
  if l then
    r.ImGui_DrawList_AddTextEx(dl, sel and font_bold or font, 11, x + (pcol and 6 or 4), y + 4, muted and C.dim or C.text,
      H.fit(D.pad_name(l, note), PADW - (pcol and 10 or 8)))
    if bh >= 30 then r.ImGui_DrawList_AddTextEx(dl, font, 10, x + 4, y + bh - 13, 0x7A7A7AFF, H.note(note)) end
  else
    local t = H.note(note)
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddTextEx(dl, font, 11, x + (PADW - tw) / 2, y + (ph - 12) / 2, 0x5A5A5AFF, t)
  end
  if keys then
    local kw, ky = (PADW - 8) / 3, y + ph - 14
    if D.dkey("##pp" .. note, ">", false, x + 2, ky, kw, 12, C.text, "Play this pad", dl) then
      M.rec_pad(tr, note)
      r.TrackFX_SetParam(tr, l.sin, 4, 100)
    end
    if ps and D.dkey("##ps" .. note, "S", solo, x + 4 + kw, ky, kw, 12, 0xE8CF3AFF, "Solo this pad", dl) then
      D.pad_solo(tr, c, m, ps)
    end
    if pm and D.dkey("##pm" .. note, "M", muted, x + 6 + 2 * kw, ky, kw, 12, C.accent, "Mute this pad", dl) then
      D.pad_mute(tr, m, pm)
    end
  end
  if S.dchoke and S.dchoke.cg == cg and S.dchoke[note] then             -- (the pad under the mouse cuts this one: a cross)
    local cx2, cy2 = x + PADW - 7, y + 7
    r.ImGui_DrawList_AddLine(dl, cx2 - 3, cy2 - 3, cx2 + 3, cy2 + 3, 0xE8404AFF, 1.5)
    r.ImGui_DrawList_AddLine(dl, cx2 - 3, cy2 + 3, cx2 + 3, cy2 - 3, 0xE8404AFF, 1.5)
  end
  if hov and l and S.dpads then S.dchoke_next = { cg = cg }; for _, n in ipairs((M.choke_lists(tr, S.dpads, note))) do S.dchoke_next[n] = true end end
  if sel then r.ImGui_DrawList_AddRect(dl, x, y, x + PADW, y + ph, DRUM_SEL, 2, 0, 1.5) end
  if dhov then r.ImGui_DrawList_AddRect(dl, x - 1, y - 1, x + PADW + 1, y + ph + 1, C.accent, 2, 0, 2) end
end
-- the selected pad's mixer: name, S and M, the volume (orange, as a layer's), pan, the meter
function D.pad_strip(tr, c, cg, note, l, x, y, w, h, dl)
  D.pane(dl, x, y + 3, x + w, y + h - 3)
  local pcol = l and l.sin and M.pad_col(tr, l.sin)
  if pcol then r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 5, x + w - 2, y + 7, pcol, 1) end
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, x + 5, y + 8, C.text, H.fit(D.pad_name(l, note), w - 10))
  r.ImGui_DrawList_AddTextEx(dl, font, 10, x + 5, y + 22, 0x7A7A7AFF, H.note(note))
  local m = l and l.mix
  if not m then
    r.ImGui_DrawList_AddTextEx(dl, font, 10, x + 5, y + 40, 0x5A5A5AFF, l and "(no mixer)" or "Empty")
    return
  end
  local function P(n) return F.param_index_c(tr, m, n) end
  local pv, pp, pm, ps, pk = P("Volume (dB)"), P("Pan"), P("Mute"), P("Solo"), P("Peak")
  local ky = y + 38
  if ps and D.dkey("##dss", "S", r.TrackFX_GetParam(tr, m, ps) >= 0.5, x + 5, ky, 20, 15, 0xE8CF3AFF, "Solo this pad", dl) then
    D.pad_solo(tr, c, m, ps)
  end
  local muted = pm and r.TrackFX_GetParam(tr, m, pm) >= 0.5
  if pm and D.dkey("##dsm", "M", muted, x + 28, ky, 20, 15, C.accent, "Mute this pad", dl) then D.pad_mute(tr, m, pm) end
  -- the volume fader (drag; a routing button on: modulate it; a remote slot learning: learn it)
  local fy0, fy1 = y + 60, y + h - 10
  if pv and fy1 - fy0 > 20 then
    local fx0 = x + 7
    local vmod = (S.mods[r.TrackFX_GetFXGUID(tr, m)] or {})[pv]
    local cur = r.TrackFX_GetParamNormalized(tr, m, pv)
    local mi, mp = F.mt(tr, m, pv)
    local base = vmod and (F.base_get(tr, mi, mp) or cur) or cur
    r.ImGui_SetCursorScreenPos(ctx, fx0 - 2, fy0)
    r.ImGui_InvisibleButton(ctx, "##dvol", 16, fy1 - fy0)
    local fh, fa = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if r.ImGui_IsItemActivated(ctx) then
      if S.learn and S.learn.guid == cg then D.learn_hit(tr, m, pv) else D.route_hit(tr, m, pv) end
    end
    if fa and not (S.learn and S.learn.guid == cg) then base, cur = D.drag(tr, mi, mp, base, cur, vmod, "pad volume") end
    if r.ImGui_IsItemDeactivated(ctx) and S.drag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
      S.drag = nil
    end
    if fh and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      if vmod then F.base_set(tr, mi, mp, 60 / 72) else r.TrackFX_SetParamNormalized(tr, m, pv, 60 / 72) end
    end
    if fh or fa then
      local db = r.TrackFX_GetParam(tr, m, pv)
      r.ImGui_SetTooltip(ctx, (db <= -59.9 and "Volume -inf dB" or ("Volume %.1f dB"):format(db))
        .. (vmod and "  (modulated)" or "") .. "\nDrag: volume, double-click: 0 dB")
    end
    local fw = 12
    r.ImGui_DrawList_AddRectFilled(dl, fx0, fy0, fx0 + fw, fy1, fh and 0x2A2A2AFF or 0x121212FF, 1)
    r.ImGui_DrawList_AddRect(dl, fx0, fy0, fx0 + fw, fy1, 0x3A3A3AFF, 1, 0, 1)
    local fy = fy0 + 1 + (fy1 - fy0 - 2) * (1 - cur)
    r.ImGui_DrawList_AddRectFilled(dl, fx0 + 1, fy, fx0 + fw - 1, fy1 - 1, muted and 0x3A2414FF or (vmod and C.mod or 0x562202FF), 1)
    r.ImGui_DrawList_AddLine(dl, fx0 + 1, fy, fx0 + fw - 1, fy, muted and 0x5A3A24FF or 0x9A4410FF, 1)
    -- the meter beside it
    local mx = fx0 + fw + 3
    r.ImGui_DrawList_AddRectFilled(dl, mx, fy0, mx + 4, fy1, 0x0A0A0AFF)
    if pk then
      local pkv = r.TrackFX_GetParam(tr, m, pk)
      local t = pkv > 0.00001 and H.clamp((20 * math.log(pkv, 10) + 60) / 66, 0, 1) or 0
      if t > 0 then r.ImGui_DrawList_AddRectFilled(dl, mx + 0.5, fy1 - (fy1 - fy0) * t, mx + 3.5, fy1, 0xC8C8C8FF) end
    end
  end
  if pp and fy1 - fy0 > 40 then
    D.lknob("##dpan", dl, x + w - 16, fy0 + 12, 9, r.TrackFX_GetParamNormalized(tr, m, pp), "Pan", function()
      local v = r.TrackFX_GetParam(tr, m, pp)
      return math.abs(v) < 0.005 and "Pan C" or ("Pan %d%% %s"):format(math.floor(math.abs(v) * 100 + 0.5), v < 0 and "L" or "R")
    end, function(v) r.TrackFX_SetParamNormalized(tr, m, pp, v) end, 0.5)
  end
end
-- every pad knows the machine's slot, every mixer its slot and note (a copied machine, a note
-- changed by hand); a mixer from before the choke could not: say so once. Run by the view every
-- frame, and inside the undo step of whatever makes pads: a change set by the view afterwards
-- would be an undo step of its own ("Edit FX parameter"), so one undo would not be enough.
-- all of a container's bookkeeping the view also does every frame (the Wet Gain link, Note FX,
-- XY, the pads): run inside the undo step of whatever changed the container, or the view's
-- correction afterwards is an undo step of its own and one undo is not enough
function M.ct_sync(tr, cg)
  local c = F.at(tr, cg)
  if not c then return end
  local kind = M.ct_kind(tr, cg)
  if not kind or kind == "chain" or kind == "ilfx" then return end   -- (no layer view, no bookkeeping)
  local ls = M.layers(tr, c)
  M.link_sync(tr, cg, ls)
  if kind == "selector" or kind == "instselector" or kind == "noteselector" then M.sel_sync(tr, c, cg, ls) end
  if kind == "notelayer" or kind == "noteselector" then M.note_sync(tr, ls, cg) end
  if kind == "xyfx" or kind == "xyinst" then M.xy_sync(tr, c, cg, ls) end
  if kind == "drum" then M.drum_sync(tr, cg, M.pads(tr, ls)) end
end
-- every container on the track, at any depth: before an undo step that changed containers ends
function M.sync_all(tr)
  if not (tr and r.ValidatePtr(tr, "MediaTrack*")) then return end
  local gs = {}
  local function walk(a, depth)
    local n = F.ccount(tr, a)
    if not n or depth > 16 then return end
    local g = r.TrackFX_GetFXGUID(tr, a)
    if g then gs[#gs + 1] = g end
    for j = 0, n - 1 do
      local b = F.citem(tr, a, j)
      if b then walk(b, depth + 1) end
    end
  end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do walk(i, 0) end
  for _, g in ipairs(gs) do M.ct_sync(tr, g) end   -- (by GUID: a sync may not move things, but be safe)
end
function M.drum_sync(tr, cg, pads)
  if not pads then
    local c = F.at(tr, cg)
    if not c then return end
    pads = M.pads(tr, M.layers(tr, c))
  end
  local slot = M.drum_slot(tr, cg)
  local function set(a, p, v) if p and r.TrackFX_GetParam(tr, a, p) ~= v then r.TrackFX_SetParam(tr, a, p, v) end end
  for note, p in pairs(pads) do
    set(p.l.sin, 1, slot)
    local m = p.l.mix
    if m then
      local ps = F.param_index_c(tr, m, "Drum Slot")
      if ps then set(m, ps, slot); set(m, F.param_index_c(tr, m, "Drum Note"), note)
      elseif not S.drum_old then
        S.drum_old = true
        H.say("save the project and open it again: then the Drum Machine's choke groups work")
      end
    end
  end
  return pads
end
function D.drum_body(tr, c, cg, ls, bx, y, h, dl)
  if not S.pad_inst then S.pad_inst = true; M.install("padin") end
  local pads = M.drum_sync(tr, cg, M.pads(tr, ls))
  S.dpads = pads                                 -- (for the pads' tooltips: their chokes)
  -- the names for the MIDI editor, when they changed
  local sig = {}
  for note, p in pairs(pads) do sig[#sig + 1] = note .. "=" .. p.l.name end
  table.sort(sig)
  sig = table.concat(sig, "|")
  S.dnsig = S.dnsig or {}
  if S.dnsig[cg] ~= sig then
    S.dnsig[cg] = sig
    local pp = pads
    H.later(function() M.note_names(tr, cg, pp) end)
  end
  -- Select the pad you play: a pad whose light went up again
  if M.drum_follow(tr, cg) then
    local best, bv
    for note, p in pairs(pads) do
      local hk = cg .. note
      if r.TrackFX_GetNumParams(tr, p.l.sin) > 5 then
        local cnt = r.TrackFX_GetParam(tr, p.l.sin, 5)
        local seen = S.lasthit[hk]
        if seen and cnt ~= seen then
          local dv = (cnt - seen) % 1000000
          if not bv or dv > bv then best, bv = note, dv end
        end
        S.lasthit[hk] = cnt
      else
        local hv = r.TrackFX_GetParam(tr, p.l.sin, 3)
        if hv > (S.lasthit[hk] or 0) + 0.05 and hv > 0.5 and (not bv or hv > bv) then best, bv = note, hv end
        S.lasthit[hk] = hv
      end
    end
    if best then
      S.dsel[cg] = best
      if best < (S.dview[cg] or 9) * 4 or best > (S.dview[cg] or 9) * 4 + 15 then S.dview[cg] = math.min(28, best // 4) end
    end
  end
  local base = S.dview[cg] or 9                 -- the bottom row's first note / 4 (C1 = 36)
  local gy0, gy1 = y + 6, y + h - 6
  local ph = math.floor((gy1 - gy0 - 3 * PADG) / 4)
  local gx = bx + 18
  local gw = 4 * PADW + 3 * PADG
  r.ImGui_DrawList_AddRectFilled(dl, bx + 1, y + 3, gx + gw + 3, y + h - 3, 0x000000FF, 3)
  -- the scroll strip: 32 rows of 4 notes
  local sx, sw = bx + 4, 10
  local rh = (gy1 - gy0) / 32
  r.ImGui_DrawList_AddRectFilled(dl, sx, gy0, sx + sw, gy1, 0x161616FF, 2)
  r.ImGui_SetCursorScreenPos(ctx, sx, gy0)
  r.ImGui_InvisibleButton(ctx, "##dscroll", sw, math.max(1, gy1 - gy0))
  if r.ImGui_IsItemActive(ctx) then
    local _, my = r.ImGui_GetMousePos(ctx)
    base = math.floor(H.clamp(math.floor((gy1 - my) / rh) - 1, 0, 28))
    S.dview[cg] = base
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, H.note(base * 4) .. " - " .. H.note(base * 4 + 15) .. " on show\nClick or drag: other notes")
  end
  local vy1 = gy1 - base * rh
  r.ImGui_DrawList_AddRectFilled(dl, sx, vy1 - 4 * rh, sx + sw, vy1, 0x4A4A4AFF, 2)
  for note, p in pairs(pads) do
    local ry = gy1 - (note // 4 + 0.5) * rh
    r.ImGui_DrawList_AddRectFilled(dl, sx + 2, ry - 0.75, sx + sw - 2, ry + 0.75, p.col or DRUM_SEL)
  end
  -- a pad being dragged, held over the strip: other notes come into view
  local pd = S.pdrag
  if pd and pd.cg == cg then
    local mx, my = r.ImGui_GetMousePos(ctx)
    if mx >= sx - 2 and mx < sx + sw + 2 and my >= gy0 and my < gy1 then
      base = math.floor(H.clamp(math.floor((gy1 - my) / rh) - 1, 0, 28))
      S.dview[cg] = base
    end
    S.pdrop = nil
  end
  -- the pads (the crosses: what the pad hovered last frame cuts)
  S.dchoke, S.dchoke_next = S.dchoke_next, nil
  local sel = S.dsel[cg] or 36
  for row = 0, 3 do
    for col = 0, 3 do
      local note = base * 4 + row * 4 + col
      if note <= 127 then
        D.pad(tr, c, cg, note, pads[note], gx + col * (PADW + PADG), gy1 - (row + 1) * ph - row * PADG, ph, sel == note, dl)
      end
    end
  end
  local sp = pads[sel]
  D.pad_strip(tr, c, cg, sel, sp and sp.l, gx + gw + 6, y, DSW, h, dl)
  if pd and pd.cg == cg then
    local to = S.pdrop
    local copy = (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0
    local mx, my = r.ImGui_GetMousePos(ctx)
    local t = pd.name .. ((to and to ~= pd.note) and ((copy and "  copy to " or (pads[to] and "  swap with " or "  to ")) .. H.note(to)) or "")
    local fdl = r.ImGui_GetForegroundDrawList(ctx)
    local tw = r.ImGui_CalcTextSize(ctx, t)
    r.ImGui_DrawList_AddRectFilled(fdl, mx + 12, my + 6, mx + 24 + tw, my + 26, 0x2A2A2AEE, 3)
    r.ImGui_DrawList_AddRect(fdl, mx + 12, my + 6, mx + 24 + tw, my + 26, (to and to ~= pd.note) and C.accent or C.dev_edge, 3, 0, 1)
    r.ImGui_DrawList_AddText(fdl, mx + 18, my + 9, C.text, t)
    if not r.ImGui_IsMouseDown(ctx, 0) then
      S.pdrag, S.pdrop = nil, nil
      local from = pd.note
      if to and to ~= from then H.later(function() M.pad_move(tr, cg, from, to, copy) end) end
    end
  end
  -- an empty pad: the plug-in list (instruments first)
  D.fxpicker(tr, "##padpick", function(name)
    local n = S.dpick or sel
    H.later(function() M.add_pad(tr, cg, n, name) end)
  end, true)
  if S.dpick_open then S.dpick_open = nil; r.ImGui_OpenPopup(ctx, "##padpick") end
  -- the pad's menu
  if r.ImGui_BeginPopup(ctx, "##padmenu") then
    local note = S.dmenu or sel
    local p = pads[note]
    local l = p and p.l
    U.text_col(C.dim, D.pad_name(l, note) .. (l and ("  (" .. H.note(note) .. ")") or ""))
    r.ImGui_Separator(ctx)
    if not l then
      if r.ImGui_MenuItem(ctx, "Add a plug-in...") then M.browse(tr, { kind = "pad", cg = cg, note = note }, { inst = true }) end
      if r.ImGui_MenuItem(ctx, "Load a sample...") then H.later(function() M.pad_sample(tr, cg, note) end) end
    else
      if r.ImGui_MenuItem(ctx, "Play") then r.TrackFX_SetParam(tr, l.sin, 4, 100) end
      if r.ImGui_BeginMenu(ctx, "Choke group") then
        local cur = math.floor(r.TrackFX_GetParam(tr, l.sin, 2) + 0.5)
        for g = 0, 8 do
          if r.ImGui_MenuItem(ctx, g == 0 and "Off" or ("Group " .. g), nil, cur == g) then
            r.TrackFX_SetParam(tr, l.sin, 2, g)
            r.Undo_OnStateChangeEx2(0, "Devices: choke group", 2, -1)
          end
        end
        r.ImGui_EndMenu(ctx)
      end
      if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "A note on one pad of a group cuts the others (open / closed hi-hat)")
      end
      if not M.choke_p0(tr, l.mix) then
        r.ImGui_MenuItem(ctx, "Chokes (save and reopen the project first)", nil, false, false)
      else
        local others = {}
        for n in pairs(pads) do if n ~= note then others[#others + 1] = n end end
        table.sort(others)
        local function plist(menu, tip, get, set)
          if r.ImGui_BeginMenu(ctx, menu, #others > 0) then
            U.text_col(C.dim, tip)
            for _, n in ipairs(others) do
              local on = get(n)
              local chg = r.ImGui_Checkbox(ctx, D.pad_name(pads[n].l, n) .. "  (" .. H.note(n) .. ")##ck" .. n, on)
              if chg then H.later(function() set(n, not on) end) end
            end
            r.ImGui_EndMenu(ctx)
          end
        end
        plist("Cuts", "Playing this pad cuts:", function(n) return M.choke_has(tr, pads[n].l.mix, note) end,
          function(n, on) M.choke_set(tr, pads, note, n, on) end)
        plist("Cut by", "This pad is cut by:", function(n) return M.choke_has(tr, l.mix, n) end,
          function(n, on) M.choke_set(tr, pads, n, note, on) end)
        plist("Cut each other", "This pad and these cut each other:",
          function(n) return M.choke_has(tr, l.mix, n) and M.choke_has(tr, pads[n].l.mix, note) end,
          function(n, on) M.choke_set(tr, pads, n, note, on, true) end)
      end
      if p.col == false then
        r.ImGui_MenuItem(ctx, "Colour (save and reopen the project first)", nil, false, false)
      elseif r.ImGui_BeginMenu(ctx, "Colour") then
        local cur = math.floor(r.TrackFX_GetParam(tr, l.sin, 6) + 0.5)
        local sin = l.sin
        for q, cc in ipairs(M.PAD_COLS) do
          r.ImGui_PushID(ctx, q)
          -- (ColorButton takes 0xRRGGBBAA here; a ring round the one in use)
          if r.ImGui_ColorButton(ctx, "##pc", cc, r.ImGui_ColorEditFlags_NoTooltip(), 18, 18) then
            H.later(function() M.pad_set_col(tr, sin, q) end)
            r.ImGui_CloseCurrentPopup(ctx)
          end
          if cur == q then
            local x0, y0 = r.ImGui_GetItemRectMin(ctx)
            local x1, y1 = r.ImGui_GetItemRectMax(ctx)
            r.ImGui_DrawList_AddRect(r.ImGui_GetWindowDrawList(ctx), x0 - 2, y0 - 2, x1 + 2, y1 + 2, 0xFFFFFFFF, 2, 0, 1.5)
          end
          r.ImGui_PopID(ctx)
          if q % 8 ~= 0 then r.ImGui_SameLine(ctx, 0, 5) end
        end
        if r.ImGui_MenuItem(ctx, "None", nil, cur == 0) then H.later(function() M.pad_set_col(tr, sin, 0) end) end
        r.ImGui_EndMenu(ctx)
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Rename") then S.pren = { addr = l.addr, buf = D.pad_name(l, note) }; S.pren_open = true end
      local fo = M.drum_follow(tr, cg)
      if r.ImGui_MenuItem(ctx, "Select the pad you play", nil, fo) then M.drum_follow(tr, cg, not fo) end
      if r.ImGui_MenuItem(ctx, "Delete pad") then
        local addr = l.addr
        H.later(function()
          r.Undo_BeginBlock2(0)
          r.TrackFX_Delete(tr, addr)
          M.sync_all(tr)
          r.Undo_EndBlock2(0, "Devices: delete pad", -1)
        end)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  -- rename
  if S.pren_open then S.pren_open = nil; r.ImGui_OpenPopup(ctx, "##padren") end
  if r.ImGui_BeginPopup(ctx, "##padren") then
    local m = S.pren
    if m then
      if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
      r.ImGui_SetNextItemWidth(ctx, 160)
      local chg, buf = r.ImGui_InputText(ctx, "##padrenbuf", m.buf)
      if chg then m.buf = buf end
      if r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
        if m.buf ~= "" then
          r.TrackFX_SetNamedConfigParm(tr, m.addr, "renamed_name", m.buf)
          r.Undo_OnStateChangeEx2(0, "Devices: rename pad", 2, -1)
        end
        r.ImGui_CloseCurrentPopup(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- a Wet Gain knob: the first layer's mixer, modulatable (the others follow); a mixer from before
-- the link: the old knob that writes every mixer
function D.wetknob(tr, ls, id, dl, cx, cy, rad, label)
  local m1 = ls[1] and ls[1].mix
  local wp = m1 and F.param_index_c(tr, m1, "Wet Gain")
  if not wp then return end
  local function tip()
    local db = r.TrackFX_GetParam(tr, m1, wp)
    return db <= -59.9 and (label .. " -inf dB") or (label .. (" %.1f dB"):format(db))
  end
  if F.param_index_c(tr, m1, "WG Slot") then
    D.pknob(tr, m1, wp, id, dl, cx, cy, rad, label, tip, 60 / 84, nil, K_WET)
  else
    D.lknob(id, dl, cx, cy, rad, r.TrackFX_GetParamNormalized(tr, m1, wp), label, tip, function(v)
      for _, l in ipairs(ls) do
        local p = l.mix and F.param_index_c(tr, l.mix, "Wet Gain")
        if p then r.TrackFX_SetParamNormalized(tr, l.mix, p, v) end
      end
    end, 60 / 84, K_WET)
  end
end

-- XY FX's body, as Bitwig's: C and D as keys over the field, A and B under it (each with S over M
-- at its left), the field with the position in it; at the right Post FX, Wet Gain and Mix (an
-- XY Instrument: Post FX and Gain). A key shows that corner's chain after the box.
local XYW = 156 + 66
function D.xy_body(tr, c, cg, ck, ls, bx, y, h, dl)
  if not S.xy_inst then S.xy_inst = true; M.install("xyin") end
  local xf, old = M.xy_sync(tr, c, cg, ls)
  local fw = 156
  D.pane(dl, bx + 2, y + 3, bx + fw - 2, y + h - 3)
  local kh = 22
  local fx0, fx1, fy0, fy1 = bx + 6, bx + fw - 6, y + 8 + kh, y + h - 8 - kh
  -- the corner keys: S over M, then the key (colour line, letter); click: its chain
  local function corner(k, kx, ky)
    local l = ls[k]
    if not l then return end
    local m = l.mix
    local function sm(id, txt, pname, sy, oncol)
      local p = m and F.param_index_c(tr, m, pname)
      if not p then return end
      local on = r.TrackFX_GetParam(tr, m, p) >= 0.5
      r.ImGui_SetCursorScreenPos(ctx, kx, sy)
      if r.ImGui_InvisibleButton(ctx, id, 12, kh / 2) then
        r.TrackFX_SetParam(tr, m, p, on and 0 or 1)
        if pname == "Solo" then M.layer_gates(tr, c) end
        r.Undo_OnStateChangeEx2(0, "Devices: " .. pname:lower() .. " " .. XY_NAMES[k], 2, -1)
      end
      local hv = r.ImGui_IsItemHovered(ctx)
      if hv then r.ImGui_SetTooltip(ctx, pname .. " " .. XY_NAMES[k]) end
      if on or hv then r.ImGui_DrawList_AddRectFilled(dl, kx, sy, kx + 12, sy + kh / 2, on and oncol or 0x3A3A3AFF, 1) end
      local tw = r.ImGui_CalcTextSize(ctx, txt) * 10 / 11
      r.ImGui_DrawList_AddTextEx(dl, font_bold, 10, kx + 6 - tw / 2, sy, on and 0x141414FF or 0x9A9A9AFF, txt)
    end
    sm("##xys" .. k, "S", "Solo", ky, 0xE8CF3AFF)
    sm("##xym" .. k, "M", "Mute", ky + kh / 2, C.accent)
    local bx0, bw = kx + 14, (fx1 - fx0) / 2 - 16
    local sel = S.lsel[cg] == k - 1 and not S.ilshow[cg]
    r.ImGui_SetCursorScreenPos(ctx, bx0, ky)
    if r.ImGui_InvisibleButton(ctx, "##xyk" .. k, bw, kh) then
      S.lsel[cg], S.lopen[cg] = k - 1, k - 1
      S.ilshow[cg] = nil
    end
    local hv = r.ImGui_IsItemHovered(ctx)
    if hv then
      local inner = l.n - (l.mix and 1 or 0) - (l.sin and 1 or 0)
      r.ImGui_SetTooltip(ctx, XY_NAMES[k] .. (inner > 0 and (": " .. inner .. (inner == 1 and " device" or " devices")) or ": empty")
        .. "\nClick: show its chain")
    end
    r.ImGui_DrawList_AddRectFilled(dl, bx0, ky, bx0 + bw, ky + kh, hv and 0x1E1E1EFF or 0x141414FF, 2)
    r.ImGui_DrawList_AddRect(dl, bx0, ky, bx0 + bw, ky + kh, sel and 0x9A9A9AFF or 0x333333FF, 2, 0, 1)
    r.ImGui_DrawList_AddRectFilled(dl, bx0 + 4, ky + 3, bx0 + bw - 4, ky + 5, XY_COL[k])
    local tw = r.ImGui_CalcTextSize(ctx, XY_NAMES[k])
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, bx0 + (bw - tw) / 2, ky + 7, C.text, XY_NAMES[k])
  end
  local half = (fx1 - fx0) / 2
  corner(3, fx0, y + 5)
  corner(4, fx0 + half + 2, y + 5)
  corner(1, fx0, y + h - 5 - kh)
  corner(2, fx0 + half + 2, y + h - 5 - kh)
  -- the field
  r.ImGui_DrawList_AddRectFilled(dl, fx0, fy0, fx1, fy1, 0x0A0A0AFF, 2)
  for q = 1, 3 do
    local gx, gy = fx0 + (fx1 - fx0) * q / 4, fy0 + (fy1 - fy0) * q / 4
    r.ImGui_DrawList_AddLine(dl, gx, fy0, gx, fy1, 0x1C1C1CFF, 1)
    r.ImGui_DrawList_AddLine(dl, fx0, gy, fx1, gy, 0x1C1C1CFF, 1)
  end
  r.ImGui_DrawList_AddRect(dl, fx0, fy0, fx1, fy1, 0x2A2A2AFF, 2, 0, 1)
  if old then
    r.ImGui_DrawList_AddTextEx(dl, font, 10, fx0 + 4, fy1 - 14, 0x7A7A7AFF, "save and reopen the project")
  end
  if xf and fy1 - fy0 > 10 then
    local gx = F.played(tr, xf, 0)                 -- (as it plays: modulated it moves)
    local gy = F.played(tr, xf, 1)
    local px, py = fx0 + (fx1 - fx0) * gx, fy1 - (fy1 - fy0) * gy
    r.ImGui_SetCursorScreenPos(ctx, fx0, fy0)
    r.ImGui_InvisibleButton(ctx, "##xyfield", fx1 - fx0, fy1 - fy0)
    local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    local mx, my = r.ImGui_GetMousePos(ctx)
    local modx = (S.mods[r.TrackFX_GetFXGUID(tr, xf)] or {})[0]
    local mody = (S.mods[r.TrackFX_GetFXGUID(tr, xf)] or {})[1]
    if r.ImGui_IsItemActivated(ctx) then
      local shift = H.mods()
      local p = shift and 1 or 0
      if S.learn and S.learn.guid == cg then D.learn_hit(tr, xf, p)
      elseif D.route_hit(tr, xf, p) then S.xyroute = { cg = cg, p = p }   -- (the drag after it: the amount)
      else S.xydrag = cg end
    end
    -- routing: the drag up / down after the click sets the amount, on the container's own X / Y
    -- (where the link sits: the plug-in's X / Y is mapped up to it)
    local xr = S.xyroute
    if act and xr and xr.cg == cg then
      -- (not through D.drag: there Shift means fine steps, and Shift is how Y was chosen)
      local oi, op = F.owner(tr, xf, xr.p)
      local _, ddy = r.ImGui_GetMouseDelta(ctx)
      if ddy and ddy ~= 0 and (F.cfg(tr, oi, op, "plink.active") or 0) ~= 0 then
        F.set(tr, oi, op, "plink.scale", H.clamp((F.cfg(tr, oi, op, "plink.scale") or 0) - 2 * ddy / 160, -2, 2))
        S.drag = "XY modulation amount"
      end
    end
    if act and S.xydrag == cg then
      F.set_norm(tr, xf, 0, H.clamp((mx - fx0) / (fx1 - fx0), 0, 1))
      F.set_norm(tr, xf, 1, H.clamp((fy1 - my) / (fy1 - fy0), 0, 1))
      S.drag = "XY position"
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
      S.drag, S.xydrag, S.xyroute = nil, nil, nil
    end
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      F.set_norm(tr, xf, 0, 0.5)
      F.set_norm(tr, xf, 1, 0.5)
    end
    if hov or act then
      r.ImGui_SetTooltip(ctx, ("X %d %%  Y %d %%"):format(math.floor(gx * 100 + 0.5), math.floor(gy * 100 + 0.5))
        .. ((S.route or S.route_src) and "\nClick: modulate X (Shift: Y), then drag for the amount"
          or "\nDrag: the position, double-click: the middle"))
    end
    -- where it is (blue while modulated), and where you set it when that differs
    if modx or mody then
      local bxp = modx and (F.base_get(tr, F.mt(tr, xf, 0)) or gx) or gx
      local byp = mody and (F.base_get(tr, F.mt(tr, xf, 1)) or gy) or gy
      r.ImGui_DrawList_AddCircle(dl, fx0 + (fx1 - fx0) * bxp, fy1 - (fy1 - fy0) * byp, 6, C.mod_dim, 16, 1.2)
    end
    r.ImGui_DrawList_AddCircleFilled(dl, px, py, 6.5, (modx or mody) and C.mod or 0xF2F2F2FF, 18)
    r.ImGui_DrawList_AddCircle(dl, px, py, 6.5, C.accent, 18, 1.5)
  end
  -- the right column: Post FX, Wet Gain, Mix (an instrument: Post FX and Gain)
  local cx0 = bx + fw
  D.pane(dl, cx0 + 1, y + 32, cx0 + 64, y + h - 3)
  local kx0, ky0, kw = cx0 + 2, y + 5, 60
  local fxa = M.ilfx(tr, c)
  local shown = S.ilshow[cg] and fxa
  r.ImGui_SetCursorScreenPos(ctx, kx0, ky0)
  if r.ImGui_InvisibleButton(ctx, "##xypost", kw, 22) then
    S.ilshow[cg] = not S.ilshow[cg]
    if S.ilshow[cg] and not fxa then H.later(function() M.ilfx_add(tr, cg) end) end
  end
  local ph = r.ImGui_IsItemHovered(ctx)
  if ph then r.ImGui_SetTooltip(ctx, (shown and "Hide" or "Show") .. " the Post FX chain (after the four corners: it gets their mix)") end
  r.ImGui_DrawList_AddRectFilled(dl, kx0, ky0, kx0 + kw, ky0 + 22, ph and 0x1E1E1EFF or 0x141414FF, 2)
  r.ImGui_DrawList_AddRect(dl, kx0, ky0, kx0 + kw, ky0 + 22, shown and 0x9A9A9AFF or 0x2E2E2EFF, 2, 0, 1)
  r.ImGui_DrawList_AddRectFilled(dl, kx0 + 4, ky0 + 3, kx0 + kw - 4, ky0 + 5, shown and 0xC8C8C8FF or 0x6A6A6AFF)
  local pt = "Post FX"
  local ptw = r.ImGui_CalcTextSize(ctx, pt)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, kx0 + (kw - ptw) / 2, ky0 + 7, C.text, pt)
  local inst = ck == "xyinst"
  local ccx = cx0 + 32
  D.wetknob(tr, ls, "##xywg", dl, ccx, inst and (y + h - 40) or (y + h * 0.48), inst and 14 or 11, inst and "Gain" or "Wet Gain")
  local xp = not inst and F.param_index_c(tr, c, "Wet")
  if xp then
    D.pknob(tr, c, xp, "##xymix", dl, ccx, y + h - 40, 14, "Mix", function()
      return ("Mix %d %%"):format(math.floor(r.TrackFX_GetParamNormalized(tr, c, xp) * 100 + 0.5))
    end, 1)
  end
end

function D.fxlayer(tr, c, x, y, h)
  if r.TrackFX_GetOffline(tr, c) then return D.offbox(tr, c, x, y, h, nil, true) end
  local cg = r.TrackFX_GetFXGUID(tr, c)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local on = r.TrackFX_GetEnabled(tr, c)
  local ls = M.layers(tr, c)
  if not S.layer_inst then S.layer_inst = true; M.install("layermix"); M.install("splitin"); M.install("notemerge") end
  local ckind = M.ct_kind(tr, cg)
  local fixed = (SPLITS[ckind] or ckind == "xyfx" or ckind == "xyinst") and true or false
  for _, l in ipairs(ls) do l.fixed = fixed end
  if ckind == "fxlayer" then                    -- (each layer's input pair: multi-out instruments)
    for _, l in ipairs(ls) do l.inp = M.layer_in(tr, l.addr) or -1 end
  end
  local sf, sact                                 -- FX Selector: its JSFX, the layer that plays
  M.link_sync(tr, cg, ls)
  local notefx = ckind == "notelayer" or ckind == "noteselector"
  local nold = notefx and M.note_sync(tr, ls, cg)
  for _, l in ipairs(ls) do l.note = notefx end
  if ckind == "selector" or ckind == "instselector" or ckind == "noteselector" then
    if not S.sel_inst then S.sel_inst = true; M.install("selector") end
    sf = M.sel_sync(tr, c, cg, ls)
    sact = M.sel_active(tr, sf, #ls)
    local linked = M.sel_linked(tr, cg)
    for k, l in ipairs(ls) do
      l.isel = true
      l.active = sact == k - 1
      if linked then l.pick = function() M.sel_choose(tr, c, sf, k - 1) end end
    end
    if linked and sact then S.lsel[cg] = sact end
  end
  if not S.mixup then S.mixup = {} end
  if not S.mixup[cg] then
    for _, l in ipairs(ls) do
      if l.mix and M.mix_old(tr, l.mix) then
        S.mixup[cg] = true
        H.later(function() M.mix_upgrade(tr, cg) end)
        break
      end
    end
  end
  local ok = S.lsel[cg] or 0
  if not ls[ok + 1] then ok = #ls > 0 and 0 or nil end
  S.lsel[cg], S.lopen[cg] = ok, ok
  if ckind == "drum" then ok = D.drum_sel(tr, cg, ls); S.lopen[cg] = ok end   -- (the selected pad's chain)
  -- the selected layer's devices (without its mixer); an Instrument Layer's FX chain instead
  -- while its FX key is on (ok is then that container's item index)
  local chain, fxshow = {}, false
  local fxa, fxk = nil, nil
  if (ckind == "instlayer" or ckind == "xyfx" or ckind == "xyinst") and S.ilshow[cg] then fxa, fxk = M.ilfx(tr, c) end
  if fxa then
    fxshow, ok = true, fxk
    for j = 0, (F.ccount(tr, fxa) or 0) - 1 do
      local a = F.citem(tr, fxa, j)
      if a then chain[#chain + 1] = a end
    end
  elseif ok then
    local l = ls[ok + 1]
    for j = 0, l.n - 1 do
      local a = F.citem(tr, l.addr, j)
      if a and a ~= l.mix and a ~= l.sin then chain[#chain + 1] = a end
    end
  end
  r.ImGui_PushID(ctx, cg)
  local folded = D.folded(tr, cg)
  if S.vm[cg] == nil then S.vm[cg] = S.owned[cg] ~= nil end
  local mw = (not folded and S.vm[cg]) and D.modpanes_w(tr, cg) or 0
  local rw = (not folded and S.vr[cg]) and RPW or 0
  local citems = {}
  local isel = ckind == "selector" or ckind == "instselector" or ckind == "noteselector"
  if isel then
    citems[#citems + 1] = { "mode", "modebtn" }
    citems[#citems + 1] = { "link", "icon" }
  end
  if ckind == "mb2" or ckind == "mb3" then citems[#citems + 1] = { "x1", "knob" } end
  if ckind == "mb3" then citems[#citems + 1] = { "x2", "knob" } end
  if ckind == "instlayer" then
    citems[#citems + 1] = { "fxkey", "bar" }
    citems[#citems + 1] = { "wet", "big" }        -- (Gain, at the bottom; an instrument has no Mix)
  elseif not notefx then
    if not isel then citems[#citems + 1] = { "wet", "knob" } end
    citems[#citems + 1] = { "mix", "big" }
  end
  local ncol, cpos = D.col_layout(h, citems)
  -- Note FX (Bitwig's): no Wet Gain or Mix; the Note FX Layer has no column at all, the selector
  -- its mode and link at the top
  if ckind == "notelayer" then ncol, cpos = 0, {} end
  if ckind == "noteselector" then ncol, cpos = 1, { mode = { 1, 10 }, link = { 1, 10 + COLH.modebtn } } end
  local splitv = ckind == "midside" or ckind == "leftright"
  local bodyw = splitv and SPLITW or (ckind == "mb2" and MB2W) or (ckind == "mb3" and MB3W)
    or (ckind == "drum" and DRUMW) or ((ckind == "xyfx" or ckind == "xyinst") and XYW) or nil
  local w0 = folded and (STRIP + 1) or (STRIP + rw + mw + (bodyw or (LAYW + LCOLW * ncol)))
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w0, y + h, C.dev, 6)
  D.strip_bg(dl, x, y, h, S.guid == cg)
  if D.sicon("##pow", x, y + 4, U.power, on, on and "Bypass" or "Switch on", dl) then r.TrackFX_SetEnabled(tr, c, not on) end
  if D.sicon("##fold", x, y + 24, U.folder, false, ckind == "drum"
    and "Kits (save this Drum Machine, load one) and Select the pad you play" or "Presets (none for a container yet)", dl)
    and ckind == "drum" then
    r.ImGui_OpenPopup(ctx, "##kitmenu")
  end
  if ckind == "drum" then D.drum_menu(tr, c, cg) end
  local ny0, ny1 = y + 46, y + h - 54
  r.ImGui_SetCursorScreenPos(ctx, x, ny0)
  if r.ImGui_InvisibleButton(ctx, "##strip", STRIP, math.max(1, ny1 - ny0)) then S.guid = cg end
  D.drag_src(cg, F.name(tr, c))
  D.strip_click(tr, cg)
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##devmenu") end
  D.devmenu(tr, c, cg, F.name(tr, c), true, false)
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, F.name(tr, c) .. "\nDouble-click: " .. (folded and "unfold" or "fold") .. ", right-click: menu")
  end
  U.vcenter(dl, x + STRIP / 2 - 4.5, ny0, ny1, F.name(tr, c), on and C.text or C.dim, 1.5, 1.6)
  local nmods = #(S.owned[cg] or {})
  if D.sicon("##mod", x, y + h - 22, U.i_mod, S.vm[cg], "Modulators" .. (nmods > 0 and (" (" .. nmods .. ")") or "")
    .. "\n(they can drive the Mix, the layers' volumes and every plug-in inside)", dl) then
    S.vm[cg] = not S.vm[cg]
    if S.vm[cg] then D.set_fold(tr, cg, false) end
  end
  local pl0 = RC.plugin(tr, c)
  if D.sicon("##vr", x, y + h - 42, U.i_remote, S.vr[cg], "Remote controls" ..
    (pl0 and #pl0.pages > 0 and (" (" .. #pl0.pages .. " pages)") or "")
    .. "\n(learn: a slot's menu, then click a knob of a plug-in inside, or a layer)", dl) then
    S.vr[cg] = not S.vr[cg]
    if S.vr[cg] then D.set_fold(tr, cg, false) end
  end
  if folded then
    if r.ImGui_BeginPopup(ctx, "##ctmenu") then
      r.ImGui_SetNextItemWidth(ctx, 160)
      local _, cur = r.TrackFX_GetNamedConfigParm(tr, c, "renamed_name")
      local chg, buf = r.ImGui_InputText(ctx, "##ctname", cur ~= "" and cur or F.name(tr, c))
      if chg then r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", buf); S.namec[cg] = nil end
      r.ImGui_EndPopup(ctx)
    end
    r.ImGui_DrawList_AddRect(dl, x, y, x + w0, y + h, C.dev_edge, 6, 0, 1.5)
    r.ImGui_PopID(ctx)
    return w0
  end
  -- the layer list, "+" centred under the last layer
  D.ct_remote(tr, c, cg, x + STRIP, y, h, dl, rw)
  if mw > 0 then D.modpanes(tr, cg, x + STRIP + rw, y, h, dl) end
  if splitv then
    D.split_body(tr, c, cg, ckind, ls, x + STRIP + rw + mw, y, h, dl)
  elseif ckind == "xyfx" or ckind == "xyinst" then
    D.xy_body(tr, c, cg, ckind, ls, x + STRIP + rw + mw, y, h, dl)
  elseif ckind == "drum" then
    D.drum_body(tr, c, cg, ls, x + STRIP + rw + mw, y, h, dl)
  elseif bodyw then
    D.mb_body(tr, c, cg, ckind, ls, x + STRIP + rw + mw, y, h, dl)
  else
  local lx = x + STRIP + rw + mw
  r.ImGui_DrawList_AddRectFilled(dl, lx + 1, y + 3, lx + LAYW - 1, y + h - 3, 0x000000FF, 3)
  if #ls == 0 then
    local et = "Drop Devices Here"
    local ew = r.ImGui_CalcTextSize(ctx, et)
    r.ImGui_DrawList_AddText(dl, lx + LAYW / 2 - ew / 2, y + h / 2 - 7, 0x6A6A6AFF, et)
  end
  local hy = sf and D.sel_head(tr, c, cg, sf, ls, sact, lx + 6, y + 6, LAYW - 12, dl) or 0
  r.ImGui_SetCursorScreenPos(ctx, lx + 2, y + 6 + hy)
  if r.ImGui_BeginChild(ctx, "##layers", LAYW - 4, math.max(1, h - 12 - hy), 0, 0) then
    local cdl = r.ImGui_GetWindowDrawList(ctx)
    local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
    for k, l in ipairs(ls) do
      r.ImGui_PushID(ctx, k)
      D.layer_row(tr, c, cg, k - 1, l, x0 + 4, y0 + (k - 1) * LROW, cdl)
      r.ImGui_PopID(ctx)
    end
    local py = y0 + #ls * LROW
    r.ImGui_SetCursorScreenPos(ctx, x0 + 4, py)
    if fixed then r.ImGui_Dummy(ctx, 1, 1) end   -- (a split: no "+", but the cursor moved: an item must follow)
    if not fixed and r.ImGui_InvisibleButton(ctx, "##addlayer", LAYW - 18, 20) then
      H.later(function()
        local ci = F.at(tr, cg)
        if not ci then return end
        r.Undo_BeginBlock2(0)
        r.PreventUIRefresh(1)
        M.add_layer(tr, ci)
        r.PreventUIRefresh(-1)
        M.sync_all(tr)
        r.Undo_EndBlock2(0, "Devices: add layer", -1)
        S.lsel[cg] = #ls
      end)
    end
    if not fixed then
      local ah = r.ImGui_IsItemHovered(ctx)
      if ah then r.ImGui_SetTooltip(ctx, "Add a layer") end
      U.plus(cdl, x0 + 4 + (LAYW - 18) / 2, py + 10, ah and C.text or C.dim)
    end
    -- the rename popup (in the list's scope)
    if S.lren_open and S.lren and S.lren.cg == cg then S.lren_open = nil; r.ImGui_OpenPopup(ctx, "##lren") end
    if r.ImGui_BeginPopup(ctx, "##lren") then
      local m = S.lren
      if m and m.cg == cg then
        if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
        r.ImGui_SetNextItemWidth(ctx, 160)
        local chg, buf = r.ImGui_InputText(ctx, "##lrenbuf", m.buf)
        if chg then m.buf = buf end
        if r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
          local l = ls[m.k + 1]
          if l and m.buf ~= "" then
            r.TrackFX_SetNamedConfigParm(tr, l.addr, "renamed_name", m.buf)
            r.Undo_OnStateChangeEx2(0, "Devices: rename layer", 2, -1)
          end
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      r.ImGui_EndPopup(ctx)
    end
    r.ImGui_EndChild(ctx)
  end
  -- the right column: Wet Gain (into every layer's mixer) and Mix (the container's Wet)
  -- the column's panel (an Instrument Layer's under its FX key, which stands on its own as Bitwig's)
  if ncol > 0 then
    D.pane(dl, lx + LAYW + 1, ckind == "instlayer" and (y + cpos.fxkey[2] + 26) or (y + 3), lx + LAYW + LCOLW * ncol - 3, y + h - 3)
  end
  if nold then                                   -- (a mixer from before the Notes mode)
    r.ImGui_DrawList_AddTextEx(dl, font, 10, lx + 6, y + h - 16, 0x7A7A7AFF, "save and reopen the project")
  end
  if ckind == "instlayer" then                  -- the FX key
    local kx0, ky0, kw = lx + LAYW + 4, y + cpos.fxkey[2], LCOLW * ncol - 10
    local fxa = M.ilfx(tr, c)
    local shown = S.ilshow[cg] and fxa
    r.ImGui_SetCursorScreenPos(ctx, kx0, ky0)
    if r.ImGui_InvisibleButton(ctx, "##ilfxkey", kw, 22) then
      S.ilshow[cg] = not S.ilshow[cg]
      if S.ilshow[cg] and not fxa then H.later(function() M.ilfx_add(tr, cg) end) end
    end
    local kh = r.ImGui_IsItemHovered(ctx)
    if kh then r.ImGui_SetTooltip(ctx, (shown and "Hide" or "Show") .. " the FX chain after the layers (it gets their sum)") end
    r.ImGui_DrawList_AddRectFilled(dl, kx0, ky0, kx0 + kw, ky0 + 22, kh and 0x1E1E1EFF or 0x141414FF, 2)
    r.ImGui_DrawList_AddRect(dl, kx0, ky0, kx0 + kw, ky0 + 22, 0x2E2E2EFF, 2, 0, 1)
    r.ImGui_DrawList_AddRectFilled(dl, kx0 + 1, ky0 + 1, kx0 + kw - 1, ky0 + 3, shown and 0x5A92BAFF or 0x3E6A8CFF)
    r.ImGui_PushFont(ctx, font_bold, 11)
    local ftw = r.ImGui_CalcTextSize(ctx, "FX")
    r.ImGui_PopFont(ctx)
    r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, kx0 + (kw - ftw) / 2, ky0 + 6, C.text, "FX")
  end
  local function cx_(key) return lx + LAYW + LCOLW * (cpos[key][1] - 0.5) end
  local function cy_(key) return y + cpos[key][2] end
  -- Multiband: the crossover(s), the same on every band's split input (log scale, 20 Hz - 20 kHz)
  local nx = (ckind == "mb2" and 1) or (ckind == "mb3" and 2) or 0
  local s1 = ls[1] and ls[1].sin
  if sf then
    D.sel_mode(tr, sf, cx_("mode"), cy_("mode"), dl, ckind ~= "selector")
    D.sel_link(tr, cg, cx_("link"), cy_("link"), dl)
  end
  for q = 1, nx do
    local pname = "Freq " .. q
    local p = s1 and F.param_index_c(tr, s1, pname)
    if p then
      local function hz(qq)
        local pp = F.param_index_c(tr, s1, "Freq " .. qq)
        return pp and r.TrackFX_GetParam(tr, s1, pp) or 1000
      end
      local t = H.clamp(math.log(math.max(20, hz(q)) / 20) / math.log(1000), 0, 1)
      local label = nx == 1 and "Freq" or (q == 1 and "Low X" or "High X")
      local def = SPLITS[ckind]["f" .. q]
      D.lknob("##xover" .. q, dl, cx_("x" .. q), cy_("x" .. q), 10, t, label, function()
        local f = hz(q)
        return label .. (f >= 1000 and (" %.2f kHz"):format(f / 1000) or (" %d Hz"):format(math.floor(f + 0.5)))
      end, function(v)
        local f = 20 * 1000 ^ v
        if nx == 2 and q == 1 then f = math.min(f, hz(2) * 0.95) end
        if nx == 2 and q == 2 then f = math.max(f, hz(1) * 1.05) end
        f = H.clamp(f, 20, 20000)
        for _, l in ipairs(ls) do
          local pp = l.sin and F.param_index_c(tr, l.sin, pname)
          if pp then r.TrackFX_SetParamNormalized(tr, l.sin, pp, (f - 20) / 19980) end
        end
      end, math.log(def / 20) / math.log(1000))
    end
  end
  if cpos.wet then
    D.wetknob(tr, ls, "##wgain", dl, cx_("wet"), cy_("wet"), cpos.wet[3] or 12, ckind == "instlayer" and "Gain" or "Wet Gain")
  end
  local xp = cpos.mix and F.param_index_c(tr, c, "Wet")
  if xp then
    D.pknob(tr, c, xp, "##mix", dl, cx_("mix"), cy_("mix"), cpos.mix[3], "Mix", function()
      return ("Mix %d %%"):format(math.floor(r.TrackFX_GetParamNormalized(tr, c, xp) * 100 + 0.5))
    end, 1)
  end
  end                                            -- (the layer list and the column)
  -- the container's menu
  if r.ImGui_BeginPopup(ctx, "##ctmenu") then
    r.ImGui_SetNextItemWidth(ctx, 160)
    local _, cur = r.TrackFX_GetNamedConfigParm(tr, c, "renamed_name")
    local chg, buf = r.ImGui_InputText(ctx, "##ctname", cur ~= "" and cur or F.name(tr, c))
    if chg then r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", buf); S.namec[cg] = nil end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_DrawList_AddRect(dl, x, y, x + w0, y + h, C.dev_edge, 6, 0, 1.5)
  -- (a split's layers are fixed: no adding, deleting or renaming)
  -- the selected layer's chain, inline, under a line in the layer's colour
  local w = w0
  if ok then
    local col = fxshow and 0x9A9A9AFF or (ckind == "drum" and (ls[ok + 1] and ls[ok + 1].sin and M.pad_col(tr, ls[ok + 1].sin) or DRUM_SEL))
      or ((ckind == "xyfx" or ckind == "xyinst") and XY_COL[(ok % 4) + 1])
      or (bodyw and D.split_cols(ckind)[ok + 1] or LAYER_COL[(ok % #LAYER_COL) + 1])
    local fx0 = x + w0
    local cx = fx0
    local iy, ih = y, h
    for j, a in ipairs(chain) do
      if not M.smp_tail(tr, chain[j - 1], a) then   -- (a sampler's filter: drawn in the sampler)
        D.lplus(tr, cg, ok, j - 1, cx, iy, ih)
        cx = cx + GAP
        cx = cx + D.anydev(tr, a, cx, iy, ih)
      end
    end
    D.lplus(tr, cg, ok, #chain, cx, iy, ih)
    cx = cx + GAP
    D.chain_bar(dl, fx0, cx, y, col, #chain == 0)
    w = cx - x
  end
  r.ImGui_PopID(ctx)
  return w
end

---------------------------------------------------------------- containers: Chain
-- Bitwig's Chain: a serial chain of devices in one box, with Wet Gain and Mix. In REAPER: a
-- container (serial) ending in the same hidden mixer as a layer (its Wet Gain); Mix = its Wet.
function M.add_chain(tr, pos)
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local c = r.TrackFX_AddByName(tr, "Container", false, -1000 - pos)
  if c >= 0 then
    M.links_fix(tr, snap)
    local g = r.TrackFX_GetFXGUID(tr, c)
    r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", "Chain")
    r.GetSetMediaTrackInfo_String(tr, M.ct_key(g), "chain", true)
    S.ctc[g] = "chain"
    local j = M.add_fx(tr, "layermix")
    if j then r.TrackFX_CopyToTrack(tr, j, tr, F.cin(tr, c, 1), true) end
    S.guid = g
  else
    H.say("REAPER could not add a container (REAPER 7 needed)")
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add Chain", -1)
  F.scan(tr, true)
end

-- the Chain's devices (without its mixer) and its mixer
function M.chain_items(tr, c)
  local n = F.ccount(tr, c) or 0
  local last = n > 0 and F.citem(tr, c, n - 1) or nil
  local mix = last and F.mod_kind(tr, last) == "layermix" and last or nil
  local out = {}
  for j = 0, n - 1 do
    local a = F.citem(tr, c, j)
    if a and a ~= mix then out[#out + 1] = a end
  end
  return out, mix
end

-- a plug-in into Chain cg at position pos (0-based; before its mixer)
function M.add_into_chain(tr, cg, pos, fxname)
  local c = F.at(tr, cg)
  if not c then return end
  local cnt = F.ccount(tr, c) or 0
  pos = math.max(0, math.min(pos, math.max(0, cnt - 1)))
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, fxname, false, -1)
  if fi >= 0 then
    r.TrackFX_CopyToTrack(tr, fi, tr, F.cin(tr, cg, pos + 1), true)
    local na = F.citem(tr, F.at(tr, cg) or c, pos)
    if na then r.TrackFX_Show(tr, na, 2) end
  else
    H.say("could not add " .. fxname)
  end
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: add to chain", -1)
end

-- the chain shown / hidden (Bitwig's CHAIN key), kept per project on the track
function D.chide_key(guid) return "P_EXT:TKBIT_CHIDE_" .. (guid:gsub("[{}]", "")) end
S.chide = {}
function D.chain_hidden(tr, guid)
  local f = S.chide[guid]
  if f == nil then
    local _, v = r.GetSetMediaTrackInfo_String(tr, D.chide_key(guid), "", false)
    f = v == "1"
    S.chide[guid] = f
  end
  return f
end

-- the Chain device: strip, a column with the CHAIN key, Wet Gain and Mix; its devices follow
-- inline under a grey bar (as the FX Layer's open layer)
function D.chainbox(tr, c, x, y, h)
  if r.TrackFX_GetOffline(tr, c) then return D.offbox(tr, c, x, y, h, nil, true) end
  local cg = r.TrackFX_GetFXGUID(tr, c)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local on = r.TrackFX_GetEnabled(tr, c)
  if not S.layer_inst then S.layer_inst = true; M.install("layermix") end
  local chain, mix = M.chain_items(tr, c)
  r.ImGui_PushID(ctx, cg)
  local folded = D.folded(tr, cg)
  if S.vm[cg] == nil then S.vm[cg] = S.owned[cg] ~= nil end
  local mw = (not folded and S.vm[cg]) and D.modpanes_w(tr, cg) or 0
  local rw = (not folded and S.vr[cg]) and RPW or 0
  local ncol, cpos = D.col_layout(h, { { "key", "bar" }, { "wet", "knob" }, { "mix", "big" } })
  local w0 = folded and (STRIP + 1) or (STRIP + rw + mw + LCOLW * ncol + 4)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w0, y + h, C.dev, 6)
  D.strip_bg(dl, x, y, h, S.guid == cg)
  if D.sicon("##pow", x, y + 4, U.power, on, on and "Bypass" or "Switch on", dl) then r.TrackFX_SetEnabled(tr, c, not on) end
  D.sicon("##fold", x, y + 24, U.folder, false, "Presets (none for a container yet)", dl)
  local ny0, ny1 = y + 46, y + h - 54
  r.ImGui_SetCursorScreenPos(ctx, x, ny0)
  if r.ImGui_InvisibleButton(ctx, "##strip", STRIP, math.max(1, ny1 - ny0)) then S.guid = cg end
  D.drag_src(cg, F.name(tr, c))
  D.strip_click(tr, cg)
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##devmenu") end
  D.devmenu(tr, c, cg, F.name(tr, c), true, false)
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, F.name(tr, c) .. "\nDouble-click: " .. (folded and "unfold" or "fold") .. ", right-click: menu")
  end
  U.vcenter(dl, x + STRIP / 2 - 4.5, ny0, ny1, F.name(tr, c), on and C.text or C.dim, 1.5, 1.6)
  local nmods = #(S.owned[cg] or {})
  if D.sicon("##mod", x, y + h - 22, U.i_mod, S.vm[cg], "Modulators" .. (nmods > 0 and (" (" .. nmods .. ")") or "")
    .. "\n(they can drive the Mix, the layers' volumes and every plug-in inside)", dl) then
    S.vm[cg] = not S.vm[cg]
    if S.vm[cg] then D.set_fold(tr, cg, false) end
  end
  local pl0 = RC.plugin(tr, c)
  if D.sicon("##vr", x, y + h - 42, U.i_remote, S.vr[cg], "Remote controls" ..
    (pl0 and #pl0.pages > 0 and (" (" .. #pl0.pages .. " pages)") or "")
    .. "\n(learn: a slot's menu, then click a knob of a plug-in inside, or a layer)", dl) then
    S.vr[cg] = not S.vr[cg]
    if S.vr[cg] then D.set_fold(tr, cg, false) end
  end
  if r.ImGui_BeginPopup(ctx, "##ctmenu") then
    r.ImGui_SetNextItemWidth(ctx, 160)
    local _, cur = r.TrackFX_GetNamedConfigParm(tr, c, "renamed_name")
    local chg, buf = r.ImGui_InputText(ctx, "##ctname", cur ~= "" and cur or "Chain")
    if chg then r.TrackFX_SetNamedConfigParm(tr, c, "renamed_name", buf); S.namec[cg] = nil end
    r.ImGui_EndPopup(ctx)
  end
  if folded then
    r.ImGui_DrawList_AddRect(dl, x, y, x + w0, y + h, C.dev_edge, 6, 0, 1.5)
    r.ImGui_PopID(ctx)
    return w0
  end
  -- the column: CHAIN (show / hide the devices), Wet Gain, Mix
  D.ct_remote(tr, c, cg, x + STRIP, y, h, dl, rw)
  if mw > 0 then D.modpanes(tr, cg, x + STRIP + rw, y, h, dl) end
  local px = x + STRIP + rw + mw
  D.pane(dl, px + 1, y + cpos.key[2] + 26, px + LCOLW * ncol + 2, y + h - 3)   -- (under the CHAIN key)
  local function cx_(key) return px + 2 + LCOLW * (cpos[key][1] - 0.5) end
  local hidden = D.chain_hidden(tr, cg)
  local kw = LCOLW * ncol - 6
  local kx0, ky0 = px + 4, y + cpos.key[2]
  r.ImGui_SetCursorScreenPos(ctx, kx0, ky0)
  if r.ImGui_InvisibleButton(ctx, "##chainkey", kw, 22) then
    hidden = not hidden
    S.chide[cg] = hidden
    r.GetSetMediaTrackInfo_String(tr, D.chide_key(cg), hidden and "1" or "", true)
    r.MarkProjectDirty(0)
  end
  local kh = r.ImGui_IsItemHovered(ctx)
  if kh then r.ImGui_SetTooltip(ctx, (hidden and "Show" or "Hide") .. " the chain's devices (" .. #chain .. ")") end
  r.ImGui_DrawList_AddRectFilled(dl, kx0, ky0, kx0 + kw, ky0 + 22, kh and 0x1E1E1EFF or 0x141414FF, 2)
  r.ImGui_DrawList_AddRect(dl, kx0, ky0, kx0 + kw, ky0 + 22, 0x2E2E2EFF, 2, 0, 1)
  r.ImGui_DrawList_AddRectFilled(dl, kx0 + 1, ky0 + 1, kx0 + kw - 1, ky0 + 3, hidden and 0x3E6A8CFF or 0x5A92BAFF)
  r.ImGui_PushFont(ctx, font_bold, 11)
  local tw = r.ImGui_CalcTextSize(ctx, "CHAIN")
  r.ImGui_PopFont(ctx)
  r.ImGui_DrawList_AddTextEx(dl, font_bold, 11, kx0 + (kw - tw) / 2, ky0 + 6, hidden and C.dim or C.text, "CHAIN")
  local wp = mix and F.param_index_c(tr, mix, "Wet Gain")
  if wp then
    D.pknob(tr, mix, wp, "##wgain", dl, cx_("wet"), y + cpos.wet[2], cpos.wet[3] or 12, "Wet Gain", function()
      local db = r.TrackFX_GetParam(tr, mix, wp)
      return db <= -59.9 and "Wet Gain -inf dB" or ("Wet Gain %.1f dB"):format(db)
    end, 60 / 84, nil, K_WET)
  end
  local xp = F.param_index_c(tr, c, "Wet")
  if xp then
    D.pknob(tr, c, xp, "##mix", dl, cx_("mix"), y + cpos.mix[2], cpos.mix[3], "Mix", function()
      return ("Mix %d %%"):format(math.floor(r.TrackFX_GetParamNormalized(tr, c, xp) * 100 + 0.5))
    end, 1)
  end
  r.ImGui_DrawList_AddRect(dl, x, y, x + w0, y + h, C.dev_edge, 6, 0, 1.5)
  -- its devices, inline under a grey bar with bent-down ends
  local w = w0
  if not hidden then
    local fx0, cx = x + w0, x + w0
    for j, a in ipairs(chain) do
      if not M.smp_tail(tr, chain[j - 1], a) then   -- (a sampler's filter: drawn in the sampler)
        D.cplus(tr, "##cplus" .. (j - 1), cx, y, h, function(name) M.add_into_chain(tr, cg, j - 1, name) end,
          { kind = "chain", cg = cg, pos = j - 1 })
        cx = cx + GAP
        cx = cx + D.anydev(tr, a, cx, y, h)
      end
    end
    D.cplus(tr, "##cplus" .. #chain, cx, y, h, function(name) M.add_into_chain(tr, cg, #chain, name) end,
      { kind = "chain", cg = cg, pos = #chain })
    cx = cx + GAP
    D.chain_bar(dl, fx0, cx, y, 0x9A9A9AFF, #chain == 0)
    w = cx - x
  end
  r.ImGui_PopID(ctx)
  return w
end

---------------------------------------------------------------- moving devices (drag and drop)
-- Bitwig: drag a device by its name strip, an orange line shows where it lands: between the
-- track's devices, into a layer or a chain, or out of them again.

-- where FX guid is: its address, the address of the container holding it (nil = the track),
-- its index there
function F.find(tr, g)
  local function walk(a)
    for j = 0, (F.ccount(tr, a) or 0) - 1 do
      local b = F.citem(tr, a, j)
      if b then
        if r.TrackFX_GetFXGUID(tr, b) == g then return b, a, j end
        if F.ccount(tr, b) then
          local x1, x2, x3 = walk(b)
          if x1 then return x1, x2, x3 end
        end
      end
    end
  end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if r.TrackFX_GetFXGUID(tr, i) == g then return i, nil, i end
    if F.ccount(tr, i) then
      local x1, x2, x3 = walk(i)
      if x1 then return x1, x2, x3 end
    end
  end
end

-- is FX child (GUID) inside container g (GUID), at any depth
function M.inside(tr, child, g)
  local cur = F.find(tr, child)
  for _ = 1, 16 do
    if not cur or cur < 0x2000000 then return false end
    local ok, par = r.TrackFX_GetNamedConfigParm(tr, cur, "parent_container")
    cur = ok and tonumber(par)
    if cur and r.TrackFX_GetFXGUID(tr, cur) == g then return true end
  end
  return false
end
-- why device g may not go to target t (nil = it may)
-- the container mappings that carry modulation of plug-in g's parameters: { {R guid, q}, ... }
function M.mapped_mods(g)
  local out = {}
  for k, e in pairs(S.mtc or {}) do
    if k:sub(1, #g + 1) == g .. ":" then out[#out + 1] = e end
  end
  return out
end
function M.move_refusal(tr, g, t, snap)
  if t.kind == "top" then return nil end
  if t.cg == g then return "a container can't go into itself" end
  if M.ct_kind(tr, g) then
    -- not into one of its own containers
    local cur = F.at(tr, t.cg)
    for _ = 1, 16 do
      if not cur then break end
      if r.TrackFX_GetFXGUID(tr, cur) == g then return "a container can't go into itself" end
      if cur < 0x2000000 then break end
      local ok, par = r.TrackFX_GetNamedConfigParm(tr, cur, "parent_container")
      cur = ok and tonumber(par)
    end
  end
  return nil                      -- (a modulated device: M.move_fx carries its links along)
end

-- move device g to target t: { kind = "top", pos } (before top-level FX pos), { kind = "chain",
-- cg, pos } or { kind = "layer", cg, k, pos } (before item pos of that list)
function M.move_fx(tr, g, t)
  -- a sampler takes its filter along (it moves right after it, below)
  local follow = F.is_rs5k(tr, F.find(tr, g) or 0) and M.smp_filter(tr, g)
  local follow_g = follow and r.TrackFX_GetFXGUID(tr, follow)
  if follow_g and not S.moving_follow then
    S.moving_follow = true
    local done0 = M.move_fx(tr, g, t)
    if done0 then
      local t2 = M.after(tr, g)
      if t2 then M.move_fx(tr, follow_g, t2) end
    end
    S.moving_follow = nil
    return done0
  end
  local snap = M.links_snap(tr)
  local why = M.move_refusal(tr, g, t, snap)
  if why then H.say(why); return false end
  local src, par, si = F.find(tr, g)
  if not src then return false end
  local pg = par and r.TrackFX_GetFXGUID(tr, par)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  local done = false
  -- a device on the track going into a container: a modulation link can't reach into a container,
  -- so each one is noted and taken off here, and made again after the move on the container's
  -- parameter that the device's parameter is mapped to (as for any plug-in inside)
  local carry = {}
  -- a device inside a container: its modulation sits on the top container's parameters it is
  -- mapped to; noted, taken off and the mappings removed, made again where the device lands. A
  -- container takes the modulation of everything inside it along the same way.
  if par then
    F.scan(tr, true)                             -- (the mappings as they are now)
    local isct = M.ct_kind(tr, g)
    local maps = {}
    for k, e in pairs(S.mtc or {}) do
      local cgd, fps = k:match("^(.-):(%d+)$")
      local fp = tonumber(fps)
      if fp and (cgd == g or (isct and M.inside(tr, cgd, g))) then
        maps[#maps + 1] = { child = cgd, fp = fp, Rg = e[1], q = e[2] }
      end
    end
    table.sort(maps, function(a, b) return a.q > b.q end)       -- (the last mapping first)
    for _, mp in ipairs(maps) do
      local R = F.index(tr, mp.Rg)
      if R and (F.cfg(tr, R, mp.q, "plink.active") or 0) ~= 0 then
        local e = F.cfg(tr, R, mp.q, "plink.effect") or -1
        local lg = e >= 0 and e < r.TrackFX_GetCount(tr) and r.TrackFX_GetFXGUID(tr, e)
        if lg then
          carry[#carry + 1] = { child = mp.child, p = mp.fp, lg = lg, out = F.cfg(tr, R, mp.q, "plink.param"),
            scale = M.ramt(tr, R, mp.q), off = F.cfg(tr, R, mp.q, "plink.offset") or 0,
            base = F.base_get(tr, R, mp.q) }
        end
        M.unroute(tr, R, mp.q, true)
        r.TrackFX_GetNamedConfigParm(tr, R, "param." .. mp.q .. ".container_map.delete")
      end
    end
    src, par, si = F.find(tr, g)
    if not src then r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Devices: move device", -1); return false end
    for _, cy in ipairs(carry) do
      local ca = F.find(tr, cy.child or g)
      if cy.base and ca then r.TrackFX_SetParamNormalized(tr, ca, cy.p, cy.base) end
    end
  end
  if t.kind ~= "top" and not par then
    for p = 0, r.TrackFX_GetNumParams(tr, src) - 1 do
      if (F.cfg(tr, src, p, "plink.active") or 0) ~= 0 then
        local e = F.cfg(tr, src, p, "plink.effect") or -1
        local lg = e >= 0 and e < r.TrackFX_GetCount(tr) and r.TrackFX_GetFXGUID(tr, e)
        if lg then
          carry[#carry + 1] = { p = p, lg = lg, out = F.cfg(tr, src, p, "plink.param"),
            scale = M.ramt(tr, src, p), off = F.cfg(tr, src, p, "plink.offset") or 0,
            base = F.base_get(tr, src, p) }
        end
      end
    end
    for _, cy in ipairs(carry) do
      F.set(tr, src, cy.p, "plink.active", 0)
      F.set(tr, src, cy.p, "mod.active", 0)
      if cy.base then r.TrackFX_SetParamNormalized(tr, src, cy.p, cy.base) end
    end
  end
  if t.kind == "top" then
    if not par then
      local to = si < t.pos and t.pos - 1 or t.pos
      if to ~= si then r.TrackFX_CopyToTrack(tr, src, tr, to, true) end
    else
      r.TrackFX_CopyToTrack(tr, src, tr, t.pos, true)
    end
    done = true
  else
    local c = F.at(tr, t.cg)
    local list = c and (t.kind == "chain" and c or F.citem(tr, c, t.k))
    if list then
      local lg = r.TrackFX_GetFXGUID(tr, list)
      local off = t.kind == "layer" and M.layer_off(tr, list) or 0
      local pos = t.pos + off
      if pg and pg == lg and si < pos then pos = pos - 1 end
      -- first to the end of the track (a move from the end into a container is the safe one)
      local n = r.TrackFX_GetCount(tr)
      if par then
        r.TrackFX_CopyToTrack(tr, src, tr, n, true)
      elseif src ~= n - 1 then
        r.TrackFX_CopyToTrack(tr, src, tr, n - 1, true)
      end
      local e = r.TrackFX_GetCount(tr) - 1
      c = F.at(tr, t.cg)
      list = c and (t.kind == "chain" and c or F.citem(tr, c, t.k))
      if r.TrackFX_GetFXGUID(tr, e) == g and list then
        local cnt = F.ccount(tr, list) or 0
        local last = cnt > 0 and F.citem(tr, list, cnt - 1)
        local hasmix = last and F.mod_kind(tr, last) == "layermix"
        pos = math.max(off, math.min(pos, hasmix and cnt - 1 or cnt))
        local dest = t.kind == "chain" and F.cin(tr, c, pos + 1) or F.cin(tr, c, t.k + 1, pos + 1)
        if dest then r.TrackFX_CopyToTrack(tr, e, tr, dest, true); done = true end
      end
    end
  end
  M.links_fix(tr, snap)
  for _, cy in ipairs(carry) do                  -- the links again: on the device, or through its container
    local a = F.find(tr, cy.child or g)
    local li = F.index(tr, cy.lg)
    if done and a and li then
      local R, q
      if a < 0x2000000 then R, q = a, cy.p else R, q = M.map_param(tr, a, cy.p) end
      if R then
        M.route(tr, li, R, q, cy.scale, true, cy.out)
        F.set(tr, R, q, "plink.offset", cy.off)
        if cy.base then F.base_set(tr, R, q, cy.base) end
      end
    end
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: move device", -1)
  F.scan(tr, true)
  return done
end

-- a name strip as drag source (past 6 px of mouse travel)
function D.drag_src(g, name)
  if not S.dnd and r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, 0, 6) == true then
    S.dnd = { g = g, name = name }
  end
end
-- a "+" slot as drop place: the orange line while the dragged device is over it (and the slot
-- noted for a plug-in dragged from a browser, D.fx_drag)
function H.tkey(t) return t.kind .. ":" .. tostring(t.cg) .. ":" .. tostring(t.k) .. ":" .. tostring(t.pos) end
function D.drop_slot(x, y, h, target)
  if not target then return end
  if S.xfx_on then
    local key = H.tkey(target)
    S.fxslots[#S.fxslots + 1] = { x - 4, y, x + GAP + 4, y + h, target, key }
    if S.fxkey == key then
      r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x + GAP / 2 - 1.5, y, x + GAP / 2 + 1.5, y + h, C.accent, 1)
    end
  end
  if not S.dnd then return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  if mx >= x - 4 and mx < x + GAP + 4 and my >= y and my <= y + h then
    S.drop_hit = target
    r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x + GAP / 2 - 1.5, y, x + GAP / 2 + 1.5, y + h, C.accent, 1)
  end
end
-- the ghost under the mouse, and the drop when the mouse is let go
function D.drag_end(tr)
  local d = S.dnd
  if not d then return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  local fdl = r.ImGui_GetForegroundDrawList(ctx)
  local tw = r.ImGui_CalcTextSize(ctx, d.name)
  r.ImGui_DrawList_AddRectFilled(fdl, mx + 12, my + 6, mx + 24 + tw, my + 26, 0x2A2A2AEE, 3)
  r.ImGui_DrawList_AddRect(fdl, mx + 12, my + 6, mx + 24 + tw, my + 26, S.drop_hit and C.accent or C.dev_edge, 3, 0, 1)
  r.ImGui_DrawList_AddText(fdl, mx + 18, my + 9, C.text, d.name)
  if not r.ImGui_IsMouseDown(ctx, 0) then
    local t = S.drop_hit
    S.dnd = nil
    if t then H.later(function() M.move_fx(tr, d.g, t) end) end
  end
end
-- A plug-in dragged from TK FX Browser, its Mini or Workbench's plug-in browser. They publish
-- the drag (ExtState TKFXB drag_fx: the names, one per line) and, on release, add to the track
-- named in TKMIX rack_target unless TKFXB drag_consumed is "1" (the protocol of TK Mixer's rack).
-- Over a "+" or a pad, rack_target names no track ("TKBIT|-1"), so a browser that sees the
-- release first adds nothing; this panel adds at the exact place and sets drag_consumed, so a
-- browser that sees the release later adds nothing either. Docking makes no difference.
S.fxslots = {}
-- where the mouse is over: a "+" (S.fxslots) or a pad (S.padrects), as { t, key }
function D.drop_at(x, y)
  for _, sl in ipairs(S.fxslots) do
    if x >= sl[1] and x < sl[3] and y >= sl[2] and y <= sl[4] then return { t = sl[5], key = sl[6] } end
  end
  for _, pr in ipairs(S.padrects or {}) do
    if x >= pr[1] and x < pr[3] and y >= pr[2] and y < pr[4] then
      return { t = { kind = "pad", cg = pr[5], note = pr[6] }, key = "pad:" .. pr[5] .. ":" .. pr[6] }
    end
  end
end
-- a drag out of the browser's list (this script's own): the ghost under the mouse, the place lit,
-- added there when the mouse is let go (our devices not on a pad)
function D.br_drag(tr)
  local bd = S.brdrag
  if not bd then return false end
  local e = bd.e
  S.xfx_on = true
  local mx, my = r.ImGui_GetMousePos(ctx)
  local hit = D.drop_at(mx, my)
  if hit and e.loc == "Devices" and hit.t.kind == "pad" then hit = nil end
  S.fxkey = hit and hit.key or nil
  local fdl = r.ImGui_GetForegroundDrawList(ctx)
  local t = e.name .. (hit and "" or "   (drop it on a + or a pad)")
  local tw = r.ImGui_CalcTextSize(ctx, t)
  r.ImGui_DrawList_AddRectFilled(fdl, mx + 14, my + 8, mx + 50 + tw, my + 30, 0x262626EE, 4)
  r.ImGui_DrawList_AddRect(fdl, mx + 14, my + 8, mx + 50 + tw, my + 30, hit and C.accent or 0x4C4C4CFF, 4, 0, 1)
  U.i_entry(fdl, mx + 20, my + 11, 16, e)
  r.ImGui_DrawList_AddText(fdl, mx + 42, my + 12, C.text, t)
  if not r.ImGui_IsMouseDown(ctx, 0) then
    S.brdrag, S.xfx_on, S.fxkey = nil, false, nil
    if hit and r.GetTrackGUID(tr) == bd.track then
      local target = hit.t
      BR.touch(e)
      H.later(function()
        if e.loc == "Devices" then M.add_at(tr, target, e.maker)
        elseif e.kind == "chain" then M.chain_load(tr, target, e.add)
        else M.add_dropped(tr, target, { e.add }) end
      end)
    end
  end
  return true
end
function D.fx_drag(tr)
  if D.br_drag(tr) then return end
  local st = S.xfx_st or {}
  S.xfx_st = st
  local drag = r.GetExtState("TKFXB", "drag_fx")
  local down
  if r.JS_Mouse_GetState then down = (r.JS_Mouse_GetState(1) & 1) == 1 else down = r.ImGui_IsMouseDown(ctx, 0) end
  local released = st.down and not down
  st.down = down
  if drag ~= "" and (st.prev or "") == "" then r.DeleteExtState("TKFXB", "drag_consumed", false) end
  st.prev = drag
  if drag ~= "" then st.payload = drag end
  S.xfx_on = st.payload ~= nil
  if not st.payload then return end
  local x, y = r.GetMousePosition()
  if r.ImGui_PointConvertNative then x, y = r.ImGui_PointConvertNative(ctx, x, y, false) end
  local hit
  for _, sl in ipairs(S.fxslots) do
    if x >= sl[1] and x < sl[3] and y >= sl[2] and y <= sl[4] then hit = { t = sl[5], key = sl[6] } break end
  end
  if not hit then
    for _, pr in ipairs(S.padrects or {}) do
      if x >= pr[1] and x < pr[3] and y >= pr[2] and y < pr[4] then
        hit = { t = { kind = "pad", cg = pr[5], note = pr[6] }, key = "pad:" .. pr[5] .. ":" .. pr[6] }
        break
      end
    end
  end
  S.fxkey = hit and hit.key or nil
  if hit and not released then
    r.SetExtState("TKMIX", "rack_target", "TKBIT|-1", false)
    st.mine = true
  elseif st.mine and not hit then
    r.DeleteExtState("TKMIX", "rack_target", false)
    st.mine = nil
  end
  if released or (drag == "" and not down) then
    local payload = st.payload
    st.payload, S.fxkey, S.xfx_on = nil, nil, false
    if not (released and hit) then return end
    local names = {}
    for nm in payload:gmatch("[^\r\n]+") do
      nm = nm:gsub("^%s+", ""):gsub("%s+$", "")
      if nm ~= "" then names[#names + 1] = nm end
    end
    if #names == 0 then return end
    r.SetExtState("TKFXB", "drag_consumed", "1", false)
    r.DeleteExtState("TKFXB", "drag_fx", false)
    if st.mine then r.DeleteExtState("TKMIX", "rack_target", false); st.mine = nil end
    local t = hit.t
    H.later(function() M.add_dropped(tr, t, names) end)
  end
end
-- the dragged plug-ins (names) at target t: between the track's devices, into a chain or a layer
-- at that place, or on a Drum Machine pad (an empty one gets its chain)
function M.add_dropped(tr, t, names)
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for i, nm in ipairs(names) do
    if t.kind == "top" then
      local fi = r.TrackFX_AddByName(tr, nm, false, -1000 - (t.pos + i - 1))
      if fi < 0 then H.say("could not add " .. nm) end
    elseif t.kind == "chain" then
      M.add_into_chain(tr, t.cg, t.pos + i - 1, nm)
    elseif t.kind == "layer" then
      M.add_into_layer(tr, t.cg, t.k, t.pos + i - 1, nm)
    elseif t.kind == "pad" then
      local c = F.at(tr, t.cg)
      local p = c and M.pads(tr, M.layers(tr, c))[t.note]
      if p then M.add_into_layer(tr, t.cg, p.k, 1000, nm)        -- (the end of its chain)
      else M.add_pad(tr, t.cg, t.note, nm) end
      S.dsel[t.cg] = t.note
    end
  end
  r.PreventUIRefresh(-1)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, #names == 1 and ("Devices: add " .. names[1]) or "Devices: add plug-ins", -1)
  F.scan(tr, true)
end

if TKBIT_TEST then TKBIT_TEST.M, TKBIT_TEST.F, TKBIT_TEST.H, TKBIT_TEST.D, TKBIT_TEST.S, TKBIT_TEST.RC = M, F, H, D, S, RC end

---------------------------------------------------------------- the device menu (right-click)
-- Bitwig's: the name in orange, Active, Group, a row of CUT COPY PASTE DUPL. DELETE, what to show

-- where a pasted device goes: right after device g, in the same list
function M.after(tr, g)
  local _, par, si = F.find(tr, g)
  if not si then return nil end
  if not par then return { kind = "top", pos = si + 1 } end
  local pg = r.TrackFX_GetFXGUID(tr, par)
  if M.ct_kind(tr, pg) == "chain" then return { kind = "chain", cg = pg, pos = si + 1 } end
  local _, gp, k = F.find(tr, pg)
  if not gp then return nil end
  return { kind = "layer", cg = r.TrackFX_GetFXGUID(tr, gp), k = k, pos = si + 1 - M.layer_off(tr, par) }
end

-- What makes a container one of ours is kept in the track per GUID (its kind, its folding, the
-- selector's link, Select the pad you play, the joker, its remote pages). A copy gets new GUIDs,
-- at every depth, so this goes over the source and the copy together (they have the same shape)
-- and copies each one. The gmem slots (selector, drum, XY, link) are not copied: the copy makes
-- its own, so the two don't play into each other.
local COPY_MARKS = { "TKBIT_CT_", "TKBIT_CHIDE_", "TKBIT_FOLD_", "TKBIT_SLINK_", "TKBIT_DFOLLOW_", "TKBIT_JOKER_" }
function M.marks_of(tr, a)
  local g = r.TrackFX_GetFXGUID(tr, a)
  if not g then return nil end
  local key = g:gsub("[{}]", "")
  local m = { vals = {}, pages = RC.data.plugins["CT:" .. g], kids = {} }
  for _, pre in ipairs(COPY_MARKS) do
    local _, v = r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. pre .. key, "", false)
    if v and v ~= "" then m.vals[pre] = v end
  end
  for k = 0, (F.ccount(tr, a) or 0) - 1 do
    local b = F.citem(tr, a, k)
    m.kids[k + 1] = b and M.marks_of(tr, b) or false
  end
  return m
end
function M.marks_to(tr, a, m)
  local g = m and r.TrackFX_GetFXGUID(tr, a)
  if not g then return end
  local key = g:gsub("[{}]", "")
  for pre, v in pairs(m.vals) do
    r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. pre .. key, v, true)
  end
  S.ctc[g], S.fold[g], S.slink[g], S.dfollow[g] = nil, nil, nil, nil     -- (read again)
  if m.pages then RC.data.plugins["CT:" .. g] = J.dec(J.enc(m.pages)); S.marks_saved = true end
  for k, km in ipairs(m.kids) do
    local b = km and F.citem(tr, a, k - 1)
    if b then M.marks_to(tr, b, km) end
  end
end

-- paste clip { tr, g, cut } to target t: a cut on this track is a move; otherwise a copy (or a
-- move from the other track) to the end of the track, then moved to t
function M.paste(tr, clip, t)
  if not clip or not t then return end
  if clip.cut and clip.tr == tr then
    M.move_fx(tr, clip.g, t)
    S.clip = nil
    return
  end
  if not r.ValidatePtr(clip.tr, "MediaTrack*") then H.say("the copied device's track is gone"); S.clip = nil; return end
  local src = F.find(clip.tr, clip.g)
  if not src then H.say("the copied device is gone"); S.clip = nil; return end
  r.Undo_BeginBlock2(0)
  local marks = M.marks_of(clip.tr, src)          -- (before the copy: a cut from another track takes it)
  local n = r.TrackFX_GetCount(tr)
  r.TrackFX_CopyToTrack(clip.tr, src, tr, n, clip.cut and true or false)
  local ng = r.TrackFX_GetFXGUID(tr, r.TrackFX_GetCount(tr) - 1)
  -- the copy is one of ours too, at every depth, with its remote pages (a plug-in's pages are
  -- kept per plug-in name, so a copy has them already)
  S.marks_saved = nil
  if ng and marks then M.marks_to(tr, r.TrackFX_GetCount(tr) - 1, marks) end
  if S.marks_saved then RC.save() end
  if ng and not (t.kind == "top" and t.pos >= n) then M.move_fx(tr, ng, t) end
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: paste device", -1)
  if clip.cut then S.clip = nil end
  F.scan(tr, true)
end

-- delete device g (anywhere), with its own modulators
function M.delete_fx(tr, g)
  r.Undo_BeginBlock2(0)
  for _, e in ipairs(M.mapped_mods(g)) do        -- its modulation, on the top container
    local R = F.index(tr, e[1])
    if R then
      M.unroute(tr, R, e[2], true)
      r.TrackFX_GetNamedConfigParm(tr, R, "param." .. e[2] .. ".container_map.delete")
    end
  end
  for _, lg in ipairs(S.owned[g] or {}) do M.delete_lfo(tr, lg) end
  S.owned[g] = nil
  local snap = M.links_snap(tr)
  local a = F.find(tr, g)
  if a then r.TrackFX_Delete(tr, a) end
  M.links_fix(tr, snap)
  M.sync_all(tr)
  r.Undo_EndBlock2(0, "Devices: delete device", -1)
  if S.guid == g then S.guid = nil end
  if S.clip and S.clip.g == g then S.clip = nil end
  F.scan(tr, true)
  M.remap_tidy(tr)
end

-- Group (Ctrl+G in Bitwig): put a track-level device into a new Chain
function M.group(tr, g)
  local i = F.index(tr, g)
  if not i then H.say("only a device on the track itself can be grouped"); return end
  local why = M.move_refusal(tr, g, { kind = "chain", cg = "" }, M.links_snap(tr))
  if why then H.say(why); return end
  M.add_chain(tr, i)
  local cg = S.guid
  if cg and cg ~= g then M.move_fx(tr, g, { kind = "chain", cg = cg, pos = 0 }) end
end

-- the icons of the menu's row
function U.mi_icon(dl, kind, cx, cy, col, bg)
  if kind == "cut" then
    r.ImGui_DrawList_AddCircle(dl, cx - 3.5, cy + 4, 2.2, col, 10, 1.4)
    r.ImGui_DrawList_AddCircle(dl, cx + 3.5, cy + 4, 2.2, col, 10, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx - 2.2, cy + 2.2, cx + 3, cy - 6, col, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx + 2.2, cy + 2.2, cx - 3, cy - 6, col, 1.4)
  elseif kind == "copy" then
    r.ImGui_DrawList_AddRect(dl, cx - 2, cy - 6, cx + 5, cy + 2, col, 1, 0, 1.3)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 3, cx + 2, cy + 5, col, 1)
  elseif kind == "paste" then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 4, cx + 5, cy + 6, col, 1)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 2.5, cy - 6, cx + 2.5, cy - 2, bg, 1)
    r.ImGui_DrawList_AddRect(dl, cx - 2.5, cy - 6, cx + 2.5, cy - 2, col, 1, 0, 1.2)
  elseif kind == "dupl" then
    r.ImGui_DrawList_AddRect(dl, cx - 2, cy - 6, cx + 5, cy + 1, col, 1, 0, 1.3)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 5, cy - 3, cx + 3, cy + 5, col, 1)
    r.ImGui_DrawList_AddLine(dl, cx - 3.5, cy + 1, cx + 1.5, cy + 1, bg, 1.4)
    r.ImGui_DrawList_AddLine(dl, cx - 1, cy - 1.5, cx - 1, cy + 3.5, bg, 1.4)
  elseif kind == "delete" then
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 6, col, 16)
    r.ImGui_DrawList_AddLine(dl, cx - 2.8, cy - 2.8, cx + 2.8, cy + 2.8, bg, 1.6)
    r.ImGui_DrawList_AddLine(dl, cx + 2.8, cy - 2.8, cx - 2.8, cy + 2.8, bg, 1.6)
  elseif kind == "group" then
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 3.5, cy - 2.5, cx - 0.5, cy + 2.5, col)
    r.ImGui_DrawList_AddRectFilled(dl, cx + 0.5, cy - 2.5, cx + 3.5, cy + 2.5, col)
  elseif kind == "window" then
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy - 5, cx + 6, cy - 2, col)
  elseif kind == "rename" then
    r.ImGui_DrawList_AddLine(dl, cx - 5, cy + 5, cx + 4, cy - 4, col, 2)
    r.ImGui_DrawList_AddLine(dl, cx - 6, cy + 6, cx - 4, cy + 6, col, 1.4)
  end
end

local MENU_W = 236
-- the menu of device g (FX address i); ct = a container, nested = inside one
function D.devmenu(tr, i, g, name, ct, nested)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), 0x262626FF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), 0x3C3C3CFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Separator(), 0x3A3A3AFF)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x3A3A3AFF)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 6, 3)
  local open = r.ImGui_BeginPopup(ctx, "##devmenu")
  if open then
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    local on = r.TrackFX_GetEnabled(tr, i)
    -- a row: a check or an icon at the left, the label, the shortcut at the right
    local function item(id, label, check, icon, short, enabled)
      local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
      if enabled == false then r.ImGui_BeginDisabled(ctx) end
      local hit = r.ImGui_Selectable(ctx, "##" .. id, false, 0, MENU_W, 20)
      if enabled == false then r.ImGui_EndDisabled(ctx) end
      local col = enabled == false and C.dim or C.text
      if check then
        r.ImGui_DrawList_AddLine(pdl, x0 + 5, y0 + 10, x0 + 8.5, y0 + 14, col, 2)
        r.ImGui_DrawList_AddLine(pdl, x0 + 8.5, y0 + 14, x0 + 15, y0 + 5, col, 2)
      elseif icon then
        U.mi_icon(pdl, icon, x0 + 10, y0 + 10, enabled == false and C.dim or C.label, 0x262626FF)
      end
      r.ImGui_DrawList_AddTextEx(pdl, font_bold, 13, x0 + 24, y0 + 3, col, label)
      if short then
        local tw = r.ImGui_CalcTextSize(ctx, short)
        r.ImGui_DrawList_AddText(pdl, x0 + MENU_W - tw - 4, y0 + 3, C.dim, short)
      end
      return hit and enabled ~= false
    end
    -- the name
    r.ImGui_PushFont(ctx, font_bold, 11)
    U.text_col(C.accent, name:upper())
    r.ImGui_PopFont(ctx)
    if item("active", "Active", on) then r.TrackFX_SetEnabled(tr, i, not on) end
    r.ImGui_Separator(ctx)
    if item("group", "Group into Chain", false, "group", "Ctrl+G", not nested) then
      H.later(function() M.group(tr, g) end)
    end
    if item("rename", "Rename...", false, "rename") then S.dren = { g = g, buf = name }; S.dren_open = true end
    if item("replace", "Replace...", false, nil) then
      local t = M.after(tr, g)                       -- (right after it: the new one, then the old one goes)
      if t then M.browse(tr, t, { replace = g, name = name }) end
    end
    -- (a plug-in of any kind: from now on a modulator among the track's own, the strip's arrow)
    if not ct and not nested and item("asmod", "Use as modulator", false, nil) then
      H.later(function() M.ext_make(tr, F.index(tr, g) or i, "TRACK") end)
    end
    if not ct and not nested and r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "This plug-in becomes a modulator (with the track's own, under the track strip's arrow):\npick which of its parameters are outputs, then route them. Its Wet goes to 0, so it changes no sound.")
    end
    if item("chsave", "Save as FX chain...", false, nil, nil, not nested) then
      H.later(function() M.dev_save(tr, g) end)
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, nested and "Only a device on the track itself (or a whole container)"
        or "This device with its modulators as an FX chain (FXChains folder).\nIt shows in the Bit browser at FX Chains.")
    end
    if item("trsave", "Save all devices as FX chain...", false, nil) then
      H.later(function() M.track_save(tr) end)
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "The track's whole chain with all of its modulation as an FX chain\n(as the Inspector's Save as FX chain...)")
    end
    r.ImGui_Separator(ctx)
    -- CUT COPY PASTE DUPL. DELETE
    local bw, bh = (MENU_W - 4 * 4) / 5, 38
    local acts = { { "cut", "CUT" }, { "copy", "COPY" }, { "paste", "PASTE" }, { "dupl", "DUPL." }, { "delete", "DELETE" } }
    for n, a in ipairs(acts) do
      if n > 1 then r.ImGui_SameLine(ctx, 0, 4) end
      local x0, y0 = r.ImGui_GetCursorScreenPos(ctx)
      local en = a[1] ~= "paste" or S.clip ~= nil
      local hit = r.ImGui_InvisibleButton(ctx, "##mi" .. a[1], bw, bh)
      local hov = r.ImGui_IsItemHovered(ctx) and en
      if hov then r.ImGui_DrawList_AddRectFilled(pdl, x0, y0, x0 + bw, y0 + bh, 0x3C3C3CFF, 3) end
      local col = en and (hov and C.text or C.label) or 0x555555FF
      U.mi_icon(pdl, a[1], x0 + bw / 2, y0 + 12, col, hov and 0x3C3C3CFF or 0x262626FF)
      r.ImGui_PushFont(ctx, font_bold, 9)
      local tw = r.ImGui_CalcTextSize(ctx, a[2])
      r.ImGui_PopFont(ctx)
      r.ImGui_DrawList_AddTextEx(pdl, font_bold, 9, x0 + (bw - tw) / 2, y0 + 25, col, a[2])
      if hit and en then
        local k = a[1]
        if k == "cut" then S.clip = { tr = tr, g = g, cut = true }
        elseif k == "copy" then S.clip = { tr = tr, g = g, cut = false }
        elseif k == "paste" then local clip = S.clip; H.later(function() M.paste(tr, clip, M.after(tr, g)) end)
        elseif k == "dupl" then H.later(function() M.paste(tr, { tr = tr, g = g, cut = false }, M.after(tr, g)) end)
        elseif k == "delete" then H.later(function() M.delete_fx(tr, g) end)
        end
        r.ImGui_CloseCurrentPopup(ctx)
      end
    end
    r.ImGui_Separator(ctx)
    local folded = D.folded(tr, g)
    if item("main", "Show Main Panel", not folded) then D.set_fold(tr, g, not folded) end
    if item("remote", "Show Remote Controls", S.vr[g]) then S.vr[g] = not S.vr[g]; D.set_fold(tr, g, false) end
    if item("mods", "Show Modulators", S.vm[g]) then
      S.vm[g] = not S.vm[g]; D.set_fold(tr, g, false)
    end
    r.ImGui_Separator(ctx)
    local wopen = r.TrackFX_GetOpen(tr, i)
    if item("window", wopen and "Close Plug-in Window" or "Open Plug-in Window", false, "window") then
      r.TrackFX_Show(tr, i, wopen and 2 or 3)
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_PopStyleVar(ctx, 2)
  r.ImGui_PopStyleColor(ctx, 4)
  -- rename
  if S.dren_open and S.dren and S.dren.g == g then S.dren_open = nil; r.ImGui_OpenPopup(ctx, "##devren") end
  if r.ImGui_BeginPopup(ctx, "##devren") then
    local m = S.dren
    if m and m.g == g then
      if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
      r.ImGui_SetNextItemWidth(ctx, 180)
      local chg, buf = r.ImGui_InputText(ctx, "##devrenbuf", m.buf)
      if chg then m.buf = buf end
      if r.ImGui_IsItemDeactivatedAfterEdit(ctx) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
        r.TrackFX_SetNamedConfigParm(tr, i, "renamed_name", m.buf)
        S.namec[g] = nil
        r.Undo_OnStateChangeEx2(0, "Devices: rename device", 2, -1)
        r.ImGui_CloseCurrentPopup(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

-- "+" inside a container: the plug-in picker; onpick(name) runs after the frame
function D.inplus(tr, id, x, y, h, target, onpick, inst)
  D.drop_slot(x, y, h, target)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, id, GAP, h) then M.browse(tr, target, { onpick = onpick, inst = inst }) end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, id .. "m") end
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov then r.ImGui_SetTooltip(ctx, "Add a device here: click for the browser, right-click for the quick menu") end
  U.plus(r.ImGui_GetWindowDrawList(ctx), x + GAP / 2, y + h / 2, hov and 0x7CB8E8FF or 0x3F7DB0FF)   -- (Bitwig: blue inside a container)
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    if r.ImGui_MenuItem(ctx, "Browse...") then M.browse(tr, target, { onpick = onpick, inst = inst }) end
    D.add_items(tr, target)
    r.ImGui_EndPopup(ctx)
  end
  if S.pickopen == id then S.pickopen = nil; r.ImGui_OpenPopup(ctx, id .. "p") end
  D.fxpicker(tr, id .. "p", function(name) H.later(function() onpick(name) end) end, inst)
end
function D.cplus(tr, id, x, y, h, onpick, target)
  D.inplus(tr, id, x, y, h, target, onpick)
end

-- "+" inside a layer's chain: plug-in, Bit EQ or a container, at that place
function D.lplus(tr, cg, k, pos, x, y, h)
  local ck = S.ctc[cg]
  D.inplus(tr, "##lplus" .. k .. "_" .. pos, x, y, h, { kind = "layer", cg = cg, k = k, pos = pos },
    function(name) M.add_into_layer(tr, cg, k, pos, name) end,
    (ck == "instlayer" or ck == "instselector" or ck == "drum" or ck == "xyinst") and pos == 0 and not S.ilshow[cg])
end

-- an item of a chain or a layer: a container as a container (with its own chain after it), else a
-- device
function D.anydev(tr, a, x, y, h)
  local g = r.TrackFX_GetFXGUID(tr, a)
  local ck = g and M.ct_kind(tr, g)
  if ck == "chain" then return D.chainbox(tr, a, x, y, h) end
  if ck and ck ~= "ilfx" then return D.fxlayer(tr, a, x, y, h) end
  return D.device(tr, a, x, y, h, true)
end

-- the track-type icons of the track strip (Bitwig's: a crown, a group, keys, a wave)
function U.tracktype(dl, cx, cy, kind, col)
  if kind == "master" then
    r.ImGui_DrawList_PathLineTo(dl, cx - 6, cy + 4)
    r.ImGui_DrawList_PathLineTo(dl, cx - 6, cy - 3)
    r.ImGui_DrawList_PathLineTo(dl, cx - 3, cy)
    r.ImGui_DrawList_PathLineTo(dl, cx, cy - 5)
    r.ImGui_DrawList_PathLineTo(dl, cx + 3, cy)
    r.ImGui_DrawList_PathLineTo(dl, cx + 6, cy - 3)
    r.ImGui_DrawList_PathLineTo(dl, cx + 6, cy + 4)
    r.ImGui_DrawList_PathFillConvex(dl, col)
  elseif kind == "group" then
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 4, cy + 3, col, 1, 0, 1.2)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 3, cy - 2, cx + 7, cy + 6, col, 1)
  elseif kind == "instrument" then
    r.ImGui_DrawList_AddRectFilled(dl, cx - 7, cy - 5, cx + 7, cy + 5, col, 1)
    for k = 1, 3 do
      local kx = cx - 7 + k * 3.5
      r.ImGui_DrawList_AddLine(dl, kx, cy - 5, kx, cy + 5, C.dev_strip, 1)
    end
    for _, kx in ipairs({ -3.5, 0, 3.5 }) do
      r.ImGui_DrawList_AddRectFilled(dl, cx + kx - 1.2, cy - 5, cx + kx + 1.2, cy + 0.5, C.dev_strip)
    end
  else
    local pts = { -7, 0, -5, -4, -3, 3, -1, -5, 1, 5, 3, -3, 5, 2, 7, 0 }
    for m = 1, #pts, 2 do r.ImGui_DrawList_PathLineTo(dl, cx + pts[m], cy + pts[m + 1]) end
    r.ImGui_DrawList_PathStroke(dl, col, 0, 1.4)
  end
end

-- what kind of track this is, by what is on it: master; a folder (group); MIDI when its first
-- item is MIDI, audio when it is audio; no items: a MIDI record input or an instrument = MIDI.
-- (TrackFX_GetInstrument alone was wrong: REAPER counts effects that take MIDI as instruments.)
function D.track_kind(tr)
  if tr == r.GetMasterTrack(0) then return "master" end
  if r.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then return "group" end
  local item = r.GetTrackMediaItem(tr, 0)
  local take = item and r.GetActiveTake(item)
  if take then return r.TakeIsMIDI(take) and "instrument" or "audio" end
  local rec = r.GetMediaTrackInfo_Value(tr, "I_RECINPUT")
  if rec >= 4096 then return "instrument" end
  return r.TrackFX_GetInstrument(tr) >= 0 and "instrument" or "audio"
end

-- the track at the start of the row: its colour above and below, the name upwards
function D.trackcol(tr)
  local nc = r.GetTrackColor(tr)
  if nc and nc & 0x1000000 ~= 0 then
    local R, G, B = r.ColorFromNative(nc & 0xFFFFFF)
    return (R << 24) | (G << 16) | (B << 8) | 0xFF
  end
  return C.track
end
function D.trackstrip(tr, x, y, h)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local col = D.trackcol(tr)
  local sw = STRIP + 4
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + sw, y + h, C.dev_strip)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + sw, y + 3, col)
  r.ImGui_DrawList_AddRectFilled(dl, x, y + h - 3, x + sw, y + h, col)
  -- what kind of track (REAPER knows): master, a folder (group), one with an instrument, audio
  local kind = D.track_kind(tr)
  U.tracktype(dl, x + sw / 2, y + 15, kind, C.text)
  local _, name = r.GetTrackName(tr)
  U.vcenter(dl, x + sw / 2 - 4.5, y + 28, y + h - 34, name, C.text, 1.5, 1.6)
  local nm = #(S.owned.TRACK or {})
  if D.sicon("##tmod", x + 2, y + h - 26, U.i_mod, S.vm.TRACK, (kind == "master" and "Project" or "Track")
    .. " modulators" .. (nm > 0 and (" (" .. nm .. ")") or "") .. "\n(route them to other tracks too)", dl) then
    S.vm.TRACK = not S.vm.TRACK
  end
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##trackstrip", sw, math.max(1, h - 30))
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, name .. "  (" .. (kind == "instrument" and "MIDI" or kind) .. " track)") end
end

-- "+" between the devices: REAPER's FX browser
function D.plus(k, x, y, h, tr)
  D.drop_slot(x, y, h, { kind = "top", pos = k })
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if r.ImGui_InvisibleButton(ctx, "##plus" .. k, GAP, h) and tr then M.browse(tr, { kind = "top", pos = k }) end
  if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##plusmenu" .. k) end
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov then r.ImGui_SetTooltip(ctx, "Add a device here: click for the browser, right-click for the quick menu (paste, ...)") end
  U.plus(r.ImGui_GetWindowDrawList(ctx), x + GAP / 2, y + h / 2, hov and C.text or C.dim)
  if r.ImGui_BeginPopup(ctx, "##plusmenu" .. k) then
    if tr and r.ImGui_MenuItem(ctx, "Browse...") then M.browse(tr, { kind = "top", pos = k }) end
    if r.ImGui_MenuItem(ctx, "REAPER's FX browser") then r.Main_OnCommand(40271, 0) end
    if tr then D.add_items(tr, { kind = "top", pos = k }) end
    r.ImGui_EndPopup(ctx)
  end
end

-- something new where a "+" stands (target t: on the track, or in a chain / a layer): made on the
-- track (maker(pos)), then, for a place inside a container, moved there (makers set S.guid)
function M.add_at(tr, t, maker)
  if t.kind == "top" then maker(t.pos) return end
  S.guid = nil
  maker(r.TrackFX_GetCount(tr))
  local g = S.guid
  if g then M.move_fx(tr, g, t) end
end
-- the "+" menus' Bit EQ and containers, for target t
function D.add_items(tr, t)
  local function add(label, maker)
    if r.ImGui_MenuItem(ctx, label) then H.later(function() M.add_at(tr, t, maker) end) end
  end
  local clip = S.clip
  if clip then                                   -- what was cut or copied, here
    local cn = r.ValidatePtr(clip.tr, "MediaTrack*") and F.find(clip.tr, clip.g) and F.name(clip.tr, F.find(clip.tr, clip.g)) or "device"
    if r.ImGui_MenuItem(ctx, "Paste " .. cn) then H.later(function() M.paste(tr, clip, t) end) end
    r.ImGui_Separator(ctx)
  end
  add("Bit EQ", function(p) M.add_eq(tr, p) end)
  add("Bit Compressor", function(p) M.add_notefx(tr, p, "comp") end)
  add("Bit Limiter", function(p) M.add_notefx(tr, p, "lim") end)
  add("Bit Sampler", function(p) M.add_sampler(tr, p) end)
  add("Bit Step Seq", function(p) M.add_steps(tr, p) end)
  add("Bit Note Echo", function(p) M.add_notefx(tr, p, "echo") end)
  add("Bit Arpeggiator", function(p) M.add_notefx(tr, p, "arp") end)
  add("Bit Multi-note", function(p) M.add_notefx(tr, p, "multi") end)
  add("Bit Strum", function(p) M.add_notefx(tr, p, "strum") end)
  add("Bit Note Latch", function(p) M.add_notefx(tr, p, "latch") end)
  add("Bit Note Length", function(p) M.add_notefx(tr, p, "length") end)
  r.ImGui_Separator(ctx)
  U.text_col(C.accent, "CONTAINERS")
  add("FX Layer", function(p) M.add_fxlayer(tr, p) end)
  add("Chain", function(p) M.add_chain(tr, p) end)
  add("Mid-Side Split", function(p) M.add_split(tr, p, "midside") end)
  add("Stereo Split", function(p) M.add_split(tr, p, "leftright") end)
  add("Multiband FX-2", function(p) M.add_split(tr, p, "mb2") end)
  add("Multiband FX-3", function(p) M.add_split(tr, p, "mb3") end)
  add("FX Selector", function(p) M.add_selector(tr, p) end)
  add("Drum Machine", function(p) M.add_drum(tr, p) end)
  if r.ImGui_BeginMenu(ctx, "Drum Machine from a kit") then
    D.kit_items(function(f) H.later(function() M.add_at(tr, t, function(p) M.kit_load(tr, p, f) end) end) end)
    r.ImGui_EndMenu(ctx)
  end
  add("Note FX Layer", function(p) M.add_fxlayer(tr, p, "notelayer") end)
  add("Note FX Selector", function(p) M.add_selector(tr, p, "noteselector") end)
  add("XY FX", function(p) M.add_xy(tr, p, "xyfx") end)
  add("XY Instrument", function(p) M.add_xy(tr, p, "xyinst") end)
  add("Instrument Layer", function(p) M.add_fxlayer(tr, p, "instlayer") end)
  add("Instrument Selector", function(p) M.add_selector(tr, p, "instselector") end)
end

local MARGIN = 6
function D.row(tr)
  local x0, y = r.ImGui_GetCursorScreenPos(ctx)
  local aw, ah = r.ImGui_GetContentRegionAvail(ctx)
  -- the same margin above and below the devices (as Bitwig); the horizontal scrollbar's room
  -- (8 px) only when last frame's row did not fit
  -- the horizontal scrollbar's room (8 px) is kept free all the time, so the row does not jump
  -- when the bar comes or goes: while the bar is there, ImGui already takes its room off the
  -- height we get; while it is not, we leave it free ourselves
  -- Now the bar is 16 px (see "##row") and takes the place of the bottom margin: the devices keep
  -- one height whether it shows or not (the full height = what ImGui gives plus the bar when shown)
  local full = ah + (r.ImGui_GetScrollMaxX(ctx) > 0 and 16 or 0)
  y = y + MARGIN
  local h = math.max(120, full - MARGIN - 16 - 1)
  S.drop_hit = nil
  S.padrects, S.fxslots, S.eqslots, S.smprects = {}, {}, {}, {}
  if not S.eq_inst then S.eq_inst = true; M.install("eq") end
  D.trackstrip(tr, x0, y, h)
  local x = x0 + STRIP + 4
  if S.vm.TRACK then                          -- the track's own modulators, beside its strip
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local tw = D.modpanes_w(tr, "TRACK")
    r.ImGui_PushID(ctx, "trackmods")
    r.ImGui_DrawList_AddRectFilled(dl, x + 3, y, x + tw + 5, y + h, C.dev, 6)
    D.modpanes(tr, "TRACK", x + 4, y, h, dl)
    r.ImGui_DrawList_AddRect(dl, x + 3, y, x + tw + 5, y + h, C.dev_edge, 6, 0, 1.5)
    r.ImGui_PopID(ctx)
    x = x + tw + 6
  end
  local n = r.TrackFX_GetCount(tr)
  for i = 0, n - 1 do
    local fg = r.TrackFX_GetFXGUID(tr, i)
    if not S.lfo_owner[fg] and not S.hidden[fg] and not M.smp_tail(tr, i > 0 and i - 1 or nil, i) then
      D.plus(i, x, y, h, tr)
      x = x + GAP
      local ck = M.ct_kind(tr, fg)
      if ck == "fxlayer" or ck == "selector" or ck == "instlayer" or ck == "instselector" or ck == "drum"
        or ck == "notelayer" or ck == "noteselector"
        or ck == "xyfx" or ck == "xyinst" or SPLITS[ck] then
        x = x + D.fxlayer(tr, i, x, y, h)
      elseif ck == "chain" then
        x = x + D.chainbox(tr, i, x, y, h)
      else
        x = x + D.device(tr, i, x, y, h)
      end
    end
  end
  D.plus(n, x, y, h, tr)
  x = x + GAP
  D.drag_end(tr)
  D.tk_drag(tr)
  D.fx_drag(tr)
  S.row_w = x - x0
  r.ImGui_SetCursorScreenPos(ctx, x0, y)
  r.ImGui_Dummy(ctx, x - x0, h)      -- (no margin below: the scrollbar's room is there; more = a vertical wobble)
end

---------------------------------------------------------------- the window
function D.empty(text)
  local w, h = r.ImGui_GetContentRegionAvail(ctx)
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  local x, y = r.ImGui_GetCursorPos(ctx)
  r.ImGui_SetCursorPos(ctx, x + math.max(0, (w - tw) / 2), y + math.max(0, (h - th) / 2))
  U.text_col(C.label, text)
end

local STYLE = {
  { r.ImGui_Col_WindowBg, C.bg }, { r.ImGui_Col_ChildBg, 0x00000000 }, { r.ImGui_Col_Text, C.text },
  { r.ImGui_Col_Border, C.line }, { r.ImGui_Col_FrameBg, C.field }, { r.ImGui_Col_FrameBgHovered, 0x1A1A1AFF },
  { r.ImGui_Col_FrameBgActive, 0x222222FF }, { r.ImGui_Col_Header, 0x3E1A04FF },
  { r.ImGui_Col_HeaderHovered, 0x2A2A2AFF }, { r.ImGui_Col_HeaderActive, 0x333333FF },
  { r.ImGui_Col_PopupBg, C.field }, { r.ImGui_Col_TextSelectedBg, 0x56220299 },
  { r.ImGui_Col_ScrollbarBg, 0x0E0E0EFF }, { r.ImGui_Col_ScrollbarGrab, 0x2E2E2EFF },
  { r.ImGui_Col_ScrollbarGrabHovered, 0x3A3A3AFF }, { r.ImGui_Col_ScrollbarGrabActive, C.accent },
  { r.ImGui_Col_ResizeGrip, 0x00000000 }, { r.ImGui_Col_Separator, C.line },
  { r.ImGui_Col_NavHighlight or r.ImGui_Col_NavCursor, C.accent },
  { r.ImGui_Col_TitleBg, 0x1A1A1AFF }, { r.ImGui_Col_TitleBgActive, 0x262626FF },
  { r.ImGui_Col_TitleBgCollapsed, 0x1A1A1AFF },
}
for i = #STYLE, 1, -1 do
  if not STYLE[i][1] then table.remove(STYLE, i) end
end

-- The Inspector's device menu (Bitwig's, as this panel's own): what needs this panel's knowledge
-- of modulators, links and its clipboard comes here as ExtState "insp_cmd" = "cmd|track|device";
-- for the menu's checks the panel publishes "dev_view" (per device of its track: M main panel,
-- R remote controls, O modulators shown) and "dev_clip" (something to paste). "alive": it runs.
function D.insp_poll(tr)
  r.SetExtState("TK Bit Devices", "alive", tostring(r.time_precise()), false)
  local parts = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local g = r.TrackFX_GetFXGUID(tr, i)
    parts[#parts + 1] = g .. "=" .. (D.folded(tr, g) and "" or "M") .. (S.vr[g] and "R" or "") .. (S.vm[g] and "O" or "")
  end
  local view = r.GetTrackGUID(tr) .. ";" .. table.concat(parts, ";")
  if view ~= S.insp_view then S.insp_view = view; r.SetExtState("TK Bit Devices", "dev_view", view, false) end
  H.clip_sync()
  local cmd = r.GetExtState("TK Bit Devices", "insp_cmd")
  if cmd == "" then return end
  r.DeleteExtState("TK Bit Devices", "insp_cmd", false)
  local k, tg, g = cmd:match("^(%w+)|([^|]*)|(.*)$")
  if not k then return end
  if tg ~= r.GetTrackGUID(tr) then H.say("select that track first: the Devices panel works on the selected track"); return end
  local i = F.index(tr, g)
  if not i then return end
  local _, name = r.TrackFX_GetFXName(tr, i, "")
  name = F.name and F.name(tr, i) or name
  if k == "group" then H.later(function() M.group(tr, g) end)
  elseif k == "replace" then local t = M.after(tr, g); if t then M.browse(tr, t, { replace = g, name = name }) end
  elseif k == "asmod" then H.later(function() M.ext_make(tr, i, "TRACK") end)
  elseif k == "chsave" then H.later(function() M.dev_save(tr, g) end)
  elseif k == "cut" then S.clip = { tr = tr, g = g, cut = true }
  elseif k == "copy" then S.clip = { tr = tr, g = g, cut = false }
  elseif k == "paste" then local clip = S.clip; if clip then H.later(function() M.paste(tr, clip, M.after(tr, g)) end) end
  elseif k == "dupl" then H.later(function() M.paste(tr, { tr = tr, g = g, cut = false }, M.after(tr, g)) end)
  elseif k == "delete" then H.later(function() M.delete_fx(tr, g) end)
  elseif k == "main" then D.set_fold(tr, g, not D.folded(tr, g))
  elseif k == "remote" then S.vr[g] = not S.vr[g]; D.set_fold(tr, g, false)
  elseif k == "mods" then S.vm[g] = not S.vm[g]; D.set_fold(tr, g, false)
  end
end
local function frame()
  local tr = F.track()
  if tr ~= S.track then
    S.track, S.guid, S.learn = tr, nil, nil
    S.scan_count, S.scan_t = -1, 0
  end
  if not tr then
    U.head("DEVICES")
    D.empty("No track selected")
    return
  end
  F.scan(tr, false)
  RC.poll(tr)
  D.touch_poll(tr)
  D.insp_poll(tr)
  if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then
    S.learn, S.route, S.route_out, S.route_src = nil, nil, nil, nil
  end
  -- Ctrl+Z / Ctrl+Shift+Z: REAPER's undo and redo (while the panel, or a list of it, has the keys
  -- REAPER does not get them); typing in a field keeps its own
  if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Z(), false) and select(2, H.mods()) and not r.ImGui_IsAnyItemActive(ctx)
    and r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then
    local redo = H.mods()
    H.later(function()
      r.Main_OnCommand(redo and 40030 or 40029, 0)
      local t = F.track()
      if t then F.scan(t, true) end
    end)
  end
  -- Ctrl+G (Bitwig's): the selected device into a new Chain, while the panel has the keys
  if S.guid and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_G(), false) and select(2, H.mods())
    and not r.ImGui_IsAnyItemActive(ctx) and r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then
    local g = S.guid
    if F.index(tr, g) then H.later(function() M.group(tr, g) end)
    else H.say("Group into Chain: a device on the track itself") end
  end
  -- routing stays on across tracks (global modulation): on the source's track the modulator
  -- itself, elsewhere the Global that already carries it (or none yet: the first click makes it)
  if S.route_src then
    if r.GetTrackGUID(tr) == S.route_src.track then
      S.route, S.route_out = S.route_src.lg, S.route_src.out
    else
      local n = M.gslot(S.route_src.track, S.route_src.lg, S.route_src.out)
      local ri = n and M.find_slot_fx(tr, "grecv", n)
      S.route, S.route_out = ri and r.TrackFX_GetFXGUID(tr, ri) or nil, nil
    end
  elseif S.route and not F.index(tr, S.route) then
    S.route = nil
  end
  if not F.index(tr, S.guid) and r.TrackFX_GetCount(tr) > 0 then S.guid = r.TrackFX_GetFXGUID(tr, 0) end
  local _, tname = r.GetTrackName(tr)
  local note = S.msg and r.time_precise() - S.msg_t < 6 and S.msg
  U.head(note and ("NOTE  -  " .. note) or (S.route or S.route_src) and ("ROUTING" .. (S.route_src and (" " .. (S.route_src.label or "")) or "")
      .. "  -  click a parameter and drag for the amount; another track works too (Esc ends)")
    or S.learn and "LEARN  -  move a parameter in the plugin's window, or click one in the list (Esc stops)"
    or ("DEVICES  -  " .. math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")) .. ": " .. tname))
  -- the device row's scrollbar a good deal thicker than the rest (8): easy to grab and drag
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 16)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarGrab(), 0x464646FF)
  local rowopen = r.ImGui_BeginChild(ctx, "##row", 0, 0, 0, r.ImGui_WindowFlags_HorizontalScrollbar())
  r.ImGui_PopStyleColor(ctx)
  r.ImGui_PopStyleVar(ctx)
  if rowopen then
    D.row(tr)
    r.ImGui_EndChild(ctx)
  end
end

local function loop()
  -- ReaImGui throws a context away when a defer cycle passes without it, which happens while
  -- REAPER sits in a modal loop (another script's Windows drag, a file dialog, a long render):
  -- then the window, its fonts and the name images are made again (the window's place and
  -- docking come back from ReaImGui's own settings) instead of the script stopping
  if not r.ImGui_ValidatePtr(ctx, "ImGui_Context*") then
    ctx = r.ImGui_CreateContext("TK Bit Devices")
    font = bit_font()
    r.ImGui_Attach(ctx, font)
    font_bold = bit_font(true)
    r.ImGui_Attach(ctx, font_bold)
    U.vimg, U.vimg_n = {}, 0
  end
  r.ImGui_PushFont(ctx, font, 11)
  for _, c in ipairs(STYLE) do r.ImGui_PushStyleColor(ctx, c[1](), c[2]) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 6, 3)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 4, 2)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 8)
  r.ImGui_SetNextWindowSize(ctx, 1200, 300, r.ImGui_Cond_FirstUseEver())
  if S.dock_to then
    r.ImGui_SetNextWindowDockID(ctx, S.dock_to)
    S.dock_to = nil
  end
  local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar()
    | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  local visible, open = r.ImGui_Begin(ctx, "Devices", true, flags)
  if visible then
    frame()
    H.run_later()
    r.ImGui_End(ctx)
  end
  if M.KEY and M.KEY.watch() then S.gmem = nil end   -- (the project's key to gmem; the spectrum attaches its own again)
  D.kt_window()
  D.help_window()
  BR.pp_tick()
  D.browser()
  if S.close then open = false end
  r.ImGui_PopStyleVar(ctx, 4)
  r.ImGui_PopStyleColor(ctx, #STYLE)
  r.ImGui_PopFont(ctx)
  if open then r.defer(loop) end
end

-- browser-only mode (TK_Theme_Bit_Browser.lua): the browser on its own, for the selected track
-- (after the FX shown in its FX window, else at the end); it ends when the browser closes
local function bloop()
  if not r.ImGui_ValidatePtr(ctx, "ImGui_Context*") then
    ctx = r.ImGui_CreateContext("TK Bit Browser")
    font = bit_font()
    r.ImGui_Attach(ctx, font)
    font_bold = bit_font(true)
    r.ImGui_Attach(ctx, font_bold)
    U.vimg, U.vimg_n, S.brimg = {}, 0, nil
  end
  local tr = r.GetSelectedTrack(0, 0) or (r.GetLastTouchedTrack and r.GetLastTouchedTrack()) or r.GetMasterTrack(0)
  if not TKBIT_STRIP then r.SetExtState("TK Bit Browser", "alive", tostring(r.time_precise()), false) end   -- (a strip's "+" then only selects)
  if not S.br then
    if S.br_started then                          -- (closed: the script ends, after a preset on its way)
      BR.pp_tick()
      if #BR.pp > 0 then r.defer(bloop) end
      return
    end
    S.br_started = true
    M.browse(tr, { kind = "top", pos = r.TrackFX_GetCount(tr) })
  end
  local b = S.br
  b.track = r.GetTrackGUID(tr)
  local vis = r.TrackFX_GetChainVisible(tr)
  b.t = { kind = "top", pos = (vis and vis >= 0) and (vis + 1) or r.TrackFX_GetCount(tr) }
  local _, tn = r.GetTrackName(tr)
  b.dest = "To: " .. tn .. ((vis and vis >= 0) and "  (after the FX shown)" or "")
  r.ImGui_PushFont(ctx, font, 11)
  for _, c in ipairs(STYLE) do r.ImGui_PushStyleColor(ctx, c[1](), c[2]) end
  D.browser()
  H.run_later()
  if M.KEY and M.KEY.watch() then S.gmem = nil end
  r.ImGui_PopStyleColor(ctx, #STYLE)
  r.ImGui_PopFont(ctx)
  BR.pp_tick()
  if S.br or #BR.pp > 0 then r.defer(bloop) end
end

RC.load()
-- (as a library: no toggle state, no atexit of its own - the Inspector's stays)
if TKBIT_LIB then return { M = M, F = F, S = S, H = H, D = D } end
if M.KEY then pcall(M.KEY.install) end
if cmd_id and cmd_id ~= 0 and TKBIT_BROWSER then
  r.SetToggleCommandState(section_id, cmd_id, 1)
  r.RefreshToolbar2(section_id, cmd_id)
end
r.atexit(function()
  BR.pv_exit()                                    -- (no preview track left behind, the track's sound back)
  pcall(M.rec_off)
  if cmd_id and cmd_id ~= 0 then
    r.SetToggleCommandState(section_id, cmd_id, 0)
    r.RefreshToolbar2(section_id, cmd_id)
  end
end)
if TKBIT_BROWSER then r.defer(bloop) else r.defer(loop) end
