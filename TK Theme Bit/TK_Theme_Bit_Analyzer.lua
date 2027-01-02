-- @noindex
-- Bit Analyzer (TK Theme Bit, Devices panel): the spectrum, how well left and right go together per band
-- (correlation) and as a whole, and the stereo picture. The JSFX "TK Bit Analyzer" measures, only while
-- this is on show, and passes the sound through untouched; everything is drawn here.
local r = reaper
local AN = { NARROW = 306, WIDE = 496, NB = 256, NC = 48, NG = 400, st = {} }
local M, F, S, H, U, D, C, ctx, fonts
-- gmem TKBitSpec, 5600000 + place * 2100 (a free place, taken while it plays): [0] whose, [1] when it last
-- wrote, [2] the panel's heartbeat, [3] measurements so far, [4] sample rate, [5] correlation of all, [6] and
-- [7] level left and right (dB), [8] the panel: forget the peaks, [9] points written, [10] 256 bands A (left or
-- mid), [266] B (right or side), [522] and [778] their highest, [1034] 48 correlations (2: too soft to say),
-- [1082] what each band changes by in mono (dB), [1200] 400 points (left, right)
AN.SRC = [[
desc:TK Bit Analyzer
//tags: analysis spectrum correlation
// Written by TK_Theme_Bit_Analyzer.lua (TK Theme Bit): measures the sound for the picture in Bit Devices,
// only while that is on show. The sound passes through unchanged.
slider1:mode=0<0,2,1{Stereo,Left / Right,Mid / Side}>Show
slider2:speed=1<0,2,1{Fast,Medium,Slow}>Speed
slider3:hold=0<0,1,1{Off,On}>Hold Peaks
slider4:wide=1<0,1,1{Narrow,Wide}>-View
slider5:vslot=0<0,255,1>-Place
in_pin:L
in_pin:R
out_pin:L
out_pin:R
options:no_meter gmem=TKBitSpec

@init
ext_noinit = 1;
GB = 5600000;  slot = 0;  vage = 0;  ready = 0;  lastw = -1;  idle = 1000000000;  lasth = -1;  lastm = -1;
tok = 1 + floor(time_precise() * 1000000) % 1000000000 + rand(1000);
N = srate > 128000 ? 32768 : srate > 64000 ? 16384 : 8192;  HOP = N / 8;  NB = 256;  NC = 48;
FB = 131072;  WN = 196608;  IL = 229376;  IR = 262144;       // (FB: an FFT may not cross a 65536 border)
SA = 294912;  SB = SA + 256;  PA = SB + 256;  PB = PA + 256;  CX = PB + 256;  CL = CX + 64;  CR = CL + 64;
gate = sqr(0.000003 * N / 4);                     // (about -110 dB)
gd = max(1, floor(srate / 16000 + 0.5));
function start() local(i) (
  i = 0;  loop(N, WN[i] = 0.5 - 0.5 * cos(2 * $pi * i / N);  i += 1; );
  memset(IL, 0, N);  memset(IR, 0, N);  memset(SA, 0, 1024 + 192);
  pos = got = st = gc = gp = 0;  sl = sr = sx = 0;  ready = 1;
);
// bin k of both sides: left went in as the real part, right as the imaginary one
function bin(k) local(a, b, c, d) (
  a = FB[2 * k];  b = FB[2 * k + 1];  c = FB[2 * (N - k)];  d = FB[2 * (N - k) + 1];
  lr = (a + c) * 0.5;  li = (b - d) * 0.5;  rr = (b + d) * 0.5;  ri = (c - a) * 0.5;
);
function pair(k) ( bin(k);
  mode > 1.5 ? ( ea = (sqr(lr + rr) + sqr(li + ri)) * 0.25;  eb = (sqr(lr - rr) + sqr(li - ri)) * 0.25; )
    : ( ea = sqr(lr) + sqr(li);  eb = sqr(rr) + sqr(ri); ); );
function todb(e) ( 10 * log10(max(e * 16 / (N * N), 0.000000000000001)); );
// kept as power; Fast and Medium jump up and fall back, Slow is an average of about two seconds
function keep(p, e) ( p[0] = speed > 1.5 || e < p[0] ? p[0] + (e - p[0]) * rel : e;  p[0]; );
// the level at d bins (-0.5 .. 0.5) from the middle one of three, or at their top: between two bins a tone
// reads up to 1.4 dB too low. Low down, where a band is less than a bin: a parabola through the three (in dB)
function lg(e) ( log10(max(e, 0.00000000000000000001)); );
function at3(a, b, c, d) ( a = lg(a);  b = lg(b);  c = lg(c);  10 ^ (b + (c - a) * 0.5 * d + (a - 2 * b + c) * 0.5 * d * d); );
function top3(a, b, c) local(q, d) (        // (at a top: exact for a tone through this window)
  b >= a && b >= c && b > 0 ? ( q = sqrt(max(a, c) / b);  d = max(0, (2 * q - 1) / (q + 1));
    d > 0.001 ? b * sqr($pi * d * (1 - d * d) / sin($pi * d)) : b; ) : b;
);
function band(j) local(k0, k1, k, d, ma, mb, ka, kb, a0, b0, a1, b1, da, db) (
  k0 = 20 * 1000 ^ (j / NB) * N / srate;  k1 = 20 * 1000 ^ ((j + 1) / NB) * N / srate;
  k1 - k0 < 1 ? (
    d = (k0 + k1) * 0.5;  k = floor(d + 0.5);  d -= k;
    pair(k - 1);  a0 = ea;  b0 = eb;  pair(k);  a1 = ea;  b1 = eb;  pair(k + 1);
    ma = at3(a0, a1, ea, d);  mb = at3(b0, b1, eb, d);
  ) : (
    ma = mb = -1;  k = floor(k0 + 0.5);
    while (k < k1 + 0.5 && k < N / 2) ( pair(k);  ea > ma ? ( ma = ea;  ka = k; );  eb > mb ? ( mb = eb;  kb = k; );  k += 1; );
    pair(ka - 1);  a0 = ea;  pair(ka + 1);  ma = top3(a0, ma, ea);
    pair(kb - 1);  b0 = eb;  pair(kb + 1);  mb = top3(b0, mb, eb);
  );
  da = todb(keep(SA + j, ma));  db = todb(keep(SB + j, mb));
  gmem[vb + 10 + j] = da;  gmem[vb + 266 + j] = db;
  da > PA[j] ? PA[j] = da;  db > PB[j] ? PB[j] = db;
  gmem[vb + 522 + j] = PA[j];  gmem[vb + 778 + j] = PB[j];
);
function corr(j) local(k, k1, x, l, q) (
  k = max(1, floor(20 * 1000 ^ (j / NC) * N / srate + 0.5));
  k1 = max(k + 1, floor(20 * 1000 ^ ((j + 1) / NC) * N / srate + 0.5));
  x = l = q = 0;
  while (k < k1 && k < N / 2) ( bin(k);  x += lr * rr + li * ri;  l += sqr(lr) + sqr(li);  q += sqr(rr) + sqr(ri);  k += 1; );
  x = (CX[j] += (x - CX[j]) * ca);  l = (CL[j] += (l - CL[j]) * ca);  q = (CR[j] += (q - CR[j]) * ca);
  gmem[vb + 1034 + j] = l < gate && q < gate ? 2 : l < gate || q < gate ? 0 : max(-1, min(1, x / sqrt(l * q)));
  gmem[vb + 1082 + j] = l + q < gate ? 0 : 10 * log10(max((l + q + 2 * x) / (2 * (l + q)), 0.000001));
);
// one measurement, a little per sample so that no block gets all of it
function step() (
  st == 1 ? (
    loop(16, FB[2 * si] = IL[sq] * WN[si];  FB[2 * si + 1] = IR[sq] * WN[si];  si += 1;  sq += 1;  sq >= N ? sq = 0; );
    si >= N ? st = 2;
  ) : st == 2 ? ( fft(FB, N);  st = 3;
  ) : st == 3 ? ( fft_permute(FB, N);  si = 0;  st = 4;
  ) : st == 4 ? ( band(si);  si += 1;  si >= NB ? ( si = 0;  st = 5; );
  ) : ( corr(si);  si += 1;  si >= NC ? ( st = 0;  gmem[vb + 4] = srate;  gmem[vb + 3] += 1; ); );
);

@block
now = time_precise();
slot > 0 && gmem[GB + slot * 2100] != tok ? slot = 0;
slot < 1 ? (
  k = 1;
  while (k < 255 && gmem[GB + k * 2100] != 0 && abs(now - gmem[GB + k * 2100 + 1]) < 3) ( k += 1; );
  slot = k;  vb = GB + k * 2100;  gmem[vb] = tok;  vage = now;  vslot = 0;  lastw = gmem[vb + 2];
);
gmem[vb + 1] = now;
now - vage > 0.2 && vslot != slot ? ( vslot = slot;  sliderchange(2 ^ 4); );
gmem[vb + 2] != lastw ? ( lastw = gmem[vb + 2];  idle = 0; ) : ( idle += samplesblock; );
was = watching;  watching = idle < srate;
watching && (!ready || !was) ? start();
tc = speed < 0.5 ? 0.15 : speed < 1.5 ? 0.5 : 2;
ca = 1 - exp(-HOP / srate / tc);  cs = 1 - exp(-1 / srate / tc);
rel = speed < 0.5 ? 0.45 : speed < 1.5 ? 0.16 : ca;
watching && (gmem[vb + 8] != lasth || mode != lastm || !was) ? ( lasth = gmem[vb + 8];  lastm = mode;  memset(PA, -150, 512); );
watching ? (
  gmem[vb + 5] = sl < 0.0000000001 && sr < 0.0000000001 ? 2 : sl < 0.0000000001 || sr < 0.0000000001 ? 0 : max(-1, min(1, sx / sqrt(sl * sr)));
  gmem[vb + 6] = 10 * log10(max(sl, 0.000000000000001));  gmem[vb + 7] = 10 * log10(max(sr, 0.000000000000001));
  gmem[vb + 9] = gp;
);

@sample
watching ? (
  IL[pos] = spl0;  IR[pos] = spl1;  pos += 1;  pos >= N ? pos = 0;
  sl += (spl0 * spl0 - sl) * cs;  sr += (spl1 * spl1 - sr) * cs;  sx += (spl0 * spl1 - sx) * cs;
  gc += 1;
  gc >= gd ? ( gc = 0;  gmem[vb + 1200 + 2 * gp] = spl0;  gmem[vb + 1201 + 2 * gp] = spl1;  gp += 1;  gp >= 400 ? gp = 0; );
  got += 1;
  got >= HOP ? ( got = 0;  st = 1;  si = 0;  sq = pos; );
  st ? step();
);
]]
function AN.init(e)
  M, F, S, H, U, D, C, ctx, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.ctx, e.fonts
  D.anlz_body = AN.body
end
local function val(tr, i, p) return math.floor(r.TrackFX_GetParam(tr, i, p) + 0.5) end
function AN.width(tr, i) return val(tr, i, 3) == 1 and AN.WIDE or AN.NARROW end
local function al(c, a) return (c & 0xFFFFFF00) | math.floor(H.clamp(a, 0, 1) * 255 + 0.5) end
local function mix(a, b, t)
  local o = 0
  for s = 24, 8, -8 do
    local u, v = a >> s & 255, b >> s & 255
    o = o | math.floor(u + (v - u) * t + 0.5) << s
  end
  return o | 255
end
-- red below 0, over orange, to green from +0.5 up
local RED, ORA, GRN = 0xE5484DFF, 0xF2A33AFF, 0x5CC46BFF
local function ccol(c)
  if c <= 0 then return mix(ORA, RED, H.clamp(-c / 0.25, 0, 1)) end
  return mix(ORA, GRN, H.clamp(c / 0.5, 0, 1))
end
local NOTE = { [0] = "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local function hz(f)
  local n = math.floor(69 + 12 * math.log(f / 440, 2) + 0.5)
  return (f < 1000 and ("%.0f Hz"):format(f) or ("%.1f kHz"):format(f / 1000)) .. "  " .. NOTE[n % 12] .. (n // 12 - 1)
end
-- where this one writes, or nil (it is not running)
local function place(tr, i)
  if not r.gmem_read then return nil end
  local k = val(tr, i, 4)
  if k < 1 then return nil end
  if not S.gmem then r.gmem_attach("TKBitSpec"); S.gmem = true end
  local b = 5600000 + k * 2100
  if r.gmem_read(b) == 0 or math.abs(r.time_precise() - r.gmem_read(b + 1)) > 1 then return nil end
  return b
end

function AN.body(tr, i, guid, x, y, w, h, dl)
  local X, font, bold = ctx(), fonts()
  if not AN.inst then AN.inst = true; M.install("anlz") end
  local OR, BL, GREY = 0xF27A1EFF, 0x5DB0F2FF, 0xC8C8C8FF
  local function text(tx, ty, s, col, size, b) r.ImGui_DrawList_AddTextEx(dl, b and bold or font, size or 10, tx, ty, col, s) end
  local function tw(s, size) return r.ImGui_CalcTextSize(X, s) * (size or 10) / r.ImGui_GetFontSize(X) end
  local mode, speed, hold, wide = val(tr, i, 0), val(tr, i, 1), val(tr, i, 2) == 1, val(tr, i, 3) == 1
  local big = S.inbig                            -- (the large view: with the stereo picture or not apart from the row)
  if big then wide = AN.bigw ~= false end
  local b = place(tr, i)
  local st = AN.st[guid] or { n = -1, t = 0, hb = 0 }
  AN.st[guid] = st
  local now, rd = r.time_precise(), r.gmem_read
  if b then
    AN.hb = (AN.hb or 0) + 1
    r.gmem_write(b + 2, AN.hb)
    local n = rd(b + 3)
    if n ~= st.n then st.n, st.t = n, now end
  end
  local live = b and now - st.t < 0.5
  -- the keys
  local ry = y + 5
  local p = D.segkeys(dl, "##anm", x + 6, ry, 18, { { "Stereo", 42, "One curve: the louder of left and right" },
    { "L/R", 28, "Left (orange) and right (blue) apart" }, { "M/S", 30, "Mid (orange): what left and right share\nSide (blue): what differs, and is gone in mono" } }, mode, OR)
  if p then M.tset(tr, i, 0, p, "analyzer view") end
  p = D.segkeys(dl, "##ans", x + 118, ry, 18, { { "Fast", 32, "Follows every hit" }, { "Med", 32, "Calmer" },
    { "Slow", 32, "The average of about two seconds: for the balance of a mix" } }, speed, GREY)
  if p then M.tset(tr, i, 1, p, "analyzer speed") end
  if D.nbtn(dl, "##anh", x + 228, ry, 38, 18, "HOLD", hold, GREY, hold and "The highest so far stays as a line\nClick: off. Click in the spectrum: start again" or "Keep the highest as a line") then
    if b then r.gmem_write(b + 8, rd(b + 8) + 1) end
    M.tset(tr, i, 2, hold and 0 or 1, "analyzer hold")
  end
  local nw = big and (wide and w - math.floor(math.min(h - 20, w * 0.36)) or w) or AN.NARROW
  do
    local hit, hov = D.nhit("##anw", x + 272, ry, 28, 18, wide and "Narrow: without the stereo picture" or "Wide: with the stereo picture")
    r.ImGui_DrawList_AddRectFilled(dl, x + 272, ry, x + 300, ry + 18, wide and GREY or hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
    local c, cx, cy = wide and 0x141414FF or 0xB4B4B4FF, x + 286, ry + 9
    r.ImGui_DrawList_AddQuad(dl, cx, cy - 6, cx + 6, cy, cx, cy + 6, cx - 6, cy, c, 1.2)
    r.ImGui_DrawList_AddLine(dl, cx, cy - 3, cx, cy + 3, c, 1.2)
    if hit then if big then AN.bigw = not wide else M.tset(tr, i, 3, wide and 0 or 1, "analyzer width") end end
  end
  -- the spectrum, the strip under it on the same scale, and the meter of it all
  local x0, x1 = x + 6, x + nw - 6
  local my = y + h - 19
  local y0, all = ry + 23, my - 8 - (ry + 23)
  local sh = math.floor(H.clamp(all * 0.3, 34, big and 240 or 78))
  local y1 = y0 + math.max(30, all - sh - 13)
  local c0, c1 = y1 + 13, y1 + 13 + sh
  local gw, gh = x1 - x0, y1 - y0
  local function fx(f) return x0 + gw * math.log(f / 20, 1000) end
  local function glass(ax, ay, bx, by)             -- (the Hardware look: a screen of green glass)
    if not (M.LK and M.LK.screen(dl, ax, ay, bx, by, true)) then r.ImGui_DrawList_AddRectFilled(dl, ax, ay, bx, by, 0x0B0B0BFF, 2) end
  end
  glass(x0, y0, x1, y1)
  glass(x0, c0, x1, c1)
  for dec = 1, 4 do
    for m = 1, 9 do
      local f = m * 10 ^ dec
      if f > 20 and f < 20000 then
        local c, q = m == 1 and 0x2C2C2CFF or 0x181818FF, fx(f)
        r.ImGui_DrawList_AddLine(dl, q, y0, q, y1, c, 1)
        r.ImGui_DrawList_AddLine(dl, q, c0, q, c1, c, 1)
      end
    end
  end
  for _, e in ipairs({ { 50, "50" }, { 100, "100" }, { 200, "200" }, { 500, "500" }, { 1000, "1k" }, { 2000, "2k" }, { 5000, "5k" }, { 10000, "10k" } }) do
    text(fx(e[1]) - tw(e[2], 9) / 2, y1 + 1, e[2], 0x8A8A8AFF, 9)
  end
  for d = -96, -12, 12 do
    local q = y1 - M.spec_y(d) * gh
    if d % 24 == 0 then r.ImGui_DrawList_AddLine(dl, x0, q, x1, q, 0x202020FF, 1); text(x0 + 3, q - 11, tostring(d), 0x5A5A5AFF, 9) end
  end
  D.tiltkey(dl, x1, y0, y1)
  local hit, hov = D.nhit("##anspec", x0, y0, gw, gh)
  if hit and hold and b then r.gmem_write(b + 8, rd(b + 8) + 1) end
  local _, hov2 = D.nhit("##ancorr", x0, c0, gw, sh)
  local NB, NC = AN.NB, AN.NC
  local function lean(j) return M.spec_lean((j + 0.5) / 2 - 0.5) end
  local A, B = {}, {}
  if live then
    for j = 0, NB - 1 do A[j], B[j] = rd(b + 10 + j), rd(b + 266 + j) end
    r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
    local function curve(get, col, fill, thick)
      local a = r.new_array(NB * 2)
      local px, py
      for j = 0, NB - 1 do
        local sx, sy = x0 + gw * (j + 0.5) / NB, y1 - M.spec_y(get(j) + lean(j)) * gh
        a[j * 2 + 1], a[j * 2 + 2] = sx, sy
        if fill and j % 2 == 0 then
          if px and math.min(py, sy) < y1 then r.ImGui_DrawList_AddQuadFilled(dl, px, py, sx, sy, sx, y1, px, y1, al(col, fill)) end
          px, py = sx, sy
        end
      end
      r.ImGui_DrawList_AddPolyline(dl, a, col, 0, thick or 1.3)
    end
    local function one(o) return function(j) return rd(b + o + j) end end
    if mode == 0 then
      if hold then curve(function(j) return math.max(rd(b + 522 + j), rd(b + 778 + j)) end, 0x9A9A9AFF, nil, 1) end
      curve(function(j) return math.max(A[j], B[j]) end, OR, 0.22)
    else
      if hold then curve(one(778), al(BL, 0.45), nil, 1); curve(one(522), al(OR, 0.45), nil, 1) end
      curve(function(j) return B[j] end, BL, 0.13)
      curve(function(j) return A[j] end, OR, 0.13)
    end
    r.ImGui_DrawList_PopClipRect(dl)
  end
  -- correlation per band: up and green is fine, down and red is lost in mono
  local mid = (c0 + c1) / 2
  r.ImGui_DrawList_AddLine(dl, x0, mid, x1, mid, 0x4A4A4AFF, 1)
  if live then
    for j = 0, NC - 1 do
      local c = rd(b + 1034 + j)
      if c < 1.5 then
        local lv = -150
        for k = math.floor(j * NB / NC), math.floor((j + 1) * NB / NC) do if k < NB then lv = math.max(lv, A[k], B[k]) end end
        if lv > -100 then
        local a = H.clamp((lv + lean(j * NB / NC) + 95) / 30, 0.12, 1)     -- (what is hardly there, hardly shown)
        local q0, q1 = x0 + gw * j / NC, x0 + gw * (j + 1) / NC - 1
        local yy = mid - c * (sh / 2 - 2)
        if math.abs(yy - mid) < 1 then yy = mid - 1 end
        r.ImGui_DrawList_AddRectFilled(dl, q0, math.min(mid, yy), q1, math.max(mid, yy), al(ccol(c), a * 0.85))
        end
      end
    end
  end
  text(x0 + 3, c0 + 1, "+1", 0x7A7A7AFF, 9)
  text(x0 + 3, c1 - 12, "-1", 0x7A7A7AFF, 9)
  -- under the mouse: the same place in both
  if hov or hov2 then
    local mx, mouse_y = r.ImGui_GetMousePos(X)
    local u = H.clamp((mx - x0) / gw, 0, 0.9999)
    r.ImGui_DrawList_AddLine(dl, mx, y0, mx, y1, 0xFFFFFF50, 1)
    r.ImGui_DrawList_AddLine(dl, mx, c0, mx, c1, 0xFFFFFF50, 1)
    local s1, s2, c = hz(20 * 1000 ^ u), nil, nil
    if live then
      local j, k = math.floor(u * NB), math.floor(u * NC)
      local va, vb = A[j], B[j]
      local function d(v) return v < -120 and "-inf" or ("%.1f"):format(v) end
      s1 = s1 .. (mode == 0 and ("   %s dB"):format(d(math.max(va, vb))) or mode == 1 and ("   L %s   R %s dB"):format(d(va), d(vb)) or ("   M %s   S %s dB"):format(d(va), d(vb)))
      c = rd(b + 1034 + k)
      if c < 1.5 then
        local m = rd(b + 1082 + k)
        s2 = ("phase %+.2f   in mono %s dB"):format(c, m < -40 and "-inf" or ("%.1f"):format(m > -0.05 and 0 or m))
      end
    end
    local bw = math.max(tw(s1), s2 and tw(s2) or 0) + 10
    local bx = mx > x0 + gw / 2 and x0 + 4 or x1 - bw - 4
    local by = y0 + 17
    r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + (s2 and 29 or 16), 0x000000C8, 3)
    text(bx + 5, by + 2, s1, 0xE6E6E6FF)
    if s2 then text(bx + 5, by + 15, s2, ccol(c)) end
  end
  -- all of it in one
  local cor = live and rd(b + 5) or 2
  local mx0, mx1 = x0 + 34, x1 - 32
  text(x0, my + 1, "Phase", 0x9A9A9AFF, 11)
  r.ImGui_DrawList_AddRectFilled(dl, mx0, my + 4, mx1, my + 11, 0x0B0B0BFF, 2)
  local mm = (mx0 + mx1) / 2
  if cor < 1.5 then
    local q = mm + cor * (mx1 - mx0) / 2
    r.ImGui_DrawList_AddRectFilled(dl, math.min(mm, q), my + 4, math.max(mm, q), my + 11, al(ccol(cor), 0.55))
    r.ImGui_DrawList_AddRectFilled(dl, H.clamp(q - 1.5, mx0, mx1 - 3), my + 2, H.clamp(q - 1.5, mx0, mx1 - 3) + 3, my + 13, ccol(cor), 1)
    text(mx1 + 5, my + 1, ("%+.2f"):format(cor), ccol(cor), 11)
  end
  r.ImGui_DrawList_AddLine(dl, mm, my + 2, mm, my + 13, 0x6A6A6AFF, 1)
  D.nhit("##anall", x0, my - 2, gw, 17, "How well left and right go together, over everything\n+1: the same (mono). Around 0: wide. Below 0: parts of it vanish in mono")
  if not live then
    local s = not r.TrackFX_GetEnabled(tr, i) and "Bypassed" or "Waiting for sound"
    text(x0 + (gw - tw(s, 11)) / 2, y0 + gh / 2 - 6, s, 0x6A6A6AFF, 11)
  end
  if not wide then return end
  -- the stereo picture: mono stands upright, left leans left, out of phase lies flat
  local px0, px1, py0, py1 = x + nw + 2, x + w - 6, ry, y + h - 24
  local cx, cy, R = (px0 + px1) / 2, (py0 + py1) / 2, math.min(px1 - px0, py1 - py0) / 2 - 4
  glass(px0, py0, px1, py1)
  r.ImGui_DrawList_AddQuad(dl, cx, cy - R, cx + R, cy, cx, cy + R, cx - R, cy, 0x2C2C2CFF, 1)
  r.ImGui_DrawList_AddLine(dl, cx, cy - R, cx, cy + R, 0x242424FF, 1)
  r.ImGui_DrawList_AddLine(dl, cx - R, cy, cx + R, cy, 0x242424FF, 1)
  r.ImGui_DrawList_AddLine(dl, cx - R / 2, cy - R / 2, cx + R / 2, cy + R / 2, 0x1C1C1CFF, 1)
  r.ImGui_DrawList_AddLine(dl, cx + R / 2, cy - R / 2, cx - R / 2, cy + R / 2, 0x1C1C1CFF, 1)
  text(cx - R / 2 - 13, cy - R / 2 - 13, "L", 0x8A8A8AFF, 11)
  text(cx + R / 2 + 6, cy - R / 2 - 13, "R", 0x8A8A8AFF, 11)
  if live then
    local NG, pk, dot = AN.NG, 0, big and 1.4 or 0.8
    local L, Q = {}, {}
    for k = 0, NG - 1 do
      local a, c = rd(b + 1200 + 2 * k), rd(b + 1201 + 2 * k)
      L[k], Q[k] = a, c
      pk = math.max(pk, math.abs(a) + math.abs(c))
    end
    -- (zoomed so soft sound fills it too: at once out, slowly in)
    st.z = math.max(pk, (st.z or 0) * 0.985, 0.002)
    local s, wp, col = R / st.z, rd(b + 9), cor < 1.5 and ccol(cor) or GREY
    for n = 0, NG - 1 do
      local k = (wp + n) % NG                       -- (the oldest first, and faintest)
      local a, c = L[k], Q[k]
      if a ~= 0 or c ~= 0 then
        local qx, qy = cx + (c - a) * s, cy - (a + c) * s
        r.ImGui_DrawList_AddRectFilled(dl, qx - dot, qy - dot, qx + dot, qy + dot, al(col, 0.2 + 0.7 * n / NG))
      end
    end
  end
  D.nhit("##angon", px0, py0, px1 - px0, py1 - py0, "The stereo picture. A line standing up: mono. A round cloud: wide\nLeaning to L or R: louder there. Lying flat: out of phase\nIt zooms by itself, so soft sound fills it too")
  -- left against right
  local bx0, bx1 = px0 + 14, px1 - 14
  text(px0, my + 1, "L", 0x9A9A9AFF, 11)
  text(px1 - 6, my + 1, "R", 0x9A9A9AFF, 11)
  r.ImGui_DrawList_AddRectFilled(dl, bx0, my + 4, bx1, my + 11, 0x0B0B0BFF, 2)
  local bm, tip = (bx0 + bx1) / 2, "Which side is louder"
  if live and cor < 1.5 then
    local d = H.clamp(rd(b + 7) - rd(b + 6), -99, 99)
    local q = bm + H.clamp(d / 12, -1, 1) * (bx1 - bx0) / 2
    r.ImGui_DrawList_AddRectFilled(dl, math.min(bm, q), my + 4, math.max(bm, q), my + 11, al(GREY, 0.4))
    r.ImGui_DrawList_AddRectFilled(dl, H.clamp(q - 1.5, bx0, bx1 - 3), my + 2, H.clamp(q - 1.5, bx0, bx1 - 3) + 3, my + 13, GREY, 1)
    tip = math.abs(d) < 0.05 and "Left and right are equally loud" or ("%s is %.1f dB louder"):format(d < 0 and "Left" or "Right", math.abs(d))
  end
  r.ImGui_DrawList_AddLine(dl, bm, my + 2, bm, my + 13, 0x6A6A6AFF, 1)
  D.nhit("##anbal", px0, my - 2, px1 - px0, 17, tip)
end
return AN
