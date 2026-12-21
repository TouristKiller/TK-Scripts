-- @noindex
-- TK Theme Bit: the Wavetable LFO (forum, 2026-12-21): its JSFX, reading .wt and .wav wavetables, the built-in
-- ones, its picture and its browser. Loaded by TK_Theme_Bit_Devices_Panel.lua.
-- A table is kept as up to 64 waves of 256 points, in the JSFX itself (so in the project: it plays
-- without this panel and without the file). A table has a number, its key: 0 .. 99 built in, else made from its
-- path. The panel hands a table over, or asks it back for the picture, through gmem (TKBitWave).
local r = reaper
local WT = { N = 256, FR = 64, tab = {}, path = {}, dirs = {}, open = {}, q = "" }
local M, F, S, H, U, D, C, SLOT, SH, ctx, fonts
function WT.init(e)
  M, F, S, H, U, D, C, SLOT, SH, ctx, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.SLOT, e.SH, e.ctx, e.fonts
end

WT.SRC = [[
desc:TK Bit Wavetable LFO
//tags: modulation
// Written by TK_Theme_Bit_Devices_Panel.lua (TK Theme Bit). An LFO whose wave comes from a wavetable, for REAPER's
// parameter linking: Output (0..1) is the source. Position goes through the table's waves. The table is saved with the
// project. Trigger, Clock, Delay, Fade-in, Swing and Stereo are the LFO's. Audio and MIDI pass through untouched.
slider1:out=0.5<0,1,0.0001>Output
slider2:rate=1<0.02,20,0.01:log>Rate (Hz)
slider3:pos=0<0,1,0.0001>Position
slider4:phase0=0<0,1,0.01>Phase
slider5:amount=1<0,1,0.01>Amount
slider6:bipolar=1<0,1,1{Off,On}>Bipolar
slider7:blend=1<0,1,1{Off,On}>Blend
slider8:clock=0<0,19,1{Hz,kHz,Bar,1/2,1/4,1/8,1/16,1/32,1/2 dotted,1/4 dotted,1/8 dotted,1/16 dotted,1/32 dotted,1/2 triplet,1/4 triplet,1/8 triplet,1/16 triplet,1/32 triplet,Pitch,Hold}>Clock
slider9:trig=0<0,2,1{Free,Note,Sync}>Trigger
slider10:dpos=0<0,1,0.001>Delay
slider11:fpos=0<0,1,0.001>Fade-in
slider12:swing=0<-1,1,0.01>Swing
slider13:outr=0.5<0,1,0.0001>Output R
slider14:stereo=0<0,180,1>Stereo
slider15:offs=0<-1,1,0.01>Offset
slider16:want=0<0,16777215,1>-Table
slider17:have=0<0,16777215,1>-Loaded
slider18:play=0<0,1,0.0001>-Play
options:no_meter gmem=TKBitWave

@init
ext_noinit = 1;
N = 256;  NAME = 100;  TAB = 1000;
ph = 0;  since = 1000000;  lastn = 69;  wasplay = 0;
// the table every new one starts with: sine, triangle, saw, square
function basic() local(i, t, v) (
  frames = 4;  nlen = 0;  loaded = 0;  i = 0;
  loop(N,
    t = i / N;
    TAB[i] = sin(2 * $pi * t);
    v = t < 0.25 ? 4 * t : t < 0.75 ? 2 - 4 * t : 4 * t - 4;
    TAB[N + i] = v;
    TAB[2 * N + i] = 2 * t - 1;
    TAB[3 * N + i] = t < 0.5 ? 1 : -1;
    i += 1;
  );
);
born ? 0 : ( born = 1;  basic(); );
function clockf() local(c, b) (
  c = floor(clock + 0.5);
  c <= 0 ? ( csync = 0;  rate; ) : c == 1 ? ( csync = 0;  rate * 1000; ) : c == 19 ? ( csync = 0;  0; )
  : c == 18 ? ( csync = 0;  440 * 2 ^ ((lastn - 69) / 12) * rate; )
  : (
    b = c == 2 ? ts_num * 4 / max(ts_denom, 1) : c <= 7 ? 2 / 2 ^ (c - 3) : c <= 12 ? 3 / 2 ^ (c - 8) : 4 / 3 / 2 ^ (c - 13);
    csync = 1;  cbeats = b / max(rate, 0.0001);
    tempo / 60 / cbeats;
  );
);
// one wave of the table at p (cycles), between its points
function one(k, p) local(x, i, a, b) (
  x = (p - floor(p)) * N;  i = floor(x);
  a = TAB[k * N + i];  b = TAB[k * N + (i + 1 >= N ? 0 : i + 1)];
  a + (b - a) * (x - i);
);
function wave(p) local(y, k, a) (
  y = min(1, max(0, pos)) * (frames - 1);
  blend >= 0.5 ? (
    k = floor(y);
    a = one(k, p);
    y > k ? ( a += (one(k + 1, p) - a) * (y - k); );
  ) : ( a = one(floor(y + 0.5), p); );
  min(1, max(0, 0.5 + 0.5 * a));
);
function level(v) ( bipolar >= 0.5 ? 0.5 + (v - 0.5) * amount * env : v * amount * env; );

@serialize
ver = 1;
file_var(0, ver);  file_var(0, loaded);  file_var(0, frames);  file_var(0, nlen);
file_avail(0) >= 0 ? (
  loaded = floor(loaded + 0.5);  frames = min(64, max(1, floor(frames + 0.5)));  nlen = min(80, max(0, floor(nlen + 0.5)));
);
loaded > 0 ? ( file_mem(0, NAME, nlen);  file_mem(0, TAB, frames * N); )
: file_avail(0) >= 0 ? ( basic(); );

@block
// the panel hands over the table this one wants
w = floor(want + 0.5);
w != loaded ? (
  w == 0 ? ( basic(); )
  : gmem[0] == w && gmem[1] > 0 ? (
    frames = min(64, gmem[1]);  nlen = min(80, gmem[2]);
    i = 0;  loop(nlen, NAME[i] = gmem[3 + i];  i += 1);
    i = 0;  loop(frames * N, TAB[i] = gmem[100 + i];  i += 1);
    loaded = w;
  );
);
have != loaded ? ( have = loaded;  sliderchange(2 ^ 16); );
// or it asks for the table with this number (for its picture)
loaded > 0 && gmem[40000] == loaded && gmem[40001] == 0 ? (
  gmem[40002] = nlen;
  i = 0;  loop(nlen, gmem[40003 + i] = NAME[i];  i += 1);
  i = 0;  loop(frames * N, gmem[40100 + i] = TAB[i];  i += 1);
  gmem[40001] = frames;
);
gate = 0;
while (midirecv(o, m1, m2, m3)) (
  (m1 & 0xF0) == 0x90 && m3 > 0 ? ( gate = 1;  lastn = m2; );
  midisend(o, m1, m2, m3);
);
f = clockf();
dt = samplesblock / srate;
pl = play_state & 1;
began = pl && !wasplay;
wasplay = pl;
tg = floor(trig + 0.5);
again = tg == 1 ? gate : tg == 2 ? began : 0;
again ? ( ph = 0; );
again || (tg == 0 && gate) ? ( since = 0; );       // (Free: a note starts Delay and Fade-in, not the wave)
dly = 10 * dpos ^ 3;  fd = 10 * fpos ^ 3;
csync && tg == 0 && pl ? ( ph = beat_position / cbeats; )
: !again && (tg == 0 || since >= dly) ? ( ph += f * dt; );
ph -= 2 * floor(ph / 2);                           // (two cycles: Swing moves the second)
u = ph;
csync && abs(swing) > 0.001 ? ( sw = 1 + 0.5 * swing;  u = ph < sw ? ph / sw : 1 + (ph - sw) / (2 - sw); );
p = u - (u >= 1);
st = stereo / 360;
env = since < dly ? 0 : fd > 0.0005 ? min(1, (since - dly) / fd) : 1;
since += dt;
out = level(wave(p + phase0));
outr = st > 0 ? level(wave(p + phase0 + st)) : out;
offs != 0 ? ( out = min(1, max(0, out + offs));  outr = min(1, max(0, outr + offs)); );
play = p + phase0;  play -= floor(play);
sliderchange(1);
sliderchange(2 ^ 12 + 2 ^ 17);
]]

---------------------------------------------------------------- the built-in tables
local sin, pi, floor = math.sin, math.pi, math.floor
local function rnd(seed)                            -- (the same row every time)
  local x = seed
  return function() x = (x * 16807) % 2147483647; return x / 2147483647 * 2 - 1 end
end
local function tri(t) return t < 0.25 and 4 * t or t < 0.75 and 2 - 4 * t or 4 * t - 4 end
-- { name, waves, function(phase 0..1, place in the table 0..1, wave number) }
WT.BUILT = {
  [0] = { "Basic shapes", 4, function(t, _, k) return k == 0 and sin(2 * pi * t) or k == 1 and tri(t) or k == 2 and 2 * t - 1 or t < 0.5 and 1 or -1 end },
  { "Pulse width", 32, function(t, m) return t < 0.5 - 0.46 * m and 1 or -1 end },
  { "Folded sine", 32, function(t, m) return sin(sin(2 * pi * t) * pi / 2 * (1 + 5 * m)) end },
  { "Sync sine", 32, function(t, m) return sin(2 * pi * ((t * (1 + 5 * m)) % 1)) end },
  { "Sync saw", 32, function(t, m) return 2 * ((t * (1 + 5 * m)) % 1) - 1 end },
  { "Stairs", 15, function(t, _, k) local n = k + 2; return 2 * floor(t * n) / (n - 1) - 1 end },
  { "Pump", 32, function(t, m) return 1 - 2 * (1 - t) ^ (1 + 9 * m) end },
  { "Bounce", 32, function(t, m) return 2 * math.abs(math.cos(pi * t * (1 + 6 * m))) * (1 - t) ^ (0.4 + m) - 1 end },
  { "Swells", 32, function(t, m) return sin(2 * pi * t) * (1 - m) + sin(2 * pi * t * 8) * sin(pi * t) * m end },
  { "Gates", 8, function(t, _, k)
    local G = { 0xFF00, 0xF0F0, 0xCCCC, 0xAAAA, 0xE4E4, 0x9292, 0xB6B6, 0xD5A9 }
    return (G[k + 1] >> (15 - math.min(15, floor(t * 16)))) & 1 == 1 and 1 or -1
  end },
  { "Drift", 24, function(t, _, k, st)
    st[k] = st[k] or (function()
      local g, w = rnd(911 + k * 7919), {}
      for h = 1, 6 do w[h] = { g() / h ^ 0.7, g() / h ^ 0.7 } end
      return w
    end)()
    local v = 0
    for h, w in ipairs(st[k]) do v = v + w[1] * sin(2 * pi * h * t) + w[2] * math.cos(2 * pi * h * t) end
    return v
  end },
}
local function norm(d)
  local pk = 0
  for k = 1, #d do local a = d[k]; if a < 0 then a = -a end; if a > pk then pk = a end end
  if pk < 1e-6 or pk ~= pk or pk == math.huge then return false end
  if math.abs(pk - 1) > 1e-4 then for k = 1, #d do d[k] = d[k] / pk end end
  return true
end
function WT.built(key)
  local b = WT.BUILT[key]
  if not b then return nil end
  local d, st = {}, {}
  for k = 0, b[2] - 1 do
    for i = 0, WT.N - 1 do d[#d + 1] = b[3](i / WT.N, k / (b[2] - 1), k, st) end
  end
  norm(d)
  return { name = b[1], n = b[2], d = d }
end

---------------------------------------------------------------- reading files
-- .wt: "vawt", the points per wave (4 bytes), the waves (2), flags (2: 4 = 16 bit, else float), the points.
-- .wav: the points per wave from its clm / srge / srgo chunk, else 2048 (a short file: one wave)
function WT.read(path)
  local f = io.open(path, "rb")
  if not f then return nil, "the file could not be opened" end
  local size, count, fmt, bytes, step, data
  local hd = f:read(12) or ""
  if hd:sub(1, 4) == "vawt" and #hd == 12 then
    local fl
    size, count, fl = ("<I4I2I2"):unpack(hd, 5)
    fmt, bytes = "f", 4
    if fl & 4 ~= 0 then fmt, bytes = "i2", 2 end
    if size < 2 or size > 65536 or count < 1 then f:close() return nil, "not a wavetable" end
    step = bytes
    data = f:read(size * count * bytes) or ""
  elseif hd:sub(1, 4) == "RIFF" and hd:sub(9, 12) == "WAVE" then
    local ch
    while true do
      local h = f:read(8)
      if not h or #h < 8 then break end
      local id, len = h:sub(1, 4), (("<I4"):unpack(h, 5))
      if id == "data" then
        data = f:read(math.min(len, 64 * 1024 * 1024)) or ""
      else
        local b = len < 65536 and f:read(len) or nil
        if not b then f:seek("cur", len) b = "" end
        if id == "fmt " and #b >= 16 then
          local tag, c, _, _, al, bits = ("<I2I2I4I4I2I2"):unpack(b)
          if tag == 0xFFFE and #b >= 26 then tag = ("<I2"):unpack(b, 25) end
          ch, step = c, al
          fmt = tag == 3 and (bits == 32 and "f" or bits == 64 and "d") or tag == 1 and (bits == 16 and "i2" or bits == 24 and "i3" or bits == 32 and "i4") or nil
          bytes = bits // 8
        elseif id == "clm " then size = tonumber(b:match("<!>%s*(%d+)")) or size
        elseif (id == "srge" or id == "srgo") and #b >= 8 then size = ("<I4"):unpack(b, 5)
        end
      end
      if len % 2 == 1 then f:seek("cur", 1) end
    end
    if not fmt or not data or not ch or ch < 1 or step < bytes then f:close() return nil, "this kind of .wav cannot be read" end
    local n = #data // step
    if not size or size < 2 or size > n then size = n < 4096 and n or 2048 end
    count = n // size
  else
    f:close()
    return nil, "not a wavetable (.wt or .wav)"
  end
  f:close()
  count = math.min(count, #data // (step * size))
  if count < 1 or size < 2 then return nil, "the file is empty" end
  local nf, N = math.min(WT.FR, count), WT.N
  local up, d, one = string.unpack, {}, "<" .. fmt
  for k = 0, nf - 1 do
    local src = nf > 1 and floor(k * (count - 1) / (nf - 1) + 0.5) or 0
    local at = src * size * step + 1
    local w = {}
    for i = 0, size - 1 do w[i] = (up(one, data, at + i * step)) end
    if size > N then                                -- (the mean of the points each one stands for)
      local q = size / N
      for i = 0, N - 1 do
        local a, b = floor(i * q), math.max(floor(i * q), floor((i + 1) * q) - 1)
        local v = 0
        for z = a, b do v = v + w[z] end
        d[#d + 1] = v / (b - a + 1)
      end
    else
      for i = 0, N - 1 do
        local x = i * size / N
        local a = floor(x)
        local va, vb = w[a], w[(a + 1) % size]
        d[#d + 1] = va + (vb - va) * (x - a)
      end
    end
  end
  if not norm(d) then return nil, "there is no sound in it" end
  return { name = (path:match("([^/\\]+)$") or path):gsub("%.[^.]+$", ""), n = nf, d = d, path = path, of = count }
end

---------------------------------------------------------------- the library: folders and which path a key is
function WT.data() return r.GetResourcePath():gsub("\\", "/") .. "/Data/TK Theme Bit" end
function WT.lib()
  if WT.libd then return end
  WT.libd = true
  local f = io.open(WT.data() .. "/wavetables.txt", "rb")
  if not f then return end
  for line in f:lines() do
    line = line:gsub("\r$", "")
    local d = line:match("^F\t(.+)$")
    local k, p = line:match("^K\t(%d+)\t(.+)$")
    if d then WT.dirs[#WT.dirs + 1] = d elseif k then WT.path[tonumber(k)] = p end
  end
  f:close()
end
function WT.save()
  r.RecursiveCreateDirectory(WT.data(), 0)
  local f = io.open(WT.data() .. "/wavetables.txt", "wb")
  if not f then H.say("could not write wavetables.txt") return end
  for _, d in ipairs(WT.dirs) do f:write("F\t", d, "\n") end
  local ks = {}
  for k in pairs(WT.path) do ks[#ks + 1] = k end
  table.sort(ks)
  for _, k in ipairs(ks) do f:write("K\t", k, "\t", WT.path[k], "\n") end
  f:close()
end
function WT.key(path)                               -- (from its path: the same file, the same number)
  local h = 5381
  for k = 1, #path do h = (h * 33 + path:byte(k)) % 16777116 end
  h = h + 100
  while WT.path[h] and WT.path[h] ~= path do h = (h + 1 - 100) % 16777116 + 100 end
  return h
end
-- places where other synths keep theirs, offered when they are there
function WT.places()
  if WT.plc then return WT.plc end
  WT.plc = {}
  local home = (os.getenv("USERPROFILE") or os.getenv("HOME") or ""):gsub("\\", "/")
  local pd = (os.getenv("PROGRAMDATA") or ""):gsub("\\", "/")
  for _, p in ipairs({ { "Serum 2", home .. "/Documents/Xfer/Serum 2 Presets/Tables" }, { "Serum", home .. "/Documents/Xfer/Serum Presets/Tables" },
    { "Surge XT", pd .. "/Surge XT/wavetables" }, { "Surge XT", "/Library/Application Support/Surge XT/wavetables" }, { "Surge XT", "/usr/share/surge-xt/wavetables" } }) do
    if p[2]:sub(1, 1) ~= "/" or pd == "" then
      if r.EnumerateSubdirectories(p[2], 0) or r.EnumerateFiles(p[2], 0) then WT.plc[#WT.plc + 1] = p end
    end
  end
  return WT.plc
end
function WT.add_dir(d)
  d = d:gsub("\\", "/"):gsub("/+$", "")
  for _, o in ipairs(WT.dirs) do if o == d then return end end
  WT.dirs[#WT.dirs + 1] = d
  WT.tree = nil
  WT.open[d] = true
  WT.save()
end
-- a folder's name; one that is only called "Wavetables" goes by the folder it is in
function WT.dname(d)
  local up, nm = d:match("([^/]+)/([^/]+)$")
  if not nm then return d end
  local l = nm:lower()
  return (l == "wavetables" or l == "wavetable" or l == "tables") and up or nm
end
-- the tree of folders, read bit by bit (a big library must not hold up the panel)
function WT.scan()
  if not WT.tree then
    WT.tree, WT.todo, WT.nf = {}, {}, 0
    local own = WT.data() .. "/Wavetables"
    r.EnumerateFiles(own, -1)
    if r.EnumerateFiles(own, 0) or r.EnumerateSubdirectories(own, 0) then WT.todo[1] = { p = own, name = "My wavetables", top = true } end
    for _, d in ipairs(WT.dirs) do WT.todo[#WT.todo + 1] = { p = d, name = WT.dname(d), top = true } end
    for k, n in ipairs(WT.todo) do WT.tree[k] = n end
  end
  local t0 = r.time_precise()
  while #WT.todo > 0 and r.time_precise() - t0 < 0.004 do
    local n = table.remove(WT.todo, 1)
    n.sub, n.files = {}, {}
    r.EnumerateFiles(n.p, -1)
    r.EnumerateSubdirectories(n.p, -1)
    local k = 0
    while WT.nf < 20000 do
      local f = r.EnumerateFiles(n.p, k)
      if not f then break end
      local e = f:lower():match("%.([^.]+)$")
      if e == "wt" or e == "wav" then
        n.files[#n.files + 1] = { p = n.p .. "/" .. f, name = f:gsub("%.[^.]+$", ""), low = f:lower() }
        WT.nf = WT.nf + 1
      end
      k = k + 1
    end
    table.sort(n.files, function(a, b) return a.low < b.low end)
    k = 0
    while (n.deep or 0) < 8 do
      local s = r.EnumerateSubdirectories(n.p, k)
      if not s then break end
      n.sub[#n.sub + 1] = { p = n.p .. "/" .. s, name = s, deep = (n.deep or 0) + 1 }
      k = k + 1
    end
    table.sort(n.sub, function(a, b) return a.name:lower() < b.name:lower() end)
    for k2, s in ipairs(n.sub) do table.insert(WT.todo, k2, s) end
  end
  return #WT.todo == 0
end
-- every table in the order of the list: { key } or { path }
function WT.flat()
  local t = {}
  for k = 0, #WT.BUILT do t[#t + 1] = { key = k, name = WT.BUILT[k][1] } end
  local function go(n)
    for _, f in ipairs(n.files or {}) do t[#t + 1] = f end
    for _, s in ipairs(n.sub or {}) do go(s) end
  end
  for _, n in ipairs(WT.tree or {}) do go(n) end
  return t
end

---------------------------------------------------------------- between the panel and the JSFX
local function gm(f)
  r.gmem_attach("TKBitWave")
  f()
  r.gmem_attach("TKBitSpec")                        -- (the panel's own; as it leaves it)
  S.gmem = true
end
function WT.table(key)                              -- (a table this computer knows)
  local t = WT.tab[key]
  if t then return t end
  if WT.BUILT[key] then t = WT.built(key)
  else
    WT.lib()
    local p = WT.path[key]
    if not p or WT.bad and WT.bad[key] then return nil end
    t = WT.read(p)
    if not t then WT.bad = WT.bad or {}; WT.bad[key] = true end
  end
  WT.tab[key] = t
  return t
end
-- choose a table: { key } or { p = path }
function WT.take(tr, li, e)
  local key, t, why = e.key, nil, nil
  if not key then
    WT.lib()
    t, why = WT.read(e.p)
    if not t then H.say((e.name or e.p) .. ": " .. why) return false end
    key = WT.key(e.p)
    WT.tab[key] = t
    if WT.bad then WT.bad[key] = nil end
    if WT.path[key] ~= e.p then WT.path[key] = e.p; WT.save() end
  end
  local p = F.param_index_c(tr, li, "Table")
  if p then M.nset(tr, li, p, key, "wavetable " .. (WT.table(key) or { name = "?" }).name) end
  WT.sync(tr, li)                                   -- (on its way at once: its picture may not be in sight)
  return true
end
-- the table modulator li plays, for the picture; what is still to be handed over goes on its way.
-- Returns the table or nil, the key it wants, and what is the matter
function WT.sync(tr, li)
  local pw, ph = F.param_index_c(tr, li, "Table"), F.param_index_c(tr, li, "Loaded")
  if not pw or not ph then return nil, 0, "(reopen the project)" end
  local want, have = floor(r.TrackFX_GetParam(tr, li, pw) + 0.5), floor(r.TrackFX_GetParam(tr, li, ph) + 0.5)
  local now = r.time_precise()
  if want ~= have then
    local t = WT.table(want)
    if not t then return nil, want, "this wavetable is not on this computer" end
    if want > 0 and (not WT.sent or WT.sent.key ~= want or now - WT.sent.t > 1) and (not WT.sent or WT.sent.key == want or now - WT.sent.t > 0.25) then
      gm(function()
        r.gmem_write(0, 0)
        r.gmem_write(1, t.n)
        local nm = t.name:sub(1, 80)
        r.gmem_write(2, #nm)
        for k = 1, #nm do r.gmem_write(2 + k, nm:byte(k)) end
        local d, wr = t.d, r.gmem_write
        for k = 1, #d do wr(99 + k, d[k]) end
        wr(0, want)
      end)
      WT.sent = { key = want, t = now }
    end
    return t, want, nil
  end
  if WT.tab[want] or WT.BUILT[want] then return WT.table(want), want end
  -- (not seen here yet: the JSFX has it)
  local a = WT.ask
  if a and a.key == want then
    if now - a.at > 0.05 then
      a.at = now
      gm(function()
        local n = r.gmem_read(40000) == want and r.gmem_read(40001) or 0
        if n > 0 then
          local t, rd = { n = n, d = {} }, r.gmem_read
          local nm = {}
          for k = 1, rd(40002) do nm[k] = string.char(floor(rd(40002 + k)) & 255) end
          t.name = table.concat(nm)
          for k = 1, n * WT.N do t.d[k] = rd(40099 + k) end
          WT.tab[want] = t
          WT.ask = nil
        elseif now - a.t > 2 then WT.ask = nil end
      end)
    end
  elseif not a or now - a.t > 2 then
    WT.ask = { key = want, t = now, at = now }
    gm(function() r.gmem_write(40001, 0); r.gmem_write(40000, want) end)
  end
  return WT.tab[want], want
end
-- the wave of table t at place pos (0..1), n + 1 points of -1..1
function WT.wave(t, pos, blend, n)
  local y = H.clamp(pos, 0, 1) * (t.n - 1)
  local k = blend and floor(y) or floor(y + 0.5)
  local z = blend and y - k or 0
  local o, d, N = {}, t.d, WT.N
  for i = 0, n do
    local x = floor(i * N / n) % N + 1
    local a = d[k * N + x]
    if z > 0 then a = a + (d[(k + 1) * N + x] - a) * z end
    o[i] = a
  end
  return o
end

---------------------------------------------------------------- pictures
local ARR = {}
local function poly(dl, t, n, col, th)
  local a = ARR[n]
  if not a then a = r.new_array(n * 2); ARR[n] = a end
  a.copy(t, 1, n * 2, 1)
  r.ImGui_DrawList_AddPolyline(dl, a, col, 0, th)
end
local function mix(col, a) return (col & 0xFFFFFF00) | floor(a * 255 + 0.5) end
local function vals(tr, li)
  local function v(n) local p = F.param_index_c(tr, li, n) return p and r.TrackFX_GetParam(tr, li, p) or 0 end
  return v("Position"), v("Blend") >= 0.5, v("Play"), v("Stereo"), v("Phase")
end
-- the tile's: the wave that plays now
function WT.tile(tr, li, x, y, w, h, on, dl, col)
  local t = WT.sync(tr, li)
  if not t then return end
  local pos, blend, _, ster, ph = vals(tr, li)
  local W = WT.wave(t, pos, blend, 64)
  local function go(off, c, th)
    local pt = {}
    for i = 0, 32 do pt[i * 2 + 1], pt[i * 2 + 2] = x + w * i / 32, y + h * (0.5 - 0.5 * W[floor((i / 32 + off) % 1 * 64)]) end
    poly(dl, pt, 33, c, th)
  end
  if ster >= 0.5 then go(ph + ster / 360, on and 0xE8C547B0 or C.dim, 1.4) end
  go(ph, col, 1.8)
end
-- the editor's: the table's waves one behind the other, the one playing lit
function WT.view(tr, li, lg, x, y, w, h, dl)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, 0x08090BFF, 4)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + 2, y + 1, x + w - 2, y + h * 0.55, 0x1C2026FF, 0x1C2026FF, 0x08090B00, 0x08090B00)
  local t, _, why = WT.sync(tr, li)
  local pp = F.param_index_c(tr, li, "Position")
  local on = r.TrackFX_GetEnabled(tr, li)
  local ACC = on and C.accent or 0x8A8A8AFF
  if t and pp then
    local pos, blend, play = vals(tr, li)
    local dx, dy = 26, math.min(46, h * 0.36)       -- (how far the last wave stands from the first one)
    local ww, wh = w - 16 - dx, (h - 16 - dy) / 2
    local bx, by = x + 8, y + h - 8 - wh
    local n = math.min(14, t.n)
    r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)
    local cur = H.clamp(pos, 0, 1)
    if not blend and t.n > 1 then cur = floor(cur * (t.n - 1) + 0.5) / (t.n - 1) end
    -- (kept: the waves only change with the table and the size)
    local ck = ("%s|%d|%d|%d|%d"):format(tostring(t), floor(x), floor(y), floor(w), floor(h))
    local vw = WT.vw
    if not vw or vw.k ~= ck then
      vw = { k = ck }
      for q = 0, n - 1 do
        local m = n > 1 and q / (n - 1) or 0
        local W, pt = WT.wave(t, m, false, 48), {}
        for i = 0, 48 do pt[i * 2 + 1], pt[i * 2 + 2] = bx + dx * m + ww * i / 48, by - dy * m - W[i] * wh end
        vw[q] = { m = m, pt = pt }
      end
      WT.vw = vw
    end
    local W, pt = WT.wave(t, pos, blend, 128), {}
    for i = 0, 128 do pt[i * 2 + 1], pt[i * 2 + 2] = bx + dx * cur + ww * i / 128, by - dy * cur - W[i] * wh end
    local function lit()
      poly(dl, pt, 129, mix(ACC, 0.10), 9)
      poly(dl, pt, 129, mix(ACC, 0.25), 5)
      poly(dl, pt, 129, on and 0xFFF3EAFF or 0xC0C0C0FF, 1.8)
      local i = floor(H.clamp(play, 0, 1) * 128 + 0.5)
      r.ImGui_DrawList_AddCircleFilled(dl, pt[i * 2 + 1], pt[i * 2 + 2], 6, mix(ACC, 0.45), 16)
      r.ImGui_DrawList_AddCircleFilled(dl, pt[i * 2 + 1], pt[i * 2 + 2], 3, 0xFFFFFFFF, 14)
    end
    local done
    for q = n - 1, 0, -1 do                         -- (from the back to the front)
      local e = vw[q]
      if not done and e.m <= cur then lit(); done = true end
      poly(dl, e.pt, 49, mix(ACC, 0.42 - 0.26 * math.abs(e.m - cur)), 1)
    end
    if not done then lit() end
    r.ImGui_DrawList_AddTextEx(dl, select(2, fonts()), 11, x + 7, y + 5, ACC, ("%d / %d"):format(floor(H.clamp(pos, 0, 1) * (t.n - 1) + 0.5) + 1, t.n))
    r.ImGui_DrawList_PopClipRect(dl)
    r.ImGui_SetCursorScreenPos(ctx(), x, y)
    r.ImGui_InvisibleButton(ctx(), "##wtview", w, h)
    if r.ImGui_IsItemActivated(ctx()) and D.route_hit(tr, li, pp) then S.wtrouted = true end
    if r.ImGui_IsItemActive(ctx()) and not S.wtrouted then
      local vm = (S.mods[lg] or {})[pp]
      local vc = r.TrackFX_GetParamNormalized(tr, li, pp)
      D.drag(tr, li, pp, vm and (F.base_get(tr, li, pp) or vc) or vc, vc, vm, "wavetable position")
    end
    if r.ImGui_IsItemDeactivated(ctx()) then
      if S.drag then r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1) end
      S.drag, S.wtrouted = nil, nil
    end
    if r.ImGui_IsItemHovered(ctx()) or r.ImGui_IsItemActive(ctx()) then
      r.ImGui_SetTooltip(ctx(), ("Position %d %%\nDrag up / down: through the table (Shift: fine)"):format(floor(pos * 100 + 0.5)))
    end
  else
    r.ImGui_DrawList_AddTextEx(dl, (fonts()), 11, x + 8, y + h / 2 - 8, C.dim, why or "...", w - 16)
  end
end

---------------------------------------------------------------- the browser
-- a small picture of a file under the mouse (read then, and kept)
function WT.peek(e)
  if e.key then return WT.table(e.key) end
  WT.pk = WT.pk or {}
  if WT.pk[e.p] == nil then
    if (WT.pkn or 0) > 60 then WT.pk, WT.pkn = {}, 0 end
    WT.pk[e.p] = WT.read(e.p) or false
    WT.pkn = (WT.pkn or 0) + 1
  end
  return WT.pk[e.p] or nil
end
local function small(dl, t, x, y, w, h)
  local n = math.min(8, t.n)
  for q = n - 1, 0, -1 do
    local m = n > 1 and q / (n - 1) or 0
    local W, pt = WT.wave(t, m, false, 128), {}
    for i = 0, 128 do pt[i * 2 + 1], pt[i * 2 + 2] = x + 6 + 18 * m + (w - 30) * i / 128, y + h - 8 - (h - 30) / 2 - 14 * m - W[i] * (h - 30) / 2 end
    poly(dl, pt, 129, mix(C.accent, q == 0 and 1 or 0.55 - 0.3 * m), q == 0 and 1.6 or 1)
  end
end
-- < the table's name > under the picture; a click on the name opens the list
function WT.row(tr, li, x, y, w, dl)
  local c = ctx()
  local font, bold = fonts()
  local t, key, why = WT.sync(tr, li)
  WT.lib()
  local function is(e) return e.key == key or e.p and WT.path[key] == e.p end
  for _, d in ipairs({ -1, 1 }) do
    local ax = d < 0 and x or x + w - 12
    local hit, hv = D.nhit("##wta" .. d, ax, y, 12, 16, d < 0 and "The previous wavetable" or "The next wavetable")
    local col = hv and C.text or C.dim
    local cx, cy = ax + 6, y + 8
    if d < 0 then r.ImGui_DrawList_AddTriangleFilled(dl, cx + 2.5, cy - 4, cx + 2.5, cy + 4, cx - 2.5, cy, col)
    else r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2.5, cy - 4, cx - 2.5, cy + 4, cx + 2.5, cy, col) end
    if hit then WT.step = { d = d, li = li } end
  end
  if WT.step and WT.step.li == li and WT.scan() then     -- (waits for the folders to be read)
    local L, at = WT.flat(), nil
    for k, e in ipairs(L) do if is(e) then at = k break end end
    local d = WT.step.d
    WT.step = nil
    for _ = 1, #L do                                -- (over a file that is no wavetable)
      at = at and (at - 1 + d) % #L + 1 or 1
      if WT.take(tr, li, L[at]) then break end
    end
  end
  local nx, nw = x + 14, w - 28
  local nh, nhv = D.nhit("##wtn", nx, y, nw, 16, "Click: the wavetables, built in and your own (.wt and .wav)")
  r.ImGui_DrawList_AddRectFilled(dl, nx, y, nx + nw, y + 16, nhv and 0x3A3A3AFF or 0x2C2C2CFF, 2)
  r.ImGui_DrawList_AddTextEx(dl, bold, 10, nx + 5, y + 2, t and C.text or C.dim, H.fit(t and t.name ~= "" and t.name or why or "...", nw - 18))
  r.ImGui_DrawList_AddTriangleFilled(dl, nx + nw - 11, y + 6, nx + nw - 4, y + 6, nx + nw - 7.5, y + 10, C.dim)
  if nh then 
    r.ImGui_OpenPopup(c, "##wtlist")
    WT.focus, WT.find = true, true
    local d = WT.path[key] and WT.path[key]:match("^(.*)/")          -- (unfolded down to the one that plays)
    while d and d ~= "" do WT.open[d] = true; d = d:match("^(.*)/") end
  end
  if not r.ImGui_BeginPopup(c, "##wtlist") then return end
  local ready = WT.scan()
  if WT.focus then r.ImGui_SetKeyboardFocusHere(c); WT.focus = nil end
  r.ImGui_SetNextItemWidth(c, 300)
  local _, q = r.ImGui_InputTextWithHint(c, "##wtq", "Search wavetables", WT.q)
  WT.q = q
  local words = {}
  for s in q:lower():gmatch("%S+") do words[#words + 1] = s end
  local function match(s)
    s = s:lower()
    for _, o in ipairs(words) do if not s:find(o, 1, true) then return false end end
    return true
  end
  local hover
  if r.ImGui_BeginChild(c, "##wtch", 300, 280) then
    local cl = r.ImGui_GetWindowDrawList(c)
    local _, cy0 = r.ImGui_GetWindowPos(c)
    local id = 0
    local function line(label, deep, cur, fold, dim)
      id = id + 1
      local lx, ly = r.ImGui_GetCursorScreenPos(c)
      if not (cur and WT.find) and (ly < cy0 - 20 or ly > cy0 + 300) then r.ImGui_Dummy(c, 280, 17) return false, false end   -- (not in sight)
      r.ImGui_PushID(c, id)
      local hit = r.ImGui_Selectable(c, "##l", cur, r.ImGui_SelectableFlags_NoAutoClosePopups(), 0, 17)
      r.ImGui_PopID(c)
      local hv = r.ImGui_IsItemHovered(c)
      local tx = lx + 6 + deep * 12
      if fold ~= nil then
        if fold then r.ImGui_DrawList_AddTriangleFilled(cl, tx, ly + 6, tx + 7, ly + 6, tx + 3.5, ly + 11, C.dim)
        else r.ImGui_DrawList_AddTriangleFilled(cl, tx + 1, ly + 5, tx + 1, ly + 12, tx + 5.5, ly + 8.5, C.dim) end
        tx = tx + 12
      end
      if cur and WT.find then r.ImGui_SetScrollHereY(c, 0.4); WT.find = nil end
      r.ImGui_DrawList_AddTextEx(cl, (fold ~= nil) and bold or font, 12, tx, ly + 1, cur and C.accent or dim and C.dim or C.text, label)
      return hit, hv
    end
    local function entry(e, deep)
      local hit, hv = line(e.name, deep, is(e))
      if hv then hover = e end
      if hit then WT.take(tr, li, e) end
    end
    local search = #words > 0
    if search then
      local n = 0
      for _, e in ipairs(WT.flat()) do
        if match(e.p or e.name) then n = n + 1; if n <= 400 then entry(e, 0) end end
      end
      if n == 0 then line(ready and "Nothing found" or "Reading the folders...", 0, false, nil, true)
      elseif n > 400 then line(("and %d more: type more letters"):format(n - 400), 0, false, nil, true) end
    else
      local bo = WT.open["*"] ~= false
      if line("Built in", 0, false, bo) then WT.open["*"] = not bo end
      if bo then for k = 0, #WT.BUILT do entry({ key = k, name = WT.BUILT[k][1] }, 1) end end
      local function node(n, deep)
        if n.files and #n.files == 0 and #n.sub == 0 and not n.top then return end
        local o = WT.open[n.p]
        local hit = line(n.name, deep, false, o and true or false)
        if hit then WT.open[n.p] = not o end
        if n.top and r.ImGui_IsItemClicked(c, 1) then WT.ctxd = n.p; r.ImGui_OpenPopup(c, "##wtdir") end
        if not o then return end
        for _, s in ipairs(n.sub or {}) do node(s, deep + 1) end
        for _, f in ipairs(n.files or {}) do entry(f, deep + 1) end
      end
      for _, n in ipairs(WT.tree) do node(n, 0) end
      for _, p in ipairs(WT.places()) do
        local has
        for _, d in ipairs(WT.dirs) do if d == p[2] then has = true end end
        if not has and line("+  Add the tables of " .. p[1], 0, false, nil, true) then WT.add_dir(p[2]) end
      end
      if not ready then line("Reading the folders...", 0, false, nil, true) end
    end
    if r.ImGui_BeginPopup(c, "##wtdir") then
      if U.mi("Take this folder off the list") then
        for k, d in ipairs(WT.dirs) do if d == WT.ctxd then table.remove(WT.dirs, k) break end end
        WT.tree = nil
        WT.save()
      end
      r.ImGui_EndPopup(c)
    end
    r.ImGui_EndChild(c)
  end
  -- (the one under the mouse, else the one that plays)
  local px, py = r.ImGui_GetCursorScreenPos(c)
  r.ImGui_Dummy(c, 300, 74)
  local pdl = r.ImGui_GetWindowDrawList(c)
  r.ImGui_DrawList_AddRectFilled(pdl, px, py, px + 300, py + 74, 0x08090BFF, 3)
  local e = hover or WT.lasth
  WT.lasth = hover or nil
  local pt = e and WT.peek(e) or not e and t
  if pt then
    small(pdl, pt, px, py, 300, 74)
    r.ImGui_DrawList_AddTextEx(pdl, bold, 11, px + 6, py + 3, C.text, H.fit(pt.name ~= "" and pt.name or "?", 220))
    local s = ("%d waves"):format(pt.of or pt.n)
    r.ImGui_DrawList_AddTextEx(pdl, font, 11, px + 294 - r.ImGui_CalcTextSize(c, s), py + 3, C.dim, s)
  elseif e then r.ImGui_DrawList_AddTextEx(pdl, font, 11, px + 6, py + 3, C.dim, "This file is not a wavetable") end
  r.ImGui_PushStyleColor(c, r.ImGui_Col_Button(), 0x3A3A3AFF)
  r.ImGui_PushStyleColor(c, r.ImGui_Col_ButtonHovered(), 0x4A4A4AFF)
  r.ImGui_PushStyleColor(c, r.ImGui_Col_ButtonActive(), 0x2A2A2AFF)
  local load, add, again
  load = r.ImGui_Button(c, "Load a file...")
  r.ImGui_SameLine(c)
  add = r.ImGui_Button(c, "Add a folder...")
  r.ImGui_SameLine(c)
  again = r.ImGui_Button(c, "Refresh")
  r.ImGui_PopStyleColor(c, 3)
  if load then
    local ok, f = r.GetUserFileNameForRead("", "Wavetable (.wt or .wav)", "")
    if ok and f ~= "" then
      local p = f:gsub("\\", "/")
      WT.take(tr, li, { p = p, name = p:match("([^/]+)$") })
    end
  end
  if add then
    if r.JS_Dialog_BrowseForFolder then
      local ok, d = r.JS_Dialog_BrowseForFolder("A folder with wavetables", "")
      if ok == 1 and d ~= "" then WT.add_dir(d) end
    else
      local ok, f = r.GetUserFileNameForRead("", "Choose any file in the folder to add", "")
      if ok and f ~= "" then WT.add_dir(f:gsub("\\", "/"):match("^(.*)/") or f) end
    end
  end
  if again then WT.tree, WT.pk, WT.pkn, WT.bad = nil, nil, 0, nil end
  r.ImGui_EndPopup(c)
end
-- the editor: the picture with the table's name under it, the controls beside it
WT.W = 5 * 52 + 176
function WT.editor(tr, li, lg, x, y, w, h, dl)
  local vw = 160
  WT.view(tr, li, lg, x + 6, y, vw, h - 26, dl)
  WT.row(tr, li, x + 6, y + h - 21, vw, dl)
  local font = fonts()
  r.ImGui_PushFont(ctx(), font, 12)
  D.modpage(tr, lg, x + vw + 10, y + 2, w - vw - 14, dl)
  r.ImGui_PopFont(ctx())
end
return WT
