-- The bar at the foot of the window: play, swing, pattern or song, and writing
-- to the project. It is there on every page, so the beat is never further away
-- than one click -- whatever you are looking for in the meantime.

local r = reaper
local Theme = require("core.theme")
local Util = require("core.seq.util")
local Deck = require("core.seq.deck")
local GRV = require("core.seq.grooves")
local History = require("core.seq.history")
local GrooveMenu = require("ui.seq.groove_menu")
local LaneSettings = require("ui.machine.lane_settings")
local Kit = require("ui.machine.kit")
local Pads = require("ui.machine.pads")
local S = require("ui.studio")

local M = {}

M.HEIGHT = 46
local H = 34

-- With Follow on, REAPER's transport is the clock -- so the button works that
-- one, instead of sitting there greyed out.
local function toggle(app, D)
  if D.follow then
    local running = ((r.GetPlayState and r.GetPlayState() or 0) & 1) == 1
    if running then r.OnStopButton() else r.OnPlayButton() end
  elseif D.state.playing then
    Deck.stop(D)
  else
    Deck.play(D, app.song_open)
  end
end
M.toggle = toggle

-- Plays the pads into the pattern. Starts the beat when it stands still, since
-- there is nothing to play along with otherwise.
local function record(app, D)
  local on = Deck.recording(D)
  Kit.record(app, D, not on)
  if not on and not D.state.playing then toggle(app, D) end
end

local function swing_list(app, D, x, y, w)
  local ctx, seq = app.ctx, D.seq
  if not S.drop_list("##foot_swing", x, y, w, H) then return end
  Theme.label(ctx, "Humanize")
  for _, it in ipairs({
    { "humanize_time", "Timing", "How far hits may be off the beat, early or late.\nAt 100% that is a quarter of a step at most; most are much closer." },
    { "humanize_vel", "Loudness", "How much harder or softer each hit may be" },
  }) do
    r.ImGui_SetNextItemWidth(ctx, 190)
    local moved, v = r.ImGui_SliderInt(ctx, "##fh_" .. it[1], math.floor((seq[it[1]] or 0) * 100 + 0.5), 0, 100, it[2] .. " %d%%")
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, it[3]) end
    if moved then
      seq[it[1]] = S.clamp(v, 0, 100) / 100
      Deck.save(D)
    end
  end
  Theme.label(ctx, "Swing")
  if r.ImGui_MenuItem(ctx, "None##fg_none", nil, seq.groove == nil) then Deck.set_groove(D, nil) end
  r.ImGui_Separator(ctx)
  local names = GRV.list()
  local picked = GrooveMenu.draw_builtins(ctx, seq.groove, "kit")
  picked = GRV.tree and GrooveMenu.draw_tree(ctx, GRV.tree, seq.groove, "kit") or picked
  if picked then Deck.set_groove(D, picked) end
  if #names == 0 then r.ImGui_TextDisabled(ctx, "No .mid files found") end
  GrooveMenu.draw_footer(ctx, "kit")
  r.ImGui_EndPopup(ctx)
end

local function swing(app, D, x, y, w)
  local C, seq = Theme.colors, D.seq
  S.label("body", x, y, H, C.text_dim, "Swing")
  local lw = S.tw("body", "Swing") + 8
  local aw = 62
  local dw = w - lw - aw - 6
  local tip = "The timing of the whole kit"
  if seq.groove then
    local n = Deck.groove_lanes(D)
    tip = (LaneSettings.groove_tip(seq.groove) or seq.groove) .. "\n\n"
      .. (n == 16 and "All lanes follow it." or n .. " of 16 lanes follow it. Lane settings decides which.")
  end
  local loose = (seq.humanize_time or 0) > 0 or (seq.humanize_vel or 0) > 0
  if loose then tip = tip .. "\n\nHumanized: " .. math.floor(seq.humanize_time * 100 + 0.5) .. "% timing, "
    .. math.floor(seq.humanize_vel * 100 + 0.5) .. "% loudness" end
  S.drop("##foot_swing", x + lw, y, dw, H, seq.groove and seq.groove .. (loose and " +" or "") or (loose and "Humanized" or "None"),
    tip, nil, seq.groove == nil and not loose)
  swing_list(app, D, x + lw, y, dw)
  local amount = math.floor((tonumber(seq.groove_amount) or 0) * 100 + 0.5)
  local moved = S.dragval("##foot_amount", x + lw + dw + 6, y, aw, H, amount, 0, 100, amount .. "%",
    "How much of it. Drag sideways, or double-click for half.", 50, 1, seq.groove == nil)
  if moved then
    seq.groove_amount = S.clamp(math.floor(moved + 0.5) / 100, 0, 1)
    Deck.save(D)
  end
end

-- ---------------------------------------------------------------------------
-- Fills
-- ---------------------------------------------------------------------------

local LENGTHS = { { 4, "One beat" }, { 8, "Half a bar" }, { 16, "A bar" } }
local TIMES = { { 0, "Only when I press Fill" }, { 2, "Every 2nd time" }, { 4, "Every 4th time" }, { 8, "Every 8th time" } }

local function fill_popup(app, D, x, y)
  local ctx, seq, C = app.ctx, D.seq, Theme.colors
  if not r.ImGui_IsPopupOpen(ctx, "##fill_pop") then return end
  r.ImGui_SetNextWindowPos(ctx, x, y - 8, 0, 0, 1)
  if not r.ImGui_BeginPopup(ctx, "##fill_pop") then return end
  local has = Deck.has_fill(D)
  Theme.label(ctx, has and "Make another one" or "Make a fill at the end of this pattern")
  for i, it in ipairs(LENGTHS) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 4) end
    if Theme.ghost_button(ctx, it[2] .. "##fill_make" .. i, 84, 0) then
      app.fill_failed = not Deck.make_fill(D, Kit.roles(app), it[1])
    end
  end
  if app.fill_failed then r.ImGui_TextColored(ctx, C.warning, "There is nothing on the pads to play one on.") end
  if has then
    Theme.label(ctx, "When it comes")
    for _, it in ipairs(TIMES) do
      if r.ImGui_RadioButton(ctx, it[2] .. "##fill_every" .. it[1], (seq.fill_every or 0) == it[1]) then
        seq.fill_every = it[1]
        Deck.save(D)
      end
    end
    r.ImGui_Dummy(ctx, 0, 2)
    if Theme.ghost_button(ctx, "Remove the fill##fill_clear", 124, 0) then Deck.clear_fill(D) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Takes out the steps that only play in a fill.\nThe ones that made way for it play always again.") end
  end
  r.ImGui_Separator(ctx)
  r.ImGui_TextDisabled(ctx, "By hand: Alt and click puts a fill step in the grid,\nor set When under the lanes.")
  r.ImGui_EndPopup(ctx)
end

local FILL_W = 52
local function fill(app, D, x, y)
  local C = Theme.colors
  local has = Deck.has_fill(D)
  local lit = has and Deck.in_fill(D)
  local pressed = S.pill("##foot_fill", x, y, FILL_W, H, "Fill", lit and "fill" or (D.state.fill_held and "on" or nil),
    has and "Plays the fill at the end of this round, or as long as you hold it" or "Make a fill for this pattern")
  local held = r.ImGui_IsItemActive(app.ctx)
  if has then Deck.fill(D, held) elseif pressed then r.ImGui_OpenPopup(app.ctx, "##fill_pop") end
  if S.right_clicked() or S.iconbtn("##foot_fill_more", x + FILL_W + 1, y + 6, 22, "caret", false, "Make, change or remove a fill") then
    app.fill_failed = nil
    r.ImGui_OpenPopup(app.ctx, "##fill_pop")
  end
  fill_popup(app, D, x, y)
end

local turned = nil
local function volume(app, D, x, y, w)
  local parent = D.parent
  local db = S.clamp(Util.linear_to_db(tonumber(r.GetMediaTrackInfo_Value(parent, "D_VOL")) or 1), -60, 12)
  local moved = S.dragval("##foot_volume", x, y, w, H, db, -60, 12, string.format("%.1f dB", db),
    "Volume of the kit: the fader of its track. Double-click for 0 dB.", 0, 0.25)
  if moved then
    r.SetMediaTrackInfo_Value(parent, "D_VOL", Util.db_to_linear(math.floor(moved * 10 + 0.5) / 10))
    turned = { track = parent, at = r.time_precise() }
  end
  if turned and r.time_precise() - turned.at > 0.4 and not r.ImGui_IsMouseDown(app.ctx, 0) then
    if r.ValidatePtr2(0, turned.track, "MediaTrack*") then History.note(turned.track, "Kit Maker: kit volume", 1) end
    turned = nil
  end
end

local function set_song(app, D, on)
  if app.song_open == on then return end
  app.song_open = on
  if D.playing and not D.follow then Deck.play(D, on) end
end

local function to_midi(app, D, song, times)
  local ok = Deck.export(D, song, times)
  app.foot_note = ok and "Written" or "No steps on"
  app.foot_note_at = r.time_precise()
end

local function more_menu(app, D)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##foot_more") then return end
  if r.ImGui_MenuItem(ctx, "Pattern to MIDI item##fm_one") then to_midi(app, D, false) end
  if r.ImGui_MenuItem(ctx, "Pattern to MIDI item, four times##fm_four") then to_midi(app, D, false, 4) end
  if D.mode == "step" and r.ImGui_MenuItem(ctx, "Song to MIDI item##fm_song") then to_midi(app, D, true) end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "Follow REAPER's transport##fm_follow", nil, D.follow) then Deck.follow(D, not D.follow) end
  if D.mode == "step" and r.ImGui_MenuItem(ctx, "Play the song##fm_songmode", nil, app.song_open == true) then
    set_song(app, D, not app.song_open)
  end
  Pads.resample_menu(app, D, Kit.open(app))
  if D.mode == "step" and r.ImGui_MenuItem(ctx, "Fill...##fm_fill") then app.want_fill = true end
  if r.ImGui_MenuItem(ctx, "Stop, and put the pads back##fm_stop") then Deck.stop(D) end
  r.ImGui_EndPopup(ctx)
end

function M.draw(app, D, x, y, w)
  local C = Theme.colors
  S.rect(x, y, x + w, y + M.HEIGHT, C.bar, 8, r.ImGui_DrawFlags_RoundCornersBottom())
  S.line(x, y + 0.5, x + w, y + 0.5, C.border, 1)
  local pad = 14
  local cy = y + (M.HEIGHT - H) / 2
  local left, right = x + pad, x + w - pad
  if not D then
    S.pill("##foot_play", left, cy, 84, H, "Play", "off", nil, "bold", "play")
    S.label("body", left + 98, cy, H, C.text_dim, "No kit in this project yet", right - left - 98)
    return
  end

  local state, step = D.state, D.mode == "step"
  if S.pill("##foot_play", left, cy, 84, H, state.playing and "Stop" or "Play", "fill",
      D.follow and "Starts and stops REAPER, and the beat with it" or (state.playing and "Stop the beat" or "Play the beat"),
      "bold", state.playing and "stop" or "play") then
    toggle(app, D)
  end
  left = left + 84 + 6
  if step then
    local on = Deck.recording(D)
    -- (lit while it is on: what you touch now changes the pattern)
    if on then S.rect(left, cy, left + H, cy + H, C.danger, 6) end
    if S.iconbtn("##foot_record", left, cy, H, "record", false, on and "Recording: play the pads. Click to stop recording; the beat goes on."
        or "Record: what you play on the pads goes into the pattern, on the nearest step.\nUse the mouse, a MIDI keyboard, or the keys Z X C V up to 1 2 3 4.\nWith Follow REAPER on you can have REAPER's metronome with it.", on and C.window_bg or C.danger) then
      record(app, D)
    end
    left = left + H + 4
  end
  local rep = D.data.repeat_enabled ~= false
  if S.iconbtn("##foot_repeat", left, cy, H, "loop", rep, rep and "Goes round until you stop it" or "Plays once and stops",
      rep and C.accent or nil) then
    Deck.set_repeat(D, not rep)
  end
  left = left + H + 14

  -- What does not fit is in the ... menu, least used first.
  local label = (app.song_open and step) and "Song to MIDI item" or "Pattern to MIDI item"
  local full_w = math.ceil(S.tw("body", label)) + 32
  local seg_song = 4 + S.tw("bold", "Pattern") + S.tw("bold", "Song") + 48
  local seg_follow = 4 + S.tw("bold", "Follow REAPER") + S.tw("bold", "Free") + 48
  local fill_w = FILL_W + 24
  local room = right - left - H - 8
  if step and room < full_w + seg_song + seg_follow + fill_w + 200 + 16 * 5 then
    label = "To MIDI"
    full_w = math.ceil(S.tw("body", label)) + 28
  end
  local show = { export = full_w }
  room = room - full_w - 16
  local function take(key, width)
    if room >= width then
      show[key] = width
      room = room - width - 16
    end
  end
  if room < 0 then
    label = "To MIDI"
    show.export = math.ceil(S.tw("body", label)) + 28
    room = right - left - H - 8 - show.export - 16
  end
  if step then take("song", seg_song) end
  take("follow", seg_follow)
  if step then take("swing", 200) end
  if step then take("fill", fill_w) end
  take("volume", 74)
  if show.swing then
    show.swing = math.min(330, show.swing + math.max(0, room))
  end

  if show.swing then
    swing(app, D, left, cy, show.swing)
    left = left + show.swing + 16
  end
  if show.song then
    local picked = S.seg("##foot_song", left, cy + 2, H - 4, {
      { label = "Pattern", tip = "Plays the pattern you see" },
      { label = "Song", tip = "Plays the patterns in the order you put them in, above the lanes.\nWith Follow REAPER on it is the pattern that plays." },
    }, app.song_open and 2 or 1)
    if picked then set_song(app, D, picked == 2) end
    left = left + seg_song + 16
  end
  if show.fill then
    fill(app, D, left, cy)
    left = left + fill_w + 16
  end
  if app.want_fill then
    app.want_fill = nil
    r.ImGui_OpenPopup(app.ctx, "##fill_pop")
  end
  if step and not show.fill then fill_popup(app, D, left, cy) end
  if show.follow then
    local picked = S.seg("##foot_follow", left, cy + 2, H - 4, {
      { label = "Follow REAPER", tip = "The beat starts, stops and moves with REAPER's transport" },
      { label = "Free", tip = "The beat plays by itself, at the tempo of the project" },
    }, D.follow and 1 or 2)
    if picked then Deck.follow(D, picked == 1) end
    left = left + seg_follow + 16
  end
  if show.volume then volume(app, D, left, cy, show.volume) end

  local ex = right - H - 4 - show.export
  local note = app.foot_note and r.time_precise() - app.foot_note_at < 3 and app.foot_note
  if S.pill("##foot_export", ex, cy, show.export, H, note or label, "line",
      "Writes it as MIDI items at the edit cursor, on the tracks of the pads") then
    to_midi(app, D, app.song_open and step)
  end
  if S.iconbtn("##foot_more_btn", right - H, cy, H, "dots", false, "More") then r.ImGui_OpenPopup(app.ctx, "##foot_more") end
  more_menu(app, D)
end

return M
