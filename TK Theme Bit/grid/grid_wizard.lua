-- TK Grid: Build, a Grid step by step. Every choice is a card; the answers make a sentence. Behind it are the rules of Dice
-- (grid_dice.lua): a card looks for a throw that is what it says. So what comes out is an ordinary Grid, and Dice can go on with it.
-- rules(D): the cards, no REAPER in it. view(...): what you see.
local WZ = {}
local max, min, floor, abs = math.max, math.min, math.floor, math.abs
function WZ.rules(D, LIB)
local Q = {}
Q.STEPS = { synth = { "type", "kind", "sound", "colour", "move", "space", "evolve" }, fx = { "type", "kind", "colour", "shape", "move", "space", "evolve" } }
Q.TYPE = { { id = "synth", word = "Synth", say = "synth", tip = "A sound you play with MIDI" }, { id = "fx", word = "Effect", say = "effect", tip = "Works on the sound of this track" } }
local NOUN = { Bass = "bass", Lead = "lead", Keys = "keyboard sound", Pluck = "pluck", Pad = "pad", Rhythm = "rhythm", Strange = "strange sound", Gentle = "gentle effect", Moving = "moving effect", Rhythmic = "rhythmic effect" }
local KTIP = { Bass = "Low and firm", Lead = "For the melody", Keys = "For chords and tunes, as on a piano", Pluck = "Short, struck or plucked", Pad = "Long and wide, comes up slowly", Rhythm = "Hold a chord: it plays a beat of its own", Strange = "Everything that has no name", Gentle = "Does not get in the way", Moving = "Always on its way somewhere", Rhythmic = "Goes along with the beat" }
-- how open the filter is, 0..1 in the range that suits the mood
local RANGE = { Bass = { 450, 1800 }, Pad = { 900, 3500 }, fx = { 500, 3500 } }
local function open(q) local f = q.one("filter") if not f then return end local a = RANGE[q.t.kind == "fx" and "fx" or q.mood] or { 1300, 6000 } return math.log(f.k.cut / a[1]) / math.log(a[2] / a[1]) end
local function acid(q) local f = q.one("filter") return f and f.set and f.set.mode == "lp" and (f.set.model == "ladder" or f.set.model == "ms20") and f.k.res > .36 end
local function thin(q) local f = q.one("filter") return f and f.set and f.set.mode == "bp" end
local function rate(q, n) local m = q.one("lfo") return m and m.set.clock == "hz" and (n and m.k.rate < n or not n) end
-- the cards of every part: which module, and what has to be true of it. The first one that fits is what a throw is called
Q.CARDS = {
  sound = { { "waves", "Classic", "classic waves", "osc", nil, "Saw, pulse and triangle, as in the synths of old" }, { "table", "Wavetable", "a wavetable", "wtable", nil, "A row of waves to walk through" }, { "fm", "FM", "two tones in each other", "fm", nil, "One tone shakes the other: bells, glass, electric piano" },
    { "string", "String", "a plucked string", "pluck", nil, "A string that you pluck or strike" }, { "body", "Body", "a ringing body", "reson", nil, "Tubes, glass, wood and bells that ring" }, { "cloud", "Cloud", "a cloud of grains", "grain", nil, "A recorded sound in a hundred small pieces" } },
  colour = { { "thin", "Narrow", "narrow", "filter", thin, "Only the middle is left, as from a small radio" }, { "acid", "Squelchy", "squelchy", "filter", acid, "The filter sings along" },
    { "dark", "Dark", "dark", "filter", function(q) return open(q) < .3 end, "The highs are gone" }, { "bright", "Bright", "bright", "filter", function(q) return open(q) > .7 end, "The filter is wide open" }, { "warm", "Warm", "warm", "filter", nil, "Soft highs" },
    { "vocal", "Vocal", "talking", "formant", nil, "Vowels, as if it has a mouth" }, { "hollow", "Hollow", "hollow", "comb", nil, "As through a tube" }, { "buzz", "Buzzing", "buzzing", "fold", nil, "Folded over itself: more and more highs" }, { "rough", "Rough", "rough", "drive", nil, "Overdriven" },
    { "metal", "Metallic", "metallic", "ring", nil, "Tones that do not belong to the note" }, { "crushed", "Crushed", "crushed", "crush", nil, "Few bits, as an old computer" }, { "ring", "Ringing", "ringing", "reson", nil, "Strings and glass that ring along" } },
  shape = { { "sway", "Swaying", "swaying from side to side", "pan", nil, "Left and right in turn" }, { "pulse", "Pulsing", "pulsing with the beat", "lfo", nil, "Louder and softer, in time" }, { "chop", "Chopped", "chopped into a beat", "euclid", nil, "Cut up in an even spread of beats" }, { "stairs", "In steps", "going up and down in steps", "steps", nil, "Every step its own loudness" } },
  move = { { "note", "Every note", "opening with every note", "adsr", nil, "An envelope: it starts again at every note" }, { "wobble", "Wobble", "wobbling in time", "lfo", function(q) return not rate(q) end, "Up and down with the beat" }, { "tide", "Slow tide", "with a slow tide in it", "lfo", function(q) return rate(q, .9) end, "Up and down over many seconds" }, { "shiver", "Shiver", "with a shiver in it", "lfo", nil, "Quickly up and down" },
    { "restless", "Restless", "never sitting still", "random", function(q) return q.one("random").k.rate > 1.5 end, "Jumps around by chance" }, { "wander", "Wandering", "wandering about", "random", nil, "Goes its way slowly, by chance" }, { "pattern", "Pattern", "moving in a pattern", "steps", nil, "A row of steps, in time" }, { "path", "Own path", "on a path of its own", "points", nil, "An envelope with many points, round and round" }, { "follow", "Follows", "following how loud you are", "follow", nil, "Loud opens it, soft closes it" } },
  space = { { "shimmer", "Shimmer", "under a shimmering sky", "reverb", function(q) return (q.one("reverb").k.shim or 0) > 0 end, "A reverb that sings an octave higher" }, { "hall", "Hall", "in a big hall", "reverb", function(q) return q.one("reverb").k.decay > 2.6 end, "It takes long to die away" }, { "room", "Room", "in a small room", "reverb", nil, "Walls around it, close by" },
    { "silk", "Silk", "wide as silk", "chorus", nil, "A chorus: many of the same, spread out" }, { "swirl", "Swirl", "in a slow swirl", "phaser", nil, "A phaser that turns" }, { "echo", "Echoes", "with echoes behind it", "delay", nil, "It comes back, in time" }, { "dust", "Dust", "falling apart into dust", "lgrain", nil, "Live grains: bits of what just sounded" } } }
for _, l in pairs(Q.CARDS) do for i, c in ipairs(l) do l[i] = { id = c[1], word = c[2], say = c[3], type = c[4], test = c[5], tip = c[6] } end end
function Q.kinds(kind) local l = {} for i, m in ipairs(D.MOODS[kind]) do l[i] = { id = m, word = m, say = NOUN[m], tip = KTIP[m] } end return l end
local function copy(t) local n = { kind = t.kind, mood = t.mood, v = t.v, seeds = {}, moods = {} } for _, p in ipairs(D.PARTS[t.kind]) do n.seeds[p], n.moods[p] = t.seeds[p], D.mood(t, p) end
  for _, w in ipairs { "bare", "say" } do if t[w] then n[w] = {} for k, v in pairs(t[w]) do n[w][k] = v end end end return n end
-- (the colour is judged by itself: not by what moves it)
local NOMOVE = { move = 1, space = 1 } local function plain(t, part) local n = copy(t) n.say = nil n.bare = part == "colour" and NOMOVE or nil return n end
-- the card of a part in a throw
function Q.card(t, part) local type = D.pick(t, part) local q
  for _, c in ipairs(Q.CARDS[part] or {}) do if c.type == type then if not c.test then return c end
    if not q then local p, of = D.build(plain(t, part)) q = { t = t, mood = D.mood(t, part), one = function(ty) for _, m in ipairs(p.mods) do if m.type == ty and of[m.id] == part then return m end end end } end if c.test(q) then return c end end end end
Q.copy = copy
-- t with another die for this part, one that is what the card says (no card: any). nil when it is not to be found
function Q.with(t, part, card, rnd, strong) local n = copy(t) if part == "colour" then n.v = D.V end if n.bare then n.bare[part] = nil end if n.say then n.say[part] = nil end if strong and card then n.say = n.say or {} n.say[part] = card.id end
  for i = 1, 1200 do n.seeds[part] = rnd(2 ^ 31 - 3) if not card or D.pick(n, part) == card.type and Q.card(n, part) == card then return n end end end
-- the cards that go with t: those that come up now and then in its mood. What the filter can do depends on the sound too
local suits = {}
function Q.offer(t, part) local mood = D.mood(t, part) local key = t.kind .. mood .. part if part == "colour" then key = key .. (t.seeds.sound or "") end if suits.key == key or suits[key] then return suits[key] end
  local n, l, R, x = {}, {}, D.chance(4711), copy(t) x.v = D.V for i = 1, 160 do x.seeds[part] = math.floor(R.x() * 2147483000) local c = Q.card(x, part) if c then n[c] = (n[c] or 0) + 1 end end
  for _, c in ipairs(Q.CARDS[part]) do if (n[c] or 0) >= 2 then l[#l + 1] = c end end suits[key] = l return l end
-- a choice: t with this card for that part. strong: the card is made to be heard. The colour is looked up again when a new sound can not have it like that; gives
-- the throw and the cards
function Q.choose(t, got, part, card, rnd, strong) local n = Q.with(t, part, card, rnd, strong) if not n then return end local g = {} for k, v in pairs(got) do g[k] = v end
  if Q.CARDS[part] and not (t.kind == "synth" and part == "shape") then g[part] = card or Q.card(n, part) end
  if part == "sound" and g.colour and Q.card(n, "colour") ~= g.colour then local was = n.say and n.say.colour n = Q.with(n, "colour", g.colour, rnd, was) or n g.colour = Q.card(n, "colour") if was and n.say then n.say.colour = g.colour.id end end return n, g end
-- a new one of this mood, bare: only the sound itself, and what was chosen before (got, as far as it suits the new mood). Gives the throw and what is left of got
function Q.start(kind, mood, got, rnd) local t, left = D.again(nil, kind, mood, rnd(2 ^ 31 - 2)), {} t.bare = { colour = 1, move = 1, space = 1, shape = kind == "fx" and 1 or nil } t.say = {}
  for _, part in ipairs { "sound", "shape", "colour", "move", "space" } do local c = got and got[part] if c and t.seeds[part] then for _, o in ipairs(Q.offer(t, part)) do if o == c then local n, g = Q.choose(t, left, part, c, rnd, true) if n then t, left = n, g end end end end end return t, left end

-- the cards made stronger: Dice keeps everything careful, so that any five go together. Here a word has to be heard. m(type): that module of the part; w: how far
local PUSH = {
  thin = function(m) m("filter", "res", .4) end, acid = function(m) m("filter", "res", .62) end, dark = function(m) m("filter", "cut", nil, .4) end, bright = function(m) m("filter", "cut", nil, 2.6) end,
  vocal = function(m) m("formant", "mix", .85) m("formant", "sharp", .65) end, hollow = function(m) m("comb", "mix", .62) m("comb", "fb", .82) end, buzz = function(m) m("fold", "fold", 3) m("fold", "mix", 1) end, rough = function(m) m("drive", "db", 17) end,
  metal = function(m) m("ring", "mix", .8) end, crushed = function(m) m("crush", "bits", nil, .75) m("crush", "rate", nil, .55) end, ring = function(m) m("reson", "mix", .55) end,
  sway = function(m) m("blend", "mix", 1) end, pulse = function(m) m("blend", "mix", 1) end, chop = function(m) m("blend", "mix", 1) end, stairs = function(m) m("blend", "mix", 1) end,
  shimmer = function(m) m("reverb", "mix", .55) m("reverb", "shim", .6) m("reverb", "decay", 7) end, hall = function(m) m("reverb", "mix", .5) m("reverb", "decay", 7.5) m("reverb", "size", .95) end, room = function(m) m("reverb", "mix", .42) m("reverb", "decay", nil, .6) m("reverb", "size", nil, .6) end,
  silk = function(m) m("chorus", "mix", .65) m("chorus", "depth", nil, 1.5) end, swirl = function(m) m("phaser", "mix", .5) m("phaser", "depth", nil, 1.4) m("phaser", "fb", .62) end, echo = function(m) m("blend", "mix", .42) m("delay", "fb", .6) end, dust = function(m) m("lgrain", "mix", .7) end }
local MORE = { note = 1.25, wobble = 1.9, tide = 1.8, shiver = 1.6, restless = 1.7, wander = 1.8, pattern = 1.3, path = 1.4, follow = 1.4 }
-- what they cost, in dB: measured (tests/wizard_fit.py)
local LOUD = { synth = { ["bare.colour"] = -1.8, ["bare.space"] = -1.1, ["colour.bright"] = -1.3, ["colour.dark"] = 2.3, ["colour.hollow"] = -0.9, ["colour.thin"] = 3.0, ["colour.vocal"] = 1.8, ["move.pattern"] = 2.2, ["move.wobble"] = 1.0, ["space.dust"] = 2.2, ["space.echo"] = -2.6, ["space.hall"] = 1.4, ["space.swirl"] = 2.2 },
  fx = { ["bare.colour"] = -1.5, ["bare.space"] = -2.6, ["colour.acid"] = 2.6, ["colour.bright"] = 1.3, ["colour.buzz"] = -4.0, ["colour.hollow"] = 1.8, ["colour.ring"] = -4.5, ["colour.rough"] = 2.4, ["colour.vocal"] = 3.1, ["colour.warm"] = 1.4, ["move.pattern"] = 1.0, ["move.wander"] = 0.9, ["shape.pulse"] = 0.9, ["shape.sway"] = 1.2, ["space.dust"] = 2.4, ["space.echo"] = 1.3, ["space.hall"] = 2.0, ["space.shimmer"] = 1.6, ["space.silk"] = -1.8, ["space.swirl"] = -1.5 } } Q.LOUD = LOUD
function D.push(t, p, of) local add, list = 0, LOUD[t.kind] for part, id in pairs(t.say) do if not (t.bare and t.bare[part]) then add = add + (list[part .. "." .. id] or 0) end end for part in pairs(t.bare or {}) do add = add + (list["bare." .. part] or 0) end
  -- a narrow filter that moves lets through far more than one that stands still
  if t.kind == "fx" and t.say.move and not (t.bare and t.bare.move) then for _, m in ipairs(p.mods) do if m.type == "filter" and m.set and m.set.mode == "bp" and of[m.id] == "colour" then add = add - 4 break end end end
  local function keep(m, key, v) for _, k in ipairs(LIB[m.type][m.v].knobs) do if k[1] == key then return tonumber(("%.4g"):format(max(k[4], min(k[5], v)))) end end return v end
  for part, id in pairs(t.say) do if not (t.bare and t.bare[part]) then
    if part == "move" and MORE[id] then local x = MORE[id] for _, m in ipairs(p.mods) do for k, v in pairs(m.k) do if k:find("^dmo.*>") then m.k[k] = tonumber(("%.3g"):format(max(-.9, min(.9, v * x)))) end end
      if m.k.mod and m.k.mod ~= 0 then for _, c in ipairs(p.cables) do if c:find("^dmo") and c:sub(-#m.id - 5) == ">" .. m.id .. ".mod" then m.k.mod = keep(m, "mod", m.type == "filter" and min(max(4.2, m.k.mod), m.k.mod * x) or m.k.mod * x) break end end end end
    elseif PUSH[id] then -- (to: at least this, half way when it is the space of a bass; or times)
      PUSH[id](function(type, key, to, times) for _, m in ipairs(p.mods) do if m.type == type and of[m.id] == part and m.k[key] then local v = m.k[key] if times then v = v * times elseif to > v then v = v + (to - v) * (part == "space" and D.mood(t, part) == "Bass" and .4 or 1) end m.k[key] = keep(m, key, v) end end end) end end end return add end
-- eight that look like t: one to four dice thrown again, and what the sentence says stays true
Q.CHANGE = { synth = { { "colour" }, { "move" }, { "space" }, { "sound" }, { "colour", "move" }, { "shape", "move" }, { "sound", "space" }, { "colour", "shape", "move", "space" } }, fx = { { "colour" }, { "shape" }, { "move" }, { "space" }, { "colour", "move" }, { "shape", "space" }, { "move", "space" }, { "colour", "shape", "move", "space" } } }
function Q.child(t, got, i, rnd) local n, l, g = copy(t), {}, got for _, part in ipairs(Q.CHANGE[t.kind][i]) do local a, b = Q.choose(n, g, part, g[part], rnd, t.say and t.say[part]) if a then n, g = a, b end end
  for _, p in ipairs(D.PARTS[t.kind]) do if n.seeds[p] ~= t.seeds[p] then l[#l + 1] = p end end return n, l, g end
-- the sentence: pieces of { text, step }. step: the word that belongs to it, nil: words in between; dots = not chosen yet
function Q.sentence(kind, mood, got) local c = got.colour local dots = "..." if not kind then return { { "Choose, and it takes shape." } } end
  local noun = mood and NOUN[mood] or dots local s = { { c and c.say:find("^[aeiou]") and "An " or "A " } } if not mood then s[2] = { "new " .. (kind == "fx" and "effect" or "synth"), "type" } return s end
  s[#s + 1] = { c and c.say or dots, "colour" } s[#s + 1] = { " " } s[#s + 1] = { noun, "kind" }
  if kind == "synth" then s[#s + 1] = { " of " } s[#s + 1] = { got.sound and got.sound.say or dots, "sound" } else s[#s + 1] = { ", " } s[#s + 1] = { got.shape and got.shape.say or dots, "shape" } end
  for _, part in ipairs { "move", "space" } do s[#s + 1] = { ", " } s[#s + 1] = { got[part] and got[part].say or dots, part } end return s end
return Q
end
-- Evolve for a Grid that is not of the dice: its modules and cables stay, its knobs turn. i, 1..8: from close to it to far away
local STAY = { tune = 1, root = 1, vol = 1, ratio = 1, hz = 1, bend = 1, level = 1, gain = 1, shift = 1, kbd = 1, mask = 1, follow = 1, thr = 1, ms = 1, frz = 1, pre = 1, val = 1, start = 1, stop = 1, ls = 1, xf = 1, pat = 1, steps = 1, lev = 1, n = 1 }
local LEAVE = { out = 1, note = 1, macro = 1, glide = 1, quant = 1, scale = 1, modout = 1, nout = 1, morph = 1, audioin = 1, mix = 1, logic = 1, comp = 1, eq = 1, vca = 1 }
local FAR = { .12, .18, .25, .33, .42, .52, .64, .8 }
local GROUP = { osc = "sound", wtable = "sound", sub = "sound", tone = "sound", noise = "sound", pluck = "sound", reson = "sound", grain = "sound", sampler = "sound", adsr = "shape", points = "shape", vca = "shape", side = "shape", euclid = "shape", ratchet = "shape", chance = "shape",
  lfo = "move", steps = "move", random = "move", follow = "move", hold = "move", lag = "move", reverb = "space", delay = "space", chorus = "space", phaser = "space", lgrain = "space", pan = "space", blend = "space", cross = "space" }
-- how far a knob may go (lowest, highest place; how much of the step). What makes it silent, false or far too loud is kept out
local LIMIT = { a = { 0, .35 }, d = { .22, .8 }, r = { .18, .8 }, rel = { .2, .8 }, decay = { .3, .75 }, s = { .25, 1 }, len = { .25, 1 }, dens = { .25, .8 }, cut = { .4, .95 }, fade = { 0, .3 }, delay = { 0, .3 }, det = { 0, .3, .5 }, cents = { 0, .3, .5 }, drive = { 0, .5, .2 }, db = { 0, .5, .25 },
  mod = { .1, .85, .15 }, mod2 = { .1, .85, .15 }, fold = { 0, .6, .5 }, fm = { 0, .6, .25 }, pm = { 0, .4, .2 }, lc = { 0, .5 }, bits = { .3, 1 }, rate = { .1, .85, .7 }, vel = { 0, .8 }, sharp = { 0, .85 }, hits = { .15, .7 }, size = { .1, .95 }, g1 = { 0, 1, .3 } }
function WZ.group(type) return GROUP[type] or "colour" end
-- every knob that may turn: f(module, knob, place 0..1). A knob that only says how much of a cable without a cable, does not count
function WZ.knobs(Gen, p, f) local fed = {} for _, c in ipairs(p.cables) do fed[c:match(">(.*)$") or ""] = true end
  for _, m in ipairs(p.mods) do local def = Gen.mdef(m) local ins = {} for _, i in ipairs(def.ins or {}) do ins[i] = true end m.k = m.k or {}
    for _, k in ipairs(Gen.knobs(p, m)) do local key = k[1] local to = key:match(">(.*)$") if (to or not LEAVE[m.type]) and not STAY[to or key] and not k.out and not (ins[key] and not fed[m.id .. "." .. key]) then f(m, k, max(0, min(1, Gen.norm(k, m.k[key] or k[3])))) end end end end
local TIMES = { a = 4, d = 4, r = 4, rel = 4, decay = 3, up = 4, down = 4, cut = 3.5, rate = 3, size = 4, back = 4, spray = 4 } for j = 1, 8 do TIMES["t" .. j] = 4 end
function WZ.vary(Gen, p, i, x) local far, n = FAR[i], 0 -- (x: math.random)
  -- what strikes a string or a tube: a bit more of it, and that howls
  local fed, less = {}, 0 for _, c in ipairs(p.cables) do fed[c:match(">(.*)$") or ""] = true end
  local feeds, go = {}, true for _, m in ipairs(p.mods) do if m.type == "comb" or m.type == "pluck" or m.type == "reson" then feeds[m.id] = true end end while go do go = false for _, c in ipairs(p.cables) do local a, b = c:match("^(.-)%..->(.-)%.") if a and feeds[b] and not feeds[a] then feeds[a] = true go = true end end end
  WZ.knobs(Gen, p, function(m, k, h) local key = k[1] if x() > .35 + .06 * i then return end local d = (x() + x() - 1) * far
    local lo, top, q = 0, 1, LIMIT[key] if q then lo, top, d = min(h, q[1]), max(h, q[2]), d * (q[3] or 1) end
    if key == "fb" and k[4] < 0 then local z = abs(h - .5) + .06 lo, top = max(0, .5 - z), min(1, .5 + z) -- (feedback both ways: the middle is none)
    elseif key == "fb" or key == "res" or key == "mix" then top = max(h, min(1, max(h, .25) + (key == "mix" and .1 or .06))) elseif key:find(">") then if h > .5 then lo = .5 else top = .5 end d = d * .5 end
    if feeds[m.id] then d = TIMES[key] and 0 or d * .3 end
    local q4 = TIMES[key] and k[7] and k[7]:find(":log", 1, true) and TIMES[key] ^ (.4 + .075 * i)
    local function at(u) local v = max(lo, min(top, u + d)) if q4 then local z = Gen.unit(k, u) v = max(Gen.norm(k, max(k[4], z / q4)), min(Gen.norm(k, min(k[5], max(z, .3) * q4)), v)) end return v end local function val(u) local v = Gen.unit(k, u) if k[6] >= 1 then v = floor(v + .5) end return tonumber(("%.5g"):format(v)) end
    local c = m.c and m.c[key] if type(c) == "string" then local t = {} for s in c:gmatch("%S+") do t[#t + 1] = #t == 0 and s or ("%.5g"):format(val(at(max(0, min(1, Gen.norm(k, tonumber(s))))))) end m.c[key] = table.concat(t, " ") -- (Morph: all four corners along)
    else m.k[key] = val(at(h)) if c then m.c[key] = m.k[key] end end n = n + 1
    -- (a longer or fuller envelope is louder: a little off the volume)
    if m.type == "adsr" and (key == "d" or key == "s") and fed[m.id .. ".in"] then local was, now = Gen.unit(k, h), m.k[key] if now > was then less = less + (key == "s" and 6 * (now - was) or 2 * math.log(now / was, 2) * (1 - (m.k.s or .7))) end end
    if key == "mix" and m.type == "reverb" or key == "mix" and m.type == "blend" then less = less + max(0, m.k[key] - Gen.unit(k, h)) * 12 end end)
  if less > 0 then for _, m in ipairs(p.mods) do if m.type == "out" then local v = m.k and m.k.vol or 0 if type(v) == "number" and not (m.c and type(m.c.vol) == "string") then m.k = m.k or {} m.k.vol = floor(max(-60, v - min(6, less)) * 10 + .5) / 10 if m.c and m.c.vol then m.c.vol = m.k.vol end end end end end
  return n end

-- what you see ----------------------------------------------------------------------------------------------------------
-- a small drawing on every card: a line y(x, t), x 0..1, y -1..1, t in seconds
local sin, cos, pi, exp = math.sin, math.cos, math.pi, math.exp
local function saw(p) return 2 * (p - floor(p + .5)) end local function tri(p) return 1 - 4 * abs(p - floor(p + .5)) end local function hash(i) local v = sin(i * 127.1) * 43758.5453 return v - floor(v) end
local function curve(x, at, res) return x < at and .1 + res * exp(-((x - at) / .07) ^ 2) or .1 + res * exp(-((x - at) / .07) ^ 2) - 1.1 * (1 - exp(-(x - at) / .1)) end
local PIC = {
  synth = function(x, t) return .8 * saw(3 * x - t * .4) end, fx = function(x, t) return .8 * sin(2 * pi * (3 * x - t * .4)) * (x < .5 and .35 or 1) + (x > .5 and .2 * sin(40 * x - t * 6) or 0) end,
  Bass = function(x, t) return .85 * sin(2 * pi * (1.2 * x - t * .3)) end, Lead = function(x, t) return .75 * saw(4 * x + .12 * sin(t * 5) - t * .3) end, Keys = function(x, t) local p = (x * 3) % 1 return .9 * exp(-3 * p) * sin(2 * pi * (6 * p - t * .5)) end,
  Pluck = function(x, t) return .95 * exp(-4 * x) * sin(2 * pi * (9 * x - t * .6)) end, Pad = function(x, t) return (.55 + .2 * sin(t * .8)) * sin(pi * x) * sin(2 * pi * (2 * x - t * .1)) end, Rhythm = function(x, t) local i = floor(x * 8) return ((i + floor(t * 2)) % 8 * 3) % 8 < 3 and .75 or -.6 end,
  Strange = function(x, t) return .75 * sin(2 * pi * (2 * x + .5 * sin(2 * pi * (x * 1.7 - t * .13)) + .25 * sin(9 * x + t))) end,
  Gentle = function(x, t) return .4 * sin(2 * pi * (x - t * .12)) end, Moving = function(x, t) return .7 * sin(2 * pi * (1.5 * x - t * .3)) * sin(pi * x + t * .5) end, Rhythmic = function(x, t) return ((floor(x * 6) + floor(t * 2)) % 2 == 0 and .8 or .15) * sin(2 * pi * 9 * x) end,
  waves = function(x, t) return x < .34 and .75 * saw(6 * x) or x < .67 and .75 * tri(6 * x) or (.75 * (sin(2 * pi * 6 * x) > 0 and 1 or -1)) end, table = function(x, t) local m = .5 + .5 * sin(t * .7) return .75 * ((1 - m) * sin(4 * pi * x) + m * saw(2 * x)) end,
  fm = function(x, t) return .8 * sin(2 * pi * (2 * x + (.35 + .25 * sin(t)) * sin(2 * pi * 4 * x))) end, string = function(x, t) return .85 * sin(pi * x) * cos(t * 9) * exp(-(t % 1.6) * 1.6) * (x < .3 and x / .3 or (1 - x) / .7 + .1) end,
  body = function(x, t) return .75 * sin(3 * pi * x) * cos(t * 6) * exp(-(t % 2) * .9) + .12 * sin(17 * pi * x) end, cloud = function(x, t) local i = floor(x * 9) local p = (x * 9) % 1 return (hash(i + floor(t * 1.5) * 13) - .1) * sin(pi * p) * sin(2 * pi * 3 * p) end,
  thin = function(x, t) return -.75 + 1.4 * exp(-((x - .5 - .08 * sin(t)) / .12) ^ 2) end, acid = function(x, t) return curve(x, .45 + .25 * sin(t * 2.4), .75) end, dark = function(x, t) return curve(x, .24 + .02 * sin(t), .1) end, bright = function(x, t) return curve(x, .8 + .03 * sin(t), .15) end, warm = function(x, t) return curve(x, .5 + .03 * sin(t), .1) end,
  vocal = function(x, t) local a = .06 * sin(t * 1.4) return -.75 + 1.4 * exp(-((x - .25 - a) / .07) ^ 2) + 1.05 * exp(-((x - .5 + a * 1.4) / .07) ^ 2) + .8 * exp(-((x - .78) / .06) ^ 2) end, hollow = function(x, t) return .8 * abs(sin(pi * (4.5 * x + .15 * sin(t)))) - .5 end,
  buzz = function(x, t) return .8 * sin((2.6 + 1.6 * sin(t * .7)) * sin(2 * pi * 1.5 * x) * 1.3) end, rough = function(x, t) return max(-.62, min(.62, 1.5 * sin(2 * pi * (2 * x - t * .2)))) + .06 * (hash(floor(x * 40) + floor(t * 8)) - .5) end,
  metal = function(x, t) return .8 * sin(2 * pi * (7 * x - t * .2)) * sin(2 * pi * (1.62 * x + t * .1)) end, crushed = function(x, t) return floor(sin(2 * pi * (1.5 * floor(x * 14) / 14 - t * .15)) * 2.6 + .5) / 3.4 end, ring = function(x, t) return .8 * exp(-2 * x) * (sin(2 * pi * 5 * x - t) + .5 * sin(2 * pi * 8 * x)) / 1.3 end,
  sway = function(x, t) return .8 * sin(2 * pi * (x - t * .25)) end, pulse = function(x, t) return .85 * abs(sin(pi * (3 * x - t * .5))) ^ .6 * sin(2 * pi * 11 * x) end, chop = function(x, t) return (floor(x * 8) * 3) % 8 < 3 and .7 * (.8 + .2 * sin(t * 3)) or -.65 end, stairs = function(x, t) return -.7 + 1.4 * hash(floor(x * 7) + floor(t * .7)) end,
  note = function(x, t) local p = (x * 2 + .02) % 1 return -.7 + 1.5 * (p < .08 and p / .08 or exp(-3.2 * (p - .08))) end, wobble = function(x, t) return .75 * sin(2 * pi * (4 * x - t * 1.2)) end, tide = function(x, t) return .7 * sin(2 * pi * (.8 * x - t * .1)) end, shiver = function(x, t) return .3 * sin(2 * pi * (10 * x - t * 2)) end,
  restless = function(x, t) return 1.5 * hash(floor(x * 8 + t * 2)) - .75 end, wander = function(x, t) return .45 * sin(3 * x + t * .4) + .35 * sin(7.3 * x - t * .3 + 1) end, pattern = function(x, t) return -.7 + 1.4 * ((floor(x * 8) * 5 + 3) % 8) / 7 * (floor(t * 4) % 8 == floor(x * 8) and 1 or .8) end,
  path = function(x, t) local P = { -.7, .7, .05, .45, -.35, -.7 } local i = min(4, floor(x * 5)) local f = x * 5 - i return P[i + 1] + (P[i + 2] - P[i + 1]) * f end, follow = function(x, t) return -.7 + 1.3 * abs(sin(pi * (1.5 * x - t * .3))) * (.7 + .3 * sin(5 * x)) end,
  shimmer = function(x, t) return .8 * exp(-1.4 * x) * sin(2 * pi * (4 + 8 * x) * x - t) + .12 * sin(60 * x + t * 4) * x end, hall = function(x, t) return .9 * exp(-1.6 * x) * sin(2 * pi * 11 * x - t) end, room = function(x, t) return .9 * exp(-6 * x) * sin(2 * pi * 11 * x - t) end,
  silk = function(x, t) return .5 * sin(2 * pi * (1.5 * x - t * .1)) + .3 * sin(2 * pi * (1.58 * x + t * .13)) end, swirl = function(x, t) return .8 * sin(2 * pi * (3 * x * x - t * .2)) * (1 - .4 * x) end, echo = function(x, t) local i = floor(x * 4) local p = (x * 4) % 1 return .9 * .62 ^ i * exp(-5 * p) * sin(2 * pi * 4 * p - t) end,
  dust = function(x, t) return (hash(floor(x * 34) + floor(t * 5) * 7) - .5) * 1.6 * (1 - x) + .5 * sin(2 * pi * 2 * x) * (1 - x) end }
WZ.PIC = PIC
local ASK = { type = { "What are you making?", "Then you hear every", "choice you make." }, kind = { "What kind?", "Play something, and", "try them one by one." }, sound = { "Made of what?", "Where the sound", "itself comes from." }, colour = { "What character?", "What you say of it", "when you hear it." },
  shape = { "What does it do?", "How loud it is,", "in time." }, move = { "What moves?", "Nothing alive", "stands still." }, space = { "Where is it?", "The space around", "the sound." }, evolve = { "Evolve", "Eight that look like", "it. Click to hear one." } } PIC.this = function(x, t) return .75 * sin(2 * pi * (1.6 * x - t * .15) + 1.4 * sin(t * .5) * x) * (.5 + .5 * x) end
local HUE = { type = 0xB9C0CCFF, kind = 0xB57BFFFF }

function WZ.view(ImGui, ctx, K, S, E, D, RO, LIB, Gen)
local r = reaper local Q = WZ.rules(D, LIB) local V = { on = false, H = 154, got = {}, step = "type", born = 0, lift = {}, Q = Q } local COLOUR = RO.COLOUR
local function rnd(n) return math.random(n) end
local function sign(t) local l = { t.kind, t.mood, t.v or D.V } for _, p in ipairs(D.PARTS[t.kind]) do l[#l + 1] = t.seeds[p] l[#l + 1] = D.mood(t, p) l[#l + 1] = t.bare and t.bare[p] and "bare" or t.say and t.say[p] or "-" end return table.concat(l, " ") end
local function same(a, b) return a and b and sign(a) == sign(b) end
local function card_of(l, id) for _, c in ipairs(l) do if c.id == id then return c end end end
function V.go(step) V.step, V.born, V.kids = step, RO.clock(), step ~= V.step and nil or V.kids if step == "evolve" and V.t then V.breed() end end
-- the words of a throw: what was chosen here, or, when it comes from Dice, what it is
local function read(t) local g, ours = {}, t.say or t.bare for p, l in pairs(Q.CARDS) do if t.seeds[p] and not (t.kind == "synth" and p == "shape") then if ours then g[p] = t.say and t.say[p] and card_of(l, t.say[p]) or nil else g[p] = Q.card(t, p) end end end return g end
-- a Grid that is not (any more) as the dice made it: Evolve turns its knobs. looks(p): what makes it this Grid
local function clone(t) if type(t) ~= "table" then return t end local n = {} for k, v in pairs(t) do n[k] = clone(v) end return n end
local function looks(p, bare) local l = {} for _, m in ipairs(p.mods) do l[#l + 1] = m.id .. "=" .. m.type end table.sort(l) local c = { table.unpack(p.cables) } table.sort(c) return (bare and "" or p.name or "") .. "|" .. table.concat(l, " ") .. "|" .. table.concat(c, " ") end
local own = {} local function edited(t) if own.p ~= S.p then own.p, own.yes = S.p, looks(D.build(t), true) ~= looks(S.p, true) end return own.yes end
local function usable() return S.p and S.fx and #S.p.mods > 2 end
local GROUPS = { "sound", "colour", "shape", "move", "space" }
local function gene(p) local g = {} WZ.knobs(Gen, p, function(m, k, h) local q = WZ.group(m.type) g[q] = g[q] or {} g[q][#g[q] + 1] = h end) return g end
function V.breed_knobs() local base = E.now(S.p.name or "Grid") V.t, V.mood, V.got, V.kn = nil, nil, {}, looks(S.p) V.kind = S.p.fx and "fx" or "synth" V.kids = { [0] = { base, gene(base), 0 } }
  for i = 1, 8 do local p = clone(base) local n = WZ.vary(Gen, p, i, math.random) V.kids[i] = { p, gene(p), n } end V.kid, V.born, V.at = 0, RO.clock(), RO.here() end
-- what is in view: this Grid as we made it, one that came from elsewhere (Dice, Ctrl+Z, another track), or none of ours
local function look() local t, now = S.p and S.p.dice, RO.clock() if t and not D.ok(t, S.p.fx and "fx" or "synth") then t = nil end if t and edited(t) then t = nil end
  if V.want or V.wish or S.busy or V.till and now < V.till and not same(t, V.t) then return end
  if V.step == "evolve" and not t and usable() then if V.kn ~= looks(S.p) or V.at ~= RO.here() or not V.kids then V.breed_knobs() end return end V.kn = nil
  if same(t, V.t) then V.at, V.till = RO.here(), nil return end if not V.t and V.at == RO.here() then return end V.at, V.till = RO.here(), nil
  if t then V.got = read(t) V.t = Q.copy(t) V.mood, V.kind = t.mood, t.kind if not V.open or V.step == "type" or not card_of(Q.steps(t.kind), V.step) then V.step = "evolve" end V.go(V.step)
  else V.t, V.mood, V.got = nil, nil, {} V.kind = RO.kind() V.go("type") end end
function Q.steps(kind) local l = {} for i, s in ipairs(Q.STEPS[kind]) do l[i] = { id = s } end return l end
local function put(t) V.t, V.want = t, t V.till = RO.clock() + 3 end
-- a change that is still being put in goes first; the newest choice wins
function V.run() if not V.on then V.open = false return end look() V.open = true if V.want and not S.busy and not S.drag then local t = V.want V.want = nil V.till = RO.clock() + 3 RO.put(Q.copy(t)) end
  if V.wish and not S.busy and not S.drag then local p = V.wish V.wish = nil if S.p and V.kn == looks(S.p) then RO.keep_old(E.now(S.p.name or "Grid")) E.load(clone(p)) end end end
function V.choose(step, c) local now = RO.clock()
  if step == "type" and c.id == "this" then V.step, V.t, V.at, V.kids, V.kn = "evolve", nil, nil, nil, nil return end
  if step == "type" then if V.t and V.t.kind ~= c.id then V.t, V.mood, V.got = nil, nil, {} end V.kind = c.id V.at = RO.here() V.go("kind") return
  elseif step == "kind" then V.mood = c.id local t, g = Q.start(V.kind, c.id, V.got, rnd) V.got = g put(t) if V.kind == "fx" then V.go("colour") end
  else if not V.t then return end local t, g = Q.choose(V.t, V.got, step, c, rnd, true) if not t then return end V.got = g put(t) end V.hit = { step .. c.id, now } end
function V.breed() if V.kn then return V.breed_knobs() end if not V.t then return end local base = V.t V.kids = { [0] = { base, {}, V.got } } for i = 1, 8 do local n, l, g = Q.child(base, V.got, i, rnd) V.kids[i] = { n, l, g } end V.kid = 0 V.born = RO.clock() end
function V.hear(i) local k = V.kids and V.kids[i] if not k then return end V.kid = i V.hit = { "kid" .. i, RO.clock() } if V.kn then V.wish = k[1] return end if i > 0 then V.got = k[3] else V.got = V.kids[0][3] end put(Q.copy(k[1])) end
function V.cards(step) if step == "type" then if not usable() then return Q.TYPE end return { Q.TYPE[1], Q.TYPE[2], { id = "this", word = "Evolve", tip = "Eight variations of the Grid you have now" } } elseif step == "kind" then return Q.kinds(V.kind) elseif step == "evolve" or not V.t then return {} end return Q.offer(V.t, step) end
local function chosen(step) if step == "type" then return V.kind elseif step == "kind" then return V.mood end return V.got[step] and V.got[step].id end
function V.next() local l = Q.STEPS[V.kind or "synth"] if V.t and V.step ~= "type" then local all = V.mood ~= nil for i = 3, #l - 1 do all = all and V.got[l[i]] ~= nil end if all then return "evolve" end end -- (nothing left to ask)
  for i, s in ipairs(l) do if s == V.step and l[i + 1] and V.t and chosen(s) then return l[i + 1] end end end

local function plate(dl, x, y, w, h, col, lit, over, flash) ImGui.DrawList_AddRectFilled(dl, x + 1, y + 2, x + w + 1, y + h + 2, 0x00000050, 7) ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, over and 0x2C2C2CFF or 0x202020FF, 7)
  if lit then ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, col & 0xFFFFFF00 | 0x26, 7) end ImGui.DrawList_AddRect(dl, x, y, x + w, y + h, lit and col or over and 0x5A5A5AFF or 0x343434FF, 7, 0, lit and 1.8 or 1)
  if flash and flash < .55 then local e = flash / .55 local o = 9 * (1 - (1 - e) ^ 2) ImGui.DrawList_AddRect(dl, x - o, y - o, x + w + o, y + h + o, col & 0xFFFFFF00 | floor(190 * (1 - e)), 7 + o, 0, 2.2 * (1 - e) + .4) end end
local function draw_pic(dl, f, x, y, w, h, t, col, a) local n, my, px, py = 44, y + h / 2 for i = 0, n do local u = i / n local gx, gy = x + w * u, my - max(-1, min(1, f(u, t))) * h * .46
    if i < n then ImGui.DrawList_AddRectFilled(dl, gx, min(gy, my), gx + w / n, max(gy, my), col & 0xFFFFFF00 | floor(a * .16)) end if px then ImGui.DrawList_AddLine(dl, px, py, gx, gy, col & 0xFFFFFF00 | a, 1.8) end px, py = gx, gy end end
-- a child: one ring for every die, drawn from its number. What is the same in two of them looks the same
local function rings(dl, t, x, y, R, spin, a, fresh) local l = D.PARTS[t.kind] for i, p in ipairs(l) do local s = t.seeds[p] local k, u, v = 2 + s % 5, s % 997 / 997 * 2 * pi, .08 + s % 89 / 89 * .13 local new = false for _, q in ipairs(fresh) do new = new or q == p end
    local rr = R * (.22 + .78 * i / #l) / 1.12 for j = 0, 47 do local g = j / 48 * 2 * pi local q = rr * (1 + v * cos(k * g + u + spin * (i % 2 == 0 and 1 or -1))) ImGui.DrawList_PathLineTo(dl, x + cos(g) * q, y + sin(g) * q) end
    ImGui.DrawList_PathStroke(dl, COLOUR[p] & 0xFFFFFF00 | (new and a or floor(a * .5)), ImGui.DrawFlags_Closed, new and 2.2 or 1.2) end end

-- the same for turned knobs: a ring for every sort of module, its form comes from where the knobs stand. Behind it, thin, the one it comes from
local function forms(dl, g, was, x, y, R, spin, a) local n = 0 for _, q in ipairs(GROUPS) do if g[q] then n = n + 1 end end local i = 0
  for _, q in ipairs(GROUPS) do if g[q] then i = i + 1 local rr = R * (.22 + .78 * i / n) / 1.15 local v, w = g[q], was and was[q] or g[q] local off = 0 for j, h in ipairs(v) do off = off + abs(h - (w[j] or h)) end off = min(1, off * 3 / (#v) ^ .7)
    for pass = was and 1 or 2, 2 do local u = pass == 1 and w or v for s = 0, 47 do local e = s / 48 * 2 * pi local d = 0 for j, h in ipairs(u) do d = d + (h - .5) * cos((2 + j % 5) * e + j * 1.7 + spin * (i % 2 == 0 and 1 or -1)) end local r1 = rr * (1 + .5 * d / (#u) ^ .6) ImGui.DrawList_PathLineTo(dl, x + cos(e) * r1, y + sin(e) * r1) end
      ImGui.DrawList_PathStroke(dl, COLOUR[q] & 0xFFFFFF00 | floor(a * (pass == 1 and .25 or was and .5 + .5 * off or .6)), ImGui.DrawFlags_Closed, pass == 1 and 1 or 1.2 + 1.2 * off) end end end end

function V.tray()
  if not ImGui.BeginChild(ctx, "build", 0, V.H, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse) then return end
  local dl, now = ImGui.GetWindowDrawList(ctx), RO.clock() local wx, wy = ImGui.GetWindowPos(ctx) local ww, H = ImGui.GetWindowWidth(ctx), V.H - 6
  ImGui.DrawList_AddRectFilled(dl, wx, wy + 2, wx + ww, wy + H, 0x121715FF, 8) ImGui.DrawList_AddRect(dl, wx + .5, wy + 2.5, wx + ww - .5, wy + H - .5, 0x26302BFF, 8)
  local step = V.step local hist = RO.hist[RO.here()] local kx = wx + ww - 100
  -- the sentence: click a word to change only that
  local s = V.kn and { { "Variations of " }, { S.p and S.p.name or "", nil, 0xE6E6E6FF } } or Q.sentence(V.kind and (V.mood or step ~= "type") and V.kind or nil, V.mood, V.got) local size, full = 17 repeat full = 0 for _, q in ipairs(s) do full = full + K.width(ctx, q[1], size) * 1.03 end size = size - 1 until full < kx - 74 - wx - 26 or size < 12 size = size + 1
  local x = wx + 14 for i, q in ipairs(s) do local w = K.width(ctx, q[1], size) * (q[2] and 1.03 or 1) local c = q[3] or 0x8A8A8AFF
    if q[2] then local set = chosen(q[2]) local can = V.t or q[2] == "kind" or q[2] == "type" local hit, over = false, false if can then hit, over = RO.press("word " .. q[2], x, wy + 8, max(w, 10), 24) end local col = COLOUR[q[2]] or HUE[q[2]]
      c = set and col or 0x6A6A6AFF if q[2] == step then ImGui.DrawList_AddRectFilled(dl, x, wy + 30, x + w, wy + 32, col, 1) elseif over then ImGui.DrawList_AddRectFilled(dl, x, wy + 30, x + w, wy + 31, 0x8A8A8AFF) end if hit then V.go(q[2]) end end
    K.text(dl, x, wy + 19 - size * .62, c, q[1], size, q[2] ~= nil) x = x + w end
  if hist and #hist > 0 and RO.plate(dl, "build undo", "Undo", kx - 64, wy + 9, 60, 22, false, "The Grid from before your last choice (" .. #hist .. ")") then RO.back() V.t, V.at, V.till = nil, nil, nil end
  if RO.plate(dl, "build new", "Start over", kx, wy + 9, 86, 22, false, "From the first question. This Grid stays until you choose a kind") then V.t, V.mood, V.got, V.kind, V.at = nil, nil, {}, RO.kind(), RO.here() step = "type" V.go(step) end
  -- on the left: the question
  local ask, y0 = ASK[step], wy + 44 K.text(dl, wx + 14, y0, 0xE6E6E6FF, ask[1], 15, true) K.text(dl, wx + 14, y0 + 21, K.DIM, ask[2], 12) K.text(dl, wx + 14, y0 + 36, K.DIM, ask[3], 12)
  local evo = step == "evolve" and V.kids local cards = V.cards(step) local pick
  if evo then if RO.plate(dl, "build others", "Eight others", wx + 14, y0 + 62, 140, 26, false, "Eight new ones, of the same") then local n = V.kid if V.kn then local b = V.kids[0] if n ~= 0 then V.hear(0) end for i = 1, 8 do local p = clone(b[1]) local c = WZ.vary(Gen, p, i, math.random) V.kids[i] = { p, gene(p), c } end V.kid, V.born = 0, now else if n ~= 0 then V.hear(0) end V.breed() evo = V.kids end end
  elseif step ~= "type" and RO.plate(dl, "build luck", "Choose for me", wx + 14, y0 + 62, 140, 26, false, "Any of these cards. Click again for another one") and #cards > 0 then local c repeat c = cards[math.random(#cards)] until #cards < 2 or c.id ~= chosen(step) pick = c end
  -- the cards
  local left, right = wx + 172, kx - 14 local n = evo and 9 or #cards local each = min(evo and 104 or 122, (right - left) / max(n, 1)) local first = left + (right - left - each * n) / 2 local cw, ch = each - 8, 94
  for i = 1, n do local c = cards[i] local k = i - 1 local id = evo and "kid" .. k or step .. c.id local x = first + (i - 1) * each + 4 local col = evo and 0xB9C0CCFF or COLOUR[step] or HUE[step]
    local lit if evo then lit = V.kid == k else lit = chosen(step) == c.id end if step == "type" and not V.mood and not V.t then lit = false end
    local hit, over = RO.press((evo and "kid " or "card ") .. (evo and k or c.id), x, y0, cw, ch) local up = V.lift[id] or 0 up = up + ((over and 1 or 0) - up) * .25 V.lift[id] = up > .01 and up or nil
    local e = min(1, max(0, (now - V.born - i * .035) / .22)) e = 1 - (1 - e) ^ 3 if e > .02 then local y = y0 + 16 * (1 - e) - 2 * up plate(dl, x, y, cw, ch, evo and K.ORANGE or col, lit, over, V.hit and V.hit[1] == id and now - V.hit[2]) local a = floor(255 * e * ((lit or over) and 1 or .72)) local turn = (lit or over) and now or now * .3
      if evo and V.kn then forms(dl, evo[k][2], k > 0 and evo[0][2], x + cw / 2, y + 39, min(33, cw * .42), turn * .5, a) K.mid(ctx, dl, x + cw / 2, y + 76, lit and 0xE6E6E6FF or 0xA8A8A8FF, k == 0 and (cw > 50 and "This one" or "0") or tostring(k), 12, lit)
      elseif evo then rings(dl, evo[k][1], x + cw / 2, y + 39, min(33, cw * .42), turn * .5, a, evo[k][2]) K.mid(ctx, dl, x + cw / 2, y + 76, lit and 0xE6E6E6FF or 0xA8A8A8FF, k == 0 and (cw > 50 and "This one" or "0") or tostring(k), 12, lit)
      else draw_pic(dl, PIC[c.id], x + 8, y + 9, cw - 16, 56, turn, col, a) local fs = 14 while fs > 10 and K.width(ctx, c.word, fs) > cw - 6 do fs = fs - 1 end K.mid(ctx, dl, x + cw / 2, y + 71, lit and 0xE6E6E6FF or 0xB4B4B4FF, c.word, fs, lit) end end
    if over then if evo and V.kn then ImGui.SetTooltip(ctx, k == 0 and "What you had" or evo[k][3] .. " knobs turned, " .. (k < 4 and "close to it" or k < 7 and "further away" or "far away")) elseif evo then local l = {} for _, p in ipairs(evo[k][2]) do l[#l + 1] = D.NAMES[p]:lower() end ImGui.SetTooltip(ctx, k == 0 and "What you had" or "Other: " .. table.concat(l, ", ")) else ImGui.SetTooltip(ctx, c.tip .. (lit and step ~= "type" and step ~= "kind" and "\nClick again: another one of this sort" or lit and step == "kind" and "\nClick again: another one, with the words you chose" or "")) end end
    if hit then if evo then V.hear(k) else pick = c end end end
  if pick then V.choose(step, pick) step = V.step end
  -- on: always in the same place
  local go = evo and V.kid ~= 0 or not evo and V.next() local hit, over = RO.press("build next", kx, y0, 86, 60) hit = hit and go ImGui.DrawList_AddRectFilled(dl, kx, y0, kx + 86, y0 + 60, go and (over and 0xFF9A4DFF or K.ORANGE) or 0x222222FF, 7)
  K.mid(ctx, dl, kx + 43, y0 + 20, go and 0x14110DFF or 0x6A6A6AFF, evo and "Evolve" or go == "evolve" and "Evolve" or "Next", 15, true) if over then ImGui.SetTooltip(ctx, evo and (go and "Goes on from this one: eight new ones that look like it" or "Click one of the eight first") or go and "The next question" or "Choose a card") end
  if hit then if evo then V.breed() else V.go(go) end end
  -- how far you are
  local l = Q.STEPS[V.kind or "synth"] local w = 86 / #l for i, st in ipairs(l) do local c = st == V.step and 0xE6E6E6FF or (st == "type" and V.kind or st == "evolve" and nil or chosen(st)) and (COLOUR[st] or HUE[st] or 0xB9C0CCFF) or 0x5A5A5AFF ImGui.DrawList_AddCircleFilled(dl, kx + (i - .5) * w, y0 + 77, st == V.step and 3.6 or 2.6, c, 12) end
  ImGui.EndChild(ctx)
end
return V
end
return WZ
