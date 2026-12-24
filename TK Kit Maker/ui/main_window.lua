-- The window: the bar at the top, the page, and the transport at the foot.

local r = reaper
local Theme         = require("core.theme")
local Zoom          = require("core.zoom")
local Store         = require("core.browser_store")
local Deck          = require("core.seq.deck")
local Transport     = require("core.seq.transport")
local ExplosionView = require("ui.explosion_view")
local BuilderView   = require("ui.builder_view")
local BrowserView   = require("ui.browser_view")
local ExportDialog  = require("ui.export_dialog")
local RS5KManagerView = require("ui.rs5k_manager_view")
local SequencerView = require("ui.sequencer_view")
local TransportBar  = require("ui.transport_bar")
local S             = require("ui.studio")
local Rack          = require("core.rack")
local Drum          = require("core.drum")
local Kit           = require("ui.machine.kit")
local Pads          = require("ui.machine.pads")
local Library       = require("ui.machine.library")
local Slicer        = require("ui.machine.slicer")
local MachinePage   = require("ui.machine.page")
local PadEditor     = require("ui.machine.pad_editor")
local ConvertDialog = require("ui.machine.convert_dialog")

local M = {}

local TOP_H = 38
local TOP_BTN = 28 -- the buttons and the page tabs in it
local PAD = 14

-- What the Library's top row needs beyond the buttons and the gaps between
-- them, worked out rather than guessed at: 18 is the row's own wrap test, which
-- asks for that much more than the buttons occupy, and the page has PAD on both
-- sides. Two extra for luck, because the wrap test is a strict "<".
local MIN_W, MIN_H = 440, 480 -- the smallest window
local TOP_ROW_MARGIN = 18 + PAD * 2 + 2

local PAGES = {
  { id = "machine", label = "Machine", tip = "Pads, steps and sounds on one screen" },
  { id = "make", label = "Make kits", tip = "Have kits made from your own folders" },
  { id = "browser", label = "Library", tip = "Your sample folders and saved kits, with tags, slicing and the map" },
}

-- Read off the script's own @version header rather than kept as a constant
-- here: that header is what ReaPack installs and upgrades against, so this is
-- the one number that cannot drift out of step with what the user actually has.
local function read_version(script_path)
  local f = io.open((script_path or "") .. "TK_Kit_Maker.lua", "r")
  if not f then return nil end
  local head = f:read(2048) or ""
  f:close()
  return head:match("@version%s+([%w%.%-]+)")
end

local function save(app)
  local b = app.browser
  if not b then return end
  b.view = app.view
  b.seq_mode = app.seq_mode
  b.strip_hidden = app.strip_hidden == true
  b.big_pads = app.big_pads == true
  b.library_pads_hidden = app.library_pads_hidden == true
  b.machine_pads_hidden = app.machine_pads_hidden == true
  b.steps_hidden = app.steps_hidden == true
  b.bars_shown = app.bars_shown or "fit"
  b.on_top = app.on_top == true
  b.ui_scale = app.ui_scale
  b.kit_sampler = Rack.sampler
  b.small_tracks = Rack.small
  b.hide_tracks = Rack.hidden
  b.pad_auto_name = app.pad_auto_name == true
  b.match_level = app.match_level ~= false
  Store.save(b)
end

function M.init(app)
  app.version = read_version(app.script_path)
  local loaded = Store.load()
  app.view = loaded.view or "machine"
  app.make_view = app.view == "builder" and "builder" or "explosion"
  app.seq_mode = loaded.seq_mode or "step"
  app.strip_hidden = loaded.strip_hidden == true
  app.big_pads = loaded.big_pads == true
  app.library_pads_hidden = loaded.library_pads_hidden == true
  app.machine_pads_hidden = loaded.machine_pads_hidden == true
  app.steps_hidden = loaded.steps_hidden == true
  app.bars_shown = loaded.bars_shown or "fit"
  app.on_top = loaded.on_top == true
  app.ui_scale = loaded.ui_scale or 100
  Zoom.set(app.ui_scale)
  app.ui_scale = Zoom.percent
  Rack.sampler = loaded.kit_sampler or "engine"
  Rack.small = loaded.small_tracks == true
  Rack.hidden = loaded.hide_tracks == true
  app.pad_auto_name = loaded.pad_auto_name == true
  app.match_level = loaded.match_level ~= false
  app.song_open = false
  app.save = function() save(app) end
  app.set_view = function(view)
    if app.view == view then return end
    app.view = view
    save(app)
  end
  app.set_mode = function(mode)
    if app.seq_mode == mode then return end
    app.seq_mode = mode
    save(app)
  end
  ExplosionView.init(app)
  BuilderView.init(app)
  BrowserView.init(app)
  ExportDialog.init(app)
  RS5KManagerView.init(app)
  SequencerView.init(app)
end

-- ---------------------------------------------------------------------------
-- The top bar
-- ---------------------------------------------------------------------------

local function file_exists(path)
  local f = io.open(path, "r")
  if not f then return false end
  f:close()
  return true
end

-- The screen REAPER is on: its place and size, or nothing.
local function screen_of(ctx)
  if not (r.ImGui_GetMainViewport and r.ImGui_Viewport_GetWorkSize and r.ImGui_Viewport_GetWorkPos) then return end
  local screen = r.ImGui_GetMainViewport(ctx)
  local x, y = r.ImGui_Viewport_GetWorkPos(screen)
  local w, h = r.ImGui_Viewport_GetWorkSize(screen)
  if (tonumber(w) or 0) <= 0 or (tonumber(h) or 0) <= 0 then return end
  return x, y, w, h
end

-- A size at which the smallest window is still higher than the screen would
-- put half of it out of reach, this very choice included.
local function scale_fits(app, percent)
  local _, _, w, h = screen_of(app.ctx)
  if percent <= 100 or not w then return true end
  local k = percent / Zoom.percent
  return MIN_W * k <= w and MIN_H * k <= h
end

local function settings_popup(app)
  local ctx = app.ctx
  if not r.ImGui_BeginPopup(ctx, "##settings") then return end
  Theme.label(ctx, "Colours")
  Theme.theme_combo(ctx, 190)
  if Zoom.can() then
    Theme.label(ctx, "Size of text and buttons")
    r.ImGui_SetNextItemWidth(ctx, 190)
    if r.ImGui_BeginCombo(ctx, "##set_scale", app.ui_scale .. "%") then
      for _, p in ipairs(Zoom.STEPS) do
        if (p == app.ui_scale or scale_fits(app, p)) and r.ImGui_Selectable(ctx, p .. "%##scale_" .. p, p == app.ui_scale) then
          app.ui_scale = p
          save(app)
        end
      end
      r.ImGui_EndCombo(ctx)
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Makes everything in Kit Maker bigger or smaller. The window grows along,\nas far as the screen has room.")
    end
  end
  r.ImGui_Separator(ctx)
  local changed, on = r.ImGui_Checkbox(ctx, "Auto name on the pads##set_pad_names", app.pad_auto_name == true)
  if changed then
    app.pad_auto_name = on
    save(app)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Calls a pad after what is on it, as Kick, Snare or Hihat(c), instead of after its sample.\nThe lanes have a button of their own, next to the bars.")
  end
  changed, on = r.ImGui_Checkbox(ctx, "Keep a pad as loud with another sample##set_level", app.match_level ~= false)
  if changed then
    app.match_level = on
    save(app)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Sets the volume of a pad so that a new sample sounds about as loud as the one it had,\nwhen you load one, try one or roll. The knob shows what it became, and is yours to turn.")
  end
  changed, on = r.ImGui_Checkbox(ctx, "Small tracks for the pads##set_small", Rack.small)
  if changed then
    Rack.small = on
    r.Undo_BeginBlock()
    for _, host in ipairs(Kit.kits(app)) do Rack.size_tracks(host) end
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock("TK Kit Maker: Height of the pad tracks", -1)
    save(app)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Makes the tracks of the pads low in REAPER, in the kits of this project and in new ones,\nso that a kit takes little room. The track with the drum engine keeps its height.")
  end
  changed, on = r.ImGui_Checkbox(ctx, "Hide the tracks of the pads##set_hide", Rack.hidden)
  if changed then
    Rack.hidden = on
    r.Undo_BeginBlock()
    for _, host in ipairs(Kit.kits(app)) do Rack.show_tracks(host) end
    r.TrackList_AdjustWindows(false)
    r.UpdateArrange()
    r.Undo_EndBlock(on and "TK Kit Maker: Hide the pad tracks" or "TK Kit Maker: Show the pad tracks", -1)
    save(app)
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Takes the tracks of the pads out of REAPER's track list and mixer, in the kits of this\nproject and in new ones. They go on playing, and FX on a pad opens its effects.\nKits that play through RS5k keep theirs: the notes are on those tracks.")
  end
  r.ImGui_Separator(ctx)
  Theme.label(ctx, "New kits play through")
  for _, c in ipairs({
    { "engine", "Drum engine", "Kit Maker's own sampler: choke groups, filter, drive and reverse on every pad,\nand steps with values of their own. Needs REAPER 7." },
    { "rs5k", "RS5k", "REAPER's own sampler, one for every pad, as in earlier versions." },
  }) do
    if r.ImGui_MenuItem(ctx, c[2] .. "##set_sampler_" .. c[1], nil, Rack.sampler == c[1]) then
      Rack.sampler = c[1]
      save(app)
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, c[3]) end
  end
  r.ImGui_Separator(ctx)

  local shell = r.CF_ShellExecute
  local manual = (app.script_path or "") .. "USER_GUIDE.pdf"
  if not file_exists(manual) then manual = (app.script_path or "") .. "USER_GUIDE.md" end
  r.ImGui_BeginDisabled(ctx, not shell or not file_exists(manual))
  if r.ImGui_MenuItem(ctx, "Open the manual##set_manual") then shell(manual) end
  r.ImGui_EndDisabled(ctx)
  r.ImGui_BeginDisabled(ctx, not shell)
  if r.ImGui_MenuItem(ctx, "Show the script folder##set_script") then shell(app.script_path) end
  -- Not the same folder: the script is installed under Scripts, while anything
  -- Kit Maker writes lives beside REAPER's own data.
  local data_dir = r.GetResourcePath() .. "/TK_Kit_Maker"
  if r.ImGui_MenuItem(ctx, "Show the presets folder##set_data") then
    r.RecursiveCreateDirectory(data_dir, 0)
    shell(data_dir)
  end
  r.ImGui_EndDisabled(ctx)
  if app.version then
    r.ImGui_Separator(ctx)
    r.ImGui_TextDisabled(ctx, "TK Kit Maker " .. app.version .. ", by TK & Flurmechanik")
  end
  r.ImGui_EndPopup(ctx)
end

-- Only asked for here, and done before the next frame is drawn: going back can
-- take away the tracks of the very kit that is being drawn.
local function undo(app, forward) app.undo_asked = forward and "redo" or "undo" end

local function undo_now(app)
  local forward = app.undo_asked == "redo"
  if not app.undo_asked then return end
  app.undo_asked = nil
  -- A sample that is being tried has no point yet. Going back means that one.
  if Kit.trial(app) then
    if not forward then Kit.put_back(app) end
    return
  end
  if forward then r.Undo_DoRedo2(0) else r.Undo_DoUndo2(0) end
  Kit.touch(app)
end

local function top_bar(app, x, y, w)
  local ctx, C = app.ctx, Theme.colors
  S.rect(x, y, x + w, y + TOP_H, C.bar, 8, r.ImGui_DrawFlags_RoundCornersTop())
  S.line(x, y + TOP_H - 0.5, x + w, y + TOP_H - 0.5, C.border, 1)

  local items, seg_w = {}, 4
  for i, p in ipairs(PAGES) do
    items[i] = { label = p.label, tip = p.tip }
    seg_w = seg_w + math.ceil(S.tw("bold", p.label) + 24)
  end
  local btn, by = TOP_BTN, y + (TOP_H - TOP_BTN) / 2
  local right = x + w - PAD
  local left = x + PAD

  -- The name gives way first when the window gets narrow, then undo and redo.
  local name_w = S.tw("logo", "TK") + 5 + S.tw("logo", "KIT MAKER")
  local room = w - PAD * 2 - seg_w - btn * 3 - 24
  if room >= name_w then
    S.text("logo", left, S.mid("logo", y, TOP_H), C.danger, "TK")
    S.text("logo", left + S.tw("logo", "TK") + 5, S.mid("logo", y, TOP_H), C.bright, "KIT MAKER")
    left = left + name_w + 10
    room = room - name_w - 10
    local by_w = S.tw("tiny", "by TK & Flurmechanik")
    if room >= by_w + btn * 2 + 120 then
      S.text("tiny", left, S.on_base("tiny", S.mid("logo", y, TOP_H) + S.line_h("logo") * 0.833), C.text_faint, "by TK & Flurmechanik")
      left = left + by_w + 12
      room = room - by_w - 12
    end
  end
  if room >= btn * 2 then
    local can_undo, can_redo = r.Undo_CanUndo2(0), r.Undo_CanRedo2(0)
    if Kit.trial(app) then can_undo, can_redo = "the sample you are trying", nil end
    if S.iconbtn("##undo", left, by, btn, "undo", false, can_undo and "Undo: " .. can_undo or "Nothing to undo",
        not can_undo and C.text_faint or nil) and can_undo then undo(app, false) end
    if S.iconbtn("##redo", left + btn, by, btn, "redo", false, can_redo and "Redo: " .. can_redo or "Nothing to redo",
        not can_redo and C.text_faint or nil) and can_redo then undo(app, true) end
    left = left + btn * 2 + 10
  end

  local tools = right - btn * 3
  local at = app.view == "machine" and 1 or (app.view == "browser" and 3 or 2)
  local sx = math.floor(S.clamp(x + (w - seg_w) / 2, left, math.max(left, tools - seg_w - 10)))
  local picked = S.seg("##page", sx, by, btn, items, at)
  if picked then
    local id = PAGES[picked].id
    app.set_view(id == "make" and app.make_view or id)
  end

  if S.iconbtn("##on_top", tools, by, btn, "pin", app.on_top, app.on_top and "Stays on top of other windows" or "Keep this window on top") then
    app.on_top = not app.on_top
    save(app)
  end
  if S.iconbtn("##settings_btn", tools + btn, by, btn, "sliders", false, "Settings, manual and folders") then
    r.ImGui_OpenPopup(ctx, "##settings")
  end
  if S.iconbtn("##close", tools + btn * 2, by, btn, "close", false, "Close") then app.request_close = true end
  settings_popup(app)
end

-- ---------------------------------------------------------------------------
-- The pages
-- ---------------------------------------------------------------------------

local function body(app, D, kit, parent, x, y, w, h)
  local ctx = app.ctx
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0x00000000)
  local flags = r.ImGui_WindowFlags_NoMove() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  local making = app.view == "explosion" or app.view == "builder"

  if making then
    app.make_view = app.view
    S.use(ctx)
    local picked = S.seg("##make", x, y, 30, {
      { label = "Explosion", tip = "Choose a folder and be surprised by the kits" },
      { label = "Builder", tip = "Say what goes on each pad, and be surprised by the sound" },
    }, app.view == "builder" and 2 or 1)
    local top = app.view == "builder" and BuilderView.header(app, x, y, w) or 42
    if picked then app.set_view(picked == 2 and "builder" or "explosion") end
    y, h = y + top, h - top
    r.ImGui_SetCursorScreenPos(ctx, x, y)
  end

  local slicer
  if app.view == "browser" then
    x, w = Library.pads(app, D and D.parent == parent and D or nil, kit, parent, x, y, w, h)
    local rest, at = Slicer.split(app, w, h)
    if at then slicer, h = { y + at, h - at }, rest end
    r.ImGui_SetCursorScreenPos(ctx, x, y)
  end
  if h > 0 then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
    local open = r.ImGui_BeginChild(ctx, "##tk_body", w, h, 0, flags)
    r.ImGui_PopStyleVar(ctx)
    if open then
      S.use(ctx)
      if app.view == "machine" then
        MachinePage.draw(app, D, kit, parent, x, y, w, h)
        S.finish(x, y, 1, 1)
      elseif app.view == "explosion" then
        ExplosionView.draw(app, x, y, w, h)
      elseif app.view == "builder" then
        BuilderView.draw(app, x, y, w, h)
      else
        BrowserView.draw(app)
        MachinePage.drop_nowhere(app)
      end
      r.ImGui_EndChild(ctx)
    end
  end
  r.ImGui_PopStyleColor(ctx)
  S.use(ctx)
  if slicer then Slicer.draw(app, kit, x, slicer[1], w, slicer[2], h <= 0) end
end

local function ctrl(ctx)
  return r.ImGui_GetKeyMods and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0
end

local function keys(app, D, popup_was_open)
  local ctx = app.ctx
  if not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) then return end
  if popup_was_open or r.ImGui_IsAnyItemActive(ctx) then return end
  local enter = r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false)
  if Kit.trial_keys(app, enter, r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false)) then return end
  if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) and not app.escape_used then
    app.request_close = true
  elseif D and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Space(), false) then
    TransportBar.toggle(app, D)
  elseif D and app.view == "machine" and Pads.keys(app, D) then
    return
  elseif ctrl(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Z()) then
    undo(app, (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift()) ~= 0)
  elseif ctrl(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Y()) then
    undo(app, true)
  end
end

-- The action "TK Kit Maker: Play/stop the beat" leaves a word here, so that it
-- also works while another window has the keyboard.
local SECTION = "TK_Kit_Maker"
local function listen_to_action(app, owner)
  local now = r.time_precise()
  if not app.alive_at or now - app.alive_at > 0.5 then
    app.alive_at = now
    r.SetExtState(SECTION, "alive", tostring(now), false)
  end
  if r.GetExtState(SECTION, "command") == "" then return end
  r.DeleteExtState(SECTION, "command", false)
  if owner then
    TransportBar.toggle(app, Deck.open(app.sequencer, owner))
  else
    r.Main_OnCommand(40044, 0) -- Transport: Play/stop
  end
end

local function any_popup(ctx)
  local flags = r.ImGui_PopupFlags_AnyPopupId() | r.ImGui_PopupFlags_AnyPopupLevel()
  return r.ImGui_IsPopupOpen(ctx, "", flags)
end

local function place_window(app)
  local ctx = app.ctx
  r.ImGui_SetNextWindowSize(ctx, 1280, 900, r.ImGui_Cond_FirstUseEver())
  if app.regrow then
    local want = app.regrow
    app.regrow = nil
    local w, h, x, y = want.w, want.h, want.x * want.from / Zoom.percent, want.y * want.from / Zoom.percent
    -- Held back by the screen last time, and not touched since: back to what it was.
    local held = app.held
    if held and math.abs(w - held.w) < 3 and math.abs(h - held.h) < 3 then w, h = held.full_w, held.full_h end
    app.held = nil
    local sx, sy, sw, sh = screen_of(ctx)
    -- Another screen has a size we do not know, so there it only grows.
    if sx and x >= sx - 40 and x < sx + sw and y >= sy - 40 and y < sy + sh then
      local full_w, full_h = w, h
      w, h = math.min(w, sw), math.min(h, sh)
      if w < full_w or h < full_h then app.held = { w = w, h = h, full_w = full_w, full_h = full_h } end
      r.ImGui_SetNextWindowPos(ctx, S.clamp(x, sx, sx + sw - w), S.clamp(y, sy, sy + sh - h))
    end
    r.ImGui_SetNextWindowSize(ctx, w, h)
  end
  -- The size that was remembered was the size of another window. Once, it makes
  -- room for this one; after that it is yours again.
  if not app.sized then
    app.sized = true
    if r.GetExtState("TK_Kit_Maker", "window") ~= "2" then
      r.SetExtState("TK_Kit_Maker", "window", "2", true)
      local sw, sh = 1280, 900
      if r.ImGui_GetMainViewport and r.ImGui_Viewport_GetWorkSize then
        local vw, vh = r.ImGui_Viewport_GetWorkSize(r.ImGui_GetMainViewport(ctx))
        if (tonumber(vw) or 0) > 0 then sw, sh = math.min(sw, vw - 40), math.min(sh, vh - 40) end
      end
      r.ImGui_SetNextWindowSize(ctx, sw, sh)
    end
  end
  -- The Library's top row can want more than the rest, and how much depends on
  -- the words in it, so it measures itself as it draws and the floor follows.
  local min_w = MIN_W
  local row_w = app.view == "browser" and tonumber(app.browser.top_row_w)
  if row_w then min_w = math.max(min_w, row_w + TOP_ROW_MARGIN) end
  r.ImGui_SetNextWindowSizeConstraints(ctx, min_w, MIN_H, 100000, 100000)
end

function M.frame(app)
  local ctx = app.ctx
  if app.ui_scale ~= Zoom.percent then
    local from = Zoom.percent
    Zoom.set(app.ui_scale)
    app.ui_scale = Zoom.percent
    S.forget()
    local at = app.window_at
    if at then app.regrow = { x = at.x, y = at.y, w = at.w, h = at.h, from = from } end
  end
  Theme.init(ctx, app.script_path)
  place_window(app)
  app.escape_used = false

  undo_now(app)
  BrowserView.tick(app)
  local state = app.sequencer
  local shown = Kit.host(app)
  local kit, parent = Kit.open(app)
  Transport.switch_mode(state, app.seq_mode)
  -- On the Machine page the beat belongs to the kit you see. Elsewhere it goes
  -- on with the kit it was started on, whatever gets selected meanwhile.
  local owner = app.view == "machine" and shown or Deck.host(state, shown)
  if state.playing and not owner then SequencerView.ensure_stopped(app) end
  listen_to_action(app, owner)

  local theme_stack = Theme.push(ctx)
  local flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar()
    | r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_NoCollapse()
  if app.on_top and r.ImGui_WindowFlags_TopMost then flags = flags | r.ImGui_WindowFlags_TopMost() end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  local visible, open = r.ImGui_Begin(ctx, app.script_name, true, flags)
  r.ImGui_PopStyleVar(ctx)

  local drawn = false
  if visible then
    local pushed = Theme.push_body(ctx)
    local popup_was_open = app.popup_was_open
    S.use(ctx)
    Deck.keep_history(state, owner, r.ImGui_IsMouseDown(ctx, 0))
    local D = owner and Deck.open(state, owner) or nil
    Kit.listen(app, D)

    -- Before the page, so the pads see a sample being let go in the same frame,
    -- and what is left of it goes to the tracks.
    BrowserView.update_drag_drop(app)
    Pads.take_external(app)

    local x, y = r.ImGui_GetWindowPos(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    S.window(y, h)
    local docked = r.ImGui_IsWindowDocked and r.ImGui_IsWindowDocked(ctx)
    app.window_at = not docked and { x = x, y = y, w = w, h = h } or nil
    top_bar(app, x, y, w)
    if app.view ~= app.last_view then
      if app.last_view then BrowserView.ensure_stopped(app) end
      app.last_view = app.view
    end
    drawn = app.view == "machine" and D ~= nil
    if drawn then state.page_open = true end
    body(app, D, kit, parent, x + PAD, y + TOP_H + PAD, w - PAD * 2, h - TOP_H - TransportBar.HEIGHT - PAD * 2 + 2)
    TransportBar.draw(app, D, x, y + h - TransportBar.HEIGHT, w)
    -- The bar is drawn over ImGui's own corner, so this shows where to pull.
    if not docked then
      for i = 1, 3 do
        local d = 3 + i * 4
        S.line(x + w - d, y + h - 4, x + w - 4, y + h - d, Theme.colors.text_dim, 1.5)
      end
    end
    S.finish(x, y, 1, 1)

    RS5KManagerView.model.draw_rename_popup(app, parent, kit and kit.rows or {})
    if (app.view == "machine" or app.view == "browser") and not popup_was_open then Pads.look_for_missing(app, parent) end
    RS5KManagerView.model.draw_relink_modal(app)
    ConvertDialog.draw(app)
    keys(app, D, popup_was_open)
    app.popup_was_open = any_popup(ctx)
    Theme.pop_font(ctx, pushed)
    r.ImGui_End(ctx)
  end

  -- Also when the window itself is not being drawn, such as behind another tab
  -- in a docker.
  if not drawn then SequencerView.tick(app) end
  Drum.tick()
  Kit.tick(app)
  PadEditor.tick(ctx)

  BrowserView.commit_track_drop(app)
  Theme.pop(ctx, theme_stack)

  -- (a tab in a docker has a close button of its own)
  if app.request_close or open == false then
    app.sequencer.recording = nil
    Kit.disarm(app)
    Kit.keep(app)
    BrowserView.ensure_stopped(app)
    SequencerView.ensure_stopped(app)
    open = false
  end
  if open == false then r.DeleteExtState(SECTION, "alive", false) end
  return open
end

-- However the script ends, a beat does not go on without a window to stop it.
function M.ended(app)
  if app.sequencer and app.sequencer.playing then SequencerView.ensure_stopped(app) end
end

return M
