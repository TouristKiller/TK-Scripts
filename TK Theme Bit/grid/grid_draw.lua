-- TK Grid: make a wavetable yourself. Draw waves and their harmonics, let one wave become a row, or take the waves out of a
-- sound. While you draw, the Wavetable module plays what you draw (through gmem, see LIB_TEXT.wdraw in grid_gen.lua); the
-- patch keeps its old table until Save writes a .wav (Data/TK Theme Bit/Wavetables) and puts that in.
return function(ImGui, ctx, K, Gen, TB, S, E) -- (E: commit, key, gap, mod of the window)
local r = reaper
local N, MAX, BARS = 2048, 64, 48
local D = { tool = "free" } -- waves, sel, tok, id, name, dirty; un and re: what was
local pi, sin, floor = math.pi, math.sin, math.floor

-- waves -----------------------------------------------------------------------------------------------------------------
local function new(f) local w = {} for i = 1, N do w[i] = f((i - 1) / N) end return w end
D.SHAPES = { { "Sine", function(p) return sin(2 * pi * p) end }, { "Triangle", function(p) return p < .25 and 4 * p or p < .75 and 2 - 4 * p or 4 * p - 4 end },
  { "Saw", function(p) return p < .5 and 2 * p or 2 * p - 2 end }, { "Square", function(p) return p < .5 and .8 or -.8 end } }
local function mark() D.un[#D.un + 1] = { w = { table.unpack(D.waves) }, sel = D.sel } if #D.un > 60 then table.remove(D.un, 1) end D.re = {} D.dirty = true end
local function back(a, b) local q = table.remove(a) if not q then return end b[#b + 1] = { w = { table.unpack(D.waves) }, sel = D.sel } D.waves, D.sel, D.dirty, D.sent = q.w, q.sel, true, nil end
local function put(w) D.waves[D.sel] = w D.sent = nil end
local function all(l, sel) D.waves, D.sel, D.sent = l, math.max(1, math.min(sel or 1, #l)), nil end

function D.smooth(w) local a, b = TB.apart(w) for k = 1, 512 do local g = math.exp(-(k / 24) ^ 2) a[k], b[k] = a[k] * g, b[k] * g end return TB.together(a, b) end
function D.random() local a, b = {}, {} local fall, odd = .6 + math.random() * 1.2, math.random() < .3 for k = 1, 512 do local g = k > 90 and 0 or (math.random() ^ 2) / k ^ fall if k == 1 then g = .6 + math.random() * .4 elseif odd and k % 2 == 0 then g = g * .1 end
  local ph = math.random() < .6 and 0 or math.random() * 2 * pi a[k], b[k] = g * math.cos(ph), g * sin(ph) end return TB.even(TB.together(a, b)) end
-- one wave becomes a row of 16
D.ROWS = {
  { "Open", "From its lowest tone to the whole wave, as a filter that opens", function(w) local a, b = TB.apart(w) return function(m) local c, d, f = {}, {}, 1.6 * math.exp(-7 * m) for k = 1, 512 do local g = m == 1 and 1 or math.exp((1 - k) * f) c[k], d[k] = a[k] * g, b[k] * g end return TB.together(c, d) end end },
  { "Sync", "The wave runs faster and starts over every time: the sound of hard sync", function(w) return function(m) return new(function(p) local x = p * (1 + 3 * m) % 1 * N local i = floor(x) x = x - i return w[i + 1] + (w[(i + 1) % N + 1] - w[i + 1]) * x end) end end },
  { "Squeeze", "The first half gets narrower, as pulse width does with a square", function(w) return function(m) local c = .5 - .45 * m return new(function(p) local x = (p < c and .5 * p / c or .5 + .5 * (p - c) / (1 - c)) * N local i = floor(x) x = x - i return w[i % N + 1] + (w[(i + 1) % N + 1] - w[i % N + 1]) * x end) end end },
  { "Fold", "The tops fold back down, more and more", function(w) local top = math.max(TB.loud(w), 1e-9) return function(m) local g = (1 + 4 * m) * pi / 2 return new(function(p) return sin(w[floor(p * N + .5) + 1] / top * g) end) end end },
  { "Drift", "Its tones wander apart and come back together: slow, wide movement", function(w) local a, b, s = TB.apart(w) s = {} for k = 1, 512 do s[k] = k == 1 and 0 or math.random(-2, 2) end return function(m) local c, d = {}, {} for k = 1, 512 do local q = 2 * pi * s[k] * m local x, y = math.cos(q), sin(q) c[k], d[k] = a[k] * x - b[k] * y, a[k] * y + b[k] * x end return TB.together(c, d) end end },
}
function D.row(i, w) local f, l = D.ROWS[i][3](w), {} for k = 0, 15 do l[k + 1] = TB.even(f(k / 15)) end return l end

-- the level of harmonic k, moved along with its own phase
local function harmonic(w, a, b, k, v) local m = math.sqrt(a[k] ^ 2 + b[k] ^ 2) local x, y = 1, 0 if m > 1e-5 then x, y = a[k] / m, b[k] / m end local da, db, o = x * v - a[k], y * v - b[k], {}
  local c, s, cd, sd = 1, 0, math.cos(2 * pi * k / N), sin(2 * pi * k / N) for i = 1, N do o[i] = w[i] + da * s + db * c c, s = c * cd - s * sd, s * cd + c * sd end a[k], b[k] = x * v, y * v return o end
D.harmonic = harmonic

-- a sound -> waves ------------------------------------------------------------------------------------------------------
-- how much x repeats itself after `lag` points (-1 .. 1), from point s on, over n points
local function same(x, s, lag, n, st) local a, b, c = 0, 1e-12, 1e-12 for i = s, s + n - 1, st or 1 do local u, v = x[i], x[i + lag] a, b, c = a + u * v, b + u * u, c + v * v end return a / math.sqrt(b * c) end
-- x: points at rate sr. Gives up to `count` waves, and the pitch it found (nil: no pitch, then pieces of one length)
function D.slice(x, sr, count)
  local top = 0 for i = 1, #x do top = math.max(top, math.abs(x[i])) end if top < 1e-5 then return nil, "It is silent." end
  local a, z = 1, #x while a < z and math.abs(x[a]) < top * .05 do a = a + 1 end while z > a and math.abs(x[z]) < top * .03 do z = z - 1 end
  if z - a < 600 then return nil, "It is too short." end
  -- the pitch: coarse in a quarter of the rate, then exact
  local y = {} for i = a, z - 3, 4 do y[#y + 1] = (x[i] + x[i + 1] + x[i + 2] + x[i + 3]) / 4 end
  local lo, hi = math.max(4, floor(sr / 4 / 1000)), floor(sr / 4 / 35) local win = math.min(1024, floor(#y * .5)) hi = math.min(hi, #y - win - 2)
  local best, per = 0, nil
  for q = 0, 4 do local s = 1 + floor((#y - win - hi - 1) * (.1 + .18 * q)) if s >= 1 and hi > lo then local c, m = {}, 0 for l = lo, hi do c[l] = same(y, s, l, win, 2) m = math.max(m, c[l]) end
    -- (the first top that is nearly the best: not an octave too low)
    if m > best then for l = lo + 1, hi - 1 do if c[l] > m * .92 and c[l] >= c[l - 1] and c[l] >= c[l + 1] then best, per = m, l * 4 break end end end end end
  local pitched = per and best > .6 if not pitched then per = math.min(1024, floor((z - a) / 3)) end
  local function near(s, p, wide) local n, m, at = floor(p * 2), -2, p local c = {} for l = math.max(8, floor(p * (1 - wide))), math.ceil(p * (1 + wide)) do if s + n + l < #x then c[l] = same(x, s, l, n, n > 1200 and 2 or 1) if c[l] > m then m, at = c[l], l end end end
    local u, v, q = c[at - 1], c[at], c[at + 1] if u and q and u + q - 2 * v < 0 then at = at + .5 * (u - q) / (u + q - 2 * v) end return at, m end
  if pitched then per = near(a + floor((z - a) * .3), per, .12) end
  local l, last = {}, nil local room = z - a - 2 * per - 4 if room < 1 then return nil, "It is too short." end
  count = math.max(1, math.min(count, floor(room / per) + 1))
  for i = 0, count - 1 do local s, p = a + per + (count > 1 and i * room / (count - 1) or 0), per
    if pitched then local q, m = near(floor(s), per, .06) if m > .7 then p = q end end
    if s + p + 2 > #x then s = #x - p - 2 end
    local function at(t) local j = floor(t) local f = t - j local u = x[j] or 0 return u + ((x[j + 1] or 0) - u) * f end
    -- one period; its end flows into what came before its start, so it closes
    local w = {} for k = 0, N - 1 do local t = k / N local v = at(s + t * p) if t > .85 then local g = (t - .85) / .15 g = g * g * (3 - 2 * g) v = v + (at(s + t * p - p) - v) * g end w[k + 1] = v end
    local A, B = TB.apart(w)
    -- turned until it lies as the wave before it: then the way from one to the next is smooth
    local q if last then local re, im = {}, {} for k = 1, N do re[k], im[k] = 0, 0 end for k = 1, 64 do local a1, b1, a2, b2 = A[k], B[k], last[1][k], last[2][k] re[k + 1], im[k + 1] = a1 * a2 + b1 * b2, b1 * a2 - a1 * b2 end TB.fft(re, im, true) local m = -math.huge for k = 1, N do if re[k] > m then m, q = re[k], (k - 1) / N end end
    else q = -math.atan(B[1], A[1]) / (2 * pi) end
    for k = 1, 512 do local c, d = math.cos(2 * pi * k * q), sin(2 * pi * k * q) A[k], B[k] = A[k] * c - B[k] * d, A[k] * d + B[k] * c end
    l[#l + 1] = TB.even(TB.together(A, B)) last = { TB.apart(l[#l]) } end
  return l, pitched and sr / per or nil
end
-- the points of a sound file, or of the selected item: at most 12 seconds, left and right together
local SR = 44100
local function gather(len, get) local x, n = {}, floor(math.min(len, 12) * SR) for at = 0, n - 1, 8192 do local c = math.min(8192, n - at) local b = get(at / SR, c) for i = 1, c do x[#x + 1] = b[i] end end return x end
function D.of_item() local it = r.GetSelectedMediaItem(0, 0) local tk = it and r.GetActiveTake(it) if not tk or r.TakeIsMIDI(tk) then return nil, "Select an audio item in the arrange first." end
  local acc, ch = r.CreateTakeAudioAccessor(tk), math.max(1, math.min(2, r.GetMediaSourceNumChannels(r.GetMediaItemTake_Source(tk))))
  local buf = r.new_array(8192 * ch) local x = gather(r.GetMediaItemInfo_Value(it, "D_LENGTH"), function(t, c) buf.clear() r.GetAudioAccessorSamples(acc, SR, ch, t, c, buf) local o = {} for i = 1, c do o[i] = ch == 2 and (buf[i * 2 - 1] + buf[i * 2]) / 2 or buf[i] end return o end)
  r.DestroyAudioAccessor(acc) return x, SR, r.GetTakeName(tk):gsub("%.[^.]+$", "") end
function D.of_file(f) local src = r.PCM_Source_CreateFromFile(f) if not src then return nil, "That file cannot be read." end
  local len, beats = r.GetMediaSourceLength(src) local sr, ch = r.GetMediaSourceSampleRate(src), r.GetMediaSourceNumChannels(src) if beats or len <= 0 or sr < 1000 then r.PCM_Source_Destroy(src) return nil, "There is no sound in it." end
  ch = math.max(1, math.min(ch, 2)) SR = sr local buf = r.new_array(8192 * ch * 2)
  local x = gather(len, function(t, c) buf.clear() r.PCM_Source_GetPeaks(src, sr, t, ch, c, 0, buf) local o = {} for i = 1, c do o[i] = ch == 2 and (buf[i * 2 - 1] + buf[i * 2]) / 2 or buf[i] end return o end)
  SR = 44100 r.PCM_Source_Destroy(src) return x, sr, (f:match("[^/\\]+$") or f):gsub("%.[^.]+$", "") end
function D.take(x, sr, name) if not x then D.msg = sr return end local l, hz = D.slice(x, sr, 32) if not l then D.msg = hz return end
  mark() all(l) if name and name ~= "" then D.name = name end
  if hz then local n = 69 + 12 * math.log(hz / 440, 2) local k = floor(n + .5) D.msg = ("%d waves, one every step of the sound. Its pitch was %s%d."):format(#l, Gen.NOTES[k % 12 + 1], k // 12 - 1) else D.msg = ("%d waves. No clear pitch in it, so these are pieces of the noise."):format(#l) end return true end

-- open, listen, close ----------------------------------------------------------------------------------------------------
-- the module that is being drawn, if it is in the Grid on screen
function D.module() local d = D.tok and S.p and S.p.draw if d and d.tok == D.tok then return E.mod(d.id) end end
function D.is(m) return D.tok ~= nil and D.module() == m end
-- (a patch that says it is being drawn, but not by this window: that is over. Before every commit)
function D.check(p) if p.draw then local there for _, m in ipairs(p.mods) do there = there or m.id == p.draw.id end if p.draw.tok ~= D.tok or not there then p.draw = nil end end end
-- the waves to the plug-in: only what is new. All as loud as in the file later: the loudest point of the table is 1
local function send()
  local top = 1e-6 for _, w in ipairs(D.waves) do top = math.max(top, D.tops[w] or 0) if not D.tops[w] then D.tops[w] = TB.loud(w) top = math.max(top, D.tops[w]) end end
  if D.top ~= top then D.top, D.there = top, {} end
  for i, w in ipairs(D.waves) do if D.there[i] ~= w then local g = 200000 + (i - 1) * N - 1 for k = 1, N do r.gmem_write(g + k, w[k] / top) end D.there[i] = w D.stamp = D.stamp + 1 r.gmem_write(190009 + i, D.stamp) end end
  for i = #D.waves + 1, MAX do D.there[i] = nil end
  r.gmem_write(190001, #D.waves) r.gmem_write(190000, D.tok) D.sent = true
end
function D.open(m)
  if D.is(m) or S.busy then return end
  if D.dirty then if D.module() then S.later = m.id return D.save() end TB.keep(D.waves, D.name) end -- (one of another module or track)
  local f = Gen.setof(m).table local l, why = TB.waves(f, MAX) if not l then l = { new(D.SHAPES[1][2]) } end
  D.tok = floor(tonumber(r.GetExtState("TK Grid", "drawing")) or 0) % 97 + 1 r.SetExtState("TK Grid", "drawing", tostring(D.tok), false)
  D.waves, D.sel, D.un, D.re, D.dirty, D.tops, D.there, D.top, D.stamp, D.msg = l, 1, {}, {}, false, setmetatable({}, { __mode = "k" }), {}, nil, floor(r.time_precise() * 1000) % 1000000, nil
  -- the wave that sounds now is the one on screen; Position goes along with the one you choose, and back when you leave
  D.pos = E.pos(m) or 0 D.sel = floor(D.pos * (#l - 1) + .5) + 1 D.went = D.sel * 100 + #l
  D.name = Gen.TABLES[f] and "My " .. f:lower() or TB.short(f) D.pics = nil send() S.tb = nil
  S.p.draw = { id = m.id, tok = D.tok } E.commit("draw a wavetable")
end
-- keep = the file goes in; else the old table comes back
function D.save() local m = D.module() local p, size = TB.keep(D.waves, D.name) if not p then D.msg = size return end
  D.dirty = false D.tok = nil S.p.draw = nil m.set = m.set or {} m.set.table, m.set.size = p, tostring(size) S.msg = "" E.commit("wavetable " .. TB.short(p)) return p end
function D.leave() if not D.tok then return end local on = D.module() D.tok, D.dirty = nil, false if on then E.pos(on, D.pos) S.p.draw = nil E.commit("back to the old wavetable") end end
function D.leave_or_save() if D.dirty then D.save() else D.leave() end end
-- the window closes: what was not kept is written as a file, so a drawing is never lost
function D.quit() if D.tok and D.dirty then TB.keep(D.waves, D.name) end end
-- for the picture in the module
function D.picture() if D.pics and D.pics.of == D.waves and D.pics.sent == D.stamp then return D.pics end local q = { pics = {}, name = "Drawing", of = D.waves, sent = D.stamp } local n = math.min(#D.waves, 16)
  for i = 0, n - 1 do local w, o = D.waves[n > 1 and floor(i * (#D.waves - 1) / (n - 1) + .5) + 1 or 1], {} for k = 0, 64 do o[k + 1] = w[k * 32 % N + 1] / (D.top or 1) end q.pics[i + 1] = o end D.pics = q return q end

-- the panel ---------------------------------------------------------------------------------------------------------------
D.H = 330
local RED = K.COL.wtable
local function curve(dl, w, x, y, ww, h, c, th, top, n) local o, m = {}, h / 2 for i = 0, n do local v = w[floor(i * N / n) % N + 1] / top o[i * 2 + 1], o[i * 2 + 2] = x + ww * i / n, y + m - v * (m - 3) end K.poly(dl, o, c, th) end
local function draw_to(w, x0, y0, x1, y1) if x1 < x0 then x0, y0, x1, y1 = x1, y1, x0, y0 end local a, b = floor(x0 * (N - 1) + .5), floor(x1 * (N - 1) + .5) for i = a, b do w[i + 1] = b > a and y0 + (y1 - y0) * (i - a) / (b - a) or y1 end end
function D.panel()
  local key, gap = E.key, E.gap local busy = S.busy local mx, my = ImGui.GetMousePos(ctx) local down, hit = ImGui.IsMouseDown(ctx, 0), ImGui.IsMouseClicked(ctx, 0) local over = GRID_TEST or ImGui.IsWindowHovered(ctx, ImGui.HoveredFlags_AllowWhenBlockedByActiveItem)
  D.at = {} local function inside(n, x, y, w, h) D.at[n] = { x, y, w, h } return over and mx >= x and mx < x + w and my >= y and my < y + h end
  local dl = ImGui.GetWindowDrawList(ctx)
  -- the name, Save, and where a sound comes from
  ImGui.AlignTextToFramePadding(ctx) ImGui.TextColored(ctx, RED, "Draw a wavetable") gap(14) ImGui.SetNextItemWidth(ctx, 190) ImGui.PushStyleColor(ctx, ImGui.Col_FrameBg, 0x1F1F1FFF) local _, s = ImGui.InputTextWithHint(ctx, "##dname", "Name", D.name) ImGui.PopStyleColor(ctx) D.name = s
  gap(6) if key("Save", D.dirty, "Writes it as a .wav in My wavetables and puts it in the module. Never over another table") and not busy then D.save() return end
  gap() if key("Back to the old one", false, "Closes this without keeping the drawing") and not busy then D.leave() return end
  gap(18) ImGui.TextDisabled(ctx, "From a sound:") gap(4) if key("Selected item", false, "Takes 32 waves out of the audio item you selected in the arrange: a voice, a guitar, anything with a pitch") then D.take(D.of_item()) end
  gap() if key("File...", false, "Takes 32 waves out of a sound file") then D.ask = true end
  if D.msg then gap(12) ImGui.TextDisabled(ctx, D.msg) end
  local x, y = ImGui.GetCursorScreenPos(ctx) local W, H = ImGui.GetContentRegionAvail(ctx) W = math.max(W, 300) local top = math.max(D.top or 1, 1e-6)
  -- the waves in a row
  local n, th = #D.waves, 40 local tw = math.min(64, (W - 4) / math.max(n, 1))
  ImGui.InvisibleButton(ctx, "drow", W, th) ImGui.DrawList_AddRectFilled(dl, x, y, x + W, y + th, K.WELL, 3)
  local row = inside("row", x, y, tw * n, th) and floor((mx - x) / tw) + 1
  for i, w in ipairs(D.waves) do local a = x + (i - 1) * tw if i == D.sel then ImGui.DrawList_AddRectFilled(dl, a + 1, y + 1, a + tw - 1, y + th - 1, K.fade(RED, 0x40), 3) elseif row == i then ImGui.DrawList_AddRectFilled(dl, a + 1, y + 1, a + tw - 1, y + th - 1, 0xFFFFFF14, 3) end
    curve(dl, w, a + 3, y + 4, tw - 6, th - 8, i == D.sel and 0xFFFFFFFF or RED, 1.2, top, math.max(8, math.min(32, floor(tw / 1.5)))) end
  if hit and row and row <= n then D.sel = row end
  local pm = D.module() local at, now = pm and E.pos(pm) for _, q in ipairs { { now, 0xFFFFFFFF }, { at, RED } } do if q[1] and n > 1 then local a = x + (math.max(0, math.min(1, q[1])) * (n - 1) + .5) * tw ImGui.DrawList_AddLine(dl, a, y + th - 4, a, y + th, q[2], 3) end end
  -- what you can do with them
  if key("+ Wave", false, "Another wave behind this one, the same to start with") and n < MAX then mark() table.insert(D.waves, D.sel + 1, { table.unpack(D.waves[D.sel]) }) D.sel = D.sel + 1 D.sent = nil end
  gap() if key("Delete", false, "Takes this wave away") and n > 1 then mark() table.remove(D.waves, D.sel) D.sel = math.min(D.sel, n - 1) D.sent = nil end
  gap() if key("< Move", false, "One place to the left") and D.sel > 1 then mark() local i = D.sel D.waves[i], D.waves[i - 1] = D.waves[i - 1], D.waves[i] D.sel = i - 1 D.sent = nil end
  gap() if key("Move >", false, "One place to the right") and D.sel < n then mark() local i = D.sel D.waves[i], D.waves[i + 1] = D.waves[i + 1], D.waves[i] D.sel = i + 1 D.sent = nil end
  gap() if key("Only this", false, "Keeps this wave and takes the others away") and n > 1 then mark() all({ D.waves[D.sel] }) end
  gap(18) ImGui.TextDisabled(ctx, "Make a row of it:") for i, q in ipairs(D.ROWS) do gap(i == 1 and 4 or 2) if key(q[1], false, "Makes 16 waves out of this one, in place of the row there is now.\n" .. q[2] .. ".\nMove Position to hear it") then mark() all(D.row(i, D.waves[D.sel])) end end
  gap(18) if key("Undo", #D.un > 0, "One step back in this drawing") then back(D.un, D.re) end gap() if key("Redo", #D.re > 0, "One step forward") then back(D.re, D.un) end
  -- tools for this wave
  for i, q in ipairs(D.SHAPES) do if i > 1 then gap() end if key(q[1], false, "This wave becomes a " .. q[1]:lower()) then mark() put(new(q[2])) end end
  gap(18) for _, q in ipairs { { "free", "Pencil", "Draw by hand" }, { "line", "Line", "Drag a straight line" } } do if key(q[2], D.tool == q[1], q[3]) then D.tool = q[1] end gap() end
  gap(18) if key("Smooth", false, "Takes the sharp corners off, a bit more every time") then mark() put(D.smooth(D.waves[D.sel])) end
  gap() if key("Louder", false, "As loud as it goes. The others stay as they are") then mark() put(TB.even { table.unpack(D.waves[D.sel]) }) end
  gap() if key("Turn around", false, "Back to front") then mark() local w, o = D.waves[D.sel], {} for i = 1, N do o[i] = w[N + 1 - i] end put(o) end
  gap() if key("Surprise", false, "A wave nobody drew") then mark() put(D.random()) end
  -- left the wave, right its harmonics
  x, y = ImGui.GetCursorScreenPos(ctx) H = select(2, ImGui.GetContentRegionAvail(ctx)) H = math.max(H - 2, 60) local w1 = floor(W * .56) local x2, w2 = x + w1 + 8, W - w1 - 8
  ImGui.InvisibleButton(ctx, "dwave", W, H) ImGui.DrawList_AddRectFilled(dl, x, y, x + w1, y + H, K.WELL, 3) ImGui.DrawList_AddRectFilled(dl, x2, y, x2 + w2, y + H, K.WELL, 3)
  for i = 1, 7 do local q = x + w1 * i / 8 ImGui.DrawList_AddLine(dl, q, y + 2, q, y + H - 2, i == 4 and 0x3A3A3AFF or 0x202020FF) end for i = 1, 3 do local q = y + H * i / 4 ImGui.DrawList_AddLine(dl, x + 2, q, x + w1 - 2, q, i == 2 and 0x4A4A4AFF or 0x202020FF) end
  local on, bars = inside("wave", x, y, w1, H), inside("bars", x2, y, w2, H) local px, py = math.max(0, math.min(1, (mx - x) / w1)), math.max(-1, math.min(1, (y + H / 2 - my) / (H / 2 - 3)))
  local bw = (w2 - 8) / BARS local bar, lev = math.max(1, math.min(BARS, floor((mx - x2 - 4) / bw) + 1)), math.max(0, math.min(1, (y + H - 4 - my) / (H - 20))) if lev < .02 then lev = 0 end
  -- (what you draw is as you see it: the picture is at the size of the loudest wave, so is the pencil)
  if hit and (on or bars) then mark() local w = { table.unpack(D.waves[D.sel]) } for i, q in ipairs(D.waves) do if i ~= D.sel then local o = q if top ~= 1 then o = {} for k = 1, N do o[k] = q[k] / top end end D.waves[i] = o end end for k = 1, N do w[k] = w[k] / top end D.top = nil top = 1 D.drag = { what = on and "wave" or "bars", x = px, y = py, w = w } if bars then D.drag.a, D.drag.b = TB.apart(w) D.drag.bar, D.drag.lev = bar, lev end D.waves[D.sel] = w D.sent = nil hit = "new" end
  local g = D.drag
  if g and down then
    if g.what == "wave" and (hit == "new" or px ~= g.px or py ~= g.py) then local w if D.tool == "line" then w = { table.unpack(g.w) } draw_to(w, g.x, g.y, px, py) else w = { table.unpack(D.waves[D.sel]) } draw_to(w, g.px or px, g.py or py, px, py) end g.px, g.py = px, py put(w)
    elseif g.what == "bars" and (hit == "new" or bar ~= g.pb or lev ~= g.pl) then local from, w = g.pb or bar, D.waves[D.sel] local lo, hi = math.min(from, bar), math.max(from, bar) for k = lo, hi do local v = hi > lo and g.pl and g.pl + (lev - g.pl) * (k - from) / (bar - from) or lev w = harmonic(w, g.a, g.b, k, v * v) end g.pb, g.pl = bar, lev put(w) end
  elseif g then D.drag = nil end
  local w = D.waves[D.sel] if D.spec ~= w then D.spec = w D.sa, D.sb = TB.apart(w) end
  curve(dl, w, x, y, w1, H, RED, 2, math.max(top, D.tops[w] or 0), math.min(512, floor(w1)))
  for k = 1, BARS do local v = math.min(1, math.sqrt(math.sqrt(D.sa[k] ^ 2 + D.sb[k] ^ 2) / top)) local a = x2 + 4 + (k - 1) * bw local lit = bars and bar == k or g and g.what == "bars" and bar == k
    if lit then ImGui.DrawList_AddRectFilled(dl, a, y + 2, a + bw - 1, y + H - 2, 0xFFFFFF10) end ImGui.DrawList_AddRectFilled(dl, a, y + H - 4 - v * (H - 20), a + math.max(bw - 1.5, 1), y + H - 3, lit and 0xFFFFFFFF or K.fade(RED, k == 1 and 0xFF or 0xB0), 1) end
  K.mid(ctx, dl, x2 + w2 / 2, y + 2, 0x7C7C7CFF, bars and ("Harmonic %d"):format(bar) or "Harmonics", 11)
  if not D.sent then send() end
  local went = D.sel * 100 + #D.waves if went ~= D.went and pm and not S.busy then D.went = went E.pos(pm, #D.waves > 1 and (D.sel - 1) / (#D.waves - 1) or 0) end
end
return D
end
