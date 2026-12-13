-- The selected pad: what part of its sample it plays, and how.

local r = reaper
local Theme = require("core.theme")
local RS5K = require("core.rs5k")
local Drum = require("core.drum")
local Params = require("core.seq.rs5k_params")
local History = require("core.seq.history")
local Peaks = require("core.peaks")
local S = require("ui.studio")
local Kit = require("ui.machine.kit")

local M = {}

M.HEIGHT = 116
-- A line of headings with the switches beside them, and the knobs under it.
local HEAD, KNOBS = 26, 36
local KNOB_W = 58
local clamp = S.clamp

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

-- ---------------------------------------------------------------------------
-- One turn of a knob is one thing to undo, so the point waits until it is done.
-- ---------------------------------------------------------------------------

local pending = nil

local function flush()
  if not pending then return end
  if not r.ValidatePtr2 or r.ValidatePtr2(0, pending.track, "MediaTrack*") then
    History.note(pending.track, pending.what, 3)
  end
  pending = nil
end

-- The track whose plug-in is turned: the pad's own, or the bus of the kit when
-- the pad is one of the drum engine's.
local function owner(row)
  return Drum.is(row.fx) and (Drum.locate(row.track)) or row.track
end

local function later(track, what)
  if pending and (pending.track ~= track or pending.what ~= what) then flush() end
  pending = { track = track, what = what, at = now() }
end

-- Every frame, also when the editor is not on screen.
function M.tick(ctx)
  if pending and now() - pending.at > 0.4 and not r.ImGui_IsMouseDown(ctx, 0) then flush() end
end

-- ---------------------------------------------------------------------------
-- The knobs
-- ---------------------------------------------------------------------------

local function ms(v)
  if v >= 1000 then return string.format("%.2f s", v / 1000) end
  return string.format(v < 10 and "%.1f ms" or "%.0f ms", v)
end

-- The five the sequencer also drives. They are kept as the pad's own setting,
-- on top of which a step may go up or down.
local function time_knob(kind, label)
  return {
    kind = kind, label = label, reset = 0, show = ms,
    to = function(v) return clamp(v / 2000, 0, 1) ^ (1 / 3) end,
    from = function(p) return 2000 * p ^ 3 end,
  }
end

local SOUND = {
  { kind = "pitch", label = "Pitch", reset = 0, centre = 0.5, notch = 1 / 48,
    to = function(v) return (v + 24) / 48 end,
    from = function(p) return S.fine() and p * 48 - 24 or math.floor(p * 48 - 24 + 0.5) end,
    show = function(v) return (math.abs(v - math.floor(v + 0.5)) < 0.005 and "%+d st" or "%+.2f st"):format(
      math.abs(v - math.floor(v + 0.5)) < 0.005 and math.floor(v + 0.5) or v) end,
    tip = "Semitones. Hold Shift for anything in between." },
  { kind = "pan", label = "Pan", reset = 0, centre = 0.5,
    to = function(v) return (v + 100) / 200 end,
    from = function(p) return math.floor(p * 200 - 100 + 0.5) end,
    show = function(v)
      v = math.floor(v + 0.5)
      return v == 0 and "centre" or (math.abs(v) .. (v < 0 and "% L" or "% R"))
    end },
  { kind = "volume", label = "Volume", reset = 0,
    to = function(v) return (clamp(v + 60, 0, 66) / 66) ^ 2 end,
    from = function(p) return math.floor((-60 + 66 * p ^ 0.5) * 10 + 0.5) / 10 end,
    show = function(v) return string.format("%+.1f dB", v) end },
}
local ATTACK, RELEASE = time_knob("attack", "Attack"), time_knob("release", "Release")

local function base_knob(app, D, pad, k, x, y, colour)
  local row = pad.row
  local playing = app.sequencer.playing == true
  local v = Params.pad_value(row.track, row.fx, k.kind, playing)
  local pos, why = S.knob("##pk_" .. k.kind, x, y, KNOB_W, 56, clamp(k.to(v), 0, 1), k.label, k.show(v),
    { centre = k.centre, colour = colour, notch = k.notch, tip = k.tip })
  local want = why == "reset" and k.reset or (pos and k.from(pos)) or nil
  if want and math.abs(want - v) > 1e-6 then
    Params.set_pad_base(row.track, row.fx, k.kind, want)
    -- The step that sounds now puts its own offset back on top.
    if playing and D and app.sequencer.lane_applied_step then app.sequencer.lane_applied_step[pad.slot] = nil end
    later(owner(row), "Kit Maker: pad " .. k.label:lower())
  end
end

-- What only the drum engine has, in its own units.
local function hertz(v)
  if v >= 1000 then return string.format(v >= 10000 and "%.0f kHz" or "%.1f kHz", v / 1000) end
  return string.format("%.0f Hz", v)
end

local function percent(v) return string.format("%.0f%%", v) end
local function of_hundred(v) return v / 100 end
local function to_hundred(p) return math.floor(p * 100 + 0.5) end

local ENGINE = {
  decay = { name = "Decay", reset = 15000, show = ms,
    to = function(v) return (v / 15000) ^ (1 / 3) end, from = function(p) return 15000 * p ^ 3 end },
  sustain = { name = "Sustain", reset = 0,
    to = function(v) return ((v + 60) / 60) ^ 2 end,
    from = function(p) return math.floor((60 * p ^ 0.5 - 60) * 10 + 0.5) / 10 end,
    show = function(v) return v <= -60 and "silent" or string.format("%.1f dB", v) end },
  filter = { name = "Filter", reset = 0, centre = 0.5,
    to = function(v) return (v + 100) / 200 end,
    from = function(p) return math.floor(p * 200 - 100 + 0.5) end,
    show = function(v)
      if math.abs(v) < 0.5 then return "off" end
      return v < 0 and "< " .. hertz(20000 * math.exp(v * 0.0580914)) or "> " .. hertz(20 * math.exp(v * 0.0639693))
    end,
    tip = "Left takes the highs away, right the lows.\nDouble-click for off." },
  resonance = { name = "Resonance", label = "Reso", reset = 0, to = of_hundred, from = to_hundred, show = percent,
    tip = "How much the filter sings where it cuts" },
  drive = { name = "Drive", reset = 0, to = of_hundred, from = to_hundred, show = percent,
    tip = "Warmth first, then dirt" },
}

local function engine_knob(pad, which, x, y, colour)
  local row, k = pad.row, ENGINE[which]
  local label = k.label or k.name
  local v = Drum.get(row.track, row.fx, k.name) or k.reset
  local pos, why = S.knob("##pk_" .. which, x, y, KNOB_W, 56, clamp(k.to(v), 0, 1), label, k.show(v),
    { centre = k.centre, colour = colour, tip = k.tip })
  local want = why == "reset" and k.reset or (pos and k.from(pos)) or nil
  if want and math.abs(want - v) > 1e-6 then
    Drum.set(row.track, row.fx, k.name, want)
    later(owner(row), "Kit Maker: pad " .. k.name:lower())
  end
end

-- Decay and sustain are the sampler's alone.
local function plain_knob(pad, name, label, reset, curve, x, y, colour)
  local row = pad.row
  local idx = RS5K.param_index(row.track, row.fx, name, name)
  local off = idx < 0
  local norm = off and 0 or (tonumber(r.TrackFX_GetParamNormalized(row.track, row.fx, idx)) or 0)
  local text = ""
  if not off and r.TrackFX_GetFormattedParamValue then
    local ok, s = r.TrackFX_GetFormattedParamValue(row.track, row.fx, idx, "")
    text = ok and s or ""
    if tonumber(text) then text = name == "decay" and ms(tonumber(text)) or string.format("%.1f dB", tonumber(text)) end
  end
  local pos, why = S.knob("##pk_" .. name, x, y, KNOB_W, 56, clamp(norm, 0, 1) ^ (1 / curve), label, text,
    { off = off, colour = colour })
  local want = why == "reset" and reset or (pos and pos ^ curve) or nil
  if want and not off and math.abs(want - norm) > 1e-7 then
    r.TrackFX_SetParamNormalized(row.track, row.fx, idx, want)
    later(row.track, "Kit Maker: pad " .. label:lower())
  end
end

-- ---------------------------------------------------------------------------
-- The sample
-- ---------------------------------------------------------------------------

local function wave(app, pad, x, y, w, h, colour)
  local ctx, C = app.ctx, Theme.colors
  local row = pad.row
  S.rect(x, y, x + w, y + h, C.well, 6)
  local from, to = RS5K.get_range(row.track, row.fx)
  local ranged = from ~= nil
  from, to = clamp(tonumber(from) or 0, 0, 1), clamp(tonumber(to) or 1, 0, 1)
  local mx = r.ImGui_GetMousePos(ctx)

  if ranged then
    for i, side in ipairs({ "start", "end" }) do
      local at = i == 1 and from or to
      local hx = clamp(x + at * w, x, x + w)
      local _, hov, act = S.hit("##edge_" .. side, i == 1 and hx - 3 or hx - 8, y, 11, h)
      if hov or act then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW()) end
      if act and r.ImGui_IsMouseDragging(ctx, 0, 2) then
        local want = clamp((mx - x) / w, 0, 1)
        if i == 1 then want = math.min(want, to - 0.002) else want = math.max(want, from + 0.002) end
        if math.abs(want - at) > 1e-5 then
          if i == 1 then from = clamp(want, 0, 1) else to = clamp(want, 0, 1) end
          RS5K.set_range(row.track, row.fx, from, to)
          later(owner(row), "Kit Maker: sample " .. side)
        end
      elseif hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
        if i == 1 then from = 0 else to = 1 end
        RS5K.set_range(row.track, row.fx, from, to)
        later(owner(row), "Kit Maker: sample " .. side)
      end
      S.tip(side == "start" and "Where the sample starts. Double-click for the beginning."
        or "Where the sample ends. Double-click for the end.")
    end
  end
  S.hit("##pad_wave", x, y, w, h)
  if r.ImGui_IsItemActivated(ctx) then Kit.play(app, pad.slot) end
  if r.ImGui_IsItemDeactivated(ctx) then Kit.release(app, pad.slot) end

  local n = math.max(16, math.floor(w / 3))
  local points = Peaks.outline(pad.path, n)
  if points then
    S.wave(points, n, x + 2, y + 8, w - 4, h - 16, colour, S.fade(colour, 0.22), from, to)
  else
    S.centre("small", x, y, w, h, C.text_dim, "This sample cannot be read. Look for it with Find missing samples in the kit menu.", 20)
  end
  if ranged then
    for i, at in ipairs({ from, to }) do
      local lx = clamp(x + at * w, x + 1, x + w - 1)
      S.rect(lx - 1, y, lx + 1, y + h, C.accent)
      if i == 1 then S.rect(lx, y, lx + 7, y + 10, C.accent, 1) else S.rect(lx - 7, y + h - 10, lx, y + h, C.accent, 1) end
    end
  end
  if Drum.is(row.fx) then
    local _, place = Drum.activity(row.track, row.fx)
    if place then S.line(x + place * w, y + 2, x + place * w, y + h - 2, C.bright, 1) end
  end
  -- Where a preview of this file has got to.
  local st = app.browser
  if st.preview and st.preview_path == pad.path and points and points.length and r.CF_Preview_GetValue then
    local ok, pos = r.CF_Preview_GetValue(st.preview, "D_POSITION")
    if ok and pos and pos > 0 and pos < points.length then
      local px = x + pos / points.length * w
      S.line(px, y + 2, px, y + h - 2, C.bright, 1)
    end
  end
  return points
end

-- ---------------------------------------------------------------------------
-- A pad of the drum engine
-- ---------------------------------------------------------------------------

local function change(pad, what, fn)
  local row = pad.row
  flush()
  fn(row.track, row.fx)
  later(owner(row), "Kit Maker: pad " .. what)
end

local function reverse_width() return math.ceil(S.tw("small", "Reverse")) + 18 end

local function reverse(pad, x, y)
  local track, fx = pad.row.track, pad.row.fx
  local back = Drum.reversed(track, fx)
  if S.pill("##pad_reverse", x, y, reverse_width(), 24, "Reverse", back and "on" or "dim", "Play the sample backwards", "small") then
    change(pad, "reverse", function(t, f) Drum.set_play(t, f, Drum.obeys_note_off(t, f), not back) end)
  end
end

local function choke_group(app, pad, x, y, w)
  local ctx = app.ctx
  local choke = math.floor((Drum.get(pad.row.track, pad.row.fx, "Choke") or 0) + 0.5)
  S.drop("##pad_choke", x, y, w, 24, choke == 0 and "No choke" or "Choke " .. choke,
    "Pads in the same choke group cut each other off,\nas a closed hat does with an open one", "small", choke == 0)
  if S.drop_list("##pad_choke", x, y, w, 24) then
    for n = 0, 8 do
      local label = n == 0 and "No choke group" or "Group " .. n
      if r.ImGui_MenuItem(ctx, label .. "##choke_" .. n, nil, n == choke) and n ~= choke then
        change(pad, "choke group", function(t, f) Drum.set(t, f, "Choke", n) end)
      end
    end
    r.ImGui_EndPopup(ctx)
  end
end

local function how_it_ends(_, pad, x, y)
  local track, fx = pad.row.track, pad.row.fx
  local gate = Drum.obeys_note_off(track, fx)
  local picked = S.seg("##pad_gate", x, y - 1, 26, {
    { label = "One-shot", w = 76, tip = "Every hit rings out to the end of the sample" },
    { label = "Gate", w = 54, tip = "The sound stops when the note does, with the time Release gives it" },
  }, gate and 2 or 1, "small")
  if picked then
    change(pad, "one-shot or gate", function(t, f) Drum.set_play(t, f, picked == 2, Drum.reversed(t, f)) end)
  end
end

-- `switches` go beside the heading, as wide as they are told; `least` is what
-- they need.
local SECTIONS = {
  { label = "Sound", knobs = 3, least = 88, switches = choke_group, draw = function(app, D, pad, x, y, colour)
    for i, k in ipairs(SOUND) do base_knob(app, D, pad, k, x + (i - 1) * KNOB_W, y, colour) end
  end },
  { label = "Envelope", knobs = 4, least = 134, switches = how_it_ends, draw = function(app, D, pad, x, y, colour)
    base_knob(app, D, pad, ATTACK, x, y, colour)
    engine_knob(pad, "decay", x + KNOB_W, y, colour)
    engine_knob(pad, "sustain", x + KNOB_W * 2, y, colour)
    base_knob(app, D, pad, RELEASE, x + KNOB_W * 3, y, colour)
  end },
  { label = "Filter", knobs = 3, draw = function(_, _, pad, x, y, colour)
    engine_knob(pad, "filter", x, y, colour)
    engine_knob(pad, "resonance", x + KNOB_W, y, colour)
    engine_knob(pad, "drive", x + KNOB_W * 2, y, colour)
  end },
}
local SECTION_GAP = 22
local ALL_W = (3 + 4 + 3) * KNOB_W + SECTION_GAP * 2
local ONE_W = 4 * KNOB_W

-- Returns what is left of the width for the sample, and how much of the line
-- above the sample is taken by switches.
local function engine_sections(app, D, pad, ix, iy, iw, y, h, colour)
  local C = Theme.colors
  local all = iw - ALL_W - SECTION_GAP >= 380
  local sx = ix + iw - (all and ALL_W or ONE_W)
  local ky = iy + KNOBS
  if all then
    for i, s in ipairs(SECTIONS) do
      if i > 1 then S.line(sx - SECTION_GAP / 2, iy + 4, sx - SECTION_GAP / 2, y + h - 12, C.separator, 1) end
      S.label("cap", sx + 6, iy, HEAD, C.text, s.label)
      if s.switches then
        local taken = 6 + math.ceil(S.tw("cap", s.label)) + 10
        local room = s.knobs * KNOB_W - taken
        local wide = math.min(room, s.least + 14)
        s.switches(app, pad, sx + s.knobs * KNOB_W - wide, iy + 1, wide)
      end
      s.draw(app, D, pad, sx, ky, colour)
      sx = sx + s.knobs * KNOB_W + SECTION_GAP
    end
    local ww, rw = iw - ALL_W - SECTION_GAP, reverse_width()
    reverse(pad, ix + ww - rw, iy + 1)
    return ww, rw
  end
  -- No room for all three: one at a time.
  local at = clamp(app.pad_section or 1, 1, #SECTIONS)
  local each = math.floor((ONE_W - 10) / #SECTIONS)
  local items = {}
  for i, s in ipairs(SECTIONS) do items[i] = { label = s.label, w = each } end
  local picked = S.seg("##pad_section", sx + 4, iy, 26, items, at, "small")
  if picked then app.pad_section, at = picked, picked end
  local s, ww = SECTIONS[at], iw - ONE_W - SECTION_GAP
  s.draw(app, D, pad, sx, ky, colour)
  -- (the heading is a choice here, so the switches stand above the sample)
  local taken = 0
  if s.switches then
    taken = math.min(s.least, ww)
    s.switches(app, pad, ix + ww - taken, iy + 1, taken)
  end
  if at == 1 then
    local rw = reverse_width()
    if ww >= taken + rw + 6 then
      taken = taken + rw + 6
      reverse(pad, ix + ww - taken, iy + 1)
    else
      reverse(pad, sx + s.knobs * KNOB_W, ky + 7)
    end
  end
  return ww, taken
end

function M.draw(app, D, kit, x, y, w, h)
  local C = Theme.colors
  local pad = kit.pads[Kit.selected(app)]
  S.card(x, y, w, h)
  local m = 14
  local ix, iy, iw = x + m, y + 8, w - m * 2
  local colour = C.family[pad.family] or C.accent
  if not (pad.row and pad.row.has_rs5k and pad.path) then
    S.label("h2", ix, iy, 26, C.text, pad.name, iw)
    S.paragraph("small", ix, iy + 30, math.min(iw, 460), C.text_dim,
      "This pad is empty. Drag a sample here from the browser, or choose one and press Load.")
    return
  end

  local engine = Drum.is(pad.row.fx)
  local full = iw >= 780
  local knobs = full and 7 or (iw >= 560 and 5 or 3)
  local gap = 22
  local kw = knobs * KNOB_W + (knobs > 3 and gap or 0)
  local ww, taken
  if engine then ww, taken = engine_sections(app, D, pad, ix, iy, iw, y, h, colour) else ww = iw - kw - gap end

  local btn_w = engine and (taken > 0 and taken or -10) or math.ceil(S.tw("small", "Open sampler")) + 20
  local name = S.fit("h2", pad.name, math.max(0, math.min(ww - btn_w - 10, math.max(ww * 0.5, 90))))
  if ww - btn_w > 40 then S.label("h2", ix, iy, 26, C.bright, name) end
  local nx = ix + S.tw("h2", name) + 10
  local file = pad.path:match("([^/\\]+)$") or pad.path
  local room = ix + ww - btn_w - 10 - nx
  if room > 40 then S.label("small", nx, iy + 1, 26, C.text_dim, file, room) end
  if not engine and S.pill("##open_rs5k", ix + ww - btn_w, iy + 1, btn_w, 24, "Open sampler", "dim", "ReaSamplOmatic5000, with everything this strip leaves out", "small") then
    Kit.open_sampler(app, pad.slot)
  end
  wave(app, pad, ix, iy + 32, ww, y + h - 12 - (iy + 32), colour)
  if engine then return end

  local kx = ix + ww + gap
  local ky = iy + KNOBS
  S.label("cap", kx + 6, iy, 26, C.text, "Sound")
  for i, k in ipairs(SOUND) do base_knob(app, D, pad, k, kx + (i - 1) * KNOB_W, ky, colour) end
  if knobs > 3 then
    local ex = kx + 3 * KNOB_W + gap
    S.line(ex - gap / 2, iy + 4, ex - gap / 2, y + h - 12, C.separator, 1)
    S.label("cap", ex + 6, iy, 26, C.text, "Envelope")
    base_knob(app, D, pad, ATTACK, ex, ky, colour)
    if full then
      plain_knob(pad, "decay", "Decay", 1, 3, ex + KNOB_W, ky, colour)
      plain_knob(pad, "sustain", "Sustain", 1, 1, ex + KNOB_W * 2, ky, colour)
    end
    base_knob(app, D, pad, RELEASE, ex + KNOB_W * (full and 3 or 1), ky, colour)
    if not Params.rs5k_obeys_note_off(pad.row.track, pad.row.fx) and iw >= 560 then
      local hx = ex + 6 + math.ceil(S.tw("cap", "Envelope")) + 10
      S.label("tiny", hx, iy + 1, 26, C.text_faint, "Release needs Note-off", ex + (knobs - 3) * KNOB_W - hx)
    end
  end
end

return M
