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
  if not c or c.n ~= n then
    local v, s = FC.at(tr, i, p, n)
    c = { n = n, v = v or 0, s = FC.clean(s or "") }
    t[p] = c
  end
  return c.v, c.s
end
-- the position that gives value v (the plug-in's own scale, whatever it is: halved down)
function FC.find(tr, i, p, v)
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
  allpass = "All pass", notch = "Notch", bandpass = "Band pass", parallel = "Parallel BP", wide = "Wide band" }
FC.GAINED = { lowshelf = true, highshelf = true, bell = true, wide = true }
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
-- does this file (as REAPER's lists write it: spaces may be underscores) have a panel of ours
function FC.has(file, fmt)
  if fmt ~= "VST" and fmt ~= "VST3" and fmt ~= "CLAP" then return false end
  local f = (file or ""):lower():match("([^/\\]*)$"):match("^%s*(.*)$")
  local g = f:gsub("_", " ")
  for _, e in ipairs(FC.MAPS) do
    local clap = e[1]:find("^audio%%%.") ~= nil
    if clap == (fmt == "CLAP") then
      local p = "^" .. e[1] .. "[%._<(]"
      if (f .. "."):match(p) or (g .. "."):match(p) then return true end
    end
  end
  return false
end
FC.W = { eq = 420, comp = 430, delay = 600 }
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
    local d = r.gmem_read(gb + 8 + j) or -150
    local sx, sy = x0 + w * (j + 0.5) / 128, y1 - H.clamp((d + 90) / 96, 0, 1) * h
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
function FC.curves(map, bands, np, sr)
  if map.curves then return map.curves(bands, np) end
  local out = { sum = {}, b = {} }
  for k = 1, np do out.sum[k] = 0 end
  for n, e in ipairs(bands) do
    if e.on and map.db then
      local t = {}
      for k = 1, np do
        t[k] = map.db(e, 20 * 1000 ^ ((k - 1) / (np - 1)))
        out.sum[k] = out.sum[k] + t[k]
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
    local t, on, pf, pg, pq, name, sl = map.band(tr, i, b)
    local e = { t = t, on = on, pf = pf, pg = pg, pq = pq, name = name or tostring(b), sl = sl, col = HUES[(b - 1) % #HUES + 1] }
    local function vp(kind, p, none)                 -- (as it is set, and as it plays: a modulator moves it)
      if not p then return none, none end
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
    sig[#sig + 1] = on and ("%s%.1f/%.1f/%.2f/%d"):format(t, e.fp, e.gp, e.qp, sl or 0) or "-"
  end
  local function setv(kind, p, v) F.set_norm(tr, i, p, map.inv and map.inv[kind] and map.inv[kind](v) or FC.find(tr, i, p, v)) end
  local sel = FC.sel[guid]
  if not sel or not bands[sel] then
    sel = 1
    for b = 1, nb do if bands[b].on then sel = b break end end
    FC.sel[guid] = sel
  end
  -- the screen
  local gx0, gx1, gy0, gy1 = x + 5, x + w - 5, y + 5, y + h - 60
  local gw, gh = gx1 - gx0, math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local rg = S.fceq and S.fceq.g == guid and S.fceq.rg or (big > 23 and 36 or big > 11 and 24 or 12)   -- (held while you drag)
  local mid = gy0 + gh / 2
  local ph = gh / 2 - 6
  local function fx(f) return gx0 + gw * math.log(H.clamp(f, 20, 20000) / 20) / LN end
  local function dy(d) return mid - H.clamp(d / rg, -1.3, 1.3) * ph end
  screen(dl, gx0, gy0, gx1, gy1)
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
      local s = ("%+d"):format(math.floor(d * rg))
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
  local cv = FC.curve[guid]
  if not cv or cv.sig ~= sig then cv = FC.curves(map, bands, np, sr); cv.sig = sig; FC.curve[guid] = cv end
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
  for k = 1, np do pt[k * 2 - 1], pt[k * 2] = gx0 + (k - 1) * step, dy(cv.sum[k]) end
  glow(dl, pt, np, live and C.accent or 0x707070FF, live and 0xFFF3EAFF or 0x9A9A9AFF)
  local function sum_at(f) return cv.sum[H.clamp(math.floor((fx(f) - gx0) / step + 1.5), 1, np)] end
  -- the bands' dots
  local mx, my = r.ImGui_GetMousePos(ctx)
  local near, nd
  for b, e in ipairs(bands) do
    if e.on then
      e.x, e.y = e.pf and fx(e.f) or gx1 - 14, H.clamp(dy(FC.GAINED[e.t] and e.g or sum_at(e.f)), gy0 + 9, gy1 - 9)
      local d = (e.x - mx) ^ 2 + (e.y - my) ^ 2
      if d < 144 and (not nd or d < nd) then near, nd = b, d end
      if e.pf and mods[e.pf] or e.pg and mods[e.pg] then                -- (where the modulation has it now)
        r.ImGui_DrawList_AddCircle(dl, e.pf and fx(e.fp) or gx1 - 14, H.clamp(dy(FC.GAINED[e.t] and e.gp or sum_at(e.fp)), gy0 + 9, gy1 - 9), 8, C.mod, 20, 1.5)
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
          if pd and r.TrackFX_GetParamNormalized(tr, i, pd) > 0.2 then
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
  if e then
    local s = ("%s  %s%s"):format(FC.TNAME[e.t] .. (e.sl and " " .. map.slopes[e.sl + 1][1] or ""), e.pf and U.fmt_hz(e.f) or "", FC.GAINED[e.t] and ("  %+.1f dB"):format(e.g) or "") .. (e.on and "" or "  (off)")
    text(dl, gx0 + 8, gy0 + 5, s, e.on and live and e.col or 0x8A8A8AFF, true, 12)
  end
  r.ImGui_DrawList_PopClipRect(dl)
  -- the mouse in it
  listkey(dl, guid, gx1 - 21, gy0 + 3)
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
        .. " (Shift: fine)\n" .. (b.pg and "Double-click: 0 dB, right-click" or "Right-click") .. ": type, on / off")
      if r.ImGui_IsMouseClicked(ctx, 1) then FC.sel[guid], sel = near, near; r.ImGui_OpenPopup(ctx, "##fctype") end
      if r.ImGui_IsMouseDoubleClicked(ctx, 0) and FC.GAINED[bands[near].t] then
        setv("g", bands[near].pg, 0); undo("EQ band 0 dB")
      end
    elseif r.ImGui_IsMouseDoubleClicked(ctx, 0) then   -- (an empty spot: the first band that is off comes here)
      local free
      for b = 1, nb do if not bands[b].on and (not map.free or map.free(b)) then free = b break end end
      if free then
        local b = bands[free]
        map.set_type(tr, i, free, map.types[1][2])
        setv("f", b.pf, 20 * 1000 ^ H.clamp((mx - gx0) / gw, 0, 1))
        setv("g", b.pg, H.clamp((mid - my) / ph, -1, 1) * rg)
        map.set_on(tr, i, free, true)
        FC.sel[guid], sel = free, free
        undo("EQ add band")
      else H.say(map.free and "all four bands are in use" or "all bands are in use: add one in the plug-in's own window") end
    end
  end
  -- under it: the bands, the chosen one's type and knobs
  local by = gy1 + 6
  for b, o in ipairs(bands) do
    if b <= 8 then
      local cx, cy = x + 17 + (b - 1) * 21, by + 10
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
  if r.ImGui_BeginPopup(ctx, "##fctype") then
    sel = FC.sel[guid]
    U.text_col(C.dim, bands[sel].name:find("%d") and "Band " .. sel or FC.TNAME[bands[sel].t])
    r.ImGui_Separator(ctx)
    for _, t in ipairs(map.types_of and map.types_of(sel) or map.types) do
      if U.mi(FC.TNAME[t[1]] or t[1], nil, map.type_is and map.type_is(bands[sel], t) or not map.type_is and bands[sel].t == t[1]) then map.set_type(tr, i, sel, t[2]); undo("EQ band type") end
    end
    r.ImGui_Separator(ctx)
    if bands[sel].t ~= "wide" and U.mi("Band on", nil, bands[sel].on) then map.set_on(tr, i, sel, not bands[sel].on); undo("EQ band on / off") end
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
function FC.comp(c, tr, i, guid, x, y, w, h, dl)
  local P, map, live = c.p, c.map, r.TrackFX_GetEnabled(tr, i)
  local function v(k) return (value(tr, i, guid, P[k], F.played(tr, i, P[k]))) end
  local thr, ratio, knee = v("thr"), v("ratio"), v("knee")
  local COL = live and C.accent or 0x7A7A7AFF
  local ok, gs = r.TrackFX_GetNamedConfigParm(tr, i, "GainReduction_dB")
  local gnow = live and ok and math.abs(tonumber(gs) or 0) or 0
  local gy0, gy1 = y + 5, y + h - 60
  local gh = math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  ---------------- the curve: in (across) and out (up), -60 to 0 dB
  local gx0 = x + 5
  local gx1 = gx0 + math.min(gh, 170)
  local gw = gx1 - gx0
  screen(dl, gx0, gy0, gx1, gy1)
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
    pt[k * 2 + 1], pt[k * 2 + 2] = px(d), py(d - FC.gr(d - thr, ratio, knee))
  end
  for k = 0, np - 2 do
    local d = -59.5 + k
    local g = FC.gr(d - thr, ratio, knee)
    if g > 0.1 then
      r.ImGui_DrawList_AddRectFilledMultiColor(dl, px(d - 0.5), py(d), px(d + 0.5), py(d - g), al(COL, 0.05), al(COL, 0.05), al(COL, 0.38), al(COL, 0.38))
    end
  end
  local tx = px(H.clamp(thr, -60, 0))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx - 7, gy0, tx, gy1, al(COL, 0), al(COL, 0.16), al(COL, 0.16), al(COL, 0))
  r.ImGui_DrawList_AddRectFilledMultiColor(dl, tx, gy0, tx + 7, gy1, al(COL, 0.16), al(COL, 0), al(COL, 0), al(COL, 0.16))
  r.ImGui_DrawList_AddLine(dl, tx, gy0, tx, gy1, al(COL, 0.8), 1.2)
  glow(dl, pt, np, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
  -- (the dot: how loud it is now, worked back from the reduction; only while it reduces)
  if gnow > 0.1 and ratio > 1.01 then
    local a, b = -60, 12
    for _ = 1, 16 do
      local m = (a + b) / 2
      if FC.gr(m - thr, ratio, knee) < gnow then a = m else b = m end
    end
    local d = math.min(0, (a + b) / 2)
    local cx, cy = px(d), py(d - FC.gr(d - thr, ratio, knee))
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 11, al(COL, 0.25), 24)
    r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, 5, 0xFFFFFFFF, 20)
  end
  text(dl, gx0 + 7, gy0 + 5, ("%.1f dB"):format(thr), COL, true, 12)
  text(dl, gx0 + 7, gy0 + 19, ratio > 1000 and "inf : 1" or ("%.1f : 1"):format(ratio), 0xFFFFFF90, false, 11)
  r.ImGui_DrawList_PopClipRect(dl)
  r.ImGui_SetCursorScreenPos(ctx, gx0, gy0)
  r.ImGui_InvisibleButton(ctx, "##fccomp", gw, gh)
  if r.ImGui_IsItemActive(ctx) then
    local mx = r.ImGui_GetMousePos(ctx)
    local dx, ddy = r.ImGui_GetMouseDelta(ctx)
    local a = S.fccomp
    if not a or a.g ~= guid then
      a = { g = guid, ox = mx - tx, s = 1 - 1 / math.max(1, ratio) }
      S.fccomp = a
    end
    local fine = H.mods()
    if fine then a.ox = a.ox + dx * 0.9 end
    if dx ~= 0 then
      F.set_norm(tr, i, P.thr, FC.find(tr, i, P.thr, H.clamp((mx - a.ox - gx0) / gw, 0, 1) * 60 - 60)); S.drag = "threshold and ratio"
    end
    if ddy ~= 0 then                                -- (by slope, so it goes evenly from 1:1 to a limiter)
      a.s = H.clamp(a.s + ddy / gh * (fine and 0.1 or 1), 0, 0.99)
      F.set_norm(tr, i, P.ratio, FC.find(tr, i, P.ratio, 1 / (1 - a.s))); S.drag = "threshold and ratio"
    end
  end
  if r.ImGui_IsItemDeactivated(ctx) then
    if S.drag then undo("threshold and ratio") end
    S.fccomp, S.drag = nil, nil
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "In (across) and out (up), -60 to 0 dB, without the make-up\nDrag left / right: threshold, up / down: ratio (Shift: fine)")
  end
  ---------------- the reduction through time, from the top
  local hx0, hx1 = gx1 + 5, x + w - 31
  screen(dl, hx0, gy0, hx1, gy1)
  local n = math.max(8, math.floor((hx1 - hx0) / 2))
  local hs = M.hist(guid .. "fc", 0, 0, gnow, n)
  local top = 0
  for k = 0, n - 1 do top = math.max(top, hs.c[k]) end
  local rg = top > 11.5 and 24 or top > 5.5 and 12 or 6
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
  listkey(dl, guid, mx0, gy0)
  local m0 = gy0 + 20
  r.ImGui_DrawList_AddRectFilled(dl, mx0 + 4, m0, mx1 - 4, gy1, 0x08090BFF, 2)
  local seg = math.max(1, math.floor((gy1 - m0 - 2) / 5))
  local gf = M.mfall(guid .. "fcm", gnow)
  for k = 0, seg - 1 do
    local on = gf > 24 * k / seg and gf > 0.05
    local cc = k < seg * 0.33 and 0xFFC24AFF or k < seg * 0.66 and 0xFF8A2BFF or 0xFF4A2BFF
    r.ImGui_DrawList_AddRectFilled(dl, mx0 + 6, m0 + 2 + k * 5, mx1 - 6, m0 + 5.5 + k * 5, on and cc or 0x1E1E1EFF, 1)
  end
  ---------------- the knobs and keys
  local ky, kn = gy1 + 22, #map.knobs
  local st = (w - 82) / kn
  for k, it in ipairs(map.knobs) do
    knob(dl, tr, i, guid, P[it[1]], "##fck" .. k, it[2], it[3], x + 5 + st * (k - 0.5), ky, it[4], false, it[5])
  end
  for k, it in ipairs(map.keys) do
    local p = P[it[1]]
    local on = r.TrackFX_GetParamNormalized(tr, i, p) >= 0.5
    if D.nbtn(dl, "##fckk" .. k, x + w - 71, gy1 + 9 + (k - 1) * 21, 64, 18, it[2], on, C.accent, it[3]) then
      M.tset(tr, i, p, on and 0 or 1, it[2]:lower())
    end
    D.tmark(tr, i, p, "fckk" .. k, it[2], dl)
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
  local gx0, gx1, gy0, gy1 = x + 5, x + w - 5, y + 5, y + h - 60
  local gw, gh = gx1 - gx0, math.max(30, gy1 - gy0)
  gy1 = gy0 + gh
  local mid, half = gy0 + gh / 2, gh / 2 - 9
  local x0 = gx0 + 14
  local tw0 = gw - 20
  local function tx(ms) return x0 + tw0 * ms / span end
  local function ht(a) return half * math.min(1, (math.max(a, 0) / 2) ^ (1 / 3)) end   -- (the cube root: soft ones show too)
  screen(dl, gx0, gy0, gx1, gy1)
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
  listkey(dl, guid, gx1 - 21, gy0 + 3)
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
local function pickkey(dl, tr, i, p, id, x, y, w, items, tip, what, col)
  local n = #items
  local cur = math.floor(r.TrackFX_GetParamNormalized(tr, i, p) * (n - 1) + 0.5) + 1
  local s = items[cur] or "?"
  local hit, hov = D.nhit(id, x, y, w, 18, tip)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 18, hov and 0x3A3A3AFF or 0x2A2A2AFF, 2)
  text(dl, x + 7, y + 3, s, col or 0xD0D0D0FF, true, 11)
  r.ImGui_DrawList_AddTriangleFilled(dl, x + w - 12, y + 7, x + w - 5, y + 7, x + w - 8.5, y + 11, 0x8A8A8AFF)
  if hit then r.ImGui_OpenPopup(ctx, id .. "m") end
  if r.ImGui_BeginPopup(ctx, id .. "m") then
    for k, t in ipairs(items) do
      if t ~= "" and U.mi(t, nil, k == cur) then M.tset(tr, i, p, (k - 1) / (n - 1), what) end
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
  local ACC = live and C.accent or 0x7A7A7AFF
  local FCOL, AMP = live and 0x3FB4FFFF or 0x8A8A8AFF, live and 0xFFB52EFF or 0x8A8A8AFF
  local function kn(p, id, label, sty, cx, cy, reset, bip) knob(dl, tr, i, guid, p, id, label, sty, cx, cy, reset, bip) end
  local function head(s, hx, col) text(dl, hx, y + 8, s, col, true, 11) end
  local y0, y1 = y + 5, y + h - 60                   -- (the pictures; the row under them)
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
  screen(dl, fx0, y0, fx1, y1)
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
  listkey(dl, guid, x + w - 25, y0)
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
snap({ id = "khs filter", pic = "filter", pw = 236, w = 416, name = "FILTER", col = BLUE,
  p = { type = "Type", cut = "Cutoff", q = "Q", gain = "Gain", slope = "Slope" },
  rows = { {}, { { "cut", "Cutoff", "light" }, { "q", "Q", "light", 0.4085 }, { "gain", "Gain", "mid", 0.75, true } } } })
snap({ id = "khs compressor", pic = "comp", pw = 200, w = 376, name = "COMPRESSOR",
  p = { thr = "Threshold", ratio = "Ratio", att = "Attack", rel = "Release", mk = "Makeup", mode = "Mode" },
  rows = { { { "thr", "Thresh", "light", 0.7391 }, { "ratio", "Ratio", "light", 0.2038 }, { "mk", "Makeup", "mid", 0 } },
    { { "att", "Attack", "light", 0.5045 }, { "rel", "Release", "light", 0.5045 } } } })
snap({ id = "khs delay", pic = "delay", pw = 300, w = 476, name = "DELAY", col = GREEN,
  p = { time = "Delay Time (seconds)", steps = "Delay Time (steps)", note = "Delay Denominator", sync = "Sync Mode", fb = "Feedback",
    pan = "Pan", bounce = "Bounce", duck = "Duck", mix = "Mix", tone = "Tone" },
  rows = { { { "time", "Time", "light", 0.482 }, { "fb", "Feedb", "light", 0.5 }, { "mix", "Mix", "mid", 0.5 } },
    { { "pan", "Pan", "light", 0.5, true }, { "tone", "Tone", "light", 0.5, true }, { "duck", "Duck", "dark", 0 } } } })
snap({ id = "khs distortion", pic = "dist", pw = 200, w = 376, name = "DISTORTION",
  p = { drive = "Drive", bias = "Bias", spread = "Spread", type = "Type", dyn = "Dynamics", mix = "Mix", dc = "DC Filter" },
  rows = { { { "drive", "Drive", "light", 0.2315 }, { "bias", "Bias", "light", 0.5, true }, { "spread", "Spread", "light", 0 } },
    { { "dyn", "Dynam", "mid", 0.5 }, { "mix", "Mix", "mid", 1 } } } })
-- (a key that is on, off or one of a row)
local function key(dl, tr, i, p, id, x, y, w, s, on, v, tip, what, col)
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
    line(b - sp, live and BLUE or 0x8A8A8AFF, live and 0xE6F5FFFF or 0x9A9A9AFF)
    line(b + sp, COL, live and 0xFFF3EAFF or 0x9A9A9AFF)
    text(dl, x1 - 27, y1 - 17, "L", COL, true, 11)
    text(dl, x1 - 15, y1 - 17, "R", live and BLUE or 0x8A8A8AFF, true, 11)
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
snap({ id = "khs 3%-band eq", pic = "eq3", pw = 236, w = 416, name = "3-BAND EQ", col = GREEN,
  p = { low = "Low", mid = "Mid", high = "High", s1 = "Low Split", s2 = "High Split" },
  rows = { { { "low", "Low", "light", 0.5, true }, { "mid", "Mid", "light", 0.5, true }, { "high", "High", "light", 0.5, true } },
    { { "s1", "Split L", "mid", 0.6843 }, { "s2", "Split H", "mid", 0.3736 } } } })
snap({ id = "khs ladder filter", pic = "ladder", pw = 236, w = 416, name = "LADDER FILTER", col = BLUE,
  p = { cut = "Cutoff", res = "Resonance", drive = "Drive", bias = "Bias", topo = "Topology", sat = "Saturate" },
  rows = { { { "cut", "Cutoff", "light", 0.4459 }, { "res", "Reso", "light", 0 } }, { { "drive", "Drive", "mid", 0 }, { "bias", "Bias", "mid", 0.5, true } } } })
snap({ id = "khs comb filter", pic = "comb", pw = 236, w = 416, name = "COMB FILTER", col = BLUE,
  p = { cut = "Cutoff", mix = "Mix", pol = "Polarity", st = "Stereo" },
  rows = { {}, { { "cut", "Cutoff", "light", 0.4459 }, { "mix", "Mix", "mid", 1 } } } })
snap({ id = "khs bitcrush", pic = "crush", pw = 236, w = 460, cols = 4, name = "BITCRUSH",
  p = { rate = "Rate", bits = "Bits", adc = "ADC Quality", dac = "DAC Quality", dit = "Dither", qu = "Quantize", mix = "Mix" },
  rows = { { { "rate", "Rate", "light", 0.6403 }, { "bits", "Bits", "light", 1 }, { "qu", "Quant", "light", 1 }, { "mix", "Mix", "mid", 1 } },
    { { "adc", "ADC", "dark", 1 }, { "dac", "DAC", "dark", 0 }, { "dit", "Dither", "dark", 0 } } } })
snap({ id = "khs limiter", pic = "limit", pw = 200, w = 376, name = "LIMITER",
  p = { ig = "Input gain", og = "Output gain", thr = "Threshold", rel = "Release" },
  rows = { { { "ig", "In", "mid", 0.5, true }, { "thr", "Thresh", "light", 0.7692 }, { "og", "Out", "mid", 0.5, true } }, { { "rel", "Release", "light", 0.5045 } } } })
snap({ id = "khs gate", pic = "gate", pw = 200, w = 376, name = "GATE", col = GREEN,
  p = { att = "Attack", hold = "Hold", rel = "Release", thr = "Threshold", tol = "Tolerance", range = "Range", look = "Look-ahead", flip = "Flip" },
  rows = { { { "thr", "Thresh", "light", 0.4545 }, { "tol", "Toler", "light", 0.301 }, { "range", "Range", "light", 1 } },
    { { "att", "Attack", "mid", 0.3243 }, { "hold", "Hold", "mid", 0.4401 }, { "rel", "Release", "mid", 0.4455 } } } })
snap({ id = "khs dynamics", pic = "dyn", pw = 200, w = 470, cols = 5, name = "DYNAMICS",
  p = { ig = "In Gain", og = "Out Gain", lt = "Low Threshold", lr = "Low Ratio", ht = "High Threshold", hr = "High Ratio", rel = "Release", mix = "Mix", att = "Attack", knee = "Knee" },
  rows = { { { "lt", "Low thr", "light", 0.4 }, { "lr", "Low rat", "light", 0.5, true }, { "ht", "Hi thr", "light", 0.6 }, { "hr", "Hi rat", "light", 0.1693 }, { "knee", "Knee", "mid", 0.1 } },
    { { "att", "Attack", "mid", 0.5, true }, { "rel", "Release", "mid", 0.5, true }, { "ig", "In", "dark", 0.5, true }, { "og", "Out", "dark", 0.5, true }, { "mix", "Mix", "dark", 1 } } } })
snap({ id = "khs reverb", pic = "verb", pw = 270, w = 446, name = "REVERB", col = VIOLET,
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
        FC.fill(dl, q, #q // 2, al(side > 0 and GREEN or COL, 0.22))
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
  local x0, y0, x1, y1 = x + 5, y + 5, x + 5 + map.pw, y + h - 6
  screen(dl, x0, y0, x1, y1)
  SN[map.pic](o, c, dl, x0, y0, x1, y1)
  local rx, rw = x1 + 9, w - map.pw - 21
  text(dl, rx, y + 8, map.name, o.col, true, 11)
  listkey(dl, guid, x + w - 25, y0)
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
  local ACC = live and C.accent or 0x7A7A7AFF
  local FCOL, AMP, GRN = live and BLUE or 0x8A8A8AFF, live and 0xFFB52EFF or 0x8A8A8AFF, live and GREEN or 0x8A8A8AFF
  local y0, y1 = y + 5, y + h - 60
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
  screen(dl, fx0, y0, fx1, y1)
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
  listkey(dl, guid, x + w - 25, y0)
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

function FC.draw(c, tr, i, guid, x, y, w, h, dl)
  local t = r.time_precise()
  ctx = FC.ctx()
  FC.f, FC.fb = fonts()
  D.pane(dl, x + 1, y + 3, x + w - 1, y + h - 3)
  FC[c.map.kind](c, tr, i, guid, x, y, w, h, dl)
  t = (r.time_precise() - t) * 1000
  local s = FC.stat
  s.n, s.t, s.max = s.n + 1, s.t + t, math.max(s.max, t)
end
return FC
