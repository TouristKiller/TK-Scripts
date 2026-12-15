-- @noindex
-- TK Theme Bit: Groove, one shuffle and accent for the whole project, for the notes of the tracks that
-- have it on.
--
-- Used by the Inspector, the Groove popup and the Devices panel:
--   local GR = dofile(<this folder> .. "/TK_Theme_Bit_Groove.lua")
--
-- The agreements (other scripts depend on them; only append, never reorder):
--   ProjExtState  section "TK Theme Bit", key "groove", value "on=<0|1>;amt=<0-100>;grid=<0|1>;acc=<0-100>;agrid=<0-4>"
--                 (no value = off, 50 %, 1/16, 0 %, 1/4)
--   The JSFX "TK Bit Groove" is the first FX of a track, before TK Bit Note Mod: that one's data must move
--   with the notes. On for a track = there and its slider "On" is 1. Off leaves it in the chain with On at 0,
--   so nothing that is sounding loses its end.
--   The scripts write the project's groove into the sliders of every one (GR.sync). REAPER saves those, so
--   playing and rendering need no script, and each project tab keeps its own.
--   Devices that make notes themselves can follow it too: GR.USERS, with hidden sliders named "Groove
--   shuffle" (0-100, 0 = straight), "Groove grid" (0 = 1/8, 1 = 1/16), "Groove accent" (0-100) and "Groove
--   accent every" (0 = 1/4, 1 = 1/8, 2 = 1/16, 3 = beats 2 and 4, 4 = off-beat), and a switch "Follow groove".
--   Groove on for a track (GR.add) switches that on too: an arpeggiator on the straight grid misses short
--   notes that come in later.
local r = reaper
local GR = {}

GR.SECTION, GR.EXT = "TK Theme Bit", "groove"
GR.FILE, GR.DESC = "TK Bit Groove.jsfx", "TK Bit Groove"
GR.FXNAME = "JS:TK Theme Bit/TK Bit Groove.jsfx"
GR.GRIDS = { "1/8", "1/16" }
GR.AGRIDS = { "1/4", "1/8", "1/16", "2 and 4", "Off-beat" }
-- where each of them is, in quarters: every .. from ..
GR.APLACE = { { 1, 0 }, { 0.5, 0 }, { 0.25, 0 }, { 2, 1 }, { 1, 0.5 } }
function GR.accented(agrid, q)
  local a = GR.APLACE[agrid + 1]
  local x = (q - a[2]) / a[1]
  return math.abs(x - math.floor(x + 0.5)) * a[1] < 0.03
end
GR.DEF = { on = 0, amt = 50, grid = 1, acc = 0, agrid = 0 }
GR.MAX = { on = 1, amt = 100, grid = 1, acc = 100, agrid = 4 }
GR.ORDER = { "on", "amt", "grid", "acc", "agrid" }
GR.USERS = { "TK Bit Arpeggiator", "TK Bit Step Seq", "TK Bit Note Quantize" }

local function clampv(k, v) return math.max(0, math.min(GR.MAX[k], math.floor(v + 0.5))) end
function GR.parse(s)
  local g = {}
  for k, d in pairs(GR.DEF) do g[k] = d end
  for k, v in (s or ""):gmatch("(%a+)=(%-?[%d%.]+)") do
    if GR.DEF[k] and tonumber(v) then g[k] = clampv(k, tonumber(v)) end
  end
  return g
end
function GR.format(g)
  local o = {}
  for _, k in ipairs(GR.ORDER) do o[#o + 1] = ("%s=%d"):format(k, clampv(k, g[k] or GR.DEF[k])) end
  return table.concat(o, ";")
end
-- the project's groove (proj: nil = the current one)
function GR.get(proj)
  local _, v = r.GetProjExtState(proj or 0, GR.SECTION, GR.EXT)
  return GR.parse(v)
end
-- what a display shows: "Off", "50 % 1/16", "50 % 1/16 +" (with accent)
function GR.label(g)
  if g.on == 0 then return "Off" end
  return ("%d %% %s%s"):format(g.amt, GR.GRIDS[g.grid + 1], g.acc > 0 and " +" or "")
end

---------------------------------------------------------------- the tracks
-- the track's TK Bit Groove: its index, or nil
function GR.find(tr)
  if not tr then return nil end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    local ok, nm = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    if ok and nm:find(GR.DESC, 1, true) then return i end
  end
  return nil
end
local pidx = {}                                      -- by device: a slider's name -> its index
local function param(tr, i, dev, name)
  local c = pidx[dev]
  if not c or not c[name] then
    c = {}
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do c[select(2, r.TrackFX_GetParamName(tr, i, p, ""))] = p end
    pidx[dev] = c
  end
  return c[name]
end
local function put(tr, i, dev, name, v)
  local p = param(tr, i, dev, name)
  if p and math.abs(r.TrackFX_GetParam(tr, i, p) - v) > 0.001 then r.TrackFX_SetParam(tr, i, p, v) end
end
local function get(tr, i, name)
  local p = param(tr, i, GR.DESC, name)
  return p and r.TrackFX_GetParam(tr, i, p)
end
function GR.is_on(tr)
  local i = GR.find(tr)
  return i ~= nil and r.TrackFX_GetEnabled(tr, i) and (get(tr, i, "On") or 0) >= 0.5, i
end
-- the project's groove into one device
function GR.apply(tr, i, dev, g)
  if dev == GR.DESC then
    if (get(tr, i, "Follow project") or 1) < 0.5 then return end
    put(tr, i, dev, "Shuffle (%)", g.on == 1 and g.amt or 0)
    put(tr, i, dev, "Grid", g.grid)
    put(tr, i, dev, "Accent (%)", g.on == 1 and g.acc or 0)
    put(tr, i, dev, "Accent every", g.agrid)
  else
    put(tr, i, dev, "Groove shuffle", g.on == 1 and g.amt or 0)
    put(tr, i, dev, "Groove grid", g.grid)
    put(tr, i, dev, "Groove accent", g.on == 1 and g.acc or 0)
    put(tr, i, dev, "Groove accent every", g.agrid)
  end
end
local function device(tr, i)
  local ok, nm = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
  if not ok then return nil end
  if nm:find(GR.DESC, 1, true) then return GR.DESC end
  for _, d in ipairs(GR.USERS) do if nm:find(d, 1, true) then return d end end
end
local function walk(tr, i, g, follow)                        -- (also inside containers)
  local ok, n = r.TrackFX_GetNamedConfigParm(tr, i, "container_count")
  n = ok and tonumber(n)
  if n then
    for k = 0, n - 1 do
      local _, c = r.TrackFX_GetNamedConfigParm(tr, i, "container_item." .. k)
      if tonumber(c) then walk(tr, tonumber(c), g, follow) end
    end
    return
  end
  local d = device(tr, i)
  if d and follow and d ~= GR.DESC then put(tr, i, d, "Follow groove", 1) end
  if d then GR.apply(tr, i, d, g) end
end
-- the project's groove into every device that follows it, in the current project
function GR.sync()
  local g = GR.get(0)
  for t = -1, r.CountTracks(0) - 1 do
    local tr = t < 0 and r.GetMasterTrack(0) or r.GetTrack(0, t)
    for i = 0, r.TrackFX_GetCount(tr) - 1 do walk(tr, i, g) end
  end
end
-- the notes icon in the transport display is orange while the project's groove is on: theme parameter
-- bitGrooveOn (other themes do not have it)
function GR.light(on)
  local i = 0
  while true do
    local name, _, v = r.ThemeLayout_GetParameter(i)
    if not name then return end
    if name == "bitGrooveOn" then
      if v ~= on then r.ThemeLayout_SetParameter(i, on, false); r.ThemeLayout_RefreshAll() end
      return
    end
    i = i + 1
  end
end
-- change the project's groove: t = only what changes ({ amt = 60 })
function GR.set(proj, t)
  local g = GR.get(proj)
  for k, v in pairs(t) do if GR.DEF[k] then g[k] = clampv(k, v) end end
  r.SetProjExtState(proj or 0, GR.SECTION, GR.EXT, GR.format(g))
  GR.sync()
  GR.light(g.on)
  GR.w_val = nil
  return g
end
-- call often (every defer tick): a track copied from another project, a template, an undo: at most twice a
-- second, and only when the project changed
function GR.watch()
  local now = r.time_precise()
  if now - (GR.w_t or 0) < 0.5 then return end
  GR.w_t = now
  local _, v = r.GetProjExtState(0, GR.SECTION, GR.EXT)
  GR.light(GR.parse(v).on)
  local proj, n = r.EnumProjects(-1), r.GetProjectStateChangeCount(0)
  if proj ~= GR.w_proj or v ~= GR.w_val or n ~= GR.w_n then
    GR.sync()
    GR.w_proj, GR.w_val, GR.w_n = proj, v, r.GetProjectStateChangeCount(0)
  end
end

-- A parameter link holds the number of its source FX: they all move up one when something comes before
-- them. Every link is noted by GUID first and put right after
local function links(tr)
  local out, n = {}, r.TrackFX_GetCount(tr)
  for i = 0, n - 1 do
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      local k = "param." .. p .. ".plink."
      local ok, a = r.TrackFX_GetNamedConfigParm(tr, i, k .. "active")
      if ok and (tonumber(a) or 0) ~= 0 then
        local e = tonumber((select(2, r.TrackFX_GetNamedConfigParm(tr, i, k .. "effect")))) or -1
        if e >= 0 and e < n then out[#out + 1] = { r.TrackFX_GetFXGUID(tr, i), k .. "effect", r.TrackFX_GetFXGUID(tr, e) } end
      end
    end
  end
  return out
end
local function links_fix(tr, list)
  local at = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do at[r.TrackFX_GetFXGUID(tr, i)] = i end
  for _, l in ipairs(list) do
    local ti, si = at[l[1]], at[l[3]]
    if ti and si and tonumber((select(2, r.TrackFX_GetNamedConfigParm(tr, ti, l[2])))) ~= si then
      r.TrackFX_SetNamedConfigParm(tr, ti, l[2], tostring(si))
    end
  end
end
-- on for a track: put it in first (or turn it on again); its index, or nil
function GR.add(tr)
  local i = GR.find(tr)
  if not i then
    if not GR.install() then return nil end
    local l = links(tr)
    i = r.TrackFX_AddByName(tr, GR.FXNAME, false, -1000)
    if i < 0 then i = r.TrackFX_AddByName(tr, "JS:" .. GR.DESC, false, -1000) end
    links_fix(tr, l)
    if i < 0 then return nil end
    r.TrackFX_Show(tr, i, 2)                         -- (no floating window when REAPER opens new FX)
  end
  if not r.TrackFX_GetEnabled(tr, i) then r.TrackFX_SetEnabled(tr, i, true) end
  put(tr, i, GR.DESC, "On", 1)
  local g = GR.get(0)
  for k = 0, r.TrackFX_GetCount(tr) - 1 do walk(tr, k, g, true) end
  return i
end
function GR.off(tr)
  local i = GR.find(tr)
  if i then put(tr, i, GR.DESC, "On", 0) end
end
-- every track that has an instrument
function GR.instruments()
  local o = {}
  for t = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, t)
    if r.TrackFX_GetInstrument(tr) >= 0 then o[#o + 1] = tr end
  end
  return o
end

---------------------------------------------------------------- the controls (Inspector and popup)
-- ui: ctx, w, key(id, text, on, w) -> clicked, dim and text (colours), field, fill (colours)
local function bar(ui, id, v, def)
  local ctx, w, h = ui.ctx, ui.w, 20
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_InvisibleButton(ctx, "##" .. id, w, h)
  local out
  if r.ImGui_IsItemActive(ctx) then
    local mx = r.ImGui_GetMousePos(ctx)
    out = math.floor(math.max(0, math.min(1, (mx - x - 1) / (w - 2))) * 100 + 0.5)
  end
  if r.ImGui_IsItemHovered(ctx) then
    if r.ImGui_IsMouseClicked(ctx, 1) then out = def end
    local wh = r.ImGui_GetMouseWheel(ctx)
    if wh ~= 0 then out = math.max(0, math.min(100, v + (wh > 0 and 1 or -1))) end
    if not r.ImGui_IsItemActive(ctx) then r.ImGui_SetTooltip(ctx, "Drag or scroll; right-click: back to the default.") end
  end
  v = out or v
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, ui.field, 3)
  if v > 0 then r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 1, x + 1 + (w - 2) * v / 100, y + h - 1, ui.fill, 2) end
  local s = v .. " %"
  local tw, th = r.ImGui_CalcTextSize(ctx, s)
  r.ImGui_DrawList_AddText(dl, x + w - tw - 6, y + (h - th) / 2, ui.text, s)
  return out
end
function GR.controls(ui)
  local ctx, w = ui.ctx, ui.w
  local g = GR.get(0)
  local function set(t) GR.set(0, t); r.MarkProjectDirty(0) end
  local function keys(id, names, cur)
    local kw, hit = (w - (#names - 1)) / #names, nil
    for i, n in ipairs(names) do
      if i > 1 then r.ImGui_SameLine(ctx, 0, 1) end
      if ui.key(id .. i, n, cur == i - 1, kw) then hit = i - 1 end
    end
    return hit
  end
  if ui.key("gron", g.on == 1 and "Groove on" or "Groove off", g.on == 1, w) then set({ on = 1 - g.on }) end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The whole project's shuffle and accent, for every track with Groove on.")
  end
  r.ImGui_TextColored(ctx, ui.dim, "Shuffle")
  local v = bar(ui, "gramt", g.amt, GR.DEF.amt)
  if v and v ~= g.amt then set({ amt = v }) end
  local k = keys("grg", GR.GRIDS, g.grid)
  if k then set({ grid = k }) end
  r.ImGui_TextColored(ctx, ui.dim, "Accent")
  v = bar(ui, "gracc", g.acc, GR.DEF.acc)
  if v and v ~= g.acc then set({ acc = v }) end
  k = keys("gra", { GR.AGRIDS[1], GR.AGRIDS[2], GR.AGRIDS[3] }, g.agrid)
  if k then set({ agrid = k }) end
  k = keys("grp", { GR.AGRIDS[4], GR.AGRIDS[5] }, g.agrid - 3)
  if k then set({ agrid = k + 3 }) end
end

---------------------------------------------------------------- the JSFX
GR.SRC = [==[
desc:TK Bit Groove
//tags: MIDI groove shuffle swing
// Written by TK_Theme_Bit_Groove.lua (TK Theme Bit): the project's shuffle and accent for the notes of a
// track. Of every two steps the first is made longer and the second shorter. Everything that comes through
// (notes, their ends, controllers, the notation events Note Modulation uses) moves along that one curve, so
// the order never changes and every note keeps its end. Only later, never earlier: no latency.
// Follow project: the Bit scripts write the project's groove into these sliders. Off: this track's own.
slider1:amt=0<0,100,1>Shuffle (%)
slider2:grid=1<0,1,1{1/8,1/16}>Grid
slider3:acc=0<0,100,1>Accent (%)
slider4:agrid=0<0,4,1{1/4,1/8,1/16,2 and 4,Off-beat}>Accent every
slider5:follow=1<0,1,1{Off,On}>Follow project
slider6:ison=1<0,1,1{Off,On}>On
in_pin:none
out_pin:none
options:no_meter

@init
ext_noinit = 1;
// the queue, in the order the events came: [0] where in the music it goes (quarters), [1] its length, its bytes
QMAX = 400000;  raw = 0;  q = 100000;  head = tail = q;  last = -1000000;  ebeat = etime = -1;  was = 0;

// a place in the music, in quarters -> where the shuffle puts it
function warp(b) local(p, u) (
  p = floor(b / (2 * st)) * 2 * st;  u = (b - p) / st;
  p + st * (u < 1 ? u * sw : sw + (u - 1) * (2 - sw));
);
// stop, a loop, a jump: the ends that still wait go out now; a note that had not begun does not begin
function flush() local(p, a) (
  p = head;
  while (p < tail) (
    a = p + 2;
    !(p[1] == 3 && (a[0] & 0xf0) == 0x90 && a[2] > 0) && a[0] != 0xff ? midisend_buf(0, a, p[1]);
    p += 2 + p[1];
  );
  head = tail = q;  last = -1000000;
);

@block
st = grid >= 0.5 ? 0.25 : 0.5;                        // a step, in quarters
sw = 1 + 0.005 * (ison >= 0.5 ? max(0, min(100, amt)) : 0);   // 100 %: half a step later, as REAPER's swing
ac = ison >= 0.5 ? acc : 0;
// the accent: every as quarters, from ao
as = agrid < 0.5 ? 1 : agrid < 1.5 ? 0.5 : agrid < 2.5 ? 0.25 : agrid < 3.5 ? 2 : 1;
ao = agrid < 2.5 ? 0 : agrid < 3.5 ? 1 : 0.5;
bps = tempo / 60 / srate;
play = play_state & 1;
b0 = beat_position;
// a jump: both the beats and the seconds are somewhere else (a tempo change moves only the beats off what
// was expected, another play rate only the seconds)
jump = abs(b0 - ebeat) > 0.002 && abs(play_position - etime) > 0.0005;
was && (!play || jump) ? flush();
while (len = midirecv_buf(ofs, raw, 60000)) (
  !play || (raw[0] >= 0xf8 && raw[0] < 0xff) ? midisend_buf(ofs, raw, len) : (
    b = b0 + ofs * bps;
    ac > 0 && len == 3 && (raw[0] & 0xf0) == 0x90 && raw[2] > 0 && abs((b - ao) / as - floor((b - ao) / as + 0.5)) * as < 0.03 ?
      raw[2] = min(127, floor(raw[2] + (127 - raw[2]) * ac / 100 + 0.5));
    last = max(warp(b), last);
    head == tail ? head = tail = q;
    tail + len + 2 < q + QMAX ? ( tail[0] = last;  tail[1] = len;  memcpy(tail + 2, raw, len);  tail += len + 2; )
      : midisend_buf(ofs, raw, len);
  );
);
while (head < tail && (o = floor((head[0] - b0) / bps + 0.5)) < samplesblock) (
  midisend_buf(max(o, 0), head + 2, head[1]);
  head += head[1] + 2;
);
was = play;  ebeat = b0 + samplesblock * bps;  etime = play_position + samplesblock / srate;
]==]
-- write the JSFX to Effects/TK Theme Bit when it is not there or not this one
function GR.install()
  local dir = r.GetResourcePath() .. "/Effects/TK Theme Bit"
  local path = dir .. "/" .. GR.FILE
  local f = io.open(path, "rb")
  local cur = f and f:read("a")
  if f then f:close() end
  if cur == GR.SRC then return true end
  r.RecursiveCreateDirectory(dir, 0)
  f = io.open(path, "wb")
  if not f then return false end
  f:write(GR.SRC)
  f:close()
  return true
end

return GR
