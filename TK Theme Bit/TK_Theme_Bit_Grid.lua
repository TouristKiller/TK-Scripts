-- TK Grid: build a synth (Poly Grid) or an effect (FX Grid) from modules and cables, on
-- the selected track. The patch is a table (grid_poly_patches.lua and grid_fx_patches.lua show some); grid_gen.lua makes
-- one JSFX of it, grid_link.lua puts it on the track. A knob is a parameter of that JSFX; only another cable, module or
-- mode makes a new one.
local r = reaper
pcall(dofile, (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Bit_Skin.lua") -- (in the colours of the theme, when TK Theme Bit is set so)
local HERE = debug.getinfo(1, "S").source:match([[^@?(.*[\/])[^\/]-$]])
if not r.ImGui_GetBuiltinPath then r.MB("TK Grid needs ReaImGui (ReaPack: ReaTeam Extensions).", "TK Grid", 0) return end
package.path = r.ImGui_GetBuiltinPath() .. "/?.lua;" .. package.path
local ImGui = require "imgui" "0.9"
-- its other files: in a folder grid beside this one, or right beside it
local FILES = HERE .. "grid/" do local h = io.open(FILES .. "grid_gen.lua", "rb") if h then h:close() else FILES = HERE end end
local LIB = dofile(FILES .. "grid_modules.lua")
local Gen = dofile(FILES .. "grid_gen.lua")(LIB)
local EXAMPLES, POLY = dofile(FILES .. "grid_fx_patches.lua"), dofile(FILES .. "grid_poly_patches.lua")
-- in every kind the presets from A to Z (the first word of a kind is its name)
for _, l in ipairs { EXAMPLES, POLY } do for _, g in ipairs(l.groups) do local name = table.remove(g, 1) table.sort(g, function(a, b) return a:lower() < b:lower() end) table.insert(g, 1, name) end end
local Link = dofile(FILES .. "grid_link.lua")(Gen)
local TB = dofile(FILES .. "grid_tables.lua")(Gen)
local HELPTEXT = dofile(FILES .. "grid_help.lua")

local ctx = ImGui.CreateContext("TK Grid")
-- (Lato comes with TK Theme Bit)
local function face(n) local f = HERE .. "fonts/" .. n local h = io.open(f, "rb") if not h then f = HERE .. "../../fonts/" .. n h = io.open(f, "rb") end if h then h:close() local ok, q = pcall(ImGui.CreateFont, f, 13) if ok and q then return q end end return ImGui.CreateFont("sans-serif", 13) end
local font, bold = face "Lato-Regular.ttf", face "Lato-Semibold.ttf" ImGui.Attach(ctx, font) ImGui.Attach(ctx, bold)
local K = dofile(FILES .. "grid_look.lua")(ImGui, font, bold) K.vowels = LIB.vowels K.bodies = LIB.bodies
local Def = dofile(FILES .. "grid_def.lua")(Gen, K)
local MT = dofile(FILES .. "grid_meter.lua")(Gen, K, ImGui) MT.ctx = ctx -- (the meter in Out, and typing values)
local S = { msg = "", x = 0, y = 0, z = 1, sel = nil, busy = false, scope = true }

local ONLY = { audioin = "fx", cross = "fx", glide = "poly", pan = "poly", join = "poly" }
local HELP = { audioin = "The sound that comes into this effect.", out = "What this Grid gives back, with a meter for how loud that is.", filter = "Five models: clean, ladder (Moog), MS-20, SEM (Oberheim: Low - High goes from low-pass over notch to high-pass) and 303 (acid). A cable on mod moves the cutoff.",
  comp = "Compressor: what is louder than Threshold gets less loud, by Ratio. For punch (slow Attack), glue or more loudness. A cable on key: another sound decides, so a kick can make a pad pump. gr says how much is taken off, to move a knob with. In a synth it works on all notes together, so put it near Out.",
  delay = "Echo. Plug something into fb to put modules in the feedback.", drive = "Soft distortion.", crush = "Fewer samples and fewer bits.", allpass = "Turns the phase. Several in a row: phaser or smear.",
  blend = "Balance between the untouched and the treated sound.", mix = "Four sounds together.", vca = "Loudness times what comes in at gain. With a Tone: ring modulation.", cross = "Swaps left and right, for ping-pong.",
  reverb = "A room around all notes together. Decay: how long. Damp: the highs go sooner. Shimmer: the tail climbs in octaves. Mix is dry against wet, so it can sit right before Out.",
  chorus = "Moving copies of the sound, 1 to 4 per side: wider and thicker. A short Delay with Feedback makes it a flanger.",
  reson = "A body that rings along with what comes in: a string, tube, block of wood, glass, bell or drum. With nothing on in, every note strikes it. Tones: one, a fifth, a chord or the whole scale, in the key below. Decay: how long it rings. Tone: how bright. Damp: the highs go sooner. Position: where it is struck. Stretch: pulls the partials apart, or together. With KEYS off it is tuned to the root of the key.",
  pluck = "A plucked string: guitar, harp, kalimba. Hardness: finger or pick. Position: where it is struck. Damp: the highs go sooner. Stiffness: towards a bar or bell. A cable on in: another sound strikes the string, on gate: every step up strikes it again.",
  glide = "How the keys are played, for the whole synth; it needs no cables. mono: one note at a time, for basses and leads. legato: the same, but a note played while another is held goes on in the same sound. Glide: how long the pitch takes to the next note. Bend range: how far the pitch wheel goes.",
  tone = "A sine, slow or fast.", noise = "White noise.", wtable = "A wavetable: a row of waves, and Position goes through them. Move Position with an envelope or LFO. Built-in tables, or .wav, .wt and drawn .vitaltable files: press Tables or drop one on it. 3, 5, 7: that many copies, a little out of tune (Detune) and spread out (Width). Warp bends the wave as it plays: sync starts it over faster and faster, bend and pwm press it together, mirror plays it there and back. Move the knob Warp with an envelope or LFO.", lgrain = "A cloud of short pieces of the sound that comes in now. Back: how long ago they are taken. Spray: how far apart. Size and Density: how long, and how many at once. FREEZE holds the last seconds: the cloud goes on while nothing new comes in; a gate at freeze does the same. Feedback: the cloud goes in again, and with Pitch it climbs or falls further every time.", grain = "A cloud of short pieces of a sound, taken from around Position. Size: how long each piece is. Density: how many at once. Spray: how far apart they are taken. Speed: Position goes through the sound by itself, 1 = as fast as it was, 0 = it stands still. The arrows choose a built-in sound; or drop a sound file on it.", sampler = "Plays a sound file. Drop one on it, or press File. Drag the lines in the picture for start, end and loop start. gate: starts it again. start: moves the place where it starts.", lfo = "Slow movement, with the waves and the clock of Bit's own LFO. In note values it follows the song, or starts with every note. gate: starts it again. Rate then makes it faster or slower than the note value.", random = "A new value at every turn.", follow = "The loudness of a sound as movement.", note = "Pitch, gate, velocity, mod wheel and pressure as cables. Most modules hear the notes without it (keys NOTE and KEYS). An effect hears one note at a time: the last one.", osc = "The sound source. KEYS: follows the notes without a cable. fm and pm: another oscillator for FM.",
  steps = "A row of values, one after the other. Draw them with the mouse. out moves a knob or, with SEMI, the pitch; gate opens an envelope with every step (one all the way down is a rest).", points = "Envelope with 2 to 8 points of your own, and its own amplifier. Drag a point, or a small ring to bend a line. Double click: a point more, or on a point one less.",
  fold = "Folds the tops of the wave back down: more Fold, more harmonics. Move Fold with an envelope for a sound that opens and closes. Bias: the wave off centre, which adds the even harmonics. Best with a sine or triangle.",
  ring = "ring and am: times a sine of its own, or times what you plug into by. up and down: moves every harmonic the same number of Hz, for bells and slow swirls (by does nothing then). KEYS: the frequency follows the notes.",
  comb = "A very short echo that rings at a pitch: strings, tubes, metal. KEYS: in tune with the notes. odd: hollow, like a clarinet. A Noise in it makes a blown or bowed sound.",
  formant = "Makes a sound speak: a, e, i, o, u and everything in between. Move Vowel with an envelope, LFO or Steps. Shift: a larger or smaller mouth. Best behind a saw.",
  phaser = "Wandering notches. More Stages: deeper and richer. Feedback makes it sing. In a synth it runs once for all notes, so put it near Out.",
  eq = "Two shelves and two bells, with the curve in the picture. In a synth it runs once for all notes, so put it near Out.",
  sub = "A simple wave one or two octaves under the note. Drop it on the cable behind an oscillator: the sound goes through and the sub is added.",
  side = "The sound of another track. Choose that track in the list: it gets a send to channels 3 and 4 of this one. duck goes down when it is loud: put it on the gain of a VCA. env goes up: for a filter or any knob. gate opens above Level and can strike an ADSR with NOTE off. out is the sound itself.",
  chance = "Tosses a coin for every gate: it goes to yes or to no. Chance: how often yes. Loop: the same choices come back after so many gates, so it becomes a pattern; Pattern picks another. Try the gate of Note In, a square LFO or Rhythm at gate.",
  euclid = "Hits spread evenly over Steps: 3 in 8, 5 in 16 and all the rhythms in between. Turn starts it at another step. It runs in time with the project, or a step at every gate at clock. out opens at the hits, rest at the other steps. Put it on the gate of an ADSR with NOTE off, a Pluck or a Sample / Hold.",
  logic = "Two gates make one. and: both open. or: one of them. xor: one but not both. over: a is higher than b, or than Level, so any signal can become a gate. flip: open at one gate, shut at the next. not is the opposite of out.",
  ratchet = "One gate becomes a quick row of them. Times: how many, in note values or ms. level falls a bit at every one (Fade): put it on the gain of a VCA. With Chance before it only some notes roll.",
  quant = "Brings a pitch to the nearest tone of a scale. Put Random, an LFO, Steps or Sample / Hold in it, and out on pitch of an oscillator. PROJECT KEY: the key at the top of TK Bit, also when you change it later. Or choose your own: the arrows, or click the keys on and off. Shift adds semitones first, for a second voice in the key. gate shuts for a moment at every new tone, to strike a Pluck.",
  hold = "Takes a value of what comes in and keeps it until the next gate. Noise at in and a gate from an LFO or Steps: the classic random steps. Without a cable at gate it goes at its own Rate. track: follows while the gate is open, and stands still when it closes.",
  lag = "Makes jumps smooth: behind Steps, Random, Sample / Hold or a pitch. Up and Down each have their own time. curve: fast at first, then slower. line: always as fast, the time is for a move of 1, at a pitch an octave.",
  morph = "Four sounds in the corners of a square, and you drag from one to the other: every knob of the Grid goes along. Turn knobs until you like it and press Save A, turn on and press Save B, and so on. A cable on X or Y moves the spot by itself. A knob you turn later changes in all corners, until you save again.",
  macro = "Four knobs that move others. Drag from a dot to any knob, as many as you like, and set how far in the row under that knob. One turn then changes the whole sound.",
  adsr = "Envelope with its own amplifier: sound at in comes out as loud as the envelope. env = the envelope itself. LOOP: Attack and Decay go round while the note is held.", nout = "Plays the plug-ins that come after this Grid on the track. With KEYS on it follows what you play; cables at pitch and gate make their own notes. Every key you hold has notes of its own.", pan = "Left or right. Cable to mod moves it.", join = "Two sounds: one left, one right.", modout = "Lets this signal move a knob of any plug-in on this track, or of this Grid. Drag from its dot to a knob here or in TK Bit's Devices panel. For a plug-in's own window: turn the knob a little, then press the button.", scale = "Times Amount, plus Offset. Without a cable a fixed value." }
-- making a wavetable yourself (E: what it needs of this window, filled in below)
local E = {} local DR = dofile(FILES .. "grid_draw.lua")(ImGui, ctx, K, Gen, TB, S, E)
local DICE = dofile(FILES .. "grid_dice.lua")(LIB) local RO = dofile(FILES .. "grid_roll.lua")(ImGui, ctx, K, S, E, DICE) -- (the dice)
local WZ = dofile(FILES .. "grid_wizard.lua").view(ImGui, ctx, K, S, E, DICE, RO, LIB, Gen) -- (building step by step)
local BX = dofile(FILES .. "grid_box.lua")(ImGui, ctx, K, Gen, Def, S, E, LIB) -- (modules of your own)
local W, TITLE, ROW, KH = Def.W, Def.TITLE, Def.ROW, Def.KH -- (W: most modules)
local COL, KIND, NEWEST = K.COL, K.KIND, {} for t in pairs(COL) do NEWEST[t] = #LIB[t] end

-- a knob's place 0..1. While something modulates it (TK Bit devices, REAPER's own modulation) the place is the baseline
-- it moves around, and `live` is where it is now
local MODS, commit = { at = 0 }
local function modded(n)
  if MODS.key ~= S.key or r.time_precise() - MODS.at > .4 then MODS = { key = S.key, at = r.time_precise() } end
  if MODS[n] == nil then local _, v = r.TrackFX_GetNamedConfigParm(S.tr, S.fx, ("param.%d.mod.active"):format(n)) MODS[n] = v == "1" end
  return MODS[n]
end
-- Morph: of a knob that is not the same in all corners the window shows, and sets, where it is at this place in the square;
-- its slider only turns all corners together (see Gen.morph). MO.at: the module and its knobs, as they are in the file now
local MO = { NAMES = { "A", "B", "C", "D" }, SPOT = { { 0, 1 }, { 1, 1 }, { 0, 0 }, { 1, 0 } } }
local bare_get, bare_set
function MO.xy() local s = MO.at.m.s return (bare_get(s.x - 1)), (bare_get(s.y - 1)) end
local function kget(n) local q = MO.at and MO.at.n[n + 1] local a, live = bare_get(n) if not q then return a, live end
  local x, y = MO.xy() return Gen.heard(q, a, x, y), live and Gen.heard(q, live, x, y) end
local function kset(n, v) local q = MO.at and MO.at.n[n + 1] if q then local x, y = MO.xy() v = Gen.turned(q, v, x, y) end return bare_set(n, v) end
-- a knob's place, 0 .. 1, is even all along its range. Not REAPER's normalized value: of a range through 0 that has 0 in
-- the middle, whatever the ends are (-60 .. 12 dB), and the numbers here would be wrong
function bare_get(n)
  local v, lo, hi = r.TrackFX_GetParam(S.tr, S.fx, n) local live = hi > lo and (v - lo) / (hi - lo) or 0 if not modded(n) then return live end
  local _, b = r.TrackFX_GetNamedConfigParm(S.tr, S.fx, ("param.%d.mod.baseline"):format(n)) b = tonumber(b)
  return b and math.min(1, math.max(0, (b - lo) / (hi - lo))) or live, live
end
function bare_set(n, x)
  local _, lo, hi = r.TrackFX_GetParam(S.tr, S.fx, n) if not modded(n) then return r.TrackFX_SetParam(S.tr, S.fx, n, lo + x * (hi - lo)) end r.TrackFX_SetNamedConfigParm(S.tr, S.fx, ("param.%d.mod.baseline"):format(n), ("%.10g"):format(lo + x * (hi - lo)))
end
local function kval(k, n, x) local _, lo, hi = r.TrackFX_GetParam(S.tr, S.fx, n) return Gen.val(k, lo + x * (hi - lo)) end
function MO.find(p) for _, m in ipairs(p and p.mods or {}) do if m.type == "morph" then return m end end end
function MO.look() if S.busy then return end if MO.key ~= S.key or MO.p ~= S.p then MO.key, MO.p, MO.at = S.key, S.p, S.p and S.key and Gen.morph(S.p) or nil if MO.at and not MO.at.m.s then MO.at = nil end end end
-- is this knob being moved by the square at this moment (a cable or a link on X or Y)?
function MO.runs(n) local a = MO.at if not a or not a.n[n] then return false end for _, q in ipairs(Gen.links(S.p, a.m)) do if q.k[1] == "x" or q.k[1] == "y" then return true end end return modded(a.m.s.x - 1) or modded(a.m.s.y - 1) end
local function txt(k, u) local v = Gen.unit(k, u) if k[6] >= 1 then v = math.floor(v + .5) end return ("%.5g"):format(v) end
function MO.each(f) for _, m in ipairs(S.p.mods) do for _, k in ipairs(Gen.mdef(m).knobs) do if Gen.morphs(m, k) then f(m, k, m.s and m.s[k[1]]) end end end end
-- before a change goes to the plug-in. A new knob: the same in all corners. No Morph any more: every knob stays where it is
function MO.keep(fresh)
  if MO.find(S.p) then MO.each(function(m, k, n) m.c = m.c or {} if not m.c[k[1]] then m.c[k[1]] = tonumber(("%.5g"):format(n and not fresh and S.key and r.TrackFX_GetParam(S.tr, S.fx, n - 1) and kval(k, n - 1, (kget(n - 1))) or m.k and m.k[k[1]] or k[3])) end end)
  else local f = {} for _, m in ipairs(S.p.mods) do if m.c then
    if not fresh and MO.at then for _, q in ipairs(MO.at.l) do if q.m == m and q.s then local v = Gen.unit(q.k, (kget(q.s - 1))) m.k = m.k or {} m.k[q.k[1]] = v f[q.s] = v end end end m.c = nil end end
    if next(f) then S.force = f end end
end
-- the sound as it is now into corner i, and the spot goes there. vary: it is A, and the other three become variations of it
local STAY = { tune = 1, root = 1, vol = 1, ratio = 1, hz = 1, bend = 1, level = 1, gain = 1, shift = 1, kbd = 1 }
function MO.save(i, vary)
  local mo = MO.find(S.p) if S.busy or not mo or not mo.s or not S.key then return end MO.look() local f, new = {}, {}
  MO.each(function(m, k, n) if not n then return end
    local h, c = kget(n - 1), {} local was = MO.at and MO.at.n[n] local one = Gen.norm(k, m.c and tonumber(m.c[k[1]]) or Gen.unit(k, h))
    for j = 1, 4 do c[j] = was and was[j + 1] or one end c[i] = h
    if vary then for j = 1, 4 do c[j] = h if j > 1 and not STAY[k[1]] and not (m.type == "out" or m.type == "note" or m.type == "macro" or m.type == "glide") and math.random() < .6 then
      local top = (k[1] == "fb" or k[1] == "res" or k[1] == "mix") and math.min(1, math.max(h, .3) + .15) or 1
      c[j] = math.min(top, math.max(0, h + (math.random() + math.random() - 1) * .55)) end end end
    new[#new + 1] = { m, k, n, h, c } end)
  for _, q in ipairs(new) do local m, k, n, h, c = table.unpack(q) m.c = m.c or {} m.k = m.k or {}
    if math.max(table.unpack(c)) - math.min(table.unpack(c)) < 1e-4 then m.c[k[1]] = tonumber(txt(k, h)) if MO.at and MO.at.n[n] then f[n] = m.c[k[1]] m.k[k[1]] = f[n] end
    else local mid = math.min(.95, math.max(.05, h)) local s = txt(k, mid) if Gen.norm(k, tonumber(s)) < .02 or Gen.norm(k, tonumber(s)) > .98 then s = ("%.5g"):format(Gen.unit(k, mid)) end
      for j = 1, 4 do s = s .. " " .. txt(k, c[j]) end m.c[k[1]] = s f[n] = tonumber(s:match("%S+")) m.k[k[1]] = f[n] end end
  f[mo.s.x], f[mo.s.y] = MO.SPOT[i][1], MO.SPOT[i][2] mo.k = mo.k or {} mo.k.x, mo.k.y = f[mo.s.x], f[mo.s.y]
  S.force = f commit(vary and "vary the corners" or "save corner " .. MO.NAMES[i])
end

-- the patch in the project ------------------------------------------------------------------------------------------
local function clone(p) return Gen.decode(Gen.encode(p)) end
local KEY, places, arrange = Def.KEY, Def.places, Def.arrange
-- modules that were only moved: kept with the track, under the name of the file. A cable change puts them in the patch.
local function keep_places(tr, h, p)
  local _, s = r.GetSetMediaTrackInfo_String(tr, KEY, "", false) local o = {}
  for line in s:gmatch("[^\n]+") do if line:match("^%S+") ~= h and #o < 20 then o[#o + 1] = line end end
  p = BX.flat(p) local t = {} for _, m in ipairs(p.mods) do t[#t + 1] = ("%s,%d,%d"):format(m.id, m.x // 1, m.y // 1) end
  table.insert(o, 1, h .. " " .. table.concat(t, ";"))
  r.GetSetMediaTrackInfo_String(tr, KEY, table.concat(o, "\n"), true)
  r.Undo_OnStateChangeEx2(0, "Grid: move module", 1, -1)
end
local height, def
local function grids(tr) local t = {} if tr then for fx = 0, r.TrackFX_GetCount(tr) - 1 do if Link.ident(tr, fx) then t[#t + 1] = fx end end end return t end
local function refresh()
  -- the track went away (deleted, undo, another project) while a change was on its way
  if S.tr and not r.ValidatePtr2(0, S.tr, "MediaTrack*") then S.tr, S.fx, S.p, S.key, S.sel, S.drag, S.touch, S.routes, S.again, S.list = nil, nil, nil, nil, nil, nil, nil, nil, nil, {} end
  if S.busy then return end
  -- another project came up: plug-ins of which the file is not on this computer
  local pr, pn = r.EnumProjects(-1) if pr ~= S.proj or pn ~= S.projn then if S.proj then Link.repair(0) end S.proj, S.projn = pr, pn end
  local ask, want = r.GetExtState("TK Grid", "goto"), nil
  if ask ~= "" then
    r.DeleteExtState("TK Grid", "goto", false) local t, g, m, at = ask:match("^([^|]*)|([^|]*)|([^|]*)|([%d%.]+)$")
    if t and math.abs(r.time_precise() - tonumber(at)) < 20 then
      for i = -1, r.CountTracks(0) - 1 do local q = i < 0 and r.GetMasterTrack(0) or r.GetTrack(0, i) if r.GetTrackGUID(q) == t then want = { q, g, m } if r.GetSelectedTrack2(0, 0, true) ~= q then r.SetOnlyTrackSelected(q) end end end end
  end
  local tr = r.GetSelectedTrack2(0, 0, true)
  if tr ~= S.tr then S.touch, S.routes, S.drag = nil, nil, nil S.tr, S.nr, S.key, S.sel = tr, 1, nil, nil end
  S.list = grids(tr) S.nr = math.min(S.nr or 1, math.max(#S.list, 1))
  -- asked for from TK Bit's Devices panel: that Grid, and that module of it (track|plug-in|module|when)
  if want then for i, fx in ipairs(S.list) do if r.TrackFX_GetFXGUID(tr, fx) == want[2] then if S.nr ~= i then S.nr, S.key = i, nil end S.want = want[3] ~= "" and want[3] or nil S.front, S.help = true, nil end end end
  local fx = S.list[S.nr] if not fx then S.fx, S.p, S.key = nil, nil, nil return end
  local h = Link.ident(tr, fx) local key = r.TrackFX_GetFXGUID(tr, fx) .. h
  S.fx = fx
  if key ~= S.key then
    local new = not S.key or S.key:sub(1, 38) ~= key:sub(1, 38)
    S.p, S.key = Link.patch(tr, fx), key
    if S.p then local bare = false for _, m in ipairs(S.p.mods) do bare = bare or not m.x end if bare then arrange(S.p) end places(tr, h, S.p) end
    if new then S.fit = true end
    -- the scope's numbers, only when the file is what this generator makes
    S.ports = nil if S.p then local ok, _, hh, man = pcall(Gen.build, clone(S.p)) if ok and "grid_" .. hh == h then S.ports = man.ports end end
  end
end

-- what the Modulator Outs move: links of REAPER's own (param.N.plink), the same kind TK Bit's modulators use.
-- played = baseline + amount * signal (the parameter carries signal / 2 + 0.5, so scale = 2 * amount, offset = -0.5)
local function cfg(fx, n, k, v) k = ("param.%d.%s"):format(n, k) if v ~= nil then return r.TrackFX_SetNamedConfigParm(S.tr, fx, k, type(v) == "number" and ("%.10g"):format(v) or v) end local _, x = r.TrackFX_GetNamedConfigParm(S.tr, fx, k) return tonumber(x) end
local function outslots(p) local t = {} for _, m in ipairs(p.mods) do if m.type == "modout" and m.s then t[m.s.val - 1] = m end end return t end
local RT = { at = 0 }
local function routes(force)
  local now, cnt = r.time_precise(), r.GetProjectStateChangeCount(0)
  if not force and RT.key == S.key and (RT.cnt == cnt or now - RT.at < 1) then return end
  RT = { key = S.key, cnt = cnt, at = now } S.routes = {}
  if not next(outslots(S.p)) then return end
  for fx = 0, r.TrackFX_GetCount(S.tr) - 1 do for n = 0, r.TrackFX_GetNumParams(S.tr, fx) - 1 do
    if cfg(fx, n, "plink.active") == 1 and cfg(fx, n, "plink.effect") == S.fx then local o = cfg(fx, n, "plink.param")
      local _, f = r.TrackFX_GetFXName(S.tr, fx) local _, q = r.TrackFX_GetParamName(S.tr, fx, n)
      f = fx == S.fx and "" or f:gsub("^%w+i?: ", ""):gsub(" %b()$", ""):gsub("^.*/", "") .. ": "
      S.routes[o] = S.routes[o] or {} table.insert(S.routes[o], { fx = fx, n = n, guid = r.TrackFX_GetFXGUID(S.tr, fx), name = f .. q, amt = (cfg(fx, n, "plink.scale") or 0) / 2 }) end
  end end
end
local function unlink(fx, n)
  local b = cfg(fx, n, "mod.baseline") cfg(fx, n, "plink.active", 0)
  if cfg(fx, n, "lfo.active") ~= 1 and cfg(fx, n, "acs.active") ~= 1 then cfg(fx, n, "mod.active", 0) if b then r.TrackFX_SetParam(S.tr, fx, n, b) end end
  MODS = { at = 0 }
end
-- the knob touched last, anywhere on this track. Kept, because a moving output can count as touched too
local function lasttouch()
  local ok, t, it, _, fx, n if r.GetTouchedOrFocusedFX then ok, t, it, _, fx, n = r.GetTouchedOrFocusedFX(0) else ok, t, fx, n = r.GetLastTouchedFX() it = -1 t = t and t - 1 end
  return ok, t, it, fx, n, ok and ("%s %s %s %s"):format(t, it, fx, n)
end
local function touched()
  local ok, t, it, fx, n, id = lasttouch()
  if id ~= S.ours then S.ours = nil end -- (a cable change sets knobs of the new plug-in itself: S.ours, nobody touched that)
  if ok and not S.ours and (it or -1) < 0 and t == r.CSurf_TrackToID(S.tr, false) - 1 and fx < 0x1000000 and n < r.TrackFX_GetNumParams(S.tr, fx) and not (fx == S.fx and outslots(S.p)[n]) then
    S.touch = { guid = r.TrackFX_GetFXGUID(S.tr, fx), n = n } end
  local q = S.touch if not q then return end
  for i = 0, r.TrackFX_GetCount(S.tr) - 1 do if r.TrackFX_GetFXGUID(S.tr, i) == q.guid then
    if i == S.fx then local there for _, m in ipairs(S.p.mods) do for _, x in pairs(m.s or {}) do there = there or x - 1 == q.n end end if not there and q.n < Gen.size(S.p) then return end end
    local _, name = r.TrackFX_GetParamName(S.tr, i, q.n) return i, q.n, name end end
end
local function link(m, fx, n)
  local o = m.s.val - 1
  if cfg(fx, n, "plink.active") == 1 then local e = cfg(fx, n, "plink.effect") local _, nm = r.TrackFX_GetFXName(S.tr, e or -1)
    S.msg = e == S.fx and cfg(fx, n, "plink.param") == o and "" or "That knob is moved by " .. (nm ~= "" and nm or "something else") .. " already." return end
  local base = cfg(fx, n, "mod.active") == 1 and cfg(fx, n, "mod.baseline") or (r.TrackFX_GetParam(S.tr, fx, n))
  for _, q in ipairs { { "mod.active", 1 }, { "mod.baseline", base }, { "plink.active", 1 }, { "plink.effect", S.fx }, { "plink.param", o }, { "plink.scale", .5 }, { "plink.offset", -.5 } } do cfg(fx, n, q[1], q[2]) end
  S.msg = "" MODS = { at = 0 } r.Undo_OnStateChangeEx2(0, "Grid: modulate knob", 2, -1) routes(true)
end
local function send(m)
  local fx, n = touched() if not fx then S.msg = "Turn the knob you want to move first (a plug-in on this track, or a knob here)." return end
  link(m, fx, n)
end
-- A cable from a Modulator Out to a knob in another window (TK Bit's Devices panel). ExtState TK_KNOB_DRAG, not kept:
--   src  = track GUID|FX GUID|parameter|label|time   this window, every frame while the cable is held; gone when it is let go
--   over = track GUID|FX GUID|parameter|name|time    the other window, every frame while src is fresh and a knob is under the mouse
-- This window makes the link when the cable is let go, so the other one only has to tell which knob it is.
local KD = "TK_KNOB_DRAG"
local function knob_over()
  local t, g, n, name, at = r.GetExtState(KD, "over"):match("^([^|]*)|([^|]*)|(%d+)|([^|]*)|([%d%.]+)$")
  if t and r.time_precise() - tonumber(at) < .3 then return { track = t, guid = g, n = tonumber(n), name = name } end
end
local function knob_src(m)
  if not m then r.DeleteExtState(KD, "src", false) r.DeleteExtState(KD, "over", false) return end
  r.SetExtState(KD, "src", ("%s|%s|%d|%s|%.3f"):format(r.GetTrackGUID(S.tr), r.TrackFX_GetFXGUID(S.tr, S.fx), m.s.val - 1, "Grid " .. S.nr .. ": " .. m.id, r.time_precise()), false)
end
local function knob_drop(m, o)
  if o.track ~= r.GetTrackGUID(S.tr) then S.msg = "That knob is on another track. Modulator Out moves knobs on its own track." return end
  for fx = 0, r.TrackFX_GetCount(S.tr) - 1 do if r.TrackFX_GetFXGUID(S.tr, fx) == o.guid then return link(m, fx, o.n) end end
  S.msg = "That plug-in is inside a container. Modulator Out can not reach it there yet."
end
local function unsend(q) unlink(q.fx, q.n) r.Undo_OnStateChangeEx2(0, "Grid: stop modulating knob", 2, -1) routes(true) end
-- links from an output, or to a knob, that the new patch no longer has
local function tidy_links(tr, fx, new)
  local old = Link.patch(tr, fx) if not old or tr ~= S.tr then return end
  local have, gone, outs = {}, {}, {} for _, m in ipairs(new.mods) do for k, x in pairs(m.s) do have[x .. m.id .. k .. m.type] = true end end
  for _, m in ipairs(old.mods) do for k, x in pairs(m.s) do if not have[x .. m.id .. k .. m.type] then gone[x - 1] = true if m.type == "modout" and k == "val" then outs[x - 1] = true end end end end
  if not next(gone) then return end
  for f = 0, r.TrackFX_GetCount(tr) - 1 do local own = f == fx if own or next(outs) then for n = 0, r.TrackFX_GetNumParams(tr, f) - 1 do
    if cfg(f, n, "plink.active") == 1 and (own and gone[n] or cfg(f, n, "plink.effect") == fx and outs[cfg(f, n, "plink.param")]) then unlink(f, n) end end end end
end

-- S.p has been changed: make it sound. Changes made meanwhile wait for the next round.
function commit(name)
  DR.check(S.p) BX.tidy(S.p) Gen.cure(S.p)
  local ok, e = pcall(function() Gen.slots(S.p) Gen.build(S.p) end)
  if not ok then S.fresh = nil S.msg = tostring(e):gsub("^.-:%d+: ", "") S.key = nil S.busy = false return end
  if S.busy then S.again = name return end
  MO.keep(S.fresh) Gen.slots(S.p) local force = S.force S.force = nil
  for _, m in ipairs(S.p.mods) do m.x, m.y = math.floor(m.x), math.floor(m.y) end
  S.busy, S.msg = true, "" Link.undo = "Grid: " .. name
  local tr, fx = S.tr, S.fx
  local pre = S.pre S.pre = nil
  local fresh = S.fresh S.fresh = nil Link.fresh = fresh Link.force = force
  local new = BX.flat(S.p) Link.pre = function() tidy_links(tr, fx, fresh and { mods = {} } or new) if pre then pre() end end
  local good, why = Link.swap(tr, fx, new, true, function(res, t, went, how)
    S.busy = false S.ours = select(6, lasttouch())
    if not res then S.key = nil S.msg = "That change did not work, the effect is as it was." return end
    S.last = { t, went, how }
    if r.ValidatePtr2(0, tr, "MediaTrack*") and Link.ident(tr, fx) then S.key = r.TrackFX_GetFXGUID(tr, fx) .. Link.ident(tr, fx) S.ports = select(3, Gen.build(clone(S.p))).ports end
    if S.again then local n = S.again S.again = nil if S.tr == tr and S.p and S.key then commit(n) end end
  end)
  if not good then S.busy, S.key, S.msg = false, nil, tostring(why) end
end

-- a ready-made one as it goes on the track: modules without a place get one, and a sound file that was in use stays
local function fresh_copy(p, old)
  p = clone(p) local file
  for _, m in ipairs(old and old.mods or {}) do if m.type == "sampler" and m.set and (m.set.file or "") ~= "" then file = file or m.set.file end end
  for _, m in ipairs(p.mods) do if m.type == "sampler" and file and (not m.set or (m.set.file or "") == "") then m.set = m.set or {} m.set.file = file end end
  for _, m in ipairs(p.mods) do if not m.x then arrange(p) break end end
  return p
end
-- a Grid with nothing in it yet: whatever is opened takes its place, a synth or an effect
local EMPTY = { audioin = true, out = true, note = true }
local function hollow(p) for _, m in ipairs(p.mods) do if not EMPTY[m.type] then return false end end return true end
local function takes_place(p) return S.p and ((S.p.fx or false) == (p.fx or false) or hollow(S.p)) end
local BLANK = { poly = { fmt = 1, engine = 1, name = "Empty", poly = 8, mods = {}, cables = {} }, fx = { fmt = 1, engine = 1, fx = 1, name = "Empty", mods = {}, cables = {} } }
local load_example
local function add_grid(p)
  if S.p and hollow(S.p) and S.tr == r.GetSelectedTrack2(0, 0, true) then
    if p.name == "Empty" and #p.mods > 0 and S.p.fx and #S.p.mods > 0 then S.msg = "Grid " .. S.nr .. " is still empty: use this one." else load_example(p) end return end
  local tr = r.GetSelectedTrack2(0, 0, true) if not tr then S.msg = "Select a track first." return end
  r.Undo_BeginBlock2(0) local ok, e = pcall(Link.add, tr, Gen.cure(fresh_copy(p))) r.Undo_EndBlock2(0, "Grid: add " .. p.name, -1)
  S.key = nil S.msg = ok and "" or tostring(e) S.tr = tr S.nr = #grids(tr)
end
-- the Grid in view goes off the track; knobs its Modulator Outs moved stand still again where they were set
local function remove_grid()
  if S.busy or not S.fx then return end
  r.Undo_BeginBlock2(0) if S.p then routes(true) end for _, l in pairs(S.routes or {}) do for _, q in ipairs(l) do if q.fx ~= S.fx then unlink(q.fx, q.n) end end end
  r.TrackFX_Delete(S.tr, S.fx) r.Undo_EndBlock2(0, "Grid: remove Grid " .. S.nr, -1)
  S.nr = math.max(1, S.nr - 1) S.key, S.sel, S.routes, S.drag, S.msg = nil, nil, nil, nil, "" MODS = { at = 0 }
end
-- an example takes the place of a Grid of its own kind; an effect never replaces a synth
function load_example(p) if takes_place(p) then S.p = fresh_copy(p, S.p) S.sel = nil S.fit = true S.fresh = true commit("load " .. p.name) else add_grid(p) end end

-- Grids of your own: one file each, in the folder where TK Theme Bit keeps the user's things
local OWN = { dir = r.GetResourcePath() .. "/Data/TK Theme Bit/grids/", list = {} }
function OWN.read()
  OWN.list = {} r.EnumerateFiles(OWN.dir, -1)
  for i = 0, 9999 do local f = r.EnumerateFiles(OWN.dir, i) if not f then break end
    local n = f:match("^(.+)%.json$") local h = n and io.open(OWN.dir .. f, "rb")
    if h then local t = h:read("a") h:close() local ok, p = pcall(Gen.decode, t)
      if ok and type(p) == "table" and type(p.mods) == "table" and type(p.cables) == "table" then p.name = n OWN.list[#OWN.list + 1] = p end end end
  table.sort(OWN.list, function(a, b) if (a.fx or false) ~= (b.fx or false) then return not a.fx end return a.name:lower() < b.name:lower() end)
end
function OWN.find(name) for _, p in ipairs(OWN.list) do if p.name:lower() == name:lower() then return p end end end
-- a name that can be a file's name everywhere
function OWN.clean(s) s = s:gsub('[%c<>:"/\\|?*]', " "):gsub("%s+", " "):gsub("^[ .]+", ""):gsub("[ .]+$", "") if s:upper():match("^CON$") or s:upper():match("^PRN$") or s:upper():match("^AUX$") or s:upper():match("^NUL$") or s:upper():match("^COM%d$") or s:upper():match("^LPT%d$") then s = s .. " Grid" end return s end
-- the Grid in view with its knobs as they stand now (of a knob that is being moved: where it was set)
function OWN.now(name)
  local p = BX.flat(S.p) p.name = name p.lasts = nil p.draw = nil
  for _, m in ipairs(p.mods) do m.k = m.k or {}
    for _, k in ipairs(Gen.knobs(p, m)) do local n = m.s and m.s[k[1]] if n then n = n - 1
      m.k[k[1]] = Gen.val(k, cfg(S.fx, n, "mod.active") == 1 and cfg(S.fx, n, "mod.baseline") or (r.TrackFX_GetParam(S.tr, S.fx, n))) end end end
  for _, m in ipairs(p.mods) do m.s = nil end
  return p
end
-- written beside it and read back first, so a full disk can not cost an older one
function OWN.save(name)
  name = OWN.clean(name) if name == "" or S.busy or not S.p or not S.fx then return false end
  r.RecursiveCreateDirectory(OWN.dir, 0)
  local old = OWN.find(name) local to, tmp = OWN.dir .. (old and old.name or name) .. ".json", OWN.dir .. "saving.tmp"
  local txt = Gen.encode(OWN.now(name)) local f = io.open(tmp, "wb") local back
  if f then f:write(txt) f:close() f = io.open(tmp, "rb") back = f and f:read("a") if f then f:close() end end
  if back ~= txt then os.remove(tmp) S.msg = "Could not save this Grid (is the disk full?)." return false end
  if old then os.remove(to) end
  local ok = os.rename(tmp, OWN.dir .. name .. ".json") if not ok then S.msg = "Could not save this Grid under that name." return false end
  OWN.read() OWN.gone = nil
  if S.p.name ~= name then S.p.name = name commit("name " .. name) end
  return true
end
-- to the folder Deleted beside it, and back
function OWN.delete(name)
  local d = r.GetResourcePath() .. "/Data/TK Theme Bit/Deleted/" r.RecursiveCreateDirectory(d, 0)
  local to = d .. "grid " .. os.date("%Y%m%d %H%M%S") .. " " .. name .. ".json"
  if os.rename(OWN.dir .. name .. ".json", to) then OWN.gone = { name = name, file = to } else S.msg = "Could not delete " .. name .. "." end OWN.read()
end
function OWN.back() local g = OWN.gone if g and not OWN.find(g.name) and os.rename(g.file, OWN.dir .. g.name .. ".json") then OWN.gone = nil end OWN.read() end
OWN.read()
-- a Grid as a line of text (grid_share.lua), and back
local SH = dofile(FILES .. "grid_share.lua")(LIB, Gen, TB, OWN.clean, ONLY)
function SH.out() if S.busy or not S.p or not S.fx then return end local ok, code, miss = pcall(SH.write, OWN.now(S.p.name or "Grid")) if not ok then S.msg = "This Grid could not be made into a code." return end
  ImGui.SetClipboardText(ctx, code) SH.row = { code = code, miss = miss } OWN.naming = nil end
function SH.get() local p, notes = SH.read(ImGui.GetClipboardText(ctx)) SH.row = p and { p = p, notes = notes } or { why = notes } OWN.naming = nil end
function SH.load() local q = SH.row if S.busy or not q or not q.p then return end local p, why = SH.settle(q.p, q.notes) if not p then SH.row = { why = why } return end
  SH.row = #q.notes.list > 0 and { told = q.notes.list } or nil load_example(p) end
function SH.draw(key, gap) local q = SH.row if not q then return end local function dim(t) ImGui.TextDisabled(ctx, t) end
  ImGui.AlignTextToFramePadding(ctx)
  if q.code then ImGui.TextColored(ctx, K.ORANGE, "Copied.") gap(8) dim(("A code of %d characters. Paste it in a forum post or a message; there Paste code brings this Grid back."):format(#q.code))
    if #q.miss > 0 then gap(8) ImGui.TextColored(ctx, 0xFFB52EFF, "Not in it: " .. table.concat(q.miss, ", ") .. ".") end gap(10) if key("Close##share") then SH.row = nil end
  elseif q.p then local same = takes_place(q.p) ImGui.TextColored(ctx, K.ORANGE, q.p.name) gap(8) dim(("%s, %d modules"):format(q.p.fx and "an effect" or "a synth", #q.p.mods)) gap(10)
    if key("Load##share", true, same and "Takes the place of Grid " .. S.nr .. " (Ctrl+Z brings it back)" or "Is added to this track") then SH.load() end gap() if key("Cancel##share") then SH.row = nil end
    if #q.notes.list > 0 then ImGui.TextColored(ctx, 0xFFB52EFF, table.concat(q.notes.list, "  ")) end
  else ImGui.TextColored(ctx, 0xFFB52EFF, q.why or table.concat(q.told, "  ")) gap(10) if key("Close##share") then SH.row = nil end end end

local function mod(id) for _, m in ipairs(S.p.mods) do if m.id == id then return m end end end
-- how far a cable moves its knob; put along when the cable gets another end (carry)
local function amount(c) local _, _, b = Gen.split(c) local m = mod(b) for _, q in ipairs(m and Gen.links(S.p, m) or {}) do if q.c == c then return m.s and m.s[q.key] and not S.busy and r.TrackFX_GetParam(S.tr, S.fx, m.s[q.key] - 1) or m.k and m.k[q.key] or q.amt[3] end end end
local function carry(c, v) if not v then return end local a, ao, b, bi = Gen.split(c) local m = mod(b) if m and Gen.knobof(m, bi) then m.k = m.k or {} m.k[a .. "." .. ao .. ">" .. bi:sub(3)] = math.floor(v * 1000 + .5) / 1000 end end
-- a cable to a point of an envelope moves its level or its time: the row of the cable has both words. MO.word: which of the two is at this place
function MO.word(q, x) return q.k[1]:find("^[tl]%d$") and x >= 14 and x < 80 and (x < 47 and "l" or "t") or nil end
function MO.swap(c, to) if S.busy then return end local a, ao, b, bi = Gen.split(c) local i = bi:match("^k_[tl](%d)$") local new = i and a .. "." .. ao .. ">" .. b .. ".k_" .. to .. i if not i or new == c then return end
  local at for n, q in ipairs(S.p.cables) do if q == new then S.msg = "This cable already moves the " .. (to == "t" and "time" or "level") .. " of point " .. i .. "." return end if q == c then at = n end end
  if at then local v = amount(c) S.p.cables[at] = new carry(new, v) commit(to == "t" and "cable moves the time" or "cable moves the level") end end
-- the way sound takes through a module: its first sound input and its first output
local function thru(m) local d = Gen.mdef(m) if m.type == "follow" then return end for _, n in ipairs(d.ins) do if n == "in" then return "in", d.outs[1] end end return d.pass and d.pass[1], d.outs[1] end
local function fresh(t, x, y)
  local ids = {} for _, m in ipairs(S.p.mods) do ids[m.id] = true end
  if t == "morph" then local m = MO.find(S.p) if m then S.sel = m.id return m, true end end local base, n = t:sub(1, 3), 1 while ids[base .. n] do n = n + 1 end
  local m = { id = base .. n, type = t, v = NEWEST[t], x = x, y = y } if t == "reson" and S.p.fx then m.set, m.k = { key = "off", tones = "chord" }, { mix = .5 } end S.p.mods[#S.p.mods + 1] = m S.sel = m.id return m
end
local function add_module(t, x, y) local _, had = fresh(t, x, y) if had then S.msg = "One Morph in a Grid: it moves all knobs." return end commit("add " .. LIB[t][NEWEST[t]].name) end
-- into a cable: what came through it now goes through the module
local function insert(m, c) local i, o = thru(m) if not i or not o then return false end
  for n, q in ipairs(S.p.cables) do if q == c then local a, b = c:match("^(.-)>(.*)$") carry(m.id .. "." .. o .. ">" .. b, amount(c)) S.p.cables[n] = a .. ">" .. m.id .. "." .. i table.insert(S.p.cables, n + 1, m.id .. "." .. o .. ">" .. b) return true end end end
-- another module in the place of this one: cables and knobs of the same name stay, the sound input and output too
local function replace_module(m, t)
  if m.type == t and m.v == NEWEST[t] then return end if t == "morph" and MO.find(S.p) then S.msg = "One Morph in a Grid: it moves all knobs." return end
  local i0, o0 = thru(m) local nw = fresh(t, m.x, m.y) local i1, o1 = thru(nw) local d, k = Gen.mdef(nw), {}
  local dn = {} for _, x in ipairs(d.ins) do dn["i" .. x] = true end for _, x in ipairs(d.outs) do dn["o" .. x] = true end for _, x in ipairs(d.knobs) do if not x.out then dn["ik_" .. x[1]] = true end end
  for _, q in ipairs(Gen.mdef(m).knobs) do for _, q2 in ipairs(d.knobs) do if q[1] == q2[1] and q[2] == q2[2] and m.s and m.s[q[1]] then k[q[1]] = math.min(q2[5], math.max(q2[4], kval(q, m.s[q[1]] - 1, (kget(m.s[q[1]] - 1))))) end end end
  nw.k, nw.box = k, m.box if m.type == t then nw.set = m.set end -- (a newer version of the same)
  local c, seen = {}, {} for _, q in ipairs(S.p.cables) do local a, ao, b, bi = Gen.split(q) local am = amount(q)
    if a == m.id then a = nw.id ao = ao == o0 and o1 or dn["o" .. ao] and ao or nil end
    if b == m.id then b = nw.id bi = bi == i0 and i1 or dn["i" .. bi] and bi or nil end
    if ao and bi then q = a .. "." .. ao .. ">" .. b .. "." .. bi if not seen[q] then seen[q] = true c[#c + 1] = q carry(q, am) end end end
  S.p.cables = c for i, q in ipairs(S.p.mods) do if q == m then table.remove(S.p.mods, i) break end end
  for _, b in ipairs(m.box and S.p.boxes or {}) do for _, l in ipairs { b.knobs, b.ins, b.outs } do for i, x in ipairs(l) do l[i] = x:gsub("^" .. m.id .. "%.", nw.id .. ".") end end end
  commit("replace " .. Gen.mdef(m).name)
end
-- a module that is taken out: the cable it sat in is closed again
local function del_module(id)
  local m = mod(id) if not m then return end
  local i0, o0 = thru(m) local from, to, c, there = {}, {}, {}, {}
  for _, q in ipairs(S.p.cables) do local a, ao, b, bi = Gen.split(q)
    if a == id then if ao == o0 and b ~= id then to[#to + 1] = b .. "." .. bi to[b .. "." .. bi] = amount(q) end elseif b == id then if bi == i0 then from[#from + 1] = a .. "." .. ao end else c[#c + 1] = q there[q] = true end end
  if i0 then for _, a in ipairs(from) do for _, b in ipairs(to) do local q = a .. ">" .. b if not there[q] and a:match("^%w+") ~= b:match("^%w+") then there[q] = true c[#c + 1] = q carry(q, to[b]) end end end end
  S.p.cables = c for i = #S.p.mods, 1, -1 do if S.p.mods[i].id == id then table.remove(S.p.mods, i) end end
  S.sel = nil commit("remove module")
end
-- a module that got taller pushes away what is right below it
local function room(m, was) local function go(q, bottom) for _, o in ipairs(BX.view()) do if o ~= q and o.y >= bottom - 40 and o.y < q.y + def(q).h + 12 and o.y > q.y and o.x < q.x + def(q).w and o.x + def(o).w > q.x then local b = o.y + def(o).h local y = q.y + def(q).h + 12 BX.shift(o, 0, y - o.y) o.y = y go(o, b) end end end go(m, was) end
local function drop_new(t, hot, near, x, y)
  if hot and hot.m then return replace_module(hot.m, t) end
  local m, had = fresh(t, x, y) if had then S.msg = "One Morph in a Grid: it moves all knobs." return end local b = BX.at(x + W / 2, y + 12, m) if b then m.box = b.id end if near then insert(m, S.p.cables[near]) end commit("add " .. Gen.mdef(m).name)
end

-- samples: a file belongs to the patch (set.file), so another file is another plug-in file, as with a cable
local SP = { waves = {}, n = 0 }
local function short(f) return f:match("[^/]+$") or f end
-- the picture of a file: 0..1 per column. It is the part the Grid reads (the first Gen.SMAX seconds)
function SP.wave(f)
  if f == "" then return end
  local c, now = SP.waves[f], r.time_precise()
  if c and (c.src or c.pk or now - c.at < 2) then
    if c.src then
      for _ = 1, 20 do if not c.building or r.PCM_Source_BuildPeaks(c.src, 1) == 0 then if c.building then r.PCM_Source_BuildPeaks(c.src, 2) end c.building = false break end end
      if not c.building then local n, ch = 140, math.min(c.ch, 8) local buf = r.new_array(n * ch * 2) buf.clear()
        r.PCM_Source_GetPeaks(c.src, n / c.len, 0, ch, n, 0, buf) c.pk = {}
        for i = 0, n - 1 do local a, b = -9, 9 for k = 1, ch do a, b = math.max(a, buf[i * ch + k]), math.min(b, buf[(n + i) * ch + k]) end c.pk[i + 1] = { math.min(a, 1), math.max(b, -1) } end
        r.PCM_Source_Destroy(c.src) c.src = nil end
    end
    return c
  end
  if SP.n > 40 then for _, q in pairs(SP.waves) do if q.src then r.PCM_Source_Destroy(q.src) end end SP.waves, SP.n = {}, 0 end
  c = { at = now } SP.waves[f] = c SP.n = SP.n + 1
  if not r.file_exists(f) then c.err = "Not found: " .. short(f) return c end
  local src = r.PCM_Source_CreateFromFile(f) local len, qn = 0, true if src then len, qn = r.GetMediaSourceLength(src) end
  local ch = src and r.GetMediaSourceNumChannels(src) or 0
  if not src or qn or len <= 0 or ch < 1 then if src then r.PCM_Source_Destroy(src) end c.err = "Not a sound file: " .. short(f) return c end
  c.src, c.ch, c.full, c.len = src, ch, len, math.min(len, Gen.SMAX) c.building = r.PCM_Source_BuildPeaks(src, 0) ~= 0
  return c
end
-- a = where it starts, b = where it ends (seconds in the file; nothing: all of it)
function SP.set(m, f, a, b)
  f = f:gsub(string.char(92), "/") SP.waves[f] = nil local c = SP.wave(f)
  if c.err then S.msg = c.err return false end
  local v = { start = a and math.min(a / c.len, 1) or 0, stop = b and math.min(b / c.len, 1) or 1 } if v.stop - v.start < .0001 then v.start, v.stop = 0, 1 end v.ls = v.start
  if m.type == "grain" then v = { pos = v.start } end
  local fxn, had = {}, m.s and (m.s.start or m.s.pos) and not S.busy for k in pairs(v) do fxn[k] = had and m.s[k] - 1 end
  local function put() for k, x in pairs(v) do kset(fxn[k], x) end end
  if not had then m.k = m.k or {} for k, x in pairs(v) do m.k[k] = x end end
  m.set = m.set or {} S.msg = c.full > Gen.SMAX and ("Of %s the first %d seconds are used."):format(short(f), Gen.SMAX) or ""
  if m.set.file == f and had then put() r.Undo_OnStateChangeEx2(0, "Grid: part of the sample", 2, -1) return true end
  local msg = S.msg m.set.file = f S.pre = had and put or nil commit("sample " .. short(f)) if S.msg == "" then S.msg = msg end return true
end
-- the selected item: its file and the part of it that is in the item
function SP.item(m)
  local it = r.GetSelectedMediaItem(0, 0) local tk = it and r.GetActiveTake(it)
  if not tk or r.TakeIsMIDI(tk) then S.msg = "Select an item with sound first." return end
  local src, off = r.GetMediaItemTake_Source(tk), r.GetMediaItemTakeInfo_Value(tk, "D_STARTOFFS")
  while r.GetMediaSourceParent(src) do local ok, o = r.PCM_Source_GetSectionInfo(src) if ok then off = off + o end src = r.GetMediaSourceParent(src) end
  local f = r.GetMediaSourceFileName(src, "") if f == "" then S.msg = "That item has no file." return end
  off = math.max(off, 0) return SP.set(m, f, off, off + r.GetMediaItemInfo_Value(it, "D_LENGTH") * r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE"))
end
function SP.pick(m) local ok, f = r.GetUserFileNameForRead(m.set and m.set.file or "", "Sample for the Grid", "") if ok and f ~= "" then SP.set(m, f) end end
-- the next built-in sound of a Granular, or from a file back to the one before
function SP.own(m, by)
  local set, at = Gen.setof(m), 1 for i, n in ipairs(Gen.SOUNDS) do if n == set.sound then at = i end end
  m.set = m.set or {} if set.file ~= "" then m.set.file = nil else m.set.sound = Gen.SOUNDS[(at - 1 + by) % #Gen.SOUNDS + 1] end S.msg = "" commit("sound " .. Gen.setof(m).sound)
end
-- another wavetable, for module m
local function set_table(m, f)
  f = f:gsub(string.char(92), "/") local path, size = TB.take(f) if not path then S.msg = TB.short(f) .. ": " .. size return end
  if DR.is(m) then DR.quit() DR.tok = nil end -- (another table while drawing: the drawing is kept as a file)
  m.set = m.set or {} if Gen.setof(m).table == path and not S.p.draw then return end m.set.table, m.set.size = path, tostring(size) S.msg = "" commit("wavetable " .. TB.short(path)) return true
end
-- files dropped on the canvas (the last item): from Explorer or Finder, REAPER's Media Explorer, other TK windows
local TYPES = { "TK_WORKBENCH_MEDIA_FILE", "REAPER_MEDIAFOLDER", "text/uri-list", "UTF8_STRING", "TEXT", "FILE_PATH", "FILES" }
local function dropped(t)
  for l in tostring(t or ""):gsub("%z", "\n"):gsub("\r", ""):gmatch("[^\n]+") do
    l = l:match("^%s*(.-)%s*$"):gsub('^"', ""):gsub('"$', "")
    if l:lower():match("^file://") then l = l:gsub("^%a+://", ""):gsub("^localhost/", ""):gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end):gsub("^/(%a:)", "%1") end
    if l ~= "" and r.file_exists(l) then return l end
  end
end
-- -> a file that has been let go here, and whether one hangs over the canvas
function SP.drop(inside)
  local f, hang
  if ImGui.BeginDragDropTarget(ctx) then hang = true
    local ok, n = ImGui.AcceptDragDropPayloadFiles(ctx) if ok and (n or 0) > 0 then local got, q = ImGui.GetDragDropPayloadFile(ctx, 0) if got and q ~= "" then f = q end end
    for _, t in ipairs(TYPES) do if f then break end local got, q = ImGui.AcceptDragDropPayload(ctx, t) if got then f = dropped(q) end end
    ImGui.EndDragDropTarget(ctx)
  end
  -- TK Media Browser and Workbench: ExtState TK_DRAG (path, heartbeat); letting go clears it. `claim` = the file lands here
  local p, beat = r.GetExtState("TK_DRAG", "path"), tonumber(r.GetExtState("TK_DRAG", "heartbeat"))
  if p ~= "" and beat and r.time_precise() - beat < .5 then
    local here = inside
    if here and r.JS_Window_FromPoint and not S.docked then here = false local h = r.JS_Window_FromPoint(r.GetMousePosition()) for _ = 1, 8 do if not h then break end if r.JS_Window_GetTitle(h) == "TK Grid" then here = true break end h = r.JS_Window_GetParent(h) end end
    SP.ext = here and p or nil
    if here then hang = true r.SetExtState("TK_DRAG", "claim", tostring(r.time_precise()), false) SP.claimed = true elseif SP.claimed then r.DeleteExtState("TK_DRAG", "claim", false) SP.claimed = nil end
  else if SP.claimed then r.DeleteExtState("TK_DRAG", "claim", false) SP.claimed = nil end if SP.ext then f = f or SP.ext SP.ext = nil end end
  -- (one drag can come both ways; docked, the window under the mouse is REAPER's own, so that is not asked)
  if f then local id, now = f:gsub(string.char(92), "/"), r.time_precise() if SP.last == id and now - SP.at < 1 then f = nil end SP.last, SP.at = id, now end
  return f, hang
end

-- drawing ------------------------------------------------------------------------------------------------------------
local TXT, DIM, EDGE = K.TXT, K.DIM, K.EDGE
local DEF = {} -- worked out once per frame
function def(m, p)
  if not p and DEF[m] then return DEF[m] end if m.type == "box" then DEF[m] = BX.def(m) return DEF[m] end
  local o = Def.def(m, p or S.p, m.type == "modout" and S.p and not p and (m.s and S.routes and S.routes[m.s.val - 1] or {}) or nil) if not p then DEF[m] = o end return o
end
function height(d) return d.h end
-- the middle of knob i, and where the picture is (both from the module's corner)
local function kplace(d, i) local kw = (d.w - 8) / d.cols return 4 + ((i - 1) % d.cols + .5) * kw, d.kt + (i - 1) // d.cols * KH + 20 end
local function picplace(d) local l = d.type == "filter" and 48 or d.type == "lfo" and #d.ins > 2 and 48 or #d.ins > 0 and 43 or 12 if d.env or d.bars or d.pts then return 42, TITLE + 1, d.w - 82, d.body - 2 end return l, TITLE + 2, d.w - l - (d.side and 46 or d.type == "ratchet" and 48 or d.type == "euclid" and 41 or 36), d.body - 4 end
-- a row of choices with its name in front: how wide that is
local function rowname(q) return q[3] and 48 or 0 end
-- what is under the mouse in a row of steps or in an envelope with points (x, y: from the module's corner)
local function ptsof(m, d, f) local x, y, w, h = picplace(d) f = f or function(k) return m.s and m.s[k] and (kget(m.s[k] - 1)) or 0 end
  return K.pts(m.x + x, m.y + y, w, h, d.pts, function(i) return f("t" .. i) end, function(i) return f("l" .. i) end, function(i) return f("c" .. i) end) end
local function knobkey(m, key) for _, k in ipairs(Gen.mdef(m).knobs) do if k[1] == key then return k end end end
local function inpic(m, d, ux, uy)
  if not m.s or S.busy then return end local x, y, w, h = picplace(d)
  if ux < m.x + x - 4 or ux > m.x + x + w + 4 or uy < m.y + y - 4 or uy > m.y + y + h + 4 then return end
  if d.bars then local i = math.max(1, math.min(d.bars, 1 + math.floor((ux - m.x - x - 2) / (w - 4) * d.bars))) return { "bar", m = m, i = i, k = knobkey(m, "s" .. i) } end
  local e, best, hot = ptsof(m, d), 9, nil
  for i = 1, d.pts do local q = math.sqrt((e[i][1] - ux) ^ 2 + (e[i][2] - uy) ^ 2) if q <= best then best = q hot = { "pt", m = m, i = i, e = e, k = knobkey(m, "l" .. i) } end end if hot then return hot end best = 8
  for i = 1, d.pts do local q = math.sqrt((e[i].mx - ux) ^ 2 + (e[i][4] - uy) ^ 2) if q < best and e[i][1] - e[i][3] > 9 then best = q hot = { "bend", m = m, i = i, e = e, k = knobkey(m, "c" .. i) } end end
  return hot or { "ptbg", m = m, e = e }
end
-- the values as last seen: while a change is under way the plug-in can not be asked
local VAL = {}
local function vals(m) return function(k) return VAL[m.id .. "." .. k] end end
local show = Def.show
local function m_s(m, k) return m.s and m.s[k] and m.s[k] - 1 end
local deaf_to, let_through, tables
-- a point more where the mouse is, or the one under the mouse out: those behind it move up a place. `Hold at` stays with its point
local function points_change(m, hot, ux, uy)
  if S.busy or not m.s then return end local n, e, set = def(m).pts, hot.e, Gen.setof(m) local at = math.min(tonumber(set.at), n)
  local function val(i) local o = {} for _, k in ipairs { "t", "l", "c" } do o[k] = kget(m.s[k .. i] - 1) end return o end local v = {} for i = 1, n do v[i] = val(i) end
  if hot[1] == "pt" then if n <= 2 then S.msg = "An envelope has at least 2 points." return end table.remove(v, hot.i) if hot.i < at or at == n then at = math.max(1, at - 1) end
  else if n >= 8 then S.msg = "An envelope has at most 8 points." return end
    local i = n + 1 for j = n, 1, -1 do if ux < e[j][1] then i = j end end
    -- (the room for one line gets smaller with a point more, so the times are kept, not the places)
    local x0 = i > 1 and e[i - 1][1] or e.x0 local kt = knobkey(m, "t1") local new = { l = math.min(1, math.max(0, (e.bot - uy) / (e.bot - e.top))), c = .5 }
    if i <= n then local whole = Gen.val(kt, v[i].t) local f = math.min(.95, math.max(.05, (ux - x0) / math.max(e[i][1] - x0, 1))) new.t = Gen.raw(kt, math.max(whole * f, kt[4])) v[i].t = Gen.raw(kt, math.max(whole * (1 - f), kt[4]))
    else new.t = math.min(1, math.max(0, (ux - x0 - 5) / e.U)) end
    table.insert(v, i, new) if i <= at then at = at + 1 end end
  for i, q in ipairs(v) do for k, x in pairs(q) do kset(m.s[k .. i] - 1, x) r.TrackFX_EndParamEdit(S.tr, S.fx, m.s[k .. i] - 1) end end
  m.set = m.set or {} m.set.n, m.set.at = tostring(#v), tostring(at) commit(hot[1] == "pt" and "envelope point out" or "envelope point")
end
-- the map in the corner: the whole patch small, with a frame around what is in view. Drag in it to go there, click a module
-- to zoom to that one, mouse wheel to zoom
local MAP = { on = r.GetExtState("TK Grid", "map") ~= "0", W = 230, H = 140 }
function MAP.place(ox, oy, w, h)
  if not MAP.on or w < 520 or h < 260 or #S.p.mods == 0 then return end
  local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9 for _, m in ipairs(BX.view()) do local d = def(m) x1, y1, x2, y2 = math.min(x1, m.x), math.min(y1, m.y), math.max(x2, m.x + d.w), math.max(y2, m.y + height(d)) end
  -- (not in the way when everything is there to see already, large enough to read)
  if S.z >= .7 and not MAP.drag and x1 >= -S.x and y1 >= -S.y and x2 <= w / S.z - S.x and y2 <= h / S.z - S.y then return end
  local k = math.min((MAP.W - 16) / (x2 - x1), (MAP.H - 16) / (y2 - y1), .16) local sx, sy = ox + 10, oy + h - MAP.H - 10
  return { sx = sx, sy = sy, k = k, x = sx + MAP.W / 2 - (x1 + x2) / 2 * k, y = sy + MAP.H / 2 - (y1 + y2) / 2 * k }
end
-- the middle of the view to a place in the patch, with a zoom: a short glide, so you see where you go
function MAP.go(x, y, z) MAP.to = { x, y, z, r.time_precise() } end
function MAP.mouse(q, w, h, mx, my, free)
  local z = S.z local cx, cy = w / z / 2 - S.x, h / z / 2 - S.y -- the middle of the view
  local function look(x, y, n) S.z = n S.x, S.y = w / n / 2 - x, h / n / 2 - y end
  if MAP.to then local t = MAP.to local p = math.min(1, (r.time_precise() - t[4]) / .18) MAP.from = MAP.from or { cx, cy, z } local f = MAP.from p = p * p * (3 - 2 * p)
    look(f[1] + (t[1] - f[1]) * p, f[2] + (t[2] - f[2]) * p, f[3] * (t[3] / f[3]) ^ p) if p >= 1 then MAP.to, MAP.from = nil, nil end end
  if not q then MAP.drag = nil return end
  local inside = mx >= q.sx and my >= q.sy and mx < q.sx + MAP.W and my < q.sy + MAP.H
  if not MAP.drag and not (inside and free) then return end
  local px, py = (mx - q.x) / q.k, (my - q.y) / q.k local hit for _, m in ipairs(BX.view()) do local d = def(m) if px >= m.x and py >= m.y and px < m.x + d.w and py < m.y + height(d) then hit = m end end
  if MAP.drag then local g = MAP.drag if math.abs(mx - g.mx) + math.abs(my - g.my) > 3 then g.moved = true end
    if g.moved then look((mx - g.q.x) / g.q.k + g.dx, (my - g.q.y) / g.q.k + g.dy, S.z) end
    if not ImGui.IsMouseDown(ctx, 0) then MAP.drag = nil if not g.moved then local m = g.hit if m then S.sel = m.id local d = def(m) MAP.go(m.x + d.w / 2, m.y + height(d) / 2, math.max(1, math.min(S.z, 1.4))) else MAP.go(px, py, S.z) end end end
  elseif ImGui.IsMouseClicked(ctx, 0) then MAP.to, MAP.from = nil, nil
    -- taken inside the frame it moves along from there, outside it the view jumps to the mouse first
    local a, b = cx - px, cy - py if math.abs(a) > w / z / 2 or math.abs(b) > h / z / 2 then a, b = 0, 0 end MAP.drag = { mx = mx, my = my, hit = hit, dx = a, dy = b, q = q }
  else local wh = ImGui.GetMouseWheel(ctx) if wh ~= 0 then MAP.to, MAP.from = nil, nil look(cx, cy, math.min(2, math.max(.2, z * 1.12 ^ wh))) end end
  return true, hit
end
function MAP.draw(dl, q, w, h, hit)
  local function X(x) return q.x + x * q.k end local function Y(y) return q.y + y * q.k end local x2, y2 = q.sx + MAP.W, q.sy + MAP.H
  ImGui.DrawList_AddRectFilled(dl, q.sx, q.sy, x2, y2, 0x141414F4, 8) ImGui.DrawList_PushClipRect(dl, q.sx + 1, q.sy + 1, x2 - 1, y2 - 1, true)
  for _, c in ipairs(S.p.cables) do local a, _, b = Gen.split(c) local m, n = mod(a), mod(b) if m and n then m, n = BX.face(m), BX.face(n) end if m and n and m ~= n then ImGui.DrawList_AddLine(dl, X(m.x + def(m).w), Y(m.y + 45), X(n.x), Y(n.y + 45), 0x5A5A5AFF, 1) end end
  for _, m in ipairs(BX.view()) do local d, c = def(m), COL[m.type] or m.type == "box" and BX.COL or TXT local lit = m == hit or m.id == S.sel
    ImGui.DrawList_AddRectFilled(dl, X(m.x), Y(m.y), X(m.x + d.w), Y(m.y + height(d)), 0x2A2A2AFF, 2) ImGui.DrawList_AddRectFilled(dl, X(m.x), Y(m.y), X(m.x + d.w), Y(m.y + height(d)), K.fade(c, lit and 0xD0 or 0x70), 2) end
  local a, b, c, d = X(-S.x), Y(-S.y), X(w / S.z - S.x), Y(h / S.z - S.y)
  ImGui.DrawList_AddRectFilled(dl, a, b, c, d, 0xFFFFFF10, 2) ImGui.DrawList_AddRect(dl, a, b, c, d, 0xFFFFFFB0, 2)
  ImGui.DrawList_PopClipRect(dl) ImGui.DrawList_AddRect(dl, q.sx, q.sy, x2, y2, EDGE, 8)
end
local PATHS = { n = 0 } -- cables worked out before
local function canvas()
  DEF = {}
  local w, h = ImGui.GetContentRegionAvail(ctx) w, h = math.max(w, 40), math.max(h, 40)
  local ox, oy = ImGui.GetCursorScreenPos(ctx)
  ImGui.InvisibleButton(ctx, "canvas", w, h, ImGui.ButtonFlags_MouseButtonLeft | ImGui.ButtonFlags_MouseButtonRight | ImGui.ButtonFlags_MouseButtonMiddle)
  local mx, my = ImGui.GetMousePos(ctx)
  if SP.ext or r.GetExtState("TK_DRAG", "path") ~= "" then mx, my = r.GetMousePosition() mx, my = ImGui.PointConvertNative(ctx, mx, my, false) end
  local inside = mx >= ox and my >= oy and mx < ox + w and my < oy + h
  local over = ImGui.IsItemHovered(ctx) or ImGui.IsItemActive(ctx) or S.drag and (S.drag[1] == "new" or S.drag[1] == "own") and inside
  local fall, hang = SP.drop(inside)
  local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_PushClipRect(dl, ox, oy, ox + w, oy + h, true)
  ImGui.DrawList_AddRectFilled(dl, ox, oy, ox + w, oy + h, K.BG)

  if S.fit and #S.p.mods > 0 then S.fit = nil
    local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
    for _, m in ipairs(BX.view()) do x1, y1, x2, y2 = math.min(x1, m.x), math.min(y1, m.y), math.max(x2, m.x + def(m).w), math.max(y2, m.y + height(def(m))) end
    for _, b in ipairs(S.p.boxes or {}) do if b.open then local a, c, e, f = BX.rect(b) x1, y1, x2, y2 = math.min(x1, a), math.min(y1, c), math.max(x2, e), math.max(y2, f) end end
    S.z = math.min(1, math.max(.2, math.min((w - 40) / (x2 - x1), (h - 40) / (y2 - y1))))
    S.x, S.y = (w / S.z - x1 - x2) / 2, (h / S.z - y1 - y2) / 2
  end
  if S.want and S.p then local m = mod(S.want) S.want = nil if m then m = BX.face(m) BX.view() S.sel = m.id local d = def(m) MAP.go(m.x + d.w / 2, m.y + height(d) / 2, math.max(1, math.min(S.z, 1.4))) end end
  local map = MAP.place(ox, oy, w, h) local onmap, maphit = MAP.mouse(map, w, h, mx, my, over and not S.drag and not fall and not hang)
  if onmap then over = false mx, my = -1e5, -1e5 end -- (nothing else hears the mouse then)
  if over then local wh = ImGui.GetMouseWheel(ctx) if wh ~= 0 then MAP.to, MAP.from = nil, nil
    local gx, gy = (mx - ox) / S.z - S.x, (my - oy) / S.z - S.y
    S.z = math.min(2, math.max(.2, S.z * 1.12 ^ wh)) S.x, S.y = (mx - ox) / S.z - gx, (my - oy) / S.z - gy end end
  -- where moved knobs are now: the plug-in tells, as long as it runs
  local beat = r.gmem_read(45) if beat ~= S.beat then S.beat, S.beatat = beat, r.time_precise() end S.lives = r.time_precise() - (S.beatat or 0) < .4 MT.read(S.key)
  local z = S.z S.shown = S.shown or {}
  local function X(x) return ox + (x + S.x) * z end local function Y(y) return oy + (y + S.y) * z end
  local ux, uy = (mx - ox) / z - S.x, (my - oy) / z - S.y -- the mouse in patch units
  local function text(x, y, c, t, size, b) K.text(dl, X(x), Y(y), c, t, (size or 12) * z, b) end
  local function mid(x, y, c, t, size, b) K.mid(ctx, dl, X(x), Y(y), c, t, (size or 12) * z, b) end
  local function fits(t, w, size) if K.width(ctx, t, size) <= w then return t end while K.width(ctx, t .. "..", size) > w and #t > 2 do t = t:sub(1, (utf8.offset(t, -1) or #t) - 1) end return t .. ".." end
  if z > .5 then for gx = (S.x % 20) * z, w, 20 * z do local x = (ox + gx) // 1 ImGui.DrawList_AddRectFilled(dl, x, oy, x + 1, oy + h, K.LINE) end
    for gy = (S.y % 20) * z, h, 20 * z do local y = (oy + gy) // 1 ImGui.DrawList_AddRectFilled(dl, ox, y, ox + w, y + 1, K.LINE) end end

  local function port(m, side, name, c) local b = BX.closed(m) if b then return BX.port(b, m, side, name, c) end local d = def(m)
    if name:find("^k_") then for i, q in ipairs(d.links) do if c and q.c == c or not c and q.k[1] == name:sub(3) then return m.x + 10, m.y + d.ly + (i - .5) * 21 end end return end
    for i, n in ipairs(d[side]) do if n == name then return m.x + (side == "outs" and d.w - 10 or 10), m.y + TITLE + (i - .5) * ROW end end end
  -- the points of a cable; one that goes back runs around, below both modules
  local function path(x1, y1, x2, y2, low)
    local id = x1 .. " " .. y1 .. " " .. x2 .. " " .. y2 .. " " .. (low or "") if PATHS[id] then return PATHS[id] end
    if PATHS.n > 200 then PATHS = { n = 0 } end local t = {} PATHS[id] = t PATHS.n = PATHS.n + 1
    local function curve(ax, ay, bx, by, cx, cy, ex, ey, n) for i = #t == 0 and 0 or 1, n do local s = i / n local u = 1 - s t[#t + 1] = { u ^ 3 * ax + 3 * u * u * s * bx + 3 * u * s * s * cx + s ^ 3 * ex, u ^ 3 * ay + 3 * u * u * s * by + 3 * u * s * s * cy + s ^ 3 * ey } end end
    if low and x2 < x1 + 8 then local d = 26
      curve(x1, y1, x1 + d, y1, x1 + d, low, x1 - 6, low, 14) curve(x1 - 6, low, x1 - 6, low, x2 + 6, low, x2 + 6, low, 1) curve(x2 + 6, low, x2 - d, low, x2 - d, y2, x2, y2, 14)
    else local d = math.max(30, math.abs(x2 - x1) * .5) curve(x1, y1, x1 + d, y1, x2 - d, y2, x2, y2, 24) end
    return t
  end
  local function wire(t, c, th) local q = {} for i, p in ipairs(t) do q[i * 2 - 1], q[i * 2] = X(p[1]), Y(p[2]) end K.poly(dl, q, c, th * math.max(z, .6)) end
  local plugged = {} -- socket -> the colour of its cable
  local wires, back = {}, 0
  local function rewire() wires = {} for i, c in ipairs(S.p.cables) do local a, ao, b, bi = Gen.split(c) local ma, mb = mod(a), mod(b) if ma and mb and not (BX.closed(ma) and BX.closed(ma) == BX.closed(mb)) then local x1, y1 = port(ma, "outs", ao) local x2, y2 = port(mb, "ins", bi, c)
    if x1 and x2 then local low if x2 < x1 + 8 then back = back + 1 low = math.max(BX.face(ma).y + height(def(BX.face(ma))), BX.face(mb).y + height(def(BX.face(mb)))) + 6 + back * 8 end wires[i] = { path(x1, y1, x2, y2, low), KIND[ao] or COL[ma.type], low } plugged[c] = wires[i][2] plugged[a .. ">" .. ao] = wires[i][2] plugged[b .. "<" .. bi] = wires[i][2] end end end end
  local V = BX.view() rewire()

  -- what is under the mouse, the module on top first
  local hot
  for i = #V, 1, -1 do local m = V[i] local d = def(m) local hh = height(d) if m.type == "box" then hot = BX.hot(m, ux, uy) if hot then break end goto next end
    if ux > m.x and ux < m.x + d.w and uy > m.y and uy < m.y + hh then
      for _, side in ipairs { "ins", "outs" } do for _, n in ipairs(d[side]) do local px, py = port(m, side, n)
        if math.abs(uy - py) < ROW / 2 and (side == "ins" and ux < px + 28 or side == "outs" and ux > px - 26) then hot = { side, m = m, n = n } end end end
      if not hot and #d.links > 0 and uy >= m.y + d.ly then local q = d.links[math.floor((uy - m.y - d.ly) / 21) + 1]
        hot = q and { ux < m.x + 18 and "ins" or ux > m.x + d.w - 20 and "unlink" or "amt", m = m, n = "k_" .. q.k[1], c = q.c, l = q } or { "body", m = m } if hot[1] == "amt" then hot.to = MO.word(q, ux - m.x - 19) if hot.to then hot[1] = "swap" end end end
      if not hot then
        local row = math.floor((uy - m.y - d.top) / 24) + 1
        local function pick(l, a) a = a or 0 return l[math.max(1, math.min(#l, 1 + math.floor((ux - m.x - 8 - a) / (d.w - 16 - a) * #l)))] end
        local ey = m.y + d.ey
        if d.bars and uy >= ey and uy < ey + 22 then hot = { "act", m = m, n = pick { "left", "right", "random", "flat" } }
        elseif d.routes and uy >= ey then local i = math.floor((uy - ey - 26) / 20) + 1 local q = d.routes[i]
          hot = uy < ey + 24 and { "send", m = m } or q and { ux > m.x + d.w - 20 and "unroute" or "route", m = m, q = q } or { "body", m = m }
        elseif d.freeze and uy >= ey then hot = { uy < ey + 24 and "freeze" or "body", m = m }
        elseif d.side and uy >= ey then hot = { uy < ey + 24 and "source" or "body", m = m }
        elseif d.scale and uy >= ey then local n = uy >= ey + 24 and K.keyat(ux - m.x - 8, uy - ey - 24, d.w - 16, 40)
          if uy < ey + 22 then local q = m.x + 60 hot = { "scale", m = m, n = ux < q and "root" or "scale", by = ux < q and (ux < m.x + 34 and -1 or 1) or ux < m.x + 78 and -1 or 1 }
          elseif n then hot = { "tone", m = m, n = n } elseif uy >= ey + 68 then hot = { "follow", m = m } else hot = { "body", m = m } end
        elseif d.tab and uy >= ey then
          if uy >= ey + 76 then hot = { ux < m.x + d.w / 2 and "tables" or "draw", m = m } elseif uy >= ey + 58 then hot = { ux < m.x + 26 and "prev" or ux > m.x + d.w - 26 and "next" or "tables", m = m }
          elseif m.s and not S.busy then hot = { "knob", m = m, k = Gen.mdef(m).knobs[1] } else hot = { "body", m = m } end
        elseif d.xy and uy >= ey then
          if uy >= ey + 162 then hot = { "vary", m = m } elseif uy >= ey + 138 then hot = { "corner", m = m, i = pick({ 1, 2, 3, 4 }, 34) }
          else hot = { "pad", m = m } for i, q in ipairs(MO.SPOT) do if math.abs(m.x + 8 + 9 + q[1] * (d.w - 34) - ux) < 9 and math.abs(ey + 2 + 9 + (1 - q[2]) * 112 - uy) < 9 then hot.i = i end end end
        elseif d.wave and uy >= ey then
          if uy >= ey + 74 then hot = { ux < m.x + d.w / 2 and "file" or "item", m = m }
          elseif d.cloud then hot = uy >= ey + 58 and { ux < m.x + 26 and "sprev" or ux > m.x + d.w - 26 and "snext" or "body", m = m } or m.s and not S.busy and { "edge", m = m, k = knobkey(m, "pos"), jump = true } or { "body", m = m }
          else hot = { "wave", m = m } local best = 6 if uy < ey + 58 and m.s and not S.busy and d.set.file ~= "" then for _, k in ipairs(d.knobs) do if k[1] == "start" or k[1] == "stop" or k[1] == "ls" then
            local dd = math.abs(m.x + 8 + (d.w - 16) * kget(m.s[k[1]] - 1) - ux) + (k[1] == "ls" and uy < ey + 30 and 3 or 0) if dd < best then best = dd hot = { "edge", m = m, k = k } end end end end end
        elseif uy < m.y + TITLE then hot = { ux > m.x + d.w - 22 and "close" or ux < m.x + 24 and Gen.canoff(m) and "power" or "title", m = m }
        elseif row >= 1 and row <= #d.rows then hot = { "mode", m = m, row = m.y + d.top + (row - 1) * 24, what = d.rows[row][1], n = pick(d.rows[row][2], rowname(d.rows[row])) }
        elseif row >= 1 and row <= d.nrows then local g = pick(d.togs) hot = { "mode", m = m, what = g[1], n = d.set[g[1]] == "on" and "off" or "on", tip = g[3], name = g[2] }
        else hot = { "body", m = m }
          for i, k in ipairs(d.knobs) do local kx, ky = kplace(d, i) if not k.out and math.abs(ux - m.x - kx) < (d.w - 8) / d.cols / 2 and uy > m.y + ky - 20 and uy < m.y + ky + 34 then hot = { "knob", m = m, k = k, num = uy > m.y + ky + 15 } end end
          if d.type == "out" and d.v > 2 and uy < m.y + d.top and ux > m.x + 34 then hot = { "meter", m = m } end
          if d.bars or d.pts then hot = inpic(m, d, ux, uy) or hot end
          if d.env and m.s and m.s.a and not S.busy then local e = K.env(m.x + 42, m.y + TITLE + 1, d.w - 82, d.body - 2, kget(m.s.a - 1), (kget(m.s.d - 1)), (kget(m.s.s - 1)), (kget(m.s.r - 1)))
            local best = 9 for i = 1, 3 do local q = math.sqrt((e[i][1] - ux) ^ 2 + (e[i][2] - uy) ^ 2) if q < best then best = q hot = { "env", m = m, i = i, e = e } end end end end
      end
      if hot then break end
    end
    ::next::
  end
  if not hot then hot = BX.hotframe(ux, uy) end
  -- which cable is near the mouse
  local loose = S.drag and S.drag[1] == "move" and S.drag.loose
  local own = S.drag and S.drag[1] == "own" and S.drag.q.box.ins[1] and S.drag.q.box.outs[1] if S.drag and S.drag[1] == "own" then hot = nil end if own or S.drag and S.drag[1] == "new" and hot and hot.v then hot = nil end
  if loose or S.drag and S.drag[1] == "new" and hot and hot[1] ~= "title" and not hot.m then hot = nil end
  local near if over and (not hot and (not S.drag or S.drag[1] == "new" or own) or loose) then local best = 8 / z for i, q in pairs(wires) do for j = 2, #q[1] do local a, b = q[1][j - 1], q[1][j] local dx, dy = b[1] - a[1], b[2] - a[2] local l = dx * dx + dy * dy
    local t = l > 0 and math.min(1, math.max(0, ((ux - a[1]) * dx + (uy - a[2]) * dy) / l)) or 0 local dd = math.sqrt((a[1] + t * dx - ux) ^ 2 + (a[2] + t * dy - uy) ^ 2) if dd < best then best = dd near = i end end end end

  -- modules of your own: an open one is a frame behind what is in it
  local G = { X = X, Y = Y, z = z, text = text, mid = mid, fits = fits, plugged = plugged }
  function G.val(m, k) local id, n = m.id .. "." .. k[1], m.s and m.s[k[1]] local v, live if n and not S.busy then v, live = kget(n - 1) S.shown[m.id .. k[1]] = v
    if S.lives then local on = MO.runs(n) for _, q in ipairs(Gen.links(S.p, m)) do on = on or q.k == k end if on then live = r.gmem_read(80000 + n) end end VAL[id] = kval(k, n - 1, live or v) end VAL[id] = VAL[id] or k[3] return v or S.shown[m.id .. k[1]] or 0, live end
  function G.tell(m, k) return show(k, VAL[m.id .. "." .. k[1]]) end
  function G.amt(m, q) local a = m.s and m.s[q.key] and not S.busy and r.TrackFX_GetParam(S.tr, S.fx, m.s[q.key] - 1) or S.shown[q.c] or q.amt[3] S.shown[q.c] = a return a end
  BX.frames(dl, G, hot)
  for _, m in ipairs(V) do if m.type == "box" then BX.draw(dl, m, G, hot, S.drag) goto next end local d = def(m) local hh, w, col = d.h, d.w, COL[m.type] or DIM local mine = hot and hot.m == m and hot[1]
    ImGui.DrawList_AddRectFilled(dl, X(m.x) + 1, Y(m.y) + 3 * z, X(m.x + w) + 1, Y(m.y + hh) + 4 * z, 0x00000070, 10 * z)
    ImGui.DrawList_AddRectFilled(dl, X(m.x), Y(m.y), X(m.x + w), Y(m.y + hh), K.BOX, 9 * z)
    ImGui.DrawList_AddRectFilled(dl, X(m.x), Y(m.y), X(m.x + w), Y(m.y + TITLE - 4), K.BOX2, 9 * z, ImGui.DrawFlags_RoundCornersTop)
    if S.sel == m.id then ImGui.DrawList_AddRect(dl, X(m.x), Y(m.y), X(m.x + w), Y(m.y + hh), K.fade(col, 0xC0), 9 * z, 0, 1.6) end
    local can = Gen.canoff(m) local size = can and K.width(ctx, d.name, 15) > w - 46 and 12 or 15 mid(m.x + w / 2 + (size == 12 and 4 or 0), m.y + (size == 12 and 6 or 4), m.off and DIM or col, fits(d.name, w - (can and 34 or 14), size), size)
    if can then K.power(dl, X(m.x + 13), Y(m.y + 13), 4.6 * z, mine == "power" and TXT or m.off and K.ORANGE or K.OFF, 1.5 * z) end
    if mine or S.sel == m.id then local cx, cy, q, c = X(m.x + w - 12), Y(m.y + 13), 3.5 * z, mine == "close" and TXT or K.OFF ImGui.DrawList_AddLine(dl, cx - q, cy - q, cx + q, cy + q, c, 1.6) ImGui.DrawList_AddLine(dl, cx - q, cy + q, cx + q, cy - q, c, 1.6) end
    for _, side in ipairs { "ins", "outs" } do for _, n in ipairs(d[side]) do local px, py = port(m, side, n) local c = plugged[m.id .. (side == "ins" and "<" or ">") .. n]
      K.port(dl, X(px), Y(py), z, c or KIND[n] or side == "outs" and col or 0x8A8A8AFF, c, mine == side and hot.n == n, K.BOX)
      if side == "ins" then text(px + 9, py - 6.5, DIM, n, 10) else text(px - 9 - K.width(ctx, n, 10), py - 6.5, DIM, n, 10) end end end
    -- the values, for the pictures and the knobs
    local moves = {} for _, q in ipairs(d.links) do moves[q.k[1]] = moves[q.k[1]] or {} table.insert(moves[q.k[1]], q) end
    local P = {} for _, k in ipairs(Gen.mdef(m).knobs) do local id = m.id .. "." .. k[1] local live
      if m.s and m.s[k[1]] and not S.busy then P[k[1]], live = kget(m.s[k[1]] - 1) if S.lives and (moves[k[1]] or MO.runs(m.s[k[1]])) then live = r.gmem_read(80000 + m.s[k[1]]) end VAL[id] = kval(k, m.s[k[1]] - 1, live or P[k[1]]) S.shown[m.id .. k[1]] = P[k[1]] P["~" .. k[1]] = live end
      P[k[1]] = P[k[1]] or S.shown[m.id .. k[1]] or 0 VAL[id] = VAL[id] or k[3] end
    if d.env then local e = K.env(m.x + 42, m.y + TITLE + 1, w - 82, d.body - 2, P.a, P.d, P.s, P.r) local now = (P["~a"] or P["~d"] or P["~s"] or P["~r"]) and K.env(m.x + 42, m.y + TITLE + 1, w - 82, d.body - 2, P["~a"] or P.a, P["~d"] or P.d, P["~s"] or P.s, P["~r"] or P.r) S.envnow = now or S.envnow e.loop = d.set.loop == "on" if now then now.loop = e.loop end K.envdraw(dl, m.x + 42, m.y + TITLE + 1, w - 82, d.body - 2, z, X, Y, e, col, mine == "env" and hot.i or S.drag and S.drag[1] == "env" and S.drag.m == m and S.drag.i, now)
    elseif d.bars then local x, y, pw, ph = picplace(d) local g = S.drag and S.drag[1] == "bar" and S.drag.m == m and S.drag.i
      local at = S.lives and m.s and not S.busy and m.s.rate and r.gmem_read(80300 + m.s.rate) + 1
      K.steps(dl, X(m.x + x), Y(m.y + y), pw * z, ph * z, z, col, d.bars, function(i) return P["s" .. i] end, function(i) return P["~s" .. i] end, at, g or mine == "bar" and hot.i, d.set.bi == "on", d.set.semi == "on")
      for i = 1, d.bars do for j, q in ipairs(moves["s" .. i] or {}) do ImGui.DrawList_AddCircleFilled(dl, X(m.x + x + 2 + (i - .5) * (pw - 4) / d.bars), Y(m.y + y + 5 * j), 2.4 * z, plugged[q.c] or col) end end
    elseif d.pts then local x, y, pw, ph = picplace(d) local g = S.drag and S.drag.m == m and S.drag
      local now = S.lives and m.s and not S.busy and m.s.time and r.gmem_read(80300 + m.s.time) or nil local at = d.set.mode ~= "once" and math.min(tonumber(d.set.at), d.pts) or nil
      local moved for key in pairs(moves) do moved = moved or key:match("^[tlc]%d$") and P["~" .. key] end
      K.ptsdraw(dl, m.x + x, m.y + y, pw, ph, z, X, Y, ptsof(m, d, function(k) return P[k] or 0 end), col, g and g[1] == "pt" and g.i or mine == "pt" and hot.i, g and g[1] == "bend" and g.i or mine == "bend" and hot.i, at, d.set.mode, now)
      if moved then K.ptsdraw(dl, m.x + x, m.y + y, pw, ph, z, X, Y, ptsof(m, d, function(k) return P["~" .. k] or P[k] or 0 end), col, nil, nil, nil, nil, nil, true) end
    elseif d.pic then local x, y, pw, ph = picplace(d) K.PIC[m.type](dl, X(m.x + x), Y(m.y + y), pw * z, ph * z, z, col, vals(m), d.set, d.show and S.lives and m.s and not S.busy and m.s[d.knobs[1][1]] and r.gmem_read(80300 + m.s[d.knobs[1][1]]) or nil)
    elseif d.meter then MT.draw(dl, X, Y, z, m.x, m.y + TITLE, w, mine == "meter")
    elseif d.type == "out" and d.v == 3 then text(m.x + w - 42, m.y + TITLE + 3, mine == "meter" and TXT or DIM, "+ meter", 10)
    elseif d.body > 0 and w < W then K.icon(dl, m.type, X(m.x + w / 2), Y(m.y + TITLE + d.body / 2), 11 * z, col, 1.6 * z) end
    local top = m.y + d.top
    local function chips(list, lit, label, glyph, name) local a = name and 48 or 0 local sw = (w - 16 - a) / #list
      if name then text(m.x + 10, top + 4, DIM, name, 11) end
      ImGui.DrawList_AddRectFilled(dl, X(m.x + 8 + a), Y(top + 1), X(m.x + w - 8), Y(top + 20), K.WELL, 4 * z)
      for i, n in ipairs(list) do local x, l = m.x + 8 + a + (i - 1) * sw, lit(n) local over = mine == "mode" and (not hot.row or hot.row == top) and (hot.n == n or hot.name == label(n)) and (not hot.name or hot.name == label(n))
        if l or over then ImGui.DrawList_AddRectFilled(dl, X(x + 1), Y(top + 2), X(x + sw - 1), Y(top + 19), l and K.fade(col, 0x38) or 0x262626FF, 3 * z) end
        local c = l and col or over and TXT or DIM if not (glyph and K.wave(dl, m.type == "lfo" and (n == "saw" and "rise" or n == "rsaw" and "saw") or n, X(x + sw / 2), Y(top + 10.5), 8 * z, c, 1.6 * z)) then mid(x + sw / 2, top + (#list > 4 and 4 or 3.5), c, label(n), #list > 4 and 10 or 11) end end top = top + 24 end
    for _, q in ipairs(d.rows) do chips(q[2], function(n) return n == d.set[q[1]] end, function(n) return n == "hz" and "Hz" or n == "bar" and "Bar" or n end, q[1] == "wave", q[3]) end
    if #d.togs > 0 then chips(d.togs, function(g) return d.set[g[1]] == "on" end, function(g) return g[2] end) end
    for i, k in ipairs(d.knobs) do local kx, ky = kplace(d, i) local cx, cy = m.x + kx, m.y + ky local pv = P[k[1]]
      local on = mine == "knob" and hot.k == k or S.drag and S.drag.k == k and S.drag.m == m
      local zero = k[4] < 0 and k[5] > 0 and Gen.raw(k, 0) or nil if zero and k[7] == nil then zero = -k[4] / (k[5] - k[4]) end
      K.knob(dl, X(cx), Y(cy), (d.cols > 3 and 11 or 12.5) * z, z, pv, k[2]:find("Volume", 1, true) and 0 or zero or 0, P["~" .. k[1]], col, k.out or (K.DARK[m.type] or {})[k[1]], on)
      local aim = S.drag and S.drag[1] == "cable" and S.drag.from and mine == "knob" and hot.k == k
      for j, q in ipairs(moves[k[1]] or {}) do local a = m.s and m.s[q.key] and not S.busy and r.TrackFX_GetParam(S.tr, S.fx, m.s[q.key] - 1) or q.amt[3] K.reach(dl, X(cx), Y(cy), ((d.cols > 3 and 11 or 12.5) + 5 + 2.5 * j) * z, z, pv, a, plugged[q.c] or col) end
      if aim then ImGui.DrawList_AddCircle(dl, X(cx), Y(cy), 21 * z, S.drag.col, 28, 2 * z) end
      local lab = k.short or d.env and ({ a = "A", d = "D", s = "S", r = "R", vel = "Vel" })[k[1]] or ({ ["Right time"] = "Right", ["Right phase"] = "Right", ["Level A"] = "A", ["Level B"] = "B", ["Level C"] = "C", ["Level D"] = "D" })[(k[2]:gsub(" %b()", ""))] or k[2]:gsub(" %b()", "")
      if on and hot and hot.num and not S.drag then ImGui.DrawList_AddRectFilled(dl, X(cx - 20), Y(cy + 16), X(cx + 20), Y(cy + 31), 0x333333FF, 3 * z) end
      if on and not S.busy and m.s and m.s[k[1]] then lab = show(k, kval(k, m.s[k[1]] - 1, pv)) end
      mid(cx, cy + 17, on and TXT or DIM, fits(lab, (w - 8) / d.cols + 3, d.cols > 3 and 10 or 11), d.cols > 3 and 10 or 11) end
    if d.bars then local ey, sw = m.y + d.ey, (w - 16) / 4 for i, q in ipairs { { "left", "<" }, { "right", ">" }, { "random", "Random" }, { "flat", "Flat" } } do local lit = mine == "act" and hot.n == q[1] local x = m.x + 8 + (i - 1) * sw
      ImGui.DrawList_AddRectFilled(dl, X(x + 1), Y(ey + 1), X(x + sw - 1), Y(ey + 19), lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(x + sw / 2, ey + 3.5, lit and TXT or 0xB8B8B8FF, q[2], 11) end end
    if d.wave then local ey, f = m.y + d.ey, d.set.file local q = SP.wave(f) local x0, x1, y0, y1 = m.x + 8, m.x + w - 8, ey + 2, ey + 56 local over = hang and hot and hot.m == m
      ImGui.DrawList_AddRectFilled(dl, X(x0), Y(y0), X(x1), Y(y1), K.WELL, 3 * z)
      local v = {} for _, k in ipairs { "start", "stop", "ls" } do v[k] = P[k] or k == "stop" and 1 or 0 end local a, b = math.min(v.start, v.stop), math.max(v.start, v.stop)
      if q and q.pk then local n = #q.pk for i, pk in ipairs(q.pk) do local at = (i - .5) / n local x = X(x0 + (x1 - x0) * at) ImGui.DrawList_AddLine(dl, x, Y((y0 + y1) / 2 - pk[1] * 25) - .5, x, Y((y0 + y1) / 2 - pk[2] * 25) + .5, at >= a and at <= b and col or 0x4A4A4AFF, math.max(1, 1.15 * z)) end end
      if f ~= "" and q and not q.err then for _, k in ipairs(d.cloud and {} or { "start", "stop", "ls" }) do if k ~= "ls" or d.set.loop ~= "off" then local x = X(x0 + (x1 - x0) * v[k]) local lit = mine == "edge" and hot.k[1] == k or S.drag and S.drag[1] == "edge" and S.drag.m == m and S.drag.k[1] == k
        ImGui.DrawList_AddLine(dl, x, Y(k == "ls" and y0 + 27 or y0), x, Y(y1), lit and 0xFFFFFFFF or k == "ls" and K.BLUE or TXT, lit and 2.4 or 1.4) end end end
      if d.cloud then K.cloud(dl, X(x0), Y(y0), (x1 - x0) * z, (y1 - y0) * z, z, col, f == "" and d.set.sound, P.pos or 0, Gen.val(knobkey(m, "spray"), P.spray or 0), S.lives and m.s and not S.busy and m.s.pos and r.gmem_read(80300 + m.s.pos) or nil)
        for _, e in ipairs { { "sprev", m.x + 15, -1 }, { "snext", m.x + w - 15, 1 } } do local c, cx, cy = mine == e[1] and TXT or DIM, e[2], ey + 65 K.line(dl, { { X(cx - 3 * e[3]), Y(cy - 5) }, { X(cx + 2 * e[3]), Y(cy) }, { X(cx - 3 * e[3]), Y(cy + 5) } }, c, 1.7 * z) end end
      if over then ImGui.DrawList_AddRect(dl, X(x0), Y(y0), X(x1), Y(y1), 0xFFFFFFFF, 3 * z, 0, 2) end
      if d.cloud then mid(m.x + w / 2, ey + 58, q and q.err and 0xFF5A5AFF or 0xC4C4C4FF, fits(f == "" and d.set.sound or q and q.err or short(f), w - 48, 11), 11)
      elseif f == "" then mid(m.x + w / 2, y0 + 20, over and TXT or DIM, "Drop a sound here", 12) else mid(m.x + w / 2, ey + 58, q and q.err and 0xFF5A5AFF or DIM, fits(q and q.err or short(f), w - 16, 11), 11) end
      for i, t in ipairs { { "file", "File..." }, { "item", "From item" } } do local bw = (w - 20) / 2 local xa = m.x + 8 + (i - 1) * (bw + 4) local lit = mine == t[1]
        ImGui.DrawList_AddRectFilled(dl, X(xa), Y(ey + 74), X(xa + bw), Y(ey + 92), lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(xa + bw / 2, ey + 76, lit and TXT or 0xB8B8B8FF, t[2], 11) end end
    if d.xy then local ey = m.y + d.ey local x0, y0, pw, ph = m.x + 8, ey + 2, w - 16, 130
      K.pad(dl, X(x0), Y(y0), pw * z, ph * z, z, K.ORANGE, P.x or 0, P.y or 0, P["~x"], P["~y"], mine == "pad" and hot.i, function(i, x, y, c) mid(x0 + x * pw, y0 + y * ph - 7, c, MO.NAMES[i], 12) end)
      text(m.x + 10, ey + 141, DIM, "Save", 11) local bw = (w - 16 - 34) / 4
      for i = 1, 4 do local xa = m.x + 8 + 34 + (i - 1) * bw local lit = mine == "corner" and hot.i == i ImGui.DrawList_AddRectFilled(dl, X(xa + 1), Y(ey + 138), X(xa + bw - 1), Y(ey + 157), lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(xa + bw / 2, ey + 140.5, lit and TXT or 0xB8B8B8FF, MO.NAMES[i], 11) end
      local lit = mine == "vary" ImGui.DrawList_AddRectFilled(dl, X(m.x + 8), Y(ey + 162), X(m.x + w - 8), Y(ey + 181), lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(m.x + w / 2, ey + 164.5, lit and TXT or 0xB8B8B8FF, "Vary: surprise me", 11) end
    if d.freeze then local ey, cold = m.y + d.ey, (VAL[m.id .. ".frz"] or 0) > .5 local lit = mine == "freeze"
      ImGui.DrawList_AddRectFilled(dl, X(m.x + 8), Y(ey + 2), X(m.x + w - 8), Y(ey + 22), cold and K.fade(K.BLUE, 0x50) or lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(m.x + w / 2, ey + 5, cold and 0xFFFFFFFF or lit and TXT or 0xB8B8B8FF, "FREEZE", 11) end
    if d.side then local ey, l = m.y + d.ey, Link.sources(S.tr) local lit = mine == "source" local xa, xb = m.x + 8, m.x + w - 8
      ImGui.DrawList_AddRectFilled(dl, X(xa), Y(ey + 2), X(xb), Y(ey + 22), lit and 0x3A3A3AFF or #l > 0 and K.fade(K.BLUE, 0x38) or 0x272727FF, 4 * z)
      mid((xa + xb) / 2 - 5, ey + 5, lit and TXT or #l > 0 and K.BLUE or 0xB8B8B8FF, fits(#l == 0 and "Choose a track" or Link.called(l[1].tr) .. (#l > 1 and " + " .. #l - 1 or ""), w - 44, 11), 11)
      local cx, cy = xb - 9, ey + 12 ImGui.DrawList_AddTriangleFilled(dl, X(cx - 3.5), Y(cy - 2), X(cx + 3.5), Y(cy - 2), X(cx), Y(cy + 2.5), lit and TXT or DIM) end
    if d.scale then local ey = m.y + d.ey local root, mask, fol = math.floor((VAL[m.id .. ".root"] or 0) + .5), math.floor((VAL[m.id .. ".mask"] or 0) + .5), (VAL[m.id .. ".follow"] or 0) > .5 local sc = Gen.scale(root, mask)
      local function step(x0, x1, what, t) ImGui.DrawList_AddRectFilled(dl, X(x0), Y(ey + 2), X(x1), Y(ey + 20), K.WELL, 4 * z) mid((x0 + x1) / 2, ey + 4.5, fol and DIM or TXT, fits(t, x1 - x0 - 24, 11), 11)
        for _, by in ipairs { -1, 1 } do local cx, cy = by < 0 and x0 + 8 or x1 - 8, ey + 11 local lit = mine == "scale" and hot.n == what and hot.by == by K.line(dl, { { X(cx - 2.5 * by), Y(cy - 4) }, { X(cx + 1.5 * by), Y(cy) }, { X(cx - 2.5 * by), Y(cy + 4) } }, lit and TXT or DIM, 1.6 * z) end end
      step(m.x + 8, m.x + 58, "root", Gen.NOTES[root + 1]) step(m.x + 62, m.x + w - 8, "scale", sc and Gen.SCALES[sc][2] or "Own tones")
      K.keys(dl, X(m.x + 8), Y(ey + 24), (w - 16) * z, 40 * z, z, fol and K.BLUE or K.ORANGE, mask, root, mine == "tone" and hot.n)
      local lit = mine == "follow" ImGui.DrawList_AddRectFilled(dl, X(m.x + 8), Y(ey + 69), X(m.x + w - 8), Y(ey + 87), fol and K.fade(K.BLUE, 0x38) or lit and 0x3A3A3AFF or K.WELL, 4 * z) mid(m.x + w / 2, ey + 71.5, fol and K.BLUE or lit and TXT or DIM, "PROJECT KEY", 11) end
    if d.tab then local ey, f = m.y + d.ey, d.set.table local q = TB.get(f) if DR.is(m) then q = DR.picture() S.livepos = P["~pos"] end local x0, x1, y0, y1 = m.x + 8, m.x + w - 8, ey + 2, ey + 56 local over = hang and hot and hot.m == m
      ImGui.DrawList_AddRectFilled(dl, X(x0), Y(y0), X(x1), Y(y1), K.WELL, 3 * z)
      if q.pics then K.table(dl, X(x0), Y(y0), (x1 - x0) * z, (y1 - y0) * z, z, col, q.pics, P.pos or 0, P["~pos"], K.warp(d.set, P["~amt"] or P.amt)) end
      if over then ImGui.DrawList_AddRect(dl, X(x0), Y(y0), X(x1), Y(y1), 0xFFFFFFFF, 3 * z, 0, 2) end
      mid(m.x + w / 2, ey + 59, q.err and 0xFF5A5AFF or 0xC4C4C4FF, fits(q.err or q.name, w - 48, 11), 11)
      for _, e in ipairs { { "prev", m.x + 15, -1 }, { "next", m.x + w - 15, 1 } } do local c, cx, cy = mine == e[1] and TXT or DIM, e[2], ey + 66 K.line(dl, { { X(cx - 3 * e[3]), Y(cy - 5) }, { X(cx + 2 * e[3]), Y(cy) }, { X(cx - 3 * e[3]), Y(cy + 5) } }, c, 1.7 * z) end
      for i, e in ipairs { { "tables", "Tables...", S.tb == m.id }, { "draw", "Draw...", DR.is(m) } } do local lit, a = mine == e[1] or e[3], m.x + 8 + (i - 1) * (w - 14) / 2 local b = a + (w - 18) / 2
        ImGui.DrawList_AddRectFilled(dl, X(a), Y(ey + 76), X(b), Y(ey + 94), lit and 0x3A3A3AFF or 0x272727FF, 4 * z) mid((a + b) / 2, ey + 78, e[3] and col or lit and TXT or 0xB8B8B8FF, e[2], 11) end end
    if d.routes then local ey = m.y + d.ey local isend = mine == "send"
      ImGui.DrawList_AddRectFilled(dl, X(m.x + 8), Y(ey + 2), X(m.x + w - 8), Y(ey + 21), isend and 0x3A3A3AFF or 0x272727FF, 4 * z) mid(m.x + w / 2, ey + 4.5, isend and TXT or 0xB8B8B8FF, "Move last touched knob", 11)
      for i, q in ipairs(d.routes) do local y = ey + 26 + (i - 1) * 20 local lit = hot and hot.q == q or S.drag and S.drag.q and S.drag.q.n == q.n and S.drag.q.fx == q.fx local rw = (w - 30) / 2
        ImGui.DrawList_AddRectFilled(dl, X(m.x + 8), Y(y), X(m.x + w - 22), Y(y + 18), K.WELL, 3 * z)
        ImGui.DrawList_AddRectFilled(dl, X(m.x + 8 + rw * math.min(1, 1 + q.amt)), Y(y), X(m.x + 8 + rw * math.max(1, 1 + q.amt)), Y(y + 18), K.fade(col, 0x60), 3 * z)
        text(m.x + 12, y + 2, lit and TXT or DIM, lit and ("%+.0f %%"):format(q.amt * 100) or fits(q.name, w - 40, 11), 11) text(m.x + w - 17, y + 1, mine == "unroute" and hot.q == q and TXT or DIM, "x", 12) end end
    for i, q in ipairs(d.links) do local y = m.y + d.ly + (i - 1) * 21 local c = plugged[q.c] or DIM local held = S.drag and S.drag[1] == "amt" and S.drag.c == q.c local lit = held or hot and hot.c == q.c and mine == "amt"
      local a = m.s and m.s[q.key] and not S.busy and r.TrackFX_GetParam(S.tr, S.fx, m.s[q.key] - 1) or S.shown[q.c] or q.amt[3] S.shown[q.c] = a
      local x0, x1 = m.x + 19, m.x + w - 20 local rw = (x1 - x0) / 2
      ImGui.DrawList_AddRectFilled(dl, X(x0), Y(y + 1.5), X(x1), Y(y + 19), K.WELL, 3 * z)
      ImGui.DrawList_AddRectFilled(dl, X(x0 + rw * math.min(1, 1 + a)), Y(y + 1.5), X(x0 + rw * math.max(1, 1 + a)), Y(y + 19), K.fade(c, lit and 0x90 or 0x60), 3 * z)
      local pct = ("%+.0f %%"):format(a * 100) local pw = K.width(ctx, pct, 11) text(x0 + 4, y + 3, lit and TXT or 0xC0C0C0FF, q.k[1]:find("^[tl]%d$") and q.k[1]:sub(2) or fits(q.k[2]:gsub(" %b()", ""), x1 - x0 - pw - 12, 11), 11)
      if q.k[1]:find("^[tl]%d$") then for _, e in ipairs { { "l", "Level", 14, 46 }, { "t", "Time", 48, 80 } } do local on, over = q.k[1]:sub(1, 1) == e[1], mine == "swap" and hot.c == q.c and hot.to == e[1]
        ImGui.DrawList_AddRectFilled(dl, X(x0 + e[3]), Y(y + 3), X(x0 + e[4]), Y(y + 17.5), on and K.fade(c, 0xB0) or over and 0x3A3A3AFF or 0x272727FF, 3 * z) mid(x0 + (e[3] + e[4]) / 2, y + 3, (on or over) and TXT or DIM, e[2], 11) end end
      text(x1 - pw - 4, y + 3, lit and TXT or DIM, pct, 11)
      K.port(dl, X(m.x + 10), Y(y + 10.5), z, c, true, mine == "ins" and hot.c == q.c, K.BOX) text(m.x + w - 15, y + 2, mine == "unlink" and hot.c == q.c and TXT or DIM, "x", 12) end
    if m.off then ImGui.DrawList_AddRectFilled(dl, X(m.x), Y(m.y + TITLE - 4), X(m.x + w), Y(m.y + hh), 0x191919B4, 9 * z, ImGui.DrawFlags_RoundCornersBottom) end
    ::next::
  end
  BX.marks(dl, G)
  if #S.p.mods == 0 and not S.drag then local y = oy + h / 2 - 16 K.mid(ctx, dl, ox + w / 2, y, 0xB0B0B0FF, S.p.fx and "An empty effect. Drag a module here, or click one above." or "An empty synth. Drag a module here, or click one above.", 15)
    K.mid(ctx, dl, ox + w / 2, y + 24, 0x808080FF, S.p.fx and "The track is silent until something comes from Audio In and goes to Out." or "You hear it once something goes to Out.", 13) end
  -- cables on top of the modules, as they run from socket to socket
  for i, q in pairs(wires) do local lit = near == i local c = lit and 0xFFFFFFFF or q[2] wire(q[1], 0x00000080, 5) wire(q[1], c, lit and 3.6 or 2.8) local e = q[1][#q[1]] K.arrow(dl, X(e[1]), Y(e[2]), math.max(z, .6), c) end

  -- the mouse
  DEF = {} -- (from here on a module can change)
  local down, up, held = ImGui.IsMouseClicked(ctx, 0), ImGui.IsMouseReleased(ctx, 0), ImGui.IsMouseDown(ctx, 0)
  local g = S.drag
  if ImGui.IsItemHovered(ctx) and not g then
    if down and BX.click(hot, ux, uy, ImGui.IsKeyDown(ctx, ImGui.Mod_Shift) or ImGui.IsKeyDown(ctx, ImGui.Mod_Ctrl)) then
    elseif down and hot then
      local m = hot.m S.sel = hot.v and hot.v.id or m.id
      if hot[1] == "send" then if not S.busy then send(m) end
      elseif hot[1] == "file" then S.later = m.id
      elseif hot[1] == "source" then S.pick = true
      elseif hot[1] == "corner" then MO.save(hot.i)
      elseif hot[1] == "freeze" then if m.s and not S.busy then local n = m.s.frz - 1 kset(n, (kget(n)) > .5 and 0 or 1) r.TrackFX_EndParamEdit(S.tr, S.fx, n) r.Undo_OnStateChangeEx2(0, "Grid: freeze", 2, -1) end
      elseif hot[1] == "vary" then MO.save(1, true)
      elseif hot[1] == "pad" then if m.s and not S.busy then S.drag = { "pad", m = m, i = hot.i } end
      elseif hot[1] == "scale" or hot[1] == "tone" or hot[1] == "follow" then if not S.busy and m.s then local function get(k) return math.floor(kget(m.s[k] - 1) * (k == "mask" and 4095 or k == "root" and 11 or 1) + .5) end
        local root, mask, fol = get "root", get "mask", 0 local sc = Gen.scale(root, mask)
        if hot[1] == "follow" then fol = 1 - get "follow" elseif hot[1] == "tone" then mask = mask ~ 1 << hot.n
        elseif hot.n == "root" then local up = (root + hot.by) % 12 local o = 0 for i = 0, 11 do if mask & 1 << i ~= 0 then o = o | 1 << (i + hot.by) % 12 end end root, mask = up, o -- (tones of your own go along)
        else sc = sc and (sc - 1 + hot.by) % #Gen.SCALES + 1 or 1 mask = Gen.mask(root, sc) end
        for k, v in pairs { root = root / 11, mask = mask / 4095, follow = fol } do kset(m.s[k] - 1, v) r.TrackFX_EndParamEdit(S.tr, S.fx, m.s[k] - 1) end if fol == 1 then Link.follow(true) end r.Undo_OnStateChangeEx2(0, "Grid: scale", 2, -1) end
      elseif hot[1] == "tables" then S.tb = S.tb ~= m.id and m.id or nil
      elseif hot[1] == "draw" then S.later = m.id
      elseif hot[1] == "prev" or hot[1] == "next" then if not S.busy then local f = TB.beside(Gen.setof(m).table, hot[1] == "next" and 1 or -1) if f then set_table(m, f) end end
      elseif hot[1] == "item" then if not S.busy then SP.item(m) end
      elseif hot[1] == "sprev" or hot[1] == "snext" then if not S.busy then SP.own(m, hot[1] == "snext" and 1 or -1) end
      elseif hot[1] == "edge" then local n = m.s[hot.k[1]] - 1 if hot.jump then kset(n, math.min(1, math.max(0, (ux - m.x - 8) / (def(m).w - 16)))) end S.drag = { "edge", m = m, k = hot.k, fxn = n, moved = hot.jump, off = hot.jump and 0 or (kget(n)) - (ux - m.x - 8) / (def(m).w - 16) }
      elseif hot[1] == "act" then if not S.busy and m.s then
        local n = def(m).bars local v = {} for i = 1, n do v[i] = kget(m.s["s" .. i] - 1) end local semi, bi = Gen.setof(m).semi == "on", Gen.setof(m).bi == "on"
        for i = 1, n do local q = hot.n == "left" and v[i % n + 1] or hot.n == "right" and v[(i - 2) % n + 1] or hot.n == "flat" and (bi and .5 or 0) or math.random() if hot.n == "random" and semi then q = math.floor(q * (bi and 24 or 12) + .5) / (bi and 24 or 12) end kset(m.s["s" .. i] - 1, q) r.TrackFX_EndParamEdit(S.tr, S.fx, m.s["s" .. i] - 1) end
        r.Undo_OnStateChangeEx2(0, "Grid: steps " .. hot.n, 2, -1) end
      elseif hot[1] == "bar" then
        if ImGui.IsMouseDoubleClicked(ctx, 0) then local n = m.s["s" .. hot.i] - 1 kset(n, Gen.setof(m).bi == "on" and .5 or 0) r.TrackFX_EndParamEdit(S.tr, S.fx, n) r.Undo_OnStateChangeEx2(0, "Grid: step " .. hot.i, 2, -1) else S.drag = { "bar", m = m, i = hot.i, was = {} } end
      elseif hot[1] == "ptbg" or hot[1] == "pt" and ImGui.IsMouseDoubleClicked(ctx, 0) then if ImGui.IsMouseDoubleClicked(ctx, 0) then points_change(m, hot, ux, uy) else local d = hot.e S.drag = { "pan", x = S.x, y = S.y, mx = mx, my = my } end
      elseif hot[1] == "pt" then S.drag = { "pt", m = m, i = hot.i, x = ux, y = uy, v = { { m.s["t" .. hot.i] - 1, (kget(m.s["t" .. hot.i] - 1)) }, { m.s["l" .. hot.i] - 1, (kget(m.s["l" .. hot.i] - 1)) } }, L = hot.e.U + 5, H = hot.e.bot - hot.e.top }
      elseif hot[1] == "bend" then local n = m.s["c" .. hot.i] - 1 if ImGui.IsMouseDoubleClicked(ctx, 0) then kset(n, .5) r.TrackFX_EndParamEdit(S.tr, S.fx, n) r.Undo_OnStateChangeEx2(0, "Grid: envelope", 2, -1)
        else local q = hot.e[hot.i] S.drag = { "bend", m = m, i = hot.i, y = uy, fxn = n, v = (kget(n)), up = q[2] <= q[5] and 1 or -1 } end
      elseif hot[1] == "env" then local q = hot.i == 1 and { "a" } or hot.i == 2 and { "d", "s" } or { "r" } local v = {} for i, k in ipairs(q) do v[i] = { m.s[k] - 1, (kget(m.s[k] - 1)) } end S.drag = { "env", m = m, i = hot.i, v = v, x = ux, y = uy, L = hot.e.L, H = hot.e.bot - hot.e.top }
      elseif hot[1] == "unroute" then if not S.busy then unsend(hot.q) end
      elseif hot[1] == "route" then S.drag = { "route", q = hot.q, y = my }
      elseif hot[1] == "amt" then if m.s and m.s[hot.l.key] and not S.busy then local n = m.s[hot.l.key] - 1
        if ImGui.IsMouseDoubleClicked(ctx, 0) then kset(n, .5) r.TrackFX_EndParamEdit(S.tr, S.fx, n) r.Undo_OnStateChangeEx2(0, "Grid: modulation amount", 2, -1) else S.drag = { "amt", c = hot.c, fxn = n, v = (kget(n)), y = my } end end
      elseif hot[1] == "swap" then MO.swap(hot.c, hot.to)
      elseif hot[1] == "unlink" then S.drag = { "cut", c = hot.c }
      elseif hot[1] == "meter" then if Gen.mdef(m).meter then MT.clear() elseif not S.busy then commit("meter") end
      elseif hot[1] == "power" then if not S.busy then m.off = not m.off or nil commit((m.off and "off: " or "on: ") .. Gen.mdef(m).name) end
      elseif hot[1] == "close" then del_module(m.id)
      elseif hot[1] == "mode" then m.set = m.set or {} if m.set[hot.what] ~= hot.n then m.set[hot.what] = hot.n Gen.fits(m) commit(hot.what .. " " .. hot.n) end
      elseif hot[1] == "knob" and m.s and not S.busy then
        local fxn = m.s[hot.k[1]] - 1
        if ImGui.IsMouseDoubleClicked(ctx, 0) then if modded(fxn) then local _, lo, hi = r.TrackFX_GetParam(S.tr, S.fx, fxn) kset(fxn, (Gen.raw(hot.k, hot.k[3]) - lo) / (hi - lo)) else r.TrackFX_SetParam(S.tr, S.fx, fxn, Gen.raw(hot.k, hot.k[3])) end r.TrackFX_EndParamEdit(S.tr, S.fx, fxn) r.Undo_OnStateChangeEx2(0, "Grid: reset knob", 2, -1)
        else S.drag = { "knob", m = m, k = hot.k, fxn = fxn, v = (kget(fxn)), y = my, num = hot.num } end
      elseif hot[1] == "outs" and m.type == "modout" then if not S.busy and m.s then S.drag = { "toknob", m = m, id = m.id } end
      elseif hot[1] == "outs" then S.drag = { "cable", from = m.id .. "." .. hot.n, col = KIND[hot.n] or COL[m.type] }
      elseif hot[1] == "ins" then -- a cable that is here already comes along, else a new one is pulled backwards
        for i = #S.p.cables, 1, -1 do local a, b = S.p.cables[i]:match("^(.-)>(.*)$") if hot.c and hot.c == S.p.cables[i] or not hot.c and b == m.id .. "." .. hot.n then S.drag = { "cable", from = a, old = S.p.cables[i], amt = hot.c and amount(hot.c), col = COL[mod(a:match("^%w+")).type] } table.remove(S.p.cables, i) break end end
        S.drag = S.drag or { "cable", to = m.id .. "." .. hot.n, col = COL[m.type] }
      else local loose = thru(m) ~= nil for _, c in ipairs(S.p.cables) do local a, _, b = Gen.split(c) if a == m.id or b == m.id then loose = false end end S.drag = { "move", m = m, dx = ux - m.x, dy = uy - m.y, x = m.x, y = m.y, loose = loose } end
    elseif down and near then S.near = S.p.cables[near] S.drag = { "cut", c = S.near }
    elseif down or ImGui.IsMouseClicked(ctx, 1) or ImGui.IsMouseClicked(ctx, 2) then if not onmap then S.drag = { "pan", x = S.x, y = S.y, mx = mx, my = my } S.sel = nil end end
    g = S.drag
  end
  if g then
    if BX.drag(g, ux, uy, held) then
    elseif g[1] == "own" then
      if inside then local t = g.q.name .. (near and " into this cable" or "") ImGui.DrawList_AddRectFilled(dl, mx + 12, my + 8, mx + 26 + ImGui.CalcTextSize(ctx, t), my + 30, BX.COL, 4) ImGui.DrawList_AddText(dl, mx + 19, my + 12, 0x15171AFF, t) end
      if not held then S.drag = nil if inside then BX.add(g.q, math.floor(ux - W / 2), math.floor(uy - 12), near and S.p.cables[near]) end end
    elseif g[1] == "pan" then S.x, S.y = g.x + (mx - g.mx) / z, g.y + (my - g.my) / z if not (held or ImGui.IsMouseDown(ctx, 1) or ImGui.IsMouseDown(ctx, 2)) then S.drag = nil end
    elseif g[1] == "move" then if mod(g.m.id) ~= g.m then S.drag = nil else g.m.x, g.m.y = math.floor(ux - g.dx + .5), math.floor(uy - g.dy + .5) if not held then S.drag = nil if g.loose and near and insert(g.m, S.p.cables[near]) then commit("plug in module") elseif not g.m.box and (g.m.x ~= g.x or g.m.y ~= g.y) and BX.at(ux, uy) and not S.busy then g.m.box = BX.at(ux, uy).id commit("into box") elseif (g.m.x ~= g.x or g.m.y ~= g.y) and not S.busy then keep_places(S.tr, Link.ident(S.tr, S.fx), S.p) end end end
    elseif g[1] == "knob" then
      if my ~= g.y and not S.busy then g.v = math.min(1, math.max(0, g.v + (g.y - my) * (ImGui.IsKeyDown(ctx, ImGui.Mod_Shift) and .0006 or .005))) g.y = my g.moved = true kset(g.fxn, g.v) end
      if not held then S.drag = nil r.TrackFX_EndParamEdit(S.tr, S.fx, g.fxn) if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: " .. g.k[2], 2, -1) elseif g.num and not S.busy then MT.ask(g, mx, my) end end
    elseif g[1] == "amt" then
      if my ~= g.y and not S.busy then g.v = math.min(1, math.max(0, g.v + (g.y - my) * (ImGui.IsKeyDown(ctx, ImGui.Mod_Shift) and .0005 or .004))) g.y = my g.moved = true kset(g.fxn, g.v) end
      if not held then S.drag = nil r.TrackFX_EndParamEdit(S.tr, S.fx, g.fxn) if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: modulation amount", 2, -1) end end
    elseif g[1] == "bar" then
      if not S.busy and mod(g.m.id) == g.m and (ux ~= g.x or uy ~= g.y) then local d = def(g.m) local x, y, pw, ph = picplace(d) g.x, g.y = ux, uy
        local i = math.max(1, math.min(d.bars, 1 + math.floor((ux - g.m.x - x - 2) / (pw - 4) * d.bars))) local v = math.min(1, math.max(0, (g.m.y + y + ph - 3 - uy) / (ph - 6)))
        if d.set.semi == "on" then local k = d.set.bi == "on" and 24 or 12 v = math.floor(v * k + .5) / k elseif d.set.bi == "on" and math.abs(v - .5) < .025 then v = .5 end
        -- a quick stroke leaves no gaps
        local a, b = g.i, g.last or v for j = a, i, i < a and -1 or 1 do local n = g.m.s["s" .. j] - 1 kset(n, i == a and v or b + (v - b) * (j - a) / (i - a)) g.was[n] = true end g.i, g.last = i, v
        ImGui.SetTooltip(ctx, d.set.semi == "on" and (v < .004 and "rest" or ("%+d st"):format(math.floor((d.set.bi == "on" and v * 24 - 12 or v * 12) + .5))) or v < .004 and "0 (gate: rest)" or ("%.2f"):format(d.set.bi == "on" and 2 * v - 1 or v)) end
      if not held then S.drag = nil for n in pairs(g.was) do r.TrackFX_EndParamEdit(S.tr, S.fx, n) end r.Undo_OnStateChangeEx2(0, "Grid: steps", 2, -1) end
    elseif g[1] == "bend" then
      if uy ~= g.y and not S.busy and mod(g.m.id) == g.m then g.v = math.min(1, math.max(0, g.v + (uy - g.y) * g.up * .012)) g.y = uy g.moved = true kset(g.fxn, math.abs(g.v - .5) < .015 and .5 or g.v) end
      if not held then S.drag = nil r.TrackFX_EndParamEdit(S.tr, S.fx, g.fxn) if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: envelope", 2, -1) end end
    elseif g[1] == "env" or g[1] == "pt" then
      if not S.busy and mod(g.m.id) == g.m and (ux ~= g.x or uy ~= g.y) then g.moved = true for i, q in ipairs(g.v) do q[2] = q[2] + (i == 1 and (ux - g.x) / (g.L - 5) or (g.y - uy) / g.H) kset(q[1], math.min(1, math.max(0, q[2]))) end g.x, g.y = ux, uy end
      if not held then S.drag = nil for _, q in ipairs(g.v) do r.TrackFX_EndParamEdit(S.tr, S.fx, q[1]) end if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: envelope", 2, -1) end end
    elseif g[1] == "pad" then local d = def(g.m) local sx, sy = m_s(g.m, "x"), m_s(g.m, "y")
      if not S.busy and mod(g.m.id) == g.m and sx and (ux ~= g.x or uy ~= g.y) then
        local x, y = math.min(1, math.max(0, (ux - g.m.x - 17) / (d.w - 34))), math.min(1, math.max(0, 1 - (uy - g.m.y - d.ey - 11) / 112))
        if g.i and (not g.x or math.abs(ux - g.ax) + math.abs(uy - g.ay) < 6) then x, y = MO.SPOT[g.i][1], MO.SPOT[g.i][2] g.ax, g.ay = g.ax or ux, g.ay or uy else g.i = nil end
        g.x, g.y = ux, uy kset(sx, x) kset(sy, y) end
      if not held then S.drag = nil if sx then r.TrackFX_EndParamEdit(S.tr, S.fx, sx) r.TrackFX_EndParamEdit(S.tr, S.fx, sy) end r.Undo_OnStateChangeEx2(0, "Grid: Morph", 2, -1) end
    elseif g[1] == "edge" then local v = math.min(1, math.max(0, (ux - g.m.x - 8) / (def(g.m).w - 16) + g.off))
      if v ~= g.v and not S.busy and mod(g.m.id) == g.m then g.moved = g.v ~= nil or g.moved g.v = v if g.moved then kset(g.fxn, v) end end
      if not held then S.drag = nil r.TrackFX_EndParamEdit(S.tr, S.fx, g.fxn) if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: " .. g.k[2], 2, -1) end end
    elseif g[1] == "new" then
      if inside then local t = LIB[g.t][NEWEST[g.t]].name .. (hot and hot.m and " instead of " .. Gen.mdef(hot.m).name or near and " into this cable" or "") ImGui.DrawList_AddRectFilled(dl, mx + 12, my + 8, mx + 26 + ImGui.CalcTextSize(ctx, t), my + 30, COL[g.t], 4) ImGui.DrawList_AddText(dl, mx + 19, my + 12, 0x15171AFF, t)
        if hot and hot.m then local q = hot.m ImGui.DrawList_AddRect(dl, X(q.x) - 3, Y(q.y) - 3, X(q.x + def(q).w) + 3, Y(q.y + height(def(q))) + 3, 0xFFFFFFFF, 11 * z, 0, 2) end end
      if not held then S.drag = nil if inside then drop_new(g.t, hot, near, ux - W / 2, uy - 12) end end
    elseif g[1] == "toknob" then local m = mod(g.id)
      if not m or not m.s or S.busy or ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then S.drag = nil knob_src()
      else local x1, y1 = port(m, "outs", "knob") wire(path(x1, y1, ux, uy), COL.modout, 2.6)
        local own = inside and hot and hot[1] == "knob" and hot.m.s and hot local o = not inside and knob_over()
        if held then knob_src(m) ImGui.SetTooltip(ctx, own and "Move " .. own.m.id .. ": " .. own.k[2] or o and "Move " .. o.name or "To a knob here, or in TK Bit's Devices panel")
        else S.drag = nil knob_src() if own then link(m, S.fx, own.m.s[own.k[1]] - 1) elseif o then knob_drop(m, o) end end end
    elseif g[1] == "route" then local q = g.q
      if my ~= g.y and not S.busy and r.TrackFX_GetFXGUID(S.tr, q.fx) == q.guid then q.amt = math.min(1, math.max(-1, q.amt + (g.y - my) * (ImGui.IsKeyDown(ctx, ImGui.Mod_Shift) and .001 or .01))) g.y = my g.moved = true cfg(q.fx, q.n, "plink.scale", q.amt * 2)
        for _, x in ipairs((S.routes or {})[cfg(q.fx, q.n, "plink.param")] or {}) do if x.fx == q.fx and x.n == q.n then x.amt = q.amt end end end
      if not held then S.drag = nil if g.moved then r.Undo_OnStateChangeEx2(0, "Grid: modulation amount", 2, -1) end end
    elseif g[1] == "cut" then if not held then S.drag = nil for i, c in ipairs(S.p.cables) do if c == g.c then table.remove(S.p.cables, i) commit("pull out cable") break end end end
    elseif g[1] == "cable" then
      local x1, y1 if g.from then local a, n = g.from:match("(%w+)%.(%w+)") x1, y1 = port(mod(a), "outs", n) wire(path(x1, y1, ux, uy), g.col, 2.6) else local a, n = g.to:match("(%w+)%.(%w+)") x1, y1 = port(mod(a), "ins", n) wire(path(ux, uy, x1, y1), g.col, 2.6) end
      if held and hot and g.from and (hot[1] == "knob" or hot.k and hot.k.pic) and hot.m.type ~= "modout" then ImGui.SetTooltip(ctx, "Move " .. hot.k[2]) end
      if not held then S.drag = nil
        local new if hot and g.from and (hot[1] == "ins" or (hot[1] == "knob" or hot[1] == "env" or hot[1] == "bar" or hot[1] == "pt" or hot[1] == "bend") and hot.m.type ~= "modout") then new = g.from .. ">" .. hot.m.id .. "." .. (hot.n or "k_" .. (hot.k and hot.k[1] or ({ "a", "d", "r" })[hot.i])) elseif hot and g.to and hot[1] == "outs" and hot.m.type ~= "modout" then new = hot.m.id .. "." .. hot.n .. ">" .. g.to end
        local there = false for _, c in ipairs(S.p.cables) do there = there or c == new end
        if new and not there then local m = hot and hot.m local was = m and new:find(".k_", 1, true) and not BX.closed(m) and m.y + def(m).h S.p.cables[#S.p.cables + 1] = new carry(new, g.amt) if was then DEF = {} room(m, was) end end
        if new ~= g.old and (g.old or new and not there) then commit(new and "plug in cable" or "pull out cable") end end
    end
  end
  -- a file from elsewhere: on a Sampler, or beside the modules for a new one
  if hang then ImGui.SetTooltip(ctx, hot and hot.m and hot.m.type == "sampler" and "Into this Sampler" or hot and hot.m and hot.m.type == "grain" and "Into this Granular" or hot and hot.m and hot.m.type == "wtable" and "Into this Wavetable" or "A new module with this file") end
  if fall and not S.busy and (hot and hot.m and hot.m.type == "wtable" or fall:lower():match("%.wt$") or fall:lower():match("%.vitaltable$")) then
    if hot and hot.m and hot.m.type == "wtable" then set_table(hot.m, fall) else local f, size = TB.take((fall:gsub(string.char(92), "/"))) if not f then S.msg = size else local m = fresh("wtable", math.floor(ux - W / 2), math.floor(uy - 12)) m.set = m.set or {} m.set.table, m.set.size = f, tostring(size) commit("wavetable " .. TB.short(f)) end end
  elseif fall and not S.busy then local m = hot and hot.m and (hot.m.type == "sampler" or hot.m.type == "grain") and hot.m if m then SP.set(m, fall)
    else local c = SP.wave((fall:gsub(string.char(92), "/"))) if c.err then S.msg = c.err else SP.set(fresh("sampler", math.floor(ux - W / 2), math.floor(uy - 12)), fall) end end end
  if hot and hot.v and not S.drag and over then local t = hot[1] == "boxopen" and (hot.v.open and "Closes it again" or "Shows the modules in it") or hot[1] == "boxedit" and "Its name, and which knobs and sockets are on the front" or hot[1] == "boxdel" and "Remove this module" or hot[1] == "boxbody" and "A module of your own. Drag: move it" or hot[1] == "knob" and Gen.mdef(hot.m).name .. ": " .. hot.k[2] .. (hot.num and "\nClick the number: type a value. Drag: turn the knob" or "") or (hot[1] == "ins" or hot[1] == "outs") and not hot.l and Gen.mdef(hot.m).name .. ": " .. hot.n if t then ImGui.SetTooltip(ctx, t) end end
  if hot and hot.l and not S.drag and over then local q = hot.l ImGui.SetTooltip(ctx, hot[1] == "unlink" and "Pull this cable out" or hot[1] == "ins" and "Drag to another knob, or away" or q.a .. " moves " .. q.k[2] .. "\nDrag up or down: how much, Shift = fine. Double click: 0") end
  if S.drag and S.drag[1] == "pt" and S.drag.m.s and not S.busy then local g = S.drag local kt = knobkey(g.m, "t" .. g.i) ImGui.SetTooltip(ctx, ("%s ms, level %.2f"):format(show(kt, kval(kt, g.v[1][1], (kget(g.v[1][1])))), (kget(g.v[2][1])))) end
  if hot and not S.drag and over then local t = hot[1] == "bar" and "Step " .. hot.i .. ": draw with the mouse. Double click: " .. (Gen.setof(hot.m).bi == "on" and "middle" or "down") .. "\nA cable here moves this step" or hot[1] == "pt" and "Point " .. hot.i .. ": drag. Double click: take it out\nA cable here moves its level; choose Time in the row below for its time" or hot[1] == "swap" and (hot.to == "t" and "The cable moves the time of this point" or "The cable moves the level of this point") or hot[1] == "bend" and "Drag up or down: bend. Double click: straight" or hot[1] == "ptbg" and "Double click: a new point here" or hot[1] == "act" and ({ left = "All steps one place back", right = "All steps one place on", random = "New values for all steps", flat = "All steps to zero" })[hot.n] or nil if t then ImGui.SetTooltip(ctx, t) end end
  if near and not S.drag then ImGui.SetTooltip(ctx, "Click to pull this cable out") end
  if hot and not hot.v and not S.drag and over then if hot[1] == "outs" then ImGui.SetTooltip(ctx, hot.m.type == "modout" and "Drag to a knob here, or in TK Bit's Devices panel" or "Drag to a socket, or to a knob to move it") elseif hot[1] == "title" then ImGui.SetTooltip(ctx, HELP[hot.m.type] or "") elseif hot.num then ImGui.SetTooltip(ctx, Gen.mdef(hot.m).name .. ": " .. hot.k[2] .. "\nClick the number: type a value. Drag: turn the knob") elseif hot[1] == "meter" then ImGui.SetTooltip(ctx, Gen.mdef(hot.m).meter and "How loud the whole Grid is: its highest peak, in dB. The line is 0 dB.\nClick: starts again" or "Click: shows here how loud this Grid is. The sound stays the same") elseif hot[1] == "power" then ImGui.SetTooltip(ctx, hot.m.off and "Click: this module on again, as it was" or "Click: this module off. The sound goes past it as if it were not there; its knobs and cables stay") elseif hot[1] == "close" then ImGui.SetTooltip(ctx, "Remove this module") elseif hot[1] == "sprev" or hot[1] == "snext" then ImGui.SetTooltip(ctx, "Another built-in sound") elseif hot[1] == "pad" then ImGui.SetTooltip(ctx, hot.i and "To corner " .. MO.NAMES[hot.i] or "Drag: all knobs go along between the four corners") elseif hot[1] == "freeze" then ImGui.SetTooltip(ctx, "Holds what came in last: the cloud goes on without new sound.\nThis is a parameter too, so it can be automated") elseif hot[1] == "corner" then ImGui.SetTooltip(ctx, "The sound as you hear it now becomes corner " .. MO.NAMES[hot.i]) elseif hot[1] == "vary" then ImGui.SetTooltip(ctx, "The sound as you hear it becomes A, and B, C and D become\nvariations of it. Other ones with every click; undo goes back") elseif hot[1] == "follow" then ImGui.SetTooltip(ctx, "Goes with the key at the top of TK Bit (without one: C major)") elseif hot[1] == "source" then ImGui.SetTooltip(ctx, "The track that is listened to") elseif hot[1] == "tone" then ImGui.SetTooltip(ctx, Gen.NOTES[hot.n + 1] .. ": click for on or off") elseif hot[1] == "send" then local _, _, nm = touched() ImGui.SetTooltip(ctx, nm and "Lets this signal move: " .. nm or "Turn a knob first: of a plug-in on this track, or one here") elseif hot[1] == "route" then ImGui.SetTooltip(ctx, hot.q.name .. "\nDrag up or down: how much it moves, Shift = fine") elseif hot[1] == "unroute" then ImGui.SetTooltip(ctx, "Stop moving " .. hot.q.name) elseif hot[1] == "mode" and hot.tip then ImGui.SetTooltip(ctx, hot.tip) elseif hot[1] == "env" then ImGui.SetTooltip(ctx, ({ "Attack: drag to the left or right", "Decay: left or right. Sustain: up or down", "Release: drag to the left or right" })[hot.i]) elseif hot[1] == "edge" then ImGui.SetTooltip(ctx, hot.k[2] .. ": drag to the left or right") elseif hot[1] == "file" then ImGui.SetTooltip(ctx, "Choose a sound file") elseif hot[1] == "tables" then ImGui.SetTooltip(ctx, Gen.setof(hot.m).table .. "\nClick: choose another one") elseif hot[1] == "prev" or hot[1] == "next" then ImGui.SetTooltip(ctx, hot[1] == "next" and "The next table in this folder" or "The table before it") elseif hot[1] == "item" then ImGui.SetTooltip(ctx, "The file of the selected item, with the part you see in the item") elseif hot[1] == "wave" and Gen.setof(hot.m).file ~= "" then ImGui.SetTooltip(ctx, Gen.setof(hot.m).file) elseif hot[1] == "knob" then ImGui.SetTooltip(ctx, hot.k[2] .. "\nDrag up or down, Shift = fine, double-click = default") end end
  if S.sel and not next(BX.many) and not S.drag and ImGui.IsWindowFocused(ctx) and ImGui.IsKeyPressed(ctx, ImGui.Key_Delete, false) then if BX.find(S.sel) then BX.remove { [S.sel] = true } else del_module(S.sel) end end
  if next(BX.many) and not S.drag and ImGui.IsWindowFocused(ctx) then if ImGui.IsKeyPressed(ctx, ImGui.Key_Delete, false) then BX.remove(BX.many) elseif ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then BX.clear() end end
  if map then MAP.draw(dl, map, w, h, maphit) if maphit and not MAP.drag then ImGui.SetTooltip(ctx, (maphit.type == "box" and maphit.name or Gen.mdef(maphit).name) .. "\nClick: zoom to it") end end
  -- the scope: what comes out of the chosen module (of Out: what goes in)
  local num, what if S.scope and S.ports and S.sel and not S.busy then local m = mod(S.sel) if m then local o = Gen.mdef(m).outs[1] what = o and m.id .. "." .. o
    if not o then for _, c in ipairs(S.p.cables) do local a, ao, b, bi = Gen.split(c) if b == m.id and not bi:find("^k_") then what = a .. "." .. ao break end end end
    if hot and hot[1] == "outs" and hot.m == m then what = m.id .. "." .. hot.n end num = what and S.ports[what] elseif BX.find(S.sel) then what = BX.find(S.sel).outs[1] num = what and S.ports[what] end end
  r.gmem_write(40, r.CSurf_TrackToID(S.tr, false) - 1) r.gmem_write(41, S.fx) r.gmem_write(42, num or 0) r.gmem_write(44, 1)
  if num then local sw, sh = 260, 120 local sx, sy = ox + w - sw - 10, oy + h - sh - 10
    ImGui.DrawList_AddRectFilled(dl, sx, sy, sx + sw, sy + sh, 0x141414F4, 8) ImGui.DrawList_AddRect(dl, sx, sy, sx + sw, sy + sh, EDGE, 8)
    local N, at, L, R, top = 1920, math.floor(r.gmem_read(43)), {}, {}, .05
    -- (its numbers every other frame)
    local k = S.scoped S.odd = not S.odd if k and k.what == what and S.odd then L, R, top = k.L, k.R, k.top else S.scoped = { what = what, L = L, R = R } for i = 0, N - 1, 4 do local j = 70000 + ((at - N + i) & 4095) * 2 local a, b = r.gmem_read(j), r.gmem_read(j + 1) L[#L + 1] = a R[#R + 1] = b top = math.max(top, math.abs(a), math.abs(b)) end S.scoped.top = top end
    -- starts where the left side goes up through zero, so a tone stands still
    local s0 = 1 for i = 2, #L // 2 do if L[i - 1] < 0 and L[i] >= 0 then s0 = i break end end
    local full = top <= 1 and 1 or top local cy, n = sy + sh / 2 + 6, #L // 2 ImGui.DrawList_AddLine(dl, sx + 6, cy, sx + sw - 6, cy, 0x2A2A2AFF)
    for _, q in ipairs { { R, 0xFFFFFF90 }, { L, COL[mod(what:match("^%w+")).type] or TXT } } do local t = {} for i = 0, n - 1 do t[i * 2 + 1], t[i * 2 + 2] = sx + 6 + i / (n - 1) * (sw - 12), cy - q[1][s0 + i] / full * (sh / 2 - 14) end K.poly(dl, t, q[2], 1.3) end
    ImGui.DrawList_AddText(dl, sx + 8, sy + 4, DIM, ("%s   peak %.2f"):format(what, top <= .05 and 0 or top)) end
  ImGui.DrawList_PopClipRect(dl)
  if S.probe then S.probe = { map = map, x = ox, y = oy, w = w, h = h, X = X, Y = Y, port = port, z = z, kplace = kplace } end
  S.view = { w = w, h = h }
end

-- over the arrange: the window lies exactly on REAPER's track area and follows it. Needs js_ReaScriptAPI
local OV = { can = r.JS_Window_FindChildByID and r.JS_Window_GetRect and r.JS_Window_GetRelated and r.JS_Window_SetPosition and true or false, at = 0 }
OV.on = OV.can and r.GetExtState("TK Grid", "over") == "1"
-- where the arrange is, in this window's coordinates; nothing while it is hidden or too small
function OV.place()
  if not OV.arr or not r.JS_Window_IsWindow(OV.arr) then OV.arr = r.JS_Window_FindChildByID(r.GetMainHwnd(), 1000) end
  if not OV.arr or not r.JS_Window_IsVisible(OV.arr) then return end
  local ok, a, b, c, d = r.JS_Window_GetRect(OV.arr) if not ok then return end
  a, b = ImGui.PointConvertNative(ctx, a, b, false) c, d = ImGui.PointConvertNative(ctx, c, d, false)
  local x, y, w, h = math.min(a, c), math.min(b, d), math.abs(c - a), math.abs(d - b) if w >= 200 and h >= 120 then return x, y, w, h end
end
-- a click brings a window to the front. This one goes back to right above REAPER, so plug-ins and dialogs stay on it.
-- Windows that let the mouse through (names drawn over the arrange by other scripts) go under it.
-- (without making it the active window, as JS_Window_SetZOrder does: that takes the focus from another window and shuts its menu)
function OV.under(h, above) r.JS_Window_SetPosition(h, 0, 0, 0, 0, tostring(above), "NOMOVE,NOSIZE,NOACTIVATE") end
-- a tooltip lets the mouse through as well: it is a topmost window, or belongs to a menu that Windows would move along with it. That stays on top
function OV.overlay(h) if (math.floor(tonumber(r.JS_Window_GetLong(h, "EXSTYLE")) or 0) & 0x8) ~= 0 then return false end local o = r.JS_Window_GetRelated(h, "OWNER") return not o or o == r.GetMainHwnd() end
function OV.order()
  local now = r.time_precise() if now < OV.at then return end OV.at = now + .1
  if not OV.me or not r.JS_Window_IsWindow(OV.me) then OV.me = r.JS_Window_Find("TK Grid", true) end if not OV.me then return end
  if ImGui.IsMouseDown(ctx, 0) then return end
  local h, n = r.JS_Window_GetRelated(r.GetMainHwnd(), "PREV"), 0
  local function through(h) return (math.floor(tonumber(r.JS_Window_GetLong(h, "EXSTYLE")) or 0) & 0x20) ~= 0 end
  while h and n < 200 do
    if h == OV.me then -- (such a window of another script above this one: under it)
      while h and n < 200 do h, n = r.JS_Window_GetRelated(h, "PREV"), n + 1
        if h and r.JS_Window_IsVisible(h) and r.JS_Window_GetClassName(h) == "reaper_imgui_context" and through(h) and OV.overlay(h) then OV.moved = (OV.moved or 0) + 1 OV.under(h, OV.me) return end end
      return
    end
    if r.JS_Window_IsVisible(h) and not through(h) then OV.moved = (OV.moved or 0) + 1 OV.under(OV.me, h) return end
    h, n = r.JS_Window_GetRelated(h, "PREV"), n + 1
  end
end
function OV.set(on) OV.on = on OV.me = nil r.SetExtState("TK Grid", "over", on and "1" or "0", true) end
-- this window has the keyboard after a click, and REAPER's shortcuts do not get through: the common ones by hand
local HELD, SHORT = {}, { { ImGui.Key_Space, 0, 40044 }, { ImGui.Key_Z, ImGui.Mod_Ctrl, 40029 }, { ImGui.Key_Z, ImGui.Mod_Ctrl | ImGui.Mod_Shift, 40030 }, { ImGui.Key_S, ImGui.Mod_Ctrl, 40026 },
  { ImGui.Key_D, ImGui.Mod_Ctrl, BX.duplicate }, { ImGui.Key_C, ImGui.Mod_Ctrl, BX.copy }, { ImGui.Key_V, ImGui.Mod_Ctrl, BX.paste } }
local function keys()
  local on = ImGui.IsWindowFocused(ctx, ImGui.FocusedFlags_RootAndChildWindows) and not ImGui.IsAnyItemActive(ctx) and not ImGui.IsPopupOpen(ctx, "", ImGui.PopupFlags_AnyPopupId | ImGui.PopupFlags_AnyPopupLevel)
  local mods, run = ImGui.GetKeyMods(ctx)
  for _, q in ipairs(SHORT) do if ImGui.IsKeyDown(ctx, q[1]) and not HELD[q[1]] and mods == q[2] and on and (q[1] == ImGui.Key_Space or not (S.busy or S.drag)) then run = q[3] end end
  for _, q in ipairs(SHORT) do HELD[q[1]] = ImGui.IsKeyDown(ctx, q[1]) end
  if type(run) == "function" then run() elseif run then r.Main_OnCommand(run, 0) end
end

-- a click on a knob's number: type it. g: the knob as it was taken hold of
function MT.ask(g, x, y) local key, n = S.key, g.fxn
  MT.open(Gen.mdef(g.m).name .. ": " .. g.k[2]:gsub(" %b()", ""), g.k, kval(g.k, n, (kget(n))), x, y + 8, function(v) if S.key ~= key or S.busy then return end
    kset(n, Gen.norm(g.k, v)) r.TrackFX_EndParamEdit(S.tr, S.fx, n) r.Undo_OnStateChangeEx2(0, "Grid: " .. g.k[2], 2, -1) end) end

-- a flat key: text that lights up
local ROOM -- in the toolbar: a key that does not fit goes to the next line; the first line keeps this much free
local function key(label, lit, tip, col)
  if ROOM and ImGui.GetContentRegionAvail(ctx) < ImGui.CalcTextSize(ctx, (label:gsub("##.*", ""))) + 10 + ROOM then ImGui.NewLine(ctx) ROOM = 0 end
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, lit and (col or K.ORANGE) or 0xB4B4B4FF) local hit = ImGui.Button(ctx, label) ImGui.PopStyleColor(ctx)
  if tip and ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, tip) end return hit
end
local SUM -- (the width of what is drawn while this counts)
local function gap(n) if SUM then SUM = SUM + (n or 2) end ImGui.SameLine(ctx, 0, n or 2) end
-- the keys of the top row: a word or an icon on a small plate, orange when it is on
local function room_for(w) if SUM then SUM = SUM + w end if ROOM and ImGui.GetContentRegionAvail(ctx) < w + ROOM then ImGui.NewLine(ctx) ROOM = 0 end end
local CHIP, LIT = 24, 0x38200EFF
local function chip(label, lit, tip, arrow)
  local text = label:gsub("##.*", "") local w = ImGui.CalcTextSize(ctx, text) + 16 + (arrow and 13 or 0) room_for(w)
  local hit = ImGui.InvisibleButton(ctx, "chip " .. label, w, CHIP) local over = ImGui.IsItemHovered(ctx) local x, y = ImGui.GetItemRectMin(ctx) local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + CHIP, over and (lit and 0x4A2B14FF or 0x2E2E2EFF) or lit and LIT or K.PLATE, 4) local c = lit and K.ORANGE or 0xCCCCCCFF
  ImGui.DrawList_AddText(dl, x + 8, y + (CHIP - ImGui.GetTextLineHeight(ctx)) / 2, c, text)
  if arrow then local cx, cy = x + w - 11, y + CHIP / 2 + 1 ImGui.DrawList_AddTriangleFilled(dl, cx - 3.5, cy - 2, cx + 3.5, cy - 2, cx, cy + 2.5, lit and K.ORANGE or 0x8C8C8CFF) end
  if tip and over then ImGui.SetTooltip(ctx, tip) end return hit
end
-- (lines in a square of -6 .. 6; { x, y, w, h, fill } is a rectangle)
local ICON = {
  back = { { { 2, -4 }, { -2, 0 }, { 2, 4 } } }, on = { { { -2, -4 }, { 2, 0 }, { -2, 4 } } }, plus = { { { -4.5, 0 }, { 4.5, 0 } }, { { 0, -4.5 }, { 0, 4.5 } } }, cross = { { { -4, -4 }, { 4, 4 } }, { { -4, 4 }, { 4, -4 } } },
  fit = { { { -6, -2.5 }, { -6, -5 }, { -3, -5 } }, { { 3, -5 }, { 6, -5 }, { 6, -2.5 } }, { { 6, 2.5 }, { 6, 5 }, { 3, 5 } }, { { -3, 5 }, { -6, 5 }, { -6, 2.5 } }, r = { { -2.5, -1.8, 5, 3.6, true } } },
  tidy = { r = { { -6.5, -5, 3.4, 4 }, { -6.5, 1, 3.4, 4 }, { -1.7, -5, 3.4, 6 }, { 3.1, -5, 3.4, 4 } } },
  scope = { (function() local t = {} for i = 0, 16 do t[i + 1] = { -6.5 + 13 * i / 16, -4.2 * math.sin(2 * math.pi * i / 16) } end return t end)() },
  copy = { r = { { -6.5, -6.5, 8.5, 9.5 }, { -2, -3, 8.5, 9.5 } } },
  pack = { r = { { -6.5, -5.5, 13, 11 }, { -4.2, -3.2, 3.4, 6.4, true }, { .8, -3.2, 3.4, 6.4, true } } },
  look = { (function() local t = {} for i = 0, 24 do t[i + 1] = { 6 * math.cos(math.pi * i / 12), 6 * math.sin(math.pi * i / 12) } end return t end)(), r = { { 0, -5, 2.4, 10, true }, { 2.4, -4, 1.8, 8, true } } },
  map = { r = { { -7, -5, 14, 10 }, { -5, -3, 5, 4, true } } },
  dice = { r = { { -6, -6, 12, 12 }, { -3.8, -3.8, 2.4, 2.4, true }, { -1.2, -1.2, 2.4, 2.4, true }, { 1.4, 1.4, 2.4, 2.4, true } } },
  wand = { { { -6, 6 }, { 1.5, -1.5 } }, { { 3.5, -7 }, { 3.5, -3.4 } }, { { 7, -3.5 }, { 3.9, -3.5 } }, { { 6, -6 }, { 4.6, -4.6 } }, { { 6, -1 }, { 4.8, -2.2 } }, { { 1, -6 }, { 2.2, -4.8 } } },
  bay = { { { -1.5, -3 }, { .5, -3 }, { .5, 3 }, { 2, 3 } }, r = { { -7, -5.2, 5, 4.4 }, { 2, .8, 5, 4.4 } } },
  over = { { { 3.5, -5 }, { -7, -5 }, { -7, 2.5 } }, r = { { -3.5, -1.5, 10.5, 6.5, true } } },
}
local function icon(id, lit, tip, w)
  w = w or 26 room_for(w) local hit = ImGui.InvisibleButton(ctx, "icon " .. id, w, CHIP) local over = ImGui.IsItemHovered(ctx) local x, y = ImGui.GetItemRectMin(ctx) local dl = ImGui.GetWindowDrawList(ctx)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + CHIP, over and (lit and 0x4A2B14FF or 0x2E2E2EFF) or lit and LIT or K.PLATE, 4) local c, cx, cy = lit and K.ORANGE or 0xCCCCCCFF, x + w / 2, y + CHIP / 2
  if id == "help" then ImGui.DrawList_AddText(dl, cx - ImGui.CalcTextSize(ctx, "?") / 2, y + (CHIP - ImGui.GetTextLineHeight(ctx)) / 2, c, "?") else
    for _, l in ipairs(ICON[id]) do local t = {} for i, p in ipairs(l) do t[i] = { cx + p[1], cy + p[2] } end K.line(dl, t, c, 1.5) end
    for _, q in ipairs(ICON[id].r or {}) do local a, b = cx + q[1], cy + q[2] if q[5] then ImGui.DrawList_AddRectFilled(dl, a, b, a + q[3], b + q[4], c, 1) else ImGui.DrawList_AddRect(dl, a, b, a + q[3], b + q[4], c, 1, 0, 1.3) end end end
  if tip and over then ImGui.SetTooltip(ctx, tip) end return hit
end
local function line_between() gap(8) local x, y = ImGui.GetCursorScreenPos(ctx) if ImGui.GetContentRegionAvail(ctx) > 40 then ImGui.DrawList_AddLine(ImGui.GetWindowDrawList(ctx), x, y + 4, x, y + CHIP - 4, 0x3A3A3AFF) end ImGui.Dummy(ctx, 1, CHIP) if SUM then SUM = SUM + 1 end gap(8) end

-- a list that folds out under the key just drawn. body(row): row(text, id, lit, tip) is one line, true when clicked. It stays
-- open while you try one after another (stay), or closes at a click; a click beside it always closes it
local MENU = {}
-- where a list goes: inside this window as long as there is room for it, with a scrollbar when it is longer. One that sticks
-- out is a window of its own to Windows, and with OpenGL ReaImGui keeps a little memory of every one. Only when it opens
-- does it look for its place: after that it stays where it is. The width is known from the second frame on
function MENU.place(id, x, y, wmin, wmax, hmax)
  local at, w = MENU.at, MENU.win if not at or at.id ~= id then at = { id = id, n = 0 } MENU.at = at end at.n = at.n + 1
  local room = w and w[2] + w[4] - 6 - y or 0 if room < 260 then room = 1e6 end
  if at.n <= 2 then if at.w and w and x + at.w > w[1] + w[3] - 6 and at.w <= w[3] - 12 then x = w[1] + w[3] - 6 - at.w end ImGui.SetNextWindowPos(ctx, x, y) end
  ImGui.SetNextWindowSizeConstraints(ctx, wmin or 0, 0, wmax or 1e6, math.min(room, hmax or 1e6))
end
function MENU.seen(id, on) if on then MENU.at.w = ImGui.GetWindowSize(ctx) elseif MENU.at and MENU.at.id == id then MENU.at = nil end end
local function fold(id, hit, stay, body)
  if hit then ImGui.OpenPopup(ctx, id) end local x = ImGui.GetItemRectMin(ctx) local _, y2 = ImGui.GetItemRectMax(ctx)
  if ImGui.IsPopupOpen(ctx, id) then MENU.place(id, x, y2 + 3) else MENU.seen(id) end ImGui.PushStyleColor(ctx, ImGui.Col_PopupBg, 0x1C1C1CFF) ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 10, 8) ImGui.PushStyleVar(ctx, ImGui.StyleVar_ItemSpacing, 8, 5)
  if ImGui.BeginPopup(ctx, id) then local room, sum, fresh_open = ROOM, SUM, MENU.open ~= id ROOM, SUM = nil, nil MENU.open, MENU.rows = id, {} MENU.wide = 150 MENU.seen(id, true)
    body(function(text, n, lit, tip)
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, lit and K.ORANGE or 0xD0D0D0FF) local click = ImGui.Selectable(ctx, text .. "##" .. n, false, stay and ImGui.SelectableFlags_DontClosePopups or 0, MENU.wide) ImGui.PopStyleColor(ctx)
      local a, b = ImGui.GetItemRectMin(ctx) local c, d = ImGui.GetItemRectMax(ctx) MENU.rows[text] = { (a + c) / 2, (b + d) / 2 } if tip and ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, tip) end return click
    end, fresh_open)
    ROOM, SUM = room, sum ImGui.EndPopup(ctx)
  elseif MENU.open == id then MENU.open = nil end
  ImGui.PopStyleVar(ctx, 2) ImGui.PopStyleColor(ctx)
end
local function is_fx(p) return p.fx and true or false end
local function choose(p) if not S.busy then load_example(p) end end
-- Find in Presets, through all three lists: every word in the name, or at the start of a word in the kind it is in, the
-- modules it is made of or what they are set to. Those with it in the name come first
MENU.info = setmetatable({}, { __mode = "k" })
function MENU.about(p)
  local t = MENU.info[p] if t then return t end t = {}
  for _, g in ipairs((p.fx and EXAMPLES or POLY).groups) do for k = 2, #g do if g[k] == p.name then t[1] = g[1] end end end
  for _, m in ipairs(p.mods or {}) do local d = LIB[m.type] and LIB[m.type][m.v] if d then t[#t + 1] = d.name end for k, v in pairs(m.set or {}) do if k ~= "file" and v ~= "on" and v ~= "off" then t[#t + 1] = tostring(v) end end end
  t = " " .. table.concat(t, " "):lower() MENU.info[p] = t return t
end
function MENU.look(find)
  local out, n = {}, 0
  for _, l in ipairs { { "Synths", POLY }, { "Effects", EXAMPLES }, { "My own", OWN.list } } do local a, b = {}, {}
    for i, p in ipairs(l[2]) do local name, all, about = p.name:lower(), true, true for q in find:gmatch("%S+") do local at = name:find(q, 1, true) all = all and at about = about and (at or MENU.about(p):find(" " .. q, 1, true)) end
      if about and p.name ~= "Empty" then local t = all and a or b t[#t + 1] = { p, l[1] .. i } end end
    for _, q in ipairs(b) do a[#a + 1] = q end if #a > 0 then a.name = l[1] out[#out + 1] = a n = n + #a end end
  return out, n
end
-- Presets: synths by kind, effects, and what you kept yourself
local function presets(row, first)
  if first or not MENU.tab then MENU.tab = S.p and OWN.find(S.p.name or "") and "My own" or S.p and S.p.fx and "Effects" or "Synths" MENU.kind = nil MENU.find = "" end
  local find = MENU.find:lower():match("^%s*(.-)%s*$") find = find ~= "" and find or nil
  for i, t in ipairs { "Synths", "Effects", "My own" } do if i > 1 then gap(4) end if chip(t .. "##tab", not find and MENU.tab == t) then if MENU.tab ~= t then MENU.kind = nil end MENU.tab = t MENU.find = "" find = nil end local a, b = ImGui.GetItemRectMin(ctx) MENU.rows["tab " .. t] = { a + 10, b + 10 } end
  gap(14) local cx, cy = ImGui.GetCursorPos(ctx) ImGui.SetCursorPos(ctx, cx, cy + 2) ImGui.SetNextItemWidth(ctx, 170) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x2A2A2AFF) if first then ImGui.SetKeyboardFocusHere(ctx) end
  local _, s = ImGui.InputTextWithHint(ctx, "##pfind", "Find a preset", MENU.find) ImGui.PopStyleColor(ctx)
  local enter = ImGui.IsItemDeactivated(ctx) and (ImGui.IsKeyDown(ctx, ImGui.Key_Enter) or ImGui.IsKeyDown(ctx, ImGui.Key_KeypadEnter))
  if ImGui.IsItemHovered(ctx) and not find then ImGui.SetTooltip(ctx, "Looks in Synths, Effects and My own: at the name, the kind, and the modules in it (compressor, 303, choir).\nEnter: the first one found") end
  MENU.find = s gap(2) ImGui.SetCursorPosY(ctx, cy) if icon("cross", false, "Shows the lists again", 20) then MENU.find = "" find = nil end
  ImGui.Dummy(ctx, 1, 2) local list = MENU.tab == "Synths" and POLY or MENU.tab == "Effects" and EXAMPLES or OWN.list
  if not find then for _, p in ipairs(list) do MENU.wide = math.max(MENU.wide, ImGui.CalcTextSize(ctx, p.name) + 12) end end
  local function one(p, id) local same = takes_place(p) local lit = same and S.p.name == p.name
    if row(p.name, id, lit, same and "Takes the place of Grid " .. S.nr .. " (Ctrl+Z brings it back)" or "Is added to this track") then choose(p) end return lit end
  local function beside(b) local x3 = ImGui.GetItemRectMin(ctx) local _, y4 = ImGui.GetItemRectMax(ctx) ImGui.DrawList_AddLine(ImGui.GetWindowDrawList(ctx), x3 - 14, b, x3 - 14, y4, 0xFFFFFF22) end
  if find then
    local l, n = MENU.look(find) if n == 0 then ImGui.TextDisabled(ctx, "Nothing with this in it.") return end if enter then choose(l[1][1][1]) end
    for _, g in ipairs(l) do for i = 1, math.min(#g, 56) do MENU.wide = math.max(MENU.wide, ImGui.CalcTextSize(ctx, g[i][1].name) + 12) end end
    -- in columns of 14 lines, 56 at most
    local at, _, top = 0, ImGui.GetCursorScreenPos(ctx) local function line() if at % 14 == 0 then if at > 0 then ImGui.EndGroup(ctx) if at > 14 then beside(top) end ImGui.SameLine(ctx, 0, 24) end ImGui.BeginGroup(ctx) end at = at + 1 end
    local shown = 0 for _, g in ipairs(l) do if at < 55 then if at % 14 == 13 then line() ImGui.TextDisabled(ctx, "") end line() ImGui.TextDisabled(ctx, g.name) for _, q in ipairs(g) do if at < 56 then line() one(q[1], q[2]) shown = shown + 1 end end end end
    ImGui.EndGroup(ctx) if at > 14 then beside(top) end if shown < n then ImGui.TextDisabled(ctx, "And " .. n - shown .. " more: type another word.") end
    return end
  if list.groups then
    if not MENU.kind then MENU.kind = 1 for i, g in ipairs(list.groups) do for k = 2, #g do if S.p and S.p.name == g[k] then MENU.kind = i end end end end
    ImGui.BeginGroup(ctx) for i, g in ipairs(list.groups) do if row(g[1], "kind" .. i, i == MENU.kind) then MENU.kind = i end end ImGui.EndGroup(ctx)
    local a, b = ImGui.GetItemRectMin(ctx) local _, d = ImGui.GetItemRectMax(ctx)
    ImGui.SameLine(ctx, 0, 24) ImGui.BeginGroup(ctx) local g = list.groups[MENU.kind]
    for k = 2, #g do for _, p in ipairs(list) do if p.name == g[k] then one(p, "p" .. k) break end end end
    if g[1] == "With your own sample" then ImGui.TextDisabled(ctx, "Put a sound file in the Sampler.") ImGui.TextDisabled(ctx, "It stays when you try the next.") end
    ImGui.EndGroup(ctx) local x3 = ImGui.GetItemRectMin(ctx) local _, y4 = ImGui.GetItemRectMax(ctx) ImGui.DrawList_AddLine(ImGui.GetWindowDrawList(ctx), x3 - 14, b, x3 - 14, math.max(d, y4), 0xFFFFFF22)
    return end
  if #list == 0 then ImGui.TextDisabled(ctx, "Nothing yet. Save keeps the Grid you see now in this list.") end
  if MENU.tab == "My own" and #BX.list > 0 then ImGui.TextDisabled(ctx, "Whole Grids. The modules you made are in the row above the patch, under My modules.") end
  -- in columns: no list higher than the window
  local mine, per, n = nil, math.max(14, math.ceil(#list / 4)), 0 local _, top = ImGui.GetCursorScreenPos(ctx)
  local own = MENU.tab == "My own"
  for _, fx in ipairs(own and { false, true } or { "all" }) do local head = not own
    for i, p in ipairs(list) do if fx == "all" or is_fx(p) == fx then
      if n % per == 0 then if n > 0 then ImGui.EndGroup(ctx) if n > per then beside(top) end ImGui.SameLine(ctx, 0, 24) end ImGui.BeginGroup(ctx) end n = n + 1
      if not head then head = true ImGui.TextDisabled(ctx, fx and "Effects" or "Synths") end
      if one(p, "p" .. i) and own then mine = p.name end end end end
  if n > 0 then ImGui.EndGroup(ctx) if n > per then beside(top) end end
  if MENU.tab == "My own" and (mine or OWN.gone) then ImGui.Separator(ctx)
    if mine and row("Delete " .. mine, "del", false, "Takes it off this list. The Grid on this track stays.") then OWN.delete(mine) end
    if OWN.gone and row("Put " .. OWN.gone.name .. " back", "back", false, "It was deleted just now") then OWN.back() end end
end
-- the preset before or after this one, of the same list: yours when this is one of yours. A click while the last one is
-- still being put in waits for it
local STEP = {}
function STEP.list() local fx = S.p and is_fx(S.p) or false local mine = S.p and OWN.find(S.p.name or "") local l = {} if mine and is_fx(mine) == fx then for _, p in ipairs(OWN.list) do if is_fx(p) == fx then l[#l + 1] = p end end return l end
  local all = fx and EXAMPLES or POLY for _, g in ipairs(all.groups) do for k = 2, #g do for _, p in ipairs(all) do if p.name == g[k] and p.name ~= "Empty" then l[#l + 1] = p break end end end end return l end
function STEP.go(by) STEP.by = (STEP.by or 0) + by end
function STEP.run() if not STEP.by or S.busy or not S.p and #(S.list or {}) > 0 then return end if STEP.by == 0 then STEP.by = nil return end local l, at = STEP.list() for i, p in ipairs(l) do if S.p and p.name == S.p.name then at = i end end
  local by = STEP.by STEP.by = nil if #l > 0 then load_example(l[at and (at - 1 + by) % #l + 1 or by > 0 and 1 or #l]) end end
-- a Grid's number and the name of what was loaded in it. Of the ones not shown the name is read from the track once
local NAMES = {}
local function tab_name(i, fx)
  local id = (r.TrackFX_GetFXGUID(S.tr, fx) or "") .. (Link.ident(S.tr, fx) or "")
  if i == S.nr and S.p and S.fx == fx then NAMES[id] = S.p.name or "" elseif not NAMES[id] then local p = Link.patch(S.tr, fx) NAMES[id] = p and p.name or "" end
  local n = NAMES[id]:gsub("#", "") if n == "" or n == "Empty" then return "Grid " .. i end
  if (utf8.len(n) or 0) > 26 then n = n:sub(1, utf8.offset(n, 25) - 1) .. "..." end return #S.list > 1 and i .. "  " .. n or n
end
local EAR, NOTENAMES = { at = 0 }, { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local function glide() for _, m in ipairs(S.p.mods) do if m.type == "glide" then return m end end end
local function paste() if SH.row and not SH.row.code then SH.row = nil else SH.get() end end
-- what an effect hears of the notes, so a hanging note or a silent keyboard can be seen
local function ear()
  local hear, n = EAR, math.floor(r.gmem_read(46)) local c = r.gmem_read(47)
  if hear.key ~= S.key then hear.key, hear.count, hear.at = S.key, nil, 0 end if hear.count and c ~= hear.count then hear.at = r.time_precise() end hear.count = c
  local lit = n > 0 or r.time_precise() - hear.at < .15 if n > 0 then hear.name = NOTENAMES[(n - 1) % 12 + 1] .. ((n - 1) // 12 - 1) end
  if chip("Note: " .. (lit and hear.name or "none") .. "##ear", lit, "The note this effect hears now. Lit while nobody plays: a note hangs, or the notes come from a MIDI item on this track.\nClick: let go of every note.") then r.gmem_write(48, 1) end
end
-- on the right: how it sounds, then what you see
-- the colours of this window: as TK Theme Bit's other windows, or a choice of its own (the skin then reads another name)
local LOOK = { SK = r.TKBIT_SKIN, KEY = "grid_colours" }
function LOOK.now() return r.GetExtState(LOOK.SK.EXT, LOOK.KEY) end
function LOOK.set(v) local SK = LOOK.SK r.SetExtState(SK.EXT, LOOK.KEY, v, true) SK.KEY = v ~= "" and LOOK.KEY or "panel_colours" SK.set_look(LOOK.KEY, v) end
if LOOK.SK and LOOK.now() ~= "" then LOOK.set(LOOK.now()) LOOK.SK.watch() end
-- TK Patchbay, when it is installed too and knows the way here: its own small file opens it on a track's FX chain. Without that
-- file, or with one of a kind this does not know, there is no key
local BAY = {}
for _, n in ipairs { "TKFXBPatchbayOpen.lua", "TKFXBPatchbayOpen_Standalone.lua" } do local f = HERE .. "../FX/" .. n
  if not BAY.m and r.file_exists(f) then local ok, m = pcall(dofile, f) if ok and type(m) == "table" and m.api == 1 and type(m.open) == "function" then BAY.m = m end end end
-- (after this window is drawn: opening it can start another script)
-- a newer one also gives the Patchbay as tabs in this window: Project | Chain | Grid (set up in the first frame)
BAY.tabs = BAY.m and BAY.m.tabs
function BAY.up() local t = BAY.tabs if not t then return end BAY.tabs = nil
  local ok, q = pcall(t, { ctx = ctx, K = K, over = function() return OV.on end, close = function() S.quit = true end }) if ok and type(q) == "table" then BAY.t = q end end
function BAY.go() local tr = S.tr local g = r.TrackFX_GetFXGUID(tr, S.fx) if not g then return end r.defer(function()
  if not r.ValidatePtr2(0, tr, "MediaTrack*") then return end
  local ok, done = pcall(BAY.m.open, tr, g) if not ok or done == false then S.msg = "The Patchbay did not open." end end) end
-- in the colours of a dark theme: many have their greys so close together that the lines and the modules sink into the
-- background. What lies too close to it here gets some of the text's colour, until it is as far off as in Bit's own colours
LOOK.own, LOOK.apart = {}, { LINE = { "BG", 10 }, BOX = { "BG", 14 }, BOX2 = { "BG", 23 }, PLATE = { "WIN", 16 }, TILE = { "WIN", 17 },
  RING = { "BOX", 20 }, CAP = { "BOX", 25 }, RIM = { "BOX", 35 } }
for k in pairs(LOOK.apart) do LOOK.own[k] = K[k] end
function LOOK.light(c) return ((c >> 24 & 255) * 299 + (c >> 16 & 255) * 587 + (c >> 8 & 255) * 114) / 1000 end
function LOOK.tone() local SK = LOOK.SK if not SK then return end
  local own = LOOK.own if not SK.on or SK.light then for k, c in pairs(own) do K[k] = c end return end
  local txt, base = SK.map(0xE6E6E6FF, 1), { BG = LOOK.light(SK.map(K.BG, 3)), WIN = LOOK.light(SK.map(0x0E0E0EFF)) } local tl = LOOK.light(txt)
  base.BOX = math.max(LOOK.light(SK.map(own.BOX, 3)), base.BG + LOOK.apart.BOX[2])
  for k, a in pairs(LOOK.apart) do local c = SK.map(own[k], 3) local l, want = LOOK.light(c), base[a[1]] + a[2]
    if l < want and tl > want then local t, o = (want - l) / (tl - l), 255
      for b = 8, 24, 8 do local v = c >> b & 255 o = o | math.floor(v + ((txt >> b & 255) - v) * t + .5) << b end
      K[k] = o SK.keep(o) else K[k] = own[k] end end end
local function right_side()
  if S.p then
    if S.fx and Gen.takes(S.p) then ear() gap(4) end
    if not S.p.fx then local gl, n = glide(), S.p.poly or 8
      fold("voices", chip(n .. (n == 1 and " voice" or " voices") .. "##voices", gl ~= nil or S.p.thru or MENU.open == "voices", "How many notes sound at once, Glide / Mono and Pass notes. Orange: one of those two is on", true), true, function(row)
        for _, v in ipairs { 1, 2, 4, 8, 16 } do if row(v .. (v == 1 and " voice" or " voices"), "v" .. v, n == v) and n ~= v and not S.busy then S.p.poly = v commit(v .. " voices") end end ImGui.Separator(ctx)
        if row("Glide / Mono", "glide", gl ~= nil, gl and "Shows the module Glide in this Grid" or "Adds the module Glide: glide, mono, legato and the range of the pitch wheel") then if gl then S.sel = gl.id S.fit = true elseif not S.busy then
          local x, y = 1e9, 0 for _, m in ipairs(S.p.mods) do x = math.min(x, m.x) end for _, m in ipairs(S.p.mods) do if m.x < x + W then y = math.max(y, m.y + height(def(m)) + 24) end end
          add_module("glide", x, math.floor(y)) S.fit = true end end
        if row("Pass notes", "thru", S.p.thru, "Also gives the notes to what comes after this Grid on the track, so an effect there can hear them. A second synth there plays them too.") and not S.busy then S.p.thru = not S.p.thru or nil commit(S.p.thru and "pass notes" or "keep notes") end
      end) gap(4) end
    local two = (S.p.os or 1) == 2 if chip("2x", two, "2x quality: cleaner with distortion and FM, and about twice the CPU") and not S.busy then S.p.os = two and 1 or 2 commit(two and "Normal" or "2x quality") end
    line_between()
    if icon("fit", false, "Fit: everything in view") then S.fit = true end gap(4)
    if icon("tidy", false, "Tidy up: puts the modules in columns, following the cables") then if S.p.boxes then BX.fold_all() BX.arrange() else arrange(S.p) end S.fit = true keep_places(S.tr, Link.ident(S.tr, S.fx), S.p) end gap(4)
    if icon("pack", BX.choosing or next(BX.many) ~= nil, "Make one module out of several: choose them, and give it the knobs you want.\nQuick way: hold Shift and drag around them") then if BX.choosing or next(BX.many) then BX.clear() else BX.choosing = true end end gap(4)
    fold("copy", icon("copy", MENU.open == "copy", "Duplicate, copy and paste modules"), false, function(row) local on = BX.picked() ~= nil
      if row("Duplicate   Ctrl+D", "dup", false, on and "A copy of the chosen modules, with the same knobs and the same cables coming in" or "Click a module first, or hold Shift and drag around several") then if on then BX.duplicate() else S.msg = "Click a module first, or hold Shift and drag around several." end end
      if row("Copy   Ctrl+C", "copy", false, on and "Copies the chosen modules, to paste them in this Grid or in another one" or "Click a module first, or hold Shift and drag around several") then if on then BX.copy() else S.msg = "Click a module first, or hold Shift and drag around several." end end
      if row("Paste   Ctrl+V", "paste", false, BX.held() and "Puts the copied modules in this Grid" or "Nothing copied yet") then if BX.held() then BX.paste() else S.msg = "Nothing copied yet." end end end) gap(4)
    if icon("scope", S.scope, "Scope: shows what comes out of the chosen module") then S.scope = not S.scope end gap(4)
    if icon("map", MAP.on, "Map: the whole Grid small, in the corner. Drag in it to go there, click a module to zoom to it, mouse wheel: zoom. It stays away while you see everything already") then MAP.on = not MAP.on r.SetExtState("TK Grid", "map", MAP.on and "1" or "0", true) end gap(4)
  end
  if BAY.m and S.fx then if icon("bay", false, "Patchbay: shows this Grid in the FX chain of its track") then if BAY.t then BAY.t.to("chain", S.tr, r.TrackFX_GetFXGUID(S.tr, S.fx)) else BAY.go() end end gap(4) end
  if LOOK.SK then fold("look", icon("look", MENU.open == "look", "The colours of this window: Bit's own, or those of your REAPER theme"), false, function(row) local v = LOOK.now()
    if row("Colours of my theme", "any", v == "any", "Goes along with the REAPER theme you use, dark or light") then LOOK.set("any") end
    if row("Bit's own colours", "bit", v == "bit", "Dark, with orange, whatever theme you use") then LOOK.set("bit") end
    if row("Same as TK Theme Bit", "same", v == "", "As its other windows: Settings, Window, Panel colours") then LOOK.set("") end end) gap(4) end
  if icon("help", S.help, "Help: how it works") then S.help = not S.help end
  if OV.can then gap(4) if icon("over", OV.on, OV.on and "Over arrange: back to a window of its own" or "Over arrange: lies on REAPER's track area and follows it") then OV.want = not OV.on end end
end
local WIDE = 300 -- (of the right side, added up while it is drawn)
local function toolbar()
  if OV.on then -- (no title bar there: its own cross, always in view)
    local x, y = ImGui.GetCursorPos(ctx) ImGui.SetCursorPos(ctx, ImGui.GetWindowWidth(ctx) - 34, y)
    if icon("cross", false, "Close the Grid") then S.quit = true end ImGui.SetCursorPos(ctx, x, y)
  end
  STEP.run() RO.step() WZ.run() ROOM = OV.on and 30 or 0
  -- on the left: the tabs, the track
  if BAY.t then BAY.t.bar(S.tr, S.fx) end
  local _, name = r.GetTrackName(S.tr) local nx, ny = ImGui.GetCursorScreenPos(ctx) local nw = ImGui.CalcTextSize(ctx, name) ImGui.Dummy(ctx, nw, CHIP) ImGui.DrawList_AddText(ImGui.GetWindowDrawList(ctx), nx, ny + (CHIP - ImGui.GetTextLineHeight(ctx)) / 2, 0x969696FF, name)
  -- the presets: before the names of the Grids, so these keys stay where they are whatever is loaded
  gap(12) if icon("back", false, "The preset before this one. It takes the place of this Grid (Ctrl+Z brings it back)", 24) then STEP.go(-1) end gap(2)
  fold("presets", chip("Presets", MENU.open == "presets", "Ready-made synths and effects, and your own", true), true, presets)
  gap(2) if icon("on", false, "The next preset. It takes the place of this Grid (Ctrl+Z brings it back)", 24) then STEP.go(1) end
  gap(6) if icon("dice", RO.on, "Dice: throws a new Grid for you") then RO.on = not RO.on WZ.on = false end gap(4) if icon("wand", WZ.on, "Build: make a synth or effect step by step, by choosing") then WZ.on = not WZ.on RO.on = false end line_between()
  -- the Grids of this track, and a new one
  for i, fx in ipairs(S.list or {}) do if i > 1 then gap(4) end if chip(tab_name(i, fx) .. "##tab" .. i, S.nr == i, "Grid " .. i .. " on this track") and S.nr ~= i then S.nr = i S.key = nil end end
  if S.p or #(S.list or {}) > 0 then gap(4)
    fold("more", icon("plus", MENU.open == "more", "Another Grid on this track, a code of somebody else, or this one away"), false, function(row)
      if row("New Poly Grid", "poly", false, "A synth, played with MIDI") then add_grid(POLY[1]) end if row("New FX Grid", "fx", false, "An effect for the sound of this track") then add_grid(EXAMPLES[1]) end
      if row("Empty synth", "eps", false, "Nothing in it at all: build a synth from the first module") then add_grid(BLANK.poly) end if row("Empty effect", "efx", false, "Nothing in it at all: build an effect from the first module") then add_grid(BLANK.fx) end ImGui.Separator(ctx)
      if row("Paste code", "paste", false, "Loads a Grid from a code you copied. It starts with TKG1:") then paste() end
      if S.fx then ImGui.Separator(ctx) if row("Remove Grid " .. S.nr, "gone", false, "Takes this Grid off the track (Ctrl+Z brings it back)") then S.away = true end end end)
  else if chip("+ Poly Grid", false, "A synth, played with MIDI") then add_grid(POLY[1]) end gap(4) if chip("+ FX Grid", false, "An effect for the sound of this track") then add_grid(EXAMPLES[1]) end gap(4) if chip("Empty synth", false, "Nothing in it at all: build a synth from the first module") then add_grid(BLANK.poly) end gap(4) if chip("Empty effect", false, "Nothing in it at all: build an effect from the first module") then add_grid(BLANK.fx) end gap(4) if chip("Paste code", SH.row ~= nil, "Loads a Grid from a code you copied. It starts with TKG1:") then paste() end end
  -- what you do with this one
  if S.p then line_between() if chip("Save", OWN.naming ~= nil, "Keeps this Grid, to use it in any project") then OWN.naming = not OWN.naming and (S.p.name or "") or nil OWN.focus = true end
    gap(4) if chip("Share", SH.row ~= nil and SH.row.code ~= nil, "Copies this whole Grid as one line of text, to give to somebody else") then if SH.row and SH.row.code then SH.row = nil else SH.out() end end end
  -- the right side: against the edge, or on a line of its own when there is no room
  gap(12) local free = ImGui.GetContentRegionAvail(ctx) - ROOM if free >= WIDE then ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + free - WIDE) ROOM = nil else ImGui.NewLine(ctx) ROOM = 0 end
  SUM = 0 right_side() WIDE, SUM = SUM, nil
  ROOM = nil
  if S.away then S.away = nil remove_grid() if not S.key then refresh() end end
  if not S.p then OWN.naming = nil if SH.row and SH.row.code then SH.row = nil end end
  if OWN.naming then SH.row = nil end SH.draw(key, gap) BX.bar()
  if OWN.naming then
    ImGui.AlignTextToFramePadding(ctx) ImGui.TextDisabled(ctx, "Save as") ImGui.SameLine(ctx, 0, 8) ImGui.SetNextItemWidth(ctx, 220)
    ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x1F1F1FFF) if OWN.focus then ImGui.SetKeyboardFocusHere(ctx) OWN.focus = nil end
    local _, s = ImGui.InputTextWithHint(ctx, "##gridname", "Name of this Grid", OWN.naming) ImGui.PopStyleColor(ctx) OWN.naming = s
    local enter = ImGui.IsItemDeactivated(ctx) and (ImGui.IsKeyDown(ctx, ImGui.Key_Enter) or ImGui.IsKeyDown(ctx, ImGui.Key_KeypadEnter))
    local old = OWN.find(OWN.clean(s)) gap(8)
    if key(old and "Replace" or "Save##now", true, old and "There is a Grid of yours with this name: this one takes its place" or nil) or enter then if OWN.save(s) then OWN.naming = nil end end
    gap() if key("Cancel") then OWN.naming = nil end
    if next(S.routes or {}) then gap(14) ImGui.TextDisabled(ctx, "What Modulator Out moves belongs to this track and is not saved.") end
  end
end
-- a new module in the middle of what is in view
local function put_new(t) local v = S.view or { w = 600, h = 400 } local n = #S.p.mods % 5 add_module(t, v.w / S.z / 2 - S.x - W / 2 + n * 24, v.h / S.z / 2 - S.y - 60 + n * 24) end
-- modules with this in their name; none: in what they say about themselves
local function look_up(find, kind)
  local hits = {} for _, help in ipairs { false, true } do for _, c in ipairs(K.CATS) do for _, t in ipairs(c[3]) do if not ONLY[t] or ONLY[t] == kind then
    if (help and (HELP[t] or "") or LIB[t][NEWEST[t]].name .. " " .. c[1]):lower():find(find, 1, true) then hits[t] = true hits.first = hits.first or t end end end end if hits.first then break end end
  return hits
end
-- the shelf with modules: categories on the left, their modules beside them
local function palette()
  local kind = S.p.fx and "fx" or "poly"
  local find, hits, enter = (S.find or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") find = find ~= "" and find or nil
  if ImGui.BeginChild(ctx, "cats", 316, 96) then
    local cur = find and "" or S.cat or "All"
    for i = 0, #K.CATS do local c = K.CATS[i] local n = c and c[1] or "All" if i % 5 > 0 then ImGui.SameLine(ctx, 0, 0) end
      ImGui.PushStyleColor(ctx, ImGui.Col_Text, cur == n and (c and c[2] or TXT) or 0xA8A8A8FF)
      if ImGui.Button(ctx, n .. "##cat", n == "My modules" and 90 or 63, 26) then S.cat = n S.find = nil end ImGui.PopStyleColor(ctx)
      if cur == n then local x0, _ = ImGui.GetItemRectMin(ctx) local x1, y1 = ImGui.GetItemRectMax(ctx) ImGui.DrawList_AddLine(ImGui.GetWindowDrawList(ctx), x0 + 8, y1 - 2, x1 - 8, y1 - 2, c and c[2] or TXT, 2) end end
    ImGui.SameLine(ctx, 0, 10) ImGui.SetCursorPosY(ctx, ImGui.GetCursorPosY(ctx) + 3) ImGui.SetNextItemWidth(ctx, find and 122 or 142) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x1F1F1FFF)
    local _, s = ImGui.InputTextWithHint(ctx, "##find", "Find a module", S.find or "") ImGui.PopStyleColor(ctx) S.find = s
    enter = ImGui.IsItemDeactivated(ctx) and (ImGui.IsKeyDown(ctx, ImGui.Key_Enter) or ImGui.IsKeyDown(ctx, ImGui.Key_KeypadEnter))
    if find then gap(0) if key("x##find", false, "Shows all modules again") then S.find = nil end end
    ImGui.EndChild(ctx)
  end
  ImGui.SameLine(ctx, 0, 8)
  if ImGui.BeginChild(ctx, "modules", 0, 96, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse | ImGui.WindowFlags_HorizontalScrollbar) then
    local dl, first = ImGui.GetWindowDrawList(ctx), true
    local wx, wy = ImGui.GetWindowPos(ctx) local ww = ImGui.GetWindowWidth(ctx) local x = 14
    if find then hits = look_up(find, kind) end
    if find and enter and hits.first and not S.drag then put_new(hits.first) S.find = nil end
    if find and not hits.first and not BX.finds(find) then ImGui.SetCursorPos(ctx, 14, 26) ImGui.TextDisabled(ctx, "No module with that name.") end
    for _, c in ipairs(K.CATS) do if find or (S.cat or "All") == "All" or S.cat == c[1] then local any
      for _, t in ipairs(c[3]) do if (not ONLY[t] or ONLY[t] == kind) and (not find or hits[t]) then local d = LIB[t][NEWEST[t]] local col = COL[t]
        if not any and not first then x = x + 12 end any, first = true, false
        local cw = math.max(58, K.width(ctx, d.name, 12) + 12)
        ImGui.SetCursorPos(ctx, x, 4) local hit = ImGui.InvisibleButton(ctx, "add" .. t, cw, 84) local over = ImGui.IsItemHovered(ctx)
        if hit and not S.drag then put_new(t) end
        if ImGui.IsItemActive(ctx) and ImGui.IsMouseDragging(ctx, 0, 6) and not S.drag then S.drag = { "new", t = t } end
        if over and not S.drag then ImGui.SetTooltip(ctx, (HELP[t] or "") .. "\n\nClick: add. Drag: put it down, into a cable, or on a module to replace that one.") end
        local x0, y0 = ImGui.GetItemRectMin(ctx) local mx = x0 + cw / 2
        ImGui.DrawList_AddRectFilled(dl, mx - 24, y0 + 6, mx + 24, y0 + 54, over and 0x303030FF or K.TILE, 7)
        K.icon(dl, t, mx, y0 + 30, 11, col, 1.7)
        if #d.ins > 0 then K.port(dl, mx - 19, y0 + 30, .55, 0x8A8A8AFF, false, false, K.TILE) end if #d.outs > 0 then K.port(dl, mx + 19, y0 + 30, .55, col, false, false, K.TILE) end
        K.mid(ctx, dl, mx, y0 + 62, over and TXT or 0xC4C4C4FF, d.name, 12) x = x + cw end end end end
    local cat = S.cat or "All" if find or cat == "All" or cat == "My modules" then local none if not find and cat == "All" and #BX.list > 0 then x = x + 12 end x, none = BX.shelf(dl, x, find, function(q) local v = S.view or { w = 600, h = 400 } local x, y = BX.free(math.floor(v.w / S.z / 2 - S.x - W / 2), math.floor(v.h / S.z / 2 - S.y - 60)) BX.add(q, x, y) end)
      if none and cat == "My modules" and not find then ImGui.SetCursorPos(ctx, 14, 26) ImGui.TextDisabled(ctx, "Nothing here yet. Choose some modules (the key with two blocks, top right), make them one, and keep it.") end
      if BX.gone and cat == "My modules" then ImGui.SetCursorPos(ctx, x + 14, 30) if key("Put " .. BX.gone.name .. " back", true) then BX.back() end end end
    -- more than fits: the wheel or the arrows
    local sx, most = ImGui.GetScrollX(ctx), ImGui.GetScrollMaxX(ctx)
    if ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_ChildWindows) then local a = ImGui.GetMouseWheel(ctx) if a ~= 0 then ImGui.SetScrollX(ctx, sx - a * 80) end end
    for _, q in ipairs { { sx > 1, 0, -1 }, { sx < most - 1, ww - 18, 1 } } do if q[1] then local ax, ay, e = wx + q[2], wy, q[3]
      ImGui.DrawList_AddRectFilled(dl, ax, ay, ax + 18, ay + 96, 0x0E0E0EFF) local lit = ImGui.IsMouseHoveringRect(ctx, ax, ay, ax + 18, ay + 96)
      K.line(dl, { { ax + 9 - 3 * e, ay + 26 }, { ax + 9 + 3 * e, ay + 34 }, { ax + 9 - 3 * e, ay + 42 } }, lit and TXT or DIM, 1.8)
      if lit and ImGui.IsMouseDown(ctx, 0) and not S.drag then ImGui.SetScrollX(ctx, sx + e * 12) end end end
    ImGui.EndChild(ctx)
  end
end
-- an effect that wants notes, behind a synth that keeps them: the number of that synth
local EARS = {}
function deaf_to()
  if not S.p.fx or not Gen.takes(S.p) then return end
  for i = S.nr - 1, 1, -1 do local fx = S.list[i] local h = Link.ident(S.tr, fx)
    if h then local k = r.TrackFX_GetFXGUID(S.tr, fx) .. h
      if EARS[k] == nil then local p = Link.patch(S.tr, fx) if not p then return end EARS[k] = not p.fx and not p.thru end
      if EARS[k] then return i end end end
end
function let_through(i)
  local tr, fx = S.tr, S.list[i] local p = Link.patch(tr, fx) if not p then return end
  p.thru = true Gen.slots(p) S.busy = true Link.undo = "Grid: pass notes"
  if not Link.swap(tr, fx, p, true, function() S.busy = false S.ours = select(6, lasttouch()) end) then S.busy = false end
end
-- the list of wavetables, beside the patch: a click puts one in at once, so you can listen while you look
function tables(m)
  if not TB.started then TB.started = true TB.start() end local ready = TB.scan()
  local now = Gen.setof(m).table local find = (S.tfind or ""):lower() local w = ImGui.GetContentRegionAvail(ctx)
  ImGui.TextColored(ctx, COL.wtable, "Wavetables") ImGui.SameLine(ctx, w - 100) if key("Add folder", false, "A folder with .wav, .wt or .vitaltable files") then S.tadd = true end gap(4) if key("x##tables", false, "Close this list") then S.tb = nil end
  ImGui.SetNextItemWidth(ctx, -1) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x1F1F1FFF) local _, s = ImGui.InputTextWithHint(ctx, "##tfind", "Find a table", S.tfind or "") ImGui.PopStyleColor(ctx) S.tfind = s
  if ImGui.BeginChild(ctx, "tlist", 0, 0) then
    ImGui.PushStyleColor(ctx, ImGui.Col_Header, 0x3A1A1EFF) ImGui.PushStyleColor(ctx, ImGui.Col_HeaderHovered, 0x2A2A2AFF) ImGui.PushStyleColor(ctx, ImGui.Col_HeaderActive, 0x4A2026FF)
    local function row(f, name, id) local lit = f == now or not Gen.TABLES[f] and f:lower():sub(-4) ~= ".wav" and now == TB.own .. TB.short(f) .. ".wav"
      if ImGui.Selectable(ctx, "    " .. name .. "##" .. id, lit) and not S.busy then set_table(m, f) end
      if ImGui.IsItemHovered(ctx) and ImGui.BeginTooltip(ctx) then local q = TB.get(f) if q.pics then ImGui.Text(ctx, name .. (q.of > 1 and ("  (%d waves)"):format(q.of) or "")) local x, y = ImGui.GetCursorScreenPos(ctx) ImGui.Dummy(ctx, 200, 76) K.table(ImGui.GetWindowDrawList(ctx), x, y, 200, 76, 1, COL.wtable, q.pics, 0) else ImGui.PushTextWrapPos(ctx, 260) ImGui.Text(ctx, q.err) ImGui.PopTextWrapPos(ctx) end ImGui.EndTooltip(ctx) end end
    local function head(name, id, open) if find ~= "" then ImGui.TextDisabled(ctx, name) return true end if S.topen[id] == nil then S.topen[id] = open end
      local x, y = ImGui.GetCursorScreenPos(ctx) if ImGui.Selectable(ctx, "    " .. name .. "##h" .. id, false) then S.topen[id] = not S.topen[id] end
      local dl, on = ImGui.GetWindowDrawList(ctx), S.topen[id] K.line(dl, on and { { x + 2, y + 5 }, { x + 6, y + 10 }, { x + 10, y + 5 } } or { { x + 4, y + 3 }, { x + 9, y + 7 }, { x + 4, y + 11 } }, DIM, 1.6) return on end
    S.topen = S.topen or {} local any
    local hits = {} for _, t in ipairs(Gen.TABLES) do if find == "" or t[1]:lower():find(find, 1, true) then hits[#hits + 1] = t[1] end end
    if #hits > 0 then any = true if head("Built in", "b", true) then for _, n in ipairs(hits) do row(n, n, n) end end end
    for i, d in ipairs(TB.folders) do local l = d.files if find ~= "" then l = {} for _, f in ipairs(d.files) do if f.low:find(find, 1, true) or d.name:lower():find(find, 1, true) then l[#l + 1] = f end end end
      if #l > 0 then any = true if head(d.name .. "  " .. #l, d.p, now:find(d.p .. "/", 1, true) == 1) then for _, f in ipairs(l) do row(f.p, f.name, f.p) end end end end
    if not ready then ImGui.TextDisabled(ctx, "Looking for more...") elseif not any then ImGui.TextDisabled(ctx, "No table with that name.") end
    ImGui.PopStyleColor(ctx, 3) ImGui.EndChild(ctx)
  end
end
-- the tracks for Sidechain In: a click on or off, it stays open
local SIDE = {}
local function sources()
  if S.pick then S.pick = nil ImGui.OpenPopup(ctx, "sources") SIDE.x, SIDE.y = ImGui.GetMousePos(ctx) end
  if SIDE.x and ImGui.IsPopupOpen(ctx, "sources") then MENU.place("sources", SIDE.x, math.min(SIDE.y, math.max(MENU.win[2], MENU.win[2] + MENU.win[4] - 270)), 200, 340, 420) else MENU.seen("sources") end
  ImGui.PushStyleColor(ctx, ImGui.Col_PopupBg, 0x1C1C1CFF) ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 10, 8) ImGui.PushStyleVar(ctx, ImGui.StyleVar_ItemSpacing, 8, 5)
  SIDE.open = ImGui.BeginPopup(ctx, "sources") SIDE.rows = {}
  if SIDE.open then MENU.seen("sources", true) ImGui.TextDisabled(ctx, "Listen to")
    if S.tr == r.GetMasterTrack(0) then ImGui.TextDisabled(ctx, "Tracks cannot send to the master.") else
      local on, no, any = {}, Link.after(S.tr), false for _, q in ipairs(Link.sources(S.tr)) do on[q.tr] = true end
      for i = 0, r.CountTracks(0) - 1 do local t = r.GetTrack(0, i) if on[t] or not no[t] then any = true
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, on[t] and K.ORANGE or 0xD0D0D0FF) local hit = ImGui.Selectable(ctx, i + 1 .. "  " .. Link.called(t) .. "##src" .. i, on[t] or false, ImGui.SelectableFlags_DontClosePopups) ImGui.PopStyleColor(ctx)
        local a, b = ImGui.GetItemRectMin(ctx) local c, d = ImGui.GetItemRectMax(ctx) SIDE.rows[i + 1] = { (a + c) / 2, (b + d) / 2 }
        if hit and not S.busy then SIDE.now = t end end end
      if not any then ImGui.TextDisabled(ctx, "No other track that can send to this one.") end end
    ImGui.EndPopup(ctx) end
  ImGui.PopStyleVar(ctx, 2) ImGui.PopStyleColor(ctx)
  if SIDE.now then local t = SIDE.now SIDE.now = nil if r.ValidatePtr2(0, t, "MediaTrack*") then Link.source(S.tr, t) end end
end
-- nothing to show yet: three modules on the lines of the canvas, and what you can do, in the middle of what is left of the window
function LOOK.empty(head, lines)
  if ImGui.BeginChild(ctx, "nogrid", 0, 0, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse) then
    local dl, ox, oy = ImGui.GetWindowDrawList(ctx), ImGui.GetWindowPos(ctx) local w, h = ImGui.GetWindowSize(ctx)
    local cx = ox + w / 2 // 1
    -- the lines as wide as they fit
    local rows = {} for i, l in ipairs(lines) do local row = "" for q in l:gmatch("%S+") do local n = row == "" and q or row .. " " .. q if row ~= "" and K.width(ctx, n, 14) > w - 40 then rows[#rows + 1] = { row, i } row = q else row = n end end rows[#rows + 1] = { row, i } end
    local words = 34 + #rows * 22 local art = h >= words + 130 and w > 260 local y = oy + math.max(6, (h - words - (art and 104 or 0)) * .46 // 1)
    ImGui.DrawList_AddRectFilled(dl, ox, oy, ox + w, oy + h, K.BG)
    for x = w / 2 % 20 // 1, w, 20 do ImGui.DrawList_AddRectFilled(dl, ox + x, oy, ox + x + 1, oy + h, K.LINE) end for q = 0, h, 20 do ImGui.DrawList_AddRectFilled(dl, ox, oy + q, ox + w, oy + q + 1, K.LINE) end
    if art then local m, now = y + 36, r.time_precise() * .35 % 1 local t = { "osc", "filter", "adsr" }
      for i = 1, 2 do local c, x = K.COL[t[i]], cx - 100 + (i - 1) * 100 local a, b = x + 28, x + 72
        ImGui.DrawList_AddLine(dl, a, m, b, m, c, 2) local p = now * 2 - i + 1 if p >= 0 and p <= 1 then ImGui.DrawList_AddCircleFilled(dl, a + (b - a) * p, m, 4, c) end end
      for i = 1, 3 do local c, x = K.COL[t[i]], cx - 100 + (i - 1) * 100
        ImGui.DrawList_AddRectFilled(dl, x - 28, m - 28, x + 28, m + 28, K.TILE, 9) ImGui.DrawList_AddRect(dl, x - 28, m - 28, x + 28, m + 28, K.EDGE, 9) K.icon(dl, t[i], x, m, 14, c, 2)
        if i > 1 then K.port(dl, x - 28, m, .7, K.COL[t[i - 1]], true, false, K.TILE) end if i < 3 then K.port(dl, x + 28, m, .7, c, true, false, K.TILE) end end
      y = y + 104 end
    K.mid(ctx, dl, cx, y, K.TXT, head, 24, true) y = y + 42
    for _, q in ipairs(rows) do K.mid(ctx, dl, cx, y, q[2] == 3 and 0x787878FF or K.DIM, q[1], 14) y = y + 22 end
    ImGui.EndChild(ctx) end
end
local function draw()
  BAY.up() local away = BAY.t and BAY.t.away() -- (before refresh: that takes the request to show a Grid)
  MENU.win = { ImGui.GetWindowPos(ctx) } MENU.win[3], MENU.win[4] = ImGui.GetWindowSize(ctx)
  Link.follow() LOOK.tone()
  refresh() MO.look()
  if S.p and S.p.mods and S.fx and not S.busy and not S.drag then touched() routes() end
  -- another tab is up: what was under way here goes on
  if away then S.drag = nil if S.tr then STEP.run() RO.step() WZ.run() end BAY.t.draw() return end
  if not S.tr then if BAY.t then BAY.t.bar() end ImGui.Dummy(ctx, 1, 24) if OV.on then gap(26) if key("Over arrange", true, "Back to a window of its own") then OV.want = false end gap() if key("X##close", false, "Close the Grid") then S.quit = true end end LOOK.empty("Select a track", { "Its Grids appear here, and you can start a new one." }) return end
  toolbar()
  if S.msg ~= "" then ImGui.TextColored(ctx, 0xFFB52EFF, S.msg) end
  if S.help then
    ImGui.Separator(ctx)
    if ImGui.BeginChild(ctx, "help", 0, 0) then
      ImGui.PushTextWrapPos(ctx, math.min(760, ImGui.GetWindowWidth(ctx) - 24))
      for _, h in ipairs(HELPTEXT) do ImGui.Dummy(ctx, 1, 6) ImGui.PushFont(ctx, bold) ImGui.TextColored(ctx, K.ORANGE, h[1]) ImGui.PopFont(ctx) for _, l in ipairs(h[2]) do ImGui.Text(ctx, l) ImGui.Dummy(ctx, 1, 1) end end
      ImGui.PopTextWrapPos(ctx) ImGui.EndChild(ctx) end
    return
  end
  if not S.p then if RO.on or WZ.on then ImGui.Separator(ctx) if WZ.on then WZ.tray() else RO.tray() end end if WZ.on then LOOK.empty("Choose a card above", { "Every choice adds something, and you hear it at once." }) elseif RO.on then LOOK.empty("Roll the dice", { "Choose a mood above, or let it surprise you." })
    else LOOK.empty("Start your Grid", { "The magic wand builds one with you, step by step. The dice throw you a surprise.", "+ Poly Grid gives you a small synth, + FX Grid an effect.", "For a synth: arm the track and choose your MIDI keyboard as its input." }) end return end
  local deaf = deaf_to() if deaf then
    ImGui.AlignTextToFramePadding(ctx) ImGui.TextColored(ctx, 0xFFB52EFF, "Grid " .. deaf .. " keeps the notes for itself, so this effect does not hear them.")
    gap(10) if key("Let them through", true, "Turns on Pass notes in Grid " .. deaf) and not S.busy then let_through(deaf) end end
  local dm = DR.module() ImGui.Separator(ctx) if dm then elseif WZ.on then WZ.tray() elseif RO.on then RO.tray() else palette() end -- (while you draw, that room is for the drawing)
  local tm = S.tb and mod(S.tb) if not tm or tm.type ~= "wtable" then S.tb = nil end
  if S.bx and (S.tb or not BX.find(S.bx)) then S.bx = nil end
  if ImGui.BeginChild(ctx, "patch", (S.tb or S.bx) and -316 or 0, dm and -DR.H or 0, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse) then canvas() ImGui.EndChild(ctx) end
  sources()
  if dm then if ImGui.BeginChild(ctx, "wdraw", 0, 0, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse) then DR.panel() ImGui.EndChild(ctx) end end
  if S.tb then ImGui.SameLine(ctx, 0, 8) if ImGui.BeginChild(ctx, "tables", 0, dm and -DR.H or 0) then tables(mod(S.tb) or tm) ImGui.EndChild(ctx) end
  elseif S.bx and BX.find(S.bx) then ImGui.SameLine(ctx, 0, 8) if ImGui.BeginChild(ctx, "boxpanel", 0, dm and -DR.H or 0) then BX.panel(BX.find(S.bx)) ImGui.EndChild(ctx) end end
end
local STYLE = { { "WindowBg", 0x0E0E0EFF }, { "TitleBg", 0x0A0A0AFF }, { "TitleBgActive", 0x141414FF }, { "TitleBgCollapsed", 0x0A0A0AFF }, { "Border", 0x2A2A2AFF }, { "Text", 0xE6E6E6FF }, { "TextDisabled", 0x7C7C7CFF }, { "Button", 0x00000000 }, { "ButtonHovered", 0x262626FF }, { "ButtonActive", 0x333333FF }, { "Separator", 0x222222FF }, { "PopupBg", 0x1A1A1AFF }, { "ChildBg", 0x00000000 }, { "ScrollbarBg", 0x0E0E0EFF }, { "ScrollbarGrab", 0x4F4F4FFF }, { "ScrollbarGrabHovered", 0x696969FF }, { "ScrollbarGrabActive", 0x828282FF } }

local function loop()
  ImGui.SetNextWindowSize(ctx, 1180, 680, ImGui.Cond_FirstUseEver)
  if S.front then S.front = nil ImGui.SetNextWindowFocus(ctx) end
  ImGui.PushFont(ctx, font)
  for _, q in ipairs(STYLE) do ImGui.PushStyleColor(ctx, ImGui["Col_" .. q[1]], q[2]) end ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, 4) ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 8, 6)
  local vis, open, x, y, w, h = false, true if OV.on then x, y, w, h = OV.place() end
  if x then
    ImGui.SetNextWindowPos(ctx, x, y) ImGui.SetNextWindowSize(ctx, w, h) ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowRounding, 0) ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowBorderSize, 0)
    vis = ImGui.Begin(ctx, "TK Grid###TKGridOver", nil, ImGui.WindowFlags_NoDecoration | ImGui.WindowFlags_NoMove | ImGui.WindowFlags_NoDocking | ImGui.WindowFlags_NoSavedSettings) ImGui.PopStyleVar(ctx, 2)
  elseif not OV.on then vis, open = ImGui.Begin(ctx, "TK Grid", true, ImGui.WindowFlags_NoCollapse) end
  if vis then keys() if x then OV.order() end S.docked = ImGui.IsWindowDocked(ctx) local t0 = S.probe and r.time_precise() draw() if t0 then S.cost = r.time_precise() - t0 end MT.typing(ctx) ImGui.End(ctx) end
  ImGui.PopStyleVar(ctx, 2) ImGui.PopStyleColor(ctx, #STYLE) ImGui.PopFont(ctx)
  if S.tadd then S.tadd = nil if r.JS_Dialog_BrowseForFolder then local ok, d = r.JS_Dialog_BrowseForFolder("Folder with wavetables", "") if ok == 1 and d ~= "" then TB.add_dir(d) end
    else local ok, d = r.GetUserInputs("Folder with wavetables", 1, "Folder:,extrawidth=300", "") if ok and d ~= "" then TB.add_dir(d) end end end
  if S.p and S.tr then if S.pins ~= S.p and not S.busy and not Link.busy then S.pins = S.p Link.pins(S.tr) end end
  if S.later then local m = S.p and mod(S.later) if not S.busy then S.later = nil if m and m.type == "wtable" then if DR.is(m) then DR.leave_or_save() else DR.open(m) S.fit = true end elseif m then SP.pick(m) end end end
  if DR.ask then DR.ask = nil local ok, f = r.GetUserFileNameForRead("", "A sound to take waves from", "") if ok then DR.take(DR.of_file(f)) end end -- (a dialog: not in the middle of drawing)
  if OV.want ~= nil then OV.set(OV.want) OV.want = nil S.fit = true end
  if open and not S.quit then r.defer(loop) end
end
E.commit, E.key, E.gap, E.mod, E.load, E.now = commit, key, gap, mod, load_example, OWN.now
E.def, E.thru, E.clean, E.amount, E.carry, E.ONLY = def, thru, OWN.clean, amount, carry, ONLY
function E.reset() DEF = {} end
function E.keep() keep_places(S.tr, Link.ident(S.tr, S.fx), S.p) end
function E.heard(id, k) local m = mod(id) local n = m and m.s and m.s[k[1]] return n and kval(k, n - 1, (kget(n - 1))) end
-- Position of a Wavetable: where the knob is, and where a cable has it now; with v: put it there
function E.pos(m, v) if not m.s or not m.s.pos or S.busy then return end local n = m.s.pos - 1 if v then kset(n, v) r.TrackFX_EndParamEdit(S.tr, S.fx, n) return end
  return (kget(n)), S.livepos end
Link.repair(0)
-- one action opens and closes this window; its toggle state, and the icon in Bit's transport (theme parameter bitGridOn, when
-- the theme has it), say whether it is open
local _, _, SEC, CMD = r.get_action_context()
if r.set_action_options and not GRID_TEST then r.set_action_options(1 | 4) end
local function says_open(v)
  if GRID_TEST then return end
  if not r.set_action_options and CMD and CMD > 0 then r.SetToggleCommandState(SEC, CMD, v) r.RefreshToolbar2(SEC, CMD) end
  for i = 0, 999 do local name, _, x = r.ThemeLayout_GetParameter(i) if not name then return end
    if name == "bitGridOn" then if x ~= v then r.ThemeLayout_SetParameter(i, v, false) r.ThemeLayout_RefreshAll() end return end end
end
says_open(1)
r.atexit(function() DR.quit() says_open(0) if r.set_action_options and not GRID_TEST then r.set_action_options(8) end r.gmem_write(42, 0) r.gmem_write(44, 0) r.DeleteExtState("TK_KNOB_DRAG", "src", false) end)
if GRID_TEST then GRID_TEST.MT = MT GRID_TEST.BLANK, GRID_TEST.add_grid = BLANK, add_grid GRID_TEST.LOOK, GRID_TEST.BX = LOOK, BX GRID_TEST.RO = RO GRID_TEST.WZ, GRID_TEST.DICE = WZ, DICE GRID_TEST.STEP = STEP GRID_TEST.SH = SH GRID_TEST.DR = DR GRID_TEST.MO = MO GRID_TEST.TB = TB GRID_TEST.SIDE = SIDE GRID_TEST.set_table = set_table GRID_TEST.SP = SP GRID_TEST.kplace = kplace GRID_TEST.remove = remove_grid GRID_TEST.OV = OV GRID_TEST.OWN = OWN GRID_TEST.MENU = MENU GRID_TEST.tab_name = tab_name GRID_TEST.deaf = function() return deaf_to() end GRID_TEST.let = let_through GRID_TEST.ONLY = ONLY GRID_TEST.load_example = load_example GRID_TEST.look_up = look_up GRID_TEST.S, GRID_TEST.EX, GRID_TEST.POLY, GRID_TEST.drop, GRID_TEST.mod, GRID_TEST.insert, GRID_TEST.kget, GRID_TEST.kset, GRID_TEST.height, GRID_TEST.def, GRID_TEST.commit, GRID_TEST.load, GRID_TEST.add, GRID_TEST.del, GRID_TEST.Link, GRID_TEST.Gen = S, EXAMPLES, POLY, drop_new, mod, insert, kget, kset, height, def, commit, load_example, add_module, del_module, Link, Gen end
r.defer(loop)
