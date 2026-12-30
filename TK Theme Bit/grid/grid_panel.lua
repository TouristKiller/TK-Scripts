-- TK Grid in TK Bit's Devices panel: the name, the knobs you want first (macros), the patch as a small drawing, and the
-- knobs of the module you click in it. Changing the patch is done in the Grid's own window; one key goes there.
-- The Devices panel loads this file and gives its own drawing and knobs along (init), so modulation, learning, undo and
-- the menus are the panel's and work here as everywhere else in it.
local r = reaper
local P = { cache = {}, sel = {}, page = {}, W = 616 }
local M, F, S, H, U, D, C, getctx, fonts, dir
local Gen, Link, Def, K, KF
function P.init(e) M, F, S, H, U, D, C, getctx, fonts, dir = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.ctx, e.fonts, e.dir end

-- its other files are only read once there is a Grid to show
local LIB
local function load_files()
  if Gen ~= nil then return Gen end
  local ok, err = pcall(function()
    LIB = dofile(dir .. "/grid/grid_modules.lua")
    local g = dofile(dir .. "/grid/grid_gen.lua")(LIB)
    Link = dofile(dir .. "/grid/grid_link.lua")(g, true)
    Gen = g
  end)
  if not ok then Gen = false P.err = err end
  return Gen
end
-- the drawing functions ask for an ImGui: here that is the panel's own (looked up every time, as a skin may stand before it)
local IG = setmetatable({}, { __index = function(_, k) return r["ImGui_" .. k] end })
local function look()
  local f, b = fonts()
  if K and KF == f then return end
  K, KF = dofile(dir .. "/grid/grid_look.lua")(IG, f, b), f
  K.vowels = LIB.vowels K.bodies = LIB.bodies
  Def = dofile(dir .. "/grid/grid_def.lua")(Gen, K)
end

---------------------------------------------------------------- which patch
local function ident(tr, i)
  local ok, n = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
  n = ok and n:gsub("\\", "/") or ""
  local h = n:match("TK Grid/(grid_%x+)%.jsfx") or n:match("TK Grid Proof/(grid_%x+)%.jsfx")
  if h then return h end
  -- its file is not on this computer: only the name is left (the project still has the patch)
  if r.TrackFX_GetNumParams(tr, i) <= 3 then
    local _, s = r.TrackFX_GetFXName(tr, i, "")
    return s:find("TK Grid: ", 1, true) and "missing" or nil, true
  end
end
local function main_knobs(p)
  local out, by = {}, {}
  local function put(m, key, moves)
    for _, k in ipairs(Def.def(m, p).knobs) do
      if k[1] == key and m.s and m.s[key] then out[#out + 1] = { m = m, k = k, moves = moves } end
    end
  end
  for _, m in ipairs(p.mods) do
    by[m.type] = by[m.type] or m
    if m.type == "macro" then
      for n = 1, 4 do
        local t = {}
        for _, c in ipairs(p.cables) do
          local a, ao, b, bi = Gen.split(c)
          if a == m.id and ao == "m" .. n then t[#t + 1] = { b, bi } end
        end
        if #t > 0 then put(m, "m" .. n, t) end
      end
    end
  end
  for _, q in ipairs(Def.FIRST) do if by[q[1]] then put(by[q[1]], q[2]) end end
  return out
end
local function clean(k) return (k[2]:gsub("%s*%b()", "")) end
local function read(c, tr, i, h)
  local p = Link.patch(tr, i)
  c.id, c.p = h, nil
  if not p then return end
  look()
  Gen.slots(p)
  local bare = false
  for _, m in ipairs(p.mods) do bare = bare or not m.x end
  if bare then Def.arrange(p) end
  Def.places(tr, h, p)
  c.at = select(2, r.GetSetMediaTrackInfo_String(tr, Def.KEY, "", false))
  c.p, c.by, c.d = p, {}, {}
  local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
  for _, m in ipairs(p.mods) do
    local d = Def.def(m, p)
    c.by[m.id], c.d[m.id] = m, d
    x1, y1, x2, y2 = math.min(x1, m.x), math.min(y1, m.y), math.max(x2, m.x + d.w), math.max(y2, m.y + d.h)
  end
  c.x1, c.y1, c.x2, c.y2 = x1, y1, x2, y2
  c.main = main_knobs(p)
  c.name = (p.name or "") ~= "" and p.name ~= "Empty" and p.name or (p.fx and "FX Grid" or "Poly Grid")
  c.kind = p.fx and "FX Grid" or ("Poly Grid, %d voice%s"):format(p.poly or 8, p.poly == 1 and "" or "s")
end
function P.get(tr, i, guid)
  local c, now = P.cache[guid], r.time_precise()
  if c == false then return false end
  if c and now - c.t < 0.3 then return c.p and c or false end
  local h, bare = ident(tr, i)
  if not h then
    if not c then P.cache[guid] = bare and { t = now } or false return false end      -- (a Grid that is just being changed: as it was)
    c.t = now
    return c.p and c or false
  end
  if not load_files() then P.cache[guid] = false return false end
  Link.follow()
  c = c or {}
  c.gp, c.map = true, { kind = "grid" }
  P.cache[guid], c.t = c, now
  -- another file: another patch. The same one with modules moved in the window: only the drawing
  if c.id ~= h or c.p and select(2, r.GetSetMediaTrackInfo_String(tr, Def.KEY, "", false)) ~= c.at then
    local ok, e = pcall(read, c, tr, i, h)
    if not ok then c.p, P.err = nil, e end
    if not c.p then c.id, c.t = nil, now + 0.7 end           -- (not read: tried again in a second)
  end
  return c.p and c or false
end
function P.width() return P.W end

---------------------------------------------------------------- the Grid's window
local cmd, looked
local FILE = "TK_Theme_Bit_Grid.lua"
local function find()                          -- (the action, when REAPER has it already)
  if cmd or looked then return cmd end
  looked = true
  local h = io.open(r.GetResourcePath() .. "/reaper-kb.ini", "rb")
  if h then
    for l in h:lines() do
      local id = l:match("^SCR %d+ %d+ (%S+) ")
      if id and l:find(FILE, 1, true) then
        local n = r.NamedCommandLookup("_" .. id)
        if n ~= 0 then cmd = n break end
      end
    end
    h:close()
  end
  return cmd
end
local function command()
  if find() then return cmd end
  local path = dir .. "/" .. FILE
  if r.GetOS():find("Win") then path = path:gsub("/", "\\") end   -- (as REAPER writes it, so it is the same action)
  if r.file_exists(path) then
    local n = r.AddRemoveReaScript(true, 0, path, true)
    if n and n > 0 then cmd = n end
  end
  return cmd
end
-- the window on this Grid, and on a module of it. An open window is not run again: the action would close it
function P.open(tr, guid, id)
  r.SetExtState("TK Grid", "goto", ("%s|%s|%s|%.3f"):format(r.GetTrackGUID(tr), guid, id or "", r.time_precise()), false)
  local n = command()
  if n and r.GetToggleCommandState(n) ~= 1 then r.Main_OnCommand(n, 0) end
end
-- the window alone: open, or closed again
function P.is_open() local n = find() return n and r.GetToggleCommandState(n) == 1 or false end
function P.toggle()
  local n = command()
  if n then r.Main_OnCommand(n, 0) else H.say("could not find " .. FILE) end
end
-- a new Grid on the track at pos, as New Poly Grid / New FX Grid in the Grid's own menu, and its window on it.
-- Not inside a container: the Grid's window only knows the track's own plug-ins
function P.new(tr, pos, fx)
  if S.add_in then H.say("a Grid goes on the track itself, not in a container") return end
  local name = fx and "FX Grid" or "Poly Grid"
  if not load_files() then H.say("could not read TK Grid: " .. tostring(P.err)) return end
  local ok, file = pcall(function()
    local p = dofile(dir .. (fx and "/grid/grid_fx_patches.lua" or "/grid/grid_poly_patches.lua"))[1]
    return (Link.install(Gen.cure(Gen.decode(Gen.encode(p)))))
  end)
  if not ok then H.say("could not make a Grid: " .. tostring(file)) return end
  local snap = M.links_snap(tr)
  r.Undo_BeginBlock2(0)
  local fi = r.TrackFX_AddByName(tr, "JS:" .. file, false, -1000 - pos)
  if fi >= 0 then
    M.links_fix(tr, snap)
    r.TrackFX_Show(tr, fi, 2)
    S.guid = r.TrackFX_GetFXGUID(tr, fi)
  else H.say("could not add " .. name) end
  r.Undo_EndBlock2(0, "Devices: add " .. name, -1)
  F.scan(tr, true)
  if fi >= 0 then P.open(tr, S.guid) end
end

---------------------------------------------------------------- drawing
local function knob(c, tr, i, m, k, cx, cy, wide, name, moves)
  local ctx, dl = getctx(), c.dl
  local p = m.s[k[1]] - 1
  local g = c.guid
  local col = K.COL[m.type] or C.accent
  local _, lo, hi = r.TrackFX_GetParam(tr, i, p)
  local span = hi - lo
  if span == 0 then return end
  local reset = (Gen.raw(k, k[3]) - lo) / span
  if lo < 0 and hi > 0 then local v = Gen.raw(k, k[3]) reset = v < 0 and 0.5 * (v - lo) / -lo or 0.5 + 0.5 * v / hi end   -- (REAPER has 0 in the middle)
  local dark = K.DARK[m.type] and K.DARK[m.type][k[1]]
  local label = name or m.type ~= "macro" and k.short or clean(k)
  D.bwknob(tr, i, p, "##gp" .. (moves == nil and "s" or "m") .. p, dl, cx, cy, 10, dark and "dark" or "light", label:lower(), function()
    local v = r.TrackFX_GetParam(tr, i, p)
    local s = c.d[m.id].name .. ": " .. k[2] .. "  " .. Def.show(k, Gen.val(k, v))
    if moves then
      local t = {}
      for _, q in ipairs(moves) do
        local n, what = c.by[q[1]], q[2]
        for _, kk in ipairs(n and Gen.mdef(n).knobs or {}) do if "k_" .. kk[1] == q[2] then what = clean(kk) end end
        t[#t + 1] = (n and c.d[n.id].name or q[1]) .. " " .. what
      end
      s = s .. "\nMoves " .. table.concat(t, ", ")
    end
    return s
  end, reset, k[4] < 0 and k[4] == -k[5], col)
  local mod = (S.mods[g] or {})[p]
  r.ImGui_PushFont(ctx, (fonts()), 12)
  label = H.fit(label, wide - 5)
  r.ImGui_PopFont(ctx)
  D.bwlabel(dl, cx, cy + 16, label, mod and C.mod or 0xB4B4B4FF)
end
-- pages of knobs, with dots to go through them
local function knobs(c, tr, i, id, list, x, y, w, h, cols, f)
  local rows = math.max(1, math.floor(h / 48))
  local per, n = rows * cols, #list
  local pages = math.max(1, math.ceil(n / per))
  local key = c.guid .. id
  local pg = math.min(P.page[key] or 1, pages)
  local rh = math.min(56, h / rows)
  local kw = w / cols
  for j = (pg - 1) * per + 1, math.min(n, pg * per) do
    local q = (j - 1) % per
    f(list[j], x + (q % cols + 0.5) * kw, y + q // cols * rh + 17, kw)
  end
  return pages, pg, key
end
local function dots(c, x1, y, pages, pg, key)
  if pages < 2 then return end
  for q = 1, pages do
    local x = x1 - (pages - q) * 13 - 8
    local hit, hov = D.nhit("##gpg" .. key .. q, x - 6, y - 7, 13, 14, "More knobs: page " .. q .. " of " .. pages)
    r.ImGui_DrawList_AddCircleFilled(c.dl, x, y, q == pg and 3.4 or 2.8, q == pg and C.text or hov and C.icon or 0x5A5A5AFF, 12)
    if hit then P.page[key] = q end
  end
end
local NW, NWF = {}, nil
local function name_width(ctx, s)
  local f = fonts()
  if NWF ~= f then NW, NWF = {}, f end
  if not NW[s] then
    r.ImGui_PushFont(ctx, f, 9)
    NW[s] = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_PopFont(ctx)
  end
  return NW[s]
end
local function drawing(c, tr, x, y, w, h, sel, top)
  local ctx, dl = getctx(), c.dl
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, 0x0A0A0AFF, 4)
  local z = math.min((w - 16) / (c.x2 - c.x1), (h - 16) / (c.y2 - c.y1), 0.42)
  -- (a long patch is low: made higher than it is, up to twice, so its modules stay large enough to see and to hit)
  local v = math.min((h - 16) / (c.y2 - c.y1), z * 2)
  local ox, oy = x + w / 2 - (c.x1 + c.x2) / 2 * z, y + h / 2 - (c.y1 + c.y2) / 2 * v
  r.ImGui_DrawList_PushClipRect(dl, x, y, x + w, y + h, true)
  local function sock(m, list, name, right)
    local d, n = c.d[m.id], 1
    for q, s in ipairs(list) do if s == name then n = q end end
    return ox + (m.x + (right and d.w or 0)) * z, oy + (m.y + math.min(45 + (n - 1) * Def.ROW, d.h - 6)) * v
  end
  for _, s in ipairs(c.p.cables) do
    local a, ao, b, bi = Gen.split(s)
    local m, n = c.by[a], c.by[b]
    if m and n then
      local xa, ya = sock(m, c.d[a].outs, ao, true)
      local xb, yb = sock(n, c.d[b].ins, bi)
      if bi:sub(1, 2) == "k_" then yb = oy + (n.y + c.d[b].h - 10) * v end
      local bend = math.max(8, math.abs(xb - xa) * 0.45)
      local lit = a == sel or b == sel
      r.ImGui_DrawList_AddBezierCubic(dl, xa, ya, xa + bend, ya, xb - bend, yb, xb, yb, K.fade(K.COL[m.type] or C.icon, lit and 0xFF or 0x78), lit and 1.6 or 1.1, 14)
    end
  end
  for _, m in ipairs(c.p.mods) do
    local d, col = c.d[m.id], K.COL[m.type] or C.icon
    local a, b = ox + m.x * z, oy + m.y * v
    local e, f = a + d.w * z, b + d.h * v
    local hit, hov = D.nhit("##gpm" .. m.id, a, b, e - a, f - b, d.name .. "\nClick: its knobs" .. (top and ". Double-click: go to it in the Grid" or ""))
    local on = m.id == sel
    r.ImGui_DrawList_AddRectFilled(dl, a, b, e, f, 0x1C1C1CFF, 3)
    r.ImGui_DrawList_AddRectFilled(dl, a, b, e, f, K.fade(col, on and 0x70 or hov and 0x50 or 0x2C), 3)
    r.ImGui_DrawList_AddRect(dl, a, b, e, f, on and 0xFFFFFFFF or K.fade(col, hov and 0xFF or 0x90), 3, 0, on and 1.5 or 1)
    local s = math.min(e - a, f - b) * 0.27
    local ic = math.min(s, 9)
    local tw = name_width(ctx, d.name)
    local named = tw <= e - a - 4 and f - b >= ic * 2 + 18
    if named then r.ImGui_DrawList_AddTextEx(dl, (fonts()), 9, (a + e - tw) / 2, f - 12, on and 0xFFFFFFFF or 0xC8C8C8FF, d.name) end
    if s > 2.2 then K.icon(dl, m.type, (a + e) / 2, (b + f - (named and 8 or 0)) / 2, ic, on and 0xFFFFFFFF or col, s > 5 and 1.5 or 1) end
    if hit then P.sel[c.guid] = m.id end
    if hov and top and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      local id = m.id
      H.later(function() P.open(tr, c.guid, id) end)
    end
  end
  r.ImGui_DrawList_PopClipRect(dl)
end
-- which module is open: the one clicked, else the one the sound is shaped with
local function chosen(c)
  local s = P.sel[c.guid]
  if s and c.by[s] then return c.by[s] end
  for _, t in ipairs { "filter", "formant", "fold", "wtable", "pluck", "comb", "reson", "osc", "reverb", "delay" } do
    for _, m in ipairs(c.p.mods) do if m.type == t then return m end end
  end
  return c.p.mods[1]
end
function P.draw(c, tr, i, guid, x, y, w, h, dl)
  look()
  local ctx = getctx()
  local f, fb = fonts()
  c.dl, c.guid = dl, guid
  local top = i < 0x1000000                          -- (the window knows the Grids of the track itself, not those in a container)
  local function text(tx, ty, s, col, bold, size) r.ImGui_DrawList_AddTextEx(dl, bold and fb or f, size or 11, tx, ty, col, s) end
  D.pane(dl, x + 2, y + 3, x + w - 2, y + h - 3)
  -- the bar: name, kind, the window, the list
  text(x + 12, y + 9, c.name, C.text, true, 13)
  r.ImGui_PushFont(ctx, fb, 13)
  local nw = r.ImGui_CalcTextSize(ctx, c.name)
  r.ImGui_PopFont(ctx)
  if c.kind ~= c.name then text(x + 22 + nw, y + 10.5, c.kind, C.dim) end
  if top then
    local kx, kw = x + w - 106, 76
    local hit, hov = D.nhit("##gpopen", kx, y + 7, kw, 18, "Open this Grid in its window, to change modules and cables")
    r.ImGui_DrawList_AddRectFilled(dl, kx, y + 7, kx + kw, y + 25, hov and 0x3A3A3AFF or 0x2A2A2AFF, 4)
    text(kx + 9, y + 10, "Open Grid", hov and C.text or C.label, false, 12)
    if hit then H.later(function() P.open(tr, guid) end) end
  end
  local lx = x + w - 25
  local hit, hov = D.nhit("##gplist", lx, y + 8, 18, 16, "Show the parameter list")
  for k = 0, 2 do r.ImGui_DrawList_AddLine(dl, lx + 4, y + 11.5 + k * 4, lx + 14, y + 11.5 + k * 4, hov and C.text or 0x7A7A7AFF, 1.3) end
  if hit then S.smplist[guid] = true end
  if (c.pn or 0) < 60 then c.pn = r.TrackFX_GetNumParams(tr, i) end
  if c.id == "missing" or c.pn < 60 then             -- (its file is not on this computer)
    text(x + 12, y + 40, "This Grid's plug-in is not on this computer yet." .. (top and " Open Grid makes it again from the project." or ""), C.dim, false, 12)
    return
  end
  local y0, y1 = y + 32, y + h - 9
  local a, b = x + 8, x + 122                        -- (three parts: the first knobs, the drawing, the module)
  local e = x + w - 214
  text(a + 4, y0, c.main[1] and c.main[1].moves and "Macros" or "Main knobs", C.dim)
  local pages, pg, key = knobs(c, tr, i, "main", c.main, a, y0 + 18, b - a - 4, y1 - y0 - 18, 2, function(q, cx, cy, kw)
    knob(c, tr, i, q.m, q.k, cx, cy, kw, q.k[1] == "mix" and c.d[q.m.id].name or clean(q.k), q.moves or false)
  end)
  dots(c, b - 6, y0 + 7, pages, pg, key)
  local m = chosen(c)
  drawing(c, tr, b, y0, e - b - 8, y1 - y0, m.id, top)
  local d = c.d[m.id]
  text(e + 4, y0 - 1, d.name, K.COL[m.type] or C.text, true, 12)
  local st = {}
  for _, q in ipairs(d.rows) do
    local v = d.set[q[1]]
    if q[1] == "uni" then v = v ~= "1" and v .. " copies" or nil end
    if v and type(v) == "string" and #v < 12 then st[#st + 1] = v end
  end
  if d.tab and d.set.table then st = { (d.set.table:match("[^/\\]+$") or d.set.table):gsub("%.%w+$", "") .. "", d.set.warp ~= "off" and d.set.warp or nil } end
  if d.side then                                     -- (who it listens to)
    local l = Link.sources(tr)
    st = { l[1] and "hears " .. Link.called(l[1].tr) .. (l[2] and " + " .. #l - 1 or "") or "no track yet: choose one in the Grid" }
  end
  if d.cloud then st = { d.set.file ~= "" and (d.set.file:match("[^/\\]+$") or d.set.file) or d.set.sound, d.set.shape } end
  if d.scale and m.s then                            -- (its key)
    local function at(k) return math.floor(r.TrackFX_GetParam(tr, i, m.s[k] - 1) + 0.5) end
    local sc = Gen.scale(at "root", at "mask")
    st = { Gen.NOTES[at "root" + 1] .. " " .. (sc and Gen.SCALES[sc][2]:lower() or "own tones") }
  end
  r.ImGui_PushFont(ctx, fb, 12)
  local tw = r.ImGui_CalcTextSize(ctx, d.name)
  r.ImGui_PopFont(ctx)
  r.ImGui_PushFont(ctx, f, 11)
  local s = H.fit(table.concat(st, "  "), 206 - tw - 50)
  r.ImGui_PopFont(ctx)
  text(e + 12 + tw, y0, s, C.dim)
  if #d.knobs == 0 then text(e + 4, y0 + 24, "Nothing to turn here.", C.dim) end
  if d.bars or d.pts then text(e + 4, y1 - 9, (d.bars and "Its steps" or "Its points") .. " are drawn in the Grid.", C.dim) end
  local low = (d.bars or d.pts) and 12 or 0
  pages, pg, key = knobs(c, tr, i, m.id, d.knobs, e, y0 + 18, 206, y1 - y0 - 18 - low, 4, function(k, cx, cy, kw)
    knob(c, tr, i, m, k, cx, cy, kw)
  end)
  dots(c, x + w - 8, y0 + 7, pages, pg, key)
end
return P
