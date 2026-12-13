-- Everything that makes one lane run differently from the others: how it
-- triggers, its speed and direction, echo, groove and random pitch.

local r = reaper
local Theme = require("core.theme")
local Lane = require("core.lane")
local Naming = require("core.naming")
local VSTi = require("core.vsti_output")
local Util = require("core.seq.util")
local Deck = require("core.seq.deck")
local GRV = require("core.seq.grooves")
local Options = require("core.seq.lane_options")
local Params = require("core.seq.rs5k_params")
local GrooveMenu = require("ui.seq.groove_menu")
local Widgets = require("ui.seq.widgets")

local M = {}

local LABEL_W, FIELD_W = 92, 210
local MASKS = { "xxxx", "x...", ".x..", "..x.", "...x", ".x.x", "x.x.", "x..x", "xx..", "..xx" }

local function row(ctx, label, tip)
  r.ImGui_AlignTextToFramePadding(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, label)
  if tip and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end
  r.ImGui_SameLine(ctx, LABEL_W)
  r.ImGui_SetNextItemWidth(ctx, FIELD_W)
end

local function tip(ctx, text)
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, text) end
end

-- A row of buttons of which one is on. Returns the value that was pressed.
local function choice(ctx, id, items, current)
  local picked
  local w = math.floor((FIELD_W - 4 * (#items - 1)) / #items)
  for i, it in ipairs(items) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 4) end
    local press = it[1] == current and Theme.primary_button or Theme.ghost_button
    if press(ctx, it[2] .. "##" .. id .. i, w, 0) then picked = it[1] end
  end
  return picked
end

local function combo(ctx, id, items, current, label_of)
  local picked
  if r.ImGui_BeginCombo(ctx, "##" .. id, label_of(current)) then
    for i, v in ipairs(items) do
      if r.ImGui_Selectable(ctx, label_of(v) .. "##" .. id .. i, v == current) then picked = v end
    end
    r.ImGui_EndCombo(ctx)
  end
  return picked
end

local function trigger(ctx, D, lane, cfg)
  row(ctx, "Plays", "One-shot: every hit rings out.\nGate: a note lasts as long as its step says, with the Gate and Length bars.")
  local mode = choice(ctx, "ls_mode", { { "oneshot", "One-shot" }, { "gate", "Gate" } }, cfg.mode == "oneshot" and "oneshot" or "gate")
  if mode then
    cfg.mode = mode
    Deck.save(D)
  end

  local track = D.lane_tracks[lane]
  local fx = track and Lane.fx(D.lane_tracks, lane) or -1
  if fx >= 0 then
    row(ctx, "Note-off")
    local on = Params.rs5k_obeys_note_off(track, fx)
    local changed, value = r.ImGui_Checkbox(ctx, "Stop when the note ends##ls_off", on)
    if changed then Params.set_rs5k_obey_note_off(track, fx, value) end
    tip(ctx, "Off: the sample rings on, and hits can overlap.\nOn: a new hit or the end of the note cuts it. Gate needs this.")
  elseif Lane.style(D.lane_tracks) == "external" then
    row(ctx, "MIDI note")
    local note = VSTi.note(D.output, lane)
    local changed, value = r.ImGui_SliderInt(ctx, "##ls_note", note, 0, 127, Naming.note_name(note) .. "  %d")
    if changed then
      D.output.notes[lane] = Util.clamp(value, 0, 127)
      VSTi.save(D.parent, D.output)
      D.state.engine_setup_id = nil
      D.state.engine_restart_pending = true
    end
  end

  row(ctx, "Speed")
  local speed = choice(ctx, "ls_speed", { { 0.5, "Half" }, { 1, "Normal" }, { 2, "Double" } }, Options.normalize_lane_speed(cfg.speed))
  if speed then
    cfg.speed = speed
    Deck.save(D)
  end

  row(ctx, "Direction")
  local dir = Options.normalize_lane_direction(cfg.direction)
  local want = choice(ctx, "ls_dir", { { "fw", "Forward" }, { "bw", "Back" }, { "pendulum", "Both" } }, dir)
  if want then
    cfg.direction = want
    Deck.save(D)
  end

  row(ctx, "Steps", "How many steps before this lane starts over.\nIt always takes the whole pattern over them: fewer steps are longer steps.")
  local turned, steps = r.ImGui_SliderInt(ctx, "##ls_cycle", cfg.cycle_steps, 1, D.steps, "%d of " .. D.steps)
  if turned then
    cfg.cycle_steps = Util.clamp(steps, 1, D.steps)
    Deck.save(D)
  end

  row(ctx, "Sounds on", "Which rounds of four this lane takes part in.\nx plays, . rests.")
  local mask = combo(ctx, "ls_mask", MASKS, Options.normalize_step_mode_mask(cfg.step_mode_mask), function(v)
    return v == "xxxx" and "Every round" or v
  end)
  if mask then
    cfg.step_mode_mask = mask
    Deck.save(D)
  end
end

local function echo(ctx, D, cfg)
  row(ctx, "Echo")
  local changed, on = r.ImGui_Checkbox(ctx, "Repeat every hit##ls_echo", cfg.echo_enabled == true)
  if changed then
    cfg.echo_enabled = on
    Deck.save(D)
  end
  if not cfg.echo_enabled then return end
  row(ctx, "")
  local half = math.floor((FIELD_W - 4) / 2)
  local function half_combo(id, items, current, label, field, hint)
    r.ImGui_SetNextItemWidth(ctx, half)
    local picked = combo(ctx, id, items, current, label)
    tip(ctx, hint)
    if picked then
      cfg[field] = picked
      Deck.save(D)
    end
  end
  half_combo("ls_en", { 1, 2, 3, 4 }, Options.normalize_lane_echo_count(cfg.echo_count),
    function(v) return v .. "x" end, "echo_count", "How many repeats")
  r.ImGui_SameLine(ctx, 0, 4)
  half_combo("ls_er", Options.ECHO_RATE_ITEMS, Options.normalize_lane_echo_rate(cfg.echo_rate),
    Options.lane_echo_rate_label, "echo_rate", "Time between the repeats")
  row(ctx, "")
  local modes = {}
  for i, it in ipairs(Options.ECHO_MODE_ITEMS) do modes[i] = it.value end
  half_combo("ls_em", modes, Options.normalize_lane_echo_mode(cfg.echo_vel_mode),
    Options.lane_echo_mode_label, "echo_vel_mode", "Whether the repeats get louder or softer")
  r.ImGui_SameLine(ctx, 0, 4)
  half_combo("ls_es", Options.ECHO_STEP_ITEMS, Options.normalize_lane_echo_step(cfg.echo_vel_step),
    function(v) return "by " .. v end, "echo_vel_step", "How much louder or softer each repeat is")
end

local function groove_tip(name)
  local g = GRV.get(name)
  if not g then return nil end
  return name .. "\n" .. GRV.lib.summary(g) .. "\n\n" .. GRV.lib.shape(g)
    .. "\n> late    < early    . not moved\n\nA lane that only plays where the dots are will not change."
end
M.groove_tip = groove_tip

local function groove(ctx, D, cfg)
  local follows = cfg.groove == GRV.GLOBAL
  local name, amount = GRV.resolve(D.seq, cfg)
  row(ctx, "Groove")
  local label = follows and "The kit's: " .. (D.seq.groove or "none") or (cfg.groove or "None")
  if r.ImGui_BeginCombo(ctx, "##ls_groove", label) then
    local picked
    if r.ImGui_Selectable(ctx, "None##ls_g_none", cfg.groove == nil) then
      cfg.groove, cfg.groove_amount = nil, 0
      Deck.save(D)
    end
    if r.ImGui_Selectable(ctx, "The kit's groove##ls_g_kit", follows) then
      cfg.groove = GRV.GLOBAL
      Deck.save(D)
    end
    tip(ctx, "Follows the groove at the foot of the window.")
    r.ImGui_Separator(ctx)
    local names = GRV.list()
    picked = GrooveMenu.draw_builtins(ctx, cfg.groove, "lane")
    picked = GRV.tree and GrooveMenu.draw_tree(ctx, GRV.tree, cfg.groove, "lane") or picked
    if picked then
      cfg.groove = picked
      if (tonumber(cfg.groove_amount) or 0) <= 0 then cfg.groove_amount = 0.5 end
      Deck.save(D)
    end
    if #names == 0 then r.ImGui_TextDisabled(ctx, "No .mid files found") end
    GrooveMenu.draw_footer(ctx, "lane")
    r.ImGui_EndCombo(ctx)
  elseif name and r.ImGui_IsItemHovered(ctx) then
    local text = groove_tip(name) or (name .. "\ncould not be read: " .. tostring(GRV.error(name)))
    r.ImGui_SetTooltip(ctx, text)
  end
  if cfg.groove and not follows then
    row(ctx, "")
    local changed, value = r.ImGui_SliderInt(ctx, "##ls_amount", math.floor((amount or 0) * 100 + 0.5), 0, 100, "Amount %d%%")
    if changed then
      cfg.groove_amount = Util.clamp(value / 100, 0, 1)
      Deck.save(D)
    end
  end
end

function M.draw(app, D, lane, name)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##lane_settings") then return end
  local cfg = Deck.lane_cfg(D, lane)
  local pushed = Theme.push_h2(ctx)
  r.ImGui_Text(ctx, name .. " ")
  Theme.pop_font(ctx, pushed)
  trigger(ctx, D, lane, cfg)
  r.ImGui_Separator(ctx)
  echo(ctx, D, cfg)
  r.ImGui_Separator(ctx)
  groove(ctx, D, cfg)
  row(ctx, "Humanize")
  local changed, tight = r.ImGui_Checkbox(ctx, "Keep this lane tight##ls_tight", cfg.tight == true)
  if changed then
    cfg.tight = tight
    Deck.save(D)
  end
  tip(ctx, "Leaves this lane alone when the kit is humanized, under Swing at the foot of the window.")
  r.ImGui_Separator(ctx)
  row(ctx, "Random pitch")
  if Widgets.pitch_rand_draw_dice(ctx, "ls_dice", 26, cfg) then Deck.save(D) end
  r.ImGui_SameLine(ctx, 0, 8)
  r.ImGui_AlignTextToFramePadding(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Click to roll, right-click for range")
  r.ImGui_EndPopup(ctx)
end

return M
