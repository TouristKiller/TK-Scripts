-- Poly Grid: example synths. x, y = the place of a module in the window. Notes reach most modules without a cable.
local function M(id, type, v, x, y, k, set) return { id = id, type = type, v = v, x = x, y = y, k = k, set = set } end
local function P(name, poly, mods, cables) return { fmt = 1, engine = 1, name = name, poly = poly, mods = mods, cables = cables } end
return {
  P("First synth", 8, { M("osc", "osc", 2, 30, 60), M("env", "adsr", 2, 250, 60), M("outp", "out", 3, 470, 60, { vol = -9 }) },
    { "osc.out>env.in", "env.out>outp.in" }),
  P("Ladder bass", 4, { M("oa", "osc", 2, 30, 30, { tune = -12 }), M("ob", "osc", 2, 30, 320, { tune = -12.08, pw = .4 }, { wave = "pulse" }), M("mix", "mix", 1, 240, 60, { a = .5, b = .4 }), M("fenv", "adsr", 2, 240, 320, { a = 1, d = 260, s = .1, r = 200 }),
      M("flt", "filter", 2, 450, 60, { cut = 160, res = .55, drive = 9, mod = 3.6, key = .5 }, { model = "ladder", slope = "on" }), M("env", "adsr", 2, 660, 60, { a = 2, d = 700, s = .7, r = 120 }), M("outp", "out", 3, 870, 60, { vol = -4 }) },
    { "oa.out>mix.a", "ob.out>mix.b", "mix.out>flt.in", "fenv.env>flt.mod", "flt.out>env.in", "env.out>outp.in" }),
  P("Wide pad", 8, { M("oa", "osc", 2, 30, 30, { det = .7 }, { stereo = "on" }), M("ob", "osc", 2, 30, 320, { tune = 12.06, det = 1.1 }, { wave = "tri", stereo = "on" }), M("mix", "mix", 1, 240, 60, { a = .4, b = .35 }), M("lfo", "lfo", 3, 240, 320, { rate = .3, stereo = .25 }, { stereo = "on" }),
      M("flt", "filter", 2, 450, 60, { cut = 900, res = .2, mod = 1.2, key = .3 }), M("env", "adsr", 2, 660, 60, { a = 700, d = 2000, s = .8, r = 1800 }), M("outp", "out", 3, 870, 60, { vol = -10 }) },
    { "oa.out>mix.a", "ob.out>mix.b", "mix.out>flt.in", "lfo.out>flt.mod", "flt.out>env.in", "env.out>outp.in" }),
  P("MS-20 squelch", 1, { M("osc", "osc", 2, 30, 30, { tune = -12 }), M("fenv", "adsr", 2, 30, 320, { a = 1, d = 220, s = 0, r = 150, vel = .9 }), M("flt", "filter", 2, 240, 60, { cut = 220, res = .85, drive = 6, mod = 4, key = .5 }, { model = "ms20" }),
      M("env", "adsr", 2, 450, 60, { a = 1, d = 500, s = .6, r = 80, vel = .3 }), M("dly", "delay", 3, 660, 200, { ms = 280, mod = 0, fb = .4, spread = 75 }), M("bld", "blend", 1, 870, 60, { mix = .22 }), M("outp", "out", 3, 1080, 60, { vol = -6 }) },
    { "osc.out>flt.in", "fenv.env>flt.mod", "flt.out>env.in", "env.out>dly.in", "env.out>bld.dry", "dly.out>bld.wet", "bld.out>outp.in" }),
  P("FM bell", 8, { M("menv", "adsr", 2, 240, 30, { a = 1, d = 1400, s = .1, r = 900 }), M("mo", "osc", 2, 30, 30, { ratio = 3.5 }, { wave = "sine", free = "off" }), M("car", "osc", 2, 450, 30, { pm = .5, det = .4 }, { wave = "sine", free = "off", stereo = "on" }),
      M("env", "adsr", 2, 660, 30, { a = 1, d = 2600, s = 0, r = 1500 }), M("rnd", "random", 2, 660, 270, { rate = .05 }), M("pan", "pan", 1, 870, 60, { mod = .6 }), M("outp", "out", 3, 1080, 60, { vol = -9 }) },
    { "mo.out>menv.in", "menv.out>car.pm", "car.out>env.in", "env.out>pan.in", "rnd.out>pan.mod", "pan.out>outp.in" }),
  P("Sampler", 8, { M("smp", "sampler", 1, 30, 40), M("flt", "filter", 2, 250, 60, { cut = 8000, res = .1 }), M("env", "adsr", 2, 470, 60, { a = 1, s = 1, r = 200 }), M("outp", "out", 3, 690, 60, { vol = -3 }) },
    { "smp.out>flt.in", "flt.out>env.in", "env.out>outp.in" }),
}
