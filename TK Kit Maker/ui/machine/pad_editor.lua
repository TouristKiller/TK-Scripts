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
local Pads = require("ui.machine.pads")
local PadOutput = require("core.pad_output")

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

local function set_base(app, D, pad, k, want, what)
  local row = pad.row
  Params.set_pad_base(row.track, row.fx, k.kind, want)
  -- The step that sounds now puts its own offset back on top.
  if app.sequencer.playing == true and D and app.sequencer.lane_applied_step then
    app.sequencer.lane_applied_step[pad.slot] = nil
  end
  later(owner(row), "Kit Maker: pad " .. (what or k.label:lower()))
end

local function base_knob(app, D, pad, k, x, y, colour)
  local row = pad.row
  local playing = app.sequencer.playing == true
  local v = Params.pad_value(row.track, row.fx, k.kind, playing)
  local pos, why = S.knob("##pk_" .. k.kind, x, y, KNOB_W, 56, clamp(k.to(v), 0, 1), k.label, k.show(v),
    { centre = k.centre, colour = colour, notch = k.notch, tip = k.tip })
  local want = why == "reset" and k.reset or (pos and k.from(pos)) or nil
  if want and math.abs(want - v) > 1e-6 then set_base(app, D, pad, k, want) end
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
-- The envelope, as a line over the sample
-- ---------------------------------------------------------------------------

-- Both samplers go straight up in the attack, then towards the sustain by the
-- same part of what is left every moment: the decay is the time to 1/e. The
-- corner people look for is where that is as good as done, so the point sits at
-- three times the decay.
local CORNER = 3
local LEFT_AT_CORNER = math.exp(-CORNER)

local function gain_of(db) return db <= -59.95 and 0 or 10 ^ (db / 20) end
local function db_of(gain) return gain <= 0.001 and -60 or math.max(-60, 20 * math.log(gain, 10)) end

-- RS5k's sustain is a gain up to +6 dB, so 0 dB is halfway.
local RS5K_LOUDEST = 2

-- Times in ms, sustain as a gain. `fixed`: an RS5k too old to have a decay.
local function read_envelope(app, pad)
  local track, fx = pad.row.track, pad.row.fx
  local playing = app.sequencer.playing == true
  local e = {
    attack = Params.pad_value(track, fx, "attack", playing),
    release = Params.pad_value(track, fx, "release", playing),
    speed = 2 ^ (Params.pad_value(track, fx, "pitch", playing) / 12),
  }
  if Drum.is(fx) then
    e.decay = Drum.get(track, fx, "Decay") or 15000
    e.sustain = gain_of(Drum.get(track, fx, "Sustain") or 0)
    e.gate, e.back = Drum.obeys_note_off(track, fx), Drum.reversed(track, fx)
  else
    local d, s = RS5K.param_index(track, fx, "decay", "decay"), RS5K.param_index(track, fx, "sustain", "sustain")
    e.fixed = d < 0 or s < 0
    e.decay = e.fixed and 15000 or 10 + 14990 * (tonumber(r.TrackFX_GetParamNormalized(track, fx, d)) or 1)
    e.sustain = e.fixed and 1 or tonumber(r.TrackFX_GetParamNormalized(track, fx, s)) * RS5K_LOUDEST
    e.gate = Params.rs5k_obeys_note_off(track, fx)
  end
  return e
end

-- The level at a time, as long as the note is held.
local function level_at(e, t)
  if t < e.attack then return t / e.attack end
  if math.abs(e.sustain - 1) < 1e-4 then return 1 end
  if e.decay <= 0 then return e.sustain end
  return e.sustain + (1 - e.sustain) * math.exp(-(t - e.attack) / e.decay)
end

local function set_body(pad, e, decay, sustain)
  local row = pad.row
  if Drum.is(row.fx) then
    Drum.set(row.track, row.fx, "Decay", clamp(decay, 0, 15000))
    Drum.set(row.track, row.fx, "Sustain", db_of(sustain))
  else
    r.TrackFX_SetParamNormalized(row.track, row.fx, RS5K.param_index(row.track, row.fx, "decay", "decay"),
      clamp((decay - 10) / 14990, 0, 1))
    r.TrackFX_SetParamNormalized(row.track, row.fx, RS5K.param_index(row.track, row.fx, "sustain", "sustain"),
      clamp(sustain / RS5K_LOUDEST, 0, 1))
  end
  later(owner(row), "Kit Maker: pad decay and sustain")
end

local grab = nil

-- Where everything is on the screen, or nil when there is nothing to show it on.
-- A reversed pad starts at the end and goes to the left, and so does its line.
local function envelope_layout(app, pad, length, x, y, w, h, from, to)
  if not length or length <= 0 or to <= from then return nil end
  local e = read_envelope(app, pad)
  e.x, e.y, e.w, e.top, e.foot = x, y, w, y + 8, y + h - 8
  e.dir = e.back and -1 or 1
  e.origin = x + (e.back and to or from) * w
  e.span = (to - from) * length * 1000 / e.speed
  e.per_ms = w * e.speed / (length * 1000)
  e.px = (to - from) * w
  return e
end

local function x_at(e, t) return e.origin + e.dir * t * e.per_ms end
-- (an RS5k can be louder than the top: there the line stays just above it)
local function y_at(e, level) return e.foot - (e.foot - e.top) * math.min(level, 1.06) end

-- Where the release starts. A note may stop anywhere; it is shown as if it
-- stops just in time to be silent at the end.
local function release_at(e) return math.max(0, e.span - e.release) end

-- The three points. They go before the edges of the sample: where they meet,
-- the point is the one that is hard to get hold of.
local function envelope_points(app, D, pad, e)
  local ctx = app.ctx
  if e.px < 48 then grab = nil return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  local least = 12 / e.per_ms
  -- In this order and never on top of each other, also when the times are.
  local at_attack = math.min(e.attack, e.span - least * 2)
  local at_release = math.max(release_at(e), at_attack + least * 2)
  local last = e.gate and at_release - least or e.span

  local function point(id, t, text, hint, cursor, move, reset)
    local px, py = clamp(x_at(e, t), e.x + 5, e.x + e.w - 5), y_at(e, level_at(e, t))
    local _, hov, act = S.hit("##env_" .. id, px - 7, py - 7, 14, 14)
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      grab = nil
      reset()
    elseif act then
      if not grab or grab.id ~= id or grab.slot ~= pad.slot then
        grab = { id = id, slot = pad.slot, dx = x_at(e, t) - mx, dy = py - my, mx = mx, my = my }
      end
      -- (straight up leaves the time as it was, and sideways the level)
      grab.across = grab.across or math.abs(mx - grab.mx) > 2
      grab.along = grab.along or math.abs(my - grab.my) > 2
      if grab.across or grab.along then
        move((mx + grab.dx - e.origin) * e.dir / e.per_ms, clamp((e.foot - my - grab.dy) / (e.foot - e.top), 0, 1),
          grab.across, grab.along)
      end
    elseif grab and grab.id == id then
      grab = nil
    end
    if hov or act then
      r.ImGui_SetMouseCursor(ctx, cursor())
      r.ImGui_SetTooltip(ctx, act and text() or text() .. "\n" .. hint)
    end
    e.points = e.points or {}
    e.points[#e.points + 1] = { x = px, y = py, live = hov or act }
  end
  -- Closer than a pixel to nothing is nothing.
  local function time(t, hi) return t * e.per_ms < 1 and 0 or math.floor(math.min(t, hi) * 10 + 0.5) / 10 end

  point("attack", at_attack,
    function() return "Attack " .. ms(e.attack) end, "Drag sideways. Double-click for none.", r.ImGui_MouseCursor_ResizeEW,
    function(t, _, across)
      if not across then return end
      local want = time(math.min(t, e.span), 2000)
      if math.abs(want - e.attack) > 1e-6 then
        e.attack = want
        set_base(app, D, pad, ATTACK, want)
      end
    end, function() e.attack = 0 set_base(app, D, pad, ATTACK, 0) end)

  if not e.fixed then
    local corner = e.attack + CORNER * e.decay
    point("body", clamp(corner, at_attack + least, last),
      function()
        return "Decay " .. ms(e.decay) .. "\nSustain " .. (e.sustain <= 0.001 and "silent" or string.format("%.1f dB", db_of(e.sustain)))
      end, "Sideways for the decay, up and down for the sustain.\nDouble-click to let it ring.", r.ImGui_MouseCursor_ResizeAll,
      function(t, level, across, along)
        local decay, sustain = e.decay, e.sustain
        -- A decay that goes on past the sample has no corner to pull down, so
        -- there it comes along.
        if across or corner > last then
          decay = math.max(Drum.is(pad.row.fx) and 0 or 10, (math.min(t, e.span) - e.attack) / CORNER)
          decay = math.floor(decay * 10 + 0.5) / 10
        end
        if along then
          sustain = clamp((level - LEFT_AT_CORNER) / (1 - LEFT_AT_CORNER), 0, 1)
          if sustain > 0.985 then sustain = 1 elseif sustain < 0.01 then sustain = 0 end
        end
        if math.abs(decay - e.decay) > 0.05 or math.abs(sustain - e.sustain) > 1e-3 then
          e.decay, e.sustain = decay, sustain
          set_body(pad, e, decay, sustain)
        end
      end, function() e.decay, e.sustain = 15000, 1 set_body(pad, e, 15000, 1) end)
  end

  if e.gate then
    point("release", at_release,
      function() return "Release " .. ms(e.release) end,
      "How long it goes on after the note stops. Drag sideways.\nDouble-click for none.", r.ImGui_MouseCursor_ResizeEW,
      function(t, _, across)
        if not across then return end
        local want = time(clamp(e.span - t, 0, e.span), 2000)
        if math.abs(want - e.release) > 1e-6 then
          e.release = want
          set_base(app, D, pad, RELEASE, want)
        end
      end, function() e.release = 0 set_base(app, D, pad, RELEASE, 0) end)
  end
end

-- The sample as loud as the envelope leaves it, or the points themselves when it
-- leaves them alone.
local shaped = {}
local function shape(e, points, n)
  if e.attack * e.per_ms < 1 and math.abs(e.sustain - 1) < 1e-4 then return points end
  for i = 1, n do
    local t = ((i - 0.5) / n * e.w + e.x - e.origin) * e.dir / e.per_ms
    shaped[i] = (points[i] or 0) * (t < 0 and 0 or level_at(e, t))
  end
  return shaped
end

local function envelope_line(e)
  local C = Theme.colors
  local line, faint = S.fade(C.bright, 0.85), S.fade(C.bright, 0.4)
  local off = e.gate and release_at(e) or e.span
  local function stretch(t1, t2, c)
    local steps = math.max(1, math.ceil((t2 - t1) * e.per_ms / 4))
    for i = 1, steps do
      local a, b = t1 + (t2 - t1) * (i - 1) / steps, t1 + (t2 - t1) * i / steps
      S.line(x_at(e, a), y_at(e, level_at(e, a)), x_at(e, b), y_at(e, level_at(e, b)), c, 1.5)
    end
  end
  S.clip(e.x, e.y, e.x + e.w, e.foot + 8)
  local up = math.min(e.attack, off)
  S.line(x_at(e, 0), y_at(e, 0), x_at(e, up), y_at(e, level_at(e, up)), line, 1.5)
  if off > up then
    if math.abs(e.sustain - 1) < 1e-4 then S.line(x_at(e, up), y_at(e, 1), x_at(e, off), y_at(e, 1), line, 1.5)
    else stretch(up, off, line) end
  end
  if e.gate and e.release > 0 then
    -- (from here it is the note that decides)
    local from = level_at(e, off)
    S.line(x_at(e, off), y_at(e, from), x_at(e, off + e.release), y_at(e, 0), faint, 1.5)
  end
  for _, p in ipairs(e.points or {}) do
    S.disc(p.x, p.y, p.live and 5 or 4, p.live and C.accent or C.bright)
    S.ring(p.x, p.y, p.live and 5 or 4, C.well, 1)
  end
  S.unclip()
end

-- ---------------------------------------------------------------------------
-- The sample
-- ---------------------------------------------------------------------------

local function wave(app, D, pad, x, y, w, h, colour)
  local ctx, C = app.ctx, Theme.colors
  local row = pad.row
  S.rect(x, y, x + w, y + h, C.well, 6)
  local from, to = RS5K.get_range(row.track, row.fx)
  local ranged = from ~= nil
  from, to = clamp(tonumber(from) or 0, 0, 1), clamp(tonumber(to) or 1, 0, 1)
  local mx = r.ImGui_GetMousePos(ctx)
  local n = math.max(16, math.floor(w / 3))
  local points = Peaks.outline(pad.path, n)
  local env = points and envelope_layout(app, pad, points.length, x, y, w, h, from, to)
  if env then envelope_points(app, D, pad, env) end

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

  if points then
    local heard = env and shape(env, points, n) or points
    local dim = S.fade(colour, 0.22)
    if heard ~= points then S.wave(points, n, x + 2, y + 8, w - 4, h - 16, dim, dim) end
    S.wave(heard, n, x + 2, y + 8, w - 4, h - 16, colour, heard == points and dim or 0, from, to)
  else
    S.centre("small", x, y, w, h, C.text_dim, "This sample cannot be read. Look for it with Find missing samples in the kit menu.", 20)
  end
  if ranged then
    for i, at in ipairs({ from, to }) do
      local lx = clamp(x + at * w, x + 1, x + w - 1)
      S.rect(lx - 1, y, lx + 1, y + h, C.accent)
      if i == 1 then S.rect(lx, y + h - 10, lx + 7, y + h, C.accent, 1) else S.rect(lx - 7, y + h - 10, lx, y + h, C.accent, 1) end
    end
  end
  if env then envelope_line(env) end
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

-- Beside Reverse, for a kit on one track. Returns how much of the line it took.
local OUT_W = 136
local function output(app, pad, right, y, room)
  if not PadOutput.can(pad.row) or room < OUT_W then return 0 end
  local label, fine = Pads.output_label(pad)
  local x = right - OUT_W
  S.drop("##pad_output", x, y, OUT_W, 24, "Out: " .. label, fine and "Where this pad comes out: on the track of the kit with the rest,\nor on a track of its own, with its own fader and effects"
    or "The track this pad came out on is gone, so you do not hear it.\nChoose another one.", "small", PadOutput.of(pad.row) == 0)
  if not fine then S.frame(x, y, x + OUT_W, y + 24, Theme.colors.danger, 6, 1.5) end
  if S.drop_list("##pad_output", x, y, OUT_W, 24) then
    Pads.output_items(app, pad, "po_")
    r.ImGui_EndPopup(app.ctx)
  end
  return OUT_W + 6
end

-- The effects of a pad. Returns how much of the line it took.
local FX_W = 44
local function effects(app, pad, right, y, room)
  local track, can_make, count = Kit.effects(pad)
  if not (track or can_make) or room < FX_W then return 0 end
  if S.pill("##pad_fx", right - FX_W, y, FX_W, 24, count > 0 and "FX " .. count or "FX", count > 0 and "on" or "dim",
      can_make and "Effects on this pad. It gets a track of its own for them,\nand REAPER opens the window to put them in."
        or "Effects on this pad: opens the FX window of its track", "small") then
    Kit.open_effects(app, pad.slot)
  end
  return FX_W + 6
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
    rw = rw + output(app, pad, ix + ww - rw - 6, iy + 1, ww - rw - 200)
    return ww, rw + effects(app, pad, ix + ww - rw - 6, iy + 1, ww - rw - 120)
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
      taken = taken + output(app, pad, ix + ww - taken - 6, iy + 1, ww - taken - 160)
      taken = taken + effects(app, pad, ix + ww - taken - 6, iy + 1, ww - taken - 60)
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
  local open_w = btn_w
  if not engine then btn_w = btn_w + effects(app, pad, ix + ww - btn_w - 6, iy + 1, ww - btn_w - 60) end
  local name = S.fit("h2", pad.name, math.max(0, math.min(ww - btn_w - 10, math.max(ww * 0.5, 90))))
  if ww - btn_w > 40 then S.label("h2", ix, iy, 26, C.bright, name) end
  local nx = ix + S.tw("h2", name) + 10
  local file = pad.path:match("([^/\\]+)$") or pad.path
  local room = ix + ww - btn_w - 10 - nx
  if room > 40 then S.label("small", nx, iy + 1, 26, C.text_dim, file, room) end
  if not engine and S.pill("##open_rs5k", ix + ww - open_w, iy + 1, open_w, 24, "Open sampler", "dim", "ReaSamplOmatic5000, with everything this strip leaves out", "small") then
    Kit.open_sampler(app, pad.slot)
  end
  wave(app, D, pad, ix, iy + 32, ww, y + h - 12 - (iy + 32), colour)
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
      plain_knob(pad, "sustain", "Sustain", 1 / RS5K_LOUDEST, 1, ex + KNOB_W * 2, ky, colour)
    end
    base_knob(app, D, pad, RELEASE, ex + KNOB_W * (full and 3 or 1), ky, colour)
    if not Params.rs5k_obeys_note_off(pad.row.track, pad.row.fx) and iw >= 560 then
      local hx = ex + 6 + math.ceil(S.tw("cap", "Envelope")) + 10
      S.label("tiny", hx, iy + 1, 26, C.text_faint, "Release needs Note-off", ex + (knobs - 3) * KNOB_W - hx)
    end
  end
end

return M
