-- The pads, and the dice underneath them.

local r = reaper
local Theme = require("core.theme")
local Naming = require("core.naming")
local Peaks = require("core.peaks")
local Deck = require("core.seq.deck")
local Manager = require("ui.rs5k_manager_view")
local Browser = require("ui.browser_view")
local S = require("ui.studio")
local Kit = require("ui.machine.kit")
local Drum = require("core.drum")
local PadOutput = require("core.pad_output")
local Drag = require("core.drag_in")
local ConvertDialog = require("ui.machine.convert_dialog")

local Model = Manager.model
local M = {}

M.LIBRARY, M.MACHINE = "library_pads_hidden", "machine_pads_hidden"
M.RAIL = 36

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

-- ---------------------------------------------------------------------------
-- The kit's own menu
-- ---------------------------------------------------------------------------

local function track_label(track)
  local _, name = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  if name and name ~= "" then return name end
  return "Track " .. math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 0)
end
M.track_label = track_label

local function find_missing(app, parent)
  local rl = app.rs5k_manager.relink
  rl.items = Model.scan_rack_missing(app, parent, true)
  rl.status = #rl.items == 0 and "All samples present" or nil
  rl.request_open = true
end

-- Looks once at every kit you go to. Samples in a place that was pointed out
-- before are put right without a word; for the others it asks.
function M.look_for_missing(app, parent)
  local rl = app.rs5k_manager.relink
  local guid = parent and r.GetTrackGUID(parent) or nil
  if guid == rl.scanned_guid then return end
  rl.scanned_guid = guid
  local items, fixed = Model.scan_rack_missing(app, parent, true)
  if fixed > 0 then Kit.touch(app) end
  if #items == 0 then return end
  rl.items, rl.status, rl.request_open = items, nil, true
end

local function kit_menu(app, kit, parent, x, y, w, h)
  local ctx = app.ctx
  if not S.drop_list("##kit", x, y, w, h) then return end
  local kits = Kit.kits(app)
  for i, track in ipairs(kits) do
    local number = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") or 0)
    if r.ImGui_MenuItem(ctx, track_label(track) .. " ##kit_" .. i, "track " .. number, track == parent) then
      Kit.show(app, track)
    end
  end
  local other = Kit.candidate(app)
  if other and other ~= parent then
    if r.ImGui_MenuItem(ctx, "Use the folder " .. track_label(other) .. "##kit_folder") then Kit.show(app, other) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "The folder you selected in REAPER has instruments that can be played as pads") end
  end
  r.ImGui_Separator(ctx)
  if r.ImGui_BeginMenu(ctx, "New empty kit##kit_new") then
    if r.ImGui_MenuItem(ctx, "A track for every pad##kit_new_tracks") then
      Model.create_empty_rack(app, true)
      Kit.touch(app)
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Every pad gets its own volume, pan and effects in REAPER's mixer") end
    if r.ImGui_MenuItem(ctx, "Everything on one track##kit_new_one") then
      Model.create_empty_rack(app, true, true)
      Kit.touch(app)
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Keeps the project small; the pads are mixed here in Kit Maker") end
    r.ImGui_EndMenu(ctx)
  end
  r.ImGui_BeginDisabled(ctx, not parent)
  if r.ImGui_MenuItem(ctx, "Rename...##kit_rename") then Model.open_rename_popup(app, parent) end
  if r.ImGui_MenuItem(ctx, "Find missing samples##kit_missing") then find_missing(app, parent) end
  if parent and ConvertDialog.can(parent) then
    if r.ImGui_MenuItem(ctx, "Move to the drum engine...##kit_convert") then ConvertDialog.open(app, parent) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "This kit plays through RS5k. Shows first what would change.") end
  end
  if r.ImGui_BeginMenu(ctx, "MIDI keyboard##kit_midi") then
    if r.ImGui_MenuItem(ctx, "Play the pads##kit_arm", nil, kit.armed) then Kit.arm(app, not kit.armed) end
    r.ImGui_Separator(ctx)
    local target = require("core.seq_bus").find_bus(parent) or parent
    local current = Model.track_midi_input_value(target)
    for _, opt in ipairs(Model.midi_input_options()) do
      if r.ImGui_MenuItem(ctx, opt.label .. " ##kit_in_" .. opt.value, nil, opt.value == current) then
        Model.apply_rack_midi_input(parent, kit.rows, opt.value)
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  if r.ImGui_BeginMenu(ctx, "Colour the tracks##kit_colours") then
    local look = app.browser
    local changed, picked = r.ImGui_ColorEdit4(ctx, "Colour##kit_colour_pick", look.manager_rack_color or 0x4DA3FFFF,
      r.ImGui_ColorEditFlags_NoInputs())
    if changed then
      look.manager_rack_color = (picked & 0xFFFFFF00) | 0xFF
      app.save()
    end
    local turned, gradient = r.ImGui_Checkbox(ctx, "Lighter towards the last pad##kit_colour_fade", look.manager_rack_gradient == true)
    if turned then
      look.manager_rack_gradient = gradient
      app.save()
    end
    local apply = Theme.ghost_button(ctx, "Colour them##kit_colour", 110, 0)
    r.ImGui_EndMenu(ctx)
    if apply then
      r.Undo_BeginBlock()
      Model.apply_rack_colors(parent, kit.rows, app.browser.manager_rack_color, app.browser.manager_rack_gradient == true)
      r.TrackList_AdjustWindows(false)
      r.UpdateArrange()
      r.Undo_EndBlock("TK Kit Maker: Apply rack colors", -1)
    end
  end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_EndPopup(ctx)
end

-- Returns the height used. `big` is the state of the large pads, `away` the name
-- of the setting that puts these away: the Library and the Machine page each
-- have their own.
local function header(app, kit, parent, x, y, w, big, away)
  local h = 30
  local save = big and "Save kit" or "Save"
  local save_w = math.ceil(S.tw("body", save)) + 22
  local library = away == M.LIBRARY
  local icons = 32 * ((away and not library) and 3 or 2)
  local name_w = math.max(80, w - save_w - icons - 10 - 32)
  if big then name_w = math.min(name_w, 260) end
  S.drop("##kit", x, y, name_w, h, parent and track_label(parent) or "No kit", "Which kit you are working on, and everything you can do with it", "cap")
  kit_menu(app, kit, parent, x, y, name_w, h)
  local stays = Kit.stays(app)
  if S.iconbtn("##kit_stay", x + name_w + 2, y, 30, stays and "lock" or "unlock", stays,
      stays and "Stays with this kit, whatever track you select in REAPER.\nClick to go along with the kit you select again."
        or "Goes along with the kit you select in REAPER.\nClick to stay with this one.", stays and Theme.colors.accent or nil) and parent then
    Kit.stay(app, not stays)
  end
  local cx = x + w
  cx = cx - 30
  if away then
    if S.iconbtn("##pads_away", cx, y, 30, "left", false, "Put the pads away") then
      app[away] = true
      app.save()
    end
    if not library then cx = cx - 32 end
  end
  if not library and S.iconbtn("##big", cx, y, 30, "grid", big, big and "Back to the steps" or "Big pads, to play with the mouse or a touch screen") then
    app.big_pads = not app.big_pads
    app.save()
  end
  cx = cx - 32
  if S.iconbtn("##arm", cx, y, 30, "speaker", kit and kit.armed,
      kit and kit.armed and "MIDI keyboard on: your keys play these pads, from C1 up.\nClick to turn off."
        or "Click to play these pads from a MIDI keyboard.\nAlso lets a click on a pad go through the sampler itself.",
      kit and kit.armed and Theme.colors.accent or nil) and parent then
    Kit.arm(app, not kit.armed)
  end
  if S.pill("##save_kit", cx - save_w - 4, y, save_w, h, save, not parent and "off" or nil,
      "Save kit: writes the samples of this kit to a folder of its own") and parent then
    app.rs5k_manager.rename_buffer = track_label(parent)
    Model.save_current_kit(app, parent, kit.rows)
  end
  return h
end

-- ---------------------------------------------------------------------------
-- A pad
-- ---------------------------------------------------------------------------

-- Reading a file to draw it takes time, so only a few new ones a frame, and
-- after a slow one (a hard disk that has to look for it) a rest that is longer
-- than it took. `later`: only when it was read before.
local budget, rest_until = 0, 0
local function outline(path, buckets, from, to, later)
  if not path then return nil end
  M.seen = M.seen or {}
  local key = path .. "|" .. buckets -- (one read serves every part of a file)
  if not M.seen[key] then
    if budget <= 0 or later then return nil end
    budget = budget - 1
    M.seen[key] = true
    local began = r.time_precise()
    local points = Peaks.outline(path, buckets, from, to)
    local now = r.time_precise()
    if now - began > 0.005 then budget, rest_until = 0, now + (now - began) * 1.5 end
    return points
  end
  return Peaks.outline(path, buckets, from, to)
end
M.outline = outline
function M.new_frame() budget = r.time_precise() >= rest_until and 2 or 0 end

-- The pads to put a resampled sound on. `first` is a pad that goes on top.
local function target_list(app, D, kit, from, first)
  local ctx = app.ctx
  local function one(slot, label)
    local pad = kit.pads[slot]
    if r.ImGui_MenuItem(ctx, (label or slot .. "  " .. (pad.empty and "empty" or pad.name)) .. "##rs_" .. slot) then
      Kit.resample(app, D, from, slot)
    end
  end
  if first then
    one(first, "This pad, in place of what it has")
    r.ImGui_Separator(ctx)
  end
  for slot = 1, Kit.PADS do if slot ~= first then one(slot) end end
end

-- "The pattern as a sample", for the menu of the pattern.
function M.resample_menu(app, D, kit)
  if not Kit.can_resample(D) then return end
  local ctx = app.ctx
  if r.ImGui_BeginMenu(ctx, "Resample to a pad##deck_resample") then
    local rounds, bars = Kit.pattern_rounds(D)
    r.ImGui_TextDisabled(ctx, not bars and "The rings, once round, as one sample"
      or (bars == 1 and "One bar" or bars .. " bars") .. " as one sample" .. (rounds > 1 and ", until all of it was heard" or ""))
    r.ImGui_TextDisabled(ctx, "It replaces what is on the pad.")
    r.ImGui_Separator(ctx)
    target_list(app, D, kit)
    r.ImGui_EndMenu(ctx)
  end
end

-- "Move to" and "Copy to", for the menu of a pad and for the button under them.
-- `from` is part of the ids: the two can be open on the same pad.
local function move_menus(app, kit, slot, id)
  local ctx = app.ctx
  local function list(title, says, copy)
    if not r.ImGui_BeginMenu(ctx, title .. "##" .. id .. title) then return end
    r.ImGui_TextDisabled(ctx, says)
    r.ImGui_Separator(ctx)
    for n = 1, Kit.PADS do
      if n ~= slot then
        local other = kit.pads[n]
        if r.ImGui_MenuItem(ctx, n .. "  " .. (other.empty and "empty" or other.name) .. "##" .. id .. n) then
          Kit.move(app, slot, n, copy)
        end
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  list("Move to", "The steps go along. What is there comes to pad " .. slot .. ".", false)
  list("Copy to", "It replaces what is there. The steps stay.", true)
end

-- Where the sound of this pad goes, for its menu and for the editor. Only a kit
-- of the drum engine on one track has this to choose: the others have a track
-- for every pad already.
function M.output_label(pad)
  local pair = PadOutput.of(pad.row)
  if pair == 0 then return "kit", true end
  local track = PadOutput.tracks(pad.row.track)[pair]
  return track and PadOutput.name(track) or "gone", track ~= nil
end

function M.output_items(app, pad, id)
  local ctx = app.ctx
  local now = PadOutput.of(pad.row)
  local tracks = PadOutput.tracks(pad.row.track)
  if r.ImGui_MenuItem(ctx, "The track of the kit##" .. id .. "0", nil, now == 0) then Kit.output(app, pad.slot, 0) end
  for pair = 1, 15 do
    if tracks[pair] or pair == now then
      local label = tracks[pair] and PadOutput.name(tracks[pair]) or "Its track is gone"
      if r.ImGui_MenuItem(ctx, label .. "##" .. id .. pair, nil, pair == now) and pair ~= now then Kit.output(app, pad.slot, pair) end
    end
  end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "A new track for this pad##" .. id .. "new") then Kit.output(app, pad.slot, "new") end
end

local function pad_menu(app, D, kit, slot)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##pad_menu_" .. slot) then return end
  local pad = kit.pads[slot]
  r.ImGui_TextDisabled(ctx, "Pad " .. slot .. "  " .. pad.name .. " ")
  local file = app.browser.selected_file
  r.ImGui_BeginDisabled(ctx, not file)
  if r.ImGui_MenuItem(ctx, "Load the sample selected in the browser##pm_load") then Kit.load(app, slot, file) end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_BeginDisabled(ctx, not pad.path)
  if r.ImGui_MenuItem(ctx, "New sound for this pad##pm_roll") then Kit.roll(app, slot) end
  if r.ImGui_MenuItem(ctx, "Find samples that sound like this##pm_like") then
    app.like_request = { path = pad.path, slot = slot }
    app.strip_hidden, app.big_pads, app.machine_tab = false, false, 3
    app.set_view("machine")
  end
  if r.ImGui_MenuItem(ctx, "Lock##pm_lock", nil, Kit.locked(app, slot)) then Kit.lock(app, slot, not Kit.locked(app, slot)) end
  if D and r.ImGui_MenuItem(ctx, "Solo##pm_solo", nil, Deck.solo_map(D)[slot] == true) then Deck.solo(D, slot) end
  if D and pad.path and Kit.can_resample(D) and r.ImGui_BeginMenu(ctx, "Resample to##pm_resample") then
    r.ImGui_TextDisabled(ctx, "This pad with its settings, as a new sample on:")
    target_list(app, D, kit, slot, slot)
    r.ImGui_EndMenu(ctx)
  end
  r.ImGui_Separator(ctx)
  move_menus(app, kit, slot, "pm_")
  if PadOutput.can(pad.row) and r.ImGui_BeginMenu(ctx, "Output##pm_output") then
    M.output_items(app, pad, "pmo_")
    r.ImGui_EndMenu(ctx)
  end
  local fx_track, can_make = Kit.effects(pad)
  if (fx_track or can_make) and r.ImGui_MenuItem(ctx, "Effects on this pad##pm_fx") then Kit.open_effects(app, slot) end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "Show the file in its folder##pm_show") then Browser.model.reveal(pad.path) end
  r.ImGui_EndDisabled(ctx)
  -- (the drum engine has no window of its own worth opening: this is it)
  if not (pad.row and Drum.is(pad.row.fx)) then
    r.ImGui_BeginDisabled(ctx, not (pad.row and pad.row.has_rs5k))
    if r.ImGui_MenuItem(ctx, "Open the sampler##pm_rs5k") then Kit.open_sampler(app, slot) end
    r.ImGui_EndDisabled(ctx)
  elseif r.ImGui_MenuItem(ctx, "Empty this pad##pm_empty", nil, false, pad.path ~= nil) then
    Kit.empty(app, slot)
  end
  r.ImGui_EndPopup(ctx)
end

-- Puts a dropped file on a pad. A sender may tell about its drag itself and let
-- Windows do so as well, so the same one twice is one.
local function put_dropped(app, slot, path)
  local cut = app.browser.drag_slice
  app.browser.drag_slice = nil
  if not Model.is_audio_file_path(path) then
    app.foot_note, app.foot_note_at = "Only audio files go on a pad", r.time_precise()
    return
  end
  local last, now = app.last_drop, r.time_precise()
  if last and last.slot == slot and last.path == path and now - last.at < 1 and not cut then return end
  app.last_drop = { slot = slot, path = path, at = now }
  if not Kit.load(app, slot, path, cut) then app.foot_note, app.foot_note_at = "Could not load that on pad " .. slot, now end
  Kit.select(app, slot)
end

-- A sample that was held over a pad in the last frame and has been let go, by a
-- script that tells about its drag.
function M.take_external(app)
  local slot, path = Drag.update(app.ctx, app.script_name)
  if slot then put_dropped(app, slot, path) end
end

-- The item drawn last is a place to let a sample go for this pad: one from the
-- browser here, or from another window. Returns whether one is held over it.
function M.take_drop(app, slot, x, y, w, h)
  local ctx, state = app.ctx, app.browser
  local path
  local over = Drag.over(slot, x, y, w, h)
  if state.drag_sample_path then
    local mx, my = Model.global_mouse_pos(ctx)
    if Model.point_in_rect(mx, my, x, y, x + w, y + h) then
      over = true
      if state.drag_release_seen then
        path = state.drag_sample_path
        state.drag_sample_path, state.drag_release_seen = nil, false
      end
    end
  end
  if r.ImGui_BeginDragDropTarget and r.ImGui_BeginDragDropTarget(ctx) then
    over = true
    local payload = Model.accept_dropped_sample_path(ctx)
    if payload and payload ~= "" and not path then
      path = payload
      -- The same drag, seen twice: once by ImGui and once by us.
      state.drag_sample_path, state.drag_release_seen = nil, false
    end
    r.ImGui_EndDragDropTarget(ctx)
  end
  if path then put_dropped(app, slot, path) end
  return over
end

local function draw_pad(app, D, kit, slot, x, y, w, h, hot)
  local C = Theme.colors
  local pad = kit.pads[slot]
  local selected = Kit.selected(app) == slot
  local clicked, hov, act = S.hit("##pad_" .. slot, x, y, w, h)
  local name = app.pad_auto_name and Kit.auto_name(pad) or pad.name
  if name ~= pad.name then S.tip(pad.name) end
  if r.ImGui_IsItemActivated(app.ctx) then
    Kit.strike(app, D, slot)
  end
  -- Held and pulled off its place, it goes to another one.
  if act and not app.pad_drag and Kit.can_move(app, slot) then
    local mx, my = r.ImGui_GetMousePos(app.ctx)
    if not Model.point_in_rect(mx, my, x - 2, y - 2, x + w + 2, y + h + 2) then app.pad_drag = { from = slot } end
  end
  if r.ImGui_IsItemDeactivated(app.ctx) then
    Kit.release(app, slot)
    if app.pad_drag and app.pad_drag.from == slot then app.pad_drag.let_go = true end
  end
  if S.right_clicked() then
    Kit.select(app, slot)
    r.ImGui_OpenPopup(app.ctx, "##pad_menu_" .. slot)
  end
  local over = M.take_drop(app, slot, x, y, w, h)
  pad_menu(app, D, kit, slot)

  local colour = C.family[pad.family] or C.accent
  local flash = (app.rs5k_manager.pad_click_flash or {})[slot] or 0
  local lit = hot or flash > now() or act
  local bg = pad.empty and C.well or C.frame_bg
  if lit and not pad.empty then bg = S.mix(C.frame_bg, colour, 0.42)
  elseif hov then bg = S.mix(bg, C.text, 0.06) end
  S.rect(x, y, x + w, y + h, bg, 7)
  S.frame(x, y, x + w, y + h, (selected or over) and C.accent or (lit and colour or C.border), 7, (selected or over) and 2 or 1)

  local big = w >= 110 and h >= 90
  local m = big and 12 or 8
  local name_key = big and "h2" or (w >= 66 and "cap" or "small")
  local name_h = math.floor(S.line_h(name_key))
  S.rect(x + m, y + m, x + m + (big and 22 or 14), y + m + 3, pad.empty and C.step_a or colour, 1.5)
  local locked = Kit.locked(app, slot)
  if locked then S.icon("lock", x + w - m - 10, y + m - 3, 11, C.text_dim) end
  if D and Deck.solo_map(D)[slot] then
    local sx = x + w - m - (locked and 24 or 10)
    S.rect(sx - 1, y + m - 4, sx + 11, y + m + 8, C.accent, 3)
    S.label("tiny", sx + 5 - S.tw("tiny", "S") / 2, y + m - 4, 12, C.on_accent or C.window_bg, "S")
  end
  local foot = big and 18 or 13
  local ty = y + m + 5
  S.text(name_key, x + m, ty, pad.empty and C.text_faint or (selected and C.bright or C.text), S.fit(name_key, name, w - m * 2 + 2))

  local wy = ty + name_h + 1
  local wh = y + h - m - foot - wy + 4
  if wh >= 8 and pad.path then
    local n = math.max(8, math.floor((w - m * 2) / (big and 4 or 3)))
    local points = outline(pad.path, n, pad.from, pad.to)
    S.wave(points, n, x + m, wy, w - m * 2, wh, lit and C.bright or S.mix(bg, colour, 0.8))
  end
  local key = big and "small" or "tiny"
  local ny = y + h - m - S.line_h(key) + 4
  S.text(key, x + m, ny, C.text_faint, tostring(slot))
  local note = Naming.note_name(math.floor(pad.note))
  if w >= 58 then S.text(key, x + w - m - S.tw(key, note), ny, C.text_faint, note) end
end

-- A pad that is being dragged: shows where it would go, and takes it there.
-- `places` has the rectangles of the pads as they were just drawn.
local function drag_pad(app, kit, places)
  local ctx, C, drag = app.ctx, Theme.colors, app.pad_drag
  if not drag then return end
  local mx, my = r.ImGui_GetMousePos(ctx)
  local over
  for slot, p in ipairs(places) do
    if slot ~= drag.from and Model.point_in_rect(mx, my, p[1], p[2], p[1] + p[3], p[2] + p[4]) then over = slot break end
  end
  if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then drag.off, app.escape_used = true, true end
  local copy = (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0
  if drag.let_go or not r.ImGui_IsMouseDown(ctx, 0) then
    app.pad_drag = nil
    if over and not drag.off and drag.let_go then Kit.move(app, drag.from, over, copy) end
    return
  end
  if drag.off then return end
  local from = places[drag.from]
  S.rect(from[1], from[2], from[1] + from[3], from[2] + from[4], S.fade(C.card_bg, copy and 0 or 0.55), 7)
  local name = kit.pads[drag.from].name
  local text
  if over then
    local p, there = places[over], kit.pads[over]
    S.rect(p[1], p[2], p[1] + p[3], p[2] + p[4], S.fade(C.accent, 0.18), 7)
    S.frame(p[1], p[2], p[1] + p[3], p[2] + p[4], C.accent, 7, 2)
    if copy then text = "Copy " .. name .. " to pad " .. over .. (there.empty and "" or ", in place of " .. there.name)
    elseif there.empty then text = "Move " .. name .. " to pad " .. over
    else text = "Swap " .. name .. " and " .. there.name end
  else
    text = name
  end
  r.ImGui_SetTooltip(ctx, text .. (copy and "" or "\nCtrl: copy"))
end

local function grid(app, D, kit, x, y, w, h)
  local gap = w > 420 and 10 or 6
  local pw, ph = (w - gap * 3) / 4, (h - gap * 3) / 4
  local state = app.sequencer
  local playing = state.playing and D and D.playing and state.lane_play_steps or nil
  local pattern
  if playing then
    local seq = D.mode == "euclid" and (state.euclid_seq_cache or {})[D.guid] or D.seq
    pattern = seq and seq.pattern
  end
  local solo, any = D and Deck.solo_map(D) or {}, D and Deck.any_solo(D)
  local places = {}
  for slot = 1, Kit.PADS do
    -- Pad 1 sits bottom left, as on the hardware these sixteen come from.
    local col, line = (slot - 1) % 4, 3 - math.floor((slot - 1) / 4)
    local hot = false
    if pattern and (not any or solo[slot]) then
      local at = playing[slot]
      hot = at ~= nil and pattern[slot] ~= nil and pattern[slot][at] == 1
    end
    local px, py = math.floor(x + col * (pw + gap)), math.floor(y + line * (ph + gap))
    places[slot] = { px, py, math.floor(pw), math.floor(ph) }
    draw_pad(app, D, kit, slot, px, py, math.floor(pw), math.floor(ph), hot)
  end
  drag_pad(app, kit, places)
end

-- The left of a computer keyboard is a block of four by four, so it is the pads:
-- Z X C V at the bottom, 1 2 3 4 at the top.
local KEYS = { "Z", "X", "C", "V", "A", "S", "D", "F", "Q", "W", "E", "R", "1", "2", "3", "4" }
function M.keys(app, D)
  local ctx = app.ctx
  if r.ImGui_GetKeyMods(ctx) ~= 0 then return false end
  local used = false
  for slot, name in ipairs(KEYS) do
    local key = r["ImGui_Key_" .. name]
    if key and r.ImGui_IsKeyPressed(ctx, key(), false) then
      Kit.strike(app, D, slot)
      used = true
    elseif key and app.rs5k_manager.track_audition_slot == slot and r.ImGui_IsKeyReleased(ctx, key()) then
      Kit.release(app, slot)
    end
  end
  return used
end

-- ---------------------------------------------------------------------------
-- New sounds
-- ---------------------------------------------------------------------------

local function source_list(app, x, y, w, h, id)
  local ctx, model = app.ctx, Browser.model
  if not S.drop_list(id, x, y, w, h) then return end
  local list = model.active_collections(app.browser)
  local current = model.selected_collection(app)
  for i, col in ipairs(list) do
    if r.ImGui_MenuItem(ctx, col.name .. " ##df_" .. i, nil, col == current) then
      model.select_collection(app, col, true)
    end
  end
  if #list == 0 then r.ImGui_TextDisabled(ctx, "No sample folders yet") end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "Add a folder...##df_add") then model.add_collection(app) end
  r.ImGui_EndPopup(ctx)
end
M.source_list = source_list

local function rolled(app, changed, dry)
  if changed == 0 then
    app.dice_note = dry == 0 and "Nothing to change: the pads are empty or locked."
      or "No matching sounds in this folder. Choose another one under From."
  elseif dry > 0 then
    app.dice_note = changed .. " changed, " .. dry .. " had no match"
  else
    app.dice_note = changed == 1 and "1 pad changed" or changed .. " pads changed"
  end
  app.dice_note_at = now()
end

local function dice(app, kit, x, y, w, h)
  local C = Theme.colors
  local slot = Kit.selected(app)
  local pad = kit.pads[slot]
  local locks = 0
  for n = 1, Kit.PADS do if kit.locks[n] then locks = locks + 1 end end
  local col = Browser.model.selected_collection(app)
  local from = col and col.name or "Choose a folder"
  local cy = y

  if h >= 136 then
    S.label("cap", x, cy, 20, C.text, "New sounds")
    local note = app.dice_note and now() - (app.dice_note_at or 0) < 4 and app.dice_note
    S.right("small", x + w, cy, 20, note and C.accent or C.text_dim,
      S.fit("small", note or (locks == 0 and "no pads locked" or (locks == 1 and "1 pad locked" or locks .. " pads locked")),
        w - S.tw("cap", "New sounds") - 12))
    cy = cy + 26
  end
  if S.pill("##roll", x, cy, w, 34, locks > 0 and "Roll the unlocked pads" or "Roll all pads", "line",
      "Gives every pad that is not locked another sound of its own kind:\na kick stays a kick. Undo brings the old ones back.", "bold", "dice") then
    rolled(app, Kit.roll(app))
  end
  cy = cy + 40
  if h >= 74 then
    local side = 76
    local half = w - side * 2 - 12
    if S.pill("##roll_one", x, cy, half, 28, "Only this pad", not pad.path and "off" or nil, "Another sound for " .. pad.name, "small") then
      rolled(app, Kit.roll(app, slot))
    end
    local locked = Kit.locked(app, slot)
    if S.pill("##lock_one", x + half + 6, cy, side, 28, locked and "Locked" or "Lock", locked and "on" or nil,
        "A locked pad keeps its sound when you roll", "small") then
      Kit.lock(app, slot, not locked)
    end
    local mx, can = x + half + side + 12, Kit.can_move(app, slot)
    if S.pill("##move_one", mx, cy, side, 28, "Move", not can and "off" or nil,
        "Takes " .. pad.name .. " to another pad, or puts a copy there.\nOr drag a pad onto another one; with Ctrl it is a copy.", "small") and can then
      r.ImGui_OpenPopup(app.ctx, "##move_one_list")
    end
    if S.drop_list("##move_one", mx, cy, side, 28) then
      move_menus(app, kit, slot, "mo_")
      r.ImGui_EndPopup(app.ctx)
    end
    cy = cy + 34
  end
  if h >= 106 then
    S.label("small", x, cy, 28, C.text_dim, "From")
    local lw = S.tw("small", "From") + 10
    S.drop("##dice_from", x + lw, cy, w - lw, 28, from, "Where the new sounds come from. The same folder the browser shows.", "small")
    source_list(app, x + lw, cy, w - lw, 28, "##dice_from")
  end
end

-- ---------------------------------------------------------------------------

-- What is left of the pads when they are put away.
function M.rail(app, kit, x, y, h, away, tip)
  local C = Theme.colors
  S.card(x, y, M.RAIL, h)
  local bx, size = x + (M.RAIL - 28) / 2, 28
  if S.iconbtn("##pads_back", bx, y + 12, size, "grid", false, tip or "Show the pads", C.text_dim) then
    app[away] = false
    app.save()
  end
  if S.iconbtn("##arm", bx, y + 44, size, "speaker", kit and kit.armed,
      kit and kit.armed and "MIDI keyboard on. Click to turn off." or "Click to play the pads from a MIDI keyboard.",
      kit and kit.armed and C.accent or C.text_dim) and kit then
    Kit.arm(app, not kit.armed)
  end
end

function M.draw(app, D, kit, parent, x, y, w, h, big, away)
  S.card(x, y, w, h)
  local pad = 12
  local ix, iy, iw = x + pad, y + pad, w - pad * 2
  local head = header(app, kit, parent, ix, iy, iw, big, away)
  local gy = iy + head + 10
  local room = y + h - pad - gy

  -- The pads get what they need to stay near square, the dice what is left.
  local dice_h = 0
  if not big then
    dice_h = room >= 440 and 136 or (room >= 360 and 106 or (room >= 290 and 74 or 0))
  end
  local grid_h = room - (dice_h > 0 and dice_h + 14 or 0)
  grid_h = math.min(grid_h, big and grid_h or iw * 1.08)
  grid(app, D, kit, ix, gy, iw, grid_h)
  if dice_h > 0 then
    local dy = gy + grid_h + 14
    dice(app, kit, ix, dy, iw, math.max(dice_h, math.min(136, y + h - pad - dy)))
  end
end

return M
