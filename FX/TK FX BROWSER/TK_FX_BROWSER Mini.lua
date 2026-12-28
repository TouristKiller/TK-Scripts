-- @description TK FX BROWSER Mini
-- @author TouristKiller
-- @version 1.7.0
-- @changelog:
--[[ 
    v1.7.0:
        + As in TK FX BROWSER 3.7.0: the Patchbay has a new look in the colours of the browser, works together with TK Grid and is faster in large projects
        + As in TK FX BROWSER 3.7.0: Fixed: REAPER could crash when the Patchbay was a hidden tab in a docker and showed FX screenshots
    v1.6.0:
        + As in TK FX BROWSER 3.6.0: the action to show or hide Mini is now TK_FX_BROWSER_Mini_Window, part of this package. It starts Mini when it is not running
    v1.5.1:
        + As in TK FX BROWSER 3.5.1: Fixed: docking or undocking TK Notes, or the Cable shop and View options windows of the Patchbay, could stop the script with "ImGui_End: Calling End() too many times!".
        + As in TK FX BROWSER 3.5.1: Fixed: TK Notes and the Patchbay could stop with an ImGui_EndChild error when the window was very small.
    v1.5.0:
        + Mini now runs on the code of TK FX BROWSER itself, so both always work the same. It is still a script of its own, with its own window, and can be open next to TK FX BROWSER.
        + As in TK FX BROWSER 3.5.0: New: the settings of the Screenshots window are now in Settings, on a page of their own (Screenshots window). The long menu behind the gear is gone: the gear opens that page. Every option is still there, with the same values.
        + New: a small quick menu for what you change often, such as the layout and the browser panel. Click the grid icon next to the gear, or right-click the gear.
        + Settings: the old Screenshots page is split in three: Screenshots window, Main window, and Images and adding. Search (Ctrl+F) finds every setting.
        + Settings looks the same in the Studio and the Classic look. The script itself keeps the look you choose. In Classic, Follow REAPER theme is now under Settings > GUI > Colours.
        + Settings: Save and Reset are small buttons at the bottom of every page, also in the Plugin Manager. Reset puts all settings back to their defaults, so it now asks for a second click.
        + New option, off by default: Auto Fill Width (Settings > Screenshots window > Size). The size you set is the smallest one: the columns grow to fill the window, until another column fits.
        + Screenshots window: a cross next to the gear closes the window.
        + Removed: the import of folders from TK Media Browser.
        + Fixed: Current Track FX stayed empty in the Normal layout when the first plugin had no screenshot.
    v1.4.0:
        + As in TK FX BROWSER 3.4.0: New: TK Screenshot Maker, one window for all plugin screenshots and track icons. Open it from Settings > Screenshots, from the Plugin Manager, or as a script of its own (a separate package in ReaPack). It shows which plugins have no screenshot, by type or by folder, and makes them all in one go.
        + Screenshots are made in a project tab in the background, so your own project is not touched. Each plugin gets the time it needs to draw itself, and a plugin that crashes REAPER is skipped the next time.
        + The settings for bulk screenshots, size, crop and delay have moved from Settings to TK Screenshot Maker. Your values are taken over.
        + Plugin Manager: the Shots column is gone. Which plugins to skip is now a list in TK Screenshot Maker (Skipped). Your choices are taken over.
        + All TK scripts can now share one screenshot folder, TK Scripts/Shared. Nothing moves by itself: use Move... in the settings of TK Screenshot Maker when you want it. Until then everything stays where it is.
        + Follow REAPER theme: the colours can now follow any REAPER theme, not only TK Theme.
        + Settings: a cross at the top right closes the window. The Close button at the bottom is gone.
        + Fixed: Cancel while screenshots of a folder are made now really stops.
    v1.3.6:
        + As in TK FX BROWSER 3.3.6: Fixed: Times New Roman was in the list of system fonts as "Times New" and did nothing when you chose it.
        + System fonts: narrow, condensed and heavy variants that ReaImGui cannot draw are no longer listed as separate fonts. Click "Show system fonts..." once to make the new list.
    v1.3.5:
        + As in TK FX BROWSER 3.3.5: Drag a plugin onto the FX window of an item, the FX chain or a floating plugin, and it is added to that item. No Shift needed. This needs js_ReaScriptAPI. If the FX chains of several items are open and it is not clear which one you mean, nothing is added; with SWS installed the right one is always found.
        + New option, off by default: Drop on items without Shift (Settings > Screenshots > Bulk). A plugin dropped on an item then goes to that item, and on an empty spot to the track. When off, hold Shift to drop on an item, as before.
        + Fixed: dropping a plugin on an item that already has it did nothing. It now adds another one.
        + Holding Shift while dragging is now also seen when another window has the keyboard.
    v1.3.4:
        + As in TK FX BROWSER 3.3.4: Fixed: Open FX floating after adding was ignored when you double-clicked a screenshot in the Masonry, Showcase, Polaroid, Uniform, Neon or Vinyl layout, pressed Enter, used the Missing Screenshots list, RECENT or Add All to Track, or dropped a plugin on an FX list in Track info or on an item. If you add several at once, the last one opens.
    v1.3.3:
        + Not in a folder (as in TK FX BROWSER 3.3.3): an extra entry at the top of FOLDERS with every plugin that is in none of REAPER's own FX folders, and how many there are. Add one to a native folder and it leaves the list right away. Smart folders do not count as a folder. If one format of a plugin is in a folder, its other formats are not listed. REAPER's folders are not changed by it. Do not need it? Settings > View > Not in a folder.
        + Update Plugin List (Plugin Manager) now also picks up folder changes you made in REAPER itself.
    v1.3.2:
        + Settings > GUI > Font (as in TK FX BROWSER 3.3.2): any font installed on your computer can be chosen. Click Show system fonts... under the list, then search or scroll. The list is kept, so the scan runs only once; Rescan system fonts picks up fonts you installed later. Works on Windows (also fonts installed for one user only), macOS and Linux, in Studio and Classic.
    v1.3.1:
        + Studio look (as in TK FX BROWSER 3.3.1): names with rating stars, a pin or another small sign are now in the Studio font too. Barlow has no such signs, so the whole line switched to your own font; they have been added to the font that comes with the script.
    v1.3.0:
        + New look (as in TK FX BROWSER 3.3.0): Studio, the look of TK GTR2MIDI, TK ChordGun and TK Kit Maker, with its own colours, icons and font, for the Mini's windows and Settings. Everything works as before. Studio is on for everybody after this update. Prefer the old look? Settings > GUI > Look > Classic: your own colours and font are still there.
        + Settings > GUI > Colours: Studio (with an accent colour of your choice), Own (made from your own grey values) or TK Theme (follows TK Theme live; this is the old Follow TK Theme checkbox, which stays where it was in Classic). Colours you gave to folders, plugins and headers stay as they are.
        + Settings, in the Studio look: the tabs are in a panel on the left, every setting has its own row with the name on the left, and the window can be resized.
        + Settings, in the Studio look: a search field (Ctrl+F) finds a setting on any tab and takes you to it.
        + Settings, in the Studio look: a dot marks every setting that differs from its default. Click the dot to reset that one setting (menus only show the dot), or use Reset section for a whole block.
    v1.2.31:
        + No changes to the Mini itself. It moves up with the TK FX BROWSER package (3.2.35), whose Patchbay finds screenshots better.
    v1.2.30:
        + Fix (as in TK FX BROWSER 3.2.34): In a narrow or very low docker the browser could stop with "Calling End() too many times" or "Missing PopStyleVar()". When a section no longer fits, ReaImGui leaves it out, and the browser still closed it, which closed the docked window itself. Sections that do not fit are now skipped cleanly: the browser panel, the screenshot area, Projects, Sends/Receives, Scripts, the search banners, the Track and Item FX lists and the smaller windows (Settings, folder icons and colours, shortcuts, debug log).
    v1.2.29:
        + Browser: Right-click a plugin for Remove from Track, under the Add to... entries, as in TK FX BROWSER 3.2.33. It takes the plugin off the current track in one go, instead of opening INFO, right-clicking it in the Track FX list and choosing Delete. It shows only when the plugin is on that track (Input FX included). When it is there more than once, a submenu lists each copy with its slot, plus Remove all. One undo step. Requested by makkie65
    v1.2.28:
        + No changes to the Mini itself. It moves up with the TK FX BROWSER package (3.2.32), which brings TK Notes 2.8.1 with fixed letter spacing.
    v1.2.27:
        + Screenshots: x86 plugins (and other bridged plugins whose interface is not embedded in REAPER) can be captured again. They open their own window in the bridge process, which REAPER does not report, so every capture ended with "no plugin window". The browser now finds that window itself and brings it to the front before taking the picture. This also applies to Make Screenshot (OpenGL/DX). Reported by Makkie65.
        + Screenshots: Plain interfaces with large flat areas and a few thin controls (ReaSynDr, for example) were taken for an empty window and not saved. The check now looks at many more points of the window before it calls a capture blank. Reported by Makkie65.
    v1.2.26:
        + Appearance: Follow TK Theme (Settings, next to Reset Theme), as in TK FX BROWSER 3.2.30: the Mini takes the colours of TK Theme (0.9.41 or newer) and follows them live. The window frame becomes a soft tone of the theme instead of your border grey, and the plugin names under the screenshots stay readable. Switched off, your own colours come back.
    v1.2.25:
        + Screenshots: A capture no longer waits a fixed time before taking the picture. After the Screenshot Delay (now the minimum wait) the plugin window is checked every quarter second, and the screenshot is taken once the window has really been drawn - so fast plugins are done sooner, and slow instruments that need a few seconds to show their interface get up to 8 seconds instead of being captured as an empty window. Reported on the forum.
        + Fix: Capture Missing Screenshots (and the other folder screenshot captures) reported every plugin as done, for example "5/5", even when no screenshot was saved. The closing message now counts only the screenshots that were really saved, and lists the plugins that got none with the reason: window stayed blank, no plugin window, plugin hidden, or skipped after an earlier crash. Reported on the forum.
        + Fix: Make Screenshot (OpenGL/DX) wrote "saved" in the log and lowered the missing-screenshot count even when its picture came out blank and nothing was saved.
    v1.2.24:
        + Main window: The colours you give folders in the Browser/INFO panel (right-click > Set Color...) now show in the main window's menus too: the subfolders under All Plugins, Category, Developer and Folders, and the main headers. Only the folder's own name takes the colour, not the plugins in it. Your own (custom) folders already did this. Requested on the REAPER forum
        + Track FX in the INFO panel of the screenshot window: one right-click menu with Bypass/Enable, Offline/Online, Float Window, Show in FX Chain, Move Up/Down, Cut/Copy/Paste Plugin, Copy to all tracks, Favorites, A/B Snapshot and Delete. Drag a plugin onto another track in the arrange view or the mixer to move it there (Ctrl: copy). Right-click an empty part of the Track FX list to paste at the end - also on a track without FX. Pasting after Cut moves the plugin, also to another track
    v1.2.23:
        + Fix: The plugin menus in the main window (All Plugins, Category, Developer, Favorites, Custom, FX Chains and the rest) closed when the mouse rested on the --Pinned End-- or --Favorites End-- line, or between two entries, because nothing counted as hovered there. They now stay open while the mouse is anywhere over the menu, and close once it leaves.
        + Fix: The meter's R, L and L-S/LRA modes showed nothing. They read REAPER's Loudness Meter on the master's monitoring FX, but looked for it by file name while REAPER reports its display name, and read fixed parameter numbers that had shifted in newer versions of that meter. It is now found by its display name and its values by their parameter names. Those modes measure the master mix, and now say so ("Master RMS-M" and so on); P still measures the selected track. With the transport stopped, the integrated values and LRA show -- instead of the last run, until the next play starts a new measurement.
    v1.2.22:
        + Screenshots: Visibility > Mark Folders With Missing Screenshots puts a small amber count on every folder that holds plugins without a screenshot - Developer, Category, REAPER folders, your own folders (subfolders included) and the main headers - so you can see at a glance where shots are missing. Right-click such a folder for Capture Missing Screenshots, which captures only the plugins that still need one. Counted like the Missing list: excluded plugins are skipped and a plugin installed as VST and VST3 counts once. The check runs in the background a little per frame, so the browser does not stall on large plugin libraries. Off by default. Requested via the contact form
    v1.2.21:
        + TK Notes 2.8.0 (opened from the Mini as well): word-wise editing with Ctrl/Ctrl+Shift+Left/Right and Ctrl+Backspace/Delete, File > Auto-save TXT in project folder (shared with TK Workbench Notes) plus Show TXT in project folder, and the new action "TK Notes - Toggle focus between note and arrange view". Released together with TK FX BROWSER 3.2.24. Requested via the contact form
    v1.2.20:
        + Screenshots: A capture no longer saves a blank image. Plugins that draw their window with OpenGL or DirectX came back as one flat colour from a normal capture, and that blank file was then shown for the plugin for good. A flat capture is now taken again from the screen straight away (the same as the OpenGL/DX capture), which does see such plugins; if that is flat too, nothing is saved and an existing screenshot is kept. This also applies to bulk screenshots.
        + Screenshots: The OpenGL/DX capture also leaves the existing file alone when it comes out blank, instead of overwriting it.
    v1.2.19:
        + Patchbay: FX node view: double-click a track node (or use the FX icon on the node, or click the FX schema panel) to dive into that track and see its FX chain as nodes and cables instead of a strip, nested containers and parallel lanes included.
        + Patchbay: FX node view: reorder by dragging - drop on a cable to place an FX in series, on a node to run it in parallel, or into a container. Parallel lanes can be reordered in both directions.
        + Patchbay: FX node view: add FX after any node or inside a container, through a search box and browse menus for All plugins, Category, Developer, Folders and your own TK FX BROWSER custom folders.
        + Patchbay: FX node view: bypass, offline, wet, rename, delete and open the FX window from the node or its right-click menu; wrap a plugin in a new container or unpack a container. Containers fold shut per container, and the choice is remembered.
        + Patchbay: FX node view: nodes can be placed freely and keep their position per project. Prevent overlap keeps them from landing on top of each other, and TK FX BROWSER screenshots can optionally be shown in the node bodies.
        + Patchbay: FX node view: Follow switches the view to whichever track you select in REAPER, so it can stay open while you work.
        + Patchbay: FX node view: Routing shows the real pin wiring with one colour per channel, so a compressor's detector on channels 3/4, an output sent somewhere unusual or a crossed pair is visible without opening the pin connector. The plain stereo path is only drawn when Routing is on, so it does not bury the routing worth seeing.
        + Patchbay: FX node view: pin-level patching. Drag from an output pin, or from a track channel on the IN box, to an input pin to wire it - feeding a sidechain is one drag. Right-click a pin to disconnect it; Reset pin routing puts a plugin back to its defaults. A connection that REAPER would wire differently from how it is drawn - across a container wall, backwards in the chain, between parallel lanes, from a bypassed plugin, or past a plugin that overwrites the channel on the way - is refused with an explanation instead of silently wiring something else.
        + Patchbay: FX node view: the drawn routing follows REAPER's own signal flow, checked by measurement on REAPER 7.75: bypassed and offline plugins pass their input through, a container's output pins carry its internal channels, parallel lanes sum only what each lane writes, and plugins with more than 12 pins or tracks with more than 16 channels are followed in full (the extra pins collapse onto the last drawn pin, marked +N).
        + Patchbay: FX node view: instruments get a dashed MIDI cable from the track, so a synth without audio inputs no longer looks as if it plays on its own.
        + Patchbay: FX node view: every pin change - connect, disconnect, Reset pin routing - is its own undo step. REAPER does not register a pin change as an edit by itself, so without help Undo skipped it and took back the step before.
        + Patchbay: Ctrl+Z undoes and Ctrl+Shift+Z / Ctrl+Y redo while the Patchbay window has focus; until now only the arrow buttons did, because the keys went to the script instead of REAPER.
        + Patchbay: The track graph is no longer drawn underneath the FX node view, and a right-click inside the view no longer also opens the track graph's menus behind it.
        + Patchbay: Notes panel: reads the shared TK Notes / Workbench note store first, so a note edited in either app shows up.
    v1.2.18:
        + Track templates: a template with a preview beside it can be auditioned without loading it. TK Idea Vault renders one when it saves a template, and any audio file sharing a template's name counts - so a preview put there by hand works the same way. Right-click a template in the list, or click the play badge on its thumbnail.
        + Track templates: the preview plays at the project's tempo rather than at whatever it was recorded at, without transposing it. The tempo it was played at comes from the .tkidea file Idea Vault leaves beside the template; without one the preview simply plays at its own speed.
        + Track templates: thumbnails carrying a preview are marked with a play badge, so it is visible which ones have something to hear instead of having to right-click each to find out. The badge turns into a pause symbol while it sounds, and clicking it plays rather than loading the template.
    v1.2.17:
        + Visibility settings: added a separate option to show or hide the scrollbar in the Browser/INFO panel; the screenshot scrollbar remains independently configurable.
    v1.2.15:
        + Browser organization: formats, developers, native folders and their entries can now receive individual text colors from their right-click menus, with separate reset actions and persistent storage.
        + Track inspector: the INFO panel now displays the selected track icon when available, with Set/Remove Track Icon actions; tracks without an icon show a direct Set Track Icon button.
    v1.2.14:
        + Projects: added a responsive cover-art grid controlled by the Tile size slider in the columns menu; slide below 64 px to return to the table view.
        + Project grid: selection, double-click open, tooltips and project context actions are available directly from each cover tile.
        + Project grid performance: only visible rows are rendered, cover paths are cached and image loading is deferred and capped per frame for smooth scrolling with large project libraries.
    v1.2.13:
        + TK Notes: line colors can now be applied to multiple lines at once - select several lines (for example a whole chorus) and pick a color from the palette, the overflow menu or the new "Line color" submenu in the editor right-click menu. Resetting works on the whole selection too.
    v1.2.12:
        + Custom images: assign your own artwork to a plugin via the right-click menu ("Set Custom Image..."), handy for JSFX and other plugins that don't capture well. The image is copied to the CustomImages folder, scaled down to a max width and used everywhere instead of the captured screenshot; "Remove Custom Image" brings the screenshot back.
        + Custom images settings (SCREENSHOTS tab): on/off toggle, max width, "Open Custom Images Folder" and "Rescan Custom Images". The folder is shared with the full TK FX Browser, so images assigned there show up here as well.
    v1.2.11:
        + TK Notes: fixed per-selection text sizing - larger text now sits on the same baseline as the rest of the line, and the A- / A+ buttons no longer behave erratically (reliable increase/decrease with the selection kept active).
    v1.2.1:
        + Bulk screenshots: added crash recovery. If a plugin hard-crashes REAPER during capture, a pending marker is written; on the next start a popup asks whether to skip that plugin (sets its Bulk checkbox off in the Plugin Manager, re-enable anytime).
        + Fixed: "Open Folder" for Track Template thumbnails could show "Could not create or open TrackTemplateThumbnails folder" - directory existence is now checked correctly (reaper.file_exists only detects files) and the trailing separator no longer breaks the Windows folder-open command.
        + TK Notes: added per-selection text sizing (A- / A+ toolbar buttons) to resize just the selected part of the text, independent from the whole-text font slider (works together with bold; mixed sizes on the same line are supported).
    v1.2.0:
        + Auto slot assign: new SLOTS settings tab with rules that automatically insert plugins on a fixed slot (REAPER 7 empty-slots) based on a keyword or FX category.
        + Auto slot rules: per rule pick a match mode (contains / starts / exact / category), a keyword or category, an optional type filter (any / FX / instrument), the target slot and enable/disable; first matching rule wins and occupied slots shift down.
        + Category matching classifies plugins into granular types (compressor, limiter, gate, eq, saturation, reverb, delay, chorus, phaser, pitch, imager, analyzer, instrument, ...) plus broad groups (dynamics / tone / timebased), so e.g. a compressor and a limiter can land on separate slots even without those words in the name.
        + Quick toggle: added "Auto slot assign" to the gear menu and the plugin right-click menu to switch it on/off on the fly.
    v1.1.6:
        + Added: plugin right-click "Add to slot..." to insert a plugin on a fixed/empty FX slot (REAPER 7 empty-slots feature), so e.g. a limiter always sits on the same visible slot across tracks.
        + Add to slot popup: choose the target slot (1-based) and apply to This track / Selected tracks / All tracks; occupied slots shift existing FX down while preserving gaps.
        + FX Chain Builder: added an "Empty" button to insert empty slots into the chain; empty slots show as dashed placeholders and can be dragged/reordered/removed like plugins.
        + FX Chain Builder: Commit / Replace / Save now reserve the empty slots as visible gaps on the target track via slot_hint.
    v1.1.5:
        + Fixed: Screenshot browser could throw "ImGui_CreateImage: excessive creation of short-lived resources" and show many "No Image" placeholders while scrolling - freshly loaded and visible textures are no longer evicted, and new texture creation is capped by a hard limit.
        + Added: viewport culling in the fixed-size screenshot layouts (Uniform, Showcase, Polaroid, Neon, Vinyl) so only visible thumbnails load textures, keeping the cache small and stable during fast scrolling.
    v1.1.4:
        + Fixed: Screenshot browser could crash ("ImGui_Attach: exceeded maximum object attachment limit") when scrolling quickly through plugins - the texture cache now enforces a proper LRU limit so textures are detached fast enough.
    v1.1.3:
        + Drag & drop: added a per-browser owner tag so multiple FX browsers can be open at once and dragged from independently without restarting the Mixer or Instrument Rack.
        + Drag & drop: dropping onto Mixer FX slots and the Instrument Rack now works regardless of window open order (opening the browser after the Mixer/Workbench no longer breaks it).
    v1.1.2:
        + Instrument Rack: clicking a container drop zone in the Workbench Instrument Rack now adds the chosen FX directly inside that container instead of at the end of the chain.
    v1.1.1:
        + Patchbay: added a Track notes panel (View > Show notes) that shows read-only track notes from TK Notes or Workbench directly inside the canvas.
        + Patchbay: the notes panel can be dragged anywhere in the canvas, resized via the bottom-right grip, and switched between TK Notes and Workbench sources.

    v1.1.0:
        + Patchbay: added node Groups to create named groups from selected nodes and recall only that group via the Groups toolbar.
        + Patchbay: added node right-click Add to group and Remove from group submenus, working on the full selection or the single node.
        + Patchbay: added a zoomed-out node state stripe showing mute, record-arm, solo, and frozen states with fixed colored segments.
        + Patchbay: groups are stored per project and emptied groups are removed automatically.

    v1.0.9:
        + Patchbay: changed track creation shortcut from Ctrl+N to Ctrl+T for consistency with REAPER's default Add Track shortcut.
        + Patchbay: improved copy/paste so pasted track nodes can spawn at the cursor position from Patchbay paste actions.
        + Patchbay: added View > Focus selected subtree to show selected folder or bus nodes with descendants without the parent tree.
        + Patchbay: improved placement for tracks created from the TCP so new nodes stack vertically under the MASTER node.
        + Patchbay: added record-arm indicators and direct arm/unarm controls on track nodes.
        + Patchbay: added multi-select support for mute, solo, and record-arm node toggles.
        + Patchbay: added frozen-track indicators and direct freeze/unfreeze node controls with multi-select support.
        + Patchbay: improved pin right-click connection overviews with source/target route labels.
        + Patchbay: added track numbers to send/settings popup headers.
        + Patchbay: added colored route-state badges for send mode, mute, phase, mono, and route type in pin connection overviews.
        + Patchbay: added shared assignable Action List trigger scripts for view, layout, focus, Cable Shop, and Route Audit commands.

    v1.0.8:
        + Patchbay: added pin right-click route context for send/receive settings and master-send disconnects.
        + Patchbay: added Layout > Snap to grid and Layout > Prevent overlap options for node positioning.
        + Patchbay: improved new-node and dragged-node placement to avoid accidentally hiding tracks behind overlapping nodes.
        + Patchbay: added Ctrl+N track creation at the mouse position with visible placement for newly added nodes.
        + Patchbay: added View > Focus selected tree to show the complete folder tree around selected tracks with routing neighbors.
        + Patchbay: added zoomed-out node name tooltips.
        + Patchbay: added OR/AND track filtering with comma and plus separators.
        + Patchbay: added View > Mirror view to TCP with session restore of original TCP visibility.

    v1.0.7:
        + Screenshot matching: improved x86/x86 bridged, Mono/Stereo, sanitized underscore and manufacturer-prefix fallbacks.
        + Screenshot capture: fixed cache/index refresh after new captures and avoids logging success for empty/missing PNG files.

    v1.0.6:
        + Patchbay: added master-route handling in bulk routing and node context actions.
        + Patchbay: added node context Connect to actions for tracks and MASTER.
        + Patchbay: improved folder editing so parent folders can be assigned as children while preserving folder blocks.
        + Patchbay: fixed Folder Tree refresh after folder hierarchy changes and folder-link removal.

    v1.0.5:
        + Fix: improved ReaImGui child/style stack handling to avoid startup errors after restored window/dock states.
        + Fix: Item FX in the Info panel now only follows selected items on the selected/target track.

    v1.0.4:
        + Patchbay: added hover-info for connection pins and folder links.
        + Patchbay: added inherited folder mute/solo indicators, cable dimming and folder-link tinting.
        + Patchbay: added send Channel I/O controls for audio source/destination and MIDI channel routing.
        + Patchbay: added Layout > Folder Tree to show folder hierarchies with loose tracks stacked below.

    v1.0.3:
        + Patchbay: added read-only FX-chain schema popovers with compact container and nested-container visualization.
        + Patchbay: added Paranormal FX launcher integration from the schema popover.
        + Patchbay: reworked node controls with pin/schema on the left and mute/solo on the right.
        + Patchbay: replaced folder name badges with wider F/C sidebars and moved in/out counts under the node title.
        + Patchbay: added subtle milkglass transparency to the FX-chain schema panel with separate light/dark theme tuning.
        + Patchbay: improved zoom behavior so node in/out counts remain visible longer.
        + Patchbay: synced multi-select and rubberband selection to REAPER/TCP selection.
        + Patchbay: added Del-key removal for multi-selected nodes via the existing confirmation popup.

    v1.0.2:
        + Patchbay: added Rename Track to the node context menu.
        + Patchbay: added Alt+left-click cable deletion for sends and master-send cables.
        + Patchbay: added multi-select drag routing for selected sources and selected targets.

    v1.0.0:
        + Patchbay: added track template insertion with default/custom template folders, recursive subfolder scan, browse and refresh actions.
        + Patchbay: added folder parent-child assignment via dedicated bottom pins and context menu actions, including existing folder append and simple nested folder support.
        + Patchbay: added Remove from parent action for extracting folder children while preserving simple folder-depth balance.
        + Patchbay: added audio, sidechain and MIDI send identification with badges, filters and type presets.
        + Patchbay: added Cable shop for mode colors, folder connections, sidechain/MIDI overlays, stripes, user presets, thickness and visibility.
        + Patchbay: added distinct folder relationship visuals, split child/folder node coloring and a View > Folder links toggle.
        + Patchbay: added Explicit view master-flow option and Only isolated view for tracks without routing or main send.

    v0.8.9:
        + Track Templates: thumbnails can now be loaded from images next to the .RTrackTemplate file, mirrored TrackTemplateThumbnails paths, or root-level TrackTemplateThumbnails fallbacks.
        + Track Templates: missing thumbnails now show a clickable placeholder with the template name.
        + Track Templates: improved TrackTemplateThumbnails folder creation checks and error feedback.

    v0.8.8:
        + Custom folder tabs and browser rows now show pinned folders first, followed by manual order and then alphabetical order.
        + Custom folders can now be reordered by dragging within the same parent folder.
        + Added right-click Sort Folders A-Z to reset manual custom folder order for a folder level.
        + Rename, move, and delete actions now keep custom folder order and pinned folder metadata in sync.

    v0.8.7:
        + Track Templates: added a thumbnail grid view with automatic image matching from the TrackTemplateThumbnails script folder.
        + Track Templates: thumbnail and fallback tiles use the same click-to-load behavior as the existing browser panel template list.

    v0.8.6:
        + Custom folder icons: added recursive FolderIcons subfolder support, PNG icon overrides, and cached/lazy texture loading.
        + Custom folder icon dropdowns now have a search field for filtering PNG icon filenames.
        + Custom folder tab icons above screenshots can now be scaled separately from the custom folder text and browser panel icons.
        + Fix: custom folder icons and labels now align correctly in nested dropdown folders, browser panel rows, and screenshot tabs.
        + Tweak: reduced spacing between custom folder icons and labels in the browser panel and screenshot tabs.

    v0.8.5:
        + Fix: main Settings now uses a fixed UI font size and layout scale, independent from the browser font size setting.
        + Custom folders: added PNG icon overrides from the FolderIcons script folder.
        + Custom folders: added right-click Set/Reset Folder Icon actions and a separate Custom Folder Icons override window.
        + Performance: folder icons use cached PNG lists and lazy texture loading; no icon folder scans run during normal rendering.

    v0.8.4:
        + Custom folders: added individual folder color overrides with level-color fallback.
        + Custom folders: added right-click Set/Reset Folder Color actions and a separate Custom Folder Colors override window.
        + Performance: individual folder colors use cached config lookups during rendering; folder tree scans only run in the override window or folder save/update paths.

    v0.8.3:
        + Custom folder tabs: the virtual "All" tab now shows all plugins from all custom folders and subfolders, with cached collection and lazy rendering.
        + Fix: Screenshot/plugin context menu "Create New Folder..." now creates a safe new custom folder without overwriting existing folders.
        + Custom folder tabs: added Keep Parent Tabs Open setting for breadcrumb and nested tab navigation.
        + Fix: Newly created custom subfolders now stay visible in the tab hierarchy immediately after creation.
    v0.8.2:
        + Fix: Custom folders and native FOLDERS subfolders that share the same name are now fully isolated (folder-kind routing).
        + Fix: An empty custom folder now shows an empty grid instead of the contents of the same-named native FOLDERS subfolder.
        + Fix: Clicking a native FOLDERS subfolder again shows the native plugins, even when a same-named custom folder contains plugins.
        + Custom Folder dropdown: empty custom folders are now also listed (as "name (0)") and selectable.

    v0.7.8:
        + Patchbay workflow overhaul: pin/unpin nodes, collapse/expand nodes, persistent state (layout, pin, collapse) and improved drag behavior with pin-lock support.
        + Routing productivity: compact bulk actions, node context group routing actions, Ctrl-multiselect improvements and explicit focus behavior.
        + Snapshot system: project-bound patchbay snapshots with save/load/delete recall for layout + filter + view state.
        + Layout controls: preset layouts (Compact/Hybrid/Wide) and Align Grid for fast cleanup without full auto-layout.
        + Folder-aware visuals: folder badges, parent/child collapsed indicators (F/C) and subtle folder-color node tinting for folder groups.
        + Visual clarity updates: dedicated (dimmed) warm color for routes to Master and clearer patchbay filter naming ("Focus selected").

    v0.7.7:
        + Screenshot toolbar: small red close dot added next to the gear button.
        + Global shortcut: pressing Escape now closes the Mini script.
        + Patchbay: node width is now configurable via Settings > ROUTING tab (80–400 px, default 180). Auto-layout column spacing scales proportionally.
        + Hubs: "All Tracks" toggle to show tracks without sends/receives.
        + Patchbay: "Only Explicit Sends/Receives" toggle to filter out Master-only tracks.
        + Screenshot toolbar: gear + close button now also visible in Sends/Receives Patchbay view (parity with Matrix/Hubs).
        + Bugfix: Operator precedence in explicit routing filter.

    v0.7.6:
        + Parser Test 
    v0.7.5:
        + Projects: massive performance fix. Per-row preview/cover lookups (GetProjectPreviewPath / GetProjectCoverPath) are now cached per project instead of doing disk I/O (EnumerateFiles, file_exists, JS_File_Stat) every frame for every visible row. Frame rate restored from 5-6 fps back to 30 fps with the Projects view open. Caches are invalidated on Refresh (R) and when previews are created/deleted.

    v0.7.4:
        + Patchbay: M/S toggle buttons on each node (bottom-right, next to the stats text) for instant Mute/Solo without leaving the routing view.
        + Patchbay: rubber-band multi-select via right-drag on empty canvas (Shift = add to existing selection). Selected nodes get a green border and drag together as a group.
        + Patchbay: fixed pin hit-testing when nodes overlap horizontally (an output/input pin hidden under a later-drawn node body is now reliably clickable; pins are rendered in a second pass on top of all node bodies). Drag start uses a global radius hit-test on output pins, and drag-target detection during connect uses manual proximity to input pins so connecting in either direction works regardless of node z-order.

    v0.7.3:
        + Patchbay: left-click a track node to open a popup with the track's FX list. Click an FX entry to toggle its floating window; "Open FX Chain" entry at the bottom. Dragging a node still works (drag is detected and suppresses the popup).

    v0.7.2:
        + Sends/Receives panel: new Patchbay view (third routing mode next to Matrix and Hubs). Tracks are shown as draggable nodes with input/output pins, sends as bezier cables colored by send mode (post-fader / pre-fader-post-FX / pre-FX), thickness based on send volume. Drag from an output pin to another track's input pin to create a send. Right-click a cable for inline volume/pan/mute/phase/mono/mode/delete controls. Auto-layout via topological columns; node positions persisted per project.
        + Patchbay: Master track included as virtual node (gold accent). Main-sends shown as cables to Master, drag from a track output pin to the Master input pin to enable main-send, right-click cable for vol/pan/disable.
        + Sends/Receives panel: now matches the Max variant exactly. Removed the legacy single-track Sends/Receives UI and the "Show Routing" toggle. The panel now renders the Matrix or Hubs view directly with a centered segmented Matrix/Hubs switcher at the bottom.
        + Sends/Receives Hubs view: auto-scroll to the hub of the currently selected track when the selection changes
        + Sends/Receives Hubs view: new expand-all and collapse-all icon buttons next to the In/Out/All dropdown

    v0.7.1:
        + Cross-script integration with TK Mixer Instrument Rack: drag plugins from the Mini browser onto rack FX tiles (insert) or onto the rack background (append)
        + Publishes drag state and "running"/heartbeat ExtState so TK Mixer can detect, target and toggle the browser
        + Sets running=false on script exit (clean state for external launchers)

    v0.7.0:
        + Sends/Receives panel: Routing view now offers two modes via a Matrix / Hubs switcher. Hubs view groups all incoming sends per destination track (collapsable), with per-send Vol/Pan/Mute/Phase/Mono/Send mode/Delete controls and an "+ Add source..." button. Right-click a hub or click a source name to select that track in REAPER.
        + Sends/Receives panel: new filter bar above both views with "Filter tracks..." search, "Only routed" (hide unrouted tracks), "Selected track only" (focus on rows/columns related to the current track), and "Group by folder" (matrix only, tints rows/columns per parent folder). Filter state is persisted.
        + "Add as send" is now split into two explicit context menu items: "Add to new track as send (active track)" and "Add to new track as send (N selected tracks)". The second item only appears when one or more tracks are selected. The new send track receives a single send from each chosen source track.
        + "Add as send" now prompts for the new send track's name (configurable: prompt / auto / custom suffix). New ROUTING tab in Settings exposes the folder toggle, folder name, and naming mode (folder name is SWS Auto Color/Icon/Layout friendly).

    v0.6.9:
        + Projects: new Producer Metadata editor (right-click project > Edit Metadata...). Music fields (Artist/Album/Title/Genre/Year/Comment) editable, with optional sync to RPP RENDER_METADATA when the project is active.
        + Projects: organization fields stored in sidecar project_metadata.json (Status: Idea/Tracking/Mixing/Mastering/Released, Rating 0-5, Client, Type: Single/Album/EP/Demo/Sound Design/Score/Other, Deadline, Tags).
        + Projects info footer: now shows Status (color-coded), Rating (stars), Type, Artist - Title, Album/Year/Genre and Tags. Technical info combined on a single line.
        + Projects: shared module TKFXBProjectMeta.lua (used by both Standard and Mini variants).
        + Projects: cover fallbacks. ProjectCovers/ still has highest priority; then automatic lookup of [projectname].png/jpg, cover.*, folder.*, front.*, artwork.* in the project folder, with first image in the folder as last resort.
        + RPP parser extended: now also reads AUTHOR, NOTES block and RENDER_METADATA block (all ID3:* fields).
        + Projects toolbar: R (refresh) button now also invalidates per-project caches (RPP info, cover, size, length, files, date) and the metadata cache, so edits to RPP/sidecar are picked up without a script restart.
        + Projects table: new optional metadata columns (toggle via the columns menu): Status (color-coded), Rating (stars), Type, Artist, Title, Genre, Year, Client, Deadline, Tags. Each column is sortable.

    v0.6.8:
        + Projects: per-project Preview Manager (right-click project > Manage Previews...). Play/Stop, Set Active and Delete each preview file individually. Active preview is persisted per project in project_preview_active.json.
        + Projects: support multiple preview files per project (extensions wav, mp3, flac, ogg). Newest is default active when no override is set.
        + Projects: new "Make Preview > Custom audio file..." option to import an existing audio file (wav/mp3/flac/ogg/aif/aiff) as the project preview.
        + Projects info footer: cover area is now a square with letterbox fit and a "No Image" placeholder when no cover is set.
        + Projects info footer: removed the "\xE2\x97\x8F Preview" text line and reordered Play / Volume / Progressbar for a cleaner layout.
        + Projects toolbar: removed the global "C" cleanup button and the entire pending-deletes queue. Cleanup is now per file via the Preview Manager.
        + Projects: search bar widened (one button slot reclaimed) after removing the C button.
        + Projects: ported the Save preset dropdown from the main version (parity).

    v0.6.7:
        + Current Track FX & Current Project FX: now support Showcase / Polaroid / Uniform / Neon / Vinyl layouts (List and Masonry remain disabled). Click opens/closes the floating FX window of that plugin.
        + Drag & Drop: visual target marker on cursor (green = track, orange = item, red = no target) with track number and track/item name shown in the drag tooltip
        + Drag & Drop: SHIFT-drop now adds FX to the item under the cursor instead of the first selected item (drop now matches the marker)
        + Drag & Drop: red marker (no track / no item under cursor) now cancels the drop instead of falling back to the selected track/item
        + Drag & Drop: SHIFT-drop wrapped in an Undo block ("Add FX to Item")
        + Search: fuzzy find for Actions and Projects (multi-token, order-independent matching)
        + Search: 150ms debounce on Actions and Projects searches to remove typing lag

    v0.6.6:
        + Set Double Click as default for adding plugins
        + Pagination for FOLDERS and Custom Folders: when Pagination is enabled, FOLDERS and Custom Folder entries now show page navigation arrows (< page/total >) just like category folders

    v0.6.3:
        + Screenshot Shortcuts: badge changes color based on window focus (green = active, dim grey = window/search not focused) so it's visually clear when keypresses will be handled by the browser
        + Screenshot Shortcuts: type 1-9 / 0 / Q-M to instantly add the visible plugin from custom folders / Favorites / Recent (Settings > Enable Screenshot Shortcuts, off by default)
        + Custom folder tabs: virtual "All" tab shows all custom folder plugins (Settings > Show 'All' Tab)
        + Custom folder tabs: virtual "Favorites" tab showing all favorite plugins (Settings > Show 'Favorites' Tab)
        + Custom folder tabs: virtual "Recent" tab showing recently added plugins, kept in insertion order with most recent first (Settings > Show 'Recent' Tab, capacity recent_max)
        + Recent: persisted to recent_plugins.txt; populated automatically when a plugin is inserted via AddFXToTrack
        + Custom folder tabs: virtual tabs (All/Favorites/Recent) now scroll along inside the overflow scroll child, so a narrow window keeps room for the regular folder tabs
        + Custom folder tabs: optional breadcrumb row for nested folders (Top > Sub > SubSub) with clickable segments instead of multiple stacked rows (Settings > Breadcrumb Nested Tabs)
        + Search: multi-token AND-match (e.g. "oz dyn" finds "Ozone Dynamics", "pro q" finds "FabFilter Pro-Q"); token order does not matter
        + Custom folder tabs: optional tab row above screenshots with subfolder support and per-level colors (Settings > Custom Folders Appearance)
        + Custom folder tabs: "+" button at the start of the tab row to add a new top-level folder
        + Custom folder tabs: drop plugins directly onto a tab to add them to that folder
        + Custom folder tabs: right-click context menu (same as in browser panel) for Add/Rename/Move/Delete/Pin/Capture
        + Custom folder tabs: optional plugin count badge per tab (Settings > Show Plugin Count on Tabs)
        + Custom folder tabs: optional horizontal scroll mode with arrow buttons instead of wrapping (Settings > Tabs Overflow Scroll)
        + Screenshot capture: fixed black strip at the bottom of plugin screenshots (height now also subtracts srcy offset)
        + Folder context menu: now follows the main Text Color setting instead of inheriting the colored tab/tree color

    v0.6.2:
        + Fixed Max's screenshot window reopening when clicking a folder in Mini (SaveConfig no longer writes Mini's forced show_screenshot_window/hide_main_window into the shared config.json)

    v0.6.1:
        + Settings window: "Cancel" button renamed to "Close" (X in titlebar now also closes the Settings window)

    v0.6.0:
        + Fixed persistent "No Image" placeholders when Max had hidden its screenshot window (synced config.show_screenshot_window=false blocked Mini's texture queue)
        + Removed redundant texture-queue visibility gate in Mini (texture loading is already gated by render paths)
        + LoadConfig now forces show_screenshot_window=true in Mini to self-heal old/synced configs

    v0.5.9:
        + Added "Clear Search on Toggle" option (VIEW tab) to clear search field when the script is toggled visible
        + Fixed "No Image" placeholders / empty Current Track FX when Max browser was not running (texture queue gate)
        + Settings: reordered VIEW tab sections and unified spacing between sections
        + Settings: replaced Single/Double Click radios with single "Add on Double Click" checkbox
        + Settings: removed Dock and Dock Left checkboxes from SCREENSHOT WINDOW
        + Settings: removed "Show Window" entry; "Add on Double Click" placed next to Respect Plugin Manager Search Exclusions
        + Settings: repositioned FX List Keep Ratio and FX List Name Below in SCREENSHOT WINDOW
        + Settings: removed redundant "Auto Resize Screenshots" entry (gear menu still has it)
        + Settings: removed "Include x86 bridged plugins" checkbox (now always enabled)
        + Fixed FX Chain Builder toggle being inert in Mini
        + Gear menu: removed "Debug Window" and "Sync All Data" entries (no longer needed)

    v0.5.8:
        + Fuzzy search: "H Delay" finds "H-Delay (Waves)", "MS 20" finds "MS-20" (native-style matching)
        + Applied always_search_all logic to match Max behavior
        + Fixed type sorting in screenshot search results (now properly sorts by VST3, CLAP, VST, JS, AU, LV2, OTHER)
        + Fixed search box lag by removing blocking I/O in texture loading (queue-based only)
        + Increased texture queue processing speed (25 textures/frame) for faster screenshot display
        
    v0.5.7:
        + Added Rating Overlay toggle and star overlay in screenshot layouts
        + Fixed screenshot/main-window name-below config keys being applied to the wrong view
        + Added bypassed plugin name color in thumbnail overlays and name-below text
        + Added separators between FX thumbnails in info panel and main window lists
        + Moved pin and favorite overlays to bottom corners to avoid overlap with top overlays
 
]]--
--------------------------------------------------------------------------
-- Mini is the Screenshots window of the FX Browser, as a script of its own. All code is
-- in TK_FX_BROWSER.lua, which is part of the same package.
-- TK Screenshot Maker looks in this file for the words SHOTS.moved: they say that Mini
-- knows the shared folder for screenshots. Keep them here.
local r = reaper
local path = debug.getinfo(1, "S").source:match("^@?(.*[/\\\\])") .. "TK_FX_BROWSER.lua"
if not r.file_exists(path) then
    r.ShowMessageBox("TK_FX_BROWSER.lua is not in the folder of this script:\n\n" .. path ..
        "\n\nInstall TK FX BROWSER again with ReaPack.", "TK FX BROWSER Mini", 0)
    return
end
TKFXB_START_MINI = true
dofile(path)
