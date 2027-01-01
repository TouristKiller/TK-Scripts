-- @description TK_ReaDecorator
-- @author TouristKiller
-- @version 3.2.0
-- @changelog
--[[
v3.2.0:
+ Added: Labels, card "Item lanes": "Lane names" shows the name of each fixed item lane in the arrange, on the lane itself. Off until you turn it on
+ Added: "Only named lanes" skips the lanes that still have the name REAPER gave them (1, 2, 3 or C1, C2)
+ Added: position (left, center, right) and size of the lane names. Font, color and background follow the track labels
+ With one lane shown you see the name of the lane that plays
+ Changed: the action TK_ReaDecorator_Labels hides the lane names too
+ Give a lane its name with REAPER's own action "Track lanes: Rename lane under mouse"
v3.1.1:
+ Fixed: docking or undocking the Settings window could stop the script with "ImGui_End: Calling End() too many times!".
v3.1.0:
+ Added: Icons, card "Track notes": an icon next to the name of tracks that have a note. It sees the notes of TK Notes, TK Workbench and TK Theme Bit, and REAPER's own track notes. Size and color can be set
+ Added: Icons, card "Track notes": "Note text" shows the start of the note on the track itself, below the name (up to 20 lines, as many as fit in the track) or beside it. With its own length, text size and color
+ Added: "Without name", for the notes and for the freeze icon: shows them also on tracks whose name is hidden
+ Changed: the action TK_ReaDecorator_Labels hides the note icon and the note text too
+ Note icon and note text are off until you turn them on

v3.0.0:
+ New name: TK Trackname in Arrange is now ReaDecorator. Your settings and presets stay. After the update a window shows what is new and which action replaces which
+ Changed: the actions have new names. Give your toolbar buttons, shortcuts and startup action the new ones: TK_ReaDecorator, and _Settings, _Overlay, _Labels, _Dark_Parent, _Parent_Names, _Child_Names and _Normal_Names
+ Changed: the buttons of these actions light up, and an action starts ReaDecorator when it is not running
+ Removed: the three combined toggles (Parent + Child, Child + Normal, Parent + Normal). A custom action with two of the Names actions does the same
+ Added: Grid & BG: the overlay grid can be drawn only on items or only on selected items, with "Measures only" and measure and beat numbers. Replaces the script TK_Item gridlines. New action: TK_ReaDecorator_Grid
+ Added: Grid & BG: color presets for the arrange background and grid, with an A/B switch, and you can make an action of a preset. TK Workbench 1.0.25 (Arrange BG) uses the same list. Your presets from TK Arrange Background Presets are taken over
+ Added: Time Selection: ReaDecorator sets the colors of the time selection and loop itself. Replaces the script TK_time selection loop color and takes over its colors. New action: TK_ReaDecorator_Time_Selection
+ Added: Item buttons: choose which buttons REAPER draws on media items. Replaces the script TK_Hide Item Buttons. New action: TK_ReaDecorator_Item_Buttons
+ Added: Help and report: makes a report you can paste in the forum, and shows measurements over the arrange. Replaces the two Debug scripts
+ Changed: ReaDecorator only puts back colors it set itself. Colors set by another script now stay when you stop ReaDecorator, switch projects or add a track
+ Every new part is off until you turn it on

v2.5.3:
+ Added: Icons: "Keep proportions" draws the track icons in their own shape instead of square. Size is then the height, and the width follows the picture. Off by default
+ Added: Icons: with "Keep proportions" on, the icon browser shows the pictures in their own shape too

v2.5.2:
+ Improved: Items: in projects with a lot of items the item markings and names appear much sooner, and the script does far less reading. It now looks at position and length first, and at the rest only for the items in view. Idea by OLSHALOM
+ Improved: Grid & BG: the overlay grid with "Avoid items" is much lighter, and the short hitch after every edit in big projects is mostly gone
+ Fixed: Items: with a lot of items in view, the lower tracks could stay without item markings
+ Fixed: Grid & BG: with "Avoid items", the overlay grid also left out the items hidden under a pinned master or pinned tracks, so their outline showed there

v2.5.1:
+ Fixed: Items: the name background could end up inside the item, under REAPER's own label, so the name was there twice. It happened after changing the track height or the place of the labels, when the track had more items outside the view. Reported by Rutgerus
+ Fixed: Items: with free item positioning, the name background now also finds its place when only a lower item is in view
+ Improved: Envelopes: point values are up to ten times faster on lanes with a lot of points. On very crowded lanes another point can get the value label
+ Improved: Grid & BG: the overlay grid with "Avoid items" is about three times faster in projects with a lot of items

v2.5.0:
+ Added: Grid & BG: "Above track colors" draws the overlay grid over the track colors instead of under them, so it stays visible at high color opacity. Off by default. Suggested by OLSHALOM
+ Added: Labels: "Bold" draws the labels in the bold version of the font. Idea and first patch by OLSHALOM
+ Changed: Envelopes: the two switches for the text color of automation items are now one; the second one never did anything
+ Changed: the gap below the master and the divider below pinned tracks are measured instead of assumed to be 8 px, so the colors now line up with what REAPER draws. Idea by OLSHALOM
+ Fixed: the "Complementary" text color was not the complement of the track color (a blue track got blue text). Found by OLSHALOM
+ Fixed: a locked freeze icon moved to another place over the track when the REAPER window was moved or the track panel was resized. Found by OLSHALOM
+ Fixed: presets you deleted came back at the next start when they were still in the old preset folder. Found by OLSHALOM
+ Fixed: on Linux with a display scale above 100%, labels and colors were drawn at the wrong height. Found and solved by OLSHALOM

v2.4.4:
+ Changed: the Settings action (TK_Trackname_Settings_Toggle) now starts the script when it is not running, and then opens Settings. Before, it did nothing at all in that case and did not say so. Reported by Klangfarben

v2.4.3:
+ Added: only one copy runs at a time. Starting the script while it is already running (a second copy, a startup action plus a toolbar button, or "New instance" in REAPER's dialog) now tells you which version and file are running, and the second copy stops. Two copies drew two overlays, and settings changed in one never reached the other. Reported by Klangfarben

v2.4.2:
+ Fixed: the master track's envelope lanes now show their envelope names and point values too, like every other track. Reported by Rutgerus

v2.4.1:
+ Fixed: Settings did not open while the overlay was hidden (O/X button or the Overlay Toggle action). The Settings window and the icon browser now open either way. Reported by Klangfarben
+ Fixed: a Settings window remembered on a screen that is no longer there (e.g. an unplugged second monitor) now opens over the arrange again

v2.4.0:
+ Added: Colors: "Track shade" card. Give the tracks you select a darker or lighter highlight than the others, without changing their track color, and optionally an opacity of their own (drawn solid in gradient mode, like Darker parent). The shade is kept in the track itself, so it goes along with the project and with track templates; presets and Reset leave it alone. A list shows every shaded track with its own Reset button. Requested by Klangfarben
+ Added: Item overlay: "Name color from" in Item names. The item name can now be drawn in a tint of the item's own color (lighter or darker with "Name tint"); items without a color of their own use the theme's item color. Requested by Rutgerus
+ Fixed: Item overlay: with fixed item lanes and comping on but no comp made yet, the name background landed inside the item instead of in the label room above it. Reported by Rutgerus
+ Unchanged: existing settings and presets look exactly as before

v2.3.2:
+ Fixed: Item overlay: the name background could still cover one of REAPER's item buttons. The buttons start further into the item than 2.3.1 assumed, and items REAPER resamples (a file at another sample rate than the project) get an extra properties button; both are taken into account now

v2.3.1:
+ Fixed: Item overlay: the name background hid REAPER's item buttons (lock, mute, FX, notes, volume knob ...). It now starts after them; "Keep item buttons" switches this off. Reported by Rugerus
+ Added: Item overlay: "Labels inside items" in Name background, a switch for REAPER's own label placement. With the labels inside the items, REAPER's buttons and name sit on the item's own color

v2.3.0:
+ Added: Item overlay: a solid background behind the item names (off by default), in the track color, the item color or a color of your choice, made darker or lighter with a tint (the item color is by default exactly that of the item), with its own opacity and as wide as the item or the name. It covers REAPER's own item label, also when labels are drawn above the items, and the name on it turns black or white by itself
+ Added: Item overlay: the border can go around the item only, or around the item and the label above it
+ Unchanged: existing settings and presets look exactly as before

v2.2.0:
+ Added: Item overlay (new ITEMS page in the Settings window, off by default). Marks the selected media items, or every item that passes the filters you set, with a color of your choice or the item's own color, an optional border with its own color, opacity and width, and the item name
+ Filters: length, item name, track name, muted or soloed, MIDI (number of notes, velocity) and audio (sample rate, bit depth, channels, item volume, fades). They can be combined (all or any) and reversed
+ Built to stay light in large projects: only items in view are read, filters run again only after a change, and nothing is done when the page is switched off
+ Improved (Windows): drag & drop from Windows Explorer and other programs now falls straight through the overlay onto the arrange, so there is no need to hide the overlay first. ReaImGui 0.10.0.3 and newer does this by itself; the script now also does it on older versions
+ Fixed: the Bar, Beat and Grid color swatches of the overlay grid showed the wrong color (blue instead of black, for example); the grid itself was always drawn in the right color
+ Unchanged: existing settings and presets look exactly as before

v2.1.0:
+ Changed: new Settings window, in the style of TK Transport. Pages are listed on the left in groups (Track names, Colors, Tracks, Extra) and every page is laid out as cards with the name of each setting on the left, so settings are easier to find and read
+ Added: search field at the top (Ctrl+F) that searches every setting on every page; matches show under their page in the list, and clicking one opens the page and lights the setting up
+ Added: a dot after every setting that differs from its default; click the dot to set just that setting back. "Reset page" (click twice) resets only the page you are on; "Reset all" works as before
+ Added: the Settings window can be resized and remembers its size. Its colours can be chosen in the window menu, and it follows the TK Theme colours when a TK Theme is loaded
+ Presets (load, save, delete with right-click), Reset all and the switch for the floating O / S buttons sit in the footer of the window
+ Unchanged: every setting, preset file and default works exactly as before; nothing has to be set up again
+ Fixed: clicking Save in the preset popup without typing a name gave a script error
+ Fixed: icons on the Icons page could stay grey squares until you switched the icon scale
+ Fixed: small drawing errors in the old Settings window (an item width left set on the Colors page, a list closed that was never opened)

v2.0.3:
+ Fixed: envelope lanes lost their color when their track's own row was scrolled out of view; the visible-track check now counts the envelope lanes as part of the track
+ Fixed: envelope lanes below a track that is hidden behind pinned tracks lost their color too; only the hidden track row is skipped now, the envelopes below it are still colored

v2.0.2:
+ Added: label font can now be any font installed on your system, e.g. to match your theme. Tick "System Fonts" at the top of the font list to browse and search all installed fonts; the choice is stored by name, so it is kept in presets
+ System font scan covers fonts installed for all users and fonts installed for your account only (Windows), plus macOS and Linux; use "Rescan" after installing a new font
+ The built-in font list and existing presets are unchanged

v2.0.1:
+ Changed: presets are now stored in REAPER/Data/TK_Trackname_Presets, the same folder the native Arrange overlay extension uses, so script and extension share one set of presets (works for regular and portable installs)
+ Existing presets are copied to the new folder automatically when the script starts; nothing is overwritten and the old folder is left in place
+ Note: if you use the native extension, run this script once after updating so your existing presets show up in the extension

v2.0.0:
+ Added Activity Glow (new Activity tab): each visible track lights up with its post-fader level, so in a large session you can see at a glance which tracks are sounding. Choose a level bar at the lane edge, a pulsing track color, or both, with adjustable floor, release and bar width
+ Activity Glow: optional clip flash turns the glow red for a moment when a track goes over 0 dBFS

v1.9.9:
+ Added individual color controls for the record-arm, solo, and mute status dots

v1.9.8:
+ Added optional master-gap fill with adjustable track-background matching for a seamless appearance at every master color intensity

v1.9.7:
+ Fixed: a visible but unpinned master track could incorrectly clip the top of the first track's color overlay; master pinning now uses REAPER's B_TCPPIN state

v1.9.6:
+ Fixed: the 8 px divider below pinned master/tracks could inherit the next track's overlay at certain track heights; pinned tracks are now detected through REAPER's B_TCPPIN state

v1.9.5:
+ Added a Labels setting to show or hide the record-arm, solo, and mute status dots

v1.9.4:
+ Fixed: in very large templates (1000+ tracks) some tracks consistently showed no label/color while scrolling; the visible-range detection no longer relies on a binary search over I_TCPY (which broke on hidden/zero-height tracks) but uses a robust linear scan

v1.9.3:
+ Fixed: volume envelope value labels drifted away from their points on taller lanes (positioning now uses the fader-scaled domain so labels stay glued to the points)

v1.9.2:
+ Fixed: on macOS/Retina track names and envelope values disappeared for tracks below the middle of the arrange (visible range is now derived from the overlay geometry instead of the unreliable client-rect height)

v1.9.1:
+ Added per-tracktype toggles: Parent, Child, Normal (independent, combinable)
+ Added combo toggles: Parent/Child, Child/Normal, Parent/Normal
+ Toggles work independently from settings checkboxes and from the Labels Toggle

v1.8.9:
+ Labels Toggle: Excluded overlay grid from toggle

v1.8.8:
+ Added TK_Trackname_Labels_Toggle.lua - toggle all labels/text/icons/borders on/off while keeping track colors
+ Added hide_all_labels setting for clean edit mode
+ Fixed info line overlapping with track icon on same side
+ Arm/Solo/Mute indicator dots now respect text_opacity

v1.8.7:
+ Freeze Icon: Added optional free positioning mode
+ Freeze Icon: Can now be dragged freely over the entire track including TCP area
+ Freeze Icon: Lock/Unlock button to fix position after dragging
+ Freeze Icon: Reset button to return to default position

v1.8.5:
+ Added Freeze Icon feature - displays freeze icon on frozen tracks
+ Setting to enable/disable freeze icon in Icons tab
+ Freeze icon correctly positions next to parent label and info line

v1.8.3:
+ Fixed tcp icon sync

v1.8.2:
+ Fixed standalone toggle script not working for turning overlay OFF
+ Overlay now properly clears when toggled off via external script

v1.8.1:
+ Added TK_Trackname_Overlay_Toggle.lua script for toolbar/shortcut integration
+ Fixed icon grid column calculation for better fitting in window
+ Fixed nil error for track_icons_subfolders on first run

v1.8.0:
+ Icons tab: Added REAPER Track Icons folder as browse source with subfolder dropdown
+ Icons tab: Added "Use TCP Icons" option - TCP icons take priority and sync to overlay
+ Icons tab: Added "Sync TCP" button to synchronize overlay icons with TCP icons
+ Icons tab: Renamed browse modes to "Toolbar", "Track Icons", "Custom"
+ Fixed icon browser image caching to prevent excessive resource creation
+ Fixed icon grid last column going off-screen
+ Added Overlay Toggle button (O/X) next to Settings button for quick hide/show
+ Overlay can now be quickly disabled for external drag & drop operations

v1.7.2:
+ New Time Selection tab with integration for TK_time selection loop color script
+ Overlay Grid: Added Adaptive grid division mode (zooms with arrange view)
+ Overlay Grid: Added "Avoid Items" option to hide grid lines behind items
+ Overlay Grid: Added 1/16 and 1/32 subdivisions
+ Performance optimizations for Settings window
+ Track Visibility list uses cached ListClipper for virtual scrolling

v1.7.1:
+ Added audio, MIDI, bus, folder track type filters to Icons tab

v1.7.0:
+ Icons tab: New built-in folder browser (replaces native OS dialog)
+ Icons tab: Quick access buttons for Pictures, Downloads, Documents folders
+ Icons tab: Drive selection buttons for Windows
+ Folder browser always opens on top (fixes z-order issues)

v1.6.0:
+ Track Visibility tab: Replaced dropdown with individual checkboxes (Label, Color, Border)
+ Track Visibility tab: Added "Toplevel" preset mode (hides toplevel and closed folder tracks)
+ Track Visibility tab: Added "Reverse" checkbox to invert exclusion logic
+ Track Visibility tab: Dark Parent is now hidden for all excluded tracks
+ Track Visibility tab: Improved 5-column UI layout
+ Track Visibility tab: Track list shows colored backgrounds and folder icons

v1.5.0:
+ Settings window reorganized with 4-column layout
+ Labels tab: Added Label Border with thickness/opacity settings
+ Labels tab: Added Label Height padding control
+ Labels tab: Moved Label BG and Label Border sections together
+ Icons tab: Embedded icon browser directly in tab (no popup)
+ Icons tab: Reorganized layout with 4-column grid
+ Track Visibility tab: Added "Exclude by name" filter with Hide/Show buttons
+ Track Visibility tab: Added "Hide in TCP" toggle to sync with REAPER TCP/MCP visibility
+ Track Visibility tab: Added visible track counter (X/Y)
+ Track Visibility tab: Track colors now respect Inherit/Deep Inherit settings
+ Swapped Grid & BG tab with Icons tab (Grid & BG is now tab 3, Icons is tab 4)
+ Tab styling: Inactive tabs are gray, active tab is red
+ Removed Autosave toggle and Save button (autosave always on)
+ Fixed inherit parent label positioning for all alignment modes (center/left/right)
+ Fixed icon and inherit parent label overlap issues
+ Track labels now stay vertically aligned regardless of icons or parent labels
+ Window height increased to accommodate new controls

v1.3.0:
+ Binary search optimization for visible tracks (significant performance improvement for large projects)
+ Improved pinned tracks detection stability
+ Fixed pinned tracks overlay issues with master track
]]--

local function GetScriptVersion()
    local file = io.open(debug.getinfo(1,'S').source:match[[^@?(.*)$]], "r")
    if file then
        for line in file:lines() do
            local version = line:match("^%-%- @version%s+(.+)$")
            if version then
                file:close()
                return version
            end
        end
        file:close()
    end
    return "unknown"
end

local SCRIPT_VERSION = GetScriptVersion()

local r                  = reaper
-- OS detectie + Linux pass-through overlay (voorkomt click-capture op Linux window managers)
local OS                 = r.GetOS()
local IS_LINUX           = OS:lower():find("linux") ~= nil
local script_path        = debug.getinfo(1,'S').source:match[[^@?(.*[\/])[^\/]-$]]
-- Presets staan in REAPER/Data (zelfde map als de native Arrange overlay extensie gebruikt)
local preset_path        = r.GetResourcePath() .. "/Data/TK_Trackname_Presets/"
Shared                   = dofile(script_path .. "readecorator_shared.lua")
TimeSelection            = dofile(script_path .. "readecorator_time_selection.lua")
ItemButtons              = dofile(script_path .. "readecorator_item_buttons.lua")
ArrangePresets           = dofile(script_path .. "readecorator_arrange_presets.lua")
ArrangeColors            = dofile(script_path .. "readecorator_arrange_colors.lua")
Report                   = dofile(script_path .. "readecorator_report.lua")
Welcome                  = dofile(script_path .. "readecorator_welcome.lua")
LaneNames                = dofile(script_path .. "readecorator_lane_names.lua")

-- Presets from the old folder next to the script are copied once each (never overwriting, the
-- old folder stays). Which ones were handled is remembered, so a deleted preset stays deleted.
do
    local old_path = script_path .. "TK_Trackname_Presets/"
    local handled, changed = {}, false
    for name in r.GetExtState(Shared.section, "migrated_presets"):gmatch("[^|]+") do handled[name] = true end
    local idx = 0
    local filename = r.EnumerateFiles(old_path, idx)
    if filename then r.RecursiveCreateDirectory(preset_path, 0) end
    while filename do
        if filename:match('%.json$') and not handled[filename] then
            local existing = io.open(preset_path .. filename, 'rb')
            if existing then
                existing:close()
                handled[filename], changed = true, true
            else
                local src = io.open(old_path .. filename, 'rb')
                if src then
                    local content = src:read('*all')
                    src:close()
                    local dst = io.open(preset_path .. filename, 'wb')
                    if dst then
                        dst:write(content)
                        dst:close()
                        handled[filename], changed = true, true
                    end
                end
            end
        end
        idx = idx + 1
        filename = r.EnumerateFiles(old_path, idx)
    end
    if changed then
        local names = {}
        for name in pairs(handled) do names[#names + 1] = name end
        table.sort(names)
        r.SetExtState(Shared.section, "migrated_presets", table.concat(names, "|"), true)
    end
end

local freeze_icon_path   = script_path .. "FREEZE.png"
local freeze_icon_image  = nil
local json               = dofile(script_path .. "json.lua")
TrackNotes               = dofile(script_path .. "readecorator_notes.lua")
TrackNotes.init(json)
Shared.json              = json
local track_icon_browser = dofile(script_path .. "track_icon_browser.lua")
local track_icon_manager = dofile(script_path .. "track_icon_manager.lua")
local SettingsUI         = dofile(script_path .. "readecorator_settings_ui.lua")
local ItemOverlay        = dofile(script_path .. "readecorator_item_overlay.lua")
package.path             = r.ImGui_GetBuiltinPath() .. '/?.lua;' .. package.path
local im                 = require 'imgui' '0.9.3'
local ctx                = im.CreateContext('Track Names')


local script_active      = true
local settings_visible   = false
local last_update_time   = 0
local last_project       = nil
local last_track_count   = 0
local overlay_enabled    = false
local needs_font_update  = false
local ImGuiScale_saved   = nil
local screen_scale       = nil
local grid_divide_state  = 0
local overlay_hwnd = nil               -- Store overlay window handle
local zorder_handled_at_startup = false -- Only fix z-order once at startup

local color_cache        = {}
local activity_glow_state = {}  -- [track] = {level, clip_until}; bewust buiten color_cache (alpha is continu)
local cached_bg_color    = nil

local excluded_tracks    = {}
local exclude_filter     = ""
local tcp_synced         = false
local mcp_synced         = false
local settings_tab       = 1
local settings_tab_restore = nil
local track_visibility_clipper = nil

local folder_browser_open = false
local folder_browser_path = ""
local folder_browser_drives = {}
local folder_browser_quick_paths = {}
local overlay_btn_clicked = false

local freeze_icon_dragging = false
local freeze_icon_drag_start_x = 0
local freeze_icon_drag_start_y = 0
local freeze_icon_drag_offset_x = 0
local freeze_icon_drag_offset_y = 0

local function GetQuickPaths()
    local paths = {}
    if OS:match("Win") then
        local userprofile = os.getenv("USERPROFILE")
        if userprofile then
            local pictures = userprofile .. "\\Pictures"
            if r.EnumerateSubdirectories(pictures .. "\\", 0) or r.EnumerateFiles(pictures .. "\\", 0) then
                table.insert(paths, {name = "📷 Pictures", path = pictures})
            end
            local downloads = userprofile .. "\\Downloads"
            if r.EnumerateSubdirectories(downloads .. "\\", 0) or r.EnumerateFiles(downloads .. "\\", 0) then
                table.insert(paths, {name = "📥 Downloads", path = downloads})
            end
            local documents = userprofile .. "\\Documents"
            if r.EnumerateSubdirectories(documents .. "\\", 0) or r.EnumerateFiles(documents .. "\\", 0) then
                table.insert(paths, {name = "📄 Documents", path = documents})
            end
        end
    elseif OS:match("OSX") or OS:match("macOS") then
        local home = os.getenv("HOME")
        if home then
            table.insert(paths, {name = "📷 Pictures", path = home .. "/Pictures"})
            table.insert(paths, {name = "📥 Downloads", path = home .. "/Downloads"})
            table.insert(paths, {name = "📄 Documents", path = home .. "/Documents"})
        end
    else
        local home = os.getenv("HOME")
        if home then
            table.insert(paths, {name = "📷 Pictures", path = home .. "/Pictures"})
            table.insert(paths, {name = "📥 Downloads", path = home .. "/Downloads"})
            table.insert(paths, {name = "📄 Documents", path = home .. "/Documents"})
        end
    end
    return paths
end

local function GetDrives()
    local drives = {}
    if OS:match("Win") then
        for i = 65, 90 do
            local drive = string.char(i) .. ":"
            local test_path = drive .. "\\"
            local subdir = r.EnumerateSubdirectories(test_path, 0)
            local file = r.EnumerateFiles(test_path, 0)
            if subdir or file or r.file_exists(test_path .. "desktop.ini") then
                table.insert(drives, drive)
            end
        end
        if #drives == 0 then
            table.insert(drives, "C:")
            table.insert(drives, "D:")
        end
    else
        table.insert(drives, "/")
    end
    return drives
end

local function GetSubdirectories(path)
    local dirs = {}
    local idx = 0
    local subdir = r.EnumerateSubdirectories(path, idx)
    while subdir do
        if subdir ~= "." and subdir ~= ".." then
            table.insert(dirs, subdir)
        end
        idx = idx + 1
        subdir = r.EnumerateSubdirectories(path, idx)
    end
    table.sort(dirs, function(a, b) return a:lower() < b:lower() end)
    return dirs
end

local function DrawFolderBrowserPopup(ctx)
    local selected_folder = nil
    local popup_flags = r.ImGui_WindowFlags_AlwaysAutoResize()
    
    r.ImGui_SetNextWindowSize(ctx, 400, 500, r.ImGui_Cond_FirstUseEver())
    
    if r.ImGui_BeginPopupModal(ctx, "TK FOLDER BROWSER##FolderBrowser", nil, 0) then
        if #folder_browser_drives == 0 then
            folder_browser_drives = GetDrives()
        end
        if #folder_browser_quick_paths == 0 then
            folder_browser_quick_paths = GetQuickPaths()
        end
        
        r.ImGui_Text(ctx, "Current folder:")
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0x88AAFFFF)
        r.ImGui_TextWrapped(ctx, folder_browser_path ~= "" and folder_browser_path or "(none)")
        r.ImGui_PopStyleColor(ctx)
        
        r.ImGui_Separator(ctx)
        
        if #folder_browser_quick_paths > 0 then
            r.ImGui_Text(ctx, "Quick Access:")
            for _, qp in ipairs(folder_browser_quick_paths) do
                if r.ImGui_Button(ctx, qp.name) then
                    folder_browser_path = qp.path
                end
                r.ImGui_SameLine(ctx)
            end
            r.ImGui_Dummy(ctx, 0, 0)
            r.ImGui_Separator(ctx)
        end
        
        if OS:match("Win") then
            r.ImGui_Text(ctx, "Drives:")
            for _, drive in ipairs(folder_browser_drives) do
                if r.ImGui_Button(ctx, drive, 40) then
                    folder_browser_path = drive
                end
                r.ImGui_SameLine(ctx)
            end
            r.ImGui_Dummy(ctx, 0, 0)
            r.ImGui_Separator(ctx)
        end
        
        if folder_browser_path ~= "" then
            if r.ImGui_Button(ctx, "^ Parent Folder") then
                local parent = folder_browser_path:match("(.+)[/\\][^/\\]+$")
                if parent then
                    if OS:match("Win") and #parent == 2 then
                        folder_browser_path = parent
                    elseif parent ~= "" then
                        folder_browser_path = parent
                    end
                elseif OS:match("Win") then
                    if #folder_browser_path <= 3 then
                        folder_browser_path = ""
                    else
                        folder_browser_path = folder_browser_path:sub(1, 2)
                    end
                else
                    folder_browser_path = "/"
                end
            end
        end
        
        r.ImGui_Dummy(ctx, 0, 5)
        
        local _, avail_h = r.ImGui_GetContentRegionAvail(ctx)
        local list_height = avail_h - 45
        if list_height < 100 then list_height = 100 end
        
        if r.ImGui_BeginChild(ctx, "FolderList", 0, list_height, 1) then
            if folder_browser_path ~= "" then
                local path_with_sep = folder_browser_path
                if not path_with_sep:match("[/\\]$") then
                    path_with_sep = path_with_sep .. (OS:match("Win") and "\\" or "/")
                end
                
                local subdirs = GetSubdirectories(path_with_sep)
                
                for _, dir in ipairs(subdirs) do
                    local icon = "📁 "
                    if r.ImGui_Selectable(ctx, icon .. dir, false, r.ImGui_SelectableFlags_DontClosePopups()) then
                        local sep = OS:match("Win") and "\\" or "/"
                        if folder_browser_path:match("[/\\]$") then
                            folder_browser_path = folder_browser_path .. dir
                        else
                            folder_browser_path = folder_browser_path .. sep .. dir
                        end
                    end
                end
                
                if #subdirs == 0 then
                    r.ImGui_TextDisabled(ctx, "(no subfolders)")
                end
            else
                r.ImGui_TextDisabled(ctx, "Select a drive above")
            end
            r.ImGui_EndChild(ctx)
        end
        
        r.ImGui_Separator(ctx)
        
        local btn_width = 120
        local spacing = 10
        local total_width = btn_width * 2 + spacing
        local avail_width = r.ImGui_GetContentRegionAvail(ctx)
        r.ImGui_SetCursorPosX(ctx, (avail_width - total_width) / 2 + r.ImGui_GetCursorPosX(ctx))
        
        if folder_browser_path ~= "" then
            if r.ImGui_Button(ctx, "Select This Folder", btn_width) then
                selected_folder = folder_browser_path
                folder_browser_open = false
                r.ImGui_CloseCurrentPopup(ctx)
            end
        else
            r.ImGui_BeginDisabled(ctx)
            r.ImGui_Button(ctx, "Select This Folder", btn_width)
            r.ImGui_EndDisabled(ctx)
        end
        
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Cancel", btn_width) then
            folder_browser_open = false
            r.ImGui_CloseCurrentPopup(ctx)
        end
        
        r.ImGui_EndPopup(ctx)
    end
    
    return selected_folder
end

local flags              = r.ImGui_WindowFlags_NoTitleBar() |
                           r.ImGui_WindowFlags_NoResize() |
                           r.ImGui_WindowFlags_NoNav() |
                           r.ImGui_WindowFlags_NoScrollbar() |
                           r.ImGui_WindowFlags_NoDecoration() |
                           r.ImGui_WindowFlags_NoDocking() | 
                           r.ImGui_WindowFlags_NoBackground()

local function GetOverlayWindowFlags()
    local wflags = flags | 
                   r.ImGui_WindowFlags_NoMove() |
                   r.ImGui_WindowFlags_NoSavedSettings() |
                   r.ImGui_WindowFlags_NoFocusOnAppearing() |
                   r.ImGui_WindowFlags_NoInputs() | 
                   r.ImGui_WindowFlags_NoMouseInputs()
    
    return wflags
end

local settings_flags     = r.ImGui_WindowFlags_NoTitleBar() |
                           r.ImGui_WindowFlags_TopMost() |
                           r.ImGui_WindowFlags_NoScrollbar() |
                           r.ImGui_WindowFlags_NoScrollWithMouse()

-- Pages of the Settings window, grouped; id = the page number in settings_tab
SETTINGS_PAGES = {
    { head = "TRACK NAMES", items = {
        { id = 1, label = "Labels" },
        { id = 7, label = "Envelopes" },
        { id = 4, label = "Icons" },
    } },
    { head = "COLORS", items = {
        { id = 2, label = "Colors" },
        { id = 3, label = "Grid & BG" },
        { id = 8, label = "Activity" },
    } },
    { head = "TRACKS", items = {
        { id = 5, label = "Track Visibility" },
    } },
    { head = "ITEMS", items = {
        { id = 9, label = "Item overlay" },
        { id = 10, label = "Item buttons" },
    } },
    { head = "EXTRA", items = {
        { id = 6, label = "Time Selection" },
        { id = 11, label = "Help and report", keywords = "debug problem forum version what's new actions" },
    } },
}



-- Sexan's positioning system
local LEFT, TOP, RIGHT, BOT = 0, 0, 0, 0
local WX, WY = 0, 0
local draw_list, scroll_size = nil, 0
local OLD_VAL = 0

-- Window setup using Sexan's method
local main = r.GetMainHwnd()
local arrange = r.JS_Window_FindChildByID(main, 0x3E8)

local function DrawOverArrange(force_update)
    local _, DPI_RPR = r.get_config_var_string("uiscale")
    scroll_size = 15 * DPI_RPR
    
    local _, orig_LEFT, orig_TOP, orig_RIGHT, orig_BOT = r.JS_Window_GetRect(arrange)
    local current_val = orig_TOP + orig_BOT + orig_LEFT + orig_RIGHT
    
    if current_val ~= OLD_VAL or force_update then
        OLD_VAL = current_val
        LEFT, TOP = im.PointConvertNative(ctx, orig_LEFT, orig_TOP)
        RIGHT, BOT = im.PointConvertNative(ctx, orig_RIGHT, orig_BOT)
    end
    r.ImGui_SetNextWindowPos(ctx, LEFT, TOP)
    r.ImGui_SetNextWindowSize(ctx, (RIGHT - LEFT) - scroll_size, (BOT - TOP) - scroll_size)
end

local function GetArrangeViewBounds()
    local _, scroll_y = r.JS_Window_GetScrollInfo(arrange, "v")
    local _, _, _, _, view_height = r.JS_Window_GetClientRect(arrange)
    return scroll_y, view_height
end

local function FindVisibleTrackRange(track_count, view_bottom)
    local first_idx, last_idx = -1, -1
    for i = 0, track_count - 1 do
        local track = r.GetTrack(0, i)
        if track and r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1 then
            local track_height = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
            if track_height > 0 then
                local track_y = r.GetMediaTrackInfo_Value(track, "I_TCPY") / screen_scale
                -- I_WNDH includes envelope lanes: a track whose row is above the view
                -- but whose envelopes are still on screen must stay in the range
                local full_height = r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale
                local track_bottom = track_y + math.max(track_height, full_height)
                if track_bottom >= 0 and track_y < view_bottom then
                    if first_idx < 0 then first_idx = i end
                    last_idx = i
                elseif first_idx >= 0 and track_y >= view_bottom then
                    break
                end
            end
        end
    end
    return first_idx, last_idx
end

-- Windows looks for a drop target with WindowFromPoint. NoInputs alone only hides the
-- overlay from REAPER itself; for a drag that another program started the window must also
-- have WS_EX_TRANSPARENT + WS_EX_LAYERED. ReaImGui sets those since 0.10.0.3, older ones do not.
-- Checked again twice a second, as ReaImGui makes a new window after hiding the overlay.
-- The window is remembered: looking it up by title walks through every open window.
do
    local is_windows = (r.GetOS() or ""):match("^Win") ~= nil
    local next_check = 0
    local hwnd = nil
    function EnsureOverlayDropThrough()
        if not is_windows or not r.JS_Window_SetLong or not r.JS_Window_GetLong then return end
        local now = r.time_precise()
        if now < next_check then return end
        next_check = now + 0.5
        if not (hwnd and r.JS_Window_IsWindow(hwnd) and r.JS_Window_GetTitle(hwnd) == "Track Names Display") then
            hwnd = r.JS_Window_Find("Track Names Display", true)
            if not hwnd then return end
        end
        local ex = math.floor(tonumber(r.JS_Window_GetLong(hwnd, "EXSTYLE")) or 0)
        if ex == 0 or ex & 0x80020 == 0x80020 then return end
        if ex & 0x80000 == 0 then
            -- a layered window stays invisible until its opacity is set
            if not r.JS_Window_SetOpacity then return end
            r.JS_Window_SetOpacity(hwnd, "ALPHA", 1)
            ex = math.floor(tonumber(r.JS_Window_GetLong(hwnd, "EXSTYLE")) or 0)
            if ex & 0x80000 == 0 then return end
        end
        r.JS_Window_SetLong(hwnd, "EXSTYLE", ex | 0x20)
    end
end

local function ensureOverlayBehindWindows()
    -- Get overlay window handle if we don't have it yet
    if not overlay_hwnd then
        overlay_hwnd = r.JS_Window_Find("Track Names Display", true)
        if not overlay_hwnd then return end
    end
    
    -- Collect all visible REAPER child windows that should be above overlay
    local windowsToReorder = {}
    local arr = r.new_array({}, 1024)
    local ret = r.JS_Window_ArrayAllTop(arr)
    
    if ret >= 1 then
        local childs = arr.table()
        for j = 1, #childs do
            local hwnd = r.JS_Window_HandleFromAddress(childs[j])
            
            -- Skip the overlay itself and the main window
            if hwnd ~= overlay_hwnd and hwnd ~= main and r.JS_Window_IsVisible(hwnd) then
                local className = r.JS_Window_GetClassName(hwnd)
                local title = r.JS_Window_GetTitle(hwnd)
                
                -- Check if this is a REAPER window that should be above overlay
                if className:match("^REAPER") or      -- All REAPER windows
                   className == "#32770" or           -- Dialogs (Actions, Preferences, etc)
                   className:match("Lua_LICE") or    -- Lua GUIs
                   className:match("^WDL") or        -- WDL windows
                   title:match("Media Explorer") or   -- Media Explorer by title
                   title:match("FX Browser") then     -- FX Browser by title
                    
                    -- Verify it's a child of REAPER main window or is a top-level REAPER window
                    local parent = r.JS_Window_GetParent(hwnd)
                    if parent == main or parent == 0 or parent == nil then
                        table.insert(windowsToReorder, hwnd)
                    end
                end
            end
        end
    end
    
    -- Also check for floating FX windows
    local trackCount = r.CountTracks(0)
    for i = 0, trackCount - 1 do
        local track = r.GetTrack(0, i)
        if track then
            local fxCount = r.TrackFX_GetCount(track)
            for fx = 0, fxCount - 1 do
                local floatingHwnd = r.TrackFX_GetFloatingWindow(track, fx)
                if floatingHwnd and r.JS_Window_IsVisible(floatingHwnd) then
                    table.insert(windowsToReorder, floatingHwnd)
                end
            end
        end
    end
    
    -- Bring these windows above overlay using SetZOrder with HWND_TOP
    -- This doesn't change focus, just ensures they're above the overlay
    for _, hwnd in ipairs(windowsToReorder) do
        r.JS_Window_SetZOrder(hwnd, "TOP")
    end
end
                                              
local default_settings              = {
    text_opacity                    = 1.0,
    show_parent_tracks              = true,
    show_child_tracks               = true,
    show_normal_tracks              = true,
    show_first_fx                   = false,
    show_parent_label               = false,
    show_record_color               = true,
    show_status_dots                = true,
    status_dot_arm_color            = 0xFF0000FF,
    status_dot_solo_color           = 0xFF8C00FF,
    status_dot_mute_color           = 0xFF0000FF,
    horizontal_offset               = 100,
    vertical_offset                 = 0,
    selected_font                   = 1,
    use_system_fonts                = false,
    font_name                       = "",
    font_bold                       = false,
    color_mode                      = 1,
    overlay_alpha                   = 0.1,
    show_track_colors               = true,
    grid_color                      = 0.0,
    bg_brightness                   = 0.2,
    envelope_color_intensity        = 1.0,
    custom_colors_enabled           = false,
    show_label                      = true,
    label_alpha                     = 0.3,
    label_color_mode                = 1,
    text_centered                   = false,
    show_settings_button            = false,
    text_size                       = 14,
    inherit_parent_color            = false,
    deep_inherit_color              = false,
    right_align                     = false,
    show_parent_colors              = true,
    show_child_colors               = true,
    show_normal_colors              = true,
    show_envelope_colors            = true,
    blend_mode                      = 1,
    show_track_numbers              = false,
    track_number_style              = 1,
    autosave_enabled                = true,
    gradient_enabled                = false,
    gradient_direction              = 1,
    gradient_start_alpha            = 1.0,
    gradient_end_alpha              = 0.0,
    track_name_length               = 1,
    fixed_label_length              = 10,
    fixed_length_padding_char       = "·",  
    all_text_enabled                = true,
    label_border                    = false,
    label_border_thickness          = 1.0,
    label_border_opacity            = 1.0,
    label_height_padding            = 1,
    folder_border                   = false,
    folder_border_left              = true,
    folder_border_right             = true,
    folder_border_top               = true,
    folder_border_bottom            = true,
    track_border                    = false,
    track_border_left               = true,
    track_border_right              = true,
    track_border_top                = true,
    track_border_bottom             = true,
    border_thickness                = 2.0,
    border_opacity                  = 1.0,
    button_x                        = 100,
    button_y                        = 100,
    gradient_start_alpha_cached     = 0,
    gradient_end_alpha_cached       = 0,
    darker_parent_tracks            = false,
    hide_dark_parent_for_excluded   = false,
    parent_darkness                 = 0.7,
    darker_parent_opacity           = 1.0,
    nested_parents_darker           = false,
    show_info_line                  = false,
    color_gradient_enabled          = false,
    bg_brightness_tr1               = 0.2,
    bg_brightness_tr2               = 0.2,
    sel_brightness_tr1              = 0.3,  
    sel_brightness_tr2              = 0.3,
    show_envelope_names             = false,
    show_lane_names                 = false,
    lane_names_only_named           = false,
    lane_names_position             = 3,
    lane_names_size                 = 12,
    show_envelope_point_values      = false,
    show_envelope_point_values_selected_only = false,
    envelope_point_text_size        = 10,
    envelope_text_custom_color      = false,
    envelope_text_color             = 0xFFFFFFFF,
    envelope_text_opacity           = 0.8,
    envelope_value_bg_enabled       = false,
    envelope_value_bg_color         = 0x000000FF,
    envelope_value_bg_opacity       = 0.55,
    envelope_value_connector_lines  = false,
    envelope_values_visible_mode    = 1,
    envelope_value_zoom_threshold   = 0,
    envelope_value_format_mode      = 1,
    envelope_max_labels_per_lane    = 80,
    automation_item_text_differentiate = false,
    automation_item_text_custom_color = false,
    automation_item_text_color      = 0x88CCFFFF,
    grid_color_enabled              = true,
    bg_brightness_enabled           = true,
    master_track_color              = 0x6699FFFF,
    use_custom_master_color         = true,
    master_overlay_alpha            = 1.0,  
    master_gradient_enabled         = true,  
    master_gradient_start_alpha     = 1.0,
    master_gradient_end_alpha       = 0.0,
    fill_master_gap                 = true,
    master_gap_track_bg_opacity     = 1.0,
    text_hover_hide                 = false,
    text_hover_enabled              = false,
    auto_center                     = false,
    fx_name_length                  = 1,
    fx_fixed_label_length           = 10,
    pass_through_overlay            = IS_LINUX,
    -- Track Icon Settings
    show_track_icons                = true,
    icon_size                       = 24,
    icon_position                   = 1,  -- 1=left, 2=right
    icon_spacing                    = 8,
    icon_opacity                    = 1.0,
    icon_keep_ratio                 = false,  -- false: every icon is drawn square
    use_tcp_icons                   = false,
    exclude_hide_label             = true,
    exclude_hide_color              = true,
    exclude_hide_border             = true,
    folders_only_mode               = false,
    toplevel_mode                   = false,
    reversed_mode                   = false,
    filter_hide_audio               = false,
    filter_hide_midi                = false,
    filter_hide_bus                 = false,
    filter_hide_folder              = false,
    overlay_grid_enabled            = false,
    overlay_grid_on_top             = false,
    overlay_grid_color              = 0x000000FF,
    overlay_grid_beat_color         = 0x000000FF,
    overlay_grid_bar_color          = 0x000000FF,
    overlay_grid_thickness          = 1.0,
    overlay_grid_bar_thickness      = 2.0,
    overlay_grid_beat_thickness     = 1.0,
    overlay_grid_opacity            = 1.0,
    overlay_grid_vertical           = true,
    overlay_grid_horizontal         = false,
    overlay_grid_division           = 1,
    overlay_grid_avoid_items        = false,
    overlay_grid_area               = 1,     -- 1=everywhere, 2=on items, 3=on selected items
    overlay_grid_measures_only      = false,
    overlay_grid_numbers            = false,
    overlay_grid_number_color       = 0xFFFFFFFF,
    show_note_icon                  = false,
    note_icon_without_name          = true,
    show_note_text                  = false,
    note_text_place                 = 1,     -- 1=below the name, 2=beside it
    note_text_lines                 = 1,
    note_text_length                = 60,
    note_text_size                  = 12,
    note_text_color                 = 0xE0E0E0FF,
    note_icon_size                  = 16,
    note_icon_color                 = 0xFFD24DFF,
    show_freeze_icon                = true,
    freeze_icon_without_name        = false,
    freeze_icon_free_position       = false,
    freeze_icon_lock_position       = false,
    freeze_icon_offset_x            = 0,
    freeze_icon_offset_y            = 0,
    freeze_icon_locked_x            = nil,
    freeze_icon_locked_y            = nil,
    hide_all_labels                 = false,
    -- Activity Glow
    activity_glow_enabled           = false,
    activity_glow_mode              = 1,     -- 1=Bar, 2=Track color, 3=Bar + Track color
    activity_glow_bar_side          = 1,     -- 1=left, 2=right
    activity_glow_bar_width         = 4,
    activity_glow_color_intensity   = 0.35,
    activity_glow_floor_db          = -60,
    activity_glow_release_ms        = 400,
    activity_glow_clip_flash        = true,
}

for k, v in pairs(ItemOverlay.defaults) do
    default_settings[k] = v
end
for k, v in pairs(TimeSelection.defaults) do
    default_settings[k] = v
end
for k, v in pairs(ArrangeColors.defaults) do
    default_settings[k] = v
end

local settings = {}
for k, v in pairs(default_settings) do
    settings[k] = v
end

local blend_modes = {
    " Normal", " Multiply", " Screen", " Overlay", " Darken",
    " Lighten", " Color Dodge", " Color Burn", " Hard Light", " Soft Light"
}

local text_sizes = {8, 10, 12, 14, 16, 18, 20, 24, 28, 32}
local fonts = {
    "Arial", "Helvetica", "Verdana", "Tahoma", "Times New Roman",
    "Georgia", "Courier New", "Consolas", "Trebuchet MS", "Impact", "Roboto",
    "Open Sans", "Ubuntu", "Segoe UI", "Noto Sans", "Liberation Sans",
    "DejaVu Sans"
}

local color_modes = {"White", "Black", "Track Color", "Complementary"}
local font_objects = {}
local env_point_font_cache = {}
local settings_font

-- Systeemfonts: lijst wordt gescand op verzoek en bewaard in ExtState; gekozen font wordt op naam opgeslagen
local system_fonts = { list = nil, search = "", font = nil, key = nil }

function LoadCachedSystemFonts()
    local cached = r.GetExtState(Shared.section, "cached_system_fonts")
    if cached ~= "" then
        local list = {}
        for name in cached:gmatch("[^|]+") do
            list[#list + 1] = name
        end
        if #list > 0 then system_fonts.list = list end
    end
end

function ScanSystemFonts()
    local list, seen = {}, {}

    local function add_font(name)
        -- "Cambria & Cambria Math (TrueType)" bevat twee families
        for part in name:gmatch("[^&]+") do
            part = part:gsub("%s*%(.-%)%s*$", "")
            for _, style in ipairs({"Bold Italic", "BoldItalic", "Bold","Italic", "Light", "Medium", "Semibold", "SemiBold", "Black", "Thin", "Regular"}) do
                part = part:gsub("[%s%-]+" .. style .. "%s*$", "")
            end
            part = part:match("^%s*(.-)%s*$")
            if #part > 1 and not seen[part:lower()] then
                seen[part:lower()] = true
                list[#list + 1] = part
            end
        end
    end

    local function read_lines(cmd, handler)
        local p = io.popen(cmd)
        if p then
            for line in p:lines() do handler(line) end
            p:close()
        end
    end

    if OS:match("Win") then
        -- HKLM = fonts voor alle gebruikers, HKCU = fonts die alleen voor deze gebruiker zijn geinstalleerd (standaard sinds Windows 10)
        for _, hive in ipairs({"HKLM", "HKCU"}) do
            read_lines('reg query "' .. hive .. '\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts" 2>nul', function(line)
                local name = line:match("^%s+(.-)%s+REG_SZ")
                if name then add_font(name) end
            end)
        end
    else
        if OS:match("OSX") or OS:match("macOS") then
            read_lines('system_profiler SPFontsDataType 2>/dev/null | grep "Family:" | cut -d: -f2', add_font)
        end
        if #list == 0 then
            read_lines('fc-list : family 2>/dev/null | sort -u', function(line)
                for part in line:gmatch("[^,]+") do add_font(part) end
            end)
        end
    end

    if #list > 0 then
        table.sort(list, function(a, b) return a:lower() < b:lower() end)
        system_fonts.list = list
        r.SetExtState(Shared.section, "cached_system_fonts", table.concat(list, "|"), true)
    end
end

function GetSystemFontList()
    if not system_fonts.list then LoadCachedSystemFonts() end
    return system_fonts.list
end

function GetActiveFontName()
    if settings.use_system_fonts and settings.font_name and settings.font_name ~= "" then
        return settings.font_name
    end
    return fonts[settings.selected_font] or fonts[1]
end

-- Bold labels (font_bold is shared with the native extension, by OLSHALOM)
function GetLabelFontFlags()
    return settings.font_bold and r.ImGui_FontFlags_Bold() or r.ImGui_FontFlags_None()
end

function GetActiveFont()
    if settings.use_system_fonts and settings.font_name and settings.font_name ~= "" then
        local key = settings.font_name .. "_" .. tostring(settings.text_size) .. (settings.font_bold and "_bold" or "")
        if system_fonts.key ~= key or not system_fonts.font or not r.ImGui_ValidatePtr(system_fonts.font, 'ImGui_Font*') then
            system_fonts.font = r.ImGui_CreateFont(settings.font_name, settings.text_size, GetLabelFontFlags())
            system_fonts.key = key
            r.ImGui_Attach(ctx, system_fonts.font)
        end
        return system_fonts.font
    end
    return font_objects[settings.selected_font] or font_objects[1]
end

function CreateFonts()
    font_objects = {}
    env_point_font_cache = {}
    system_fonts.font, system_fonts.key = nil, nil
    for _, font_name in ipairs(fonts) do
        local font = r.ImGui_CreateFont(font_name, settings.text_size, GetLabelFontFlags())
        table.insert(font_objects, font)
        r.ImGui_Attach(ctx, font)
    end
    settings_font = r.ImGui_CreateFont('Arial', 12)
    r.ImGui_Attach(ctx, settings_font)
end

function GetEnvelopePointFont()
    local font_name = GetActiveFontName()
    local font_size = settings.envelope_point_text_size or settings.text_size
    local cache_key = font_name .. "_" .. tostring(font_size) .. (settings.font_bold and "_bold" or "")
    local font = env_point_font_cache[cache_key]
    if not font or not r.ImGui_ValidatePtr(font, 'ImGui_Font*') then
        font = r.ImGui_CreateFont(font_name, font_size, GetLabelFontFlags())
        env_point_font_cache[cache_key] = font
        r.ImGui_Attach(ctx, font)
    end
    return font
end
if old_text_size ~= settings.text_size then CreateFonts()end 

-- The complementary colour of a track colour, as 0xRRGGBBAA
function GetComplementaryColor(native_color)
    local cache_key = "complementary_" .. tostring(native_color)
    if not color_cache[cache_key] then
        local r_val, g_val, b_val = r.ColorFromNative(native_color)
        local h, s, v = r.ImGui_ColorConvertRGBtoHSV(r_val/255, g_val/255, b_val/255)
        r_val, g_val, b_val = r.ImGui_ColorConvertHSVtoRGB((h + 0.5) % 1.0, s, v)
        color_cache[cache_key] = r.ImGui_ColorConvertDouble4ToU32(r_val, g_val, b_val, 1.0)
    end
    return color_cache[cache_key]
end

function GetTextColor(track, is_child, is_parent_label)
    if is_parent_label then
        if settings.show_label then
            return 0xFFFFFFFF 
        else
            if settings.color_mode == 1 then
                return 0xFFFFFFFF 
            elseif settings.color_mode == 2 then
                return 0x000000FF 
            elseif settings.color_mode == 3 then
                local track_color = r.GetTrackColor(track)
                return track_color == 0 and 0xFFFFFFFF or GetCachedColor(track_color, 1.0)
            else 
                local track_color = r.GetTrackColor(track)
                if track_color == 0 then return 0xFFFFFFFF end
                
                return GetComplementaryColor(track_color)
            end
        end
    end

    if is_child and settings.inherit_parent_color then
        local parent_track = r.GetParentTrack(track)
        if parent_track then track = parent_track end
    end
    if not settings.show_label then
        if settings.color_mode == 1 then
            return 0xFFFFFFFF 
        elseif settings.color_mode == 2 then
            return 0x000000FF
        elseif settings.color_mode == 3 then
            local track_color = r.GetTrackColor(track)
            return track_color == 0 and 0xFFFFFFFF or GetCachedColor(track_color, 1.0)
        else 
            local track_color = r.GetTrackColor(track)
            if track_color == 0 then return 0xFFFFFFFF end
            
            return GetComplementaryColor(track_color)
        end
    end

    local label_color
    if settings.label_color_mode == 1 then
        label_color = 0xFFFFFF
    elseif settings.label_color_mode == 2 then
        label_color = 0x000000
    elseif settings.label_color_mode == 3 then
        label_color = r.GetTrackColor(track)
    else
        local track_color = r.GetTrackColor(track)
        local r_val, g_val, b_val = r.ColorFromNative(track_color)
        local h, s, v = r.ImGui_ColorConvertRGBtoHSV(r_val/255, g_val/255, b_val/255)
        h = (h + 0.5) % 1.0
        local r_comp, g_comp, b_comp = r.ImGui_ColorConvertHSVtoRGB(h, s, v)
        label_color = r.ColorToNative(
            math.floor(r_comp * 255 + 0.5),
            math.floor(g_comp * 255 + 0.5),
            math.floor(b_comp * 255 + 0.5)
        )
    end

    local text_color
    if settings.color_mode == 3 and is_parent_label then 
        text_color = 0xFFFFFFFF
    elseif settings.color_mode == 1 then 
        text_color = (label_color == 0xFFFFFF) and 0x000000FF or 0xFFFFFFFF
    elseif settings.color_mode == 2 then
        text_color = (label_color == 0x000000) and 0xFFFFFFFF or 0x000000FF
    elseif settings.color_mode == 3 then
        local track_color = r.GetTrackColor(track)
        if label_color == 0xFFFFFF then
            text_color = GetCachedColor(track_color, 1.0)
        elseif track_color == 0 or track_color == label_color then
            text_color = 0xFFFFFFFF
        else
            text_color = GetCachedColor(track_color, 1.0)
        end
    else
        local track_color = r.GetTrackColor(track)
        if track_color == 0 and (label_color == 0x000000 or settings.label_color_mode == 3) then
            text_color = 0xFFFFFFFF
        elseif label_color == 0xFFFFFF then
            text_color = GetComplementaryColor(track_color)
        elseif settings.label_color_mode == 4 then
            text_color = 0xFFFFFFFF
        else
            text_color = GetComplementaryColor(track_color)
        end
    end

    return text_color
end

function GetLabelColor(track)
    if settings.label_color_mode == 1 then
        return r.ImGui_ColorConvertDouble4ToU32(1, 1, 1, settings.label_alpha)
    elseif settings.label_color_mode == 2 then
        return r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, settings.label_alpha)
    elseif settings.label_color_mode == 3 then
        return GetCachedColor(r.GetTrackColor(track), settings.label_alpha)
    else
        local track_color = r.GetTrackColor(track)
        local cache_key = "label_complementary_" .. track_color .. "_" .. settings.label_alpha
        if not color_cache[cache_key] then
            local r_val, g_val, b_val = r.ColorFromNative(track_color)
            local h, s, v = r.ImGui_ColorConvertRGBtoHSV(r_val/255, g_val/255, b_val/255)
            h = (h + 0.5) % 1.0
            local r_val, g_val, b_val = r.ImGui_ColorConvertHSVtoRGB(h, s, v)
            color_cache[cache_key] = r.ImGui_ColorConvertDouble4ToU32(r_val, g_val, b_val, settings.label_alpha)
        end
        return color_cache[cache_key]
    end
end

function UpdateBgColorCache()
    cached_bg_color = reaper.GetThemeColor("col_arrangebg", 0)
end

function GetCachedColor(native_color, alpha)
    if not native_color then 
        native_color = settings.master_track_color 
    end
    
    local cache_key = tostring(native_color) .. "_" .. tostring(alpha)
    
    if not color_cache[cache_key] then
        local r, g, b = reaper.ColorFromNative(native_color)
        color_cache[cache_key] = reaper.ImGui_ColorConvertDouble4ToU32(r/255, g/255, b/255, alpha)
    end
    
    return color_cache[cache_key]
end


function UpdateGradientAlphaCache()
    settings.gradient_start_alpha_cached = (settings.gradient_start_alpha//0.00392156862745098)
    settings.gradient_end_alpha_cached = (settings.gradient_end_alpha//0.00392156862745098)
end

function SaveSettings()
    local section = Shared.section
    local settings_json = json.encode(settings)
    r.SetExtState(section, "settings", settings_json, true)
end

function LoadSettings()
    local section = Shared.section
    local settings_json = r.GetExtState(section, "settings")
    if settings_json ~= "" then
        local old_text_size, old_font_bold = settings.text_size, settings.font_bold
        local loaded_settings = json.decode(settings_json)
        for k, v in pairs(loaded_settings) do
            settings[k] = v
        end
        if old_text_size ~= settings.text_size or old_font_bold ~= settings.font_bold then
            needs_font_update = true
        end
        UpdateGradientAlphaCache()
    end
end

function SavePreset(name)
    local preset_data = {}
    for k, v in pairs(settings) do
        if k ~= "manual_scaling" then
            preset_data[k] = v
        end
    end
    r.RecursiveCreateDirectory(preset_path, 0)
    local file = io.open(preset_path .. name .. '.json', 'w')
    if file then
        file:write(json.encode(preset_data))
        file:close()
    end
end

function LoadPreset(name)
    local file = io.open(preset_path .. name .. '.json', 'r')
    if file then
        local content = file:read('*all')
        file:close()
        local old_text_size, old_font_bold = settings.text_size, settings.font_bold
        local preset_data = json.decode(content)
        
        for key, value in pairs(preset_data) do
            settings[key] = value
        end
        
        ArrangeColors.apply(settings, true)
        
        if old_text_size ~= settings.text_size or old_font_bold ~= settings.font_bold then
            needs_font_update = true
        end
        SaveSettings()
    end
end

function GetPresetList()
    local presets = {}
    local idx = 0
    local filename = r.EnumerateFiles(preset_path, idx)
    
    while filename do
        if filename:match('%.json$') then
            presets[#presets + 1] = filename:gsub('%.json$', '')
        end
        idx = idx + 1
        filename = r.EnumerateFiles(preset_path, idx)
    end   
    return presets
end

-- The tracks in view with items on them, from top to bottom: { y_top, y_bot, { from, to }, ... }.
-- The spans are in order and do not overlap. at, from and to: the span the drawing has got to.
function GridRowSpan(row, at)
    local span = row[at]
    row.at, row.from, row.to = at, span and span.from or math.huge, span and span.to or math.huge
end
GridItemLengths = {}   -- [track] = the longest item on it
GridItemCache = {}     -- the rows of the last time, used again as long as nothing changes

-- The longest item of a track. After a change of the project it is looked for again, at most
-- 2 ms per frame for all tracks; until that is done the answer is the one of before.
function GridLongestItem(track, count, change)
    local known = GridItemLengths[track]
    if not known then
        known = { longest = 0 }
        GridItemLengths[track] = known
    end
    if known.change == change and known.count == count then return known.longest end
    if GridItemCache.time_left <= 0 then
        GridItemCache.busy = true
        return known.longest
    end
    local from = r.time_precise()
    local scan = known.scan or { i = 0, longest = 0, change = change }
    known.scan = scan
    while scan.i < count do
        scan.longest = math.max(scan.longest, r.GetMediaItemInfo_Value(r.GetTrackMediaItem(track, scan.i), "D_LENGTH"))
        scan.i = scan.i + 1
        if scan.i % 32 == 0 and r.time_precise() - from >= GridItemCache.time_left then break end
    end
    if scan.i >= count then
        known.longest, known.change, known.count, known.scan = scan.longest, scan.change, count, nil
    elseif not known.change then
        known.longest = scan.longest
    end
    if known.change ~= change then GridItemCache.busy = true end
    GridItemCache.time_left = GridItemCache.time_left - (r.time_precise() - from)
    return known.longest
end

-- selected_only: only the selected items count.
-- pinned_y: where the pinned tracks end; items that scroll away under them do not count.
function GridItemRows(WY, viewport_start, viewport_end, pinned_y, pinned, selected_only)
    local rows = { pieces = {} }
    local change = r.GetProjectStateChangeCount(0)
    local project = r.EnumProjects(-1)
    local low_edge = BOT - scroll_size
    local num_tracks = r.CountTracks(0)
    if num_tracks == 0 then return rows end

    -- the same view and nothing edited: the rows of the last time, for a tenth of a second and
    -- with a lot of items up to a second (a script can move items without a change of the project)
    local cache, now = GridItemCache, r.time_precise()
    local first_track, last_track = r.GetTrack(0, 0), r.GetTrack(0, num_tracks - 1)
    local key = table.concat({ change, viewport_start, viewport_end, WY, low_edge, pinned_y, screen_scale, num_tracks,
        r.GetMediaTrackInfo_Value(first_track, "I_TCPY"), r.GetMediaTrackInfo_Value(last_track, "I_TCPY"),
        r.GetMediaTrackInfo_Value(last_track, "I_TCPH") }, "|")
    if selected_only then
        -- a new selection is not always a change of the project
        local n = r.CountSelectedMediaItems(0)
        local first = n > 0 and r.GetSelectedMediaItem(0, 0) or nil
        local last = n > 0 and r.GetSelectedMediaItem(0, n - 1) or nil
        key = table.concat({ key, "sel", n, tostring(first), tostring(last) }, "|")
    end
    local held = r.JS_Mouse_GetState and r.JS_Mouse_GetState(1) ~= 0
    if cache.rows and cache.key == key and cache.project == project and not held and not cache.busy and now < cache.till then
        for _, row in ipairs(cache.rows) do GridRowSpan(row, 1) end
        return cache.rows
    end
    if cache.project ~= project then GridItemLengths = {} end
    cache.rows, cache.key, cache.project = rows, key, project
    local spans = 0
    cache.busy, cache.time_left = false, 0.002

    for i = 0, num_tracks - 1 do
        local track = r.GetTrack(0, i)
        local y = WY + r.GetMediaTrackInfo_Value(track, "I_TCPY") / screen_scale
        local h = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
        local from_y = pinned[i] and WY or pinned_y
        local count = h > 0 and y + h > from_y and y < low_edge and r.CountTrackMediaItems(track) or 0
        if count > 0 then
            local longest = GridLongestItem(track, count, change)
            -- the items are in order of position: start at the first one that can reach into view
            local first, last = 0, count
            while first < last do
                local mid = (first + last) // 2
                if r.GetMediaItemInfo_Value(r.GetTrackMediaItem(track, mid), "D_POSITION") < viewport_start - longest then
                    first = mid + 1
                else
                    last = mid
                end
            end
            local row = { y_top = math.max(y, from_y), y_bot = math.min(y + h, low_edge) }
            for k = first, count - 1 do
                local item = r.GetTrackMediaItem(track, k)
                local from = r.GetMediaItemInfo_Value(item, "D_POSITION")
                if from >= viewport_end then break end
                local to = from + r.GetMediaItemInfo_Value(item, "D_LENGTH")
                if to > viewport_start and (not selected_only or r.IsMediaItemSelected(item)) then
                    local span = row[#row]
                    if span and from <= span.to then
                        span.from, span.to = math.min(span.from, from), math.max(span.to, to)
                    else
                        row[#row + 1] = { from = from, to = to }
                    end
                end
            end
            if #row > 0 then
                GridRowSpan(row, 1)
                rows[#rows + 1] = row
                spans = spans + #row
            end
        end
    end
    table.sort(rows, function(a, b) return a.y_top < b.y_top end)
    cache.till = now + math.max(0.1, math.min(spans / 500, 1))
    return rows
end

-- The parts of one vertical grid line, from top to bottom: { from_y, to_y, from_y, to_y, ... }.
-- on_items: the parts over the items; else the parts between them.
function GridLinePieces(rows, time, top, bottom, on_items)
    local pieces, y_cursor = {}, top
    for k = 1, #rows do
        local row = rows[k]
        -- the lines come from left to right, so every row only has to look ahead
        while row.to < time do GridRowSpan(row, row.at + 1) end
        if row.from <= time then
            local from_y, to_y = y_cursor, row.y_top
            if on_items then from_y, to_y = math.max(y_cursor, row.y_top), row.y_bot end
            if to_y > from_y then
                pieces[#pieces + 1] = from_y
                pieces[#pieces + 1] = to_y
            end
            y_cursor = math.max(y_cursor, row.y_bot)
        end
    end
    if not on_items and y_cursor < bottom then
        pieces[#pieces + 1] = y_cursor
        pieces[#pieces + 1] = bottom
    end
    return pieces
end

-- Which numbers fit: every how many measures one is written, and whether the beats get one too
function GridNumberStep(measure_px, beat_px, text_px)
    if measure_px <= 0 then return math.huge, false end
    local step = 1
    while measure_px * step < text_px do step = step * 2 end
    return step, step == 1 and beat_px >= text_px
end

function DrawOverlayGrid(draw_list, WY)
    if not settings.overlay_grid_enabled then return end
    
    local viewport_start, viewport_end = r.GetSet_ArrangeView2(0, false, 0, 0)
    local arrange_width = RIGHT - LEFT
    if arrange_width <= 0 then return end
    
    local alpha = math.floor(settings.overlay_grid_opacity * 255)
    local h_color = (settings.overlay_grid_color & 0xFFFFFF00) | alpha
    
    local pinned_height, pinned = PinnedArea(r.CountTracks(0))
    local pinned_y = WY + (pinned_height > 0 and pinned_height + (layout_gaps.divider or 8) or 0)
    local on_items = settings.overlay_grid_area ~= 1
    local item_rows = (on_items or settings.overlay_grid_avoid_items)
        and GridItemRows(WY, viewport_start, viewport_end, pinned_y, pinned, settings.overlay_grid_area == 3) or {}
    if on_items and #item_rows == 0 then return end
    
    if settings.overlay_grid_horizontal and not on_items then
        local num_tracks = r.CountTracks(0)
        for i = 0, num_tracks - 1 do
            local track = r.GetTrack(0, i)
            local y = r.GetMediaTrackInfo_Value(track, "I_TCPY") / screen_scale
            local h = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
            local line_y = WY + y + h
            if line_y >= (pinned[i] and WY or pinned_y) and line_y <= BOT - scroll_size then
                r.ImGui_DrawList_AddLine(draw_list,
                    LEFT, line_y,
                    RIGHT - scroll_size, line_y,
                    h_color, settings.overlay_grid_thickness)
            end
        end
    end
    
    if not settings.overlay_grid_vertical then return end
    
    local line_count = 0
    local max_lines = 5000
    
    local _, start_measures, start_cml = r.TimeMap2_timeToBeats(0, viewport_start)
    local start_measure = math.floor(start_measures)
    
    local division = settings.overlay_grid_division or 1
    local show_beats = true
    local bar_interval = 1
    
    if division == 0 then
        local tempo = r.Master_GetTempo()
        local seconds_per_beat = 60 / tempo
        local viewport_duration = viewport_end - viewport_start
        local pixels_per_beat = arrange_width * seconds_per_beat / viewport_duration
        
        if pixels_per_beat > 400 then
            division = 32
        elseif pixels_per_beat > 200 then
            division = 16
        elseif pixels_per_beat > 100 then
            division = 8
        elseif pixels_per_beat > 50 then
            division = 4
        elseif pixels_per_beat > 25 then
            division = 2
        elseif pixels_per_beat > 10 then
            division = 1
        elseif pixels_per_beat > 3 then
            division = 1
            show_beats = false
        elseif pixels_per_beat > 0.8 then
            division = 1
            show_beats = false
            bar_interval = 4
        elseif pixels_per_beat > 0.2 then
            division = 1
            show_beats = false
            bar_interval = 8
        elseif pixels_per_beat > 0.05 then
            division = 1
            show_beats = false
            bar_interval = 16
        elseif pixels_per_beat > 0.01 then
            division = 1
            show_beats = false
            bar_interval = 32
        else
            division = 1
            show_beats = false
            bar_interval = 64
        end
    end
    
    if settings.overlay_grid_measures_only then
        division, show_beats = 1, false
    end

    local numbers = settings.overlay_grid_numbers
    local number_offset = 0
    if numbers then
        -- a project can start at another measure number than 1: ask REAPER what it calls this one
        local called = r.format_timestr_pos(r.TimeMap2_beatsToTime(0, 0, start_measure) + 0.0001, "", 2)
        number_offset = (tonumber(called:match("^%-?%d+")) or start_measure + 1) - start_measure
        r.ImGui_PushFont(ctx, settings_font)
    end

    local measure = start_measure
    while line_count < max_lines do
        if bar_interval > 1 and measure % bar_interval ~= 0 then
            measure = measure + 1
            goto continue_measure
        end
        
        local measure_start = r.TimeMap2_beatsToTime(0, 0, measure)
        if measure_start > viewport_end then break end
        
        local timesig_num, timesig_denom = r.TimeMap_GetTimeSigAtTime(0, measure_start)
        
        local qn_per_beat = 4 / timesig_denom
        local beats_in_measure = timesig_num

        local number_step, number_beats = math.huge, false
        if numbers then
            local px = arrange_width / (viewport_end - viewport_start)
                * (r.TimeMap2_beatsToTime(0, 0, measure + 1) - measure_start)
            local text_px = (#tostring(measure + number_offset) + 2) * 7 + 6
            number_step, number_beats = GridNumberStep(px, px / beats_in_measure, text_px)
        end
        
        for beat = 0, beats_in_measure do
            local qn_in_measure = beat * qn_per_beat
            local beat_time = r.TimeMap2_beatsToTime(0, qn_in_measure, measure)
            
            local next_qn_in_measure
            if beat < beats_in_measure then
                next_qn_in_measure = (beat + 1) * qn_per_beat
            else
                next_qn_in_measure = beats_in_measure * qn_per_beat
            end
            local next_beat_time = r.TimeMap2_beatsToTime(0, next_qn_in_measure, measure)
            
            for sub = 0, division - 1 do
                if beat == beats_in_measure and sub > 0 then break end
                
                local is_bar = (beat == 0 and sub == 0)
                local is_beat = (sub == 0)
                
                if not show_beats and not is_bar then goto continue_sub end
                
                local time = beat_time + (next_beat_time - beat_time) * sub / division
                if time < viewport_start then goto continue_sub end
                if time > viewport_end then break end
                
                local pixels = arrange_width * (time - viewport_start) / (viewport_end - viewport_start)
                local screen_x = LEFT + pixels
                
                local base_color, thickness
                if is_bar then
                    base_color = settings.overlay_grid_bar_color & 0xFFFFFF00
                    thickness = settings.overlay_grid_bar_thickness
                elseif is_beat then
                    base_color = settings.overlay_grid_beat_color & 0xFFFFFF00
                    thickness = settings.overlay_grid_beat_thickness
                else
                    base_color = settings.overlay_grid_color & 0xFFFFFF00
                    thickness = settings.overlay_grid_thickness
                end
                
                local color = base_color | alpha
                
                local pieces
                if #item_rows > 0 then
                    -- kept as long as the rows are the same
                    pieces = item_rows.pieces[time]
                    if not pieces or item_rows.pieces.on_items ~= on_items then
                        if item_rows.pieces.on_items ~= on_items then item_rows.pieces = { on_items = on_items } end
                        pieces = GridLinePieces(item_rows, time, WY, BOT - scroll_size, on_items)
                        item_rows.pieces[time] = pieces
                    end
                    for k = 1, #pieces, 2 do
                        r.ImGui_DrawList_AddLine(draw_list, screen_x, pieces[k], screen_x, pieces[k + 1], color, thickness)
                    end
                else
                    r.ImGui_DrawList_AddLine(
                        draw_list,
                        screen_x, WY,
                        screen_x, BOT - scroll_size,
                        color,
                        thickness
                    )
                end

                if numbers and is_beat and beat < beats_in_measure
                    and measure % number_step == 0 and (is_bar or number_beats) then
                    local text = tostring(measure + number_offset)
                    if show_beats then text = text .. "." .. (beat + 1) end
                    local number_color = settings.overlay_grid_number_color
                    if not on_items then
                        -- at the top, but not over an item the grid leaves out
                        if not pieces or pieces[1] == WY then
                            r.ImGui_DrawList_AddText(draw_list, screen_x + 3, WY + 1, number_color, text)
                        end
                    else
                        for k = 1, #pieces, 2 do
                            if pieces[k + 1] - pieces[k] >= 14 then
                                r.ImGui_DrawList_AddText(draw_list, screen_x + 3, pieces[k] + 1, number_color, text)
                            end
                        end
                    end
                end
                
                line_count = line_count + 1
                ::continue_sub::
            end
        end
        
        measure = measure + 1
        ::continue_measure::
    end
    if numbers then r.ImGui_PopFont(ctx) end
end

function LoadExcludedTracks()
    local proj = r.EnumProjects(-1)
    local retval, data = r.GetProjExtState(proj, "TK_TRACKNAMES", "excluded_tracks")
    if retval == 1 and data ~= "" then
        local loaded = json.decode(data)
        if loaded then
            excluded_tracks = loaded
        end
    else
        excluded_tracks = {}
    end
end

function SaveExcludedTracks()
    local proj = r.EnumProjects(-1)
    r.SetProjExtState(proj, "TK_TRACKNAMES", "excluded_tracks", json.encode(excluded_tracks))
end

function GetTrackGUID(track)
    return r.GetTrackGUID(track)
end

function IsTrackExcluded(track)
    local guid = GetTrackGUID(track)
    return excluded_tracks[guid] == true
end

function SetTrackExcluded(track, excluded)
    local guid = GetTrackGUID(track)
    if excluded then
        excluded_tracks[guid] = true
    else
        excluded_tracks[guid] = nil
    end
    SaveExcludedTracks()
end

function RefreshProjectState()
    TrackNotes.forget()
    activity_glow_state = {}
    UpdateBgColorCache()
    track_icon_manager.RefreshAllIcons()
    LoadExcludedTracks()
    ArrangeColors.apply(settings)
    reaper.UpdateArrange()
    last_update_time = 0
end

function ToggleColors()
    settings.custom_colors_enabled = not settings.custom_colors_enabled
    if settings.custom_colors_enabled then
        grid_divide_state = r.GetToggleCommandState(42331)
        if grid_divide_state == 1 then             
            r.Main_OnCommand(42331, 0)
        end
        ArrangeColors.apply(settings, true)
    else
        ArrangeColors.release()
        if grid_divide_state == 1 then
            r.Main_OnCommand(42331, 0)
        end
    end
    reaper.UpdateArrange()
end

function ResetSettings()
    for k, v in pairs(default_settings) do
        settings[k] = v
    end
    ArrangeColors.apply(settings, true)
    SaveSettings()
end

function BlendColor(track, blend, mode)
    local track_number = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
    local is_selected = r.IsTrackSelected(track)
    local base
    if is_selected then
        base = track_number % 2 == 0 
            and r.ColorToNative((settings.sel_brightness_tr2 * 255)//1, (settings.sel_brightness_tr2 * 255)//1, (settings.sel_brightness_tr2 * 255)//1)
            or r.ColorToNative((settings.sel_brightness_tr1 * 255)//1, (settings.sel_brightness_tr1 * 255)//1, (settings.sel_brightness_tr1 * 255)//1)
    else
        base = track_number % 2 == 0 
            and r.ColorToNative((settings.bg_brightness_tr2 * 255)//1, (settings.bg_brightness_tr2 * 255)//1, (settings.bg_brightness_tr2 * 255)//1)
            or r.ColorToNative((settings.bg_brightness_tr1 * 255)//1, (settings.bg_brightness_tr1 * 255)//1, (settings.bg_brightness_tr1 * 255)//1)
    end

    local cache_key = "blend_" .. base .. "_" .. blend .. "_" .. mode
    if color_cache[cache_key] then return color_cache[cache_key] end

    local base_r, base_g, base_b = reaper.ColorFromNative(base)
    local blend_r, blend_g, blend_b = reaper.ColorFromNative(blend)
    local result_r, result_g, result_b
    
    local function normalize(value) return value / 255.0 end
    local function denormalize(value) return math.floor(value * 255 + 0.5) end
    local function clamp(value) return math.max(0, math.min(255, value)) end

    local nb_r, nb_g, nb_b = normalize(base_r), normalize(base_g), normalize(base_b)
    local nbl_r, nbl_g, nbl_b = normalize(blend_r), normalize(blend_g), normalize(blend_b)

    if mode == 1 then 
        return blend
    elseif mode == 2 then -- Multiply
        result_r = denormalize(nb_r * nbl_r)
        result_g = denormalize(nb_g * nbl_g)
        result_b = denormalize(nb_b * nbl_b)
    elseif mode == 3 then -- Screen
        result_r = denormalize(1 - (1 - nb_r) * (1 - nbl_r))
        result_g = denormalize(1 - (1 - nb_g) * (1 - nbl_g))
        result_b = denormalize(1 - (1 - nb_b) * (1 - nbl_b))
    elseif mode == 4 then -- Overlay
        result_r = denormalize(nb_r < 0.5 and (2 * nb_r * nbl_r) or (1 - 2 * (1 - nb_r) * (1 - nbl_r)))
        result_g = denormalize(nb_g < 0.5 and (2 * nb_g * nbl_g) or (1 - 2 * (1 - nb_g) * (1 - nbl_g)))
        result_b = denormalize(nb_b < 0.5 and (2 * nb_b * nbl_b) or (1 - 2 * (1 - nb_b) * (1 - nbl_b)))
    elseif mode == 5 then -- Darken
        result_r = denormalize(math.min(nb_r, nbl_r))
        result_g = denormalize(math.min(nb_g, nbl_g))
        result_b = denormalize(math.min(nb_b, nbl_b))
    elseif mode == 6 then -- Lighten
        result_r = denormalize(math.max(nb_r, nbl_r))
        result_g = denormalize(math.max(nb_g, nbl_g))
        result_b = denormalize(math.max(nb_b, nbl_b))
    elseif mode == 7 then -- Color Dodge
        result_r = denormalize(nb_r == 0 and 0 or nbl_r == 1 and 1 or math.min(1, nb_r / (1 - nbl_r)))
        result_g = denormalize(nb_g == 0 and 0 or nbl_g == 1 and 1 or math.min(1, nb_g / (1 - nbl_g)))
        result_b = denormalize(nb_b == 0 and 0 or nbl_b == 1 and 1 or math.min(1, nb_b / (1 - nbl_b)))
    elseif mode == 8 then -- Color Burn
        result_r = denormalize(nb_r == 1 and 1 or nbl_r == 0 and 0 or 1 - math.min(1, (1 - nb_r) / nbl_r))
        result_g = denormalize(nb_g == 1 and 1 or nbl_g == 0 and 0 or 1 - math.min(1, (1 - nb_g) / nbl_g))
        result_b = denormalize(nb_b == 1 and 1 or nbl_b == 0 and 0 or 1 - math.min(1, (1 - nb_b) / nbl_b))
    elseif mode == 9 then -- Hard Light
        result_r = denormalize(nbl_r < 0.5 and (2 * nb_r * nbl_r) or (1 - 2 * (1 - nb_r) * (1 - nbl_r)))
        result_g = denormalize(nbl_g < 0.5 and (2 * nb_g * nbl_g) or (1 - 2 * (1 - nb_g) * (1 - nbl_g)))
        result_b = denormalize(nbl_b < 0.5 and (2 * nb_b * nbl_b) or (1 - 2 * (1 - nb_b) * (1 - nbl_b)))
    elseif mode == 10 then -- Soft Light
        local function softlight(a, b)
            if b < 0.5 then
                return 2 * a * b + a * a * (1 - 2 * b)
            else
                return 2 * a * (1 - b) + math.sqrt(a) * (2 * b - 1)
            end
        end
        result_r = denormalize(softlight(nb_r, nbl_r))
        result_g = denormalize(softlight(nb_g, nbl_g))
        result_b = denormalize(softlight(nb_b, nbl_b))
    end

    local result = reaper.ColorToNative(clamp(result_r), clamp(result_g), clamp(result_b))
    color_cache[cache_key] = result
    return result
end

function GetReaperMousePosition()
    local x, y = reaper.GetMousePosition()
    x, y = reaper.JS_Window_ScreenToClient(arrange, x, y)
    return x, y
end

function GetFolderBoundaries(track)
    if not track then return nil end
    if r.GetParentTrack(track) then return nil end
    
    local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
    if folder_depth ~= 1 then return nil end
    
    local track_idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
    local current_depth = 1
    local end_idx = track_idx
    local total_tracks = r.CountTracks(0)
    
    while current_depth > 0 and end_idx < total_tracks - 1 do
        end_idx = end_idx + 1
        local child_track = r.GetTrack(0, end_idx)
        if not child_track then break end
        
        local child_depth = r.GetMediaTrackInfo_Value(child_track, "I_FOLDERDEPTH")
        current_depth = current_depth + child_depth
    end
    
    return track_idx, end_idx
end

function GetMasterTrackColor()
    local master = r.GetMasterTrack(0)
    local color = r.GetTrackColor(master)
    
    if color == 0 and settings.use_custom_master_color then
        return settings.master_native_color
    end
    
    return color
end

local track_visibility_cache = nil
local track_visibility_cache_count = -1

local function InvalidateTrackVisibilityCache()
    track_visibility_cache = nil
    track_visibility_cache_count = -1
end

local function GetTrackVisibilityData()
    local track_count = r.CountTracks(0)
    if track_visibility_cache and track_visibility_cache_count == track_count then
        return track_visibility_cache
    end
    
    local data = {}
    for i = 0, track_count - 1 do
        local track = r.GetTrack(0, i)
        local _, track_name = r.GetTrackName(track)
        local depth = 0
        local parent = r.GetParentTrack(track)
        while parent do
            depth = depth + 1
            parent = r.GetParentTrack(parent)
        end
        
        local is_folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1
        local is_child = depth > 0 and not is_folder
        
        data[i] = {
            track = track,
            name = track_name,
            depth = depth,
            is_folder = is_folder,
            is_child = is_child
        }
    end
    
    track_visibility_cache = data
    track_visibility_cache_count = track_count
    return data
end

-- ---------------------------------------------------------------------------
-- Building blocks for the Settings pages (cards, label on the left).
-- They read and write exactly the same settings keys, with the same side
-- effects, as the radio buttons and sliders of 2.0.3 they replace.
-- ---------------------------------------------------------------------------

-- Switch row: label on the left, checkbox on the right. Flips settings[key]
-- like the old radio buttons did; returns true when clicked.
function SettingsToggleRow(label, key, tip, keys)
    SettingsUI.row(ctx, label, tip, keys or key)
    if r.ImGui_Checkbox(ctx, "##" .. key, settings[key]) then
        settings[key] = not settings[key]
        return true
    end
    return false
end

-- Checkbox with its caption after it, for several switches on one row
function SettingsInlineToggle(caption, key, first)
    if not first then r.ImGui_SameLine(ctx, 0, 14) end
    if r.ImGui_Checkbox(ctx, caption .. "##" .. key, settings[key]) then
        settings[key] = not settings[key]
        return true
    end
    return false
end

-- Slider row; is_int picks SliderInt. Returns true when the value moved.
function SettingsSliderRow(label, key, lo, hi, is_int, fmt, tip)
    SettingsUI.row(ctx, label, tip, key)
    local changed
    if is_int then
        changed, settings[key] = r.ImGui_SliderInt(ctx, "##" .. key, settings[key], lo, hi, fmt)
    else
        changed, settings[key] = r.ImGui_SliderDouble(ctx, "##" .. key, settings[key], lo, hi, fmt)
    end
    return changed
end

-- Minimum and maximum side by side on one row
function SettingsRangeRow(label, key_min, key_max, speed, lo, hi, is_int, fmt, tip)
    local w = SettingsUI.row(ctx, label, tip, { key_min, key_max })
    local half = (w - 24) / 2
    local drag = is_int and r.ImGui_DragInt or r.ImGui_DragDouble
    local changed, v
    r.ImGui_SetNextItemWidth(ctx, half)
    changed, v = drag(ctx, "##" .. key_min, settings[key_min], speed, lo, hi, fmt, r.ImGui_SliderFlags_AlwaysClamp())
    if changed then settings[key_min] = v end
    SettingsUI.after(ctx, "to")
    r.ImGui_SameLine(ctx, 0, 6)
    r.ImGui_SetNextItemWidth(ctx, half)
    changed, v = drag(ctx, "##" .. key_max, settings[key_max], speed, lo, hi, fmt, r.ImGui_SliderFlags_AlwaysClamp())
    if changed then settings[key_max] = v end
end

-- Text to look for, with a switch for upper and lower case
function SettingsSearchRow(label, key_text, key_case, tip)
    SettingsUI.row(ctx, label, tip, { key_text, key_case })
    r.ImGui_SetNextItemWidth(ctx, 190)
    local changed, text = r.ImGui_InputText(ctx, "##" .. key_text, settings[key_text])
    if changed then settings[key_text] = text end
    SettingsInlineToggle("Match case", key_case)
end

-- Color swatch; the stored color is RGBA with a full alpha
function SettingsColorRow(label, key, tip)
    SettingsUI.row(ctx, label, tip, key)
    local changed, rgb = r.ImGui_ColorEdit3(ctx, "##" .. key, (settings[key] >> 8) & 0xFFFFFF, r.ImGui_ColorEditFlags_NoInputs())
    if changed then settings[key] = ((rgb & 0xFFFFFF) << 8) | 0xFF end
end

-- Combo over a list of names; values (optional) are what gets stored, else the
-- index. fallback is shown when the stored value is none of them.
-- Uses the next item width. Returns true when something was picked.
function SettingsCombo(id, key, names, values, fallback)
    local cur = settings[key]
    local preview = fallback or ""
    for i, name in ipairs(names) do
        if (values and values[i] or i) == cur then preview = name end
    end
    local picked = false
    if r.ImGui_BeginCombo(ctx, "##" .. id, preview) then
        for i, name in ipairs(names) do
            local v = values and values[i] or i
            if r.ImGui_Selectable(ctx, name, cur == v) then
                settings[key] = v
                picked = true
            end
        end
        r.ImGui_EndCombo(ctx)
    end
    return picked
end

-- Width of a control placed after another one on the same row
function SettingsRestWidth(min_w)
    return math.max(min_w or 80, math.min(r.ImGui_GetContentRegionAvail(ctx), SettingsUI.CONTROL_W))
end

SETTINGS_NAME_LENGTHS = { "Full length", "Max 16 chars", "Max 32 chars", "Fixed length" }

-- Picks a preset of the shared list and shows its colors
function UseArrangePreset(id)
    if not id then return end
    settings.arrange_preset_id = id
    ArrangeColors.apply(settings, true)
end

function ArrangePresetRows(S, preset)
    local list = ArrangePresets.get()
    local function label(p)
        return (p.name ~= "" and p.name or "(no name)") .. (p.id == list.toggle_a and "  [A]" or "") .. (p.id == list.toggle_b and "  [B]" or "")
    end
    S.row(ctx, "Preset", "The same list as in TK Workbench, Arrange BG")
    local picked
    if r.ImGui_BeginCombo(ctx, "##arrange_preset", label(preset)) then
        for i, p in ipairs(list.presets) do
            r.ImGui_PushID(ctx, i)
            if r.ImGui_Selectable(ctx, label(p) .. "##arrange_pick", p.id == preset.id) then picked = p.id end
            r.ImGui_PopID(ctx)
        end
        r.ImGui_EndCombo(ctx)
    end

    S.row(ctx, "Name")
    r.ImGui_PushID(ctx, preset.id)
    local renamed, name = r.ImGui_InputText(ctx, "##arrange_name", preset.name)
    r.ImGui_PopID(ctx)
    if renamed then
        preset.name = name
        ArrangePresets.touch(preset)
    end

    S.row(ctx, "List")
    if r.ImGui_Button(ctx, "New##arrange_new") then picked = ArrangePresets.add() end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Adds a preset with the colors REAPER shows now") end
    r.ImGui_SameLine(ctx)
    r.ImGui_BeginDisabled(ctx, #list.presets < 2)
    if r.ImGui_Button(ctx, "Delete##arrange_delete") then
        if r.ShowMessageBox("Delete the preset \"" .. preset.name .. "\"?\n\nIt also disappears from TK Workbench.", "ReaDecorator", 4) == 6 then
            picked = ArrangePresets.delete(preset.id)
        end
    end
    r.ImGui_EndDisabled(ctx)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Make action##arrange_action") then
        local file = ArrangePresets.make_action(preset, script_path)
        r.ShowMessageBox(file and ("Added to the action list:\n\n" .. file .. "\n\nThe action keeps the colors the preset has now.")
            or "The action could not be written.", "ReaDecorator", 0)
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "An action for the toolbar that sets these colors") end

    S.row(ctx, "Switch A / B", "Two presets to switch between")
    if r.ImGui_Button(ctx, "Set as A##arrange_a") then ArrangePresets.set_toggle("a", preset.id) end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Set as B##arrange_b") then ArrangePresets.set_toggle("b", preset.id) end
    r.ImGui_SameLine(ctx)
    local target = ArrangePresets.toggle_target(preset.id)
    r.ImGui_BeginDisabled(ctx, not target)
    if r.ImGui_Button(ctx, "Switch##arrange_switch") and target then picked = target.id end
    r.ImGui_EndDisabled(ctx)

    S.row(ctx, "Also sets", "Off: these keep the colors of the theme")
    local tracks_clicked = r.ImGui_Checkbox(ctx, "Tracks##arrange_tracks", preset.apply_tracks)
    r.ImGui_SameLine(ctx, 0, 14)
    local grid_clicked = r.ImGui_Checkbox(ctx, "Grid lines##arrange_grid", preset.apply_grid)
    if tracks_clicked then preset.apply_tracks = not preset.apply_tracks end
    if grid_clicked then preset.apply_grid = not preset.apply_grid end
    if tracks_clicked or grid_clicked then
        ArrangePresets.touch(preset)
        ArrangeColors.apply(settings, true)
    end
    if ArrangePresets.failed then S.hint(ctx, "The list could not be saved. Is the disk full?") end

    UseArrangePreset(picked)
end

function ArrangePresetColorRows(S, preset)
    local function swatches(label, colors, on)
        S.row(ctx, label)
        r.ImGui_BeginDisabled(ctx, not on)
        for i, c in ipairs(colors) do
            if i > 1 then r.ImGui_SameLine(ctx, 0, 14) end
            local rgb = tonumber((preset.colors[c[1]]:gsub("[^%x]", "")), 16)
            local changed, new = r.ImGui_ColorEdit3(ctx, c[2] .. "##" .. c[1], rgb, r.ImGui_ColorEditFlags_NoInputs())
            if changed then
                preset.colors[c[1]] = string.format("#%06X", new & 0xFFFFFF)
                ArrangePresets.touch(preset)
                ArrangeColors.apply(settings, true)
            end
        end
        r.ImGui_EndDisabled(ctx)
    end
    r.ImGui_PushID(ctx, preset.id)
    swatches("Arrange", { { "col_arrangebg", "Background" } }, true)
    swatches("Tracks", { { "col_tr1_bg", "Odd" }, { "col_tr2_bg", "Even" } }, preset.apply_tracks)
    swatches("Selected tracks", { { "selcol_tr1_bg", "Odd" }, { "selcol_tr2_bg", "Even" } }, preset.apply_tracks)
    swatches("Track dividers", { { "col_tr1_divline", "Odd" }, { "col_tr2_divline", "Even" } }, preset.apply_tracks)
    swatches("Theme grid lines", { { "col_gridlines2", "Measure" }, { "col_gridlines3", "Beat" }, { "col_gridlines", "Sub" } }, preset.apply_grid)
    r.ImGui_PopID(ctx)
end

-- What the overlay works with now, for the report and the measurements over the arrange
function Measurements()
    local scale = screen_scale or 1
    -- (screen positions; top and bottom are the other way round on macOS)
    local _, _, area_top, _, area_bottom = r.JS_Window_GetClientRect(arrange)
    local view_height = math.abs(area_bottom - area_top)
    local tracks = r.CountTracks(0)
    local first, last = FindVisibleTrackRange(tracks, BOT - TOP)
    local m = { scale = ImGuiScale_saved or 1, screen_scale = scale, view_height = view_height, overlay_height = BOT - TOP - scroll_size,
        tracks = tracks, first = first, last = last, last_y = -1, last_h = -1 }
    if tracks > 0 then
        local track = r.GetTrack(0, tracks - 1)
        m.last_y = r.GetMediaTrackInfo_Value(track, "I_TCPY") / scale
        m.last_h = r.GetMediaTrackInfo_Value(track, "I_TCPH") / scale
    end
    return m
end

function ShowHelpPage(S)
    if S.begin_card(ctx, "Report a problem", "help_report") then
        S.row(ctx, "Report", "Reads versions, window positions and settings. It changes nothing and sends nothing")
        if r.ImGui_Button(ctx, (Report.text and "Make it again" or "Make report") .. "##help_make") then
            Report.text = Report.build({ section = Shared.section, guard_section = Shared.guard_section, version = SCRIPT_VERSION,
                measures = Report.measure_lines(Measurements()), settings = settings, defaults = default_settings })
            Report.copied = nil
        end
        if Report.text then
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Copy##help_copy") then
                r.ImGui_SetClipboardText(ctx, Report.text)
                Report.copied = true
            end
            if Report.copied then S.after(ctx, "Copied. Paste it in your forum post.") end
            r.ImGui_InputTextMultiline(ctx, "##help_text", Report.text, -1, 190, r.ImGui_InputTextFlags_ReadOnly())
        end
        S.hint(ctx, "Make it while the problem is there, copy it and paste it in the forum thread. Names of tracks, projects and folders of your computer are not in it.")
        S.end_card(ctx)
    end

    if S.begin_card(ctx, "Measurements", "help_measure") then
        S.row(ctx, "Show over the arrange", "Only until ReaDecorator stops")
        if r.ImGui_Checkbox(ctx, "##help_measure_on", Report.show or false) then Report.show = not Report.show end
        S.hint(ctx, "For labels, colors or lines at the wrong height, or missing lower down. The red and the green line belong together at the bottom of the arrange. Add a screenshot to your post.")
        S.end_card(ctx)
    end

    if S.begin_card(ctx, "This version", "help_version") then
        S.row(ctx, "What is new", "The window that opened after the update, with the old and new action names")
        if r.ImGui_Button(ctx, "Show##help_welcome") then Welcome.visible = true end
        S.end_card(ctx)
    end
end

-- Body of the selected Settings page (settings_tab holds the old tab number).
-- Drawn inside the page area of the Settings window.
function ShowSettingsPage()
        local S = SettingsUI

        if settings_tab == 1 then
        -- ═══════════════════════════════════════════════════════════════════
        -- LABELS - which tracks get a label, what it shows, look and place
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Labels", "track names over the arrange")

        if S.begin_card(ctx, "Show labels", "lbl_show") then
            S.row(ctx, "Tracks", "Which kinds of tracks get a name label",
                { "show_parent_tracks", "show_child_tracks", "show_normal_tracks" })
            if SettingsInlineToggle("Parent", "show_parent_tracks", true) then needs_font_update = CheckNeedsUpdate() end
            if SettingsInlineToggle("Child", "show_child_tracks") then needs_font_update = CheckNeedsUpdate() end
            if SettingsInlineToggle("Normal", "show_normal_tracks") then needs_font_update = CheckNeedsUpdate() end

            if SettingsToggleRow("Inherit parent", "show_parent_label", "Show the parent's name on its child tracks") then
                needs_font_update = CheckNeedsUpdate()
            end
            SettingsToggleRow("Hide selected", "text_hover_hide", "Hide the label of selected tracks")
            SettingsToggleRow("Hide on hover", "text_hover_enabled", "Hide a label while the mouse is over its track")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Extra info", "lbl_extra") then
            SettingsToggleRow("First FX", "show_first_fx", "Name of the first FX on the track")
            SettingsToggleRow("Info line", "show_info_line")

            S.row(ctx, "Track number", nil, { "show_track_numbers", "track_number_style" })
            if r.ImGui_Checkbox(ctx, "##show_track_numbers", settings.show_track_numbers) then
                settings.show_track_numbers = not settings.show_track_numbers
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.show_track_numbers)
            r.ImGui_SetNextItemWidth(ctx, 130)
            SettingsCombo("Number Style", "track_number_style", { "Before name", "After name" }, nil, "Above name")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Item lanes", "lbl_lanes") then
            SettingsToggleRow("Lane names", "show_lane_names", "Name of each fixed item lane, on that lane. Give names with REAPER's action: Track lanes: Rename lane under mouse")
            r.ImGui_BeginDisabled(ctx, not settings.show_lane_names)
            SettingsToggleRow("Only named lanes", "lane_names_only_named", "Skip the lanes that still have the name REAPER gave them: 1, 2, 3 or C1, C2")
            S.row(ctx, "Lane name position", nil, "lane_names_position")
            SettingsCombo("LaneNamePosition", "lane_names_position", { "Left", "Center", "Right" }, nil, "Right")
            SettingsSliderRow("Lane name size", "lane_names_size", 8, 32, true, "%d px", "Gets smaller by itself on low lanes")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Status dots", "lbl_dots") then
            SettingsToggleRow("Status dots", "show_status_dots", "Small dots for record arm, solo and mute")

            r.ImGui_BeginDisabled(ctx, not settings.show_status_dots)
            settings.status_dot_arm_color = (settings.status_dot_arm_color & 0xFFFFFF00) | 0xFF
            settings.status_dot_solo_color = (settings.status_dot_solo_color & 0xFFFFFF00) | 0xFF
            settings.status_dot_mute_color = (settings.status_dot_mute_color & 0xFFFFFF00) | 0xFF
            local status_dot_color_flags = r.ImGui_ColorEditFlags_NoInputs()
            S.row(ctx, "Colors", nil, { "status_dot_arm_color", "status_dot_solo_color", "status_dot_mute_color" })
            local color_changed, new_color = r.ImGui_ColorEdit3(ctx, "Arm##StatusDotArm", (settings.status_dot_arm_color >> 8) & 0xFFFFFF, status_dot_color_flags)
            if color_changed then settings.status_dot_arm_color = ((new_color & 0xFFFFFF) << 8) | 0xFF end
            r.ImGui_SameLine(ctx, 0, 14)
            color_changed, new_color = r.ImGui_ColorEdit3(ctx, "Solo##StatusDotSolo", (settings.status_dot_solo_color >> 8) & 0xFFFFFF, status_dot_color_flags)
            if color_changed then settings.status_dot_solo_color = ((new_color & 0xFFFFFF) << 8) | 0xFF end
            r.ImGui_SameLine(ctx, 0, 14)
            color_changed, new_color = r.ImGui_ColorEdit3(ctx, "Mute##StatusDotMute", (settings.status_dot_mute_color >> 8) & 0xFFFFFF, status_dot_color_flags)
            if color_changed then settings.status_dot_mute_color = ((new_color & 0xFFFFFF) << 8) | 0xFF end
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Text", "lbl_text") then
            S.row(ctx, "Font", nil, { "font_name", "selected_font", "use_system_fonts" })
            if r.ImGui_BeginCombo(ctx, "##Font", GetActiveFontName(), r.ImGui_ComboFlags_HeightLargest()) then
                local sys_changed
                sys_changed, settings.use_system_fonts = r.ImGui_Checkbox(ctx, "System Fonts", settings.use_system_fonts)
                if sys_changed and settings.use_system_fonts and not GetSystemFontList() then
                    ScanSystemFonts()
                end
                if settings.use_system_fonts then
                    r.ImGui_SameLine(ctx)
                    if r.ImGui_SmallButton(ctx, "Rescan") then
                        ScanSystemFonts()
                    end
                    r.ImGui_SetNextItemWidth(ctx, -1)
                    local _, search = r.ImGui_InputTextWithHint(ctx, "##FontSearch", "Search...", system_fonts.search)
                    system_fonts.search = search
                    local needle = search:lower()
                    local list = GetSystemFontList()
                    if r.ImGui_BeginChild(ctx, "##SystemFontList", 0, 250) then
                        if not list then
                            r.ImGui_TextDisabled(ctx, "No fonts found - try Rescan")
                        else
                            for _, font_name in ipairs(list) do
                                if needle == "" or font_name:lower():find(needle, 1, true) then
                                    if r.ImGui_Selectable(ctx, font_name, settings.font_name == font_name) then
                                        settings.font_name = font_name
                                        r.ImGui_CloseCurrentPopup(ctx)
                                    end
                                end
                            end
                        end
                        r.ImGui_EndChild(ctx)
                    end
                else
                    for i, font_name in ipairs(fonts) do
                        if r.ImGui_Selectable(ctx, font_name, settings.selected_font == i) then
                            settings.selected_font = i
                        end
                    end
                end
                r.ImGui_EndCombo(ctx)
            end

            S.row(ctx, "Size", nil, "text_size")
            local size_names = {}
            for i, size in ipairs(text_sizes) do size_names[i] = tostring(size) end
            if SettingsCombo("Size", "text_size", size_names, text_sizes, tostring(settings.text_size)) then
                needs_font_update = true
            end

            if SettingsToggleRow("Bold", "font_bold", "Draw the labels in the bold version of the font") then
                needs_font_update = true
            end

            S.row(ctx, "Color", nil, "color_mode")
            SettingsCombo("Color", "color_mode", color_modes)
            SettingsSliderRow("Opacity", "text_opacity", 0.0, 1.0)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Label background", "lbl_bg") then
            SettingsToggleRow("Background", "show_label", "A box behind the label")
            if settings.show_label then
                SettingsSliderRow("Opacity", "label_alpha", 0.0, 1.0)
                S.row(ctx, "Color", nil, "label_color_mode")
                SettingsCombo("LabelColor", "label_color_mode", color_modes)
                SettingsSliderRow("Height", "label_height_padding", 0, 10, true)
            end

            SettingsToggleRow("Border", "label_border", "A line around the label")
            r.ImGui_BeginDisabled(ctx, not settings.label_border)
            SettingsSliderRow("Border thickness", "label_border_thickness", 0.5, 4.0)
            SettingsSliderRow("Border opacity", "label_border_opacity", 0.0, 1.0)
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Name length", "lbl_length") then
            S.row(ctx, "Track name", nil, { "track_name_length", "fixed_label_length" })
            r.ImGui_SetNextItemWidth(ctx, 140)
            SettingsCombo("Track name length", "track_name_length", SETTINGS_NAME_LENGTHS, nil, "Fixed length")
            if settings.track_name_length == 4 then
                r.ImGui_SameLine(ctx, 0, 8)
                r.ImGui_SetNextItemWidth(ctx, 90)
                local changed, new_length = r.ImGui_InputInt(ctx, "##FixedLength", settings.fixed_label_length)
                if changed then
                    settings.fixed_label_length = math.max(1, math.min(100, new_length))
                end
                S.after(ctx, "chars")
            end

            S.row(ctx, "FX name", nil, { "fx_name_length", "fx_fixed_label_length" })
            r.ImGui_SetNextItemWidth(ctx, 140)
            SettingsCombo("FX name length", "fx_name_length", SETTINGS_NAME_LENGTHS, nil, "Fixed length")
            if settings.fx_name_length == 4 then
                r.ImGui_SameLine(ctx, 0, 8)
                r.ImGui_SetNextItemWidth(ctx, 90)
                local changed, new_fx_length = r.ImGui_InputInt(ctx, "##FixedFXLength", settings.fx_fixed_label_length)
                if changed then
                    settings.fx_fixed_label_length = math.max(1, math.min(100, new_fx_length))
                end
                S.after(ctx, "chars")
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Position", "lbl_pos") then
            S.row(ctx, "Center", "Center the label in the arrange", { "text_centered", "auto_center" })
            if r.ImGui_Checkbox(ctx, "##text_centered", settings.text_centered) then
                settings.text_centered = not settings.text_centered
                settings.auto_center = settings.text_centered
                if settings.text_centered then
                    settings.right_align = false
                end
            end
            r.ImGui_BeginDisabled(ctx, settings.text_centered)
            SettingsToggleRow("Right align", "right_align")
            SettingsSliderRow("Horizontal offset", "horizontal_offset", 0, RIGHT - LEFT, true, "%d px")
            r.ImGui_EndDisabled(ctx)
            SettingsSliderRow("Vertical offset", "vertical_offset", -50, 50, true, "%d px")
            S.end_card(ctx)
        end

        elseif settings_tab == 2 then
        -- ═══════════════════════════════════════════════════════════════════
        -- COLORS - track colours, folders, master, borders
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Colors", "track colours over the arrange")

        if S.begin_card(ctx, "Track colors", "col_tracks") then
            if SettingsToggleRow("Track colors", "show_track_colors", "Tint each track with its own colour") then
                needs_font_update = true
            end
            S.row(ctx, "Color on", "Which kinds of tracks get tinted",
                { "show_parent_colors", "show_child_colors", "show_normal_colors" })
            if SettingsInlineToggle("Parent", "show_parent_colors", true) then needs_font_update = CheckTrackColorUpdate() end
            if SettingsInlineToggle("Child", "show_child_colors") then needs_font_update = CheckTrackColorUpdate() end
            if SettingsInlineToggle("Normal", "show_normal_colors") then needs_font_update = CheckTrackColorUpdate() end

            S.row(ctx, "Blend mode", nil, "blend_mode")
            SettingsCombo("Blend Mode", "blend_mode", blend_modes)
            if settings.show_track_colors and not settings.gradient_enabled then
                SettingsSliderRow("Intensity", "overlay_alpha", 0.0, 1.0)
            end
            SettingsToggleRow("Recording", "show_record_color", "Recording tracks get the record colour")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Gradient", "col_gradient") then
            S.row(ctx, "Gradient", "Fade the colour out across the track", { "gradient_enabled", "gradient_direction" })
            if r.ImGui_Checkbox(ctx, "##gradient_enabled", settings.gradient_enabled) then
                settings.gradient_enabled = not settings.gradient_enabled
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_SetNextItemWidth(ctx, 130)
            SettingsCombo("Gradient Direction", "gradient_direction", { "Horizontal", "Vertical" }, nil, "Vertical")
            if settings.show_track_colors and settings.gradient_enabled then
                if SettingsSliderRow("Start", "gradient_start_alpha", 0.0, 1.0) then UpdateGradientAlphaCache() end
                if SettingsSliderRow("End", "gradient_end_alpha", 0.0, 1.0) then UpdateGradientAlphaCache() end
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Folders", "col_folders") then
            SettingsToggleRow("Darker parent", "darker_parent_tracks", "Folder tracks get a darker shade")
            SettingsToggleRow("Darker nested", "nested_parents_darker", "Nested folders get darker too")
            if settings.show_track_colors and settings.darker_parent_tracks then
                SettingsSliderRow("Parent darkness", "parent_darkness", 0.1, 1.0)
                SettingsSliderRow("Parent opacity", "darker_parent_opacity", 0.0, 1.0)
            end
            if SettingsToggleRow("Inherit color", "inherit_parent_color", "Child tracks take their parent's colour") then
                if settings.inherit_parent_color then
                    settings.deep_inherit_color = false
                end
            end
            if SettingsToggleRow("Deep inherit", "deep_inherit_color", "Child tracks take the colour of the top folder") then
                if settings.deep_inherit_color then
                    settings.inherit_parent_color = false
                end
            end
            SettingsToggleRow("Gradual", "color_gradient_enabled", "Each child track a little lighter than the one above")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Track shade", "col_track_shade") then
            TrackShade.card(ctx, S)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Master track", "col_master") then
            S.row(ctx, "Own color", "Give the master track a colour of its own",
                { "use_custom_master_color", "master_track_color" })
            if r.ImGui_Checkbox(ctx, "##use_custom_master_color", settings.use_custom_master_color) then
                settings.use_custom_master_color = not settings.use_custom_master_color
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.use_custom_master_color)
            if r.ImGui_ColorButton(ctx, "##MasterColor", settings.master_track_color) then
                r.ImGui_OpenPopup(ctx, "MasterColorPopup")
            end
            r.ImGui_EndDisabled(ctx)
            if r.ImGui_BeginPopup(ctx, "MasterColorPopup") then
                local changed, new_color = r.ImGui_ColorEdit4(ctx, "Master Color", settings.master_track_color)
                if changed then settings.master_track_color = new_color end
                r.ImGui_EndPopup(ctx)
            end

            r.ImGui_BeginDisabled(ctx, not settings.use_custom_master_color)
            SettingsToggleRow("Gradient", "master_gradient_enabled")
            SettingsToggleRow("Fill master gap", "fill_master_gap", "Colour the gap between the master and the first track")
            r.ImGui_EndDisabled(ctx)

            if settings.show_track_colors and settings.use_custom_master_color then
                if not settings.master_gradient_enabled then
                    SettingsSliderRow("Intensity", "master_overlay_alpha", 0.0, 1.0)
                end
                if settings.master_gradient_enabled then
                    SettingsSliderRow("Gradient start", "master_gradient_start_alpha", 0.0, 1.0)
                    SettingsSliderRow("Gradient end", "master_gradient_end_alpha", 0.0, 1.0)
                end
                if settings.fill_master_gap then
                    SettingsSliderRow("Gap track BG match", "master_gap_track_bg_opacity", 0.0, 1.0)
                end
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Borders", "col_borders") then
            S.row(ctx, "Folder border", "A line around each folder",
                { "folder_border", "folder_border_left", "folder_border_right", "folder_border_top", "folder_border_bottom" })
            if r.ImGui_Checkbox(ctx, "##folder_border", settings.folder_border) then
                settings.folder_border = not settings.folder_border
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.folder_border)
            r.ImGui_SetNextItemWidth(ctx, 130)
            if r.ImGui_BeginCombo(ctx, "##Folder Border Options", "Sides") then
                local clicked, new_state = r.ImGui_Checkbox(ctx, "All Borders",
                    settings.folder_border_left and
                    settings.folder_border_right and
                    settings.folder_border_top and
                    settings.folder_border_bottom)
                if clicked then
                    settings.folder_border_left = new_state
                    settings.folder_border_right = new_state
                    settings.folder_border_top = new_state
                    settings.folder_border_bottom = new_state
                end
                clicked, settings.folder_border_left = r.ImGui_Checkbox(ctx, "Left Border", settings.folder_border_left)
                clicked, settings.folder_border_right = r.ImGui_Checkbox(ctx, "Right Border", settings.folder_border_right)
                clicked, settings.folder_border_top = r.ImGui_Checkbox(ctx, "Top Border", settings.folder_border_top)
                clicked, settings.folder_border_bottom = r.ImGui_Checkbox(ctx, "Bottom Border", settings.folder_border_bottom)
                r.ImGui_EndCombo(ctx)
            end
            r.ImGui_EndDisabled(ctx)

            S.row(ctx, "Track border", "A line around each track",
                { "track_border", "track_border_left", "track_border_right", "track_border_top", "track_border_bottom" })
            if r.ImGui_Checkbox(ctx, "##track_border", settings.track_border) then
                settings.track_border = not settings.track_border
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.track_border)
            r.ImGui_SetNextItemWidth(ctx, 130)
            if r.ImGui_BeginCombo(ctx, "##Track Border Options", "Sides") then
                local clicked, new_state = r.ImGui_Checkbox(ctx, "All Borders",
                    settings.track_border_left and
                    settings.track_border_right and
                    settings.track_border_top and
                    settings.track_border_bottom)
                if clicked then
                    settings.track_border_left = new_state
                    settings.track_border_right = new_state
                    settings.track_border_top = new_state
                    settings.track_border_bottom = new_state
                end
                clicked, settings.track_border_left = r.ImGui_Checkbox(ctx, "Left Border", settings.track_border_left)
                clicked, settings.track_border_right = r.ImGui_Checkbox(ctx, "Right Border", settings.track_border_right)
                clicked, settings.track_border_top = r.ImGui_Checkbox(ctx, "Top Border", settings.track_border_top)
                clicked, settings.track_border_bottom = r.ImGui_Checkbox(ctx, "Bottom Border", settings.track_border_bottom)
                r.ImGui_EndCombo(ctx)
            end
            r.ImGui_EndDisabled(ctx)

            if settings.show_track_colors and ((settings.folder_border and settings.show_parent_colors) or
                (settings.track_border and settings.show_normal_colors)) then
                SettingsSliderRow("Thickness", "border_thickness", 1, 20.0)
                SettingsSliderRow("Opacity", "border_opacity", 0.0, 1.0)
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Envelope lanes", "col_env") then
            SettingsToggleRow("Envelope color", "show_envelope_colors", "Tint envelope lanes with the track colour")
            if settings.show_track_colors and settings.show_envelope_colors then
                SettingsSliderRow("Intensity", "envelope_color_intensity", 0.0, 1.0)
            end
            S.end_card(ctx)
        end

        elseif settings_tab == 7 then
        -- ═══════════════════════════════════════════════════════════════════
        -- ENVELOPES - names and point values on envelope lanes
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Envelopes", "names and point values on envelope lanes")

        if S.begin_card(ctx, "Envelope labels", "env_labels") then
            SettingsToggleRow("Envelope names", "show_envelope_names")
            SettingsToggleRow("Point values", "show_envelope_point_values", "Show the value of each envelope point")
            r.ImGui_BeginDisabled(ctx, not settings.show_envelope_point_values)
            S.row(ctx, "Show values of", nil, { "envelope_values_visible_mode", "show_envelope_point_values_selected_only" })
            local visibility_label = settings.envelope_values_visible_mode == 2 and "Selected Points" or settings.envelope_values_visible_mode == 3 and "Selected Env/AI" or "All Points"
            if r.ImGui_BeginCombo(ctx, "##EnvValueVisibility", visibility_label) then
                if r.ImGui_Selectable(ctx, "All Points", settings.envelope_values_visible_mode == 1) then
                    settings.envelope_values_visible_mode = 1
                    settings.show_envelope_point_values_selected_only = false
                end
                if r.ImGui_Selectable(ctx, "Selected Points", settings.envelope_values_visible_mode == 2) then
                    settings.envelope_values_visible_mode = 2
                    settings.show_envelope_point_values_selected_only = true
                end
                if r.ImGui_Selectable(ctx, "Selected Env/AI", settings.envelope_values_visible_mode == 3) then
                    settings.envelope_values_visible_mode = 3
                    settings.show_envelope_point_values_selected_only = false
                end
                r.ImGui_EndCombo(ctx)
            end
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Text", "env_text") then
            SettingsSliderRow("Opacity", "envelope_text_opacity", 0.0, 1.0)

            S.row(ctx, "Custom color", nil, { "envelope_text_custom_color", "envelope_text_color" })
            if r.ImGui_Checkbox(ctx, "##envelope_text_custom_color", settings.envelope_text_custom_color) then
                settings.envelope_text_custom_color = not settings.envelope_text_custom_color
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.envelope_text_custom_color)
            if r.ImGui_ColorButton(ctx, "##EnvTextColorButton", settings.envelope_text_color) then
                r.ImGui_OpenPopup(ctx, "EnvTextColorPicker")
            end
            if r.ImGui_BeginPopup(ctx, "EnvTextColorPicker") then
                local changed
                changed, settings.envelope_text_color = r.ImGui_ColorPicker4(ctx, "##EnvTextColor", settings.envelope_text_color)
                r.ImGui_EndPopup(ctx)
            end
            r.ImGui_EndDisabled(ctx)

            SettingsSliderRow("Point value size", "envelope_point_text_size", 6, 24, true)
            S.row(ctx, "Format", "Smart: units where known. Raw: the plain number. Compact: short form", "envelope_value_format_mode")
            SettingsCombo("EnvValueFormat", "envelope_value_format_mode", { "Smart", "Raw", "Compact" }, nil, "Smart")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Value display", "env_values") then
            S.row(ctx, "Background", "A box behind each value",
                { "envelope_value_bg_enabled", "envelope_value_bg_color", "envelope_value_bg_opacity" })
            if r.ImGui_Checkbox(ctx, "##envelope_value_bg_enabled", settings.envelope_value_bg_enabled) then
                settings.envelope_value_bg_enabled = not settings.envelope_value_bg_enabled
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.envelope_value_bg_enabled)
            if r.ImGui_ColorButton(ctx, "##EnvValueBgColorButton", settings.envelope_value_bg_color) then
                r.ImGui_OpenPopup(ctx, "EnvValueBgColorPicker")
            end
            if r.ImGui_BeginPopup(ctx, "EnvValueBgColorPicker") then
                local changed
                changed, settings.envelope_value_bg_color = r.ImGui_ColorPicker4(ctx, "##EnvValueBgColor", settings.envelope_value_bg_color)
                r.ImGui_EndPopup(ctx)
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_SetNextItemWidth(ctx, SettingsRestWidth(80) - 60)
            local changed
            changed, settings.envelope_value_bg_opacity = r.ImGui_SliderDouble(ctx, "##EnvValueBgOpacity", settings.envelope_value_bg_opacity, 0.0, 1.0)
            r.ImGui_EndDisabled(ctx)

            SettingsToggleRow("Connector lines", "envelope_value_connector_lines", "A line from each value to its point")
            SettingsSliderRow("Max labels", "envelope_max_labels_per_lane", 1, 200, true, nil, "Most values drawn on one lane")
            SettingsSliderRow("Zoom threshold", "envelope_value_zoom_threshold", 0.0, 400.0, false, nil, "Values show once you zoom in this far")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Automation items", "env_ai") then
            S.row(ctx, "Own text color", "Values inside automation items get a colour of their own",
                { "automation_item_text_differentiate", "automation_item_text_custom_color", "automation_item_text_color" })
            if r.ImGui_Checkbox(ctx, "##automation_item_text_differentiate", settings.automation_item_text_differentiate) then
                settings.automation_item_text_differentiate = not settings.automation_item_text_differentiate
                settings.automation_item_text_custom_color = settings.automation_item_text_differentiate
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.automation_item_text_differentiate)
            if r.ImGui_ColorButton(ctx, "##AITextColorButton", settings.automation_item_text_color) then
                r.ImGui_OpenPopup(ctx, "AITextColorPicker")
            end
            if r.ImGui_BeginPopup(ctx, "AITextColorPicker") then
                local changed
                changed, settings.automation_item_text_color = r.ImGui_ColorPicker4(ctx, "##AITextColor", settings.automation_item_text_color)
                r.ImGui_EndPopup(ctx)
            end
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        elseif settings_tab == 4 then
        -- ═══════════════════════════════════════════════════════════════════
        -- ICONS - track icons, freeze icon, icon browser
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Icons", "click an icon to put it on the selected tracks")

        if S.begin_card(ctx, "Track icons", "ico_tracks") then
            SettingsToggleRow("Show icons", "show_track_icons")
            SettingsToggleRow("Use TCP icons", "use_tcp_icons", "TCP icons come first and are kept in sync")

            S.row(ctx, "Selected tracks")
            if r.ImGui_Button(ctx, "Clear icons") then
                for i = 0, r.CountSelectedTracks(0) - 1 do
                    local track = r.GetSelectedTrack(0, i)
                    track_icon_manager.ClearTrackIcon(track, settings.use_tcp_icons)
                end
            end
            if settings.use_tcp_icons then
                r.ImGui_SameLine(ctx, 0, 6)
                if r.ImGui_Button(ctx, "Sync TCP") then
                    local synced, cleared = track_icon_manager.SyncFromTCP()
                end
                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_SetTooltip(ctx, "Make the overlay icons match the TCP icons")
                end
            end

            SettingsSliderRow("Size", "icon_size", 12, 64, true, "%d px")
            SettingsToggleRow("Keep proportions", "icon_keep_ratio", "Size is the height, the width follows the picture. Off: every icon is drawn square")
            SettingsSliderRow("Spacing", "icon_spacing", 0, 40, true, "%d px")
            SettingsSliderRow("Opacity", "icon_opacity", 0.0, 1.0)
            S.row(ctx, "Position", nil, "icon_position")
            local pos = S.segmented(ctx, "icon_position", { "Left", "Right" }, settings.icon_position)
            if pos == 1 then settings.icon_position = 1 end
            if pos == 2 then settings.icon_position = 2 end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Freeze icon", "ico_freeze") then
            SettingsToggleRow("Freeze icon", "show_freeze_icon", "Show a freeze icon on frozen tracks")
            if settings.show_freeze_icon then
                SettingsToggleRow("Without name", "freeze_icon_without_name", "Also on tracks whose name is not shown. The icon then stands where the name would begin")
                S.row(ctx, "Free position", "Drag the freeze icon anywhere over the track")
                if r.ImGui_Checkbox(ctx, "##freeze_icon_free_position", settings.freeze_icon_free_position) then
                    settings.freeze_icon_free_position = not settings.freeze_icon_free_position
                    if not settings.freeze_icon_free_position then
                        settings.freeze_icon_lock_position = false
                        settings.freeze_icon_offset_x = 0
                        settings.freeze_icon_offset_y = 0
                    end
                end

                if settings.freeze_icon_free_position then
                    r.ImGui_SameLine(ctx, 0, 10)
                    local lock_label = settings.freeze_icon_lock_position and "Unlock" or "Lock"
                    if r.ImGui_Button(ctx, lock_label .. "##freeze_lock", 70) then
                        settings.freeze_icon_lock_position = not settings.freeze_icon_lock_position
                        if settings.freeze_icon_lock_position then
                            settings.freeze_icon_locked_x = LEFT + 50 + settings.freeze_icon_offset_x
                            local freeze_icon_scale = 0.65
                            local icon_size = settings.icon_size * freeze_icon_scale
                            local track_count = r.CountTracks(0)
                            for i = 0, track_count - 1 do
                                local track = r.GetTrack(0, i)
                                if IsTrackFrozen(track) then
                                    local track_h = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
                                    local center_offset = (track_h * 0.5) - (icon_size * 0.5)
                                    settings.freeze_icon_locked_y = center_offset + settings.freeze_icon_offset_y
                                    break
                                end
                            end
                        end
                        SaveSettings()
                    end
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, settings.freeze_icon_lock_position and "Unlock the position so you can drag it" or "Lock the current position")
                    end

                    r.ImGui_SameLine(ctx, 0, 6)
                    if r.ImGui_Button(ctx, "Reset##freeze_reset", 70) then
                        settings.freeze_icon_offset_x = 0
                        settings.freeze_icon_offset_y = 0
                        settings.freeze_icon_lock_position = false
                        settings.freeze_icon_locked_x = nil
                        settings.freeze_icon_locked_y = nil
                        SaveSettings()
                    end
                    if r.ImGui_IsItemHovered(ctx) then
                        r.ImGui_SetTooltip(ctx, "Put the freeze icon back in its standard place")
                    end
                end
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Track notes", "ico_note") then
            SettingsToggleRow("Note icon", "show_note_icon", "Show an icon next to the name of tracks that have a note: from TK Notes, TK Workbench, TK Theme Bit or REAPER's own track notes")
            if settings.show_note_icon then
                SettingsSliderRow("Icon size", "note_icon_size", 8, 48, true, "%d px")
                SettingsColorRow("Icon color", "note_icon_color")
            end
            SettingsToggleRow("Note text", "show_note_text", "Show the start of the note on the track")
            if settings.show_note_text then
                S.row(ctx, "Place", "Below: under the name, only when the track is high enough. Beside: on the same row as the name. Without a name the icon takes its place", "note_text_place")
                local place = S.segmented(ctx, "note_text_place", { "Below", "Beside" }, settings.note_text_place)
                if place == 1 or place == 2 then settings.note_text_place = place end
                if settings.note_text_place == 1 then
                    SettingsSliderRow("Lines", "note_text_lines", 1, 20, true, "%d", "At most; as many as fit in the height of the track")
                end
                SettingsSliderRow("Length", "note_text_length", 10, 200, true, "%d", "Characters per line")
                SettingsSliderRow("Text size", "note_text_size", 8, 32, true, "%d px")
                SettingsColorRow("Text color", "note_text_color")
            end
            if settings.show_note_icon or settings.show_note_text then
                SettingsToggleRow("Without name", "note_icon_without_name", "Also on tracks whose name is not shown. The note then stands where the name would be")
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Icon browser", "ico_browser") then
            S.row(ctx, "Source")
            local modes = { "icons", "track_icons", "images" }
            local active = 1
            for i, m in ipairs(modes) do
                if track_icon_browser.browse_mode == m then active = i end
            end
            local src = S.segmented(ctx, "icon_source", { "Toolbar", "Track icons", "Custom" }, active)
            if src == 1 then
                if track_icon_browser.browse_mode ~= "icons" then
                    track_icon_browser.SetBrowseMode("icons")
                end
            elseif src == 2 then
                if track_icon_browser.browse_mode ~= "track_icons" then
                    track_icon_browser.SetBrowseMode("track_icons")
                end
            elseif src == 3 then
                if track_icon_browser.browse_mode ~= "images" then
                    track_icon_browser.SetBrowseMode("images", track_icon_browser.custom_image_folder)
                end
            end

            if track_icon_browser.browse_mode == "icons" then
                S.row(ctx, "Scale")
                local scales = { 100, 150, 200 }
                local cur = 0
                for i, sc in ipairs(scales) do
                    if track_icon_browser.icon_scale == sc then cur = i end
                end
                local pick = S.segmented(ctx, "icon_scale", { "100%", "150%", "200%" }, cur)
                if pick and track_icon_browser.icon_scale ~= scales[pick] then
                    track_icon_browser.icon_scale = scales[pick]
                    track_icon_browser.ReloadIcons()
                end
            elseif track_icon_browser.browse_mode == "track_icons" then
                if not track_icon_browser.track_icons_subfolders or #track_icon_browser.track_icons_subfolders == 0 then
                    track_icon_browser.LoadTrackIconsSubfolders()
                end
                S.row(ctx, "Folder")
                if r.ImGui_BeginCombo(ctx, "##SubfolderCombo", track_icon_browser.track_icons_subfolder) then
                    for _, subfolder in ipairs(track_icon_browser.track_icons_subfolders) do
                        if r.ImGui_Selectable(ctx, subfolder, track_icon_browser.track_icons_subfolder == subfolder) then
                            track_icon_browser.SetTrackIconsSubfolder(subfolder)
                        end
                    end
                    r.ImGui_EndCombo(ctx)
                end
            else
                S.row(ctx, "Folder")
                if r.ImGui_Button(ctx, "Select folder...") then
                    folder_browser_path = track_icon_browser.custom_image_folder ~= "" and track_icon_browser.custom_image_folder or ""
                    folder_browser_open = true
                    r.ImGui_OpenPopup(ctx, "TK FOLDER BROWSER##FolderBrowser")
                end

                local selected = DrawFolderBrowserPopup(ctx)
                if selected then
                    track_icon_browser.custom_image_folder = selected
                    track_icon_browser.SaveLastImageFolder()
                    track_icon_browser.ReloadIcons()
                end
                if track_icon_browser.custom_image_folder ~= "" then
                    S.after(ctx, track_icon_browser.custom_image_folder)
                end
            end

            S.row(ctx, "Search")
            local rv
            rv, track_icon_browser.search_text = r.ImGui_InputTextWithHint(ctx, "##IconSearch", "Search...", track_icon_browser.search_text)
            if rv then
                track_icon_browser.FilterIcons()
            end
            S.after(ctx, string.format("%d icons", #track_icon_browser.filtered_icons))
            S.end_card(ctx)
        end

        if #track_icon_browser.icons == 0 then
            if track_icon_browser.browse_mode == "images" and track_icon_browser.custom_image_folder == "" then
                track_icon_browser.LoadLastImageFolder()
            elseif track_icon_browser.browse_mode == "track_icons" then
                if #track_icon_browser.track_icons_subfolders == 0 then
                    track_icon_browser.LoadTrackIconsSubfolders()
                end
            end
            track_icon_browser.LoadIcons()
            track_icon_browser.FilterIcons()
        end

        -- the grid takes the rest of the page (the page scrolls when that is little)
        local _, avail_height = r.ImGui_GetContentRegionAvail(ctx)
        local available_height = math.max(180, avail_height - 2)

        if r.ImGui_BeginChild(ctx, "EmbeddedIconGrid", 0, available_height, 1) then
            -- measure the real button width from the style (the Settings look pads
            -- buttons more than ImGui's default), and leave room for the scrollbar
            local child_width = r.ImGui_GetContentRegionAvail(ctx)
            local icon_display_size = 32
            local icon_spacing = 4
            local frame_padding, frame_padding_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding())
            local button_size = icon_display_size + (frame_padding * 2)
            local cell_size = button_size + icon_spacing
            local scrollbar_width = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize()) + 2
            local usable_width = child_width - scrollbar_width + icon_spacing
            local columns = math.floor(usable_width / cell_size)
            if columns < 1 then columns = 1 end

            -- ReaImGui frees an image that was not drawn for a frame, and a new image
            -- can get its address (ValidatePtr then still passes). So a cached image is
            -- only trusted when it was drawn (or made) in this or the previous frame of
            -- this context; otherwise it is loaded again when it scrolls into view.
            local frame = r.ImGui_GetFrameCount(ctx)
            track_icon_browser.image_frame = track_icon_browser.image_frame or {}
            local image_frame = track_icon_browser.image_frame

            for idx, icon in ipairs(track_icon_browser.filtered_icons) do
                local col = (idx - 1) % columns

                if col > 0 then
                    r.ImGui_SameLine(ctx, nil, icon_spacing)
                end

                local cache_key = icon.path
                local seen = image_frame[cache_key]
                if track_icon_browser.image_cache[cache_key] and seen ~= frame and seen ~= frame - 1 then
                    track_icon_browser.image_cache[cache_key] = nil
                end
                local has_image = track_icon_browser.image_cache[cache_key] and
                                r.ImGui_ValidatePtr(track_icon_browser.image_cache[cache_key], 'ImGui_Image*')

                if has_image then
                    image_frame[cache_key] = frame
                    local uv_u2 = (track_icon_browser.browse_mode == "icons") and 0.33 or 1.0

                    local picture = track_icon_browser.image_cache[cache_key]
                    local shape = settings.icon_keep_ratio and IconShape(cache_key, picture) or 1
                    local picked
                    if shape == 1 then
                        picked = r.ImGui_ImageButton(ctx, "##embicon" .. idx, picture,
                            icon_display_size, icon_display_size, 0, 0, uv_u2, 1)
                    else
                        -- not square: the same button, with the whole picture fitted in it
                        picked = r.ImGui_Button(ctx, "##embicon" .. idx, button_size, icon_display_size + (frame_padding_y or frame_padding) * 2)
                        local x1, y1 = r.ImGui_GetItemRectMin(ctx)
                        local x2, y2 = r.ImGui_GetItemRectMax(ctx)
                        local half_w = icon_display_size * math.min(shape, 1) / 2
                        local half_h = icon_display_size / math.max(shape, 1) / 2
                        local mid_x, mid_y = (x1 + x2) / 2, (y1 + y2) / 2
                        r.ImGui_DrawList_AddImage(r.ImGui_GetWindowDrawList(ctx), picture,
                            mid_x - half_w, mid_y - half_h, mid_x + half_w, mid_y + half_h, 0, 0, uv_u2, 1)
                    end
                    if picked then
                        for i = 0, r.CountSelectedTracks(0) - 1 do
                            local track = r.GetSelectedTrack(0, i)
                            if track then
                                track_icon_manager.SetTrackIcon(track, icon.path, settings.use_tcp_icons)
                            end
                        end
                    end
                else
                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x404040FF)
                    if r.ImGui_Button(ctx, "##embicon" .. idx, button_size, icon_display_size + (frame_padding_y or frame_padding) * 2) then
                        for i = 0, r.CountSelectedTracks(0) - 1 do
                            local track = r.GetSelectedTrack(0, i)
                            if track then
                                track_icon_manager.SetTrackIcon(track, icon.path, settings.use_tcp_icons)
                            end
                        end
                    end
                    r.ImGui_PopStyleColor(ctx)

                    if r.ImGui_IsItemVisible(ctx) and not track_icon_browser.image_cache[cache_key] then
                        local ok, img = pcall(r.ImGui_CreateImage, icon.path)
                        if ok and img then
                            track_icon_browser.image_cache[cache_key] = img
                            image_frame[cache_key] = frame
                        else
                            track_icon_browser.image_cache[cache_key] = false
                        end
                    end
                end

                if r.ImGui_IsItemHovered(ctx) then
                    r.ImGui_BeginTooltip(ctx)
                    r.ImGui_Text(ctx, icon.name)
                    r.ImGui_EndTooltip(ctx)
                end
            end

            r.ImGui_EndChild(ctx)
        end

        elseif settings_tab == 3 then
        -- ═══════════════════════════════════════════════════════════════════
        -- GRID & BG - REAPER's own grid/background colours, overlay grid
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Grid & background", "REAPER's grid and arrange colours")

        if S.begin_card(ctx, "Custom grid and background colors", "grid_custom") then
            S.row(ctx, "Custom colors", "Changes REAPER's theme colours for the grid and the arrange background while on")
            if r.ImGui_Checkbox(ctx, "##custom_colors_enabled", settings.custom_colors_enabled) then
                reaper.Undo_BeginBlock()
                ToggleColors()
                reaper.Undo_EndBlock("Toggle Custom Grid and Background Colors", -1)
            end

            if settings.custom_colors_enabled then
                S.row(ctx, "Colors from", "Sliders: grey tones. Preset: colors from the list you share with TK Workbench", { "arrange_use_preset", "arrange_preset_id" })
                local source = S.segmented(ctx, "arrange_source", { "Sliders", "Preset" }, settings.arrange_use_preset and 2 or 1)
                if source then
                    settings.arrange_use_preset = source == 2
                    ArrangeColors.apply(settings, true)
                end
                if ArrangeColors.taken() then
                    S.hint(ctx, "The arrange has other colors now, set by TK Workbench or an action. ReaDecorator leaves them alone.")
                    r.ImGui_SetCursorPosX(ctx, S.LABEL_W)
                    if r.ImGui_Button(ctx, "Use these colors again##arrange_again") then ArrangeColors.apply(settings, true) end
                end
            else
                S.hint(ctx, "Off: REAPER's own theme colours are used.")
            end

            if settings.custom_colors_enabled and not settings.arrange_use_preset then
                S.row(ctx, "Grid lines", nil, { "grid_color_enabled", "grid_color" })
                if r.ImGui_Checkbox(ctx, "##grid_color_enabled", settings.grid_color_enabled) then
                    settings.grid_color_enabled = not settings.grid_color_enabled
                    ArrangeColors.apply(settings, true)
                end
                r.ImGui_SameLine(ctx, 0, 10)
                r.ImGui_BeginDisabled(ctx, not settings.grid_color_enabled)
                r.ImGui_SetNextItemWidth(ctx, SettingsRestWidth(80) - 34)
                local changed_grid, new_grid = r.ImGui_SliderDouble(ctx, "##grid_color", settings.grid_color, 0.0, 1.0)
                if changed_grid then settings.grid_color = new_grid end
                r.ImGui_EndDisabled(ctx)

                S.row(ctx, "Background", nil, { "bg_brightness_enabled", "bg_brightness" })
                if r.ImGui_Checkbox(ctx, "##bg_brightness_enabled", settings.bg_brightness_enabled) then
                    settings.bg_brightness_enabled = not settings.bg_brightness_enabled
                    ArrangeColors.apply(settings, true)
                end
                r.ImGui_SameLine(ctx, 0, 10)
                r.ImGui_BeginDisabled(ctx, not settings.bg_brightness_enabled)
                r.ImGui_SetNextItemWidth(ctx, SettingsRestWidth(80) - 34)
                local changed_bg, new_bg = r.ImGui_SliderDouble(ctx, "##bg_brightness", settings.bg_brightness, 0.0, 1.0)
                if changed_bg then settings.bg_brightness = new_bg end
                r.ImGui_EndDisabled(ctx)
                if changed_grid or changed_bg then ArrangeColors.apply(settings, true) end
            end
            S.end_card(ctx)
        end

        if settings.custom_colors_enabled and not settings.arrange_use_preset and S.begin_card(ctx, "Track backgrounds", "grid_tracks") then
            local changed_bg_tr1 = SettingsSliderRow("Odd tracks", "bg_brightness_tr1", 0.0, 1.0)
            local changed_sel_tr1 = SettingsSliderRow("Odd, selected", "sel_brightness_tr1", 0.0, 1.0)
            local changed_bg_tr2 = SettingsSliderRow("Even tracks", "bg_brightness_tr2", 0.0, 1.0)
            local changed_sel_tr2 = SettingsSliderRow("Even, selected", "sel_brightness_tr2", 0.0, 1.0)
            if changed_bg_tr1 or changed_bg_tr2 or changed_sel_tr1 or changed_sel_tr2 then
                ArrangeColors.apply(settings, true)
            end
            S.end_card(ctx)
        end

        local color_preset = settings.custom_colors_enabled and settings.arrange_use_preset and ArrangeColors.preset(settings)
        if color_preset and S.begin_card(ctx, "Color preset", "grid_preset") then
            ArrangePresetRows(S, color_preset)
            S.end_card(ctx)
        end
        if color_preset and S.begin_card(ctx, "Colors of this preset", "grid_preset_colors") then
            ArrangePresetColorRows(S, color_preset)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Overlay grid", "grid_overlay") then
            SettingsToggleRow("Overlay grid", "overlay_grid_enabled", "A grid drawn over the arrange by this script")

            r.ImGui_BeginDisabled(ctx, not settings.overlay_grid_enabled)
            S.row(ctx, "Lines", nil, { "overlay_grid_vertical", "overlay_grid_horizontal" })
            SettingsInlineToggle("Vertical", "overlay_grid_vertical", true)
            r.ImGui_BeginDisabled(ctx, settings.overlay_grid_area ~= 1)
            SettingsInlineToggle("Horizontal", "overlay_grid_horizontal")
            r.ImGui_EndDisabled(ctx)
            S.row(ctx, "Where", "On items: the grid lines are drawn over the items only", "overlay_grid_area")
            SettingsCombo("Grid Area", "overlay_grid_area", { "Everywhere", "On items", "On selected items" }, nil, "Everywhere")
            SettingsToggleRow("Above track colors", "overlay_grid_on_top", "Draw the grid over the track colors instead of under them, so it stays visible at high color opacity")
            r.ImGui_BeginDisabled(ctx, settings.overlay_grid_area ~= 1)
            SettingsToggleRow("Avoid items", "overlay_grid_avoid_items", "Leave the grid out where media items are")
            r.ImGui_EndDisabled(ctx)
            SettingsToggleRow("Measures only", "overlay_grid_measures_only", "Only a line at the start of each measure")
            S.row(ctx, "Numbers", "Measure and beat next to the vertical lines, where there is room", { "overlay_grid_numbers", "overlay_grid_number_color" })
            if r.ImGui_Checkbox(ctx, "##overlay_grid_numbers", settings.overlay_grid_numbers) then
                settings.overlay_grid_numbers = not settings.overlay_grid_numbers
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not settings.overlay_grid_numbers)
            local num_changed, num_rgb = r.ImGui_ColorEdit3(ctx, "##overlay_grid_number_color",
                (settings.overlay_grid_number_color >> 8) & 0xFFFFFF, r.ImGui_ColorEditFlags_NoInputs())
            if num_changed then settings.overlay_grid_number_color = ((num_rgb & 0xFFFFFF) << 8) | 0xFF end
            r.ImGui_EndDisabled(ctx)

            r.ImGui_BeginDisabled(ctx, settings.overlay_grid_measures_only and settings.overlay_grid_division ~= 0)
            S.row(ctx, "Division", nil, "overlay_grid_division")
            SettingsCombo("Grid Division", "overlay_grid_division",
                { "Adaptive", "1 (Beat)", "1/2", "1/4", "1/8", "1/16", "1/32" }, { 0, 1, 2, 4, 8, 16, 32 }, "1 (Beat)")
            r.ImGui_EndDisabled(ctx)
            SettingsSliderRow("Opacity", "overlay_grid_opacity", 0.0, 1.0)
            SettingsSliderRow("Bar thickness", "overlay_grid_bar_thickness", 0.5, 5.0)
            SettingsSliderRow("Beat thickness", "overlay_grid_beat_thickness", 0.5, 3.0)
            SettingsSliderRow("Grid thickness", "overlay_grid_thickness", 0.5, 2.0)

            S.row(ctx, "Colors", nil, { "overlay_grid_bar_color", "overlay_grid_beat_color", "overlay_grid_color" })
            -- with NoAlpha a color button wants 0xRRGGBB; the settings hold 0xRRGGBBAA
            local btn_flags = r.ImGui_ColorEditFlags_NoAlpha()
            if r.ImGui_ColorButton(ctx, "##OverlayBarColor", (settings.overlay_grid_bar_color >> 8) & 0xFFFFFF, btn_flags) then
                r.ImGui_OpenPopup(ctx, "OverlayBarColorPopup")
            end
            S.after(ctx, "Bar")
            r.ImGui_SameLine(ctx, 0, 14)
            if r.ImGui_ColorButton(ctx, "##OverlayBeatColor", (settings.overlay_grid_beat_color >> 8) & 0xFFFFFF, btn_flags) then
                r.ImGui_OpenPopup(ctx, "OverlayBeatColorPopup")
            end
            S.after(ctx, "Beat")
            r.ImGui_SameLine(ctx, 0, 14)
            if r.ImGui_ColorButton(ctx, "##OverlayGridColor", (settings.overlay_grid_color >> 8) & 0xFFFFFF, btn_flags) then
                r.ImGui_OpenPopup(ctx, "OverlayGridColorPopup")
            end
            S.after(ctx, "Grid")

            if r.ImGui_BeginPopup(ctx, "OverlayGridColorPopup") then
                local chg, new_color = r.ImGui_ColorPicker4(ctx, "##gridpick", settings.overlay_grid_color)
                if chg then settings.overlay_grid_color = new_color end
                r.ImGui_EndPopup(ctx)
            end
            if r.ImGui_BeginPopup(ctx, "OverlayBeatColorPopup") then
                local chg, new_color = r.ImGui_ColorPicker4(ctx, "##beatpick", settings.overlay_grid_beat_color)
                if chg then settings.overlay_grid_beat_color = new_color end
                r.ImGui_EndPopup(ctx)
            end
            if r.ImGui_BeginPopup(ctx, "OverlayBarColorPopup") then
                local chg, new_color = r.ImGui_ColorPicker4(ctx, "##barpick", settings.overlay_grid_bar_color)
                if chg then settings.overlay_grid_bar_color = new_color end
                r.ImGui_EndPopup(ctx)
            end
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        elseif settings_tab == 5 then
        -- ═══════════════════════════════════════════════════════════════════
        -- TRACK VISIBILITY - which tracks get the overlay
        -- ═══════════════════════════════════════════════════════════════════
            local track_count = r.CountTracks(0)

            if settings.toplevel_mode and not settings.reversed_mode then
                local needs_update = false
                for i = 0, track_count - 1 do
                    local track = r.GetTrack(0, i)
                    local guid = GetTrackGUID(track)
                    local is_toplevel = IsToplevelOrClosedFolder(track)
                    local should_exclude = is_toplevel and not settings.dark_parent
                    local is_excluded = excluded_tracks[guid] ~= nil
                    if should_exclude ~= is_excluded then
                        needs_update = true
                        break
                    end
                end
                if needs_update then
                    excluded_tracks = {}
                    for i = 0, track_count - 1 do
                        local track = r.GetTrack(0, i)
                        if IsToplevelOrClosedFolder(track) and not settings.dark_parent then
                            excluded_tracks[GetTrackGUID(track)] = true
                        end
                    end
                    SaveExcludedTracks()
                end
            end

            local visible_count = 0
            for i = 0, track_count - 1 do
                local track = r.GetTrack(0, i)
                if not IsTrackExcluded(track) then
                    visible_count = visible_count + 1
                end
            end

            S.page_title(ctx, "Track visibility", "unchecked tracks get no overlay")

            if S.begin_card(ctx, "Unchecked tracks", "vis_hide") then
                S.row(ctx, "Leave out", "What unchecked tracks do not get",
                    { "exclude_hide_label", "exclude_hide_color", "exclude_hide_border" })
                local changed
                changed, settings.exclude_hide_label = r.ImGui_Checkbox(ctx, "Label##exclude_hide_label", settings.exclude_hide_label)
                r.ImGui_SameLine(ctx, 0, 14)
                changed, settings.exclude_hide_color = r.ImGui_Checkbox(ctx, "Color##exclude_hide_color", settings.exclude_hide_color)
                r.ImGui_SameLine(ctx, 0, 14)
                changed, settings.exclude_hide_border = r.ImGui_Checkbox(ctx, "Border##exclude_hide_border", settings.exclude_hide_border)

                S.row(ctx, "TCP / mixer", "Hide the unchecked tracks in REAPER's track panel or mixer as well")
                local tcp_label = tcp_synced and "Show TCP" or "Hide TCP"
                if r.ImGui_Button(ctx, tcp_label .. "##tcp_sync", 90) then
                    r.Undo_BeginBlock()
                    r.PreventUIRefresh(1)
                    if tcp_synced then
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            r.SetMediaTrackInfo_Value(track, "B_SHOWINTCP", 1)
                        end
                        tcp_synced = false
                    else
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            local is_visible = not IsTrackExcluded(track)
                            r.SetMediaTrackInfo_Value(track, "B_SHOWINTCP", is_visible and 1 or 0)
                        end
                        tcp_synced = true
                    end
                    r.TrackList_AdjustWindows(true)
                    r.PreventUIRefresh(-1)
                    r.Undo_EndBlock(tcp_synced and "Hide unchecked in TCP" or "Show all in TCP", -1)
                end
                r.ImGui_SameLine(ctx, 0, 6)
                local mcp_label = mcp_synced and "Show MCP" or "Hide MCP"
                if r.ImGui_Button(ctx, mcp_label .. "##mcp_sync", 90) then
                    r.Undo_BeginBlock()
                    r.PreventUIRefresh(1)
                    if mcp_synced then
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            r.SetMediaTrackInfo_Value(track, "B_SHOWINMIXER", 1)
                        end
                        mcp_synced = false
                    else
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            local is_visible = not IsTrackExcluded(track)
                            r.SetMediaTrackInfo_Value(track, "B_SHOWINMIXER", is_visible and 1 or 0)
                        end
                        mcp_synced = true
                    end
                    r.TrackList_AdjustWindows(true)
                    r.PreventUIRefresh(-1)
                    r.Undo_EndBlock(mcp_synced and "Hide unchecked in MCP" or "Show all in MCP", -1)
                end
                S.end_card(ctx)
            end

            if S.begin_card(ctx, "Check tracks", "vis_check") then
                S.row(ctx, "All tracks")
                if r.ImGui_Button(ctx, "Check all", 90) then
                    excluded_tracks = {}
                    settings.reversed_mode = false
                    settings.toplevel_mode = false
                    settings.folders_only_mode = false
                    SaveExcludedTracks()
                end
                r.ImGui_SameLine(ctx, 0, 6)
                if r.ImGui_Button(ctx, "Uncheck all", 90) then
                    for i = 0, r.CountTracks(0) - 1 do
                        local track = r.GetTrack(0, i)
                        excluded_tracks[GetTrackGUID(track)] = true
                    end
                    settings.reversed_mode = false
                    settings.toplevel_mode = false
                    settings.folders_only_mode = false
                    SaveExcludedTracks()
                end
                r.ImGui_SameLine(ctx, 0, 14)
                if r.ImGui_Checkbox(ctx, "Reverse", settings.reversed_mode) then
                    local new_excluded = {}
                    for i = 0, r.CountTracks(0) - 1 do
                        local track = r.GetTrack(0, i)
                        local guid = GetTrackGUID(track)
                        if not excluded_tracks[guid] then
                            new_excluded[guid] = true
                        end
                    end
                    excluded_tracks = new_excluded
                    settings.reversed_mode = not settings.reversed_mode
                    SaveExcludedTracks()
                end

                S.row(ctx, "By name", "Check or uncheck every track whose name contains this text")
                r.ImGui_SetNextItemWidth(ctx, 150)
                local changed
                changed, exclude_filter = r.ImGui_InputTextWithHint(ctx, "##exclude_filter", "Part of a name", exclude_filter)
                r.ImGui_SameLine(ctx, 0, 6)
                if r.ImGui_Button(ctx, "Check", 70) and exclude_filter ~= "" then
                    local filter_lower = exclude_filter:lower()
                    for i = 0, r.CountTracks(0) - 1 do
                        local track = r.GetTrack(0, i)
                        local _, track_name = r.GetTrackName(track)
                        if track_name:lower():find(filter_lower, 1, true) then
                            excluded_tracks[GetTrackGUID(track)] = nil
                        end
                    end
                    SaveExcludedTracks()
                end
                r.ImGui_SameLine(ctx, 0, 6)
                if r.ImGui_Button(ctx, "Uncheck", 70) and exclude_filter ~= "" then
                    local filter_lower = exclude_filter:lower()
                    for i = 0, r.CountTracks(0) - 1 do
                        local track = r.GetTrack(0, i)
                        local _, track_name = r.GetTrackName(track)
                        if track_name:lower():find(filter_lower, 1, true) then
                            excluded_tracks[GetTrackGUID(track)] = true
                        end
                    end
                    SaveExcludedTracks()
                end

                S.row(ctx, "Only", "Folder: only folder tracks stay checked. Toplevel: top-level tracks and closed folders are left out")
                if r.ImGui_Checkbox(ctx, "Folders", settings.folders_only_mode) then
                    settings.folders_only_mode = not settings.folders_only_mode
                    if settings.folders_only_mode then
                        settings.toplevel_mode = false
                        settings.reversed_mode = false
                        excluded_tracks = {}
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            local is_folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1
                            if not is_folder then
                                excluded_tracks[GetTrackGUID(track)] = true
                            end
                        end
                        SaveExcludedTracks()
                    else
                        settings.reversed_mode = false
                        excluded_tracks = {}
                        SaveExcludedTracks()
                    end
                end
                r.ImGui_SameLine(ctx, 0, 14)
                if r.ImGui_Checkbox(ctx, "Toplevel", settings.toplevel_mode) then
                    settings.toplevel_mode = not settings.toplevel_mode
                    if settings.toplevel_mode then
                        settings.folders_only_mode = false
                        settings.reversed_mode = false
                        excluded_tracks = {}
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            if IsToplevelOrClosedFolder(track) and not settings.dark_parent then
                                excluded_tracks[GetTrackGUID(track)] = true
                            end
                        end
                        SaveExcludedTracks()
                    else
                        settings.reversed_mode = false
                        excluded_tracks = {}
                        SaveExcludedTracks()
                    end
                end
                r.ImGui_SameLine(ctx, 0, 14)
                r.ImGui_SetNextItemWidth(ctx, 110)
                if r.ImGui_BeginCombo(ctx, "##TrackTypeFilter", "Track types") then
                    local changed_filter = false
                    local _, new_audio = r.ImGui_Checkbox(ctx, "Hide Audio", settings.filter_hide_audio)
                    if new_audio ~= settings.filter_hide_audio then
                        settings.filter_hide_audio = new_audio
                        changed_filter = true
                    end
                    local _, new_midi = r.ImGui_Checkbox(ctx, "Hide MIDI", settings.filter_hide_midi)
                    if new_midi ~= settings.filter_hide_midi then
                        settings.filter_hide_midi = new_midi
                        changed_filter = true
                    end
                    local _, new_bus = r.ImGui_Checkbox(ctx, "Hide Bus/Aux", settings.filter_hide_bus)
                    if new_bus ~= settings.filter_hide_bus then
                        settings.filter_hide_bus = new_bus
                        changed_filter = true
                    end
                    local _, new_folder = r.ImGui_Checkbox(ctx, "Hide Folders", settings.filter_hide_folder)
                    if new_folder ~= settings.filter_hide_folder then
                        settings.filter_hide_folder = new_folder
                        changed_filter = true
                    end
                    if changed_filter then
                        for i = 0, r.CountTracks(0) - 1 do
                            local track = r.GetTrack(0, i)
                            local guid = GetTrackGUID(track)
                            local num_items = r.CountTrackMediaItems(track)
                            local is_folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1
                            local has_audio = false
                            local has_midi = false
                            for j = 0, num_items - 1 do
                                local item = r.GetTrackMediaItem(track, j)
                                local take = r.GetActiveTake(item)
                                if take then
                                    if r.TakeIsMIDI(take) then
                                        has_midi = true
                                    else
                                        has_audio = true
                                    end
                                end
                            end
                            local is_bus = num_items == 0 and not is_folder and r.GetTrackNumSends(track, -1) > 0

                            local dominated_by_audio = has_audio and not has_midi
                            local dominated_by_midi = has_midi and not has_audio

                            local should_hide = false
                            if settings.filter_hide_audio and dominated_by_audio then should_hide = true end
                            if settings.filter_hide_midi and dominated_by_midi then should_hide = true end
                            if settings.filter_hide_bus and is_bus then should_hide = true end
                            if settings.filter_hide_folder and is_folder then should_hide = true end

                            local dominated_by_audio_filter = dominated_by_audio and not settings.filter_hide_audio
                            local dominated_by_midi_filter = dominated_by_midi and not settings.filter_hide_midi
                            local is_bus_filter = is_bus and not settings.filter_hide_bus
                            local is_folder_filter = is_folder and not settings.filter_hide_folder

                            local should_show = dominated_by_audio_filter or dominated_by_midi_filter or is_bus_filter or is_folder_filter

                            if should_hide then
                                excluded_tracks[guid] = true
                            elseif should_show then
                                excluded_tracks[guid] = nil
                            end
                        end
                        SaveExcludedTracks()
                    end
                    r.ImGui_EndCombo(ctx)
                end
                S.end_card(ctx)
            end

            -- the track list takes the rest of the page
            local _, avail_height = r.ImGui_GetContentRegionAvail(ctx)
            local list_height = math.max(160, avail_height - 2)

            if r.ImGui_BeginChild(ctx, "TrackVisibilityList", 0, list_height, 1) then

            local draw_list = r.ImGui_GetWindowDrawList(ctx)
            local content_width = r.ImGui_GetContentRegionAvail(ctx)
            local indent_pixels = 20
            local line_height = r.ImGui_GetTextLineHeightWithSpacing(ctx)

            if not track_visibility_clipper or not r.ImGui_ValidatePtr(track_visibility_clipper, 'ImGui_ListClipper*') then
                track_visibility_clipper = r.ImGui_CreateListClipper(ctx)
            end
            r.ImGui_ListClipper_Begin(track_visibility_clipper, track_count)

            while r.ImGui_ListClipper_Step(track_visibility_clipper) do
                local display_start, display_end = r.ImGui_ListClipper_GetDisplayRange(track_visibility_clipper)
                for i = display_start, display_end - 1 do
                    local track = r.GetTrack(0, i)
                    if track then
                        local _, track_name = r.GetTrackName(track)
                        local depth = 0
                        local parent = r.GetParentTrack(track)
                        while parent do
                            depth = depth + 1
                            parent = r.GetParentTrack(parent)
                        end

                        local is_folder = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1
                        local is_child = depth > 0 and not is_folder
                        local folder_space = is_folder and "     " or ""
                        local child_indent = is_child and "          " or ""
                        local display_name = child_indent .. folder_space .. track_name

                        local show_label = not IsTrackExcluded(track)

                local display_color = r.GetTrackColor(track)

                if settings.deep_inherit_color then
                    local current = track
                    local main_parent = nil
                    while r.GetParentTrack(current) do
                        current = r.GetParentTrack(current)
                        if not r.GetParentTrack(current) then
                            main_parent = current
                        end
                    end
                    if main_parent then
                        display_color = r.GetTrackColor(main_parent)
                    end
                elseif settings.inherit_parent_color then
                    local parent_track = r.GetParentTrack(track)
                    if parent_track then
                        display_color = r.GetTrackColor(parent_track)
                    end
                end

                local cursor_x, cursor_y = r.ImGui_GetCursorScreenPos(ctx)
                local item_indent = is_child and indent_pixels or 0

                local has_color = display_color ~= 0
                local text_color = 0xFFFFFFFF
                local icon_color = 0xAAAAAAFF

                if has_color then
                    local b = (display_color >> 16) & 0xFF
                    local g = (display_color >> 8) & 0xFF
                    local rb = display_color & 0xFF

                    local luminance = (0.299 * rb + 0.587 * g + 0.114 * b) / 255
                    text_color = luminance > 0.5 and 0x000000FF or 0xFFFFFFFF
                    icon_color = text_color

                    local bg_color = (rb << 24) | (g << 16) | (b << 8) | 0xDD

                    local bg_start_x = cursor_x + 20 + item_indent
                    r.ImGui_DrawList_AddRectFilled(draw_list, bg_start_x, cursor_y, cursor_x + content_width, cursor_y + line_height - 2, bg_color, 2)

                    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text_color)
                end

                r.ImGui_PushID(ctx, i)
                local changed, new_value = r.ImGui_Checkbox(ctx, display_name, show_label)
                if changed then
                    SetTrackExcluded(track, not new_value)
                end
                r.ImGui_PopID(ctx)

                if is_folder then
                    local icon_x = cursor_x + 24
                    local icon_y = cursor_y + 2

                    r.ImGui_DrawList_AddRectFilled(draw_list, icon_x, icon_y + 3, icon_x + 12, icon_y + 11, icon_color, 1)
                    r.ImGui_DrawList_AddRectFilled(draw_list, icon_x, icon_y, icon_x + 6, icon_y + 4, icon_color, 1)
                end

                if has_color then
                    r.ImGui_PopStyleColor(ctx, 1)
                end
                    end
                end
            end

            local child_draw_list = r.ImGui_GetWindowDrawList(ctx)
            local child_pos_x, child_pos_y = r.ImGui_GetWindowPos(ctx)
            local child_size_x, child_size_y = r.ImGui_GetWindowSize(ctx)

            local count_text = string.format(" %d / %d ", visible_count, track_count)
            local text_width = r.ImGui_CalcTextSize(ctx, count_text)
            local box_padding = 6
            local box_width = text_width + box_padding * 2
            local box_height = 22
            local box_x = child_pos_x + child_size_x - box_width - 10
            local box_y = child_pos_y + child_size_y - box_height - 6

            r.ImGui_DrawList_AddRectFilled(child_draw_list, box_x, box_y, box_x + box_width, box_y + box_height, 0x1A1A1ACC, 4)
            r.ImGui_DrawList_AddRect(child_draw_list, box_x, box_y, box_x + box_width, box_y + box_height, 0x666666FF, 4, 0, 1)
            r.ImGui_DrawList_AddText(child_draw_list, box_x + box_padding, box_y + 4, 0xFFFFFFFF, count_text)

            r.ImGui_EndChild(ctx)
            end

        elseif settings_tab == 6 then
        -- ═══════════════════════════════════════════════════════════════════
        -- TIME SELECTION - colors of the time selection and the loop
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Time selection", "colours of the time selection and loop")

        local old_script = TimeSelection.old_running()
        if old_script and S.begin_card(ctx, "Separate script", "ts_old") then
            S.row(ctx, "Still running", "Both would set the same colors")
            if r.ImGui_Button(ctx, "Stop TK_time selection loop color##timesel_stop") then
                r.Main_OnCommand(old_script, 0)
            end
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Colors", "ts_colors") then
            SettingsToggleRow("Time selection colors", "timesel_enabled", "Own colors for the time selection and the loop while ReaDecorator runs")

            r.ImGui_BeginDisabled(ctx, not settings.timesel_enabled)
            SettingsColorRow("Repeat off", "timesel_color", "The color while repeat (loop) is off")
            SettingsColorRow("Repeat on", "timesel_loop_color", "The color while repeat (loop) is on")
            S.row(ctx, "Use on", nil, "timesel_target")
            SettingsCombo("TimeselTarget", "timesel_target", { "Time selection and loop", "Loop only", "Time selection only" }, nil, "Time selection and loop")
            SettingsToggleRow("Rainbow", "timesel_disco", "The color keeps changing while repeat is on")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "MIDI editor", "ts_midi") then
            r.ImGui_BeginDisabled(ctx, not settings.timesel_enabled)
            SettingsToggleRow("Also in the MIDI editor", "timesel_midi_enabled", "Repeat off: the same color as in the arrange")
            r.ImGui_BeginDisabled(ctx, not settings.timesel_midi_enabled)
            SettingsColorRow("MIDI, repeat on", "timesel_midi_color")
            r.ImGui_EndDisabled(ctx)
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "REAPER", "ts_reaper") then
            S.row(ctx, "Link loop points", "REAPER's own option: loop points follow the time selection")
            if r.ImGui_Checkbox(ctx, "##timesel_link", r.GetToggleCommandState(40621) == 1) then
                r.Main_OnCommand(40621, 0)
            end
            S.end_card(ctx)
        end

        elseif settings_tab == 10 then
        -- ═══════════════════════════════════════════════════════════════════
        -- ITEM BUTTONS - REAPER's own buttons on media items
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Item buttons", "the buttons REAPER draws on media items")

        if S.begin_card(ctx, "Buttons on every item", "ib_buttons") then
            if not ItemButtons.available() then
                S.hint(ctx, "This needs the SWS extension.")
            else
                S.row(ctx, "All buttons", "Hiding remembers which ones you had")
                if r.ImGui_Button(ctx, (ItemButtons.any_shown() and "Hide all" or "Bring back") .. "##item_buttons_all") then
                    ItemButtons.toggle(Shared.section)
                end
                local bits = ItemButtons.get()
                for _, button in ipairs(ItemButtons.BUTTONS) do
                    S.row(ctx, button.label)
                    local on = bits & button.bit ~= 0
                    if r.ImGui_Checkbox(ctx, "##item_button_" .. button.id, on) then
                        ItemButtons.set(button, not on)
                    end
                end
                S.hint(ctx, "This is REAPER's own preference, so it also stays when ReaDecorator stops. REAPER can still show a button that tells you something, such as mute on a muted item.")
            end
            S.end_card(ctx)
        end

        elseif settings_tab == 11 then
        -- ═══════════════════════════════════════════════════════════════════
        -- HELP AND REPORT - a report for the forum, measurements, what is new
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Help and report", "when something does not look right")
        ShowHelpPage(S)

        elseif settings_tab == 8 then
        -- ═══════════════════════════════════════════════════════════════════
        -- ACTIVITY - activity glow (post-fader level per track)
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Activity", "tracks light up with their level")

        if S.begin_card(ctx, "Activity glow", "act_glow") then
            if SettingsToggleRow("Activity glow", "activity_glow_enabled", "Light up each visible track with its post-fader level") then
                activity_glow_state = {}
            end
            SettingsToggleRow("Clip flash", "activity_glow_clip_flash", "The glow turns red for a moment when a track goes over 0 dBFS")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Look", "act_look") then
            r.ImGui_BeginDisabled(ctx, not settings.activity_glow_enabled)
            S.row(ctx, "Style", nil, "activity_glow_mode")
            SettingsCombo("GlowMode", "activity_glow_mode", { "Bar", "Track color", "Bar + Track color" }, nil, "Bar")

            local uses_bar = settings.activity_glow_mode ~= 2
            local uses_color = settings.activity_glow_mode ~= 1

            r.ImGui_BeginDisabled(ctx, not uses_bar)
            S.row(ctx, "Bar side", nil, "activity_glow_bar_side")
            SettingsCombo("GlowSide", "activity_glow_bar_side", { "Left", "Right" }, nil, "Left")
            SettingsSliderRow("Bar width", "activity_glow_bar_width", 2, 16, true, "%d px")
            r.ImGui_EndDisabled(ctx)

            r.ImGui_BeginDisabled(ctx, not uses_color)
            SettingsSliderRow("Color intensity", "activity_glow_color_intensity", 0.05, 1.0, false, "%.2f")
            r.ImGui_EndDisabled(ctx)

            SettingsSliderRow("Floor", "activity_glow_floor_db", -90, -20, true, "%d dB", "The level where the glow starts")
            SettingsSliderRow("Release", "activity_glow_release_ms", 50, 2000, true, "%d ms", "How fast the glow fades")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        elseif settings_tab == 9 then
        -- ═══════════════════════════════════════════════════════════════════
        -- ITEM OVERLAY - marks over selected items or items that pass filters
        -- ═══════════════════════════════════════════════════════════════════
        S.page_title(ctx, "Item overlay", "marks over the media items")

        if S.begin_card(ctx, "Item overlay", "itm_main") then
            SettingsToggleRow("Show item overlay", "item_overlay_enabled", "Mark media items in the arrange")
            r.ImGui_BeginDisabled(ctx, not settings.item_overlay_enabled)
            S.row(ctx, "Mark", "Which items are marked", "item_overlay_mode")
            SettingsCombo("ItemOverlayMode", "item_overlay_mode", { "Selected items", "Items that pass the filters" }, nil, "Selected items")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        r.ImGui_BeginDisabled(ctx, not settings.item_overlay_enabled)
        if S.begin_card(ctx, "Look", "itm_look") then
            S.row(ctx, "Color from", nil, "item_overlay_color_mode")
            SettingsCombo("ItemOverlayColorMode", "item_overlay_color_mode", { "Fixed color", "Item color" }, nil, "Fixed color")
            SettingsColorRow("Mark color", "item_overlay_color", "Also used for items without a color of their own")
            SettingsSliderRow("Mark opacity", "item_overlay_alpha", 0.0, 1.0, false, "%.2f", "0 with a border: only the border is drawn")
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Border", "itm_border") then
            SettingsToggleRow("Show border", "item_overlay_border", "A line around every mark")
            r.ImGui_BeginDisabled(ctx, not settings.item_overlay_border)
            S.row(ctx, "Border color from", nil, "item_overlay_border_mode")
            SettingsCombo("ItemOverlayBorderMode", "item_overlay_border_mode", { "Same as mark", "Fixed color", "Item color" }, nil, "Same as mark")
            r.ImGui_BeginDisabled(ctx, settings.item_overlay_border_mode ~= 2)
            SettingsColorRow("Border color", "item_overlay_border_color")
            r.ImGui_EndDisabled(ctx)
            SettingsSliderRow("Border opacity", "item_overlay_border_alpha", 0.0, 1.0, false, "%.2f")
            SettingsSliderRow("Border width", "item_overlay_border_width", 1, 5, true, "%d px")
            S.row(ctx, "Border around", "The label counts when REAPER draws item labels above the items", "item_overlay_border_around")
            SettingsCombo("ItemOverlayBorderAround", "item_overlay_border_around", { "Item", "Item and label" }, nil, "Item")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Item names", "itm_names") then
            SettingsToggleRow("Show item names", "item_overlay_names", "Name of the active take, where it fits")
            r.ImGui_BeginDisabled(ctx, not settings.item_overlay_names)
            SettingsSliderRow("Name size", "item_overlay_text_size", 8, 24, true, "%d px")
            S.row(ctx, "Name color from", "Item color: every name in its own item's color, made lighter or darker with Name tint", "item_overlay_text_source")
            SettingsCombo("ItemOverlayTextSource", "item_overlay_text_source", { "Fixed color", "Item color" }, nil, "Fixed color")
            if settings.item_overlay_text_source == 2 then
                SettingsSliderRow("Name tint", "item_overlay_text_item_tint", -1.0, 1.0, false, "%.2f", "Below 0 darker, above 0 lighter than the item color")
            else
                SettingsColorRow("Name color", "item_overlay_text_color")
            end
            SettingsSliderRow("Name opacity", "item_overlay_text_opacity", 0.0, 1.0, false, "%.2f")
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if S.begin_card(ctx, "Name background", "itm_name_bg") then
            r.ImGui_BeginDisabled(ctx, not settings.item_overlay_names)
            SettingsToggleRow("Show background", "item_overlay_name_bg", "A solid strip behind the name, over REAPER's own item label")
            r.ImGui_BeginDisabled(ctx, not settings.item_overlay_name_bg)
            S.row(ctx, "Background color from", nil, "item_overlay_name_bg_mode")
            SettingsCombo("ItemOverlayNameBgMode", "item_overlay_name_bg_mode", { "Track color", "Item color", "Fixed color" }, nil, "Track color")
            r.ImGui_BeginDisabled(ctx, settings.item_overlay_name_bg_mode == 2)
            SettingsColorRow("Background color", "item_overlay_name_bg_color", "Also used for tracks without a color of their own")
            r.ImGui_EndDisabled(ctx)
            r.ImGui_BeginDisabled(ctx, settings.item_overlay_name_bg_mode == 3)
            S.row(ctx, "Background tint", "Below 0 darker, above 0 lighter than the track or item color; each has its own tint",
                { "item_overlay_name_bg_tint", "item_overlay_name_bg_item_tint" })
            local tint_key = settings.item_overlay_name_bg_mode == 2 and "item_overlay_name_bg_item_tint" or "item_overlay_name_bg_tint"
            local tint_changed, tint = r.ImGui_SliderDouble(ctx, "##" .. tint_key, settings[tint_key], -1.0, 1.0, "%.2f")
            if tint_changed then settings[tint_key] = tint end
            r.ImGui_EndDisabled(ctx)
            r.ImGui_BeginDisabled(ctx, settings.item_overlay_name_bg_mode ~= 2)
            SettingsSliderRow("Selected lighter", "item_overlay_name_bg_sel", 0.0, 1.0, false, "%.2f", "Item color: how much lighter your theme draws selected items (TK Theme 0.16, REAPER's Default 7 theme 0.33)")
            r.ImGui_EndDisabled(ctx)
            SettingsSliderRow("Background opacity", "item_overlay_name_bg_alpha", 0.0, 1.0, false, "%.2f")
            S.row(ctx, "Background width", "Name only looks best with REAPER's own item labels hidden", "item_overlay_name_bg_width")
            SettingsCombo("ItemOverlayNameBgWidth", "item_overlay_name_bg_width", { "Whole item", "Name only" }, nil, "Whole item")
            SettingsToggleRow("Keep item buttons", "item_overlay_name_bg_buttons", "Leave REAPER's item buttons (lock, mute, FX, notes ...) visible: the background starts after them")
            -- REAPER's own setting, not ours: shown here because with the labels inside the
            -- items REAPER draws its buttons and name on the item's own color
            S.row(ctx, "Labels inside items", "REAPER's own setting (View: Toggle displaying labels above/within media items). Inside the items, REAPER's buttons and name sit on the item's own color")
            local _, label_bits = r.get_config_var_string("labelitems2")
            local inside = (math.floor(tonumber(label_bits) or 0) & 8) == 0
            if r.ImGui_Checkbox(ctx, "##labels_inside_items", inside) then
                r.Main_OnCommand(40258, 0) -- View: Toggle displaying labels above/within media items
            end
            r.ImGui_BeginDisabled(ctx, settings.item_overlay_text_source == 2)
            S.row(ctx, "Name color on it", settings.item_overlay_text_source == 2 and "The names take the item color (Item names > Name color from)" or nil, "item_overlay_text_mode")
            SettingsCombo("ItemOverlayTextMode", "item_overlay_text_mode", { "Name color", "Black or white" }, nil, "Black or white")
            r.ImGui_EndDisabled(ctx)
            r.ImGui_EndDisabled(ctx)
            r.ImGui_EndDisabled(ctx)
            S.end_card(ctx)
        end

        if settings.item_overlay_mode == 2 then
            if S.begin_card(ctx, "Filters", "itm_filters") then
                S.row(ctx, "Match", "With more than one filter switched on", "item_filter_match")
                SettingsCombo("ItemFilterMatch", "item_filter_match", { "All filters", "Any filter" }, nil, "All filters")
                SettingsToggleRow("Reverse", "item_filter_reverse", "Mark the items that do NOT pass")
                S.hint(ctx, "Without a filter switched on every item is marked.")
                S.end_card(ctx)
            end

            if S.begin_card(ctx, "Length and names", "itm_f_basic") then
                SettingsToggleRow("Filter on length", "item_filter_duration")
                if settings.item_filter_duration then
                    SettingsRangeRow("Length (s)", "item_filter_duration_min", "item_filter_duration_max", 0.05, 0.0, 3600.0, false, "%.2f", "Seconds; a maximum of 0 means no maximum")
                end
                SettingsToggleRow("Filter on item name", "item_filter_name")
                if settings.item_filter_name then
                    SettingsSearchRow("Item name has", "item_filter_name_text", "item_filter_name_case")
                end
                SettingsToggleRow("Filter on track name", "item_filter_track")
                if settings.item_filter_track then
                    SettingsSearchRow("Track name has", "item_filter_track_text", "item_filter_track_case")
                end
                S.end_card(ctx)
            end

            if S.begin_card(ctx, "Mute and solo", "itm_f_status") then
                SettingsToggleRow("Filter on status", "item_filter_status")
                if settings.item_filter_status then
                    S.row(ctx, "Item is", nil, { "item_filter_muted", "item_filter_solo" })
                    SettingsInlineToggle("Muted", "item_filter_muted", true)
                    SettingsInlineToggle("Soloed", "item_filter_solo")
                end
                S.end_card(ctx)
            end

            if S.begin_card(ctx, "MIDI items", "itm_f_midi") then
                SettingsToggleRow("Filter on MIDI", "item_filter_midi", "Only MIDI items pass")
                if settings.item_filter_midi then
                    SettingsRangeRow("Notes", "item_filter_midi_notes_min", "item_filter_midi_notes_max", 1, 0, 10000, true, "%d", "Number of notes; a maximum of 0 means no maximum")
                    SettingsRangeRow("Velocity", "item_filter_midi_vel_min", "item_filter_midi_vel_max", 1, 0, 127, true, "%d", "Every note of the item must be in this range")
                end
                S.end_card(ctx)
            end

            if S.begin_card(ctx, "Audio items", "itm_f_audio") then
                SettingsToggleRow("Filter on audio", "item_filter_audio", "Only audio items pass")
                if settings.item_filter_audio then
                    SettingsRangeRow("Sample rate (Hz)", "item_filter_audio_rate_min", "item_filter_audio_rate_max", 100, 0, 384000, true, "%d", "0 = any")
                    SettingsRangeRow("Bit depth", "item_filter_audio_bits_min", "item_filter_audio_bits_max", 1, 0, 64, true, "%d", "0 = any. Needs the SWS extension")
                    SettingsRangeRow("Channels", "item_filter_audio_chan_min", "item_filter_audio_chan_max", 1, 0, 128, true, "%d", "0 = any")
                    SettingsRangeRow("Item volume (dB)", "item_filter_audio_vol_min", "item_filter_audio_vol_max", 0.5, -150.0, 24.0, false, "%.1f", "-150 to 24 = any")
                    S.row(ctx, "Has a fade", nil, { "item_filter_audio_fade_in", "item_filter_audio_fade_out" })
                    SettingsInlineToggle("In", "item_filter_audio_fade_in", true)
                    SettingsInlineToggle("Out", "item_filter_audio_fade_out")
                end
                S.end_card(ctx)
            end
        end
        r.ImGui_EndDisabled(ctx)

        end
end

-- Footer of the Settings window: presets, reset, floating buttons
function ShowSettingsFooter()
    SettingsUI.footer_label(ctx, "Preset")
    local presets = GetPresetList()
    r.ImGui_SetNextItemWidth(ctx, 170)
    if r.ImGui_BeginCombo(ctx, "##Load Preset", "Load preset", r.ImGui_ComboFlags_HeightLargest()) then
        for _, preset in ipairs(presets) do
            local is_clicked = r.ImGui_Selectable(ctx, preset)
            if r.ImGui_BeginPopupContextItem(ctx) then
                if r.ImGui_MenuItem(ctx, "Delete") then
                    os.remove(preset_path .. preset .. '.json')
                end
                r.ImGui_EndPopup(ctx)
            end
            if is_clicked then
                LoadPreset(preset)
            end
        end
        if #presets == 0 then r.ImGui_TextDisabled(ctx, "No presets saved yet") end
        r.ImGui_EndCombo(ctx)
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Load a preset. Right-click a preset in the list to delete it.") end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Save as...") then
        r.ImGui_OpenPopup(ctx, "Save Preset##popup")
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Save the current settings as a preset") end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Reset all") then
        ResetSettings()
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Set every setting back to its default. Saved presets are kept.") end

    -- floating O / S buttons over the arrange, at the right end
    local label = "Floating buttons"
    local box_w = r.ImGui_GetFrameHeight(ctx) + 4 + r.ImGui_CalcTextSize(ctx, label)
    r.ImGui_SameLine(ctx)
    r.ImGui_SetCursorPosX(ctx, math.max(r.ImGui_GetCursorPosX(ctx) + 8, r.ImGui_GetWindowWidth(ctx) - box_w - 12))
    if r.ImGui_Checkbox(ctx, label, settings.show_settings_button) then
        settings.show_settings_button = not settings.show_settings_button
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Show the small O (overlay on/off) and S (settings) buttons over the arrange") end

    if r.ImGui_BeginPopup(ctx, "Save Preset##popup") then
        r.ImGui_Text(ctx, "Enter preset name:")
        local changed, new_name = r.ImGui_InputText(ctx, "##preset_name", preset_name or "")
        if changed then preset_name = new_name end

        if r.ImGui_Button(ctx, "Save") then
            if preset_name and preset_name ~= "" then
                SavePreset(preset_name)
                r.ImGui_CloseCurrentPopup(ctx)
            end
        end
        r.ImGui_EndPopup(ctx)
    end
end

-- Changed dots and "Reset page": a row is changed when its setting differs from
-- default_settings (what a fresh install has). Resetting sets the defaults and
-- then does what the controls themselves do after a change.
function ApplySettingsReset(list)
    local had = {}
    for _, item in ipairs(list) do
        settings[item.key] = item.value
        had[item.key] = true
    end
    local function any(...)
        for _, k in ipairs({ ... }) do if had[k] then return true end end
        return false
    end
    if any("text_size", "font_bold", "show_track_colors") then
        needs_font_update = true
    end
    if any("show_parent_tracks", "show_child_tracks", "show_normal_tracks", "show_parent_label") then
        needs_font_update = needs_font_update or CheckNeedsUpdate()
    end
    if any("show_parent_colors", "show_child_colors", "show_normal_colors") then
        needs_font_update = needs_font_update or CheckTrackColorUpdate()
    end
    if any("gradient_start_alpha", "gradient_end_alpha") then
        UpdateGradientAlphaCache()
    end
    if any("activity_glow_enabled") then
        activity_glow_state = {}
    end
    if any("grid_color_enabled", "grid_color", "bg_brightness_enabled", "bg_brightness", "bg_brightness_tr1", "bg_brightness_tr2",
        "sel_brightness_tr1", "sel_brightness_tr2", "arrange_use_preset", "arrange_preset_id") then
        ArrangeColors.apply(settings, true)
    end
end

SettingsUI.bind({
    get = function(key) return settings[key] end,
    default = function(key) return default_settings[key] end,
    reset = ApplySettingsReset,
})

function ShowSettingsWindow()
    if not settings_visible then return end

    local window_x = LEFT + (RIGHT - LEFT - SettingsUI.DEFAULT_W) / 2
    local window_y = TOP + (BOT - TOP - SettingsUI.DEFAULT_H) / 2
    r.ImGui_SetNextWindowPos(ctx, window_x, window_y,
        SettingsUI.recenter and r.ImGui_Cond_Always() or r.ImGui_Cond_FirstUseEver())
    SettingsUI.recenter = nil

    SettingsUI.refresh()
    local sui_cols, sui_vars = SettingsUI.push(ctx)
    SettingsUI.next_window_size(ctx)
    r.ImGui_PushFont(ctx, settings_font)
    local visible = r.ImGui_Begin(ctx, 'Track Names Settings', true, settings_flags)

    if visible then
        -- the frame is drawn edge to edge; pages, popups and child windows get normal padding
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
        SettingsUI.remember_size(ctx)
        local drawn_at = r.time_precise()
        if drawn_at - (Shared.drawn_at or 0) > 0.5 then
            Shared.drawn_at = drawn_at
            r.SetExtState(Shared.section, "settings_drawn", string.format("%.3f", drawn_at), false)
        end

        -- a position remembered on a screen that is gone (a second monitor unplugged)
        -- would open the window where nobody sees it: then it moves to the arrange
        if r.ImGui_IsWindowAppearing(ctx) and r.my_getViewport and r.ImGui_PointConvertNative then
            local wx, wy = r.ImGui_GetWindowPos(ctx)
            local ww, wh = r.ImGui_GetWindowSize(ctx)
            local ax, ay = r.ImGui_PointConvertNative(ctx, wx, wy, true)
            local bx, by = r.ImGui_PointConvertNative(ctx, wx + ww, wy + wh, true)
            local l, t = math.min(ax, bx), math.min(ay, by)
            local rr, b = math.max(ax, bx), math.max(ay, by)
            local ml, mt, mr, mb = r.my_getViewport(l, t, rr, b, l, t, rr, b, false)
            if ml and mt and mr and mb then
                local vl, vt = math.min(ml, mr), math.min(mt, mb)
                local vr, vb = math.max(ml, mr), math.max(mt, mb)
                local over_w = math.min(rr, vr) - math.max(l, vl)
                local over_h = math.min(b, vb) - math.max(t, vt)
                if vr > vl and vb > vt and (over_w < 80 or over_h < 40) then
                    SettingsUI.recenter = true
                end
            end
        end

        if r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
            and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0
            and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_F(), false) then
            SettingsUI.focus_search = true
        end
        local close_clicked, search = SettingsUI.title_row(ctx, {
            name = "READECORATOR",
            version = SCRIPT_VERSION,
            search = SettingsUI.search,
            focus_search = SettingsUI.focus_search,
        })
        SettingsUI.focus_search = nil
        SettingsUI.search = search
        if close_clicked then
            SaveSettings()
            r.SetExtState(Shared.section, "settings_visible", "0", false)
        end

        -- search index: read once from this script's own source, the first time
        -- something is typed in the search field
        if (SettingsUI.search or "") ~= "" and not SettingsUI.index then
            SettingsUI.index = {}
            local f = io.open(script_path .. Shared.main_file, "r")
            if f then
                local ok, index = pcall(SettingsUI.build_index, f:read("*a"))
                f:close()
                if ok and index then SettingsUI.index = index end
            end
        end

        -- page list on the left, the page on the right, footer below both
        local body_h = -SettingsUI.footer_height(ctx)
        if SettingsUI.begin_area(ctx, "##settings_nav", 170, body_h, 8, 8, "base") then
            local picked = SettingsUI.nav(ctx, SETTINGS_PAGES, {
                selected = settings_tab,
                filter = SettingsUI.search or "",
                index = SettingsUI.index,
            })
            if picked then settings_tab = picked end
            r.ImGui_EndChild(ctx)
        end
        r.ImGui_SameLine(ctx, 0, 0)

        SettingsUI.begin_page(settings_tab)
        if SettingsUI.begin_area(ctx, "##settings_page", 0, body_h, 14, 10) then
            ShowSettingsPage()
            SettingsUI.apply_flash_scroll(ctx)
            r.ImGui_EndChild(ctx)
        end
        SettingsUI.end_page()

        SettingsUI.begin_footer(ctx)
        ShowSettingsFooter()
        SettingsUI.end_footer(ctx)

        r.ImGui_PopStyleVar(ctx) -- WindowPadding for the content
        r.ImGui_End(ctx)
    end

    r.ImGui_PopFont(ctx)
    SettingsUI.pop(ctx, sui_cols, sui_vars)
end

function IsTrackVisible(track)
    local MIN_TRACK_HEIGHT = 10
    local track_height = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
    return track_height > MIN_TRACK_HEIGHT
end

-- Thanx Smandrap
local function IsRecording(track)
    if r.GetMediaTrackInfo_Value(track, "I_RECARM") == 0 then return false end
    if r.GetMediaTrackInfo_Value(track, "I_RECINPUT") < 0 then return false end
    if r.GetMediaTrackInfo_Value(track, "I_RECMODE") == 2 then return false end
    return true
end

function GetAllParentTracks(track)
    local parents = {}
    local current = track
    while true do
        local parent = r.GetParentTrack(current)
        if not parent then break end
        table.insert(parents, parent)
        current = parent
    end
    return parents
end

function TruncateTrackName(name, mode, fixed_len_override)
    if mode == 1 then
        return name 
    elseif mode == 2 and #name > 16 then
        return name:sub(1, 13) .. "..."
    elseif mode == 3 and #name > 32 then
        return name:sub(1, 29) .. "..."
    elseif mode == 4 then
    local fixed_length = fixed_len_override or settings.fixed_label_length
        local reference_string = string.rep("n", fixed_length)
        
        local target_width = 0
        local current_width = 0
        
        if ctx then
            target_width = r.ImGui_CalcTextSize(ctx, reference_string)
            current_width = r.ImGui_CalcTextSize(ctx, name)
        end
        
        if target_width == 0 or current_width == 0 then
            if #name > fixed_length then
                return name:sub(1, fixed_length)
            elseif #name < fixed_length then
                return name .. string.rep(" ", fixed_length - #name)
            else
                return name
            end
        end
        
        if current_width > target_width then
            local truncated = name
            local truncated_width = current_width
            local attempts = 0
            while truncated_width > target_width and #truncated > 1 and attempts < 100 do
                truncated = truncated:sub(1, #truncated - 1)
                truncated_width = r.ImGui_CalcTextSize(ctx, truncated)
                attempts = attempts + 1
            end
            return truncated
        elseif current_width < target_width then
            local padded = name
            local padded_width = current_width
            local attempts = 0
            while padded_width < target_width and attempts < 100 do
                padded = padded .. " "
                padded_width = r.ImGui_CalcTextSize(ctx, padded)
                attempts = attempts + 1
            end
            return padded
        else
            return name
        end
    end
    return name
end

function FormatEnvelopePointValue(env, env_name, value)
    if settings.envelope_value_format_mode == 2 then
        return string.format("%.4f", value)
    end
    local display_value = value
    local scaling_mode = r.GetEnvelopeScalingMode(env)
    if scaling_mode then
        display_value = r.ScaleFromEnvelopeMode(scaling_mode, value)
    end
    local name = env_name:lower()
    if name:find("volume") or name:find("vol") then
        if display_value <= 0 then
            return "-inf dB"
        end
        if settings.envelope_value_format_mode == 3 then
            return string.format("%.0fdB", 20 * math.log(display_value, 10))
        end
        return string.format("%.1f dB", 20 * math.log(display_value, 10))
    elseif name:find("pan") then
        return string.format("%.0f%%", display_value * 100)
    end
    if settings.envelope_value_format_mode == 3 then
        local abs_value = math.abs(display_value)
        if abs_value >= 10 then
            return string.format("%.0f", display_value)
        elseif abs_value >= 1 then
            return string.format("%.1f", display_value)
        end
        return string.format("%.2f", display_value)
    end
    return string.format("%.2f", display_value)
end

-- SWS reads every point of the envelope to answer this, so it is asked once per envelope
-- for as long as the project does not change
EnvelopeRanges = {}
function GetEnvelopePointValueRange(env)
    if not (r.BR_EnvAlloc and r.BR_EnvGetProperties and r.BR_EnvFree) then return nil end
    local change, project = r.GetProjectStateChangeCount(0), r.EnumProjects(-1)
    if EnvelopeRanges.change ~= change or EnvelopeRanges.project ~= project then
        EnvelopeRanges = { change = change, project = project }
    end
    local range = EnvelopeRanges[env]
    if not range then
        local br_env = r.BR_EnvAlloc(env, false)
        if not br_env then return nil end
        local _, _, _, _, _, _, min_value, max_value, _, _, fader_scaling = r.BR_EnvGetProperties(br_env)
        r.BR_EnvFree(br_env, false)
        range = { min = min_value, max = max_value, fader = fader_scaling }
        EnvelopeRanges[env] = range
    end
    return range.min, range.max, range.fader and r.GetEnvelopeScalingMode(env) or nil
end

function GetEnvelopePointLabelY(value, env_height, min_value, max_value, scaling_mode)
    local text_size = settings.envelope_point_text_size or settings.text_size
    local normalized = 0.5
    if min_value and max_value and max_value ~= min_value then
        local lo_value = min_value
        local hi_value = max_value
        if scaling_mode then
            lo_value = r.ScaleToEnvelopeMode(scaling_mode, min_value)
            hi_value = r.ScaleToEnvelopeMode(scaling_mode, max_value)
        end
        if hi_value ~= lo_value then
            normalized = 1 - ((value - lo_value) / (hi_value - lo_value))
        end
    end
    normalized = math.max(0, math.min(1, normalized))
    local point_y = env_height * normalized
    local offset = math.max(4, text_size * 0.35)
    local top_margin = 1
    local bottom_margin = env_height - 1
    local above_y = point_y - text_size - offset
    local below_y = point_y + offset
    if above_y >= top_margin then
        return above_y, point_y, 1
    end
    if below_y + text_size <= bottom_margin then
        return below_y, point_y, 2
    end
    return nil, point_y, 0
end

function EnvelopePointLabelOverlaps(labels, x1, y1, x2, y2)
    local padding = 2
    for _, label in ipairs(labels) do
        if x1 < label.x2 + padding and x2 > label.x1 - padding and y1 < label.y2 + padding and y2 > label.y1 - padding then
            return true
        end
    end
    return false
end

function GetEnvelopeTextColor(track, is_child)
    local color = settings.envelope_text_custom_color and settings.envelope_text_color or GetTextColor(track, is_child)
    return (color & 0xFFFFFF00) | ((settings.envelope_text_opacity * 255)//1)
end

function GetEnvelopePointTextColor(track, is_child, autoitem_idx)
    if autoitem_idx and autoitem_idx >= 0 and settings.automation_item_text_differentiate then
        local color = settings.automation_item_text_color
        return (color & 0xFFFFFF00) | ((settings.envelope_text_opacity * 255)//1)
    end
    return GetEnvelopeTextColor(track, is_child)
end

function ShouldDrawEnvelopePointValue(point_selected, env_selected, autoitem_selected)
    local mode = settings.envelope_values_visible_mode or 1
    if settings.show_envelope_point_values_selected_only and mode == 1 then
        mode = 2
    end
    if mode == 2 then
        return point_selected
    elseif mode == 3 then
        return point_selected or env_selected or autoitem_selected
    end
    return true
end

function DrawEnvelopeValueBackground(draw_list, x1, y1, x2, y2)
    if not settings.envelope_value_bg_enabled then return end
    local color = (settings.envelope_value_bg_color & 0xFFFFFF00) | ((settings.envelope_value_bg_opacity * 255)//1)
    r.ImGui_DrawList_AddRectFilled(draw_list, x1 - 3, y1 - 1, x2 + 3, y2 + 1, color, 3)
end

function DrawEnvelopeValueConnector(draw_list, text_x, text_y, text_width, text_size, point_x, point_y, color, placement)
    if not settings.envelope_value_connector_lines or placement == 0 then return end
    local label_x = text_x + text_width * 0.5
    local label_y = placement == 1 and (text_y + text_size) or text_y
    local line_color = (color & 0xFFFFFF00) | math.floor(((color & 0xFF) or 255) * 0.75)
    r.ImGui_DrawList_AddLine(draw_list, label_x, label_y, point_x, point_y, line_color, 1)
end

function DrawEnvelopePointValueSet(draw_list, env, env_name, autoitem_idx, drawn_labels, label_count, viewport_start, viewport_end, arrange_width, track_y, env_y, env_used_height, min_value, max_value, scaling_mode, text_color, text_size, WY, is_pinned, pinned_tracks_height, env_selected, autoitem_selected)
    local point_count = r.CountEnvelopePointsEx(env, autoitem_idx)
    if point_count < 1 then return label_count end
    local max_labels = settings.envelope_max_labels_per_lane or 80
    local low = 0
    local high = point_count - 1
    local start_idx = point_count
    while low <= high do
        local mid = (low + high) // 2
        local _, point_time = r.GetEnvelopePointEx(env, autoitem_idx, mid)
        if point_time >= viewport_start then
            start_idx = mid
            high = mid - 1
        else
            low = mid + 1
        end
    end
    -- the ends of the lane are the same for every point
    if scaling_mode and min_value and max_value then
        min_value = r.ScaleToEnvelopeMode(scaling_mode, min_value)
        max_value = r.ScaleToEnvelopeMode(scaling_mode, max_value)
    end
    scaling_mode = nil
    -- With more points than there is room for, one point per 2 pixels is looked at. Not when
    -- only selected points get a value: one of those could be skipped.
    local jump
    if r.GetEnvelopePointByTimeEx and ShouldDrawEnvelopePointValue(false, env_selected, autoitem_selected) then
        local in_view = r.GetEnvelopePointByTimeEx(env, autoitem_idx, viewport_end) - start_idx
        if in_view > arrange_width / 2 then jump = 2 * (viewport_end - viewport_start) / arrange_width end
    end
    -- from here on a label could end up left of its point, so its width has to be known
    local right_zone = RIGHT - scroll_size - text_size * 14
    local next_idx = start_idx
    while next_idx < point_count do
        local point_idx = next_idx
        local _, point_time, point_value, _, _, point_selected = r.GetEnvelopePointEx(env, autoitem_idx, point_idx)
        if point_time > viewport_end then break end
        next_idx = point_idx + 1
        if jump then
            next_idx = math.max(next_idx, r.GetEnvelopePointByTimeEx(env, autoitem_idx, point_time + jump))
        end
        local wanted = ShouldDrawEnvelopePointValue(point_selected, env_selected, autoitem_selected)
        local x = LEFT + arrange_width * (point_time - viewport_start) / (viewport_end - viewport_start)
        if wanted and x < right_zone then
            -- no room where the label would start: no need to make it
            local label_y = GetEnvelopePointLabelY(point_value, env_used_height, min_value, max_value, scaling_mode)
            local text_y = label_y and (WY + track_y + env_y + label_y)
            if not text_y or EnvelopePointLabelOverlaps(drawn_labels, x + 4, text_y, x + 4, text_y + text_size) then
                wanted = false
            end
        end
        if wanted then
            local label = FormatEnvelopePointValue(env, env_name, point_value)
            local text_width = r.ImGui_CalcTextSize(ctx, label)
            local text_x = x + 4
            if text_x + text_width > RIGHT - scroll_size then
                text_x = x - text_width - 4
            end
            local label_y, point_y, placement = GetEnvelopePointLabelY(point_value, env_used_height, min_value, max_value, scaling_mode)
            local text_y = label_y and (WY + track_y + env_y + label_y) or nil
            if text_y and (is_pinned or text_y >= WY + pinned_tracks_height) and not EnvelopePointLabelOverlaps(drawn_labels, text_x, text_y, text_x + text_width, text_y + text_size) then
                local absolute_point_y = WY + track_y + env_y + point_y
                DrawEnvelopeValueConnector(draw_list, text_x, text_y, text_width, text_size, x, absolute_point_y, text_color, placement)
                DrawEnvelopeValueBackground(draw_list, text_x, text_y, text_x + text_width, text_y + text_size)
                r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, label)
                table.insert(drawn_labels, {x1 = text_x, y1 = text_y, x2 = text_x + text_width, y2 = text_y + text_size})
                label_count = label_count + 1
                if label_count >= max_labels then return label_count end
            end
        end
    end
    return label_count
end

function DrawEnvelopePointValues(draw_list, track, track_y, WY, is_pinned, pinned_tracks_height, is_child)
    if not settings.show_envelope_point_values or settings.hide_all_labels then return end
    if not (r.CountEnvelopePointsEx and r.GetEnvelopePointEx) then return end
    local viewport_start, viewport_end = r.GetSet_ArrangeView2(0, false, 0, 0)
    local arrange_width = RIGHT - LEFT - scroll_size
    if arrange_width <= 0 or viewport_end <= viewport_start then return end
    local pixels_per_second = arrange_width / (viewport_end - viewport_start)
    if settings.envelope_value_zoom_threshold and settings.envelope_value_zoom_threshold > 0 and pixels_per_second < settings.envelope_value_zoom_threshold then return end
    local env_count = r.CountTrackEnvelopes(track)
    local text_size = settings.envelope_point_text_size or settings.text_size
    local text_color = GetEnvelopeTextColor(track, is_child)
    local env_point_font = GetEnvelopePointFont()
    if env_point_font then
        r.ImGui_PushFont(ctx, env_point_font)
    end
    for env_idx = 0, env_count - 1 do
        local env = r.GetTrackEnvelope(track, env_idx)
        local env_height = r.GetEnvelopeInfo_Value(env, "I_TCPH") / screen_scale
        local env_used_height = r.GetEnvelopeInfo_Value(env, "I_TCPH_USED") / screen_scale
        local env_y = r.GetEnvelopeInfo_Value(env, "I_TCPY") / screen_scale
        if env_used_height > 0 and env_height >= text_size + 4 and env_y > 0 then
            local min_value, max_value, scaling_mode = GetEnvelopePointValueRange(env)
            local _, env_name = r.GetEnvelopeName(env)
            local env_selected = r.GetSelectedEnvelope(0) == env
            local drawn_labels = {}
            local label_count = DrawEnvelopePointValueSet(draw_list, env, env_name, -1, drawn_labels, 0, viewport_start, viewport_end, arrange_width, track_y, env_y, env_used_height, min_value, max_value, scaling_mode, text_color, text_size, WY, is_pinned, pinned_tracks_height, env_selected, false)
            local automation_item_count = r.CountAutomationItems and r.CountAutomationItems(env) or 0
            for autoitem_idx = 0, automation_item_count - 1 do
                if label_count >= (settings.envelope_max_labels_per_lane or 80) then break end
                local ai_pos = r.GetSetAutomationItemInfo(env, autoitem_idx, "D_POSITION", 0, false)
                local ai_len = r.GetSetAutomationItemInfo(env, autoitem_idx, "D_LENGTH", 0, false)
                if ai_pos + ai_len >= viewport_start and ai_pos <= viewport_end then
                    local ai_selected = r.GetSetAutomationItemInfo(env, autoitem_idx, "D_UISEL", 0, false) == 1
                    local ai_text_color = GetEnvelopePointTextColor(track, is_child, autoitem_idx)
                    label_count = DrawEnvelopePointValueSet(draw_list, env, env_name, autoitem_idx, drawn_labels, label_count, viewport_start, viewport_end, arrange_width, track_y, env_y, env_used_height, min_value, max_value, scaling_mode, ai_text_color, text_size, WY, is_pinned, pinned_tracks_height, env_selected, ai_selected)
                end
            end
        end
    end
    if env_point_font then
        r.ImGui_PopFont(ctx)
    end
end

-- Width of a picture divided by its height, 1 = square. Of a toolbar icon only the first of
-- its three pictures counts. Kept per file, so the picture is measured once.
icon_shapes = {}
function IconShape(icon_path, image)
    local shape = icon_shapes[icon_path]
    if not shape then
        image = image or track_icon_manager.GetIconImage(icon_path)
        if not image or not r.ImGui_ValidatePtr(image, 'ImGui_Image*') then return 1 end
        local width, height = r.ImGui_Image_GetSize(image)
        if not width or width <= 0 or not height or height <= 0 then return 1 end
        if icon_path:find("toolbar_icons") then width = width / 3 end
        shape = width / height
        if math.abs(shape - 1) < 0.02 then shape = 1 end
        icon_shapes[icon_path] = shape
    end
    return shape
end

-- Width a track's icon is drawn with (its height is always the Size setting), nil without an icon
function TrackIconWidth(track)
    if not settings.show_track_icons then return nil end
    local icon_path = track_icon_manager.GetTrackIcon(track, settings.use_tcp_icons)
    if not icon_path then return nil end
    return settings.icon_size * (settings.icon_keep_ratio and IconShape(icon_path) or 1)
end

-- How far a label moves aside when the extra width of its icon would stick out of the arrange
function TrackIconShift(track)
    if not settings.icon_keep_ratio or settings.text_centered then return 0 end
    local at_edge = settings.right_align and 2 or 1
    if settings.icon_position ~= at_edge then return 0 end
    local width = TrackIconWidth(track)
    if not width or width <= settings.icon_size then return 0 end
    local room = settings.horizontal_offset + (settings.right_align and 20 or 0)
    local shift = math.max(0, math.min(width + settings.icon_spacing - room, width - settings.icon_size))
    return settings.right_align and -shift or shift
end

function RenderTrackIcon(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, keep_text_aligned)
    if not settings.show_track_icons then return text_x end
    text_x = text_x + TrackIconShift(track)
    
    local icon_path = track_icon_manager.GetTrackIcon(track, settings.use_tcp_icons)
    if not icon_path then return text_x end
    
    local icon_img = track_icon_manager.GetIconImage(icon_path)
    if not icon_img or not r.ImGui_ValidatePtr(icon_img, 'ImGui_Image*') then 
        return text_x 
    end
    
    local icon_size = settings.icon_size
    local icon_width = TrackIconWidth(track) or icon_size
    local icon_spacing = settings.icon_spacing
    
    local icon_y = WY + track_y + (track_height * 0.5) - (icon_size * 0.5) + vertical_offset
    
    if not is_pinned and icon_y < WY + pinned_tracks_height then 
        return text_x 
    end
    
    local icon_x
    local adjusted_text_x = text_x
    
    if settings.icon_position == 1 then 
        if keep_text_aligned then
            icon_x = text_x - icon_width - icon_spacing
        else
            icon_x = text_x
            adjusted_text_x = text_x + icon_width + icon_spacing
        end
    else 
        icon_x = text_x + text_width + icon_spacing
    end
    
    local uv0_x, uv0_y = 0, 0
    local uv1_x, uv1_y = icon_path:find("toolbar_icons") and 0.33 or 1, 1
    local tint_col = r.ImGui_ColorConvertDouble4ToU32(1, 1, 1, settings.icon_opacity)
    
    r.ImGui_DrawList_AddImage(
        draw_list, icon_img,
        icon_x, icon_y,
        icon_x + icon_width, icon_y + icon_size,
        uv0_x, uv0_y, uv1_x, uv1_y,
        tint_col
    )
    
    return adjusted_text_x
end

function IsTrackFrozen(track)
    local freeze_count = r.GetMediaTrackInfo_Value(track, "I_FREEZECOUNT")
    return freeze_count > 0
end

-- A line of a note, cut to the length in the settings and to the room there is. Returns text, width
function NoteLine(line, room)
    local scale = settings.note_text_size / settings.text_size
    local most = settings.note_text_length
    local text = TrackNotes.shorten(line, most)
    local width = r.ImGui_CalcTextSize(ctx, text) * scale
    while width > room do
        most = math.min(most, utf8.len(text) or #text)
        most = math.min(most - 1, math.floor(most * room / width) - 1)
        if most < 3 then return nil, 0 end
        text = TrackNotes.shorten(line, most)
        width = r.ImGui_CalcTextSize(ctx, text) * scale
    end
    return text, width
end

-- The lines of a note under each other from y, as many as fit in the track. align: 0 = x is the
-- left side of the text, 0.5 = the middle, 1 = the right side
function DrawNoteLines(draw_list, track, x, y, align, count, bottom, top)
    local size = settings.note_text_size
    local color = (settings.note_text_color & 0xFFFFFF00) | ((settings.icon_opacity * 255) // 1 | 0)
    local first, last = LEFT + 2, RIGHT - scroll_size - 2
    local room = align == 0 and last - x or align == 1 and x - first or 2 * math.min(x - first, last - x)
    local lines = TrackNotes.lines(track)
    for i = 1, math.min(count, #lines) do
        if y + size > bottom then break end
        local text, width = NoteLine(lines[i], room)
        if text and y >= top then
            r.ImGui_DrawList_AddTextEx(draw_list, GetActiveFont(), size, x - width * align, y, color, text)
        end
        y = y + size + 2
    end
end

-- The icon beside the name, on the side where there is room, after what else stands there; the text
-- after the icon or below the name. extra = width of the parent label and the info line, which are
-- always on that side.
function RenderNote(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, extra)
    local icon, text = settings.show_note_icon, settings.show_note_text
    if not icon and not text or not TrackNotes.has(track) then return end
    local middle = WY + track_y + (track_height * 0.5) + vertical_offset
    local top = is_pinned and -math.huge or WY + pinned_tracks_height
    local bottom = WY + track_y + track_height

    local freeze_left = settings.icon_position ~= 1
    local left = settings.right_align == true
    if settings.text_centered then left = freeze_left end
    local offset = settings.icon_spacing + 10 + extra
    local icon_width = (settings.icon_position == 1) == left and TrackIconWidth(track)
    if icon_width then offset = offset + icon_width + settings.icon_spacing end
    if settings.show_freeze_icon and not settings.freeze_icon_free_position and freeze_left == left and IsTrackFrozen(track) then
        offset = offset + settings.icon_size * 0.65 + 6
    end
    if icon then
        local size = settings.note_icon_size
        local width = TrackNotes.width(size)
        if middle - size * 0.5 >= top then
            local x = left and text_x - offset - width or text_x + text_width + offset
            TrackNotes.draw(draw_list, x, middle - size * 0.5, size, settings.note_icon_color, settings.icon_opacity)
        end
        offset = offset + width + 6
    end
    if not text then return end
    if settings.note_text_place == 2 then
        local x = left and text_x - offset or text_x + text_width + offset
        DrawNoteLines(draw_list, track, x, middle - settings.note_text_size * 0.5, left and 1 or 0, 1, math.huge, top)
    else
        local align = settings.text_centered and 0.5 or settings.right_align and 1 or 0
        local half = settings.text_size * 0.5 + (settings.show_label and settings.label_height_padding or 0)
        if icon then half = math.max(half, settings.note_icon_size * 0.5) end
        DrawNoteLines(draw_list, track, text_x + text_width * align, middle + half + 3, align, settings.note_text_lines, bottom, top)
    end
end

-- The freeze icon and the note of a track whose name is not shown: where the name would begin, after the
-- parent label when that is there
function RenderIconsWithoutName(draw_list, track, track_y, track_height, WX, WY, is_pinned, pinned_tracks_height, parent_label)
    local freeze = settings.show_freeze_icon and settings.freeze_icon_without_name and IsTrackFrozen(track)
    local has_note = settings.note_icon_without_name and (settings.show_note_icon or settings.show_note_text) and TrackNotes.has(track)
    local note = has_note and settings.show_note_icon
    local lines = has_note and settings.show_note_text and TrackNotes.lines(track) or {}
    if not freeze and not note and #lines == 0 then return end

    local vertical_offset = (track_height * settings.vertical_offset) / 100
    local in_row = freeze and not settings.freeze_icon_free_position
    local freeze_size = settings.icon_size * 0.65
    local note_size = settings.note_icon_size
    local note_width = note and TrackNotes.width(note_size) or 0
    local width = (in_row and freeze_size or 0) + (in_row and note and 6 or 0) + note_width

    local before = 0
    if parent_label then
        local parents, names = GetAllParentTracks(track), ""
        for i = #parents, 1, -1 do
            local _, name = r.GetTrackName(parents[i])
            names = names .. TruncateTrackName(name, settings.track_name_length) .. " / "
        end
        if names ~= "" then before = r.ImGui_CalcTextSize(ctx, names) + 10 + settings.icon_spacing end
    end

    -- Beside: the text on the row of the icons, further from the edge. Below, or without icons: the
    -- icons have the place to themselves
    local centered = settings.text_centered and settings.auto_center
    local right = settings.right_align and not settings.text_centered
    local beside = #lines > 0 and width > 0 and settings.note_text_place == 2
    local row = width
    if beside and centered then
        local _, text_width = NoteLine(lines[1], RIGHT - LEFT - scroll_size - 40 - width)
        row = width + 6 + text_width
    end

    local x
    if centered then
        x = LEFT + (RIGHT - LEFT - scroll_size - row) / 2
    elseif right then
        x = RIGHT - scroll_size - 20 - settings.horizontal_offset - before - width
    else
        x = WX + settings.horizontal_offset + before
    end

    local middle = WY + track_y + (track_height * 0.5) + vertical_offset
    local top = is_pinned and -math.huge or WY + pinned_tracks_height
    if #lines > 0 then
        local align = centered and 0.5 or right and 1 or 0
        if beside then
            DrawNoteLines(draw_list, track, right and x - 6 or x + width + 6, middle - settings.note_text_size * 0.5,
                right and 1 or 0, 1, math.huge, top)
        else
            local half = math.max(note and note_size * 0.5 or 0, in_row and freeze_size * 0.5 or 0)
            local y = half > 0 and middle + half + 3 or middle - settings.note_text_size * 0.5
            local below = settings.note_text_place ~= 2
            DrawNoteLines(draw_list, track, x + width * align, y, align, below and settings.note_text_lines or 1,
                below and WY + track_y + track_height or math.huge, top)
        end
    end

    if freeze then
        -- RenderFreezeIcon wants the place of a name: the one that puts the icon at x
        local gap = settings.icon_spacing + 10
        local name_x = settings.icon_position == 1 and x - gap or x + freeze_size + gap
        RenderFreezeIcon(draw_list, track, track_y, track_height, name_x, 0, vertical_offset, WY, is_pinned, pinned_tracks_height, 0)
        if in_row then x = x + freeze_size + 6 end
    end
    if note and middle - note_size * 0.5 >= top then
        TrackNotes.draw(draw_list, x, middle - note_size * 0.5, note_size, settings.note_icon_color, settings.icon_opacity)
    end
end

local freeze_icon_bounds = nil
local pending_free_freeze_icons = {}

function RenderFreezeIcon(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, additional_offset)
    if not settings.show_freeze_icon then return end
    if not IsTrackFrozen(track) then return end
    
    if not freeze_icon_image or not r.ImGui_ValidatePtr(freeze_icon_image, 'ImGui_Image*') then
        if r.file_exists(freeze_icon_path) then
            freeze_icon_image = r.ImGui_CreateImage(freeze_icon_path)
            if freeze_icon_image then
                r.ImGui_Attach(ctx, freeze_icon_image)
            end
        end
    end
    
    if not freeze_icon_image or not r.ImGui_ValidatePtr(freeze_icon_image, 'ImGui_Image*') then
        return
    end
    
    local freeze_icon_scale = 0.65
    local icon_size = settings.icon_size * freeze_icon_scale
    
    local icon_x, icon_y
    
    if settings.freeze_icon_free_position then
        local tcp_y_rel = r.GetMediaTrackInfo_Value(track, "I_TCPY") / screen_scale
        local track_h = r.GetMediaTrackInfo_Value(track, "I_TCPH") / screen_scale
        local track_top_y = TOP + tcp_y_rel
        local center_y = track_top_y + (track_h * 0.5) - (icon_size * 0.5)
        
        -- measured from the arrange, not from the screen: a locked icon stays put when the REAPER
        -- window moves (freeze_icon_locked_x is still written for older versions)
        icon_x = LEFT + 50 + settings.freeze_icon_offset_x
        if settings.freeze_icon_lock_position and settings.freeze_icon_locked_x then
            icon_y = track_top_y + (settings.freeze_icon_locked_y or 0)
        else
            icon_y = center_y + settings.freeze_icon_offset_y
        end
        
        table.insert(pending_free_freeze_icons, {
            x = icon_x, 
            y = icon_y, 
            size = icon_size, 
            track = track
        })
        return
    else
        icon_y = WY + track_y + (track_height * 0.5) - (icon_size * 0.5) + vertical_offset
        
        if not is_pinned and icon_y < WY + pinned_tracks_height then 
            return
        end
        
        additional_offset = additional_offset or 0
        
        if settings.icon_position == 1 then
            icon_x = text_x + text_width + settings.icon_spacing + 10 + additional_offset
        else
            icon_x = text_x - icon_size - settings.icon_spacing - 10 - additional_offset
        end
    end
    
    local tint_col = r.ImGui_ColorConvertDouble4ToU32(1, 1, 1, settings.icon_opacity)
    
    r.ImGui_DrawList_AddImage(
        draw_list, freeze_icon_image,
        icon_x, icon_y,
        icon_x + icon_size, icon_y + icon_size,
        0, 0, 1, 1,
        tint_col
    )
end

function RenderFreeFreezeIcons()
    freeze_icon_bounds = nil
    
    if not settings.freeze_icon_free_position then 
        pending_free_freeze_icons = {}
        return 
    end
    if #pending_free_freeze_icons == 0 then return end
    if not freeze_icon_image or not r.ImGui_ValidatePtr(freeze_icon_image, 'ImGui_Image*') then return end
    
    local tint_col = r.ImGui_ColorConvertDouble4ToU32(1, 1, 1, settings.icon_opacity)
    
    for idx, icon_data in ipairs(pending_free_freeze_icons) do
        local win_flags = r.ImGui_WindowFlags_NoTitleBar() |
                          r.ImGui_WindowFlags_NoResize() |
                          r.ImGui_WindowFlags_NoMove() |
                          r.ImGui_WindowFlags_NoScrollbar() |
                          r.ImGui_WindowFlags_NoSavedSettings() |
                          r.ImGui_WindowFlags_NoFocusOnAppearing() |
                          r.ImGui_WindowFlags_NoDocking() |
                          r.ImGui_WindowFlags_NoBackground() |
                          r.ImGui_WindowFlags_NoNav() |
                          r.ImGui_WindowFlags_NoInputs()
        
        r.ImGui_SetNextWindowPos(ctx, icon_data.x, icon_data.y)
        r.ImGui_SetNextWindowSize(ctx, icon_data.size, icon_data.size)
        
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 0)
        
        local visible = r.ImGui_Begin(ctx, "##FreezeIcon" .. idx, true, win_flags)
        if visible then
            local dl = r.ImGui_GetWindowDrawList(ctx)
            r.ImGui_DrawList_AddImage(
                dl, freeze_icon_image,
                icon_data.x, icon_data.y,
                icon_data.x + icon_data.size, icon_data.y + icon_data.size,
                0, 0, 1, 1,
                tint_col
            )
            r.ImGui_End(ctx)
        end
        
        r.ImGui_PopStyleVar(ctx, 2)
        
        if not freeze_icon_bounds then
            freeze_icon_bounds = icon_data
        end
    end
    
    pending_free_freeze_icons = {}
end

function HandleFreezeIconDrag()
    if not settings.freeze_icon_free_position then return end
    if settings.freeze_icon_lock_position then return end
    if not freeze_icon_bounds then return end
    
    local bounds = freeze_icon_bounds
    local mouse_x, mouse_y = r.GetMousePosition()
    mouse_x, mouse_y = r.ImGui_PointConvertNative(ctx, mouse_x, mouse_y)
    
    local is_hovered = mouse_x >= bounds.x and mouse_x <= bounds.x + bounds.size and
                       mouse_y >= bounds.y and mouse_y <= bounds.y + bounds.size
    
    local mouse_down = r.JS_Mouse_GetState(1) == 1
    
    if is_hovered or freeze_icon_dragging then
        local hand_cursor = r.JS_Mouse_LoadCursor(32649)
        if hand_cursor then
            r.JS_Mouse_SetCursor(hand_cursor)
        end
    end
    
    if is_hovered and mouse_down and not freeze_icon_dragging then
        freeze_icon_dragging = true
        freeze_icon_drag_start_x = mouse_x
        freeze_icon_drag_start_y = mouse_y
        freeze_icon_drag_offset_x = settings.freeze_icon_offset_x
        freeze_icon_drag_offset_y = settings.freeze_icon_offset_y
    end
    
    if freeze_icon_dragging then
        if mouse_down then
            local delta_x = mouse_x - freeze_icon_drag_start_x
            local delta_y = mouse_y - freeze_icon_drag_start_y
            settings.freeze_icon_offset_x = freeze_icon_drag_offset_x + delta_x
            settings.freeze_icon_offset_y = freeze_icon_drag_offset_y + delta_y
        else
            freeze_icon_dragging = false
            SaveSettings()
        end
    end
    
    freeze_icon_bounds = nil
end

function DrawTrackIcon(track, x, y)
    local retval, icon_data = r.GetTrackIcon(track)
    if retval > 0 and icon_data then
        local icon_texture = r.ImGui_CreateImage(icon_data)
        if icon_texture then
            r.ImGui_DrawList_AddImage(draw_list, icon_texture, x, y, x + 16, y + 16)
            r.ImGui_Image_Destroy(icon_texture)
        end
    end
end

function SetButtonState(set)
    local is_new_value, filename, sec, cmd, mode, resolution, val = reaper.get_action_context()
    reaper.SetToggleCommandState(sec, cmd, set or 0)
    reaper.RefreshToolbar2(sec, cmd)
end

function CheckNeedsUpdate()
    return not (settings.show_child_tracks or 
                settings.show_normal_tracks or
                settings.show_parent_tracks or 
                settings.show_parent_label)
end

function CheckTrackColorUpdate()
    return not (settings.show_parent_colors or 
                settings.show_child_colors or 
                settings.show_normal_colors)
end

function ResetRenderContext()
    ctx = r.ImGui_CreateContext('Track Names')
    system_fonts.font, system_fonts.key = nil, nil
    r.ImGui_Attach(ctx, settings_font)
    for _, font in ipairs(font_objects) do
        r.ImGui_Attach(ctx, font)
    end
end

local function NativeToRGBA(native_color, alpha)
    local red, green, blue = 204, 204, 204
    if native_color and native_color ~= 0 then
        red, green, blue = r.ColorFromNative(native_color)
    end
    local a = math.floor(math.max(0, math.min(1, alpha)) * 255 + 0.5)
    return (red << 24) | (green << 16) | (blue << 8) | a
end

function DrawActivityGlow(draw_list, track, track_y, track_height, native_color, window_y, pinned_height, now)
    local peak = math.max(r.Track_GetPeakInfo(track, 0), r.Track_GetPeakInfo(track, 1))

    local state = activity_glow_state[track]
    if not state then
        state = {level = 0, clip_until = 0, t = now}
        activity_glow_state[track] = state
    end

    -- Niveau naar 0..1 tussen floor en 0 dBFS; snel aan, lineair uit over release_ms
    local target = 0
    if peak > 0 then
        local db = 20 * math.log(peak, 10)
        local floor_db = settings.activity_glow_floor_db
        target = math.max(0, math.min(1, (db - floor_db) / -floor_db))
    end
    local dt = now - state.t
    state.t = now
    if target >= state.level then
        state.level = target
    else
        state.level = math.max(target, state.level - dt / (settings.activity_glow_release_ms / 1000))
    end
    if settings.activity_glow_clip_flash and peak >= 1.0 then
        state.clip_until = now + 0.6
    end

    local clipping = now < state.clip_until
    local level = state.level
    if level <= 0.001 and not clipping then return end

    -- Pinned tracks: niet tekenen onder het gepinde gebied
    local top = track_y
    pinned_height = pinned_height or 0
    if pinned_height > 0 and top < pinned_height then
        if track_y + track_height <= pinned_height then return end
        top = pinned_height
    end
    local y1 = window_y + top
    local y2 = window_y + track_y + track_height

    local glow_color = clipping and r.ColorToNative(255, 40, 40) or native_color
    local mode = settings.activity_glow_mode

    if mode ~= 1 then
        local alpha = settings.activity_glow_color_intensity * (clipping and math.max(level, 0.6) or level)
        r.ImGui_DrawList_AddRectFilled(draw_list, LEFT, y1, RIGHT - scroll_size, y2, NativeToRGBA(glow_color, alpha))
    end

    if mode ~= 2 then
        local w = settings.activity_glow_bar_width
        local x1, x2, halo_x1, halo_x2
        if settings.activity_glow_bar_side == 2 then
            x2 = RIGHT - scroll_size
            x1 = x2 - w
            halo_x1, halo_x2 = x1 - w * 2, x1
        else
            x1 = LEFT
            x2 = x1 + w
            halo_x1, halo_x2 = x2, x2 + w * 2
        end
        -- Balk vult van onder naar boven met het niveau, plus een zachte halo ernaast
        local fill = clipping and 1 or level
        local fill_top = math.max(y1, y2 - (y2 - (window_y + track_y)) * fill)
        r.ImGui_DrawList_AddRectFilled(draw_list, x1, y1, x2, y2, NativeToRGBA(glow_color, 0.12))
        r.ImGui_DrawList_AddRectFilled(draw_list, x1, fill_top, x2, y2, NativeToRGBA(glow_color, 0.45 + 0.55 * fill))
        local halo_in = NativeToRGBA(glow_color, 0.35 * fill)
        local halo_out = NativeToRGBA(glow_color, 0)
        local left_col = settings.activity_glow_bar_side == 2 and halo_out or halo_in
        local right_col = settings.activity_glow_bar_side == 2 and halo_in or halo_out
        r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, halo_x1, fill_top, halo_x2, y2, left_col, right_col, right_col, left_col)
    end
end

function RenderSolidOverlay(draw_list, track, track_y, track_height, color, window_y, pinned_height)
    local window_draw_list = r.ImGui_GetWindowDrawList(ctx)
    
    pinned_height = pinned_height or 0
    
    if pinned_height > 0 and track_y < pinned_height then
        if track_y + track_height <= pinned_height then
            goto draw_envelope_overlay
        end
        local actual_y = window_y + pinned_height
        local actual_height = track_height - (pinned_height - track_y)
        
        r.ImGui_DrawList_AddRectFilled(
            window_draw_list,
            LEFT,
            actual_y,
            RIGHT - scroll_size,
            actual_y + actual_height,
            color
        )
    else
        r.ImGui_DrawList_AddRectFilled(
            window_draw_list,
            LEFT,
            window_y + track_y,
            RIGHT - scroll_size,
            window_y + track_y + track_height,
            color
        )
    end

    ::draw_envelope_overlay::
    local track_env_cnt = r.CountTrackEnvelopes(track)
    if track_env_cnt > 0 and settings.show_envelope_colors and not settings.disable_all_color_overlays then
        local env_y = track_y + track_height
        local env_height = (r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale) - track_height
        local env_color = (color & 0xFFFFFF00) | ((settings.envelope_color_intensity * settings.overlay_alpha * 255)//1)
        
        if pinned_height > 0 and env_y < pinned_height then
            if env_y + env_height <= pinned_height then
                return
            end
            local actual_env_y = window_y + pinned_height
            local actual_env_height = env_height - (pinned_height - env_y)
            r.ImGui_DrawList_AddRectFilled(
                window_draw_list,
                LEFT,
                actual_env_y,
                RIGHT - scroll_size,
                actual_env_y + actual_env_height,
                env_color
            )
        else
            r.ImGui_DrawList_AddRectFilled(
                window_draw_list,
                LEFT,
                window_y + env_y,
                RIGHT - scroll_size,
                window_y + env_y + env_height,
                env_color
            )
        end
    end
end

function RenderGradientRect(draw_list, x1, y1, x2, y2, color, intensity)
    local alpha_start = intensity and (settings.gradient_start_alpha_cached * intensity)//1 or settings.gradient_start_alpha_cached
    local alpha_end = intensity and (settings.gradient_end_alpha_cached * intensity)//1 or settings.gradient_end_alpha_cached

    if settings.gradient_direction == 1 then
        r.ImGui_DrawList_AddRectFilledMultiColor(
            draw_list, x1, y1, x2, y2,
            (color & 0xFFFFFF00) | alpha_start,
            (color & 0xFFFFFF00) | alpha_end,
            (color & 0xFFFFFF00) | alpha_end,
            (color & 0xFFFFFF00) | alpha_start
        )
    else
        r.ImGui_DrawList_AddRectFilledMultiColor(
            draw_list, x1, y1, x2, y2,
            (color & 0xFFFFFF00) | alpha_start,
            (color & 0xFFFFFF00) | alpha_start,
            (color & 0xFFFFFF00) | alpha_end,
            (color & 0xFFFFFF00) | alpha_end
        )
    end
end

function GetMasterTrackBackgroundColor(master_track)
    local selected = r.IsTrackSelected(master_track)
    local theme_color = selected and "selcol_tr2_bg" or "col_tr2_bg"
    local native_color = r.GetThemeColor(theme_color, 0)
    local red, green, blue = r.ColorFromNative(native_color)
    return r.ImGui_ColorConvertDouble4ToU32(red / 255, green / 255, blue / 255, settings.master_gap_track_bg_opacity)
end
  
function RenderGradientOverlay(draw_list, track, track_y, track_height, color, window_y, is_parent, pinned_height)    
    local window_draw_list = r.ImGui_GetWindowDrawList(ctx)
    
    pinned_height = pinned_height or 0
    -- drawn solid instead of as a gradient: darker parents, and tracks with an opacity of their own
    local own_shade = TrackShade.get(track)
    local solid
    if own_shade then
        solid = own_shade.alpha ~= nil
    else
        solid = is_parent and settings.darker_parent_tracks and
            (not r.GetParentTrack(track) or settings.nested_parents_darker) and
            not (settings.exclude_hide_color and IsTrackExcluded(track))
    end
    
    if pinned_height > 0 and track_y < pinned_height then
        if track_y + track_height <= pinned_height then
            goto draw_envelope_overlay
        end
        local actual_y = window_y + pinned_height
        local actual_height = track_height - (pinned_height - track_y)
        
        if solid then
            r.ImGui_DrawList_AddRectFilled(
                window_draw_list,
                LEFT,
                actual_y,
                RIGHT - scroll_size,
                actual_y + actual_height,
                color
            )
        else
            RenderGradientRect(
                window_draw_list,
                LEFT,
                actual_y,
                RIGHT - scroll_size,
                actual_y + actual_height,
                color
            )
        end
    else
        if solid then
            r.ImGui_DrawList_AddRectFilled(
                window_draw_list,
                LEFT,
                window_y + track_y,
                RIGHT - scroll_size,
                window_y + track_y + track_height,
                color
            )
        else
            RenderGradientRect(
                window_draw_list,
                LEFT,
                window_y + track_y,
                RIGHT - scroll_size,
                window_y + track_y + track_height,
                color
            )
        end
    end

    ::draw_envelope_overlay::
    local track_env_cnt = r.CountTrackEnvelopes(track)
    if track_env_cnt > 0 and settings.show_envelope_colors and not settings.disable_all_color_overlays then
        local env_y = track_y + track_height
        local env_height = (r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale) - track_height
        
        if pinned_height > 0 and env_y < pinned_height then
            if env_y + env_height <= pinned_height then
                return
            end
            local actual_env_y = window_y + pinned_height
            local actual_env_height = env_height - (pinned_height - env_y)
            RenderGradientRect(
                window_draw_list,
                LEFT,
                actual_env_y,
                RIGHT - scroll_size,
                actual_env_y + actual_env_height,
                color,
                settings.envelope_color_intensity
            )
        else
            RenderGradientRect(
                window_draw_list,
                LEFT,
                window_y + env_y,
                RIGHT - scroll_size,
                window_y + env_y + env_height,
                color,
                settings.envelope_color_intensity
            )
        end
    end
end

function DrawFolderBorderLine(draw_list,x1,y1,x2,y2,color,thickness)
    r.ImGui_DrawList_AddLine(draw_list,x1,y1,x2,y2,color,thickness)
end

function DrawTrackBorderLine(draw_list,x1,y1,x2,y2,color,thickness)
    r.ImGui_DrawList_AddLine(draw_list,x1, y1, x2, y2,color,thickness)
end

function DrawTrackBorders(draw_list, track, track_y, track_height, border_color, WY, is_pinned, pinned_tracks_height)
    is_pinned = is_pinned or false
    pinned_tracks_height = pinned_tracks_height or 0
    
    if pinned_tracks_height > 0 and not is_pinned and track_y < pinned_tracks_height then
        if track_y + track_height <= pinned_tracks_height then
            goto draw_envelope_borders
        end
        local actual_y = pinned_tracks_height
        local actual_height = track_height - (pinned_tracks_height - track_y)
        
        if settings.track_border_left then
            DrawTrackBorderLine(draw_list, LEFT + settings.border_thickness/2, WY + actual_y,
                LEFT + settings.border_thickness/2, WY + actual_y + actual_height,
                border_color, settings.border_thickness)
        end
        if settings.track_border_right then
            DrawTrackBorderLine(draw_list, RIGHT - scroll_size - settings.border_thickness/2, WY + actual_y,
                RIGHT - scroll_size - settings.border_thickness/2, WY + actual_y + actual_height,
                border_color, settings.border_thickness)
        end
        if settings.track_border_bottom then
            DrawTrackBorderLine(draw_list, LEFT, WY + track_y + track_height - settings.border_thickness/2,
                RIGHT - scroll_size, WY + track_y + track_height - settings.border_thickness/2,
                border_color, settings.border_thickness)
        end
    else
        if settings.track_border_left then
            DrawTrackBorderLine(draw_list, LEFT + settings.border_thickness/2, WY + track_y,
                LEFT + settings.border_thickness/2, WY + track_y + track_height,
                border_color, settings.border_thickness)
        end
        if settings.track_border_right then
            DrawTrackBorderLine(draw_list, RIGHT - scroll_size - settings.border_thickness/2, WY + track_y,
                RIGHT - scroll_size - settings.border_thickness/2, WY + track_y + track_height,
                border_color, settings.border_thickness)
        end
        if settings.track_border_top then
            DrawTrackBorderLine(draw_list, LEFT, WY + track_y + settings.border_thickness/2,
                RIGHT - scroll_size, WY + track_y + settings.border_thickness/2,
                border_color, settings.border_thickness)
        end
        if settings.track_border_bottom then
            DrawTrackBorderLine(draw_list, LEFT, WY + track_y + track_height - settings.border_thickness/2,
                RIGHT - scroll_size, WY + track_y + track_height - settings.border_thickness/2,
                border_color, settings.border_thickness)
        end
    end
    
    ::draw_envelope_borders::
    local track_env_cnt = r.CountTrackEnvelopes(track)
    if track_env_cnt > 0 then
        local env_y = track_y + track_height
        local env_height = (r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale) - track_height
        
        if pinned_tracks_height > 0 and not is_pinned and env_y < pinned_tracks_height then
            if env_y + env_height <= pinned_tracks_height then
                return 
            end
            local actual_env_y = pinned_tracks_height
            local actual_env_height = env_height - (pinned_tracks_height - env_y)
            
            if settings.track_border_left then
                DrawTrackBorderLine(draw_list, LEFT + settings.border_thickness/2, WY + actual_env_y,
                    LEFT + settings.border_thickness/2, WY + actual_env_y + actual_env_height,
                    border_color, settings.border_thickness)
            end
            if settings.track_border_right then
                DrawTrackBorderLine(draw_list, RIGHT - scroll_size - settings.border_thickness/2, WY + actual_env_y,
                    RIGHT - scroll_size - settings.border_thickness/2, WY + actual_env_y + actual_env_height,
                    border_color, settings.border_thickness)
            end
            if settings.track_border_bottom then
                DrawTrackBorderLine(draw_list, LEFT, WY + env_y + env_height - settings.border_thickness/2,
                    RIGHT - scroll_size, WY + env_y + env_height - settings.border_thickness/2,
                    border_color, settings.border_thickness)
            end
        else
            if settings.track_border_left then
                DrawTrackBorderLine(draw_list, LEFT + settings.border_thickness/2, WY + env_y,
                    LEFT + settings.border_thickness/2, WY + env_y + env_height,
                    border_color, settings.border_thickness)
            end
            if settings.track_border_right then
                DrawTrackBorderLine(draw_list, RIGHT - scroll_size - settings.border_thickness/2, WY + env_y,
                    RIGHT - scroll_size - settings.border_thickness/2, WY + env_y + env_height,
                    border_color, settings.border_thickness)
            end
            if settings.track_border_bottom then
                DrawTrackBorderLine(draw_list, LEFT, WY + env_y + env_height - settings.border_thickness/2,
                    RIGHT - scroll_size, WY + env_y + env_height - settings.border_thickness/2,
                    border_color, settings.border_thickness)
            end
        end
    end
end

function DrawFolderBorders(draw_list, track, track_y, track_height, border_color, WY, is_pinned, pinned_tracks_height)
    is_pinned = is_pinned or false
    pinned_tracks_height = pinned_tracks_height or 0
    
    local depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
    if depth == 1 then
        local start_idx, end_idx = GetFolderBoundaries(track)
        if start_idx and end_idx then
            local has_visible_children = false
            for i = start_idx + 1, end_idx do
                local child = r.GetTrack(0, i)
                local child_height = r.GetMediaTrackInfo_Value(child, "I_TCPH") / screen_scale
                if child_height > 0 then
                    has_visible_children = true
                    break
                end
            end
            
            if has_visible_children then
                local end_track = r.GetTrack(0, end_idx)
                local end_y = r.GetMediaTrackInfo_Value(end_track, "I_TCPY") /screen_scale
                
                local end_total_height = r.GetMediaTrackInfo_Value(end_track, "I_WNDH") / screen_scale
                local total_height = (end_y + end_total_height) - track_y
                
                if not is_pinned and track_y + total_height <= pinned_tracks_height then
                    return
                end
                
                local actual_track_y = track_y
                local actual_total_height = total_height
                
                if not is_pinned and track_y < pinned_tracks_height then
                    if track_y + total_height <= pinned_tracks_height then
                        return
                    end
                    local overlap = pinned_tracks_height - track_y
                    actual_track_y = pinned_tracks_height
                    actual_total_height = total_height - overlap
                    
                    if actual_total_height <= 0 then
                        return
                    end
                end
                
                if settings.folder_border_top then
                    if actual_track_y == track_y or is_pinned then
                        DrawFolderBorderLine(
                            draw_list,
                            LEFT,
                            WY + actual_track_y + settings.border_thickness/2,
                            RIGHT - scroll_size,
                            WY + actual_track_y + settings.border_thickness/2,
                            border_color,
                            settings.border_thickness
                        )
                    end
                end

                if settings.folder_border_left then
                    DrawFolderBorderLine(
                        draw_list,
                        LEFT + settings.border_thickness/2,
                        WY + actual_track_y,
                        LEFT + settings.border_thickness/2,
                        WY + actual_track_y + actual_total_height,
                        border_color,
                        settings.border_thickness
                    )
                end
                
                if settings.folder_border_right then
                    DrawFolderBorderLine(
                        draw_list,
                        RIGHT - scroll_size - settings.border_thickness/2,
                        WY + actual_track_y,
                        RIGHT - scroll_size - settings.border_thickness/2,
                        WY + actual_track_y + actual_total_height,
                        border_color,
                        settings.border_thickness
                    )
                end
                
                if settings.folder_border_bottom then
                    DrawFolderBorderLine(
                        draw_list,
                        LEFT,
                        WY + track_y + total_height - settings.border_thickness/2,
                        RIGHT - scroll_size,
                        WY + track_y + total_height - settings.border_thickness/2,
                        border_color,
                        settings.border_thickness
                    )
                end
            else
                local total_visual_height = r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale
                
                if not is_pinned and track_y + total_visual_height <= pinned_tracks_height then
                    return
                end
                
                local actual_track_y = track_y
                local actual_track_height = track_height
                
                if not is_pinned and track_y < pinned_tracks_height then
                    if track_y + total_visual_height <= pinned_tracks_height then
                        return
                    end
                    local overlap = pinned_tracks_height - track_y
                    actual_track_y = pinned_tracks_height
                    actual_track_height = track_height - overlap
                    
                    if actual_track_height <= 0 then
                        return
                    end
                end
                
                if settings.folder_border_top then
                    if actual_track_y == track_y or is_pinned then
                        DrawFolderBorderLine(
                            draw_list,
                            LEFT,
                            WY + actual_track_y + settings.border_thickness/2,
                            RIGHT - scroll_size,
                            WY + actual_track_y + settings.border_thickness/2,
                            border_color,
                            settings.border_thickness
                        )
                    end
                end

                if settings.folder_border_left then
                    DrawFolderBorderLine(
                        draw_list,
                        LEFT + settings.border_thickness/2,
                        WY + actual_track_y,
                        LEFT + settings.border_thickness/2,
                        WY + actual_track_y + actual_track_height,
                        border_color,
                        settings.border_thickness
                    )
                end
                
                if settings.folder_border_right then
                    DrawFolderBorderLine(
                        draw_list,
                        RIGHT - scroll_size - settings.border_thickness/2,
                        WY + actual_track_y,
                        RIGHT - scroll_size - settings.border_thickness/2,
                        WY + actual_track_y + actual_track_height,
                        border_color,
                        settings.border_thickness
                    )
                end
                
                if settings.folder_border_bottom then
                    DrawFolderBorderLine(
                        draw_list,
                        LEFT,
                        WY + track_y + track_height - settings.border_thickness/2,
                        RIGHT - scroll_size,
                        WY + track_y + track_height - settings.border_thickness/2,
                        border_color,
                        settings.border_thickness
                    )
                end
            end
        end
    end
end


function GetDarkerColor(color)
    local r_val, g_val, b_val = r.ColorFromNative(color)
    return r.ColorToNative(
        (r_val * settings.parent_darkness)//1,
        (g_val * settings.parent_darkness)//1,
        (b_val * settings.parent_darkness)//1
    )
end

-- Track shade (added in 2.4.0): a track of your choice drawn darker or lighter, and
-- with its own opacity if you like, without changing its color. Asked for on the forum
-- by Klangfarben: delivery stem folders more prominent than the mix stem folders.
-- Stored in the track itself (P_EXT), so it goes along with projects and track
-- templates: "<shade> <opacity>", shade -1 (black) .. 1 (white), opacity 0..1 or "-"
-- for the normal intensity. One global table, so no locals are added to the main chunk.
TrackShade = { cache = {}, tints = {}, state = nil, checked = 0 }
do
    local KEY = "P_EXT:TK_TRACKNAMES_SHADE"
    local TS = TrackShade

    -- the cache is read again after any project change, and every 2 s for other scripts
    local function fresh()
        local now = r.time_precise()
        local state = tostring(r.EnumProjects(-1)) .. ":" .. r.GetProjectStateChangeCount(0)
        if state ~= TS.state or now - TS.checked > 2 or now < TS.checked then
            TS.state, TS.checked, TS.cache = state, now, {}
        end
    end

    function TS.parse(str)
        if type(str) ~= "string" or str == "" then return nil end
        local a, o = str:match("^%s*(%S+)%s*(%S*)")
        local amount = tonumber(a)
        if not amount or amount ~= amount then return nil end
        amount = math.max(-1, math.min(1, amount))
        local alpha = tonumber(o)
        if alpha and alpha == alpha then alpha = math.max(0, math.min(1, alpha)) else alpha = nil end
        if amount == 0 and not alpha then return nil end
        return { amount = amount, alpha = alpha }
    end

    function TS.format(amount, alpha)
        amount = math.max(-1, math.min(1, tonumber(amount) or 0))
        if math.abs(amount) < 0.005 then amount = 0 end
        if amount == 0 and not alpha then return "" end
        return string.format("%.2f %s", amount, alpha and string.format("%.2f", math.max(0, math.min(1, alpha))) or "-")
    end

    -- { amount, alpha } of this track, or nil when it has no shade of its own
    function TS.get(track)
        fresh()
        local v = TS.cache[track]
        if v == nil then
            local ok, str = r.GetSetMediaTrackInfo_String(track, KEY, "", false)
            v = ok and TS.parse(str) or false
            TS.cache[track] = v
        end
        return v or nil
    end

    function TS.set(track, amount, alpha)
        r.GetSetMediaTrackInfo_String(track, KEY, TS.format(amount, alpha), true)
        TS.cache[track] = nil
    end

    -- a native color moved toward black (amount < 0) or white (amount > 0)
    function TS.tint(native, amount)
        local k = native .. "_" .. amount
        local c = TS.tints[k]
        if not c then
            local cr, cg, cb = r.ColorFromNative(native)
            local to, by = amount < 0 and 0 or 255, math.abs(amount)
            local function mix(v) return math.floor(v + (to - v) * by + 0.5) end
            c = r.ColorToNative(mix(cr), mix(cg), mix(cb))
            TS.tints[k] = c
        end
        return c
    end

    local function undo_point()
        r.Undo_OnStateChangeEx("ReaDecorator: track shade", 1, -1)
    end

    -- the card on the Colors page: works on the tracks selected in REAPER
    function TS.card(ctx, S)
        S.hint(ctx, "Darker or lighter than the other tracks, without changing the track color. For the tracks you select in REAPER; kept in the track itself, so it goes along with projects and track templates.")
        local n = r.CountSelectedTracks(0)
        if n == 0 then
            S.hint(ctx, "Select one or more tracks in REAPER to give them a shade of their own.")
        else
            local first = r.GetSelectedTrack(0, 0)
            local cur = TS.get(first) or { amount = 0 }
            local function each(fn)
                for i = 0, n - 1 do
                    local tr = r.GetSelectedTrack(0, i)
                    if tr then fn(tr, TS.get(tr) or { amount = 0 }) end
                end
            end
            S.row(ctx, "Shade", (n > 1 and ("For the " .. n .. " selected tracks. ") or "") .. "Below 0 darker, above 0 lighter")
            local changed, v = r.ImGui_SliderDouble(ctx, "##track_shade_amount", cur.amount, -1.0, 1.0, "%.2f")
            if changed then each(function(tr, own) TS.set(tr, v, own.alpha) end) end
            if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then undo_point() end
            S.row(ctx, "Own opacity", "Off: the same intensity as the other tracks. With a gradient, a track with its own opacity is drawn solid, like Darker parent does")
            local on = cur.alpha ~= nil
            if r.ImGui_Checkbox(ctx, "##track_shade_own_alpha", on) then
                local alpha = not on and math.max(0.3, settings.overlay_alpha) or nil
                each(function(tr, own) TS.set(tr, own.amount, alpha) end)
                undo_point()
            end
            r.ImGui_SameLine(ctx, 0, 10)
            r.ImGui_BeginDisabled(ctx, not on)
            r.ImGui_SetNextItemWidth(ctx, -1)
            local changed_a, a = r.ImGui_SliderDouble(ctx, "##track_shade_alpha", cur.alpha or settings.overlay_alpha, 0.0, 1.0, "%.2f")
            if changed_a and on then each(function(tr, own) TS.set(tr, own.amount, a) end) end
            if r.ImGui_IsItemDeactivatedAfterEdit(ctx) then undo_point() end
            r.ImGui_EndDisabled(ctx)
            S.row(ctx, "Back to normal")
            if r.ImGui_Button(ctx, "Reset selected##track_shade_reset") then
                each(function(tr) TS.set(tr, 0, nil) end)
                undo_point()
            end
        end
        -- every track with a shade of its own, with a button to take it away
        local count = r.CountTracks(0)
        local listed = 0
        for i = 0, count - 1 do
            local tr = r.GetTrack(0, i)
            local own = tr and TS.get(tr)
            if own then
                if listed == 0 then S.hint(ctx, "Tracks with a shade of their own:") end
                listed = listed + 1
                local _, name = r.GetTrackName(tr)
                S.row(ctx, (i + 1) .. "  " .. name)
                local what = own.amount < 0 and string.format("darker %.2f", -own.amount)
                    or (own.amount > 0 and string.format("lighter %.2f", own.amount) or "own color")
                if own.alpha then what = what .. string.format(", opacity %.2f", own.alpha) end
                r.ImGui_Text(ctx, what)
                r.ImGui_SameLine(ctx, 0, 10)
                if r.ImGui_SmallButton(ctx, "Reset##track_shade_x" .. i) then
                    TS.set(tr, 0, nil)
                    undo_point()
                end
            end
        end
    end
end

function IsToplevelOrClosedFolder(track)
    local parent = r.GetParentTrack(track)
    if parent then
        return false
    end
    
    local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
    if folder_depth ~= 1 then
        return true
    end
    
    local folder_state = r.GetMediaTrackInfo_Value(track, "I_FOLDERCOMPACT")
    if folder_state == 2 then
        return true
    end
    
    local track_idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
    local next_track = r.GetTrack(0, track_idx + 1)
    if not next_track then
        return true
    end
    
    local next_height = r.GetMediaTrackInfo_Value(next_track, "I_TCPH")
    local next_is_child = r.GetParentTrack(next_track) == track
    
    if next_is_child and next_height == 0 then
        return true
    end
    
    return false
end

function GetLighterColor(color, step, total_steps)
    local red, g, b = reaper.ColorFromNative(color)
    local h, s, v = reaper.ImGui_ColorConvertRGBtoHSV(red/255, g/255, b/255)
    local v_step = (1.0 - v) / (total_steps * 0.5)  
    local s_step = (s * 0.8) / total_steps         
    v = v + (v_step * step)
    s = s - (s_step * step)
    v = math.min(v, 1.0)
    s = math.max(s, 0.0)
    local red, g, b = reaper.ImGui_ColorConvertHSVtoRGB(h, s, v)
    return reaper.ColorToNative(
        math.floor(red * 255 + 0.5),
        math.floor(g * 255 + 0.5),
        math.floor(b * 255 + 0.5)
    )
end

function GetFolderInfo(track)
    local totals = {
        fx = r.TrackFX_GetCount(track),
        sends = r.GetTrackNumSends(track, 0),
        receives = r.GetTrackNumSends(track, -1),
        envelopes = r.CountTrackEnvelopes(track),
        items = r.GetTrackNumMediaItems(track),
        armed = r.GetMediaTrackInfo_Value(track, "I_RECARM") == 1 and 1 or 0,
        muted = r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1 and 1 or 0,
        soloed = r.GetMediaTrackInfo_Value(track, "I_SOLO") > 0 and 1 or 0,
        tracks = 1,
        folder_tracks = 0
    }
    
    local idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
    local depth = 1
    
    while depth > 0 and idx < r.CountTracks(0) - 1 do
        local child = r.GetTrack(0, idx + 1)
        depth = depth + r.GetMediaTrackInfo_Value(child, "I_FOLDERDEPTH")
        totals.tracks = totals.tracks + 1
        totals.folder_tracks = totals.folder_tracks + 1
        totals.fx = totals.fx + r.TrackFX_GetCount(child)
        totals.sends = totals.sends + r.GetTrackNumSends(child, 0)
        totals.receives = totals.receives + r.GetTrackNumSends(child, -1)
        totals.envelopes = totals.envelopes + r.CountTrackEnvelopes(child)
        totals.items = totals.items + r.GetTrackNumMediaItems(child)
        totals.armed = totals.armed + (r.GetMediaTrackInfo_Value(child, "I_RECARM") == 1 and 1 or 0)
        totals.muted = totals.muted + (r.GetMediaTrackInfo_Value(child, "B_MUTE") == 1 and 1 or 0)
        totals.soloed = totals.soloed + (r.GetMediaTrackInfo_Value(child, "I_SOLO") > 0 and 1 or 0)
        idx = idx + 1
    end
    
    return string.format("Total Tracks: %d(%d) | FX: %d | Sends/Rec: %d | Env: %d | Items: %d | %s | Rec: %d | Mute: %d | Solo: %d",
        totals.tracks, totals.folder_tracks, totals.fx, totals.sends + totals.receives, totals.envelopes, totals.items,
        has_automation and "Auto" or "No Auto", totals.armed, totals.muted, totals.soloed)
end

-- REAPER leaves a gap below the master and a divider below the pinned tracks; their size depends
-- on the version and the scale. Both are measured twice a second while the track list is scrolled
-- to the top, and kept for when it is not. Until then the old fixed 8 px is used. Idea by OLSHALOM.
-- Height of the pinned tracks at the top of the arrange (without the divider REAPER draws
-- below them, 0 = nothing pinned), and which tracks those are: [-1] the master, [0] and up the tracks
function PinnedArea(track_count)
    local height, status = 0, { [-1] = false }
    for i = 0, track_count - 1 do status[i] = false end
    if r.GetToggleCommandState(42595) == 1 then return height, status end   -- REAPER shows the pinned tracks as ordinary ones

    local master_track = r.GetMasterTrack(0)
    if r.GetMasterTrackVisibility() & 1 ~= 0 and r.GetMediaTrackInfo_Value(master_track, "B_TCPPIN") == 1 then
        status[-1] = true
        height = r.GetMediaTrackInfo_Value(master_track, "I_WNDH") / screen_scale
    end
    for i = 0, track_count - 1 do
        local track = r.GetTrack(0, i)
        if track and r.GetMediaTrackInfo_Value(track, "B_TCPPIN") == 1 then
            status[i] = true
            height = math.max(height, (r.GetMediaTrackInfo_Value(track, "I_TCPY") + r.GetMediaTrackInfo_Value(track, "I_WNDH")) / screen_scale)
        end
    end
    return height, status
end

layout_gaps = { master = nil, divider = nil, scale = nil, next_check = 0 }
function MeasureLayoutGaps(pinned_bottom)
    local G = layout_gaps
    local now = r.time_precise()
    if G.scale ~= screen_scale then
        G.master, G.divider, G.scale, G.next_check = nil, nil, screen_scale, 0
    end
    if now < G.next_check or GetArrangeViewBounds() ~= 0 then return end
    G.next_check = now + 0.5

    -- the highest lane of all, and the highest one that is not pinned
    local first_y, first, loose_y, loose
    for i = 0, r.CountTracks(0) - 1 do
        local track = r.GetTrack(0, i)
        if r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1 and r.GetMediaTrackInfo_Value(track, "I_TCPH") > 0 then
            local y = r.GetMediaTrackInfo_Value(track, "I_TCPY") / screen_scale
            if not first_y or y < first_y then first_y, first = y, track end
            if pinned_bottom > 0 and (not loose_y or y < loose_y) and r.GetMediaTrackInfo_Value(track, "B_TCPPIN") ~= 1 then
                loose_y, loose = y, track
            end
        end
    end

    -- a spacer above the track, or anything wider than 16, is not the gap
    local function plausible(gap, track)
        return gap >= 0 and gap <= 16 and r.GetMediaTrackInfo_Value(track, "I_SPACER") == 0
    end
    if first and r.GetMasterTrackVisibility() & 1 ~= 0 then
        local master = r.GetMasterTrack(0)
        local gap = first_y - (r.GetMediaTrackInfo_Value(master, "I_TCPY") + r.GetMediaTrackInfo_Value(master, "I_WNDH")) / screen_scale
        if plausible(gap, first) then G.master = gap end
    end
    if loose and plausible(loose_y - pinned_bottom, loose) then G.divider = loose_y - pinned_bottom end
end

-- Scaling by OLSHALOM!
function SetWindowScale(ImGuiScale)
    local OS = reaper.GetOS()
    if OS:find("OSX") or OS:find("macOS") then
        screen_scale = 1
    else
        screen_scale = ImGuiScale  -- Windows, and Linux (1 on a normal desktop, 2 at 200%)
    end
end

function ShouldHideTrackElements(track)
    return settings.text_hover_hide and r.IsTrackSelected(track)
end


function IsMouseOverTrack(track_y, track_height, WY)
    local x, y = r.GetMousePosition()
    local window = r.JS_Window_FromPoint(x, y)
    
    if window and r.JS_Window_GetTitle(window) == "trackview" then
        x, y = r.JS_Window_ScreenToClient(arrange, x, y)
        y = y / screen_scale
        return y >= track_y and y <= track_y + track_height
    end
    return false
end


--[[profiler.attachToWorld()
profiler.run()
profiler.start()]]--

-- Envelope lane names of one track (the master too); WX, WY and max_width come from the
-- overlay window and the widest label of this frame
function DrawEnvelopeNames(draw_list, track, track_y, WX, WY, max_width, is_pinned, pinned_tracks_height, is_child)
    if not settings.show_envelope_names or settings.hide_all_labels then return end
    do
        local env_count = r.CountTrackEnvelopes(track)
        for i = 0, env_count - 1 do
            local env = r.GetTrackEnvelope(track, i)
            local env_height = r.GetEnvelopeInfo_Value(env, "I_TCPH") / screen_scale
            local env_y = r.GetEnvelopeInfo_Value(env, "I_TCPY") / screen_scale
            local env_used_height = r.GetEnvelopeInfo_Value(env, "I_TCPH_USED")
            local in_lane = env_used_height > 0 and env_height > 0 and env_y > 0

            if in_lane then
                local retval, env_name = r.GetEnvelopeName(env)
                local text_width = r.ImGui_CalcTextSize(ctx, env_name)
                local env_text_x

                if settings.text_centered then
                    if settings.auto_center then
                        local window_width = RIGHT - LEFT - scroll_size
                        env_text_x = LEFT + (window_width / 2) - (text_width / 2)
                    else
                        local offset = (max_width - text_width) / 2
                        env_text_x = WX + settings.horizontal_offset + offset
                    end
                elseif settings.right_align then
                    env_text_x = RIGHT - scroll_size - text_width - 20 - settings.horizontal_offset
                else
                    env_text_x = WX + settings.horizontal_offset
                end

                local absolute_env_y = track_y + env_y
                local text_y = WY + absolute_env_y + (env_height/2) - (settings.text_size/2)

                if is_pinned or text_y >= WY + pinned_tracks_height then
                    local env_color = GetEnvelopeTextColor(track, is_child)
                    r.ImGui_DrawList_AddText(draw_list, env_text_x, text_y, env_color, env_name)
                end
            end
        end
    end
end

-- Names of the fixed item lanes, with the color and background of the track labels
function DrawLaneNames(draw_list, track, track_y, track_height, WY, top, bottom)
    if settings.hide_all_labels or (settings.text_hover_enabled and IsMouseOverTrack(track_y, track_height, WY)) or
        (settings.text_hover_hide and r.IsTrackSelected(track)) or r.GetMediaTrackInfo_Value(track, "I_FREEMODE") ~= 2 then return end
    LaneNames.draw(settings, {
        ctx = ctx, draw_list = draw_list, font = GetActiveFont(), track = track, y = WY + track_y, height = track_height,
        left = LEFT, right = RIGHT - scroll_size, top = top, bottom = bottom,
        color = (GetTextColor(track, r.GetParentTrack(track) ~= nil) & 0xFFFFFF00) | ((settings.text_opacity * 255) // 1 | 0),
        background = settings.show_label and GetLabelColor(track) or nil,
    })
end

-- The Settings window and the icon browser; drawn whether the overlay is shown or hidden
-- (before 2.4.1 a hidden overlay also kept Settings from opening)
function ShowSettingsAndIconBrowser()
    if settings_visible then
        ShowSettingsWindow()
    end
    if Welcome.show(ctx, SettingsUI, { version = SCRIPT_VERSION, x = (LEFT + RIGHT) / 2, y = (TOP + BOT) / 2, flags = settings_flags, font = settings_font }) then
        r.SetExtState(Shared.section, "settings_visible", "1", false)
    end

    -- Track Icon Browser
    if track_icon_browser.show_window then
        track_icon_browser.Show(ctx)

        if track_icon_browser.selected_icon then
            local sel_track_count = r.CountSelectedTracks(0)
            if sel_track_count > 0 then
                for i = 0, sel_track_count - 1 do
                    local track = r.GetSelectedTrack(0, i)
                    track_icon_manager.SetTrackIcon(track, track_icon_browser.selected_icon, settings.use_tcp_icons)
                end
            end
            track_icon_browser.selected_icon = nil
        end
    end
end

function loop()
    if not InstanceGuard.beat() then return end
    if r.GetExtState(Shared.section, "reload_settings") == "1" then
        LoadSettings()
        r.SetExtState(Shared.section, "reload_settings", "0", false)
    end
    
    if Shared.take_requests(settings) then SaveSettings() end
    TimeSelection.update(settings)
    ArrangeColors.update(settings)
    local now = r.time_precise()
    if now - (Shared.shown_at or 0) > 0.3 then
        Shared.shown_at = now
        local item_buttons
        if ItemButtons.available() then item_buttons = ItemButtons.any_shown() end
        Shared.show_states(settings, item_buttons)
    end

    -- Handle startup z-order fix (only once, ever)
    if not zorder_handled_at_startup then
        ensureOverlayBehindWindows()
        zorder_handled_at_startup = true
    end

    settings_visible = r.GetExtState(Shared.section, "settings_visible") == "1"
    local open_page = r.GetExtState(Shared.section, "open_page")
    if open_page ~= "" then
        r.SetExtState(Shared.section, "open_page", "", false)
        settings_tab = tonumber(open_page) or settings_tab
    end
    local overlay_gui_visible = r.GetExtState(Shared.section, "overlay_visible") ~= "0"
    
    if not (ctx and r.ImGui_ValidatePtr(ctx, 'ImGui_Context*')) then
        ctx = r.ImGui_CreateContext('Track Names')
        CreateFonts()
    end

    if settings.show_settings_button then
        r.ImGui_SetNextWindowPos(ctx, settings.button_x, settings.button_y, r.ImGui_Cond_Once())
        local button_flags = r.ImGui_WindowFlags_NoTitleBar() | 
                            r.ImGui_WindowFlags_TopMost() |
                            r.ImGui_WindowFlags_NoResize() |
                            r.ImGui_WindowFlags_AlwaysAutoResize()
        
        local button_visible = r.ImGui_Begin(ctx, '##Settings Button', true, button_flags)
        if button_visible then
            settings.button_x, settings.button_y = r.ImGui_GetWindowPos(ctx)
            
            r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4.0)
            r.ImGui_PushFont(ctx, settings_font)
            
            if overlay_gui_visible then
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x44AA44FF)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x55BB55FF)
            else
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0xAA4444FF)
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0xBB5555FF)
            end
            
            r.ImGui_Button(ctx, overlay_gui_visible and "O" or "X", 20, 20)
            if r.ImGui_IsItemClicked(ctx, 0) then
                overlay_gui_visible = not overlay_gui_visible
                r.SetExtState(Shared.section, "overlay_visible", overlay_gui_visible and "1" or "0", false)
                overlay_btn_clicked = true
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_BeginTooltip(ctx)
                r.ImGui_Text(ctx, overlay_gui_visible and "Hide Overlay (for drag & drop)" or "Show Overlay")
                r.ImGui_EndTooltip(ctx)
            end
            r.ImGui_PopStyleColor(ctx, 2)
            
            r.ImGui_SameLine(ctx)
            
            if r.ImGui_Button(ctx, "S", 20, 20) then
                settings_visible = not settings_visible
                r.SetExtState(Shared.section, "settings_visible", settings_visible and "1" or "0", false)
            end
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_BeginTooltip(ctx)
                r.ImGui_Text(ctx, "Settings")
                r.ImGui_EndTooltip(ctx)
            end
            
            r.ImGui_PopFont(ctx)
            r.ImGui_PopStyleVar(ctx)
            r.ImGui_End(ctx)
        end
    end

    local current_project = reaper.EnumProjects(-1)
    local track_count = reaper.CountTracks(0)
    if current_project ~= last_project or track_count ~= last_track_count then
        RefreshProjectState()
        last_project = current_project
        last_track_count = track_count
    end
    if settings.custom_colors_enabled then
        local current_grid_divide = r.GetToggleCommandState(42331)
        if current_grid_divide == 1 then
            r.Main_OnCommand(42331, 0)
        end
    end

    DrawOverArrange(false)
    r.ImGui_PushFont(ctx, GetActiveFont())
    local ImGuiScale = reaper.ImGui_GetWindowDpiScale(ctx)
    if ImGuiScale ~= ImGuiScale_saved then
      SetWindowScale(ImGuiScale)
      ImGuiScale_saved = ImGuiScale
    end

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 0.0)

    local overlay_gui_visible = r.GetExtState(Shared.section, "overlay_visible") ~= "0"
    
    if not overlay_gui_visible then
        r.ImGui_PopStyleVar(ctx)
        r.ImGui_PopStyleColor(ctx, 2)
        r.ImGui_PopFont(ctx)
        
        r.ImGui_SetNextWindowPos(ctx, -1000, -1000)
        r.ImGui_SetNextWindowSize(ctx, 1, 1)
        local hidden_flags = r.ImGui_WindowFlags_NoTitleBar() | 
                            r.ImGui_WindowFlags_NoResize() | 
                            r.ImGui_WindowFlags_NoMove() | 
                            r.ImGui_WindowFlags_NoScrollbar() |
                            r.ImGui_WindowFlags_NoFocusOnAppearing()
        local _, hidden_open = r.ImGui_Begin(ctx, 'TK Tracknames (Hidden)', true, hidden_flags)
        r.ImGui_End(ctx)

        ShowSettingsAndIconBrowser()

        if hidden_open then
            r.defer(loop)
        else
            SaveSettings()
        end
        return
    end

    -- Pass-through overlay implementatie (Linux: off-screen micro host + ForegroundDrawList)
    local use_pass_through = settings.pass_through_overlay
    local draw_list, WX, WY
    local visible, open

    if use_pass_through then
        r.ImGui_SetNextWindowPos(ctx, -10000, -10000, r.ImGui_Cond_Always())
        r.ImGui_SetNextWindowSize(ctx, 4, 4, r.ImGui_Cond_Always())
        visible, open = r.ImGui_Begin(ctx, '##TK_TrackNames_LinuxHost', true,
            r.ImGui_WindowFlags_NoDecoration() |
            r.ImGui_WindowFlags_NoInputs() |
            r.ImGui_WindowFlags_NoNav() |
            r.ImGui_WindowFlags_NoMove() |
            r.ImGui_WindowFlags_NoSavedSettings() |
            r.ImGui_WindowFlags_NoBackground()
        )
        draw_list = r.ImGui_GetForegroundDrawList(ctx)
        WX, WY = 0, 0
        visible = true 
    else
        visible, open = r.ImGui_Begin(ctx, 'Track Names Display', true, GetOverlayWindowFlags())
        if visible then
            draw_list = r.ImGui_GetWindowDrawList(ctx)
            WX, WY = r.ImGui_GetWindowPos(ctx)
        end
        EnsureOverlayDropThrough()
    end
    
    if visible then
        local max_width = 0

        if not cached_bg_color then
            UpdateBgColorCache()
        end
        
        -- Grid above the track colors: the colors go to channel 0, the grid to 1 and borders, item
        -- marks and labels to 2. With the option off nothing is split and all is drawn as before.
        local layered = settings.overlay_grid_enabled and settings.overlay_grid_on_top and not use_pass_through
        if layered then
            -- a splitter belongs to one draw list; a font change makes a new context with a new one
            if grid_splitter_ctx ~= ctx or grid_splitter_list ~= draw_list or
                not r.ImGui_ValidatePtr(grid_splitter, 'ImGui_DrawListSplitter*') then
                grid_splitter = r.ImGui_CreateDrawListSplitter(draw_list)
                grid_splitter_ctx, grid_splitter_list = ctx, draw_list
            end
            r.ImGui_DrawListSplitter_Split(grid_splitter, 3)
            r.ImGui_DrawListSplitter_SetCurrentChannel(grid_splitter, 1)
        end
        local function layer(channel)
            if layered then r.ImGui_DrawListSplitter_SetCurrentChannel(grid_splitter, channel) end
        end

        DrawOverlayGrid(draw_list, WY)
        layer(2)

        local _, view_height = GetArrangeViewBounds()
        local overlay_view_height = BOT - TOP
        local view_bottom = (overlay_view_height > 0) and overlay_view_height or (view_height / screen_scale)
        local first_visible_idx, last_visible_idx = FindVisibleTrackRange(track_count, view_bottom)
        if first_visible_idx < 0 then first_visible_idx = 0 end
        if last_visible_idx < 0 then last_visible_idx = track_count - 1 end

        local pinned_tracks_height, pinned_status = PinnedArea(track_count)
        MeasureLayoutGaps(pinned_tracks_height)
        if pinned_tracks_height > 0 then
            pinned_tracks_height = pinned_tracks_height + (layout_gaps.divider or 8)
        end

        ItemOverlay.begin_frame(settings, {
            draw_list = draw_list, ctx = ctx, font = GetActiveFont(), scale = screen_scale,
            left = LEFT, right = RIGHT - scroll_size, top = WY, bottom = WY + view_bottom - scroll_size,
        })

        for pass = 1, 2 do
            local current_height = 0  
            
            do
                local i = -1
                local track = r.GetMasterTrack(0)
                local is_master = true
                local is_pinned = pinned_status[-1] or false
                
                local clip_height_for_this_track = current_height
                
                if is_pinned then
                    local track_height = r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale
                    current_height = current_height + track_height
                end
                
                if (pass == 1 and not is_pinned) or (pass == 2 and is_pinned) then
                    local master_visible = r.GetMasterTrackVisibility() & (1<<0) ~= 0
                    if master_visible then
                        local track_y = r.GetMediaTrackInfo_Value(track, "I_TCPY") /screen_scale
                        local track_height = r.GetMediaTrackInfo_Value(track, "I_TCPH") /screen_scale
                        
                        local clip_height = is_pinned and 0 or pinned_tracks_height
                        
                        local master_gap = layout_gaps.master or 8
                        layer(0)

                        if settings.show_track_colors and settings.use_custom_master_color then
                            if settings.master_gradient_enabled then
                                local start_alpha = (settings.master_gradient_start_alpha * 255)//1
                                local end_alpha = (settings.master_gradient_end_alpha * 255)//1
                                
                                local start_color = (settings.master_track_color & 0xFFFFFF00) | start_alpha
                                local end_color = (settings.master_track_color & 0xFFFFFF00) | end_alpha
                                
                                local actual_y = track_y
                                local actual_height = track_height
                                
                                if clip_height > 0 and track_y < clip_height then
                                    if track_y + track_height <= clip_height then
                                        goto skip_master_gradient
                                    end
                                    local overlap = clip_height - track_y
                                    actual_y = clip_height
                                    actual_height = track_height - overlap
                                end
                                
                                r.ImGui_DrawList_AddRectFilledMultiColor(
                                    draw_list, 
                                    LEFT, 
                                    WY + actual_y,
                                    RIGHT - scroll_size,
                                    WY + actual_y + actual_height,
                                    start_color,
                                    settings.gradient_direction == 1 and end_color or start_color,
                                    settings.gradient_direction == 1 and end_color or start_color,
                                    start_color
                                )
                                ::skip_master_gradient::
                                if settings.fill_master_gap then
                                    local gap_y = track_y + track_height
                                    if gap_y + master_gap > clip_height then
                                        local actual_gap_y = math.max(gap_y, clip_height)
                                        r.ImGui_DrawList_AddRectFilled(
                                            draw_list,
                                            LEFT,
                                            WY + actual_gap_y,
                                            RIGHT - scroll_size,
                                            WY + gap_y + master_gap,
                                            GetMasterTrackBackgroundColor(track)
                                        )
                                        r.ImGui_DrawList_AddRectFilledMultiColor(
                                            draw_list,
                                            LEFT,
                                            WY + actual_gap_y,
                                            RIGHT - scroll_size,
                                            WY + gap_y + master_gap,
                                            start_color,
                                            settings.gradient_direction == 1 and end_color or start_color,
                                            settings.gradient_direction == 1 and end_color or start_color,
                                            start_color
                                        )
                                    end
                                end
                            else
                                local red, green, blue, _ = r.ImGui_ColorConvertU32ToDouble4(settings.master_track_color)
                                local color_with_alpha = r.ImGui_ColorConvertDouble4ToU32(red, green, blue, settings.master_overlay_alpha)
                                RenderSolidOverlay(draw_list, track, track_y, track_height, color_with_alpha, WY, clip_height)
                                if settings.fill_master_gap then
                                    local gap_y = track_y + track_height
                                    if gap_y + master_gap > clip_height then
                                        local actual_gap_y = math.max(gap_y, clip_height)
                                        r.ImGui_DrawList_AddRectFilled(
                                            draw_list,
                                            LEFT,
                                            WY + actual_gap_y,
                                            RIGHT - scroll_size,
                                            WY + gap_y + master_gap,
                                            GetMasterTrackBackgroundColor(track)
                                        )
                                        r.ImGui_DrawList_AddRectFilled(
                                            draw_list,
                                            LEFT,
                                            WY + actual_gap_y,
                                            RIGHT - scroll_size,
                                            WY + gap_y + master_gap,
                                            color_with_alpha
                                        )
                                    end
                                end
                            end
                        end
                        
                        layer(2)
                        local text = "MASTER"
                        local text_width = r.ImGui_CalcTextSize(ctx, text)
                        local text_y = WY + track_y + (track_height * 0.5) - (settings.text_size * 0.5)
                        local text_x
                        
                        if settings.text_centered then
                            if settings.auto_center then
                                local window_width = RIGHT - LEFT - scroll_size
                                text_x = LEFT + (window_width / 2) - (text_width / 2)
                            else                      
                                local offset = (max_width - text_width) / 2
                                text_x = WX + settings.horizontal_offset + offset
                            end
                        elseif settings.right_align then
                            text_x = RIGHT - scroll_size - text_width - 20 - settings.horizontal_offset
                        else
                            text_x = WX + settings.horizontal_offset
                        end
                        
                        if is_pinned or text_y >= WY + pinned_tracks_height then
                            local text_color = GetTextColor(track)
                            text_color = (text_color & 0xFFFFFF00) | ((settings.text_opacity * 255)//1)
                            r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, text)
                        end

                        -- the master's envelope lanes: values and names, as on every other track
                        DrawEnvelopePointValues(draw_list, track, track_y, WY, is_pinned, pinned_tracks_height, false)
                        DrawEnvelopeNames(draw_list, track, track_y, WX, WY, max_width, is_pinned, pinned_tracks_height, false)
                    end
                end
            end
            
            for i = 0, track_count - 1 do 
                local is_pinned = pinned_status[i] or false
                local in_visible_range = (i >= first_visible_idx and i <= last_visible_idx)
                
                if not is_pinned and not in_visible_range then
                    goto continue_track_loop
                end
                
                local track = r.GetTrack(0, i)
                
                local clip_height_for_this_track = current_height
                
                if is_pinned then
                    local track_height = r.GetMediaTrackInfo_Value(track, "I_WNDH") / screen_scale
                    current_height = current_height + track_height
                end
                
                if (pass == 1 and not is_pinned) or (pass == 2 and is_pinned) then
            
             
                local track_y = r.GetMediaTrackInfo_Value(track, "I_TCPY") /screen_scale
                local track_height = r.GetMediaTrackInfo_Value(track, "I_TCPH") /screen_scale
                local is_parent = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1
                local is_child = r.GetParentTrack(track) ~= nil
                local track_color = r.GetTrackColor(track)
                
                if settings.show_track_colors and settings.folder_border and not settings.hide_all_labels and (is_parent or is_child) then
                    local hide_folder_border = settings.exclude_hide_border and IsTrackExcluded(track)
                    if not hide_folder_border then
                        local border_base_color = r.GetTrackColor(track)
                        if is_child then
                            local parent = r.GetParentTrack(track)
                            if parent then
                                border_base_color = r.GetTrackColor(parent)
                            end
                        end
                        local darker_color = GetDarkerColor(border_base_color)
                        local border_color = GetCachedColor(darker_color, settings.border_opacity)
                        local border_clip_height = is_pinned and 0 or pinned_tracks_height
                        DrawFolderBorders(draw_list, track, track_y, track_height, border_color, WY, is_pinned, border_clip_height)
                    end
                end
                
                local track_visible = r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1
                if track_visible and not IsTrackVisible(track) then
                    -- too low for a label or color, but its items can still be marked
                    ItemOverlay.draw_track(track, track_y, is_pinned and 0 or pinned_tracks_height)
                end
                if track_visible and IsTrackVisible(track) then
                    local is_armed = settings.show_status_dots and r.GetMediaTrackInfo_Value(track, "I_RECARM") == 1
                    local is_muted = settings.show_status_dots and r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1
                    local is_soloed = settings.show_status_dots and r.GetMediaTrackInfo_Value(track, "I_SOLO") > 0
                    local track_number = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
            
                    local text_width = r.ImGui_CalcTextSize(ctx, track_name)
                    max_width = math.max(max_width, text_width)
            
                    if settings.show_track_colors then
                        local hide_color = settings.exclude_hide_color and IsTrackExcluded(track)
                        
                        if not hide_color and ((is_parent and settings.show_parent_colors) or
                            (is_child and settings.show_child_colors) or
                            (not is_parent and not is_child and settings.show_normal_colors)) then
                            
                            local base_color = track_color
                            local main_parent = nil
                            
                            if settings.deep_inherit_color then
                                local current = track
                                while r.GetParentTrack(current) do
                                    current = r.GetParentTrack(current)
                                    if not r.GetParentTrack(current) then
                                        main_parent = current
                                    end
                                end
                                if main_parent then
                                    base_color = r.GetTrackColor(main_parent)
                                    
                                    if settings.color_gradient_enabled then
                                        local main_parent_idx = r.GetMediaTrackInfo_Value(main_parent, "IP_TRACKNUMBER") - 1
                                        local track_idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
                                        local position = track_idx - main_parent_idx
                                        track_color = GetLighterColor(base_color, position, 5)
                                    else
                                        track_color = base_color
                                    end
                                end
                            elseif settings.color_gradient_enabled and not is_parent then
                                local parent = r.GetParentTrack(track)
                                if parent then
                                    base_color = r.GetTrackColor(parent)
                                    if base_color == 0 then base_color = track_color end
                                    
                                    local track_position = 0
                                    local parent_idx = r.GetMediaTrackInfo_Value(parent, "IP_TRACKNUMBER") - 1
                                    local current_idx = parent_idx
                                    local current_depth = 0
                                    
                                    while current_depth >= 0 and current_idx < r.CountTracks(0) do
                                        local current_track = r.GetTrack(0, current_idx)
                                        local depth = r.GetMediaTrackInfo_Value(current_track, "I_FOLDERDEPTH")
                                        
                                        if current_track == track then
                                            track_color = GetLighterColor(base_color, track_position, 5)
                                            break
                                        end
                                        
                                        current_depth = current_depth + depth
                                        track_position = track_position + 1
                                        current_idx = current_idx + 1
                                    end
                                end
                            elseif settings.inherit_parent_color and not is_parent then
                                local parent = r.GetParentTrack(track)
                                if parent then
                                    track_color = r.GetTrackColor(parent)
                                end
                            end
                            
                            if settings.show_record_color and IsRecording(track) and r.GetPlayState() == 5 then
                                track_color = r.ColorToNative(255, 0, 0)
                            end
            
                            if track_color ~= 0 then
                                local total_height = track_height
                                local env_count = r.CountTrackEnvelopes(track)
                                
                                if env_count > 0 then
                                    for i = 0, env_count - 1 do
                                        total_height = total_height + r.GetEnvelopeInfo_Value(r.GetTrackEnvelope(track, i), "I_TCPH") / screen_scale
                                    end
                                end
                                
                                if track_y < (BOT - TOP) - scroll_size or (track_y + total_height) > 0 then
                                    local blended_color = BlendColor(track, track_color, settings.blend_mode)
                                    local color
                                    local own_shade = TrackShade.get(track)
                                    
                                    if own_shade then
                                    -- a shade of its own (Track shade) goes before Darker parent
                                    color = GetCachedColor(TrackShade.tint(blended_color, own_shade.amount), own_shade.alpha or settings.overlay_alpha)
                                    elseif is_parent and settings.darker_parent_tracks and 
                                    (not r.GetParentTrack(track) or settings.nested_parents_darker) and
                                    not (settings.exclude_hide_color and IsTrackExcluded(track)) then
                                    local darker_color = GetDarkerColor(blended_color)
                                    color = GetCachedColor(darker_color, settings.darker_parent_opacity)
                                    else
                                    color = GetCachedColor(blended_color, settings.overlay_alpha)
                                    end
                                    
                                    local clip_height = is_pinned and 0 or pinned_tracks_height
                                    
                                    layer(0)
                                    if settings.gradient_enabled then
                                        RenderGradientOverlay(draw_list, track, track_y, track_height, color, WY, is_parent, clip_height)
                                    else
                                        RenderSolidOverlay(draw_list, track, track_y, track_height, color, WY, clip_height)
                                    end
                                    layer(2)
                                end
                            end
                        end
                        
                        if settings.track_border and not settings.hide_all_labels and not is_parent and not is_child and track_color ~= 0 then
                            local hide_border = settings.exclude_hide_border and IsTrackExcluded(track)
                            if not hide_border then
                                local blended_color = BlendColor(track, track_color, settings.blend_mode)

                                local border_color = GetCachedColor(blended_color, settings.border_opacity)
                                local border_clip_height = is_pinned and 0 or pinned_tracks_height
                                DrawTrackBorders(draw_list, track, track_y, track_height, border_color, WY, is_pinned, border_clip_height)
                            end
                        end
                    end

                    if settings.activity_glow_enabled then
                        layer(0)
                        DrawActivityGlow(draw_list, track, track_y, track_height, track_color, WY,
                            is_pinned and 0 or pinned_tracks_height, r.time_precise())
                        layer(2)
                    end

                    -- over the track colors, under the labels
                    ItemOverlay.draw_track(track, track_y, is_pinned and 0 or pinned_tracks_height)

                    local should_show_track = false
                    local should_show_name = false
                    
                    local hide_label = settings.exclude_hide_label and IsTrackExcluded(track)

                    if settings.show_lane_names and not hide_label then
                        DrawLaneNames(draw_list, track, track_y, track_height, WY, WY + (is_pinned and 0 or pinned_tracks_height), WY + view_bottom - scroll_size)
                    end

                    if hide_label then
                        should_show_track = false
                        should_show_name = false
                    elseif settings.show_parent_tracks and is_parent then
                        should_show_track = true
                        should_show_name = true
                    end
                    if not hide_label and settings.show_child_tracks and is_child then
                        should_show_track = true
                        should_show_name = true
                    end
                    if not hide_label and settings.show_normal_tracks and (not is_parent and not is_child) then
                        should_show_track = true
                        should_show_name = true
                    end
                    if not hide_label and settings.show_parent_label and is_child then
                        should_show_track = true
                    end

                    if settings.hide_all_labels or
                    (settings.text_hover_enabled and IsMouseOverTrack(track_y, track_height, WY)) or
                    (settings.text_hover_hide and r.IsTrackSelected(track)) then
                     should_show_track = false
                     should_show_name = false
                    elseif not should_show_name then
                        RenderIconsWithoutName(draw_list, track, track_y, track_height, WX, WY, is_pinned, pinned_tracks_height, should_show_track)
                    end

                    if should_show_track then
                        local _, track_name = r.GetTrackName(track)
                        local display_name

                        local track_display = TruncateTrackName(track_name, settings.track_name_length, settings.fixed_label_length)
                        local fx_display = nil
                        if settings.show_first_fx then
                            local fx_count = r.TrackFX_GetCount(track)
                            if fx_count > 0 then
                                local _, fx_name = r.TrackFX_GetFXName(track, 0, "")
                                fx_name = fx_name:gsub("^[^:]+:%s*", "")
                                fx_display = TruncateTrackName(fx_name, settings.fx_name_length, settings.fx_fixed_label_length)
                            end
                        end
                        if fx_display then
                            display_name = track_display .. " - " .. fx_display
                        else
                            display_name = track_display
                        end

                        local vertical_offset = (track_height * settings.vertical_offset) / 100
                        local text_y = WY + track_y + (track_height * 0.5) - (settings.text_size * 0.5) + vertical_offset

                        if is_child and settings.show_parent_label then
                            local parents = GetAllParentTracks(track)
                            if #parents > 0 then
                                local combined_name = ""
                                for i = #parents, 1, -1 do
                                    local _, parent_name = r.GetTrackName(parents[i])
                                    parent_name = TruncateTrackName(parent_name, settings.track_name_length)
                                    combined_name = combined_name .. parent_name .. " / "
                                end

                                local parent_text_width = r.ImGui_CalcTextSize(ctx, combined_name)
                                local track_text_width = r.ImGui_CalcTextSize(ctx, display_name)
                                local parent_text_pos = WX + settings.horizontal_offset
                                local label_x = parent_text_pos
                                
                                local BASE_SPACING = 20
                                local NUMBER_SPACING = 20
                                local TEXT_SIZE_FACTOR = settings.text_size
                                
                                if settings.text_centered then
                                    if settings.auto_center then
                                        local window_width = RIGHT - LEFT - scroll_size
                                        local total_spacing = BASE_SPACING + TEXT_SIZE_FACTOR
                                        if settings.show_track_numbers then
                                            total_spacing = total_spacing + NUMBER_SPACING / 2
                                        end
                                        
                                        if should_show_track then
                                            local center_x = LEFT + (window_width / 2) - (track_text_width / 2)
                                            if settings.icon_position == 1 then
                                                parent_text_pos = center_x + track_text_width + total_spacing
                                            else
                                                parent_text_pos = center_x - total_spacing - parent_text_width
                                            end
                                        else
                                            parent_text_pos = LEFT + (window_width / 2) - (parent_text_width / 2)
                                        end
                                    end
                                elseif settings.right_align then
                                    local right_margin = 20
                                    local total_spacing = BASE_SPACING + TEXT_SIZE_FACTOR
                                    if settings.show_track_numbers then
                                        total_spacing = total_spacing + NUMBER_SPACING
                                    end
                                    
                                    local icon_offset = 0
                                    local icon_width = settings.icon_position == 1 and TrackIconWidth(track)
                                    if icon_width then
                                        icon_offset = icon_width + settings.icon_spacing
                                    end
                                    
                                    parent_text_pos = RIGHT - scroll_size - parent_text_width - right_margin - settings.horizontal_offset
                                    if should_show_name then
                                        parent_text_pos = parent_text_pos - track_text_width - total_spacing - icon_offset + TrackIconShift(track)
                                    end
                                else
                                    if should_show_name then
                                        local total_spacing = BASE_SPACING + TEXT_SIZE_FACTOR
                                        if settings.show_track_numbers then
                                            total_spacing = total_spacing + NUMBER_SPACING
                                        end
                                        
                                        local actual_text_width = track_text_width
                                        if settings.show_track_numbers then
                                            local temp_name = display_name
                                            if settings.track_number_style == 1 then
                                                temp_name = string.format("%02d. %s", track_number, display_name)
                                            elseif settings.track_number_style == 2 then
                                                temp_name = string.format("%s -%02d", display_name, track_number)
                                            end
                                            actual_text_width = r.ImGui_CalcTextSize(ctx, temp_name)
                                        end
                                        
                                        local icon_offset = 0
                                        local icon_width = settings.icon_position == 2 and TrackIconWidth(track)
                                        if icon_width then
                                            icon_offset = icon_width + settings.icon_spacing
                                        end
                                        
                                        parent_text_pos = WX + settings.horizontal_offset + actual_text_width + total_spacing + icon_offset + TrackIconShift(track)
                                    end
                                end
                                
                                label_x = parent_text_pos
                                
                                if settings.show_label then
                                    local parent_color = r.GetTrackColor(parents[#parents])
                                    local r_val, g_val, b_val = r.ColorFromNative(parent_color)
                                    local parent_label_color = r.ImGui_ColorConvertDouble4ToU32(
                                        r_val/255, g_val/255, b_val/255,
                                        settings.label_alpha
                                    )
                                    
                                    if is_pinned or text_y >= WY + pinned_tracks_height then
                                        r.ImGui_DrawList_AddRectFilled(
                                            draw_list,
                                            label_x - 10,
                                            text_y - settings.label_height_padding,
                                            label_x + parent_text_width + 10,
                                            text_y + settings.text_size + settings.label_height_padding,
                                            parent_label_color,
                                            4.0
                                        )
                                        if settings.label_border then
                                            local parent_text_color = GetTextColor(parents[#parents], false, true)
                                            local border_color = (parent_text_color & 0xFFFFFF00) | ((settings.label_border_opacity * 255)//1)
                                            r.ImGui_DrawList_AddRect(
                                                draw_list,
                                                label_x - 10,
                                                text_y - settings.label_height_padding,
                                                label_x + parent_text_width + 10,
                                                text_y + settings.text_size + settings.label_height_padding,
                                                border_color,
                                                4.0,
                                                0,
                                                settings.label_border_thickness
                                            )
                                        end
                                    end
                                end

                                if is_pinned or text_y >= WY + pinned_tracks_height then
                                    local parent_text_color = GetTextColor(parents[#parents], false, true)
                                    r.ImGui_DrawList_AddText(
                                        draw_list,
                                        parent_text_pos,
                                        text_y,
                                        parent_text_color,
                                        combined_name
                                    )
                                end
                            end
                        end

                        if should_show_name then
                            local modified_display_name = display_name
                            
                            if settings.show_track_numbers then
                                if settings.track_number_style == 1 then
                                    modified_display_name = string.format("%02d. %s", track_number, display_name)
                                elseif settings.track_number_style == 2 then
                                    modified_display_name = string.format("%s -%02d", display_name, track_number)
                                end
                            end
                            
                            local text_width = r.ImGui_CalcTextSize(ctx, modified_display_name)
                            local text_x
                            local keep_text_aligned = false

                            if settings.text_centered then
                                keep_text_aligned = true
                                if settings.auto_center then
                                    local window_width = RIGHT - LEFT - scroll_size
                                    text_x = LEFT + (window_width / 2) - (text_width / 2)
                                else
                                    local offset = (max_width - text_width) / 2
                                    text_x = WX + settings.horizontal_offset + offset
                                end
                            elseif settings.right_align then
                                keep_text_aligned = true
                                text_x = RIGHT - scroll_size - text_width - 20 - settings.horizontal_offset
                            else
                                keep_text_aligned = true
                                text_x = WX + settings.horizontal_offset
                            end

                            text_x = RenderTrackIcon(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, keep_text_aligned)

                            if settings.show_label then
                                local label_color = GetLabelColor(track)
                                if is_pinned or text_y >= WY + pinned_tracks_height then
                                    r.ImGui_DrawList_AddRectFilled(
                                        draw_list,
                                        text_x - 10,
                                        text_y - settings.label_height_padding,
                                        text_x + text_width + 10,
                                        text_y + settings.text_size + settings.label_height_padding,
                                        label_color,
                                        4.0
                                    )
                                    if settings.label_border then
                                        local border_color = GetTextColor(track, is_child)
                                        border_color = (border_color & 0xFFFFFF00) | ((settings.label_border_opacity * 255)//1)
                                        r.ImGui_DrawList_AddRect(
                                            draw_list,
                                            text_x - 10,
                                            text_y - settings.label_height_padding,
                                            text_x + text_width + 10,
                                            text_y + settings.text_size + settings.label_height_padding,
                                            border_color,
                                            4.0,
                                            0,
                                            settings.label_border_thickness
                                        )
                                    end
                                end
                            end
                        
                            local text_color = GetTextColor(track, is_child)
                            text_color = (text_color & 0xFFFFFF00) | ((settings.text_opacity * 255)//1)
                            
                            if is_pinned or text_y >= WY + pinned_tracks_height then
                                r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, modified_display_name)
                            end
                          
                            if settings.show_info_line and not r.GetParentTrack(track) then
                                local info_text = GetFolderInfo(track)
                                local track_text_width = r.ImGui_CalcTextSize(ctx, modified_display_name)
                                local info_text_x
                                
                                local icon_offset = 0
                                local icon_width = TrackIconWidth(track)
                                if icon_width then
                                    -- the real width counts when the icon stands on the side of this text
                                    local same_side = settings.icon_position == (settings.right_align and 1 or 2)
                                    icon_offset = (same_side and icon_width or settings.icon_size) + settings.icon_spacing
                                end
                                
                                if settings.right_align then
                                    info_text_x = text_x - icon_offset - r.ImGui_CalcTextSize(ctx, info_text) - 20
                                else
                                    info_text_x = text_x + track_text_width + icon_offset + 20
                                end
                                
                                if is_pinned or text_y >= WY + pinned_tracks_height then
                                    r.ImGui_DrawList_AddText(draw_list, info_text_x, text_y, text_color, info_text)
                                end
                            end

                            local dot_size = 4
                            local dot_spacing = 1
                            local total_dots_height = (dot_size * 3) + (dot_spacing * 2)
                            local track_center = text_y + (settings.text_size / 2)
                            local dots_start_y = track_center - (total_dots_height / 2)
                            local dot_x = text_x + text_width + 5
                        
                            if settings.text_opacity > 0 and (is_pinned or text_y >= WY + pinned_tracks_height) and is_armed then
                                r.ImGui_DrawList_AddCircleFilled(
                                    draw_list,
                                    dot_x,
                                    dots_start_y + dot_size/2,
                                    dot_size/2,
                                    settings.status_dot_arm_color
                                )
                            end
                            
                            if settings.text_opacity > 0 and (is_pinned or text_y >= WY + pinned_tracks_height) and is_soloed then
                                r.ImGui_DrawList_AddCircleFilled(
                                    draw_list,
                                    dot_x,
                                    dots_start_y + dot_size + dot_spacing + dot_size/2,
                                    dot_size/2,
                                    settings.status_dot_solo_color
                                )
                            end
                            
                            if settings.text_opacity > 0 and (is_pinned or text_y >= WY + pinned_tracks_height) and is_muted then
                                r.ImGui_DrawList_AddCircleFilled(
                                    draw_list,
                                    dot_x,
                                    dots_start_y + (dot_size * 2) + (dot_spacing * 2) + dot_size/2,
                                    dot_size/2,
                                    settings.status_dot_mute_color
                                )
                            end
                            
                            if is_pinned or text_y >= WY + pinned_tracks_height then
                                local freeze_offset = 0
                                local number_gap = 0 -- the parent label stands further away with track numbers on
                                
                                if is_child and settings.show_parent_label then
                                    local parents = GetAllParentTracks(track)
                                    if #parents > 0 then
                                        local combined_name = ""
                                        for i = #parents, 1, -1 do
                                            local _, parent_name = r.GetTrackName(parents[i])
                                            parent_name = TruncateTrackName(parent_name, settings.track_name_length)
                                            combined_name = combined_name .. parent_name .. " / "
                                        end
                                        local parent_text_width = r.ImGui_CalcTextSize(ctx, combined_name)
                                        freeze_offset = freeze_offset + parent_text_width + 40
                                        if settings.show_track_numbers then number_gap = 20 end
                                    end
                                end
                                
                                if settings.show_info_line and not r.GetParentTrack(track) then
                                    local info_text = GetFolderInfo(track)
                                    local info_text_width = r.ImGui_CalcTextSize(ctx, info_text)
                                    freeze_offset = freeze_offset + info_text_width + 30
                                end
                                
                                RenderFreezeIcon(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, freeze_offset)
                                RenderNote(draw_list, track, track_y, track_height, text_x, text_width, vertical_offset, WY, is_pinned, pinned_tracks_height, freeze_offset + number_gap)
                            end
                        end
                    end
                    DrawEnvelopePointValues(draw_list, track, track_y, WY, is_pinned, pinned_tracks_height, is_child)
                    DrawEnvelopeNames(draw_list, track, track_y, WX, WY, max_width, is_pinned, pinned_tracks_height, is_child)
                end 
                end 
            ::continue_track_loop::
            end 
        end 
        
        if layered then r.ImGui_DrawListSplitter_Merge(grid_splitter) end
        if Report.show then Report.draw(draw_list, WX, WY, RIGHT - LEFT - scroll_size, Measurements()) end
        r.ImGui_End(ctx)
    elseif visible then
        r.ImGui_End(ctx)
    end
    
    RenderFreeFreezeIcons()
    HandleFreezeIconDrag()
    
    r.ImGui_PopStyleVar(ctx)
    r.ImGui_PopStyleColor(ctx, 2)
    r.ImGui_PopFont(ctx)

    ShowSettingsAndIconBrowser()

    if needs_font_update then
        settings_tab_restore = settings_tab
        ctx = r.ImGui_CreateContext('Track Names')
        CreateFonts()
        needs_font_update = false
    end

    if open then
        script_active = true
        r.defer(loop)
    else
        if script_active then
            SaveSettings()
            script_active = false
        end
    end
end

-- One copy at a time (added in 2.4.3). Two running copies draw two overlays, and settings
-- changed in the one never reach the other ("my settings don't apply"). Every copy writes a
-- heartbeat to the ExtState "instance": id|start|beat|version|path. A copy that starts while
-- another one is alive says so and stops; it leaves the theme colors and the toolbar alone.
InstanceGuard = { key = "instance", duplicate = false }
do
    local G = InstanceGuard
    local SECTION = Shared.guard_section
    local ALIVE = 1.5 -- seconds: a beat older than this belongs to a copy that is gone
    G.start_time = r.time_precise()
    G.id = string.format("%.6f-%s", G.start_time, tostring({}):match("(%x+)$") or "0")
    G.path = debug.getinfo(1, "S").source:match("^@?(.*)$") or "?"
    G.version = SCRIPT_VERSION

    function G.read()
        local v = r.GetExtState(SECTION, G.key)
        local id, start, beat, version, path = v:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|(.*)$")
        if not id then return nil end
        return { id = id, start = tonumber(start) or 0, beat = tonumber(beat) or 0, version = version, path = path }
    end

    function G.write(now)
        r.SetExtState(SECTION, G.key, table.concat({ G.id, string.format("%.6f", G.start_time),
            string.format("%.6f", now), G.version, G.path }, "|"), false)
        G.last_beat = now
    end

    -- another copy that is still alive, or nil
    local function other(now)
        local o = G.read()
        if o and o.id ~= G.id and now - o.beat < ALIVE and now >= o.beat then return o end
    end

    local function stop(o)
        G.duplicate = true
        r.ShowMessageBox(
            "TK Trackname or ReaDecorator is already running:\n\n"
            .. "    version " .. tostring(o.version) .. "\n    " .. tostring(o.path) .. "\n\n"
            .. "This second copy has been stopped. Two copies draw two overlays, and settings changed "
            .. "in one of them never reach the other.\n\n"
            .. "If REAPER asks whether to start a new instance of this script, choose Terminate instead.",
            "ReaDecorator", 0)
    end

    -- at the start: true when another copy runs (this one then stops)
    function G.start()
        local now = r.time_precise()
        local o = other(now)
        if o then stop(o) return true end
        G.write(now)
        return false
    end

    -- every frame: keeps the heartbeat fresh; false when this copy must stop
    -- (two copies started at the same moment: the later one gives way)
    function G.beat()
        local now = r.time_precise()
        if G.last_beat and now - G.last_beat < 0.4 and now >= G.last_beat then return true end
        local o = other(now)
        if o and (o.start < G.start_time or (o.start == G.start_time and o.id < G.id)) then
            stop(o)
            return false
        end
        G.write(now)
        return true
    end

    -- at exit: the heartbeat goes with the copy that wrote it
    function G.release()
        local o = G.read()
        if o and o.id == G.id then r.DeleteExtState(SECTION, G.key, false) end
    end
end

local success = pcall(function()
    if InstanceGuard.start() then return end
    color_cache = {}
    cached_bg_color = nil

    Welcome.start(Shared.section, r.GetExtState(Shared.section, "settings") ~= "")
    LoadSettings()
    TimeSelection.import(settings, Shared.section)
    ArrangePresets.init(json)
    ArrangeColors.init(ArrangePresets)
    ArrangeColors.import(json, Shared.section)
    LoadExcludedTracks()
    CreateFonts()

    if settings.custom_colors_enabled then
        grid_divide_state = r.GetToggleCommandState(42331)
        if grid_divide_state == 1 then
            r.Main_OnCommand(42331, 0)
        end

        ArrangeColors.apply(settings, true)
    end

    SetButtonState(1)
    r.defer(loop)
end)



r.atexit(function()
    -- a second copy that stopped at once touches nothing: the first one keeps running
    if InstanceGuard.duplicate then return end
    InstanceGuard.release()
    SetButtonState(0)
    SaveSettings()
    TimeSelection.release()
    Shared.dim_states()
    
    ArrangePresets.flush(true)
    ArrangeColors.release()

    if grid_divide_state == 1 then
        r.Main_OnCommand(42331, 0)
    end
    
    r.UpdateArrange()
    r.TrackList_AdjustWindows(false)
end)

if not success then
    r.ShowConsoleMsg("Script error occurred\n")
end





