-- The drum engine: sixteen pads in one plug-in.
--
-- Returns the JSFX as text. The sliders are sixteen times the same list, so they
-- are written out here instead of by hand. core/drum.lua installs it and talks to
-- it; nothing else needs to know how it works.

local M = {}

M.FILE = "TK_Kit_Maker_Drum_Engine.jsfx"
M.NAME = "TK Kit Maker Drum Engine"
-- The same shared memory as the sequencer, which stays below 10000: a script can
-- only be attached to one at a time.
M.GMEM = "TKKitMakerSeq"
M.VERSION = 2

-- What every pad has. The order is the order of the parameters, so new ones go
-- at the end or old projects read the wrong value.
M.PAD = {
  { "Volume", "0<-60,12,0.1>" },
  { "Pan", "0<-100,100,1>" },
  { "Pitch", "0<-48,48,0.01>" },
  { "Start", "0<0,1,0.0000001>" },
  { "End", "1<0,1,0.0000001>" },
  { "Attack", "0<0,2000,0.1>" },
  { "Decay", "15000<0,15000,0.1>" },
  { "Sustain", "0<-60,0,0.1>" },
  { "Release", "0<0,2000,0.1>" },
  { "Play", "0<0,3,1{One-shot,Gate,One-shot reversed,Gate reversed}>" },
  { "Choke", "0<0,8,1{Off,1,2,3,4,5,6,7,8}>" },
  { "Filter", "0<-100,100,0.1>" },
  { "Resonance", "0<0,100,0.1>" },
  { "Drive", "0<0,100,0.1>" },
  { "Output", "0<0,15,1{1/2,3/4,5/6,7/8,9/10,11/12,13/14,15/16,17/18,19/20,21/22,23/24,25/26,27/28,29/30,31/32}>" },
}
M.PADS = 16
M.PAD_PARAMS = #M.PAD
-- What belongs to the whole engine, with its slider number. Pads start at slider
-- 17, so there is room here for more without old projects reading wrong values.
M.GLOBAL = {
  { 1, "vol=0<-60,12,0.1>", "Volume" },
  { 2, "basenote=36<0,112,1>", "First Note" },
  { 3, "velg=-60<-60,0,0.1>", "Gain At Lowest Velocity" },
  { 4, "voices=48<1,64,1>", "Voices" },
  { 6, "chokems=5<0.1,100,0.1>", "Choke Fade" },
  -- Turned by one after a pad got another file. The files themselves are no
  -- parameter, and REAPER only looks at a plug-in again when one has moved.
  { 15, "edits=0<0,1000,1>", "-Edits" },
  { 16, "id=0<0,48,1>", "-Id" },
}
M.FIRST_PAD = 17

-- Values that count for one hit only, sent as controllers just before its note.
-- The channel is the pad, so pads that sound at the same moment do not mix up.
-- 64 is "leave it as the pad has it"; attack and release use 0 for that.
M.CC = { pitch = 102, pan = 103, volume = 104, attack = 105, release = 106, filter = 107 }

-- Parameter index, counted from 0, of a pad (1..16), or with pad 0 of the whole
-- engine. REAPER numbers the sliders that exist, so the free ones do not count.
function M.param(pad, name)
  for i, p in ipairs(pad == 0 and M.GLOBAL or M.PAD) do
    if pad == 0 then
      if p[3] == name then return i - 1 end
    elseif p[1] == name then
      return #M.GLOBAL + (pad - 1) * M.PAD_PARAMS + i - 1
    end
  end
end

-- One hit's value as a controller number and value.
function M.step_cc(kind, value)
  local v
  if kind == "pitch" then v = 64 + value
  elseif kind == "pan" then v = 64 + value * 0.63
  elseif kind == "volume" then v = 64 + value * 2
  elseif kind == "filter" then v = 64 + value * 0.63
  else v = 1 + 126 * (math.max(0, value) / 2000) ^ (1 / 3) end
  return M.CC[kind], math.max(0, math.min(127, math.floor(v + 0.5)))
end

local CODE = [==[
options:gmem=TKKitMakerSeq gfx_idle no_meter maxmem=128000000
in_pin:none
@OUTS@

@init
ext_tail_size = -1;
NP = 16;  NPP = 15;  FIRST = 17;                   // pads, parameters of a pad, its first slider
NV = 64;  VS = 40;  NR = 56;  RS = 32;             // voices, sample records
VO = 0;  PP = 3000;  RC = 4000;  PS = 6000;  PN = 6100;  HC = 6300;  UB = 6400;  HIT = 6500;  PK = 6600;
XBL = 10000;  XBR = 12100;  TMP = 14500;             // a stretch of one voice; room to read many channels
MAXB = 66000;  OB = 100000;                        // sixteen stereo outputs
SC = OB + 16 * 2 * MAXB;  PH = 2560;               // converting to the project's rate: 64 taps from PH places
HEAP = SC + (PH + 1) * 64 + 1000;                  // the samples
GD = 80;                                           // silence round a sample, so reading never needs a check
// a voice: 0 stage (0 off, 1 attack, 2 decay, 3 release, 4 last ms of a cut, 5 last ms at the end), 1 pad,
// 2 place, 3 rate, 4 velocity gain, 5 envelope, 6 direction, 7 age, 8 record, 9 pitch, 10 pan, 11 volume,
// 12 / 13 the cut's factor and step, 14 samples left, 15 past its end, 16 attack step, 17 release, 18 / 19 the
// release's level and whether it decays, 20 its length, 21 / 22 gain now, 23..26 filter, 27 / 28 first and last
// frame, 29 filter move
// a record: 0 state (0 free, 1 loading, 2 in use, 3 let go), 1 frames, 2 channels, 3 rate, 4 levels, 5.. where
// each level starts, 12.. how long it is, 19 first word, 20 words, 21 since when let go, 22 converted to twice the
// project's rate, 23 / 24 frames and rate of the file itself, 25 its file is gone
memset(VO, 0, NV * VS);
p = 0;  loop(NP, k = 0;  loop(8, PN[p * 8 + k] = k < 3 || k == 5 ? 64 : 0;  k += 1);  p += 1);
// (REAPER runs this again at a new sample rate and for a render: the samples stay)
!made ? (
  made = 1;  memset(RC, 0, NR * RS);  memset(PS, 0, NP);
  ldr = 0;  ldh = 0;  age = 0;  slot = 0;  wt = 0;  mynr = 0;  tin = 0;  tout = 0;  maxr = HEAP;
);
// the half-rate filter (every other tap is 0)
k = 0;  sum = 0;
loop(16,
  x = 2 * k + 1;  w = $pi * x / 33;
  HC[k] = sin($pi * x / 2) / ($pi * x) * (0.42 + 0.5 * cos(w) + 0.08 * cos(2 * w));
  sum += HC[k];  k += 1;
);
k = 0;  loop(16, HC[k] *= 0.25 / sum;  k += 1);

// the table for a file of rate a, played at rate b
function conv_make(a, b) local(g, x, t, p, o, k, w, cut, sum) (
  a != tin || b != tout ? (
    tin = a;  tout = b;
    g = b;  x = a;  while(x > 0.5) ( t = g % x;  g = x;  x = t; );
    cnum = a / g;  cden = b / g;  cpl = min(cden, PH);
    cut = min(1, b * 0.5 / a);  p = 0;
    loop(cpl + 1,
      o = SC + p * 64;  sum = 0;  k = 0;
      loop(64,
        x = k - 31 - p / cpl;  w = $pi * x / 32;
        x = abs(x) < 0.0000001 ? cut : sin($pi * cut * x) / ($pi * x);
        x *= abs(w) >= $pi ? 0 : 0.42 + 0.5 * cos(w) + 0.08 * cos(2 * w);
        o[k] = x;  sum += x;  k += 1;
      );
      k = 0;  loop(64, o[k] /= sum;  k += 1);
      p += 1;
    );
  );
);

//---------------------------------------------------------------- the samples
// A sample is turned into twice the project's rate when it is loaded, with a long filter. At its own pitch a
// hit then needs no interpolation at all, and at another pitch the short one is good enough.
// It goes into a place of its own and the pad is only pointed at it once it is there. What still
// sounds goes on with the old one, so changing a sample under a running beat neither clicks nor cuts.
// Pads that play the same file (a sliced loop) share it.

function rec_words(n, c) local(s) (              // room for a sample and its half rates
  s = 0;
  loop(6, s += (n + 2 * GD) * c;  n = floor((n + 1) / 2));
  s;
);
// first gap between the records that is large enough
function room(words) local(at, k, q, again) (
  at = HEAP;  again = 1;
  while(again) (
    again = 0;  k = 0;
    loop(NR,
      q = RC + k * RS;
      q[0] > 0 && at < q[19] + q[20] && at + words > q[19] ? ( at = q[19] + q[20];  again = 1; );
      k += 1;
    );
  );
  at + words < __memtop() - 65536 ? at : 0;
);
function rec_free() local(k, q) (
  q = 0;  k = 1;                                  // (record 0 stays empty: 0 is "no sample")
  loop(NR - 1, !q && RC[k * RS] == 0 ? q = RC + k * RS;  k += 1);
  q;
);
function rec_path(q) ( 200 + (q - RC) / RS; );
// records nobody points at and nothing sounds from any more
function sweep(now) local(k, q, p, v, used) (
  k = 1;
  loop(NR - 1,
    q = RC + k * RS;
    q == ldr ? 0 : q[0] == 2 ? (
      used = 0;  p = 0;  loop(NP, PS[p] == q ? used = 1;  p += 1);
      !used ? ( q[0] = 3;  q[21] = now; );
    ) : q[0] == 3 && now - q[21] > 0.5 ? (
      used = 0;  v = VO;  loop(NV, v[0] > 0 && v[8] == q ? used = 1;  v += VS);
      !used ? q[0] = 0;
    );
    k += 1;
  );
);
function point(p, q) (
  PS[p] = q;  q ? q[0] = 2;
  pst[p] = q ? 2 : (strlen(100 + p) > 0 ? -1 : 0);
  chg[p] += 1;
);
function ld_stop() ( ldh > 0 ? file_close(ldh);  ldh = 0; );
// was it made for another project rate than the one of now?
function stale(q) ( q[22] && !q[25] && q[3] != srate * 2; );
// opens the file of pad p; sets the pad at once when the file is already here
function ld_open(p) local(k, q, h, n, c, w, at, wr, e) (
  ld_stop();  ldr ? ( ldr[0] == 1 ? ldr[0] = 0;  ldr = 0; );
  ldp = p;  pst[p] = 1;  q = 0;  k = 1;
  strlen(100 + p) > 0 ? (
    loop(NR - 1,
      // (asked again for what it has: read afresh, the file may have been changed)
      RC[k * RS] >= 2 && RC + k * RS != PS[p] && !stale(RC + k * RS) && strcmp(200 + k, 100 + p) == 0 ? q = RC + k * RS;
      k += 1;
    );
    q ? point(p, q) : (
      h = file_open(100 + p);  ldr = 0;
      h > 0 ? (
        fch = 0;  fsr = 0;  file_riff(h, fch, fsr);
        fch > 0 && fsr > 0 ? (
          n = floor(file_avail(h) / fch);  c = min(fch, 2);
          // (a long file stays as it is: too much memory, and not a drum)
          ov = n < 20 * fsr;  rto = ov ? srate * 2 : fsr;  wr = ov ? (n + 2 * GD) * c : 0;
          e = ov ? max(1, floor(n * rto / fsr)) : n;
          w = rec_words(e, c);  at = room(w + wr);  q = rec_free();
          n > 0 && at > 0 && q > 0 ? (
            q[1] = e;  q[2] = c;  q[3] = rto;  q[4] = 1;  q[19] = at;  q[20] = w + wr;
            q[5] = at + GD * c;  q[12] = e;  q[22] = ov;  q[23] = n;  q[25] = 0;  q[24] = fsr;
            q[0] = 1;                               // (last: from here the place is taken)
            strcpy(rec_path(q), 100 + p);
            memset(at, 0, GD * c);  maxr = max(maxr, at + w + wr);
            raw = ov ? at + w + GD * c : q[5];  memset(raw - GD * c, 0, GD * c);  keep = w;
            ldr = q;  ldh = h;  fl = 0;  mlv = 0;  mo = 0;
          );
        );
        !ldr ? file_close(h);
      );
      // (a sample that is only to be made again for a new rate stays when its file is gone)
      !ldr ? ( h = PS[p];  h && stale(h) && strcmp(rec_path(h), 100 + p) == 0 ? ( h[25] = 1;  point(p, h); ) : point(p, 0); );
    );
  ) : point(p, 0);
);
// some more of it, for about ms milliseconds (0: all): first the file, then its half rates
function ld_step(ms) local(t0, go, n, got, c, d, s, b, sb, db, dn, a, k, q, e, x) (
  t0 = time_precise();  go = 1;
  while(ldr && go) (
    b = ldr[5];  c = ldr[2];
    ldh > 0 ? (
      n = min(ldr[23] - fl, 32768);
      fch <= 2 ? got = floor(file_mem(ldh, raw + fl * c, n * c) / c)
      : (
        n = min(n, floor(65536 / fch));  got = floor(file_mem(ldh, TMP, n * fch) / fch);
        s = TMP;  d = raw + fl * 2;  loop(got, d[0] = s[0];  d[1] = s[1];  d += 2;  s += fch);
      );
      fl += got;
      got < n || fl >= ldr[23] ? (
        ld_stop();  memset(raw + fl * c, 0, GD * c);
        ldr[23] = fl;  ldr[1] = ov ? max(1, floor(fl * ldr[3] / ldr[24])) : fl;  ldr[12] = ldr[1];
        fl > 0 ? ( mo = 0;  ov ? ( mlv = 0;  conv_make(ldr[24], ldr[3]); ) : ( mlv = 1;  point(ldp, ldr); ); ) : ( ldr[0] = 0;  ldr = 0;  point(ldp, 0); );
      );
    ) : mlv == 0 ? (
      n = min(ldr[1] - mo, 1024);  d = b + mo * c;
      loop(n,
        a = mo * cnum;  k = floor(a / cden);  a -= k * cden;
        cpl < cden ? a = floor(a / cden * cpl + 0.5);
        s = raw + k * c;
        a == 0 && tin <= tout * 0.5 ? loop(c, d[0] = s[0];  d += 1;  s += 1)   // (exactly on a frame of the file)
        : (
          a = SC + a * 64;  s -= 31 * c;
          loop(c,
            q = s;  e = a;  x = 0;
            loop(16, x += q[0] * e[0] + q[c] * e[1] + q[2 * c] * e[2] + q[3 * c] * e[3];  q += 4 * c;  e += 4);
            d[0] = x;  d += 1;  s += 1;
          );
        );
        mo += 1;
      );
      // the pad can have it: the lower rates are only for hits well above their own pitch
      mo >= ldr[1] ? ( mo = 0;  mlv = 1;  ldr[20] = keep;  memset(b + ldr[1] * c, 0, GD * c);  point(ldp, ldr); );
    ) : (
      sb = ldr[4 + mlv];  db = sb + (ldr[11 + mlv] + 2 * GD) * c;  dn = floor((ldr[11 + mlv] + 1) / 2);
      mlv > 5 || dn < 32 ? ldr = 0 : (
        mo == 0 ? ( ldr[5 + mlv] = db;  ldr[12 + mlv] = dn;  memset(db - GD * c, 0, GD * c); );
        n = min(dn - mo, 2048);
        s = sb + mo * 2 * c;  d = db + mo * c;  e = 2 * c;
        loop(n,
          loop(c,
            a = s[0] * 0.5;  q = c;  k = 0;
            loop(16, a += (s[q] + s[-q]) * HC[k];  q += e;  k += 1);
            d[0] = a;  d += 1;  s += 1;
          );
          s += c;
        );
        mo += n;
        mo >= dn ? ( memset(db + dn * c, 0, GD * c);  ldr[4] = mlv + 1;  mlv += 1;  mo = 0; );
      );
    );
    ms > 0 && time_precise() - t0 > ms * 0.001 ? go = 0;
  );
);
pst = 6700;  chg = 6720;  want = 6740;             // per pad: status, changes, a file to fetch
hseen = 6760;  let = 6780;  SV = 6800;                         // per pad: hits asked for by the window, samples until it is let go

//---------------------------------------------------------------- playing
// voice v gets out of the way in s samples, without a click
function cut(v, s) (
  s = max(1, floor(s));
  v[0] = 4;  v[12] = exp(-4.6 / s);
  v[13] = -(1 - v[12]) * v[5] * 0.0100518 / 0.9899482;  v[14] = s;
);
function release(v) (
  v[19] = v[0] == 2;  v[18] = v[5];  v[20] = max(1, floor(max(v[17], srate * 0.001)));
  v[14] = v[20];  v[0] = 3;
);
// voice v from sample a to b of the block
function voice(v, a, b) local(i, n, m, pad, q, st, env, em, ea, pos, rate, tr, dr, dir, w, lv, lf, base, c, k, x,
  pm, rm, dm, p, f, o, j, c0, c1, c2, c3, gl, gr, tl, tv, dl, dv, pn, bl, br, bound, d, fa, g, kk, a1, a2, a3, x1, x2,
  x3, x4, lim, fs, v0, v1, v2, v3, fm, plain, l, r, ed) (
  pad = PP + v[1] * 32;  q = v[8];  i = a;  c = q[2];
  // the pad's knobs go on working while it sounds
  pn = max(-1, min(1, pad[22] + v[10]));
  tl = pad[21] * v[11] * v[4] * mvol;  tv = tl * min(1, 1 + pn);  tl *= min(1, 1 - pn);
  v[21] < 0 ? ( v[21] = tl;  v[22] = tv; );
  bl = OB + pad[17] * 2 * MAXB;  br = bl + MAXB;
  tr = min(128, 2 ^ ((pad[2] + v[9]) / 12) * q[3] / srate);
  x = max(-100, min(100, pad[20] + v[29]));  fm = abs(x) < 0.05 ? 0 : x < 0 ? 1 : 2;
  fm ? (
    // left: high notes go, from 20 kHz down to 60 Hz. right: low notes go, from 20 Hz up to 12 kHz
    w = fm == 1 ? 20000 * exp(x * 0.0580914) : 20 * exp(x * 0.0639693);
    g = tan($pi * min(w, srate * 0.45) / srate);  kk = pad[14];
    a1 = 1 / (1 + g * (g + kk));  a2 = g * a1;  a3 = g * a2;
  );
  d = pad[15];
  while(i < b && v[0] > 0) (
    n = min(b - i, 2048);  st = v[0];  env = v[5];  pos = v[2];  dir = v[6];  ed = v[15];
    rate = v[3] < 0 ? tr : v[3];
    // env = env * em + ea after each sample, for at most n of them: RS5k starts at 0 too
    st == 1 ? (
      v[16] >= 1 ? ( env = 1;  st = 2; ) : ( em = 1;  ea = v[16];  n = min(n, max(1, ceil((1 - env) / ea))); );
    );
    st == 2 ? ( abs(env - pad[7]) < 0.00001 ? ( env = pad[7];  em = 1;  ea = 0; ) : ( em = pad[6];  ea = pad[7] * (1 - em); ); );
    st == 3 ? (
      // as RS5k: a straight line down, while the decay goes on
      n = min(n, min(64, v[14]));
      v[19] ? v[18] = pad[7] + (v[18] - pad[7]) * pad[6] ^ n;
      em = 1;  ea = (v[18] * (v[14] - n) / v[20] - env) / n;
    ) : st > 3 ? ( em = v[12];  ea = v[13];  n = min(n, v[14]); );
    // not past the end of what may sound; where the file goes on after it, the last millisecond fades
    x = max(rate, tr);
    f = (dir > 0 ? v[28] < q[1] - 0.5 : v[27] > 0.5) ? min(tr * srate * 0.001, (v[28] - v[27]) * 0.25) : 0;
    lim = dir > 0 ? v[28] - f : v[27] + f;  fs = f > 0 ? f / tr : srate * 0.001;
    bound = ed ? (dir > 0 ? q[1] + 4 - pos : pos + 4) : dir > 0 ? lim - pos : pos - lim;
    n = min(n, max(1, ceil(bound / x)));
    dr = (tr - rate) / n;
    // from about 5 semitones up it plays a lower rate, and so on, so nothing folds back
    w = log(x) * 1.4426950408889634;
    lv = w - q[22] <= 0.4 ? 0 : min(q[4] - 1, floor(w + 0.6));  lf = 1 / (1 << lv);
    base = q[5 + lv];
    pm = pos * lf;  rm = rate * dir * lf;  dm = dr * dir * lf;
    dl = (tl - v[21]) / max(n, 64);  dv = (tv - v[22]) / max(n, 64);  gl = v[21];  gr = v[22];
    plain = !fm && d <= 0;
    plain ? (
      j = bl + i;  k = br - bl;
      dm == 0 && pm == floor(pm) && rm == floor(rm) ? (
        // at its own pitch: straight from the sample
        o = base + pm * c;  x = rm * c;  f = c - 1;
        loop(n,
          gl += dl;  gr += dv;
          j[0] += o[0] * env * gl;  j[k] += o[f] * env * gr;
          env = env * em + ea;  o += x;  j += 1;
        );
        pm += rm * n;
      ) : c == 2 ? (
        loop(n,
          p = floor(pm);  f = pm - p;  o = base + p * 2;
          c2 = f * f;  c3 = c2 * f;
          c0 = 0.5 * (2 * c2 - c3 - f);  c1 = 0.5 * (3 * c3 - 5 * c2 + 2);  x = 0.5 * (4 * c2 - 3 * c3 + f);  c3 = 0.5 * (c3 - c2);
          gl += dl;  gr += dv;
          j[0] += (o[-2] * c0 + o[0] * c1 + o[2] * x + o[4] * c3) * env * gl;
          j[k] += (o[-1] * c0 + o[1] * c1 + o[3] * x + o[5] * c3) * env * gr;
          env = env * em + ea;  pm += rm;  rm += dm;  j += 1;
        );
      ) : (
        loop(n,
          p = floor(pm);  f = pm - p;  o = base + p;
          c2 = f * f;  c3 = c2 * f;
          c0 = 0.5 * (2 * c2 - c3 - f);  c1 = 0.5 * (3 * c3 - 5 * c2 + 2);  x = 0.5 * (4 * c2 - 3 * c3 + f);  c3 = 0.5 * (c3 - c2);
          gl += dl;  gr += dv;
          l = (o[-1] * c0 + o[0] * c1 + o[1] * x + o[2] * c3) * env;
          j[0] += l * gl;  j[k] += l * gr;
          env = env * em + ea;  pm += rm;  rm += dm;  j += 1;
        );
      );
    ) : (
      // the sample alone, into XBL / XBR
      j = 0;
      loop(n,
        p = floor(pm);  f = pm - p;  o = base + p * c;
        c2 = f * f;  c3 = c2 * f;
        c0 = 0.5 * (2 * c2 - c3 - f);  c1 = 0.5 * (3 * c3 - 5 * c2 + 2);  x = 0.5 * (4 * c2 - 3 * c3 + f);  c3 = 0.5 * (c3 - c2);
        c == 2 ? (
          XBL[j] = o[-2] * c0 + o[0] * c1 + o[2] * x + o[4] * c3;
          XBR[j] = o[-1] * c0 + o[1] * c1 + o[3] * x + o[5] * c3;
        ) : XBL[j] = o[-1] * c0 + o[0] * c1 + o[1] * x + o[2] * c3;
        pm += rm;  rm += dm;  j += 1;
      );
      d > 0 ? (
        j = 0;  x = 1 / pad[16];
        loop(n,
          XBL[j] = (1 - 2 / (exp(2 * d * max(-8, min(8, XBL[j]))) + 1)) * x;
          c == 2 ? XBR[j] = (1 - 2 / (exp(2 * d * max(-8, min(8, XBR[j]))) + 1)) * x;
          j += 1;
        );
      );
      fm ? (
        j = 0;  x1 = v[23];  x2 = v[24];  x3 = v[25];  x4 = v[26];
        loop(n,
          v0 = XBL[j];  v3 = v0 - x2;  v1 = a1 * x1 + a2 * v3;  v2 = x2 + a2 * x1 + a3 * v3;
          x1 = 2 * v1 - x1;  x2 = 2 * v2 - x2;
          XBL[j] = fm == 1 ? v2 : v0 - kk * v1 - v2;
          c == 2 ? (
            v0 = XBR[j];  v3 = v0 - x4;  v1 = a1 * x3 + a2 * v3;  v2 = x4 + a2 * x3 + a3 * v3;
            x3 = 2 * v1 - x3;  x4 = 2 * v2 - x4;
            XBR[j] = fm == 1 ? v2 : v0 - kk * v1 - v2;
          );
          j += 1;
        );
        v[23] = x1;  v[24] = x2;  v[25] = x3;  v[26] = x4;
      );
      j = 0;  o = bl + i;  k = br + i;  r = c == 2 ? XBR : XBL;
      loop(n,
        gl += dl;  gr += dv;
        o[j] += XBL[j] * env * gl;  k[j] += r[j] * env * gr;
        env = env * em + ea;  j += 1;
      );
    );
    i += n;  pos = pm / lf;  v[2] = pos;  v[3] = tr;  v[5] = env;  v[21] = gl;  v[22] = gr;
    st == 1 ? ( env >= 0.9999999 ? ( v[5] = 1;  v[0] = 2; ); )
    : st == 2 ? v[0] = 2
    : ( v[14] -= n;  v[14] <= 0 ? v[0] = 0; );
    ed ? ( dir > 0 ? pos >= q[1] + 4 : pos <= -4 ) ? v[0] = 0;
    !ed && v[0] > 0 && (dir > 0 ? pos >= lim : pos <= lim) ? (
      v[15] = 1;
      v[0] < 4 ? ( cut(v, fs);  v[0] = 5; );
    );
  );
);
function render(a, b) local(v) (
  b > a ? ( v = VO;  loop(NV, v[0] > 0 ? voice(v, a, b);  v += VS); );
);
function note_on(p, vel) local(q, v, k, cnt, old, oa, g, s, e, n, pad) (
  q = PS[p];  pad = PP + p * 32;  n = PN + p * 8;
  HIT[p] += 1;
  q && q[0] >= 2 ? (
    // a pad of a choke group silences the group, itself too
    g = pad[11];
    g > 0 ? (
      v = VO;  loop(NV, v[0] > 0 && v[0] < 4 && PP[v[1] * 32 + 11] == g ? cut(v, choke);  v += VS);
    );
    cnt = 0;  v = VO;  loop(NV, v[0] > 0 && v[0] < 4 ? cnt += 1;  v += VS);
    while(cnt >= voices) (
      oa = 1000000000000;  old = -1;  v = VO;
      loop(NV, v[0] > 0 && v[0] < 4 && v[7] < oa ? ( oa = v[7];  old = v; );  v += VS);
      old >= 0 ? cut(old, srate * 0.002);
      cnt = old >= 0 ? cnt - 1 : 0;
    );
    // a free place, else the one nearest its end
    oa = 1000000000000;  v = VO;  k = VO;
    loop(NV, s = v[0] == 0 ? -1 : v[0] >= 4 ? v[14] : 1000000000 + v[7];  s < oa ? ( oa = s;  k = v; );  v += VS);
    v = k;  age += 1;
    // (in whole frames of the file, as RS5k)
    g = q[3] / q[24];  s = min(floor(pad[3] * q[23] + 0.5), q[23] - 1);
    e = min(q[23], max(s + 1, floor(pad[4] * q[23] + 0.5))) * g;  s *= g;
    v[1] = p;  v[6] = pad[10] ? -1 : 1;  v[2] = pad[10] ? e - g : s;  v[27] = s;  v[28] = e;
    v[3] = -1;  v[4] = velg <= -59.95 ? (vel - 1) / 126 : vg0 + (1 - vg0) * (vel - 1) / 126;
    v[5] = 0;  v[7] = age;  v[8] = q;  v[15] = 0;  v[21] = -1;
    v[9] = n[0] - 64;  v[10] = (n[1] - 64) / 63;  v[11] = 10 ^ ((n[2] - 64) / 40);
    v[16] = n[3] > 0 ? 1000 / (max(0.01, 2000 * ((n[3] - 1) / 126) ^ 3) * srate) : pad[5];
    v[17] = n[4] > 0 ? 2 * ((n[4] - 1) / 126) ^ 3 * srate : pad[8];
    v[29] = (n[5] - 64) / 0.63;
    v[23] = 0;  v[24] = 0;  v[25] = 0;  v[26] = 0;
    v[0] = 1;
  );
  n[0] = 64;  n[1] = 64;  n[2] = 64;  n[3] = 0;  n[4] = 0;  n[5] = 64;
);
function note_off(p) local(v) (
  PP[p * 32 + 9] ? ( v = VO;  loop(NV, v[1] == p && v[0] > 0 && v[0] < 3 ? release(v);  v += VS); );
);
function all_off() local(v) ( v = VO;  loop(NV, v[0] > 0 && v[0] < 4 ? cut(v, srate * 0.002);  v += VS); );

// the pads' sliders -> PP: 2 pitch, 3 / 4 start and end, 5 attack step, 6 decay factor, 7 sustain, 8 release,
// 9 listens to note-off, 10 reversed, 11 choke group, 14 filter damping, 15 / 16 drive, 17 / 18 output in use and
// asked for, 20 filter, 21 volume, 22 pan
function pads_read() local(p, s, d, x) (
  p = 0;
  loop(NP,
    s = FIRST + p * NPP;  d = PP + p * 32;
    x = slider(s);      d[21] = x <= -59.95 ? 0 : 10 ^ (x / 20);
    d[22] = slider(s + 1) * 0.01;  d[2] = slider(s + 2);  d[3] = slider(s + 3);  d[4] = slider(s + 4);
    x = slider(s + 5);  d[5] = x <= 0 ? 1 : 1000 / (x * srate);
    x = slider(s + 6);  d[6] = x <= 0 ? 0 : exp(-1000 / (x * srate));   // (the time to 1/e, as RS5k's)
    x = slider(s + 7);  d[7] = x <= -59.95 ? 0 : 10 ^ (x / 20);
    d[8] = slider(s + 8) * 0.001 * srate;
    x = slider(s + 9);  d[9] = x == 1 || x == 3;  d[10] = x >= 2;
    d[11] = slider(s + 10);  d[20] = slider(s + 11);
    d[14] = 1.414 - slider(s + 12) * 0.01314;
    x = slider(s + 13) * 0.01;  d[15] = x <= 0 ? 0 : 0.02 + 14 * x * x;
    x = d[15];  d[16] = x > 0 ? 1 - 2 / (exp(2 * x) + 1) : 1;
    d[18] = slider(s + 14);
    p += 1;
  );
);

@slider
mvol = vol <= -59.95 ? 0 : 10 ^ (vol / 20);
vg0 = 10 ^ (velg / 20);
choke = max(1, chokems * 0.001 * srate);
pads_read();

@block
// (values that came along with a file: read here, on the thread that uses them)
anew ? ( anew = 0;  pads_read(); );
// which outputs are there, and which are in use
memset(UB, 0, 16);  p = 0;
loop(NP, d = PP + p * 32;  d[17] = d[18] * 2 + 1 < num_ch ? d[18] : 0;  UB[d[17]] = 1;  p += 1);
v = VO;  loop(NV, v[0] > 0 ? UB[PP[v[1] * 32 + 17]] = 1;  v += VS);
nb = 0;  p = 0;
loop(16,
  UB[p] ? ( memset(OB + p * 2 * MAXB, 0, samplesblock);  memset(OB + (p * 2 + 1) * MAXB, 0, samplesblock);  UB[16 + nb] = p;  nb += 1; );
  p += 1;
);
seg = 0;
// hits from the window: [10] a new number, [11] velocity (0: let go), [12] seconds until it is let go (0: not by
// itself), [13..18] the values for this hit, as controllers
slot > 0 ? (
  p = 0;
  loop(NP,
    d = gb + 100 + p * 1100;
    let[p] > 0 ? ( let[p] -= samplesblock;  let[p] <= 0 ? note_off(p); );
    gmem[d + 10] != hseen[p] ? (
      hseen[p] = gmem[d + 10];  let[p] = 0;
      gmem[d + 11] > 0 ? (
        k = 0;  loop(6, PN[p * 8 + k] = gmem[d + 13 + k];  k += 1);
        note_on(p, min(127, gmem[d + 11]));
        let[p] = gmem[d + 12] > 0 ? max(1, gmem[d + 12] * srate) : 0;
      ) : note_off(p);
    );
    p += 1;
  );
);
while(midirecv(off, m1, m2, m3)) (
  off = min(max(off, 0), samplesblock);
  off > seg ? ( render(seg, off);  seg = off; );
  m0 = m1 & 0xF0;  p = m2 - basenote;
  (m0 == 0x90 || m0 == 0x80) && p >= 0 && p < NP ? (
    m0 == 0x90 && m3 > 0 ? note_on(p, m3) : note_off(p);
    midisend(off, m1, m2, m3);                      // a pad of this kit may be another instrument, further on
  ) : m0 == 0xB0 && m2 >= 102 && m2 <= 107 ? PN[(m1 & 15) * 8 + m2 - 102] = m3
  : (
    m0 == 0xB0 && (m2 == 123 || m2 == 120) ? all_off();
    midisend(off, m1, m2, m3);
  );
);
render(seg, samplesblock);
si = 0;

@sample
k = 0;
loop(nb,
  p = UB[16 + k];  o = OB + p * 2 * MAXB + si;
  p ? ( spl(p * 2) += o[0];  spl(p * 2 + 1) += o[MAXB]; ) : ( spl0 += o[0];  spl1 += o[MAXB]; );
  k += 1;
);
si += 1;

@serialize
sver = 1;  file_var(0, sver);
zp = 0;  loop(NP, file_string(0, 100 + zp);  zp += 1);
file_avail(0) >= 0 ? (
  zp = 0;
  loop(NP,
    zq = PS[zp];
    (zq ? strcmp(rec_path(zq), 100 + zp) != 0 : strlen(100 + zp) > 0) || (ldr && ldp == zp) ? ( ld_open(zp);  ld_step(0); )
    : !zq ? pst[zp] = 0;
    strlen(100 + zp) == 0 && zq ? point(zp, 0);
    chg[zp] += 1;
    zp += 1;
  );
);

@gfx
// A place of its own in gmem (10000 + slot * 20000), as the Bit Sampler does it: the Id slider says
// which, a copy of the plug-in takes another one by itself, and a project opened again keeps its own.
// (a function, for its own k, p, v ..: the audio thread works with those names at the same moment)
function ui() local(k, x, p, g, q, v) (
  now = time_precise();
  slot > 0 && gmem[gb + 1] != mynr ? ( slot = 0;  wt = 0; );
  slot <= 0 ? (
    k = id >= 1 && id < 48 ? floor(id + 0.5) : 0;
    k > 0 && gmem[10000 + k * 20000 + 1] > 0 ? (
      x = gmem[10000 + k * 20000];
      wt == 0 ? ( wt = 1;  wh = x;  wt0 = now; )
      : x != wh ? k = 0
      : ( wt += 1;  wt > 8 && now - wt0 > 0.3 ? wt = -1; );
      k > 0 && wt > 0 ? k = -1;
    );
    k == 0 ? (
      k = 1;
      while(k < 48 && gmem[10000 + k * 20000 + 1] != 0 && abs(now - gmem[10000 + k * 20000]) < 10) ( k += 1; );
    );
    k > 0 ? (
      gmem[9000] += 1;  mynr = gmem[9000];  wt = 0;  gb = 10000 + k * 20000;  slot = k;   // (gb first: the audio thread looks at slot)
      gmem[gb + 1] = mynr;
      p = 0;  loop(NP, g = gb + 100 + p * 1100;  gmem[g] = 0;  gmem[g + 2] = 0;  want[p] = 0;  gmem[g + 10] = 0;  hseen[p] = 0;  chg[p] += 1;  p += 1);
    );
  );
  slot > 0 ? (
    gmem[gb] = now;  gmem[gb + 2] = @VERSION@;
    id != slot ? ( id = slot;  sliderchange(id); );
    // a file asked for: [0] a new number, [1] the length of its path, [20..] the path; [2] answers. What has to go
    // along with it without REAPER making an undo point of it: [1050] which (1 volume, 2 start, 4 end), [1051..] the values
    !ldr ? (
      p = 0;
      while(p < NP && !ldr && time_precise() - now < 0.02) (
        g = gb + 100 + p * 1100;
        gmem[g] != want[p] ? (
          want[p] = gmem[g];
          strcpy(100 + p, "");  k = 0;
          loop(min(gmem[g + 1], 1023), str_setchar(100 + p, k, gmem[g + 20 + k]);  k += 1);
          k = 0;  loop(4, SV[p * 4 + k] = gmem[g + 1050 + k];  k += 1);
          gmem[g + 1050] = 0;
          ld_open(p);  gmem[g + 2] = want[p];
          ld_step(15);
        );
        p += 1;
      );
    ) : ld_step(20);
  );
  slot <= 0 && ldr ? ld_step(20);
  p = 0;
  loop(NP,
    q = SV + p * 4;
    q[0] && pst[p] != 1 ? (
      k = FIRST + p * NPP;  x = q[0];  q[0] = 0;
      x & 1 ? slider(k) = q[1];
      x & 2 ? slider(k + 3) = q[2];
      x & 4 ? slider(k + 4) = q[3];
      anew = 1;
    );
    p += 1;
  );
  // another project rate, for a second now: the samples are made again for it, one by one
  srate != sr0 ? ( sr0 = srate;  sr_at = now; );
  !ldr && now - sr_at > 1 ? (
    p = 0;  loop(NP, !ldr && PS[p] && stale(PS[p]) ? ld_open(p);  p += 1);
  );
  sweep(now);
  slot > 0 ? (
    // a pad: [3] status (1 coming, 2 there, -1 not found), [4] frames, [5] channels, [6] rate, [7] hits,
    // [8] place of the newest voice (-1: silent), [9] changes
    p = 0;
    loop(NP,
      g = gb + 100 + p * 1100;  q = PS[p];
      gmem[g + 3] = pst[p];  gmem[g + 4] = q ? q[23];  gmem[g + 5] = q ? q[2];  gmem[g + 6] = q ? q[24];
      gmem[g + 7] = HIT[p];  gmem[g + 8] = -1;
      gmem[g + 9] != chg[p] && gmem[g] == want[p] ? (
        gmem[g + 1] = strlen(100 + p);  k = 0;
        loop(min(strlen(100 + p), 1023), gmem[g + 20 + k] = str_getchar(100 + p, k) & 255;  k += 1);
        gmem[g + 9] = chg[p];
      );
      p += 1;
    );
    v = VO;  k = 0;  p = 0;
    memset(PK, 0, NP);
    loop(NV,
      v[0] > 0 ? ( k += 1;  x = v[1];  v[7] > PK[x] ? ( PK[x] = v[7];  gmem[gb + 100 + x * 1100 + 8] = v[2] / max(1, v[8][1]); ); );
      v += VS;
    );
    gmem[gb + 3] = k;  gmem[gb + 4] = maxr - HEAP;
  );
  gfx_w > 60 ? (
    gfx_set(0.09, 0.094, 0.1);  gfx_rect(0, 0, gfx_w, gfx_h);
    gfx_setfont(1, "Arial", 15);  gfx_set(0.85, 0.85, 0.85);  gfx_x = 14;  gfx_y = 12;
    gfx_drawstr("The drum engine of TK Kit Maker.");
    gfx_set(0.6, 0.6, 0.6);  gfx_x = 14;  gfx_y = 32;
    gfx_drawstr("Open TK Kit Maker to load samples and set the pads.");
    p = 0;
    loop(NP,
      HIT[p] != HIT[p + 32] ? ( HIT[p + 32] = HIT[p];  HIT[p + 64] = now; );
      x = max(0, 1 - (now - HIT[p + 64]) * 5);
      !PS[p] ? gfx_set(0.13, 0.135, 0.145) : gfx_set(0.22 + x * 0.73, 0.23 + x * 0.41, 0.25 - x * 0.02);
      gfx_rect(14 + (p % 4) * 34, 62 + (3 - floor(p / 4)) * 34, 30, 30);
      p += 1;
    );
  );
);
ui();
]==]

function M.source()
  local out = {
    "desc:" .. M.NAME,
    "//author: TouristKiller",
    "//tags: instrument sampler drums",
    "// TK_DRUM_ENGINE_VERSION:" .. M.VERSION,
    "// Written by TK Kit Maker (data/drum_engine_jsfx.lua); changes made here are lost.",
  }
  for _, g in ipairs(M.GLOBAL) do out[#out + 1] = ("slider%d:%s%s"):format(g[1], g[2], g[3]) end
  for pad = 1, M.PADS do
    for i, p in ipairs(M.PAD) do
      out[#out + 1] = ("slider%d:%s-Pad %d %s"):format(M.FIRST_PAD + (pad - 1) * M.PAD_PARAMS + i - 1, p[2], pad, p[1])
    end
  end
  local pins = {}
  for i = 1, 32 do pins[i] = "out_pin:" .. (i <= 2 and (i == 1 and "left" or "right") or ("output " .. i)) end
  local code = CODE:gsub("@OUTS@", table.concat(pins, "\n")):gsub("@VERSION@", tostring(M.VERSION))
  return table.concat(out, "\n") .. "\n" .. code
end

return M
