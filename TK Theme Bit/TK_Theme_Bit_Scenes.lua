-- @noindex
-- Scenes (TK Theme Bit, Devices panel): eight sounds of a track's whole chain, and a morph between two.
-- A scene is every parameter of every device, also inside containers and of the modulators and remotes
-- (P_EXT TKBIT_SCENE_<n>; not samples and wavetables, which are no parameters). The morph is not done by
-- this script: a hidden JSFX "TK Bit Scenes" has the Morph parameter, and each parameter that differs
-- between A and B is linked to it (REAPER's parameter link: value = A + (B - A) * Morph), so it plays,
-- automates and renders with this window closed. Switches and lists change over halfway.
local r = reaper
local SCN = { st = { open = r.GetExtState("TK Bit Devices", "scenes") == "1", c = {} }, N = 8, MAX = 400 }
local st = SCN.st
st.wide = r.GetExtState("TK Bit Devices", "scenes_wide") == "1"
local M, F, S, H, U, D, C, ctx, fonts
local COL = { 0xFF8A3DFF, 0x4FC3FFFF, 0x8EDB3CFF, 0xE56BFFFF, 0xFFD23FFF, 0x2FD6A3FF, 0x8C7BFFFF, 0xFF5C93FF }
SCN.SRC = [[
desc:TK Bit Scenes
//tags: modulation
// Written by TK_Theme_Bit_Scenes.lua (TK Theme Bit): Morph goes from scene A to scene B, as a source
// for REAPER's parameter linking (automatable). Audio passes through.
slider1:morph=0<0,1,0.0001>Morph
slider2:out=0<0,1,0.0001>-Out
slider3:flip=0<0,1,1{A,B}>-Switch
options:no_meter

@block
d = morph - out;
abs(d) > 0.0000001 ? (
  out = abs(d) < 0.0005 ? morph : out + d * (1 - exp(-samplesblock / srate / 0.03));
  sliderchange(2);
);
f = out >= 0.5 ? 1 : 0;
f != flip ? ( flip = f; sliderchange(4); );
]]
function SCN.init(e)
  M, F, S, H, U, D, C, ctx, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.ctx, e.fonts
end
local function al(c, a) return (c & 0xFFFFFF00) | math.floor(H.clamp(a, 0, 1) * 255 + 0.5) end

---------------------------------------------------------------- what is kept
local function ext(tr, k, v)
  return (select(2, r.GetSetMediaTrackInfo_String(tr, "P_EXT:TKBIT_SCENE_" .. k, v or "", v ~= nil)))
end
function SCN.find(tr)
  for i = r.TrackFX_GetCount(tr) - 1, 0, -1 do
    if F.mod_kind(tr, i) == "scenes" then return i, r.TrackFX_GetFXGUID(tr, i) end
  end
end
-- every FX of the track, at any depth: { i = address, g = GUID, path = "1.2.1", ct = a container, top = its
-- top-level FX's GUID, mod = one of our modulators or helpers }. Links and wiring of ours are left out
local WIRING = { gsend = true, grecv = true, remap = true, specm = true, scenes = true, notemerge = true, notein = true, notemod = true, groove = true }
local function all(tr)
  local o = {}
  local function add(a, path, top)
    local g = r.TrackFX_GetFXGUID(tr, a)
    if not g then return end
    local mk, cc = F.mod_kind(tr, a), F.ccount(tr, a)
    if WIRING[mk] then return end
    top = top or g
    o[#o + 1] = { i = a, g = g, path = path, ct = cc ~= nil, top = top, mod = mk, up = path:find(".", 1, true) == nil }
    for k = 0, (cc or 0) - 1 do
      local b = F.citem(tr, a, k)
      if b then add(b, path .. "." .. (k + 1), top) end
    end
  end
  for i = 0, r.TrackFX_GetCount(tr) - 1 do add(i, tostring(i + 1)) end
  return o
end
-- parameters that are no part of the sound: hidden ones, slots, outputs of modulators, MIDI controllers,
-- REAPER's Delta; of a container only its own Bypass and Wet (the rest are its devices' own)
local function skipper(tr, d)
  local delta = F.sysparam(tr, d.i, "Delta")
  local by, wet = d.ct and F.sysparam(tr, d.i, "Bypass"), d.ct and F.sysparam(tr, d.i, "Wet")
  return function(p)
    if p == delta then return true end
    if d.ct then return p ~= by and p ~= wet end
    local _, n = r.TrackFX_GetParamName(tr, d.i, p, "")
    return n:sub(1, 1) == "-" or n:find("^MIDI CC") ~= nil or d.mod ~= nil and (n:find("^Output") ~= nil or n:find("Slot$") ~= nil)
  end
end
local function fxname(tr, i) return (select(2, r.TrackFX_GetFXName(tr, i, "")):gsub("[|;]", " ")) end
local function linked(tr, i, p, li) return li and F.cfg(tr, i, p, "plink.effect") == li and (F.cfg(tr, i, p, "plink.active") or 0) ~= 0 end
local function read(tr)
  local out, li = {}, SCN.find(tr)
  for _, d in ipairs(all(tr)) do
    local v, skip, n = {}, skipper(tr, d), r.TrackFX_GetNumParams(tr, d.i)
    for p = 0, n - 1 do
      if skip(p) then v[p] = false else
        local oa, op = F.owner(tr, d.i, p)
        v[p] = linked(tr, oa, op, li) and r.TrackFX_GetParamNormalized(tr, oa, op) or F.get_norm(tr, d.i, p)     -- (morphing: as it is now)
      end
    end
    out[#out + 1] = { g = d.g, path = d.path, name = fxname(tr, d.i), n = n, v = v }
  end
  return out
end
local function pack(list)
  local o = {}
  for _, d in ipairs(list) do
    local v, any = {}, false
    for p = 0, d.n - 1 do v[#v + 1] = d.v[p] and ("%.7g"):format(d.v[p]) or "x"; any = any or d.v[p] end
    if any then o[#o + 1] = ("%s|p%s|%s|%d|%s"):format(d.g, d.path, d.name, d.n, table.concat(v, " ")) end
  end
  return table.concat(o, ";")
end
local function unpack_(s)
  local o = {}
  for e in s:gmatch("[^;]+") do
    local g, i, name, n, vs = e:match("^(.-)|(.-)|(.-)|(%d+)|(.*)$")
    if g then
      local v, p = {}, 0
      for x in vs:gmatch("%S+") do v[p] = tonumber(x) or false; p = p + 1 end
      o[#o + 1] = { g = g, path = i:match("^p(.*)") or tostring((tonumber(i) or 0) + 1), name = name, n = tonumber(n), v = v }
    end
  end
  return o
end
-- the track's scenes, which two are A and B, and the devices left out: read again when the project changed
function SCN.data(tr)
  local cnt, k = r.GetProjectStateChangeCount(0), r.GetTrackGUID(tr)
  local c = st.c[k]
  if c and c.cnt == cnt then return c end
  local n = { cnt = cnt, raw = {}, sc = {}, name = {}, out = {} }
  for j = 1, SCN.N do
    local s = ext(tr, j)
    n.raw[j] = s
    if s ~= "" then n.sc[j] = c and c.raw[j] == s and c.sc[j] or unpack_(s) end
    local nm = ext(tr, "N" .. j)
    n.name[j] = nm ~= "" and nm or nil
    if j > 4 and s ~= "" then n.wide = true end
  end
  local a, b = ext(tr, "AB"):match("^(%d+),(%d+)")
  n.a, n.b, n.cur = tonumber(a) or 1, tonumber(b) or 2, c and c.cur
  for g in ext(tr, "OUT"):gmatch("[^;]+") do n.out[g] = true end
  st.c[k] = n
  return n
end
-- a scene's devices where they are now: { d = the kept one, i = address }, and how many are gone. By GUID;
-- on a copied track (none of them is there) the same plug-in at the same place
local function places(tr, sc, out)
  local by, path, hit = {}, {}, false
  for _, e in ipairs(all(tr)) do by[e.g] = e; path[e.path] = e end
  for _, d in ipairs(sc) do if by[d.g] then hit = true end end
  local o, gone = {}, 0
  for _, d in ipairs(sc) do
    local e = by[d.g]
    if not e and not hit then
      e = path[d.path]
      if e and (r.TrackFX_GetNumParams(tr, e.i) ~= d.n or fxname(tr, e.i) ~= d.name) then e = nil end
    end
    if not e then gone = gone + 1
    elseif not (out[e.top] or e.up and e.mod and out.MODS) then o[#o + 1] = { d = d, i = e.i, g = e.g } end
  end
  return o, gone
end

---------------------------------------------------------------- calling one back, and the morph
-- the parameters linked to the morph now (of a device in a container: the top container's parameter)
local function links(tr, li)
  local o = {}
  for i = 0, r.TrackFX_GetCount(tr) - 1 do
    if i ~= li then
      for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
        if linked(tr, i, p, li) then o[#o + 1] = { i, p } end
      end
    end
  end
  return o
end
-- the morph lets go: everything stays as it sounds now, and the containers lose the parameters it gave them
local function letgo(tr)
  local li = SCN.find(tr)
  if not li then return end
  local l = links(tr, li)
  for _, e in ipairs(l) do e[3] = r.TrackFX_GetParamNormalized(tr, e[1], e[2]) end
  for _, e in ipairs(l) do
    F.set(tr, e[1], e[2], "plink.active", 0)
    F.set(tr, e[1], e[2], "plink.effect", -1)
    F.set(tr, e[1], e[2], "mod.active", 0)
    r.TrackFX_SetParamNormalized(tr, e[1], e[2], e[3])
  end
  local maps, del = ext(tr, "MAPS"), {}
  if maps ~= "" then
    local by = {}
    for _, e in ipairs(all(tr)) do by[e.g] = e.i end
    for g, p in maps:gmatch("([^;:]+):(%d+)") do
      local a = by[g]
      if a then
        local R, q = F.owner(tr, a, tonumber(p))
        if R ~= a and (F.cfg(tr, R, q, "plink.active") or 0) == 0 and not r.GetFXEnvelope(tr, R, q, false) then     -- (something else has it by now: it stays)
          del[#del + 1] = { R, q, a, tonumber(p), r.TrackFX_GetParamNormalized(tr, R, q) }
        end
      end
    end
    table.sort(del, function(u, v) return u[2] > v[2] end)       -- (the last one first: the others keep their numbers)
    for _, e in ipairs(del) do
      r.TrackFX_GetNamedConfigParm(tr, e[1], "param." .. e[2] .. ".container_map.delete")
      r.TrackFX_SetParamNormalized(tr, e[3], e[4], e[5])
    end
    ext(tr, "MAPS", "")
  end
  return #l
end
local function step(tr, name, fn)
  H.later(function()
    if not r.ValidatePtr2(0, tr, "MediaTrack*") then return end
    r.Undo_BeginBlock2(0)
    r.PreventUIRefresh(1)
    local ok, e = pcall(fn)
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, "Devices: " .. name, -1)
    if not ok then H.say(tostring(e)) end
    F.scan(tr, true)
  end)
end
local function automated(tr, oa, op) return r.GetFXEnvelope(tr, oa, op, false) ~= nil end
local function put(tr, sc)
  local l, gone = places(tr, sc, SCN.data(tr).out)
  for _, e in ipairs(l) do
    for p = 0, math.min(e.d.n, r.TrackFX_GetNumParams(tr, e.i)) - 1 do
      local v = e.d.v[p]
      if v and math.abs(F.get_norm(tr, e.i, p) - v) > 1e-6 then
        local oa, op = F.owner(tr, e.i, p)
        if not automated(tr, oa, op) then F.set_norm(tr, e.i, p, v) end
      end
    end
  end
  if gone > 0 then H.say(("%d device%s of this scene %s not in the chain any more"):format(gone, gone == 1 and "" or "s", gone == 1 and "is" or "are")) end
end
-- a switch or a list (its choices between A and B are no way from one to the other)
function SCN.is_step(tr, i, p, a, b)
  local ok, stp, _, _, tog = r.TrackFX_GetParameterStepSizes(tr, i, p)
  if ok and tog then return true end
  if ok and stp and stp > 0 then
    local mn, mx = F.range(tr, i, p)
    if (mx - mn) / stp <= 8 then return true end
  end
  local seen, n, words = {}, 0, false
  for k = 0, 16 do
    local ok2, s = r.TrackFX_FormatParamValueNormalized(tr, i, p, a + (b - a) * k / 16, "")
    if not ok2 then return false end
    if not seen[s] then seen[s] = true; n = n + 1 end
    if not s:find("^%s*[-+<>]?%s*[%d.]") and not s:lower():find("inf") then words = true end
  end
  return words and n <= 8
end
function SCN.recall(tr, k)
  local d = SCN.data(tr)
  if not d.sc[k] then return end
  step(tr, "scene " .. k, function()
    letgo(tr)
    ext(tr, "ON", "")
    put(tr, d.sc[k])
  end)
  d.cur = k
  st.want = { r.GetTrackGUID(tr), k }
end
function SCN.on(tr) return ext(tr, "ON") == "1" and SCN.find(tr) ~= nil end
function SCN.morph(tr, on)
  if not on then
    step(tr, "morph off", function() letgo(tr); ext(tr, "ON", "") end)
    return
  end
  local d = SCN.data(tr)
  local A, B = d.sc[d.a], d.sc[d.b]
  if not (A and B) or d.a == d.b then H.say("the morph needs two scenes: A and B"); return end
  step(tr, "morph on", function()
    letgo(tr)
    local li = SCN.find(tr)
    if not li then
      li = M.add_fx(tr, "scenes")
      if not li then H.say("could not add TK Bit Scenes"); return end
      r.TrackFX_SetNamedConfigParm(tr, li, "renamed_name", "Scenes")
    end
    F.scan(tr, true)
    for p = 0, 2 do r.TrackFX_SetParamNormalized(tr, li, p, 0) end
    put(tr, A)
    local byg, bypath = {}, {}
    for _, e in ipairs(B) do byg[e.g] = e; bypath[e.path .. e.name] = e end
    local list, held = {}, 0
    for _, e in ipairs(places(tr, A, d.out)) do
      local o = byg[e.d.g] or bypath[e.d.path .. e.d.name]
      if o then
        for p = 0, math.min(e.d.n, o.n) - 1 do
          local a, b = e.d.v[p], o.v[p]
          if a and b and math.abs(a - b) > 1e-5 then
            local oa, op = F.owner(tr, e.i, p)
            if automated(tr, oa, op) or (F.cfg(tr, oa, op, "mod.active") or 0) ~= 0 then held = held + 1
            else list[#list + 1] = { e.i, p, a, b, e.g } end
          end
        end
      end
    end
    if #list > SCN.MAX then
      table.sort(list, function(u, v) return math.abs(u[3] - u[4]) > math.abs(v[3] - v[4]) end)
      held = held + #list - SCN.MAX
    end
    local maps = {}
    for k = 1, math.min(#list, SCN.MAX) do
      local i, p, a, b, g = table.unpack(list[k])
      local sw = SCN.is_step(tr, i, p, a, b)
      if i >= 0x2000000 then                         -- (in a container: by a parameter of its top container)
        local R, q = F.owner(tr, i, p)
        if R == i then
          R, q = M.map_param(tr, i, p)
          if R then maps[#maps + 1] = g .. ":" .. p; r.TrackFX_SetParamNormalized(tr, R, q, a) end
        end
        i, p = R, q
      end
      if i then
        -- (the baseline in the plug-in's own units, as it says itself now that it stands at A)
        local raw = math.abs(r.TrackFX_GetParamNormalized(tr, i, p) - a) < 1e-4 and r.TrackFX_GetParam(tr, i, p) or nil
        F.set(tr, i, p, "mod.active", 1)
        if raw then F.set(tr, i, p, "mod.baseline", ("%.9g"):format(raw)) else F.base_put(tr, i, p, a) end
        F.set(tr, i, p, "plink.active", 1)
        F.set(tr, i, p, "plink.effect", li)
        F.set(tr, i, p, "plink.param", sw and 2 or 1)
        F.set(tr, i, p, "plink.scale", ("%.7f"):format(b - a))
        F.set(tr, i, p, "plink.offset", 0)
      end
      if not i or F.cfg(tr, i, p, "plink.effect") ~= li then held = held + 1 end      -- (the plug-in lets nothing automate it)
    end
    ext(tr, "MAPS", table.concat(maps, ";"))
    ext(tr, "ON", #list > 0 and "1" or "")
    if #list == 0 then H.say("A and B are the same: nothing to morph") end
    st.held = st.held or {}
    st.held[r.GetTrackGUID(tr)] = held
  end)
end
-- keep the sound of now in slot k: read twice, a moment apart; what moved by itself (a meter) is left out
function SCN.save(tr, k)
  st.pend = { tr = tr, k = k, l = read(tr), t = r.time_precise() }
end
local function save_done()
  local q = st.pend
  if not q or r.time_precise() - q.t < 0.25 then return end
  st.pend = nil
  if not r.ValidatePtr2(0, q.tr, "MediaTrack*") then return end
  local by = {}
  for _, d in ipairs(read(q.tr)) do by[d.g] = d end
  for _, d in ipairs(q.l) do
    local o = by[d.g]
    if o then for p = 0, d.n - 1 do if d.v[p] and o.v[p] and math.abs(d.v[p] - o.v[p]) > 1e-6 then d.v[p] = false end end end
  end
  local d = SCN.data(q.tr)
  step(q.tr, "save scene " .. q.k, function()
    if SCN.on(q.tr) and (d.a == q.k or d.b == q.k) then letgo(q.tr); ext(q.tr, "ON", "") end
    ext(q.tr, q.k, pack(q.l))
  end)
  d.cur = q.k
end
function SCN.clear(tr, k)
  local d = SCN.data(tr)
  step(tr, "clear scene " .. k, function()
    if SCN.on(tr) and (d.a == k or d.b == k) then letgo(tr); ext(tr, "ON", "") end
    ext(tr, k, "")
    ext(tr, "N" .. k, "")
  end)
end
function SCN.choose(tr, which, k)
  local d = SCN.data(tr)
  local a, b = d.a, d.b
  if which == "a" then if k == b then b = a end a = k else if k == a then a = b end b = k end
  if a == d.a and b == d.b then return end
  local on = SCN.on(tr)
  step(tr, "scenes A and B", function() ext(tr, "AB", a .. "," .. b) end)
  if on then H.later(function() SCN.morph(tr, d.sc[a] and d.sc[b] and true or false) end) end
end

-- a device in or out of the scenes (its top-level FX's GUID, or "MODS": all modulators and remotes)
function SCN.leave(tr, g, out)
  local d, on = SCN.data(tr), SCN.on(tr)
  local set, l = {}, {}
  for k in pairs(d.out) do set[k] = true end
  set[g] = out or nil
  for k in pairs(set) do l[#l + 1] = k end
  step(tr, "devices of the scenes", function() ext(tr, "OUT", table.concat(l, ";")) end)
  if on then H.later(function() SCN.morph(tr, true) end) end
end
-- the morph's automation lane: made, shown, hidden, and taken away with its points. REAPER has no call that
-- deletes an envelope without asking, so the JSFX is replaced by a new one that the links go over to
-- first: nothing is heard of it
local function env_of(tr, li) return li and r.GetFXEnvelope(tr, li, 0, false) or nil end
local function env_shown(e) return select(2, r.GetSetEnvelopeInfo_String(e, "VISIBLE", "", false)) ~= "0" end
function SCN.lane_show(tr, on)
  step(tr, on and "morph automation lane" or "hide the morph's lane", function()
    local li = SCN.find(tr)
    local e = li and r.GetFXEnvelope(tr, li, 0, on)
    if e then
      r.GetSetEnvelopeInfo_String(e, "VISIBLE", on and "1" or "0", true)
      if on then r.GetSetEnvelopeInfo_String(e, "ACTIVE", "1", true) end
    end
  end)
  H.later(function() r.TrackList_AdjustWindows(false) end)
end
function SCN.lane_remove(tr)
  step(tr, "remove the morph's automation", function()
    local li, lg = SCN.find(tr)
    if not li then return end
    local keys, mod = { "mod.active", "mod.baseline" }, nil
    for _, k in ipairs(M.SMP_MODKEYS) do keys[#keys + 1] = k end
    if (F.cfg(tr, li, 0, "mod.active") or 0) ~= 0 then       -- (a modulator that moves the morph goes along)
      mod = {}
      for _, k in ipairs(keys) do mod[k] = select(2, r.TrackFX_GetNamedConfigParm(tr, li, "param.0." .. k)) end
    end
    local v = {}
    for p = 0, 2 do v[p] = r.TrackFX_GetParamNormalized(tr, li, p) end
    local ni = M.add_fx(tr, "scenes")
    if not ni then return end
    r.TrackFX_SetNamedConfigParm(tr, ni, "renamed_name", "Scenes")
    for p = 0, 2 do r.TrackFX_SetParamNormalized(tr, ni, p, v[p]) end
    for _, e in ipairs(links(tr, li)) do F.set(tr, e[1], e[2], "plink.effect", ni) end
    if mod then for _, k in ipairs(keys) do if mod[k] ~= "" then F.set(tr, ni, 0, k, mod[k]) end end end
    local snap = M.links_snap(tr)
    r.TrackFX_Delete(tr, F.index(tr, lg))
    M.links_fix(tr, snap)
  end)
  H.later(function() r.TrackList_AdjustWindows(false) end)
end

---------------------------------------------------------------- the pane beside the track strip
function SCN.icon(dl, cx, cy, col)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy - 6, cx - 1, cy - 1, col, 1)
  r.ImGui_DrawList_AddRect(dl, cx + 1, cy - 6, cx + 6, cy - 1, col, 1, 0, 1.2)
  r.ImGui_DrawList_AddRect(dl, cx - 6, cy + 1, cx - 1, cy + 6, col, 1, 0, 1.2)
  r.ImGui_DrawList_AddRectFilled(dl, cx + 1, cy + 1, cx + 6, cy + 6, col, 1)
end
function SCN.toggle()
  st.open = not st.open
  r.SetExtState("TK Bit Devices", "scenes", st.open and "1" or "0", true)
end
function SCN.pane(tr, x, y, h)
  save_done()
  local X = ctx()
  local font, bold = fonts()
  local d, on = SCN.data(tr), SCN.on(tr)
  local wide = d.wide or st.wide
  local dl, w = r.ImGui_GetWindowDrawList(X), wide and 352 or 212
  local li, lg = SCN.find(tr)
  local function text(tx, ty, s, col, b, z) r.ImGui_DrawList_AddTextEx(dl, b and bold or font, z or 11, tx, ty, col, s) end
  r.ImGui_PushID(X, "scenes")
  r.ImGui_DrawList_AddRectFilled(dl, x + 3, y, x + w + 5, y + h, C.dev, 6)
  D.pane(dl, x + 6, y + 27, x + w + 2, y + h - 3)
  text(x + 12, y + 8, "SCENES", C.text, true, 11)
  if D.nbtn(dl, "##scwide", x + 68, y + 6, 30, 17, "4 | 8", wide, C.accent, d.wide and "Eight scenes (it goes back to four once 5 to 8 are empty)" or "Four or eight scenes") and not d.wide then
    st.wide = not st.wide
    r.SetExtState("TK Bit Devices", "scenes_wide", st.wide and "1" or "0", true)
  end
  local nout = 0
  for _ in pairs(d.out) do nout = nout + 1 end
  if D.nbtn(dl, "##scdev", x + w - 76, y + 6, 74, 17, nout > 0 and ("DEVICES -" .. nout) or "DEVICES", nout > 0, C.accent, "Which devices the scenes and the morph change") then r.ImGui_OpenPopup(X, "##scdevs") end
  if r.ImGui_BeginPopup(X, "##scdevs") then
    U.mhead("In the scenes")
    local mods = false
    for i = 0, r.TrackFX_GetCount(tr) - 1 do
      local g, mk = r.TrackFX_GetFXGUID(tr, i), F.mod_kind(tr, i)
      if mk then mods = mods or not WIRING[mk]
      elseif g and r.ImGui_Checkbox(X, F.name(tr, i) .. "##scd" .. i, not d.out[g]) then SCN.leave(tr, g, not d.out[g]) end
    end
    if mods and r.ImGui_Checkbox(X, "Modulators and remotes##scdm", not d.out.MODS) then SCN.leave(tr, "MODS", not d.out.MODS) end
    r.ImGui_EndPopup(X)
  end
  local by = y + h - 64                              -- (the morph's part)
  local cols = wide and 4 or 2
  local cw, ch = (w - 12) / cols, (by - y - 33) / 2
  for k = 1, wide and 8 or 4 do
    r.ImGui_PushID(X, k)
    local cx, cy = x + 9 + ((k - 1) % cols) * cw, y + 31 + ((k - 1) // cols) * ch
    local x1, y1 = cx + cw - 4, cy + ch - 4
    local col, sc = COL[k], d.sc[k]
    local mid = (cy + y1 - 18) / 2
    if not sc then
      local pend = st.pend and st.pend.k == k
      local hit, hov = D.nhit("##sce" .. k, cx, cy, x1 - cx, y1 - cy, "Scene " .. k .. " is empty\nClick: keep the sound of now here (every knob of every device)")
      r.ImGui_DrawList_AddRectFilled(dl, cx, cy, x1, y1, hov and 0x303030FF or 0x1C1C1CFF, 4)
      r.ImGui_DrawList_AddRect(dl, cx, cy, x1, y1, al(col, hov and 0.8 or 0.3), 4, 0, 1)
      text(cx + 8, (cy + y1) / 2 - 8, tostring(k), al(col, 0.7), true, 15)
      text(cx + 26, (cy + y1) / 2 - 6, pend and "..." or "+ save", hov and C.text or C.dim)
      if hit then SCN.save(tr, k) end
    else
      local lit = on and (d.a == k or d.b == k) or not on and d.cur == k
      r.ImGui_DrawList_AddRectFilled(dl, cx, cy, x1, y1, al(col, lit and 0.34 or 0.14), 4)
      local hit, hov = D.nhit("##scr" .. k, cx, cy, x1 - cx - 20, y1 - cy - 20, ("Scene %s\nClick: call it back%s\nDouble-click: name it"):format(d.name[k] and (k .. ": " .. d.name[k]) or k, on and " (the morph goes off)" or ""))
      r.ImGui_DrawList_AddRect(dl, cx, cy, x1, y1, al(col, (lit or hov) and 1 or 0.45), 4, 0, lit and 1.6 or 1)
      text(cx + 8, mid - 9, tostring(k), hov and 0xFFFFFFFF or col, true, 18)
      if hit then SCN.recall(tr, k) end
      local ed = st.edit
      if hov and r.ImGui_IsMouseDoubleClicked(X, 0) then st.edit = { tr = tr, k = k, buf = d.name[k] or "", first = true } end
      if ed and ed.tr == tr and ed.k == k then
        r.ImGui_SetCursorScreenPos(X, cx + 23, mid - 10)
        r.ImGui_SetNextItemWidth(X, x1 - cx - 42)
        if ed.first then r.ImGui_SetKeyboardFocusHere(X) end
        local c2, buf = r.ImGui_InputText(X, "##scne", ed.buf, r.ImGui_InputTextFlags_AutoSelectAll())
        if c2 then ed.buf = buf end
        if not ed.first and not r.ImGui_IsItemActive(X) then
          if not r.ImGui_IsKeyPressed(X, r.ImGui_Key_Escape(), false) then
            local nn = ed.buf:gsub("^%s+", ""):gsub("%s+$", "")
            step(tr, "name scene " .. k, function() ext(tr, "N" .. k, nn) end)
          end
          st.edit = nil
        end
        ed.first = false
      elseif d.name[k] then text(cx + 23, mid - 6, H.fit(d.name[k], x1 - cx - 42), C.text) end
      local h2, o2 = D.nhit("##scx" .. k, x1 - 18, cy + 2, 16, 16, "Clear this scene")
      text(x1 - 13, cy + 3, "x", o2 and C.text or C.dim)
      if h2 then SCN.clear(tr, k) end
      local bw = (x1 - cx - 8) / 4
      if D.nbtn(dl, "##sca" .. k, cx + 3, y1 - 19, bw - 2, 16, "A", d.a == k, COL[k], "Scene A: where the morph starts") then SCN.choose(tr, "a", k) end
      if D.nbtn(dl, "##scb" .. k, cx + 3 + bw, y1 - 19, bw - 2, 16, "B", d.b == k, COL[k], "Scene B: where the morph ends") then SCN.choose(tr, "b", k) end
      if D.nbtn(dl, "##scs" .. k, cx + 3 + 2 * bw, y1 - 19, 2 * bw, 16, st.pend and st.pend.k == k and "..." or "SAVE", false, col, "Keep the sound of now here, over what it had") then SCN.save(tr, k) end
    end
    r.ImGui_PopID(X)
  end
  -- the morph: a bar from A's colour to B's
  local x0, x1, y0, y1 = x + 9, x + w - 3, by + 4, by + 30
  local ca, cb = COL[d.a] or C.dim, COL[d.b] or C.dim
  local m = on and li and r.TrackFX_GetParamNormalized(tr, li, 0) or 0
  r.ImGui_SetCursorScreenPos(X, x0, y0)
  r.ImGui_InvisibleButton(X, "##scmorph", x1 - x0, y1 - y0)
  local hov, act = r.ImGui_IsItemHovered(X), r.ImGui_IsItemActive(X)
  local k = on and 1 or 0.25
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0, y0, x1, y1, al(ca, 0.6 * k), al(cb, 0.6 * k), al(cb, 0.28 * k), al(ca, 0.28 * k))
  text(x0 + 7, y0 + 7, "A", on and 0xFFFFFFFF or C.dim, true, 12)
  text(x1 - 15, y0 + 7, "B", on and 0xFFFFFFFF or C.dim, true, 12)
  if on and li then
    if S.kd then D.kd(tr, li, 0) end
    local modded = (F.cfg(tr, li, 0, "mod.active") or 0) ~= 0
    local base = modded and (F.base_get(tr, li, 0) or m) or m
    if r.ImGui_IsItemActivated(X) then
      st.rt = D.route_hit(tr, li, 0) or S.route ~= nil or S.route_src ~= nil
      st.v = base
    end
    if act then
      if st.rt then base, m = D.drag(tr, li, 0, base, m, modded, "morph")
      else
        local dx = r.ImGui_GetMouseDelta(X)
        local fine = H.mods()
        if r.ImGui_IsItemActivated(X) and not fine then
          st.v = H.clamp((r.ImGui_GetMousePos(X) - x0 - 8) / (x1 - x0 - 16), 0, 1)
          F.set_norm(tr, li, 0, st.v); S.drag = "morph"
        elseif dx ~= 0 then
          st.v = st.v + dx / (x1 - x0 - 16) * (fine and 0.1 or 1)
          F.set_norm(tr, li, 0, H.clamp(st.v, 0, 1)); S.drag = "morph"
        end
      end
    end
    if r.ImGui_IsItemDeactivated(X) and S.drag then
      r.Undo_OnStateChangeEx2(0, "Devices: " .. S.drag, 2, -1)
      S.drag, st.rt = nil, nil
    end
    if r.ImGui_IsItemClicked(X, 1) then r.ImGui_OpenPopup(X, "##scmenu") end
    local px = x0 + 8 + (x1 - x0 - 16) * m
    if modded then
      local lo, hi = D.span(modded, tr, li, 0, base)
      if lo and hi then r.ImGui_DrawList_AddRectFilled(dl, x0 + 8 + (x1 - x0 - 16) * H.clamp(lo, 0, 1), y1 - 3, x0 + 8 + (x1 - x0 - 16) * H.clamp(hi, 0, 1), y1, C.mod) end
    end
    r.ImGui_DrawList_AddRectFilled(dl, px - 3, y0 - 2, px + 3, y1 + 2, (hov or act) and 0xFFFFFFFF or 0xE0E0E0FF, 2)
    if hov or act then r.ImGui_SetTooltip(X, ("Morph %.1f %%\nDrag (Shift: fine). It is a parameter: automate it, or let a modulator move it\nRight-click: menu"):format(m * 100)) end
    if r.ImGui_BeginPopup(X, "##scmenu") then
      U.mhead("Morph")
      M.menu_items(tr, lg, 0, modded)
      r.ImGui_EndPopup(X)
    end
  end
  r.ImGui_DrawList_AddRect(dl, x0, y0, x1, y1, on and 0xFFFFFF50 or 0xFFFFFF20, 2, 0, 1)
  local ready = d.sc[d.a] and d.sc[d.b] and d.a ~= d.b
  if D.nbtn(dl, "##scon", x0, by + 38, 58, 18, "MORPH", on, C.accent, on and "On: the bar goes from A to B\nClick: off, everything stays as it sounds now"
    or ready and "Click: go from A to B with the bar" or "Save two scenes first: A and B") and (on or ready) then SCN.morph(tr, not on) end
  if on and li then
    local env = env_of(tr, li)
    local shown = env and env_shown(env)
    local drawn = env and (r.CountEnvelopePoints(env) > 1 or r.CountAutomationItems(env) > 0)
    if D.nbtn(dl, "##sclane", x0 + 62, by + 38, 44, 18, "LANE", env ~= nil, shown and C.accent or al(C.accent, 0.55), not env and "Click: an automation lane for the morph in the arrange view"
        or not shown and "The morph has automation, its lane is hidden\nClick: show it" or drawn and "Click: hide the lane, or remove the automation" or "Click: take the lane away") then
      if not env or not shown then SCN.lane_show(tr, true)
      elseif drawn then r.ImGui_OpenPopup(X, "##sclanem")
      else SCN.lane_remove(tr) end
    end
    if r.ImGui_BeginPopup(X, "##sclanem") then
      U.mhead("Morph lane")
      if U.mi("Hide the lane (the automation goes on)") then SCN.lane_show(tr, false) end
      if U.mi("Remove the lane and its automation") then SCN.lane_remove(tr) end
      r.ImGui_EndPopup(X)
    end
    local n, held = #(S.routes[lg] or {}), (st.held or {})[r.GetTrackGUID(tr)] or 0
    text(x0 + 112, by + 42, ("%d knob%s"):format(n, n == 1 and "" or "s"), C.label)
    if held > 0 then text(x0 + 162, by + 42, "+" .. held, C.dim) end
    D.nhit("##scn", x0 + 110, by + 38, x1 - x0 - 110, 18, ("%d parameters go from A to B; switches change over halfway"):format(n)
      .. (held > 0 and ("\n%d stay as they are in A: automated or modulated already, not automatable, or over the limit of %d"):format(held, SCN.MAX) or ""))
  else
    text(x0 + 66, by + 42, ready and "off" or "needs scenes A and B", C.dim, false, 10)
  end
  r.ImGui_DrawList_AddRect(dl, x + 3, y, x + w + 5, y + h, C.dev_edge, 6, 0, 1.5)
  r.ImGui_PopID(X)
  return w + 6
end
return SCN
