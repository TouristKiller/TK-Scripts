local r = reaper
local Theme = require("core.theme")
local UIScale = require("core.ui_scale")
local Text = require("core.text")

local M = {}

local tooltip_app = nil
local original_set_tooltip = nil

local function tooltip_settings(app)
	local settings = app and app.settings or {}
	local enabled = settings.tooltips_enabled ~= false
	local delay = tonumber(settings.tooltip_delay)
	if not delay then delay = 1.0 end
	delay = math.max(0, math.min(3, delay))
	return enabled, delay
end

local function tooltip_item_key(ctx, text)
	if r.ImGui_GetItemID then
		local ok, id = pcall(r.ImGui_GetItemID, ctx)
		if ok and id then return "id:" .. tostring(id) .. "|" .. tostring(text or "") end
	end
	if r.ImGui_GetItemRectMin and r.ImGui_GetItemRectMax then
		local ok_min, x1, y1 = pcall(r.ImGui_GetItemRectMin, ctx)
		local ok_max, x2, y2 = pcall(r.ImGui_GetItemRectMax, ctx)
		if ok_min and ok_max and x1 and y1 and x2 and y2 then
			return string.format("rect:%.0f:%.0f:%.0f:%.0f|%s", x1, y1, x2, y2, tostring(text or ""))
		end
	end
	return tostring(text or "")
end

function M.begin_tooltip_frame(app)
	tooltip_app = app
	app.cache.tooltip = app.cache.tooltip or {}
	app.cache.tooltip.requested = false
	app.cache.info_line_index = 0
end

function M.end_tooltip_frame(app)
	local tooltip = app.cache.tooltip
	if tooltip and not tooltip.requested then
		tooltip.key = nil
		tooltip.started = nil
	end
end

function M.tooltip_ready(ctx, app, text)
	if not app then return true end
	local enabled, delay = tooltip_settings(app)
	if not enabled then return false end
	if delay <= 0 then return true end
	app.cache.tooltip = app.cache.tooltip or {}
	local tooltip = app.cache.tooltip
	tooltip.requested = true
	local key = tooltip_item_key(ctx, text)
	local now = r.time_precise and r.time_precise() or os.clock()
	if tooltip.key ~= key then
		tooltip.key = key
		tooltip.started = now
		return false
	end
	return now - (tooltip.started or now) >= delay
end

function M.configure_tooltips(app)
	tooltip_app = app
	if original_set_tooltip or not r.ImGui_SetTooltip then return end
	original_set_tooltip = r.ImGui_SetTooltip
	r.ImGui_SetTooltip = function(ctx, text, ...)
		if M.tooltip_ready(ctx, tooltip_app, text) then return original_set_tooltip(ctx, text, ...) end
	end
end

function M.tooltip_when(app, hovered, text)
	if hovered and r.ImGui_SetTooltip then r.ImGui_SetTooltip(app.ctx, text) end
end

local function info_line_enabled()
	return not (tooltip_app and tooltip_app.settings and tooltip_app.settings.show_status == false)
end

local function text_width(ctx, value)
	if r.ImGui_CalcTextSize then
		local width = r.ImGui_CalcTextSize(ctx, tostring(value or ""))
		return tonumber(width) or 0
	end
	return #(tostring(value or "")) * 7
end

local function fit_text(ctx, value, max_width)
	value = tostring(value or "")
	if max_width <= 0 then return "" end
	if text_width(ctx, value) <= max_width then return value end
	local ellipsis = "..."
	local text = value
	-- A whole character at a time: dropping single bytes cuts a Cyrillic or
	-- accented letter in half and the remnant is drawn as a placeholder box.
	while #text > 1 and text_width(ctx, text .. ellipsis) > max_width do
		text = text:sub(1, Text.char_start(text, #text) - 1)
	end
	if #text <= 1 and text_width(ctx, ellipsis) > max_width then return "" end
	return text .. ellipsis
end

local function actual_info_line_height(ctx)
	if not info_line_enabled() then return 0 end
	return r.ImGui_GetTextLineHeight(ctx) + UIScale.round(12)
end

function M.info_line_height(ctx, force)
	if not force and tooltip_app and tooltip_app.cache and tooltip_app.cache.info_line_capture then return 0 end
	return actual_info_line_height(ctx)
end

function M.begin_info_line_capture(app)
	app.cache.info_line_capture = true
	app.cache.captured_info_line = nil
end

function M.end_info_line_capture(app)
	app.cache.info_line_capture = false
end

function M.get_captured_info_line(app)
	return app and app.cache and app.cache.captured_info_line or nil
end

function M.draw_info_line(ctx, text, options)
	if not info_line_enabled() then return end
	options = options or {}
	if not options.force and tooltip_app and tooltip_app.cache and tooltip_app.cache.info_line_capture then
		tooltip_app.cache.captured_info_line = { text = text, options = options }
		return
	end
	local full_text = tostring(text or "Ready")
	local details = tostring(options.details or "")
	local height = actual_info_line_height(ctx)
	local width = r.ImGui_GetContentRegionAvail(ctx)
	if not width or width <= 1 then return end
	local x, y = r.ImGui_GetCursorScreenPos(ctx)
	local draw_list = r.ImGui_GetWindowDrawList(ctx)
	local is_error = options.severity == "error"
	local is_warning = options.severity == "warning"
	local bg = options.bg or Theme.colors.frame_bg or 0x242424FF
	local border = options.border or Theme.colors.border or 0x444444FF
	local color = Theme.text_for_background(bg, options.text_color or Theme.colors.text_dim or 0xA0A0A0FF, Theme.colors.text or 0xF0F0F0FF, 4.5)
	local dot = is_error and (Theme.colors.danger or 0xBF616AFF) or (is_warning and (Theme.colors.warning or 0xEBCB8BFF) or (Theme.colors.accent or 0xD8DEE9FF))
	local text_h = r.ImGui_GetTextLineHeight(ctx)
	local top_pad = UIScale.round(2)
	local text_pad = UIScale.round(18)
	local right_pad = UIScale.round(6)
	local dot_x = UIScale.round(9)
	local dot_radius = UIScale.px(2.4)
	local text_y = y + math.max(0, (height - text_h) * 0.5)
	local text_x = x + text_pad
	local display = fit_text(ctx, full_text, math.max(0, width - text_pad - right_pad))
	r.ImGui_DrawList_AddRectFilled(draw_list, x, y + top_pad, x + width, y + height, bg, UIScale.px(4))
	r.ImGui_DrawList_AddLine(draw_list, x, y + top_pad, x + width, y + top_pad, border, UIScale.px(1))
	r.ImGui_DrawList_AddCircleFilled(draw_list, x + dot_x, y + height * 0.5 + UIScale.px(1), dot_radius, dot, 12)
	r.ImGui_DrawList_PushClipRect(draw_list, text_x, y + top_pad, x + width - right_pad, y + height, true)
	r.ImGui_DrawList_AddText(draw_list, text_x, text_y + 1, color, display)
	r.ImGui_DrawList_PopClipRect(draw_list)
	local app = tooltip_app
	local id = app and app.cache and app.cache.info_line_index or 0
	if app and app.cache then app.cache.info_line_index = id + 1 end
	r.ImGui_PushID(ctx, "tk_info_line_" .. tostring(id))
	r.ImGui_InvisibleButton(ctx, "##hit", width, height)
	local hovered = r.ImGui_IsItemHovered(ctx)
	r.ImGui_PopID(ctx)
	if hovered and (display ~= full_text or details ~= "") and r.ImGui_SetTooltip then
		r.ImGui_SetTooltip(ctx, details ~= "" and (full_text .. "\n\n" .. details) or full_text)
	end
end

-- Typing straight into a module opened from the keyboard. An open action asks
-- for it for one module; the first search field that module draws within half
-- a second takes it, and Workbench gives its window the real keyboard focus.
-- Bound to a module rather than "the next search field": with split view two
-- modules draw, and the other pane's field must not take it. A module without
-- a search field simply lets the request run out.
function M.request_search_focus(app, module_id)
	local now = r.time_precise and r.time_precise() or os.clock()
	app.cache.search_focus = { module = module_id, until_time = now + 1.0 }
end

-- Hands the keyboard back to REAPER after typing that started from an open
-- action, for a module that ends it some other way than Esc (Plugin Browser
-- inserting a plugin with Enter).
function M.end_search_session(app)
	if not (app and app.cache and app.cache.search_session) then return end
	app.cache.search_session = nil
	if app.release_keyboard then app.release_keyboard() end
end

-- Asked again every frame until the field really is active, not once. The
-- first request can be dropped: switching to this module from one without a
-- search field changes the window's focus in ImGui and in Windows in the same
-- frame, and the field then stayed inactive - the keyboard was Workbench's,
-- the typing went nowhere. Returns the request this field is serving, so the
-- caller can close it once the field is active.
local function take_search_focus(ctx, id)
	local app = tooltip_app
	local pending = app and app.cache and app.cache.search_focus
	if not pending then return nil end
	local now = r.time_precise and r.time_precise() or os.clock()
	if now > pending.until_time then
		app.cache.search_focus = nil
		return nil
	end
	if pending.module ~= nil and pending.module ~= app.drawing_module then return nil end
	-- The first field the module draws is the one: a second search field in
	-- the same module must not pull the focus over every other frame.
	if pending.field and pending.field ~= id then return nil end
	-- Keyboard focus on an InputText selects what is in it, so typing replaces
	-- the previous search.
	if r.ImGui_SetKeyboardFocusHere then r.ImGui_SetKeyboardFocusHere(ctx) end
	if not pending.field then
		pending.field = id
		app.cache.search_session = true
		if app.request_keyboard then app.request_keyboard() end
		app.status = "Type to search - Esc clears it and gives the keyboard back to REAPER"
	end
	return pending
end

function M.search_input(ctx, id, hint, value, width)
	value = tostring(value or "")
	local has_value = value ~= ""
	local spacing = has_value and UIScale.round(3) or 0
	local clear_w = has_value and UIScale.round(16) or 0
	local total_w = tonumber(width)
	if not total_w or total_w <= 0 then total_w = r.ImGui_GetContentRegionAvail(ctx) or UIScale.round(200) end
	local input_w = math.max(UIScale.round(40), total_w - clear_w - spacing)
	local serving = take_search_focus(ctx, id)
	r.ImGui_SetNextItemWidth(ctx, input_w)
	local changed, new_value = r.ImGui_InputTextWithHint(ctx, id, hint, value)
	if changed then value = new_value end
	local active = r.ImGui_IsItemActive(ctx)
	-- Done once the field has the focus; until then it keeps asking.
	if serving and active and tooltip_app and tooltip_app.cache.search_focus == serving then
		tooltip_app.cache.search_focus = nil
	end
	if r.ImGui_IsItemHovered(ctx) and not active and r.ImGui_SetTooltip then
		r.ImGui_SetTooltip(ctx, "Type to search.\nEsc: clear the search and give the keyboard back to REAPER,\nso its shortcuts work again without clicking out of Workbench.")
	end
	-- Esc ends the search: it empties the field and gives the keyboard back to
	-- REAPER. ImGui's own Esc only leaves the field (and reverts what was typed),
	-- which kept the keys in Workbench. Checked for the frame the field lets go
	-- too, since that is the frame Esc arrives in.
	if (active or (r.ImGui_IsItemDeactivated and r.ImGui_IsItemDeactivated(ctx)))
		and r.ImGui_Key_Escape and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then
		local app = tooltip_app
		if app and app.cache then app.cache.search_session = nil end
		if app and app.release_keyboard then app.release_keyboard() end
		return true, ""
	end
	if has_value then
		r.ImGui_SameLine(ctx, 0, spacing)
		local btn_h = r.ImGui_GetFrameHeight(ctx)
		local x, y = r.ImGui_GetCursorScreenPos(ctx)
		local clicked = r.ImGui_InvisibleButton(ctx, id .. "_clear", clear_w, btn_h)
		local hovered = r.ImGui_IsItemHovered(ctx)
		local draw_list = r.ImGui_GetWindowDrawList(ctx)
		local cx = x + clear_w * 0.5
		local cy = y + btn_h * 0.5
		local radius = UIScale.round(7)
		local circle = hovered and (Theme.colors.frame_hover or Theme.colors.frame_bg or 0x303030FF) or (Theme.colors.frame_bg or 0x242424FF)
		r.ImGui_DrawList_AddCircleFilled(draw_list, cx, cy, radius, circle, 16)
		local cross = hovered and (Theme.colors.text or 0xF0F0F0FF) or (Theme.colors.text_dim or 0xA0A0A0FF)
		local d = UIScale.round(3)
		local thickness = UIScale.px(1.4)
		r.ImGui_DrawList_AddLine(draw_list, cx - d, cy - d, cx + d, cy + d, cross, thickness)
		r.ImGui_DrawList_AddLine(draw_list, cx - d, cy + d, cx + d, cy - d, cross, thickness)
		if hovered and r.ImGui_SetTooltip then r.ImGui_SetTooltip(ctx, "Clear search") end
		if clicked then return true, "" end
	end
	return changed, value
end

-- The title row the TK scripts share (TK GTR2MIDI, TK ChordGun, TK Transport):
-- the name in spaced capitals, a "TK" in front of it in red, and line icons at
-- the right.

local LOGO = 0xE5484DFF

local function title_icon(draw_list, name, x, y, size, color)
	local k = size / 24
	local th = math.max(1.2, 2 * k)
	local function line(a, b, c, d) r.ImGui_DrawList_AddLine(draw_list, x + a * k, y + b * k, x + c * k, y + d * k, color, th) end
	if name == "close" then
		line(6, 6, 18, 18) line(18, 6, 6, 18)
	elseif name == "pin" then
		line(8, 3, 16, 3) line(9, 3, 9, 10) line(15, 3, 15, 10) line(9, 10, 5, 15)
		line(15, 10, 19, 15) line(5, 15, 19, 15) line(12, 15, 12, 22)
	elseif name == "gear" then
		local cx, cy = x + 12 * k, y + 12 * k
		r.ImGui_DrawList_AddCircle(draw_list, cx, cy, 6.5 * k, color, 0, th)
		-- (small, the hub would fill the ring up)
		if k >= 0.8 then r.ImGui_DrawList_AddCircle(draw_list, cx, cy, 2.6 * k, color, 0, th) end
		for i = 0, 7 do
			local c, s = math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)
			r.ImGui_DrawList_AddLine(draw_list, cx + 6.5 * c * k, cy + 6.5 * s * k, cx + 9.5 * c * k, cy + 9.5 * s * k, color, th * 1.6)
		end
	end
end

-- One icon button at a place on the screen: "pin", "gear" or "close". Returns
-- whether it was clicked. ink: the colour to draw in on a background that is not
-- the theme's, such as a track colour.
function M.icon_button(ctx, id, icon, x, y, size, on, tip, ink)
	local colors = Theme.colors
	local draw_list = r.ImGui_GetWindowDrawList(ctx)
	r.ImGui_SetCursorScreenPos(ctx, x, y)
	local clicked = r.ImGui_InvisibleButton(ctx, "##" .. id, size, size)
	local hovered = r.ImGui_IsItemHovered(ctx)
	local back = on and colors.accent_soft or (hovered and colors.frame_hover) or nil
	local color = colors.text_dim
	if ink then
		color = ink
		back = (on or hovered) and ((ink & 0xFFFFFF00) | (on and 0x50 or 0x28)) or nil
		if hovered and icon == "close" then back, color = colors.danger, Theme.text_for_background(colors.danger, 0xFFFFFFFF, nil, 3) end
	elseif on then
		color = Theme.text_for_background(colors.accent_soft, colors.accent, nil, 3)
	elseif hovered then
		color = icon == "close" and colors.danger or colors.text
	end
	if back then r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + size, y + size, back, size * 0.23) end
	local icon_size = math.floor(size * (icon == "gear" and 0.74 or 0.64))
	title_icon(draw_list, icon, x + (size - icon_size) * 0.5, y + (size - icon_size) * 0.5, icon_size, color)
	if hovered and tip then r.ImGui_SetTooltip(ctx, tip) end
	return clicked
end

-- buttons, left to right: { id, icon, tip, on }; a thin line
-- stands before the last one. Returns the id of the button that was clicked.
-- The row is one line of the window and leaves the cursor below it.
-- auto_size: the window sizes itself to its contents, these buttons included, so
-- they stay a little from the edge. Otherwise it could never get narrower.
function M.title_row(ctx, name, buttons, auto_size)
	local colors = Theme.colors
	local size, gap, divider = UIScale.round(22), UIScale.round(2), UIScale.round(9)
	local draw_list = r.ImGui_GetWindowDrawList(ctx)
	local x, y = r.ImGui_GetCursorScreenPos(ctx)
	local width = (r.ImGui_GetContentRegionAvail(ctx))
	local right = x + width - (auto_size and UIScale.round(5) or 0)
	local buttons_w = #buttons * size + math.max(0, #buttons - 2) * gap + (#buttons > 1 and divider or 0)
	local clicked = nil

	-- the name
	local line_h = r.ImGui_GetTextLineHeight(ctx)
	local text_y = y + math.floor((size - line_h) * 0.5)
	local text_x, spacing = x, math.max(1, UIScale.px(1.5))
	r.ImGui_DrawList_PushClipRect(draw_list, x, y, math.max(x + 1, right - buttons_w - gap), y + size, true)
	if name:sub(1, 3) == "TK " then
		r.ImGui_DrawList_AddText(draw_list, text_x, text_y, Theme.text_for_background(colors.window_bg, LOGO, nil, 3), "TK")
		text_x, name = text_x + (r.ImGui_CalcTextSize(ctx, "TK")) + UIScale.round(6), name:sub(4)
	end
	for char in name:upper():gmatch("[^\128-\191][\128-\191]*") do
		r.ImGui_DrawList_AddText(draw_list, text_x, text_y, colors.text, char)
		text_x = text_x + (r.ImGui_CalcTextSize(ctx, char)) + spacing
	end
	r.ImGui_DrawList_PopClipRect(draw_list)

	local button_x = math.max(x, right - buttons_w)
	for index, button in ipairs(buttons) do
		if index == #buttons and index > 1 then
			local line_x = math.floor(button_x - gap + divider * 0.5) + 0.5
			r.ImGui_DrawList_AddLine(draw_list, line_x, y + size * 0.22, line_x, y + size * 0.78, colors.border, 1)
			button_x = button_x - gap + divider
		end
		if M.icon_button(ctx, "title_" .. button.id, button.icon, button_x, y, size, button.on, button.tip) then clicked = button.id end
		button_x = button_x + size + gap
	end
	return clicked
end

return M