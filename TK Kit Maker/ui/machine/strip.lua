-- The browser beside the steps: find a sound, hear it, put it on a pad, without
-- the beat or the pads leaving the screen.
--
-- It shows the same folder the Library does, so the two never disagree about
-- where you are. What it looks for in there is its own: typing "kick" here
-- should not leave the Library empty-handed later.

local r = reaper
local Theme = require("core.theme")
local Duration = require("core.duration")
local Tags = require("core.tags")
local Similar = require("core.similar")
local Steps = require("core.steps")
local Browser = require("ui.browser_view")
local S = require("ui.studio")
local Kit = require("ui.machine.kit")
local Pads = require("ui.machine.pads")

local M = {}

M.WIDTH = 248
M.RAIL = 36
local ROW_H = 35

local KINDS = {
  { label = "All" },
  { label = "Kick", ids = { "kick", "808" } },
  { label = "Snare", ids = { "snare" } },
  { label = "Clap", ids = { "clap", "rim" } },
  { label = "Hat", ids = { "hihat", "hihat_open", "hihat_closed" } },
  { label = "Tom", ids = { "tom" } },
  { label = "Cymbal", ids = { "crash", "ride", "cymbal" } },
  { label = "Perc", ids = { "perc", "shaker" } },
}

local function state_of(app)
  app.strip = app.strip or { search = "", kind = 1, files = {} }
  return app.strip
end

local function leaf(path) return path:match("([^/\\]+)$") or path end

-- Goes on with something long. True while there is more to do.
local function go_on(app, job, first)
  return job:step(first and 30 or Steps.budget(app.sequencer and app.sequencer.playing))
end

-- Worked out again only when the folder, the words or the kind changed. In a
-- folder with a great many samples the list grows while you look at it.
local function matching(app)
  local st = state_of(app)
  local source = app.browser.files or {}
  if st.source == source and st.count == #source and st.seen_search == st.search and st.seen_kind == st.kind then
    if st.finding and not go_on(app, st.finding) then st.finding = nil end
    return st.files
  end
  if st.source ~= source or st.count ~= #source then st.by_kind = {} end
  st.source, st.count, st.seen_search, st.seen_kind = source, #source, st.search, st.kind
  st.to_top = true

  local kind, ids = st.kind, KINDS[st.kind].ids
  local base = ids and st.by_kind[kind] or (not ids and source) or nil
  local words = {}
  for w in st.search:lower():gmatch("%S+") do words[#words + 1] = w end
  if base and #words == 0 then
    st.files, st.finding = base, nil
    return st.files
  end

  local list = {}
  st.files = list
  st.finding = Steps.new(function(tick)
    for _, f in ipairs(base or source) do
      local fits = base ~= nil
      if not fits then
        for _, id in ipairs(ids) do
          if Kit.is(f, id) then fits = true break end
        end
      end
      if fits and #words > 0 then
        local low = f:lower()
        for _, w in ipairs(words) do
          if not low:find(w, 1, true) then fits = false break end
        end
      end
      if fits then list[#list + 1] = f end
      tick()
    end
    if ids and #words == 0 then st.by_kind[kind] = list end
  end)
  if not go_on(app, st.finding, true) then st.finding = nil end
  return st.files
end

-- ---------------------------------------------------------------------------
-- Sounds like
-- ---------------------------------------------------------------------------

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

local function unlike(st)
  if st.like and st.like.job then st.like.job:cancel() end
  st.like = nil
end

-- Orders the list by how much it sounds like this file. `slot` is the pad it
-- comes from, if any: then another pad brings its own sample along.
local function like(app, path, slot)
  local st = state_of(app)
  local at = st.like and st.like.at or 0
  unlike(st)
  st.like = { path = path, slot = slot, at = at, unknown = not Tags.ensure(path) }
  local role = Kit.role(path)
  if not role then return end
  for i, kind in ipairs(KINDS) do
    for _, id in ipairs(kind.ids or {}) do if id == role then st.kind = i end end
  end
end

-- Samples nobody looked at yet are measured as you go, and join the list. It
-- waits with moving them about while you point at it or are trying one.
local function files(app)
  local st = state_of(app)
  local base, L = matching(app), st.like
  if not L then return base end
  if L.base ~= base then
    if L.job then L.job:cancel() end
    L.base, L.job, L.ranked, L.ranking, L.list, L.asked = base, nil, nil, nil, nil, false
  end
  -- (there is no comparing with samples that are still being looked for)
  if st.finding then return {} end
  local few = L.ranked and #L.ranked < 12
  -- A long list takes a while to put in order, so that is done less often.
  local rest = math.max((few or not L.job) and 0.2 or 1, (L.cost or 0) * 10)
  local first = false
  if not L.ranking and (not L.ranked or (L.fresh and now() - L.ranked_at > rest
      and (few or not L.over) and not Kit.trial(app))) then
    L.fresh, first = false, true
    L.ranking = Steps.new(function(tick, job)
      local ranked = Similar.ranked(L.path, base, tick) or {}
      L.ranked, L.ranked_at, L.list, L.cost = ranked, now(), nil, job.spent
      if not L.asked then L.asked, L.job = true, Tags.new_job(base, false, tick) end
    end)
  end
  if L.ranking and not go_on(app, L.ranking, first) then L.ranking = nil end
  if not L.ranked then return {} end
  if not L.list or L.listed_at ~= L.at then
    if L.listed_at ~= L.at then st.to_top = true end
    L.list, L.listed_at = Similar.from(L.ranked, L.at), L.at
  end
  return L.list
end

local function measure(app)
  local L = state_of(app).like
  if not L or not L.job then return end
  -- One file a frame, and fewer while a beat plays or when they are slow to read.
  local began = now()
  if began < (L.rest_until or 0) then return end
  if not L.job:step(Tags.frame_budget() > 0 and 1 or 0) then L.job = nil end
  L.rest_until = now() + (now() - began)
  L.fresh = true
end

-- The slider of how far from it: "Alike", a line with a knob on it, "Different".
local function how_far(ctx, x, y, w, h, at)
  local C = Theme.colors
  local left, right = S.tw("small", "Alike") + 12, S.tw("small", "Different") + 12
  local tx, tw = x + left, w - left - right
  local _, hov, act = S.hit("##strip_alike", tx - 8, y, tw + 16, h)
  local out
  if act then
    out = S.clamp(((r.ImGui_GetMousePos(ctx)) - tx) / tw, 0, 1)
    if out < 0.04 then out = 0 elseif out > 0.96 then out = 1 end
  end
  local px, my = tx + tw * (out or at), y + h / 2
  S.label("small", x, y, h, at < 0.5 and C.text or C.text_dim, "Alike")
  S.right("small", x + w, y, h, at >= 0.5 and C.text or C.text_dim, "Different")
  S.rect(tx, my - 2, tx + tw, my + 2, C.well, 2)
  S.rect(tx, my - 2, px, my + 2, C.accent, 2)
  S.disc(px, my, (hov or act) and 7 or 6, C.accent)
  S.tip("At the left the list begins with what sounds most like it,\nat the right with what is least like it.")
  return out
end

local function like_row(app, x, y, w)
  local C, L = Theme.colors, state_of(app).like
  local note = L.unknown and "cannot be measured" or (L.job and L.job.total > 0 and string.format("measuring %d of %d", L.job.index, L.job.total)) or ""
  local nw = note ~= "" and S.tw("tiny", note) + 8 or 0
  S.label("small", x, y, 18, C.text_dim, "Like " .. Kit.clean_name(leaf(L.path)), w - nw)
  if nw > 0 then S.right("tiny", x + w, y, 18, C.text_faint, note) end
  L.at = how_far(app.ctx, x, y + 21, w, 24, L.at) or L.at
  return 21 + 24 + 8
end

-- ---------------------------------------------------------------------------

-- Trying goes on the pad itself. Otherwise you hear the file as it is.
local function pick(app, path, hear)
  app.browser.selected_file = path
  local audible = hear and app.browser.auto_audition ~= false
  if hear and app.browser.try_on_pad and Kit.open(app) then
    Browser.model.stop_preview(app.browser)
    if Kit.try(app, Kit.selected(app), path, audible) then return end
  end
  if audible then Browser.model.play_preview(app, path) end
end

local function drag_out(app, path)
  local ctx, state = app.ctx, app.browser
  if not r.ImGui_BeginDragDropSource then return end
  if not r.ImGui_BeginDragDropSource(ctx) then return end
  r.ImGui_SetDragDropPayload(ctx, "REAPER_MEDIAFOLDER", path)
  r.ImGui_Text(ctx, leaf(path))
  state.drag_sample_path = path
  state.drag_release_seen = false
  state.drag_mouse_was_down = true
  -- Alt makes it a real file drag, which any other sampler understands.
  local alt = r.ImGui_GetKeyMods and r.ImGui_Mod_Alt
    and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Alt()) ~= 0 or false
  state.drag_native_mode = alt
  if alt then
    Browser.model.alt_drag(app, path)
  else
    state.drag_native_snapshot, state.drag_native_state_snapshot = nil, nil
    state.native_drag_file = nil
  end
  r.ImGui_EndDragDropSource(ctx)
end

local function seconds(path, points)
  local s = points and points.length
  if not s and Duration.is_cached(path) then s = Duration.seconds(path) end
  if not s then return "" end
  return s < 10 and string.format("%.2f s", s) or string.format("%d s", math.floor(s + 0.5))
end

local function list(app, kit, x, y, w, h)
  local ctx, C = app.ctx, Theme.colors
  local st = state_of(app)
  local found = files(app)
  local slot = Kit.selected(app)
  local selected = app.browser.selected_file

  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0)
  local open = r.ImGui_BeginChild(ctx, "##strip_list", w, h, 0, 0)
  r.ImGui_PopStyleColor(ctx)
  r.ImGui_PopStyleVar(ctx)
  if not open then return end
  S.use(ctx)
  if st.to_top then
    r.ImGui_SetScrollY(ctx, 0)
    st.to_top = nil
  end

  -- The arrows walk the list, and play as they go.
  local trial = Kit.trial(app)
  local here = r.ImGui_IsWindowFocused(ctx)
    or (trial and r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()))
  if here and not r.ImGui_IsAnyItemActive(ctx) and #found > 0 then
    local step = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow()) and 1
      or (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow()) and -1 or 0)
    if step ~= 0 then
      local at = 0
      for i, f in ipairs(found) do if f == selected then at = i break end end
      at = S.clamp(at + step, 1, #found)
      selected = found[at]
      pick(app, selected, true)
      local top, scroll = (at - 1) * ROW_H, r.ImGui_GetScrollY(ctx)
      if top < scroll then r.ImGui_SetScrollY(ctx, top)
      elseif top + ROW_H > scroll + h then r.ImGui_SetScrollY(ctx, top + ROW_H - h) end
    end
  end

  if st.like then st.like.over = r.ImGui_IsWindowHovered(ctx) end
  local scroll = r.ImGui_GetScrollY(ctx)
  -- What only passes by is not read from disk to draw its waveform.
  if scroll ~= st.scroll_was then st.scroll_was, st.scrolled_at = scroll, now() end
  local passing = now() - st.scrolled_at < 0.12
  local ox, oy = r.ImGui_GetCursorScreenPos(ctx)
  local bar = #found * ROW_H > h and 12 or 0
  local rw = w - bar
  local first = math.max(1, math.floor(scroll / ROW_H) + 1)
  local last = math.min(#found, first + math.ceil(h / ROW_H) + 1)
  for i = first, last do
    local path = found[i]
    local ry = oy + (i - 1) * ROW_H
    local clicked, hov = S.hit("##file_" .. i, ox, ry, rw, ROW_H - 1)
    local is_sel = path == selected
    if clicked then pick(app, path, true) end
    if hov then
      if r.ImGui_IsMouseDoubleClicked(ctx, 0) and kit then Kit.load(app, slot, path) end
      S.tip(leaf(path) .. (app.browser.try_on_pad and "\n\nClick, or walk with the arrows, to hear it on the selected pad.\nEnter keeps it, Esc puts back what was there."
        or "\n\nDouble-click to load it on the selected pad, or drag it to any pad.\nAlt and drag takes the file to another plugin."))
    end
    if S.right_clicked() then
      pick(app, path, false)
      r.ImGui_OpenPopup(ctx, "##file_menu_" .. i)
    end
    drag_out(app, path)
    if r.ImGui_BeginPopup(ctx, "##file_menu_" .. i) then
      r.ImGui_BeginDisabled(ctx, kit == nil)
      if r.ImGui_MenuItem(ctx, "Load on pad " .. slot .. "##fm_load") then Kit.load(app, slot, path) end
      r.ImGui_EndDisabled(ctx)
      if r.ImGui_MenuItem(ctx, "Find samples that sound like this##fm_like") then like(app, path) end
      if r.ImGui_MenuItem(ctx, "Slice across the pads##fm_slice") then
        app.browser.selected_file, app.browser.slicing = path, true
        app.set_view("browser")
      end
      if r.ImGui_MenuItem(ctx, "Show the file in its folder##fm_show") then Browser.model.reveal(path) end
      r.ImGui_EndPopup(ctx)
    end

    if is_sel then S.rect(ox, ry, ox + rw, ry + ROW_H - 1, C.frame_bg, 5)
    elseif hov then S.rect(ox, ry, ox + rw, ry + ROW_H - 1, S.fade(C.frame_bg, 0.6), 5) end
    local points = Pads.outline(path, 18, nil, nil, passing)
    S.wave(points, 18, ox + 6, ry + 7, 54, 20, is_sel and C.accent or C.text_faint)
    local time = seconds(path, points)
    local tw = S.tw("tiny", time)
    S.label("small", ox + 68, ry, ROW_H - 1, is_sel and C.bright or C.text, Kit.clean_name(leaf(path)), rw - 68 - tw - 14)
    S.right("tiny", ox + rw - 6, ry, ROW_H - 1, C.text_faint, time)
  end
  S.finish(ox, oy + math.max(0, #found * ROW_H - 1), 1, 1)
  r.ImGui_EndChild(ctx)
  S.use(ctx)
end

-- The narrow bar that stays when the browser is put away.
function M.rail(app, x, y, w, h)
  local C = Theme.colors
  S.card(x, y, w, h)
  if S.iconbtn("##strip_show", x + (w - 28) / 2, y + 12, 28, "panel", false, "Show the browser", C.text_dim) then
    app.strip_hidden = false
    app.save()
  end
end

function M.draw(app, kit, x, y, w, h, can_hide)
  local C = Theme.colors
  local st, model = state_of(app), Browser.model
  S.card(x, y, w, h)
  local pad = 12
  local ix, iw, cy = x + pad, w - pad * 2, y + pad

  local col = model.selected_collection(app)
  local hide_w = can_hide and 34 or 0
  S.drop("##strip_col", ix, cy, iw - hide_w, 30, col and col.name or "Choose a folder", "Which folder to look in", "cap", not col)
  Pads.source_list(app, ix, cy, iw - hide_w, 30, "##strip_col")
  if can_hide and S.iconbtn("##strip_hide", ix + iw - 30, cy, 30, "panel", false, "Hide the browser") then
    app.strip_hidden = true
    app.save()
  end
  cy = cy + 38

  local changed, text = S.input("##strip_search", ix, cy, iw, 30, st.search, "Find a sample", 32)
  if changed then st.search = text end
  S.icon("search", ix + 10, cy + 8, 14, C.text_faint)
  if st.search ~= "" and S.iconbtn("##strip_clear", ix + iw - 27, cy + 3, 24, "close", false, "Clear") then st.search = "" end
  cy = cy + 38

  local cw = math.floor((iw - 5 * 3) / 4)
  for i, kind in ipairs(KINDS) do
    local px = ix + ((i - 1) % 4) * (cw + 5)
    local py = cy + math.floor((i - 1) / 4) * 29
    if S.pill("##kind_" .. i, px, py, cw, 25, kind.label, i == st.kind and "on" or "dim", nil, "small") then st.kind = i end
  end
  cy = cy + 2 * 29 + 5

  -- Asked for from the menu of a pad.
  if app.like_request then
    like(app, app.like_request.path, app.like_request.slot)
    app.like_request = nil
  end
  local slot = Kit.selected(app)
  local pad_info = kit and kit.pads[slot]
  local file, L = app.browser.selected_file, st.like
  local half = math.floor((iw - 6) / 2)
  local trying = app.browser.try_on_pad == true
  if S.pill("##strip_try", ix, cy, half, 27, "Try on pad", trying and "on" or nil,
      "Puts what you click, or walk to with the arrows, on the selected pad at once,\nso you hear it in the beat. Enter keeps it, Esc puts back what was there.", "small", "grid") then
    app.browser.try_on_pad = not trying
    if trying then Kit.keep(app) end
    app.save()
  end
  local source = pad_info and pad_info.path or file
  if S.pill("##strip_like", ix + half + 6, cy, iw - half - 6, 27, "Sounds like", L and "on" or (not source and "off" or nil),
      "Puts the samples that sound like the one on the selected pad first.\nFor another sample: right-click it.", "small", "search") then
    if L then unlike(st) elseif source then like(app, source, pad_info and pad_info.path and slot or nil) end
  end
  cy = cy + 27 + 8
  L = st.like
  -- Another pad brings its own sample along, but not while you are choosing.
  if L and L.slot and L.slot ~= slot and pad_info and pad_info.path then
    like(app, pad_info.path, slot)
    L = st.like
  end
  measure(app)
  if L then cy = cy + like_row(app, ix, cy, iw) end

  local foot = 34 + 10
  local lh = y + h - pad - foot - cy
  local found = files(app)
  if #found == 0 then
    local why
    if col and Browser.model.is_loading(app) then
      why = Browser.model.loading_text(app)
    elseif st.finding or (L and L.ranking) then
      why = "Looking through the samples..."
    elseif not col then
      why = "Choose a folder with samples above, or add one. It will be in the Library too."
    elseif #(app.browser.files or {}) == 0 then
      why = "There are no samples in this folder."
    elseif L then
      why = L.unknown and "That sample could not be measured, so there is nothing to compare with."
        or (L.job and "Listening to the samples in this folder. The first ones appear in a moment." or "Nothing else here to compare it with. Try All, or another folder.")
    else
      why = "Nothing here matches. Try fewer letters, or All."
    end
    S.paragraph("small", ix + 2, cy + 8, iw - 4, C.text_dim, why)
  elseif lh > ROW_H then
    list(app, kit, ix - 6, cy, iw + 12, lh)
  end

  local fy = y + h - pad - 34
  file = app.browser.selected_file
  local ready = file and pad_info
  local auto = app.browser.auto_audition ~= false
  if Kit.trial(app) then
    local kw = math.floor((iw - 40 - 6) / 2)
    if S.pill("##strip_keep", ix, fy, kw, 34, "Keep", "fill", "Keeps this sample on the pad (Enter)") then Kit.keep(app) end
    if S.pill("##strip_back", ix + kw + 6, fy, iw - 40 - 6 - kw, 34, "Put back", nil, "Puts back what was on the pad (Esc)") then Kit.put_back(app) end
  elseif S.pill("##strip_load", ix, fy, iw - 40, 34, pad_info and ("Load on " .. (pad_info.empty and "pad " .. slot or pad_info.name)) or "Load on pad",
      not ready and "off" or nil, "Puts the chosen sample on the selected pad. A beat that plays carries on.") and ready then
    Kit.load(app, slot, file)
  end
  if S.iconbtn("##strip_auto", ix + iw - 34, fy, 34, "speaker", auto, auto and "Samples play when you click them" or "Samples stay silent when you click them") then
    app.browser.auto_audition = not auto
    app.save()
  end
end

return M
