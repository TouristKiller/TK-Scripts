local r = reaper
local script_path = debug.getinfo(1, 'S').source:match([[^@?(.*[\/])[^\/]-$]])
local json = require('json')
local instance_suffix = _G.TK_TRANSPORT_INSTANCE_NAME or ""
local button_presets_path = script_path .. "tk_transport_buttons/presets/"

local function GetCurrentButtonsPath(tab_id)
    local tab_suffix = ""
    if tab_id and tab_id > 1 then
        tab_suffix = "_tab" .. tab_id
    end
    return script_path .. "tk_transport_buttons/current_buttons" .. (instance_suffix ~= "" and "_" .. instance_suffix or "") .. tab_suffix .. ".json"
end

local current_buttons_path = GetCurrentButtonsPath(1)

local CustomButtons = {
    buttons = {},
    current_edit = nil,
    show_editor = false,
    command_picker_target = nil,
    command_picker_type = nil,
    last_command = nil,
    icon = nil,  
    use_icon = false,
    current_preset = nil,
    remember_toggle_states = false,
    current_tab_id = 1
}

-- Preset names become file names, so they may not hold characters Windows
-- refuses in a file name. Returns the trimmed name, or nil and a reason.
function CustomButtons.CleanPresetName(name)
    if type(name) ~= "string" then return nil, "No name given." end
    name = name:match("^%s*(.-)%s*$")
    if name == "" then return nil, "The name is empty." end
    if name:find('[\\/:%*%?"<>|]') then
        return nil, 'A preset name may not contain any of these characters:\n\\ / : * ? " < > |'
    end
    if name:find("%.$") then return nil, "A preset name may not end with a dot." end
    return name
end

-- Writes data as JSON without ever leaving a half-written or empty file:
-- it encodes first, writes a temp file, and only then replaces the old file.
-- Returns true, or false and a reason.
function CustomButtons.WriteJsonFile(path, data)
    local ok, encoded = pcall(json.encode, data)
    if not ok or type(encoded) ~= "string" then
        return false, "Could not convert the data to JSON: " .. tostring(encoded)
    end
    local tmp = path .. ".tmp"
    local file, err = io.open(tmp, "w")
    if not file then return false, tostring(err) end
    local wok, werr = file:write(encoded)
    local cok, cerr = file:close()
    if not wok or not cok then
        os.remove(tmp)
        return false, tostring(werr or cerr)
    end
    -- Check what landed on disk (a full disk can silently leave a short file)
    local check = io.open(tmp, "r")
    local written = check and check:read("*a") or nil
    if check then check:close() end
    if written ~= encoded then
        os.remove(tmp)
        return false, "The file could not be written completely (is the disk full?)."
    end
    os.remove(path)
    local rok, rerr = os.rename(tmp, path)
    if not rok then
        -- Rename failed: fall back to writing the target directly
        local direct = io.open(path, "w")
        if not direct then return false, tostring(rerr) end
        direct:write(encoded)
        direct:close()
        os.remove(tmp)
    end
    return true
end

function CustomButtons.CreateNewButton(options)
    options = options or {}
    
    local new_button = {
        name = "New Button",
        position = 0.5,
        position_y = 0.15,
        position_px = nil,
        position_y_px = nil,
        width = 60,
        visible = true,
        group = "", 
        show_border = true, 
        color = 0x333333FF,
        hover_color = 0x444444FF,
        active_color = 0x555555FF,
        text_color = 0xFFFFFFFF,
        text_color_hover = nil,
        text_color_active = nil,
        show_toggle_state = false,
        toggle_on_color = 0x00FF00FF,
        toggle_off_color = nil,
        is_group_visibility_toggle = false,
        target_group = nil,
        z_order = 0,
        left_click = {
            command = nil,
            name = "No Action"
        },
        right_menu = {
            items = {}
        }
    }
    
    local source_button = nil
    
    if options.copy_style_from and CustomButtons.buttons[options.copy_style_from] then
        source_button = CustomButtons.buttons[options.copy_style_from]
    elseif options.copy_style and #CustomButtons.buttons > 0 then
        source_button = CustomButtons.buttons[#CustomButtons.buttons]
    end
    
    if source_button then
        new_button.width = source_button.width or 60
        new_button.show_border = source_button.show_border
        new_button.color = source_button.color or 0x333333FF
        new_button.hover_color = source_button.hover_color or 0x444444FF
        new_button.active_color = source_button.active_color or 0x555555FF
        new_button.text_color = source_button.text_color or 0xFFFFFFFF
        new_button.text_color_hover = source_button.text_color_hover
        new_button.text_color_active = source_button.text_color_active
        new_button.rounding = source_button.rounding
        new_button.border_thickness = source_button.border_thickness
        new_button.border_color = source_button.border_color
        new_button.font_size = source_button.font_size
        new_button.font_name = source_button.font_name
        new_button.font_style = source_button.font_style
        new_button.use_icon = source_button.use_icon
        new_button.icon_name = source_button.icon_name
        new_button.show_text_with_icon = source_button.show_text_with_icon
        for _, key in ipairs({
            "height", "use_image", "image_path", "is_single_state_icon", "keep_icon_ratio",
            "box_width", "box_height", "box_align",
            "use_image_tinting", "image_tint_normal", "image_tint_hover", "image_tint_pressed",
            "image_tint_on", "image_tint_off", "invisible_bg", "vertical_text", "text_position",
            "text_color_on", "text_color_off", "toggle_on_color", "toggle_off_color",
            "use_system_fonts", "use_shape", "shape_type", "show_shape_border", "image_only", "draw_behind",
        }) do
            new_button[key] = source_button[key]
        end
    end
    
    local position_source = nil
    
    if options.place_next_to_idx and CustomButtons.buttons[options.place_next_to_idx] then
        position_source = CustomButtons.buttons[options.place_next_to_idx]
    elseif options.place_next_to and #CustomButtons.buttons > 0 then
        position_source = CustomButtons.buttons[#CustomButtons.buttons]
    end
    
    if position_source then
        local spacing = 5
        local spacing_str = r.GetExtState("TK_TRANSPORT_BUTTON_EDITOR", "new_button_spacing")
        if spacing_str and spacing_str ~= "" then
            local num = tonumber(spacing_str)
            if num and num >= 0 and num <= 50 then
                spacing = num
            end
        end
        
        local last_x = position_source.position_px or 0
        local last_width = position_source.width or 60
        if (position_source.use_icon or position_source.use_image) and not position_source.image_only and (position_source.box_width or 0) > 0 then
            last_width = position_source.box_width
        end
        new_button.position_px = last_x + last_width + spacing
        new_button.position_y_px = position_source.position_y_px
        new_button.position_y = position_source.position_y or 0.15
    end
    
    return new_button
end

function CustomButtons.PrepareForSave()
    local save_data = {}
    for i, button in ipairs(CustomButtons.buttons) do
        local button_copy = {}
        for k, v in pairs(button) do
            if k ~= "icon" and k ~= "font" and k ~= "image" then  
                button_copy[k] = v
            end
        end
        save_data[i] = button_copy
    end
    return save_data
end

function CustomButtons.SaveCurrentButtons()
    r.RecursiveCreateDirectory(script_path .. "tk_transport_buttons", 0)
    local save_data = CustomButtons.PrepareForSave()
    local path = GetCurrentButtonsPath(CustomButtons.current_tab_id)
    CustomButtons.WriteJsonFile(path, save_data)
end

function CustomButtons.LoadCurrentButtons(tab_id)
    tab_id = tab_id or CustomButtons.current_tab_id or 1
    CustomButtons.current_tab_id = tab_id
    local path = GetCurrentButtonsPath(tab_id)
    local file = io.open(path, 'r')
    if file then
        local content = file:read('*all')
        file:close()
        local success, result = pcall(json.decode, content)
        if success then
            CustomButtons.buttons = result
        else
            reaper.ShowMessageBox("Error loading custom buttons: " .. tostring(result) .. "\n\nResetting to default buttons.", "Custom Buttons Error", 0)
            CustomButtons.buttons = {}
        end
    else
        CustomButtons.buttons = {}
    end
end

function CustomButtons.SwitchToTab(tab_id)
    if tab_id == CustomButtons.current_tab_id then return end
    CustomButtons.SaveCurrentButtons()
    CustomButtons.LoadCurrentButtons(tab_id)
    CustomButtons.current_edit = nil
    CustomButtons.show_editor = false
end

function CustomButtons.DeleteTabButtons(tab_id)
    local path = GetCurrentButtonsPath(tab_id)
    os.remove(path)
end

function CustomButtons.ResetToggleStatesIfNeeded(settings)
    -- Check if we should remember states (use per-preset setting)
    local should_remember = CustomButtons.remember_toggle_states
    
    if not should_remember then
        -- Reset all toggle buttons to OFF state
        for _, button in ipairs(CustomButtons.buttons) do
            if button.is_group_visibility_toggle then
                button.toggle_state = false
                if button.cycle_current_view then
                    button.cycle_current_view = 1
                end
            end
        end
    end
    
    -- Always ensure at least one radio mode toggle is active (regardless of remember setting)
    -- First check if any radio toggle is already active
    local has_active_radio = false
    for _, button in ipairs(CustomButtons.buttons) do
        if button.is_group_visibility_toggle and button.toggle_mode == "radio" and button.toggle_state then
            has_active_radio = true
            break
        end
    end
    
    -- If no radio toggle is active, activate the first one
    if not has_active_radio then
        for _, button in ipairs(CustomButtons.buttons) do
            if button.is_group_visibility_toggle and button.toggle_mode == "radio" then
                button.toggle_state = true
                break
            end
        end
    end
    
    CustomButtons.SaveCurrentButtons()
end

function CustomButtons.SaveButtonPreset(name)
    local clean, why = CustomButtons.CleanPresetName(name)
    if not clean then
        r.ShowMessageBox("Button preset not saved.\n\n" .. why, "TK Transport", 0)
        return false
    end
    name = clean
    r.RecursiveCreateDirectory(button_presets_path, 0)

    local save_data = {
        buttons = CustomButtons.PrepareForSave(),
        settings = {
            remember_toggle_states = CustomButtons.remember_toggle_states
        }
    }

    local ok, err = CustomButtons.WriteJsonFile(button_presets_path .. name .. '.json', save_data)
    r.EnumerateFiles(button_presets_path, -1) -- refresh REAPER's cached folder listing
    if ok then
        CustomButtons.current_preset = name
        r.SetExtState("TK_TRANSPORT", "last_button_preset", name, true)
        return true
    end
    r.ShowMessageBox("Button preset '" .. name .. "' could not be saved.\n\n" .. tostring(err), "TK Transport", 0)
    return false
end

function CustomButtons.LoadButtonPreset(name)
    local preset_file_path = button_presets_path .. name .. '.json'
    local file = io.open(preset_file_path, 'r')
    if file then
        local content = file:read('*all')
        file:close()
        local success, result = pcall(json.decode, content)
        if success then
            -- First, load current buttons to get the latest toggle states
            local current_toggle_states = {}
            local current_file = io.open(current_buttons_path, 'r')
            if current_file then
                local current_content = current_file:read('*all')
                current_file:close()
                local current_success, current_buttons = pcall(json.decode, current_content)
                if current_success and current_buttons then
                    -- Extract toggle states from current buttons
                    for _, button in ipairs(current_buttons) do
                        if button.is_group_visibility_toggle and button.name then
                            current_toggle_states[button.name] = {
                                toggle_state = button.toggle_state,
                                cycle_current_view = button.cycle_current_view
                            }
                        end
                    end
                end
            end
            
            -- Handle old format (array) and new format (table with buttons + settings)
            if result.buttons then
                -- New format
                CustomButtons.buttons = result.buttons
                if result.settings and result.settings.remember_toggle_states ~= nil then
                    CustomButtons.remember_toggle_states = result.settings.remember_toggle_states
                else
                    CustomButtons.remember_toggle_states = false
                end
            else
                -- Old format (just array of buttons)
                CustomButtons.buttons = result
                CustomButtons.remember_toggle_states = false
            end
            
            -- Restore toggle states if remember is enabled
            if CustomButtons.remember_toggle_states then
                for _, button in ipairs(CustomButtons.buttons) do
                    if button.is_group_visibility_toggle and button.name and current_toggle_states[button.name] then
                        button.toggle_state = current_toggle_states[button.name].toggle_state
                        button.cycle_current_view = current_toggle_states[button.name].cycle_current_view
                    end
                end
            end
            
            CustomButtons.current_preset = name
            CustomButtons.SaveCurrentButtons()
            r.SetExtState("TK_TRANSPORT", "last_button_preset", name, true)
        else
            reaper.ShowMessageBox("Error loading button preset '" .. name .. "': " .. tostring(result) .. "\n\nPreset may be corrupted.", "Preset Load Error", 0)
        end
    end
end

function CustomButtons.GetButtonPresets()
    local presets = {}
    local seen = {} 
    local idx = 0
    r.RecursiveCreateDirectory(button_presets_path, 0)
    local filename = r.EnumerateFiles(button_presets_path, idx)
    
    while filename do
        if filename:match('%.json$') then
            local preset_name = filename:gsub('%.json$', '')
            if not seen[preset_name] then
                presets[#presets + 1] = preset_name
                seen[preset_name] = true
            end
        end
        idx = idx + 1
        filename = r.EnumerateFiles(button_presets_path, idx)
    end
    table.sort(presets, function(a, b) return a:lower() < b:lower() end)
    return presets
end

function CustomButtons.LoadLastUsedPreset()
    local last_preset = r.GetExtState("TK_TRANSPORT", "last_button_preset")
    if last_preset ~= "" then
        CustomButtons.LoadButtonPreset(last_preset)
    end
end

function CustomButtons.DeleteButtonPreset(name)
    if name then
        os.remove(button_presets_path .. name .. ".json")
        r.EnumerateFiles(button_presets_path, -1)
        if CustomButtons.current_preset == name then
            CustomButtons.current_preset = nil
            r.DeleteExtState("TK_TRANSPORT", "last_button_preset", true)
            CustomButtons.LoadCurrentButtons()
        end
    end
end

function CustomButtons.RegisterCommandToLoadPreset(preset_name)
    local safe_name = preset_name:gsub("[^%w]", "_")
    local command_id = "TK_TRANSPORT_" .. safe_name
    local section_name = "Custom: Scripts"
    local command_name = "TK_TRANSPORT_" .. preset_name
    
    local sep = package.config:sub(1,1) -- Returns "/" on Unix/Mac, "\" on Windows
    
    local preset_loader_dir = script_path .. "preset_loaders"
    local preset_script_path = preset_loader_dir .. sep .. "TK_TRANSPORT_" .. safe_name .. ".lua"
    r.RecursiveCreateDirectory(preset_loader_dir, 0)
    
    local script_content = [[
local r = reaper
local script_path = debug.getinfo(1, 'S').source:match([=[^@?(.*[\/])[^\/]-$]=])
local sep = package.config:sub(1,1)  -- OS path separator
package.path = script_path .. ".." .. sep .. "?.lua;" .. package.path
local CustomButtons = require('custom_buttons')
CustomButtons.LoadLastUsedPreset()
CustomButtons.LoadButtonPreset("]] .. preset_name .. [[")
CustomButtons.SaveCurrentButtons()
r.SetExtState("TK_TRANSPORT", "last_button_preset", "]] .. preset_name .. [[", true)
r.UpdateArrange()
r.SetExtState("TK_TRANSPORT", "refresh_buttons", "1", false)
]]
    
    local file = io.open(preset_script_path, "w")
    if file then
        file:write(script_content)
        file:close()
        
        local result = r.AddRemoveReaScript(true, 0, preset_script_path, true)
        r.RefreshToolbar2(0, 0)
        return result and 1 or 0
    end
    
    return 0
end


function CustomButtons.CheckForCommandPick()
    local retval, lastfx = r.GetLastTouchedFX()
    
    if lastfx ~= CustomButtons.last_command then
        CustomButtons.last_command = lastfx
        
        if CustomButtons.command_picker_target then
            local button = CustomButtons.buttons[CustomButtons.current_edit]
            local command_id = lastfx
            
            if command_id > 0 then
                if CustomButtons.command_picker_type == "left_click" then
                    button.left_click.command = command_id
                    button.left_click.name = r.GetActionName(0, command_id)
                elseif CustomButtons.command_picker_type == "menu_item" then
                    local item = button.right_menu.items[CustomButtons.command_picker_target]
                    item.command = command_id
                    item.name = r.GetActionName(0, command_id)
                end
                
                CustomButtons.command_picker_target = nil
                CustomButtons.command_picker_type = nil
                CustomButtons.SaveCurrentButtons()
            end
        end
    end
end

-- Get the toggle state of a command
function CustomButtons.GetToggleState(button)
    if not button or not button.show_toggle_state then
        return nil
    end
    
    -- Check if this is a group visibility toggle button
    if button.is_group_visibility_toggle and button.target_group then
        return CustomButtons.GetGroupVisibilityState(button.target_group)
    end
    
    local command_id = button.left_click and button.left_click.command
    if not command_id then
        return nil
    end
    
    -- Convert string command IDs to numbers if needed
    if type(command_id) == "string" then
        command_id = r.NamedCommandLookup(command_id)
    end
    
    if not command_id or command_id == 0 then
        return nil
    end
    
    -- Check if it's a MIDI editor command
    local cmd_type = button.left_click.type
    if cmd_type == 1 then
        -- MIDI Editor command
        local editor = r.MIDIEditor_GetActive()
        if editor then
            return r.GetToggleCommandStateEx(32060, command_id)
        end
        return nil
    else
        -- Main action
        return r.GetToggleCommandState(command_id)
    end
end

-- Get the visibility state of a group (1 = visible, 0 = hidden)
function CustomButtons.GetGroupVisibilityState(group_name)
    if not group_name or group_name == "" then
        return 0
    end
    
    local any_visible = false
    for _, btn in ipairs(CustomButtons.buttons) do
        if btn.group == group_name and btn.visible then
            any_visible = true
            break
        end
    end
    
    return any_visible and 1 or 0
end

-- Save group visibility state to ExtState
function CustomButtons.SaveGroupVisibilityState(group_name, is_visible)
    if not group_name or group_name == "" then return end
    local state_key = "group_visibility_" .. group_name
    r.SetExtState("TK_TRANSPORT_GROUPS", state_key, is_visible and "1" or "0", true)
end

-- Load group visibility state from ExtState
function CustomButtons.LoadGroupVisibilityState(group_name)
    if not group_name or group_name == "" then return nil end
    local state_key = "group_visibility_" .. group_name
    local state = r.GetExtState("TK_TRANSPORT_GROUPS", state_key)
    if state == "" then return nil end
    return state == "1"
end

-- Toggle the visibility of a group
function CustomButtons.ToggleGroupVisibility(group_name)
    if not group_name or group_name == "" then
        return
    end
    
    -- Check current state
    local any_visible = false
    for _, btn in ipairs(CustomButtons.buttons) do
        if btn.group == group_name and btn.visible then
            any_visible = true
            break
        end
    end
    
    -- Toggle to opposite state
    local new_state = not any_visible
    
    for _, btn in ipairs(CustomButtons.buttons) do
        if btn.group == group_name then
            btn.visible = new_state
        end
    end
    
    -- Save the visibility state
    CustomButtons.SaveGroupVisibilityState(group_name, new_state)
    CustomButtons.SaveCurrentButtons()
end

-- Restore group visibility states from ExtState
function CustomButtons.RestoreGroupVisibilityStates()
    -- Early exit if no buttons loaded yet
    if not CustomButtons.buttons or #CustomButtons.buttons == 0 then
        return
    end
    
    local groups = CustomButtons.GetAllGroups()
    
    for _, group_name in ipairs(groups) do
        local saved_state = CustomButtons.LoadGroupVisibilityState(group_name)
        
        -- Only apply if there's a saved state
        if saved_state ~= nil then
            for _, btn in ipairs(CustomButtons.buttons) do
                if btn.group == group_name then
                    btn.visible = saved_state
                end
            end
        end
    end
    
    -- Save the restored state to current buttons
    if #CustomButtons.buttons > 0 then
        CustomButtons.SaveCurrentButtons()
    end
end

-- Rename a group in the loaded buttons. Group toggles remember groups by
-- name (visible_groups, switch_groups, and the visible_groups of each cycle
-- view), so their ticks move to the new name too; without that the renamed
-- group would vanish while such a toggle is on. If a toggle already has the
-- new name (two groups merged), its own setting for that name is kept.
function CustomButtons.RenameGroup(old_name, new_name)
    if not old_name or old_name == "" or not new_name or new_name == "" or old_name == new_name then
        return false
    end
    local function move(t)
        if type(t) == "table" and t[old_name] ~= nil then
            if t[new_name] == nil then t[new_name] = t[old_name] end
            t[old_name] = nil
        end
    end
    for _, b in ipairs(CustomButtons.buttons) do
        if b.group == old_name then b.group = new_name end
        move(b.visible_groups)
        move(b.switch_groups)
        if type(b.cycle_views) == "table" then
            for _, view in ipairs(b.cycle_views) do move(view.visible_groups) end
        end
    end
    return true
end

-- Get all unique group names
function CustomButtons.GetAllGroups()
    local groups = {}
    local seen = {}
    
    for _, btn in ipairs(CustomButtons.buttons) do
        if btn.group and btn.group ~= "" and not seen[btn.group] then
            table.insert(groups, btn.group)
            seen[btn.group] = true
        end
    end
    
    table.sort(groups)
    return groups
end

return CustomButtons


