-- Buttons, knobs and dice the two sequencer pages share.

local r = reaper
local Theme = require("core.theme")
local Scales = require("core.scales")
local Const = require("core.seq.const")
local Util = require("core.seq.util")
local LaneOptions = require("core.seq.lane_options")
local Euclid = require("core.seq.euclid")

local M = {}

local GRID_SLOTS = Const.GRID_SLOTS
local blend_rgb = Util.blend_rgb
local clamp = Util.clamp
local pack_rgb = Util.pack_rgb
local euclid_pitch_rand_range = LaneOptions.euclid_pitch_rand_range
local normalize_lane_direction = LaneOptions.normalize_lane_direction
local pitch_rand_level_of = LaneOptions.pitch_rand_level_of
local pitch_rand_new_seed = LaneOptions.pitch_rand_new_seed
local pitch_rand_summary = LaneOptions.pitch_rand_summary
local pitch_rand_wake = LaneOptions.pitch_rand_wake
local euclid_pitch_bias_label = Euclid.euclid_pitch_bias_label

-- Range / scale / bias controls, shared by the Euclid dice popup and the step
-- sequencer dice popup.
local function pitch_rand_draw_options(ctx, id, cfg, level)
  local changed = false
  local range = euclid_pitch_rand_range(level)
  local down = clamp(math.floor(tonumber(cfg.pitch_rand_down) or range), 0, 24)
  local up = clamp(math.floor(tonumber(cfg.pitch_rand_up) or range), 0, 24)
  local scale_id = Scales.normalize(cfg.pitch_scale)
  local bias_amt = clamp(tonumber(cfg.pitch_bias) or 0, -1, 1)
  local bias_focus = clamp(tonumber(cfg.pitch_bias_focus) or 0, 0, 1)

  r.ImGui_Separator(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Range (semitones)")
  r.ImGui_SetNextItemWidth(ctx, 170)
  local cd, nd = r.ImGui_SliderInt(ctx, "Down##" .. id, down, 0, 24, "-%d st")
  if cd then
    cfg.pitch_rand_down = clamp(math.floor(nd), 0, 24)
    if cfg.pitch_rand_down > 0 then pitch_rand_wake(cfg) end
    changed = true
  end
  r.ImGui_SetNextItemWidth(ctx, 170)
  local cu, nu = r.ImGui_SliderInt(ctx, "Up##" .. id, up, 0, 24, "+%d st")
  if cu then
    cfg.pitch_rand_up = clamp(math.floor(nu), 0, 24)
    if cfg.pitch_rand_up > 0 then pitch_rand_wake(cfg) end
    changed = true
  end

  r.ImGui_SetNextItemWidth(ctx, 170)
  if r.ImGui_BeginCombo(ctx, "Scale##" .. id, Scales.label(scale_id)) then
    for _, sc in ipairs(Scales.list) do
      if r.ImGui_Selectable(ctx, sc.label .. "##" .. id .. sc.id, sc.id == scale_id) then
        cfg.pitch_scale = sc.id
        changed = true
      end
    end
    r.ImGui_EndCombo(ctx)
  end

  r.ImGui_Separator(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Bias")
  r.ImGui_SetNextItemWidth(ctx, 170)
  local cb, nb = r.ImGui_SliderDouble(ctx, "Aim##" .. id, bias_amt, -1, 1, euclid_pitch_bias_label(bias_amt))
  if cb then
    cfg.pitch_bias = clamp(nb, -1, 1)
    changed = true
  end
  r.ImGui_SetNextItemWidth(ctx, 170)
  local cf, nf = r.ImGui_SliderInt(ctx, "Strength##" .. id, math.floor((bias_focus * 100) + 0.5), 0, 100, "%d%%")
  if cf then
    cfg.pitch_bias_focus = clamp(nf / 100, 0, 1)
    changed = true
  end
  if bias_focus <= 0 and r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "At 0 percent every allowed note is equally likely.")
  end
  return changed
end

local function pitch_rand_draw_dice(ctx, id, size, cfg)
  local level = pitch_rand_level_of(cfg)
  local seed = math.max(0, math.floor(tonumber(cfg.pitch_rand_seed) or 0))
  local changed = false

  r.ImGui_InvisibleButton(ctx, "##" .. id, size, size)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  local popup_id = "##" .. id .. "_menu"
  if r.ImGui_IsItemClicked(ctx, 1) then
    r.ImGui_OpenPopup(ctx, popup_id)
  end
  if r.ImGui_IsItemClicked(ctx, 0) then
    pitch_rand_new_seed(cfg)
    if level <= 0 then
      cfg.pitch_rand_level = 2
      level = 2
    end
    changed = true
  end

  local bx, by = r.ImGui_GetItemRectMin(ctx)
  local b2x, b2y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local bg = Theme.colors.frame_bg
  local border = Theme.colors.border
  if level > 0 then
    bg = blend_rgb(Theme.colors.frame_bg, Theme.colors.accent, 0.24)
    border = blend_rgb(Theme.colors.border, Theme.colors.accent, 0.42)
  end
  if held then
    bg = blend_rgb(bg, Theme.colors.accent_hover, 0.28)
  elseif hovered then
    bg = blend_rgb(bg, Theme.colors.frame_hover, 0.45)
  end
  r.ImGui_DrawList_AddRectFilled(dl, bx, by, b2x, b2y, bg, 5)
  r.ImGui_DrawList_AddRect(dl, bx, by, b2x, b2y, border, 5, 0, 1)

  local box = b2x - bx
  local face = ((math.abs(seed) % 6) + 1)
  local pip_col = level > 0 and Theme.colors.accent or Theme.colors.text_dim
  local px1, px2, px3 = bx + box * 0.28, bx + box * 0.50, bx + box * 0.72
  local py1, py2, py3 = by + box * 0.28, by + box * 0.50, by + box * 0.72
  local pr = math.max(1.5, box * 0.09)
  local function pip(x, y) r.ImGui_DrawList_AddCircleFilled(dl, x, y, pr, pip_col, 12) end
  if face == 1 or face == 3 or face == 5 then pip(px2, py2) end
  if face >= 2 then pip(px1, py1); pip(px3, py3) end
  if face >= 4 then pip(px3, py1); pip(px1, py3) end
  if face == 6 then pip(px1, py2); pip(px3, py2) end

  if hovered then
    r.ImGui_SetTooltip(ctx, "Random pitch: " .. pitch_rand_summary(cfg) ..
      "\nLeft click: reroll\nRight click: range, scale and bias")
  end

  if r.ImGui_BeginPopup(ctx, popup_id) then
    if r.ImGui_Selectable(ctx, "Off (no random)##" .. id, level == 0) then
      cfg.pitch_rand_level = 0
      changed = true
    end
    if r.ImGui_Selectable(ctx, "Light (+/-2 st)##" .. id, level == 1) then
      cfg.pitch_rand_level = 1
      cfg.pitch_rand_down = euclid_pitch_rand_range(1)
      cfg.pitch_rand_up = cfg.pitch_rand_down
      if (tonumber(cfg.pitch_rand_seed) or 0) <= 0 then pitch_rand_new_seed(cfg) end
      changed = true
    end
    if r.ImGui_Selectable(ctx, "Medium (+/-6 st)##" .. id, level == 2) then
      cfg.pitch_rand_level = 2
      cfg.pitch_rand_down = euclid_pitch_rand_range(2)
      cfg.pitch_rand_up = cfg.pitch_rand_down
      if (tonumber(cfg.pitch_rand_seed) or 0) <= 0 then pitch_rand_new_seed(cfg) end
      changed = true
    end
    if r.ImGui_Selectable(ctx, "Heavy (+/-12 st)##" .. id, level == 3) then
      cfg.pitch_rand_level = 3
      cfg.pitch_rand_down = euclid_pitch_rand_range(3)
      cfg.pitch_rand_up = cfg.pitch_rand_down
      if (tonumber(cfg.pitch_rand_seed) or 0) <= 0 then pitch_rand_new_seed(cfg) end
      changed = true
    end
    if pitch_rand_draw_options(ctx, id, cfg, pitch_rand_level_of(cfg)) then
      changed = true
    end
    r.ImGui_EndPopup(ctx)
  end

  return changed
end

local function lane_color(lane)
  local h = ((lane - 1) / GRID_SLOTS)
  local s = 0.72
  local v = 0.94
  local i = math.floor(h * 6)
  local f = (h * 6) - i
  local p = v * (1 - s)
  local q = v * (1 - f * s)
  local t = v * (1 - (1 - f) * s)
  local rr, gg, bb
  local m = i % 6
  if m == 0 then rr, gg, bb = v, t, p
  elseif m == 1 then rr, gg, bb = q, v, p
  elseif m == 2 then rr, gg, bb = p, v, t
  elseif m == 3 then rr, gg, bb = p, q, v
  elseif m == 4 then rr, gg, bb = t, p, v
  else rr, gg, bb = v, p, q end
  return pack_rgb(rr * 255, gg * 255, bb * 255)
end

local function truncate_to_width(ctx, text, max_w)
  local s = tostring(text or "")
  local w = select(1, r.ImGui_CalcTextSize(ctx, s)) or 0
  if w <= max_w then return s end
  local ellipsis = "..."
  local ellipsis_w = select(1, r.ImGui_CalcTextSize(ctx, ellipsis)) or 0
  local target = math.max(0, max_w - ellipsis_w)
  local low = 0
  local high = #s
  while low < high do
    local mid = math.floor((low + high + 1) / 2)
    local test = s:sub(1, mid)
    local test_w = select(1, r.ImGui_CalcTextSize(ctx, test)) or 0
    if test_w <= target then
      low = mid
    else
      high = mid - 1
    end
  end
  return s:sub(1, low) .. ellipsis
end

local function sync_manager_slot_from_lane(app, lane)
  if not app or not app.rs5k_manager then return end
  local slot = clamp(math.floor(tonumber(lane) or 1), 1, GRID_SLOTS)
  app.rs5k_manager.selected_slot = slot
end

local function transport_icon_button(ctx, id, kind, w, h, active)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
  local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)

  local bg = Theme.colors.frame_bg
  local border = Theme.colors.border
  if active then
    bg = Theme.colors.accent
    border = Theme.colors.accent_hover
  elseif held then
    bg = Theme.colors.frame_hover
    border = Theme.colors.accent
  elseif hovered then
    bg = Theme.colors.frame_hover
    border = Theme.colors.border
  end

  local icon_col = active and 0x0E1117FF or Theme.colors.text
  r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, bg, 5)
  r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border, 5, 0, 1)

  local cx = (min_x + max_x) * 0.5
  local cy = (min_y + max_y) * 0.5
  local size = math.min(w, h) * 0.45
  if kind == "play" then
    local p1x = cx - (size * 0.30)
    local p1y = cy - (size * 0.55)
    local p2x = cx - (size * 0.30)
    local p2y = cy + (size * 0.55)
    local p3x = cx + (size * 0.60)
    local p3y = cy
    r.ImGui_DrawList_AddTriangleFilled(dl, p1x, p1y, p2x, p2y, p3x, p3y, icon_col)
  elseif kind == "repeat" then
    local left_x = cx - (size * 0.42)
    local right_x = cx + (size * 0.42)
    local top_y = cy - (size * 0.22)
    local bottom_y = cy + (size * 0.22)
    local mid_top_x = cx + (size * 0.18)
    local mid_bottom_x = cx - (size * 0.18)

    r.ImGui_DrawList_AddLine(dl, left_x, top_y, mid_top_x, top_y, icon_col, 2)
    r.ImGui_DrawList_AddLine(dl, mid_top_x, top_y, mid_top_x, top_y - (size * 0.18), icon_col, 2)
    r.ImGui_DrawList_AddTriangleFilled(dl, mid_top_x, top_y - (size * 0.18), mid_top_x - (size * 0.10), top_y - (size * 0.08), mid_top_x + (size * 0.10), top_y - (size * 0.08), icon_col)

    r.ImGui_DrawList_AddLine(dl, right_x, bottom_y, mid_bottom_x, bottom_y, icon_col, 2)
    r.ImGui_DrawList_AddLine(dl, mid_bottom_x, bottom_y, mid_bottom_x, bottom_y + (size * 0.18), icon_col, 2)
    r.ImGui_DrawList_AddTriangleFilled(dl, mid_bottom_x, bottom_y + (size * 0.18), mid_bottom_x - (size * 0.10), bottom_y + (size * 0.08), mid_bottom_x + (size * 0.10), bottom_y + (size * 0.08), icon_col)
  else
    local half = size * 0.46
    r.ImGui_DrawList_AddRectFilled(dl, cx - half, cy - half, cx + half, cy + half, icon_col, 2)
  end

  return clicked
end

local function transport_text_button(ctx, id, text, w, h)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
  local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)

  local bg = Theme.colors.frame_bg
  local border = Theme.colors.border
  if held then
    bg = Theme.colors.frame_hover
    border = Theme.colors.accent
  elseif hovered then
    bg = Theme.colors.frame_hover
    border = Theme.colors.border
  end

  r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, bg, 5)
  r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border, 5, 0, 1)

  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  local tx = min_x + math.floor(((max_x - min_x) - tw) * 0.5)
  local ty = min_y + math.floor(((max_y - min_y) - th) * 0.5)
  r.ImGui_DrawList_AddText(dl, tx, ty, Theme.colors.text, text)

  return clicked
end

local function lane_toggle_button(ctx, id, text, w, h, active)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
  local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)

  local bg = active and Theme.colors.accent or Theme.colors.frame_bg
  local border = active and Theme.colors.accent_hover or Theme.colors.border
  if held then
    bg = active and Theme.colors.accent_hover or Theme.colors.frame_hover
    border = Theme.colors.accent
  elseif hovered then
    bg = active and Theme.colors.accent_hover or Theme.colors.frame_hover
  end

  local text_col = active and 0x0E1117FF or Theme.colors.text
  r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, bg, 5)
  r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border, 5, 0, 1)

  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  local tx = min_x + math.floor(((max_x - min_x) - tw) * 0.5)
  local ty = min_y + math.floor(((max_y - min_y) - th) * 0.5)
  r.ImGui_DrawList_AddText(dl, tx, ty, text_col, text)

  return clicked
end

local function lane_direction_button(ctx, id, direction, w, h)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local held = r.ImGui_IsItemActive(ctx)
  local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
  local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)

  local bg = Theme.colors.frame_bg
  local border = Theme.colors.border
  local icon_col = Theme.colors.text
  if held then
    bg = Theme.colors.frame_hover
    border = Theme.colors.accent
    icon_col = Theme.colors.accent
  elseif hovered then
    bg = Theme.colors.frame_hover
    icon_col = blend_rgb(Theme.colors.text, Theme.colors.accent, 0.35)
  end

  r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, bg, 5)
  r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border, 5, 0, 1)

  local cx = (min_x + max_x) * 0.5
  local cy = (min_y + max_y) * 0.5
  local pad = math.max(6, math.floor(h * 0.28))
  local left_x = min_x + pad
  local right_x = max_x - pad
  local arrow_size = math.max(4, math.floor(h * 0.18))
  local stroke = 1.8
  local dir = normalize_lane_direction(direction)

  local function draw_arrow(x1, y1, x2, y2)
    r.ImGui_DrawList_AddLine(dl, x1, y1, x2, y2, icon_col, stroke)
    local ang = math.atan((y2 - y1), (x2 - x1))
    local back = ang + math.pi
    local a1 = back + 0.62
    local a2 = back - 0.62
    r.ImGui_DrawList_AddLine(dl, x2, y2, x2 + math.cos(a1) * arrow_size, y2 + math.sin(a1) * arrow_size, icon_col, stroke)
    r.ImGui_DrawList_AddLine(dl, x2, y2, x2 + math.cos(a2) * arrow_size, y2 + math.sin(a2) * arrow_size, icon_col, stroke)
  end

  if dir == "bw" then
    draw_arrow(right_x, cy, left_x, cy)
  elseif dir == "pendulum" then
    local top_y = cy - math.max(4, math.floor(h * 0.14))
    local bot_y = cy + math.max(4, math.floor(h * 0.14))
    draw_arrow(left_x + 2, top_y, right_x, top_y)
    draw_arrow(right_x - 2, bot_y, left_x, bot_y)
  else
    draw_arrow(left_x, cy, right_x, cy)
  end

  return clicked
end

local function toggle_lane_solo(solo_map, lane)
  if type(solo_map) ~= "table" then return false end
  local next_value = not (solo_map[lane] == true)
  solo_map[lane] = next_value or nil
  return true
end

local function solo_map_has_active_lane(solo_map)
  if type(solo_map) ~= "table" then return false end
  for _, v in pairs(solo_map) do
    if v == true then
      return true
    end
  end
  return false
end

local function euclid_ring_radius(lane, outer, inner)
  if GRID_SLOTS <= 1 then return outer end
  local stepr = (outer - inner) / (GRID_SLOTS - 1)
  return outer - (lane - 1) * stepr
end

local function euclid_knob(ctx, state, id, value, vmin, vmax, size, col, fmt, reset_value)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local cx, cy = x + size * 0.5, y + size * 0.5
  local radius = size * 0.5 - 2
  r.ImGui_InvisibleButton(ctx, "##" .. id, size, size)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local active = r.ImGui_IsItemActive(ctx)
  local changed, newv = false, value
  local my = select(2, r.ImGui_GetMousePos(ctx))
  if r.ImGui_IsItemActivated(ctx) then
    state.knob_drag = { id = id, y0 = my, v0 = value }
  end
  if active and state.knob_drag and state.knob_drag.id == id then
    local dy = my - state.knob_drag.y0
    local drag_step = 0.08
    if id and (id:find("euclid_attack_", 1, true) or id:find("euclid_release_", 1, true)) then
      local shift_down = false
      if r.ImGui_IsKeyDown then
        if r.ImGui_Key_LeftShift then
          shift_down = shift_down or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift())
        end
        if r.ImGui_Key_RightShift then
          shift_down = shift_down or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightShift())
        end
      end
      if shift_down then
        drag_step = 0.8
      end
    end
    local raw = state.knob_drag.v0 - dy * drag_step
    newv = clamp(math.floor(raw + 0.5), vmin, vmax)
    if newv ~= value then changed = true end
  elseif (not active) and state.knob_drag and state.knob_drag.id == id then
    state.knob_drag = nil
  end
  if hovered and r.ImGui_IsMouseDoubleClicked and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
    local rv = clamp(math.floor((tonumber(reset_value) or vmin) + 0.5), vmin, vmax)
    newv = rv
    changed = rv ~= value
    if state.knob_drag and state.knob_drag.id == id then
      state.knob_drag = nil
    end
  end
  local a0 = math.pi * 0.75
  local a1 = math.pi * 2.25
  local t = (value - vmin) / math.max(1, (vmax - vmin))
  local av = a0 + t * (a1 - a0)
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, radius, Theme.colors.frame_bg, 32)
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, radius - 2, a0, a1, 40)
  r.ImGui_DrawList_PathStroke(dl, blend_rgb(Theme.colors.border, 0xFFFFFFFF, 0.06), 0, 3)
  if av > a0 then
    r.ImGui_DrawList_PathArcTo(dl, cx, cy, radius - 2, a0, av, 40)
    r.ImGui_DrawList_PathStroke(dl, col, 0, 3)
  end
  local ix, iy = cx + math.cos(av) * (radius - 2), cy + math.sin(av) * (radius - 2)
  r.ImGui_DrawList_AddCircleFilled(dl, ix, iy, 3, 0xFFFFFFFF, 16)
  local text = fmt and fmt(newv) or tostring(newv)
  -- What does not fit inside the ring goes without its unit, for every value of
  -- the knob alike. Pointing at it tells the whole of it.
  local inner = (radius - 5) * 2
  local widest = math.max((r.ImGui_CalcTextSize(ctx, fmt and fmt(vmin) or tostring(vmin))),
    (r.ImGui_CalcTextSize(ctx, fmt and fmt(vmax) or tostring(vmax))))
  if widest > inner then
    if hovered or active then r.ImGui_SetTooltip(ctx, text) end
    text = text:gsub("[%a%%]+$", function(unit) return #unit < #text and unit ~= "x" and "" or unit end)
  end
  local tw, th = r.ImGui_CalcTextSize(ctx, text)
  local tx = cx - (tw * 0.5)
  local ty = cy - (th * 0.5)
  r.ImGui_DrawList_AddText(dl, tx, ty, Theme.colors.text, text)
  return changed, newv, hovered
end

M.pitch_rand_draw_options = pitch_rand_draw_options
M.pitch_rand_draw_dice = pitch_rand_draw_dice
M.lane_color = lane_color
M.truncate_to_width = truncate_to_width
M.sync_manager_slot_from_lane = sync_manager_slot_from_lane
M.transport_icon_button = transport_icon_button
M.transport_text_button = transport_text_button
M.lane_toggle_button = lane_toggle_button
M.lane_direction_button = lane_direction_button
M.toggle_lane_solo = toggle_lane_solo
M.solo_map_has_active_lane = solo_map_has_active_lane
M.euclid_ring_radius = euclid_ring_radius
M.euclid_knob = euclid_knob

return M
