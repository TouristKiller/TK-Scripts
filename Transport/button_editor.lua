local r = reaper
local resource_path = r.GetResourcePath()
local script_path = debug.getinfo(1, 'S').source:match([[^@?(.*[\/])[^\/-]-$]])
local button_presets_path = script_path .. "tk_transport_buttons/presets/"
local IconBrowser = require('icon_browser')
local ButtonEditor = {}
local new_preset_name = ""
local new_group_name = ""
local has_unsaved_changes = false
local active_icon_button = nil
local selecting_background_image = false

local font_styles = {"Regular", "Bold", "Italic", "Bold Italic"}
local font_style_flags = {
    [1] = 0,
    [2] = 1 << 8,
    [3] = 1 << 9,
    [4] = (1 << 8) | (1 << 9)
}

local default_fonts = {
    "Arial", "Helvetica", "Verdana", "Tahoma", "Times New Roman",
    "Georgia", "Courier New", "Consolas", "Trebuchet MS", "Impact", 
    "Roboto", "Open Sans", "Ubuntu", "Segoe UI", "Noto Sans", 
    "Liberation Sans", "DejaVu Sans", "Comic Sans MS", "Lucida Console",
    "Palatino Linotype", "Book Antiqua", "Garamond", "Century Gothic",
    "Calibri", "Cambria", "Candara", "Franklin Gothic Medium"
}

local cached_system_fonts = nil
local font_search_text = ""

local function LoadCachedFonts()
    local cached = r.GetExtState("TK_Transport", "cached_system_fonts")
    if cached and cached ~= "" then
        local fonts = {}
        for font in cached:gmatch("[^|]+") do
            table.insert(fonts, font)
        end
        if #fonts > 0 then
            cached_system_fonts = fonts
            return true
        end
    end
    return false
end

local function SaveCachedFonts(fonts)
    local str = table.concat(fonts, "|")
    r.SetExtState("TK_Transport", "cached_system_fonts", str, true)
end

local function ScanSystemFonts()
    local fonts = {}
    local seen = {}
    
    local function add_font(name)
        name = name:gsub("%s*%(TrueType%)%s*$", "")
        name = name:gsub("%s*%(OpenType%)%s*$", "")
        name = name:gsub("%s*Bold%s*Italic%s*$", "")
        name = name:gsub("%s*Bold%s*$", "")
        name = name:gsub("%s*Italic%s*$", "")
        name = name:gsub("%s*Light%s*$", "")
        name = name:gsub("%s*Medium%s*$", "")
        name = name:gsub("%s*Semibold%s*$", "")
        name = name:gsub("%s*Black%s*$", "")
        name = name:gsub("%s*Thin%s*$", "")
        name = name:gsub("%s*Regular%s*$", "")
        name = name:gsub("%s+$", "")
        
        if name ~= "" and #name > 1 and not seen[name:lower()] then
            seen[name:lower()] = true
            table.insert(fonts, name)
        end
    end
    
    local os_name = r.GetOS()
    
    if os_name:match("Win") then
        local p = io.popen('reg query "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts" 2>nul')
        if p then
            for line in p:lines() do
                local font_name = line:match("^%s+(.-)%s+REG_SZ")
                if font_name then
                    add_font(font_name)
                end
            end
            p:close()
        end
        
    elseif os_name:match("OSX") or os_name:match("macOS") then
        local p = io.popen('system_profiler SPFontsDataType 2>/dev/null | grep "Full Name:" | cut -d: -f2')
        if p then
            for line in p:lines() do
                local name = line:match("^%s*(.-)%s*$")
                if name then add_font(name) end
            end
            p:close()
        end
        
        if #fonts == 0 then
            local p2 = io.popen('fc-list : family 2>/dev/null | sort -u')
            if p2 then
                for line in p2:lines() do
                    local name = line:match("^%s*(.-)%s*$")
                    if name then add_font(name) end
                end
                p2:close()
            end
        end
        
    else
        local p = io.popen('fc-list : family 2>/dev/null | sort -u')
        if p then
            for line in p:lines() do
                local name = line:match("^%s*(.-)%s*$")
                if name and name ~= "" then
                    for part in name:gmatch("[^,]+") do
                        part = part:match("^%s*(.-)%s*$")
                        if part then add_font(part) end
                    end
                end
            end
            p:close()
        end
    end
    
    if #fonts > 0 then
        table.sort(fonts, function(a, b) return a:lower() < b:lower() end)
        cached_system_fonts = fonts
        SaveCachedFonts(fonts)
        return fonts, #fonts
    end
    
    return nil, 0
end

local function GetFontList(use_system_fonts)
    if not use_system_fonts then
        return default_fonts
    end
    
    if cached_system_fonts then
        return cached_system_fonts
    end
    
    LoadCachedFonts()
    if cached_system_fonts then
        return cached_system_fonts
    end
    
    return default_fonts
end

local function HasCachedSystemFonts()
    if cached_system_fonts then return true end
    return LoadCachedFonts()
end

local cb_section_states = {
    basic_open = true,
    group_open = false,
    colors_open = false,
    left_open = false,
    right_open = false,
    actions_open = false,  
    toggle_open = false,
}

-- One heading style for every settings section (also used by TK_TRANSPORT.lua)
ButtonEditor.HEADER_COLOR = 0x8FB8F0FF

function ButtonEditor.HeaderText(ctx, text)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), ButtonEditor.HEADER_COLOR)
    r.ImGui_Text(ctx, text)
    r.ImGui_PopStyleColor(ctx)
end

function ButtonEditor.SectionHeader(ctx, text, hint)
    r.ImGui_Spacing(ctx)
    ButtonEditor.HeaderText(ctx, text)
    if hint then
        r.ImGui_SameLine(ctx)
        r.ImGui_TextDisabled(ctx, hint)
    end
    r.ImGui_Separator(ctx)
    r.ImGui_Spacing(ctx)
end
local SectionHeader = ButtonEditor.SectionHeader

-- Four editor columns that follow the available width instead of fixed pixels
local function EditorColumns(ctx, indent)
    indent = indent or 0
    local avail = r.ImGui_GetContentRegionAvail(ctx)
    local col_w = math.max(110, math.floor((avail - indent) / 4))
    return indent, indent + col_w, indent + col_w * 2, indent + col_w * 3
end

-- "(Toggle active - ... in Toggle view)" where "Toggle view" switches to that view
local function ToggleViewLink(ctx, what)
    r.ImGui_TextDisabled(ctx, "(Toggle active - " .. what .. " in")
    r.ImGui_SameLine(ctx, 0, 4)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0xFFFFFF18)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0xFFFFFF30)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), ButtonEditor.HEADER_COLOR)
    if r.ImGui_SmallButton(ctx, "Toggle view##tvl_" .. what) then
        cb_section_states.actions_open = false
        cb_section_states.toggle_open = true
    end
    r.ImGui_PopStyleColor(ctx, 4)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Open the Toggle settings of this button")
    end
    r.ImGui_SameLine(ctx, 0, 0)
    r.ImGui_TextDisabled(ctx, ")")
end

-- Opt-in for decorative buttons: draw them in the Background Buttons layer
local function DrawBehindCheckbox(ctx, button, custom_buttons, col)
    if not button.image_only then return end
    r.ImGui_SameLine(ctx)
    r.ImGui_SetCursorPosX(ctx, col)
    local rv_db
    rv_db, button.draw_behind = r.ImGui_Checkbox(ctx, "Behind Transport", button.draw_behind or false)
    if rv_db then
        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Draw this decorative button behind the transport elements.\nMove the 'Background Buttons' layer in Settings > General > Z-Order (Layer) to change its depth.")
    end
end

local import_window = {
    open = false,
    ctx = nil,
    title = "Import Buttons from Other Presets"
}

local icon_check_window = {
    open = false,
    ctx = nil,
    title = "Icon Health Check"
}

-- Style clipboard for copy/paste functionality
local style_clipboard = {
    has_data = false,
    data = {},
    -- Which properties to copy (saved preferences)
    copy_settings = {
        width = true,
        height = true,
        border = true,
        use_icon = true,
        image_tinting = true,
        show_text = true,
        vertical_text = true,
        text_position = true,
        color_base = true,
        color_hover = true,
        color_active = true,
        color_text = true,
        color_border = true,
        invisible_bg = true,
        toggle_colors = true,
        font = true,
        font_size = true,
        font_style = true,
        rounding = true,
        border_thickness = true,
        shape = true,
    },
    -- Keys captured by the last copy, so nil values (= defaults) are pasted too
    keys = {}
}

local style_settings_window = {
    open = false,
    ctx = nil,
    title = "Copy Style Settings"
}

local action_finder = {
    open = false,
    search_text = "",
    results = {},
    selected_index = -1,
    target_button = nil,
    target_action_type = "left_click",
    target_menu_idx = nil,
    needs_search = false,
    cache = nil,
    cache_time = 0
}

local function OpenActionFinder(target_button_idx, action_type, initial_search)
    action_finder.open = true
    action_finder.target_button = target_button_idx
    action_finder.target_action_type = action_type
    action_finder.search_text = initial_search or ""
    action_finder.results = {}
    action_finder.selected_index = -1
    action_finder.needs_search = (action_finder.search_text ~= "" and #action_finder.search_text >= 2)
end

local function BuildActionCache()
    if not r.CF_EnumerateActions then
        return nil
    end
    
    local cache = {main = {}, midi = {}}
    
    local idx = 0
    while true do
        local cmd_id = r.CF_EnumerateActions(0, idx, "")
        if cmd_id == 0 then break end
        local cmd_name = r.CF_GetCommandText(0, cmd_id)
        if cmd_name and cmd_name ~= "" then
            local cmd_str = tostring(cmd_id)
            if cmd_id >= 65536 then
                cmd_str = "_" .. r.ReverseNamedCommandLookup(cmd_id)
            end
            table.insert(cache.main, {
                name = cmd_name,
                id = cmd_id,
                cmd = cmd_str
            })
        end
        idx = idx + 1
    end
    
    idx = 0
    while true do
        local cmd_id = r.CF_EnumerateActions(32060, idx, "")
        if cmd_id == 0 then break end
        local cmd_name = r.CF_GetCommandText(32060, cmd_id)
        if cmd_name and cmd_name ~= "" then
            local cmd_str = tostring(cmd_id)
            if cmd_id >= 65536 then
                cmd_str = "_" .. r.ReverseNamedCommandLookup(cmd_id)
            end
            table.insert(cache.midi, {
                name = cmd_name,
                id = cmd_id,
                cmd = cmd_str
            })
        end
        idx = idx + 1
    end
    
    return cache
end

local function SearchActions(search_text, max_results)
    max_results = max_results or 50
    
    if not action_finder.cache then
        action_finder.cache = BuildActionCache()
    end
    
    if not action_finder.cache then
        return {}
    end
    
    local results = {}
    local search_normalized = search_text:lower():gsub("[%s_%-%.]+", " ")
    
    local function normalize(str)
        return str:lower():gsub("[%s_%-%.]+", " ")
    end
    
    local function fuzzy_match(name, search)
        local name_norm = normalize(name)
        if name_norm:find(search, 1, true) then
            return true
        end
        local search_words = {}
        for word in search:gmatch("%S+") do
            table.insert(search_words, word)
        end
        for _, word in ipairs(search_words) do
            if not name_norm:find(word, 1, true) then
                return false
            end
        end
        return #search_words > 0
    end
    
    for _, action in ipairs(action_finder.cache.main) do
        if fuzzy_match(action.name, search_normalized) then
            table.insert(results, {
                name = action.name,
                cmd = action.cmd,
                section = 0,
                section_name = "Main"
            })
            if #results >= max_results then break end
        end
    end
    
    if #results < max_results then
        for _, action in ipairs(action_finder.cache.midi) do
            if fuzzy_match(action.name, search_normalized) then
                table.insert(results, {
                    name = action.name,
                    cmd = action.cmd,
                    section = 1,
                    section_name = "MIDI"
                })
                if #results >= max_results then break end
            end
        end
    end
    
    return results
end

-- Auto align spacing setting
local auto_align_spacing = 3  -- default 3px

-- New button placement spacing (shared with custom_buttons.lua)
local new_button_spacing = 5  -- default 5px

-- Load auto align spacing from ExtState
local function LoadAutoAlignSpacing()
    local value = r.GetExtState("TK_TRANSPORT_BUTTON_EDITOR", "auto_align_spacing")
    if value and value ~= "" then
        local num = tonumber(value)
        if num and num >= 0 and num <= 50 then
            auto_align_spacing = num
        end
    end
end

-- Save auto align spacing to ExtState
local function SaveAutoAlignSpacing()
    r.SetExtState("TK_TRANSPORT_BUTTON_EDITOR", "auto_align_spacing", tostring(auto_align_spacing), true)
end

-- Load new button spacing from ExtState
local function LoadNewButtonSpacing()
    local value = r.GetExtState("TK_TRANSPORT_BUTTON_EDITOR", "new_button_spacing")
    if value and value ~= "" then
        local num = tonumber(value)
        if num and num >= 0 and num <= 50 then
            new_button_spacing = num
        end
    end
end

-- Save new button spacing to ExtState
local function SaveNewButtonSpacing()
    r.SetExtState("TK_TRANSPORT_BUTTON_EDITOR", "new_button_spacing", tostring(new_button_spacing), true)
end

-- Getter for new button spacing (used by custom_buttons.lua)
function ButtonEditor.GetNewButtonSpacing()
    return new_button_spacing
end

-- Load style copy settings from ExtState
local function LoadStyleCopySettings()
    for key, _ in pairs(style_clipboard.copy_settings) do
        local value = r.GetExtState("TK_TRANSPORT_BUTTON_STYLE", key)
        if value == "true" then
            style_clipboard.copy_settings[key] = true
        elseif value == "false" then
            style_clipboard.copy_settings[key] = false
        end
        -- If value is empty, keep the default
    end
end

-- Save style copy settings to ExtState
local function SaveStyleCopySettings()
    for key, value in pairs(style_clipboard.copy_settings) do
        r.SetExtState("TK_TRANSPORT_BUTTON_STYLE", key, tostring(value), true)
    end
end

-- Load settings on module initialization
LoadStyleCopySettings()
LoadAutoAlignSpacing()
LoadNewButtonSpacing()

local function to_int(value, default)
    value = tonumber(value)
    if not value then return default end
    return math.floor(value + 0.5)
end

local function clamp(value, min_val, max_val)
    if min_val and value < min_val then value = min_val end
    if max_val and value > max_val then value = max_val end
    return value
end

local function sanitize_button_xy(button, canvas_width, canvas_height)
    canvas_width = clamp(to_int(canvas_width, 1), 1)
    canvas_height = clamp(to_int(canvas_height, 1), 1)

    local changed = false

    local orig_px = button.position_px
    local orig_frac_x = button.position
    local px = tonumber(orig_px)
    if px == nil then
        px = (tonumber(button.position) or 0) * canvas_width
    end
    local new_px = clamp(to_int(px, 0), 0, canvas_width)
    if new_px ~= orig_px then changed = true end
    button.position_px = new_px

    local new_frac_x = (tonumber(new_px) or 0) / math.max(1, canvas_width)
    if orig_frac_x == nil or math.abs(new_frac_x - orig_frac_x) > 1e-9 then
        changed = true
        button.position = new_frac_x
    end

    local fallback_y = (tonumber(button.position_y) or 0.15) * canvas_height
    local orig_py = button.position_y_px
    local orig_frac_y = button.position_y
    local py = tonumber(orig_py)
    if py == nil then
        py = fallback_y
    end
    local new_py = clamp(to_int(py, fallback_y), -100, canvas_height)
    if new_py ~= orig_py then changed = true end
    button.position_y_px = new_py

    local new_frac_y = (tonumber(new_py) or 0) / math.max(1, canvas_height)
    if orig_frac_y == nil or math.abs(new_frac_y - orig_frac_y) > 1e-9 then
        changed = true
        button.position_y = new_frac_y
    end

    return canvas_width, canvas_height, changed
end

local function ShowCBSectionHeader(ctx, title, state_key)
    r.ImGui_Text(ctx, title)
    r.ImGui_SameLine(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    if r.ImGui_Button(ctx, (cb_section_states[state_key] and "-##" or "+##") .. title) then
        cb_section_states[state_key] = not cb_section_states[state_key]
    end
    r.ImGui_PopStyleVar(ctx)
    r.ImGui_PopStyleColor(ctx, 3)
    return cb_section_states[state_key]
end

function GetIconFiles()
    local icons = {}
    local resource_path = r.GetResourcePath() .. "/Data/toolbar_icons"
    local idx = 0
    
    while true do
        local file = r.EnumerateFiles(resource_path, idx)
        if not file then break end
        if file:match("%.png$") then
            table.insert(icons, file)
        end
        idx = idx + 1
    end
    return icons
end

local function MoveItem(t, from, to)
    if to < 1 or to > #t or from == to then return false end
    t[from], t[to] = t[to], t[from]
    return true
end

local function MoveItemToPosition(t, from, to)
    if from == to or from < 1 or from > #t or to < 1 or to > #t then 
        return false 
    end
    
    local item = table.remove(t, from)
    local insert_pos = to
    if from < to then
        insert_pos = to - 1
    end
    table.insert(t, insert_pos, item)
    return true
end

local function EnsureUniqueIDs(items)
    local max_id = 0
    for _, item in ipairs(items) do
        if item.unique_id and item.unique_id > max_id then
            max_id = item.unique_id
        end
    end
    for _, item in ipairs(items) do
        if not item.unique_id then
            max_id = max_id + 1
            item.unique_id = max_id
        end
    end
    return max_id
end

local function GetIndexByID(items, unique_id)
    if not unique_id then return nil end
    for idx, item in ipairs(items) do
        if item.unique_id == unique_id then
            return idx
        end
    end
    return nil
end

local function GetItemDepth(items, item)
    if not item.parent_id then return 0 end
    
    local depth = 0
    local current_parent_id = item.parent_id
    
    while current_parent_id and depth < 10 do 
        depth = depth + 1
        local parent_item = nil
        for _, it in ipairs(items) do
            if it.unique_id == current_parent_id then
                parent_item = it
                break
            end
        end
        if not parent_item then break end
        current_parent_id = parent_item.parent_id
    end
    
    return depth
end

local function GetFolderColor(depth)
    local colors = {
        [0] = 0x4A5A7A88,  -- Level 0: Blue-purple
        [1] = 0x5A6A4A88,  -- Level 1: Green-grey
        [2] = 0x7A5A4A88,  -- Level 2: Brown-orange
        [3] = 0x6A4A7A88,  -- Level 3: Purple
    }
    return colors[depth] or colors[3] 
end

local function GetDisplayOrder(items)
    local display_order = {}
    
    local function AddItemAndChildren(idx, item, depth)
        table.insert(display_order, {idx = idx, depth = depth or 0})
        
        if item.is_submenu then
            for child_idx, child_item in ipairs(items) do
                if child_item.parent_id == item.unique_id then
                    AddItemAndChildren(child_idx, child_item, (depth or 0) + 1)
                end
            end
        end
    end
    
    for idx, item in ipairs(items) do
        if not item.parent_id then
            AddItemAndChildren(idx, item, 0)
        end
    end
    
    return display_order
end

-- Copy-style settings, grouped the same way as the editor sections
local STYLE_COPY_GROUPS = {
    { label = "Size", items = {
        { "width", "Width / Icon Size" },
        { "height", "Height" },
    }},
    { label = "Button Image", items = {
        { "use_icon", "Icon / Image" },
        { "image_tinting", "Image Tinting (incl. ON/OFF)" },
        { "shape", "Shape / Image Only" },
    }},
    { label = "Button Border", items = {
        { "border", "Show Border" },
        { "color_border", "Border Color" },
        { "border_thickness", "Thickness" },
        { "rounding", "Rounding" },
    }},
    { label = "Button Color", items = {
        { "color_base", "Normal" },
        { "color_hover", "Hover" },
        { "color_active", "Active" },
        { "invisible_bg", "Invisible BG" },
        { "toggle_colors", "Toggle ON/OFF Colors" },
    }},
    { label = "Button Text", items = {
        { "show_text", "Show Text" },
        { "vertical_text", "Vertical" },
        { "text_position", "Position" },
        { "color_text", "Text Colors" },
        { "font", "Font" },
        { "font_size", "Font Size" },
        { "font_style", "Font Style" },
    }},
}

-- Which groups go in the left and right column
local STYLE_COPY_COLUMNS = { { 1, 2, 3 }, { 4, 5 } }

local STYLE_COPY_PRESETS = {
    { label = "Colors only", keys = { "color_base", "color_hover", "color_active", "color_text",
        "color_border", "toggle_colors", "image_tinting", "invisible_bg" } },
    { label = "Layout only", keys = { "width", "height", "text_position", "vertical_text", "shape" } },
}

local function SetAllStyleCopySettings(value)
    for k, _ in pairs(style_clipboard.copy_settings) do
        style_clipboard.copy_settings[k] = value
    end
    SaveStyleCopySettings()
end

local function DrawStyleCopyGroup(ctx, group)
    local settings = style_clipboard.copy_settings

    -- Group header: a checkbox over all items, shown as mixed when partly selected
    local mask, flags = 0, 0
    for i, item in ipairs(group.items) do
        local bit = 1 << (i - 1)
        mask = mask | bit
        if settings[item[1]] then flags = flags | bit end
    end
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFD27AFF)
    local rv, new_flags = r.ImGui_CheckboxFlags(ctx, group.label .. "##grp_" .. group.label, flags, mask)
    r.ImGui_PopStyleColor(ctx)
    if rv then
        for i, item in ipairs(group.items) do
            settings[item[1]] = (new_flags & (1 << (i - 1))) ~= 0
        end
        SaveStyleCopySettings()
    end

    r.ImGui_Indent(ctx, 18)
    for _, item in ipairs(group.items) do
        local changed
        changed, settings[item[1]] = r.ImGui_Checkbox(ctx, item[2] .. "##sc_" .. item[1], settings[item[1]])
        if changed then SaveStyleCopySettings() end
    end
    r.ImGui_Unindent(ctx, 18)
    r.ImGui_Spacing(ctx)
end

-- Function to show style copy settings window
local function ShowStyleSettingsWindow(ctx)
    if not style_settings_window.open then return end

    local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_AlwaysAutoResize()
    local visible, open = r.ImGui_Begin(ctx, style_settings_window.title, true, flags)

    if visible then
        local total, enabled = 0, 0
        for _, value in pairs(style_clipboard.copy_settings) do
            total = total + 1
            if value then enabled = enabled + 1 end
        end
        r.ImGui_Text(ctx, "Properties to copy:")
        r.ImGui_SameLine(ctx)
        r.ImGui_TextDisabled(ctx, string.format("%d of %d selected", enabled, total))
        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)

        for col, group_ids in ipairs(STYLE_COPY_COLUMNS) do
            if col > 1 then r.ImGui_SameLine(ctx, 0, 30) end
            r.ImGui_BeginGroup(ctx)
            for _, gi in ipairs(group_ids) do
                DrawStyleCopyGroup(ctx, STYLE_COPY_GROUPS[gi])
            end
            r.ImGui_EndGroup(ctx)
        end

        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)

        r.ImGui_AlignTextToFramePadding(ctx)
        r.ImGui_TextDisabled(ctx, "Quick:")
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "All") then SetAllStyleCopySettings(true) end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "None") then SetAllStyleCopySettings(false) end
        for _, preset in ipairs(STYLE_COPY_PRESETS) do
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, preset.label) then
                for k, _ in pairs(style_clipboard.copy_settings) do
                    style_clipboard.copy_settings[k] = false
                end
                for _, k in ipairs(preset.keys) do
                    style_clipboard.copy_settings[k] = true
                end
                SaveStyleCopySettings()
            end
        end

        local close_w = 70
        r.ImGui_SameLine(ctx)
        local avail = r.ImGui_GetContentRegionAvail(ctx)
        if avail > close_w then
            r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + avail - close_w)
        end
        if r.ImGui_Button(ctx, "Close", close_w) then
            style_settings_window.open = false
        end

        r.ImGui_End(ctx)
    end

    if not open then
        style_settings_window.open = false
    end
end

-- Function to copy style from button
local function CopyButtonStyle(button)
    if not button then return end
    
    style_clipboard.data = {}
    style_clipboard.keys = {}
    local settings = style_clipboard.copy_settings

    local function take(...)
        for _, key in ipairs({...}) do
            style_clipboard.data[key] = button[key]
            style_clipboard.keys[#style_clipboard.keys + 1] = key
        end
    end

    if settings.width then take("width") end
    if settings.height then take("height") end
    if settings.border then take("show_border") end
    if settings.use_icon then
        take("use_icon", "icon_name", "use_image", "image_path", "is_single_state_icon")
    end
    if settings.image_tinting then
        take("use_image_tinting", "image_tint_normal", "image_tint_hover", "image_tint_pressed",
             "image_tint_on", "image_tint_off")
    end
    if settings.invisible_bg then take("invisible_bg") end
    if settings.show_text then take("show_text_with_icon") end
    if settings.vertical_text then take("vertical_text") end
    if settings.text_position then take("text_position") end
    if settings.color_base then take("color") end
    if settings.color_hover then take("hover_color") end
    if settings.color_active then take("active_color") end
    if settings.color_text then
        take("text_color", "text_color_hover", "text_color_active", "text_color_on", "text_color_off")
    end
    if settings.color_border then take("border_color") end
    if settings.toggle_colors then take("toggle_on_color", "toggle_off_color") end
    if settings.font then take("font_name", "use_system_fonts") end
    if settings.font_size then take("font_size") end
    if settings.font_style then take("font_style") end
    if settings.rounding then take("rounding") end
    if settings.border_thickness then take("border_thickness") end
    if settings.shape then
        take("use_shape", "shape_type", "show_shape_border", "image_only", "draw_behind")
    end

    style_clipboard.has_data = true
end

-- Function to paste style to button
local function PasteButtonStyle(button)
    if not button or not style_clipboard.has_data then return false end
    
    local changed = false
    
    for _, key in ipairs(style_clipboard.keys) do
        local value = style_clipboard.data[key]
        if key == "image_path" then
            if button.image_path ~= value then
                button.image_path = value
                button.image = nil
                changed = true
            end
        elseif key == "icon_name" then
            -- Special handling for icons - also clear the cached icon
            if button.icon_name ~= value then
                local ButtonRenderer = require('button_renderer')
                if button.icon_name and ButtonRenderer.image_cache[button.icon_name] then
                    ButtonRenderer.image_cache[button.icon_name] = nil
                end
                button.icon_name = value
                button.icon = nil
                changed = true
            end
        elseif key == "font_name" or key == "font_size" or key == "font_style" then
            if button[key] ~= value then
                button[key] = value
                button.font = nil
                changed = true
            end
        else
            -- Regular property copy
            if button[key] ~= value then
                button[key] = value
                changed = true
            end
        end
    end
    
    return changed
end

-- Function to paste style to all buttons in a group
local function PasteStyleToGroup(button, custom_buttons)
    if not button or not button.group or button.group == "" then return false end
    if not style_clipboard.has_data then return false end
    
    local changed = false
    local gname = button.group
    
    for _, b in ipairs(custom_buttons.buttons) do
        if b.group == gname then
            -- Use PasteButtonStyle for each button in the group
            if PasteButtonStyle(b) then
                changed = true
            end
        end
    end
    
    return changed
end

-- Function to calculate actual button width including icon and text
local function CalculateButtonWidth(ctx, button)
    if button.use_icon and button.icon_name then
        if button.show_text_with_icon and button.name and button.name ~= "" then
            -- Icon + text mode
            local icon_size = button.width or 100
            local icon_padding = (button.show_border ~= false) and 4 or 0
            local separator_width = (button.show_border ~= false) and 12 or 4
            local padding = 8
            
            -- Calculate text size (need to push font if custom)
            local font_pushed = false
            if button.font_name and button.font_size then
                if not button.font then
                    button.font = r.ImGui_CreateFont(button.font_name, button.font_size)
                end
                if button.font and r.ImGui_ValidatePtr(button.font, 'ImGui_Font*') then
                    r.ImGui_PushFont(ctx, button.font, button.font_size)
                    font_pushed = true
                end
            end
            
            local text_size = r.ImGui_CalcTextSize(ctx, button.name)
            
            if font_pushed then
                r.ImGui_PopFont(ctx)
            end
            
            local total_width = icon_padding + icon_size + separator_width + text_size + padding
            return total_width
        else
            -- Icon only mode
            return button.width or 100
        end
    else
        -- Text only mode
        local font_pushed = false
        if button.font_name and button.font_size then
            if not button.font then
                button.font = r.ImGui_CreateFont(button.font_name, button.font_size)
            end
            if button.font and r.ImGui_ValidatePtr(button.font, 'ImGui_Font*') then
                r.ImGui_PushFont(ctx, button.font, button.font_size)
                font_pushed = true
            end
        end
        
        local text_size = r.ImGui_CalcTextSize(ctx, button.name or "")
        local padding = 16  -- ImGui default button padding
        
        if font_pushed then
            r.ImGui_PopFont(ctx)
        end
        
        -- Use either calculated width or button.width, whichever is larger
        local calculated = text_size + padding
        return math.max(calculated, button.width or 0)
    end
end



-- Shared look for the preset bars at the bottom of the settings window
-- (transport presets and button presets use the same layout and colors)
ButtonEditor.PRESET_BAR = {
    label_color = 0x8FB8F0FF,
    unsaved_colors = { 0xC07A20FF, 0xD88A2AFF, 0xE89A3AFF },
    combo_fraction = 0.25,
    placeholder = "Select preset...",
    new_name_hint = "New preset name",
}

function ButtonEditor.PresetBarLabel(ctx, text)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), ButtonEditor.PRESET_BAR.label_color)
    r.ImGui_Text(ctx, text)
    r.ImGui_PopStyleColor(ctx)
    r.ImGui_SameLine(ctx)
end

-- Resave button; highlighted while there are unsaved changes
function ButtonEditor.PresetBarResave(ctx, unsaved)
    local c = ButtonEditor.PRESET_BAR.unsaved_colors
    if unsaved then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), c[1])
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), c[2])
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), c[3])
    end
    local clicked = r.ImGui_Button(ctx, "Resave")
    if unsaved then r.ImGui_PopStyleColor(ctx, 3) end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, unsaved and "Unsaved changes - click to save them into this preset" or "Save into the current preset")
    end
    return clicked
end

-- Width left for the new-name input, after Save New and the right-hand buttons
function ButtonEditor.PresetBarInputWidth(ctx, right_labels)
    local spacing = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    local pad = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding()) * 2
    local used = r.ImGui_CalcTextSize(ctx, "Save New") + pad + spacing
    for _, label in ipairs(right_labels) do
        used = used + r.ImGui_CalcTextSize(ctx, label) + pad + spacing
    end
    local avail = r.ImGui_GetContentRegionAvail(ctx)
    return math.max(80, math.floor(avail - used))
end

function ButtonEditor.ShowPresetsInline(ctx, custom_buttons, opts)
    opts = opts or {}
    local bar = ButtonEditor.PRESET_BAR
    local presets = custom_buttons.GetButtonPresets()
    local current_preset = custom_buttons.current_preset or bar.placeholder
    local avail_w1, _ = r.ImGui_GetContentRegionAvail(ctx)
    r.ImGui_SetNextItemWidth(ctx, math.max(120, math.floor(avail_w1 * bar.combo_fraction)))
    if r.ImGui_BeginCombo(ctx, "##ButtonPresetCombo", current_preset, r.ImGui_ComboFlags_HeightLargest()) then
        for _, preset in ipairs(presets) do
            if preset and type(preset) == "string" then
                if r.ImGui_Selectable(ctx, preset, preset == current_preset) then
                    custom_buttons.LoadButtonPreset(preset)
                    r.SetExtState("TK_TRANSPORT", "last_button_preset", preset, true)
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    has_unsaved_changes = false
                end
                if preset == current_preset then r.ImGui_SetItemDefaultFocus(ctx) end
            end
        end
        r.ImGui_EndCombo(ctx)
    end

    r.ImGui_SameLine(ctx)
    if ButtonEditor.PresetBarResave(ctx, has_unsaved_changes) and custom_buttons.current_preset then
        custom_buttons.SaveButtonPreset(custom_buttons.current_preset)
        has_unsaved_changes = false
    end

    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Delete") and custom_buttons.current_preset then
        local answer = r.ShowMessageBox("Delete button preset '" .. custom_buttons.current_preset .. "'?\n\nThis action cannot be undone.", "Delete Button Preset", 4)
        if answer == 6 then
            custom_buttons.DeleteButtonPreset(custom_buttons.current_preset)
        end
    end

    
    if r.ImGui_BeginPopupModal(ctx, "ConfirmClearAll", nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then
        r.ImGui_Text(ctx, "Are you sure you want to remove all buttons?")
        r.ImGui_Text(ctx, "This will give you an empty preset.")
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, "Yes, Clear All", 120) then
            custom_buttons.buttons = {}
            custom_buttons.current_edit = nil
            custom_buttons.current_preset = nil
            custom_buttons.SaveCurrentButtons()
            r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Cancel", 120) then
            r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_EndPopup(ctx)
    end

    if not new_preset_name then new_preset_name = "" end
    r.ImGui_SameLine(ctx)
    r.ImGui_SetNextItemWidth(ctx, ButtonEditor.PresetBarInputWidth(ctx, { "Clear", "Action" }))
    local rv
    rv, new_preset_name = r.ImGui_InputTextWithHint(ctx, "##ButtonNewPreset", bar.new_name_hint, new_preset_name)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Save New##SaveNew") and new_preset_name ~= "" then
        if custom_buttons.SaveButtonPreset(new_preset_name) then
            new_preset_name = ""
            has_unsaved_changes = false
        end
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Save as new preset")
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Clear") then
        r.ImGui_OpenPopup(ctx, "ConfirmClearAll")
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Remove all buttons (asks first)")
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Action") and custom_buttons.current_preset then
        local cmd_id = custom_buttons.RegisterCommandToLoadPreset(custom_buttons.current_preset)
        if cmd_id ~= 0 then
            r.ImGui_OpenPopup(ctx, "ActionCreatedPopup")
        end
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Creates an Action that loads this preset (for keybinds/toolbars)")
    end
    
    if r.ImGui_BeginPopup(ctx, "ActionCreatedPopup") then
        r.ImGui_Text(ctx, "Action created! You can find it in the action list as:")
        r.ImGui_Text(ctx, "TK_TRANSPORT_LOAD_PRESET_" .. custom_buttons.current_preset)
        if r.ImGui_Button(ctx, "OK") then
            r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_EndPopup(ctx)
    end
end

-- Rows the group bar always takes, so the pane above can reserve the space
function ButtonEditor.GroupBarHeight(ctx)
    return r.ImGui_GetFrameHeightWithSpacing(ctx) * 2 + 8
end

-- Fixed group bar under the button settings: everything here acts on the whole
-- group of the selected button, not on the button itself. Always drawn with the
-- same height (greyed out when the button has no group) so the layout stays put.
function ButtonEditor.ShowGroupBar(ctx, custom_buttons, opts)
    opts = opts or {}
    local button = custom_buttons.current_edit and custom_buttons.buttons[custom_buttons.current_edit]
    if not button then return end
    local gname = button.group or ""
    local in_group = gname ~= ""

    local gcount = 0
    local all_visible = true
    if in_group then
        for _, b in ipairs(custom_buttons.buttons) do
            if b.group == gname then
                gcount = gcount + 1
                if not b.visible then all_visible = false end
            end
        end
    end

    local raw_w = opts.canvas_width or r.ImGui_GetWindowWidth(ctx)
    local raw_h = opts.canvas_height or r.ImGui_GetWindowHeight(ctx)
    local canvas_w = clamp(to_int(raw_w, 1), 1)
    local canvas_h = clamp(to_int(raw_h, 1), 1)

    local function adjust_group(dx, dy)
        local any_changed = false
        for _, b in ipairs(custom_buttons.buttons) do
            if b.group == gname then
                local _, _, sanitized = sanitize_button_xy(b, canvas_w, canvas_h)
                if sanitized then any_changed = true end

                if dx ~= 0 then
                    local new_px = clamp(to_int((tonumber(b.position_px) or 0) + dx, 0), 0, canvas_w)
                    if new_px ~= b.position_px then
                        b.position_px = new_px
                        b.position = new_px / math.max(1, canvas_w)
                        any_changed = true
                    end
                end
                if dy ~= 0 then
                    local new_py = clamp(to_int((tonumber(b.position_y_px) or 0) + dy, 0), -100, canvas_h)
                    if new_py ~= b.position_y_px then
                        b.position_y_px = new_py
                        b.position_y = new_py / math.max(1, canvas_h)
                        any_changed = true
                    end
                end
            end
        end
        if any_changed then
            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
        end
    end

    -- Row 1: which group, visibility, nudge
    r.ImGui_AlignTextToFramePadding(ctx)
    ButtonEditor.HeaderText(ctx, "Group:")
    r.ImGui_SameLine(ctx)
    if in_group then
        r.ImGui_TextColored(ctx, 0x00FF88FF, gname .. " (" .. gcount .. " buttons)")
    else
        r.ImGui_TextDisabled(ctx, "Not in a group - assign one at the top of Properties")
    end

    r.ImGui_BeginDisabled(ctx, not in_group)

    if in_group then
        r.ImGui_SameLine(ctx, 0, 20)
        local rv_hide
        rv_hide, all_visible = r.ImGui_Checkbox(ctx, "Visible##HideGroup", all_visible)
        if rv_hide then
            for _, b in ipairs(custom_buttons.buttons) do
                if b.group == gname then b.visible = all_visible end
            end
            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
        end

        r.ImGui_SameLine(ctx, 0, 20)
        if r.ImGui_Button(ctx, "←##grpMoveLeft") then adjust_group(-1, 0) end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Move entire group 1 pixel left") end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "→##grpMoveRight") then adjust_group(1, 0) end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Move entire group 1 pixel right") end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "↑##grpMoveUp") then adjust_group(0, -1) end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Move entire group 1 pixel up") end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "↓##grpMoveDown") then adjust_group(0, 1) end
        if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Move entire group 1 pixel down") end
    end

    -- Row 2: alignment and style
    if r.ImGui_Button(ctx, "Align Y") then
        for _, b in ipairs(custom_buttons.buttons) do
            if b.group == gname then
                b.position_y = button.position_y
                b.position_y_px = button.position_y_px
                sanitize_button_xy(b, canvas_w, canvas_h)
            end
        end
        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
    end
    if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
        r.ImGui_SetTooltip(ctx, "Set all buttons in this group to the Y position of this button")
    end

    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Auto Align X") then
        local group_buttons = {}
        for _, b in ipairs(custom_buttons.buttons) do
            if b.group == gname then
                table.insert(group_buttons, b)
            end
        end

        table.sort(group_buttons, function(a, b)
            return (a.position_px or 0) < (b.position_px or 0)
        end)

        -- Keep the leftmost button where it is and line the rest up after it
        local current_x = group_buttons[1] and group_buttons[1].position_px or 0
        for _, b in ipairs(group_buttons) do
            b.position_px = current_x
            b.position = current_x / math.max(1, canvas_w)
            sanitize_button_xy(b, canvas_w, canvas_h)
            current_x = current_x + CalculateButtonWidth(ctx, b) + auto_align_spacing
        end

        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
    end
    if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
        r.ImGui_SetTooltip(ctx, "Auto-align buttons horizontally with custom spacing\n(calculates actual width including text and icons)")
    end

    r.ImGui_SameLine(ctx)
    r.ImGui_SetNextItemWidth(ctx, 40)
    local rv, new_spacing = r.ImGui_InputDouble(ctx, "px spacing##alignSpacing", auto_align_spacing, 0, 0, "%.0f")
    if rv then
        auto_align_spacing = clamp(to_int(new_spacing, 3), 0, 50)
        SaveAutoAlignSpacing()
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Spacing between buttons for Auto Align X (0-50 pixels)") end

    r.ImGui_SameLine(ctx, 0, 20)
    local can_paste_group = in_group and style_clipboard.has_data
    r.ImGui_BeginDisabled(ctx, not can_paste_group)
    if can_paste_group then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00AA44FF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x10BB55FF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x20CC66FF)
    end
    if r.ImGui_Button(ctx, "Paste Style to Group") and can_paste_group then
        if PasteStyleToGroup(button, custom_buttons) then
            custom_buttons.SaveCurrentButtons()
            has_unsaved_changes = true
        end
    end
    if can_paste_group then
        r.ImGui_PopStyleColor(ctx, 3)
    end
    if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
        if not in_group then
            r.ImGui_SetTooltip(ctx, "This button is not in a group")
        elseif style_clipboard.has_data then
            r.ImGui_SetTooltip(ctx, "Paste the copied style to all buttons in group '" .. gname .. "'\n(excluding position and alignment)")
        else
            r.ImGui_SetTooltip(ctx, "No style copied yet. Use 'Copy Style' in Properties first.")
        end
    end
    r.ImGui_EndDisabled(ctx)

    r.ImGui_EndDisabled(ctx)
end


function ButtonEditor.ShowEditorInline(ctx, custom_buttons, settings, opts)
    opts = opts or {}
    if not opts.skip_presets then
        ButtonEditor.ShowPresetsInline(ctx, custom_buttons)
    end

    if custom_buttons.current_edit then
        local button = custom_buttons.buttons[custom_buttons.current_edit]
        local changed = false

    if not cb_section_states.actions_open and not cb_section_states.toggle_open then
        do
            local has_sel = custom_buttons.current_edit ~= nil
            
            local avail_w = select(1, r.ImGui_GetContentRegionAvail(ctx))
            local rv
            
            if has_sel then
                local button = custom_buttons.buttons[custom_buttons.current_edit]
                rv, button.visible = r.ImGui_Checkbox(ctx, "Visible", button.visible)
                if rv then
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                end
            else
                r.ImGui_BeginDisabled(ctx)
                r.ImGui_Checkbox(ctx, "Visible", false)
                r.ImGui_EndDisabled(ctx)
            end
            
            r.ImGui_SameLine(ctx)
            r.ImGui_Dummy(ctx, 8, 0)
            r.ImGui_SameLine(ctx)
            
            r.ImGui_Text(ctx, "Name")
            r.ImGui_SameLine(ctx)
            local name_w = 100
            r.ImGui_SetNextItemWidth(ctx, name_w)
            
            local current_name = ""
            if has_sel then current_name = custom_buttons.buttons[custom_buttons.current_edit].name or "" end
            local rvn, newname = r.ImGui_InputText(ctx, "##cb_name_inline", current_name)
            if rvn and has_sel then
                custom_buttons.buttons[custom_buttons.current_edit].name = newname
                custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
            end
            
            r.ImGui_SameLine(ctx)
            if has_sel then
                if r.ImGui_Button(ctx, "Find##action_finder", 35, 0) then
                    action_finder.open = true
                    action_finder.target_button = custom_buttons.current_edit
                    action_finder.search_text = current_name
                    action_finder.results = {}
                    action_finder.selected_index = -1
                    if action_finder.search_text ~= "" then
                        action_finder.results = SearchActions(action_finder.search_text)
                    end
                end
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Find action by name and auto-fill Action ID\n(SWS Extension required)")
                end
            else
                r.ImGui_BeginDisabled(ctx)
                r.ImGui_Button(ctx, "Find##action_finder_disabled", 35, 0)
                r.ImGui_EndDisabled(ctx)
            end
            
            r.ImGui_SameLine(ctx)
            r.ImGui_Dummy(ctx, 8, 0)
            r.ImGui_SameLine(ctx)
            
            r.ImGui_Text(ctx, "Group")
            r.ImGui_SameLine(ctx)
            
            local delete_w = 55
            local cursor_x = select(1, r.ImGui_GetCursorPos(ctx))
            local group_w = math.max(80, avail_w - cursor_x - delete_w - 12)
            r.ImGui_SetNextItemWidth(ctx, group_w)
            
            if has_sel then
                local button = custom_buttons.buttons[custom_buttons.current_edit]
                local group_set, existing_groups = {}, {}
                for _, b in ipairs(custom_buttons.buttons) do
                    local g = b.group
                    if g and g ~= "" and not group_set[g] then
                        group_set[g] = true
                        table.insert(existing_groups, g)
                    end
                end
                table.sort(existing_groups, function(a,b) return a:lower() < b:lower() end)
                
                local current_group_label = (button.group and button.group ~= "") and button.group or "(none)"
                if r.ImGui_BeginCombo(ctx, "##ExistingGroupInline", current_group_label) then
                    if r.ImGui_Selectable(ctx, "(none)", current_group_label == "(none)") then
                        button.group = ""
                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    end
                    for _, g in ipairs(existing_groups) do
                        if r.ImGui_Selectable(ctx, g, button.group == g) then
                            button.group = g
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        if button.group == g then r.ImGui_SetItemDefaultFocus(ctx) end
                    end
                    r.ImGui_EndCombo(ctx)
                end
            else
                r.ImGui_BeginDisabled(ctx)
                r.ImGui_BeginCombo(ctx, "##ExistingGroupInline_disabled", "(none)")
                r.ImGui_EndCombo(ctx)
                r.ImGui_EndDisabled(ctx)
            end

            r.ImGui_SameLine(ctx)
            local can_delete = has_sel
            if r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, not can_delete) end
            if r.ImGui_Button(ctx, "Delete", delete_w, 0) and can_delete then
                table.remove(custom_buttons.buttons, custom_buttons.current_edit)
                custom_buttons.current_edit = nil
                custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
            end
            if r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
        end
        
        local canvas_width, canvas_height

        do
            local editor_width  = math.floor((r.ImGui_GetWindowWidth(ctx) or 0) + 0.5)
            local editor_height = math.floor((r.ImGui_GetWindowHeight(ctx) or 0) + 0.5)
            canvas_width  = math.max(editor_width, math.floor(((opts and opts.canvas_width) or 0) + 0.5))
            canvas_height = math.max(editor_height, math.floor(((opts and opts.canvas_height) or 0) + 0.5))
            if canvas_width <= 0 then canvas_width = math.max(1, editor_width) end
            if canvas_height <= 0 then canvas_height = math.max(1, editor_height) end
            if canvas_width <= 0 then canvas_width = 1 end
            if canvas_height <= 0 then canvas_height = 1 end

            -- Regular buttons stay at 400 px max; decorative ones may span the whole transport
            local max_btn_w = button.image_only and math.max(400, canvas_width) or 400
            local max_btn_h = button.image_only and math.max(400, canvas_height) or 400

            local sanitized_width = clamp(to_int(button.width, 60), 12, max_btn_w)
            if sanitized_width ~= button.width then
                button.width = sanitized_width
                changed = true
            end

            local _, _, xy_changed = sanitize_button_xy(button, canvas_width, canvas_height)
            if xy_changed then changed = true end

            r.ImGui_Separator(ctx)
            
            local avail_w = select(1, r.ImGui_GetContentRegionAvail(ctx))
            
            r.ImGui_Text(ctx, "X")
            r.ImGui_SameLine(ctx)
            
            local x_label_w = select(1, r.ImGui_CalcTextSize(ctx, "X "))
            local y_label_w = select(1, r.ImGui_CalcTextSize(ctx, "Y "))
            local spacing = 12
            local half_width = (avail_w - spacing) / 2
            local x_slider_w = half_width - x_label_w - 110  
            local y_slider_w = half_width - y_label_w - 110
            
            r.ImGui_SetNextItemWidth(ctx, math.max(50, x_slider_w))
            local rvx; rvx, button.position_px = r.ImGui_SliderInt(ctx, "##btnPosX_slider", button.position_px, 0, canvas_width, "%d px")
            if rvx then
                button.position_px = clamp(to_int(button.position_px, 0), 0, canvas_width)
                changed = true
            end
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 90)
            local rvxi; rvxi, button.position_px = r.ImGui_InputInt(ctx, "##btnPosXInputInline", button.position_px)
            if rvxi then
                button.position_px = clamp(to_int(button.position_px, 0), 0, canvas_width)
                changed = true
            end

            r.ImGui_SameLine(ctx); r.ImGui_Dummy(ctx, spacing, 0); r.ImGui_SameLine(ctx)

            r.ImGui_Text(ctx, "Y")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, math.max(50, y_slider_w))
            local rvy; rvy, button.position_y_px = r.ImGui_SliderInt(ctx, "##btnPosY_slider", button.position_y_px, -100, canvas_height, "%d px")
            if rvy then
                button.position_y_px = clamp(to_int(button.position_y_px, 0), -100, canvas_height)
                changed = true
            end
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 90)
            local rvyi; rvyi, button.position_y_px = r.ImGui_InputInt(ctx, "##btnPosYInputInline", button.position_y_px)
            if rvyi then
                button.position_y_px = clamp(to_int(button.position_y_px, 0), -100, canvas_height)
                changed = true
            end
            
            r.ImGui_Text(ctx, "Width")
            r.ImGui_SameLine(ctx)
            
            local is_radius_shape = (button.image_only or button.use_shape) and (button.shape_type == "circle" or button.shape_type == "star" or button.shape_type == "pentagon" or button.shape_type == "hexagon")
            local old_width = button.width or 60
            local old_height = button.height or old_width
            r.ImGui_SetNextItemWidth(ctx, 140)
            local rvw; rvw, button.width = r.ImGui_SliderInt(ctx, "##btnWidth_inline", button.width, 12, max_btn_w)
            if rvw then
                local new_width = clamp(to_int(button.width, 60), 12, max_btn_w)
                local delta_w = new_width - old_width
                local half_delta = math.floor(delta_w * 0.5)
                
                local at_left = button.position_px <= 0
                local at_top = button.position_y_px <= 0
                
                if delta_w > 0 then
                    local new_pos_x = button.position_px - half_delta
                    button.position_px = clamp(new_pos_x, 0, canvas_width)
                    if is_radius_shape then
                        local new_pos_y = button.position_y_px - half_delta
                        button.position_y_px = clamp(new_pos_y, -100, canvas_height)
                    end
                else
                    if not at_left then
                        button.position_px = clamp(button.position_px - half_delta, 0, canvas_width)
                    end
                    if is_radius_shape and not at_top then
                        button.position_y_px = clamp(button.position_y_px - half_delta, -100, canvas_height)
                    end
                end
                
                button.width = new_width
                if is_radius_shape then
                    button.height = new_width
                end
                changed = true
            end
            r.ImGui_SameLine(ctx)
            
            if r.ImGui_Button(ctx, "-##btnWidthMinus", 20, 0) then
                local new_width = clamp(to_int(button.width, 60) - 1, 12, max_btn_w)
                local delta_w = new_width - (button.width or 60)
                local half_delta = math.floor(delta_w * 0.5)
                
                local at_left = button.position_px <= 0
                local at_top = button.position_y_px <= 0
                
                if not at_left then
                    button.position_px = clamp(button.position_px - half_delta, 0, canvas_width)
                end
                if is_radius_shape and not at_top then
                    button.position_y_px = clamp(button.position_y_px - half_delta, -100, canvas_height)
                end
                
                button.width = new_width
                if is_radius_shape then
                    button.height = new_width
                end
                changed = true
            end
            r.ImGui_SameLine(ctx)
            
            if r.ImGui_Button(ctx, "+##btnWidthPlus", 20, 0) then
                local new_width = clamp(to_int(button.width, 60) + 1, 12, max_btn_w)
                local delta_w = new_width - (button.width or 60)
                local half_delta = math.floor(delta_w * 0.5)
                
                local new_pos_x = button.position_px - half_delta
                button.position_px = clamp(new_pos_x, 0, canvas_width)
                if is_radius_shape then
                    local new_pos_y = button.position_y_px - half_delta
                    button.position_y_px = clamp(new_pos_y, -100, canvas_height)
                end
                
                button.width = new_width
                if is_radius_shape then
                    button.height = new_width
                end
                changed = true
            end
            
            local show_height = not (button.use_icon or button.use_image)
            if show_height and not is_radius_shape then
                r.ImGui_SameLine(ctx, 0, 15)
                r.ImGui_Text(ctx, "Height")
                r.ImGui_SameLine(ctx)
                
                local old_height = button.height or 0
                if not button.height then button.height = 0 end
                r.ImGui_SetNextItemWidth(ctx, 145)
                local rvh; rvh, button.height = r.ImGui_SliderInt(ctx, "##btnHeight_inline", button.height, 0, max_btn_h, button.height == 0 and "Auto" or "%d")
                if rvh then
                    local new_height = clamp(to_int(button.height, 0), 0, max_btn_h)
                    if old_height > 0 and new_height > 0 then
                        local delta_h = new_height - old_height
                        button.position_y_px = clamp(to_int(button.position_y_px - delta_h * 0.5, 0), -100, canvas_height)
                    end
                    button.height = new_height
                    changed = true
                end
                r.ImGui_SameLine(ctx)
                
                if r.ImGui_Button(ctx, "-##btnHeightMinus", 20, 0) then
                    local current_h = button.height or 0
                    local new_height = clamp(current_h - 1, 0, max_btn_h)
                    if current_h > 0 and new_height > 0 then
                        local delta_h = new_height - current_h
                        button.position_y_px = clamp(to_int(button.position_y_px - delta_h * 0.5, 0), -100, canvas_height)
                    end
                    button.height = new_height
                    changed = true
                end
                r.ImGui_SameLine(ctx)
                
                if r.ImGui_Button(ctx, "+##btnHeightPlus", 20, 0) then
                    local current_h = button.height or 0
                    local new_height = clamp(current_h + 1, 0, max_btn_h)
                    if current_h > 0 and new_height > 0 then
                        local delta_h = new_height - current_h
                        button.position_y_px = clamp(to_int(button.position_y_px - delta_h * 0.5, 0), -100, canvas_height)
                    end
                    button.height = new_height
                    changed = true
                end
            elseif is_radius_shape then
                r.ImGui_SameLine(ctx, 0, 15)
                r.ImGui_TextDisabled(ctx, "(Height syncs with Width for this shape)")
            end
            
            r.ImGui_Text(ctx, "Z-Order")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            local rvz
            local z_order_val = button.z_order or 0
            rvz, button.z_order = r.ImGui_InputInt(ctx, "##btnZOrder", z_order_val)
            if rvz then
                changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Higher value = drawn on top of other elements")
            end

            if changed then
                button.position   = button.position_px   / math.max(1, canvas_width)
                button.position_y = button.position_y_px / math.max(1, canvas_height)
                custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
            end
        end

        do
            local avail_w = select(1, r.ImGui_GetContentRegionAvail(ctx))
            local label_gap = 6
            local group_gap = 16
            local name_label = "Name   "
            local name_label_w = select(1, r.ImGui_CalcTextSize(ctx, name_label))
            local name_input_w = 220
            local used_w = name_label_w + label_gap + name_input_w + group_gap
            local width_label = "Width"
            local width_label_w = select(1, r.ImGui_CalcTextSize(ctx, width_label))
            local remaining = math.max(60, avail_w - used_w - width_label_w - label_gap)
            local width_slider_w = math.min(remaining, 260)
            local props_w = math.min(avail_w, used_w + width_label_w + label_gap + width_slider_w)

            button.border_color = button.border_color or 0xFFFFFFFF
            local colorFlags = r.ImGui_ColorEditFlags_NoInputs()
                
            local col1, col2, col3, col4 = EditorColumns(ctx, 0)
            
            SectionHeader(ctx, "Button Image")
                
                local rv
                local use_icon_or_image = button.use_icon or button.use_image
                r.ImGui_SetCursorPosX(ctx, col1)
                rv, use_icon_or_image = r.ImGui_Checkbox(ctx, "Use Icon/Image", use_icon_or_image)
                if rv then
                    if use_icon_or_image then
                        if not button.use_icon and not button.use_image then
                            button.use_icon = true
                        end
                    else
                        button.use_icon = false
                        button.use_image = false
                    end
                    changed = true
                end
                
                if button.use_icon or button.use_image then
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col2)
                    local is_browser_active = IconBrowser.show_window and active_icon_button == button
                    
                    if r.ImGui_Button(ctx, is_browser_active and "Close Browser##browse" or "Open Browser##browse") then
                        if is_browser_active then
                            IconBrowser.show_window = false
                            active_icon_button = nil
                        else
                            if button.use_image and button.image_path then
                                local last_folder = button.image_path:match("(.+[/\\])") or ""
                                IconBrowser.SetBrowseMode("images", last_folder)
                            else
                                IconBrowser.SetBrowseMode("icons")
                            end
                            IconBrowser.show_window = true
                            active_icon_button = button
                        end
                    end
                    
                    r.ImGui_SetCursorPosX(ctx, col1)
                    rv, button.use_image_tinting = r.ImGui_Checkbox(ctx, "##ImageTinting", button.use_image_tinting or false)
                    if rv then changed = true end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Image Tinting")
                    
                    if button.use_image_tinting then
                        local toggle_tint_active = button.show_toggle_state
                        if toggle_tint_active then
                            r.ImGui_SameLine(ctx)
                            ToggleViewLink(ctx, "set Tint ON/OFF")
                        else
                            local rv_tint
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col2)
                            rv_tint, button.image_tint_normal = r.ImGui_ColorEdit4(ctx, "##TintNormal", button.image_tint_normal or 0xFFFFFFFF, colorFlags)
                            changed = changed or rv_tint
                            r.ImGui_SameLine(ctx)
                            r.ImGui_Text(ctx, "Normal")
                            
                            if not button.image_only then
                                r.ImGui_SameLine(ctx)
                                r.ImGui_SetCursorPosX(ctx, col3)
                                rv_tint, button.image_tint_hover = r.ImGui_ColorEdit4(ctx, "##TintHover", button.image_tint_hover or 0xDDDDDDFF, colorFlags)
                                changed = changed or rv_tint
                                r.ImGui_SameLine(ctx)
                                r.ImGui_Text(ctx, "Hover")
                                
                                r.ImGui_SameLine(ctx)
                                r.ImGui_SetCursorPosX(ctx, col4)
                                rv_tint, button.image_tint_pressed = r.ImGui_ColorEdit4(ctx, "##TintPressed", button.image_tint_pressed or 0xAAAAAAFF, colorFlags)
                                changed = changed or rv_tint
                                r.ImGui_SameLine(ctx)
                                r.ImGui_Text(ctx, "Pressed")
                            end
                        end
                        
                        r.ImGui_SetCursorPosX(ctx, col1)
                        local rv_io
                        rv_io, button.image_only = r.ImGui_Checkbox(ctx, "Image Only", button.image_only or false)
                        if rv_io then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col2)
                        local rv_ct
                        rv_ct, button.click_through = r.ImGui_Checkbox(ctx, "Click-through", button.click_through or false)
                        if rv_ct then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        DrawBehindCheckbox(ctx, button, custom_buttons, col3)
                    else
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col2)
                        local rv_io
                        rv_io, button.image_only = r.ImGui_Checkbox(ctx, "Image Only", button.image_only or false)
                        if rv_io then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col3)
                        local rv_ct
                        rv_ct, button.click_through = r.ImGui_Checkbox(ctx, "Click-through", button.click_through or false)
                        if rv_ct then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        DrawBehindCheckbox(ctx, button, custom_buttons, col4)
                    end

                    local show_state_text = not button.image_only or button.use_shape
                    if show_state_text then
                        r.ImGui_SetCursorPosX(ctx, col1)
                        rv, button.use_state_text = r.ImGui_Checkbox(ctx, "##StateText", button.use_state_text or false)
                        if rv then changed = true end
                        r.ImGui_SameLine(ctx)
                        r.ImGui_Text(ctx, "State Text")
                        
                        local toggle_text_active = button.show_toggle_state
                        if toggle_text_active then
                            r.ImGui_SameLine(ctx)
                            ToggleViewLink(ctx, "set Text ON/OFF")
                        elseif button.use_state_text then
                            local rv_txt
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col2)
                            r.ImGui_SetNextItemWidth(ctx, 120)
                            rv_txt, button.text_normal = r.ImGui_InputText(ctx, "##TextNormal", button.text_normal or button.name)
                            changed = changed or rv_txt
                            
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col3)
                            r.ImGui_SetNextItemWidth(ctx, 120)
                            rv_txt, button.text_hover = r.ImGui_InputText(ctx, "##TextHover", button.text_hover or "")
                            changed = changed or rv_txt
                            
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col4)
                            r.ImGui_SetNextItemWidth(ctx, 110)
                            rv_txt, button.text_pressed = r.ImGui_InputText(ctx, "##TextPressed", button.text_pressed or "")
                            changed = changed or rv_txt
                        end
                    end
                else
                    r.ImGui_SetCursorPosX(ctx, col1)
                    local rv_io
                    rv_io, button.image_only = r.ImGui_Checkbox(ctx, "Decorative", button.image_only or false)
                    if rv_io then
                        if button.image_only then button.use_shape = false end
                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    end
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col2)
                    local rv_shape
                    rv_shape, button.use_shape = r.ImGui_Checkbox(ctx, "Use Shape", button.use_shape or false)
                    if rv_shape then
                        if button.use_shape then button.image_only = false end
                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    end
                    
                    if button.image_only then
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col3)
                        local rv_ct
                        rv_ct, button.click_through = r.ImGui_Checkbox(ctx, "Click-through", button.click_through or false)
                        if rv_ct then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        DrawBehindCheckbox(ctx, button, custom_buttons, col4)
                    end

                    if button.image_only or button.use_shape then
                        r.ImGui_SetCursorPosX(ctx, col1)
                        r.ImGui_Text(ctx, "Shape Type:")
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col2)
                        
                        if not button.shape_type then button.shape_type = "rectangle" end
                        
                        local shape_labels = {"Rectangle", "Circle", "Triangle", "Pentagon", "Hexagon", "Star"}
                        local shape_values = {"rectangle", "circle", "triangle", "pentagon", "hexagon", "star"}
                        
                        local current_idx = 1
                        for idx, val in ipairs(shape_values) do
                            if button.shape_type == val then
                                current_idx = idx
                                break
                            end
                        end
                        
                        r.ImGui_SetNextItemWidth(ctx, 100)
                        if r.ImGui_BeginCombo(ctx, "##shape_type", shape_labels[current_idx]) then
                            for idx, val in ipairs(shape_values) do
                                local is_selected = (button.shape_type == val)
                                if r.ImGui_Selectable(ctx, shape_labels[idx], is_selected) then
                                    button.shape_type = val
                                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                                end
                                if is_selected then
                                    r.ImGui_SetItemDefaultFocus(ctx)
                                end
                            end
                            r.ImGui_EndCombo(ctx)
                        end
                        
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col3)
                        if button.show_shape_border == nil then button.show_shape_border = true end
                        local rv_sb
                        rv_sb, button.show_shape_border = r.ImGui_Checkbox(ctx, "Shape Border", button.show_shape_border)
                        if rv_sb then
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                    end
                    
                    local show_state_text_regular = not button.image_only or button.use_shape
                    if show_state_text_regular then
                        r.ImGui_SetCursorPosX(ctx, col1)
                        rv, button.use_state_text = r.ImGui_Checkbox(ctx, "##StateTextRegular", button.use_state_text or false)
                        if rv then changed = true end
                        r.ImGui_SameLine(ctx)
                        r.ImGui_Text(ctx, "State Text")
                        
                        local is_regular_or_shape = not (button.use_icon or button.use_image) or button.use_shape
                        local toggle_active = is_regular_or_shape and button.show_toggle_state
                        if toggle_active then
                            r.ImGui_SameLine(ctx)
                            ToggleViewLink(ctx, "set Text ON/OFF")
                        elseif button.use_state_text then
                            local rv_txt
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col2)
                            r.ImGui_SetNextItemWidth(ctx, 120)
                            rv_txt, button.text_normal = r.ImGui_InputText(ctx, "##TextNormalRegular", button.text_normal or button.name)
                            changed = changed or rv_txt
                            
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col3)
                            r.ImGui_SetNextItemWidth(ctx, 120)
                            rv_txt, button.text_hover = r.ImGui_InputText(ctx, "##TextHoverRegular", button.text_hover or "")
                            changed = changed or rv_txt
                            
                            r.ImGui_SameLine(ctx)
                            r.ImGui_SetCursorPosX(ctx, col4)
                            r.ImGui_SetNextItemWidth(ctx, 110)
                            rv_txt, button.text_pressed = r.ImGui_InputText(ctx, "##TextPressedRegular", button.text_pressed or "")
                            changed = changed or rv_txt
                        end
                    end
                end
                
                SectionHeader(ctx, "Button Color")
                
                local toggle_colors_active = button.show_toggle_state
                
                if not button.image_only then
                    if button.invisible_bg == nil then
                        button.invisible_bg = settings.use_transparent_buttons or false
                    end
                    
                    r.ImGui_SetCursorPosX(ctx, col1)
                    local rv_inv
                    rv_inv, button.invisible_bg = r.ImGui_Checkbox(ctx, "##InvisibleBG", button.invisible_bg)
                    if rv_inv then changed = true end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Invisible BG")
                    
                    if toggle_colors_active then
                        r.ImGui_SameLine(ctx)
                        ToggleViewLink(ctx, "set colors")
                    else
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col2)
                    end
                else
                    r.ImGui_SetCursorPosX(ctx, col1)
                end
                
                if not toggle_colors_active then
                    local rv_col
                    rv_col, button.color = r.ImGui_ColorEdit4(ctx, "##NormalColor", button.color, colorFlags)
                    changed = changed or rv_col
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Normal")
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col3)
                    rv_col, button.hover_color = r.ImGui_ColorEdit4(ctx, "##HoverColor", button.hover_color, colorFlags)
                    changed = changed or rv_col
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Hover")
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col4)
                    rv_col, button.active_color = r.ImGui_ColorEdit4(ctx, "##ActiveColor", button.active_color, colorFlags)
                    changed = changed or rv_col
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Active")
                end
                
                SectionHeader(ctx, "Button Text")
                
                local is_graphic_button = button.use_icon or button.use_image
                if button.show_text_with_icon == nil then 
                    button.show_text_with_icon = not is_graphic_button
                end
                
                r.ImGui_SetCursorPosX(ctx, col1)
                rv, button.show_text_with_icon = r.ImGui_Checkbox(ctx, "Show Text", button.show_text_with_icon)
                changed = changed or rv
                
                if button.show_text_with_icon then
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col2)
                    rv, button.vertical_text = r.ImGui_Checkbox(ctx, "Vertical", button.vertical_text or false)
                    changed = changed or rv
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col3)
                    if not button.text_position then
                        button.text_position = is_graphic_button and "right" or "center"
                    end
                    
                    local pos_labels, pos_values
                    if is_graphic_button then
                        pos_labels = {"Left", "Right", "Bottom", "Top", "Overlay Center", "Overlay Bottom", "Overlay Top"}
                        pos_values = {"left", "right", "bottom", "top", "overlay", "overlay_bottom", "overlay_top"}
                    else
                        pos_labels = {"Center", "Top", "Bottom", "Left", "Right"}
                        pos_values = {"center", "top", "bottom", "left", "right"}
                    end
                    
                    local current_idx = 0
                    for idx, val in ipairs(pos_values) do
                        if button.text_position == val then
                            current_idx = idx - 1
                            break
                        end
                    end
                    
                    local combo_label = pos_labels[current_idx + 1] or pos_labels[1]
                    r.ImGui_SetNextItemWidth(ctx, 100)
                    if r.ImGui_BeginCombo(ctx, "##textpos", combo_label) then
                        for idx, val in ipairs(pos_values) do
                            local is_selected = (button.text_position == val)
                            if r.ImGui_Selectable(ctx, pos_labels[idx], is_selected) then
                                button.text_position = val
                                changed = true
                            end
                            if is_selected then
                                r.ImGui_SetItemDefaultFocus(ctx)
                            end
                        end
                        r.ImGui_EndCombo(ctx)
                    end
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col4)
                    local text_color = button.text_color or 0xFFFFFFFF
                    local rv_col, new_text_color = r.ImGui_ColorEdit4(ctx, "##TextColor", text_color, r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel())
                    if rv_col then
                        button.text_color = new_text_color
                        changed = true
                    end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Text")
                    
                    r.ImGui_SetCursorPosX(ctx, col1)
                    local text_color_hover = button.text_color_hover or button.text_color or 0xFFFFFFFF
                    local rv_col_h, new_text_color_hover = r.ImGui_ColorEdit4(ctx, "##TextColorHover", text_color_hover, r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel())
                    if rv_col_h then
                        button.text_color_hover = new_text_color_hover
                        changed = true
                    end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Text Hover")
                    
                    r.ImGui_SameLine(ctx, 0, 16)
                    local text_color_active = button.text_color_active or button.text_color or 0xFFFFFFFF
                    local rv_col_a, new_text_color_active = r.ImGui_ColorEdit4(ctx, "##TextColorActive", text_color_active, r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel())
                    if rv_col_a then
                        button.text_color_active = new_text_color_active
                        changed = true
                    end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Text Active")
                end
                
                if button.use_system_fonts == nil then
                    button.use_system_fonts = false
                end
                
                local fonts = GetFontList(button.use_system_fonts)
                
                if not button.font_name then
                    button.font_name = settings.transport_font_name or "Arial"
                end
                if not button.font_size then
                    button.font_size = settings.transport_font_size or 12
                end
                if not button.font_style then
                    button.font_style = 1
                end
                
                local ctrl_width = 120
                
                r.ImGui_SetCursorPosX(ctx, col1)
                rv, button.use_system_fonts = r.ImGui_Checkbox(ctx, "System Fonts", button.use_system_fonts)
                if rv then changed = true end
                
                r.ImGui_SameLine(ctx)
                local has_cache = HasCachedSystemFonts()
                local scan_label = has_cache and "R" or "S"
                local scan_tip = has_cache and ("Rescan system fonts (currently " .. #fonts .. " fonts)") or "Scan system for installed fonts"
                if r.ImGui_Button(ctx, scan_label .. "##scanfonts", 20, 0) then
                    local scanned, count = ScanSystemFonts()
                    if scanned then
                        r.ShowMessageBox("Found " .. count .. " fonts!", "Font Scan Complete", 0)
                    else
                        r.ShowMessageBox("No fonts found. Using default list.", "Font Scan", 0)
                    end
                end
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, scan_tip)
                end
                
                if button.use_system_fonts then
                    if not has_cache then
                        r.ImGui_SameLine(ctx)
                        r.ImGui_TextDisabled(ctx, "(Click S first)")
                    else
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetNextItemWidth(ctx, 90)
                        local rv_search
                        rv_search, font_search_text = r.ImGui_InputText(ctx, "##FontSearch", font_search_text)
                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_SetTooltip(ctx, "Search fonts")
                        end
                        
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetNextItemWidth(ctx, 90)
                        
                        local display_font = button.font_name or "Arial"
                        if r.ImGui_BeginCombo(ctx, "##ButtonFont", display_font) then
                            local search_lower = font_search_text:lower()
                            for i, font_name in ipairs(fonts) do
                                if font_search_text == "" or font_name:lower():find(search_lower, 1, true) then
                                    local is_selected = (font_name == button.font_name)
                                    if r.ImGui_Selectable(ctx, font_name, is_selected) then
                                        button.font_name = font_name
                                        button.font = nil 
                                        changed = true
                                    end
                                    if is_selected then
                                        r.ImGui_SetItemDefaultFocus(ctx)
                                    end
                                end
                            end
                            r.ImGui_EndCombo(ctx)
                        end
                    end
                else
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetNextItemWidth(ctx, 90)
                    
                    local display_font = button.font_name or "Arial"
                    if r.ImGui_BeginCombo(ctx, "##ButtonFont", display_font) then
                        for i, font_name in ipairs(fonts) do
                            local is_selected = (font_name == button.font_name)
                            if r.ImGui_Selectable(ctx, font_name, is_selected) then
                                button.font_name = font_name
                                button.font = nil 
                                changed = true
                            end
                            if is_selected then
                                r.ImGui_SetItemDefaultFocus(ctx)
                            end
                        end
                        r.ImGui_EndCombo(ctx)
                    end
                end
                
                r.ImGui_SameLine(ctx)
                r.ImGui_SetNextItemWidth(ctx, 90)
                rv, button.font_size = r.ImGui_SliderInt(ctx, "##ButtonFontSize", button.font_size, 8, 48)
                if rv then
                    button.font = nil 
                    changed = true
                end
                
                r.ImGui_SameLine(ctx)
                r.ImGui_SetNextItemWidth(ctx, 90)
                local current_style_idx = (button.font_style or 1) - 1
                local new_style_idx
                rv, new_style_idx = r.ImGui_Combo(ctx, "##ButtonFontStyle", current_style_idx, table.concat(font_styles, '\0') .. '\0')
                if rv then
                    button.font_style = new_style_idx + 1
                    button.font = nil
                    changed = true
                end
                end
                
                if not is_graphic_mode then
                    SectionHeader(ctx, "Button Border")
                    
                    local col1, col2, col3, col4 = EditorColumns(ctx, 0)
                    local ctrl_width = 120
                    
                    r.ImGui_SetCursorPosX(ctx, col1)
                    rv, button.show_border = r.ImGui_Checkbox(ctx, "##BorderEnabled", button.show_border ~= false)
                    if rv then
                        button.show_border = (button.show_border ~= false)
                        changed = true
                    end
                    r.ImGui_SameLine(ctx)
                    r.ImGui_Text(ctx, "Border")
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col2)
                    if not button.border_thickness then
                        button.border_thickness = 1.0
                    end
                    r.ImGui_SetNextItemWidth(ctx, ctrl_width)
                    rv, button.border_thickness = r.ImGui_SliderDouble(ctx, "##BorderThickness", button.border_thickness, 0.5, 5.0, "%.1f")
                    changed = changed or rv
                    
                    local show_rounding = not (button.use_shape or button.image_only) or button.shape_type == "rectangle" or button.shape_type == nil
                    if show_rounding then
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetCursorPosX(ctx, col3)
                        if not button.rounding then
                            button.rounding = 0
                        end
                        r.ImGui_SetNextItemWidth(ctx, ctrl_width)
                        rv, button.rounding = r.ImGui_SliderDouble(ctx, "##ButtonRounding", button.rounding, 0.0, 20.0, "%.1f")
                        changed = changed or rv
                    end
                    
                    r.ImGui_SameLine(ctx)
                    r.ImGui_SetCursorPosX(ctx, col4)
                    local border_color = button.border_color or 0xFFFFFFFF
                    local rv_bc, new_border_color = r.ImGui_ColorEdit4(ctx, "##BorderColor", border_color, r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_NoLabel())
                    if rv_bc then
                        button.border_color = new_border_color
                        changed = true
                    end
                end
        
        
        SectionHeader(ctx, "Copy Style")
        
        local has_sel = custom_buttons.current_edit ~= nil
        
        if r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, not has_sel) end
        if r.ImGui_Button(ctx, "Copy Style", 100, 0) and has_sel then
            CopyButtonStyle(custom_buttons.buttons[custom_buttons.current_edit])
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Copy style settings from this button")
        end
        if r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
        
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "⚙##style_settings", 30, 0) then
            style_settings_window.open = not style_settings_window.open
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Choose which style properties to copy")
        end
        
        r.ImGui_SameLine(ctx)
        local can_paste = has_sel and style_clipboard.has_data
        if r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, not can_paste) end
        if style_clipboard.has_data then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x4080FF88)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x5090FFAA)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x60A0FFCC)
        end
        if r.ImGui_Button(ctx, "Paste Style", 100, 0) and can_paste then
            if PasteButtonStyle(custom_buttons.buttons[custom_buttons.current_edit]) then
                custom_buttons.SaveCurrentButtons()
                has_unsaved_changes = true
            end
        end
        if style_clipboard.has_data then
            r.ImGui_PopStyleColor(ctx, 3)
        end
        if r.ImGui_IsItemHovered(ctx) then
            if style_clipboard.has_data then
                r.ImGui_SetTooltip(ctx, "Paste copied style to this button")
            else
                r.ImGui_SetTooltip(ctx, "No style copied yet")
            end
        end
        if r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
        
        
        -- "Copy style from button" dropdown for quick style copying
        if has_sel and #custom_buttons.buttons > 1 then
            r.ImGui_Text(ctx, "Copy style from:")
            r.ImGui_SameLine(ctx, 120)
            r.ImGui_SetNextItemWidth(ctx, 200)
            if r.ImGui_BeginCombo(ctx, "##copy_style_from_button", "Select button...") then
                for i, btn in ipairs(custom_buttons.buttons) do
                    if i ~= custom_buttons.current_edit then
                        local display_name = btn.name or ("Button " .. i)
                        if btn.group and btn.group ~= "" then
                            display_name = display_name .. " [" .. btn.group .. "]"
                        end
                        if r.ImGui_Selectable(ctx, display_name .. "##copy_from_" .. i) then
                            -- Copy style from selected button
                            CopyButtonStyle(btn)
                            -- Immediately paste to current button
                            if PasteButtonStyle(custom_buttons.buttons[custom_buttons.current_edit]) then
                                custom_buttons.SaveCurrentButtons()
                                has_unsaved_changes = true
                            end
                        end
                    end
                end
                r.ImGui_EndCombo(ctx)
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Quickly copy style from another button to this button")
            end
        end
        
        -- "Copy position from button" dropdown - places button to the right of selected button
        if has_sel and #custom_buttons.buttons > 1 then
            r.ImGui_Text(ctx, "Place next to:")
            r.ImGui_SameLine(ctx, 120)
            r.ImGui_SetNextItemWidth(ctx, 200)
            if r.ImGui_BeginCombo(ctx, "##copy_position_from_button", "Select button...") then
                for i, btn in ipairs(custom_buttons.buttons) do
                    if i ~= custom_buttons.current_edit then
                        local display_name = btn.name or ("Button " .. i)
                        if btn.group and btn.group ~= "" then
                            display_name = display_name .. " [" .. btn.group .. "]"
                        end
                        -- Show position info
                        local pos_info = string.format(" (x:%d, y:%d)", btn.position_px or 0, btn.position_y_px or 0)
                        if r.ImGui_Selectable(ctx, display_name .. pos_info .. "##pos_from_" .. i) then
                            -- Place current button to the right of selected button
                            local current_button = custom_buttons.buttons[custom_buttons.current_edit]
                            local source_x = btn.position_px or 0
                            local source_width = btn.width or 60
                            current_button.position_px = source_x + source_width + new_button_spacing
                            current_button.position_y_px = btn.position_y_px
                            current_button.position_y = btn.position_y
                            -- Update fractional position
                            if canvas_width and canvas_width > 0 then
                                current_button.position = current_button.position_px / canvas_width
                            end
                            if canvas_height and canvas_height > 0 then
                                current_button.position_y = (current_button.position_y_px or 0) / canvas_height
                            end
                            custom_buttons.SaveCurrentButtons()
                            has_unsaved_changes = true
                            changed = true
                        end
                    end
                end
                r.ImGui_EndCombo(ctx)
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Place this button to the right of the selected button\nwith " .. new_button_spacing .. "px spacing")
            end
            
            -- Spacing slider on the same line
            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "Spacing:")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            local rv_spacing
            rv_spacing, new_button_spacing = r.ImGui_SliderInt(ctx, "##new_button_spacing", new_button_spacing, 0, 50, "%d px")
            if rv_spacing then
                SaveNewButtonSpacing()
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Spacing between buttons when using 'Place next to'\nor when creating new buttons")
            end
        end
    end

        if opts and opts.render_global_offset then
            opts.render_global_offset(ctx)
        end
        
        if cb_section_states.actions_open then
            SectionHeader(ctx, "Left Click")

       
            r.ImGui_Text(ctx, "Name")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 120)
            do
                local rv_name, new_name = r.ImGui_InputText(ctx, "##lcaName", button.left_click.name)
                if rv_name then button.left_click.name = new_name; changed = true end
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "ID")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 100)
            do
                local rv_cmd, new_command = r.ImGui_InputText(ctx, "##lcaCmd", button.left_click.command or "")
                if rv_cmd then button.left_click.command = new_command; changed = true end
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "X##lcaClear", 20, 0) then
                button.left_click.name = ""
                button.left_click.command = ""
                changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Clear action")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Paste##lcaPaste", 50, 0) then
                local clipboard = ""
                if r.CF_GetClipboard then
                    clipboard = r.CF_GetClipboard("")
                end
                
                if clipboard and clipboard ~= "" then
                    clipboard = clipboard:gsub("^%s+", ""):gsub("%s+$", "")
                    
                    local cmd_id = clipboard:match("^(_?%w+)$")
                    if cmd_id then
                        button.left_click.command = cmd_id
                        local cmd_id_no_underscore = cmd_id:gsub("^_", "")
                        local numeric_id = tonumber(cmd_id_no_underscore)
                        if numeric_id then
                            local retval, cmd_name = r.kbd_getTextFromCmd(numeric_id, 0)
                            if retval and cmd_name and cmd_name ~= "" then
                                button.left_click.name = cmd_name
                            end
                        end
                        changed = true
                    else
                        r.MB("Could not parse command ID from clipboard.\nClipboard content: " .. clipboard, "Paste ID", 0)
                    end
                else
                    r.MB("Clipboard is empty.\n\nCopy a command ID first.", "Paste ID", 0)
                end
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Paste command ID from clipboard\n(Copy ID in Action List first)")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Find##lcaFind", 35, 0) then
                OpenActionFinder(custom_buttons.current_edit, "left_click", button.left_click.name or "")
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Open Action Finder")
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "Type")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            do
                local rv_type, new_type = r.ImGui_Combo(ctx, "##lcaType", button.left_click.type or 0, "Main\0MIDI Editor\0")
                if rv_type then button.left_click.type = new_type; changed = true end
            end

            if changed then custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end

            r.ImGui_Separator(ctx)
            
            r.ImGui_Text(ctx, "Alt+Left Click:")

       
            r.ImGui_Text(ctx, "Name")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 120)
            do
                button.alt_left_click = button.alt_left_click or { name = "", command = "", type = 0 }
                local rv_name, new_name = r.ImGui_InputText(ctx, "##alcaName", button.alt_left_click.name)
                if rv_name then button.alt_left_click.name = new_name; changed = true end
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "ID")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 100)
            do
                local rv_cmd, new_command = r.ImGui_InputText(ctx, "##alcaCmd", button.alt_left_click.command or "")
                if rv_cmd then button.alt_left_click.command = new_command; changed = true end
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "X##alcaClear", 20, 0) then
                button.alt_left_click.name = ""
                button.alt_left_click.command = ""
                changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Clear action")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Paste##alcaPaste", 50, 0) then
                local clipboard = ""
                if r.CF_GetClipboard then
                    clipboard = r.CF_GetClipboard("")
                end
                
                if clipboard and clipboard ~= "" then
                    clipboard = clipboard:gsub("^%s+", ""):gsub("%s+$", "")
                    
                    local cmd_id = clipboard:match("^(_?%w+)$")
                    if cmd_id then
                        button.alt_left_click.command = cmd_id
                        local cmd_id_no_underscore = cmd_id:gsub("^_", "")
                        local numeric_id = tonumber(cmd_id_no_underscore)
                        if numeric_id then
                            local retval, cmd_name = r.kbd_getTextFromCmd(numeric_id, 0)
                            if retval and cmd_name and cmd_name ~= "" then
                                button.alt_left_click.name = cmd_name
                            end
                        end
                        changed = true
                    else
                        r.MB("Could not parse command ID from clipboard.\nClipboard content: " .. clipboard, "Paste ID", 0)
                    end
                else
                    r.MB("Clipboard is empty.\n\nCopy a command ID first.", "Paste ID", 0)
                end
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Paste command ID from clipboard\n(Copy ID in Action List first)")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Find##alcaFind", 35, 0) then
                OpenActionFinder(custom_buttons.current_edit, "alt_left_click", button.alt_left_click.name or "")
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Open Action Finder")
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "Type")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            do
                local rv_type, new_type = r.ImGui_Combo(ctx, "##alcaType", button.alt_left_click.type or 0, "Main\0MIDI Editor\0")
                if rv_type then button.alt_left_click.type = new_type; changed = true end
            end

            if changed then custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end

            r.ImGui_Separator(ctx)
            
            r.ImGui_Text(ctx, "Shift+Left Click:")

       
            r.ImGui_Text(ctx, "Name")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 120)
            do
                button.shift_left_click = button.shift_left_click or { name = "", command = "", type = 0 }
                local rv_name, new_name = r.ImGui_InputText(ctx, "##slcaName", button.shift_left_click.name)
                if rv_name then button.shift_left_click.name = new_name; changed = true end
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "ID")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 100)
            do
                local rv_cmd, new_command = r.ImGui_InputText(ctx, "##slcaCmd", button.shift_left_click.command or "")
                if rv_cmd then button.shift_left_click.command = new_command; changed = true end
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "X##slcaClear", 20, 0) then
                button.shift_left_click.name = ""
                button.shift_left_click.command = ""
                changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Clear action")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Paste##slcaPaste", 50, 0) then
                local clipboard = ""
                if r.CF_GetClipboard then
                    clipboard = r.CF_GetClipboard("")
                end
                
                if clipboard and clipboard ~= "" then
                    clipboard = clipboard:gsub("^%s+", ""):gsub("%s+$", "")
                    
                    local cmd_id = clipboard:match("^(_?%w+)$")
                    if cmd_id then
                        button.shift_left_click.command = cmd_id
                        local cmd_id_no_underscore = cmd_id:gsub("^_", "")
                        local numeric_id = tonumber(cmd_id_no_underscore)
                        if numeric_id then
                            local retval, cmd_name = r.kbd_getTextFromCmd(numeric_id, 0)
                            if retval and cmd_name and cmd_name ~= "" then
                                button.shift_left_click.name = cmd_name
                            end
                        end
                        changed = true
                    else
                        r.MB("Could not parse command ID from clipboard.\nClipboard content: " .. clipboard, "Paste ID", 0)
                    end
                else
                    r.MB("Clipboard is empty.\n\nCopy a command ID first.", "Paste ID", 0)
                end
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Paste command ID from clipboard\n(Copy ID in Action List first)")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Find##slcaFind", 35, 0) then
                OpenActionFinder(custom_buttons.current_edit, "shift_left_click", button.shift_left_click.name or "")
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Open Action Finder")
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "Type")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            do
                local rv_type, new_type = r.ImGui_Combo(ctx, "##slcaType", button.shift_left_click.type or 0, "Main\0MIDI Editor\0")
                if rv_type then button.shift_left_click.type = new_type; changed = true end
            end

            if changed then custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end

            r.ImGui_Separator(ctx)
            
            r.ImGui_Text(ctx, "Ctrl+Left Click:")

       
            r.ImGui_Text(ctx, "Name")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 120)
            do
                button.ctrl_left_click = button.ctrl_left_click or { name = "", command = "", type = 0 }
                local rv_name, new_name = r.ImGui_InputText(ctx, "##clcaName", button.ctrl_left_click.name)
                if rv_name then button.ctrl_left_click.name = new_name; changed = true end
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "ID")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 100)
            do
                local rv_cmd, new_command = r.ImGui_InputText(ctx, "##clcaCmd", button.ctrl_left_click.command or "")
                if rv_cmd then button.ctrl_left_click.command = new_command; changed = true end
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "X##clcaClear", 20, 0) then
                button.ctrl_left_click.name = ""
                button.ctrl_left_click.command = ""
                changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Clear action")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Paste##clcaPaste", 50, 0) then
                local clipboard = ""
                if r.CF_GetClipboard then
                    clipboard = r.CF_GetClipboard("")
                end
                
                if clipboard and clipboard ~= "" then
                    clipboard = clipboard:gsub("^%s+", ""):gsub("%s+$", "")
                    
                    local cmd_id = clipboard:match("^(_?%w+)$")
                    if cmd_id then
                        button.ctrl_left_click.command = cmd_id
                        local cmd_id_no_underscore = cmd_id:gsub("^_", "")
                        local numeric_id = tonumber(cmd_id_no_underscore)
                        if numeric_id then
                            local retval, cmd_name = r.kbd_getTextFromCmd(numeric_id, 0)
                            if retval and cmd_name and cmd_name ~= "" then
                                button.ctrl_left_click.name = cmd_name
                            end
                        end
                        changed = true
                    else
                        r.MB("Could not parse command ID from clipboard.\nClipboard content: " .. clipboard, "Paste ID", 0)
                    end
                else
                    r.MB("Clipboard is empty.\n\nCopy a command ID first.", "Paste ID", 0)
                end
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Paste command ID from clipboard\n(Copy ID in Action List first)")
            end

            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Find##clcaFind", 35, 0) then
                OpenActionFinder(custom_buttons.current_edit, "ctrl_left_click", button.ctrl_left_click.name or "")
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Open Action Finder")
            end

            r.ImGui_SameLine(ctx)
            r.ImGui_Text(ctx, "Type")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetNextItemWidth(ctx, 80)
            do
                local rv_type, new_type = r.ImGui_Combo(ctx, "##clcaType", button.ctrl_left_click.type or 0, "Main\0MIDI Editor\0")
                if rv_type then button.ctrl_left_click.type = new_type; changed = true end
            end

            if changed then custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end

            SectionHeader(ctx, "Right Click Menu", "Drag items into folders to create submenus")
            button.right_menu = button.right_menu or {}
            button.right_menu.items = button.right_menu.items or {}
            
            EnsureUniqueIDs(button.right_menu.items)


                local remove_index
                local payload_type = "TK_BTN_RCMENU_ITEM"

                
                if r.ImGui_BeginTable(ctx, "RCM_TABLE", 8,
                        r.ImGui_TableFlags_SizingStretchProp()
                        | r.ImGui_TableFlags_BordersInnerV()
                    ) then
                    r.ImGui_TableSetupColumn(ctx, "Drag", r.ImGui_TableColumnFlags_WidthFixed(), 30)
                    r.ImGui_TableSetupColumn(ctx, "Name", 0)
                    r.ImGui_TableSetupColumn(ctx, "Cmd", r.ImGui_TableColumnFlags_WidthFixed(), 100)
                    r.ImGui_TableSetupColumn(ctx, "X", r.ImGui_TableColumnFlags_WidthFixed(), 20)
                    r.ImGui_TableSetupColumn(ctx, "Paste", r.ImGui_TableColumnFlags_WidthFixed(), 40)
                    r.ImGui_TableSetupColumn(ctx, "Find", r.ImGui_TableColumnFlags_WidthFixed(), 35)
                    r.ImGui_TableSetupColumn(ctx, "Type", r.ImGui_TableColumnFlags_WidthFixed(), 60)
                    r.ImGui_TableSetupColumn(ctx, "Del", r.ImGui_TableColumnFlags_WidthFixed(), 20)
                    r.ImGui_TableHeadersRow(ctx)

                    local display_order = GetDisplayOrder(button.right_menu.items)
                    
                    local previous_top_level_folder = nil
                    
                    for i, entry in ipairs(display_order) do
                        local idx = entry.idx
                        local depth = entry.depth
                        local item = button.right_menu.items[idx]
                        r.ImGui_PushID(ctx, idx)
                        
                        local is_submenu = item.is_submenu or false
                        
                        if depth == 0 and is_submenu then
                            if previous_top_level_folder then
                                r.ImGui_TableNextRow(ctx, 0, 8)  
                                r.ImGui_TableSetColumnIndex(ctx, 0)
                                for col = 0, 4 do
                                    r.ImGui_TableSetColumnIndex(ctx, col)
                                    r.ImGui_TableSetBgColor(ctx, r.ImGui_TableBgTarget_CellBg(), 0x40404040)
                                end
                            end
                            previous_top_level_folder = idx
                        end
                        
                        r.ImGui_TableNextRow(ctx)
                        
                        if depth > 0 or is_submenu then
                            local color_depth = is_submenu and depth or (depth - 1)
                            if color_depth >= 0 then
                                r.ImGui_TableSetBgColor(ctx, r.ImGui_TableBgTarget_RowBg0(), GetFolderColor(color_depth))
                            end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 0)

                        local handle_w   = 30
                        local handle_h   = r.ImGui_GetTextLineHeightWithSpacing(ctx)
                        local handle_txt = "≡≡"
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(),        0x00000000)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x66666633)
                        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(),  0x88888855)
                        r.ImGui_Button(ctx, handle_txt .. "##drag", handle_w, handle_h)
                        r.ImGui_PopStyleColor(ctx, 3)

                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeAll())
                            r.ImGui_SetTooltip(ctx, "Drag to move")
                        end

                        if r.ImGui_BeginDragDropSource(ctx) then
                            r.ImGui_SetDragDropPayload(ctx, payload_type, tostring(idx))
                            r.ImGui_Text(ctx, "Drag: " .. (item.name ~= "" and item.name or ("Item " .. idx)))
                            r.ImGui_EndDragDropSource(ctx)
                        end

                        if r.ImGui_BeginDragDropTarget(ctx) then
                            local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, payload_type)
                            if ok then
                                local from = tonumber(payload)
                                if from and from ~= idx then
                                    local dragged_item = button.right_menu.items[from]
                                    local target_item = button.right_menu.items[idx]
                                    
                                    if (dragged_item.parent_id or 0) == (target_item.parent_id or 0) then
                                        if MoveItemToPosition(button.right_menu.items, from, idx) then
                                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                                        end
                                    end
                                end
                            end
                            r.ImGui_EndDragDropTarget(ctx)
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 1)
                        
                        if item.parent_id then
                            if r.ImGui_SmallButton(ctx, "⬅##unfolder" .. idx) then
                                item.parent_id = nil
                                custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Remove from folder")
                            end
                            r.ImGui_SameLine(ctx)
                        end
                        
                        r.ImGui_SetNextItemWidth(ctx, -1)
                        local display_name = item.name or ""
                        
                        local icon = "📁"
                        if display_name:sub(1, #icon) == icon then
                            display_name = display_name:sub(#icon + 1)
                            if display_name:sub(1, 1) == " " then
                                display_name = display_name:sub(2)
                            end
                            item.name = display_name
                            custom_buttons.SaveCurrentButtons()
                        end
                        
                        local indent = string.rep("  ", depth)
                        
                        if is_submenu then
                            display_name = indent .. "📁 " .. display_name
                        else
                            display_name = indent .. display_name
                        end
                        
                        local rv_name, new_name = r.ImGui_InputText(ctx, "##name", display_name)
                        if rv_name then 
                            local icon = "📁"
                            if new_name:sub(1, #icon) == icon then
                                new_name = new_name:sub(#icon + 1)
                            end
                            while new_name:sub(1, 1) == " " do
                                new_name = new_name:sub(2)
                            end
                            
                            item.name = new_name
                            custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                        end
                        
                        if is_submenu and r.ImGui_BeginDragDropTarget(ctx) then
                            local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, payload_type)
                            if ok then
                                local from = tonumber(payload)
                                if from and from ~= idx then
                                    local dragged_item = button.right_menu.items[from]
                                    
                                    local target_depth = GetItemDepth(button.right_menu.items, item)
                                    if target_depth < 3 then  
                                        dragged_item.parent_id = item.unique_id
                                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                                    else
                                        r.ShowConsoleMsg("Maximum folder depth (4 levels) reached!\n")
                                    end
                                end
                            end
                            r.ImGui_EndDragDropTarget(ctx)
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 2)
                        if not is_submenu then
                            r.ImGui_SetNextItemWidth(ctx, -1)
                            local rv_cmd, new_cmd = r.ImGui_InputText(ctx, "##cmd", item.command or "")
                            if rv_cmd then item.command = new_cmd; custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 3)
                        if not is_submenu then
                            if r.ImGui_SmallButton(ctx, "X##clear" .. idx) then
                                item.name = ""
                                item.command = ""
                                custom_buttons.SaveCurrentButtons()
                                has_unsaved_changes = true
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Clear action")
                            end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 4)
                        if not is_submenu then
                            if r.ImGui_SmallButton(ctx, "Paste##paste" .. idx) then
                                local clipboard = ""
                                if r.CF_GetClipboard then
                                    clipboard = r.CF_GetClipboard("")
                                end
                                
                                if clipboard and clipboard ~= "" then
                                    clipboard = clipboard:gsub("^%s+", ""):gsub("%s+$", "")
                                    local cmd_id = clipboard:match("^(_?%w+)$")
                                    if cmd_id then
                                        item.command = cmd_id
                                        custom_buttons.SaveCurrentButtons()
                                        has_unsaved_changes = true
                                    end
                                end
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Paste command ID")
                            end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 5)
                        if not is_submenu then
                            if r.ImGui_SmallButton(ctx, "Find##find" .. idx) then
                                action_finder.open = true
                                action_finder.target_button = custom_buttons.current_edit
                                action_finder.target_action_type = "right_menu"
                                action_finder.target_menu_idx = idx
                                action_finder.search_text = item.name or ""
                                action_finder.results = {}
                                action_finder.selected_index = -1
                                action_finder.needs_search = (action_finder.search_text ~= "" and #action_finder.search_text >= 2)
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Open Action Finder")
                            end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 6)
                        if not is_submenu then
                            r.ImGui_SetNextItemWidth(ctx, -1)
                            local rv_type, new_type = r.ImGui_Combo(ctx, "##type", item.type or 0, "Main\0MIDI Editor\0")
                            if rv_type then item.type = new_type; custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end
                        end

                        r.ImGui_TableSetColumnIndex(ctx, 7)
                        r.ImGui_SetNextItemWidth(ctx, -1)
                        if r.ImGui_Button(ctx, "X##del") then
                            remove_index = idx
                        end

                        r.ImGui_PopID(ctx)
                    end

                    r.ImGui_EndTable(ctx)
                end

                r.ImGui_Spacing(ctx)
                local avail_width = r.ImGui_GetContentRegionAvail(ctx)
                local button_size = 30
                local spacing_between = 10
                local total_width = (button_size * 2) + spacing_between
                local center_pos = (avail_width - total_width) * 0.5
                if center_pos > 0 then
                    r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + center_pos)
                end
                
                r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), button_size * 0.5)
                if r.ImGui_Button(ctx, "➕##addMenuItem", button_size, button_size) then
                    local max_id = EnsureUniqueIDs(button.right_menu.items)
                    table.insert(button.right_menu.items, { name = "New Item", command = "", type = 0, is_submenu = false, unique_id = max_id + 1 })
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                end
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Add a menu item")
                end
                
                r.ImGui_SameLine(ctx, 0, spacing_between)
                if r.ImGui_Button(ctx, "📁##addSubmenu", button_size, button_size) then
                    local max_id = EnsureUniqueIDs(button.right_menu.items)
                    table.insert(button.right_menu.items, 1, { name = "New Folder", command = "", type = 0, is_submenu = true, unique_id = max_id + 1 })
                    
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                end
                r.ImGui_PopStyleVar(ctx)
                
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Add a submenu folder")
                end

                if remove_index then
                    local removed_item = button.right_menu.items[remove_index]
                    
                    if removed_item and removed_item.is_submenu then
                        for _, it in ipairs(button.right_menu.items) do
                            if it.parent_id == removed_item.unique_id then
                                it.parent_id = nil 
                            end
                        end
                    end
                    
                    table.remove(button.right_menu.items, remove_index)
                    
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
        end  
        
    end  
    
    if cb_section_states.toggle_open then
        local rv_remember, new_remember = r.ImGui_Checkbox(ctx, "Remember Toggle States##rememberToggle", custom_buttons.remember_toggle_states)
        if rv_remember then
            custom_buttons.remember_toggle_states = new_remember
            if custom_buttons.current_preset then
                custom_buttons.SaveButtonPreset(custom_buttons.current_preset)
            end
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Remember the state of toggle buttons in this preset\n(Per-preset setting - each button preset can have its own behavior)")
        end
        
        SectionHeader(ctx, "Group Visibility Control")
        
        if not button.is_group_visibility_toggle then
            button.is_group_visibility_toggle = false
        end
        
        local rv_grp_vis, new_grp_vis = r.ImGui_Checkbox(ctx, "Use as Group Visibility Toggle##grpVisToggle", button.is_group_visibility_toggle)
        if rv_grp_vis then
            button.is_group_visibility_toggle = new_grp_vis
            changed = true
            if new_grp_vis then
                button.show_toggle_state = true
            end
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Use this button to show/hide groups of buttons")
        end
        
        if button.is_group_visibility_toggle then
            r.ImGui_Spacing(ctx)
            r.ImGui_Text(ctx, "Mode:")
            
            if button.toggle_mode == nil then
                -- Migrate old toggle_radio_mode to new system
                if button.toggle_radio_mode ~= nil then
                    button.toggle_mode = button.toggle_radio_mode and "radio" or "toggle"
                    button.toggle_radio_mode = nil
                else
                    button.toggle_mode = "radio"
                end
            end
            
            local mode_changed = false
            
            if r.ImGui_RadioButton(ctx, "Radio Mode##radioMode", button.toggle_mode == "radio") then
                button.toggle_mode = "radio"
                mode_changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Only one toggle active at a time (stays active)")
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_RadioButton(ctx, "Toggle Mode##toggleMode", button.toggle_mode == "toggle") then
                button.toggle_mode = "toggle"
                mode_changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Click to activate, click again to deactivate and show all")
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_RadioButton(ctx, "Cycle Mode##cycleMode", button.toggle_mode == "cycle") then
                button.toggle_mode = "cycle"
                if not button.cycle_views then
                    button.cycle_views = {{name = "View 1", visible_groups = {}}}
                end
                if not button.cycle_current_view then
                    button.cycle_current_view = 1
                end
                mode_changed = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Click to cycle through different views")
            end
            
            if mode_changed then
                changed = true
            end
            
            r.ImGui_Separator(ctx)
            
            if button.toggle_mode == "cycle" then
                -- Cycle Mode UI
                if not button.cycle_views then
                    button.cycle_views = {{name = "View 1", visible_groups = {}}}
                end
                if not button.cycle_current_view then
                    button.cycle_current_view = 1
                end
                
                r.ImGui_Text(ctx, "Cycle Views:")
                
                -- Get all groups
                local all_groups = {}
                for _, btn in ipairs(custom_buttons.buttons) do
                    if btn.group and btn.group ~= "" then
                        local found = false
                        for _, g in ipairs(all_groups) do
                            if g == btn.group then
                                found = true
                                break
                            end
                        end
                        if not found then
                            table.insert(all_groups, btn.group)
                        end
                    end
                end
                table.sort(all_groups)
                
                local view_to_remove = nil
                
                if not button.editing_view_name then
                    button.editing_view_name = {}
                end
                
                for view_idx, view in ipairs(button.cycle_views) do
                    r.ImGui_PushID(ctx, view_idx)
                    
                    -- Ensure view has a name
                    if not view.name or view.name == "" then
                        view.name = "View " .. view_idx
                    end
                    
                    -- Highlight current view
                    local header_color = (view_idx == button.cycle_current_view) and 0x4080FFFF or 0x404040FF
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), header_color)
                    
                    -- Use saved name for header to prevent collapse during editing
                    if not button.editing_view_name[view_idx] then
                        button.editing_view_name[view_idx] = view.name
                    end
                    
                    local header_label = button.editing_view_name[view_idx] .. "##viewheader"
                    local is_open = r.ImGui_CollapsingHeader(ctx, header_label, r.ImGui_TreeNodeFlags_DefaultOpen())
                    
                    r.ImGui_PopStyleColor(ctx)
                    
                    if is_open then
                        r.ImGui_Indent(ctx)
                        
                        r.ImGui_Text(ctx, "View Name:")
                        r.ImGui_SameLine(ctx)
                        r.ImGui_SetNextItemWidth(ctx, 150)
                        local rv_name, new_name = r.ImGui_InputText(ctx, "##viewName", view.name)
                        if rv_name then 
                            view.name = new_name
                            changed = true 
                        end
                        
                        -- Update header name when input loses focus
                        if not r.ImGui_IsItemActive(ctx) then
                            button.editing_view_name[view_idx] = view.name
                        end
                        
                        -- Move up/down buttons
                        r.ImGui_SameLine(ctx)
                        if r.ImGui_Button(ctx, "▲##up") and view_idx > 1 then
                            button.cycle_views[view_idx], button.cycle_views[view_idx - 1] = 
                                button.cycle_views[view_idx - 1], button.cycle_views[view_idx]
                            if button.cycle_current_view == view_idx then
                                button.cycle_current_view = view_idx - 1
                            elseif button.cycle_current_view == view_idx - 1 then
                                button.cycle_current_view = view_idx
                            end
                            changed = true
                        end
                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_SetTooltip(ctx, "Move view up in cycle order")
                        end
                        
                        r.ImGui_SameLine(ctx)
                        if r.ImGui_Button(ctx, "▼##down") and view_idx < #button.cycle_views then
                            button.cycle_views[view_idx], button.cycle_views[view_idx + 1] = 
                                button.cycle_views[view_idx + 1], button.cycle_views[view_idx]
                            if button.cycle_current_view == view_idx then
                                button.cycle_current_view = view_idx + 1
                            elseif button.cycle_current_view == view_idx + 1 then
                                button.cycle_current_view = view_idx
                            end
                            changed = true
                        end
                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_SetTooltip(ctx, "Move view down in cycle order")
                        end
                        
                        r.ImGui_SameLine(ctx)
                        if r.ImGui_Button(ctx, "✖##delete") and #button.cycle_views > 1 then
                            view_to_remove = view_idx
                        end
                        if r.ImGui_IsItemHovered(ctx) then
                            r.ImGui_SetTooltip(ctx, "Delete this view")
                        end
                        
                        r.ImGui_Spacing(ctx)
                        r.ImGui_Text(ctx, "Visible groups in this view:")
                        
                        if not view.visible_groups then
                            view.visible_groups = {}
                            for _, g in ipairs(all_groups) do
                                view.visible_groups[g] = true
                            end
                        end
                        
                        if #all_groups > 0 then
                            for _, group_name in ipairs(all_groups) do
                                if view.visible_groups[group_name] == nil then
                                    view.visible_groups[group_name] = true
                                end
                                
                                local rv_grp, new_grp = r.ImGui_Checkbox(ctx, group_name .. "##" .. view_idx, view.visible_groups[group_name])
                                if rv_grp then 
                                    view.visible_groups[group_name] = new_grp
                                    changed = true 
                                end
                            end
                        else
                            r.ImGui_TextDisabled(ctx, "No groups available")
                        end
                        
                        r.ImGui_Unindent(ctx)
                    end
                    
                    r.ImGui_PopID(ctx)
                end
                
                if view_to_remove then
                    table.remove(button.cycle_views, view_to_remove)
                    if button.cycle_current_view >= view_to_remove then
                        button.cycle_current_view = math.max(1, button.cycle_current_view - 1)
                    end
                    changed = true
                end
                
                r.ImGui_Spacing(ctx)
                if r.ImGui_Button(ctx, "+ Add View") then
                    table.insert(button.cycle_views, {
                        name = "View " .. (#button.cycle_views + 1),
                        visible_groups = {}
                    })
                    changed = true
                end
                
            else
                -- Radio/Toggle Mode UI
                r.ImGui_Text(ctx, "Visible groups when active:")
                r.ImGui_Separator(ctx)
                
                local all_groups = {}
                for _, btn in ipairs(custom_buttons.buttons) do
                    if btn.group and btn.group ~= "" then
                        local found = false
                        for _, g in ipairs(all_groups) do
                            if g == btn.group then
                                found = true
                                break
                            end
                        end
                        if not found then
                            table.insert(all_groups, btn.group)
                        end
                    end
                end
                table.sort(all_groups)
                
                if not button.visible_groups then
                    button.visible_groups = {}
                    for _, g in ipairs(all_groups) do
                        button.visible_groups[g] = true
                    end
                end
                
                if #all_groups > 0 then
                    for _, group_name in ipairs(all_groups) do
                        if button.visible_groups[group_name] == nil then
                            button.visible_groups[group_name] = true
                        end
                        
                        rv, button.visible_groups[group_name] = r.ImGui_Checkbox(ctx, group_name, button.visible_groups[group_name])
                        if rv then changed = true end
                    end
                else
                    r.ImGui_TextDisabled(ctx, "No groups available")
                end
            end
        end
        
        SectionHeader(ctx, "Toggle State Visualization")
        
        if not button.show_toggle_state then
            button.show_toggle_state = false
        end
        if not button.toggle_on_color then
            button.toggle_on_color = 0x00FF00FF
        end
        
        local rv_toggle, new_toggle_state = r.ImGui_Checkbox(ctx, "Show Toggle State##toggleVis", button.show_toggle_state)
        if rv_toggle then 
            button.show_toggle_state = new_toggle_state
            changed = true
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Visualize the ON/OFF state of the button")
        end
        
        if button.show_toggle_state then
            local color_flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_AlphaBar()
            
            local is_icon_or_image = button.use_icon or button.use_image
            local has_image_tinting = is_icon_or_image and button.use_image_tinting and not button.use_shape
            
            local col1, col2, col3, col4 = EditorColumns(ctx, 20)
            
            r.ImGui_SetCursorPosX(ctx, col1)
            r.ImGui_Text(ctx, "Toggle ON Color:")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetCursorPosX(ctx, col2)
            rv, button.toggle_on_color = r.ImGui_ColorEdit4(ctx, "##toggleOnColor", button.toggle_on_color, color_flags)
            if rv then changed = true end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Button background color when the toggle is active")
            end
            
            r.ImGui_SameLine(ctx)
            r.ImGui_SetCursorPosX(ctx, col3)
            r.ImGui_Text(ctx, "Toggle OFF Color:")
            r.ImGui_SameLine(ctx)
            r.ImGui_SetCursorPosX(ctx, col4)
            if button.toggle_off_color == nil then
                button.toggle_off_color = button.color or 0x333333FF
            end
            rv, button.toggle_off_color = r.ImGui_ColorEdit4(ctx, "##toggleOffColor", button.toggle_off_color, color_flags)
            if rv then changed = true end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, "Button background color when the toggle is inactive")
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_SmallButton(ctx, "Reset##toggleOffReset") then
                button.toggle_off_color = nil
                changed = true
            end
            
            if has_image_tinting then
                r.ImGui_SetCursorPosX(ctx, col1)
                r.ImGui_Text(ctx, "Tint ON:")
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col2)
                local rv_tint
                rv_tint, button.image_tint_on = r.ImGui_ColorEdit4(ctx, "##TintOn", button.image_tint_on or 0x00FF00FF, color_flags)
                if rv_tint then changed = true end
                
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col3)
                r.ImGui_Text(ctx, "Tint OFF:")
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col4)
                rv_tint, button.image_tint_off = r.ImGui_ColorEdit4(ctx, "##TintOff", button.image_tint_off or 0xFFFFFFFF, color_flags)
                if rv_tint then changed = true end
            end
            
            if button.use_state_text then
                r.ImGui_SetCursorPosX(ctx, col1)
                r.ImGui_Text(ctx, "Text ON:")
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col2)
                r.ImGui_SetNextItemWidth(ctx, 100)
                local rv_txt
                rv_txt, button.text_on = r.ImGui_InputText(ctx, "##TextOn", button.text_on or "")
                if rv_txt then changed = true end
                
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col3)
                r.ImGui_Text(ctx, "Text OFF:")
                r.ImGui_SameLine(ctx)
                r.ImGui_SetCursorPosX(ctx, col4)
                r.ImGui_SetNextItemWidth(ctx, 100)
                rv_txt, button.text_off = r.ImGui_InputText(ctx, "##TextOff", button.text_off or "")
                if rv_txt then changed = true end
            end
        end
        
        if changed then custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true end
        
        r.ImGui_Separator(ctx)
    end
    end

end

function ButtonEditor.DeepCopyButton(button)
    local new_button = {}
    for k, v in pairs(button) do
        if type(v) == "table" then
            new_button[k] = {}
            for k2, v2 in pairs(v) do
                if type(v2) == "table" then
                    new_button[k][k2] = {}
                    for k3, v3 in pairs(v2) do
                        new_button[k][k2][k3] = v3
                    end
                else
                    new_button[k][k2] = v2
                end
            end
        else
            new_button[k] = v
        end
    end
    return new_button
end

function ButtonEditor.LoadButtonsFromPreset(preset_name, custom_buttons)
    if not preset_name or preset_name == "" then return {} end
    
    local original_preset = custom_buttons.current_preset
    local original_buttons = {}
    for i, btn in ipairs(custom_buttons.buttons) do
        original_buttons[i] = btn
    end
    
    custom_buttons.LoadButtonPreset(preset_name)
    local other_buttons = {}
    for i, btn in ipairs(custom_buttons.buttons) do
        other_buttons[i] = ButtonEditor.DeepCopyButton(btn)
    end
    
    custom_buttons.buttons = original_buttons
    custom_buttons.current_preset = original_preset
    
    return other_buttons
end

function ButtonEditor.CopyButtonToCurrentPreset(button_data, custom_buttons)
    if not button_data then return false end
    
    local new_button = ButtonEditor.DeepCopyButton(button_data)
    
    if new_button.use_icon and new_button.icon_name then
        local icon, status = ButtonEditor.LoadIconForPreview(new_button)
        if status == "file_not_found" or status == "load_failed" then
            new_button.use_icon = false
            new_button.icon_name = nil
            new_button.name = (new_button.name or "Button") .. " (icon removed)"
        end
    end
    
    local max_id = 0
    for _, btn in ipairs(custom_buttons.buttons) do
        if btn.id and btn.id > max_id then
            max_id = btn.id
        end
    end
    new_button.id = max_id + 1
    
    table.insert(custom_buttons.buttons, new_button)
    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
    
    custom_buttons.current_edit = #custom_buttons.buttons
    
    return true
end

function ButtonEditor.LoadIconForPreview(button)
    if not (button.use_icon and button.icon_name) then
        return nil, "no_icon"
    end
    
    local ButtonRenderer = require('button_renderer')
    
    if not r.ImGui_ValidatePtr(ButtonRenderer.image_cache[button.icon_name], 'ImGui_Image*') then
        local icon_path
        if button.icon_name:match("^/") or button.icon_name:match("^[A-Za-z]:") then
            icon_path = button.icon_name
        else
            local resource_path = r.GetResourcePath()
            icon_path = resource_path .. "/Data/toolbar_icons/" .. button.icon_name
        end
        
        if r.file_exists(icon_path) then
            local ok, img = pcall(r.ImGui_CreateImage, icon_path)
            if ok and r.ImGui_ValidatePtr(img, 'ImGui_Image*') then
                ButtonRenderer.image_cache[button.icon_name] = img
                return img, "loaded"
            else
                return nil, "load_failed"
            end
        else
            return nil, "file_not_found"
        end
    end
    
    return ButtonRenderer.image_cache[button.icon_name], "cached"
end

function ButtonEditor.GetIconStatusText(button, status)
    if not button.use_icon then
        return ""
    end
    
    local icon_name = button.icon_name or "unknown"
    
    if status == "file_not_found" then
        return "🚫 Icon missing: " .. icon_name
    elseif status == "load_failed" then
        return "⚠️ Icon corrupt: " .. icon_name
    elseif status == "no_icon" then
        return ""
    else
        return "✓ " .. icon_name
    end
end

function ButtonEditor.ShowCrossPresetImport(ctx, custom_buttons)
    if r.ImGui_CollapsingHeader(ctx, "Import from Other Presets") then
        local all_presets = custom_buttons.GetButtonPresets()
        local current_preset_name = custom_buttons.current_preset
        
        local other_presets = {}
        for _, preset in ipairs(all_presets) do
            if preset ~= current_preset_name then
                table.insert(other_presets, preset)
            end
        end
        
        if #other_presets == 0 then
            r.ImGui_TextDisabled(ctx, "No other presets available")
            return
        end
        
        r.ImGui_Text(ctx, "Select preset to import buttons from:")
        
        for _, preset_name in ipairs(other_presets) do
            if r.ImGui_TreeNode(ctx, preset_name) then
                local other_buttons = ButtonEditor.LoadButtonsFromPreset(preset_name, custom_buttons)
                
                if #other_buttons == 0 then
                    r.ImGui_TextDisabled(ctx, "No buttons in this preset")
                else
                    if r.ImGui_BeginTable(ctx, "ImportButtons_" .. preset_name, 3, 
                        r.ImGui_TableFlags_Borders() | r.ImGui_TableFlags_RowBg()) then
                        
                        r.ImGui_TableSetupColumn(ctx, "Button", r.ImGui_TableColumnFlags_WidthFixed(), 200)
                        r.ImGui_TableSetupColumn(ctx, "Action", r.ImGui_TableColumnFlags_WidthStretch())
                        r.ImGui_TableSetupColumn(ctx, "Copy", r.ImGui_TableColumnFlags_WidthFixed(), 60)
                        r.ImGui_TableHeadersRow(ctx)
                        
                        for i, button in ipairs(other_buttons) do
                            r.ImGui_PushID(ctx, "import_" .. preset_name .. "_" .. i)
                            r.ImGui_TableNextRow(ctx)
                            
                            r.ImGui_TableSetColumnIndex(ctx, 0)
                            local button_name = button.name or "Button " .. i
                            local preview_color = button.color or 0x333333FF
                            
                            if button.use_icon and button.icon_name then
                                local icon, status = ButtonEditor.LoadIconForPreview(button)
                                
                                if status == "cached" or status == "loaded" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                    
                                    if r.ImGui_Button(ctx, "##preview_bg_" .. i, 180, 25) then
                                    end
                                    
                                    local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                                    local icon_x = button_min_x + 3
                                    local icon_y = button_min_y + 2.5
                                    local text_x = icon_x + 22
                                    local text_y = button_min_y + 4
                                    
                                    local draw_list = r.ImGui_GetWindowDrawList(ctx)
                                    
                                    local uv_x1 = 0.0    
                                    local uv_x2 = 0.33333  
                                    local uv_y1 = 0.0
                                    local uv_y2 = 1.0
                                    
                                    r.ImGui_DrawList_AddImage(draw_list, icon, 
                                        icon_x, icon_y, 
                                        icon_x + 20, icon_y + 20,
                                        uv_x1, uv_y1, uv_x2, uv_y2)
                                    
                                    local text_color = button.text_color or 0xFFFFFFFF
                                    r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, button_name)
                                    
                                    r.ImGui_PopStyleColor(ctx)
                                    
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                elseif status == "file_not_found" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x663333FF) -- Dark red
                                    r.ImGui_Button(ctx, "🚫 " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                elseif status == "load_failed" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x665533FF) -- Dark orange
                                    r.ImGui_Button(ctx, "⚠️ " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                else
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                    r.ImGui_Button(ctx, "? " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, "Unknown icon error")
                                    end
                                end
                            else
                                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                r.ImGui_Button(ctx, button_name .. "##preview_" .. i, 180, 25)
                                r.ImGui_PopStyleColor(ctx)
                            end
                            
                            r.ImGui_TableSetColumnIndex(ctx, 1)
                            local action_text = "No action"
                            if button.left_click and button.left_click.name then
                                action_text = button.left_click.name
                            elseif button.left_click and button.left_click.command then
                                action_text = tostring(button.left_click.command)
                            end
                            r.ImGui_Text(ctx, action_text)
                            
                            r.ImGui_TableSetColumnIndex(ctx, 2)
                            if r.ImGui_Button(ctx, "Copy##copy_" .. i, 50, 25) then
                                if ButtonEditor.CopyButtonToCurrentPreset(button, custom_buttons) then
                                    r.ImGui_SetTooltip(ctx, "Button copied successfully!")
                                end
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Copy this button to current preset")
                            end
                            
                            r.ImGui_PopID(ctx)
                        end
                        
                        r.ImGui_EndTable(ctx)
                    end
                end
                
                r.ImGui_TreePop(ctx)
            end
        end
    end
end

function ButtonEditor.ShowIconHealthCheck(ctx, custom_buttons)
    if r.ImGui_CollapsingHeader(ctx, "Icon Health Check") then
        local broken_icons = {}
        local working_icons = {}
        
        for i, button in ipairs(custom_buttons.buttons) do
            if button.use_icon and button.icon_name then
                local icon, status = ButtonEditor.LoadIconForPreview(button)
                if status == "file_not_found" or status == "load_failed" then
                    table.insert(broken_icons, {
                        index = i,
                        button = button,
                        status = status
                    })
                else
                    table.insert(working_icons, {
                        index = i,
                        button = button,
                        status = status
                    })
                end
            end
        end
        
        local total_icon_buttons = #broken_icons + #working_icons
        
        if total_icon_buttons == 0 then
            r.ImGui_TextDisabled(ctx, "No buttons with icons in current preset")
        else
            r.ImGui_Text(ctx, string.format("Icons Status: %d working, %d broken", #working_icons, #broken_icons))
            
            if #broken_icons > 0 then
                r.ImGui_Separator(ctx)
                r.ImGui_TextColored(ctx, 0xFF4444FF, "⚠️ Broken Icons:")
                
                for _, entry in ipairs(broken_icons) do
                    r.ImGui_PushID(ctx, "broken_" .. entry.index)
                    
                    local button_name = entry.button.name or ("Button " .. entry.index)
                    local icon_name = entry.button.icon_name or "unknown"
                    local status_text = ButtonEditor.GetIconStatusText(entry.button, entry.status)
                    
                    r.ImGui_BulletText(ctx, button_name .. " - " .. status_text)
                    r.ImGui_SameLine(ctx)
                    
                    if r.ImGui_Button(ctx, "Fix") then
                        entry.button.use_icon = false
                        entry.button.icon_name = nil
                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    end
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, "Disable icon for this button")
                    end
                    
                    r.ImGui_PopID(ctx)
                end
                
                r.ImGui_Separator(ctx)
                if r.ImGui_Button(ctx, "Fix All Broken Icons") then
                    for _, entry in ipairs(broken_icons) do
                        entry.button.use_icon = false
                        entry.button.icon_name = nil
                    end
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                end
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Disable icons for all buttons with missing/broken icons")
                end
            end
            
            if #working_icons > 0 then
                r.ImGui_Separator(ctx)
                r.ImGui_TextColored(ctx, 0x44FF44FF, "✓ Working Icons:")
                for _, entry in ipairs(working_icons) do
                    local button_name = entry.button.name or ("Button " .. entry.index)
                    local icon_name = entry.button.icon_name or "unknown"
                    r.ImGui_BulletText(ctx, button_name .. " - ✓ " .. icon_name)
                end
            end
        end
    end
end

function ButtonEditor.ShowImportWindow(ctx, custom_buttons)
    if not import_window.open then return end
    
    if not import_window.ctx then
        import_window.ctx = r.ImGui_CreateContext('Import Buttons')
    end
    
    local ctx_import = import_window.ctx
    local visible, open = r.ImGui_Begin(ctx_import, import_window.title, true)
    
    if not open then
        import_window.open = false
    end
    
    if visible and open then
        r.ImGui_SetWindowSize(ctx_import, 600, 400, r.ImGui_Cond_FirstUseEver())
        
        r.ImGui_Text(ctx_import, "Copy buttons from other presets to the current preset.")
        r.ImGui_Separator(ctx_import)
        
        local all_presets = custom_buttons.GetButtonPresets()
        local current_preset_name = custom_buttons.current_preset
        
        local other_presets = {}
        for _, preset in ipairs(all_presets) do
            if preset ~= current_preset_name then
                table.insert(other_presets, preset)
            end
        end
        
        if #other_presets == 0 then
            r.ImGui_TextDisabled(ctx_import, "No other presets available")
        else
            r.ImGui_Text(ctx_import, "Current preset: " .. (current_preset_name or "None"))
            r.ImGui_Separator(ctx_import)
            
            for idx, preset_name in ipairs(other_presets) do
                r.ImGui_PushID(ctx_import, "preset_" .. idx)
                if r.ImGui_TreeNode(ctx_import, preset_name) then
                    local other_buttons = ButtonEditor.LoadButtonsFromPreset(preset_name, custom_buttons)
                    
                    if #other_buttons == 0 then
                        r.ImGui_TextDisabled(ctx_import, "No buttons in this preset")
                    else
                        if r.ImGui_BeginTable(ctx_import, "ImportButtons_" .. preset_name, 3, 
                            r.ImGui_TableFlags_Borders() | r.ImGui_TableFlags_RowBg()) then
                            
                            r.ImGui_TableSetupColumn(ctx_import, "Button", r.ImGui_TableColumnFlags_WidthFixed(), 200)
                            r.ImGui_TableSetupColumn(ctx_import, "Action", r.ImGui_TableColumnFlags_WidthStretch())
                            r.ImGui_TableSetupColumn(ctx_import, "Copy", r.ImGui_TableColumnFlags_WidthFixed(), 60)
                            r.ImGui_TableHeadersRow(ctx_import)
                            
                            r.ImGui_PushStyleVar(ctx_import, r.ImGui_StyleVar_ButtonTextAlign(), 0.0, 0.5)
                            
                            for i, button in ipairs(other_buttons) do
                                r.ImGui_PushID(ctx_import, "import_" .. preset_name .. "_" .. i)
                                r.ImGui_TableNextRow(ctx_import)
                                
                                r.ImGui_TableSetColumnIndex(ctx_import, 0)
                                local button_name = button.name or "Button " .. i
                                local preview_color = button.color or 0x333333FF
                                
                                if button.use_icon and button.icon_name then
                                    local icon, status = ButtonEditor.LoadIconForPreview(button)
                                    
                                    if status == "cached" or status == "loaded" then
                                        r.ImGui_PushStyleColor(ctx_import, r.ImGui_Col_Button(), preview_color)
                                        
                                        if r.ImGui_Button(ctx_import, "##preview_bg_" .. i, 180, 25) then
                                        end
                                        
                                        local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx_import)
                                        local icon_x = button_min_x + 3
                                        local icon_y = button_min_y + 2.5
                                        local text_x = icon_x + 22
                                        local text_y = button_min_y + 4
                                        
                                        local draw_list = r.ImGui_GetWindowDrawList(ctx_import)
                                        
                                        local uv_x1 = 0.0     
                                        local uv_x2 = 0.33333  
                                        local uv_y1 = 0.0
                                        local uv_y2 = 1.0
                                        
                                        r.ImGui_DrawList_AddImage(draw_list, icon, 
                                            icon_x, icon_y, 
                                            icon_x + 20, icon_y + 20,
                                            uv_x1, uv_y1, uv_x2, uv_y2)
                                        
                                        local text_color = button.text_color or 0xFFFFFFFF
                                        r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, button_name)
                                        
                                        r.ImGui_PopStyleColor(ctx_import)
                                        
                                        if r.ImGui_IsItemHovered(ctx_import) then
                                            r.ImGui_SetTooltip(ctx_import, ButtonEditor.GetIconStatusText(button, status))
                                        end
                                        
                                    elseif status == "file_not_found" then
                                        r.ImGui_PushStyleColor(ctx_import, r.ImGui_Col_Button(), 0x663333FF) -- Dark red
                                        r.ImGui_Button(ctx_import, "🚫 " .. button_name .. "##preview_" .. i, 180, 25)
                                        r.ImGui_PopStyleColor(ctx_import)
                                        if r.ImGui_IsItemHovered(ctx_import) then
                                            r.ImGui_SetTooltip(ctx_import, ButtonEditor.GetIconStatusText(button, status))
                                        end
                                        
                                    elseif status == "load_failed" then
                                        r.ImGui_PushStyleColor(ctx_import, r.ImGui_Col_Button(), 0x665533FF) -- Dark orange
                                        r.ImGui_Button(ctx_import, "⚠️ " .. button_name .. "##preview_" .. i, 180, 25)
                                        r.ImGui_PopStyleColor(ctx_import)
                                        if r.ImGui_IsItemHovered(ctx_import) then
                                            r.ImGui_SetTooltip(ctx_import, ButtonEditor.GetIconStatusText(button, status))
                                        end
                                        
                                    else
                                        r.ImGui_PushStyleColor(ctx_import, r.ImGui_Col_Button(), preview_color)
                                        r.ImGui_Button(ctx_import, "? " .. button_name .. "##preview_" .. i, 180, 25)
                                        r.ImGui_PopStyleColor(ctx_import)
                                        if r.ImGui_IsItemHovered(ctx_import) then
                                            r.ImGui_SetTooltip(ctx_import, "Unknown icon error")
                                        end
                                    end
                                else
                                    r.ImGui_PushStyleColor(ctx_import, r.ImGui_Col_Button(), preview_color)
                                    r.ImGui_Button(ctx_import, button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx_import)
                                end
                                
                                r.ImGui_TableSetColumnIndex(ctx_import, 1)
                                local action_text = "No action"
                                if button.left_click and button.left_click.name then
                                    action_text = button.left_click.name
                                elseif button.left_click and button.left_click.command then
                                    action_text = tostring(button.left_click.command)
                                end
                                r.ImGui_Text(ctx_import, action_text)
                                
                                r.ImGui_TableSetColumnIndex(ctx_import, 2)
                                if r.ImGui_Button(ctx_import, "Copy", 50, 25) then
                                    if ButtonEditor.CopyButtonToCurrentPreset(button, custom_buttons) then
                                        r.ImGui_SetTooltip(ctx_import, "Button copied successfully!")
                                    end
                                end
                                if r.ImGui_IsItemHovered(ctx_import) then
                                    r.ImGui_SetTooltip(ctx_import, "Copy this button to current preset")
                                end
                                
                                r.ImGui_PopID(ctx_import)
                            end
                            
                            r.ImGui_PopStyleVar(ctx_import) 
                            
                            r.ImGui_EndTable(ctx_import)
                        end
                    end
                    
                    r.ImGui_TreePop(ctx_import)
                end
                r.ImGui_PopID(ctx_import)
            end
        end
        
        r.ImGui_End(ctx_import)
    end
end

function ButtonEditor.ShowIconCheckWindow(ctx, custom_buttons)
    if not icon_check_window.open then return end
    
    if not icon_check_window.ctx then
        icon_check_window.ctx = r.ImGui_CreateContext('Icon Health Check')
    end
    
    local ctx_check = icon_check_window.ctx
    local visible, open = r.ImGui_Begin(ctx_check, icon_check_window.title, true)
    
    if not open then
        icon_check_window.open = false
    end
    
    if visible and open then
        r.ImGui_SetWindowSize(ctx_check, 500, 400, r.ImGui_Cond_FirstUseEver())
        
        r.ImGui_Text(ctx_check, "Check and fix broken icons in the current preset.")
        r.ImGui_Separator(ctx_check)
        
        local broken_icons = {}
        local working_icons = {}
        
        for i, button in ipairs(custom_buttons.buttons) do
            if button.use_icon and button.icon_name then
                local icon, status = ButtonEditor.LoadIconForPreview(button)
                if status == "file_not_found" or status == "load_failed" then
                    table.insert(broken_icons, {
                        index = i,
                        button = button,
                        status = status
                    })
                else
                    table.insert(working_icons, {
                        index = i,
                        button = button,
                        status = status
                    })
                end
            end
        end
        
        local total_icon_buttons = #broken_icons + #working_icons
        
        if total_icon_buttons == 0 then
            r.ImGui_TextDisabled(ctx_check, "No buttons with icons in current preset")
        else
            r.ImGui_Text(ctx_check, string.format("Icons Status: %d working, %d broken", #working_icons, #broken_icons))
            
            if #broken_icons > 0 then
                r.ImGui_Separator(ctx_check)
                r.ImGui_TextColored(ctx_check, 0xFF4444FF, "⚠️ Broken Icons:")
                
                for _, entry in ipairs(broken_icons) do
                    r.ImGui_PushID(ctx_check, "broken_" .. entry.index)
                    
                    local button_name = entry.button.name or ("Button " .. entry.index)
                    local icon_name = entry.button.icon_name or "unknown"
                    local status_text = ButtonEditor.GetIconStatusText(entry.button, entry.status)
                    
                    r.ImGui_BulletText(ctx_check, button_name .. " - " .. status_text)
                    r.ImGui_SameLine(ctx_check)
                    
                    if r.ImGui_Button(ctx_check, "Fix") then
                        entry.button.use_icon = false
                        entry.button.icon_name = nil
                        custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                    end
                    if r.ImGui_IsItemHovered(ctx_check) then
                        r.ImGui_SetTooltip(ctx_check, "Disable icon for this button")
                    end
                    
                    r.ImGui_PopID(ctx_check)
                end
                
                r.ImGui_Separator(ctx_check)
                if r.ImGui_Button(ctx_check, "Fix All Broken Icons") then
                    for _, entry in ipairs(broken_icons) do
                        entry.button.use_icon = false
                        entry.button.icon_name = nil
                    end
                    custom_buttons.SaveCurrentButtons(); has_unsaved_changes = true
                end
                if r.ImGui_IsItemHovered(ctx_check) then
                    r.ImGui_SetTooltip(ctx_check, "Disable icons for all buttons with missing/broken icons")
                end
            end
            
            if #working_icons > 0 then
                r.ImGui_Separator(ctx_check)
                r.ImGui_TextColored(ctx_check, 0x44FF44FF, "✓ Working Icons:")
                for _, entry in ipairs(working_icons) do
                    local button_name = entry.button.name or ("Button " .. entry.index)
                    local icon_name = entry.button.icon_name or "unknown"
                    r.ImGui_BulletText(ctx_check, button_name .. " - ✓ " .. icon_name)
                end
            end
        end
        
        r.ImGui_End(ctx_check)
    end
end

ButtonEditor.import_window = import_window
ButtonEditor.icon_check_window = icon_check_window

function ButtonEditor.HasUnsavedChanges()
    return has_unsaved_changes
end

function ButtonEditor.ResetUnsavedChanges()
    has_unsaved_changes = false
end

function ButtonEditor.MarkUnsavedChanges()
    has_unsaved_changes = true
end

function ButtonEditor.ShowImportInline(ctx, custom_buttons)
    r.ImGui_Text(ctx, "Copy buttons from other presets to the current preset.")
    r.ImGui_Separator(ctx)
    
    local all_presets = custom_buttons.GetButtonPresets()
    local current_preset_name = custom_buttons.current_preset
    
    local other_presets = {}
    for _, preset in ipairs(all_presets) do
        if preset ~= current_preset_name then
            table.insert(other_presets, preset)
        end
    end
    
    if #other_presets == 0 then
        r.ImGui_TextDisabled(ctx, "No other presets available")
    else
        r.ImGui_Text(ctx, "Current preset: " .. (current_preset_name or "None"))
        r.ImGui_Separator(ctx)
        
        for idx, preset_name in ipairs(other_presets) do
            r.ImGui_PushID(ctx, "preset_" .. idx)
            if r.ImGui_TreeNode(ctx, preset_name) then
                local other_buttons = ButtonEditor.LoadButtonsFromPreset(preset_name, custom_buttons)
                
                if #other_buttons == 0 then
                    r.ImGui_TextDisabled(ctx, "No buttons in this preset")
                else
                    if r.ImGui_BeginTable(ctx, "ImportButtons_" .. preset_name, 3, 
                        r.ImGui_TableFlags_Borders() | r.ImGui_TableFlags_RowBg()) then
                        
                        r.ImGui_TableSetupColumn(ctx, "Button", r.ImGui_TableColumnFlags_WidthFixed(), 200)
                        r.ImGui_TableSetupColumn(ctx, "Action", r.ImGui_TableColumnFlags_WidthStretch())
                        r.ImGui_TableSetupColumn(ctx, "Copy", r.ImGui_TableColumnFlags_WidthFixed(), 60)
                        r.ImGui_TableHeadersRow(ctx)
                        
                        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ButtonTextAlign(), 0.0, 0.5)
                        
                        for i, button in ipairs(other_buttons) do
                            r.ImGui_PushID(ctx, "import_" .. preset_name .. "_" .. i)
                            r.ImGui_TableNextRow(ctx)
                            
                            r.ImGui_TableSetColumnIndex(ctx, 0)
                            local button_name = button.name or "Button " .. i
                            local preview_color = button.color or 0x333333FF
                            
                            if button.use_icon and button.icon_name then
                                local icon, status = ButtonEditor.LoadIconForPreview(button)
                                
                                if status == "cached" or status == "loaded" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                    
                                    if r.ImGui_Button(ctx, "##preview_bg_" .. i, 180, 25) then
                                    end
                                    
                                    local button_min_x, button_min_y = r.ImGui_GetItemRectMin(ctx)
                                    local icon_x = button_min_x + 3
                                    local icon_y = button_min_y + 2.5
                                    local text_x = icon_x + 22
                                    local text_y = button_min_y + 4
                                    
                                    local draw_list = r.ImGui_GetWindowDrawList(ctx)
                                    
                                    local uv_x1 = 0.0
                                    local uv_x2 = 0.33333
                                    local uv_y1 = 0.0
                                    local uv_y2 = 1.0
                                    
                                    r.ImGui_DrawList_AddImage(draw_list, icon, 
                                        icon_x, icon_y, 
                                        icon_x + 20, icon_y + 20,
                                        uv_x1, uv_y1, uv_x2, uv_y2)
                                    
                                    local text_color = button.text_color or 0xFFFFFFFF
                                    r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, button_name)
                                    
                                    r.ImGui_PopStyleColor(ctx)
                                    
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                elseif status == "file_not_found" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x663333FF)
                                    r.ImGui_Button(ctx, "🚫 " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                elseif status == "load_failed" then
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x665533FF)
                                    r.ImGui_Button(ctx, "⚠️ " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, ButtonEditor.GetIconStatusText(button, status))
                                    end
                                    
                                else
                                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                    r.ImGui_Button(ctx, "? " .. button_name .. "##preview_" .. i, 180, 25)
                                    r.ImGui_PopStyleColor(ctx)
                                    if r.ImGui_IsItemHovered(ctx) then
                                        r.ImGui_SetTooltip(ctx, "Unknown icon error")
                                    end
                                end
                            else
                                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preview_color)
                                r.ImGui_Button(ctx, button_name .. "##preview_" .. i, 180, 25)
                                r.ImGui_PopStyleColor(ctx)
                            end
                            
                            r.ImGui_TableSetColumnIndex(ctx, 1)
                            local action_text = "No action"
                            if button.left_click and button.left_click.name then
                                action_text = button.left_click.name
                            elseif button.left_click and button.left_click.command then
                                action_text = tostring(button.left_click.command)
                            end
                            r.ImGui_Text(ctx, action_text)
                            
                            r.ImGui_TableSetColumnIndex(ctx, 2)
                            if r.ImGui_Button(ctx, "Copy", 50, 25) then
                                if ButtonEditor.CopyButtonToCurrentPreset(button, custom_buttons) then
                                    r.ImGui_SetTooltip(ctx, "Button copied successfully!")
                                end
                            end
                            if r.ImGui_IsItemHovered(ctx) then
                                r.ImGui_SetTooltip(ctx, "Copy this button to current preset")
                            end
                            
                            r.ImGui_PopID(ctx)
                        end
                        
                        r.ImGui_PopStyleVar(ctx) 
                        
                        r.ImGui_EndTable(ctx)
                    end
                end
                
                r.ImGui_TreePop(ctx)
            end
            r.ImGui_PopID(ctx)
        end
    end
end

function ButtonEditor.HandleIconBrowser(ctx, custom_buttons, settings)
    if not IconBrowser or not IconBrowser.show_window then
        return
    end
    
    local ok, selected_icon = pcall(IconBrowser.Show, ctx, settings)
    
    if not ok then
        reaper.ShowConsoleMsg("IconBrowser error: " .. tostring(selected_icon) .. "\n")
        IconBrowser.show_window = false
        return
    end
    
    if selected_icon then
        if selecting_background_image then
            local image_path = nil
            if IconBrowser.browse_mode == "images" and IconBrowser.selected_image_path then
                image_path = IconBrowser.selected_image_path
            elseif IconBrowser.browse_mode == "icons" and selected_icon then
                image_path = selected_icon
            end
            
            if image_path and ButtonEditor.OnBackgroundImageSelected then
                ButtonEditor.OnBackgroundImageSelected(image_path)
            end
            selecting_background_image = false
            IconBrowser.selected_icon = nil
            IconBrowser.selected_image_path = nil
            IconBrowser.show_window = false
        elseif active_icon_button then
            local ButtonRenderer = require('button_renderer')
            
            if IconBrowser.browse_mode == "images" and IconBrowser.selected_image_path then
                active_icon_button.use_image = true
                active_icon_button.use_icon = false
                active_icon_button.image_path = IconBrowser.selected_image_path
                active_icon_button.image = nil
                active_icon_button.is_single_state_icon = true
                if active_icon_button.image_path and ButtonRenderer.image_cache[active_icon_button.image_path] then
                    ButtonRenderer.image_cache[active_icon_button.image_path] = nil
                end
            elseif IconBrowser.browse_mode == "track_icons" then
                active_icon_button.use_icon = true
                active_icon_button.use_image = false
                active_icon_button.is_single_state_icon = true
                if active_icon_button.icon_name and ButtonRenderer.image_cache[active_icon_button.icon_name] then
                    ButtonRenderer.image_cache[active_icon_button.icon_name] = nil
                end
                active_icon_button.icon_name = selected_icon
                active_icon_button.icon = nil
            else
                active_icon_button.use_icon = true
                active_icon_button.use_image = false
                active_icon_button.is_single_state_icon = false
                if active_icon_button.icon_name and ButtonRenderer.image_cache[active_icon_button.icon_name] then
                    ButtonRenderer.image_cache[active_icon_button.icon_name] = nil
                end
                active_icon_button.icon_name = selected_icon
                active_icon_button.icon = nil
            end
            
            custom_buttons.SaveCurrentButtons()
            has_unsaved_changes = true
            
            IconBrowser.selected_icon = nil
            IconBrowser.selected_image_path = nil
        end
    end
end

function ButtonEditor.OpenBackgroundImageBrowser()
    selecting_background_image = true
    active_icon_button = nil
    IconBrowser.show_window = true
end

function ButtonEditor.SetMarkPresetChangedCallback(callback)
    ButtonEditor.MarkTransportPresetChanged = callback
end

-- Handle Style Settings Window
function ButtonEditor.HandleStyleSettingsWindow(ctx)
    ShowStyleSettingsWindow(ctx)
end

function ButtonEditor.RenderActionFinder(ctx, custom_buttons)
    if not action_finder.open then return end
    
    if not r.CF_EnumerateActions then
        r.MB("Action Finder requires SWS Extension.\n\nPlease install SWS from:\nhttps://www.sws-extension.org/", "SWS Required", 0)
        action_finder.open = false
        return
    end
    
    local window_flags = r.ImGui_WindowFlags_NoCollapse()
    r.ImGui_SetNextWindowSize(ctx, 500, 400, r.ImGui_Cond_FirstUseEver())
    
    local bg_color = (settings and settings.background) or 0x1E1E1EFF
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), bg_color)
    local visible, open = r.ImGui_Begin(ctx, "Action Finder##action_finder_window", true, window_flags)
    if visible then
        r.ImGui_Text(ctx, "Search for actions:")
        r.ImGui_SameLine(ctx)
        
        r.ImGui_SetNextItemWidth(ctx, -1)
        local rv_search, new_search = r.ImGui_InputText(ctx, "##action_finder_search", action_finder.search_text)
        if rv_search then
            action_finder.search_text = new_search
            if new_search ~= "" and #new_search >= 2 then
                action_finder.results = SearchActions(new_search)
            else
                action_finder.results = {}
            end
            action_finder.selected_index = -1
        elseif action_finder.needs_search then
            action_finder.needs_search = false
            if action_finder.search_text ~= "" and #action_finder.search_text >= 2 then
                action_finder.results = SearchActions(action_finder.search_text)
            end
        end
        
        r.ImGui_Separator(ctx)
        
        if #action_finder.results == 0 and action_finder.search_text ~= "" and #action_finder.search_text >= 2 then
            r.ImGui_TextColored(ctx, 0xFFAA00FF, "No actions found matching '" .. action_finder.search_text .. "'")
        elseif #action_finder.results > 0 then
            r.ImGui_Text(ctx, "Found " .. #action_finder.results .. " actions (click to select):")
            r.ImGui_Spacing(ctx)
            
            local child_height = r.ImGui_GetContentRegionAvail(ctx) - 35
            if r.ImGui_BeginChild(ctx, "##action_results_list", 0, child_height, 1) then
                for i, result in ipairs(action_finder.results) do
                    local is_selected = (action_finder.selected_index == i)
                    local label = string.format("[%s] %s", result.section_name, result.name)
                    
                    if r.ImGui_Selectable(ctx, label .. "##action_" .. i, is_selected, r.ImGui_SelectableFlags_AllowDoubleClick()) then
                        action_finder.selected_index = i
                        
                        if r.ImGui_IsMouseDoubleClicked(ctx, 0) then
                            if action_finder.target_button and custom_buttons.buttons[action_finder.target_button] then
                                local btn = custom_buttons.buttons[action_finder.target_button]
                                local action_type = action_finder.target_action_type or "left_click"
                                
                                if action_type == "right_menu" and action_finder.target_menu_idx then
                                    local item = btn.right_menu and btn.right_menu.items and btn.right_menu.items[action_finder.target_menu_idx]
                                    if item then
                                        item.name = result.name
                                        item.command = result.cmd
                                        item.type = result.section
                                    end
                                else
                                    btn[action_type] = btn[action_type] or {}
                                    btn[action_type].name = result.name
                                    btn[action_type].command = result.cmd
                                    btn[action_type].type = result.section
                                end
                                custom_buttons.SaveCurrentButtons()
                                has_unsaved_changes = true
                            end
                            action_finder.open = false
                        end
                    end
                    
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, "ID: " .. result.cmd .. "\nSection: " .. result.section_name .. "\n\nDouble-click to apply")
                    end
                end
                r.ImGui_EndChild(ctx)
            end
        else
            r.ImGui_TextColored(ctx, 0x888888FF, "Type at least 2 characters to search...")
        end
        
        r.ImGui_Separator(ctx)
        
        local selected_result = action_finder.results[action_finder.selected_index]
        if selected_result then
            if r.ImGui_Button(ctx, "Apply Selected", 100, 0) then
                if action_finder.target_button and custom_buttons.buttons[action_finder.target_button] then
                    local btn = custom_buttons.buttons[action_finder.target_button]
                    local action_type = action_finder.target_action_type or "left_click"
                    
                    if action_type == "right_menu" and action_finder.target_menu_idx then
                        local item = btn.right_menu and btn.right_menu.items and btn.right_menu.items[action_finder.target_menu_idx]
                        if item then
                            item.name = selected_result.name
                            item.command = selected_result.cmd
                            item.type = selected_result.section
                        end
                    else
                        btn[action_type] = btn[action_type] or {}
                        btn[action_type].name = selected_result.name
                        btn[action_type].command = selected_result.cmd
                        btn[action_type].type = selected_result.section
                    end
                    custom_buttons.SaveCurrentButtons()
                    has_unsaved_changes = true
                end
                action_finder.open = false
            end
            r.ImGui_SameLine(ctx)
        end
        
        if r.ImGui_Button(ctx, "Cancel", 80, 0) then
            action_finder.open = false
        end
        
        r.ImGui_End(ctx)
    end
    r.ImGui_PopStyleColor(ctx)
    
    if not open then
        action_finder.open = false
    end
end

ButtonEditor.cb_section_states = cb_section_states

return ButtonEditor

