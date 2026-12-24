-- TK Grid: patch (table) -> one JSFX (text). No REAPER calls in here, so it also runs in plain Lua.
--
-- patch = { fmt = 1, engine = 1, name = "..", poly = 8, os = 1,
--   mods   = { { id = "osc1", type = "osc", v = 1, set = { wave = "saw" }, k = { tune = 0 }, s = { tune = 3 } }, .. },
--   cables = { "osc1.out>flt1.in", .. } }
-- k = the knobs' defaults, s = their slider numbers (given out once by Gen.slots, kept for the patch's life).
return function(LIB)
local Gen = { SLOTS = 64, MAXBUF = 34, NAMES = {} }

-- JSON, always the same text for the same patch (keys sorted) ------------------------------------------------------
local BS = string.char(92)
local function enc(v)
  local t = type(v)
  if t == "table" then
    local o = {}
    if #v > 0 then for i = 1, #v do o[i] = enc(v[i]) end return "[" .. table.concat(o, ",") .. "]" end
    local ks = {} for k in pairs(v) do if k:sub(1, 1) ~= '_' then ks[#ks + 1] = k end end table.sort(ks) -- (_x: not part of the patch)
    for i, k in ipairs(ks) do o[i] = enc(k) .. ":" .. enc(v[k]) end
    return "{" .. table.concat(o, ",") .. "}"
  elseif t == "string" then return '"' .. v:gsub('[%c"' .. BS .. BS .. ']', function(c) return BS .. ("u%04x"):format(c:byte()) end) .. '"'
  elseif t == "number" then return (("%.10g"):format(v)) end
  return tostring(v)
end
local function dec(s)
  local p = 1
  local val
  local function ws() p = s:find("%S", p) or #s + 1 end
  local function str() local e = s:find('"', p + 1, true) if not e then error("patch text: open string") end
    local x = s:sub(p + 1, e - 1):gsub(BS .. BS .. "u(%x%x%x%x)", function(h) return string.char(tonumber(h, 16) % 256) end) p = e + 1 return x end
  function val()
    ws() local c = s:sub(p, p)
    if c == '"' then return str() end
    if c == "{" or c == "[" then
      local o, close = {}, c == "{" and "}" or "]" p = p + 1 ws()
      while s:sub(p, p) ~= close do
        if p > #s then error("patch text: ends too soon") end
        if c == "{" then ws() local k = str() ws() p = p + 1 o[k] = val() else o[#o + 1] = val() end
        ws() if s:sub(p, p) == "," then p = p + 1 ws() end
      end
      p = p + 1 return o
    end
    local w = s:match("^[%w%.%+%-]+", p) if not w then error("patch text: ? at " .. p) end p = p + #w
    if w == "true" then return true elseif w == "false" then return false end return tonumber(w)
  end
  return val()
end
Gen.encode, Gen.decode = enc, dec

local function hash(s) -- FNV-1a, 48 bits
  local h = 0xcbf29ce484222325
  for i = 1, #s do h = (h ~ s:byte(i)) * 0x100000001b3 end
  return ("%012x"):format((h ~ (h >> 48)) & 0xffffffffffff)
end

local function mdef(m) local d = LIB[m.type] and LIB[m.type][m.v] if not d then error(("module %s: no %s version %s"):format(m.id, m.type, tostring(m.v))) end return d end
Gen.mdef = mdef
-- the settings of a module: its own over the defaults
local function setof(m) local t = {} for k, v in pairs(mdef(m).set or {}) do t[k] = v end for k, v in pairs(m.set or {}) do t[k] = v end return t end
Gen.setof = setof
-- does this effect take notes? Then it hears one at a time (the last one), both sides the same
local function takes(p) if p.fx then for _, m in ipairs(p.mods) do local d = mdef(m) if d.hears and d.hears(setof(m)) then return true end end end return false end
Gen.takes = takes
-- `mono`: exists once, after the voices. "poly" = only so in a synth, in an effect it runs per channel
local function once(p, m) local d = mdef(m) return d.mono == true or (d.mono == "poly" and not p.fx) end
local function split(c) local a, ao, b, bi = c:match("^(%w+)%.(%w+)>(%w+)%.([%w_]+)$") if not a then error("cable? " .. c) end return a, ao, b, bi end
Gen.split = split

-- a cable to a knob: "lfo1.out>env1.k_a". How much it moves the knob is a slider of the module the knob is on, with the
-- cable as its key. -1..1 at the cable moves the knob that far over its whole travel (as TK Bit's modulators do).
local function knobof(m, bi) local n = bi:match("^k_(%w+)$") if n and m.type ~= "modout" then for _, k in ipairs(mdef(m).knobs) do if k[1] == n and not k.out then return k end end end end
Gen.knobof = knobof
function Gen.links(p, m)
  local t = {} for _, c in ipairs(p.cables) do local a, ao, b, bi = split(c) if b == m.id then local k = knobof(m, bi) if k then
    t[#t + 1] = { c = c, a = a, ao = ao, k = k, key = a .. "." .. ao .. ">" .. k[1], amt = { a .. "." .. ao .. ">" .. k[1], k[2]:gsub(" %b()", "") .. " moved by " .. a, .3, -1, 1, .001, link = true } } end end end
  return t
end
-- all sliders of a module: its knobs, and one for every cable to a knob
function Gen.knobs(p, m) local l = Gen.links(p, m) if #l == 0 then return mdef(m).knobs end local t = {} for _, k in ipairs(mdef(m).knobs) do t[#t + 1] = k end for _, q in ipairs(l) do t[#t + 1] = q.amt end return t end

-- every knob gets a slider number once; numbers of removed modules are not used again until all others are gone
function Gen.slots(p)
  local used, last = {}, p.lasts or 0
  -- the amount of a cable that is gone gives its number back
  for _, m in ipairs(p.mods) do local h = {} for _, q in ipairs(Gen.links(p, m)) do h[q.key] = true end
    for _, t in ipairs { m.s or {}, m.k or {} } do for k in pairs(t) do if k:find(">", 1, true) and not h[k] then t[k] = nil end end end end
  for _, m in ipairs(p.mods) do for _, s in pairs(m.s or {}) do used[s] = true last = math.max(last, s) end end
  for _, m in ipairs(p.mods) do
    m.s, m.k, m.set = m.s or {}, m.k or {}, m.set or {}
    for _, k in ipairs(Gen.knobs(p, m)) do
      if not m.s[k[1]] then
        local n = last + 1
        if n > Gen.SLOTS then n = 1 while used[n] do n = n + 1 end end
        if n > Gen.SLOTS then error("more than " .. Gen.SLOTS .. " knobs") end
        m.s[k[1]] = n used[n] = true last = math.max(last, n)
      end
    end
  end
  p.lasts = last
  return p
end

-- the order: a module after what feeds it. A cable that closes a circle is read one sample late.
local function analyse(p)
  local M, src, order, state, back = {}, {}, {}, {}, {}
  for i, m in ipairs(p.mods) do if M[m.id] then error("two modules " .. m.id) end if not m.id:match("^%l%l[%l%d]*$") or m.id == "vc" then error("module name: " .. m.id) end M[m.id] = m src[m.id] = {} end
  for _, c in ipairs(p.cables) do
    local a, ao, b, bi = split(c)
    if not M[a] or not M[b] then error("cable without module: " .. c) end
    local okA, okB for _, x in ipairs(mdef(M[a]).outs) do okA = okA or x == ao end for _, x in ipairs(mdef(M[b]).ins) do okB = okB or x == bi end okB = okB or knobof(M[b], bi) ~= nil
    if not okA or not okB then error("no such place: " .. c) end
    src[b][bi] = src[b][bi] or {} table.insert(src[b][bi], { a, ao })
  end
  local function visit(id)
    state[id] = 1
    local to = mdef(M[id]).ins for _, k in ipairs(mdef(M[id]).knobs) do if src[id]["k_" .. k[1]] then if to == mdef(M[id]).ins then to = { table.unpack(to) } end to[#to + 1] = "k_" .. k[1] end end
    for _, i in ipairs(to) do for _, s in ipairs(src[id][i] or {}) do
      if state[s[1]] == 1 then back[#back + 1] = s[1] .. "." .. s[2] .. ">" .. id .. "." .. i
      elseif not state[s[1]] then visit(s[1]) end
    end end
    state[id] = 2 order[#order + 1] = id
  end
  for _, m in ipairs(p.mods) do if m.type == "out" and not state[m.id] then visit(m.id) end end
  for _, m in ipairs(p.mods) do if not state[m.id] then visit(m.id) end end
  -- what runs per voice: everything with a note behind it, until a module that only exists once (Delay, Out)
  local V, ch = {}, true
  for id, m in pairs(M) do V[id] = mdef(m).voice or (p.fx and (mdef(m).chan or mdef(m).fxchan and mdef(m).fxchan(setof(m)))) or (not p.fx and mdef(m).voiced and mdef(m).voiced(setof(m))) or false end
  while ch do ch = false
    for id, m in pairs(M) do if not V[id] and not once(p, m) then
      for _, l in pairs(src[id]) do for _, s in ipairs(l) do if V[s[1]] then V[id] = true ch = true end end end end end
  end
  -- which outputs move at audio rate (a VCA or Mix does when its sound input does)
  local A = {}
  for id, m in pairs(M) do A[id] = mdef(m).audio or false end
  ch = true
  while ch do ch = false
    for id, m in pairs(M) do for _, i in ipairs(mdef(m).pass or {}) do for _, s in ipairs(src[id][i] or {}) do
      if A[s[1]] and not (mdef(M[s[1]]).slow or {})[s[2]] and not A[id] then A[id] = true ch = true end end end end
  end
  -- mono modules with voices behind them run after the voices
  local post = {}
  ch = true
  while ch do ch = false
    for id in pairs(M) do if not V[id] and not post[id] then for _, l in pairs(src[id]) do for _, s in ipairs(l) do
      if (V[s[1]] or post[s[1]]) then post[id] = true ch = true end end end end end
  end
  -- stereo in a synth: only behind a module that makes left and right differ. ST[id] = the module runs a second time for right
  local ST = {}
  local function st(id, port) return ST[id] and not (mdef(M[id]).same or {})[port] or false end
  if not p.fx then for id, m in pairs(M) do ST[id] = mdef(m).stereo and mdef(m).stereo(setof(m)) or false end end
  ch = not p.fx
  while ch do ch = false
    for id in pairs(M) do if not ST[id] then for _, l in pairs(src[id]) do for _, s in ipairs(l) do if st(s[1], s[2]) then ST[id] = true ch = true end end end end end
  end
  return { ST = ST, st = st, M = M, src = src, order = order, back = back, V = V, A = A, post = post }
end
Gen.analyse = analyse

-- functions shared by modules -------------------------------------------------------------------------------------
-- Ladder and MS-20 as in TK Bit Audio Filter (own code there): the circuits' equations, solved per sample (trapezoid,
-- Newton). Here they run at the rate of the patch; 2x quality is what Bit Filter does.
local LIB_TEXT = { models = [[
ml_c = ml_q = ml_v = 0;  i = 0;
loop(4097,
  ml_c = i / 128 / 3300;
  ml_q = ml_c / 0.00000000504;
  ml_v = min(ml_c * 10000, 0.1358676 * log(ml_q + sqrt(ml_q * ml_q + 1)));
  loop(30,
    ml_q = exp(ml_v / 0.1358676);
    ml_v -= (ml_v / 10000 + 0.00000000252 * (ml_q - 1 / ml_q) - ml_c) / (0.0001 + 0.000000018547468 * (ml_q + 1 / ml_q));
  );
  MST[i] = ml_v;  i += 1;
);
function ml_th(x) local(q) (
  q = x * x;
  x > 4.97 ? 1 : x < -4.97 ? -1 : x * (135135 + q * (17325 + q * (378 + q))) / (135135 + q * (62370 + q * (3150 + 28 * q)));
);
function ld_step(v, g, k) instance(y1, y2, y3, y4, s1, s2, s3, s4, o1, o2, o3, o4) local(t0, t1, t2, t3, t4, d0, d1, d2, d3, d4, a1, a2, a3, a4, b1, b2, b3, b4, p1, p4, q, n) (
  q = y1;  y1 += y1 - o1;  o1 = q;  q = y2;  y2 += y2 - o2;  o2 = q;
  q = y3;  y3 += y3 - o3;  o3 = q;  q = y4;  y4 += y4 - o4;  o4 = q;
  n = 0;
  while (
    p1 = y1;  p4 = y4;
    t0 = ml_th(v - k * y4);  d0 = 1 - t0 * t0;
    t1 = ml_th(y1);  d1 = 1 - t1 * t1;  t2 = ml_th(y2);  d2 = 1 - t2 * t2;
    t3 = ml_th(y3);  d3 = 1 - t3 * t3;  t4 = ml_th(y4);  d4 = 1 - t4 * t4;
    q = 1 / (1 + g * d1);  a1 = (s1 + g * (t0 + d0 * k * y4 - t1 + d1 * y1)) * q;  b1 = -g * d0 * k * q;
    q = 1 / (1 + g * d2);  a2 = (s2 + g * (t1 - d1 * y1 + d1 * a1 - t2 + d2 * y2)) * q;  b2 = g * d1 * b1 * q;
    q = 1 / (1 + g * d3);  a3 = (s3 + g * (t2 - d2 * y2 + d2 * a2 - t3 + d3 * y3)) * q;  b3 = g * d2 * b2 * q;
    q = 1 / (1 + g * d4);  a4 = (s4 + g * (t3 - d3 * y3 + d3 * a3 - t4 + d4 * y4)) * q;  b4 = g * d3 * b3 * q;
    y4 = a4 / (1 - b4);  y1 = a1 + b1 * y4;  y2 = a2 + b2 * y4;  y3 = a3 + b3 * y4;
    n += 1;
    n < 8 && (abs(y4 - p4) > 0.003 || abs(y1 - p1) > 0.003);
  );
  s1 = 2 * y1 - s1;  s2 = 2 * y2 - s2;  s3 = 2 * y3 - s3;  s4 = 2 * y4 - s4;
  !(abs(y1) + abs(y4) < 1000000) ? ( y1 = y2 = y3 = y4 = s1 = s2 = s3 = s4 = o1 = o2 = o3 = o4 = 0; );
  y4;
);
function ms_step(v, g, k, lo, hi, bp) instance(y1, y2, s1, s2, o1, o2) local(v2, v3, z, w, dw, az, i, df, t1, t2, d1, d2, r1, r2, ja, jb, jc, jd, de, e1, e2, n) (
  e1 = y1;  y1 += y1 - o1;  o1 = e1;  e1 = y2;  y2 += y2 - o2;  o2 = e1;
  n = 0;
  while (
    v3 = y2 + hi * v;  z = k * v3;
    az = abs(z) * 128;  i = min(floor(az), 4095);
    dw = MST[i + 1] - MST[i];  w = MST[i] + dw * (az - i);
    z < 0 ? w = -w;
    df = k * (1 + dw * 128);
    v2 = y1 + z + w + bp * v;
    t1 = ml_th(0.4122 * (lo * v - v2));  d1 = 1 - t1 * t1;
    t2 = ml_th(0.4122 * (v2 - v3));  d2 = 1 - t2 * t2;
    r1 = y1 - s1 - g * t1 / 0.4122;  r2 = y2 - s2 - g * t2 / 0.4122;
    ja = 1 + g * d1;  jb = g * d1 * df;  jc = -g * d2;  jd = 1 - g * d2 * (df - 1);
    de = 1 / (ja * jd - jb * jc);
    e1 = (r1 * jd - r2 * jb) * de;  e2 = (r2 * ja - r1 * jc) * de;
    y1 -= e1;  y2 -= e2;
    n += 1;
    n < 8 && (abs(e1) > 0.003 || abs(e2) > 0.003);
  );
  s1 = 2 * y1 - s1;  s2 = 2 * y2 - s2;
  !(abs(y1) + abs(y2) < 1000000) ? ( y1 = y2 = s1 = s2 = o1 = o2 = 0; );
  y2 + hi * v;
);]], sampler = [[
// a sample in memory. h: 0 frames, 1 channels, 2 its rate, 3 how many rates there are (its own, half, a quarter ..: a high
// note plays from those, so nothing folds back), 4.. where each one starts, 14.. its length, 24: the file is longer
function sm_half(x) ( x == 0 ? 0.5 : sin($pi * x * 0.5) / ($pi * x) * (0.42 + 0.5 * cos($pi * x / 33) + 0.08 * cos(2 * $pi * x / 33)); );
function sm_load(h, name) local(f, ch, fsr, nc, n, mx) (
  memset(h, 0, 32);  h[1] = 1;  h[2] = srate;  f = strlen(name) > 0 ? file_open(name) : -1;
  f > 0 ? (
    ch = fsr = 0;  file_riff(f, ch, fsr);  n = ch > 0 && fsr > 0 ? floor(file_avail(f) / ch) : 0;
    n > 0 ? (
      nc = min(ch, 2);  mx = floor(min(fsr * SMAX, (__memtop() - stop - 200000) / (2 * nc) - 128));
      n > mx ? ( n = mx;  h[24] = 1; );
      h[0] = n;  h[1] = nc;  h[2] = fsr;  h[3] = 1;  h[4] = stop + 4 * nc;  h[14] = n;  h[29] = f;  h[30] = ch;
      memset(stop, 0, 4 * nc);  memset(h[4] + n * nc, 0, 4 * nc);  stop += (n + 8) * nc;
      // (room for the half rates; sm_mip makes them)
      n >= 128 ? ( h[25] = 1;  h[27] = stop + 4 * nc;  stop += (n + 80) * nc; );
    ) : file_close(f);
  );
);
// reads on until frame `to` is there (h[28]: how many are)
function sm_more(h, to) local(n, ch, nc, k, got, s, d) (
  n = h[0];  nc = h[1];  ch = h[30];  to = min(to, n);
  while (h[29] > 0 && h[28] < to) (
    k = min(n - h[28], 16384);  d = h[4] + h[28] * nc;
    nc == ch ? got = floor(file_mem(h[29], d, k * nc) / nc) : ( s = __memtop() - 16384 * ch;  got = floor(file_mem(h[29], s, k * ch) / ch);  loop(got, d[0] = s[0];  d[1] = s[1];  d += 2;  s += ch); );
    h[28] += got;
    got < k ? ( h[0] = h[14] = h[28];  memset(h[4] + h[28] * nc, 0, 4 * nc); );
    got < k || h[28] >= n ? ( file_close(h[29]);  h[29] = 0; );
  );
);
// the next `cnt` frames of the half rates (h[25] which one, h[26] how far, h[27] where it goes); done: h[25] = 0
function sm_mip(h, cnt) local(b, d, s, a, k, c, x, y, i, dn, sn, nc) (
  nc = h[1];  b = h[3 + h[25] ];  sn = h[13 + h[25] ];  dn = floor((sn + 1) / 2);  i = h[26];  d = h[27];
  i == 0 ? memset(d - 4 * nc, 0, 4 * nc);
  loop(min(cnt, dn - i),
    c = 0;
    loop(nc,
      s = b + i * 2 * nc + c;  x = i * 2;
      x >= 32 && x + 32 < sn ? (
        d[i * nc + c] = s[0] * 0.5 + (s[nc] + s[-nc]) * SHC[0] + (s[3 * nc] + s[-3 * nc]) * SHC[1] + (s[5 * nc] + s[-5 * nc]) * SHC[2] + (s[7 * nc] + s[-7 * nc]) * SHC[3] + (s[9 * nc] + s[-9 * nc]) * SHC[4] + (s[11 * nc] + s[-11 * nc]) * SHC[5]
          + (s[13 * nc] + s[-13 * nc]) * SHC[6] + (s[15 * nc] + s[-15 * nc]) * SHC[7] + (s[17 * nc] + s[-17 * nc]) * SHC[8] + (s[19 * nc] + s[-19 * nc]) * SHC[9] + (s[21 * nc] + s[-21 * nc]) * SHC[10] + (s[23 * nc] + s[-23 * nc]) * SHC[11]
          + (s[25 * nc] + s[-25 * nc]) * SHC[12] + (s[27 * nc] + s[-27 * nc]) * SHC[13] + (s[29 * nc] + s[-29 * nc]) * SHC[14] + (s[31 * nc] + s[-31 * nc]) * SHC[15];
      ) : (
        a = s[0] * 0.5;  k = 0;  loop(16, y = 2 * k + 1;  a += ((x + y < sn ? s[y * nc] : 0) + (x - y >= 0 ? s[-y * nc] : 0)) * SHC[k];  k += 1);  d[i * nc + c] = a;
      );
      c += 1;
    );
    i += 1;
  );
  h[26] = i;
  i >= dn ? (
    memset(d + dn * nc, 0, 4 * nc);  h[4 + h[25] ] = d;  h[14 + h[25] ] = dn;  h[3] = h[25] + 1;
    h[25] = h[25] < 6 && dn >= 128 ? h[25] + 1 : 0;  h[26] = 0;  h[27] = d + (dn + 8) * nc;
  );
);
// channel c at place x (frames), from rate lv; silence outside the sample
function sm_rd(h, c, x, lv) local(p, f, q, n, a, b, s) (
  lv > 0 ? x /= 1 << lv;  p = floor(x);  f = x - p;  h[29] > 0 && p + 3 > h[28] ? sm_more(h, p + 8192);
  p < -2 || p > h[14 + lv] ? 0 : (
    n = h[1];  q = h[4 + lv] + p * n + c;  a = f * f;  b = a * f;
    0.5 * (q[-n] * (2 * a - b - f) + q[0] * (3 * b - 5 * a + 2) + q[n] * (4 * a - 3 * b + f) + q[2 * n] * (b - a));
  );
);
// the frame before or after the seam of a loop: round (md 1) or back (md 2)
function sm_at(h, c, k, a, e, md) ( k >= e ? k = md > 1 ? 2 * e - 2 - k : k - e + a : k < a ? k = md > 1 ? 2 * a - k : k + e - a;  h[29] > 0 && k >= h[28] ? sm_more(h, k + 8192);  (h[4] + min(max(k, 0), h[0] - 1) * h[1] + c)[0]; );
// c: 0 left, 1 right, 2 both together. lp: 0 not looping (yet), else the kind of loop a .. e with xf frames of crossfade
function sm_one(h, c, x, lv, lp, was, a, e, xf) local(p, f, m, b, w) (
  !lp ? sm_rd(h, c, x, lv) : xf > 0 ? ( w = x > e - xf ? (x - e + xf) / xf : 0;  w > 0 ? sm_rd(h, c, x, lv) * (1 - w) + sm_rd(h, c, x - e + a, lv) * w : sm_rd(h, c, x, lv); )
  : ( m = 2 << lv;  x > e - m || (was && x < a + m) ? (
      p = floor(x);  f = x - p;  m = f * f;  b = m * f;
      0.5 * (sm_at(h, c, p - 1, was ? a : -1000000, e, lp) * (2 * m - b - f) + sm_at(h, c, p, a, e, lp) * (3 * b - 5 * m + 2) + sm_at(h, c, p + 1, a, e, lp) * (4 * m - 3 * b + f) + sm_at(h, c, p + 2, a, e, lp) * (b - m));
    ) : sm_rd(h, c, x, lv); );
);
function sm_get(h, c, x, lv, lp, was, a, e, xf) ( h[0] < 1 ? 0 : h[1] < 2 ? sm_one(h, 0, x, lv, lp, was, a, e, xf) : c < 2 ? sm_one(h, c, x, lv, lp, was, a, e, xf) : 0.5 * (sm_one(h, 0, x, lv, lp, was, a, e, xf) + sm_one(h, 1, x, lv, lp, was, a, e, xf)); );]] }
Gen.SMAX = 60 -- seconds of a sample that are read

local FRAME = { "vc_pitch", "vc_gate", "vc_vel", "vc_note", "vc_on", "vc_age", "vc_key" }

-- opt.mem: the voices' states in memory instead of in own variables (only to compare the speed)
function Gen.build(p, opt)
  opt = opt or {}
  Gen.slots(p)
  local z = analyse(p)
  local FX = p.fx and true or false -- an effect: every module runs once for left and once for right
  local NV, OS = FX and 2 or p.poly or 8, p.os or 1
  local NOTES = takes(p)
  local anyv = false for _, v in pairs(z.V) do anyv = anyv or v end
  local vst, vix, gst, gix, bufs, memtop = {}, {}, {}, {}, {}, 0
  local function vs(n) if not vix[n] then vst[#vst + 1] = n vix[n] = #vst - 1 end return opt.mem and ("v[%d]"):format(vix[n]) or n end
  local function gs(n) if not gix[n] then gst[#gst + 1] = n gix[n] = #gst - 1 end return n end
  for _, n in ipairs(FRAME) do vs(n) end
  if NOTES then for _, n in ipairs { "pitch", "gate", "vel", "note", "re" } do gs("s_n_" .. n) end end
  local acc, accl, lib, ports, files, filen = {}, {}, {}, {}, {}, {}
  local inames = {} -- the text in the file and, for the hand-over, whose state it is
  local parts = { pre = {}, voice = {}, post = {}, tick = {}, knobs = {}, smooth = {}, check = {}, sl = {}, holds = {}, block = {} }

  local function kv(id, key) return ("k_%s_%s"):format(id, (key:gsub("%W", "_"))) end
  local lasts, watch = {}, {} -- outputs of which the newest note's value is kept, and moved knobs the window can look at
  for _, m in ipairs(p.mods) do for _, k in ipairs(Gen.knobs(p, m)) do
    local n, var = m.s[k[1]], gs(kv(m.id, k[1]))
    local def = m.k[k[1]] or k[3]
    parts.sl[n] = ("slider%d:p%d=%.10g<%.10g,%.10g,%.10g%s>%s: %s"):format(n, n, def, k[4], k[5], k[6], k[7] or "", m.id, k[2])
    if not k.out then -- (an output: the plug-in turns it itself)
    parts.smooth[#parts.smooth + 1] = ("%s += (p%d - %s) * ksm;"):format(var, n, var)
    parts.check[#parts.check + 1] = ("fresh ? ( %s = p%d ) : abs(p%d - %s) > %.9f ? ( moving = 1 ) : ( %s = p%d );"):format(var, n, n, var, (k[5] - k[4]) * .00002, var, n) end
  end end

  for _, id in ipairs(z.order) do
    local m, d = z.M[id], mdef(z.M[id])
    local isv = z.V[id]
    local set = setof(m)
    local ngate = NOTES and set.fxn == "on" -- (the notes come in at gate, beside a cable there)
    local function name(s, right) return s[1] .. "_" .. s[2] .. (right and z.st(s[1], s[2]) and "__r" or "") end
    local function inp(i, right)
      local l = z.src[id][i] if ngate and i == "gate" and not right and not l then return "s_n_gate" end if not l then return "0" end
      local t = {}
      for _, s in ipairs(l) do
        local n = name(s, right)
        if isv then t[#t + 1] = z.V[s[1]] and vs(n) or gs("s_" .. n)
        elseif z.V[s[1]] then if not acc[n] then acc[n] = true accl[#accl + 1] = n gs("d_" .. n) vs(n) end t[#t + 1] = "a_" .. n
        else t[#t + 1] = gs("s_" .. n) end
      end
      if ngate and i == "gate" then return "max(s_n_gate, " .. table.concat(t, " + ") .. ")" end
      return #t == 1 and t[1] or "(" .. table.concat(t, " + ") .. ")"
    end
    local links, moved = Gen.links(p, m), {} for _, q in ipairs(links) do moved[q.k[1]] = moved[q.k[1]] or {} table.insert(moved[q.k[1]], q) end
    -- what a cable brings to a knob. Of notes, for a module that exists once: the newest one
    local function atknob(q, right)
      local n = name({ q.a, q.ao }, right) if not z.V[q.a] then return gs("s_" .. n) end if isv then return vs(n) end
      vs(n) lasts[n] = true return gs("s_" .. n .. "_last")
    end
    if d.lib then lib[d.lib] = true end
    local fh if d.file then local f = set[d.file] or "" if not filen[f] then files[#files + 1] = f filen[f] = "FH" .. #files end fh = filen[f] end -- (one file, read once)
    for _, right in ipairs(z.ST[id] and { false, true } or { false }) do
      local R = right and "__r" or ""
      local c = { id = id, set = set, fx = FX, voice = isv, right = right, two = z.ST[id], has = function(i) return z.src[id][i] ~= nil or ngate and i == "gate" end, moved = function(k) return moved[k] ~= nil end,
        st = function(i) for _, s in ipairs(z.src[id][i] or {}) do if z.st(s[1], s[2]) then return true end end return false end,
        audio = function(i) for _, s in ipairs(z.src[id][i] or {}) do if z.A[s[1]] and not (mdef(z.M[s[1]]).slow or {})[s[2]] then return true end end return false end }
      local base
      if d.mem then
        local b0, wn = "BUF" .. #bufs, id .. "_w" .. R
        if isv then base = ("(%s + %s * %d)"):format(b0, vs("vc_key"), d.mem) vs(wn)
          for i = 0, NV - 1 do bufs[#bufs + 1] = { "BUF" .. #bufs, d.mem, id, i .. R, ("v%d.%s"):format(i, wn), wn, i } end
        else base = b0 bufs[#bufs + 1] = { base, d.mem, id, "0" .. R, gs("s_" .. wn), "s_" .. wn, 0 } end
      end
      local function own(x, r2) if NOTES and (x == "vc_pitch" or x == "vc_gate" or x == "vc_vel" or x == "vc_note") then return "s_n_" .. x:sub(4) end if x:sub(1, 3) == "vc_" then return vs(x) end return isv and vs(id .. "_" .. x .. r2) or gs("s_" .. id .. "_" .. x .. r2) end
      local function sub(t, all) -- all: once for all notes (@block, ticks), so the knobs as they are set
        return (t:gsub("%f[%w]([SGHIKMLONCPF]):(%a[%w_]*)", function(a, x)
          if a == "S" then return own(x, R) end
          if a == "L" then return own(x, "") end
          if a == "H" then return gs("s_" .. id .. "_" .. x) end
          if a == "G" then if #links > 0 and not all then return own("gv_" .. x, R) end return "g_" .. id .. "_" .. x end
          if a == "P" then return "p" .. m.s[x] end
          if a == "K" then if moved[x] and not all then return own("kv_" .. x, R) end return "k_" .. id .. "_" .. x end
          if a == "C" then return FX and isv and "(" .. vs("vc_key") .. ")" or right and "1" or "0" end
          if a == "M" then return x == "len" and tostring(d.mem) or base end
          if a == "F" then return fh end
          if a == "O" then return inp(x, not right) end
          if a == "N" then -- a part with states of its own (a function's instance)
            local n = (isv and "" or "s_") .. id .. "_" .. x .. R for _, k in ipairs(d.nest[x]) do if isv then vs(n .. "." .. k) else gs(n .. "." .. k) end end return n end
          return inp(x, right)
        end))
      end
      local tick = type(d.tick) == "function" and d.tick(c) or d.tick
      local blk = d.block if type(blk) == "function" then blk = blk(c) end
      if tick and not right and (#links == 0 or blk) then table.insert(parts.tick, "// " .. id .. "\n" .. sub(tick, true)) end
      local code = d.code(c)
      -- moved knobs: their value, and what follows from it, for this note alone; every 8 samples, or all when sound moves them
      if #links > 0 and (code:find "%f[%w]G:" or code:find "%f[%w]K:") then
        local o, fast = {}, d.mem ~= nil
        for _, k in ipairs(d.knobs) do local l = moved[k[1]] if l then
          local x, lo, w, mid = k[1], k[4], k[5] - k[4], k[7] and tonumber(k[7]:match(":log=(.+)"))
          local b = mid and ((k[5] - mid) / (mid - lo)) ^ 2 if b and math.abs(b - 1) < 1e-9 then b = nil end
          local base, n = ("(K:%s - %.12g) / %.12g"):format(x, lo, w), ("g_%s_n_%s"):format(id, x)
          if not right then parts.tick[#parts.tick + 1] = ("%s = %s;"):format(n, sub(b and ("log(1 + %s * %.14g) / %.14g"):format(base, b - 1, math.log(b)) or base, true)) end
          local t = { n } for _, q in ipairs(l) do t[#t + 1] = atknob(q, right) .. " * " .. kv(id, q.key) if z.A[q.a] and not (mdef(z.M[q.a]).slow or {})[q.ao] then fast = true end end
          o[#o + 1] = "t1 = min(max(" .. table.concat(t, " + ") .. ", 0), 1);"
          if not right then local g = gs(("s_%s_kw_%s"):format(id, x)) o[#o + 1] = (isv and vs("vc_key") .. " == lastv ? " or "") .. g .. " = t1;" watch[#watch + 1] = ("gmem[%d] = %s;"):format(80000 + m.s[x], g) end
          o[#o + 1] = sub("K:" .. x) .. " = " .. (b and ("%.12g + (exp(t1 * %.14g) - 1) * %.14g;"):format(lo, math.log(b), w / (b - 1)) or ("%.12g + t1 * %.12g;"):format(lo, w))
        end end
        local ok = own("kset", R)
        code = (fast and "( " or "tf || " .. ok .. " == 0 ? ( ") .. ok .. " = 1;\n" .. table.concat(o, "\n") .. "\n" .. (tick or "") .. "\n);\n" .. code
      end
      table.insert(parts[isv and "voice" or z.post[id] and "post" or "pre"], ("// %s = %s v%d%s\n%s"):format(id, d.name, m.v, right and ", right" or "", sub(code)))
      if blk and not right then parts.block[#parts.block + 1] = sub(blk, true) end
      local hold = d.holds if type(hold) == "function" then hold = hold(set) end
      if hold and isv and not right then parts.holds[#parts.holds + 1] = sub(hold) end
    end
    -- what the window can look at (scope)
    for _, x in ipairs(d.outs) do ports[#ports + 1] = { id .. "." .. x, isv, isv and vs(id .. "_" .. x) or gs("s_" .. id .. "_" .. x), z.st(id, x) and (isv and vs(id .. "_" .. x .. "__r") or gs("s_" .. id .. "_" .. x .. "__r")) } end
  end

  if #watch > 0 then parts.block[#parts.block + 1] = "gmem[44] > 0 ? ( hpl = get_host_placement(hpos, hfl);  hpl == gmem[40] && hpos == gmem[41] ? ( gmem[45] += 1;  " .. table.concat(watch, "  ") .. " ); );" end

  -- the note an effect hears, for the window that looks at it (46: 0 or the note + 1, 47: how many came); 48: let go of all
  if NOTES then parts.block[#parts.block + 1] = "gmem[44] > 0 ? ( hpl = get_host_placement(hpos, hfl);  hpl == gmem[40] && hpos == gmem[41] ? ( gmem[48] > 0 ? ( gmem[48] = 0;  alloff(1); );  gmem[46] = s_n_gate > 0.5 || s_n_re ? s_n_note + 1 : 0;  gmem[47] = ncame; ); );" end
  local o = {}
  local function w(...) o[#o + 1] = (...) end
  local json = enc(p)
  w("desc:TK Grid: " .. (p.name or "patch"):gsub("[%c]", " "))
  w("//tags: synthesis")
  w("// Made by TK Grid. The patch, from which this file can be made again:")
  w("//PATCH " .. json)
  for n = 1, Gen.SLOTS do w(parts.sl[n] or ("slider%d:p%d=0<0,1,0.001>-"):format(n, n)) end
  local input = FX or not anyv -- audio goes in
  w(input and "in_pin:L\nin_pin:R" or "in_pin:none")
  w("out_pin:L\nout_pin:R\noptions:no_meter gmem=TKGrid" .. (#files > 0 and " maxmem=64000000" or "") .. "\n")
  w("@init")
  w("ext_noinit = 1;")
  w('strcpy(#patch, "");')
  for i = 1, #json, 180 do
    w('strcat(#patch, "' .. json:sub(i, i + 179):gsub(BS .. BS, BS .. BS):gsub('"', BS .. '"') .. '");')
  end
  w(("HASH = @HASH@;  NV = %d;  SR = srate * %d;"):format(NV, OS))
  local top = 16
  local function area(n, len) w(("%s = %d;"):format(n, top)) top = top + len end
  area("EV", 4096) area("VON", 64) area("VNO", 64) area("VGA", 64) area("VAG", 64) area("VKE", 64) area("VKY", 64)
  if opt.mem then area("VS", NV * 512) end
  if lib.models then area("MST", 4100) end
  for _, b in ipairs(bufs) do area(b[1], b[2]) end
  if NOTES then area("HN", 160) area("HK", 128) end
  if #files > 0 then area("SHC", 16) for i in ipairs(files) do area("FH" .. i, 32) end w(("stop = %d;  SMAX = %d;"):format(top, Gen.SMAX)) end
  w("fresh = 1;  tkd = 1;  tk = 0;  moving = 0;  age = 0;  bend = wheel = touch = 0;  lastv = 0;  scp = 0;  scw = 0;  sus = 0;  ne = ei = sp = 0;  nx = 1000000000;")
  w("ksm = 1 - exp(-1 / (0.005 * SR));  dcf = exp(-1 / (0.0015 * SR));  jl = jr = 0;  jf = exp(-1 / (0.002 * srate));  hreq = 0;  lol = lor = 0;  stby = guest = gone = off = hcp = tok = 0;")
  w("memset(VON, 0, 384);")
  -- states back to nothing
  local zero = {}
  for _, n in ipairs(gst) do if n:sub(1, 2) ~= "k_" then zero[#zero + 1] = n end end
  w("function gzero() (\n  " .. (#zero > 0 and table.concat(zero, " = ") .. " = 0;" or "0;"))
  for _, b in ipairs(bufs) do w(("  memset(%s, 0, %d);"):format(b[1], b[2])) end
  w(");\ngzero();")
  for _, l in ipairs { "models", "sampler" } do if lib[l] then w(LIB_TEXT[l]) end end
  for i, f in ipairs(files) do w(('sm_load(FH%d, "%s");'):format(i, (f:gsub('[' .. BS .. BS .. '"]', BS .. BS .. "%0")))) end
  if #files > 0 then
    w("i = a = 0;  loop(16, SHC[i] = sm_half(2 * i + 1);  a += SHC[i];  i += 1);  i = 0;  loop(16, SHC[i] *= 0.25 / a;  i += 1);")
    w("function sm_mips(cnt) (") for i in ipairs(files) do w(("FH%d[29] > 0 ? sm_more(FH%d, FH%d[28] + cnt * 4) : FH%d[25] ? sm_mip(FH%d, cnt);"):format(i, i, i, i, i)) end w(");")
    -- taking over from another file: only what the notes need at once (sm_rd), the rest follows bit by bit in @block
    w("!(gmem[12] > 0 && gmem[18] == HASH) ? loop(200, sm_mips(500000));")
  end
  w("function ticks() (\n" .. table.concat(parts.tick, "\n") .. "\n);")
  w("function smooth() (\n" .. table.concat(parts.smooth, "\n") .. "\n);")
  w("function check() (\nmoving = 0;\n" .. table.concat(parts.check, "\n") .. "\n);")
  w("function pre() local(t1, t2, t3, t4, t5, t6, t7, t8, t9) (\n" .. (#parts.pre > 0 and table.concat(parts.pre, "\n") or "0;") .. "\n);")
  w("function post() local(t1, t2, t3, t4, t5, t6, t7, t8, t9) (\n" .. (#parts.post > 0 and table.concat(parts.post, "\n") or "0;") .. "\n);")
  local ilist, iseen = {}, {} for _, n in ipairs(vst) do local b = n:match("^[^.]+") if not iseen[b] then iseen[b] = true ilist[#ilist + 1] = b end end
  ilist = table.concat(ilist, ", ")
  local head = opt.mem and "(v) local(" or "() instance(" .. ilist .. ") local("
  local V = function(n) return vs(n) end
  if anyv then
    local adds, off = {}, {}
    for _, n in ipairs(accl) do adds[#adds + 1] = ("a_%s += %s;"):format(n, V(n)) off[#off + 1] = ("d_%s += %s;"):format(n, V(n)) end
    local ln = {} for n in pairs(lasts) do ln[#ln + 1] = n end table.sort(ln)
    for _, n in ipairs(ln) do adds[#adds + 1] = ("%s == lastv ? s_%s_last = %s;"):format(V "vc_key", n, V(n)) end
    w("function voice" .. head .. "t1, t2, t3, t4, t5, t6, t7, t8, t9) (\n" .. table.concat(parts.voice, "\n"))
    w(table.concat(adds, "  "))
    -- the end of a voice: the last value fades in 1.5 ms (the d_ sums), so nothing clicks
    if FX then w(");") else w(("tf && %s < 0.5%s ? ( %s = 0;  VON[%s] = 0;  %s );\n);"):format(V "vc_gate",
      #parts.holds > 0 and " && !(" .. table.concat(parts.holds, " || ") .. ")" or "", V "vc_on", V "vc_key", table.concat(off, "  "))) end
    local fh = opt.mem and "(v, i, note, vel, ag) local(j) (" or "(i, note, vel, ag) instance(" .. ilist .. ") ("
    w("function vstart" .. fh .. ("\n%s ? ( 0;  %s );"):format(V "vc_on", table.concat(off, "  ")))
    if opt.mem then w(("j = 0;  loop(%d, v[j] = 0;  j += 1);"):format(#vst)) else w(table.concat(vst, " = ") .. " = 0;") end
    w(("%s = (note - 60) / 12;  %s = 1;  %s = vel;  %s = note;  %s = 1;  %s = ag;  %s = i;\n);"):format(V "vc_pitch", V "vc_gate", V "vc_vel", V "vc_note", V "vc_on", V "vc_age", V "vc_key"))
    local function each(f) local t = {} for i = 0, NV - 1 do t[#t + 1] = f(i) end return table.concat(t, "\n") end
    if opt.mem then
      w("function voices() local(i) ( i = 0;  loop(NV, VON[i] ? voice(VS + i * 512);  i += 1); );")
      w("function von(i, note, vel) ( age += 1;  VON[i] = 1;  VNO[i] = note;  VGA[i] = 1;  VAG[i] = age;  VKY[i] = 1;  vstart(VS + i * 512, i, note, vel, age); );")
      w(("function voff(i) ( VGA[i] = 0;  (VS + i * 512)[%d] = 0; );"):format(vix.vc_gate))
      w("function vkill(i) ( VON[i] = 0; );")
    else
      w("function voices() (\n" .. each(function(i) return ("v%d.vc_on ? v%d.voice();"):format(i, i) end) .. "\n);")
      w("function von(i, note, vel) (\nage += 1;  VON[i] = 1;  VNO[i] = note;  VGA[i] = 1;  VAG[i] = age;  VKY[i] = 1;\n" .. each(function(i) return ("i == %d ? v%d.vstart(i, note, vel, age);"):format(i, i) end) .. "\n);")
      w("function voff(i) (\nVGA[i] = 0;\n" .. each(function(i) return ("i == %d ? v%d.vc_gate = 0;"):format(i, i) end) .. "\n);")
      w("function vkill(i) (\nVON[i] = 0;\n" .. each(function(i) return ("i == %d ? v%d.vc_on = 0;"):format(i, i) end) .. "\n);")
      -- the hand-over: the states out (old file) and in (new file), see grid_link.lua
      local gd, gl, vd, vl = {}, {}, {}, {}
      for i, n in ipairs(vst) do vd[i] = ("gmem[a + %d] = %s;"):format(i - 1, n) vl[i] = ("j = gmem[49000 + %d];  j >= 0 ? %s = gmem[a + j];"):format(i - 1, n) end
      w("function vdump(a) instance(" .. ilist .. ") (\n" .. table.concat(vd, "\n") .. "\n);")
      w("function vload(a) instance(" .. ilist .. ") local(j) (\n" .. table.concat(vl, "\n") .. "\n);")
    end
    if FX then w("function fstart() ( v0.vstart(0, 60, 1, 0);  v1.vstart(1, 60, 1, 1); );\nfstart();") end
    -- MIDI: a free voice, else the oldest let go, else the oldest
    if not FX then w([[
function noteon(n, vel) local(i, b, s, x) (
  i = 0;  loop(NV, VON[i] && VKY[i] && VNO[i] == n ? ( VKY[i] = 0;  voff(i); );  i += 1);
  b = -1;  s = 1000000000000;  i = 0;
  loop(NV,
    x = !VON[i] ? VAG[i] - 1000000000 : !VGA[i] ? VAG[i] - 500000000 : VAG[i];
    x < s ? ( s = x;  b = i; );
    i += 1;
  );
  von(b, n, vel);  lastv = b;
);
function noteoff(n) local(i) ( i = 0;  loop(NV, VON[i] && VKY[i] && VNO[i] == n ? ( VKY[i] = 0;  sus ? 0 : voff(i); );  i += 1); );
function alloff(all) local(i) ( i = 0;  loop(NV, VON[i] && (all || !VKY[i]) ? ( VKY[i] = 0;  voff(i); );  i += 1); );]]) end
    -- an effect: the last note counts; let go, the one still held before it comes back (without a new start). HN: the held
    -- notes in order, HK: 1 key down, 2 held by the pedal. A new note while one sounds: gate is 0 for one sample
    if NOTES then w([[
nn = ncame = 0;
function hrem(n) local(i, j) ( i = j = 0;  loop(nn, HN[i] != n ? ( HN[j] = HN[i];  j += 1; );  i += 1);  nn = j;  HK[n] = 0; );
function htop() ( nn > 0 ? ( s_n_note = HN[nn - 1];  s_n_pitch = (s_n_note - 60) / 12; ) : ( s_n_gate = s_n_re = 0; ); );
function noteon(n, vel) ( ncame += 1;  hrem(n);  HN[nn] = n;  nn += 1;  HK[n] = 1;  htop();  s_n_vel = vel;  s_n_gate > 0.5 ? ( s_n_gate = 0;  s_n_re = 1; ) : s_n_re == 0 ? s_n_gate = 1; );
function noteoff(n) ( HK[n] == 1 ? ( sus ? HK[n] = 2 : ( hrem(n);  htop(); ); ); );
function alloff(all) local(i) ( i = 0;  loop(128, HK[i] && (all || HK[i] == 2) ? hrem(i);  i += 1);  htop(); );]]) end
    if not FX or NOTES then w([[
function midi() local(st, a, b) (
  while (ei < ne && EV[ei * 2] <= sp) (
    st = EV[ei * 2 + 1];  b = floor(st / 65536);  a = floor(st / 256) & 255;  st = st & 0xF0;  ei += 1;
    st == 0x90 && b > 0 ? noteon(a, b / 127)
    : st == 0x80 || st == 0x90 ? noteoff(a)
    : st == 0xE0 ? ( bend = ((b * 128 + a) - 8192) / 8192 * 2 / 12; )
    : st == 0xD0 ? ( touch = a / 127; )
    : st == 0xB0 ? (
      a == 1 ? ( wheel = b / 127; ) : a == 64 ? ( sus = b >= 64;  !sus ? alloff(0); ) : a == 123 || a == 120 ? alloff(1);
    );
  );
  nx = ei < ne ? EV[ei * 2] : 1000000000;
);]]) end
  end
  if not opt.mem then
    local gd, gl = {}, {}
    for i, n in ipairs(gst) do gd[i] = ("gmem[a + %d] = %s;"):format(i - 1, n) gl[i] = ("j = gmem[48000 + %d];  j >= 0 ? %s = gmem[a + j];"):format(i - 1, n) end
    w("function gdump(a) (\n" .. table.concat(gd, "\n") .. "\n);")
    w("function gload(a) local(j) (\n" .. table.concat(gl, "\n") .. "\n);")
    local t = {} for i = 0, anyv and NV - 1 or -1 do t[#t + 1] = ("v%d.vdump(50000 + 1000 + %d * %d);"):format(i, i, #vst) end
    -- a delay line goes piece by piece, with the newest block kept up to date, so no block has to do it all
    local maxb = 0 for _, b in ipairs(bufs) do maxb = math.max(maxb, b[2]) end
    local cp, cn = {}, {}
    for i, b in ipairs(bufs) do if i <= Gen.MAXBUF then local g = 1000000 + (i - 1) * 200000
      cp[#cp + 1] = ("i = hcp;  loop(min(16384, max(%d - hcp, 0)), gmem[%d + i] = %s[i];  i += 1);"):format(b[2], g, b[1])
      cp[#cp + 1] = ("i = %s;  loop(min(sp * %d, %d), i -= 1;  i < 0 ? i += %d;  gmem[%d + i] = %s[i]);"):format(b[5], OS, b[2], b[2], g, b[1])
      cn[#cn + 1] = ("j = gmem[47000 + %d];  j >= 0 ? ( j = 1000000 + j * 200000;  i = hp;  loop(min(16384, max(min(gmem[26], %d) - hp, 0)), %s[i] = gmem[j + i];  i += 1);  i = gmem[gmem[46000 + %d]];  loop(min(samplesblock * gmem[15] + 4096, %d), i -= 1;  i < 0 ? i += %d;  %s[i] = gmem[j + i]); );"):format(i - 1, b[2], b[1], i - 1, b[2], b[2], b[1])
    end end
    w("function hdump() local(i) (\n" .. table.concat(cp, "\n") .. ("\nhcp = min(hcp + 16384, %d);  gmem[26] = hcp;"):format(maxb) .. "\ngmem[20] = age;  gmem[21] = bend;  gmem[22] = sus;  gmem[36] = wheel;  gmem[37] = touch;  gmem[38] = lastv;  gmem[23] = lol;  gmem[24] = lor;  gmem[25] = tk;  gdump(50000);\n" .. table.concat(t, "\n") .. "\ngmem[13] = gmem[12];\ngmem[28] == gmem[12] ? ( gone = 1;  gmem[29] = gmem[12]; );\n);")
    w("function hbuf() local(i, j) (\n" .. table.concat(cn, "\n") .. "\nhp = min(hp + 16384, gmem[26]);  hp >= gmem[33] ? gmem[27] = tok;\n);")
    local po, pi = {}, {} for n = 1, Gen.SLOTS do if parts.sl[n] then po[#po + 1] = ("gmem[%d] = p%d;"):format(400 + n, n) pi[#pi + 1] = ("gmem[%d] ? p%d = gmem[%d];"):format(500 + n, n, 400 + n) end end
    w("function pout() (\n" .. table.concat(po, "\n") .. "\n0; );\nfunction pin() (\n" .. table.concat(pi, "\n") .. "\n0; );")
    t = {} for i = 0, anyv and NV - 1 or -1 do t[#t + 1] = ("%d < gmem[17] ? ( v%d.vload(51000 + %d * gmem[16]);  v%d.vc_key = %d;  VON[%d] = v%d.vc_on;  VNO[%d] = v%d.vc_note;  VGA[%d] = VKY[%d] = v%d.vc_gate;  VAG[%d] = v%d.vc_age; );"):format(i, i, i, i, i, i, i, i, i, i, i, i, i, i) end
    w("function hload() local(i, j) (\ngload(50000);\n" .. table.concat(t, "\n") .. "\nage = gmem[20];  bend = gmem[21];  sus = gmem[22];  wheel = gmem[36];  touch = gmem[37];  lastv = gmem[38];  tk = gmem[25];  jgo = 1;  ticks();  gmem[30] = tok;  gmem[19] += 1;" .. (NOTES and "\ns_n_gate > 0.5 || s_n_re ? ( HN[0] = s_n_note;  HK[s_n_note] = 1;  nn = 1; );" or "") .. "\n);")
  end
  local a0 = {} for _, n in ipairs(accl) do a0[#a0 + 1] = ("a_%s = d_%s;  d_%s *= dcf;"):format(n, n, n) end
  w("function core() (\ntk -= 1;  tf = tk <= 0;\nmoving ? smooth();\ntf ? ( tk = 8;  moving || tkd ? ( ticks();  tkd = 0; ); );\n" .. table.concat(a0, "\n") .. "\nout_l = out_r = 0;\n" .. (#parts.pre > 0 and "pre();\n" or "") .. (anyv and "voices();\n" or "") .. "post();\n);")
  if OS == 2 then
    w([[
// half-band filter, eight all-pass sections (as in TK Bit Audio Filter)
function hb_a(v, c) instance(xx, yy) local(o) ( o = (v - yy) * c + xx;  xx = v;  yy = o; );
function hb_dn(p, q) instance(w1, w2, w3, w4, w5, w6, w7, w8) (
  0.5 * (w7.hb_a(w5.hb_a(w3.hb_a(w1.hb_a(q, 0.040633460924), 0.300757055992), 0.609524314896), 0.849223810392)
       + w8.hb_a(w6.hb_a(w4.hb_a(w2.hb_a(p, 0.150505129023), 0.460774504961), 0.738503841119), 0.949742783705));
);
function hb_up(v) instance(u1, u2, u3, u4, u5, u6, u7, u8, p, q) (
  p = u7.hb_a(u5.hb_a(u3.hb_a(u1.hb_a(v, 0.040633460924), 0.300757055992), 0.609524314896), 0.849223810392);
  q = u8.hb_a(u6.hb_a(u4.hb_a(u2.hb_a(v, 0.150505129023), 0.460774504961), 0.738503841119), 0.949742783705);
);]])
  end
  if not opt.mem then
    local g, v = {}, {}
    for i, q in ipairs(ports) do if q[2] then v[#v + 1] = ("scp == %d ? ( scl = %s;  scr = %s; );"):format(i, q[3], q[4] or q[3]) else g[#g + 1] = ("scp == %d ? ( scl = %s;  scr = %s; );"):format(i, q[3], q[4] or q[3]) end end
    if #v > 0 then w("function vscope() instance(" .. ilist .. ") (\nvc_on ? (\n" .. table.concat(v, "\n") .. "\n) : 0;\n);") end
    local t = {} if #v > 0 then if FX then t[1] = "v1.vscope();  i = scr;  v0.vscope();  scv ? scr = i;" else for i = 0, NV - 1 do t[#t + 1] = ("lastv == %d ? v%d.vscope();"):format(i, i) end end end
    local isv = {} for i, q in ipairs(ports) do if q[2] then isv[#isv + 1] = "scp == " .. i end end
    w("function scope() local(i) (\nsl = scr = 0;\n" .. (FX and "scv = " .. (#isv > 0 and table.concat(isv, " || ") or "0") .. ";\n" or "") .. table.concat(t, "\n") .. "\n" .. table.concat(g, "\n") .. "\ngmem[70000 + scw * 2] = scl;  gmem[70001 + scw * 2] = scr;  scw = (scw + 1) & 4095;  gmem[43] = scw;\n);")
  end
  w("\n@block") if #files > 0 then w("sm_mips(max(samplesblock * 4, 1024));") end
  if not opt.mem then w([[
// Another file takes over (grid_link.lua). The old one writes its state after every block and stops at the end of one;
// gmem[32] = 1: the old one is gone already (put in its place); 0: the new one is loaded beside it. That one waits (stby) and goes on at the next block. Until its own knobs are set it reads the old one's (guest).
fresh && !stby && gmem[12] > 0 && gmem[18] == HASH ? ( tok = gmem[12];  hp = 0;  stby = 1;  gmem[32] ? ( loop(64, hbuf());  stby = 2; ); );
hreq = 0;
gmem[12] > 0 && gmem[12] != tok ? ( hpl = get_host_placement(hpos, hfl);  hpl == gmem[10] && hpos == gmem[11] ? hreq = 1; );
hreq ? ( pout();  gmem[34] = play_position;  gmem[35] = play_state; ) : ( hcp = 0;  gone = 0; );
stby && gmem[12] != tok ? stby = 0;
stby == 2 ? ( pin();  check();  hload();  stby = fresh = 0;  guest = 1; );
stby == 1 ? ( hbuf();  gmem[29] == tok ? stby = 2; );
guest ? ( gmem[31] == tok || gmem[12] != tok ? guest = 0 : pin(); );
off = stby || gone;
scp = 0;  gmem[42] > 0 ? ( hpl = get_host_placement(hpos, hfl);  hpl == gmem[40] && hpos == gmem[41] ? scp = gmem[42]; );]]) else w("off = 0;") end
  if anyv and not FX then
    w([[
ne = ei = sp = 0;
while (midirecv(o, m1, m2, m3)) (
  !off && ne < 2000 ? ( EV[ne * 2] = o;  EV[ne * 2 + 1] = m1 + m2 * 256 + m3 * 65536;  ne += 1; );
  ]] .. (p.thru and "" or "off || ((m1 & 0xF0) != 0x90 && (m1 & 0xF0) != 0x80) ? ") .. [[midisend(o, m1, m2, m3);
);
nx = ne > 0 ? EV[0] : 1000000000;]])
  elseif NOTES then
    -- (an effect gives everything on to what comes after it)
    w([[
ne = ei = sp = 0;
while (midirecv(o, m1, m2, m3)) (
  !off && ne < 2000 ? ( EV[ne * 2] = o;  EV[ne * 2 + 1] = m1 + m2 * 256 + m3 * 65536;  ne += 1; );
  midisend(o, m1, m2, m3);
);
nx = ne > 0 ? EV[0] : 1000000000;]])
  else w("ne = ei = sp = 0;  nx = 1000000000;") end
  w("!off ? (\ncheck();\nmoving || fresh ? tkd = 1;\nfresh = 0;\n!moving && kwas ? tkd = 1;\nkwas = moving;\n" .. (#parts.block > 0 and table.concat(parts.block, "\n") .. "\n" or "") .. ");")
  w("\n@sample")
  w("!off ? (")
  if anyv and not FX then w("sp >= nx ? midi();") end
  if NOTES then w("s_n_re ? ( s_n_gate = nn > 0;  s_n_re = 0; );\nsp >= nx ? midi();") end
  w("sp += 1;")
  if OS == 2 then
    if input then w("uL.hb_up(spl0);  uR.hb_up(spl1);  in_l = uL.p;  in_r = uR.p;  core();  o1 = out_l;  o2 = out_r;  in_l = uL.q;  in_r = uR.q;  core();")
    else w("core();  o1 = out_l;  o2 = out_r;  core();") end
    w("out_l = dL.hb_dn(o1, out_l);  out_r = dR.hb_dn(o2, out_r);")
  else w((not input and "" or "in_l = spl0;  in_r = spl1;\n") .. "core();") end
  if not opt.mem then w("scp > 0 ? scope();") end
  w([[
// a patch that runs away: silence and a fresh start, never a blast
!(abs(out_l) + abs(out_r) < 1000) ? ( gzero();  ]] .. (FX and anyv and "fstart();  " or anyv and "i = 0;  loop(NV, vkill(i);  i += 1);  " or "") .. [[out_l = out_r = 0; );
out_l = min(max(out_l, -2), 2);  out_r = min(max(out_r, -2), 2);]])
  if not opt.mem then w([[
// after a hand-over the difference between the old and the new sound fades in 2 ms
jgo ? ( jgo = 0;  jl = gmem[23] - out_l;  jr = gmem[24] - out_r; );
jl != 0 || jr != 0 ? ( out_l += jl;  out_r += jr;  jl *= jf;  jr *= jf;  abs(jl) + abs(jr) < 0.000001 ? jl = jr = 0; );
lol = out_l;  lor = out_r;
hreq && sp >= samplesblock ? hdump();]]) end
  w(input and "spl0 = out_l;  spl1 = out_r;" or "spl0 += out_l;  spl1 += out_r;")
  w(");")
  w("\n@serialize\nfile_var(0, 1);\nfile_avail(0) >= 0 ? file_string(0, #loaded) : file_string(0, #patch);")
  local txt = table.concat(o, "\n") .. "\n"
  local h = hash(txt)
  txt = txt:gsub("@HASH@", tostring(tonumber(h, 16)))
  local bn = {} for i, b in ipairs(bufs) do bn[i] = ("%s|%s%d|%s|%d"):format(b[3], z.M[b[3]].type, z.M[b[3]].v, b[4], OS) end
  -- where in the dump the write place of every delay line is
  local bw, maxb = {}, 0 for i, b in ipairs(bufs) do bw[i] = z.V[b[3]] and 51000 + b[7] * #vst + vix[b[6]] or 50000 + gix[b[6]] maxb = math.max(maxb, b[2]) end
  -- whose state every number is: with the type and version in it, so a replaced module starts fresh
  local function label(list) local t = {} for i, n in ipairs(list) do local id = n:match("^[skd]_(%w+)_") or n:match("^(%w+)_") local m = z.M[id] t[i] = n .. "|" .. (m and m.type .. m.v .. (z.V[id] and "v" or "m") .. (mdef(m).mem and OS or "") or "") end return t end
  local pn = {} for i, q in ipairs(ports) do pn[q[1]] = i end
  return txt, h, { ports = pn, ST = z.ST, V = z.V, g = label(gst), v = label(vst), bufs = bn, bw = bw, maxb = maxb, os = OS, poly = anyv and NV or 0, back = z.back, order = z.order, anyv = anyv, hn = tonumber(h, 16) }
end

-- a knob's value <-> what REAPER calls the parameter's value (with :log=middle that is a place 0..1)
function Gen.raw(k, v)
  local mid = k[7] and tonumber(k[7]:match(":log=(.+)")) if not mid then return v end
  local b = ((k[5] - mid) / (mid - k[4])) ^ 2 if math.abs(b - 1) < 1e-9 then return (v - k[4]) / (k[5] - k[4]) end
  return math.log(1 + (v - k[4]) / (k[5] - k[4]) * (b - 1)) / math.log(b)
end
function Gen.val(k, x)
  local mid = k[7] and tonumber(k[7]:match(":log=(.+)")) if not mid then return x end
  local b = ((k[5] - mid) / (mid - k[4])) ^ 2 if math.abs(b - 1) < 1e-9 then return k[4] + x * (k[5] - k[4]) end
  return k[4] + (b ^ x - 1) / (b - 1) * (k[5] - k[4])
end

return Gen
end
