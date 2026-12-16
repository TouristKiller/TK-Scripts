-- The Machine page: pads, steps, browser and the selected pad, on one screen.
--
-- Wide, everything stands side by side. Narrower, the browser gives way first
-- and then the pads, each a button away -- nothing is squeezed until it cannot
-- be used.

local r = reaper
local Theme = require("core.theme")
local Manager = require("ui.rs5k_manager_view")
local Browser = require("ui.browser_view")
local Deck = require("core.seq.deck")
local Transport = require("core.seq.transport")
local EuclidPage = require("ui.seq.euclid_page")
local S = require("ui.studio")
local Kit = require("ui.machine.kit")
local Pads = require("ui.machine.pads")
local Lanes = require("ui.machine.lanes")
local Strip = require("ui.machine.strip")
local PadEditor = require("ui.machine.pad_editor")

local M = {}

local GAP = 12
local PADS_W = 312

local function empty(app, x, y, w, h)
  local C = Theme.colors
  local bw = math.min(480, w)
  local bx, by = math.floor(x + (w - bw) / 2), math.floor(y + math.max(0, h * 0.3 - 40))
  S.label("h1", bx, by, 34, C.bright, "No kit in this project yet", bw)
  local used = S.paragraph("body", bx, by + 42, bw, C.text_dim,
    "A kit is a track with sixteen pads under it. Start with empty pads and drag your own samples onto them, or have Kit Maker fill them from a folder you choose.")
  local py = by + 42 + used + 18
  if S.pill("##first_kit", bx, py, 150, 36, "New empty kit", "fill") then
    Manager.model.create_empty_rack(app, true)
    Kit.touch(app)
  end
  if S.pill("##first_make", bx + 160, py, 190, 36, "Fill one from a folder") then app.set_view("explosion") end
end

-- Euclid keeps the page it had. It draws with ImGui's own layout, so it gets a
-- window of its own to do that in.
local function euclid(app, x, y, w, h)
  local ctx = app.ctx
  S.card(x, y, w, h)
  local picked = S.seg("##deck_mode", x + 12, y + 12, 30, { { label = "Steps" }, { label = "Euclid" } }, 2)
  if app.steps_can_hide and S.iconbtn("##steps_away", x + w - 42, y + 12, 30, "steps", false, "Put the rings away. The beat goes on.") then
    app.steps_hidden = true
    app.save()
  end
  r.ImGui_SetCursorScreenPos(ctx, x + 12, y + 50)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0)
  local flags = r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  local open = r.ImGui_BeginChild(ctx, "##euclid_page", w - 24, h - 62, 0, flags)
  r.ImGui_PopStyleColor(ctx)
  r.ImGui_PopStyleVar(ctx)
  if open then
    EuclidPage.draw_euclid(app)
    r.ImGui_EndChild(ctx)
  end
  S.use(ctx)
  return picked == 1
end

-- Let go over this window but not on a pad: that is changing your mind, not a
-- request to load the sample on whatever track happens to be selected.
function M.drop_nowhere(app)
  local state = app.browser
  if not state.drag_sample_path or not state.drag_release_seen or state.drag_native_mode then return end
  local ctx = app.ctx
  local mx, my = Manager.model.global_mouse_pos(ctx)
  local wx, wy = r.ImGui_GetWindowPos(ctx)
  local ww, wh = r.ImGui_GetWindowSize(ctx)
  if Manager.model.point_in_rect(mx, my, wx, wy, wx + ww, wy + wh) then
    state.drag_sample_path, state.drag_release_seen = nil, false
    state.drag_track_target = nil
  end
end

-- What is left of the steps when they are put away.
local function steps_rail(app, x, y, h)
  local C = Theme.colors
  S.card(x, y, Pads.RAIL, h)
  if S.iconbtn("##steps_back", x + (Pads.RAIL - 28) / 2, y + 12, 28, "steps", false, "Show the steps", C.text_dim) then
    app.steps_hidden = false
    app.save()
  end
end

-- Without the steps: the pads and the samples share the room. Two of them fit
-- where the three would not, so this works in a small window too.
local LEAST_WITHOUT = 620
local function without_steps(app, D, kit, parent, x, y, w, h)
  local away, no_strip = app.machine_pads_hidden == true, app.strip_hidden == true
  local rail = Pads.RAIL
  local room = w - (rail + GAP) - (away and rail + GAP or 0) - (no_strip and rail + GAP or 0)
  local pw = away and 0 or (no_strip and room or math.floor(S.clamp((room - GAP) * 0.6, 300, 760)))
  local cx = x
  app.pads_in_view = not away
  if away then
    Pads.rail(app, kit, cx, y, h, Pads.MACHINE)
    cx = cx + rail + GAP
  else
    -- (putting these away as well would leave nothing)
    Pads.draw(app, D, kit, parent, cx, y, pw, h, false, not no_strip and Pads.MACHINE or nil)
    cx = cx + pw + GAP
  end
  steps_rail(app, cx, y, h)
  cx = cx + rail + GAP
  if no_strip then
    Strip.rail(app, x + w - rail, y, rail, h)
  else
    Strip.draw(app, kit, cx, y, x + w - cx, h, not away)
  end
end

function M.draw(app, D, kit, parent, x, y, w, h)
  if not D then return empty(app, x, y, w, h) end
  Pads.new_frame()

  local other
  if app.big_pads then
    if D.mode == "euclid" then Transport.tick(app.sequencer) else Deck.run(D) end
    Pads.draw(app, D, kit, parent, x, y, w, h, true)
    M.drop_nowhere(app)
    return
  end

  app.steps_can_hide = w >= LEAST_WITHOUT and not (app.machine_pads_hidden and app.strip_hidden)
  if app.steps_hidden and app.steps_can_hide then
    local edit_h = h >= 612 and PadEditor.HEIGHT or 0
    local top_h = h - (edit_h > 0 and edit_h + GAP or 0)
    without_steps(app, D, kit, parent, x, y, w, top_h)
    if D.mode == "step" then Deck.run(D) else Transport.tick(app.sequencer) end
    if edit_h > 0 then PadEditor.draw(app, D, kit, x, y + top_h + GAP, w, edit_h) end
    M.drop_nowhere(app)
    return
  end

  -- Two columns fewer than there is room for means a switch above them.
  local away = app.machine_pads_hidden == true and w >= 720
  local columns = w + (away and PADS_W - Pads.RAIL or 0) >= 1040 and 3 or (w >= 720 and 2 or 1)
  local tab = app.machine_tab or 2
  if columns < 3 then
    local items = columns == 2 and { { label = "Steps" }, { label = "Browser" } }
      or { { label = "Pads" }, { label = "Steps" }, { label = "Browser" } }
    local shift = columns == 2 and 1 or 0
    local at = math.max(1, tab - shift)
    local picked = S.seg("##machine_tab", x, y, 30, items, at)
    if picked then tab = picked + shift end
    if columns == 2 and tab < 2 then tab = 2 end
    app.machine_tab = tab
    y, h = y + 30 + 8, h - 38
  end

  local edit_h = h >= 612 and PadEditor.HEIGHT or 0
  local top_h = h - (edit_h > 0 and edit_h + GAP or 0)
  local show_pads = columns >= 2 or tab == 1
  local show_steps = columns == 3 or tab ~= 3 and (columns == 2 or tab == 2)
  local show_strip = columns == 3 or tab == 3

  app.pads_in_view = show_pads and not away
  local cx, cw = x, w
  if show_pads then
    local pw = columns == 1 and w or (away and Pads.RAIL or PADS_W)
    if away then
      Pads.rail(app, kit, x, y, top_h, Pads.MACHINE)
    else
      Pads.draw(app, D, kit, parent, x, y, pw, top_h, false, columns > 1 and Pads.MACHINE or nil)
    end
    cx, cw = x + pw + GAP, w - pw - GAP
  end
  if show_strip and columns == 3 then
    local sw = app.strip_hidden and Strip.RAIL or Strip.WIDTH
    cw = cw - sw - GAP
    if app.strip_hidden then
      Strip.rail(app, x + w - sw, y, sw, top_h)
    else
      Strip.draw(app, kit, x + w - sw, y, sw, top_h, true)
    end
  elseif show_strip then
    Strip.draw(app, kit, cx, y, cw, top_h, false)
  end

  if D.mode == "step" then Deck.run(D) end
  if show_steps then
    if D.mode == "euclid" then
      if euclid(app, cx, y, cw, top_h) then other = "step" end
    elseif Lanes.draw(app, D, kit, cx, y, cw, top_h) then
      other = "euclid"
    end
  elseif D.mode == "euclid" then
    Transport.tick(app.sequencer)
  end
  if edit_h > 0 then PadEditor.draw(app, D, kit, x, y + top_h + GAP, w, edit_h) end
  if other then app.set_mode(other) end
  M.drop_nowhere(app)
end

return M
