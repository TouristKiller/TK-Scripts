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
function FC.parse(s)
  local l = s:lower():gsub(",", ".")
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
    c = { n = n, v = v or 0, s = s or "" }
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
  knobs = { { "thr", "Thresh", "light", 0.5 }, { "ratio", "Ratio", "light", 0.0303 }, { "knee", "Knee", "mid", 0 }, { "att", "Attack", "light", 0.006 },
    { "rel", "Release", "light", 0.02 }, { "rms", "RMS", "dark", 0.005 }, { "dry", "Dry", "dark", 0 }, { "wet", "Wet", "dark", 0.5 } },
  keys = { { "arel", "AUTO REL", "Auto release: the release follows the signal" }, { "amk", "MAKE-UP", "Auto make-up: the level the compression takes off comes back" } } }

-- (which plug-in it is: its file, so a renamed one is found too)
FC.MAPS = { { "reaeq", reaeq }, { "reacomp", reacomp } }
function FC.get(tr, i, guid)
  local c = FC.cache[guid]
  if c ~= nil then return c end
  c = false
  local ok, id = r.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
  local _, ty = r.TrackFX_GetNamedConfigParm(tr, i, "fx_type")
  id = ok and id:lower():match("([^/\\]*)$") or ""
  if ty:find("^VST") then
    for _, e in ipairs(FC.MAPS) do
      if id:match("^" .. e[1] .. "[%._<(]") then c = { map = e[2] } break end
    end
  end
  if c and c.map.p then                             -- (all of its names must be there, else the plain list)
    c.p = {}
    local first = {}
    for p = 0, r.TrackFX_GetNumParams(tr, i) - 1 do
      local n = select(2, r.TrackFX_GetParamName(tr, i, p, ""))
      if not first[n] then first[n] = p end
    end
    for k, n in pairs(c.map.p) do
      c.p[k] = first[n]
      if not first[n] then c = false break end
    end
  end
  if c and c.map.ok and not c.map.ok(tr, i) then c = false end
  FC.cache[guid] = c
  return c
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
local function knob(dl, tr, i, guid, p, id, label, sty, cx, cy, reset, bip)
  local modded = (S.mods[guid] or {})[p]
  D.bwknob(tr, i, p, id, dl, cx, cy, 10, sty, label:lower(), function()
    local _, f = value(tr, i, guid, p, F.get_norm(tr, i, p))
    return label .. " " .. (f ~= "" and f or (select(2, r.TrackFX_GetFormattedParamValue(tr, i, p, ""))))
  end, reset, bip)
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
    if FC.GAINED[e.t] then knob(dl, tr, i, guid, e.pg, "##fcg", "Gain", "light", kx + 50, ky, 0.5, true) end
    knob(dl, tr, i, guid, e.pq, "##fcq", "Width", "light", kx + 100, ky, 0.5, false)
    local po = map.out(tr, i)
    r.ImGui_DrawList_AddLine(dl, kx + 129, by + 4, kx + 129, by + 44, 0x3A3A3AFF, 1)
    if po then knob(dl, tr, i, guid, po, "##fco", "Output", "dark", kx + 160, ky, 0.5, true) end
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
    knob(dl, tr, i, guid, P[it[1]], "##fck" .. k, it[2], it[3], x + 5 + st * (k - 0.5), ky, it[4], false)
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
  return (select(2, r.TrackFX_GetParamName(tr, i, 2, ""))) == "1: Enabled" and (select(2, r.TrackFX_GetParamName(tr, i, 11, ""))) == "1: Pan"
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
    D.warp = warp
    knob(dl, tr, i, guid, p, id, label, sty, kx + c * ks, ky, reset, bip)
    D.warp = nil
  end
  if inb then
    local nm = FC.divname(st.beat)
    if D.nbtn(dl, "##fcdd", kx - 19, ky - 9, 38, 18, nm, false, st.col, "The time in notes: choose") then r.ImGui_OpenPopup(ctx, "##fcdiv") end
    D.bwlabel(dl, kx, ky + 17, "Note", mods[P("beat")] and C.mod or 0xB4B4B4FF)
  else kn(0, P("ms"), "##fcd1", "Time", "light", 0.025, false, 3) end
  kn(1, P("fb"), "##fcd2", "Feedback", "light", 0)
  kn(2, P("vol"), "##fcd3", "Level", "light", 0.5)
  kn(3, P("pan"), "##fcd4", "Pan", "dark", 0.5, true)
  kn(4, P("width"), "##fcd5", "Width", "dark", 1, true)
  kn(5, P("lo"), "##fcd6", "Lo cut", "dark", 0, false, 3)
  kn(6, P("hi"), "##fcd7", "Hi cut", "dark", 1, false, 3)
  kn(7, P("bits"), "##fcd8", "Bits", "dark", 1)
  r.ImGui_DrawList_AddLine(dl, kx + 7.65 * ks, by + 4, kx + 7.65 * ks, by + 44, 0x3A3A3AFF, 1)
  kn(8.3, map.wet, "##fcd9", "Wet", "mid", 0.25)
  kn(9.3 - 0.15, map.dry, "##fcd0", "Dry", "mid", 0.5)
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
      if U.mi(t, nil, k == cur) then M.tset(tr, i, p, (k - 1) / (n - 1), what) end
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
