-- @description TK_TRANSPORT
-- @author TouristKiller
-- @version 2.4.4
-- @changelog
--[[
    v2.4.4:
    + Fixed: docking or undocking the icon browser could stop the script with "ImGui_End: Calling End() too many times!".

    v2.4.3:
    + Added: Lock Position and Lock Size in the right-click menu of the transport, so you can lock and unlock the window without opening Settings. They are the same settings as in Settings > Window. Requested by dna598

    v2.4.2:
    + Fixed: After a click in the transport REAPER's keyboard shortcuts did not work until you clicked in REAPER again, because the transport window kept the keyboard. It now gives the keyboard back to the arrange or the track list right after the click, so the space bar and your other shortcuts keep working. With js_ReaScriptAPI installed, the MIDI editor or an FX window gets it back if you were working there. Text fields, menus, the Quick FX results, the Settings window and edit mode keep the keyboard while you use them. Reported by Holzwurm
    + Added: Return keyboard (Settings > Window) switches this off. It is on by default, also for existing presets

    v2.4.1:
    + Added: Icon buttons can be rectangular. An icon that is wider or higher than a square keeps its own shape instead of being squeezed, with its three states (normal, hover, on). The new Keep proportions option (Properties > Image and shape) is switched on when you pick an icon; existing buttons stay as they are until you switch it on or pick another icon. Requested by todoublez
    + Added: Buttons with an icon or image can have a size of their own: Button width and Button height set the whole button, and Align puts the picture and its text at the left, in the center or at the right. So a row of buttons can have one width, with the icons neatly at the left. 0 is automatic: as large as the picture and text need, as it was
    + Changed: For buttons with an icon or image, Width is now called Icon size or Image size, which is what it always set
    + Changed: The Icon Browser shows rectangular icons in their own shape

    v2.4.0:
    + Added: CPU widget (Widgets): the CPU use of REAPER with the realtime load (how much of the time for each audio block is used; near 100% the sound starts to break up), a load bar, an xrun counter in the Stage layout and a warning level of your own. Choose CPU or Realtime as the main value. It needs the extension TK Native Helper 1.2.0 (ReaPack > TK Scripts > Extensions, restart REAPER); without it the widget reads REAPER's own Performance Meter while that is open (js_ReaScriptAPI). Off by default. Requested by dna598
    + Fixed: Cursor Position, Time Selection and the Musical position widget ignored the project start measure (Project Settings), so with a start measure of -4 they showed the wrong bar. They now show the same bar and beat as REAPER's ruler. Reported by Holzwurm
    + Fixed: Cursor Position and Time Selection counted the beats, and the length of the selection, wrong after a time signature change
    + Changed: Time Selection shows the last two digits in hundredths of a beat, like REAPER (half a beat is .50, it was .48)

    v2.3.1:
    + Fixed: Quick FX: the results list could open behind the TK Transport window. It now stays on top of the transport, also when the transport is always on top and you click in it while the list is open (Windows, with js_ReaScriptAPI). Reported by Rutgerus
    + Changed: Quick FX: the results open while you type, without pressing Enter first, and follow your typing faster. The search field keeps the keyboard; pick a result with the arrow keys and press Enter to add it
    + Fixed: Quick FX: the results list is placed above the search field when there is more room there (a transport at the bottom of the screen), is made shorter when neither side has room, and stays inside REAPER's window, also on a second monitor
    + Added: Font and Bold for the text on the screens: the LCD display, the VU meter label, the LED strip labels and the decor screens and label tape (Buttons tab), so they can match the rest of your transport. Courier New bold stays the default, so existing setups look the same. Requested by Rutgerus

    v2.3.0:
    + Added: Follow TK Theme (Settings > Base style): the transport is drawn in the colours of the loaded TK Theme, accent included - the window, the transport buttons and the components. Your own colours are kept and come back as soon as you switch it off, and presets and tabs always save your own colours. It is off by default
    + Added: Custom buttons choose how they follow TK Theme, in Properties > Colours: Tinted (their own colours drawn toward the theme, the default), Theme or Own. The Base style page sets all buttons at once, and the choice is part of Copy style
    + Added: Marker & region bar (Time and position): the region you are in, its last marker, time left, a progress bar and the next region, with arrows and a list to jump. A jump happens immediately or at the end of the current region, so a song is never cut off halfway. Compact (one line) or Stage layout with a large name for live use
    + Added: Six widgets in a new Widgets group, each with a Compact and a Stage layout and its own font and colours: Recording (armed tracks, take time, disk time left, metronome), Countdown (to the end of the time selection, region, next marker or project, in the alert colour during the last seconds), Track (selected or last touched track with M S R buttons, meter, volume and FX count), Project & audio (sample rate, buffer, latency, length, unsaved changes), Musical position (bar.beat, tempo, time signature, beat lights) and Undo (last action and redo, with buttons)
    + Added: Displays, a new group of three live screens: a VU meter (master or selected track, one or two needles, 0 VU at -18 dBFS or a reference of your own, peak lamp), an LED strip (the beat, the transport state with PLAY REC LOOP CLICK, or a level meter) and an LCD (time, bars and beats, tempo, time signature, region, selected track or your own text, as an LCD, LED or glass screen)
    + Added: Decor in the Buttons tab (+ Decor under the button list): ready-made elements to build a transport with - LCD, LED and glass screens, plates, inset wells, brushed metal, wood, screws, grooves and label tape. They are custom buttons of their own kind, sharp at any size and never clickable, placed behind everything or among the buttons, and they follow TK Theme (wood and tape keep their own look)
    + Changed: The Z-order page lists the region bar, the widgets and the displays
    + Changed: Nothing changes for existing setups: every new part is off until you switch it on, and presets and button files stay as they were

    v2.2.0:
    + Changed: The graphic transport buttons are redrawn. All twelve styles now draw the same symbols on one shared grid, so the seven buttons have one size and line up; Rewind and Forward show go-to-start and go-to-end symbols (what they do), Loop shows a repeat symbol, and Gaming is hand-drawn pixel art. Presets keep the style they had
    + Added: Three image sets under Graphic style: Console (dark rubber keys with LEDs and a red record dome), Tape deck (aluminium piano keys that drop when pressed - while recording, Record and Play are both down) and Sticker (die-cut vinyl). They show pressed and lit keys by themselves and keep their own colours
    + Changed: Button size now goes up to 6.0 and Spacing down to 0, so the transport buttons can be much larger and can touch
    + Added: Fit window height (Size card, Graphic and Custom mode): switch it off to keep the button size when the window is lower than the buttons. It is on by default, which is how it always worked
    + Added: Save all, at the right of the tab row, saves the loaded transport preset and button preset in one go; a dot on the Transport and Buttons tabs shows unsaved changes, and closing the Settings window with unsaved changes asks Save / Don't save / Cancel. When things are saved has not changed
    + Added: Group toggles have a fourth mode, Show / hide: while on it hides only the groups you tick and leaves everything else alone. Radio, Toggle and Cycle work as before (while on, they show only the ticked groups and hide everything else, ungrouped buttons too)
    + Changed: A button's background is now a clear three-way choice in Properties > Colours: Follow Base style, Solid or See-through. The old checkbox hid the Follow state and set it to a fixed value just by opening the button. The Base style page has a Button backgrounds card that says what See-through affects, counts the custom buttons per choice and can let them all follow again
    + Added: Fonts page under General, with every transport font on one page
    + Changed: The page list has a General and an Editing group (Alignment guides, Z-order); Show all / Hide all sits in the list header; card titles name the mode they belong to; cards that save straight away say so; a dot after the preset name shows unsaved changes
    + Fixed: Renaming a group now carries it along in every group toggle (ticked groups and cycle views); new groups show unticked in the Toggle view instead of being filled in on opening
    + Fixed: The Time signature visibility dot switched a setting the transport does not read, so it did nothing
    + Fixed: Time selection Hover and Active colours edited settings the transport does not use; they now change the button
    + Removed: Unused old code (the old images page, the old Instance Manager window and other leftovers), about 380 lines

    v2.1.0:
    + Changed: Settings window redesigned: a title row with search, the pages grouped in a list on the left (General, Playback, Time and position, Mixing, Tools, Decoration) with the visibility dots, every page laid out in cards with the label on the left, and the preset bar in one row at the bottom - all settings, presets and button files stay exactly as they were
    + Changed: The Settings window can be resized and remembers its size; the window menu (three lines in the title row) has Reset window size
    + Added: Search (Ctrl+F) finds individual settings as well as pages; click a result to jump to the setting, which lights up for a moment
    + Added: A dot after a setting that differs from what a fresh install has; click the dot to reset that setting, or use Reset page next to the page title (asks for a second click)
    + Added: Looks for the Settings window: Graphite (the default), Midnight, Ember, Forest, Dusk, Studio grey and Paper (light), chosen in the window menu (three lines in the title row). While a TK Theme is loaded the window follows its colours instead; switch that off with Follow TK Theme colours
    + Changed: The Instance Manager is now the Instances tab of the Settings window - the right-click menu item Instance Manager opens it there; creating, launching and deleting instances works as before, and the tab shows which instance you are editing
    + Changed: Buttons tab: the button list shows groups as headings with Rename and + (drag a button onto a heading to move it into that group), and the editor has a Properties / Actions / Toggle switch with every section in its own card; the click actions (click, Alt, Shift, Ctrl) share one layout
    + Fixed: Every change on a Transport settings page now lights up Resave - font and colour changes and changes to single H/V lines did not before; pages that save by themselves do not light it up
    + Fixed: Number fields with + and - no longer overlap larger numbers
    + Fixed: The Settings window now always restores its styles, also on a frame where it is not drawn, which could otherwise end in a 'Missing PopStyleColor' error

    v2.0.10:
    + Fixed: Opening a button's right-click menu crashed TK Transport ("Cannot have an empty ID at the root of a window") when a menu entry had an empty name - such entries now show as "(unnamed)", and entries with the same name no longer clash - Reported by Andrei
    + Changed: Safer preset saving, against presets that went missing after restarting REAPER - transport and button presets are now written to a temporary file first and only replace the old file once the save has fully succeeded, so a failed save (for example a full disk) keeps the previous version - Reported by Andrei
    + Fixed: Saving a preset whose name contains characters Windows does not allow in file names (\ / : * ? " < > |) failed silently while the preset looked saved; such names are now refused with an explanation, and a failed save shows a message instead of saying nothing
    + Fixed: "Save New" for transport presets did not remember the new preset, so the previous preset was loaded again at the next start
    + Changed: The transport and button preset lists now show all presets at once and in alphabetical order - the lists stopped at 8 entries and needed scrolling, so presets further down the list could look missing - Reported by Andrei
    + Added: Copy and paste colour codes on any colour swatch - hover the swatch and press Ctrl+C to copy it as #RRGGBBAA, or Ctrl+V to paste a code like #3A3A3AFF, 3A3A3A or 0x3A3A3AFF. Pasting into the picker's own Hex field did not always take, because the paste lands after the text already there unless it is selected first - Reported by Andrei

    v2.0.9:
    + Fixed: TK Transport crashed right after starting with "ImGui_End: Missing PopStyleColor()" on new installs - the Envelope (ENV) button, visible by default, treated REAPER's "No override" state as an active override and pushed one color too many - Reported by Loukas and Bone (SP)

    v2.0.8:
    + Added: TK Transport checks the installed ReaImGui version at startup and asks to update when it is older than 0.10.0.5, instead of failing with a misleading "ImGui_End: Missing PopStyleColor()" error - Reported by Loukas

    v2.0.7:
    + Added: Decorative / Image Only buttons have a "Behind Transport" option that draws them behind the transport elements, so they can be used as backgrounds and frames
    + Added: New "Background Buttons" layer in Z-Order (Layer), below Transport by default, to set how deep those buttons sit
    + Changed: Decorative / Image Only buttons can now be as wide and tall as the transport window instead of being limited to 400 px; regular buttons keep the 400 px limit
    + Changed: Copy Style and "Copy style from last button" also copy the "Behind Transport" option

    v2.0.6:
    + Changed: Copy Style now also copies height, icon/image (incl. custom image path), image tinting (incl. Tint ON/OFF), Invisible BG, text position, toggle ON/OFF colors and the System Fonts setting
    + Fixed: Paste Style did not reset values that were at their default on the source button - for example a custom tint on the target button stayed after pasting
    + Changed: "New button - Copy style from last button" now copies the same appearance settings as Copy Style
    + Changed: Copy Style Settings window redesigned - two columns grouped like the button editor, a checkbox per group, quick All / None / Colors only / Layout only buttons and a count of selected properties
    + Added: Confirmation before deleting a transport preset or button preset and before Reset Defaults, so a misclick no longer throws work away
    + Changed: Settings list split into General and Components; each component shows a dot for its visibility that you can click to show or hide it
    + Changed: Transport and button preset bars now share one layout and color scheme; the new-name field shows a hint and Resave is highlighted while there are unsaved changes
    + Changed: All settings sections use one heading style
    + Changed: "(Toggle active ...)" notes in the button Properties now link straight to the Toggle view
    + Changed: Button editor columns scale with the available width instead of fixed pixel positions
    + Changed: Group settings moved to a fixed group bar below the button settings, visible in Properties, Actions and Toggle; Paste Style to Group moved there as well
    + Fixed: With current ReaImGui versions, TK Transport's own window could be mistaken for REAPER's native transport when positioning relative to the REAPER transport or TCP
    + Removed: Debug console output when creating a preset-load action, and outdated help text in the Buttons tab

    v2.0.5:
    + Fixed: Monitor Volume did not reflect or control the actual master hardware output volume - it now reads/writes the master output 1 send volume directly instead of nudging via SWS actions and tracking a cached value that drifted out of sync
    + Fixed: Right-click reset on Monitor Volume only reset the display, not the real output volume
    + Removed: SWS dependency for Monitor Volume (native REAPER API is used now)

    v2.0.4:
    + Fixed: Icon Browser could crash after being accidentally docked - the window can no longer be docked and is automatically undocked

    v2.0.3:
    + Fixed: Script failed to load ("'end' expected") due to two missing 'end' statements in GetReaperCustomColors

    v2.0.2:
    + Fixed: Custom Color Picker colors were applied wrong on macOS (red applied as blue) due to platform-specific native color byte order - now uses ColorToNative for cross-platform correctness

    v2.0.1:
    + Added: Quick FX now also adds plugins to the Master track when it is selected
    + Added: Color Picker option "Use custom colors" - use your own 16 colors instead of REAPER's native custom colors
    + Added: Edit custom colors from the settings panel or by right-clicking a swatch in the Color Picker
    + Fixed: Custom color swatches showed wrong colors (red appeared as blue) due to incorrect color format handling

    v2.0.0:
    + Fixed: Custom transport button images reverted to graphic mode after toggling Show Transport off and on again (images are now restored when the transport becomes visible)
    + Fixed: Transport mode (Text/Graphic/Custom) and custom image settings are now saved immediately so they persist after a restart

    v1.9.9:
    + Fixed: Error "bad argument #5 (number has no integer representation)" when opening Settings while dragging/moving the transport panel

    v1.9.8:
    + Added: H-Line and V-Line settings are now auto-sorted by position (H top-to-bottom, V left-to-right)
    + Added: Bulk actions for H-Line and V-Line (full length, show/hide all, apply color, apply thickness)
    + Added: Bulk absolute offsets (H X offset, V Y offset)
    + Fixed: Bulk offset apply now uses absolute positioning (no cumulative jump/clamp issue)
    + Added: Time Selection option to hide/show the "Selection:" label
    + Added: Slider Height setting for Master Volume and Monitor Volume fader style

  v1.9.7:
  + Removed: MIXER (this is now a standalone script - TK_Mixer)

  v1.9.6:
  + Fixed: Tempo drag not working on macOS (replaced JS_Mouse_SetPosition cursor-warp logic with ImGui_GetMouseDragDelta, which avoids the Cocoa mouse event suppression after CGWarpMouseCursorPosition)

  v1.9.4:
  + Added: Configurable transport button order (reorder via up/down arrows in settings)
  + Added: Optional button background for transport buttons (color, hover, active, padding, rounding, border)
  + Added: Separate icon color setting for graphic transport buttons
  + Added: Extra width (horizontal padding) control for transport button backgrounds
  + Fixed: Arrow icons (rewind/forward) now properly centered within button area
  + Fixed: Equal spacing between transport buttons when background is enabled
  + Refactored: Graphic and text mode rendering now use a single data-driven loop

  v1.9.3:
  + Fixed: Time display now respects Project start time offset (CursorPosition, TimeSelection, WaveformScrubber)
  + Fixed: Tempo drag not working on macOS (JS_Mouse_SetPosition verification)

  v1.9.2:
  + Added: Text hover/active colors for transport widgets (Tempo, TapTempo, TimeSig, TimeSelection, CursorPos, Env, WindowSetPicker)
  + Added: Text hover/active colors for custom buttons
  + Added: Text hover/active colors for tabs
  + Added: Text hover/active colors for mixer button
  + Added: Double-click on fader to reset volume to 0 dB

  v1.9.0:
  + Added: Center Name option for mixer track names
  + Added: Double-click in empty mixer area to create new track (Was previously not possible when there was not at least one track)
  + Added: Delete Selected Tracks option in context menu when multiple tracks selected
  + Added: Right-click context menu on track name (same as fader/track number)

  v1.8.9:
  + Added: "Always visible" option for tabs - keeps tab bar expanded when reopening the script
  + Changed: Toggle button is hidden when "Always visible" is enabled

  v1.8.8:
  + (previous changes)

  v1.8.7:
  + Added: Option to hide TCP icons while keeping TK mixer icons visible (sync restores when re-enabled)
  + Added: Divider menu option to toggle tracks until the next divider

  v1.8.6:
  + Added: Fader Background Styles - 11 visual styles for fader backgrounds
  + Added: Track color integration - All fader background styles work with track colors
  + Added: Gradient styles (Vertical, Horizontal, Center) with 3-color option
  + Added: VU Zones style - Green/Yellow/Red zones based on dB levels
  + Added: LED Segments style - Retro mixer look
  + Added: Brushed Metal style - Subtle horizontal lines texture
  + Added: Carbon Fiber style - Weave pattern texture
  + Added: Noise/Grain style - Analog film grain texture
  + Added: Grid/Mesh style - Vintage mixer grid pattern
  + Added: dB Scale style - Hardware mixer scale markings with color zones
  + Added: Inset shadow effect for depth
  + Added: Edge glow effect with customizable color

  v1.8.5:
  + Added: VU Meter styles - 4 different visual styles (Analog, Analog Light, LED Bars, Digital)
  + Added: VU style selector in mixer settings with immediate save

  v1.8.4:
  + Added: Image knob style - Uses knob01.png from Images folder with color-coded indicator dot
  + Added: Bipolar knob support for EQ gain (color based on deviation from center)
  + Added: Strip indicator now always shows EQ/Comp/Limit with status colors (white=hidden, green=active, orange=bypassed)
  + Fixed: Knob style persistence - Now saves immediately when changed
  + Fixed: Image knob recovery - Auto-reloads image if pointer becomes invalid

  v1.8.3:
  + Added: Mixer Only Mode - New script TK_MIXER_ONLY.lua to run mixer without transport

  v1.8.2:
  + Added: Right-click menu on track number (same as fader context menu)
  + Added: Right-click menu on MASTER label (same as master fader context menu)
  + Added: Dynamic FX slot name truncation (adapts to track width)
  + Added: R/M/S buttons position option (Top or Bottom of fader)
  + Added: Track icon display mode (Overlay on fader or separate Section)
  + Added: Track icon section height setting
  + Added: Track icon section background option with rounding support
  + Added: Track name background now shows for tracks without custom color (dark grey fallback)
  + Added: 3 new fader handle styles (Glass, VU Needle, Cyberpunk)
  + Added: Cyberpunk fader style color picker with pulsating glow effect
  + Added: Quick Solo Mode - Shift+click Solo button for exclusive solo
  + Added: Gain Staging Indicator - Shows HOT/Loud/Low warnings above fader
  + Added: A/B Compare - Store and switch between two fader positions (right-click menu)
  + Added: Channel Linking - Link multiple faders to move together (right-click menu)
  + Fixed: Consistent track name position regardless of active modules
  + Fixed: Master track height not affected by track icon section setting
  + Fixed: FX slots expand/collapse now maintains consistent track name position
  + Fixed: Track icon section background now respects button rounding setting

  v1.8.1:
  + Fixed: Time signature showing -1/-1 when loading old projects with "Bring FX online after load"
  + Added: Option to remember mixer window state on startup (Mixer Settings)

  v1.8.0:
  + Added: Knob Style setting - choose from 5 visual styles (Classic, Modern, Vintage, LED, Minimal)
  + Added: Track color setting for knobs (background color for Classic/Minimal styles)
  + Added: Indicator color setting for knobs (value indicator color, not used in Vintage)
  + Added: HPF/LPF knobs now same size as Comp/Lim knobs (radius 8)
  + Added: Smart FX positioning - Trim and VU JSFX now insert after instrument on MIDI tracks
  + Added: ChannelStrip modules (EQ/Comp/Lim) now load with internal bypass enabled by default
  + Fixed: Trim module value conversion (now uses actual dB values instead of normalized)
  + Fixed: Trim knob only responding on one track (unique ID per track)
  + Fixed: VU JSFX positioning after Trim or instrument
  + Fixed: Fader handles and meters now fixed width (don't scale with channel width)
  + Fixed: Fader handle now draws on top of icons
  + Fixed: Bypass visual indicator now checks both plugin enabled AND internal bypass parameter
  + Fixed: Ratio knob wider for better text display
  + Fixed: Ratio label position adjusted
  + Fixed: Routing indicator separator character (was showing corrupt unicode)
  + Removed: Unused "Knob Track" color settings replaced with clearer "Indicator" and "Track" settings

  v1.7.7:
  + Fixed: Input FX checkbox now toggles all Input FX bypass at once (was using wrong parameter)

  v1.7.6:
  + Added parameter functionality (compleet functionality /sync with tcp /mcp)
  + Fixed: VU metering (more accurate metering)
  + Added: Input /output /Input FX /Record mode
  + Added: al lot more impovements

  v1.7.5:
  + forgotten to add the jsfx file in previous version

  v1.7.4:
  + Added: Tabs system - create multiple tabs with different transport/button presets
  + Added: Tab bar with collapsible toggle, customizable colors and styling
  + Added: Per-tab transport preset and button preset assignment
  + Added: Quick Toggle panel for fast visibility control of all transport elements
  + Added: Clear All button in TK Mixer sidebar
  + Added: Mono/stereo toggle button for master track
  + Added: VU meter with dual needles (VU + Peak hold)
  + Added: FX slot font size setting
  + Added: FX slot text left-aligned, reduced spacing
  + Added: Action Finder for all click actions (left, alt, shift, ctrl, right-click menu)
  + Added: Find button to search and assign actions directly
  + Added: Clear (X) button to remove action from any click type
  + Added: Edit and Add button icons on group headers
  + Fixed: Mixer styling now saved separately (persists across tab/preset switches)
  + Fixed: Mixer button visibility/position saved per transport preset
  + Fixed: Mixer presets now project-specific (removed global option)
  + Fixed: Corrupt mixer track data validation and auto-repair
  + Fixed: Missing tracks in presets are filtered with warning


  v1.7.2:
  + Added: Peak meters with decay and hold indicators
  + Added: Peak display above meters (shows max peak, red background on clip)
  + Added: Click peak display to reset max value
  + Added: Meters settings tab with customizable colors
  + Added: Tick marks with dB values on meters
  + Fixed: Clip detection now correctly triggers at 0 dB

  v1.7.1:
  + Fixed: Folder border 
  + Fixed: Fx slots Scrolling

  v1.7:
  + Greatly expanded mixer functionality
  
  v1.6:
  + Z-Order system for all transport elements and custom buttons
  + Control render order: higher values draw on top of lower values
  + Z-Order settings panel in Transport > Z-Order (Layer)
  + Individual z-order per custom button in button editor
  + Arrow buttons to quickly swap element order
  + Reset to defaults option
  
  v1.5:
  + Vertical and horizontal decorative lines (customizable color, thickness, position)
  + Various button shapes: star, hexagon, pentagon, triangle, circle, rectangle
  + Image-only decorative mode with extensive formatting options
  + Window background image support (tiled, centered, horizontal/vertical stretch)
  + Background image scale control
  + Improved toggle button settings with separate state configurations
  + Adjustable button state text and overlay colors (independent from button color)
  + Font styles: Bold, Italic, Bold Italic support for all text elements
  + System Fonts: scan and use installed system fonts with search functionality
  + Vertical text display option for custom buttons
  + Text color picker repositioned for better workflow
  + Y position range extended to -100 for larger custom buttons
  + Font UI improvements: compact R/S scan button, aligned controls
  
  v1.4.5:
  + Added style dropdown in settings for: Transport, Tempo, Time Signature, Local Time, 
    TapTempo, Envelope, Cursor Position, Time Selection, Battery, Window Set Picker,
    Master Volume, Monitor Volume, TK Mixer, TK Mixer Button, Transport Popup
  ]]--
---------------------------------------------------------------------------------------------
local r = reaper

-- TK Transport uses the ReaImGui 0.10 font API (size passed to PushFont, not CreateFont).
-- Older versions fail with misleading errors such as "Missing PopStyleColor()", so stop early.
do
 local REQUIRED_REAIMGUI = { 0, 10, 0, 5 }
 local required_str = table.concat(REQUIRED_REAIMGUI, ".")
 local installed_str
 if r.ImGui_GetVersion then
  for _, v in ipairs({ r.ImGui_GetVersion() }) do
   if type(v) == "string" and v:match("^0%.%d") then installed_str = v end
  end
 end
 local too_old = not installed_str
 if installed_str then
  local parts = {}
  for n in installed_str:gmatch("%d+") do parts[#parts + 1] = tonumber(n) end
  for i = 1, #REQUIRED_REAIMGUI do
   local have, need = parts[i] or 0, REQUIRED_REAIMGUI[i]
   if have ~= need then too_old = have < need break end
  end
 end
 if too_old then
  r.MB("TK Transport requires ReaImGui " .. required_str .. " or newer.\n\n"
   .. "Installed: " .. (installed_str or (r.ImGui_CreateContext and "unknown (too old)" or "not installed")) .. "\n\n"
   .. "Update it via Extensions > ReaPack > Browse packages > \"ReaImGui\", then restart REAPER.",
   "TK Transport", 0)
  return
 end
end

local ctx = r.ImGui_CreateContext('Transport Control')

-- Every colour swatch (all ColorEdit4 calls, also in the button editor modules,
-- which share this reaper table) gets a reliable copy/paste route:
-- hover a swatch and press Ctrl+C to copy "#RRGGBBAA", Ctrl+V to paste a hex
-- code such as #3A3A3AFF, 3A3A3A or 0x3A3A3AFF. ImGui's own Hex field in the
-- picker appends a paste to the text already there unless that is selected first.
do
 local orig_ColorEdit4 = r.ImGui_ColorEdit4
 local function ParseHexColor(text, old_col)
  if type(text) ~= "string" then return nil end
  local hex = text:gsub("%s", ""):gsub("^#", ""):gsub("^0[xX]", "")
  if not hex:match("^%x+$") then return nil end
  if #hex == 8 then return tonumber(hex, 16) end
  if #hex == 6 then return (tonumber(hex, 16) << 8) | ((old_col or 0xFF) & 0xFF) end
  return nil
 end
 r.ImGui_ColorEdit4 = function(c, label, col, flags)
  local rv, new_col = orig_ColorEdit4(c, label, col, flags)
  local hovered = r.ImGui_IsItemHovered(c) and not r.ImGui_IsAnyItemActive(c)
  -- Keep Ctrl+C / Ctrl+V away from REAPER (it would copy/paste items) while over a swatch
  if hovered and r.ImGui_SetNextFrameWantCaptureKeyboard then
   r.ImGui_SetNextFrameWantCaptureKeyboard(c, true)
  end
  if hovered and r.ImGui_IsKeyDown(c, r.ImGui_Mod_Ctrl()) then
   if r.ImGui_IsKeyPressed(c, r.ImGui_Key_V(), false) then
    local pasted = ParseHexColor(r.ImGui_GetClipboardText(c), new_col)
    if pasted then return true, pasted end
   elseif r.ImGui_IsKeyPressed(c, r.ImGui_Key_C(), false) then
    r.ImGui_SetClipboardText(c, string.format("#%08X", new_col or 0))
   end
  end
  return rv, new_col
 end
end


local script_version = "2.4.4"
do
    local info = debug.getinfo(1, 'S')
    if info and info.source then
        local file = io.open(info.source:match("^@?(.*)"), "r")
        if file then
            for i = 1, 10 do
                local line = file:read("*l")
                if line and line:match("^%-%- @version") then
                    script_version = line:match("@version%s+([%d%.]+)")
                    break
                end
            end
            file:close()
        end
    end
end

local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local os_separator = package.config:sub(1, 1)
package.path = script_path .. "?.lua;"

local json = require("json")
local preset_path = script_path .. "tk_transport_presets" .. os_separator
local preset_name = ""
local transport_preset_has_unsaved_changes = false
local ApplyTcpIconVisibility


local CustomButtons = require('custom_buttons')
local ButtonEditor = require('button_editor')
local ButtonRenderer = require('button_renderer')
local SettingsUI = require('settings_ui')
local IconBrowser = require('icon_browser')

local COMMANDS = {
 PLAY = 1007,
 STOP = 1016,
 PAUSE = 1008,
 RECORD = 1013,
 REPEAT = 1068,
 GOTO_START = 40042,
 GOTO_END = 40043
}

local DEFAULT_BUTTON_ORDER = {"rewind", "play", "stop", "pause", "record", "loop", "forward"}

local TRANSPORT_BTN_DEFS = {
 rewind  = { id = "<<",    size_key = "rewind",  command = 40042, use_custom = "use_custom_rewind_image",  custom_img = "rewind",  draw_fn = "DrawArrows", draw_arg = false },
 forward = { id = ">>",    size_key = "forward", command = 40043, use_custom = "use_custom_forward_image", custom_img = "forward", draw_fn = "DrawArrows", draw_arg = true },
 play    = { id = "PLAY",  size_key = "play",    command = 1007,  use_custom = "use_custom_play_image",    custom_img = "play",    draw_fn = "DrawPlay" },
 stop    = { id = "STOP",  size_key = "stop",    command = 1016,  use_custom = "use_custom_stop_image",    custom_img = "stop",    draw_fn = "DrawStop" },
 pause   = { id = "PAUSE", size_key = "pause",   command = 1008,  use_custom = "use_custom_pause_image",   custom_img = "pause",   draw_fn = "DrawPause" },
 record  = { id = "REC",   size_key = "rec",     command = 1013,  use_custom = "use_custom_record_image",  custom_img = "record",  draw_fn = "DrawRecord" },
 loop    = { id = "LOOP",  size_key = "loop",    command = 1068,  use_custom = "use_custom_loop_image",    custom_img = "loop",    draw_fn = "DrawLoop" },
}

local TRANSPORT_BTN_LABELS = {
 rewind = "Rewind", forward = "Forward", play = "Play", stop = "Stop",
 pause = "Pause", record = "Record", loop = "Loop",
}

local tap_tempo = {
 times = {},
 average_times = {},
 clock = 0,
 average_current = 0,
 clicks = 0,
 z = 0,
 w = 0,
 last_time = 0
}

local tempo_drag = {
 dragging = false,
 start_value = 0,
 accumulated_delta = 0,
 button_center_x = nil,
 button_center_y = nil,
 last_mouse_y = nil,
 mouse_anchor_x = nil,
 mouse_anchor_y = nil
}

local shuttle_wheel = {
 is_dragging = false,
 last_mouse_angle = 0,
 current_speed = 0,
 center_x = 0,
 center_y = 0,
 last_update_time = 0,
 speed_decay = 0.95,
 rotation_angle = 0,
 accumulated_rotation = 0
}

-- Waveform Scrubber variables
local waveform_scrubber = {
 is_dragging = false,
 waveform_data = {},
 last_project_length = 0,
 last_cache_time = 0,
 cache_valid = false,
 cache_update_interval = 0.5, -- seconds
 samples_per_pixel = 1000,

 -- Advanced peak cache system
 peak_cache = {},
 cache_stats = {hits = 0, misses = 0, size = 0},
 last_update_time = 0,
 cache_keys_lru = {}, 
 item_modification_times = {} 
}

local battery_status = {
 level = -1,
 is_charging = false,
 manual_refresh = false
}

-- Quick FX Zoeker variabelen
local quick_fx = {
 search_text = "",
 results = {},
 show_results = false,
 selected_index = -1,
 last_search = "",
 result_window_open = false,
 fx_list = {},
 fx_list_loaded = false,
 fx_list_path = r.GetResourcePath() .. "/Scripts/Sexan_Scripts/FX/FX_LIST.txt",
 font = nil,  -- Cache voor font object
 last_text_change_time = 0,  -- Timestamp voor debounce
 debounce_delay = 0.15,  -- seconds of quiet typing before the list is searched again (was 0.3 before 2.3.1)
 res_hwnd = nil, main_hwnd = nil, res_find_t = nil,  -- QuickFXKeepAbove (2.3.1)
}
-- the results window's own title, so QuickFXKeepAbove can find it (unique per instance)
quick_fx.res_title = "TK Quick FX " .. (tostring(quick_fx):match("%x+$") or "1")

local visual_metronome = {
 enabled = false,
 jsfx_track = nil,
 jsfx_index = -1,
 beat_flash = 0,
 beat_position = 0,
 downbeat_flash = 0,
 size = 40,
 color_offbeat = 0xFF0000FF,
 color_beat = 0x00FF00FF,
 color_ring = 0x0080FFFF,
 color_off = 0x333333FF,
 fade_speed = 8.0,
 show_beat_flash = true,
 show_position_ring = true,
 ring_thickness = 3,
 show_beat_numbers = true,
 current_beat_in_measure = 0
}

local windowset_screenshots = {
 textures = {},
 folder_path = script_path .. "windowset_screenshots" .. os_separator,
 resolution_presets = {
  {name = "1280x720 (HD)", w = 1280, h = 720},
  {name = "1600x900 (HD+)", w = 1600, h = 900},
  {name = "1920x1080 (Full HD)", w = 1920, h = 1080},
  {name = "2560x1440 (QHD)", w = 2560, h = 1440},
  {name = "3440x1440 (UW QHD)", w = 3440, h = 1440},
  {name = "3840x2160 (4K UHD)", w = 3840, h = 2160},
  {name = "4096x2160 (DCI 4K)", w = 4096, h = 2160},
  {name = "5120x2880 (5K)", w = 5120, h = 2880},
  {name = "7680x4320 (8K)", w = 7680, h = 4320},
 }
}

local section_states = {
 transport_open = false,
 cursor_open = false,
 metronome_open = false,
 timesel_open = false,
 tempo_open = false,
 playrate_open = false,
 env_open = false,
 taptempo_open = false,
 settings_open = false
}

local transport_custom_images = {
 play = nil,
 stop = nil,
 pause = nil,
 record = nil,
 loop = nil,
 rewind = nil,
 forward = nil
}
local transport_was_visible = false

local AUTOMATION_MODES = {
 {name = "No override", command = 40876},
 {name = "Bypass", command = 40908}, 
 {name = "Latch", command = 40881},
 {name = "Latch Preview", command = 42022},
 {name = "Read", command = 40879},
 {name = "Touch", command = 40880},
 {name = "Trim/Read", command = 40878},
 {name = "Write", command = 40882}
}

local show_settings = false
local show_instance_manager = false
local instance_name_input = "" 
local instance_start_empty = true
local current_tab_bar_offset = 0
local window_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_TopMost() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
local settings_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()

local text_sizes = {10, 12, 14, 16, 18}
local fonts = {
 "Arial", "Helvetica", "Verdana", "Tahoma", "Times New Roman",
 "Georgia", "Courier New", "Consolas", "Trebuchet MS", "Impact", "Roboto",
 "Open Sans", "Ubuntu", "Segoe UI", "Noto Sans", "Liberation Sans",
 "DejaVu Sans"
}

local font_styles = {
 {name = "Regular", flags = 0},
 {name = "Bold", flags = 256},
 {name = "Italic", flags = 512},
 {name = "Bold Italic", flags = 768}
}

local function GetFontFlags(style_index)
 if not style_index or style_index < 1 or style_index > 4 then return 0 end
 return font_styles[style_index].flags
end

local cached_system_fonts = nil
local font_search_text = ""

local function LoadCachedFonts()
    local cached = r.GetExtState("TK_Transport", "cached_system_fonts")
    if cached and cached ~= "" then
        local fonts_list = {}
        for font in cached:gmatch("[^|]+") do
            table.insert(fonts_list, font)
        end
        if #fonts_list > 0 then
            cached_system_fonts = fonts_list
            return true
        end
    end
    return false
end

local function SaveCachedFonts(fonts_list)
    local str = table.concat(fonts_list, "|")
    r.SetExtState("TK_Transport", "cached_system_fonts", str, true)
end

local function ScanSystemFonts()
    local fonts_list = {}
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
            table.insert(fonts_list, name)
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
        
        if #fonts_list == 0 then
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
    
    if #fonts_list > 0 then
        table.sort(fonts_list, function(a, b) return a:lower() < b:lower() end)
        cached_system_fonts = fonts_list
        SaveCachedFonts(fonts_list)
        return fonts_list, #fonts_list
    end
    
    return nil, 0
end

local function GetFontList(use_system_fonts)
    if not use_system_fonts then
        return fonts
    end
    
    if cached_system_fonts then
        return cached_system_fonts
    end
    
    LoadCachedFonts()
    if cached_system_fonts then
        return cached_system_fonts
    end
    
    return fonts
end

local function HasCachedSystemFonts()
    if cached_system_fonts then return true end
    return LoadCachedFonts()
end

local function DrawFontComboWithSystemFonts(ctx, label, current_font, use_system, on_font_change, on_system_toggle)
    local font_list = GetFontList(use_system)
    local current_index = 0
    for i, font_name in ipairs(font_list) do
        if font_name == current_font then
            current_index = i - 1
            break
        end
    end
    
    local rv, new_index = r.ImGui_Combo(ctx, label, current_index, table.concat(font_list, '\0') .. '\0')
    local font_changed = false
    local new_font = current_font
    if rv then
        new_font = font_list[new_index + 1]
        font_changed = true
        if on_font_change then on_font_change(new_font) end
    end
    
    r.ImGui_SameLine(ctx)
    local sys_rv, new_use_system = r.ImGui_Checkbox(ctx, "Sys##" .. label, use_system or false)
    if sys_rv then
        if new_use_system and not HasCachedSystemFonts() then
            ScanSystemFonts()
        end
        if on_system_toggle then on_system_toggle(new_use_system) end
    end
    if r.ImGui_IsItemHovered(ctx) then
        local status = ""
        if HasCachedSystemFonts() then
            status = string.format("\n(%d system fonts loaded)", #(cached_system_fonts or {}))
        end
        r.ImGui_SetTooltip(ctx, "Use System Fonts" .. status)
    end
    
    return font_changed, new_font, sys_rv, new_use_system
end

local default_settings = {

 -- Style settings
 window_rounding = 12.0,
 frame_rounding = 6.0,
 popup_rounding = 6.0,
 grab_rounding = 12.0,
 grab_min_size = 8.0,
 button_border_size = 1.0,
 border_size = 1.0,
 current_font = "Arial",
 font_size = 12,
 lock_window_size = false,
 lock_window_position = false,
 window_topmost = true,
 return_keyboard = true, -- after a click here the keyboard goes back to REAPER
 snap_to_reaper_transport = false,
 snap_to_reaper_tcp = false,
 snap_offset_x = 0,
 snap_offset_y = 0,

 font_style = 1,
 use_system_fonts = false,
 transport_font_name = "Arial",
 transport_font_size = 12,
 transport_font_style = 1,
 tempo_font_name = "Arial",
 tempo_font_size = 12,
 tempo_font_style = 1,
 timesig_font_name = "Arial",
 timesig_font_size = 12, 
 timesig_font_style = 1,
 local_time_font_name = "Arial",
 local_time_font_size = 12, 
 local_time_font_style = 1,
 taptempo_font_name = "Arial",
 taptempo_font_size = 12,
 taptempo_font_style = 1,
 env_font_style = 1,
 timesel_font_style = 1,
 cursorpos_font_style = 1,
 battery_font_style = 1,
 master_volume_font_style = 1,
 monitor_volume_font_style = 1,
 window_set_picker_font_style = 1,
 transport_popup_font_style = 1,
 show_timesig_button = false,
 center_transport = true,
 current_preset_name = "",

 -- x offset
 transport_x = 0.41, 
 timesel_x = 0.0, 
 tempo_x = 0.69, 
 timesig_x = 0.75,
 playrate_x = 0.93, 
 env_x = 0.19, 
 -- settings_x removed
 cursorpos_x = 0.25,
 cursorpos_mode = "both", 
 local_time_x = 0.50,
 custom_buttons_x_offset = 0.0,
 -- y offset
 transport_y = 0.15, 
 timesel_y = 0.15, 
 tempo_y = 0.15, 
 timesig_y = 0.02,
 playrate_y = 0.15, 
 env_y = 0.15, 
 -- settings_y removed
 cursorpos_y = 0.15,
 local_time_y = 0.02,
 custom_buttons_y_offset = 0.0,
 
 -- Tab system settings
 show_tabs = false,
 tabs_collapsed = true,
 tabs_expand_window = false,
 tabs_always_expanded = false,
 tabs = { { name = "Main", id = 1 } },
 active_tab = 1,
 tab_bar_height = 22,
 tab_toggle_size = 16,
 tab_bar_color = 0x2A2A2AFF,
 tab_color = 0x3A3A3AFF,
 tab_active_color = 0x4A4A4AFF,
 tab_hover_color = 0x5A5A5AFF,
 tab_text_color = 0xFFFFFFFF,
 tab_text_hover_color = nil,
 tab_text_active_color = nil,
 tab_font_name = "Arial",
 tab_font_size = 13,
 tab_font_style = 1,
 tab_use_system_fonts = false,
 
 -- Edit mode & grid for custom buttons
 edit_mode = false,
 edit_grid_show = true,
 edit_grid_size_px = 16,
 edit_grid_color = 0xFFFFFF22,
 edit_snap_to_grid = true,
 edit_snap_mode = "step", -- "step" = move by grid steps, "magnetic" = snap to nearest grid line
 -- Custom buttons UX
 show_custom_button_tooltip = true,
 custom_buttons_image_scale = 1.0,
 custom_buttons_scale_mode = 0,
 custom_buttons_lock_y_position = false,
 custom_buttons_auto_scale = false,
 custom_buttons_auto_scale_target_width = 40,

 -- Color settings
 background = 0x000000FF,
 window_alpha = 1.0, -- Window transparency (0.0 = fully transparent, 1.0 = fully opaque)
 -- Gradient background settings
 use_gradient_background = false,
 gradient_color_top = 0x1A1A1AFF,
 gradient_color_middle = 0x0D0D0DFF,
 gradient_color_bottom = 0x000000FF,
 
 -- Background image settings
 use_background_image = false,
 background_image_path = "",
 background_image_mode = "fit_both", -- "centered", "repeat", "fit_width", "fit_height", "fit_both"
 background_image_opacity = 1.0,
 background_image_scale = 1.0,
 background_image_keep_bg_color = true,
 
 -- Transparent buttons settings
 use_transparent_buttons = false,
 transparent_button_opacity = 0, -- 0 = fully transparent, 255 = fully opaque
 
 button_normal = 0x333333FF,
 play_active = 0x00FF00FF, 
 record_active = 0xFF0000FF, 
 pause_active = 0xFFFF00FF, 
 loop_active = 0x0088FFFF, 
 text_normal = 0xFFFFFFFF,
 settings_text_color = 0xFFFFFFFF,
 frame_bg = 0x333333FF,
 frame_bg_hovered = 0x444444FF,
 frame_bg_active = 0x555555FF,
 slider_grab = 0x999999FF,
 slider_grab_active = 0xAAAAAAFF,
 check_mark = 0x999999FF,
 button_hovered = 0x444444FF,
 button_active = 0x555555FF,
 border = 0x444444FF,
 transport_normal = 0x333333FF,
 timesel_color = 0x333333FF,
 timesel_border = true,
 show_local_time = true,
 local_time_color = 0xFFFFFFFF,
 timesel_invisible = false,

 show_battery_status = false,
 battery_x = 0.90,
 battery_y = 0.02,
 battery_font_name = "Arial",
 battery_font_size = 14,
 battery_show_icon = true,
 battery_show_percentage = true,
 battery_color_high = 0x00FF00FF,
 battery_color_medium = 0xFFFF00FF,
 battery_color_low = 0xFF0000FF,
 battery_color_charging = 0x00FFFFFF,
 battery_warning_threshold = 20,
 battery_critical_threshold = 10,

 -- Time Signature button colors
 timesig_button_color = 0x333333FF,
 timesig_button_color_hover = 0x444444FF,
 timesig_button_color_active = 0x555555FF,

 -- Envelope (ENV) button colors
 env_button_color = 0x333333FF,
 env_button_color_hover = 0x444444FF,
 env_button_color_active = 0x555555FF,
 env_override_active_color = 0x66CC66FF,

 -- Color Picker settings
 show_color_picker = true,
 color_picker_target = 0,  -- 0=Track, 1=Item, 2=Take, 3=Marker, 4=Region
 marker_color_use_timesel = true, -- true=Use time selection, false=Use edit cursor
 color_picker_x = 0.85,
 color_picker_y = 0.05,
 color_picker_button_size = 20,
 color_picker_spacing = 2,
 color_picker_rounding = 0,
 color_picker_layout = 0,  -- 0=Grid, 1=Horizontal, 2=Vertical
 color_picker_num_colors = 16,  -- 4, 8, 12, or 16
 color_picker_show_background = true,
 color_picker_bg_color = 0x000000AA,
 color_picker_show_border = true,
 color_picker_border_color = 0x888888FF,
 color_picker_use_custom_colors = false,
 color_picker_custom_colors = {
 0xFF0000FF, 0x00FF00FF, 0x0000FFFF, 0xFFFF00FF,
 0xFF00FFFF, 0x00FFFFFF, 0xFF8000FF, 0x8000FFFF,
 0x008000FF, 0x000080FF, 0x800000FF, 0x008080FF,
 0x808000FF, 0x800080FF, 0xC0C0C0FF, 0x808080FF,
 },
 
 -- Visibility settings
 use_graphic_buttons = false,
 graphic_style = 0,  -- 0=Filled, 1=Outlined, 2=Rounded, 3=Sharp, 4=Alien, 5=Retro, 6=Gaming, 7=Neon, 8=Organic, 9=Industrial, 10=Circus, 11=Crystal
 transport_show_button_bg_graphic = false,
 transport_show_button_bg_text = false,
 transport_show_button_bg_custom = false,
 transport_icon_color_graphic = 0xFFFFFFFF,
 transport_icon_color_text = 0xFFFFFFFF,
 transport_icon_color_custom = 0xFFFFFFFF,
 transport_bg_color_graphic = 0x333333FF,
 transport_bg_color_text = 0x333333FF,
 transport_bg_color_custom = 0x333333FF,
 transport_bg_hover_graphic = 0x555555FF,
 transport_bg_hover_text = 0x555555FF,
 transport_bg_hover_custom = 0x555555FF,
 transport_bg_active_graphic = 0x777777FF,
 transport_bg_active_text = 0x777777FF,
 transport_bg_active_custom = 0x777777FF,
 transport_bg_padding_graphic = 4,
 transport_bg_padding_text = 4,
 transport_bg_padding_custom = 4,
 transport_bg_padding_x_graphic = 4,
 transport_bg_padding_x_text = 4,
 transport_bg_padding_x_custom = 4,
 transport_bg_rounding_graphic = 6,
 transport_bg_rounding_text = 6,
 transport_bg_rounding_custom = 6,
 transport_bg_border_graphic = false,
 transport_bg_border_text = false,
 transport_bg_border_custom = false,
 transport_bg_border_color_graphic = 0xFFFFFFFF,
 transport_bg_border_color_text = 0xFFFFFFFF,
 transport_bg_border_color_custom = 0xFFFFFFFF,
 transport_bg_border_size_graphic = 1.0,
 transport_bg_border_size_text = 1.0,
 transport_bg_border_size_custom = 1.0,
 transport_button_order = {"rewind", "play", "stop", "pause", "record", "loop", "forward"},
 show_timesel = true,
 show_transport = true,
 show_cursorpos = true,
 show_tempo = true,
 show_playrate = true,
 show_time_selection = true,
 show_beats_selection = true,
 show_env_button = true,
 show_master_volume = false,
 master_volume_style = 0,
 master_volume_display = 0,
 
 show_monitor_volume = false,
 monitor_volume_style = 0,
 monitor_volume_display = 0,
 
 -- Simple Mixer settings

 -- Custom Transport Button settings
 use_custom_play_image = false,
 custom_play_image_path = "",
 custom_play_image_size = 1.0,
 use_custom_stop_image = false,
 custom_stop_image_path = "",
 custom_stop_image_size = 1.0,
 use_custom_pause_image = false, 
 custom_pause_image_path = "",
 custom_pause_image_size = 1.0,
 use_custom_record_image = false,
 custom_record_image_path = "",
 custom_record_image_size = 1.0,
 use_custom_loop_image = false,
 custom_loop_image_path = "",
 custom_loop_image_size = 1.0,
 use_custom_rewind_image = false,
 custom_rewind_image_path = "",
 custom_rewind_image_size = 1.0,
 use_custom_forward_image = false,
 custom_forward_image_path = "",
 custom_image_size = 1.0,
 graphic_spacing_factor = 0.2,
 locked_button_folder_path = "",
 use_locked_button_folder = false,

 -- TapTempo settings
 show_taptempo = true,
 taptempo_x = 0.80,
 taptempo_y = 0.15,
 tap_button_text = "TAP",
 tap_button_width = 50,
 tap_button_height = 30,
 tap_input_limit = 16,
 set_tempo_on_tap = true,
 show_accuracy_indicator = true,
 high_accuracy_color = 0x00FF00FF,
 medium_accuracy_color = 0xFFFF00FF,
 low_accuracy_color = 0xFF0000FF,
 tempo_presets = {60,80,100,120,140,160,180},
 tempo_button_color = 0x333333FF,
 tempo_button_color_hover = 0x444444FF,
 measure_display_width = 160,
 
 -- Visual Metronome settings
 show_visual_metronome = false,
 visual_metronome_x = 0.85,
 visual_metronome_y = 0.15,
 visual_metronome_size = 40,
 visual_metronome_fade_speed = 8.0,
 visual_metronome_color_offbeat = 0xFF0000FF,
 visual_metronome_color_beat = 0x00FF00FF,
 visual_metronome_color_ring = 0x0080FFFF,
 visual_metronome_color_off = 0x333333FF,
 visual_metronome_show_beat_flash = true,
 visual_metronome_show_position_ring = true,
 visual_metronome_ring_thickness = 3,
 visual_metronome_show_beat_numbers = true,

 -- Playrate slider settings
 playrate_slider_color = 0x4444AAFF,
 playrate_handle_color = 0x6666DDFF,
 playrate_text_color = 0xFFFFFFFF,
 playrate_handle_size = 12,
 playrate_handle_rounding = 6.0,
 playrate_frame_rounding = 4.0,
 playrate_slider_width = 120,

 -- Shuttle Wheel settings
 show_shuttle_wheel = false,
 shuttle_wheel_x = 0.10,
 shuttle_wheel_y = 0.15,
 shuttle_wheel_radius = 30,
 shuttle_wheel_color = 0x444444FF,
 shuttle_wheel_active_color = 0x0088FFFF,
 shuttle_wheel_border_color = 0x666666FF,
 shuttle_wheel_sensitivity = 2.0,
 shuttle_wheel_max_speed = 10.0,

 -- Waveform Scrubber settings
 show_waveform_scrubber = false,
 waveform_scrubber_x = 0.60,
 waveform_scrubber_y = 0.02,
 waveform_scrubber_width = 200,
 waveform_scrubber_height = 40,
 waveform_scrubber_window_size = 10.0, -- seconds
 waveform_scrubber_bg_color = 0x222222FF,
 waveform_scrubber_wave_color = 0x00AA00FF,
 waveform_scrubber_playhead_color = 0xFF0000FF,
 waveform_scrubber_border_color = 0x666666FF,
 waveform_scrubber_grid_color = 0x444444FF,
 waveform_scrubber_show_grid = true,
 waveform_scrubber_show_time_labels = true,
 waveform_scrubber_show_full_project = false,
 waveform_scrubber_handle_size = 8,

 -- Real Waveform settings
 waveform_scrubber_use_real_peaks = false,
 waveform_scrubber_cache_size = 1000, 
 waveform_scrubber_update_interval = 0.05, 
 waveform_scrubber_lod_auto = true, 
 waveform_scrubber_peak_resolution = 512, 

 -- Alarm/Timer settings
 time_alarm_enabled = false,
 time_alarm_type = "time", 
 time_alarm_hour = 12,
 time_alarm_minute = 0,
 time_alarm_duration_minutes = 10,
 time_alarm_flash_color = 0xFF0000FF,
 time_alarm_set_color = 0xFFFF00FF,
 time_alarm_triggered = false,
 time_alarm_start_time = 0,
 time_alarm_popup_enabled = true,
 time_alarm_popup_size = 300,
 time_alarm_popup_text = "? ALARM! ?",
 time_alarm_popup_text_size = 20,
 time_alarm_auto_dismiss = true,
 time_alarm_auto_dismiss_seconds = 10,

 -- Matrix Ticker settings
 show_matrix_ticker = false,
 matrix_ticker_x = 0.70,
 matrix_ticker_y = 0.15,
 matrix_ticker_width = 200,
 matrix_ticker_height = 40,
 matrix_ticker_text1 = "REAPER",
 matrix_ticker_text2 = "RECORDING",
 matrix_ticker_text3 = "STUDIO",
 matrix_ticker_bg_color = 0x003300FF,       
 matrix_ticker_border_color = 0x000000FF,    
 matrix_ticker_text_color = 0x000000FF,      
 matrix_ticker_grid_color = 0x00FF0088,      
 matrix_ticker_switch_interval = 10.0,       
 matrix_ticker_current_index = 1,
 matrix_ticker_last_switch_time = 0,
 matrix_ticker_font_size = 14,
 matrix_ticker_grid_size = 2,              
 matrix_ticker_show_bezel = true,           

 -- Marker & region bar (2.3.0); the other region_bar_* keys use inline defaults
 show_region_bar = false,

 -- Follow TK Theme (2.3.0): off by default
 follow_tk_theme = false,
 region_bar_x = 0.05,
 region_bar_y = 0.60,

 -- Widgets (2.3.0); the other w_* keys use inline defaults
 show_w_record = false,
 w_record_x = 0.02,
 w_record_y = 0.05,
 show_w_countdown = false,
 w_countdown_x = 0.18,
 w_countdown_y = 0.05,
 show_w_track = false,
 w_track_x = 0.34,
 w_track_y = 0.05,
 show_w_project = false,
 w_project_x = 0.50,
 w_project_y = 0.05,
 show_w_musical = false,
 w_musical_x = 0.66,
 w_musical_y = 0.05,
 show_w_undo = false,
 w_undo_x = 0.82,
 w_undo_y = 0.05,
 show_w_cpu = false,
 w_cpu_x = 0.82,
 w_cpu_y = 0.40,
 -- Displays (2.3.0)
 show_d_vu = false,
 d_vu_x = 0.02,
 d_vu_y = 0.40,
 show_d_leds = false,
 d_leds_x = 0.30,
 d_leds_y = 0.40,
 show_d_lcd = false,
 d_lcd_x = 0.55,
 d_lcd_y = 0.40,

 -- Quick FX Zoeker settings
 show_quick_fx = false,
 quick_fx_x = 0.30,
 quick_fx_y = 0.50,
 quick_fx_font_name = "Arial",
 quick_fx_font_size = 12,
 quick_fx_search_width = 200,
 quick_fx_button_width = 40,
 quick_fx_bg_color = 0x222222FF,
 quick_fx_text_color = 0xFFFFFFFF,
 quick_fx_border_color = 0x666666FF,
 quick_fx_show_border = true,
 quick_fx_border_size = 1.0,
 quick_fx_rounding = 4.0,
 quick_fx_result_bg_color = 0x1E1E1EFF,
 quick_fx_result_highlight_color = 0x0078D7FF,
 quick_fx_strip_prefix = true,
 quick_fx_strip_developer = false,
 quick_fx_result_width = nil,  -- nil = auto-calculate
 quick_fx_result_height = nil, -- nil = auto-calculate

 -- Window Set Picker settings
 show_window_set_picker = false,
 window_set_picker_x = 0.50,
 window_set_picker_y = 0.80,
 window_set_picker_button_count = 10,
 window_set_picker_button_width = 40,
 window_set_picker_button_height = 30,
 window_set_picker_spacing = 4,
 window_set_picker_font_size = 12,
 window_set_picker_font_name = "Arial",
 window_set_picker_show_names = false,
 window_set_picker_button_color = 0x444444FF,
 window_set_picker_button_hover_color = 0x666666FF,
 window_set_picker_button_active_color = 0x888888FF,
 window_set_picker_text_color = 0xFFFFFFFF,
 window_set_picker_border_color = 0x888888FF,
 window_set_picker_border_size = 1,
 window_set_picker_rounding = 4,
 window_set_picker_show_border = true,
 window_set_picker_names = {},
 window_set_picker_screenshot_mode = 1,
 window_set_picker_show_screenshot_preview = true,
 window_set_picker_resolution_preset = 3,
 window_set_picker_fullscreen_width = 1920,
 window_set_picker_fullscreen_height = 1080,

 -- Alignment guides
 show_alignment_guides = false,
 alignment_guide_count = 3,
 alignment_guide_1_y = 0.15,
 alignment_guide_2_y = 0.50,
 alignment_guide_3_y = 0.85,
 alignment_guide_color = 0x00FFFF88,
 alignment_guide_thickness = 1,

 -- H-Line widgets (horizontal lines)
 h_lines = {},
 h_line_next_id = 1,

 -- V-Line widgets (vertical lines)
 v_lines = {},
 v_line_next_id = 1,

 -- Z-Order settings (higher = rendered on top)
 z_order_background_buttons = 5,
 z_order_transport = 10,
 z_order_master_volume = 11,
 z_order_monitor_volume = 12,
 z_order_cursorpos = 14,
 z_order_localtime = 15,
 z_order_battery_status = 16,
 z_order_tempo = 17,
 z_order_playrate = 18,
 z_order_timesig = 19,
 z_order_env = 20,
 z_order_timesel = 21,
 z_order_taptempo = 22,
 z_order_visual_metronome = 23,
 z_order_shuttle_wheel = 24,
 z_order_waveform_scrubber = 25,
 z_order_matrix_ticker = 26,
 z_order_quick_fx = 27,
 z_order_color_picker = 28,
 z_order_window_set_picker = 29,
 z_order_h_lines = 30,
 z_order_v_lines = 31,
 z_order_region_bar = 32,
 z_order_w_record = 33,
 z_order_w_countdown = 34,
 z_order_w_track = 35,
 z_order_w_project = 36,
 z_order_w_musical = 37,
 z_order_w_undo = 38,
 z_order_d_vu = 39,
 z_order_d_leds = 40,
 z_order_d_lcd = 41,
 z_order_w_cpu = 42,
 z_order_custom_buttons = 50,

}

local settings = {}
local is_new_empty_instance = false

if r.HasExtState("TK_TRANSPORT", "is_new_instance") then
 is_new_empty_instance = true
 for k, v in pairs(default_settings) do
 settings[k] = v
 end
 
 settings.show_transport = false
 settings.show_timesel = false
 settings.show_cursorpos = false
 settings.show_tempo = false
 settings.show_playrate = false
 settings.show_timesig_button = false
 settings.show_env_button = false
 settings.show_taptempo = false
 settings.show_shuttle_wheel = false
 settings.show_visual_metronome = false
 settings.show_local_time = false
 settings.show_waveform_scrubber = false
 settings.show_matrix_ticker = false
 
 r.DeleteExtState("TK_TRANSPORT", "is_new_instance", true)
else
 for k, v in pairs(default_settings) do
 settings[k] = v
 end
end

local element_rects = {}
local Layout = {
 elems = {
 { name = "transport", showFlag = "show_transport", keyx = "transport_x", keyy = "transport_y", beforeDrag = function() 
 local mode_suffix = ""
 if settings.transport_mode == 0 then mode_suffix = "_text"
 elseif settings.transport_mode == 1 then mode_suffix = "_graphic"
 elseif settings.transport_mode == 2 then mode_suffix = "_custom"
 end
 settings["center_transport" .. mode_suffix] = false
 settings.center_transport = false
 end },
 { name = "master_volume", showFlag = "show_master_volume", keyx = "master_volume_x", keyy = "master_volume_y" },
 { name = "monitor_volume", showFlag = "show_monitor_volume", keyx = "monitor_volume_x", keyy = "monitor_volume_y" },
 { name = "cursorpos", showFlag = "show_cursorpos", keyx = "cursorpos_x", keyy = "cursorpos_y" },
 { name = "localtime", showFlag = "show_local_time", keyx = "local_time_x", keyy = "local_time_y" },
 { name = "battery_status", showFlag = "show_battery_status", keyx = "battery_x", keyy = "battery_y" },
 { name = "region_bar", showFlag = "show_region_bar", keyx = "region_bar_x", keyy = "region_bar_y" },
 { name = "w_record", showFlag = "show_w_record", keyx = "w_record_x", keyy = "w_record_y" },
 { name = "w_countdown", showFlag = "show_w_countdown", keyx = "w_countdown_x", keyy = "w_countdown_y" },
 { name = "w_track", showFlag = "show_w_track", keyx = "w_track_x", keyy = "w_track_y" },
 { name = "w_project", showFlag = "show_w_project", keyx = "w_project_x", keyy = "w_project_y" },
 { name = "w_musical", showFlag = "show_w_musical", keyx = "w_musical_x", keyy = "w_musical_y" },
 { name = "w_undo", showFlag = "show_w_undo", keyx = "w_undo_x", keyy = "w_undo_y" },
 { name = "w_cpu", showFlag = "show_w_cpu", keyx = "w_cpu_x", keyy = "w_cpu_y" },
 { name = "d_vu", showFlag = "show_d_vu", keyx = "d_vu_x", keyy = "d_vu_y" },
 { name = "d_leds", showFlag = "show_d_leds", keyx = "d_leds_x", keyy = "d_leds_y" },
 { name = "d_lcd", showFlag = "show_d_lcd", keyx = "d_lcd_x", keyy = "d_lcd_y" },
 { name = "tempo", showFlag = "show_tempo", keyx = "tempo_x", keyy = "tempo_y" },
 { name = "playrate", showFlag = "show_playrate", keyx = "playrate_x", keyy = "playrate_y" },
 { name = "timesig", showFlag = "show_timesig_button", keyx = "timesig_x", keyy = "timesig_y" },
 { name = "env", showFlag = "show_env_button", keyx = "env_x", keyy = "env_y" },
 { name = "timesel", showFlag = "show_timesel", keyx = "timesel_x", keyy = "timesel_y" },
 { name = "taptempo", showFlag = "show_taptempo", keyx = "taptempo_x", keyy = "taptempo_y" },
 { name = "visual_metronome", showFlag = "show_visual_metronome", keyx = "visual_metronome_x", keyy = "visual_metronome_y" },
 { name = "shuttle_wheel", showFlag = "show_shuttle_wheel", keyx = "shuttle_wheel_x", keyy = "shuttle_wheel_y" },
 { name = "waveform_scrubber", showFlag = "show_waveform_scrubber", keyx = "waveform_scrubber_x", keyy = "waveform_scrubber_y" },
 { name = "matrix_ticker", showFlag = "show_matrix_ticker", keyx = "matrix_ticker_x", keyy = "matrix_ticker_y" },
 { name = "quick_fx", showFlag = "show_quick_fx", keyx = "quick_fx_x", keyy = "quick_fx_y" },
 { name = "color_picker", showFlag = "show_color_picker", keyx = "color_picker_x", keyy = "color_picker_y" },
 { name = "window_set_picker", showFlag = "show_window_set_picker", keyx = "window_set_picker_x", keyy = "window_set_picker_y" },
 }
}

local window_state = {
 last_reaper_transport_x = nil,
 last_reaper_transport_y = nil,
 last_reaper_tcp_x = nil,
 last_reaper_tcp_y = nil,
 last_our_window_height = nil,
 last_base_window_height = nil,
 last_base_window_width = nil,
 startup_resize_done = false,
 force_snap_position = false,
 window_name_suffix = "",
 our_window_hwnd = nil
}

local function GetReaperTransportPosition()
 if not reaper.JS_Window_Find then
  return nil, nil, nil, nil
 end
 
 local main_hwnd = reaper.GetMainHwnd()
 if not main_hwnd then
  return nil, nil, nil, nil
 end
 
 local retval, list = reaper.JS_Window_ListAllChild(main_hwnd)
 if not retval or not list then
  return nil, nil, nil, nil
 end
 
 local script_windows = {}
 for addr in list:gmatch("[^,]+") do
  local hwnd = reaper.JS_Window_HandleFromAddress(tonumber(addr))
  if hwnd then
   -- Current ReaImGui uses "reaper_imgui_context"; older builds used "ImGuiWindow"
   local class = reaper.JS_Window_GetClassName(hwnd) or ""
   if class == "ImGuiWindow" or class:match("^reaper_imgui") then
    local title = reaper.JS_Window_GetTitle(hwnd)
    if title and title:match("^Transport") then
     script_windows[hwnd] = true
    end
   end
  end
 end
 
 local transport_hwnd = nil
 for addr in list:gmatch("[^,]+") do
  local hwnd = reaper.JS_Window_HandleFromAddress(tonumber(addr))
  if hwnd and not script_windows[hwnd] then
   local title = reaper.JS_Window_GetTitle(hwnd)
   if title and title:lower() == "transport" then
    transport_hwnd = hwnd
    break
   end
  end
 end
 
 if not transport_hwnd then
  return nil, nil, nil, nil
 end
 
 local retval2, left, top, right, bottom = reaper.JS_Window_GetRect(transport_hwnd)
 if retval2 then
  local imgui_left, imgui_top = r.ImGui_PointConvertNative(ctx, left, top)
  local imgui_right, imgui_bottom = r.ImGui_PointConvertNative(ctx, right, bottom)
  return imgui_left, imgui_top, imgui_right - imgui_left, imgui_bottom - imgui_top
 end
 
 return nil, nil, nil, nil
end

local function GetReaperTCPPosition()
 if not reaper.JS_Window_Find then
  return nil, nil, nil, nil
 end
 
 local main_hwnd = reaper.GetMainHwnd()
 if not main_hwnd then
  return nil, nil, nil, nil
 end
 
 local retval, list = reaper.JS_Window_ListAllChild(main_hwnd)
 if not retval or not list then
  return nil, nil, nil, nil
 end
 
 local script_windows = {}
 for addr in list:gmatch("[^,]+") do
  local hwnd = reaper.JS_Window_HandleFromAddress(tonumber(addr))
  if hwnd then
   -- Current ReaImGui uses "reaper_imgui_context"; older builds used "ImGuiWindow"
   local class = reaper.JS_Window_GetClassName(hwnd) or ""
   if class == "ImGuiWindow" or class:match("^reaper_imgui") then
    local title = reaper.JS_Window_GetTitle(hwnd)
    if title and title:match("^Transport") then
     script_windows[hwnd] = true
    end
   end
  end
 end
 
 local tcp_hwnd = nil
 for addr in list:gmatch("[^,]+") do
  local hwnd = reaper.JS_Window_HandleFromAddress(tonumber(addr))
  if hwnd and not script_windows[hwnd] then
   local class = reaper.JS_Window_GetClassName(hwnd)
   if class and (class:match("tracklistwnd") or class:match("TCPDisplay")) then
    tcp_hwnd = hwnd
    break
   end
  end
 end
 
 if not tcp_hwnd then
  return nil, nil, nil, nil
 end
 
 local retval2, left, top, right, bottom = reaper.JS_Window_GetRect(tcp_hwnd)
 if retval2 then
  local imgui_left, imgui_top = r.ImGui_PointConvertNative(ctx, left, top)
  local imgui_right, imgui_bottom = r.ImGui_PointConvertNative(ctx, right, bottom)
  return imgui_left, imgui_top, imgui_right - imgui_left, imgui_bottom - imgui_top
 end
 
 return nil, nil, nil, nil
end

function Layout.move_frac(dx, dy, keyx, keyy)
 settings[keyx] = math.max(0, math.min(1, (settings[keyx] or 0) + dx))
 settings[keyy] = math.max(0, math.min(1, (settings[keyy] or 0) + dy))
end

function Layout.move_pixel(dx_px, dy_px, dx_frac, dy_frac, keyx, keyy, max_width, max_height)
 local pixel_keyx = keyx .. "_px"
 local pixel_keyy = keyy .. "_px"
 
 if settings[keyx] == nil then
 settings[keyx] = 0.5
 end
 if settings[keyy] == nil then
 settings[keyy] = 0.5
 end
 
 if settings[pixel_keyx] == nil then
 settings[pixel_keyx] = math.floor(settings[keyx] * max_width)
 end
 if settings[pixel_keyy] == nil then
 settings[pixel_keyy] = math.floor(settings[keyy] * max_height)
 end
 
 settings[pixel_keyx] = math.max(0, math.min(max_width, (settings[pixel_keyx] or 0) + dx_px))
 settings[pixel_keyy] = math.max(-100, math.min(max_height, (settings[pixel_keyy] or 0) + dy_px))
 
 settings[keyx] = settings[pixel_keyx] / math.max(1, max_width)
 settings[keyy] = settings[pixel_keyy] / math.max(1, max_height)
end

-- ---------------------------------------------------------------------------
-- Building blocks for the Settings pages (cards with the label on the left).
-- They read and write exactly the same settings keys, with the same defaults
-- and side effects, as the controls they replace.
-- ---------------------------------------------------------------------------

-- Position card: X and Y as a slider plus a number field each
function SettingsPositionCard(keyx, keyy, main_window_width, main_window_height, id)
 if not SettingsUI.begin_card(ctx, "Position", (id or keyx) .. "_pos") then return end
 SettingsPositionRows(keyx, keyy, main_window_width, main_window_height)
 SettingsUI.end_card(ctx)
end

-- The X and Y rows on their own (for a card that holds more than the position).
-- Keys <keyx>_px / <keyy>_px, with <keyx> / <keyy> kept as fractions of the window.
function SettingsPositionRows(keyx, keyy, main_window_width, main_window_height)
 main_window_width = math.floor(main_window_width or 0)
 main_window_height = math.floor(main_window_height or 0)
 local pixel_keyx, pixel_keyy = keyx .. "_px", keyy .. "_px"
 if settings[keyx] == nil then settings[keyx] = 0.5 end
 if settings[keyy] == nil then settings[keyy] = 0.5 end
 if settings[pixel_keyx] == nil then settings[pixel_keyx] = math.floor(settings[keyx] * main_window_width) end
 if settings[pixel_keyy] == nil then settings[pixel_keyy] = math.floor(settings[keyy] * main_window_height) end
 settings[pixel_keyx] = math.floor(settings[pixel_keyx] or 0)
 settings[pixel_keyy] = math.floor(settings[pixel_keyy] or 0)

 local function axis(label, key, lo, hi)
  local w = SettingsUI.row(ctx, label)
  local input_w = SettingsUI.int_input_width(ctx, "-00000")
  r.ImGui_SetNextItemWidth(ctx, math.max(60, w - input_w - 6))
  local rv
  rv, settings[key] = r.ImGui_SliderInt(ctx, "##" .. key .. "_slider", settings[key], lo, hi, "%d px")
  r.ImGui_SameLine(ctx, 0, 6)
  r.ImGui_SetNextItemWidth(ctx, input_w)
  rv, settings[key] = r.ImGui_InputInt(ctx, "##" .. key .. "Input", settings[key])
  if rv then settings[key] = math.max(lo, math.min(hi, settings[key])) end
 end
 axis("X", pixel_keyx, 0, main_window_width)
 axis("Y", pixel_keyy, -100, main_window_height)

 settings[keyx] = settings[pixel_keyx] / math.max(1, main_window_width)
 settings[keyy] = settings[pixel_keyy] / math.max(1, main_window_height)
 SettingsUI.hint(ctx, "You can also drag it on the transport while Edit mode is on.")
end

-- Font card: font, size and style for one section (keys <prefix>_font_name,
-- <prefix>_font_size, <prefix>_font_style). opts:
--   default_size, max_size (48), default_font (settings.current_font)
--   size_on_change_only: write the size only when the slider moves
--   no_rebuild: do not call RebuildSectionFonts; no_style: no style row
--   extra(ctx): more rows at the end of the card
function SettingsFontCard(prefix, opts)
 opts = opts or {}
 if not SettingsUI.begin_card(ctx, opts.title or "Text", prefix .. "_font") then return end
 local name_key, size_key, style_key = prefix .. "_font_name", prefix .. "_font_size", prefix .. "_font_style"
 local rebuild = opts.no_rebuild and function() end or RebuildSectionFonts

 local w = SettingsUI.row(ctx, "Font", nil, { { name_key, opts.default_font } })
 r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 52))
 DrawFontComboWithSystemFonts(
  ctx, "##" .. prefix .. "Font", settings[name_key] or opts.default_font or settings.current_font, settings.use_system_fonts,
  function(new_value) settings[name_key] = new_value; rebuild() end,
  function(new_value) settings.use_system_fonts = new_value end
 )

 SettingsUI.row(ctx, "Size", nil, { { size_key, opts.default_size or settings.font_size } })
 local rv
 local current_size = settings[size_key] or opts.default_size or settings.font_size
 if opts.size_on_change_only then
  local new_size
  rv, new_size = r.ImGui_SliderInt(ctx, "##" .. prefix .. "Size", current_size, 8, opts.max_size or 48)
  if rv then settings[size_key] = new_size end
 else
  rv, settings[size_key] = r.ImGui_SliderInt(ctx, "##" .. prefix .. "Size", current_size, 8, opts.max_size or 48)
 end
 if rv then rebuild() end

 if opts.no_style then
  if opts.extra then opts.extra(ctx) end
  SettingsUI.end_card(ctx)
  return
 end

 SettingsUI.row(ctx, "Style", nil, { { style_key, 1 } })
 local current_style = settings[style_key] or 1
 local current_style_name = font_styles[current_style] and font_styles[current_style].name or "Regular"
 if r.ImGui_BeginCombo(ctx, "##" .. prefix .. "FontStyle", current_style_name) then
  for i, style in ipairs(font_styles) do
   if r.ImGui_Selectable(ctx, style.name, i == current_style) then
    settings[style_key] = i
    RebuildSectionFonts()
   end
  end
  r.ImGui_EndCombo(ctx)
 end
 if opts.extra then opts.extra(ctx) end
 SettingsUI.end_card(ctx)
end

-- One row of colour swatches: list = { {key, default, caption}, ... }
function SettingsColorRow(label, list, tip)
 local keys = {}
 for _, c in ipairs(list) do keys[#keys + 1] = { c[1], c[2] } end
 SettingsUI.row(ctx, label, tip, keys)
 local flags = r.ImGui_ColorEditFlags_NoInputs()
 for i, c in ipairs(list) do
  if i > 1 then r.ImGui_SameLine(ctx, 0, 14) end
  local rv
  rv, settings[c[1]] = r.ImGui_ColorEdit4(ctx, "##" .. c[1], settings[c[1]] or c[2], flags)
  if c[3] then SettingsUI.after(ctx, c[3], 5) end
 end
end

-- Checkbox with its label on the left. value is passed in so each caller keeps
-- its own default (some settings default to on: `~= false`, others to off)
function SettingsCheckRow(label, key, value, tip, inline_default)
 SettingsUI.row(ctx, label, tip, { { key, inline_default } })
 local rv
 rv, settings[key] = r.ImGui_Checkbox(ctx, "##" .. key, value)
 return rv
end

-- Border rows: <prefix>_show_border, _border_color (white), _border_size (1.0)
function SettingsBorderRows(prefix)
 local show_key, color_key, size_key = prefix .. "_show_border", prefix .. "_border_color", prefix .. "_border_size"
 if settings[show_key] == nil then settings[show_key] = false end
 SettingsCheckRow("Border", show_key, settings[show_key], nil, false)
 if settings[show_key] then
  SettingsUI.after(ctx, "Colour", 14)
  r.ImGui_SameLine(ctx, 0, 6)
  local rv
  rv, settings[color_key] = r.ImGui_ColorEdit4(ctx, "##BorderColor" .. prefix, settings[color_key] or 0xFFFFFFFF, r.ImGui_ColorEditFlags_NoInputs())
  SettingsUI.row(ctx, "Border size", nil, { { size_key, 1.0 }, { color_key, 0xFFFFFFFF } })
  rv, settings[size_key] = r.ImGui_SliderDouble(ctx, "##BorderSize" .. prefix, settings[size_key] or 1.0, 0.5, 5.0, "%.1f")
 end
end

-- The "Show on the transport" switch at the top of a component page
function SettingsShowSwitch(key, value)
 local rv
 rv, settings[key] = r.ImGui_Checkbox(ctx, "Show on the transport##show_" .. key, value)
 r.ImGui_Dummy(ctx, 0, 2)
 return rv
end

-- Fonts page: every element's font, size and style in one table, with the
-- same keys, limits and defaults as the font cards on the element pages.
-- Rows write only when changed.
local SETTINGS_FONT_ELEMENTS = {
 { "transport", "Transport (text mode)" },
 { "local_time", "Time display" },
 { "cursorpos", "Cursor position" },
 { "timesel", "Time selection" },
 { "tempo", "Tempo" },
 { "timesig", "Time signature" },
 { "taptempo", "Tap tempo" },
 { "env", "Envelope" },
 { "battery", "Battery", size = 14 },
 { "region_bar", "Marker & region bar", size = 13 },
 { "w_record", "Recording widget", size = 13 },
 { "w_countdown", "Countdown widget", size = 13 },
 { "w_track", "Track widget", size = 13 },
 { "w_project", "Project & audio widget", size = 13 },
 { "w_musical", "Musical position widget", size = 13 },
 { "w_undo", "Undo widget", size = 13 },
 { "w_cpu", "CPU widget", size = 13 },
 { "master_volume", "Master volume", max = 72 },
 { "monitor_volume", "Monitor volume", max = 72 },
 { "window_set_picker", "Window sets", font = "Arial", size = 12, max = 24 },
 { "quick_fx", "Quick FX", font = "Arial", size = 12, max = 24, no_style = true },
}

function ShowFontsSettings(ctx, main_window_width, main_window_height)
 SettingsUI.page_title(ctx, "Fonts", "Every element in one place")
 local fonts = GetFontList(settings.use_system_fonts)
 local font_items = table.concat(fonts, "\0") .. "\0"
 local style_names = {}
 for i, st in ipairs(font_styles) do style_names[i] = st.name end
 local style_items = table.concat(style_names, "\0") .. "\0"
 SettingsUI.fonts_all = SettingsUI.fonts_all or { font = 0, size = settings.font_size or 12 }
 local all = SettingsUI.fonts_all

 if SettingsUI.begin_card(ctx, "Set for every element", "fonts_all") then
  local w = SettingsUI.row(ctx, "Font")
  r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 70))
  local rv
  rv, all.font = r.ImGui_Combo(ctx, "##fonts_all_font", all.font, font_items)
  r.ImGui_SameLine(ctx, 0, 6)
  if r.ImGui_Button(ctx, "Apply##fonts_all_font_apply", 64, 0) then
   local chosen = fonts[all.font + 1]
   if chosen then
    for _, e in ipairs(SETTINGS_FONT_ELEMENTS) do settings[e[1] .. "_font_name"] = chosen end
    RebuildSectionFonts()
    MarkTransportPresetChanged()
   end
  end
  w = SettingsUI.row(ctx, "Size")
  r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 70))
  rv, all.size = r.ImGui_SliderInt(ctx, "##fonts_all_size", all.size, 8, 48)
  r.ImGui_SameLine(ctx, 0, 6)
  if r.ImGui_Button(ctx, "Apply##fonts_all_size_apply", 64, 0) then
   for _, e in ipairs(SETTINGS_FONT_ELEMENTS) do
    settings[e[1] .. "_font_size"] = math.min(all.size, e.max or 48)
   end
   RebuildSectionFonts()
   MarkTransportPresetChanged()
  end
  SettingsUI.hint(ctx, "Sets the font or size of every element below at once. Use Resave to keep it in the preset.")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Elements", "fonts_elements") then
  local flags = r.ImGui_TableFlags_SizingStretchProp() | r.ImGui_TableFlags_RowBg()
  if r.ImGui_BeginTable(ctx, "##fonts_table", 4, flags) then
   r.ImGui_TableSetupColumn(ctx, "Element", 0, 1.1)
   r.ImGui_TableSetupColumn(ctx, "Font", 0, 1.6)
   r.ImGui_TableSetupColumn(ctx, "Size", 0, 1.0)
   r.ImGui_TableSetupColumn(ctx, "Style", 0, 1.0)
   r.ImGui_TableNextRow(ctx)
   for i, head in ipairs({ "Element", "Font", "Size", "Style" }) do
    r.ImGui_TableSetColumnIndex(ctx, i - 1)
    SettingsUI.text(ctx, "soft", head)
   end
   for _, e in ipairs(SETTINGS_FONT_ELEMENTS) do
    local prefix = e[1]
    local name_key, size_key, style_key = prefix .. "_font_name", prefix .. "_font_size", prefix .. "_font_style"
    r.ImGui_PushID(ctx, prefix)
    r.ImGui_TableNextRow(ctx)

    r.ImGui_TableSetColumnIndex(ctx, 0)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, e[2])

    r.ImGui_TableSetColumnIndex(ctx, 1)
    r.ImGui_SetNextItemWidth(ctx, -1)
    local current_font = settings[name_key] or e.font or settings.current_font or "Arial"
    local changed
    if r.ImGui_BeginCombo(ctx, "##font", current_font, r.ImGui_ComboFlags_HeightLarge()) then
     for fi, f in ipairs(fonts) do
      if r.ImGui_Selectable(ctx, f .. "##f" .. fi, f == current_font) then
       settings[name_key] = f
       RebuildSectionFonts()
      end
     end
     r.ImGui_EndCombo(ctx)
    end

    r.ImGui_TableSetColumnIndex(ctx, 2)
    r.ImGui_SetNextItemWidth(ctx, -1)
    local size
    changed, size = r.ImGui_SliderInt(ctx, "##size", settings[size_key] or e.size or settings.font_size, 8, e.max or 48)
    if changed then
     settings[size_key] = size
     RebuildSectionFonts()
    end

    r.ImGui_TableSetColumnIndex(ctx, 3)
    if e.no_style then
     r.ImGui_TextDisabled(ctx, "-")
    else
     r.ImGui_SetNextItemWidth(ctx, -1)
     local style_idx
     changed, style_idx = r.ImGui_Combo(ctx, "##style", (settings[style_key] or 1) - 1, style_items)
     if changed then
      settings[style_key] = style_idx + 1
      RebuildSectionFonts()
     end
    end
    r.ImGui_PopID(ctx)
   end
   r.ImGui_EndTable(ctx)
  end
  SettingsUI.hint(ctx, "System fonts: switch them on in the font card of any element page.")
  SettingsUI.end_card(ctx)
 end
end

-- Master Volume and Monitor Volume pages are the same apart from the prefix
-- ("master_volume" / "monitor_volume"); keys as before the redesign
function SettingsVolumePage(prefix, main_window_width, main_window_height)
 local rv
 local show_key = "show_" .. prefix
 SettingsShowSwitch(show_key, settings[show_key] ~= false)
 if not settings[show_key] then return end

 SettingsPositionCard(prefix .. '_x', prefix .. '_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Slider", prefix .. "_slider") then
  SettingsUI.row(ctx, "Style", nil, { { prefix .. "_style", 0 } })
  rv, settings[prefix .. "_style"] = r.ImGui_Combo(ctx, "##" .. prefix .. "Style", settings[prefix .. "_style"] or 0, "Slider\0Fader\0")
  SettingsUI.row(ctx, "Display", nil, { { prefix .. "_display", 0 } })
  rv, settings[prefix .. "_display"] = r.ImGui_Combo(ctx, "##" .. prefix .. "Display", settings[prefix .. "_display"] or 0, "dB\0Percentage\0")
  SettingsUI.row(ctx, "Width", nil, { { prefix .. "_width", 150 } })
  local width
  rv, width = r.ImGui_SliderInt(ctx, "##" .. prefix .. "Width", settings[prefix .. "_width"] or 150, 50, 400)
  if rv then settings[prefix .. "_width"] = width end
  SettingsUI.row(ctx, "Height", nil, { { prefix .. "_height", 20 } })
  local height
  rv, height = r.ImGui_SliderInt(ctx, "##" .. prefix .. "Height", settings[prefix .. "_height"] or 20, 8, 100)
  if rv then settings[prefix .. "_height"] = height end
  SettingsUI.row(ctx, "Rounding", nil, { { prefix .. "_rounding", 0.0 } })
  rv, settings[prefix .. "_rounding"] = r.ImGui_SliderDouble(ctx, "##" .. prefix .. "Rounding", settings[prefix .. "_rounding"] or 0.0, 0.0, 12.0, "%.1f")
  SettingsBorderRows(prefix)
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard(prefix, {
  title = "Label",
  max_size = 72,
  size_on_change_only = true,
  extra = function()
   SettingsCheckRow("Show label", "show_" .. prefix .. "_label", settings["show_" .. prefix .. "_label"] ~= false)
  end,
 })

 if SettingsUI.begin_card(ctx, "Colours", prefix .. "_colours") then
  SettingsColorRow("Background", { { prefix .. "_slider_bg", 0x333333FF } }, "Slider and fader background")
  SettingsColorRow("Slider active", { { prefix .. "_slider_active", 0x555555FF } })
  SettingsColorRow("Handle", {
   { prefix .. "_grab", 0xFFFFFFFF, "Normal / fader fill" },
   { prefix .. "_grab_active", 0xAAAAAAFF, "Hover" },
  })
  SettingsColorRow("Text", { { prefix .. "_text_color", 0xFFFFFFFF } })
  SettingsUI.end_card(ctx)
 end
end

local function ScalePosX(px, main_window_width, settings)
 if not px then return nil end
 local ref_w = settings and settings.custom_buttons_ref_width or 0
 local scale_with_w = settings and settings.custom_buttons_scale_with_width
 if scale_with_w and ref_w and ref_w > 0 then
 return (px or 0) * (main_window_width / ref_w)
 end
 return px
end

local function ScalePosY(px, main_window_height, settings)
 if not px then return nil end
 local ref_h = settings and settings.custom_buttons_ref_height or 0
 local scale_with_h = settings and settings.custom_buttons_scale_with_height
 if scale_with_h and ref_h and ref_h > 0 then
 return (px or 0) * (main_window_height / ref_h)
 end
 return px
end

local overlay_drag_active = nil
local overlay_drag_last_x, overlay_drag_last_y = nil, nil
local overlay_drag_moved = false 
local function StoreElementRect(name)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 element_rects[name] = {min_x=min_x, min_y=min_y, max_x=max_x, max_y=max_y}
end
local function StoreElementRectUnion(name, min_x, min_y, max_x, max_y)
 element_rects[name] = {min_x=min_x, min_y=min_y, max_x=max_x, max_y=max_y}
end

local settings_active_tab = 0
local settings_active_top_tab = 1

local layout_selected_component = "transport_buttons" 
local selected_transport_component = "base_style"

local selected_button_component = "button_1" 
local editing_group_name = nil 
local group_name_input = "" 
local show_button_import_inline = false 

local transport_components = {
 { id = "transport_buttons", name = "Transport", visibility_key = "show_transport" },
 { id = "color_picker", name = "Color Picker", visibility_key = "show_color_picker" },
 { id = "master_volume", name = "Master Volume", visibility_key = "show_master_volume" },
 { id = "monitor_volume", name = "Monitor Volume", visibility_key = "show_monitor_volume" },
 { id = "envelope", name = "Envelope", visibility_key = "show_env_button" },
 { id = "tempo_bpm", name = "Tempo (BPM)", visibility_key = "show_tempo" },
 { id = "time_signature", name = "Time Signature", visibility_key = "show_timesig_button" },
 { id = "time_selection", name = "Time Selection", visibility_key = "show_timesel" },
 { id = "time_display", name = "Time Display", visibility_key = "show_local_time" },
 { id = "region_bar", name = "Marker & Region Bar", visibility_key = "show_region_bar" },
 { id = "w_record", name = "Recording", visibility_key = "show_w_record" },
 { id = "w_countdown", name = "Countdown", visibility_key = "show_w_countdown" },
 { id = "w_track", name = "Track", visibility_key = "show_w_track" },
 { id = "w_project", name = "Project & Audio", visibility_key = "show_w_project" },
 { id = "w_musical", name = "Musical Position", visibility_key = "show_w_musical" },
 { id = "w_undo", name = "Undo", visibility_key = "show_w_undo" },
 { id = "w_cpu", name = "CPU", visibility_key = "show_w_cpu" },
 { id = "d_vu", name = "VU meter", visibility_key = "show_d_vu" },
 { id = "d_leds", name = "LED strip", visibility_key = "show_d_leds" },
 { id = "d_lcd", name = "LCD", visibility_key = "show_d_lcd" },
 { id = "battery_status", name = "Battery Status", visibility_key = "show_battery_status" },
 { id = "cursor_position", name = "Cursor Position", visibility_key = "show_cursorpos" },
 { id = "wave_scrubber", name = "Wave Scrubber", visibility_key = "show_waveform_scrubber" },
 { id = "shuttle_wheel", name = "Shuttle Wheel", visibility_key = "show_shuttle_wheel" },
 { id = "visual_metronome", name = "Visual Metronome", visibility_key = "show_visual_metronome" },
 { id = "taptempo", name = "TapTempo", visibility_key = "show_taptempo" },
 { id = "playrate", name = "Playrate", visibility_key = "show_playrate" },
 { id = "matrix_ticker", name = "Matrix Ticker", visibility_key = "show_matrix_ticker" },
 { id = "quick_fx", name = "Quick FX", visibility_key = "show_quick_fx" },
 { id = "window_set_picker", name = "Window Set Picker", visibility_key = "show_window_set_picker" },
 { id = "h_line", name = "H-Line (Horizontal)" },
 { id = "v_line", name = "V-Line (Vertical)" }
}

-- Page list of the Settings window, grouped. Only labels and grouping live
-- here: the ids are the same as before, so every page and setting stays put.
-- A component that is not placed in a group still shows, under "Other".
local SETTINGS_NAV_LAYOUT = {
 { head = "GENERAL", items = {
  { id = "base_style", label = "Base style", keywords = "look window rounding border popup font colour color background tk theme follow palette accent" },
  { id = "scaling", label = "Window", keywords = "scaling size zoom dpi scale lock always on top snap reference" },
  { id = "fonts", label = "Fonts", keywords = "font size style text typeface all elements" },
 }},
 { head = "EDITING", items = {
  { id = "alignment_guides", label = "Alignment guides", keywords = "snap grid align edit" },
  { id = "z_order", label = "Z-order (layers)", keywords = "layer order front behind" },
 }},
 { head = "PLAYBACK", ids = { "transport_buttons", "tempo_bpm", "time_signature", "taptempo", "playrate", "visual_metronome", "shuttle_wheel", "wave_scrubber" } },
 { head = "TIME AND POSITION", ids = { "time_display", "cursor_position", "time_selection", "region_bar" } },
 { head = "WIDGETS", ids = { "w_record", "w_countdown", "w_track", "w_project", "w_musical", "w_undo", "w_cpu" } },
 { head = "DISPLAYS", ids = { "d_vu", "d_leds", "d_lcd" } },
 { head = "MIXING", ids = { "master_volume", "monitor_volume", "envelope", "quick_fx" } },
 { head = "TOOLS", ids = { "color_picker", "window_set_picker", "matrix_ticker", "battery_status" } },
 { head = "DECORATION", ids = { "h_line", "v_line" } },
}
local SETTINGS_NAV_KEYWORDS = {
 transport_buttons = "play stop record pause loop rewind buttons images",
 tempo_bpm = "bpm speed",
 time_signature = "meter beats",
 taptempo = "tap bpm",
 playrate = "rate speed",
 visual_metronome = "click beat flash",
 shuttle_wheel = "jog scrub",
 wave_scrubber = "waveform scrub",
 time_display = "clock local time seconds",
 cursor_position = "edit cursor position time",
 time_selection = "selection start end length",
 master_volume = "master level fader",
 monitor_volume = "monitor output level",
 envelope = "automation override env",
 quick_fx = "plugins fx",
 color_picker = "colour color tracks items",
 window_set_picker = "screensets window sets layouts",
 matrix_ticker = "text ticker led",
 battery_status = "battery power laptop",
 region_bar = "markers regions song setlist live jump next previous queue",
 w_record = "widget record armed disk space metronome click take time",
 w_countdown = "widget countdown time left remaining end selection region marker warn",
 w_track = "widget selected track name mute solo arm meter volume fx",
 w_project = "widget project name unsaved sample rate buffer latency device length",
 w_musical = "widget bars beats position tempo signature beat lights",
 w_undo = "widget undo redo history last action",
 w_cpu = "widget cpu load processor performance meter realtime xrun dropout",
 d_vu = "display vu meter needle level master track peak lamp analog",
 d_leds = "display led strip lamps beat metronome transport play record loop level meter",
 d_lcd = "display lcd led screen glass time bars beats tempo signature region track text digits",
 h_line = "horizontal line separator",
 v_line = "vertical line separator",
}
local settings_nav_cache

function SettingsNavGroups()
 if settings_nav_cache then return settings_nav_cache end
 local by_id, placed = {}, {}
 for _, comp in ipairs(transport_components) do by_id[comp.id] = comp end
 local groups = {}
 for _, g in ipairs(SETTINGS_NAV_LAYOUT) do
  local items = {}
  if g.items then
   for _, it in ipairs(g.items) do items[#items + 1] = it end
  else
   for _, id in ipairs(g.ids) do
    local comp = by_id[id]
    if comp then
     items[#items + 1] = { id = id, label = comp.name, vis_key = comp.visibility_key, keywords = SETTINGS_NAV_KEYWORDS[id] }
     placed[id] = true
    end
   end
  end
  groups[#groups + 1] = { head = g.head, items = items }
 end
 local other = {}
 for _, comp in ipairs(transport_components) do
  if not placed[comp.id] then
   other[#other + 1] = { id = comp.id, label = comp.name, vis_key = comp.visibility_key }
  end
 end
 if #other > 0 then groups[#groups + 1] = { head = "OTHER", items = other } end
 settings_nav_cache = groups
 return groups
end

function ShowComponentSettings(ctx, main_window_width, main_window_height)
 local component_id = selected_transport_component
 
 local component = nil
 for _, comp in ipairs(transport_components) do
 if comp.id == component_id then
 component = comp
 break
 end
 end
 
 if not component then
 r.ImGui_TextDisabled(ctx, "No component selected")
 return
 end
 
 SettingsUI.page_title(ctx, component.name)

 local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
 if r.ImGui_BeginChild(ctx, "ComponentSettingsScroll", avail_w, avail_h, r.ImGui_ChildFlags_None()) then
 if component_id == "transport_buttons" then
 ShowTransportButtonSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "color_picker" then
 ShowColorPickerSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "master_volume" then
 ShowMasterVolumeSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "monitor_volume" then
 ShowMonitorVolumeSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "envelope" then
 ShowEnvelopeSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "tempo_bpm" then
 ShowTempoBPMSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "time_signature" then
 ShowTimeSignatureSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "time_selection" then
 ShowTimeSelectionSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "time_display" then
 ShowTimeDisplaySettings(ctx, main_window_width, main_window_height)
 elseif component_id == "battery_status" then
 ShowBatteryStatusSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "region_bar" then
 ShowRegionBarSettings(ctx, main_window_width, main_window_height)
 elseif type(component_id) == "string" and component_id:sub(1, 2) == "w_" then
 ShowTKWidgetSettings(component_id, ctx, main_window_width, main_window_height)
 elseif type(component_id) == "string" and component_id:sub(1, 2) == "d_" then
 ShowTKDisplaySettings(component_id, ctx, main_window_width, main_window_height)
 elseif component_id == "cursor_position" then
 ShowCursorPositionSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "wave_scrubber" then
 ShowWaveScrubberSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "shuttle_wheel" then
 ShowShuttleWheelSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "visual_metronome" then
 ShowVisualMetronomeSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "taptempo" then
 ShowTapTempoSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "playrate" then
 ShowPlayrateSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "matrix_ticker" then
 ShowMatrixTickerSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "quick_fx" then
 ShowQuickFXSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "window_set_picker" then
 ShowWindowSetPickerSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "h_line" then
 ShowHLineSettings(ctx, main_window_width, main_window_height)
 elseif component_id == "v_line" then
 ShowVLineSettings(ctx, main_window_width, main_window_height)
 else
 r.ImGui_TextDisabled(ctx, "Settings for this component are not yet implemented")
 end
 SettingsUI.apply_flash_scroll(ctx)
 r.ImGui_EndChild(ctx)
 end
end

function ShowTransportButtonSettings(ctx, main_window_width, main_window_height)
 local rv

 local function GetModeKey(base_key)
  local mode_suffix = ""
  if settings.transport_mode == 0 then
   mode_suffix = "_text"
  elseif settings.transport_mode == 1 then
   mode_suffix = "_graphic"
  elseif settings.transport_mode == 2 then
   mode_suffix = "_custom"
  end
  return base_key .. mode_suffix
 end

 local function GetModeSetting(base_key, default_value)
  local value = settings[GetModeKey(base_key)]
  if value == nil then
   return default_value
  end
  return value
 end

 local function SetModeSetting(base_key, value)
  settings[GetModeKey(base_key)] = value
  MarkTransportPresetChanged()
 end

 -- Colour swatches stored per mode; written only when changed, as before
 local color_flags = r.ImGui_ColorEditFlags_NoInputs()
 local function ModeColorRow(label, list)
  local keys = {}
  for _, c in ipairs(list) do keys[#keys + 1] = { GetModeKey(c[1]), c[2] } end
  SettingsUI.row(ctx, label, nil, keys)
  for i, c in ipairs(list) do
   if i > 1 then r.ImGui_SameLine(ctx, 0, 14) end
   local value = GetModeSetting(c[1], c[2])
   local changed
   changed, value = r.ImGui_ColorEdit4(ctx, "##" .. c[1], value, color_flags)
   if changed then SetModeSetting(c[1], value) end
   if c[3] then SettingsUI.after(ctx, c[3], 5) end
  end
 end
 local function ModeCheckRow(label, base_key, default_value)
  SettingsUI.row(ctx, label, nil, { { GetModeKey(base_key), default_value } })
  local value = GetModeSetting(base_key, default_value)
  local changed
  changed, value = r.ImGui_Checkbox(ctx, "##" .. base_key, value)
  if changed then SetModeSetting(base_key, value) end
  return value
 end

 SettingsShowSwitch("show_transport", settings.show_transport ~= false)

 if not settings.transport_mode then
  settings.transport_mode = settings.use_graphic_buttons and 1 or 0
 end

 if SettingsUI.begin_card(ctx, "Mode", "tr_mode") then
  SettingsUI.row(ctx, "Buttons")
  local picked = SettingsUI.segmented(ctx, "tr_mode", { "Text", "Graphic", "Custom" }, settings.transport_mode + 1)
  if picked == 1 then
   settings.transport_mode = 0
   settings.use_graphic_buttons = false
   UpdateCustomImages()
   SaveSettings()
  elseif picked == 2 then
   settings.transport_mode = 1
   settings.use_graphic_buttons = true
   UpdateCustomImages()
   SaveSettings()
  elseif picked == 3 then
   settings.transport_mode = 2
   settings.use_graphic_buttons = true
   UpdateCustomImages()
   SaveSettings()
  end
  if settings.transport_mode == 1 then
   SettingsUI.row(ctx, "Graphic style")
   local style_names = "Filled\0Outlined\0Rounded\0Sharp\0Alien\0Retro\0Gaming\0Neon\0Organic\0Industrial\0Circus\0Crystal\0Console (image)\0Tape deck (image)\0Sticker (image)\0"
   local rv_style, new_style = r.ImGui_Combo(ctx, "##GraphicStyle", settings.graphic_style or 0, style_names)
   if rv_style then
    settings.graphic_style = new_style
    SaveSettings()
   end
   if (tonumber(settings.graphic_style) or 0) >= 12 then
    SettingsUI.hint(ctx, "Image sets are pictures: they keep their own colours and show pressed and lit keys by themselves. They look best with the button background off.")
   end
  end
  SettingsUI.hint(ctx, "Cards marked with a mode keep their own settings for each mode.")
  SettingsUI.saved_note(ctx)
  SettingsUI.end_card(ctx)
 end

 if not settings.show_transport then return end

 -- cards whose settings are kept per mode say which mode they edit
 local mode_tag = " (" .. (({ [0] = "Text", [1] = "Graphic", [2] = "Custom" })[settings.transport_mode] or "Text") .. " mode)"

 if SettingsUI.begin_card(ctx, "Position" .. mode_tag, "tr_position") then
  local current_center = ModeCheckRow("Auto centre", "center_transport", true)
  if not current_center then
   local mode_suffix = ""
   if settings.transport_mode == 0 then mode_suffix = "_text"
   elseif settings.transport_mode == 1 then mode_suffix = "_graphic"
   elseif settings.transport_mode == 2 then mode_suffix = "_custom"
   end
   SettingsPositionRows("transport_x" .. mode_suffix, "transport_y" .. mode_suffix, main_window_width, main_window_height)
  end
  SettingsUI.end_card(ctx)
 end

 if settings.transport_mode ~= 1 and settings.transport_mode ~= 2 then
  SettingsFontCard("transport", { default_size = settings.font_size })
 end

 if SettingsUI.begin_card(ctx, "Size" .. mode_tag, "tr_size") then
  SettingsUI.row(ctx, "Button size", nil, { { GetModeKey("transport_button_size"), 1.0 } })
  local current_size = GetModeSetting("transport_button_size", 1.0)
  rv, current_size = r.ImGui_SliderDouble(ctx, "##ButtonSize", current_size, 0.5, 6.0, "%.2f")
  if rv then SetModeSetting("transport_button_size", current_size) end
  SettingsUI.row(ctx, "Spacing", nil, { { GetModeKey("transport_spacing"), 1.0 } })
  local current_spacing = GetModeSetting("transport_spacing", 1.0)
  rv, current_spacing = r.ImGui_SliderDouble(ctx, "##Spacing", current_spacing, 0.0, 3.0, "%.2f")
  if rv then SetModeSetting("transport_spacing", current_spacing) end
  if settings.use_graphic_buttons then
   -- on by default: graphic buttons always shrank to the window height
   ModeCheckRow("Fit window height", "transport_fit_height", true)
   SettingsUI.hint(ctx, "On: the buttons shrink when the window is lower than they are. Off: they keep their size.")
  end
  SettingsUI.end_card(ctx)
 end

 if settings.transport_mode ~= 2 then
  if SettingsUI.begin_card(ctx, "Colours" .. mode_tag, "tr_colours") then
   ModeColorRow("Buttons", {
    { "transport_button_normal", 0x333333FF, "Normal" },
    { "transport_button_hover", 0x555555FF, "Hover" },
    { "transport_button_active", 0x777777FF, "Active" },
   })
   ModeColorRow("Active state", {
    { "play_active", 0x00FF00FF, "Play" },
    { "record_active", 0xFF0000FF, "Record" },
    { "pause_active", 0xFFFF00FF, "Pause" },
    { "loop_active", 0x00FFFFFF, "Loop" },
   })
   SettingsUI.end_card(ctx)
  end

  if SettingsUI.begin_card(ctx, "Button background" .. mode_tag, "tr_bg") then
   local current_show_bg = ModeCheckRow("Background", "transport_show_button_bg", false)
   if current_show_bg then
    ModeColorRow("Background", {
     { "transport_bg_color", 0x333333FF, "Normal" },
     { "transport_bg_hover", 0x555555FF, "Hover" },
     { "transport_bg_active", 0x777777FF, "Active" },
    })
    ModeColorRow("Icon colour", { { "transport_icon_color", 0xFFFFFFFF } })

    SettingsUI.row(ctx, "Padding", nil, { { GetModeKey("transport_bg_padding"), 4 } })
    local bg_padding = GetModeSetting("transport_bg_padding", 4)
    rv, bg_padding = r.ImGui_SliderInt(ctx, "##BgPadding", bg_padding, 0, 20)
    if rv then SetModeSetting("transport_bg_padding", bg_padding) end
    SettingsUI.row(ctx, "Extra width", nil, { { GetModeKey("transport_bg_padding_x"), 4 } })
    local bg_padding_x = GetModeSetting("transport_bg_padding_x", 4)
    rv, bg_padding_x = r.ImGui_SliderInt(ctx, "##BgPaddingX", bg_padding_x, 0, 30)
    if rv then SetModeSetting("transport_bg_padding_x", bg_padding_x) end
    SettingsUI.row(ctx, "Rounding", nil, { { GetModeKey("transport_bg_rounding"), 6 } })
    local bg_rounding = GetModeSetting("transport_bg_rounding", 6)
    rv, bg_rounding = r.ImGui_SliderInt(ctx, "##BgRounding", bg_rounding, 0, 30)
    if rv then SetModeSetting("transport_bg_rounding", bg_rounding) end

    local bg_show_border = ModeCheckRow("Border", "transport_bg_border", false)
    if bg_show_border then
     SettingsUI.after(ctx, "Colour", 14)
     r.ImGui_SameLine(ctx, 0, 6)
     local bg_border_color = GetModeSetting("transport_bg_border_color", 0xFFFFFFFF)
     rv, bg_border_color = r.ImGui_ColorEdit4(ctx, "##BgBorderColor", bg_border_color, color_flags)
     if rv then SetModeSetting("transport_bg_border_color", bg_border_color) end
     SettingsUI.row(ctx, "Border size", nil, { { GetModeKey("transport_bg_border_size"), 1.0 } })
     local bg_border_size = GetModeSetting("transport_bg_border_size", 1.0)
     rv, bg_border_size = r.ImGui_SliderDouble(ctx, "##BgBorderSize", bg_border_size, 0.5, 5.0, "%.1f")
     if rv then SetModeSetting("transport_bg_border_size", bg_border_size) end
    end
   end
   SettingsUI.end_card(ctx)
  end
 end

 if settings.transport_mode ~= 1 then
  if SettingsUI.begin_card(ctx, "Shape" .. mode_tag, "tr_shape") then
   SettingsUI.row(ctx, "Rounding", nil, { { GetModeKey("transport_button_rounding"), 0 } })
   local current_rounding = GetModeSetting("transport_button_rounding", 0)
   rv, current_rounding = r.ImGui_SliderDouble(ctx, "##TransportRounding", current_rounding, 0, 20, "%.0f px")
   if rv then SetModeSetting("transport_button_rounding", current_rounding) end

   local current_show_border = ModeCheckRow("Border", "transport_show_border", false)
   if current_show_border then
    SettingsUI.after(ctx, "Colour", 14)
    r.ImGui_SameLine(ctx, 0, 6)
    local current_border_color = GetModeSetting("transport_border_color", 0xFFFFFFFF)
    rv, current_border_color = r.ImGui_ColorEdit4(ctx, "##BorderColorTransport", current_border_color, color_flags)
    if rv then SetModeSetting("transport_border_color", current_border_color) end
    SettingsUI.row(ctx, "Border size", nil, { { GetModeKey("transport_border_size"), 1.0 } })
    local current_border_size = GetModeSetting("transport_border_size", 1.0)
    rv, current_border_size = r.ImGui_SliderDouble(ctx, "##BorderSizeTransport", current_border_size, 0.5, 5.0, "%.1f")
    if rv then SetModeSetting("transport_border_size", current_border_size) end
   end
   SettingsUI.end_card(ctx)
  end
 end

 if SettingsUI.begin_card(ctx, "Button order", "tr_order") then
  local current_order = settings.transport_button_order or DEFAULT_BUTTON_ORDER
  for i, btn_name in ipairs(current_order) do
   r.ImGui_PushID(ctx, i)
   local can_up = i > 1
   local can_down = i < #current_order
   if not can_up then r.ImGui_BeginDisabled(ctx) end
   if r.ImGui_SmallButton(ctx, "\xE2\x96\xB2") then
    local new_order = {}
    for j, v in ipairs(current_order) do new_order[j] = v end
    new_order[i], new_order[i-1] = new_order[i-1], new_order[i]
    settings.transport_button_order = new_order
    MarkTransportPresetChanged()
   end
   if not can_up then r.ImGui_EndDisabled(ctx) end
   r.ImGui_SameLine(ctx)
   if not can_down then r.ImGui_BeginDisabled(ctx) end
   if r.ImGui_SmallButton(ctx, "\xE2\x96\xBC") then
    local new_order = {}
    for j, v in ipairs(current_order) do new_order[j] = v end
    new_order[i], new_order[i+1] = new_order[i+1], new_order[i]
    settings.transport_button_order = new_order
    MarkTransportPresetChanged()
   end
   if not can_down then r.ImGui_EndDisabled(ctx) end
   r.ImGui_SameLine(ctx, 0, 10)
   r.ImGui_Text(ctx, TRANSPORT_BTN_LABELS[btn_name] or btn_name)
   r.ImGui_PopID(ctx)
  end
  r.ImGui_Dummy(ctx, 0, 2)
  if r.ImGui_Button(ctx, "Reset order##btnorder") then
   settings.transport_button_order = nil
   MarkTransportPresetChanged()
  end
  SettingsUI.end_card(ctx)
 end

 if settings.transport_mode == 2 then
  if SettingsUI.begin_card(ctx, "Custom button images", "tr_images") then
   SettingsUI.row(ctx, "Locked folder")
   rv, settings.use_locked_button_folder = r.ImGui_Checkbox(ctx, "##use_locked_button_folder", settings.use_locked_button_folder)
   if settings.use_locked_button_folder and settings.locked_button_folder_path ~= "" then
    SettingsUI.hint(ctx, "Folder: " .. settings.locked_button_folder_path)
   end
   r.ImGui_Dummy(ctx, 0, 2)

   local function ImageRow(label, use_key, path_key, size_key, suffix, browseTitle)
    r.ImGui_TableNextRow(ctx)
    r.ImGui_TableNextColumn(ctx)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, label)
    r.ImGui_TableNextColumn(ctx)
    local rv_en, new_enable = r.ImGui_Checkbox(ctx, "##enable_"..suffix, settings[use_key])
    if rv_en then
     settings[use_key] = new_enable
     UpdateCustomImages()
     SaveSettings()
    end
    r.ImGui_TableNextColumn(ctx)
    if settings[use_key] then
     if r.ImGui_Button(ctx, "Browse##"..suffix, -1, 0) then
      local start_dir = ""
      if settings.use_locked_button_folder and settings.locked_button_folder_path ~= "" then
       start_dir = settings.locked_button_folder_path
      end
      local retval, file = r.GetUserFileNameForRead(start_dir, browseTitle, ".png")
      if retval then
       settings[path_key] = file
       if settings.use_locked_button_folder then
        settings.locked_button_folder_path = file:match("(.*[\\/])") or ""
       end
       UpdateCustomImages()
       SaveSettings()
      end
     end
    else
     r.ImGui_TextDisabled(ctx, "Disabled")
    end
    r.ImGui_TableNextColumn(ctx)
    do
     local img_handle = transport_custom_images[string.lower(suffix)]
     local size = 16
     if settings[use_key] and img_handle and (not r.ImGui_ValidatePtr or r.ImGui_ValidatePtr(img_handle, 'ImGui_Image*')) then
      local draw_list = r.ImGui_GetWindowDrawList(ctx)
      local min_x, min_y = r.ImGui_GetCursorScreenPos(ctx)
      local max_x, max_y = min_x + size, min_y + size
      r.ImGui_DrawList_AddImage(draw_list, img_handle, min_x, min_y, max_x, max_y, 0.0, 0.0, 1/3, 1.0)
      r.ImGui_Dummy(ctx, size, size)
     else
      r.ImGui_TextDisabled(ctx, "N/A")
     end
    end
    r.ImGui_TableNextColumn(ctx)
    r.ImGui_SetNextItemWidth(ctx, -1)
    local rv_sz, new_sz = r.ImGui_SliderDouble(ctx, "##size_"..suffix, settings[size_key], 0.5, 2.0, "%.2f")
    if rv_sz then settings[size_key] = new_sz end
   end

   if r.ImGui_BeginTable(ctx, "TB_ImageTable", 5, r.ImGui_TableFlags_SizingStretchSame()) then
    r.ImGui_TableNextRow(ctx)
    r.ImGui_TableNextColumn(ctx); SettingsUI.text(ctx, "soft", "Button")
    r.ImGui_TableNextColumn(ctx); SettingsUI.text(ctx, "soft", "Use")
    r.ImGui_TableNextColumn(ctx); SettingsUI.text(ctx, "soft", "Image file")
    r.ImGui_TableNextColumn(ctx); SettingsUI.text(ctx, "soft", "Preview")
    r.ImGui_TableNextColumn(ctx); SettingsUI.text(ctx, "soft", "Size")

    ImageRow("Rewind", 'use_custom_rewind_image', 'custom_rewind_image_path', 'custom_rewind_image_size', 'Rewind', "Select Rewind Button Image")
    ImageRow("Play", 'use_custom_play_image', 'custom_play_image_path', 'custom_play_image_size', 'Play', "Select Play Button Image")
    ImageRow("Stop", 'use_custom_stop_image', 'custom_stop_image_path', 'custom_stop_image_size', 'Stop', "Select Stop Button Image")
    ImageRow("Pause", 'use_custom_pause_image', 'custom_pause_image_path', 'custom_pause_image_size', 'Pause', "Select Pause Button Image")
    ImageRow("Record", 'use_custom_record_image', 'custom_record_image_path', 'custom_record_image_size', 'Record', "Select Record Button Image")
    ImageRow("Loop", 'use_custom_loop_image', 'custom_loop_image_path', 'custom_loop_image_size', 'Loop', "Select Loop Button Image")
    ImageRow("Forward", 'use_custom_forward_image', 'custom_forward_image_path', 'custom_forward_image_size', 'Forward', "Select Forward Button Image")
    r.ImGui_EndTable(ctx)
   end
   SettingsUI.end_card(ctx)
  end
 end
end

local function ShowAlarmPopup()
 if not settings.time_alarm_popup_enabled then return end
 if not settings.time_alarm_triggered then return end
 
 local current_time = r.time_precise()
 local popup_size = settings.time_alarm_popup_size or 300
 local text = settings.time_alarm_popup_text or "? ALARM! ?"
 
 local dismiss_time = settings.time_alarm_auto_dismiss_seconds or 10
 if settings.time_alarm_auto_dismiss and settings.time_alarm_start_time > 0 then
     if (current_time - settings.time_alarm_start_time) > dismiss_time then
         settings.time_alarm_triggered = false
         return
     end
 end
 
 local main_viewport = r.ImGui_GetMainViewport(ctx)
 local work_pos_x, work_pos_y = r.ImGui_Viewport_GetWorkPos(main_viewport)
 local work_size_x, work_size_y = r.ImGui_Viewport_GetWorkSize(main_viewport)
 
 local popup_x = work_pos_x + (work_size_x - popup_size) * 0.5
 local popup_y = work_pos_y + (work_size_y - popup_size * 0.5) * 0.3
 
 r.ImGui_SetNextWindowPos(ctx, popup_x, popup_y)
 r.ImGui_SetNextWindowSize(ctx, popup_size, popup_size * 0.5)
 
 local large_font_size = settings.time_alarm_popup_text_size or 20
 local alarm_font = r.ImGui_CreateFont("Arial", large_font_size)
 r.ImGui_Attach(ctx, alarm_font)
 
 r.ImGui_PushFont(ctx, alarm_font, large_font_size)
 
 local text_w, text_h = r.ImGui_CalcTextSize(ctx, text)
 
 r.ImGui_PopFont(ctx)
 
 local flash_speed = 2.0
 local alpha = 0.8 + 0.2 * math.sin(current_time * flash_speed)
 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_Alpha(), alpha)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), settings.time_alarm_flash_color or 0xFF0000FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TitleBg(), settings.time_alarm_flash_color or 0xFF0000FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TitleBgActive(), settings.time_alarm_flash_color or 0xFF0000FF)
 
 local window_flags = r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoMove() | r.ImGui_WindowFlags_TopMost()
 
 if r.ImGui_Begin(ctx, "ALARM!", true, window_flags) then
     local window_width = r.ImGui_GetWindowWidth(ctx)
     local window_height = r.ImGui_GetWindowHeight(ctx)
     
     r.ImGui_SetCursorPosX(ctx, (window_width - text_w) * 0.5)
     r.ImGui_SetCursorPosY(ctx, (window_height - text_h) * 0.3)
     
     r.ImGui_PushFont(ctx, alarm_font, large_font_size)
     r.ImGui_Text(ctx, text)
     r.ImGui_PopFont(ctx)
     
     local time_str = os.date("%H:%M:%S")
     local time_w = r.ImGui_CalcTextSize(ctx, time_str)
     r.ImGui_SetCursorPosX(ctx, (window_width - time_w) * 0.5)
     r.ImGui_Text(ctx, time_str)
     
     r.ImGui_Spacing(ctx)
     
     local button_width = 100
     r.ImGui_SetCursorPosX(ctx, (window_width - button_width) * 0.5)
     if r.ImGui_Button(ctx, "Dismiss", button_width, 30) then
         settings.time_alarm_triggered = false
     end
     
     r.ImGui_End(ctx)
 end
 
 r.ImGui_PopStyleColor(ctx, 3)
 r.ImGui_PopStyleVar(ctx, 1)
end

function ShowTimeDisplaySettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_local_time", settings.show_local_time ~= false)
 if not settings.show_local_time then return end

 if SettingsUI.begin_card(ctx, "Content", "td_content") then
  SettingsCheckRow("Hide seconds", "time_display_hide_seconds", settings.time_display_hide_seconds or false, nil, false)
  SettingsUI.end_card(ctx)
 end

 SettingsPositionCard('local_time_x', 'local_time_y', main_window_width, main_window_height)

 SettingsFontCard("local_time", {
  default_size = settings.font_size,
  extra = function()
   SettingsColorRow("Text colour", { { "local_time_color", 0xFFFFFFFF } })
  end,
 })

 if SettingsUI.begin_card(ctx, "Alarm and timer", "td_alarm") then
  SettingsCheckRow("Alarm", "time_alarm_enabled", settings.time_alarm_enabled or false, nil, false)

  if settings.time_alarm_enabled then
   SettingsUI.row(ctx, "Type")
   local alarm_types = {"time", "duration"}
   local current_type_index = 0
   for i, alarm_type in ipairs(alarm_types) do
    if alarm_type == settings.time_alarm_type then
     current_type_index = i - 1
     break
    end
   end
   rv, current_type_index = r.ImGui_Combo(ctx, "##alarm_type", current_type_index, "Time\0Duration\0")
   if rv then
    settings.time_alarm_type = alarm_types[current_type_index + 1]
   end

   if settings.time_alarm_type == "time" then
    SettingsUI.row(ctx, "Alarm at")
    r.ImGui_SetNextItemWidth(ctx, 75)
    rv, settings.time_alarm_hour = r.ImGui_InputInt(ctx, "##hour_input", settings.time_alarm_hour or 12)
    if rv then
     settings.time_alarm_hour = math.max(0, math.min(23, settings.time_alarm_hour))
     settings.time_alarm_triggered = false
    end
    SettingsUI.after(ctx, ":", 4)
    r.ImGui_SameLine(ctx, 0, 4)
    r.ImGui_SetNextItemWidth(ctx, 75)
    rv, settings.time_alarm_minute = r.ImGui_InputInt(ctx, "##minute_input", settings.time_alarm_minute or 0)
    if rv then
     settings.time_alarm_minute = math.max(0, math.min(59, settings.time_alarm_minute))
     settings.time_alarm_triggered = false
    end
   elseif settings.time_alarm_type == "duration" then
    SettingsUI.row(ctx, "Duration")
    r.ImGui_SetNextItemWidth(ctx, 80)
    rv, settings.time_alarm_duration_minutes = r.ImGui_InputInt(ctx, "##duration", settings.time_alarm_duration_minutes or 10)
    if rv then
     settings.time_alarm_duration_minutes = math.max(1, settings.time_alarm_duration_minutes)
    end
    SettingsUI.after(ctx, "min")
   end

   SettingsCheckRow("Show popup", "time_alarm_popup_enabled", settings.time_alarm_popup_enabled ~= false, nil, true)

   if settings.time_alarm_type == "duration" then
    SettingsUI.row(ctx, "Timer")
    if r.ImGui_Button(ctx, "Start Timer") then
     settings.time_alarm_start_time = os.time()
     settings.time_alarm_triggered = false
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Stop Timer") then
     settings.time_alarm_start_time = 0
     settings.time_alarm_triggered = false
    end
    if settings.time_alarm_start_time > 0 then
     local elapsed = math.floor((os.time() - settings.time_alarm_start_time) / 60)
     local remaining = math.max(0, settings.time_alarm_duration_minutes - elapsed)
     SettingsUI.after(ctx, string.format("Elapsed: %d/%d minutes", elapsed, settings.time_alarm_duration_minutes), 10)
     if remaining == 0 then
      r.ImGui_SameLine(ctx)
      r.ImGui_TextColored(ctx, 0xFF4444FF, "DONE!")
     end
    end
   end

   SettingsUI.row(ctx, "Test")
   if r.ImGui_Button(ctx, "Test Alarm") then
    settings.time_alarm_triggered = true
    settings.time_alarm_start_time = os.time()
    ShowAlarmPopup()
   end

   SettingsCheckRow("Auto dismiss", "time_alarm_auto_dismiss", settings.time_alarm_auto_dismiss ~= false, nil, true)
   if settings.time_alarm_auto_dismiss then
    r.ImGui_SameLine(ctx, 0, 10)
    r.ImGui_SetNextItemWidth(ctx, 75)
    rv, settings.time_alarm_auto_dismiss_seconds = r.ImGui_InputInt(ctx, "##auto_dismiss_time", settings.time_alarm_auto_dismiss_seconds or 10)
    if rv then
     settings.time_alarm_auto_dismiss_seconds = math.max(3, math.min(60, settings.time_alarm_auto_dismiss_seconds))
    end
    SettingsUI.after(ctx, "seconds")
   end

   SettingsUI.row(ctx, "Popup text", nil, { { "time_alarm_popup_text", "? ALARM! ?" } })
   rv, settings.time_alarm_popup_text = r.ImGui_InputText(ctx, "##popup_text", settings.time_alarm_popup_text or "? ALARM! ?")

   SettingsUI.row(ctx, "Popup text size")
   r.ImGui_SetNextItemWidth(ctx, 110)
   rv, settings.time_alarm_popup_text_size = r.ImGui_InputInt(ctx, "##popup_size", math.floor(settings.time_alarm_popup_text_size or 20))
   if rv then
    settings.time_alarm_popup_text_size = math.max(8, math.min(72, settings.time_alarm_popup_text_size))
   end

   SettingsUI.row(ctx, "Popup window size")
   r.ImGui_SetNextItemWidth(ctx, 110)
   rv, settings.time_alarm_popup_size = r.ImGui_InputInt(ctx, "##popup_window_size", settings.time_alarm_popup_size or 300)
   if rv then
    settings.time_alarm_popup_size = math.max(200, math.min(600, settings.time_alarm_popup_size))
   end

   SettingsColorRow("Colours", {
    { "time_alarm_set_color", 0xFFFF00FF, "Alarm set" },
    { "time_alarm_flash_color", 0xFF0000FF, "Alarm active" },
   })
  end
  SettingsUI.end_card(ctx)
 end
end

function ShowBatteryStatusSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_battery_status", settings.show_battery_status or false)
 if not settings.show_battery_status then return end

 SettingsUI.note(ctx, "Updates only when you click the battery display (this keeps REAPER from freezing).")
 r.ImGui_Dummy(ctx, 0, 2)

 SettingsPositionCard('battery_x', 'battery_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Display", "battery_display") then
  SettingsCheckRow("Show icon", "battery_show_icon", settings.battery_show_icon ~= false, nil, true)
  SettingsCheckRow("Show percentage", "battery_show_percentage", settings.battery_show_percentage ~= false, nil, true)
  SettingsCheckRow("Custom icon", "battery_use_custom_icon", settings.battery_use_custom_icon or false, "Advanced", false)
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard("battery", { default_size = 14 })

 if SettingsUI.begin_card(ctx, "Colours", "battery_colours") then
  SettingsColorRow("High (>60%)", { { "battery_color_high", 0x00FF00FF } })
  SettingsColorRow("Medium (20-60%)", { { "battery_color_medium", 0xFFFF00FF } })
  SettingsColorRow("Low (<20%)", { { "battery_color_low", 0xFF0000FF } })
  SettingsColorRow("Charging", { { "battery_color_charging", 0x00FFFFFF } })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Warnings", "battery_warnings") then
  SettingsUI.row(ctx, "Warning level", nil, { { "battery_warning_threshold", 20 } })
  rv, settings.battery_warning_threshold = r.ImGui_SliderInt(ctx, "##battery_warning", settings.battery_warning_threshold or 20, 5, 50, "%d %%")
  SettingsUI.row(ctx, "Critical level", nil, { { "battery_critical_threshold", 10 } })
  rv, settings.battery_critical_threshold = r.ImGui_SliderInt(ctx, "##battery_critical", settings.battery_critical_threshold or 10, 5, 30, "%d %%")
  SettingsUI.hint(ctx, "Below the critical level the display blinks.")
  SettingsUI.end_card(ctx)
 end
end

function ShowColorPickerSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_color_picker", settings.show_color_picker ~= false)
 if not settings.show_color_picker then return end

 SettingsPositionCard('color_picker_x', 'color_picker_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Swatches", "cp_swatches") then
  SettingsUI.row(ctx, "Apply colour to", nil, { { "color_picker_target", 0 } })
  rv, settings.color_picker_target = r.ImGui_Combo(ctx, "##ColorTarget", settings.color_picker_target or 0, "Track\0Item\0Take\0Marker\0Region\0")

  SettingsUI.row(ctx, "Layout", nil, { { "color_picker_layout", 0 } })
  rv, settings.color_picker_layout = r.ImGui_Combo(ctx, "##Layout", settings.color_picker_layout or 0, "Grid\0Horizontal\0Vertical\0")

  SettingsUI.row(ctx, "Number of colours")
  local num_colors_map = {4, 8, 12, 16}
  local current_index = 3
  for i, v in ipairs(num_colors_map) do
   if v == (settings.color_picker_num_colors or 16) then
    current_index = i - 1
    break
   end
  end
  rv, current_index = r.ImGui_Combo(ctx, "##NumColors", current_index, "4\0008\00012\00016\0")
  if rv then
   settings.color_picker_num_colors = num_colors_map[current_index + 1]
  end

  SettingsUI.row(ctx, "Button size", nil, { { "color_picker_button_size", 20 } })
  rv, settings.color_picker_button_size = r.ImGui_SliderInt(ctx, "##ButtonSize", settings.color_picker_button_size or 20, 10, 50, "%d px")
  SettingsUI.row(ctx, "Spacing", nil, { { "color_picker_spacing", 2 } })
  rv, settings.color_picker_spacing = r.ImGui_SliderInt(ctx, "##Spacing", settings.color_picker_spacing or 2, 0, 10, "%d px")
  SettingsUI.row(ctx, "Rounding", nil, { { "color_picker_rounding", 0 } })
  rv, settings.color_picker_rounding = r.ImGui_SliderInt(ctx, "##Rounding", settings.color_picker_rounding or 0, 0, 20, "%d px")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Background", "cp_background") then
  SettingsCheckRow("Background", "color_picker_show_background", settings.color_picker_show_background ~= false, nil, true)
  if settings.color_picker_show_background then
   r.ImGui_SameLine(ctx, 0, 14)
   rv, settings.color_picker_bg_color = r.ImGui_ColorEdit4(ctx, "##BgColor", settings.color_picker_bg_color or 0x000000AA, r.ImGui_ColorEditFlags_NoInputs())
   SettingsCheckRow("Border", "color_picker_show_border", settings.color_picker_show_border ~= false, nil, true)
   if settings.color_picker_show_border then
    r.ImGui_SameLine(ctx, 0, 14)
    rv, settings.color_picker_border_color = r.ImGui_ColorEdit4(ctx, "##BorderColor", settings.color_picker_border_color or 0xFFFFFFFF, r.ImGui_ColorEditFlags_NoInputs())
   end
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "cp_colours") then
  SettingsUI.row(ctx, "Own colours", "Off: use REAPER's native custom colors.\nOn: use your own colors (edit below or right-click a swatch in the color picker).")
  rv, settings.color_picker_use_custom_colors = r.ImGui_Checkbox(ctx, "##use_custom_colors", settings.color_picker_use_custom_colors == true)
  if rv then
   if settings.color_picker_use_custom_colors and type(settings.color_picker_custom_colors) ~= "table" then
    settings.color_picker_custom_colors = {}
    for i, v in ipairs(default_settings.color_picker_custom_colors) do
     settings.color_picker_custom_colors[i] = v
    end
   end
   SaveSettings()
  end
  if not settings.color_picker_use_custom_colors then
   SettingsUI.hint(ctx, "Off: the picker shows REAPER's own custom colours.")
  end

  if settings.color_picker_use_custom_colors then
   if type(settings.color_picker_custom_colors) ~= "table" then
    settings.color_picker_custom_colors = {}
   end
   local swatch_flags = r.ImGui_ColorEditFlags_NoInputs()
   for i = 1, 16 do
    if (i - 1) % 8 == 0 then
     r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
    end
    local cur = settings.color_picker_custom_colors[i] or 0x808080FF
    local chg, newc = r.ImGui_ColorEdit4(ctx, "##custom_color_" .. i, cur, swatch_flags)
    if chg then
     settings.color_picker_custom_colors[i] = (newc | 0xFF)
     SaveSettings()
    end
    if i % 8 ~= 0 and i < 16 then
     r.ImGui_SameLine(ctx)
    end
   end
   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   if r.ImGui_Button(ctx, "Reset to REAPER defaults") then
    settings.color_picker_custom_colors = {}
    for i, v in ipairs(default_settings.color_picker_custom_colors) do
     settings.color_picker_custom_colors[i] = v
    end
    SaveSettings()
   end
  end
  SettingsUI.saved_note(ctx)
  SettingsUI.end_card(ctx)
 end
end

function ShowMasterVolumeSettings(ctx, main_window_width, main_window_height)
 SettingsVolumePage("master_volume", main_window_width, main_window_height)
end

function ShowMonitorVolumeSettings(ctx, main_window_width, main_window_height)
 SettingsVolumePage("monitor_volume", main_window_width, main_window_height)
end


function ShowEnvelopeSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_env_button", settings.show_env_button ~= false)
 if not settings.show_env_button then return end

 SettingsPositionCard('env_x', 'env_y', main_window_width, main_window_height)
 SettingsFontCard("env", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "env_colours") then
  SettingsColorRow("Button", {
   { "env_button_color", 0x333333FF, "Normal" },
   { "env_button_color_hover", 0x444444FF, "Hover" },
   { "env_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "env_text_color", 0xFFFFFFFF, "Normal" },
   { "env_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "env_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsColorRow("Override active", { { "env_override_active_color", 0x66CC66FF } },
   "Button colour while a global automation override is on")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "env_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "env_button_rounding", 0 } })
  rv, settings.env_button_rounding = r.ImGui_SliderDouble(ctx, "##EnvRounding", settings.env_button_rounding or 0, 0, 20, "%.0f px")
  SettingsBorderRows("env")
  SettingsUI.end_card(ctx)
 end
end

function ShowTempoBPMSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_tempo", settings.show_tempo ~= false)
 if not settings.show_tempo then return end

 SettingsPositionCard('tempo_x', 'tempo_y', main_window_width, main_window_height)
 SettingsFontCard("tempo", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "tempo_colours") then
  SettingsColorRow("Button", {
   { "tempo_button_color", 0x333333FF, "Normal" },
   { "tempo_button_color_hover", 0x444444FF, "Hover" },
   { "tempo_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "tempo_text_color", 0xFFFFFFFF, "Normal" },
   { "tempo_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "tempo_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "tempo_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "tempo_button_rounding", 0 } })
  rv, settings.tempo_button_rounding = r.ImGui_SliderDouble(ctx, "##TempoRounding", settings.tempo_button_rounding or 0, 0, 20, "%.0f px")
  SettingsBorderRows("tempo")
  SettingsUI.end_card(ctx)
 end
end

function ShowTimeSignatureSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_timesig_button", settings.show_timesig_button ~= false)
 if not settings.show_timesig_button then return end

 SettingsPositionCard('timesig_x', 'timesig_y', main_window_width, main_window_height)
 SettingsFontCard("timesig", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "timesig_colours") then
  SettingsColorRow("Button", {
   { "timesig_button_color", 0x333333FF, "Normal" },
   { "timesig_button_color_hover", 0x444444FF, "Hover" },
   { "timesig_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "timesig_text_color", 0xFFFFFFFF, "Normal" },
   { "timesig_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "timesig_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "timesig_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "timesig_button_rounding", 0 } })
  rv, settings.timesig_button_rounding = r.ImGui_SliderDouble(ctx, "##TimeSigRounding", settings.timesig_button_rounding or 0, 0, 20, "%.0f px")
  SettingsBorderRows("timesig")
  SettingsUI.end_card(ctx)
 end
end

function ShowTimeSelectionSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_timesel", settings.show_timesel ~= false)
 if not settings.show_timesel then return end

 SettingsPositionCard('timesel_x', 'timesel_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Content", "timesel_content") then
  SettingsCheckRow("Time", "show_time", settings.show_time ~= false, nil, true)
  SettingsCheckRow("Beats", "show_beats", settings.show_beats ~= false, nil, true)
  SettingsCheckRow("Label", "show_timesel_label", settings.show_timesel_label ~= false, nil, true)
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard("timesel", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "timesel_colours") then
  SettingsColorRow("Button", {
   { "timesel_color", 0x333333FF, "Normal" },
   -- the keys the transport reads (the window used timesel_color_hover/_active before, which did nothing)
   { "timesel_button_color_hover", 0x444444FF, "Hover" },
   { "timesel_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "timesel_text_color", 0xFFFFFFFF, "Normal" },
   { "timesel_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "timesel_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsCheckRow("Invisible button", "timesel_toggle_invisible", settings.timesel_toggle_invisible or false,
   "Toggle Invisible Button", false)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "timesel_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "timesel_button_rounding", 0 } })
  rv, settings.timesel_button_rounding = r.ImGui_SliderDouble(ctx, "##TimeSelRounding", settings.timesel_button_rounding or 0, 0, 20, "%.0f px")
  SettingsBorderRows("timesel")
  SettingsUI.end_card(ctx)
 end
end

function ShowCursorPositionSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_cursorpos", settings.show_cursorpos ~= false)
 if not settings.show_cursorpos then return end

 SettingsPositionCard('cursorpos_x', 'cursorpos_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Content", "cursorpos_content") then
  SettingsUI.row(ctx, "Show")
  local mode = settings.cursorpos_mode or "both"
  if r.ImGui_RadioButton(ctx, "Beats (MBT)", mode == "beats") then settings.cursorpos_mode = "beats" end
  r.ImGui_SameLine(ctx)
  if r.ImGui_RadioButton(ctx, "Time", mode == "time") then settings.cursorpos_mode = "time" end
  r.ImGui_SameLine(ctx)
  if r.ImGui_RadioButton(ctx, "Both", mode == "both") then settings.cursorpos_mode = "both" end
  SettingsCheckRow("Hide milliseconds", "cursorpos_hide_milliseconds", settings.cursorpos_hide_milliseconds or false, nil, false)
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard("cursorpos", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "cursorpos_colours") then
  SettingsColorRow("Button", {
   { "cursorpos_button_color", 0x333333FF, "Normal" },
   { "cursorpos_button_color_hover", 0x444444FF, "Hover" },
   { "cursorpos_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "cursorpos_text_color", 0xFFFFFFFF, "Normal" },
   { "cursorpos_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "cursorpos_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsCheckRow("Invisible button", "cursorpos_toggle_invisible", settings.cursorpos_toggle_invisible or false,
   "Toggle Invisible Button", false)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "cursorpos_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "cursorpos_button_rounding", 0.0 } })
  rv, settings.cursorpos_button_rounding = r.ImGui_SliderDouble(ctx, "##CursorPosRounding", settings.cursorpos_button_rounding or 0.0, 0.0, 20.0, "%.1f px")
  SettingsBorderRows("cursorpos")
  SettingsUI.end_card(ctx)
 end
end

function ShowWaveScrubberSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_waveform_scrubber", settings.show_waveform_scrubber ~= false)
 if not settings.show_waveform_scrubber then return end

 SettingsPositionCard('waveform_scrubber_x', 'waveform_scrubber_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Size", "wave_size") then
  SettingsUI.row(ctx, "Width", nil, { { "waveform_scrubber_width", 200 } })
  rv, settings.waveform_scrubber_width = r.ImGui_SliderInt(ctx, "##WaveWidth", settings.waveform_scrubber_width or 200, 100, 500, "%d px")
  SettingsUI.row(ctx, "Height", nil, { { "waveform_scrubber_height", 40 } })
  rv, settings.waveform_scrubber_height = r.ImGui_SliderInt(ctx, "##WaveHeight", settings.waveform_scrubber_height or 40, 20, 100, "%d px")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Display", "wave_display") then
  SettingsCheckRow("Grid", "waveform_scrubber_show_grid", settings.waveform_scrubber_show_grid ~= false, nil, true)
  SettingsCheckRow("Time labels", "waveform_scrubber_show_time_labels", settings.waveform_scrubber_show_time_labels ~= false, nil, true)
  SettingsCheckRow("Full project", "waveform_scrubber_show_full_project", settings.waveform_scrubber_show_full_project or false, nil, false)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "wave_colours") then
  SettingsColorRow("Background", { { "waveform_scrubber_bg_color", 0x222222FF } })
  SettingsColorRow("Waveform", { { "waveform_scrubber_wave_color", 0x00AA00FF } })
  SettingsColorRow("Playhead", { { "waveform_scrubber_playhead_color", 0xFF0000FF } })
  SettingsColorRow("Border", { { "waveform_scrubber_border_color", 0x666666FF } })
  SettingsColorRow("Grid", { { "waveform_scrubber_grid_color", 0x444444FF } })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Behaviour", "wave_behaviour") then
  SettingsUI.row(ctx, "Window size", nil, { { "waveform_scrubber_window_size", 10.0 } })
  rv, settings.waveform_scrubber_window_size = r.ImGui_SliderDouble(ctx, "##wave_window", settings.waveform_scrubber_window_size or 10.0, 1.0, 60.0, "%.1f sec")
  SettingsUI.row(ctx, "Handle size", nil, { { "waveform_scrubber_handle_size", 8 } })
  rv, settings.waveform_scrubber_handle_size = r.ImGui_SliderInt(ctx, "##wave_handle", settings.waveform_scrubber_handle_size or 8, 4, 20, "%d px")
  SettingsUI.end_card(ctx)
 end
end

function ShowShuttleWheelSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_shuttle_wheel", settings.show_shuttle_wheel ~= false)
 if not settings.show_shuttle_wheel then return end

 SettingsPositionCard('shuttle_wheel_x', 'shuttle_wheel_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Look", "shuttle_look") then
  SettingsUI.row(ctx, "Radius", nil, { { "shuttle_wheel_radius", 30 } })
  rv, settings.shuttle_wheel_radius = r.ImGui_SliderInt(ctx, "##shuttle_radius", settings.shuttle_wheel_radius or 30, 10, 60, "%d px")
  SettingsColorRow("Colours", {
   { "shuttle_wheel_color", 0x444444FF, "Normal" },
   { "shuttle_wheel_active_color", 0x0088FFFF, "Active" },
   { "shuttle_wheel_border_color", 0x666666FF, "Border" },
  })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Behaviour", "shuttle_behaviour") then
  SettingsUI.row(ctx, "Sensitivity", nil, { { "shuttle_wheel_sensitivity", 2.0 } })
  rv, settings.shuttle_wheel_sensitivity = r.ImGui_SliderDouble(ctx, "##shuttle_sensitivity", settings.shuttle_wheel_sensitivity or 2.0, 0.5, 5.0, "%.1f")
  SettingsUI.row(ctx, "Max speed", nil, { { "shuttle_wheel_max_speed", 10.0 } })
  rv, settings.shuttle_wheel_max_speed = r.ImGui_SliderDouble(ctx, "##shuttle_max_speed", settings.shuttle_wheel_max_speed or 10.0, 1.0, 20.0, "%.1f")
  SettingsUI.end_card(ctx)
 end
end

function ShowVisualMetronomeSettings(ctx, main_window_width, main_window_height)
 local rv
 rv = SettingsShowSwitch("show_visual_metronome", settings.show_visual_metronome ~= false)
 if rv and settings.show_visual_metronome then
  InitializeVisualMetronome()
 end
 if not settings.show_visual_metronome then return end

 SettingsPositionCard('visual_metronome_x', 'visual_metronome_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Look", "metronome_look") then
  SettingsUI.row(ctx, "Size", nil, { { "visual_metronome_size", 40 } })
  rv, settings.visual_metronome_size = r.ImGui_SliderInt(ctx, "##metronome_size", settings.visual_metronome_size or 40, 10, 100, "%d px")
  SettingsColorRow("Colours", {
   { "visual_metronome_color_beat", 0x00FF00FF, "Beat" },
   { "visual_metronome_color_offbeat", 0xFF0000FF, "Off-beat" },
   { "visual_metronome_color_ring", 0x0080FFFF, "Ring" },
   { "visual_metronome_color_off", 0x333333FF, "Off" },
  })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Display", "metronome_display") then
  SettingsCheckRow("Beat flash", "visual_metronome_show_beat_flash", settings.visual_metronome_show_beat_flash ~= false, nil, true)
  SettingsCheckRow("Position ring", "visual_metronome_show_position_ring", settings.visual_metronome_show_position_ring ~= false, nil, true)
  SettingsCheckRow("Beat numbers", "visual_metronome_show_beat_numbers", settings.visual_metronome_show_beat_numbers ~= false, nil, true)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Behaviour", "metronome_behaviour") then
  SettingsUI.row(ctx, "Fade speed", nil, { { "visual_metronome_fade_speed", 8.0 } })
  rv, settings.visual_metronome_fade_speed = r.ImGui_SliderDouble(ctx, "##metronome_fade", settings.visual_metronome_fade_speed or 8.0, 1.0, 20.0, "%.1f")
  SettingsUI.row(ctx, "Ring thickness", nil, { { "visual_metronome_ring_thickness", 3 } })
  rv, settings.visual_metronome_ring_thickness = r.ImGui_SliderInt(ctx, "##metronome_ring", settings.visual_metronome_ring_thickness or 3, 1, 10, "%d px")
  SettingsUI.end_card(ctx)
 end
end

function ShowWindowSetPickerSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_window_set_picker", settings.show_window_set_picker ~= false)
 if not settings.show_window_set_picker then return end

 SettingsUI.note(ctx, "Window sets 1-10 (command IDs 40454-40463). Left-click a button to load its window set; right-click for Save or Take Screenshot.")
 r.ImGui_Dummy(ctx, 0, 2)

 SettingsPositionCard('window_set_picker_x', 'window_set_picker_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Buttons", "wsp_buttons") then
  SettingsUI.row(ctx, "Number of buttons", nil, { { "window_set_picker_button_count", 10 } })
  rv, settings.window_set_picker_button_count = r.ImGui_SliderInt(ctx, "##wsp_count", settings.window_set_picker_button_count or 10, 2, 10, "%d")
  SettingsUI.row(ctx, "Width", nil, { { "window_set_picker_button_width", 40 } })
  rv, settings.window_set_picker_button_width = r.ImGui_SliderInt(ctx, "##wsp_width", settings.window_set_picker_button_width or 40, 20, 100, "%d px")
  SettingsUI.row(ctx, "Height", nil, { { "window_set_picker_button_height", 30 } })
  rv, settings.window_set_picker_button_height = r.ImGui_SliderInt(ctx, "##wsp_height", settings.window_set_picker_button_height or 30, 20, 80, "%d px")
  SettingsUI.row(ctx, "Spacing", nil, { { "window_set_picker_spacing", 4 } })
  rv, settings.window_set_picker_spacing = r.ImGui_SliderInt(ctx, "##wsp_spacing", settings.window_set_picker_spacing or 4, 0, 20, "%d px")
  SettingsUI.row(ctx, "Rounding", nil, { { "window_set_picker_rounding", 4 } })
  rv, settings.window_set_picker_rounding = r.ImGui_SliderInt(ctx, "##wsp_rounding", settings.window_set_picker_rounding or 4, 0, 20, "%d px")
  SettingsCheckRow("Border", "window_set_picker_show_border", settings.window_set_picker_show_border ~= false, nil, true)
  if settings.window_set_picker_show_border then
   SettingsUI.row(ctx, "Border size", nil, { { "window_set_picker_border_size", 1 } })
   rv, settings.window_set_picker_border_size = r.ImGui_SliderInt(ctx, "##wsp_border_size", settings.window_set_picker_border_size or 1, 1, 5, "%d px")
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Names", "wsp_names") then
  SettingsCheckRow("Show names", "window_set_picker_show_names", settings.window_set_picker_show_names or false, nil, false)
  SettingsUI.hint(ctx, "Show your own names on the buttons instead of numbers.")
  if settings.window_set_picker_show_names then
   if not settings.window_set_picker_names then
    settings.window_set_picker_names = {}
   end
   for i = 1, 10 do
    r.ImGui_PushID(ctx, "wsname" .. i)
    SettingsUI.row(ctx, "Set " .. i)
    local current_name = settings.window_set_picker_names[i] or ""
    rv, settings.window_set_picker_names[i] = r.ImGui_InputText(ctx, "##name", current_name)
    r.ImGui_PopID(ctx)
   end
  end
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard("window_set_picker", { default_font = "Arial", default_size = 12, max_size = 24 })

 if SettingsUI.begin_card(ctx, "Colours", "wsp_colours") then
  SettingsColorRow("Button", {
   { "window_set_picker_button_color", 0x444444FF, "Normal" },
   { "window_set_picker_button_hover_color", 0x666666FF, "Hover" },
   { "window_set_picker_button_active_color", 0x888888FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "window_set_picker_text_color", 0xFFFFFFFF, "Normal" },
   { "window_set_picker_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "window_set_picker_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsColorRow("Border", { { "window_set_picker_border_color", 0x888888FF } })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Screenshots", "wsp_screenshots") then
  SettingsUI.row(ctx, "Preview on hover")
  local show_preview_changed, new_show_preview = r.ImGui_Checkbox(ctx, "##wsp_preview", settings.window_set_picker_show_screenshot_preview)
  if show_preview_changed then
   settings.window_set_picker_show_screenshot_preview = new_show_preview
   SaveSettings()
  end

  SettingsUI.row(ctx, "Capture")
  settings.window_set_picker_screenshot_mode = settings.window_set_picker_screenshot_mode or 1
  local mode_changed, new_mode = r.ImGui_RadioButtonEx(ctx, "REAPER Window Only", settings.window_set_picker_screenshot_mode, 1)
  if mode_changed then
   settings.window_set_picker_screenshot_mode = new_mode
   SaveSettings()
  end
  r.ImGui_SameLine(ctx)
  mode_changed, new_mode = r.ImGui_RadioButtonEx(ctx, "Full Screen", settings.window_set_picker_screenshot_mode, 2)
  if mode_changed then
   settings.window_set_picker_screenshot_mode = new_mode
   SaveSettings()
  end

  if settings.window_set_picker_screenshot_mode == 2 then
   SettingsUI.hint(ctx, "Full Screen captures the entire screen, including ImGui windows.")

   SettingsUI.row(ctx, "Resolution preset")
   local preset_names = {}
   for i, preset in ipairs(windowset_screenshots.resolution_presets) do
    preset_names[i] = preset.name
   end
   local preset_list = table.concat(preset_names, "\0") .. "\0"
   settings.window_set_picker_resolution_preset = settings.window_set_picker_resolution_preset or 3
   local changed, new_preset = r.ImGui_Combo(ctx, "##preset", settings.window_set_picker_resolution_preset - 1, preset_list)
   if changed then
    settings.window_set_picker_resolution_preset = new_preset + 1
    local preset = windowset_screenshots.resolution_presets[settings.window_set_picker_resolution_preset]
    if preset then
     settings.window_set_picker_fullscreen_width = preset.w
     settings.window_set_picker_fullscreen_height = preset.h
     SaveSettings()
    end
   end

   SettingsUI.row(ctx, "Custom resolution")
   local int_w = SettingsUI.int_input_width(ctx, "00000")
   r.ImGui_SetNextItemWidth(ctx, int_w)
   local width_changed, new_width = r.ImGui_InputInt(ctx, "##custom_w", settings.window_set_picker_fullscreen_width or 1920, 0, 0)
   if width_changed and new_width > 0 and new_width <= 15360 then
    settings.window_set_picker_fullscreen_width = new_width
    SaveSettings()
   end
   SettingsUI.after(ctx, "x", 6)
   r.ImGui_SameLine(ctx, 0, 6)
   r.ImGui_SetNextItemWidth(ctx, int_w)
   local height_changed, new_height = r.ImGui_InputInt(ctx, "##custom_h", settings.window_set_picker_fullscreen_height or 1080, 0, 0)
   if height_changed and new_height > 0 and new_height <= 8640 then
    settings.window_set_picker_fullscreen_height = new_height
    SaveSettings()
   end

   SettingsUI.hint(ctx, string.format("Will capture: %dx%d pixels",
    settings.window_set_picker_fullscreen_width or 1920,
    settings.window_set_picker_fullscreen_height or 1080))

   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   if r.ImGui_Button(ctx, "Auto detect screen resolution") then
    local w, h = GetPhysicalScreenResolution()
    settings.window_set_picker_fullscreen_width = w
    settings.window_set_picker_fullscreen_height = h
    SaveSettings()
   end
  end
  SettingsUI.saved_note(ctx)
  SettingsUI.end_card(ctx)
 end
end

local function SortHLinesByPosition(main_window_width, main_window_height)
 if not settings.h_lines or #settings.h_lines < 2 then return false end
 local before = {}
 for i, line in ipairs(settings.h_lines) do
  before[i] = line.id or i
 end

 table.sort(settings.h_lines, function(a, b)
  local ay = a.y_px or math.floor((a.y or 0.5) * main_window_height)
  local by = b.y_px or math.floor((b.y or 0.5) * main_window_height)
  if ay ~= by then return ay < by end

  local ax = a.x_px or math.floor((a.x or 0) * main_window_width)
  local bx = b.x_px or math.floor((b.x or 0) * main_window_width)
  if ax ~= bx then return ax < bx end

  return (a.id or 0) < (b.id or 0)
 end)

 for i, line in ipairs(settings.h_lines) do
  if (line.id or i) ~= before[i] then
   return true
  end
 end
 return false
end

local function SortVLinesByPosition(main_window_width, main_window_height)
 if not settings.v_lines or #settings.v_lines < 2 then return false end
 local before = {}
 for i, line in ipairs(settings.v_lines) do
  before[i] = line.id or i
 end

 table.sort(settings.v_lines, function(a, b)
  local ax = a.x_px or math.floor((a.x or 0.5) * main_window_width)
  local bx = b.x_px or math.floor((b.x or 0.5) * main_window_width)
  if ax ~= bx then return ax < bx end

  local ay = a.y_px or math.floor((a.y or 0) * main_window_height)
  local by = b.y_px or math.floor((b.y or 0) * main_window_height)
  if ay ~= by then return ay < by end

  return (a.id or 0) < (b.id or 0)
 end)

 for i, line in ipairs(settings.v_lines) do
  if (line.id or i) ~= before[i] then
   return true
  end
 end
 return false
end

-- Horizontal and vertical line pages share this; kind is "h" or "v". Keys,
-- defaults and saving are the same as the separate pages had before.
local SETTINGS_LINE_KEYS = {
 h = { list = "h_lines", next = "h_line_next_id", color = "h_line_bulk_color",
       thick = "h_line_bulk_thickness", offset = "h_line_bulk_x_offset" },
 v = { list = "v_lines", next = "v_line_next_id", color = "v_line_bulk_color",
       thick = "v_line_bulk_thickness", offset = "v_line_bulk_y_offset" },
}

function SettingsLinesPage(kind, main_window_width, main_window_height)
 local rv
 local H = kind == "h"
 local K = SETTINGS_LINE_KEYS[kind]
 local list_key, next_key = K.list, K.next
 local W = math.floor(main_window_width)
 local Hh = math.floor(main_window_height)
 local len_span = H and main_window_width or main_window_height
 local len_max = H and W or Hh
 local tag = H and "H" or "V"
 local name = H and "H-Line" or "V-Line"

 if not settings[list_key] then settings[list_key] = {} end
 if not settings[next_key] then settings[next_key] = 1 end
 local lines = settings[list_key]

 local sorted
 if H then
  sorted = SortHLinesByPosition(main_window_width, main_window_height)
 else
  sorted = SortVLinesByPosition(main_window_width, main_window_height)
 end
 if sorted then SaveSettings() end

 SettingsUI.page_title(ctx, H and "Horizontal lines" or "Vertical lines", "Line changes are saved straight away")

 if SettingsUI.begin_card(ctx, "All lines", kind .. "_lines_all") then
  SettingsUI.row(ctx, "Lines")
  if r.ImGui_Button(ctx, "+ Add " .. name) then
   table.insert(lines, {
    id = settings[next_key],
    x = H and 0 or 0.5,
    y = H and 0.5 or 0,
    length = 1.0,
    color = 0x888888FF,
    thickness = 1,
    visible = true
   })
   settings[next_key] = settings[next_key] + 1
   SaveSettings()
  end
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, (H and "Full Width All" or "Full Height All")) then
   for _, line in ipairs(lines) do
    if H then
     line.x_px = 0; line.x = 0
     line.length_px = W
    else
     line.y_px = 0; line.y = 0
     line.length_px = Hh
    end
    line.length = 1.0
   end
   SaveSettings()
  end

  SettingsUI.row(ctx, "Visibility")
  if r.ImGui_Button(ctx, "Show All##" .. tag) then
   for _, line in ipairs(lines) do line.visible = true end
   SaveSettings()
  end
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Hide All##" .. tag) then
   for _, line in ipairs(lines) do line.visible = false end
   SaveSettings()
  end

  local color_key, thick_key = K.color, K.thick
  settings[color_key] = settings[color_key] or 0x888888FF
  settings[thick_key] = settings[thick_key] or 1
  local bulk_color_flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_AlphaBar()

  SettingsUI.row(ctx, "Colour for all")
  rv, settings[color_key] = r.ImGui_ColorEdit4(ctx, "##bulk_color" .. tag, settings[color_key], bulk_color_flags)
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Apply##color" .. tag) then
   for _, line in ipairs(lines) do line.color = settings[color_key] end
   SaveSettings()
  end

  local w = SettingsUI.row(ctx, "Thickness for all")
  r.ImGui_SetNextItemWidth(ctx, math.max(60, w - 70))
  rv, settings[thick_key] = r.ImGui_SliderInt(ctx, "##bulk_thick" .. tag, settings[thick_key], 1, 10, "%d")
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Apply##thick" .. tag) then
   for _, line in ipairs(lines) do line.thickness = settings[thick_key] end
   SaveSettings()
  end

  local off_key = K.offset
  settings[off_key] = settings[off_key] or 0
  SettingsUI.row(ctx, H and "X offset for all" or "Y offset for all")
  r.ImGui_SetNextItemWidth(ctx, SettingsUI.int_input_width(ctx, "-00000"))
  rv, settings[off_key] = r.ImGui_InputInt(ctx, "##bulk_offset" .. tag, settings[off_key])
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Apply##offset" .. tag) then
   if H then
    local new_x = math.max(0, math.min(W, settings[off_key] or 0))
    for _, line in ipairs(lines) do
     line.x_px = new_x
     line.x = new_x / math.max(1, main_window_width)
    end
   else
    local new_y = math.max(0, math.min(Hh, settings[off_key] or 0))
    for _, line in ipairs(lines) do
     line.y_px = new_y
     line.y = new_y / math.max(1, main_window_height)
    end
   end
   SaveSettings()
  end
  SettingsUI.end_card(ctx)
 end

 if #lines == 0 then
  SettingsUI.note(ctx, "No lines yet. Click '+ Add " .. name .. "' to create one.")
  return
 end

 local color_flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_AlphaBar()
 local input_w = SettingsUI.int_input_width(ctx, "-00000")
 local to_delete = nil

 -- slider plus number field for one pixel value of a line
 local function px_row(label, line, px_key, frac_key, lo, hi, span)
  local w = SettingsUI.row(ctx, label)
  r.ImGui_SetNextItemWidth(ctx, math.max(60, w - input_w - 6))
  local changed
  changed, line[px_key] = r.ImGui_SliderInt(ctx, "##" .. px_key .. "_slider", line[px_key], lo, hi, "%d px")
  if changed then
   line[frac_key] = line[px_key] / span
   SaveSettings()
  end
  r.ImGui_SameLine(ctx, 0, 6)
  r.ImGui_SetNextItemWidth(ctx, input_w)
  changed, line[px_key] = r.ImGui_InputInt(ctx, "##" .. px_key .. "_input", line[px_key])
  if changed then
   line[px_key] = math.max(lo, math.min(hi, line[px_key]))
   line[frac_key] = line[px_key] / span
   SaveSettings()
  end
 end

 for i, line in ipairs(lines) do
  r.ImGui_PushID(ctx, kind .. "line_" .. line.id)
  if SettingsUI.begin_card(ctx, name .. " " .. i, kind .. "_line_card") then
   SettingsUI.row(ctx, "Visible")
   rv, line.visible = r.ImGui_Checkbox(ctx, "##visible", line.visible)
   if rv then MarkTransportPresetChanged() end
   SettingsUI.after(ctx, "Colour", 18)
   r.ImGui_SameLine(ctx, 0, 6)
   rv, line.color = r.ImGui_ColorEdit4(ctx, "##color", line.color or 0x888888FF, color_flags)
   if rv then MarkTransportPresetChanged() end

   SettingsUI.row(ctx, "Thickness")
   rv, line.thickness = r.ImGui_SliderInt(ctx, "##thick", line.thickness or 1, 1, 10, "%d")
   if rv then MarkTransportPresetChanged() end

   if line.x == nil then line.x = H and 0 or 0.5 end
   if line.y == nil then line.y = H and 0.5 or 0 end
   if line.length == nil then line.length = 1.0 end
   if not line.x_px then line.x_px = math.floor(line.x * main_window_width) end
   if not line.y_px then line.y_px = math.floor(line.y * main_window_height) end
   if not line.length_px then line.length_px = math.floor(line.length * len_span) end

   px_row("X", line, "x_px", "x", 0, W, main_window_width)
   px_row("Y", line, "y_px", "y", 0, Hh, main_window_height)
   px_row("Length", line, "length_px", "length", 1, len_max, len_span)

   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   if r.ImGui_Button(ctx, H and "Full Width" or "Full Height") then
    if H then
     line.x_px = 0; line.x = 0
     line.length_px = W
    else
     line.y_px = 0; line.y = 0
     line.length_px = Hh
    end
    line.length = 1.0
    SaveSettings()
   end
   r.ImGui_SameLine(ctx)
   if r.ImGui_Button(ctx, "Delete") then
    to_delete = i
   end
   SettingsUI.end_card(ctx)
  end
  r.ImGui_PopID(ctx)
 end

 if to_delete then
  table.remove(lines, to_delete)
  SaveSettings()
 end
end

function ShowHLineSettings(ctx, main_window_width, main_window_height)
 SettingsLinesPage("h", main_window_width, main_window_height)
end

function ShowVLineSettings(ctx, main_window_width, main_window_height)
 SettingsLinesPage("v", main_window_width, main_window_height)
end

function ShowZOrderSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsUI.page_title(ctx, "Z-order (layers)")
 SettingsUI.note(ctx, "Higher values are drawn on top of lower values. Use the arrows to swap an element with its neighbour.")
 r.ImGui_Dummy(ctx, 0, 2)

 local z_order_items = {
  { key = "z_order_background_buttons", name = "Background Buttons", default = 5 },
  { key = "z_order_transport", name = "Transport", default = 10 },
  { key = "z_order_master_volume", name = "Master Volume", default = 11 },
  { key = "z_order_monitor_volume", name = "Monitor Volume", default = 12 },
  { key = "z_order_cursorpos", name = "Cursor Position", default = 14 },
  { key = "z_order_localtime", name = "Local Time", default = 15 },
  { key = "z_order_battery_status", name = "Battery Status", default = 16 },
  { key = "z_order_region_bar", name = "Marker & Region Bar", default = 32 },
  { key = "z_order_w_record", name = "Recording widget", default = 33 },
  { key = "z_order_w_countdown", name = "Countdown widget", default = 34 },
  { key = "z_order_w_track", name = "Track widget", default = 35 },
  { key = "z_order_w_project", name = "Project & Audio widget", default = 36 },
  { key = "z_order_w_musical", name = "Musical Position widget", default = 37 },
  { key = "z_order_w_undo", name = "Undo widget", default = 38 },
  { key = "z_order_w_cpu", name = "CPU widget", default = 42 },
  { key = "z_order_d_vu", name = "VU meter display", default = 39 },
  { key = "z_order_d_leds", name = "LED strip display", default = 40 },
  { key = "z_order_d_lcd", name = "LCD display", default = 41 },
  { key = "z_order_tempo", name = "Tempo (BPM)", default = 17 },
  { key = "z_order_playrate", name = "Playrate", default = 18 },
  { key = "z_order_timesig", name = "Time Signature", default = 19 },
  { key = "z_order_env", name = "Envelope", default = 20 },
  { key = "z_order_timesel", name = "Time Selection", default = 21 },
  { key = "z_order_taptempo", name = "TapTempo", default = 22 },
  { key = "z_order_visual_metronome", name = "Visual Metronome", default = 23 },
  { key = "z_order_shuttle_wheel", name = "Shuttle Wheel", default = 24 },
  { key = "z_order_waveform_scrubber", name = "Waveform Scrubber", default = 25 },
  { key = "z_order_matrix_ticker", name = "Matrix Ticker", default = 26 },
  { key = "z_order_quick_fx", name = "Quick FX", default = 27 },
  { key = "z_order_color_picker", name = "Color Picker", default = 28 },
  { key = "z_order_window_set_picker", name = "Window Set Picker", default = 29 },
  { key = "z_order_h_lines", name = "H-Lines", default = 30 },
  { key = "z_order_v_lines", name = "V-Lines", default = 31 },
  { key = "z_order_custom_buttons", name = "Custom Buttons", default = 50 },
 }

 table.sort(z_order_items, function(a, b)
  return (settings[a.key] or a.default) < (settings[b.key] or b.default)
 end)

 if SettingsUI.begin_card(ctx, "Layers, bottom to top", "zorder_layers") then
  local int_w = SettingsUI.int_input_width(ctx, "000")
  if r.ImGui_BeginTable(ctx, "ZOrderTable", 3, r.ImGui_TableFlags_RowBg()) then
   r.ImGui_TableSetupColumn(ctx, "Element", r.ImGui_TableColumnFlags_WidthStretch())
   r.ImGui_TableSetupColumn(ctx, "Z-Order", r.ImGui_TableColumnFlags_WidthFixed(), int_w)
   r.ImGui_TableSetupColumn(ctx, "Move", r.ImGui_TableColumnFlags_WidthFixed(), 60)

   for i, item in ipairs(z_order_items) do
    r.ImGui_TableNextRow(ctx)
    r.ImGui_PushID(ctx, item.key)

    r.ImGui_TableSetColumnIndex(ctx, 0)
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, item.name)

    r.ImGui_TableSetColumnIndex(ctx, 1)
    r.ImGui_SetNextItemWidth(ctx, -1)
    local current_value = settings[item.key] or item.default
    rv, settings[item.key] = r.ImGui_InputInt(ctx, "##zorder", current_value)
    if rv then
     MarkTransportPresetChanged()
    end

    r.ImGui_TableSetColumnIndex(ctx, 2)
    if i > 1 and r.ImGui_ArrowButton(ctx, "##up", r.ImGui_Dir_Up()) then
     local prev_item = z_order_items[i - 1]
     local prev_value = settings[prev_item.key] or prev_item.default
     local curr_value = settings[item.key] or item.default
     settings[prev_item.key] = curr_value
     settings[item.key] = prev_value
     MarkTransportPresetChanged()
    end
    r.ImGui_SameLine(ctx)
    if i < #z_order_items and r.ImGui_ArrowButton(ctx, "##down", r.ImGui_Dir_Down()) then
     local next_item = z_order_items[i + 1]
     local next_value = settings[next_item.key] or next_item.default
     local curr_value = settings[item.key] or item.default
     settings[next_item.key] = curr_value
     settings[item.key] = next_value
     MarkTransportPresetChanged()
    end

    r.ImGui_PopID(ctx)
   end

   r.ImGui_EndTable(ctx)
  end

  r.ImGui_Dummy(ctx, 0, 4)
  if r.ImGui_Button(ctx, "Reset Z-Order to defaults") then
   for _, item in ipairs(z_order_items) do
    settings[item.key] = item.default
   end
   MarkTransportPresetChanged()
  end
  SettingsUI.end_card(ctx)
 end
end

function ShowMatrixTickerSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_matrix_ticker", settings.show_matrix_ticker ~= false)
 if not settings.show_matrix_ticker then return end

 SettingsPositionCard('matrix_ticker_x', 'matrix_ticker_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Messages", "ticker_messages") then
  SettingsUI.row(ctx, "Message 1", nil, { { "matrix_ticker_text1", "REAPER" } })
  rv, settings.matrix_ticker_text1 = r.ImGui_InputText(ctx, "##Text1", settings.matrix_ticker_text1 or "REAPER")
  SettingsUI.row(ctx, "Message 2", nil, { { "matrix_ticker_text2", "RECORDING" } })
  rv, settings.matrix_ticker_text2 = r.ImGui_InputText(ctx, "##Text2", settings.matrix_ticker_text2 or "RECORDING")
  SettingsUI.row(ctx, "Message 3", nil, { { "matrix_ticker_text3", "STUDIO" } })
  rv, settings.matrix_ticker_text3 = r.ImGui_InputText(ctx, "##Text3", settings.matrix_ticker_text3 or "STUDIO")
  SettingsUI.row(ctx, "Switch every", nil, { { "matrix_ticker_switch_interval", 10.0 } })
  rv, settings.matrix_ticker_switch_interval = r.ImGui_SliderDouble(ctx, "##ticker_interval", settings.matrix_ticker_switch_interval or 10.0, 1.0, 60.0, "%.1f s")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Look", "ticker_look") then
  SettingsUI.row(ctx, "Width", nil, { { "matrix_ticker_width", 200 } })
  rv, settings.matrix_ticker_width = r.ImGui_SliderInt(ctx, "##ticker_width", settings.matrix_ticker_width or 200, 100, 400, "%d px")
  SettingsUI.row(ctx, "Height", nil, { { "matrix_ticker_height", 40 } })
  rv, settings.matrix_ticker_height = r.ImGui_SliderInt(ctx, "##ticker_height", settings.matrix_ticker_height or 40, 20, 100, "%d px")
  SettingsUI.row(ctx, "Font size", nil, { { "matrix_ticker_font_size", 14 } })
  rv, settings.matrix_ticker_font_size = r.ImGui_SliderInt(ctx, "##ticker_font_size", settings.matrix_ticker_font_size or 14, 8, 32, "%d px")
  SettingsUI.row(ctx, "Grid size", nil, { { "matrix_ticker_grid_size", 2 } })
  rv, settings.matrix_ticker_grid_size = r.ImGui_SliderInt(ctx, "##ticker_grid_size", settings.matrix_ticker_grid_size or 2, 1, 5, "%d px")
  SettingsCheckRow("Bezel with screws", "matrix_ticker_show_bezel", settings.matrix_ticker_show_bezel ~= false, nil, true)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "ticker_colours") then
  SettingsColorRow("Background", { { "matrix_ticker_bg_color", 0x003300FF } })
  SettingsColorRow("Text", { { "matrix_ticker_text_color", 0x000000FF } })
  SettingsColorRow("Grid", { { "matrix_ticker_grid_color", 0x00FF0088 } })
  SettingsColorRow("Border", { { "matrix_ticker_border_color", 0x000000FF } })
  SettingsUI.end_card(ctx)
 end
end

function ShowQuickFXSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_quick_fx", settings.show_quick_fx or false)

 if SettingsUI.begin_card(ctx, "Plugin list", "qfx_list") then
  if r.file_exists(quick_fx.fx_list_path) then
   r.ImGui_TextColored(ctx, 0x4CC24CFF, "FX_LIST.txt found")
   if quick_fx.fx_list_loaded then
    SettingsUI.after(ctx, string.format("(%d plugins loaded)", #quick_fx.fx_list))
   end
  else
   r.ImGui_TextColored(ctx, 0xE04848FF, "FX_LIST.txt not found")
   SettingsUI.note(ctx, "Run Sexan FX Browser Parser to generate the list.")
  end
  SettingsUI.end_card(ctx)
 end

 if not settings.show_quick_fx then return end

 SettingsPositionCard('quick_fx_x', 'quick_fx_y', main_window_width, main_window_height)

 SettingsFontCard("quick_fx", {
  default_font = "Arial", default_size = 12, max_size = 24, no_rebuild = true, no_style = true,
 })

 if SettingsUI.begin_card(ctx, "Layout", "qfx_layout") then
  SettingsUI.row(ctx, "Search width", nil, { { "quick_fx_search_width", 200 } })
  rv, settings.quick_fx_search_width = r.ImGui_SliderInt(ctx, "##SearchWidth", settings.quick_fx_search_width or 200, 100, 400)
  SettingsUI.row(ctx, "Button width", nil, { { "quick_fx_button_width", 40 } })
  rv, settings.quick_fx_button_width = r.ImGui_SliderInt(ctx, "##ButtonWidth", settings.quick_fx_button_width or 40, 30, 100)
  SettingsCheckRow("Strip prefix", "quick_fx_strip_prefix", settings.quick_fx_strip_prefix ~= false, nil, true)
  SettingsCheckRow("Strip developer", "quick_fx_strip_developer", settings.quick_fx_strip_developer or false, nil, false)
  SettingsUI.row(ctx, "Rounding", nil, { { "quick_fx_rounding", 4.0 } })
  rv, settings.quick_fx_rounding = r.ImGui_SliderDouble(ctx, "##Rounding", settings.quick_fx_rounding or 4.0, 0.0, 12.0)
  SettingsCheckRow("Border", "quick_fx_show_border", settings.quick_fx_show_border ~= false, nil, true)
  if settings.quick_fx_show_border then
   SettingsUI.row(ctx, "Border size", nil, { { "quick_fx_border_size", 1.0 } })
   rv, settings.quick_fx_border_size = r.ImGui_SliderDouble(ctx, "##BorderSize", settings.quick_fx_border_size or 1.0, 0.5, 5.0)
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "qfx_colours") then
  SettingsColorRow("Background", { { "quick_fx_bg_color", 0x222222FF } })
  SettingsColorRow("Text", { { "quick_fx_text_color", 0xFFFFFFFF } })
  SettingsColorRow("Border", { { "quick_fx_border_color", 0x666666FF } })
  SettingsColorRow("Highlight", { { "quick_fx_result_highlight_color", 0x0078D7FF } })
  SettingsColorRow("Result window", { { "quick_fx_result_bg_color", 0x1E1E1EFF } })
  SettingsUI.end_card(ctx)
 end
end

function ShowTapTempoSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_taptempo", settings.show_taptempo ~= false)
 if not settings.show_taptempo then return end

 SettingsPositionCard('taptempo_x', 'taptempo_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Behaviour", "taptempo_behaviour") then
  SettingsCheckRow("Set tempo on tap", "set_tempo_on_tap", settings.set_tempo_on_tap ~= false, nil, true)
  SettingsUI.end_card(ctx)
 end

 SettingsFontCard("taptempo", { default_size = settings.font_size })

 if SettingsUI.begin_card(ctx, "Colours", "taptempo_colours") then
  SettingsColorRow("Button", {
   { "taptempo_button_color", 0x333333FF, "Normal" },
   { "taptempo_button_color_hover", 0x444444FF, "Hover" },
   { "taptempo_button_color_active", 0x555555FF, "Active" },
  })
  SettingsColorRow("Text", {
   { "taptempo_text_color", 0xFFFFFFFF, "Normal" },
   { "taptempo_text_color_hover", 0xFFFFFFFF, "Hover" },
   { "taptempo_text_color_active", 0xFFFFFFFF, "Active" },
  })
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Shape", "taptempo_shape") then
  SettingsUI.row(ctx, "Rounding", nil, { { "taptempo_button_rounding", 0 } })
  rv, settings.taptempo_button_rounding = r.ImGui_SliderDouble(ctx, "##TapTempoRounding", settings.taptempo_button_rounding or 0, 0, 20, "%.0f px")
  SettingsBorderRows("taptempo")
  SettingsUI.end_card(ctx)
 end
end

function ShowPlayrateSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsShowSwitch("show_playrate", settings.show_playrate ~= false)
 if not settings.show_playrate then return end

 SettingsPositionCard('playrate_x', 'playrate_y', main_window_width, main_window_height)

 if SettingsUI.begin_card(ctx, "Slider", "playrate_slider") then
  SettingsUI.row(ctx, "Width", nil, { { "playrate_slider_width", 120 } })
  rv, settings.playrate_slider_width = r.ImGui_SliderInt(ctx, "##playrate_width", settings.playrate_slider_width or 120, 60, 300, "%d px")
  SettingsUI.hint(ctx, "Range: 0.25x - 4.0x")
  SettingsCheckRow("'Rate:' label", "playrate_show_label", settings.playrate_show_label ~= false, nil, true)
  SettingsUI.row(ctx, "Frame rounding", nil, { { "playrate_frame_rounding", 4.0 } })
  rv, settings.playrate_frame_rounding = r.ImGui_SliderDouble(ctx, "##playrate_frame_rounding", settings.playrate_frame_rounding or 4.0, 0.0, 12.0, "%.1f px")
  SettingsBorderRows("playrate")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Handle", "playrate_handle") then
  SettingsUI.row(ctx, "Size", nil, { { "playrate_handle_size", 12 } })
  rv, settings.playrate_handle_size = r.ImGui_SliderInt(ctx, "##playrate_handle_size", settings.playrate_handle_size or 12, 6, 24, "%d px")
  SettingsUI.row(ctx, "Rounding", nil, { { "playrate_handle_rounding", 6.0 } })
  rv, settings.playrate_handle_rounding = r.ImGui_SliderDouble(ctx, "##playrate_handle_rounding", settings.playrate_handle_rounding or 6.0, 0.0, 12.0, "%.1f px")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "playrate_colours") then
  SettingsColorRow("Colours", {
   { "playrate_slider_color", 0x4444AAFF, "Slider" },
   { "playrate_handle_color", 0x6666DDFF, "Handle" },
   { "playrate_text_color", 0xFFFFFFFF, "Text" },
  })
  SettingsUI.end_card(ctx)
 end
end

local font = r.ImGui_CreateFont(settings.current_font, GetFontFlags(settings.font_style))
local font_transport = r.ImGui_CreateFont(settings.transport_font_name or settings.current_font, GetFontFlags(settings.transport_font_style))
local font_env = r.ImGui_CreateFont(settings.env_font_name or settings.current_font, GetFontFlags(settings.env_font_style))
local font_master_volume = r.ImGui_CreateFont(settings.master_volume_font_name or settings.current_font, GetFontFlags(settings.master_volume_font_style))
local font_monitor_volume = r.ImGui_CreateFont(settings.monitor_volume_font_name or settings.current_font, GetFontFlags(settings.monitor_volume_font_style))
local font_tempo = r.ImGui_CreateFont(settings.tempo_font_name or settings.current_font, GetFontFlags(settings.tempo_font_style))
local font_timesig = r.ImGui_CreateFont(settings.timesig_font_name or settings.current_font, GetFontFlags(settings.timesig_font_style))
local font_timesel = r.ImGui_CreateFont(settings.timesel_font_name or settings.current_font, GetFontFlags(settings.timesel_font_style))
local font_cursorpos = r.ImGui_CreateFont(settings.cursorpos_font_name or settings.current_font, GetFontFlags(settings.cursorpos_font_style))
local font_localtime = r.ImGui_CreateFont(settings.local_time_font_name or settings.current_font, GetFontFlags(settings.local_time_font_style))
local font_battery = r.ImGui_CreateFont(settings.battery_font_name or settings.current_font, GetFontFlags(settings.battery_font_style))
local font_windowset_picker = r.ImGui_CreateFont(settings.window_set_picker_font_name or "Arial", GetFontFlags(settings.window_set_picker_font_style))
local font_taptempo = r.ImGui_CreateFont(settings.taptempo_font_name or settings.current_font, GetFontFlags(settings.taptempo_font_style))
local font_popup = r.ImGui_CreateFont(settings.transport_popup_font_name or settings.current_font, GetFontFlags(settings.transport_popup_font_style))
local font_tab = r.ImGui_CreateFont(settings.tab_font_name or "Arial", GetFontFlags(settings.tab_font_style))
local SETTINGS_UI_FONT_NAME = 'Segoe UI'
local SETTINGS_UI_FONT_SIZE = 13
local settings_ui_font = r.ImGui_CreateFont(SETTINGS_UI_FONT_NAME, 0)
local SETTINGS_UI_FONT_SMALL_SIZE = 10
local settings_ui_font_small = r.ImGui_CreateFont(SETTINGS_UI_FONT_NAME, 0)
r.ImGui_Attach(ctx, font)
r.ImGui_Attach(ctx, font_transport)
r.ImGui_Attach(ctx, font_env)
r.ImGui_Attach(ctx, font_master_volume)
r.ImGui_Attach(ctx, font_monitor_volume)
r.ImGui_Attach(ctx, font_tempo)
r.ImGui_Attach(ctx, font_timesig)
r.ImGui_Attach(ctx, font_timesel)
r.ImGui_Attach(ctx, font_cursorpos)
r.ImGui_Attach(ctx, font_localtime)
r.ImGui_Attach(ctx, font_battery)
r.ImGui_Attach(ctx, font_windowset_picker)
r.ImGui_Attach(ctx, font_taptempo)
r.ImGui_Attach(ctx, font_popup)
r.ImGui_Attach(ctx, font_tab)
r.ImGui_Attach(ctx, settings_ui_font)
r.ImGui_Attach(ctx, settings_ui_font_small)
local font_needs_update = false
local fonts_need_rebuild = false
function UpdateFont()
 font_needs_update = true
end

local function Color_ToRGBA(c)
 local r_ = (c >> 24) & 0xFF
 local g_ = (c >> 16) & 0xFF
 local b_ = (c >> 8) & 0xFF
 local a_ = c & 0xFF
 return r_, g_, b_, a_
end

local function Color_FromRGBA(r_, g_, b_, a_)
 r_ = math.max(0, math.min(255, r_ or 0))
 g_ = math.max(0, math.min(255, g_ or 0))
 b_ = math.max(0, math.min(255, b_ or 0))
 a_ = math.max(0, math.min(255, a_ or 255))
 return ((r_ & 0xFF) << 24) | ((g_ & 0xFF) << 16) | ((b_ & 0xFF) << 8) | (a_ & 0xFF)
end

local function Color_AdjustBrightness(c, factor)
 local r_, g_, b_, a_ = Color_ToRGBA(c)
 r_ = math.floor(r_ * factor + 0.5)
 g_ = math.floor(g_ * factor + 0.5)
 b_ = math.floor(b_ * factor + 0.5)
 return Color_FromRGBA(r_, g_, b_, a_)
end

local function PushTabColors(baseColor)
 local function enum(names)
 for _, sym in ipairs(names) do
 local v = r[sym]
 if v then
 if type(v) == 'function' then
 local ok, res = pcall(v)
 if ok then return res end
 else
 return v
 end
 end
 end
 return nil
 end

 local col_Tab = enum({'ImGui_Col_Tab','Col_Tab'})
 local col_TabHovered = enum({'ImGui_Col_TabHovered','Col_TabHovered'})
 local col_TabActive = enum({'ImGui_Col_TabActive','Col_TabActive'})
 local col_TabUnf = enum({'ImGui_Col_TabUnfocused','Col_TabUnfocused','Col_TabDimmed'})
 local col_TabUnfAct = enum({'ImGui_Col_TabUnfocusedActive','Col_TabUnfocusedActive'})
 local col_TabDimmed = enum({'ImGui_Col_TabDimmed','Col_TabDimmed'})
 local col_TabDimmedSel = enum({'ImGui_Col_TabDimmedSelected','Col_TabDimmedSelected'})
 local col_TabDimmedOver = enum({'ImGui_Col_TabDimmedSelectedOverline','Col_TabDimmedSelectedOverline'})

 local hovered = Color_AdjustBrightness(baseColor, 1.15)
 local active = Color_AdjustBrightness(baseColor, 1.30)
 local unf = Color_AdjustBrightness(baseColor, 0.85)
 local unfAct = Color_AdjustBrightness(baseColor, 1.00)

 if col_Tab and col_TabHovered and col_TabActive then
 local pushed = 0
 r.ImGui_PushStyleColor(ctx, col_Tab, baseColor); pushed = pushed + 1
 r.ImGui_PushStyleColor(ctx, col_TabHovered, hovered); pushed = pushed + 1
 r.ImGui_PushStyleColor(ctx, col_TabActive, active); pushed = pushed + 1
 if col_TabUnf then r.ImGui_PushStyleColor(ctx, col_TabUnf, unf); pushed = pushed + 1 end
 if col_TabUnfAct then r.ImGui_PushStyleColor(ctx, col_TabUnfAct, unfAct); pushed = pushed + 1 end
 return pushed
 end

 if col_Tab or col_TabDimmed or col_TabDimmedSel or col_TabDimmedOver then
 local pushed = 0
 if col_Tab then r.ImGui_PushStyleColor(ctx, col_Tab, baseColor); pushed = pushed + 1 end
 if col_TabDimmed then r.ImGui_PushStyleColor(ctx, col_TabDimmed, unf); pushed = pushed + 1 end
 if col_TabDimmedSel then r.ImGui_PushStyleColor(ctx, col_TabDimmedSel, active); pushed = pushed + 1 end
 if col_TabDimmedOver then r.ImGui_PushStyleColor(ctx, col_TabDimmedOver, hovered); pushed = pushed + 1 end
 if pushed > 0 then return pushed end
 end

 local col_Header = enum({'ImGui_Col_Header','Col_Header'})
 local col_HeaderHover = enum({'ImGui_Col_HeaderHovered','Col_HeaderHovered'})
 local col_HeaderActive = enum({'ImGui_Col_HeaderActive','Col_HeaderActive'})
 local col_Text = enum({'ImGui_Col_Text','Col_Text'})
 local pushed = 0
 if col_Header and col_HeaderHover and col_HeaderActive then
 r.ImGui_PushStyleColor(ctx, col_Header, baseColor); pushed = pushed + 1
 r.ImGui_PushStyleColor(ctx, col_HeaderHover, hovered); pushed = pushed + 1
 r.ImGui_PushStyleColor(ctx, col_HeaderActive, active); pushed = pushed + 1
 end
 if col_Text then r.ImGui_PushStyleColor(ctx, col_Text, baseColor); pushed = pushed + 1 end
 if pushed > 0 then return -pushed end
 return 0
end

local function PopTabColors(count)
 if count and count ~= 0 then r.ImGui_PopStyleColor(ctx, math.abs(count)) end
end

local function DrawTabUnderlineAccent(baseColor, is_active)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 if not min_x or not max_x then return end
 local hovered = r.ImGui_IsItemHovered(ctx)
 local col
 if is_active then
 col = Color_AdjustBrightness(baseColor, 1.30)
 elseif hovered then
 col = Color_AdjustBrightness(baseColor, 1.15)
 else
 col = Color_AdjustBrightness(baseColor, 0.90)
 end
 local thickness = 3
 local pad = 4
 local x1 = min_x + pad
 local x2 = max_x - pad
 local y1 = max_y - thickness
 local y2 = max_y
 local dl = r.ImGui_GetWindowDrawList(ctx)
 r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, col)
end

function RebuildSectionFonts()
 if font_transport then pcall(r.ImGui_Detach, ctx, font_transport) end
 if font_env then pcall(r.ImGui_Detach, ctx, font_env) end
 if font_master_volume then pcall(r.ImGui_Detach, ctx, font_master_volume) end
 if font_monitor_volume then pcall(r.ImGui_Detach, ctx, font_monitor_volume) end
 if font_tempo then pcall(r.ImGui_Detach, ctx, font_tempo) end
 if font_timesig then pcall(r.ImGui_Detach, ctx, font_timesig) end
 if font_timesel then pcall(r.ImGui_Detach, ctx, font_timesel) end
 if font_cursorpos then pcall(r.ImGui_Detach, ctx, font_cursorpos) end
 if font_localtime then pcall(r.ImGui_Detach, ctx, font_localtime) end
 if font_battery then pcall(r.ImGui_Detach, ctx, font_battery) end
 if font_windowset_picker then pcall(r.ImGui_Detach, ctx, font_windowset_picker) end
 if font_popup then pcall(r.ImGui_Detach, ctx, font_popup) end
 if font_taptempo then pcall(r.ImGui_Detach, ctx, font_taptempo) end
 if font_tab then pcall(r.ImGui_Detach, ctx, font_tab) end

 local new_font_transport = r.ImGui_CreateFont(settings.transport_font_name or settings.current_font, GetFontFlags(settings.transport_font_style))
 local new_font_env = r.ImGui_CreateFont(settings.env_font_name or settings.current_font, GetFontFlags(settings.env_font_style))
 local new_font_master_volume = r.ImGui_CreateFont(settings.master_volume_font_name or settings.current_font, GetFontFlags(settings.master_volume_font_style))
 local new_font_monitor_volume = r.ImGui_CreateFont(settings.monitor_volume_font_name or settings.current_font, GetFontFlags(settings.monitor_volume_font_style))
 local new_font_tempo = r.ImGui_CreateFont(settings.tempo_font_name or settings.current_font, GetFontFlags(settings.tempo_font_style))
 local new_font_timesig = r.ImGui_CreateFont(settings.timesig_font_name or settings.current_font, GetFontFlags(settings.timesig_font_style))
 local new_font_timesel = r.ImGui_CreateFont(settings.timesel_font_name or settings.current_font, GetFontFlags(settings.timesel_font_style))
 local new_font_cursorpos = r.ImGui_CreateFont(settings.cursorpos_font_name or settings.current_font, GetFontFlags(settings.cursorpos_font_style))
 local new_font_localtime = r.ImGui_CreateFont(settings.local_time_font_name or settings.current_font, GetFontFlags(settings.local_time_font_style))
 local new_font_battery = r.ImGui_CreateFont(settings.battery_font_name or settings.current_font, GetFontFlags(settings.battery_font_style))
 local new_font_windowset_picker = r.ImGui_CreateFont(settings.window_set_picker_font_name or "Arial", GetFontFlags(settings.window_set_picker_font_style))
 local new_font_popup = r.ImGui_CreateFont(settings.transport_popup_font_name or settings.current_font, GetFontFlags(settings.transport_popup_font_style))
 local new_font_taptempo = r.ImGui_CreateFont(settings.taptempo_font_name or settings.current_font, GetFontFlags(settings.taptempo_font_style))
 local new_font_tab = r.ImGui_CreateFont(settings.tab_font_name or "Arial", GetFontFlags(settings.tab_font_style))
 
 r.ImGui_Attach(ctx, new_font_transport)
 r.ImGui_Attach(ctx, new_font_env)
 r.ImGui_Attach(ctx, new_font_master_volume)
 r.ImGui_Attach(ctx, new_font_monitor_volume)
 r.ImGui_Attach(ctx, new_font_tempo)
 r.ImGui_Attach(ctx, new_font_timesig)
 r.ImGui_Attach(ctx, new_font_timesel)
 r.ImGui_Attach(ctx, new_font_cursorpos)
 r.ImGui_Attach(ctx, new_font_localtime)
 r.ImGui_Attach(ctx, new_font_battery)
 r.ImGui_Attach(ctx, new_font_windowset_picker)
 r.ImGui_Attach(ctx, new_font_popup)
 r.ImGui_Attach(ctx, new_font_taptempo)
 r.ImGui_Attach(ctx, new_font_tab)
 
 font_transport = new_font_transport
 font_env = new_font_env
 font_master_volume = new_font_master_volume
 font_monitor_volume = new_font_monitor_volume
 font_tempo = new_font_tempo
 font_timesig = new_font_timesig
 font_timesel = new_font_timesel
 font_cursorpos = new_font_cursorpos
 font_localtime = new_font_localtime
 font_battery = new_font_battery
 font_windowset_picker = new_font_windowset_picker
 font_popup = new_font_popup
 font_taptempo = new_font_taptempo
 font_tab = new_font_tab
 if RegionBarRebuildFont then RegionBarRebuildFont() end
 if TKWidgetsRebuildFont then TKWidgetsRebuildFont() end
end

function UpdateCustomImages()
 if settings.use_custom_play_image and settings.custom_play_image_path ~= "" then
 if r.file_exists(settings.custom_play_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_play_image_path)
 if ok then
 transport_custom_images.play = img
 else
 transport_custom_images.play = nil
 end
 else
 settings.custom_play_image_path = ""
 transport_custom_images.play = nil
 end
 end
 
 if settings.use_custom_stop_image and settings.custom_stop_image_path ~= "" then
 if r.file_exists(settings.custom_stop_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_stop_image_path)
 if ok then
 transport_custom_images.stop = img
 else
 transport_custom_images.stop = nil
 end
 else
 settings.custom_stop_image_path = ""
 transport_custom_images.stop = nil
 end
 end
 
 if settings.use_custom_pause_image and settings.custom_pause_image_path ~= "" then
 if r.file_exists(settings.custom_pause_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_pause_image_path)
 if ok then
 transport_custom_images.pause = img
 else
 transport_custom_images.pause = nil
 end
 else
 settings.custom_pause_image_path = ""
 transport_custom_images.pause = nil
 end
 end
 
 if settings.use_custom_record_image and settings.custom_record_image_path ~= "" then
 if r.file_exists(settings.custom_record_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_record_image_path)
 if ok then
 transport_custom_images.record = img
 else
 transport_custom_images.record = nil
 end
 else
 settings.custom_record_image_path = ""
 transport_custom_images.record = nil
 end
 end
 
 if settings.use_custom_loop_image and settings.custom_loop_image_path ~= "" then
 if r.file_exists(settings.custom_loop_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_loop_image_path)
 if ok then
 transport_custom_images.loop = img
 else
 transport_custom_images.loop = nil
 end
 else
 settings.custom_loop_image_path = ""
 transport_custom_images.loop = nil
 end
 end
 
 if settings.use_custom_rewind_image and settings.custom_rewind_image_path ~= "" then
 if r.file_exists(settings.custom_rewind_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_rewind_image_path)
 if ok then
 transport_custom_images.rewind = img
 else
 transport_custom_images.rewind = nil
 end
 else
 settings.custom_rewind_image_path = ""
 transport_custom_images.rewind = nil
 end
 end
 
 if settings.use_custom_forward_image and settings.custom_forward_image_path ~= "" then
 if r.file_exists(settings.custom_forward_image_path) then
 local ok, img = pcall(r.ImGui_CreateImage, settings.custom_forward_image_path)
 if ok then
 transport_custom_images.forward = img
 else
 transport_custom_images.forward = nil
 end
 else
 settings.custom_forward_image_path = ""
 transport_custom_images.forward = nil
 end
 end
end

function GetPhysicalScreenResolution()
 local main_hwnd = r.GetMainHwnd()
 if main_hwnd and r.JS_Window_GetRect then
 local retval, left, top, right, bottom = r.JS_Window_GetRect(main_hwnd)
 if retval then
 local center_x = (left + right) / 2
 local center_y = (top + bottom) / 2
 local ffi = package.loaded.ffi
 if ffi then
 pcall(function()
 ffi.cdef[[
 typedef struct { long left; long top; long right; long bottom; } RECT;
 typedef struct {
 unsigned int cbSize;
 RECT rcMonitor;
 RECT rcWork;
 unsigned int dwFlags;
 } MONITORINFO;
 typedef void* HMONITOR;
 typedef void* HWND;
 typedef int BOOL;
 HMONITOR MonitorFromWindow(HWND hwnd, unsigned int dwFlags);
 BOOL GetMonitorInfoA(HMONITOR hMonitor, MONITORINFO* lpmi);
 ]]
 end)
 local MONITOR_DEFAULTTONEAREST = 2
 local success, hMonitor = pcall(function() 
 return ffi.C.MonitorFromWindow(ffi.cast("void*", main_hwnd), MONITOR_DEFAULTTONEAREST)
 end)
 if success and hMonitor then
 local mi = ffi.new("MONITORINFO")
 mi.cbSize = ffi.sizeof("MONITORINFO")
 local success2 = pcall(function()
 return ffi.C.GetMonitorInfoA(hMonitor, mi)
 end)
 if success2 then
 local mon_w = mi.rcMonitor.right - mi.rcMonitor.left
 local mon_h = mi.rcMonitor.bottom - mi.rcMonitor.top
 if mon_w > 0 and mon_h > 0 then
 return mon_w, mon_h
 end
 end
 end
 end
 end
 end
 if r.GetOS():match("Win") then
 local ffi = package.loaded.ffi
 if ffi then
 local success = pcall(function()
 ffi.cdef[[
 int GetSystemMetrics(int nIndex);
 ]]
 end)
 if success then
 local SM_CXSCREEN = 0
 local SM_CYSCREEN = 1
 local success_w, logical_w = pcall(function() return ffi.C.GetSystemMetrics(SM_CXSCREEN) end)
 local success_h, logical_h = pcall(function() return ffi.C.GetSystemMetrics(SM_CYSCREEN) end)
 if success_w and success_h and logical_w > 0 and logical_h > 0 then
 local _, dpi_scale = r.get_config_var_string("uiscale")
 dpi_scale = tonumber(dpi_scale) or 1.0
 return math.floor(logical_w * dpi_scale), math.floor(logical_h * dpi_scale)
 end
 end
 end
 end
 local _, dpi_scale = r.get_config_var_string("uiscale")
 dpi_scale = tonumber(dpi_scale) or 1.0
 return math.floor(1920 * dpi_scale), math.floor(1080 * dpi_scale)
end

function EnsureWindowSetScreenshotFolder()
 if not r.file_exists(windowset_screenshots.folder_path) then
 r.RecursiveCreateDirectory(windowset_screenshots.folder_path, 0)
 end
end

function CaptureWindowSetScreenshot(slot_number)
 if not r.JS_Window_Find then
 return false, "js_ReaScriptAPI extension required"
 end
 
 local capture_mode = settings.window_set_picker_screenshot_mode or 1
 local hwnd, w, h, left, top
 
 if capture_mode == 1 then
 local arrange = r.JS_Window_FindChildByID(r.GetMainHwnd(), 0x3E8)
 hwnd = r.JS_Window_GetParent(arrange)
 if not hwnd or hwnd == arrange then
 hwnd = r.GetMainHwnd()
 end
 if not hwnd then
 return false, "REAPER window not found"
 end
 local retval, left_t, top_t, right, bottom = r.JS_Window_GetClientRect(hwnd)
 left, top = left_t, top_t
 w, h = right - left, bottom - top
 else
 hwnd = nil
 left, top = 0, 0
 w = settings.window_set_picker_fullscreen_width or 1920
 h = settings.window_set_picker_fullscreen_height or 1080
 end
 
 if w <= 0 or h <= 0 then
 return false, "Invalid window dimensions"
 end
 
 EnsureWindowSetScreenshotFolder()
 local filename = windowset_screenshots.folder_path .. "windowset_" .. slot_number .. ".png"
 
 local srcDC
 if capture_mode == 1 then
 srcDC = r.JS_GDI_GetClientDC(hwnd)
 else
 srcDC = r.JS_GDI_GetScreenDC()
 end
 
 if not srcDC then
 return false, "Failed to get device context"
 end
 
 local srcBmp = r.JS_LICE_CreateBitmap(true, w, h)
 local srcDC_LICE = r.JS_LICE_GetDC(srcBmp)
 
 local src_x = capture_mode == 1 and 0 or left
 local src_y = capture_mode == 1 and 0 or top
 r.JS_GDI_Blit(srcDC_LICE, 0, 0, srcDC, src_x, src_y, w, h)
 
 -- Save in full resolution
 local save_result = r.JS_LICE_WritePNG(filename, srcBmp, false)
 
 if capture_mode == 1 then
 r.JS_GDI_ReleaseDC(hwnd, srcDC)
 else
 r.JS_GDI_ReleaseDC(nil, srcDC)
 end
 
 r.JS_LICE_DestroyBitmap(srcBmp)
 
 if windowset_screenshots.textures[slot_number] then
 windowset_screenshots.textures[slot_number] = nil
 end
 
 return true, filename, w, h
end

function LoadWindowSetScreenshot(slot_number)
 if windowset_screenshots.textures[slot_number] then
 local texture = windowset_screenshots.textures[slot_number]
 if r.ImGui_ValidatePtr(texture, 'ImGui_Image*') then
 return texture
 else
 windowset_screenshots.textures[slot_number] = nil
 end
 end
 local filename = windowset_screenshots.folder_path .. "windowset_" .. slot_number .. ".png"
 if r.file_exists(filename) then
 local ok, texture = pcall(r.ImGui_CreateImage, filename)
 if ok and texture and r.ImGui_ValidatePtr(texture, 'ImGui_Image*') then
 windowset_screenshots.textures[slot_number] = texture
 return texture
 end
 end
 return nil
end


-- Follow TK Theme (added in 2.3.0): while the transport window is drawn, the colours of the
-- window, tabs, text, transport buttons and components are swapped for colours made from TK Theme's
-- palette (Settings > Base style). They are put back before Settings is drawn, before anything
-- is saved or loaded and at the end of every frame, so a preset never holds a theme colour and
-- switching it off brings the user's own colours straight back. Phase 2 (the same release) adds
-- the components. Custom buttons follow their own choice in button_renderer.lua (BC). Image sets
-- keep their own colours. Everything sits in this do-block: the main chunk is close to Lua's
-- local limit.
do
 local NIL = {} -- stands for "the key was not set"
 local real, applied = {}, false

 local function mix(a, b, t) -- 0xRRGGBB
  local function m(s)
   local x, y = (a >> s) & 0xFF, (b >> s) & 0xFF
   return math.floor(x + (y - x) * t + 0.5)
  end
  return (m(16) << 16) | (m(8) << 8) | m(0)
 end
 local function rgba(rgb) return (rgb << 8) | 0xFF end

 -- key -> 0xRRGGBBAA for the current palette and the current button setup
 local function build(p)
  local m = {}
  local danger = p.danger or 0xFF3B6B
  local hover, press = mix(p.raised, p.ink, 0.15), mix(p.raised, p.accent, 0.4)
  local edge = mix(p.raised, p.soft, 0.6)
  -- window and general ImGui colours
  m.background = rgba(p.panel)
  m.border = rgba(p.raised)
  m.text_normal = rgba(p.text)
  m.frame_bg, m.frame_bg_hovered, m.frame_bg_active = rgba(p.glass), rgba(mix(p.glass, p.ink, 0.08)), rgba(mix(p.glass, p.ink, 0.14))
  m.slider_grab, m.slider_grab_active, m.check_mark = rgba(p.soft), rgba(p.accent), rgba(p.accent)
  m.button_normal, m.button_hovered, m.button_active = rgba(p.raised), rgba(hover), rgba(press)
  m.gradient_color_top, m.gradient_color_middle, m.gradient_color_bottom = rgba(mix(p.panel, p.raised, 0.5)), rgba(p.panel), rgba(p.base)
  -- tabs
  m.tab_bar_color, m.tab_color = rgba(p.base), rgba(p.base)
  m.tab_hover_color, m.tab_active_color = rgba(mix(p.raised, p.ink, 0.1)), rgba(p.raised)
  m.tab_text_color, m.tab_text_hover_color, m.tab_text_active_color = rgba(p.soft), rgba(p.text), rgba(p.ink)
  m.tab_border_color = rgba(edge)
  -- transport buttons, for each mode. Drawn symbols without a background take the
  -- button colours as their own colour; text buttons and symbols on a background
  -- take them as the background, with the symbol or text in the text colour
  local graphic = settings.use_graphic_buttons
  for _, s in ipairs({ "_text", "_graphic", "_custom" }) do
   local on_bg = not graphic or settings["transport_show_button_bg" .. s]
   if on_bg then
    m["transport_button_normal" .. s], m["transport_button_hover" .. s], m["transport_button_active" .. s] = rgba(p.raised), rgba(hover), rgba(press)
    m["play_active" .. s], m["loop_active" .. s] = rgba(mix(p.raised, p.accent, 0.5)), rgba(mix(p.raised, p.accent, 0.5))
    m["pause_active" .. s], m["record_active" .. s] = rgba(mix(p.raised, p.warn, 0.5)), rgba(mix(p.raised, danger, 0.6))
   else
    m["transport_button_normal" .. s], m["transport_button_hover" .. s], m["transport_button_active" .. s] = rgba(p.text), rgba(p.ink), rgba(p.accent)
    m["play_active" .. s], m["loop_active" .. s] = rgba(p.accent), rgba(p.accent)
    m["pause_active" .. s], m["record_active" .. s] = rgba(p.warn), rgba(danger)
   end
   m["transport_icon_color" .. s] = rgba(p.text)
   m["transport_bg_color" .. s], m["transport_bg_hover" .. s], m["transport_bg_active" .. s] = rgba(p.raised), rgba(hover), rgba(press)
   m["transport_bg_border_color" .. s], m["transport_border_color" .. s] = rgba(edge), rgba(edge)
  end
  -- only where the user set them: unset they fall back to colours that already follow,
  -- and an unset window border means "no border"
  if settings.transport_background ~= nil then m.transport_background = rgba(p.panel) end
  if settings.transport_border ~= nil then m.transport_border = rgba(edge) end
  if settings.transport_popup_bg ~= nil then m.transport_popup_bg = rgba(p.base) end
  if settings.transport_popup_text ~= nil then m.transport_popup_text = rgba(p.text) end
  if settings.transport_popup_hover ~= nil then m.transport_popup_hover = rgba(mix(p.base, p.ink, 0.12)) end
  return m
 end

 -- the palette when following is on and TK Theme is loaded, else nil
 function TransportThemePalette()
  if not settings.follow_tk_theme then return nil end
  return SettingsUI.transport_palette and SettingsUI.transport_palette() or nil
 end

 -- phase 2: the components. key -> 0xRRGGBB; the user's own alpha is kept, so a see-through
 -- colour stays see-through. Left alone: image sets, the colour picker's swatches, the
 -- project's region colours, the drawn lines and the editing aids (grid, guides)
 local UNSET_ALPHA = { local_time_bg_color = 0x00 } -- drawn see-through while unset
 local function build_components(p)
  local m = {}
  local danger = p.danger or 0xFF3B6B
  local hover, press = mix(p.raised, p.ink, 0.15), mix(p.raised, p.accent, 0.4)
  local edge, grid = mix(p.raised, p.soft, 0.6), mix(p.glass, p.dim, 0.55)
  -- the button-like components: background, hover, pressed, text and border
  local function button(bg, bg_hover, bg_active, prefix)
   m[bg], m[bg_hover], m[bg_active] = p.raised, hover, press
   m[prefix .. "_text_color"], m[prefix .. "_text_color_hover"], m[prefix .. "_text_color_active"] = p.text, p.ink, p.ink
   m[prefix .. "_border_color"] = edge
  end
  for _, c in ipairs({ "tempo", "timesig", "env", "cursorpos", "taptempo" }) do
   button(c .. "_button_color", c .. "_button_color_hover", c .. "_button_color_active", c)
  end
  button("timesel_color", "timesel_button_color_hover", "timesel_button_color_active", "timesel")
  button("window_set_picker_button_color", "window_set_picker_button_hover_color", "window_set_picker_button_active_color", "window_set_picker")
  m.env_override_active_color = p.accent
  m.high_accuracy_color, m.medium_accuracy_color, m.low_accuracy_color = p.accent, p.warn, danger
  -- sliders: the track is a field, the grab quiet until it is held
  for _, c in ipairs({ "master_volume", "monitor_volume" }) do
   m[c .. "_slider_bg"], m[c .. "_grab"], m[c .. "_grab_active"] = p.glass, p.soft, p.accent
   m[c .. "_text_color"], m[c .. "_border_color"] = p.text, edge
  end
  m.playrate_slider_color, m.playrate_handle_color = p.glass, p.soft
  m.playrate_text_color, m.playrate_border_color = p.text, edge
  m.shuttle_wheel_color, m.shuttle_wheel_active_color, m.shuttle_wheel_border_color = p.raised, p.accent, edge
  m.waveform_scrubber_bg_color, m.waveform_scrubber_wave_color = p.glass, p.soft
  m.waveform_scrubber_playhead_color, m.waveform_scrubber_border_color, m.waveform_scrubber_grid_color = p.accent, edge, grid
  m.matrix_ticker_bg_color, m.matrix_ticker_border_color = p.glass, edge
  m.matrix_ticker_grid_color, m.matrix_ticker_text_color = grid, p.accent
  m.quick_fx_bg_color, m.quick_fx_text_color, m.quick_fx_border_color = p.glass, p.text, edge
  m.quick_fx_result_bg_color, m.quick_fx_result_highlight_color = p.base, mix(p.base, p.accent, 0.35)
  m.visual_metronome_color_beat, m.visual_metronome_color_offbeat = p.accent, p.soft
  m.visual_metronome_color_ring, m.visual_metronome_color_off = edge, p.raised
  m.local_time_color, m.local_time_bg_color = p.text, p.raised
  m.time_alarm_set_color, m.time_alarm_flash_color = p.warn, danger
  m.battery_color_high, m.battery_color_medium, m.battery_color_low, m.battery_color_charging = p.accent, p.warn, danger, p.ink
  m.region_bar_bg_color, m.region_bar_text_color, m.region_bar_dim_color = p.base, p.text, p.soft
  m.region_bar_accent_color, m.region_bar_button_color = p.accent, p.raised
  for _, id in ipairs({ "w_record", "w_countdown", "w_track", "w_project", "w_musical", "w_undo", "w_cpu" }) do
   m[id .. "_bg_color"], m[id .. "_text_color"], m[id .. "_dim_color"] = p.base, p.text, p.soft
   m[id .. "_accent_color"], m[id .. "_alert_color"], m[id .. "_button_color"] = p.accent, danger, p.raised
  end
  m.color_picker_bg_color, m.color_picker_border_color = p.base, edge
  return m
 end

 local function swap(k, v)
  local cur = settings[k]
  real[k] = cur == nil and NIL or cur
  settings[k] = v
 end

 function TransportThemeApply()
  if applied then return end
  local p = TransportThemePalette()
  if not p then return end
  for k, v in pairs(build(p)) do swap(k, v) end
  for k, rgb in pairs(build_components(p)) do
   local cur = settings[k]
   local alpha = (math.type(cur) == "integer" and cur & 0xFF) or UNSET_ALPHA[k] or 0xFF
   swap(k, (rgb << 8) | alpha)
  end
  applied = true
 end

 -- puts the user's own colours back; true when they had been swapped
 function TransportThemeRestore()
  if not applied then return false end
  for k, v in pairs(real) do
   if v == NIL then settings[k] = nil else settings[k] = v end
   real[k] = nil
  end
  applied = false
  return true
 end
end


function SaveSettings()
 if not preset_name or preset_name == "" then
 preset_name = "Default"
 end
 SavePreset(preset_name)
 SaveLastUsedPreset(preset_name)
 transport_preset_has_unsaved_changes = false
 -- lets the Settings window see that a page saved by itself
 SettingsUI.save_serial = (SettingsUI.save_serial or 0) + 1
end

function MarkTransportPresetChanged()
 transport_preset_has_unsaved_changes = true
end

function LoadSettings()
 if not settings.tempo_presets or type(settings.tempo_presets) ~= 'table' or #settings.tempo_presets == 0 then
 settings.tempo_presets = {60,80,100,120,140,160,180}
 end
 
 if settings.snap_to_reaper_transport or settings.snap_to_reaper_tcp then
  window_state.window_name_suffix = "_snap"
  window_state.force_snap_position = true
  settings.lock_window_position = true
  settings.lock_window_size = true
 end
end
LoadSettings()
EnsureWindowSetScreenshotFolder()
UpdateCustomImages()
CustomButtons.current_tab_id = settings.active_tab or 1
if not is_new_empty_instance then
 CustomButtons.LoadLastUsedPreset()
 if #CustomButtons.buttons == 0 then
 CustomButtons.LoadCurrentButtons(settings.active_tab or 1)
 end
 CustomButtons.ResetToggleStatesIfNeeded(settings)
else
 CustomButtons.LoadLastUsedPreset()  
end

function ResetSettings()
 TransportThemeRestore()
 for k, v in pairs(default_settings) do
 settings[k] = v
 end
 r.DeleteExtState("TK_TRANSPORT", "last_preset", true)
 preset_name = nil
 SaveSettings()
 font_needs_update = true
end

function CreatePresetsFolder()
 local preset_path = script_path .. "tk_transport_presets"
 if not r.file_exists(preset_path) then
 r.RecursiveCreateDirectory(preset_path, 0)
 end
 return preset_path
end

function SavePreset(name)
 local themed = TransportThemeRestore() -- a preset holds the user's own colours only
 local preset_data = {}
 for k, v in pairs(settings) do
 local is_tab_setting = k:find("^tab_") or k:find("^tabs_") or k == "show_tabs" or k == "active_tab" or k == "tabs"
 if not is_tab_setting then
     preset_data[k] = v
 end
 end
 
 preset_data.visual_metronome = {}
 for k, v in pairs(visual_metronome) do
 preset_data.visual_metronome[k] = v
 end
 
 r.RecursiveCreateDirectory(preset_path, 0)
 local ok, err = CustomButtons.WriteJsonFile(preset_path .. name .. '.json', preset_data)
 if not ok then
 r.ShowMessageBox("Transport preset '" .. tostring(name) .. "' could not be saved.\n\n" .. tostring(err), "TK Transport", 0)
 end
 r.EnumerateFiles(preset_path, -1) -- refresh REAPER's cached folder listing
 if themed then TransportThemeApply() end
 return ok
end

function LoadPreset(name)
 TransportThemeRestore()
 local file = io.open(preset_path .. name .. '.json', 'r')
 if file then
 local content = file:read('*all')
 file:close()
 
 local old_font_size = settings.font_size
 local old_font_name = settings.current_font
 local success, preset_data = pcall(json.decode, content)
 
 if not success then
 r.ShowMessageBox("Error loading preset '" .. name .. "': " .. tostring(preset_data) .. "\n\nPreset may be corrupted.", "Preset Load Error", 0)
 return
 end
 
 for key, value in pairs(preset_data) do
 if key == "visual_metronome" and type(value) == "table" then
 for vm_key, vm_value in pairs(value) do
 visual_metronome[vm_key] = vm_value
 end
 else
 settings[key] = value
 end
 end
 
 if old_font_size ~= settings.font_size or old_font_name ~= settings.current_font then
 font_needs_update = true
 end
 
 fonts_need_rebuild = true
 
 UpdateCustomImages()
 transport_preset_has_unsaved_changes = false 
 end
end

if preset_name ~= "" then LoadPreset(preset_name) end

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
 table.sort(presets, function(a, b) return a:lower() < b:lower() end)
 return presets
end

function SaveLastUsedPreset(name)
 r.SetExtState("TK_TRANSPORT", "last_preset", name, true)
end

function LoadLastUsedPreset()
 local last_preset = r.GetExtState("TK_TRANSPORT", "last_preset")
 if last_preset ~= "" then
 preset_name = last_preset
 LoadPreset(last_preset)
 end
 
end

function Color_ToRGBA(color)
 local a = (color >> 24) & 0xFF
 local r = (color >> 16) & 0xFF
 local g = (color >> 8) & 0xFF
 local b = color & 0xFF
 return r/255, g/255, b/255, a/255
end

function Color_FromRGBA(r, g, b, a)
 return (math.floor(a*255) << 24) | (math.floor(r*255) << 16) | (math.floor(g*255) << 8) | math.floor(b*255)
end

function GetReaperCustomColors()
 local colors = {}
 
 if settings.color_picker_use_custom_colors then
 local custom = settings.color_picker_custom_colors
 if type(custom) ~= "table" then
 custom = {}
 end
 for i = 1, 16 do
 local imgui_c = custom[i] or 0x808080FF
 local rr = (imgui_c >> 24) & 0xFF
 local gg = (imgui_c >> 16) & 0xFF
 local bb = (imgui_c >> 8) & 0xFF
 local colorNative = r.ColorToNative(rr, gg, bb)
 colors[i] = {native = colorNative, imgui = (imgui_c | 0xFF)}
 end
 return colors
 end

 local ini_file = r.get_ini_file()
 
 local default_colors = {
 0x0000FF, 0x00FF00, 0xFF0000, 0x00FFFF, 
 0xFF00FF, 0xFFFF00, 0x0080FF, 0xFF0080,
 0x008000, 0x800000, 0x000080, 0x808000,
 0x008080, 0x800080, 0xC0C0C0, 0x808080,
 }
 
 local custcolors_string = nil
 
 if ini_file then
 local f = io.open(ini_file, "r")
 if f then
 for line in f:lines() do
 local match = line:match("^custcolors=(%x+)")
 if match then
 custcolors_string = match
 break
 end
 end
 f:close()
 end
 end
 
 for i = 1, 16 do
 local colorNative = nil
 local color_imgui = nil
 
 if custcolors_string and #custcolors_string >= i * 8 then
 local start_pos = (i - 1) * 8 + 1
 local color_hex = custcolors_string:sub(start_pos, start_pos + 7)
 
 local full_value = tonumber(color_hex, 16)
 if full_value then
 local rgb_value = full_value >> 8
 
 local rr = (rgb_value >> 16) & 0xFF
 local gg = (rgb_value >> 8) & 0xFF
 local bb = rgb_value & 0xFF
 
 colorNative = (bb << 16) | (gg << 8) | rr
 
 color_imgui = (rr << 24) | (gg << 16) | (bb << 8) | 0xFF
 end
 end
 
 if not colorNative then
 colorNative = default_colors[i]
 local rr = colorNative & 0xFF
 local gg = (colorNative >> 8) & 0xFF
 local bb = (colorNative >> 16) & 0xFF
 color_imgui = (rr << 24) | (gg << 16) | (bb << 8) | 0xFF
 end
 
 colors[i] = {native = colorNative, imgui = color_imgui}
 end
 
 return colors
end

function ApplyColorToTracks(colorNative)
 local track_count = r.CountSelectedTracks(0)
 if track_count == 0 then return false end
 
 for i = 0, track_count - 1 do
 local track = r.GetSelectedTrack(0, i)
 r.SetTrackColor(track, colorNative | 0x1000000)
 end
 r.UpdateArrange()
 return true
end

function ApplyColorToItems(colorNative)
 local item_count = r.CountSelectedMediaItems(0)
 if item_count == 0 then return false end
 
 for i = 0, item_count - 1 do
 local item = r.GetSelectedMediaItem(0, i)
 r.SetMediaItemInfo_Value(item, "I_CUSTOMCOLOR", colorNative | 0x1000000)
 end
 r.UpdateArrange()
 return true
end

function ApplyColorToTakes(colorNative)
 local item_count = r.CountSelectedMediaItems(0)
 if item_count == 0 then return false end
 
 for i = 0, item_count - 1 do
 local item = r.GetSelectedMediaItem(0, i)
 local take = r.GetActiveTake(item)
 if take then
 r.SetMediaItemTakeInfo_Value(take, "I_CUSTOMCOLOR", colorNative | 0x1000000)
 end
 end
 r.UpdateArrange()
 return true
end

function ApplyColorToMarkers(colorNative, is_region)
 local applied = false
 
 -- 1. Try to get selection from Region/Marker Manager (Highest Priority)
 local hwnd = nil
 local title = r.JS_Localize("Region/Marker Manager", "common")
 local arr = r.new_array({}, 1024)
 r.JS_Window_ArrayFind(title, true, arr)
 local adrs = arr.table()
 for i = 1, #adrs do
  local check_hwnd = r.JS_Window_HandleFromAddress(adrs[i])
  -- Verify it's the manager by checking for a known child ID (1056 is the filter edit box usually, 1071 is the list)
  if r.JS_Window_FindChildByID(check_hwnd, 1071) then
  hwnd = check_hwnd
  break
  end
 end

 if hwnd then
  local container = r.JS_Window_FindChildByID(hwnd, 1071) -- ListView
  if container then
  local sel_count, sel_indexes = r.JS_ListView_ListAllSelItems(container)
  if sel_count > 0 then
  for id_str in sel_indexes:gmatch("[^,]+") do
   local txt = r.JS_ListView_GetItemText(container, tonumber(id_str), 1)
   local idx = tonumber(txt:match("(%d+)"))
   if idx then
   -- Find the marker/region with this index
   local retval, num_markers, num_regions = r.CountProjectMarkers(0)
   local total = num_markers + num_regions
   for i = 0, total - 1 do
    local retval, isrgn, pos, rgnend, name, markrgnindexnumber, color = r.EnumProjectMarkers3(0, i)
    if markrgnindexnumber == idx then
    if (is_region and isrgn) or (not is_region and not isrgn) then
     r.SetProjectMarkerByIndex(0, i, isrgn, pos, rgnend, markrgnindexnumber, name, colorNative | 0x1000000)
     applied = true
    end
    break
    end
   end
   end
  end
  end
  end
 end
 
 if applied then
  r.UpdateArrange()
  return true
 end

 -- 2. Check Time Selection (Batch Coloring / Smart Region)
 local start_time, end_time = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
 if start_time ~= end_time then
  local retval, num_markers, num_regions = r.CountProjectMarkers(0)
  local total = num_markers + num_regions
  
  -- First pass: Check if we have a "Smart Region" match (Time Sel == Region)
  -- This is prioritized if we are coloring regions.
  if is_region then
  for i = 0, total - 1 do
   local retval, isrgn, pos, rgnend, name, markrgnindexnumber, color = r.EnumProjectMarkers3(0, i)
   if retval and isrgn then
   if math.abs(pos - start_time) < 0.001 and math.abs(rgnend - end_time) < 0.001 then
    r.SetProjectMarkerByIndex(0, i, isrgn, pos, rgnend, markrgnindexnumber, name, colorNative | 0x1000000)
    applied = true
   end
   end
  end
  end
  
  -- If no smart region match (or we are coloring markers), color everything strictly inside the range
  if not applied then
  for i = 0, total - 1 do
   local retval, isrgn, pos, rgnend, name, markrgnindexnumber, color = r.EnumProjectMarkers3(0, i)
   if retval then
   if (is_region and isrgn) or (not is_region and not isrgn) then
    -- Use < end_time to avoid including regions/markers that start exactly at the end of the selection
    if pos >= start_time and pos < end_time then
    r.SetProjectMarkerByIndex(0, i, isrgn, pos, rgnend, markrgnindexnumber, name, colorNative | 0x1000000)
    applied = true
    end
   end
   end
  end
  end
  
  if applied then
  r.UpdateArrange()
  return true
  end
 end

 -- 3. Fallback: Apply to marker/region at edit cursor
 local cursor_pos = r.GetCursorPosition()
 
 if is_region then
  -- For regions, check if cursor is inside a region (GetLastMarkerAndCurRegion returns current region)
  local markeridx, regionidx = r.GetLastMarkerAndCurRegion(0, cursor_pos)
  if regionidx >= 0 then
  local retval, isrgn, pos, rgnend, name, markrgnindexnumber, color = r.EnumProjectMarkers3(0, regionidx)
  if retval and isrgn then
   r.SetProjectMarkerByIndex(0, regionidx, isrgn, pos, rgnend, markrgnindexnumber, name, colorNative | 0x1000000)
   applied = true
  end
  end
 else
  -- For markers, check if there is a marker EXACTLY at cursor (or very close)
  local markeridx, regionidx = r.GetLastMarkerAndCurRegion(0, cursor_pos)
  if markeridx >= 0 then
  local retval, isrgn, pos, rgnend, name, markrgnindexnumber, color = r.EnumProjectMarkers3(0, markeridx)
  if retval and not isrgn then
   -- Only color if it's close to the cursor (e.g. within 1ms)
   if math.abs(pos - cursor_pos) < 0.001 then
   r.SetProjectMarkerByIndex(0, markeridx, isrgn, pos, rgnend, markrgnindexnumber, name, colorNative | 0x1000000)
   applied = true
   end
  end
  end
 end
 
 if applied then
  r.UpdateArrange()
 end
 return applied
end

function InitializeVisualMetronome()
 if not settings.show_visual_metronome then return end
 visual_metronome.last_beat_number = -1
 visual_metronome.beat_flash = 0
 visual_metronome.downbeat_flash = 0
 visual_metronome.beat_position = 0
end

function CleanupVisualMetronome()
 local master_track = r.GetMasterTrack(0)
 if master_track then
 local fx_count = r.TrackFX_GetCount(master_track)
 for i = fx_count - 1, 0, -1 do
 local retval, fx_name = r.TrackFX_GetFXName(master_track, i, "")
 if retval and fx_name and (fx_name == "TK_Visual_Metronome" or fx_name:find("JS: TK_Visual_Metronome")) then
 r.TrackFX_Delete(master_track, i)
 end
 end
 end
 visual_metronome.last_beat_number = -1
 visual_metronome.beat_flash = 0
 visual_metronome.downbeat_flash = 0
end

function UpdateVisualMetronome()
 if not settings.show_visual_metronome then return end
 
 local play_state = r.GetPlayState()
 local is_playing = (play_state & 1) == 1
 
 if not is_playing then
 visual_metronome.beat_flash = math.max(0, visual_metronome.beat_flash - ((settings.visual_metronome_fade_speed or 8.0) * (1/60)))
 visual_metronome.downbeat_flash = math.max(0, visual_metronome.downbeat_flash - ((settings.visual_metronome_fade_speed or 8.0) * (1/60)))
 visual_metronome.beat_position = 0
 visual_metronome.last_beat_number = -1
 return
 end
 
 local play_pos = r.GetPlayPosition()
 local retval, measures, cml, fullbeats, cdenom = r.TimeMap2_timeToBeats(0, play_pos)
 
 if retval then
 local timesig_num, timesig_denom = 4, 4
 local marker_count = r.CountTempoTimeSigMarkers(0)
 local marker_timepos = 0
 
 if marker_count > 0 then
 for i = marker_count - 1, 0, -1 do
 local ts_retval, timepos, measurepos, beatpos, bpm, ts_num, ts_denom, lineartempo = r.GetTempoTimeSigMarker(0, i)
 if ts_retval and timepos <= play_pos then
 timesig_num = ts_num
 timesig_denom = ts_denom
 marker_timepos = timepos
 break
 end
 end
 else
 local ts_retval, ts_bpm, ts_bpi = r.GetProjectTimeSignature2(0)
 if ts_retval and ts_bpi then
 timesig_num = ts_bpi
 timesig_denom = 4
 end
 end
 
 if not timesig_num or timesig_num <= 0 then
 timesig_num = 4
 end
 
 local beats_per_measure = math.floor(timesig_num)
 
 local marker_retval, marker_measures, marker_cml, marker_fullbeats, marker_cdenom = r.TimeMap2_timeToBeats(0, marker_timepos)
 
 local current_beat = math.floor(fullbeats)
 local beat_fraction = fullbeats - current_beat
 
 local beats_since_marker = fullbeats - marker_fullbeats
 local beat_in_measure_zero_based = math.floor(beats_since_marker) % beats_per_measure
 local beat_in_measure = beat_in_measure_zero_based + 1
 
 visual_metronome.beat_position = beat_fraction
 visual_metronome.current_beat_in_measure = beat_in_measure
 
 if not visual_metronome.last_beat_number then
 visual_metronome.last_beat_number = -1
 end
 
 if current_beat ~= visual_metronome.last_beat_number then
 visual_metronome.beat_flash = 1.0
 
 if beat_in_measure == 1 then
 visual_metronome.downbeat_flash = 1.0
 end
 
 visual_metronome.last_beat_number = current_beat
 end
 end
 
 visual_metronome.beat_flash = math.max(0, visual_metronome.beat_flash - ((settings.visual_metronome_fade_speed or 8.0) * (1/60)))
 visual_metronome.downbeat_flash = math.max(0, visual_metronome.downbeat_flash - ((settings.visual_metronome_fade_speed or 8.0) * (1/60)))
end

function RenderVisualMetronome(main_window_width, main_window_height)
 if not settings.show_visual_metronome then return end
 
 UpdateVisualMetronome()
 
 local x = settings.visual_metronome_x_px and ScalePosX(settings.visual_metronome_x_px, main_window_width, settings) or ((settings.visual_metronome_x or 0.85) * main_window_width)
 local y = settings.visual_metronome_y_px and ScalePosY(settings.visual_metronome_y_px, main_window_height, settings) or ((settings.visual_metronome_y or 0.15) * main_window_height)
 
 r.ImGui_SetCursorPosX(ctx, x)
 r.ImGui_SetCursorPosY(ctx, y)
 
 local size = settings.visual_metronome_size or 40
 r.ImGui_InvisibleButton(ctx, "##VisualMetronome", size, size)
 StoreElementRect("visual_metronome")
 
 if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Left()) then
  r.Main_OnCommand(40364, 0)
 end
 
 if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
  r.Main_OnCommand(40363, 0)
 end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local center_x, center_y = r.ImGui_GetItemRectMin(ctx)
 center_x = center_x + size * 0.5
 center_y = center_y + size * 0.5
 local radius = size * 0.4
 
 local bg_color = settings.visual_metronome_color_off or 0x808080FF
 r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, bg_color)
 
 local metronome_enabled = r.GetToggleCommandState(40364) == 1
 if metronome_enabled then
  local indicator_radius = size * 0.08
  local indicator_x = center_x + radius * 0.7
  local indicator_y = center_y - radius * 0.7
  local indicator_color = 0x00FF00FF 
  r.ImGui_DrawList_AddCircleFilled(draw_list, indicator_x, indicator_y, indicator_radius, indicator_color)
 end
 
 if settings.visual_metronome_show_beat_flash then
 local flash_intensity = math.max(visual_metronome.beat_flash, visual_metronome.downbeat_flash)
 if flash_intensity > 0.1 then
 local is_offbeat = visual_metronome.current_beat_in_measure == 1
 local flash_color = is_offbeat and (settings.visual_metronome_color_offbeat or 0xFF0000FF) or (settings.visual_metronome_color_beat or 0x00FF00FF)
 
 r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, flash_color)
 end
 end
 
 if settings.visual_metronome_show_beat_numbers and visual_metronome.current_beat_in_measure > 0 then
 local beat_text = tostring(visual_metronome.current_beat_in_measure)
 local text_size = r.ImGui_CalcTextSize(ctx, beat_text)
 local text_x = center_x - text_size * 0.5
 local text_y = center_y - r.ImGui_GetFontSize(ctx) * 0.5
 
 local text_color = 0xFFFFFFFF
 if visual_metronome.downbeat_flash > 0.1 then
 text_color = 0x000000FF
 elseif visual_metronome.beat_flash > 0.1 then
 text_color = 0x000000FF
 end
 
 r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, beat_text)
 end
 
 if settings.visual_metronome_show_position_ring and visual_metronome.beat_position > 0 then
 local ring_radius = radius + 6
 local arc_start = -math.pi * 0.5
 local arc_end = arc_start + (visual_metronome.beat_position * 2 * math.pi)
 
 r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, ring_radius, arc_start, arc_end, 32)
 r.ImGui_DrawList_PathStroke(draw_list, settings.visual_metronome_color_ring or 0xFFFFFFFF, 0, settings.visual_metronome_ring_thickness or 3)
 end


end

function RenderHLines(main_window_width, main_window_height)
 if not settings.h_lines or #settings.h_lines == 0 then return end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local wx, wy = r.ImGui_GetWindowPos(ctx)
 
 for _, line in ipairs(settings.h_lines) do
  if line.visible then
   local x_start = line.x_px or (line.x or 0) * main_window_width
   local y = line.y_px or (line.y or 0.5) * main_window_height
   local length = line.length_px or (line.length or 1.0) * main_window_width
   
   local x1 = wx + x_start
   local x2 = wx + x_start + length
   local y1 = wy + y
   local color = line.color or 0x888888FF
   local thickness = line.thickness or 1
   
   r.ImGui_DrawList_AddLine(draw_list, x1, y1, x2, y1, color, thickness)
  end
 end
end

function RenderVLines(main_window_width, main_window_height)
 if not settings.v_lines or #settings.v_lines == 0 then return end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local wx, wy = r.ImGui_GetWindowPos(ctx)
 
 for _, line in ipairs(settings.v_lines) do
  if line.visible then
   local x = line.x_px or (line.x or 0.5) * main_window_width
   local y_start = line.y_px or (line.y or 0) * main_window_height
   local length = line.length_px or (line.length or 1.0) * main_window_height
   
   local x1 = wx + x
   local y1 = wy + y_start
   local y2 = wy + y_start + length
   local color = line.color or 0x888888FF
   local thickness = line.thickness or 1
   
   r.ImGui_DrawList_AddLine(draw_list, x1, y1, x1, y2, color, thickness)
  end
 end
end

LoadLastUsedPreset()

function SetColorAlpha(color, alpha)
 local r = (color >> 24) & 0xFF
 local g = (color >> 16) & 0xFF
 local b = (color >> 8) & 0xFF
 return (r << 24) | (g << 16) | (b << 8) | (alpha & 0xFF)
end

function GetButtonColorWithTransparency(color)
 if settings.use_transparent_buttons and color then
  local alpha = settings.transparent_button_opacity or 0
  return SetColorAlpha(color, alpha)
 end
 return color
end

local background_image_cache = nil
local background_image_path_cached = nil

function LoadBackgroundImage()
 local path = settings.background_image_path
 if not path or path == "" then 
  background_image_cache = nil
  background_image_path_cached = nil
  return nil 
 end
 
 if background_image_cache and background_image_path_cached == path then
  if r.ImGui_ValidatePtr(background_image_cache, 'ImGui_Image*') then
   return background_image_cache
  end
 end
 
 local ok, img = pcall(r.ImGui_CreateImage, path)
 if ok and img and r.ImGui_ValidatePtr(img, 'ImGui_Image*') then
  background_image_cache = img
  background_image_path_cached = path
  return img
 end
 
 background_image_cache = nil
 background_image_path_cached = nil
 return nil
end

function DrawBackgroundImage()
 if not settings.use_background_image then return end
 
 local img = LoadBackgroundImage()
 if not img then return end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local win_x, win_y = r.ImGui_GetWindowPos(ctx)
 local win_w, win_h = r.ImGui_GetWindowSize(ctx)
 
 local img_w, img_h = r.ImGui_Image_GetSize(img)
 if img_w == 0 or img_h == 0 then return end
 
 local mode = settings.background_image_mode or "fit_both"
 local opacity = settings.background_image_opacity or 1.0
 local scale = settings.background_image_scale or 1.0
 local alpha = math.floor(opacity * 255)
 local col = 0xFFFFFF00 | alpha
 
 local scaled_img_w = img_w * scale
 local scaled_img_h = img_h * scale
 
 if mode == "centered" then
  local x = win_x + (win_w - scaled_img_w) / 2
  local y = win_y + (win_h - scaled_img_h) / 2
  r.ImGui_DrawList_AddImage(draw_list, img, x, y, x + scaled_img_w, y + scaled_img_h, 0, 0, 1, 1, col)
  
 elseif mode == "repeat" then
  local cols = math.ceil(win_w / scaled_img_w)
  local rows = math.ceil(win_h / scaled_img_h)
  for row = 0, rows - 1 do
   for c = 0, cols - 1 do
    local x = win_x + c * scaled_img_w
    local y = win_y + row * scaled_img_h
    r.ImGui_DrawList_AddImage(draw_list, img, x, y, x + scaled_img_w, y + scaled_img_h, 0, 0, 1, 1, col)
   end
  end
  
 elseif mode == "fit_width" then
  local fit_scale = win_w / img_w * scale
  local new_h = img_h * fit_scale
  local new_w = img_w * fit_scale
  local x = win_x + (win_w - new_w) / 2
  local y = win_y + (win_h - new_h) / 2
  r.ImGui_DrawList_AddImage(draw_list, img, x, y, x + new_w, y + new_h, 0, 0, 1, 1, col)
  
 elseif mode == "fit_height" then
  local fit_scale = win_h / img_h * scale
  local new_w = img_w * fit_scale
  local new_h = img_h * fit_scale
  local x = win_x + (win_w - new_w) / 2
  local y = win_y + (win_h - new_h) / 2
  r.ImGui_DrawList_AddImage(draw_list, img, x, y, x + new_w, y + new_h, 0, 0, 1, 1, col)
  
 elseif mode == "fit_both" then
  local fit_scale_w = win_w / img_w
  local fit_scale_h = win_h / img_h
  local fit_scale = math.min(fit_scale_w, fit_scale_h) * scale
  local new_w = img_w * fit_scale
  local new_h = img_h * fit_scale
  local x = win_x + (win_w - new_w) / 2
  local y = win_y + (win_h - new_h) / 2
  r.ImGui_DrawList_AddImage(draw_list, img, x, y, x + new_w, y + new_h, 0, 0, 1, 1, col)
 end
end

function DrawGradientBackground()
 if not settings.use_gradient_background then return end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local win_x, win_y = r.ImGui_GetWindowPos(ctx)
 local win_w, win_h = r.ImGui_GetWindowSize(ctx)
 
 local color_top = settings.gradient_color_top or 0x1A1A1AFF
 local color_middle = settings.gradient_color_middle or 0x0D0D0DFF
 local color_bottom = settings.gradient_color_bottom or 0x000000FF
 
 local mid_y = win_y + (win_h * 0.5)
 
 r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, 
  win_x, win_y, 
  win_x + win_w, mid_y, 
  color_top, color_top, 
  color_middle, color_middle)
 
 r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, 
  win_x, mid_y, 
  win_x + win_w, win_y + win_h, 
  color_middle, color_middle, 
  color_bottom, color_bottom)
end


local tab_rename_popup = {
    open = false,
    tab_idx = nil,
    new_name = ""
}

local function GetNextTabId()
    local max_id = 0
    for _, tab in ipairs(settings.tabs or {}) do
        if tab.id > max_id then max_id = tab.id end
    end
    return max_id + 1
end

local function SaveTabsToExtState()
    local themed = TransportThemeRestore() -- the tab colours stored are the user's own
    local tabs_data = {
        tabs = settings.tabs or {},
        active_tab = settings.active_tab or 1,
        show_tabs = settings.show_tabs or false,
        tabs_collapsed = settings.tabs_collapsed or true,
        tabs_expand_window = settings.tabs_expand_window or false,
        tabs_always_expanded = settings.tabs_always_expanded or false,
        tab_bar_height = settings.tab_bar_height or 22,
        tab_toggle_size = settings.tab_toggle_size or 16,
        tab_bar_color = settings.tab_bar_color or 0x2A2A2AFF,
        tab_color = settings.tab_color or 0x3A3A3AFF,
        tab_active_color = settings.tab_active_color or 0x4A4A4AFF,
        tab_hover_color = settings.tab_hover_color or 0x5A5A5AFF,
        tab_text_color = settings.tab_text_color or 0xFFFFFFFF,
        tab_text_hover_color = settings.tab_text_hover_color,
        tab_text_active_color = settings.tab_text_active_color,
        tab_font_name = settings.tab_font_name or "Arial",
        tab_font_size = settings.tab_font_size or 13,
        tab_font_style = settings.tab_font_style or 1,
        tab_rounding = settings.tab_rounding or 4,
        tab_border_size = settings.tab_border_size or 0,
        tab_border_color = settings.tab_border_color or 0x555555FF,
    }
    local tabs_json = json.encode(tabs_data)
    r.SetExtState("TK_TRANSPORT", "tabs_config" .. (instance_suffix or ""), tabs_json, true)
    if themed then TransportThemeApply() end
end

local function LoadTabsFromExtState()
    TransportThemeRestore()
    local tabs_json = r.GetExtState("TK_TRANSPORT", "tabs_config" .. (instance_suffix or ""))
    if tabs_json and tabs_json ~= "" then
        local success, tabs_data = pcall(json.decode, tabs_json)
        if success and tabs_data then
            settings.tabs = tabs_data.tabs or { { name = "Main", id = 1, transport_preset = "", button_preset = "" } }
            settings.active_tab = tabs_data.active_tab or 1
            settings.show_tabs = tabs_data.show_tabs or false
            settings.tabs_collapsed = tabs_data.tabs_collapsed
            if settings.tabs_collapsed == nil then settings.tabs_collapsed = true end
            settings.tabs_expand_window = tabs_data.tabs_expand_window or false
            settings.tabs_always_expanded = tabs_data.tabs_always_expanded or false
            if settings.tabs_always_expanded and settings.show_tabs then
                settings.tabs_collapsed = false
            end
            settings.tab_bar_height = tabs_data.tab_bar_height or 22
            settings.tab_toggle_size = tabs_data.tab_toggle_size or 16
            settings.tab_bar_color = tabs_data.tab_bar_color or 0x2A2A2AFF
            settings.tab_color = tabs_data.tab_color or 0x3A3A3AFF
            settings.tab_active_color = tabs_data.tab_active_color or 0x4A4A4AFF
            settings.tab_hover_color = tabs_data.tab_hover_color or 0x5A5A5AFF
            settings.tab_text_color = tabs_data.tab_text_color or 0xFFFFFFFF
            settings.tab_text_hover_color = tabs_data.tab_text_hover_color
            settings.tab_text_active_color = tabs_data.tab_text_active_color
            settings.tab_font_name = tabs_data.tab_font_name or "Arial"
            settings.tab_font_size = tabs_data.tab_font_size or 13
            settings.tab_font_style = tabs_data.tab_font_style or 1
            settings.tab_rounding = tabs_data.tab_rounding or 4
            settings.tab_border_size = tabs_data.tab_border_size or 0
            settings.tab_border_color = tabs_data.tab_border_color or 0x555555FF
            return true
        end
    end
    return false
end

local function SwitchToTab(tab_id)
    TransportThemeRestore() -- it keeps the tab colours it reads here
    local tabs = settings.tabs or {}
    local target_tab = nil
    for _, tab in ipairs(tabs) do
        if tab.id == tab_id then
            target_tab = tab
            break
        end
    end
    
    if not target_tab then return end
    
    local old_tabs = settings.tabs
    local old_tabs_collapsed = settings.tabs_collapsed
    local old_show_tabs = settings.show_tabs
    local old_tab_settings = {
        tab_bar_height = settings.tab_bar_height,
        tab_toggle_size = settings.tab_toggle_size,
        tab_bar_color = settings.tab_bar_color,
        tab_color = settings.tab_color,
        tab_active_color = settings.tab_active_color,
        tab_hover_color = settings.tab_hover_color,
        tab_text_color = settings.tab_text_color,
        tab_text_hover_color = settings.tab_text_hover_color,
        tab_text_active_color = settings.tab_text_active_color,
        tab_border_color = settings.tab_border_color,
        tab_font_size = settings.tab_font_size,
        tab_rounding = settings.tab_rounding,
        tab_border_size = settings.tab_border_size,
        tabs_expand_window = settings.tabs_expand_window,
    }
    
    if target_tab.transport_preset and target_tab.transport_preset ~= "" then
        LoadPreset(target_tab.transport_preset)
        preset_name = target_tab.transport_preset
        SaveLastUsedPreset(preset_name)
    end
    
    settings.tabs = old_tabs
    settings.tabs_collapsed = old_tabs_collapsed
    settings.show_tabs = old_show_tabs
    settings.active_tab = tab_id
    for k, v in pairs(old_tab_settings) do
        settings[k] = v
    end
    
    if not settings.tabs_expand_window then
        settings.tabs_collapsed = true
    end
    
    if target_tab.button_preset and target_tab.button_preset ~= "" then
        CustomButtons.LoadButtonPreset(target_tab.button_preset)
    end
    
    SaveTabsToExtState()
end

LoadTabsFromExtState()

local function RenderTabBar()
    if not settings.show_tabs then return 0 end
    
    local tab_height = settings.tab_bar_height or 22
    local toggle_size = settings.tab_toggle_size or 16
    local win_x, win_y = r.ImGui_GetWindowPos(ctx)
    local win_w = r.ImGui_GetWindowWidth(ctx)
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    
    if settings.tabs_collapsed then
        r.ImGui_SetCursorPos(ctx, 2, 2)
        
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), settings.tab_color or 0x3A3A3AFF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.tab_hover_color or 0x5A5A5AFF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.tab_active_color or 0x4A4A4AFF)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        
        if r.ImGui_Button(ctx, "v##tabtoggle", toggle_size, toggle_size) then
            settings.tabs_collapsed = false
            if settings.tabs_expand_window then
                local current_h = select(2, r.ImGui_GetWindowSize(ctx))
                local tab_h = settings.tab_bar_height or 22
                if window_state.last_base_window_height then
                    r.ImGui_SetWindowSize(ctx, win_w, window_state.last_base_window_height + tab_h)
                else
                    r.ImGui_SetWindowSize(ctx, win_w, current_h + tab_h)
                end
            end
            SaveTabsToExtState()
        end
        if r.ImGui_IsItemHovered(ctx) then
            local tabs = settings.tabs or { { name = "Main", id = 1 } }
            local active_tab_name = "Main"
            for _, tab in ipairs(tabs) do
                if tab.id == (settings.active_tab or 1) then
                    active_tab_name = tab.name
                    break
                end
            end
            r.ImGui_SetTooltip(ctx, "Show tabs\nActive: " .. active_tab_name)
        end
        
        r.ImGui_PopStyleVar(ctx)
        r.ImGui_PopStyleColor(ctx, 3)
        
        return 0
    end
    
    r.ImGui_DrawList_AddRectFilled(draw_list, win_x, win_y, win_x + win_w, win_y + tab_height, settings.tab_bar_color or 0x2A2A2AFF)
    
    local hide_toggle = settings.tabs_always_expanded
    local start_x = hide_toggle and 4 or 4
    
    if not hide_toggle then
        r.ImGui_SetCursorPos(ctx, 4, 2)
        
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.tab_hover_color or 0x5A5A5AFF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.tab_active_color or 0x4A4A4AFF)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 3)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 2, 2)
        
        if r.ImGui_Button(ctx, "^##tabtoggle", toggle_size, tab_height - 4) then
            settings.tabs_collapsed = true
            local current_h = select(2, r.ImGui_GetWindowSize(ctx))
            if settings.tabs_expand_window and window_state.last_base_window_height then
                r.ImGui_SetWindowSize(ctx, win_w, window_state.last_base_window_height)
            else
                r.ImGui_SetWindowSize(ctx, win_w, current_h - tab_height)
            end
            SaveTabsToExtState()
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Hide tabs")
        end
        
        r.ImGui_PopStyleVar(ctx, 2)
        r.ImGui_PopStyleColor(ctx, 3)
        
        r.ImGui_SameLine(ctx, 0, 4)
    else
        r.ImGui_SetCursorPos(ctx, 4, 2)
    end
    
    local tabs = settings.tabs or { { name = "Main", id = 1 } }
    local active_tab = settings.active_tab or 1
    
    local tab_changed = false
    local delete_tab_idx = nil
    
    for i, tab in ipairs(tabs) do
        local is_active = (tab.id == active_tab)
        local tab_color = is_active and (settings.tab_active_color or 0x4A4A4AFF) or (settings.tab_color or 0x3A3A3AFF)
        
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), tab_color)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.tab_hover_color or 0x5A5A5AFF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.tab_active_color or 0x4A4A4AFF)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0x00000000)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.tab_border_color or 0x555555FF)
        
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.tab_rounding or 4)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 8, 2)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), settings.tab_border_size or 0)
        
        local tab_font_size = settings.tab_font_size or 13
        r.ImGui_PushFont(ctx, font_tab, tab_font_size)
        
        local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_Button(ctx, tab.name .. "##tab" .. tab.id, 0, tab_height - 4) then
            if tab.id ~= active_tab then
                SwitchToTab(tab.id)
                tab_changed = true
            end
        end
        local btn_w, btn_h = r.ImGui_GetItemRectSize(ctx)
        local tab_hovered = r.ImGui_IsItemHovered(ctx)
        local tab_clicked = r.ImGui_IsItemActive(ctx)
        
        local tab_text_col = settings.tab_text_color or 0xFFFFFFFF
        if tab_clicked then
            tab_text_col = settings.tab_text_active_color or settings.tab_text_color or 0xFFFFFFFF
        elseif tab_hovered then
            tab_text_col = settings.tab_text_hover_color or settings.tab_text_color or 0xFFFFFFFF
        elseif is_active then
            tab_text_col = settings.tab_text_active_color or settings.tab_text_color or 0xFFFFFFFF
        end
        
        local draw_list = r.ImGui_GetWindowDrawList(ctx)
        local text_w, text_h = r.ImGui_CalcTextSize(ctx, tab.name)
        local text_x = btn_x + (btn_w - text_w) / 2
        local text_y = btn_y + (btn_h - text_h) / 2
        r.ImGui_DrawList_AddTextEx(draw_list, font_tab, tab_font_size, text_x, text_y, tab_text_col, tab.name)
        
        r.ImGui_PopFont(ctx)
        
        if r.ImGui_IsItemClicked(ctx, 1) then
            r.ImGui_OpenPopup(ctx, "TabContextMenu##" .. tab.id)
        end
        
        if r.ImGui_BeginPopup(ctx, "TabContextMenu##" .. tab.id) then
            if r.ImGui_MenuItem(ctx, "Rename") then
                tab_rename_popup.open = true
                tab_rename_popup.tab_idx = i
                tab_rename_popup.new_name = tab.name
            end
            if #tabs > 1 then
                if r.ImGui_MenuItem(ctx, "Delete") then
                    delete_tab_idx = i
                end
            end
            r.ImGui_EndPopup(ctx)
        end
        
        r.ImGui_PopStyleVar(ctx, 3)
        r.ImGui_PopStyleColor(ctx, 5)
        
        r.ImGui_SameLine(ctx, 0, 4)
    end
    
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.tab_hover_color or 0x5A5A5AFF)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.tab_active_color or 0x4A4A4AFF)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 6, 2)
    
    if r.ImGui_Button(ctx, "+##addtab", 0, tab_height - 4) then
        local new_id = GetNextTabId()
        table.insert(settings.tabs, { name = "Tab " .. new_id, id = new_id, transport_preset = "", button_preset = "" })
        settings.active_tab = new_id
        SaveTabsToExtState()
    end
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Add new tab")
    end
    
    r.ImGui_PopStyleVar(ctx, 2)
    r.ImGui_PopStyleColor(ctx, 3)
    
    if delete_tab_idx then
        local deleted_tab = tabs[delete_tab_idx]
        table.remove(settings.tabs, delete_tab_idx)
        if settings.active_tab == deleted_tab.id then
            settings.active_tab = settings.tabs[1].id
            SwitchToTab(settings.active_tab)
        end
        SaveTabsToExtState()
    end
    
    if tab_rename_popup.open then
        r.ImGui_OpenPopup(ctx, "RenameTabPopup")
        tab_rename_popup.open = false
    end
    
    if r.ImGui_BeginPopupModal(ctx, "RenameTabPopup", nil, r.ImGui_WindowFlags_AlwaysAutoResize()) then
        r.ImGui_Text(ctx, "New name:")
        r.ImGui_SetNextItemWidth(ctx, 150)
        local rv, new_name = r.ImGui_InputText(ctx, "##renametab", tab_rename_popup.new_name)
        if rv then tab_rename_popup.new_name = new_name end
        
        if r.ImGui_Button(ctx, "OK", 60, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter()) then
            if tab_rename_popup.tab_idx and settings.tabs[tab_rename_popup.tab_idx] then
                settings.tabs[tab_rename_popup.tab_idx].name = tab_rename_popup.new_name
                SaveTabsToExtState()
                SaveSettings()
            end
            r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "Cancel", 60, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
            r.ImGui_CloseCurrentPopup(ctx)
        end
        r.ImGui_EndPopup(ctx)
    end
    
    return tab_height
end


function SetStyle()
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), settings.window_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.frame_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 4, 2)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), settings.popup_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), settings.grab_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabMinSize(), settings.grab_min_size)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), settings.border_size)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), settings.button_border_size)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.frame_bg)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), settings.frame_bg_hovered)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), settings.frame_bg_active)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), settings.slider_grab)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), settings.slider_grab_active)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_CheckMark(), settings.check_mark)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), settings.button_normal)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.button_hovered)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.button_active)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.border)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.text_normal)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), settings.background)
end

function SetTransportStyle()
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), settings.transport_window_rounding or settings.window_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.frame_rounding) 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 4, 2)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), settings.transport_popup_rounding or settings.popup_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), settings.grab_rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabMinSize(), settings.grab_min_size) 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 0) 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), settings.button_border_size)
 
 local use_transparent_bg = settings.use_gradient_background or (settings.use_background_image and not settings.background_image_keep_bg_color)
 local bg_color = use_transparent_bg and 0x00000000 or (settings.transport_background or settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), bg_color)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.border) 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), settings.transport_popup_bg or settings.background)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.frame_bg)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), settings.frame_bg_hovered)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), settings.frame_bg_active)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), settings.slider_grab)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), settings.slider_grab_active)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_CheckMark(), settings.check_mark)
 
 local button_normal_color = settings.button_normal
 local button_hovered_color = settings.button_hovered
 local button_active_color = settings.button_active
 
 if settings.use_transparent_buttons then
  local alpha = settings.transparent_button_opacity or 0
  button_normal_color = SetColorAlpha(settings.button_normal, alpha)
  button_hovered_color = SetColorAlpha(settings.button_hovered, alpha)
  button_active_color = SetColorAlpha(settings.button_active, alpha)
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), button_normal_color)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), button_hovered_color)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), button_active_color)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.text_normal)
end

function PushTransportPopupStyling(ctx, settings)
 if not ctx then ctx = _G.ctx end
 if not settings then settings = _G.settings end
 if not ctx then return 0, false, nil end 
 if not settings then return 0, false, nil end 
 if not font_cache then font_cache = {} end
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), settings.transport_popup_bg or settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.transport_popup_text or settings.text_normal)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.transport_border or settings.border)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), settings.transport_popup_bg or settings.background)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), settings.transport_popup_hover or 0x555555FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), settings.transport_popup_hover or 0x666666FF)
 local popup_font = nil
 if settings.transport_popup_font_name and settings.transport_popup_font_size then
 local cache_key = settings.transport_popup_font_name .. "_" .. settings.transport_popup_font_size
 popup_font = font_cache[cache_key]
 if not popup_font then
 popup_font = r.ImGui_CreateFont(settings.transport_popup_font_name, settings.transport_popup_font_size)
 if popup_font then
 r.ImGui_Attach(ctx, popup_font)
 font_cache[cache_key] = popup_font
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

function PopTransportPopupStyling(...)
 local arg1, arg2, arg3, arg4 = ...
 if type(arg1) == "number" then
  local color_count = arg1
  if font_popup then r.ImGui_PopFont(ctx) end
  r.ImGui_PopStyleColor(ctx, color_count or 6)
 else
  local ctx, color_count, font_pushed, popup_font = arg1, arg2, arg3, arg4
  if font_pushed then r.ImGui_PopFont(ctx) end
  r.ImGui_PopStyleColor(ctx, color_count or 6)
 end
end

function SetTransportPopupStyle()
 return PushTransportPopupStyling(ctx, settings)
end

function PopTransportPopupStyle()
 PopTransportPopupStyling(6)
end

-- General pages of the Settings window (were inline in ShowSettings).
-- Same keys, defaults and side effects as before the redesign.

local function SettingsTip(tip)
 if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end
end

function ShowBaseStyleSettings(ctx, main_window_width, main_window_height)
 local rv
 local flags = r.ImGui_ColorEditFlags_NoInputs()
 SettingsUI.page_title(ctx, "Base style", "The transport window itself")

 if SettingsUI.begin_card(ctx, "TK Theme", "base_tk_theme") then
  if SettingsCheckRow("Follow TK Theme", "follow_tk_theme", settings.follow_tk_theme or false,
   "Draw the transport in the colours of the loaded TK Theme, accent included. Your own colours are kept and come back when you switch this off", false) then
   MarkTransportPresetChanged()
  end
  if settings.follow_tk_theme then
   if TransportThemePalette() then
    SettingsUI.hint(ctx, "Following TK Theme: the window, tabs, text, transport buttons and every component take its colours, so the colours set on those pages are not used now (see-through stays see-through). Image sets, the colour picker's swatches, region colours and the drawn lines keep their own; custom buttons follow their own choice below.")
   else
    SettingsUI.hint(ctx, "No TK Theme is loaded: the transport uses your own colours until one is.")
   end
   -- custom buttons: each has its own choice (Properties > Colours > TK Theme); nil = Tinted
   local count = { 0, 0, 0 }
   for _, b in ipairs(CustomButtons.buttons or {}) do
    local i = b.theme_colours == "theme" and 2 or (b.theme_colours == "own" and 3 or 1)
    count[i] = count[i] + 1
   end
   SettingsUI.row(ctx, "Custom buttons", "Tinted: each button's own colours drawn toward the theme, so it stays recognisable\nTheme: the theme's colours\nOwn: the button's own colours\nEach button can also be set on its own: Buttons tab > Properties > Colours > TK Theme")
   SettingsUI.text(ctx, "text", string.format("%d tinted, %d theme, %d own", count[1], count[2], count[3]))
   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   local labels, values = { "All tinted", "All theme", "All own" }, { false, "theme", "own" }
   for i = 1, 3 do
    if i > 1 then r.ImGui_SameLine(ctx) end
    if r.ImGui_Button(ctx, labels[i] .. "##tk_theme_all" .. i) then
     local total = count[1] + count[2] + count[3]
     local answer = r.ShowMessageBox(string.format(
      "Set all %d custom buttons of the loaded button preset to %s?\n\nTheir own colours are not changed. Use Resave or Save all to keep it in the button preset.",
      total, ({ "Tinted", "Theme", "Own" })[i]), "TK Transport", 4)
     if answer == 6 then
      for _, b in ipairs(CustomButtons.buttons or {}) do b.theme_colours = values[i] or nil end
      CustomButtons.SaveCurrentButtons()
      if ButtonEditor.MarkUnsavedChanges then ButtonEditor.MarkUnsavedChanges() end
     end
    end
   end
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Window", "base_window") then
  SettingsUI.row(ctx, "Rounding", nil, { { "transport_window_rounding" } })
  rv, settings.transport_window_rounding = r.ImGui_SliderDouble(ctx, "##WindowRounding", settings.transport_window_rounding or settings.window_rounding or 0.0, 0.0, 20.0)
  if rv then MarkTransportPresetChanged() end

  SettingsUI.row(ctx, "Border size", nil, { { "transport_border_size" } })
  rv, settings.transport_border_size = r.ImGui_SliderDouble(ctx, "##BorderSize", settings.transport_border_size or settings.border_size or 0.0, 0.0, 5.0)
  if rv then MarkTransportPresetChanged() end

  SettingsUI.row(ctx, "Colours")
  local bg_current = settings.transport_background or settings.background
  local rv_bg, new_bg = r.ImGui_ColorEdit4(ctx, "##WindowBackground", bg_current, flags)
  if rv_bg then settings.transport_background = new_bg; MarkTransportPresetChanged() end
  SettingsUI.after(ctx, "Background", 5)
  r.ImGui_SameLine(ctx, 0, 14)
  local border_current = settings.transport_border or settings.border
  local rv_border, new_border = r.ImGui_ColorEdit4(ctx, "##WindowBorder", border_current, flags)
  if rv_border then settings.transport_border = new_border; MarkTransportPresetChanged() end
  SettingsUI.after(ctx, "Border", 5)

  SettingsUI.row(ctx, "Opacity")
  local rv_alpha, new_alpha = r.ImGui_SliderDouble(ctx, "##WindowAlpha", settings.window_alpha or 1.0, 0.0, 1.0, "%.2f")
  if rv_alpha then
   settings.window_alpha = new_alpha
   MarkTransportPresetChanged()
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Gradient background", "base_gradient") then
  SettingsUI.row(ctx, "Gradient")
  local rv_gradient = r.ImGui_Checkbox(ctx, "##use_gradient", settings.use_gradient_background or false)
  if rv_gradient then
   settings.use_gradient_background = not settings.use_gradient_background
   MarkTransportPresetChanged()
  end
  if settings.use_gradient_background then
   SettingsUI.row(ctx, "Colours")
   local rv_top, new_top = r.ImGui_ColorEdit4(ctx, "##GradTop", settings.gradient_color_top or 0x1A1A1AFF, flags)
   if rv_top then
    settings.gradient_color_top = new_top
    MarkTransportPresetChanged()
   end
   SettingsUI.after(ctx, "Top", 5)
   r.ImGui_SameLine(ctx, 0, 14)
   local rv_middle, new_middle = r.ImGui_ColorEdit4(ctx, "##GradMiddle", settings.gradient_color_middle or 0x0D0D0DFF, flags)
   if rv_middle then
    settings.gradient_color_middle = new_middle
    MarkTransportPresetChanged()
   end
   SettingsUI.after(ctx, "Middle", 5)
   r.ImGui_SameLine(ctx, 0, 14)
   local rv_bottom, new_bottom = r.ImGui_ColorEdit4(ctx, "##GradBottom", settings.gradient_color_bottom or 0x000000FF, flags)
   if rv_bottom then
    settings.gradient_color_bottom = new_bottom
    MarkTransportPresetChanged()
   end
   SettingsUI.after(ctx, "Bottom", 5)
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Background image", "base_image") then
  SettingsUI.row(ctx, "Image")
  local rv_bg_image = r.ImGui_Checkbox(ctx, "##use_bg_image", settings.use_background_image or false)
  if rv_bg_image then
   settings.use_background_image = not settings.use_background_image
   MarkTransportPresetChanged()
  end
  if settings.use_background_image then
   r.ImGui_SameLine(ctx, 0, 10)
   if r.ImGui_Button(ctx, "Select##BgImage") then
    ButtonEditor.OnBackgroundImageSelected = function(path)
     settings.background_image_path = path
     background_image_cache = nil
     MarkTransportPresetChanged()
    end
    ButtonEditor.OpenBackgroundImageBrowser()
   end
   if settings.background_image_path and settings.background_image_path ~= "" then
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "X##ClearBgImage") then
     settings.background_image_path = ""
     background_image_cache = nil
     MarkTransportPresetChanged()
    end
    if settings.background_image_path ~= "" then
     local filename = settings.background_image_path:match("([^/\\]+)$") or settings.background_image_path
     SettingsUI.hint(ctx, filename)
    end
   end

   SettingsUI.row(ctx, "Fit")
   local mode_names = {"Centered", "Repeat", "Fit Width", "Fit Height", "Fit Both"}
   local mode_values = {"centered", "repeat", "fit_width", "fit_height", "fit_both"}
   local current_mode = settings.background_image_mode or "fit_both"
   local current_idx = 1
   for i, v in ipairs(mode_values) do
    if v == current_mode then current_idx = i break end
   end
   if r.ImGui_BeginCombo(ctx, "##BgImageMode", mode_names[current_idx]) then
    for i, name in ipairs(mode_names) do
     local is_selected = (mode_values[i] == current_mode)
     if r.ImGui_Selectable(ctx, name, is_selected) then
      settings.background_image_mode = mode_values[i]
      MarkTransportPresetChanged()
     end
    end
    r.ImGui_EndCombo(ctx)
   end

   SettingsUI.row(ctx, "Opacity")
   local rv_opacity, new_opacity = r.ImGui_SliderDouble(ctx, "##BgImageOpacity", settings.background_image_opacity or 1.0, 0.0, 1.0, "%.2f")
   if rv_opacity then
    settings.background_image_opacity = new_opacity
    MarkTransportPresetChanged()
   end

   SettingsUI.row(ctx, "Scale")
   local rv_scale, new_scale = r.ImGui_SliderDouble(ctx, "##BgImageScale", settings.background_image_scale or 1.0, 0.1, 3.0, "%.2f")
   if rv_scale then
    settings.background_image_scale = new_scale
    MarkTransportPresetChanged()
   end

   SettingsUI.row(ctx, "Keep background colour")
   local rv_keep_bg = r.ImGui_Checkbox(ctx, "##KeepBG", settings.background_image_keep_bg_color ~= false)
   if rv_keep_bg then
    settings.background_image_keep_bg_color = not settings.background_image_keep_bg_color
    MarkTransportPresetChanged()
   end
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Popups", "base_popups") then
  SettingsUI.row(ctx, "Rounding", nil, { { "transport_popup_rounding" } })
  rv, settings.transport_popup_rounding = r.ImGui_SliderDouble(ctx, "##PopupRounding", settings.transport_popup_rounding or settings.popup_rounding or 0.0, 0.0, 20.0)
  if rv then MarkTransportPresetChanged() end

  local w = SettingsUI.row(ctx, "Font")
  r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 52))
  DrawFontComboWithSystemFonts(
   ctx, "##PopupFont",
   settings.transport_popup_font_name or settings.current_font,
   settings.use_system_fonts,
   function(new_font) settings.transport_popup_font_name = new_font; RebuildSectionFonts(); MarkTransportPresetChanged() end,
   function(new_val) settings.use_system_fonts = new_val end
  )

  SettingsUI.row(ctx, "Font size")
  local current_popup_size_index = 0
  for i, size in ipairs(text_sizes) do
   if size == (settings.transport_popup_font_size or settings.font_size) then
    current_popup_size_index = i - 1
    break
   end
  end
  local size_strings = {}
  for _, size in ipairs(text_sizes) do
   table.insert(size_strings, tostring(size))
  end
  rv, current_popup_size_index = r.ImGui_Combo(ctx, "##PopupFontSize", current_popup_size_index, table.concat(size_strings, '\0') .. '\0')
  if rv then
   settings.transport_popup_font_size = text_sizes[current_popup_size_index + 1]
   RebuildSectionFonts()
   MarkTransportPresetChanged()
  end

  SettingsUI.row(ctx, "Font style")
  local current_popup_style = settings.transport_popup_font_style or 1
  local current_popup_style_name = font_styles[current_popup_style] and font_styles[current_popup_style].name or "Regular"
  if r.ImGui_BeginCombo(ctx, "##PopupFontStyle", current_popup_style_name) then
   for i, style in ipairs(font_styles) do
    if r.ImGui_Selectable(ctx, style.name, i == current_popup_style) then
     settings.transport_popup_font_style = i
     RebuildSectionFonts()
     MarkTransportPresetChanged()
    end
   end
   r.ImGui_EndCombo(ctx)
  end

  SettingsUI.row(ctx, "Colours")
  local popup_bg_current = settings.transport_popup_bg or settings.background
  local rv_popup_bg, new_popup_bg = r.ImGui_ColorEdit4(ctx, "##PopupBackground", popup_bg_current, flags)
  if rv_popup_bg then settings.transport_popup_bg = new_popup_bg; MarkTransportPresetChanged() end
  SettingsUI.after(ctx, "Background", 5)
  r.ImGui_SameLine(ctx, 0, 14)
  local popup_text_current = settings.transport_popup_text or settings.text_normal
  local rv_popup_text, new_popup_text = r.ImGui_ColorEdit4(ctx, "##PopupText", popup_text_current, flags)
  if rv_popup_text then settings.transport_popup_text = new_popup_text; MarkTransportPresetChanged() end
  SettingsUI.after(ctx, "Text", 5)
  r.ImGui_SameLine(ctx, 0, 14)
  local popup_hover_current = settings.transport_popup_hover or 0x555555FF
  local rv_popup_hover, new_popup_hover = r.ImGui_ColorEdit4(ctx, "##PopupHover", popup_hover_current, flags)
  if rv_popup_hover then settings.transport_popup_hover = new_popup_hover; MarkTransportPresetChanged() end
  SettingsUI.after(ctx, "Hover", 5)
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Button backgrounds", "base_transparent") then
  SettingsUI.row(ctx, "See-through")
  local rv_transparent = r.ImGui_Checkbox(ctx, "##use_transparent", settings.use_transparent_buttons or false)
  if rv_transparent then
   settings.use_transparent_buttons = not settings.use_transparent_buttons
   MarkTransportPresetChanged()
  end
  -- the opacity is also used by custom buttons set to See-through, so it is always shown
  SettingsUI.row(ctx, "Opacity", "0 = fully see-through, 255 = the full colour")
  local rv_opacity, new_opacity = r.ImGui_SliderInt(ctx, "##ButtonOpacity", settings.transparent_button_opacity or 0, 0, 255, "%d")
  if rv_opacity then
   settings.transparent_button_opacity = new_opacity
   MarkTransportPresetChanged()
  end
  SettingsUI.hint(ctx, "See-through applies to the Tempo, Time signature, Tap tempo, ENV and Time selection buttons, to the transport window's own button colours, and to custom buttons set to Follow. Play, Stop and the other transport buttons keep their colours. The opacity is also used by custom buttons set to See-through.")

  -- how the custom buttons of the loaded button preset are set
  local follow, solid, see = 0, 0, 0
  for _, b in ipairs(CustomButtons.buttons or {}) do
   if not b.image_only then
    if b.invisible_bg == nil then
     follow = follow + 1
    elseif b.invisible_bg then
     see = see + 1
    else
     solid = solid + 1
    end
   end
  end
  SettingsUI.row(ctx, "Custom buttons")
  SettingsUI.text(ctx, "text", string.format("%d follow this, %d see-through, %d solid", follow, see, solid))
  if solid + see > 0 then
   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   if r.ImGui_Button(ctx, "Let all custom buttons follow this") then
    local answer = r.ShowMessageBox(string.format(
     "Set the %d custom buttons with their own background choice back to Follow?\n\nThey then follow the See-through setting above. This changes the buttons of the loaded button preset: use Resave or Save all to keep it.",
     solid + see), "TK Transport", 4)
    if answer == 6 then
     for _, b in ipairs(CustomButtons.buttons) do
      if not b.image_only then b.invisible_bg = nil end
     end
     CustomButtons.SaveCurrentButtons()
     if ButtonEditor.MarkUnsavedChanges then ButtonEditor.MarkUnsavedChanges() end
    end
   end
   if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Each custom button can also be set on its own: Buttons tab > Properties > Colours > Background")
   end
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Custom buttons offset", "base_offset") then
  SettingsUI.note(ctx, "Moves all custom buttons together. Saved in the transport preset.")
  r.ImGui_Dummy(ctx, 0, 2)
  local old_x = settings.custom_buttons_x_offset_px
  local old_y = settings.custom_buttons_y_offset_px
  SettingsPositionRows('custom_buttons_x_offset', 'custom_buttons_y_offset', main_window_width, main_window_height)
  if settings.custom_buttons_x_offset_px ~= old_x or settings.custom_buttons_y_offset_px ~= old_y then
   MarkTransportPresetChanged()
  end
  r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
  if r.ImGui_Button(ctx, "Reset Offset") then
   settings.custom_buttons_x_offset = 0.0
   settings.custom_buttons_y_offset = 0.0
   settings.custom_buttons_x_offset_px = 0
   settings.custom_buttons_y_offset_px = 0
   MarkTransportPresetChanged()
  end
  SettingsUI.end_card(ctx)
 end
end

function ShowScalingSettings(ctx, main_window_width, main_window_height)
 local rv
 local changed_scaling = false
 local rvb
 SettingsUI.page_title(ctx, "Window", "Window behaviour, snapping, and how the layout follows its size")

 if SettingsUI.begin_card(ctx, "Window", "scale_window") then
  SettingsUI.row(ctx, "Lock size")
  rvb, settings.lock_window_size = r.ImGui_Checkbox(ctx, "##lock_size", settings.lock_window_size or false)
  if rvb then MarkTransportPresetChanged() end
  SettingsUI.row(ctx, "Lock position")
  rvb, settings.lock_window_position = r.ImGui_Checkbox(ctx, "##lock_position", settings.lock_window_position or false)
  if rvb then MarkTransportPresetChanged() end
  SettingsUI.row(ctx, "Always on top")
  rvb, settings.window_topmost = r.ImGui_Checkbox(ctx, "##topmost", settings.window_topmost ~= false)
  if rvb then MarkTransportPresetChanged() end
  SettingsUI.row(ctx, "Return keyboard", "After a click in the transport the keyboard goes back to REAPER, so your shortcuts keep working.\nText fields, menus and the Settings window keep the keyboard while you use them.")
  rvb, settings.return_keyboard = r.ImGui_Checkbox(ctx, "##return_keyboard", settings.return_keyboard ~= false)
  if rvb then MarkTransportPresetChanged() end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Snap", "scale_snap") then
  SettingsUI.row(ctx, "Snap to transport", "Positions this window on top of REAPER's transport bar.\nRequires js_ReaScriptAPI extension.")
  local snap_changed
  snap_changed, settings.snap_to_reaper_transport = r.ImGui_Checkbox(ctx, "##snap_transport", settings.snap_to_reaper_transport or false)
  SettingsTip("Positions this window on top of REAPER's transport bar.\nRequires js_ReaScriptAPI extension.")
  if snap_changed then
   MarkTransportPresetChanged()
   window_state.last_reaper_transport_x = nil
   window_state.last_reaper_transport_y = nil
   if settings.snap_to_reaper_transport then
    settings.snap_to_reaper_tcp = false
    settings.lock_window_position = true
    settings.lock_window_size = true
    window_state.window_name_suffix = "_snap"
    window_state.force_snap_position = true
    local transport_x, transport_y = GetReaperTransportPosition()
    if transport_x and transport_y then
     window_state.last_reaper_transport_x = transport_x
     window_state.last_reaper_transport_y = transport_y
    end
   else
    window_state.window_name_suffix = ""
   end
  end

  SettingsUI.row(ctx, "Snap to TCP", "Positions this window on top of REAPER's track control panel.\nRequires js_ReaScriptAPI extension.")
  local tcp_changed
  tcp_changed, settings.snap_to_reaper_tcp = r.ImGui_Checkbox(ctx, "##snap_tcp", settings.snap_to_reaper_tcp or false)
  SettingsTip("Positions this window on top of REAPER's track control panel.\nRequires js_ReaScriptAPI extension.")
  if tcp_changed then
   MarkTransportPresetChanged()
   window_state.last_reaper_tcp_x = nil
   window_state.last_reaper_tcp_y = nil
   if settings.snap_to_reaper_tcp then
    settings.snap_to_reaper_transport = false
    settings.lock_window_position = true
    settings.lock_window_size = true
    window_state.window_name_suffix = "_snap"
    window_state.force_snap_position = true
    local tcp_x, tcp_y = GetReaperTCPPosition()
    if tcp_x and tcp_y then
     window_state.last_reaper_tcp_x = tcp_x
     window_state.last_reaper_tcp_y = tcp_y
    end
   else
    window_state.window_name_suffix = ""
   end
  end

  if settings.snap_to_reaper_transport or settings.snap_to_reaper_tcp then
   SettingsUI.row(ctx, "Offset X")
   local offset_x_changed, new_offset_x = r.ImGui_DragInt(ctx, "##SnapOffsetX", settings.snap_offset_x or 0, 1, -1000, 1000)
   if offset_x_changed then
    settings.snap_offset_x = new_offset_x
    window_state.force_snap_position = true
    MarkTransportPresetChanged()
   end
   SettingsUI.row(ctx, "Offset Y")
   local offset_y_changed, new_offset_y = r.ImGui_DragInt(ctx, "##SnapOffsetY", settings.snap_offset_y or 0, 1, -1000, 1000)
   if offset_y_changed then
    settings.snap_offset_y = new_offset_y
    window_state.force_snap_position = true
    MarkTransportPresetChanged()
   end
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Custom buttons follow the window", "scale_follow") then
  local tip_x = "When the window gets wider/narrower, X positions scale proportionally.\n\nExample: Button at X=100 in 400px window -> X=200 in 800px window."
  SettingsUI.row(ctx, "Scale X positions", tip_x)
  rvb, settings.custom_buttons_scale_with_width = r.ImGui_Checkbox(ctx, "##scale_x", settings.custom_buttons_scale_with_width or false)
  changed_scaling = changed_scaling or rvb
  SettingsTip(tip_x)

  local tip_y = "When the window gets taller/shorter, Y positions scale proportionally.\n\nExample: Button at Y=50 in 100px window -> Y=100 in 200px window."
  SettingsUI.row(ctx, "Scale Y positions", tip_y)
  rvb, settings.custom_buttons_scale_with_height = r.ImGui_Checkbox(ctx, "##scale_y", settings.custom_buttons_scale_with_height or false)
  changed_scaling = changed_scaling or rvb
  SettingsTip(tip_y)

  if settings.custom_buttons_scale_with_height then
   local tip_lock = "Keep Y positions fixed even when Y scaling is enabled.\n\nUseful for horizontal button rows that should stay at the same height."
   SettingsUI.row(ctx, "Lock Y", tip_lock)
   local rv_lock_y
   rv_lock_y, settings.custom_buttons_lock_y_position = r.ImGui_Checkbox(ctx, "##lock_y", settings.custom_buttons_lock_y_position or false)
   if rv_lock_y then MarkTransportPresetChanged() end
   SettingsTip(tip_lock)
  end

  local tip_sizes = "Button sizes (width/height) scale with window width.\n\nExample: 60px button in 400px window -> 120px in 800px window."
  SettingsUI.row(ctx, "Scale button sizes", tip_sizes)
  rvb, settings.custom_buttons_scale_sizes = r.ImGui_Checkbox(ctx, "##scale_sizes", settings.custom_buttons_scale_sizes or false)
  changed_scaling = changed_scaling or rvb
  SettingsTip(tip_sizes)

  local tip_text = "Button text (font size) scales with window width.\n\nKeeps text proportional to button size when scaling."
  SettingsUI.row(ctx, "Scale text sizes", tip_text)
  local rv_scale_text
  rv_scale_text, settings.custom_buttons_scale_text = r.ImGui_Checkbox(ctx, "##scale_text", settings.custom_buttons_scale_text or false)
  if rv_scale_text then MarkTransportPresetChanged() end
  SettingsTip(tip_text)

  local tip_auto = "Automatically scale icon/image sizes to fit the window.\n\nDisable this for fixed-size images."
  SettingsUI.row(ctx, "Auto-scale images", tip_auto)
  local rv_auto
  rv_auto, settings.custom_buttons_auto_scale = r.ImGui_Checkbox(ctx, "##auto_scale", settings.custom_buttons_auto_scale or false)
  if rv_auto then MarkTransportPresetChanged() end
  SettingsTip(tip_auto)

  local tip_scale = "Manual scale multiplier for all images.\n\n1.0 = original size\n2.0 = double size\n0.5 = half size"
  local w = SettingsUI.row(ctx, "Image scale", tip_scale)
  r.ImGui_SetNextItemWidth(ctx, math.max(60, w - 70))
  local scale_changed, new_scale = r.ImGui_SliderDouble(ctx, "##ImageScale", settings.custom_buttons_image_scale or 1.0, 0.25, 3.0, "%.2fx")
  if scale_changed then
   settings.custom_buttons_image_scale = new_scale
   MarkTransportPresetChanged()
  end
  SettingsTip(tip_scale)
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Reset##ImageScale") then
   settings.custom_buttons_image_scale = 1.0
   MarkTransportPresetChanged()
  end
  SettingsUI.hint(ctx, "Scale X, Scale Y and Scale button sizes are saved straight away; the others need Resave.")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Reference size", "scale_reference") then
  SettingsUI.note(ctx, "The window size your layout was designed at. Scaling is worked out relative to it.")
  r.ImGui_Dummy(ctx, 0, 2)
  local ref_w = settings.custom_buttons_ref_width or 0
  local ref_h = settings.custom_buttons_ref_height or 0
  local int_w = SettingsUI.int_input_width(ctx, "00000")

  SettingsUI.row(ctx, "Size")
  r.ImGui_SetNextItemWidth(ctx, int_w)
  local rvi
  rvi, ref_w = r.ImGui_InputInt(ctx, "##ref_width", ref_w)
  if rvi then settings.custom_buttons_ref_width = math.max(1, ref_w); changed_scaling = true end
  SettingsUI.after(ctx, "x", 6)
  r.ImGui_SameLine(ctx, 0, 6)
  r.ImGui_SetNextItemWidth(ctx, int_w)
  rvi, ref_h = r.ImGui_InputInt(ctx, "##ref_height", ref_h)
  if rvi then settings.custom_buttons_ref_height = math.max(1, ref_h); changed_scaling = true end

  r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
  if r.ImGui_Button(ctx, "Set to Current") then
   settings.custom_buttons_ref_width = math.floor(main_window_width)
   settings.custom_buttons_ref_height = math.floor(main_window_height)
   changed_scaling = true
  end
  SettingsTip("Set the reference size to the current window size.\n\nCurrent size: " .. math.floor(main_window_width) .. " x " .. math.floor(main_window_height))

  if (settings.custom_buttons_ref_width or 0) == 0 or (settings.custom_buttons_ref_height or 0) == 0 then
   r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   r.ImGui_PushTextWrapPos(ctx, 0)
   r.ImGui_TextColored(ctx, SettingsUI.col("warn"), "Resize the window to the size you want, then click 'Set to Current' before designing.")
   r.ImGui_PopTextWrapPos(ctx)
  else
   SettingsUI.hint(ctx, "Tip: resize the window, then click 'Set to Current' to update the reference.")
  end
  SettingsUI.saved_note(ctx)
  SettingsUI.end_card(ctx)
 end

 if changed_scaling then
  SaveSettings()
 else
  if rvb then MarkTransportPresetChanged() end
 end
end

function ShowAlignmentGuidesSettings(ctx, main_window_width, main_window_height)
 local rv
 SettingsUI.page_title(ctx, "Alignment guides", "Helper lines, only visible in Edit mode")

 if SettingsUI.begin_card(ctx, "Guides", "guides_main") then
  SettingsUI.row(ctx, "Show guides", nil, { { "show_alignment_guides", false } })
  rv, settings.show_alignment_guides = r.ImGui_Checkbox(ctx, "##show_guides", settings.show_alignment_guides or false)
  if rv then MarkTransportPresetChanged() end
  if settings.show_alignment_guides then
   SettingsUI.row(ctx, "Number of guides", nil, { { "alignment_guide_count", 3 } })
   rv, settings.alignment_guide_count = r.ImGui_SliderInt(ctx, "##guide_count", settings.alignment_guide_count or 3, 0, 10)
   if rv then MarkTransportPresetChanged() end
   if settings.alignment_guide_count > 0 then
    SettingsUI.row(ctx, "Line thickness", nil, { { "alignment_guide_thickness", 1 } })
    rv, settings.alignment_guide_thickness = r.ImGui_SliderInt(ctx, "##GuideThickness", settings.alignment_guide_thickness or 1, 1, 5)
    if rv then MarkTransportPresetChanged() end
    SettingsUI.row(ctx, "Colour")
    local color_flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_AlphaBar()
    rv, settings.alignment_guide_color = r.ImGui_ColorEdit4(ctx, "##GuideColor", settings.alignment_guide_color or 0x00FFFF88, color_flags)
    if rv then MarkTransportPresetChanged() end
   end
  end
  SettingsUI.end_card(ctx)
 end

 if not settings.show_alignment_guides or settings.alignment_guide_count <= 0 then return end

 if SettingsUI.begin_card(ctx, "Positions", "guides_positions") then
  SettingsUI.note(ctx, "Y position as a fraction of the window height.")
  r.ImGui_Dummy(ctx, 0, 2)
  for i = 1, settings.alignment_guide_count do
   local key = "alignment_guide_" .. i .. "_y"
   settings[key] = settings[key] or (i * 0.2)

   r.ImGui_PushID(ctx, "guide_" .. i)
   local w = SettingsUI.row(ctx, "Guide " .. i)
   r.ImGui_SetNextItemWidth(ctx, math.max(80, math.min(w, 180)))
   rv, settings[key] = r.ImGui_SliderDouble(ctx, "##GuideY", settings[key], 0.0, 1.0, "%.3f")
   if rv then MarkTransportPresetChanged() end
   SettingsUI.after(ctx, string.format("%d px", math.floor(settings[key] * main_window_height)))
   r.ImGui_SameLine(ctx, 0, 10)
   if r.ImGui_Button(ctx, "0") then
    settings[key] = 0.0
    MarkTransportPresetChanged()
   end
   SettingsTip("Set to 0.00 (top)")
   r.ImGui_SameLine(ctx)
   if r.ImGui_Button(ctx, "1/2") then
    settings[key] = 0.5
    MarkTransportPresetChanged()
   end
   SettingsTip("Set to 0.50 (middle)")
   r.ImGui_SameLine(ctx)
   if r.ImGui_Button(ctx, "1") then
    settings[key] = 1.0
    MarkTransportPresetChanged()
   end
   SettingsTip("Set to 1.00 (bottom)")
   r.ImGui_PopID(ctx)
  end
  SettingsUI.end_card(ctx)
 end
end

-- Tabs tab of the Settings window (was inline in ShowSettings).
-- Tab settings live in ExtState (SaveTabsToExtState), not in a preset.
function ShowTabsSettings(ctx, main_window_width, main_window_height)
 local rv
 local alpha_flags = r.ImGui_ColorEditFlags_NoInputs() | r.ImGui_ColorEditFlags_AlphaBar()
 SettingsUI.page_title(ctx, "Tabs", "Global: not tied to any preset")

 if SettingsUI.begin_card(ctx, "Tab bar", "tabs_bar") then
  SettingsUI.row(ctx, "Show tab bar", nil, { { "show_tabs", false } })
  rv, settings.show_tabs = r.ImGui_Checkbox(ctx, "##show_tabs", settings.show_tabs or false)
  if rv then SaveTabsToExtState() end

  local tip_expand = "When enabled, window height increases to show tabs.\nWhen disabled, content shifts down (overlay mode)."
  SettingsUI.row(ctx, "Expand window", tip_expand)
  rv, settings.tabs_expand_window = r.ImGui_Checkbox(ctx, "##tabs_expand", settings.tabs_expand_window or false)
  if rv then
   window_state.last_base_window_height = nil
   window_state.last_base_window_width = nil
   SaveTabsToExtState()
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip_expand) end

  local tip_always = "When enabled, the tab bar will always be visible\nwhen reopening the script (not collapsed)."
  SettingsUI.row(ctx, "Always visible", tip_always)
  rv, settings.tabs_always_expanded = r.ImGui_Checkbox(ctx, "##tabs_always", settings.tabs_always_expanded or false)
  if rv then
   if settings.tabs_always_expanded then
    settings.tabs_collapsed = false
   end
   SaveTabsToExtState()
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip_always) end

  if settings.show_tabs then
   SettingsUI.row(ctx, "Height", nil, { { "tab_bar_height", 22 } })
   rv, settings.tab_bar_height = r.ImGui_SliderInt(ctx, "##tabbarheight", settings.tab_bar_height or 22, 18, 40)
   if rv then SaveTabsToExtState() end
   SettingsUI.row(ctx, "Toggle size", nil, { { "tab_toggle_size", 16 } })
   rv, settings.tab_toggle_size = r.ImGui_SliderInt(ctx, "##tabtogglesize", settings.tab_toggle_size or 16, 12, 24)
   if rv then SaveTabsToExtState() end
   SettingsUI.row(ctx, "Rounding", nil, { { "tab_rounding", 4 } })
   rv, settings.tab_rounding = r.ImGui_SliderInt(ctx, "##tabrounding", settings.tab_rounding or 4, 0, 12)
   if rv then SaveTabsToExtState() end
   SettingsUI.row(ctx, "Border size", nil, { { "tab_border_size", 0 } })
   rv, settings.tab_border_size = r.ImGui_SliderInt(ctx, "##tabbordersize", settings.tab_border_size or 0, 0, 3)
   if rv then SaveTabsToExtState() end
  end
  SettingsUI.end_card(ctx)
 end

 if not settings.show_tabs then return end

 if SettingsUI.begin_card(ctx, "Text", "tabs_text") then
  local w = SettingsUI.row(ctx, "Font")
  r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 30))
  local font_list = GetFontList(settings.use_system_fonts)
  local current_font = settings.tab_font_name or "Arial"
  local current_idx = 0
  for i, f in ipairs(font_list) do
   if f == current_font then current_idx = i - 1; break end
  end
  local rv_font, new_idx = r.ImGui_Combo(ctx, "##TabFont", current_idx, table.concat(font_list, '\0') .. '\0')
  if rv_font then
   settings.tab_font_name = font_list[new_idx + 1]
   RebuildSectionFonts()
   SaveTabsToExtState()
  end
  r.ImGui_SameLine(ctx)
  local rv_sys, new_sys = r.ImGui_Checkbox(ctx, "##TabSys", settings.use_system_fonts or false)
  if rv_sys then settings.use_system_fonts = new_sys end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Use System Fonts") end

  SettingsUI.row(ctx, "Size", nil, { { "tab_font_size", 13 } })
  rv, settings.tab_font_size = r.ImGui_SliderInt(ctx, "##tabfontsize", settings.tab_font_size or 13, 8, 24)
  if rv then RebuildSectionFonts(); SaveTabsToExtState() end

  SettingsUI.row(ctx, "Style")
  local current_style = settings.tab_font_style or 1
  local current_style_name = font_styles[current_style] and font_styles[current_style].name or "Regular"
  if r.ImGui_BeginCombo(ctx, "##TabFontStyle", current_style_name) then
   for i, style in ipairs(font_styles) do
    if r.ImGui_Selectable(ctx, style.name, i == current_style) then
     settings.tab_font_style = i
     RebuildSectionFonts()
     SaveTabsToExtState()
    end
   end
   r.ImGui_EndCombo(ctx)
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Colours", "tabs_colours") then
  -- one swatch: written every frame like before, saved when changed
  local function swatch(key, value, caption, first)
   if not first then r.ImGui_SameLine(ctx, 0, 14) end
   local changed
   changed, settings[key] = r.ImGui_ColorEdit4(ctx, "##" .. key, value, alpha_flags)
   if changed then SaveTabsToExtState() end
   SettingsUI.after(ctx, caption, 5)
  end
  SettingsUI.row(ctx, "Bar")
  swatch("tab_bar_color", settings.tab_bar_color or 0x2A2A2AFF, "Background", true)
  swatch("tab_border_color", settings.tab_border_color or 0x555555FF, "Border")
  SettingsUI.row(ctx, "Tab")
  swatch("tab_color", settings.tab_color or 0x3A3A3AFF, "Normal", true)
  swatch("tab_hover_color", settings.tab_hover_color or 0x5A5A5AFF, "Hover")
  swatch("tab_active_color", settings.tab_active_color or 0x4A4A4AFF, "Active")
  SettingsUI.row(ctx, "Text")
  swatch("tab_text_color", settings.tab_text_color or 0xFFFFFFFF, "Normal", true)
  swatch("tab_text_hover_color", settings.tab_text_hover_color or settings.tab_text_color or 0xFFFFFFFF, "Hover")
  swatch("tab_text_active_color", settings.tab_text_active_color or settings.tab_text_color or 0xFFFFFFFF, "Active")
  SettingsUI.end_card(ctx)
 end

 local transport_presets = GetPresetList()
 local button_presets = CustomButtons.GetButtonPresets and CustomButtons.GetButtonPresets() or {}

 local tabs = settings.tabs or { { name = "Main", id = 1, transport_preset = "", button_preset = "" } }
 for i, tab in ipairs(tabs) do
  r.ImGui_PushID(ctx, "tab_manage_" .. i)
  local is_active = (tab.id == (settings.active_tab or 1))
  if SettingsUI.begin_card(ctx, tab.name .. (is_active and "   (active)" or ""), "tab_card") then
   SettingsUI.row(ctx, "Name")
   local rv_name, new_name = r.ImGui_InputText(ctx, "##tabname_" .. i, tab.name)
   if rv_name and new_name ~= "" then
    tab.name = new_name
    SaveTabsToExtState()
   end

   SettingsUI.row(ctx, "Transport preset")
   local current_transport = tab.transport_preset or ""
   if current_transport == "" then current_transport = "(current)" end
   if r.ImGui_BeginCombo(ctx, "##transport_preset_" .. i, current_transport, r.ImGui_ComboFlags_HeightLargest()) then
    if r.ImGui_Selectable(ctx, "(current)##tp_current_" .. i, tab.transport_preset == "" or tab.transport_preset == nil) then
     tab.transport_preset = ""
     SaveTabsToExtState()
    end
    for pi, pname in ipairs(transport_presets) do
     if pname and pname ~= "" then
      if r.ImGui_Selectable(ctx, pname .. "##tp_" .. i .. "_" .. pi, tab.transport_preset == pname) then
       tab.transport_preset = pname
       SaveTabsToExtState()
      end
     end
    end
    r.ImGui_EndCombo(ctx)
   end

   SettingsUI.row(ctx, "Button preset")
   local current_buttons = tab.button_preset or ""
   if current_buttons == "" then current_buttons = "(current)" end
   if r.ImGui_BeginCombo(ctx, "##button_preset_" .. i, current_buttons, r.ImGui_ComboFlags_HeightLargest()) then
    if r.ImGui_Selectable(ctx, "(current)##bp_current_" .. i, tab.button_preset == "" or tab.button_preset == nil) then
     tab.button_preset = ""
     SaveTabsToExtState()
    end
    for pi, pname in ipairs(button_presets) do
     if pname and pname ~= "" then
      if r.ImGui_Selectable(ctx, pname .. "##bp_" .. i .. "_" .. pi, tab.button_preset == pname) then
       tab.button_preset = pname
       SaveTabsToExtState()
      end
     end
    end
    r.ImGui_EndCombo(ctx)
   end

   if not is_active or #tabs > 1 then
    r.ImGui_SetCursorPosX(ctx, SettingsUI.LABEL_W)
   end
   if not is_active then
    if r.ImGui_Button(ctx, "Switch##" .. i) then
     SwitchToTab(tab.id)
    end
    r.ImGui_SameLine(ctx)
   end
   if #tabs > 1 then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SettingsUI.col(SettingsUI.mix(SettingsUI.c.raised, SettingsUI.c.danger, 0.45)))
    if r.ImGui_Button(ctx, "Delete##" .. i) then
     table.remove(settings.tabs, i)
     if settings.active_tab == tab.id then
      settings.active_tab = settings.tabs[1].id
      SwitchToTab(settings.active_tab)
     end
     SaveTabsToExtState()
    end
    r.ImGui_PopStyleColor(ctx)
   end
   SettingsUI.end_card(ctx)
  end
  r.ImGui_PopID(ctx)
 end

 if r.ImGui_Button(ctx, "+ Add New Tab") then
  local new_id = GetNextTabId()
  table.insert(settings.tabs, { name = "Tab " .. new_id, id = new_id, transport_preset = "", button_preset = "" })
  SaveTabsToExtState()
 end
end

-- Buttons tab of the Settings window (was inline in ShowSettings): the button
-- list on the left, the editor of the selected button on the right. Same data
-- handling as before; only the layout and look changed.
function ShowButtonsTab(ctx, main_window_width, main_window_height)
 local list_w = 220

 local function add_button(opts)
  if CustomButtons and CustomButtons.CreateNewButton then
   local new_button = CustomButtons.CreateNewButton(opts)
   table.insert(CustomButtons.buttons, new_button)
   selected_button_component = "button_" .. #CustomButtons.buttons
   CustomButtons.SaveCurrentButtons()
  end
 end

 local function new_button_menu(id)
  if r.ImGui_BeginPopupContextItem(ctx, id) then
   if r.ImGui_MenuItem(ctx, "New Button (default)") then add_button() end
   if r.ImGui_MenuItem(ctx, "Copy style from last button") then add_button({copy_style = true}) end
   if r.ImGui_MenuItem(ctx, "Place next to last button") then add_button({place_next_to = true}) end
   if r.ImGui_MenuItem(ctx, "Copy style + Place next to last") then add_button({copy_style = true, place_next_to = true}) end
   r.ImGui_EndPopup(ctx)
  end
 end

 local function new_group()
  if CustomButtons and CustomButtons.CreateNewButton then
   local new_button = CustomButtons.CreateNewButton()
   new_button.name = "New Group Button"
   new_button.group = "New Group"
   table.insert(CustomButtons.buttons, new_button)
   selected_button_component = "button_" .. #CustomButtons.buttons
   CustomButtons.SaveCurrentButtons()
   editing_group_name = "New Group"
   group_name_input = "New Group"
  end
 end

 -- Dropping button from_idx on button i swaps their positions and moves it
 -- into new_group (the target's group, or "" for ungrouped)
 local function drop_on_button(i, new_group, ungrouped)
  if not r.ImGui_BeginDragDropTarget(ctx) then return end
  local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, "TK_BUTTON_REORDER")
  if ok then
   local from_idx = tonumber(payload)
   if from_idx and from_idx ~= i and CustomButtons.buttons[from_idx] then
    local moving_button = CustomButtons.buttons[from_idx]
    local target_button = CustomButtons.buttons[i]

    local temp_pos_px = moving_button.position_px
    local temp_pos = moving_button.position
    local temp_pos_y_px = moving_button.position_y_px
    local temp_pos_y = moving_button.position_y

    if target_button.position_px ~= nil and moving_button.position_px ~= nil then
     moving_button.position_px = target_button.position_px
     target_button.position_px = temp_pos_px
     moving_button.position = moving_button.position_px / math.max(1, main_window_width)
     target_button.position = target_button.position_px / math.max(1, main_window_width)
    elseif target_button.position ~= nil and moving_button.position ~= nil then
     moving_button.position = target_button.position
     target_button.position = temp_pos
     moving_button.position_px = math.floor(moving_button.position * main_window_width)
     target_button.position_px = math.floor(target_button.position * main_window_width)
    end

    if target_button.position_y_px ~= nil and moving_button.position_y_px ~= nil then
     moving_button.position_y_px = target_button.position_y_px
     target_button.position_y_px = temp_pos_y_px
     moving_button.position_y = moving_button.position_y_px / math.max(1, main_window_height)
     target_button.position_y = target_button.position_y_px / math.max(1, main_window_height)
    elseif target_button.position_y ~= nil and moving_button.position_y ~= nil then
     moving_button.position_y = target_button.position_y
     target_button.position_y = temp_pos_y
     moving_button.position_y_px = math.floor(moving_button.position_y * main_window_height)
     target_button.position_y_px = math.floor(target_button.position_y * main_window_height)
    end

    if ungrouped then
     moving_button.group = ""
    elseif moving_button.group ~= new_group then
     moving_button.group = new_group
    end

    CustomButtons.SaveCurrentButtons()
    ButtonEditor.MarkUnsavedChanges()
    selected_button_component = "button_" .. from_idx
   end
  end
  r.ImGui_EndDragDropTarget(ctx)
 end

 -- Dropping a button on a group heading moves it into that group
 local function drop_on_group(group_value)
  if not r.ImGui_BeginDragDropTarget(ctx) then return end
  local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, "TK_BUTTON_REORDER")
  if ok then
   local from_idx = tonumber(payload)
   if from_idx and CustomButtons.buttons[from_idx] then
    CustomButtons.buttons[from_idx].group = group_value
    CustomButtons.SaveCurrentButtons()
    ButtonEditor.MarkUnsavedChanges()
    selected_button_component = "button_" .. from_idx
   end
  end
  r.ImGui_EndDragDropTarget(ctx)
 end

 local function button_row(button, i, group_value, ungrouped)
  local is_selected = (selected_button_component == "button_" .. i)
  local x = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), SettingsUI.col("raised"))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SettingsUI.col(is_selected and "ink" or "text"))
  if r.ImGui_Selectable(ctx, "   " .. (button.name or ("Button " .. i)) .. "##btn_" .. i, is_selected) then
   selected_button_component = "button_" .. i
   if ButtonRenderer.Decor then ButtonRenderer.Decor.gallery_open = false end
  end
  r.ImGui_PopStyleColor(ctx, 2)
  if is_selected then
   local _, y1 = r.ImGui_GetItemRectMin(ctx)
   local _, y2 = r.ImGui_GetItemRectMax(ctx)
   r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x, y1 + 2, x + 3, y2 - 2, SettingsUI.col("accent"), 1)
  end
  if r.ImGui_BeginDragDropSource(ctx) then
   r.ImGui_SetDragDropPayload(ctx, "TK_BUTTON_REORDER", tostring(i))
   r.ImGui_Text(ctx, "Move: " .. (button.name or ("Button " .. i)))
   r.ImGui_EndDragDropSource(ctx)
  end
  drop_on_button(i, group_value, ungrouped)
 end

 -- ------------------------------------------------------------ list (left)
 if SettingsUI.begin_area(ctx, "##buttons_list", list_w, 0, 8, 8, "base") then
  r.ImGui_AlignTextToFramePadding(ctx)
  SettingsUI.text(ctx, "ink", "Buttons")
  r.ImGui_SameLine(ctx)
  local add_w = r.ImGui_CalcTextSize(ctx, "+ Button") + 12
  local grp_w = r.ImGui_CalcTextSize(ctx, "+ Group") + 12
  r.ImGui_SetCursorPosX(ctx, math.max(r.ImGui_GetCursorPosX(ctx), list_w - 8 - add_w - grp_w - 4))
  if r.ImGui_Button(ctx, "+ Button##new_btn_top", add_w, 0) then add_button() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Create new button\nRight-click for options") end
  new_button_menu("new_button_context_small")
  r.ImGui_SameLine(ctx, 0, 4)
  if r.ImGui_Button(ctx, "+ Group##new_grp_top", grp_w, 0) then new_group() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Create new group with button") end
  r.ImGui_Dummy(ctx, 0, 2)

  local bottom_h = r.ImGui_GetFrameHeightWithSpacing(ctx) * (ButtonRenderer.Decor and 3 or 2) + 4
  if r.ImGui_BeginChild(ctx, "ButtonGroups", 0, -bottom_h) then
   if CustomButtons and CustomButtons.buttons then
    local grouped_buttons = {}
    local ungrouped_buttons = {}
    for i, button in ipairs(CustomButtons.buttons) do
     if button.group and button.group ~= "" then
      if not grouped_buttons[button.group] then grouped_buttons[button.group] = {} end
      table.insert(grouped_buttons[button.group], {button = button, index = i})
     else
      table.insert(ungrouped_buttons, {button = button, index = i})
     end
    end
    local function by_position(a, b)
     local pos_a = a.button.position_px or (a.button.position or 0) * 1000
     local pos_b = b.button.position_px or (b.button.position or 0) * 1000
     return pos_a < pos_b
    end
    for _, buttons in pairs(grouped_buttons) do table.sort(buttons, by_position) end
    table.sort(ungrouped_buttons, by_position)

    local sorted_group_names = {}
    for group_name, buttons in pairs(grouped_buttons) do
     local first_button_pos = buttons[1].button.position_px or (buttons[1].button.position or 0) * 1000
     table.insert(sorted_group_names, {name = group_name, pos = first_button_pos})
    end
    table.sort(sorted_group_names, function(a, b) return a.pos < b.pos end)

    for _, group_info in ipairs(sorted_group_names) do
     local group_name = group_info.name
     local buttons = grouped_buttons[group_name]

     if editing_group_name == group_name then
      r.ImGui_SetNextItemWidth(ctx, -1)
      local rv, new_name = r.ImGui_InputText(ctx, "##edit_group_" .. group_name, group_name_input, r.ImGui_InputTextFlags_EnterReturnsTrue())
      group_name_input = new_name
      if rv then
       if new_name ~= "" and new_name ~= group_name then
        -- renames the group and carries the group toggles' ticks along
        CustomButtons.RenameGroup(group_name, new_name)
        CustomButtons.SaveCurrentButtons()
       end
       editing_group_name = nil
       group_name_input = ""
      end
      if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
       editing_group_name = nil
       group_name_input = ""
      end
     else
      r.ImGui_AlignTextToFramePadding(ctx)
      SettingsUI.text(ctx, "accent", group_name)
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Drop a button here to move it into this group") end
      drop_on_group(group_name)
      r.ImGui_SameLine(ctx, 0, 6)
      r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0)
      r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 3, 0)
      if r.ImGui_SmallButton(ctx, "Rename##edit_" .. group_name) then
       editing_group_name = group_name
       group_name_input = group_name
      end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Rename group") end
      r.ImGui_SameLine(ctx, 0, 2)
      if r.ImGui_SmallButton(ctx, "+##add_" .. group_name) then
       local last_button_in_group = buttons[#buttons]
       if last_button_in_group then
        if CustomButtons and CustomButtons.CreateNewButton then
         local new_button = CustomButtons.CreateNewButton({copy_style_from = last_button_in_group.index, place_next_to_idx = last_button_in_group.index})
         new_button.group = group_name
         table.insert(CustomButtons.buttons, new_button)
         selected_button_component = "button_" .. #CustomButtons.buttons
         CustomButtons.SaveCurrentButtons()
        end
       end
      end
      if r.ImGui_IsItemHovered(ctx) then
       r.ImGui_SetTooltip(ctx, "Add new button to this group\n(copies style from last button in group)\nRight-click for default style")
      end
      if r.ImGui_BeginPopupContextItem(ctx, "new_button_group_context_" .. group_name) then
       if r.ImGui_MenuItem(ctx, "New Button (default style)") then
        if CustomButtons and CustomButtons.CreateNewButton then
         local new_button = CustomButtons.CreateNewButton()
         new_button.group = group_name
         table.insert(CustomButtons.buttons, new_button)
         selected_button_component = "button_" .. #CustomButtons.buttons
         CustomButtons.SaveCurrentButtons()
        end
       end
       r.ImGui_EndPopup(ctx)
      end
      r.ImGui_PopStyleVar(ctx)
      r.ImGui_PopStyleColor(ctx)
     end

     for _, button_info in ipairs(buttons) do
      button_row(button_info.button, button_info.index, button_info.button.group, false)
     end
     r.ImGui_Dummy(ctx, 0, 4)
    end

    if #ungrouped_buttons > 0 then
     r.ImGui_AlignTextToFramePadding(ctx)
     SettingsUI.text(ctx, "dim", "UNGROUPED")
     if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Drag buttons here to remove them from their group")
     end
     drop_on_group("")
     for _, button_info in ipairs(ungrouped_buttons) do
      button_row(button_info.button, button_info.index, "", true)
     end
    end
   end
   r.ImGui_EndChild(ctx)
  end

  local Decor = ButtonRenderer.Decor
  if Decor then
   if r.ImGui_Button(ctx, "+ Decor##decor_gallery", -1, 0) then
    Decor.gallery_open = not Decor.gallery_open
    show_button_import_inline = false
   end
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Add a ready-made element: LCD, plate, screws, LEDs and more") end
  end
  if r.ImGui_Button(ctx, "Import", -1, 0) then
   show_button_import_inline = not show_button_import_inline
   if Decor then Decor.gallery_open = false end
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Import buttons from other presets") end
  local tooltip_label = settings.show_custom_button_tooltip and "Tooltips: on" or "Tooltips: off"
  if r.ImGui_Button(ctx, tooltip_label .. "##tooltip_toggle", -1, 0) then
   settings.show_custom_button_tooltip = not settings.show_custom_button_tooltip
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Show a tooltip when you point at a custom button") end
  r.ImGui_EndChild(ctx)
 end

 r.ImGui_SameLine(ctx, 0, 0)

 -- ------------------------------------------------------------ editor (right)
 if SettingsUI.begin_area(ctx, "##buttons_editor", 0, 0, 14, 10) then
  local states = ButtonEditor.cb_section_states
  local Decor = ButtonRenderer.Decor
  local gallery = Decor and Decor.gallery_open and not show_button_import_inline
  if gallery then
   SettingsUI.page_title(ctx, "Add decor", "Click an element to add it; drag it into place in Edit mode")
  elseif show_button_import_inline then
   SettingsUI.page_title(ctx, "Import buttons", "From other button presets")
  elseif selected_button_component:match("^button_") and CustomButtons and CustomButtons.buttons
   and CustomButtons.buttons[tonumber(selected_button_component:sub(8))]
   and CustomButtons.buttons[tonumber(selected_button_component:sub(8))].decor and Decor then
   -- a decor element has properties only
   local button = CustomButtons.buttons[tonumber(selected_button_component:sub(8))]
   states.actions_open, states.toggle_open = false, false
   r.ImGui_AlignTextToFramePadding(ctx)
   SettingsUI.text(ctx, "ink", button.name or "Decor")
   r.ImGui_SameLine(ctx)
   SettingsUI.text(ctx, "dim", "  decor")
  elseif selected_button_component:match("^button_") then
   local button_index = tonumber(selected_button_component:sub(8))
   if CustomButtons and CustomButtons.buttons and CustomButtons.buttons[button_index] then
    local button = CustomButtons.buttons[button_index]
    r.ImGui_AlignTextToFramePadding(ctx)
    SettingsUI.text(ctx, "ink", button.name or ("Button " .. button_index))
    local labels = { "Properties", "Actions", "Toggle" }
    local seg_w = 0
    for _, l in ipairs(labels) do seg_w = seg_w + r.ImGui_CalcTextSize(ctx, l) + 14 end
    seg_w = seg_w + 4
    r.ImGui_SameLine(ctx)
    local avail = r.ImGui_GetContentRegionAvail(ctx)
    r.ImGui_SetCursorPosX(ctx, r.ImGui_GetCursorPosX(ctx) + math.max(0, avail - seg_w))
    local active = states.actions_open and 2 or (states.toggle_open and 3 or 1)
    local picked = SettingsUI.segmented(ctx, "btn_view", labels, active)
    if picked == 1 then
     states.actions_open = false
     states.toggle_open = false
    elseif picked == 2 then
     states.actions_open = true
     states.toggle_open = false
    elseif picked == 3 then
     states.actions_open = false
     states.toggle_open = true
    end
   else
    r.ImGui_Text(ctx, "Settings for: Unknown Button")
   end
  else
   SettingsUI.page_title(ctx, "Buttons")
  end
  r.ImGui_Dummy(ctx, 0, 2)

  local show_group_bar = not show_button_import_inline and not gallery
   and selected_button_component:match("^button_")
   and CustomButtons and CustomButtons.buttons
   and CustomButtons.buttons[tonumber(selected_button_component:sub(8))] ~= nil
  local group_bar_h = show_group_bar and ButtonEditor.GroupBarHeight(ctx) or 0
  if r.ImGui_BeginChild(ctx, "ButtonSettings", 0, -group_bar_h) then
   if gallery then
    Decor.Gallery(ctx, SettingsUI, function(kind)
     if CustomButtons and CustomButtons.CreateNewButton then
      local new_button = Decor.Apply(CustomButtons.CreateNewButton(), kind)
      table.insert(CustomButtons.buttons, new_button)
      selected_button_component = "button_" .. #CustomButtons.buttons
      CustomButtons.SaveCurrentButtons()
      ButtonEditor.MarkUnsavedChanges()
     end
     Decor.gallery_open = false
    end)
   elseif show_button_import_inline then
    ButtonEditor.ShowImportInline(ctx, CustomButtons)
   elseif selected_button_component:match("^button_") then
    local button_index = tonumber(selected_button_component:sub(8))
    if CustomButtons and CustomButtons.buttons and CustomButtons.buttons[button_index] then
     CustomButtons.current_edit = button_index
     ButtonEditor.ShowEditorInline(ctx, CustomButtons, settings, {
      skip_presets = true,
      canvas_width = main_window_width,
      canvas_height = main_window_height
     })
    else
     r.ImGui_Text(ctx, "Button not found")
    end
   else
    SettingsUI.note(ctx, "Select a button in the list on the left to edit it.")
    r.ImGui_Dummy(ctx, 0, 4)
    SettingsUI.note(ctx, "+ Button adds a new button (right-click it for more options), + Group starts a new group. Drag buttons in the list to swap them or to move them into another group. Button presets are managed in the bar at the bottom.")
   end
   r.ImGui_EndChild(ctx)
  end

  if show_group_bar then
   ButtonEditor.ShowGroupBar(ctx, CustomButtons, {
    canvas_width = main_window_width,
    canvas_height = main_window_height
   })
  end
  r.ImGui_EndChild(ctx)
 end
end

-- Instances tab of the Settings window (was the separate Instance Manager
-- window). Creating, launching and deleting instances goes through the same
-- functions as before: CreateNamedInstance, ListInstanceFiles, LaunchInstance
-- and DeleteInstance (which asks for confirmation itself).
function ShowInstancesTab(ctx, main_window_width, main_window_height)
 local rv
 SettingsUI.page_title(ctx, "Instances", "Extra transport windows, each with its own action")

 if SettingsUI.begin_card(ctx, "This window", "inst_this") then
  local current = _G.TK_TRANSPORT_INSTANCE_NAME
  SettingsUI.row(ctx, "You are editing")
  if current and current ~= "" then
   SettingsUI.text(ctx, "accent", current)
  else
   SettingsUI.text(ctx, "ink", "The main transport")
  end
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "New instance", "inst_new") then
  local w = SettingsUI.row(ctx, "Name")
  r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 80))
  rv, instance_name_input = r.ImGui_InputTextWithHint(ctx, "##instancename", "e.g. Mixing", instance_name_input)
  r.ImGui_SameLine(ctx, 0, 6)
  if r.ImGui_Button(ctx, "Create##create_instance", 74, 0) and instance_name_input ~= "" then
   CreateNamedInstance(instance_name_input, instance_start_empty)
   instance_name_input = ""
  end

  SettingsUI.row(ctx, "Start empty", "All components disabled, so you build it up from scratch")
  rv, instance_start_empty = r.ImGui_Checkbox(ctx, "##instance_start_empty", instance_start_empty)

  local file_name = "TK_TRANSPORT_" .. (instance_name_input ~= "" and instance_name_input or "name")
  SettingsUI.hint(ctx, "Creates " .. file_name .. ".lua with its own entry in the Action List and its own window. It shares the presets folder, and remembers its own last-used preset.")
  SettingsUI.end_card(ctx)
 end

 if SettingsUI.begin_card(ctx, "Existing instances", "inst_list") then
  local files = ListInstanceFiles()
  if #files == 0 then
   SettingsUI.note(ctx, "No extra instances yet.")
  end
  for _, file in ipairs(files) do
   r.ImGui_PushID(ctx, file)
   local label = file:gsub("^TK_TRANSPORT_", "")
   SettingsUI.row(ctx, label, file .. ".lua")
   if r.ImGui_Button(ctx, "Launch##" .. file) then
    LaunchInstance(file)
   end
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Run this instance (its action in the Action List)") end
   r.ImGui_SameLine(ctx)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SettingsUI.col(SettingsUI.mix(SettingsUI.c.raised, SettingsUI.c.danger, 0.45)))
   if r.ImGui_Button(ctx, "Delete##" .. file) then
    DeleteInstance(file)
   end
   r.ImGui_PopStyleColor(ctx)
   r.ImGui_PopID(ctx)
  end
  SettingsUI.end_card(ctx)
 end
end

-- Which presets have unsaved changes: the transport preset, and the button
-- preset (only when one is loaded; without one the buttons live in
-- current_buttons.json and nothing is lost on a restart)
function SettingsUnsavedParts()
 local dirty_t = transport_preset_has_unsaved_changes and true or false
 local dirty_b = (ButtonEditor.HasUnsavedChanges and ButtonEditor.HasUnsavedChanges()
  and CustomButtons.current_preset ~= nil) and true or false
 return dirty_t, dirty_b
end

-- Save both presets in one go, each only if it has unsaved changes
function SaveAllPresets()
 local dirty_t, dirty_b = SettingsUnsavedParts()
 if dirty_t then
  SaveSettings() -- the loaded transport preset (or "Default"), remembered as last used
 end
 if dirty_b then
  if CustomButtons.SaveButtonPreset(CustomButtons.current_preset) and ButtonEditor.ResetUnsavedChanges then
   ButtonEditor.ResetUnsavedChanges()
  end
 end
end

-- Lets the Settings window compare settings with what a fresh install has
-- (default_settings, or the row's own default) and reset them
SettingsUI.bind({
 get = function(key) return settings[key] end,
 default = function(key) return default_settings[key] end,
 reset = function(list)
  for _, item in ipairs(list) do settings[item.key] = item.value end
  RebuildSectionFonts()
  MarkTransportPresetChanged()
  if settings_active_top_tab == 3 then SaveTabsToExtState() end
 end,
})

function ShowSettings(main_window_width , main_window_height)
 if not show_settings then return end

 SettingsUI.refresh()
 local sui_cols, sui_vars = SettingsUI.push(ctx)
 SettingsUI.next_window_size(ctx)
 local settings_visible, settings_open = r.ImGui_Begin(ctx, 'Transport Settings', true, settings_flags)
 if settings_visible then
 r.ImGui_PushFont(ctx, settings_ui_font, SETTINGS_UI_FONT_SIZE)
 -- The frame is drawn edge to edge; pages, popups and child windows get normal padding
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
 SettingsUI.remember_size(ctx)

 if r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
  and r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_F(), false) then
  SettingsUI.focus_search = true
 end
 local close_clicked, search = SettingsUI.title_row(ctx, {
  version = script_version,
  instance = _G.TK_TRANSPORT_INSTANCE_NAME,
  search = SettingsUI.search,
  focus_search = SettingsUI.focus_search,
 })
 SettingsUI.focus_search = nil
 if close_clicked then
  -- closing with unsaved preset changes asks first (they would be gone after a restart)
  local dirty_t, dirty_b = SettingsUnsavedParts()
  if dirty_t or dirty_b then
   local what = (dirty_t and dirty_b) and "transport preset and the button preset"
    or (dirty_t and "transport preset" or "button preset")
   local answer = r.ShowMessageBox("There are unsaved changes in the " .. what .. ".\n\nSave them before closing?\n(No keeps them until REAPER or TK Transport restarts.)", "TK Transport", 3)
   if answer == 6 then
    SaveAllPresets()
    settings_open = false
   elseif answer == 7 then
    settings_open = false
   end
  else
   settings_open = false
  end
 end
 if search ~= SettingsUI.search then
  SettingsUI.search = search
  if search ~= "" then settings_active_top_tab = 1 end
 end

 local dirty_t, dirty_b = SettingsUnsavedParts()
 local save_all_clicked
 settings_active_top_tab, save_all_clicked = SettingsUI.tabs(ctx, {
  { label = "Transport", idx = 1, dot = dirty_t },
  { label = "Buttons",   idx = 2, dot = dirty_b },
  { label = "Tabs",      idx = 3 },
  { label = "Instances", idx = 4 },
 }, settings_active_top_tab, {
  label = "Save all",
  enabled = dirty_t or dirty_b,
  tip = (dirty_t or dirty_b) and "Save the transport preset and the button preset with their changes"
   or "Nothing to save: both presets are up to date",
 })
 if save_all_clicked then SaveAllPresets() end

 -- Areas end above the footer themselves, so pages need no reserved height
 local SETTINGS_TAB_HEIGHT = 0
 local transport_tab_active = (settings_active_top_tab == 1)
 local buttons_tab_active   = (settings_active_top_tab == 2)
 local footer_h = (transport_tab_active or buttons_tab_active) and SettingsUI.footer_height(ctx) or 0
 local body_h = footer_h > 0 and -footer_h or 0

 if settings_active_top_tab == 1 then
 if SettingsUI.begin_area(ctx, "##settings_nav", 196, body_h, 8, 8, "base") then
  if (SettingsUI.search or "") ~= "" and not SettingsUI.index then
   local f = io.open(script_path .. "TK_TRANSPORT.lua", "r")
   SettingsUI.index = {}
   if f then
    local ok, index = pcall(SettingsUI.build_index, f:read("*a"))
    f:close()
    if ok and index then SettingsUI.index = index end
   end
  end
  -- Show / hide every element at once (was the Quick toggle page)
  do
   local half = math.floor((select(1, r.ImGui_GetContentRegionAvail(ctx)) - 4) / 2)
   local function set_all(on)
    for _, comp in ipairs(transport_components) do
     if comp.visibility_key then settings[comp.visibility_key] = on end
    end
    MarkTransportPresetChanged()
   end
   if r.ImGui_Button(ctx, "Show all##nav_show_all", half, 0) then set_all(true) end
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Show every element on the transport") end
   r.ImGui_SameLine(ctx, 0, 4)
   if r.ImGui_Button(ctx, "Hide all##nav_hide_all", half, 0) then set_all(false) end
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Hide every element; turn them on again with the dots") end
   r.ImGui_Dummy(ctx, 0, 2)
  end
  local picked = SettingsUI.nav(ctx, SettingsNavGroups(), {
   index = SettingsUI.index,
   selected = selected_transport_component,
   filter = SettingsUI.search or "",
   is_visible = function(key) return settings[key] and true or false end,
   toggle_visible = function(key)
    settings[key] = not settings[key]
    MarkTransportPresetChanged()
   end,
  })
  if picked then selected_transport_component = picked end
  r.ImGui_EndChild(ctx)
 end
 r.ImGui_SameLine(ctx, 0, 0)

 -- Any edit on a page marks the transport preset as changed (Resave lights up),
 -- unless the page saved the preset itself
 local page_snapshot = SettingsUI.snapshot(settings)
 SettingsUI.begin_page(selected_transport_component)
 local page_save_serial = SettingsUI.save_serial
 if SettingsUI.begin_area(ctx, "##settings_page", 0, body_h, 14, 10) then
 if selected_transport_component == "base_style" then
 ShowBaseStyleSettings(ctx, main_window_width, main_window_height)
 elseif selected_transport_component == "fonts" then
 ShowFontsSettings(ctx, main_window_width, main_window_height)
 elseif selected_transport_component == "scaling" then
 ShowScalingSettings(ctx, main_window_width, main_window_height)
 elseif selected_transport_component == "alignment_guides" then
 ShowAlignmentGuidesSettings(ctx, main_window_width, main_window_height)
 elseif selected_transport_component == "z_order" then
 ShowZOrderSettings(ctx, main_window_width, main_window_height)
 else
 ShowComponentSettings(ctx, main_window_width, main_window_height)
 end
 SettingsUI.apply_flash_scroll(ctx)
 r.ImGui_EndChild(ctx)
 end
 SettingsUI.end_page()
 if page_save_serial == SettingsUI.save_serial and SettingsUI.changed_since(settings, page_snapshot) then
  MarkTransportPresetChanged()
 end
 
 end

 if settings_active_top_tab == 2 then
 if SettingsUI.begin_area(ctx, "##settings_buttons", 0, body_h, 0, 0) then
 ShowButtonsTab(ctx, main_window_width, main_window_height)
 r.ImGui_EndChild(ctx)
 end
 end

 if settings_active_top_tab == 4 then
 if SettingsUI.begin_area(ctx, "##settings_instances", 0, 0, 14, 10) then
 ShowInstancesTab(ctx, main_window_width, main_window_height)
 r.ImGui_EndChild(ctx)
 end
 end

 if settings_active_top_tab == 3 then
 if SettingsUI.begin_area(ctx, "##settings_tabs", 0, 0, 14, 10) then
 SettingsUI.begin_page("TABS")
 ShowTabsSettings(ctx, main_window_width, main_window_height)
 SettingsUI.end_page()
 r.ImGui_EndChild(ctx)
 end
 end
 
 if transport_tab_active or buttons_tab_active then SettingsUI.begin_footer(ctx) end
 if transport_tab_active then
 SettingsUI.footer_label(ctx, "Transport preset", transport_preset_has_unsaved_changes)
 do
 local bar = ButtonEditor.PRESET_BAR
 local avail_w1 = select(1, r.ImGui_GetContentRegionAvail(ctx))
 r.ImGui_SetNextItemWidth(ctx, math.max(120, math.floor(avail_w1 * bar.combo_fraction)))
 local presets = GetPresetList()
 local display_name = preset_name and preset_name ~= "" and preset_name or bar.placeholder
 if not preset_input_name then preset_input_name = "" end
 if r.ImGui_BeginCombo(ctx, "##PresetCombo", display_name, r.ImGui_ComboFlags_HeightLargest()) then
 for _, preset in ipairs(presets) do
 if preset and preset ~= "" then
 local is_selected = (preset == preset_name)
 if r.ImGui_Selectable(ctx, preset, is_selected) then
 preset_name = preset
 LoadPreset(preset)
 SaveLastUsedPreset(preset)
 end
 if is_selected then r.ImGui_SetItemDefaultFocus(ctx) end
 end
 end
 r.ImGui_EndCombo(ctx)
 end

 r.ImGui_SameLine(ctx)
 if ButtonEditor.PresetBarResave(ctx, transport_preset_has_unsaved_changes) and preset_name then
 SavePreset(preset_name)
 transport_preset_has_unsaved_changes = false
 end

 r.ImGui_SameLine(ctx)
 if r.ImGui_Button(ctx, "Delete") and preset_name then
 local answer = r.ShowMessageBox("Delete transport preset '" .. preset_name .. "'?\n\nThis action cannot be undone.", "Delete Preset", 4)
 if answer == 6 then
 local preset_path = CreatePresetsFolder()
 os.remove(preset_path .. "/" .. preset_name .. ".json")
 r.EnumerateFiles(preset_path, -1)
 preset_name = nil
 end
 end

 r.ImGui_SameLine(ctx)
 r.ImGui_SetNextItemWidth(ctx, ButtonEditor.PresetBarInputWidth(ctx, { "Reset Defaults" }))
 local rv
 rv, preset_input_name = r.ImGui_InputTextWithHint(ctx, "##NewPreset", bar.new_name_hint, preset_input_name)
 r.ImGui_SameLine(ctx)
 if r.ImGui_Button(ctx, "Save New") and preset_input_name ~= "" then
 local clean_name, why = CustomButtons.CleanPresetName(preset_input_name)
 if not clean_name then
 r.ShowMessageBox("Transport preset not saved.\n\n" .. why, "TK Transport", 0)
 elseif SavePreset(clean_name) then
 -- Remember the new preset, so it is the one loaded at the next start
 preset_name = clean_name
 SaveLastUsedPreset(clean_name)
 transport_preset_has_unsaved_changes = false
 preset_input_name = ""
 end
 end

 r.ImGui_SameLine(ctx)
 if r.ImGui_Button(ctx, "Reset Defaults") then
 local answer = r.ShowMessageBox("Reset all transport settings to their defaults?\n\nYour current settings are overwritten. Saved presets are kept.", "Reset Defaults", 4)
 if answer == 6 then
 ResetSettings()
 end
 end
 end
 elseif buttons_tab_active then
 SettingsUI.footer_label(ctx, "Button preset", ButtonEditor.HasUnsavedChanges and ButtonEditor.HasUnsavedChanges())
 ButtonEditor.ShowPresetsInline(ctx, CustomButtons, { small_font = settings_ui_font_small, small_font_size = SETTINGS_UI_FONT_SMALL_SIZE })
 end
 if transport_tab_active or buttons_tab_active then SettingsUI.end_footer(ctx) end

 r.ImGui_PopStyleVar(ctx) -- WindowPadding for the content
 r.ImGui_PopFont(ctx)
 r.ImGui_End(ctx)
 end
 -- pushed before Begin, so popped whether or not the window was visible
 SettingsUI.pop(ctx, sui_cols, sui_vars)

 show_settings = settings_open
end

function CreateNamedInstance(name, start_empty)
 local clean_name = name:gsub("[^%w_%-]", "_")
 local new_filename = "TK_TRANSPORT_" .. clean_name .. ".lua"
 local new_filepath = script_path .. new_filename
 local current_script_path = debug.getinfo(1, "S").source:match("@?(.*)")
 
 local escaped_path = current_script_path:gsub("\\", "\\\\"):gsub('"', '\\"')
 
 local wrapper_content = 'local r = reaper\n'
 wrapper_content = wrapper_content .. 'local instance_name = "' .. clean_name .. '"\n'
 wrapper_content = wrapper_content .. '_G.TK_TRANSPORT_INSTANCE_NAME = instance_name\n\n'
 
 if start_empty then
 wrapper_content = wrapper_content .. 'local is_new_instance = not r.HasExtState("TK_TRANSPORT_" .. instance_name, "settings")\n'
 wrapper_content = wrapper_content .. 'if is_new_instance then\n'
 wrapper_content = wrapper_content .. ' r.SetExtState("TK_TRANSPORT_" .. instance_name, "is_new_instance", "1", true)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 end
 
 wrapper_content = wrapper_content .. 'local original_CreateContext = r.ImGui_CreateContext\n'
 wrapper_content = wrapper_content .. 'r.ImGui_CreateContext = function(title)\n'
 wrapper_content = wrapper_content .. ' return original_CreateContext("Transport Control " .. instance_name)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 wrapper_content = wrapper_content .. 'local original_GetExtState = r.GetExtState\n'
 wrapper_content = wrapper_content .. 'local original_SetExtState = r.SetExtState\n'
 wrapper_content = wrapper_content .. 'local original_DeleteExtState = r.DeleteExtState\n'
 wrapper_content = wrapper_content .. 'local original_HasExtState = r.HasExtState\n\n'
 wrapper_content = wrapper_content .. 'r.HasExtState = function(section, key, ...)\n'
 wrapper_content = wrapper_content .. ' if section == "TK_TRANSPORT" then\n'
 wrapper_content = wrapper_content .. ' return original_HasExtState("TK_TRANSPORT_" .. instance_name, key, ...)\n'
 wrapper_content = wrapper_content .. ' end\n'
 wrapper_content = wrapper_content .. ' return original_HasExtState(section, key, ...)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 wrapper_content = wrapper_content .. 'r.GetExtState = function(section, key, ...)\n'
 wrapper_content = wrapper_content .. ' if section == "TK_TRANSPORT" then\n'
 wrapper_content = wrapper_content .. ' return original_GetExtState("TK_TRANSPORT_" .. instance_name, key, ...)\n'
 wrapper_content = wrapper_content .. ' end\n'
 wrapper_content = wrapper_content .. ' return original_GetExtState(section, key, ...)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 wrapper_content = wrapper_content .. 'r.SetExtState = function(section, key, value, ...)\n'
 wrapper_content = wrapper_content .. ' if section == "TK_TRANSPORT" then\n'
 wrapper_content = wrapper_content .. ' return original_SetExtState("TK_TRANSPORT_" .. instance_name, key, value, ...)\n'
 wrapper_content = wrapper_content .. ' end\n'
 wrapper_content = wrapper_content .. ' return original_SetExtState(section, key, value, ...)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 wrapper_content = wrapper_content .. 'r.DeleteExtState = function(section, key, ...)\n'
 wrapper_content = wrapper_content .. ' if section == "TK_TRANSPORT" then\n'
 wrapper_content = wrapper_content .. ' return original_DeleteExtState("TK_TRANSPORT_" .. instance_name, key, ...)\n'
 wrapper_content = wrapper_content .. ' end\n'
 wrapper_content = wrapper_content .. ' return original_DeleteExtState(section, key, ...)\n'
 wrapper_content = wrapper_content .. 'end\n\n'
 wrapper_content = wrapper_content .. 'dofile("' .. escaped_path .. '")\n'
 
 local file = io.open(new_filepath, "w")
 if file then
 file:write(wrapper_content)
 file:close()
 r.AddRemoveReaScript(true, 0, new_filepath, true)
 r.ShowMessageBox("Instance created successfully!\n\nFile: " .. new_filename .. "\n\nThis wrapper will always use the latest version of the main script.", "Instance Manager", 0)
 else
 r.ShowMessageBox("Error: Could not create instance file", "Instance Manager", 0)
 end
end

function ListInstanceFiles()
 local files = {}
 local i = 0
 
 repeat
 local file = r.EnumerateFiles(script_path, i)
 if file and file:match("^TK_TRANSPORT_.*%.lua$") and file ~= "TK_TRANSPORT.lua" then
 files[#files + 1] = file:gsub("%.lua$", "")
 end
 i = i + 1
 until not file
 
 return files
end

function LaunchInstance(instance_name)
 local script_file = script_path .. instance_name .. ".lua"
 
 if not r.file_exists(script_file) then
 r.ShowMessageBox("Error: Script file not found:\n" .. script_file, "Instance Manager", 0)
 return
 end
 
 local command_id = r.AddRemoveReaScript(true, 0, script_file, false)
 if command_id and command_id ~= 0 then
 r.Main_OnCommand(command_id, 0)
 else
 r.Main_OnCommand(40015, 0) 
 r.ShowMessageBox("Script registered! Please search for '" .. instance_name .. "' in the Actions window and run it.", "Instance Manager", 0)
 end
end

function DeleteInstance(instance_name)
 local script_file = script_path .. instance_name .. ".lua"
 
 local result = r.ShowMessageBox("Are you sure you want to delete this instance?\n\n" .. instance_name .. "\n\nThis action cannot be undone.", "Delete Instance", 4)
 
 if result == 6 then 
  LaunchInstance(instance_name)
  
  r.AddRemoveReaScript(false, 0, script_file, true)
  os.remove(script_file)
 
  local clean_instance_name = instance_name:gsub("TK_TRANSPORT_", "")
  local current_buttons_file = script_path .. "tk_transport_buttons/current_buttons_" .. clean_instance_name .. ".json"
  os.remove(current_buttons_file)
 
  local section = "TK_TRANSPORT_" .. clean_instance_name
  r.DeleteExtState(section, "settings", true)
  r.DeleteExtState(section, "last_preset", true)
  r.DeleteExtState(section, "last_button_preset", true)
  r.DeleteExtState(section, "is_new_instance", true)
 
  r.ShowMessageBox("Instance deleted successfully!", "Instance Manager", 0)
 end
end

function EnvelopeOverride(main_window_width, main_window_height)
 if not settings.show_env_button then return end 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.env_x_px and ScalePosX(settings.env_x_px, main_window_width, settings) or (settings.env_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.env_y_px and ScalePosY(settings.env_y_px, main_window_height, settings) or (settings.env_y * main_window_height))
 local current_mode = "No override"
 for _, mode in ipairs(AUTOMATION_MODES) do
 -- "No override" is in the list too; its toggle is on by default, and treating it as an
 -- active override pushed a fourth color that was never popped (fresh installs crashed)
 if mode.name ~= "No override" and r.GetToggleCommandState(mode.command) == 1 then
 current_mode = mode.name
 local override_col = settings.env_override_active_color or mode_loop_active
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), GetButtonColorWithTransparency(override_col))
 break
 end
 end

 if current_mode == "No override" then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), GetButtonColorWithTransparency(settings.env_button_color or settings.button_normal))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(settings.env_button_color_hover or settings.button_hovered))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(settings.env_button_color_active or settings.button_active))
 else
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(settings.env_button_color_hover or settings.button_hovered))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(settings.env_button_color_active or settings.button_active))
 end

 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.env_button_rounding or 0)

 if font_env then r.ImGui_PushFont(ctx, font_env, settings.env_font_size or settings.font_size) end
 local env_text_col = settings.env_text_color or 0xFFFFFFFF
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), env_text_col)
 local env_btn_text = "ENV"
 if r.ImGui_Button(ctx, env_btn_text) or r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "AutomationMenu")
 end
 local env_hovered = r.ImGui_IsItemHovered(ctx)
 local env_active = r.ImGui_IsItemActive(ctx)
 r.ImGui_PopStyleColor(ctx)
 if font_env then r.ImGui_PopFont(ctx) end
 
 if (env_hovered or env_active) then
  local overlay_text_col = env_active and (settings.env_text_color_active or env_text_col) or (settings.env_text_color_hover or env_text_col)
  if overlay_text_col ~= env_text_col then
   local dl = r.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
   if font_env then r.ImGui_PushFont(ctx, font_env, settings.env_font_size or settings.font_size) end
   local text_w, text_h = r.ImGui_CalcTextSize(ctx, env_btn_text)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   local bg_col = env_active and (settings.env_button_color_active or 0x555555FF) or (settings.env_button_color_hover or 0x444444FF)
   r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.env_button_rounding or 0)
   r.ImGui_DrawList_AddTextEx(dl, font_env or r.ImGui_GetFont(ctx), settings.env_font_size or settings.font_size, text_x, text_y, overlay_text_col, env_btn_text)
   if font_env then r.ImGui_PopFont(ctx) end
  end
 end
 
 if settings.env_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.env_border_color or 0xFFFFFFFF
 local border_thickness = settings.env_border_size or 1.0
 local rounding = settings.env_button_rounding or 0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
 end
 
 r.ImGui_PopStyleVar(ctx, 2) 
 
 StoreElementRect("env")

 r.ImGui_PopStyleColor(ctx, 3)

 if r.ImGui_BeginPopup(ctx, "AutomationMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 local envelopes_visible = r.GetToggleCommandState(40926) == 1
 if r.ImGui_MenuItem(ctx, "Toggle all active track envelopes", nil, envelopes_visible) then
 r.Main_OnCommand(40926, 0)
 end
 r.ImGui_Separator(ctx)
 for _, mode in ipairs(AUTOMATION_MODES) do
 if r.ImGui_MenuItem(ctx, mode.name, nil, current_mode == mode.name) then
 r.Main_OnCommand(mode.command, 0)
 end
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
end

function ShowPlaySyncMenu()
 if settings.edit_mode then return end
 if r.ImGui_IsItemClicked(ctx, 1) then 
 r.ImGui_OpenPopup(ctx, "SyncMenu")
 end
 if r.ImGui_BeginPopup(ctx, "SyncMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, "Timecode Sync Settings") then
 r.Main_OnCommand(40619, 0)
 end
 if r.ImGui_MenuItem(ctx, "Toggle Timecode Sync") then
 r.Main_OnCommand(40620, 0)
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
end

function ShowRecordMenu()
 if settings.edit_mode then return end
 if r.ImGui_IsItemClicked(ctx, 1) then 
 r.ImGui_OpenPopup(ctx, "RecordMenu")
 end
 
 if r.ImGui_BeginPopup(ctx, "RecordMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, "Normal Record Mode") then
 r.Main_OnCommand(40252, 0)
 end
 if r.ImGui_MenuItem(ctx, "Selected Item Auto-Punch") then
 r.Main_OnCommand(40253, 0)
 end
 if r.ImGui_MenuItem(ctx, "Time Selection Auto-Punch") then
 r.Main_OnCommand(40076, 0)
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
end

local function DrawTransportButtonBorder(ctx, mode_suffix)
 local mode_show_border = settings["transport_show_border" .. mode_suffix]
 if mode_show_border == nil then mode_show_border = false end
 
 local mode_border_color = settings["transport_border_color" .. mode_suffix]
 if mode_border_color == nil then mode_border_color = 0xFFFFFFFF end
 
 local mode_border_size = settings["transport_border_size" .. mode_suffix]
 if mode_border_size == nil then mode_border_size = 1.0 end
 
 local mode_rounding = settings["transport_button_rounding" .. mode_suffix]
 if mode_rounding == nil then mode_rounding = 0 end
 
 if mode_show_border and settings.transport_mode ~= 1 then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 
 if mode_border_size < 2.0 then
 local offset = 0.5
 min_x = min_x + offset
 min_y = min_y + offset
 max_x = max_x - offset
 max_y = max_y - offset
 end
 
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, mode_border_color, mode_rounding, nil, mode_border_size)
 end
end

function Transport_Buttons(main_window_width, main_window_height)
 if settings.show_transport and not transport_was_visible then
 UpdateCustomImages()
 end
 transport_was_visible = settings.show_transport
 if not settings.show_transport then return end
 local allow_input = not settings.edit_mode

 local mode_suffix = ""
 if settings.transport_mode == 0 then
 mode_suffix = "_text"
 elseif settings.transport_mode == 1 then
 mode_suffix = "_graphic"
 elseif settings.transport_mode == 2 then
 mode_suffix = "_custom"
 end
 
 local mode_rounding = settings["transport_button_rounding" .. mode_suffix]
 if mode_rounding == nil then mode_rounding = 0 end
 
 local mode_play_active = settings["play_active" .. mode_suffix]
 if mode_play_active == nil then mode_play_active = 0x00FF00FF end
 
 local mode_record_active = settings["record_active" .. mode_suffix]
 if mode_record_active == nil then mode_record_active = 0xFF0000FF end
 
 local mode_pause_active = settings["pause_active" .. mode_suffix]
 if mode_pause_active == nil then mode_pause_active = 0xFFFF00FF end
 
 local mode_loop_active = settings["loop_active" .. mode_suffix]
 if mode_loop_active == nil then mode_loop_active = 0x00FFFFFF end

 local mode_show_button_bg = settings["transport_show_button_bg" .. mode_suffix]
 if mode_show_button_bg == nil then mode_show_button_bg = false end

 local mode_icon_color = settings["transport_icon_color" .. mode_suffix]
 if mode_icon_color == nil then mode_icon_color = 0xFFFFFFFF end

 local mode_bg_color = settings["transport_bg_color" .. mode_suffix]
 if mode_bg_color == nil then mode_bg_color = 0x333333FF end
 local mode_bg_hover = settings["transport_bg_hover" .. mode_suffix]
 if mode_bg_hover == nil then mode_bg_hover = 0x555555FF end
 local mode_bg_active = settings["transport_bg_active" .. mode_suffix]
 if mode_bg_active == nil then mode_bg_active = 0x777777FF end
 local mode_bg_padding = settings["transport_bg_padding" .. mode_suffix]
 if mode_bg_padding == nil then mode_bg_padding = 4 end
 local mode_bg_padding_x = settings["transport_bg_padding_x" .. mode_suffix]
 if mode_bg_padding_x == nil then mode_bg_padding_x = mode_bg_padding end
 local mode_bg_rounding = settings["transport_bg_rounding" .. mode_suffix]
 if mode_bg_rounding == nil then mode_bg_rounding = 6 end
 local mode_bg_border = settings["transport_bg_border" .. mode_suffix]
 if mode_bg_border == nil then mode_bg_border = false end
 local mode_bg_border_color = settings["transport_bg_border_color" .. mode_suffix]
 if mode_bg_border_color == nil then mode_bg_border_color = 0xFFFFFFFF end
 local mode_bg_border_size = settings["transport_bg_border_size" .. mode_suffix]
 if mode_bg_border_size == nil then mode_bg_border_size = 1.0 end

 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), mode_rounding)

 local tfsize = settings.transport_font_size or settings.font_size
 
 local mode_button_size = settings["transport_button_size" .. mode_suffix]
 if mode_button_size == nil then mode_button_size = 1.0 end
 
 local mode_spacing = settings["transport_spacing" .. mode_suffix]
 if mode_spacing == nil then mode_spacing = 1.0 end
 
 local buttonSize_graphic = 30 * mode_button_size 
 local buttonSize_text = (tfsize * 1.1) * mode_button_size 
 local buttonSize = settings.use_graphic_buttons and buttonSize_graphic or buttonSize_text
 
 local spacing_graphic = math.floor(buttonSize_graphic * 0.2 * mode_spacing)
 local spacing_text = math.floor(buttonSize_text * 0.2 * mode_spacing)
 local spacing = settings.use_graphic_buttons and spacing_graphic or spacing_text
 local button_order = settings.transport_button_order or DEFAULT_BUTTON_ORDER
 local count = #button_order
 local perButtonWidth_text = buttonSize_text * 1.7 

 local drawList = r.ImGui_GetWindowDrawList(ctx)
 if font_transport then r.ImGui_PushFont(ctx, font_transport, settings.transport_font_size or settings.font_size) end

 local sizes = nil
 local widths_text = nil
 local total_width
 if settings.use_graphic_buttons then
 local gis = settings.custom_image_size or 1.0
 local function sz(use_flag, img_handle, per)
 local base = buttonSize_graphic * gis
 local val = base
 if settings.transport_mode ~= 1 and use_flag and img_handle then
 local ok = true
 if r.ImGui_ValidatePtr then ok = r.ImGui_ValidatePtr(img_handle, 'ImGui_Image*') end
 if ok then val = base * (per or 1.0) end
 end
 -- Clamp to window height to prevent overflow (unless switched off in Settings > Size)
 if settings["transport_fit_height" .. mode_suffix] ~= false and val > main_window_height - 4 then val = main_window_height - 4 end
 return val
 end
 sizes = {
 rewind = sz(settings.use_custom_rewind_image, transport_custom_images.rewind, settings.custom_rewind_image_size),
 play = sz(settings.use_custom_play_image, transport_custom_images.play, settings.custom_play_image_size),
 stop = sz(settings.use_custom_stop_image, transport_custom_images.stop, settings.custom_stop_image_size),
 pause = sz(settings.use_custom_pause_image, transport_custom_images.pause, settings.custom_pause_image_size),
 rec = sz(settings.use_custom_record_image, transport_custom_images.record, settings.custom_record_image_size),
 loop = sz(settings.use_custom_loop_image, transport_custom_images.loop, settings.custom_loop_image_size),
 forward = sz(settings.use_custom_forward_image, transport_custom_images.forward, settings.custom_forward_image_size),
 }
 total_width = spacing * (count - 1)
 for _, bname in ipairs(button_order) do
 local bdef = TRANSPORT_BTN_DEFS[bname]
 if bdef then total_width = total_width + sizes[bdef.size_key] end
 end
 if mode_show_button_bg then
 total_width = total_width + mode_bg_padding_x * 2 * count
 end
 else
 widths_text = {}
 local pad = math.floor(buttonSize_text * 0.6) 
 for _, bname in ipairs(button_order) do
 local bdef = TRANSPORT_BTN_DEFS[bname]
 if bdef then
 local tw, _ = r.ImGui_CalcTextSize(ctx, bdef.id)
 widths_text[bname] = math.max(tw + pad, perButtonWidth_text)
 end
 end
 total_width = spacing * (count - 1)
 for _, bname in ipairs(button_order) do
 if widths_text[bname] then total_width = total_width + widths_text[bname] end
 end
 end

 local mode_center = settings["center_transport" .. mode_suffix]
 if mode_center == nil then mode_center = true end 
 
 local mode_x = settings["transport_x" .. mode_suffix]
 if mode_x == nil then mode_x = 0.5 end 
 
 local mode_y = settings["transport_y" .. mode_suffix]
 if mode_y == nil then mode_y = 0.5 end  
 
 local mode_x_px = settings["transport_x" .. mode_suffix .. "_px"]
 local mode_y_px = settings["transport_y" .. mode_suffix .. "_px"]
 
 local base_x_px, base_y_px
 
 if mode_center then
 base_x_px = math.max(0, math.floor((main_window_width - total_width) / 2))
 else
 if mode_x_px then
 base_x_px = ScalePosX(mode_x_px, main_window_width, settings)
 else
 base_x_px = math.floor(mode_x * main_window_width)
 end
 end
 
 if mode_y_px then
 base_y_px = ScalePosY(mode_y_px, main_window_height, settings)
 else
 base_y_px = math.floor(mode_y * main_window_height)
 end

 group_min_x, group_min_y, group_max_x, group_max_y = nil, nil, nil, nil

 local function GetButtonColor()
 local mode_suffix = ""
 if settings.transport_mode == 0 then
 mode_suffix = "_text"
 elseif settings.transport_mode == 1 then
 mode_suffix = "_graphic"
 elseif settings.transport_mode == 2 then
 mode_suffix = "_custom"
 end
 
 local default_normal = 0x333333FF
 local default_hover = 0x555555FF
 local default_active = 0x777777FF
 
 local color
 if r.ImGui_IsItemActive(ctx) then
 color = settings["transport_button_active" .. mode_suffix]
 color = color ~= nil and color or default_active
 elseif r.ImGui_IsItemHovered(ctx) then
 color = settings["transport_button_hover" .. mode_suffix]
 color = color ~= nil and color or default_hover
 else
 color = settings["transport_button_normal" .. mode_suffix]
 color = color ~= nil and color or default_normal
 end
 
 
 return color
 end

 local function GetBgColor()
 local color
 if r.ImGui_IsItemActive(ctx) then
 color = mode_bg_active
 elseif r.ImGui_IsItemHovered(ctx) then
 color = mode_bg_hover
 else
 color = mode_bg_color
 end
 return color
 end

 local function DrawButtonBg(pos_x, pos_y, btn_size, bg_col)
 local pad_y = mode_bg_padding
 local pad_x = mode_bg_padding_x
 r.ImGui_DrawList_AddRectFilled(drawList,
 pos_x - pad_x, pos_y - pad_y,
 pos_x + btn_size + pad_x, pos_y + btn_size + pad_y,
 bg_col, mode_bg_rounding)
 if mode_bg_border then
 r.ImGui_DrawList_AddRect(drawList,
 pos_x - pad_x, pos_y - pad_y,
 pos_x + btn_size + pad_x, pos_y + btn_size + pad_y,
 mode_bg_border_color, mode_bg_rounding, nil, mode_bg_border_size)
 end
 end

 local function update_group_bounds()
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 if group_min_x then
 group_min_x = math.min(group_min_x, min_x)
 group_min_y = math.min(group_min_y, min_y)
 group_max_x = math.max(group_max_x, max_x)
 group_max_y = math.max(group_max_y, max_y)
 else
 group_min_x, group_min_y, group_max_x, group_max_y = min_x, min_y, max_x, max_y
 end
 end

 if settings.use_graphic_buttons then
 local x = base_x_px
 local pos_x, pos_y
 local pad = mode_show_button_bg and mode_bg_padding_x or 0
 local active_colors = {
 play = mode_play_active,
 pause = mode_pause_active,
 record = mode_record_active,
 loop = mode_loop_active,
 }

 for _, btn_name in ipairs(button_order) do
 local def = TRANSPORT_BTN_DEFS[btn_name]
 if def then
 local btn_size = sizes[def.size_key]
 local is_active = false
 if btn_name == "play" then is_active = r.GetPlayState() & 1 == 1
 elseif btn_name == "pause" then is_active = r.GetPlayState() & 2 == 2
 elseif btn_name == "record" then is_active = r.GetToggleCommandState(COMMANDS.RECORD) == 1
 elseif btn_name == "loop" then is_active = r.GetToggleCommandState(COMMANDS.REPEAT) == 1
 end

 r.ImGui_SetCursorPosX(ctx, x)
 r.ImGui_SetCursorPosY(ctx, base_y_px)
 pos_x, pos_y = r.ImGui_GetCursorScreenPos(ctx)
 do
 local btn_w = btn_size + pad * 2
 local btn_h = btn_size + pad * 2
 local clicked = r.ImGui_InvisibleButton(ctx, def.id, btn_w, btn_h)
 if allow_input and clicked then r.Main_OnCommand(def.command, 0) end
 end
 DrawTransportButtonBorder(ctx, mode_suffix)
 update_group_bounds()
 if btn_name == "play" then ShowPlaySyncMenu() end
 if btn_name == "record" then ShowRecordMenu() end

 local set_img = settings.transport_mode == 1 and TransportImageSetImage(def.custom_img)
 if set_img then
 if mode_show_button_bg then
 local active_col = active_colors[btn_name]
 DrawButtonBg(pos_x + pad, pos_y + pad, btn_size, (is_active and active_col) or GetBgColor())
 end
 local frame = is_active and 2 or (r.ImGui_IsItemHovered(ctx) and 1 or 0)
 r.ImGui_DrawList_AddImage(drawList, set_img, pos_x + pad, pos_y + pad, pos_x + pad + btn_size, pos_y + pad + btn_size, frame / 3, 0, (frame + 1) / 3, 1)
 elseif settings.transport_mode ~= 1 and settings[def.use_custom] and transport_custom_images[def.custom_img] and (not r.ImGui_ValidatePtr or r.ImGui_ValidatePtr(transport_custom_images[def.custom_img], 'ImGui_Image*')) then
 local uv_x = r.ImGui_IsItemHovered(ctx) and 0.33 or 0
 if is_active then uv_x = 0.66 end
 r.ImGui_DrawList_AddImageRounded(drawList, transport_custom_images[def.custom_img], pos_x + pad, pos_y + pad, pos_x + pad + btn_size, pos_y + pad + btn_size, uv_x, 0, uv_x + 0.33, 1, 0xFFFFFFFF, mode_rounding)
 else
 if mode_show_button_bg then
 local active_col = active_colors[btn_name]
 local bg_col = (is_active and active_col) or GetBgColor()
 DrawButtonBg(pos_x + pad, pos_y + pad, btn_size, bg_col)
 local graphics = DrawTransportGraphics(drawList, pos_x + pad, pos_y + pad, btn_size, mode_icon_color)
 if def.draw_fn == "DrawArrows" then
 graphics.DrawArrows(pos_x + pad, pos_y + pad, btn_size, def.draw_arg)
 else
 graphics[def.draw_fn](pos_x + pad, pos_y + pad, btn_size)
 end
 else
 local active_col = active_colors[btn_name]
 local btn_color = (is_active and active_col) or GetButtonColor()
 local graphics = DrawTransportGraphics(drawList, pos_x, pos_y, btn_size, btn_color)
 if def.draw_fn == "DrawArrows" then
 graphics.DrawArrows(pos_x, pos_y, btn_size, def.draw_arg)
 else
 graphics[def.draw_fn](pos_x, pos_y, btn_size)
 end
 end
 end
 x = x + btn_size + pad * 2 + spacing
 end
 end

 else
 local padding_y = math.floor(buttonSize_text * 0.15)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 0, padding_y)
 
 local mode_normal = settings["transport_button_normal" .. mode_suffix]
 if mode_normal == nil then mode_normal = 0x333333FF end
 local mode_hover = settings["transport_button_hover" .. mode_suffix]
 if mode_hover == nil then mode_hover = 0x555555FF end
 local mode_active = settings["transport_button_active" .. mode_suffix]
 if mode_active == nil then mode_active = 0x777777FF end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), mode_normal)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), mode_hover)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), mode_active)
 
 local buttonHeight = buttonSize_text + (padding_y * 2)
 
 local clicked
 local x = base_x_px
 local w = widths_text or {}
 local active_colors = {
 play = mode_play_active,
 pause = mode_pause_active,
 record = mode_record_active,
 loop = mode_loop_active,
 }

 for _, btn_name in ipairs(button_order) do
 local def = TRANSPORT_BTN_DEFS[btn_name]
 if def then
 local is_active = false
 if btn_name == "play" then is_active = r.GetPlayState() & 1 == 1
 elseif btn_name == "pause" then is_active = r.GetPlayState() & 2 == 2
 elseif btn_name == "record" then is_active = r.GetToggleCommandState(COMMANDS.RECORD) == 1
 elseif btn_name == "loop" then is_active = r.GetToggleCommandState(COMMANDS.REPEAT) == 1
 end
 local active_col = active_colors[btn_name]

 r.ImGui_SetCursorPosX(ctx, x)
 r.ImGui_SetCursorPosY(ctx, base_y_px)
 if is_active and active_col then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), active_col) end
 clicked = r.ImGui_Button(ctx, def.id, w[btn_name] or perButtonWidth_text, buttonHeight)
 DrawTransportButtonBorder(ctx, mode_suffix)
 if allow_input and clicked then r.Main_OnCommand(def.command, 0) end
 if is_active and active_col then r.ImGui_PopStyleColor(ctx) end
 update_group_bounds()
 if btn_name == "play" then ShowPlaySyncMenu() end
 if btn_name == "record" then ShowRecordMenu() end
 x = x + (w[btn_name] or perButtonWidth_text) + spacing
 end
 end
 
 r.ImGui_PopStyleColor(ctx, 3)
 
 r.ImGui_PopStyleVar(ctx, 1)
 end

 r.ImGui_PopStyleVar(ctx, 2) 

 if font_transport then r.ImGui_PopFont(ctx) end
 if group_min_x then
 StoreElementRectUnion("transport", group_min_x, group_min_y, group_max_x, group_max_y)
 end
end

function MasterVolumeSlider(main_window_width, main_window_height)
 if not settings.show_master_volume then return end
 
 local allow_input = not settings.edit_mode
 
 local master_track = r.GetMasterTrack(0)
 if not master_track then return end
 
 local volume_linear = r.GetMediaTrackInfo_Value(master_track, "D_VOL")
 
 local volume_db
 if volume_linear < 0.0000000298023223876953125 then
 volume_db = -150.0
 elseif volume_linear > 3.981071705534969 then
 volume_db = 12.0
 else
 volume_db = 20.0 * math.log(volume_linear, 10)
 end
 
 local pos_x = settings.master_volume_x_px and ScalePosX(settings.master_volume_x_px, main_window_width, settings) 
 or ((settings.master_volume_x or 0.5) * main_window_width)
 local pos_y = settings.master_volume_y_px and ScalePosY(settings.master_volume_y_px, main_window_height, settings) 
 or ((settings.master_volume_y or 0.7) * main_window_height)
 
 r.ImGui_SetCursorPosX(ctx, pos_x)
 r.ImGui_SetCursorPosY(ctx, pos_y)
 
 local slider_width = settings.master_volume_width or 150
 local style = settings.master_volume_style or 0
 local display_mode = settings.master_volume_display or 0
 
 local percentage = math.floor(((volume_db + 60) / 72) * 100 + 0.5)
 if percentage < 0 then percentage = 0 end
 if percentage > 100 then percentage = 100 end
 
 if style == 1 then
 local slider_height = settings.master_volume_height or 20
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 
 r.ImGui_InvisibleButton(ctx, "##MasterVolumeFader", slider_width, slider_height)
 
 if allow_input and r.ImGui_IsItemActive(ctx) then
 local mouse_x, _ = r.ImGui_GetMousePos(ctx)
 local rel_x = mouse_x - screen_x
 local new_pct = (rel_x / slider_width) * 100
 new_pct = math.max(0, math.min(100, new_pct))
 local new_db = (new_pct / 100) * 72 - 60
 local new_volume_linear = 10.0 ^ (new_db / 20.0)
 r.SetMediaTrackInfo_Value(master_track, "D_VOL", new_volume_linear)
 end
 
 if allow_input and r.ImGui_IsItemClicked(ctx, 1) then
 r.SetMediaTrackInfo_Value(master_track, "D_VOL", 1.0)
 end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local bg_color = settings.master_volume_slider_bg or 0x808080FF
 local fill_color = settings.master_volume_grab or 0x00AA00FF
 local text_color = settings.master_volume_text_color or 0xFFFFFFFF
 local border_color = settings.master_volume_border_color or 0xFFFFFFFF
 
 local fill_width = (percentage / 100) * slider_width
 
 local rounding = settings.master_volume_rounding or 0.0
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + slider_width, screen_y + slider_height, bg_color, rounding)
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + fill_width, screen_y + slider_height, fill_color, rounding)
 
 if settings.master_volume_show_border then
 local border_size = settings.master_volume_border_size or 1.0
 r.ImGui_DrawList_AddRect(draw_list, screen_x, screen_y, screen_x + slider_width, screen_y + slider_height, border_color, rounding, 0, border_size)
 end
 
 if font_master_volume then 
 r.ImGui_PushFont(ctx, font_master_volume, settings.master_volume_font_size or settings.font_size)
 end
 
 local display_text = display_mode == 0 and string.format("%.1f dB", volume_db) or string.format("%d%%", percentage)
 local text_width, text_height = r.ImGui_CalcTextSize(ctx, display_text)
 local text_x = screen_x + (slider_width - text_width) / 2
 local text_y = screen_y + (slider_height - text_height) / 2
 r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, display_text)
 
 if font_master_volume then 
 r.ImGui_PopFont(ctx)
 end
 
 local min_x, min_y = screen_x, screen_y
 local max_x, max_y = screen_x + slider_width, screen_y + slider_height
 
 local show_label = settings.show_master_volume_label
 if show_label == nil then show_label = true end 
 
 if show_label then
 r.ImGui_SameLine(ctx)
 if font_master_volume then 
 r.ImGui_PushFont(ctx, font_master_volume, settings.master_volume_font_size or settings.font_size) 
 end
 r.ImGui_Text(ctx, "Master")
 if font_master_volume then 
 r.ImGui_PopFont(ctx) 
 end
 
 local label_max_x, label_max_y = r.ImGui_GetItemRectMax(ctx)
 max_x = label_max_x
 max_y = math.max(max_y, label_max_y)
 end
 
 StoreElementRectUnion("master_volume", min_x, min_y, max_x, max_y)
 else
 local rounding = settings.master_volume_rounding or 0.0
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), rounding)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), settings.master_volume_grab or 0xFFFFFFFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), settings.master_volume_grab_active or 0xAAAAAAFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.master_volume_slider_bg or 0x333333FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), settings.master_volume_slider_active or 0x555555FF)
 if settings.master_volume_text_color then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.master_volume_text_color)
 end
 
 if font_master_volume then 
 r.ImGui_PushFont(ctx, font_master_volume, settings.master_volume_font_size or settings.font_size) 
 end
 
 r.ImGui_PushItemWidth(ctx, slider_width)
 
 local display_text = display_mode == 0 and "%.1f dB" or "%d%%"
 local display_value = display_mode == 0 and volume_db or percentage
 local rv, new_value
 
 if display_mode == 0 then
 rv, new_value = r.ImGui_SliderDouble(ctx, "##MasterVolume", display_value, -60.0, 12.0, display_text)
 else
 rv, new_value = r.ImGui_SliderInt(ctx, "##MasterVolume", display_value, 0, 100, display_text)
 end
 
 if allow_input and rv then
 local new_volume_linear
 if display_mode == 0 then
 if new_value <= -150.0 then
 new_volume_linear = 0.0
 else
 new_volume_linear = 10.0 ^ (new_value / 20.0)
 end
 else
 local new_db = (new_value / 100) * 72 - 60
 new_volume_linear = 10.0 ^ (new_db / 20.0)
 end
 
 r.SetMediaTrackInfo_Value(master_track, "D_VOL", new_volume_linear)
 end
 
 if allow_input and r.ImGui_IsItemClicked(ctx, 1) then
 r.SetMediaTrackInfo_Value(master_track, "D_VOL", 1.0) 
 end
 
 r.ImGui_PopItemWidth(ctx)
 
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 
 if settings.master_volume_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local border_color = settings.master_volume_border_color or 0xFFFFFFFF
 local border_size = settings.master_volume_border_size or 1.0
 local border_rounding = settings.master_volume_rounding or 0.0
 
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_color, border_rounding, nil, border_size)
 end
 
 local show_label = settings.show_master_volume_label
 if show_label == nil then show_label = true end 
 
 if show_label then
 r.ImGui_SameLine(ctx)
 r.ImGui_Text(ctx, "Master")
 
 local label_max_x, label_max_y = r.ImGui_GetItemRectMax(ctx)
 max_x = label_max_x
 max_y = math.max(max_y, label_max_y)
 end
 
 if font_master_volume then 
 r.ImGui_PopFont(ctx) 
 end
 
 local color_count = settings.master_volume_text_color and 5 or 4
 r.ImGui_PopStyleColor(ctx, color_count)
 
 r.ImGui_PopStyleVar(ctx, 2)
 
 StoreElementRectUnion("master_volume", min_x, min_y, max_x, max_y)
 end
end

MONITOR_HW_SEND_IDX = 0

function GetMonitorVolumeTrack()
 local master_track = r.GetMasterTrack(0)
 if not master_track then return nil end
 if r.GetTrackNumSends(master_track, 1) <= MONITOR_HW_SEND_IDX then return nil end
 return master_track
end

function GetMonitorVolumeDB()
 local master_track = GetMonitorVolumeTrack()
 if not master_track then return nil end

 local volume_linear = r.GetTrackSendInfo_Value(master_track, 1, MONITOR_HW_SEND_IDX, "D_VOL")

 if volume_linear < 0.0000000298023223876953125 then
 return -150.0
 elseif volume_linear > 3.981071705534969 then
 return 12.0
 end
 return 20.0 * math.log(volume_linear, 10)
end

function SetMonitorVolumeDB(volume_db)
 local master_track = GetMonitorVolumeTrack()
 if not master_track then return end

 local volume_linear = volume_db <= -150.0 and 0.0 or 10.0 ^ (volume_db / 20.0)
 r.SetTrackSendInfo_Value(master_track, 1, MONITOR_HW_SEND_IDX, "D_VOL", volume_linear)
end

function MonitorVolumeSlider(main_window_width, main_window_height)
 if not settings.show_monitor_volume then return end

 local allow_input = not settings.edit_mode

 local volume_db = GetMonitorVolumeDB()
 if not volume_db then
 r.ImGui_Text(ctx, "No hardware output on Master track")
 return
 end

 local pos_x = settings.monitor_volume_x_px and ScalePosX(settings.monitor_volume_x_px, main_window_width, settings) 
 or ((settings.monitor_volume_x or 0.5) * main_window_width)
 local pos_y = settings.monitor_volume_y_px and ScalePosY(settings.monitor_volume_y_px, main_window_height, settings) 
 or ((settings.monitor_volume_y or 0.7) * main_window_height)
 
 r.ImGui_SetCursorPosX(ctx, pos_x)
 r.ImGui_SetCursorPosY(ctx, pos_y)
 
 local slider_width = settings.monitor_volume_width or 150
 local style = settings.monitor_volume_style or 0
 local display_mode = settings.monitor_volume_display or 0
 
 local percentage = math.floor(((volume_db + 60) / 72) * 100 + 0.5)
 if percentage < 0 then percentage = 0 end
 if percentage > 100 then percentage = 100 end
 
 if style == 1 then
 local slider_height = settings.monitor_volume_height or 20
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 
 r.ImGui_InvisibleButton(ctx, "##MonitorVolumeFader", slider_width, slider_height)
 
 if allow_input and r.ImGui_IsItemActive(ctx) then
 local mouse_x, _ = r.ImGui_GetMousePos(ctx)
 local rel_x = mouse_x - screen_x
 local new_pct = (rel_x / slider_width) * 100
 new_pct = math.max(0, math.min(100, new_pct))
 local new_db = (new_pct / 100) * 72 - 60
 SetMonitorVolumeDB(new_db)
 end

 if allow_input and r.ImGui_IsItemClicked(ctx, 1) then
 SetMonitorVolumeDB(0.0)
 end

 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local bg_color = settings.monitor_volume_slider_bg or 0x808080FF
 local fill_color = settings.monitor_volume_grab or 0x00AA00FF
 local text_color = settings.monitor_volume_text_color or 0xFFFFFFFF
 local border_color = settings.monitor_volume_border_color or 0xFFFFFFFF
 
 local fill_width = (percentage / 100) * slider_width
 
 local rounding = settings.monitor_volume_rounding or 0.0
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + slider_width, screen_y + slider_height, bg_color, rounding)
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + fill_width, screen_y + slider_height, fill_color, rounding)
 
 if settings.monitor_volume_show_border then
 local border_size = settings.monitor_volume_border_size or 1.0
 r.ImGui_DrawList_AddRect(draw_list, screen_x, screen_y, screen_x + slider_width, screen_y + slider_height, border_color, rounding, 0, border_size)
 end
 
 if font_monitor_volume then 
 r.ImGui_PushFont(ctx, font_monitor_volume, settings.monitor_volume_font_size or settings.font_size)
 end
 
 local display_text = display_mode == 0 and string.format("%.1f dB", volume_db) or string.format("%d%%", percentage)
 local text_width, text_height = r.ImGui_CalcTextSize(ctx, display_text)
 local text_x = screen_x + (slider_width - text_width) / 2
 local text_y = screen_y + (slider_height - text_height) / 2
 r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, display_text)
 
 if font_monitor_volume then 
 r.ImGui_PopFont(ctx)
 end
 
 local min_x, min_y = screen_x, screen_y
 local max_x, max_y = screen_x + slider_width, screen_y + slider_height
 
 local show_label = settings.show_monitor_volume_label
 if show_label == nil then show_label = true end 
 
 if show_label then
 r.ImGui_SameLine(ctx)
 if font_monitor_volume then 
 r.ImGui_PushFont(ctx, font_monitor_volume, settings.monitor_volume_font_size or settings.font_size) 
 end
 r.ImGui_Text(ctx, "Monitor")
 if font_monitor_volume then 
 r.ImGui_PopFont(ctx) 
 end
 
 local label_max_x, label_max_y = r.ImGui_GetItemRectMax(ctx)
 max_x = label_max_x
 max_y = math.max(max_y, label_max_y)
 end
 
 StoreElementRectUnion("monitor_volume", min_x, min_y, max_x, max_y)
 else
 local rounding = settings.monitor_volume_rounding or 0.0
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), rounding)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), rounding)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), settings.monitor_volume_grab or 0xFFFFFFFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), settings.monitor_volume_grab_active or 0xAAAAAAFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.monitor_volume_slider_bg or 0x333333FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), settings.monitor_volume_slider_active or 0x555555FF)
 if settings.monitor_volume_text_color then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.monitor_volume_text_color)
 end
 
 if font_monitor_volume then 
 r.ImGui_PushFont(ctx, font_monitor_volume, settings.monitor_volume_font_size or settings.font_size) 
 end
 
 r.ImGui_PushItemWidth(ctx, slider_width)
 
 local display_text = display_mode == 0 and "%.1f dB" or "%d%%"
 local display_value = display_mode == 0 and volume_db or percentage
 local rv, new_value
 
 if display_mode == 0 then
 rv, new_value = r.ImGui_SliderDouble(ctx, "##MonitorVolume", display_value, -60.0, 12.0, display_text)
 else
 rv, new_value = r.ImGui_SliderInt(ctx, "##MonitorVolume", display_value, 0, 100, display_text)
 end
 
 if allow_input and rv then
 local new_db = display_mode == 0 and new_value or ((new_value / 100) * 72 - 60)
 SetMonitorVolumeDB(new_db)
 end

 if allow_input and r.ImGui_IsItemClicked(ctx, 1) then
 SetMonitorVolumeDB(0.0)
 end

 r.ImGui_PopItemWidth(ctx)
 
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 
 if settings.monitor_volume_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local border_color = settings.monitor_volume_border_color or 0xFFFFFFFF
 local border_size = settings.monitor_volume_border_size or 1.0
 local border_rounding = settings.monitor_volume_rounding or 0.0
 
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_color, border_rounding, nil, border_size)
 end
 
 local show_label = settings.show_monitor_volume_label
 if show_label == nil then show_label = true end 
 
 if show_label then
 r.ImGui_SameLine(ctx)
 r.ImGui_Text(ctx, "Monitor")
 
 local label_max_x, label_max_y = r.ImGui_GetItemRectMax(ctx)
 max_x = label_max_x
 max_y = math.max(max_y, label_max_y)
 end
 
 if font_monitor_volume then 
 r.ImGui_PopFont(ctx) 
 end
 
 local color_count = settings.monitor_volume_text_color and 5 or 4
 r.ImGui_PopStyleColor(ctx, color_count)
 
 r.ImGui_PopStyleVar(ctx, 2)
 
 StoreElementRectUnion("monitor_volume", min_x, min_y, max_x, max_y)
 end
end

-- Graphic mode transport symbols (redrawn in 2.1.1).
-- Every symbol is laid out once on a 24-unit grid and each of the 12 styles
-- draws those same shapes its own way, so all seven buttons share one size
-- and centre. The style numbers and names are unchanged, so presets keep
-- their style. Everything sits in this do-block: the main chunk is close to
-- Lua's limit on locals.
do
 local floor, sin, cos, pi, max, min, sqrt = math.floor, math.sin, math.cos, math.pi, math.max, math.min, math.sqrt

 local function bezier(x0, y0, x1, y1, x2, y2, out)
  for i = 0, 8 do
   local t = i / 8
   local a, b, c = (1 - t) * (1 - t), 2 * (1 - t) * t, t * t
   out[#out + 1] = a * x0 + b * x1 + c * x2
   out[#out + 1] = a * y0 + b * y1 + c * y2
  end
  return out
 end
 local function poly(...) return { t = "poly", p = { ... } } end
 local function rect(x1, y1, x2, y2, rnd) return { t = "rect", r = { x1, y1, x2, y2 }, rnd = rnd } end
 local function line(p) return { t = "line", p = p } end
 local function mirror(shapes)
  local out = {}
  for i, s in ipairs(shapes) do
   if s.t == "rect" then
    out[i] = rect(24 - s.r[3], s.r[2], 24 - s.r[1], s.r[4], s.rnd)
   else
    local p = {}
    for j = 1, #s.p, 2 do p[j] = 24 - s.p[j]; p[j + 1] = s.p[j + 1] end
    out[i] = { t = s.t, p = p }
   end
  end
  return out
 end

 local loop_top = bezier(5.5, 13, 5.5, 9.6, 7.9, 8, {})
 loop_top[#loop_top + 1] = 16.4; loop_top[#loop_top + 1] = 8
 local loop_bottom = bezier(18.5, 11, 18.5, 14.4, 16.1, 16, {})
 loop_bottom[#loop_bottom + 1] = 7.6; loop_bottom[#loop_bottom + 1] = 16

 local GLYPHS = {
  play = { poly(8, 5.2, 8, 18.8, 19.2, 12) },
  stop = { rect(6.5, 6.5, 17.5, 17.5, 1.2) },
  pause = { rect(6.5, 5.5, 10.3, 18.5, 1), rect(13.7, 5.5, 17.5, 18.5, 1) },
  record = { { t = "circle", c = { 12, 12, 6.6 } } },
  -- go to start: a bar and a double triangle (actions 40042 / 40043)
  rewind = { rect(4.6, 6, 6.6, 18, 0.6), poly(13.2, 6, 13.2, 18, 7.2, 12), poly(19.6, 6, 19.6, 18, 13.6, 12) },
  loop = { line(loop_top), poly(15.6, 5, 15.6, 11, 19.6, 8), line(loop_bottom), poly(8.4, 13, 8.4, 19, 4.4, 16) },
 }
 GLYPHS.forward = mirror(GLYPHS.rewind)

 -- how large the 24-unit grid is drawn in the button box, per style; styles
 -- with their own plate fill the box, the others are drawn a bit larger so
 -- the symbols keep about the size the old styles had
 local ZOOM = { [0] = 1.25, 1.25, 1.25, 1.4, 1.1, 1, 1.2, 1.15, 1.2, 1, 1, 1.2 }

 -- the drawing state of the button being drawn
 local dl, ox, oy, u, base_a, rgb = nil, 0, 0, 1, 255, 0xFFFFFF00
 local vk, vdx, vdy = 1, 0, 0 -- extra scale and shift in grid units

 local function SX(gx) return ox + ((gx - 12) * vk + vdx) * u end
 local function SY(gy) return oy + ((gy - 12) * vk + vdy) * u end
 local function view(k, dx, dy) vk, vdx, vdy = k or 1, dx or 0, dy or 0 end
 local function col(a) -- the icon colour at a share of its own alpha
  local v = floor(base_a * a + 0.5)
  return rgb | (v > 255 and 255 or v)
 end
 local function fixed(hex, a) return (hex << 8) | floor(base_a * a + 0.5) end
 local function dark(a) return floor(base_a * a + 0.5) end
 local function px(w) local t = w * vk * u; return t < 1 and 1 or t end

 local function round_poly(p, rad)
  local out, n = {}, #p // 2
  for i = 0, n - 1 do
   local ia, ib, ic = (i + n - 1) % n, i, (i + 1) % n
   local ax, ay, bx, by, cx, cy = p[ia * 2 + 1], p[ia * 2 + 2], p[ib * 2 + 1], p[ib * 2 + 2], p[ic * 2 + 1], p[ic * 2 + 2]
   local v1x, v1y, v2x, v2y = ax - bx, ay - by, cx - bx, cy - by
   local l1, l2 = sqrt(v1x * v1x + v1y * v1y), sqrt(v2x * v2x + v2y * v2y)
   local d = min(rad, l1 / 2.2, l2 / 2.2)
   local p1x, p1y = bx + v1x / l1 * d, by + v1y / l1 * d
   local p2x, p2y = bx + v2x / l2 * d, by + v2y / l2 * d
   for j = 0, 5 do
    local t = j / 5
    local a, b, c = (1 - t) * (1 - t), 2 * (1 - t) * t, t * t
    out[#out + 1] = a * p1x + b * bx + c * p2x
    out[#out + 1] = a * p1y + b * by + c * p2y
   end
  end
  return out
 end

 -- filled convex polygon; ImGui anti-aliases it best in clockwise order
 local function fill_pts(p, c)
  local area, n = 0, #p
  for i = 1, n, 2 do
   local j = i + 2 > n and 1 or i + 2
   area = area + p[i] * p[j + 1] - p[j] * p[i + 1]
  end
  r.ImGui_DrawList_PathClear(dl)
  if area >= 0 then
   for i = 1, n, 2 do r.ImGui_DrawList_PathLineTo(dl, SX(p[i]), SY(p[i + 1])) end
  else
   for i = n - 1, 1, -2 do r.ImGui_DrawList_PathLineTo(dl, SX(p[i]), SY(p[i + 1])) end
  end
  r.ImGui_DrawList_PathFillConvex(dl, c)
 end
 local function stroke_pts(p, closed, w, c, caps)
  r.ImGui_DrawList_PathClear(dl)
  for i = 1, #p, 2 do r.ImGui_DrawList_PathLineTo(dl, SX(p[i]), SY(p[i + 1])) end
  r.ImGui_DrawList_PathStroke(dl, c, closed and r.ImGui_DrawFlags_Closed() or 0, px(w))
  if caps and not closed then -- ImGui has no round caps: add them
   local rad = px(w) / 2
   r.ImGui_DrawList_AddCircleFilled(dl, SX(p[1]), SY(p[2]), rad, c)
   r.ImGui_DrawList_AddCircleFilled(dl, SX(p[#p - 1]), SY(p[#p]), rad, c)
  end
 end
 local function fill_rect(x1, y1, x2, y2, rnd, c)
  r.ImGui_DrawList_AddRectFilled(dl, SX(x1), SY(y1), SX(x2), SY(y2), c, max(0, rnd * vk * u))
 end
 local function stroke_rect(x1, y1, x2, y2, rnd, w, c)
  r.ImGui_DrawList_AddRect(dl, SX(x1), SY(y1), SX(x2), SY(y2), c, max(0, rnd * vk * u), 0, px(w))
 end
 local function fill_circle(cx, cy, rad, c)
  r.ImGui_DrawList_AddCircleFilled(dl, SX(cx), SY(cy), rad * vk * u, c)
 end
 local function stroke_circle(cx, cy, rad, w, c)
  r.ImGui_DrawList_AddCircle(dl, SX(cx), SY(cy), rad * vk * u, c, 0, px(w))
 end
 local function ngon(cx, cy, rad, n, rot, c)
  local p = {}
  for i = 0, n - 1 do
   local a = rot + i * 2 * pi / n
   p[#p + 1] = cx + rad * cos(a); p[#p + 1] = cy + rad * sin(a)
  end
  fill_pts(p, c)
 end

 -- one shape, filled; rnd rounds polygon corners or overrides rect rounding
 local function fill(s, c, rnd, line_w)
  if s.t == "poly" then fill_pts(rnd and round_poly(s.p, rnd) or s.p, c)
  elseif s.t == "rect" then fill_rect(s.r[1], s.r[2], s.r[3], s.r[4], rnd or s.rnd, c)
  elseif s.t == "circle" then fill_circle(s.c[1], s.c[2], s.c[3], c)
  else stroke_pts(s.p, false, line_w or 2.1, c, true) end
 end
 local function outline(s, w, c)
  if s.t == "poly" then stroke_pts(s.p, true, w, c)
  elseif s.t == "rect" then stroke_rect(s.r[1], s.r[2], s.r[3], s.r[4], s.rnd, w, c)
  elseif s.t == "circle" then stroke_circle(s.c[1], s.c[2], s.c[3], w, c)
  else stroke_pts(s.p, false, w, c, true) end
 end
 -- the outline of a shape as points, for the sketched and cut styles
 local function outline_pts(s)
  if s.t == "poly" or s.t == "line" then return s.p, s.t == "poly" end
  if s.t == "rect" then
   local x1, y1, x2, y2 = s.r[1], s.r[2], s.r[3], s.r[4]
   return { x1, y1, x2, y1, x2, y2, x1, y2 }, true
  end
  local p = {}
  for i = 0, 23 do
   local a = i / 24 * 2 * pi
   p[#p + 1] = s.c[1] + s.c[3] * cos(a); p[#p + 1] = s.c[2] + s.c[3] * sin(a)
  end
  return p, true
 end
 local function inside(shapes, x, y)
  for _, s in ipairs(shapes) do
   if s.t == "rect" then
    if x >= s.r[1] and x <= s.r[3] and y >= s.r[2] and y <= s.r[4] then return true end
   elseif s.t == "circle" then
    local dx, dy = x - s.c[1], y - s.c[2]
    if dx * dx + dy * dy <= s.c[3] * s.c[3] then return true end
   elseif s.t == "poly" then
    local p, c, n = s.p, false, #s.p // 2
    local j = n
    for i = 1, n do
     local xi, yi, xj, yj = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
     if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then c = not c end
     j = i
    end
    if c then return true end
   else
    local p = s.p
    for i = 3, #p, 2 do
     local ax, ay, bx, by = p[i - 2], p[i - 1], p[i], p[i + 1]
     local dx, dy = bx - ax, by - ay
     local len = dx * dx + dy * dy
     local t = len > 0 and max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / len)) or 0
     local ex, ey = ax + t * dx - x, ay + t * dy - y
     if ex * ex + ey * ey < 1.25 * 1.25 then return true end
    end
   end
  end
  return false
 end
 local function hash(i) local v = sin(i * 127.1) * 43758.5; return v - floor(v) end
 local function centroid(p)
  local sx, sy, n = 0, 0, #p // 2
  for i = 1, #p, 2 do sx = sx + p[i]; sy = sy + p[i + 1] end
  return sx / n, sy / n
 end

 -- geometry that only depends on the symbol, worked out once
 local cache = {}
 local function cached(kind, name, build)
  local key = kind .. name
  if not cache[key] then cache[key] = build(GLYPHS[name], name) end
  return cache[key]
 end
-- Gaming: hand-drawn pixel art on an 11 x 11 grid (rows 2 to 8 shown here)
 local PIXELS = {
  play =   { "....#......", "....##.....", "....###....", "....####...", "....###....", "....##.....", "....#......" },
  stop =   { "...........", "...#####...", "...#####...", "...#####...", "...#####...", "...#####...", "..........." },
  pause =  { "...##.##...", "...##.##...", "...##.##...", "...##.##...", "...##.##...", "...##.##...", "...##.##..." },
  record = { "....###....", "...#####...", "..#######..", "..#######..", "..#######..", "...#####...", "....###...." },
  rewind = { ".#....#..#.", ".#...##.##.", ".#..######.", ".#.#######.", ".#..######.", ".#...##.##.", ".#....#..#." },
  loop =   { "......#....", "..######...", ".#....#....", ".#.......#.", "....#....#.", "...######..", "....#......" },
 }
 PIXELS.forward = {}
 for i, row in ipairs(PIXELS.rewind) do PIXELS.forward[i] = row:reverse() end
 local function pixel_cells(_, name)
  local cells = {}
  for j, row in ipairs(PIXELS[name]) do
   for i = 1, #row do
    if row:sub(i, i) == "#" then cells[#cells + 1] = i - 1; cells[#cells + 1] = j + 1 end
   end
  end
  return cells
 end
 local function sketch_lines(shapes) -- Organic: two loose hand-drawn passes
  local out = {}
  for k, s in ipairs(shapes) do
   local p, closed = outline_pts(s)
   local q = {}
   for i = 1, #p, 2 do q[#q + 1] = p[i]; q[#q + 1] = p[i + 1] end
   if closed then q[#q + 1] = p[1]; q[#q + 1] = p[2] end
   local dense = {}
   for i = 3, #q, 2 do
    local ax, ay, bx, by = q[i - 2], q[i - 1], q[i], q[i + 1]
    local steps = max(1, math.ceil(sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) / 1.2))
    for j = 0, steps - 1 do
     dense[#dense + 1] = ax + (bx - ax) * j / steps
     dense[#dense + 1] = ay + (by - ay) * j / steps
    end
   end
   if not closed then dense[#dense + 1] = q[#q - 1]; dense[#dense + 1] = q[#q] end
   for pass = 0, 1 do
    local pts = {}
    for i = 1, #dense, 2 do
     local n = (i + 1) // 2 - 1
     pts[#pts + 1] = dense[i] + (hash(n + pass * 91 + k * 13) - 0.5) * 0.75
     pts[#pts + 1] = dense[i + 1] + (hash(n * 3 + pass * 47 + k * 7) - 0.5) * 0.75
    end
    out[#out + 1] = { pts = pts, closed = closed, pass = pass }
   end
  end
  return out
 end
 local SHADES = { 1, 0.68, 0.84, 0.5 }
 local function facets(shapes) -- Crystal: cut faces from a point near the top left
  local out = {}
  for _, s in ipairs(shapes) do
   if s.t ~= "line" then
    local p = outline_pts(s)
    if s.t == "circle" then
     local q = {}
     for i = 1, #p, 6 do q[#q + 1] = p[i]; q[#q + 1] = p[i + 1] end
     p = q
    end
    local cx, cy = centroid(p)
    cx, cy = cx - 0.9, cy - 1.1
    local n = #p // 2
    for i = 0, n - 1 do
     local j = (i + 1) % n
     out[#out + 1] = { cx, cy, p[i * 2 + 1], p[i * 2 + 2], p[j * 2 + 1], p[j * 2 + 2], shade = SHADES[i % 4 + 1] }
    end
   end
  end
  return out
 end

 local BLACK = 0x00000000
 local STYLES = {
  [0] = function(sh) -- Filled
   for _, s in ipairs(sh) do fill(s, col(1), s.t == "poly" and 0.9 or nil) end
  end,
  [1] = function(sh) -- Outlined
   for _, s in ipairs(sh) do outline(s, 1.7, col(1)) end
  end,
  [2] = function(sh) -- Rounded
   for _, s in ipairs(sh) do
    if s.t == "rect" then
     fill(s, col(1), min(3, min(s.r[3] - s.r[1], s.r[4] - s.r[2]) / 2.2))
    elseif s.t == "line" then fill(s, col(1), nil, 2.6)
    else fill(s, col(1), 2.6) end
   end
  end,
  [3] = function(sh) -- Sharp: square corners; record becomes an octagon
   for _, s in ipairs(sh) do
    if s.t == "circle" then ngon(s.c[1], s.c[2], s.c[3] * 1.04, 8, pi / 8, col(1))
    elseif s.t == "rect" then fill(s, col(1), 0)
    elseif s.t == "line" then stroke_pts(s.p, false, 2.4, col(1))
    else fill(s, col(1)) end
   end
  end,
  [4] = function(sh) -- Alien: halo rings, a split afterimage and an eye
   stroke_circle(12, 12, 10.8, 0.6, col(0.22))
   stroke_circle(12, 12, 8.6, 0.4, col(0.12))
   for _, s in ipairs(sh) do
    local rnd = s.t == "poly" and 1.6 or nil
    view(1, -1.1, 0.2); fill(s, fixed(0x5AFFBE, 0.35), rnd)
    view(1, 1.1, -0.2); fill(s, fixed(0xBE78FF, 0.35), rnd)
    view()
   end
   local eye
   for _, s in ipairs(sh) do
    if s.t ~= "line" then eye = s; break end
   end
   for _, s in ipairs(sh) do fill(s, col(1), s.t == "poly" and 1.6 or nil) end
   if eye then
    local ex, ey
    if eye.t == "circle" then ex, ey = eye.c[1], eye.c[2]
    elseif eye.t == "rect" then ex, ey = (eye.r[1] + eye.r[3]) / 2, (eye.r[2] + eye.r[4]) / 2
    else ex, ey = centroid(eye.p) end
    fill_circle(ex, ey, 1.25, BLACK | dark(0.75))
   end
  end,
  [5] = function(sh) -- Retro: a raised tape-deck key with an engraved symbol
   fill_rect(2, 2.5, 22, 22.5, 2.2, BLACK | dark(0.55))
   fill_rect(2, 1.5, 22, 21.5, 2.2, col(0.16))
   fill_rect(3, 2.2, 21, 3.2, 1, col(0.35))
   for _, s in ipairs(sh) do
    view(0.62, 0.45, 0.45); fill(s, BLACK | dark(0.55))
    view(0.62); fill(s, col(0.95))
   end
   view()
  end,
  [6] = function(sh, name) -- Gaming: pixel art with a drop shadow
   local cells, c = cached("px", name, pixel_cells), 24 / 11
   for i = 1, #cells, 2 do
    local cx, cy = cells[i] * c, cells[i + 1] * c
    fill_rect(cx + 0.42 * c, cy + 0.42 * c, cx + 1.42 * c, cy + 1.42 * c, 0, BLACK | dark(0.6))
   end
   for i = 1, #cells, 2 do
    local cx, cy = cells[i] * c, cells[i + 1] * c
    fill_rect(cx + 0.06 * c, cy + 0.06 * c, cx + 0.94 * c, cy + 0.94 * c, 0, col(1))
   end
  end,
  [7] = function(sh) -- Neon: glow in layers around a bright tube
   for _, s in ipairs(sh) do
    if s.t ~= "line" then fill(s, col(0.10)) end
    for _, g in ipairs({ { 3.6, 0.07 }, { 2.6, 0.13 }, { 1.7, 0.28 }, { 0.9, 1 } }) do
     if s.t == "line" then stroke_pts(s.p, false, g[1] + 1.2, col(g[2]))
     else outline(s, g[1], col(g[2])) end
    end
   end
  end,
  [8] = function(sh, name) -- Organic: hand-drawn over a soft fill
   for _, s in ipairs(sh) do
    if s.t ~= "line" then fill(s, col(0.22), s.t == "poly" and 1.2 or nil) end
   end
   for _, l in ipairs(cached("sk", name, sketch_lines)) do
    stroke_pts(l.pts, l.closed, l.pass == 1 and 1.0 or 1.5, col(l.pass == 1 and 0.7 or 1))
   end
  end,
  [9] = function(sh) -- Industrial: steel plate, rivets, a stencilled symbol
   fill_rect(1.5, 1.5, 22.5, 22.5, 2, col(0.13))
   stroke_rect(1.5, 1.5, 22.5, 22.5, 2, 0.6, col(0.35))
   for _, p in ipairs({ { 4, 4 }, { 20, 4 }, { 4, 20 }, { 20, 20 } }) do
    fill_circle(p[1], p[2], 1, BLACK | dark(0.5))
    fill_circle(p[1] - 0.2, p[2] - 0.2, 0.75, col(0.55))
   end
   -- the stencil bridge: draw the symbol twice, clipped above and below a gap
   local g1, g2 = SY(11.55), SY(12.45)
   if g2 - g1 < 1 then g1 = (g1 + g2) / 2 - 0.5; g2 = g1 + 1 end
   local l, rt, t, b = SX(-12), SX(36), SY(-12), SY(36)
   for half = 1, 2 do
    if half == 1 then r.ImGui_DrawList_PushClipRect(dl, l, t, rt, g1, true)
    else r.ImGui_DrawList_PushClipRect(dl, l, g2, rt, b, true) end
    view(0.7)
    for _, s in ipairs(sh) do fill(s, col(0.95)) end
    view()
    r.ImGui_DrawList_PopClipRect(dl)
   end
  end,
  [10] = function(sh) -- Circus: a striped badge with the symbol in the middle
   for i = 0, 15 do
    local a1, a2 = i / 16 * 2 * pi, (i + 1) / 16 * 2 * pi
    fill_pts({ 12, 12, 12 + 11.2 * cos(a1), 12 + 11.2 * sin(a1), 12 + 11.2 * cos(a2), 12 + 11.2 * sin(a2) },
     col(i % 2 == 1 and 0.85 or 0.28))
   end
   fill_circle(12, 12, 8.3, BLACK | dark(0.75))
   stroke_circle(12, 12, 8.3, 0.5, col(0.9))
   view(0.58)
   for _, s in ipairs(sh) do fill(s, col(1), s.t == "poly" and 0.8 or nil) end
   view()
  end,
  [11] = function(sh, name) -- Crystal: cut facets in four shades and a sparkle
   for _, f in ipairs(cached("cr", name, facets)) do
    fill_pts({ f[1], f[2], f[3], f[4], f[5], f[6] }, col(f.shade))
   end
   for _, s in ipairs(sh) do
    if s.t == "line" then stroke_pts(s.p, false, 2.2, col(0.85), true)
    else outline(s, 0.5, col(1)) end
   end
   local sx, sy = 19, 5
   local star = { sx, sy - 2.2, sx + 0.5, sy - 0.5, sx + 2.2, sy, sx + 0.5, sy + 0.5,
                  sx, sy + 2.2, sx - 0.5, sy + 0.5, sx - 2.2, sy, sx - 0.5, sy - 0.5 }
   for i = 1, 16, 2 do -- the star is not convex: fill it as eight slices
    local j = i + 2 > 16 and 1 or i + 2
    fill_pts({ sx, sy, star[i], star[i + 1], star[j], star[j + 1] }, col(1))
   end
  end,
 }

 -- Image sets (graphic styles 12 and up): pre-rendered PNG strips in
 -- transport_sets/<set>/<button>.png, three square frames side by side
 -- (normal, hover, active). Made by _dev/make_transport_sets.py.
 local IMAGE_SETS = { [12] = "console", [13] = "tapedeck", [14] = "sticker" }
 local set_images = {}
 -- the image strip of the chosen image set for one button, or nil when the
 -- style is a drawn one or the file is missing (then the drawn style is used)
 function TransportImageSetImage(btn_name)
  local set = IMAGE_SETS[floor(tonumber(settings.graphic_style) or 0)]
  if not set then return nil end
  local key = set .. "/" .. btn_name
  local img = set_images[key]
  if img == nil then
   img = false
   local path = script_path .. "transport_sets/" .. set .. "/" .. btn_name .. ".png"
   if r.file_exists(path) then
    local ok, loaded = pcall(r.ImGui_CreateImage, path)
    if ok and loaded then
     r.ImGui_Attach(ctx, loaded) -- kept for the whole session, never freed
     img = loaded
    end
   end
   set_images[key] = img
  end
  return img or nil
 end

 function DrawTransportGraphics(drawList, x, y, size, color)
  local style = floor(tonumber(settings.graphic_style) or 0)
  if not STYLES[style] then style = 0 end
  color = floor(tonumber(color) or 0xFFFFFFFF) & 0xFFFFFFFF

  local function draw(name, bx, by, bsize)
   dl, base_a, rgb = drawList, color & 0xFF, color & 0xFFFFFF00
   ox, oy = bx + bsize / 2, by + bsize / 2
   u = bsize * ZOOM[style] / 24
   view()
   STYLES[style](GLYPHS[name], name)
  end

  return {
   DrawPlay = function(bx, by, bsize) draw("play", bx, by, bsize) end,
   DrawStop = function(bx, by, bsize) draw("stop", bx, by, bsize) end,
   DrawPause = function(bx, by, bsize) draw("pause", bx, by, bsize) end,
   DrawRecord = function(bx, by, bsize) draw("record", bx, by, bsize) end,
   DrawArrows = function(bx, by, bsize, forward) draw(forward and "forward" or "rewind", bx, by, bsize) end,
   DrawLoop = function(bx, by, bsize) draw("loop", bx, by, bsize) end,
  }
 end
end

function PlayRate_Slider(main_window_width, main_window_height)
 if not settings.show_playrate then return end
 local current_rate = r.Master_GetPlayRate(0)

 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.playrate_x_px and ScalePosX(settings.playrate_x_px, main_window_width, settings) or (settings.playrate_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.playrate_y_px and ScalePosY(settings.playrate_y_px, main_window_height, settings) or (settings.playrate_y * main_window_height))
 
 if settings.playrate_show_label ~= false then
 r.ImGui_AlignTextToFramePadding(ctx)
 r.ImGui_Text(ctx, 'Rate:')
 if (not settings.edit_mode) and r.ImGui_IsItemClicked(ctx, 0) then
 r.Main_OnCommand(40521, 0)
 end
 if r.ImGui_IsItemHovered(ctx) then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 r.ImGui_BeginTooltip(ctx)
 r.ImGui_Text(ctx, 'click to reset')
 r.ImGui_EndTooltip(ctx)
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 end
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosY(ctx, settings.playrate_y_px or (settings.playrate_y * main_window_height))
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), settings.playrate_handle_color or 0x6666DDFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), settings.playrate_handle_color or 0x6666DDFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.playrate_slider_color or 0x4444AAFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.playrate_text_color or 0xFFFFFFFF)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), settings.playrate_handle_rounding or 6.0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabMinSize(), settings.playrate_handle_size or 12)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.playrate_frame_rounding or 4.0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0) 
 
 r.ImGui_PushItemWidth(ctx, settings.playrate_slider_width or 120)
 local rv, new_rate = r.ImGui_SliderDouble(ctx, '##PlayRateSlider', current_rate, 0.25, 4.0, "%.2fx")
 
 if settings.playrate_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.playrate_border_color or 0xFFFFFFFF
 local border_thickness = settings.playrate_border_size or 1.0
 local border_rounding = settings.playrate_frame_rounding or 4.0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, border_rounding, nil, border_thickness)
 end
 
 r.ImGui_PopStyleVar(ctx, 4) 
 r.ImGui_PopStyleColor(ctx, 4)
 
 StoreElementRect("playrate")

 if (not settings.edit_mode) and r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "PlayRateMenu")
 end

 if r.ImGui_BeginPopup(ctx, "PlayRateMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, "Set playrate to 1.0") then
 r.Main_OnCommand(40521, 0)
 end
 local preserve_pitch_on = r.GetToggleCommandState(40671) == 1
 if r.ImGui_MenuItem(ctx, "Toggle preserve pitch in audio items", nil, preserve_pitch_on) then
 r.Main_OnCommand(40671, 0)
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end

 if rv and (not settings.edit_mode) then
 r.CSurf_OnPlayRateChange(new_rate)
 end

 r.ImGui_PopItemWidth(ctx)
end


function ShowShuttleWheel(main_window_width, main_window_height)
 if not settings.show_shuttle_wheel then return end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.shuttle_wheel_x_px and ScalePosX(settings.shuttle_wheel_x_px, main_window_width, settings) or (settings.shuttle_wheel_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.shuttle_wheel_y_px and ScalePosY(settings.shuttle_wheel_y_px, main_window_height, settings) or (settings.shuttle_wheel_y * main_window_height))
 
 local radius = settings.shuttle_wheel_radius or 30
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 local center_x = screen_x + radius
 local center_y = screen_y + radius
 
 shuttle_wheel.center_x = center_x
 shuttle_wheel.center_y = center_y
 
 r.ImGui_InvisibleButton(ctx, "shuttle_wheel", radius * 2, radius * 2)
 StoreElementRect("shuttle_wheel")
 
 local is_hovered = r.ImGui_IsItemHovered(ctx)
 local is_active = r.ImGui_IsItemActive(ctx)
 
 local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
 
 local dx = mouse_x - center_x
 local dy = mouse_y - center_y
 local distance = math.sqrt(dx * dx + dy * dy)
 
 local mouse_in_wheel = distance <= radius
 
 if (not settings.edit_mode) and mouse_in_wheel then
 if r.ImGui_IsMouseClicked(ctx, 0) then
 shuttle_wheel.is_dragging = true
 shuttle_wheel.last_mouse_angle = math.atan(dy, dx)
 shuttle_wheel.last_update_time = r.time_precise()
 end
 
 if shuttle_wheel.is_dragging and r.ImGui_IsMouseDown(ctx, 0) then
 local current_angle = math.atan(dy, dx)
 local angle_diff = current_angle - shuttle_wheel.last_mouse_angle
 
 if angle_diff > math.pi then
 angle_diff = angle_diff - 2 * math.pi
 elseif angle_diff < -math.pi then
 angle_diff = angle_diff + 2 * math.pi
 end
 
 local sensitivity = settings.shuttle_wheel_sensitivity or 2.0
 local max_speed = settings.shuttle_wheel_max_speed or 10.0
 local speed = angle_diff * sensitivity
 speed = math.max(-max_speed, math.min(max_speed, speed))
 
 shuttle_wheel.current_speed = speed
 shuttle_wheel.last_mouse_angle = current_angle
 
 shuttle_wheel.accumulated_rotation = shuttle_wheel.accumulated_rotation + angle_diff
 shuttle_wheel.rotation_angle = shuttle_wheel.accumulated_rotation
 
 if math.abs(speed) > 0.01 then
 r.CSurf_ScrubAmt(speed)
 end
 end
 
 if r.ImGui_IsMouseReleased(ctx, 0) then
 shuttle_wheel.is_dragging = false
 shuttle_wheel.current_speed = 0
 end
 end
 
 if not shuttle_wheel.is_dragging then
 shuttle_wheel.current_speed = shuttle_wheel.current_speed * (settings.shuttle_wheel_speed_decay or 0.95)
 end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 
 local wheel_color = settings.shuttle_wheel_color or 0x444444FF
 local active_color = settings.shuttle_wheel_active_color or 0x0088FFFF
 local border_color = settings.shuttle_wheel_border_color or 0x666666FF
 
 local current_color = wheel_color
 if is_hovered or shuttle_wheel.is_dragging then
 current_color = active_color
 end
 
 r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, current_color)
 r.ImGui_DrawList_AddCircle(draw_list, center_x, center_y, radius, border_color, 0, 2.0)
 
 local num_ticks = 8
 local tick_length = radius * 0.35 
 local tick_color = 0xDDDDDDFF 
 
 for i = 0, num_ticks - 1 do
 local tick_angle = (i / num_ticks) * 2 * math.pi + shuttle_wheel.rotation_angle
 local inner_x = center_x + math.cos(tick_angle) * (radius - tick_length)
 local inner_y = center_y + math.sin(tick_angle) * (radius - tick_length)
 local outer_x = center_x + math.cos(tick_angle) * (radius - 2)
 local outer_y = center_y + math.sin(tick_angle) * (radius - 2)
 
 local thickness = (i % 2 == 0) and 3.0 or 2.0
 local color = (i % 2 == 0) and 0xFFFFFFFF or tick_color
 
 r.ImGui_DrawList_AddLine(draw_list, inner_x, inner_y, outer_x, outer_y, color, thickness)
 end
 
 if math.abs(shuttle_wheel.current_speed) > 0.01 then
 local speed_normalized = shuttle_wheel.current_speed / (settings.shuttle_wheel_max_speed or 10.0)
 local indicator_length = radius * 0.75 * math.abs(speed_normalized) 
 
 local main_angle = shuttle_wheel.rotation_angle + (speed_normalized > 0 and 0 or math.pi)
 local end_x = center_x + math.cos(main_angle) * indicator_length
 local end_y = center_y + math.sin(main_angle) * indicator_length
 
 local indicator_color = speed_normalized > 0 and 0x00FF00FF or 0xFF0000FF
 r.ImGui_DrawList_AddLine(draw_list, center_x, center_y, end_x, end_y, indicator_color, 5.0) 
 
 local arrow_size = 8
 local arrow_angle1 = main_angle + 2.8
 local arrow_angle2 = main_angle - 2.8
 local arrow_x1 = end_x + math.cos(arrow_angle1) * arrow_size
 local arrow_y1 = end_y + math.sin(arrow_angle1) * arrow_size
 local arrow_x2 = end_x + math.cos(arrow_angle2) * arrow_size
 local arrow_y2 = end_y + math.sin(arrow_angle2) * arrow_size
 
 r.ImGui_DrawList_AddTriangleFilled(draw_list, end_x, end_y, arrow_x1, arrow_y1, arrow_x2, arrow_y2, indicator_color)
 end
 
 r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, 5, 0xFFFFFFFF) 
 r.ImGui_DrawList_AddCircle(draw_list, center_x, center_y, 5, 0x000000FF, 0, 2.0) 
 
 if is_hovered and not shuttle_wheel.is_dragging then
 local arrow_size = 6
 local arrow_alpha = 0x666666AA
 
 local left_x = center_x - radius * 0.7
 local left_y = center_y
 r.ImGui_DrawList_AddTriangleFilled(draw_list, 
 left_x + arrow_size, left_y - arrow_size,
 left_x + arrow_size, left_y + arrow_size,
 left_x - arrow_size, left_y, arrow_alpha)
 
 local right_x = center_x + radius * 0.7
 local right_y = center_y
 r.ImGui_DrawList_AddTriangleFilled(draw_list,
 right_x - arrow_size, right_y - arrow_size,
 right_x - arrow_size, right_y + arrow_size, 
 right_x + arrow_size, right_y, arrow_alpha)
 end
end

local function CleanupCache()
 local max_size = settings.waveform_scrubber_cache_size or 1000
 if waveform_scrubber.cache_stats.size > max_size then
 local to_remove = math.floor(max_size * 0.2) 
 for i = 1, to_remove do
 local oldest_key = table.remove(waveform_scrubber.cache_keys_lru, 1)
 if oldest_key then
 waveform_scrubber.peak_cache[oldest_key] = nil
 waveform_scrubber.cache_stats.size = waveform_scrubber.cache_stats.size - 1
 end
 end
 end
end

local function GetCacheKey(item_guid, start_time, end_time, resolution)
 return string.format("%s_%.3f_%.3f_%d", item_guid, start_time, end_time, resolution)
end

local function GetRealPeaksFromItem(item, item_start_time, item_end_time, resolution)
 if not item then return {} end
 
 local take = r.GetActiveTake(item)
 if not take then return {} end
 
 local accessor = r.CreateTakeAudioAccessor(take)
 if not accessor then return {} end
 
 local item_guid = r.BR_GetMediaItemGUID(item)
 if not item_guid then item_guid = tostring(item) end
 
 local cache_key = GetCacheKey(item_guid, item_start_time, item_end_time, resolution)
 
 if waveform_scrubber.peak_cache[cache_key] then
 if accessor then r.DestroyAudioAccessor(accessor) end
 waveform_scrubber.cache_stats.hits = waveform_scrubber.cache_stats.hits + 1
 for i, key in ipairs(waveform_scrubber.cache_keys_lru) do
 if key == cache_key then
 table.remove(waveform_scrubber.cache_keys_lru, i)
 break
 end
 end
 table.insert(waveform_scrubber.cache_keys_lru, cache_key)
 return waveform_scrubber.peak_cache[cache_key]
 end
 
 waveform_scrubber.cache_stats.misses = waveform_scrubber.cache_stats.misses + 1
 
 local item_pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
 local item_len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
 local volume = r.GetMediaItemInfo_Value(item, "D_VOL")
 
 local take_source = r.GetMediaItemTake_Source(take)
 if not take_source then
 if accessor then r.DestroyAudioAccessor(accessor) end
 return {}
 end
 
 local source_srate = r.GetMediaSourceSampleRate(take_source) or 44100
 local source_channels = r.GetMediaSourceNumChannels(take_source) or 1
 
 local take_channels = r.GetMediaItemTakeInfo_Value(take, "I_CHANMODE")
 if take_channels == 1 or take_channels == 2 or take_channels == 3 then
 source_channels = 1
 end
 
 local relative_start = math.max(0, item_start_time - item_pos)
 local relative_end = math.min(item_len, item_end_time - item_pos)
 local time_len = relative_end - relative_start
 
 if time_len <= 0 then 
 if accessor then r.DestroyAudioAccessor(accessor) end
 return {} 
 end
 
 local peaks = {}
 local desired_points = math.min(resolution, math.max(32, resolution))
 local numch = math.max(1, source_channels)
 local buf = r.new_array(desired_points * numch)
 
 local out_sr = desired_points / time_len
 local out_sr_int = math.max(1, math.min(384000, math.floor(out_sr + 0.5)))
 
 local start_sample_time = relative_start
 local ok = r.GetAudioAccessorSamples(accessor, out_sr_int, numch, start_sample_time, desired_points, buf)
 
 if ok then
 for i = 0, desired_points - 1 do
 local sum = 0.0
 for ch = 0, numch - 1 do
 local idx = (i * numch) + ch + 1
 local sample_val = buf[idx] or 0.0
 sum = sum + math.abs(sample_val)
 end
 local peak_val = (sum / numch) * volume
 table.insert(peaks, peak_val)
 end
 else
 for i = 1, desired_points do
 table.insert(peaks, 0)
 end
 end
 
 if accessor then r.DestroyAudioAccessor(accessor) end
 
 waveform_scrubber.peak_cache[cache_key] = peaks
 table.insert(waveform_scrubber.cache_keys_lru, cache_key)
 waveform_scrubber.cache_stats.size = waveform_scrubber.cache_stats.size + 1
 
 CleanupCache()
 
 return peaks
end

local function GetWaveformPeaks(start_time, end_time, width)
 if not settings.waveform_scrubber_use_real_peaks then
 local peaks = {}
 local time_per_pixel = (end_time - start_time) / width
 
 for x = 1, width do
 local time_pos = start_time + (x - 1) * time_per_pixel
 local peak = 0
 local has_audio = false
 
 for i = 0, r.CountMediaItems(0) - 1 do
 local item = r.GetMediaItem(0, i)
 if item then
 local item_start = r.GetMediaItemInfo_Value(item, "D_POSITION")
 local item_length = r.GetMediaItemInfo_Value(item, "D_LENGTH")
 local item_end = item_start + item_length
 
 if time_pos >= item_start and time_pos <= item_end then
 has_audio = true
 local volume = r.GetMediaItemInfo_Value(item, "D_VOL")
 local rel_pos = (time_pos - item_start) / item_length
 local wave_pattern = math.abs(math.sin(rel_pos * 20)) * (0.7 + 0.3 * math.sin(rel_pos * 3))
 peak = math.max(peak, volume * wave_pattern)
 end
 end
 end
 
 peaks[x] = has_audio and peak or 0
 end
 
 return peaks
 end
 
 local time_range = end_time - start_time
 local time_per_pixel = time_range / width
 
 local base_resolution = settings.waveform_scrubber_peak_resolution or 512
 local lod_factor = 1.0
 
 if settings.waveform_scrubber_lod_auto then
 if time_per_pixel > 1.0 then 
 lod_factor = 0.25 
 elseif time_per_pixel > 0.1 then 
 lod_factor = 0.5 
 else
 lod_factor = 1.0
 end
 end
 
 local resolution = math.max(32, math.floor(base_resolution * lod_factor))
 
 local final_peaks = {}
 for x = 1, width do
 final_peaks[x] = 0
 end
 
 for i = 0, r.CountMediaItems(0) - 1 do
 local item = r.GetMediaItem(0, i)
 if item then
 local item_start = r.GetMediaItemInfo_Value(item, "D_POSITION")
 local item_end = item_start + r.GetMediaItemInfo_Value(item, "D_LENGTH")
 
 if item_end > start_time and item_start < end_time then
 local overlap_start = math.max(start_time, item_start)
 local overlap_end = math.min(end_time, item_end)
 
 local item_peaks = GetRealPeaksFromItem(item, overlap_start, overlap_end, resolution)
 
 for peak_idx, peak_val in ipairs(item_peaks) do
 local time_pos = overlap_start + (peak_idx - 1) * (overlap_end - overlap_start) / #item_peaks
 local pixel_pos = math.floor((time_pos - start_time) / time_per_pixel) + 1
 
 if pixel_pos >= 1 and pixel_pos <= width then
 final_peaks[pixel_pos] = math.max(final_peaks[pixel_pos], peak_val or 0)
 end
 end
 end
 end
 end
 
 return final_peaks
end

function ShowWaveformScrubber(main_window_width, main_window_height)
 if not settings.show_waveform_scrubber then return end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.waveform_scrubber_x_px and ScalePosX(settings.waveform_scrubber_x_px, main_window_width, settings) or (settings.waveform_scrubber_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.waveform_scrubber_y_px and ScalePosY(settings.waveform_scrubber_y_px, main_window_height, settings) or (settings.waveform_scrubber_y * main_window_height))
 
 local width = settings.waveform_scrubber_width or 200
 local height = settings.waveform_scrubber_height or 40
 local window_size = settings.waveform_scrubber_window_size or 10.0
 
 local play_state = r.GetPlayState()
 local current_pos = (play_state == 1) and r.GetPlayPosition() or r.GetCursorPosition()
 
 local project_length = r.GetProjectLength(0)
 local project_start = r.GetProjectTimeOffset(0, false)
 
 local start_time, end_time
 
 if settings.waveform_scrubber_show_full_project and project_length > 0 then
 start_time = 0
 end_time = project_length
 else
 start_time = current_pos - window_size / 2
 end_time = current_pos + window_size / 2
 
 if start_time < 0 then
 end_time = end_time - start_time
 start_time = 0
 end
 
 if end_time > project_length and project_length > 0 then
 start_time = start_time - (end_time - project_length)
 end_time = project_length
 if start_time < 0 then start_time = 0 end
 end
 end
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 
 r.ImGui_InvisibleButton(ctx, "waveform_scrubber", width, height)
 StoreElementRect("waveform_scrubber")
 
 local is_hovered = r.ImGui_IsItemHovered(ctx)
 local is_active = r.ImGui_IsItemActive(ctx)
 
 local time_range = end_time - start_time
 local playhead_relative_pos = time_range > 0 and (current_pos - start_time) / time_range or 0
 playhead_relative_pos = math.max(0, math.min(1, playhead_relative_pos))
 local playhead_x = screen_x + playhead_relative_pos * width
 
 local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
 local handle_size = settings.waveform_scrubber_handle_size or 8
 local mouse_near_playhead = false
 
 if playhead_relative_pos >= 0 and playhead_relative_pos <= 1 and is_hovered then
 mouse_near_playhead = math.abs(mouse_x - playhead_x) <= handle_size
 end
 
 if (not settings.edit_mode) then
 if r.ImGui_IsMouseClicked(ctx, 0) and mouse_near_playhead then
 waveform_scrubber.is_dragging = true
 end
 
 if waveform_scrubber.is_dragging and r.ImGui_IsMouseDown(ctx, 0) then
 local relative_x = mouse_x - screen_x
 local normalized_x = relative_x / width
 normalized_x = math.max(0, math.min(1, normalized_x))
 
 local new_time = start_time + normalized_x * time_range
 r.SetEditCurPos(new_time, true, true)
 end
 
 if r.ImGui_IsMouseReleased(ctx, 0) then
 waveform_scrubber.is_dragging = false
 end
 end
 
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 
 local bg_color = settings.waveform_scrubber_bg_color or 0x222222FF
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + width, screen_y + height, bg_color)
 
 local border_color = settings.waveform_scrubber_border_color or 0x666666FF
 r.ImGui_DrawList_AddRect(draw_list, screen_x, screen_y, screen_x + width, screen_y + height, border_color, 0, 0, 1.0)
 
 if settings.waveform_scrubber_show_grid then
 local grid_color = settings.waveform_scrubber_grid_color or 0x444444FF
 local grid_lines = 4
 
 for i = 1, grid_lines - 1 do
 local x = screen_x + (i / grid_lines) * width
 r.ImGui_DrawList_AddLine(draw_list, x, screen_y, x, screen_y + height, grid_color, 1.0)
 end
 
 local center_y = screen_y + height / 2
 r.ImGui_DrawList_AddLine(draw_list, screen_x, center_y, screen_x + width, center_y, grid_color, 1.0)
 end
 
 local current_time = r.time_precise()
 local update_interval = settings.waveform_scrubber_update_interval or 0.05
 local should_update = (current_time - waveform_scrubber.last_update_time) > update_interval
 
 if waveform_scrubber.is_dragging then
 should_update = true
 end
 
 local peaks
 if should_update then
 peaks = GetWaveformPeaks(start_time, end_time, width)
 waveform_scrubber.waveform_data = peaks 
 waveform_scrubber.last_update_time = current_time
 else
 peaks = waveform_scrubber.waveform_data or {}
 end
 
 local wave_color = settings.waveform_scrubber_wave_color or 0x00AA00FF
 
 for x = 1, width - 1 do
 if peaks[x] and peaks[x] > 0 then
 local peak_height = peaks[x] * height * 0.8 
 local wave_top = screen_y + height/2 - peak_height/2
 local wave_bottom = screen_y + height/2 + peak_height/2
 
 r.ImGui_DrawList_AddLine(draw_list, 
 screen_x + x, wave_top, 
 screen_x + x, wave_bottom, 
 wave_color, 1.0)
 end
 end
 
 local playhead_color = settings.waveform_scrubber_playhead_color or 0xFF0000FF
 
 if mouse_near_playhead or waveform_scrubber.is_dragging then
 local handle_bg_color = waveform_scrubber.is_dragging and 0xFFFF0044 or 0xFFFFFF22
 r.ImGui_DrawList_AddRectFilled(draw_list, 
 playhead_x - handle_size, screen_y, 
 playhead_x + handle_size, screen_y + height, 
 handle_bg_color)
 
 r.ImGui_DrawList_AddLine(draw_list, playhead_x, screen_y, playhead_x, screen_y + height, playhead_color, 4.0)
 
 for i = -1, 1 do
 if i ~= 0 then
 local grip_x = playhead_x + i * 3
 local grip_color = 0xFFFFFF88
 r.ImGui_DrawList_AddLine(draw_list, 
 grip_x, screen_y + height * 0.3, 
 grip_x, screen_y + height * 0.7, 
 grip_color, 1.0)
 end
 end
 else
 r.ImGui_DrawList_AddLine(draw_list, playhead_x, screen_y, playhead_x, screen_y + height, playhead_color, 2.0)
 end
 
 if settings.waveform_scrubber_show_time_labels then
 local text_color = 0xCCCCCCFF
 
 local scrub_offset = r.GetProjectTimeOffset(0, false)
 local start_str = string.format("%.1fs", start_time + scrub_offset)
 r.ImGui_DrawList_AddText(draw_list, screen_x + 2, screen_y + height - 12, text_color, start_str)
 
 local end_str = string.format("%.1fs", end_time + scrub_offset)
 local text_size_x = r.ImGui_CalcTextSize(ctx, end_str)
 r.ImGui_DrawList_AddText(draw_list, screen_x + width - text_size_x - 2, screen_y + height - 12, text_color, end_str)
 
 if playhead_relative_pos >= 0 and playhead_relative_pos <= 1 then
 local current_str = string.format("%.2fs", current_pos + scrub_offset)
 local current_text_size = r.ImGui_CalcTextSize(ctx, current_str)
 local text_x = math.max(screen_x + 2, math.min(screen_x + width - current_text_size - 2, playhead_x - current_text_size/2))
 r.ImGui_DrawList_AddText(draw_list, text_x, screen_y + 2, text_color, current_str)
 end
 end
end


-- Bars and beats as REAPER's own ruler shows them: with the project start measure
-- (Project Settings) and every time signature change counted in.
-- BarsBeats(pos) -> "bar.beat.hundredths", bar, beat;  BarsBeatsLength(len, from) -> text
function BarsBeats(pos)
 local s = r.format_timestr_pos(pos, "", 2)
 local bar, beat = s:match("^(%-?%d+)%.(%d+)")
 return s, tonumber(bar) or 1, tonumber(beat) or 1
end
function BarsBeatsLength(len, from)
 return (r.format_timestr_len(len, "", from, 2))
end

function ShowCursorPosition(main_window_width, main_window_height)
 if not settings.show_cursorpos then return end
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.cursorpos_x_px and ScalePosX(settings.cursorpos_x_px, main_window_width, settings) or (settings.cursorpos_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.cursorpos_y_px and ScalePosY(settings.cursorpos_y_px, main_window_height, settings) or (settings.cursorpos_y * main_window_height))
 local play_state = r.GetPlayState()
 local position = (play_state == 1) and r.GetPlayPosition() or r.GetCursorPosition()
 local display_pos = position + r.GetProjectTimeOffset(0, false)
 local abs_pos = math.abs(display_pos)
 local sign = display_pos < 0 and "-" or ""
 local hours = math.floor(abs_pos / 3600)
 local minutes = math.floor((abs_pos % 3600) / 60)
 local seconds = abs_pos % 60
 local time_str
 if settings.cursorpos_hide_milliseconds then
   time_str = (hours > 0) and string.format("%s%d:%02d:%02d", sign, hours, minutes, math.floor(seconds)) or string.format("%s%d:%02d", sign, minutes, math.floor(seconds))
 else
   time_str = (hours > 0) and string.format("%s%d:%02d:%06.3f", sign, hours, minutes, seconds) or string.format("%s%d:%06.3f", sign, minutes, seconds)
 end
 local mbt_str = BarsBeats(position)
 local mode = settings.cursorpos_mode or "both"
 local label
 if mode == "beats" then
 label = mbt_str
 elseif mode == "time" then
 label = time_str
 else
 label = mbt_str .. " | " .. time_str
 end
 local cursorpos_text_col = settings.cursorpos_text_color or 0xFFFFFFFF
 if settings.cursorpos_toggle_invisible then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), cursorpos_text_col)
 else
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), settings.cursorpos_button_color or 0x333333FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), cursorpos_text_col)
 end
 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.cursorpos_button_rounding or 0.0)
 
 if font_cursorpos then r.ImGui_PushFont(ctx, font_cursorpos, settings.cursorpos_font_size or settings.font_size) end
 if r.ImGui_Button(ctx, label) and r.ImGui_IsItemClicked(ctx, 1) then
 end
 local cursorpos_hovered = r.ImGui_IsItemHovered(ctx)
 local cursorpos_active = r.ImGui_IsItemActive(ctx)
 if font_cursorpos then r.ImGui_PopFont(ctx) end
 
 if (cursorpos_hovered or cursorpos_active) then
  local overlay_text_col = cursorpos_active and (settings.cursorpos_text_color_active or cursorpos_text_col) or (settings.cursorpos_text_color_hover or cursorpos_text_col)
  if overlay_text_col ~= cursorpos_text_col then
   local dl = r.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
   if font_cursorpos then r.ImGui_PushFont(ctx, font_cursorpos, settings.cursorpos_font_size or settings.font_size) end
   local text_w, text_h = r.ImGui_CalcTextSize(ctx, label)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   if not settings.cursorpos_toggle_invisible then
    local bg_col = cursorpos_active and (settings.cursorpos_button_color_active or 0x555555FF) or (settings.cursorpos_button_color_hover or 0x444444FF)
    r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.cursorpos_button_rounding or 0)
   end
   r.ImGui_DrawList_AddTextEx(dl, font_cursorpos or r.ImGui_GetFont(ctx), settings.cursorpos_font_size or settings.font_size, text_x, text_y, overlay_text_col, label)
   if font_cursorpos then r.ImGui_PopFont(ctx) end
  end
 end
 
 if settings.cursorpos_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.cursorpos_border_color or 0xFFFFFFFF
 local border_thickness = settings.cursorpos_border_size or 1.0
 local border_rounding = settings.cursorpos_button_rounding or 0.0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, border_rounding, nil, border_thickness)
 end
 
 r.ImGui_PopStyleVar(ctx, 2)
 
 StoreElementRect("cursorpos")
 if (not settings.edit_mode) and r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "CursorPosModeMenu")
 end
 
 if settings.cursorpos_toggle_invisible then
 r.ImGui_PopStyleColor(ctx, 4)
 else
 r.ImGui_PopStyleColor(ctx, 2) 
 end
 if r.ImGui_BeginPopup(ctx, "CursorPosModeMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, "Beats (MBT)", nil, mode=="beats") then settings.cursorpos_mode = "beats" end
 if r.ImGui_MenuItem(ctx, "Time", nil, mode=="time") then settings.cursorpos_mode = "time" end
 if r.ImGui_MenuItem(ctx, "Both", nil, mode=="both") then settings.cursorpos_mode = "both" end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
end

function ShowMatrixTicker(main_window_width, main_window_height)
 if not settings.show_matrix_ticker then return end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.matrix_ticker_x_px and ScalePosX(settings.matrix_ticker_x_px, main_window_width, settings) or (settings.matrix_ticker_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.matrix_ticker_y_px and ScalePosY(settings.matrix_ticker_y_px, main_window_height, settings) or (settings.matrix_ticker_y * main_window_height))
 
 local width = settings.matrix_ticker_width or 200
 local height = settings.matrix_ticker_height or 40
 
 local current_time = r.time_precise()
 if settings.matrix_ticker_last_switch_time == 0 then
 settings.matrix_ticker_last_switch_time = current_time
 end
 
 local time_since_switch = current_time - settings.matrix_ticker_last_switch_time
 local switch_interval = settings.matrix_ticker_switch_interval or 10.0
 
 if time_since_switch >= switch_interval then
 settings.matrix_ticker_current_index = (settings.matrix_ticker_current_index % 3) + 1
 settings.matrix_ticker_last_switch_time = current_time
 end
 
 local texts = {
 settings.matrix_ticker_text1 or "REAPER",
 settings.matrix_ticker_text2 or "RECORDING",
 settings.matrix_ticker_text3 or "STUDIO"
 }
 local current_text = texts[settings.matrix_ticker_current_index or 1]
 
 local bg_color = settings.matrix_ticker_bg_color or 0x003300FF
 local border_color = settings.matrix_ticker_border_color or 0x000000FF
 local text_color = settings.matrix_ticker_text_color or 0x000000FF
 local grid_color = settings.matrix_ticker_grid_color or 0x00FF0088
 local grid_size = settings.matrix_ticker_grid_size or 2
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 
 r.ImGui_InvisibleButton(ctx, "##MatrixTicker", width, height)
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 
 local show_bezel = settings.matrix_ticker_show_bezel ~= false
 
 local bezel_side, bezel_top_bottom
 if show_bezel then
 bezel_side = 8  
 bezel_top_bottom = 2 
 else
 bezel_side = 2  
 bezel_top_bottom = 2  
 end
 
 local display_x = screen_x + bezel_side
 local display_y = screen_y + bezel_top_bottom
 local display_width = width - (bezel_side * 2)
 local display_height = height - (bezel_top_bottom * 2)
 
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + width, screen_y + height, border_color)
 
 r.ImGui_DrawList_AddRectFilled(draw_list, display_x, display_y, display_x + display_width, display_y + display_height, bg_color)
 
 r.ImGui_DrawList_AddRect(draw_list, display_x, display_y, display_x + display_width, display_y + display_height, border_color, 0, 0, 1.0)
 
 local font_size = settings.matrix_ticker_font_size or 14
 local font_key = "matrix_ticker_" .. font_size
 if not font_cache then font_cache = {} end
 if not font_cache[font_key] or not r.ImGui_ValidatePtr(font_cache[font_key], 'ImGui_Font*') then
 font_cache[font_key] = r.ImGui_CreateFont('Arial', font_size)
 r.ImGui_Attach(ctx, font_cache[font_key])
 end
 
 r.ImGui_PushFont(ctx, font_cache[font_key], font_size)
 local text_width, text_height = r.ImGui_CalcTextSize(ctx, current_text)
 local text_x = display_x + (display_width - text_width) / 2
 local text_y = display_y + (display_height - text_height) / 2
 r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, current_text)
 r.ImGui_PopFont(ctx)
 
 local grid_border = 1
 local grid_start_x = display_x + grid_border
 local grid_start_y = display_y + grid_border
 local grid_end_x = display_x + display_width - grid_border
 local grid_end_y = display_y + display_height - grid_border
 
 for x = grid_start_x, grid_end_x, grid_size do
 r.ImGui_DrawList_AddLine(draw_list, x, grid_start_y, x, grid_end_y, grid_color, 1.0)
 end
 for y = grid_start_y, grid_end_y, grid_size do
 r.ImGui_DrawList_AddLine(draw_list, grid_start_x, y, grid_end_x, y, grid_color, 1.0)
 end
 
 if show_bezel then
 local screw_radius = 3
 local screw_offset_x = bezel_side / 2  
 local screw_color = 0x666666FF  
 local screw_head_color = 0x999999FF  
 local screw_cross_color = 0x333333FF  
 
 local function draw_screw(cx, cy)
 r.ImGui_DrawList_AddCircleFilled(draw_list, cx, cy, screw_radius, screw_head_color)
 r.ImGui_DrawList_AddCircle(draw_list, cx, cy, screw_radius, screw_color, 0, 1.0)
 local cross_len = screw_radius * 0.6
 r.ImGui_DrawList_AddLine(draw_list, cx - cross_len, cy, cx + cross_len, cy, screw_cross_color, 1.0)
 r.ImGui_DrawList_AddLine(draw_list, cx, cy - cross_len, cx, cy + cross_len, screw_cross_color, 1.0)
 end
 
 local screw_y = screen_y + height / 2
 draw_screw(screen_x + screw_offset_x, screw_y) 
 draw_screw(screen_x + width - screw_offset_x, screw_y) 
 end
 
 StoreElementRect("matrix_ticker")
end

---------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------

local function StringToTable(str)
 local f, err = load("return " .. str)
 return f ~= nil and f() or nil
end

local function LoadFXList()
 if quick_fx.fx_list_loaded then
 return true
 end
 
 if not r.file_exists(quick_fx.fx_list_path) then
 return false
 end
 
 local file = io.open(quick_fx.fx_list_path, "r")
 if not file then
 return false
 end
 
 local content = file:read("*all")
 file:close()
 
 local fx_table = StringToTable(content)
 if fx_table then
 quick_fx.fx_list = fx_table
 quick_fx.fx_list_loaded = true
 return true
 end
 
 return false
end

local function SearchFX(search_term)
 if not search_term or search_term == "" then
 return {}
 end
 
 if not quick_fx.fx_list_loaded then
 if not LoadFXList() then
 return {}
 end
 end
 
 local results = {}
 local search_lower = search_term:lower()
 local seen_base_names = {}  -- Track base names om duplicaten te detecteren
 
 local function get_plugin_type(fx_name)
 if fx_name:match("VST3:") or fx_name:match("VST3i:") then
 return 1  -- VST3 hoogste prioriteit
 elseif fx_name:match("CLAP:") or fx_name:match("CLAPi:") then
 return 2  -- CLAP tweede
 elseif fx_name:match("VST:") or fx_name:match("VSTi:") then
 return 3  -- VST2 derde
 elseif fx_name:match("JS:") then
 return 4  -- JS vierde
 elseif fx_name:match("AU:") or fx_name:match("AUi:") then
 return 5  -- AU vijfde
 else
 return 6  -- Overige
 end
 end
 
 local function get_base_name(fx_name)
 return fx_name:gsub("^(%S+: )", "")  -- Verwijder "VST3: ", "CLAP: ", etc.
 end
 
 for i = 1, #quick_fx.fx_list do
 local fx_name = quick_fx.fx_list[i]
 if fx_name:lower():find(search_lower, 1, true) then
 local base_name = get_base_name(fx_name)
 local plugin_type = get_plugin_type(fx_name)
 
 if not seen_base_names[base_name] or plugin_type < seen_base_names[base_name].type then
 local score = fx_name:len() - search_term:len()
 
 seen_base_names[base_name] = {
 type = plugin_type,
 data = {
 name = fx_name,
 score = score,
 plugin_type = plugin_type,
 base_name = base_name
 }
 }
 end
 end
 end
 
 for _, entry in pairs(seen_base_names) do
 table.insert(results, entry.data)
 end
 
 if #results >= 2 then
 table.sort(results, function(a, b)
 if a.plugin_type ~= b.plugin_type then
 return a.plugin_type < b.plugin_type
 end
 if a.score ~= b.score then
 return a.score < b.score
 end
 return a.name:lower() < b.name:lower()
 end)
 end
 
 return results
end

local function AddFXToSelectedTrack(fx_name)
 local track = r.GetSelectedTrack(0, 0)
 if not track then
 local master = r.GetMasterTrack(0)
 if master and r.IsTrackSelected(master) then
 track = master
 end
 end
 if not track then
 return false
 end
 
 local fx_index = r.TrackFX_AddByName(track, fx_name, false, -1000 - r.TrackFX_GetCount(track))
 if fx_index >= 0 then
 r.TrackFX_Show(track, fx_index, 3) -- Open FX window
 return true
 end
 
 return false
end

-- keeps the Quick FX results above the transport window (2.3.1, Rutgerus). Both are
-- TopMost by default, and among TopMost windows the last one brought forward wins: a
-- click on the transport put the list behind it. Measured in REAPER 7.86 / ReaImGui
-- 0.10.0.5: raising the list itself (SetZOrder TOPMOST) took the keyboard away from the
-- search field, placing the transport right below the list (INSERTAFTER) did not.
-- Windows + js_ReaScriptAPI only; floating transport only (a docked one is not TopMost).
-- qf = the quick_fx table, (fx, fy) = a point in the search field (ImGui coordinates).
function QuickFXKeepAbove(qf, fx, fy)
 if not (r.JS_Window_SetZOrder and r.JS_Window_Find and r.JS_Window_FromPoint and r.JS_Window_IsWindow) then return end
 if not r.GetOS():match("^Win") then return end
 local now = r.time_precise()
 if not (qf.res_hwnd and r.JS_Window_IsWindow(qf.res_hwnd)) then
  qf.res_hwnd = nil
  -- finding a window by title takes a few ms: at most twice a second
  if qf.res_find_t and now - qf.res_find_t < 0.5 and now >= qf.res_find_t then return end
  qf.res_find_t = now
  qf.res_hwnd = r.JS_Window_Find(qf.res_title, true)
  if not qf.res_hwnd then return end
 end
 if not (qf.main_hwnd and r.JS_Window_IsWindow(qf.main_hwnd)) then
  qf.main_hwnd = nil
  if r.ImGui_PointConvertNative then fx, fy = r.ImGui_PointConvertNative(ctx, fx, fy, true) end
  local h = r.JS_Window_FromPoint(math.floor(fx), math.floor(fy))
  if not h or h == qf.res_hwnd or r.JS_Window_GetClassName(h) ~= "reaper_imgui_context" then return end
  qf.main_hwnd = h
 end
 r.JS_Window_SetZOrder(qf.main_hwnd, "INSERTAFTER", qf.res_hwnd)
end

-- where the Quick FX results go (2.3.1): below the search field, or above it when
-- there is more room there; inside REAPER's main window (vx, vy, vw, vh, screen
-- coordinates) when the field is in it, and shortened when neither side has room.
-- Returns x, y, h.
function QuickFXResultRect(fx1, fy1, fx2, fy2, w, h, vx, vy, vw, vh)
 local gap = 2
 if not (fx1 + 1 >= vx and fx1 < vx + vw and fy1 >= vy and fy2 <= vy + vh) then
  return fx1, fy2 + gap, h -- the transport floats outside REAPER's window: just below the field
 end
 local below = vy + vh - (fy2 + gap)
 local above = (fy1 - gap) - vy
 local y
 if h <= below then
  y = fy2 + gap
 elseif h <= above then
  y = fy1 - gap - h
 elseif below >= above then
  h = math.max(100, below); y = fy2 + gap
 else
  h = math.max(100, above); y = fy1 - gap - h
 end
 local x = math.max(vx, math.min(fx1, vx + vw - w))
 return x, y, h
end

function ShowQuickFX(main_window_width, main_window_height)
 if not settings.show_quick_fx then return end
 
 local pos_x = settings.quick_fx_x_px and ScalePosX(settings.quick_fx_x_px, main_window_width, settings)
 or ((settings.quick_fx_x or 0.30) * main_window_width)
 local pos_y = settings.quick_fx_y_px and ScalePosY(settings.quick_fx_y_px, main_window_height, settings)
 or ((settings.quick_fx_y or 0.50) * main_window_height)
 
 r.ImGui_SetCursorPosX(ctx, pos_x)
 r.ImGui_SetCursorPosY(ctx, pos_y)
 
 if not quick_fx.font then
 quick_fx.font = r.ImGui_CreateFont(
 settings.quick_fx_font_name or "Arial",
 settings.quick_fx_font_size or 12
 )
 r.ImGui_Attach(ctx, quick_fx.font)
 end
 r.ImGui_PushFont(ctx, quick_fx.font, settings.quick_fx_font_size or 12)
 
 if not quick_fx.fx_list_loaded then
 if not LoadFXList() then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFF0000FF)
 r.ImGui_Text(ctx, "FX_LIST.txt not found!")
 r.ImGui_PopStyleColor(ctx, 1)
 r.ImGui_Text(ctx, "Use scripts like TK FX BROWSER or PARANORMAL FX")
 r.ImGui_Text(ctx, "to scan and create the plugin list first.")
 r.ImGui_PopFont(ctx)
 return
 end
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), settings.quick_fx_bg_color or 0x222222FF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.quick_fx_text_color or 0xFFFFFFFF)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.quick_fx_rounding or 4.0)
 
 r.ImGui_SetNextItemWidth(ctx, settings.quick_fx_search_width or 200)
 local rv, new_text = r.ImGui_InputTextWithHint(ctx, "##QuickFXSearch", "Search FX...", quick_fx.search_text)
 if rv then
 quick_fx.search_text = new_text
 quick_fx.last_text_change_time = r.time_precise()
 -- 2.3.1 (Rutgerus): the results open while you type, no Enter needed
 quick_fx.result_window_open = new_text ~= ""
 if new_text == "" then quick_fx.results, quick_fx.last_search, quick_fx.selected_index = {}, "", -1 end
 end
 
 local search_field_x, search_field_y = r.ImGui_GetItemRectMin(ctx)
 local search_field_max_x, search_field_max_y = r.ImGui_GetItemRectMax(ctx)
 
 if quick_fx.result_window_open and quick_fx.search_text ~= "" then
 local current_time = r.time_precise()
 if current_time - quick_fx.last_text_change_time >= quick_fx.debounce_delay then
 if quick_fx.search_text ~= quick_fx.last_search then
 quick_fx.results = SearchFX(quick_fx.search_text)
 quick_fx.last_search = quick_fx.search_text
 quick_fx.selected_index = -1
 end
 end
 end
 
 if settings.quick_fx_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y,
 settings.quick_fx_border_color or 0x666666FF,
 settings.quick_fx_rounding or 4.0, 0,
 settings.quick_fx_border_size or 1.0)
 end
 
 if r.ImGui_IsItemFocused(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter()) then
 -- the field keeps the keyboard now that the list opens while typing: with a
 -- result picked (arrow keys), Enter adds it, as Enter in the list does
 local sel = quick_fx.result_window_open and quick_fx.results[quick_fx.selected_index]
 if sel then
 if AddFXToSelectedTrack(sel.name) then
 quick_fx.result_window_open = false
 quick_fx.search_text = ""
 else
 r.ShowMessageBox("Could not add FX. Make sure a track is selected.", "Quick FX", 0)
 end
 elseif quick_fx.search_text ~= "" then
 quick_fx.results = SearchFX(quick_fx.search_text)
 quick_fx.last_search = quick_fx.search_text
 quick_fx.result_window_open = true
 quick_fx.selected_index = -1  -- Geen selectie, zodat Enter niet direct een plugin laadt
 end
 end
 
 r.ImGui_SameLine(ctx)
 
 if r.ImGui_Button(ctx, "X", settings.quick_fx_button_width or 40, 0) then
 quick_fx.search_text = ""
 quick_fx.result_window_open = false
 quick_fx.results = {}
 quick_fx.last_search = ""
 quick_fx.selected_index = -1
 end
 
 r.ImGui_PopStyleVar(ctx, 1)
 r.ImGui_PopStyleColor(ctx, 2)
 r.ImGui_PopFont(ctx)
 
 StoreElementRect("quick_fx")
 
 if quick_fx.result_window_open and #quick_fx.results > 0 then
 local result_x = search_field_x
 local result_width = settings.quick_fx_result_width or ((settings.quick_fx_search_width or 200) + (settings.quick_fx_button_width or 40) + 5)
 local result_height = settings.quick_fx_result_height or math.min(#quick_fx.results * 25 + 60, 400)
 
 local viewport = r.ImGui_GetMainViewport(ctx)
 local display_x, display_y = r.ImGui_Viewport_GetPos(viewport)
 local display_w, display_h = r.ImGui_Viewport_GetSize(viewport)
 
 result_width = math.min(result_width, display_w * 0.8)
 result_height = math.min(result_height, math.min(display_h * 0.8, 900))
 
 local result_y
 result_x, result_y, result_height = QuickFXResultRect(search_field_x, search_field_y, search_field_max_x, search_field_max_y,
  result_width, result_height, display_x, display_y, display_w, display_h)
 
 r.ImGui_SetNextWindowPos(ctx, result_x, result_y, r.ImGui_Cond_Always())
 r.ImGui_SetNextWindowSize(ctx, result_width, result_height, r.ImGui_Cond_Always())
 r.ImGui_SetNextWindowSizeConstraints(ctx, 200, 100, display_w * 0.8, 900)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), settings.quick_fx_result_bg_color or 0x1E1E1EFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.quick_fx_border_color or 0x666666FF)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8.0)
 
 local window_flags = r.ImGui_WindowFlags_NoTitleBar() | 
                      r.ImGui_WindowFlags_NoMove() |
                      r.ImGui_WindowFlags_NoFocusOnAppearing()  -- typing goes on in the search field
 -- 2.3.1 (Rutgerus): on top of the transport window when that is on top (the default),
 -- else the list opened behind it
 if settings.window_topmost ~= false then window_flags = window_flags | r.ImGui_WindowFlags_TopMost() end
 
 -- the field's middle, in the transport window (QuickFXKeepAbove finds that window there)
 local field_mx, field_my = (search_field_x + search_field_max_x) / 2, (search_field_y + search_field_max_y) / 2
 local keep_above = settings.window_topmost ~= false and not r.ImGui_IsWindowDocked(ctx)
 local result_visible, result_open = r.ImGui_Begin(ctx, quick_fx.res_title .. "###QuickFXResults", true, window_flags)
 if result_visible then
 if keep_above then QuickFXKeepAbove(quick_fx, field_mx, field_my) end
 local current_width, current_height = r.ImGui_GetWindowSize(ctx)
 if current_width ~= result_width or current_height ~= result_height then
 settings.quick_fx_result_width = current_width
 settings.quick_fx_result_height = current_height
 end
 r.ImGui_PushFont(ctx, quick_fx.font, settings.quick_fx_font_size or 12)
 
 local window_width = r.ImGui_GetWindowWidth(ctx)
 if r.ImGui_Button(ctx, "Cancel", 60, 0) then
 quick_fx.result_window_open = false
 quick_fx.search_text = ""
 end
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, 70) -- Start tekst na de knop
 r.ImGui_Text(ctx, string.format("%d results", #quick_fx.results))
 
 r.ImGui_Separator(ctx)
 
 if r.ImGui_BeginChild(ctx, "##ResultsList", 0, 0) then
 for i = 1, #quick_fx.results do
 local is_selected = (quick_fx.selected_index == i)
 
 if is_selected then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), settings.quick_fx_result_highlight_color or 0x0078D7FF)
 end
 
 local display_name = quick_fx.results[i].name
 if settings.quick_fx_strip_prefix then
 display_name = display_name:gsub("^(%S+: )", "")
 end
 
 if settings.quick_fx_strip_developer then
 display_name = display_name:gsub('^%s*[%w_]+%s*:%s*', '')
 display_name = display_name:gsub('%s*%([^)]-%)%s*$', '')
 display_name = display_name:gsub('^%s+', ''):gsub('%s+$', '')
 end
 
 if r.ImGui_Selectable(ctx, display_name, is_selected, r.ImGui_SelectableFlags_AllowDoubleClick()) then
 quick_fx.selected_index = i
 
 if r.ImGui_IsMouseDoubleClicked(ctx, 0) then
 if AddFXToSelectedTrack(quick_fx.results[i].name) then
 quick_fx.result_window_open = false
 quick_fx.search_text = ""
 else
 r.ShowMessageBox("Could not add FX. Make sure a track is selected.", "Quick FX", 0)
 end
 end
 end
 
 if is_selected then
 r.ImGui_PopStyleColor(ctx, 1)
 end
 
 if r.ImGui_IsItemHovered(ctx) then
 r.ImGui_SetTooltip(ctx, quick_fx.results[i].name .. "\n\nDouble-click to add to selected track")
 end
 end
 r.ImGui_EndChild(ctx)
 end
 
 if quick_fx.selected_index > 0 and quick_fx.selected_index <= #quick_fx.results and r.ImGui_IsWindowFocused(ctx) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter()) then
 if AddFXToSelectedTrack(quick_fx.results[quick_fx.selected_index].name) then
 quick_fx.result_window_open = false
 quick_fx.search_text = ""
 else
 r.ShowMessageBox("Could not add FX. Make sure a track is selected.", "Quick FX", 0)
 end
 end
 
 if r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow()) then
 if quick_fx.selected_index <= 0 then
 quick_fx.selected_index = #quick_fx.results  -- Ga naar laatste item
 else
 quick_fx.selected_index = math.max(1, quick_fx.selected_index - 1)
 end
 elseif r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow()) then
 if quick_fx.selected_index < 0 then
 quick_fx.selected_index = 1  -- Ga naar eerste item
 else
 quick_fx.selected_index = math.min(#quick_fx.results, quick_fx.selected_index + 1)
 end
 end
 
 r.ImGui_PopFont(ctx)
 r.ImGui_End(ctx)
 end
 
 r.ImGui_PopStyleVar(ctx, 1)
 r.ImGui_PopStyleColor(ctx, 2)
 
 if not result_open then
 quick_fx.result_window_open = false
 end
 end
end

function ShowColorPicker(main_window_width, main_window_height)
 if not settings.show_color_picker then return end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.color_picker_x_px and ScalePosX(settings.color_picker_x_px, main_window_width, settings) or (settings.color_picker_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.color_picker_y_px and ScalePosY(settings.color_picker_y_px, main_window_height, settings) or (settings.color_picker_y * main_window_height))
 
 local colors = GetReaperCustomColors()
 local button_size = settings.color_picker_button_size or 20
 local spacing = settings.color_picker_spacing or 2
 local layout = settings.color_picker_layout or 0
 local num_colors = settings.color_picker_num_colors or 16
 
 local columns, rows
 if layout == 0 then
 if num_colors == 4 then
 columns, rows = 2, 2
 elseif num_colors == 8 then
 columns, rows = 4, 2
 elseif num_colors == 12 then
 columns, rows = 4, 3
 else
 columns, rows = 4, 4
 end
 elseif layout == 1 then
 columns, rows = num_colors, 1
 else
 columns, rows = 1, num_colors
 end
 
 local padding = 4
 local total_width = (button_size * columns) + (spacing * (columns - 1)) + (padding * 2)
 local total_height = (button_size * rows) + (spacing * (rows - 1)) + (padding * 2)
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 
 if settings.color_picker_show_background then
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local bg_color = settings.color_picker_bg_color or 0x000000AA
 r.ImGui_DrawList_AddRectFilled(draw_list, screen_x, screen_y, screen_x + total_width, screen_y + total_height, bg_color, 3)
 
 if settings.color_picker_show_border then
 local border_color = settings.color_picker_border_color or 0x888888FF
 r.ImGui_DrawList_AddRect(draw_list, screen_x, screen_y, screen_x + total_width, screen_y + total_height, border_color, 3, 0, 2)
 end
 end
 
 for i = 1, num_colors do
 local color_data = colors[i]
 if not color_data then break end
 
 local row, col
 if layout == 0 then
 row = math.floor((i - 1) / columns)
 col = (i - 1) % columns
 elseif layout == 1 then
 row = 0
 col = i - 1
 else
 row = i - 1
 col = 0
 end
 
 local button_x = screen_x + padding + (col * (button_size + spacing))
 local button_y = screen_y + padding + (row * (button_size + spacing))
 r.ImGui_SetCursorScreenPos(ctx, button_x, button_y)
 
 local c = color_data.imgui
 local a = ((c >> 24) & 0xFF) / 255
 local r_val = ((c >> 16) & 0xFF) / 255
 local g_val = ((c >> 8) & 0xFF) / 255
 local b_val = (c & 0xFF) / 255
 
 r_val = math.min(1.0, r_val * 1.3)
 g_val = math.min(1.0, g_val * 1.3)
 b_val = math.min(1.0, b_val * 1.3)
 
 local bright_color = (math.floor(a*255) << 24) | 
 (math.floor(r_val*255) << 16) | 
 (math.floor(g_val*255) << 8) | 
 math.floor(b_val*255)
 
 local rounding = settings.color_picker_rounding or 0
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), rounding)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), color_data.imgui)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), bright_color)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), bright_color)
 
 if r.ImGui_Button(ctx, "##color" .. i, button_size, button_size) then
 local applied = false
 local target = settings.color_picker_target or 0
 
 if target == 0 then
 applied = ApplyColorToTracks(color_data.native)
 elseif target == 1 then
 applied = ApplyColorToItems(color_data.native)
 elseif target == 2 then
 applied = ApplyColorToTakes(color_data.native)
 elseif target == 3 then
 applied = ApplyColorToMarkers(color_data.native, false)
 elseif target == 4 then
 applied = ApplyColorToMarkers(color_data.native, true)
 end
 end
 
 r.ImGui_PopStyleColor(ctx, 3)
 r.ImGui_PopStyleVar(ctx, 1)
 
 if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
 color_picker_rightclick_index = i
 r.ImGui_OpenPopup(ctx, "ColorPickerTargetMenu")
 end
 
 if r.ImGui_IsItemHovered(ctx) then
 local target_names = {"tracks", "items", "takes", "markers", "regions"}
 r.ImGui_SetTooltip(ctx, "Click color to apply to selected " .. (target_names[settings.color_picker_target + 1] or "items") .. "\nRight-click to change target")
 end
 end
 
 r.ImGui_SetCursorScreenPos(ctx, screen_x + total_width, screen_y + total_height)
 r.ImGui_Dummy(ctx, 0, 0)
 
 -- Store the full color picker rect for edit mode overlay
 local wx, wy = r.ImGui_GetWindowPos(ctx)
 StoreElementRectUnion("color_picker", screen_x, screen_y, screen_x + total_width, screen_y + total_height)
 
 if r.ImGui_BeginPopup(ctx, "ColorPickerTargetMenu") then
 if settings.color_picker_use_custom_colors and color_picker_rightclick_index then
 if type(settings.color_picker_custom_colors) ~= "table" then settings.color_picker_custom_colors = {} end
 local idx = color_picker_rightclick_index
 r.ImGui_Text(ctx, "Edit color " .. idx .. ":")
 local cur = settings.color_picker_custom_colors[idx] or 0x808080FF
 local edit_flags = r.ImGui_ColorEditFlags_NoInputs()
 local chg, newc = r.ImGui_ColorEdit4(ctx, "##cp_edit_color", cur, edit_flags)
 if chg then
 settings.color_picker_custom_colors[idx] = (newc | 0xFF)
 SaveSettings()
 end
 r.ImGui_Separator(ctx)
 end
 r.ImGui_Text(ctx, "Apply color to:")
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Track", nil, settings.color_picker_target == 0) then
 settings.color_picker_target = 0
 SaveSettings()
 end
 if r.ImGui_MenuItem(ctx, "Item", nil, settings.color_picker_target == 1) then
 settings.color_picker_target = 1
 SaveSettings()
 end
 if r.ImGui_MenuItem(ctx, "Take", nil, settings.color_picker_target == 2) then
 settings.color_picker_target = 2
 SaveSettings()
 end
 if r.ImGui_MenuItem(ctx, "Marker", nil, settings.color_picker_target == 3) then
 settings.color_picker_target = 3
 SaveSettings()
 end
 if r.ImGui_MenuItem(ctx, "Region", nil, settings.color_picker_target == 4) then
 settings.color_picker_target = 4
 SaveSettings()
 end
 r.ImGui_EndPopup(ctx)
 end
end

local function SetProjectTempoGlobal(new_tempo)
 if not new_tempo or new_tempo <= 0 then return end
 local proj = 0
 local count = reaper.CountTempoTimeSigMarkers(proj)
 if count == 0 then
 reaper.GetSetProjectInfo(proj, 'TEMPO', new_tempo, true)
 else
 local cursor = reaper.GetCursorPosition()
 local target_index = nil
 local target_timepos, target_measurepos, target_beatpos, target_num, target_denom, target_lineartempo
 for i = 0, count - 1 do
 local ok, timepos, measurepos, beatpos, bpm, num, denom, lineartempo = reaper.GetTempoTimeSigMarker(proj, i)
 if ok then
 if timepos <= cursor then
 target_index = i
 target_timepos = timepos
 target_measurepos = measurepos
 target_beatpos = beatpos
 target_num = num
 target_denom = denom
 target_lineartempo = lineartempo
 else
 break 
 end
 end
 end
 if not target_index then
 local ok, timepos, measurepos, beatpos, bpm, num, denom, lineartempo = reaper.GetTempoTimeSigMarker(proj, 0)
 if ok then
 target_index = 0
 target_timepos = timepos
 target_measurepos = measurepos
 target_beatpos = beatpos
 target_num = num
 target_denom = denom
 target_lineartempo = lineartempo
 end
 end
 if target_index then
 reaper.SetTempoTimeSigMarker(proj, target_index, target_timepos, target_measurepos, target_beatpos, new_tempo, target_num, target_denom, target_lineartempo)
 end
 end
 if reaper.CSurf_OnTempoChange then reaper.CSurf_OnTempoChange(new_tempo) end
 reaper.UpdateTimeline()
end

function ShowTempo(main_window_width, main_window_height)
 if not settings.show_tempo then return end
 local tempo = reaper.Master_GetTempo()

 reaper.ImGui_SetCursorPosX(ctx, settings.tempo_x_px and ScalePosX(settings.tempo_x_px, main_window_width, settings) or (settings.tempo_x * main_window_width))
 reaper.ImGui_SetCursorPosY(ctx, settings.tempo_y_px and ScalePosY(settings.tempo_y_px, main_window_height, settings) or (settings.tempo_y * main_window_height))

 reaper.ImGui_PushItemWidth(ctx, settings.font_size * 4)
 local tempo_text = string.format("%.1f", tempo)
 if settings.tempo_button_color then
 local hov = settings.tempo_button_color_hover or settings.tempo_button_color
 local act = hov
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Button(), GetButtonColorWithTransparency(settings.tempo_button_color))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(hov))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(act))
 end
 
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameBorderSize(), 0)
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameRounding(), settings.tempo_button_rounding or 0)
 
 local play_state = reaper.GetPlayState()
 local position = (play_state == 1) and reaper.GetPlayPosition() or reaper.GetCursorPosition()
 local retval, pos, measurepos, beatpos, bpm_marker, timesig_num, timesig_denom = reaper.GetTempoTimeSigMarker(0, 0)
 if not retval then timesig_num, timesig_denom = 4,4 end
 local _, measures, cml, fullbeats = reaper.TimeMap2_timeToBeats(0, position)
 measures = measures or 0
 local beatsInMeasure = fullbeats % timesig_num
 local ticks = math.floor((beatsInMeasure - math.floor(beatsInMeasure)) * 960/10)
 local mbt_str = string.format("%d.%d.%02d", math.floor(measures+1), math.floor(beatsInMeasure+1), ticks)
 local combined_mbt = mbt_str
 if font_tempo then reaper.ImGui_PushFont(ctx, font_tempo, settings.tempo_font_size or settings.font_size) end
 
 local tempo_text_col = settings.tempo_text_color or 0xFFFFFFFF
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Text(), tempo_text_col)
 reaper.ImGui_Button(ctx, tempo_text)
 local tempo_hovered = reaper.ImGui_IsItemHovered(ctx)
 local tempo_active = reaper.ImGui_IsItemActive(ctx)
 reaper.ImGui_PopStyleColor(ctx)
 
 if tempo_hovered or tempo_active then
  local overlay_text_col = tempo_active and (settings.tempo_text_color_active or tempo_text_col) or (settings.tempo_text_color_hover or tempo_text_col)
  if overlay_text_col ~= tempo_text_col then
   local dl = reaper.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = reaper.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = reaper.ImGui_GetItemRectMax(ctx)
   local text_w, text_h = reaper.ImGui_CalcTextSize(ctx, tempo_text)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   local bg_col = tempo_active and (settings.tempo_button_color_active or 0x555555FF) or (settings.tempo_button_color_hover or 0x444444FF)
   reaper.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.tempo_button_rounding or 0)
   reaper.ImGui_DrawList_AddTextEx(dl, font_tempo or reaper.ImGui_GetFont(ctx), settings.tempo_font_size or settings.font_size, text_x, text_y, overlay_text_col, tempo_text)
  end
 end
 
 if settings.tempo_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.tempo_border_color or 0xFFFFFFFF
 local border_thickness = settings.tempo_border_size or 1.0
 local rounding = settings.tempo_button_rounding or 0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
 end
 
 reaper.ImGui_PopStyleVar(ctx, 2) 
 
 StoreElementRect("tempo")
 if font_tempo then reaper.ImGui_PopFont(ctx) end
 local tempo_button_left_click = reaper.ImGui_IsItemClicked(ctx, 0)
 local tempo_button_right_click = reaper.ImGui_IsItemClicked(ctx, 1)
 if settings.tempo_button_color then
 reaper.ImGui_PopStyleColor(ctx, 3)
 end

 if (not settings.edit_mode) and reaper.ImGui_IsItemHovered(ctx) then
 local wheel = reaper.ImGui_GetMouseWheel(ctx) or 0
 if wheel ~= 0 then
 local delta = (wheel > 0) and math.ceil(wheel) or math.floor(wheel)
 local new_tempo = math.max(1, math.min(590, math.floor(tempo + delta + 0.5)))
 if reaper.CSurf_OnTempoChange then
 reaper.CSurf_OnTempoChange(new_tempo)
 else
 reaper.GetSetProjectInfo(0, 'TEMPO', new_tempo, true)
 end
 end
 end


 if (not settings.edit_mode) and tempo_button_left_click then
 tempo_drag.dragging = true
 tempo_drag.start_value = tempo
 tempo_drag.accumulated_delta = 0
 if reaper.ImGui_ResetMouseDragDelta then
 reaper.ImGui_ResetMouseDragDelta(ctx, 0)
 end
 if reaper.JS_Mouse_SetCursor then
 reaper.JS_Mouse_SetCursor(reaper.JS_Mouse_LoadCursor(0))
 end
 end

 if (not settings.edit_mode) and tempo_drag.dragging and reaper.ImGui_IsMouseDown(ctx, 0) then
 local _, dy = reaper.ImGui_GetMouseDragDelta(ctx, 0)
 if reaper.ImGui_ResetMouseDragDelta then
 reaper.ImGui_ResetMouseDragDelta(ctx, 0)
 end
 if dy and dy ~= 0 then
 local sensitivity = 5
 tempo_drag.accumulated_delta = tempo_drag.accumulated_delta + (-dy / sensitivity)
 local adjusted_tempo = math.floor(tempo_drag.start_value + tempo_drag.accumulated_delta + 0.5)
 adjusted_tempo = math.max(1, math.min(590, adjusted_tempo))
 if adjusted_tempo ~= math.floor(tempo + 0.5) then
 reaper.CSurf_OnTempoChange(adjusted_tempo)
 tempo_drag.start_value = adjusted_tempo
 tempo_drag.accumulated_delta = 0
 end
 end
 if reaper.ImGui_SetMouseCursor and reaper.ImGui_MouseCursor_ResizeNS then
 reaper.ImGui_SetMouseCursor(ctx, reaper.ImGui_MouseCursor_ResizeNS())
 end
 end

 if (not settings.edit_mode) and tempo_drag.dragging and not reaper.ImGui_IsMouseDown(ctx, 0) then
 tempo_drag.dragging = false
 if reaper.JS_Mouse_SetCursor then
 reaper.JS_Mouse_SetCursor(reaper.JS_Mouse_LoadCursor(32512))
 end
 end

 if (not settings.edit_mode) and tempo_button_right_click then
 reaper.ImGui_OpenPopup(ctx, "TempoMenu")
 end

 if (not settings.edit_mode) and reaper.ImGui_BeginPopup(ctx, "TempoMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 reaper.ImGui_Text(ctx, "Set Tempo:")
 reaper.ImGui_PushItemWidth(ctx, 100)
 local popup_tempo = tempo
 local rv_popup, new_popup_tempo = reaper.ImGui_InputDouble(ctx, "##PopupTempo", popup_tempo, 1, 10, "%.1f")
 if rv_popup then
 new_popup_tempo = math.max(2, math.min(500, new_popup_tempo))
 SetProjectTempoGlobal(new_popup_tempo)
 end
 reaper.ImGui_PopItemWidth(ctx)

 reaper.ImGui_Separator(ctx)

 settings.tempo_presets = settings.tempo_presets or {60,80,100,120,140,160,180}
 table.sort(settings.tempo_presets, function(a,b) return a<b end)
 local i = 1
 while i <= #settings.tempo_presets do
 local bpm_val = tonumber(settings.tempo_presets[i])
 if bpm_val then
 if reaper.ImGui_MenuItem(ctx, string.format("%g BPM", bpm_val)) then
 SetProjectTempoGlobal(bpm_val)
 end
 end
 i=i+1
 end

 reaper.ImGui_Separator(ctx)
 if reaper.ImGui_BeginMenu(ctx, "Edit Presets") then
 if not editing_tempo_presets then
 editing_tempo_presets = {}
 for ii,vv in ipairs(settings.tempo_presets) do editing_tempo_presets[ii]=vv end
 end
 
 local remove_index = nil
 for idx, v in ipairs(editing_tempo_presets) do
 reaper.ImGui_PushID(ctx, idx)
 reaper.ImGui_PushItemWidth(ctx, 60)
 local changed, new_val = reaper.ImGui_InputDouble(ctx, "##tp", v, 0,0,"%.2f")
 reaper.ImGui_PopItemWidth(ctx)
 reaper.ImGui_SameLine(ctx)
 if reaper.ImGui_Button(ctx, "X") then remove_index = idx end
 if changed then
 if new_val and new_val>=2 and new_val<=500 then
 editing_tempo_presets[idx] = new_val
 elseif new_val and new_val < 2 then
 end
 end
 reaper.ImGui_PopID(ctx)
 end
 if remove_index then table.remove(editing_tempo_presets, remove_index) end
 reaper.ImGui_Separator(ctx)
 temp_new_preset_val = temp_new_preset_val or 120.0
 reaper.ImGui_PushItemWidth(ctx, 80)
 local add_changed, add_val = reaper.ImGui_InputDouble(ctx, "##addPreset", temp_new_preset_val, 0,0,"%.2f")
 if add_changed then temp_new_preset_val = add_val end
 reaper.ImGui_PopItemWidth(ctx); reaper.ImGui_SameLine(ctx)
 if reaper.ImGui_Button(ctx, "Add") then
 if add_val and add_val>=2 and add_val<=500 then
 local exists=false; for _,v in ipairs(editing_tempo_presets) do if math.abs(v-add_val)<0.0001 then exists=true break end end
 if not exists then table.insert(editing_tempo_presets, add_val) end
 end
 end
 reaper.ImGui_Separator(ctx)
 if reaper.ImGui_Button(ctx, "Save Presets") then
 local cleaned = {}
 local seen = {}
 for _,val in ipairs(editing_tempo_presets) do
 if type(val)=="number" and val>=2 and val<=500 then
 local key = string.format("%.3f", val)
 if not seen[key] then table.insert(cleaned, val); seen[key]=true end
 end
 end
 table.sort(cleaned, function(a,b) return a<b end)
 settings.tempo_presets = cleaned
 SaveSettings()
 editing_tempo_presets = nil
 end
 reaper.ImGui_SameLine(ctx)
 if reaper.ImGui_Button(ctx, "Reset Defaults") then
 editing_tempo_presets = {60,80,100,120,140,160,180}
 end
 reaper.ImGui_SameLine(ctx)
 if reaper.ImGui_Button(ctx, "Cancel") then editing_tempo_presets = nil end
 
 reaper.ImGui_EndMenu(ctx)
 end

 reaper.ImGui_Separator(ctx)

 if reaper.ImGui_MenuItem(ctx, "Reset to 120 BPM") then
 SetProjectTempoGlobal(120.0)
 end

 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 reaper.ImGui_EndPopup(ctx)
 end

 reaper.ImGui_PopItemWidth(ctx)
end

function ShowWindowSetPicker(main_window_width, main_window_height)
 if not settings.show_window_set_picker then return end
 
 local button_count = settings.window_set_picker_button_count or 10
 if button_count < 2 then button_count = 2 end
 if button_count > 10 then button_count = 10 end
 
 local button_width = settings.window_set_picker_button_width or 40
 local button_height = settings.window_set_picker_button_height or 30
 local spacing = settings.window_set_picker_spacing or 4
 local font_size = settings.window_set_picker_font_size or 12
 local show_names = settings.window_set_picker_show_names or false
 
 -- Initialize custom names table if needed
 if not settings.window_set_picker_names then
  settings.window_set_picker_names = {}
 end
 
 -- Calculate total width
 local total_width = (button_width * button_count) + (spacing * (button_count - 1))
 
 -- Set position
 local pos_x = settings.window_set_picker_x_px and ScalePosX(settings.window_set_picker_x_px, main_window_width, settings) 
              or (settings.window_set_picker_x * main_window_width)
 local pos_y = settings.window_set_picker_y_px and ScalePosY(settings.window_set_picker_y_px, main_window_height, settings) 
              or (settings.window_set_picker_y * main_window_height)
 
 reaper.ImGui_SetCursorPosX(ctx, pos_x)
 reaper.ImGui_SetCursorPosY(ctx, pos_y)
 
 local button_color = settings.window_set_picker_button_color or 0x444444FF
 local hover_color = settings.window_set_picker_button_hover_color or 0x666666FF
 local active_color = settings.window_set_picker_button_active_color or 0x888888FF
 local rounding = settings.window_set_picker_rounding or 4
 local wsp_text_col = settings.window_set_picker_text_color or 0xFFFFFFFF
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Button(), GetButtonColorWithTransparency(button_color))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(hover_color))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(active_color))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Text(), wsp_text_col)
 
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameBorderSize(), 0)
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameRounding(), rounding)
 
 local font_pushed = false
 if font_windowset_picker then 
  reaper.ImGui_PushFont(ctx, font_windowset_picker, font_size)
  font_pushed = true
 end
 
 for i = 1, button_count do
  if i > 1 then
   reaper.ImGui_SameLine(ctx, 0, spacing)
  end
  
  local custom_name = settings.window_set_picker_names[i]
  local button_label = tostring(i)
  if show_names and custom_name and custom_name ~= "" then
   button_label = custom_name
  end
  
  local clicked = reaper.ImGui_Button(ctx, button_label, button_width, button_height)
  local wsp_hovered = reaper.ImGui_IsItemHovered(ctx)
  local wsp_active = reaper.ImGui_IsItemActive(ctx)
  
  if (wsp_hovered or wsp_active) then
   local overlay_text_col = wsp_active and (settings.window_set_picker_text_color_active or wsp_text_col) or (settings.window_set_picker_text_color_hover or wsp_text_col)
   if overlay_text_col ~= wsp_text_col then
    local dl = reaper.ImGui_GetWindowDrawList(ctx)
    local min_x, min_y = reaper.ImGui_GetItemRectMin(ctx)
    local max_x, max_y = reaper.ImGui_GetItemRectMax(ctx)
    local text_w, text_h = reaper.ImGui_CalcTextSize(ctx, button_label)
    local text_x = min_x + ((max_x - min_x) - text_w) / 2
    local text_y = min_y + ((max_y - min_y) - text_h) / 2
    local bg_col = wsp_active and active_color or hover_color
    reaper.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), rounding)
    reaper.ImGui_DrawList_AddTextEx(dl, font_windowset_picker or reaper.ImGui_GetFont(ctx), font_size, text_x, text_y, overlay_text_col, button_label)
   end
  end
  
  if settings.window_set_picker_show_border then
   local dl = r.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
   local border_col = settings.window_set_picker_border_color or 0x888888FF
   local border_thickness = settings.window_set_picker_border_size or 1
   r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
  end
  
  if clicked and not settings.edit_mode then
   local command_id = 40454 + (i - 1)
   reaper.Main_OnCommand(command_id, 0)
  end
  
  if reaper.ImGui_IsItemClicked(ctx, 1) and not settings.edit_mode then
   reaper.ImGui_OpenPopup(ctx, "WindowSetMenu" .. i)
  end
  
  if reaper.ImGui_BeginPopup(ctx, "WindowSetMenu" .. i) then
   local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
   
   local menu_label = "Save Current Window Set to Slot " .. i
   if show_names and custom_name and custom_name ~= "" then
    menu_label = "Save Current Window Set to '" .. custom_name .. "'"
   end
   
   if reaper.ImGui_MenuItem(ctx, menu_label) then
    local save_command_id = 40474 + (i - 1)
    reaper.Main_OnCommand(save_command_id, 0)
   end
   
   reaper.ImGui_Separator(ctx)
   
   if reaper.ImGui_MenuItem(ctx, "Take Screenshot") then
    local success, filename, w, h = CaptureWindowSetScreenshot(i)
    if success then
    end
   end
   
   PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
   reaper.ImGui_EndPopup(ctx)
  end
  
  -- Show screenshot on hover
  if settings.window_set_picker_show_screenshot_preview and reaper.ImGui_IsItemHovered(ctx) and not settings.edit_mode then
   local texture = LoadWindowSetScreenshot(i)
   if texture and reaper.ImGui_ValidatePtr(texture, 'ImGui_Image*') then
    reaper.ImGui_BeginTooltip(ctx)
    local ok, img_w, img_h = pcall(reaper.ImGui_Image_GetSize, texture)
    if ok and img_w > 0 and img_h > 0 then
     local display_w = 300
     local display_h = math.floor((img_h / img_w) * display_w)
     reaper.ImGui_Image(ctx, texture, display_w, display_h)
    end
    reaper.ImGui_EndTooltip(ctx)
   end
  end
 end
 
 if font_pushed then reaper.ImGui_PopFont(ctx) end
 
 reaper.ImGui_PopStyleVar(ctx, 2)
 reaper.ImGui_PopStyleColor(ctx, 4)
 
 StoreElementRect("window_set_picker")
end

function ShowTimeSignature(main_window_width, main_window_height)
 if not settings.show_timesig_button then return end 
 reaper.ImGui_SameLine(ctx)
 reaper.ImGui_SetCursorPosX(ctx, settings.timesig_x_px and ScalePosX(settings.timesig_x_px, main_window_width, settings) or ((settings.timesig_x or (settings.tempo_x + 0.05)) * main_window_width))
 reaper.ImGui_SetCursorPosY(ctx, settings.timesig_y_px and ScalePosY(settings.timesig_y_px, main_window_height, settings) or ((settings.timesig_y or settings.tempo_y) * main_window_height))
 
 local timesig_num, timesig_denom = 4, 4
 local play_state = r.GetPlayState()
 local check_pos
 if play_state & 1 == 1 then
  check_pos = r.GetPlayPosition()
 else
  check_pos = r.GetCursorPosition()
 end
 
 local num_markers = r.CountTempoTimeSigMarkers(0)
 local active_marker_idx = -1
 
 for i = num_markers - 1, 0, -1 do
  local retval, timepos, measurepos, beatpos, bpm, sig_num, sig_denom = r.GetTempoTimeSigMarker(0, i)
  if retval and timepos <= check_pos then
   timesig_num = sig_num
   timesig_denom = sig_denom
   active_marker_idx = i
   break
  end
 end
 
 if active_marker_idx == -1 then
  local retval, bpm, bpi = r.GetProjectTimeSignature2(0)
  if retval and bpi and bpi > 0 then
   timesig_num = math.floor(bpi)
   timesig_denom = 4
  end
 end

 if not timesig_num or timesig_num <= 0 then timesig_num = 4 end
 if not timesig_denom or timesig_denom <= 0 then timesig_denom = 4 end

 if font_timesig then reaper.ImGui_PushFont(ctx, font_timesig, settings.timesig_font_size or settings.font_size) end
 local ts_text = string.format("%d/%d", timesig_num, timesig_denom)
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Button(), GetButtonColorWithTransparency(settings.timesig_button_color or settings.button_normal))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(settings.timesig_button_color_hover or settings.button_hovered))
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(settings.timesig_button_color_active or settings.button_active))
 local timesig_text_col = settings.timesig_text_color or 0xFFFFFFFF
 reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Text(), timesig_text_col)
 
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameBorderSize(), 0)
 reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FrameRounding(), settings.timesig_button_rounding or 0)
 
 local clicked_ts = reaper.ImGui_Button(ctx, ts_text)
 local timesig_hovered = reaper.ImGui_IsItemHovered(ctx)
 local timesig_active = reaper.ImGui_IsItemActive(ctx)
 reaper.ImGui_PopStyleColor(ctx, 4)
 
 if (timesig_hovered or timesig_active) then
  local overlay_text_col = timesig_active and (settings.timesig_text_color_active or timesig_text_col) or (settings.timesig_text_color_hover or timesig_text_col)
  if overlay_text_col ~= timesig_text_col then
   local dl = reaper.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = reaper.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = reaper.ImGui_GetItemRectMax(ctx)
   local text_w, text_h = reaper.ImGui_CalcTextSize(ctx, ts_text)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   local bg_col = timesig_active and (settings.timesig_button_color_active or 0x555555FF) or (settings.timesig_button_color_hover or 0x444444FF)
   reaper.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.timesig_button_rounding or 0)
   reaper.ImGui_DrawList_AddTextEx(dl, font_timesig or reaper.ImGui_GetFont(ctx), settings.timesig_font_size or settings.font_size, text_x, text_y, overlay_text_col, ts_text)
  end
 end
 
 if settings.timesig_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.timesig_border_color or 0xFFFFFFFF
 local border_thickness = settings.timesig_border_size or 1.0
 local rounding = settings.timesig_button_rounding or 0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
 end
 
 reaper.ImGui_PopStyleVar(ctx, 2) 
 if clicked_ts or reaper.ImGui_IsItemClicked(ctx,1) then
 reaper.ImGui_OpenPopup(ctx, "TimeSigPopup")
 end
 StoreElementRect("timesig")
 if font_timesig then reaper.ImGui_PopFont(ctx) end
 if reaper.ImGui_BeginPopup(ctx, "TimeSigPopup") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 reaper.ImGui_Text(ctx, "Set Time Signature")
 reaper.ImGui_Separator(ctx)
 reaper.ImGui_PushItemWidth(ctx, 60)
 
 if not timesig_popup_num then timesig_popup_num = timesig_num end
 if not timesig_popup_denom then timesig_popup_denom = timesig_denom end
 
 local rv_num, new_num = reaper.ImGui_InputInt(ctx, "Numerator", timesig_popup_num, 0, 0)
 local rv_denom, new_denom = reaper.ImGui_InputInt(ctx, "Denominator", timesig_popup_denom, 0, 0)
 
 if rv_num and new_num > 0 then timesig_popup_num = new_num end
 if rv_denom and new_denom > 0 then timesig_popup_denom = new_denom end
 
 reaper.ImGui_PopItemWidth(ctx)
 
 reaper.ImGui_Separator(ctx)
 settings.timesig_create_marker_at_cursor = settings.timesig_create_marker_at_cursor or false
 local rv_marker, new_marker = reaper.ImGui_Checkbox(ctx, "Create marker at cursor/play position", settings.timesig_create_marker_at_cursor)
 if rv_marker then
 settings.timesig_create_marker_at_cursor = new_marker
 SaveSettings()
 end
 
 reaper.ImGui_Separator(ctx)
 if reaper.ImGui_Button(ctx, "Apply") then
 reaper.Undo_BeginBlock()
 
 local target_pos = 0
 if settings.timesig_create_marker_at_cursor then
 local play_state = reaper.GetPlayState()
 if play_state & 1 == 1 then
 target_pos = reaper.GetPlayPosition()
 else
 target_pos = reaper.GetCursorPosition()
 end
 end
 
 reaper.SetTempoTimeSigMarker(0, -1, target_pos, -1, -1, -1, timesig_popup_num, timesig_popup_denom, false)
 reaper.Undo_EndBlock("Change time signature", 1|4|8)
 
 timesig_popup_num = nil
 timesig_popup_denom = nil
 reaper.ImGui_CloseCurrentPopup(ctx)
 end
 
 reaper.ImGui_SameLine(ctx)
 if reaper.ImGui_Button(ctx, "Close") then 
 timesig_popup_num = nil
 timesig_popup_denom = nil
 reaper.ImGui_CloseCurrentPopup(ctx) 
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 reaper.ImGui_EndPopup(ctx)
 else
 timesig_popup_num = nil
 timesig_popup_denom = nil
 end
end

function ShowTimeSelection(main_window_width, main_window_height)
 if not settings.show_timesel then return end
 
 local start_time, end_time = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
 local length = end_time - start_time
 
 local time_offset = r.GetProjectTimeOffset(0, false)
 local display_start = start_time + time_offset
 local display_end = end_time + time_offset
 
 local abs_start = math.abs(display_start)
 local sign_start = display_start < 0 and "-" or ""
 local minutes_start = math.floor(abs_start / 60)
 local seconds_start = abs_start % 60
 local sec_format = string.format("%s%d:%06.3f", sign_start, minutes_start, seconds_start)
 
 local start_midi = BarsBeats(start_time)
 
 local abs_end = math.abs(display_end)
 local sign_end = display_end < 0 and "-" or ""
 local minutes_end = math.floor(abs_end / 60)
 local seconds_end = abs_end % 60
 local end_format = string.format("%s%d:%06.3f", sign_end, minutes_end, seconds_end)
 
 local end_midi = BarsBeats(end_time)
 
 local minutes_len = math.floor(length / 60)
 local seconds_len = length % 60
 local len_format = string.format("%d:%06.3f", minutes_len, seconds_len)
 
 local len_midi = BarsBeatsLength(length, start_time)

 r.ImGui_SetCursorPosX(ctx, settings.timesel_x_px and ScalePosX(settings.timesel_x_px, main_window_width, settings) or (settings.timesel_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.timesel_y_px and ScalePosY(settings.timesel_y_px, main_window_height, settings) or (settings.timesel_y * main_window_height))

 if settings.timesel_toggle_invisible then
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
 else
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), settings.timesel_color or 0x333333FF)
 end

 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.timesel_button_rounding or 0)

 local label_prefix = (settings.show_timesel_label ~= false) and "Selection: " or ""
 local display_text = ""
 if settings.show_beats and settings.show_time then
 display_text = string.format("%s%s | %s | %s | %s | %s | %s",
 label_prefix,
 start_midi, sec_format,
 end_midi, end_format,
 len_midi, len_format)
 elseif settings.show_beats then
 display_text = string.format("%s%s | %s | %s",
 label_prefix,
 start_midi, end_midi, len_midi)
 elseif settings.show_time then
 display_text = string.format("%s%s | %s | %s",
 label_prefix,
 sec_format, end_format, len_format)
 end

 if display_text == "" then
 if font_timesel then r.ImGui_PushFont(ctx, font_timesel, settings.timesel_font_size or settings.font_size) end
 if settings.timesel_text_color then r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.timesel_text_color) end
 r.ImGui_Button(ctx, "##TimeSelectionEmpty")
 if settings.timesel_text_color then r.ImGui_PopStyleColor(ctx) end
 if font_timesel then r.ImGui_PopFont(ctx) end
 else
 local timesel_text_col = settings.timesel_text_color or 0xFFFFFFFF
 if font_timesel then r.ImGui_PushFont(ctx, font_timesel, settings.timesel_font_size or settings.font_size) end
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), timesel_text_col)
 r.ImGui_Button(ctx, display_text)
 local timesel_hovered = r.ImGui_IsItemHovered(ctx)
 local timesel_active = r.ImGui_IsItemActive(ctx)
 r.ImGui_PopStyleColor(ctx)
 if font_timesel then r.ImGui_PopFont(ctx) end
 
 if (timesel_hovered or timesel_active) then
  local overlay_text_col = timesel_active and (settings.timesel_text_color_active or timesel_text_col) or (settings.timesel_text_color_hover or timesel_text_col)
  if overlay_text_col ~= timesel_text_col then
   local dl = r.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
   if font_timesel then r.ImGui_PushFont(ctx, font_timesel, settings.timesel_font_size or settings.font_size) end
   local text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   if not settings.timesel_toggle_invisible then
    local bg_col = timesel_active and (settings.timesel_button_color_active or 0x555555FF) or (settings.timesel_button_color_hover or 0x444444FF)
    r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.timesel_button_rounding or 0)
   end
   r.ImGui_DrawList_AddTextEx(dl, font_timesel or r.ImGui_GetFont(ctx), settings.timesel_font_size or settings.font_size, text_x, text_y, overlay_text_col, display_text)
   if font_timesel then r.ImGui_PopFont(ctx) end
  end
 end
 end
 
 if settings.timesel_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.timesel_border_color or 0xFFFFFFFF
 local border_thickness = settings.timesel_border_size or 1.0
 local rounding = settings.timesel_button_rounding or 0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
 end
 
 StoreElementRect("timesel")
 

 r.ImGui_PopStyleVar(ctx, 2) 
 
 if settings.timesel_toggle_invisible then
 r.ImGui_PopStyleColor(ctx, 3)
 else
 r.ImGui_PopStyleColor(ctx)
 end
end

local last_local_time_sec = -1
local cached_local_time = ""
local session_start_time = os.time()
local show_session_time = false

local function format_session_time(seconds)
 local h = math.floor(seconds / 3600)
 local m = math.floor((seconds % 3600) / 60)
 local s = seconds % 60
 if settings.time_display_hide_seconds then
  return string.format("%02d:%02d", h, m)
 else
  return string.format("%02d:%02d:%02d", h, m, s)
 end
end

local function GetBatteryStatus()
 battery_status.manual_refresh = false
 
 if r.GetOS():match("Win") then
  local handle = io.popen("wmic path Win32_Battery get EstimatedChargeRemaining,BatteryStatus /format:list 2>nul")
  if handle then
   local output = handle:read("*a")
   handle:close()
   
   if output and output ~= "" then
    local level = output:match("EstimatedChargeRemaining=(%d+)")
    if level then
     battery_status.level = tonumber(level)
    end
    
    local status = output:match("BatteryStatus=(%d+)")
    if status then
     battery_status.is_charging = (tonumber(status) == 2)
    end
   else
    battery_status.level = -1
    battery_status.is_charging = false
   end
  end
 
 elseif r.GetOS():match("OSX") or r.GetOS():match("macOS") then
  local handle = io.popen("pmset -g batt 2>/dev/null")
  if handle then
   local output = handle:read("*a")
   handle:close()
   
   if output then
    local level = output:match("(%d+)%%")
    if level then
     battery_status.level = tonumber(level)
    end
    
    battery_status.is_charging = output:match("charging") ~= nil
   end
  end
 
 elseif r.GetOS():match("Linux") then
  local capacity_file = io.open("/sys/class/power_supply/BAT0/capacity", "r")
  if capacity_file then
   local level = capacity_file:read("*n")
   capacity_file:close()
   if level then
    battery_status.level = level
   end
   
   local status_file = io.open("/sys/class/power_supply/BAT0/status", "r")
   if status_file then
    local status = status_file:read("*l")
    status_file:close()
    battery_status.is_charging = (status and status:match("Charging")) ~= nil
   end
  else
   local handle = io.popen("upower -i $(upower -e | grep BAT) 2>/dev/null | grep -E 'percentage|state'")
   if handle then
    local output = handle:read("*a")
    handle:close()
    
    if output and output ~= "" then
     local level = output:match("percentage:%s*(%d+)%%")
     if level then
      battery_status.level = tonumber(level)
     end
     battery_status.is_charging = output:match("state:%s*charging") ~= nil
    end
   end
  end
 end
 
 return battery_status.level, battery_status.is_charging
end

local function DrawBatteryIcon(draw_list, x, y, width, height, level, is_charging, color)
 local body_x1 = x
 local body_y1 = y + height * 0.1
 local body_x2 = x + width * 0.85
 local body_y2 = y + height * 0.9
 local body_rounding = height * 0.1
 
 local tip_x1 = x + width * 0.85
 local tip_y1 = y + height * 0.35
 local tip_x2 = x + width
 local tip_y2 = y + height * 0.65
 
 r.ImGui_DrawList_AddRect(draw_list, body_x1, body_y1, body_x2, body_y2, color, body_rounding, nil, 1.5)
 
 r.ImGui_DrawList_AddRectFilled(draw_list, tip_x1, tip_y1, tip_x2, tip_y2, color)
 
 if level > 0 then
 local fill_width = (body_x2 - body_x1 - 4) * (level / 100)
 local fill_x1 = body_x1 + 2
 local fill_y1 = body_y1 + 2
 local fill_x2 = fill_x1 + fill_width
 local fill_y2 = body_y2 - 2
 
 r.ImGui_DrawList_AddRectFilled(draw_list, fill_x1, fill_y1, fill_x2, fill_y2, color, body_rounding * 0.5)
 end
 
 if is_charging then
 local bolt_x = x + width * 0.35
 local bolt_y = y + height * 0.25
 local bolt_w = width * 0.3
 local bolt_h = height * 0.5
 
 local charging_color = settings.battery_color_charging or 0x00FFFFFF
 r.ImGui_DrawList_AddLine(draw_list, bolt_x + bolt_w * 0.5, bolt_y, bolt_x, bolt_y + bolt_h * 0.5, charging_color, 2)
 r.ImGui_DrawList_AddLine(draw_list, bolt_x, bolt_y + bolt_h * 0.5, bolt_x + bolt_w * 0.5, bolt_y + bolt_h * 0.5, charging_color, 2)
 r.ImGui_DrawList_AddLine(draw_list, bolt_x + bolt_w * 0.5, bolt_y + bolt_h * 0.5, bolt_x + bolt_w * 0.2, bolt_y + bolt_h, charging_color, 2)
 end
end

local function ShowBatteryStatus(main_window_width, main_window_height)
 if not settings.show_battery_status then return end
 
 local level = battery_status.level
 local is_charging = battery_status.is_charging
 
 local display_text = ""
 if level < 0 then
  display_text = "🔋 Click"
  level = 0
  is_charging = false
 else
  if settings.battery_show_icon then
   display_text = is_charging and "⚡" or "🔋"
   if settings.battery_show_percentage then
    display_text = display_text .. " "
   end
  end
  if settings.battery_show_percentage then
   display_text = display_text .. level .. "%"
  end
 end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.battery_x_px and ScalePosX(settings.battery_x_px, main_window_width, settings) or ((settings.battery_x or 0.90) * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.battery_y_px and ScalePosY(settings.battery_y_px, main_window_height, settings) or ((settings.battery_y or 0.02) * main_window_height))
 
 local battery_color
 if is_charging then
 battery_color = settings.battery_color_charging or 0x00FFFFFF
 elseif level > 60 then
 battery_color = settings.battery_color_high or 0x00FF00FF
 elseif level > (settings.battery_warning_threshold or 20) then
 battery_color = settings.battery_color_medium or 0xFFFF00FF
 else
 battery_color = settings.battery_color_low or 0xFF0000FF
 end
 
 if level <= (settings.battery_critical_threshold or 10) and not is_charging then
 local blink = math.floor(r.time_precise() * 2) % 2
 if blink == 0 then
 battery_color = 0xFF000088
 end
 end
 
 if font_battery then 
 r.ImGui_PushFont(ctx, font_battery, settings.battery_font_size or 14) 
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), battery_color)
 
 local screen_x, screen_y = r.ImGui_GetCursorScreenPos(ctx)
 r.ImGui_Text(ctx, display_text)
 local text_w, text_h = r.ImGui_CalcTextSize(ctx, display_text)
 
 r.ImGui_PopStyleColor(ctx)
 
 if settings.battery_use_custom_icon then
 local draw_list = r.ImGui_GetWindowDrawList(ctx)
 local icon_size = text_h * 0.9
 local icon_y = screen_y - (icon_size - text_h) * 0.5 + 2
 DrawBatteryIcon(draw_list, screen_x - icon_size - 5, icon_y, icon_size, icon_size, level, is_charging, battery_color)
 end
 
 if font_battery then 
 r.ImGui_PopFont(ctx) 
 end
 
 if r.ImGui_IsItemHovered(ctx) then
 local status_text = is_charging and "Charging" or "Discharging"
 local time_remaining = ""
 
 if level > 0 and not is_charging then
 local estimated_minutes = math.floor((level / 100) * 240)
 local hours = math.floor(estimated_minutes / 60)
 local minutes = estimated_minutes % 60
 time_remaining = string.format("\nEstimated: %dh %dm remaining", hours, minutes)
 end
 
 local tooltip = string.format(
 "Battery: %d%%\nStatus: %s%s\n\nClick to refresh", 
 level, 
 status_text,
 time_remaining
 )
 r.ImGui_SetTooltip(ctx, tooltip)
 
 if r.ImGui_IsItemClicked(ctx, 0) then
 battery_status.manual_refresh = true
 GetBatteryStatus()
 end
 end
 
 StoreElementRect("battery_status")
end

-- Displays (added in 2.3.0): the live screens. A VU meter, an LED strip and an LCD
-- that show something real: the level of the master or the selected track, the
-- beat, the transport state, the time, the tempo or a region name. They are drawn
-- by decor.lua (ButtonRenderer.Decor), so they look like the decor of the Buttons
-- tab (which stays purely decorative), and follow TK Theme like the decor does.
-- Keys per display <id>: show_<id>, <id>_x/_y, z_order_<id>, <id>_width, _height,
-- _style, _bezel, _theme, plus d_vu_source/_meters/_ref/_peak,
-- d_leds_mode/_downbeat/_labels/_source/_count, d_lcd_look/_source/_text/_upper/
-- _ghost/_gloss; 2.3.1: <id>_font (nil = Courier New) and <id>_font_bold (nil = bold).
-- Everything sits inside one function, so its locals do not count against the
-- main chunk's limit of 200.
do
 local function displays_setup()
  local D = { vu = { pos = { 0, 0 }, peak_until = { 0, 0 } }, leds = {} }
  local DEFS = {
   d_vu = { name = "VU meter", kind = "vu", w = 230, h = 70, x = 0.02 },
   d_leds = { name = "LED strip", kind = "ledstrip", w = 240, h = 24, x = 0.30 },
   d_lcd = { name = "LCD", kind = "lcd", w = 180, h = 48, x = 0.55 },
  }
  local LCD_KINDS = { "lcd", "led", "glass" }
  local function decor()
   local Decor = ButtonRenderer and ButtonRenderer.Decor or nil
   if Decor and not Decor.font_combo then
    -- the font list of the other components (with Sys for the system fonts), for
    -- the Font row of the displays and the decor elements (2.3.1)
    Decor.font_combo = function(c, label, current, on_pick)
     DrawFontComboWithSystemFonts(c, label, current, settings.use_system_fonts, on_pick,
      function(v) settings.use_system_fonts = v end)
    end
   end
   return Decor
  end
  local function rgba(rgb) return ((rgb & 0xFFFFFF) << 8) | 0xFF end

  -- the TK Theme palette while following, unless this display keeps its own colours
  local function pal_for(id)
   if settings[id .. "_theme"] == false then return nil end
   return TransportThemePalette and TransportThemePalette() or nil
  end
  local function play_pos()
   -- playing, recording or paused: where the play head is; stopped: the edit cursor
   local st = r.GetPlayState()
   if st & 3 ~= 0 then return r.GetPlayPosition(), st & 1 == 1 end
   return r.GetCursorPosition(), false
  end
  -- master, or the selected track (the master when none is selected)
  local function source_track(key)
   if (settings[key] or 0) == 1 then
    local tr = r.GetSelectedTrack(0, 0)
    if tr then return tr end
   end
   return r.GetMasterTrack(0)
  end
  local function peak(tr, ch)
   local a = tr and tonumber(r.Track_GetPeakInfo(tr, ch)) or 0
   if a ~= a or a < 0 or a == math.huge then return 0 end
   return a
  end
  local function amp_db(a)
   if a <= 0 then return -150 end
   return 20 * math.log(a, 10)
  end
  -- seconds since the last frame of this display (0 at the first, at most 0.25)
  local function dt_of(st, now)
   local dt = st.t and now - st.t or 0
   st.t = now
   if dt < 0 then return 0 end
   return math.min(0.25, dt)
  end
  local function lamp_colours(pal)
   local green = pal and pal.accent and rgba(pal.accent) or 0x4CD964FF
   local amber = pal and pal.warn and rgba(pal.warn) or 0xFFB84DFF
   local red = pal and pal.danger and rgba(pal.danger) or 0xE24B4AFF
   return green, amber, red
  end
  local function base(id, kind)
   return { decor = kind, decor_style = settings[id .. "_style"] or 1, decor_bezel = settings[id .. "_bezel"],
     decor_theme = settings[id .. "_theme"], decor_font = settings[id .. "_font"], decor_font_bold = settings[id .. "_font_bold"] }
  end

  ---------------------------------------------------------------- the displays
  local DRAW = {}

  -- VU: a needle that moves like a real VU (about 300 ms to settle), 0 VU at the
  -- reference level, a peak lamp that holds for 1.5 s
  DRAW.d_vu = function(Decor, dl, x, y, w, h, now, pal)
   local st = D.vu
   local dt = dt_of(st, now)
   local tr = source_track("d_vu_source")
   local ref = settings.d_vu_ref or -18
   local k = 1 - math.exp(-dt / 0.065)
   for ch = 1, 2 do
    local a = peak(tr, ch - 1)
    local target = Decor.VUPos(amp_db(a) - ref)
    st.pos[ch] = st.pos[ch] + (target - st.pos[ch]) * k
    if a >= 0.944 then st.peak_until[ch] = now + 1.5 end -- -0.5 dBFS
    if st.peak_until[ch] > now + 1.5 then st.peak_until[ch] = 0 end -- the clock went back
   end
   local lamp = settings.d_vu_peak ~= false
   local b = base("d_vu", "vu")
   if (settings.d_vu_meters or 1) == 1 then
    local gap = math.max(2, math.floor(w * 0.03))
    local half = (w - gap) / 2
    for ch = 1, 2 do
     b.vu_value, b.vu_label = st.pos[ch], ch == 1 and "L" or "R"
     if lamp then b.vu_peak = now < st.peak_until[ch] else b.vu_peak = nil end
     local x1 = x + (ch - 1) * (half + gap)
     Decor.Draw(ctx, dl, x1, y, x1 + half, y + h, b, pal)
    end
   else
    b.vu_value, b.vu_label = math.max(st.pos[1], st.pos[2]), "VU"
    if lamp then b.vu_peak = now < math.max(st.peak_until[1], st.peak_until[2]) else b.vu_peak = nil end
    Decor.Draw(ctx, dl, x, y, x + w, y + h, b, pal)
   end
  end

  -- LED strip: the beat, the transport state or a level meter
  DRAW.d_leds = function(Decor, dl, x, y, w, h, now, pal)
   local green, amber, red = lamp_colours(pal)
   local b = base("d_leds", "ledstrip")
   b.decor_bezel = settings.d_leds_backing == false and 0 or 1
   b.led_lit, b.led_cols = {}, {}
   if pal and pal.text then b.led_text, b.led_dim = rgba(pal.text), rgba(pal.soft or pal.text) end
   local mode = settings.d_leds_mode or 0
   if mode == 1 then
    local st = r.GetPlayState()
    local blink = (now % 1) < 0.5
    b.decor_count = 4
    b.led_lit = { st & 1 == 1 or (st & 2 == 2 and blink), st & 4 == 4, r.GetSetRepeat(-1) == 1,
      r.GetToggleCommandState(40364) == 1 }
    b.led_cols = { green, red, amber }
    if settings.d_leds_labels ~= false then b.led_labels = { "PLAY", "REC", "LOOP", "CLICK" } end
   elseif mode == 2 then
    local st = D.leds
    local dt = dt_of(st, now)
    local tr = source_track("d_leds_source")
    local db = amp_db(math.max(peak(tr, 0), peak(tr, 1)))
    st.db = math.max(db, (st.db or -150) - 30 * dt) -- falls back 30 dB a second
    local n = math.max(2, math.min(32, math.floor(settings.d_leds_count or 12)))
    b.decor_count = n
    for i = 1, n do
     local lo = -48 + 48 * (i - 1) / n
     b.led_lit[i] = st.db > lo
     b.led_cols[i] = lo >= -6 and red or (lo >= -18 and amber or green)
    end
   else
    local pos, playing = play_pos()
    local beats, _, cml = r.TimeMap2_timeToBeats(0, pos)
    local n = math.max(1, math.min(16, math.floor((tonumber(cml) or 4) + 0.5)))
    local cur = math.floor(tonumber(beats) or 0) + 1
    b.decor_count = n
    for i = 1, n do b.led_lit[i] = playing and i == cur end
    if settings.d_leds_downbeat ~= false then b.led_cols[1] = amber end
   end
   Decor.Draw(ctx, dl, x, y, x + w, y + h, b, pal)
  end

  -- LCD: time, bars and beats, tempo, signature, region, track or your own text
  local LCD_SOURCES = "Time\0Bars and beats\0Tempo\0Time signature\0Region\0Selected track\0Text\0"
  local function lcd_text()
   local src = settings.d_lcd_source or 0
   if src == 6 then return settings.d_lcd_text or "" end
   local pos = play_pos()
   local s
   if src == 1 then s = r.format_timestr_pos(pos, "", 2)
   elseif src == 2 then
    local _, _, tempo = r.TimeMap_GetTimeSigAtTime(0, pos)
    s = string.format("%.1f", tonumber(tempo) or 0)
   elseif src == 3 then
    local num, den = r.TimeMap_GetTimeSigAtTime(0, pos)
    s = math.floor(tonumber(num) or 4) .. "/" .. math.floor(tonumber(den) or 4)
   elseif src == 4 then
    local _, rgn = r.GetLastMarkerAndCurRegion(0, pos)
    if rgn and rgn >= 0 then
     local _, _, _, _, name = r.EnumProjectMarkers3(0, rgn)
     s = name
    end
   elseif src == 5 then
    local tr = r.GetSelectedTrack(0, 0)
    if tr then local _, name = r.GetTrackName(tr); s = name end
   else s = r.format_timestr_pos(pos, "", 0) end
   s = type(s) == "string" and s or ""
   if settings.d_lcd_upper then s = s:upper() end
   return s
  end
  DRAW.d_lcd = function(Decor, dl, x, y, w, h, now, pal)
   local b = base("d_lcd", LCD_KINDS[(settings.d_lcd_look or 0) + 1] or "lcd")
   b.decor_text, b.decor_ghost, b.decor_gloss = lcd_text(), settings.d_lcd_ghost, settings.d_lcd_gloss
   Decor.Draw(ctx, dl, x, y, x + w, y + h, b, pal)
  end

  function ShowTKDisplay(id, main_window_width, main_window_height)
   local d = DEFS[id]
   local Decor = decor()
   if not d or not Decor or not settings["show_" .. id] then return end
   local kx, ky = id .. "_x", id .. "_y"
   r.ImGui_SameLine(ctx)
   r.ImGui_SetCursorPosX(ctx, settings[kx .. "_px"] and ScalePosX(settings[kx .. "_px"], main_window_width, settings) or ((settings[kx] or d.x) * main_window_width))
   r.ImGui_SetCursorPosY(ctx, settings[ky .. "_px"] and ScalePosY(settings[ky .. "_px"], main_window_height, settings) or ((settings[ky] or 0.40) * main_window_height))
   local w = math.max(8, math.floor(settings[id .. "_width"] or d.w))
   local h = math.max(6, math.floor(settings[id .. "_height"] or d.h))
   local x, y = r.ImGui_GetCursorScreenPos(ctx)
   DRAW[id](Decor, r.ImGui_GetWindowDrawList(ctx), x, y, w, h, r.time_precise(), pal_for(id))
   r.ImGui_Dummy(ctx, w, h)
   StoreElementRect(id)
  end

  ---------------------------------------------------------------- settings
  local function segmented(ctx, label, key, labels, default, tip)
   SettingsUI.row(ctx, label, tip, { { key, default } })
   local picked = SettingsUI.segmented(ctx, key, labels, (settings[key] or default) + 1)
   if picked then settings[key] = picked - 1 end
  end
  local function check(label, key, tip)
   SettingsUI.row(ctx, label, tip, { { key, true } })
   local rv, v = r.ImGui_Checkbox(ctx, "##" .. key, settings[key] ~= false)
   if rv then settings[key] = v end
  end
  local OPTIONS = {
   d_vu = function(ctx)
    segmented(ctx, "Listens to", "d_vu_source", { "Master", "Selected track" }, 0, "With no track selected it listens to the master.")
    segmented(ctx, "Meters", "d_vu_meters", { "One", "Two (L and R)" }, 1)
    SettingsUI.row(ctx, "0 VU at", nil, { { "d_vu_ref", -18 } })
    local rv, v = r.ImGui_SliderInt(ctx, "##d_vu_ref", settings.d_vu_ref or -18, -24, -6, "%d dBFS")
    if rv then settings.d_vu_ref = v end
    SettingsUI.hint(ctx, "-18 dBFS is the usual reference for recording and mixing; -14 or -12 suits louder material.")
    check("Peak lamp", "d_vu_peak", "Lights for 1.5 s when the level reaches -0.5 dBFS")
   end,
   d_leds = function(ctx)
    SettingsUI.row(ctx, "Shows", nil, { { "d_leds_mode", 0 } })
    local rv, mode = r.ImGui_Combo(ctx, "##d_leds_mode", settings.d_leds_mode or 0, "Beat\0Transport\0Level meter\0")
    if rv then settings.d_leds_mode = mode end
    mode = settings.d_leds_mode or 0
    if mode == 0 then
     SettingsUI.hint(ctx, "One LED per beat of the bar; the beat lights while playing.")
     check("Accent the first beat", "d_leds_downbeat")
    elseif mode == 1 then
     SettingsUI.hint(ctx, "Play (blinks while paused), Record, Loop and Metronome.")
     check("Labels", "d_leds_labels", "PLAY REC LOOP CLICK next to the LEDs (on a wide enough strip)")
    else
     segmented(ctx, "Listens to", "d_leds_source", { "Master", "Selected track" }, 0, "With no track selected it listens to the master.")
     SettingsUI.row(ctx, "LEDs", nil, { { "d_leds_count", 12 } })
     local rvc, n = r.ImGui_SliderInt(ctx, "##d_leds_count", settings.d_leds_count or 12, 4, 32)
     if rvc then settings.d_leds_count = n end
     SettingsUI.hint(ctx, "-48 to 0 dBFS: green, amber from -18, red from -6.")
    end
    check("Backing", "d_leds_backing", "The dark strip behind the LEDs")
   end,
   d_lcd = function(ctx)
    SettingsUI.row(ctx, "Look", nil, { { "d_lcd_look", 0 } })
    local picked = SettingsUI.segmented(ctx, "d_lcd_look", { "LCD", "LED", "Glass" }, (settings.d_lcd_look or 0) + 1)
    if picked and picked - 1 ~= (settings.d_lcd_look or 0) then settings.d_lcd_look = picked - 1; settings.d_lcd_style = 1 end
    SettingsUI.row(ctx, "Shows", nil, { { "d_lcd_source", 0 } })
    local rv, src = r.ImGui_Combo(ctx, "##d_lcd_source", settings.d_lcd_source or 0, LCD_SOURCES)
    if rv then settings.d_lcd_source = src end
    if (settings.d_lcd_source or 0) == 6 then
     SettingsUI.row(ctx, "Text", nil, { { "d_lcd_text", "" } })
     local rvt, txt = r.ImGui_InputText(ctx, "##d_lcd_text", settings.d_lcd_text or "")
     if rvt then settings.d_lcd_text = txt end
    end
    SettingsUI.row(ctx, "Capitals", nil, { { "d_lcd_upper", false } })
    local rvu, up = r.ImGui_Checkbox(ctx, "##d_lcd_upper", settings.d_lcd_upper == true)
    if rvu then settings.d_lcd_upper = up end
    if (settings.d_lcd_look or 0) ~= 2 then check("Unlit segments", "d_lcd_ghost", "The faint 8s behind the digits, as on a real display") end
    check("Gloss", "d_lcd_gloss")
   end,
  }

  function ShowTKDisplaySettings(id, ctx, main_window_width, main_window_height)
   local d = DEFS[id]
   if not d then return end
   SettingsShowSwitch("show_" .. id, settings["show_" .. id] or false)
   if not settings["show_" .. id] then return end
   local Decor = decor()

   SettingsPositionCard(id .. "_x", id .. "_y", main_window_width, main_window_height)

   if SettingsUI.begin_card(ctx, d.name, id .. "_card") then
    OPTIONS[id](ctx)
    local kind = id == "d_lcd" and (LCD_KINDS[(settings.d_lcd_look or 0) + 1] or "lcd") or d.kind
    local k = Decor and Decor.Kind(kind)
    if k then
     SettingsUI.row(ctx, "Style", nil, { { id .. "_style", 1 } })
     local picked = SettingsUI.segmented(ctx, id .. "_style", k.styles, math.max(1, math.min(#k.styles, settings[id .. "_style"] or 1)))
     if picked then settings[id .. "_style"] = picked end
    end
    -- 2.3.1 (Rutgerus): the font of the text, to match the rest of the transport
    local has_text = id ~= "d_leds" or ((settings.d_leds_mode or 0) == 1 and settings.d_leds_labels ~= false)
    if Decor and Decor.FontRows and has_text then
     Decor.FontRows(ctx, SettingsUI, id, settings[id .. "_font"], settings[id .. "_font_bold"], function(name, bold)
      settings[id .. "_font"], settings[id .. "_font_bold"] = name, bold
     end, { id .. "_font", id .. "_font_bold" })
    end
    if kind ~= "glass" and kind ~= "ledstrip" then
     SettingsUI.row(ctx, "Frame", nil, { { id .. "_bezel", 2 } })
     local picked = SettingsUI.segmented(ctx, id .. "_bezel", { "None", "Thin", "Bezel" }, math.max(0, math.min(2, settings[id .. "_bezel"] or 2)) + 1)
     if picked then settings[id .. "_bezel"] = picked - 1 end
    end
    SettingsUI.end_card(ctx)
   end

   if SettingsUI.begin_card(ctx, "Size", id .. "_size") then
    SettingsUI.row(ctx, "Width", nil, { { id .. "_width", d.w } })
    local rv, v = r.ImGui_SliderInt(ctx, "##" .. id .. "_width", settings[id .. "_width"] or d.w, 20, 1600, "%d px")
    if rv then settings[id .. "_width"] = v end
    SettingsUI.row(ctx, "Height", nil, { { id .. "_height", d.h } })
    rv, v = r.ImGui_SliderInt(ctx, "##" .. id .. "_height", settings[id .. "_height"] or d.h, 8, 400, "%d px")
    if rv then settings[id .. "_height"] = v end
    SettingsUI.end_card(ctx)
   end

   if SettingsUI.begin_card(ctx, "Colours", id .. "_colours") then
    check("Follow TK Theme", id .. "_theme", "Use the TK Theme colours while Follow TK Theme is on (General > Base style)")
    SettingsUI.hint(ctx, "Otherwise the colours come from the Style above.")
    SettingsUI.end_card(ctx)
   end
   if not Decor then SettingsUI.hint(ctx, "decor.lua is missing from the Transport folder, so the display cannot be drawn.") end
  end
  decor() -- hands decor.lua the font list now, for the decor elements in the button editor too
 end
 displays_setup()
end

-- Widgets (added in 2.3.0): small cards in the style of the Marker & region bar,
-- drawn by one shared card renderer: Recording, Countdown, Track, Project & audio,
-- Musical position, Undo and CPU. Each has a Compact (one line) and a Stage
-- layout, its own font and colours, and follows TK Theme like the other parts.
-- Keys per widget <id>: show_<id>, <id>_x/_y, z_order_<id>, <id>_layout, _width,
-- _value_size, _rounding, <id>_font_*, the colours <id>_bg/_text/_dim/_accent/
-- _alert/_button_color and the widget's own <id>_show_* switches.
-- Everything sits inside one function, so its locals do not count against the
-- main chunk's limit of 200.
do
 local function widgets_setup()
  local W = { fonts = {}, poll = {}, cache_key = nil, regions = {}, markers = {}, rec_start = nil, font = nil }

  local DEFS = {
   { id = "w_record", name = "Recording", width = 300, x = 0.02,
     show = { { "w_record_show_click", "Metronome button" },
              { "w_record_show_disk", "Disk time", "An estimate: the free space on the recording drive for the armed channels at the current sample rate" } } },
   { id = "w_countdown", name = "Countdown", width = 280, x = 0.18,
     show = { { "w_countdown_show_name", "Name of what it counts to" }, { "w_countdown_show_progress", "Progress bar" } } },
   { id = "w_track", name = "Track", width = 320, x = 0.34,
     show = { { "w_track_show_buttons", "M S R buttons" }, { "w_track_show_meter", "Meter" }, { "w_track_show_info", "Volume and FX count" } } },
   { id = "w_project", name = "Project & audio", width = 340, x = 0.50,
     show = { { "w_project_show_device", "Audio device", "Sample rate, buffer size and output latency" }, { "w_project_show_length", "Length and tracks" }, { "w_project_show_progress", "Progress bar" } } },
   { id = "w_musical", name = "Musical position", width = 260, x = 0.66,
     show = { { "w_musical_show_tempo", "Tempo and signature" }, { "w_musical_show_lights", "Beat lights" }, { "w_musical_show_bars", "Bar count", "Bar 12 of 64" } } },
   { id = "w_undo", name = "Undo", width = 300, x = 0.82,
     show = { { "w_undo_show_redo", "Redo line" }, { "w_undo_show_arrows", "Undo and redo buttons" } } },
   { id = "w_cpu", name = "CPU", width = 260, x = 0.82,
     show = { { "w_cpu_show_other", "Second value", "The realtime load when the main value is CPU, and the other way around" },
              { "w_cpu_show_xruns", "Xruns", "Counts audio dropouts while the widget is shown; a dot lights up for five seconds after each one" },
              { "w_cpu_show_progress", "Load bar" } } },
  }
  local BY_ID = {}
  for _, d in ipairs(DEFS) do BY_ID[d.id] = d end

  local function on(key) return settings[key] ~= false end
  local function clamp(v) return math.max(0, math.min(1, v)) end

  local function colours(id)
   return {
    bg = settings[id .. "_bg_color"] or 0x1E1E1EFF,
    txt = settings[id .. "_text_color"] or 0xDDDDDDFF,
    dim = settings[id .. "_dim_color"] or 0x999999FF,
    accent = settings[id .. "_accent_color"] or 0x4A8FE0FF,
    alert = settings[id .. "_alert_color"] or 0xE04848FF,
    btn = settings[id .. "_button_color"] or 0x2C2C2CFF,
   }
  end

  -- a value read at most every `secs` seconds (disk space, audio device)
  local function every(name, secs, now, fn)
   local p = W.poll[name]
   if not p or now - p.t >= secs or now < p.t then
    p = { t = now, v = table.pack(fn()) }
    W.poll[name] = p
   end
   return table.unpack(p.v, 1, p.v.n)
  end

  local function fmt_dur(t)
   t = math.max(0, math.floor(t))
   if t >= 3600 then return string.format("%d:%02d:%02d", t // 3600, t % 3600 // 60, t % 60) end
   return string.format("%d:%02d", t // 60, t % 60)
  end
  -- a countdown: tenths in the last ten seconds, otherwise rounded up
  local function fmt_left(t)
   t = math.max(0, t)
   if t < 10 then return string.format("%.1f", math.floor(t * 10) / 10) end
   return fmt_dur(math.ceil(t))
  end

  local function play_pos()
   if r.GetPlayState() & 1 == 1 then return r.GetPlayPosition(), true end
   return r.GetCursorPosition(), false
  end

  local function colour_of(native)
   if not native or native == 0 then return nil end
   local cr, cg, cb = r.ColorFromNative(native & 0xFFFFFF)
   -- dark colours are lifted so they stay visible on a dark card
   local lum = (0.299 * cr + 0.587 * cg + 0.114 * cb) / 255
   if lum < 0.38 then
    local t = (0.38 - lum) / 0.38 * 0.6
    cr, cg, cb = cr + (255 - cr) * t, cg + (255 - cg) * t, cb + (255 - cb) * t
   end
   return (math.floor(cr) << 24) | (math.floor(cg) << 16) | (math.floor(cb) << 8) | 0xFF
  end

  -- regions and markers for the countdown, read again only when the project changes
  local function refresh_markers()
   local key = tostring(r.EnumProjects(-1)) .. ":" .. r.GetProjectStateChangeCount(0)
   if key == W.cache_key then return end
   W.cache_key = key
   local regions, markers = {}, {}
   local i = 0
   while true do
    local ok, isrgn, pos, rgnend, name, num = r.EnumProjectMarkers3(0, i)
    if not ok or ok == 0 then break end
    local e = { pos = pos, finish = rgnend, name = name or "", num = num }
    if isrgn then regions[#regions + 1] = e else markers[#markers + 1] = e end
    i = i + 1
   end
   table.sort(regions, function(a, b) return a.pos < b.pos end)
   table.sort(markers, function(a, b) return a.pos < b.pos end)
   W.regions, W.markers = regions, markers
  end

  ---------------------------------------------------------------- drawing
  function TKWidgetsRebuildFont()
   for id, f in pairs(W.fonts) do
    pcall(r.ImGui_Detach, ctx, f)
    W.fonts[id] = nil
   end
  end
  local function font(id)
   local f = W.fonts[id]
   if not f then
    f = r.ImGui_CreateFont(settings[id .. "_font_name"] or settings.current_font or "Arial", GetFontFlags(settings[id .. "_font_style"]))
    r.ImGui_Attach(ctx, f)
    W.fonts[id] = f
   end
   return f
  end
  local function text_w(str, size)
   r.ImGui_PushFont(ctx, W.font, size)
   local w, h = r.ImGui_CalcTextSize(ctx, str)
   r.ImGui_PopFont(ctx)
   return w, h
  end
  local function text(dl, x, y, col, str, size)
   r.ImGui_PushFont(ctx, W.font, size)
   r.ImGui_DrawList_AddText(dl, x, y, col, str)
   r.ImGui_PopFont(ctx)
  end
  -- text cut off with an ellipsis when it does not fit in max_w
  local function fit(str, size, max_w)
   if max_w <= 0 or str == "" then return "" end
   if text_w(str, size) <= max_w then return str end
   local s = str
   while #s > 0 and text_w(s .. "…", size) > max_w do
    s = s:sub(1, -2)
    while #s > 0 and (s:byte(-1) & 0xC0) == 0x80 do s = s:sub(1, -2) end -- keep UTF-8 whole
   end
   return s .. "…"
  end
  local function lighter(c)
   local function up(v) return math.min(255, v + 22) end
   return (up(c >> 24 & 0xFF) << 24) | (up(c >> 16 & 0xFF) << 16) | (up(c >> 8 & 0xFF) << 8) | (c & 0xFF)
  end

  -- b = { id, label or icon ("undo"/"redo"), on, on_col, enabled, run, tip }
  local function button_w(b, size, h)
   if b.icon then return h end
   local tw = text_w(b.label, size)
   return math.max(h, math.floor(tw + size * 0.9))
  end
  local function draw_button(dl, b, x, y, w, h, c, size, allow)
   r.ImGui_SetCursorScreenPos(ctx, x, y)
   local clicked = r.ImGui_InvisibleButton(ctx, b.id, math.max(1, w), math.max(1, h))
   local hov = r.ImGui_IsItemHovered(ctx)
   local enabled = b.enabled ~= false
   local bg = b.on and (b.on_col or c.accent) or c.btn
   if hov and allow and enabled then bg = lighter(bg) end
   r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, bg, math.min(w, h) * 0.2)
   local fg = b.on and 0x141414FF or (enabled and c.txt or c.dim)
   if b.icon then
    local cx, cy, s = x + w / 2, y + h / 2, math.min(w, h) * 0.22
    if b.icon == "undo" then
     r.ImGui_DrawList_AddTriangleFilled(dl, cx + s * 0.6, cy - s, cx + s * 0.6, cy + s, cx - s * 0.7, cy, fg)
    else
     r.ImGui_DrawList_AddTriangleFilled(dl, cx - s * 0.6, cy - s, cx - s * 0.6, cy + s, cx + s * 0.7, cy, fg)
    end
   else
    local tw, th = text_w(b.label, size)
    text(dl, x + (w - tw) / 2, y + (h - th) / 2, fg, b.label, size)
   end
   if hov and allow and b.tip then r.ImGui_SetTooltip(ctx, b.tip) end
   if clicked and allow and enabled and b.run then b.run() end
  end

  -- beat lights: the current beat lit, the first beat in the accent colour
  local function draw_lights(dl, x, cy, d, step, lights, c)
   for k = 1, lights.n do
    local col = c.btn
    if k == lights.cur then col = k == 1 and c.accent or c.txt end
    r.ImGui_DrawList_AddCircleFilled(dl, x + (k - 0.5) * step, cy, d / 2, col)
   end
  end

  -- m = { tag, value, value_col, sub, right, strip, dot, progress, progress_col, lights, buttons }
  local function draw_card(d, m, c, main_w, main_h)
   local id = d.id
   local kx, ky = id .. "_x", id .. "_y"
   r.ImGui_SameLine(ctx)
   r.ImGui_SetCursorPosX(ctx, settings[kx .. "_px"] and ScalePosX(settings[kx .. "_px"], main_w, settings) or ((settings[kx] or d.x) * main_w))
   r.ImGui_SetCursorPosY(ctx, settings[ky .. "_px"] and ScalePosY(settings[ky .. "_px"], main_h, settings) or ((settings[ky] or 0.05) * main_h))

   local dl = r.ImGui_GetWindowDrawList(ctx)
   local size = settings[id .. "_font_size"] or 13
   local stage = (settings[id .. "_layout"] or 0) == 1
   local width = math.max(60, settings[id .. "_width"] or d.width)
   local rounding = settings[id .. "_rounding"] or 6
   local allow = not settings.edit_mode
   local strip = m.strip or c.accent
   local buttons = m.buttons or {}
   local _, line_h = text_w("Ag", size)
   local sx, sy = r.ImGui_GetCursorScreenPos(ctx)

   r.ImGui_BeginGroup(ctx)
   if not stage then
    -- Compact: [strip] TAG value (dot)   lights  sub-or-right [buttons]
    local pad = math.floor(size * 0.45)
    local h = math.floor(line_h + pad * 2)
    r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + width, sy + h, c.bg, rounding)
    local x, right = sx + pad, sx + width - pad
    local sq = line_h * 0.6
    r.ImGui_DrawList_AddRectFilled(dl, x, sy + (h - sq) / 2, x + sq, sy + (h + sq) / 2, strip, 2)
    x = x + sq + pad
    local bh = h - pad * 2 + 4
    local by = sy + (h - bh) / 2
    local drew = false
    for k = #buttons, 1, -1 do
     local b = buttons[k]
     local bw = button_w(b, size, bh)
     if right - bw < x + line_h * 2 then break end -- no room: the left-most buttons go first
     right = right - bw
     draw_button(dl, b, right, by, bw, bh, c, size, allow)
     right = right - 4
     drew = true
    end
    if drew then right = right - pad + 4 end
    local ty = sy + (h - line_h) / 2
    local rt = m.sub or m.right
    if rt and rt ~= "" then
     local shown = fit(rt, size, (right - x) * 0.45)
     if shown ~= "" then
      local rw = text_w(shown, size)
      text(dl, right - rw, ty, c.dim, shown, size)
      right = right - rw - pad * 2
     end
    end
    if m.lights then
     local ld = math.max(3, line_h * 0.42)
     local step = ld * 1.7
     local lw = m.lights.n * step
     if lw < (right - x) * 0.4 then
      draw_lights(dl, right - lw, sy + h / 2, ld, step, m.lights, c)
      right = right - lw - pad
     end
    end
    if m.tag and m.tag ~= "" then
     local shown = fit(m.tag, size, (right - x) * 0.4)
     if shown ~= "" then
      text(dl, x, ty, c.dim, shown, size)
      x = x + text_w(shown, size) + pad
     end
    end
    local dot_w = m.dot and math.floor(line_h * 0.6) or 0
    local shown = fit(m.value or "", size, right - x - dot_w)
    text(dl, x, ty, m.value_col or c.txt, shown, size)
    if m.dot and shown ~= "" then
     r.ImGui_DrawList_AddCircleFilled(dl, x + text_w(shown, size) + dot_w * 0.6, sy + h / 2, math.max(2, line_h * 0.15), m.dot)
    end
    if m.progress then
     local px1, px2 = sx + rounding * 0.5 + 2, sx + width - rounding * 0.5 - 2
     if px2 > px1 then
      r.ImGui_DrawList_AddRectFilled(dl, px1, sy + h - 2, px1 + (px2 - px1) * clamp(m.progress), sy + h, m.progress_col or strip)
     end
    end
    r.ImGui_SetCursorScreenPos(ctx, sx, sy)
    r.ImGui_Dummy(ctx, width, h)
   else
    -- Stage: colour strip; TAG and right text; the value large with the buttons
    -- beside it; a progress bar or beat lights; the sub line
    local big = settings[id .. "_value_size"] or 28
    local _, big_h = text_w("Ag", big)
    local pad = math.floor(size * 0.8)
    local strip_w = math.max(4, size * 0.45)
    local light_d = math.max(4, math.floor(size * 0.6))
    local bar_h = m.lights and light_d + 8 or (m.progress and 10 or 4)
    local has_sub = m.sub ~= nil and m.sub ~= ""
    local h = math.floor(pad + line_h + 2 + big_h + bar_h + (has_sub and line_h + 2 or 0) + pad)
    r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + width, sy + h, c.bg, rounding)
    r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + strip_w, sy + h, strip, rounding, r.ImGui_DrawFlags_RoundCornersLeft())
    local x = sx + strip_w + pad
    local right = sx + width - pad
    if #buttons > 0 then
     local bh = math.max(8, math.floor(math.min(big_h, line_h * 1.7)))
     local widths, total = {}, -4
     for k, b in ipairs(buttons) do widths[k] = button_w(b, size, bh); total = total + widths[k] + 4 end
     local bx = right - total
     if bx > x + line_h * 2 then
      local by = sy + pad + line_h + 2 + (big_h - bh) / 2
      for k, b in ipairs(buttons) do
       draw_button(dl, b, bx, by, widths[k], bh, c, size, allow)
       bx = bx + widths[k] + 4
      end
      right = right - total - pad
     end
    end
    local y = sy + pad
    local rw = 0
    if m.right and m.right ~= "" then
     local shown = fit(m.right, size, (right - x) * 0.5)
     rw = text_w(shown, size)
     text(dl, right - rw, y, c.dim, shown, size)
     rw = rw + pad
    end
    if m.tag and m.tag ~= "" then text(dl, x, y, c.dim, fit(m.tag, size, right - x - rw), size) end
    y = y + line_h + 2
    local dot_w = m.dot and math.floor(big_h * 0.45) or 0
    local shown = fit(m.value or "", big, right - x - dot_w)
    text(dl, x, y, m.value_col or c.txt, shown, big)
    if m.dot and shown ~= "" then
     r.ImGui_DrawList_AddCircleFilled(dl, x + text_w(shown, big) + dot_w * 0.6, y + big_h / 2, math.max(3, big_h * 0.1), m.dot)
    end
    y = y + big_h
    local full_right = sx + width - pad
    if m.lights then
     local step = math.min(light_d * 2, (full_right - x) / m.lights.n)
     draw_lights(dl, x, y + 4 + light_d / 2, math.min(light_d, step * 0.8), step, m.lights, c)
     y = y + bar_h
    elseif m.progress then
     y = y + 4
     r.ImGui_DrawList_AddRectFilled(dl, x, y, full_right, y + 4, 0xFFFFFF1A, 2)
     r.ImGui_DrawList_AddRectFilled(dl, x, y, x + (full_right - x) * clamp(m.progress), y + 4, m.progress_col or strip, 2)
     y = y + 6
    else
     y = y + bar_h
    end
    if has_sub then
     text(dl, x, y + 2, c.dim, fit(m.sub, size, full_right - x), size)
    end
    r.ImGui_SetCursorScreenPos(ctx, sx, sy)
    r.ImGui_Dummy(ctx, width, h)
   end
   r.ImGui_EndGroup(ctx)
   StoreElementRect(id)
  end

  ---------------------------------------------------------------- the widgets
  local MODELS = {}

  -- Recording: armed tracks, record time, disk time left, metronome
  local function track_channels(tr)
   local inp = math.floor(r.GetMediaTrackInfo_Value(tr, "I_RECINPUT"))
   if inp < 0 or inp & 4096 ~= 0 then return 0 end -- no input, or MIDI
   if inp & 2048 ~= 0 then return math.floor(r.GetMediaTrackInfo_Value(tr, "I_NCHAN")) end
   if inp & 1024 ~= 0 then return 2 end
   return 1
  end
  local function device_srate(now)
   return every("srate", 1, now, function()
    local _, s = r.GetAudioDeviceInfo("SRATE")
    local v = tonumber(s)
    return v and v > 0 and v or nil
   end)
  end
  function MODELS.w_record(c, now)
   local recording = r.GetPlayState() & 4 == 4
   if recording then W.rec_start = W.rec_start or now else W.rec_start = nil end
   local armed, ch = every("rec_armed", 0.25, now, function()
    local n, chans = 0, 0
    for i = 0, r.CountTracks(0) - 1 do
     local tr = r.GetTrack(0, i)
     if tr and r.GetMediaTrackInfo_Value(tr, "I_RECARM") == 1 then
      n = n + 1
      chans = chans + track_channels(tr)
     end
    end
    return n, chans
   end)
   local m = { buttons = {} }
   if recording then
    m.tag, m.value, m.value_col = "RECORDING", fmt_dur(now - W.rec_start), c.alert
    m.strip = (math.floor(now * 2) % 2 == 0) and c.alert or c.btn
   else
    m.tag = armed > 0 and "ARMED" or "RECORD"
    m.value = armed == 0 and "No tracks armed" or (armed == 1 and "1 track armed" or (armed .. " tracks armed"))
    m.value_col = armed == 0 and c.dim or c.txt
    m.strip = armed > 0 and c.alert or c.dim
   end
   local sub = {}
   if armed > 0 then sub[#sub + 1] = ch == 0 and "MIDI" or (ch .. " ch") end
   if on("w_record_show_disk") and ch > 0 then
    local mb = every("rec_disk", 2, now, function()
     return r.GetFreeDiskSpaceForRecordPath and r.GetFreeDiskSpaceForRecordPath(0, 0) or nil
    end)
    local sr = device_srate(now) or 48000
    local bps = ({ 2, 3, 4 })[(settings.w_record_bits or 1) + 1] or 3
    if mb and mb > 0 then
     local secs = mb * 1048576 / (ch * sr * bps)
     local s
     if secs >= 360000 then s = "100+ h"
     elseif secs >= 3600 then s = string.format("%d h %02d min", math.floor(secs / 3600), math.floor(secs % 3600 / 60))
     else s = string.format("%d min", math.floor(secs / 60)) end
     sub[#sub + 1] = "≈ " .. s .. " on disk"
    end
   end
   if #sub > 0 then m.sub = table.concat(sub, " · ") end
   if on("w_record_show_click") then
    m.buttons[1] = { id = "##w_record_click", label = "Click", on = r.GetToggleCommandState(40364) == 1,
     tip = "Metronome on/off", run = function() r.Main_OnCommand(40364, 0) end }
   end
   return m
  end

  -- Countdown: time left to the end of the selection, region, next marker or project
  local CD_TAGS = { "COUNTDOWN", "TIME SELECTION", "REGION", "NEXT MARKER", "PROJECT END" }
  local CD_NONE = { "Nothing to count", "No time selection", "Not in a region", "No marker ahead", "Empty project" }
  function MODELS.w_countdown(c, now)
   local pos, playing = play_pos()
   local mode = settings.w_countdown_mode or 0
   local function sel()
    local s, e = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
    if e > s and pos < e then return { tag = "TO END OF SELECTION", name = "Time selection", start = s, finish = e } end
   end
   local function rgn()
    refresh_markers()
    for _, e in ipairs(W.regions) do
     if pos >= e.pos and pos < e.finish then
      return { tag = "TO END OF REGION", name = e.name ~= "" and e.name or ("Region " .. e.num), start = e.pos, finish = e.finish }
     end
    end
   end
   local function mk()
    refresh_markers()
    local prev = 0
    for _, e in ipairs(W.markers) do
     if e.pos > pos + 0.0005 then
      return { tag = "TO NEXT MARKER", name = e.name ~= "" and e.name or ("Marker " .. e.num), start = math.min(prev, pos), finish = e.pos }
     end
     prev = e.pos
    end
   end
   local function proj()
    local len = r.GetProjectLength(0)
    if len > 0 and pos < len then return { tag = "TO END OF PROJECT", name = "End of project", start = 0, finish = len } end
   end
   local t
   if mode == 1 then t = sel() elseif mode == 2 then t = rgn() elseif mode == 3 then t = mk() elseif mode == 4 then t = proj()
   else t = sel() or rgn() or proj() end
   local m = { buttons = {} }
   if not t then
    m.tag, m.value = CD_TAGS[mode + 1] or CD_TAGS[1], CD_NONE[mode + 1] or CD_NONE[1]
    m.value_col, m.strip = c.dim, c.dim
    return m
   end
   local left = math.max(0, t.finish - pos)
   local hot = playing and left <= (settings.w_countdown_warn or 10)
   m.tag = t.tag
   m.value = "-" .. fmt_left(left)
   m.value_col = hot and c.alert or c.txt
   m.strip = hot and ((math.floor(now * 4) % 2 == 0) and c.alert or c.btn) or c.accent
   if on("w_countdown_show_name") then m.sub = t.name end
   if on("w_countdown_show_progress") then
    m.progress = clamp((pos - t.start) / math.max(0.001, t.finish - t.start))
    m.progress_col = hot and c.alert or c.accent
   end
   return m
  end

  -- Track: the selected (or last touched) track with M S R and a meter
  function MODELS.w_track(c, now)
   local sel, last = r.GetSelectedTrack(0, 0), r.GetLastTouchedTrack()
   local tr
   if (settings.w_track_source or 0) == 1 then tr = last or sel else tr = sel or last end
   if tr and r.ValidatePtr2 and not r.ValidatePtr2(0, tr, "MediaTrack*") then tr = nil end
   local m = { buttons = {} }
   if not tr then
    m.tag, m.value, m.value_col, m.strip = "TRACK", "No track selected", c.dim, c.dim
    return m
   end
   local num = math.floor(r.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER"))
   local master = num == -1
   local _, name = r.GetTrackName(tr)
   m.tag = master and "MASTER" or ("TRACK " .. num)
   m.value = master and "Master" or ((name and name ~= "") and name or ("Track " .. num))
   local own = settings.w_track_use_colour ~= false and colour_of(r.GetTrackColor(tr)) or nil
   m.strip = own or c.accent
   if on("w_track_show_info") then
    local vol = r.GetMediaTrackInfo_Value(tr, "D_VOL")
    local db = vol > 0 and 20 * math.log(vol, 10) or -math.huge
    local vs = db <= -150 and "-inf" or string.format("%.1f", db)
    if db > 0.05 then vs = "+" .. vs end
    m.sub = vs .. " dB · " .. math.floor(r.TrackFX_GetCount(tr)) .. " FX"
   end
   if on("w_track_show_meter") then
    local pk = math.max(r.Track_GetPeakInfo(tr, 0) or 0, r.Track_GetPeakInfo(tr, 1) or 0)
    local pdb = pk > 0 and 20 * math.log(pk, 10) or -150
    m.progress = clamp((pdb + 60) / 60)
    m.progress_col = pk >= 1 and c.alert or (own or c.accent)
   end
   if on("w_track_show_buttons") then
    local mute = r.GetMediaTrackInfo_Value(tr, "B_MUTE") == 1
    m.buttons[#m.buttons + 1] = { id = "##w_track_m", label = "M", on = mute, on_col = 0xD9823BFF, tip = "Mute",
     run = function() r.SetMediaTrackInfo_Value(tr, "B_MUTE", mute and 0 or 1) end }
    if not master then
     local solo = r.GetMediaTrackInfo_Value(tr, "I_SOLO") > 0
     local arm = r.GetMediaTrackInfo_Value(tr, "I_RECARM") == 1
     m.buttons[#m.buttons + 1] = { id = "##w_track_s", label = "S", on = solo, on_col = 0xE8C23AFF, tip = "Solo",
      run = function() r.SetMediaTrackInfo_Value(tr, "I_SOLO", solo and 0 or 2) end }
     m.buttons[#m.buttons + 1] = { id = "##w_track_r", label = "R", on = arm, on_col = c.alert, tip = "Record arm",
      run = function() r.SetMediaTrackInfo_Value(tr, "I_RECARM", arm and 0 or 1) end }
    end
   end
   return m
  end

  -- Project & audio: name, unsaved dot, device, latency, length, tracks
  function MODELS.w_project(c, now)
   local name = r.GetProjectName(0, "") or ""
   name = name:gsub("%.[Rr][Pp][Pp]$", "")
   local m = { buttons = {}, tag = "PROJECT", strip = c.accent }
   m.value = name ~= "" and name or "Unsaved project"
   if r.IsProjectDirty(0) > 0 then m.dot = c.alert end
   if on("w_project_show_device") then
    local running, bs, outlat = every("device", 1, now, function()
     local _, b = r.GetAudioDeviceInfo("BSIZE")
     local _, out = r.GetInputOutputLatency()
     return r.Audio_IsRunning() == 1, tonumber(b), out
    end)
    local sr = device_srate(now)
    if not running then
     m.sub, m.strip = "Audio device closed", c.alert
    else
     local parts = {}
     if sr then parts[#parts + 1] = string.format("%g kHz", sr / 1000) end
     if bs then parts[#parts + 1] = math.floor(bs) .. " smp" end
     if sr and outlat then parts[#parts + 1] = string.format("%.1f ms", outlat / sr * 1000) end
     m.sub = table.concat(parts, " · ")
    end
   end
   local len = r.GetProjectLength(0)
   if on("w_project_show_length") then
    local n = r.CountTracks(0)
    m.right = n .. (n == 1 and " track · " or " tracks · ") .. fmt_dur(len)
   end
   if on("w_project_show_progress") then
    m.progress = len > 0 and clamp(play_pos() / len) or 0
   end
   return m
  end

  -- Musical position: bar.beat.hundredths, tempo, signature, beat lights
  function MODELS.w_musical(c, now)
   local pos = play_pos()
   local _, _, cml = r.TimeMap2_timeToBeats(0, pos)
   local value, bar, beat = BarsBeats(pos)
   local m = { buttons = {}, tag = "POSITION", strip = c.accent }
   m.value = value
   if on("w_musical_show_tempo") then
    local num, den, tempo = r.TimeMap_GetTimeSigAtTime(0, pos)
    local ts = tempo % 1 == 0 and string.format("%d", math.floor(tempo)) or string.format("%.2f", tempo)
    m.sub = ts .. " BPM · " .. math.floor(num) .. "/" .. math.floor(den)
   end
   if on("w_musical_show_bars") then
    local _, last = BarsBeats(r.GetProjectLength(0))
    m.right = "Bar " .. bar .. " of " .. last
   end
   if on("w_musical_show_lights") then
    local n = math.max(1, math.min(16, math.floor((cml or 4) + 0.5)))
    m.lights = { n = n, cur = math.max(1, math.min(n, beat)) }
   end
   return m
  end

  -- Undo: the last action, the redo, and buttons for both
  function MODELS.w_undo(c, now)
   local last, redo = r.Undo_CanUndo2(0), r.Undo_CanRedo2(0)
   if last == "" then last = nil end
   if redo == "" then redo = nil end
   local m = { buttons = {}, tag = "UNDO", strip = c.accent }
   m.value, m.value_col = last or "Nothing to undo", last and c.txt or c.dim
   if on("w_undo_show_redo") then m.sub = redo and ("Redo: " .. redo) or "Nothing to redo" end
   if on("w_undo_show_arrows") then
    m.buttons[1] = { id = "##w_undo_undo", icon = "undo", enabled = last ~= nil, tip = last and ("Undo " .. last) or "Nothing to undo",
     run = function() r.Undo_DoUndo2(0) end }
    m.buttons[2] = { id = "##w_undo_redo", icon = "redo", enabled = redo ~= nil, tip = redo and ("Redo " .. redo) or "Nothing to redo",
     run = function() r.Undo_DoRedo2(0) end }
   end
   return m
  end

  -- CPU: the load of REAPER and of the audio thread, and xruns. Measured by the TK
  -- Native Helper extension (1.2.0 or newer); without it the widget reads REAPER's
  -- own Performance Meter window, which then has to be open (js_ReaScriptAPI).
  -- A source gives { cpu, cpu_text, rt, peak }, numbers in percent, or only wait.
  local function read_load()
   if r.TK_GetCpuLoad then
    local ok, cpu, rt, peak = r.TK_GetCpuLoad()
    if not ok then return { wait = true } end
    return { cpu = cpu, rt = rt, peak = peak }
   end
   if not r.JS_Window_Find or not r.JS_Window_FindChildByID then return nil end
   local win = r.JS_Window_Find("Performance Meter", true)
   local child = win and r.JS_Window_FindChildByID(win, 1174)
   local str = child and r.JS_Window_GetTitle(child) or ""
   -- REAPER can also show the load per core ("110%c", "1.1c"): shown as it is, without a bar
   local cpu_text = ("\n" .. str):match("\nCPU: ([%d%.]+%S*)")
   if not cpu_text then return nil end
   return { cpu = tonumber(cpu_text:match("^([%d%.]+)%%$")), cpu_text = cpu_text, rt = tonumber(str:match("RT CPU: ([%d%.]+)%%")) }
  end
  local function fmt_load(v)
   return string.format(v < 9.95 and "%.1f%%" or "%.0f%%", v)
  end
  -- xruns: REAPER gives the time of the last one, so each new time counts as one
  local function count_xruns(now)
   local audio, media = r.GetUnderrunTime()
   local x = W.xruns
   if not x then
    W.xruns = { audio = audio, media = media, n = 0 }
    return W.xruns
   end
   if (audio ~= x.audio and audio ~= 0) or (media ~= x.media and media ~= 0) then
    x.n, x.t = x.n + 1, now
   end
   x.audio, x.media = audio, media
   return x
  end
  function MODELS.w_cpu(c, now)
   local load = every("cpu_load", r.TK_GetCpuLoad and 0.25 or 0.5, now, read_load)
   local realtime = settings.w_cpu_main == 1
   local m = { buttons = {}, tag = realtime and "REALTIME" or "CPU", strip = c.accent }
   if not load then
    m.tag, m.value, m.value_col = "CPU", "No reading", c.dim
    local stage = settings.w_cpu_layout == 1 -- Compact has no room for the line next to the button
    if stage or not r.JS_Window_Find then m.sub = "Needs TK Native Helper 1.2" end
    if r.JS_Window_Find then
     if stage then m.sub = m.sub .. " or REAPER's Performance Meter" end
     m.buttons[1] = { id = "##w_cpu_open", label = "Open meter", tip = "Open REAPER's Performance Meter and read the load from it.\nWith TK Native Helper 1.2 or newer (ReaPack, TK Scripts) the meter can stay closed.",
      run = function()
       if r.GetToggleCommandState(40240) ~= 1 then r.Main_OnCommand(40240, 0) end
       W.poll.cpu_load = nil
      end }
    end
    return m
   end
   if on("w_cpu_show_xruns") and r.GetUnderrunTime then
    local x = count_xruns(now)
    m.right = x.n == 0 and "No xruns" or (x.n .. (x.n == 1 and " xrun" or " xruns"))
    if x.t and now - x.t < 5 then m.dot = c.alert end
   end
   if load.wait then
    m.value, m.value_col = "…", c.dim
    return m
   end
   local cpu_text = load.cpu_text or fmt_load(load.cpu)
   local rt_text = load.rt and fmt_load(load.rt)
   local v
   if realtime then m.value, v = rt_text or "Not shown in the meter", load.rt else m.value, v = cpu_text, load.cpu end
   if on("w_cpu_show_other") then
    if realtime then m.sub = "CPU " .. cpu_text elseif rt_text then m.sub = "Realtime " .. rt_text end
    -- the peak only in Stage: Compact has no room for it
    if load.peak and m.sub and settings.w_cpu_layout == 1 then m.sub = m.sub .. " · peak " .. fmt_load(load.peak) end
   end
   if v and v >= (settings.w_cpu_warn or 80) then m.value_col, m.strip = c.alert, c.alert end
   if v and on("w_cpu_show_progress") then m.progress = clamp(v / 100) end
   return m
  end

  function ShowTKWidget(id, main_window_width, main_window_height)
   local d = BY_ID[id]
   if not d or not settings["show_" .. id] then return end
   local c = colours(id)
   W.font = font(id)
   local m = MODELS[id](c, r.time_precise())
   draw_card(d, m, c, main_window_width, main_window_height)
  end

  ---------------------------------------------------------------- settings
  local EXTRA = {
   w_record = function(ctx)
    SettingsUI.row(ctx, "Disk time for", nil, { { "w_record_bits", 1 } })
    local picked = SettingsUI.segmented(ctx, "w_record_bits", { "16-bit", "24-bit", "32-bit" }, (settings.w_record_bits or 1) + 1)
    if picked then settings.w_record_bits = picked - 1 end
    SettingsUI.hint(ctx, "Pick the bit depth you record at (Project settings > Media) so the disk time is right.")
   end,
   w_countdown = function(ctx)
    local rv
    SettingsUI.row(ctx, "Count to", nil, { { "w_countdown_mode", 0 } })
    local mode = settings.w_countdown_mode or 0
    rv, mode = r.ImGui_Combo(ctx, "##w_countdown_mode", mode, "Auto\0End of time selection\0End of region\0Next marker\0End of project\0")
    if rv then settings.w_countdown_mode = mode end
    SettingsUI.hint(ctx, "Auto counts to the end of the time selection, else of the region you are in, else of the project.")
    SettingsUI.row(ctx, "Warn at", nil, { { "w_countdown_warn", 10 } })
    rv, settings.w_countdown_warn = r.ImGui_SliderInt(ctx, "##w_countdown_warn", settings.w_countdown_warn or 10, 0, 120, "%d s")
    SettingsUI.hint(ctx, "While playing, the last seconds show in the alert colour and the strip blinks.")
   end,
   w_track = function(ctx)
    SettingsUI.row(ctx, "Show", nil, { { "w_track_source", 0 } })
    local picked = SettingsUI.segmented(ctx, "w_track_source", { "Selected track", "Last touched" }, (settings.w_track_source or 0) + 1)
    if picked then settings.w_track_source = picked - 1 end
    SettingsUI.hint(ctx, "When there is none, the other one is shown.")
   end,
   w_cpu = function(ctx)
    SettingsUI.row(ctx, "Main value", nil, { { "w_cpu_main", 0 } })
    local picked = SettingsUI.segmented(ctx, "w_cpu_main", { "CPU", "Realtime" }, (settings.w_cpu_main or 0) + 1)
    if picked then settings.w_cpu_main = picked - 1 end
    SettingsUI.hint(ctx, "CPU is the processor use of REAPER, 100% is all cores. Realtime is how much of the time for each audio block is used: near 100% the sound starts to break up.")
    SettingsUI.row(ctx, "Warn at", nil, { { "w_cpu_warn", 80 } })
    local rv
    rv, settings.w_cpu_warn = r.ImGui_SliderInt(ctx, "##w_cpu_warn", settings.w_cpu_warn or 80, 10, 100, "%d%%")
    if r.TK_GetCpuLoad then
     SettingsUI.hint(ctx, "Measured by TK Native Helper.")
    else
     SettingsUI.hint(ctx, "Install or update TK Native Helper (1.2 or newer, ReaPack > TK Scripts > Extensions) and restart REAPER. Without it the widget can only read REAPER's Performance Meter while that is open, with js_ReaScriptAPI.")
    end
   end,
  }
  local ALERT_TIP = {
   w_record = "Alert: while recording and for armed tracks",
   w_countdown = "Alert: the last seconds while playing",
   w_track = "Alert: record arm and a clipping meter",
   w_project = "Alert: unsaved changes and a closed audio device",
   w_cpu = "Alert: a load above the warning level and a new xrun",
  }

  function ShowTKWidgetSettings(id, ctx, main_window_width, main_window_height)
   local d = BY_ID[id]
   if not d then return end
   SettingsShowSwitch("show_" .. id, settings["show_" .. id] or false)
   if not settings["show_" .. id] then return end
   local rv

   SettingsPositionCard(id .. "_x", id .. "_y", main_window_width, main_window_height)

   if SettingsUI.begin_card(ctx, "Layout", id .. "_layout_card") then
    SettingsUI.row(ctx, "Layout", nil, { { id .. "_layout", 0 } })
    local picked = SettingsUI.segmented(ctx, id .. "_layout", { "Compact", "Stage" }, (settings[id .. "_layout"] or 0) + 1)
    if picked then settings[id .. "_layout"] = picked - 1 end
    SettingsUI.hint(ctx, "Compact is one line that fits next to the transport buttons. Stage shows the main value large.")
    SettingsUI.row(ctx, "Width", nil, { { id .. "_width", d.width } })
    rv, settings[id .. "_width"] = r.ImGui_SliderInt(ctx, "##" .. id .. "_width", settings[id .. "_width"] or d.width, 120, 1600, "%d px")
    if (settings[id .. "_layout"] or 0) == 1 then
     SettingsUI.row(ctx, "Value size", nil, { { id .. "_value_size", 28 } })
     rv, settings[id .. "_value_size"] = r.ImGui_SliderInt(ctx, "##" .. id .. "_value_size", settings[id .. "_value_size"] or 28, 14, 120, "%d px")
    end
    SettingsUI.row(ctx, "Rounding", nil, { { id .. "_rounding", 6 } })
    rv, settings[id .. "_rounding"] = r.ImGui_SliderInt(ctx, "##" .. id .. "_rounding", settings[id .. "_rounding"] or 6, 0, 20, "%d px")
    SettingsUI.end_card(ctx)
   end

   if SettingsUI.begin_card(ctx, "Show", id .. "_show") then
    if EXTRA[id] then EXTRA[id](ctx) end
    for _, s in ipairs(d.show) do SettingsCheckRow(s[2], s[1], settings[s[1]] ~= false, s[3], true) end
    SettingsUI.end_card(ctx)
   end

   SettingsFontCard(id, { default_size = 13 })

   if SettingsUI.begin_card(ctx, "Colours", id .. "_colours") then
    if id == "w_track" then
     SettingsCheckRow("Track colour", "w_track_use_colour", settings.w_track_use_colour ~= false, "Use the track's own colour for the strip and the meter", true)
    end
    SettingsColorRow("Background", { { id .. "_bg_color", 0x1E1E1EFF } })
    SettingsColorRow("Text", { { id .. "_text_color", 0xDDDDDDFF, "Main" }, { id .. "_dim_color", 0x999999FF, "Dim" } })
    SettingsColorRow("Accent", { { id .. "_accent_color", 0x4A8FE0FF, "Accent" }, { id .. "_alert_color", 0xE04848FF, "Alert" } }, ALERT_TIP[id])
    SettingsColorRow("Buttons", { { id .. "_button_color", 0x2C2C2CFF } })
    SettingsUI.end_card(ctx)
   end
  end
 end
 widgets_setup()
end

-- Marker & region bar (added in 2.3.0): the region the play position (or the
-- edit cursor when stopped) is in, its marker, time left, progress and the next
-- region, with arrows and a list to jump. Two layouts: Compact (one line) and
-- Stage (big name for live use). "At end of region" queues a region jump with
-- REAPER's GoToRegion, so a song is never cut off halfway.
-- Everything sits in this do-block: the main chunk is close to Lua's local limit.
do
 local RB = { font = nil, cache_key = nil, regions = {}, markers = {}, queued = nil }

 local function colour_of(native)
  if not native or native == 0 then return nil end
  local cr, cg, cb = r.ColorFromNative(native & 0xFFFFFF)
  -- dark region colours are lifted so the name stays readable on a dark bar
  local lum = (0.299 * cr + 0.587 * cg + 0.114 * cb) / 255
  if lum < 0.38 then
   local t = (0.38 - lum) / 0.38 * 0.6
   cr, cg, cb = cr + (255 - cr) * t, cg + (255 - cg) * t, cb + (255 - cb) * t
  end
  return (math.floor(cr) << 24) | (math.floor(cg) << 16) | (math.floor(cb) << 8) | 0xFF
 end

 -- the project's regions and markers, sorted by position; read again only
 -- when the project changes
 local function refresh()
  local proj = r.EnumProjects(-1)
  local key = tostring(proj) .. ":" .. r.GetProjectStateChangeCount(0)
  if key == RB.cache_key then return end
  RB.cache_key = key
  local regions, markers = {}, {}
  local i = 0
  while true do
   local ok, isrgn, pos, rgnend, name, num, colour = r.EnumProjectMarkers3(0, i)
   if not ok or ok == 0 then break end
   local e = { ei = i, pos = pos, finish = rgnend, name = name or "", num = num, colour = colour_of(colour) }
   if isrgn then regions[#regions + 1] = e else markers[#markers + 1] = e end
   i = i + 1
  end
  table.sort(regions, function(a, b) return a.pos < b.pos end)
  table.sort(markers, function(a, b) return a.pos < b.pos end)
  for k, e in ipairs(regions) do e.order = k end
  for k, e in ipairs(markers) do e.order = k end
  RB.regions, RB.markers = regions, markers
 end

 local function play_pos()
  if r.GetPlayState() & 1 == 1 then return r.GetPlayPosition(), true end
  return r.GetCursorPosition(), false
 end

 local function current(pos)
  local cur_rgn, cur_mk, next_rgn
  for _, e in ipairs(RB.regions) do
   if pos >= e.pos and pos < e.finish then cur_rgn = e end
   if not next_rgn and e.pos > pos + 0.0005 then next_rgn = e end
  end
  for _, e in ipairs(RB.markers) do
   if e.pos <= pos + 0.0005 then cur_mk = e else break end
  end
  return cur_rgn, cur_mk, next_rgn
 end

 local function fmt_left(sec)
  sec = math.max(0, sec)
  local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), math.floor(sec % 60)
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
  return string.format("%d:%02d", m, s)
 end

 -- jump to a region or marker; a region waits for the end of the current one
 -- when "At end of region" is chosen and REAPER is playing
 local function jump(e, is_region)
  local playing = r.GetPlayState() & 1 == 1
  if is_region and playing and (settings.region_bar_jump or 0) == 1 then
   r.GoToRegion(0, e.order, true)
   RB.queued = e
  else
   r.SetEditCurPos(e.pos, true, true)
   RB.queued = nil
  end
 end

 local function step(dir, pos, playing)
  local nav = settings.region_bar_nav or 0
  local targets = {}
  if nav ~= 1 then for _, e in ipairs(RB.regions) do targets[#targets + 1] = { e = e, rgn = true } end end
  if nav ~= 0 then for _, e in ipairs(RB.markers) do targets[#targets + 1] = { e = e, rgn = false } end end
  table.sort(targets, function(a, b) return a.e.pos < b.e.pos end)
  local pick
  if dir > 0 then
   for _, t in ipairs(targets) do
    if t.e.pos > pos + 0.001 then pick = t; break end
   end
  else
   -- while playing, a click shortly after a start goes to the one before
   local margin = playing and 1.0 or 0.001
   for _, t in ipairs(targets) do
    if t.e.pos < pos - margin then pick = t end
   end
  end
  if pick then jump(pick.e, pick.rgn) end
 end

 function RegionBarRebuildFont()
  if RB.font then pcall(r.ImGui_Detach, ctx, RB.font) end
  RB.font = nil
 end
 local function font()
  if not RB.font then
   RB.font = r.ImGui_CreateFont(settings.region_bar_font_name or settings.current_font or "Arial", GetFontFlags(settings.region_bar_font_style))
   r.ImGui_Attach(ctx, RB.font)
  end
  return RB.font
 end

 local function text_w(str, size)
  r.ImGui_PushFont(ctx, font(), size)
  local w, h = r.ImGui_CalcTextSize(ctx, str)
  r.ImGui_PopFont(ctx)
  return w, h
 end
 local function text(dl, x, y, col, str, size)
  r.ImGui_PushFont(ctx, font(), size)
  r.ImGui_DrawList_AddText(dl, x, y, col, str)
  r.ImGui_PopFont(ctx)
 end
 -- text cut off with an ellipsis when it does not fit in max_w
 local function fit(str, size, max_w)
  if max_w <= 0 then return "" end
  if text_w(str, size) <= max_w then return str end
  local s = str
  while #s > 0 and text_w(s .. "…", size) > max_w do
   s = s:sub(1, -2)
   while #s > 0 and (s:byte(-1) & 0xC0) == 0x80 do s = s:sub(1, -2) end -- keep UTF-8 whole
  end
  return s .. "…"
 end

 -- a small square button drawn with the draw list; kind: "prev", "next", "list"
 local function icon_button(dl, id, x, y, w, h, kind, col_bg, col_fg, allow)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local clicked = r.ImGui_InvisibleButton(ctx, id, w, h)
  local hov = r.ImGui_IsItemHovered(ctx)
  local bg = col_bg
  if hov and allow then -- a little lighter under the mouse
   local function up(c) return math.min(255, c + 22) end
   bg = (up(bg >> 24 & 0xFF) << 24) | (up(bg >> 16 & 0xFF) << 16) | (up(bg >> 8 & 0xFF) << 8) | (bg & 0xFF)
  end
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, bg, math.min(w, h) * 0.2)
  local cx, cy, s = x + w / 2, y + h / 2, math.min(w, h) * 0.22
  if kind == "prev" then
   r.ImGui_DrawList_AddTriangleFilled(dl, cx + s * 0.6, cy - s, cx + s * 0.6, cy + s, cx - s * 0.7, cy, col_fg)
  elseif kind == "next" then
   r.ImGui_DrawList_AddTriangleFilled(dl, cx - s * 0.6, cy - s, cx - s * 0.6, cy + s, cx + s * 0.7, cy, col_fg)
  else
   local t = math.max(1, s * 0.28)
   for k = -1, 1 do
    r.ImGui_DrawList_AddRectFilled(dl, cx - s, cy + k * s * 0.75 - t / 2, cx + s, cy + k * s * 0.75 + t / 2, col_fg)
   end
  end
  return clicked and allow, hov
 end

 local function open_list() r.ImGui_OpenPopup(ctx, "##region_bar_list") end

 local function draw_list_popup(pos)
  if not r.ImGui_BeginPopup(ctx, "##region_bar_list") then return end
  local nav = settings.region_bar_nav or 0
  local rows = {}
  if nav ~= 1 then for _, e in ipairs(RB.regions) do rows[#rows + 1] = { e = e, rgn = true } end end
  if nav ~= 0 then for _, e in ipairs(RB.markers) do rows[#rows + 1] = { e = e, rgn = false } end end
  table.sort(rows, function(a, b) return a.e.pos < b.e.pos end)
  local cur_rgn, cur_mk = current(pos)
  if #rows == 0 then
   r.ImGui_TextDisabled(ctx, nav == 1 and "No markers in this project" or "No regions in this project")
  end
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local size = settings.region_bar_font_size or 13
  r.ImGui_PushFont(ctx, font(), size)
  local line_h = r.ImGui_GetTextLineHeight(ctx)
  local num_w = r.ImGui_CalcTextSize(ctx, "000")
  local time_w = r.ImGui_CalcTextSize(ctx, "00:00:00.000")
  local name_w = 180
  for _, row in ipairs(rows) do
   local nw = r.ImGui_CalcTextSize(ctx, row.e.name ~= "" and row.e.name or "(unnamed)")
   if nw > name_w then name_w = math.min(nw, 420) end
  end
  local max_rows = 18
  local child_h = math.min(#rows, max_rows) * (line_h + 4) + 4
  if #rows > 0 and r.ImGui_BeginChild(ctx, "##region_bar_rows", 14 + num_w + name_w + time_w * 2 + 50, child_h) then
   for k, row in ipairs(rows) do
    local e = row.e
    local is_cur = (row.rgn and e == cur_rgn) or (not row.rgn and e == cur_mk)
    local sx, sy = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_Selectable(ctx, "##rb_row" .. k, is_cur, 0, 0, line_h + 2) then
     jump(e, row.rgn)
     r.ImGui_CloseCurrentPopup(ctx)
    end
    local x = sx + 4
    local sw = line_h * 0.55
    local col = e.colour or (settings.region_bar_accent_color or 0x4A8FE0FF)
    if row.rgn then
     r.ImGui_DrawList_AddRectFilled(dl, x, sy + (line_h + 2 - sw) / 2, x + sw, sy + (line_h + 2 + sw) / 2, col, 2)
    else
     local cy = sy + (line_h + 2) / 2
     r.ImGui_DrawList_AddTriangleFilled(dl, x, cy - sw / 2, x + sw, cy - sw / 2, x + sw / 2, cy + sw / 2, col)
    end
    x = x + sw + 8
    local dim = settings.region_bar_dim_color or 0x999999FF
    local txt = settings.region_bar_text_color or 0xDDDDDDFF
    r.ImGui_DrawList_AddText(dl, x, sy + 1, dim, tostring(e.num))
    x = x + num_w + 8
    local label = e.name ~= "" and e.name or "(unnamed)"
    if RB.queued and RB.queued.num == e.num and RB.queued.pos == e.pos then label = label .. "  (queued)" end
    r.ImGui_DrawList_AddText(dl, x, sy + 1, txt, fit(label, size, name_w))
    x = x + name_w + 12
    r.ImGui_DrawList_AddText(dl, x, sy + 1, dim, r.format_timestr_pos(e.pos, "", -1))
    if row.rgn then
     x = x + time_w + 8
     r.ImGui_DrawList_AddText(dl, x, sy + 1, dim, fmt_left(e.finish - e.pos))
    end
   end
   r.ImGui_EndChild(ctx)
  end
  r.ImGui_PopFont(ctx)
  r.ImGui_EndPopup(ctx)
 end

 function ShowRegionBar(main_window_width, main_window_height)
  if not settings.show_region_bar then return end
  refresh()
  local pos, playing = play_pos()
  if RB.queued then
   -- the queued jump happened, playback stopped, or the region is gone
   if not playing or (pos >= RB.queued.pos and pos < RB.queued.finish) then RB.queued = nil end
  end
  local cur_rgn, cur_mk, next_rgn = current(pos)
  if RB.queued then next_rgn = RB.queued end
  local allow = not settings.edit_mode

  r.ImGui_SameLine(ctx)
  r.ImGui_SetCursorPosX(ctx, settings.region_bar_x_px and ScalePosX(settings.region_bar_x_px, main_window_width, settings) or ((settings.region_bar_x or 0.05) * main_window_width))
  r.ImGui_SetCursorPosY(ctx, settings.region_bar_y_px and ScalePosY(settings.region_bar_y_px, main_window_height, settings) or ((settings.region_bar_y or 0.60) * main_window_height))

  local dl = r.ImGui_GetWindowDrawList(ctx)
  local size = settings.region_bar_font_size or 13
  local stage = (settings.region_bar_layout or 0) == 1
  local width = settings.region_bar_width or 380
  local bg = settings.region_bar_bg_color or 0x1E1E1EFF
  local txt = settings.region_bar_text_color or 0xDDDDDDFF
  local dim = settings.region_bar_dim_color or 0x999999FF
  local btn = settings.region_bar_button_color or 0x2C2C2CFF
  local accent = settings.region_bar_accent_color or 0x4A8FE0FF
  local rgn_col = (settings.region_bar_use_region_colour ~= false and cur_rgn and cur_rgn.colour) or accent
  local rounding = settings.region_bar_rounding or 6
  local show = function(key) return settings[key] ~= false end
  local _, line_h = text_w("Ag", size)
  local n_regions = #RB.regions

  local name = cur_rgn and (cur_rgn.name ~= "" and cur_rgn.name or ("Region " .. cur_rgn.num))
   or (n_regions == 0 and "No regions" or "No region")
  local left = cur_rgn and fmt_left(cur_rgn.finish - pos) or ""
  local prog = cur_rgn and math.max(0, math.min(1, (pos - cur_rgn.pos) / math.max(0.001, cur_rgn.finish - cur_rgn.pos))) or 0
  local number = cur_rgn and (cur_rgn.order .. "/" .. n_regions) or ("–/" .. n_regions)
  local marker = cur_mk and (cur_mk.name ~= "" and cur_mk.name or ("Marker " .. cur_mk.num)) or ""

  local sx, sy = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_BeginGroup(ctx)
  if not stage then
   -- Compact: [<] [colour] 3/7 Name  > marker   0:42 left [>] [list]
   local pad = math.floor(size * 0.45)
   local h = math.floor(line_h + pad * 2)
   r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + width, sy + h, bg, rounding)
   local x, right = sx + pad, sx + width - pad
   local bw = h - pad * 2 + 4
   local by = sy + (h - bw) / 2
   if show("region_bar_show_arrows") then
    if icon_button(dl, "##rb_prev", x, by, bw, bw, "prev", btn, txt, allow) then step(-1, pos, playing) end
    x = x + bw + pad
   end
   if show("region_bar_show_list_button") then
    right = right - bw
    if icon_button(dl, "##rb_list", right, by, bw, bw, "list", btn, txt, allow) then open_list() end
    right = right - 4
   end
   if show("region_bar_show_arrows") then
    right = right - bw
    if icon_button(dl, "##rb_next", right, by, bw, bw, "next", btn, txt, allow) then step(1, pos, playing) end
    right = right - pad
   end
   local ty = sy + (h - line_h) / 2
   local sq = line_h * 0.6
   r.ImGui_DrawList_AddRectFilled(dl, x, sy + (h - sq) / 2, x + sq, sy + (h + sq) / 2, rgn_col, 2)
   x = x + sq + pad
   if show("region_bar_show_time_left") and left ~= "" then
    local lw = text_w(left, size)
    text(dl, right - lw, ty, dim, left, size)
    right = right - lw - pad * 2
   end
   local name_x = x
   if show("region_bar_show_number") then
    text(dl, x, ty, dim, number, size)
    x = x + text_w(number, size) + pad
   end
   local mk_w = (show("region_bar_show_marker") and marker ~= "") and math.min(text_w("› " .. marker, size), (right - x) * 0.4) or 0
   local shown = fit(name, size, right - x - mk_w - pad)
   text(dl, x, ty, txt, shown, size)
   local name_end = x + text_w(shown, size)
   if mk_w > 0 then
    text(dl, name_end + pad, ty, dim, fit("› " .. marker, size, right - name_end - pad), size)
   end
   -- the name opens the list as well
   r.ImGui_SetCursorScreenPos(ctx, name_x, sy)
   if r.ImGui_InvisibleButton(ctx, "##rb_name", math.max(1, right - name_x), h) and allow then open_list() end
   if show("region_bar_show_progress") and cur_rgn then
    local px1, px2 = sx + rounding * 0.5 + 2, sx + width - rounding * 0.5 - 2
    r.ImGui_DrawList_AddRectFilled(dl, px1, sy + h - 2, px1 + (px2 - px1) * prog, sy + h, rgn_col)
   end
   r.ImGui_SetCursorScreenPos(ctx, sx, sy)
   r.ImGui_Dummy(ctx, width, h)
  else
   -- Stage: colour strip, "Region 3 of 7", big name and time left, progress,
   -- marker and next region; arrows on the right
   local big = settings.region_bar_name_size or 32
   local _, big_h = text_w("Ag", big)
   local pad = math.floor(size * 0.8)
   local small_h = line_h
   local has_bottom = show("region_bar_show_marker") or show("region_bar_show_next")
   local h = math.floor(pad + small_h + 2 + big_h + (show("region_bar_show_progress") and 10 or 4) + (has_bottom and small_h + 4 or 0) + pad)
   r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + width, sy + h, bg, rounding)
   r.ImGui_DrawList_AddRectFilled(dl, sx, sy, sx + math.max(4, size * 0.45), sy + h, rgn_col, rounding, r.ImGui_DrawFlags_RoundCornersLeft())
   local x = sx + math.max(4, size * 0.45) + pad
   local right = sx + width - pad
   if show("region_bar_show_arrows") then
    local bw = math.max(8, math.floor(math.min((h - pad * 2 - 6) / 2, big_h)))
    local bx = right - bw
    local by = sy + h / 2 - bw - 3
    if icon_button(dl, "##rb_prev", bx, by, bw, bw, "prev", btn, txt, allow) then step(-1, pos, playing) end
    if icon_button(dl, "##rb_next", bx, by + bw + 6, bw, bw, "next", btn, txt, allow) then step(1, pos, playing) end
    right = bx - pad
   end
   local y = sy + pad
   if show("region_bar_show_number") then
    text(dl, x, y, dim, cur_rgn and ("Region " .. cur_rgn.order .. " of " .. n_regions) or (n_regions .. " regions"), size)
   end
   if RB.queued then
    local q = "Queued: " .. (RB.queued.name ~= "" and RB.queued.name or ("Region " .. RB.queued.num))
    q = fit(q, size, (right - x) * 0.6)
    text(dl, right - text_w(q, size), y, 0xE8C23AFF, q, size)
   end
   y = y + small_h + 2
   local time_w = 0
   if show("region_bar_show_time_left") and left ~= "" then
    local tsize = math.floor(big * 0.8)
    local tw, th = text_w(left, tsize)
    text(dl, right - tw, y + (big_h - th), txt, left, tsize)
    time_w = tw + pad
   end
   local shown = fit(name, big, right - x - time_w)
   text(dl, x, y, cur_rgn and rgn_col or dim, shown, big)
   r.ImGui_SetCursorScreenPos(ctx, x, y)
   if r.ImGui_InvisibleButton(ctx, "##rb_name", math.max(1, text_w(shown, big)), big_h) and allow then open_list() end
   y = y + big_h
   if show("region_bar_show_progress") then
    y = y + 4
    r.ImGui_DrawList_AddRectFilled(dl, x, y, right, y + 4, 0xFFFFFF1A, 2)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + (right - x) * prog, y + 4, rgn_col, 2)
    y = y + 6
   else
    y = y + 4
   end
   if has_bottom then
    y = y + 2
    local nx_text = ""
    if show("region_bar_show_next") then
     nx_text = next_rgn and ((RB.queued and "Then: " or "Next: ") .. (next_rgn.name ~= "" and next_rgn.name or ("Region " .. next_rgn.num))) or "End of project"
     nx_text = fit(nx_text, size, (right - x) * 0.5)
     text(dl, right - text_w(nx_text, size), y, dim, nx_text, size)
    end
    if show("region_bar_show_marker") and marker ~= "" then
     text(dl, x, y, dim, fit("Marker: " .. marker, size, right - x - text_w(nx_text, size) - pad), size)
    end
   end
   r.ImGui_SetCursorScreenPos(ctx, sx, sy)
   r.ImGui_Dummy(ctx, width, h)
  end
  r.ImGui_EndGroup(ctx)
  StoreElementRect("region_bar")
  draw_list_popup(pos)
 end

 function ShowRegionBarSettings(ctx, main_window_width, main_window_height)
  SettingsShowSwitch("show_region_bar", settings.show_region_bar or false)
  if not settings.show_region_bar then return end
  local rv

  SettingsPositionCard("region_bar_x", "region_bar_y", main_window_width, main_window_height)

  if SettingsUI.begin_card(ctx, "Layout", "region_bar_layout_card") then
   SettingsUI.row(ctx, "Layout", nil, { { "region_bar_layout", 0 } })
   local picked = SettingsUI.segmented(ctx, "region_bar_layout", { "Compact", "Stage" }, (settings.region_bar_layout or 0) + 1)
   if picked then settings.region_bar_layout = picked - 1 end
   SettingsUI.hint(ctx, "Compact is one line that fits next to the transport buttons. Stage shows the region's name large, for live use.")
   SettingsUI.row(ctx, "Width", nil, { { "region_bar_width", 380 } })
   rv, settings.region_bar_width = r.ImGui_SliderInt(ctx, "##region_bar_width", settings.region_bar_width or 380, 160, 1600, "%d px")
   if (settings.region_bar_layout or 0) == 1 then
    SettingsUI.row(ctx, "Name size", nil, { { "region_bar_name_size", 32 } })
    rv, settings.region_bar_name_size = r.ImGui_SliderInt(ctx, "##region_bar_name_size", settings.region_bar_name_size or 32, 14, 120, "%d px")
   end
   SettingsUI.row(ctx, "Rounding", nil, { { "region_bar_rounding", 6 } })
   rv, settings.region_bar_rounding = r.ImGui_SliderInt(ctx, "##region_bar_rounding", settings.region_bar_rounding or 6, 0, 20, "%d px")
   SettingsUI.end_card(ctx)
  end

  if SettingsUI.begin_card(ctx, "Show", "region_bar_show") then
   SettingsCheckRow("Region number", "region_bar_show_number", settings.region_bar_show_number ~= false, nil, true)
   SettingsCheckRow("Last marker", "region_bar_show_marker", settings.region_bar_show_marker ~= false, nil, true)
   SettingsCheckRow("Time left", "region_bar_show_time_left", settings.region_bar_show_time_left ~= false, nil, true)
   SettingsCheckRow("Progress bar", "region_bar_show_progress", settings.region_bar_show_progress ~= false, nil, true)
   SettingsCheckRow("Next region", "region_bar_show_next", settings.region_bar_show_next ~= false, "Stage layout", true)
   SettingsCheckRow("Arrows", "region_bar_show_arrows", settings.region_bar_show_arrows ~= false, nil, true)
   SettingsCheckRow("List button", "region_bar_show_list_button", settings.region_bar_show_list_button ~= false, "Compact layout. A click on the name opens the list too", true)
   SettingsUI.end_card(ctx)
  end

  if SettingsUI.begin_card(ctx, "Jumping", "region_bar_jumping") then
   SettingsUI.row(ctx, "Arrows go to", nil, { { "region_bar_nav", 0 } })
   local picked = SettingsUI.segmented(ctx, "region_bar_nav", { "Regions", "Markers", "Both" }, (settings.region_bar_nav or 0) + 1)
   if picked then settings.region_bar_nav = picked - 1 end
   SettingsUI.hint(ctx, "The list shows the same: regions, markers or both.")
   SettingsUI.row(ctx, "Jump to a region", nil, { { "region_bar_jump", 0 } })
   picked = SettingsUI.segmented(ctx, "region_bar_jump", { "Immediately", "At end of region" }, (settings.region_bar_jump or 0) + 1)
   if picked then settings.region_bar_jump = picked - 1 end
   SettingsUI.hint(ctx, "At end of region: while playing, a jump to another region waits until the current region has finished, so a song is never cut off halfway. Markers and jumps while stopped always go straight away.")
   SettingsUI.end_card(ctx)
  end

  SettingsFontCard("region_bar", { default_size = 13 })

  if SettingsUI.begin_card(ctx, "Colours", "region_bar_colours") then
   SettingsCheckRow("Region colours", "region_bar_use_region_colour", settings.region_bar_use_region_colour ~= false, "Use each region's own colour for its strip, name and progress bar", true)
   SettingsColorRow("Background", { { "region_bar_bg_color", 0x1E1E1EFF } })
   SettingsColorRow("Text", { { "region_bar_text_color", 0xDDDDDDFF, "Main" }, { "region_bar_dim_color", 0x999999FF, "Dim" } })
   SettingsColorRow("Accent", { { "region_bar_accent_color", 0x4A8FE0FF } }, "For regions without a colour of their own")
   SettingsColorRow("Buttons", { { "region_bar_button_color", 0x2C2C2CFF } })
   SettingsUI.end_card(ctx)
  end
 end
end

local function ShowLocalTime(main_window_width, main_window_height)
 if not settings.show_local_time then return end
 local t = os.time()
 local display_text
 if show_session_time then
 local elapsed = t - session_start_time
 display_text = format_session_time(elapsed)
 else
 if t ~= last_local_time_sec then
  local format_str = settings.time_display_hide_seconds and "%H:%M" or "%H:%M:%S"
  cached_local_time = os.date(format_str, t)
  last_local_time_sec = t
 end
 display_text = cached_local_time
 end
 
 if settings.time_alarm_enabled and not settings.time_alarm_triggered then
 if settings.time_alarm_type == "time" then
 local current_hour = tonumber(os.date("%H", t))
 local current_minute = tonumber(os.date("%M", t))
 if current_hour == settings.time_alarm_hour and current_minute == settings.time_alarm_minute then
 settings.time_alarm_triggered = true
 settings.time_alarm_start_time = t
 ShowAlarmPopup()
 end
 elseif settings.time_alarm_type == "duration" then
 if settings.time_alarm_start_time == 0 then
 settings.time_alarm_start_time = t
 end
 local elapsed_minutes = math.floor((t - settings.time_alarm_start_time) / 60)
 if elapsed_minutes >= settings.time_alarm_duration_minutes then
 settings.time_alarm_triggered = true
 ShowAlarmPopup()
 end
 end
 end
 
 local text_color = settings.local_time_color or 0xFFFFFFFF
 
 if settings.time_alarm_enabled and not settings.time_alarm_triggered then
     text_color = settings.time_alarm_set_color or 0xFFFF00FF
 end
 
 if settings.time_alarm_triggered and settings.time_alarm_enabled then
     local flash_interval = 1000 
     local current_ms = math.floor(t * 1000) % (flash_interval * 2)
     if current_ms < flash_interval then
         text_color = settings.time_alarm_flash_color or 0xFF0000FF
     end
 end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, settings.local_time_x_px and ScalePosX(settings.local_time_x_px, main_window_width, settings) or ((settings.local_time_x or 0.5) * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.local_time_y_px and ScalePosY(settings.local_time_y_px, main_window_height, settings) or ((settings.local_time_y or 0.02) * main_window_height))
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), settings.local_time_bg_color or 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), settings.local_time_bg_color or 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), settings.local_time_bg_color or 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text_color)
 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.local_time_rounding or 0)
 
 if font_localtime then r.ImGui_PushFont(ctx, font_localtime, settings.local_time_font_size or settings.font_size) end
 
 if r.ImGui_Button(ctx, display_text) then
 if not settings.edit_mode then
 show_session_time = not show_session_time
 end
 end
 
 if font_localtime then r.ImGui_PopFont(ctx) end
 
 StoreElementRect("localtime")
 
 r.ImGui_PopStyleVar(ctx, 2)
 r.ImGui_PopStyleColor(ctx, 4)
 
 if (not settings.edit_mode) and r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "TimeAlarmMenu")
 end
 
 if r.ImGui_BeginPopup(ctx, "TimeAlarmMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 local rv
 
 rv, settings.time_alarm_enabled = r.ImGui_MenuItem(ctx, "Enable Alarm", nil, settings.time_alarm_enabled)
 
 if settings.time_alarm_enabled then
 r.ImGui_Separator(ctx)
 
 if r.ImGui_MenuItem(ctx, "Specific Time", nil, settings.time_alarm_type == "time") then
 settings.time_alarm_type = "time"
 settings.time_alarm_triggered = false
 settings.time_alarm_start_time = 0
 end
 
 if r.ImGui_MenuItem(ctx, "Duration Timer", nil, settings.time_alarm_type == "duration") then
 settings.time_alarm_type = "duration" 
 settings.time_alarm_triggered = false
 settings.time_alarm_start_time = t
 end
 
 r.ImGui_Separator(ctx)
 
 if settings.time_alarm_triggered then
 if r.ImGui_MenuItem(ctx, "Stop Alarm") then
 settings.time_alarm_triggered = false
 settings.time_alarm_start_time = 0
 end
 else
 if r.ImGui_MenuItem(ctx, "Test Alarm") then
 settings.time_alarm_triggered = true
 settings.time_alarm_start_time = t
 ShowAlarmPopup()
 end
 end
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
 
 if r.ImGui_IsItemHovered(ctx) then
 local tooltip_text = show_session_time and "Click to show local clock" or "Click to show session elapsed time"
 if settings.time_alarm_enabled then
 if settings.time_alarm_type == "time" then
 tooltip_text = tooltip_text .. string.format("\nAlarm set for %02d:%02d", settings.time_alarm_hour, settings.time_alarm_minute)
 else
 tooltip_text = tooltip_text .. string.format("\nTimer: %d minutes", settings.time_alarm_duration_minutes)
 end
 end
 r.ImGui_SetTooltip(ctx, tooltip_text)
 end
end


local function average(matrix)
 if #matrix == 0 then return 0 end
 local sum = 0
 for i, cell in ipairs(matrix) do
 sum = sum + cell
 end
 return sum / #matrix
end

local function standardDeviation(t)
 if #t <= 1 then return 0 end
 local m = average(t)
 local sum = 0
 for k, v in pairs(t) do
 if type(v) == 'number' then
 sum = sum + ((v - m) * (v - m))
 end
 end
 return math.sqrt(sum / (#t - 1))
end

function TapTempo(main_window_width, main_window_height)
 if not settings.show_taptempo then return end
 
 r.ImGui_SetCursorPosX(ctx, settings.taptempo_x_px and ScalePosX(settings.taptempo_x_px, main_window_width, settings) or (settings.taptempo_x * main_window_width))
 r.ImGui_SetCursorPosY(ctx, settings.taptempo_y_px and ScalePosY(settings.taptempo_y_px, main_window_height, settings) or (settings.taptempo_y * main_window_height))
 r.ImGui_AlignTextToFramePadding(ctx)
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), GetButtonColorWithTransparency(settings.taptempo_button_color or settings.button_normal))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), GetButtonColorWithTransparency(settings.taptempo_button_color_hover or settings.button_hovered))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), GetButtonColorWithTransparency(settings.taptempo_button_color_active or settings.button_active))
 
 local taptempo_text_col = settings.taptempo_text_color or 0xFFFFFFFF
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), taptempo_text_col)
 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.taptempo_button_rounding or 0)
 
 if font_taptempo then r.ImGui_PushFont(ctx, font_taptempo, settings.taptempo_font_size or settings.font_size) end
 
 local tap_btn_text = settings.tap_button_text or "TAP"
 local tapped = r.ImGui_Button(ctx, tap_btn_text)
 local taptempo_hovered = r.ImGui_IsItemHovered(ctx)
 local taptempo_active = r.ImGui_IsItemActive(ctx)
 
 if font_taptempo then r.ImGui_PopFont(ctx) end
 
 if (taptempo_hovered or taptempo_active) then
  local overlay_text_col = taptempo_active and (settings.taptempo_text_color_active or taptempo_text_col) or (settings.taptempo_text_color_hover or taptempo_text_col)
  if overlay_text_col ~= taptempo_text_col then
   local dl = r.ImGui_GetWindowDrawList(ctx)
   local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
   local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
   if font_taptempo then r.ImGui_PushFont(ctx, font_taptempo, settings.taptempo_font_size or settings.font_size) end
   local text_w, text_h = r.ImGui_CalcTextSize(ctx, tap_btn_text)
   local text_x = min_x + ((max_x - min_x) - text_w) / 2
   local text_y = min_y + ((max_y - min_y) - text_h) / 2
   local bg_col = taptempo_active and (settings.taptempo_button_color_active or 0x555555FF) or (settings.taptempo_button_color_hover or 0x444444FF)
   r.ImGui_DrawList_AddRectFilled(dl, min_x, min_y, max_x, max_y, GetButtonColorWithTransparency(bg_col), settings.taptempo_button_rounding or 0)
   r.ImGui_DrawList_AddTextEx(dl, font_taptempo or r.ImGui_GetFont(ctx), settings.taptempo_font_size or settings.font_size, text_x, text_y, overlay_text_col, tap_btn_text)
   if font_taptempo then r.ImGui_PopFont(ctx) end
  end
 end
 
 if settings.taptempo_show_border then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local min_x, min_y = r.ImGui_GetItemRectMin(ctx)
 local max_x, max_y = r.ImGui_GetItemRectMax(ctx)
 local border_col = settings.taptempo_border_color or 0xFFFFFFFF
 local border_thickness = settings.taptempo_border_size or 1.0
 local rounding = settings.taptempo_button_rounding or 0
 r.ImGui_DrawList_AddRect(dl, min_x, min_y, max_x, max_y, border_col, rounding, nil, border_thickness)
 end
 
 r.ImGui_PopStyleVar(ctx, 2) 
 r.ImGui_PopStyleColor(ctx, 4) 
 
 StoreElementRect("taptempo")
 if tapped then
 local current_time = r.time_precise()
 if tap_tempo.last_time > 0 then
 local tap_interval = current_time - tap_tempo.last_time
 tap_tempo.z = tap_tempo.z + 1
 if tap_tempo.z > settings.tap_input_limit then tap_tempo.z = 1 end
 tap_tempo.times[tap_tempo.z] = 60 / tap_interval
 tap_tempo.average_current = average(tap_tempo.times)
 
 if settings.set_tempo_on_tap and tap_tempo.average_current > 0 then
 SetProjectTempoGlobal(tap_tempo.average_current)
 end
 end
 tap_tempo.last_time = current_time
 end
 
 if r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "TapTempoMenu")
 end
 
 r.ImGui_SameLine(ctx)
 r.ImGui_AlignTextToFramePadding(ctx)
 if #tap_tempo.times > 0 then
 local deviation = standardDeviation(tap_tempo.times)
 local precision = 0
 if tap_tempo.average_current > 0 then
 precision = (tap_tempo.average_current - deviation) / tap_tempo.average_current
 end
 
 if settings.show_accuracy_indicator then
 local accuracyColor = settings.low_accuracy_color
 if precision > 0.9 then
 accuracyColor = settings.high_accuracy_color
 elseif precision > 0.5 then
 accuracyColor = settings.medium_accuracy_color
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accuracyColor)
 
 r.ImGui_Text(ctx, string.format("%.1f%%", precision * 100))
 r.ImGui_PopStyleColor(ctx)
 r.ImGui_SameLine(ctx)
 r.ImGui_AlignTextToFramePadding(ctx)
 end
 r.ImGui_Text(ctx, string.format("BPM: %.1f", math.floor(tap_tempo.average_current * 10 + 0.5) / 10))
 else
 r.ImGui_Text(ctx, "Tap to start...")
 end

 if r.ImGui_IsItemClicked(ctx, 1) then
 r.ImGui_OpenPopup(ctx, "TapTempoMenu")
 end
 if r.ImGui_BeginPopup(ctx, "TapTempoMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, "Reset Taps") then
 tap_tempo.times = {}
 tap_tempo.average_times = {}
 tap_tempo.clicks = 0
 tap_tempo.z = 0
 tap_tempo.w = 0
 tap_tempo.last_time = 0
 end
 
 local rv
 rv, settings.set_tempo_on_tap = r.ImGui_MenuItem(ctx, "Set Project Tempo", nil, settings.set_tempo_on_tap)
 if #tap_tempo.times > 0 then
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Set Half Tempo") then
 SetProjectTempoGlobal(tap_tempo.average_current / 2)
 end
 if r.ImGui_MenuItem(ctx, "Set Double Tempo") then
 SetProjectTempoGlobal(tap_tempo.average_current * 2)
 end
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
end

local function CleanupFonts()
 if not ctx or not r.ImGui_ValidatePtr(ctx, 'ImGui_Context*') then
  return
 end
 
 if font then r.ImGui_Detach(ctx, font) end
 if font_transport then r.ImGui_Detach(ctx, font_transport) end
 if font_env then r.ImGui_Detach(ctx, font_env) end
 if font_master_volume then r.ImGui_Detach(ctx, font_master_volume) end
 if font_tempo then r.ImGui_Detach(ctx, font_tempo) end
 if font_timesig then r.ImGui_Detach(ctx, font_timesig) end
 if font_timesel then r.ImGui_Detach(ctx, font_timesel) end
 if font_cursorpos then r.ImGui_Detach(ctx, font_cursorpos) end
 if font_localtime then r.ImGui_Detach(ctx, font_localtime) end
 if settings_ui_font then r.ImGui_Detach(ctx, settings_ui_font) end
 if settings_ui_font_small then r.ImGui_Detach(ctx, settings_ui_font_small) end
 if font_popup then r.ImGui_Detach(ctx, font_popup) end
 if font_taptempo then r.ImGui_Detach(ctx, font_taptempo) end
 
 if font_cache then
 for key, font_handle in pairs(font_cache) do
 if r.ImGui_ValidatePtr(font_handle, 'ImGui_Font*') then
 r.ImGui_Detach(ctx, font_handle)
 end
 end
 font_cache = {}
 end
 
 collectgarbage("collect")
 collectgarbage("collect")
end

local function CleanupImages()
 if transport_custom_images then
 for key, img in pairs(transport_custom_images) do
 transport_custom_images[key] = nil
 end
 end
 
 if windowset_screenshots.textures then
 windowset_screenshots.textures = {}
 end
 
 collectgarbage("collect")
end

local function RenderEditModeOverlays(main_window_width, main_window_height)
 if not settings.edit_mode then return end
 
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local grid_px = settings.edit_grid_size_px or 16
 local snap = settings.edit_snap_to_grid
 local wx, wy = r.ImGui_GetWindowPos(ctx)
 local ww, wh = r.ImGui_GetWindowSize(ctx)
 
 local function mouse_in_rect(mx, my, x1, y1, x2, y2)
  return mx >= x1 and mx <= x2 and my >= y1 and my <= y2
 end
 
 local function overlay_rect(name, sx1, sy1, sx2, sy2, ondrag)
  if not sx1 then return end
  local fill = 0x44AAFF22
  local border = 0x44AAFFAA
  r.ImGui_DrawList_AddRectFilled(dl, sx1, sy1, sx2, sy2, fill)
  r.ImGui_DrawList_AddRect(dl, sx1, sy1, sx2, sy2, border)
  local mx, my = r.ImGui_GetMousePos(ctx)
  if r.ImGui_IsMouseClicked(ctx, 0) and mouse_in_rect(mx, my, sx1, sy1, sx2, sy2) then
   overlay_drag_active = name
   overlay_drag_last_x, overlay_drag_last_y = mx, my
   overlay_drag_moved = false
  end
  if overlay_drag_active == name and r.ImGui_IsMouseDown(ctx, 0) then
   local dx_px = mx - (overlay_drag_last_x or mx)
   local dy_px = my - (overlay_drag_last_y or my)
   if snap then
    local snap_mode = settings.edit_snap_mode or "step"
    if snap_mode == "step" then
     dx_px = math.floor((dx_px + grid_px/2) / grid_px) * grid_px
     dy_px = math.floor((dy_px + grid_px/2) / grid_px) * grid_px
    elseif snap_mode == "magnetic" then
     local elem_x = sx1 - wx
     local elem_y = sy1 - wy
     local new_elem_x = elem_x + dx_px
     local new_elem_y = elem_y + dy_px
     local snapped_x = math.floor((new_elem_x + grid_px/2) / grid_px) * grid_px
     local snapped_y = math.floor((new_elem_y + grid_px/2) / grid_px) * grid_px
     dx_px = snapped_x - elem_x
     dy_px = snapped_y - elem_y
    end
   end
   if dx_px ~= 0 or dy_px ~= 0 then
    ondrag(dx_px, dy_px, dx_px / ww, dy_px / wh)
    overlay_drag_last_x, overlay_drag_last_y = mx, my
    overlay_drag_moved = true
   end
  end
  if overlay_drag_active == name and r.ImGui_IsMouseReleased(ctx, 0) then
   overlay_drag_active = nil
   overlay_drag_last_x, overlay_drag_last_y = nil, nil
   if overlay_drag_moved then
    SaveSettings() 
    overlay_drag_moved = false
   end
  end
 end
 
 for _, e in ipairs(Layout.elems) do
  local show_element = true
  if e.showFlag then
   if e.name == "visual_metronome" then
    show_element = settings.show_visual_metronome
   else
    show_element = settings[e.showFlag]
   end
  end
  
  if show_element then
   local rct = element_rects[e.name]
   if rct then
    overlay_rect(e.name, rct.min_x, rct.min_y, rct.max_x, rct.max_y, function(dx_px, dy_px, dx_frac, dy_frac)
     if e.beforeDrag then e.beforeDrag() end
     
     local keyx_to_use = e.keyx
     local keyy_to_use = e.keyy
     if e.name == "transport" then
      local mode_suffix = ""
      if settings.transport_mode == 0 then mode_suffix = "_text"
      elseif settings.transport_mode == 1 then mode_suffix = "_graphic"
      elseif settings.transport_mode == 2 then mode_suffix = "_custom"
      end
      keyx_to_use = e.keyx .. mode_suffix
      keyy_to_use = e.keyy .. mode_suffix
     end
     
     Layout.move_pixel(dx_px, dy_px, dx_frac, dy_frac, keyx_to_use, keyy_to_use, ww, wh)
    end)
   end
  end
 end
end

local function RenderAlignmentGuides()
 if not (settings.edit_mode and settings.show_alignment_guides and settings.alignment_guide_count and settings.alignment_guide_count > 0) then
  return
 end
 
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local wx, wy = r.ImGui_GetWindowPos(ctx)
 local ww, wh = r.ImGui_GetWindowSize(ctx)
 local color = settings.alignment_guide_color or 0x00FFFF88
 local thickness = settings.alignment_guide_thickness or 1
 
 for i = 1, settings.alignment_guide_count do
  local key = "alignment_guide_" .. i .. "_y"
  local guide_y_frac = settings[key] or (i * 0.2)
  local guide_y = wy + (guide_y_frac * wh)
  
  r.ImGui_DrawList_AddLine(dl, wx, guide_y, wx + ww, guide_y, color, thickness)
  
  if settings.alignment_guide_show_labels ~= false then
   local label = string.format("G%d", i)
   local label_x = wx + 5
   local label_y = guide_y - 10
   r.ImGui_DrawList_AddText(dl, label_x, label_y, color, label)
  end
 end
end

-- A ReaImGui window with the focus keeps every shortcut that is not global, so after a click
-- on Play the space bar did nothing (Holzwurm). The window gives the keyboard back to where it
-- was as soon as nothing here needs it: no mouse button or modifier down, no text field in use,
-- no menu open, no Quick FX results to walk through, not in edit mode. A window that an action
-- opened has taken the focus by then, and ImGui no longer says it is ours: that one keeps it.
KeyboardReturn = { still = 0, tries = 0 }

-- Where the keyboard is while it is not here
function KeyboardReturn.look()
 KeyboardReturn.context = r.GetCursorContext() -- 0 tracks, 1 arrange, 2 envelope, -1 another window
 local hwnd = r.JS_Window_GetFocus and r.JS_Window_GetFocus()
 if hwnd then KeyboardReturn.hwnd = hwnd end
end

function KeyboardReturn.other_window()
 local hwnd = KeyboardReturn.hwnd
 if not (hwnd and r.JS_Window_IsWindow and r.JS_Window_SetFocus and r.JS_Window_IsWindow(hwnd)) then return nil end
 if r.JS_Window_IsVisible and not r.JS_Window_IsVisible(hwnd) then return nil end
 -- another script's window would swallow the shortcuts just the same
 if r.JS_Window_GetClassName(hwnd) == "reaper_imgui_context" then return nil end
 return hwnd
end

function KeyboardReturn.give()
 if KeyboardReturn.context == -1 then
  local hwnd = KeyboardReturn.other_window()
  if hwnd then -- the MIDI editor, an FX window
   local root = hwnd
   for _ = 1, 16 do
    local parent = r.JS_Window_GetParent(root)
    if not parent or not r.JS_Window_IsChild(parent, root) then break end -- an owner is not a parent
    root = parent
   end
   r.JS_Window_SetForeground(root)
   r.JS_Window_SetFocus(hwnd)
   return
  end
  -- without js_ReaScriptAPI the MIDI editor cannot get it back; do not send its keys to the arrange
  if not r.JS_Window_SetFocus and r.MIDIEditor_GetActive() then return end
 end
 local context = r.GetCursorContext2(true)
 local envelope = context == 2 and r.GetSelectedEnvelope(0) or nil
 if context < 0 or (context == 2 and not envelope) then context = 1 end
 r.SetCursorContext(context, envelope)
end

-- Called inside the transport window, at its end
function KeyboardReturn.update()
 if not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_AnyWindow()) then
  KeyboardReturn.look()
  KeyboardReturn.still, KeyboardReturn.tries = 0, 0
  return
 end
 local clicked = r.ImGui_IsMouseDown(ctx, 0) or r.ImGui_IsMouseDown(ctx, 1) or r.ImGui_IsMouseDown(ctx, 2)
 if clicked then KeyboardReturn.tries = 0 end
 if settings.return_keyboard == false or settings.edit_mode or clicked
 or not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
 or r.ImGui_GetKeyMods(ctx) ~= 0 or r.ImGui_IsAnyItemActive(ctx)
 or r.ImGui_IsPopupOpen(ctx, "", r.ImGui_PopupFlags_AnyPopup())
 or (quick_fx.result_window_open and #quick_fx.results > 0) then
  KeyboardReturn.still = 0
  return
 end
 -- a few frames, so a menu or text field that is about to open gets there first
 KeyboardReturn.still = KeyboardReturn.still + 1
 if KeyboardReturn.still < 4 or KeyboardReturn.tries >= 3 then return end
 KeyboardReturn.still, KeyboardReturn.tries = 0, KeyboardReturn.tries + 1
 KeyboardReturn.give()
end

function Main()
 local styles_pushed = false
 local font_pushed = false
 local visible, open
 
 local needs_refresh = r.GetExtState("TK_TRANSPORT", "refresh_buttons")
 if needs_refresh == "1" then
 CustomButtons.LoadLastUsedPreset()
 r.SetExtState("TK_TRANSPORT", "refresh_buttons", "0", false)
 end
 
 if font_needs_update or fonts_need_rebuild then
 RebuildSectionFonts()
 font_needs_update = false
 fonts_need_rebuild = false
 end
 
 if ctx and r.ImGui_ValidatePtr(ctx, 'ImGui_Context*') then
  r.ImGui_PushFont(ctx, font, settings.font_size)
  font_pushed = true

  TransportThemeApply()
  SetTransportStyle()
  styles_pushed = true
 
  if (settings.snap_to_reaper_transport or settings.snap_to_reaper_tcp) and window_state.window_name_suffix == "" then
   window_state.window_name_suffix = "_snap"
   window_state.force_snap_position = true
   settings.lock_window_position = true
   settings.lock_window_size = true
  end
 
  if settings.snap_to_reaper_transport then
   local transport_x, transport_y, transport_w, transport_h = GetReaperTransportPosition()
   if transport_x and transport_y then
    local offset_x = settings.snap_offset_x or 0
    local offset_y = settings.snap_offset_y or 0
    r.ImGui_SetNextWindowPos(ctx, transport_x + offset_x, transport_y + offset_y)
    window_state.last_reaper_transport_x = transport_x + offset_x
    window_state.last_reaper_transport_y = transport_y + offset_y
   elseif window_state.last_reaper_transport_x and window_state.last_reaper_transport_y then
    r.ImGui_SetNextWindowPos(ctx, window_state.last_reaper_transport_x, window_state.last_reaper_transport_y)
   end
  elseif settings.snap_to_reaper_tcp then
   local tcp_x, tcp_y, tcp_w, tcp_h = GetReaperTCPPosition()
   if tcp_x and tcp_y then
    local offset_x = settings.snap_offset_x or 0
    local offset_y = settings.snap_offset_y or 0
    window_state.last_reaper_tcp_x = tcp_x + offset_x
    window_state.last_reaper_tcp_y = tcp_y + offset_y
   end
   if window_state.last_reaper_tcp_x and window_state.last_reaper_tcp_y then
    local estimated_height = window_state.last_our_window_height or 100
    local final_y = window_state.last_reaper_tcp_y - estimated_height
    r.ImGui_SetNextWindowPos(ctx, window_state.last_reaper_tcp_x, final_y)
   end
  end
 
  local current_window_flags = window_flags
  -- Add or remove TopMost flag based on setting
  if settings.window_topmost == false then
   -- Remove TopMost flag if disabled
   current_window_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  end
  if settings.lock_window_size then
   current_window_flags = current_window_flags | r.ImGui_WindowFlags_NoResize()
  end
  if settings.lock_window_position then
   current_window_flags = current_window_flags | r.ImGui_WindowFlags_NoMove()
  end
 
  -- Set window transparency
  if settings.window_alpha and settings.window_alpha < 1.0 then
   r.ImGui_SetNextWindowBgAlpha(ctx, settings.window_alpha)
  end
  
  local tabs_visible = settings.show_tabs and not settings.tabs_collapsed
  local tab_bar_h = tabs_visible and (settings.tab_bar_height or 22) or 0
  
  if settings.tabs_expand_window and tabs_visible and not settings.tabs_always_expanded and window_state.last_base_window_height and window_state.last_base_window_width then
   local target_height = window_state.last_base_window_height + tab_bar_h
   local current_w, current_h = r.ImGui_GetWindowSize(ctx)
   if current_h ~= target_height then
       r.ImGui_SetNextWindowSize(ctx, window_state.last_base_window_width, target_height)
   end
  end
 
  visible, open = r.ImGui_Begin(ctx, 'Transport' .. window_state.window_name_suffix, true, current_window_flags)
  if visible then
   r.ImGui_SetScrollY(ctx, 0)
   
   local our_window_height = r.ImGui_GetWindowHeight(ctx)
   local our_window_width = r.ImGui_GetWindowWidth(ctx)
   window_state.last_our_window_height = our_window_height
   
   local tabs_are_visible = settings.show_tabs and not settings.tabs_collapsed
   local tab_h = settings.tab_bar_height or 22
   
   if not window_state.startup_resize_done then
       window_state.startup_resize_done = true
       if settings.tabs_expand_window and settings.show_tabs and settings.tabs_collapsed and not settings.tabs_always_expanded then
           local corrected_height = our_window_height - tab_h
           if corrected_height > 20 then
               r.ImGui_SetWindowSize(ctx, our_window_width, corrected_height)
               our_window_height = corrected_height
           end
       end
   end
   
   if settings.tabs_always_expanded then
       window_state.last_base_window_height = our_window_height
       window_state.last_base_window_width = our_window_width
   elseif settings.tabs_expand_window then
       if tabs_are_visible then
           if not window_state.last_base_window_height then
               window_state.last_base_window_height = our_window_height - tab_h
               window_state.last_base_window_width = our_window_width
           end
       else
           window_state.last_base_window_height = our_window_height
           window_state.last_base_window_width = our_window_width
       end
   else
       if tabs_are_visible then
           window_state.last_base_window_height = our_window_height - tab_h
           window_state.last_base_window_width = our_window_width
       else
           window_state.last_base_window_height = our_window_height
           window_state.last_base_window_width = our_window_width
       end
   end
   
   if settings.snap_to_reaper_transport and window_state.last_reaper_transport_x and window_state.last_reaper_transport_y then
    if window_state.force_snap_position then
     r.ImGui_SetWindowPos(ctx, window_state.last_reaper_transport_x, window_state.last_reaper_transport_y)
     window_state.force_snap_position = false
    else
     r.ImGui_SetWindowPos(ctx, window_state.last_reaper_transport_x, window_state.last_reaper_transport_y)
    end
   elseif settings.snap_to_reaper_tcp and window_state.last_reaper_tcp_x and window_state.last_reaper_tcp_y then
    local final_y = window_state.last_reaper_tcp_y - our_window_height
    if window_state.force_snap_position then
     r.ImGui_SetWindowPos(ctx, window_state.last_reaper_tcp_x, final_y)
     window_state.force_snap_position = false
    else
     r.ImGui_SetWindowPos(ctx, window_state.last_reaper_tcp_x, final_y)
    end
   end
 
 DrawGradientBackground()
 DrawBackgroundImage()
 
 local tab_bar_offset = RenderTabBar()
 current_tab_bar_offset = tab_bar_offset
 
 if tab_bar_offset > 0 then
     r.ImGui_SetCursorPosY(ctx, tab_bar_offset)
 end
 
 local main_window_width = r.ImGui_GetWindowWidth(ctx)
 local main_window_height = r.ImGui_GetWindowHeight(ctx) - tab_bar_offset
 
 local content_child_open = true
 if tab_bar_offset > 0 then
     r.ImGui_SetCursorPos(ctx, 0, tab_bar_offset)
     r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), 0x00000000)
     content_child_open = r.ImGui_BeginChild(ctx, "##transport_content", main_window_width, main_window_height, 0, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
     r.ImGui_PopStyleColor(ctx)
     r.ImGui_PopStyleVar(ctx)
 end
 
 if content_child_open then

 do
 local changed_ref = false
 if settings.custom_buttons_scale_with_width and ((settings.custom_buttons_ref_width or 0) <= 0) then
 settings.custom_buttons_ref_width = math.floor(main_window_width)
 changed_ref = true
 end
 if settings.custom_buttons_scale_with_height and ((settings.custom_buttons_ref_height or 0) <= 0) then
 settings.custom_buttons_ref_height = math.floor(main_window_height)
 changed_ref = true
 end
 if changed_ref then SaveSettings() end
 end

 CustomButtons.x_offset_px = settings.custom_buttons_x_offset_px or (settings.custom_buttons_x_offset * main_window_width)
 CustomButtons.y_offset_px = settings.custom_buttons_y_offset_px or (settings.custom_buttons_y_offset * main_window_height)
 CustomButtons.x_offset = CustomButtons.x_offset_px / main_window_width
 CustomButtons.y_offset = CustomButtons.y_offset_px / main_window_height
 CustomButtons.tab_bar_offset = 0

 local render_elements = {
  { z_order = settings.z_order_timesel or 21, render = function() ShowTimeSelection(main_window_width, main_window_height) end },
  { z_order = settings.z_order_env or 20, render = function() EnvelopeOverride(main_window_width, main_window_height) end },
  { z_order = settings.z_order_transport or 10, render = function() Transport_Buttons(main_window_width, main_window_height) end },
  { z_order = settings.z_order_master_volume or 11, render = function() MasterVolumeSlider(main_window_width, main_window_height) end },
  { z_order = settings.z_order_monitor_volume or 12, render = function() MonitorVolumeSlider(main_window_width, main_window_height) end },
  { z_order = settings.z_order_cursorpos or 14, render = function() ShowCursorPosition(main_window_width, main_window_height) end },
  { z_order = settings.z_order_shuttle_wheel or 24, render = function() ShowShuttleWheel(main_window_width, main_window_height) end },
  { z_order = settings.z_order_waveform_scrubber or 25, render = function() ShowWaveformScrubber(main_window_width, main_window_height) end },
  { z_order = settings.z_order_matrix_ticker or 26, render = function() ShowMatrixTicker(main_window_width, main_window_height) end },
  { z_order = settings.z_order_quick_fx or 27, render = function() ShowQuickFX(main_window_width, main_window_height) end },
  { z_order = settings.z_order_color_picker or 28, render = function() ShowColorPicker(main_window_width, main_window_height) end },
  { z_order = settings.z_order_background_buttons or 5, render = function()
   ButtonRenderer.RenderButtons(ctx, CustomButtons, settings, "background")
  end },
  { z_order = settings.z_order_custom_buttons or 50, render = function()
   ButtonRenderer.RenderButtons(ctx, CustomButtons, settings)
   CustomButtons.CheckForCommandPick()
  end },
  { z_order = settings.z_order_tempo or 17, render = function() ShowTempo(main_window_width, main_window_height) end },
  { z_order = settings.z_order_timesig or 19, render = function() ShowTimeSignature(main_window_width, main_window_height) end },
  { z_order = settings.z_order_window_set_picker or 29, render = function() ShowWindowSetPicker(main_window_width, main_window_height) end },
  { z_order = settings.z_order_playrate or 18, render = function() PlayRate_Slider(main_window_width, main_window_height) end },
  { z_order = settings.z_order_taptempo or 22, render = function() TapTempo(main_window_width, main_window_height) end },
  { z_order = settings.z_order_visual_metronome or 23, render = function() RenderVisualMetronome(main_window_width, main_window_height) end },
  { z_order = settings.z_order_h_lines or 30, render = function() RenderHLines(main_window_width, main_window_height) end },
  { z_order = settings.z_order_v_lines or 31, render = function() RenderVLines(main_window_width, main_window_height) end },
  { z_order = settings.z_order_localtime or 15, render = function() ShowLocalTime(main_window_width, main_window_height) end },
  { z_order = settings.z_order_battery_status or 16, render = function() ShowBatteryStatus(main_window_width, main_window_height) end },
  { z_order = settings.z_order_region_bar or 32, render = function() ShowRegionBar(main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_record or 33, render = function() ShowTKWidget("w_record", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_countdown or 34, render = function() ShowTKWidget("w_countdown", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_track or 35, render = function() ShowTKWidget("w_track", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_project or 36, render = function() ShowTKWidget("w_project", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_musical or 37, render = function() ShowTKWidget("w_musical", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_undo or 38, render = function() ShowTKWidget("w_undo", main_window_width, main_window_height) end },
  { z_order = settings.z_order_w_cpu or 42, render = function() ShowTKWidget("w_cpu", main_window_width, main_window_height) end },
  { z_order = settings.z_order_d_vu or 39, render = function() ShowTKDisplay("d_vu", main_window_width, main_window_height) end },
  { z_order = settings.z_order_d_leds or 40, render = function() ShowTKDisplay("d_leds", main_window_width, main_window_height) end },
  { z_order = settings.z_order_d_lcd or 41, render = function() ShowTKDisplay("d_lcd", main_window_width, main_window_height) end },
 }

 table.sort(render_elements, function(a, b) return a.z_order < b.z_order end)

 for _, elem in ipairs(render_elements) do
  elem.render()
 end

 RenderEditModeOverlays(main_window_width, main_window_height)
 RenderAlignmentGuides()
 
 TransportThemeRestore() -- Settings and the editors work on the user's own colours
 ShowSettings(main_window_width, main_window_height)
 
 if CustomButtons then
     ButtonEditor.HandleIconBrowser(ctx, CustomButtons, settings)
     ButtonEditor.HandleStyleSettingsWindow(ctx)
     ButtonEditor.RenderActionFinder(ctx, CustomButtons)
 end
 TransportThemeApply() -- the right-click menu and the window border

 if r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem())
 and r.ImGui_IsMouseClicked(ctx, 1)
 and not r.ImGui_IsAnyItemHovered(ctx) then
 r.ImGui_OpenPopup(ctx, "TransportContextMenu")
 end
 if r.ImGui_BeginPopup(ctx, "TransportContextMenu") then
 local color_count, font_pushed, popup_font = PushTransportPopupStyling(ctx, settings)
 
 if r.ImGui_MenuItem(ctx, settings.edit_mode and "Disable Edit Mode" or "Enable Edit Mode") then
 settings.edit_mode = not settings.edit_mode
 SaveSettings()
 end
 local changed
 changed, settings.edit_snap_to_grid = r.ImGui_MenuItem(ctx, "Snap to Grid", nil, settings.edit_snap_to_grid or false)
 if changed then SaveSettings() end
 
 if settings.edit_snap_to_grid then
 r.ImGui_Indent(ctx, 20)
 local snap_mode = settings.edit_snap_mode or "step"
 if r.ImGui_RadioButton(ctx, "Move by Grid Steps", snap_mode == "step") then
 settings.edit_snap_mode = "step"
 SaveSettings()
 end
 if r.ImGui_IsItemHovered(ctx) then
 r.ImGui_SetTooltip(ctx, "Move elements in fixed grid-size steps")
 end
 if r.ImGui_RadioButton(ctx, "Snap to Grid Lines", snap_mode == "magnetic") then
 settings.edit_snap_mode = "magnetic"
 SaveSettings()
 end
 if r.ImGui_IsItemHovered(ctx) then
 r.ImGui_SetTooltip(ctx, "Element snaps to nearest grid line (magnetic)")
 end
 r.ImGui_Unindent(ctx, 20)
 end
 
 changed, settings.edit_grid_show = r.ImGui_MenuItem(ctx, "Show Grid", nil, settings.edit_grid_show or false)
 if changed then SaveSettings() end
 
 r.ImGui_SetNextItemWidth(ctx, 150)
 changed, settings.edit_grid_size_px = r.ImGui_SliderInt(ctx, "Grid Size", settings.edit_grid_size_px or 16, 1, 15, "%d px")
 if changed then SaveSettings() end
 
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Show Settings") then
 show_settings = true
 end
 -- 2.4.3 (dna598): the two locks of Settings > Window, without opening Settings. Saved at once
 -- like the other items here, unless the preset already has changes: then it is only marked,
 -- so those are not saved behind your back.
 for _, lock in ipairs({ { "Lock Position", "lock_window_position" }, { "Lock Size", "lock_window_size" } }) do
 local picked, on = r.ImGui_MenuItem(ctx, lock[1], nil, settings[lock[2]] or false)
 if picked then
 settings[lock[2]] = on
 if transport_preset_has_unsaved_changes then MarkTransportPresetChanged() else SaveSettings() end
 end
 end
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Instance Manager") then
 -- the instance manager is the Instances tab of the Settings window now
 show_settings = true
 settings_active_top_tab = 4
 end
 if r.ImGui_MenuItem(ctx, "Close Script") then
 open = false
 end
 
 PopTransportPopupStyling(ctx, color_count, font_pushed, popup_font)
 r.ImGui_EndPopup(ctx)
 end
 
 if settings.transport_border and (settings.transport_border_size or settings.border_size or 0) > 0 then
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local win_x, win_y = r.ImGui_GetWindowPos(ctx)
 local win_w, win_h = r.ImGui_GetWindowSize(ctx)
 local border_col = settings.transport_border
 local border_thickness = settings.transport_border_size or settings.border_size or 1.0
 local rounding = settings.transport_window_rounding or settings.window_rounding or 0.0
 
 r.ImGui_DrawList_AddRect(dl, win_x, win_y, win_x + win_w, win_y + win_h, border_col, rounding, nil, border_thickness)
 end
 
 if current_tab_bar_offset > 0 then
     r.ImGui_EndChild(ctx)
 end
 
 end
 
 KeyboardReturn.update()
 r.ImGui_End(ctx)
 end
 
 if settings.time_alarm_triggered and settings.time_alarm_popup_enabled then
  local current_time = os.time()
 
  if settings.time_alarm_auto_dismiss and settings.time_alarm_start_time > 0 then
   local elapsed = current_time - settings.time_alarm_start_time
   if elapsed >= (settings.time_alarm_auto_dismiss_seconds or 10) then
    settings.time_alarm_triggered = false
    settings.time_alarm_start_time = 0
   end
  end
 
  if settings.time_alarm_triggered then
   local viewport_x, viewport_y = r.ImGui_GetMainViewport(ctx)
   local display_w, display_h = r.ImGui_Viewport_GetSize(viewport_x)
   local popup_size = settings.time_alarm_popup_size or 300
 r.ImGui_SetNextWindowPos(ctx, (display_w - popup_size) * 0.5, (display_h - popup_size * 0.5) * 0.5)
 r.ImGui_SetNextWindowSize(ctx, popup_size, popup_size * 0.5)
 
 local flash_interval = 500 
 local current_ms = math.floor(current_time * 1000) % (flash_interval * 2)
 local flash_color = (current_ms < flash_interval) and (settings.time_alarm_flash_color or 0xFF0000FF) or 0xFFFFFFFF
 
   local popup_flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_TopMost() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoTitleBar()
 
   if r.ImGui_Begin(ctx, "##ALARM_POPUP", true, popup_flags) then
    local text = settings.time_alarm_popup_text or "? ALARM! ?"
 
    local large_font_size = settings.time_alarm_popup_text_size or 20
    local alarm_font = r.ImGui_CreateFont("Arial", large_font_size)
    r.ImGui_Attach(ctx, alarm_font)
 
    r.ImGui_PushFont(ctx, alarm_font, large_font_size)
 
    local text_w, text_h = r.ImGui_CalcTextSize(ctx, text)
    local window_w = r.ImGui_GetWindowWidth(ctx)
    local window_h = r.ImGui_GetWindowHeight(ctx)
 
    r.ImGui_SetCursorPosX(ctx, (window_w - text_w) * 0.5)
    r.ImGui_SetCursorPosY(ctx, (window_h - text_h) * 0.4)
 
    r.ImGui_TextColored(ctx, flash_color, text)
    r.ImGui_PopFont(ctx)
 
    r.ImGui_SetCursorPosX(ctx, (window_w - 100) * 0.5)
    r.ImGui_SetCursorPosY(ctx, window_h - 60)
 
    if r.ImGui_Button(ctx, "STOP ALARM", 100, 30) then
     settings.time_alarm_triggered = false
     settings.time_alarm_start_time = 0
    end
 
    r.ImGui_End(ctx)
   end
  end
 end
 end 
 
 if font_pushed then
  r.ImGui_PopFont(ctx)
 end
 if styles_pushed then
  r.ImGui_PopStyleVar(ctx, 8)
  r.ImGui_PopStyleColor(ctx, 13)
 end
 
 TransportThemeRestore()
 local should_continue = open
 
 if should_continue then
 r.defer(Main)
 else
 SaveTabsToExtState()
 CustomButtons.SaveCurrentButtons()
 CleanupImages()
 CleanupFonts()
 ButtonRenderer.Cleanup(ctx)
 collectgarbage("collect")
 collectgarbage("collect")
 end
end

KeyboardReturn.look() -- before the window opens and takes the focus
r.defer(Main)

