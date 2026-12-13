local r = reaper
local SECTIONS = 0
local resource_path = r.GetResourcePath()
-- Decor elements (2.3.0): ready-made decorative buttons, drawn by decor.lua
local decor_ok, Decor = pcall(require, 'decor')
if not decor_ok then Decor = nil end

-- Follow TK Theme for custom buttons (added in 2.3.0). While Follow TK Theme is on (Settings >
-- Base style) and a TK Theme is loaded, each button draws by its own choice in Properties >
-- Colours > TK Theme: Tinted (the default: its own colours drawn toward the theme, so the hue
-- stays recognisable), Theme (the theme's colours) or Own. Colours are only read through BC;
-- nothing is written to the button, so presets and the editor keep the button's own colours.
local THEME = nil -- the palette while following, set by RenderButtons
local function tmix(a, b, t) -- 0xRRGGBB
    local function m(sh)
        local x, y = (a >> sh) & 0xFF, (b >> sh) & 0xFF
        return math.floor(x + (y - x) * t + 0.5)
    end
    return (m(16) << 16) | (m(8) << 8) | m(0)
end
-- unset, these fall back to another colour of the button, so they stay unset
local KEEP_NIL = { toggle_on_color = true, toggle_off_color = true, text_color_on = true,
    text_color_off = true, text_color_hover = true, text_color_active = true }
-- tinted: the button's own colour drawn toward the theme; text always takes the theme's.
-- Image tints (icons, only drawn when the button has image tinting on) are tinted too
local TINTED = { color = true, hover_color = true, active_color = true, toggle_on_color = true,
    toggle_off_color = true, border_color = true, image_tint_normal = true, image_tint_hover = true,
    image_tint_pressed = true, image_tint_on = true, image_tint_off = true }
local function theme_rgb(p, key)
    if key == "color" or key == "toggle_off_color" then return p.raised
    elseif key == "hover_color" then return tmix(p.raised, p.ink, 0.15)
    elseif key == "active_color" then return tmix(p.raised, p.accent, 0.4)
    elseif key == "toggle_on_color" then return tmix(p.raised, p.accent, 0.5)
    elseif key == "border_color" then return tmix(p.raised, p.soft, 0.6)
    elseif key == "text_color" or key == "text_color_off" then return p.text
    elseif key == "image_tint_normal" or key == "image_tint_off" then return p.text
    elseif key == "image_tint_hover" then return p.ink
    elseif key == "image_tint_pressed" or key == "image_tint_on" then return p.accent
    end
    return p.ink -- text_color_on / _hover / _active
end
local function BC(button, key)
    local own = button[key]
    local p = THEME
    if not p or button.theme_colours == "own" then return own end
    if own == nil and KEEP_NIL[key] then return nil end
    local rgb = theme_rgb(p, key)
    if button.theme_colours ~= "theme" and own ~= nil and TINTED[key] then
        rgb = tmix(rgb, (own >> 8) & 0xFFFFFF, 0.45)
    end
    -- the button's own alpha stays: see-through stays see-through
    return (rgb << 8) | ((own or 0xFF) & 0xFF)
end

-- Right-click menu entries may have an empty or duplicate name; ImGui needs a
-- non-empty, unique ID, so the visible text gets a hidden ##id suffix.
local function MenuLabel(item, idx)
    local name = item and item.name
    if type(name) ~= "string" or name:gsub("#", "") == "" then
        name = "(unnamed)"
    end
    return name .. "##cbmi_" .. tostring((item and item.unique_id) or idx or 0)
end

local font_styles = {"Regular", "Bold", "Italic", "Bold Italic"}
local function GetFontFlags(style_index)
    local flags = {
        [1] = 0,
        [2] = 1 << 8,
        [3] = 1 << 9,
        [4] = (1 << 8) | (1 << 9)
    }
    return flags[style_index] or 0
end

local function GetImageTintColor(button, is_hovered, is_active, toggle_state)
    if not button.use_image_tinting then
        return 0xFFFFFFFF
    end
    
    local result
    if toggle_state ~= nil and button.show_toggle_state then
        if toggle_state == 1 then
            result = BC(button, "image_tint_on") or 0x00FF00FF
        else
            result = BC(button, "image_tint_off") or 0xFFFFFFFF
        end
    elseif is_active then
        result = BC(button, "image_tint_pressed") or 0xAAAAAAFF
    elseif is_hovered then
        result = BC(button, "image_tint_hover") or 0xDDDDDDFF
    else
        result = BC(button, "image_tint_normal") or 0xFFFFFFFF
    end
    
    return result
end

local function GetTextColor(button, is_hovered, is_active, toggle_state)
    local base_color = BC(button, "text_color") or 0xFFFFFFFF
    
    if toggle_state ~= nil and button.show_toggle_state then
        if toggle_state == 1 then
            return BC(button, "text_color_on") or base_color
        else
            return BC(button, "text_color_off") or base_color
        end
    end
    
    if is_active then
        return BC(button, "text_color_active") or base_color
    elseif is_hovered then
        return BC(button, "text_color_hover") or base_color
    end
    
    return base_color
end

local function GetStateText(button, is_hovered, is_active, toggle_state)
    if toggle_state ~= nil and button.show_toggle_state then
        if toggle_state == 1 then
            return button.text_on or button.name
        else
            return button.text_off or button.name
        end
    end
    
    if not button.use_state_text then
        return button.name
    end
    
    if is_active and button.text_pressed and button.text_pressed ~= "" then
        return button.text_pressed
    elseif is_hovered and button.text_hover and button.text_hover ~= "" then
        return button.text_hover
    end
    
    return button.text_normal or button.name
end

local function GetMaxStateTextWidth(ctx, button)
    if not button.use_state_text then
        return r.ImGui_CalcTextSize(ctx, button.name or "")
    end
    
    local max_w, max_h = 0, 0
    local texts = {
        button.text_normal or button.name or "",
        button.text_hover or "",
        button.text_pressed or "",
        button.text_on or "",
        button.text_off or ""
    }
    
    for _, txt in ipairs(texts) do
        if txt ~= "" then
            local w, h = r.ImGui_CalcTextSize(ctx, txt)
            if w > max_w then max_w, max_h = w, h end
        end
    end
    
    if max_w == 0 then
        return r.ImGui_CalcTextSize(ctx, button.name or "Button")
    end
    
    return max_w, max_h
end

local function round_to_grid(px, grid)
    if grid and grid > 1 then
        return math.floor((px + grid/2) / grid) * grid
    end
    return px
end

local function CalcVerticalTextSize(ctx, text)
    local max_char_w = 0
    local total_h = 0
    for i = 1, #text do
        local char = text:sub(i, i)
        local char_w, char_h = r.ImGui_CalcTextSize(ctx, char)
        if char_w > max_char_w then max_char_w = char_w end
        total_h = total_h + char_h
    end
    return max_char_w, total_h
end

local function DrawTextWithVertical(dl, ctx, x, y, color, text, vertical, area_w, area_h)
    if not vertical then
        r.ImGui_DrawList_AddText(dl, x, y, color, text)
        return
    end
    
    local char_y = y
    for i = 1, #text do
        local char = text:sub(i, i)
        local char_w, char_h = r.ImGui_CalcTextSize(ctx, char)
        local char_x = x + (area_w - char_w) * 0.5
        r.ImGui_DrawList_AddText(dl, char_x, char_y, color, char)
        char_y = char_y + char_h
    end
end

local function DrawShape(dl, shape_type, x1, y1, x2, y2, fill_col, border_col, border_thickness, rounding, show_border)
    local center_x = x1 + (x2 - x1) * 0.5
    local center_y = y1 + (y2 - y1) * 0.5
    local radius = math.min(x2 - x1, y2 - y1) * 0.5
    
    if shape_type == "circle" then
        r.ImGui_DrawList_AddCircleFilled(dl, center_x, center_y, radius, fill_col)
        if show_border then
            r.ImGui_DrawList_AddCircle(dl, center_x, center_y, radius, border_col, 0, border_thickness)
        end
    elseif shape_type == "triangle" then
        local p1_x, p1_y = center_x, y1
        local p2_x, p2_y = x1, y2
        local p3_x, p3_y = x2, y2
        r.ImGui_DrawList_AddTriangleFilled(dl, p1_x, p1_y, p2_x, p2_y, p3_x, p3_y, fill_col)
        if show_border then
            r.ImGui_DrawList_AddTriangle(dl, p1_x, p1_y, p2_x, p2_y, p3_x, p3_y, border_col, border_thickness)
        end
    elseif shape_type == "pentagon" then
        r.ImGui_DrawList_AddNgonFilled(dl, center_x, center_y, radius, fill_col, 5)
        if show_border then
            r.ImGui_DrawList_AddNgon(dl, center_x, center_y, radius, border_col, 5, border_thickness)
        end
    elseif shape_type == "hexagon" then
        r.ImGui_DrawList_AddNgonFilled(dl, center_x, center_y, radius, fill_col, 6)
        if show_border then
            r.ImGui_DrawList_AddNgon(dl, center_x, center_y, radius, border_col, 6, border_thickness)
        end
    elseif shape_type == "star" then
        local num_points = 5
        local outer_radius = radius
        local inner_radius = radius * 0.4
        local total_vertices = num_points * 2
        local star_pts = {}
        for j = 0, total_vertices - 1 do
            local angle = (j * math.pi / num_points) - (math.pi / 2)
            local r_use = (j % 2 == 0) and outer_radius or inner_radius
            star_pts[j + 1] = {
                x = center_x + math.cos(angle) * r_use,
                y = center_y + math.sin(angle) * r_use
            }
        end
        for j = 1, total_vertices do
            local next_j = (j % total_vertices) + 1
            r.ImGui_DrawList_AddTriangleFilled(dl, 
                center_x, center_y,
                star_pts[j].x, star_pts[j].y,
                star_pts[next_j].x, star_pts[next_j].y,
                fill_col)
        end
        if show_border then
            for j = 1, total_vertices do
                local next_j = (j % total_vertices) + 1
                r.ImGui_DrawList_AddLine(dl, 
                    star_pts[j].x, star_pts[j].y,
                    star_pts[next_j].x, star_pts[next_j].y,
                    border_col, border_thickness)
            end
        end
    else
        r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, fill_col, rounding)
        if show_border then
            r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, border_col, rounding, nil, border_thickness)
        end
    end
end

local ButtonRenderer = {}
ButtonRenderer.Decor = Decor
ButtonRenderer.ThemeColour = BC -- for previews: a colour as the transport draws it

-- What a click on a group toggle does (Radio, Toggle, Cycle, Show / hide)
function ButtonRenderer.ClickGroupToggle(button, buttons, save)
        local CustomButtons = { buttons = buttons, SaveCurrentButtons = save or function() end }
        local toggle_mode = button.toggle_mode or "radio"
        
        if toggle_mode == "switch" then
            -- Show / hide: hides its chosen groups while on, shows them again
            -- when off; other toggles and groups are left as they are
            button.toggle_state = not button.toggle_state
        elseif toggle_mode == "cycle" then
            -- Cycle Mode
            if button.cycle_views and #button.cycle_views > 0 then
                -- Advance to next view
                button.cycle_current_view = (button.cycle_current_view or 1) + 1
                if button.cycle_current_view > #button.cycle_views then
                    button.cycle_current_view = 1
                end
                
                -- Deactivate other toggles and reset their cycle position
                for _, other_btn in ipairs(CustomButtons.buttons) do
                    if other_btn.is_group_visibility_toggle and other_btn.toggle_mode ~= "switch" and other_btn ~= button then
                        other_btn.toggle_state = false
                        if other_btn.toggle_mode == "cycle" then
                            other_btn.cycle_current_view = 1
                        end
                    end
                end
                
                button.toggle_state = true
                CustomButtons.SaveCurrentButtons()
            end
            
        elseif toggle_mode == "radio" then
            -- Radio Mode
            if not button.toggle_state then
                for _, other_btn in ipairs(CustomButtons.buttons) do
                    if other_btn.is_group_visibility_toggle and other_btn.toggle_mode ~= "switch" and other_btn ~= button then
                        other_btn.toggle_state = false
                        if other_btn.toggle_mode == "cycle" then
                            other_btn.cycle_current_view = 1
                        end
                    end
                end
                button.toggle_state = true
            end
            
        else
            -- Toggle Mode
            button.toggle_state = not button.toggle_state
            
            if not button.toggle_state then
                for _, other_btn in ipairs(CustomButtons.buttons) do
                    if other_btn.is_group_visibility_toggle and other_btn.toggle_mode ~= "switch" then
                        other_btn.toggle_state = false
                        if other_btn.toggle_mode == "cycle" then
                            other_btn.cycle_current_view = 1
                        end
                    end
                end
            else
                for _, other_btn in ipairs(CustomButtons.buttons) do
                    if other_btn.is_group_visibility_toggle and other_btn.toggle_mode ~= "switch" and other_btn ~= button then
                        other_btn.toggle_state = false
                        if other_btn.toggle_mode == "cycle" then
                            other_btn.cycle_current_view = 1
                        end
                    end
                end
            end
        end
        
end

-- Which buttons show: a Radio/Toggle/Cycle toggle that is on shows only its
-- groups; a Show / hide toggle that is on hides its own groups.
function ButtonRenderer.VisibilityFilter(buttons)
    local active_toggle = nil
    local switched_off = {}   -- groups hidden by Show / hide toggles that are on
    for _, btn in ipairs(buttons) do
        if btn.is_group_visibility_toggle and btn.toggle_state then
            if btn.toggle_mode == "switch" then
                for g, on in pairs(btn.switch_groups or {}) do
                    if on then switched_off[g] = true end
                end
            elseif not active_toggle then
                active_toggle = btn
            end
        end
    end

    local function should_show_button(button)
        local should_show = true
        if not button.is_group_visibility_toggle and button.group and switched_off[button.group] then
            return false
        end
        
        if active_toggle then
            should_show = false
            if button.is_group_visibility_toggle then
                should_show = true
            elseif button.group and button.group ~= "" then
                if active_toggle.toggle_mode == "cycle" and active_toggle.cycle_views then
                    local current_view_idx = active_toggle.cycle_current_view or 1
                    local current_view = active_toggle.cycle_views[current_view_idx]
                    if current_view and current_view.visible_groups then
                        should_show = current_view.visible_groups[button.group] == true
                    end
                elseif active_toggle.visible_groups then
                    should_show = active_toggle.visible_groups[button.group] == true
                end
            end
        end
        
        return button.visible and should_show
    end

    return should_show_button
end

local function ExecuteButtonAction(ctx, button)
    if button.is_group_visibility_toggle then
        local CustomButtons = require('custom_buttons')
        ButtonRenderer.ClickGroupToggle(button, CustomButtons.buttons, CustomButtons.SaveCurrentButtons)
        CustomButtons.SaveCurrentButtons()
    end
    
    local alt_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())
    local shift_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
    local ctrl_pressed = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
    
    if alt_pressed and button.alt_left_click and button.alt_left_click.command then
        local command_id = tonumber(button.alt_left_click.command) or r.NamedCommandLookup(button.alt_left_click.command)
        if command_id then
            if button.alt_left_click.type == 1 then
                local editor = r.MIDIEditor_GetActive()
                if editor then
                    r.MIDIEditor_OnCommand(editor, command_id)
                end
            else
                r.Main_OnCommand(command_id, 0)
            end
        end
    elseif shift_pressed and button.shift_left_click and button.shift_left_click.command then
        local command_id = tonumber(button.shift_left_click.command) or r.NamedCommandLookup(button.shift_left_click.command)
        if command_id then
            if button.shift_left_click.type == 1 then
                local editor = r.MIDIEditor_GetActive()
                if editor then
                    r.MIDIEditor_OnCommand(editor, command_id)
                end
            else
                r.Main_OnCommand(command_id, 0)
            end
        end
    elseif ctrl_pressed and button.ctrl_left_click and button.ctrl_left_click.command then
        local command_id = tonumber(button.ctrl_left_click.command) or r.NamedCommandLookup(button.ctrl_left_click.command)
        if command_id then
            if button.ctrl_left_click.type == 1 then
                local editor = r.MIDIEditor_GetActive()
                if editor then
                    r.MIDIEditor_OnCommand(editor, command_id)
                end
            else
                r.Main_OnCommand(command_id, 0)
            end
        end
    elseif button.left_click and button.left_click.command then
        local command_id = tonumber(button.left_click.command) or r.NamedCommandLookup(button.left_click.command)
        if command_id then
            if button.left_click.type == 1 then
                local editor = r.MIDIEditor_GetActive()
                if editor then
                    r.MIDIEditor_OnCommand(editor, command_id)
                end
            else
                r.Main_OnCommand(command_id, 0)
            end
        end
    end
end
r.GetResourcePath()


ButtonRenderer.image_cache = {}
ButtonRenderer.drag_active_index = nil
ButtonRenderer.last_mx = nil
ButtonRenderer.last_my = nil
ButtonRenderer.drag_moved = false
ButtonRenderer.popup_font_cache = {}  

-- Helper function to apply transparency to button colors
local function ApplyButtonTransparency(color, settings, button)
    local use_transparent = false
    
    if button and button.invisible_bg ~= nil then
        use_transparent = button.invisible_bg
    elseif settings and settings.use_transparent_buttons then
        use_transparent = true
    end
    
    if use_transparent then
        local alpha = (settings and settings.transparent_button_opacity) or 0
        local r = (color >> 24) & 0xFF
        local g = (color >> 16) & 0xFF
        local b = (color >> 8) & 0xFF
        return (r << 24) | (g << 16) | (b << 8) | (alpha & 0xFF)
    end
    return color
end

local function PushTransportPopupStyling(ctx, settings)
 if not settings then return 0, false end
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), settings.transport_popup_bg or settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.transport_popup_text or settings.text_normal)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.transport_border or settings.border)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), settings.transport_popup_bg or settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), settings.transport_border or settings.border)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), settings.transport_border or settings.border)
 local popup_font = nil
 if settings.transport_popup_font_name and settings.transport_popup_font_size then
 local cache_key = settings.transport_popup_font_name .. "_" .. settings.transport_popup_font_size
 popup_font = ButtonRenderer.popup_font_cache[cache_key]
 if not popup_font then
 popup_font = r.ImGui_CreateFont(settings.transport_popup_font_name, settings.transport_popup_font_size)
 if popup_font then
 r.ImGui_Attach(ctx, popup_font)
 ButtonRenderer.popup_font_cache[cache_key] = popup_font
 end
 end
 if popup_font then
 r.ImGui_PushFont(ctx, popup_font, settings.transport_popup_font_size)
 return 6, true, popup_font 
 end
 end
 r.ImGui_PushFont(ctx, nil, settings.font_size or 14)
 return 6, true, nil
end

local function PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 if font_pushed then r.ImGui_PopFont(ctx) end
 r.ImGui_PopStyleColor(ctx, color_count or 6)
end

local function round_to_grid(px, grid)
    if grid and grid > 1 then
        return math.floor((px + grid/2) / grid) * grid
    end
    return px
end

local function draw_grid(ctx, color, grid_px, snap_mode)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local x0, y0 = r.ImGui_GetWindowPos(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    local right = x0 + w
    local bottom = y0 + h
    if grid_px < 2 then return end
    
    local x = x0
    while x <= right do
        r.ImGui_DrawList_AddLine(dl, x, y0, x, bottom, color)
        x = x + grid_px
    end
    local y = y0
    while y <= bottom do
        r.ImGui_DrawList_AddLine(dl, x0, y, right, y, color)
        y = y + grid_px
    end
end

local ExecuteMenuItem, BuildMenuTree, SortedKeys, RenderMenuTree

-- Decorative buttons that opted in to sit behind the transport elements
function ButtonRenderer.IsBackgroundButton(button)
    if button.decor then return button.draw_behind ~= false end
    return button.image_only and button.draw_behind or false
end

-- Edit mode for a decor element: the orange mark and dragging, as for an image-only button
local function decor_edit(ctx, i, button, custom_buttons, settings, scale_w, scale_h, snap, grid_px)
    local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
    local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, 0xFF8800AA)
    r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, 0xFF880022)
    local mx, my = r.ImGui_GetMousePos(ctx)
    local inside = (mx >= min_x and mx <= max_x and my >= min_y and my <= max_y)
    if r.ImGui_IsMouseClicked(ctx, 0) and inside and not ButtonRenderer.drag_active_index then
        ButtonRenderer.drag_active_index = i
        ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
        ButtonRenderer.drag_moved = false
    end
    if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseDown(ctx, 0) then
        local ww, wh = r.ImGui_GetWindowSize(ctx)
        local dx = mx - (ButtonRenderer.last_mx or mx)
        local dy = my - (ButtonRenderer.last_my or my)
        if snap then
            local snap_mode_local = settings and settings.edit_snap_mode or "step"
            if snap_mode_local == "step" then
                dx = round_to_grid(dx, grid_px) - round_to_grid(0, grid_px)
                dy = round_to_grid(dy, grid_px) - round_to_grid(0, grid_px)
            elseif snap_mode_local == "magnetic" then
                local wx, wy = r.ImGui_GetWindowPos(ctx)
                local elem_x, elem_y = min_x - wx, min_y - wy
                dx = math.floor((elem_x + dx + grid_px / 2) / grid_px) * grid_px - elem_x
                dy = math.floor((elem_y + dy + grid_px / 2) / grid_px) * grid_px - elem_y
            end
        end
        if dx ~= 0 or dy ~= 0 then
            local sw, sh = (scale_w ~= 0 and scale_w or 1), (scale_h ~= 0 and scale_h or 1)
            local dx_ref, dy_ref = dx / sw, dy / sh
            local clamp_w, clamp_h = ww / sw, wh / sh
            local list = { button }
            if button.group and button.group ~= "" then
                list = {}
                for _, b in ipairs(custom_buttons.buttons) do
                    if b.group == button.group then list[#list + 1] = b end
                end
            end
            for _, b in ipairs(list) do
                if b.position_px == nil and b.position ~= nil then b.position_px = math.floor(b.position * clamp_w) end
                if b.position_y_px == nil and b.position_y ~= nil then b.position_y_px = math.floor((b.position_y or 0.15) * clamp_h) end
                b.position_px = math.max(0, math.min(clamp_w, (b.position_px or 0) + dx_ref))
                b.position_y_px = math.max(-100, math.min(clamp_h, (b.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                b.position = b.position_px / clamp_w
                b.position_y = b.position_y_px / clamp_h
            end
            ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
            ButtonRenderer.drag_moved = true
        end
    end
    if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseReleased(ctx, 0) then
        ButtonRenderer.drag_active_index = nil
        ButtonRenderer.last_mx, ButtonRenderer.last_my = nil, nil
        if ButtonRenderer.drag_moved then
            if custom_buttons and custom_buttons.SaveCurrentButtons then custom_buttons.SaveCurrentButtons() end
            ButtonRenderer.drag_moved = false
        end
    end
end

-- layer "background" draws only background buttons; any other value draws the rest
-- How tall an icon is at width w, and how wide one state is in the strip (as a part of it).
-- Icons have always been drawn square. With keep_icon_ratio the height follows the picture:
-- a strip of three 60x30 states gives a 60x30 button. Unset (every button from before this
-- option) and square icons give exactly what they always gave.
function ButtonRenderer.IconFrame(button, w)
    local single = button.is_single_state_icon
    local step = single and 1.0 or 0.33
    if button.keep_icon_ratio ~= true then return w, step end
    local img = button.icon_name and ButtonRenderer.image_cache[button.icon_name]
    if not img or not r.ImGui_ValidatePtr(img, 'ImGui_Image*') then return w, step end
    local img_w, img_h = r.ImGui_Image_GetSize(img)
    if not img_w or not img_h or img_w <= 0 or img_h <= 0 then return w, step end
    local frame_w = single and img_w or img_w / 3
    if math.abs(frame_w - img_h) < 1 then return w, step end -- square, also when the strip is a pixel off
    local h = math.max(1, math.floor(w * img_h / frame_w + 0.5))
    return h, single and 1.0 or 1 / 3
end

-- A button with an icon or image can have a size of its own: box_width and box_height
-- (0 or unset = automatic, the size the picture and the text need, as it always was).
-- Returns the two sizes, nil for an automatic one. Not for decorative (image only) buttons.
function ButtonRenderer.BoxSize(button, fx, fy)
    if button.image_only or button.decor or not (button.use_icon or button.use_image) then return nil, nil end
    local w, h = tonumber(button.box_width) or 0, tonumber(button.box_height) or 0
    return w > 0 and math.max(1, math.floor(w * (fx or 1))) or nil,
        h > 0 and math.max(1, math.floor(h * (fy or 1))) or nil
end

-- Where picture and text sit in such a button: "left", "center" or "right". Unset: left with
-- the text beside it, centred with no text or with the text above or below.
function ButtonRenderer.BoxAlign(button)
    local a = button.box_align
    if a == "left" or a == "center" or a == "right" then return a end
    if button.show_text_with_icon and button.name and button.name ~= "" then
        local pos = button.text_position or "right"
        if pos ~= "top" and pos ~= "bottom" then return "left" end
    end
    return "center"
end

-- Draws a button with a size of its own. pic_w, pic_h: the picture; uv_step: the width of one
-- state in an icon strip. The button is the last item when this returns, as the menus and
-- edit mode after it expect.
function ButtonRenderer.DrawBoxed(ctx, i, button, img, pic_w, pic_h, uv_step, box_w, box_h, toggle_state, edit_mode, settings)
    local border = button.show_border ~= false
    local has_text = button.show_text_with_icon and button.name and button.name ~= ""
    local pos = has_text and (button.text_position or "right") or "none"
    local overlay = pos:match("^overlay") ~= nil
    local beside = has_text and not overlay and pos ~= "top" and pos ~= "bottom"
    local vertical = button.vertical_text
    local pad, gap = 4, border and 12 or 4

    local function measure(text)
        if vertical then return CalcVerticalTextSize(ctx, text) end
        return r.ImGui_CalcTextSize(ctx, text)
    end
    -- room for the longest state text, so nothing shifts on hover
    local text_w, text_h = 0, 0
    if has_text then
        text_w, text_h = measure(GetStateText(button, false, false, toggle_state) or "")
        if not vertical then text_w = math.max(text_w, (GetMaxStateTextWidth(ctx, button))) end
    end

    local content_w, content_h = pic_w, pic_h
    if beside then
        content_w, content_h = pic_w + gap + text_w, math.max(pic_h, text_h)
    elseif has_text and not overlay then
        content_w, content_h = math.max(pic_w, text_w), pic_h + pad + text_h
    end
    local side = (has_text and not overlay) and pad or 0
    local w = box_w or content_w + side * 2
    local h = box_h or math.max(pic_h, content_h + (beside and 0 or side * 2))

    local clicked = r.ImGui_Button(ctx, "##btn" .. i, w, h)
    local is_hovered = r.ImGui_IsItemHovered(ctx)
    local is_active = r.ImGui_IsItemActive(ctx)
    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
    local x2, y2 = x1 + w, y1 + h

    local align = ButtonRenderer.BoxAlign(button)
    local x = x1 + (w - content_w) * 0.5
    if content_w + pad * 2 > w then
        if has_text and not overlay then x = x1 + math.min(pad, math.max(0, w - content_w)) end -- too narrow: keep the start in view
    elseif align == "left" then
        x = x1 + pad
    elseif align == "right" then
        x = x2 - pad - content_w
    end
    local y = y1 + (h - content_h) * 0.5

    local pic_x, pic_y, text_x, text_y = x, y, nil, nil
    local text = has_text and (GetStateText(button, is_hovered, is_active, toggle_state) or "") or nil
    if has_text then
        local tw, th = measure(text)
        if overlay then -- over the whole button, so the picture can sit at the left with the text in the middle
            text_x = x1 + (w - tw) * 0.5
            text_y = pos == "overlay_top" and y1 + 3 or pos == "overlay_bottom" and y2 - th - 3 or y1 + (h - th) * 0.5
        elseif beside then
            pic_y = y + (content_h - pic_h) * 0.5
            text_y = y + (content_h - th) * 0.5
            if pos == "left" then
                text_x, pic_x = x, x + text_w + gap
            else
                text_x = x + pic_w + gap
            end
        else
            pic_x = x + (content_w - pic_w) * 0.5
            text_x = x + (content_w - tw) * 0.5
            if pos == "top" then
                text_y, pic_y = y, y + text_h + pad
            else
                text_y = y + pic_h + pad
            end
        end
        text_w, text_h = tw, th
    end

    local uv = 0
    if uv_step < 1 then
        if toggle_state ~= nil and button.show_toggle_state then
            if toggle_state == 1 then uv = uv_step * 2 end
        elseif is_active then
            uv = uv_step * 2
        elseif is_hovered then
            uv = uv_step
        end
    end
    local tint = button.use_image_tinting and GetImageTintColor(button, is_hovered, is_active, toggle_state) or 0xFFFFFFFF
    local line = BC(button, "border_color") or 0xFFFFFFFF
    local thickness = button.border_thickness or 1.0
    local dl = r.ImGui_GetWindowDrawList(ctx)

    r.ImGui_DrawList_PushClipRect(dl, x1, y1, x2, y2, true)
    r.ImGui_DrawList_AddImageRounded(dl, img, pic_x, pic_y, pic_x + pic_w, pic_y + pic_h, uv, 0, uv + uv_step, 1, tint, button.use_image and button.rounding or 0)
    if beside and border then
        local sep_x = (pos == "left" and pic_x or text_x) - gap * 0.5
        r.ImGui_DrawList_AddLine(dl, sep_x, y1 + 2, sep_x, y2 - 2, line, thickness)
    end
    if has_text then
        DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), text, vertical, text_w, text_h)
    end
    r.ImGui_DrawList_PopClipRect(dl)
    if border then
        r.ImGui_DrawList_AddRect(dl, x1, y1, x2, y2, line, button.rounding or 0, nil, thickness)
    end

    if clicked and not edit_mode and not button.click_through then
        ExecuteButtonAction(ctx, button)
    end
    if is_hovered and not edit_mode and settings and settings.show_custom_button_tooltip then
        local lines = {}
        for _, t in ipairs({ { "", button.left_click }, { "Alt: ", button.alt_left_click }, { "Shift: ", button.shift_left_click }, { "Ctrl: ", button.ctrl_left_click } }) do
            local tip = t[2] and (t[2].name or t[2].command)
            if tip and tip ~= "" then lines[#lines + 1] = t[1] .. tostring(tip) end
        end
        if #lines > 0 then
            local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
            r.ImGui_BeginTooltip(ctx)
            for _, l in ipairs(lines) do r.ImGui_Text(ctx, l) end
            if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                r.ImGui_Separator(ctx)
                r.ImGui_Text(ctx, "Right-click for menu")
            end
            r.ImGui_EndTooltip(ctx)
            PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
        end
    end
    if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
        r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
    end
end

function ButtonRenderer.RenderButtons(ctx, custom_buttons, settings, layer)
    r.ImGui_SetScrollY(ctx, 0)
    THEME = settings and settings.follow_tk_theme and TransportThemePalette and TransportThemePalette() or nil
    local background_pass = (layer == "background")

    local edit_mode = settings and settings.edit_mode
    local snap = settings and settings.edit_snap_to_grid
    local snap_mode = settings and settings.edit_snap_mode
    local grid_px = settings and (settings.edit_grid_size_px or 16) or 16
    local grid_color = settings and (settings.edit_grid_color or 0xFFFFFF22) or 0xFFFFFF22
    if edit_mode and settings and settings.edit_grid_show and not background_pass then
        draw_grid(ctx, grid_color, grid_px, snap and snap_mode or nil)
    end
    local x_offset = custom_buttons.x_offset or 0  
    local y_offset = custom_buttons.y_offset or 0  
    local x_offset_px = custom_buttons.x_offset_px or 0  
    local y_offset_px = custom_buttons.y_offset_px or 0  
    
    local window_width = r.ImGui_GetWindowWidth(ctx)
    local window_height = r.ImGui_GetWindowHeight(ctx)
    local ref_w = (settings and settings.custom_buttons_ref_width) or 0
    local ref_h = (settings and settings.custom_buttons_ref_height) or 0
    local scale_with_w = settings and settings.custom_buttons_scale_with_width
    local scale_with_h = settings and settings.custom_buttons_scale_with_height
    local scale_sizes  = settings and settings.custom_buttons_scale_sizes
    local scale_text   = settings and settings.custom_buttons_scale_text
    local scale_w = (scale_with_w and ref_w and ref_w > 0) and (window_width / ref_w) or 1
    local scale_h = (scale_with_h and ref_h and ref_h > 0) and (window_height / ref_h) or 1

    local image_scale = (settings and settings.custom_buttons_image_scale) or 1.0
    local scale_mode = (settings and settings.custom_buttons_scale_mode) or 0
    local lock_y_position = settings and settings.custom_buttons_lock_y_position
    local auto_scale = settings and settings.custom_buttons_auto_scale
    local auto_scale_target = (settings and settings.custom_buttons_auto_scale_target_width) or 40
    
    if auto_scale then
        local visible_count = 0
        local total_original_width = 0
        local max_x = 0
        local min_x = math.huge
        
        for _, btn in ipairs(custom_buttons.buttons) do
            if btn.visible then
                visible_count = visible_count + 1
                local btn_width = ButtonRenderer.BoxSize(btn) or btn.width or 32
                total_original_width = total_original_width + btn_width
                
                local btn_x
                if btn.position_px ~= nil then
                    btn_x = btn.position_px
                else
                    btn_x = (btn.position or 0) * window_width
                end
                if btn_x < min_x then min_x = btn_x end
                if btn_x + btn_width > max_x then max_x = btn_x + btn_width end
            end
        end
        
        if visible_count > 0 then
            local avg_width = total_original_width / visible_count
            if avg_width > 0 then
                image_scale = auto_scale_target / avg_width
                image_scale = math.max(0.1, math.min(3.0, image_scale))
                if settings then
                    settings.custom_buttons_image_scale = image_scale
                end
            end
        end
    end
    
    local font_scale = scale_text and image_scale or 1
    
    local group_first_positions = {}
    if scale_mode == 1 then
        for _, btn in ipairs(custom_buttons.buttons) do
            if btn.visible and btn.group and btn.group ~= "" then
                if not group_first_positions[btn.group] then
                    local base_x
                    if btn.position_px ~= nil then
                        base_x = (btn.position_px + x_offset_px) * scale_w
                    else
                        base_x = (btn.position + x_offset) * window_width
                    end
                    group_first_positions[btn.group] = {
                        first_x = base_x,
                        first_x_raw = btn.position_px or (btn.position * window_width)
                    }
                end
            end
        end
    end

    local should_show_button = ButtonRenderer.VisibilityFilter(custom_buttons.buttons)

    local sorted_buttons = {}
    for i, button in ipairs(custom_buttons.buttons) do
        if should_show_button(button) and ButtonRenderer.IsBackgroundButton(button) == background_pass then
            table.insert(sorted_buttons, {index = i, button = button, z_order = button.z_order or 0})
        end
    end
    table.sort(sorted_buttons, function(a, b) return a.z_order < b.z_order end)

    for _, entry in ipairs(sorted_buttons) do
        local i = entry.index
        local button = entry.button
        
            r.ImGui_SameLine(ctx)
            
            local font_pushed = false
            if button.font_name and button.font_size then
                local scaled_font_size = math.floor(button.font_size * font_scale)
                local font_cache_key = button.font_name .. "_" .. button.font_size .. "_" .. (button.font_style or 1)
                if button.font_cache_key ~= font_cache_key then
                    if button.font then
                        pcall(r.ImGui_Detach, ctx, button.font)
                    end
                    button.font = nil
                end
                if not button.font or not r.ImGui_ValidatePtr(button.font, 'ImGui_Font*') then
                    button.font = r.ImGui_CreateFont(button.font_name, GetFontFlags(button.font_style or 1))
                    button.font_cache_key = font_cache_key
                    if button.font then
                        r.ImGui_Attach(ctx, button.font)
                    end
                end
                
                if button.font and r.ImGui_ValidatePtr(button.font, 'ImGui_Font*') then
                    r.ImGui_PushFont(ctx, button.font, scaled_font_size)
                    font_pushed = true
                end
            end


            local x_pos, y_pos
            local base_x
            if button.position_px ~= nil then
                base_x = (button.position_px + x_offset_px) * scale_w
            else
                base_x = (button.position + x_offset) * window_width
            end
            
            if scale_mode == 0 then
                x_pos = base_x * image_scale
            elseif scale_mode == 1 and button.group and button.group ~= "" and group_first_positions[button.group] then
                local group_info = group_first_positions[button.group]
                local offset_from_first = base_x - group_info.first_x
                x_pos = group_info.first_x + (offset_from_first * image_scale)
            else
                x_pos = base_x
            end
            
            if lock_y_position then
                local base_y
                if button.position_y_px ~= nil then
                    base_y = button.position_y_px + y_offset_px
                else
                    base_y = ((button.position_y or 0.15) + y_offset) * window_height
                end
                local original_height = button.width or 32
                if button.use_icon and button.keep_icon_ratio then
                    original_height = ButtonRenderer.IconFrame(button, original_height)
                end
                local _, own_height = ButtonRenderer.BoxSize(button)
                original_height = own_height or original_height
                local scaled_height = original_height * image_scale
                local height_diff = original_height - scaled_height
                y_pos = base_y + (height_diff / 2)
            else
                if button.position_y_px ~= nil then
                    y_pos = (button.position_y_px + y_offset_px) * (scale_h ~= 0 and scale_h or 1)
                else
                    y_pos = ((button.position_y or 0.15) + y_offset) * window_height
                end
            end
            
            r.ImGui_SetCursorPosX(ctx, x_pos)
            r.ImGui_SetCursorPosY(ctx, y_pos)
            
            local toggle_state = nil
            if button.show_toggle_state then
                if button.is_group_visibility_toggle then
                    toggle_state = button.toggle_state and 1 or 0
                elseif button.left_click and button.left_click.command then
                    local command_id = button.left_click.command
                    
                    if type(command_id) == "string" then
                        command_id = r.NamedCommandLookup(command_id)
                    end
                    
                    if command_id and command_id ~= 0 then
                        -- Check if it's a MIDI editor command
                        local cmd_type = button.left_click.type
                        if cmd_type == 1 then
                            -- MIDI Editor command
                            local editor = r.MIDIEditor_GetActive()
                            if editor then
                                toggle_state = r.GetToggleCommandStateEx(32060, command_id)
                            end
                        else
                            -- Main action
                            toggle_state = r.GetToggleCommandState(command_id)
                        end
                    end
                end
            end
            
            -- Apply transparency to custom buttons if enabled
            -- If toggle state is ON and toggle colors are defined, use toggle colors
            local btn_color, btn_hover_color, btn_active_color
            
            if toggle_state == 1 and BC(button, "toggle_on_color") then
                -- Toggle is ON - use toggle_on_color
                btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color"), settings, button)
                btn_hover_color = ApplyButtonTransparency(BC(button, "toggle_on_color"), settings, button)
                btn_active_color = ApplyButtonTransparency(BC(button, "toggle_on_color"), settings, button)
            elseif toggle_state == 0 and BC(button, "toggle_off_color") then
                -- Toggle is OFF - use toggle_off_color
                btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color"), settings, button)
                btn_hover_color = ApplyButtonTransparency(BC(button, "toggle_off_color"), settings, button)
                btn_active_color = ApplyButtonTransparency(BC(button, "toggle_off_color"), settings, button)
            else
                -- No toggle state or no toggle colors defined - use normal colors
                btn_color = ApplyButtonTransparency(BC(button, "color"), settings, button)
                btn_hover_color = ApplyButtonTransparency(BC(button, "hover_color"), settings, button)
                btn_active_color = ApplyButtonTransparency(BC(button, "active_color"), settings, button)
            end
            
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), BC(button, "text_color"))
            
            local style_var_count = 0
            if button.rounding then
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), button.rounding)
                style_var_count = style_var_count + 1
            end
            
            -- Handle border: show_border=false always overrides border_thickness
            local border_for_button = (button.show_border ~= false) and 1 or 0
            if border_for_button == 0 then
                -- show_border is false, force border to 0
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
                style_var_count = style_var_count + 1
            elseif button.border_thickness then
                -- show_border is true and border_thickness is set
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), button.border_thickness)
                style_var_count = style_var_count + 1
            end
            local draw_w = button.width
            local draw_h = button.height
            if scale_sizes and draw_w and draw_w > 0 then
                draw_w = math.max(1, math.floor(draw_w * scale_w))
            end
            if scale_sizes and draw_h and draw_h > 0 then
                draw_h = math.max(1, math.floor(draw_h * scale_h))
            end
            if draw_w and draw_w > 0 then
                draw_w = math.max(1, math.floor(draw_w * image_scale))
            end
            if draw_h and draw_h > 0 then
                draw_h = math.max(1, math.floor(draw_h * image_scale))
            end
            local box_w, box_h = ButtonRenderer.BoxSize(button, (scale_sizes and scale_w or 1) * image_scale, (scale_sizes and scale_h or 1) * image_scale)

            -- a decor element: drawn by decor.lua, no click, no colours of a button
            if button.decor and Decor and Decor.Kind(button.decor) then
                local kind_w, kind_h = Decor.DefaultSize(button.decor)
                local dw = (draw_w and draw_w > 0) and draw_w or math.max(1, math.floor(kind_w * image_scale))
                local dh = (draw_h and draw_h > 0) and draw_h or math.max(1, math.floor(kind_h * image_scale))
                local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                local cur_x, cur_y = r.ImGui_GetCursorPos(ctx)
                local dx1, dy1 = win_x + cur_x, win_y + cur_y
                local pal = (button.decor_theme ~= false) and THEME or nil
                Decor.Draw(ctx, r.ImGui_GetWindowDrawList(ctx), dx1, dy1, dx1 + dw, dy1 + dh, button, pal)
                r.ImGui_Dummy(ctx, dw, dh)
                if edit_mode then
                    decor_edit(ctx, i, button, custom_buttons, settings, scale_w, scale_h, snap, grid_px)
                end
                r.ImGui_PopStyleColor(ctx, 4)
                if style_var_count > 0 then
                    r.ImGui_PopStyleVar(ctx, style_var_count)
                end
                if font_pushed then
                    r.ImGui_PopFont(ctx)
                end
                goto continue_button_loop
            end

            if button.use_image and button.image_path then
                if not r.ImGui_ValidatePtr(ButtonRenderer.image_cache[button.image_path], 'ImGui_Image*') then
                    if r.file_exists(button.image_path) then
                        local ok, img = pcall(r.ImGui_CreateImage, button.image_path)
                        if ok and r.ImGui_ValidatePtr(img, 'ImGui_Image*') then
                            ButtonRenderer.image_cache[button.image_path] = img
                        else
                            button.use_image = false
                            button.image_path = nil
                        end
                    else
                        button.use_image = false
                        button.image_path = nil
                    end
                end
                button.image = ButtonRenderer.image_cache[button.image_path]
            
                if button.image_only then
                    local has_image = r.ImGui_ValidatePtr(button.image, 'ImGui_Image*')
                    local display_w, display_h
                    
                    if has_image then
                        local img_w, img_h = r.ImGui_Image_GetSize(button.image)
                        if img_w > 0 and img_h > 0 then
                            local base_scale = (draw_w and draw_w > 0) and (draw_w / img_w) or 1.0
                            display_w = img_w * base_scale
                            display_h = img_h * base_scale
                        else
                            local fallback_size = (draw_w and draw_w > 0) and draw_w or 32
                            display_w = fallback_size
                            display_h = fallback_size
                        end
                    else
                        display_w = draw_w or 32
                        display_h = draw_h or 32
                    end
                    
                    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                    local cursor_x, cursor_y = r.ImGui_GetCursorPos(ctx)
                    local img_x1 = win_x + cursor_x
                    local img_y1 = win_y + cursor_y
                    local img_x2 = img_x1 + display_w
                    local img_y2 = img_y1 + display_h
                    
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    local rounding = button.rounding or 0
                    
                    if has_image then
                        local tint_col = 0xFFFFFFFF
                        if button.use_image_tinting then
                            tint_col = BC(button, "image_tint_normal") or 0xFFFFFFFF
                        end
                        r.ImGui_DrawList_AddImageRounded(dl, button.image, img_x1, img_y1, img_x2, img_y2, 0, 0, 1, 1, tint_col, rounding)
                    else
                        local fill_col = BC(button, "color") or 0x444444FF
                        r.ImGui_DrawList_AddRectFilled(dl, img_x1, img_y1, img_x2, img_y2, fill_col, rounding)
                    end
                    
                    if button.show_border ~= false then
                        local col = BC(button, "border_color") or 0xFFFFFFFF
                        local thickness = button.border_thickness or 1.0
                        r.ImGui_DrawList_AddRect(dl, img_x1, img_y1, img_x2, img_y2, col, rounding, nil, thickness)
                    end
                    
                    local show_text = button.show_text_with_icon
                    if show_text and button.name and button.name ~= "" then
                        local text_pos = button.text_position or "overlay"
                        local display_text = button.name
                        local vertical = button.vertical_text
                        local text_w, text_h
                        if vertical then
                            text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                        else
                            text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                        end
                        local text_x, text_y
                        local padding = 4
                        
                        if text_pos == "overlay" or text_pos == "center" then
                            text_x = img_x1 + (display_w - text_w) * 0.5
                            text_y = img_y1 + (display_h - text_h) * 0.5
                        elseif text_pos == "overlay_top" or text_pos == "top" then
                            text_x = img_x1 + (display_w - text_w) * 0.5
                            text_y = img_y1 + padding
                        elseif text_pos == "overlay_bottom" or text_pos == "bottom" then
                            text_x = img_x1 + (display_w - text_w) * 0.5
                            text_y = img_y2 - text_h - padding
                        elseif text_pos == "left" then
                            text_x = img_x1 + padding
                            text_y = img_y1 + (display_h - text_h) * 0.5
                        elseif text_pos == "right" then
                            text_x = img_x2 - text_w - padding
                            text_y = img_y1 + (display_h - text_h) * 0.5
                        else
                            text_x = img_x1 + (display_w - text_w) * 0.5
                            text_y = img_y1 + (display_h - text_h) * 0.5
                        end
                        
                        DrawTextWithVertical(dl, ctx, text_x, text_y, BC(button, "text_color") or 0xFFFFFFFF, display_text, vertical, text_w, text_h)
                    end
                    
                    r.ImGui_Dummy(ctx, display_w, display_h)
                    
                    if edit_mode then
                        local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                        local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                        local dl_edit = r.ImGui_GetWindowDrawList(ctx)
                        r.ImGui_DrawList_AddRect(dl_edit, min_x, min_y, max_x, max_y, 0xFF8800AA)
                        r.ImGui_DrawList_AddRectFilled(dl_edit, min_x, min_y, max_x, max_y, 0xFF880022)
                        local mx, my = r.ImGui_GetMousePos(ctx)
                        local inside = (mx >= min_x and mx <= max_x and my >= min_y and my <= max_y)
                        if r.ImGui_IsMouseClicked(ctx, 0) and inside then
                            ButtonRenderer.drag_active_index = i
                            ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                            ButtonRenderer.drag_moved = false
                        end
                        if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseDown(ctx, 0) then
                            local ww, wh = r.ImGui_GetWindowSize(ctx)
                            local dx = mx - (ButtonRenderer.last_mx or mx)
                            local dy = my - (ButtonRenderer.last_my or my)
                            if snap then
                                local snap_mode_local = settings and settings.edit_snap_mode or "step"
                                if snap_mode_local == "step" then
                                    dx = round_to_grid(dx, grid_px) - round_to_grid(0, grid_px)
                                    dy = round_to_grid(dy, grid_px) - round_to_grid(0, grid_px)
                                elseif snap_mode_local == "magnetic" then
                                    local wx, wy = r.ImGui_GetWindowPos(ctx)
                                    local elem_x = min_x - wx
                                    local elem_y = min_y - wy
                                    local new_elem_x = elem_x + dx
                                    local new_elem_y = elem_y + dy
                                    local snapped_x = math.floor((new_elem_x + grid_px/2) / grid_px) * grid_px
                                    local snapped_y = math.floor((new_elem_y + grid_px/2) / grid_px) * grid_px
                                    dx = snapped_x - elem_x
                                    dy = snapped_y - elem_y
                                end
                            end
                            if dx ~= 0 or dy ~= 0 then
                                local dx_ref = dx / (scale_w ~= 0 and scale_w or 1)
                                local dy_ref = dy / (scale_h ~= 0 and scale_h or 1)
                                local clamp_w = ww / (scale_w ~= 0 and scale_w or 1)
                                local clamp_h = wh / (scale_h ~= 0 and scale_h or 1)
                                
                                if button.group and button.group ~= "" then
                                    for _,b in ipairs(custom_buttons.buttons) do
                                        if b.group == button.group then
                                            if b.position_px == nil and b.position ~= nil then
                                                b.position_px = math.floor(b.position * clamp_w)
                                            end
                                            if b.position_y_px == nil and b.position_y ~= nil then
                                                b.position_y_px = math.floor((b.position_y or 0.15) * clamp_h)
                                            end
                                            b.position_px = math.max(0, math.min(clamp_w, (b.position_px or 0) + dx_ref))
                                            b.position_y_px = math.max(-100, math.min(clamp_h, (b.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                            b.position = b.position_px / clamp_w
                                            b.position_y = b.position_y_px / clamp_h
                                        end
                                    end
                                else
                                    if button.position_px == nil and button.position ~= nil then
                                        button.position_px = math.floor(button.position * clamp_w)
                                    end
                                    if button.position_y_px == nil and button.position_y ~= nil then
                                        button.position_y_px = math.floor((button.position_y or 0.15) * clamp_h)
                                    end
                                    button.position_px = math.max(0, math.min(clamp_w, (button.position_px or 0) + dx_ref))
                                    button.position_y_px = math.max(-100, math.min(clamp_h, (button.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                    button.position = button.position_px / clamp_w
                                    button.position_y = button.position_y_px / clamp_h
                                end
                                ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                                ButtonRenderer.drag_moved = true
                            end
                        end
                        if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseReleased(ctx, 0) then
                            ButtonRenderer.drag_active_index = nil
                            ButtonRenderer.last_mx, ButtonRenderer.last_my = nil, nil
                            if ButtonRenderer.drag_moved then
                                if custom_buttons and custom_buttons.SaveCurrentButtons then
                                    custom_buttons.SaveCurrentButtons()
                                end
                                ButtonRenderer.drag_moved = false
                            end
                        end
                    end
                    
                    r.ImGui_PopStyleColor(ctx, 4)
                    if style_var_count > 0 then
                        r.ImGui_PopStyleVar(ctx, style_var_count)
                    end
                    if font_pushed then
                        r.ImGui_PopFont(ctx)
                    end
                    goto continue_button_loop
                end
            
                if r.ImGui_ValidatePtr(button.image, 'ImGui_Image*') then
                    local img_w, img_h = r.ImGui_Image_GetSize(button.image)
                    
                    local display_w, display_h
                    
                    if img_w > 0 and img_h > 0 then
                        local base_scale = (draw_w and draw_w > 0) and (draw_w / img_w) or 1.0
                        display_w = img_w * base_scale
                        display_h = img_h * base_scale
                    else
                        local fallback_size = (draw_w and draw_w > 0) and draw_w or 32
                        display_w = fallback_size
                        display_h = fallback_size
                    end
                    
                    if box_w or box_h then
                        ButtonRenderer.DrawBoxed(ctx, i, button, button.image, display_w, display_h, 1, box_w, box_h, toggle_state, edit_mode, settings)
                    elseif button.show_text_with_icon and button.name and button.name ~= "" then
                        local text_pos = button.text_position or "right"
                        local image_padding = (button.show_border ~= false) and 4 or 0
                        local text_w, text_h = GetMaxStateTextWidth(ctx, button)
                        
                        local btn_color, btn_hover_color, btn_active_color
                        if button.show_toggle_state and toggle_state ~= nil then
                            if toggle_state == 1 then
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                            else
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                            end
                            btn_hover_color = btn_color
                            btn_active_color = btn_color
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "color"), settings, button)
                            btn_hover_color = ApplyButtonTransparency(BC(button, "hover_color"), settings, button)
                            btn_active_color = ApplyButtonTransparency(BC(button, "active_color"), settings, button)
                        end
                        
                        if text_pos == "left" or text_pos == "right" then
                            local separator_width = (button.show_border ~= false) and 12 or 4
                            local padding = 8
                            local total_width = image_padding + display_w + separator_width + text_w + padding
                            
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), BC(button, "text_color"))
                            
                            local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                            local clicked = r.ImGui_Button(ctx, "##btn" .. i, total_width, display_h)
                            
                            local is_hovered = r.ImGui_IsItemHovered(ctx)
                            local is_active = r.ImGui_IsItemActive(ctx)
                            local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                            local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                            
                            local tint_col = 0xFFFFFFFF
                            if button.use_image_tinting then
                                tint_col = GetImageTintColor(button, is_hovered, is_active, toggle_state)
                            end
                            
                            local display_text = button.name
                            if button.use_state_text then
                                display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                            end
                            
                            if text_pos == "left" then
                                local text_offset = (button.show_border ~= false) and 12 or 4
                                r.ImGui_SetCursorPos(ctx, cursorX + padding, cursorY + (display_h - r.ImGui_GetTextLineHeight(ctx)) * 0.5)
                                r.ImGui_Text(ctx, display_text)
                                
                                local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                                local img_x1 = win_x + cursorX + text_w + text_offset
                                local img_y1 = win_y + cursorY
                                local img_x2 = img_x1 + display_w
                                local img_y2 = img_y1 + display_h
                                
                                local dl = r.ImGui_GetWindowDrawList(ctx)
                                local rounding = button.rounding or 0
                                r.ImGui_DrawList_AddImageRounded(dl, button.image, img_x1, img_y1, img_x2, img_y2, 0, 0, 1, 1, tint_col, rounding)
                                
                                if button.show_border ~= false then
                                    local separator_x = win_x + cursorX + text_w + 6
                                    local separator_y1 = win_y + cursorY + 2
                                    local separator_y2 = win_y + cursorY + display_h - 2
                                    local sep_color = BC(button, "border_color") or 0xFFFFFFFF
                                    local thickness = button.border_thickness or 1.0
                                    r.ImGui_DrawList_AddLine(dl, separator_x, separator_y1, separator_x, separator_y2, sep_color, thickness)
                                end
                            else
                                local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                                local img_x1 = win_x + cursorX + image_padding
                                local img_y1 = win_y + cursorY
                                local img_x2 = img_x1 + display_w
                                local img_y2 = img_y1 + display_h
                                
                                local dl = r.ImGui_GetWindowDrawList(ctx)
                                local rounding = button.rounding or 0
                                r.ImGui_DrawList_AddImageRounded(dl, button.image, img_x1, img_y1, img_x2, img_y2, 0, 0, 1, 1, tint_col, rounding)
                                
                                local text_offset = (button.show_border ~= false) and 12 or 4
                                r.ImGui_SetCursorPos(ctx, cursorX + image_padding + display_w + text_offset, cursorY + (display_h - r.ImGui_GetTextLineHeight(ctx)) * 0.5)
                                r.ImGui_Text(ctx, display_text)
                                
                                if button.show_border ~= false then
                                    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                                    local separator_x = win_x + cursorX + image_padding + display_w + 6
                                    local separator_y1 = win_y + cursorY + 2
                                    local separator_y2 = win_y + cursorY + display_h - 2
                                    local dl = r.ImGui_GetWindowDrawList(ctx)
                                    local sep_color = BC(button, "border_color") or 0xFFFFFFFF
                                    local thickness = button.border_thickness or 1.0
                                    r.ImGui_DrawList_AddLine(dl, separator_x, separator_y1, separator_x, separator_y2, sep_color, thickness)
                                end
                            end
                            
                            r.ImGui_PopStyleColor(ctx, 4)
                            
                            if clicked and not edit_mode and not button.click_through then
                                ExecuteButtonAction(ctx, button)
                            end
                            
                            if button.show_border ~= false then
                                local dl = r.ImGui_GetWindowDrawList(ctx)
                                local col = BC(button, "border_color") or 0xFFFFFFFF
                                local thickness = button.border_thickness or 1.0
                                r.ImGui_DrawList_AddRect(dl, button_min_x, button_min_y, button_max_x, button_max_y, col, button.rounding or 0, nil, thickness)
                            end
                            
                        elseif text_pos == "bottom" or text_pos == "top" then
                            local total_width = math.max(display_w, text_w) + image_padding * 2
                            local total_height = display_h + text_h + 4
                            
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), BC(button, "text_color"))
                            
                            local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                            local clicked = r.ImGui_Button(ctx, "##btn" .. i, total_width, total_height)
                            
                            local is_hovered2 = r.ImGui_IsItemHovered(ctx)
                            local is_active2 = r.ImGui_IsItemActive(ctx)
                            local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                            local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                            
                            local tint_col2 = 0xFFFFFFFF
                            if button.use_image_tinting then
                                tint_col2 = GetImageTintColor(button, is_hovered2, is_active2, toggle_state)
                            end
                            
                            local display_text2 = button.name
                            if button.use_state_text then
                                display_text2 = GetStateText(button, is_hovered2, is_active2, toggle_state)
                            end
                            
                            local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                            local dl = r.ImGui_GetWindowDrawList(ctx)
                            local rounding = button.rounding or 0
                            
                            if text_pos == "top" then
                                r.ImGui_SetCursorPos(ctx, cursorX + (total_width - text_w) * 0.5, cursorY + 2)
                                r.ImGui_Text(ctx, display_text2)
                                
                                local img_x1 = win_x + cursorX + (total_width - display_w) * 0.5
                                local img_y1 = win_y + cursorY + text_h + 2
                                local img_x2 = img_x1 + display_w
                                local img_y2 = img_y1 + display_h
                                r.ImGui_DrawList_AddImageRounded(dl, button.image, img_x1, img_y1, img_x2, img_y2, 0, 0, 1, 1, tint_col2, rounding)
                            else
                                local img_x1 = win_x + cursorX + (total_width - display_w) * 0.5
                                local img_y1 = win_y + cursorY
                                local img_x2 = img_x1 + display_w
                                local img_y2 = img_y1 + display_h
                                r.ImGui_DrawList_AddImageRounded(dl, button.image, img_x1, img_y1, img_x2, img_y2, 0, 0, 1, 1, tint_col2, rounding)
                                r.ImGui_SetCursorPos(ctx, cursorX + (total_width - text_w) * 0.5, cursorY + display_h + 2)
                                r.ImGui_Text(ctx, display_text2)
                            end
                            
                            r.ImGui_PopStyleColor(ctx, 4)
                            
                            if clicked and not edit_mode and not button.click_through then
                                ExecuteButtonAction(ctx, button)
                            end
                            
                            if button.show_border ~= false then
                                local dl = r.ImGui_GetWindowDrawList(ctx)
                                local col = BC(button, "border_color") or 0xFFFFFFFF
                                local thickness = button.border_thickness or 1.0
                                r.ImGui_DrawList_AddRect(dl, button_min_x, button_min_y, button_max_x, button_max_y, col, button.rounding or 0, nil, thickness)
                            end
                            
                        elseif text_pos:match("^overlay") then
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
                            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
                            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
                            
                            local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                            local clicked = r.ImGui_Button(ctx, "##btn" .. i, display_w, display_h)
                            
                            local is_hovered = r.ImGui_IsItemHovered(ctx)
                            local is_active = r.ImGui_IsItemActive(ctx)
                            
                            local tint_col = 0xFFFFFFFF
                            if button.use_image_tinting then
                                tint_col = GetImageTintColor(button, is_hovered, is_active, toggle_state)
                            end
                            
                            local display_text = button.name
                            if button.use_state_text then
                                display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                            end
                            
                            local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                            local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                            
                            local dl = r.ImGui_GetWindowDrawList(ctx)
                            local rounding = button.rounding or 0
                            r.ImGui_DrawList_AddImageRounded(dl, button.image, button_min_x, button_min_y, button_max_x, button_max_y, 0, 0, 1, 1, tint_col, rounding)
                            
                            local vertical = button.vertical_text
                            local text_w_actual, text_h_actual
                            if vertical then
                                text_w_actual, text_h_actual = CalcVerticalTextSize(ctx, display_text)
                            else
                                text_w_actual, text_h_actual = r.ImGui_CalcTextSize(ctx, display_text)
                            end
                            local text_x, text_y
                            
                            if text_pos == "overlay" then
                                text_x = button_min_x + (display_w - text_w_actual) * 0.5
                                text_y = button_min_y + (display_h - text_h_actual) * 0.5
                            elseif text_pos == "overlay_bottom" then
                                text_x = button_min_x + (display_w - text_w_actual) * 0.5
                                text_y = button_min_y + display_h - text_h_actual - 5
                            elseif text_pos == "overlay_top" then
                                text_x = button_min_x + (display_w - text_w_actual) * 0.5
                                text_y = button_min_y + 5
                            end
                            
                            DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), display_text, vertical, text_w_actual, text_h_actual)
                            
                            r.ImGui_PopStyleVar(ctx)
                            r.ImGui_PopStyleColor(ctx, 3)
                            
                            if clicked and not edit_mode and not button.click_through then
                                ExecuteButtonAction(ctx, button)
                            end
                            
                            if button.show_border ~= false then
                                local dl = r.ImGui_GetWindowDrawList(ctx)
                                local col = BC(button, "border_color") or 0xFFFFFFFF
                                local thickness = button.border_thickness or 1.0
                                r.ImGui_DrawList_AddRect(dl, button_min_x, button_min_y, button_max_x, button_max_y, col, button.rounding or 0, nil, thickness)
                            end
                        end
                        
                        if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                            local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                            local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                            local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                            local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                            if (tip and tip ~= "") or (alt_tip and alt_tip ~= "") or (shift_tip and shift_tip ~= "") or (ctrl_tip and ctrl_tip ~= "") then
                                local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                                r.ImGui_BeginTooltip(ctx)
                                if tip and tip ~= "" then
                                    r.ImGui_Text(ctx, tostring(tip))
                                end
                                if alt_tip and alt_tip ~= "" then
                                    r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                                end
                                if shift_tip and shift_tip ~= "" then
                                    r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                                end
                                if ctrl_tip and ctrl_tip ~= "" then
                                    r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                                end
                                if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                                    r.ImGui_Separator(ctx)
                                    r.ImGui_Text(ctx, "Right-click for menu")
                                end
                                r.ImGui_EndTooltip(ctx)
                                PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                            end
                        end
                        
                        if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                            r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                        end
                    else
                        local btn_color, btn_hover_color, btn_active_color
                        if button.show_toggle_state and toggle_state ~= nil then
                            if toggle_state == 1 then
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                            else
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                            end
                            btn_hover_color = btn_color
                            btn_active_color = btn_color
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "color"), settings, button)
                            btn_hover_color = ApplyButtonTransparency(BC(button, "hover_color"), settings, button)
                            btn_active_color = ApplyButtonTransparency(BC(button, "active_color"), settings, button)
                        end
                        
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
                        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
                        
                        local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                        local clicked = r.ImGui_Button(ctx, "##btn" .. i, display_w, display_h)
                        
                        local is_hovered = r.ImGui_IsItemHovered(ctx)
                        local is_active = r.ImGui_IsItemActive(ctx)
                        
                        local tint_col = 0xFFFFFFFF
                        if button.use_image_tinting then
                            tint_col = GetImageTintColor(button, is_hovered, is_active, toggle_state)
                        end
                        
                        local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                        local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                        
                        local dl = r.ImGui_GetWindowDrawList(ctx)
                        local rounding = button.rounding or 0
                        r.ImGui_DrawList_AddImageRounded(dl, button.image, button_min_x, button_min_y, button_max_x, button_max_y, 0, 0, 1, 1, tint_col, rounding)
                        
                        r.ImGui_PopStyleVar(ctx)
                        r.ImGui_PopStyleColor(ctx, 3)
                        
                        if clicked and not edit_mode and not button.click_through then
                            ExecuteButtonAction(ctx, button)
                        end
                        
                        if button.show_border ~= false then
                            local dl = r.ImGui_GetWindowDrawList(ctx)
                            local col = BC(button, "border_color") or 0xFFFFFFFF
                            local thickness = button.border_thickness or 1.0
                            r.ImGui_DrawList_AddRect(dl, button_min_x, button_min_y, button_max_x, button_max_y, col, button.rounding or 0, nil, thickness)
                        end

                        if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                            local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                            local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                            local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                            local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                            if (tip and tip ~= "") or (alt_tip and alt_tip ~= "") or (shift_tip and shift_tip ~= "") or (ctrl_tip and ctrl_tip ~= "") then
                                local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                                r.ImGui_BeginTooltip(ctx)
                                if tip and tip ~= "" then
                                    r.ImGui_Text(ctx, tostring(tip))
                                end
                                if alt_tip and alt_tip ~= "" then
                                    r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                                end
                                if shift_tip and shift_tip ~= "" then
                                    r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                                end
                                if ctrl_tip and ctrl_tip ~= "" then
                                    r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                                end
                                if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                                    r.ImGui_Separator(ctx)
                                    r.ImGui_Text(ctx, "Right-click for menu")
                                end
                                r.ImGui_EndTooltip(ctx)
                                PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                            end
                        end
                        
                        if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                            r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                        end
                    end
                end
            elseif button.use_icon and button.icon_name then
                if not r.ImGui_ValidatePtr(ButtonRenderer.image_cache[button.icon_name], 'ImGui_Image*') then
                    local icon_path
                    if button.icon_name:match("^/") or button.icon_name:match("^[A-Za-z]:") then
                        icon_path = button.icon_name
                    else
                        icon_path = resource_path .. "/Data/toolbar_icons/" .. button.icon_name
                    end
                    if r.file_exists(icon_path) then
                        local ok, img = pcall(r.ImGui_CreateImage, icon_path)
                        if ok and r.ImGui_ValidatePtr(img, 'ImGui_Image*') then
                            ButtonRenderer.image_cache[button.icon_name] = img
                        else
                            button.use_icon = false
                            button.icon_name = nil
                        end
                    else
                        button.use_icon = false
                        button.icon_name = nil
                    end
                end
                button.icon = ButtonRenderer.image_cache[button.icon_name]
            
                if r.ImGui_ValidatePtr(button.icon, 'ImGui_Image*') then
                    if button.image_only then
                        local icon_size = draw_w or 32
                        local icon_h, uv_step = ButtonRenderer.IconFrame(button, icon_size)
                        
                        local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                        local cursor_x, cursor_y = r.ImGui_GetCursorPos(ctx)
                        local img_x1 = win_x + cursor_x
                        local img_y1 = win_y + cursor_y
                        local img_x2 = img_x1 + icon_size
                        local img_y2 = img_y1 + icon_h
                        
                        local dl = r.ImGui_GetWindowDrawList(ctx)
                        local rounding = button.rounding or 0
                        
                        local uv_x = 0
                        local uv_w = uv_step
                        local tint_col = 0xFFFFFFFF
                        
                        if button.use_image_tinting then
                            tint_col = BC(button, "image_tint_normal") or 0xFFFFFFFF
                        end
                        
                        r.ImGui_DrawList_AddImage(dl, button.icon, img_x1, img_y1, img_x2, img_y2, uv_x, 0, uv_x + uv_w, 1, tint_col)
                        
                        if button.show_border ~= false then
                            local col = BC(button, "border_color") or 0xFFFFFFFF
                            local thickness = button.border_thickness or 1.0
                            r.ImGui_DrawList_AddRect(dl, img_x1, img_y1, img_x2, img_y2, col, rounding, nil, thickness)
                        end
                        
                        local show_text = button.show_text_with_icon
                        if show_text and button.name and button.name ~= "" then
                            local text_pos = button.text_position or "overlay"
                            local display_text = button.name
                            local vertical = button.vertical_text
                            local text_w, text_h
                            if vertical then
                                text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                            else
                                text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                            end
                            local text_x, text_y
                            local padding = 4
                            
                            if text_pos == "overlay" or text_pos == "center" then
                                text_x = img_x1 + (icon_size - text_w) * 0.5
                                text_y = img_y1 + (icon_h - text_h) * 0.5
                            elseif text_pos == "overlay_top" or text_pos == "top" then
                                text_x = img_x1 + (icon_size - text_w) * 0.5
                                text_y = img_y1 + padding
                            elseif text_pos == "overlay_bottom" or text_pos == "bottom" then
                                text_x = img_x1 + (icon_size - text_w) * 0.5
                                text_y = img_y2 - text_h - padding
                            elseif text_pos == "left" then
                                text_x = img_x1 + padding
                                text_y = img_y1 + (icon_h - text_h) * 0.5
                            elseif text_pos == "right" then
                                text_x = img_x2 - text_w - padding
                                text_y = img_y1 + (icon_h - text_h) * 0.5
                            else
                                text_x = img_x1 + (icon_size - text_w) * 0.5
                                text_y = img_y1 + (icon_h - text_h) * 0.5
                            end
                            
                            DrawTextWithVertical(dl, ctx, text_x, text_y, BC(button, "text_color") or 0xFFFFFFFF, display_text, vertical, text_w, text_h)
                        end
                        
                        r.ImGui_Dummy(ctx, icon_size, icon_h)
                        
                        if edit_mode then
                            local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                            local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                            local dl_edit = r.ImGui_GetWindowDrawList(ctx)
                            r.ImGui_DrawList_AddRect(dl_edit, min_x, min_y, max_x, max_y, 0xFF8800AA)
                            r.ImGui_DrawList_AddRectFilled(dl_edit, min_x, min_y, max_x, max_y, 0xFF880022)
                            local mx, my = r.ImGui_GetMousePos(ctx)
                            local inside = (mx >= min_x and mx <= max_x and my >= min_y and my <= max_y)
                            if r.ImGui_IsMouseClicked(ctx, 0) and inside then
                                ButtonRenderer.drag_active_index = i
                                ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                                ButtonRenderer.drag_moved = false
                            end
                            if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseDown(ctx, 0) then
                                local ww, wh = r.ImGui_GetWindowSize(ctx)
                                local dx = mx - (ButtonRenderer.last_mx or mx)
                                local dy = my - (ButtonRenderer.last_my or my)
                                if snap then
                                    local snap_mode_local = settings and settings.edit_snap_mode or "step"
                                    if snap_mode_local == "step" then
                                        dx = round_to_grid(dx, grid_px) - round_to_grid(0, grid_px)
                                        dy = round_to_grid(dy, grid_px) - round_to_grid(0, grid_px)
                                    elseif snap_mode_local == "magnetic" then
                                        local wx, wy = r.ImGui_GetWindowPos(ctx)
                                        local elem_x = min_x - wx
                                        local elem_y = min_y - wy
                                        local new_elem_x = elem_x + dx
                                        local new_elem_y = elem_y + dy
                                        local snapped_x = math.floor((new_elem_x + grid_px/2) / grid_px) * grid_px
                                        local snapped_y = math.floor((new_elem_y + grid_px/2) / grid_px) * grid_px
                                        dx = snapped_x - elem_x
                                        dy = snapped_y - elem_y
                                    end
                                end
                                if dx ~= 0 or dy ~= 0 then
                                    local dx_ref = dx / (scale_w ~= 0 and scale_w or 1)
                                    local dy_ref = dy / (scale_h ~= 0 and scale_h or 1)
                                    local clamp_w = ww / (scale_w ~= 0 and scale_w or 1)
                                    local clamp_h = wh / (scale_h ~= 0 and scale_h or 1)
                                    if button.group and button.group ~= "" then
                                        for _,b in ipairs(custom_buttons.buttons) do
                                            if b.group == button.group then
                                                if b.position_px == nil and b.position ~= nil then b.position_px = math.floor(b.position * clamp_w) end
                                                if b.position_y_px == nil and b.position_y ~= nil then b.position_y_px = math.floor((b.position_y or 0.15) * clamp_h) end
                                                b.position_px = math.max(0, math.min(clamp_w, (b.position_px or 0) + dx_ref))
                                                b.position_y_px = math.max(-100, math.min(clamp_h, (b.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                                b.position = b.position_px / clamp_w
                                                b.position_y = b.position_y_px / clamp_h
                                            end
                                        end
                                    else
                                        if button.position_px == nil and button.position ~= nil then button.position_px = math.floor(button.position * clamp_w) end
                                        if button.position_y_px == nil and button.position_y ~= nil then button.position_y_px = math.floor((button.position_y or 0.15) * clamp_h) end
                                        button.position_px = math.max(0, math.min(clamp_w, (button.position_px or 0) + dx_ref))
                                        button.position_y_px = math.max(-100, math.min(clamp_h, (button.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                        button.position = button.position_px / clamp_w
                                        button.position_y = button.position_y_px / clamp_h
                                    end
                                    ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                                    ButtonRenderer.drag_moved = true
                                end
                            end
                            if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseReleased(ctx, 0) then
                                ButtonRenderer.drag_active_index = nil
                                ButtonRenderer.last_mx, ButtonRenderer.last_my = nil, nil
                                if ButtonRenderer.drag_moved then
                                    if custom_buttons and custom_buttons.SaveCurrentButtons then custom_buttons.SaveCurrentButtons() end
                                    ButtonRenderer.drag_moved = false
                                end
                            end
                        end
                        
                        r.ImGui_PopStyleColor(ctx, 4)
                        if style_var_count > 0 then
                            r.ImGui_PopStyleVar(ctx, style_var_count)
                        end
                        if font_pushed then
                            r.ImGui_PopFont(ctx)
                        end
                        goto continue_button_loop
                    end
                    
                    if box_w or box_h then
                        local pic_w = draw_w or 32
                        local pic_h, step = ButtonRenderer.IconFrame(button, pic_w)
                        ButtonRenderer.DrawBoxed(ctx, i, button, button.icon, pic_w, pic_h, step, box_w, box_h, toggle_state, edit_mode, settings)
                    elseif button.show_text_with_icon and button.name and button.name ~= "" then
                        local icon_size = draw_w or 32
                        local icon_h, uv_step = ButtonRenderer.IconFrame(button, icon_size)
                        local text_pos = button.text_position or "right"
                        local display_text = GetStateText(button, false, false, toggle_state)
                        local vertical = button.vertical_text
                        local text_w, text_h
                        if vertical then
                            text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                        else
                            text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                        end
                        local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                        local padding = 4
                        
                        local total_width, total_height
                        if text_pos == "left" or text_pos == "right" then
                            local separator_width = (button.show_border ~= false) and 12 or 4
                            total_width = icon_size + separator_width + text_w + padding * 2
                            total_height = icon_h
                            if icon_h ~= icon_size then total_height = math.max(icon_h, text_h + 4) end
                        elseif text_pos == "top" or text_pos == "bottom" then
                            total_width = math.max(icon_size, text_w) + padding * 2
                            total_height = icon_h + text_h + padding
                            if icon_h ~= icon_size then total_height = total_height + padding end
                        else
                            total_width = icon_size
                            total_height = icon_h
                        end
                        
                        local clicked = r.ImGui_Button(ctx, "##btn" .. i, total_width, total_height)
                        local is_hovered = r.ImGui_IsItemHovered(ctx)
                        local is_active = r.ImGui_IsItemActive(ctx)
                        local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                        local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                        
                        display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                        if vertical then
                            text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                        else
                            text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                        end
                        
                        local uv_x = 0
                        local uv_w = uv_step
                        local tint_col = 0xFFFFFFFF
                        
                        if not button.is_single_state_icon then
                            if toggle_state ~= nil and button.show_toggle_state then
                                uv_x = (toggle_state == 1) and uv_step * 2 or 0
                            else
                                if is_active then uv_x = uv_step * 2
                                elseif is_hovered then uv_x = uv_step end
                            end
                        end
                        
                        if button.use_image_tinting then
                            tint_col = GetImageTintColor(button, is_hovered, is_active, toggle_state)
                        end
                        
                        local dl = r.ImGui_GetWindowDrawList(ctx)
                        local icon_x, icon_y, text_x, text_y
                        
                        if text_pos == "right" then
                            icon_x = button_min_x + padding
                            icon_y = button_min_y + (total_height - icon_h) * 0.5
                            local separator_width = (button.show_border ~= false) and 12 or 4
                            text_x = icon_x + icon_size + separator_width
                            text_y = button_min_y + (total_height - text_h) * 0.5
                            if button.show_border ~= false then
                                local sep_x = icon_x + icon_size + 6
                                r.ImGui_DrawList_AddLine(dl, sep_x, button_min_y + 2, sep_x, button_max_y - 2, BC(button, "border_color") or 0xFFFFFFFF, button.border_thickness or 1.0)
                            end
                        elseif text_pos == "left" then
                            local separator_width = (button.show_border ~= false) and 12 or 4
                            text_x = button_min_x + padding
                            text_y = button_min_y + (total_height - text_h) * 0.5
                            icon_x = text_x + text_w + separator_width
                            icon_y = button_min_y + (total_height - icon_h) * 0.5
                            if button.show_border ~= false then
                                local sep_x = text_x + text_w + 6
                                r.ImGui_DrawList_AddLine(dl, sep_x, button_min_y + 2, sep_x, button_max_y - 2, BC(button, "border_color") or 0xFFFFFFFF, button.border_thickness or 1.0)
                            end
                        elseif text_pos == "top" then
                            text_x = button_min_x + (total_width - text_w) * 0.5
                            text_y = button_min_y + padding
                            icon_x = button_min_x + (total_width - icon_size) * 0.5
                            icon_y = text_y + text_h + padding
                        elseif text_pos == "bottom" then
                            icon_x = button_min_x + (total_width - icon_size) * 0.5
                            icon_y = button_min_y + padding
                            text_x = button_min_x + (total_width - text_w) * 0.5
                            text_y = icon_y + icon_h + padding
                        elseif text_pos:match("^overlay") then
                            icon_x = button_min_x
                            icon_y = button_min_y
                            if text_pos == "overlay" then
                                text_x = button_min_x + (icon_size - text_w) * 0.5
                                text_y = button_min_y + (icon_h - text_h) * 0.5
                            elseif text_pos == "overlay_bottom" then
                                text_x = button_min_x + (icon_size - text_w) * 0.5
                                text_y = button_max_y - text_h - 3
                            elseif text_pos == "overlay_top" then
                                text_x = button_min_x + (icon_size - text_w) * 0.5
                                text_y = button_min_y + 3
                            end
                        else
                            icon_x = button_min_x + padding
                            icon_y = button_min_y
                            text_x = icon_x + icon_size + 8
                            text_y = button_min_y + (icon_h - text_h) * 0.5
                        end
                        
                        r.ImGui_DrawList_AddImage(dl, button.icon, icon_x, icon_y, icon_x + icon_size, icon_y + icon_h, uv_x, 0, uv_x + uv_w, 1, tint_col)
                        DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), display_text, vertical, text_w, text_h)
                        
                        if clicked and not edit_mode and not button.click_through then
                            ExecuteButtonAction(ctx, button)
                        end

                        
                        if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                            local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                            local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                            local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                            local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                            if (tip and tip ~= "") or (alt_tip and alt_tip ~= "") or (shift_tip and shift_tip ~= "") or (ctrl_tip and ctrl_tip ~= "") then
                                local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                                r.ImGui_BeginTooltip(ctx)
                                if tip and tip ~= "" then
                                    r.ImGui_Text(ctx, tostring(tip))
                                end
                                if alt_tip and alt_tip ~= "" then
                                    r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                                end
                                if shift_tip and shift_tip ~= "" then
                                    r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                                end
                                if ctrl_tip and ctrl_tip ~= "" then
                                    r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                                end
                                if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                                    r.ImGui_Separator(ctx)
                                    r.ImGui_Text(ctx, "Right-click for menu")
                                end
                                r.ImGui_EndTooltip(ctx)
                                PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                            end
                        end
                        
                        if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                            r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                        end
                        
                        if button.show_border ~= false then
                            local col = BC(button, "border_color") or 0xFFFFFFFF
                            local thickness = button.border_thickness or 1.0
                            r.ImGui_DrawList_AddRect(dl, button_min_x, button_min_y, button_max_x, button_max_y, col, button.rounding or 0, nil, thickness)
                        end
                    else
                        -- Icon only (no text) - Use toggle state for UV coordinates if enabled
                        local btn_color, btn_hover_color, btn_active_color
                        if button.show_toggle_state and toggle_state ~= nil then
                            if toggle_state == 1 then
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                            else
                                btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                            end
                            btn_hover_color = btn_color
                            btn_active_color = btn_color
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "color"), settings, button)
                            btn_hover_color = ApplyButtonTransparency(BC(button, "hover_color"), settings, button)
                            btn_active_color = ApplyButtonTransparency(BC(button, "active_color"), settings, button)
                        end
                        
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_hover_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_active_color)
                        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
                        
                        local icon_size = draw_w or 32
                        local icon_h, uv_step = ButtonRenderer.IconFrame(button, icon_size)
                        local cursorX, cursorY = r.ImGui_GetCursorPos(ctx)
                        local clicked = r.ImGui_Button(ctx, "##btn" .. i, icon_size, icon_h)
                        
                        local is_hovered = r.ImGui_IsItemHovered(ctx)
                        local is_active = r.ImGui_IsItemActive(ctx)
                        local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                        local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                        
                        r.ImGui_SetCursorPos(ctx, cursorX, cursorY)
                        
                        local uv_x = 0
                        local uv_w = uv_step
                        local tint_col = 0xFFFFFFFF
                        
                        if not button.is_single_state_icon then
                            if toggle_state ~= nil and button.show_toggle_state then
                                if toggle_state == 1 then
                                    uv_x = uv_step * 2
                                else
                                    uv_x = 0
                                end
                            else
                                if is_active then
                                    uv_x = uv_step * 2
                                elseif is_hovered then
                                    uv_x = uv_step
                                end
                            end
                        end
                        
                        if button.use_image_tinting then
                            tint_col = GetImageTintColor(button, is_hovered, is_active, toggle_state)
                        end
                        
                        if button.use_image_tinting then
                            local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                            local scroll_x, scroll_y = r.ImGui_GetScrollX(ctx), r.ImGui_GetScrollY(ctx)
                            local img_x = win_x + cursorX - scroll_x
                            local img_y = win_y + cursorY - scroll_y
                            local dl = r.ImGui_GetWindowDrawList(ctx)
                            r.ImGui_DrawList_AddImage(dl, button.icon, img_x, img_y, img_x + icon_size, img_y + icon_h, uv_x, 0, uv_x + uv_w, 1, tint_col)
                            r.ImGui_Dummy(ctx, icon_size, icon_h)
                        elseif button.use_image_tinting then
                            r.ImGui_DrawList_AddImage(dl, button.icon, button_min_x, button_min_y, button_max_x, button_max_y, uv_x, 0, uv_x + uv_w, 1, tint_col)
                            r.ImGui_Dummy(ctx, icon_size, icon_h)
                        else
                            r.ImGui_Image(ctx, button.icon, icon_size, icon_h, uv_x, 0, uv_x + uv_w, 1)
                        end
                        
                        r.ImGui_PopStyleVar(ctx)
                        r.ImGui_PopStyleColor(ctx, 3)
                        
                        if clicked and not edit_mode and not button.click_through then
                            ExecuteButtonAction(ctx, button)
                        end
                        if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                            local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                            local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                            local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                            local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                            if (tip and tip ~= "") or (alt_tip and alt_tip ~= "") or (shift_tip and shift_tip ~= "") or (ctrl_tip and ctrl_tip ~= "") then
                                local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                                r.ImGui_BeginTooltip(ctx)
                                if tip and tip ~= "" then
                                    r.ImGui_Text(ctx, tostring(tip))
                                end
                                if alt_tip and alt_tip ~= "" then
                                    r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                                end
                                if shift_tip and shift_tip ~= "" then
                                    r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                                end
                                if ctrl_tip and ctrl_tip ~= "" then
                                    r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                                end
                                if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                                    r.ImGui_Separator(ctx)
                                    r.ImGui_Text(ctx, "Right-click for menu")
                                end
                                r.ImGui_EndTooltip(ctx)
                                PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                            end
                        end
                        
                        if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                            r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                        end
                        if button.show_border ~= false then
                            local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                            local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                            local dl = r.ImGui_GetWindowDrawList(ctx)
                            local col = BC(button, "border_color") or 0xFFFFFFFF
                            local thickness = button.border_thickness or 1.0
                            r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, col, button.rounding or 0, nil, thickness)
                        end
                    end
                else
                    button.use_icon = false
                    
                    local label = (button.name ~= "" and button.name or "EmptyButton") .. "##btn"..i
                    if r.ImGui_Button(ctx, label, draw_w) and not edit_mode then
                        ExecuteButtonAction(ctx, button)
                    end
                    if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                        local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                        local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                        local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                        local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                        if tip and tip ~= "" then
                            local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                            r.ImGui_BeginTooltip(ctx)
                            r.ImGui_Text(ctx, tostring(tip))
                            if alt_tip and alt_tip ~= "" then
                                r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                            end
                            if shift_tip and shift_tip ~= "" then
                                r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                            end
                            if ctrl_tip and ctrl_tip ~= "" then
                                r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                            end
                            if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                                r.ImGui_Separator(ctx)
                                r.ImGui_Text(ctx, "Right-click for menu")
                            end
                            r.ImGui_EndTooltip(ctx)
                            PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                        end
                    end
                    
                    if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                        r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                    end
                    if button.show_border ~= false then
                        local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                        local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                        local dl = r.ImGui_GetWindowDrawList(ctx)
                        local col = BC(button, "border_color") or 0xFFFFFFFF
                        local thickness = button.border_thickness or 1.0
                        r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, col, button.rounding or 0, nil, thickness)
                    end
                end
            else
                if button.image_only then
                    local display_w = draw_w or 60
                    local display_h = draw_h or 32
                    
                    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
                    local cursor_x, cursor_y = r.ImGui_GetCursorPos(ctx)
                    local shape_x1 = win_x + cursor_x
                    local shape_y1 = win_y + cursor_y
                    local shape_x2 = shape_x1 + display_w
                    local shape_y2 = shape_y1 + display_h
                    
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    local rounding = button.rounding or 0
                    local fill_col = BC(button, "color") or 0x444444FF
                    local border_col = BC(button, "border_color") or 0xFFFFFFFF
                    local border_thickness = button.border_thickness or 1.0
                    local show_shape_border = button.show_shape_border ~= false
                    
                    local shape_type = button.shape_type or "rectangle"
                    local center_x = shape_x1 + display_w * 0.5
                    local center_y = shape_y1 + display_h * 0.5
                    local radius = math.min(display_w, display_h) * 0.5
                    
                    if shape_type == "circle" then
                        r.ImGui_DrawList_AddCircleFilled(dl, center_x, center_y, radius, fill_col)
                        if show_shape_border then
                            r.ImGui_DrawList_AddCircle(dl, center_x, center_y, radius, border_col, 0, border_thickness)
                        end
                    elseif shape_type == "triangle" then
                        local p1_x, p1_y = center_x, shape_y1
                        local p2_x, p2_y = shape_x1, shape_y2
                        local p3_x, p3_y = shape_x2, shape_y2
                        r.ImGui_DrawList_AddTriangleFilled(dl, p1_x, p1_y, p2_x, p2_y, p3_x, p3_y, fill_col)
                        if show_shape_border then
                            r.ImGui_DrawList_AddTriangle(dl, p1_x, p1_y, p2_x, p2_y, p3_x, p3_y, border_col, border_thickness)
                        end
                    elseif shape_type == "pentagon" then
                        r.ImGui_DrawList_AddNgonFilled(dl, center_x, center_y, radius, fill_col, 5)
                        if show_shape_border then
                            r.ImGui_DrawList_AddNgon(dl, center_x, center_y, radius, border_col, 5, border_thickness)
                        end
                    elseif shape_type == "hexagon" then
                        r.ImGui_DrawList_AddNgonFilled(dl, center_x, center_y, radius, fill_col, 6)
                        if show_shape_border then
                            r.ImGui_DrawList_AddNgon(dl, center_x, center_y, radius, border_col, 6, border_thickness)
                        end
                    elseif shape_type == "star" then
                        local num_points = 5
                        local outer_radius = radius
                        local inner_radius = radius * 0.4
                        local total_vertices = num_points * 2
                        local star_pts = {}
                        for j = 0, total_vertices - 1 do
                            local angle = (j * math.pi / num_points) - (math.pi / 2)
                            local r_use = (j % 2 == 0) and outer_radius or inner_radius
                            star_pts[j + 1] = {
                                x = center_x + math.cos(angle) * r_use,
                                y = center_y + math.sin(angle) * r_use
                            }
                        end
                        for j = 1, total_vertices do
                            local next_j = (j % total_vertices) + 1
                            r.ImGui_DrawList_AddTriangleFilled(dl, 
                                center_x, center_y,
                                star_pts[j].x, star_pts[j].y,
                                star_pts[next_j].x, star_pts[next_j].y,
                                fill_col)
                        end
                        if show_shape_border then
                            for j = 1, total_vertices do
                                local next_j = (j % total_vertices) + 1
                                r.ImGui_DrawList_AddLine(dl, 
                                    star_pts[j].x, star_pts[j].y,
                                    star_pts[next_j].x, star_pts[next_j].y,
                                    border_col, border_thickness)
                            end
                        end
                    else
                        r.ImGui_DrawList_AddRectFilled(dl, shape_x1, shape_y1, shape_x2, shape_y2, fill_col, rounding)
                        if show_shape_border then
                            r.ImGui_DrawList_AddRect(dl, shape_x1, shape_y1, shape_x2, shape_y2, border_col, rounding, nil, border_thickness)
                        end
                    end
                    
                    local show_text = button.show_text_with_icon
                    if show_text == nil then show_text = true end
                    if show_text and button.name and button.name ~= "" then
                        local text_pos = button.text_position or "center"
                        local display_text = button.name
                        local vertical = button.vertical_text
                        local text_w, text_h
                        if vertical then
                            text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                        else
                            text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                        end
                        local text_x, text_y
                        local padding = 4
                        
                        if text_pos == "center" then
                            text_x = shape_x1 + (display_w - text_w) * 0.5
                            text_y = shape_y1 + (display_h - text_h) * 0.5
                        elseif text_pos == "top" then
                            text_x = shape_x1 + (display_w - text_w) * 0.5
                            text_y = shape_y1 + padding
                        elseif text_pos == "bottom" then
                            text_x = shape_x1 + (display_w - text_w) * 0.5
                            text_y = shape_y2 - text_h - padding
                        elseif text_pos == "left" then
                            text_x = shape_x1 + padding
                            text_y = shape_y1 + (display_h - text_h) * 0.5
                        elseif text_pos == "right" then
                            text_x = shape_x2 - text_w - padding
                            text_y = shape_y1 + (display_h - text_h) * 0.5
                        else
                            text_x = shape_x1 + (display_w - text_w) * 0.5
                            text_y = shape_y1 + (display_h - text_h) * 0.5
                        end
                        
                        DrawTextWithVertical(dl, ctx, text_x, text_y, BC(button, "text_color") or 0xFFFFFFFF, display_text, vertical, text_w, text_h)
                    end
                    
                    r.ImGui_Dummy(ctx, display_w, display_h)
                    
                    if edit_mode then
                        local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                        local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                        local dl_edit = r.ImGui_GetWindowDrawList(ctx)
                        r.ImGui_DrawList_AddRect(dl_edit, min_x, min_y, max_x, max_y, 0xFF8800AA)
                        r.ImGui_DrawList_AddRectFilled(dl_edit, min_x, min_y, max_x, max_y, 0xFF880022)
                        local mx, my = r.ImGui_GetMousePos(ctx)
                        local inside = (mx >= min_x and mx <= max_x and my >= min_y and my <= max_y)
                        if r.ImGui_IsMouseClicked(ctx, 0) and inside then
                            ButtonRenderer.drag_active_index = i
                            ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                            ButtonRenderer.drag_moved = false
                        end
                        if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseDown(ctx, 0) then
                            local ww, wh = r.ImGui_GetWindowSize(ctx)
                            local dx = mx - (ButtonRenderer.last_mx or mx)
                            local dy = my - (ButtonRenderer.last_my or my)
                            if snap then
                                local snap_mode_local = settings and settings.edit_snap_mode or "step"
                                if snap_mode_local == "step" then
                                    dx = round_to_grid(dx, grid_px) - round_to_grid(0, grid_px)
                                    dy = round_to_grid(dy, grid_px) - round_to_grid(0, grid_px)
                                elseif snap_mode_local == "magnetic" then
                                    local wx, wy = r.ImGui_GetWindowPos(ctx)
                                    local elem_x = min_x - wx
                                    local elem_y = min_y - wy
                                    local new_elem_x = elem_x + dx
                                    local new_elem_y = elem_y + dy
                                    local snapped_x = math.floor((new_elem_x + grid_px/2) / grid_px) * grid_px
                                    local snapped_y = math.floor((new_elem_y + grid_px/2) / grid_px) * grid_px
                                    dx = snapped_x - elem_x
                                    dy = snapped_y - elem_y
                                end
                            end
                            if dx ~= 0 or dy ~= 0 then
                                local dx_ref = dx / (scale_w ~= 0 and scale_w or 1)
                                local dy_ref = dy / (scale_h ~= 0 and scale_h or 1)
                                local clamp_w = ww / (scale_w ~= 0 and scale_w or 1)
                                local clamp_h = wh / (scale_h ~= 0 and scale_h or 1)
                                if button.group and button.group ~= "" then
                                    for _,b in ipairs(custom_buttons.buttons) do
                                        if b.group == button.group then
                                            if b.position_px == nil and b.position ~= nil then b.position_px = math.floor(b.position * clamp_w) end
                                            if b.position_y_px == nil and b.position_y ~= nil then b.position_y_px = math.floor((b.position_y or 0.15) * clamp_h) end
                                            b.position_px = math.max(0, math.min(clamp_w, (b.position_px or 0) + dx_ref))
                                            b.position_y_px = math.max(-100, math.min(clamp_h, (b.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                            b.position = b.position_px / clamp_w
                                            b.position_y = b.position_y_px / clamp_h
                                        end
                                    end
                                else
                                    if button.position_px == nil and button.position ~= nil then button.position_px = math.floor(button.position * clamp_w) end
                                    if button.position_y_px == nil and button.position_y ~= nil then button.position_y_px = math.floor((button.position_y or 0.15) * clamp_h) end
                                    button.position_px = math.max(0, math.min(clamp_w, (button.position_px or 0) + dx_ref))
                                    button.position_y_px = math.max(-100, math.min(clamp_h, (button.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                    button.position = button.position_px / clamp_w
                                    button.position_y = button.position_y_px / clamp_h
                                end
                                ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                                ButtonRenderer.drag_moved = true
                            end
                        end
                        if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseReleased(ctx, 0) then
                            ButtonRenderer.drag_active_index = nil
                            ButtonRenderer.last_mx, ButtonRenderer.last_my = nil, nil
                            if ButtonRenderer.drag_moved then
                                if custom_buttons and custom_buttons.SaveCurrentButtons then custom_buttons.SaveCurrentButtons() end
                                ButtonRenderer.drag_moved = false
                            end
                        end
                    end
                    
                    r.ImGui_PopStyleColor(ctx, 4)
                    if style_var_count > 0 then
                        r.ImGui_PopStyleVar(ctx, style_var_count)
                    end
                    if font_pushed then
                        r.ImGui_PopFont(ctx)
                    end
                    goto continue_button_loop
                end
                
                local show_text = button.show_text_with_icon
                if show_text == nil then show_text = true end
                
                local text_pos = button.text_position or "center"
                local display_text = button.name or ""
                
                if button.use_shape then
                    local btn_w = draw_w or 60
                    local btn_h = draw_h or 32
                    
                    local btn_color = ApplyButtonTransparency(BC(button, "color"), settings, button)
                    local btn_hover_color = ApplyButtonTransparency(BC(button, "hover_color"), settings, button)
                    local btn_active_color = ApplyButtonTransparency(BC(button, "active_color"), settings, button)
                    
                    if button.show_toggle_state and toggle_state ~= nil then
                        if toggle_state == 1 then
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                        end
                    end
                    
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
                    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
                    
                    local clicked = r.ImGui_Button(ctx, "##btn"..i, btn_w, btn_h)
                    
                    local is_hovered = r.ImGui_IsItemHovered(ctx)
                    local is_active = r.ImGui_IsItemActive(ctx)
                    local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                    local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                    
                    local shape_col
                    if button.show_toggle_state and toggle_state ~= nil then
                        shape_col = btn_color
                    else
                        shape_col = is_active and (btn_active_color) or (is_hovered and (btn_hover_color) or (btn_color))
                    end
                    local border_col = BC(button, "border_color") or 0xFFFFFFFF
                    local border_thickness = button.border_thickness or 1.0
                    local rounding = button.rounding or 0
                    local shape_type = button.shape_type or "rectangle"
                    local show_shape_border = button.show_shape_border ~= false
                    
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    DrawShape(dl, shape_type, button_min_x, button_min_y, button_max_x, button_max_y, shape_col, border_col, border_thickness, rounding, show_shape_border)
                    
                    if show_text then
                        if button.use_state_text then
                            display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                        end
                        
                        if display_text ~= "" then
                            local vertical = button.vertical_text
                            local text_w, text_h
                            if vertical then
                                text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                            else
                                text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                            end
                        local text_x, text_y
                        local padding = 4
                        local actual_w = button_max_x - button_min_x
                        local actual_h = button_max_y - button_min_y
                        
                        if text_pos == "top" then
                            text_x = button_min_x + (actual_w - text_w) * 0.5
                            text_y = button_min_y + padding
                        elseif text_pos == "bottom" then
                            text_x = button_min_x + (actual_w - text_w) * 0.5
                            text_y = button_max_y - text_h - padding
                        elseif text_pos == "left" then
                            text_x = button_min_x + padding
                            text_y = button_min_y + (actual_h - text_h) * 0.5
                        elseif text_pos == "right" then
                            text_x = button_max_x - text_w - padding
                            text_y = button_min_y + (actual_h - text_h) * 0.5
                        else
                            text_x = button_min_x + (actual_w - text_w) * 0.5
                            text_y = button_min_y + (actual_h - text_h) * 0.5
                        end
                        
                        DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), display_text, vertical, text_w, text_h)
                        end
                    end
                    
                    r.ImGui_PopStyleVar(ctx)
                    r.ImGui_PopStyleColor(ctx, 3)
                    
                    if clicked and not edit_mode and not button.click_through then
                        ExecuteButtonAction(ctx, button)
                    end
                elseif show_text and display_text ~= "" and text_pos ~= "center" then
                    local btn_w = draw_w or 60
                    local btn_h = draw_h or 0
                    
                    local clicked
                    if button.show_toggle_state and toggle_state ~= nil then
                        local btn_color
                        if toggle_state == 1 then
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                        end
                        
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_color)
                        
                        clicked = r.ImGui_Button(ctx, "##btn"..i, btn_w, btn_h)
                        
                        r.ImGui_PopStyleColor(ctx, 3)
                    else
                        clicked = r.ImGui_Button(ctx, "##btn"..i, btn_w, btn_h)
                    end
                    
                    local is_hovered = r.ImGui_IsItemHovered(ctx)
                    local is_active = r.ImGui_IsItemActive(ctx)
                    
                    if button.use_state_text or button.show_toggle_state then
                        display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                    end
                    
                    local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                    local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                    local actual_w = button_max_x - button_min_x
                    local actual_h = button_max_y - button_min_y
                    
                    local is_vertical = button.vertical_text
                    local text_w, text_h
                    if is_vertical then
                        text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                    else
                        text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                    end
                    local text_x, text_y
                    local padding = 4
                    
                    if text_pos == "top" then
                        text_x = button_min_x + (actual_w - text_w) * 0.5
                        text_y = button_min_y + padding
                    elseif text_pos == "bottom" then
                        text_x = button_min_x + (actual_w - text_w) * 0.5
                        text_y = button_max_y - text_h - padding
                    elseif text_pos == "left" then
                        text_x = button_min_x + padding
                        text_y = button_min_y + (actual_h - text_h) * 0.5
                    elseif text_pos == "right" then
                        text_x = button_max_x - text_w - padding
                        text_y = button_min_y + (actual_h - text_h) * 0.5
                    else
                        text_x = button_min_x + (actual_w - text_w) * 0.5
                        text_y = button_min_y + (actual_h - text_h) * 0.5
                    end
                    
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), display_text, is_vertical, text_w, text_h)
                    
                    if clicked and not edit_mode and not button.click_through then
                        ExecuteButtonAction(ctx, button)
                    end
                else
                    local btn_w = draw_w or 60
                    local btn_h = draw_h or 0
                    
                    local clicked
                    if button.show_toggle_state and toggle_state ~= nil then
                        local btn_color
                        if toggle_state == 1 then
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_on_color") or 0x00FF00FF, settings, button)
                        else
                            btn_color = ApplyButtonTransparency(BC(button, "toggle_off_color") or BC(button, "color"), settings, button)
                        end
                        
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), btn_color)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), btn_color)
                        
                        clicked = r.ImGui_Button(ctx, "##btn"..i, btn_w, btn_h)
                        
                        r.ImGui_PopStyleColor(ctx, 3)
                    else
                        clicked = r.ImGui_Button(ctx, "##btn"..i, btn_w, btn_h)
                    end
                    
                    local is_hovered = r.ImGui_IsItemHovered(ctx)
                    local is_active = r.ImGui_IsItemActive(ctx)
                    
                    if button.use_state_text or button.show_toggle_state then
                        display_text = GetStateText(button, is_hovered, is_active, toggle_state)
                    end
                    
                    if show_text and display_text ~= "" then
                        local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                        local button_max_x, button_max_y = r.ImGui_GetItemRectMax(ctx)
                        local actual_w = button_max_x - button_min_x
                        local actual_h = button_max_y - button_min_y
                        
                        local is_vertical = button.vertical_text
                        local text_w, text_h
                        if is_vertical then
                            text_w, text_h = CalcVerticalTextSize(ctx, display_text)
                        else
                            text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
                        end
                        local text_x = button_min_x + (actual_w - text_w) * 0.5
                        local text_y = button_min_y + (actual_h - text_h) * 0.5
                        
                        local dl = r.ImGui_GetWindowDrawList(ctx)
                        DrawTextWithVertical(dl, ctx, text_x, text_y, GetTextColor(button, is_hovered, is_active, toggle_state), display_text, is_vertical, text_w, text_h)
                    end
                    
                    if clicked and not edit_mode and not button.click_through then
                        ExecuteButtonAction(ctx, button)
                    end
                end
                
                if (settings and settings.show_custom_button_tooltip) and (not edit_mode) and r.ImGui_IsItemHovered(ctx) then
                    local tip = button.left_click and (button.left_click.name or button.left_click.command) or nil
                    local alt_tip = button.alt_left_click and (button.alt_left_click.name or button.alt_left_click.command) or nil
                    local shift_tip = button.shift_left_click and (button.shift_left_click.name or button.shift_left_click.command) or nil
                    local ctrl_tip = button.ctrl_left_click and (button.ctrl_left_click.name or button.ctrl_left_click.command) or nil
                    if tip and tip ~= "" then
                        local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
                        r.ImGui_BeginTooltip(ctx)
                        r.ImGui_Text(ctx, tostring(tip))
                        if alt_tip and alt_tip ~= "" then
                            r.ImGui_Text(ctx, "Alt: " .. tostring(alt_tip))
                        end
                        if shift_tip and shift_tip ~= "" then
                            r.ImGui_Text(ctx, "Shift: " .. tostring(shift_tip))
                        end
                        if ctrl_tip and ctrl_tip ~= "" then
                            r.ImGui_Text(ctx, "Ctrl: " .. tostring(ctrl_tip))
                        end
                        if button.right_menu and button.right_menu.items and #button.right_menu.items > 0 then
                            r.ImGui_Separator(ctx)
                            r.ImGui_Text(ctx, "Right-click for menu")
                        end
                        r.ImGui_EndTooltip(ctx)
                        PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
                    end
                end
                
                if r.ImGui_IsItemClicked(ctx, 1) and not edit_mode and not button.click_through then
                    r.ImGui_OpenPopup(ctx, "CustomButtonMenu" .. i)
                end
                if button.show_border ~= false then
                    local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                    local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                    local dl = r.ImGui_GetWindowDrawList(ctx)
                    local col = BC(button, "border_color") or 0xFFFFFFFF
                    local thickness = button.border_thickness or 1.0
                    r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, col, button.rounding or 0, nil, thickness)
                end
            end
            if edit_mode then
                local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
                local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
                local dl = r.ImGui_GetWindowDrawList(ctx)
                r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, 0xFF8800AA)
                r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, 0xFF880022)
                local mx, my = r.ImGui_GetMousePos(ctx)
                local inside = (mx >= min_x and mx <= max_x and my >= min_y and my <= max_y)
                if r.ImGui_IsMouseClicked(ctx, 0) and inside then
                    ButtonRenderer.drag_active_index = i
                    ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                    ButtonRenderer.drag_moved = false
                end
                if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseDown(ctx, 0) then
                    local ww, wh = r.ImGui_GetWindowSize(ctx)
                    local dx = mx - (ButtonRenderer.last_mx or mx)
                    local dy = my - (ButtonRenderer.last_my or my)
                    if snap then
                        local snap_mode = settings and settings.edit_snap_mode or "step"
                        if snap_mode == "step" then
                            -- Original behavior: move by grid step size
                            dx = round_to_grid(dx, grid_px) - round_to_grid(0, grid_px)
                            dy = round_to_grid(dy, grid_px) - round_to_grid(0, grid_px)
                        elseif snap_mode == "magnetic" then
                            -- New behavior: snap element position to nearest grid line
                            local wx, wy = r.ImGui_GetWindowPos(ctx)
                            local elem_x = min_x - wx
                            local elem_y = min_y - wy
                            local new_elem_x = elem_x + dx
                            local new_elem_y = elem_y + dy
                            local snapped_x = math.floor((new_elem_x + grid_px/2) / grid_px) * grid_px
                            local snapped_y = math.floor((new_elem_y + grid_px/2) / grid_px) * grid_px
                            dx = snapped_x - elem_x
                            dy = snapped_y - elem_y
                        end
                    end
                    if dx ~= 0 or dy ~= 0 then
                        local dx_ref = dx / (scale_w ~= 0 and scale_w or 1)
                        local dy_ref = dy / (scale_h ~= 0 and scale_h or 1)
                        local clamp_w = ww / (scale_w ~= 0 and scale_w or 1)
                        local clamp_h = wh / (scale_h ~= 0 and scale_h or 1)
                        
                        if button.group and button.group ~= "" then
                            for _,b in ipairs(custom_buttons.buttons) do
                                if b.group == button.group then
                                    if b.position_px == nil and b.position ~= nil then
                                        b.position_px = math.floor(b.position * clamp_w)
                                    end
                                    if b.position_y_px == nil and b.position_y ~= nil then
                                        b.position_y_px = math.floor((b.position_y or 0.15) * clamp_h)
                                    end
                                    
                                    b.position_px = math.max(0, math.min(clamp_w, (b.position_px or 0) + dx_ref))
                                    b.position_y_px = math.max(-100, math.min(clamp_h, (b.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                                    
                                    b.position = b.position_px / clamp_w
                                    b.position_y = b.position_y_px / clamp_h
                                end
                            end
                        else
                            if button.position_px == nil and button.position ~= nil then
                                button.position_px = math.floor(button.position * clamp_w)
                            end
                            if button.position_y_px == nil and button.position_y ~= nil then
                                button.position_y_px = math.floor((button.position_y or 0.15) * clamp_h)
                            end
                            
                            button.position_px = math.max(0, math.min(clamp_w, (button.position_px or 0) + dx_ref))
                            button.position_y_px = math.max(-100, math.min(clamp_h, (button.position_y_px or math.floor(0.15 * clamp_h)) + dy_ref))
                            
                            button.position = button.position_px / clamp_w
                            button.position_y = button.position_y_px / clamp_h
                        end
                        ButtonRenderer.last_mx, ButtonRenderer.last_my = mx, my
                        ButtonRenderer.drag_moved = true
                    end
                end
                if ButtonRenderer.drag_active_index == i and r.ImGui_IsMouseReleased(ctx, 0) then
                    ButtonRenderer.drag_active_index = nil
                    ButtonRenderer.last_mx, ButtonRenderer.last_my = nil, nil
                    if ButtonRenderer.drag_moved then
                        if custom_buttons and custom_buttons.SaveCurrentButtons then
                            custom_buttons.SaveCurrentButtons()
                            if custom_buttons.current_preset and custom_buttons.SaveButtonPreset then
                                custom_buttons.SaveButtonPreset(custom_buttons.current_preset)
                            else
                                local ok, CustomButtons = pcall(require, 'custom_buttons')
                                if ok and CustomButtons then
                                    if CustomButtons.SaveCurrentButtons then pcall(CustomButtons.SaveCurrentButtons) end
                                    if custom_buttons and custom_buttons.current_preset and CustomButtons.SaveButtonPreset then
                                        pcall(CustomButtons.SaveButtonPreset, custom_buttons.current_preset)
                                    end
                                end
                            end
                        else
                            local ok, CustomButtons = pcall(require, 'custom_buttons')
                            if ok and CustomButtons and CustomButtons.SaveCurrentButtons then
                                CustomButtons.SaveCurrentButtons()
                                if custom_buttons and custom_buttons.current_preset and CustomButtons.SaveButtonPreset then
                                    CustomButtons.SaveButtonPreset(custom_buttons.current_preset)
                                end
                            end
                        end
                        ButtonRenderer.drag_moved = false
                    end
                end
            end
            
if r.ImGui_BeginPopup(ctx, "CustomButtonMenu" .. i) then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 local has_folders = false
 for _, it in ipairs(button.right_menu.items) do
 if it.is_submenu then has_folders = true break end
 end
 
 if has_folders then
 RenderMenuWithFolders(ctx, button.right_menu.items)
 else
 for mi, it in ipairs(button.right_menu.items) do
 if r.ImGui_MenuItem(ctx, MenuLabel(it, mi)) then
 ExecuteMenuItem(it)
 end
 end
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end            r.ImGui_PopStyleColor(ctx, 4)
            if style_var_count > 0 then
                r.ImGui_PopStyleVar(ctx, style_var_count)
            end
            
            if font_pushed then
                r.ImGui_PopFont(ctx)
            end
        ::continue_button_loop::
    end
end


function ExecuteMenuItem(item)
    if not item or not item.command or item.command == '' then return end
    local command_id = tonumber(item.command) or r.NamedCommandLookup(item.command)
    if not command_id or command_id == 0 then return end
    if item.type == 1 then
        local editor = r.MIDIEditor_GetActive()
        if editor then r.MIDIEditor_OnCommand(editor, command_id) end
    else
        r.Main_OnCommand(command_id, 0)
    end
end

function RenderMenuWithFolders(ctx, items)
    for idx, it in ipairs(items) do
        if not it.parent_id then
            if it.is_submenu then
                if r.ImGui_BeginMenu(ctx, MenuLabel(it, idx)) then
                    for child_idx, child_it in ipairs(items) do
                        if child_it.parent_id == it.unique_id then
                            if child_it.is_submenu then
                                RenderMenuFolder(ctx, items, child_it)
                            else
                                if r.ImGui_MenuItem(ctx, MenuLabel(child_it, child_idx)) then
                                    ExecuteMenuItem(child_it)
                                end
                            end
                        end
                    end
                    r.ImGui_EndMenu(ctx)
                end
            else
                if r.ImGui_MenuItem(ctx, MenuLabel(it, idx)) then
                    ExecuteMenuItem(it)
                end
            end
        end
    end
end

function RenderMenuFolder(ctx, items, folder)
    if r.ImGui_BeginMenu(ctx, MenuLabel(folder)) then
        for child_idx, child_it in ipairs(items) do
            if child_it.parent_id == folder.unique_id then
                if child_it.is_submenu then
                    RenderMenuFolder(ctx, items, child_it)
                else
                    if r.ImGui_MenuItem(ctx, MenuLabel(child_it, child_idx)) then
                        ExecuteMenuItem(child_it)
                    end
                end
            end
        end
        r.ImGui_EndMenu(ctx)
    end
end

local function new_menu_node()
    return { children = {}, entries = {} }
end

local function ensure_submenu(current, segment)
    local child = current.children[segment]
    if not child then
        child = new_menu_node()
        current.children[segment] = child
        table.insert(current.entries, { type = 'submenu', name = segment, node = child })
    end
    return child
end

function BuildMenuTree(items)
    local root = new_menu_node()
    for _, it in ipairs(items or {}) do
        local raw_name = it.name or ''
        local segments = {}
        for segment in raw_name:gmatch('[^/]+') do
            segments[#segments + 1] = segment
        end

        if #segments == 0 then
            table.insert(root.entries, { type = 'item', label = raw_name, item = it })
        else
            local current = root
            for idx, segment in ipairs(segments) do
                if idx == #segments then
                    table.insert(current.entries, { type = 'item', label = segment, item = it })
                else
                    current = ensure_submenu(current, segment)
                end
            end
        end
    end
    return root
end

function RenderMenuTree(ctx, node)
    for _, entry in ipairs(node.entries or {}) do
        if entry.type == 'item' then
            if r.ImGui_MenuItem(ctx, entry.label or '') then
                ExecuteMenuItem(entry.item)
            end
        elseif entry.type == 'submenu' then
            if r.ImGui_BeginMenu(ctx, entry.name or '') then
                RenderMenuTree(ctx, entry.node)
                r.ImGui_EndMenu(ctx)
            end
        end
    end
end

if not ButtonRenderer._submenu_patched then
    local original_draw = ButtonRenderer.DrawButtons
    ButtonRenderer.DrawButtons = function(...)
        original_draw(...)

    end
    ButtonRenderer._submenu_patched = true
end

function ButtonRenderer.Cleanup(ctx)
    -- Cleanup popup fonts
    for key, font in pairs(ButtonRenderer.popup_font_cache) do
        if r.ImGui_ValidatePtr(font, 'ImGui_Font*') then
            r.ImGui_Detach(ctx, font)
        end
    end
    ButtonRenderer.popup_font_cache = {}
    
    -- Cleanup image cache
    for key, img in pairs(ButtonRenderer.image_cache) do
        ButtonRenderer.image_cache[key] = nil
    end
    
    collectgarbage("collect")
end

return ButtonRenderer
