-- TK Grid: how large a module is and what it shows, and where the modules of a patch are. For the window and for the
-- panel in TK Bit's Devices.
return function(Gen, K)
local r = reaper
local Q = { W = 176, TITLE = 30, ROW = 20, KH = 54, KEY = "P_EXT:TKGRID_PLACES" } -- (W: most modules)
local W, TITLE, ROW, KH = Q.W, Q.TITLE, Q.ROW, Q.KH
-- what the window shows of a module: in an effect the places that only make sense with notes are left out
local HIDE = { filter = { pitch = true, key = true }, osc = { pitch = true } }
-- routes: the knobs elsewhere that a Modulator Out moves (only the window knows them)
function Q.def(m, p, routes)
  local d = Gen.mdef(m) local fx = p.fx and true or false
  local o = setmetatable({ ins = {}, knobs = {}, rows = {}, togs = {} }, { __index = d }) local h, set = fx and d.v == 1 and HIDE[d.type] or {}, Gen.setof(m)
  for _, n in ipairs(d.ins) do if not h[n] then o.ins[#o.ins + 1] = n end end
  for _, k in ipairs(d.knobs) do if not k.pic and (not k.when or k.when(set)) and not h[k[1]] and not (fx and k.synth and set.fxn ~= "on") and not (k[1] == "det" and not d.table and set.stereo ~= "on") and not (d.table and (k[1] == "det" and set.uni == "1" or k[1] == "width" and (set.uni == "1" or set.stereo ~= "on"))) and not (d.type == "sampler" and (set.loop == "off" and (k[1] == "ls" or k[1] == "xf") or set.loop == "ping" and k[1] == "xf")) and not (d.type == "lfo" and k[1] == "stereo" and not fx and set.stereo ~= "on") and not (d.type == "lfo" and k[1] == "swing" and set.clock == "hz") then o.knobs[#o.knobs + 1] = k end end
  if d.opts then for _, q in ipairs(d.opts) do if not q.when or q.when(set) then o.rows[#o.rows + 1] = q end end elseif d.modes then o.rows = { { "mode", d.modes } } elseif d.waves then o.rows = { { "wave", d.waves } } end
  for _, g in ipairs(d.togs or {}) do if not (fx and g.synth) and not (g.fx and not fx) and (not g.when or g.when(set)) then o.togs[#o.togs + 1] = g end end
  if d.type == "modout" then o.outs = { "knob" } end -- (only here: the place to drag from to a knob)
  o.routes = routes
  o.cloud = d.type == "grain" o.wave = d.type == "sampler" or o.cloud o.tab = d.table ~= nil o.xy = d.type == "morph" o.set = set
  if d.type == "reson" and set.key == "on" and (set.tones == "one" or set.tones == "5th") then o.scale = false end -- (nothing to look up in the key)
  -- the places in the module: sockets (with a picture between them), choices, keys, knobs, and what only a few have (extra)
  local n, k = math.max(#o.ins, #o.outs), #o.knobs
  o.env = d.type == "adsr" o.bars = d.type == "steps" and tonumber(set.n) o.pts = d.type == "points" and tonumber(set.n) o.pic = K.PIC[d.type] and true or false
  o.w = d.wide or (o.bars or o.pts) and 270 or (o.env or d.type == "lfo" and d.v > 3) and 196 or k <= 1 and not o.xy and #o.rows == 0 and not o.pic and d.type ~= "modout" and 104 or W
  o.cols = d.cols or k == 4 and 4 or k == 5 and o.env and 5 or k < 3 and math.max(k, 1) or 3
  o.nrows = #o.rows + (#o.togs > 0 and 1 or 0)
  o.body = math.max(n * ROW, d.tall or 0, o.bars and 74 or o.pts and 92 or o.env and 68 or o.pic and 44 or 0) o.top = TITLE + o.body + 4 o.kt = o.top + o.nrows * 24
  o.extra = o.bars and 24 or d.type == "modout" and 28 + 20 * #(o.routes or {}) or o.wave and 98 or o.tab and 100 or o.xy and 186 or d.scale and 92 or (d.side or d.freeze) and 28 or 0
  -- under everything: a row for every cable to a knob
  o.links = Gen.links(p, m) o.ey = o.kt + math.ceil(k / o.cols) * KH + (k == 0 and 6 or 2) o.ly = o.ey + o.extra
  o.h = o.ly + (#o.links > 0 and #o.links * 21 + 5 or 0) return o
end
-- modules that were only moved: kept with the track, under the name of the file
function Q.places(tr, h, p)
  local _, s = r.GetSetMediaTrackInfo_String(tr, Q.KEY, "", false)
  for line in s:gmatch("[^\n]+") do local n, l = line:match("^(%S+) (.*)$")
    if n == h then for id, x, y in l:gmatch("(%w+),(-?%d+),(-?%d+)") do for _, m in ipairs(p.mods) do if m.id == id then m.x, m.y = tonumber(x), tonumber(y) end end end end end
end
-- a patch without places: in columns, following the cables
function Q.arrange(p)
  local ok, z = pcall(Gen.analyse, p) if not ok then return end
  local col, n, late, wide, last = {}, {}, {}, {}, 0 for _, c in ipairs(z.back) do late[c] = true end
  for _, id in ipairs(z.order) do local c = 0 for i, l in pairs(z.src[id]) do for _, s in ipairs(l) do if not late[s[1] .. "." .. s[2] .. ">" .. id .. "." .. i] then c = math.max(c, (col[s[1]] or -1) + 1) end end end
    local d = Q.def(z.M[id], p) col[id] = c n[c] = n[c] or 30 z.M[id].y = n[c] n[c] = n[c] + d.h + 24 wide[c] = math.max(wide[c] or 216, d.w + 40) last = math.max(last, c) end
  local x, at = 30, {} for c = 0, last do at[c] = x x = x + (wide[c] or 216) end for _, id in ipairs(z.order) do z.M[id].x = at[col[id]] end
end

-- the knobs you want first: macros that move something, then what most sounds are shaped with
Q.FIRST = { { "morph", "x" }, { "morph", "y" }, { "filter", "cut" }, { "filter", "res" }, { "wtable", "pos" }, { "wtable", "amt" }, { "fold", "fold" }, { "formant", "vow" }, { "comb", "fb" }, { "lgrain", "mix" }, { "lgrain", "back" }, { "lgrain", "size" }, { "reson", "decay" }, { "reson", "tone" }, { "pluck", "damp" }, { "adsr", "a" }, { "adsr", "r" },
  { "delay", "ms" }, { "phaser", "mix" }, { "chorus", "mix" }, { "reverb", "mix" }, { "drive", "db" }, { "comp", "thr" }, { "out", "vol" } }

-- a knob's value as text
function Q.show(k, v)
  local n = k[2] if n:find("Hz") and v >= 1000 then return ("%.2fk"):format(v / 1000) end
  if (k[5] - k[4]) > 300 then return v < 10 and ("%.1f"):format(v) or ("%.0f"):format(v) end
  return (k[5] - k[4]) > 20 and ("%.1f"):format(v) or ("%.2f"):format(v)
end
return Q
end
