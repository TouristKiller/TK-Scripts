-- TK Grid: modules of your own. Some modules of a Grid shown as one, with the sockets and knobs you choose on its front.
-- Only the window knows about it: the generator still sees the modules themselves, so nothing about the sound changes.
-- In the patch: p.boxes = { { id, name, knobs = { "flt1.cut" }, ins = { "flt1.in" }, outs = { "env1.out" } } }, and m.box = id
-- of the modules in it. The place of a box is that of the modules in it. While one is open (b.open) what was in the way is
-- pushed aside; that (b.push), and all else that only counts while the window shows it, is taken out by flat().
-- Kept ones are files in Data/TK Theme Bit/modules: { name, mods, cables, box }.
return function(ImGui, ctx, K, Gen, Def, S, E, LIB)
local r = reaper
local W, TITLE, ROW, KH = Def.W, Def.TITLE, Def.ROW, Def.KH
local TXT, DIM, COL = K.TXT, K.DIM, 0xA9B8D8FF
local PADX, PADY, MAXK, FOOT = 14, 38, 12, 24
local BX = { list = {}, many = {}, dir = r.GetResourcePath() .. "/Data/TK Theme Bit/modules/", COL = COL }
local function clone(p) return Gen.decode(Gen.encode(p)) end
local function at(q) return q:match("^(%w+)%.([%w_]+)$") end
local function has(l, x) for i, v in ipairs(l) do if v == x then return i end end end
local function short(k) return k.short or (k[2]:gsub("%s*%b()", "")) end
local function mdef(m) return Gen.mdef(m) end
local function mod(p, id) for _, m in ipairs(p.mods) do if m.id == id then return m end end end
local function knob(m, key) for _, k in ipairs(mdef(m).knobs) do if k[1] == key then return k end end end

-- which box, and what is in it -----------------------------------------------------------------------------------------
function BX.find(id) for _, b in ipairs(S.p and S.p.boxes or {}) do if b.id == id then return b end end end
local function inside(p, b) local t = {} for _, m in ipairs(p.mods) do if m.box == b.id then t[#t + 1] = m end end return t end
-- two of a kind in one box: they get a number
local function number(p, b, m) local n, i = 0, nil for _, o in ipairs(inside(p, b)) do if o.type == m.type then n = n + 1 if o == m then i = n end end end return n > 1 and " " .. i or "" end
-- the closed box a module is in; face(): what you see of a module
function BX.closed(m) if not m.box then return end local b = BX.find(m.box) return b and not b.open and b or nil end
function BX.face(m) return BX.closed(m) or m end
local function place(b) local x, y = 1e9, 1e9 for _, m in ipairs(inside(S.p, b)) do x, y = math.min(x, m.x), math.min(y, m.y) end b.x, b.y, b.type = x - PADX, y - PADY, "box" return b end
-- all there is to see: modules, and the closed boxes
function BX.view()
  local t, seen = {}, {} for _, m in ipairs(S.p.mods) do local b = BX.closed(m) if not b then t[#t + 1] = m elseif not seen[b] then seen[b] = true t[#t + 1] = place(b) end end return t
end
function BX.shift(v, dx, dy, push) for _, m in ipairs(v.type == "box" and inside(S.p, v) or { v }) do m.x, m.y = m.x + dx, m.y + dy
  if push then local q = push[m.id] or { 0, 0 } push[m.id] = { q[1] + dx, q[2] + dy } end end end
-- the frame around an open one
function BX.rect(b, but) local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
  for _, m in ipairs(inside(S.p, b)) do if m ~= but then local d = Def.def(m, S.p) x1, y1, x2, y2 = math.min(x1, m.x), math.min(y1, m.y), math.max(x2, m.x + d.w), math.max(y2, m.y + d.h) end end
  return x1 - PADX, y1 - PADY, x2 + PADX, y2 + PADX end
-- what goes in the project: closed, everything where it is then
function BX.flat(p)
  local n = {} for _, b in ipairs(p.boxes or {}) do for id, q in pairs(b.push or {}) do n[id] = { (n[id] and n[id][1] or 0) + q[1], (n[id] and n[id][2] or 0) + q[2] } end end
  p = clone(p) for _, m in ipairs(p.mods) do local q = n[m.id] if q then m.x, m.y = m.x - q[1], m.y - q[2] end end
  for _, b in ipairs(p.boxes or {}) do b.push, b.open, b.x, b.y, b.type = nil, nil, nil, nil, nil end return p
end

-- sockets and knobs that are still there; a cable that crosses the edge always has its socket
function BX.tidy(p)
  if not p.boxes then for _, m in ipairs(p.mods) do m.box = nil end return end
  local by, M = {}, {} for _, b in ipairs(p.boxes) do by[b.id] = b b.n = 0 end
  for _, m in ipairs(p.mods) do M[m.id] = m if m.box and not by[m.box] then m.box = nil end if m.box then by[m.box].n = by[m.box].n + 1 end end
  local l = {} for _, b in ipairs(p.boxes) do if b.n > 0 then l[#l + 1] = b end b.n = nil
    for _, q in ipairs { "ins", "outs", "knobs" } do local t = {} for _, x in ipairs(b[q] or {}) do local id, n = at(x) local m = id and M[id]
      if m and m.box == b.id and not has(t, x) and (q == "knobs" and Gen.knobof(m, "k_" .. n) or q ~= "knobs" and has(mdef(m)[q], n)) then t[#t + 1] = x end end b[q] = t end end
  for _, c in ipairs(p.cables) do local a, ao, bb, bi = Gen.split(c) local f, t = M[a], M[bb]
    if f and t and f.box ~= t.box then
      if f.box and not has(by[f.box].outs, a .. "." .. ao) then table.insert(by[f.box].outs, a .. "." .. ao) end
      if t.box and not bi:find("^k_") and not has(by[t.box].ins, bb .. "." .. bi) then table.insert(by[t.box].ins, bb .. "." .. bi) end end end
  p.boxes = #l > 0 and l or nil
end

-- how one looks: what grid_def.lua is for a module -----------------------------------------------------------------------
function BX.def(b)
  local d = { box = b, name = b.name, type = "box", ins = {}, outs = {}, knobs = {}, links = {}, w = W, cols = 3, rows = {}, togs = {} } local M = {}
  for _, m in ipairs(inside(S.p, b)) do M[m.id] = m for _, q in ipairs(Gen.links(S.p, m)) do local a = mod(S.p, q.a) if a and a.box ~= b.id then d.links[#d.links + 1] = { q = q, m = m } end end end
  for _, side in ipairs { "ins", "outs" } do local seen = {} for _, x in ipairs(b[side]) do local id, n = at(x) if M[id] then seen[n] = (seen[n] or 0) + 1 d[side][#d[side] + 1] = { m = M[id], n = n, label = n } end end
    -- (two with the same name: the module's name goes with it)
    for _, q in ipairs(d[side]) do if seen[q.n] > 1 then q.label = mdef(q.m).name:lower():sub(1, 9) .. number(S.p, b, q.m) end end end
  for _, x in ipairs(b.knobs) do local id, n = at(x) local k = M[id] and knob(M[id], n) if k then d.knobs[#d.knobs + 1] = { m = M[id], k = k, label = short(k) } end end
  for _, q in ipairs(d.knobs) do for _, o in ipairs(d.knobs) do if o ~= q and o.k[1] == q.k[1] and o.m.type == q.m.type then q.label = short(q.k) .. number(S.p, b, q.m) end end end
  d.body = math.max(math.max(#d.ins, #d.outs) * ROW, 44) d.kt = TITLE + d.body + 6
  d.ft = d.kt + math.ceil(#d.knobs / 3) * KH d.ly = d.ft + FOOT d.h = d.ly + (#d.links > 0 and #d.links * 21 + 5 or 0) d.icons = {}
  for _, m in ipairs(inside(S.p, b)) do if not has(d.icons, m.type) then d.icons[#d.icons + 1] = m.type end end
  return d
end
local function kplace(d, i) return 4 + (d.w - 8) * ((i - 1) % 3 + .5) / 3, d.kt + 18 + math.floor((i - 1) / 3) * KH end
-- the place of a socket, asked for as the module inside knows it
function BX.port(b, m, side, name, c) local d = E.def(b)
  if name:find("^k_") then for i, q in ipairs(d.links) do if q.m == m and (q.q.c == c or not c and q.q.k[1] == name:sub(3)) then return b.x + 10, b.y + d.ly + (i - .5) * 21 end end return end
  for i, q in ipairs(d[side]) do if q.m == m and q.n == name then return b.x + (side == "outs" and d.w - 10 or 10), b.y + TITLE + (i - .5) * ROW end end end
-- what is under the mouse. m = the module inside it is about, so the window handles it as on that module; v = the box
function BX.hot(b, ux, uy) local d = E.def(b)
  if ux <= b.x or ux >= b.x + d.w or uy <= b.y or uy >= b.y + d.h then return end
  for _, side in ipairs { "ins", "outs" } do for i, q in ipairs(d[side]) do if math.abs(uy - b.y - TITLE - (i - .5) * ROW) < ROW / 2 and (side == "ins" and ux < b.x + 40 or side == "outs" and ux > b.x + d.w - 40) then return { side, m = q.m, n = q.n, v = b } end end end
  if uy >= b.y + d.ly then local q = d.links[math.floor((uy - b.y - d.ly) / 21) + 1] if q then return { ux < b.x + 18 and "ins" or ux > b.x + d.w - 20 and "unlink" or "amt", m = q.m, n = "k_" .. q.q.k[1], c = q.q.c, l = q.q, v = b } end end
  if uy >= b.y + d.ft and uy < b.y + d.ft + 21 then return { ux < b.x + d.w / 2 and "boxopen" or "boxedit", m = b, v = b, box = true } end
  for i, q in ipairs(d.knobs) do local kx, ky = kplace(d, i) if math.abs(ux - b.x - kx) < (d.w - 8) / 6 and uy > b.y + ky - 20 and uy < b.y + ky + 34 then return { "knob", m = q.m, k = q.k, v = b, num = uy > b.y + ky + 15 } end end
  return { uy < b.y + TITLE and ux > b.x + d.w - 22 and "boxdel" or "boxbody", m = b, v = b, box = true }
end
function BX.hotframe(ux, uy) for _, b in ipairs(S.p.boxes or {}) do if b.open then local x1, y1, x2, y2 = BX.rect(b)
  if ux > x1 and ux < x2 and uy > y1 and uy < y1 + 24 then place(b) return { ux > x2 - 56 and "boxopen" or ux > x2 - 108 and "boxedit" or "boxbody", m = b, v = b, box = true, frame = true } end end end end
function BX.at(ux, uy, but) for _, b in ipairs(S.p.boxes or {}) do if b.open then local x1, y1, x2, y2 = BX.rect(b, but) if ux > x1 and ux < x2 and uy > y1 and uy < y2 then return b end end end end

-- drawing: g = the window's own way of drawing (text, mid, fits, X, Y, z, plugged, val) ----------------------------------
local function pill(dl, g, x1, y, x2, t, lit) ImGui.DrawList_AddRectFilled(dl, g.X(x1), g.Y(y), g.X(x2), g.Y(y + 18), lit and 0x3A3A3AFF or 0x272727FF, 4 * g.z) g.mid((x1 + x2) / 2, y + 2, lit and TXT or 0xB8B8B8FF, t, 11) end
function BX.draw(dl, b, g, hot, drag)
  local d, X, Y, z = E.def(b), g.X, g.Y, g.z local x, y, w = b.x, b.y, d.w local mine = hot and hot.v == b and hot
  ImGui.DrawList_AddRectFilled(dl, X(x) + 1, Y(y) + 3 * z, X(x + w) + 1, Y(y + d.h) + 4 * z, 0x00000070, 10 * z)
  ImGui.DrawList_AddRectFilled(dl, X(x), Y(y), X(x + w), Y(y + d.h), K.BOX, 9 * z)
  ImGui.DrawList_AddRectFilled(dl, X(x), Y(y), X(x + w), Y(y + TITLE - 4), K.fade(COL, 0x38), 9 * z, ImGui.DrawFlags_RoundCornersTop)
  local lit = S.sel == b.id or BX.many[b.id] ImGui.DrawList_AddRect(dl, X(x), Y(y), X(x + w), Y(y + d.h), K.fade(COL, lit and 0xE0 or 0x50), 9 * z, 0, lit and 1.8 or 1.2)
  g.mid(x + w / 2, y + 4, TXT, g.fits(b.name, w - 34, 15), 15)
  if mine or lit then K.line(dl, { { X(x + w - 15.5), Y(y + 9.5) }, { X(x + w - 8.5), Y(y + 16.5) } }, mine and mine[1] == "boxdel" and TXT or K.OFF, 1.6) K.line(dl, { { X(x + w - 15.5), Y(y + 16.5) }, { X(x + w - 8.5), Y(y + 9.5) } }, mine and mine[1] == "boxdel" and TXT or K.OFF, 1.6) end
  -- its face: what is in it
  local n = math.min(#d.icons, 3) for i = 1, n do K.icon(dl, d.icons[i], X(x + w / 2 + (i - (n + 1) / 2) * 25), Y(y + TITLE + d.body / 2), 8.5 * z, K.COL[d.icons[i]] or DIM, 1.4 * z) end
  for _, side in ipairs { "ins", "outs" } do for i, q in ipairs(d[side]) do local out = side == "outs" local px, py = x + (out and w - 10 or 10), y + TITLE + (i - .5) * ROW local c = g.plugged[q.m.id .. (out and ">" or "<") .. q.n]
    K.port(dl, X(px), Y(py), z, c or K.KIND[q.n] or out and (K.COL[q.m.type] or COL) or 0x8A8A8AFF, c, mine and mine[1] == side and mine.m == q.m and mine.n == q.n, K.BOX)
    g.text(out and px - 9 - K.width(ctx, q.label, 10) or px + 9, py - 6.5, DIM, q.label, 10) end end
  for i, q in ipairs(d.knobs) do local kx, ky = kplace(d, i) local cx, cy, k, m = x + kx, y + ky, q.k, q.m local pv, live = g.val(m, k) local col = K.COL[m.type] or COL
    local on = mine and mine[1] == "knob" and mine.m == m and mine.k == k or drag and drag.k == k and drag.m == m
    local zero = k[4] < 0 and k[5] > 0 and Gen.raw(k, 0) or nil if zero and k[7] == nil then zero = -k[4] / (k[5] - k[4]) end
    K.knob(dl, X(cx), Y(cy), 12.5 * z, z, pv, k[2]:find("Volume", 1, true) and 0 or zero or 0, live, col, (K.DARK[m.type] or {})[k[1]], on)
    if drag and drag[1] == "cable" and drag.from and mine and mine[1] == "knob" and mine.m == m and mine.k == k then ImGui.DrawList_AddCircle(dl, X(cx), Y(cy), 21 * z, drag.col, 28, 2 * z) end
    local j = 0 for _, l in ipairs(Gen.links(S.p, m)) do if l.k == k then j = j + 1 K.reach(dl, X(cx), Y(cy), (17.5 + 2.5 * j) * z, z, pv, g.amt(m, l), g.plugged[l.c] or K.COL[(mod(S.p, l.a) or {}).type] or col) end end
    g.mid(cx, cy + 17, on and TXT or DIM, g.fits(on and g.tell(m, k) or q.label, (w - 8) / 3 + 3, 11), 11) end
  local fy = y + d.ft + 1 pill(dl, g, x + 8, fy, x + w / 2 - 2, "Open", mine and mine[1] == "boxopen") pill(dl, g, x + w / 2 + 2, fy, x + w - 8, "Edit...", mine and mine[1] == "boxedit" or S.bx == b.id)
  for i, l in ipairs(d.links) do local q, m, yy = l.q, l.m, y + d.ly + (i - 1) * 21 local c = g.plugged[q.c] or DIM local on = drag and drag[1] == "amt" and drag.c == q.c or mine and mine.c == q.c and mine[1] == "amt"
    local a, x0, x1 = g.amt(m, q), x + 19, x + w - 20 local rw = (x1 - x0) / 2
    ImGui.DrawList_AddRectFilled(dl, X(x0), Y(yy + 1.5), X(x1), Y(yy + 19), K.WELL, 3 * z)
    ImGui.DrawList_AddRectFilled(dl, X(x0 + rw * math.min(1, 1 + a)), Y(yy + 1.5), X(x0 + rw * math.max(1, 1 + a)), Y(yy + 19), K.fade(c, on and 0x90 or 0x60), 3 * z)
    local pct = ("%+.0f %%"):format(a * 100) local pw = K.width(ctx, pct, 11) g.text(x0 + 4, yy + 3, on and TXT or 0xC0C0C0FF, g.fits(short(q.k), x1 - x0 - pw - 12, 11), 11) g.text(x1 - pw - 4, yy + 3, on and TXT or DIM, pct, 11)
    K.port(dl, X(x + 10), Y(yy + 10.5), z, c, true, mine and mine[1] == "ins" and mine.c == q.c, K.BOX) g.text(x + w - 15, yy + 2, mine and mine[1] == "unlink" and mine.c == q.c and TXT or DIM, "x", 12) end
end
function BX.frames(dl, g, hot)
  for _, b in ipairs(S.p.boxes or {}) do if b.open then local x1, y1, x2, y2 = BX.rect(b) local X, Y, z = g.X, g.Y, g.z local mine = hot and hot.v == b and hot.frame and hot[1]
    ImGui.DrawList_AddRectFilled(dl, X(x1), Y(y1), X(x2), Y(y2), 0x15181EFF, 10 * z) ImGui.DrawList_AddRectFilled(dl, X(x1), Y(y1), X(x2), Y(y1 + 24), K.fade(COL, 0x30), 10 * z, ImGui.DrawFlags_RoundCornersTop)
    ImGui.DrawList_AddRect(dl, X(x1), Y(y1), X(x2), Y(y2), K.fade(COL, (S.sel == b.id or mine) and 0xD0 or 0x70), 10 * z, 0, 1.4)
    g.text(x1 + 12, y1 + 4, TXT, g.fits(b.name, x2 - x1 - 132, 14), 14) pill(dl, g, x2 - 54, y1 + 3, x2 - 6, "Close", mine == "boxopen") pill(dl, g, x2 - 106, y1 + 3, x2 - 58, "Edit...", mine == "boxedit" or S.bx == b.id) end end
end
-- (around the chosen ones)
function BX.marks(dl, g) for _, v in ipairs(BX.view()) do if BX.many[v.id] and v.type ~= "box" then local d = E.def(v) ImGui.DrawList_AddRect(dl, g.X(v.x) - 2, g.Y(v.y) - 2, g.X(v.x + d.w) + 2, g.Y(v.y + d.h) + 2, TXT, 10 * g.z, 0, 1.8) end end
  local q = S.drag if q and q[1] == "band" then local x1, x2, y1, y2 = math.min(q.x, q.x2), math.max(q.x, q.x2), math.min(q.y, q.y2), math.max(q.y, q.y2) ImGui.DrawList_AddRectFilled(dl, g.X(x1), g.Y(y1), g.X(x2), g.Y(y2), K.fade(COL, 0x28)) ImGui.DrawList_AddRect(dl, g.X(x1), g.Y(y1), g.X(x2), g.Y(y2), COL) end end

-- open and closed --------------------------------------------------------------------------------------------------------
function BX.fold(b) for id, q in pairs(b.push or {}) do local m = mod(S.p, id) if m then m.x, m.y = m.x - q[1], m.y - q[2] end end b.open, b.push = nil, nil end
function BX.unfold(b)
  local w, h = E.def(b).w, E.def(b).h place(b) local x, y = b.x, b.y b.open, b.push = true, {} local x1, y1, x2, y2 = BX.rect(b) E.reset()
  local right, below, dx, dy = {}, {}, 0, 0
  for _, v in ipairs(BX.view()) do if v.box ~= b.id then local d = E.def(v)
    if v.x >= x + w - 12 then right[#right + 1] = v if v.y < y2 and v.y + d.h > y1 then dx = math.max(dx, x2 + 24 - v.x) end
    elseif v.y >= y + h - 12 and v.x < x2 and v.x + d.w > x1 then below[#below + 1] = v dy = math.max(dy, y2 + 20 - v.y) end end end
  if dx > 0 then for _, v in ipairs(right) do BX.shift(v, dx, 0, b.push) end end if dy > 0 then for _, v in ipairs(below) do BX.shift(v, 0, dy, b.push) end end E.reset()
end

-- making one -------------------------------------------------------------------------------------------------------------
local function chosen() local t = {} for _, m in ipairs(S.p.mods) do if BX.many[m.id] or m.box and BX.many[m.box] then t[#t + 1] = m end end return t end
function BX.count() local n = 0 for _, v in ipairs(BX.view()) do if BX.many[v.id] then n = n + 1 end end return n end
function BX.clear() BX.many, BX.choosing = {}, nil end
local function name_of(l) for _, t in ipairs { "osc", "wtable", "pluck", "sampler", "grain", "filter", "delay", "reverb" } do for _, m in ipairs(l) do if m.type == t then return "My " .. mdef(m).name:lower() end end end return "My module" end
function BX.pack()
  local p, l = S.p, chosen() if #l < 2 or S.busy then S.msg = #l < 2 and "Choose at least two modules." or "" return end
  for _, b in ipairs(p.boxes or {}) do if b.open then BX.fold(b) end end E.reset()
  local n = 1 while BX.find("box" .. n) do n = n + 1 end local b = { id = "box" .. n, name = name_of(l), knobs = {}, ins = {}, outs = {} } local my = {} for _, m in ipairs(l) do my[m.id] = m end
  -- (knobs of boxes that go into this one stay on its front)
  for _, o in ipairs(p.boxes or {}) do for _, k in ipairs(o.knobs) do if my[(at(k))] and #b.knobs < MAXK then table.insert(b.knobs, k) end end end
  for _, m in ipairs(l) do m.box = b.id end p.boxes = p.boxes or {} table.insert(p.boxes, b)
  -- sockets: what is plugged in from outside, and what still waits for a cable
  local used = {} for _, c in ipairs(p.cables) do local a, ao, q, bi = Gen.split(c) used[a .. ">" .. ao] = true used[q .. "<" .. bi] = true end
  for _, m in ipairs(l) do local i, o = E.thru(m) local other for _, n in ipairs(mdef(m).outs) do other = other or n ~= o and used[m.id .. ">" .. n] end if other and not used[m.id .. ">" .. (o or "")] then i, o = nil, nil end -- (an envelope that only moves a knob)
    if i and not used[m.id .. "<" .. i] then table.insert(b.ins, m.id .. "." .. i) end if o and m.type ~= "modout" and not used[m.id .. ">" .. o] then table.insert(b.outs, m.id .. "." .. o) end end
  if #b.knobs == 0 then
    for _, m in ipairs(l) do if m.type == "macro" then for i = 1, 4 do if used[m.id .. ">m" .. i] then table.insert(b.knobs, m.id .. ".m" .. i) end end end end
    for _, q in ipairs(Def.FIRST) do for _, m in ipairs(l) do if m.type == q[1] and #b.knobs < 6 then for _, k in ipairs(Def.def(m, p).knobs) do if k[1] == q[2] then table.insert(b.knobs, m.id .. "." .. q[2]) end end end end end
    if #b.knobs == 0 then for _, m in ipairs(l) do for _, k in ipairs(Def.def(m, p).knobs) do if #b.knobs < 3 and not k.out then table.insert(b.knobs, m.id .. "." .. k[1]) end end end end
  end
  -- what was to the right of them comes closer, when nothing is in between
  local x1, _, x2 = BX.rect(b) E.reset() BX.tidy(p) local gap, right, still = x2 - x1 - W, {}, {}
  for _, v in ipairs(BX.view()) do if v ~= b then local d = E.def(v) if v.x >= x2 - PADX - 4 then right[#right + 1] = v else still[#still + 1] = v end end end
  for _, v in ipairs(right) do for _, o in ipairs(still) do if o.y < v.y + E.def(v).h + 12 and v.y < o.y + E.def(o).h + 12 then gap = math.min(gap, v.x - o.x - E.def(o).w - 24) end end end
  if gap > 0 then for _, v in ipairs(right) do BX.shift(v, -gap, 0) end end
  BX.clear() S.sel, S.bx, S.tb, S.fit = b.id, b.id, nil, true E.reset() E.commit("pack " .. #l .. " modules")
end
function BX.unpack(b) if S.busy then return end if not b.open then BX.unfold(b) end b.push = nil -- (what was pushed aside stays there)
  for _, m in ipairs(inside(S.p, b)) do m.box = nil end S.bx, S.sel = nil, nil E.commit("unpack " .. b.name) end
function BX.remove(l) -- a list of ids: modules and boxes
  if S.busy then return end local gone = {} for _, m in ipairs(S.p.mods) do if l[m.id] or m.box and l[m.box] then gone[m.id] = true end end if not next(gone) then return end
  for i = #S.p.cables, 1, -1 do local a, _, b = Gen.split(S.p.cables[i]) if gone[a] or gone[b] then table.remove(S.p.cables, i) end end
  for i = #S.p.mods, 1, -1 do if gone[S.p.mods[i].id] then table.remove(S.p.mods, i) end end BX.clear() S.sel, S.bx = nil, nil E.commit("remove modules")
end

-- copies of modules, with their knobs and the cables between them -----------------------------------------------------------
-- what is chosen: several, or the one that was clicked last
function BX.picked() if next(BX.many) then return BX.many end if S.sel and S.p and (BX.find(S.sel) or mod(S.p, S.sel)) then return { [S.sel] = true } end end
-- a loose piece of this Grid. here: it stays in this Grid, so it keeps what comes in from outside, its box and its places in
-- Morph; else the knobs are as they sound now. Out is never in it: a Grid has its own, and a second one only makes it louder.
local function piece(l, here)
  local p, q, my, boxes = E.now(S.p.name), { fmt = 1, mods = {}, cables = {}, boxes = {} }, {}, {} local morph
  for _, m in ipairs(p.mods) do if (l[m.id] or m.box and l[m.box]) and m.type ~= "out" and not (here and m.type == "morph") then my[m.id] = m q.mods[#q.mods + 1] = m morph = morph or m.type == "morph" end end
  for _, b in ipairs(p.boxes or {}) do if l[b.id] then boxes[b.id] = true local d = E.def(place(BX.find(b.id))) b.w, b.h = d.w, d.h q.boxes[#q.boxes + 1] = b end end
  for _, c in ipairs(p.cables) do local a, _, t = Gen.split(c) if my[t] and (my[a] or here and my[t].type ~= "nout") then q.cables[#q.cables + 1] = c end end
  for _, m in ipairs(q.mods) do if not here and not boxes[m.box] then m.box = nil end
    if not here and not morph then m.c = nil for _, k in ipairs(mdef(m).knobs) do local v = E.heard(m.id, k) if v then m.k[k[1]] = v end end end end
  return q
end
-- puts a piece in this Grid under new names; here: as above. Then the copies are chosen, so they can be dragged at once
local function put(q, x, y, here, word)
  local p, ids, new, nbox, out, l = S.p, {}, {}, {}, {}, {} for _, m in ipairs(p.mods) do ids[m.id] = true end
  local had for _, m in ipairs(p.mods) do had = had or m.type == "morph" end local dropped
  for _, m in ipairs(q.mods) do local d = LIB[m.type] and LIB[m.type][m.v] if not d then S.msg = "This copy uses something your TK Grid does not have yet. Update TK Theme Bit." return end
    local only = E.ONLY[m.type] if only and only ~= (p.fx and "fx" or "poly") or m.type == "morph" and had then out[#out + 1] = d.name dropped = dropped or m.type == "morph" else
      local base, n = m.type:sub(1, 3), 1 while ids[base .. n] do n = n + 1 end new[m.id] = base .. n ids[base .. n] = true l[#l + 1] = m end end
  if #l == 0 then S.msg = "Nothing here to copy" .. (#out > 0 and ": " .. table.concat(out, ", ") .. " can not go in this Grid." or ".") return end
  for _, b in ipairs(q.boxes) do local n = 1 while BX.find("box" .. n) do n = n + 1 end nbox[b.id] = "box" .. n
    local o = { id = "box" .. n, name = b.name } for _, s in ipairs { "knobs", "ins", "outs" } do o[s] = {} for _, v in ipairs(b[s] or {}) do local a, k = at(v) if a and new[a] then table.insert(o[s], new[a] .. "." .. k) end end end
    p.boxes = p.boxes or {} table.insert(p.boxes, o) end
  for _, m in ipairs(l) do m.id, m.s, m.x, m.y = new[m.id], nil, math.floor(m.x + x), math.floor(m.y + y) if m.box then m.box = nbox[m.box] or here and m.box or nil end if dropped then m.c = nil end local k = {}
    for key, v in pairs(m.k or {}) do local a, rest = key:match("^(%w+)(%..*>.*)$") if not a then k[key] = v elseif new[a] then k[new[a] .. rest] = v elseif here then k[key] = v end end m.k = k p.mods[#p.mods + 1] = m end
  for _, c in ipairs(q.cables) do local a, ao, t, ti = Gen.split(c) if new[t] and (new[a] or here and mod(p, a)) then p.cables[#p.cables + 1] = (new[a] or a) .. "." .. ao .. ">" .. new[t] .. "." .. ti end end
  local mine = {} for _, id in pairs(nbox) do mine[id] = true end
  BX.clear() S.bx = nil local n, last = 0, nil for _, m in ipairs(l) do local id = mine[m.box] and m.box or m.id if not BX.many[id] then BX.many[id] = true n = n + 1 last = id end end
  if n == 1 then BX.many = {} S.sel = last else S.sel = nil end
  E.reset() E.commit(word) if #out > 0 and S.msg == "" then S.msg = "Left out: " .. table.concat(out, ", ") .. "." end return true
end
-- how far down a piece has to go to lie free, from x, y further
local function clear_of(q, x, y)
  local R, B = {}, {} for _, o in ipairs(q.boxes) do B[o.id] = { 1e9, 1e9, o.w, o.h } R[#R + 1] = B[o.id] end
  for _, m in ipairs(q.mods) do local b = B[m.box] if b then b[1], b[2] = math.min(b[1], m.x - PADX), math.min(b[2], m.y - PADY) else local d = Def.def(m, q) R[#R + 1] = { m.x, m.y, d.w, d.h } end end
  for _ = 1, 60 do local hit for _, v in ipairs(BX.view()) do local d = E.def(v) for _, a in ipairs(R) do if a[1] + x < v.x + d.w + 10 and a[1] + x + a[3] + 10 > v.x and a[2] + y < v.y + d.h + 10 and a[2] + y + a[4] + 10 > v.y then hit = math.max(hit or 0, v.y + d.h + PADY + 6 - a[2] - y) end end end if not hit then break end y = y + hit end
  return x, math.floor(y)
end
function BX.duplicate() local l = BX.picked() if not l or S.busy or not S.fx then return end
  local q = piece(l, true) if #q.mods == 0 then S.msg = "Out and Morph are in a Grid once." return end local x, y = clear_of(q, 0, 0) return put(q, x, y, true, "duplicate " .. (#q.mods == 1 and mdef(q.mods[1]).name or #q.mods .. " modules")) end
-- kept as long as REAPER is open, so it also goes to a Grid in another project tab
function BX.copy() local l = BX.picked() if not l or S.busy or not S.fx then return end
  local q = piece(l) if #q.mods == 0 then S.msg = "Every Grid has its own Out." return end local x, y = 1e9, 1e9 for _, m in ipairs(q.mods) do x, y = math.min(x, m.x), math.min(y, m.y) end for _, m in ipairs(q.mods) do m.x, m.y = m.x - x, m.y - y end
  r.SetExtState("TK Grid", "piece", Gen.encode(q), false) S.msg = (#q.mods == 1 and mdef(q.mods[1]).name or #q.mods .. " modules") .. " copied. Paste puts them in any Grid." return true end
function BX.held() return r.HasExtState("TK Grid", "piece") end
function BX.paste() if S.busy or not S.p or not S.fx or not BX.held() then return end
  local ok, q = pcall(Gen.decode, r.GetExtState("TK Grid", "piece")) if not ok or type(q) ~= "table" or type(q.mods) ~= "table" then return end
  local w, h = 0, 0 for _, m in ipairs(q.mods) do w, h = math.max(w, m.x + W), math.max(h, m.y + 200) end local v = S.view or { w = 600, h = 400 }
  local x, y = clear_of(q, math.floor(v.w / S.z / 2 - S.x - w / 2), math.floor(v.h / S.z / 2 - S.y - h / 2)) return put(q, x, y, false, "paste " .. #q.mods .. (#q.mods == 1 and " module" or " modules")) end

-- in columns, a box as one module (grid_def.lua does it for a Grid without boxes) -------------------------------------------
function BX.arrange()
  local col, n, wide, view, id = {}, {}, {}, BX.view(), {} for _, v in ipairs(view) do id[v.id] = v end
  local from = {} for _, c in ipairs(S.p.cables) do local a, _, b = Gen.split(c) local f, t = BX.face(mod(S.p, a)), BX.face(mod(S.p, b)) if f ~= t then from[t] = from[t] or {} from[t][f] = true end end
  local function go(v, path) if col[v] then return col[v] end if path[v] then return -1 end path[v] = true local c = 0 for f in pairs(from[v] or {}) do c = math.max(c, go(f, path) + 1) end path[v] = nil col[v] = c return c end
  table.sort(view, function(a, b) return a.y ~= b.y and a.y < b.y or a.x < b.x end) local last = 0
  for _, v in ipairs(view) do last = math.max(last, go(v, {})) wide[col[v]] = math.max(wide[col[v]] or 0, E.def(v).w) end
  local x, at_ = 30, {} for c = 0, last do at_[c] = x x = x + (wide[c] or 176) + 40 end
  for _, v in ipairs(view) do local c = col[v] n[c] = n[c] or 30 BX.shift(v, at_[c] - v.x, n[c] - v.y) n[c] = n[c] + E.def(v).h + 24 end E.reset()
end
function BX.fold_all() for _, b in ipairs(S.p.boxes or {}) do if b.open then BX.fold(b) end end E.reset() end

-- the mouse. true: it was for here ------------------------------------------------------------------------------------------
function BX.click(hot, ux, uy, many)
  if hot and not hot.box and hot[1] ~= "title" and hot[1] ~= "body" and not BX.choosing then return false end
  local v = hot and (hot.v or hot.m)
  if BX.choosing or many then
    if v and hot.frame then return false end
    if v then BX.many[v.id] = not BX.many[v.id] or nil else S.drag = { "band", x = ux, y = uy, x2 = ux, y2 = uy, was = many and BX.many or {} } end return true end
  if v and BX.many[v.id] and hot[1] ~= "boxopen" and hot[1] ~= "boxedit" and hot[1] ~= "boxdel" then BX.grab(ux, uy) return true end
  if not hot or not hot.box then if next(BX.many) then BX.clear() end return false end BX.clear()
  local b = hot.m S.sel = b.id
  if hot[1] == "boxedit" then S.bx = S.bx ~= b.id and b.id or nil S.tb = nil
  elseif hot[1] == "boxopen" then if b.open then BX.fold(b) else BX.unfold(b) end E.reset()
  elseif hot[1] == "boxdel" then BX.remove { [b.id] = true }
  else BX.grab(ux, uy, b) end return true
end
function BX.grab(ux, uy, one) local l = {} for _, m in ipairs(S.p.mods) do if one and m.box == one.id or not one and (BX.many[m.id] or m.box and BX.many[m.box]) then l[#l + 1] = { m, m.x - ux, m.y - uy, m.x, m.y } end end S.drag = { "group", l = l } end
function BX.drag(g, ux, uy, held)
  if g[1] == "band" then g.x2, g.y2 = ux, uy local x1, x2, y1, y2 = math.min(g.x, ux), math.max(g.x, ux), math.min(g.y, uy), math.max(g.y, uy) BX.many = {} for k in pairs(g.was) do BX.many[k] = true end
    for _, v in ipairs(BX.view()) do local d = E.def(v) if v.x < x2 and v.x + d.w > x1 and v.y < y2 and v.y + d.h > y1 then BX.many[v.id] = true end end
    if not held then S.drag = nil end return true end
  if g[1] == "group" then local moved for _, q in ipairs(g.l) do q[1].x, q[1].y = math.floor(ux + q[2] + .5), math.floor(uy + q[3] + .5) moved = moved or q[1].x ~= q[4] or q[1].y ~= q[5] end
    if not held then S.drag = nil if moved and not S.busy then E.keep() end end return true end
end

-- your own ones, kept -----------------------------------------------------------------------------------------------------
function BX.read()
  BX.list = {} r.EnumerateFiles(BX.dir, -1)
  for i = 0, 9999 do local f = r.EnumerateFiles(BX.dir, i) if not f then break end local n = f:match("^(.+)%.json$") local h = n and io.open(BX.dir .. f, "rb")
    if h then local t = h:read("a") h:close() local ok, q = pcall(Gen.decode, t) if ok and type(q) == "table" and type(q.mods) == "table" and type(q.cables) == "table" and type(q.box) == "table" and type(q.box.knobs) == "table" and type(q.box.ins) == "table" and type(q.box.outs) == "table" then q.name = n BX.list[#BX.list + 1] = q end end end
  table.sort(BX.list, function(a, b) return a.name:lower() < b.name:lower() end)
end
function BX.kept(name) for _, q in ipairs(BX.list) do if q.name:lower() == name:lower() then return q end end end
function BX.keep(b)
  local name = E.clean(b.name) if name == "" or S.busy or not S.fx then return false end
  local p, my, x, y = E.now(name), {}, 1e9, 1e9 local q = { fmt = 1, name = name, mods = {}, cables = {}, box = nil } local morph
  for _, m in ipairs(p.mods) do if m.box == b.id then my[m.id] = m q.mods[#q.mods + 1] = m x, y = math.min(x, m.x), math.min(y, m.y) morph = morph or m.type == "morph" end end
  for _, o in ipairs(p.boxes or {}) do if o.id == b.id then q.box = { knobs = o.knobs, ins = o.ins, outs = o.outs } end end
  for _, c in ipairs(p.cables) do local a, _, t = Gen.split(c) if my[a] and my[t] then q.cables[#q.cables + 1] = c end end
  for _, m in ipairs(q.mods) do m.x, m.y, m.box = m.x - x, m.y - y, nil if not morph then m.c = nil for _, k in ipairs(mdef(m).knobs) do local v = E.heard(m.id, k) if v then m.k[k[1]] = v end end end
    for k in pairs(m.k) do local a = k:match("^(%w+)%..*>") if a and not my[a] then m.k[k] = nil end end end
  r.RecursiveCreateDirectory(BX.dir, 0) local old = BX.kept(name) local tmp, txt = BX.dir .. "saving.tmp", Gen.encode(q) local f, back = io.open(tmp, "wb"), nil
  if f then f:write(txt) f:close() f = io.open(tmp, "rb") back = f and f:read("a") if f then f:close() end end
  if back ~= txt then os.remove(tmp) S.msg = "Could not keep this module (is the disk full?)." return false end
  if old then os.remove(BX.dir .. old.name .. ".json") end if not os.rename(tmp, BX.dir .. name .. ".json") then S.msg = "Could not keep this module under that name." return false end
  BX.read() BX.gone = nil return true
end
function BX.delete(name)
  local d = r.GetResourcePath() .. "/Data/TK Theme Bit/Deleted/" r.RecursiveCreateDirectory(d, 0) local to = d .. "module " .. os.date("%Y%m%d %H%M%S") .. " " .. name .. ".json"
  if os.rename(BX.dir .. name .. ".json", to) then BX.gone = { name = name, file = to } else S.msg = "Could not delete " .. name .. "." end BX.read()
end
function BX.back() local g = BX.gone if g and not BX.kept(g.name) and os.rename(g.file, BX.dir .. g.name .. ".json") then BX.gone = nil end BX.read() end
-- one of them into this Grid: other names for its modules; near: into that cable
function BX.add(q, x, y, near)
  if S.busy then return end local p, ids, new = S.p, {}, {} for _, m in ipairs(p.mods) do ids[m.id] = true end q = clone(q)
  for _, m in ipairs(q.mods) do local d = LIB[m.type] and LIB[m.type][m.v] if not d then S.msg = "This module uses something your TK Grid does not have yet. Update TK Theme Bit." return end
    local only = E.ONLY[m.type] if only and only ~= (p.fx and "fx" or "poly") then S.msg = d.name .. ", in this module, only works in " .. (only == "fx" and "an effect." or "a synth.") return end
    if m.type == "morph" then for _, o in ipairs(p.mods) do if o.type == "morph" then S.msg = "One Morph in a Grid: it moves all knobs." return end end end
    local base, n = m.type:sub(1, 3), 1 while ids[base .. n] do n = n + 1 end new[m.id] = base .. n ids[base .. n] = true end
  local n = 1 while BX.find("box" .. n) do n = n + 1 end local b = { id = "box" .. n, name = q.name, knobs = {}, ins = {}, outs = {} }
  for _, s in ipairs { "knobs", "ins", "outs" } do for _, v in ipairs(q.box[s]) do local a, k = at(v) if new[a] then table.insert(b[s], new[a] .. "." .. k) end end end
  for _, m in ipairs(q.mods) do m.id, m.box, m.s, m.x, m.y = new[m.id], b.id, nil, math.floor(m.x + x + PADX), math.floor(m.y + y + PADY) local k = {}
    for key, v in pairs(m.k or {}) do local a, rest = key:match("^(%w+)(%..*>.*)$") if a then if new[a] then k[new[a] .. rest] = v end else k[key] = v end end m.k = k p.mods[#p.mods + 1] = m end
  for _, c in ipairs(q.cables) do local a, ao, t, ti = Gen.split(c) p.cables[#p.cables + 1] = new[a] .. "." .. ao .. ">" .. new[t] .. "." .. ti end
  p.boxes = p.boxes or {} table.insert(p.boxes, b)
  if near and b.ins[1] and b.outs[1] then for i, c in ipairs(p.cables) do if c == near then local a, t = c:match("^(.-)>(.*)$") local v = E.amount(c) p.cables[i] = a .. ">" .. b.ins[1] table.insert(p.cables, i + 1, b.outs[1] .. ">" .. t) E.carry(b.outs[1] .. ">" .. t, v) break end end end
  BX.clear() S.sel = b.id E.reset() E.commit("add " .. q.name)
end

-- the list beside the patch: what is on the front ----------------------------------------------------------------------------
function BX.panel(b)
  local key, gap = E.key, E.gap local w = ImGui.GetContentRegionAvail(ctx)
  ImGui.TextColored(ctx, COL, "Your module") ImGui.SameLine(ctx, w - 18) if key("x##box", false, "Close this list") then S.bx = nil end
  if BX.naming ~= b.id then BX.naming, BX.name = b.id, b.name end
  ImGui.SetNextItemWidth(ctx, -1) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x1F1F1FFF) local _, s = ImGui.InputTextWithHint(ctx, "##boxname", "Its name", BX.name) ImGui.PopStyleColor(ctx) BX.name = s
  if ImGui.IsItemDeactivatedAfterEdit(ctx) then local n = E.clean(s) if utf8.len(n) and n ~= "" and utf8.len(n) <= 40 and n ~= b.name then b.name = n E.commit("name " .. n) end BX.name = b.name end
  local old = BX.kept(E.clean(b.name))
  if key(old and "Keep again" or "Keep it", true, old and "The one with this name among your modules is replaced by how it is now.\nGrids that have it already do not change." or "Puts it with the modules above, under My modules, for every Grid") then if BX.keep(b) then BX.said, S.cat, S.find = b.name, "My modules", nil end end
  gap(6) if key(b.open and "Close" or "Open", false, "Shows the modules in it") then if b.open then BX.fold(b) else BX.unfold(b) end E.reset() end
  gap(6) if key("Unpack", false, "Loose modules again") then BX.unpack(b) return end
  if BX.said == b.name and old then ImGui.TextColored(ctx, K.ORANGE, "Kept. It is above, under My modules.") end
  for _, m in ipairs(inside(S.p, b)) do if m.type == "out" then ImGui.TextWrapped(ctx, "Out is in it too. To keep a whole Grid as a preset, use Save in the top row. For a module to use in other Grids: take Out out.") break end end
  ImGui.Separator(ctx) ImGui.TextDisabled(ctx, "Click what you want on the front.")
  if ImGui.BeginChild(ctx, "boxlist", 0, 0) then local change local wide = ImGui.GetContentRegionAvail(ctx) local x0 = ImGui.GetCursorScreenPos(ctx)
    local function chips(list) for i, q in ipairs(list) do local tw = ImGui.CalcTextSize(ctx, q[1]) + 14 if i > 1 then local x = select(1, ImGui.GetItemRectMax(ctx)) if x + 4 + tw < x0 + wide then ImGui.SameLine(ctx, 0, 4) end end
      ImGui.PushStyleColor(ctx, ImGui.Col_Button, q[3] and K.fade(q[4], 0x48) or 0x1C1C1CFF) ImGui.PushStyleColor(ctx, ImGui.Col_Text, q[3] and 0xFFFFFFFF or 0x9A9A9AFF) if ImGui.Button(ctx, q[1] .. "##" .. q[2], tw, 21) then change = q end ImGui.PopStyleColor(ctx, 2)
      if ImGui.IsItemHovered(ctx) then ImGui.SetTooltip(ctx, q[5]) end end end
    for _, m in ipairs(inside(S.p, b)) do local d, col = Def.def(m, S.p), K.COL[m.type] or COL
      ImGui.Dummy(ctx, 1, 3) local x, y = ImGui.GetCursorScreenPos(ctx) K.icon(ImGui.GetWindowDrawList(ctx), m.type, x + 9, y + 9, 7, col, 1.4) ImGui.SetCursorScreenPos(ctx, x + 24, y) ImGui.TextColored(ctx, col, d.name .. number(S.p, b, m))
      if #inside(S.p, b) > 1 then ImGui.SameLine(ctx, wide - 54) if key("Take out##" .. m.id, false, "This module goes out of the box; its cables stay") then change = { out = m } end end
      local l = {} for _, k in ipairs(d.knobs) do if not k.out then local id = m.id .. "." .. k[1] l[#l + 1] = { short(k), "k" .. id, has(b.knobs, id) and true, col, k[2], "knobs", id } end end chips(l)
      l = {} for _, side in ipairs { "ins", "outs" } do for _, n in ipairs(d[side]) do if m.type ~= "modout" or side == "ins" then local id, on = m.id .. "." .. n, nil on = has(b[side], id) local fix for _, c in ipairs(S.p.cables) do local f, fo, t, ti = Gen.split(c) if side == "ins" and t .. "." .. ti == id and mod(S.p, f).box ~= b.id or side == "outs" and f .. "." .. fo == id and mod(S.p, t).box ~= b.id then fix = true end end
        l[#l + 1] = { (side == "ins" and "> " or "") .. n .. (side == "outs" and " >" or ""), side .. id, on and true, K.BLUE, (side == "ins" and "Input " or "Output ") .. n .. (fix and ": has a cable, so it stays" or ""), side, id, fix = fix } end end end if #l > 0 then chips(l) end
    end
    if change and not S.busy then
      if change.out then BX.fold_all() local m = change.out local d = E.def(place(b)) m.box = nil m.x, m.y = b.x, b.y - Def.def(m, S.p).h - 20 E.commit("take out of box")
      elseif not change.fix then local l = b[change[6]] local i = has(l, change[7]) if i then table.remove(l, i) elseif change[6] == "knobs" and #l >= MAXK then S.msg = "At most " .. MAXK .. " knobs on the front." change = nil else l[#l + 1] = change[7] end if change then E.commit("front of " .. b.name) end end end
    ImGui.EndChild(ctx) end
end

-- the line under the top row while you choose, and the kept ones in the shelf ---------------------------------------------------
function BX.bar()
  if not S.p or not BX.choosing and not next(BX.many) then return end local key, gap = E.key, E.gap local n = BX.count()
  ImGui.AlignTextToFramePadding(ctx) if n == 0 then ImGui.TextDisabled(ctx, "Drag around the modules you want together, or click them one by one.") else ImGui.TextColored(ctx, COL, n == 1 and "1 chosen" or n .. " chosen") end gap(10)
  if #chosen() > 1 then if key("Make it one module", true, "These modules become one, with the knobs you choose on its front") then BX.pack() return end gap(4) end
  if n > 0 then if key("Duplicate##many", false, "A copy of these, with the same knobs and the same cables coming in (Ctrl+D)") then BX.duplicate() return end gap(4)
    if key("Copy##many", false, "Copies these, to paste them in this Grid or in another one (Ctrl+C)") then BX.copy() end gap(4) end
  if n > 0 then if key("Remove##many", false, "Takes them out of this Grid (Ctrl+Z brings them back)") then BX.remove(BX.many) return end gap(4) end
  if key("Cancel##many") then BX.clear() end
end
function BX.shelf(dl, x, find, put)
  local all = true for _, q in ipairs(BX.list) do if not find or q.name:lower():find(find, 1, true) then all = false
    local cw = math.max(64, math.min(130, K.width(ctx, q.name, 12)) + 12) ImGui.SetCursorPos(ctx, x, 4) ImGui.SetNextItemAllowOverlap(ctx) local hit = ImGui.InvisibleButton(ctx, "own" .. q.name, cw, 84) local over = ImGui.IsItemHovered(ctx) local x0, y0 = ImGui.GetItemRectMin(ctx) local mx = x0 + cw / 2
    local px, py = ImGui.GetMousePos(ctx) local onx = over and px > mx + 12 and py < y0 + 18
    if hit and not S.drag then if onx then BX.delete(q.name) else put(q) end end
    if ImGui.IsItemActive(ctx) and ImGui.IsMouseDragging(ctx, 0, 6) and not S.drag then S.drag = { "own", q = q } end
    if over and not S.drag then ImGui.SetTooltip(ctx, onx and "Delete this module of yours. Grids that have it keep it." or q.name .. ": " .. #q.mods .. " modules in one\n\nClick: add. Drag: put it down, or into a cable.") end
    ImGui.DrawList_AddRectFilled(dl, mx - 24, y0 + 6, mx + 24, y0 + 54, over and 0x303030FF or K.TILE, 7) ImGui.DrawList_AddRect(dl, mx - 24, y0 + 6, mx + 24, y0 + 54, K.fade(COL, 0x60), 7)
    local seen, n = {}, 0 for _, m in ipairs(q.mods) do if not seen[m.type] and n < 4 then seen[m.type] = true K.icon(dl, m.type, mx - 10 + n % 2 * 20, y0 + 21 + n // 2 * 18, 6.5, K.COL[m.type] or COL, 1.2) n = n + 1 end end
    if over then local c = onx and TXT or DIM K.line(dl, { { mx + 14.5, y0 + 9.5 }, { mx + 20.5, y0 + 15.5 } }, c, 1.5) K.line(dl, { { mx + 14.5, y0 + 15.5 }, { mx + 20.5, y0 + 9.5 } }, c, 1.5) end
    local t = q.name while K.width(ctx, t, 12) > cw - 8 and #t > 3 do t = t:sub(1, (utf8.offset(t, -1) or #t) - 1) end K.mid(ctx, dl, mx, y0 + 62, over and TXT or 0xC4C4C4FF, t, 12) x = x + cw end end
  return x, all
end
-- a free place near here
function BX.free(x, y) local w, h = W, 220 for _ = 1, 40 do local hit for _, v in ipairs(BX.view()) do local d = E.def(v) if x < v.x + d.w + 12 and x + w + 12 > v.x and y < v.y + d.h + 12 and y + h + 12 > v.y then hit = v.y + d.h + 14 end end if not hit then break end y = hit end return x, math.floor(y) end
function BX.finds(find) for _, q in ipairs(BX.list) do if q.name:lower():find(find, 1, true) then return true end end end
BX.read()
return BX
end
