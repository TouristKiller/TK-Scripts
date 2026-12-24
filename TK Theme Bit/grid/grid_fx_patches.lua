-- FX Grid: example effects. x, y = the place of a module in the window.
local function M(id, type, v, x, y, k, set) return { id = id, type = type, v = v, x = x, y = y, k = k, set = set } end
local function P(name, mods, cables) return { fmt = 1, engine = 1, fx = 1, name = name, mods = mods, cables = cables } end
return {
  P("Empty", { M("inp", "audioin", 2, 40, 120), M("outp", "out", 2, 460, 120) }, { "inp.out>outp.in" }),
  P("Tape echo", { M("inp", "audioin", 2, 30, 60), M("lfo", "lfo", 2, 30, 230, { rate = .6, stereo = .25 }), M("dly", "delay", 2, 230, 170, { ms = 375, mod = 1.2, fb = .55 }), M("flt", "filter", 1, 430, 230, { cut = 2600, res = .12 }),
      M("sat", "drive", 1, 640, 230, { db = 5 }), M("bld", "blend", 1, 640, 50, { mix = .35 }), M("outp", "out", 2, 850, 50) },
    { "inp.out>dly.in", "lfo.out>dly.mod", "dly.out>flt.in", "flt.out>sat.in", "sat.out>dly.fb", "inp.out>bld.dry", "sat.out>bld.wet", "bld.out>outp.in" }),
  P("Ping-pong", { M("inp", "audioin", 2, 30, 60), M("dly", "delay", 2, 230, 180, { ms = 300, mod = 0, fb = .6 }), M("crs", "cross", 1, 430, 230), M("bld", "blend", 1, 640, 50, { mix = .4 }), M("outp", "out", 2, 850, 50) },
    { "inp.out>dly.in", "dly.out>crs.in", "crs.out>dly.fb", "inp.out>bld.dry", "dly.out>bld.wet", "bld.out>outp.in" }),
  P("Auto-wah", { M("inp", "audioin", 2, 30, 60), M("fol", "follow", 1, 230, 200, { gain = 12, a = 8, r = 160 }), M("flt", "filter", 1, 430, 60, { cut = 300, res = .75, mod = 3.5 }, { mode = "bp" }), M("bld", "blend", 1, 640, 50, { mix = .8 }), M("outp", "out", 2, 850, 50) },
    { "inp.out>fol.in", "fol.out>flt.mod", "inp.out>flt.in", "inp.out>bld.dry", "flt.out>bld.wet", "bld.out>outp.in" }),
  P("Chorus", { M("inp", "audioin", 2, 30, 60), M("lfa", "lfo", 2, 30, 230, { rate = .35, stereo = .25 }), M("lfb", "lfo", 2, 230, 330, { rate = .52, stereo = .5 }), M("da", "delay", 2, 230, 130, { ms = 12, mod = 2.5, fb = 0 }), M("db", "delay", 2, 430, 230, { ms = 19, mod = 3, fb = 0 }),
      M("mix", "mix", 1, 640, 170, { a = .7, b = .7 }), M("bld", "blend", 1, 640, 30, { mix = .5 }), M("outp", "out", 2, 850, 50) },
    { "inp.out>da.in", "inp.out>db.in", "lfa.out>da.mod", "lfb.out>db.mod", "da.out>mix.a", "db.out>mix.b", "inp.out>bld.dry", "mix.out>bld.wet", "bld.out>outp.in" }),
  P("Broken radio", { M("inp", "audioin", 2, 30, 60), M("rnd", "random", 1, 30, 200, { rate = 7, glide = .1 }), M("ton", "tone", 1, 30, 330, { hz = 90 }), M("cru", "crush", 1, 230, 100, { rate = 5000, bits = 7, mod = 1.2 }), M("rng", "vca", 1, 430, 160),
      M("flt", "filter", 1, 430, 300, { cut = 1400, res = .5 }, { mode = "bp" }), M("bld", "blend", 1, 640, 50, { mix = .7 }), M("outp", "out", 2, 850, 50) },
    { "inp.out>cru.in", "rnd.out>cru.mod", "cru.out>rng.in", "ton.out>rng.gain", "rng.out>flt.in", "cru.out>flt.in", "inp.out>bld.dry", "flt.out>bld.wet", "bld.out>outp.in" }),
  P("Hall", { M("inp", "audioin", 2, 40, 60), M("rv", "reverb", 1, 260, 60, { mix = .3, decay = 3.2, size = .75, pre = 20 }), M("outp", "out", 3, 480, 60) }, { "inp.out>rv.in", "rv.out>outp.in" }),
  P("Shimmer", { M("inp", "audioin", 2, 40, 60), M("rv", "reverb", 1, 260, 60, { mix = .45, decay = 8, size = .9, shim = .6, damp = .3 }), M("outp", "out", 3, 480, 60) }, { "inp.out>rv.in", "rv.out>outp.in" }),
  P("Flanger", { M("inp", "audioin", 2, 40, 60), M("ch", "chorus", 1, 260, 60, { mix = .5, rate = .18, depth = 3, ms = .6, fb = .7 }, { n = "1" }), M("outp", "out", 3, 480, 60) }, { "inp.out>ch.in", "ch.out>outp.in" }),
  P("Ringing strings", { M("inp", "audioin", 2, 40, 60), M("pa", "pluck", 1, 250, 190, { tune = -12, decay = 4, damp = .3 }, { key = "off" }), M("pb", "pluck", 1, 250, 520, { tune = -5, decay = 4, damp = .3 }, { key = "off" }), M("mix", "mix", 1, 470, 190, { a = 1, b = 1 }),
      M("bld", "blend", 1, 690, 60, { mix = .5 }), M("outp", "out", 3, 910, 60) }, { "inp.out>pa.in", "inp.out>pb.in", "pa.out>mix.a", "pb.out>mix.b", "inp.out>bld.dry", "mix.out>bld.wet", "bld.out>outp.in" }),
  -- the sound stays as it is; its loudness goes to a knob of another plug-in
  P("Loudness to a knob", { M("inp", "audioin", 2, 40, 60), M("fol", "follow", 1, 250, 180, { gain = 12 }), M("mout", "modout", 1, 460, 180), M("outp", "out", 2, 670, 60) }, { "inp.out>outp.in", "inp.out>fol.in", "fol.out>mout.in" }),
  P("Rhythm filter", { M("inp", "audioin", 2, 40, 60), M("lfo", "lfo", 4, 40, 260, { curve = .3, tilt = -.4 }, { wave = "rsaw", clock = "1/8", bi = "off" }), M("flt", "filter", 2, 300, 60, { cut = 220, res = .45, drive = 6, mod = 4.5 }, { model = "ladder" }), M("outp", "out", 3, 540, 60) },
    { "inp.out>flt.in", "lfo.out>flt.mod", "flt.out>outp.in" }),
  P("Step gate", { M("inp", "audioin", 2, 40, 60), M("st", "steps", 1, 40, 200, { s1 = 1, s2 = 0, s3 = .7, s4 = 1, s5 = 0, s6 = .6, s7 = 1, s8 = 0, s9 = 1, s10 = .5, s11 = 0, s12 = 1, s13 = .7, s14 = 0, s15 = 1, s16 = .4, glide = .06 }), M("vca", "vca", 1, 390, 60), M("outp", "out", 3, 600, 60) }, { "inp.out>vca.in", "st.out>vca.gain", "vca.out>outp.in" }),
  P("Step filter", { M("inp", "audioin", 2, 40, 60), M("st", "steps", 1, 40, 200, { glide = .15 }), M("flt", "filter", 2, 390, 60, { cut = 220, res = .5, drive = 4, mod = 4.5 }), M("outp", "out", 3, 620, 60) }, { "inp.out>flt.in", "st.out>flt.mod", "flt.out>outp.in" }),
  -- these hear the notes on the track, the last one played
  P("Note filter", { M("inp", "audioin", 2, 40, 60), M("env", "adsr", 2, 40, 260, { a = 3, d = 420, s = .15, r = 260 }), M("flt", "filter", 2, 300, 60, { cut = 180, res = .5, drive = 4, mod = 4.5, key = .5 }, { model = "ladder", slope = "on", fxn = "on" }), M("outp", "out", 3, 560, 60) },
    { "inp.out>flt.in", "env.env>flt.mod", "flt.out>outp.in" }),
  P("Note gate", { M("inp", "audioin", 2, 40, 60), M("env", "adsr", 2, 240, 60, { a = 4, d = 300, s = 1, r = 90, vel = .3 }), M("outp", "out", 3, 500, 60) }, { "inp.out>env.in", "env.out>outp.in" }),
  P("Key resonator", { M("inp", "audioin", 2, 40, 60), M("fa", "filter", 2, 260, 40, { cut = 261.6, res = .985, key = 1 }, { mode = "bp", fxn = "on" }), M("fb", "filter", 2, 260, 330, { cut = 523.3, res = .98, key = 1 }, { mode = "bp", fxn = "on" }), M("mix", "mix", 1, 500, 120, { a = .9, b = .6 }), M("bld", "blend", 1, 720, 60, { mix = .7 }), M("outp", "out", 3, 940, 60) },
    { "inp.out>fa.in", "inp.out>fb.in", "fa.out>mix.a", "fb.out>mix.b", "inp.out>bld.dry", "mix.out>bld.wet", "bld.out>outp.in" }),
  P("Key ring mod", { M("inp", "audioin", 2, 40, 60), M("osc", "osc", 2, 40, 250, { ratio = 1 }, { wave = "sine" }), M("rng", "vca", 1, 300, 170), M("bld", "blend", 1, 520, 60, { mix = .6 }), M("outp", "out", 3, 740, 60) },
    { "inp.out>rng.in", "osc.out>rng.gain", "inp.out>bld.dry", "rng.out>bld.wet", "bld.out>outp.in" }),
}
