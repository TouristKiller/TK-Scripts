-- What the pages that make kits are built from: cards side by side with the
-- name of every setting in front of it, and a bar at the foot that holds the
-- two things you cannot do without -- where it goes, and the button.

local r = reaper
local Theme = require("core.theme")
local Dialogs = require("core.dialogs")
local Duration = require("core.duration")
local Bias = require("core.bias")
local Rng = require("core.rng")
local S = require("ui.studio")

local M = {}

M.GAP = 12
-- From this width on the cards stand in two columns.
M.WIDE = 780
-- Where a setting starts, behind its name.
M.LABEL = 100
local PAD, HEAD, ROW = 14, 40, 30

local heights = {}

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------

-- A line of text in the middle of a row, whatever stands beside it.
function M.text(ctx, text, colour, face)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  S.use(ctx)
  r.ImGui_Dummy(ctx, math.ceil(S.tw(face or "body", text)), ROW)
  S.label(face or "body", x, y, ROW, colour or Theme.colors.text_dim, text)
end

-- The name of a setting, with the next item behind it. `w` is that item's
-- width: negative leaves so much room at the right, nil takes everything.
function M.field(ctx, label, w)
  M.text(ctx, label)
  r.ImGui_SameLine(ctx, M.LABEL)
  r.ImGui_SetNextItemWidth(ctx, w or -1)
end

function M.tip(ctx, text)
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, text) end
end

-- A tick box as high as the fields, so it lines up with them. Returns whether
-- it was clicked, and what it is now.
function M.check(ctx, label, on, off)
  local C = Theme.colors
  local caption = label:gsub("##.*$", "")
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  S.use(ctx)
  local w = 16 + (caption ~= "" and 8 + math.ceil(S.tw("body", caption)) or 0)
  local clicked = r.ImGui_InvisibleButton(ctx, label, w, ROW) and not off
  local hov = r.ImGui_IsItemHovered(ctx) and not off
  local by = y + (ROW - 16) / 2
  if on then
    S.rect(x, by, x + 16, by + 16, off and C.frame_active or (hov and C.accent_hover or C.accent), 4)
    local ink = off and C.text_faint or C.on_accent
    S.line(x + 4, by + 8, x + 7, by + 11.5, ink, 2)
    S.line(x + 7, by + 11.5, x + 12, by + 4.5, ink, 2)
  else
    S.rect(x, by, x + 16, by + 16, C.well, 4)
    S.frame(x, by, x + 16, by + 16, hov and C.text_dim or C.border, 4)
  end
  if caption ~= "" then S.label("body", x + 24, y, ROW, off and C.text_faint or (hov and C.bright or C.text), caption) end
  if clicked then return true, not on end
  return false, on
end

-- A button no higher than a line of small text needs.
function M.small_button(ctx, id, label, style, tip)
  S.use(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  return (S.pill(id, x, y, math.ceil(S.tw("small", label)) + 18, 24, label, style, tip, "small"))
end

-- A choice with all its answers in view. Returns the number that was picked.
function M.choice(ctx, id, items, at)
  S.use(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local picked, w = S.seg(id, x, y, ROW, items, at)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_Dummy(ctx, w, ROW)
  return picked
end

-- On the same line when the next thing still fits there.
function M.flow(ctx, next_w, gap)
  gap = gap or 9
  local right = r.ImGui_GetItemRectMax(ctx)
  local wx = r.ImGui_GetWindowPos(ctx)
  if right + gap + next_w <= wx + r.ImGui_GetWindowWidth(ctx) then r.ImGui_SameLine(ctx, 0, gap) end
end

function M.rule(ctx)
  r.ImGui_Dummy(ctx, 0, 0)
  r.ImGui_Separator(ctx)
  r.ImGui_Dummy(ctx, 0, 0)
end

M.SHAPES = { { label = "All" }, { label = "Loops" }, { label = "One-shots" } }
M.SHAPE_IDS = { "all", "loop", "oneshot" }
function M.shape_at(mode) return mode == "loop" and 2 or (mode == "oneshot" and 3 or 1) end

-- How long the samples may be, and which way to lean. `sweep` adds the choice
-- that only a batch has.
function M.length(ctx, cfg, id, o, sweep)
  local changed, on = M.check(ctx, "Length##" .. id .. "_bias_enable", cfg.enabled == true)
  if changed then cfg.enabled = on end
  M.tip(ctx, "Steers the random pick towards shorter or longer samples\ninstead of picking flat random.")
  r.ImGui_SameLine(ctx, M.LABEL)
  r.ImGui_BeginDisabled(ctx, not cfg.enabled)
  r.ImGui_BeginDisabled(ctx, sweep == true and cfg.sweep == true)
  r.ImGui_SetNextItemWidth(ctx, -101)
  local c_changed, c_value = r.ImGui_SliderDouble(ctx, "##" .. id .. "_bias_center", cfg.center or 0.5, 0, 1, Bias.length_label(cfg.center or 0.5))
  if c_changed then cfg.center = c_value end
  r.ImGui_EndDisabled(ctx)
  M.tip(ctx, "Left = shortest samples, right = longest samples.")
  r.ImGui_SameLine(ctx)
  r.ImGui_SetNextItemWidth(ctx, -1)
  local f_changed, f_value = r.ImGui_SliderInt(ctx, "##" .. id .. "_bias_focus", math.floor((cfg.focus or 0) * 100 + 0.5), 0, 100, "focus %d%%")
  if f_changed then cfg.focus = f_value / 100 end
  M.tip(ctx, "0% = still fully random, 100% = only the samples right at the bias point.")
  if sweep then
    r.ImGui_SetCursorPosX(ctx, M.LABEL)
    local s_changed, s_value = M.check(ctx, "Sweep over batch##" .. id .. "_bias_sweep", cfg.sweep == true, not cfg.enabled)
    if s_changed then cfg.sweep = s_value end
    M.tip(ctx, "Kit 1 uses the shortest samples, the last kit the longest,\nwith every kit in between shifting one step further.")
  end
  r.ImGui_EndDisabled(ctx)

  M.text(ctx, "Longest")
  r.ImGui_SameLine(ctx, M.LABEL)
  r.ImGui_SetNextItemWidth(ctx, 70)
  local m_changed, m_value = r.ImGui_InputDouble(ctx, "##" .. id .. "_maxlen", o.max_sample_seconds or 0, 0, 0, "%.1f")
  if m_changed then o.max_sample_seconds = math.max(0, m_value) end
  M.tip(ctx, "Samples longer than this are never picked for a kit\n(and stay out of the stitched WAV). 0 = no limit."
    .. (sweep and "\nLocked samples are always used." or ""))
  r.ImGui_SameLine(ctx)
  M.text(ctx, (o.max_sample_seconds or 0) > 0 and "seconds" or "seconds (0 = no limit)")
  local clear = string.format("Clear length cache (%d)", Duration.cache_size())
  M.flow(ctx, math.ceil(S.tw("body", clear)) + 18, 14)
  if Theme.ghost_button(ctx, clear .. "##" .. id .. "_bias_clear_cache") then Duration.clear_cache() end
  M.tip(ctx, "Forgets all measured sample lengths.\nUse this after replacing or re-rendering files;\nthe next export re-analyzes them.")
end

-- `o` is whoever keeps these two: write, only are the names of its fields.
function M.stitched(ctx, o, write, id)
  local changed, value = M.check(ctx, "Stitched WAV + cues##" .. id .. "_stitched", o[write] == true)
  if changed then o[write] = value end
  M.tip(ctx, "Also joins all samples into one WAV with embedded cue points per slice (for slicers).\nWAV sources only; other formats are skipped.")
  M.flow(ctx, 100, 16)
  local off = not o[write]
  local c2, v2 = M.check(ctx, "Cue file only##" .. id .. "_stitched_only", o.stitched_only == true, off)
  if c2 then o.stitched_only = v2 end
  M.tip(ctx, off and "Needs 'Stitched WAV + cues' -- it decides what happens to the one-shots after stitching."
    or "Keep the stitched WAV and its cue sheet, and delete the one-shots that went into it."
      .. "\nA kit for a slicer is one file; the copies beside it are the same audio twice."
      .. "\n\nAnything the stitcher skipped is kept and named in the result, so a sample"
      .. "\nthat is not in the stitched file is never the one that gets deleted.")
end

function M.name_mode(ctx, o, id)
  local three = o.name_mode == "three"
  if r.ImGui_BeginCombo(ctx, "##" .. id .. "_name_mode", three and "Always three" or "Two or three") then
    if r.ImGui_Selectable(ctx, "Two or three: list 1 + optional list 2 + list 3##" .. id .. "_nm_var", not three) then o.name_mode = "variable" end
    if r.ImGui_Selectable(ctx, "Always three: list 1 + list 2 + list 3##" .. id .. "_nm_three", three) then o.name_mode = "three" end
    r.ImGui_EndCombo(ctx)
  end
end

-- ---------------------------------------------------------------------------
-- Cards
-- ---------------------------------------------------------------------------

-- A card as high as what is in it, or `o.h` high with the rest to scroll to.
--   o.note, o.note_colour   said at the right of the title
--   o.tools                 drawn under the title and not scrolled away
-- Returns its height.
function M.card(ctx, id, x, y, w, title, o, fn)
  local C = Theme.colors
  local h = o.h or heights[id] or 130
  S.use(ctx)
  S.card(x, y, w, h)
  S.label("h2", x + PAD, y + 9, 24, C.text, title)
  if o.note then
    local room = w - PAD * 2 - S.tw("h2", title) - 14
    local note = S.fit("small", o.note, room)
    S.label("small", x + w - PAD - S.tw("small", note), y + 10, 24, o.note_colour or C.text_dim, note)
  end
  local top = HEAD
  if o.tools then
    r.ImGui_SetCursorScreenPos(ctx, x + PAD, y + top)
    r.ImGui_BeginGroup(ctx)
    o.tools(x + w - PAD)
    r.ImGui_EndGroup(ctx)
    local _, th = r.ImGui_GetItemRectSize(ctx)
    top = top + th + 10
  end
  r.ImGui_SetCursorScreenPos(ctx, x + PAD, y + top)
  local flags = not (o.h and not o.still) and r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() or 0
  if r.ImGui_BeginChild(ctx, "##card_" .. id, w - PAD * 2, math.max(20, h - top - 10), 0, flags) then
    fn()
    if not o.h then
      r.ImGui_Dummy(ctx, 0, 0)
      heights[id] = math.ceil(top + r.ImGui_GetCursorPosY(ctx) - 6)
    end
    r.ImGui_EndChild(ctx)
  end
  S.use(ctx)
  return h
end

-- The cards of a page in one or two columns, in a part that scrolls when the
-- window is too low for them. `columns` is a list of lists of { id, title, o, fn }.
function M.cards(ctx, id, x, y, w, h, columns)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  if not r.ImGui_BeginChild(ctx, "##cards_" .. id, w, h, 0, 0) then return end
  S.use(ctx)
  local ox, oy = r.ImGui_GetCursorScreenPos(ctx)
  local cw = r.ImGui_GetContentRegionAvail(ctx)
  local two = w >= M.WIDE
  local each = two and math.floor((cw - M.GAP) / 2) or cw
  local cy, low = oy, oy
  for i, list in ipairs(columns) do
    local cx = ox
    if two then cx, cy = ox + (i - 1) * (each + M.GAP), oy end
    for _, c in ipairs(list) do
      cy = cy + M.card(ctx, c[1], cx, cy, each, c[2], c[3], c[4]) + M.GAP
      low = math.max(low, cy)
    end
  end
  r.ImGui_SetCursorScreenPos(ctx, ox, low - M.GAP - 1)
  r.ImGui_Dummy(ctx, 1, 1)
  r.ImGui_EndChild(ctx)
  S.use(ctx)
end

-- ---------------------------------------------------------------------------
-- The bar at the foot
-- ---------------------------------------------------------------------------

local ONE_LINE = 980

function M.bar_height(w) return w >= ONE_LINE and 92 or 130 end

--   id, dest_id, browse_id       names of the fields
--   dest, set_dest(path)         where it goes
--   hint                         said while that is empty
--   seed                         whoever keeps `seed` and `seed_auto`
--   auto_label, seed_tip, auto_tip, pack, pack_tip
--   extra(ctx), extra_w          one more setting behind the folder
--   status, status_colour        how things stand
--   button, ready                the button, and whether it can be pressed
-- Returns whether it was.
function M.bar(ctx, x, y, w, o)
  local C = Theme.colors
  local h, wide = M.bar_height(w), w >= ONE_LINE
  S.use(ctx)
  S.card(x, y, w, h)
  local bw = wide and 164 or 140
  local iw = w - PAD * 2 - (wide and bw + 16 or 0)
  r.ImGui_SetCursorScreenPos(ctx, x + PAD, y + 12)
  local flags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  if r.ImGui_BeginChild(ctx, "##bar_" .. o.id, iw, 70, 0, flags) then
    S.use(ctx)
    M.text(ctx, "Save in")
    r.ImGui_SameLine(ctx, 58)
    r.ImGui_SetNextItemWidth(ctx, -(82 + 9 + (o.extra and o.extra_w + 16 or 0)))
    local changed, value = r.ImGui_InputTextWithHint(ctx, o.dest_id, o.hint, o.dest or "")
    if changed then o.set_dest(value) end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Browse##" .. o.browse_id, 82) then
      local folder = Dialogs.browse_folder("Select destination folder", o.dest, "destination")
      if folder then o.set_dest(folder) end
    end
    if o.extra then
      r.ImGui_SameLine(ctx, 0, 16)
      o.extra(ctx)
    end

    -- The seed. Every run uses one; this only decides whether you pick it.
    local keep = o.seed
    M.text(ctx, "Seed")
    r.ImGui_SameLine(ctx, 58)
    r.ImGui_SetNextItemWidth(ctx, iw < 450 and 84 or 100)
    local s_changed, s_value = r.ImGui_InputInt(ctx, "##" .. o.id .. "_seed", math.floor(tonumber(keep.seed) or 0), 0, 0)
    if s_changed then keep.seed, keep.seed_auto = math.max(0, s_value), false end
    M.tip(ctx, o.seed_tip)
    r.ImGui_SameLine(ctx)
    if Theme.ghost_button(ctx, "Roll##" .. o.id .. "_seed_roll", 50, 0) then
      keep.seed, keep.seed_auto = Rng.new_seed(), false
    end
    M.tip(ctx, "Pick a new seed now.")
    r.ImGui_SameLine(ctx, 0, 14)
    local a_changed, a_value = M.check(ctx, (iw < 450 and "New##" or "New each time##") .. o.id .. "_seed_auto", keep.seed_auto ~= false)
    if a_changed then keep.seed_auto = a_value end
    M.tip(ctx, o.auto_tip)
    -- The other half of the recipe. A seed on its own does not describe a kit:
    -- over a different set of samples it gives a different one, correctly but
    -- bafflingly. Two people comparing these two numbers can see at once which
    -- of the two is out of step.
    if o.pack then
      r.ImGui_SameLine(ctx, 0, 14)
      M.text(ctx, "pack " .. o.pack, C.text_faint)
      M.tip(ctx, o.pack_tip)
    end
    if wide and o.status then
      local right = r.ImGui_GetItemRectMax(ctx)
      local wx = r.ImGui_GetWindowPos(ctx)
      local said = S.fit("body", o.status, wx + iw - right - 20)
      S.use(ctx)
      S.label("body", wx + iw - S.tw("body", said), y + 12 + ROW + 8, ROW, o.status_colour or C.text_dim, said)
    end
    r.ImGui_EndChild(ctx)
  end
  S.use(ctx)
  local by = wide and y + 12 or y + 12 + (ROW + 8) * 2
  local bh = wide and h - 24 or ROW + 2
  if not wide and o.status then
    S.label("body", x + PAD, by, bh, o.status_colour or C.text_dim, o.status, w - PAD * 2 - bw - 12)
  end
  return S.pill("##" .. o.id .. "_go", x + w - PAD - bw, by, bw, bh, o.button, o.ready and "fill" or "off",
    not o.ready and o.status or nil, wide and "h2" or "bold")
end

return M
