-- The slicer: cuts the selected sample of the Library across the pads.
--
-- It has a place of its own at the foot of the Library and always gets the
-- height it needs; what stands above it gives way. Before, it shared a strip
-- under the sample list, and in a window that was not high enough its waveform
-- was what went missing.
--
-- Nothing is written to disk. Every pad gets the same file with a start and an
-- end of its own, so a cut can still be moved on the pad afterwards.

local r = reaper
local Theme = require("core.theme")
local Slice = require("core.slice")
local Peaks = require("core.peaks")
local WavCues = require("core.wavcues")
local Duration = require("core.duration")
local Browser = require("ui.browser_view")
local S = require("ui.studio")
local Kit = require("ui.machine.kit")

local M = {}

local PADS = 16
local GAP = 12
local PAD = 12
local ROW = 28
-- What the Library needs to be of any use above it.
local LEAST = 300
local NEAR = 5 -- how close to a cut the mouse takes hold of it

local clamp = S.clamp

function M.open(app) return app.browser.slicing == true end

-- How high it wants to be in a page this wide.
local function height(w) return w < 640 and 270 or 236 end

-- Splits the page: what is left for the Library, and where the slicer starts.
-- Nothing is left for the Library when there is no room for both.
function M.split(app, w, h)
  if not M.open(app) then return h, nil end
  local own = height(w)
  local rest = h - own - GAP
  if rest < LEAST then return 0, 0 end
  return rest, rest + GAP
end

-- ---------------------------------------------------------------------------
-- The cuts
-- ---------------------------------------------------------------------------

local function state_of(app)
  app.slicer = app.slicer or { mode = "transients", parts = 16, bars = 1, division = "1/16", sens = 0.5, shift = 0, from = 1 }
  return app.slicer
end

-- The boundaries as parts of the file, for the mode that is chosen. Made again
-- when a setting changes and not before, so what was moved by hand stays.
local function cuts(st, path, length)
  local key = table.concat({ path, st.mode, st.parts, st.bars, st.division, st.sens, st.shift }, "|")
  if st.key == key then return st.points end
  st.key, st.from, st.edited, st.held = key, 1, false, nil
  local points = {}
  if st.mode == "transients" then
    for _, t in ipairs(Peaks.transients(path, st.sens) or {}) do
      -- A cut that is pushed off the front belongs at the start of the file.
      local at = clamp((t + st.shift / 1000) / length, 0, 1)
      if at < 1 and (#points == 0 or at > points[#points]) then points[#points + 1] = at end
    end
  elseif st.mode == "cues" then
    local info = WavCues.read(path)
    for i, cue in ipairs(info and info.frames and info.cues or {}) do points[i] = cue.frame / info.frames end
  else
    local n = math.min(Slice.MAX_SLICES, Slice.count(st.mode == "grid" and st or { parts = st.parts }))
    for i = 1, n do points[i] = (i - 1) / n end
  end
  st.points = points
  return points
end

local function choose(st, path)
  if st.path == path then return end
  st.path = path
  local info = WavCues.read(path)
  st.cues = info and #info.cues or 0
  -- A file that carries its own cuts almost always wants them used.
  if st.cues > 1 then
    if st.mode ~= "cues" then st.mode_before = st.mode end
    st.mode = "cues"
  elseif st.mode == "cues" then
    st.mode = st.mode_before or "transients"
  end
end

-- What goes on the pads: { pad =, start01 =, stop01 =, label = } for each.
local function plan_of(st, path, length)
  local points = cuts(st, path, length)
  if #points == 0 then return nil end
  if st.from > #points then st.from = 1 end
  local times = {}
  for i, p in ipairs(points) do times[i] = p * length end
  local plan = Slice.from_times(times, length, { pads = PADS, from = st.from })
  if plan and st.mode == "cues" and not st.edited then
    local info = WavCues.read(path)
    for _, s in ipairs(plan.slices) do
      local cue = info and info.cues[s.index]
      if cue then s.label = cue.label end
    end
  end
  return plan
end

-- ---------------------------------------------------------------------------
-- The waveform
-- ---------------------------------------------------------------------------

local function hear(app, path, s)
  if s then Browser.model.play_preview(app, path, s.start01, s.stop01) end
end

local function slice_at(plan, t)
  for _, s in ipairs(plan and plan.slices or {}) do
    if t >= s.start01 and t < s.stop01 then return s end
  end
end

local function wave(app, st, path, plan, x, y, w, h)
  local ctx, C, state = app.ctx, Theme.colors, app.browser
  local points = st.points
  -- All of it, or the part that is on the pads when there is more than that.
  local v0, v1 = 0, 1
  if plan and #points > PADS then
    local a, b = plan.slices[1].start01, plan.slices[#plan.slices].stop01
    local room = (b - a) * 0.015
    v0, v1 = math.max(0, a - room), math.min(1, b + room)
  end
  -- (held still while a cut is dragged, or it would run from the mouse)
  if st.held and st.view then v0, v1 = st.view[1], st.view[2] else st.view = { v0, v1 } end
  local span = math.max(1e-6, v1 - v0)
  local function px(t) return x + (t - v0) / span * w end

  local _, hov, act = S.hit("##slice_wave", x, y, w, h)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local t = clamp(v0 + (mx - x) / w * span, 0, 1)
  local near, dist
  if hov or act then
    for i, p in ipairs(points) do
      local d = math.abs(px(p) - mx)
      if d <= NEAR and (not dist or d < dist) then near, dist = i, d end
    end
  end

  if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    -- On a cut it goes, anywhere else one comes. The first stays: it says where
    -- pad 1 begins.
    if near and near > 1 then
      table.remove(points, near)
    elseif not near then
      points[#points + 1] = t
      table.sort(points)
    end
    st.held, st.pressed, st.edited = nil, nil, true
    Browser.model.stop_preview(state)
  elseif r.ImGui_IsItemActivated(ctx) then
    st.held, st.moved = near, false
    st.pressed = not near and slice_at(plan, t) or nil
    hear(app, path, st.pressed)
  end
  if st.held then
    if act then
      local i = st.held
      local want = clamp(t, (points[i - 1] or -0.001) + 0.001, (points[i + 1] or 1.001) - 0.001)
      if points[i] and r.ImGui_IsMouseDragging(ctx, 0, 2) and want ~= points[i] then
        points[i], st.moved, st.edited = want, true, true
      end
    else
      -- Let go: what it cuts now is what you want to hear.
      if st.moved and points[st.held] then hear(app, path, slice_at(plan, points[st.held] + 1e-6)) end
      st.held = nil
    end
  elseif st.pressed and act then
    -- Out of the waveform with it, to a pad.
    if r.ImGui_BeginDragDropSource and r.ImGui_BeginDragDropSource(ctx) then
      local s = st.pressed
      r.ImGui_SetDragDropPayload(ctx, "REAPER_MEDIAFOLDER", path)
      r.ImGui_Text(ctx, "Slice " .. s.index)
      state.drag_sample_path, state.drag_release_seen, state.drag_mouse_was_down = path, false, true
      state.drag_native_mode, state.native_drag_file = false, nil
      state.drag_slice = { from = s.start01, to = s.stop01, name = M.name(s) }
      r.ImGui_EndDragDropSource(ctx)
    end
  elseif not act then
    st.pressed = nil
  end
  if near or st.held then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW()) end

  S.rect(x, y, x + w, y + h, C.well, 6)
  S.clip(x, y, x + w, y + h)
  local under = hov and not near and not st.held and slice_at(plan, t) or nil
  local playing = state.preview and state.preview_path == path and state.preview_range or nil
  for _, s in ipairs(plan and plan.slices or {}) do
    local a, b = px(s.start01), px(s.stop01)
    local live = playing and math.abs(playing[1] - s.start01) < 1e-6
    local c = live and C.accent_dim or (under and under.pad == s.pad and C.frame_hover) or (s.pad % 2 == 0 and S.fade(C.frame_bg, 0.75)) or nil
    if c then S.rect(a, y, b, y + h, c) end
  end
  local n = math.max(16, math.floor(w / 2))
  local shape = Peaks.outline(path, n, v0, v1)
  if shape then
    S.wave(shape, n, x, y + 20, w, h - 26, S.mix(C.text_dim, C.text, 0.35), nil)
  else
    S.centre("small", x, y, w, h, C.text_dim, "This sample cannot be read", 20)
  end
  for i, p in ipairs(points) do
    local lx = math.floor(px(p) + 0.5)
    local s = plan and plan.slices[i - st.from + 1]
    if lx >= x - 1 and lx <= x + w + 1 then
      local lit = st.held == i or (not st.held and near == i)
      S.line(lx, y, lx, y + h, not s and C.border or (lit and C.bright or C.accent), lit and 2 or 1)
      if s then
        local label = tostring(s.pad)
        local fw = S.tw("tiny", label) + 8
        if px(s.stop01) - lx > fw + 1 then
          S.rect(lx, y, lx + fw, y + 15, lit and C.bright or C.accent, 2)
          S.centre("tiny", lx, y, fw, 15, C.on_accent, label)
        end
      end
    end
  end
  -- Where the sound has got to.
  if state.preview and state.preview_path == path and r.CF_Preview_GetValue then
    local ok, pos = r.CF_Preview_GetValue(state.preview, "D_POSITION")
    if ok and pos then
      local at = px((pos + (state.preview_from or 0)) / st.length)
      if at > x and at < x + w then S.line(at, y, at, y + h, C.bright, 1) end
    end
  end
  S.unclip()
  S.frame(x, y, x + w, y + h, C.border, 6)
  -- Said until you have done it once: it is in the way of what you look at.
  if act then app.slicer_known = true end
  if hov and not act and not app.slicer_known then
    r.ImGui_SetTooltip(ctx, near and "Drag to move this cut, double-click to take it away"
      or "Click to hear a slice, drag it onto a pad.\nDouble-click to add a cut.")
  end
end

-- ---------------------------------------------------------------------------
-- Onto the pads
-- ---------------------------------------------------------------------------

-- What a pad with this slice on it is called.
function M.name(s)
  local label = s.label and s.label:gsub("^%s+", ""):gsub("%s+$", "") or ""
  return label ~= "" and label or string.format("Slice %d", s.index)
end

local function say(app, text) app.foot_note, app.foot_note_at = text, r.time_precise() end

local function to_new_kit(app, path, plan)
  local track = Browser.model.slices_to_kit(app, path, plan, M.name)
  if not track then return say(app, "The kit could not be made") end
  Kit.show(app, track)
  say(app, string.format("New kit with %d slices", #plan.slices))
end

local function to_this_kit(app, path, plan)
  local done = Kit.load_slices(app, path, plan.slices, M.name)
  say(app, done > 0 and string.format("%d slices on the pads", done) or "The slices could not be loaded")
end

-- ---------------------------------------------------------------------------
-- The card
-- ---------------------------------------------------------------------------

local function leaf(path) return path:match("([^/\\]+)$") or path end

local function close(app)
  app.browser.slicing = false
  Browser.model.stop_preview(app.browser)
end
M.close = close

local MODES = {
  { id = "transients", label = "Transients", tip = "Find the hits and cut in front of each one.\nFor a loop that was played, which no grid fits." },
  { id = "cues", label = "Cues", tip = "The cuts that are in the file itself, such as those\nof a kit that Kit Maker wrote as one file." },
  { id = "parts", label = "Equal parts", tip = "As many pieces of the same length as you say" },
  { id = "grid", label = "Bars", tip = "Say how many bars it is and how fine to cut" },
}

-- The settings, side by side and on a second row where they do not fit. Returns
-- where the next thing under them can start.
local function settings(app, st, plan, x, y, w)
  local ctx, C = app.ctx, Theme.colors
  local cx, cy = x, y
  local function room(need)
    if cx > x and cx + need > x + w then cx, cy = x, cy + ROW + 6 end
    local at = cx
    cx = cx + need + 8
    return at, cy
  end

  local items, at = {}, 1
  for _, m in ipairs(MODES) do
    if m.id ~= "cues" or st.cues > 1 then
      items[#items + 1] = { label = m.label, tip = m.tip, id = m.id }
      if m.id == st.mode then at = #items end
    end
  end
  local picked, total = S.seg("##slice_mode", cx, cy, ROW, items, at)
  if picked then st.mode = items[picked].id end
  cx = cx + total + 8

  if st.mode == "transients" then
    local ax, ay = room(112)
    local v = S.dragval("##slice_sens", ax, ay, 112, ROW, st.sens * 100, 0, 100, string.format("Sensitivity %.0f", st.sens * 100),
      "Higher finds softer hits too. Double-click for 50.", 50, 0.5)
    if v then st.sens = math.floor(v + 0.5) / 100 end
    ax, ay = room(96)
    v = S.dragval("##slice_shift", ax, ay, 96, ROW, st.shift, -50, 50, string.format("Shift %+.0f ms", st.shift),
      "Moves every cut. A little to the left catches the very start\nof a hit, which is only found once it has risen.", 0, 0.25)
    if v then st.shift = math.floor(v + 0.5) end
  elseif st.mode == "parts" then
    local ax, ay = room(96)
    local v = S.dragval("##slice_parts", ax, ay, 96, ROW, st.parts, 2, 64, string.format("%.0f parts", st.parts), "Double-click for 16", 16, 0.2)
    if v then st.parts = math.floor(v + 0.5) end
  elseif st.mode == "grid" then
    local ax, ay = room(80)
    local v = S.dragval("##slice_bars", ax, ay, 80, ROW, st.bars, 1, 8, st.bars == 1 and "1 bar" or string.format("%.0f bars", st.bars), "How long the loop is", 1, 0.05)
    if v then st.bars = math.floor(v + 0.5) end
    ax, ay = room(80)
    S.drop("##slice_div", ax, ay, 80, ROW, st.division, "How fine to cut")
    if S.drop_list("##slice_div", ax, ay, 80, ROW) then
      for _, d in ipairs(Slice.DIVISIONS) do
        if r.ImGui_Selectable(ctx, d.label .. "##slice_div_" .. d.label, st.division == d.label) then st.division = d.label end
      end
      r.ImGui_EndPopup(ctx)
    end
    -- The one number that says whether the bars are right.
    local bpm = Slice.implied_bpm(st.length, st.bars)
    if bpm then
      local text = string.format("%.0f BPM", bpm)
      local odd = bpm < 60 or bpm > 200
      local need = S.tw("small", text)
      ax, ay = room(need)
      S.label("small", ax, ay, ROW, odd and C.warning or C.text_dim, text)
      S.hit("##slice_bpm", ax, ay, need, ROW)
      S.tip(odd and "That is an unlikely tempo: look at the number of bars" or "The tempo of this loop, if the number of bars is right")
    end
  end

  -- More cuts than pads: which of them.
  local count = #(st.points or {})
  if count > PADS then
    local to = math.min(count, st.from + PADS - 1)
    local text = string.format("%d-%d of %d", st.from, to, count)
    local tw = S.tw("small", string.format("%d-%d of %d", count, count, count))
    local ax, ay = room(tw + ROW * 2 + 8)
    if S.iconbtn("##slice_prev", ax, ay, ROW, "left", false, "The sixteen before these") then st.from = math.max(1, st.from - PADS) end
    S.centre("small", ax + ROW, ay, tw + 8, ROW, C.text, text)
    if S.iconbtn("##slice_next", ax + ROW + tw + 8, ay, ROW, "right", false, "The sixteen after these") and st.from + PADS <= count then
      st.from = st.from + PADS
    end
  end
  if st.edited then
    local ax, ay = room(64)
    if S.pill("##slice_reset", ax, ay, 64, ROW, "Reset", "dim", "Forget what you changed by hand", "small") then st.key = nil end
  end
  return cy + ROW
end

-- `alone`: the Library is not in view, so stepping through it is done here.
function M.draw(app, kit, x, y, w, h, alone)
  local C, state, st = Theme.colors, app.browser, state_of(app)
  local path = state.selected_file
  S.card(x, y, w, h)
  local ix, iy, iw = x + PAD, y + 10, w - PAD * 2
  local right = ix + iw

  if S.iconbtn("##slice_close", right - ROW, iy, ROW, "close", false, "Close the slicer") then return close(app) end
  right = right - ROW - 8
  if alone then
    if S.iconbtn("##slice_up", ix, iy, ROW, "up", false, "The sample before this one") then Browser.model.step(app, -1) end
    if S.iconbtn("##slice_down", ix + ROW, iy, ROW, "down", false, "The next sample") then Browser.model.step(app, 1) end
    ix = ix + ROW * 2 + 6
  end
  if not path or path == "" then
    S.label("bold", ix, iy, ROW, C.text, "Slicer", right - ix)
    S.centre("body", x, y + 30, w, h - 40, C.text_dim, "Choose a loop in the list to cut it across the pads", 20)
    return
  end

  local length = Duration.seconds(path)
  if not length or length <= 0 then
    S.label("bold", ix, iy, ROW, C.text, leaf(path), right - ix)
    S.centre("body", x, y + 30, w, h - 40, C.text_dim, "This sample cannot be read", 20)
    return
  end
  st.length = length
  choose(st, path)
  local plan = plan_of(st, path, length)

  -- What it is, and where it goes.
  local new_w, this_w = math.ceil(S.tw("bold", "New kit")) + 24, math.ceil(S.tw("body", "On this kit")) + 22
  local ready = plan ~= nil
  if S.pill("##slice_new", right - new_w, iy, new_w, ROW, "New kit", ready and "fill" or "off",
    "Make a new kit with these slices on its pads.\nThe kit you have stays as it is.") then to_new_kit(app, path, plan) end
  right = right - new_w - 8
  if kit then
    if S.pill("##slice_here", right - this_w, iy, this_w, ROW, "On this kit", ready and "line" or "off",
      "Put these slices on the pads of the kit you have,\nin place of what is there. One undo puts it back.") then to_this_kit(app, path, plan) end
    right = right - this_w - 8
  end
  local whole = state.preview and state.preview_path == path and not state.preview_range
  if S.iconbtn("##slice_play", ix, iy, ROW, whole and "stop" or "play", false, whole and "Stop" or "Play all of it") then
    if whole then Browser.model.stop_preview(state) else Browser.model.play_preview(app, path) end
  end
  ix = ix + ROW + 6
  local facts = string.format("%.2f s, %d %s", length, #st.points, #st.points == 1 and "slice" or "slices")
  local fw = S.tw("small", facts)
  local name_w = right - ix
  if name_w > fw + 110 then
    local tw = S.label("bold", ix, iy, ROW, C.text, leaf(path), name_w - fw - 12)
    S.label("small", ix + tw + 10, iy, ROW, C.text_dim, facts)
  else
    S.label("bold", ix, iy, ROW, C.text, leaf(path), name_w)
  end

  local top = settings(app, st, plan, x + PAD, iy + ROW + 8, iw)
  wave(app, st, path, plan, x + PAD, top + 8, iw, y + h - PAD - top - 8)
end

return M
