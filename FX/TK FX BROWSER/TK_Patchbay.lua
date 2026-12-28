-- @description TK FX BROWSER - Patchbay in its own window
-- @author TouristKiller
-- @version 3.8.0
-- @about Your tracks, sends and FX chains as nodes and cables. TK FX BROWSER does not have to run

local r = reaper

-- Get script path
local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")

-- This is only the window around the Patchbay, with its own settings and colours. The Patchbay
-- itself is the same file as in TK FX BROWSER. TK FX BROWSER does not have to run.
local patchbay_path = script_path .. "TKFXBPatchbay.lua"
if not r.file_exists(patchbay_path) then
    r.ShowMessageBox(
        "Cannot find TKFXBPatchbay.lua in:\n" .. patchbay_path .. "\n\n" ..
        "Please ensure the Patchbay module is in the same folder.",
        "TK Patchbay Viewer - Missing Dependency",
        0
    )
    return
end

-- Config file path (separate from TK FX BROWSER config)
local patchbay_config_path = script_path .. "patchbay_standalone_config.json"

-- Initialize ImGui context (standalone, isolated from TK FX BROWSER)
_G.ctx = r.ImGui_CreateContext("TK Patchbay Viewer")

-- Initialize config with defaults (isolated from TK FX BROWSER)
_G.config = {
    patchbay_node_width = 180,
    patchbay_snap_to_grid = false,
    patchbay_prevent_overlap = true,
    patchbay_show_master = true,
    patchbay_hide_child_master_flow = false,
    patchbay_selected_with_children = false,
    patchbay_selected_subtree = false,
    patchbay_only_explicit_routing = false,
    patchbay_show_flow = true,
    patchbay_show_folder_links = true,
    patchbay_show_send_type_badges = true,
    patchbay_cable_shop_post_fader_color = 0x4FB0C8FF,
    patchbay_cable_shop_post_fader_hover = 0x70D0E0FF,
    patchbay_cable_shop_post_fader_thickness = 1.5,
    patchbay_cable_shop_post_fader_visible = true,
    patchbay_cable_shop_pre_fader_color = 0xDDA050FF,
    patchbay_cable_shop_pre_fader_hover = 0xF0C070FF,
    patchbay_cable_shop_pre_fader_thickness = 1.7,
    patchbay_cable_shop_pre_fader_visible = true,
    patchbay_cable_shop_pre_fx_color = 0xB070D0FF,
    patchbay_cable_shop_pre_fx_hover = 0xC890E0FF,
    patchbay_cable_shop_pre_fx_thickness = 1.7,
    patchbay_cable_shop_pre_fx_visible = true,
    patchbay_cable_shop_muted_color = 0x666666AA,
    patchbay_cable_shop_muted_hover = 0x888888FF,
    patchbay_cable_shop_muted_thickness = 1.2,
    patchbay_cable_shop_muted_visible = true,
    patchbay_cable_shop_main_color = 0xC69A42CC,
    patchbay_cable_shop_main_hover = 0xDBB35AE0,
    patchbay_cable_shop_main_thickness = 1.8,
    patchbay_cable_shop_main_visible = true,
    patchbay_cable_shop_folder_links_color = 0x66CC88AA,
    patchbay_cable_shop_folder_links_hover = 0x88FFAAFF,
    patchbay_cable_shop_folder_links_thickness = 1.6,
    patchbay_cable_shop_folder_links_visible = true,
    patchbay_cable_shop_sidechain_color = 0x65B872FF,
    patchbay_cable_shop_sidechain_hover = 0x88D894FF,
    patchbay_cable_shop_sidechain_thickness = 2.0,
    patchbay_cable_shop_sidechain_visible = true,
    patchbay_cable_shop_midi_color = 0x4F8FD8FF,
    patchbay_cable_shop_midi_hover = 0x76AAE8FF,
    patchbay_cable_shop_midi_thickness = 1.6,
    patchbay_cable_shop_midi_visible = true,
    patchbay_cable_shop_phase_color = 0xFF4040FF,
    patchbay_cable_shop_phase_hover = 0xFF7070FF,
    patchbay_cable_shop_phase_thickness = 1.0,
    patchbay_cable_shop_phase_visible = true,
    patchbay_cable_shop_user_presets = "",
    routing_filter_text = "",
    routing_only_selected = false,
    window_alpha = 1.0,
    patchbay_colours = "studio",    -- or theme: those of the REAPER theme
    -- NOTE: LoadConfig below only copies keys that already exist here
    -- (`if _G.config[k] ~= nil`), so a setting missing from this table is
    -- written to disk and then silently dropped on the next start. Any new
    -- patchbay setting has to be declared here as well as used.
    --
    -- Everything below was being lost that way. The values match what the
    -- module falls back to when the key is absent, so declaring them changes
    -- nothing about a fresh start -- only about the second one.
    patchbay_fx_node_screenshots = false,
    patchbay_fx_node_follow = true,
    patchbay_fx_node_routing = false,
    patchbay_fx_node_overlap = true,
    patchbay_show_notes = false,
    patchbay_notes_source = "tk_notes",
    patchbay_notes_w = 320,
    patchbay_notes_h = 420,
    -- false, not a number: the module reads these with tonumber() and places
    -- the panel automatically while they are not numeric, so a declared 0 would
    -- pin it to the corner instead.
    patchbay_notes_off_x = false,
    patchbay_notes_off_y = false,
    patchbay_layout_preset = "hybrid",
    patchbay_lock_mode = "none",
    patchbay_route_filter = "all",
    patchbay_show_unrouted = false,
    patchbay_solo_path = false,
    patchbay_explicit_show_mainsend = false,
    patchbay_group_include_neighbors = true
}

-- Track selection tracking
_G.TRACK = nil
_G.patchbay_hide_top_filter_divider = true -- (a narrower toolbar)

-- One flat object of strings, numbers and booleans
local function json_encode(tbl)
    local keys, out = {}, {}
    for k, v in pairs(tbl) do
        local t = type(v)
        if t == "string" or t == "number" or t == "boolean" then keys[#keys + 1] = k end
    end
    table.sort(keys)
    for i, k in ipairs(keys) do
        local v = tbl[k]
        out[i] = '"' .. k .. '":' .. (type(v) == "string" and '"' .. v:gsub('[\\"]', "\\%0") .. '"' or tostring(v))
    end
    return "{" .. table.concat(out, ",") .. "}"
end

local function json_decode(s)
    local tbl, pos = {}, 1
    while true do
        local _, e, k = s:find('"([^"]+)"%s*:%s*', pos)
        if not e then return tbl end
        if s:sub(e + 1, e + 1) == '"' then
            local out, i = {}, e + 2
            while i <= #s do
                local c = s:sub(i, i)
                if c == '"' then break end
                if c == "\\" and s:find('^[\\"]', i + 1) then i = i + 1 c = s:sub(i, i) end
                out[#out + 1] = c
                i = i + 1
            end
            tbl[k], pos = table.concat(out), i + 1
        else
            local _, last, v = s:find("^([^,}]*)", e + 1)
            v = v:match("^%s*(.-)%s*$")
            if v == "true" then tbl[k] = true elseif v == "false" then tbl[k] = false else tbl[k] = tonumber(v) end
            pos = last + 1
        end
    end
end

-- Load config from JSON file
function _G.LoadConfig()
    if r.file_exists(patchbay_config_path) then
        local f = io.open(patchbay_config_path, "r")
        if f then
            local json_str = f:read("*a")
            f:close()
            if json_str and json_str ~= "" then
                local loaded = json_decode(json_str)
                for k, v in pairs(loaded) do
                    if _G.config[k] ~= nil then
                        -- versions before 1.4.0 wrote negative numbers back as text
                        if type(v) == "string" and type(_G.config[k]) ~= "string" then v = tonumber(v) or _G.config[k] end
                        _G.config[k] = v
                    end
                end
            end
        end
    end
end

-- Save config to JSON file, when something changed
local saved_text
function _G.SaveConfig()
    local text = json_encode(_G.config)
    if text == saved_text then return end
    local f = io.open(patchbay_config_path, "w")
    if f then
        f:write(text)
        f:close()
        saved_text = text
    end
end

-- Load config from file at startup
_G.LoadConfig()

-- Load the TKFXBPatchbay module
dofile(patchbay_path)

-- The colours, by role: TK FX BROWSER's Studio, or worked out from the REAPER theme as TK FX
-- BROWSER does (TK Theme and TK Theme Bit publish their own)
local function mix(a, b, t)
    local out = 0
    for s = 24, 8, -8 do
        local x, y = (a >> s) & 255, (b >> s) & 255
        out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out | 255
end
local function luma(c) return (0.299 * ((c >> 24) & 255) + 0.587 * ((c >> 16) & 255) + 0.114 * ((c >> 8) & 255)) / 255 end
local BLACK, WHITE = 0x000000FF, 0xFFFFFFFF
local STUDIO = { win = 0x161719FF, card = 0x1D1F22FF, field = 0x202226FF, on = 0x2B2D31FF, border = 0x2E3135FF, well = 0x121315FF,
    text = 0xEBE7DFFF, dim = 0x9A9CA1FF, faint = 0x76797FFF, accent = 0xF0A43AFF, light = false }

local function PublishedPalette(loaded)
    local f = io.open(r.GetResourcePath() .. "/Data/TK Theme/palette.txt", "rb")
    if not f then return nil end
    local s = f:read("a")
    f:close()
    if (s:match("theme=([^\r\n]*)") or ""):lower() ~= loaded then return nil end
    local p = {}
    for k, hex in s:gmatch("([%w_]+)=#(%x%x%x%x%x%x)") do p[k] = tonumber(hex, 16) << 8 | 255 end
    if not (p.panel and p.base and p.raised and p.glass and p.text and p.accent) then return nil end
    p.light = s:match("mode=(%a+)") == "light"
    return p
end

-- Themes leave a lot unset or unreadable, so each colour has to earn its place
local function ReaperPalette()
    local function get(name)
        local v = r.GetThemeColor(name, 0)
        if v < 0 then return nil end
        local cr, cg, cb = r.ColorFromNative(v)
        return cr << 24 | cg << 16 | cb << 8 | 255
    end
    local panel = get("col_main_bg2") or get("col_main_bg") or 0x333333FF
    local light = luma(panel) > 0.5
    local ink = light and BLACK or WHITE
    local white = luma(panel) > 0.85
    if luma(panel) > 0.93 then panel = mix(panel, BLACK, 0.07) end
    local p = { light = light, panel = panel, base = mix(panel, ink, 0.04), raised = mix(panel, ink, light and 0.05 or 0.09) }
    p.text = get("col_main_text2") or get("col_main_text") or ink
    if math.abs(luma(p.text) - luma(panel)) < 0.56 then p.text = mix(panel, ink, 0.86) end
    p.soft = mix(p.text, panel, 0.22)
    p.glass = get("genlist_bg")
    local step = p.glass and (luma(p.glass) - luma(panel)) * (light and 1 or -1) or -1
    if white then p.glass = mix(panel, BLACK, 0.09)
    elseif step < 0.015 or step > 0.25 then p.glass = mix(panel, light and WHITE or BLACK, light and 0.5 or 0.28) end
    for _, name in ipairs({ "genlist_selbg", "docker_selface", "col_seltrack", "col_tl_bgsel", "marker", "region", "playcursor_color" }) do
        local c = get(name)
        if c then
            local cr, cg, cb = (c >> 24) & 255, (c >> 16) & 255, (c >> 8) & 255
            if math.max(cr, cg, cb) - math.min(cr, cg, cb) > 50 and math.abs(luma(c) - luma(panel)) > 0.12 then p.accent = c break end
        end
    end
    p.accent = p.accent or STUDIO.accent
    if math.abs(luma(p.accent) - luma(panel)) < 0.25 then p.accent = mix(p.accent, ink, 0.25) end
    return p
end

local colours, colours_at, colours_key
function _G.PatchbayColours()
    if _G.config.patchbay_colours ~= "theme" then colours_at = nil return STUDIO end
    local now = r.time_precise()
    if colours_at and now - colours_at < 0.5 then return colours end      -- the theme is looked at twice a second
    colours_at = now
    local loaded = (r.GetLastColorThemeFile() or ""):match("([^/\\]*)$"):gsub("%.%w+$", ""):lower()
    local p = PublishedPalette(loaded) or ReaperPalette()
    local soft = p.soft or mix(p.text, p.panel, 0.35)
    local key = table.concat({ p.panel, p.base, p.raised, p.glass, p.text, soft, p.accent, tostring(p.light) }, ",")
    if colours and key == colours_key then return colours end
    colours_key = key
    local ink = p.light and BLACK or WHITE
    local card = p.light and mix(p.panel, WHITE, 0.45) or p.base
    colours = { win = p.panel, card = card, field = p.raised, on = mix(p.raised, ink, 0.08), border = mix(p.raised, ink, p.light and 0.14 or 0.09), well = p.glass,
        text = p.text, dim = soft, faint = mix(soft, card, 0.35), accent = p.accent, light = p.light }
    return colours
end

local function ColourMenu(ctx)
    r.ImGui_TextDisabled(ctx, "Colours")
    for _, c in ipairs({ { "studio", "Studio" }, { "theme", "Follow REAPER theme" } }) do
        if r.ImGui_Selectable(ctx, c[2], _G.config.patchbay_colours == c[1]) then
            _G.config.patchbay_colours = c[1]
            _G.SaveConfig()
        end
    end
end

-- The end of the bar: the colours and the close button
_G.patchbay_bar_end_w = 58
function _G.PatchbayBarEnd(ctx, w)
    local K = PatchbayLook()
    local h = r.ImGui_GetFrameHeight(ctx)
    local dl = r.ImGui_GetWindowDrawList(ctx)
    local function key(id, tip)
        r.ImGui_SameLine(ctx, 0, 4)
        local hit = r.ImGui_InvisibleButton(ctx, id, 24, h)
        local x, y = r.ImGui_GetItemRectMin(ctx)
        local over = r.ImGui_IsItemHovered(ctx)
        if over then
            r.ImGui_DrawList_AddRectFilled(dl, x, y, x + 24, y + h, K.HOV, 4)
            r.ImGui_SetTooltip(ctx, tip)
        end
        return hit, x + 12, y + h * 0.5, over and K.TXT or K.DIM
    end
    local hit, x, y, col = key("##settings_dot", "Colours")
    for i = -1, 1 do r.ImGui_DrawList_AddCircleFilled(dl, x + i * 5, y, 1.7, col) end
    if hit then r.ImGui_OpenPopup(ctx, "PatchbayColours") end
    if r.ImGui_BeginPopup(ctx, "PatchbayColours") then
        ColourMenu(ctx)
        r.ImGui_EndPopup(ctx)
    end
    hit, x, y, col = key("##close_dot", "Close")
    r.ImGui_DrawList_AddLine(dl, x - 4.5, y - 4.5, x + 4.5, y + 4.5, col, 1.5)
    r.ImGui_DrawList_AddLine(dl, x - 4.5, y + 4.5, x + 4.5, y - 4.5, col, 1.5)
    if hit then _G.__tk_patchbay_standalone_close = true end
end

-- Window state
local window_x, window_y = 100, 100
local window_w, window_h = 1200, 700
local is_open = true
local ctx = _G.ctx
local MIN_WINDOW_W = 600
local MIN_WINDOW_H = 400
local frame_count = 0

-- Main loop
function Loop()
    if not is_open then
        return false
    end
    
    -- Update track selection
    _G.TRACK = r.GetSelectedTrack(0, 0)
    
    PatchbayOnScreen("alone")
    if PatchbayTakeJump("alone") then r.ImGui_SetNextWindowFocus(ctx) end

    PatchbayLookPush(ctx)
    
    -- Draw window
    r.ImGui_SetNextWindowPos(ctx, window_x, window_y, r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSize(ctx, window_w, window_h, r.ImGui_Cond_FirstUseEver())
    
    -- Set minimum window size constraints
    if r.ImGui_SetNextWindowSizeConstraints then
        r.ImGui_SetNextWindowSizeConstraints(ctx, MIN_WINDOW_W, MIN_WINDOW_H, 10000, 10000)
    end
    
    local window_flags = r.ImGui_WindowFlags_NoTitleBar()
    local window_open, is_open_new = r.ImGui_Begin(ctx, "##TK_Patchbay_Viewer", is_open, window_flags)
    if window_open then
        if not r.ImGui_IsAnyItemActive(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
            is_open_new = false
            _G.SaveConfig()
        end

        if ShowRoutingPatchbay then
            ShowRoutingPatchbay()
        else
            r.ImGui_TextWrapped(ctx, "ERROR: ShowRoutingPatchbay not found. Module may not have loaded correctly.")
        end

        if _G.__tk_patchbay_standalone_close then
            is_open_new = false
            _G.__tk_patchbay_standalone_close = nil
            _G.SaveConfig()
        end

        r.ImGui_End(ctx)
    end

    is_open = is_open_new

    frame_count = frame_count + 1
    if frame_count % 30 == 0 then
        _G.SaveConfig()
    end

    PatchbayLookPop(ctx)

    if is_open then
        r.defer(Loop)
    end
end

-- Start the loop
r.defer(Loop)
