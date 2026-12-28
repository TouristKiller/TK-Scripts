-- @description TK Patchbay Viewer (Standalone)
-- @author TouristKiller
-- @version 1.4.0
-- @changelog:
--   v1.4.0:
--       + New look for the Patchbay: calmer nodes and cables, the same style as TK Grid, and text that stays readable when you zoom out.
--       + Changed: the six colour themes are replaced by two choices: Studio, and Follow REAPER theme.
--       + Patchbay and TK Grid work together. The Patchbay button in TK Grid shows that Grid in the FX chain of its track, and Open in Grid in the Patchbay goes back.
--       + Patchbay inside TK Grid: TK Grid now has the tabs Project, Chain and Grid. This needs the TK Theme Bit version that came out together with this one.
--       + Patchbay: faster in large projects with many sends.
--       + Fixed: REAPER could crash when the Patchbay was a hidden tab in a docker and showed FX screenshots.
--   v1.3.6:
--       + Fixed: docking or undocking the Cable shop and View options windows could stop the script with "ImGui_End: Calling End() too many times!".
--       + Fixed: the Patchbay could stop with an ImGui_EndChild error when the window was very small.
--   v1.3.5:
--       + Patchbay: plugin nodes also find the screenshots in the new shared folder, TK Scripts/Shared.
--       + Patchbay: right-click Shots for Make screenshots..., which opens TK Screenshot Maker, a new package in ReaPack.
--   v1.3.4:
--       + Patchbay: plugin nodes find TK FX Browser's screenshots the way the browser itself does. It looks in TK FX Browser's CustomImages folder first, then in its Screenshots folder. Case, punctuation, the plugin type and the maker in brackets no longer matter, so an AU plugin on macOS finds the screenshot of its VST3 version. A renamed FX still finds its screenshot, and a screenshot taken while the Patchbay is open shows up within ten seconds instead of only after a restart. Reported by Alain.
--   v1.3.3:
--       + FX node view: Replace FX... in a plugin's right-click menu swaps it for another plugin, picked through the same search and browse menus as Add FX. The new plugin takes over the old one's place: in series or in parallel, the pin routing for the pins both plugins have (so a sidechain stays wired), and a node position you set by hand. It is one undo step, and it is not offered on a container, where it would throw away everything inside. Requested by AndreiMir.
--       + FX node view: Copy FX in the right-click menu, then Paste after this or Replace with copied on another plugin. The copy keeps all its settings and can be pasted on another track too. While something is copied, every Add FX popup (the + and = buttons, and a right-click on the empty canvas) offers it at the top, so it can also go in series, in parallel or at the end of the chain. Requested by AndreiMir.
--   v1.3.2:
--       + FX node view: buttons to add FX. Hover a node: the + beside it adds an FX in series (after the whole group when it sits among parallel lanes) and the = below it adds a parallel lane. The first node of a chain, also inside a container, gets a + in front of it, so an FX or instrument can go before the first one; an empty chain shows a + on its cable. The buttons stay while the mouse travels out to them, also over a container's body.
--       + FX node view: to make a dragged FX run in parallel you now drop it on the = mark below a node, instead of onto the node itself, which was hard to guess. Dropping on a node's body now simply places the FX there.
--       + FX node view: the add buttons and the marks shown while dragging share one look: amber + for series and = for parallel, highlighted under the cursor, in a deeper amber on a light theme.
--   v1.3.1:
--       + FX node view: the toolbar's zoom buttons (-, +, 1:1 and Fit) and the zoom percentage now work inside the FX node view; until now they only moved the track graph hidden behind it. Fit measures what is really there, nodes you moved and the IN/OUT boxes included.
--       + FX node view: the node width slider now sizes the FX nodes too, so long plugin names fit; with Shots on, a wider node also gets a bigger screenshot. At the default width nothing changes.
--       + FX node view: Lock: Layout now holds the FX view in place as well: nodes and the IN/OUT boxes cannot be moved and Auto layout is hidden. Reordering the chain still works, as that is an FX action and only Lock: All stops it.
--       + FX node view: the assignable Fit view and Center view actions act on the FX node view while it is open.
--       + FX node view: a wet/dry knob sits next to the bypass dot. Drag it up or down or scroll over it (hold Shift for fine steps) and double-click it for 100% wet; the tooltip shows the dry/wet balance, and one whole turn is one undo step. It is hidden below 60% zoom and on plugins without a wet control.
--       + FX node view: with Flow on, markers run along the chain's cables while the track has signal and stand still when it is silent, so you can see at a glance whether audio is going through. REAPER only meters the track as a whole, so they show that signal is there, not where in the chain it stops.
--   v1.3.0:
--       + FX node view: double-click a track node (or use the FX icon on the node, or click the FX schema panel) to dive into that track and see its FX chain as nodes and cables instead of a strip, nested containers and parallel lanes included.
--       + FX node view: reorder by dragging - drop on a cable to place an FX in series, on a node to run it in parallel, or into a container. Parallel lanes can be reordered in both directions.
--       + FX node view: add FX after any node or inside a container, through a search box and browse menus for All plugins, Category, Developer, Folders and your own TK FX BROWSER custom folders.
--       + FX node view: bypass, offline, wet, rename, delete and open the FX window from the node or its right-click menu; wrap a plugin in a new container or unpack a container. Containers fold shut per container, and the choice is remembered.
--       + FX node view: nodes can be placed freely and keep their position per project. Prevent overlap keeps them from landing on top of each other, and TK FX BROWSER screenshots can optionally be shown in the node bodies.
--       + FX node view: Follow switches the view to whichever track you select in REAPER, so it can stay open while you work.
--       + FX node view: Routing shows the real pin wiring with one colour per channel, so a compressor's detector on channels 3/4, an output sent somewhere unusual or a crossed pair is visible without opening the pin connector. The plain stereo path is only drawn when Routing is on, so it does not bury the routing worth seeing.
--       + FX node view: pin-level patching. Drag from an output pin, or from a track channel on the IN box, to an input pin to wire it - feeding a sidechain is one drag. Right-click a pin to disconnect it; Reset pin routing puts a plugin back to its defaults. A connection that REAPER would wire differently from how it is drawn - across a container wall, backwards in the chain, between parallel lanes, from a bypassed plugin, or past a plugin that overwrites the channel on the way - is refused with an explanation instead of silently wiring something else.
--       + FX node view: the drawn routing follows REAPER's own signal flow, checked by measurement on REAPER 7.75: bypassed and offline plugins pass their input through, a container's output pins carry its internal channels, parallel lanes sum only what each lane writes, and plugins with more than 12 pins or tracks with more than 16 channels are followed in full (the extra pins collapse onto the last drawn pin, marked +N).
--       + FX node view: instruments get a dashed MIDI cable from the track, so a synth without audio inputs no longer looks as if it plays on its own.
--       + FX node view: every pin change - connect, disconnect, Reset pin routing - is its own undo step. REAPER does not register a pin change as an edit by itself, so without help Undo skipped it and took back the step before.
--       + Ctrl+Z undoes and Ctrl+Shift+Z / Ctrl+Y redo while the Patchbay window has focus; until now only the arrow buttons did, because the keys went to the script instead of REAPER.
--       + The track graph is no longer drawn underneath the FX node view, and a right-click inside the view no longer also opens the track graph's menus behind it.
--       + Notes panel: reads the shared TK Notes / Workbench note store first, so a note edited in either app shows up.
--       + Fixed: the notes panel's settings (shown/hidden, source, size and position) and several other Patchbay preferences were forgotten after restarting the standalone, because its settings table did not declare them.
--   v1.2.1:
--       + Added a Track notes panel (View > Show notes) that shows read-only track notes from TK Notes or Workbench directly inside the canvas.
--       + The notes panel can be dragged anywhere in the canvas, resized via the bottom-right grip, and switched between TK Notes and Workbench sources.
--   v1.2.0:
--       + Added Patchbay node Groups: create named groups from selected nodes and recall only that group of nodes via the Groups toolbar.
--       + Added node right-click Add to group and Remove from group submenus, working on the full selection or the single node.
--       + Added a zoomed-out node state stripe showing mute, record-arm, solo, and frozen states with fixed colored segments.
--       + Groups are stored per project and emptied groups are removed automatically.
--   v1.1.9:
--       + Changed Patchbay track creation shortcut from Ctrl+N to Ctrl+T for consistency with REAPER's default Add Track shortcut.
--       + Improved Patchbay copy/paste so pasted track nodes can spawn at the cursor position from Patchbay paste actions.
--       + Added Patchbay View > Focus selected subtree to show selected folder or bus nodes with descendants without the parent tree.
--       + Improved Patchbay placement for tracks created from the TCP so new nodes stack vertically under the MASTER node.
--       + Added Patchbay record-arm indicators and direct arm/unarm controls on track nodes.
--       + Added multi-select support for Patchbay mute, solo, and record-arm node toggles.
--       + Added Patchbay frozen-track indicators and direct freeze/unfreeze node controls with multi-select support.
--       + Improved Patchbay pin right-click connection overviews with source/target route labels.
--       + Added track numbers to Patchbay send/settings popup headers.
--       + Added colored route-state badges for send mode, mute, phase, mono, and route type in Patchbay pin connection overviews.
--       + Added shared assignable Patchbay Action List trigger scripts for view, layout, focus, Cable Shop, and Route Audit commands.
--   v1.1.8:
--       + Added Patchbay pin right-click route context for send/receive settings and master-send disconnects.
--       + Added Layout > Snap to grid and Layout > Prevent overlap options for node positioning.
--       + Improved new-node and dragged-node placement to avoid accidentally hiding tracks behind overlapping nodes.
--       + Added Ctrl+N track creation at the mouse position with visible placement for newly added Patchbay nodes.
--       + Added View > Focus selected tree to show the complete folder tree around selected tracks with routing neighbors.
--       + Added zoomed-out Patchbay node name tooltips.
--       + Added OR/AND Patchbay track filtering with comma and plus separators.
--       + Added View > Mirror view to TCP with session restore of original TCP visibility.
--   v1.1.7:
--       + Added Patchbay master-route handling in bulk routing and node context actions.
--       + Added node context Connect to actions for tracks and MASTER.
--       + Improved folder editing so parent folders can be assigned as children while preserving folder blocks.
--       + Fixed Folder Tree refresh after folder hierarchy changes and folder-link removal.
--   v1.1.6:
--       + Added Patchbay hover-info for connection pins and folder links.
--       + Added inherited folder mute/solo indicators, cable dimming and folder-link tinting.
--       + Added send Channel I/O controls for audio source/destination and MIDI channel routing.
--       + Added Layout > Folder Tree to show folder hierarchies with loose tracks stacked below.
--   v1.1.5:
--       + Added a read-only FX-chain schema popover per node, with compact container/nested-container visualization.
--       + Added Paranormal FX launch integration from the FX-chain schema popover without duplicating Paranormal editing features.
--       + Added node-level pin, FX-chain schema, mute and solo controls, with pin/schema aligned left and mute/solo aligned right.
--       + Reworked node folder visuals: removed folder-name text badges, added wider colored sidebars with F/C role markers, and moved routing in/out counts under the node title.
--       + Added subtle milkglass transparency to the FX-chain schema panel with separate light/dark theme tuning.
--       + Improved zoom behavior so node in/out counts remain visible longer.
--       + Synced Patchbay multi-select state to REAPER/TCP selection for ctrl-click and rubberband selection.
--       + Added Del-key removal for multi-selected Patchbay nodes via the existing confirmation popup.
--       + Added Alt+left-click removal for folder-structure links to extract child tracks from parent folders.
--   v1.1.3:
--       + Added Rename Track to the node context menu.
--       + Added Alt+left-click cable deletion for sends and master-send cables.
--       + Added multi-select drag routing for selected sources and selected targets.
--   v1.1.1:
--       + Added View > Hide child master flow to visually reduce folder child master cable clutter.
--       + Added View > View options help window with English explanations for Patchbay view modes.
--   v1.1.0:
--       + Added Patchbay track template insertion with default/custom template folders, recursive subfolder scan, browse and refresh actions.
--       + Added Patchbay folder parent-child assignment via dedicated bottom pins and context menu actions, including existing folder append and simple nested folder support.
--       + Added Patchbay Remove from parent action for extracting folder children while preserving simple folder-depth balance.
--       + Added Patchbay audio, sidechain and MIDI send identification with badges, filters and type presets.
--       + Added Patchbay Cable shop for mode colors, folder connections, sidechain/MIDI overlays, stripes, user presets, thickness and visibility.
--       + Added distinct folder relationship visuals, split child/folder node coloring and a View > Folder links toggle.
--       + Added Explicit view master-flow option and Only isolated view for tracks without routing or main send.
--   v1.0.0:
--       + Initial public release - fully-featured standalone Patchbay viewer
--       + Core Features:
--         • Advanced route auditing with conflict detection, duplicate route highlighting, and visual cable marking (red/orange for issues)
--         • Bulk route editor: apply routing settings (destination, mode, volume, pan, mute, phase, mono) to multiple selected tracks simultaneously
--         • Lock modes: "Layout locked" (freeze patchbay layout/zoom), "All locked" (lock layout + routing changes)
--         • Fit zoom: auto-fit patchbay to viewport
--         • Multi-select Focus: improved filtering for routing focus on multiple selected tracks
--       + Patchbay Visualization & Workflow:
--         • Node pin/collapse workflow with persistent node state
--         • Folder-aware visuals: folder badges, parent/child collapsed indicators (F/C), folder-color tinting
--         • Project snapshots and layout presets for quick workspace recall
--         • Master-route clearer coloring and group context routing actions
--         • Align Grid for organized node positioning
--       + Themes & Persistence:
--         • Six built-in themes: Gray, Light, Dark, Ocean, Forest, Sand
--         • Persistent config storage to patchbay_standalone_config.json
--         • Automatic settings load on startup, save on window close
--       + UI Refinements:
--         • Compact bulk actions with unified context menus
--         • Improved focus behavior and filter naming clarity
--         • Standalone window independent of TK FX BROWSER

local r = reaper

-- Get script path
local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")

-- This is only the window around the Patchbay, with its own settings and colours. The Patchbay
-- itself is the same code as in TK FX BROWSER, installed with this package under its own name.
local patchbay_path = script_path .. "TKFXBPatchbay_Standalone.lua"
if not r.file_exists(patchbay_path) then patchbay_path = script_path .. "TKFXBPatchbay.lua" end
if not r.file_exists(patchbay_path) then
    r.ShowMessageBox(
        "Cannot find TKFXBPatchbay_Standalone.lua in:\n" .. patchbay_path .. "\n\n" ..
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
