-- TK Theme Bit - Note Modulation: Bitwig 6.2's Event Modulators for MIDI notes. A library for the
-- Devices panel: the JSFX that turns a note's own modulation into parameter values, the data on the
-- notes, and the window (notes above, the modulation of one parameter below).
--
-- How it works (measured in REAPER 7.86, 2026-12-13):
--  * A note carries its modulation in its notation event ("NOTE chan pitch custom ..."). REAPER keeps
--    that event with the note: moved, transposed, quantized, copied, cut, duplicated, split on the
--    grid, glued, undone, saved. It also sends it through the track's FX just before the note itself,
--    so the JSFX needs no script while playing or rendering.
--  * The data is written in zero-width characters, so nothing shows in the notation view; a text the
--    user gave the note stays (the data goes behind it, in the same field: a note has only one).
--  * Two bits per character, 3 bytes each. REAPER dropped texts of 8000 bytes; 4000 was fine: MAXB.
--  * Every track has one "TK Bit Note Mod" (first in the chain, before the notes change). It has 32
--    outputs; a modulated parameter is linked to one of them with REAPER's parameter modulation. The
--    device's Id is in the notes too: copied to a track with another one, they do nothing there.
local r = reaper
local NM = { DESC = "TK Bit Note Mod", FILE = "TK Bit Note Mod.jsfx", LANES = 32, SLOTS = 100, MAXP = 16, MAXB = 3900 }

NM.SRC = [==[
desc:TK Bit Note Mod
//tags: modulation
// Written by TK_Theme_Bit_Note_Mod.lua (TK Theme Bit). Plays the modulation that MIDI notes carry: the
// notation event before a note holds its points per output (zero-width characters, two bits each); the
// Devices panel links the outputs to parameters. Per output the latest held note that has something for
// it is in control (in a chord: the highest of those), through Release after its end; then it goes back
// to 0. Notes and other events pass through.
// Audio items send nothing to the effects, so for those it keeps a plan: which item moves which output
// when. The panel writes it (gmem TKBitNM, the area of this track's Slot) when the items change; it is
// saved in the project, so playing and rendering need no script.
// A note can also carry operators (Bitwig's Chance, Repeats, Occurrence, Recurrence): whether it plays this
// time, and how often within its length. For the round of a looped item, and a note's length (a note-on does
// not say it), there is a second plan: the track's MIDI items and their notes with operators.
// On time: a linked parameter gets its value one audio block later. With it on, the notes wait that
// block too (REAPER compensates it when playing; live playing gets that much latency).
OUTS
slider33:id=0<0,65535,1>-Id
slider34:rel=0.3<0,5,0.001>Release (s)
slider35:early=1<0,1,1{Off,On}>On time
slider36:slot=0<0,100,1>-Slot
slider37:dice=0<0,1,1{Same every time,New every play}>Dice
slider38:fill=0<0,1,1{Off,On}>Fill
in_pin:none
out_pin:none
options:no_meter gmem=TKBitNM

@init
ext_noinit = 1;
LN = 32;  MP = 16;  PS = 5;  LS = 1 + MP * PS;  HD = 8;  VS = HD + LN * LS;  NV = 16;
raw = 0;  sym = 10000;  pend = 20000;  vox = 30000;  pt = 800000;  PN = 96;  OZ = 16;  PO = 4 + LN * LS;  PZ = PO + OZ;  pwr = 0;  qa = 100000;  qb = 400000;  QMAX = 290000;
// the plan: aev[0] its stamp, [1] events; an event: start, end (project seconds), its size, outputs, then
// per output: which, and its points as in a voice with the time in project seconds. awk: the same with
// this pass's Spread; aon: which events play. An output of 100 and up (retrigger): its points count from a
// trigger, and after them come: the triggers (-1: all the same distance), seconds per unit of the points (below
// 0: minus the units from one trigger to the next), where their times start (from the event's start), how many
// numbers of times follow here, the times (or the first one and the distance)
aev = 1100000;  awk = 1200000;  aon = 1300000;  AMX = 90000;  asz = 0;  alt = -1;
avl = 1310000;  avs = 1310100;
// operators. opl: [0] items, then per item: start, how far its source is in there, the length of a round, end
// (quarter notes), where its notes start in opl, how many; a note: start in the source, length, channel * 128 +
// pitch. rv: the notes that repeat; hs: the notes left out, whose note-off is left out too
opl = 1320000;  OMX = 8400;  hs = 1330000;  pvk = 1333000;  pvc = 1336000;  rv = 1337000;  RZ = 12;  NR = 32;  pop = 1338000;  tmp3 = 1338100;
memset(rv, 0, RZ * NR);  memset(hs, 0, 2048);  memset(pvk, 0, 2048);  memset(pvc, 0, 16);
bt = 0;  opsz = 0;  npass = 0;  lps = lpe = -1;  pva = 0;  dseed = 0;
clock = 0;  beats = 0;  na = 0;  D = 0;  tie = 0.03;  wasplay = 0;
// a voice: 0 used, 1 pitch, 2 channel, 3 start (samples), 4 start (beats), 5 held, 6 end (samples)
memset(vox, 0, VS * NV);
// what arrived for notes to come: 0 used, 1 pitch, 2 channel, 3 time, then the points. (REAPER sends a
// chord's events and notes mixed: the data of one can come before another's note)
memset(pt, 0, PZ * PN);

function two(n) local(v) ( v = 0;  loop(n, v = v * 4 + (sp < ns ? sym[sp] : 0);  sp += 1; );  v; );
// Spread: where each point of voice v lands this time
function spread(v) local(i, q, k) (
  i = 0;
  loop(LN, q = v + HD + i * LS;  k = 0;
    loop(q[0], q[5 + k * PS] > 0 ? q[2 + k * PS] = max(-1, min(1, q[2 + k * PS] + (rand(2) - 1) * q[5 + k * PS]));  k += 1; );
    i += 1; );
);
// the event in raw (len bytes): for which note, and its points
function parse(len, at) local(p, v, n, l, c, q, k, got, pch, ppi, i, mine, a, f) (
  raw[0] == 0xff && raw[1] == 0x0f && raw[2] == 'N' && raw[3] == 'O' && raw[4] == 'T' && raw[5] == 'E' ? (
    p = 7;  v = 0;
    while (p < len && raw[p] >= '0' && raw[p] <= '9') ( v = v * 10 + raw[p] - '0';  p += 1; );
    pch = v;  p += 1;  v = 0;
    while (p < len && raw[p] >= '0' && raw[p] <= '9') ( v = v * 10 + raw[p] - '0';  p += 1; );
    ppi = v;
    memset(pend, 0, LN * LS);  memset(pop, 0, OZ);
    ns = 0;  got = 0;
    while (p < len - 2) (
      raw[p] == 0xe2 && raw[p + 1] == 0x80 && raw[p + 2] >= 0x8b && raw[p + 2] <= 0x8d ? ( sym[ns] = raw[p + 2] - 0x8b;  ns += 1;  p += 3; )
      : raw[p] == 0xe2 && raw[p + 1] == 0x81 && raw[p + 2] == 0xa0 ? ( sym[ns] = 3;  ns += 1;  p += 3; )
      : p += 1;
    );
    ns >= 12 && sym[0] == 1 && sym[1] == 3 && sym[2] == 2 && sym[3] == 0 ? (
      sp = 4;
      mine = two(8) == floor(id + 0.5);                // (the operators count on any track)
      got = mine;
        while (sp < ns) (
          l = two(3);  n = min(two(3), MP);
          l == 32 ? (
            got = 1;  pop[0] = 1;  k = 0;
            loop(n,
              a = two(7);  v = two(5);  c = two(3);  f = two(3);
              k == 0 ? ( pop[1] = c & 1 ? a / 100 : 100;  pop[2] = c & 4 ? v & 15 : 0;  pop[3] = c & 8 ? v >> 4 : 1;  pop[9] = c; )
              : k == 1 ? ( pop[4] = a;  pop[5] = pop[9] & 2 ? v - 500 : 1; )
              : k == 2 ? pop[8] = (a * 500 + v) / 960
              : k == 3 ? ( pop[6] = (a - 100) / 100;  pop[7] = (v - 100) / 100; );
              k += 1; );
          ) : (
          q = pend + (l < LN ? l : 0) * LS;  c = l < LN && mine;  c ? q[0] = n;
          k = 0;
          loop(n,
            v = two(7) / 128;   c ? q[1 + k * PS] = v;
            v = (two(5) - 500) / 500;  c ? q[2 + k * PS] = v;
            v = (two(3) - 31) / 31;    c ? q[3 + k * PS] = v;
            v = two(3);  c ? ( q[4 + k * PS] = v >= 32;  q[5 + k * PS] = (v & 31) / 31; );
            k += 1;
          );
          );
        );
    );
    got ? (
      c = 0;  i = 0;                                   // (its note was here already, on the same sample)
      loop(NV, v = vox + i * VS;
        v[0] && v[5] && v[1] == ppi && v[2] == pch && abs(v[3] - at) < 2 ? ( memcpy(v + HD, pend, LN * LS);  spread(v);  c = 1; );
        i += 1; );
      !c ? (
        q = pt + pwr * PZ;  pwr = (pwr + 1) % PN;
        q[0] = 1;  q[1] = ppi;  q[2] = pch;  q[3] = at;
        memcpy(q + 4, pend, LN * LS);  memcpy(q + PO, pop, OZ);
      );
    );
  );
);
function note_on(ch, pi, at, ab) local(i, b, o, v, q, k) (
  // a free voice, else the one that started first
  b = 0;  o = 10 ^ 30;  i = 0;
  loop(NV, v = vox + i * VS;  ( v[0] ? v[3] : -1 ) < o ? ( o = v[0] ? v[3] : -1;  b = i; );  i += 1; );
  v = vox + b * VS;
  v[0] = 1;  v[1] = pi;  v[2] = ch;  v[3] = at;  v[4] = ab;  v[5] = 1;  v[6] = 0;
  memset(v + HD, 0, LN * LS);
  i = 0;
  loop(PN, q = pt + i * PZ;
    q[0] ? (
      abs(q[3] - at) >= 2 ? ( q[3] < at ? q[0] = 0; )
      : q[1] == pi && q[2] == ch ? ( memcpy(v + HD, q + 4, LN * LS);  q[0] = 0;  spread(v); );
    );
    i += 1; );
);
function note_off(ch, pi, at) local(i, v, b, o) (
  i = 0;  b = -1;  o = 10 ^ 30;
  loop(NV, v = vox + i * VS;  v[0] && v[5] && v[1] == pi && v[2] == ch && v[3] < o ? ( o = v[3];  b = v; );  i += 1; );
  b >= 0 ? ( b[5] = 0;  b[6] = at; );
);
// --- operators
function hash(a, b, c) local(h) ( h = sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453;  h - floor(h); );
// which round of which item is the note at project beat qp in: orn (0 = the first, -1: in no item we know),
// ost where it really starts and oln how long it is (when play started inside it; -1: not known)
function locate(ch, pi, qp) local(i, p, b, s, u, ps, j, k, cov) (
  orn = -1;  ost = qp;  oln = -1;  olate = 0;  b = -1;  s = -1000000;  i = 0;
  loop(opsz > 0 ? opl[0] : 0,
    p = opl + 1 + i * 6;
    qp >= p[0] - 0.0005 && qp < p[3] - 0.0005 && p[0] > s && p[2] > 0 ? ( b = p;  s = p[0]; );
    i += 1; );
  b >= 0 ? (
    u = qp - b[0] + b[1];
    orn = floor(u / b[2] + 0.0005);
    ps = u - orn * b[2];
    s = -1;  k = ch * 128 + pi;  j = opl + b[4];
    loop(b[5],
      j[2] == k && j[0] <= ps + 0.002 && ps < j[0] + j[1] - 0.0005 && j[0] > s ? ( s = j[0];  oln = j[1]; );
      j += 3; );
    s >= 0 ? ( ost = qp - ps + s;  olate = max(0, ps - s); );
    npass > 0 ? (                                      // (REAPER's loop came round: the count goes on)
      cov = max(0, min(lpe, b[3]) - max(lps, b[0]));
      orn += npass * ceil(cov / b[2] - 0.001);
    );
  );
);
// the event (len bytes at p) into the queue, for the sample ofs of this block
function enq(ofs, p, len) (
  qe - qa + len < QMAX ? ( qe[0] = clock + ofs + D;  qe[1] = len;  memcpy(qe + 2, p, len);  qe += 2 + len;  na += 1; )
  : midisend_buf(ofs, p, len);
);
function enq3(ofs, a, b, c) ( tmp3[0] = a;  tmp3[1] = b;  tmp3[2] = c;  enq(ofs, tmp3, 3); );
// where piece v[5] starts, in beats from the note's start
function piece(v) local(t) (
  t = v[6] > 1 ? v[5] / v[6] * v[9] : v[5] * 4 / -v[6];
  v[7] != 0 && v[9] > 0 && t < v[9] ? (t / v[9]) ^ (2 ^ (-2 * v[7])) * v[9] : t;
);
// does this note play? Its repeats start too
function op_on(ch, pi, vel, ofs) local(i, q, e, ok, rd, o, k, v) (
  e = 0;  i = 0;  o = clock + ofs + D;
  loop(PN, q = pt + i * PZ;
    q[0] && q[PO] && q[1] == pi && q[2] == ch && abs(q[3] - o) < 2 ? e = q + PO;
    i += 1; );
  ok = 1;
  e ? (
    locate(ch, pi, beat_position + ofs * bpb);
    rd = max(0, orn);  k = ch * 128 + pi;
    e[1] < 100 ? ok = hash(floor(ost * 960 + 0.5), k + npass * 7.31, dseed) * 100 < e[1];
    o = e[2];
    o == 1 ? ( rd != 0 ? ok = 0; ) : o == 2 ? ( rd == 0 ? ok = 0; )
    : o == 3 ? ( !pva ? ok = 0; ) : o == 4 ? ( pva ? ok = 0; )
    : o == 5 ? ( !pvk[k] ? ok = 0; ) : o == 6 ? ( pvk[k] ? ok = 0; )
    : o == 7 ? ( !pvc[ch] ? ok = 0; ) : o == 8 ? ( pvc[ch] ? ok = 0; )
    : o == 9 ? ( !fillon ? ok = 0; ) : o == 10 ? ( fillon ? ok = 0; );
    e[3] > 1 ? ( !(e[4] & (1 << (rd % e[3]))) ? ok = 0; );
    ok && (e[5] > 1 || e[5] < -1) ? (
      v = -1;  i = 0;
      loop(NR, v < 0 && !rv[i * RZ] ? v = rv + i * RZ;  i += 1; );
      v >= 0 ? (
        // used, channel, pitch, velocity, start (bt), next piece, repeats, curve, velocity end, length
        v[0] = 1;  v[1] = ch;  v[2] = pi;  v[3] = vel;
        o = fresh ? olate : 0;                         // (play started inside the note: its repeats where they were)
        v[4] = bt + ofs * bpb - o;  v[5] = 1;  v[6] = e[5];  v[7] = e[6];  v[8] = e[7];  v[9] = oln > 0 ? oln : e[8];
        o > 0.002 ? while (v[5] < 10000 && piece(v) <= o) ( v[5] += 1; );
      );
    );
  );
  pva = ok;  pvk[ch * 128 + pi] = ok;  pvc[ch] = ok;
  ok;
);
// the pieces that start before sample z of this block
function pieces(z) local(i, v, t, o, go, vel) (
  i = 0;
  loop(NR, v = rv + i * RZ;
    v[0] ? (
      go = 1;
      while (go) (
        go = v[6] > 1 ? v[5] < v[6] : v[5] < 10000;
        go ? (
          t = piece(v);  o = ceil((v[4] + t - bt) / bpb - 0.01);
          o < z ? (
            o = max(0, o);
            vel = v[3];
            v[9] > 0 ? ( t = min(1, t / v[9]);  vel += t * (v[8] >= 0 ? (127 - vel) * v[8] : vel * v[8]); );
            enq3(o, 0x80 + v[1], v[2], 0);  enq3(o, 0x90 + v[1], v[2], max(1, min(127, floor(vel + 0.5))));
            v[5] += 1;
          ) : go = 0;
        );
      );
    );
    i += 1; );
);
function op_off(ch, pi) local(i, v, k) (
  k = ch * 128 + pi;
  hs[k] ? ( hs[k] = 0;  0; )
  : ( i = 0;  loop(NR, v = rv + i * RZ;  v[0] && v[1] == ch && v[2] == pi ? v[0] = 0;  i += 1; );  1; );
);
// once a block: play started or stopped, and whether REAPER's loop came round (the panel says where the loop
// is, when it is open; else every jump back counts as that)
function op_block() local(know) (
  fillon = fill >= 0.5 || gmem[10] >= 0.5;
  fresh = 0;
  play && !wasplay ? (
    npass = 0;  lps = lpe = -1;  fresh = 1;  pva = 0;  memset(pvk, 0, 2048);  memset(pvc, 0, 16);  memset(hs, 0, 2048);
    dseed = dice >= 0.5 ? 1 + floor(rand(100000)) : 0;
  );
  !play && wasplay ? ( memset(rv, 0, RZ * NR);  memset(hs, 0, 2048); );
  play && wasplay ? (
    abs(play_position - nps) <= 0.001 ? bt += beat_position - nbp    // (the tempo changed inside the last block)
    : (
      fresh = 1;
      know = gs > 0 && abs(time_precise() - gmem[11]) < 1;
      play_position < nps && (!know || (gmem[14] && abs(nbp - gmem[13]) < 0.1)) ? (
        abs(beat_position - lps) < 0.05 && abs(nbp - lpe) < 0.05 ? npass += 1 : npass = 1;
        lps = beat_position;  lpe = nbp;
      ) : ( npass = 0;  lps = lpe = -1; );
    );
  );
  nps = play_position + samplesblock / srate;  nbp = beat_position + samplesblock * bpb;
);
function all_off(at) local(i, v) ( i = 0;  loop(NV, v = vox + i * VS;  v[0] && v[5] ? ( v[5] = 0;  v[6] = at; );  i += 1; ); );
function bend(t, c) ( c >= 0 ? t ^ (8 ^ c) : 1 - (1 - t) ^ (8 ^ -c); );
// the points at q, b beats after the note's start
function at(q, b) local(n, k, x0, x1, t) (
  n = q[0];
  n == 0 ? 0 : b <= q[1] || n == 1 ? q[2] : (
    k = 0;
    while (k < n - 1 && b >= q[1 + (k + 1) * PS]) ( k += 1; );
    k >= n - 1 || q[4 + k * PS] ? q[2 + k * PS] : (
      x0 = q[1 + k * PS];  x1 = q[1 + (k + 1) * PS];
      t = x1 > x0 ? (b - x0) / (x1 - x0) : 1;
      q[2 + k * PS] + (q[2 + (k + 1) * PS] - q[2 + k * PS]) * bend(max(0, min(1, t)), q[3 + k * PS]);
    );
  );
);
// the size of an output's part at q
function osize(q) ( 2 + q[1] * PS + (q[0] >= 100 ? 4 + q[2 + q[1] * PS + 3] : 0); );
// Spread for the points at q + 1, from the ones at o + 1
function roll(q, o) local(n, k) (
  n = o[1];  k = 0;
  loop(n, q[3 + k * PS] = o[6 + k * PS] > 0 ? max(-1, min(1, o[3 + k * PS] + (rand(2) - 1) * o[6 + k * PS])) : o[3 + k * PS];  k += 1; );
);
// a retriggered curve: output part o (its copy at q) of event e at time tm
function again(q, o, e, tm) local(h, nt, f, t, a, b, m, k, t0) (
  h = 2 + o[1] * PS;
  nt = o[h];  f = o[h + 1];  t = e + o[h + 2];
  tm + nxt <= t[0] ? ( k = 0;  t0 = t[0]; )
  : nt < 0 ? ( k = floor((tm + nxt - t[0]) / t[1] - 0.000001);  t0 = t[0] + k * t[1]; )
  : (
    a = 0;  b = nt - 1;                              // (the last one before this block ends)
    while (a < b) ( m = ((a + b + 1) * 0.5) | 0;  t[m] < tm + nxt ? a = m : b = m - 1; );
    k = a;  t0 = t[k];
    f < 0 ? f = (t[k + 1] - t0) / -f;
  );
  q[h] != k ? ( q[h] = k;  roll(q, o); );            // (the copy has the trigger that plays there)
  at(q + 1, max(0, tm - t0) / f);
);
// the audio items at project time tm: avl per output its value, avs the item's start (-1: none). The item
// that started last decides; after its end its last value stays for Release, unless another item plays
function audio(tm) local(i, e, z, q, o, l, h, lp, x) (
  memset(avs, -1, LN);
  tm < alt - 0.001 || tm > alt + 0.5 ? memset(aon, 0, aev[1]);         // (a jump: a new pass)
  alt = tm;
  lp = -1;  e = 2;
  loop(asz > 2 ? aev[1] : 0,
    tm + nxt > aev[e] && tm < aev[e + 1] ? lp = max(lp, aev[e]);
    e += aev[e + 2]; );
  i = 0;  e = 2;
  loop(asz > 2 ? aev[1] : 0,
    z = aev[e + 2];
    h = tm + nxt > aev[e] && tm < aev[e + 1];
    h || (aon[i] && tm >= aev[e + 1] && tm < aev[e + 1] + rel) ? (
      !aon[i] ? (
        aon[i] = 1;
        memcpy(awk + e, aev + e, z);
        q = awk + e + 4;  o = aev + e + 4;
        loop(aev[e + 3],
          o[0] >= 100 ? q[2 + o[1] * PS] = -2 : roll(q, o);
          x = osize(o);  q += x;  o += x; );
      );
      h || lp <= aev[e] ? (
        x = max(aev[e], min(tm, aev[e + 1] - 0.000001));
        q = awk + e + 4;  o = aev + e + 4;
        loop(aev[e + 3],
          l = o[0] % 100;
          o[0] >= 0 && l < LN && o[1] > 0 && aev[e] >= avs[l] ? (
            avs[l] = aev[e];
            avl[l] = o[0] >= 100 ? again(q, o, aev + e, x) : at(q + 1, x);
          );
          l = osize(o);  q += l;  o += l; );
      );
    ) : aon[i] = 0;
    e += z;  i += 1; );
);
function put(q, l) local(v) ( v = max(-1, min(1, v0));  slider(l + 1) != v ? slider(l + 1) = v; );

@slider
early < 0.5 ? D = 0;

@block
bpb = tempo / 60 / srate;                            // beats per sample
early >= 0.5 ? D = max(D, samplesblock) : D = 0;
pdc_delay = D;  pdc_midi = 1;  pdc_bot_ch = 0;  pdc_top_ch = 0;
play = play_state & 1;
op_block();
wasplay && !play ? all_off(clock + D);
wasplay = play;
// the events, kept until their time; a note's modulation with them
qe = qa;  i = 0;  loop(na, qe += 2 + qe[1];  i += 1; );
// (all of them first: in a chord a note can come before its own notation event)
iq = qb;  ni = 0;
while ((len = midirecv_buf(ofs, raw, 8192)) > 0) (
  iq - qb + len < QMAX ? (
    iq[0] = ofs;  iq[1] = len;  memcpy(iq + 2, raw, len);  iq += 2 + len;  ni += 1;
    raw[0] == 0xff ? parse(len, clock + ofs + D);
  ) : midisend_buf(ofs, raw, len);
);
iq = qb;
loop(ni,
  ofs = iq[0];  len = iq[1];  m = iq + 2;  st = m[0] & 0xf0;  ch = m[0] & 15;
  pieces(ofs);
  len == 3 && st == 0x90 && m[2] > 0 ? (
    op_on(ch, m[1], m[2], ofs) ? ( enq(ofs, m, len);  note_on(ch, m[1], clock + ofs + D, beats + (ofs + D) * bpb); )
    : hs[ch * 128 + m[1]] = 1;
  ) : len == 3 && (st == 0x80 || st == 0x90) ? (
    op_off(ch, m[1]) ? ( enq(ofs, m, len);  note_off(ch, m[1], clock + ofs + D); );
  ) : (
    enq(ofs, m, len);
    len == 3 && st == 0xb0 && (m[1] == 123 || m[1] == 120) ? ( all_off(clock + ofs + D);  memset(rv, 0, RZ * NR); );
  );
  iq += 2 + len;
);
pieces(samplesblock);
q = qa;  w = qb;  nb = 0;  i = 0;
loop(na,
  q[0] < clock + samplesblock ? midisend_buf(max(0, min(samplesblock - 1, q[0] - clock)), q + 2, q[1])
  : ( memcpy(w, q, 2 + q[1]);  w += 2 + q[1];  nb += 1; );
  q += 2 + q[1];  i += 1;
);
q = qa;  qa = qb;  qb = q;  na = nb;
// what the next block plays with (a linked parameter follows one block later)
// the items' plan: a new one in gmem?
// (which area is this track's: gmem[200 + track]. Not in a project that is not in front)
hfl = 0;  hcp = 0;  hti = get_host_placement(hcp, hfl);
gs = hti >= 0 && hti < 60000 && (hfl & 7) == 0 ? gmem[200 + hti] : 0;
gb = gs * 65536;
gs > 0 ? (
  gq = gmem[gb];
  gq > 0 && gq != aseq && gmem[gb + 3] == floor(id + 0.5) ? (
    n = min(gmem[gb + 1], 65000);  i = 0;
    loop(n, aev[i] = gmem[gb + 16 + i];  i += 1; );
    gmem[gb] == gq ? ( aseq = gq;  asz = n;  memset(aon, 0, 5000); );
  );
  gmem[gb + 4] = asz > 1 ? aev[0] : 0;                // (what it plays with: the panel checks)
  // the plan for the operators
  gb += 57100;  gq = gmem[gb];
  gq > 0 && gq != oseq ? (
    n = min(gmem[gb + 1], OMX);  i = 0;
    loop(n, opl[i] = gmem[gb + 8 + i];  i += 1; );
    gmem[gb] == gq ? ( oseq = gq;  opsz = n;  gmem[gb + 3] = gq; );
  );
);
nxt = samplesblock / srate;
audio(play ? play_position + (early >= 0.5 ? 0 : nxt) : -10);
t1 = clock + samplesblock;  b1 = beats + samplesblock * bpb;
t2 = t1 + samplesblock;  tl = tie * srate;
lp = -1;  i = 0;                                     // the latest plain-or-not note that is held: its start
loop(NV, v = vox + i * VS;
  v[0] && !v[5] && t1 >= v[6] + rel * srate ? v[0] = 0;
  v[0] && v[3] < t2 && (v[5] || v[6] >= t2) && v[3] > lp ? lp = v[3];
  i += 1; );
l = 0;
loop(LN,
  // held notes first; else one that has ended, unless another note came after it (a chord's do not count)
  bv = 0;  bs = -1;  bh = 0;  i = 0;
  loop(NV, v = vox + i * VS;
    v[0] && v[3] < t2 && v[HD + l * LS] > 0 ? (
      h = v[5] || v[6] >= t2;
      h || lp <= v[3] + tl ? (
        !bv || h > bh || (h == bh && (v[3] > bs + tl || (v[3] >= bs - tl && v[1] > bv[1]))) ? ( bv = v;  bs = v[3];  bh = h; );
      );
    );
    i += 1; );
  v0 = bv ? at(bv + HD + l * LS, b1 - bv[4]) : avs[l] >= 0 ? avl[l] : 0;
  put(0, l);
  l += 1;
);
clock += samplesblock;  beats += samplesblock * bpb;  bt += samplesblock * bpb;

@serialize
file_var(0, asz);
asz = min(asz, 65000);
file_mem(0, aev, asz);
file_avail(0) >= 0 ? ( memset(aon, 0, 5000);  aseq = 0;  oseq = 0; );   // (a step back: what gmem has now counts)
file_var(0, opsz);
opsz = max(0, min(opsz, OMX));
file_mem(0, opl, opsz);
]==]
do
  local t = {}
  for k = 1, NM.LANES do t[k] = ("slider%d:0<-1,1,0.0001>Out %d"):format(k, k) end
  NM.SRC = NM.SRC:gsub("OUTS\n", function() return table.concat(t, "\n") .. "\n" end)
end

---------------------------------------------------------------- the data on a note
-- lanes = { [output 1..32] = { { x = beats from the note's start, v = -1..1, c = bend -1..1, h = hold, s = spread 0..1 }, ... } }
local Z = { [0] = "\u{200B}", "\u{200C}", "\u{200D}", "\u{2060}" }
local ZB = { [Z[0]] = 0, [Z[1]] = 1, [Z[2]] = 2, [Z[3]] = 3 }
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function rnd(v) return math.floor(v + 0.5) end
function NM.encode(id, lanes, op)
  local o = { Z[1], Z[3], Z[2], Z[0] }
  local function put(v, n)
    for k = n - 1, 0, -1 do o[#o + 1] = Z[(v >> (2 * k)) & 3] end
  end
  put(id, 8)
  local ks = {}
  for k, pts in pairs(lanes) do if #pts > 0 then ks[#ks + 1] = k end end
  if #ks == 0 and not op then return "" end
  if op then                                         -- (the operators, as output 33: four points with whole numbers)
    local len = clamp(rnd((op.len or 0) * 960), 0, 8000000)
    put(32, 3); put(4, 3)
    for _, e in ipairs({ { rnd(op.ch * 100), op.occ + 16 * op.rl, op.on, 0 }, { op.rs, op.rp + 500, 0, 0 },
      { len // 500, len % 500, 0, 0 }, { rnd(op.cu * 100) + 100, rnd(op.ve * 100) + 100, 0, 0 } }) do
      put(e[1], 7); put(e[2], 5); put(e[3], 3); put(e[4], 3)
    end
  end
  table.sort(ks)
  for _, k in ipairs(ks) do
    local pts = lanes[k]
    put(k - 1, 3); put(#pts, 3)
    for _, p in ipairs(pts) do
      put(clamp(rnd(p.x * 128), 0, 16383), 7)
      put(rnd(clamp(p.v, -1, 1) * 500) + 500, 5)
      put(rnd(clamp(p.c or 0, -1, 1) * 31) + 31, 3)
      put((p.h and 32 or 0) + rnd(clamp(p.s or 0, 0, 1) * 31), 3)
    end
  end
  return table.concat(o)
end
-- text -> id, lanes (nil: only operators), the text without the data, the operators
function NM.decode(s)
  local sy = {}
  local rest = s:gsub("\u{200B}", "\0"):gsub("\u{200C}", "\1"):gsub("\u{200D}", "\2"):gsub("\u{2060}", "\3")
  local a = rest:find("\1\3\2\0", 1, true)
  if not a then return nil, nil, s end
  local e = a
  while e <= #rest and rest:byte(e) <= 3 do sy[#sy + 1] = rest:byte(e); e = e + 1 end
  local plain = (rest:sub(1, a - 1) .. rest:sub(e)):gsub("[%z\1\2\3]", function(c) return Z[c:byte()] end)
  local sp = 5
  local function get(n) local v = 0 for _ = 1, n do v = v * 4 + (sy[sp] or 0); sp = sp + 1 end return v end
  local id, lanes, op = get(8), {}, nil
  while sp + 5 <= #sy do
    local k, n = get(3) + 1, get(3)
    local pts = {}
    if k == 33 and n >= 4 and sp + n * 18 - 1 <= #sy then
      local e = {}
      for q = 1, n do e[q] = { get(7), get(5), get(3), get(3) } end
      op = { ch = e[1][1] / 100, occ = e[1][2] & 15, rl = math.max(1, e[1][2] >> 4), on = e[1][3], rs = e[2][1], rp = e[2][2] - 500,
        len = (e[3][1] * 500 + e[3][2]) / 960, cu = (e[4][1] - 100) / 100, ve = (e[4][2] - 100) / 100 }
      n = 0
    end
    for _ = 1, n do
      if sp + 17 > #sy then break end
      local x, v, c, f = get(7) / 128, (get(5) - 500) / 500, (get(3) - 31) / 31, get(3)
      pts[#pts + 1] = { x = x, v = v, c = c, h = f >= 32, s = (f & 31) / 31 }
    end
    if #pts > 0 and k <= NM.LANES then lanes[k] = pts end
  end
  if op and not next(lanes) then lanes = nil end
  return id, lanes, plain, op
end
-- a notation event as REAPER gives it ("NOTE 0 60 custom x articulation staccato"): its words
function NM.split(m)
  local ch, pi, rest = m:match("^NOTE (%d+) (%d+)%s*(.*)$")
  if not ch then return nil end
  local w, p = {}, 1
  while p <= #rest do
    local c = rest:sub(p, p)
    if c == " " then p = p + 1
    elseif c == '"' or c == "'" or c == "`" then
      local e = rest:find(c, p + 1, true) or #rest + 1
      w[#w + 1] = { rest:sub(p + 1, e - 1), true }; p = e + 1
    else
      local e = rest:find(" ", p, true) or #rest + 1
      w[#w + 1] = { rest:sub(p, e - 1) }; p = e + 1
    end
  end
  local out = { ch = tonumber(ch), pi = tonumber(pi), w = {} }
  local k = 1
  while k <= #w do
    if (w[k][1] == "text" or w[k][1] == "custom") and w[k + 1] and not out.key then
      out.key, out.txt = w[k][1], w[k + 1][1]
      k = k + 2
    else out.w[#out.w + 1] = w[k]; k = k + 1 end
  end
  return out
end
function NM.join(ch, pi, w, key, txt)
  local o = { ("NOTE %d %d"):format(ch, pi) }
  local function q(s) return (s:find('"', 1, true) and ("`" .. s .. "`")) or ('"' .. s .. '"') end
  if txt and txt ~= "" then o[#o + 1] = (key or "custom") .. " " .. q(txt) end
  for _, e in ipairs(w or {}) do o[#o + 1] = (e[2] or e[1]:find("[ \"]")) and q(e[1]) or e[1] end
  return #o > 1 and table.concat(o, " ") or nil
end

---------------------------------------------------------------- the notes of a take
-- { { i = index, sel, s, e (ppq), ch, p = pitch, q0 (its start in quarter notes), len (quarter notes),
--     ev = its notation event (index) or nil, n = that event in words, id, lanes, txt = the user's own text }, ... }
function NM.read(tk)
  local out = {}
  local _, nn, _, nt = r.MIDI_CountEvts(tk)
  local ev = {}
  for k = 0, nt - 1 do
    local ok, _, _, pos, ty, m = r.MIDI_GetTextSysexEvt(tk, k)
    if ok and ty == 15 and m:sub(1, 5) == "NOTE " then
      local n = NM.split(m)
      if n then ev[pos .. ":" .. n.ch .. ":" .. n.pi] = { k, n } end
    end
  end
  for k = 0, nn - 1 do
    local ok, sel, mute, s, e, ch, p, vel = r.MIDI_GetNote(tk, k)
    if ok then
      local q0 = r.MIDI_GetProjQNFromPPQPos(tk, s)
      local n = { i = k, sel = sel, mute = mute, s = s, e = e, ch = ch, p = p, vel = vel, q0 = q0, len = r.MIDI_GetProjQNFromPPQPos(tk, e) - q0 }
      local x = ev[s .. ":" .. ch .. ":" .. p]
      if x then
        n.ev, n.n = x[1], x[2]
        if x[2].txt then n.id, n.lanes, n.txt, n.op = NM.decode(x[2].txt) end
      end
      out[#out + 1] = n
    end
  end
  return out
end
-- a note's data as text. n.kid: its lanes are another device's (they stay as they are)
function NM.zip(n, id)
  if n.op then n.op.len = n.len end
  return (n.lanes or n.op) and NM.encode(n.kid or id, n.lanes or {}, n.op) or ""
end
-- the same for many notes at once: the take's whole event list in one go (one by one takes REAPER 1 ms each)
function NM.write_many(tk, notes, id)
  local put, full = {}, 0
  for _, n in ipairs(notes) do
    local z = NM.zip(n, id)
    if #z > NM.MAXB - #(n.txt or "") then full = full + 1
    else
      local w = n.n
      put[("%.0f:%d:%d"):format(n.s, n.ch, n.p)] = { NM.join(n.ch, n.p, w and w.w, w and w.key, (n.txt or "") .. z) or false }
    end
  end
  local ok, buf = r.MIDI_GetAllEvts(tk, "")
  if not ok then return #notes end
  local out, p, pos, last = {}, 1, 0, 0
  local function emit(at, fl, m) out[#out + 1] = string.pack("i4Bs4", at - last, fl, m); last = at end
  while p < #buf do
    local d, fl, m
    d, fl, m, p = string.unpack("i4Bs4", buf, p)
    pos = pos + d
    local b1, b2, b3 = m:byte(1, 3)
    local skip, add = false, nil
    if b1 == 0xFF and b2 == 15 then
      local c, n = m:match("^..NOTE (%d+) (%d+)")
      skip = c and put[("%d:%s:%s"):format(pos, c, n)] ~= nil
    elseif #m == 3 and b1 & 0xF0 == 0x90 and b3 > 0 then
      local e = put[("%d:%d:%d"):format(pos, b1 & 15, b2)]
      add = e and e[1]
      if add then e[1] = false end
    end
    if not skip then emit(pos, fl, m) end
    if add then emit(pos, 0, string.char(255, 15) .. add) end    -- (after its note: REAPER drops it otherwise)
  end
  r.MIDI_SetAllEvts(tk, table.concat(out))
  r.MIDI_Sort(tk)
  return full
end
-- write the lanes of these notes (n.lanes); id = the track's device. Returns how many did not fit
function NM.write(tk, notes, id)
  local ins, del, full = {}, {}, 0
  if #notes > 24 then return NM.write_many(tk, notes, id) end
  r.MIDI_DisableSort(tk)
  for _, n in ipairs(notes) do
    local z = NM.zip(n, id)
    if #z > NM.MAXB - #(n.txt or "") then full = full + 1
    else
      local w = n.n
      local m = NM.join(n.ch, n.p, w and w.w, w and w.key, (n.txt or "") .. z)
      if n.ev and m then r.MIDI_SetTextSysexEvt(tk, n.ev, nil, nil, nil, 15, m, true)
      elseif n.ev then del[#del + 1] = n.ev
      elseif m then ins[#ins + 1] = { n.s, m } end
    end
  end
  table.sort(del, function(a, b) return a > b end)
  for _, k in ipairs(del) do r.MIDI_DeleteTextSysexEvt(tk, k) end
  for _, e in ipairs(ins) do r.MIDI_InsertTextSysexEvt(tk, false, false, e[1], 15, e[2]) end
  r.MIDI_Sort(tk)
  return full
end
-- the value of points at x beats (as the JSFX plays it, without the spread)
function NM.at(pts, x)
  local n = #pts
  if n == 0 then return 0 end
  if n == 1 or x <= pts[1].x then return pts[1].v end
  local k = 1
  while k < n and x >= pts[k + 1].x do k = k + 1 end
  local a, b = pts[k], pts[k + 1]
  if not b or a.h then return a.v end
  local t = b.x > a.x and clamp((x - a.x) / (b.x - a.x), 0, 1) or 1
  local c = a.c or 0
  t = c >= 0 and t ^ (8 ^ c) or 1 - (1 - t) ^ (8 ^ -c)
  return a.v + (b.v - a.v) * t
end

---------------------------------------------------------------- in the Devices panel
-- NM.init(e): e = { M, F, S, H, U, D, C, MODS, ctx = function, font = function }
local M, F, S, H, U, D, C, ctxf, fontf
local st = { on = false, open = false, notes = {}, rng = {}, use = {}, tg = {}, view = {}, nsel = 0, t = 0 }
NM.st = st
local function count(k, w) return k .. " " .. w .. (k == 1 and "" or "s") end
local function one() return st.audio and "item" or "note" end
function NM.init(e)
  M, F, S, H, U, D, C = e.M, e.F, e.S, e.H, e.U, e.D, e.C
  ctxf, fontf = e.ctx, e.font
  e.MODS.notemod = { label = "Note Mod", menu = "Note Modulation", desc = NM.DESC, file = NM.FILE, src = NM.SRC, first = true }
end
-- the track's device: its index and its Id
function NM.device(tr)
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if F.mod_kind(tr, i) == "notemod" then
      local ip = F.param_index(tr, i, "Id")
      return i, ip and rnd(r.TrackFX_GetParam(tr, i, ip)) or 0
    end
  end
end
function NM.device_add(tr)
  local i, id = NM.device(tr)
  if i then return i, id end
  i = M.add_mod(tr, "TRACK", "notemod")
  if not i then return nil end
  local used = {}
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    if t ~= tr then
      local _, d = NM.device(t)
      if d then used[d] = true end
    end
  end
  math.randomseed(math.floor(r.time_precise() * 1000) & 0x7FFFFFFF)
  repeat id = math.random(1, 65535) until not used[id]
  local ip = F.param_index(tr, i, "Id")
  if ip then r.TrackFX_SetParam(tr, i, ip, id) end
  return i, id
end
-- what to work on: a MIDI take, or (nil, true) the audio items of the track. The MIDI editor's take when it is
-- on this track (unless only audio items are selected), else the track's selected item, the one at the edit
-- cursor, the first one
function NM.take(tr)
  local first, cur, sel, aud
  local c = r.GetCursorPosition()
  for k = 0, r.CountTrackMediaItems(tr) - 1 do
    local it = r.GetTrackMediaItem(tr, k)
    local t = r.GetActiveTake(it)
    if t then
      local w = r.TakeIsMIDI(t) and t or "audio"
      if r.IsMediaItemSelected(it) then
        if w == "audio" then aud = true else sel = sel or t end
      end
      local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
      if not cur and p <= c and c < p + r.GetMediaItemInfo_Value(it, "D_LENGTH") then cur = w end
      first = first or w
    end
  end
  local ed = r.MIDIEditor_GetActive()
  local tk = ed and r.MIDIEditor_GetTake(ed)
  if tk and (sel or not aud) and r.ValidatePtr(tk, "MediaItem_Take*") and r.GetMediaItemTake_Track(tk) == tr then return tk end
  local w = sel or aud and "audio" or cur or first
  if w == "audio" then return nil, true end
  return w
end
-- the notes again: after an own change (force), when the project changed, and a few times a second (a
-- selection made in the MIDI editor)
function NM.refresh(tr, force)
  if st.nd and not force then                          -- (a note is being dragged: the take has the old place)
    if r.ImGui_IsMouseDown(ctxf(), 0) then st.nd.late = 0; return end
    st.nd.late = (st.nd.late or 0) + 1               -- (let go: the roll writes it in this frame; not when its window has gone)
    if st.nd.late < 5 then return end
    st.nd = nil
  end
  local now, cnt = r.time_precise(), r.GetProjectStateChangeCount(0)
  if not force and tr == st.tr and cnt == st.cnt and now - st.t < (st.every or 0.12) then return end
  local tk, aud = NM.take(tr)
  if tk ~= st.tk or aud ~= st.audio or aud and tr ~= st.tr then st.view = {}; st.drag = nil end
  st.tk, st.tr, st.cnt, st.t = tk, tr, cnt, now
  st.li, st.id = NM.device(tr)
  st.audio = aud
  st.notes = tk and NM.read(tk) or aud and NM.aitems(tr) or {}
  st.nsel, st.rng, st.use = 0, {}, {}
  for _, n in ipairs(st.notes) do
    if n.lanes and n.id ~= st.id then n.other, n.lanes = true, nil end      -- (copied from another track)
    if n.sel then st.nsel = st.nsel + 1 end
    for k, pts in pairs(n.lanes or {}) do
      local g = st.rng[k] or { lo = 1, hi = -1, slo = 1, shi = -1 }
      st.rng[k] = g
      st.use[k] = (st.use[k] or 0) + 1
      for _, p in ipairs(pts) do
        g.lo, g.hi = math.min(g.lo, p.v), math.max(g.hi, p.v)
        if n.sel then g.slo, g.shi = math.min(g.slo, p.v), math.max(g.shi, p.v) end
      end
    end
  end
  st.every = math.max(0.12, (r.time_precise() - now) * 15)
end
-- every MIDI take of the track
function NM.takes(tr)
  local o = {}
  for k = 0, r.CountTrackMediaItems(tr) - 1 do
    local it = r.GetTrackMediaItem(tr, k)
    for q = 0, r.CountTakes(it) - 1 do
      local t = r.GetTake(it, q)
      if t and r.TakeIsMIDI(t) then o[#o + 1] = t end
    end
  end
  return o
end
-- which output drives parameter p of FX i (top level); else nil, and true when another modulator does
function NM.lane(tr, i, p)
  if (F.cfg(tr, i, p, "plink.active") or 0) == 0 then return nil end
  local e = F.cfg(tr, i, p, "plink.effect") or -1
  if e < 0 or F.mod_kind(tr, e) ~= "notemod" then return nil, true end
  return rnd(F.cfg(tr, i, p, "plink.param") or 0) + 1
end
-- the output for a parameter, made when it has none. Returns output, FX index, parameter (the place of
-- the link: a container's parameter for a plug-in inside one). A track without the device gets it after
-- the frame (adding one while the row is being drawn moves every address in it: "table index is nil",
-- 2026-12-14): nothing is returned then, and go runs once the device is there
function NM.lane_make(tr, i, p, go)
  if i >= 0x2000000 then
    local a, q = M.map_param(tr, i, p)
    if not a then H.say("REAPER could not map this parameter to its container"); return nil end
    i, p = a, q
  end
  local k, other = NM.lane(tr, i, p)
  if k then return k, i, p end
  if other then
    H.say("another modulator drives this parameter; remove that one first (right-click)")
    return nil
  end
  local li, id = NM.device(tr)
  if not li then
    if not st.adding then
      st.adding = true
      H.later(function()
        st.adding = nil
        if not r.ValidatePtr2(0, tr, "MediaTrack*") or not NM.device_add(tr) then return end
        NM.refresh(tr, true)
        if go then go() end
      end)
    end
    return nil
  end
  local u = {}
  for _, t in ipairs(NM.takes(tr)) do
    for _, n in ipairs(NM.read(t)) do
      if n.id == id then for l in pairs(n.lanes or {}) do u[l] = true end end
    end
  end
  NM.atakes(tr, id, function(lanes) for l in pairs(lanes) do u[l] = true end end)
  for q = 0, r.TrackFX_GetCount(tr) - 1 do
    for w = 0, r.TrackFX_GetNumParams(tr, q) - 1 do
      local l = NM.lane(tr, q, w)
      if l then u[l] = true end
    end
  end
  for l = 1, NM.LANES do
    if not u[l] then
      M.route(tr, li, i, p, 2, true, l - 1)          -- (-1..1 on the notes = the whole range down or up)
      if F.is_tog(tr, i, p) then F.base_set(tr, i, p, (F.base_get(tr, i, p) or 0) >= 0.5 and 1 or 0) end
      return l, i, p
    end
  end
  H.say("note modulation is full: 32 parameters on one track")
end
function NM.save(list)
  if st.audio and #list > 0 then
    NM.awrite(list, st.id)
    NM.refresh(st.tr, true)
    NM.push(st.tr)
    return
  end
  if not st.tk or #list == 0 then return end
  local full = NM.write(st.tk, list, st.id)
  if full > 0 then H.say("too many points for " .. full .. (full == 1 and " note" or " notes") .. ": not changed") end
  NM.refresh(st.tr, true)
end
function NM.undo(what) st.dirty = what end
function NM.sel()
  local o = {}
  for _, n in ipairs(st.notes) do if n.sel then o[#o + 1] = n end end
  return o
end
-- the tool is on (Bitwig: Alt gives the knobs back for a moment; an ordinary modulator being routed goes first)
function NM.active()
  return st.on and not S.route and not S.route_src and not (select(3, H.mods()))
end
function NM.tool(on)
  st.on = on and true or false
  if st.on then
    D.route_off()
    S.learn = nil
    st.open = true
  end
end
-- a knob or key of the panel was clicked: true = the tool takes it
function NM.hit(tr, i, p)
  if not NM.active() then return false end
  NM.refresh(tr, true)
  if st.nsel == 0 then H.say(st.audio and "select the audio items first, in the arrange or in the Note Modulation window"
    or "select the notes first, in the MIDI editor or in the Note Modulation window"); return true end
  if i < 0x2000000 and F.mod_kind(tr, i) == "notemod" then return true end
  if F.is_tog(tr, i, p) then                        -- an on / off key: these notes turn it over, or no longer
    local g = r.TrackFX_GetFXGUID(tr, i)
    local k, a, q = NM.lane_make(tr, i, p, function()
      local a2 = F.at(tr, g)
      if a2 then NM.hit(tr, a2, p) end
    end)
    if k then
      NM.refresh(tr, true)
      local v = (F.base_get(tr, a, q) or 0) >= 0.5 and -1 or 1
      local ns, any = NM.sel(), false
      for _, n in ipairs(ns) do if n.lanes and n.lanes[k] then any = true end end
      for _, n in ipairs(ns) do
        n.lanes = n.lanes or {}
        if any then n.lanes[k] = nil else n.lanes[k] = { { x = 0, v = v } } end
      end
      NM.save(ns)
      st.lane = k
      NM.undo(any and "remove from " .. one() .. "s" or "switch")
    end
  end
  return true
end
-- the drag on a knob while the tool is on: d = up (+) or down, in 0..1 of the parameter. True = taken
function NM.drag(tr, i, p, d)
  if not NM.active() then return false end
  if d == 0 or st.nsel == 0 then return true end
  if i < 0x2000000 and F.mod_kind(tr, i) == "notemod" or F.is_tog(tr, i, p) then return true end
  local k = i < 0x2000000 and NM.lane(tr, i, p) or nil
  if not k then
    k = NM.lane_make(tr, i, p)
    if not k then return true end
    NM.refresh(tr, true)
  end
  local ns = NM.sel()
  -- (the steps in the data are 0.2 %: a slow drag adds up here first)
  local key = k .. ":" .. tostring(st.tk or st.tr)
  if st.akey ~= key then st.akey, st.acc = key, 0 end
  st.acc = st.acc + d
  local u = st.acc >= 0 and math.floor(st.acc * 500 + 1e-6) or math.ceil(st.acc * 500 - 1e-6)
  if u == 0 then return true end
  local dv = u / 500
  st.acc = st.acc - dv
  for _, n in ipairs(ns) do
    n.lanes = n.lanes or {}
    local pts = n.lanes[k]
    if not pts then pts = { { x = 0, v = 0 } }; n.lanes[k] = pts end
    for _, e in ipairs(pts) do e.v = clamp(e.v + dv, -1, 1) end
  end
  st.lane = k
  NM.save(ns)
  NM.undo("amount")
  return true
end
-- the range the knob's ring shows: what the selected notes do with it, else all notes of the item
function NM.span(k, base)
  local g = st.rng[k]
  if not g then return base, base end
  local lo, hi = g.lo, g.hi
  if st.nsel > 0 and g.shi >= g.slo then lo, hi = g.slo, g.shi end
  return base + math.min(0, lo), base + math.max(0, hi)
end
-- per output: the parameter it moves, from the panel's tables
function NM.targets(tr)
  local out = {}
  local li = NM.device(tr)
  local lg = li and r.TrackFX_GetFXGUID(tr, li)
  for _, rt in ipairs(lg and S.routes[lg] or {}) do
    local i = F.index(tr, rt.tgt)
    if i and rt.out then
      local _, pn = r.TrackFX_GetParamName(tr, i, rt.p, "")
      out[rnd(rt.out) + 1] = { i = i, p = rt.p, dev = F.name(tr, i), name = pn }
    end
  end
  -- (two of the same plug-in: numbered, in the order of the chain)
  local fx, by = {}, {}
  for _, e in pairs(out) do
    if not fx[e.i] then
      fx[e.i] = e.dev
      by[e.dev] = by[e.dev] or {}
      table.insert(by[e.dev], e.i)
    end
  end
  for _, l in pairs(by) do table.sort(l) end
  for _, e in pairs(out) do
    local l = by[fx[e.i]]
    if #l > 1 then
      for q, i in ipairs(l) do if i == e.i then e.dev = fx[i] .. " " .. q end end
    end
  end
  return out
end
-- take output k off these notes
function NM.clear(list, k)
  local ch = {}
  for _, n in ipairs(list) do
    if n.lanes and n.lanes[k] then n.lanes[k] = nil; ch[#ch + 1] = n end
  end
  NM.save(ch)
  return #ch
end
-- a double-click on a knob while the tool is on: the selected notes let go of it
function NM.reset(tr, i, p)
  if not NM.active() then return false end
  local k = i < 0x2000000 and NM.lane(tr, i, p)
  if k and NM.clear(NM.sel(), k) > 0 then NM.undo("remove from " .. one() .. "s") end
  return true
end
-- everywhere on the track, and the link
function NM.remove(tr, i, p, k)
  local _, id = NM.device(tr)
  r.Undo_BeginBlock2(0)
  for _, t in ipairs(NM.takes(tr)) do
    local ch = {}
    for _, n in ipairs(NM.read(t)) do
      if n.id == id and n.lanes and n.lanes[k] then n.lanes[k] = nil; ch[#ch + 1] = n end
    end
    if #ch > 0 then NM.write(t, ch, id) end
  end
  NM.atakes(tr, id, function(lanes) local had = lanes[k] ~= nil; lanes[k] = nil; return had end)
  M.unroute(tr, i, p, true)
  r.Undo_EndBlock2(0, "Note modulation: remove from parameter", -1)
  if st.lane == k then st.lane = nil end
  M.rescan(tr)
  NM.refresh(tr, true)
  NM.push(tr)
end
-- right-click on a parameter that notes modulate
function NM.menu(tr, i, p, k)
  NM.refresh(tr)
  local nu, ns = st.use[k] or 0, 0
  for _, n in ipairs(st.notes) do if n.sel and n.lanes and n.lanes[k] then ns = ns + 1 end end
  U.text_col(C.dim, "NOTE MODULATION")
  U.text_col(C.dim, count(nu, one()) .. (st.audio and " on this track" or " in this item"))
  if U.mi("Show its curves") then st.open, st.lane = true, k end
  if ns > 0 and U.mi("Remove from the selected " .. one() .. "s  (" .. ns .. ")") then
    NM.clear(NM.sel(), k)
    NM.undo("remove from " .. one() .. "s")
  end
  if U.mi("Remove from every note and audio item of the track") then H.later(function() NM.remove(tr, i, p, k) end) end
end
-- right-click on one that is free
function NM.menu_new()
  if U.mi("Modulate with notes or audio items") then NM.tool(true) end
  if r.ImGui_IsItemHovered(ctxf()) then
    r.ImGui_SetTooltip(ctxf(), "Select MIDI notes or audio items, then drag this knob: those move it.\nOpens the Note Modulation window")
  end
end
function NM.title()
  if not st.on then return nil end
  if not st.tk and not st.audio then return "NOTE MODULATION  -  this track has no items" end
  if st.nsel == 0 and st.audio then return "NOTE MODULATION  -  select audio items, in the arrange or in its window (Esc stops)" end
  if st.nsel == 0 then return "NOTE MODULATION  -  select notes, in the MIDI editor or in its window (Esc stops)" end
  return "NOTE MODULATION  -  " .. count(st.nsel, one())
    .. ": drag a knob for their amount, click an on/off key (Alt: the knob itself, Esc stops)"
end
-- the first time the panel runs with a newer version of the device than the file REAPER has: write it, and
-- let the ones in this project load it (off and online again; their settings and links stay)
function NM.update()
  local list = {}
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    local i = NM.device(t)
    if i then list[#list + 1] = { t, i } end
  end
  if #list == 0 then return false end
  local f = io.open(r.GetResourcePath() .. "/Effects/TK Theme Bit/" .. NM.FILE, "rb")
  local cur = f and f:read("*a")
  if f then f:close() end
  if cur == NM.SRC or not M.install("notemod") then return true end
  for _, e in ipairs(list) do
    if not r.TrackFX_GetOffline(e[1], e[2]) then
      r.TrackFX_SetOffline(e[1], e[2], true)
      r.TrackFX_SetOffline(e[1], e[2], false)
    end
  end
  return true
end
-- once a frame, with the panel's track
function NM.tick(tr)
  if not st.updated and (st.li or st.li0 ~= tr) then st.li0 = tr; st.updated = NM.update() end
  if st.on or st.open or next(st.rng) or r.time_precise() - st.t > 1 or st.tr ~= tr then NM.refresh(tr) end
  NM.push()
  if NM.op_push() then r.gmem_attach("TKBitSpec"); S.gmem = true end
  if st.dirty and not r.ImGui_IsMouseDown(ctxf(), 0) then
    r.Undo_OnStateChangeEx2(0, "Note modulation: " .. st.dirty, -1, -1)
    st.dirty, st.akey = nil, nil
  end
end

---------------------------------------------------------------- audio items
-- An audio item carries its modulation in its take (P_EXT:TK_NM), so it goes along with a move, a copy, a
-- split and an undo (not with glue: that makes a new take). Its points are kept in seconds of the SOURCE:
-- trim, split or slip the item and the curve stays with the sound.
--   "1 <id> <position> <length> <start in source> <reversed>|<output>:<second>,<value>,<bend>,<hold>,<spread>;...|..."
NM.AMAXP = 64
local AKEY = "P_EXT:TK_NM"
local function points() return st.audio and NM.AMAXP or NM.MAXP end
function NM.apack(id, pos, len, offs, rev, lanes)
  local o = { ("1 %d %.6f %.6f %.6f %d"):format(id, pos, len, offs, rev and 1 or 0) }
  for k = 1, NM.LANES do
    local pts = lanes[k]
    if pts and #pts > 0 then
      local t = {}
      for e, p in ipairs(pts) do t[e] = ("%.5f,%.4f,%.3f,%d,%.3f"):format(p.x, p.v, p.c or 0, p.h and 1 or 0, p.s or 0) end
      o[#o + 1] = k .. (pts.rt and "@" .. pts.rt or "") .. ":" .. table.concat(t, ";")
    end
  end
  return #o > 1 and table.concat(o, "|") or ""
end
function NM.aunpack(s)
  local id, pos, len, offs, rev = s:match("^1 (%d+) (%S+) (%S+) (%S+) (%d)")
  if not id then return nil end
  local lanes = {}
  for k, rt, body in s:gmatch("|(%d+)@?(%w*):([^|]+)") do
    local pts = { rt = (rt:match("^t[lmh]$") or rt:match("^g[48]$") or rt:match("^g16$")) }
    for x, v, c, h, sp in body:gmatch("([^,;]+),([^,;]+),([^,;]+),([^,;]+),([^,;]+)") do
      pts[#pts + 1] = { x = tonumber(x), v = tonumber(v), c = tonumber(c), h = h == "1", s = tonumber(sp) }
    end
    if #pts > 0 then lanes[tonumber(k)] = pts end
  end
  return tonumber(id), lanes, tonumber(pos), tonumber(len), tonumber(offs), rev == "1"
end
-- an item as the window wants it (like a note: q0, len, lanes with x in beats from its start); i = its
-- number. nil: no audio in it
function NM.aread(it, i, light)
  local tk = r.GetActiveTake(it)
  if not tk or r.TakeIsMIDI(tk) then return nil end
  local pos, dur = r.GetMediaItemInfo_Value(it, "D_POSITION"), r.GetMediaItemInfo_Value(it, "D_LENGTH")
  local offs, rate = r.GetMediaItemTakeInfo_Value(tk, "D_STARTOFFS"), r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE")
  if rate <= 0 then rate = 1 end
  local n = { i = i, audio = true, item = it, tk = tk, pos = pos, dur = dur, offs = offs, rate = rate, p = 60 + i,
    sel = r.IsMediaItemSelected(it), mute = r.GetMediaItemInfo_Value(it, "B_MUTE") == 1 }
  local src = r.GetMediaItemTake_Source(tk)
  local ok, _, _, rev = r.PCM_Source_GetSectionInfo(src)
  n.rev = ok and rev or false
  local _, s = r.GetSetMediaItemTakeInfo_String(tk, AKEY, "", false)
  if s ~= "" then
    local id, lanes, pos0, len0, offs0, rev0 = NM.aunpack(s)
    n.id, n.src = id, lanes
    if id then
      local d = 0
      if n.rev ~= rev0 then d = offs0 - offs           -- (reversed: the curve stays where it is on the item)
      elseif r.GetMediaItemInfo_Value(it, "B_LOOPSRC") == 1 and math.abs(len0 - dur) > 1e-4 and pos + dur <= pos0 + len0 + 1e-4 then
        -- cut or trimmed at the left of a looped item: REAPER starts it in the source again, the curve goes on
        local L, inq = r.GetMediaSourceLength(src)
        local e = offs0 + (pos - pos0) * rate - offs
        if L and L > 0 and not inq and math.abs(e) > 1e-3 and math.abs(e / L - rnd(e / L)) * L < 1e-3 then d = e end
      end
      if d ~= 0 then for _, pts in pairs(lanes) do for _, p in ipairs(pts) do if not pts.rt then p.x = p.x - d end end end end
      -- (the place in the data is the item's last one: a cut is seen by it)
      n.moved = d ~= 0 or n.rev ~= rev0 or math.abs(pos - pos0) > 1e-5 or math.abs(dur - len0) > 1e-5 or math.abs(offs - offs0) > 1e-5
    end
  end
  if light then return n end
  n.q0 = r.TimeMap2_timeToQN(0, pos)
  n.len = r.TimeMap2_timeToQN(0, pos + dur) - n.q0
  for k, pts in pairs(n.src or {}) do
    local t = { rt = pts.rt }                        -- (a retriggered curve: as it is kept, from its trigger)
    for e, p in ipairs(pts) do
      t[e] = { x = pts.rt and p.x or r.TimeMap2_timeToQN(0, pos + (p.x - offs) / rate) - n.q0, v = p.v, c = p.c, h = p.h, s = p.s }
    end
    n.lanes = n.lanes or {}
    n.lanes[k] = t
  end
  local c = r.GetDisplayedMediaItemColor2(it, tk)
  if c ~= 0 then
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    local up = math.max(0, 80 - (R * 0.3 + G * 0.59 + B * 0.11))          -- (a nearly black item: still to be seen)
    n.col = (math.min(255, rnd(R + up)) << 24) | (math.min(255, rnd(G + up)) << 16) | (math.min(255, rnd(B + up)) << 8) | 0xFF
  end
  return n
end
function NM.aitems(tr, light)
  local o, free = {}, r.GetMediaTrackInfo_Value(tr, "I_FREEMODE") == 2
  for k = 0, r.CountTrackMediaItems(tr) - 1 do
    local it = r.GetTrackMediaItem(tr, k)
    -- (fixed lanes: only what plays)
    local n = not (free and r.GetMediaItemInfo_Value(it, "C_LANEPLAYS") == 0) and NM.aread(it, #o, light)
    if n then o[#o + 1] = n end
  end
  return o
end
function NM.awrite(list, id)
  for _, n in ipairs(list) do
    local l = {}
    for k, pts in pairs(n.lanes or {}) do
      local t = { rt = pts.rt }
      for e, p in ipairs(pts) do
        t[e] = { x = pts.rt and p.x or n.offs + (r.TimeMap2_QNToTime(0, n.q0 + p.x) - n.pos) * n.rate, v = p.v, c = p.c, h = p.h, s = p.s }
      end
      l[k] = t
    end
    r.GetSetMediaItemTakeInfo_String(n.tk, AKEY, NM.apack(id, n.pos, n.dur, n.offs, n.rev, l), true)
  end
end
-- every audio take of the track that carries something for device id: f(lanes) changes them, true = write
function NM.atakes(tr, id, f)
  for k = 0, r.CountTrackMediaItems(tr) - 1 do
    local it = r.GetTrackMediaItem(tr, k)
    for q = 0, r.CountTakes(it) - 1 do
      local t = r.GetTake(it, q)
      local ok, s = false, ""
      if t then ok, s = r.GetSetMediaItemTakeInfo_String(t, AKEY, "", false) end
      if ok and s ~= "" then
        local i, lanes, pos, len, offs, rev = NM.aunpack(s)
        if i == id and f(lanes) then r.GetSetMediaItemTakeInfo_String(t, AKEY, NM.apack(id, pos, len, offs, rev, lanes), true) end
      end
    end
  end
end
-- the plan of a track for its device: stamp, events, then per event its start, end, size, outputs and the
-- points in project seconds (the JSFX has the same list). Second result: the items that modulate
function NM.plan(tr, id)
  local P, ne, till, nm = { 0, 0 }, 0, -10, 0
  local full = false
  for _, n in ipairs(NM.aitems(tr, true)) do
    local size = #P
    if n.src and n.id == id then
      if n.moved then
        r.GetSetMediaItemTakeInfo_String(n.tk, AKEY, NM.apack(id, n.pos, n.dur, n.offs, n.rev, n.src), true)
      end
      if not n.mute and next(n.src) then
        local at, nl, has = #P + 1, 0, {}
        P[at], P[at + 1], P[at + 2], P[at + 3] = n.pos, n.pos + n.dur, 0, 0
        for k = 1, NM.LANES do
          local pts = n.src[k]
          if pts then
            nl = nl + 1
            P[#P + 1] = k - 1 + (pts.rt and 100 or 0)
            P[#P + 1] = #pts
            for _, p in ipairs(pts) do
              local b = #P
              P[b + 1], P[b + 2], P[b + 3] = pts.rt and p.x or n.pos + (p.x - n.offs) / n.rate, p.v, p.c or 0
              P[b + 4], P[b + 5] = p.h and 1 or 0, p.s or 0
            end
            if pts.rt then                           -- the triggers (once per item for outputs with the same)
              local c, b = NM.trigs(n, pts.rt), #P
              local step = pts.rt:sub(1, 1) == "g"
              local nt = c.even and -1 or #c.t
              P[b + 1], P[b + 2] = nt, step and (c.even and c.even[2] / c.qs or -c.qs) or 1 / n.rate
              P[b + 3], P[b + 4] = has[pts.rt] or b + 5 - at, 0
              if not has[pts.rt] then
                has[pts.rt] = b + 5 - at
                if c.even then P[b + 5], P[b + 6] = c.even[1], c.even[2]
                else
                  for _, t in ipairs(c.t) do P[#P + 1] = t end
                  P[#P + 1] = c.t2 or n.pos + n.dur
                end
                P[b + 4] = #P - b - 4
              end
            end
          end
        end
        P[at + 2], P[at + 3] = #P - at + 1, nl
        ne, nm, till = ne + 1, nm + 1, math.max(till, n.pos + n.dur)
      end
    elseif not n.mute and n.pos < till + 5 then        -- (one without: the item before it lets go at its start)
      local b = #P
      P[b + 1], P[b + 2], P[b + 3], P[b + 4] = n.pos, n.pos + n.dur, 4, 0
      ne = ne + 1
    end
    if #P > 56500 or ne >= 4900 then               -- (no room for this one and what comes after it)
      if n.src and #P > 56500 then
        while #P > size do P[#P] = nil end
        ne, nm = ne - 1, nm - 1
      end
      if st.tr == tr and not st.full then H.say("too many triggers on this track: the modulation stops at " .. ("%.0f s"):format(n.pos)) end
      full = true
      break
    end
  end
  if st.tr == tr then st.full = full end
  P[2] = ne
  local h = 7
  for k = 2, #P do h = (h * 31 + math.floor(P[k] * 20000 + 0.5)) % 2147483647 end
  P[1] = h + 1
  return P, nm
end
-- Each device has an area of its own in gmem: the first track with one has 1, the next 2 ... and gmem[200 + track]
-- says it (the JSFX knows its track). Never a parameter for this: a written parameter is an undo point, which
-- stops Undo halfway. Every script comes to the same numbers. Leaves "TKBitNM" attached
function NM.slots()
  local l = {}
  r.gmem_attach("TKBitNM")
  local nt = r.CountTracks(0)
  for k = 0, math.min(nt, 60000) - 1 do
    local tr = r.GetTrack(0, k)
    local i = NM.op_dev(tr)
    if i and #l < NM.SLOTS then l[#l + 1] = { tr = tr, i = i, s = #l + 1, k = k } end
  end
  local at = {}
  for _, e in ipairs(l) do at[e.k] = e.s end
  for k = 0, nt + 40 do
    local s = at[k] or 0
    if r.gmem_read(200 + k) ~= s then
      if s > 0 then r.gmem_write(s * 65536, 0); r.gmem_write(s * 65536 + 57100, 0) end    -- (another track's plan)
      r.gmem_write(200 + k, s)
    end
  end
  return l
end
-- the plans to the devices, when the project changed (a moved, cut or muted item, an undo) or right after
-- an own change (only = its track). Each device has a Slot of its own: its area in gmem
function NM.push(only)
  local now, cnt, proj = r.time_precise(), r.GetProjectStateChangeCount(0), r.EnumProjects(-1)
  if proj ~= st.pproj then st.pproj, st.sent, st.pcnt = proj, {}, nil end
  if not only and (cnt == st.pcnt or now < (st.pdue or 0)) then return end
  local list = NM.slots()
  for _, e in ipairs(list) do
    local _, id = NM.device(e.tr)
    e.id = id
    if id and (not only or only == e.tr) then
      local P = NM.plan(e.tr, e.id)
      local g = r.TrackFX_GetFXGUID(e.tr, e.i)
      local sent = e.s .. ":" .. P[1]
      if st.sent[g] ~= sent or r.gmem_read(e.s * 65536) ~= P[1] then
        local b = e.s * 65536
        r.gmem_write(b, 0)
        for q = 1, #P do r.gmem_write(b + 15 + q, P[q]) end
        r.gmem_write(b + 1, #P)
        r.gmem_write(b + 3, e.id)
        r.gmem_write(b, P[1])
        st.sent[g] = sent
        st.slots = st.slots or {}
        st.slots[e.s] = P[1]
      end
    end
  end
  r.gmem_attach("TKBitSpec")
  S.gmem = true
  if st.pend then st.pend = nil; st.pcnt, st.pdue = nil, now + 0.2; return end   -- (peaks on their way)
  if not only then st.pcnt = r.GetProjectStateChangeCount(0); st.pdue = now + math.max(0.1, (r.time_precise() - now) * 10) end
end
-- the panel closes: the devices have their plans (saved in the project); what gmem keeps could end up in
-- another project with the same track
function NM.leave()
  NM.lane_clean()
  NM.op_leave()
  if not next(st.slots or {}) then return end
  r.gmem_attach("TKBitNM")
  for s, stamp in pairs(st.slots) do
    if r.gmem_read(s * 65536 + 4) == stamp then r.gmem_write(s * 65536, 0) end
  end
end

---------------------------------------------------------------- operators
-- Bitwig's note operators: does a note play this time, and how often within its length. They are in the same
-- text as the modulation (NM.encode) and count on any track with the device. This part needs nothing of the
-- Devices panel: the Inspector uses it too.
-- op = { ch = chance in %, occ = occurrence (0-10, below), rl = rounds (1 = off), rs = the rounds it plays (bits),
--        rp = repeats (1 = off, 2 and up: pieces, -2 and down: every 1 / -rp note), cu, ve = -1..1 (curve, velocity at
--        the end), on = bits: 1 chance, 2 repeats, 4 occurrence, 8 recurrence (off: bypassed) }; nil = a plain note
NM.OCC = { [0] = "Always", "on First", "never First", "with Previous", "without Previous", "with Prev Key", "without Prev Key",
  "with Prev Chan.", "without Prev Chan.", "Fill on", "Fill off" }
function NM.op_new() return { ch = 100, occ = 0, rl = 1, rs = 255, rp = 1, cu = 0, ve = 0, on = 15 } end
-- nil when it does nothing at all
function NM.op_norm(o)
  if o.ch >= 100 and o.occ == 0 and o.rl <= 1 and (o.rp == 1 or o.rp == 0 or o.rp == -1) and o.cu == 0 and o.ve == 0 and o.on == 15 then return nil end
  return o
end
-- the steps of Repeats: ... 1/4 1/3 1/2 off 2 3 4 ... (each step one further)
function NM.op_rep(rp, d)
  local k = rp > 1 and rp - 1 or rp < -1 and rp + 1 or 0
  k = clamp(k + d, -127, 127)
  return k > 0 and k + 1 or k < 0 and k - 1 or 1
end
function NM.op_rtext(rp) return rp > 1 and tostring(rp) or rp < -1 and "1/" .. -rp or "Off" end
function NM.op_rparse(s)
  local a, b = s:match("(%d+)%s*/%s*(%d+)")
  if a then return b and tonumber(b) > 1 and -clamp(tonumber(b), 2, 128) or 1 end
  local v = tonumber(s:match("%d+"))
  return v and (v > 1 and math.min(128, v) or 1) or s:lower():find("off") and 1 or nil
end
-- the track's device, found by its file or name
function NM.op_dev(tr)
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    if ok and id:find(NM.FILE, 1, true) then return i end
    if r.TrackFX_GetOffline(tr, i) and select(2, r.TrackFX_GetFXName(tr, i, "")):find(NM.DESC, 1, true) then return i end
  end
  return nil
end
function NM.op_par(tr, i, name)
  for p = NM.LANES, r.TrackFX_GetNumParams(tr, i) - 1 do
    if select(2, r.TrackFX_GetParamName(tr, i, p, "")) == name then return p end
  end
end
-- the JSFX file as this version has it; devices in the project that are loaded already load it again
function NM.op_install()
  local dir = r.GetResourcePath() .. "/Effects/TK Theme Bit"
  local f = io.open(dir .. "/" .. NM.FILE, "rb")
  local cur = f and f:read("*a")
  if f then f:close() end
  if cur == NM.SRC then return true end
  r.RecursiveCreateDirectory(dir, 0)
  f = io.open(dir .. "/" .. NM.FILE, "wb")
  if not f then return false end
  f:write(NM.SRC)
  f:close()
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    local i = NM.op_dev(t)
    if i and not r.TrackFX_GetOffline(t, i) then r.TrackFX_SetOffline(t, i, true); r.TrackFX_SetOffline(t, i, false) end
  end
  return true
end
-- the track whose effects a take's notes go through: a launcher clip lies on a hidden track that sends to it
function NM.op_track(tk)
  local tr = r.GetMediaItemTake_Track(tk)
  local _, tag = r.GetSetMediaTrackInfo_String(tr, "P_EXT:TK_BIT_LAUNCHER", "", false)
  if tag ~= "" and r.GetTrackNumSends(tr, 0) > 0 then
    local d = r.GetTrackSendInfo_Value(tr, 0, 0, "P_DESTTRACK")
    if d and d ~= 0 then return d end
  end
  return tr
end
-- put the device on a track that has none: at the start of its effects (behind a Groove), as the Devices panel
-- does it; links of parameters to effects after it move along. Makes no undo point. Never while the Devices
-- panel draws its row (see NM.lane_make)
function NM.op_add(tr)
  local i = NM.op_dev(tr)
  if i then return i end
  if not NM.op_install() then return nil end
  local at = 0
  for k = 0, r.TrackFX_GetCount(tr) - 1 do
    if select(2, r.TrackFX_GetFXName(tr, k, "")):find("TK Bit Groove", 1, true) then at = k + 1; break end
  end
  local links = {}
  for k = 0, r.TrackFX_GetCount(tr) - 1 do
    for p = 0, r.TrackFX_GetNumParams(tr, k) - 1 do
      local key = "param." .. p .. ".plink."
      local ok, v = r.TrackFX_GetNamedConfigParm(tr, k, key .. "active")
      if ok and v ~= "0" then
        local ok2, e = r.TrackFX_GetNamedConfigParm(tr, k, key .. "effect")
        e = ok2 and tonumber(e)
        if e and e >= 0 then links[#links + 1] = { r.TrackFX_GetFXGUID(tr, k), key .. "effect", r.TrackFX_GetFXGUID(tr, e) } end
      end
    end
  end
  i = r.TrackFX_AddByName(tr, "JS:TK Theme Bit/" .. NM.FILE, false, -1000 - at)
  if i < 0 then i = r.TrackFX_AddByName(tr, "JS:" .. NM.DESC, false, -1000 - at) end
  if i < 0 then return nil end
  local by = {}
  for k = 0, r.TrackFX_GetCount(tr) - 1 do by[r.TrackFX_GetFXGUID(tr, k)] = k end
  for _, l in ipairs(links) do
    if by[l[1]] and by[l[3]] then r.TrackFX_SetNamedConfigParm(tr, by[l[1]], l[2], tostring(by[l[3]])) end
  end
  r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_MOD_" .. (r.TrackFX_GetFXGUID(tr, i):gsub("[{}]", "")), "TRACK", true)
  r.TrackFX_Show(tr, i, 2)
  local used = {}
  for k = 0, r.CountTracks(0) - 1 do
    local t = r.GetTrack(0, k)
    local d = t ~= tr and NM.op_dev(t)
    local p = d and NM.op_par(t, d, "Id")
    if p then used[rnd(r.TrackFX_GetParam(t, d, p))] = true end
  end
  math.randomseed(math.floor(r.time_precise() * 1000) & 0x7FFFFFFF)
  local id
  repeat id = math.random(1, 65535) until not used[id]
  local p = NM.op_par(tr, i, "Id")
  if p then r.TrackFX_SetParam(tr, i, p, id) end
  st.ocnt = nil
  return i
end
-- the operators of a take's notes: { ["start:channel:pitch"] = op }. Read again when the take changed
function NM.op_map(tk, force)
  local ok, h = r.MIDI_GetHash(tk, false, "")
  h = tostring(tk) .. (ok and h or "")
  if st.omap and st.omap.h == h and not force then return st.omap.m end
  local m = {}
  for _, n in ipairs(NM.read(tk)) do if n.op then m[("%.0f:%d:%d"):format(n.s, n.ch, n.p)] = n.op end end
  st.omap = { h = h, m = m }
  return m
end
-- change the operators of these notes: keys = { ["start:channel:pitch"] = true }, f(op) changes one in place
function NM.op_edit(tk, keys, f)
  local l, any = {}, false
  for _, n in ipairs(NM.read(tk)) do
    if keys[("%.0f:%d:%d"):format(n.s, n.ch, n.p)] then
      local o = n.op or NM.op_new()
      f(o, n)
      n.op = NM.op_norm(o)
      n.kid = n.lanes and n.id or nil
      any = any or n.op ~= nil
      l[#l + 1] = n
    end
  end
  if #l == 0 then return 0 end
  if any and not st.oinst then st.oinst = true; NM.op_install() end    -- (a project with the JSFX of an older version)
  local tr = NM.op_track(tk)
  local i = any and NM.op_add(tr) or NM.op_dev(tr)
  local p = i and NM.op_par(tr, i, "Id")
  local full = NM.write(tk, l, p and rnd(r.TrackFX_GetParam(tr, i, p)) or 0)
  st.omap, st.ocnt, st.t = nil, nil, 0
  return full
end
-- the notes with operators of a take, for the plan: { start in its source, length (quarter notes), channel * 128 + pitch }
local oscan, oscans = {}, 0
local function op_notes(tk, rate)
  local ok, h = r.MIDI_GetHash(tk, false, "")
  h = ok and h .. ("|%.6f"):format(rate)
  if h and oscan[h] then return oscan[h] end
  local l = {}
  local _, _, _, nt = r.MIDI_CountEvts(tk)
  if nt > 0 then
    local q0 = r.MIDI_GetProjQNFromPPQPos(tk, 0)
    for _, n in ipairs(NM.read(tk)) do if n.op and not n.mute then l[#l + 1] = { n.q0 - q0, n.len, n.ch * 128 + n.p } end end
  end
  if h then
    if oscans > 2000 then oscan, oscans = {}, 0 end
    oscan[h], oscans = l, oscans + 1
  end
  return l
end
-- the MIDI items whose notes come through track tr: its own, those of tracks that send to it, and of the
-- tracks in it when it is a folder
local function op_items(tr, seen, out)
  if seen[tr] then return end
  seen[tr] = true
  for k = 0, r.CountTrackMediaItems(tr) - 1 do
    local it = r.GetTrackMediaItem(tr, k)
    local tk = r.GetMediaItemInfo_Value(it, "B_MUTE") == 0 and r.GetActiveTake(it)
    if tk and r.TakeIsMIDI(tk) then
      local rate = math.max(0.01, r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE"))
      local l = op_notes(tk, rate)
      if #l > 0 then out[#out + 1] = { it = it, tk = tk, rate = rate, l = l } end
    end
  end
  for k = 0, r.GetTrackNumSends(tr, -1) - 1 do
    local s = r.GetTrackSendInfo_Value(tr, -1, k, "P_SRCTRACK")
    if s and s ~= 0 and r.GetTrackSendInfo_Value(tr, -1, k, "B_MUTE") == 0 and rnd(r.GetTrackSendInfo_Value(tr, -1, k, "I_MIDIFLAGS")) & 31 ~= 31 then
      op_items(s, seen, out)
    end
  end
  if r.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH") == 1 then
    local k, d = rnd(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")), 1
    while d > 0 and k < r.CountTracks(0) do
      local t = r.GetTrack(0, k)
      if d == 1 and r.GetMediaTrackInfo_Value(t, "B_MAINSEND") == 1 then op_items(t, seen, out) end
      d = d + r.GetMediaTrackInfo_Value(t, "I_FOLDERDEPTH")
      k = k + 1
    end
  end
end
function NM.op_plan(tr)
  local its = {}
  op_items(tr, {}, its)
  while #its > 1300 do table.remove(its) end
  local P, at = { #its }, {}
  for _, e in ipairs(its) do
    local p = r.GetMediaItemInfo_Value(e.it, "D_POSITION")
    local q0 = r.TimeMap2_timeToQN(0, p)
    local src = r.GetMediaItemTake_Source(e.tk)
    local L, inq = r.GetMediaSourceLength(src)
    local b = #P
    P[b + 1], P[b + 2] = q0, q0 - r.MIDI_GetProjQNFromPPQPos(e.tk, 0)
    P[b + 3] = inq and L / e.rate or 1e6
    P[b + 4] = r.TimeMap2_timeToQN(0, p + r.GetMediaItemInfo_Value(e.it, "D_LENGTH"))
    P[b + 5], P[b + 6] = 0, 0
    e.b = b
  end
  for _, e in ipairs(its) do
    if not at[e.l] and #P + #e.l * 3 <= 8390 then    -- (no room: the length kept on the note itself counts)
      at[e.l] = #P
      for _, n in ipairs(e.l) do P[#P + 1], P[#P + 2], P[#P + 3] = n[1], n[2], n[3] end
    end
    if at[e.l] then P[e.b + 5], P[e.b + 6] = at[e.l], #e.l end
  end
  local h = 7
  for k = 1, #P do h = (h * 31 + math.floor(P[k] * 20000 + 0.5)) % 2147483647 end
  return P, h + 1
end
-- call it every frame: the plans to the devices when the project changed, and where REAPER's loop is. True: it
-- attached the gmem "TKBitNM" (the caller attaches its own again)
function NM.op_push()
  local now, cnt, proj = r.time_precise(), r.GetProjectStateChangeCount(0), r.EnumProjects(-1)
  if proj ~= st.oproj then st.oproj, st.osent, st.ocnt = proj, {}, nil end
  local att = false
  local function attach() if not att then r.gmem_attach("TKBitNM"); att = true end end
  if cnt ~= st.ocnt and now >= (st.odue or 0) then
    local list = NM.slots()
    att = true
    st.oany = false
    for _, e in ipairs(list) do
      local P, h = NM.op_plan(e.tr)
      if P[1] > 0 then st.oany = true end
      local g = r.TrackFX_GetFXGUID(e.tr, e.i)
      if st.osent[g] ~= e.s .. ":" .. h or r.gmem_read(e.s * 65536 + 57100) ~= h then
        local b = e.s * 65536 + 57100
        r.gmem_write(b, 0)
        for q = 1, #P do r.gmem_write(b + 7 + q, P[q]) end
        r.gmem_write(b + 1, #P)
        r.gmem_write(b, h)
        st.osent[g] = e.s .. ":" .. h
        st.oslots = st.oslots or {}
        st.oslots[e.s] = h
      end
    end
    st.ocnt = r.GetProjectStateChangeCount(0)
    st.odue = now + math.max(0.05, (r.time_precise() - now) * 10)
  end
  if st.oany or st.ofill ~= st.ofillw then
    attach()
    local a, b = r.GetSet_LoopTimeRange(false, true, 0, 0, false)
    r.gmem_write(12, r.TimeMap2_timeToQN(0, a))
    r.gmem_write(13, r.TimeMap2_timeToQN(0, b))
    r.gmem_write(14, r.GetSetRepeat(-1) == 1 and b > a and 1 or 0)
    r.gmem_write(11, r.time_precise())
    if st.ofill ~= st.ofillw then r.gmem_write(10, st.ofill and 1 or 0); st.ofillw = st.ofill end
  end
  return att
end
-- Fill: on for every track, as long as a window that holds it is open
function NM.op_fill(on) st.ofill = on and true or nil end
function NM.op_leave()
  if not st.ofillw and not next(st.oslots or {}) then return end
  r.gmem_attach("TKBitNM")
  if st.ofillw then r.gmem_write(10, 0) end
  for s, h in pairs(st.oslots or {}) do
    local b = s * 65536 + 57100
    if r.gmem_read(b + 3) == h then r.gmem_write(b, 0) end
  end
end

---------------------------------------------------------------- retrigger
-- A parameter's curve in an audio item plays once (the item is its trigger), or starts again at every hit or
-- grid step in it. pts.rt says which: nil = Item, "tl" "tm" "th" = transients (low, mid, high sensitivity),
-- "g4" "g8" "g16" = beats of the project, counted from each bar line. The points of a retriggered curve are
-- kept from the trigger on: in seconds of the source (transients) or in quarter notes (grid).
local RT = { { "Item" }, { "Transients", "t" }, { "1/4", "g4", 1 }, { "1/8", "g8", 0.5 }, { "1/16", "g16", 0.25 } }
local SENS = { l = { "low", 0.25, "Low" }, m = { "mid", 0.5, "Mid" }, h = { "high", 0.75, "High" } }
local STEP = { g4 = 1, g8 = 0.5, g16 = 0.25 }
-- the sensitivity Clip Edit has now: what a new choice of Transients starts with
local function sens0()
  local s = r.GetExtState("TK Bit Clip Edit", "sens")
  return s == "low" and "l" or s == "high" and "h" or "m"
end
-- the hits of a take's source, in its seconds: found as Clip Edit and the Sampler do it (M.smp_onsets, which
-- keeps them). A long source goes in blocks of five minutes, each with its own loudest point.
-- Second result: false = REAPER is still making its peaks
local BLOCK = 300
local function hits(n, sens, a, b)
  local src = r.GetMediaItemTake_Source(n.tk)
  local L, inq = r.GetMediaSourceLength(src)
  if not L or L <= 0 or inq then return {}, true end
  local ok, so, sl, rev = r.PCM_Source_GetSectionInfo(src)
  local file = r.GetMediaSourceFileName(src, "") .. (ok and ("|%.5f %.5f %s"):format(so, sl, tostring(rev)) or "")
  st.pkok = st.pkok or {}
  if not st.pkok[file] then
    if r.PCM_Source_BuildPeaks(src, 0) ~= 0 then
      local t = r.time_precise()
      while r.PCM_Source_BuildPeaks(src, 1) ~= 0 do
        if r.time_precise() - t > 0.02 then return {}, false end
      end
      r.PCM_Source_BuildPeaks(src, 2)
    end
    st.pkok[file] = true
  end
  local c = { src = src, nch = math.max(1, r.GetMediaSourceNumChannels(src)) }
  local o = { 0 }                                    -- (the start of the sound is one too)
  for k = math.max(0, math.floor(a / BLOCK)), math.floor(math.min(b, L) / BLOCK) do
    c.len = math.min(BLOCK, L - k * BLOCK)
    if c.len > 0.05 then
      for _, t in ipairs(M.smp_onsets(file .. (k > 0 and "#" .. k or ""), c, SENS[sens][2], k * BLOCK)) do
        t = t + k * BLOCK
        if t - o[#o] >= 0.06 and t < L - 0.002 then o[#o + 1] = t end
      end
    end
  end
  return o, true, L
end
-- seconds of the source (as they go on through a looped item) to project time, through stretch markers
local function stretcher(n)
  local cnt = r.GetTakeNumStretchMarkers(n.tk)
  if cnt == 0 then return function(s) return n.pos + (s - n.offs) / n.rate end end
  local m = {}
  for k = 0, cnt - 1 do
    local _, p, s = r.GetTakeStretchMarker(n.tk, k)
    m[#m + 1] = { p, s, r.GetTakeStretchMarkerSlope(n.tk, k) }
  end
  return function(s)
    local p
    if s <= m[1][2] then p = m[1][1] + s - m[1][2]
    elseif s >= m[cnt][2] then p = m[cnt][1] + s - m[cnt][2]
    else
      local k = 1
      while s >= m[k + 1][2] do k = k + 1 end
      local a, b = m[k], m[k + 1]
      local f, sl = (s - a[2]) / math.max(1e-9, b[2] - a[2]), a[3] or 0
      if math.abs(sl) > 1e-4 then f = (sl - 1 + math.sqrt(math.max(0, (1 - sl) ^ 2 + 4 * sl * f))) / (2 * sl) end
      p = a[1] + f * (b[1] - a[1])
    end
    return n.pos + p / n.rate
  end
end
-- the triggers of item n for rt: t (project time), q (quarter notes), b (quarter notes per unit of the
-- points); the first one lies at or before the item's start, so a cut item goes on in the middle of its
-- curve. even = { first time, step }: all the same distance. Kept until the item, its markers or the
-- tempo change
function NM.trigs(n, rt)
  local en = n.pos + n.dur
  local q0, q1 = r.TimeMap2_timeToQN(0, n.pos), r.TimeMap2_timeToQN(0, en)
  local sm = 0
  if rt:sub(1, 1) == "t" then
    for k = 0, r.GetTakeNumStretchMarkers(n.tk) - 1 do
      local _, p, s = r.GetTakeStretchMarker(n.tk, k)
      sm = (sm * 1.37 + p * 3 + s + r.GetTakeStretchMarkerSlope(n.tk, k) * 7 + 1) % 1e6
    end
  end
  local key = ("%s %.6f %.6f %.6f %.6f %s %.6f %.6f %d %.6f %s"):format(rt, n.pos, n.dur, n.offs, n.rate, tostring(n.rev), q0, q1,
    r.CountTempoTimeSigMarkers(0), sm, tostring(r.GetMediaItemTake_Source(n.tk)))
  st.trc = st.trc or {}
  local id = tostring(n.tk) .. rt
  local c = st.trc[id]
  if c and c.key == key then return c end
  c = { key = key, t = {}, q = {}, b = {}, rt = rt, qs = STEP[rt] }
  local T, Q, ready = c.t, c.q, true
  local step = STEP[rt]
  if step then
    local _, ms, me = r.TimeMap_QNToMeasures(0, q0 + 1e-7)
    local whole, guard = true, 0
    while ms and ms < q1 - 1e-6 and guard < 20000 do
      guard = guard + 1
      local k = math.max(0, math.floor((q0 - ms) / step + 1e-6))
      while ms + k * step < me - 1e-6 and ms + k * step < q1 - 1e-6 and #Q < 20000 do
        Q[#Q + 1] = ms + k * step
        k = k + 1
      end
      local bars = (me - ms) / step
      if math.abs(bars - rnd(bars)) > 1e-6 then whole = false end
      if me <= ms or #Q >= 20000 then break end
      _, ms, me = r.TimeMap_QNToMeasures(0, me + 1e-6)
    end
    for k, q in ipairs(Q) do T[k], c.b[k] = r.TimeMap2_QNToTime(0, q), 1 end
    local a, b = r.FindTempoTimeSigMarker(0, n.pos), r.FindTempoTimeSigMarker(0, en)
    local ramp = false
    if a >= 0 then ramp = select(8, r.GetTempoTimeSigMarker(0, a)) end
    -- (where the next step would be: the length of the last one)
    if #Q > 0 then c.t2 = r.TimeMap2_QNToTime(0, Q[#Q] + step) end
    if whole and a == b and not ramp and #T > 1 then c.even = { T[1], T[2] - T[1] } end
  else
    local s0, s1 = n.offs, n.offs + n.dur * n.rate
    local loop = r.GetMediaItemInfo_Value(n.item, "B_LOOPSRC") == 1
    -- (the pieces of the source this item plays: all of it when it goes round)
    local L0 = r.GetMediaSourceLength(r.GetMediaItemTake_Source(n.tk))
    local round = loop and (s0 < 0 or s1 > L0)
    local slack = r.GetTakeNumStretchMarkers(n.tk) > 0
    local h, ok, L = hits(n, rt:sub(2, 2), (round or slack) and 0 or s0, (round or slack) and L0 or s1)
    ready = ok
    local at = stretcher(n)
    local function add(s)
      local t = at(s)
      if t < en - 1e-6 and (#T == 0 or t > T[#T] + 1e-4) then
        if t <= n.pos + 1e-6 then T[1] = t else T[#T + 1] = t end
      end
    end
    local lo, hi = 0, 0
    if round and L then lo, hi = math.floor(s0 / L) - 1, math.floor(s1 / L) + (slack and 1 or 0) end
    for m = lo, hi do
      for _, s in ipairs(h) do add(s + m * (L or 0)) end
      if #T >= 20000 then break end
    end
    for k, t in ipairs(T) do Q[k] = r.TimeMap2_timeToQN(0, t) end
    for k, t in ipairs(T) do
      local t2 = T[k + 1] or en
      c.b[k] = t2 > t and (r.TimeMap2_timeToQN(0, t2) - Q[k]) / (t2 - t) / n.rate or 1
    end
  end
  if #T == 0 then T[1], Q[1], c.b[1] = n.pos, q0, step and 1 or 2 / n.rate end
  -- the repetition that shows the whole curve: the first of the longest ones
  local top = 0
  c.len = {}
  for k = 1, #T do
    c.len[k] = ((Q[k + 1] or q1) - Q[k]) / c.b[k]
    if T[k] >= n.pos - 1e-6 and c.len[k] > top * 1.02 then top, c.best = c.len[k], k end
  end
  c.best = c.best or 1
  c.ready = ready
  if ready then
    st.ntrc = (st.ntrc or 0) + 1
    if st.ntrc > 600 then st.trc, st.ntrc = {}, 1 end
    st.trc[id] = c
  else st.pend = true end                            -- (the peaks are not there yet: again in a moment)
  return c
end
-- the same for a curve in the window, kept with it (the curves are read again when anything changes)
local function trig_of(n, pts)
  local c = pts.trc
  if c and c.rt == pts.rt and c.ready then return c end
  c = NM.trigs(n, pts.rt)
  pts.trc = c
  return c
end
-- which repetition plays at quarter note q
local function rep_at(c, q)
  local a, b = 1, #c.q
  while a < b do
    local m = (a + b + 1) // 2
    if c.q[m] <= q + 1e-9 then a = m else b = m - 1 end
  end
  return a
end
-- the value of the curve of item (or note) n at quarter note q
function NM.vat(n, pts, q)
  if not pts.rt then return NM.at(pts, q - n.q0) end
  local c = trig_of(n, pts)
  local k = rep_at(c, q)
  return NM.at(pts, (q - c.q[k]) / c.b[k])
end
-- the repetitions of a curve between two quarter notes: { origin, from, to, beats per unit, number }
local function reps(n, pts, qa, qb)
  local e1 = n.q0 + n.len
  if not pts.rt then return { { n.q0, n.q0, e1, 1, 1 } } end
  local c, o = trig_of(n, pts), {}
  for k = rep_at(c, math.max(qa, n.q0)), #c.q do
    if c.q[k] > qb then break end
    o[#o + 1] = { c.q[k], math.max(c.q[k], n.q0), math.min(c.q[k + 1] or e1, e1), c.b[k], k }
  end
  return o, c
end
-- another choice: the points keep their time after the trigger (those after the next trigger wait)
function NM.rt_set(n, k, rt)
  local pts = n.lanes and n.lanes[k]
  if not pts or pts.rt == rt then return false end
  local bps = math.max(1e-6, n.len / math.max(1e-9, n.dur))       -- (quarter notes per second here)
  local function sec(x)
    if not pts.rt then return r.TimeMap2_QNToTime(0, n.q0 + x) - n.pos end
    return STEP[pts.rt] and x / bps or x / n.rate
  end
  for _, p in ipairs(pts) do
    local s = sec(p.x)
    if not rt then p.x = r.TimeMap2_timeToQN(0, n.pos + s) - n.q0
    else p.x = STEP[rt] and s * bps or s * n.rate end
  end
  pts.rt = rt
  return true
end
-- the keys: Retrigger  Item  Transients  1/4  1/8  1/16, for the parameter in view of the selected items
-- (none selected: all of them), and the sensitivity of Transients
function NM.rt_w() return 336 end
function NM.rt_keys(tr, x, y, w, dl)
  local k = st.lane
  local list, cur, mixed = {}, nil, false
  for _, n in ipairs(st.notes) do
    local pts = k and (n.sel or st.nsel == 0) and n.lanes and n.lanes[k]
    if pts then
      if #list > 0 and pts.rt ~= cur then mixed = true end
      cur = pts.rt
      list[#list + 1] = n
    end
  end
  local has = #list > 0
  r.ImGui_DrawList_AddText(dl, x, y + 3, has and C.label or C.dim, "Retrigger")
  local function set(rt)
    if not has then H.say("first let these items move a knob: Modulation, then drag it"); return end
    local ch = {}
    for _, n in ipairs(list) do if NM.rt_set(n, k, rt) then ch[#ch + 1] = n end end
    if #ch > 0 then NM.save(ch); NM.undo("retrigger") end
  end
  local px = x + 56
  local kind = cur and cur:sub(1, 1) == "t" and "t" or cur
  for q, e in ipairs(RT) do
    local kw = q == 1 and 36 or q == 2 and 68 or 32
    r.ImGui_SetCursorScreenPos(ctxf(), px, y + 1)
    local on = has and not mixed and kind == e[2]
    if U.key("nmrt" .. q, e[1], on, kw, 18, q == 1 and "The curve runs once, over the whole item"
      or (q == 2 and "The curve starts again at every hit in the sound (found as in Clip Edit)"
        or "The curve starts again at every " .. e[1] .. " note of the project")
        .. ",\nand runs until the next one. Draw it in any of them: they all follow.\nFor the parameter in view, in "
        .. (st.nsel > 0 and "the selected items" or "all items of the track") .. (mixed and " (they differ now)" or "")) and not on then
      set(e[2] == "t" and "t" .. sens0() or e[2])
    end
    px = px + kw + 1
  end
  if has and not mixed and kind == "t" then
    r.ImGui_SetCursorScreenPos(ctxf(), px + 5, y + 1)
    local s = cur:sub(2, 2)
    if U.key("nmrts", SENS[s][3], false, 42, 18, "How sensitive: " .. SENS[s][1] .. ". A click: the next (low, mid, high).\nHigher finds softer hits too") then
      set("t" .. (s == "l" and "m" or s == "m" and "h" or "l"))
    end
  end
end

---------------------------------------------------------------- the window
local PAL = { 0xD9485AFF, 0xD9A03EFF, 0x9FBF3BFF, 0x4FB55FFF, 0x3FB8A5FF, 0x4C8FD9FF, 0x9A7BE0FF, 0xC667C9FF, 0xE0705AFF, 0xC8C23FFF, 0x62C36EFF, 0xE0568FFF }
-- the MIDI editor's own colours, grid and note colour: st.look, read again a few times a second (another
-- theme, its colour controls, another item colour)
local T
local function rgb(k, def)
  local v = r.GetThemeColor(k, 0)
  if v < 0 then return def end
  local R, G, B = r.ColorFromNative(v & 0xFFFFFF)
  return (R << 24) | (G << 16) | (B << 8) | 0xFF
end
-- a line colour with its draw mode (REAPER: low byte 0 normal, 1 add, 3 multiply; its strength above that)
local function ink(k, dm, def)
  local c = rgb(k, def)
  local m = r.GetThemeColor(dm, 0)
  local a = m >= 0 and m & 0x20000 ~= 0 and math.min(1, ((m >> 8) & 0x1FF) / 256) or 1
  if m >= 0 and m & 0xFF == 3 then                  -- (multiply: black, as strong as the colour is dark)
    local lum = (((c >> 24) & 255) * 0.3 + ((c >> 16) & 255) * 0.59 + ((c >> 8) & 255) * 0.11) / 255
    return math.floor((1 - lum) * a * 255)
  end
  return (c & 0xFFFFFF00) | math.floor(a * 255)
end
local function lighter(c, d)
  local o = 0xFF
  for sh = 8, 24, 8 do o = o | math.min(255, ((c >> sh) & 255) + d) << sh end
  return o
end
function NM.look()
  local now = r.time_precise()
  if T and T.tk == st.tk and T.audio == st.audio and now - T.at < 0.3 then return T end
  T = { at = now, tk = st.tk, audio = st.audio }
  T.nat, T.shp = rgb("midi_trackbg1", 0x2B2B2BFF), rgb("midi_trackbg2", 0x232323FF)
  T.ruler, T.rtext = rgb("midi_rulerbg", 0x1E1E1EFF), rgb("midi_rulerfg", 0x909090FF)
  T.left, T.bar = rgb("midi_leftbg", 0x1E1E1EFF), rgb("col_main_bg2", 0x1E1E1EFF)
  T.k1, T.k2, T.k3 = rgb("midi_pkey1", 0xC9C9C9FF), rgb("midi_pkey2", 0x1B1B1BFF), rgb("midi_pkey3", 0x606060FF)
  T.cur = rgb("midi_editcurs", 0xF0F0F0FF)
  T.meas = ink("midi_grid2", "midi_griddm2", 0x4A4A4AFF)
  T.beat = ink("midi_grid3", "midi_griddm3", 0x3A3A3AFF)
  T.sub = ink("midi_grid1", "midi_griddm1", 0x303030FF)
  T.oct = ink("midi_gridhc", "midi_gridhcdm", 0x1C1C1CFF)
  T.row = ink("midi_gridh", "midi_gridhdm", 0x1C1C1CFF)
  -- a theme with a light editor: dark text and lines
  local lum = ((T.ruler >> 24) & 255) * 0.3 + ((T.ruler >> 16) & 255) * 0.59 + ((T.ruler >> 8) & 255) * 0.11
  T.light = lum > 120
  T.text = T.light and 0x2E3033FF or C.label
  T.zero = T.light and 0x00000090 or 0xFFFFFF50
  T.part = T.light and 0x00000022 or 0xFFFFFF12
  T.grid = st.tk and r.ValidatePtr(st.tk, "MediaItem_Take*") and r.MIDI_GetGrid(st.tk)
    or (select(2, r.GetSetProjectGrid(0, false)) or 0.0625) * 4
  -- notes: the item's or the track's colour when the editor has them so; else a colour per pitch (its
  -- velocity and channel colours come from a picture)
  if st.tk and r.ValidatePtr(st.tk, "MediaItem_Take*") then
    local c
    if r.GetToggleCommandStateEx(32060, 40769) == 1 then c = r.GetDisplayedMediaItemColor2(r.GetMediaItemTake_Item(st.tk), st.tk)
    elseif r.GetToggleCommandStateEx(32060, 40768) == 1 then c = r.GetTrackColor(r.GetMediaItemTake_Track(st.tk)) end
    if c and c ~= 0 then
      local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
      local function f(v) return math.floor(v * 0.765 + 0.5) end      -- (as dark as the editor draws them)
      T.note = (f(R) << 24) | (f(G) << 16) | (f(B) << 8) | 0xFF
    end
  end
  local SK = r.TKBIT_SKIN                            -- (Follow TK Theme: these are the theme's already)
  if SK and SK.on then
    for _, k in ipairs({ "nat", "shp", "ruler", "rtext", "left", "bar", "k1", "k2", "k3", "cur", "meas", "beat", "sub", "oct", "row", "note" }) do
      if T[k] and T[k] > 0xFF then SK.keep(T[k]) end
    end
    if T.note then SK.keep(lighter(T.note, 0x3D)) end
    if SK.other then                                 -- (any theme: text that reads on what is behind it)
      local function on_bg(c, bg)
        local function l(v) return ((v >> 24) & 255) * 0.3 + ((v >> 16) & 255) * 0.59 + ((v >> 8) & 255) * 0.11 end
        if math.abs(l(c) - l(bg)) >= 90 then return c end
        return l(bg) > 120 and 0x26282AFF or 0xC8CACCFF
      end
      T.text, T.rtext, T.ltext = on_bg(T.text, T.ruler), on_bg(T.rtext, T.ruler), on_bg(T.rtext, T.left)
      T.text = T.text ~ 0x100                        -- (a shade of its own: only this text is kept, not every label)
      T.bar = SK.panel
      for _, k in ipairs({ "text", "rtext", "ltext", "bar" }) do SK.keep(T[k]) end
    end
    if T.light then SK.keep(T.text) end
  end
  return T
end
local function ncol(n)
  if n.audio then
    local c = n.col or PAL[8]
    return n.sel and lighter(c, 0x3D) or c
  end
  if T and T.note then return n.sel and lighter(T.note, 0x3D) or T.note end
  return PAL[(n.p * 5) % 12 + 1]
end
local function al(col, a) return (col & 0xFFFFFF00) | math.floor(clamp(a, 0, 255)) end
local NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local BLACK = { [1] = true, [3] = true, [6] = true, [8] = true, [10] = true }
local function pct(v) return ("%+.1f %%"):format(v * 100) end
-- the icon: a note with a routing arrow
function NM.icon(dl, cx, cy, col)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 8, cy - 2.5, cx - 1, cy + 2.5, col, 1)
  r.ImGui_DrawList_AddLine(dl, cx + 1, cy, cx + 6, cy, col, 1.3)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + 8, cy, cx + 4.5, cy - 3, cx + 4.5, cy + 3, col)
end
-- the item's span, in quarter notes
function NM.ispan()
  if st.audio then                                   -- (the selected items, else all of them)
    local a, b = 1e18, -1e18
    for _, n in ipairs(st.notes) do
      if n.sel or st.nsel == 0 then a, b = math.min(a, n.q0), math.max(b, n.q0 + n.len) end
    end
    if b > a then return a, b end
    return 0, 4
  end
  local it = r.GetMediaItemTake_Item(st.tk)
  local p = r.GetMediaItemInfo_Value(it, "D_POSITION")
  return r.TimeMap2_timeToQN(0, p), r.TimeMap2_timeToQN(0, p + r.GetMediaItemInfo_Value(it, "D_LENGTH"))
end
function NM.fit(w, h)
  local v = st.view
  if st.refit then v.fitn = type(st.refit) == "string" and st.refit or nil end
  local a, b = NM.ispan()
  if v.fitn == "all" then                            -- (all audio items)
    a, b = 1e18, -1e18
    for _, n in ipairs(st.notes) do a, b = math.min(a, n.q0), math.max(b, n.q0 + n.len) end
    if b <= a then a, b = 0, 4 end
  end
  if not st.audio and v.fitn then                    -- the notes themselves, or the selected ones
    local qa, qb, lo, hi = 1e18, -1e18, 127, 0
    for _, n in ipairs(st.notes) do
      if n.sel or v.fitn ~= "sel" then
        qa, qb, lo, hi = math.min(qa, n.q0), math.max(qb, n.q0 + n.len), math.min(lo, n.p), math.max(hi, n.p)
      end
    end
    if qb > qa then
      v.zx = clamp(w / ((qb - qa) * 1.04), 2, 4000)
      v.q0 = (qa + qb) / 2 - w / v.zx / 2
      v.zy = clamp(h / (hi - lo + 3), 3, 28)
      v.top = (lo + hi + 1) / 2 + h / v.zy / 2
      return
    end
  end
  v.q0, v.zx = a - (b - a) * 0.01, w / math.max(0.25, (b - a) * 1.02)
  if st.audio then return end
  local lo, hi = 127, 0
  for _, n in ipairs(st.notes) do lo, hi = math.min(lo, n.p), math.max(hi, n.p) end
  if hi < lo then lo, hi = 54, 66 end
  lo, hi = lo - 3, hi + 3
  while hi - lo < 14 do lo, hi = lo - 1, hi + 1 end
  v.zy = clamp(h / (hi - lo + 1), 5, 16)
  v.top = (lo + hi + 1) / 2 + h / v.zy / 2
end
function NM.grid(x, y, w, h, dl)
  local v = st.view
  local last = v.q0 + w / v.zx
  NM.look()
  -- the editor's grid; lines closer than 5 pixels are left out
  local step = math.max(1 / 64, T.grid)
  while step * v.zx < 5 and step < 1 do step = step * 2 end
  if step * v.zx < 5 then step = nil end
  local _, ms, me = r.TimeMap_QNToMeasures(0, v.q0)
  local guard = 0
  while ms and ms <= last and guard < 2000 do
    guard = guard + 1
    if step then
      local k = 1
      while ms + k * step < me - 1e-6 do
        local b = ms + k * step
        local px = math.floor(x + (b - v.q0) * v.zx)
        if px >= x and px <= x + w then
          local f = (b - ms) % 1
          r.ImGui_DrawList_AddRectFilled(dl, px, y, px + 1, y + h, (f < 1e-6 or f > 1 - 1e-6) and T.beat or T.sub)
        end
        k = k + 1
      end
    end
    local px = math.floor(x + (ms - v.q0) * v.zx)
    if px >= x then r.ImGui_DrawList_AddRectFilled(dl, px, y, px + 1, y + h, T.meas) end
    if me <= ms then break end
    _, ms, me = r.TimeMap_QNToMeasures(0, me + 1e-6)
  end
end
function NM.ruler(x, y, w, h, dl)
  local v, ctx = st.view, ctxf()
  NM.look()
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, T.ruler)
  r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)
  local num, ms, me = r.TimeMap_QNToMeasures(0, v.q0)
  local guard, lastx = 0, -100
  while ms and ms <= v.q0 + w / v.zx and guard < 2000 do
    guard = guard + 1
    local px = x + (ms - v.q0) * v.zx
    if px - lastx > 34 then
      r.ImGui_DrawList_AddLine(dl, px, y, px, y + h, T.rtext, 1)
      r.ImGui_DrawList_AddTextEx(dl, fontf(), 10, px + 4, y + 1, T.rtext, tostring(math.floor(num)))
      lastx = px
    end
    if me <= ms then break end
    num, ms, me = r.TimeMap_QNToMeasures(0, me + 1e-6)
  end
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##nmruler", w, h)
  if r.ImGui_IsItemClicked(ctx, 0) then
    local mx = r.ImGui_GetMousePos(ctx)
    r.SetEditCurPos(r.TimeMap2_QNToTime(0, v.q0 + (mx - x) / v.zx), false, true)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, st.audio and "Click: the edit cursor. Double-click: the selected items in view, or all.\nWheel: sideways, Ctrl: zoom"
      or "Click: the edit cursor. Double-click: the whole item in view.\nWheel: up and down, Shift: sideways, Ctrl: zoom, Alt: taller notes")
    if r.ImGui_IsMouseDoubleClicked(ctx, 0) then st.refit = true end
  end
end

-- select notes: f(note) -> true or false
local function choose(f)
  if st.audio then
    local _, ctrl = H.mods()
    for k = ctrl and -1 or r.CountSelectedMediaItems(0) - 1, 0, -1 do       -- (those of other tracks, as in the arrange)
      local it = r.GetSelectedMediaItem(0, k)
      if it and r.GetMediaItemTrack(it) ~= st.tr then r.SetMediaItemSelected(it, false) end
    end
    for _, n in ipairs(st.notes) do
      local s = f(n) and true or false
      if s ~= n.sel and r.ValidatePtr(n.item, "MediaItem*") then r.SetMediaItemSelected(n.item, s) end
    end
    r.UpdateArrange()
    NM.refresh(st.tr, true)
    return
  end
  for _, n in ipairs(st.notes) do
    local s = f(n) and true or false
    if s ~= n.sel then r.MIDI_SetNote(st.tk, n.i, s, nil, nil, nil, nil, nil, nil, true) end
  end
  NM.refresh(st.tr, true)
end

---------------------------------------------------------------- editing the notes
-- the basics in the piano roll: move, longer or shorter, add, delete. A drag only changes what the window
-- shows; the take gets it when the mouse goes up, as one step. REAPER moves a note's notation event along
-- (and deletes it along), so its modulation stays with it.
-- ch = { { n = the note (nil: a new one), s, e (ppq), p, c = channel, vel }, ... }, del = { [index] = true }
function NM.note_apply(ch, del)
  local tk, by = st.tk, {}
  del = del or {}
  local mine = {}
  for _, t in ipairs(ch) do if t.n then mine[t.n.i] = true end end
  local function put(t)
    local k = t.c * 128 + t.p
    by[k] = by[k] or {}
    table.insert(by[k], t)
  end
  for _, t in ipairs(ch) do t.new = true; put(t) end
  for _, n in ipairs(st.notes) do
    local k = n.ch * 128 + n.p
    if not mine[n.i] and not del[n.i] and by[k] then put({ n = n, s = n.s, e = n.e, p = n.p, c = n.ch }) end
  end
  -- what would overlap on the same pitch: as REAPER corrects it, a note ends where the next one starts; one
  -- that starts at the same place makes way
  for _, l in pairs(by) do
    table.sort(l, function(a, b) if a.s ~= b.s then return a.s < b.s end return (a.new and 1 or 0) < (b.new and 1 or 0) end)
    for k = 1, #l - 1 do
      local a, b = l[k], l[k + 1]
      if a.new or b.new then
        if a.s == b.s then
          if a.n then del[a.n.i] = true end
          a.gone = true
        elseif a.e > b.s then a.e, a.cut = b.s, true end
      end
    end
  end
  local idx, gone = {}, 0
  for _, n in ipairs(st.notes) do
    if del[n.i] then gone = gone + 1 end
    idx[n.i] = n.i - gone
  end
  r.MIDI_DisableSort(tk)
  -- (their notation events first: one left behind would stick to the note that comes in their place)
  local ev = {}
  for _, n in ipairs(st.notes) do if del[n.i] and n.ev then ev[#ev + 1] = n.ev end end
  table.sort(ev, function(a, b) return a > b end)
  for _, k in ipairs(ev) do r.MIDI_DeleteTextSysexEvt(tk, k) end
  for k = #st.notes, 1, -1 do
    local i = st.notes[k].i
    if del[i] then r.MIDI_DeleteNote(tk, i) end
  end
  for _, l in pairs(by) do
    for _, t in ipairs(l) do
      if t.cut and not t.new and not t.gone then r.MIDI_SetNote(tk, idx[t.n.i], nil, nil, nil, t.e, nil, nil, nil, true) end
    end
  end
  -- (in the order in which none lands on the old place of one that still has to go)
  local mv, ds, dp = {}, 0, 0
  for _, t in ipairs(ch) do
    if t.n and not t.gone then
      mv[#mv + 1] = t
      ds, dp = ds + t.s - t.n.s, dp + t.p - t.n.p
    end
  end
  table.sort(mv, function(a, b)
    if a.n.s ~= b.n.s then return (a.n.s < b.n.s) == (ds <= 0) end
    if a.n.p ~= b.n.p then return (a.n.p < b.n.p) == (dp <= 0) end
    return a.n.i < b.n.i
  end)
  for _, t in ipairs(mv) do r.MIDI_SetNote(tk, idx[t.n.i], t.n.sel, nil, t.s, t.e, nil, t.p, nil, true) end
  for _, t in ipairs(ch) do
    if not t.n and not t.gone then r.MIDI_InsertNote(tk, true, false, t.s, t.e, t.c, t.p, t.vel or 96, true) end
  end
  r.MIDI_Sort(tk)
  NM.refresh(st.tr, true)
end
-- does it snap: the MIDI editor's own switch, Shift the other way
local function snapping()
  local on = r.GetToggleCommandStateEx(32060, 1014) ~= 0
  if (H.mods()) then return not on end
  return on
end
-- a place on the editor's grid, counted from its bar line; down = the line before it
local function snap(q, down)
  local _, ms = r.TimeMap_QNToMeasures(0, q + 1e-9)
  local g = math.max(1 / 128, NM.look().grid)
  local k = (q - (ms or 0)) / g
  return (ms or 0) + (down and math.floor(k + 1e-6) or math.floor(k + 0.5)) * g
end
-- where notes can be: inside the item, and inside its source (a looped item repeats that)
local function room()
  local a, b = NM.ispan()
  local L, inq = r.GetMediaSourceLength(r.GetMediaItemTake_Source(st.tk))
  if inq and L > 0 then
    local rate = math.max(0.01, r.GetMediaItemTakeInfo_Value(st.tk, "D_PLAYRATE"))
    b = math.min(b, math.max(a + 0.01, r.MIDI_GetProjQNFromPPQPos(st.tk, 0) + L / rate))
  end
  return a, b
end
-- the drag: mode "move", "len" (its end) or "start"; i = the note the mouse has, all selected ones go along
function NM.nd_begin(mode, i, mx, p)
  local g = st.notes[i + 1]
  if not g then return end
  local nd = { mode = mode, mx = mx, p = p, g = nil, l = {} }
  for _, n in ipairs(st.notes) do
    if n.sel or n.i == i then
      local e = { n = n, q0 = n.q0, len = n.len, p = n.p }
      nd.l[#nd.l + 1] = e
      if n.i == i then nd.g = e end
    end
  end
  st.nd = nd
end
function NM.nd_move(mx, p)
  local nd, v = st.nd, st.view
  local d, sn = (mx - nd.mx) / v.zx, snapping()
  local a, b = room()
  local lo, hi = -1e9, 1e9
  if nd.mode == "move" then
    if sn then d = snap(nd.g.q0 + d) - nd.g.q0 end
    local dp = p - nd.p
    for _, e in ipairs(nd.l) do
      lo, hi = math.max(lo, math.min(0, a - e.q0)), math.min(hi, math.max(0, b - e.q0 - e.len))
      dp = clamp(dp, -e.p, 127 - e.p)
    end
    d = clamp(d, lo, hi)
    for _, e in ipairs(nd.l) do e.n.q0, e.n.p = e.q0 + d, e.p + dp end
    nd.d, nd.dp = d, dp
  else
    local tiny = 1 / 64
    local at = nd.mode == "len" and nd.g.q0 + nd.g.len or nd.g.q0
    if sn then d = snap(at + d) - at end
    for _, e in ipairs(nd.l) do
      local x, y = e.q0, e.q0 + e.len
      if nd.mode == "len" then
        y = clamp(y + d, x + math.min(e.len, sn and math.min(NM.look().grid, 1) or tiny), math.max(y, b))
      else x = clamp(x + d, math.min(x, a), y - math.min(e.len, tiny)) end
      e.n.q0, e.n.len = x, y - x
    end
    nd.d, nd.dp = d, 0
  end
end
function NM.nd_end()
  local nd = st.nd
  st.nd = nil
  if not nd or not st.tk or not r.ValidatePtr(st.tk, "MediaItem_Take*") then return end
  local ch = {}
  for _, e in ipairs(nd.l) do
    local n = e.n
    if math.abs(n.q0 - e.q0) > 1e-6 or math.abs(n.len - e.len) > 1e-6 or n.p ~= e.p then
      local s = math.abs(n.q0 - e.q0) < 1e-6 and n.s or rnd(r.MIDI_GetPPQPosFromProjQN(st.tk, n.q0))
      local en = nd.mode == "move" and s + (n.e - n.s) or nd.mode == "start" and n.e or rnd(r.MIDI_GetPPQPosFromProjQN(st.tk, n.q0 + n.len))
      ch[#ch + 1] = { n = n, s = s, e = math.max(s + 1, en), p = n.p, c = n.ch }
      n.p = e.p                                       -- (as it still is in the take)
    end
  end
  if #ch == 0 then NM.refresh(st.tr, true); return end
  if nd.mode ~= "move" then st.nlen = nd.g.n.len end
  NM.note_apply(ch)
  NM.undo((nd.mode == "move" and "move" or "length of") .. (#ch == 1 and " note" or " notes"))
end
-- a new note at quarter note q; the mouse is still down: going on makes it longer. Its length: of the note
-- made or clicked last, else what the MIDI editor has for new notes
function NM.note_add(q, p, mx)
  local a, b = room()
  if q < a - 1e-6 or q >= b or p < 0 or p > 127 then return end
  if snapping() then q = math.max(a, snap(q, true)) end
  local grid, _, own = r.MIDI_GetGrid(st.tk)
  local len = st.nlen or own and own > 0 and own or grid or 0.25
  local ed, c, vel = r.MIDIEditor_GetActive(), 0, 96
  if ed then
    c = clamp(r.MIDIEditor_GetSetting_int(ed, "default_note_chan"), 0, 15)
    vel = clamp(r.MIDIEditor_GetSetting_int(ed, "default_note_vel"), 1, 127)
  elseif st.notes[1] then c, vel = st.notes[1].ch, math.floor(st.notes[1].vel) end
  r.MIDI_SelectAll(st.tk, false)
  NM.refresh(st.tr, true)
  local s = rnd(r.MIDI_GetPPQPosFromProjQN(st.tk, q))
  local e = rnd(r.MIDI_GetPPQPosFromProjQN(st.tk, math.min(b, q + len)))
  NM.note_apply({ { s = s, e = math.max(s + 1, e), p = p, c = c, vel = vel } })
  NM.undo("add note")
  for _, n in ipairs(st.notes) do
    if n.s == s and n.p == p and n.ch == c then st.nd0 = { mode = "len", i = n.i, mx = mx, p = p } end
  end
end
function NM.note_del(f)
  local del, k = {}, 0
  for _, n in ipairs(st.notes) do if f(n) then del[n.i] = true; k = k + 1 end end
  if k == 0 then return false end
  NM.note_apply({}, del)
  NM.undo(k == 1 and "delete note" or "delete notes")
  return true
end
-- right-click on a note
function NM.note_menu()
  local ctx = ctxf()
  if not r.ImGui_BeginPopup(ctx, "##nmnote") then return end
  local l = NM.sel()
  if #l == 0 or not st.tk then r.ImGui_CloseCurrentPopup(ctx)
  else
    U.text_col(C.dim, #l == 1 and NAMES[l[1].p % 12 + 1] .. (math.floor(l[1].p / 12) - 1) or count(#l, "note"):upper())
    r.ImGui_SetNextItemWidth(ctx, 150)
    local ok, vel = r.ImGui_SliderInt(ctx, "Velocity##nmvel", math.floor(l[1].vel), 1, 127)
    if ok then
      for _, n in ipairs(l) do r.MIDI_SetNote(st.tk, n.i, nil, nil, nil, nil, nil, nil, vel, true) end
      r.MIDI_Sort(st.tk)
      NM.refresh(st.tr, true)
      NM.undo("velocity")
    end
    if U.mi("Open the MIDI editor", "double-click") then NM.editor_open(r.GetMediaItemTake_Item(st.tk)) end
    if U.mi(#l == 1 and "Delete note" or "Delete notes", "Delete") then NM.note_del(function(n) return n.sel end) end
  end
  r.ImGui_EndPopup(ctx)
end
-- the key in the corner above the keyboard: everything that is there in view
function NM.zoom_key(x, y, w, h)
  local ctx, v = ctxf(), st.view
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local shift = H.mods()
  if U.key("nmzoom", function(dl, cx, cy, col)
    for _, a in ipairs({ -1, 1 }) do                 -- (two arrows to the sides of a frame)
      r.ImGui_DrawList_AddLine(dl, cx + a * 12, cy - 4, cx + a * 12, cy + 4, col, 1.2)
      r.ImGui_DrawList_AddLine(dl, cx + a * 2, cy, cx + a * 8, cy, col, 1.2)
      r.ImGui_DrawList_AddTriangleFilled(dl, cx + a * 10, cy, cx + a * 6.5, cy - 3, cx + a * 6.5, cy + 3, col)
    end
  end, false, w, h, st.audio and "Zoom to the selected items; again: all items of the track"
    or "Zoom to the notes: from the first to the last, and from the lowest to the highest.\nAgain: the whole item. Shift: the selected notes") then
    if st.audio then st.refit = st.nsel > 0 and not (v.auto and v.fitn == "sel") and "sel" or "all"
    elseif shift and st.nsel > 0 then st.refit = "sel"
    else st.refit = not (v.auto and v.fitn == "notes") and #st.notes > 0 and "notes" or true end
  end
end
---------------------------------------------------------------- operators in the window
-- (set in the Inspector; here: marks on the notes, and Chance as a row of its own)
local SHORT = { "1st", "not 1st", "prev", "no prev", "key", "no key", "chan", "no chan", "fill", "no fill" }
function NM.op_short(o)
  local t = {}
  if o.on & 1 ~= 0 and o.ch < 100 then t[#t + 1] = ("%.0f%%"):format(o.ch) end
  if o.on & 2 ~= 0 and (o.rp > 1 or o.rp < -1) then t[#t + 1] = o.rp > 1 and "x" .. o.rp or NM.op_rtext(o.rp) end
  if o.on & 4 ~= 0 and o.occ > 0 then t[#t + 1] = SHORT[o.occ] end
  if o.on & 8 ~= 0 and o.rl > 1 then
    local s = ""
    for q = 0, o.rl - 1 do s = s .. (o.rs & (1 << q) ~= 0 and q + 1 or "-") end
    t[#t + 1] = s
  end
  return table.concat(t, " ")
end
-- where repeat k of note n starts, in quarter notes from its start (as the JSFX has it)
function NM.op_piece(o, len, k)
  local t = o.rp > 1 and k / o.rp * len or k * 4 / -o.rp
  if o.cu ~= 0 and len > 0 and t < len then t = (t / len) ^ (2 ^ (-2 * o.cu)) * len end
  return t
end
-- on a note in the piano roll: lines where it repeats, and the rest in short
function NM.op_mark(dl, n, xa, ya, xb, yb, zx)
  local o = n.op
  local ic = 0x101010D0
  if o.on & 2 ~= 0 and (o.rp > 1 or o.rp < -1) then
    local px = xa
    for k = 1, 200 do
      local t = NM.op_piece(o, n.len, k)
      if o.rp > 1 and k >= o.rp or t >= n.len - 1e-6 then break end
      local q = xa + t * zx
      if q - px >= 3 then r.ImGui_DrawList_AddLine(dl, q, ya + 1, q, yb - 1, ic, 1); px = q end
    end
  end
  if yb - ya < 5 then return end
  local s = NM.op_short(o)
  if s == "" then                                    -- (all of it off for now)
    return
  elseif xb - xa > 16 and yb - ya >= 10 then
    r.ImGui_DrawList_PushClipRect(dl, xa + 1, ya, xb - (n.lanes and 12 or 1), yb, true)
    r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, xa + 3, (ya + yb) / 2 - 6, 0x101010FF, s)
    r.ImGui_DrawList_PopClipRect(dl)
  else r.ImGui_DrawList_AddTriangleFilled(dl, xa, ya, xa + 5, ya, xa, ya + 5, 0x101010FF) end
end
-- Chance: a bar per note, as the MIDI editor's velocity lane
function NM.chances(x, y, w, h, kw, dl)
  local ctx, v = ctxf(), st.view
  local rx, rw = x + kw, math.max(1, w - kw)
  local top, bot = y + 12, y + h - 5
  local T = NM.look()
  local function X(q) return rx + (q - v.q0) * v.zx end
  local function Yc(c) return bot - c / 100 * (bot - top) end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, T.ruler)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, rx, y + h, T.left)
  for _, c in ipairs({ 100, 50, 0 }) do
    if c ~= 50 or h > 60 then r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, x + 5, Yc(c) - 6, T.ltext or T.rtext, c .. " %") end
  end
  r.ImGui_DrawList_PushClipRect(dl, rx, y, x + w, y + h, true)
  NM.grid(rx, y, rw, h, dl)
  for _, c in ipairs({ 100, 50, 0 }) do r.ImGui_DrawList_AddLine(dl, rx, Yc(c), x + w, Yc(c), c == 0 and T.zero or T.part, 1) end
  local mx, my = r.ImGui_GetMousePos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, rx, y)
  r.ImGui_InvisibleButton(ctx, "##nmchance", rw, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if r.ImGui_IsItemClicked(ctx, 0) then st.last = "lane" end
  local best, hit = 1e9, nil
  for pass = 1, 2 do                                 -- (the selected ones on top)
    for _, n in ipairs(st.notes) do
      local xa, xb = X(n.q0), math.max(X(n.q0) + 5, X(n.q0 + n.len) - 1)
      if (pass == 2) == (n.sel or false) and xb >= rx and xa <= x + w then
        local c = n.op and n.op.ch or 100
        local off = n.op and n.op.on & 1 == 0
        local live = n.sel or st.nsel == 0
        local col, yc = ncol(n), Yc(c)
        r.ImGui_DrawList_AddRectFilled(dl, xa, yc, xb, bot, al(col, off and 15 or live and 70 or 30))
        r.ImGui_DrawList_AddRectFilled(dl, xa, yc - 1, xb, yc + 1, al(col, off and 90 or live and 255 or 130))
        r.ImGui_DrawList_AddRectFilled(dl, xa - 1, yc - 3, xa + 5, yc + 3, al(col, live and 255 or 130), 3)
        local s = n.op and NM.op_short(n.op) or ""
        if s ~= "" and xb - xa > 14 then
          r.ImGui_DrawList_PushClipRect(dl, xa, y, xb, y + h, true)
          r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, xa + 7, math.min(yc + 3, bot - 11), T.text, s)
          r.ImGui_DrawList_PopClipRect(dl)
        end
        if mx >= xa - 2 and mx <= xb + 1 then
          local d = math.abs(my - yc) + (n.sel and 0 or st.nsel > 0 and 12 or 0)
          if d < best then best, hit = d, n end
        end
      end
    end
  end
  local function put(l, what)
    if #l == 0 then return end
    local function go()
      for _, n in ipairs(l) do n.op = NM.op_norm(n.op) end
      st.ocnt, st.omap = nil, nil
      NM.write(st.tk, l, st.id or 0)
      NM.refresh(st.tr, true)
      NM.undo(what)
    end
    if not NM.op_dev(st.tr) then                     -- (the device after the frame, see NM.lane_make)
      local tr = st.tr
      H.later(function()
        if not r.ValidatePtr2(0, tr, "MediaTrack*") or NM.op_dev(tr) then return end
        r.Undo_BeginBlock2(0)
        NM.op_add(tr)
        r.Undo_EndBlock2(0, "Note modulation: operators on this track", -1)
        M.rescan(tr)
        NM.refresh(tr, true)
      end)
    end
    go()
  end
  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) and hit then
    st.cd = nil
    local l = {}
    for _, n in ipairs(st.notes) do
      if n.op and n.op.ch < 100 and (n.i == hit.i or hit.sel and n.sel) then n.op.ch = 100; l[#l + 1] = n end
    end
    put(l, "note chance")
  elseif r.ImGui_IsItemClicked(ctx, 0) and hit then
    st.cd = { i = hit.i, all = hit.sel, c = hit.op and hit.op.ch or 100, my = my, set = nil }
  end
  local cd = st.cd
  if cd and act then
    local g = st.notes[cd.i + 1]
    local to = clamp(rnd(cd.c - (my - cd.my) / math.max(1, bot - top) * 100), 0, 100)
    if math.abs(my - cd.my) > 2 or cd.set then
      local d = to - (g and g.op and g.op.ch or 100)
      if g and d ~= 0 then
        local l = {}
        for _, n in ipairs(st.notes) do
          if n.i == cd.i or cd.all and n.sel then
            n.op = n.op or NM.op_new()
            n.op.ch = clamp(n.op.ch + d, 0, 100)
            l[#l + 1] = n
          end
        end
        cd.set = true
        put(l, "note chance")
      end
    end
    r.ImGui_SetTooltip(ctx, to .. " %")
  elseif cd and not r.ImGui_IsMouseDown(ctx, 0) then st.cd = nil end
  if hov and hit and not act then
    r.ImGui_SetTooltip(ctx, ("%s%d   chance %.0f %%"):format(NAMES[hit.p % 12 + 1], math.floor(hit.p / 12) - 1, hit.op and hit.op.ch or 100)
      .. "\nDrag: how often the note plays (a selected one takes the others along). Double-click: always.\nRepeats, Occurrence and Recurrence are in the Inspector, under Operators")
  end
  r.ImGui_DrawList_PopClipRect(dl)
  return hov
end
-- the notes: a piano roll to see and select them, with the modulation of the parameter over them
function NM.roll(x, y, w, h, kw, dl)
  local ctx, v = ctxf(), st.view
  local rx, rw = x + kw, math.max(1, w - kw)
  local function X(q) return rx + (q - v.q0) * v.zx end
  local function Y(p) return y + (v.top - p) * v.zy end          -- (pitch p's row: Y(p + 1) to Y(p))
  local p0, p1 = math.max(0, math.floor(v.top - h / v.zy)), math.min(127, math.floor(v.top))
  r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)
  NM.look()
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, T.nat)
  for p = p0, p1 do
    if BLACK[p % 12] then r.ImGui_DrawList_AddRectFilled(dl, rx, Y(p + 1), x + w, Y(p), T.shp) end
    if v.zy >= 5 or p % 12 == 0 then r.ImGui_DrawList_AddRectFilled(dl, rx, Y(p) - 1, x + w, Y(p), p % 12 == 0 and T.oct or T.row) end
  end
  NM.grid(rx, y, rw, h, dl)
  local q0, q1 = NM.ispan()
  local mx, my = r.ImGui_GetMousePos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, rx, y)
  r.ImGui_InvisibleButton(ctx, "##nmroll", rw, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local down, up = r.ImGui_IsItemActivated(ctx), r.ImGui_IsItemDeactivated(ctx)
  local flash = st.on and (r.time_precise() * 1.8) % 1 < 0.55
  local hit, edge
  local shift, ctrl, alt = H.mods()
  for _, n in ipairs(st.notes) do
    local xa, xb = X(n.q0), X(n.q0 + n.len)
    local ya, yb = Y(n.p + 1) + 0.5, Y(n.p) - 0.5
    if xb >= rx and xa <= x + w and yb >= y and ya <= y + h then
      xb = math.max(xb, xa + 3)
      local dim = n.mute or n.q0 + n.len <= q0 or n.q0 >= q1
      r.ImGui_DrawList_AddRectFilled(dl, xa, ya, xb, yb, al(ncol(n), dim and 70 or (T.note or n.sel) and 255 or 175), 1)
      r.ImGui_DrawList_AddRect(dl, xa, ya, xb, yb, 0x101010C0, 1, 0, 1)
      if n.sel and (st.on or not T.note) then
        r.ImGui_DrawList_AddRect(dl, xa - 0.5, ya - 0.5, xb + 0.5, yb + 0.5, flash and C.accent or 0xFFFFFFFF, 1, 0, 1.4)
      end
      -- Bitwig's mark at the end of a note that modulates: bright when it is this parameter
      if n.lanes and next(n.lanes) and xb - xa > 12 then
        local cy = (ya + yb) / 2
        local ic = st.lane and n.lanes[st.lane] and 0xFFFFFFFF or 0x101010B0
        r.ImGui_DrawList_AddCircleFilled(dl, xb - 9, cy, 1.7, ic, 8)
        r.ImGui_DrawList_AddLine(dl, xb - 8, cy, xb - 4, cy, ic, 1)
        r.ImGui_DrawList_AddTriangleFilled(dl, xb - 2, cy, xb - 5, cy - 2.2, xb - 5, cy + 2.2, ic)
      end
      if n.op and st.tk then NM.op_mark(dl, n, xa, ya, xb, yb, v.zx) end
      if hov and mx >= xa and mx <= xb + 3 and my >= ya and my <= yb then
        hit = n                                      -- (its last pixels: the end; of a long enough one the first: the start)
        local z = math.min(6, (xb - xa) / 3)
        edge = mx > xb - z and "len" or xb - xa >= 14 and mx < xa + z and "start" or nil
      end
    end
  end
  for _, n in ipairs(st.notes) do                    -- the curves over the notes
    local pts = st.lane and n.lanes and n.lanes[st.lane]
    if pts then
      local xa, xb = math.max(X(n.q0), rx - 4), math.min(X(n.q0 + n.len), x + w + 4)
      if xb > xa then
        local cy, px = (Y(n.p + 1) + Y(n.p)) / 2, xa
        while true do
          r.ImGui_DrawList_PathLineTo(dl, px, cy - NM.at(pts, (px - rx) / v.zx + v.q0 - n.q0 - 1e-9) * v.zy * 2)
          if px >= xb then break end
          px = math.min(px + 3, xb)
        end
        r.ImGui_DrawList_PathStroke(dl, n.sel and 0xF2E6D6FF or 0xF2E6D690, 0, 1.2)
      end
    end
  end
  -- a click selects (Ctrl: one more, or one less), a drag on a note moves the selected ones or their ends, a
  -- drag beside them draws a frame. Double-click: on a note the MIDI editor, beside it a new note
  local mp = math.floor(v.top - (my - y) / v.zy)     -- (the pitch under the mouse)
  local mq = v.q0 + (mx - rx) / v.zx
  if down then st.last, st.nd0, st.marq = "roll", nil, nil end
  if hov and not hit and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    st.marq = nil
    NM.note_add(mq, mp, mx)
  elseif down then
    if hit and alt then
      local i = hit.i
      NM.note_del(function(n) return n.i == i end)
      hit = nil
    elseif hit then
      if not ctrl then st.nd0, st.nlen = { mode = edge or "move", i = hit.i, mx = mx, my = my, p = mp }, hit.len end
      local i, was = hit.i, hit.sel
      st.one = was and not ctrl and i or nil          -- (one of several selected: only that one, when the mouse goes up)
      if ctrl then choose(function(n) if n.i == i then return not n.sel end return n.sel end)
      elseif not was then choose(function(n) return n.i == i end) end
    else st.marq = { x = mx, y = my, add = ctrl } end
  end
  local d0 = st.nd0
  if act and d0 and not st.nd and (math.abs(mx - d0.mx) > 3 or d0.my and math.abs(my - d0.my) > 3) then
    NM.nd_begin(d0.mode, d0.i, d0.mx, d0.p)
  end
  if act and st.nd then NM.nd_move(mx, mp) end
  if up and st.nd then st.one = nil; NM.nd_end() end
  if up then st.nd0 = nil end
  local cur = st.nd and st.nd.mode or not act and hov and hit and not ctrl and not alt and edge
  if cur == "len" or cur == "start" then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW()) end
  if st.nd then
    local g, n = st.nd.g, st.nd.g.n
    r.ImGui_SetTooltip(ctx, st.nd.mode == "move" and NAMES[n.p % 12 + 1] .. (math.floor(n.p / 12) - 1) .. ("   %+.2f beats"):format(n.q0 - g.q0)
      or ("length %.2f beats"):format(n.len))
  end
  local m = st.marq
  if act and m then
    local ax, bx, ay, by = math.min(m.x, mx), math.max(m.x, mx), math.min(m.y, my), math.max(m.y, my)
    r.ImGui_DrawList_AddRectFilled(dl, ax, ay, bx, by, al(C.accent, 30))
    r.ImGui_DrawList_AddRect(dl, ax, ay, bx, by, al(C.accent, 190), 0, 0, 1)
    m.box = { ax, bx, ay, by }
  end
  if up then
    if m then
      local b = m.box or { mx, mx, my, my }
      choose(function(n)
        return (X(n.q0 + n.len) >= b[1] and X(n.q0) <= b[2] and Y(n.p) >= b[3] and Y(n.p + 1) <= b[4]) or (m.add and n.sel)
      end)
      st.marq = nil
    elseif st.one and hit and hit.i == st.one then
      local i = st.one
      choose(function(n) return n.i == i end)
    end
    st.one = nil
  end
  if hov and hit and not act then
    local t = NAMES[hit.p % 12 + 1] .. (math.floor(hit.p / 12) - 1) .. "   velocity " .. math.floor(hit.vel or 0)
    for k, a in pairs(hit.lanes or {}) do
      local g = st.tg[k]
      t = t .. "\n" .. (g and (g.dev .. " > " .. g.name) or "(a parameter that is gone)") .. "   " .. pct(a[1].v) .. (#a > 1 and (", " .. #a .. " points") or "")
    end
    local os = hit.op and NM.op_short(hit.op) or ""
    if os ~= "" then t = t .. "\noperators: " .. os end
    if hit.other then t = t .. "\n(its modulation belongs to another track)" end
    r.ImGui_SetTooltip(ctx, t .. "\nDrag: move it, its ends: longer or shorter (Shift: snap the other way).\nAlt+click: delete. Right-click: velocity and more")
  end
  if hov and hit and not alt and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    local it = r.GetMediaItemTake_Item(st.tk)
    st.nd0 = nil
    NM.editor_open(it)
  end
  if r.ImGui_IsItemClicked(ctx, 1) and hit then
    local i = hit.i
    st.last = "roll"
    if not hit.sel then choose(function(n) return n.i == i end) end
    r.ImGui_OpenPopup(ctx, "##nmnote")
  end
  NM.note_menu()
  -- the keyboard
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + kw - 1, y + h, T.k1)
  for p = p0, p1 do
    if BLACK[p % 12] then r.ImGui_DrawList_AddRectFilled(dl, x, Y(p + 1), x + kw * 0.6, Y(p), T.k2) end
    if p % 12 == 0 or p % 12 == 5 then r.ImGui_DrawList_AddLine(dl, x, Y(p), x + kw - 1, Y(p), T.k3, 1) end
    if p % 12 == 0 then r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, x + kw - 17, Y(p) - 10, T.k2, "C" .. (p // 12 - 1)) end
  end
  r.ImGui_DrawList_PopClipRect(dl)
  return hov
end
local tight

-- the peaks of audio item n between two times, one pair per pixel; kept until the item or the view changes
local function peaks(n, t0, t1, px)
  st.pk = st.pk or {}
  local e = st.pk[n.tk]
  local key = ("%.4f %.4f %d %.5f %.5f %.5f %s"):format(t0, t1, px, n.pos, n.offs, n.rate, tostring(n.rev))
  if e and e.key == key and (e.ok or r.time_precise() < e.due) then return e end
  local src = r.GetMediaItemTake_Source(n.tk)
  local nch = math.min(2, math.max(1, r.GetMediaSourceNumChannels(src)))
  local half = nch * px
  local buf = r.new_array(half * 2)
  buf.clear()
  local got = r.GetMediaItemTake_Peaks(n.tk, px / (t1 - t0), t0, nch, px, 0, buf) & 0xFFFFF
  e = { key = key, ok = got > 0, due = r.time_precise() + 0.5 }
  local a = buf.table()
  for q = 1, got do
    local hi, lo = -9, 9
    for ch = 1, nch do
      local o = (q - 1) * nch + ch
      hi, lo = math.max(hi, a[o] or 0), math.min(lo, a[half + o] or 0)
    end
    e[q] = { hi, lo }
  end
  if not e.ok then                                   -- (no peaks yet: have REAPER make them, a bit per frame)
    if r.PCM_Source_BuildPeaks(src, 0) ~= 0 then
      if r.PCM_Source_BuildPeaks(src, 1) == 0 then r.PCM_Source_BuildPeaks(src, 2) end
      e.due = 0
    end
  end
  st.npk = (st.npk or 0) + 1
  if st.npk > 400 then st.pk, st.npk = {}, 1 end
  st.pk[n.tk] = e
  return e
end
-- the repetitions are too close together here to draw each of them
function tight(n, pts, v)
  local c = trig_of(n, pts)
  return n.len * v.zx / #c.q < 4
end
-- the audio items of the track with their waveforms, to see and select them (the piano roll's place)
function NM.waves(x, y, w, h, kw, dl)
  local ctx, v = ctxf(), st.view
  local rx, rw = x + kw, math.max(1, w - kw)
  local function X(q) return rx + (q - v.q0) * v.zx end
  NM.look()
  r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, T.nat)
  NM.grid(rx, y, rw, h, dl)
  local mx, my = r.ImGui_GetMousePos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, rx, y)
  r.ImGui_InvisibleButton(ctx, "##nmwave", rw, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local down, up = r.ImGui_IsItemActivated(ctx), r.ImGui_IsItemDeactivated(ctx)
  local flash = st.on and (r.time_precise() * 1.8) % 1 < 0.55
  local ya, yb = y + 4, y + h - 4
  local head = yb - ya > 60 and 13 or 0
  local mid, amp = (ya + head + yb) / 2, math.max(4, (yb - ya - head) / 2 - 3)
  local hit
  r.ImGui_DrawList_PushClipRect(dl, rx, y, x + w, y + h, true)
  for pass = 1, 2 do                                 -- (the selected ones on top)
    for _, n in ipairs(st.notes) do
      local xa, xb = X(n.q0), X(n.q0 + n.len)
      if (pass == 2) == n.sel and xb >= rx and xa <= x + w then
        xb = math.max(xb, xa + 3)
        local col, dim = ncol(n), n.mute and 0.35 or 1
        local va, vb = math.floor(math.max(xa, rx)), math.ceil(math.min(xb, x + w))
        r.ImGui_DrawList_AddRectFilled(dl, xa, ya, xb, yb, T.shp, 2)
        r.ImGui_DrawList_AddRectFilled(dl, xa, ya, xb, yb, al(col, (n.sel and 80 or 52) * dim), 2)
        if head > 0 then r.ImGui_DrawList_AddRectFilled(dl, xa, ya, xb, ya + head, al(col, 255 * dim), 2) end
        local px = math.max(1, vb - va)
        local t0 = r.TimeMap2_QNToTime(0, v.q0 + (va - rx) / v.zx)
        local t1 = r.TimeMap2_QNToTime(0, v.q0 + (vb - rx) / v.zx)
        if px > 2 and t1 > t0 then
          local pk = peaks(n, t0, t1, px)
          local vol = math.abs(r.GetMediaItemInfo_Value(n.item, "D_VOL") * r.GetMediaItemTakeInfo_Value(n.tk, "D_VOL"))
          local wc = al(col, (n.sel and 255 or 200) * dim)
          for q = 1, px do
            local e = pk[q]
            if e then
              local a, b = mid - clamp(e[1] * vol, -1, 1) * amp, mid - clamp(e[2] * vol, -1, 1) * amp
              r.ImGui_DrawList_AddRectFilled(dl, va + q - 1, a, va + q, math.max(b, a + 1), wc)
            end
          end
        end
        if head > 0 and vb - va > 24 then
          local lum = ((col >> 24) & 255) * 0.3 + ((col >> 16) & 255) * 0.59 + ((col >> 8) & 255) * 0.11
          r.ImGui_DrawList_PushClipRect(dl, va, ya, vb - (n.lanes and 14 or 2), yb, true)
          r.ImGui_DrawList_AddTextEx(dl, fontf(), 10, va + 4, ya + 1, lum > 110 and 0x101010FF or 0xF0F0F0FF, r.GetTakeName(n.tk))
          r.ImGui_DrawList_PopClipRect(dl)
        end
        r.ImGui_DrawList_AddRect(dl, xa, ya, xb, yb, n.sel and (flash and C.accent or 0xFFFFFFFF) or 0x101010C0, 2, 0, n.sel and 1.4 or 1)
        if n.lanes and next(n.lanes) and xb - xa > 14 then                         -- Bitwig's mark, as on the notes
          local cy = head > 0 and ya + head / 2 or ya + 6
          local ic = st.lane and n.lanes[st.lane] and 0xFFFFFFFF or 0x101010B0
          r.ImGui_DrawList_AddCircleFilled(dl, xb - 11, cy, 1.7, ic, 8)
          r.ImGui_DrawList_AddLine(dl, xb - 10, cy, xb - 6, cy, ic, 1)
          r.ImGui_DrawList_AddTriangleFilled(dl, xb - 4, cy, xb - 7, cy - 2.2, xb - 7, cy + 2.2, ic)
        end
        local pts = st.lane and n.lanes and n.lanes[st.lane]
        if pts and pts.rt then
          local c = trig_of(n, pts)
          local last = -9
          for e = rep_at(c, v.q0), #c.q do
            local q = X(c.q[e])
            if q > x + w then break end
            if q >= xa - 1 and q - last >= 5 then
              r.ImGui_DrawList_AddRectFilled(dl, math.floor(q), ya + head, math.floor(q) + 1, yb, 0xFFFFFF60)
              last = q
            end
          end
        end
        if pts and vb > va and not (pts.rt and tight(n, pts, v)) then
          local p = va
          while true do
            r.ImGui_DrawList_PathLineTo(dl, p, mid - NM.vat(n, pts, (p - rx) / v.zx + v.q0 - 1e-9) * amp)
            if p >= vb then break end
            p = math.min(p + (pts.rt and 2 or 3), vb)
          end
          r.ImGui_DrawList_PathStroke(dl, n.sel and 0xF2E6D6FF or 0xF2E6D6A0, 0, 1.3)
        end
        if hov and mx >= xa and mx <= xb and my >= ya and my <= yb then hit = n end
      end
    end
  end
  -- as the notes: a click selects (Ctrl: one more, or one less), a drag draws a frame
  local _, ctrl = H.mods()
  if down then
    if hit then
      local i, was = hit.i, hit.sel
      st.one = was and not ctrl and i or nil
      if ctrl then choose(function(n) if n.i == i then return not n.sel end return n.sel end)
      elseif not was then choose(function(n) return n.i == i end) end
    else st.marq = { x = mx, y = my, add = ctrl } end
  end
  local m = st.marq
  if act and m then
    local a, b = math.min(m.x, mx), math.max(m.x, mx)
    r.ImGui_DrawList_AddRectFilled(dl, a, ya, b, yb, al(C.accent, 30))
    r.ImGui_DrawList_AddRect(dl, a, ya, b, yb, al(C.accent, 190), 0, 0, 1)
    m.box = { a, b }
  end
  if up then
    if m then
      local b = m.box or { mx, mx }
      choose(function(n) return (X(n.q0 + n.len) >= b[1] and X(n.q0) <= b[2]) or (m.add and n.sel) end)
      st.marq = nil
    elseif st.one and hit and hit.i == st.one then
      local i = st.one
      choose(function(n) return n.i == i end)
    end
    st.one = nil
  end
  if hov and hit and not act and r.ValidatePtr(hit.tk, "MediaItem_Take*") then
    local t = r.GetTakeName(hit.tk)
    for k, a in pairs(hit.lanes or {}) do
      local g = st.tg[k]
      t = t .. "\n" .. (g and (g.dev .. " > " .. g.name) or "(a parameter that is gone)") .. "   " .. pct(a[1].v) .. (#a > 1 and (", " .. #a .. " points") or "")
    end
    if hit.other then t = t .. "\n(its modulation belongs to another track)" end
    r.ImGui_SetTooltip(ctx, t .. "\nDouble-click: this item in view")
  end
  if hov and hit and r.ImGui_IsMouseDoubleClicked(ctx, 0) then st.refit = true end
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, rx, y + h, T.left)
  r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, x + 5, mid - 6, T.ltext or T.rtext, "AUDIO")
  r.ImGui_DrawList_PopClipRect(dl)
  return hov
end

-- delete point e of output k on note n (the last one: the note no longer modulates it)
local function del_point(n, k, e)
  local pts = n.lanes[k]
  table.remove(pts, e)
  if #pts == 0 then n.lanes[k] = nil end
  NM.save({ n })
  NM.undo("delete point")
end
-- a colour per parameter (its dot in the row of keys, and its line while another one is edited)
local LORD = { 6, 2, 4, 8, 10, 5, 1, 7, 3, 12, 11, 9 }
local function lcol(k) return PAL[LORD[(k - 1) % 12 + 1]] end
-- a click on parameter k: show it and select the notes that move it. When all selected notes do
-- already, the selection stays (one note's parameters, one after the other); a click on the one in view
-- takes them all. Ctrl: add its notes to the selection, Shift: only show it
function NM.pick(k)
  local shift, ctrl = H.mods()
  local again = st.lane == k
  st.lane, st.tablane, st.chv = k, k, nil
  if shift or not st.use[k] then return end
  local function has(n) return n.lanes and n.lanes[k] ~= nil end
  if ctrl then choose(function(n) return n.sel or has(n) end); return end
  if not again and st.nsel > 0 then
    local all = true
    for _, n in ipairs(st.notes) do if n.sel and not has(n) then all = false end end
    if all then return end
  end
  choose(has)
end
-- the row of keys above the curves: every parameter the notes move, a click shows it
function NM.tabs(tr, x, y, w, h, dl)
  local ctx = ctxf()
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, NM.look().light and 0x1E1E1EFF or NM.look().bar)
  st.hot = nil
  local ks, same, mine = {}, {}, {}
  for k, g in pairs(st.tg) do
    ks[#ks + 1] = k
    same[g.name] = (same[g.name] or 0) + 1
  end
  table.sort(ks)
  for _, n in ipairs(st.notes) do
    if n.sel then for k in pairs(n.lanes or {}) do mine[k] = true end end
  end
  if not st.audio then                               -- (first: the notes' Chance)
    local on = st.chv
    local cw = r.ImGui_CalcTextSize(ctx, "Chance") + 16
    r.ImGui_SetCursorScreenPos(ctx, x + 4, y + 2)
    if r.ImGui_InvisibleButton(ctx, "##nmtabch", cw, h - 4) then st.chv = not on or nil end
    local hv = r.ImGui_IsItemHovered(ctx)
    if hv then r.ImGui_SetTooltip(ctx, "How often each note plays: drag the bars.\nClick again: back to the curves") end
    r.ImGui_DrawList_AddRectFilled(dl, x + 4, y + 2, x + 4 + cw, y + h - 2, on and 0x4A4A4AFF or hv and 0x383838FF or 0x2A2A2AFF, 2)
    if on then r.ImGui_DrawList_AddRectFilled(dl, x + 4, y + h - 4, x + 4 + cw, y + h - 2, C.accent, 1) end
    r.ImGui_DrawList_AddText(dl, x + 12, y + 3, on and 0xFFFFFFFF or C.text, "Chance")
    x, w = x + cw + 5, w - cw - 5
    if w < 40 then return end
  end
  local tabs, tot = {}, 0
  for _, k in ipairs(ks) do
    local g = st.tg[k]
    local s = H.fit(same[g.name] > 1 and g.dev .. " > " .. g.name or g.name, 170)
    local tw = r.ImGui_CalcTextSize(ctx, s)
    tabs[#tabs + 1] = { k = k, s = s, x = tot, w = tw + 22 }
    tot = tot + tw + 25
  end
  if #tabs == 0 then r.ImGui_DrawList_AddText(dl, x + 6, y + 3, C.dim, "Every knob you drag gets a key here"); return end
  -- more than fit: the wheel moves them, and the one chosen comes into view
  local room = w - 8
  local off = st.tabx or 0
  if st.tablane ~= st.lane then
    st.tablane = st.lane
    for _, t in ipairs(tabs) do
      if t.k == st.lane then off = math.min(math.max(off, t.x + t.w - room), t.x) end
    end
  end
  if r.ImGui_IsMouseHoveringRect(ctx, x, y, x + w, y + h) and r.ImGui_IsWindowHovered(ctx) then
    local wv, wh = r.ImGui_GetMouseWheel(ctx)
    off = off - (wv + wh) * 60
  end
  off = clamp(off, 0, math.max(0, tot - 3 - room))
  st.tabx = off
  r.ImGui_DrawList_PushClipRect(dl, x + 4, y, x + w - 4, y + h, true)
  for _, t in ipairs(tabs) do
    local a, b = x + 4 + t.x - off, x + 4 + t.x - off + t.w
    local va, vb = math.max(a, x + 4), math.min(b, x + w - 4)
    if vb - va > 2 then
      local on, g, k = t.k == st.lane and (not st.chv or st.audio), st.tg[t.k], t.k
      r.ImGui_SetCursorScreenPos(ctx, va, y + 2)
      if r.ImGui_InvisibleButton(ctx, "##nmtab" .. k, vb - va, h - 4) then NM.pick(k) end
      local hv = r.ImGui_IsItemHovered(ctx)
      if r.ImGui_IsItemClicked(ctx, 1) then r.ImGui_OpenPopup(ctx, "##nmtabm" .. k) end
      if hv then
        st.hot = k
        r.ImGui_SetTooltip(ctx, g.dev .. "  >  " .. g.name .. "\n" .. count(st.use[k] or 0, one()) .. (st.audio and " on this track" or " in this item")
          .. (mine[k] and ", selected ones among them" or "") .. "\nClick: its curves and its " .. one() .. "s, again: all its " .. one() .. "s (Ctrl: add them, Shift: leave the selection).\nRight-click: remove")
      end
      r.ImGui_DrawList_AddRectFilled(dl, a, y + 2, b, y + h - 2, on and 0x4A4A4AFF or hv and 0x383838FF or 0x2A2A2AFF, 2)
      if on then r.ImGui_DrawList_AddRectFilled(dl, a, y + h - 4, b, y + h - 2, C.accent, 1) end
      local used = mine[k] or st.nsel == 0 and st.use[k]
      if used then r.ImGui_DrawList_AddCircleFilled(dl, a + 8, y + h / 2, 3.2, lcol(k), 12)
      else r.ImGui_DrawList_AddCircle(dl, a + 8, y + h / 2, 3, al(lcol(k), 150), 12, 1.2) end
      r.ImGui_DrawList_AddText(dl, a + 16, y + 3, on and 0xFFFFFFFF or used and C.text or C.dim, t.s)
      if r.ImGui_BeginPopup(ctx, "##nmtabm" .. k) then
        U.text_col(C.label, g.dev .. "  >  " .. g.name)
        NM.menu(tr, g.i, g.p, k)
        r.ImGui_EndPopup(ctx)
      end
    end
  end
  r.ImGui_DrawList_PopClipRect(dl)
end
-- the modulation of the parameter: one filled curve per note, in the note's colour
function NM.curves(x, y, w, h, kw, dl)
  local ctx, v, k = ctxf(), st.view, st.lane
  local rx, rw = x + kw, math.max(1, w - kw)
  local mid, half = math.floor(y + h / 2), math.max(6, h / 2 - 8)
  local function X(q) return rx + (q - v.q0) * v.zx end
  local function Yv(a) return mid - a * half end
  local T = NM.look()
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, T.ruler)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, rx, y + h, T.left)
  for _, e in ipairs({ { 1, "+100 %" }, { 0, "0" }, { -1, "-100 %" } }) do
    r.ImGui_DrawList_AddTextEx(dl, fontf(), 9, x + 5, Yv(e[1]) - 6, T.ltext or T.rtext, e[2])
  end
  r.ImGui_DrawList_PushClipRect(dl, rx, y, x + w, y + h, true)
  NM.grid(rx, y, rw, h, dl)
  for _, a in ipairs({ 1, 0.5, -0.5, -1, 0 }) do
    r.ImGui_DrawList_AddLine(dl, rx, Yv(a), x + w, Yv(a), a == 0 and T.zero or T.part, 1)
  end
  local mx, my = r.ImGui_GetMousePos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, rx, y)
  r.ImGui_InvisibleButton(ctx, "##nmlane", rw, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local clicked, rclick = r.ImGui_IsItemClicked(ctx, 0), r.ImGui_IsItemClicked(ctx, 1)
  if clicked then st.last = "lane" end
  local dbl = hov and r.ImGui_IsMouseDoubleClicked(ctx, 0)
  local shift, _, alt = H.mods()
  local anysel = st.nsel > 0
  -- the other parameters of these notes: thin lines behind (bright with the mouse on their key)
  local drawn = 0
  for _, n in ipairs(st.notes) do
    local xa, xb = X(n.q0), X(n.q0 + n.len)
    if n.lanes and (n.sel or not anysel) and xb >= rx and xa <= x + w and drawn < 300 then
      local va, vb = math.max(xa, rx - 3), math.min(xb, x + w + 3)
      for q, pts in pairs(n.lanes) do
        if q ~= k and st.tg[q] and #pts > 0 and vb > va and not (pts.rt and #pts > 1 and tight(n, pts, v)) then
          drawn = drawn + 1
          local px, stepx = va, #pts == 1 and vb - va or pts.rt and 2 or math.max(3, (vb - va) / 150)
          while true do
            r.ImGui_DrawList_PathLineTo(dl, px, Yv(NM.vat(n, pts, (px - rx) / v.zx + v.q0 - 1e-9)))
            if px >= vb then break end
            px = math.min(px + stepx, vb)
          end
          r.ImGui_DrawList_PathStroke(dl, al(lcol(q), st.hot == q and 255 or 130), 0, st.hot == q and 1.8 or 1.2)
        end
      end
    end
  end
  -- the selected notes on top, and only they are edited (none selected: all)
  local hp, hs, best = nil, nil, 1e9
  st.tight = nil
  for pass = 1, 2 do
    for _, n in ipairs(st.notes) do
      local pts = k and n.lanes and n.lanes[k]
      local xa, xb = X(n.q0), X(n.q0 + n.len)
      if pts and (pass == 2) == (n.sel or false) and xb >= rx and xa <= x + w then
        local live = n.sel or not anysel
        local col = ncol(n)
        local va, vb = math.max(xa, rx - 3), math.min(xb, x + w + 3)
        -- one curve over the note or item, or one per trigger; the points show in the repetition under the
        -- mouse, else in the first of the longest ones
        local close = pts.rt and tight(n, pts, v)
        local list, c = reps(n, pts, v.q0, v.q0 + rw / v.zx)
        local inx = hov and mx >= xa and mx <= xb
        local here = c and (st.drag and st.drag.n == n.i and st.drag.rep or inx and not close and rep_at(c, v.q0 + (mx - rx) / v.zx) or c.best) or 1
        local fl = al(col, live and 92 or 36)
        if close then                                -- (too many to draw: the range it runs through)
          local lo, hi = 0, 0
          for _, p in ipairs(pts) do lo, hi = math.min(lo, p.v), math.max(hi, p.v) end
          r.ImGui_DrawList_AddRectFilled(dl, va, Yv(hi), vb, Yv(lo), fl)
          if live then r.ImGui_DrawList_AddRect(dl, va, Yv(hi), vb, Yv(lo), al(col, 110)) end
          list = {}
        end
        local lastv
        for _, g in ipairs(list) do
          local o, ub = X(g[1]), g[4]
          local xa2, xb2 = X(g[2]), X(g[3])
          local va, vb = math.max(xa2, rx - 3), math.min(xb2, x + w + 3)
          local faint = c and live and g[5] ~= here and 0.72 or 1
          local fl = al(col, (live and 92 or 36) * faint)
          local stepx = #pts == 1 and vb - va or math.max(2, (vb - va) / 300)
          local function val(px) return NM.at(pts, (px - o) / v.zx / ub) end
          -- the fill: columns on whole pixels (slanted shapes side by side show stripes), equal ones in one
          local cw = (vb - va > 400 or c and math.min(xb, x + w) - math.max(xa, rx) > 400) and 2 or 1
          local cx, cy = math.floor(va + 0.5), nil
          for q = cx, math.floor(vb + 0.5) - 1, cw do
            local yy = math.floor(Yv(val(math.min(q + cw / 2, xb2 - 1e-6))) + 0.5)
            if cy and yy ~= cy then
              if cy ~= mid then r.ImGui_DrawList_AddRectFilled(dl, cx, math.min(mid, cy), q, math.max(mid, cy), fl) end
              cx = q
            end
            cy = yy
          end
          if cy then r.ImGui_DrawList_AddRectFilled(dl, cx, math.min(mid, cy), math.floor(vb + 0.5), math.max(mid, cy), fl) end
          if c and xa2 >= rx then r.ImGui_DrawList_AddRectFilled(dl, math.floor(xa2), y, math.floor(xa2) + 1, y + h, al(col, live and 120 or 50)) end
          local px = va
          if lastv and vb > va then r.ImGui_DrawList_PathLineTo(dl, va, lastv) end
          while px < vb do
            local nx = math.min(px + stepx, vb)
            if px == va or (pts.rt or #pts > 1) and not c then r.ImGui_DrawList_PathLineTo(dl, px, Yv(val(px))) end
            lastv = Yv(NM.at(pts, (nx - o) / v.zx / ub - 1e-9))
            r.ImGui_DrawList_PathLineTo(dl, nx, lastv)
            px = nx
          end
          r.ImGui_DrawList_PathStroke(dl, al(col, (live and 255 or 110) * faint), 0, 1.5)
        end
        if not close then
          r.ImGui_DrawList_AddLine(dl, xa, mid, xa, Yv(NM.vat(n, pts, n.q0)), al(col, live and 255 or 90), 1.5)
        end
        if live and not close then
          local o, ub, lim, from = n.q0, 1, n.len, 0
          if c then o, ub, lim, from = c.q[here], c.b[here], c.len[here], (math.max(n.q0, c.q[here]) - c.q[here]) / c.b[here] end
          for e, p in ipairs(pts) do
            if p.x <= lim + 1e-3 and p.x >= from - 1e-3 then       -- (a trimmed item, a short repetition: those outside wait)
              local cx, cy = X(o + p.x * ub), Yv(p.v)
              if (p.s or 0) > 0 then                  -- Spread: the band it lands in
                r.ImGui_DrawList_AddRectFilled(dl, cx - 3, Yv(math.min(1, p.v + p.s)), cx + 3, Yv(math.max(-1, p.v - p.s)), al(col, 110), 2)
              end
              local d = math.max(math.abs(mx - cx), math.abs(my - cy))
              if d < 7 and d < best then best, hp = d, { n = n, e = e, rep = here } end
              local on = st.drag and st.drag.n == n.i and st.drag.e == e
              local rr = p.h and 0 or 3               -- (square: Hold)
              r.ImGui_DrawList_AddRectFilled(dl, cx - 3, cy - 3, cx + 3, cy + 3, on and 0xFFFFFFFF or 0x1A1A1AFF, rr)
              r.ImGui_DrawList_AddRect(dl, cx - 3, cy - 3, cx + 3, cy + 3, on and 0xFFFFFFFF or col, rr, 0, 1.5)
            end
          end
          if inx then
            local d = math.abs(my - Yv(NM.at(pts, (v.q0 + (mx - rx) / v.zx - o) / ub)))
            if d < 9 and (not hs or d < hs.d) then hs = { n = n, d = d, rep = here, o = o, ub = ub } end
          end
        elseif live and inx then st.tight = true end
      end
    end
  end
  -- double-click: a point on the nearest curve, or a first one for the selected notes under the mouse;
  -- on a point: it goes
  if k and dbl and st.tight then H.say("zoom in first (Ctrl+wheel): the repetitions are too close together here")
  elseif k and dbl then
    st.drag = nil
    if hp then del_point(hp.n, k, hp.e)
    else
      local q, a = (mx - rx) / v.zx + v.q0, clamp((mid - my) / half, -1, 1)
      local near, d0, new = nil, 1e9, {}
      for _, m in ipairs(st.notes) do
        if q >= m.q0 and q <= m.q0 + m.len and (m.sel or not anysel) then
          local pts = m.lanes and m.lanes[k]
          if pts then
            local d = math.abs(a - NM.vat(m, pts, q))
            if d < d0 then near, d0 = m, d end
          elseif m.sel then new[#new + 1] = m end
        end
      end
      if #new > 0 then
        for _, m in ipairs(new) do m.lanes = m.lanes or {}; m.lanes[k] = { { x = 0, v = a } } end
        NM.save(new)
        NM.undo("add")
      elseif near then
        local pts = near.lanes[k]
        if #pts >= points() then H.say((st.audio and "an item" or "a note") .. " has at most " .. points() .. " points per parameter")
        else
          local x1 = q - near.q0
          if pts.rt then
            local c = trig_of(near, pts)
            local e = rep_at(c, q)
            x1 = (q - c.q[e]) / c.b[e]
          end
          pts[#pts + 1] = { x = math.max(0, x1), v = a, c = 0 }
          table.sort(pts, function(g, f) return g.x < f.x end)
          NM.save({ near })
          NM.undo("add point")
        end
      elseif not anysel then H.say("select the " .. one() .. "s first") end
    end
  elseif k and clicked then
    if hp and alt then del_point(hp.n, k, hp.e)
    elseif hp then st.drag = { n = hp.n.i, e = hp.e, rep = hp.rep }
    elseif hs then
      local pts, b, e = hs.n.lanes[k], (v.q0 + (mx - rx) / v.zx - hs.o) / hs.ub, 1
      while e < #pts and b >= pts[e + 1].x do e = e + 1 end
      st.drag = { n = hs.n.i, e = e, rep = hs.rep, seg = true, bend = alt and pts[e + 1] ~= nil }
    end
  end
  if k and rclick and hp then st.pm = { n = hp.n.i, e = hp.e }; r.ImGui_OpenPopup(ctx, "##nmpt") end
  local dg = st.drag
  if dg and act then
    local n = st.notes[dg.n + 1]
    local pts = n and n.lanes and n.lanes[k]
    local p = pts and pts[dg.e]
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    if p and (dx ~= 0 or dy ~= 0) then
      local f = shift and 0.1 or 1
      local nx = pts[dg.e + 1]
      if not dg.v0 then dg.ax, dg.ay, dg.x0, dg.v0, dg.c0, dg.v1 = 0, 0, p.x, p.v, p.c or 0, nx and nx.v end
      dg.ax, dg.ay = dg.ax + dx * f, dg.ay + dy * f
      if dg.bend then p.c = clamp(dg.c0 + (nx and nx.v < p.v and -1 or 1) * dg.ay / 80, -1, 1)
      else
        p.v = clamp(dg.v0 - dg.ay / half, -1, 1)
        if dg.seg then
          if nx and not p.h then nx.v = clamp(dg.v1 - dg.ay / half, -1, 1) end
        else
          local gap = st.audio and 1 / 1000 or 1 / 128
          local lo = dg.e > 1 and pts[dg.e - 1].x + gap or 0
          local hi = nx and nx.x - gap or st.audio and n.len or math.min(127, n.len)
          local lim, ub = n.len, 1
          if pts.rt then
            local c = trig_of(n, pts)
            local e = math.min(dg.rep or c.best, #c.q)
            lim, ub = c.len[e], c.b[e]
          end
          if st.audio then lo, hi = math.max(0, lo), math.min(lim, nx and nx.x - gap or lim) end
          local to = dg.x0 + dg.ax / v.zx / ub
          if not shift then                           -- (the note's start and end pull)
            if math.abs(to) * v.zx * ub < 5 then to = 0 elseif math.abs(to - lim) * v.zx * ub < 5 then to = lim end
          end
          p.x = clamp(to, lo, math.max(lo, hi))
        end
      end
      NM.save({ n })
      NM.undo(dg.bend and "bend" or "move point")
    end
    if p then r.ImGui_SetTooltip(ctx, dg.bend and "bend " .. pct(p.c or 0) or pct(p.v)) end
  elseif dg and not r.ImGui_IsMouseDown(ctx, 0) then st.drag = nil end
  if hov and not act and not r.ImGui_IsPopupOpen(ctx, "##nmpt") then
    if hp and hp.n.lanes and hp.n.lanes[k] and hp.n.lanes[k][hp.e] then
      local p = hp.n.lanes[k][hp.e]
      r.ImGui_SetTooltip(ctx, pct(p.v) .. ((p.s or 0) > 0 and ("   spread " .. rnd(p.s * 100) .. " %") or "")
        .. "\nDrag: move (Shift: fine). Double-click: delete. Right-click: hold, spread")
    elseif st.tight then r.ImGui_SetTooltip(ctx, "The curve starts again too often to show each one here.\nCtrl+wheel: zoom in")
    elseif hs then r.ImGui_SetTooltip(ctx, "Drag: higher or lower. Alt+drag: bend. Double-click: a new point") end
  end
  if r.ImGui_BeginPopup(ctx, "##nmpt") then
    local pm = st.pm
    local n = pm and st.notes[pm.n + 1]
    local pts = n and n.lanes and n.lanes[k]
    local p = pts and pts[pm.e]
    if p then
      U.text_col(C.dim, "POINT")
      r.ImGui_SetNextItemWidth(ctx, 150)
      local c1, a = r.ImGui_SliderDouble(ctx, "Value##nmv", p.v * 100, -100, 100, "%.1f %%")
      if c1 then p.v = a / 100; NM.save({ n }); NM.undo("value") end
      r.ImGui_SetNextItemWidth(ctx, 150)
      local c2, s = r.ImGui_SliderDouble(ctx, "Spread##nms", (p.s or 0) * 100, 0, 100, "%.0f %%")
      if c2 then p.s = s / 100; NM.save({ n }); NM.undo("spread") end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, (pts.rt and "At every trigger" or "Every time the " .. one() .. " plays") .. ", the point lands somewhere in this range") end
      if pts[pm.e + 1] and U.mi("Hold until the next point", nil, p.h) then p.h = not p.h; NM.save({ n }); NM.undo("hold") end
      if pts[pm.e + 1] and (p.c or 0) ~= 0 and U.mi("Straight line") then p.c = 0; NM.save({ n }); NM.undo("bend") end
      if U.mi("Delete point") then del_point(n, k, pm.e) end
    else r.ImGui_CloseCurrentPopup(ctx) end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_DrawList_PopClipRect(dl)
  local msg
  if not k then msg = "Click Modulation, select " .. one() .. "s, then drag a knob in the Devices panel"
  elseif not st.use[k] then msg = "No " .. one() .. " here moves this one: select " .. one() .. "s and double-click here, or drag its knob" end
  if msg then
    local tw = r.ImGui_CalcTextSize(ctx, msg)
    r.ImGui_DrawList_AddText(dl, rx + math.max(4, (rw - tw) / 2), mid - 18, T.text, msg)
  end
  return hov
end

function NM.head(tr, x, y, w, dl)
  local ctx = ctxf()
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 24, NM.look().light and C.headbar or NM.look().bar)
  local cross = st.instrip or r.ImGui_IsWindowDocked(ctx)   -- (a floating window has one in its title bar)
  if not cross then w = w + 18 end
  r.ImGui_SetCursorScreenPos(ctx, x + 3, y + 3)
  if r.ImGui_InvisibleButton(ctx, "##nmtool", 92, 18) then NM.tool(not st.on) end
  local hv = r.ImGui_IsItemHovered(ctx)
  local lit = st.on and (r.time_precise() * 1.8) % 1 < 0.55
  if st.on and not lit then r.ImGui_DrawList_AddRect(dl, x + 3, y + 3, x + 95, y + 21, C.accent, 2, 0, 1)
  else r.ImGui_DrawList_AddRectFilled(dl, x + 3, y + 3, x + 95, y + 21, lit and C.accent or hv and 0x3A3A3AFF or 0x2E2E2EFF, 2) end
  local tc = lit and 0x141414FF or st.on and C.accent or C.text
  U.i_mod(dl, x + 14, y + 12, tc)
  r.ImGui_DrawList_AddText(dl, x + 26, y + 5, tc, "Modulation")
  if hv then
    r.ImGui_SetTooltip(ctx, "Bitwig's Modulation tool (key 9 in this window): select notes (or audio items), then drag any knob in the Devices panel.\nThose move it from now on, each with its own amount. Esc stops")
  end
  -- the parameter in view (the strip has the row of keys here)
  local wide = st.li and w > 440
  if st.instrip then NM.tabs(tr, x + 99, y + 2, math.max(20, w - 99 - (wide and 260 or 52)), 20, dl) else
  local bx, bw = x + 101, math.max(40, math.min(300, w - 101 - (wide and 270 or 56)))
  r.ImGui_SetCursorScreenPos(ctx, bx, y + 3)
  if r.ImGui_InvisibleButton(ctx, "##nmpar", bw, 18) then r.ImGui_OpenPopup(ctx, "##nmparm") end
  hv = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, bx, y + 3, bx + bw, y + 21, C.field, 2)
  r.ImGui_DrawList_AddRect(dl, bx, y + 3, bx + bw, y + 21, hv and 0x4A4A4AFF or C.line, 2, 0, 1)
  local g = st.lane and st.tg[st.lane]
  r.ImGui_DrawList_AddText(dl, bx + 6, y + 5, g and C.text or C.dim, H.fit(g and (g.dev .. "  >  " .. g.name) or "No parameter yet", bw - 22))
  r.ImGui_DrawList_AddTriangleFilled(dl, bx + bw - 12, y + 10, bx + bw - 6, y + 10, bx + bw - 9, y + 14, C.dim)
  if hv then r.ImGui_SetTooltip(ctx, "The parameter whose curves are shown") end
  if r.ImGui_BeginPopup(ctx, "##nmparm") then
    local ks, mine = {}, {}
    for q in pairs(st.tg) do ks[#ks + 1] = q end
    table.sort(ks)
    for _, n in ipairs(NM.sel()) do for q in pairs(n.lanes or {}) do mine[q] = true end end
    if #ks == 0 then U.text_col(C.dim, "Nothing is moved on this track yet") end
    for pass = 1, 2 do
      local first = true
      for _, q in ipairs(ks) do
        if (pass == 1) == (mine[q] or false) then
          if first then U.text_col(C.dim, pass == 1 and "BY THE SELECTED " .. one():upper() .. "S" or "BY OTHER " .. one():upper() .. "S"); first = false end
          local e = st.tg[q]
          if U.mi(e.dev .. "  >  " .. e.name .. "##nmp" .. q, count(st.use[q] or 0, one()), st.lane == q) then NM.pick(q) end
        end
      end
    end
    r.ImGui_EndPopup(ctx)
  end
  end
  -- at the right: Release, On time, the cross
  local li = st.li
  if wide and li < r.TrackFX_GetCount(tr) then
    local rp, ep = F.param_index_c(tr, li, "Release (s)"), F.param_index_c(tr, li, "On time")
    if rp then
      local v = r.TrackFX_GetParam(tr, li, rp)
      r.ImGui_SetCursorScreenPos(ctx, x + w - 258, y + 3)
      r.ImGui_InvisibleButton(ctx, "##nmrel", 110, 18)
      local h2 = r.ImGui_IsItemHovered(ctx)
      r.ImGui_DrawList_AddText(dl, x + w - 256, y + 5, C.dim, "Release")
      r.ImGui_DrawList_AddRectFilled(dl, x + w - 212, y + 3, x + w - 148, y + 21, C.field, 2)
      local s = v < 1 and ("%d ms"):format(rnd(v * 1000)) or ("%.2f s"):format(v)
      local tw = r.ImGui_CalcTextSize(ctx, s)
      r.ImGui_DrawList_AddText(dl, x + w - 180 - tw / 2, y + 5, h2 and C.text or C.value, s)
      if r.ImGui_IsItemActive(ctx) then
        local _, dy = r.ImGui_GetMouseDelta(ctx)
        if dy ~= 0 then
          r.TrackFX_SetParam(tr, li, rp, clamp(v - dy * ((H.mods()) and 0.001 or 0.01) * math.max(0.2, v), 0, 5))
          NM.undo("release")
        end
      end
      if h2 and r.ImGui_IsMouseDoubleClicked(ctx, 0) then r.TrackFX_SetParam(tr, li, rp, 0.3); NM.undo("release") end
      if h2 then
        r.ImGui_SetTooltip(ctx, "How long the last " .. one() .. " keeps its modulation after it ends (the sound's release).\nThen the parameters go back. Drag up or down, double-click: 300 ms")
      end
    end
    if ep then
      local on = r.TrackFX_GetParam(tr, li, ep) >= 0.5
      r.ImGui_SetCursorScreenPos(ctx, x + w - 140, y + 3)
      if U.key("nmtime", "On time", on, 62, 18, st.audio and "On: the knob is in place when the item starts. The track waits one audio block for it;\nREAPER makes up for that.\nOff: no wait, the knob follows up to one block after the start"
        or "On: the knob is in place when the note starts. The notes wait one audio block for it;\nREAPER makes up for that while playing, but you feel it when you play live on this track.\nOff: no wait, the knob follows up to one block after the note") then
        r.TrackFX_SetParam(tr, li, ep, on and 0 or 1)
        NM.undo("on time")
      end
    end
  end
  if not st.audio then NM.strip_key(x + w - 48, y + 3) end
  if not cross then return end
  r.ImGui_SetCursorScreenPos(ctx, x + w - 22, y + 3)
  if r.ImGui_InvisibleButton(ctx, "##nmclose", 18, 18) then st.close = true end
  local cc = r.ImGui_IsItemHovered(ctx) and C.text or C.dim
  r.ImGui_DrawList_AddLine(dl, x + w - 17, y + 8, x + w - 9, y + 16, cc, 1.4)
  r.ImGui_DrawList_AddLine(dl, x + w - 9, y + 8, x + w - 17, y + 16, cc, 1.4)
end

function NM.body(tr, x, y, w, h, dl)
  local ctx = ctxf()
  local KW, RUL, FOOT, TAB = 46, 16, 17, 20
  local rtw = st.audio and NM.rt_w() or 0
  local own = rtw > 0 and w < rtw + 230               -- (narrow: the Retrigger keys get a row of their own)
  if own then TAB = 40 end
  local top, v = y + 24, st.view
  local body = h - 24 - RUL - FOOT - TAB - 5
  local fr = clamp(tonumber(st.split or r.GetExtState("TK Bit Devices", "nm_split")) or 0.5, 0.2, 0.8)
  local rh = math.floor(body * fr)
  if st.audio and not r.ImGui_IsMouseDown(ctx, 0) then       -- (another item selected, out of view: go there)
    local a, b = NM.ispan()
    local key = st.nsel .. ":" .. a
    if v.q0 and st.nsel > 0 and st.selkey ~= key and (b <= v.q0 or a >= v.q0 + (w - KW) / v.zx) then st.refit = true end
    st.selkey = key
  end
  local lh = body - rh
  if not v.q0 or st.refit or (v.auto and (v.w ~= w or v.h ~= rh)) then NM.fit(w - KW, rh); v.auto, st.refit = true, nil end
  v.w, v.h = w, rh
  NM.ruler(x + KW, top, w - KW, RUL, dl)
  r.ImGui_DrawList_AddRectFilled(dl, x, top, x + KW, top + RUL, NM.look().left)
  NM.zoom_key(x + 1, top, KW - 3, RUL - 1)
  local h1 = (st.audio and NM.waves or NM.roll)(x, top + RUL, w, rh, KW, dl)
  local sy = top + RUL + rh                          -- the bar between them
  r.ImGui_SetCursorScreenPos(ctx, x, sy)
  r.ImGui_InvisibleButton(ctx, "##nmsplit", w, 5)
  local sh, sa = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, sy, x + w, sy + 5, (sh or sa) and 0x4A4A4AFF or 0x161616FF)
  if sh or sa then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS()) end
  if sa then
    local _, dy = r.ImGui_GetMouseDelta(ctx)
    if dy ~= 0 then st.split = clamp(fr + dy / math.max(1, body), 0.2, 0.8) end
  elseif st.split and r.ImGui_IsItemDeactivated(ctx) then
    r.SetExtState("TK Bit Devices", "nm_split", ("%.3f"):format(st.split), true)
  end
  NM.tabs(tr, x, sy + 5, own and w or w - rtw, 20, dl)
  if rtw > 0 then
    local kx, ky = own and x or x + w - rtw, own and sy + 25 or sy + 5
    r.ImGui_DrawList_AddRectFilled(dl, kx, ky, x + w, ky + 20, NM.look().light and 0x1E1E1EFF or NM.look().bar)
    NM.rt_keys(tr, kx + 6, ky, x + w - kx, dl)
  end
  local h2 = (st.chv and st.tk and NM.chances or NM.curves)(x, sy + 5 + TAB, w, lh, KW, dl)
  local function line(t, col)                        -- play and edit cursor
    local px = x + KW + (r.TimeMap2_timeToQN(0, t) - v.q0) * v.zx
    if px >= x + KW and px <= x + w then r.ImGui_DrawList_AddLine(dl, px, top, px, sy, col, 1); r.ImGui_DrawList_AddLine(dl, px, sy + 5 + TAB, px, sy + 5 + TAB + lh, col, 1) end
  end
  line(r.GetCursorPosition(), al(NM.look().cur, 200))
  if r.GetPlayState() & 1 == 1 then line(r.GetPlayPosition(), NM.look().cur) end
  if h1 or h2 then
    local wv, wh = r.ImGui_GetMouseWheel(ctx)
    if wv ~= 0 or wh ~= 0 then
      local mx, my = r.ImGui_GetMousePos(ctx)
      local shift, ctrl, alt = H.mods()
      v.auto = false
      if ctrl then
        local q = v.q0 + (mx - x - KW) / v.zx
        v.zx = clamp(v.zx * 1.2 ^ wv, st.audio and 0.1 or 2, st.audio and 40000 or 4000)
        v.q0 = q - (mx - x - KW) / v.zx
      elseif alt and h1 and not st.audio then
        local p = v.top - (my - top - RUL) / v.zy
        v.zy = clamp(v.zy * 1.15 ^ wv, 3, 40)
        v.top = p + (my - top - RUL) / v.zy
      elseif shift or h2 or st.audio or wh ~= 0 then v.q0 = v.q0 - (wv + wh) * 60 / v.zx
      else v.top = clamp(v.top + wv * 2, rh / v.zy * 0.5, 128 + rh / v.zy * 0.5) end
    end
  end
  -- the foot, as Bitwig: the path of the parameter
  local fy = y + h - FOOT
  r.ImGui_DrawList_AddRectFilled(dl, x, fy, x + w, y + h, NM.look().light and 0x1A1A1AFF or NM.look().bar)
  local _, tn = r.GetTrackName(tr)
  local g = st.lane and st.tg[st.lane]
  r.ImGui_DrawList_AddText(dl, x + 6, fy + 1, C.label, H.fit(tn .. (g and ("  >  " .. g.dev .. "  >  " .. g.name) or ""), w * 0.6))
  local rt = (st.nsel > 0 and st.nsel .. " of " or "") .. count(#st.notes, one()) .. (st.nsel > 0 and " selected" or "")
  local tw = r.ImGui_CalcTextSize(ctx, rt)
  r.ImGui_DrawList_AddText(dl, x + w - tw - 8, fy + 1, C.dim, rt)
end
function NM.keys(tr)
  local ctx = ctxf()
  if not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) or r.ImGui_IsAnyItemActive(ctx) then return end
  local function key(f) return r.ImGui_IsKeyPressed(ctx, f(), false) end
  local redo, ctrl = H.mods()
  if key(r.ImGui_Key_9) then NM.tool(not st.on) end
  if key(r.ImGui_Key_Escape) then NM.tool(false) end
  if key(r.ImGui_Key_Space) then H.later(function() r.Main_OnCommand(40044, 0) end) end
  local del = key(r.ImGui_Key_Delete) or key(r.ImGui_Key_Backspace)
  if del and st.last == "roll" and st.tk and not st.instrip then          -- (clicked last above: the notes themselves)
    NM.note_del(function(n) return n.sel end)
  elseif del and st.chv and st.tk then               -- (Chance in view: those notes always play again)
    local l = {}
    for _, n in ipairs(NM.sel()) do if n.op and n.op.ch < 100 then n.op.ch = 100; n.op = NM.op_norm(n.op); l[#l + 1] = n end end
    if #l > 0 then NM.write(st.tk, l, st.id or 0); NM.refresh(tr, true); NM.undo("note chance") end
  elseif del and st.lane then
    if NM.clear(NM.sel(), st.lane) > 0 then NM.undo("remove from " .. one() .. "s") end
  end
  if ctrl and key(r.ImGui_Key_A) and st.tk then r.MIDI_SelectAll(st.tk, true); NM.refresh(tr, true)
  elseif ctrl and st.audio and key(r.ImGui_Key_A) then choose(function() return true end) end
  if ctrl and key(r.ImGui_Key_Z) then
    H.later(function()
      r.Main_OnCommand(redo and 40030 or 40029, 0)
      local t = F.track()
      if t then F.scan(t, true); NM.refresh(t, true) end
    end)
  end
end
-- (an item can be gone between two looks at the track: deleted, undone)
function NM.valid()
  for _, n in ipairs(st.notes) do
    if not r.ValidatePtr(n.item, "MediaItem*") or not r.ValidatePtr(n.tk, "MediaItem_Take*") then
      NM.refresh(st.tr, true)
      break
    end
  end
  return st.audio and #st.notes > 0
end
function NM.window()
  if st.open and not st.was then st.raise = true end
  st.was, st.keep = st.open, nil
  NM.win()
  if not st.open then st.keep = nil end
  if st.own and next(st.own) then NM.lane_clean(st.keep) end
  if not st.keep then st.sd = nil end
end
function NM.win()
  if not st.open then return end
  local ctx = ctxf()
  local tr = F.track()
  st.tg = tr and NM.targets(tr) or {}
  if st.lane and not st.tg[st.lane] then st.lane = nil end
  if not st.lane then                                -- (the first one the notes here use, else the first)
    for q = NM.LANES, 1, -1 do if st.tg[q] then st.lane = q end end
    for q = NM.LANES, 1, -1 do if st.tg[q] and st.use[q] then st.lane = q end end
  end
  if tr and NM.strip_on() and not st.audio and NM.stripwin(tr) then
    if st.close then st.open, st.on, st.close = false, false, nil end
    return
  end
  r.ImGui_SetNextWindowSize(ctx, 900, 420, r.ImGui_Cond_FirstUseEver())
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowMinSize(), 260, 160)
  local vis, open = r.ImGui_Begin(ctx, "Note Modulation###tkbitnotemod", true,
    r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
  r.ImGui_PopStyleVar(ctx, 2)
  if vis then
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local w, h = r.ImGui_GetContentRegionAvail(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    if tr and w > 120 and h > 130 then
      NM.head(tr, x, y, w, dl)
      if st.tr == tr and (st.audio and NM.valid() or st.tk and r.ValidatePtr(st.tk, "MediaItem_Take*")) then NM.body(tr, x, y, w, h, dl)
      else
        local msg = "No MIDI or audio item on this track"
        local tw = r.ImGui_CalcTextSize(ctx, msg)
        r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + h / 2, C.label, msg)
      end
      NM.keys(tr)
    end
    r.ImGui_End(ctx)
  end
  if not open or st.close then st.open, st.on, st.close = false, false, nil end
end

---------------------------------------------------------------- as a lane of REAPER's MIDI editor
-- no window can dock inside the MIDI editor, so the editor gets a lane of its own for it, at the bottom (a
-- CC that nothing uses), and this window covers exactly that lane: the lane's divider sets its height.
-- What is known about lanes (VELLANE lines in the item's state, measured in REAPER 7.86): writing them
-- makes no undo point, leaves the project unmarked and the notes alone, and the height changes while the
-- divider is dragged. But an editor that closes with the lane still in its item gives it to new items, so
-- it goes out again as soon as the strip leaves that take. Needs js_ReaScriptAPI
local EXT = "TK Bit Devices"
local GRIP, ABOVE = 9, 74          -- pixels: the divider on top of a lane; what the ruler and the notes always keep
function NM.strip_on()
  if st.strip == nil then st.strip = r.GetExtState(EXT, "nm_strip") == "1" end
  return st.strip
end
-- where the take's part of the item's state begins
local function take_part(c, tk)
  local p = 1
  for _ = 1, rnd(r.GetMediaItemTakeInfo_Value(tk, "IP_TAKENUMBER")) do p = (c:find("\nTAKE[ \r\n]", p) or 0) + 1 end
  return p
end
-- the lanes of the take whose part begins at p: { type, height, first, last character }
local function lanes_in(c, p, it)
  local stop = r.CountTakes(it) > 1 and c:find("\nTAKE[ \r\n]", p) or #c + 1
  local o, q = {}, c:find("\nVELLANE ", p, true)
  while q and q < stop do
    local a, b, ty, h = c:find("^\nVELLANE (%S+) (%S+)[^\r\n]*", q)
    if not a then break end
    o[#o + 1] = { ty = ty, h = tonumber(h) or 0, a = a, b = b }
    q = c:find("\nVELLANE ", b, true)
  end
  return o
end
-- the lane we use for a take: the first of CC119..116 without events in it
local function lane_kind(tk)
  local has = {}
  local _, _, n = r.MIDI_CountEvts(tk)
  for i = 0, n - 1 do
    local _, _, _, _, msg, _, cc = r.MIDI_GetCC(tk, i)
    if msg == 176 and cc >= 116 and cc <= 119 then has[cc] = true end
  end
  for cc = 119, 116, -1 do if not has[cc] then return tostring(cc) end end
end
-- puts our lane in the take (h pixels high, at the bottom) or takes it out (h nil)
function NM.lane_put(tk, ty, h)
  local it = r.GetMediaItemTake_Item(tk)
  if not it or r.GetPlayState() & 4 == 4 then return false end              -- (not while something records)
  local t = r.time_precise()
  local ok, c = r.GetItemStateChunk(it, "", false)
  if not ok then return false end
  local list = lanes_in(c, take_part(c, tk), it)
  local last = list[#list]
  if not last then return false end                  -- (never opened in an editor)
  local out, from, hit = {}, 1, false
  for _, l in ipairs(list) do
    if l.ty == ty then
      out[#out + 1] = c:sub(from, l.a - 1)
      if h and not hit then out[#out + 1] = ("\nVELLANE %s %d"):format(ty, h) .. c:sub(l.a, l.b):match("^\nVELLANE %S+ %S+(.*)$") end
      from, hit = l.b + 1, true
    end
  end
  if not hit then
    if not h then return true end
    out[1] = c:sub(1, last.b) .. ("\nVELLANE %s %d 0 0 1"):format(ty, h)
    from = last.b + 1
  end
  out[#out + 1] = c:sub(from)
  ok = r.SetItemStateChunk(it, table.concat(out), false)
  st.lcost = r.time_precise() - t
  if st.ed then st.ed.due = 0 end
  return ok
end
-- the strip is not (or no longer) on these takes: their lane goes out. keep: the take it is on
function NM.lane_clean(keep)
  for tk, o in pairs(st.own or {}) do
    if tk ~= keep then
      if not r.ValidatePtr2(o.proj, tk, "MediaItem_Take*") or NM.lane_put(tk, o.ty) then st.own[tk] = nil end
    end
  end
end
-- the piano roll of the MIDI editor in front: where it is (native pixels) and what it shows, or nil
function NM.edview()
  if not r.JS_Window_FindChildByID then return nil end
  local ed = r.MIDIEditor_GetActive()
  local tk = ed and r.MIDIEditor_GetTake(ed)
  if not tk or not r.ValidatePtr(tk, "MediaItem_Take*") then return nil end
  local e = st.ed
  if not e or e.ed ~= ed then e = { ed = ed, mv = r.JS_Window_FindChildByID(ed, 1001), dock = -1 }; st.ed = e end
  if not e.mv or not r.JS_Window_IsVisible(e.mv) then return nil end      -- (the list, the score, another dock tab)
  local ok, x1, y1, x2, y2 = r.JS_Window_GetClientRect(e.mv)
  local ok2, a1, b1, a2, b2 = r.JS_Window_GetClientRect(ed)
  if not ok or not ok2 or x2 - x1 < 60 or math.abs(y2 - y1) < 40 or x1 < -30000 then return nil end
  e.x1, e.y1, e.x2, e.y2, e.a1, e.b1, e.a2, e.b2 = x1, y1, x2, y2, a1, b1, a2, b2
  e.lmb = r.JS_Mouse_GetState(1) == 1
  -- its view and its lanes are in the item's state; a big item takes longer to read, so then less often
  -- (but as it goes with the mouse button down in the editor: that may be a divider)
  local now = r.time_precise()
  if e.lmb ~= e.lmb0 then e.lmb0, e.due = e.lmb, 0 end
  if e.tk ~= tk or now >= (e.due or 0) then
    local it = r.GetMediaItemTake_Item(tk)
    local good, c = r.GetItemStateChunk(it, "", false)
    local p = take_part(c, tk)
    local left, zoom = c:match("\nCFGEDITVIEW (%S+) (%S+)", p)
    left, zoom = tonumber(left), tonumber(zoom)
    local _, base = c:match("\nCFGEDIT %S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+ (%S+) %S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+ %S+ (%S+)", p)
    if not good or not left or not zoom or zoom <= 0 then return nil end
    if e.tk ~= tk then e.ty = lane_kind(tk) end
    e.tk, e.dock = tk, r.DockIsChildOfDock(ed)
    e.lanes = lanes_in(c, p, it)
    e.q0 = r.MIDI_GetProjQNFromPPQPos(tk, left)
    if base == "0" or base == "4" then              -- (beats: pixels per tick)
      e.zx = zoom * (r.MIDI_GetPPQPosFromProjQN(tk, e.q0 + 1) - left)
    else                                            -- (time: pixels per second; straight between the two edges)
      local w = math.max(1, x2 - x1)
      local t = r.MIDI_GetProjTimeFromPPQPos(tk, left)
      e.zx = w / math.max(1e-6, r.TimeMap2_timeToQN(0, t + w / zoom) - e.q0)
    end
    local cost = r.time_precise() - now
    local drag = e.lmb and not r.ImGui_IsAnyItemActive(ctxf())
    e.due = now + (cost > 0.001 and math.min(0.5, cost * (drag and 2 or 15)) or 0)
  end
  return e
end
-- the height to set for s pixels on the screen (with too little room REAPER shows every lane lower)
local function to_lane(s, rest, room)
  if rest + s <= room or s >= room then return rnd(s) end
  return rnd(s * rest / (room - s))
end
-- our lane in that editor: its height as set, as shown, and what is shown under it (native pixels). nil: there
-- is none yet (it comes now), false: it can't be had
function NM.lane_now(e)
  if not e.ty or #e.lanes == 0 then return false end
  local vh = math.abs(e.y2 - e.y1)
  local sum, under, L = 0, 0, nil
  for _, l in ipairs(e.lanes) do
    sum = sum + l.h
    if L then under = under + l.h end
    if l.ty == e.ty and not L then L = l end
  end
  local room = vh - ABOVE
  local own = st.own or {}
  st.own = own
  local saved = clamp(tonumber(r.GetExtState(EXT, "nm_laneh")) or NM.strip_h(), 90, 700)
  local rest = sum - (L and L.h or 0)
  local want = math.floor(math.min(saved, math.max(90, room - rest - 60)))
  if not L then
    if st.shut and not st.raise then want = GRIP end
    e.try = (e.try or 0) + 1
    if e.try > 3 or not NM.lane_put(e.tk, e.ty, want) then return false end
    own[e.tk] = { ty = e.ty, proj = r.EnumProjects(-1) }
    st.raise = nil
    return nil
  end
  e.try = nil
  own[e.tk] = own[e.tk] or { ty = e.ty, proj = r.EnumProjects(-1) }
  local k = sum > room and room / sum or 1           -- (too little room: REAPER shows all lanes that much lower)
  if st.raise then                                   -- (just switched on, with the lane still pushed shut)
    st.raise = nil
    if L.h * k < 60 and NM.lane_put(e.tk, e.ty, want) then return nil end
  end
  if not e.lmb and not st.sd then
    st.shut = L.h < 30
    if not st.shut and L.h ~= st.lsaved then
      st.lsaved = L.h
      r.SetExtState(EXT, "nm_laneh", tostring(rnd(L.h * k)), true)
    end
  end
  return { h = L.h, shown = L.h * k, under = under * k, rest = rest, room = room, most = math.max(room * 0.8, L.h * k) }
end
function NM.editor_open(it)
  H.later(function()
    r.SelectAllMediaItems(0, false)
    r.SetMediaItemSelected(it, true)
    r.Main_OnCommand(40153, 0)
  end)
end
function NM.strip_h()                                 -- (the strip of before the lane had its height in here)
  return clamp(tonumber(r.GetExtState(EXT, "nm_striph")) or 190, 90, 700)
end
function NM.strip_set(on)
  if on and not r.JS_Window_FindChildByID then H.say("this needs js_ReaScriptAPI (ReaPack)"); return end
  st.strip = on
  r.SetExtState(EXT, "nm_strip", on and "1" or "0", true)
  if not on then return end
  st.raise = true
  if not NM.edview() and st.tk and not r.MIDIEditor_GetActive() then NM.editor_open(r.GetMediaItemTake_Item(st.tk)) end
end
-- the key for it, in both windows
function NM.strip_key(x, y)
  r.ImGui_SetCursorScreenPos(ctxf(), x, y)
  local on = st.instrip
  if U.key("nmstrip", function(dl, cx, cy, col)
    r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1)
    r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy + 1, cx + 6, cy + 5, col, 1)
  end, on, 22, 18, on and "A window of its own again"
    or "As a lane of REAPER's MIDI editor: the curves get a lane at the bottom and follow the editor's scroll and zoom") then
    NM.strip_set(not on)
  end
end
-- the strip stays right above the editor: that can come to the front without being told (another item
-- opened in it), and would hide it
function NM.lift(e)
  if not r.GetOS():find("Win") then return end
  local me = st.hw
  if not me or not r.JS_Window_IsWindow(me) or r.JS_Window_GetTitle(me) ~= "Note Modulation strip" then
    me = r.JS_Window_Find("Note Modulation strip", true)
    st.hw = me
  end
  if not me then return end
  local top, main = e.ed, r.GetMainHwnd()
  if e.dock >= 0 then                                 -- (docked: the window its docker is in)
    while true do
      local up = r.JS_Window_GetParent(top)
      if not up or up == main then break end
      top = up
    end
    if r.JS_Window_IsChild(main, top) then return end        -- (part of the main window, always under us)
  end
  local h, n = top, 0
  while h and n < 2000 do
    if h == me then return end
    h, n = r.JS_Window_GetRelated(h, "PREV"), n + 1
  end
  -- (not with JS_Window_SetZOrder: that takes the focus too, and the editor lets go of a divider being dragged)
  local ok, x1, y1, x2, y2 = r.JS_Window_GetRect(me)
  if ok then r.JS_Window_SetPosition(me, x1, y1, x2 - x1, y2 - y1, "TOP", "NOACTIVATE,NOMOVE,NOSIZE") end
end
-- draws it; false: no MIDI editor to put it in (then the window of its own shows)
function NM.stripwin(tr)
  local e = NM.edview()
  if not e then return false end
  local L = NM.lane_now(e)
  if L == false then return false end
  st.keep = e.tk
  if not L then return true end
  local ctx = ctxf()
  local function pt(x, y) return r.ImGui_PointConvertNative(ctx, x, y, false) end
  local wx = pt(e.a1, e.y2)
  local lx, my2 = pt(e.x1, e.y2)
  local lr, my1 = pt(e.x2, e.y1)
  local px = math.abs(my2 - my1) / math.abs(e.y2 - e.y1)          -- (a native pixel here)
  local w = lr - wx
  if w < 200 then return false end
  -- its own upper edge is dragged: the window goes along at once, the lane as fast as it can be written
  local sd = st.sd
  if sd then
    local _, my = r.GetMousePosition()
    sd.to = clamp(sd.h + (sd.my - my) * (e.y2 > e.y1 and 1 or -1), GRIP, sd.most)
  end
  local yb = my2 - L.under * px
  local y0 = yb - ((sd and sd.to or L.shown) - GRIP) * px
  local h = yb - y0
  -- by the lane's height: keys and curves, only the keys, or nothing until its divider is dragged up
  if h < 20 and not sd then return true end
  h = math.max(h, 4)
  y0 = yb - h
  r.ImGui_SetNextWindowPos(ctx, wx, y0)
  r.ImGui_SetNextWindowSize(ctx, w, h)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowMinSize(), 100, 4)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 0)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 0)
  local fl = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove()
    | r.ImGui_WindowFlags_NoDocking() | r.ImGui_WindowFlags_NoSavedSettings() | r.ImGui_WindowFlags_NoCollapse()
    | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_NoFocusOnAppearing()
  -- (over a floating editor: a click on the editor would bring it in front)
  if e.dock < 0 and r.JS_Window_GetForeground() == e.ed then fl = fl | r.ImGui_WindowFlags_TopMost() end
  local vis = r.ImGui_Begin(ctx, "Note Modulation strip###tkbitnmstrip", nil, fl)
  r.ImGui_PopStyleVar(ctx, 4)
  if vis then
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local ch = h - 24                                 -- (what is left for the curves)
    st.instrip = true
    NM.head(tr, x, y, w, dl)
    -- every free place of that row drags the lane's height, as the divider just above it does
    r.ImGui_SetCursorScreenPos(ctx, x, y)
    r.ImGui_InvisibleButton(ctx, "##nmsh", w, 24)
    local sh, sa = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if sh or sa then
      r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
      r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 2, 0x6A6A6AFF)
    end
    if sa and not sd then
      local _, my = r.GetMousePosition()
      st.sd = { my = my, h = L.shown, to = L.shown, rest = L.rest, room = L.room, most = L.most }
    elseif sd then
      local to = sd.to == sd.h and L.h or to_lane(sd.to, sd.rest, sd.room)
      local now = r.time_precise()
      if not sa then
        if to ~= L.h then NM.lane_put(e.tk, e.ty, to) end
        st.sd = nil
      elseif to ~= L.h and (st.lcost or 0) < 0.025 and now - (sd.t or 0) > 0.06 then
        sd.t = now
        NM.lane_put(e.tk, e.ty, to)
      end
    end
    local et = r.GetMediaItemTake_Track(e.tk)
    if ch < 36 then                                   -- (only the keys)
      if ch > 0 then r.ImGui_DrawList_AddRectFilled(dl, x, y + 24, x + w, y + h, NM.look().left) end
    elseif et ~= tr then
      r.ImGui_DrawList_AddRectFilled(dl, x, y + 24, x + w, y + h, 0x262626FF)
      local _, tn = r.GetTrackName(et)
      local msg = "The MIDI editor shows " .. tn .. ": click to select that track"
      r.ImGui_SetCursorScreenPos(ctx, x, y + 24)
      if r.ImGui_InvisibleButton(ctx, "##nmgo", w, ch) then H.later(function() r.SetOnlyTrackSelected(et) end) end
      local tw = r.ImGui_CalcTextSize(ctx, msg)
      r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y + 24 + ch / 2 - 7, r.ImGui_IsItemHovered(ctx) and C.text or C.label, msg)
    elseif st.tk == e.tk then
      local keep = st.view
      st.view = { q0 = e.q0, zx = e.zx }
      local cw = math.min(w, lr - x)
      local hov = (st.chv and NM.chances or NM.curves)(x, y + 24, cw, ch, lx - x, dl)
      if cw < w then r.ImGui_DrawList_AddRectFilled(dl, x + cw, y + 24, x + w, y + h, NM.look().left) end
      local function line(t, col)
        local cx = lx + (r.TimeMap2_timeToQN(0, t) - e.q0) * e.zx
        if cx >= lx and cx <= lr then r.ImGui_DrawList_AddLine(dl, cx, y + 24, cx, y + h, col, 1) end
      end
      line(r.GetCursorPosition(), al(NM.look().cur, 200))
      if r.GetPlayState() & 1 == 1 then line(r.GetPlayPosition(), NM.look().cur) end
      st.view = keep
      -- the wheel is the MIDI editor's
      local wv, wh = r.ImGui_GetMouseWheel(ctx)
      if hov and (wv ~= 0 or wh ~= 0) then NM.wheel(e, wv, wh) end
    end
    NM.keys(tr)
    st.instrip = false
    r.ImGui_End(ctx)
    if not sd and not e.lmb then NM.lift(e) end
  end
  return true
end
-- hand the wheel to the editor's piano roll, at the mouse's place along the time
function NM.wheel(e, wv, wh)
  local shift, ctrl, alt = H.mods()
  local mx = r.GetMousePosition()
  local keys = (shift and 4 or 0) | (ctrl and 8 or 0)
  local y = math.floor((e.y1 + e.y2) / 2)
  if wv ~= 0 then r.JS_WindowMessage_Post(e.mv, "WM_MOUSEWHEEL", keys, rnd(wv * 120), mx, y) end
  if wh ~= 0 then r.JS_WindowMessage_Post(e.mv, "WM_MOUSEHWHEEL", keys, rnd(-wh * 120), mx, y) end
  e.due = 0
end
return NM
