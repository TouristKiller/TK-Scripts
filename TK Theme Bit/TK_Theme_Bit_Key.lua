-- @noindex
-- TK Theme Bit: Bit Key, one key / scale for the whole project, for what you play.
--
-- Used by the Devices panel (it installs the JSFX and keeps gmem in step with the project) and by
-- any other Bit script that shows or changes the key:  local KEY = dofile(<this folder> .. "/TK_Theme_Bit_Key.lua")
--
-- The agreements (other scripts depend on them; only append, never reorder):
--   ProjExtState  section "TK Theme Bit", key "bitkey", value "root=<0-11>;scale=<id>;mode=<snap|white|block>"
--                 (no value = C major, snap). <id> is the scale's id below (e.g. "major", "harmonic_minor").
--   gmem "TKBitKey"  [0] change counter (goes up by 1 on every real change; 0 = never written)
--                    [1] root 0-11   [2] scale index 0-12 (order of KEY.SCALES)   [3] mode 0 snap, 1 white, 2 block
--                    [4..15] the scale's 12 tones as 0/1, from the root up
--                    The same 16 values also in gmem "TKBitSpec" from 4000000 (KEY.MIRROR), for the Step Seq
--   The JSFX "TK Bit Key" (Effects/TK Theme Bit/TK Bit Key.jsfx, desc "TK Bit Key") goes in a track's
--   INPUT FX: on for a track = there and not bypassed. KEY.find / KEY.add / KEY.remove do that by name.
local r = reaper
local KEY = {}

KEY.SECTION, KEY.EXT, KEY.GMEM = "TK Theme Bit", "bitkey", "TKBitKey"
KEY.FILE, KEY.DESC = "TK Bit Key.jsfx", "TK Bit Key"
KEY.FXNAME = "JS:TK Theme Bit/TK Bit Key.jsfx"
KEY.NOTES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
KEY.MODES = { "snap", "white", "block" }               -- (index - 1 is what gmem[3] carries)
KEY.MODE_NAMES = { "Snap", "White keys", "Block" }
-- the order is the index gmem carries: only append
KEY.SCALES = {
  { id = "major", name = "Major", tones = { 0, 2, 4, 5, 7, 9, 11 } },
  { id = "minor", name = "Minor", tones = { 0, 2, 3, 5, 7, 8, 10 } },
  { id = "dorian", name = "Dorian", tones = { 0, 2, 3, 5, 7, 9, 10 } },
  { id = "phrygian", name = "Phrygian", tones = { 0, 1, 3, 5, 7, 8, 10 } },
  { id = "lydian", name = "Lydian", tones = { 0, 2, 4, 6, 7, 9, 11 } },
  { id = "mixolydian", name = "Mixolydian", tones = { 0, 2, 4, 5, 7, 9, 10 } },
  { id = "locrian", name = "Locrian", tones = { 0, 1, 3, 5, 6, 8, 10 } },
  { id = "harmonic_minor", name = "Harmonic minor", tones = { 0, 2, 3, 5, 7, 8, 11 } },
  { id = "melodic_minor", name = "Melodic minor", tones = { 0, 2, 3, 5, 7, 9, 11 } },
  { id = "major_pentatonic", name = "Major pentatonic", tones = { 0, 2, 4, 7, 9 } },
  { id = "minor_pentatonic", name = "Minor pentatonic", tones = { 0, 3, 5, 7, 10 } },
  { id = "blues", name = "Blues", tones = { 0, 3, 5, 6, 7, 10 } },
  { id = "chromatic", name = "Chromatic", tones = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 } },   -- (= off)
}
KEY.CHROMATIC = #KEY.SCALES - 1                       -- (its index)

-- a scale's 12 tones as 0/1 (index 0-based)
function KEY.mask(si)
  local m = {}
  for i = 0, 11 do m[i] = 0 end
  local sc = KEY.SCALES[(si or 0) + 1] or KEY.SCALES[1]
  for _, t in ipairs(sc.tones) do m[t] = 1 end
  return m
end
function KEY.scale_index(id)
  for i, sc in ipairs(KEY.SCALES) do if sc.id == id then return i - 1 end end
  return nil
end
-- "root=..;scale=..;mode=.." -> root 0-11, scale index, mode string (anything missing or wrong: the default)
function KEY.parse(s)
  local root, si, mode = 0, 0, "snap"
  s = s or ""
  local rv = tonumber(s:match("root=(%-?%d+)"))
  if rv and rv >= 0 and rv <= 11 then root = math.floor(rv) end
  local sv = s:match("scale=([%w_]+)")
  if sv then si = KEY.scale_index(sv) or 0 end
  local mv = s:match("mode=(%a+)")
  if mv == "white" or mv == "block" or mv == "snap" then mode = mv end
  return root, si, mode
end
function KEY.format(root, si, mode)
  local sc = KEY.SCALES[(si or 0) + 1] or KEY.SCALES[1]
  return ("root=%d;scale=%s;mode=%s"):format(math.floor(root or 0) % 12, sc.id, mode or "snap")
end
function KEY.mode_index(mode)
  for i, m in ipairs(KEY.MODES) do if m == mode then return i - 1 end end
  return 0
end
-- the project's key (proj: nil = the current one)
function KEY.get(proj)
  local _, v = r.GetProjExtState(proj or 0, KEY.SECTION, KEY.EXT)
  return KEY.parse(v)
end
-- what a display shows: "C major", "F# Minor pentatonic"
function KEY.label(root, si)
  local sc = KEY.SCALES[(si or 0) + 1] or KEY.SCALES[1]
  if si == KEY.CHROMATIC then return "Off" end
  return KEY.NOTES[(root or 0) + 1] .. " " .. sc.name:lower()
end

-- gmem: write the key, the counter up only when something really changed (two scripts writing the
-- same key do no harm). gmem_attach gives the name attached before: that one comes back afterwards
-- The same 16 values go to KEY.MIRROR too: gmem "TKBitSpec" from 4000000, for a JSFX that has that gmem
-- already (the Step Seq: a JSFX has one gmem name)
KEY.MIRROR = { name = "TKBitSpec", base = 4000000 }
function KEY.push(root, si, mode)
  if not r.gmem_attach then return false end
  local m = KEY.mask(si)
  local vals = { root, si, KEY.mode_index(mode) }
  for i = 0, 11 do vals[4 + i] = m[i] end
  local prev
  local changed = false
  for _, ns in ipairs({ { name = KEY.GMEM, base = 0 }, KEY.MIRROR }) do
    local p = r.gmem_attach(ns.name)
    if prev == nil then prev = p end
    local b = ns.base
    local ch = r.gmem_read(b) == 0
    for i = 1, 15 do
      if r.gmem_read(b + i) ~= vals[i] then ch = true; r.gmem_write(b + i, vals[i]) end
    end
    if ch then r.gmem_write(b, r.gmem_read(b) + 1); changed = true end
  end
  if prev and prev ~= "" and prev ~= KEY.MIRROR.name then r.gmem_attach(prev) end
  return changed
end
-- set the project's key: stored in the project and shared at once
function KEY.set(proj, root, si, mode)
  r.SetProjExtState(proj or 0, KEY.SECTION, KEY.EXT, KEY.format(root, si, mode))
  local r2, s2, m2 = KEY.get(proj)
  KEY.push(r2, s2, m2)
  KEY.w_val = nil                                    -- (watch() reads it again)
end
-- call often (every defer tick; true when it wrote gmem): a project opened, another tab, or another script changed the key
-- -> gmem follows the current project. Cheap: one ExtState read
function KEY.watch()
  local proj = r.EnumProjects(-1)
  local _, v = r.GetProjExtState(0, KEY.SECTION, KEY.EXT)
  if proj ~= KEY.w_proj or v ~= KEY.w_val then
    KEY.w_proj, KEY.w_val = proj, v
    KEY.w_t = r.time_precise()
    KEY.push(KEY.parse(v))
    return true                                     -- (gmem was attached: a caller using another name attaches it again)
  end
  -- and twice a second anyway: REAPER drops a gmem that nobody has attached, so a key shared before the
  -- first device with KEY was there is gone when that device comes
  if r.time_precise() - (KEY.w_t or 0) > 0.5 then
    KEY.w_t = r.time_precise()
    KEY.push(KEY.parse(v))
    return true
  end
  return false
end

-- the track's TK Bit Key in its input FX: its index there (0-based), or nil
function KEY.find(tr)
  if not (tr and r.TrackFX_GetRecCount) then return nil end
  for i = 0, r.TrackFX_GetRecCount(tr) - 1 do
    local _, nm = r.TrackFX_GetFXName(tr, 0x1000000 + i, "")
    if nm and nm:find(KEY.DESC, 1, true) then return i end
  end
  return nil
end
-- on for the track: there and not bypassed
function KEY.is_on(tr)
  local i = KEY.find(tr)
  return i ~= nil and r.TrackFX_GetEnabled(tr, 0x1000000 + i), i
end
-- put it in (first in the input FX), or switch it back on; gives its index
function KEY.add(tr)
  local i = KEY.find(tr)
  if not i then
    if not KEY.install() then return nil end
    i = r.TrackFX_AddByName(tr, KEY.FXNAME, true, -1000)       -- (-1000 - 0: at the top of the input FX)
    if i < 0 then i = r.TrackFX_AddByName(tr, "JS:" .. KEY.DESC, true, -1000) end
    if i < 0 then return nil end
    i = i & 0xFFFFFF
  end
  r.TrackFX_SetEnabled(tr, 0x1000000 + i, true)
  return i
end
function KEY.remove(tr)
  local i = KEY.find(tr)
  if i then r.TrackFX_Delete(tr, 0x1000000 + i) end
end
function KEY.bypass(tr, off)
  local i = KEY.find(tr)
  if i then r.TrackFX_SetEnabled(tr, 0x1000000 + i, not off) end
end

---------------------------------------------------------------- the JSFX
local function list(t, f)
  local o = {}
  for _, x in ipairs(t) do o[#o + 1] = f and f(x) or x end
  return table.concat(o, ",")
end
local function bits(sc)
  local m = 0
  for _, t in ipairs(sc.tones) do m = m | (1 << t) end
  return m
end
function KEY.jsfx()
  local fill = {}
  for i, sc in ipairs(KEY.SCALES) do fill[#fill + 1] = ("sc(%d, %d);"):format(i - 1, bits(sc)) end
  return [[
desc:TK Bit Key
//tags: MIDI scale key snap
// Written by TK_Theme_Bit_Key.lua (TK Theme Bit): keeps what you play in the project's key.
// In a track's input FX. Follow project: the key comes from gmem "TKBitKey" (the Bit scripts write it
// from the project); off: this track's own Root / Scale / Mode below.
//   Snap: a note outside the scale goes to the nearest scale tone (a tie: down)
//   White keys: C D E F G A B play the scale's degrees from the root (middle C = the root near it),
//               a 5-tone scale walks its 5 tones on; black keys play nothing
//   Block: notes outside the scale are dropped
// A note's end always goes to the pitch its start went to, also when the key changed meanwhile.
slider1:follow=1<0,1,1{Off,On}>Follow project
slider2:kroot=0<0,11,1{]] .. list(KEY.NOTES) .. [[}>Root
slider3:kscale=0<0,]] .. (#KEY.SCALES - 1) .. [[,1{]] .. list(KEY.SCALES, function(s) return s.name end) .. [[}>Scale
slider4:kmode=0<0,2,1{]] .. list(KEY.MODE_NAMES) .. [[}>Mode
slider5:eroot=0<0,11,1>-Root used
slider6:escale=0<0,]] .. (#KEY.SCALES - 1) .. [[,1>-Scale used
slider7:emode=0<0,2,1>-Mode used
options:no_meter gmem=TKBitKey
in_pin:none
out_pin:none

@init
ext_noinit = 1;
// SC: the scales' tones (12 per scale), MASK / T: the key used now (tones as 0/1, the tones in a row),
// MAP: per channel and note played, the note sent + 1 (-1: dropped), CNT: per channel and note sent,
// how many played notes hold it
SC = 0;  MASK = 400;  T = 420;  MAP = 1000;  CNT = 4000;
memset(MAP, 0, 2048);  memset(CNT, 0, 2048);
function sc(i, m) local(j) ( j = 0;  loop(12, SC[i * 12 + j] = (m >> j) & 1;  j += 1); );
]] .. table.concat(fill, "\n") .. "\n" .. [[
nt = 7;  off = 0;

// the note a played note n becomes (-1: none)
function mapn(n) local(pc, o, w, g, oc, dg, bb, res, d) (
  emode == 1 ? (
    pc = n % 12;  o = floor(n / 12);
    w = pc == 0 ? 0 : pc == 2 ? 1 : pc == 4 ? 2 : pc == 5 ? 3 : pc == 7 ? 4 : pc == 9 ? 5 : pc == 11 ? 6 : -1;
    w < 0 ? -1 : (
      g = (o - 5) * 7 + w;
      oc = floor(g / nt);  dg = g - oc * nt;
      bb = 60 + eroot - (eroot > 6 ? 12 : 0);
      res = bb + T[dg] + 12 * oc;
      res >= 0 && res <= 127 ? res : -1;
    );
  ) : (
    pc = (n - eroot + 120) % 12;
    MASK[pc] ? n : emode == 2 ? -1 : (
      res = -1;  d = 1;
      loop(6,
        res < 0 ? (
          MASK[(pc - d + 12) % 12] && n - d >= 0 ? (res = n - d) :
          MASK[(pc + d) % 12] && n + d <= 127 ? (res = n + d);
        );
        d += 1;
      );
      res;
    );
  );
);

@block
follow >= 0.5 && gmem[0] > 0 ? (
  eroot = floor(gmem[1] + 0.5);  escale = floor(gmem[2] + 0.5);  emode = floor(gmem[3] + 0.5);
  i = 0;  loop(12, MASK[i] = gmem[4 + i] >= 0.5 ? 1 : 0;  i += 1);
) : (
  eroot = floor(kroot + 0.5);  escale = floor(kscale + 0.5);  emode = floor(kmode + 0.5);
  i = 0;  loop(12, MASK[i] = SC[escale * 12 + i];  i += 1);
);
eroot = max(0, min(11, eroot));  emode = max(0, min(2, emode));
nt = 0;  i = 0;
loop(12, MASK[i] ? ( T[nt] = i;  nt += 1; );  i += 1);
off = nt == 0 || nt == 12;

while (midirecv(ofs, m1, m2, m3)) (
  st = m1 & 0xF0;  ch = m1 & 0x0F;  k = ch * 128 + m2;
  st == 0x90 && m3 > 0 ? (
    MAP[k] > 0 ? ( q = ch * 128 + MAP[k] - 1;  CNT[q] = max(0, CNT[q] - 1); );   // (a second start without an end)
    o = off ? m2 : mapn(m2);
    o >= 0 ? (
      MAP[k] = o + 1;
      CNT[ch * 128 + o] += 1;
      midisend(ofs, m1, o, m3);
    ) : (
      MAP[k] = -1;
    );
  ) : st == 0x80 || st == 0x90 ? (
    v = MAP[k];
    MAP[k] = 0;
    v > 0 ? (
      o = v - 1;  q = ch * 128 + o;
      CNT[q] > 1 ? ( CNT[q] -= 1; ) : ( CNT[q] = 0;  midisend(ofs, m1, o, m3); );   // (still held by another: later)
    ) : v == 0 ? (
      o = off ? m2 : mapn(m2);                     // (started before this was here: the key now)
      o >= 0 ? midisend(ofs, m1, o, m3);
    );
  ) : st == 0xA0 ? (
    v = MAP[k];
    o = v > 0 ? v - 1 : v < 0 ? -1 : (off ? m2 : mapn(m2));
    o >= 0 ? midisend(ofs, m1, o, m3);
  ) : st == 0xB0 && (m2 == 120 || m2 == 123) ? (
    memset(MAP + ch * 128, 0, 128);  memset(CNT + ch * 128, 0, 128);
    midisend(ofs, m1, m2, m3);
  ) : (
    midisend(ofs, m1, m2, m3);
  );
);
]]
end
KEY.SRC = KEY.jsfx()
-- write the JSFX to Effects/TK Theme Bit when it is not there or not this one
function KEY.install()
  local dir = r.GetResourcePath() .. "/Effects/TK Theme Bit"
  local path = dir .. "/" .. KEY.FILE
  local f = io.open(path, "rb")
  local cur = f and f:read("a")
  if f then f:close() end
  if cur == KEY.SRC then return true end
  r.RecursiveCreateDirectory(dir, 0)
  f = io.open(path, "wb")
  if not f then return false end
  f:write(KEY.SRC)
  f:close()
  return true
end

return KEY
