-- TK Grid: the tray with the dice (grid_dice.lua has the rules). One die for every part of a Grid. Roll throws them all, a
-- click on one throws only that one. When they lie still, the Grid they say is put on the track.
return function(ImGui, ctx, K, S, E, D) -- (E: load, now, gap, mod of the window)
local r = reaper
local sin, cos, pi, max, min = math.sin, math.cos, math.pi, math.max, math.min
local RO = { on = false, H = 124, moods = {}, keep = {}, hist = {}, at = {}, lift = {}, clock = r.time_precise } -- next: the throw that is rolling
local COLOUR = { sound = 0xF0384AFF, colour = 0xFF8C26FF, shape = 0x25B877FF, move = 0x3C93F5FF, space = 0x22B3B8FF }
local SAYS = { sound = "what makes the sound", colour = "what gives it its colour", shape = "how loud it is in time", move = "what moves the colour by itself", space = "the space around it" }
local LONG, APART = .95, .1 -- (seconds: one die, and between two)

-- a die in 3D: x to the right, y up, z towards you, seen from above -------------------------------------------------------
local TILT = 56 / 180 * pi local ST, CT = sin(TILT), cos(TILT)
local function mix(a, b, t) local function c(s) local x, y = a >> s & 255, b >> s & 255 return math.floor(x + (y - x) * t + .5) << s end return c(24) | c(16) | c(8) | 0xFF end
local function turn(yaw, tum, roll) local a, b, c, d, e, f = cos(yaw), sin(yaw), cos(tum), sin(tum), cos(roll), sin(roll)
  return function(x, y, z) y, z = y * c - z * d, y * d + z * c x, z = x * a + z * b, z * a - x * b return x * e - y * f, x * f + y * e, z end end
-- every face: where it looks, and where right and down are on it
local SIDES = { { { 0, 1, 0 }, { 1, 0, 0 }, { 0, 0, 1 } }, { { 0, 0, 1 }, { 1, 0, 0 }, { 0, -1, 0 } }, { { 1, 0, 0 }, { 0, 0, -1 }, { 0, -1, 0 } }, { { -1, 0, 0 }, { 0, 0, 1 }, { 0, -1, 0 } }, { { 0, 0, -1 }, { -1, 0, 0 }, { 0, -1, 0 } }, { { 0, -1, 0 }, { 1, 0, 0 }, { 0, 0, -1 } } }
local function rounded(e, q) local t = {} for i = 0, 3 do local cx, cy = (i == 0 or i == 3) and e - q or q - e, i < 2 and e - q or q - e for k = 0, 4 do local a = (i + k / 4) * pi / 2 t[#t + 1] = { cx + cos(a) * q, cy + sin(a) * q } end end return t end
local OUTER, INNER = rounded(1, .16), rounded(.88, .3)
local FM = { {} } for i = 0, 44 do local x = -1 + 2 * i / 44 FM[1][i + 1] = { x, -.8 * sin(2 * pi * (1.6 * x + .55 * sin(pi * x))) } end -- (a sine pushed to and fro)
local function lines(t) return t == "fm" and FM or K.lines(t) or {} end
-- x, y: the place on the tray; s: half an edge; hop: above the tray; faces: what is on top, then on the others
local function die(dl, x, y, s, hop, go, faces, col, lit)
  local low = 0 for a = -1, 1, 2 do for b = -1, 1, 2 do for c = -1, 1, 2 do local _, h = go(a, b, c) low = max(low, -h) end end end
  local up = low * s + hop local far = max(.25, 1 - hop / 70)
  for i = 4, 1, -1 do ImGui.DrawList_AddEllipseFilled(dl, x + 3 + hop * .15, y + 3, s * (1.05 + .16 * i) * (.8 + .2 * far), s * (.86 + .14 * i) * ST * (.8 + .2 * far), math.floor(0x24 * far), 0, 28) end
  local function at(a, b, c) return x + a * s, y - (b * s + up) * CT + c * s * ST end
  local SK = r.TKBIT_SKIN if SK then SK.art(true) end -- (a die keeps its own colours, on a light theme too)
  for i, q in ipairs(SIDES) do local n, u, v = q[1], q[2], q[3] local nx, ny, nz = go(n[1], n[2], n[3])
    local seen = ny * ST + nz * CT if seen > .02 then local ux, uy, uz = go(u[1], u[2], u[3]) local vx, vy, vz = go(v[1], v[2], v[3])
      local function pt(a, b) return at(nx + ux * a + vx * b, ny + uy * a + vy * b, nz + uz * a + vz * b) end
      local light = max(0, nx * -.38 + ny * .84 + nz * .38) local c = mix(mix(0x000000FF, col, .34 + .66 * light), 0xFFFFFFFF, (lit and .14 or 0) + max(0, light - .8) * .35)
      for k, form in ipairs { OUTER, INNER } do for _, p in ipairs(form) do ImGui.DrawList_PathLineTo(dl, pt(p[1], p[2])) end ImGui.DrawList_PathFillConvex(dl, k == 1 and mix(c, 0x000000FF, .2) or c) end
      if seen > .2 then for _, l in ipairs(lines(faces[i])) do for _, p in ipairs(l) do ImGui.DrawList_PathLineTo(dl, pt(p[1] * .52, p[2] * .46)) end ImGui.DrawList_PathStroke(dl, mix(c, 0xFFFFFFFF, (.35 + .65 * light) * min(1, seen * 2)), 0, s * (.05 + .05 * seen)) end end
    end end
  if SK then SK.art(false) end
end
RO.die = die

-- a throw ---------------------------------------------------------------------------------------------------------------
-- synth or effect: as the Grid in view. No Grid yet: what was chosen for this track, or an effect behind an instrument
local function plays() return S.tr and r.TrackFX_GetInstrument(S.tr) >= 0 end
local function kind() if S.p then return S.p.fx and "fx" or "synth" end if RO.pick and RO.pick[1] == S.tr then return RO.pick[2] end return plays() and "fx" or "synth" end
local function here() return S.tr and tostring(S.tr) .. (S.p and S.nr or "") or "none" end
function RO.shown() local k = kind() if RO.next then return RO.next end local t = S.p and S.p.dice if t and D.ok(t, k) then return t end end
function RO.roll(only)
  if RO.next and only then return end local k = kind() local old = RO.next or RO.shown() if only and not old then only = nil end if RO.next then RO.t0 = nil end
  RO.next = D.again(old, k, RO.moods[k] or "Any", math.random(2 ^ 31 - 2), only, RO.keep) RO.where, RO.only = here(), only
  local now, n = RO.clock(), 0 RO.t0, RO.done = {}, now for _, p in ipairs(D.PARTS[k]) do if only and p == only or not only and not (old and RO.keep[p]) then RO.t0[p] = now + n * APART n = n + 1 RO.done = RO.t0[p] + LONG end end
end
-- the Grid from before the last throw, as it was then
function RO.back() local h = RO.hist[here()] if RO.next or S.busy or not h or #h == 0 then return end local p = table.remove(h) E.load(p) end
-- once they lie still. A change that is still being put in goes first
function RO.step()
  if not RO.next then return end
  if RO.where ~= here() then RO.next = nil return end
  if RO.clock() < RO.done + .03 or S.busy or S.drag then return end
  local t = RO.next RO.next = nil RO.put(t)
end
-- a throw into the Grid in view. What you turned by hand in the parts that stay goes along (grid_wizard.lua uses this too)
function RO.keep_old(now) local h = RO.hist[here()] or {} RO.hist[here()] = h h[#h + 1] = now if #h > 30 then table.remove(h, 1) end end
function RO.put(t)
  local was = S.p and S.p.dice local p, of = D.build(t)
  if S.p and S.fx and t.kind == kind() then local now = E.now(S.p.name or "Grid")
    if D.ok(was, kind()) then D.carry(p, D.build(was), now, function(id) return of[id] and was.seeds[of[id]] == t.seeds[of[id]] end) end
    RO.keep_old(now) end
  p.dice = t E.load(p)
end

-- the tray --------------------------------------------------------------------------------------------------------------
local function press(id, x, y, w, h) ImGui.SetCursorScreenPos(ctx, x, y) local hit = ImGui.InvisibleButton(ctx, "chip " .. id, w, h) return hit, ImGui.IsItemHovered(ctx), ImGui.IsItemActive(ctx) end
local function plate(dl, id, text, x, y, w, h, lit, tip) local hit, over = press(id, x, y, w, h)
  ImGui.DrawList_AddRectFilled(dl, x, y, x + w, y + h, over and (lit and 0x4A2B14FF or 0x323232FF) or lit and 0x38200EFF or 0x222222FF, 4) K.mid(ctx, dl, x + w / 2, y + h / 2 - 7.5, lit and K.ORANGE or 0xCCCCCCFF, text, 13)
  if over and tip then ImGui.SetTooltip(ctx, tip) end return hit end
local function lock(dl, x, y, shut, c) ImGui.DrawList_AddRectFilled(dl, x - 4.5, y - .5, x + 4.5, y + 6, c, 1.5) local a = shut and 0 or 2.6 ImGui.DrawList_PathLineTo(dl, x - 2.8, y) ImGui.DrawList_PathLineTo(dl, x - 2.8, y - 3 - a) ImGui.DrawList_PathArcTo(dl, x, y - 3 - a, 2.8, pi, 2 * pi, 8) if shut then ImGui.DrawList_PathLineTo(dl, x + 2.8, y) end ImGui.DrawList_PathStroke(dl, c, 0, 1.5) end
RO.press, RO.plate, RO.here, RO.kind, RO.COLOUR = press, plate, here, kind, COLOUR
local function others(k, part, top) local l = { top } local f = D.FACES[k][part] local n = 0 while #l < 6 do n = n + 1 local t = f[(n - 1) % #f + 1] if t ~= top or #f == 1 then l[#l + 1] = t end end return l end
function RO.tray()
  if not ImGui.BeginChild(ctx, "dice", 0, RO.H, 0, ImGui.WindowFlags_NoScrollbar | ImGui.WindowFlags_NoScrollWithMouse) then return end
  local dl, now, k = ImGui.GetWindowDrawList(ctx), RO.clock(), kind() local wx, wy = ImGui.GetWindowPos(ctx) local ww, H = ImGui.GetWindowWidth(ctx), RO.H - 6
  ImGui.DrawList_AddRectFilled(dl, wx, wy + 2, wx + ww, wy + H, 0x121715FF, 8) ImGui.DrawList_AddRect(dl, wx + .5, wy + 2.5, wx + ww - .5, wy + H - .5, 0x26302BFF, 8)
  -- the mood, and the key
  local moods, x0, y0 = { "Any", table.unpack(D.MOODS[k]) }, wx + 12, wy + 11 local cur, shown = RO.moods[k] or "Any", RO.shown()
  for i, m in ipairs(moods) do local n = k == "fx" and 3 or 4 local mw = 256 / n local a, b = x0 + (i - 1) % n * mw, y0 + (i - 1) // n * 28 if plate(dl, "mood " .. m, m, a, b, mw - 4, 24, cur == m, m == "Any" and "Any mood: the dice choose that too" or nil) then RO.moods[k] = m end
    if cur == "Any" and shown and m == shown.mood and not RO.next then ImGui.DrawList_AddRectFilled(dl, a + mw / 2 - 14, b + 21, a + mw / 2 + 10, b + 22.5, K.ORANGE, 1) end end
  local hit, over, held = press("roll", x0, y0 + 60, 252, 36) local ry = y0 + 60 + (held and 1 or 0)
  ImGui.DrawList_AddRectFilled(dl, x0, ry, x0 + 252, ry + 36, over and 0xFF9A4DFF or K.ORANGE, 6) K.mid(ctx, dl, x0 + 126, ry + 9, 0x14110DFF, "Roll the dice", 15, true) if hit then RO.roll() end
  if over then ImGui.SetTooltip(ctx, S.p and "Throws a new Grid in the place of Grid " .. S.nr .. ". Ctrl+Z or the arrow on the right brings the old one back.\nDice with a closed lock stay." or "Throws a new Grid on this track") end
  -- on the right: back, and what came out
  local parts = D.PARTS[k] local right = ww > 1010 and 210 or 44 local rx = wx + ww - right
  if S.p then local h = RO.hist[here()] local some = h and #h > 0 if some and plate(dl, "dice back", right > 50 and "Back" or "<", rx, y0, right > 50 and 60 or 30, 24, false, "The Grid from before this throw, as it was then (" .. #h .. ")") then RO.back() end
  else for i, q in ipairs { { "synth", "Synth" }, { "fx", "Effect" } } do if plate(dl, "dice " .. q[1], right > 50 and q[2] or q[2]:sub(1, 2), rx + (right > 50 and (i - 1) * 64 or 0), y0 + (right > 50 and 0 or (i - 1) * 28), right > 50 and 60 or 32, 24, k == q[1], q[1] == "fx" and "An effect, for the sound of this track" or plays() and "A synth beside the instrument on this track: you hear both" or "A synth, played with MIDI") then RO.pick = { S.tr, q[1] } end end end
  if right > 50 then local s = RO.next and "..." or shown and S.p and S.p.name or "Not thrown yet" K.text(dl, rx, y0 + 38, shown and not RO.next and 0xE6E6E6FF or K.DIM, s, 14, true)
    K.text(dl, rx, y0 + 60, K.DIM, shown and "Click a die: only that one" or "Every die is one part", 12) K.text(dl, rx, y0 + 75, K.DIM, shown and "again. A closed lock: it stays." or "of the new Grid.", 12) end
  -- the dice
  local left = x0 + 252 + 14 local room = rx - 14 - left local step = min(128, room / #parts) local first = left + (room - step * #parts) / 2 + step / 2 local s, gy = min(25, step * .28), wy + 57
  for i, p in ipairs(parts) do local x, t0 = first + (i - 1) * step, RO.next and RO.t0[p] local u = t0 and (now - t0) / LONG local t = shown and D.pick(shown, p) local col = COLOUR[p]
    local hit, over = false, false if not RO.next then hit, over = press("die " .. p, x - step * .42, wy + 8, step * .84, 76) end
    if u and u >= 1 and not RO.at[p] then RO.at[p] = t0 + LONG end if u and u < 1 then RO.at[p] = nil end
    local yaw = (shown and (shown.seeds[p] % 1000 / 1000 - .5) or 0) * .5 local lift = RO.lift[p] or 0 lift = lift + ((over and 1 or 0) - lift) * .25 RO.lift[p] = lift
    local land = RO.at[p] and now - RO.at[p]
    if land and land < .5 then local e = land / .5 ImGui.DrawList_AddEllipse(dl, x + 2, gy + 2, s * (1.2 + 1.1 * e), s * (1.2 + 1.1 * e) * ST, col & 0xFFFFFF00 | math.floor(200 * (1 - e)), 0, 40, 2.2 * (1 - e) + .4)
      for n = 1, 9 do local a = n * 2.4 + i local d = s * (1.1 + 1.7 * (1 - (1 - e) ^ 2)) local fy = 20 * e * (1 - e) * (1 + n % 3) ImGui.DrawList_AddCircleFilled(dl, x + cos(a) * d, gy + sin(a) * d * ST - fy, 1.9 * (1 - e) + .3, mix(col, 0xFFFFFFFF, .4) & 0xFFFFFF00 | math.floor(230 * (1 - e)), 8) end end
    if not shown then -- (waiting: they turn slowly in the air)
      local a = now * .7 + i * 1.3 local f = D.FACES[k][p] die(dl, x, gy + 3, s * .9, 3 + 3 * sin(now * 1.7 + i), turn(a, .35 * sin(now * .9 + i), .3 * cos(now * .8 + i * 2)), others(k, p, f[1]), col, over)
    elseif not u or u >= 1 then local w = lift * .1 * sin(now * 9) die(dl, x, gy, s, lift * 7, turn(yaw + w, 0, w * .6), others(k, p, t), col, over)
    elseif u >= 0 then local e = 1 - u
      if RO.only then die(dl, x, gy, s, 24 * 4 * min(1, u / .62) * (1 - min(1, u / .62)) + (u > .62 and 7 * sin(pi * (u - .62) / .38) or 0), turn(yaw + 5 * e ^ 1.5, 4 * pi * max(0, 1 - u / .8) ^ 1.2, 2 * pi * max(0, 1 - u / .9) ^ 1.4), others(k, p, t), col)
      else local rem = (wx + ww + s * 2 - x) * e ^ 2.3 die(dl, x + rem, gy + 10 * sin(3 * e) * e, s, 30 * e ^ 1.3 * math.abs(sin(pi * 3.5 * u ^ .8)), turn(yaw + 2.5 * e ^ 1.6, 1.6 * pi * e ^ 1.8, -rem / (s * 1.25)), others(k, p, t), col) end end
    -- what it is, and the lock
    local lies = shown and (not u or u >= 1) K.mid(ctx, dl, x, wy + 82, lies and 0xE6E6E6FF or K.DIM, lies and D.label(t) or D.NAMES[p], 13, lies) if lies and not RO.next then
      local lx, ly = x, wy + 108 local shut = RO.keep[p] local lh, lo = press("lock " .. p, x - 30, wy + 98, 60, 19) lock(dl, lx, ly, shut, shut and K.ORANGE or lo and 0xE6E6E6FF or 0x5E6662FF)
      if lh then RO.keep[p] = not shut or nil end if lo then ImGui.SetTooltip(ctx, shut and D.NAMES[p] .. " stays at the next throw. Click: it rolls again" or "Keeps this one at the next throw") end end
    if over then ImGui.SetTooltip(ctx, D.NAMES[p] .. ": " .. SAYS[p] .. (shown and "\nClick: throw only this one again. The others stay, with what you turned in them." or "\nClick: throw the dice")) end
    if hit then RO.roll(shown and p or nil) end end
  ImGui.EndChild(ctx)
end
return RO
end
