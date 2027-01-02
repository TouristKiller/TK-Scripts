-- @noindex
-- Faces (TK Theme Bit, Devices panel): a picture and knobs for plug-ins that are not ours, in place of
-- the parameter list. A kind of face (EQ, compressor) is drawn once, in Bit's own look; a plug-in
-- needs only an entry in FC.MAPS that says which of its parameters is what.
local r = reaper
local FC = { cache = {}, val = {}, curve = {}, sel = {}, arr = {}, stat = { n = 0, t = 0, max = 0 } }
local M, F, S, H, U, D, C, ctx, fonts
function FC.init(e)
  M, F, S, H, U, D, C, fonts = e.M, e.F, e.S, e.H, e.U, e.D, e.C, e.fonts
  FC.ctx = e.ctx
end
local HUES = { 0xFF6A3DFF, 0xFFB52EFF, 0x8EDB3CFF, 0x2FD6A3FF, 0x3FB4FFFF, 0x8C7BFFFF, 0xE56BFFFF, 0xFF5C93FF }
local function al(c, a) return (c & 0xFFFFFF00) | math.floor(H.clamp(a, 0, 1) * 255 + 0.5) end

---------------------------------------------------------------- values
-- the number in a plug-in's own text: "1.2 kHz" -> 1200, "0.5 s" -> 500 (ms), "-inf dB" -> -150
function FC.clean(s)                                 -- (a real minus sign, thin spaces: Kilohearts writes them)
  if not s:find("[\xC2\xE2]") then return s end
  return (s:gsub("\u{2212}", "-"):gsub("\u{202F}", " "):gsub("\u{00A0}", " "))
end
function FC.parse(s)
  local l = FC.clean(s):lower():gsub(",", ".")
  if l:find("inf", 1, true) or l:find("oo", 1, true) then return l:find("-", 1, true) and -150 or 1e6 end
  local v = tonumber(l:match("[-+]?%d*%.?%d+"))
  if not v then return nil end
  if l:find("%d%s*k") or l:find("%d%s*s$") then v = v * 1000 end
  return v
end
function FC.at(tr, i, p, n)
  local ok, s = r.TrackFX_FormatParamValueNormalized(tr, i, p, n, "")
  return ok and FC.parse(s) or nil, s
end
-- parameter p in its own unit at position n; asked again only when it moved
local function value(tr, i, guid, p, n)
  local t = FC.val[guid]
  if not t then t = {}; FC.val[guid] = t end
  local c = t[p]
  local now = r.time_precise()
  if not c or c.n ~= n or now < c.t then             -- (read again for a moment: Valhalla's text can lag behind)
    local v, s = FC.at(tr, i, p, n)
    if not v and (s or "") == "" then                -- (an old VST2, or a 32 bit one, tells only the value it has now)
      s = select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, ""))
      v = FC.parse(s)
    end
    c = { n = n, v = v or 0, s = FC.clean(s or ""), t = c and c.n == n and c.t or now + 0.4 }
    t[p] = c
  end
  return c.v, c.s
end
-- the position that gives value v (the plug-in's own scale, whatever it is: halved down)
function FC.find(tr, i, p, v)
  if not FC.at(tr, i, p, 0.5) then return r.TrackFX_GetParamNormalized(tr, i, p) end   -- (it does not tell: leave it)
  local a, b = 0, 1
  for _ = 1, 18 do
    local m = (a + b) / 2
    if (FC.at(tr, i, p, m) or 0) < v then a = m else b = m end
  end
  return (a + b) / 2
end
local function undo(what) r.Undo_OnStateChangeEx2(0, "Devices: " .. what, 2, -1) end

-- (Cockos' plug-ins give a volume as a factor, 0.5 = 0 dB, and draw it as a REAPER fader, 6 dB at the end:
-- as in their own windows. Measured from their sliders, 2026-12-22, as are the powers used further on)
local FTOP = r.DB2SLIDER(20 * math.log(2, 10))
FC.FADER = {
  to = function(n) return n <= 0 and 0 or H.clamp(r.DB2SLIDER(20 * math.log(2 * n, 10)) / FTOP, 0, 1) end,
  from = function(p) return p <= 0 and 0 or H.clamp(10 ^ (r.SLIDER2DB(p * FTOP) / 20) / 2, 0, 1) end,
}
-- (a gain with 0 dB in the middle: the cuts along the fader, the boosts as they are)
FC.GAINW = {
  to = function(n) return n >= 0.5 and n or 0.5 * FC.FADER.to(n) / FC.FADER.to(0.5) end,
  from = function(p) return p >= 0.5 and p or math.min(0.5, FC.FADER.from(p * 2 * FC.FADER.to(0.5))) end,
}
---------------------------------------------------------------- the plug-ins
-- ReaEQ. Measured from renders (2026-12-21): RBJ filters, the width in octaves; a shelf's slope is
-- 1 / width^2, 1.2 at most
local REAEQ_T = { [0] = "lowshelf", "highshelf", "bell", "lowpass", "highpass", "allpass", "notch", "bandpass", "bell", "bell", "parallel" }
FC.TNAME = { lowshelf = "Low shelf", highshelf = "High shelf", bell = "Band", lowpass = "Low pass", highpass = "High pass",
  allpass = "All pass", notch = "Notch", bandpass = "Band pass", parallel = "Parallel BP", wide = "Wide band", tilt = "Tilt shelf", flattilt = "Flat tilt" }
FC.GAINED = { lowshelf = true, highshelf = true, bell = true, wide = true, tilt = true, flattilt = true }
local reaeq = { kind = "eq", types = { { "bell", 8 }, { "lowshelf", 0 }, { "highshelf", 1 }, { "highpass", 4 }, { "lowpass", 3 }, { "notch", 6 }, { "bandpass", 7 } } }
function reaeq.count(tr, i) return math.max(0, math.floor((r.TrackFX_GetNumParams(tr, i) - 4) / 3)) end
function reaeq.band(tr, i, b)                       -- type, on, the parameters of frequency, gain and width
  local _, t = r.TrackFX_GetNamedConfigParm(tr, i, "BANDTYPE" .. b - 1)
  local _, on = r.TrackFX_GetNamedConfigParm(tr, i, "BANDENABLED" .. b - 1)
  return REAEQ_T[tonumber(t) or 8] or "bell", on == "1", (b - 1) * 3, (b - 1) * 3 + 1, (b - 1) * 3 + 2
end
function reaeq.set_on(tr, i, b, on) r.TrackFX_SetNamedConfigParm(tr, i, "BANDENABLED" .. b - 1, on and "1" or "0") end
function reaeq.set_type(tr, i, b, t) r.TrackFX_SetNamedConfigParm(tr, i, "BANDTYPE" .. b - 1, tostring(t)) end
function reaeq.out(tr, i) return reaeq.count(tr, i) * 3 end
-- (a filter's alpha: sin(w) times this)
function reaeq.alpha(t, bw, A, w, sw)
  if t == "lowshelf" or t == "highshelf" then
    local s = math.min(1.2, 1 / math.max(bw, 0.05) ^ 2)
    return 0.5 * math.sqrt(math.max(0, (A + 1 / A) * (1 / s - 1) + 2))
  end
  local e = math.log(2) / 2 * math.max(bw, 0.01) * w / sw
  return (math.exp(e) - math.exp(-e)) / 2
end

-- a compressor: its parameters by name
local reacomp = { kind = "comp", p = { thr = "Threshold", ratio = "Ratio", knee = "Knee", att = "Attack", rel = "Release", rms = "RMS size",
  pre = "Pre-comp", wet = "Wet", dry = "Dry", amk = "Auto Make Up Gain", arel = "Auto Release" },
  -- (a language pack can translate the names: then by their places, which never moved)
  at = { thr = 0, ratio = 1, att = 2, rel = 3, pre = 4, dry = 10, wet = 11, rms = 13, knee = 14, amk = 15, arel = 16 }, least = 17,
  knobs = { { "thr", "Thresh", "light", 0.5, FC.FADER }, { "ratio", "Ratio", "light", 0.0303, 4 }, { "knee", "Knee", "mid", 0 }, { "att", "Attack", "light", 0.006, 3 },
    { "rel", "Release", "light", 0.02, 3 }, { "rms", "RMS", "dark", 0.005, 3.4 }, { "dry", "Dry", "dark", 0, FC.FADER }, { "wet", "Wet", "dark", 0.5, FC.FADER } },
  keys = { { "arel", "AUTO REL", "Auto release: the release follows the signal" }, { "amk", "MAKE-UP", "Auto make-up: the level the compression takes off comes back" } } }

-- (which plug-in it is: its file, so a renamed one is found too)
FC.MAPS = { { "reaeq", reaeq }, { "reacomp", reacomp } }
function FC.get(tr, i, guid)
  local c = FC.cache[guid]
  if c ~= nil then return c end
  if r.TrackFX_GetOffline and r.TrackFX_GetOffline(tr, i) then return false end   -- (asked again once it is online)
  c = false
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
  local _, ty = r.TrackFX_GetNamedConfigParm(tr, i, "fx_type")
  id = ok and id:lower():match("([^/\\]*)$") or ""
  if ty:find("^VST") or ty:find("^CLAP") and id:find("^audio%.") then
    for _, e in ipairs(FC.MAPS) do
      if id:match("^" .. e[1] .. "[%._<(]") then c = { map = e[2] } break end
    end
  end
  if c and c.map.p then                             -- (all of its names must be there, else the plain list)
    c.p = {}
    local first = {}
    for p = 0, math.min(c.map.max or 1e9, r.TrackFX_GetNumParams(tr, i)) - 1 do
      local n = select(2, r.TrackFX_GetParamName(tr, i, p, ""))
      if not first[n] then first[n] = p end
    end
    for k, n in pairs(c.map.p) do
      c.p[k] = first[n]
      if not c.p[k] and c.map.at and r.TrackFX_GetNumParams(tr, i) >= c.map.least then c.p[k] = c.map.at[k] end
      if not c.p[k] then c = false break end
    end
  end
  if c and c.map.ok and not c.map.ok(tr, i) then c = false end
  FC.cache[guid] = c
  return c
end
-- does this file (as REAPER's lists write it: spaces and hyphens may be underscores) have a panel of ours
function FC.has(file, fmt)
  if fmt ~= "VST" and fmt ~= "VST3" and fmt ~= "CLAP" then return false end
  local f = (file or ""):lower():match("([^/\\]*)$"):match("^%s*(.*)$")
  local g = f:gsub("_", " ")
  for _, e in ipairs(FC.MAPS) do
    local clap = e[1]:find("^audio%%%.") ~= nil
    if clap == (fmt == "CLAP") then
      local p = "^" .. e[1] .. "[%._<(]"
      if (f .. "."):match(p) or (g .. "."):match((p:gsub("%%%-", "[- ]"))) then return true end
    end
  end
  return false
end
FC.W = { eq = 420, comp = 430, delay = 600, lim = 500 }
function FC.width(c) return c.map.w or FC.W[c.map.kind] end

---------------------------------------------------------------- drawing help
local function poly(dl, t, n, col, th)
  if n < 2 then return end
  local a = FC.arr[n]
  if not a then a = r.new_array(n * 2); FC.arr[n] = a end
  a.copy(t, 1, n * 2, 1)
  r.ImGui_DrawList_AddPolyline(dl, a, col, 0, th)
end
function FC.fill(dl, t, n, col)                    -- (a shape of n points, hollow or not)
  local a = FC.arr[n]
  if not a then a = r.new_array(n * 2); FC.arr[n] = a end
  a.copy(t, 1, n * 2, 1)
  if r.ImGui_DrawList_AddConcavePolyFilled then r.ImGui_DrawList_AddConcavePolyFilled(dl, a, col) end
end
-- a line that glows: wide and faint, then narrow and bright
local function glow(dl, t, n, col, hot)
  poly(dl, t, n, al(col, 0.10), 9)
  poly(dl, t, n, al(col, 0.22), 5)
  poly(dl, t, n, hot or col, 1.8)
end
local function text(dl, x, y, s, col, bold, size)
  r.ImGui_DrawList_AddTextEx(dl, bold and FC.fb or FC.f, size or 11, x, y, col, s)
end
local TW, TWN = {}, 0
local function tw(s, bold, size)                    -- (kept: setting a font to measure is the dear part)
  local k = s .. (bold and "b" or "r") .. (size or 11)
  if TW[k] then return TW[k] end
  if TWN > 600 then TW, TWN = {}, 0 end
  r.ImGui_PushFont(ctx, bold and FC.fb or FC.f, size or 11)
  local w = r.ImGui_CalcTextSize(ctx, s)
  r.ImGui_PopFont(ctx)
  TW[k], TWN = w, TWN + 1
  return w
end
-- the spectrum of slot in the box: a yellow line over a faint light, while it is measured
function FC.spectrum(dl, key, slot, x0, x1, y0, y1)
  D.tiltkey(dl, x1, y0, y1)
  if not S.gmem then r.gmem_attach("TKBitSpec"); S.gmem = true end
  local gb = slot * 200
  S.eqhb = (S.eqhb or 0) + 1
  r.gmem_write(gb, S.eqhb)                          -- (it measures while this keeps moving)
  local sp = S.eqspec[key] or { n = -1, t = 0 }
  S.eqspec[key] = sp
  local n, now = r.gmem_read(gb + 2) or 0, r.time_precise()
  if n ~= sp.n then sp.n, sp.t = n, now end
  if now - sp.t > 0.5 then return end
  local t, q, w, h = {}, { x0, y1 }, x1 - x0, y1 - y0
  for j = 0, 127 do
    local d = (r.gmem_read(gb + 8 + j) or -150) + M.spec_lean(j)
    local sx, sy = x0 + w * (j + 0.5) / 128, y1 - M.spec_y(d) * h
    t[j * 2 + 1], t[j * 2 + 2] = sx, sy
    if j % 2 == 0 or j == 127 then q[#q + 1] = sx; q[#q + 1] = sy end
  end
  q[#q + 1] = x1; q[#q + 1] = y1
  FC.fill(dl, q, #q // 2, 0xF2DC5A1C)
  poly(dl, t, 128, 0xF2DC5AB0, 1.2)
end
local function screen(dl, x0, y0, x1, y1)           -- (dark glass with a light from above)
  r.ImGui_DrawList_AddRectFilled(dl, x0, y0, x1, y1, 0x08090BFF, 4)
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0 + 2, y0 + 1, x1 - 2, y0 + (y1 - y0) * 0.55, 0x1C2026FF, 0x1C2026FF, 0x08090B00, 0x08090B00)
end
-- the key back to the parameter list
local function listkey(dl, guid, x, y)
  if S.inbig then return end
  local hit, hov = D.nhit("##fclist", x, y, 18, 16, "Show the parameter list")
  for k = 0, 2 do r.ImGui_DrawList_AddLine(dl, x + 4, y + 4.5 + k * 4, x + 14, y + 4.5 + k * 4, hov and C.text or 0x7A7A7AFF, 1.3) end
  if hit then S.smplist[guid] = true end
end
local function knob(dl, tr, i, guid, p, id, label, sty, cx, cy, reset, bip, warp)
  local modded = (S.mods[guid] or {})[p]
  D.warp = warp                                     -- (the curve of its own slider, see D.wto)
  D.bwknob(tr, i, p, id, dl, cx, cy, 10, sty, label:lower(), function()
    local _, f = value(tr, i, guid, p, F.get_norm(tr, i, p))
    return label .. " " .. (f ~= "" and f or FC.clean((select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, "")))))
  end, reset, bip)
  D.warp = nil
  D.bwlabel(dl, cx, cy + 17, label, modded and C.mod or 0xB4B4B4FF)
end

-- whose plug-in it is: the maker's name in Bit's own letters, and a colour we picked for each (no logos, not their
-- own colours). A line along the panel in that colour, the name on top of its (first) picture
FC.MAKERS = { { "^rea", "COCKOS", 0xB4B4B4FF }, { "^tdr ", "TOKYO DAWN LABS", 0x3FB4FFFF }, { "^diva", "U-HE", 0xE56BFFFF }, { "^vital", "VITAL AUDIO", 0x8EDB3CFF },
  { "^ott", "XFER RECORDS", 0xFF6FB5FF }, { "^khs ", "KILOHEARTS", 0x2FD6A3FF }, { "^valhalla", "VALHALLA DSP", 0x9C8BFFFF }, { "^fabfilter", "FABFILTER", 0xFFB52EFF } }
for _, e in ipairs(FC.MAKERS) do FC.MAKERS[e[2]] = e[3] end
-- a picture beside its controls: in the large view under each other when there is room (the picture as wide as the
-- panel), else the picture gets the width that is left. Its right and lower edge, then the controls: x, y, width, height
function FC.split(map, x, y, w, h, need, most)
  if S.inbig and h >= need + 190 then return x + w - 6, y + h - need - 4, x + 9, y + h - need, math.min(w - 20, most), need end
  local pw = S.inbig and math.max(map.pw, math.floor(w - (map.w - map.pw) * 1.2)) or map.pw
  return x + 5 + pw, y + h - 6, x + pw + 14, y, w - pw - 21, h
end
function FC.maker(map)
  if map.maker == nil then
    map.maker = false
    for _, e in ipairs(FC.MAPS) do
      if e[2] == map then
        local id = e[1]:gsub("^audio%%%.", "")
        for _, m in ipairs(FC.MAKERS) do if id:find(m[1]) then map.maker = m break end end
        break
      end
    end
  end
  return map.maker or nil
end
FC.BAND = 13                                          -- (the height the name takes)
function FC.band(c) return c.map.bar and 24 or FC.BAND end   -- (FabFilter's: as high as their preset bar)
function FC.head(dl, c, x0, y0, x1, y1)              -- the glass with the name on it; the picture starts under that
  screen(dl, x0, y0, x1, y1)
  local m = FC.maker(c.map)
  if m then text(dl, x0 + 7, y0 + (c.map.bar and 7 or 3), m[2], 0x8C8C8CFF, true, 10) end
  return y0 + FC.band(c)
end

---------------------------------------------------------------- the EQ
local LN = math.log(1000)
local function coef(map, e, sr)
  local w = 2 * math.pi * math.min(e.fp, sr * 0.49) / sr
  local cw, sw = math.cos(w), math.sin(w)
  local A = 10 ^ ((FC.GAINED[e.t] and e.gp or 0) / 40)
  local a = sw * map.alpha(e.t, e.qp, A, w, sw)
  local b0, b1, b2, a0, a1, a2 = 1 + a, -2 * cw, 1 - a, 1 + a, -2 * cw, 1 - a      -- (all pass: flat)
  if e.t == "bell" then b0, b2, a0, a2 = 1 + a * A, 1 - a * A, 1 + a / A, 1 - a / A
  elseif e.t == "lowshelf" or e.t == "highshelf" then
    local s, q = e.t == "lowshelf" and 1 or -1, 2 * math.sqrt(A) * a
    b0, b1, b2 = A * (A + 1 - s * (A - 1) * cw + q), s * 2 * A * (A - 1 - s * (A + 1) * cw), A * (A + 1 - s * (A - 1) * cw - q)
    a0, a1, a2 = A + 1 + s * (A - 1) * cw + q, -s * 2 * (A - 1 + s * (A + 1) * cw), A + 1 + s * (A - 1) * cw - q
  elseif e.t == "lowpass" then b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
  elseif e.t == "highpass" then b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
  elseif e.t == "notch" then b0, b1, b2 = 1, -2 * cw, 1
  elseif e.t == "bandpass" then b0, b1, b2 = a, 0, -a end
  return b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
end
-- the curves: every band's and the sum, np points from 20 Hz to 20 kHz
function FC.curves(map, bands, np, sr, old)
  if map.curves then return map.curves(bands, np) end
  local out = { sum = {}, b = {}, sg = {}, np = np }
  for k = 1, np do out.sum[k] = 0 end
  for n, e in ipairs(bands) do
    if e.on and map.db then
      local was = old and old.np == np and e.sg and old.sg[n] == e.sg and old.b[n]      -- (only the band that moved is worked out again)
      local t = was or {}
      out.sg[n] = e.sg
      for k = 1, np do
        if not was then t[k] = map.db(e, 20 * 1000 ^ ((k - 1) / (np - 1))) end
        if not e.side then out.sum[k] = out.sum[k] + t[k] end   -- (the sum: what left and right both get)
      end
      out.b[n] = t
    elseif e.on and e.t ~= "parallel" then
      local b0, b1, b2, a1, a2 = coef(map, e, sr)
      local t = {}
      for k = 1, np do
        local w = 2 * math.pi * math.min(20 * 1000 ^ ((k - 1) / (np - 1)), sr * 0.499) / sr
        local c1, s1 = math.cos(w), math.sin(w)
        local c2, s2 = 2 * c1 * c1 - 1, 2 * s1 * c1
        local nr, ni = b0 + b1 * c1 + b2 * c2, b1 * s1 + b2 * s2
        local dr, di = 1 + a1 * c1 + a2 * c2, a1 * s1 + a2 * s2
        t[k] = 10 * math.log(math.max(nr * nr + ni * ni, 1e-15) / math.max(dr * dr + di * di, 1e-15), 10)
        out.sum[k] = out.sum[k] + t[k]
      end
      out.b[n] = t
    end
  end
  return out
end
function FC.eq(c, tr, i, guid, x, y, w, h, dl)
  local map, live = c.map, r.TrackFX_GetEnabled(tr, i)
  local mods = S.mods[guid] or {}
  local sr = tonumber((select(2, r.GetAudioDeviceInfo("SRATE", "")))) or 48000
  if sr < 8000 then sr = 48000 end
  local nb = map.count(tr, i)
  local bands, sig = {}, { sr }
  local big = 0
  for b = 1, nb do
    local idle = map.used and not map.used(tr, i, b)
    local t, on, pf, pg, pq, name, sl = map.band(tr, i, b, idle)
    local e = { t = t, on = on, pf = pf, pg = pg, pq = pq, name = name or tostring(b), sl = sl, idle = idle, col = HUES[(b - 1) % #HUES + 1] }
    local function vp(kind, p, none)                 -- (as it is set, and as it plays: a modulator moves it)
      if not p or idle then return none, none end
      local n = F.get_norm(tr, i, p)
      local v = map.val and map.val[kind](n) or (value(tr, i, guid, p, n))
      if not mods[p] then return v, v end
      n = F.played(tr, i, p)
      return v, map.val and map.val[kind](n) or FC.at(tr, i, p, n) or v
    end
    e.f, e.fp = vp("f", pf, 1000)
    e.g, e.gp = vp("g", pg, 0)
    e.q, e.qp = vp("q", pq, 1)
    bands[b] = e
    if on and FC.GAINED[t] then big = math.max(big, math.abs(e.g)) end
    sig[#sig + 1] = on and ("%s%.1f/%.1f/%.2f/%d"):format(t, e.fp, e.gp, e.qp, sl or 0) .. (map.more and map.more(tr, i, b, e) or "") or "-"
    e.sg = sig[#sig]
  end
  local function setv(kind, p, v) F.set_norm(tr, i, p, map.inv and map.inv[kind] and map.inv[kind](v) or FC.find(tr, i, p, v)) end
  local sel = FC.sel[guid]
  if not sel or not bands[sel] or bands[sel].idle then
    sel = 1
    for b = nb, 1, -1 do if not bands[b].idle then sel = b end end
    for b = 1, nb do if bands[b].on then sel = b break end end
    FC.sel[guid] = sel
  end
  -- the screen
  local gx0, gx1, gy0, gy1 = x + 5, x + w - 5, y + 5 + FC.band(c), y + h - 60
  local gw, gh = gx1 - gx0, math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local rg = S.fceq and S.fceq.g == guid and S.fceq.rg or (big > 23 and 36 or big > 11 and 24 or 12)   -- (held while you drag)
  local mid = gy0 + gh / 2
  local ph = gh / 2 - 6
  local function fx(f) return gx0 + gw * math.log(H.clamp(f, 20, 20000) / 20) / LN end
  local function dy(d) return mid - H.clamp(d / rg, -1.3, 1.3) * ph end
  FC.head(dl, c, gx0, gy0 - FC.band(c), gx1, gy1)
  if map.tabs then map.tabs({ guid = guid, col = live and map.col or 0x7A7A7AFF }, dl, gx0 + 84, gy0 - 21)
  elseif map.bar then FC.VP.bar({ tr = tr, i = i, guid = guid, col = live and map.col or 0x7A7A7AFF }, dl, gx0 + 84, gy0 - 21, math.min(260, gw - 120)) end
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
    local lx = fx(f)
    r.ImGui_DrawList_AddLine(dl, lx, gy0, lx, gy1, 0xFFFFFF0C, 1)
    if f == 100 or f == 1000 or f == 10000 then text(dl, lx + 3, gy1 - 13, f == 100 and "100" or f == 1000 and "1k" or "10k", 0xFFFFFF48, false, 10) end
  end
  for _, d in ipairs({ -1, -0.5, 0.5, 1 }) do
    local ly = dy(d * rg)
    r.ImGui_DrawList_AddLine(dl, gx0, ly, gx1, ly, 0xFFFFFF0C, 1)
    if math.abs(d) < 1 then
      local s = map.glab and map.glab(d * rg) or ("%+d"):format(math.floor(d * rg))
      text(dl, gx1 - tw(s, false, 10) - 4, ly + 1, s, 0xFFFFFF48, false, 10)
    end
  end
  r.ImGui_DrawList_AddLine(dl, gx0, mid, gx1, mid, 0xFFFFFF26, 1)
  -- the spectrum of what comes out, when it is switched on
  local sm = M.specm(tr, guid)
  if sm and live then FC.spectrum(dl, guid, M.eq_slot(tr, sm, r.TrackFX_GetFXGUID(tr, sm), 0), gx0, gx1, gy0, gy1) end
  -- the curves, worked out again only when something moved
  local np = math.floor(gw / (gw > 500 and 4.5 or 3)) + 1
  sig[#sig + 1] = np
  sig = table.concat(sig, "|")
  local ck = S.inbig and guid .. "L" or guid        -- (the large view has a curve of its own size)
  local cv = FC.curve[ck]
  if not cv or cv.sig ~= sig then cv = FC.curves(map, bands, np, sr, cv); cv.sig = sig; FC.curve[ck] = cv end
  local step = gw / (np - 1)
  local hot = FC.hov and FC.hov.g == guid and FC.hov.b
  -- (each band: a soft light between its curve and 0 dB, the chosen one brighter)
  for b, e in ipairs(bands) do
    local t = cv.b[b]
    if t then
      local col = live and e.col or 0x8A8A8AFF
      if b ~= sel then                               -- (one flat shape: a single call)
        local k0, k1 = 1, np                       -- (only where it does something, every other point)
        while k0 < np and math.abs(t[k0 + 1]) < 0.06 do k0 = k0 + 1 end
        while k1 > k0 and math.abs(t[k1 - 1]) < 0.06 do k1 = k1 - 1 end
        if k1 - k0 > 1 then
          local q = { gx0 + (k0 - 1) * step, mid }
          for k = k0, k1, 2 do q[#q + 1] = gx0 + (k - 1) * step; q[#q + 1] = dy(t[k]) end
          if (k1 - k0) % 2 == 1 then q[#q + 1] = gx0 + (k1 - 1) * step; q[#q + 1] = dy(t[k1]) end
          q[#q + 1] = gx0 + (k1 - 1) * step; q[#q + 1] = mid
          local m = #q // 2
          if t[(k0 + k1) // 2] < 0 or t[k0] + t[k1] < -0.1 then      -- (under 0 dB: the other way round, clockwise is a must)
            for k = 1, m // 2 do
              local o = m + 1 - k
              q[k * 2 - 1], q[k * 2], q[o * 2 - 1], q[o * 2] = q[o * 2 - 1], q[o * 2], q[k * 2 - 1], q[k * 2]
            end
          end
          FC.fill(dl, q, m, al(col, b == hot and 0.26 or 0.12))
        end
      else
      local a = 0.42
      local cm, c0 = al(col, a), al(col, a * 0.12)
      for k = 1, np - 1 do
        local v = (t[k] + t[k + 1]) / 2
        if v > 0.05 or v < -0.05 then
          local yy = dy(v)
          local xa = gx0 + (k - 1) * step
          if v > 0 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, xa, yy, xa + step, mid, cm, cm, c0, c0)
          else r.ImGui_DrawList_AddRectFilledMultiColor(dl, xa, mid, xa + step, yy, c0, c0, cm, cm) end
        end
      end
      end
    end
  end
  local pt = {}
  if bands[sel] and cv.b[sel] and live then
    for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + (k - 1) * step, dy(cv.b[sel][k]) end
    poly(dl, pt, np, al(bands[sel].col, 0.65), 1.2)
  end
  if map.range and bands[sel] and bands[sel].on and live then   -- (how far the dynamics may take the chosen band)
    if not cv.r or cv.rb ~= sel then cv.r, cv.rb = map.range(bands[sel], np) or false, sel end
    if cv.r then
      for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + (k - 1) * step, dy(cv.r[k]) end
      poly(dl, pt, np, al(bands[sel].col, 0.38), 1.2)
    end
  end
  for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + (k - 1) * step, dy(cv.sum[k]) end
  glow(dl, pt, np, live and (map.col or C.accent) or 0x707070FF, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local function sum_at(f, b) return (bands[b].side and cv.b[b] or cv.sum)[H.clamp(math.floor((fx(f) - gx0) / step + 1.5), 1, np)] end
  -- the bands' dots
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near, nd
  for b, e in ipairs(bands) do
    if e.on then
      e.x, e.y = e.pf and fx(e.f) or gx1 - 14, H.clamp(dy(FC.GAINED[e.t] and e.g or sum_at(e.f, b)), gy0 + 9, gy1 - 9)
      local d = (e.x - mx) ^ 2 + (e.y - my) ^ 2
      if d < 144 and (not nd or d < nd) then near, nd = b, d end
      if e.pf and mods[e.pf] or e.pg and mods[e.pg] then                -- (where the modulation has it now)
        r.ImGui_DrawList_AddCircle(dl, e.pf and fx(e.fp) or gx1 - 14, H.clamp(dy(FC.GAINED[e.t] and e.gp or sum_at(e.fp, b)), gy0 + 9, gy1 - 9), 8, C.mod, 20, 1.5)
      end
    end
  end
  for pass = 1, 2 do
    for b, e in ipairs(bands) do
      if e.on and (b == sel) == (pass == 2) then
        local col = live and e.col or 0x8A8A8AFF
        local rr = (b == sel or b == hot) and 7.5 or 6.5
        r.ImGui_DrawList_AddCircleFilled(dl, e.x, e.y, rr + 6, al(col, b == sel and 0.22 or 0.10), 24)
        r.ImGui_DrawList_AddCircleFilled(dl, e.x, e.y, rr, col, 24)
        r.ImGui_DrawList_AddCircle(dl, e.x, e.y, rr, b == sel and 0xFFFFFFFF or 0x00000080, 24, 1.5)
        local s = e.name
        if map.dyn then                              -- (a dynamic band: a dotted ring)
          local pd = map.dyn(b)
          if e.dyn or pd and r.TrackFX_GetParamNormalized(tr, i, pd) > 0.2 then
            for z = 0, 7 do
              r.ImGui_DrawList_PathArcTo(dl, e.x, e.y, rr + 3.5, z * math.pi / 4, z * math.pi / 4 + 0.45, 4)
              r.ImGui_DrawList_PathStroke(dl, col, 0, 1.6)
            end
          end
        end
        text(dl, e.x - tw(s, true, 10) / 2, e.y - 6, s, 0x101010FF, true, 10)
      end
    end
  end
  -- what the chosen band is, in words
  local e = bands[sel]
  if e and e.idle then e = nil; text(dl, gx0 + 8, gy0 + 5, "Double-click: a band", 0x8A8A8AFF, true, 12) end
  if e then
    local s = ("%s  %s%s"):format(FC.TNAME[e.t] .. (e.say or "") .. (e.sl and " " .. map.slopes[e.sl + 1][1] or ""), e.pf and U.fmt_hz(e.f) or "", FC.GAINED[e.t] and "  " .. (map.glab and map.glab(e.g) or ("%+.1f dB"):format(e.g)) or "") .. (e.on and "" or "  (off)")
    text(dl, gx0 + 8, gy0 + 5, s, e.on and live and e.col or 0x8A8A8AFF, true, 12)
  end
  r.ImGui_DrawList_PopClipRect(dl)
  -- the mouse in it
  if not map.tabs then listkey(dl, guid, gx1 - 21, map.bar and gy0 - 21 or gy0 - 10) end
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fceq", gw - 24, gh)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  if hov and near then FC.hov = { g = guid, b = near } elseif FC.hov and FC.hov.g == guid then FC.hov = nil end
  local shf, _, alt = H.mods()
  if r.ImGui_IsItemActivated(ctx) and near then
    FC.sel[guid], sel = near, near
    local b = bands[near]
    S.fceq = { g = guid, b = near, ox = mx - b.x, oy = my - b.y, q = b.pq and F.get_norm(tr, i, b.pq), rg = rg }
  end
  local a = S.fceq
  if a and a.g == guid and bands[a.b] then
    if act then
      local dx, ddy = r.ImGui_GetMouseDelta(ctx)
      local b = bands[a.b]
      if shf then a.ox, a.oy = a.ox + dx * 0.9, a.oy + ddy * 0.9 end
      if alt or not FC.GAINED[b.t] then             -- (the width: Alt, or up / down of a band without gain)
        if ddy ~= 0 and a.q then a.q = H.clamp(a.q - (map.qsign or -1) * ddy / gh * (shf and 0.1 or 1), 0.005, 1); F.set_norm(tr, i, b.pq, a.q); S.drag = "EQ band" end
      elseif ddy ~= 0 then
        setv("g", b.pg, H.clamp((mid - (my - a.oy)) / ph, -1, 1) * rg); S.drag = "EQ band"
      end
      if dx ~= 0 and b.pf and not alt then
        setv("f", b.pf, 20 * 1000 ^ H.clamp((mx - a.ox - gx0) / gw, 0, 1)); S.drag = "EQ band"
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then undo("EQ band") end
      S.fceq, S.drag = nil, nil
    end
  end
  if hov and not act then
    local wh = r.ImGui_GetMouseWheel(ctx)
    if near and bands[near].pq and wh and wh ~= 0 then
      local p = bands[near].pq
      F.set_norm(tr, i, p, H.clamp(F.get_norm(tr, i, p) + (map.qsign or -1) * wh * (shf and 0.005 or 0.03), 0.005, 1))
      if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
    end
    if near then
      local b = bands[near]
      r.ImGui_SetTooltip(ctx, "Drag: " .. (b.pf and "frequency" or "gain") .. (not b.pq and "" or FC.GAINED[b.t] and " and gain, Alt+drag or wheel: width" or ", up / down or wheel: width")
        .. " (Shift: fine)\n" .. (b.pg and "Double-click: " .. (map.zero or "0 dB") .. ", right-click" or "Right-click") .. ": type, on / off")
      if r.ImGui_IsMouseClicked(ctx, 1) then FC.sel[guid], sel = near, near; r.ImGui_OpenPopup(ctx, "##fctype") end
      if r.ImGui_IsMouseDoubleClicked(ctx, 0) and FC.GAINED[bands[near].t] then
        setv("g", bands[near].pg, 0); undo("EQ band " .. (map.zero or "0 dB"))
      end
    elseif r.ImGui_IsMouseDoubleClicked(ctx, 0) then   -- (an empty spot: the first band that is off comes here)
      local free
      for b = 1, nb do if not bands[b].on and (not map.free or map.free(b)) then free = b break end end
      if free then
        local b = bands[free]
        if map.fresh then map.fresh(tr, i, free) end
        map.set_type(tr, i, free, map.types[1][2])
        setv("f", b.pf, 20 * 1000 ^ H.clamp((mx - gx0) / gw, 0, 1))
        setv("g", b.pg, H.clamp((mid - my) / ph, -1, 1) * rg)
        map.set_on(tr, i, free, true)
        FC.sel[guid], sel = free, free
        undo("EQ add band")
      else H.say(map.used and ("all %d bands are in use"):format(nb) or map.free and "all four bands are in use" or "all bands are in use: add one in the plug-in's own window") end
    end
  end
  -- under it: the bands, the chosen one's type and knobs
  local by = gy1 + 6
  local shown = nil
  if map.used then                                  -- (only the bands in use: eight keys, the chosen one always among them)
    shown = {}
    local us, at = {}, 1
    for b, o in ipairs(bands) do if not o.idle then us[#us + 1] = b; if b == sel then at = #us end end end
    local k0 = H.clamp(at - 4, 0, math.max(0, #us - 8))
    for k = 1, math.min(8, #us) do shown[us[k0 + k]] = k end
    local ax = x + 17 + math.min(8, #us) * 21
    local hit, ho = D.nhit("##fcadd", ax - 10, by, 20, 20, "Add a band (or double-click in the picture)")
    r.ImGui_DrawList_AddCircle(dl, ax, by + 10, 8, ho and 0xE6E6E6FF or 0x7A7A7AFF, 24, 1.3)
    r.ImGui_DrawList_AddLine(dl, ax - 4, by + 10, ax + 4, by + 10, ho and 0xE6E6E6FF or 0x9A9A9AFF, 1.4)
    r.ImGui_DrawList_AddLine(dl, ax, by + 6, ax, by + 14, ho and 0xE6E6E6FF or 0x9A9A9AFF, 1.4)
    if hit then
      local free
      for b = 1, nb do if bands[b].idle then free = b break end end
      if free then map.fresh(tr, i, free); map.set_on(tr, i, free, true); FC.sel[guid] = free; undo("EQ add band") else H.say(("all %d bands are in use"):format(nb)) end
    end
  end
  for b, o in ipairs(bands) do
    if shown and shown[b] or not shown and b <= 8 then
      local cx, cy = x + 17 + ((shown and shown[b] or b) - 1) * 21, by + 10
      local hit, ho = D.nhit("##fcb" .. b, cx - 10, cy - 10, 20, 20, (o.t == "wide" and "Wide band: the whole signal" or o.sl and FC.TNAME[o.t] or "Band " .. b) .. (o.on and "" or " (off)") .. "\nClick: choose, double-click: on / off")
      r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 8.5, o.on and (b == sel and o.col or al(o.col, ho and 0.55 or 0.32)) or (ho and 0x383838FF or 0x2A2A2AFF), 24)
      if b == sel then r.ImGui_DrawList_AddCircle(dl, cx, cy, 9.5, o.on and 0xFFFFFFFF or 0x9A9A9AFF, 24, 1.3) end
      local s = o.name
      text(dl, cx - tw(s, true, 11) / 2, cy - 7, s, o.on and (b == sel and 0x101010FF or 0xE6E6E6FF) or 0x7A7A7AFF, true, 11)
      if hit then FC.sel[guid] = b end
      if ho and r.ImGui_IsMouseDoubleClicked(ctx, 0) then map.set_on(tr, i, b, not o.on); undo("EQ band on / off") end
      if ho and r.ImGui_IsMouseClicked(ctx, 1) then FC.sel[guid] = b; r.ImGui_OpenPopup(ctx, "##fctype") end
    end
  end
  if e then
    if D.nbtn(dl, "##fcon", x + 8, by + 27, 30, 18, e.on and "ON" or "OFF", e.on, e.col, "This band on / off") then
      map.set_on(tr, i, sel, not e.on); undo("EQ band on / off")
    end
    if D.nbtn(dl, "##fcty", x + 42, by + 27, 82, 18, e.sl and map.slopes[e.sl + 1][1] or FC.TNAME[e.t], false, e.col, e.sl and "How steep it is" or "The band's type") and e.t ~= "wide" then r.ImGui_OpenPopup(ctx, "##fctype") end
    if D.nbtn(dl, "##fcsp", x + 128, by + 27, 40, 18, "SPEC", sm ~= nil, 0xF2DC5AFF, sm and "The spectrum of what comes out of the EQ (only measured while you see it)\nClick: off, and its TK Bit Spectrum goes from the track's FX"
      or "Click: the spectrum of what comes out of the EQ, behind the curve\n(puts a small TK Bit Spectrum right after this EQ in the track's FX; it leaves the sound alone)") then
      H.later(function() M.specm_set(tr, guid, not M.specm(tr, guid)) end)
    end
    if map.drop and D.nbtn(dl, "##fcdel", x + 172, by + 27, 30, 18, "DEL", false, e.col, "Take this band away") then
      map.drop(tr, i, sel); FC.sel[guid] = nil; undo("EQ delete band")
    end
    if map.row then map.row(tr, i, guid, e, sel, x, by, w, dl) else
    local kx, ky = x + w - 190, by + 16
    knob(dl, tr, i, guid, e.pf, "##fcf", "Freq", "light", kx, ky, 0.476, false)
    if FC.GAINED[e.t] then knob(dl, tr, i, guid, e.pg, "##fcg", "Gain", "light", kx + 50, ky, 0.5, true, FC.GAINW) end
    knob(dl, tr, i, guid, e.pq, "##fcq", "Width", "light", kx + 100, ky, 0.5, false)
    local po = map.out(tr, i)
    r.ImGui_DrawList_AddLine(dl, kx + 129, by + 4, kx + 129, by + 44, 0x3A3A3AFF, 1)
    if po then knob(dl, tr, i, guid, po, "##fco", "Output", "dark", kx + 160, ky, 0.5, true, FC.GAINW) end
    end
  end
  if map.foot then map.foot(tr, i, guid, x, by, w, dl) end
  if r.ImGui_BeginPopup(ctx, "##fctype") then
    sel = FC.sel[guid] or sel
    U.text_col(C.dim, bands[sel].name:find("%d") and "Band " .. sel or FC.TNAME[bands[sel].t])
    r.ImGui_Separator(ctx)
    for _, t in ipairs(map.types_of and map.types_of(sel) or map.types) do
      if U.mi(FC.TNAME[t[1]] or t[1], nil, map.type_is and map.type_is(bands[sel], t) or not map.type_is and bands[sel].t == t[1]) then map.set_type(tr, i, sel, t[2]); undo("EQ band type") end
    end
    r.ImGui_Separator(ctx)
    if bands[sel].t ~= "wide" and U.mi("Band on", nil, bands[sel].on) then map.set_on(tr, i, sel, not bands[sel].on); undo("EQ band on / off") end
    if map.drop and U.mi("Delete band") then map.drop(tr, i, sel); FC.sel[guid] = nil; undo("EQ delete band") end
    r.ImGui_EndPopup(ctx)
  end
end

---------------------------------------------------------------- the compressor
-- the reduction (dB, positive) at o dB over the threshold. ReaComp's knee, measured from renders
-- (2026-12-21): it starts and ends the whole knee value under and over the threshold
function FC.gr(o, ratio, knee)
  local s = 1 - 1 / math.max(ratio, 1)
  local d = math.max(o, 0)
  if knee > 0.05 and math.abs(o) < knee then
    d = d + 20 * math.log((1 + 10 ^ (-math.abs(o) / 20)) / (1 + 10 ^ (-knee / 20)), 10)
  end
  return s * d
end
local pickkey, key
function FC.comp(c, tr, i, guid, x, y, w, h, dl)
  local P, map, live = c.p, c.map, r.TrackFX_GetEnabled(tr, i)
  local function v(k) return (value(tr, i, guid, P[k], F.played(tr, i, P[k]))) end
  local sh = map.shape and map.shape(tr, i, P, v)      -- (a gate: its own curve, thresholds and all)
  local thr, ratio, knee = sh and sh.thr or v("thr"), sh and sh.ratio or v("ratio"), P.knee and v("knee") or 0
  local COL = live and (map.col or C.accent) or 0x7A7A7AFF
  local most = P.range and v("range")
  local gr = sh and function(o) return sh.g(o + thr) end or map.gr and function(o, a, b) return map.gr(o, a, b, most) end or FC.gr
  local ok, gs = r.TrackFX_GetNamedConfigParm(tr, i, "GainReduction_dB")
  local gnow = live and ok and math.abs(tonumber(gs) or 0) or 0
  local gy0, gy1 = y + 5 + FC.band(c), y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  ---------------- the curve: in (across) and out (up), -60 to 0 dB
  local gx0 = x + 5
  local gx1 = gx0 + math.min(gh, S.inbig and math.max(170, w * 0.4) or 170)
  local gw = gx1 - gx0
  FC.head(dl, c, gx0, gy0 - FC.band(c), gx1, gy1)
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  local function px(d) return gx0 + gw * (d + 60) / 60 end
  local function py(d) return gy1 - gh * (d + 60) / 60 end
  for d = -48, -12, 12 do
    r.ImGui_DrawList_AddLine(dl, px(d), gy0, px(d), gy1, 0xFFFFFF0C, 1)
    r.ImGui_DrawList_AddLine(dl, gx0, py(d), gx1, py(d), 0xFFFFFF0C, 1)
  end
  r.ImGui_DrawList_AddLine(dl, gx0, gy1, gx1, gy0, 0xFFFFFF26, 1)
  -- (what is taken off: a light between the curve and the diagonal)
  local pt, np = {}, 61
  for k = 0, np - 1 do
    local d = -60 + k
    pt[k * 2 + 1], pt[k * 2 + 2] = px(d), py(d - gr(d - thr, ratio, knee))
  end
  for k = 0, np - 2 do
    local d = -59.5 + k
    local g = gr(d - thr, ratio, knee)
    if g > 0.1 then
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(d - 0.5), py(d), px(d + 0.5), py(d - g), al(COL, 0.05), al(COL, 0.05), al(COL, 0.38), al(COL, 0.38))
    elseif g < -0.1 then                             -- (made louder)
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(d - 0.5), py(d - g), px(d + 0.5), py(d), al(COL, 0.38), al(COL, 0.38), al(COL, 0.05), al(COL, 0.05))
    end
  end
  local tx = px(H.clamp(thr, -60, 0))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx - 7, gy0, tx, gy1, al(COL, 0), al(COL, 0.16), al(COL, 0.16), al(COL, 0))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx, gy0, tx + 7, gy1, al(COL, 0.16), al(COL, 0), al(COL, 0), al(COL, 0.16))
  r.ImGui_DrawList_AddLine(dl, tx, gy0, tx, gy1, al(COL, 0.8), 1.2)
  if sh and sh.from and sh.from < thr - 0.05 then r.ImGui_DrawList_AddRectFilled(dl, px(sh.from), gy0, tx, gy1, al(COL, 0.12)) end
  glow(dl, pt, np, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  -- (the dot: how loud it is now, worked back from the reduction; only while it reduces)
  if gnow > 0.1 and ratio > 1.01 then
    local a, b = -60, 12
    if sh and sh.dir < 0 then a, b = 12, -60 end      -- (a gate takes off more the softer it is)
    for _ = 1, 16 do
      local m = (a + b) / 2
      if math.abs(gr(m - thr, ratio, knee)) < gnow then a = m else b = m end
    end
    local d = math.min(0, (a + b) / 2)
    local cx, cy = px(d), py(d - gr(d - thr, ratio, knee))
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 11, al(COL, 0.25), 24)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 5, 0xFFFFFFFF, 20)
  end
  text(dl, gx0 + 7, gy0 + 5, thr < -149 and "-inf dB" or ("%.1f dB"):format(thr), COL, true, 12)
  text(dl, gx0 + 7, gy0 + 19, sh and sh.say or ratio > 1000 and "inf : 1" or ("%.1f : 1"):format(ratio), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fccomp", gw, gh)
  if r.ImGui_IsItemActive(ctx) then
    local mx = r.ImGui_GetMousePos(ctx)
    local dx, ddy = r.ImGui_GetMouseDelta(ctx)
    local a = S.fccomp
    if not a or a.g ~= guid then
      a = { g = guid, ox = mx - tx, s = 1 - 1 / math.max(1, ratio), n = sh and (sh.warp and sh.warp.to or tonumber)(F.get_norm(tr, i, P[sh.kr])) }
      S.fccomp = a
    end
    local fine = H.mods()
    local function to(k, v) return map.inv and map.inv[k] and map.inv[k](v) or FC.find(tr, i, P[k], v) end
    if fine then a.ox = a.ox + dx * 0.9 end
    if sh then
      if dx ~= 0 then F.set_norm(tr, i, P[sh.kt], sh.tn and sh.tn(H.clamp((mx - a.ox - gx0) / gw, 0, 1) * 60 - 60) or H.clamp(1 - (H.clamp((mx - a.ox - gx0) / gw, 0, 1) * 60 - 60) / sh.lo, 0, 1)); S.drag = "threshold and ratio" end
      if ddy ~= 0 then
        a.n = H.clamp(a.n + (sh.sg or sh.kr == "rau" and -1 or 1) * ddy / gh * (fine and 0.1 or 1), 0, 1)
        F.set_norm(tr, i, P[sh.kr], sh.warp and sh.warp.from(a.n) or a.n); S.drag = "threshold and ratio"
      end
      dx, ddy = 0, 0
    end
    if dx ~= 0 then
      F.set_norm(tr, i, P.thr, to("thr", H.clamp((mx - a.ox - gx0) / gw, 0, 1) * 60 - 60)); S.drag = "threshold and ratio"
    end
    if ddy ~= 0 then                                -- (by slope, so it goes evenly from 1:1 to a limiter)
      a.s = H.clamp(a.s + ddy / gh * (fine and 0.1 or 1), 0, 0.99)
      F.set_norm(tr, i, P.ratio, to("ratio", 1 / (1 - a.s))); S.drag = "threshold and ratio"
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo(sh and sh.what or "threshold and ratio") end
    S.fccomp, S.drag = nil, nil
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, sh and sh.tip or "In (across) and out (up), -60 to 0 dB, without the make-up\nDrag left / right: threshold, up / down: ratio (Shift: fine)")
  end
  FC.reduction(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, ok, gnow, COL)
end
-- the right half: the reduction through time, from the top; the meter, the knobs and the keys
function FC.reduction(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, ok, gnow, COL)
  local map, live, gh, pt = c.map, r.TrackFX_GetEnabled(tr, i), gy1 - gy0, {}
  if map.side then                                   -- (one that does not tell its reduction: a picture of its own)
    map.side(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, COL)
    return FC.under(c, tr, i, guid, x, w, dl, gy1, COL)
  end
  local hx0, hx1 = gx1 + 5, x + w - 31
  screen(dl, hx0, gy0 - FC.band(c), hx1, gy1)
  if map.bar then FC.VP.bar({ tr = tr, i = i, guid = guid, col = COL }, dl, hx0 + 4, gy0 - 21, math.min(240, hx1 - hx0 - 8)) end
  local n = math.max(8, math.min(400, math.floor((hx1 - hx0) / 2)))
  local hs = M.hist(guid .. "fc", 0, 0, gnow, n)
  local top = 0
  for k = 0, n - 1 do top = math.max(top, hs.c[k]) end
  local rg = map.deep and top > 23.5 and 60 or top > 11.5 and 24 or top > 5.5 and 12 or 6
  c.rg = (c.rg or rg) + (rg - (c.rg or rg)) * 0.12     -- (the scale glides)
  local function gy(g) return gy0 + 2 + (gh - 6) * math.min(1, g / c.rg) end
  r.ImGui_DrawList_PushClipRect(dl, hx0, gy0, hx1, gy1, true)
  for k = 1, 3 do
    local ly = gy(rg * k / 4)
    r.ImGui_DrawList_AddLine(dl, hx0, ly, hx1, ly, 0xFFFFFF0C, 1)
    text(dl, hx0 + 5, ly - 12, ("-%g"):format(rg * k / 4), 0xFFFFFF48, false, 10)
  end
  local cw = (hx1 - hx0) / (n - 1)
  local ca, cb = al(COL, 0.03), al(COL, 0.50)
  for k = 0, n - 1 do
    local g = hs.c[(hs.i + 1 + k) % n]
    local xx = hx0 + k * cw
    pt[k * 2 + 1], pt[k * 2 + 2] = xx, gy(g)
    if g > 0.05 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, xx, gy0, xx + cw, gy(g), ca, ca, cb, cb) end
  end
  glow(dl, pt, n, COL, live and 0xFFE2CCFF or 0x9A9A9AFF)
  local s = M.grtxt(guid .. "fc", gnow)
  text(dl, hx1 - tw(s, true, 20) - 9, gy1 - 27, s, gnow > 0.05 and 0xFFFFFFFF or 0x6A6A6AFF, true, 20)
  r.ImGui_DrawList_PopClipRect(dl)
  D.nhit("##fchist", hx0, gy0, hx1 - hx0, gh, ok and "Gain reduction: the last seconds, now at the right" or "This plug-in does not tell its gain reduction")
  ---------------- the meter: the reduction now
  local mx0, mx1 = x + w - 25, x + w - 7
  listkey(dl, guid, mx0, y + 5)
  local m0 = y + 25
  r.ImGui_DrawList_AddRectFilled(dl, mx0 + 4, m0, mx1 - 4, gy1, 0x08090BFF, 2)
  local seg = math.max(1, math.floor((gy1 - m0 - 2) / 5))
  local gf = M.mfall(guid .. "fcm", gnow)
  for k = 0, seg - 1 do
    local on = gf > (map.deep and 60 or 24) * k / seg and gf > 0.05
    local cc = k < seg * 0.33 and 0xFFC24AFF or k < seg * 0.66 and 0xFF8A2BFF or 0xFF4A2BFF
    r.ImGui_DrawList_AddRectFilled(dl, mx0 + 6, m0 + 2 + k * 5, mx1 - 6, m0 + 5.5 + k * 5, on and cc or 0x1E1E1EFF, 1)
  end
  FC.under(c, tr, i, guid, x, w, dl, gy1, COL)
end
---------------- the knobs and keys
function FC.under(c, tr, i, guid, x, w, dl, gy1, COL)
  local P, map = c.p, c.map
  local ky, kn = gy1 + 22, #map.knobs
  local cols = map.kc or 1
  local st = (w - 12 - cols * 70) / kn
  for k, it in ipairs(map.knobs) do
    local nm, rs = it[1], nil
    if map.swap then nm, rs = map.swap(tr, i, P, nm) end
    knob(dl, tr, i, guid, P[nm], "##fck" .. nm, it[2], it[3], x + 5 + st * (k - 0.5), ky, rs or it[4], false, it[5])
  end
  for k, it in ipairs(map.keys) do
    local p = P[it[1]]
    local kx, y1 = x + w - 71 - (cols - 1 - (k - 1) // 2) * 70, gy1 + 9 + (k - 1) % 2 * 21
    if it.items then
      pickkey(dl, tr, i, p, "##fckk" .. k, kx, y1, 64, it.items, it[3], it[2]:lower(), COL, it.set and { cur = it.cur(tr, i, P), set = function(n) it.set(tr, i, P, n) end })
    else
      local on = r.TrackFX_GetParamNormalized(tr, i, p) >= 0.5
      if it.is then on = it.is(r.TrackFX_GetParamNormalized(tr, i, p)) end
      if D.nbtn(dl, "##fckk" .. k, kx, y1, 64, 18, it[2], on, map.col or C.accent, it[3]) then
        if it.four and not on and (r.GetMediaTrackInfo_Value(tr, "I_NCHAN") or 2) < 4 then r.SetMediaTrackInfo_Value(tr, "I_NCHAN", 4) end
        M.tset(tr, i, p, on and 0 or it.on or 1, it[2]:lower())
      end
      D.tmark(tr, i, p, "fckk" .. k, it[2], dl)
    end
  end
end

---------------------------------------------------------------- the delay
-- ReaDelay. Measured from renders (2026-12-21): a tap's time is its ms and its 8th notes together; every
-- round goes through both filters again (2nd order, Q 1); pan is a balance. A tap is 44 bytes of its state
local readelay = { kind = "delay" }
function readelay.count(tr, i) return math.max(0, math.floor((r.TrackFX_GetNumParams(tr, i) - 5) / 10)) end
function readelay.ok(tr, i)
  -- (by the taps' numbers: a language pack can translate the words)
  local function is(p, k) return (select(2, r.TrackFX_GetParamName(tr, i, p, ""))):match("^%s*(%d+)%s*:") == k end
  return r.TrackFX_GetNumParams(tr, i) % 10 == 5 and is(2, "1") and is(11, "1") and not is(12, "1")
end
-- a tap's parameters, in the order they have
readelay.P = { on = 0, ms = 1, beat = 2, fb = 3, hi = 4, lo = 5, bits = 6, width = 7, vol = 8, pan = 9 }
function readelay.at(k, what) return 2 + (k - 1) * 10 + readelay.P[what] end
readelay.wet, readelay.dry = 0, 1
readelay.MS, readelay.N8, readelay.HZ = 10000, 256, 20000      -- (what 1 is: ms, 8th notes, Hz)
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
function FC.unb64(s)
  local o, v, n = {}, 0, 0
  for c in s:gmatch("[%w%+/]") do
    v, n = v * 64 + B64:find(c, 1, true) - 1, n + 6
    if n >= 8 then n = n - 8; o[#o + 1] = string.char(v >> n & 255); v = v & ((1 << n) - 1) end
  end
  return table.concat(o)
end
function FC.b64(s)
  local o = {}
  for k = 1, #s, 3 do
    local a, b, c = s:byte(k, k + 2)
    local v = (a << 16) | ((b or 0) << 8) | (c or 0)
    for m = 3, 0, -1 do local q = v >> (6 * m) & 63; o[#o + 1] = B64:sub(q + 1, q + 1) end
    if not c then o[#o] = "=" end
    if not b then o[#o - 1] = "=" end
  end
  return table.concat(o)
end
-- the state: head (32 bytes, the number of taps at 8) and the taps; nil when it is not as we know it
function readelay.state(tr, i)
  local ok, c = r.TrackFX_GetNamedConfigParm(tr, i, "vst_chunk")
  local b = ok and FC.unb64(c) or ""
  if #b < 76 then return nil end
  local n, sz = string.unpack("<I4I4", b, 9)
  if sz ~= 44 or #b ~= 32 + n * 44 or n ~= readelay.count(tr, i) or FC.b64(b) ~= c then return nil end
  local t = {}
  for k = 1, n do t[k] = b:sub(33 + (k - 1) * 44, 32 + k * 44) end
  return b:sub(1, 32), t
end
function readelay.put(tr, i, head, t)
  r.TrackFX_SetNamedConfigParm(tr, i, "vst_chunk", FC.b64(head:sub(1, 8) .. string.pack("<I4", #t) .. head:sub(13) .. table.concat(t)))
end
-- a new tap: as tap k, half as late again
function readelay.add(tr, i, k)
  local head, t = readelay.state(tr, i)
  if not head then H.say("could not read ReaDelay's taps: add one in its own window"); return end
  local e = { string.unpack("<fffffffffff", t[k]) }
  e[3], e[4], e[2] = math.min(1, e[3] * 1.5), math.min(1, e[4] * 1.5), 1
  t[#t + 1] = string.pack("<fffffffffff", table.unpack(e, 1, 11))
  r.Undo_BeginBlock2(0)
  readelay.put(tr, i, head, t)
  r.Undo_EndBlock2(0, "Devices: add delay tap", -1)
  return #t
end
-- tap k away; not when that would put the modulation or automation of it or a later tap on another parameter
function readelay.remove(tr, i, guid, k)
  local n = readelay.count(tr, i)
  if n < 2 then return end
  for p = readelay.at(k, "on"), readelay.at(n, "pan") do
    if (S.mods[guid] or {})[p] or (S.auto[guid] or {})[p] then
      H.say("tap " .. k .. " or one after it is modulated or automated: take that off first, or switch the tap off")
      return
    end
  end
  local head, t = readelay.state(tr, i)
  if not head then H.say("could not read ReaDelay's taps: remove it in its own window"); return end
  table.remove(t, k)
  r.Undo_BeginBlock2(0)
  readelay.put(tr, i, head, t)
  r.Undo_EndBlock2(0, "Devices: remove delay tap", -1)
end

-- note lengths, in 8th notes
FC.DIV = {}
for _, d in ipairs({ { "1/32", 0.25 }, { "1/16", 0.5 }, { "1/8", 1 }, { "1/4", 2 }, { "1/2", 4 }, { "1/1", 8 } }) do
  FC.DIV[#FC.DIV + 1] = { d[1] .. " T", d[2] * 2 / 3 }
  FC.DIV[#FC.DIV + 1] = { d[1], d[2] }
  FC.DIV[#FC.DIV + 1] = { d[1] .. " D", d[2] * 1.5 }
end
function FC.divname(v)
  for _, d in ipairs(FC.DIV) do if math.abs(v - d[2]) < d[2] * 0.004 then return d[1] end end
  local s = v * 2                                    -- (sixteenths)
  if math.abs(s - math.floor(s + 0.5)) < 0.02 then return ("%d/16"):format(math.floor(s + 0.5)) end
  return ("%.2f/8"):format(v)
end
function FC.neardiv(v)
  local best, bd
  for _, d in ipairs(FC.DIV) do
    local x = math.abs(math.log(v / d[2]))
    if not bd or x < bd then best, bd = d[2], x end
  end
  return best
end
local function msfmt(ms) return ms < 1000 and ("%.0f ms"):format(ms) or ("%.2f s"):format(ms / 1000) end
local function dbfmt(a) return a < 0.00002 and "-inf dB" or ("%+.1f dB"):format(20 * math.log(a, 10)) end
local EF = { 125, 400, 1000, 2500, 5000, 9000 }      -- (where the echoes' filters are looked at)
function FC.delay(c, tr, i, guid, x, y, w, h, dl)
  local map, live = c.map, r.TrackFX_GetEnabled(tr, i)
  local mods = S.mods[guid] or {}
  local n = map.count(tr, i)
  local sel = H.clamp(FC.sel[guid] or 1, 1, math.max(1, n))
  FC.sel[guid] = sel
  local e8 = 30000 / math.max(1, r.Master_GetTempo())  -- (an 8th note in ms)
  local function v(p) return F.played(tr, i, p) end
  local wet, dry = 2 * v(map.wet), 2 * v(map.dry)
  local taps, far = {}, 60
  for k = 1, n do
    local function q(s) return v(map.at(k, s)) end
    local t = { on = q("on") >= 0.5, ms = q("ms") * map.MS, beat = q("beat") * map.N8, fb = 2 * q("fb"), vol = 2 * q("vol"), pan = q("pan"),
      hi = q("hi"), lo = q("lo"), col = HUES[(k - 1) % #HUES + 1] }
    t.t = t.ms + t.beat * e8
    if t.on then far = math.max(far, t.t * (t.fb > 0.01 and 3.2 or 1.6)) end
    taps[k] = t
  end
  local dg = S.fcdl and S.fcdl.g == guid and S.fcdl or nil
  local span = dg and dg.span
  if not span then
    span = e8 * 2
    while span < far and span < 60000 do span = span * 2 end
  end
  -- the screen: time to the right, left up and right down
  local gx0, gx1, gy0, gy1 = x + 5, x + w - 5, y + 5 + FC.BAND, y + h - 60
  local gw, gh = gx1 - gx0, math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local mid, half = gy0 + gh / 2, gh / 2 - 9
  local x0 = gx0 + 14
  local tw0 = gw - 20
  local function tx(ms) return x0 + tw0 * ms / span end
  local function ht(a) return half * math.min(1, (math.max(a, 0) / 2) ^ (1 / 3)) end   -- (the cube root: soft ones show too)
  FC.head(dl, c, gx0, gy0 - FC.BAND, gx1, gy1)
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  local q = e8 * 2                                   -- (lines on the beats, or finer / coarser)
  while q / span * tw0 < 14 do q = q * 4 end
  while q / span * tw0 > 90 do q = q / 2 end
  for k = 0, math.floor(span / q + 0.01) do
    r.ImGui_DrawList_AddLine(dl, tx(k * q), gy0, tx(k * q), gy1, k % 4 == 0 and 0xFFFFFF16 or 0xFFFFFF0A, 1)
  end
  r.ImGui_DrawList_AddLine(dl, gx0, mid, gx1, mid, 0xFFFFFF26, 1)
  text(dl, gx0 + 3, gy0 + 20, "L", 0xFFFFFF48, false, 10)
  text(dl, gx0 + 3, gy1 - 13, "R", 0xFFFFFF48, false, 10)
  local s = msfmt(span)
  text(dl, gx1 - tw(s, false, 10) - 4, gy1 - 13, s, 0xFFFFFF48, false, 10)
  -- (one echo: a bar with a glow round it, bright in the middle)
  local function bar(xx, ha, hb, col, a, wd)
    local c0, c1 = al(col, 0), al(col, 0.30 * a)
    local g = 7 * wd
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, xx - g, mid - ha, xx, mid + hb, c0, c1, c1, c0)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, xx, mid - ha, xx + g, mid + hb, c1, c0, c0, c1)
    r.ImGui_DrawList_AddRectFilled(dl, xx - wd, mid - ha, xx + wd, mid + hb, al(col, a), 1.5)
  end
  if dry > 0.0001 then bar(tx(0), ht(dry), ht(dry), 0xA8A8A8FF, live and 0.75 or 0.4, 1.3) end
  for pass = 1, 2 do                                 -- (the chosen tap last, on top)
    for k, t in ipairs(taps) do
      if t.on and t.t > 0.5 and (k == sel) == (pass == 2) then
        local col = live and t.col or 0x8A8A8AFF
        local H2, E = {}, {}
        for m, f in ipairs(EF) do
          local a = 1
          if t.hi < 0.999 then local u = f / math.max(20, t.hi * map.HZ); a = a / math.max(1e-9, (1 - u * u) ^ 2 + u * u) end
          if t.lo > 0.0005 then local u = f / (t.lo * map.HZ); a = a * u ^ 4 / math.max(1e-9, (1 - u * u) ^ 2 + u * u) end
          H2[m], E[m] = a, 1
        end
        local ba, bb = math.min(1, 2 * (1 - t.pan)), math.min(1, 2 * t.pan)
        local amp = wet * t.vol
        local pa, pb, np = {}, {}, 0
        for m = 1, 64 do
          local xx = tx(m * t.t)
          local e, top = 0, 0
          for z = 1, #EF do E[z] = E[z] * H2[z]; e = e + E[z]; if z > 4 then top = top + E[z] end end
          e = math.min(4, math.sqrt(e / #EF))
          local a = amp * e
          if xx > gx1 + 8 or a < 0.0004 then break end
          local ha, hb = ht(a * ba), ht(a * bb)
          -- (duller the more the filter took off the top)
          local dull = H.clamp(1 - math.sqrt(top / 2) / math.max(e, 1e-6), 0, 1)
          local cc = dull > 0.02 and U.mixc(col, 0x5A5148FF, dull * 0.75) or col
          bar(xx, ha, hb, cc, k == sel and 1 or 0.55, k == sel and 1.6 or 1.2)
          np = np + 1
          pa[np * 2 - 1], pa[np * 2], pb[np * 2 - 1], pb[np * 2] = xx, mid - ha, xx, mid + hb
          if m == 1 then t.x1, t.ha, t.hb = xx, ha, hb end
          amp = amp * t.fb
        end
        if np > 1 then poly(dl, pa, np, al(col, k == sel and 0.45 or 0.18), 1.2); poly(dl, pb, np, al(col, k == sel and 0.45 or 0.18), 1.2) end
      end
    end
  end
  -- the handles: a number on every tap's first echo (time and volume), a small one on the chosen tap's second (feedback)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near, nd
  for k, t in ipairs(taps) do
    if t.on then
      t.x, t.up = tx(t.t), t.pan <= 0.5
      t.y = t.up and mid - (t.ha or 0) or mid + (t.hb or 0)
      local d = (t.x - mx) ^ 2 + (t.y - my) ^ 2
      if d < 144 and (not nd or d < nd) then near, nd = k, d end
    end
  end
  local st = taps[sel]
  if st and st.on and st.t > 0.5 then
    local a2 = ht(wet * st.vol * st.fb * math.min(1, st.up and 2 * (1 - st.pan) or 2 * st.pan))
    st.x2, st.y2 = tx(2 * st.t), st.up and mid - a2 or mid + a2
    local d = (st.x2 - mx) ^ 2 + (st.y2 - my) ^ 2
    if d < 100 and (not nd or d < nd) then near, nd = 0, d end      -- (0: the feedback handle)
    r.ImGui_DrawList_AddCircleFilled(dl, st.x2, st.y2, near == 0 and 9 or 7, al(st.col, 0.25), 20)
    r.ImGui_DrawList_AddCircleFilled(dl, st.x2, st.y2, near == 0 and 5 or 4, 0x141414FF, 20)
    r.ImGui_DrawList_AddCircle(dl, st.x2, st.y2, near == 0 and 5 or 4, live and st.col or 0x8A8A8AFF, 20, 1.8)
  end
  for pass = 1, 2 do
    for k, t in ipairs(taps) do
      if t.on and (k == sel) == (pass == 2) then
        local col = live and t.col or 0x8A8A8AFF
        local rr = (k == sel or k == near) and 7.5 or 6.5
        r.ImGui_DrawList_AddCircleFilled(dl, t.x, t.y, rr + 5, al(col, k == sel and 0.22 or 0.10), 24)
        r.ImGui_DrawList_AddCircleFilled(dl, t.x, t.y, rr, col, 24)
        r.ImGui_DrawList_AddCircle(dl, t.x, t.y, rr, k == sel and 0xFFFFFFFF or 0x00000080, 24, 1.5)
        text(dl, t.x - tw(tostring(k), true, 10) / 2, t.y - 6, tostring(k), 0x101010FF, true, 10)
      end
    end
  end
  if st then
    local a = st.beat > 0.001 and FC.divname(st.beat) .. (st.ms > 0.05 and " + " .. msfmt(st.ms) or "") .. "  (" .. msfmt(st.t) .. ")" or msfmt(st.t)
    text(dl, x0 + 8, gy0 + 4, a .. (st.fb > 0.00002 and "   feedback " .. dbfmt(st.fb) or "") .. (st.on and "" or "   (off)"), st.on and live and st.col or 0x8A8A8AFF, true, 12)
  end
  r.ImGui_DrawList_PopClipRect(dl)
  listkey(dl, guid, gx1 - 21, gy0 - 10)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fcdly", gw - 24, gh)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local shf = H.mods()
  if r.ImGui_IsItemActivated(ctx) and near then
    if near > 0 then FC.sel[guid], sel = near, near end
    local t = taps[sel]
    dg = { g = guid, k = sel, fb = near == 0, span = span, ox = mx - (near == 0 and t.x2 or t.x), oy = my - (near == 0 and t.y2 or t.y) }
    S.fcdl = dg
  end
  if dg and taps[dg.k] then
    if act then
      local t = taps[dg.k]
      local dx, dyy = r.ImGui_GetMouseDelta(ctx)
      if shf then dg.ox, dg.oy = dg.ox + dx * 0.9, dg.oy + dyy * 0.9 end
      local hh = H.clamp((t.pan <= 0.5 and mid - (my - dg.oy) or (my - dg.oy) - mid) / half, 0, 1)
      local amp = 2 * hh ^ 3 / math.max(1e-6, wet * math.min(1, t.pan <= 0.5 and 2 * (1 - t.pan) or 2 * t.pan))
      if dg.fb then
        if dyy ~= 0 and t.vol * wet > 0.0001 then
          F.set_norm(tr, i, map.at(dg.k, "fb"), H.clamp(amp / t.vol, 0, 1) / 2); S.drag = "delay feedback"      -- (0 dB at most: over it, it grows)
        end
      else
        if dyy ~= 0 and wet > 0.0001 then F.set_norm(tr, i, map.at(dg.k, "vol"), H.clamp(amp, 0, 2) / 2); S.drag = "delay tap" end
        if dx ~= 0 then
          local ms = H.clamp((mx - dg.ox - x0) / tw0 * span, 1, map.MS)
          if t.beat > 0.001 and t.ms < 0.05 then     -- (in notes: on the 16ths, with Shift on the 32nds)
            local g = shf and 0.25 or 0.5
            F.set_norm(tr, i, map.at(dg.k, "beat"), H.clamp(math.max(1, math.floor(ms / e8 / g + 0.5)) * g / map.N8, 0, 1))
          else F.set_norm(tr, i, map.at(dg.k, "ms"), H.clamp((ms - t.beat * e8) / map.MS, 0, 1)) end
          S.drag = "delay tap"
        end
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then undo(S.drag) end
      S.fcdl, S.drag = nil, nil
    end
  end
  local menu
  if hov and not act then
    if near == 0 then
      r.ImGui_SetTooltip(ctx, "Feedback " .. dbfmt(st.fb) .. "\nDrag up / down (Shift: fine): how much goes round again")
    elseif near then
      r.ImGui_SetTooltip(ctx, "Tap " .. near .. "\nDrag: left / right the time, up / down the volume (Shift: fine)\nRight-click: on / off, copy, remove")
      if r.ImGui_IsMouseClicked(ctx, 1) then FC.sel[guid], sel, menu = near, near, true end
    end
  end
  -- under it: the taps
  local by = gy1 + 6
  local stp = math.min(20, 118 / (n + 1))
  for k = 1, n + 1 do
    local cx, cy = x + 16 + (k - 1) * stp, by + 10
    local o = taps[k]
    if o then
      local hit, ho = D.nhit("##fct" .. k, cx - stp / 2, cy - 10, stp, 20, "Tap " .. k .. (o.on and "" or " (off)") .. "\nClick: choose, double-click: on / off\nRight-click: copy, remove")
      r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 8, o.on and (k == sel and o.col or al(o.col, ho and 0.55 or 0.32)) or (ho and 0x383838FF or 0x2A2A2AFF), 24)
      if k == sel then r.ImGui_DrawList_AddCircle(dl, cx, cy, 9, o.on and 0xFFFFFFFF or 0x9A9A9AFF, 24, 1.3) end
      text(dl, cx - tw(tostring(k), true, 11) / 2, cy - 7, tostring(k), o.on and (k == sel and 0x101010FF or 0xE6E6E6FF) or 0x7A7A7AFF, true, 11)
      if hit then FC.sel[guid] = k end
      if ho and r.ImGui_IsMouseDoubleClicked(ctx, 0) then M.tset(tr, i, map.at(k, "on"), o.on and 0 or 1, "delay tap on / off") end
      if ho and r.ImGui_IsMouseClicked(ctx, 1) then FC.sel[guid], sel, menu = k, k, true end
    elseif n < 16 then
      local hit, ho = D.nhit("##fct+", cx - stp / 2, cy - 10, stp, 20, "Add a tap: a copy of tap " .. sel .. ", half as late again")
      r.ImGui_DrawList_AddCircle(dl, cx, cy, 7.5, ho and 0xC8C8C8FF or 0x5A5A5AFF, 24, 1.2)
      r.ImGui_DrawList_AddLine(dl, cx - 3.5, cy, cx + 3.5, cy, ho and 0xE6E6E6FF or 0x8A8A8AFF, 1.4)
      r.ImGui_DrawList_AddLine(dl, cx, cy - 3.5, cx, cy + 3.5, ho and 0xE6E6E6FF or 0x8A8A8AFF, 1.4)
      if hit then FC.later(tr, guid, function(a) FC.sel[guid] = map.add(tr, a, sel) or sel end) end
    end
  end
  st = taps[sel]
  if not st then return end
  local function P(s) return map.at(sel, s) end
  if D.nbtn(dl, "##fcdon", x + 8, by + 27, 28, 18, st.on and "ON" or "OFF", st.on, st.col, "This tap on / off") then
    M.tset(tr, i, P("on"), st.on and 0 or 1, "delay tap on / off")
  end
  local inb = st.beat > 0.001
  if D.nbtn(dl, "##fcdt", x + 40, by + 27, 40, 18, "TIME", not inb, 0xC8C8C8FF, "The time in milliseconds") and inb then
    r.Undo_BeginBlock2(0)
    F.set_norm(tr, i, P("ms"), H.clamp(st.t / map.MS, 0, 1)); F.set_norm(tr, i, P("beat"), 0)
    r.Undo_EndBlock2(0, "Devices: delay time in ms", -1)
  end
  if D.nbtn(dl, "##fcdb", x + 82, by + 27, 40, 18, "BEAT", inb, 0xC8C8C8FF, "The time in notes, so it follows the tempo") and not inb then
    r.Undo_BeginBlock2(0)
    F.set_norm(tr, i, P("beat"), FC.neardiv(math.max(1, st.t) / e8) / map.N8); F.set_norm(tr, i, P("ms"), 0)
    r.Undo_EndBlock2(0, "Devices: delay time in notes", -1)
  end
  -- the knobs
  local kx, ks, ky = x + 154, (w - 166) / 9.3, by + 16
  local function kn(c, p, id, label, sty, reset, bip, warp)
    knob(dl, tr, i, guid, p, id, label, sty, kx + c * ks, ky, reset, bip, warp)
  end
  if inb then
    local nm = FC.divname(st.beat)
    if D.nbtn(dl, "##fcdd", kx - 19, ky - 9, 38, 18, nm, false, st.col, "The time in notes: choose") then r.ImGui_OpenPopup(ctx, "##fcdiv") end
    D.bwlabel(dl, kx, ky + 17, "Note", mods[P("beat")] and C.mod or 0xB4B4B4FF)
  else kn(0, P("ms"), "##fcd1", "Time", "light", 0.025, false, 5) end
  kn(1, P("fb"), "##fcd2", "Feedback", "light", 0, false, FC.FADER)
  kn(2, P("vol"), "##fcd3", "Level", "light", 0.5, false, FC.FADER)
  kn(3, P("pan"), "##fcd4", "Pan", "dark", 0.5, true)
  kn(4, P("width"), "##fcd5", "Width", "dark", 1, true)
  kn(5, P("lo"), "##fcd6", "Lo cut", "dark", 0, false, 3)
  kn(6, P("hi"), "##fcd7", "Hi cut", "dark", 1, false, 3)
  kn(7, P("bits"), "##fcd8", "Bits", "dark", 1)
  r.ImGui_DrawList_AddLine(dl, kx + 7.65 * ks, by + 4, kx + 7.65 * ks, by + 44, 0x3A3A3AFF, 1)
  kn(8.3, map.wet, "##fcd9", "Wet", "mid", 0.25, false, FC.FADER)
  kn(9.3 - 0.15, map.dry, "##fcd0", "Dry", "mid", 0.5, false, FC.FADER)
  if menu then r.ImGui_OpenPopup(ctx, "##fctap") end
  if r.ImGui_BeginPopup(ctx, "##fcdiv") then
    for k, d in ipairs(FC.DIV) do
      if k % 3 == 1 and k > 1 then r.ImGui_Separator(ctx) end
      if U.mi(d[1], nil, math.abs(st.beat - d[2]) < d[2] * 0.004) then F.set_norm(tr, i, P("beat"), d[2] / map.N8); undo("delay time") end
    end
    r.ImGui_EndPopup(ctx)
  end
  if r.ImGui_BeginPopup(ctx, "##fctap") then
    U.text_col(C.dim, "Tap " .. sel)
    r.ImGui_Separator(ctx)
    if U.mi("Tap on", nil, st.on) then M.tset(tr, i, P("on"), st.on and 0 or 1, "delay tap on / off") end
    if n < 16 and U.mi("Copy to a new tap") then FC.later(tr, guid, function(a) FC.sel[guid] = map.add(tr, a, sel) or sel end) end
    if n > 1 and U.mi("Remove tap " .. sel) then FC.later(tr, guid, function(a) map.remove(tr, a, guid, sel) end) end
    r.ImGui_EndPopup(ctx)
  end
end
-- f(address) after the frame, if the plug-in is still there
function FC.later(tr, guid, f)
  H.later(function()
    local a = r.ValidatePtr2(0, tr, "MediaTrack*") and F.find(tr, guid)
    if a then f(a) end
  end)
end
FC.MAPS[#FC.MAPS + 1] = { "readelay", readelay }

---------------------------------------------------------------- TDR Nova
-- Measured from renders (2026-12-21): the filters are the analog ones (RBJ's, with a plain Q; no cramping at the top),
-- the low and high pass by slope. Its auto gain (a level for the whole) is not in the curve, nor what Dyn does now:
-- Nova does not tell. Bands here: 1-4, H and L (high and low pass), W (wide band: the whole, no frequency)
local nova = { kind = "eq", w = 652, qsign = 1, types = { { "bell", 0.5 }, { "lowshelf", 0 }, { "highshelf", 1 } } }
nova.slopes = { { "6 dB/oct", 0 }, { "12 dB/oct", 1 / 3 }, { "24 dB/oct", 2 / 3 }, { "72 dB/oct", 1 } }
nova.val = { f = function(n) return 10 * 4000 ^ n end, g = function(n) return -18 + 36 * n end, q = function(n) return 0.1 * 60 ^ n end }
nova.inv = { f = function(v) return math.log(H.clamp(v, 10, 40000) / 10) / math.log(4000) end, g = function(v) return (H.clamp(v, -18, 18) + 18) / 36 end }
function nova.ok(tr, i)
  local function n(p) return (select(2, r.TrackFX_GetParamName(tr, i, p, ""))) end
  return n(4) == "Band 1 Frequency" and n(38) == "Band 4 Gain" and n(55) == "LP Type" and n(56) == "Wide Band Gain" and n(65) == "Output Gain"
end
function nova.count() return 7 end
local function base(b) return (b - 1) * 12 end
function nova.band(tr, i, b)                         -- type, on, frequency, gain, width, name, what the slope is
  local function v(p) return r.TrackFX_GetParamNormalized(tr, i, p) end
  if b <= 4 then
    local o = base(b)
    local t = v(o + 5)
    return t < 0.25 and "lowshelf" or t < 0.75 and "bell" or "highshelf", v(o + 1) >= 0.5, o + 4, o + 2, o + 3
  elseif b <= 6 then
    local o = b == 5 and 48 or 52
    return b == 5 and "highpass" or "lowpass", v(o + 1) >= 0.5, o + 2, nil, nil, b == 5 and "H" or "L", math.floor(v(o + 3) * 3 + 0.5)
  end
  return "wide", true, nil, 56, nil, "W"
end
function nova.free(b) return b <= 4 end
function nova.set_on(tr, i, b, on)
  if b == 7 then if not on then F.set_norm(tr, i, 56, 0.5) end return end
  F.set_norm(tr, i, b <= 4 and base(b) + 1 or b == 5 and 49 or 53, on and 1 or 0)
end
function nova.set_type(tr, i, b, t) F.set_norm(tr, i, b <= 4 and base(b) + 5 or b == 5 and 51 or 55, t) end
function nova.types_of(b) return b <= 4 and nova.types or b <= 6 and nova.slopes or {} end
function nova.type_is(e, t) if e.sl then return math.abs(t[2] * 3 - e.sl) < 0.1 end return e.t == t[1] end
function nova.dyn(b) return b <= 4 and base(b) + 6 or b == 7 and 57 or nil end
-- the gain (dB) of band e at f
function nova.db(e, f)
  if e.t == "wide" then return e.gp end
  local u = f / e.fp
  local u2 = u * u
  if e.sl then
    if e.t == "highpass" then u = 1 / u; u2 = u * u end
    if e.sl == 0 then return -10 * math.log(1 + u2, 10) end
    if e.sl == 1 then return -10 * math.log(1 + (e.t == "lowpass" and 0.617 * u2 + 0.383 * u2 * u2 or u2 * u2), 10) end
    local x = math.log(u, 2)
    return -10 * math.log(1 + 2 ^ H.clamp(e.sl == 2 and 8.4 * x + (x > 0 and 0.45 * x * x or 0) or 40 * x, -60, 60), 10)
  end
  local A = 10 ^ (e.gp / 40)
  if e.t == "bell" then
    local x2 = (u - 1 / u) ^ 2
    return 10 * math.log((x2 + (A / e.qp) ^ 2) / (x2 + 1 / (A * e.qp) ^ 2), 10)
  end
  if e.t == "highshelf" then u2 = 1 / u2 end
  local m = A / (e.qp * e.qp) * u2
  return 10 * math.log(A * A * ((A - u2) ^ 2 + m) / ((1 - A * u2) ^ 2 + m), 10)
end
-- the whole: Nova is a parallel EQ. The boosts add up (each brings its own region from the wide band's level to its
-- gain), the cuts do the same upside down; the passes come after. Checked on nine renders: 0.01 dB
function nova.curves(bands, np)
  local out = { sum = {}, b = {} }
  local W = 10 ^ (bands[7].gp / 20)
  for k = 1, np do
    local f = 20 * 1000 ^ ((k - 1) / (np - 1))
    local ur, ui, dr, di, db = W, 0, 1, 0, 0
    for b, e in ipairs(bands) do
      if e.on then
        local own = nova.db(e, f)
        out.b[b] = out.b[b] or {}
        out.b[b][k] = own
        if e.sl then db = db + own
        elseif e.t ~= "wide" then
          local up = e.gp > bands[7].gp
          local A = 10 ^ ((up and e.gp or -e.gp) / 40)
          local y = f / e.fp
          local nr, ni, er, ei
          if e.t == "bell" then
            local c = 1 / (A * e.qp)
            nr, ni, er, ei = 0, y * c, 1 - y * y, y * c
          else
            if e.t == "highshelf" then y = -1 / y end
            local a = math.sqrt(A) / e.qp
            nr, ni, er, ei = 1, a * y / (A + 1), 1 - A * y * y, a * y
          end
          local m = er * er + ei * ei
          local pr, pi = (nr * er + ni * ei) / m, (ni * er - nr * ei) / m      -- (its region: 0 .. 1)
          local G = 10 ^ (e.gp / 20)
          if up then ur, ui = ur + (G - W) * pr, ui + (G - W) * pi
          else dr, di = dr + (W / G - 1) * pr, di + (W / G - 1) * pi end
        end
      end
    end
    out.sum[k] = db + 10 * math.log(math.max(1e-15, ur * ur + ui * ui) / math.max(1e-15, dr * dr + di * di), 10)
  end
  return out
end
-- the row under the picture: the band's knobs, its dynamics, the output
function nova.row(tr, i, guid, e, b, x, by, w, dl)
  local kx, ks, ky = x + 208, 43, by + 16
  local function kn(c, p, id, label, sty, reset, bip) knob(dl, tr, i, guid, p, id, label, sty, kx + c * ks, ky, reset, bip) end
  if e.pf then kn(0, e.pf, "##fcf", "Freq", "light", nil) end
  if e.pg then kn(1, e.pg, "##fcg", "Gain", "light", 0.5, true) end
  if e.pq then kn(2, e.pq, "##fcq", "Q", "light", 0.5) end
  local pd = nova.dyn(b)
  local lx = kx + 2.62 * ks
  r.ImGui_DrawList_AddLine(dl, lx, by + 4, lx, by + 44, 0x3A3A3AFF, 1)
  if pd then
    local dv = r.TrackFX_GetParamNormalized(tr, i, pd)
    local st = b == 7 and dv >= 0.5 and 1 or b < 7 and (dv > 0.75 and 2 or dv > 0.2 and 1) or 0
    local bx = lx + 7
    if D.nbtn(dl, "##fndy", bx, by + 5, 46, 18, st == 2 and "STICKY" or "DYN", st > 0, e.col, b == 7 and "Dynamic: the whole is turned down (or up) over the threshold\nClick: on / off"
      or "Dynamic: this band is turned down (or up) over the threshold\nClick: off, on, sticky") then
      M.tset(tr, i, pd, b == 7 and (st > 0 and 0 or 1) or ({ [0] = 0.5, 1, 0 })[st], "band dynamics")
    end
    if b < 7 then
      local so = r.TrackFX_GetParamNormalized(tr, i, base(b) + 9) >= 0.5
      if D.nbtn(dl, "##fnsp", bx, by + 26, 46, 18, "SPLIT", so, 0xC8C8C8FF, "Split: the band listens to its own frequencies only (off: to everything)") then
        M.tset(tr, i, base(b) + 9, so and 0 or 1, "band split")
      end
    end
    local o = b == 7 and 58 or pd + 1
    local rt = b == 7 and 60 or pd + 4
    kn(4.3, o, "##fn1", "Thresh", st > 0 and "light" or "dark", 1)
    kn(5.3, o + 1, "##fn2", "Ratio", st > 0 and "light" or "dark", 0.5)
    kn(6.3, rt, "##fn3", "Attack", "dark", nil)
    kn(7.3, rt + 1, "##fn4", "Release", "dark", nil)
  end
  lx = kx + 7.95 * ks
  r.ImGui_DrawList_AddLine(dl, lx, by + 4, lx, by + 44, 0x3A3A3AFF, 1)
  kn(8.55, 65, "##fco", "Output", "mid", 0.5, true)
  kn(9.5, 64, "##fndr", "Dry", "mid", 0)
end
FC.MAPS[#FC.MAPS + 1] = { "tdr nova", nova }

---------------------------------------------------------------- FabFilter
-- Pro-Q 4. Measured from 129 renders (2026-12-30): every shape is a Butterworth filter of (slope / 6) poles whose sharpest
-- pair is Q times as sharp (a shelf's: Q ^ 0.47); bell, notch and band pass are the shelf, the high and the low pass of
-- half that order, laid round their frequency with a width of 1.414 / Q. Within 0.02 dB; close to 20 kHz up to 1 dB off
-- (it bends there, as digital filters do), a cut between two whole slopes up to 4 dB far down. What the dynamics do now it does not tell
do
local YEL = FC.MAKERS.FABFILTER
local pq = { kind = "eq", bar = true, w = 700, qsign = 1, col = YEL, types = { { "bell", 0 }, { "lowshelf", 1 / 9 }, { "highshelf", 3 / 9 }, { "highpass", 2 / 9 }, { "lowpass", 4 / 9 },
  { "notch", 5 / 9 }, { "bandpass", 6 / 9 }, { "tilt", 7 / 9 }, { "flattilt", 8 / 9 }, { "allpass", 1 } } }
pq.T = { [0] = "bell", "lowshelf", "highpass", "highshelf", "lowpass", "notch", "bandpass", "tilt", "flattilt", "allpass" }
pq.SLOPES = { "", "6 dB", "12 dB", "18 dB", "24 dB", "30 dB", "36 dB", "48 dB", "72 dB", "96 dB", "Brick" }
pq.SIDES = { "Left", "Right", "Stereo", "Mid", "Side" }
pq.val = { f = function(n) return 10 * 3000 ^ n end, g = function(n) return -30 + 60 * n end, q = function(n) return 0.025 * 1600 ^ n end }
pq.inv = { f = function(v) return math.log(H.clamp(v, 10, 30000) / 10) / math.log(3000) end, g = function(v) return (H.clamp(v, -30, 30) + 30) / 60 end }
function pq.ok(tr, i)
  local function n(p) return (select(2, r.TrackFX_GetParamName(tr, i, p, ""))) end
  return n(0) == "Band 1 Used" and n(4) == "Band 1 Q" and n(9) == "Band 1 Dynamic Range" and n(20) == "Band 1 Spectral Enabled" and n(531) == "Band 24 Frequency" and n(556) == "Output Level"
end
local function at(b, k) return (b - 1) * 23 + k end
local function get(tr, i, b, k) return r.TrackFX_GetParamNormalized(tr, i, at(b, k)) end
function pq.count() return 24 end
function pq.used(tr, i, b) return get(tr, i, b, 0) >= 0.5 end
function pq.free(b) return true end
function pq.band(tr, i, b, idle)
  if idle then return "bell", false, at(b, 2), at(b, 3), at(b, 4) end
  local t = pq.T[math.floor(get(tr, i, b, 5) * 9 + 0.5)]
  return t, get(tr, i, b, 1) >= 0.5, at(b, 2), FC.GAINED[t] and at(b, 3) or nil, at(b, 4)
end
-- the slope in dB per octave at position n (97: a brick wall)
function pq.slope(n) return n > 0.9005 and 97 or n <= 0.6 and 60 * n or n <= 0.7 and 36 + 120 * (n - 0.6) or 48 + 240 * (n - 0.7) end
function pq.more(tr, i, b, e)
  e.slope = pq.slope(F.played(tr, i, at(b, 6)))
  local sd = math.floor(get(tr, i, b, 7) * 4 + 0.5) + 1
  e.side = sd ~= 3 and pq.SIDES[sd] or nil
  e.scale = 2 * F.played(tr, i, 555)
  local rn = F.played(tr, i, at(b, 9)) * 60 - 30
  e.dyn = FC.GAINED[e.t] and e.t ~= "flattilt" and math.abs(rn) > 0.05 and get(tr, i, b, 10) >= 0.5 and rn or nil
  e.say = (e.pg and "" or e.slope > 96 and " brick wall" or (" %.0f dB/oct"):format(e.slope)) .. (e.side and " (" .. e.side:lower() .. ")" or "")
  return ("/%.1f/%s/%.2f/%.1f"):format(e.slope, e.side or "", e.scale, e.dyn or 0)
end
-- the denominator of n poles at w (its square), the sharpest pair q times as sharp, in dB
local function den(w2, n, q)
  local v = 1 + w2 ^ n
  if q ~= 1 and n > 1 then
    local z, a = (2 * math.sin(math.pi / (2 * n))) ^ 2 * w2, (1 - w2) ^ 2
    v = v * (a + z / (q * q)) / (a + z)
  end
  return 10 * math.log(v, 10)
end
local function shelf(w2, n, g, q)                    -- (g dB at the low end)
  local a = 10 ^ (g / (20 * n))
  return den(w2 / a, n, q) - den(w2 * a, n, q) + g
end
local function whole(x, fn, cut)                          -- (between two orders: some of both)
  local a = math.floor(x + 1e-6)
  local z = x - a
  if z < 0.01 then return fn(a) end
  if cut and a > 0 then z = z ^ 2.3 end               -- (a cut leans to the gentler one)
  return (a > 0 and fn(a) or 0) * (1 - z) + fn(a + 1) * z
end
function pq.db(e, f, gain)
  local t, g = e.t, (gain or e.gp) * (e.scale or 1)
  if t == "allpass" then return 0 end
  if t == "flattilt" then return 0.2 * g * math.log(f / e.fp, 2) end
  local u2 = (f / e.fp) ^ 2
  if t == "highpass" or t == "lowpass" then
    if t == "highpass" then u2 = 1 / u2 end
    if e.slope > 96 then return u2 > 1 and -200 or 0 end
    return -whole(e.slope / 6, function(n) return den(u2, n, e.qp) end, true)
  end
  if t == "bell" or t == "notch" or t == "bandpass" then
    local p2, x = math.max(1e-9, (u2 - 2 + 1 / u2) * e.qp * e.qp / 2), math.min(e.slope, 96) / 12
    if t == "bell" then return whole(math.max(1, x), function(n) return shelf(p2, n, g, 1) end) end
    if t == "notch" then return -whole(math.max(1, x), function(n) return den(1 / p2, n, 1) end, true) end
    return -whole(x, function(n) return den(p2, n, 1) end, true)
  end
  local q = e.qp ^ 0.47
  if t ~= "lowshelf" then u2 = 1 / u2 end
  return whole(math.max(1, math.min(e.slope, 96) / 6), function(n) return t == "tilt" and shelf(u2, n, 2 * g, q) - g or shelf(u2, n, g, q) end)
end
function pq.range(e, np)
  if not e.dyn then return nil end
  local t = {}
  for k = 1, np do t[k] = pq.db(e, 20 * 1000 ^ ((k - 1) / (np - 1)), H.clamp(e.gp + e.dyn, -30, 30)) end
  return t
end
function pq.dyn(b) return nil end
function pq.set_on(tr, i, b, on)
  if on then F.set_norm(tr, i, at(b, 0), 1) end
  F.set_norm(tr, i, at(b, 1), on and 1 or 0)
end
function pq.set_type(tr, i, b, t) F.set_norm(tr, i, at(b, 5), t) end
-- (a new band is a clean one: what the last one in this place had is gone)
pq.CLEAN = { [2] = 0.5752, [3] = 0.5, [4] = 0.5, [5] = 0, [6] = 0.2, [7] = 0.5, [9] = 0.5, [10] = 1, [11] = 1, [12] = 2 / 3, [13] = 0.5, [14] = 0.5, [15] = 0, [16] = 0, [17] = 0, [18] = 1, [19] = 0, [20] = 0, [21] = 0.5, [22] = 0 }
function pq.fresh(tr, i, b)
  for k = 2, 22 do
    local v = pq.CLEAN[k]
    if v and math.abs(get(tr, i, b, k) - v) > 1e-3 then F.set_norm(tr, i, at(b, k), v) end
  end
end
function pq.drop(tr, i, b) F.set_norm(tr, i, at(b, 22), 0); F.set_norm(tr, i, at(b, 0), 0) end
function pq.row(tr, i, guid, e, b, x, by, w, dl)
  local ky = by + 16
  local function kn(cx, p, id, label, sty, reset, bip) knob(dl, tr, i, guid, p, id, label, sty, x + cx, ky, reset, bip) end
  kn(230, e.pf, "##fcf", "Freq", "light", 0.5752)
  if e.pg then kn(273, e.pg, "##fcg", "Gain", "light", 0.5, true) end
  if e.t ~= "flattilt" then kn(316, e.pq, "##fcq", "Q", "light", 0.5) end
  if e.t ~= "flattilt" and e.t ~= "allpass" then pickkey(dl, tr, i, at(b, 6), "##fqsl", x + 342, by + 5, 62, pq.SLOPES, "How steep it is, in dB per octave", "band slope") end
  pickkey(dl, tr, i, at(b, 7), "##fqsd", x + 342, by + 26, 62, pq.SIDES, "Where it works: left, right, both (stereo), the middle or the sides\nThe thick line is what left and right both get; a band elsewhere has its own thin one", "band placement")
  r.ImGui_DrawList_AddLine(dl, x + 412, by + 4, x + 412, by + 44, 0x3A3A3AFF, 1)
  if e.pg and e.t ~= "flattilt" then
    local on = get(tr, i, b, 10) >= 0.5
    key(dl, tr, i, at(b, 10), "##fqdy", x + 420, by + 5, 62, "DYNAMIC", on and e.dyn ~= nil, on and 0 or 1, "Dynamic: the band's gain moves by its Range when the sound passes the threshold\nTurn Range up or down first; click: on / off", "band dynamics", e.col)
    local sp = get(tr, i, b, 20) >= 0.5
    key(dl, tr, i, at(b, 20), "##fqsp", x + 420, by + 26, 62, "SPECTRAL", sp, sp and 0 or 1, "Spectral: only the frequencies that stick out are turned down, not the whole band", "band spectral", e.col)
    local st = e.dyn and "light" or "dark"
    kn(505, at(b, 9), "##fq1", "Range", "light", 0.5, true)
    kn(548, at(b, 12), "##fq2", "Thresh", st, 2 / 3)
    kn(591, at(b, 13), "##fq3", "Attack", "dark", 0.5)
    kn(634, at(b, 14), "##fq4", "Release", "dark", 0.5)
  end
end
function pq.foot(tr, i, guid, x, by, w, dl)
  r.ImGui_DrawList_AddLine(dl, x + 655, by + 4, x + 655, by + 44, 0x3A3A3AFF, 1)
  knob(dl, tr, i, guid, 556, "##fco", "Output", "mid", x + 678, by + 16, 0.5, true)
end
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-q 4", pq }

-- Pro-C 2. Its curve, measured 2026-12-30: a round knee as wide as Knee says, half of it on either side of the threshold.
-- Mastering, Bus, Punch and Pumping follow it exactly, Clean and Opto take off up to 1 dB less, Classic and Vocal have a knee of their own
local RATIO = { 1, 1.05, 1.1, 1.17, 1.25, 1.38, 1.5, 1.75, 2, 2.38, 2.75, 3.38, 4, 5, 6, 7, 8, 9, 10, 24.4, 100 }   -- (at 0, 0.05 .. 1)
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-c 2", { kind = "comp", bar = true, w = 500, kc = 2, max = 60, col = YEL,
  inv = { thr = function(v) return H.clamp((v + 60) / 60, 0, 1) end,
    ratio = function(v)
      for k = 1, 20 do if v <= RATIO[k + 1] then return math.max(0, (k - 1 + (v - RATIO[k]) / (RATIO[k + 1] - RATIO[k])) / 20) end end
      return 1
    end },
  gr = function(o, ratio, knee, most)
    local s, h = 1 - 1 / math.max(ratio, 1), knee / 2
    local g = o <= -h and 0 or o < h and s * (o + h) ^ 2 / (4 * h) or s * o
    return math.min(math.max(0, g), most or 1e9)
  end,
  p = { style = "Style", thr = "Threshold", ratio = "Ratio", knee = "Knee", range = "Range", att = "Attack", rel = "Release", arel = "Auto Release", amk = "Auto Gain", sc = "Side Chain Input", mix = "Mix", out = "Output Level" },
  knobs = { { "thr", "Thresh", "light", 0.7 }, { "ratio", "Ratio", "light", 0.6 }, { "knee", "Knee", "mid", 0.25 }, { "range", "Range", "mid", 1 }, { "att", "Attack", "light", 0.1 },
    { "rel", "Release", "light", 0.4112 }, { "mix", "Mix", "dark", 0.5 }, { "out", "Output", "dark", 0.5 } },
  keys = { { "style", "Style", "Its style: how it follows the sound", items = { "Clean", "Classic", "Opto", "Vocal", "Mastering", "Bus", "Punch", "Pumping" } },
    { "sc", "SIDE 3/4", "Sidechain: it listens to channels 3/4 of this track instead of its own sound\n(send the track that should duck this one to channels 3/4)", four = true },
    { "arel", "AUTO REL", "Auto release: the release follows the signal" }, { "amk", "MAKE-UP", "Auto gain: the level the compression takes off comes back" } } } }

-- Pro-L 2: the gain goes up to the ceiling, over it is held back. (Unity: the gain is taken off again after it, the ceiling is 0)
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-l 2", { kind = "lim", bar = true, w = 500, kc = 2, max = 60, col = YEL,
  p = { gain = "Gain", out = "Output Level", style = "Style", look = "Lookahead", att = "Attack", rel = "Release", lt = "Channel Link Transients", lr = "Channel Link Release", os = "Oversampling", tp = "True Peak Limiting", un = "Unity Gain" },
  knobs = { { "gain", "Gain", "light", 0 }, { "out", "Output", "light", 1 }, { "look", "Look", "mid", 0.036 }, { "att", "Attack", "mid", 0.4072 }, { "rel", "Release", "mid", 0.3878 },
    { "lt", "Link tr", "dark", 0.375 }, { "lr", "Link rel", "dark", 0.5 } },
  keys = { { "style", "Style", "Its style: how it holds the peaks back", items = { "Transparent", "Punchy", "Dynamic", "Allround", "Aggressive", "Modern", "Bus", "Safe" } },
    { "os", "Oversampling", "Oversampling: more is cleaner and heavier", items = { "OS off", "OS 2x", "OS 4x", "OS 8x", "OS 16x", "OS 32x" } },
    { "tp", "TRUE PK", "True peak: also holds back the peaks between the samples" }, { "un", "UNITY", "Unity gain: takes the gain off again after the limiter, to hear only what the limiting does" } } } }

-- Pro-G: a gate, or the other way round. Its curves measured 2026-12-30 (within 0.5 dB up to 7:1): under the threshold it
-- goes (ratio - 1) dB down for each dB, the knee starts at the corner and makes it a little steeper after it (not Clean's).
-- Classic opens at the threshold but closes 4 dB under it, Clean 2.5; the line is where it closes
local GSTY = { "Classic", "Clean", "Vocal", "Guitar", "Upward", "Ducking" }
local function gstyle(tr, i, P)
  return r.TrackFX_GetParamNormalized(tr, i, P.ex) >= 0.5 and 6 or math.floor(r.TrackFX_GetParamNormalized(tr, i, P.style) * 4 + 0.5) + 1
end
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-g", { kind = "comp", bar = true, w = 540, kc = 2, max = 60, col = YEL, deep = true,
  shape = function(tr, i, P, v)
    local st, knee, most = gstyle(tr, i, P), v("knee"), v("range")
    local up = st == 5
    local kt, kr = up and "thu" or "thr", up and "rau" or "ratio"
    local thr, ratio = v(kt), v(kr)
    local s = ratio - 1
    local o = { kt = kt, kr = kr, thr = thr, ratio = ratio, lo = up and -30 or -60, dir = -1 }
    if up then                                       -- (over the threshold it goes up instead)
      o.dir = 1
      function o.g(d)
        d = d - thr
        local h = knee / 2
        return -math.min(most, d <= -h and 0 or d < h and s * (d + h) ^ 2 / (4 * h) or s * d)
      end
      return o
    end
    local c = thr
    if st == 6 then o.dir = 1
    else
      c = thr - (st == 1 and 4.3 or st == 2 and 2.5 or 0)
      if st ~= 2 then s = s + s * s * knee / 150 end
    end
    local dir = o.dir
    function o.g(d)
      d = (d - c) * dir
      return math.min(most, d <= 0 and 0 or d < knee and s * d * d / (2 * knee) or s * (d - knee / 2))
    end
    return o
  end,
  p = { style = "Style", ex = "Ex Style", thr = "Threshold", thu = "Threshold (Upward)", ratio = "Ratio", rau = "Ratio (Upward)", range = "Range", att = "Attack", rel = "Release", hold = "Hold", knee = "Knee",
    look = "Lookahead", lon = "Lookahead Enabled", sc = "Side Chain Input Signal", os = "Oversampling", out = "Output Level" },
  at = { ex = 34 }, least = 35,
  swap = function(tr, i, P, k)                       -- (Upward has a threshold and ratio of its own)
    if (k == "thr" or k == "ratio") and gstyle(tr, i, P) == 5 then return k == "thr" and "thu" or "rau", k == "thr" and 0.8 or 0.25 end
    return k
  end,
  knobs = { { "thr", "Thresh", "light", 0.7 }, { "ratio", "Ratio", "light", 0.9 }, { "range", "Range", "light", 0.7509 }, { "knee", "Knee", "mid", 0 }, { "att", "Attack", "light", 0.1778 },
    { "hold", "Hold", "mid", 0.1188 }, { "rel", "Release", "light", 0.3078 }, { "look", "Look", "dark", 0 }, { "out", "Output", "dark", 0.5 } },
  keys = { { "style", "Style", "Its style. Classic, Clean, Vocal and Guitar: gates that open and close in their own way\nUpward: louder over the threshold; Ducking: softer over the threshold", items = GSTY,
      cur = gstyle, set = function(tr, i, P, k)
        local ex = k == 6 and 1 or 0
        if math.abs(r.TrackFX_GetParamNormalized(tr, i, P.ex) - ex) > 0.5 then F.set_norm(tr, i, P.ex, ex) end
        if k < 6 then F.set_norm(tr, i, P.style, (k - 1) / 4) end
        undo("style")
      end },
    { "os", "Oversampling", "Oversampling: more is cleaner and heavier", items = { "OS off", "OS 2x", "OS 4x" } },
    { "sc", "SIDE 3/4", "Sidechain: it listens to channels 3/4 of this track instead of its own sound\n(send the track that should open or duck this one to channels 3/4)", four = true },
    { "lon", "LOOK", "Lookahead on / off: it opens a little before the sound comes (this delays the track)" } } } }

-- Pro-DS: what it listens to (between Low and High), and how much of it goes. Measured 2026-12-30: from the threshold up to
-- 0 dB the reduction goes straight from nothing to Range; Split takes only the highs, from about 0.2 x Low on
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-ds", { kind = "deess", bar = true, w = 540, kc = 3, max = 60, col = YEL,
  p = { mode = "Mode", thr = "Threshold", range = "Range", band = "Band Processing", link = "Stereo Link", look = "Lookahead", lon = "Lookahead Enabled", aud = "Audition Triggering", sc = "Side Chain Input Signal",
    hp = "High-Pass Frequency", lp = "Low-Pass Frequency", os = "Oversampling", out = "Output Level" },
  knobs = { { "thr", "Thresh", "light", 0.4 }, { "range", "Range", "light", 0.25 }, { "hp", "Low", "mid", 0.5441 }, { "lp", "High", "mid", 0.8451 }, { "link", "Link", "dark", 0.5 },
    { "look", "Look", "dark", 0.8 }, { "out", "Output", "dark", 0.5 } },
  keys = { { "mode", "Mode", "Single Vocal finds the esses of one voice; Allround goes by level alone, for a mix or drums", items = { "Vocal", "Allround" } },
    { "band", "Band", "Wide: the whole sound goes down; Split: only the highs", items = { "Wide", "Split" } },
    { "os", "Oversampling", "Oversampling: more is cleaner and heavier", items = { "OS off", "OS 2x", "OS 4x" } },
    { "sc", "SIDE 3/4", "Sidechain: it listens to channels 3/4 of this track instead of its own sound", four = true },
    { "lon", "LOOK", "Lookahead on / off: it is there before the ess comes (this delays the track)" },
    { "aud", "LISTEN", "Listen to what makes it work: to set the threshold. Switch it off again after that" } } } }
function FC.deess(c, tr, i, guid, x, y, w, h, dl)
  local P, map, live = c.p, c.map, r.TrackFX_GetEnabled(tr, i)
  local COL = live and map.col or 0x7A7A7AFF
  local thr, range = -60 + 60 * F.played(tr, i, P.thr), 24 * F.played(tr, i, P.range)
  local lo, hi = 2000 * 10 ^ F.played(tr, i, P.hp), 2000 * 10 ^ F.played(tr, i, P.lp)
  local split = r.TrackFX_GetParamNormalized(tr, i, P.band) >= 0.5
  local ok, gs = r.TrackFX_GetNamedConfigParm(tr, i, "GainReduction_dB")
  local gnow = live and ok and math.abs(tonumber(gs) or 0) or 0
  local gy0, gy1 = y + 5 + FC.band(c), y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local gx0 = x + 5
  local gw = S.inbig and w * 0.42 or math.min(210, w * 0.42)
  local gx1 = gx0 + gw
  FC.head(dl, c, gx0, gy0 - FC.band(c), gx1, gy1)
  local LO, HI = math.log(400), math.log(20000)
  local function px(f) return gx0 + gw * (math.log(f) - LO) / (HI - LO) end
  local function hz(q) return math.exp(LO + (HI - LO) * H.clamp((q - gx0) / gw, 0, 1)) end
  local function py(d) return gy1 - gh * (d + 60) / 60 end      -- (the level: -60 .. 0 dB)
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  for _, f in ipairs({ 500, 1000, 2000, 5000, 10000 }) do
    r.ImGui_DrawList_AddLine(dl, px(f), gy0, px(f), gy1, 0xFFFFFF0C, 1)
    if f == 1000 or f == 10000 then text(dl, px(f) + 3, gy1 - 13, f == 1000 and "1k" or "10k", 0xFFFFFF48, false, 10) end
  end
  for d = -48, -12, 12 do r.ImGui_DrawList_AddLine(dl, gx0, py(d), gx1, py(d), 0xFFFFFF0C, 1) end
  -- the band it listens to: its slopes are 24 dB per octave; over the threshold it glows
  local np = 53
  local st = gw / (np - 1)
  local t, top = {}, -200
  for k = 1, np do
    local f = hz(gx0 + (k - 1) * st)
    t[k] = -10 * math.log(1 + (lo / f) ^ 8, 10) - (hi < 19900 and 10 * math.log(1 + (f / hi) ^ 8, 10) or 0)
    top = math.max(top, t[k])
  end
  local pt, ty = {}, py(thr)
  for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + (k - 1) * st, py(-8 + t[k] - top) end
  local ca, cb, cc, cd = al(COL, 0.10), al(COL, 0.02), al(COL, 0.55), al(COL, 0.16)
  for k = 1, np - 1 do
    local xa, yy = pt[k * 2 - 1], (pt[k * 2] + pt[k * 2 + 2]) / 2
    if yy < ty then r.ImGui_DrawList_AddRectFilledMultiColor(dl, xa, yy, xa + st, ty, cc, cc, cd, cd) end
    if yy < gy1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, xa, math.max(yy, ty), xa + st, gy1, ca, ca, cb, cb) end
  end
  glow(dl, pt, np, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  -- what goes, now: hanging from the top, on the scale of Range
  if gnow > 0.05 then
    local G2, f0 = 10 ^ (-gnow / 10), (0.185 * lo) ^ 2
    local full = gh * 0.45 / math.max(6, range)
    local r0, r1 = 0xFF5A2B18, 0xFF5A2BB0
    for k = 1, np - 1 do
      local g = gnow
      if split then local q = hz(gx0 + (k - 0.5) * st) ^ 2 / f0; g = 10 * math.log((1 + q) / (1 + G2 * q), 10) end
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, gx0 + (k - 1) * st, gy0, gx0 + k * st, gy0 + g * full, r0, r0, r1, r1)
    end
  end
  -- the threshold, and the two ends
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, gx0, ty - 6, gx1, ty, al(COL, 0), al(COL, 0), al(COL, 0.18), al(COL, 0.18))
  r.ImGui_DrawList_AddLine(dl, gx0, ty, gx1, ty, al(COL, 0.85), 1.2)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local ey = py(-11)
  local hot = S.fcds and S.fcds.g == guid and S.fcds.k
  local hx, lx = H.clamp(px(lo), gx0 + 8, gx1 - 8), H.clamp(px(hi), gx0 + 8, gx1 - 8)
  local near = (my > gy0 and my < gy1) and (math.abs(mx - hx) < 10 and math.abs(mx - hx) <= math.abs(mx - lx) and "hp" or math.abs(mx - lx) < 10 and "lp") or nil
  if near and math.abs(my - ey) > 16 then near = nil end
  for _, e in ipairs({ { "hp", hx }, { "lp", lx } }) do
    r.ImGui_DrawList_AddLine(dl, e[2], ey, e[2], gy1, al(COL, 0.30), 1)
    r.ImGui_DrawList_AddCircleFilled(dl, e[2], ey, 11, al(COL, (hot or near) == e[1] and 0.4 or 0.2), 24)
    r.ImGui_DrawList_AddCircleFilled(dl, e[2], ey, 5, live and 0xFFFFFFFF or 0xB0B0B0FF, 20)
  end
  local s = thr <= -59.99 and "-inf dB" or ("%.1f dB"):format(thr)
  text(dl, gx0 + 7, H.clamp(ty - 16, gy0 + 3, gy1 - 28), s, COL, true, 12)
  text(dl, gx0 + 7, H.clamp(ty + 3, gy0 + 18, gy1 - 13), ("range %.1f"):format(range), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fcds", gw, gh)
  if r.ImGui_IsItemActivated(ctx) then S.fcds = { g = guid, k = near or "thr", ox = near and mx - (near == "hp" and hx or lx) or 0, n = F.get_norm(tr, i, P.thr), m = F.get_norm(tr, i, P.range) } end
  local a = S.fcds
  if a and a.g == guid then
    if r.ImGui_IsItemActive(ctx) then
      local dx, ddy = r.ImGui_GetMouseDelta(ctx)
      local fine = H.mods() and 0.1 or 1
      if a.k == "thr" then
        if ddy ~= 0 then a.n = H.clamp(a.n - ddy / gh * fine, 0, 1); F.set_norm(tr, i, P.thr, a.n); S.drag = "threshold and range" end
        if dx ~= 0 then a.m = H.clamp(a.m + dx / gw * fine, 0, 1); F.set_norm(tr, i, P.range, a.m); S.drag = "threshold and range" end
      elseif dx ~= 0 then
        if fine < 1 then a.ox = a.ox + dx * 0.9 end
        F.set_norm(tr, i, P[a.k], H.clamp(math.log(hz(mx - a.ox) / 2000, 10), 0, 1)); S.drag = "detection band"
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then undo(S.drag) end
      S.fcds, S.drag = nil, nil
    end
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The band it listens to; what is over the line goes down. From the top: what goes now\nDrag a dot: where the band starts and ends\nDrag elsewhere: up / down the threshold, left / right the range (Shift: fine)")
  end
  FC.reduction(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, ok, gnow, COL)
end

-- Pro-R 2. The picture shows how long each frequency rings on: Space x Decay Rate x the Decay EQ, the highs a little
-- shorter, as measured from renders of its tail (2026-12-30, about 10 % off). Brightness and the Post EQ make it lighter
-- or darker there. The Post EQ has Pro-Q 4's shapes (same renders); the Decay EQ's bell and shelf fitted those too
local prr = { kind = "pror", bar = true, w = 700, col = YEL, max = 140, pw = 396,
  p = { space = "Space", rate = "Decay Rate", dist = "Distance", bri = "Brightness", style = "Style", char = "Character", thick = "Thickness", wid = "Stereo Width", duck = "Ducking", mix = "Mix", lock = "Lock Mix",
    frz = "Freeze", gate = "Auto Gate", gon = "Auto Gate Enabled", goff = "Auto Gate Offset", gsy = "Auto Gate Sync", pre = "Predelay", poff = "Predelay Offset", psy = "Predelay Sync", out = "Output Level",
    d1 = "Decay EQ Band 1 Used", d6 = "Decay EQ Band 6 Shape", p1 = "Post EQ Band 1 Used", p6 = "Post EQ Band 6 Slope" },
  rows = { { { "space", "Space", "light", 0.5 }, { "rate", "Decay", "light", 0.5, true }, { "bri", "Bright", "light", 0.5, true }, { "dist", "Distance", "light", 0.5 }, { "char", "Charact", "mid", 0.3 }, { "thick", "Thick", "mid", 0.5, true } },
    { { "pre", "Pre", "light", 0.0645 }, { "wid", "Width", "mid", 0.5833 }, { "duck", "Ducking", "mid", 0 }, { "gate", "Gate", "dark", 0.25 }, { "mix", "Mix", "light", 0.225 }, { "out", "Output", "dark", 0.5 } } } }
local TIMES = { 0.2, 0.25, 0.3, 0.35, 0.4, 0.4875, 0.575, 0.6625, 0.75, 0.875, 1, 1.125, 1.25, 1.4, 1.55, 1.7, 1.85, 2.0125, 2.175, 2.3375, 2.5, 2.675, 2.85, 3.025, 3.2, 3.4, 3.6, 3.8, 4, 4.3, 4.6, 4.9, 5.2, 5.65, 6.1, 6.55, 7,
  7.75, 8.5, 9.25, 10 }                              -- (seconds, at 0, 1/40 .. 1)
local PRE = { 0, 10, 50, 190, 500 }
local function between(t, n)
  local k = H.clamp(n, 0, 1) * (#t - 1)
  local a = math.min(#t - 1, math.floor(k) + 1)
  return t[a] + (t[a + 1] - t[a]) * (k - a + 1)
end
-- its two EQs, each as one of FC.eq's
local function sub(first, size, shape, types, T, d)
  local m = { kind = "eq", bar = true, col = YEL, qsign = 1, types = types, w = prr.pw, slopes = {}, val = d.val, inv = d.inv, glab = d.glab, zero = d.zero }
  local function at(b, k) return first + (b - 1) * size + k end
  local function get(tr, i, b, k) return r.TrackFX_GetParamNormalized(tr, i, at(b, k)) end
  function m.count() return 6 end
  function m.used(tr, i, b) return get(tr, i, b, 0) >= 0.5 end
  function m.band(tr, i, b, idle)
    if idle then return "bell", false, at(b, 2), at(b, 3), at(b, 4) end
    local t = T[math.floor(get(tr, i, b, 5) * #T + 0.5)]
    return t, get(tr, i, b, 1) >= 0.5, at(b, 2), FC.GAINED[t] and at(b, 3) or nil, at(b, 4)
  end
  function m.more(tr, i, b, e)
    e.slope = d.slope and ({ [0] = 6, 12, 24, 48, 96 })[math.floor(F.played(tr, i, at(b, 6)) * 4 + 0.5)] or 12
    local sd = d.slope and math.floor(get(tr, i, b, 7) * 4 + 0.5) + 1 or 3
    e.side = sd ~= 3 and pq.SIDES[sd] or nil
    e.say = (e.pg and "" or d.slope and (" %d dB/oct"):format(e.slope) or "") .. (e.side and " (" .. e.side:lower() .. ")" or "")
    return ("/%d/%s"):format(e.slope, e.side or "")
  end
  function m.db(e, f) return pq.db(e, f) end
  function m.set_on(tr, i, b, on)
    if on then F.set_norm(tr, i, at(b, 0), 1) end
    F.set_norm(tr, i, at(b, 1), on and 1 or 0)
  end
  function m.set_type(tr, i, b, t) F.set_norm(tr, i, at(b, 5), t) end
  function m.fresh(tr, i, b) for k, v in pairs(d.clean) do if math.abs(get(tr, i, b, k) - v) > 1e-3 then F.set_norm(tr, i, at(b, k), v) end end end
  function m.drop(tr, i, b) F.set_norm(tr, i, at(b, 0), 0) end
  function m.row(tr, i, guid, e, b, x, by, w, dl)
    local ky = by + 16
    knob(dl, tr, i, guid, e.pf, "##fcf", "Freq", "light", x + 230, ky, 0.5752, false)
    if e.pg then knob(dl, tr, i, guid, e.pg, "##fcg", d.gname, "light", x + 273, ky, d.val.zero, true) end
    knob(dl, tr, i, guid, e.pq, "##fcq", "Q", "light", x + 316, ky, 0.5, false)
    if d.slope then
      pickkey(dl, tr, i, at(b, 6), "##frsl", x + 340, by + 5, 52, { "6 dB", "12 dB", "24 dB", "48 dB", "96 dB" }, "How steep it is, in dB per octave", "band slope")
      pickkey(dl, tr, i, at(b, 7), "##frsd", x + 340, by + 26, 52, pq.SIDES, "Where it works: left, right, both (stereo), the middle or the sides", "band placement")
    end
  end
  m.tabs = function(...) return prr.tabs(...) end
  return m
end
-- (the Decay EQ: 6 on the scale is twice as long, -6 half as long)
prr.dec = sub(19, 7, 5, { { "bell", 0 }, { "lowshelf", 1 / 3 }, { "highshelf", 2 / 3 }, { "notch", 1 } }, { [0] = "bell", "lowshelf", "highshelf", "notch" }, { gname = "Decay",
  clean = { [2] = 0.5752, [3] = 0.75, [4] = 0.5, [5] = 0, [6] = 1 / 15 },
  val = { f = pq.val.f, q = function(n) return 0.05 * 400 ^ n end, g = function(n) return 6 * (4 * n - 3) end, zero = 0.75 },
  inv = { f = pq.inv.f, g = function(v) return H.clamp((v / 6 + 3) / 4, 0, 1) end },
  glab = function(d) return ("%.0f%%"):format(100 * 2 ^ (d / 6)) end, zero = "100 %" })
prr.post = sub(61, 9, 5, { { "bell", 0 }, { "lowshelf", 0.25 }, { "highshelf", 0.75 }, { "highpass", 0.5 }, { "lowpass", 1 } }, { [0] = "bell", "lowshelf", "highpass", "highshelf", "lowpass" }, { gname = "Gain", slope = true,
  clean = { [2] = 0.5752, [3] = 0.5, [4] = 0.5, [5] = 0, [6] = 0.25, [7] = 0.5, [8] = 1 / 15 },
  val = { f = pq.val.f, q = pq.val.q, g = pq.val.g, zero = 0.5 }, inv = pq.inv })
for _, t in ipairs({ prr.dec.types, prr.post.types }) do for _, e in ipairs(t) do assert(FC.TNAME[e[1]]) end end
FC.MAPS[#FC.MAPS + 1] = { "fabfilter pro%-r 2", prr }
prr.tab = {}                                          -- (which picture each one shows: nil the tail, "dec", "post")
function prr.tabs(o, dl, x, y)
  local cur = prr.tab[o.guid]
  for k, e in ipairs({ { nil, "TAIL", "How long each frequency rings on" }, { "dec", "DECAY EQ", "How long it rings, by frequency: a band up is longer, down is shorter" }, { "post", "POST EQ", "The EQ after the reverb: louder and softer" } }) do
    local w = k == 1 and 44 or 64
    if D.nbtn(dl, "##frtab" .. k, x, y, w, 18, e[2], cur == e[1], o.col, e[3]) and cur ~= e[1] then
      prr.tab[o.guid] = e[1]
      FC.sel[o.guid], FC.curve[o.guid], FC.hov, S.fceq = nil, nil, nil, nil
    end
    x = x + w + 4
  end
end
-- what its EQ does at the frequencies of the picture, worked out again only when something moved
function prr.lift(c, tr, i, m, fs)
  local ss, on = {}, {}
  for b = 1, 6 do
    if m.used(tr, i, b) then
      local t, o, pf, pg, pw = m.band(tr, i, b)
      if o then
        local e = { t = t, fp = m.val.f(F.played(tr, i, pf)), gp = pg and m.val.g(F.played(tr, i, pg)) or 0, qp = m.val.q(F.played(tr, i, pw)), pg = pg }
        ss[#ss + 1] = ("%s%.1f/%.2f/%.3f"):format(t, e.fp, e.gp, e.qp) .. m.more(tr, i, b, e)
        on[#on + 1] = e
      end
    end
  end
  local sg = table.concat(ss, "|")
  c.lifts = c.lifts or {}
  local L = c.lifts[m]
  if not L or L.sg ~= sg then
    L = { sg = sg }
    for k, f in ipairs(fs) do
      local v = 0
      for _, e in ipairs(on) do if not e.side then v = v + pq.db(e, f) end end
      L[k] = v
    end
    c.lifts[m] = L
  end
  return L
end
local ROWS, FS = 34, {}
for k = 1, ROWS do FS[k] = 16000 * (60 / 16000) ^ ((k - 0.5) / ROWS) end      -- (from the top: 16 kHz .. 60 Hz)
-- the tail: T = seconds and lv = dB for each of FS, pre = the silence before it, frz: it never ends
FC.FS = FS
function FC.tailpic(c, dl, x0, y0, x1, y1, T, lv, pre, frz, live, COL, s)
  local long = 0
  for k = 1, ROWS do long = math.max(long, T[k]) end
  local want = (pre + long) * 1.12
  local z = 0.5
  for _, q in ipairs({ 1, 1.5, 2, 3, 5, 8, 12, 20, 40, 90 }) do if z < want then z = q end end
  c.z = (c.z or z) + (z - (c.z or z)) * 0.2           -- (the scale glides)
  local gw, gh = x1 - x0, y1 - y0
  local function px(t) return x0 + gw * t / c.z end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  local rh = gh / ROWS
  local xa = px(pre)
  local pt = {}
  for k = 1, ROWS do
    local a = H.clamp(0.62 + lv[k] / 45, 0.05, 0.95)
    local yy = y0 + (k - 1) * rh
    local q = (k - 1) / (ROWS - 1)                    -- (the highs light, the lows deep)
    local cr, cg, cb = 255, math.floor(214 - 128 * q), math.floor(120 - 92 * q)
    local base = live and (cr << 24 | cg << 16 | cb << 8) or 0x8A8A8A00
    local xb = frz and x1 + 40 or px(pre + T[k])
    local xm = xa + (xb - xa) * 0.4
    local c1, c2, c3 = base | math.floor(a * 255), base | math.floor(a * (frz and 200 or 105)), base | (frz and 120 or 0)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, xa, yy, xm, yy + rh - 0.8, c1, c2, c2, c1)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, xm, yy, xb, yy + rh - 0.8, c2, c3, c3, c2)
    pt[k * 2 - 1], pt[k * 2] = math.min(xb, x1 + 30), yy + rh / 2
  end
  local tick = c.z > 30 and 20 or c.z > 10 and 4 or c.z > 4 and 2 or c.z > 1.5 and 1 or 0.25
  for t = tick, c.z, tick do
    r.ImGui_DrawList_AddLine(dl, px(t), y0, px(t), y1, 0xFFFFFF10, 1)
    text(dl, px(t) + 3, y1 - 13, ("%g s"):format(t), 0xFFFFFF60, false, 10)
  end
  for _, f in ipairs({ 100, 1000, 10000 }) do
    local yy = y0 + gh * math.log(16000 / f) / math.log(16000 / 60)
    r.ImGui_DrawList_AddLine(dl, x0, yy, x1, yy, 0xFFFFFF10, 1)
    local s = f == 100 and "100" or f == 1000 and "1k" or "10k"
    text(dl, x1 - tw(s, false, 10) - 5, yy + 1, s, 0xFFFFFF60, false, 10)
  end
  if xa > x0 + 1 then r.ImGui_DrawList_AddLine(dl, xa, y0, xa, y1, al(COL, 0.8), 1.2) end
  if not frz then glow(dl, pt, ROWS, COL, live and 0xFFF3EAFF or 0x9A9A9AFF) end
  text(dl, x1 - tw(s, true, 20) - 26, y0 + 5, s, live and 0xFFFFFFFF or 0x9A9A9AFF, true, 20)
  r.ImGui_DrawList_PopClipRect(dl)
end
function prr.tail(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, live, COL = o.tr, o.i, c.p, o.live, o.col
  local function n(k) return F.played(tr, i, P[k]) end
  local space, frz = between(TIMES, n("space")) * 2 ^ (4 * n("rate") - 2), r.TrackFX_GetParamNormalized(tr, i, P.frz) >= 0.5
  local bri, free = 2 * n("bri") - 1, r.TrackFX_GetParamNormalized(tr, i, P.psy) < 0.125
  local pre = free and between(PRE, n("pre")) / 1000 or 0
  if not free then                                   -- (in notes: 1/4 .. 1/32, times its offset)
    pre = 60 / math.max(20, r.Master_GetTempo()) / 2 ^ math.floor(r.TrackFX_GetParamNormalized(tr, i, P.psy) * 4 - 0.5) * 2 ^ (2 * n("poff") - 1)
  end
  local dl1, dl2 = prr.lift(c, tr, i, prr.dec, FS), prr.lift(c, tr, i, prr.post, FS)
  local T = {}
  for k, f in ipairs(FS) do
    local oc = math.max(0, math.log(f / 500, 2))
    T[k] = space * (1 - 0.075 * math.min(oc, 4.4) * (1 - 0.4 * bri)) * 2 ^ (H.clamp(dl1[k], -30, 12) / 6)
  end
  local lv = {}
  for k = 1, ROWS do                                 -- (dB, against the middle)
    local oc = math.log(FS[k] / 1000, 2)
    lv[k] = (bri < 0 and bri * 7 * math.max(0, oc + 1) or bri * 1.6 * oc) + dl2[k]
  end
  local gw, gh = x1 - x0, y1 - y0
  FC.tailpic(c, dl, x0, y0, x1, y1, T, lv, pre, frz, live, COL, frz and "Freeze" or space < 0.9995 and ("%.0f ms"):format(space * 1000) or ("%.2f s"):format(space))
  r.ImGui_SetCursorScreenPos(ctx, x0, y0)
  r.ImGui_InvisibleButton(ctx, "##frtail", gw, gh)
  if r.ImGui_IsItemActive(ctx) then
    local dx, ddy = r.ImGui_GetMouseDelta(ctx)
    local a = S.frtail
    if not a or a.g ~= o.guid then a = { g = o.guid, s = F.get_norm(tr, i, P.space), b = F.get_norm(tr, i, P.bri) }; S.frtail = a end
    local k = H.mods() and 0.1 or 1
    if dx ~= 0 then a.s = H.clamp(a.s + dx / gw * k, 0, 1); F.set_norm(tr, i, P.space, a.s); S.drag = "space and brightness" end
    if ddy ~= 0 then a.b = H.clamp(a.b - ddy / gh * k, 0, 1); F.set_norm(tr, i, P.bri, a.b); S.drag = "space and brightness" end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo("space and brightness") end
    S.frtail, S.drag = nil, nil
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "How long each frequency rings on: the highs at the top, time to the right\nDrag left / right: Space, up / down: Brightness (Shift: fine)")
  end
end
---------------- the picture (or an EQ) left, the keys and knobs right
function FC.pror(c, tr, i, guid, x, y, w, h, dl)
  local map, P = c.map, c.p
  local live = r.TrackFX_GetEnabled(tr, i)
  local o = { tr = tr, i = i, guid = guid, dl = dl, live = live, col = live and map.col or 0x7A7A7AFF }
  local m = map[prr.tab[guid] or ""]
  local x1, y1, rx, cy, rw, ch = FC.split(map, x, y, w, h, 186, map.kind == "snap" and math.max(480, (map.cols or 3) * 120) or 820)
  if m then
    c.sub = c.sub or {}
    m.maker = FC.maker(map)
    c.sub[m] = c.sub[m] or { map = m }
    FC.eq(c.sub[m], tr, i, guid, x, y, x1 - x + 5, y1 + 6 - y, dl)
  else
    local x0 = x + 5
    local y0 = FC.head(dl, c, x0, y + 5, x1, y1)
    prr.tabs(o, dl, x0 + 84, y + 8)
    prr.tail(o, c, dl, x0, y0, x1, y1)
  end
  y, h = cy, ch
  FC.VP.bar(o, dl, rx, y + 8, math.min(rw - 24, S.inbig and 300 or 1e9))
  listkey(dl, guid, x + w - 25, y + 8)
  local ky = y + 34
  local function sw(id, k, kx, kw, label, tip) local on = r.TrackFX_GetParamNormalized(tr, i, P[k]) >= 0.5; key(dl, tr, i, P[k], id, kx, ky, kw, label, on, on and 0 or 1, tip, label:lower(), o.col) end
  pickkey(dl, tr, i, P.style, "##frst", rx, ky, 70, { "Modern", "Vintage", "Plate" }, "Its style: a clean modern room, one with the movement of old machines, or a plate", "style", o.col)
  pickkey(dl, tr, i, P.psy, "##frps", rx + 74, ky, 58, { "Pre ms", "1/4", "1/8", "1/16", "1/32" }, "The predelay: in milliseconds or in notes\n(in notes the knob Pre makes it shorter or longer than that)", "predelay sync")
  sw("##frgt", "gon", rx + 136, 40, "GATE", "Auto gate: the tail is cut off after the time of the knob Gate")
  sw("##frfz", "frz", rx + 180, 52, "FREEZE", "Freeze: the tail stays as it is, for ever")
  sw("##frlk", "lock", rx + 236, 42, "LOCK", "Lock Mix: a preset leaves the Mix as it is, for a reverb on a send")
  local r2 = y + h - 38
  local r1 = r2 - math.min(86, math.max(46, (h - 100) * 0.55))
  for q, rowk in ipairs(map.rows) do
    for k, it in ipairs(rowk) do
      local nm, reset, bip = it[1], it[4], it[5]
      if nm == "pre" and r.TrackFX_GetParamNormalized(tr, i, P.psy) >= 0.125 then nm, reset, bip = "poff", 0.5, true
      elseif nm == "gate" and r.TrackFX_GetParamNormalized(tr, i, P.gsy) >= 0.125 then nm, reset, bip = "goff", 0.5, true end
      knob(dl, tr, i, guid, P[nm], "##fr" .. nm, it[2], it[3], rx + rw / 6 * (k - 0.5), q == 1 and r1 or r2, reset, bip or false)
    end
  end
end
end
function FC.lim(c, tr, i, guid, x, y, w, h, dl)
  local P, map, live = c.p, c.map, r.TrackFX_GetEnabled(tr, i)
  local COL = live and map.col or 0x7A7A7AFF
  local gain, top = 30 * F.played(tr, i, P.gain), -30 + 30 * F.played(tr, i, P.out)
  if map.levels then gain, top = map.levels(tr, i, P) end
  local unity = P.un and r.TrackFX_GetParamNormalized(tr, i, P.un) >= 0.5
  local ok, gs = r.TrackFX_GetNamedConfigParm(tr, i, "GainReduction_dB")
  local gnow = live and ok and math.abs(tonumber(gs) or 0) or 0
  local gy0, gy1 = y + 5 + FC.band(c), y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local gx0 = x + 5
  local gx1 = gx0 + math.min(gh, S.inbig and math.max(170, w * 0.4) or 170)
  local gw = gx1 - gx0
  local lo, hi = -48, 6
  FC.head(dl, c, gx0, gy0 - FC.band(c), gx1, gy1)
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  local function px(d) return gx0 + gw * (d - lo) / (hi - lo) end
  local function py(d) return gy1 - gh * (d - lo) / (hi - lo) end
  for d = -36, 0, 12 do
    r.ImGui_DrawList_AddLine(dl, px(d), gy0, px(d), gy1, d == 0 and 0xFFFFFF1C or 0xFFFFFF0C, 1)
    r.ImGui_DrawList_AddLine(dl, gx0, py(d), gx1, py(d), d == 0 and 0xFFFFFF1C or 0xFFFFFF0C, 1)
  end
  local ceil, up = unity and -gain or top, unity and 0 or gain
  local bend = ceil - up
  r.ImGui_DrawList_PathLineTo(dl, px(bend), py(ceil)); r.ImGui_DrawList_PathLineTo(dl, px(hi), py(hi + up)); r.ImGui_DrawList_PathLineTo(dl, px(hi), py(ceil))
  r.ImGui_DrawList_PathFillConvex(dl, al(COL, 0.2))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, gx0, py(ceil) - 9, gx1, py(ceil), al(COL, 0), al(COL, 0), al(COL, 0.22), al(COL, 0.22))
  r.ImGui_DrawList_AddLine(dl, gx0, py(ceil), gx1, py(ceil), al(COL, 0.7), 1.2)
  glow(dl, { px(lo - 30), py(lo - 30 + up), px(bend), py(ceil), px(hi + 20), py(ceil) }, 3, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local bx = H.clamp(px(bend), gx0 + 7, gx1 - 7)
  r.ImGui_DrawList_AddCircleFilled(dl, bx, py(ceil), 10, al(COL, 0.25), 24)
  r.ImGui_DrawList_AddCircleFilled(dl, bx, py(ceil), 5, live and 0xFFFFFFFF or 0xB0B0B0FF, 20)
  text(dl, gx1 - 70, gy1 - 34, ("%+.1f dB"):format(gain), COL, true, 13)
  text(dl, gx1 - 70, gy1 - 18, unity and "unity" or ((map.sayo or "out") .. " %.1f"):format(top), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fclim", gw, gh)
  if r.ImGui_IsItemActive(ctx) then
    local dx, ddy = r.ImGui_GetMouseDelta(ctx)
    local a = S.fclim
    if not a or a.g ~= guid then a = { g = guid, gain = F.get_norm(tr, i, P.gain), out = F.get_norm(tr, i, P.out) }; S.fclim = a end
    local k = (H.mods() and 0.1 or 1) * (hi - lo) / 30
    if dx ~= 0 then a.gain = H.clamp(a.gain - dx / gw * k * (map.kx and -30 / map.kx or 1), 0, 1); F.set_norm(tr, i, P.gain, a.gain); S.drag = "gain and output" end
    if ddy ~= 0 and not unity then a.out = H.clamp(a.out - ddy / gh * k * 30 / (map.ky or 30), 0, 1); F.set_norm(tr, i, P.out, a.out); S.drag = "gain and output" end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo(map.what or "gain and output") end
    S.fclim, S.drag = nil, nil
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, map.tip or "In (across) and out (up), -48 to +6 dB\nDrag left / right: gain, left is louder; up / down: the output level (Shift: fine)")
  end
  FC.reduction(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, ok, gnow, COL)
end

---------------------------------------------------------------- ReaGate, ReaLimit, ReaXcomp, ReaVerbate and OTT
do
local GREY = FC.MAKERS.COCKOS
local function played(tr, i, p) return F.played(tr, i, p) end
local function fdb(n) return n <= 0 and -150 or 20 * math.log(2 * n, 10) end      -- (Cockos' volume: 0.5 = 0 dB)
-- ReaGate: under the threshold nothing, or what Dry lets through. It opens at the threshold and closes the hysteresis
-- under it (measured 2026-12-30). It does not tell what it does now: the right picture is how it opens and closes
local rgate = { kind = "comp", w = 500, kc = 1,
  p = { thr = "Threshold", att = "Attack", rel = "Release", pre = "Pre-open", hold = "Hold", lp = "Lowpass", hp = "Hipass", sc = "SignIn", dry = "Dry", wet = "Wet", hyst = "Hysteresis", pf = "Preview Filter", rms = "RMS size", inv = "Invert Wet" },
  at = { thr = 0, att = 1, rel = 2, pre = 3, hold = 4, lp = 5, hp = 6, sc = 7, dry = 9, wet = 10, hyst = 12, pf = 13, rms = 14, inv = 18 }, least = 21,
  knobs = { { "thr", "Thresh", "light", 0.05, FC.FADER }, { "hyst", "Hyster", "light", 0.5, FC.FADER }, { "pre", "Pre", "mid", 0 }, { "att", "Attack", "light", 0.006, 3 }, { "hold", "Hold", "mid", 0, 2 },
    { "rel", "Release", "light", 0.02, 3 }, { "rms", "RMS", "dark", 0, 3.4 }, { "dry", "Dry", "dark", 0, FC.FADER }, { "wet", "Wet", "dark", 0.5, FC.FADER } },
  keys = { { "sc", "SIDE 3/4", "Sidechain: it listens to channels 3/4 of this track instead of its own sound\n(send the track that should open this one to channels 3/4)", four = true, on = 2 / 1084, is = function(n) return n > 0.5 / 1084 end },
    { "pf", "LISTEN", "Listen to what it hears (through its lowpass and hipass): to set the threshold. Switch it off again after that" } } }
function rgate.shape(tr, i, P)
  local thr, hy = fdb(played(tr, i, P.thr)), math.min(0, fdb(played(tr, i, P.hyst)))
  local shut = -fdb(played(tr, i, P.dry))
  return { kt = "thr", kr = "hyst", thr = thr, ratio = 2, dir = 1, warp = FC.FADER, sg = -1, tn = function(v) return H.clamp(0.5 * 10 ^ (v / 20), 0, 1) end, from = thr + hy,
    say = hy < -0.05 and ("shut %.1f"):format(math.max(-150, thr + hy)) or "no hysteresis", what = "threshold and hysteresis",
    tip = "In (across) and out (up), -60 to 0 dB: open over the line, closed under the band beside it\nDrag left / right: threshold, down: more hysteresis (Shift: fine)",
    g = function(d) return d >= thr + hy and 0 or H.clamp(shut, 0, 100) end }
end
function rgate.side(c, tr, i, guid, x, y, w, dl, gx1, gy0, gy1, COL)
  local P, live = c.p, r.TrackFX_GetEnabled(tr, i)
  local x0, x1 = gx1 + 5, x + w - 6
  screen(dl, x0, gy0 - FC.band(c), x1, gy1)
  listkey(dl, guid, x1 - 21, gy0 - 10)
  local pre, att, hold, rel = 250 * played(tr, i, P.pre), 500 * played(tr, i, P.att), 1000 * played(tr, i, P.hold), 5000 * played(tr, i, P.rel)
  local long = math.max(60, (pre + att + hold + rel) * 0.45, att * 1.4)
  local from = pre + long * 0.12
  local all = from + long + hold + rel + long * 0.25
  c.z = (c.z or all) + (all - (c.z or all)) * 0.2     -- (the scale glides)
  local function px(t) return x0 + 4 + (x1 - x0 - 8) * t / c.z end
  local top, bot = gy0 + 16, gy1 - 18
  r.ImGui_DrawList_PushClipRect(dl, x0, gy0, x1, gy1, true)
  local tick = 1
  for _, q in ipairs({ 5, 10, 20, 50, 100, 200, 500, 1000, 2000 }) do if c.z / tick > 7 then tick = q end end
  for t = tick, c.z - from, tick do
    r.ImGui_DrawList_AddLine(dl, px(from + t), gy0, px(from + t), gy1, 0xFFFFFF0C, 1)
    text(dl, px(from + t) + 3, gy1 - 13, t >= 1000 and ("%g s"):format(t / 1000) or ("%d ms"):format(t), 0xFFFFFF48, false, 10)
  end
  -- (the sound: a soft hill)
  local n = 28
  for k = 0, n - 1 do
    local a, b = from + long * k / n, from + long * (k + 1) / n
    local q = (k + 0.5) / n
    local v = math.min(1, q * 14) * (1 - 0.55 * q)
    r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(a), bot - (bot - top) * 0.82 * v, px(b), bot, 0xFFFFFF38, 0xFFFFFF38, 0xFFFFFF10, 0xFFFFFF10)
  end
  local t = { from - pre, from - pre + math.max(att, c.z * 0.002), from + long + hold, from + long + hold + math.max(rel, c.z * 0.002) }
  local cc, c0 = al(COL, 0.30), al(COL, 0.04)
  r.ImGui_DrawList_AddQuadFilled(dl, px(t[1]), bot, px(t[2]), top, px(t[3]), top, px(t[4]), bot, al(COL, 0.13))
  if hold > 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(from + long), top, px(t[3]), bot, cc, cc, c0, c0) end
  glow(dl, { x0, bot, px(t[1]), bot, px(t[2]), top, px(t[3]), top, px(t[4]), bot, x1, bot }, 6, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local s = "opens"
  text(dl, px(t[2]) + 6, top + 4, s, 0xFFFFFF70, false, 10)
  text(dl, H.clamp((px(t[3]) + px(t[4])) / 2 + 8, x0, x1 - 34), (top + bot) / 2 - 12, "closes", 0xFFFFFF70, false, 10)
  r.ImGui_DrawList_PopClipRect(dl)
  D.nhit("##rgenv", x0, gy0, x1 - x0, gy1 - gy0, "How it opens and closes round a sound (the grey hill): Pre, Attack, Hold and Release\n(ReaGate does not tell what it does at this moment)")
end
FC.MAPS[#FC.MAPS + 1] = { "reagate", rgate }

-- ReaLimit: everything goes up by ceiling - threshold and stops at the ceiling (measured 2026-12-30)
FC.MAPS[#FC.MAPS + 1] = { "realimit", { kind = "lim", w = 430, kc = 0, col = 0xFF8A3DFF, kx = 72, ky = 24, sayo = "ceiling", what = "threshold and ceiling",
  tip = "In (across) and out (up), -48 to +6 dB\nDrag left / right: threshold, left is louder; up / down: the ceiling (Shift: fine)",
  levels = function(tr, i, P) local c = -24 + 24 * played(tr, i, P.out) return c - (-60 + 72 * played(tr, i, P.gain)), c end,
  p = { gain = "Threshold", out = "Ceiling", rel = "Release" }, at = { gain = 0, out = 1, rel = 2 }, least = 3,
  knobs = { { "gain", "Thresh", "light", 60 / 72 }, { "out", "Ceiling", "light", 1 }, { "rel", "Release", "mid", 0.3548 } }, keys = {} } }

-- ReaXcomp. Its bands were read from renders (2026-12-30): each takes a low pass (Q 1, 12 dB per octave) out of what the
-- ones under it left; within 0.5 dB
local xc = { kind = "xcomp", w = 640 }
function xc.count(tr, i) return math.floor((r.TrackFX_GetNumParams(tr, i) - 3) / 12) end
function xc.ok(tr, i) return xc.count(tr, i) >= 1 end
FC.MAPS[#FC.MAPS + 1] = { "reaxcomp", xc }
function FC.xcomp(c, tr, i, guid, x, y, w, h, dl)
  local live, nb = r.TrackFX_GetEnabled(tr, i), xc.count(tr, i)
  local gy0, gy1 = y + 5 + FC.BAND, y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local gx0, gx1 = x + 5, x + w - 6
  local gw = gx1 - gx0
  FC.head(dl, c, gx0, gy0 - FC.BAND, gx1, gy1)
  listkey(dl, guid, gx1 - 21, gy0 - 10)
  local TOP, BOT = 12, -60
  local function py(d) return gy1 - gh * (H.clamp(d, BOT - 9, TOP + 9) - BOT) / (TOP - BOT) end
  local function px(f) return gx0 + gw * math.log(H.clamp(f, 20, 20000) / 20) / LN end
  local function v(b, k) local p = (b - 1) * 12 + k return (value(tr, i, guid, p, played(tr, i, p))) end
  local function on(b, k) return r.TrackFX_GetParamNormalized(tr, i, (b - 1) * 12 + k) >= 0.7 end
  r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
  for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
    r.ImGui_DrawList_AddLine(dl, px(f), gy0, px(f), gy1, 0xFFFFFF0C, 1)
    if f == 100 or f == 1000 or f == 10000 then text(dl, px(f) + 3, gy1 - 13, f == 100 and "100" or f == 1000 and "1k" or "10k", 0xFFFFFF48, false, 10) end
  end
  for d = -48, 0, 12 do
    r.ImGui_DrawList_AddLine(dl, gx0, py(d), gx1, py(d), d == 0 and 0xFFFFFF26 or 0xFFFFFF0C, 1)
    if d > -48 then text(dl, gx1 - 24, py(d) + 1, ("%d"):format(d), 0xFFFFFF48, false, 10) end
  end
  local sel = math.min(nb, FC.sel[guid] or 1)
  local B, sig = {}, { nb, gw }
  local lo = 20
  local mx, my = r.ImGui_GetMousePos(ctx)
  for b = 1, nb do
    local e = { f = v(b, 0), gain = v(b, 1), thr = v(b, 2), ratio = math.max(0.1, v(b, 3)), knee = v(b, 4), on = on(b, 11), col = HUES[(b - 1) % #HUES + 1] }
    if e.gain < -149 then e.gain = -150 end
    e.lo, e.hi = lo, b == nb and 20000 or H.clamp(e.f, lo, 20000)
    lo = e.hi
    -- (how far a sound of 0 dB comes out)
    local o, s = -e.thr, 1 - 1 / e.ratio
    local d = math.max(0, o)
    if e.knee > 0.05 and math.abs(o) < e.knee then d = d + 20 * math.log((1 + 10 ^ (-math.abs(o) / 20)) / (1 + 10 ^ (-e.knee / 20)), 10) end
    e.gr = e.on and s * d or 0
    B[b] = e
    sig[#sig + 1] = ("%.1f/%.2f/%.2f/%s"):format(e.f, e.on and e.gain or 0, e.gr, tostring(e.on))
  end
  local hot = S.fcxc and S.fcxc.g == guid and S.fcxc or nil
  local over
  if mx > gx0 and mx < gx1 and my > gy0 and my < gy1 then
    for b = 1, nb do
      if b < nb and math.abs(mx - px(B[b].hi)) < 6 then over = { x = b } break end
      if mx >= px(B[b].lo) and mx <= px(B[b].hi) then over = { b = b } end
    end
  end
  for b, e in ipairs(B) do
    local a, z = px(e.lo) + 1, px(e.hi) - 1
    local col = live and e.on and e.col or 0x6A6A6AFF
    if z > a then
      local yt, yo = py(e.thr), py(-e.gr)
      local m = b == sel and 1 or 0.55
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, a, yt, z, gy1, al(col, 0.16 * m), al(col, 0.16 * m), al(col, 0.02), al(col, 0.02))
      if e.thr < 0 then                              -- (what is over the threshold, squeezed to this)
        if e.gr >= 0 then
          r.ImGui_DrawList_AddRectFilledMultiColor(dl, a, yo, z, yt, al(col, 0.55 * m), al(col, 0.55 * m), al(col, 0.22 * m), al(col, 0.22 * m))
          r.ImGui_DrawList_AddRectFilledMultiColor(dl, a, py(0), z, yo, al(col, 0.02), al(col, 0.02), al(col, 0.13 * m), al(col, 0.13 * m))
        else r.ImGui_DrawList_AddRectFilledMultiColor(dl, a, yo, z, yt, al(col, 0.62 * m), al(col, 0.62 * m), al(col, 0.22 * m), al(col, 0.22 * m)) end
      end
      r.ImGui_DrawList_AddLine(dl, a, yt, z, yt, al(col, b == sel and 1 or 0.75), (b == sel or over and over.b == b) and 2 or 1.2)
      if z - a > 46 then
        text(dl, a + 5, H.clamp(yt + 3, gy0 + 3, gy1 - 28), ("%.1f"):format(e.thr), col, true, 11)
        if z - a > 74 then text(dl, a + 38, H.clamp(yt + 3, gy0 + 3, gy1 - 28), ("%.1f:1"):format(e.ratio), 0xFFFFFF80, false, 11) end
      end
    end
    if b < nb then
      local h1 = over and over.x == b or hot and hot.x == b
      r.ImGui_DrawList_AddLine(dl, px(e.hi), gy0, px(e.hi), gy1, h1 and 0xFFFFFFC0 or 0xFFFFFF50, 1.2)
      r.ImGui_DrawList_AddTriangleFilled(dl, px(e.hi) - 5, gy0, px(e.hi) + 5, gy0, px(e.hi), gy0 + 7, h1 and 0xFFFFFFFF or 0xB0B0B0FF)
    end
  end
  -- the line: a sound of 0 dB at every frequency, as it comes out
  sig = table.concat(sig, "|")
  local cv, np = c.cv, 121
  if not cv or cv.sig ~= sig then
    cv = { sig = sig }
    for k = 1, np do
      local f = 20 * 1000 ^ ((k - 1) / (np - 1))
      local sr, si, lr, li = 0, 0, 1, 0                 -- (the sum, and what is left)
      for b, e in ipairs(B) do
        local G = 10 ^ ((e.on and e.gain - e.gr or 0) / 20)
        local br, bi = lr, li
        if b < nb then
          local q = f / math.max(20, e.f)
          local a = 1 - q * q
          local m = a * a + q * q
          local pr, pi = a / m, -q / m
          br, bi = lr * pr - li * pi, lr * pi + li * pr
          lr, li = lr - br, li - bi
        end
        sr, si = sr + G * br, si + G * bi
      end
      cv[k] = 10 * math.log(math.max(1e-12, sr * sr + si * si), 10)
    end
    c.cv = cv
  end
  local pt = {}
  for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + gw * (k - 1) / (np - 1), py(cv[k]) end
  glow(dl, pt, np, live and C.accent or 0x707070FF, live and 0xFFF3EAFF or 0x9A9A9AFF)
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fcxc", gw, gh)
  local function pp(b, k) return (b - 1) * 12 + k end
  if r.ImGui_IsItemActivated(ctx) and over then
    if over.b then sel = over.b; FC.sel[guid] = sel end
    local b = over.b or over.x
    S.fcxc = { g = guid, b = over.b, x = over.x, oy = over.b and my - py(B[b].thr) or 0, ox = over.x and mx - px(B[b].hi) or 0, s = 1 - 1 / B[b].ratio }
  end
  local a = S.fcxc
  if a and a.g == guid then
    if r.ImGui_IsItemActive(ctx) then
      local dx, ddy = r.ImGui_GetMouseDelta(ctx)
      local fine = H.mods()
      if fine then a.ox, a.oy = a.ox + dx * 0.9, a.oy + ddy * 0.9 end
      if a.x and dx ~= 0 then
        local f = 20 * 1000 ^ H.clamp((mx - a.ox - gx0) / gw, 0, 1)
        F.set_norm(tr, i, pp(a.x, 0), FC.find(tr, i, pp(a.x, 0), H.clamp(f, B[a.x].lo * 1.05, B[a.x + 1].hi / 1.05))); S.drag = "crossover"
      elseif a.b then
        if ddy ~= 0 then F.set_norm(tr, i, pp(a.b, 2), FC.find(tr, i, pp(a.b, 2), H.clamp(BOT + (TOP - BOT) * (gy1 - my + a.oy) / gh, BOT, TOP))); S.drag = "threshold and ratio" end
        if dx ~= 0 then
          a.s = H.clamp(a.s + dx / 160 * (fine and 0.1 or 1), -1, 0.99)
          F.set_norm(tr, i, pp(a.b, 3), FC.find(tr, i, pp(a.b, 3), 1 / (1 - a.s))); S.drag = "threshold and ratio"
        end
      end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then undo(S.drag) end
      S.fcxc, S.drag = nil, nil
    end
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "The bands: over its threshold a sound is squeezed to the bright part (ratio under 1: made louder)\nThe line: how a sound of 0 dB comes out, without the make-up (ReaXcomp does not tell what it does now)\nDrag a band: up / down the threshold, left / right the ratio; a border: the crossover (Shift: fine)")
  end
  -- under it: the bands and the chosen one's knobs
  local by, e = gy1 + 6, B[sel]
  for b = 1, math.min(8, nb) do
    local cx, cy = x + 17 + (b - 1) * 21, by + 10
    local o = B[b]
    local hit, ho = D.nhit("##fxb" .. b, cx - 10, cy - 10, 20, 20, "Band " .. b .. (o.on and "" or " (off)") .. "\nClick: choose, double-click: on / off")
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 8.5, o.on and (b == sel and o.col or al(o.col, ho and 0.55 or 0.32)) or (ho and 0x383838FF or 0x2A2A2AFF), 24)
    if b == sel then r.ImGui_DrawList_AddCircle(dl, cx, cy, 9.5, o.on and 0xFFFFFFFF or 0x9A9A9AFF, 24, 1.3) end
    text(dl, cx - tw(tostring(b), true, 11) / 2, cy - 7, tostring(b), o.on and (b == sel and 0x101010FF or 0xE6E6E6FF) or 0x7A7A7AFF, true, 11)
    if hit then FC.sel[guid] = b end
    if ho and r.ImGui_IsMouseDoubleClicked(ctx, 0) then M.tset(tr, i, pp(b, 11), o.on and 0 or 1, "band on / off") end
  end
  local function tk(id, k, kx, ky, kw, label, tip)
    local o = on(sel, k)
    key(dl, tr, i, pp(sel, k), id, kx, ky, kw, label, o, o and 0 or 1, tip, label:lower(), e.col)
  end
  tk("##fxon", 11, x + 8, by + 27, 34, e.on and "ON" or "OFF", "This band on / off: off, its sound goes through as it is")
  tk("##fxmk", 8, x + 46, by + 27, 62, "MAKE-UP", "Auto make-up: a part of what the compression takes off comes back")
  tk("##fxar", 9, x + 112, by + 27, 64, "AUTO REL", "Auto release: the release follows the signal")
  tk("##fxfb", 10, x + 180, by + 27, 36, "FB", "Feedback: it listens to its own output, softer, as old compressors do")
  local kx = x + 226
  local ks = (x + w - 6 - kx) / 8
  for k, it in ipairs({ { 2, "Thresh", "light", 0.5 }, { 3, "Ratio", "light", 0.3254 }, { 4, "Knee", "mid", 0 }, { 5, "Attack", "light", 0.06 }, { 6, "Release", "light", 0.273 }, { 7, "RMS", "dark", 0.02 }, { 1, "Gain", "light", 0.5, true }, { 0, "Top Hz", "dark", nil } }) do
    knob(dl, tr, i, guid, pp(sel, it[1]), "##fxk" .. it[1], it[2], it[3], kx + ks * (k - 0.5), by + 16, it[4], it[5] or false)
  end
end

-- OTT. Its curves were measured with slow steps in each band (2026-12-30): between two thresholds nothing but gain, over the
-- upper one about 0.95 dB off per dB, under the lower one 0.73 up; within about 1 dB. It does not tell what it does now
local OG, OCOL = { { up = -43.5, dn = -36.7, g = 15, w = 1 }, { up = -46, dn = -33.5, g = 11.3, w = 0.93 }, { up = -44.5, dn = -39.7, g = 14.8, w = 0.95 } }, 0xFF6FB5FF
local ott = { kind = "ott", w = 590, col = OCOL }
function ott.ok(tr, i)
  local function n(p) return (select(2, r.TrackFX_GetParamName(tr, i, p, ""))) end
  return n(0) == "Depth" and n(5) == "Thresh L" and n(10) == "Gain H" and n(18) == "Dnwd Strgth"
end
FC.MAPS[#FC.MAPS + 1] = { "ott", ott }
FC.MAPS[#FC.MAPS + 1] = { "ott_x64", ott }
function FC.ott(c, tr, i, guid, x, y, w, h, dl)
  local live = r.TrackFX_GetEnabled(tr, i)
  local COL = live and OCOL or 0x7A7A7AFF
  local function n(p) return played(tr, i, p) end
  local function set(p) return r.TrackFX_GetParamNormalized(tr, i, p) >= 0.05 end
  local gy0, gy1 = y + 5 + FC.BAND, y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local depth, us, ds = n(0), 2 * n(17), 2 * n(18)
  local function wide(q) return q <= 0.5 and math.max(-48, fdb(q)) or q < 0.75 and 56 * (q - 0.5) or 14 + 20.4 * (q - 0.75) end
  local ing, outg = wide(n(2)), wide(n(3))
  local pw = (w - 160) / 3
  for b = 1, 3 do
    local gx0 = x + 5 + (b - 1) * pw
    local gx1 = gx0 + pw - 5
    local gw = gx1 - gx0
    local G = OG[b]
    if b == 1 then FC.head(dl, c, gx0, gy0 - FC.BAND, gx1, gy1) else screen(dl, gx0, gy0 - FC.BAND, gx1, gy1) end
    local s = b == 1 and "LOW" or b == 2 and "MID" or "HIGH"
    text(dl, gx1 - tw(s, true, 10) - 6, gy0 - 10, s, COL, true, 10)
    local function px(d) return gx0 + gw * (d + 60) / 60 end
    local function py(d) return gy1 - gh * (H.clamp(d, -70, 12) + 60) / 66 end
    r.ImGui_DrawList_PushClipRect(dl, gx0, gy0, gx1, gy1, true)
    for d = -48, 0, 12 do
      r.ImGui_DrawList_AddLine(dl, px(d), gy0, px(d), gy1, 0xFFFFFF0C, 1)
      r.ImGui_DrawList_AddLine(dl, gx0, py(d), gx1, py(d), d == 0 and 0xFFFFFF1C or 0xFFFFFF0C, 1)
    end
    r.ImGui_DrawList_AddLine(dl, gx0, py(-60), gx1, py(0), 0xFFFFFF26, 1)
    local sh = 24 * (2 * n(4 + b) - 1)
    local up, dn = G.up + sh - ing, G.dn + sh - ing        -- (where they are for the sound that comes in)
    local bu, bd = set(10 + b), set(13 + b)
    local gb = fdb(n(7 + b))
    local function out(d)
      local g = G.g
      if d < up and not bu then g = g + math.min(1.5, 0.73 * us) * (up - d) end
      if d > dn and not bd then g = g - math.min(1.35, G.w * ds) * (d - dn) end
      return d + ing + g * depth + math.max(-80, gb) + outg
    end
    if not bd and dn < 0 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(dn), gy0, gx1, gy1, 0xFF8A3D14, 0xFF8A3D38, 0xFF8A3D0C, 0xFF8A3D04) end
    if not bu and up > -60 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, gx0, gy0, px(up), gy1, 0x4FC3FF38, 0x4FC3FF14, 0x4FC3FF04, 0x4FC3FF0C) end
    local pt, np = {}, 41
    for k = 0, np - 1 do
      local d = -60 + 1.5 * k
      pt[k * 2 + 1], pt[k * 2 + 2] = px(d), py(out(d))
    end
    glow(dl, pt, np, COL, live and 0xFFF0F8FF or 0x9A9A9AFF)
    r.ImGui_DrawList_PopClipRect(dl)
    r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
    r.ImGui_InvisibleButton(ctx, "##fcott" .. b, gw, gh)
    if r.ImGui_IsItemActive(ctx) then
      local dx, ddy = r.ImGui_GetMouseDelta(ctx)
      local a = S.fcott
      if not a or a.g ~= guid or a.b ~= b then a = { g = guid, b = b, t = F.get_norm(tr, i, 4 + b), v = FC.FADER.to(F.get_norm(tr, i, 7 + b)) }; S.fcott = a end
      local k = H.mods() and 0.1 or 1
      if dx ~= 0 then a.t = H.clamp(a.t + dx / gw * k * 60 / 48, 0, 1); F.set_norm(tr, i, 4 + b, a.t); S.drag = "threshold and gain" end
      if ddy ~= 0 then a.v = H.clamp(a.v - ddy / gh * k * 0.7, 0, 1); F.set_norm(tr, i, 7 + b, FC.FADER.from(a.v)); S.drag = "threshold and gain" end
    end
    if r.ImGui_IsItemDeactivated(ctx) then
      if S.drag then undo("threshold and gain") end
      S.fcott, S.drag = nil, nil
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, ("%s: in (across) and out (up), at Depth and the gains as they are\nBlue: soft sounds go up; orange: loud ones go down (OTT does not tell what it does now)\nDrag left / right: the thresholds, up / down: the gain (Shift: fine)"):format(b == 1 and "Under 88 Hz" or b == 2 and "88 Hz to 2.5 kHz" or "Over 2.5 kHz"))
    end
    local ky = gy1 + 22
    knob(dl, tr, i, guid, 4 + b, "##fot" .. b, "Thresh", "light", gx0 + 20, ky, 0.5, true)
    knob(dl, tr, i, guid, 7 + b, "##fog" .. b, "Gain", "light", gx0 + 63, ky, 0.5, false, FC.FADER)
    local kx = gx1 - 48
    key(dl, tr, i, 10 + b, "##fou" .. b, kx, gy1 + 9, 48, "UP", not bu, bu and 0 or 1, "Soft sounds in this band go up: on / off", "upward compression", 0x4FC3FFFF)
    key(dl, tr, i, 13 + b, "##fod" .. b, kx, gy1 + 30, 48, "DOWN", not bd, bd and 0 or 1, "Loud sounds in this band go down: on / off", "downward compression", 0xFF8A3DFF)
  end
  local rx = x + w - 148
  listkey(dl, guid, x + w - 25, y + 5)
  local cl = set(4)
  key(dl, tr, i, 4, "##focl", rx, y + 7, 60, "CLEAN", cl, cl and 0 or 1, "Clean crossover: the bands are split without a change in phase", "clean crossover", COL)
  local r2 = y + h - 38
  local r1 = r2 - math.min(86, math.max(46, (h - 100) * 0.55))
  for q, row in ipairs({ { { 0, "Depth", 1 }, { 17, "Up", 0.5 }, { 18, "Down", 0.5 } }, { { 1, "Time", 0.5 }, { 2, "In", 0.5, true }, { 3, "Out", 0.5, true } } }) do
    for k, it in ipairs(row) do knob(dl, tr, i, guid, it[1], "##foo" .. it[1], it[2], (q == 1 or k == 1) and "light" or "dark", rx + 142 / 3 * (k - 0.5), q == 1 and r1 or r2, it[3], it[4] or false) end
  end
end

-- ReaVerbate: how long it rings was measured from renders (2026-12-30, about 10 % off): it goes round in loops of 35 ms,
-- each time Room size (in %) of it is left, and Dampening takes the highs off faster
local rv = { kind = "verb", w = 540, pw = 250, p = { wet = "Wet", dry = "Dry", room = "Room size", damp = "Dampening", wid = "Width", del = "Delay", lp = "Lowpass", hp = "Hipass" },
  at = { wet = 0, dry = 1, room = 2, damp = 3, wid = 4, del = 5, lp = 6, hp = 7 }, least = 8,
  row = { { "room", "Room", "light", 0.2941 }, { "damp", "Damp", "light", 0.5 }, { "del", "Delay", "mid", 0, false, 2 }, { "wid", "Width", "mid", 1, true }, { "hp", "Hipass", "dark", 0, false, 3 }, { "lp", "Lowpass", "dark", 1, false, 2 },
    { "wet", "Wet", "light", 0.25, false, FC.FADER }, { "dry", "Dry", "light", 0.5, false, FC.FADER } } }
FC.MAPS[#FC.MAPS + 1] = { "reaverbate", rv }
function FC.verb(c, tr, i, guid, x, y, w, h, dl)
  local P, live = c.p, r.TrackFX_GetEnabled(tr, i)
  local COL = live and C.accent or 0x7A7A7AFF
  local x0, x1, y1 = x + 5, x + w - 6, y + h - 60
  local y0 = FC.head(dl, c, x0, y + 5, x1, y1)
  listkey(dl, guid, x1 - 21, y0 - 10)
  local fb, da = 0.3 + 0.68 * played(tr, i, P.room), 0.35 * played(tr, i, P.damp)
  local lp, hp = 20000 * played(tr, i, P.lp), 20000 * played(tr, i, P.hp)
  local T, lv = {}, {}
  for k, f in ipairs(FC.FS) do
    local d = 20 * math.log(fb, 10) + 20 * math.log((1 - da) / math.sqrt(1 - 2 * da * math.cos(2 * math.pi * f / 48000) + da * da), 10)
    T[k] = -60 / d * 0.0352
    lv[k] = -10 * math.log(1 + (hp / f) ^ 4, 10) - (lp < 19900 and 10 * math.log(1 + (f / math.max(20, lp)) ^ 4, 10) or 0)
  end
  local t1 = -60 / (20 * math.log(fb, 10)) * 0.0352
  FC.tailpic(c, dl, x0, y0, x1, y1, T, lv, 0.5 * played(tr, i, P.del), false, live, COL, t1 < 0.9995 and ("%.0f ms"):format(t1 * 1000) or ("%.2f s"):format(t1))
  r.ImGui_SetCursorScreenPos(ctx, x0, y0)
  r.ImGui_InvisibleButton(ctx, "##fcverb", x1 - x0, y1 - y0)
  if r.ImGui_IsItemActive(ctx) then
    local dx, ddy = r.ImGui_GetMouseDelta(ctx)
    local a = S.frtail
    if not a or a.g ~= guid then a = { g = guid, s = F.get_norm(tr, i, P.room), b = F.get_norm(tr, i, P.damp) }; S.frtail = a end
    local k = H.mods() and 0.1 or 1
    if dx ~= 0 then a.s = H.clamp(a.s + dx / (x1 - x0) * k, 0, 1); F.set_norm(tr, i, P.room, a.s); S.drag = "room and dampening" end
    if ddy ~= 0 then a.b = H.clamp(a.b + ddy / (y1 - y0) * k, 0, 1); F.set_norm(tr, i, P.damp, a.b); S.drag = "room and dampening" end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo("room and dampening") end
    S.frtail, S.drag = nil, nil
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "How long each frequency rings on: the highs at the top, time to the right\nDrag left / right: Room size, down: more Dampening (Shift: fine)")
  end
  for k, it in ipairs(rv.row) do knob(dl, tr, i, guid, P[it[1]], "##fv" .. it[1], it[2], it[3], x + 5 + (w - 11) / 8 * (k - 0.5), y1 + 22, it[4], it[5] or false, it[6]) end
end
end

---------------------------------------------------------------- u-he Diva
-- The part of Diva you turn while playing; the rest stays in the list and in its own window. Which knob does something in
-- which oscillator / filter model was measured from renders (2026-12-21). The cutoff goes by note, an octave down
-- (69 = 220 Hz). The filter picture and the envelopes show the shape, they are not measured
local diva = { kind = "synth", w = 691 }
diva.SRC = { "none", "ModWhl", "PitchW", "CtrlA", "CtrlB", "Gate", "Velocity", "Pressure", "KeyFollow", "KeyFollow2", "Alternate", "Random",
  "StackVoice", "VoiceMap", "Env1", "Env2", "LFO1", "LFO2", "Rectify", "Invert", "Quant", "Lag", "Adder", "Multiply" }
diva.LFOW = { "sine", "triangle", "saw up", "saw down", "sqr hi-lo", "sqr lo-hi", "rand hold", "rand glide" }
diva.DIG = { "Multisaw", "TriWrap", "Noise", "Feedback", "Pulse", "Saw", "Triangle" }
diva.OSCM = { "Triple VCO", "Dual VCO", "DCO", "Dual VCO Eco", "Digital" }
diva.FLTM = { "Ladder", "Cascade", "Multimode", "BITE", "Uhbie" }
-- per oscillator model: two rows of knobs { parameter, label, both ways }, keys { parameter, label, tip }, lists { parameter, name, items }
diva.OSC = {
  { { { 86, "Tune 1", true }, { 87, "Tune 2", true }, { 88, "Tune 3", true }, { 91, "Shape 1" }, { 92, "Shape 2" }, { 93, "Shape 3" } },
    { { 97, "Vol 1" }, { 98, "Vol 2" }, { 99, "Vol 3" }, { 94, "FM" }, { 122, "Noise" } },
    { { 95, "SYNC 2", "Oscillator 2 follows oscillator 1" }, { 121, "SYNC 3", "Oscillator 3 follows oscillator 1" } } },
  { { { 86, "Tune 1", true }, { 87, "Tune 2", true }, { 96, "Mix" }, { 90, "Width" }, { 108, "PWM", true }, { 94, "FM" } }, {},
    { { 95, "SYNC", "Oscillator 2 follows oscillator 1" } }, nil,
    { { "1", { { 111, "TRI" }, { 113, "SAW" }, { 114, "PWM" }, { 119, "NOISE" } } }, { "2", { { 112, "SINE" }, { 116, "SAW" }, { 117, "PULSE" }, { 118, "PWM" } } } } },
  { { { 86, "Tune", true }, { 99, "Sub" }, { 122, "Noise" }, { 90, "Width" }, { 108, "PWM", true } }, {}, {},
    { { 100, "Pulse", { "off", "1/2", "1/4", "pwm" } }, { 101, "Saw", { "off", "saw", "gaps", "pwm", "comb", "comb gaps" } }, { 102, "Sub", { "square", "1/4", "mixed", "pulses", "-2 oct", "-2 oct 1/4" } } } },
  { { { 86, "Tune 1", true }, { 87, "Tune 2", true }, { 97, "Vol 1" }, { 98, "Vol 2" }, { 90, "Width" }, { 108, "PWM", true } },
    { { 131, "Wave 1" }, { 132, "Wave 2" } }, { { 133, "RING", "Ring modulation in place of the pulse" } } },
  { { { 86, "Tune 1", true }, { 87, "Tune 2", true }, { 96, "Mix" }, { 94, "FM" }, { 264, "Shape 2" }, { 266, "Shape 4" } }, {},
    { { 95, "SYNC", "Oscillator 2 follows oscillator 1" }, { 133, "RING", "Ring modulation" } },
    { { 278, "Osc 1", diva.DIG }, { 279, "Osc 2", diva.DIG } } },
}
diva.FX = { "Chorus", "Phaser", "Plate", "Delay", "Rotary" }
function diva.ok(tr, i)
  for p, n in pairs({ [35] = "Sustain", [85] = "Model", [96] = "OscMix", [147] = "Model", [148] = "Frequency", [151] = "FreqModDepth", [168] = "Volume",
    [133] = "RingmodPulse", [217] = "Module", [278] = "DigitalType1" }) do
    if select(2, r.TrackFX_GetParamName(tr, i, p, "")) ~= n then return false end
  end
  return true
end
FC.MAPS[#FC.MAPS + 1] = { "diva", diva }

-- a small list key: what is chosen now, a click opens the choices
function pickkey(dl, tr, i, p, id, x, y, w, items, tip, what, col, own)      -- (own: more than one parameter, { cur, set })
  local n = #items
  local cur = own and own.cur or math.floor(r.TrackFX_GetParamNormalized(tr, i, p) * (n - 1) + 0.5) + 1
  local s = items[cur] or "?"
  local hit, hov = D.nhit(id, x, y, w, 18, tip)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 18, hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
  text(dl, x + 7, y + 3, s, col or 0xD0D0D0FF, true, 11)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 12, y + 7, x + w - 5, y + 7, x + w - 8.5, y + 11, 0x8A8A8AFF)
  if hit then r.ImGui_OpenPopup(ctx, id .. "m") end
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    for k, t in ipairs(items) do
      if t ~= "" and U.mi(t, nil, k == cur) then if own then own.set(k) else M.tset(tr, i, p, (k - 1) / (n - 1), what) end end
    end
    r.ImGui_EndPopup(ctx)
  end
  return cur
end
-- the amount of a modulation: the knob carries the name of its source, a click on the name picks another one
local function srcknob(dl, tr, i, guid, ps, pd, id, cx, cy, what)
  local n = #diva.SRC
  local cur = math.floor(r.TrackFX_GetParamNormalized(tr, i, ps) * (n - 1) + 0.5) + 1
  knob(dl, tr, i, guid, pd, id, "", "mid", cx, cy, 0.5, true)
  local s = diva.SRC[cur] or "?"
  local w = tw(s, false, 11)
  local hit, hov = D.nhit(id .. "s", cx - 22, cy + 16, 44, 15, what .. ", by " .. s .. "\nClick: another source")
  text(dl, cx - w / 2 - 3, cy + 17, s, hov and C.text or C.accent, false, 11)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + w / 2 - 1, cy + 22, cx + w / 2 + 5, cy + 22, cx + w / 2 + 2, cy + 26, 0x8A8A8AFF)
  if hit then r.ImGui_OpenPopup(ctx, id .. "m") end
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    for k, t in ipairs(diva.SRC) do
      if U.mi(t, nil, k == cur) then M.tset(tr, i, ps, (k - 1) / (n - 1), what .. " source") end
    end
    r.ImGui_EndPopup(ctx)
  end
end
-- a drag on a picture: fa(dx, dy, fine) sets, the undo comes at the end
local function dragpad(id, x0, y0, x1, y1, tip, what, fa)
  r.ImGui_SetCursorScreenPos(ctx, x0, y0)
  r.ImGui_InvisibleButton(ctx, id, x1 - x0, y1 - y0)
  if r.ImGui_IsItemActive(ctx) then
    local dx, dy = r.ImGui_GetMouseDelta(ctx)
    if dx ~= 0 or dy ~= 0 then
      local k = H.mods() and 0.15 or 1
      fa(dx * k, dy * k)
      S.drag = what
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo(S.drag) end
    S.fcsyn, S.drag = nil, nil
  end
  local hov = r.ImGui_IsItemHovered(ctx)
  if hov and not r.ImGui_IsItemActive(ctx) then r.ImGui_SetTooltip(ctx, tip) end
  return hov
end

function FC.synth(c, tr, i, guid, x, y, w, h, dl)
  local live = r.TrackFX_GetEnabled(tr, i)
  local function get(p) return r.TrackFX_GetParamNormalized(tr, i, p) end
  local function now(p) return F.played(tr, i, p) end
  local ACC = live and FC.maker(c.map)[3] or 0x7A7A7AFF
  local FCOL, AMP = live and 0x3FB4FFFF or 0x8A8A8AFF, live and 0xFFB52EFF or 0x8A8A8AFF
  local function kn(p, id, label, sty, cx, cy, reset, bip) knob(dl, tr, i, guid, p, id, label, sty, cx, cy, reset, bip) end
  local function head(s, hx, col) text(dl, hx, y + 8, s, col, true, 11) end
  local y0, y1 = y + 5 + FC.BAND, y + h - 60                   -- (the pictures; the row under them)
  local ky = y1 + 22
  local top = y + 30
  local r1, r2 = top + 15 + H.clamp((ky - top - 100) / 5, 0, 14), ky
  ---------------- the oscillators
  local ox, ow = x + 8, 288
  head("OSC", ox, ACC)
  local m = H.clamp(math.floor(get(85) * 4 + 0.5) + 1, 1, 5)
  pickkey(dl, tr, i, 85, "##fsom", ox + 30, y + 6, 104, diva.OSCM, "The oscillator model", "oscillator model")
  local def = diva.OSC[m]
  local kx = ox + 140
  for k, it in ipairs(def[3]) do
    local on = get(it[1]) >= 0.5
    if D.nbtn(dl, "##fsk" .. k, kx, y + 6, 52, 18, it[2], on, ACC, it[3]) then M.tset(tr, i, it[1], on and 0 or 1, it[2]:lower()) end
    kx = kx + 56
  end
  for k, it in ipairs(def[1]) do kn(it[1], "##fsa" .. k, it[2], "light", ox + 22 + (k - 1) * 48, r1, it[3] and 0.5 or nil, it[3]) end
  for k, it in ipairs(def[2]) do kn(it[1], "##fsb" .. k, it[2], "light", ox + 22 + (k - 1) * 48, r2, nil, false) end
  if def[4] then                                     -- (lists: the shapes)
    local lw = (ow - 12 - (#def[4] - 1) * 6) / #def[4]
    for k, it in ipairs(def[4]) do
      local lx = ox + (k - 1) * (lw + 6)
      text(dl, lx + 1, r2 - 13, it[2], 0xB4B4B4FF, false, 11)
      pickkey(dl, tr, i, it[1], "##fsl" .. k, lx, r2 + 2, lw, it[3], it[2] .. ": its shape", it[2]:lower() .. " shape", ACC)
    end
  end
  if def[5] then                                     -- (keys: which shapes sound together)
    for k, row in ipairs(def[5]) do
      local ry = r2 - 14 + (k - 1) * 23
      text(dl, ox + 2, ry + 3, "Osc " .. row[1], 0xB4B4B4FF, false, 11)
      for j, it in ipairs(row[2]) do
        local on = get(it[1]) >= 0.5
        if D.nbtn(dl, "##fsw" .. k .. j, ox + 38 + (j - 1) * 60, ry, 56, 18, it[2], on, ACC, "This shape of oscillator " .. row[1] .. ": on / off (more than one may sound)") then
          M.tset(tr, i, it[1], on and 0 or 1, "oscillator shape")
        end
      end
    end
  end
  ---------------- the filter
  local fx0, fx1 = ox + ow + 4, ox + ow + 262
  FC.head(dl, c, fx0, y0 - FC.BAND, fx1, y1)
  local sel = FC.sel[guid] or 0                      -- (one picture for three: 0 the filter, 1 and 2 the envelopes)
  if sel == 0 then
  local fm = H.clamp(math.floor(get(147) * 4 + 0.5) + 1, 1, 5)
  local mode, steep = "lp", fm <= 2 and get(156) < 0.5 or fm == 4 or false
  if fm == 3 then
    local s = math.floor(get(159) * 3 + 0.5)
    mode, steep = ({ [0] = "lp", "lp", "hp", "bp" })[s], s == 0
  end
  local cn, rn = now(148), now(149)
  local fc = 440 * 2 ^ ((30 + 120 * cn - 81) / 12)
  local gw, gh = fx1 - fx0, y1 - y0
  local floor = y1 + 8                               -- (under the edge: the curve leaves the picture)
  local function gy(d) return H.clamp(y0 + gh * (0.40 - d / 60), y0 + 3, floor) end
  r.ImGui_DrawList_PushClipRect(dl, fx0, y0, fx1, y1, true)
  for _, f in ipairs({ 100, 1000, 10000 }) do
    local lx = fx0 + gw * math.log(f / 20) / LN
    r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, 0xFFFFFF10, 1)
    text(dl, lx + 3, y1 - 37, f < 1000 and "100" or f == 1000 and "1k" or "10k", 0xFFFFFF40, false, 10)
  end
  r.ImGui_DrawList_AddLine(dl, fx0, gy(0), fx1, gy(0), 0xFFFFFF14, 1)
  local np, pt = 66, {}
  local Q = 0.6 * 14 ^ rn
  for k = 0, np - 1 do
    local u = 20 * 1000 ^ (k / (np - 1)) / fc
    local u2 = u * u
    local n = mode == "hp" and u2 * u2 or mode == "bp" and u2 / (Q * Q) * 1.5 or 1
    local d = 10 * math.log(math.max(1e-9, n) / ((1 - u2) ^ 2 + u2 / (Q * Q)), 10)
    if steep then d = d - 10 * math.log(1 + u2 * u2, 10) end
    pt[k * 2 + 1], pt[k * 2 + 2] = fx0 + gw * k / (np - 1), gy(d)
  end
  local ca, cb = al(FCOL, 0.42), al(FCOL, 0.02)      -- (a light under the curve)
  for k = 0, np - 2 do
    local ay = (pt[k * 2 + 2] + pt[k * 2 + 4]) / 2
    if ay < y1 - 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt[k * 2 + 1], ay, pt[k * 2 + 3], y1, ca, ca, cb, cb) end
  end
  glow(dl, pt, np, FCOL, live and 0xE6F5FFFF or 0x9A9A9AFF)
  local hx = H.clamp(fx0 + gw * math.log(fc / 20) / LN, fx0 + 6, fx1 - 6)
  local hy = gy(20 * math.log(Q, 10) * (mode == "bp" and 0 or 1) - (steep and 3 or 0))
  r.ImGui_DrawList_AddCircleFilled(dl, hx, hy, 11, al(FCOL, 0.25), 24)
  r.ImGui_DrawList_AddCircleFilled(dl, hx, hy, 5, 0xFFFFFFFF, 20)
  text(dl, fx1 - 7 - tw(U.fmt_hz(fc), true, 12), y0 + 5, U.fmt_hz(fc), FCOL, true, 12)
  r.ImGui_DrawList_PopClipRect(dl)
  pickkey(dl, tr, i, 147, "##fsfm", fx0 + 5, y1 - 22, 88, diva.FLTM, "The filter model", "filter model")
  if fm <= 2 then
    local sl = get(156) >= 0.5
    if D.nbtn(dl, "##fsfs", fx0 + 97, y1 - 22, 44, 18, sl and "12 dB" or "24 dB", false, FCOL, "How steep: 24 or 12 dB per octave") then M.tset(tr, i, 156, sl and 0 or 1, "filter slope") end
  elseif fm == 3 then
    pickkey(dl, tr, i, 159, "##fsfs", fx0 + 97, y1 - 22, 74, { "LP 24 dB", "LP 12 dB", "HP", "BP" }, "Low pass, high pass or band pass", "filter mode")
  elseif fm == 4 then
    local rv = get(158) >= 0.5
    if D.nbtn(dl, "##fsfs", fx0 + 97, y1 - 22, 44, 18, rv and "REV 2" or "REV 1", false, FCOL, "The revision of this filter") then M.tset(tr, i, 158, rv and 0 or 1, "filter revision") end
  end
  dragpad("##fsfp", fx0, y0 + 24, fx1, y1 - 24, "Drag left / right: cutoff, up / down: resonance (Shift: fine)\nThe picture shows the shape, it is not measured", "filter", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { f = F.get_norm(tr, i, 148), q = F.get_norm(tr, i, 149) }; S.fcsyn = a end
    if dx ~= 0 then a.f = H.clamp(a.f + dx / gw * math.log(1000, 2) / 10, 0, 1); F.set_norm(tr, i, 148, a.f) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, 149, a.q) end
  end)
  local fk = fx0 + 20
  kn(148, "##fsf1", "Cutoff", "light", fk, ky, nil)
  kn(149, "##fsf2", "Reso", "light", fk + 44, ky, 0)
  srcknob(dl, tr, i, guid, 150, 151, "##fsf3", fk + 92, ky, "Cutoff moved")
  srcknob(dl, tr, i, guid, 152, 153, "##fsf4", fk + 140, ky, "Cutoff moved")
  kn(154, "##fsf5", "Key", "dark", fk + 184, ky, 0)
  kn(155, "##fsf6", "FM", "dark", fk + 224, ky, 0.5, true)
  else
  ---------------- the envelopes: 1 the level, 2 mostly the filter
  local ex0, ex1 = fx0, fx1
  local eb, eh = y1 - 8, y1 - y0 - 40
  local seg = (ex1 - ex0 - 20) / 4
  local function env(e)
    local b = e == 1 and 33 or 44
    local a, d, s, rl = now(b), now(b + 1), now(b + 2), now(b + 3)
    local xa = ex0 + 10 + seg * a
    local xd = xa + 6 + (seg - 6) * d
    local xs = xd + seg * 0.7
    return b, xa, xd, xs, xs + 4 + seg * rl, eb - eh * s
  end
  local function shape(e, col, on)
    local _, xa, xd, xs, xr, ys = env(e)
    local t, n = { ex0 + 10, eb }, 1
    local function add(px, py) t[n * 2 + 1], t[n * 2 + 2] = px, py; n = n + 1 end
    add(xa, eb - eh)
    for k = 1, 10 do local z = k / 10; add(xa + (xd - xa) * z, ys + (eb - eh - ys) * (1 - z) ^ 2.2) end
    add(xs, ys)
    for k = 1, 10 do local z = k / 10; add(xs + (xr - xs) * z, eb - (eb - ys) * (1 - z) ^ 2.2) end
    if on then
      local ta, tb = al(col, 0.40), al(col, 0.03)
      for k = 1, n - 1 do
        local ax, ay, bx, by = t[k * 2 - 1], t[k * 2], t[k * 2 + 1], t[k * 2 + 2]
        local st = math.max(1, math.ceil((bx - ax) / 4))
        for z = 0, st - 1 do
          local yy = ay + (by - ay) * (z + 0.5) / st
          if yy < eb - 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, ax + (bx - ax) * z / st, yy, ax + (bx - ax) * (z + 1) / st, eb, ta, ta, tb, tb) end
        end
      end
      glow(dl, t, n, col, live and 0xFFF6E6FF or 0x9A9A9AFF)
    else
      poly(dl, t, n, al(col, 0.45), 1.4)
    end
  end
  local ecol = sel == 1 and AMP or FCOL
  shape(3 - sel, sel == 1 and FCOL or AMP, false)
  shape(sel, ecol, true)
  local eb0, xa, xd, xs, xr, ys = env(sel)
  for _, q in ipairs({ { xa, eb - eh }, { xd, ys }, { xr, eb } }) do
    r.ImGui_DrawList_AddCircleFilled(dl, q[1], q[2], 4.5, ecol, 18)
    r.ImGui_DrawList_AddCircleFilled(dl, q[1], q[2], 2.5, 0xFFFFFFFF, 14)
  end
  dragpad("##fsep", ex0, y0 + 24, ex1, y1, "Drag a dot: attack, decay and sustain, release (Shift: fine)\nThe picture shows the shape, not the times", "envelope", function(dx, dy)
    local a = S.fcsyn
    if not a then
      local mx = r.ImGui_GetMousePos(ctx)
      local q = mx < (xa + xd) / 2 and 1 or mx < (xs + xr) / 2 and 2 or 3
      a = { q = q, p = eb0 + ({ 0, 1, 3 })[q], s = F.get_norm(tr, i, eb0 + 2) }
      a.v = F.get_norm(tr, i, a.p)
      S.fcsyn = a
    end
    if dx ~= 0 then a.v = H.clamp(a.v + dx / seg, 0, 1); F.set_norm(tr, i, a.p, a.v) end
    if dy ~= 0 and a.q == 2 then a.s = H.clamp(a.s - dy / eh, 0, 1); F.set_norm(tr, i, eb0 + 2, a.s) end
  end)
  for k, l in ipairs({ "Attack", "Decay", "Sustain", "Release", "Vel" }) do
    kn(eb0 + k - 1, "##fseq" .. sel .. k, l, "light", ex0 + 27 + (k - 1) * 51, ky, nil)
  end
  end
  for k, q in ipairs({ { 0, "FILTER", FCOL, "The filter" }, { 1, "ENV 1", AMP, "Envelope 1: the level (when the VCA follows it)" }, { 2, "ENV 2", FCOL, "Envelope 2: free, mostly for the filter" } }) do
    if D.nbtn(dl, "##fst" .. q[1], fx0 + 5 + (k - 1) * 54, y0 + 4, 50, 18, q[2], sel == q[1], q[3], q[4]) then FC.sel[guid] = q[1] end
  end
  ---------------- the movement, the effects and the way out
  local gx = fx1 + 9
  listkey(dl, guid, x + w - 25, y + 5)
  text(dl, gx, y + 8, "LFO", ACC, true, 11)
  pickkey(dl, tr, i, 57, "##fsw1", gx + 27, y + 6, 74, diva.LFOW, "LFO 1: its shape", "LFO 1 shape")
  local c4 = gx + 20
  kn(62, "##fsl1", "Rate 1", "dark", c4, r1 + 2, 0.5, true)
  kn(72, "##fsl2", "Rate 2", "dark", c4 + 41, r1 + 2, 0.5, true)
  kn(8, "##fsgl", "Glide", "dark", c4 + 82, r1 + 2, 0)
  local my = (r1 + 2 + 32 + ky - 14) / 2 - 20
  for e = 1, 2 do
    local on = get(e) >= 0.5
    local fy = my + (e - 1) * 21
    if D.nbtn(dl, "##fsx" .. e, gx, fy, 32, 18, "FX " .. e, on, ACC, "Diva's effect " .. e .. ": on / off") then M.tset(tr, i, e, on and 0 or 1, "effect " .. e) end
    pickkey(dl, tr, i, e == 1 and 178 or 217, "##fsxt" .. e, gx + 36, fy, 74, diva.FX, "Which effect", "effect " .. e, on and 0xD0D0D0FF or 0x8A8A8AFF)
  end
  kn(168, "##fso1", "Volume", "mid", c4, ky, nil)
  kn(167, "##fso2", "Pan", "mid", c4 + 41, ky, 0.5, true)
  kn(0, "##fso3", "Output", "mid", c4 + 82, ky, 0.5)
end

---------------------------------------------------------------- Kilohearts (kHs): a picture left, its keys and knobs right
-- One face for all of them: an entry says which picture and which controls. Measured from renders
-- (2026-12-21): Filter for every type and slope, Compressor's levels and make-up, Delay's times, levels, pan and
-- bounce, Distortion's shapes with Dynamics at 0 %
local SN = {}
FC.SN = SN
local function snap(e) e.kind, e.max = "snap", 60; FC.MAPS[#FC.MAPS + 1] = { e.id, e } end
local BLUE, GREEN = 0x3FB4FFFF, 0x2FD6A3FF
snap({ id = "khs filter", pic = "filter", pw = 236, w = 416, name = "FILTER", col = FC.MAKERS.KILOHEARTS,
  p = { type = "Type", cut = "Cutoff", q = "Q", gain = "Gain", slope = "Slope" },
  rows = { {}, { { "cut", "Cutoff", "light" }, { "q", "Q", "light", 0.4085 }, { "gain", "Gain", "mid", 0.75, true } } } })
snap({ id = "khs compressor", pic = "comp", pw = 200, w = 376, name = "COMPRESSOR", col = FC.MAKERS.KILOHEARTS,
  p = { thr = "Threshold", ratio = "Ratio", att = "Attack", rel = "Release", mk = "Makeup", mode = "Mode" },
  rows = { { { "thr", "Thresh", "light", 0.7391 }, { "ratio", "Ratio", "light", 0.2038 }, { "mk", "Makeup", "mid", 0 } },
    { { "att", "Attack", "light", 0.5045 }, { "rel", "Release", "light", 0.5045 } } } })
snap({ id = "khs delay", pic = "delay", pw = 300, w = 476, name = "DELAY", col = FC.MAKERS.KILOHEARTS,
  p = { time = "Delay Time (seconds)", steps = "Delay Time (steps)", note = "Delay Denominator", sync = "Sync Mode", fb = "Feedback",
    pan = "Pan", bounce = "Bounce", duck = "Duck", mix = "Mix", tone = "Tone" },
  rows = { { { "time", "Time", "light", 0.482 }, { "fb", "Feedb", "light", 0.5 }, { "mix", "Mix", "mid", 0.5 } },
    { { "pan", "Pan", "light", 0.5, true }, { "tone", "Tone", "light", 0.5, true }, { "duck", "Duck", "dark", 0 } } } })
snap({ id = "khs distortion", pic = "dist", pw = 200, w = 376, name = "DISTORTION", col = FC.MAKERS.KILOHEARTS,
  p = { drive = "Drive", bias = "Bias", spread = "Spread", type = "Type", dyn = "Dynamics", mix = "Mix", dc = "DC Filter" },
  rows = { { { "drive", "Drive", "light", 0.2315 }, { "bias", "Bias", "light", 0.5, true }, { "spread", "Spread", "light", 0 } },
    { { "dyn", "Dynam", "mid", 0.5 }, { "mix", "Mix", "mid", 1 } } } })
-- (a key that is on, off or one of a row)
function key(dl, tr, i, p, id, x, y, w, s, on, v, tip, what, col)
  if D.nbtn(dl, id, x, y, w, 18, s, on, col or C.accent, tip) then M.tset(tr, i, p, v, what) end
  if D.tmark then D.tmark(tr, i, p, id, what, dl) end
end
local function light(dl, pt, n, y1, col, a, b)      -- (a light from a line down to y1)
  local ca, cb = al(col, a), al(col, b)
  for k = 0, n - 2 do
    local ay = (pt[k * 2 + 2] + pt[k * 2 + 4]) / 2
    if ay < y1 - 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt[k * 2 + 1], ay, pt[k * 2 + 3], y1, ca, ca, cb, cb) end
  end
end
local function lightz(dl, pt, n, z, col, a, b)      -- (a light between a line and a zero line, both ways)
  local ca, cb = al(col, a), al(col, b)
  for k = 0, n - 2 do
    local ay = (pt[k * 2 + 2] + pt[k * 2 + 4]) / 2
    if ay < z - 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt[k * 2 + 1], ay, pt[k * 2 + 3], z, ca, ca, cb, cb)
    elseif ay > z + 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt[k * 2 + 1], z, pt[k * 2 + 3], ay, cb, cb, ca, ca) end
  end
end
local function spot(dl, x, y, col)
  r.ImGui_DrawList_AddCircleFilled(dl, x, y, 11, al(col, 0.25), 24)
  r.ImGui_DrawList_AddCircleFilled(dl, x, y, 5, 0xFFFFFFFF, 20)
end

---------------- the filter: Butterworth, the last section carries the Q; notch and peak by their width
SN.FT = { "Low pass", "Band pass", "High pass", "Notch", "Low shelf", "Peak", "High shelf" }
function SN.fdb(ty, f, fc, Q, G, n)                 -- (dB at f; ty 1..7, n sections of 12 dB)
  local sr = 48000
  local u = math.tan(math.pi * math.min(f, sr * 0.4999) / sr) / math.tan(math.pi * math.min(fc, sr * 0.499) / sr)
  local u2 = u * u
  if ty == 4 or ty == 6 then
    local t = (u / Q) / math.max(1e-9, math.abs(1 - u2))
    if ty == 4 then return -10 * math.log(1 + math.min(1e30, t ^ (2 * n)), 10) end
    if t > 1e4 then return G end
    local a = 10 ^ (G / (40 * n))
    return 10 * math.log((1 + (a * t) ^ (2 * n)) / (1 + (t / a) ^ (2 * n)), 10)
  end
  local d, A = 0, 10 ^ (G / 40 / n)
  for k = 1, n do
    local q = 1 / (2 * math.cos(math.pi * (2 * k - 1) / (4 * n)))
    if k == n then q = q * Q * math.sqrt(2) end
    local num, den
    if ty <= 3 then
      den = (1 - u2) ^ 2 + u2 / (q * q)
      num = ty == 1 and 1 or ty == 2 and u2 or u2 * u2
    else
      local a, b, m = (A - u2) ^ 2 + A * u2 / (q * q), (1 - A * u2) ^ 2 + A * u2 / (q * q), A * A
      if ty == 5 then num, den = m * a, b else num, den = m * b, a end
    end
    d = d + 10 * math.log(math.max(1e-30, num) / math.max(1e-30, den), 10)
  end
  return d
end
function SN.filter(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local ty = math.floor(o.now(P.type) * 6 + 0.5) + 1
  local n = math.floor(o.now(P.slope) * 5 + 0.5) + 1
  local fc, Q, G = 20 * 1024 ^ o.now(P.cut), 0.1 * 120 ^ o.now(P.q), o.v("gain")
  local gw, gh = x1 - x0, y1 - y0
  local span = ty >= 5 and 30 or 54
  local zero = ty >= 5 and 0.5 or 0.36
  local function gy(d) return H.clamp(y0 + gh * (zero - d / span), y0 + 3, y1 + 8) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
    local lx = x0 + gw * math.log(f / 20) / LN
    local big = f == 100 or f == 1000 or f == 10000
    r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, big and 0xFFFFFF16 or 0xFFFFFF08, 1)
    if big then text(dl, lx + 3, y1 - 15, f == 100 and "100" or f == 1000 and "1k" or "10k", 0xFFFFFF40, false, 10) end
  end
  for d = -36, 12, 12 do r.ImGui_DrawList_AddLine(dl, x0, gy(d), x1, gy(d), d == 0 and 0xFFFFFF22 or 0xFFFFFF0A, 1) end
  local ck = ("%d %d %.2f %.4f %.3f %.1f %.1f %.1f"):format(ty, n, fc, Q, G, x0, gw, gh)
  if c.ck ~= ck or c.cy ~= y0 then                  -- (worked out again only when something moved)
    local pt = {}
    for k = 0, 117 do
      pt[k * 2 + 1], pt[k * 2 + 2] = x0 + gw * k / 117, gy(SN.fdb(ty, 20 * 1000 ^ (k / 117), fc, Q, G, n))
    end
    c.ck, c.cy, c.pt = ck, y0, pt
  end
  if ty >= 5 then lightz(dl, c.pt, 118, gy(0), COL, 0.42, 0.04) else light(dl, c.pt, 118, y1, COL, 0.42, 0.02) end
  glow(dl, c.pt, 118, COL, live and 0xE6F5FFFF or 0x9A9A9AFF)
  local hx = H.clamp(x0 + gw * math.log(fc / 20) / LN, x0 + 6, x1 - 6)
  local hy = H.clamp(ty == 4 and gy(0) or gy(SN.fdb(ty, fc, fc, Q, G, n)), y0 + 8, y1 - 8)
  spot(dl, hx, hy, COL)
  text(dl, x0 + 7, y0 + 5, U.fmt_hz(fc), COL, true, 13)
  text(dl, x0 + 7, y0 + 21, ty >= 5 and ("%+.1f dB   Q %.2f"):format(G, Q) or ("Q %.2f"):format(Q), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  local up = ty >= 5 and P.gain or P.q
  dragpad("##fsnp", x0, y0, x1, y1, "Drag left / right: cutoff, up / down: " .. (ty >= 5 and "gain" or "Q") .. " (Shift: fine), wheel: Q", "filter", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { f = F.get_norm(tr, i, P.cut), q = F.get_norm(tr, i, up) }; S.fcsyn = a end
    if dx ~= 0 then a.f = H.clamp(a.f + dx / gw * LN / math.log(1024), 0, 1); F.set_norm(tr, i, P.cut, a.f) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh * (ty >= 5 and 1.25 or 1), 0, 1); F.set_norm(tr, i, up, a.q) end
  end)
  if r.ImGui_IsItemHovered(ctx) then
    local wh = r.ImGui_GetMouseWheel(ctx)
    if r.ImGui_SetItemKeyOwner and r.ImGui_Key_MouseWheelY then r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY()) end
    if wh ~= 0 then F.set_norm(tr, i, P.q, H.clamp(F.get_norm(tr, i, P.q) + wh * 0.03, 0, 1)); undo("filter Q") end
  end
end
function SN.filter_top(o, c, dl, x, y, w)           -- (the types as small drawings, then the slope)
  local P, COL = c.p, o.col
  local ty = math.floor(o.get(P.type) * 6 + 0.5) + 1
  local bw = (w - 12) / 7
  if not SN.ic then
    SN.ic = {}
    for k = 1, 7 do
      local t = {}
      for q = 0, 14 do
        t[q + 1] = H.clamp(SN.fdb(k, 1000 * 2 ^ ((q - 7) / 2.4), 1000, k == 2 and 1.2 or 0.9, 12, 1) / (k >= 5 and 13 or 22), -1, 1)
      end
      SN.ic[k] = t
    end
  end
  for k = 1, 7 do
    local bx = x + (k - 1) * (bw + 2)
    local hit, hov = D.nhit("##fsnt" .. k, bx, y, bw, 20, SN.FT[k])
    r.ImGui_DrawList_AddRectFilled(dl, bx, y, bx + bw, y + 20, k == ty and al(COL, 0.85) or hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
    local pt = {}
    for q = 0, 14 do pt[q * 2 + 1], pt[q * 2 + 2] = bx + 3 + (bw - 6) * q / 14, y + (k >= 5 and 15 or 7) - SN.ic[k][q + 1] * 9 end
    poly(dl, pt, 15, k == ty and 0x101010FF or 0xC8C8C8FF, 1.5)
    if hit then M.tset(o.tr, o.i, P.type, (k - 1) / 6, "filter type") end
    D.tmark(o.tr, o.i, P.type, "##fsnt" .. k, "Type", dl)
  end
  local n = math.floor(o.get(P.slope) * 5 + 0.5) + 1
  text(dl, x + 1, y + 32, "Slope", 0xB4B4B4FF, false, 11)
  local sw = (w - 48) / 6
  for k = 1, 6 do
    key(dl, o.tr, o.i, P.slope, "##fsns" .. k, x + 38 + (k - 1) * (sw + 2), y + 29, sw, tostring(k), k == n, (k - 1) / 5,
      (ty == 1 or ty == 3) and ("Slope %d: %d dB per octave"):format(k, k * 12) or ("Slope %d: steeper with every step"):format(k), "filter slope", COL)
  end
end

---------------- the compressor: a hard knee; make-up gives back that part of what is taken off at 0 dB
function SN.comp(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local thr, ratio, mk = -40 + 46 * o.now(P.thr), math.max(1, o.v("ratio")), o.now(P.mk)
  local s = 1 - 1 / ratio
  local up = math.max(0, -thr) * s * mk
  local lo, hi = -54, 6
  local gw, gh = x1 - x0, y1 - y0
  local function px(d) return x0 + gw * (d - lo) / (hi - lo) end
  local function py(d) return y1 - gh * (d - lo) / (hi - lo) end
  local function out(d) return d - math.max(0, d - thr) * s end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  for d = -48, 0, 12 do
    r.ImGui_DrawList_AddLine(dl, px(d), y0, px(d), y1, d == 0 and 0xFFFFFF1C or 0xFFFFFF0C, 1)
    r.ImGui_DrawList_AddLine(dl, x0, py(d), x1, py(d), d == 0 and 0xFFFFFF1C or 0xFFFFFF0C, 1)
  end
  r.ImGui_DrawList_AddLine(dl, x0, y1, x1, y0, 0xFFFFFF26, 1)
  local tx = px(thr)
  if thr < hi - 0.1 and s > 0.01 then               -- (what is taken off)
    for k = 0, 39 do
      local d = thr + (hi - thr) * (k + 0.5) / 40
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(thr + (hi - thr) * k / 40), py(d), px(thr + (hi - thr) * (k + 1) / 40), py(out(d)),
        al(COL, 0.05), al(COL, 0.05), al(COL, 0.36), al(COL, 0.36))
    end
  end
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx - 7, y0, tx, y1, al(COL, 0), al(COL, 0.16), al(COL, 0.16), al(COL, 0))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx, y0, tx + 7, y1, al(COL, 0.16), al(COL, 0), al(COL, 0), al(COL, 0.16))
  r.ImGui_DrawList_AddLine(dl, tx, y0, tx, y1, al(COL, 0.8), 1.2)
  if up > 0.2 then                                  -- (with the make-up: thin, above it)
    poly(dl, { px(lo), py(lo + up), tx, py(thr + up), px(hi), py(out(hi) + up) }, 3, 0xFFFFFF80, 1.2)
  end
  glow(dl, { px(lo), py(lo), tx, py(thr), px(hi), py(out(hi)) }, 3, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  spot(dl, H.clamp(tx, x0 + 6, x1 - 6), H.clamp(py(thr), y0 + 6, y1 - 6), COL)
  text(dl, x0 + 7, y0 + 5, ("%.1f dB"):format(thr), COL, true, 13)
  text(dl, x0 + 7, y0 + 21, ratio > 1000 and "inf : 1" or ("%.1f : 1"):format(ratio), 0xFFFFFF90, false, 11)
  if up > 0.05 then text(dl, x0 + 7, y0 + 35, ("make-up %+.1f dB"):format(up), 0xFFFFFF90, false, 11) end
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "In (across) and out (up), -54 to +6 dB; the thin line: with the make-up\nDrag left / right: threshold, up / down: ratio (Shift: fine)\nThis plug-in does not tell how much it reduces now", "threshold and ratio", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { t = F.get_norm(tr, i, P.thr), q = F.get_norm(tr, i, P.ratio) }; S.fcsyn = a end
    if dx ~= 0 then a.t = H.clamp(a.t + dx / gw * 60 / 46, 0, 1); F.set_norm(tr, i, P.thr, a.t) end
    if dy ~= 0 then a.q = H.clamp(a.q + dy / gh, 0, 1); F.set_norm(tr, i, P.ratio, a.q) end
  end)
end
---------------- the sidechain is no parameter: it is in the state, a zip with state.json in it
function SN.inflate(s, pos)                          -- (deflate, as in a zip; errors on anything odd)
  local buf, nb = 0, 0
  local function bits(n)
    while nb < n do buf = buf | (s:byte(pos) << nb); pos = pos + 1; nb = nb + 8 end
    local v = buf & ((1 << n) - 1)
    buf, nb = buf >> n, nb - n
    return v
  end
  local function tree(len, n)                       -- (code lengths 0..n-1 to counts and symbols)
    local cnt, off, sym = {}, { [1] = 0 }, {}
    for k = 0, 15 do cnt[k] = 0 end
    for k = 0, n - 1 do cnt[len[k]] = cnt[len[k]] + 1 end
    cnt[0] = 0
    for k = 1, 14 do off[k + 1] = off[k] + cnt[k] end
    for k = 0, n - 1 do if len[k] > 0 then sym[off[len[k]]] = k; off[len[k]] = off[len[k]] + 1 end end
    return { cnt, sym }
  end
  local function code(t)
    local c, first, idx = 0, 0, 0
    for k = 1, 15 do
      c = c | bits(1)
      local n = t[1][k]
      if c - n < first then return t[2][idx + c - first] end
      idx, first = idx + n, (first + n) << 1
      c = c << 1
    end
    error("code")
  end
  local LB = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
  local LX = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
  local DB = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
  local ORD = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }
  local o, n, last = {}, 0, 0
  while last == 0 do
    last = bits(1)
    local kind = bits(2)
    if kind == 0 then
      buf, nb = 0, 0
      local len = string.unpack("<I2", s, pos)
      for k = pos + 4, pos + 3 + len do n = n + 1; o[n] = s:byte(k) end
      pos = pos + 4 + len
    elseif kind < 3 then
      local lt, dt
      if kind == 1 then
        local a, b = {}, {}
        for k = 0, 287 do a[k] = k < 144 and 8 or k < 256 and 9 or k < 280 and 7 or 8 end
        for k = 0, 29 do b[k] = 5 end
        lt, dt = tree(a, 288), tree(b, 30)
      else
        local nl, nd, nc = bits(5) + 257, bits(5) + 1, bits(4) + 4
        local a = {}
        for k = 0, 18 do a[k] = 0 end
        for k = 1, nc do a[ORD[k]] = bits(3) end
        local ct, len, m = tree(a, 19), {}, 0
        while m < nl + nd do
          local c = code(ct)
          if c < 16 then len[m] = c; m = m + 1
          else
            local v, rep = 0
            if c == 16 then v, rep = len[m - 1], 3 + bits(2) elseif c == 17 then rep = 3 + bits(3) else rep = 11 + bits(7) end
            for _ = 1, rep do len[m] = v; m = m + 1 end
          end
        end
        local b = {}
        for k = 0, nd - 1 do b[k] = len[nl + k] end
        lt, dt = tree(len, nl), tree(b, nd)
      end
      while true do
        local c = code(lt)
        if c < 256 then n = n + 1; o[n] = c
        elseif c == 256 then break
        else
          local len = LB[c - 256] + bits(LX[c - 256])
          local d = code(dt)
          local far = DB[d + 1] + bits(d < 4 and 0 or (d >> 1) - 1)
          for _ = 1, len do n = n + 1; o[n] = o[n - far] end
        end
      end
    else error("block") end
  end
  local t = {}
  for k = 1, n, 4000 do t[#t + 1] = string.char(table.unpack(o, k, math.min(n, k + 3999))) end
  return table.concat(t)
end
function SN.crc(s)
  if not SN.CRC then
    SN.CRC = {}
    for k = 0, 255 do
      local c = k
      for _ = 1, 8 do c = c & 1 == 1 and 0xEDB88320 ~ (c >> 1) or c >> 1 end
      SN.CRC[k] = c
    end
  end
  local c = 0xFFFFFFFF
  for k = 1, #s do c = SN.CRC[(c ~ s:byte(k)) & 255] ~ (c >> 8) end
  return c ~ 0xFFFFFFFF
end
-- the state's text and what stands around it; nil when it is not exactly as we know it
function SN.unpack(chunk)
  local b = FC.unb64(chunk)
  if #b < 120 or FC.b64(b) ~= chunk then return nil end
  local a, v1, v2, len = string.unpack("<I4I4I4I4", b)
  if a ~= len + 8 or v1 ~= 1 or v2 ~= 1 or #b < 16 + len then return nil end
  local z = b:sub(17, 16 + len)
  local e = #z - 21
  if z:sub(e, e + 3) ~= "PK\5\6" or string.unpack("<I2", z, e + 10) ~= 1 then return nil end
  local cd = string.unpack("<I4", z, e + 16) + 1
  if z:sub(cd, cd + 3) ~= "PK\1\2" then return nil end
  local how, crc = string.unpack("<I2", z, cd + 10), string.unpack("<I4", z, cd + 16)
  local cs, us, nl = string.unpack("<I4I4I2", z, cd + 20)
  if z:sub(cd + 46, cd + 45 + nl) ~= "state.json" then return nil end
  local lh = string.unpack("<I4", z, cd + 42) + 1
  local at = lh + 30 + string.unpack("<I2", z, lh + 26) + string.unpack("<I2", z, lh + 28)
  local txt
  if how == 0 then txt = z:sub(at, at + cs - 1)
  elseif how == 8 then
    local ok, t = pcall(SN.inflate, z, at)
    txt = ok and t or nil
  end
  if not txt or #txt ~= us or SN.crc(txt) ~= crc then return nil end
  return txt, b:sub(17 + len)
end
function SN.pack(txt, tail)                          -- (a zip that is not squeezed: the plug-in reads it too)
  local crc, n = SN.crc(txt), #txt
  local mid = string.pack("<I2I2I2I2I2I4I4I4I2I2", 20, 0, 0, 0, 0x21, crc, n, n, 10, 0)
  local lh = "PK\3\4" .. mid .. "state.json" .. txt
  local cd = "PK\1\2" .. string.pack("<I2", 20) .. mid .. string.pack("<I2I2I2I4I4", 0, 0, 0, 0, 0) .. "state.json"
  local z = lh .. cd .. "PK\5\6" .. string.pack("<I2I2I2I2I4I4I2", 0, 0, 1, 1, #cd, #lh, 0)
  return FC.b64(string.pack("<I4I4I4I4", #z + 8, 1, 1, #z) .. z .. tail)
end
SN.SIDE = '("sidechain"%s*:%s*)(%b{})'
-- true / false: it listens to 3/4 or to itself; nil: this version keeps it some other way (then no key)
function SN.side(tr, i, guid)
  SN.sc = SN.sc or {}
  local c, now = SN.sc[guid], r.time_precise()
  if c and now < c.t then return c.on end
  if not c then c = {}; SN.sc[guid] = c end
  c.t = now + 1
  local ok, ch = r.TrackFX_GetNamedConfigParm(tr, i, "vst_chunk")
  if ok and ch ~= c.ch then
    c.ch, c.on = ch, nil
    local txt = SN.unpack(ch)
    local _, sl = (txt or ""):match(SN.SIDE)
    local id = sl and sl:find('"input_slot"', 1, true) and sl:match('"id"%s*:%s*"([^"]*)"')
    if id then c.on = id ~= "none" end
  end
  return c.on
end
function SN.side_set(tr, i, guid, on)
  local ok, ch = r.TrackFX_GetNamedConfigParm(tr, i, "vst_chunk")
  local txt, tail = SN.unpack(ok and ch or "")
  local n = 0
  if txt then
    txt, n = txt:gsub(SN.SIDE, function(a, b)
      return a .. b:gsub('("id"%s*:%s*)"[^"]*"', '%1"' .. (on and "external" or "none") .. '"'):gsub('("name"%s*:%s*)"[^"]*"', '%1"' .. (on and "INPUT 3+4" or "Off") .. '"')
    end, 1)
  end
  if n ~= 1 then H.say("could not switch the sidechain: use the plug-in's own window"); return end
  r.Undo_BeginBlock2(0)
  if on then
    if (r.GetMediaTrackInfo_Value(tr, "I_NCHAN") or 2) < 4 then r.SetMediaTrackInfo_Value(tr, "I_NCHAN", 4) end
    for p = 2, 3 do                                 -- (its auxiliary input, when nothing goes there yet)
      if r.TrackFX_GetPinMappings(tr, i, 0, p) == 0 then r.TrackFX_SetPinMappings(tr, i, 0, p, 1 << p, 0) end
    end
  end
  r.TrackFX_SetNamedConfigParm(tr, i, "vst_chunk", SN.pack(txt, tail))
  r.Undo_EndBlock2(0, "Devices: sidechain", -1)
  if SN.sc then SN.sc[guid] = nil end
  if on then H.say("sidechain: send the track it should listen to to channels 3/4 of this track") end
end
function SN.comp_top(o, c, dl, x, y, w)
  local m = math.floor(o.get(c.p.mode) * 2 + 0.5)
  local bw = (w - 6) / 3
  local tips = { "Listens to the average level", "Listens to the peaks", "Listens to the peaks, at once" }
  for k, s in ipairs({ "RMS", "PEAK", "FAST" }) do
    key(dl, o.tr, o.i, c.p.mode, "##fsnm" .. k, x + (k - 1) * (bw + 3), y, bw, s, m == k - 1, (k - 1) / 2, tips[k], "compressor mode", o.col)
  end
  SN.sckey(o, dl, x, y + 22, w, "On: send the track that should duck this one to channels 3/4 of this track")
end

---------------- the delay: the sound, then its echoes; left up, right down
SN.NOTES = { "1/4", "1/4 T", "1/8", "1/8 T", "1/16", "1/16 T", "1/32" }
SN.BEATS = { 1, 2 / 3, 0.5, 1 / 3, 0.25, 1 / 6, 0.125 }
function SN.bpm() return r.TimeMap_GetDividedBpmAtTime(r.GetPlayState() & 1 == 1 and r.GetPlayPosition() or r.GetCursorPosition()) end
function SN.delay_ms(o, c)
  local P = c.p
  if o.get(P.sync) < 0.5 then return 10 * 500 ^ o.now(P.time), false end
  local n = math.floor(o.now(P.steps) * 63 + 0.5) + 1
  local d = math.floor(o.now(P.note) * 6 + 0.5) + 1
  return n * SN.BEATS[d] * 60000 / SN.bpm(), true, n, d
end
function SN.delay(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local ms, sync, n, d = SN.delay_ms(o, c)
  local fb, mix, pan, bounce = o.now(P.fb), o.now(P.mix), o.now(P.pan) * 2 - 1, o.now(P.bounce) >= 0.5
  local ne = fb > 0.995 and 16 or fb < 0.01 and 1 or math.min(16, math.ceil(math.log(0.01) / math.log(fb)) + 1)
  local want, W = ms * (math.max(3, math.min(ne, 8)) + 0.6), 250
  while W < want do W = W * 2 end
  c.W = (c.W or W) + (W - (c.W or W)) * 0.2         -- (the scale glides)
  local gw, mid = x1 - x0 - 30, (y0 + y1) / 2 + 4
  local hh = (y1 - y0) / 2 - 24
  local function px(t) return x0 + 8 + gw * t / c.W end
  local function lv(a) return a < 1e-4 and 0 or H.clamp(1 + 20 * math.log(a, 10) / 42, 0, 1) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  local beat = 60000 / SN.bpm()
  local st = sync and beat or 50
  while gw * st / c.W < 26 do st = st * 2 end
  for k = 0, math.floor(c.W / st) do
    local lx = px(k * st)
    r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, 0xFFFFFF0C, 1)
    if k % 2 == 1 then
      text(dl, lx + 3, y1 - 14, sync and ("%d"):format(math.floor(k * st / beat + 1.5)) or st * k < 1000 and ("%.0f"):format(st * k) or ("%.1fs"):format(st * k / 1000), 0xFFFFFF40, false, 10)
    end
  end
  r.ImGui_DrawList_AddLine(dl, x0, mid, x1, mid, 0xFFFFFF26, 1)
  local function bar(t, l, q, col, w2)
    local bx = px(t)
    for s, a in ipairs({ l, q }) do
      local z = lv(a) * hh
      if z > 0.5 then
        local e = s == 1 and mid - z or mid + z
        local ya, yb = math.min(mid, e), math.max(mid, e)
        local ca, cb = al(col, s == 1 and 0.18 or 0.04), al(col, s == 1 and 0.04 or 0.18)
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, bx - 7, ya, bx + 7, yb, ca, ca, cb, cb)
        r.ImGui_DrawList_AddRectFilled(dl, bx - w2, ya, bx + w2, yb, al(col, 0.9), 2)
        r.ImGui_DrawList_AddCircleFilled(dl, bx, e, w2 + 1.5, live and 0xFFFFFFFF or 0xB0B0B0FF, 12)
      end
    end
  end
  bar(0, 1 - mix, 1 - mix, 0xB8B8B8FF, 1.5)
  local g, ang = mix, (pan + 1) * math.pi / 4
  local gl, gr = math.sqrt(2) * math.cos(ang), math.sqrt(2) * math.sin(ang)
  for k = 1, ne do
    if ms * k > c.W * 1.05 then break end
    if bounce and k % 2 == 0 then bar(ms * k, g * gr, g * gl, COL, 2) else bar(ms * k, g * gl, g * gr, COL, 2) end
    g = g * fb
  end
  local hd = msfmt(ms)
  text(dl, x0 + 20, y0 + 5, hd, COL, true, 13)
  if sync then text(dl, x0 + 27 + tw(hd, true, 13), y0 + 7, ("%d x %s"):format(n, SN.NOTES[d]), 0xFFFFFF90, false, 11) end
  text(dl, x1 - 13, mid - 15, "L", 0xFFFFFF50, true, 10)
  text(dl, x1 - 13, mid + 4, "R", 0xFFFFFF50, true, 10)
  r.ImGui_DrawList_PopClipRect(dl)
  local tp = sync and P.steps or P.time
  dragpad("##fsnp", x0, y0, x1, y1, "The sound, then its echoes: left up, right down, 42 dB high\nDrag left / right: time, up / down: feedback (Shift: fine)\nTone and Duck are not in the picture", "delay", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { t = F.get_norm(tr, i, tp), q = F.get_norm(tr, i, P.fb) }; S.fcsyn = a end
    if dx ~= 0 then
      a.t = H.clamp(a.t + dx / gw * (sync and 0.35 or 0.5), 0, 1)
      F.set_norm(tr, i, tp, sync and math.floor(a.t * 63 + 0.5) / 63 or a.t)
    end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / (y1 - y0), 0, 1); F.set_norm(tr, i, P.fb, a.q) end
  end)
end
function SN.delay_top(o, c, dl, x, y, w)
  local P = c.p
  local sy, bo = o.get(P.sync) >= 0.5, o.get(P.bounce) >= 0.5
  key(dl, o.tr, o.i, P.sync, "##fsnsy", x, y, 42, "SYNC", sy, sy and 0 or 1, "The time in steps of the song", "delay sync", o.col)
  if sy then pickkey(dl, o.tr, o.i, P.note, "##fsnno", x + 45, y, 56, SN.NOTES, "The length of a step", "delay step", o.col) end
  key(dl, o.tr, o.i, P.bounce, "##fsnbo", x + w - 52, y, 52, "BOUNCE", bo, bo and 0 or 1, "Every other echo on the other side (with Pan away from the middle)", "delay bounce", o.col)
end
function SN.delay_swap(o, c, k) if k == "time" and o.get(c.p.sync) >= 0.5 then return "steps", "Steps" end end

---------------- the distortion: what goes in (across) and comes out (up)
SN.DT = { "Overdrive", "Saturate", "Foldback", "Sine", "Hard clip", "Quantize" }
SN.SH = { function(x) local e = math.exp(2 * x) return (e - 1) / (e + 1) end,
  function(x) x = math.max(-1, math.min(1, x)) return x * (15 - 10 * x * x + 3 * x ^ 4) / 8 end,
  function(x) return 2 * x / (1 + x * x) end, function(x) return math.sin(x * math.pi / 2) end,
  function(x) return math.max(-1, math.min(1, x)) end }
function SN.dist_at(ty, g, b, x)
  if ty == 6 then
    local s = 0.125 * g
    if b == 0 then return s * (math.floor(x / s) + 0.5) end
    return s * (math.floor(x / s + b / 2) - math.floor(b / 2))
  end
  local f = SN.SH[ty]
  return f(math.max(-300, math.min(300, x * g + b))) - f(b)
end
function SN.dist(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local ty = math.floor(o.now(P.type) * 5 + 0.5) + 1
  local drv = -6 + 26 * o.now(P.drive)
  local g, b, sp, mix = 10 ^ (drv / 20), o.now(P.bias) * 2 - 1, o.now(P.spread), o.now(P.mix)
  if math.abs(b) < 0.0005 then b = 0 end
  local gw, gh, my = x1 - x0, y1 - y0, (y0 + y1) / 2
  local function px(v) return x0 + gw * (v + 1) / 2 end
  local function py(v) return my - gh / 2 * v / 1.25 end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  for _, v in ipairs({ -1, -0.5, 0, 0.5, 1 }) do
    r.ImGui_DrawList_AddLine(dl, px(v), y0, px(v), y1, v == 0 and 0xFFFFFF22 or 0xFFFFFF0C, 1)
    r.ImGui_DrawList_AddLine(dl, x0, py(v), x1, py(v), v == 0 and 0xFFFFFF22 or 0xFFFFFF0C, 1)
  end
  r.ImGui_DrawList_AddLine(dl, px(-1), py(-1), px(1), py(1), 0xFFFFFF1C, 1)
  local function line(bb, col, hot, fill)
    local pt = {}
    for k = 0, 160 do
      local v = k / 80 - 1
      pt[k * 2 + 1], pt[k * 2 + 2] = px(v), H.clamp(py(v * (1 - mix) + SN.dist_at(ty, g, bb, v) * mix), y0 - 9, y1 + 9)
    end
    if fill then lightz(dl, pt, 161, my, col, 0.36, 0.03) end
    glow(dl, pt, 161, col, hot)
  end
  if sp > 0.005 then
    line(b - sp, live and C.accent or 0x8A8A8AFF, live and 0xFFF3EAFF or 0x9A9A9AFF)
    line(b + sp, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
    text(dl, x1 - 27, y1 - 17, "L", COL, true, 11)
    text(dl, x1 - 15, y1 - 17, "R", live and C.accent or 0x8A8A8AFF, true, 11)
  else line(b, COL, live and 0xFFF3EAFF or 0x9A9A9AFF, true) end
  text(dl, x0 + 7, y0 + 5, ("%+.1f dB"):format(drv), COL, true, 13)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "What goes in (across) and what comes out (up)\nDrag up / down: drive, left / right: bias (Shift: fine)\nExact with Dynamics at 0 %: above that the level of the sound comes back", "distortion", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { t = F.get_norm(tr, i, P.bias), q = F.get_norm(tr, i, P.drive) }; S.fcsyn = a end
    if dx ~= 0 then a.t = H.clamp(a.t + dx / gw, 0, 1); F.set_norm(tr, i, P.bias, a.t) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P.drive, a.q) end
  end)
end
function SN.dist_top(o, c, dl, x, y, w)
  pickkey(dl, o.tr, o.i, c.p.type, "##fsndt", x, y, w - 34, SN.DT, "The kind of distortion", "distortion type", o.col)
  local on = o.get(c.p.dc) >= 0.5
  key(dl, o.tr, o.i, c.p.dc, "##fsndc", x + w - 30, y, 30, "DC", on, on and 0 or 1, "The filter that takes the DC out", "DC filter", o.col)
end

---------------- eight more (2026-12-22). Measured from renders: 3-Band EQ, Comb Filter, Limiter and Gate exact;
-- Ladder Filter within 0.6 dB; Dynamics with knee and mix within 0.3 dB; Bitcrush's steps, their softening and mix;
-- Reverb's decay, damping and first reflections
local VIOLET = 0xA48CFFFF
snap({ id = "khs 3%-band eq", pic = "eq3", pw = 236, w = 416, name = "3-BAND EQ", col = FC.MAKERS.KILOHEARTS,
  p = { low = "Low", mid = "Mid", high = "High", s1 = "Low Split", s2 = "High Split" },
  rows = { { { "low", "Low", "light", 0.5, true }, { "mid", "Mid", "light", 0.5, true }, { "high", "High", "light", 0.5, true } },
    { { "s1", "Split L", "mid", 0.6843 }, { "s2", "Split H", "mid", 0.3736 } } } })
snap({ id = "khs ladder filter", pic = "ladder", pw = 236, w = 416, name = "LADDER FILTER", col = FC.MAKERS.KILOHEARTS,
  p = { cut = "Cutoff", res = "Resonance", drive = "Drive", bias = "Bias", topo = "Topology", sat = "Saturate" },
  rows = { { { "cut", "Cutoff", "light", 0.4459 }, { "res", "Reso", "light", 0 } }, { { "drive", "Drive", "mid", 0 }, { "bias", "Bias", "mid", 0.5, true } } } })
snap({ id = "khs comb filter", pic = "comb", pw = 236, w = 416, name = "COMB FILTER", col = FC.MAKERS.KILOHEARTS,
  p = { cut = "Cutoff", mix = "Mix", pol = "Polarity", st = "Stereo" },
  rows = { {}, { { "cut", "Cutoff", "light", 0.4459 }, { "mix", "Mix", "mid", 1 } } } })
snap({ id = "khs bitcrush", pic = "crush", pw = 236, w = 460, cols = 4, name = "BITCRUSH", col = FC.MAKERS.KILOHEARTS,
  p = { rate = "Rate", bits = "Bits", adc = "ADC Quality", dac = "DAC Quality", dit = "Dither", qu = "Quantize", mix = "Mix" },
  rows = { { { "rate", "Rate", "light", 0.6403 }, { "bits", "Bits", "light", 1 }, { "qu", "Quant", "light", 1 }, { "mix", "Mix", "mid", 1 } },
    { { "adc", "ADC", "dark", 1 }, { "dac", "DAC", "dark", 0 }, { "dit", "Dither", "dark", 0 } } } })
snap({ id = "khs limiter", pic = "limit", pw = 200, w = 376, name = "LIMITER", col = FC.MAKERS.KILOHEARTS,
  p = { ig = "Input gain", og = "Output gain", thr = "Threshold", rel = "Release" },
  rows = { { { "ig", "In", "mid", 0.5, true }, { "thr", "Thresh", "light", 0.7692 }, { "og", "Out", "mid", 0.5, true } }, { { "rel", "Release", "light", 0.5045 } } } })
snap({ id = "khs gate", pic = "gate", pw = 200, w = 376, name = "GATE", col = FC.MAKERS.KILOHEARTS,
  p = { att = "Attack", hold = "Hold", rel = "Release", thr = "Threshold", tol = "Tolerance", range = "Range", look = "Look-ahead", flip = "Flip" },
  rows = { { { "thr", "Thresh", "light", 0.4545 }, { "tol", "Toler", "light", 0.301 }, { "range", "Range", "light", 1 } },
    { { "att", "Attack", "mid", 0.3243 }, { "hold", "Hold", "mid", 0.4401 }, { "rel", "Release", "mid", 0.4455 } } } })
snap({ id = "khs dynamics", pic = "dyn", pw = 200, w = 470, cols = 5, name = "DYNAMICS", col = FC.MAKERS.KILOHEARTS,
  p = { ig = "In Gain", og = "Out Gain", lt = "Low Threshold", lr = "Low Ratio", ht = "High Threshold", hr = "High Ratio", rel = "Release", mix = "Mix", att = "Attack", knee = "Knee" },
  rows = { { { "lt", "Low thr", "light", 0.4 }, { "lr", "Low rat", "light", 0.5, true }, { "ht", "Hi thr", "light", 0.6 }, { "hr", "Hi rat", "light", 0.1693 }, { "knee", "Knee", "mid", 0.1 } },
    { { "att", "Attack", "mid", 0.5, true }, { "rel", "Release", "mid", 0.5, true }, { "ig", "In", "dark", 0.5, true }, { "og", "Out", "dark", 0.5, true }, { "mix", "Mix", "dark", 1 } } } })
snap({ id = "khs reverb", pic = "verb", pw = 270, w = 446, name = "REVERB", col = FC.MAKERS.KILOHEARTS,
  p = { size = "Size", dec = "Decay", damp = "Dampen", width = "Width", mix = "Mix", early = "Early" },
  rows = { { { "size", "Size", "light", 0.5 }, { "dec", "Decay", "light", 0.4376 }, { "damp", "Dampen", "light", 0.24 } },
    { { "early", "Early", "mid", 0.25 }, { "width", "Width", "mid", 0.5, true }, { "mix", "Mix", "mid", 0.25 } } } })

-- grips in a picture: { { key, x, y }, ... }. The one that is held, else the nearest while the mouse is in the picture
function SN.near(g, x0, y0, x1, y1)
  if S.fcsyn and S.fcsyn.z then return S.fcsyn.z end
  local mx, my = r.ImGui_GetMousePos(ctx)
  if not mx or mx < x0 or mx > x1 or my < y0 or my > y1 then return nil end
  local z, d
  for _, e in ipairs(g) do
    local q = (mx - e[2]) ^ 2 + (my - e[3]) ^ 2 * (e[4] or 1)
    if not d or q < d then z, d = e[1], q end
  end
  return z
end
function SN.grips(dl, g, z, col, x0, y0, x1, y1)
  for _, e in ipairs(g) do
    local x, y = H.clamp(e[2], x0 + 7, x1 - 7), H.clamp(e[3], y0 + 7, y1 - 7)
    r.ImGui_DrawList_AddCircleFilled(dl, x, y, e[1] == z and 12 or 9, al(col, e[1] == z and 0.36 or 0.2), 24)
    r.ImGui_DrawList_AddCircleFilled(dl, x, y, 4.5, e[1] == z and 0xFFFFFFFF or 0xDCDCDCFF, 20)
  end
end
-- drag the grip z: fa(grip, its start values, dx, dy); start(grip) gives the values where the drag begins
function SN.pull(z, x0, y0, x1, y1, tip, what, start, fa)
  dragpad("##fsnp", x0, y0, x1, y1, tip, what, function(dx, dy)
    local a = S.fcsyn
    if not a then
      if not z then return end
      a = start(z); a.z = z; S.fcsyn = a
    end
    fa(a.z, a, dx, dy)
  end)
end
-- a line worked out again only when something moved
function SN.line(c, k, ck, n, fa)
  c.ln = c.ln or {}
  local e = c.ln[k]
  if not e then e = {}; c.ln[k] = e end
  if e.ck ~= ck then e.ck, e.pt = ck, fa(n) end
  return e.pt
end
function SN.hz(dl, x0, y0, x1, y1)
  for _, f in ipairs({ 50, 100, 200, 500, 1000, 2000, 5000, 10000 }) do
    local lx = x0 + (x1 - x0) * math.log(f / 20) / LN
    local big = f == 100 or f == 1000 or f == 10000
    r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, big and 0xFFFFFF16 or 0xFFFFFF08, 1)
    if big then text(dl, lx + 3, y1 - 15, f == 100 and "100" or f == 1000 and "1k" or "10k", 0xFFFFFF40, false, 10) end
  end
end
function SN.dbgrid(dl, x0, y0, x1, y1, lo, hi, step, px, py)   -- (level in, level out)
  for d = lo, hi, step do
    local col = d == 0 and 0xFFFFFF1C or 0xFFFFFF0C
    r.ImGui_DrawList_AddLine(dl, px(d), y0, px(d), y1, col, 1)
    r.ImGui_DrawList_AddLine(dl, x0, py(d), x1, py(d), col, 1)
  end
  r.ImGui_DrawList_AddLine(dl, px(lo - 24), py(lo - 24), px(hi + 24), py(hi + 24), 0xFFFFFF26, 1)
end

---------------- 3-Band EQ: the middle is a gain for all, a low and a high shelf (Q 0.6) carry the difference
function SN.shelf(G, fc, f, high)                   -- (dB at f)
  local sr = 48000
  local u = math.tan(math.pi * math.min(f, sr * 0.4999) / sr) / math.tan(math.pi * fc / sr)
  if high then u = 1 / u end
  local u2, A = u * u, 10 ^ (G / 40)
  local a, b, m = (A - u2) ^ 2, (1 - A * u2) ^ 2, A * u2 / 0.36
  return 10 * math.log(A * A * (a + m) / (b + m), 10)
end
function SN.eq3(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local G = { low = -16 + 32 * o.now(P.low), mid = -16 + 32 * o.now(P.mid), high = -16 + 32 * o.now(P.high) }
  local f1, f2 = 25 * 24 ^ o.now(P.s1), 700 * (150 / 7) ^ o.now(P.s2)
  local gw, gh = x1 - x0, y1 - y0
  local zero = (y0 + y1) / 2
  local function gx(f) return x0 + gw * math.log(f / 20) / LN end
  local function gy(d) return zero - d / 40 * gh end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.hz(dl, x0, y0, x1, y1)
  for d = -12, 12, 6 do r.ImGui_DrawList_AddLine(dl, x0, gy(d), x1, gy(d), d == 0 and 0xFFFFFF22 or 0xFFFFFF0A, 1) end
  local pt = SN.line(c, 1, ("%.2f %.2f %.2f %.2f %.1f %.1f %.1f %.1f"):format(G.low, G.mid, G.high, f1, f2, x0, y0, gw * 9999 + gh), 100, function(n)
    local t = {}
    for k = 0, n - 1 do
      local f = 20 * 1000 ^ (k / (n - 1))
      t[k * 2 + 1], t[k * 2 + 2] = x0 + gw * k / (n - 1), gy(G.mid + SN.shelf(G.low - G.mid, f1, f) + SN.shelf(G.high - G.mid, f2, f, true))
    end
    return t
  end)
  lightz(dl, pt, 100, zero, COL, 0.42, 0.04)
  local a, b = gx(f1), gx(f2)
  for k, e in ipairs({ { x0, a, G.low }, { a, b, G.mid }, { b, x1, G.high } }) do   -- (the three knobs as steps)
    r.ImGui_DrawList_AddLine(dl, e[1] + 3, gy(e[3]), e[2] - 3, gy(e[3]), al(COL, 0.55), 1)
  end
  local g = { { "low", (x0 + a) / 2, gy(G.low) }, { "mid", (a + b) / 2, gy(G.mid) }, { "high", (b + x1) / 2, gy(G.high) } }
  local z = S.fcsyn and S.fcsyn.z
  if not z then
    local mx, my = r.ImGui_GetMousePos(ctx)
    if mx and mx >= x0 and mx <= x1 and my >= y0 and my <= y1 then
      if math.abs(mx - a) < 6 and mx - a <= b - mx then z = "s1" elseif math.abs(mx - b) < 6 then z = "s2"
      else z = mx < a and "low" or mx < b and "mid" or "high" end
    end
  end
  for k, e in ipairs({ { "s1", a }, { "s2", b } }) do
    r.ImGui_DrawList_AddLine(dl, e[2], y0, e[2], y1, z == e[1] and 0xFFFFFFB0 or 0xFFFFFF3C, z == e[1] and 1.6 or 1)
  end
  glow(dl, pt, 100, COL, live and 0xE8FFF6FF or 0x9A9A9AFF)
  SN.grips(dl, g, z, COL, x0, y0, x1, y1)
  local says = (z == "s1" or z == "s2") and U.fmt_hz(z == "s1" and f1 or f2) or z and ("%+.1f dB"):format(G[z]) or ""
  text(dl, x0 + 7, y0 + 5, z and (({ low = "Low", mid = "Mid", high = "High", s1 = "Split", s2 = "Split" })[z] .. " " .. says) or "", COL, true, 13)
  r.ImGui_DrawList_PopClipRect(dl)
  SN.pull(z, x0, y0, x1, y1, "Drag a band up / down: its gain\nDrag a line left / right: where the bands meet (Shift: fine)", "EQ", function(q)
    return { v = F.get_norm(tr, i, P[q]) }
  end, function(q, s, dx, dy)
    if q == "s1" or q == "s2" then s.v = H.clamp(s.v + dx / gw * LN / math.log(q == "s1" and 24 or 150 / 7), 0, 1)
    else s.v = H.clamp(s.v - dy / gh * 40 / 32, 0, 1) end
    F.set_norm(tr, i, P[q], s.v)
  end)
end

---------------- Ladder Filter: four poles with their feedback; the diode one with its own four
function SN.ladder_db(f, fc, res, diode)
  local sr = 48000
  local u = math.tan(math.pi * math.min(f, sr * 0.4999) / sr) / math.tan(math.pi * math.min(fc, sr * 0.499) / sr)
  local u2 = u * u
  local a, b, c, k
  if diode then a, b, c, k = 6.022, 10.643, 1.063, 8.41 * res else a, b, c, k = 4, 6, 1, 3.92 * res end
  local re, im = c * u2 * u2 - b * u2 + 1 + k, a * u * (1 - u2)
  return 20 * math.log(1 + k, 10) - 2.42 * res - 10 * math.log(re * re + im * im + 1e-12, 10)
end
function SN.ladder(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local fc, res, di = 20 * 1024 ^ o.now(P.cut), o.now(P.res), o.now(P.topo) >= 0.5
  local drive = 45 * o.now(P.drive)
  local gw, gh = x1 - x0, y1 - y0
  local function gy(d) return H.clamp(y0 + gh * (0.42 - d / 60), y0 + 3, y1 + 8) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.hz(dl, x0, y0, x1, y1)
  for d = -24, 24, 12 do r.ImGui_DrawList_AddLine(dl, x0, gy(d), x1, gy(d), d == 0 and 0xFFFFFF22 or 0xFFFFFF0A, 1) end
  local pt = SN.line(c, 1, ("%.2f %.4f %s %.1f %.1f %.1f"):format(fc, res, tostring(di), x0, y0, gw * 9999 + gh), 160, function(n)
    local t = {}
    for k = 0, n - 1 do t[k * 2 + 1], t[k * 2 + 2] = x0 + gw * k / (n - 1), gy(SN.ladder_db(20 * 1000 ^ (k / (n - 1)), fc, res, di)) end
    return t
  end)
  light(dl, pt, 160, y1, COL, 0.42, 0.02)
  glow(dl, pt, 160, COL, live and 0xE6F5FFFF or 0x9A9A9AFF)
  spot(dl, H.clamp(x0 + gw * math.log(fc / 20) / LN, x0 + 6, x1 - 6), H.clamp(gy(SN.ladder_db(fc, fc, res, di)), y0 + 8, y1 - 8), COL)
  text(dl, x0 + 7, y0 + 5, U.fmt_hz(fc), COL, true, 13)
  text(dl, x0 + 7, y0 + 21, ("Reso %.0f %%"):format(res * 100) .. (drive > 0.05 and ("   Drive %+.1f dB"):format(drive) or ""), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "Drag left / right: cutoff, up / down: resonance (Shift: fine)\nThe line is for a soft sound: Drive and Saturate add to it", "filter", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { f = F.get_norm(tr, i, P.cut), q = F.get_norm(tr, i, P.res) }; S.fcsyn = a end
    if dx ~= 0 then a.f = H.clamp(a.f + dx / gw * LN / math.log(1024), 0, 1); F.set_norm(tr, i, P.cut, a.f) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P.res, a.q) end
  end)
end
function SN.ladder_top(o, c, dl, x, y, w)
  local bw, P = (w - 3) / 2, c.p
  local di, sat = o.get(P.topo) >= 0.5, o.get(P.sat) >= 0.5
  key(dl, o.tr, o.i, P.topo, "##fsnl1", x, y, bw, "TRANSISTOR", not di, 0, "The transistor ladder: 24 dB per octave", "ladder", o.col)
  key(dl, o.tr, o.i, P.topo, "##fsnl2", x + bw + 3, y, bw, "DIODE", di, 1, "The diode ladder: a softer bend", "ladder", o.col)
  key(dl, o.tr, o.i, P.sat, "##fsnl3", x, y + 22, w, "SATURATE", sat, sat and 0 or 1, "Its own distortion on / off", "saturate", o.col)
end

---------------- Comb Filter: the sound and itself, 1 / Cutoff later
function SN.comb(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local fc, mix = 20 * 1024 ^ o.now(P.cut), o.now(P.mix)
  local minus, st = o.now(P.pol) >= 0.5, o.now(P.st) >= 0.5
  local gw, gh = x1 - x0, y1 - y0
  local function gy(d) return H.clamp(y0 + gh * (0.34 - d / 42), y0 + 3, y1 + 8) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.hz(dl, x0, y0, x1, y1)
  for d = -24, 12, 12 do r.ImGui_DrawList_AddLine(dl, x0, gy(d), x1, gy(d), d == 0 and 0xFFFFFF22 or 0xFFFFFF0A, 1) end
  local function curve(id, s, col, hot, fill)
    local N = 420
    -- (where a tooth is narrower than 11 pixels only the space between its top and bottom is drawn)
    local e = SN.line(c, id, ("%.2f %.4f %d %.1f %.1f %.1f"):format(fc, mix, s, x0, y0, gw * 9999 + gh), N, function(n)
      local t, m = {}, 0
      for k = 0, n - 1 do
        local f = 20 * 1000 ^ (k / (n - 1))
        if f * LN / gw * 11 > fc then break end
        m = k + 1
        local w = 2 * math.pi * f / fc
        local re, im = 1 + s * mix * math.cos(w), mix * math.sin(w)
        t[k * 2 + 1], t[k * 2 + 2] = x0 + gw * k / (n - 1), gy(10 * math.log(re * re + im * im + 1e-6, 10))
      end
      t.m = m
      return t
    end)
    if e.m < N then
      local ax = x0 + gw * math.max(0, e.m - 1) / (N - 1)
      local a, b = gy(20 * math.log(1 + mix, 10)), gy(20 * math.log(math.max(1e-3, 1 - mix), 10))
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, ax, a, x1, math.min(b, y1), al(col, 0.55), al(col, 0.55), al(col, 0.12), al(col, 0.12))
      r.ImGui_DrawList_AddLine(dl, ax, a, x1, a, al(col, 0.9), 1.4)
    end
    if e.m > 1 then
      if fill then light(dl, e, e.m, y1, col, 0.36, 0.02) end
      glow(dl, e, e.m, col, hot)
    end
  end
  if st then
    curve(2, minus and 1 or -1, live and C.accent or 0x8A8A8AFF, live and 0xFFF3EAFF or 0x8A8A8AFF)
    text(dl, x1 - 27, y0 + 5, "L", COL, true, 11)
    text(dl, x1 - 15, y0 + 5, "R", live and C.accent or 0x8A8A8AFF, true, 11)
  end
  curve(1, minus and -1 or 1, COL, live and 0xE6F5FFFF or 0x9A9A9AFF, not st)
  spot(dl, H.clamp(x0 + gw * math.log(fc / 20) / LN, x0 + 6, x1 - 6), H.clamp(gy(20 * math.log(math.max(1e-3, minus and 1 - mix or 1 + mix), 10)), y0 + 8, y1 - 8), COL)
  text(dl, x0 + 7, y0 + 5, U.fmt_hz(fc), COL, true, 13)
  text(dl, x0 + 7, y0 + 21, ("%.2f ms later"):format(1000 / fc), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "The sound and itself, a little later: a comb of tops and holes\nDrag left / right: cutoff, up / down: mix (Shift: fine)", "comb filter", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { f = F.get_norm(tr, i, P.cut), q = F.get_norm(tr, i, P.mix) }; S.fcsyn = a end
    if dx ~= 0 then a.f = H.clamp(a.f + dx / gw * LN / math.log(1024), 0, 1); F.set_norm(tr, i, P.cut, a.f) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P.mix, a.q) end
  end)
end
function SN.comb_top(o, c, dl, x, y, w)
  local bw, P = (w - 3) / 2, c.p
  local minus, st = o.get(P.pol) >= 0.5, o.get(P.st) >= 0.5
  key(dl, o.tr, o.i, P.pol, "##fsnc1", x, y, bw, "PLUS", not minus, 0, "The later sound is added: a top at the cutoff", "polarity", o.col)
  key(dl, o.tr, o.i, P.pol, "##fsnc2", x + bw + 3, y, bw, "MINUS", minus, 1, "The later sound is taken off: a hole at the cutoff", "polarity", o.col)
  key(dl, o.tr, o.i, P.st, "##fsnc3", x, y + 22, w, "STEREO", st, st and 0 or 1, "Right gets the other polarity: wide", "comb stereo", o.col)
end

---------------- Bitcrush: one turn of a 50 Hz tone, held at Rate and rounded to Bits
function SN.crush(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local rate, bits, qu, dac, mix = 172 * (44100 / 172) ^ o.now(P.rate), 1 + 15 * o.now(P.bits), o.now(P.qu), o.now(P.dac), o.now(P.mix)
  local gw, gh, my = x1 - x0, y1 - y0, (y0 + y1) / 2
  local amp = gh / 2 * 0.86
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  for k = 1, 3 do r.ImGui_DrawList_AddLine(dl, x0 + gw * k / 4, y0, x0 + gw * k / 4, y1, 0xFFFFFF0C, 1) end
  for _, v in ipairs({ -1, -0.5, 0, 0.5, 1 }) do r.ImGui_DrawList_AddLine(dl, x0, my - v * amp, x1, my - v * amp, v == 0 and 0xFFFFFF22 or 0xFFFFFF0C, 1) end
  local dry = SN.line(c, 2, ("%.1f %.1f %.1f"):format(x0, y0, gw * 9999 + gh), 60, function(n)
    local t = {}
    for k = 0, n - 1 do t[k * 2 + 1], t[k * 2 + 2] = x0 + gw * k / (n - 1), my - amp * math.sin(2 * math.pi * k / (n - 1)) end
    return t
  end)
  poly(dl, dry, 60, 0xFFFFFF38, 1.2)
  local N = 420
  local pt = SN.line(c, 1, ("%.1f %.3f %.3f %.3f %.3f %.1f %.1f %.1f"):format(rate, bits, qu, dac, mix, x0, y0, gw * 9999 + gh), N, function(n)
    local t, st = {}, 2 ^ (1 - bits)
    local function held(k)
      local v = math.sin(2 * math.pi * 50 * k / rate)
      return v + (math.floor(v / st + 0.5) * st - v) * qu
    end
    for k = 0, n - 1 do
      local s = k / (n - 1) * 0.02
      local q = s * rate + 0.5
      local h = math.floor(q)
      local v, u = held(h), q - h                   -- (DAC: the steps get a slope, up to a whole step wide)
      if dac > 0.01 then
        local e = u < 0.5 and u + 0.5 or u - 0.5    -- (0.5 = at the jump)
        local w = H.clamp((e - 0.5) / dac + 0.5, 0, 1)
        w = w * w * (3 - 2 * w)
        if u < 0.5 then v = held(h - 1) * (1 - w) + v * w else v = v * (1 - w) + held(h + 1) * w end
      end
      t[k * 2 + 1], t[k * 2 + 2] = x0 + gw * k / (n - 1), my - amp * (v * mix + math.sin(2 * math.pi * 50 * s) * (1 - mix))
    end
    return t
  end)
  if pt.fk ~= COL then                              -- (its light, a flat piece at once)
    pt.fk, pt.f = COL, {}
    local a = 0
    for k = 1, N do
      if k == N or math.abs(pt[k * 2 + 2] - pt[a * 2 + 2]) > 1.2 then 
        pt.f[#pt.f + 1] = pt[a * 2 + 1]; pt.f[#pt.f + 1] = pt[math.min(k, N - 1) * 2 + 1]; pt.f[#pt.f + 1] = pt[a * 2 + 2]
        a = k
      end
    end
  end
  local ca, cb = al(COL, 0.36), al(COL, 0.03)
  for k = 1, #pt.f, 3 do
    local y = pt.f[k + 2]
    if y < my - 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt.f[k], y, pt.f[k + 1], my, ca, ca, cb, cb)
    elseif y > my + 1 then r.ImGui_DrawList_AddRectFilledMultiColor(dl, pt.f[k], my, pt.f[k + 1], y, cb, cb, ca, ca) end
  end
  glow(dl, pt, N, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  text(dl, x0 + gw / 2 + 7, y0 + 5, ("%.1f bit"):format(bits), COL, true, 13)
  text(dl, x0 + gw / 2 + 7, y0 + 21, U.fmt_hz(rate), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "One turn of a 50 Hz tone, and what is left of it\nDrag left / right: rate, up / down: bits (Shift: fine)\nADC and Dither are not in the picture", "bitcrush", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { f = F.get_norm(tr, i, P.rate), q = F.get_norm(tr, i, P.bits) }; S.fcsyn = a end
    if dx ~= 0 then a.f = H.clamp(a.f + dx / gw, 0, 1); F.set_norm(tr, i, P.rate, a.f) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P.bits, a.q) end
  end)
end

---------------- Limiter: in, the ceiling, out
function SN.limit(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local ig, og, thr = -20 + 40 * o.now(P.ig), -20 + 40 * o.now(P.og), -20 + 26 * o.now(P.thr)
  local lo, hi = -42, 12
  local gw, gh = x1 - x0, y1 - y0
  local function px(d) return x0 + gw * (d - lo) / (hi - lo) end
  local function py(d) return y1 - gh * (d - lo) / (hi - lo) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.dbgrid(dl, x0, y0, x1, y1, -36, 0, 12, px, py)
  local kx, top = thr - ig, thr + og
  if kx < hi then                                   -- (what is held back)
    r.ImGui_DrawList_PathLineTo(dl, px(kx), py(top)); r.ImGui_DrawList_PathLineTo(dl, px(hi), py(hi + ig + og)); r.ImGui_DrawList_PathLineTo(dl, px(hi), py(top))
    r.ImGui_DrawList_PathFillConvex(dl, al(COL, 0.2))
  end
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, x0, py(top) - 9, x1, py(top), al(COL, 0), al(COL, 0), al(COL, 0.22), al(COL, 0.22))
  r.ImGui_DrawList_AddLine(dl, x0, py(top), x1, py(top), al(COL, 0.7), 1.2)
  glow(dl, { px(lo - 30), py(lo - 30 + ig + og), px(kx), py(top), px(hi + 30), py(top) }, 3, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local g = { { "ig", H.clamp(px(kx), x0 + 7, x1 - 34), py(top) }, { "thr", x1 - 12, py(top) } }
  local z = SN.near(g, x0, y0, x1, y1)
  SN.grips(dl, g, z, COL, x0, y0, x1, y1)
  local ty = py(top) < y0 + 52 and y1 - 48 or y0 + 5
  local tx = ty > y0 + 5 and x1 - 78 or x0 + 7
  text(dl, tx, ty, ("%.1f dB"):format(thr), COL, true, 13)
  text(dl, tx, ty + 16, ("In %+.1f dB"):format(ig), 0xFFFFFF90, false, 11)
  text(dl, tx, ty + 30, ("Out %+.1f dB"):format(og), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  SN.pull(z, x0, y0, x1, y1, "In (across) and out (up), -42 to +12 dB\nDrag the right grip up / down: threshold\nDrag the bend left / right: input gain, left is louder (Shift: fine)", "limiter", function(q)
    return { v = F.get_norm(tr, i, P[q]) }
  end, function(q, a, dx, dy)
    if q == "thr" then a.v = H.clamp(a.v - dy / gh * (hi - lo) / 26, 0, 1) else a.v = H.clamp(a.v - dx / gw * (hi - lo) / 40, 0, 1) end
    F.set_norm(tr, i, P[q], a.v)
  end)
end

---------------- Gate: open above the threshold, closed again Tolerance lower; Flip turns it round
function SN.gate(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local thr, tol = -60 + 66 * o.now(P.thr), 20 * o.now(P.tol)
  local g0 = 1 - o.now(P.range) ^ 2
  local R = g0 > 0.0001 and -20 * math.log(g0, 10) or 1e3
  local flip = o.now(P.flip) >= 0.5
  local lo, hi = -72, 6
  local gw, gh = x1 - x0, y1 - y0
  local function px(d) return x0 + gw * (d - lo) / (hi - lo) end
  local function py(d) return y1 - gh * (d - lo) / (hi - lo) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.dbgrid(dl, x0, y0, x1, y1, -60, 0, 12, px, py)
  local tx, cx = px(thr), px(thr - tol)
  if tol > 0.05 then                                -- (between the two lines it stays as it was)
    r.ImGui_DrawList_AddRectFilled(dl, cx, y0, tx, y1, al(COL, 0.10))
    r.ImGui_DrawList_AddLine(dl, cx, y0, cx, y1, al(COL, 0.4), 1)
  end
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, flip and x0 or tx, y0, flip and tx or x1, y1, al(COL, 0.02), al(COL, 0.02), al(COL, 0.13), al(COL, 0.13))
  r.ImGui_DrawList_AddLine(dl, tx, y0, tx, y1, al(COL, 0.8), 1.2)
  local hot = live and 0xE8FFF6FF or 0x9A9A9AFF
  local lowd, highd = flip and 0 or -R, flip and -R or 0
  local function yy(d) return math.min(py(math.max(d, lo - 20)), y1 + 14) end
  glow(dl, { px(lo), yy(lo + lowd), tx, yy(thr + lowd), tx, yy(thr + highd), px(hi), yy(hi + highd) }, 4, COL, hot)
  local fx = flip and thr + 0.65 * (hi - thr) or lo + 0.3 * (thr - lo)
  local g = { { "thr", tx, yy(thr) }, { "range", px(fx), H.clamp(yy(fx - R), y0 + 8, y1 - 9) } }
  if tol > 0.05 then g[3] = { "tol", cx, y0 + 12 } end
  local z = SN.near(g, x0, y0, x1, y1)
  SN.grips(dl, g, z, COL, x0, y0, x1, y1)
  text(dl, x0 + 7, y0 + 5, ("%.1f dB"):format(thr), COL, true, 13)
  text(dl, x0 + 7, y0 + 21, R > 200 and (flip and "loud: shut" or "soft: shut") or ("%s: -%.1f dB"):format(flip and "loud" or "soft", R), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  SN.pull(z, x0, y0, x1, y1, "In (across) and out (up), -72 to +6 dB\nDrag the grip on the line left / right: threshold, the low one up / down: range\nThe one at the top: tolerance, how far it must drop again to close (Shift: fine)", "gate", function(q)
    if q == "range" then return { R = math.min(R, 78) } end
    return { v = F.get_norm(tr, i, P[q]) }
  end, function(q, a, dx, dy)
    local d = (hi - lo)
    if q == "thr" then a.v = H.clamp(a.v + dx / gw * d / 66, 0, 1); F.set_norm(tr, i, P.thr, a.v)
    elseif q == "tol" then a.v = H.clamp(a.v - dx / gw * d / 20, 0, 1); F.set_norm(tr, i, P.tol, a.v)
    else
      a.R = H.clamp(a.R + dy / gh * d, 0, 78)
      F.set_norm(tr, i, P.range, a.R > 77 and 1 or math.sqrt(1 - 10 ^ (-a.R / 20)))
    end
  end)
end
function SN.sckey(o, dl, x, y, w, more)             -- (listens to 3/4 instead of itself; no key when it cannot)
  local sc = SN.side(o.tr, o.i, o.guid)
  if sc ~= nil and D.nbtn(dl, "##fsnsc", x, y, w, 18, "SIDECHAIN 3/4", sc, o.col,
    "What it listens to: " .. (sc and "channels 3/4 of the track" or "its own sound") .. "\n" .. more) then
    local on, tr, i, guid = not sc, o.tr, o.i, o.guid
    H.later(function() SN.side_set(tr, i, guid, on) end)
  end
end
function SN.gate_top(o, c, dl, x, y, w)
  local bw, P = (w - 3) / 2, c.p
  local lk, fl = o.get(P.look) >= 0.5, o.get(P.flip) >= 0.5
  key(dl, o.tr, o.i, P.look, "##fsng1", x, y, bw, "LOOK", lk, lk and 0 or 1, "Look-ahead: opens just before the sound, at the cost of a little delay", "look-ahead", o.col)
  key(dl, o.tr, o.i, P.flip, "##fsng2", x + bw + 3, y, bw, "FLIP", fl, fl and 0 or 1, "The other way round: soft sound passes, loud sound is shut out", "flip", o.col)
  SN.sckey(o, dl, x, y + 22, w, "On: send the track that should open this one to channels 3/4 of this track")
end

---------------- Dynamics: two thresholds, a ratio below the one and above the other
function SN.dyn_db(L, a)                            -- (level out for level L; a: what the knobs say)
  local x = L + a.ig
  local function bend(q, ratio)
    if q <= -a.knee then return 0 end
    local s = 1 - 1 / ratio
    if q >= a.knee then return s * q end
    return s * (q + a.knee) ^ 2 / (4 * a.knee)
  end
  local d = x - bend(x - a.ht, a.hr) + bend(a.lt - x, a.lr) + a.og
  if a.mix >= 0.999 then return d end
  return 20 * math.log(math.max(1e-6, 10 ^ (d / 20) * a.mix + 10 ^ (L / 20) * (1 - a.mix)), 10)
end
function SN.dyn(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local a = { ig = -24 + 48 * o.now(P.ig), og = -24 + 48 * o.now(P.og), lt = -50 + 50 * o.now(P.lt), ht = -50 + 50 * o.now(P.ht),
    lr = 30 ^ (2 * o.now(P.lr) - 1), hr = 0.5 * 60 ^ o.now(P.hr), knee = 25 * o.now(P.knee), mix = o.now(P.mix) }
  local lo, hi = -66, 6
  local gw, gh = x1 - x0, y1 - y0
  local function px(d) return x0 + gw * (d - lo) / (hi - lo) end
  local function py(d) return H.clamp(y1 - gh * (d - lo) / (hi - lo), y0 - 12, y1 + 12) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  SN.dbgrid(dl, x0, y0, x1, y1, -60, 0, 12, px, function(d) return y1 - gh * (d - lo) / (hi - lo) end)
  local N = 110
  local pt = SN.line(c, 1, ("%.2f %.2f %.2f %.2f %.3f %.3f %.2f %.3f %.1f %.1f %.1f"):format(a.ig, a.og, a.lt, a.ht, a.lr, a.hr, a.knee, a.mix, x0, y0, gw * 9999 + gh), N, function(n)
    local t = {}
    for k = 0, n - 1 do
      local L = lo + (hi - lo) * k / (n - 1)
      t[k * 2 + 1], t[k * 2 + 2] = px(L), py(SN.dyn_db(L, a))
    end
    return t
  end)
  -- (what it adds, green, and takes off, against the sound as it came)
  local q, side, from = {}, 0, 0
  for k = 0, N do
    local L = lo + (hi - lo) * k / (N - 1)
    local d = y1 - gh * (L - lo) / (hi - lo)
    local e = k < N and pt[k * 2 + 2] - d or 0
    local s = e < -0.5 and 1 or e > 0.5 and -1 or 0
    if s ~= side then
      if side ~= 0 and #q >= 6 then                 -- (back along the diagonal)
        q[#q + 1] = pt[k * 2 - 1]; q[#q + 1] = y1 - gh * (k - 1) / (N - 1)
        q[#q + 1] = pt[from * 2 + 1]; q[#q + 1] = y1 - gh * from / (N - 1)
        FC.fill(dl, q, #q // 2, al(side > 0 and C.accent or COL, 0.22))
      end
      q, side, from = {}, s, k
    end
    if s ~= 0 then q[#q + 1] = pt[k * 2 + 1]; q[#q + 1] = pt[k * 2 + 2] end
  end
  local tl, th = px(a.lt - a.ig), px(a.ht - a.ig)
  r.ImGui_DrawList_AddLine(dl, tl, y0, tl, y1, al(COL, 0.45), 1)
  r.ImGui_DrawList_AddLine(dl, th, y0, th, y1, al(COL, 0.8), 1)
  glow(dl, pt, N, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local g = { { "l", H.clamp(tl, x0 + 7, x1 - 7), py(SN.dyn_db(a.lt - a.ig, a)), 0.15 }, { "h", H.clamp(th, x0 + 7, x1 - 7), py(SN.dyn_db(a.ht - a.ig, a)), 0.15 } }
  local z = SN.near(g, x0, y0, x1, y1)
  SN.grips(dl, g, z, COL, x0, y0, x1, y1)
  local function rat(v) return v > 0.96 and ("%.1f:1"):format(v) or ("1:%.1f"):format(1 / v) end
  text(dl, x0 + 7, y0 + 5, "Above " .. ("%.1f"):format(a.ht) .. "   " .. rat(a.hr), z == "l" and 0xFFFFFF90 or COL, z ~= "l", 11)
  text(dl, x0 + 7, y0 + 19, "Below " .. ("%.1f"):format(a.lt) .. "   " .. rat(a.lr), z == "l" and COL or 0xFFFFFF90, z == "l", 11)
  r.ImGui_DrawList_PopClipRect(dl)
  SN.pull(z, x0, y0, x1, y1, "In (across) and out (up), -66 to +6 dB, as average level\nDrag a grip left / right: its threshold, up / down: its ratio (Shift: fine)", "dynamics", function(q)
    return { t = F.get_norm(tr, i, q == "l" and P.lt or P.ht), q = F.get_norm(tr, i, q == "l" and P.lr or P.hr) }
  end, function(q, s, dx, dy)
    if dx ~= 0 then s.t = H.clamp(s.t + dx / gw * (hi - lo) / 50, 0, 1); F.set_norm(tr, i, q == "l" and P.lt or P.ht, s.t) end
    if dy ~= 0 then s.q = H.clamp(s.q + (q == "l" and -1 or 1) * dy / gh, 0, 1); F.set_norm(tr, i, q == "l" and P.lr or P.hr, s.q) end
  end)
end

---------------- Reverb: its first reflections, then the tail: the lows and, damped, the highs
SN.TAPS = { { 0.01777, 7 }, { 0.03173, 6 }, { 0.04173, 9.4 } }
SN.RND = {}
do local v = 7; for k = 1, 90 do v = v * 16807 % 2147483647; SN.RND[k] = v / 2147483647 end end
function SN.verb(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local size, D60, damp = 0.5 * 4 ^ o.now(P.size), 0.5 * 60 ^ o.now(P.dec), 100 * o.now(P.damp)
  local early, mix = o.now(P.early), o.now(P.mix)
  local gw, gh, T = x1 - x0, y1 - y0, 32
  local function px(t) return x0 + gw * (math.max(0, t) / T) ^ (1 / 3) end
  local function py(d) return H.clamp(y0 + gh * (14 - d) / 74, y0, y1 + 6) end
  local t0 = 0.052 * size
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  for _, e in ipairs({ { 0.1, "0.1 s" }, { 1, "1 s" }, { 4, "4 s" }, { 16, "16 s" } }) do
    r.ImGui_DrawList_AddLine(dl, px(e[1]), y0, px(e[1]), y1, 0xFFFFFF12, 1)
  end
  for d = -40, 0, 20 do r.ImGui_DrawList_AddLine(dl, x0, py(d), x1, py(d), 0xFFFFFF0A, 1) end
  local ck = ("%.4f %.3f %.2f %.1f %.1f %.1f"):format(size, D60, damp, x0, y0, gw * 9999 + gh)
  local N = 70
  local function tail(id, s)                        -- (s: dB per second)
    return SN.line(c, id, ck, N, function(n)
      local t, a = {}, px(t0)
      for k = 0, n - 1 do
        local x = a + (x1 + 4 - a) * k / (n - 1)
        t[k * 2 + 1], t[k * 2 + 2] = x, py(-s * (((x - x0) / gw) ^ 3 * T - t0))
      end
      return t
    end)
  end
  local lows, highs = tail(1, 60 / D60), tail(2, 60 / D60 + 0.77 * damp)
  light(dl, lows, N, y1, COL, 0.34, 0.03)
  light(dl, highs, N, y1, COL, 0.42, 0.05)
  for k = 1, N - 1 do                               -- (its many echoes, at random: only to look at)
    local y = lows[k * 2 + 2]
    if y < y1 - 2 then
      local h = (y1 - y) * (0.35 + 0.65 * SN.RND[k])
      r.ImGui_DrawList_AddLine(dl, lows[k * 2 + 1], y1 - h, lows[k * 2 + 1], y1, al(COL, 0.22), 1)
    end
  end
  if early > 0.001 then
    for _, e in ipairs(SN.TAPS) do
      local x, y = px(e[1] * size), py(e[2] + 20 * math.log(early, 10))
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, x - 1.5, y, x + 1.5, y1, 0xFFFFFFE0, 0xFFFFFFE0, al(COL, 0.25), al(COL, 0.25))
    end
  end
  if damp > 0.5 then poly(dl, highs, N, al(COL, 0.8), 1.3) end
  glow(dl, lows, N, COL, live and 0xF1EDFFFF or 0x9A9A9AFF)
  for _, e in ipairs({ { 0.1, "0.1 s" }, { 1, "1 s" }, { 4, "4 s" }, { 16, "16 s" } }) do text(dl, px(e[1]) + 3, y1 - 15, e[2], 0xFFFFFF80, false, 10) end
  local ex = H.clamp(px(D60 + t0), x0 + 7, x1 - 7)
  spot(dl, ex, H.clamp(py(-60), y0 + 8, y1 - 8), COL)
  local s = ("%.2f s"):format(D60)
  text(dl, x1 - 8 - tw(s, true, 13), y0 + 5, s, COL, true, 13)
  local s2 = damp > 0.5 and ("highs %.2f s"):format(60 / (60 / D60 + 0.77 * damp)) or "highs as long"
  text(dl, x1 - 8 - tw(s2, false, 11), y0 + 21, s2, 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "How it dies away: 60 dB down, the time gets longer to the right\nBright line: the lows, thin line: the highs, white: the first reflections\nDrag left / right: decay, up / down: dampen, down is darker (Shift: fine)", "reverb", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { x = ex - x0, q = F.get_norm(tr, i, P.damp) }; S.fcsyn = a end
    if dx ~= 0 then
      a.x = H.clamp(a.x + dx, 1, gw)
      F.set_norm(tr, i, P.dec, H.clamp(math.log(math.max(0.5, (a.x / gw) ^ 3 * T - t0) / 0.5) / math.log(60), 0, 1))
    end
    if dy ~= 0 then a.q = H.clamp(a.q + dy / gh, 0, 1); F.set_norm(tr, i, P.damp, a.q) end
  end)
end

function FC.snap(c, tr, i, guid, x, y, w, h, dl)
  local map, P = c.map, c.p
  local live = r.TrackFX_GetEnabled(tr, i)
  local o = { tr = tr, i = i, guid = guid, live = live, col = live and (map.col or C.accent) or 0x7A7A7AFF }
  function o.get(p) return r.TrackFX_GetParamNormalized(tr, i, p) end
  function o.now(p) return F.played(tr, i, p) end
  function o.v(k) return (value(tr, i, guid, P[k], F.played(tr, i, P[k]))) end
  local x0, y0 = x + 5, y + 5
  local x1, y1, rx, cy, rw, ch = FC.split(map, x, y, w, h, 186, map.kind == "snap" and math.max(480, (map.cols or 3) * 120) or 820)
  y0 = FC.head(dl, c, x0, y0, x1, y1)
  SN[map.pic](o, c, dl, x0, y0, x1, y1)
  y, h = cy, ch
  text(dl, rx, y + 8, map.name, o.col, true, 11)
  listkey(dl, guid, x + w - 25, y + 5)
  local top, cols = SN[map.pic .. "_top"], map.cols or 3
  if top then top(o, c, dl, rx, y + 28, rw) end
  local r2 = y + h - 38
  local r1 = r2 - math.min(58, math.max(46, h - 120))
  local sw = SN[map.pic .. "_swap"]
  for q, row in ipairs(map.rows) do
    for k, it in ipairs(row) do
      local nm, label, reset = it[1], it[2], it[4]
      if sw then
        local a, b = sw(o, c, nm)
        if a then nm, label, reset = a, b, nil end
      end
      knob(dl, tr, i, guid, P[nm], "##fsnk" .. q .. k, label, it[3], rx + rw / cols / 2 + (k - 1) * rw / cols, q == 1 and r1 or r2, reset, it[5] or false)
    end
  end
end

---------------------------------------------------------------- Vital
-- The part you play with; wavetables, LFO shapes and what modulates what are no parameters and stay in its own
-- window. The cutoff in Hz was measured from renders (2026-12-21); the filter and the envelopes show the shape
local vital = { kind = "vital", w = 716, max = 860, p = {} }
do
  local p = vital.p
  for o = 1, 3 do
    for k, n in pairs({ sw = "Switch", lvl = "Level", frm = "Wave Frame", trn = "Transpose", voi = "Unison Voices", det = "Unison Detune", dst = "Destination" }) do
      p["o" .. o .. k] = "Oscillator " .. o .. " " .. n
    end
    for k, n in pairs({ a = "Attack", h = "Hold", d = "Decay", s = "Sustain", r = "Release", ap = "Attack Power", dp = "Decay Power", rp = "Release Power" }) do
      p["e" .. o .. k] = "Envelope " .. o .. " " .. n
    end
  end
  for k, n in pairs({ sw = "Switch", lvl = "Level", trn = "Transpose", dst = "Destination" }) do p["s" .. k] = "Sample " .. n end
  for o = 1, 2 do
    for k, n in pairs({ sw = "Switch", mod = "Model", sty = "Style", cut = "Cutoff", res = "Resonance", drv = "Drive", bld = "Blend", key = "Key Track", mix = "Mix" }) do
      p["f" .. o .. k] = "Filter " .. o .. " " .. n
    end
  end
  for o = 1, 4 do p["m" .. o] = "Macro " .. o end
  for o = 1, 3 do p["l" .. o .. "f"], p["l" .. o .. "s"], p["l" .. o .. "t"] = "LFO " .. o .. " Frequency", "LFO " .. o .. " Sync", "LFO " .. o .. " Tempo" end
  p.vol = "Volume"
end
vital.FX = { { "Chorus", "CHO" }, { "Compressor", "CMP" }, { "Delay", "DLY" }, { "Distortion", "DST" }, { "EQ", "EQ" }, { "Filter fx", "FLT" }, { "Flanger", "FLG" }, { "Phaser", "PHS" }, { "Reverb", "REV" } }
for k, e in ipairs(vital.FX) do vital.p["x" .. k] = e[1] .. " Switch" end
vital.MODEL = { "Analog", "Dirty", "Ladder", "Digital", "Diode", "Formant", "Comb", "Phaser" }
vital.STYLE = { "12 dB", "24 dB", "Notch blend", "Notch spread", "B/P/N" }
FC.MAPS[#FC.MAPS + 1] = { "vital", vital }
FC.MAPS[#FC.MAPS + 1] = { "audio%.vital", vital }    -- (the CLAP)
local function bend(t, p) if math.abs(p) < 0.02 then return t end return (math.exp(p * t) - 1) / (math.exp(p) - 1) end
function FC.vital(c, tr, i, guid, x, y, w, h, dl)
  local P, live = c.p, r.TrackFX_GetEnabled(tr, i)
  local function get(k) return r.TrackFX_GetParamNormalized(tr, i, P[k]) end
  local function now(k) return F.played(tr, i, P[k]) end
  local function v(k) return (value(tr, i, guid, P[k], now(k))) end
  if not c.dest then                                -- (the places a sound can go: the plug-in's own words)
    c.dest = {}
    for k = 0, 14 do
      local _, s = r.TrackFX_FormatParamValueNormalized(tr, i, P.o1dst, k / 14, "")
      if not s or s == "" then break end
      c.dest[k + 1] = s == "Shelf" and "" or s:sub(1, 1):upper() .. s:sub(2):lower()    -- (its last place is none)
    end
  end
  local ACC = live and FC.maker(c.map)[3] or 0x7A7A7AFF
  local FCOL, AMP, GRN = live and BLUE or 0x8A8A8AFF, live and 0xFFB52EFF or 0x8A8A8AFF, live and GREEN or 0x8A8A8AFF
  local y0, y1 = y + 5 + FC.BAND, y + h - 60
  local ky = y1 + 22
  ---------------- the oscillators: a row each, the names above
  local ox = x + 8
  local cols = { { "lvl", "Level", 0.7071 }, { "frm", "Frame", 0 }, { "trn", "Pitch", 0.5, true }, { "voi", "Voice", 0 }, { "det", "Detune", 0.4472 } }
  local top, rh = y + 26, math.min(46, (h - 30) / 4)
  text(dl, ox, y + 8, "OSC", ACC, true, 11)
  for k, q in ipairs(cols) do text(dl, ox + 62 + (k - 1) * 36 - tw(q[2]) / 2, y + 8, q[2], 0x9A9A9AFF, false, 11) end
  text(dl, ox + 231, y + 8, "Goes to", 0x9A9A9AFF, false, 11)
  for o = 1, 4 do
    local pre = o < 4 and "o" .. o or "s"
    local nm = o < 4 and "Oscillator " .. o or "Sample"
    local ry = top + (o - 1) * rh
    local cy = ry + (rh - 3) / 2
    local on = get(pre .. "sw") >= 0.5
    r.ImGui_DrawList_AddRectFilled(dl, ox - 3, ry, ox + 294, ry + rh - 3, on and 0xFFFFFF0C or 0xFFFFFF05, 3)
    key(dl, tr, i, P[pre .. "sw"], "##fvo" .. o, ox + 1, cy - 9, 34, o < 4 and tostring(o) or "SMP", on, on and 0 or 1, nm .. ": on / off", nm:lower(), ACC)
    for k, q in ipairs(cols) do
      local p = P[pre .. q[1]]
      if p then
        D.bwknob(tr, i, p, "##fvo" .. o .. k, dl, ox + 62 + (k - 1) * 36, cy, 10, on and "light" or "dark", nm:lower() .. " " .. q[2]:lower(), function()
          local _, f = value(tr, i, guid, p, F.get_norm(tr, i, p))
          return nm .. " " .. q[2]:lower() .. " " .. f
        end, q[3], q[4] or false)
      end
    end
    pickkey(dl, tr, i, P[pre .. "dst"], "##fvd" .. o, ox + 222, cy - 9, 70, c.dest, nm .. ": where it goes", nm:lower() .. " destination")
  end
  ---------------- one picture for two filters and three envelopes
  local fx0, fx1 = ox + 300, ox + 562
  local gw, gh = fx1 - fx0, y1 - y0
  FC.head(dl, c, fx0, y0 - FC.BAND, fx1, y1)
  local sel = FC.sel[guid] or 0
  if sel < 2 then
    local f = "f" .. sel + 1
    local on = get(f .. "sw") >= 0.5
    local col = on and FCOL or 0x7A8A94FF
    local md = math.floor(now(f .. "mod") * 7 + 0.5) + 1
    local st = math.min(5, math.floor(now(f .. "sty") * 8 + 0.5) + 1)
    local fc = 440 * 2 ^ ((8 + 128 * now(f .. "cut") - 69) / 12)
    local hx = H.clamp(fx0 + gw * math.log(fc / 20) / LN, fx0 + 6, fx1 - 6)
    r.ImGui_DrawList_PushClipRect(dl, fx0, y0, fx1, y1, true)
    for _, q in ipairs({ 100, 1000, 10000 }) do
      local lx = fx0 + gw * math.log(q / 20) / LN
      r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, 0xFFFFFF10, 1)
    end
    local function gy(d) return H.clamp(y0 + gh * (0.45 - d / 66), y0 + 3, y1 + 8) end
    r.ImGui_DrawList_AddLine(dl, fx0, gy(0), fx1, gy(0), 0xFFFFFF14, 1)
    if md <= 5 then
      -- (Blend runs from low pass over band pass, or a notch, to high pass)
      local Q, b = 0.7 * 16 ^ now(f .. "res"), now(f .. "bld") * 2
      local notch = md <= 4 and st >= 3
      local lo, bd, hi = math.max(0, 1 - b), 1 - math.abs(1 - b), math.max(0, b - 1)
      if notch then lo, bd, hi = math.min(1, 2 - b), 0, math.min(1, b) end
      local two = not notch and (md <= 4 and st == 2)
      local pt = {}
      for k = 0, 99 do
        local u = 20 * 1000 ^ (k / 99) / fc
        local u2 = u * u
        local d = 10 * math.log(math.max(1e-9, ((lo - hi * u2) ^ 2 + bd * bd * u2 / (Q * Q)) / ((1 - u2) ^ 2 + u2 / (Q * Q))), 10)
        if two then                                 -- (a second stage, without the peak)
          d = d + 10 * math.log(math.max(1e-9, (lo * lo + bd * bd * u2 * 2 + hi * hi * u2 * u2) / (1 + u2 * u2)), 10)
        end
        pt[k * 2 + 1], pt[k * 2 + 2] = fx0 + gw * k / 99, gy(d)
      end
      light(dl, pt, 100, y1, col, on and 0.42 or 0.12, 0.02)
      if on then glow(dl, pt, 100, col, live and 0xE6F5FFFF or 0x9A9A9AFF) else poly(dl, pt, 100, al(col, 0.8), 1.6) end
      local at = math.max(1, math.min(100, math.floor((hx - fx0) / gw * 99 + 0.5) + 1))
      spot(dl, hx, H.clamp(notch and gy(0) or pt[at * 2], y0 + 34, y1 - 32), col)
    else
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, hx - 30, y0, hx, y1, al(col, 0), al(col, 0.25), al(col, 0.25), al(col, 0))
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, hx, y0, hx + 30, y1, al(col, 0.25), al(col, 0), al(col, 0), al(col, 0.25))
      r.ImGui_DrawList_AddLine(dl, hx, y0, hx, y1, al(col, 0.9), 1.4)
      local s = vital.MODEL[md] .. ": its picture is in Vital's own window"
      text(dl, fx0 + (gw - tw(s)) / 2, y0 + gh / 2 - 6, s, 0xFFFFFF90, false, 11)
    end
    r.ImGui_DrawList_PopClipRect(dl)
    text(dl, fx1 - 7 - tw(U.fmt_hz(fc), true, 12), y1 - 20, U.fmt_hz(fc), col, true, 12)
    key(dl, tr, i, P[f .. "sw"], "##fvfs" .. sel, fx0 + 5, y1 - 22, 28, "ON", on, on and 0 or 1, "Filter " .. sel + 1 .. ": on / off", "filter " .. sel + 1, FCOL)
    pickkey(dl, tr, i, P[f .. "mod"], "##fvfm" .. sel, fx0 + 36, y1 - 22, 66, vital.MODEL, "The filter model", "filter model")
    if md <= 4 then                                 -- (nine places, of which these models use five)
      local sx = fx0 + 105
      local hit, hov = D.nhit("##fvfy" .. sel, sx, y1 - 22, 88, 18, "The filter's style")
      r.ImGui_DrawList_AddRectFilled(dl, sx, y1 - 22, sx + 88, y1 - 4, hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
      text(dl, sx + 6, y1 - 19, vital.STYLE[st], 0xD0D0D0FF, true, 11)
      r.ImGui_DrawList_AddTriangleFilled(dl, sx + 77, y1 - 15, sx + 84, y1 - 15, sx + 80.5, y1 - 11, 0x8A8A8AFF)
      if hit then r.ImGui_OpenPopup(ctx, "##fvfym" .. sel) end
      if r.ImGui_BeginPopup(ctx, "##fvfym" .. sel) then
        for k, t in ipairs(vital.STYLE) do
          if U.mi(t, nil, k == st) then M.tset(tr, i, P[f .. "sty"], (k - 1) / 8, "filter style") end
        end
        r.ImGui_EndPopup(ctx)
      end
    end
    dragpad("##fvfp" .. sel, fx0, y0 + 24, fx1, y1 - 24, "Drag left / right: cutoff, up / down: resonance (Shift: fine)\nThe cutoff is exact, the picture shows the shape", "filter", function(dx, dy)
      local a = S.fcsyn
      if not a then a = { f = F.get_norm(tr, i, P[f .. "cut"]), q = F.get_norm(tr, i, P[f .. "res"]) }; S.fcsyn = a end
      if dx ~= 0 then a.f = H.clamp(a.f + dx / gw * math.log(1000, 2) * 12 / 128, 0, 1); F.set_norm(tr, i, P[f .. "cut"], a.f) end
      if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P[f .. "res"], a.q) end
    end)
    for k, q in ipairs({ { "cut", "Cutoff" }, { "res", "Reso", 0.5 }, { "bld", "Blend", 0 }, { "drv", "Drive", 0 }, { "key", "Key", 0.5, true }, { "mix", "Mix", 1 } }) do
      knob(dl, tr, i, guid, P[f .. q[1]], "##fvfk" .. sel .. k, q[2], k <= 3 and "light" or "dark", fx0 + 20 + (k - 1) * 44, ky, q[3], q[4] or false)
    end
  else
    local e = "e" .. sel - 1
    local ecol = sel == 2 and AMP or sel == 3 and FCOL or GRN
    local eb, eh = y1 - 8, gh - 42
    local seg = (gw - 20) / 5
    -- (a stage is as wide as its knob is far open, not as its time is long: 0 to 32 s would not fit)
    local xa = fx0 + 10 + seg * now(e .. "a")
    local xh = xa + seg * 0.8 * now(e .. "h")
    local xd = xh + 4 + seg * 1.3 * now(e .. "d")
    local xs = xd + seg * 0.5
    local xr = xs + 4 + seg * 1.2 * now(e .. "r")
    local ys = eb - eh * now(e .. "s")
    local pa, pd, pr = v(e .. "ap"), v(e .. "dp"), v(e .. "rp")
    local t, n = {}, 0
    local function add(px, py) t[n * 2 + 1], t[n * 2 + 2] = px, py; n = n + 1 end
    for k = 0, 12 do add(fx0 + 10 + (xa - fx0 - 10) * k / 12, eb - eh * bend(k / 12, pa)) end
    add(xh, eb - eh)
    for k = 1, 14 do add(xh + (xd - xh) * k / 14, eb - eh + (ys - eb + eh) * bend(k / 14, pd)) end
    add(xs, ys)
    for k = 1, 14 do add(xs + (xr - xs) * k / 14, ys + (eb - ys) * bend(k / 14, pr)) end
    local lt = {}                                   -- (the light in steps of about 4 pixels)
    local m = 0
    for k = 1, n - 1 do
      local ax, ay, bx, by = t[k * 2 - 1], t[k * 2], t[k * 2 + 1], t[k * 2 + 2]
      local sn = math.max(1, math.ceil((bx - ax) / 4))
      for z = 0, sn - 1 do lt[m * 2 + 1], lt[m * 2 + 2] = ax + (bx - ax) * z / sn, ay + (by - ay) * z / sn; m = m + 1 end
    end
    lt[m * 2 + 1], lt[m * 2 + 2] = t[n * 2 - 1], t[n * 2]
    light(dl, lt, m + 1, eb, ecol, 0.40, 0.03)
    glow(dl, t, n, ecol, live and 0xFFF6E6FF or 0x9A9A9AFF)
    for _, q in ipairs({ { xa, eb - eh }, { xd, ys }, { xr, eb } }) do
      r.ImGui_DrawList_AddCircleFilled(dl, q[1], q[2], 4.5, ecol, 18)
      r.ImGui_DrawList_AddCircleFilled(dl, q[1], q[2], 2.5, 0xFFFFFFFF, 14)
    end
    dragpad("##fvep" .. sel, fx0, y0 + 24, fx1, y1, "Drag a dot: attack, decay and sustain, release (Shift: fine)\nThe picture shows the shape, not the times", "envelope", function(dx, dy)
      local a = S.fcsyn
      if not a then
        local mx = r.ImGui_GetMousePos(ctx)
        local q = mx < (xa + xd) / 2 and 1 or mx < (xs + xr) / 2 and 2 or 3
        a = { q = q, k = ({ 1, 1.3, 1.2 })[q], p = P[e .. ({ "a", "d", "r" })[q]], s = F.get_norm(tr, i, P[e .. "s"]) }
        a.v = F.get_norm(tr, i, a.p)
        S.fcsyn = a
      end
      if dx ~= 0 then a.v = H.clamp(a.v + dx / seg / a.k, 0, 1); F.set_norm(tr, i, a.p, a.v) end
      if dy ~= 0 and a.q == 2 then a.s = H.clamp(a.s - dy / eh, 0, 1); F.set_norm(tr, i, P[e .. "s"], a.s) end
    end)
    for k, q in ipairs({ { "a", "Attack" }, { "h", "Hold", 0 }, { "d", "Decay" }, { "s", "Sustain", 1 }, { "r", "Release" } }) do
      knob(dl, tr, i, guid, P[e .. q[1]], "##fvek" .. sel .. k, q[2], "light", fx0 + 27 + (k - 1) * 52, ky, q[3], false)
    end
  end
  for k, q in ipairs({ { "FILT 1", FCOL, "Filter 1" }, { "FILT 2", FCOL, "Filter 2" }, { "ENV 1", AMP, "Envelope 1: the level" }, { "ENV 2", FCOL, "Envelope 2" }, { "ENV 3", GRN, "Envelope 3" } }) do
    if D.nbtn(dl, "##fvt" .. k, fx0 + 5 + (k - 1) * 51, y0 + 4, 48, 18, q[1], sel == k - 1, q[2], q[3]) then FC.sel[guid] = k - 1 end
  end
  ---------------- the macros, the effects, the LFO rates and the way out
  local gx = fx1 + 8
  local cw = (x + w - 6 - gx) / 4
  listkey(dl, guid, x + w - 25, y + 5)
  text(dl, gx, y + 8, "MACRO", ACC, true, 11)
  for o = 1, 4 do knob(dl, tr, i, guid, P["m" .. o], "##fvm" .. o, tostring(o), "mid", gx + cw * (o - 0.5), y + 40, 0, false) end
  local fy = (y + 68 + ky - 14) / 2 - 29
  local bw = (cw * 4 - 6) / 3
  for k, q in ipairs(vital.FX) do
    local on = get("x" .. k) >= 0.5
    key(dl, tr, i, P["x" .. k], "##fvx" .. k, gx + ((k - 1) % 3) * (bw + 3), fy + (k - 1) // 3 * 20, bw, q[2], on, on and 0 or 1, q[1]:gsub(" fx", " (effect)") .. ": on / off", q[1]:lower(), ACC)
  end
  for o = 1, 3 do
    local s = math.floor(get("l" .. o .. "s") * 4 + 0.5)
    knob(dl, tr, i, guid, P["l" .. o .. (s >= 1 and s <= 3 and "t" or "f")], "##fvl" .. o, "LFO" .. o, "dark", gx + cw * (o - 0.5), ky, nil, false)
  end
  knob(dl, tr, i, guid, P.vol, "##fvv", "Vol", "mid", gx + cw * 3.5, ky, nil, false)
end

---------------------------------------------------------------- Valhalla DSP
-- Supermassive, VintageVerb, Room, Plate and Delay. These plug-ins tell a value's text only for where the knob
-- stands, so names and steps are written down here. Measured from renders of one click (2026-12-30): in Delay when
-- each style's echoes come and how loud, in Supermassive every mode's echoes and what Warp does to them, in the
-- reverbs the time the lows and highs take to die away
do
local VH = {}
FC.VH = VH
local VIOLET = 0x9C8BFFFF
local function add(e) e.max = 60; FC.MAPS[#FC.MAPS + 1] = { e.id, e } end
-- a row of names over a parameter: they sit at from / den, (from + 1) / den ...
local SYNC = { from = 1, den = 4, "ms", "Note", "Dotted", "Triplet", short = { "Free", "Note", "Dot", "Tripl" } }
local THREE = { from = 1, den = 3, "PAST", "PRESENT", "FUTURE" }
local NOTES7 = { from = 0, den = 7, "1/64", "1/32", "1/16", "1/8", "1/4", "1/2", "1/1" }
local NOTES10 = { from = 0, den = 10, "1/64", "1/32", "1/16", "1/8", "1/4", "1/2", "1/1", "2/1", "4/1", "8/1" }
local function at(L, k) return H.clamp((k - 1 + L.from + 0.3) / L.den, 0, 1) end
local function which(L, n) return math.max(1, math.floor(n * L.den + 0.02) - L.from + 1) end
local function choose(o, p, id, x, y, w, L, tip, what)
  local dl, tr, i = o.dl, o.tr, o.i
  local cur = which(L, F.played(tr, i, p))
  local s = L[cur] or FC.clean((select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, ""))))   -- (one of a newer version)
  local hit, hov = D.nhit(id, x, y, w, 18, tip)
  if D.tmark then D.tmark(tr, i, p, id, what, dl) end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 18, hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
  text(dl, x + 7, y + 3, s, L.dim and 0xD0D0D0FF or o.col, true, 11)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 12, y + 7, x + w - 5, y + 7, x + w - 8.5, y + 11, 0x8A8A8AFF)
  if hit then r.ImGui_OpenPopup(ctx, id .. "m") end
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    for k, t in ipairs(L) do if U.mi(t, nil, k == cur) then M.tset(tr, i, p, at(L, k), what) end end
    r.ImGui_EndPopup(ctx)
  end
  return cur
end
local function row(o, p, id, x, y, w, L, tip, what)  -- (the same as keys beside each other)
  local cur = which(L, F.played(o.tr, o.i, p))
  for k, s in ipairs(L) do key(o.dl, o.tr, o.i, p, id .. k, x + (k - 1) * (w + 2), y, w, s, k == cur, at(L, k), tip, what, o.col) end
end
-- a time: its own ms, or steps of the song
local function time(o, P, s, n, m, L)
  local sy = which(SYNC, o.now(P[s]))
  if sy <= 1 then return o.v(m), false end
  local k = math.min(#L, which(L, o.now(P[n])))
  return 60000 / SN.bpm() * 2 ^ (k - 1) / 16 * (sy == 3 and 1.5 or sy == 4 and 2 / 3 or 1), true, L[k] .. (sy == 3 and " ." or sy == 4 and " T" or "")
end
local function drag_time(o, P, s, n, m, L, a, dx, gw)
  if o.get(P[s]) * 4 >= 1.98 then
    a.k = H.clamp((a.k or which(L, F.get_norm(o.tr, o.i, P[n]))) + dx / 24, 1, #L)
    F.set_norm(o.tr, o.i, P[n], at(L, math.floor(a.k + 0.5)))
  else
    a.t = H.clamp((a.t or F.get_norm(o.tr, o.i, P[m])) + dx / gw * 0.5, 0, 1)
    F.set_norm(o.tr, o.i, P[m], a.t)
  end
end
local function ruler(dl, W, sync, x0, y0, y1, px, gw)
  local beat = 60000 / SN.bpm()
  local st = sync and beat or 50
  while gw * st / W < 34 do st = st * 2 end
  for k = 1, math.floor(W / st) do
    local lx = px(k * st)
    r.ImGui_DrawList_AddLine(dl, lx, y0, lx, y1, 0xFFFFFF0C, 1)
    if k % 2 == 0 then
      text(dl, lx + 3, y1 - 14, sync and ("%g"):format(k * st / beat + 1) or st * k < 1000 and ("%.0f"):format(st * k) or ("%.3gs"):format(st * k / 1000), 0xFFFFFF40, false, 10)
    end
  end
end

---------------- Supermassive
-- a mode: how many times the time one echo takes, dB per echo at 50 %; or the levels of its echoes one by one
VH.MASS = { { 1, 3 }, { 1, 1.3, { -7, -1, -15, -5, -26, -8, -34, -11, -26, -13, -24, -16, -23, -18, -24, -20 } },
  { 1, 2, { -11, -4, -12, -9, -19, -19, -13, -12, -13, -16, -19, -22, -26, -31, -35, -40 } },
  { 1, 0.9, { -32, -17, -8, -6, -20, -10, -36, -13, -14, -38, -17, -14, -17, -27, -25, -18 } },
  { 1, 1, { -21, -7, -5, -12, -10, -10, -9, -13, -14, -16, -20, -25, -21, -19, -20, -20 } },
  { 1, 0.8, { -49, -27, -13, -6, -8, -15, -11, -10, -16, -15, -12, -16, -19, -19, -15, -14 } },
  { 1, 3 }, { 1, 3 }, { 8, 6.5 }, { 4, 6.5 }, { 2, 3.4 }, { 1, 3.4 }, { 4, 6.5 }, { 8, 6.5 }, { 1, 3.4 }, { 1, 3 }, { 1, 3.4 }, { 4, 7 }, { 8, 7 }, { 1, 3.4 }, { 1, 3.4 } }
VH.MASS[22] = VH.MASS[4]
local MMODES = { from = 1, den = 24, "Gemini", "Hydra", "Centaurus", "Sagittarius", "Great Annihilator", "Andromeda", "Lyra", "Capricorn", "Triangulum", "Large Magellanic Cloud",
  "Cirrus Major", "Cirrus Minor", "Cassiopeia", "Orion", "Aquarius", "Pisces", "Scorpio", "Libra", "Leo", "Virgo", "Pleiades", "Polaris" }
add({ id = "valhallasupermassive", kind = "valhalla", pic = "mass", pw = 280, w = 536, cols = 5, name = "SUPERMASSIVE", col = VIOLET,
  p = { mix = "Mix", sync = "DelaySync", note = "DelayNote", ms = "Delay_Ms", warp = "DelayWarp", clr = "Clear", fb = "Feedback", dens = "Density", wid = "Width",
    lc = "LowCut", hc = "HighCut", rate = "ModRate", dep = "ModDepth", mode = "Mode" },
  rows = { { { "ms", "Time", "light", 0.5 }, { "fb", "Feedb", "light", 0.5 }, { "warp", "Warp", "light", 0 }, { "dens", "Density", "light", 0 }, { "wid", "Width", "mid", 1, true } },
    { { "mix", "Mix", "mid", 0.5 }, { "lc", "Lo cut", "dark", 0, nil, 2 }, { "hc", "Hi cut", "dark", 1, nil, 2 }, { "rate", "Rate", "dark", 0.2738 }, { "dep", "Depth", "dark", 0.5 } } } })
function VH.mass(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL = o.tr, o.i, c.p, o.col
  local T, sync, nt = time(o, P, "sync", "note", "ms", NOTES7)
  T = math.max(T, 2)
  local fb, warp, dens = o.now(P.fb), o.now(P.warp), o.now(P.dens)
  local md = which(MMODES, o.now(P.mode))
  local E = VH.MASS[md] or VH.MASS[1]
  local step = T * E[1]
  local drop = fb < 0.004 and 90 or E[2] * -math.log(fb, 2)       -- (dB an echo loses)
  local want = step * H.clamp(48 / math.max(drop, 0.01), E[1] > 1 and 2.6 or 4.6, E[3] and 16 or 20)
  local W = 250
  while W < want do W = W * 1.5 end
  c.W = (c.W or W) + (W - (c.W or W)) * 0.2
  if math.abs(c.W - W) < W * 0.004 then c.W = W end
  W = c.W
  local gw = x1 - x0 - 12
  local function px(t) return x0 + 6 + gw * t / W end
  local base, top = y1 - 18, y0 + 30
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  ruler(dl, W, sync, x0, y0, y1, px, gw)
  r.ImGui_DrawList_AddLine(dl, x0, base, x1, base, 0xFFFFFF20, 1)
  local N = 134
  local ky, now = ("%.2f %.4f %.4f %.4f %d %.2f"):format(T, fb, warp, dens, md, W), r.time_precise()
  if c.mk ~= ky and now > (c.mt or 0) + 0.07 then c.mk, c.mt = ky, now end   -- (modulated: 14 times a second is enough)
  local lv = SN.line(c, 1, c.mk, N, function(n)
    -- each echo is the one before it, sent through the eight taps again (and smeared by Density)
    local q, bin, taps = math.exp(-0.86 * warp ^ 3.3), W / n, {}
    for j = 0, 7 do taps[j + 1] = step * q ^ j / bin end
    local cur, sum, lo, hi = { [0] = 1 }, {}, 0, 0  -- (cur: filled from lo to hi)
    for k = 0, n - 1 do sum[k] = 0 end
    for e = 1, 40 do
      local dB = E[3] and (E[3][e] or E[3][16] - E[2] * (e - 16)) + e * (E[2] - drop) + 6 or -(e - 1) * drop
      if dB < -52 then break end
      local nx, a, z1 = {}, n, -1
      for k = 0, n do nx[k] = 0 end
      local plain = warp < 0.004 and dens < 0.004    -- (one sharp echo at a time)
      if plain then
        local z = math.floor(e * step / bin + 0.5)
        if z < n then nx[z], a, z1 = 1, z, z end
      end
      for j = plain and 9 or 1, 8 do
        local z0 = math.floor(taps[j])
        local f = taps[j] - z0
        local g0, g1 = (1 - f) / 8, f / 8
        local top = math.min(hi, n - 1 - z0)
        if top >= lo then
          for b = lo, top do
            local v, z = cur[b], b + z0
            nx[z] = nx[z] + v * g0
            nx[z + 1] = nx[z + 1] + v * g1
          end
          a, z1 = math.min(a, lo + z0), math.max(z1, math.min(n - 1, top + z0 + 1))
        end
      end
      if z1 < 0 then break end
      local rad = e > 1 and dens * step / bin * 0.28 or 0
      if rad > 0.6 then                              -- (a running mean)
        local m, bl, q2 = math.ceil(rad), {}, 0
        local w = 2 * m + 1
        for b = a, math.min(z1, a + m - 1) do q2 = q2 + nx[b] end
        for b = 0, n do bl[b] = 0 end
        for b = a, z1 do
          q2 = q2 + (b + m <= z1 and nx[b + m] or 0) - (b - m - 1 >= a and nx[b - m - 1] or 0)
          bl[b] = q2 / w
        end
        nx = bl
      end
      local g = 10 ^ (dB / 10)
      for b = a, z1 do sum[b] = sum[b] + nx[b] * g end
      cur, lo, hi = nx, a, z1
    end
    for k = 0, n - 1 do sum[k] = sum[k] > 0 and H.clamp(1 + 10 * math.log(sum[k], 10) / 48, 0, 1) or 0 end
    return sum
  end)
  local bw = gw / N
  local ca, cb = al(COL, 0.95), al(COL, 0.22)
  for k = 0, N - 2 do
    if lv[k] > 0.012 then
      local x, y = x0 + 6 + k * bw, base - lv[k] * (base - top)
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, x, y, x + math.max(1, bw - 0.7), base, ca, ca, cb, cb)
      r.ImGui_DrawList_AddRectFilled(dl, x, y - 1, x + math.max(1, bw - 0.7), y + 0.7, o.live and 0xF1EDFFFF or 0xA0A0A0FF)
    end
  end
  local s = nt and nt .. "   " .. msfmt(T) or msfmt(T)
  text(dl, x0 + 9, y0 + 6, s, COL, true, 13)
  local s2 = fb > 0.995 and "for ever" or fb < 0.004 and "one echo" or ("%.0f %%"):format(fb * 100)
  text(dl, x1 - 8 - tw(s2, false, 11), y0 + 7, s2, 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "The echoes of one click over time, 48 dB high: when they come and how fast they go\nWarp spreads them, Density smears them (the smear is only roughly so)\nDrag left / right: time, up / down: feedback (Shift: fine)", "Supermassive", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { q = F.get_norm(tr, i, P.fb) }; S.fcsyn = a end
    if dx ~= 0 then drag_time(o, P, "sync", "note", "ms", NOTES7, a, dx, gw) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / (y1 - y0), 0, 1); F.set_norm(tr, i, P.fb, a.q) end
  end)
end
function VH.mass_top(o, c, dl, x, y, w)
  local P = c.p
  choose(o, P.mode, "##fvmo", x, y, 146, MMODES, "Mode: how the echoes are built", "mode")
  choose(o, P.sync, "##fvsy", x + 149, y, 66, SYNC, "The time in ms, or in steps of the song", "delay sync")
  local on = o.get(P.clr) >= 0.5                     -- (every change of it empties the plug-in)
  if D.nbtn(dl, "##fvcl", x + w - 44, y + 22, 44, 18, "CLEAR", false, o.col, "Silence: empties all echoes") then M.tset(o.tr, o.i, P.clr, on and 0 or 1, "clear the echoes") end
end
function VH.mass_swap(o, c, k) if k == "ms" and which(SYNC, o.get(c.p.sync)) > 1 then return "note", "Note", 0.2857 end end

---------------- the reverbs: how they die away
local function lin(t, x)                             -- (a scale from its measured points)
  local n = #t / 2
  for k = 1, n - 1 do
    if x <= t[k * 2 + 1] or k == n - 1 then
      local a, b, c, d = t[k * 2 - 1], t[k * 2], t[k * 2 + 1], t[k * 2 + 2]
      return H.clamp(b + (d - b) * (x - a) / (c - a), 0, 1)
    end
  end
end
local PLATE_D = { 0.5, 0, 3, 0.5, 4.2, 0.6, 5.3, 0.7, 8, 0.8, 15.7, 0.9, 30, 1 }
local VMODES = { from = 1, den = 24, "Concert Hall", "Plate", "Room", "Chamber", "Random Space", "Chorus Space", "Ambience", "Bright Hall", "Sanctuary", "Dirty Hall", "Dirty Plate",
  "Smooth Plate", "Smooth Room", "Smooth Random", "Nonlin", "Chaotic Chamber", "Chaotic Hall", "Chaotic Neutral", "Cathedral", "Palace", "Chamber1979", "Hall1984" }
add({ id = "valhallavintageverb", kind = "valhalla", pic = "hall", pw = 244, w = 616, cols = 8, name = "VINTAGE VERB", col = VIOLET,
  p = { mix = "Mix", pre = "PreDelay", dec = "Decay", size = "Size", att = "Attack", bm = "BassMult", bx = "BassXover", hi = "HighShelf", hf = "HighFreq", ed = "EarlyDiffusion",
    ld = "LateDiffusion", rate = "ModRate", dep = "ModDepth", hc = "HighCut", lc = "LowCut", colr = "ColorMode", mode = "ReverbMode" },
  rows = { { { "pre", "Pre", "light", 0.25 }, { "dec", "Decay", "light", 0.4205 }, { "size", "Size", "light", 1 }, { "att", "Attack", "light", 0.5 }, { "bm", "Bass x", "mid", 0.623 },
      { "bx", "Bass Hz", "dark", 0.3811 }, { "hi", "Highs", "mid", 0 }, { "hf", "High Hz", "dark", 0.5 } },
    { { "mix", "Mix", "mid", 1 }, { "lc", "Lo cut", "dark", 0 }, { "hc", "Hi cut", "dark", 0.5905 }, { "ed", "Early", "light", 1 }, { "ld", "Late", "light", 1 }, { "rate", "Rate", "dark", 0.2455 },
      { "dep", "Depth", "dark", 0.38 } } },
  hall = function(o, P)
    local a = o.now(P.att)
    return { pre = o.v("pre"), dec = o.v("dec") / 1000, low = o.v("bm"), high = 0.4 + 0.6 * math.exp(o.v("hi") / 3.6), att = 15 + 330 * a * a }
  end,
  dnorm = function(d) return H.clamp((math.max(0, d - 0.2) / 69.8) ^ (1 / 3.36), 0, 1) end })
add({ id = "valhallaroom", kind = "valhalla", pic = "hall", pw = 244, w = 616, cols = 8, name = "VALHALLA ROOM", col = VIOLET,
  p = { mix = "mix", pre = "predelay", dec = "decay", hc = "HiCut", bal = "earlyLateMix", ls = "lateSize", lx = "lateCross", lr = "lateModRate", ld = "lateModDepth", bm = "RTBassMultiply",
    bx = "RTXover", hi = "RTHighMultiply", hf = "RTHighXover", es = "earlySize", ex = "earlyCross", er = "earlyModRate", edp = "earlyModDepth", send = "earlySend", diff = "diffusion",
    mode = "type", space = "space", lc = "LoCut" },
  rows = { { { "ls", "Size", "light", 0.5 }, { "lx", "Cross", "light", 1 }, { "bm", "Bass x", "mid", 1 / 3 }, { "bx", "Bass Hz", "dark", 0.0909, nil, 2 }, { "hi", "High x", "mid", 0.4444 },
      { "hf", "High Hz", "dark", 0.5302, nil, 2 }, { "lr", "Rate", "dark", 0.0909, nil, 2 }, { "ld", "Depth", "dark", 0.5 } },
    { { "mix", "Mix", "mid", 1 }, { "bal", "Balance", "mid", 0.5 }, { "pre", "Pre", "light", 0.02, nil, 3 }, { "dec", "Decay", "light", 0.019, nil, 3 }, { "lc", "Lo cut", "dark", 0, nil, 2 },
      { "hc", "Hi cut", "dark", 0.5302, nil, 2 }, { "diff", "Diffus", "light", 1 }, { "space", "Space", "light", 0 } } },
  early = { { "es", "Size", "light", 0.029, nil, 3 }, { "ex", "Cross", "light", 0.1 }, { "er", "Rate", "dark", 0.0909, nil, 2 }, { "edp", "Depth", "dark", 0 }, { "send", "Send", "mid", 0 } },
  hall = function(o, P)
    return { pre = o.v("pre"), dec = o.v("dec"), low = o.v("bm"), high = o.v("hi"), att = 40, early = o.v("es"), bal = o.now(P.bal) }
  end,
  dnorm = function(d) return H.clamp((d - 0.1) / 99.9, 0, 1) end })
add({ id = "valhallaplate", kind = "valhalla", pic = "hall", pw = 234, w = 531, cols = 6, name = "VALHALLA PLATE", col = VIOLET,
  p = { mix = "Mix", pre = "PreDelay", dec = "Decay", size = "Size", wid = "Width", rate = "ModRate", dep = "ModDepth", bx = "LowEQFreq", bg = "LowEQGain", hf = "HighEQFreq", hi = "HighEQGain", mode = "Type" },
  rows = { { { "pre", "Pre", "light", 0 }, { "dec", "Decay", "light", 0.5 }, { "size", "Size", "light", 0.5 }, { "wid", "Width", "mid", 0.5 }, { "rate", "Rate", "dark", 0.3653 }, { "dep", "Depth", "dark", 0 } },
    { { "mix", "Mix", "mid", 1 }, { "bx", "Low Hz", "dark", 0.3488 }, { "bg", "Low", "mid", 0.5, true }, { "hf", "High Hz", "dark", 0.5 }, { "hi", "High", "mid", 0.5, true } } },
  hall = function(o, P)                              -- (its highs always go sooner: about 0.45 of the time at 10 kHz)
    return { pre = o.v("pre"), dec = o.v("dec"), low = 1, high = 0.45, att = 26, lowg = o.v("bg"), highg = o.v("hi") }
  end,
  dnorm = function(d) return lin(PLATE_D, d) end })
local HMODE = { valhallavintageverb = VMODES,
  valhallaroom = { from = 1, den = 12, "Large Room", "Medium Room", "Bright Room", "Large Chamber", "Dark Room", "Dark Chamber", "Dark Space", "Nostromo", "Narcissus", "Sulaco", "LV-426", "Dense Room" },
  valhallaplate = { from = 1, den = 24, "Chrome", "Steel", "Cobalt", "Brass", "Copper", "Aluminum", "Unobtanium", "Osmium", "Adamantium", "Titanium", "Radium", "Lithium" } }
function VH.hall(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, map = o.tr, o.i, c.p, o.col, c.map
  local q = map.hall(o, P)
  local mix = o.now(P.mix)
  local gw, gh, TT = x1 - x0, y1 - y0, 40
  local function px(t) return x0 + gw * (math.max(0, t) / TT) ^ (1 / 3) end
  local function py(d) return y0 + gh * (18 - d) / 78 end
  local t0, ta = q.pre / 1000, (q.pre + q.att) / 1000
  local late = q.bal and (q.bal < 0.002 and -90 or 20 * math.log(math.min(1, q.bal * 2), 10)) or 0
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  local marks = { { 0.1, "0.1 s" }, { 1, "1 s" }, { 4, "4 s" }, { 16, "16 s" } }
  for _, e in ipairs(marks) do r.ImGui_DrawList_AddLine(dl, px(e[1]), y0, px(e[1]), y1, 0xFFFFFF12, 1) end
  for d = -40, 0, 20 do r.ImGui_DrawList_AddLine(dl, x0, py(d), x1, py(d), 0xFFFFFF0A, 1) end
  local N = 64
  local function tail(id, mult, g)
    local D60 = math.max(0.05, q.dec * mult)
    return SN.line(c, id, ("%.4f %.4f %.4f %.2f %.1f %.1f %.1f"):format(t0, ta, D60, g, x0, y0, gw * 9999 + gh), N, function(n)
      local t, a, b = {}, px(t0), px(ta)
      for k = 0, 9 do                                -- (up)
        t[k * 2 + 1], t[k * 2 + 2] = a + (b - a) * k / 9, math.min(y1 + 6, py(-60 + (60 + g) * math.sin(k / 9 * math.pi / 2)))
      end
      for k = 10, n - 1 do                           -- (and down)
        local x = b + (x1 + 4 - b) * (k - 9) / (n - 10)
        t[k * 2 + 1], t[k * 2 + 2] = x, math.min(y1 + 6, py(g - 60 * (((x - x0) / gw) ^ 3 * TT - ta) / D60))
      end
      return t
    end)
  end
  local mid = tail(1, 1, late)
  local lows = (math.abs(q.low - 1) > 0.02 or q.lowg and math.abs(q.lowg) > 0.1) and tail(2, q.low, late + (q.lowg or 0))
  local highs = (q.high < 0.98 or q.highg and math.abs(q.highg) > 0.1) and tail(3, q.high, late + (q.highg or 0))
  light(dl, mid, N, y1, COL, 0.34, 0.03)
  if highs then light(dl, highs, N, y1, COL, 0.36, 0.05) end
  for k = 10, N - 1 do                              -- (its many echoes, at random: only to look at)
    local y = mid[k * 2 + 2]
    if y < y1 - 2 then
      local h = (y1 - y) * (0.35 + 0.65 * SN.RND[k])
      r.ImGui_DrawList_AddLine(dl, mid[k * 2 + 1], y1 - h, mid[k * 2 + 1], y1, al(COL, 0.22), 1)
    end
  end
  if q.early and q.bal < 0.998 then                 -- (Room's early part)
    local e = 20 * math.log(math.min(1, (1 - q.bal) * 2), 10)
    local a, b = px(t0 + 0.0015), px((q.pre + q.early) / 1000)
    for k = 0, 8 do
      local x = a + (b - a) * k / 8
      local y = math.min(y1, py(e - 10 * SN.RND[k + 20]))
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, x - 1.3, y, x + 1.3, y1, 0xFFFFFFD0, 0xFFFFFFD0, al(COL, 0.2), al(COL, 0.2))
    end
  end
  if mix < 0.995 then                               -- (the sound itself)
    local y = math.min(y1, py(20 * math.log(1 - mix, 10)))
    r.ImGui_DrawList_AddRectFilled(dl, x0 + 3, y, x0 + 6, y1, 0xB8B8B8D0, 1)
  end
  if lows then poly(dl, lows, N, 0xFFB52ECC, 1.3) end
  if highs then poly(dl, highs, N, al(COL, 0.85), 1.3) end
  glow(dl, mid, N, COL, o.live and 0xF1EDFFFF or 0x9A9A9AFF)
  for _, e in ipairs(marks) do text(dl, px(e[1]) + 3, y1 - 15, e[2], 0xFFFFFF80, false, 10) end
  local ex = H.clamp(px(q.dec + ta), x0 + 7, x1 - 7)
  spot(dl, ex, H.clamp(py(late - 60), y0 + 8, y1 - 8), COL)
  local s = ("%.2f s"):format(q.dec)
  text(dl, x1 - 8 - tw(s, true, 13), y0 + 5, s, COL, true, 13)
  local s2 = q.pre >= 0.5 and ("after %.0f ms"):format(q.pre) or nil
  if s2 then text(dl, x1 - 8 - tw(s2, false, 11), y0 + 21, s2, 0xFFFFFF90, false, 11) end
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "How it dies away: 60 dB down, the time gets longer to the right\nBright line: the middle, thin line: the highs, yellow: the lows. Where it starts and how fast it comes up is roughly so\nDrag left / right: decay, up / down: "
    .. (q.highg and "the highs" or "how long the highs last") .. " (Shift: fine)", "reverb", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { x = ex - x0, q = F.get_norm(tr, i, P.hi) }; S.fcsyn = a end
    if dx ~= 0 then
      a.x = H.clamp(a.x + dx, 1, gw)
      F.set_norm(tr, i, P.dec, map.dnorm((a.x / gw) ^ 3 * TT - ta))
    end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / gh, 0, 1); F.set_norm(tr, i, P.hi, a.q) end
  end)
end
local AGES = { from = 1, den = 3, "70s", "80s", "NOW" }
function VH.hall_top(o, c, dl, x, y, w)
  local P = c.p
  choose(o, P.mode, "##fvmo", x, y, 126, HMODE[c.map.id], "Which reverb", "reverb mode")
  if P.colr then row(o, P.colr, "##fvco", x + 134, y, 38, AGES, "Colour: 1970s dark and noisy, 1980s brighter, now: clean", "reverb colour") end
  if c.map.early then
    local e = FC.sel[o.guid] == "early"
    if D.nbtn(dl, "##fvla", x + 134, y, 48, 18, "LATE", not e, o.col, "The upper knobs: the late reverb") then FC.sel[o.guid] = nil end
    if D.nbtn(dl, "##fvea", x + 184, y, 48, 18, "EARLY", e, o.col, "The upper knobs: the early reflections") then FC.sel[o.guid] = "early" end
  end
end

---------------- Delay
local DMODES = { from = 1, den = 24, "Tape", "HiFi", "BBD", "Digital", "Ghost", "Pitch", "RevPitch", "BBDuck", "Clarity", "DuckTape", "PitchDuck", "LoFi", "Quartz", "PhaserDDL", "RichPitch", "ChromeTape", "Analog" }
local STYLES = { from = 0, den = 5, "Single", "Dual", "Ratio", "PingPong", "Quad" }
add({ id = "valhalladelay", kind = "valhalla", pic = "echo", pw = 270, w = 640, cols = 8, name = "VALHALLA DELAY", col = VIOLET,
  p = { mix = "Mix", style = "DelayStyle", sync = "DelayLSync", note = "DelayLNote", ms = "DelayL_Ms", rsync = "DelayRSync", rnote = "DelayRNote", rms = "DelayR_Ms", spread = "DelaySpread",
    space = "DelaySpacing", ratio = "DelayRatio", swell = "RepeatSwell", ta = "TapA", tb = "TapB", tc = "TapC", td = "TapD", fb = "Feedback", wid = "Width", drive = "DriveIn", age = "Age",
    diff = "Diffusion", dsize = "DiffSize", lc = "LowCut", hc = "HighCut", rate = "ModRate", dep = "ModDepth", wow = "Wow", flut = "Flutter", fsh = "FreqShift", fdet = "FreqDetune",
    psh = "PitchShift", pdet = "PitchDetune", mode = "Mode", era = "Era", duck = "Ducking" },
  rows = { { { "ms", "Time", "light", 0.3 }, { "rms", "Right", "light", 0.3 }, { "fb", "Feedb", "light", 0.35 }, { "wid", "Width", "mid", 1, true }, { "drive", "Drive", "light", 0 }, { "age", "Age", "light", 0.5 },
      { "diff", "Diffus", "light", 0 }, { "dsize", "D size", "dark", 1 } },
    { { "mix", "Mix", "mid", 0.5 }, { "lc", "Lo cut", "dark", 0, nil, 2 }, { "hc", "Hi cut", "dark", 1, nil, 2 }, { "rate", "Rate", "dark", 0.2738 }, { "dep", "Depth", "dark", 0.5 }, { "wow", "Wow", "dark", 0.5 },
      { "flut", "Flutter", "dark", 0.5 }, { "duck", "Duck", "mid", 0 } } } })
-- Quad: where its first three taps lie, left and right, for Spacing -100, -50, 0, 50 and 100 %
VH.QUAD = { { 1, 1, 1, 1, 1, 1 }, { 0.537, 0.803, 0.933, 0.393, 0.67, 0.863 }, { 0.25, 0.5, 0.75, 0.25, 0.5, 0.75 }, { 0.13, 0.313, 0.587, 0.187, 0.403, 0.673 }, { 0.073, 0.207, 0.47, 0.147, 0.337, 0.613 } }
function VH.echoes(o, P, st, T, R, fb, W)            -- (time, left, right; each as loud as it comes)
  local t = {}
  local function put(a, l, q) if a <= W * 1.05 and #t < 90 and math.max(l, q) > 0.006 then t[#t + 1] = { a, l, q } end end
  if st == 1 then
    for k = 1, 30 do put(k * T, fb ^ (k - 1), fb ^ (k - 1)) end
  elseif st == 2 then
    for k = 1, 30 do put(k * T, fb ^ (k - 1), 0) put(k * R, 0, fb ^ (k - 1)) end
  elseif st == 3 then                                -- (both sides feed both: every order of the two times)
    local a = 0.632 * fb
    for m = 0, 7 do
      local bin = 1
      for n = 0, 7 - m do
        local v = bin * a ^ (m + n)
        put(T * (1 + m) + R * n, v, 0)
        put(R * (1 + m) + T * n, 0, v)
        bin = bin * (m + n + 1) / (n + 1)
      end
    end
  elseif st == 4 then
    for k = 0, 20 do put(T + k * (T + R), fb ^ (2 * k), 0) put((k + 1) * (T + R), 0, 0.9 * fb ^ (2 * k)) end
  else
    local z = H.clamp(o.now(P.space) * 4, 0, 4)
    local a = math.min(3, math.floor(z))
    local A, B, f = VH.QUAD[a + 1], VH.QUAD[a + 2], z - a
    for e = 0, 15 do
      local g = fb ^ e
      for j, k in ipairs({ P.ta, P.tb, P.tc, P.td }) do
        if o.now(k) >= 0.5 then
          local l = j == 4 and 1 or A[j] + (B[j] - A[j]) * f
          local q = j == 4 and 1 or A[j + 3] + (B[j + 3] - A[j + 3]) * f
          if e % 2 == 1 then put((e + l) * T, g * 1.4, 0) else put((e + l) * T, g, 0) put((e + q) * T, 0, g) end
        end
      end
    end
  end
  return t
end
function VH.echo(o, c, dl, x0, y0, x1, y1)
  local tr, i, P, COL, live = o.tr, o.i, c.p, o.col, o.live
  local st = math.min(5, which(STYLES, o.now(P.style)))
  local T, sync, nt = time(o, P, "sync", "note", "ms", NOTES10)
  T = math.max(T, 1)
  local R = T
  if st == 2 or st == 4 then R = math.max(1, (time(o, P, "rsync", "rnote", "rms", NOTES10))) elseif st == 3 then R = T * math.max(1, o.v("ratio")) / 100 end
  local fb, mix, wid = math.min(1, o.now(P.fb) * 2), o.now(P.mix), o.now(P.wid) * 2 - 1
  local ne = fb > 0.995 and 8 or fb < 0.01 and 1 or H.clamp(math.ceil(math.log(0.01) / math.log(fb)) + 1, 1, 8)
  local want, W = (st == 4 and (T + R) / 2 or math.max(T, R)) * (math.max(st == 5 and 2 or 3, ne) + 0.6), 250
  while W < want do W = W * 1.5 end
  c.W = (c.W or W) + (W - (c.W or W)) * 0.2
  local gw, mid = x1 - x0 - 30, (y0 + y1) / 2 + 4
  local hh = (y1 - y0) / 2 - 24
  local function px(t) return x0 + 8 + gw * t / c.W end
  local function lv(a) return a < 1e-4 and 0 or H.clamp(1 + 20 * math.log(a, 10) / 42, 0, 1) end
  r.ImGui_DrawList_PushClipRect(dl, x0, y0, x1, y1, true)
  ruler(dl, c.W, sync, x0, y0, y1, px, gw)
  r.ImGui_DrawList_AddLine(dl, x0, mid, x1, mid, 0xFFFFFF26, 1)
  local function bar(t, l, q, col, w2)
    local bx = px(t)
    for s, a in ipairs({ l, q }) do
      local z = lv(a) * hh
      if z > 0.5 then
        local e = s == 1 and mid - z or mid + z
        local ya, yb = math.min(mid, e), math.max(mid, e)
        local ca, cb = al(col, s == 1 and 0.18 or 0.04), al(col, s == 1 and 0.04 or 0.18)
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, bx - 7, ya, bx + 7, yb, ca, ca, cb, cb)
        r.ImGui_DrawList_AddRectFilled(dl, bx - w2, ya, bx + w2, yb, al(col, 0.9), 2)
        r.ImGui_DrawList_AddCircleFilled(dl, bx, e, w2 + 1.5, live and 0xFFFFFFFF or 0xB0B0B0FF, 12)
      end
    end
  end
  bar(0, 1 - mix, 1 - mix, 0xB8B8B8FF, 1.5)
  local u, v = (1 + wid) / 2, (1 - wid) / 2         -- (Width: how much stays on its own side)
  local thin = (st == 5 or st == 3) and 1.4 or 2
  for _, e in ipairs(VH.echoes(o, P, st, T, R, fb, c.W)) do
    bar(e[1], mix * math.sqrt(e[2] ^ 2 * u + e[3] ^ 2 * v), mix * math.sqrt(e[3] ^ 2 * u + e[2] ^ 2 * v), COL, thin)
  end
  text(dl, x0 + 20, y0 + 5, nt and nt .. "   " .. msfmt(T) or msfmt(T), COL, true, 13)
  if R ~= T or st == 2 or st == 4 then local s = "right " .. msfmt(R) text(dl, x1 - 18 - tw(s, false, 11), y0 + 7, s, 0xFFFFFF90, false, 11) end
  text(dl, x1 - 13, mid - 15, "L", 0xFFFFFF50, true, 10)
  text(dl, x1 - 13, mid + 4, "R", 0xFFFFFF50, true, 10)
  r.ImGui_DrawList_PopClipRect(dl)
  dragpad("##fsnp", x0, y0, x1, y1, "The sound, then its echoes: left up, right down, 42 dB high\nDrag left / right: time, up / down: feedback (Shift: fine)\nThe colour of the mode, Diffusion and Duck are not in the picture", "delay", function(dx, dy)
    local a = S.fcsyn
    if not a then a = { q = F.get_norm(tr, i, P.fb) }; S.fcsyn = a end
    if dx ~= 0 then drag_time(o, P, "sync", "note", "ms", NOTES10, a, dx, gw) end
    if dy ~= 0 then a.q = H.clamp(a.q - dy / (y1 - y0) / 2, 0, 1); F.set_norm(tr, i, P.fb, a.q) end
  end)
end
function VH.echo_top(o, c, dl, x, y, w)
  local P = c.p
  choose(o, P.mode, "##fvmo", x, y, 104, DMODES, "Mode: the kind of delay", "delay mode")
  local st = choose(o, P.style, "##fvst", x + 107, y, 82, STYLES, "Style: how left and right echo", "delay style")
  choose(o, P.sync, "##fvsy", x + 192, y, 70, SYNC, "The time in ms, or in steps of the song", "delay sync")
  if st == 2 or st == 4 then choose(o, P.rsync, "##fvsr", x + 265, y, 70, SYNC, "The right side's time in ms, or in steps of the song", "delay sync right") end
  row(o, P.era, "##fver", x, y + 22, 61, THREE, "Era: past (worn and noisy), present, future (clean)", "delay era")
  if st == 5 then
    for k, q in ipairs({ { P.ta, "A" }, { P.tb, "B" }, { P.tc, "C" }, { P.td, "D" } }) do
      local on = o.get(q[1]) >= 0.5
      key(dl, o.tr, o.i, q[1], "##fvtp" .. k, x + 192 + (k - 1) * 22, y + 22, 20, q[2], on, on and 0 or 1, "Tap " .. q[2] .. ": on / off", "tap " .. q[2], o.col)
    end
    local sw = o.get(P.swell) >= 0.5
    key(dl, o.tr, o.i, P.swell, "##fvsw", x + 284, y + 22, 51, "SWELL", sw, sw and 0 or 1, "Swell or Repeat: how the four taps come back", "swell", o.col)
  end
end
local RIGHT = { { "spread", "Spread", 0.5, true }, nil, { "ratio", "Ratio", 0.6141 }, nil, { "space", "Spacing", 0.5, true } }
local TUNED = { [5] = "f", [6] = "p", [7] = "p", [11] = "p", [15] = "p" }
function VH.echo_swap(o, c, k)
  local P = c.p
  if k == "ms" and which(SYNC, o.get(P.sync)) > 1 then return "note", "Note", 0.2 end
  if k == "rms" then
    local e = RIGHT[which(STYLES, o.get(P.style))]
    if e then return e[1], e[2], e[3], e[4] end
    if which(SYNC, o.get(P.rsync)) > 1 then return "rnote", "Note R", 0.2 end
  end
  local t = (k == "wow" or k == "flut") and TUNED[which(DMODES, o.get(P.mode))]
  if t then
    if k == "wow" then return t == "f" and "fsh" or "psh", "Shift", 0.5, true end
    return t == "f" and "fdet" or "pdet", "Detune", t == "f" and 0.58 or 0.5, true
  end
end

---------------- the presets of Valhalla and FabFilter themselves (2026-12-30)
-- REAPER does not see them, but they are small text files: a name = value for every parameter, 0..1 as REAPER
-- counts it. So they are read here and the parameters set. Which one is on is kept in the track (undo takes the
-- name back too); the plug-in's own window does not know, and keeps the name it had
local VP = { trees = {}, vals = {}, open = {}, seen = {}, diff = {}, busy = {} }
FC.VP = VP
VP.ALIAS = { HighCut = "HiCut" }                     -- (ValhallaRoom's older presets)
VP.SKIP = { pluginVersion = true, presetName = true, version = true, encoding = true, Clear = true }
VP.MIX = { Mix = true, mix = true, wetDry = true }
VP.SYNC = { Delay_Ms = "DelaySync", DelayL_Ms = "DelayLSync", DelayR_Ms = "DelayRSync" }   -- (synced: it sets these itself)
local EXT = "TK Bit Devices"
-- "valhalladelay" for FX i, nil: not one of Valhalla's
VP.plugs = {}
function VP.plug(tr, i)
  local g = r.TrackFX_GetFXGUID(tr, i)
  if not g then return nil end
  local c = VP.plugs[g]
  if c == nil then
    local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    if not ok then return nil end
    id = (id:lower():match("([^/\\]*)$") or "")
    c = id:match("^(valhalla%a+)") or false
    for k in pairs(VP.FF) do if id:find("fabfilter " .. k:lower(), 1, true) == 1 then c = k end end
    VP.plugs[g] = c
  end
  return c or nil
end
---------------- FabFilter's presets (.ffp): the same bar and menu
-- Pro-Q 4 writes text, a name = value; Pro-C 2 and Pro-L 2 a row of numbers, in the order of their parameters. The values
-- are in the plug-in's own units, and every one runs straight from its lowest to its highest (read from what the plug-ins
-- themselves keep in a project, 2026-12-30): { lowest, highest }; false: not the sound (meters, bypass, listening in), left alone
local B1, OC = { 0, 1 }, { 3.32192802, 14.2877128 }
local PM = { -1, 1 }
VP.FF = {
  ["Pro-Q 4"] = { magic = "[Pr", band = {
      { "Used", 0, 1 }, { "Enabled", 0, 1 }, { "Frequency", 3.32192802, 14.8726749 }, { "Gain", -30, 30 }, { "Q", 0, 1 }, { "Shape", 0, 9 }, { "Slope", 0, 10 },
      { "Stereo Placement", 0, 4 }, { "Speakers", 0, 14 }, { "Dynamic Range", -30, 30 }, { "Dynamics Enabled", 0, 1 }, { "Dynamics Auto", 0, 1 }, { "Threshold", 0, 1 },
      { "Attack", 0, 100 }, { "Release", 0, 100 }, { "External Side Chain", 0, 1 }, { "Side Chain Filtering", 0, 1 }, { "Side Chain Low Frequency", OC[1], OC[2] },
      { "Side Chain High Frequency", OC[1], OC[2] }, false, { "Spectral Enabled", 0, 1 }, { "Spectral Density", 0, 100 }, false },
    all = { ["Processing Mode"] = { 552, 0, 2 }, ["Processing Resolution"] = { 553, 0, 4 }, Character = { 554, 0, 2 }, ["Gain Scale"] = { 555, 0, 2 }, ["Output Level"] = { 556, -1, 1 },
      ["Output Pan"] = { 557, -1, 1 }, ["Output Pan Mode"] = { 558, 0, 1 }, ["Output Invert Phase"] = { 560, 0, 1 }, ["Auto Gain"] = { 561, 0, 1 } } },
  ["Pro-C 2"] = { magic = "FC2", row = { [0] = { 0, 7 }, { -60, 0 }, B1, { 0, 72 }, { 0, 60 }, B1, B1, B1, { 0, 20 }, B1, PM, PM, PM, PM, B1, B1, B1, { -36, 36 }, B1, { 0, 3 }, B1,
      { 4.32192802, OC[2] }, { 0, 8 }, B1, B1, { 4.32192802, OC[2] }, { -30, 30 }, B1, { 0, 5 }, B1, { 4.32192802, OC[2] }, { 0, 8 }, false, false, { 0, 2 }, PM, PM, PM, PM, false, { 0, 2 }, B1 } },
  ["Pro-L 2"] = { magic = "FL2", lock = 19, out = 18, row = { [0] = { 0, 30 }, { 0, 7 }, { 0, 5 }, B1, B1, B1, B1, B1, B1, { 0, 5 }, B1, { 0, 5 }, { 0, 3 }, B1, B1, B1, false, false, { -30, 0 } } },
}
local LV = { -36, 36 }
VP.FF["Pro-G"] = { magic = "FPG", row = { [0] = { -60, 0 }, { -30, 0 }, B1, B1, B1, false, B1, B1, B1, { 0, 30 }, B1, B1, LV, PM, LV, PM, B1, B1, B1, false, PM, PM, PM, PM, false, { 0, 2 }, B1, B1, PM, PM, PM, PM },
  also = function(v, add) add(34, v(5) > 4.5 and 1 or 0, B1); if v(5) < 4.5 then add(5, v(5), { 0, 4 }) end end }      -- (Ducking, the sixth style, is a parameter of its own)
VP.FF["Pro-DS"] = { magic = "FPS", row = { [0] = B1, B1, { 0, 24 }, B1, B1, B1, { 0, 15 }, B1, false, B1, B1, B1, false, false, { 0, 2 }, PM, PM, PM, PM } }
-- Pro-R 2 reads text too, and the files of the first Pro-R (a row of 85). What it makes of those was read from the plug-in
-- itself: all 162 that come with it, loaded with its own arrows (2026-12-30)
do
  local HZ, SP = { 3.32192802, 14.8726749 }, { 0, 15 }
  local all = { Space = { 0, 0, 1 }, ["Decay Rate"] = { 1, -1, 1 }, Distance = { 2, 0, 1 }, Brightness = { 3, 0, 1 }, Style = { 4, 0, 2 }, Character = { 5, 0, 1 }, Thickness = { 6, -1, 1 }, ["Stereo Width"] = { 7, 0, 1.2 },
    Ducking = { 8, 0, 48 }, Mix = { 9, 0, 100 }, Freeze = { 11, 0, 1 }, ["Auto Gate"] = { 12, 0, 1000 }, ["Auto Gate Enabled"] = { 13, 0, 1 }, ["Auto Gate Offset"] = { 14, -1, 1 }, ["Auto Gate Sync"] = { 15, 0, 4 },
    Predelay = { 16, 0, 1 }, ["Predelay Offset"] = { 17, -1, 1 }, ["Predelay Sync"] = { 18, 0, 4 }, ["LFE Level"] = { 124, 0, 1 }, ["Center Level"] = { 125, 0, 1 }, ["Top Level"] = { 126, 0, 1 },
    ["Surround Cross Feed"] = { 127, 0, 1 }, ["Input Level"] = { 128, -1, 1 }, ["Input Pan"] = { 129, -1, 1 }, ["Output Level"] = { 130, -1, 1 }, ["Output Pan"] = { 131, -1, 1 } }
  for k, n in ipairs({ "Decay Rate", "Distance", "Brightness", "Character", "Thickness", "Stereo Width", "Ducking", "Mix", "Predelay" }) do all[n .. " Tilt"] = { 114 + k, 0, 1 } end
  local eq = { { "Decay EQ Band ", 19, 7, { { "Used", 0, 1 }, { "Enabled", 0, 1 }, { "Frequency", HZ[1], HZ[2] }, { "Rate", -3, 1 }, { "Q", 0, 1 }, { "Shape", 0, 3 }, { "Speakers", SP[1], SP[2] } } },
    { "Post EQ Band ", 61, 9, { { "Used", 0, 1 }, { "Enabled", 0, 1 }, { "Frequency", HZ[1], HZ[2] }, { "Gain", -30, 30 }, { "Q", 0, 1 }, { "Shape", 0, 4 }, { "Slope", 0, 4 }, { "Stereo Placement", 0, 4 }, { "Speakers", SP[1], SP[2] } } } }
  local OLD = { Space = 0, Brightness = 2, Character = 3, Distance = 4, ["Stereo Width"] = 5, Mix = 6, Predelay = 74, ["Predelay Offset"] = 75, ["Predelay Sync"] = 76, ["Input Level"] = 77 }
  local NEW = { Style = 0, Thickness = 0, Ducking = 0, Freeze = 0, ["Auto Gate"] = 250, ["Auto Gate Enabled"] = 0, ["Auto Gate Offset"] = 0, ["Auto Gate Sync"] = 0, ["LFE Level"] = 0, ["Center Level"] = 0.8, ["Top Level"] = 0.8,
    ["Surround Cross Feed"] = 0.5, ["Input Pan"] = 0, ["Output Level"] = 0, ["Output Pan"] = 0 }      -- (what the first one did not have)
  local function old(s)
    if #s < 12 + 4 * 85 or string.unpack("<I4", s, 9) ~= 85 then return nil end
    local function v(k) return (string.unpack("<f", s, 13 + 4 * k)) end
    local t = { ["Decay Rate"] = v(1) / 2 }
    for n, k in pairs(OLD) do t[n] = v(k) end
    for n, k in pairs(NEW) do t[n] = k end
    for n in pairs(all) do if n:find(" Tilt$") then t[n] = 0.5 end end
    for b = 1, 6 do
      for q, e in ipairs({ { eq[1][1], 8, 5, { "Frequency", "Rate", "Q", "Shape" } }, { eq[2][1], 38, 6, { "Frequency", "Gain", "Q", "Shape", "Slope" } } }) do
        local k0, pre = e[2] + (b - 1) * e[3], e[1] .. b .. " "
        t[pre .. "Used"], t[pre .. "Enabled"] = v(k0) < 1.5 and 1 or 0, math.abs(v(k0) - 1) < 0.5 and 1 or 0
        for k, n in ipairs(e[4]) do t[pre .. n] = v(k0 + k) end
        t[pre .. "Speakers"] = 1
        if q == 2 then t[pre .. "Stereo Placement"] = 2 end
      end
    end
    return t
  end
  VP.FF["Pro-R 2"] = { magic = "[Pr", magic2 = "FPR", lock = 10, out = 9, read = function(s, add, none)
    local t = s:sub(1, 3) == "FPR" and old(s)
    if t == nil then return nil end
    if not t then
      t = {}
      for k, v in (s:match("%[Parameters%](.*)") or ""):gmatch("([^\r\n=]+)=([^\r\n]*)") do t[k] = tonumber(v) end
      if not t.Space then return nil end
    end
    for k, e in pairs(all) do if t[k] then add(e[1], t[k], { e[2], e[3] }) end end
    for _, q in ipairs(eq) do
      for b = 1, 6 do
        local pre, p0 = q[1] .. b .. " ", q[2] + (b - 1) * q[3]
        if (t[pre .. "Used"] or 0) < 0.5 then none(p0)    -- (an unused band: the rest of it does not matter)
        else for k, e in ipairs(q[4]) do if t[pre .. e[1]] then add(p0 + k - 1, t[pre .. e[1]], { e[2], e[3] }) end end end
      end
    end
    return true
  end }
end
-- a file's values: { ff = true, { p = the parameter's number, v = 0..1 }, .. }
function VP.ff_read(s, X)
  local out = { ff = true }
  local function add(p, v, e) out[#out + 1] = { p = p, v = H.clamp((v - e[1]) / (e[2] - e[1]), 0, 1) } end
  if X.read then return X.read(s, add, function(p) out[#out + 1] = { p = p, v = 0 } end) and out or nil end
  if X.row then
    if #s < 12 then return nil end
    local n = string.unpack("<I4", s, 9)
    if n > 200 or #s < 12 + 4 * n then return nil end
    for p = 0, n - 1 do if X.row[p] then add(p, (string.unpack("<f", s, 13 + 4 * p)), X.row[p]) end end
    if X.also then X.also(function(p) return (string.unpack("<f", s, 13 + 4 * p)) end, add) end
    return out
  end
  local t = {}
  for k, v in (s:match("%[Parameters%](.*)") or ""):gmatch("([^\r\n=]+)=([^\r\n]*)") do t[k] = tonumber(v) end
  for b = 1, 24 do
    local pre, p0 = "Band " .. b .. " ", (b - 1) * 23
    if (t[pre .. "Used"] or 0) < 0.5 then out[#out + 1] = { p = p0, v = 0 }   -- (an unused band: the rest of it does not matter)
    else
      for k, e in ipairs(X.band) do
        local v = e and t[pre .. e[1]]
        if v then add(p0 + k - 1, v, { e[2], e[3] }) end
      end
      out[#out + 1] = { p = 575 + b, v = (t[pre .. "Spectral Tilt"] or 0) >= 0.5 and 1 or 0 }
    end
  end
  for k, e in pairs(X.all) do if t[k] then add(e[1], t[k], { e[2], e[3] }) end end
  return #out > 24 and out or nil
end
VP.good = {}                                         -- (a file of this version of the plug-in, or an older one's)
function VP.ff_good(path, X)
  if VP.good[path] == nil then
    local f = io.open(path, "rb")
    local m = f and f:read(3)
    VP.good[path] = m ~= nil and (m == X.magic or m == X.magic2)
    if f then f:close() end
  end
  return VP.good[path]
end
-- the folders that may hold FabFilter's: Documents/FabFilter/Presets (older ones on the Mac: the Library)
function VP.ff_dirs(plug)
  local t, os_, home = {}, r.GetOS(), os.getenv("HOME")
  local function add(a, b) if a and a ~= "" then t[#t + 1] = (a .. b):gsub("\\", "/") .. "/" .. plug end end
  add(r.GetExtState(EXT, "ff_root"), "")
  local D1 = "/Documents/FabFilter/Presets"
  if os_:find("^Win") then add(os.getenv("USERPROFILE"), D1) add(os.getenv("OneDrive"), D1)
  elseif os_:find("OSX", 1, true) or os_:find("mac", 1, true) then
    add(home, D1)
    if home then t[#t + 1] = home .. "/Library/Audio/Presets/FabFilter/FabFilter " .. plug end
  else
    for _, w in ipairs({ os.getenv("WINEPREFIX") or "", home and home .. "/.wine" or "" }) do
      if w ~= "" then add(w, "/drive_c/users/" .. (os.getenv("USER") or "") .. D1) end
    end
  end
  return t
end
function VP.brand(plug) return VP.FF[plug or ""] and "FabFilter" or "Valhalla" end

-- the folders that may hold "Valhalla DSP, LLC": from Valhalla's own FAQ, and what others wrote about the Mac;
-- on Linux the C: drive of Wine. Your own one comes first
function VP.roots()
  local t = {}
  local function add(a, b) if a and a ~= "" then t[#t + 1] = (a .. (b or "")):gsub("\\", "/"):gsub("/+$", "") .. "/Valhalla DSP, LLC" end end
  local own = r.GetExtState(EXT, "vp_root")
  if own ~= "" then t[1] = own; add(own) end
  local os_, home = r.GetOS(), os.getenv("HOME")
  if os_:find("^Win") then
    add(os.getenv("ProgramData") or "C:/ProgramData")
    add(os.getenv("APPDATA"))
  elseif os_:find("OSX", 1, true) or os_:find("mac", 1, true) then
    for _, d in ipairs({ "/Library/Application Support", "/Library/Audio/Presets" }) do
      add(d)
      add(home, home and d)
    end
  else
    local me = os.getenv("USER") or ""
    for _, w in ipairs({ os.getenv("WINEPREFIX") or "", home and home .. "/.wine" or "" }) do
      if w ~= "" then
        add(w, "/drive_c/ProgramData")
        add(w, "/drive_c/users/" .. me .. "/AppData/Roaming")
      end
    end
  end
  return t
end
local function each(fn, dir, f)
  fn(dir, -1)                                        -- (forget what REAPER kept of it)
  local k = 0
  while true do
    local n = fn(dir, k)
    if not n then return end
    f(n)
    k = k + 1
  end
end
local function read_dir(dir, node, depth, X)          -- (X: FabFilter's)
  each(r.EnumerateFiles, dir, function(f)
    local n = f:match("^(.+)%.[vV][pP][rR][eE][sS][eE][tT]$")
    if X then n = f:match("^(.+)%.[fF][fF][pP]$"); n = n and VP.ff_good(dir .. "/" .. f, X) and n end
    if n and not node.files[n] then node.files[n] = dir .. "/" .. f end
  end)
  if depth > 7 then return end
  each(r.EnumerateSubdirectories, dir, function(d)
    local k = d
    if depth == 0 then
      if d:lower() == "presets" then return read_dir(dir .. "/" .. d, node, 1) end
      k = d:gsub(" [Pp]resets$", "")                 -- (Room: "Factory Presets", "User Presets")
    end
    node.dirs[k] = node.dirs[k] or { dirs = {}, files = {} }
    read_dir(dir .. "/" .. d, node.dirs[k], depth + 1, X)
  end)
end
local function sorted(t)
  local k = {}
  for n in pairs(t) do k[#k + 1] = n end
  table.sort(k, function(a, b) local x, y = a:lower(), b:lower() if x == y then return a < b end return x < y end)
  return k
end
-- all of one plug-in's: list = the presets in order, rows = the folders and presets as they show
function VP.tree(plug)
  local now = r.time_precise()
  local T = VP.trees[plug]
  if T and (now - T.t < 20 or now - T.used < 1) then T.used = now; return T end   -- (looked at again when it is opened anew)
  local top = { dirs = {}, files = {} }
  local X = VP.FF[plug]
  for _, d in ipairs(X and VP.ff_dirs(plug) or {}) do read_dir(d, top, 1, X) end
  for _, root in ipairs(X and {} or VP.roots()) do
    each(r.EnumerateSubdirectories, root, function(d) if d:lower() == plug then read_dir(root .. "/" .. d, top, 0) end end)
  end
  local own = r.GetExtState(EXT, "vp_dir_" .. plug)
  if own ~= "" then read_dir(own, top, X and 1 or 0, X) end
  T = { t = now, used = now, list = {}, rows = {}, by = {} }
  local function walk(node, path, depth, leaf)
    for _, n in ipairs(sorted(node.dirs)) do
      local row = { dir = path .. n .. "/", name = n:gsub("^_", ""), depth = depth, n = 0 }
      T.rows[#T.rows + 1] = row
      local a = #T.list
      walk(node.dirs[n], row.dir, depth + 1, n)
      row.n = #T.list - a
      if row.n == 0 then T.rows[#T.rows] = nil end
    end
    for _, n in ipairs(sorted(node.files)) do
      local pr = { fmt = VP.brand(plug), own = true, plug = plug, name = n, rel = path .. n, preset = "vh:" .. path .. n, path = node.files[n], nl = (path .. n):lower(), leaf = leaf, depth = depth }
      T.list[#T.list + 1] = pr
      T.rows[#T.rows + 1] = { pr = pr, depth = depth }
      T.by[pr.rel] = pr
    end
  end
  walk(top, "", 0, nil)
  T.took = r.time_precise() - now
  VP.trees[plug] = T
  return T
end
function VP.list(tr, i)
  local p = VP.plug(tr, i)
  return p and VP.tree(p).list or {}
end
-- the values in a file: name -> 0..1
function VP.read(path, plug)
  local v = VP.vals[path]
  if v then return v end
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read(65536) or ""
  f:close()
  if VP.FF[plug or ""] then
    v = VP.ff_read(s, VP.FF[plug])
    VP.vals[path] = v
    return v
  end
  v = {}
  local n = 0
  for k, t in s:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
    local q = not VP.SKIP[k] and tonumber(t)
    if q then v[k] = H.clamp(q, 0, 1); n = n + 1 end
  end
  if n < 3 then return nil end
  VP.vals[path] = v
  return v
end
-- those values by the parameter's number
function VP.set_of(tr, i, vals)
  if vals.ff then                                    -- (they know their numbers; Pro-L 2's Lock Output keeps the output)
    local X, n, t = VP.FF[VP.plug(tr, i) or ""], r.TrackFX_GetNumParams(tr, i), {}
    local lock = X and X.lock and r.TrackFX_GetParamNormalized(tr, i, X.lock) >= 0.5
    for _, e in ipairs(vals) do if e.p < n and not (lock and e.p == X.out) then t[#t + 1] = e end end
    return t
  end
  local out, has = {}, {}
  local names = {}
  for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
    local n = select(2, r.TrackFX_GetParamName(tr, i, p, ""))
    if names[n] == nil then names[n] = p; has[#has + 1] = n end
  end
  for _, n in ipairs(has) do
    local v = vals[n]
    if not v then for a, b in pairs(VP.ALIAS) do if b == n and names[a] == nil then v = vals[a] end end end
    if not v and (n == "Ducking" and vals.TapA or (n == "space" or n == "LoCut") and vals.earlySize) then v = 0 end   -- (newer than the preset: off)
    local s = VP.SYNC[n]
    if v and not (s and (vals[s] or 0) >= 0.3) then out[#out + 1] = { p = names[n], v = v, mix = VP.MIX[n] } end
  end
  return out
end
function VP.keep_mix() return r.GetExtState(EXT, "vp_mix") == "1" end
local function key_of(g) return "P_EXT:TKBIT_VP_" .. (g:gsub("[{}]", "")) end
-- the preset that is on: its place in the folders ("Factory/ECHOES/Drums/Name"), nil: none
function VP.cur(tr, g)
  local c, now = VP.seen[g], r.time_precise()
  if not c or now > c.t then
    local ok, s = r.GetSetMediaTrackInfo_String(tr, key_of(g), "", false)
    c = { t = now + 0.3, s = ok and s ~= "" and s or nil }
    VP.seen[g] = c
  end
  return c.s
end
function VP.mark(tr, g, s)
  if (VP.cur(tr, g) or "") == (s or "") then return end
  r.GetSetMediaTrackInfo_String(tr, key_of(g), s or "", true)
  VP.seen[g], VP.diff[g] = nil, nil
end
local function off(tr, i, set, keep, f)             -- (each that does not stand where the preset wants it)
  for _, e in ipairs(set) do
    if not (e.mix and keep) then
      local oa, op = F.owner(tr, i, e.p)
      if (F.cfg(tr, oa, op, "mod.active") or 0) == 0 and math.abs(r.TrackFX_GetParamNormalized(tr, i, e.p) - e.v) > 0.0015 then
        if f(e) then return true end
      end
    end
  end
end
-- the preset, or nothing: changed since
function VP.changed(tr, i, g)
  local d, now = VP.diff[g], r.time_precise()
  if VP.busy[g] then return false end
  if not d or now > d.t then
    local cur, T = VP.cur(tr, g), VP.trees[VP.plug(tr, i) or ""]
    local pr = cur and T and T.by[cur]
    if cur and not T then VP.tree(VP.plug(tr, i)); pr = VP.trees[VP.plug(tr, i)].by[cur] end
    local v = pr and VP.read(pr.path, pr.plug)
    if not d or d.v ~= v then d = { v = v, set = v and VP.set_of(tr, i, v) } end
    d.t = now + 0.5
    d.s = d.set and off(tr, i, d.set, true, function() return true end) or false
    VP.diff[g] = d
  end
  return d.s
end
function VP.load(tr, i, pr)
  local v = VP.read(pr.path, pr.plug)
  if not v then H.say("could not read the preset " .. pr.name) return end
  local g = r.TrackFX_GetFXGUID(tr, i)
  local set, keep = VP.set_of(tr, i, v), VP.keep_mix()
  if #set == 0 then H.say("this preset does not fit the plug-in") return end
  if S.bpcur then S.bpcur[g] = nil end
  for _, e in ipairs(set) do if not (e.mix and keep) then F.set_norm(tr, i, e.p, e.v) end end
  VP.mark(tr, g, pr.rel)
  -- the plug-in works out its times a moment later (sync on or off): look twice, then one undo step
  local job = { n = 1, at = r.time_precise() + 0.12 }
  VP.busy[g] = job
  local function look()
    if VP.busy[g] ~= job then return end             -- (another one came after it)
    if r.time_precise() < job.at then return H.later(look) end
    local a = r.ValidatePtr(tr, "MediaTrack*") and F.at(tr, g)
    if a and job.n <= 2 then
      off(tr, a, set, keep, function(e) F.set_norm(tr, a, e.p, e.v) end)
      job.n, job.at = job.n + 1, job.at + 0.15
      return H.later(look)
    end
    VP.busy[g], VP.diff[g] = nil, nil
    if a then r.Undo_OnStateChangeEx2(0, "Devices: preset " .. pr.name, 3, -1) end
  end
  H.later(look)
end
function VP.step(tr, i, d)
  local list = VP.list(tr, i)
  if #list == 0 then return false end
  local cur = VP.cur(tr, r.TrackFX_GetFXGUID(tr, i))
  D.preset_step(tr, i, list, cur and "vh:" .. cur or "", d)
  return true
end
-- the folders in the preset menu; name: the one that is on
function VP.show(tr, i, name, full)
  local plug = VP.plug(tr, i)
  local T = VP.tree(plug)
  local want = S.prscroll and (S.prscroll == true and name or S.prscroll)
  want = want and want:match("^vh:(.*)$")
  if want then                                       -- (open the way to it)
    for k in want:gmatch("()/") do VP.open[plug .. want:sub(1, k)] = true end
  end
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local shut
  for k, e in ipairs(T.rows) do
    if not shut or e.depth <= shut then
      shut = nil
      r.ImGui_PushID(ctx, "vp" .. k)
      if e.dir then
        local id = plug .. e.dir
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_Selectable(ctx, "##dir", false, r.ImGui_SelectableFlags_NoAutoClosePopups(), 0, 20) then VP.open[id] = not VP.open[id] or nil end
        local w = r.ImGui_GetItemRectSize(ctx)
        local cx, cy = x + 8 + e.depth * 13, y + 10
        if VP.open[id] then r.ImGui_DrawList_AddTriangleFilled(dl, cx - 4, cy - 2, cx + 4, cy - 2, cx, cy + 3, C.label)
        else r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2, cy - 4, cx + 3, cy, cx - 2, cy + 4, C.label); shut = e.depth end
        U.folder(dl, cx + 14, cy, C.dim)
        r.ImGui_DrawList_AddTextEx(dl, FC.fb, 13, cx + 25, y + 3, C.text, e.name)
        r.ImGui_DrawList_AddText(dl, x + w - 8 - r.ImGui_CalcTextSize(ctx, tostring(e.n)), y + 4, C.dim, tostring(e.n))
      else
        local pr = e.pr
        if want == pr.rel then r.ImGui_SetScrollHereY(ctx, 0.5); S.prscroll = nil end
        r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + e.depth * 13)
        if U.mi(pr.name .. "##p", nil, pr.preset == name) then
          D.preset_load(tr, i, pr, full)
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      r.ImGui_PopID(ctx)
    end
  end
end
function VP.pick(plug)
  local X, brand = VP.FF[plug], VP.brand(plug)
  if not r.JS_Dialog_BrowseForFolder then H.say("choosing a folder needs js_ReaScriptAPI (from ReaPack)") return end
  local ok, d = r.JS_Dialog_BrowseForFolder("The folder with " .. brand .. "'s presets", "")
  if ok ~= 1 or not d or d == "" then return end
  d = d:gsub("\\", "/"):gsub("/+$", "")
  local all = d:match("Valhalla DSP, LLC$") ~= nil
  each(r.EnumerateSubdirectories, d, function(s) local l = s:lower() if l:find("^valhalla") then all = true end end)
  if X then
    all = d:match("([^/]+)$"):lower() == plug:lower()
    if all then d = d:match("^(.*)/[^/]+$") else each(r.EnumerateSubdirectories, d, function(s) if s:lower() == plug:lower() then all = true end end) end
    r.SetExtState(EXT, all and "ff_root" or "vp_dir_" .. plug, d, true)
  else r.SetExtState(EXT, all and "vp_root" or "vp_dir_" .. plug, d, true) end   -- (Valhalla's or FabFilter's own folder: for all of them, else for this plug-in)
  VP.trees = {}
  H.say(#VP.tree(plug).list .. " presets found")
end
-- under the list: what goes for these presets alone
function VP.foot(tr, i)
  local plug = VP.plug(tr, i)
  if not plug then return end
  r.ImGui_Separator(ctx)
  if #VP.tree(plug).list == 0 then U.text_col(C.dim, "None of " .. VP.brand(plug) .. "'s own presets found") end
  if VP.FF[plug] then
    if U.mi("FabFilter presets folder...") then H.later(function() VP.pick(plug) end) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Point to FabFilter's presets, if they are not found by themselves\nThe folder \"Presets\" of FabFilter, or one with .ffp files for this plug-in") end
    return
  end
  if U.mi("Keep the Mix", nil, VP.keep_mix(), nil, true) then r.SetExtState(EXT, "vp_mix", VP.keep_mix() and "0" or "1", true) end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Valhalla's presets leave the Mix knob as it is, for a plug-in on a send") end
  if U.mi("Valhalla presets folder...") then H.later(function() VP.pick(plug) end) end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Point to Valhalla's presets, if they are not found by themselves\nThe folder \"Valhalla DSP, LLC\", or one with .vpreset files for this plug-in") end
end
-- the bar on top of a panel: back, the name (a click: the menu), on
function VP.bar(o, dl, x, y, w)
  local tr, i, g = o.tr, o.i, o.guid
  local brand = VP.brand(VP.plug(tr, i))
  r.ImGui_PushID(ctx, "vpbar")
  for _, e in ipairs({ { "##l", x, -1, "Previous preset" }, { "##r", x + w - 18, 1, "Next preset" } }) do
    local hit, hov = D.nhit(e[1], e[2], y, 18, 18, e[4])
    r.ImGui_DrawList_AddRectFilled(dl, e[2], y, e[2] + 18, y + 18, hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
    local cx, d = e[2] + 9, e[3] * 3
    r.ImGui_DrawList_AddTriangleFilled(dl, cx - d, y + 5, cx - d, y + 13, cx + d, y + 9, hov and 0xFFFFFFFF or 0xA8A8A8FF)
    if hit and not VP.step(tr, i, e[3]) then H.say(("no %s presets found: click the name > %s presets folder..."):format(brand, brand)) end
  end
  local cur, own = VP.cur(tr, g), S.bpcur and S.bpcur[g]
  local s = own or cur and (cur:match("([^/]+)$") or cur) .. (VP.changed(tr, i, g) and " *" or "")
  local hit, hov = D.nhit("##n", x + 20, y, w - 40, 18, (cur and not own and cur:gsub("/", " / ") .. "\n" or "") .. "Presets: " .. brand .. "'s own, REAPER's and Bit's (* changed since)")
  r.ImGui_DrawList_AddRectFilled(dl, x + 20, y, x + w - 20, y + 18, hov and 0x242424FF or 0x111111FF, 2)
  s = H.fit(s or "Presets", w - 62)
  text(dl, x + 28, y + 3, s, (cur or own) and o.col or 0x9A9A9AFF, true, 11)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 32, y + 7, x + w - 25, y + 7, x + w - 28.5, y + 11, 0x8A8A8AFF)
  if hit then r.ImGui_OpenPopup(ctx, "##preset") end
  D.preset_menu(tr, i)
  r.ImGui_PopID(ctx)
end

---------------- the picture left, its keys and knobs right
function FC.valhalla(c, tr, i, guid, x, y, w, h, dl)
  local map, P = c.map, c.p
  local live = r.TrackFX_GetEnabled(tr, i)
  local o = { tr = tr, i = i, guid = guid, dl = dl, live = live, col = live and map.col or 0x7A7A7AFF }
  function o.get(p) return r.TrackFX_GetParamNormalized(tr, i, p) end
  function o.now(p) return F.played(tr, i, p) end
  local now = r.time_precise()
  function o.v(k)
    local e = (FC.val[guid] or {})[P[k]]
    if e and now > e.t + 0.5 then e.t = now + 0.01 end   -- (its text can change while the knob stands still)
    return (value(tr, i, guid, P[k], F.played(tr, i, P[k])))
  end
  local x0, y0 = x + 5, y + 5
  local x1, y1, rx, cy, rw, ch = FC.split(map, x, y, w, h, 186, 820)
  y0 = FC.head(dl, c, x0, y0, x1, y1)
  VH[map.pic](o, c, dl, x0, y0, x1, y1)
  y, h = cy, ch
  VP.bar(o, dl, rx, y + 5, math.min(rw - 26, 300))
  listkey(dl, guid, x + w - 25, y + 5)
  VH[map.pic .. "_top"](o, c, dl, rx, y + 28, rw)
  local r2 = y + h - 38
  local r1 = r2 - math.min(58, math.max(46, h - 136))
  local sw = VH[map.pic .. "_swap"]
  for q, rowk in ipairs(map.rows) do
    if q == 1 and map.early and FC.sel[guid] == "early" then rowk = map.early end
    for k, it in ipairs(rowk) do
      local nm, label, reset, bip, warp = it[1], it[2], it[4], it[5], it[6]
      if sw then
        local a, b, z, bi = sw(o, c, nm)
        if a then nm, label, reset, bip, warp = a, b, z, bi, nil end
      end
      knob(dl, tr, i, guid, P[nm], "##fsnk" .. nm, label, it[3], rx + rw / map.cols * (k - 0.5), q == 1 and r1 or r2, reset, bip or false, warp)
    end
  end
end
end

function FC.draw(c, tr, i, guid, x, y, w, h, dl)
  local t = r.time_precise()
  ctx = FC.ctx()
  FC.f, FC.fb = fonts()
  D.pane(dl, x + 1, y + 3, x + w - 1, y + h - 3)
  FC[c.map.kind](c, tr, i, guid, x, y, w, h, dl)
  local m = FC.maker(c.map)
  if m then r.ImGui_DrawList_AddRectFilled(dl, x + 1, y + 6, x + 3.5, y + h - 6, r.TrackFX_GetEnabled(tr, i) and m[3] or 0x5A5A5AFF, 1) end
  t = (r.time_precise() - t) * 1000
  local s = FC.stat
  s.n, s.t, s.max = s.n + 1, s.t + t, math.max(s.max, t)
end
return FC
