-- The sequencer card: sixteen lanes, a bar of them at a time, and underneath them
-- one value per step for the lane you are on.

local r = reaper
local Theme = require("core.theme")
local Naming = require("core.naming")
local Lane = require("core.lane")
local Drum = require("core.drum")
local SeqBus = require("core.seq_bus")
local VSTi = require("core.vsti_output")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local Deck = require("core.seq.deck")
local LaneOptions = require("core.seq.lane_options")
local Params = require("core.seq.rs5k_params")
local Player = require("core.seq.player")
local Tracks = require("core.seq.tracks")
local S = require("ui.studio")
local Shade = require("ui.seq.grid_shade")
local Kit = require("ui.machine.kit")
local LaneSettings = require("ui.machine.lane_settings")
local Pads = require("ui.machine.pads")

local M = {}

local LANES = Const.GRID_SLOTS
local BAR = Const.STEPS_PER_BAR -- and what is on screen at once
local MAX_BARS = Const.MAX_STEPS // BAR
local PAGES = Const.PATTERN_SLOTS
local clamp = Util.clamp

-- What can be set per step. `zero` is where its bar starts.
local PARAMS = {
  { id = "velocity", field = "step_velocity", label = "Velocity", lo = 1, hi = 127, reset = 127, fmt = "%d" },
  { id = "pitch", field = "step_pitch", label = "Pitch", lo = -24, hi = 24, reset = 0, zero = 0, fmt = "%+d st" },
  { id = "volume", field = "step_volume", label = "Volume", lo = -24, hi = 6, reset = 0, zero = 0, fmt = "%+d dB" },
  { id = "pan", field = "step_pan", label = "Pan", lo = -100, hi = 100, reset = 0, zero = 0 },
  { id = "filter", field = "step_filter", label = "Filter", lo = -100, hi = 100, reset = 0, zero = 0, engine = true },
  { id = "probability", field = "step_probability", label = "Chance", lo = 0, hi = 100, reset = 100, fmt = "%d%%" },
  { id = "substeps", field = "step_substeps", label = "Repeats", lo = 1, hi = 8, reset = 1, fmt = "%dx" },
  { id = "gate", field = "step_gate", label = "Gate", lo = 1, hi = 100, reset = 100, fmt = "%d%%", held = true },
  { id = "length", field = "step_length", label = "Note length", lo = 1, hi = BAR, reset = 1, fmt = "%d steps", held = true },
  { id = "when", field = "step_when", label = "When", lo = 0, hi = 8, reset = 0 },
}

-- Gate and length need a note that can be held, the filter one of our own pads.
local function can_set(p, cfg, on_engine)
  return not (p.held and cfg.mode == "oneshot") and (not p.engine or on_engine)
end

local function param_of(cfg, on_engine)
  for _, p in ipairs(PARAMS) do
    if p.id == cfg.param_mode and can_set(p, cfg, on_engine) then return p end
  end
  return PARAMS[1]
end

local function value_text(p, v)
  if p.id == "pan" then
    if v == 0 then return "centre" end
    return math.abs(v) .. (v < 0 and "% left" or "% right")
  end
  if p.id == "when" then return LaneOptions.WHEN[v][1] end
  if p.id == "filter" then
    if v == 0 then return "as the pad has it" end
    return math.abs(v) .. (v < 0 and " duller" or " thinner")
  end
  return string.format(p.fmt, v)
end

-- ---------------------------------------------------------------------------
-- The row above the lanes
-- ---------------------------------------------------------------------------

local function preset_list(app, D, x, y, w, h)
  local ctx, state = app.ctx, D.state
  if not S.drop_list("##deck_preset", x, y, w, h) then return end
  local library = state.pattern_library or {}
  if r.ImGui_MenuItem(ctx, "Save##deck_save") then Deck.save_preset(D, false) end
  if r.ImGui_MenuItem(ctx, "Save as new preset##deck_save_new") then
    local index = Deck.save_preset(D, true)
    state.deck_rename = { index = index, name = Deck.preset_name(D, index), open = true }
  end
  if r.ImGui_MenuItem(ctx, "New, empty##deck_new") then Deck.new_preset(D) end
  r.ImGui_BeginDisabled(ctx, D.preset < 1)
  if r.ImGui_MenuItem(ctx, "Rename...##deck_rename") then
    state.deck_rename = { index = D.preset, name = Deck.preset_name(D, D.preset), open = true }
  end
  if r.ImGui_MenuItem(ctx, "Delete...##deck_delete") then
    state.deck_delete = { index = D.preset, name = Deck.preset_name(D, D.preset), open = true }
  end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_Separator(ctx)
  if #library == 0 then r.ImGui_TextDisabled(ctx, "No presets saved yet") end
  for i = 1, #library do
    if r.ImGui_MenuItem(ctx, Deck.preset_name(D, i) .. " ##deck_preset_" .. i, nil, D.preset == i) then
      Deck.load_preset(D, i)
    end
  end
  r.ImGui_EndPopup(ctx)
end

local function preset_dialogs(app, D)
  local ctx, state = app.ctx, D.state
  local flags = r.ImGui_WindowFlags_AlwaysAutoResize()
  local ren = state.deck_rename
  if ren then
    if ren.open then r.ImGui_OpenPopup(ctx, "Rename preset##deck") end
    if r.ImGui_BeginPopupModal(ctx, "Rename preset##deck", nil, flags) then
      if ren.open then r.ImGui_SetKeyboardFocusHere(ctx) end
      ren.open = false
      r.ImGui_SetNextItemWidth(ctx, 260)
      local changed, name = r.ImGui_InputText(ctx, "##deck_name", ren.name or "")
      if changed then ren.name = name end
      local enter = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter())
      if Theme.primary_button(ctx, "Rename##deck_ok", 90, 0) or enter then
        Deck.rename_preset(D, ren.index, ren.name)
        state.deck_rename = nil
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_SameLine(ctx)
      if Theme.ghost_button(ctx, "Cancel##deck_cancel", 90, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
        state.deck_rename = nil
        app.escape_used = true
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end
  end
  local del = state.deck_delete
  if del then
    if del.open then r.ImGui_OpenPopup(ctx, "Delete preset##deck") end
    if r.ImGui_BeginPopupModal(ctx, "Delete preset##deck", nil, flags) then
      del.open = false
      r.ImGui_Text(ctx, "Delete \"" .. tostring(del.name) .. "\"? The pattern on screen stays.")
      if Theme.primary_button(ctx, "Delete##deck_del_ok", 90, 0) then
        Deck.delete_preset(D, del.index)
        state.deck_delete = nil
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_SameLine(ctx)
      if Theme.ghost_button(ctx, "Cancel##deck_del_cancel", 90, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
        state.deck_delete = nil
        app.escape_used = true
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    end
  end
end

local function output_menu(app, D)
  local ctx, state = app.ctx, D.state
  Deck.lanes(D)
  local config = D.output
  local function apply()
    VSTi.save(D.parent, config)
    state.engine_setup_id = nil
    state.engine_restart_pending = true
    D.lane_tracks = nil
  end
  if r.ImGui_BeginMenu(ctx, "Lanes play##deck_out") then
    if r.ImGui_MenuItem(ctx, "The pads of this kit##deck_out_kit", nil, config.enabled ~= true) then
      config.enabled = false
      apply()
    end
    r.ImGui_Separator(ctx)
    r.ImGui_TextDisabled(ctx, "An instrument on one track")
    for i = 0, r.CountTracks(0) - 1 do
      local track = r.GetTrack(0, i)
      if track and track ~= D.parent and not SeqBus.track_is_seq_bus(track) then
        local guid = VSTi.track_guid(track)
        if r.ImGui_MenuItem(ctx, (i + 1) .. "  " .. VSTi.track_name(track) .. " ##deck_out_" .. i, nil,
            config.enabled == true and guid == config.target_guid) then
          config.target_guid, config.enabled = guid, true
          apply()
        end
      end
    end
    r.ImGui_EndMenu(ctx)
  end
end

local function toggle_auto_name(D)
  D.seq.lane_auto_name_enabled = D.seq.lane_auto_name_enabled ~= true
  Deck.save(D)
end

-- What stands side by side: as many bars as fit, or one, or all of them.
local BARS_SHOWN = {
  { "fit", "As many as fit", "A wider window shows more bars at once" },
  { "one", "One at a time" },
  { "all", "All of them", "Also when the steps get narrow" },
}

local function bars_shown_menu(app)
  local ctx = app.ctx
  r.ImGui_TextDisabled(ctx, "Bars side by side")
  for _, c in ipairs(BARS_SHOWN) do
    if r.ImGui_MenuItem(ctx, c[2] .. "##bars_" .. c[1], nil, (app.bars_shown or "fit") == c[1]) then
      app.bars_shown = c[1]
      app.save()
    end
    if c[3] and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, c[3]) end
  end
end

local function page_menu(app, D)
  local ctx, state = app.ctx, D.state
  if not r.ImGui_BeginPopup(ctx, "##deck_page") then return end
  local page = "pattern " .. Deck.PAGE_NAMES[D.slot]
  if r.ImGui_MenuItem(ctx, "Copy " .. page .. "##deck_pcopy") then Deck.copy_page(D) end
  r.ImGui_BeginDisabled(ctx, state.page_clipboard == nil)
  if r.ImGui_MenuItem(ctx, "Paste into " .. page .. "##deck_ppaste") then Deck.paste_page(D) end
  r.ImGui_EndDisabled(ctx)
  if r.ImGui_MenuItem(ctx, "Clear the steps of " .. page .. "##deck_pclear") then Deck.clear_page(D) end
  r.ImGui_Separator(ctx)
  Pads.resample_menu(app, D, Kit.open(app))
  if r.ImGui_BeginMenu(ctx, "Length##deck_length_menu") then
    for bars = 1, MAX_BARS do
      if r.ImGui_MenuItem(ctx, (bars == 1 and "1 bar" or bars .. " bars") .. "##deck_len_" .. bars, nil, D.steps == bars * BAR) then
        Deck.set_length(D, bars * BAR)
      end
    end
    r.ImGui_Separator(ctx)
    bars_shown_menu(app)
    r.ImGui_EndMenu(ctx)
  end
  if r.ImGui_BeginMenu(ctx, "Shade the steps per##deck_shade") then
    for _, choice in ipairs(Shade.choices) do
      if r.ImGui_MenuItem(ctx, (choice == 0 and "Off" or choice .. " steps") .. "##deck_shade_" .. choice, nil,
          state.display_group == choice) then
        state.display_group = choice
        Shade.save(choice)
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  if r.ImGui_MenuItem(ctx, "Auto name the lanes##deck_auto_name", nil, D.seq.lane_auto_name_enabled == true) then
    toggle_auto_name(D)
  end
  output_menu(app, D)
  r.ImGui_EndPopup(ctx)
end

local function header(app, D, x, y, w)
  local C = Theme.colors
  local h = 30
  -- Steps or Euclid. Two patterns side by side on one kit, not two views of one.
  local modes = { { label = "Steps", tip = "The step sequencer" }, { label = "Euclid", tip = "The rings: patterns made from a number of hits over a number of steps" } }
  local mode_w = 4 + S.tw("bold", "Steps") + S.tw("bold", "Euclid") + 48
  -- (the same button on the Euclid page, in ui/machine/page.lua)
  if app.steps_can_hide then
    if S.iconbtn("##steps_away", x + w - 30, y, 30, "steps", false, "Put the steps away. The beat goes on.") then
      app.steps_hidden = true
      app.save()
    end
    w = w - 34
  end
  local picked = S.seg("##deck_mode", math.floor(x + w - mode_w), y, h, modes, 1)

  local page_items = {}
  for i = 1, PAGES do page_items[i] = { label = Deck.PAGE_NAMES[i], w = 30, tip = "Pattern " .. Deck.PAGE_NAMES[i] } end
  local pages_w = 4 + PAGES * 30
  local left_w = w - mode_w - 12
  local name_w = math.floor(clamp(left_w - pages_w - 8 - 36, 70, 190))

  local name = D.preset > 0 and Deck.preset_name(D, D.preset) or "No preset"
  S.drop("##deck_preset", x, y, name_w, h, name, "Pattern presets: all four patterns together", nil, D.preset < 1)
  preset_list(app, D, x, y, name_w, h)

  local px = x + name_w + 8
  local page = S.seg("##deck_pages", px, y, h, page_items, D.slot)
  -- A dot under the ones that hold something.
  for i = 1, PAGES do
    if Deck.page_used(D, i) then
      S.disc(px + 2 + (i - 0.5) * 30, y + h - 5, 1.5, i == D.slot and C.accent or C.text_faint)
    end
  end
  if page then Deck.page(D, page) end

  if S.iconbtn("##deck_more", px + pages_w + 4, y + 1, 28, "dots", false, "Copy, paste and clear this pattern, and more") then
    r.ImGui_OpenPopup(app.ctx, "##deck_page")
  end
  page_menu(app, D)
  preset_dialogs(app, D)
  return h, picked == 2
end

-- ---------------------------------------------------------------------------
-- The song: eight places, each a pattern and how often it plays
-- ---------------------------------------------------------------------------

local function song_row(app, D, x, y, w)
  local ctx, C = app.ctx, Theme.colors
  local h, gap = 38, 4
  local cw = math.floor((w - gap * 7) / 8)
  local head = D.state.song_playhead
  for i = 1, 8 do
    local slot = D.seq.song_slots[i] or { page = 0, repeats = 1 }
    local page, times = slot.page or 0, slot.repeats or 1
    local cx = x + (i - 1) * (cw + gap)
    local clicked, hov = S.hit("##song_" .. i, cx, y, cw, h)
    local here = head and head.active and head.slot == i
    S.rect(cx, y, cx + cw, y + h, page > 0 and C.frame_bg or C.well, 6)
    S.frame(cx, y, cx + cw, y + h, here and C.accent or (hov and S.mix(C.border, C.text, 0.25) or C.border), 6, here and 2 or 1)
    if page > 0 then
      S.centre("cap", cx, y + 1, cw, 21, here and C.accent or C.text, Deck.PAGE_NAMES[page] or "?")
      S.centre("tiny", cx, y + 19, cw, 16, C.text_dim, here and times > 1 and (head.repeat_index .. " of " .. times) or (times .. "x"))
    else
      S.centre("small", cx, y, cw, h, C.text_faint, tostring(i))
    end
    S.tip("Place " .. i .. " of the song. Click to choose the pattern and how often it plays.")
    if clicked then r.ImGui_OpenPopup(ctx, "##song_pop_" .. i) end
    if r.ImGui_BeginPopup(ctx, "##song_pop_" .. i) then
      local changed = false
      r.ImGui_TextDisabled(ctx, "Pattern")
      for p = 0, PAGES do
        if p > 0 then r.ImGui_SameLine(ctx, 0, 4) end
        local label = (p == 0 and "None" or Deck.PAGE_NAMES[p]) .. "##song_p" .. i .. "_" .. p
        local press = p == page and Theme.primary_button or Theme.ghost_button
        if press(ctx, label, p == 0 and 52 or 32, 0) then page, changed = p, true end
      end
      r.ImGui_TextDisabled(ctx, "Times")
      r.ImGui_SetNextItemWidth(ctx, 196)
      local moved, n = r.ImGui_SliderInt(ctx, "##song_n" .. i, times, 1, 8, "%dx")
      if moved then times, changed = clamp(n, 1, 8), true end
      r.ImGui_EndPopup(ctx)
      if changed then
        D.seq.song_slots[i] = { page = page, repeats = times }
        Deck.save(D)
      end
    end
  end
  return h
end

-- ---------------------------------------------------------------------------
-- The bars
-- ---------------------------------------------------------------------------

local STRIP_H = 22
local TAIL = 12 -- room for the length handle at the end of a full lane
local FIT = 20  -- a step is at least this wide before another bar comes beside it
local function label_width(w) return math.floor(clamp(w * 0.25, 112, 168)) end

-- How many of the bars stand side by side.
local function bars_shown(app, D, w)
  local bars = D.steps // BAR
  if app.bars_shown == "one" then return 1 end
  if app.bars_shown == "all" then return bars end
  local fit = math.floor((w - label_width(w) - TAIL) / (BAR * FIT))
  -- (three of four would leave one behind)
  if bars == 4 and fit == 3 then fit = 2 end
  return clamp(fit, 1, bars)
end

-- The first of the bars on screen: they turn like pages, and the last page is
-- full as well.
local function first_bar(bar, shown, bars)
  return math.min((bar - 1) // shown * shown + 1, bars - shown + 1)
end

-- Which bar is on screen. While it plays the screen goes along, unless you chose
-- a bar yourself, and never while you are drawing.
local function bar_in_view(app, D)
  local state = D.state
  local bars = D.steps // BAR
  if state.follow_bars == nil then state.follow_bars = true end
  if bars > 1 and state.follow_bars and not r.ImGui_IsMouseDown(app.ctx, 0) then
    local at = Deck.position(D)
    if at then state.bar = math.floor(at % D.steps) // BAR + 1 end
  end
  state.bar = clamp(state.bar or 1, 1, bars)
  return state.bar, bars
end

local function bar_menu(app, D, bar)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##bar_menu_" .. bar) then return end
  if r.ImGui_MenuItem(ctx, "Copy bar " .. bar .. "##bar_copy") then Deck.copy_bar(D, bar) end
  r.ImGui_BeginDisabled(ctx, D.state.bar_clipboard == nil)
  if r.ImGui_MenuItem(ctx, "Paste into bar " .. bar .. "##bar_paste") then Deck.paste_bar(D, bar) end
  r.ImGui_EndDisabled(ctx)
  if r.ImGui_MenuItem(ctx, "Clear bar " .. bar .. "##bar_clear") then Deck.clear_bar(D, bar) end
  r.ImGui_EndPopup(ctx)
end

-- All the bars in small, above the one you see in full.
local function bar_strip(app, D, kit, x, y, w, shown)
  local ctx, C, state = app.ctx, Theme.colors, D.state
  local label_w = label_width(w)
  local bars = D.steps // BAR
  local h = STRIP_H
  local follow_w = bars > shown and math.ceil(S.tw("small", "Follow")) + 14 or 0
  local drop_w = label_w - 10 - (follow_w > 0 and follow_w + 5 or 0)
  S.drop("##deck_length", x, y, drop_w, h, bars == 1 and "1 bar" or bars .. (drop_w >= 72 and " bars" or ""), "How long this pattern is.\nLonger: what there is plays again in the new bars, for you to change.", "small")
  if S.drop_list("##deck_length", x, y, drop_w, h) then
    for n = 1, MAX_BARS do
      if r.ImGui_MenuItem(ctx, (n == 1 and "1 bar, 16 steps" or n .. " bars, " .. n * BAR .. " steps") .. "##len_" .. n, nil, n == bars) then
        Deck.set_length(D, n * BAR)
      end
    end
    r.ImGui_Separator(ctx)
    bars_shown_menu(app)
    r.ImGui_EndPopup(ctx)
    bars = D.steps // BAR
    shown = math.min(shown, bars)
  end
  if follow_w > 0 and S.pill("##bar_follow", x + label_w - 10 - follow_w, y, follow_w, h, "Follow", state.follow_bars and "on" or "dim",
      "Shows the bar that plays.\nClicking a bar keeps that one in view.", "small") then
    state.follow_bars = not state.follow_bars
  end

  local bx, bw = x + label_w, w - label_w - 12
  local add_w = bars < MAX_BARS and 26 or 0
  local gap = 4
  local cw = (bw - (add_w > 0 and add_w + gap or 0) - gap * (bars - 1)) / bars
  local at = Deck.position(D)
  at = at and at % D.steps
  local first = first_bar(math.min(state.bar or 1, bars), shown, bars)
  for bar = 1, bars do
    local cx = math.floor(bx + (bar - 1) * (cw + gap))
    local cx2 = math.floor(bx + (bar - 1) * (cw + gap) + cw)
    local clicked, hov = S.hit("##bar_" .. bar, cx, y, cx2 - cx, h)
    local here = bar >= first and bar < first + shown and bars > shown
    S.rect(cx, y, cx2, y + h, here and C.frame_bg or C.well, 4)
    local full = here or bars == shown
    local from = (bar - 1) * BAR
    local sw = (cx2 - cx - 22) / BAR
    for lane = 1, LANES do
      local row = D.seq.pattern[lane]
      local colour = C.family[kit.pads[lane].family] or C.accent
      local cycle = D.seq.lane_settings[lane].cycle_steps or D.steps
      for i = 1, BAR do
        if row[from + i] == 1 and from + i <= cycle then
          local px = cx + 18 + (i - 1) * sw
          S.rect(px, y + 3 + (lane - 1), px + math.max(1, sw - 1), y + 4 + (lane - 1), full and colour or S.fade(colour, 0.6), 0)
        end
      end
    end
    S.label("tiny", cx + 6, y, h, here and C.accent or C.text_dim, tostring(bar))
    S.frame(cx, y, cx2, y + h, here and C.accent or (hov and S.mix(C.border, C.text, 0.25) or C.border), 4)
    if at and math.floor(at) // BAR + 1 == bar then
      local px = cx + 18 + (at - from) * sw
      S.line(px, y + 2, px, y + h - 2, C.bright, 1)
    end
    S.tip(bars > 1 and "Bar " .. bar .. ". Right-click to copy, paste or clear it." or "Right-click to copy, paste or clear this bar.")
    if clicked and bars > shown then
      state.bar, state.follow_bars = bar, false
    end
    if S.right_clicked() then r.ImGui_OpenPopup(ctx, "##bar_menu_" .. bar) end
    bar_menu(app, D, bar)
  end
  if add_w > 0 then
    if S.pill("##bar_add", bx + bw - add_w, y, add_w, h, "", "dim", "One bar more", nil, "plus") then
      Deck.set_length(D, (bars + 1) * BAR)
      state.bar = bars + 1
      if bars + 1 > shown then state.follow_bars = not D.playing and state.follow_bars end
    end
  end
end

-- ---------------------------------------------------------------------------
-- The lanes
-- ---------------------------------------------------------------------------

local function lane_label(D, kit, lane)
  if Lane.style(D.lane_tracks) == "external" then
    return Naming.note_name(VSTi.note(D.output, lane))
  end
  local pad = kit.pads[lane]
  if D.seq and D.seq.lane_auto_name_enabled == true then return string.format("%02d %s", lane, Kit.auto_name(pad)) end
  return pad.name
end

-- Whatever makes this lane run differently from the others, in a few letters.
local function lane_flag(cfg)
  local speed = LaneOptions.normalize_lane_speed(cfg.speed)
  local out = speed ~= 1 and (speed < 1 and "1/2" or "2x") or ""
  local dir = LaneOptions.normalize_lane_direction(cfg.direction)
  if dir ~= "fw" then out = out .. (dir == "bw" and " <" or " <>") end
  return out
end

local function lane_menu(app, D, kit, lane)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##lane_menu_" .. lane) then return end
  r.ImGui_TextDisabled(ctx, lane_label(D, kit, lane) .. " ")
  if r.ImGui_MenuItem(ctx, "Copy lane##ln_copy") then Deck.copy_lane(D, lane) end
  r.ImGui_BeginDisabled(ctx, D.state.lane_clipboard == nil)
  if r.ImGui_MenuItem(ctx, "Paste lane##ln_paste") then Deck.paste_lane(D, lane) end
  r.ImGui_EndDisabled(ctx)
  if r.ImGui_MenuItem(ctx, "Clear lane##ln_clear") then Deck.clear_lane(D, lane) end
  r.ImGui_Separator(ctx)
  if r.ImGui_BeginMenu(ctx, "Fill with a step every##ln_fill") then
    for _, n in ipairs({ 1, 2, 3, 4, 8 }) do
      if r.ImGui_MenuItem(ctx, (n == 1 and "step" or n .. " steps") .. "##ln_fill_" .. n) then
        for step = 1, D.steps do D.seq.pattern[lane][step] = (step - 1) % n == 0 and 1 or 0 end
        Deck.save(D)
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  if r.ImGui_MenuItem(ctx, "Lane settings...##ln_settings") then
    Kit.select(app, lane)
    D.state.want_lane_settings = true
  end
  local row = kit.pads[lane].row
  r.ImGui_BeginDisabled(ctx, not (row and row.has_rs5k))
  if r.ImGui_MenuItem(ctx, "Open the sampler##ln_rs5k") then Kit.open_sampler(app, lane) end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_EndPopup(ctx)
end

local function small_toggle(id, x, y, w, h, label, on, colour, tip)
  local C = Theme.colors
  local clicked, hov = S.hit(id, x, y, w, h)
  if on then S.rect(x, y, x + w, y + h, colour, 4) elseif hov then S.rect(x, y, x + w, y + h, C.frame_hover, 4) end
  S.centre("tiny", x, y, w, h, on and C.on_accent or (hov and C.bright or C.text_faint), label)
  S.tip(tip)
  return clicked
end

local function alt(ctx)
  return r.ImGui_GetKeyMods and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Alt()) ~= 0
end

local paint = { on = nil, lane = nil, step = nil }

local function hear_step(app, D, kit, lane, step, cfg)
  local track = D.lane_tracks[lane]
  local fx = track and Lane.fx(D.lane_tracks, lane) or -1
  if Lane.style(D.lane_tracks) ~= "external" and not kit.armed and not Drum.is(fx) then
    Kit.play(app, lane)
    return
  end
  D.state.step_tried_at = r.time_precise()
  Player.trigger_step_preview(D.state, D.parent, D.lane_tracks, lane, step, cfg, track, fx,
    fx >= 0 and Params.rs5k_obeys_note_off(track, fx) or false, D.steps)
end

-- `from` is the step before the first one on screen, `span` how many there are.
local function rows(app, D, kit, x, y, w, lane_h, from, span)
  local ctx, C, state = app.ctx, Theme.colors, D.state
  local total = D.steps
  local label_w = label_width(w)
  local gx, gw = x + label_w, w - label_w - TAIL
  local pitch = gw / span
  local gap = pitch >= 22 and 3 or (pitch >= 12 and 2 or 1)
  local pad_y = lane_h >= 24 and 2.5 or 1.5
  local selected = Kit.selected(app)
  local solo, any_solo = Deck.solo_map(D), Deck.any_solo(D)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local playing = D.playing and state.lane_play_steps or nil
  local in_fill = Deck.in_fill(D)
  local cfgs = {}

  -- The length handles come first: where they overlap the steps, they win.
  -- With narrow steps they keep off the last one, or it could not be clicked.
  local reach = clamp(math.floor(pitch / 4) - 1, 0, 4)
  for lane = 1, LANES do
    local cfg = Deck.lane_cfg(D, lane)
    cfgs[lane] = cfg
    local ly = y + (lane - 1) * lane_h
    local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or total), 1, total)
    -- (only where it is in sight: the lane may end in another bar)
    if cycle >= from and cycle <= from + span then
    local hx = gx + (cycle - from) * pitch - gap / 2
    local _, hov, act = S.hit("##cycle_" .. lane, hx - reach, ly, 5 + reach, lane_h)
    if hov or act then
      r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeEW())
      r.ImGui_SetTooltip(ctx, cycle .. (cycle == 1 and " step" or " steps") .. "\nDrag to change how long this lane is")
    end
    if act then
      local want = clamp(from + math.floor((mx - gx) / pitch + 0.5), math.max(1, from), from + span)
      if want ~= cycle then
        cfg.cycle_steps = want
        cycle = want
        Deck.save(D)
      end
    end
    local hc = (act or hov) and C.accent or (cycle < total and C.text_dim or C.step_a)
    S.rect(hx - 1, ly + pad_y + 1, hx + 2, ly + lane_h - pad_y - 1, hc, 1.5)
    end
  end

  -- One button for all the steps, so a line of them can be drawn in one go.
  S.hit("##steps", gx, y, pitch * span, lane_h * LANES)
  local grid_hov, grid_act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local ulane = math.floor((my - y) / lane_h) + 1
  local ustep = from + math.floor((mx - gx) / pitch) + 1
  local over = ulane >= 1 and ulane <= LANES and ustep > from and ustep <= from + span
  if over and not (ustep <= (cfgs[ulane].cycle_steps or total)) then over = false end
  if not grid_act then paint.on, paint.lane, paint.step = nil, nil, nil end
  if grid_act and over then
    if r.ImGui_IsItemActivated(ctx) then
      paint.on = D.seq.pattern[ulane][ustep] == 1 and 0 or 1
      paint.fresh = true
      paint.when = alt(ctx) and 1 or 0
      if ulane ~= selected then Kit.select(app, ulane) selected = ulane end
    end
    if paint.on then
      -- A quick hand skips steps between two frames: fill in the way it came.
      local from_lane, from_step = paint.lane or ulane, paint.step or ustep
      local n = math.max(math.abs(ulane - from_lane), math.abs(ustep - from_step), 1)
      local changed = false
      for i = 0, n do
        local l = math.floor(from_lane + (ulane - from_lane) * i / n + 0.5)
        local s = math.floor(from_step + (ustep - from_step) * i / n + 0.5)
        if s <= (cfgs[l].cycle_steps or total) and D.seq.pattern[l][s] ~= paint.on then
          D.seq.pattern[l][s] = paint.on
          cfgs[l].step_when[s] = paint.when
          changed = true
        end
      end
      paint.lane, paint.step = ulane, ustep
      if changed then
        Deck.save(D)
        if paint.on == 1 and (paint.fresh or not D.playing) then hear_step(app, D, kit, ulane, ustep, cfgs[ulane]) end
        paint.fresh = false
      end
    end
  elseif grid_hov and over and r.ImGui_IsMouseClicked(ctx, 1) then
    Kit.select(app, ulane)
    r.ImGui_OpenPopup(ctx, "##lane_menu_" .. ulane)
  end

  for lane = 1, LANES do
    local cfg, pad = cfgs[lane], kit.pads[lane]
    local ly = y + (lane - 1) * lane_h
    local colour = C.family[pad.family] or C.accent
    local is_sel = lane == selected
    local silent = cfg.muted == true or (any_solo and solo[lane] ~= true)
    local name = lane_label(D, kit, lane)

    if is_sel then S.rect(x, ly + 0.5, gx - 4, ly + lane_h - 0.5, C.frame_bg, 5) end
    local tog = math.min(18, lane_h - 4)
    local sx = gx - 8 - tog
    local ty = ly + (lane_h - tog) / 2
    if small_toggle("##solo_" .. lane, sx, ty, tog, tog, "S", solo[lane] == true, C.accent, "Solo") then Deck.solo(D, lane) end
    if small_toggle("##mute_" .. lane, sx - tog - 2, ty, tog, tog, "M", cfg.muted == true, C.danger, "Mute") then Deck.mute(D, lane) end

    local clicked, hov = S.hit("##lane_" .. lane, x, ly, sx - tog - 4 - x, lane_h)
    local held = Pads.take_drop(app, lane, x, ly, sx - tog - 4 - x, lane_h)
    if clicked then
      Kit.select(app, lane)
      Kit.play(app, lane)
    end
    if S.right_clicked() then
      Kit.select(app, lane)
      r.ImGui_OpenPopup(ctx, "##lane_menu_" .. lane)
    end
    lane_menu(app, D, kit, lane)

    if held then S.frame(x, ly + 0.5, sx - tog - 4, ly + lane_h - 0.5, C.accent, 5, 2) end
    S.rect(x + 5, ly + lane_h * 0.22, x + 8, ly + lane_h * 0.78, pad.empty and C.step_a or (silent and S.fade(colour, 0.4) or colour), 1.5)
    local flag = lane_flag(cfg)
    local flag_w = flag ~= "" and S.tw("mono", flag) + 6 or 0
    local ink = silent and C.text_faint or (is_sel and C.bright or (hov and C.bright or (pad.empty and C.text_faint or C.text)))
    S.label(is_sel and "cap" or "small", x + 14, ly, lane_h, ink, name, sx - tog - 8 - (x + 14) - flag_w)
    if flag ~= "" then S.right("mono", sx - tog - 6, ly, lane_h, C.text_dim, flag) end

    local row = D.seq.pattern[lane]
    local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or total), 1, total)
    local at = playing and playing[lane] or nil
    for step = from + 1, from + span do
      local cx1 = math.floor(gx + (step - from - 1) * pitch + 0.5)
      local cx2 = math.floor(gx + (step - from) * pitch - gap + 0.5)
      local cy1, cy2 = ly + pad_y, ly + lane_h - pad_y
      local inside = step <= cycle
      local band = Shade.band(state.display_group, step)
      local c = band == 1 and C.step_b or C.step_a
      if not inside then
        c = S.fade(c, 0.35)
      elseif row[step] == 1 then
        local vel = (cfg.step_velocity[step] or 127) / 127
        local when = cfg.step_when[step]
        -- What does not sound every time is an outline; in a fill the two change
        -- places.
        local now_on = when == 0 or when > 2 or (when == 1) == in_fill
        c = S.mix(c, colour, (0.35 + 0.65 * vel) * (silent and 0.4 or 1) * (now_on and 1 or 0.3))
        if at == step then c = S.mix(c, 0xFFFFFFFF, 0.45) end
      elseif grid_hov and over and ulane == lane and ustep == step then
        c = S.mix(c, colour, 0.3)
      end
      -- The place in the bar is a light that runs along; only a step that sounds
      -- gets a hard edge.
      if inside and at == step and row[step] ~= 1 then c = S.mix(c, C.bright, 0.16) end
      S.rect(cx1, cy1, cx2, cy2, c, 4)
      if inside and row[step] == 1 then
        -- Repeats cut the cell up, a chance below 100 shortens the line under it.
        local sub = cfg.step_substeps[step] or 1
        if sub > 1 and cx2 - cx1 >= sub * 3 then
          for n = 1, sub - 1 do
            local lx = cx1 + (cx2 - cx1) * n / sub
            S.line(lx, cy1 + 2, lx, cy2 - 2, S.fade(C.card_bg, 0.7), 1)
          end
        end
        local when = cfg.step_when[step]
        if when > 0 then
          S.frame(cx1, cy1, cx2, cy2, silent and S.fade(colour, 0.5) or colour, 4, 1.5)
          local mark = LaneOptions.WHEN[when][2]
          if cx2 - cx1 >= S.tw("tiny", mark) + 2 then
            local dark = when > 2 or (when == 1) == in_fill
            S.centre("tiny", cx1, cy1, cx2 - cx1, cy2 - cy1, dark and C.on_accent or C.text, mark)
            if when == 2 then
              local my1 = math.floor((cy1 + cy2) / 2) + 0.5
              S.line(cx1 + 4, my1, cx2 - 4, my1, dark and C.on_accent or C.text, 1.5)
            end
          end
        end
        local chance = cfg.step_probability[step] or 100
        if chance < 100 then
          local in_ = cx2 - cx1 >= 12 and 3 or 1
          S.rect(cx1 + in_, cy2 - 4, cx2 - in_, cy2 - 2, S.fade(C.card_bg, 0.45), 0)
          S.rect(cx1 + in_, cy2 - 4, cx1 + in_ + (cx2 - cx1 - in_ * 2) * chance / 100, cy2 - 2, C.bright, 0)
        end
      end
      if at == step and inside and row[step] == 1 then S.frame(cx1, cy1, cx2, cy2, C.bright, 4, 1.5) end
    end
  end
  for i = BAR, span - BAR, BAR do
    local lx = math.floor(gx + i * pitch - gap / 2) + 0.5
    S.line(lx, y, lx, y + lane_h * LANES, C.text_faint, 1)
  end
  return gx, pitch, gap
end

-- ---------------------------------------------------------------------------
-- One value per step
-- ---------------------------------------------------------------------------

local function per_step(app, D, kit, x, y, w, h, gx, pitch, gap, from, span)
  local ctx, C = app.ctx, Theme.colors
  local lane = Kit.selected(app)
  local cfg = Deck.lane_cfg(D, lane)
  local pad = kit.pads[lane]
  local on_engine = pad.row ~= nil and Drum.is(pad.row.fx) and Lane.style(D.lane_tracks) ~= "external"
  local p = param_of(cfg, on_engine)
  local colour = C.family[pad.family] or C.accent

  -- Which value, what lane, and the rest of the lane's settings.
  local bar_x = gx
  local label_w = gx - x - 10
  S.label("cap", x, y, 24, C.text, lane_label(D, kit, lane), label_w)
  S.drop("##step_param", x, y + 26, label_w, 26, p.label, "Which value the bars set")
  if S.drop_list("##step_param", x, y + 26, label_w, 26) then
    for _, it in ipairs(PARAMS) do
      r.ImGui_BeginDisabled(ctx, not can_set(it, cfg, on_engine))
      if r.ImGui_MenuItem(ctx, it.label .. "##sp_" .. it.id, nil, it == p) then
        cfg.param_mode = it.id
        Deck.save(D)
      end
      r.ImGui_EndDisabled(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
  local set_y, set_h = y + (h >= 108 and 55 or 54), h >= 108 and 26 or (h >= 98 and 21 or 26)
  if h >= 82 then
    if S.pill("##lane_set", x, set_y, label_w, set_h, "Lane settings", nil, "Speed, direction, echo, groove and random pitch of this lane", "small", label_w > 120 and "sliders" or nil) then
      r.ImGui_OpenPopup(ctx, "##lane_settings")
    end
  end
  -- (a lower window has it in the menu behind the dots)
  if h >= 98 then
    if S.pill("##auto_name", x, set_y + set_h + 3, label_w, h >= 108 and 24 or 20, "Auto name", D.seq.lane_auto_name_enabled == true and "on" or nil,
        "Name the lanes after what is on them, as Kick, Snare or Hihat(c), instead of after the sample", "small") then
      toggle_auto_name(D)
    end
  end

  local values = cfg[p.field]
  local cycle = clamp(math.floor(tonumber(cfg.cycle_steps) or D.steps), 1, D.steps)
  local bw = pitch * span
  S.hit("##step_bars", bar_x, y, bw, h)
  local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
  local mx, my = r.ImGui_GetMousePos(ctx)
  local step = from + clamp(math.floor((mx - bar_x) / pitch) + 1, 1, span)
  local range = p.hi - p.lo
  if (hov or act) and step <= cycle then
    local v = values[step]
    if hov and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      v, paint.reset = p.reset, true
    elseif act and not paint.reset then
      v = math.floor(p.lo + clamp(1 - (my - y - 3) / math.max(1, h - 6), 0, 1) * range + 0.5)
      -- Nobody lands on the exact middle of a 48-step scale by hand.
      if p.zero and math.abs(v - p.zero) <= range * 0.02 then v = p.zero end
    elseif hov and not act then
      local wheel = tonumber((r.ImGui_GetMouseWheel(ctx))) or 0
      if wheel ~= 0 then v = clamp(v + (wheel > 0 and 1 or -1), p.lo, p.hi) end
    end
    local changed = v ~= values[step]
    values[step] = v
    if act and not paint.reset then
      local last, was = paint.bar or step, paint.bar_value or v
      local n = math.abs(step - last)
      for i = 1, n - 1 do
        local between = last + (step > last and i or -i)
        local bv = math.floor(was + (v - was) * i / n + 0.5)
        if between <= cycle and values[between] ~= bv then values[between], changed = bv, true end
      end
      paint.bar, paint.bar_value = step, v
    end
    if changed then Deck.save(D) end
    r.ImGui_SetTooltip(ctx, "Step " .. step .. ": " .. value_text(p, values[step]))
  end
  if not act then paint.reset, paint.bar, paint.bar_value = false, nil, nil end

  for i = from + 1, from + span do
    local x1 = math.floor(bar_x + (i - from - 1) * pitch + 0.5)
    local x2 = math.floor(bar_x + (i - from) * pitch - gap + 0.5)
    S.rect(x1, y, x2, y + h, i <= cycle and C.well or S.fade(C.well, 0.4), 4)
    if i <= cycle then
      local on = D.seq.pattern[lane][i] == 1
      local c = on and colour or S.mix(C.well, colour, 0.28)
      local function pos(v) return y + 3 + (1 - (v - p.lo) / range) * (h - 6) end
      local top, bottom = pos(values[i]), p.zero and pos(p.zero) or y + h - 3
      if top > bottom then top, bottom = bottom, top end
      local in_ = x2 - x1 >= 12 and 3 or 1
      S.rect(x1 + in_, top, x2 - in_, math.max(bottom, top + 2), c, 2)
      if p.id == "when" and values[i] > 0 and on and x2 - x1 >= 12 then
        S.centre("tiny", x1, y + h - 20, x2 - x1, 16, C.text, (values[i] == 2 and "no " or "") .. LaneOptions.WHEN[values[i]][2])
      end
      if step == i and (hov or act) then S.frame(x1, y, x2, y + h, S.mix(C.border, C.text, 0.3), 4) end
    end
  end
  if p.zero then
    local zy = math.floor(y + 3 + (1 - (p.zero - p.lo) / range) * (h - 6)) + 0.5
    S.line(bar_x, zy, bar_x + bw - gap, zy, S.fade(C.text_faint, 0.35), 1)
  end
end

-- ---------------------------------------------------------------------------

-- Returns true when Euclid was asked for.
function M.draw(app, D, kit, x, y, w, h)
  local ctx, C = app.ctx, Theme.colors
  local state = D.state
  if state.display_group == nil then state.display_group = Shade.load() end
  Deck.lanes(D)

  -- Another script, or a click in REAPER, may have selected one of the pads.
  local hinted = Tracks.lane_index_for_track(D.lane_tracks, r.GetSelectedTrack(0, 0))
  if hinted and hinted ~= state.hinted_lane then
    if hinted <= LANES and hinted ~= Kit.selected(app) then app.rs5k_manager.selected_slot = hinted end
  end
  state.hinted_lane = hinted
  state.selected_lane_by_guid[D.guid] = Kit.selected(app)

  S.card(x, y, w, h)
  local pad = 12
  local ix, iw = x + pad, w - pad * 2
  local cy = y + pad
  local head_h, to_euclid = header(app, D, ix, cy, iw)
  cy = cy + head_h + 10

  if app.song_open then
    cy = cy + song_row(app, D, ix, cy, iw) + 10
  end
  local trouble = Deck.trouble(state)
  if not trouble and D.output.enabled and Lane.style(D.lane_tracks) ~= "external" then
    trouble = "The instrument track is gone. Choose another one in the ... menu."
  end
  if trouble then
    S.label("small", ix, cy, 18, C.warning, trouble, iw)
    cy = cy + 22
  end

  local bar, bars = bar_in_view(app, D)
  local shown = bars_shown(app, D, iw)
  if y + h - pad - cy >= 16 * 17 + STRIP_H + 8 then
    bar_strip(app, D, kit, ix, cy, iw, shown)
    cy = cy + STRIP_H + 6
    -- (the pattern may have another length by now)
    bars = D.steps // BAR
    bar, shown = clamp(state.bar, 1, bars), bars_shown(app, D, iw)
  end
  local from, span = (first_bar(bar, shown, bars) - 1) * BAR, shown * BAR
  local left = y + h - pad - cy
  local panel = left >= 16 * 20 + 98 and clamp(math.floor(left * 0.2), 86, 130) or 56
  if left < 16 * 17 + 70 then panel = 0 end
  -- (a little more than that, and the buttons beside the bars all fit)
  if panel >= 56 and panel < 100 and left - 114 >= 16 * 18 then panel = 100 end
  local room = left - (panel > 0 and panel + 14 or 0)
  local lane_h = clamp(math.floor(room / LANES), 18, 32)

  local flags = 0
  if lane_h * LANES <= room then
    flags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  end
  local gx, pitch, gap = ix + 120, 20, 2
  r.ImGui_SetCursorScreenPos(ctx, ix - 4, cy)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0)
  local open = r.ImGui_BeginChild(ctx, "##lanes", iw + 8, math.min(room, lane_h * LANES), 0, flags)
  r.ImGui_PopStyleColor(ctx)
  r.ImGui_PopStyleVar(ctx)
  if open then
    S.use(ctx)
    local ox, oy = r.ImGui_GetCursorScreenPos(ctx)
    local scroll_w = lane_h * LANES > room and 10 or 0
    gx, pitch, gap = rows(app, D, kit, ox + 4, oy, iw - scroll_w, lane_h, from, span)
    S.finish(ox, oy + lane_h * LANES - 1, 1, 1)
    r.ImGui_EndChild(ctx)
  end
  S.use(ctx)

  if panel > 0 then
    local py = cy + lane_h * LANES + 7
    S.line(ix, py, ix + iw, py, C.separator, 1)
    per_step(app, D, kit, ix, py + 8, iw, y + h - pad - py - 8, gx, pitch, gap, from, span)
  end
  -- Asked for from the menu of a lane: the only way in when the window is low.
  if state.want_lane_settings then
    state.want_lane_settings = nil
    r.ImGui_OpenPopup(ctx, "##lane_settings")
  end
  local lane = Kit.selected(app)
  LaneSettings.draw(app, D, lane, lane_label(D, kit, lane))
  return to_euclid
end

return M
