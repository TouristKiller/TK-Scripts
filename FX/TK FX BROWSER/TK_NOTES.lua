-- @description TK Notes
-- @author TouristKiller
-- @version 2.8.2
-- @changelog
-- 2.8.2
--   + Fixed: docking or undocking the window could stop the script with "ImGui_End: Calling End() too many times!".
-- 2.8.1
--   + Letter spacing fixed. Letters drifted apart or bunched up along a line, most visibly in larger and bold text, because each letter was measured on its own at the base size and then scaled, and the rounding of all those separate widths added up across the line. Text is now measured and drawn in runs at the size it is shown in, so letters sit at their natural distance and the caret and selection line up with them again.
-- 2.8.0
--   + Word-wise editing like any Windows text box: Ctrl+Left/Right jumps a word, Ctrl+Shift+Left/Right selects word by word (without the space behind it), Ctrl+Backspace/Delete removes the word before/after the caret. Bold and text-size formatting inside the word stays intact
--   + File > Auto-save TXT in project folder: keeps a plain-text copy of Project, Track and Item notes next to the .rpp, updated as you type (tabs become sections). Off by default, and the same switch as in TK Workbench Notes, which writes the same file. Global notes and never-saved projects are skipped. File > Show TXT in project folder opens the folder with the file selected (Windows, macOS; on Linux the folder)
--   + New action "TK Notes - Toggle focus between note and arrange view" (TK_Notes_Toggle_focus.lua): give it any shortcut in the Action list, then type lyrics, press the shortcut to hand the keyboard to the arrange view for play/stop, and press it again to carry on typing where the cursor was. TK Notes reads the shortcut you assigned, so it works from inside the note as well. Starts TK Notes if it is not running. Needs js_ReaScriptAPI
--   + Save as TXT no longer writes the hidden bold and size markers into the file
-- 2.7.0
--   + Shared notes with TK Workbench: both scripts now read and write the same note, so a note taken in one appears in the other and either can edit it. Each still works entirely on its own - neither needs the other installed - and notes you already have are copied into the shared form the first time you open them, never moved or rewritten in place. If both scripts happened to hold a note on the same context, both are kept and shown side by side as an extra tab here and an extra note block there, because there is no way to tell which one you meant to keep
--   + Fix: Global notes were lost on restart. They are stored in reaper-extstate.ini, which is a flat file that cannot hold a line break, so a note with more than one line was silently truncated to nothing. Line breaks are now encoded on the way in and decoded on the way out; notes written by earlier versions still read back exactly as they were. Reported by vik-tan
--   + Font menu now matches the Workbench: a size slider with - and + either side, the font family list below it and a reset, instead of the old fixed steps. The size range is the same in both scripts now - it used to be narrower here, so seven of the sizes the Workbench offers were quietly discarded on the way over
--   + Right-click menu brought in line with the Workbench, and the things that were only there are here now: bullet, numbered and checkbox lists, Bold, and Add Image. Clicking a checkbox in the text ticks it, rather than only being able to type the marker
--   + Colour picker: the palette button now opens a real picker for text and note colour instead of a row of preset swatches, and it respects "use context color" the same way the Workbench does. Colours you set with the old presets are unchanged
--   + Removed the separate palette menu and the hand-drawn font size slider. Both did the same job as the picker and the font menu above, in a second place with slightly different behaviour
--   + Text alignment is now per tab. Setting a tab to centred used to centre every tab, which made it useless for anything but a note that was all one thing
--   + Drawings are shared with the Workbench too, so a line drawn in one shows up in the other, in the same place on the note
--   + Removed the auto-save setting and its interval. Notes were always saved regardless of what it was set to, so the switch did nothing but suggest that turning it off would lose your work
-- 2.6.4
--   + Line colors: select multiple lines and apply a color to all of them in one action (color palette, overflow menu and the new "Line color" submenu in the editor right-click menu)
--   + Line colors: reset now also works on all selected lines at once
-- 2.6.3
--   + Per-selection text size: larger text now sits on the same baseline as the rest of the line (baseline-aligned) instead of floating higher
--   + Per-selection text size: fixed erratic A- / A+ behaviour (increase/decrease could do nothing or jump); the current size is now read reliably and the selection stays active for repeated presses
-- 2.6.2
--   + Per-selection text size: select text and use the new A- / A+ toolbar buttons to make just that part larger or smaller, independent from the whole-text font slider (works together with bold; mixed sizes on the same line are supported)
-- 2.6.1
--   + Typing/pasting is no longer blocked when text exceeds the window height; the editor scrolls instead
--   + Fix: text in Global/Project/Track/Item notes could revert to an older version after restart when tabs were disabled (stale tab text overrode the saved text on load)
-- 2.6
--   + Scrollbar: editor now shows a scrollbar on the right when text/images exceed the visible area
--   + Mouse wheel scrolling inside the editor
--   + Images are clipped to the editor area while scrolling (no longer overlap menu bar or status bar)
--   + Image height is now included in the scrollable content height
-- 2.5.1
--   + Small bug fix - dummy item added at end of menu bar to prevent rare ImGui crash when right-clicking toolbar button and quickly closing menu
-- 2.5
--   + Apply window size to contexts: File menu submenu to apply current window size to Global/Project/All Tracks/All Items or All
--   + Apply status bar to contexts: same submenu structure for status bar on/off
--   + Apply tabs to contexts: same submenu structure for tabs on/off, auto-creates default tab when needed
--   + Global defaults fallback: new tracks/items/projects inherit window size, status bar and tabs settings from Global Notes
--   + Master track included in "All Tracks" apply actions
-- 2.4.2
--   + pin persistence fix: window_pinned state is now saved and loaded from ExtState, ensuring it persists across sessions and contexts.
-- 2.4.1
--   + Auto-context: automatic mode switching based on REAPER selection (item/track/project)
--   + Auto-context toggle button (⟳) in toolbar with overflow support
--   + Global mode is never auto-activated (manual only)
--   + Per-line text colors with 12-color palette (🎨 toolbar button)
--   + Line colors persist per tab and per context (project/global/track/item)
--   + Per-tab font size: each tab remembers its own font size
--   + Responsive toolbar: items that don't fit collapse into a ▼ overflow menu
--   + Added window pin button to prevent accidental moving
--   + Added right-click context menu (Cut, Copy, Paste, Select All)
--   + Added Undo/Redo support (Ctrl+Z / Ctrl+Y) with smart coalescing
--   + Undo/Redo also available in right-click context menu

--------------------------------------------------------------------------------
local r = reaper

local SCRIPT_NAME = "TK Notes"
local RESOURCE_PATH = r.GetResourcePath()
local PATH_SEP = (package and package.config and package.config:sub(1, 1)) or "/"

local function NormalizeSlashes(path)
    if not path or path == "" then return "" end
    return path:gsub("[/\\]", PATH_SEP)
end

local function JoinPaths(base, ...)
    local path = NormalizeSlashes(base)
    for _, part in ipairs({...}) do
        if part and part ~= "" then
            local segment = NormalizeSlashes(part)
            local first_char = segment:sub(1, 1)
            if path == "" then
                path = segment
            elseif path:sub(-1) == PATH_SEP then
                if first_char == PATH_SEP then
                    path = path .. segment:sub(2)
                else
                    path = path .. segment
                end
            elseif first_char == PATH_SEP then
                path = path .. segment
            else
                path = path .. PATH_SEP .. segment
            end
        end
    end
    return path
end

local function EnsureTrailingSeparator(path)
    local normalized = NormalizeSlashes(path)
    if normalized == "" then return PATH_SEP end
    if normalized:sub(-1) ~= PATH_SEP then
        normalized = normalized .. PATH_SEP
    end
    return normalized
end

local SCRIPT_DIR = EnsureTrailingSeparator(JoinPaths(RESOURCE_PATH, "Scripts", "TK Scripts", "TK_NOTES"))
local EXT_NAMESPACE = "TK_NOTES"

-- Deliberately the same range and the same list as the TK Workbench Notes
-- module. They used to differ (10..32 there, 11..26 here), so a size chosen in
-- the Workbench was rejected on load here, fell back to the default, and was
-- then written back -- quietly shrinking the note. Note the separate
-- FONT_SIZE_MIN/MAX further down: those bound the inline size markup in the
-- text, which is a different thing entirely.
local NOTE_FONT_SIZE_MIN = 10
local NOTE_FONT_SIZE_MAX = 32
local NOTE_FONT_SIZE_DEFAULT = 14
local NOTE_FONT_FAMILY_DEFAULT = "sans-serif"
local NOTE_FONT_FAMILIES = {
    "sans-serif",
    "serif",
    "monospace",
    "cursive",
    "Arial",
    "Courier New",
    "Times New Roman",
    "Verdana",
    "Georgia",
    "Comic Sans MS",
}

local ctx
local font

local state = {
    text = "",
    dirty = false,
    last_edit_time = 0,
    last_save_time = 0,
    shared_rev = 0,
    shared_checked_at = 0,
    font_size = 14,
    font_family = "sans-serif",
    show_status = true,
    editor = nil,
    text_color_mode = "white",
    bold_input_active = false,
    text_align = "left",
    current_proj = nil,
    current_track_guid = nil,
    current_track = nil,
    track_name = nil,
    track_number = nil,
    track_bg_color = nil,
    track_bg_color_hover = nil,
    track_bg_color_border = nil,
    can_edit = false,
    images = {},  
    next_image_id = 1,
    selected_image_id = nil,
    window_width = 600,
    window_height = 400,
    window_size_needs_update = false,
    mode = "project", -- "project", "track", "item"
    current_item = nil,
    current_item_guid = nil,
    tabs_enabled = false,
    active_tab_index = 1,
    tabs = {},
    renaming_tab_index = nil,
    renaming_tab_name = "",
    -- Drawing tool state
    drawing_enabled = false,
    is_drawing = false,
    current_stroke = {},
    strokes = {},
    drawing_color = {r = 1.0, g = 0.0, b = 0.0, a = 1.0}, -- red
    drawing_thickness = 2.0,
    eraser_mode = false,
    -- List mode state
    list_mode = "none", -- "none", "bullet", "numbered"
    window_pinned = false,
    auto_context = false,
    line_colors = {},
    selected_text_color = nil,
    -- Background colors per mode
    project_bg_color = nil,
    global_bg_color = nil,
    project_bg_brightness = 1.0,
    global_bg_brightness = 1.0,
    undo_stack = {},
    redo_stack = {},
    undo_max = 100,
    undo_last_push_time = 0,
    undo_coalesce_interval = 0.4,
}

local VARIATION_TEXT = "\239\184\142" 

local BG_COLOR_PRESETS = {
    {name = "None", r = 0, g = 0, b = 0, a = 0, preview_r = 0.13, preview_g = 0.13, preview_b = 0.13},
    {name = "White", r = 1.0, g = 1.0, b = 1.0, a = 0.15, preview_r = 0.28, preview_g = 0.28, preview_b = 0.28},
    {name = "White (bright)", r = 1.0, g = 1.0, b = 1.0, a = 0.6, preview_r = 0.73, preview_g = 0.73, preview_b = 0.73},
    {name = "Red", r = 0.8, g = 0.2, b = 0.2, a = 0.2, preview_r = 0.27, preview_g = 0.13, preview_b = 0.13},
    {name = "Orange", r = 0.9, g = 0.5, b = 0.2, a = 0.2, preview_r = 0.31, preview_g = 0.23, preview_b = 0.13},
    {name = "Yellow", r = 0.9, g = 0.8, b = 0.2, a = 0.2, preview_r = 0.31, preview_g = 0.29, preview_b = 0.13},
    {name = "Green", r = 0.2, g = 0.7, b = 0.3, a = 0.2, preview_r = 0.13, preview_g = 0.27, preview_b = 0.16},
    {name = "Cyan", r = 0.2, g = 0.7, b = 0.8, a = 0.2, preview_r = 0.13, preview_g = 0.27, preview_b = 0.29},
    {name = "Blue", r = 0.3, g = 0.4, b = 0.9, a = 0.2, preview_r = 0.16, preview_g = 0.21, preview_b = 0.31},
    {name = "Purple", r = 0.6, g = 0.3, b = 0.8, a = 0.2, preview_r = 0.24, preview_g = 0.16, preview_b = 0.29},
    {name = "Pink", r = 0.9, g = 0.4, b = 0.7, a = 0.2, preview_r = 0.31, preview_g = 0.21, preview_b = 0.27},
}

local function MonoIcon(str)
    if not str then return VARIATION_TEXT end
    return tostring(str) .. VARIATION_TEXT
end

local has_key_chord = type(r.ImGui_IsKeyChordPressed) == "function"
local has_key_pressed = type(r.ImGui_IsKeyPressed) == "function"
local has_clear_active = type(r.ImGui_ClearActiveID) == "function"
local has_get_color_u32 = type(r.ImGui_GetColorU32) == "function"
local has_style_color = type(r.ImGui_GetStyleColor) == "function"
local has_style_color_vec4 = type(r.ImGui_GetStyleColorVec4) == "function"
local has_color_convert = type(r.ImGui_ColorConvertDouble4ToU32) == "function"
local has_getset_proj_ext_state = type(r.GetSetProjExtState) == "function"
local has_set_proj_ext_state = type(r.SetProjExtState) == "function"
local has_get_proj_ext_state = type(r.GetProjExtState) == "function"
local NormalizeLineEndings
local EnsureEditorState
local BuildFont

local UpdateActiveTrackContext
local UpdateActiveContext

local function WriteProjExtState(proj, extname, key, value)
    if has_getset_proj_ext_state then
        r.GetSetProjExtState(proj, extname, key, value or "")
        return true
    end
    if has_set_proj_ext_state then
        local ok = r.SetProjExtState(proj, extname, key, value or "")
        return ok == true or ok == 1
    end
    return false
end

local function ReadProjExtState(proj, extname, key)
    if has_getset_proj_ext_state then
        local _, stored = r.GetSetProjExtState(proj, extname, key, "")
        return stored or ""
    end
    if has_get_proj_ext_state then
        local ok, stored = r.GetProjExtState(proj, extname, key)
        if (ok == true or ok == 1) and stored then
            return stored
        end
    end
    return ""
end

-- Persistent ExtState ends up in reaper-extstate.ini, a flat key=value file that
-- cannot hold a newline: a multi-line note would be split across lines and come
-- back truncated, or empty when the break lands before any content. Global mode
-- is the only mode that stores notes this way (the others use ProjExtState in
-- the project file), which is why only global notes were being lost. Values that
-- need it are therefore percent-escaped onto a single line, behind a marker so
-- that notes written by older versions still read back untouched.
local EXT_ENCODED_PREFIX = "TKN1:"

local function EncodeExtStateValue(value)
    value = tostring(value or "")
    if value == "" then return "" end
    local needs_encoding = value:find("[\r\n%%]") ~= nil
        or value:sub(1, #EXT_ENCODED_PREFIX) == EXT_ENCODED_PREFIX
    if not needs_encoding then return value end
    local encoded = value:gsub("%%", "%%25"):gsub("\r", "%%0D"):gsub("\n", "%%0A")
    return EXT_ENCODED_PREFIX .. encoded
end

local function DecodeExtStateValue(value)
    if not value or value == "" then return "" end
    if value:sub(1, #EXT_ENCODED_PREFIX) ~= EXT_ENCODED_PREFIX then return value end
    local payload = value:sub(#EXT_ENCODED_PREFIX + 1)
    return (payload:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

local function WriteExtState(extname, key, value)
    r.SetExtState(extname, key, EncodeExtStateValue(value), true)
    return true
end

local function ReadExtState(extname, key)
    if r.HasExtState(extname, key) then
        return DecodeExtStateValue(r.GetExtState(extname, key))
    end
    return ""
end

-- ---------------------------------------------------------------------------
-- Shared store. The same note format the TK Workbench Notes module uses, so the
-- two show and edit each other's notes. Optional: if the file is missing the
-- script keeps working exactly as before, on its own storage.
-- ---------------------------------------------------------------------------
local Store
do
    local here = debug.getinfo(1, "S").source:match("@(.+[\\/])")
    if here then
        local ok, mod = pcall(dofile, here .. "TK_Notes_Store.lua")
        if ok and type(mod) == "table" and mod.has_json and mod.has_json() then Store = mod end
    end
end

local STORE_OWNER = "tk_notes"

local function SharedContext()
    if not Store then return nil end
    if state.mode == "global" then return { kind = "global" } end
    if state.mode == "project" then
        if not state.current_proj then return nil end
        return { kind = "project", project = state.current_proj }
    end
    if state.mode == "item" then
        -- Keyed by the item's real GUID so the Workbench recognises the same
        -- item, and so the note stays attached when the item is moved or
        -- trimmed. The old position-based identifier is passed along purely so
        -- the existing note can still be found and carried over. Without SWS
        -- there is no real GUID, and this context simply does not share.
        if not state.current_item or not r.BR_GetMediaItemGUID then return nil end
        local guid = r.BR_GetMediaItemGUID(state.current_item)
        if not guid or guid == "" then return nil end
        return {
            kind = "item",
            project = state.current_proj,
            guid = guid,
            item = state.current_item,
            legacy_tk_guid = state.current_item_guid
        }
    end
    if state.current_track_guid and state.current_track then
        return { kind = "track", project = state.current_proj, guid = state.current_track_guid, track = state.current_track }
    end
    return nil
end

-- The shared note stores an image as a path and a position; a texture is a
-- runtime handle that cannot travel with it. Without loading one here the image
-- arrives as data the editor has nothing to draw, which is why pictures added in
-- the Workbench never showed up. Mirrors what LoadImagesFromString does for this
-- script's own storage, including keeping next_image_id ahead of what came in.
local RehydrateSharedImages

-- Overlays the shared note on top of whatever the legacy load just produced.
-- Called at the end of each Load*State, so the old storage still fills in first
-- and stays the fallback whenever the shared store holds nothing.
local function ApplySharedStore()
    local ctx = SharedContext()
    if not ctx then return end
    local ok, doc = pcall(Store.ensure, ctx, STORE_OWNER)
    if not ok or not doc or #doc.blocks == 0 then return end
    local view = Store.to_tk_notes(doc)

    state.shared_rev = doc.rev or 0
    state.shared_signature = Store.content_signature(doc, "wb")
    state.shared_known_ids = Store.block_ids(doc)
    state.shared_block_id = view.id
    state.text = NormalizeLineEndings(view.text or "")
    state.tabs_enabled = view.tabs_enabled == true
    state.tabs = {}
    for _, tab in ipairs(view.tabs) do
        state.tabs[#state.tabs + 1] = {
            id = tab.id,
            name = tab.name,
            text = NormalizeLineEndings(tab.text or ""),
            -- Not shown here -- this script has one font family and one text
            -- colour for the whole note -- but kept so the next save hands them
            -- back instead of flattening what the Workbench set per block.
            font_family = tab.font_family,
            text_color = tab.text_color,
            note_color = tab.note_color,
            use_context_color = tab.use_context_color,
            align = tab.align,
            images = tab.images or {},
            strokes = tab.strokes or {},
            font_size = tab.font_size or state.font_size,
            line_colors = tab.line_colors or {}
        }
    end
    if state.active_tab_index > #state.tabs then state.active_tab_index = 1 end
    -- Everything below follows the tab that is actually on screen. Taking it
    -- from the first block instead put block 1's colours and size under the text
    -- of whichever tab you happened to be on.
    local active = state.tabs[state.active_tab_index]
    if state.tabs_enabled and active then
        state.text = active.text
    end
    RehydrateSharedImages((active and active.images) or view.images or {})
    state.strokes = (active and active.strokes) or view.strokes or {}
    state.line_colors = (active and active.line_colors) or view.line_colors or {}
    -- The tab on screen, not the first one. Reading view.align meant tab 1's
    -- alignment was shown for every tab -- and then written back over theirs.
    local tab_align = (active and active.align) or view.align
    if tab_align == "left" or tab_align == "center" or tab_align == "right" then
        state.text_align = tab_align
    end

    -- Mirrors of the active tab, so the drawing code and the colour picker have
    -- a single place to look. Nil means "not set" and the old behaviour applies.
    state.note_color = active and active.note_color or nil
    state.tab_text_color = active and active.text_color or nil
    state.use_context_color = active and active.use_context_color or nil

    local font_size = (active and active.font_size) or view.font_size
    local font_family = (active and active.font_family) or view.font_family
    local font_changed = false
    if font_size and font_size ~= state.font_size then
        state.font_size = font_size
        font_changed = true
    end
    if font_family and font_family ~= "" and font_family ~= state.font_family then
        state.font_family = font_family
        font_changed = true
    end
    -- The four load functions all rebuild the font after changing these; this
    -- overlay runs after them, so without doing the same the new size simply
    -- never reached the screen.
    if font_changed then BuildFont() end

    -- Remembered so a later save can tell "the user picked a new font" from
    -- "this is just what was loaded", and only overrule every block in the first
    -- case. TK Notes has one setting for the whole note; the Workbench has one
    -- per block, and those must not be flattened by merely opening the note.
    state.shared_font_family = state.font_family
    state.shared_text_mode = state.text_color_mode
    state.dirty = false
end

-- Writes this script's view into the shared store. Store.apply keeps whatever
-- the Workbench owns and this script cannot show, while letting a tab deleted
-- here really disappear.
-- This script's own view, expressed as a shared document. Used both to save and
-- to work out whether a refresh would throw away anything that is only here.
local function BuildSharedDocument()
    local tabs = {}
    -- Sync regardless of whether tabs are switched on. With a single note
    -- tabs are off, but state.tabs still holds that note, and leaving the
    -- stale copy behind wrote it out a second time under the same id.
    if state.tabs[state.active_tab_index] then
        state.tabs[state.active_tab_index].text = state.text
        state.tabs[state.active_tab_index].images = state.images
        state.tabs[state.active_tab_index].strokes = state.strokes
        state.tabs[state.active_tab_index].font_size = state.font_size
        state.tabs[state.active_tab_index].line_colors = state.line_colors
        state.tabs[state.active_tab_index].note_color = state.note_color
        state.tabs[state.active_tab_index].text_color = state.tab_text_color
        state.tabs[state.active_tab_index].use_context_color = state.use_context_color
        -- Only this tab: TK Notes has one alignment control, and it belongs to
        -- the tab you are looking at, exactly as the font size does.
        state.tabs[state.active_tab_index].align = state.text_align
    end
    for _, tab in ipairs(state.tabs) do tabs[#tabs + 1] = tab end
    -- Only when the user actually picked a new font or text colour here does it
    -- overrule what each block carries; otherwise the per-block values are
    -- handed back untouched.
    local family_changed = state.shared_font_family ~= nil and state.font_family ~= state.shared_font_family
    local mode_changed = state.shared_text_mode ~= nil and state.text_color_mode ~= state.shared_text_mode
    return Store.from_tk_notes({
            id = state.shared_block_id,
            text = state.text,
            tabs_enabled = state.tabs_enabled,
            tabs = tabs,
            images = state.images,
            strokes = state.strokes,
            align = state.text_align,
            font_size = state.font_size,
            font_family = state.font_family,
            font_family_changed = family_changed,
            text_color_changed = mode_changed,
            text_color = (state.text_color_mode == "black") and 0x000000FF or 0xFFFFFFFF,
            line_colors = state.line_colors,
            bg_color = (state.mode == "project") and state.project_bg_color or state.global_bg_color,
        bg_brightness = (state.mode == "project") and state.project_bg_brightness or state.global_bg_brightness
    }, STORE_OWNER)
end

-- True when this window is holding an edit that is not in the shared note yet.
-- The dirty flag alone cannot answer this: the script raises it for things that
-- are not edits to the note -- a window resize among them -- and refusing to
-- refresh on that basis is what kept the Workbench's changes from ever arriving.
local function HasUnsavedSharedChange(ctx)
    local ok, changed = pcall(function()
        local doc, carried = Store.apply(BuildSharedDocument(), Store.load(ctx, STORE_OWNER),
            STORE_OWNER, state.shared_known_ids)
        local signature = Store.own_signature(doc, carried, "wb")
        return signature ~= nil and signature ~= state.shared_signature
    end)
    return ok and changed == true
end

local function SaveSharedStore()
    local ctx = SharedContext()
    if not ctx then return end
    pcall(function()
        local mine = BuildSharedDocument()
        local stored = Store.load(ctx, STORE_OWNER)
        local doc, carried = Store.apply(mine, stored, STORE_OWNER, state.shared_known_ids)
        -- This script marks itself dirty for things that are not edits to the
        -- note, a window resize among them. Writing then would push a possibly
        -- stale copy over whatever the Workbench just saved, so a save that
        -- changes nothing is simply not made.
        local signature = Store.own_signature(doc, carried, "wb")
        if signature and signature == state.shared_signature then return end
        Store.save(ctx, doc, STORE_OWNER)
        state.shared_signature = signature
        state.shared_known_ids = Store.block_ids(doc)
        -- So our own write is not read back as someone else's change -- unless
        -- the save carried over notes we are not showing, in which case the
        -- revision is deliberately left behind so the next poll pulls them in.
        if (carried or 0) == 0 then state.shared_rev = doc.rev or state.shared_rev end
    end)
end

-- Picks up edits made in the TK Workbench Notes panel while this window is open.
-- Never runs on unsaved text: typing here always outranks a refresh.
local SHARED_POLL_INTERVAL = 0.75

local function RefreshFromSharedStore()
    if not Store then return end
    local ctx = SharedContext()
    if not ctx then return end
    local moment = r.time_precise()
    if moment - (state.shared_checked_at or 0) < SHARED_POLL_INTERVAL then return end
    state.shared_checked_at = moment
    local ok, rev = pcall(Store.peek, ctx)
    if not ok or not rev or rev == (state.shared_rev or 0) then return end
    -- Something changed elsewhere. Only refuse it if there is genuinely unsaved
    -- text here that the refresh would wipe out.
    if state.dirty and HasUnsavedSharedChange(ctx) then return end
    ApplySharedStore()
    local editor = EnsureEditorState()
    local length = #state.text
    if editor.caret > length then editor.caret = length end
    if (editor.selection_start or 0) > length then editor.selection_start = length end
    if (editor.selection_end or 0) > length then editor.selection_end = length end
    if (editor.selection_anchor or 0) > length then editor.selection_anchor = length end
end

local function MakeTrackAlignKey(track_guid)
    if not track_guid or track_guid == "" then
        return "__align"
    end
    return tostring(track_guid) .. "::align"
end

local function MakeItemKey(item_guid, suffix)
    if not item_guid or item_guid == "" then
        return "__item_" .. (suffix or "text")
    end
    return "ITEM::" .. tostring(item_guid) .. "::" .. (suffix or "text")
end

local function SerializeLineColors(line_colors)
    if not line_colors then return "" end
    local parts = {}
    for line_idx, color in pairs(line_colors) do
        parts[#parts + 1] = line_idx .. ":" .. string.format("%08X", color)
    end
    return table.concat(parts, ",")
end

local function DeserializeLineColors(str)
    local lc = {}
    if not str or str == "" then return lc end
    for pair in str:gmatch("[^,]+") do
        local idx, hex = pair:match("^(%d+):(%x+)$")
        if idx and hex then
            lc[tonumber(idx)] = tonumber(hex, 16)
        end
    end
    return lc
end

local function GetGlobalDefaults()
    local defaults = {window_width = 600, window_height = 400, show_status = true, tabs_enabled = false}
    local gw = tonumber(ReadExtState(EXT_NAMESPACE, "GLOBAL::window_width"))
    if gw and gw >= 300 and gw <= 3000 then defaults.window_width = gw end
    local gh = tonumber(ReadExtState(EXT_NAMESPACE, "GLOBAL::window_height"))
    if gh and gh >= 250 and gh <= 3000 then defaults.window_height = gh end
    local gs = ReadExtState(EXT_NAMESPACE, "GLOBAL::show_status")
    if gs ~= "" then defaults.show_status = (gs == "true") end
    local gt = ReadExtState(EXT_NAMESPACE, "GLOBAL::tabs_enabled")
    if gt ~= "" then defaults.tabs_enabled = (gt == "true") end
    return defaults
end

-- Optional plain-text copy of the note in the project folder, rewritten on
-- every autosave. Off by default; one switch for all contexts, kept in
-- ExtState and shared with TK Workbench's Notes module, which writes the same
-- file the same way (NoteTxt in modules/notes.lua - keep the two in step). Global notes belong to no project, and a project that has never
-- been saved has no folder, so both are skipped. Grouped in one table to spare
-- top-level local slots.
local TxtExport = { enabled = false, last_written = {} }

function TxtExport.load_setting()
    TxtExport.enabled = r.GetExtState(EXT_NAMESPACE, "txt_export") == "1"
end

function TxtExport.set_enabled(on)
    TxtExport.enabled = on and true or false
    r.SetExtState(EXT_NAMESPACE, "txt_export", TxtExport.enabled and "1" or "0", true)
    TxtExport.last_written = {}
end

-- Folder and file name (without extension) of the project the note lives in.
function TxtExport.project_location(proj)
    if not proj then return nil end
    local i = 0
    while true do
        local p, fn = r.EnumProjects(i, "")
        if not p then return nil end
        if p == proj then
            if not fn or fn == "" then return nil end
            local dir, file = fn:match("^(.*)[/\\]([^/\\]+)$")
            if not dir then return nil end
            return dir, (file:gsub("%.[Rr][Pp][Pp]%-?%w*$", ""))
        end
        i = i + 1
    end
end

function TxtExport.safe_name(s)
    s = tostring(s or ""):gsub('[<>:"/\\|%?%*%c]', "_"):gsub("^%s+", ""):gsub("[%s%.]+$", "")
    if #s > 60 then s = s:sub(1, 60) end
    return s
end

-- Hidden formatting tags have no meaning in a .txt file.
function TxtExport.plain(text)
    return (tostring(text or ""):gsub("{s=%d+}", ""):gsub("{/s}", ""):gsub("%*%*", ""))
end

-- Full path of the .txt for the note on screen, plus its folder; nil when the
-- note has no project folder (Global notes, never-saved projects).
function TxtExport.target()
    if state.mode == "global" then return nil end
    local dir, proj_name = TxtExport.project_location(state.current_proj)
    if not dir then return nil end

    local suffix
    if state.mode == "project" then
        suffix = ""
    elseif state.mode == "track" and state.current_track_guid then
        local track = state.current_track
        if track and not r.ValidatePtr2(state.current_proj, track, "MediaTrack*") then track = nil end
        local name = state.track_name
        if track then
            local _, tn = r.GetTrackName(track, "")
            if tn and tn ~= "" then name = tn end
        end
        suffix = " - Track - " .. TxtExport.safe_name(name or "Track")
    elseif state.mode == "item" and state.current_item_guid then
        -- Item names repeat easily (same source file), so a short piece of the
        -- GUID keeps two items from writing over each other's file.
        local item = state.current_item
        if item and not r.ValidatePtr2(state.current_proj, item, "MediaItem*") then item = nil end
        local name = "Item"
        local take = item and r.GetActiveTake(item)
        if take then
            local _, tn = r.GetTakeName(take)
            if tn and tn ~= "" then name = tn:gsub("%.%w+$", "") end
        end
        local short = tostring(state.current_item_guid):gsub("[{}%-]", ""):sub(1, 6)
        suffix = " - Item - " .. TxtExport.safe_name(name) .. " " .. short
    else
        return nil
    end
    return dir .. PATH_SEP .. proj_name .. " - Notes" .. suffix .. ".txt", dir
end

-- Opens the file manager on the note's .txt (selected), or on the project
-- folder when the file has not been written yet. Explorer and Finder can
-- select a file; Linux file managers have no common way to, so there the
-- folder opens.
function TxtExport.reveal()
    local path, dir = TxtExport.target()
    if not path then return end
    local os_name = r.GetOS()
    local exists = r.file_exists(path)
    if os_name:match("^Win") then
        if exists then
            r.ExecProcess('explorer.exe /select,"' .. path .. '"', -1)
        else
            r.ExecProcess('explorer.exe "' .. dir .. '"', -1)
        end
    elseif os_name:match("^OSX") or os_name:match("^macOS") then
        if exists then
            r.ExecProcess('/usr/bin/open -R "' .. path .. '"', -1)
        else
            r.ExecProcess('/usr/bin/open "' .. dir .. '"', -1)
        end
    else
        r.ExecProcess('xdg-open "' .. dir .. '"', -1)
    end
end

function TxtExport.write()
    -- Read live: TK Workbench's Notes module flips the same switch.
    TxtExport.load_setting()
    if not TxtExport.enabled then return end
    local path = TxtExport.target()
    if not path then return end

    local body
    if state.tabs_enabled and #state.tabs > 1 then
        local parts = {}
        for idx, tab in ipairs(state.tabs) do
            local tab_text = (idx == state.active_tab_index) and state.text or tab.text
            parts[#parts + 1] = "=== " .. (tab.name or ("Tab " .. idx)) .. " ===\n" .. TxtExport.plain(tab_text)
        end
        body = table.concat(parts, "\n\n")
    else
        body = TxtExport.plain(state.text)
    end

    if TxtExport.last_written[path] == body then return end
    -- Do not leave empty files behind for notes that were never written in.
    if body:match("^%s*$") and not r.file_exists(path) then return end
    local file = io.open(path, "w")
    if not file then return end
    file:write(body)
    file:close()
    TxtExport.last_written[path] = body
end

local function LoadNotebook()
    if r.HasExtState(EXT_NAMESPACE, "auto_context") then
        state.auto_context = r.GetExtState(EXT_NAMESPACE, "auto_context") == "1"
    end

    if r.HasExtState(EXT_NAMESPACE, "window_pinned") then
        state.window_pinned = r.GetExtState(EXT_NAMESPACE, "window_pinned") == "1"
    end
    TxtExport.load_setting()

    UpdateActiveContext(true)
end

local function SaveNotebook()
    local is_item_mode = state.mode == "item" and state.current_item_guid
    local is_track_mode = state.mode == "track" and state.current_track_guid
    local is_project_mode = state.mode == "project" and state.current_proj
    local is_global_mode = state.mode == "global"
    
    if not is_item_mode and not is_track_mode and not is_project_mode and not is_global_mode then return end
    
    local text = state.text or ""
    local text_key, align_key, color_key, images_key, strokes_key, font_size_key, font_family_key, window_width_key, window_height_key, show_status_key, tabs_enabled_key, tabs_data_key, bg_color_key, bg_brightness_key, line_colors_key
    
    if is_item_mode then
        text_key = MakeItemKey(state.current_item_guid, "text")
        align_key = MakeItemKey(state.current_item_guid, "align")
        color_key = MakeItemKey(state.current_item_guid, "text_color")
        images_key = MakeItemKey(state.current_item_guid, "images")
        strokes_key = MakeItemKey(state.current_item_guid, "strokes")
        font_size_key = MakeItemKey(state.current_item_guid, "font_size")
        font_family_key = MakeItemKey(state.current_item_guid, "font_family")
        window_width_key = MakeItemKey(state.current_item_guid, "window_width")
        window_height_key = MakeItemKey(state.current_item_guid, "window_height")
        show_status_key = MakeItemKey(state.current_item_guid, "show_status")
        tabs_enabled_key = MakeItemKey(state.current_item_guid, "tabs_enabled")
        tabs_data_key = MakeItemKey(state.current_item_guid, "tabs_data")
        line_colors_key = MakeItemKey(state.current_item_guid, "line_colors")
    elseif is_project_mode then
        text_key = "PROJECT::text"
        align_key = "PROJECT::align"
        color_key = "PROJECT::text_color"
        images_key = "PROJECT::images"
        strokes_key = "PROJECT::strokes"
        font_size_key = "PROJECT::font_size"
        font_family_key = "PROJECT::font_family"
        window_width_key = "PROJECT::window_width"
        window_height_key = "PROJECT::window_height"
        show_status_key = "PROJECT::show_status"
        tabs_enabled_key = "PROJECT::tabs_enabled"
        tabs_data_key = "PROJECT::tabs_data"
        bg_color_key = "PROJECT::bg_color"
        bg_brightness_key = "PROJECT::bg_brightness"
        line_colors_key = "PROJECT::line_colors"
    elseif is_global_mode then
        text_key = "GLOBAL::text"
        align_key = "GLOBAL::align"
        color_key = "GLOBAL::text_color"
        images_key = "GLOBAL::images"
        strokes_key = "GLOBAL::strokes"
        font_size_key = "GLOBAL::font_size"
        font_family_key = "GLOBAL::font_family"
        window_width_key = "GLOBAL::window_width"
        window_height_key = "GLOBAL::window_height"
        show_status_key = "GLOBAL::show_status"
        tabs_enabled_key = "GLOBAL::tabs_enabled"
        tabs_data_key = "GLOBAL::tabs_data"
        bg_color_key = "GLOBAL::bg_color"
        bg_brightness_key = "GLOBAL::bg_brightness"
        line_colors_key = "GLOBAL::line_colors"
    else
        text_key = state.current_track_guid
        align_key = MakeTrackAlignKey(state.current_track_guid)
        color_key = tostring(state.current_track_guid) .. "::text_color"
        images_key = tostring(state.current_track_guid) .. "::images"
        strokes_key = tostring(state.current_track_guid) .. "::strokes"
        font_size_key = tostring(state.current_track_guid) .. "::font_size"
        font_family_key = tostring(state.current_track_guid) .. "::font_family"
        window_width_key = tostring(state.current_track_guid) .. "::window_width"
        window_height_key = tostring(state.current_track_guid) .. "::window_height"
        show_status_key = tostring(state.current_track_guid) .. "::show_status"
        tabs_enabled_key = tostring(state.current_track_guid) .. "::tabs_enabled"
        tabs_data_key = tostring(state.current_track_guid) .. "::tabs_data"
        line_colors_key = tostring(state.current_track_guid) .. "::line_colors"
    end
    
    local align_value = state.text_align or "left"
    local color_value = state.text_color_mode or "white"
    

    local images_str = ""
    for i, img in ipairs(state.images) do
        if i > 1 then images_str = images_str .. "|" end

        local escaped_path = img.path:gsub(":", "::")
        images_str = images_str .. string.format("%d;%s;%.1f;%.1f;%d", img.id, escaped_path, img.pos_x, img.pos_y, img.scale)
    end
    
    -- Serialize strokes (drawings) when tabs are disabled
    local strokes_str = ""
    if not state.tabs_enabled and state.strokes then
        for stroke_idx, stroke in ipairs(state.strokes) do
            if stroke_idx > 1 then strokes_str = strokes_str .. "|" end
            local stroke_str = string.format("%.2f,%.2f,%.2f,%.2f;%.1f", 
                stroke.color.r or 1, stroke.color.g or 0, stroke.color.b or 0, stroke.color.a or 1,
                stroke.thickness or 2)
            if stroke.points then
                for _, pt in ipairs(stroke.points) do
                    stroke_str = stroke_str .. ";" .. string.format("%.1f,%.1f", pt.x, pt.y)
                end
            end
            strokes_str = strokes_str .. stroke_str
        end
    end
    -- Always save strokes_str (even if empty) to clear old data when tabs are enabled
    
    local font_size_value = tostring(state.font_size or 14)
    local font_family_value = state.font_family or "sans-serif"
    local window_width_value = tostring(state.window_width or 600)
    local window_height_value = tostring(state.window_height or 400)
    local show_status_value = tostring(state.show_status and "true" or "false")
    local tabs_enabled_value = tostring(state.tabs_enabled and "true" or "false")
    local line_colors_value = SerializeLineColors(state.line_colors)
    
    -- Serialize tabs data (always save, even if tabs are disabled, to preserve them)
    local tabs_data_value = ""
    if #state.tabs > 0 then
        -- Save current tab text and images before serializing (only if tabs are enabled)
        if state.tabs_enabled and state.tabs[state.active_tab_index] then
            state.tabs[state.active_tab_index].text = state.text
            state.tabs[state.active_tab_index].images = state.images
            state.tabs[state.active_tab_index].strokes = state.strokes
            state.tabs[state.active_tab_index].font_size = state.font_size
            -- Line colours are written per tab below, so a stale copy here ends
            -- up in the file; alignment follows the same rule for consistency.
            state.tabs[state.active_tab_index].line_colors = state.line_colors
            state.tabs[state.active_tab_index].align = state.text_align
        end
        
        -- Format: tab_count|active_index|tab1_name:tab1_text|tab2_name:tab2_text|...
        tabs_data_value = #state.tabs .. "|" .. state.active_tab_index
        for _, tab in ipairs(state.tabs) do
            local escaped_name = (tab.name or "Tab"):gsub("|", "||"):gsub(":", "::")
            local escaped_text = (tab.text or ""):gsub("|", "||"):gsub(":", "::")
            tabs_data_value = tabs_data_value .. "|" .. escaped_name .. ":" .. escaped_text
        end
    end
    
    -- Use ExtState for global mode, ProjExtState for others
    local saved_text, saved_align, saved_color, saved_images, saved_strokes, saved_font_size, saved_font_family
    local saved_window_width, saved_window_height, saved_show_status, saved_tabs_enabled, saved_tabs_data, saved_bg_color, saved_bg_brightness
    
    -- Serialize background color and brightness (only for project/global mode)
    local bg_color_value = ""
    local bg_brightness_value = ""
    if is_project_mode and state.project_bg_color then
        bg_color_value = string.format("%.3f,%.3f,%.3f,%.3f", 
            state.project_bg_color.r, state.project_bg_color.g, 
            state.project_bg_color.b, state.project_bg_color.a)
        bg_brightness_value = tostring(state.project_bg_brightness or 1.0)
    elseif is_global_mode and state.global_bg_color then
        bg_color_value = string.format("%.3f,%.3f,%.3f,%.3f", 
            state.global_bg_color.r, state.global_bg_color.g, 
            state.global_bg_color.b, state.global_bg_color.a)
        bg_brightness_value = tostring(state.global_bg_brightness or 1.0)
    end
    
    if is_global_mode then
        saved_text = WriteExtState(EXT_NAMESPACE, text_key, text)
        saved_align = WriteExtState(EXT_NAMESPACE, align_key, align_value)
        saved_color = WriteExtState(EXT_NAMESPACE, color_key, color_value)
        saved_images = WriteExtState(EXT_NAMESPACE, images_key, images_str)
        saved_strokes = WriteExtState(EXT_NAMESPACE, strokes_key, strokes_str)
        saved_font_size = WriteExtState(EXT_NAMESPACE, font_size_key, font_size_value)
        saved_font_family = WriteExtState(EXT_NAMESPACE, font_family_key, font_family_value)
        saved_window_width = WriteExtState(EXT_NAMESPACE, window_width_key, window_width_value)
        saved_window_height = WriteExtState(EXT_NAMESPACE, window_height_key, window_height_value)
        saved_show_status = WriteExtState(EXT_NAMESPACE, show_status_key, show_status_value)
        saved_tabs_enabled = WriteExtState(EXT_NAMESPACE, tabs_enabled_key, tabs_enabled_value)
        saved_tabs_data = WriteExtState(EXT_NAMESPACE, tabs_data_key, tabs_data_value)
        saved_bg_color = WriteExtState(EXT_NAMESPACE, bg_color_key, bg_color_value)
        saved_bg_brightness = WriteExtState(EXT_NAMESPACE, bg_brightness_key, bg_brightness_value)
        WriteExtState(EXT_NAMESPACE, line_colors_key, line_colors_value)
    else
        saved_text = WriteProjExtState(state.current_proj, EXT_NAMESPACE, text_key, text)
        saved_align = WriteProjExtState(state.current_proj, EXT_NAMESPACE, align_key, align_value)
        saved_color = WriteProjExtState(state.current_proj, EXT_NAMESPACE, color_key, color_value)
        saved_images = WriteProjExtState(state.current_proj, EXT_NAMESPACE, images_key, images_str)
        saved_strokes = WriteProjExtState(state.current_proj, EXT_NAMESPACE, strokes_key, strokes_str)
        saved_font_size = WriteProjExtState(state.current_proj, EXT_NAMESPACE, font_size_key, font_size_value)
        saved_font_family = WriteProjExtState(state.current_proj, EXT_NAMESPACE, font_family_key, font_family_value)
        saved_window_width = WriteProjExtState(state.current_proj, EXT_NAMESPACE, window_width_key, window_width_value)
        saved_window_height = WriteProjExtState(state.current_proj, EXT_NAMESPACE, window_height_key, window_height_value)
        saved_show_status = WriteProjExtState(state.current_proj, EXT_NAMESPACE, show_status_key, show_status_value)
        saved_tabs_enabled = WriteProjExtState(state.current_proj, EXT_NAMESPACE, tabs_enabled_key, tabs_enabled_value)
        saved_tabs_data = WriteProjExtState(state.current_proj, EXT_NAMESPACE, tabs_data_key, tabs_data_value)
        if is_project_mode and bg_color_key then
            saved_bg_color = WriteProjExtState(state.current_proj, EXT_NAMESPACE, bg_color_key, bg_color_value)
            saved_bg_brightness = WriteProjExtState(state.current_proj, EXT_NAMESPACE, bg_brightness_key, bg_brightness_value)
        end
        WriteProjExtState(state.current_proj, EXT_NAMESPACE, line_colors_key, line_colors_value)
    end
    
    -- Save images and strokes per tab (always save, even if tabs are disabled, to preserve them)
    if #state.tabs > 0 then
        for idx, tab in ipairs(state.tabs) do
            local tab_images_key, tab_strokes_key, tab_font_size_key, tab_line_colors_key
            if is_item_mode then
                tab_images_key = MakeItemKey(state.current_item_guid, "tab" .. idx .. "_images")
                tab_strokes_key = MakeItemKey(state.current_item_guid, "tab" .. idx .. "_strokes")
                tab_font_size_key = MakeItemKey(state.current_item_guid, "tab" .. idx .. "_font_size")
                tab_line_colors_key = MakeItemKey(state.current_item_guid, "tab" .. idx .. "_line_colors")
            elseif is_project_mode then
                tab_images_key = "PROJECT::tab" .. idx .. "_images"
                tab_strokes_key = "PROJECT::tab" .. idx .. "_strokes"
                tab_font_size_key = "PROJECT::tab" .. idx .. "_font_size"
                tab_line_colors_key = "PROJECT::tab" .. idx .. "_line_colors"
            elseif is_global_mode then
                tab_images_key = "GLOBAL::tab" .. idx .. "_images"
                tab_strokes_key = "GLOBAL::tab" .. idx .. "_strokes"
                tab_font_size_key = "GLOBAL::tab" .. idx .. "_font_size"
                tab_line_colors_key = "GLOBAL::tab" .. idx .. "_line_colors"
            else
                tab_images_key = tostring(state.current_track_guid) .. "::tab" .. idx .. "_images"
                tab_strokes_key = tostring(state.current_track_guid) .. "::tab" .. idx .. "_strokes"
                tab_font_size_key = tostring(state.current_track_guid) .. "::tab" .. idx .. "_font_size"
                tab_line_colors_key = tostring(state.current_track_guid) .. "::tab" .. idx .. "_line_colors"
            end
            
            local tab_images_str = ""
            if tab.images then
                for i, img in ipairs(tab.images) do
                    if i > 1 then tab_images_str = tab_images_str .. "|" end
                    local escaped_path = img.path:gsub(":", "::")
                    tab_images_str = tab_images_str .. string.format("%d;%s;%.1f;%.1f;%d", img.id, escaped_path, img.pos_x, img.pos_y, img.scale)
                end
            end
            
            local tab_strokes_str = ""
            if tab.strokes then
                for stroke_idx, stroke in ipairs(tab.strokes) do
                    if stroke_idx > 1 then tab_strokes_str = tab_strokes_str .. "|" end
                    local stroke_str = string.format("%.2f,%.2f,%.2f,%.2f;%.1f", 
                        stroke.color.r or 1, stroke.color.g or 0, stroke.color.b or 0, stroke.color.a or 1,
                        stroke.thickness or 2)
                    if stroke.points then
                        for _, pt in ipairs(stroke.points) do
                            stroke_str = stroke_str .. ";" .. string.format("%.1f,%.1f", pt.x, pt.y)
                        end
                    end
                    tab_strokes_str = tab_strokes_str .. stroke_str
                end
            end
            
            local tab_font_size_str = tostring(tab.font_size or state.font_size)
            local tab_lc_str = SerializeLineColors(tab.line_colors)
            if is_global_mode then
                WriteExtState(EXT_NAMESPACE, tab_images_key, tab_images_str)
                WriteExtState(EXT_NAMESPACE, tab_strokes_key, tab_strokes_str)
                WriteExtState(EXT_NAMESPACE, tab_font_size_key, tab_font_size_str)
                WriteExtState(EXT_NAMESPACE, tab_line_colors_key, tab_lc_str)
            else
                WriteProjExtState(state.current_proj, EXT_NAMESPACE, tab_images_key, tab_images_str)
                WriteProjExtState(state.current_proj, EXT_NAMESPACE, tab_strokes_key, tab_strokes_str)
                WriteProjExtState(state.current_proj, EXT_NAMESPACE, tab_font_size_key, tab_font_size_str)
                WriteProjExtState(state.current_proj, EXT_NAMESPACE, tab_line_colors_key, tab_lc_str)
            end
        end
    end
    
    r.SetExtState(EXT_NAMESPACE, "auto_context", state.auto_context and "1" or "0", true)
    r.SetExtState(EXT_NAMESPACE, "window_pinned", state.window_pinned and "1" or "0", true)
    
    -- Written alongside the legacy keys, not instead of them: the old storage
    -- stays current so an older build of either script still finds its notes.
    SaveSharedStore()
    TxtExport.write()

    if saved_text and saved_align and saved_color and saved_images and saved_strokes and saved_font_size and saved_font_family and saved_window_width and saved_window_height and saved_show_status and saved_tabs_enabled and saved_tabs_data then
        state.dirty = false
        state.last_save_time = r.time_precise()
    end
end

local function ClearAllImages()
    for _, img in ipairs(state.images) do
        if img.texture and r.ImGui_DestroyImage then
            r.ImGui_DestroyImage(img.texture)
        end
    end
    state.images = {}
    state.selected_image_id = nil
end

local function ResetNotebook()
    if not state.can_edit then return end
    state.text = ""
    state.dirty = true
    state.last_edit_time = r.time_precise()
    local editor = EnsureEditorState()
    editor.caret = 0
    editor.preferred_x = nil
    editor.scroll_to_caret = true
    editor.selection_start = 0
    editor.selection_end = 0
    editor.selection_anchor = 0
    editor.mouse_selecting = false
    state.bold_input_active = false
    ClearAllImages()
    state.strokes = {}
    state.line_colors = {}
    state.show_status = true
    state.window_width = 600
    state.window_height = 400
    state.window_size_needs_update = true
end

local function WordCount(str)
    local count = 0
    for _ in string.gmatch(str or "", "%S+") do
        count = count + 1
    end
    return count
end

local function CharacterCount(str)
    if not str or str == "" then return 0 end
    local ok, utf_len = pcall(utf8.len, str)
    if ok and utf_len then return utf_len end
    return #str
end

NormalizeLineEndings = function(str)
    if not str or str == "" then return "" end
    return str:gsub("\r\n", "\n")
end

local function LoadImage(file_path)
    if not file_path or file_path == "" then return nil, nil, nil end
    if not r.file_exists(file_path) then 
        return nil, nil, nil 
    end
    
    if r.ImGui_CreateImage then
        local ok, texture = pcall(function() return r.ImGui_CreateImage(file_path) end)
        if ok and texture and r.ImGui_ValidatePtr(texture, 'ImGui_Image*') then
            local width, height = r.ImGui_Image_GetSize(texture)
            return texture, width, height
        end
    end
    
    return nil, nil, nil
end


local function AddImage(file_path)
    local texture, orig_width, orig_height = LoadImage(file_path)
    if not texture or not orig_width or not orig_height then
        return nil
    end
    
    local image = {
        id = state.next_image_id,
        path = file_path,
        texture = texture,
        width = 150,
        height = math.floor((orig_height / orig_width) * 150),
        pos_x = 10 + (#state.images * 20), 
        
        pos_y = 10 + (#state.images * 20),
        scale = 100,
        dragging = false,
        drag_offset_x = 0,
        drag_offset_y = 0
    }
    
    table.insert(state.images, image)
    state.next_image_id = state.next_image_id + 1
    state.selected_image_id = image.id
    
    return image
end

local function RemoveImage(image_id)
    for i, img in ipairs(state.images) do
        if img.id == image_id then
            if img.texture and r.ImGui_DestroyImage then
                r.ImGui_DestroyImage(img.texture)
            end
            table.remove(state.images, i)
            if state.selected_image_id == image_id then
                state.selected_image_id = state.images[1] and state.images[1].id or nil
            end
            return true
        end
    end
    return false
end

RehydrateSharedImages = function(images)
    images = images or {}
    -- Rebuilding textures on every refresh would be wasteful and would drop an
    -- image the user is halfway through dragging, so an unchanged set is left be.
    if #images == #state.images then
        local identical = true
        for index, entry in ipairs(images) do
            local current = state.images[index]
            if not current or current.path ~= entry.path
                or current.pos_x ~= entry.pos_x or current.pos_y ~= entry.pos_y
                or current.scale ~= entry.scale or current.width ~= entry.width then
                identical = false
                break
            end
        end
        if identical then return end
    end
    ClearAllImages()
    for _, entry in ipairs(images or {}) do
        local path = entry.path
        if path and path ~= "" and r.file_exists(path) then
            local texture, orig_width, orig_height = LoadImage(path)
            if texture and orig_width and orig_height and orig_width > 0 then
                local id = tonumber(entry.id) or (state.next_image_id)
                state.images[#state.images + 1] = {
                    id = id,
                    path = path,
                    texture = texture,
                    width = tonumber(entry.width) or 150,
                    height = tonumber(entry.height) or math.floor((orig_height / orig_width) * 150),
                    pos_x = tonumber(entry.pos_x) or 10,
                    pos_y = tonumber(entry.pos_y) or 10,
                    scale = tonumber(entry.scale) or 100,
                    dragging = false,
                    drag_offset_x = 0,
                    drag_offset_y = 0
                }
                if id >= state.next_image_id then state.next_image_id = id + 1 end
            end
        end
    end
end

local function LoadImagesFromString(images_str)
    ClearAllImages()
    if not images_str or images_str == "" then
        return
    end
    

    local image_entries = {}
    for entry in images_str:gmatch("[^|]+") do
        table.insert(image_entries, entry)
    end
    
    for _, entry in ipairs(image_entries) do
        local parts = {}
        for part in entry:gmatch("[^;]+") do
            table.insert(parts, part)
        end
        
        if #parts >= 5 then
            local id = tonumber(parts[1])
            local escaped_path = parts[2]

            local path = escaped_path:gsub("::", ":")
            local pos_x = tonumber(parts[3]) or 10
            local pos_y = tonumber(parts[4]) or 10
            local scale = tonumber(parts[5]) or 100
            
            if id and path and r.file_exists(path) then
                local texture, orig_width, orig_height = LoadImage(path)
                if texture and orig_width and orig_height then
                    local image = {
                        id = id,
                        path = path,
                        texture = texture,
                        width = 150,
                        height = math.floor((orig_height / orig_width) * 150),
                        pos_x = pos_x,
                        pos_y = pos_y,
                        scale = scale,
                        dragging = false,
                        drag_offset_x = 0,
                        drag_offset_y = 0
                    }
                    table.insert(state.images, image)
                    if id >= state.next_image_id then
                        state.next_image_id = id + 1
                    end
                end
            end
        end
    end
    

    if #state.images > 0 then
        state.selected_image_id = state.images[1].id
    end
end

local function GetImageById(image_id)
    for _, img in ipairs(state.images) do
        if img.id == image_id then
            return img
        end
    end
    return nil
end

local function GetActiveProject()
    if type(r.EnumProjects) ~= "function" then return nil end
    local proj = r.EnumProjects(-1, "")
    if type(proj) == "table" then
        proj = proj[1]
    end
    return proj
end

local function GetFirstSelectedTrack(proj)
    if type(r.GetSelectedTrack2) == "function" then
        return r.GetSelectedTrack2(proj, 0, true)
    end
    return r.GetSelectedTrack(0, 0)
end

local function GetFirstSelectedItem(proj)
    return r.GetSelectedMediaItem(proj or 0, 0)
end

local function GetItemGUID(item)
    if not item then return nil end
    local track = r.GetMediaItem_Track(item)
    local track_guid = track and r.GetTrackGUID(track) or "no_track"
    local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
    local length = r.GetMediaItemInfo_Value(item, "D_LENGTH")
    return track_guid .. "::" .. string.format("%.6f", pos) .. "::" .. string.format("%.6f", length)
end

local function ApplyWindowSizeToAll(apply_global, apply_project, apply_tracks, apply_items)
    local w = tostring(state.window_width or 600)
    local h = tostring(state.window_height or 400)

    if apply_global then
        WriteExtState(EXT_NAMESPACE, "GLOBAL::window_width", w)
        WriteExtState(EXT_NAMESPACE, "GLOBAL::window_height", h)
    end

    local proj = GetActiveProject()
    if proj then
        if apply_project then
            WriteProjExtState(proj, EXT_NAMESPACE, "PROJECT::window_width", w)
            WriteProjExtState(proj, EXT_NAMESPACE, "PROJECT::window_height", h)
        end

        if apply_tracks then
            local master = r.GetMasterTrack(proj)
            if master then
                local mguid = r.GetTrackGUID(master)
                if mguid and mguid ~= "" then
                    WriteProjExtState(proj, EXT_NAMESPACE, mguid .. "::window_width", w)
                    WriteProjExtState(proj, EXT_NAMESPACE, mguid .. "::window_height", h)
                end
            end
            local num_tracks = r.CountTracks(proj) or 0
            for i = 0, num_tracks - 1 do
                local track = r.GetTrack(proj, i)
                if track then
                    local guid = r.GetTrackGUID(track)
                    if guid and guid ~= "" then
                        WriteProjExtState(proj, EXT_NAMESPACE, guid .. "::window_width", w)
                        WriteProjExtState(proj, EXT_NAMESPACE, guid .. "::window_height", h)
                    end
                end
            end
        end

        if apply_items then
            local num_items = r.CountMediaItems(proj) or 0
            for i = 0, num_items - 1 do
                local item = r.GetMediaItem(proj, i)
                if item then
                    local item_guid = GetItemGUID(item)
                    if item_guid then
                        local wk = MakeItemKey(item_guid, "window_width")
                        local hk = MakeItemKey(item_guid, "window_height")
                        WriteProjExtState(proj, EXT_NAMESPACE, wk, w)
                        WriteProjExtState(proj, EXT_NAMESPACE, hk, h)
                    end
                end
            end
        end
    end
end

local function ApplyStatusBarToAll(apply_global, apply_project, apply_tracks, apply_items)
    local val = state.show_status and "true" or "false"

    if apply_global then
        WriteExtState(EXT_NAMESPACE, "GLOBAL::show_status", val)
    end

    local proj = GetActiveProject()
    if proj then
        if apply_project then
            WriteProjExtState(proj, EXT_NAMESPACE, "PROJECT::show_status", val)
        end

        if apply_tracks then
            local master = r.GetMasterTrack(proj)
            if master then
                local mguid = r.GetTrackGUID(master)
                if mguid and mguid ~= "" then
                    WriteProjExtState(proj, EXT_NAMESPACE, mguid .. "::show_status", val)
                end
            end
            local num_tracks = r.CountTracks(proj) or 0
            for i = 0, num_tracks - 1 do
                local track = r.GetTrack(proj, i)
                if track then
                    local guid = r.GetTrackGUID(track)
                    if guid and guid ~= "" then
                        WriteProjExtState(proj, EXT_NAMESPACE, guid .. "::show_status", val)
                    end
                end
            end
        end

        if apply_items then
            local num_items = r.CountMediaItems(proj) or 0
            for i = 0, num_items - 1 do
                local item = r.GetMediaItem(proj, i)
                if item then
                    local item_guid = GetItemGUID(item)
                    if item_guid then
                        WriteProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "show_status"), val)
                    end
                end
            end
        end
    end
end

local function ApplyTabsToAll(apply_global, apply_project, apply_tracks, apply_items)
    local val = state.tabs_enabled and "true" or "false"
    local default_tabs_data = "1|1|Notes:"

    if apply_global then
        WriteExtState(EXT_NAMESPACE, "GLOBAL::tabs_enabled", val)
        if state.tabs_enabled then
            local existing = ReadExtState(EXT_NAMESPACE, "GLOBAL::tabs_data")
            if not existing or existing == "" then
                WriteExtState(EXT_NAMESPACE, "GLOBAL::tabs_data", default_tabs_data)
            end
        end
    end

    local proj = GetActiveProject()
    if proj then
        if apply_project then
            WriteProjExtState(proj, EXT_NAMESPACE, "PROJECT::tabs_enabled", val)
            if state.tabs_enabled then
                local existing = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::tabs_data")
                if not existing or existing == "" then
                    WriteProjExtState(proj, EXT_NAMESPACE, "PROJECT::tabs_data", default_tabs_data)
                end
            end
        end

        if apply_tracks then
            local master = r.GetMasterTrack(proj)
            if master then
                local mguid = r.GetTrackGUID(master)
                if mguid and mguid ~= "" then
                    WriteProjExtState(proj, EXT_NAMESPACE, mguid .. "::tabs_enabled", val)
                    if state.tabs_enabled then
                        local existing = ReadProjExtState(proj, EXT_NAMESPACE, mguid .. "::tabs_data")
                        if not existing or existing == "" then
                            WriteProjExtState(proj, EXT_NAMESPACE, mguid .. "::tabs_data", default_tabs_data)
                        end
                    end
                end
            end
            local num_tracks = r.CountTracks(proj) or 0
            for i = 0, num_tracks - 1 do
                local track = r.GetTrack(proj, i)
                if track then
                    local guid = r.GetTrackGUID(track)
                    if guid and guid ~= "" then
                        WriteProjExtState(proj, EXT_NAMESPACE, guid .. "::tabs_enabled", val)
                        if state.tabs_enabled then
                            local existing = ReadProjExtState(proj, EXT_NAMESPACE, guid .. "::tabs_data")
                            if not existing or existing == "" then
                                WriteProjExtState(proj, EXT_NAMESPACE, guid .. "::tabs_data", default_tabs_data)
                            end
                        end
                    end
                end
            end
        end

        if apply_items then
            local num_items = r.CountMediaItems(proj) or 0
            for i = 0, num_items - 1 do
                local item = r.GetMediaItem(proj, i)
                if item then
                    local item_guid = GetItemGUID(item)
                    if item_guid then
                        WriteProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "tabs_enabled"), val)
                        if state.tabs_enabled then
                            local existing = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "tabs_data"))
                            if not existing or existing == "" then
                                WriteProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "tabs_data"), default_tabs_data)
                            end
                        end
                    end
                end
            end
        end
    end
end

local function PackColorToU32(rf, gf, bf, af)
    local function clamp(v)
        if not v then return 1.0 end
        if v < 0 then return 0 end
        if v > 1 then return 1 end
        return v
    end

    rf, gf, bf, af = clamp(rf), clamp(gf), clamp(bf), clamp(af)

    if has_color_convert then
        return r.ImGui_ColorConvertDouble4ToU32(rf, gf, bf, af)
    end

    local r8 = math.floor(rf * 255 + 0.5)
    local g8 = math.floor(gf * 255 + 0.5)
    local b8 = math.floor(bf * 255 + 0.5)
    local a8 = math.floor(af * 255 + 0.5)
    return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
end

local function DistanceToLineSegment(px, py, x1, y1, x2, y2)
    -- Calculate distance from point (px, py) to line segment (x1,y1)-(x2,y2)
    local dx = x2 - x1
    local dy = y2 - y1
    local len_sq = dx * dx + dy * dy
    
    if len_sq == 0 then
        -- Line segment is a point
        local dpx = px - x1
        local dpy = py - y1
        return math.sqrt(dpx * dpx + dpy * dpy)
    end
    
    -- Project point onto line
    local t = ((px - x1) * dx + (py - y1) * dy) / len_sq
    t = math.max(0, math.min(1, t))  -- Clamp to segment
    
    -- Find closest point on segment
    local closest_x = x1 + t * dx
    local closest_y = y1 + t * dy
    
    -- Return distance to closest point
    local dpx = px - closest_x
    local dpy = py - closest_y
    return math.sqrt(dpx * dpx + dpy * dpy)
end

local function ComputeTrackColors(track)
    if not track then return nil end
    local native = r.GetTrackColor(track)
    if not native or native == 0 then return nil end
    local r8, g8, b8 = r.ColorFromNative(native)
    if not r8 then return nil end
    local rf, gf, bf = r8 / 255, g8 / 255, b8 / 255
    local function mix(comp, add)
        local value = 0.18 + comp * 0.72 + (add or 0)
        if value < 0 then value = 0 end
        if value > 1 then value = 1 end
        return value
    end
    local fill = PackColorToU32(mix(rf), mix(gf), mix(bf), 0.95)
    local hover = PackColorToU32(mix(rf, 0.05), mix(gf, 0.05), mix(bf, 0.05), 0.98)
    local border = PackColorToU32(mix(rf, 0.12), mix(gf, 0.12), mix(bf, 0.12), 1.0)
    return fill, hover, border
end

local function ComputeItemColors(item)
    if not item then
        return nil, nil, nil
    end
    
    local item_color = r.GetDisplayedMediaItemColor(item)
    local rf, gf, bf
    
    if item_color == 0 then
        local track = r.GetMediaItem_Track(item)
        if track then
            return ComputeTrackColors(track)
        else
            rf, gf, bf = 0.3, 0.3, 0.3
        end
    else
        rf = ((item_color >> 0) & 0xFF) / 255.0
        gf = ((item_color >> 8) & 0xFF) / 255.0 
        bf = ((item_color >> 16) & 0xFF) / 255.0
    end
    
    local function mix(c, amount)
        return math.max(0, math.min(1, c + amount))
    end
    local fill = PackColorToU32(mix(rf, 0.02), mix(gf, 0.02), mix(bf, 0.02), 0.95)
    local hover = PackColorToU32(mix(rf, 0.05), mix(gf, 0.05), mix(bf, 0.05), 0.98)
    local border = PackColorToU32(mix(rf, 0.12), mix(gf, 0.12), mix(bf, 0.12), 1.0)
    return fill, hover, border
end

local function ApplyTrackAppearance(track)
    if not track then
        state.track_bg_color = nil
        state.track_bg_color_hover = nil
        state.track_bg_color_border = nil
        return
    end
    local fill, hover, border = ComputeTrackColors(track)
    state.track_bg_color = fill
    state.track_bg_color_hover = hover
    state.track_bg_color_border = border
end

local function ApplyItemAppearance(item)
    if not item then
        state.track_bg_color = nil
        state.track_bg_color_hover = nil
        state.track_bg_color_border = nil
        return
    end
    local fill, hover, border = ComputeItemColors(item)
    state.track_bg_color = fill
    state.track_bg_color_hover = hover
    state.track_bg_color_border = border
end

local function SetNoTrackState(proj)
    state.current_proj = proj
    state.current_track = nil
    state.current_track_guid = nil
    state.track_name = nil
    state.track_number = nil
    state.can_edit = false
    state.text = ""
    state.dirty = false
    state.last_edit_time = 0
    state.bold_input_active = false
    state.text_align = "left"
    state.show_status = true
    state.window_width = 600
    state.window_height = 400
    state.window_size_needs_update = true
    state.strokes = {}
    ClearAllImages()
    ApplyTrackAppearance(nil)
    local editor = EnsureEditorState()
    editor.caret = 0
    editor.selection_start = 0
    editor.selection_end = 0
    editor.selection_anchor = 0
    editor.preferred_x = nil
    editor.scroll_to_caret = false
    editor.mouse_selecting = false
    editor.active = false
    editor.request_focus = false
end

local function LoadProjectState(proj)
    state.current_proj = proj
    state.current_track = nil
    state.current_track_guid = nil
    state.current_item = nil
    state.current_item_guid = nil
    state.track_name = "Project Notes"
    state.track_number = nil
    state.can_edit = true
    state.dirty = false
    state.last_edit_time = 0
    state.bold_input_active = false
    
    local stored = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::text")
    state.text = NormalizeLineEndings(stored or "")
    
    local stored_align = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::align")
    if stored_align ~= "left" and stored_align ~= "center" and stored_align ~= "right" then
        stored_align = "left"
    end
    state.text_align = stored_align
    
    local stored_color = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::text_color")
    if stored_color ~= "white" and stored_color ~= "black" then
        stored_color = "white"
    end
    state.text_color_mode = stored_color
    
    local stored_lc = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::line_colors")
    state.line_colors = DeserializeLineColors(stored_lc)
    
    local stored_font_size = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::font_size"))
    local stored_font_family = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::font_family")
    local min_font, max_font = NOTE_FONT_SIZE_MIN, NOTE_FONT_SIZE_MAX
    local default_font = 14
    local target_font = default_font
    if stored_font_size and stored_font_size >= min_font and stored_font_size <= max_font then
        target_font = math.floor(stored_font_size + 0.5)
    end
    local font_changed = false
    if target_font ~= state.font_size then
        state.font_size = target_font
        font_changed = true
    end
    if stored_font_family and stored_font_family ~= "" and stored_font_family ~= state.font_family then
        state.font_family = stored_font_family
        font_changed = true
    end
    if font_changed then
        BuildFont()
    end
    
    local stored_images = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::images")
    local stored_width = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::window_width"))
    local stored_height = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::window_height"))
    local stored_show_status = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::show_status")
    local stored_tabs_enabled = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::tabs_enabled")
    local stored_tabs_data = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::tabs_data")
    local stored_bg_color = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::bg_color")
    local stored_bg_brightness = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::bg_brightness")
    
    -- Load background color and brightness
    if stored_bg_color and stored_bg_color ~= "" then
        local parts = {}
        for num in stored_bg_color:gmatch("[^,]+") do
            table.insert(parts, tonumber(num) or 0)
        end
        if #parts >= 4 then
            state.project_bg_color = {r = parts[1], g = parts[2], b = parts[3], a = parts[4]}
        end
    else
        state.project_bg_color = nil
    end
    state.project_bg_brightness = tonumber(stored_bg_brightness) or 1.0

    local gdef = GetGlobalDefaults()
    
    -- Load tabs data (always load, even if tabs are disabled, to preserve them)
    if stored_tabs_enabled and stored_tabs_enabled ~= "" then
        state.tabs_enabled = stored_tabs_enabled == "true"
    else
        state.tabs_enabled = gdef.tabs_enabled
    end
    state.tabs = {}
    state.active_tab_index = 1
    state.strokes = {}
    
    if stored_tabs_data and stored_tabs_data ~= "" then
        local parts = {}
        for part in stored_tabs_data:gmatch("[^|]+") do
            table.insert(parts, part)
        end
        
        if #parts >= 2 then
            local tab_count = tonumber(parts[1]) or 0
            state.active_tab_index = tonumber(parts[2]) or 1
            
            for i = 3, #parts do
                local colon_pos = parts[i]:find(":")
                if colon_pos then
                    local name = parts[i]:sub(1, colon_pos - 1):gsub("::", ":"):gsub("||", "|")
                    local text = parts[i]:sub(colon_pos + 1):gsub("::", ":"):gsub("||", "|")
                    table.insert(state.tabs, {name = name, text = text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}})
                end
            end
            
            for idx = 1, #state.tabs do
                local tab_fs_key = "PROJECT::tab" .. idx .. "_font_size"
                local stored_tab_fs = ReadProjExtState(proj, EXT_NAMESPACE, tab_fs_key)
                if stored_tab_fs and stored_tab_fs ~= "" then
                    local fs = tonumber(stored_tab_fs)
                    if fs and fs >= 11 and fs <= 26 then
                        state.tabs[idx].font_size = math.floor(fs + 0.5)
                    end
                end

                local tab_lc_key = "PROJECT::tab" .. idx .. "_line_colors"
                local stored_tab_lc = ReadProjExtState(proj, EXT_NAMESPACE, tab_lc_key)
                state.tabs[idx].line_colors = DeserializeLineColors(stored_tab_lc)

                local tab_images_key = "PROJECT::tab" .. idx .. "_images"
                local stored_tab_images = ReadProjExtState(proj, EXT_NAMESPACE, tab_images_key)
                if stored_tab_images and stored_tab_images ~= "" then
                    state.tabs[idx].images = {}
                    for img_data in stored_tab_images:gmatch("[^|]+") do
                        local img_parts = {}
                        for part in img_data:gmatch("[^;]+") do
                            table.insert(img_parts, part)
                        end
                        if #img_parts >= 5 then
                            local img_id = tonumber(img_parts[1])
                            local img_path = img_parts[2]:gsub("::", ":")
                            local img_x = tonumber(img_parts[3]) or 0
                            local img_y = tonumber(img_parts[4]) or 0
                            local img_scale = tonumber(img_parts[5]) or 100
                            
                            local img_texture = nil
                            if r.ImGui_CreateImage then
                                img_texture = r.ImGui_CreateImage(img_path)
                            end
                            
                            if img_texture then
                                local img_w, img_h = r.ImGui_Image_GetSize(img_texture)
                                table.insert(state.tabs[idx].images, {
                                    id = img_id,
                                    path = img_path,
                                    texture = img_texture,
                                    width = img_w,
                                    height = img_h,
                                    pos_x = img_x,
                                    pos_y = img_y,
                                    scale = img_scale
                                })
                            end
                        end
                    end
                end
                
                local tab_strokes_key = "PROJECT::tab" .. idx .. "_strokes"
                local stored_tab_strokes = ReadProjExtState(proj, EXT_NAMESPACE, tab_strokes_key)
                if stored_tab_strokes and stored_tab_strokes ~= "" then
                    state.tabs[idx].strokes = {}
                    for stroke_data in stored_tab_strokes:gmatch("[^|]+") do
                        local stroke_parts = {}
                        for part in stroke_data:gmatch("[^;]+") do
                            table.insert(stroke_parts, part)
                        end
                        if #stroke_parts >= 2 then
                            local color_parts = {}
                            for num in stroke_parts[1]:gmatch("[^,]+") do
                                table.insert(color_parts, tonumber(num) or 1)
                            end
                            local thickness = tonumber(stroke_parts[2]) or 2
                            
                            local points = {}
                            for i = 3, #stroke_parts do
                                local coords = {}
                                for num in stroke_parts[i]:gmatch("[^,]+") do
                                    table.insert(coords, tonumber(num) or 0)
                                end
                                if #coords >= 2 then
                                    table.insert(points, {x = coords[1], y = coords[2]})
                                end
                            end
                            
                            if #points > 1 then
                                table.insert(state.tabs[idx].strokes, {
                                    color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                                    thickness = thickness,
                                    points = points
                                })
                            end
                        end
                    end
                end
            end
            
            if state.tabs_enabled and state.tabs[state.active_tab_index] then
                state.text = state.tabs[state.active_tab_index].text or ""
                state.images = state.tabs[state.active_tab_index].images or {}
                state.strokes = state.tabs[state.active_tab_index].strokes or {}
                state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                local tab_fs = state.tabs[state.active_tab_index].font_size
                if tab_fs and tab_fs ~= state.font_size then
                    state.font_size = tab_fs
                    font_changed = true
                end
            end
        end
    end
    
    if state.tabs_enabled and #state.tabs == 0 then
        state.tabs = {{name = "Notes", text = state.text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}}}
        state.active_tab_index = 1
    end
    
    local prev_width = state.window_width
    local prev_height = state.window_height
    if stored_width and stored_width >= 300 and stored_width <= 3000 then
        state.window_width = stored_width
    else
        state.window_width = gdef.window_width
    end
    if stored_height and stored_height >= 250 and stored_height <= 3000 then
        state.window_height = stored_height
    else
        state.window_height = gdef.window_height
    end
    if stored_show_status and stored_show_status ~= "" then
        state.show_status = (stored_show_status == "true")
    else
        state.show_status = gdef.show_status
    end
    
    if prev_width ~= state.window_width or prev_height ~= state.window_height then
        state.window_size_needs_update = true
    end
    
    if not state.tabs_enabled then
        LoadImagesFromString(stored_images)
        
        local stored_strokes = ReadProjExtState(proj, EXT_NAMESPACE, "PROJECT::strokes")
        if stored_strokes and stored_strokes ~= "" then
            state.strokes = {}
            for stroke_data in stored_strokes:gmatch("[^|]+") do
                local stroke_parts = {}
                for part in stroke_data:gmatch("[^;]+") do
                    table.insert(stroke_parts, part)
                end
                if #stroke_parts >= 2 then
                    local color_parts = {}
                    for num in stroke_parts[1]:gmatch("[^,]+") do
                        table.insert(color_parts, tonumber(num) or 1)
                    end
                    local thickness = tonumber(stroke_parts[2]) or 2
                    
                    local points = {}
                    for i = 3, #stroke_parts do
                        local coords = {}
                        for num in stroke_parts[i]:gmatch("[^,]+") do
                            table.insert(coords, tonumber(num) or 0)
                        end
                        if #coords >= 2 then
                            table.insert(points, {x = coords[1], y = coords[2]})
                        end
                    end
                    
                    if #points > 1 then
                        table.insert(state.strokes, {
                            color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                            thickness = thickness,
                            points = points
                        })
                    end
                end
            end
        end
    end
    
    -- Apply default appearance for project mode
    ApplyTrackAppearance(nil)
    
    ApplySharedStore()

    local editor = EnsureEditorState()
    editor.caret = #state.text
    editor.selection_start = #state.text
    editor.selection_end = #state.text
    editor.selection_anchor = #state.text
    editor.mouse_selecting = false
    editor.active = false
    editor.request_focus = true
end

local function LoadGlobalState()
    state.current_proj = nil
    state.current_track = nil
    state.current_track_guid = nil
    state.current_item = nil
    state.current_item_guid = nil
    state.track_name = "Global Notes"
    state.track_number = nil
    state.can_edit = true
    state.dirty = false
    state.last_edit_time = 0
    state.bold_input_active = false
    
    local stored = ReadExtState(EXT_NAMESPACE, "GLOBAL::text")
    state.text = NormalizeLineEndings(stored or "")
    
    local stored_align = ReadExtState(EXT_NAMESPACE, "GLOBAL::align")
    if stored_align ~= "left" and stored_align ~= "center" and stored_align ~= "right" then
        stored_align = "left"
    end
    state.text_align = stored_align
    
    local stored_color = ReadExtState(EXT_NAMESPACE, "GLOBAL::text_color")
    if stored_color ~= "white" and stored_color ~= "black" then
        stored_color = "white"
    end
    state.text_color_mode = stored_color
    
    local stored_lc = ReadExtState(EXT_NAMESPACE, "GLOBAL::line_colors")
    state.line_colors = DeserializeLineColors(stored_lc)
    
    local stored_font_size = tonumber(ReadExtState(EXT_NAMESPACE, "GLOBAL::font_size"))
    local stored_font_family = ReadExtState(EXT_NAMESPACE, "GLOBAL::font_family")
    local min_font, max_font = NOTE_FONT_SIZE_MIN, NOTE_FONT_SIZE_MAX
    local default_font = 14
    local target_font = default_font
    if stored_font_size and stored_font_size >= min_font and stored_font_size <= max_font then
        target_font = math.floor(stored_font_size + 0.5)
    end
    local font_changed = false
    if target_font ~= state.font_size then
        state.font_size = target_font
        font_changed = true
    end
    if stored_font_family and stored_font_family ~= "" and stored_font_family ~= state.font_family then
        state.font_family = stored_font_family
        font_changed = true
    end
    if font_changed then
        BuildFont()
    end
    
    local stored_images = ReadExtState(EXT_NAMESPACE, "GLOBAL::images")
    local stored_width = tonumber(ReadExtState(EXT_NAMESPACE, "GLOBAL::window_width"))
    local stored_height = tonumber(ReadExtState(EXT_NAMESPACE, "GLOBAL::window_height"))
    local stored_show_status = ReadExtState(EXT_NAMESPACE, "GLOBAL::show_status")
    local stored_tabs_enabled = ReadExtState(EXT_NAMESPACE, "GLOBAL::tabs_enabled")
    local stored_tabs_data = ReadExtState(EXT_NAMESPACE, "GLOBAL::tabs_data")
    local stored_bg_color = ReadExtState(EXT_NAMESPACE, "GLOBAL::bg_color")
    local stored_bg_brightness = ReadExtState(EXT_NAMESPACE, "GLOBAL::bg_brightness")
    
    -- Load background color and brightness
    if stored_bg_color and stored_bg_color ~= "" then
        local parts = {}
        for num in stored_bg_color:gmatch("[^,]+") do
            table.insert(parts, tonumber(num) or 0)
        end
        if #parts >= 4 then
            state.global_bg_color = {r = parts[1], g = parts[2], b = parts[3], a = parts[4]}
        end
    else
        state.global_bg_color = nil
    end
    state.global_bg_brightness = tonumber(stored_bg_brightness) or 1.0

    -- Load tabs data
    state.tabs_enabled = stored_tabs_enabled == "true"
    state.tabs = {}
    state.active_tab_index = 1
    state.strokes = {}
    
    if stored_tabs_data and stored_tabs_data ~= "" then
        local parts = {}
        for part in stored_tabs_data:gmatch("[^|]+") do
            table.insert(parts, part)
        end
        
        if #parts >= 2 then
            local tab_count = tonumber(parts[1]) or 0
            state.active_tab_index = tonumber(parts[2]) or 1
            
            for i = 3, #parts do
                local colon_pos = parts[i]:find(":")
                if colon_pos then
                    local name = parts[i]:sub(1, colon_pos - 1):gsub("::", ":"):gsub("||", "|")
                    local text = parts[i]:sub(colon_pos + 1):gsub("::", ":"):gsub("||", "|")
                    table.insert(state.tabs, {name = name, text = text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}})
                end
            end
            
            for idx = 1, #state.tabs do
                local tab_fs_key = "GLOBAL::tab" .. idx .. "_font_size"
                local stored_tab_fs = ReadExtState(EXT_NAMESPACE, tab_fs_key)
                if stored_tab_fs and stored_tab_fs ~= "" then
                    local fs = tonumber(stored_tab_fs)
                    if fs and fs >= 11 and fs <= 26 then
                        state.tabs[idx].font_size = math.floor(fs + 0.5)
                    end
                end

                local tab_lc_key = "GLOBAL::tab" .. idx .. "_line_colors"
                local stored_tab_lc = ReadExtState(EXT_NAMESPACE, tab_lc_key)
                state.tabs[idx].line_colors = DeserializeLineColors(stored_tab_lc)

                local tab_images_key = "GLOBAL::tab" .. idx .. "_images"
                local stored_tab_images = ReadExtState(EXT_NAMESPACE, tab_images_key)
                if stored_tab_images and stored_tab_images ~= "" then
                    state.tabs[idx].images = {}
                    for img_data in stored_tab_images:gmatch("[^|]+") do
                        local img_parts = {}
                        for part in img_data:gmatch("[^;]+") do
                            table.insert(img_parts, part)
                        end
                        if #img_parts >= 5 then
                            local img_id = tonumber(img_parts[1])
                            local img_path = img_parts[2]:gsub("::", ":")
                            local img_x = tonumber(img_parts[3]) or 0
                            local img_y = tonumber(img_parts[4]) or 0
                            local img_scale = tonumber(img_parts[5]) or 100
                            
                            local img_texture = nil
                            if r.ImGui_CreateImage then
                                img_texture = r.ImGui_CreateImage(img_path)
                            end
                            
                            if img_texture then
                                local img_w, img_h = r.ImGui_Image_GetSize(img_texture)
                                table.insert(state.tabs[idx].images, {
                                    id = img_id,
                                    path = img_path,
                                    texture = img_texture,
                                    width = img_w,
                                    height = img_h,
                                    pos_x = img_x,
                                    pos_y = img_y,
                                    scale = img_scale
                                })
                            end
                        end
                    end
                end
                
                local tab_strokes_key = "GLOBAL::tab" .. idx .. "_strokes"
                local stored_tab_strokes = ReadExtState(EXT_NAMESPACE, tab_strokes_key)
                if stored_tab_strokes and stored_tab_strokes ~= "" then
                    state.tabs[idx].strokes = {}
                    for stroke_data in stored_tab_strokes:gmatch("[^|]+") do
                        local stroke_parts = {}
                        for part in stroke_data:gmatch("[^;]+") do
                            table.insert(stroke_parts, part)
                        end
                        if #stroke_parts >= 2 then
                            local color_parts = {}
                            for num in stroke_parts[1]:gmatch("[^,]+") do
                                table.insert(color_parts, tonumber(num) or 1)
                            end
                            local thickness = tonumber(stroke_parts[2]) or 2
                            
                            local points = {}
                            for i = 3, #stroke_parts do
                                local coords = {}
                                for num in stroke_parts[i]:gmatch("[^,]+") do
                                    table.insert(coords, tonumber(num) or 0)
                                end
                                if #coords >= 2 then
                                    table.insert(points, {x = coords[1], y = coords[2]})
                                end
                            end
                            
                            if #points > 1 then
                                table.insert(state.tabs[idx].strokes, {
                                    color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                                    thickness = thickness,
                                    points = points
                                })
                            end
                        end
                    end
                end
            end
            
            if state.tabs_enabled and state.tabs[state.active_tab_index] then
                state.text = state.tabs[state.active_tab_index].text or ""
                state.images = state.tabs[state.active_tab_index].images or {}
                state.strokes = state.tabs[state.active_tab_index].strokes or {}
                state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                local tab_fs = state.tabs[state.active_tab_index].font_size
                if tab_fs and tab_fs ~= state.font_size then
                    state.font_size = tab_fs
                    font_changed = true
                end
            end
        end
    end
    
    local prev_width = state.window_width
    local prev_height = state.window_height
    if stored_width and stored_width >= 300 and stored_width <= 3000 then
        state.window_width = stored_width
    else
        state.window_width = 600
    end
    if stored_height and stored_height >= 250 and stored_height <= 3000 then
        state.window_height = stored_height
    else
        state.window_height = 400
    end
    if stored_show_status then
        state.show_status = (stored_show_status == "true")
    else
        state.show_status = true
    end
    
    if prev_width ~= state.window_width or prev_height ~= state.window_height then
        state.window_size_needs_update = true
    end
    
    if not state.tabs_enabled then
        LoadImagesFromString(stored_images)
        
        local stored_strokes = ReadExtState(EXT_NAMESPACE, "GLOBAL::strokes")
        if stored_strokes and stored_strokes ~= "" then
            state.strokes = {}
            for stroke_data in stored_strokes:gmatch("[^|]+") do
                local stroke_parts = {}
                for part in stroke_data:gmatch("[^;]+") do
                    table.insert(stroke_parts, part)
                end
                if #stroke_parts >= 2 then
                    local color_parts = {}
                    for num in stroke_parts[1]:gmatch("[^,]+") do
                        table.insert(color_parts, tonumber(num) or 1)
                    end
                    local thickness = tonumber(stroke_parts[2]) or 2
                    
                    local points = {}
                    for i = 3, #stroke_parts do
                        local coords = {}
                        for num in stroke_parts[i]:gmatch("[^,]+") do
                            table.insert(coords, tonumber(num) or 0)
                        end
                        if #coords >= 2 then
                            table.insert(points, {x = coords[1], y = coords[2]})
                        end
                    end
                    
                    if #points > 1 then
                        table.insert(state.strokes, {
                            color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                            thickness = thickness,
                            points = points
                        })
                    end
                end
            end
        end
    end
    
    -- Apply default appearance for global mode
    ApplyTrackAppearance(nil)
    
    ApplySharedStore()

    local editor = EnsureEditorState()
    editor.caret = #state.text
    editor.selection_start = #state.text
    editor.selection_end = #state.text
    editor.selection_anchor = #state.text
    editor.mouse_selecting = false
    editor.active = false
    editor.request_focus = true
end

local function LoadTrackState(proj, track, track_guid)
    state.current_proj = proj
    state.current_track = track
    state.current_track_guid = track_guid
    state.can_edit = track ~= nil
    state.dirty = false
    state.last_edit_time = 0
    state.bold_input_active = false

    if not track or not track_guid then
        SetNoTrackState(proj)
        return
    end

    local stored = ReadProjExtState(proj, EXT_NAMESPACE, track_guid)
    state.text = NormalizeLineEndings(stored or "")
    local stored_align = ReadProjExtState(proj, EXT_NAMESPACE, MakeTrackAlignKey(track_guid))
    if stored_align ~= "left" and stored_align ~= "center" and stored_align ~= "right" then
        stored_align = "left"
    end
    state.text_align = stored_align
    
    local color_key = tostring(track_guid) .. "::text_color"
    local stored_color = ReadProjExtState(proj, EXT_NAMESPACE, color_key)
    if stored_color ~= "white" and stored_color ~= "black" then
        stored_color = "white"
    end
    state.text_color_mode = stored_color
    local lc_key = tostring(track_guid) .. "::line_colors"
    state.line_colors = DeserializeLineColors(ReadProjExtState(proj, EXT_NAMESPACE, lc_key))
    local font_size_key = tostring(track_guid) .. "::font_size"
    local stored_font_size = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, font_size_key))
    local font_family_key = tostring(track_guid) .. "::font_family"
    local stored_font_family = ReadProjExtState(proj, EXT_NAMESPACE, font_family_key)
    local min_font, max_font = NOTE_FONT_SIZE_MIN, NOTE_FONT_SIZE_MAX
    local default_font = 14
    local target_font = default_font
    if stored_font_size and stored_font_size >= min_font and stored_font_size <= max_font then
        target_font = math.floor(stored_font_size + 0.5)
    end
    local font_changed = false
    if target_font ~= state.font_size then
        state.font_size = target_font
        font_changed = true
    end
    if stored_font_family and stored_font_family ~= "" and stored_font_family ~= state.font_family then
        state.font_family = stored_font_family
        font_changed = true
    end
    if font_changed then
        BuildFont()
    end
    
    local images_key = tostring(track_guid) .. "::images"
    local stored_images = ReadProjExtState(proj, EXT_NAMESPACE, images_key)
    local window_width_key = tostring(track_guid) .. "::window_width"
    local window_height_key = tostring(track_guid) .. "::window_height"
    local stored_width = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, window_width_key))
    local stored_height = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, window_height_key))
    local show_status_key = tostring(track_guid) .. "::show_status"
    local stored_show_status = ReadProjExtState(proj, EXT_NAMESPACE, show_status_key)
    local tabs_enabled_key = tostring(track_guid) .. "::tabs_enabled"
    local stored_tabs_enabled = ReadProjExtState(proj, EXT_NAMESPACE, tabs_enabled_key)
    local tabs_data_key = tostring(track_guid) .. "::tabs_data"
    local stored_tabs_data = ReadProjExtState(proj, EXT_NAMESPACE, tabs_data_key)
    
    local gdef = GetGlobalDefaults()

    if stored_tabs_enabled and stored_tabs_enabled ~= "" then
        state.tabs_enabled = stored_tabs_enabled == "true"
    else
        state.tabs_enabled = gdef.tabs_enabled
    end
    state.tabs = {}
    state.active_tab_index = 1
    state.strokes = {}  -- Reset strokes
    
    if stored_tabs_data and stored_tabs_data ~= "" then
        -- Format: tab_count|active_index|tab1_name:tab1_text|tab2_name:tab2_text|...
        local parts = {}
        for part in stored_tabs_data:gmatch("[^|]+") do
            table.insert(parts, part)
        end
        
        if #parts >= 2 then
            local tab_count = tonumber(parts[1]) or 0
            state.active_tab_index = tonumber(parts[2]) or 1
            
            for i = 3, #parts do
                local colon_pos = parts[i]:find(":")
                if colon_pos then
                    local name = parts[i]:sub(1, colon_pos - 1):gsub("::", ":"):gsub("||", "|")
                    local text = parts[i]:sub(colon_pos + 1):gsub("::", ":"):gsub("||", "|")
                    table.insert(state.tabs, {name = name, text = text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}})
                end
            end
            
            for idx = 1, #state.tabs do
                local tab_fs_key = tostring(track_guid) .. "::tab" .. idx .. "_font_size"
                local stored_tab_fs = ReadProjExtState(proj, EXT_NAMESPACE, tab_fs_key)
                if stored_tab_fs and stored_tab_fs ~= "" then
                    local fs = tonumber(stored_tab_fs)
                    if fs and fs >= 11 and fs <= 26 then
                        state.tabs[idx].font_size = math.floor(fs + 0.5)
                    end
                end

                local tab_lc_key = tostring(track_guid) .. "::tab" .. idx .. "_line_colors"
                state.tabs[idx].line_colors = DeserializeLineColors(ReadProjExtState(proj, EXT_NAMESPACE, tab_lc_key))

                local tab_images_key = tostring(track_guid) .. "::tab" .. idx .. "_images"
                local stored_tab_images = ReadProjExtState(proj, EXT_NAMESPACE, tab_images_key)
                if stored_tab_images and stored_tab_images ~= "" then
                    state.tabs[idx].images = {}
                    for img_data in stored_tab_images:gmatch("[^|]+") do
                        local parts = {}
                        for part in img_data:gmatch("[^;]+") do
                            table.insert(parts, part)
                        end
                        if #parts >= 5 then
                            local img_id = tonumber(parts[1])
                            local img_path = parts[2]:gsub("::", ":")
                            local img_x = tonumber(parts[3]) or 0
                            local img_y = tonumber(parts[4]) or 0
                            local img_scale = tonumber(parts[5]) or 100
                            
                            local img_texture = nil
                            if r.ImGui_CreateImage then
                                img_texture = r.ImGui_CreateImage(img_path)
                            end
                            
                            if img_texture then
                                local img_w, img_h = r.ImGui_Image_GetSize(img_texture)
                                table.insert(state.tabs[idx].images, {
                                    id = img_id,
                                    path = img_path,
                                    texture = img_texture,
                                    width = img_w,
                                    height = img_h,
                                    pos_x = img_x,
                                    pos_y = img_y,
                                    scale = img_scale
                                })
                            end
                        end
                    end
                end
                
                -- Load strokes for each tab
                local tab_strokes_key = tostring(track_guid) .. "::tab" .. idx .. "_strokes"
                local stored_tab_strokes = ReadProjExtState(proj, EXT_NAMESPACE, tab_strokes_key)
                if stored_tab_strokes and stored_tab_strokes ~= "" then
                    state.tabs[idx].strokes = {}
                    for stroke_data in stored_tab_strokes:gmatch("[^|]+") do
                        local parts = {}
                        for part in stroke_data:gmatch("[^;]+") do
                            table.insert(parts, part)
                        end
                        if #parts >= 2 then
                            -- Parse color (r,g,b,a)
                            local color_parts = {}
                            for num in parts[1]:gmatch("[^,]+") do
                                table.insert(color_parts, tonumber(num) or 1)
                            end
                            local thickness = tonumber(parts[2]) or 2
                            
                            -- Parse points
                            local points = {}
                            for i = 3, #parts do
                                local coords = {}
                                for num in parts[i]:gmatch("[^,]+") do
                                    table.insert(coords, tonumber(num) or 0)
                                end
                                if #coords >= 2 then
                                    table.insert(points, {x = coords[1], y = coords[2]})
                                end
                            end
                            
                            if #points > 1 then
                                table.insert(state.tabs[idx].strokes, {
                                    color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                                    thickness = thickness,
                                    points = points
                                })
                            end
                        end
                    end
                end
            end
            
            -- Load the active tab's text, images and strokes
            if state.tabs_enabled and state.tabs[state.active_tab_index] then
                state.text = state.tabs[state.active_tab_index].text or ""
                state.images = state.tabs[state.active_tab_index].images or {}
                state.strokes = state.tabs[state.active_tab_index].strokes or {}
                state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                local tab_fs = state.tabs[state.active_tab_index].font_size
                if tab_fs and tab_fs ~= state.font_size then
                    state.font_size = tab_fs
                    font_changed = true
                end
            end
        end
    end
    
    if state.tabs_enabled and #state.tabs == 0 then
        state.tabs = {{name = "Notes", text = state.text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}}}
        state.active_tab_index = 1
    end
    
    local prev_width = state.window_width
    local prev_height = state.window_height
    if stored_width and stored_width >= 300 and stored_width <= 3000 then
        state.window_width = stored_width
    else
        state.window_width = gdef.window_width
    end
    if stored_height and stored_height >= 250 and stored_height <= 3000 then
        state.window_height = stored_height
    else
        state.window_height = gdef.window_height
    end
    if prev_width ~= state.window_width or prev_height ~= state.window_height then
        state.window_size_needs_update = true
    end
    if stored_show_status and stored_show_status ~= "" then
        state.show_status = (stored_show_status == "true")
    else
        state.show_status = gdef.show_status
    end
    
    if not state.tabs_enabled then
        LoadImagesFromString(stored_images)
        
        local strokes_key = tostring(track_guid) .. "::strokes"
        local stored_strokes = ReadProjExtState(proj, EXT_NAMESPACE, strokes_key)
        if stored_strokes and stored_strokes ~= "" then
            state.strokes = {}
            for stroke_data in stored_strokes:gmatch("[^|]+") do
                local stroke_parts = {}
                for part in stroke_data:gmatch("[^;]+") do
                    table.insert(stroke_parts, part)
                end
                if #stroke_parts >= 2 then
                    local color_parts = {}
                    for num in stroke_parts[1]:gmatch("[^,]+") do
                        table.insert(color_parts, tonumber(num) or 1)
                    end
                    local thickness = tonumber(stroke_parts[2]) or 2
                    
                    local points = {}
                    for i = 3, #stroke_parts do
                        local coords = {}
                        for num in stroke_parts[i]:gmatch("[^,]+") do
                            table.insert(coords, tonumber(num) or 0)
                        end
                        if #coords >= 2 then
                            table.insert(points, {x = coords[1], y = coords[2]})
                        end
                    end
                    
                    if #points > 1 then
                        table.insert(state.strokes, {
                            color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                            thickness = thickness,
                            points = points
                        })
                    end
                end
            end
        end
    end

    local _, name = r.GetTrackName(track, "")
    local number = tonumber(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) or 0
    if not name or name == "" then
        if number > 0 then
            name = string.format("Track %d", math.floor(number + 0.5))
        else
            name = "Track"
        end
    end
    state.track_name = name
    state.track_number = number
    ApplyTrackAppearance(track)

    ApplySharedStore()

    local editor = EnsureEditorState()
    editor.caret = #state.text
    editor.selection_start = editor.caret
    editor.selection_end = editor.caret
    editor.selection_anchor = editor.caret
    editor.preferred_x = nil
    editor.scroll_to_caret = false
    editor.mouse_selecting = false
    editor.active = true
    editor.request_focus = true
end

local function LoadItemState(proj, item, item_guid)
    state.current_proj = proj
    state.current_item = item
    state.current_item_guid = item_guid
    state.current_track = nil
    state.current_track_guid = nil
    state.can_edit = item ~= nil
    state.dirty = false
    state.last_edit_time = 0
    state.bold_input_active = false

    if not item or not item_guid then
        SetNoTrackState(proj)
        return
    end

    local stored = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "text"))
    state.text = NormalizeLineEndings(stored or "")
    
    local stored_align = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "align"))
    if stored_align ~= "left" and stored_align ~= "center" and stored_align ~= "right" then
        stored_align = "left"
    end
    state.text_align = stored_align
    
    local stored_color = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "text_color"))
    if stored_color ~= "white" and stored_color ~= "black" then
        stored_color = "white"
    end
    state.text_color_mode = stored_color
    
    state.line_colors = DeserializeLineColors(ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "line_colors")))
    
    local stored_font_size = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "font_size")))
    local stored_font_family = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "font_family"))
    local min_font, max_font = NOTE_FONT_SIZE_MIN, NOTE_FONT_SIZE_MAX
    local default_font = 14
    local target_font = default_font
    if stored_font_size and stored_font_size >= min_font and stored_font_size <= max_font then
        target_font = math.floor(stored_font_size + 0.5)
    end
    local font_changed = false
    if target_font ~= state.font_size then
        state.font_size = target_font
        font_changed = true
    end
    if stored_font_family and stored_font_family ~= "" and stored_font_family ~= state.font_family then
        state.font_family = stored_font_family
        font_changed = true
    end
    if font_changed then
        BuildFont()
    end
    
    local stored_images = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "images"))
    local stored_width = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "window_width")))
    local stored_height = tonumber(ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "window_height")))
    local stored_show_status = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "show_status"))
    local stored_tabs_enabled = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "tabs_enabled"))
    local stored_tabs_data = ReadProjExtState(proj, EXT_NAMESPACE, MakeItemKey(item_guid, "tabs_data"))
    
    local gdef = GetGlobalDefaults()
    
    local prev_width = state.window_width
    local prev_height = state.window_height
    
    state.window_width = (stored_width and stored_width >= 300 and stored_width <= 3000) and stored_width or gdef.window_width
    state.window_height = (stored_height and stored_height >= 250 and stored_height <= 3000) and stored_height or gdef.window_height
    state.show_status = (stored_show_status == nil or stored_show_status == "") and gdef.show_status or (stored_show_status == "true")
    
    if stored_tabs_enabled and stored_tabs_enabled ~= "" then
        state.tabs_enabled = stored_tabs_enabled == "true"
    else
        state.tabs_enabled = gdef.tabs_enabled
    end
    state.tabs = {}
    state.active_tab_index = 1
    state.strokes = {}  -- Reset strokes
    
    if stored_tabs_data and stored_tabs_data ~= "" then
        local parts = {}
        for part in stored_tabs_data:gmatch("[^|]+") do
            table.insert(parts, part)
        end
        
        if #parts >= 2 then
            local tab_count = tonumber(parts[1]) or 0
            state.active_tab_index = tonumber(parts[2]) or 1
            
            for i = 3, #parts do
                local colon_pos = parts[i]:find(":")
                if colon_pos then
                    local name = parts[i]:sub(1, colon_pos - 1):gsub("::", ":"):gsub("||", "|")
                    local text = parts[i]:sub(colon_pos + 1):gsub("::", ":"):gsub("||", "|")
                    table.insert(state.tabs, {name = name, text = text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}})
                end
            end
            
            for idx = 1, #state.tabs do
                local tab_fs_key = MakeItemKey(item_guid, "tab" .. idx .. "_font_size")
                local stored_tab_fs = ReadProjExtState(proj, EXT_NAMESPACE, tab_fs_key)
                if stored_tab_fs and stored_tab_fs ~= "" then
                    local fs = tonumber(stored_tab_fs)
                    if fs and fs >= 11 and fs <= 26 then
                        state.tabs[idx].font_size = math.floor(fs + 0.5)
                    end
                end

                local tab_lc_key = MakeItemKey(item_guid, "tab" .. idx .. "_line_colors")
                state.tabs[idx].line_colors = DeserializeLineColors(ReadProjExtState(proj, EXT_NAMESPACE, tab_lc_key))

                local tab_images_key = MakeItemKey(item_guid, "tab" .. idx .. "_images")
                local stored_tab_images = ReadProjExtState(proj, EXT_NAMESPACE, tab_images_key)
                if stored_tab_images and stored_tab_images ~= "" then
                    state.tabs[idx].images = {}
                    for img_data in stored_tab_images:gmatch("[^|]+") do
                        local img_parts = {}
                        for part in img_data:gmatch("[^;]+") do
                            table.insert(img_parts, part)
                        end
                        if #img_parts >= 5 then
                            local img_id = tonumber(img_parts[1])
                            local img_path = img_parts[2]:gsub("::", ":")
                            local img_x = tonumber(img_parts[3]) or 0
                            local img_y = tonumber(img_parts[4]) or 0
                            local img_scale = tonumber(img_parts[5]) or 100
                            
                            local img_texture = nil
                            if r.ImGui_CreateImage then
                                img_texture = r.ImGui_CreateImage(img_path)
                            end
                            
                            if img_texture then
                                local img_w, img_h = r.ImGui_Image_GetSize(img_texture)
                                table.insert(state.tabs[idx].images, {
                                    id = img_id,
                                    path = img_path,
                                    texture = img_texture,
                                    width = img_w,
                                    height = img_h,
                                    pos_x = img_x,
                                    pos_y = img_y,
                                    scale = img_scale
                                })
                            end
                        end
                    end
                end
                
                -- Load strokes for each tab
                local tab_strokes_key = MakeItemKey(item_guid, "tab" .. idx .. "_strokes")
                local stored_tab_strokes = ReadProjExtState(proj, EXT_NAMESPACE, tab_strokes_key)
                if stored_tab_strokes and stored_tab_strokes ~= "" then
                    state.tabs[idx].strokes = {}
                    for stroke_data in stored_tab_strokes:gmatch("[^|]+") do
                        local parts = {}
                        for part in stroke_data:gmatch("[^;]+") do
                            table.insert(parts, part)
                        end
                        if #parts >= 2 then
                            -- Parse color (r,g,b,a)
                            local color_parts = {}
                            for num in parts[1]:gmatch("[^,]+") do
                                table.insert(color_parts, tonumber(num) or 1)
                            end
                            local thickness = tonumber(parts[2]) or 2
                            
                            -- Parse points
                            local points = {}
                            for i = 3, #parts do
                                local coords = {}
                                for num in parts[i]:gmatch("[^,]+") do
                                    table.insert(coords, tonumber(num) or 0)
                                end
                                if #coords >= 2 then
                                    table.insert(points, {x = coords[1], y = coords[2]})
                                end
                            end
                            
                            if #points > 1 then
                                table.insert(state.tabs[idx].strokes, {
                                    color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                                    thickness = thickness,
                                    points = points
                                })
                            end
                        end
                    end
                end
            end
            
            if state.tabs_enabled and state.tabs[state.active_tab_index] then
                state.text = state.tabs[state.active_tab_index].text or ""
                state.images = state.tabs[state.active_tab_index].images or {}
                state.strokes = state.tabs[state.active_tab_index].strokes or {}
                state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                local tab_fs = state.tabs[state.active_tab_index].font_size
                if tab_fs and tab_fs ~= state.font_size then
                    state.font_size = tab_fs
                    font_changed = true
                end
            end
        end
    end
    
    if state.tabs_enabled and #state.tabs == 0 then
        state.tabs = {{name = "Notes", text = state.text, images = {}, strokes = {}, font_size = state.font_size, line_colors = {}}}
        state.active_tab_index = 1
    end
    
    if prev_width ~= state.window_width or prev_height ~= state.window_height then
        state.window_size_needs_update = true
    end
    
    if not state.tabs_enabled then
        LoadImagesFromString(stored_images)
        
        local strokes_key = MakeItemKey(item_guid, "strokes")
        local stored_strokes = ReadProjExtState(proj, EXT_NAMESPACE, strokes_key)
        if stored_strokes and stored_strokes ~= "" then
            state.strokes = {}
            for stroke_data in stored_strokes:gmatch("[^|]+") do
                local stroke_parts = {}
                for part in stroke_data:gmatch("[^;]+") do
                    table.insert(stroke_parts, part)
                end
                if #stroke_parts >= 2 then
                    local color_parts = {}
                    for num in stroke_parts[1]:gmatch("[^,]+") do
                        table.insert(color_parts, tonumber(num) or 1)
                    end
                    local thickness = tonumber(stroke_parts[2]) or 2
                    
                    local points = {}
                    for i = 3, #stroke_parts do
                        local coords = {}
                        for num in stroke_parts[i]:gmatch("[^,]+") do
                            table.insert(coords, tonumber(num) or 0)
                        end
                        if #coords >= 2 then
                            table.insert(points, {x = coords[1], y = coords[2]})
                        end
                    end
                    
                    if #points > 1 then
                        table.insert(state.strokes, {
                            color = {r = color_parts[1] or 1, g = color_parts[2] or 0, b = color_parts[3] or 0, a = color_parts[4] or 1},
                            thickness = thickness,
                            points = points
                        })
                    end
                end
            end
        end
    end

    if item then
        local track = r.GetMediaItem_Track(item)
        if track then
            local _, track_name = r.GetTrackName(track, "")
            local track_number = tonumber(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) or 0
            local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
            local length = r.GetMediaItemInfo_Value(item, "D_LENGTH")

            local item_name = "Item"
            local take = r.GetActiveTake(item)
            if take then
                local _, take_name = r.GetTakeName(take)
                if take_name and take_name ~= "" then
                    item_name = take_name
                else
                    local source = r.GetMediaItemTake_Source(take)
                    if source then
                        local filename = r.GetMediaSourceFileName(source, "")
                        if filename and filename ~= "" then
                            item_name = filename:match("([^/\\]+)$") or filename
                        end
                    end
                end
            end
            
            state.track_name = string.format("%s (Track %d: %s) - Pos: %.2fs", item_name, track_number, track_name or "Unnamed", pos)
            state.track_number = track_number
            ApplyItemAppearance(item)
        end
    end

    ApplySharedStore()

    local editor = EnsureEditorState()
    editor.caret = #state.text
    editor.selection_start = #state.text
    editor.selection_end = #state.text
    editor.selection_anchor = #state.text
    editor.mouse_selecting = false
    editor.active = false
    editor.request_focus = true
end

local function UpdateActiveItemContext(force)
    local proj = GetActiveProject()
    local item = GetFirstSelectedItem(proj)
    local item_guid = item and GetItemGUID(item) or nil

    local proj_changed = proj ~= state.current_proj
    local guid_changed = item_guid ~= state.current_item_guid

    if force or proj_changed or guid_changed then
        if not force and state.can_edit and state.current_proj and (state.current_track_guid or state.current_item_guid) then
            SaveNotebook()
        end
        if item then
            LoadItemState(proj, item, item_guid)
        else
            SetNoTrackState(proj)
        end
    end
end

local function UpdateActiveProjectContext(force)
    local proj = GetActiveProject()
    local proj_changed = proj ~= state.current_proj

    if force or proj_changed then
        if not force and state.can_edit and state.current_proj then
            SaveNotebook()
        end
        LoadProjectState(proj)
    end
end

local function UpdateActiveGlobalContext(force)
    -- Global state never changes (always the same across all projects)
    -- We need to check if we're actually already showing global content
    -- by verifying that the GUIDs were cleared by LoadGlobalState
    local was_global_loaded = (state.current_track_guid == nil and 
                                state.current_item_guid == nil and 
                                state.track_name == "Global Notes")
    
    if force or not was_global_loaded then
        if not force and state.can_edit and state.current_proj then
            SaveNotebook()
        end
        LoadGlobalState()
    end
end

UpdateActiveTrackContext = function(force)
    local proj = GetActiveProject()
    local track = GetFirstSelectedTrack(proj)
    local track_guid = track and r.GetTrackGUID(track) or nil

    local proj_changed = proj ~= state.current_proj
    local guid_changed = track_guid ~= state.current_track_guid

    if force or proj_changed or guid_changed then
        if not force and state.can_edit and state.current_proj and (state.current_track_guid or state.current_item_guid) then
            SaveNotebook()
        end
        if track then
            LoadTrackState(proj, track, track_guid)
        else
            SetNoTrackState(proj)
        end
    end
end

UpdateActiveContext = function(force)
    if force then
        state.undo_stack = {}
        state.redo_stack = {}
    end
    if state.mode == "item" then
        UpdateActiveItemContext(force)
    elseif state.mode == "project" then
        UpdateActiveProjectContext(force)
    elseif state.mode == "global" then
        UpdateActiveGlobalContext(force)
    else
        UpdateActiveTrackContext(force)
    end
end

local EditorConstants = {
    padding_x = 14,
    padding_y = 10,
    caret_width = 1.6,
    blink_interval = 0.55,
    scroll_margin = 4,
}

local StatusBarConstants = {
    height = 26,
}

local FONT_SIZE_MIN = 6
local FONT_SIZE_MAX = 96
local FONT_SIZE_STEP = 2
local EDITOR_BASELINE_RATIO = 0.8

local function ClampFontSize(size)
    size = tonumber(size) or 14
    if size < FONT_SIZE_MIN then return FONT_SIZE_MIN end
    if size > FONT_SIZE_MAX then return FONT_SIZE_MAX end
    return math.floor(size + 0.5)
end

local function ResolveColorU32(color_idx)
    if has_get_color_u32 then
        return r.ImGui_GetColorU32(ctx, color_idx)
    end

    if has_style_color then
        local cr, cg, cb, ca = r.ImGui_GetStyleColor(ctx, color_idx)
        if cr then
            return PackColorToU32(cr, cg, cb, ca)
        end
    end

    if has_style_color_vec4 then
        local cr, cg, cb, ca = r.ImGui_GetStyleColorVec4(ctx, color_idx)
        if cr then
            return PackColorToU32(cr, cg, cb, ca)
        end
    end

    local get_color = r.ImGui_GetColor
    if type(get_color) == "function" then
        local value = get_color(ctx, color_idx)
        if type(value) == "number" then
            return value
        end
    end

    return PackColorToU32(1, 1, 1, 1)
end

local function GetEditorTextColor()
    -- A colour picked for this tab wins. Without one the black/white mode this
    -- script has always had still decides, so notes made before the picker
    -- existed look exactly as they did.
    if state.tab_text_color then return state.tab_text_color end
    if state.text_color_mode == "white" then
        return PackColorToU32(1, 1, 1, 1)
    elseif state.text_color_mode == "black" then
        return PackColorToU32(0, 0, 0, 1)
    end

    return ResolveColorU32(r.ImGui_Col_Text())
end

local TEXT_COLOR_PRESETS = {
    {name = "White",  hex = 0xFFFFFFFF},
    {name = "Black",  hex = 0x000000FF},
    {name = "Red",    hex = 0xFF4444FF},
    {name = "Orange", hex = 0xFF9933FF},
    {name = "Yellow", hex = 0xFFDD33FF},
    {name = "Green",  hex = 0x44CC66FF},
    {name = "Cyan",   hex = 0x44BBDDFF},
    {name = "Blue",   hex = 0x5588EEFF},
    {name = "Purple", hex = 0xAA55DDFF},
    {name = "Pink",   hex = 0xFF66AAFF},
    {name = "Gray",   hex = 0x999999FF},
    {name = "Brown",  hex = 0xAA7744FF},
}

local function GetSourceLineFromByte(text, byte_pos)
    if byte_pos <= 0 then return 1 end
    local count = 1
    for i = 1, math.min(byte_pos, #text) do
        if text:byte(i) == 10 then count = count + 1 end
    end
    return count
end

local function GetSourceLineFromCaret(text, caret)
    return GetSourceLineFromByte(text, caret)
end

local function ShiftLineColors(line_colors, from_line, delta)
    if not line_colors or delta == 0 then return end
    local new_colors = {}
    for line_idx, color in pairs(line_colors) do
        if line_idx >= from_line then
            local new_idx = line_idx + delta
            if new_idx >= 1 then
                new_colors[new_idx] = color
            end
        else
            new_colors[line_idx] = color
        end
    end
    for k in pairs(line_colors) do line_colors[k] = nil end
    for k, v in pairs(new_colors) do line_colors[k] = v end
end

local function ApplyAlpha(color_u32, alpha)
    if not color_u32 then return nil end
    local clamped = alpha
    if clamped == nil then clamped = 1 end
    if clamped < 0 then clamped = 0 end
    if clamped > 1 then clamped = 1 end
    local r8 = (color_u32 >> 24) & 0xFF
    local g8 = (color_u32 >> 16) & 0xFF
    local b8 = (color_u32 >> 8) & 0xFF
    local a8 = math.floor(clamped * 255 + 0.5)
    return (r8 << 24) | (g8 << 16) | (b8 << 8) | a8
end

local function ClampToText(pos)
    if not pos then return 0 end
    if pos < 0 then return 0 end
    local max_len = #state.text
    if pos > max_len then return max_len end
    return pos
end

local function NormalizeSelection(editor)
    if not editor then return end
    local caret = ClampToText(editor.caret or 0)
    editor.caret = caret
    editor.selection_start = ClampToText(editor.selection_start or caret)
    editor.selection_end = ClampToText(editor.selection_end or caret)
    editor.selection_anchor = ClampToText(editor.selection_anchor or caret)
end

local function HasSelection(editor)
    return editor and editor.selection_start and editor.selection_end and editor.selection_start ~= editor.selection_end
end

local function GetSelectionRange(editor)
    if not HasSelection(editor) then return nil end
    local start_pos = editor.selection_start or 0
    local end_pos = editor.selection_end or start_pos
    if end_pos < start_pos then
        start_pos, end_pos = end_pos, start_pos
    end
    return start_pos, end_pos
end

function GetColorTargetLines(editor)
    local caret_line = GetSourceLineFromCaret(state.text, editor and editor.caret or 0)
    local sel_start, sel_end = GetSelectionRange(editor)
    if not sel_start then return caret_line, caret_line end
    local first_line = GetSourceLineFromByte(state.text, sel_start)
    local last_line = GetSourceLineFromByte(state.text, sel_end)
    if state.text:byte(sel_end) == 10 then
        last_line = math.max(first_line, last_line - 1)
    end
    return first_line, last_line
end

-- ---------------------------------------------------------------------------
-- List markers, ported from the TK Workbench Notes module so both apps mark a
-- list identically. The marker lives in the text itself, which is why a list
-- made in one already shows up as a list in the other -- neither has to know
-- anything about the other's data.
-- ---------------------------------------------------------------------------
local function StripListPrefix(line_text)
    line_text = tostring(line_text or "")
    local stripped = line_text:gsub("^•%s+", "", 1)
    if stripped ~= line_text then return stripped end
    stripped = line_text:gsub("^%d+%.%s+", "", 1)
    if stripped ~= line_text then return stripped end
    stripped = line_text:gsub("^%[[ xX]%]%s+", "", 1)
    return stripped
end

local function ListPrefixLength(line_text)
    line_text = tostring(line_text or "")
    local prefix = line_text:match("^•%s+") or line_text:match("^%d+%.%s+") or line_text:match("^%[[ xX]%]%s+")
    return prefix and #prefix or 0
end

local function ListMarkerForMode(mode, number)
    if mode == "bullet" then return "• " end
    if mode == "numbered" then return tostring(number or 1) .. ". " end
    if mode == "checkbox" then return "[ ] " end
    return ""
end

local function SplitSourceLines(text)
    text = tostring(text or "")
    local lines, start = {}, 1
    while true do
        local newline = text:find("\n", start, true)
        if newline then
            lines[#lines + 1] = { text = text:sub(start, newline - 1), newline = true }
            start = newline + 1
        else
            lines[#lines + 1] = { text = text:sub(start), newline = false }
            break
        end
    end
    return lines
end

local function NumberedStartForLine(lines, source_line)
    for line = source_line - 1, 1, -1 do
        local number = lines[line] and lines[line].text:match("^(%d+)%.%s+")
        if number then return tonumber(number) + 1 end
    end
    return 1
end

-- Rewrites the prefixes of the selected lines and returns the new text plus
-- where the caret should land, so it stays on the same character rather than
-- drifting by the width of the marker.
local function ApplyListModeToLines(text, first_line, last_line, caret, mode)
    text = tostring(text or "")
    local lines = SplitSourceLines(text)
    local number = NumberedStartForLine(lines, first_line)
    local caret_line = GetSourceLineFromByte(text, caret or 0)
    local before = 0
    for line = 1, caret_line - 1 do
        if lines[line] then before = before + #lines[line].text + (lines[line].newline and 1 or 0) end
    end
    local caret_column = (caret or 0) - before
    local old_prefix = lines[caret_line] and ListPrefixLength(lines[caret_line].text) or 0
    local content_column = math.max(0, caret_column - old_prefix)
    local new_caret_column = content_column

    for line = first_line, last_line do
        if lines[line] then
            local body = StripListPrefix(lines[line].text)
            if mode == "none" then
                lines[line].text = body
                if line == caret_line then new_caret_column = math.min(#body, content_column) end
            else
                local prefix = ListMarkerForMode(mode, number)
                lines[line].text = prefix .. body
                if line == caret_line then new_caret_column = #prefix + math.min(#body, content_column) end
                if mode == "numbered" then number = number + 1 end
            end
        end
    end

    local parts, new_caret = {}, 0
    for line, entry in ipairs(lines) do
        if line < caret_line then new_caret = new_caret + #entry.text + (entry.newline and 1 or 0) end
        parts[#parts + 1] = entry.text
        if entry.newline then parts[#parts + 1] = "\n" end
    end
    if lines[caret_line] then
        new_caret = new_caret + math.min(#lines[caret_line].text, math.max(0, new_caret_column))
    end
    return table.concat(parts), new_caret
end

-- Ticks or unticks the boxes on the given lines. A line without a box gets one,
-- already ticked, which is how the Workbench behaves when you click a line.
local function ToggleCheckboxOnLines(text, first_line, last_line)
    local lines = SplitSourceLines(text)
    for line = first_line, last_line do
        local entry = lines[line]
        if entry then
            if entry.text:match("^%[[xX]%]%s+") then
                entry.text = entry.text:gsub("^%[[xX]%](%s+)", "[ ]%1", 1)
            elseif entry.text:match("^%[ %]%s+") then
                entry.text = entry.text:gsub("^%[ %](%s+)", "[x]%1", 1)
            else
                entry.text = "[x] " .. StripListPrefix(entry.text)
            end
        end
    end
    local parts = {}
    for _, entry in ipairs(lines) do
        parts[#parts + 1] = entry.text
        if entry.newline then parts[#parts + 1] = "\n" end
    end
    return table.concat(parts)
end

-- The marker that continues the list on the next line.
local function NextListMarker(text, caret, mode)
    if not mode or mode == "none" then return "" end
    local line_text = tostring(text or ""):sub(1, caret or 0):match("[^\n]*$") or ""
    if mode == "numbered" then
        local number = tonumber(line_text:match("^(%d+)%.%s+")) or 0
        return ListMarkerForMode("numbered", number + 1)
    end
    return ListMarkerForMode(mode, 1)
end

local function ClearCheckedBoxes(text)
    text = tostring(text or "")
    return (text:gsub("^%[[xX]%](%s+)", "[ ]%1"):gsub("\n%[[xX]%](%s+)", "\n[ ]%1"))
end

local function ClearSelection(editor, pos)
    if not editor then return end
    local caret = ClampToText(pos or editor.caret or 0)
    editor.selection_start = caret
    editor.selection_end = caret
    editor.selection_anchor = caret
end

local function DeleteSelection(editor)
    local start_pos, end_pos = GetSelectionRange(editor)
    if not start_pos then return false end
    local prefix = start_pos > 0 and state.text:sub(1, start_pos) or ""
    local suffix = state.text:sub(end_pos + 1)
    state.text = prefix .. suffix
    local caret = ClampToText(start_pos)
    editor.caret = caret
    editor.selection_anchor = caret
    editor.selection_start = caret
    editor.selection_end = caret
    editor.scroll_to_caret = true
    editor.preferred_x = nil
    return true
end

local function IsShiftDown(io)
    if io and io.KeyShift ~= nil then
        return io.KeyShift and true or false
    end
    if type(r.ImGui_IsKeyDown) == "function" and r.ImGui_Key_LeftShift and r.ImGui_Key_RightShift then
        if r.ImGui_Key_LeftShift and r.ImGui_Key_RightShift then
            return r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftShift()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightShift())
        end
    end
    return false
end

local function GetSelectedText(editor)
    local start_pos, end_pos = GetSelectionRange(editor)
    if not start_pos then return nil end
    if end_pos <= start_pos then return nil end
    return state.text:sub(start_pos + 1, end_pos)
end

local function WriteClipboardText(text)
    if not text or text == "" then return end
    if type(r.ImGui_SetClipboardText) == "function" then
        local ok = pcall(r.ImGui_SetClipboardText, ctx, text)
        if ok then return end
    end
    if type(r.CF_SetClipboard) == "function" then
        pcall(r.CF_SetClipboard, text)
    end
end

local function ReadClipboardText()
    local text = nil
    if type(r.ImGui_GetClipboardText) == "function" then
        local ok, value = pcall(r.ImGui_GetClipboardText, ctx)
        if ok and type(value) == "string" and value ~= "" then
            return value
        end
    end
    if type(r.CF_GetClipboard) == "function" then
        local ok, value = pcall(r.CF_GetClipboard)
        if ok and type(value) == "string" and value ~= "" then
            return value
        end
    end
    return text
end

local function DrawTextFragment(draw_list, x, y, color, text, bold, size)
    if not text or text == "" then return end

    local base_size = state.font_size or 14
    size = size or base_size
    local pushed = not font or size ~= base_size
    if pushed then r.ImGui_PushFont(ctx, font, size) end
    r.ImGui_DrawList_AddText(draw_list, x, y, color, text)

    if bold then
        local thickness = math.max(0.9, size * 0.065)
        local offsets = {
            {thickness, 0},
            {-thickness, 0},
            {0, thickness},
            {0, -thickness},
        }
        for _, offset in ipairs(offsets) do
            r.ImGui_DrawList_AddText(draw_list, x + offset[1], y + offset[2], color, text)
        end
    end
    if pushed then r.ImGui_PopFont(ctx) end
end

local function CalculateLineOffset(line, wrap_width, alignment)
    if not line or not wrap_width or wrap_width <= 0 then return 0 end
    if alignment == "center" or alignment == "right" then
        local slack = (wrap_width - (line.width or 0))
        if slack <= 0 then return 0 end
        if alignment == "center" then
            return slack * 0.5
        elseif alignment == "right" then
            return slack
        end
    end
    return 0
end

local function DrawSelectionHighlights(draw_list, editor, layout, area_x, area_y, scroll_y, line_height, wrap_width, alignment)
    local sel_start, sel_end = GetSelectionRange(editor)
    if not sel_start then return end

    local highlight_color = ResolveColorU32(r.ImGui_Col_TextSelectedBg())
    if highlight_color then
        highlight_color = ApplyAlpha(highlight_color, 0.32)
    else
        highlight_color = PackColorToU32(0.20, 0.46, 0.90, 0.28)
    end

    local sel_start_byte = sel_start + 1
    local sel_end_byte = sel_end
    local padding_x = EditorConstants.padding_x

    for idx, line in ipairs(layout.lines) do
        local line_offset = CalculateLineOffset(line, wrap_width, alignment)
        local base_x = area_x + padding_x + line_offset
        local lh = line.height or line_height
        local line_top = area_y + EditorConstants.padding_y - scroll_y + (line.y or (idx - 1) * line_height)
        local line_bottom = line_top + lh

        local segment_active = false
        local segment_start_x = 0
        local segment_end_x = 0

        if line.chars and #line.chars > 0 then
            for _, ch in ipairs(line.chars) do
                if not ch.is_format then
                    if ch.byte_end >= sel_start_byte and ch.byte_start <= sel_end_byte then
                        local ch_start = base_x + ch.x0
                        local ch_end = base_x + ch.x1
                        if not segment_active then
                            segment_active = true
                            segment_start_x = ch_start
                            segment_end_x = ch_end
                        else
                            segment_end_x = ch_end
                        end
                    elseif segment_active then
                        r.ImGui_DrawList_AddRectFilled(draw_list, segment_start_x, line_top, segment_end_x, line_bottom, highlight_color)
                        segment_active = false
                    end
                end
            end
            if segment_active then
                r.ImGui_DrawList_AddRectFilled(draw_list, segment_start_x, line_top, segment_end_x, line_bottom, highlight_color)
            end
        end

        local newline_byte = line.newline_byte
        if newline_byte and newline_byte >= sel_start_byte and newline_byte <= sel_end_byte then
            local x0 = base_x + line.width
            local extra = math.max(2.0, state.font_size * 0.35)
            r.ImGui_DrawList_AddRectFilled(draw_list, x0, line_top, x0 + extra, line_bottom, highlight_color)
        elseif (not line.chars or #line.chars == 0) then
            local line_start = (line.start_byte or 1) - 1
            local line_end = line.newline_byte and line.newline_byte or (line.end_byte or line_start)
            if sel_start < line_end and sel_end > line_start then
                local extra = math.max(2.0, state.font_size * 0.35)
                r.ImGui_DrawList_AddRectFilled(draw_list, base_x, line_top, base_x + extra, line_bottom, highlight_color)
            end
        end
    end
end

local function ClampCaret(text, caret)
    if not caret or caret < 0 then return 0 end
    local len = #text
    if caret > len then return len end
    return caret
end

EnsureEditorState = function()
    local editor = state.editor
    if not editor then
        editor = {
            caret = #state.text,
            preferred_x = nil,
            blink_visible = true,
            blink_time = r.time_precise(),
            active = false,
            request_focus = true,
            scroll_to_caret = true,
            scroll_y = 0,
            scrollbar_dragging = false,
            scrollbar_drag_offset = 0,
            selection_start = #state.text,
            selection_end = #state.text,
            selection_anchor = #state.text,
            mouse_selecting = false,
        }
        state.editor = editor
    else
        editor.caret = ClampCaret(state.text, editor.caret or #state.text)
    end
    NormalizeSelection(editor)
    return editor
end

local function PushUndoState(force)
    local editor = state.editor
    local now = r.time_precise()
    if not force and (now - state.undo_last_push_time) < state.undo_coalesce_interval then
        local top = state.undo_stack[#state.undo_stack]
        if top then
            top.text = state.text
            top.caret = editor and editor.caret or 0
            return
        end
    end
    local entry = {
        text = state.text,
        caret = editor and editor.caret or 0,
    }
    table.insert(state.undo_stack, entry)
    if #state.undo_stack > state.undo_max then
        table.remove(state.undo_stack, 1)
    end
    state.redo_stack = {}
    state.undo_last_push_time = now
end

local function PerformUndo()
    if #state.undo_stack == 0 then return false end
    local editor = state.editor or {}
    local current = {
        text = state.text,
        caret = editor.caret or 0,
    }
    table.insert(state.redo_stack, current)
    local entry = table.remove(state.undo_stack)
    state.text = entry.text
    if state.editor then
        state.editor.caret = ClampCaret(state.text, entry.caret)
        ClearSelection(state.editor, state.editor.caret)
        state.editor.scroll_to_caret = true
        state.editor.blink_visible = true
        state.editor.blink_time = r.time_precise()
    end
    state.dirty = true
    state.last_edit_time = r.time_precise()
    return true
end

local function PerformRedo()
    if #state.redo_stack == 0 then return false end
    local editor = state.editor or {}
    local current = {
        text = state.text,
        caret = editor.caret or 0,
    }
    table.insert(state.undo_stack, current)
    local entry = table.remove(state.redo_stack)
    state.text = entry.text
    if state.editor then
        state.editor.caret = ClampCaret(state.text, entry.caret)
        ClearSelection(state.editor, state.editor.caret)
        state.editor.scroll_to_caret = true
        state.editor.blink_visible = true
        state.editor.blink_time = r.time_precise()
    end
    state.dirty = true
    state.last_edit_time = r.time_precise()
    return true
end

local function InsertTextAtCaret(text, caret, insert_text)
    if not insert_text or insert_text == "" then return text, caret end
    local prefix = caret > 0 and text:sub(1, caret) or ""
    local suffix = text:sub(caret + 1)
    local new_text = prefix .. insert_text .. suffix
    local new_caret = caret + #insert_text
    return new_text, new_caret
end

local function DeletePreviousChar(text, caret)
    if caret <= 0 then return text, caret end
    local start = utf8.offset(text, -1, caret + 1)
    if not start then return text, caret end
    local new_text = text:sub(1, start - 1) .. text:sub(caret + 1)
    local new_caret = start - 1
    if new_caret < 0 then new_caret = 0 end
    return new_text, new_caret
end

local function DeleteNextChar(text, caret)
    local next_start = utf8.offset(text, 1, caret + 1)
    if not next_start then return text, caret end
    local next_after = utf8.offset(text, 2, caret + 1)
    if not next_after then next_after = #text + 1 end
    local new_text = text:sub(1, next_start - 1) .. text:sub(next_after)
    return new_text, caret
end

local function ToggleBoldFormatting(editor)
    if not state.can_edit then return end
    if not editor then return end

    local now = r.time_precise()
    local text_modified = false

    if HasSelection(editor) then
        local selected_text = GetSelectedText(editor)
        if selected_text and selected_text ~= "" then
            if DeleteSelection(editor) then
                text_modified = true
            end
            local insert_text = "**" .. selected_text .. "**"
            local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, insert_text)
            state.text = new_text
            editor.caret = new_caret
            text_modified = true
        end
        state.bold_input_active = false
        ClearSelection(editor, editor.caret)
    else
        local was_active = state.bold_input_active and true or false
        local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, "**")
        if new_text ~= state.text or new_caret ~= editor.caret then
            state.text = new_text
            editor.caret = new_caret
            text_modified = true
        end
        state.bold_input_active = not was_active
        ClearSelection(editor, editor.caret)
    end

    if text_modified then
        state.dirty = true
        state.last_edit_time = now
        editor.scroll_to_caret = true
    end

    editor.preferred_x = nil
    editor.blink_visible = true
    editor.blink_time = now
    editor.mouse_selecting = false
    NormalizeSelection(editor)
end

local function SizeStackAt(text, pos)
    local stack = {}
    local sub = text:sub(1, pos)
    local i = 1
    local len = #sub
    while i <= len do
        local o = sub:match("^{s=(%d+)}", i)
        if o then
            stack[#stack + 1] = ClampFontSize(tonumber(o))
            i = i + #o + 4
        elseif sub:match("^{/s}", i) then
            if #stack > 0 then table.remove(stack) end
            i = i + 4
        else
            i = i + 1
        end
    end
    return stack
end

local function ApplySizeToSelection(editor, delta)
    if not state.can_edit then return end
    if not editor then return end
    if not HasSelection(editor) then return end

    local sel_start, sel_end = GetSelectionRange(editor)
    if not sel_start or not sel_end or sel_end <= sel_start then return end

    local base = state.font_size or 14
    local text = state.text

    local region_start = sel_start
    local region_end = sel_end

    local before_open = text:sub(1, region_start):match("({s=%d+})$")
    local after_close = text:sub(region_end + 1):match("^({/s})")
    if before_open and after_close then
        region_start = region_start - #before_open
        region_end = region_end + #after_close
    end

    local sel = text:sub(region_start + 1, region_end)

    local stack_start = SizeStackAt(text, region_start)
    local stack_end = SizeStackAt(text, region_end)
    local context_size = stack_start[#stack_start] or base

    local wrapped_size = nil
    local lead = sel:match("^{s=(%d+)}")
    if lead and sel:match("{/s}$") then
        wrapped_size = ClampFontSize(tonumber(lead))
    end

    local current = wrapped_size or context_size
    local new_size = ClampFontSize(current + delta)

    local visible = sel:gsub("{s=%d+}", ""):gsub("{/s}", "")

    local replacement, inner_offset
    if new_size == context_size then
        replacement = visible
        inner_offset = 0
    else
        local open_tag = "{s=" .. new_size .. "}"
        replacement = open_tag .. visible .. "{/s}"
        inner_offset = #open_tag
    end

    local common = 0
    while common < #stack_start and common < #stack_end and stack_start[common + 1] == stack_end[common + 1] do
        common = common + 1
    end
    local comp = string.rep("{/s}", #stack_start - common)
    for k = common + 1, #stack_end do
        comp = comp .. "{s=" .. stack_end[k] .. "}"
    end

    PushUndoState(true)
    state.text = text:sub(1, region_start) .. replacement .. comp .. text:sub(region_end + 1)

    local new_sel_start = region_start + inner_offset
    local new_sel_end = new_sel_start + #visible
    editor.selection_anchor = new_sel_start
    editor.selection_start = new_sel_start
    editor.selection_end = new_sel_end
    editor.caret = new_sel_end
    NormalizeSelection(editor)

    state.dirty = true
    state.last_edit_time = r.time_precise()
    editor.scroll_to_caret = true
end

local function MoveCaretLeft(text, caret)
    if caret <= 0 then return 0 end
    local start = utf8.offset(text, -1, caret + 1)
    if not start then return 0 end
    return start - 1
end

local function MoveCaretRight(text, caret)
    local next_after = utf8.offset(text, 2, caret + 1)
    if not next_after then return #text end
    return next_after - 1
end

-- Word-wise caret movement and deletion (Ctrl+arrows, Ctrl+Backspace/Delete),
-- behaving like a Windows text box. The text holds hidden formatting tags
-- ({s=N}, {/s} and **); those are treated as transparent here so a word jump
-- never stops inside one and a word delete never removes half of a pair.
-- Grouped in one table to spare top-level local slots.
-- TK Workbench's Notes module (modules/notes.lua) carries a copy of this
-- table; keep the two the same.
local NoteWords = {}

function NoteWords.tokens(text)
    local toks = {}
    local len = #text
    local i = 1
    while i <= len do
        local b = text:byte(i)
        local e, cls
        if b == 123 then
            local open = text:match("^{s=%d+}", i)
            if open then
                e, cls = i + #open - 1, "fmt"
            elseif text:match("^{/s}", i) then
                e, cls = i + 3, "fmt"
            end
        elseif b == 42 and i < len and text:byte(i + 1) == 42 then
            e, cls = i + 1, "fmt"
        end
        if not e then
            local nxt = utf8.offset(text, 2, i)
            e = (nxt or (len + 1)) - 1
            if b == 10 then
                cls = "nl"
            elseif b == 32 or b == 9 or b == 13 then
                cls = "space"
            elseif b >= 128 or b == 39 or b == 95 or text:sub(i, i):match("%w") then
                -- Non-ASCII counts as a letter, and so does the apostrophe, so
                -- "don't" and "café" are one word each.
                cls = "word"
            else
                cls = "punct"
            end
        end
        toks[#toks + 1] = { s = i, e = e, cls = cls }
        i = e + 1
    end
    return toks
end

-- Caret position (0-based byte offset) of the start of the word before caret.
function NoteWords.left(text, caret)
    local toks = NoteWords.tokens(text)
    local k = #toks
    while k >= 1 and toks[k].e > caret do k = k - 1 end
    local skipped_space = false
    while k >= 1 and (toks[k].cls == "fmt" or toks[k].cls == "space") do
        if toks[k].cls == "space" then skipped_space = true end
        k = k - 1
    end
    if k < 1 then return 0 end
    if toks[k].cls == "nl" then
        -- Blanks at the start of a line stop at that line start; from the line
        -- start itself one more press steps back over the line break.
        if skipped_space then return toks[k].e end
        return toks[k].s - 1
    end
    local cls = toks[k].cls
    local start = toks[k].s
    while k >= 1 and (toks[k].cls == cls or toks[k].cls == "fmt") do
        if toks[k].cls == cls then start = toks[k].s end
        k = k - 1
    end
    return start - 1
end

-- Caret position of the start of the next word after caret (the word itself
-- and the blanks behind it are passed, as in Notepad and Word).
function NoteWords.right(text, caret)
    local toks = NoteWords.tokens(text)
    local n = #toks
    local k = 1
    while k <= n and toks[k].s <= caret do k = k + 1 end
    while k <= n and toks[k].cls == "fmt" do k = k + 1 end
    if k > n then return #text end
    if toks[k].cls == "nl" then return toks[k].e end
    local pos = caret
    local cls = toks[k].cls
    if cls ~= "space" then
        while k <= n and (toks[k].cls == cls or toks[k].cls == "fmt") do
            if toks[k].cls == cls then pos = toks[k].e end
            k = k + 1
        end
    end
    while k <= n and (toks[k].cls == "space" or toks[k].cls == "fmt") do
        if toks[k].cls == "space" then pos = toks[k].e end
        k = k + 1
    end
    return pos
end

-- Caret position of the end of the next word: blanks first, then the word,
-- stopping right after it. Used for Ctrl+Right and Ctrl+Shift+Right so a word
-- selection does not drag the trailing space along (Ctrl+Delete still uses
-- NoteWords.right and takes the space with it).
function NoteWords.word_end(text, caret)
    local toks = NoteWords.tokens(text)
    local n = #toks
    local k = 1
    while k <= n and toks[k].s <= caret do k = k + 1 end
    local pos = caret
    local skipped_space = false
    while k <= n and (toks[k].cls == "space" or toks[k].cls == "fmt") do
        if toks[k].cls == "space" then pos = toks[k].e; skipped_space = true end
        k = k + 1
    end
    if k > n then return #text end
    if toks[k].cls == "nl" then
        -- Trailing blanks stop at the line end; from the line end itself one
        -- more press steps over the line break.
        if skipped_space then return pos end
        return toks[k].e
    end
    local cls = toks[k].cls
    while k <= n and (toks[k].cls == cls or toks[k].cls == "fmt") do
        if toks[k].cls == cls then pos = toks[k].e end
        k = k + 1
    end
    return pos
end

-- Removes the visible text between two caret positions but keeps any
-- formatting tags inside the range, so bold and size pairs stay matched.
-- Returns new_text, the caret (= range start), the number of line breaks
-- removed (for shifting line colours), the range end after widening and the
-- tags that were kept in place.
function NoteWords.delete_range(text, a, b)
    if a > b then a, b = b, a end
    if a == b then return text, a, 0 end
    local kept = {}
    local removed_nl = 0
    for _, t in ipairs(NoteWords.tokens(text)) do
        if t.e > a and t.s <= b then
            -- A caret parked inside a tag widens the range to the whole tag.
            if t.s <= a then a = t.s - 1 end
            if t.e > b then b = t.e end
            if t.cls == "fmt" then
                kept[#kept + 1] = text:sub(t.s, t.e)
            elseif t.cls == "nl" then
                removed_nl = removed_nl + 1
            end
        end
    end
    return text:sub(1, a) .. table.concat(kept) .. text:sub(b + 1), a, removed_nl, b, table.concat(kept)
end

local function BuildEditorLayout(ctx, text, wrap_width, line_height)
    local lines = {}
    local len = #text
    local i = 1
    local char_index = 0
    local current_chars = {}
    local current_width = 0
    local last_break_idx = nil
    local line_start_byte = 1
    local bold_active = false
    local base_size = state.font_size or 14
    local base_line_height = line_height
    local current_size = base_size
    local size_stack = {}

    local run_text, run_size, run_bold, run_width = "", nil, nil, 0
    local measured_size
    -- Measure each prefix of the text that will be drawn together. CalcTextSize
    -- rounds its result, so summing individual measurements drifts across a line.
    local function measure_char(info)
        if info.is_format then return end
        if info.size ~= run_size or info.bold ~= run_bold then
            run_text, run_size, run_bold, run_width = "", info.size, info.bold, 0
        end
        if measured_size ~= run_size then
            if measured_size then r.ImGui_PopFont(ctx) end
            r.ImGui_PushFont(ctx, font, run_size)
            measured_size = run_size
        end
        run_text = run_text .. info.char
        local width = r.ImGui_CalcTextSize(ctx, run_text)
        info.width = width - run_width
        run_width = width
    end

    local function recalc_width()
        run_size = nil
        current_width = 0
        last_break_idx = nil
        for idx, info in ipairs(current_chars) do
            measure_char(info)
            current_width = current_width + info.width
            local ch = info.char
            if ch == " " or ch == "\t" then
                last_break_idx = idx
            end
        end
    end

    local function finalize_line(start_byte, chars, newline_byte)
        local line = {
            start_byte = start_byte,
            newline_byte = newline_byte,
            chars = {},
            width = 0,
        }
        local display_parts = {}
        local fragments = {}
        local current_fragment = nil
        local x = 0
        local max_size = base_size
        for idx, info in ipairs(chars) do
            local entry = {
                byte_start = info.byte_start,
                byte_end = info.byte_end,
                char = info.char,
                width = info.width,
                x0 = x,
                x1 = x + info.width,
                index = info.index,
                bold = info.bold,
                is_format = info.is_format,
                size = info.size,
            }
            line.chars[idx] = entry
            if not info.is_format and info.char ~= "" then
                if (info.size or base_size) > max_size then max_size = info.size end
                if not current_fragment or current_fragment.bold ~= info.bold or current_fragment.size ~= info.size then
                    current_fragment = {
                        bold = info.bold,
                        size = info.size,
                        text_parts = {},
                        x = entry.x0,
                        last_x = entry.x0,
                    }
                    table.insert(fragments, current_fragment)
                end
                current_fragment.last_x = entry.x1
                table.insert(current_fragment.text_parts, info.char)
                display_parts[#display_parts + 1] = info.char
            elseif not info.is_format then
                display_parts[#display_parts + 1] = info.char
            end
            x = x + info.width
        end
        for _, fragment in ipairs(fragments) do
            fragment.text = table.concat(fragment.text_parts)
            fragment.text_parts = nil
            fragment.width = math.max(0, (fragment.last_x or fragment.x) - fragment.x)
        end
        line.fragments = fragments
        line.width = x
        line.max_size = max_size
        line.height = base_line_height * (max_size / base_size)
        if #chars > 0 then
            line.end_byte = chars[#chars].byte_end
        else
            line.end_byte = start_byte - 1
        end
        line.text = table.concat(display_parts)
        table.insert(lines, line)
    end

    while i <= len do
        local byte = text:byte(i)
        if byte == 13 then
            i = i + 1
        elseif byte == 10 then
            finalize_line(line_start_byte, current_chars, i)
            run_size = nil
            current_chars = {}
            current_width = 0
            last_break_idx = nil
            line_start_byte = i + 1
            i = i + 1
        else
            local size_open = (byte == 123) and text:match("^{s=(%d+)}", i) or nil
            local size_close = (byte == 123) and text:match("^{/s}", i) or nil
            if size_open then
                local taglen = #("{s=" .. size_open .. "}")
                size_stack[#size_stack + 1] = current_size
                current_size = ClampFontSize(tonumber(size_open))
                char_index = char_index + 1
                table.insert(current_chars, {
                    char = "",
                    width = 0,
                    byte_start = i,
                    byte_end = i + taglen - 1,
                    index = char_index,
                    is_format = true,
                    bold = bold_active,
                    size = current_size,
                })
                i = i + taglen
            elseif size_close then
                if #size_stack > 0 then
                    current_size = table.remove(size_stack)
                else
                    current_size = base_size
                end
                char_index = char_index + 1
                table.insert(current_chars, {
                    char = "",
                    width = 0,
                    byte_start = i,
                    byte_end = i + 3,
                    index = char_index,
                    is_format = true,
                    bold = bold_active,
                    size = current_size,
                })
                i = i + 4
            elseif byte == 42 and i < len and text:byte(i + 1) == 42 then
                bold_active = not bold_active
                for offset = 0, 1 do
                    local start_idx = i + offset
                    local next_idx = start_idx + 1
                    if next_idx > len + 1 then next_idx = len + 1 end
                    char_index = char_index + 1
                    local info = {
                        char = "*",
                        width = 0,
                        byte_start = start_idx,
                        byte_end = next_idx - 1,
                        index = char_index,
                        is_format = true,
                        bold = bold_active,
                        size = current_size,
                    }
                    table.insert(current_chars, info)
                end
                current_width = current_width
                i = i + 2
            else
            local next_i = utf8.offset(text, 2, i)
            if not next_i then next_i = len + 1 end
            local char = text:sub(i, next_i - 1)
            char_index = char_index + 1
            local info = {
                char = char,
                byte_start = i,
                byte_end = next_i - 1,
                index = char_index,
                is_format = false,
                bold = bold_active,
                size = current_size,
            }
            measure_char(info)
            table.insert(current_chars, info)
            current_width = current_width + info.width
            if char == " " or char == "\t" then
                last_break_idx = #current_chars
            end
            if wrap_width > 0 and current_width > wrap_width and #current_chars > 1 then
                local break_idx = last_break_idx and last_break_idx or (#current_chars - 1)
                if break_idx < 1 then break_idx = #current_chars - 1 end
                if break_idx < 1 then break_idx = #current_chars end
                local line_chars = {}
                for idx = 1, break_idx do
                    line_chars[#line_chars + 1] = current_chars[idx]
                end
                while #line_chars > 0 and line_chars[#line_chars].char:match("%s") do
                    table.remove(line_chars)
                end
                finalize_line(line_start_byte, line_chars, nil)
                local leftover = {}
                for idx = break_idx + 1, #current_chars do
                    leftover[#leftover + 1] = current_chars[idx]
                end
                current_chars = leftover
                if #current_chars > 0 then
                    line_start_byte = current_chars[1].byte_start
                else
                    line_start_byte = next_i
                end
                recalc_width()
            end
            i = next_i
            end
        end
    end

    finalize_line(line_start_byte, current_chars, nil)
    if measured_size then r.ImGui_PopFont(ctx) end

    local layout = {
        lines = lines,
        char_count = char_index,
        line_height = line_height,
    }
    local acc_y = 0
    for _, line in ipairs(lines) do
        line.y = acc_y
        acc_y = acc_y + (line.height or line_height)
    end
    layout.total_height = math.max(line_height, acc_y)
    return layout
end

local function CaretAtLinePosition(line, target_x)
    if not line then return 0 end
    local caret = (line.start_byte or 1) - 1
    local chars = line.chars
    if not chars or #chars == 0 then
        if line.newline_byte then
            return line.newline_byte
        end
        return caret
    end
    for _, ch in ipairs(chars) do
        local mid = ch.x0 + (ch.width * 0.5)
        if target_x < mid then
            return ch.byte_start - 1
        end
        caret = ch.byte_end
    end
    if line.newline_byte then
        return line.newline_byte
    end
    return caret
end

local function LocateCaret(layout, caret)
    local lines = layout.lines
    if not lines or #lines == 0 then
        return 1, 0.0, 0.0, nil
    end
    caret = ClampCaret(state.text, caret)
    if caret <= 0 then
        return 1, 0.0, 0.0, lines[1]
    end
    for idx, line in ipairs(lines) do
        if caret < line.start_byte then
            local y = line.y or (idx - 1) * layout.line_height
            return idx, 0.0, y, line
        end
        if line.end_byte >= line.start_byte and caret <= line.end_byte then
            local x = 0.0
            for _, ch in ipairs(line.chars) do
                if caret < ch.byte_start then
                    break
                end
                if caret >= ch.byte_end then
                    x = ch.x1
                else
                    x = ch.x0
                    break
                end
                if caret == ch.byte_end then
                    x = ch.x1
                end
            end
            local y = line.y or (idx - 1) * layout.line_height
            return idx, x, y, line
        end
        if line.newline_byte and caret == line.newline_byte then
        elseif not line.newline_byte and idx == #lines and caret > line.end_byte then
            local y = line.y or (idx - 1) * layout.line_height
            return idx, line.width, y, line
        end
    end
    local last_idx = #lines
    local last_line = lines[last_idx]
    local y = (last_line and last_line.y) or (last_idx - 1) * layout.line_height
    local x = last_line and last_line.width or 0.0
    return last_idx, x, y, last_line
end

local function CaretFromMouse(layout, local_x, local_y, wrap_width, alignment)
    local lines = layout.lines
    if not lines or #lines == 0 then
        return 0, 0
    end
    local line_height = layout.line_height
    local idx = #lines
    for li, ln in ipairs(lines) do
        local top = ln.y or ((li - 1) * line_height)
        local bot = top + (ln.height or line_height)
        if local_y < bot then idx = li; break end
    end
    if idx < 1 then idx = 1 end
    if idx > #lines then idx = #lines end
    local line = lines[idx]
    local offset = CalculateLineOffset(line, wrap_width, alignment)
    local relative_x = local_x - offset
    if relative_x < 0 then relative_x = 0 end
    return CaretAtLinePosition(line, relative_x), relative_x
end

-- Which checkbox, if any, sits under the pointer. The Workbench draws real
-- checkboxes and hit-tests those; here the box is three plain characters at the
-- head of a line, so the test is done on the glyphs the layout already placed:
-- the wrapped line has to be the first one of its source line, that source line
-- has to start with a box, and the click has to land on those characters.
local function CheckboxLineAtMouse(layout, local_x, local_y, wrap_width, alignment)
    local lines = layout and layout.lines
    if not lines or #lines == 0 then return nil end
    local line_height = layout.line_height
    local idx = nil
    for li, ln in ipairs(lines) do
        local top = ln.y or ((li - 1) * line_height)
        local bot = top + (ln.height or line_height)
        if local_y >= top and local_y < bot then idx = li; break end
    end
    if not idx then return nil end
    local line = lines[idx]
    if not line or not line.start_byte then return nil end

    -- A wrapped continuation carries no marker of its own; only the first
    -- visual line of a source line may hold one.
    local start_byte = line.start_byte
    if start_byte > 1 and state.text:byte(start_byte - 1) ~= 10 then return nil end
    if not state.text:sub(start_byte, start_byte + 3):match("^%[[ xX]%]%s") then return nil end

    -- The three glyphs of the box itself, in layout coordinates.
    local first, last = nil, nil
    for _, entry in ipairs(line.chars or {}) do
        if not entry.is_format then
            if not first then first = entry end
            last = entry
            if entry.byte_end and entry.byte_end >= start_byte + 2 then break end
        end
    end
    if not first or not last then return nil end
    local offset = CalculateLineOffset(line, wrap_width, alignment)
    if local_x < offset + first.x0 or local_x > offset + last.x1 then return nil end

    -- start_byte - 1 is the newline that ended the previous line, so counting up
    -- to it lands on this line's number; at the very start it returns 1.
    return GetSourceLineFromByte(state.text, start_byte - 1)
end

local function HandleEditorInput(ctx, editor, layout, wrap_width, line_height, max_text_height, editing_enabled)
    local text_changed = false
    local caret_changed = false
    local now = r.time_precise()
    local io = r.ImGui_GetIO and r.ImGui_GetIO(ctx) or nil
    local ctrl_down = false
    if io and io.KeyCtrl ~= nil then
        ctrl_down = io.KeyCtrl and true or false
    elseif type(r.ImGui_IsKeyDown) == "function" and r.ImGui_Key_LeftCtrl and r.ImGui_Key_RightCtrl then
        ctrl_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightCtrl())
    end
    local shift_down = IsShiftDown(io)

    if not editing_enabled then
        editor.active = false
        editor.scroll_to_caret = false
        editor.blink_visible = false
        return false
    end

    local function capture_editor_state()
        return {
            caret = editor.caret,
            selection_start = editor.selection_start,
            selection_end = editor.selection_end,
            selection_anchor = editor.selection_anchor,
            scroll_to_caret = editor.scroll_to_caret,
            preferred_x = editor.preferred_x,
        }
    end

    local function restore_editor_state(snapshot)
        if not snapshot then return end
        editor.caret = snapshot.caret
        editor.selection_start = snapshot.selection_start
        editor.selection_end = snapshot.selection_end
        editor.selection_anchor = snapshot.selection_anchor
        editor.scroll_to_caret = snapshot.scroll_to_caret
        editor.preferred_x = snapshot.preferred_x
    end

    local function would_exceed_height(candidate_text)
        return false
    end

    local function ctrl_combo(key_const)
        if not key_const then return false end
        if has_key_chord and r.ImGui_Mod_Ctrl then
            return r.ImGui_IsKeyChordPressed(ctx, r.ImGui_Mod_Ctrl() | key_const)
        end
        if not ctrl_down then return false end
        if not has_key_pressed then return false end
        return r.ImGui_IsKeyPressed(ctx, key_const, false)
    end

    local function move_caret_to(new_caret, extend_selection)
        new_caret = ClampCaret(state.text, new_caret)
        if extend_selection then
            editor.selection_anchor = ClampToText(editor.selection_anchor or editor.caret or new_caret)
            editor.selection_end = new_caret
            editor.selection_start = editor.selection_anchor
            editor.caret = new_caret
        else
            editor.caret = new_caret
            ClearSelection(editor, new_caret)
        end
        caret_changed = true
    end

    local function apply_newline()
        local snapshot = capture_editor_state()
        local previous_text = state.text
        PushUndoState(true)
        if HasSelection(editor) then
            DeleteSelection(editor)
        end
        local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, "\n")
        if would_exceed_height(new_text) then
            state.text = previous_text
            restore_editor_state(snapshot)
            return
        end
        state.text = new_text
        editor.caret = new_caret
        ClearSelection(editor)
        local src_line = GetSourceLineFromCaret(state.text, editor.caret)
        ShiftLineColors(state.line_colors, src_line, 1)
        text_changed = true
        caret_changed = true
    end

    local function process_codepoint(cp)
        if not cp then return false end
        if ctrl_down and cp ~= 10 and cp ~= 13 then return false end
        if cp == 10 or cp == 13 then
            apply_newline()
            return true
        end
        if cp < 32 then return false end
        local ok_char, char = pcall(utf8.char, cp)
        if not ok_char or not char or char == "" then return false end
        local snapshot = capture_editor_state()
        local previous_text = state.text
        PushUndoState()
        if HasSelection(editor) then
            DeleteSelection(editor)
        end
        local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, char)
        if would_exceed_height(new_text) then
            state.text = previous_text
            restore_editor_state(snapshot)
            return false
        end
        state.text = new_text
        editor.caret = new_caret
        ClearSelection(editor)
        text_changed = true
        caret_changed = true
        return false
    end

    if editor.active then
        local key_a = r.ImGui_Key_A and r.ImGui_Key_A()
        local key_c = r.ImGui_Key_C and r.ImGui_Key_C()
        local key_x = r.ImGui_Key_X and r.ImGui_Key_X()
        local key_v = r.ImGui_Key_V and r.ImGui_Key_V()
        local key_z = r.ImGui_Key_Z and r.ImGui_Key_Z()
        local key_y = r.ImGui_Key_Y and r.ImGui_Key_Y()

        if key_z and ctrl_combo(key_z) then
            PerformUndo()
        end

        if key_y and ctrl_combo(key_y) then
            PerformRedo()
        end

        if key_a and ctrl_combo(key_a) then
            editor.selection_anchor = 0
            editor.selection_start = 0
            editor.selection_end = #state.text
            editor.caret = #state.text
            editor.mouse_selecting = false
            editor.scroll_to_caret = true
            editor.preferred_x = nil
            editor.blink_visible = true
            editor.blink_time = now
            caret_changed = true
        end

        if key_c and ctrl_combo(key_c) then
            local selected_text = GetSelectedText(editor)
            if selected_text and selected_text ~= "" then
                WriteClipboardText(selected_text)
            end
        end

        if key_x and ctrl_combo(key_x) then
            local selected_text = GetSelectedText(editor)
            if selected_text and selected_text ~= "" then
                WriteClipboardText(selected_text)
                PushUndoState(true)
                if DeleteSelection(editor) then
                    text_changed = true
                    caret_changed = true
                end
                state.bold_input_active = false
            end
        end

        if key_v and ctrl_combo(key_v) then
            local clip = ReadClipboardText()
            if clip and clip ~= "" then
                clip = NormalizeLineEndings(clip)
                if clip ~= "" then
                    local snapshot = capture_editor_state()
                    local previous_text = state.text
                    if HasSelection(editor) then
                        DeleteSelection(editor)
                    end
                    local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, clip)
                    if would_exceed_height(new_text) then
                        state.text = previous_text
                        restore_editor_state(snapshot)
                    elseif new_text ~= state.text or new_caret ~= editor.caret then
                        PushUndoState(true)
                        state.text = new_text
                        editor.caret = new_caret
                        ClearSelection(editor)
                        text_changed = true
                        caret_changed = true
                        state.bold_input_active = false
                    end
                end
            end
        end

        if type(r.ImGui_GetInputQueueCharacter) == "function" then
            for idx = 0, math.huge do
                local primary, secondary = r.ImGui_GetInputQueueCharacter(ctx, idx)
                if not primary or primary == 0 then
                    break
                end
                local codepoint = secondary or primary
                process_codepoint(codepoint)
            end
        end

        if r.ImGui_Key_Enter and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) then
            local marker = NextListMarker(state.text, editor.caret, state.list_mode)
            
            process_codepoint(10)  
            
            if state.list_mode ~= "none" then
                local before = state.text:sub(1, editor.caret)
                local after = state.text:sub(editor.caret + 1)
                state.text = before .. marker .. after
                editor.caret = editor.caret + #marker
                ClearSelection(editor, editor.caret)
                text_changed = true
                caret_changed = true
            end
        end
        if r.ImGui_Key_KeypadEnter and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false) then
            local marker = NextListMarker(state.text, editor.caret, state.list_mode)
            
            process_codepoint(10)  
            
            if state.list_mode ~= "none" then
                local before = state.text:sub(1, editor.caret)
                local after = state.text:sub(editor.caret + 1)
                state.text = before .. marker .. after
                editor.caret = editor.caret + #marker
                ClearSelection(editor, editor.caret)
                text_changed = true
                caret_changed = true
            end
        end

        -- Ctrl+Backspace / Ctrl+Delete with nothing selected: remove the word
        -- before / after the caret. With a selection they fall through to the
        -- normal handlers below, which delete the selection.
        local function delete_word(forward)
            local a, b
            if forward then
                a, b = editor.caret, NoteWords.right(state.text, editor.caret)
            else
                a, b = NoteWords.left(state.text, editor.caret), editor.caret
            end
            if a == b then return end
            PushUndoState(true)
            local first_line = GetSourceLineFromByte(state.text, a + 1)
            local new_text, new_caret, nl_count = NoteWords.delete_range(state.text, a, b)
            if nl_count > 0 then
                for i = first_line + 1, first_line + nl_count do state.line_colors[i] = nil end
                ShiftLineColors(state.line_colors, first_line + nl_count + 1, -nl_count)
            end
            state.text = new_text
            editor.caret = new_caret
            ClearSelection(editor, editor.caret)
            text_changed = true
            caret_changed = true
        end
        local word_backspace = ctrl_down and not HasSelection(editor) and r.ImGui_Key_Backspace
            and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Backspace(), true)
        local word_delete = ctrl_down and not HasSelection(editor) and r.ImGui_Key_Delete
            and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Delete(), true)
        if word_backspace then delete_word(false) end
        if word_delete then delete_word(true) end

        if not word_backspace and r.ImGui_Key_Backspace and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Backspace(), true) then
            if HasSelection(editor) then
                PushUndoState(true)
                local sel_start, sel_end = GetSelectionRange(editor)
                local nl_count = 0
                local sl = 1
                if sel_start and sel_end then
                    local sel_text = state.text:sub(sel_start + 1, sel_end)
                    for _ in sel_text:gmatch("\n") do nl_count = nl_count + 1 end
                    if nl_count > 0 then sl = GetSourceLineFromByte(state.text, sel_start + 1) end
                end
                if DeleteSelection(editor) then
                    if nl_count > 0 then
                        for i = sl + 1, sl + nl_count do state.line_colors[i] = nil end
                        ShiftLineColors(state.line_colors, sl + nl_count + 1, -nl_count)
                    end
                    text_changed = true
                    caret_changed = true
                end
            else
                PushUndoState()
                local old_text = state.text
                local del_byte = editor.caret
                local was_newline = del_byte > 0 and old_text:byte(del_byte) == 10
                local new_text, new_caret = DeletePreviousChar(state.text, editor.caret)
                if new_text ~= state.text or new_caret ~= editor.caret then
                    if was_newline then
                        local src_line = GetSourceLineFromByte(old_text, del_byte)
                        ShiftLineColors(state.line_colors, src_line, -1)
                    end
                    state.text = new_text
                    editor.caret = new_caret
                    ClearSelection(editor, editor.caret)
                    text_changed = true
                    caret_changed = true
                end
            end
        end

        if not word_delete and r.ImGui_Key_Delete and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Delete(), true) then
            if HasSelection(editor) then
                PushUndoState(true)
                local sel_start, sel_end = GetSelectionRange(editor)
                local nl_count = 0
                local sl = 1
                if sel_start and sel_end then
                    local sel_text = state.text:sub(sel_start + 1, sel_end)
                    for _ in sel_text:gmatch("\n") do nl_count = nl_count + 1 end
                    if nl_count > 0 then sl = GetSourceLineFromByte(state.text, sel_start + 1) end
                end
                if DeleteSelection(editor) then
                    if nl_count > 0 then
                        for i = sl + 1, sl + nl_count do state.line_colors[i] = nil end
                        ShiftLineColors(state.line_colors, sl + nl_count + 1, -nl_count)
                    end
                    text_changed = true
                    caret_changed = true
                end
            else
                PushUndoState()
                local old_text = state.text
                local del_pos = editor.caret + 1
                local was_newline = del_pos <= #old_text and old_text:byte(del_pos) == 10
                local new_text, new_caret = DeleteNextChar(state.text, editor.caret)
                if new_text ~= state.text then
                    if was_newline then
                        local src_line = GetSourceLineFromByte(old_text, del_pos)
                        ShiftLineColors(state.line_colors, src_line, -1)
                    end
                    state.text = new_text
                    editor.caret = new_caret
                    ClearSelection(editor, editor.caret)
                    text_changed = true
                    caret_changed = true
                end
            end
        end

        if r.ImGui_Key_LeftArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_LeftArrow(), true) then
            if ctrl_down then
                -- Ctrl+Left jumps a word, Ctrl+Shift+Left selects it.
                move_caret_to(NoteWords.left(state.text, editor.caret), shift_down)
            elseif HasSelection(editor) and not shift_down then
                local start_pos = GetSelectionRange(editor)
                if start_pos then
                    move_caret_to(start_pos, false)
                end
            else
                local new_caret = MoveCaretLeft(state.text, editor.caret)
                if new_caret ~= editor.caret or shift_down then
                    move_caret_to(new_caret, shift_down)
                end
            end
        end

        if r.ImGui_Key_RightArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_RightArrow(), true) then
            if ctrl_down then
                -- Ctrl+Right jumps a word, Ctrl+Shift+Right selects it.
                -- Ctrl+Right lands on the start of the next word; with Shift it
                -- stops at the end of the word so the selection has no trailing space.
                local target = shift_down and NoteWords.word_end(state.text, editor.caret)
                    or NoteWords.right(state.text, editor.caret)
                move_caret_to(target, shift_down)
            elseif HasSelection(editor) and not shift_down then
                local _, end_pos = GetSelectionRange(editor)
                if end_pos then
                    move_caret_to(end_pos, false)
                end
            else
                local new_caret = MoveCaretRight(state.text, editor.caret)
                if new_caret ~= editor.caret or shift_down then
                    move_caret_to(new_caret, shift_down)
                end
            end
        end

        if r.ImGui_Key_Home and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Home(), true) then
            local line_idx, _, _, line = LocateCaret(layout, editor.caret)
            if line then
                local home_caret = ClampCaret(state.text, (line.start_byte or 1) - 1)
                move_caret_to(home_caret, shift_down)
            end
        end

        if r.ImGui_Key_End and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_End(), true) then
            local line_idx, _, _, line = LocateCaret(layout, editor.caret)
            if line then
                local end_caret
                if line.newline_byte then
                    end_caret = line.newline_byte
                else
                    end_caret = ClampCaret(state.text, line.end_byte or #state.text)
                end
                move_caret_to(end_caret, shift_down)
            end
        end

        if r.ImGui_Key_UpArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_UpArrow(), true) then
            local line_idx, caret_x = LocateCaret(layout, editor.caret)
            editor.preferred_x = editor.preferred_x or caret_x
            local target_idx = math.max(1, (line_idx or 1) - 1)
            local target_line = layout.lines[target_idx]
            if target_line then
                local new_caret = CaretAtLinePosition(target_line, editor.preferred_x)
                move_caret_to(new_caret, shift_down)
            end
        end

        if r.ImGui_Key_DownArrow and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_DownArrow(), true) then
            local line_idx, caret_x = LocateCaret(layout, editor.caret)
            editor.preferred_x = editor.preferred_x or caret_x
            local target_idx = math.min(#layout.lines, (line_idx or 1) + 1)
            local target_line = layout.lines[target_idx]
            if target_line then
                local new_caret = CaretAtLinePosition(target_line, editor.preferred_x)
                move_caret_to(new_caret, shift_down)
            end
        end
    end

    if caret_changed then
        editor.caret = ClampCaret(state.text, editor.caret)
        local _, caret_x = LocateCaret(layout, editor.caret)
        editor.preferred_x = caret_x
        editor.blink_visible = true
        editor.blink_time = now
        editor.scroll_to_caret = true
    end

    if text_changed then
        state.dirty = true
        state.last_edit_time = now
    end

    NormalizeSelection(editor)
    return text_changed
end

BuildFont = function()
    local ok, new_font = pcall(r.ImGui_CreateFont, state.font_family or "sans-serif")
    if not ok or not new_font then return end

    r.ImGui_Attach(ctx, new_font)
    if font then r.ImGui_Detach(ctx, font) end
    font = new_font
end

local function DrawMenuBar()
    if not r.ImGui_BeginMenuBar(ctx) then return true end
    
    local transparent = PackColorToU32(0, 0, 0, 0)
    
    local colors_pushed = 0
    
    if r.ImGui_Col_HeaderHovered then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(), transparent)
        colors_pushed = colors_pushed + 1
    end
    if r.ImGui_Col_HeaderActive then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(), transparent)
        colors_pushed = colors_pushed + 1
    end
    if r.ImGui_Col_Header then
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(), transparent)
        colors_pushed = colors_pushed + 1
    end
    
    local editor = EnsureEditorState()
    local file_menu_offset_y = 2
    local file_cursor_x, file_cursor_y = r.ImGui_GetCursorPos(ctx)
    
    local toolbar_base_y = file_cursor_y + file_menu_offset_y
    local center_button_offset_y = 1
    local close_button_offset_y = toolbar_base_y - 2
    
    r.ImGui_SetCursorPos(ctx, file_cursor_x, close_button_offset_y)
    local close_size = 20.0
    local close_cursor_x, close_cursor_y = r.ImGui_GetCursorScreenPos(ctx)
    
    r.ImGui_InvisibleButton(ctx, "##close", close_size, close_size)
    local close_hovered = r.ImGui_IsItemHovered(ctx)
    local close_clicked = r.ImGui_IsItemClicked(ctx)
    
    if close_clicked then
        should_close = true
    end
    
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local center_x = close_cursor_x + close_size * 0.5
    local center_y = close_cursor_y + close_size * 0.65
    local radius = 5.0
    local close_color = close_hovered and 0xFF6666FF or 0xFF4444FF
    r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, close_color)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Close")
    end
    
    r.ImGui_SameLine(ctx, 0, 5)
    r.ImGui_SetCursorPosY(ctx, toolbar_base_y)
    if r.ImGui_BeginMenu(ctx, "File") then
        if r.ImGui_MenuItem(ctx, "New", "Ctrl+N", false, state.can_edit) then
            ResetNotebook()
        end
        if r.ImGui_MenuItem(ctx, "Save as TXT", nil, false, state.can_edit) then
            local ok, path = r.JS_Dialog_BrowseForSaveFile("Save notebook", SCRIPT_DIR, "notebook.txt", "Text files (*.txt)\0*.txt\0")
            if ok and path and path ~= "" then
                local file = io.open(path, "w")
                if file then
                    file:write(TxtExport.plain(state.text))
                    file:close()
                end
            end
        end
        TxtExport.load_setting()
        if r.ImGui_MenuItem(ctx, "Auto-save TXT in project folder", nil, TxtExport.enabled) then
            TxtExport.set_enabled(not TxtExport.enabled)
            if TxtExport.enabled then TxtExport.write() end
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Keeps a plain-text copy of Project, Track and Item notes next to the .rpp,\nupdated as you type. Global notes and unsaved projects are skipped.")
        end
        local has_txt_target = TxtExport.target() ~= nil
        if r.ImGui_MenuItem(ctx, "Show TXT in project folder", nil, false, has_txt_target) then
            TxtExport.reveal()
        end
        if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0) then
            r.ImGui_SetTooltip(ctx, has_txt_target
                and "Opens the project folder with this note's .txt selected\n(just the folder if the file has not been written yet)."
                or "Global notes and unsaved projects have no project folder.")
        end
        r.ImGui_Separator(ctx)
        local size_label = string.format("Apply window size (%dx%d)", state.window_width or 600, state.window_height or 400)
        if r.ImGui_BeginMenu(ctx, size_label) then
            if r.ImGui_MenuItem(ctx, "Global") then
                ApplyWindowSizeToAll(true, false, false, false)
            end
            if r.ImGui_MenuItem(ctx, "Project") then
                ApplyWindowSizeToAll(false, true, false, false)
            end
            if r.ImGui_MenuItem(ctx, "All Tracks") then
                ApplyWindowSizeToAll(false, false, true, false)
            end
            if r.ImGui_MenuItem(ctx, "All Items") then
                ApplyWindowSizeToAll(false, false, false, true)
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "All") then
                ApplyWindowSizeToAll(true, true, true, true)
            end
            r.ImGui_EndMenu(ctx)
        end
        local status_label = string.format("Apply status bar (%s)", state.show_status and "on" or "off")
        if r.ImGui_BeginMenu(ctx, status_label) then
            if r.ImGui_MenuItem(ctx, "Global") then
                ApplyStatusBarToAll(true, false, false, false)
            end
            if r.ImGui_MenuItem(ctx, "Project") then
                ApplyStatusBarToAll(false, true, false, false)
            end
            if r.ImGui_MenuItem(ctx, "All Tracks") then
                ApplyStatusBarToAll(false, false, true, false)
            end
            if r.ImGui_MenuItem(ctx, "All Items") then
                ApplyStatusBarToAll(false, false, false, true)
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "All") then
                ApplyStatusBarToAll(true, true, true, true)
            end
            r.ImGui_EndMenu(ctx)
        end
        local tabs_label = string.format("Apply tabs (%s)", state.tabs_enabled and "on" or "off")
        if r.ImGui_BeginMenu(ctx, tabs_label) then
            if r.ImGui_MenuItem(ctx, "Global") then
                ApplyTabsToAll(true, false, false, false)
            end
            if r.ImGui_MenuItem(ctx, "Project") then
                ApplyTabsToAll(false, true, false, false)
            end
            if r.ImGui_MenuItem(ctx, "All Tracks") then
                ApplyTabsToAll(false, false, true, false)
            end
            if r.ImGui_MenuItem(ctx, "All Items") then
                ApplyTabsToAll(false, false, false, true)
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "All") then
                ApplyTabsToAll(true, true, true, true)
            end
            r.ImGui_EndMenu(ctx)
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Exit") then
            should_close = true
        end
        r.ImGui_EndMenu(ctx)
    end
    
    r.ImGui_SameLine(ctx, 0, 10)
    r.ImGui_SetCursorPosY(ctx, toolbar_base_y)
    
    -- Same layout as the Workbench Notes font menu: size row on top, then the
    -- family list, then Reset. Size applies to the tab you are on, exactly as a
    -- block's size does over there.
    if r.ImGui_BeginMenu(ctx, "Font") then
        local size = state.font_size or NOTE_FONT_SIZE_DEFAULT
        local family = state.font_family or NOTE_FONT_FAMILY_DEFAULT
        local changed = false

        if r.ImGui_Button(ctx, "-", 24, 0) then size = size - 1; changed = true end
        r.ImGui_SameLine(ctx)
        r.ImGui_SetNextItemWidth(ctx, 120)
        local slider_changed, slider_value = r.ImGui_SliderInt(ctx, "##note_font_size",
            size, NOTE_FONT_SIZE_MIN, NOTE_FONT_SIZE_MAX, "%d px")
        if slider_changed then size = slider_value; changed = true end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, "+", 24, 0) then size = size + 1; changed = true end

        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Font")
        for _, option in ipairs(NOTE_FONT_FAMILIES) do
            if r.ImGui_MenuItem(ctx, option, nil, option == family) then
                family = option
                changed = true
            end
        end

        r.ImGui_Separator(ctx)
        local can_reset = size ~= NOTE_FONT_SIZE_DEFAULT or family ~= NOTE_FONT_FAMILY_DEFAULT
        if r.ImGui_MenuItem(ctx, "Reset", nil, false, can_reset) then
            size = NOTE_FONT_SIZE_DEFAULT
            family = NOTE_FONT_FAMILY_DEFAULT
            changed = true
        end

        if changed then
            if size < NOTE_FONT_SIZE_MIN then size = NOTE_FONT_SIZE_MIN end
            if size > NOTE_FONT_SIZE_MAX then size = NOTE_FONT_SIZE_MAX end
            if size ~= state.font_size or family ~= state.font_family then
                state.font_size = size
                state.font_family = family
                -- Straight into the tab as well, which is what the toolbar
                -- slider used to do; the legacy save reads the size from the tab
                -- and would otherwise write the old one back.
                if state.tabs[state.active_tab_index] then
                    state.tabs[state.active_tab_index].font_size = size
                end
                BuildFont()
                state.dirty = true
                state.last_edit_time = r.time_precise()
            end
        end

        r.ImGui_EndMenu(ctx)
    end
    
    r.ImGui_SameLine(ctx, 0, 10)
    r.ImGui_SetCursorPosY(ctx, toolbar_base_y)
    
    local mode_text = "Track"
    if state.mode == "item" then
        mode_text = "Item"
    elseif state.mode == "project" then
        mode_text = "Project"
    elseif state.mode == "global" then
        mode_text = "Global"
    end
    local mode_tinted = state.mode ~= "track"
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent)
    if mode_tinted then
        local accent_color = PackColorToU32(0.48, 0.72, 1.0, 1.0)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), accent_color)
    end
    if r.ImGui_Button(ctx, mode_text .. "##mode_toggle") then
        if state.mode == "track" then
            state.mode = "item"
        elseif state.mode == "item" then
            state.mode = "project"
        elseif state.mode == "project" then
            state.mode = "global"
        else
            state.mode = "track"
        end
        UpdateActiveContext(true)
    end
    
    if (state.mode == "project" or state.mode == "global") and r.ImGui_IsItemClicked(ctx, 1) then
        r.ImGui_OpenPopup(ctx, "mode_bg_color_popup")
    end
    
    if r.ImGui_BeginPopup(ctx, "mode_bg_color_popup") then
        r.ImGui_Text(ctx, "Background Color:")
        r.ImGui_Separator(ctx)
        
        for i, preset in ipairs(BG_COLOR_PRESETS) do
            -- Use preview color to show actual blended result
            local preview_r = preset.preview_r or preset.r
            local preview_g = preset.preview_g or preset.g
            local preview_b = preset.preview_b or preset.b
            local color_u32 = PackColorToU32(preview_r, preview_g, preview_b, 1.0)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), color_u32)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), color_u32)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), color_u32)
            
            if r.ImGui_Button(ctx, "    ##bgcol" .. i, 40, 20) then
                if state.mode == "project" then
                    if preset.a == 0 then
                        state.project_bg_color = nil
                    else
                        state.project_bg_color = {r = preset.r, g = preset.g, b = preset.b, a = preset.a}
                    end
                elseif state.mode == "global" then
                    if preset.a == 0 then
                        state.global_bg_color = nil
                    else
                        state.global_bg_color = {r = preset.r, g = preset.g, b = preset.b, a = preset.a}
                    end
                end
                state.dirty = true
                state.last_edit_time = r.time_precise()
                r.ImGui_CloseCurrentPopup(ctx)
            end
            
            r.ImGui_PopStyleColor(ctx, 3)
            
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, preset.name)
            end
            
            if i % 5 ~= 0 and i < #BG_COLOR_PRESETS then
                r.ImGui_SameLine(ctx)
            end
        end
        
        -- Brightness slider
        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Brightness:")
        r.ImGui_SetNextItemWidth(ctx, 200)
        
        local current_brightness = (state.mode == "project" and state.project_bg_brightness) or state.global_bg_brightness or 1.0
        local changed, new_brightness = r.ImGui_SliderDouble(ctx, "##brightness", current_brightness, 0.5, 4.0, "%.2f")
        if changed then
            if state.mode == "project" then
                state.project_bg_brightness = new_brightness
            else
                state.global_bg_brightness = new_brightness
            end
            state.dirty = true
            state.last_edit_time = r.time_precise()
        end
        
        r.ImGui_EndPopup(ctx)
    end
    
    if mode_tinted then
        r.ImGui_PopStyleColor(ctx, 1)
    end
    r.ImGui_PopStyleColor(ctx, 3)
    if r.ImGui_IsItemHovered(ctx) then
        local tooltip = "Switch to "
        if state.mode == "track" then
            tooltip = tooltip .. "Item mode"
        elseif state.mode == "item" then
            tooltip = tooltip .. "Project mode"
        elseif state.mode == "project" then
            tooltip = tooltip .. "Global mode (Right-click for background color)"
        else
            tooltip = tooltip .. "Track mode (Right-click for background color)"
        end
        r.ImGui_SetTooltip(ctx, tooltip)
    end
    
    r.ImGui_SameLine(ctx, 0, 8)
    r.ImGui_SetCursorPosY(ctx, toolbar_base_y)
    r.ImGui_Text(ctx, "|")
    
    local button_height = r.ImGui_GetTextLineHeight(ctx) + 6
    local button_width = button_height
    local transparent_button = PackColorToU32(0, 0, 0, 0)
    local bold_accent = PackColorToU32(1.0, 0.78, 0.32, 1.0)
    local align_accent = PackColorToU32(0.48, 0.72, 1.0, 1.0)
    
    local function SameLineToolbar(spacing)
        r.ImGui_SameLine(ctx, 0, spacing or 4)
        r.ImGui_SetCursorPosY(ctx, toolbar_base_y)
    end
    
    local overflow_items = {}
    local overflow_mode = false
    local window_w = r.ImGui_GetWindowWidth(ctx)
    
    local function CheckToolbarFit(item_width)
        if overflow_mode then return false end
        local cur_x = r.ImGui_GetCursorPosX(ctx)
        local overflow_reserve = button_width + 16
        if cur_x + item_width + overflow_reserve > window_w - 8 then
            overflow_mode = true
            return false
        end
        return true
    end
    
    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local tabs_icon = "☰"
        local tabs_tinted = state.tabs_enabled
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if tabs_tinted then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
        end
        local tabs_label = tabs_icon .. "##toggle_tabs"
        if r.ImGui_Button(ctx, tabs_label, button_width, button_height) then
            state.tabs_enabled = not state.tabs_enabled
            if state.tabs_enabled and #state.tabs == 0 then
                state.tabs = {{name = "Notes", text = state.text, images = state.images, strokes = state.strokes, font_size = state.font_size, line_colors = state.line_colors}}
                state.active_tab_index = 1
            elseif not state.tabs_enabled and #state.tabs > 0 then
                if state.tabs[state.active_tab_index] then
                    state.text = state.tabs[state.active_tab_index].text
                    state.images = state.tabs[state.active_tab_index].images or {}
                    state.strokes = state.tabs[state.active_tab_index].strokes or {}
                    state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                end
            end
            state.dirty = true
            state.last_edit_time = r.time_precise()
        end
        if tabs_tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, state.tabs_enabled and "Disable tabs" or "Enable tabs")
        end
    else
        table.insert(overflow_items, "tabs")
    end
    
    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local has_lc = false
        for _ in pairs(state.line_colors) do has_lc = true; break end
        local color_icon = has_lc and "🎨" or (state.text_color_mode == "white" and "■" or "▢")
        local color_tinted = state.text_color_mode == "black" and not has_lc
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if color_tinted then
            local dark_accent = PackColorToU32(0.3, 0.3, 0.3, 1.0)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), dark_accent)
        end
        local color_label = color_icon .. "##toggle_color"
        if r.ImGui_Button(ctx, color_label, button_width, button_height) then
            r.ImGui_OpenPopup(ctx, "text_color_palette")
        end
        if color_tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Colors\nNote and text color for this tab\nLine colors are in the right-click menu")
        end
    else
        table.insert(overflow_items, "color")
    end
    
-- The colour picker, lifted out of the right-click menu so the palette
-- button owns it. Same contents as the Workbench Notes picker.
-- The colour picker that the palette button opens. Same contents and the same
-- order as the Workbench Notes picker: the follow-the-context switch, a wheel
-- for the note, a wheel for the text. Touch nothing and this script keeps doing
-- what it always did -- black/white text mode, per-mode background -- so notes
-- made before the picker existed look unchanged.
local function DrawColorsPicker(ctx)
    if not r.ImGui_ColorEdit4 then
        r.ImGui_Text(ctx, "Color picker unavailable in this ReaImGui version")
        return
    end
    local flags = r.ImGui_ColorEditFlags_NoInputs and r.ImGui_ColorEditFlags_NoInputs() or 0
    local changed = false

    if state.mode == "track" or state.mode == "item" then
        local ok, value = r.ImGui_Checkbox(ctx, "Use context color", state.use_context_color == true)
        if ok then
            state.use_context_color = value or nil
            changed = true
        end
    end

    local following = state.use_context_color == true and state.track_bg_color ~= nil
    if following and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
    local note_ok, note_value = r.ImGui_ColorEdit4(ctx, "Note",
        state.note_color or state.track_bg_color or 0x2A303AFF, flags)
    if note_ok then
        state.note_color = note_value
        state.use_context_color = nil
        changed = true
    end
    if following and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end

    local text_ok, text_value = r.ImGui_ColorEdit4(ctx, "Text",
        (state.tab_text_color or GetEditorTextColor()) | 0xFF, flags)
    if text_ok then
        state.tab_text_color = (text_value & 0xFFFFFF00) | 0xFF
        changed = true
    end

    if state.note_color or state.tab_text_color or state.use_context_color then
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Reset Colors") then
            state.note_color = nil
            state.tab_text_color = nil
            state.use_context_color = nil
            changed = true
        end
    end

    if changed then
        local tab = state.tabs[state.active_tab_index]
        if tab then
            tab.note_color = state.note_color
            tab.text_color = state.tab_text_color
            tab.use_context_color = state.use_context_color
        end
        state.dirty = true
        state.last_edit_time = r.time_precise()
    end
end

    if r.ImGui_BeginPopup(ctx, "text_color_palette") then
        DrawColorsPicker(ctx)
        r.ImGui_EndPopup(ctx)
    end

    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local editor = EnsureEditorState()
        local tinted = state.bold_input_active and true or false
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if tinted then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), bold_accent)
        end
        local bold_label = MonoIcon("𝗕") .. "##toggle_bold"
        if r.ImGui_Button(ctx, bold_label, button_width, button_height) then
            ToggleBoldFormatting(editor)
            editor.request_focus = true
        end
        if tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Toggle bold")
        end
    else
        table.insert(overflow_items, "bold")
    end

    if CheckToolbarFit((button_width + 4) * 2) then
        local size_specs = {
            {icon = "A-", delta = -FONT_SIZE_STEP, tooltip = "Decrease size of selected text"},
            {icon = "A+", delta = FONT_SIZE_STEP, tooltip = "Increase size of selected text"},
        }
        for si, spec in ipairs(size_specs) do
            SameLineToolbar()
            local ed = EnsureEditorState()
            local has_sel = HasSelection(ed)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
            if not has_sel then
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0x808080FF)
            end
            local size_label = spec.icon .. "##text_size_" .. si
            if r.ImGui_Button(ctx, size_label, button_width, button_height) then
                if has_sel then
                    ApplySizeToSelection(ed, spec.delta)
                end
            end
            if not has_sel then
                r.ImGui_PopStyleColor(ctx, 1)
            end
            r.ImGui_PopStyleColor(ctx, 3)
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, spec.tooltip .. "\n(select text first)")
            end
        end
    else
        table.insert(overflow_items, "textsize")
    end

    if CheckToolbarFit((button_width + 4) * 3) then
        SameLineToolbar()
        local alignments = {
            {icon = "|≡", value = "left", tooltip = "Align left"},
            {icon = "≡", value = "center", tooltip = "Align center"},
            {icon = "≡|", value = "right", tooltip = "Align right"},
        }
        for idx, info in ipairs(alignments) do
            if idx > 1 then
                SameLineToolbar()
            end
            local align_active = state.text_align == info.value
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
            local pushed_text = false
            if align_active then
                r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
                pushed_text = true
            end
            local icon_label = MonoIcon(info.icon) .. "##align_" .. info.value
            if r.ImGui_Button(ctx, icon_label, button_width, button_height) then
                if state.text_align ~= info.value then
                    state.text_align = info.value
                    -- Straight onto the tab as well. Waiting for the autosave
                    -- would lose the choice if the user switches tab first, since
                    -- switching reloads the alignment from the tab.
                    if state.tabs[state.active_tab_index] then
                        state.tabs[state.active_tab_index].align = info.value
                    end
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
                local ed = EnsureEditorState()
                ed.request_focus = true
            end
            if pushed_text then
                r.ImGui_PopStyleColor(ctx, 1)
            end
            r.ImGui_PopStyleColor(ctx, 3)
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, info.tooltip)
            end
        end
    else
        table.insert(overflow_items, "align")
    end

    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        local image_label = "▦##load_image"
        if r.ImGui_Button(ctx, image_label, button_width, button_height) then
            local ok, path = r.JS_Dialog_BrowseForOpenFiles("Select Image", "", "*.png;*.jpg;*.jpeg;*.bmp;*.gif", "Images", false)
            if ok and path and path ~= "" then
                local image = AddImage(path)
                if image then
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                else
                    r.ShowMessageBox("Failed to load image. Please check if the file format is supported.", "TK Notebook", 0)
                end
            end
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Load image")
        end
    else
        table.insert(overflow_items, "image")
    end
    
    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local drawing_active = state.drawing_enabled or state.eraser_mode
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if state.eraser_mode then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), PackColorToU32(1.0, 0.3, 0.3, 1.0))
        elseif drawing_active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), bold_accent)
        end
        local draw_label = (state.eraser_mode and "🗑" or "✎") .. "##drawing_tool"
        if r.ImGui_Button(ctx, draw_label, button_width, button_height) then
            if state.eraser_mode then
                state.eraser_mode = false
            else
                state.drawing_enabled = not state.drawing_enabled
            end
        end
        if drawing_active then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            local tooltip = state.eraser_mode and "Eraser mode (click strokes to delete)\nRight-click for options" 
                            or (state.drawing_enabled and "Drawing enabled (click and drag to draw)\nRight-click for options" 
                            or "Enable drawing tool\nRight-click for options")
            r.ImGui_SetTooltip(ctx, tooltip)
        end
        if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
            r.ImGui_OpenPopup(ctx, "drawing_options")
        end
    else
        table.insert(overflow_items, "drawing")
    end
    
    if r.ImGui_BeginPopup(ctx, "drawing_options") then
        r.ImGui_Text(ctx, "Drawing Options")
        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Current Pen Color:")
        local col_int = r.ImGui_ColorConvertDouble4ToU32(
            state.drawing_color.r, state.drawing_color.g, state.drawing_color.b, state.drawing_color.a)
        r.ImGui_ColorButton(ctx, "##current_color", col_int, 0, 40, 40)
        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Color Presets:")
        local presets = {
            {name = "Red", r = 1.0, g = 0.0, b = 0.0, a = 1.0},
            {name = "Blue", r = 0.0, g = 0.5, b = 1.0, a = 1.0},
            {name = "Green", r = 0.0, g = 0.8, b = 0.2, a = 1.0},
            {name = "Yellow", r = 1.0, g = 0.9, b = 0.0, a = 1.0},
            {name = "Orange", r = 1.0, g = 0.6, b = 0.0, a = 1.0},
            {name = "Purple", r = 0.7, g = 0.0, b = 1.0, a = 1.0},
            {name = "Black", r = 0.0, g = 0.0, b = 0.0, a = 1.0},
            {name = "White", r = 1.0, g = 1.0, b = 1.0, a = 1.0},
        }
        for i, preset in ipairs(presets) do
            if i > 1 and (i - 1) % 4 ~= 0 then
                r.ImGui_SameLine(ctx)
            end
            local preset_color = PackColorToU32(preset.r, preset.g, preset.b, preset.a)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), preset_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), preset_color)
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), preset_color)
            if r.ImGui_Button(ctx, "##preset_" .. i, 30, 30) then
                state.drawing_color.r = preset.r
                state.drawing_color.g = preset.g
                state.drawing_color.b = preset.b
                state.drawing_color.a = preset.a
            end
            r.ImGui_PopStyleColor(ctx, 3)
            if r.ImGui_IsItemHovered(ctx) then
                r.ImGui_SetTooltip(ctx, preset.name)
            end
        end
        r.ImGui_Separator(ctx)
        r.ImGui_Text(ctx, "Pen Thickness:")
        local thickness_changed, new_thickness = r.ImGui_SliderDouble(ctx, "##thickness", state.drawing_thickness, 1.0, 10.0, "%.1f")
        if thickness_changed then
            state.drawing_thickness = new_thickness
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, state.eraser_mode and "✓ Eraser Mode" or "Eraser Mode") then
            state.eraser_mode = not state.eraser_mode
            if state.eraser_mode then
                state.drawing_enabled = false 
            end
        end
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Click on strokes to delete them")
        end
        r.ImGui_Separator(ctx)
        if r.ImGui_MenuItem(ctx, "Clear All Drawings") then
            state.strokes = {}
            state.dirty = true
            state.last_edit_time = r.time_precise()
            SaveNotebook()
        end
        r.ImGui_EndPopup(ctx)
    end
    
    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local list_active = state.list_mode ~= "none"
        local list_icon = state.list_mode == "bullet" and "•" or (state.list_mode == "numbered" and "#" or "≡")
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if list_active then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
        end
        local list_label = list_icon .. "##list_mode"
        if r.ImGui_Button(ctx, list_label, button_width, button_height) then
            if state.list_mode == "none" then
                state.list_mode = "bullet"
            else
                state.list_mode = "none"
            end
            local ed = EnsureEditorState()
            ed.request_focus = true
        end
        if list_active then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            local tooltip = list_active and ("List mode active (" .. (state.list_mode == "bullet" and "bullets" or "numbers") .. ")\nClick to disable\nRight-click for options") 
                            or "Enable list mode\nRight-click for options"
            r.ImGui_SetTooltip(ctx, tooltip)
        end
        if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
            r.ImGui_OpenPopup(ctx, "list_options")
        end
    else
        table.insert(overflow_items, "list")
    end
    
    if r.ImGui_BeginPopup(ctx, "list_options") then
        r.ImGui_Text(ctx, "List Type")
        r.ImGui_Separator(ctx)
        -- The same four modes the right-click menu and the Workbench offer, so
        -- the two ways into this setting cannot disagree.
        if r.ImGui_MenuItem(ctx, "None", nil, state.list_mode == "none") then
            state.list_mode = "none"
        end
        if r.ImGui_MenuItem(ctx, "Bullet (•)", nil, state.list_mode == "bullet") then
            state.list_mode = "bullet"
        end
        if r.ImGui_MenuItem(ctx, "Numbered (1. 2. 3.)", nil, state.list_mode == "numbered") then
            state.list_mode = "numbered"
        end
        if r.ImGui_MenuItem(ctx, "Checkbox ([ ])", nil, state.list_mode == "checkbox") then
            state.list_mode = "checkbox"
        end
        r.ImGui_EndPopup(ctx)
    end
    
    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local pin_icon = state.window_pinned and "📌" or "📍"
        local pin_tinted = state.window_pinned
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if pin_tinted then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
        end
        local pin_label = pin_icon .. "##toggle_pin"
        if r.ImGui_Button(ctx, pin_label, button_width, button_height) then
            state.window_pinned = not state.window_pinned
            r.SetExtState(EXT_NAMESPACE, "window_pinned", state.window_pinned and "1" or "0", true)
        end
        if pin_tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, state.window_pinned and "Unpin window (allow moving)" or "Pin window (prevent moving)")
        end
    else
        table.insert(overflow_items, "pin")
    end

    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local ac_icon = "⟳"
        local ac_tinted = state.auto_context
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if ac_tinted then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
        end
        if r.ImGui_Button(ctx, ac_icon .. "##toggle_autocontext", button_width, button_height) then
            state.auto_context = not state.auto_context
            r.SetExtState(EXT_NAMESPACE, "auto_context", state.auto_context and "1" or "0", true)
        end
        if ac_tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, state.auto_context and "Auto-context: ON (click to disable)" or "Auto-context: OFF (click to enable)")
        end
    else
        table.insert(overflow_items, "autocontext")
    end

    if CheckToolbarFit(button_width + 4) then
        SameLineToolbar()
        local info_icon = state.show_status and "ⓘ" or "ⓘ"
        local info_tinted = state.show_status
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), transparent_button)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), transparent_button)
        if info_tinted then
            r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), align_accent)
        end
        local info_label = info_icon .. "##toggle_info"
        if r.ImGui_Button(ctx, info_label, button_width, button_height) then
            state.show_status = not state.show_status
            state.dirty = true
            state.last_edit_time = r.time_precise()
            SaveNotebook()
        end
        if info_tinted then
            r.ImGui_PopStyleColor(ctx, 1)
        end
        r.ImGui_PopStyleColor(ctx, 3)
        if r.ImGui_IsItemHovered(ctx) then
            r.ImGui_SetTooltip(ctx, "Toggle status bar")
        end
    else
        table.insert(overflow_items, "info")
    end

    if #overflow_items > 0 then
        SameLineToolbar()
        if r.ImGui_BeginMenu(ctx, "▼##overflow") then
            local overflow_set = {}
            for _, id in ipairs(overflow_items) do overflow_set[id] = true end
            
            if overflow_set["tabs"] then
                if r.ImGui_MenuItem(ctx, "☰ Tabs", nil, state.tabs_enabled) then
                    state.tabs_enabled = not state.tabs_enabled
                    if state.tabs_enabled and #state.tabs == 0 then
                        state.tabs = {{name = "Notes", text = state.text, images = state.images, strokes = state.strokes, font_size = state.font_size, line_colors = state.line_colors}}
                        state.active_tab_index = 1
                    elseif not state.tabs_enabled and #state.tabs > 0 then
                        if state.tabs[state.active_tab_index] then
                            state.text = state.tabs[state.active_tab_index].text
                            state.images = state.tabs[state.active_tab_index].images or {}
                            state.strokes = state.tabs[state.active_tab_index].strokes or {}
                            state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                        end
                    end
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
            end
            
            -- The same picker the palette button opens, so the toolbar and this
            -- overflow copy of it cannot drift apart. Line colours are not here:
            -- they live in the right-click menu, where the selection is.
            if overflow_set["color"] then
                if r.ImGui_BeginMenu(ctx, "🎨 Colors") then
                    DrawColorsPicker(ctx)
                    r.ImGui_EndMenu(ctx)
                end
            end
            
            if overflow_set["bold"] then
                if r.ImGui_MenuItem(ctx, "𝗕 Bold", nil, state.bold_input_active) then
                    ToggleBoldFormatting(EnsureEditorState())
                end
            end
            
            if overflow_set["textsize"] then
                local ed_sz = EnsureEditorState()
                local has_sel_sz = HasSelection(ed_sz)
                if r.ImGui_MenuItem(ctx, "A+ Increase selected text size", nil, false, has_sel_sz) then
                    ApplySizeToSelection(ed_sz, FONT_SIZE_STEP)
                end
                if r.ImGui_MenuItem(ctx, "A- Decrease selected text size", nil, false, has_sel_sz) then
                    ApplySizeToSelection(ed_sz, -FONT_SIZE_STEP)
                end
            end
            
            -- The overflow copy of the alignment buttons. It has to set the tab
            -- as well, exactly as the toolbar ones do, or the two disagree about
            -- where the setting lives.
            if overflow_set["align"] then
                r.ImGui_Separator(ctx)
                local function SetAlignment(value)
                    if state.text_align == value then return end
                    state.text_align = value
                    if state.tabs[state.active_tab_index] then
                        state.tabs[state.active_tab_index].align = value
                    end
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
                if r.ImGui_MenuItem(ctx, "|≡ Align left", nil, state.text_align == "left") then
                    SetAlignment("left")
                end
                if r.ImGui_MenuItem(ctx, "≡ Align center", nil, state.text_align == "center") then
                    SetAlignment("center")
                end
                if r.ImGui_MenuItem(ctx, "≡| Align right", nil, state.text_align == "right") then
                    SetAlignment("right")
                end
                r.ImGui_Separator(ctx)
            end
            
            if overflow_set["image"] then
                if r.ImGui_MenuItem(ctx, "▦ Load image") then
                    local ok, path = r.JS_Dialog_BrowseForOpenFiles("Select Image", "", "*.png;*.jpg;*.jpeg;*.bmp;*.gif", "Images", false)
                    if ok and path and path ~= "" then
                        local img = AddImage(path)
                        if img then
                            state.dirty = true
                            state.last_edit_time = r.time_precise()
                            SaveNotebook()
                        end
                    end
                end
            end
            
            if overflow_set["drawing"] then
                local dlbl = state.drawing_enabled and "✎ Drawing (on)" or (state.eraser_mode and "🗑 Eraser (on)" or "✎ Drawing")
                if r.ImGui_MenuItem(ctx, dlbl, nil, state.drawing_enabled or state.eraser_mode) then
                    if state.eraser_mode then
                        state.eraser_mode = false
                    else
                        state.drawing_enabled = not state.drawing_enabled
                    end
                end
            end
            
            if overflow_set["list"] then
                if r.ImGui_BeginMenu(ctx, "List mode") then
                    if r.ImGui_MenuItem(ctx, "Bullet (•)", nil, state.list_mode == "bullet") then
                        state.list_mode = state.list_mode == "bullet" and "none" or "bullet"
                    end
                    if r.ImGui_MenuItem(ctx, "Numbered (1. 2. 3.)", nil, state.list_mode == "numbered") then
                        state.list_mode = state.list_mode == "numbered" and "none" or "numbered"
                    end
                    if r.ImGui_MenuItem(ctx, "None", nil, state.list_mode == "none") then
                        state.list_mode = "none"
                    end
                    r.ImGui_EndMenu(ctx)
                end
            end
            
            if overflow_set["pin"] then
                if r.ImGui_MenuItem(ctx, state.window_pinned and "📌 Unpin window" or "📍 Pin window", nil, state.window_pinned) then
                    state.window_pinned = not state.window_pinned
                    r.SetExtState(EXT_NAMESPACE, "window_pinned", state.window_pinned and "1" or "0", true)
                end
            end

            if overflow_set["autocontext"] then
                if r.ImGui_MenuItem(ctx, "⟳ Auto-context", nil, state.auto_context) then
                    state.auto_context = not state.auto_context
                    r.SetExtState(EXT_NAMESPACE, "auto_context", state.auto_context and "1" or "0", true)
                end
            end
            
            if overflow_set["info"] then
                if r.ImGui_MenuItem(ctx, "ⓘ Status bar", nil, state.show_status) then
                    state.show_status = not state.show_status
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                end
            end
            
            
            r.ImGui_EndMenu(ctx)
        end
    end

    if colors_pushed > 0 then
        r.ImGui_PopStyleColor(ctx, colors_pushed)
    end
    
    r.ImGui_Dummy(ctx, 0, 0)
    r.ImGui_EndMenuBar(ctx)
    return not should_close
end

local function HandleShortcuts()
    -- Check for ESC key to close the window
    if has_key_pressed and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
        should_close = true
        return
    end
    
    if not state.can_edit then return end
    local function ctrl_combo(key_const)
        if has_key_chord then
            return r.ImGui_IsKeyChordPressed(ctx, r.ImGui_Mod_Ctrl() | key_const)
        end
        if not has_key_pressed or type(r.ImGui_IsKeyDown) ~= "function" then return false end
        local ctrl_down = r.ImGui_IsKeyDown(ctx, r.ImGui_Key_LeftCtrl()) or r.ImGui_IsKeyDown(ctx, r.ImGui_Key_RightCtrl())
        if not ctrl_down then return false end
        return r.ImGui_IsKeyPressed(ctx, key_const, false)
    end

    if ctrl_combo(r.ImGui_Key_N()) then
        ResetNotebook()
    end
end

local function AutoSaveText()
    if not state.can_edit or not state.dirty then return end
    local debounce_time = 0.5
    if r.time_precise() - state.last_edit_time >= debounce_time then
        SaveNotebook()
    end
end

local function DrawStatusBar(status_height)
    if not state.show_status then return end
    
    if state.mode == "item" and state.current_item then
        if not r.ValidatePtr2(0, state.current_item, "MediaItem*") then
            state.current_item = nil
            state.current_item_guid = nil
            UpdateActiveContext(true)
        end
    end
    
    status_height = status_height or StatusBarConstants.height
    r.ImGui_Separator(ctx)
    local child_flags = 0
    if r.ImGui_WindowFlags_NoScrollbar then
        child_flags = child_flags | r.ImGui_WindowFlags_NoScrollbar()
    end
    if r.ImGui_WindowFlags_NoScrollWithMouse then
        child_flags = child_flags | r.ImGui_WindowFlags_NoScrollWithMouse()
    end
    local border = 0
    if r.ImGui_BeginChild(ctx, "##status_bar", 0, status_height, border, child_flags) then
        local word_count = WordCount(state.text)
        local char_count = CharacterCount(state.text)
        local parts = {}
        if state.mode == "global" then
            table.insert(parts, "Global Notes")
        elseif state.mode == "project" then
            table.insert(parts, "Project Notes")
        elseif state.mode == "item" and state.current_item then
            local item_label = "Item"
            if state.track_name then
                item_label = state.track_name 
            elseif state.current_item then
                local track = nil
                if r.ValidatePtr2(0, state.current_item, "MediaItem*") then
                    track = r.GetMediaItem_Track(state.current_item)
                end
                if track then
                    local pos = r.GetMediaItemInfo_Value(state.current_item, "D_POSITION")
                    local track_number = tonumber(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) or 0
                    item_label = string.format("Item on Track %d - Pos: %.2fs", track_number, pos)
                else
                    item_label = "Item (deleted)"
                end
            end
            table.insert(parts, item_label)
        elseif state.current_track and state.track_name then
            local track_label
            if state.track_number and state.track_number > 0 then
                track_label = string.format("Track %d: %s", math.floor(state.track_number + 0.5), state.track_name)
            else
                track_label = state.track_name
            end
            table.insert(parts, track_label)
        else
            if state.mode == "global" then
                table.insert(parts, "Global Notes")
            elseif state.mode == "item" then
                table.insert(parts, "No item selected")
            elseif state.mode == "project" then
                table.insert(parts, "Project Notes")
            else
                table.insert(parts, "No track selected")
            end
        end
        table.insert(parts, string.format("%d words", word_count))
        table.insert(parts, string.format("%d characters", char_count))
        local status = table.concat(parts, "  |  ")
        local text_height = r.ImGui_GetTextLineHeight(ctx)
        r.ImGui_SetCursorPosY(ctx, math.max(0, (status_height - text_height) * 0.5))
        r.ImGui_Text(ctx, status)
        r.ImGui_EndChild(ctx)
    end
end

local function DrawTabBar()
    if not state.tabs_enabled or #state.tabs == 0 then
        return 0
    end
    
    local tab_height = 28
    local tab_min_width = 80
    local tab_max_width = 150
    local add_button_width = 30
    local close_button_size = 16
    
    if not r.ImGui_BeginChild(ctx, "##tab_bar", 0, tab_height, 0) then
        return 0
    end
    
    local avail_width = r.ImGui_GetContentRegionAvail(ctx)
    local tab_bg = PackColorToU32(0.15, 0.15, 0.15, 1.0)
    local tab_active_bg = PackColorToU32(0.25, 0.25, 0.25, 1.0)
    local tab_hover_bg = PackColorToU32(0.2, 0.2, 0.2, 1.0)
    local tab_text = PackColorToU32(0.8, 0.8, 0.8, 1.0)
    local tab_active_text = PackColorToU32(1.0, 1.0, 1.0, 1.0)
    
    for i, tab in ipairs(state.tabs) do
        if i > 1 then
            r.ImGui_SameLine(ctx, 0, 2)
        end
        
        local is_active = (i == state.active_tab_index)
        local tab_name = tab.name or ("Tab " .. i)
        
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), is_active and tab_active_bg or tab_bg)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), tab_hover_bg)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), tab_active_bg)
        r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), is_active and tab_active_text or tab_text)
        
        local tab_label = tab_name .. "##tab_" .. i
        if r.ImGui_Button(ctx, tab_label, tab_min_width, tab_height - 4) then
            if state.active_tab_index ~= i then
                if state.tabs[state.active_tab_index] then
                    state.tabs[state.active_tab_index].text = state.text
                    state.tabs[state.active_tab_index].images = state.images
                    state.tabs[state.active_tab_index].strokes = state.strokes
                    state.tabs[state.active_tab_index].font_size = state.font_size
                    state.tabs[state.active_tab_index].line_colors = state.line_colors
                    -- The alignment belongs to the tab being left, exactly like
                    -- its size and colours. Without this the outgoing tab never
                    -- kept its own, so every tab ended up sharing one.
                    state.tabs[state.active_tab_index].align = state.text_align
                end
                state.active_tab_index = i
                state.text = state.tabs[i].text or ""
                state.images = state.tabs[i].images or {}
                state.strokes = state.tabs[i].strokes or {}
                state.line_colors = state.tabs[i].line_colors or {}
                local tab_align = state.tabs[i].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                local tab_fs = state.tabs[i].font_size
                if tab_fs and tab_fs ~= state.font_size then
                    state.font_size = tab_fs
                    BuildFont()
                end
                
                for _, img in ipairs(state.images) do
                    if img.path then
                        img.texture = r.ImGui_CreateImage(img.path)
                        if img.texture then
                            local w, h = r.ImGui_Image_GetSize(img.texture)
                            img.width = w
                            img.height = h
                        end
                    end
                end
                
                state.dirty = true
                state.last_edit_time = r.time_precise()
                SaveNotebook()
                state.editor = nil
                local new_editor = EnsureEditorState()
                new_editor.request_focus = true
            end
        end
        
        r.ImGui_PopStyleColor(ctx, 4)
        
        if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
            r.ImGui_OpenPopup(ctx, "tab_menu_" .. i)
        end
        
        if r.ImGui_BeginPopup(ctx, "tab_menu_" .. i) then
            r.ImGui_Text(ctx, "Tab: " .. tab_name)
            r.ImGui_Separator(ctx)
            
            if r.ImGui_MenuItem(ctx, "Rename") then
                state.renaming_tab_index = i
                state.renaming_tab_name = tab_name
            end
            
            if #state.tabs > 1 then
                if r.ImGui_MenuItem(ctx, "Delete") then
                    if state.tabs[state.active_tab_index] and state.active_tab_index ~= i then
                        state.tabs[state.active_tab_index].text = state.text
                        state.tabs[state.active_tab_index].images = state.images
                        state.tabs[state.active_tab_index].strokes = state.strokes
                        state.tabs[state.active_tab_index].font_size = state.font_size
                        state.tabs[state.active_tab_index].line_colors = state.line_colors
                        state.tabs[state.active_tab_index].align = state.text_align
                    end
                    
                    table.remove(state.tabs, i)
                    
                    if state.active_tab_index == i then
                        state.active_tab_index = math.max(1, i - 1)
                        state.text = state.tabs[state.active_tab_index].text or ""
                        state.images = state.tabs[state.active_tab_index].images or {}
                        state.strokes = state.tabs[state.active_tab_index].strokes or {}
                        state.line_colors = state.tabs[state.active_tab_index].line_colors or {}
                -- Alignment belongs to the tab, like its size and colours, so it
                -- has to be picked up here too or the previous tab's setting stays
                -- on screen and gets written over this one on the next save.
                local tab_align = state.tabs[state.active_tab_index].align
                if tab_align == "left" or tab_align == "center" or tab_align == "right" then
                    state.text_align = tab_align
                end
                        local tab_fs = state.tabs[state.active_tab_index].font_size
                        if tab_fs and tab_fs ~= state.font_size then
                            state.font_size = tab_fs
                            BuildFont()
                        end
                        
                        for _, img in ipairs(state.images) do
                            if img.path then
                                img.texture = r.ImGui_CreateImage(img.path)
                                if img.texture then
                                    local w, h = r.ImGui_Image_GetSize(img.texture)
                                    img.width = w
                                    img.height = h
                                end
                            end
                        end
                    elseif state.active_tab_index > i then
                        state.active_tab_index = state.active_tab_index - 1
                    end
                    
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                    
                    state.editor = nil
                    local new_editor = EnsureEditorState()
                    new_editor.request_focus = true
                end
            end
            
            r.ImGui_EndPopup(ctx)
        end
    end
    
    if state.renaming_tab_index and state.tabs[state.renaming_tab_index] then
        r.ImGui_OpenPopup(ctx, "Rename Tab")
        if r.ImGui_BeginPopupModal(ctx, "Rename Tab", true, r.ImGui_WindowFlags_AlwaysAutoResize()) then
            r.ImGui_Text(ctx, "Enter new name:")
            local changed, new_name = r.ImGui_InputText(ctx, "##rename_input", state.renaming_tab_name)
            if changed then
                state.renaming_tab_name = new_name
            end
            
            r.ImGui_Separator(ctx)
            
            if r.ImGui_Button(ctx, "OK", 120, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter()) then
                if state.renaming_tab_name ~= "" then
                    state.tabs[state.renaming_tab_index].name = state.renaming_tab_name
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                end
                state.renaming_tab_index = nil
                state.renaming_tab_name = ""
                r.ImGui_CloseCurrentPopup(ctx)
            end
            
            r.ImGui_SameLine(ctx)
            if r.ImGui_Button(ctx, "Cancel", 120, 0) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) then
                state.renaming_tab_index = nil
                state.renaming_tab_name = ""
                r.ImGui_CloseCurrentPopup(ctx)
            end
            
            r.ImGui_EndPopup(ctx)
        end
    end
    
    r.ImGui_SameLine(ctx, 0, 2)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), tab_bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), tab_hover_bg)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), tab_active_bg)
    if r.ImGui_Button(ctx, "+##add_tab", add_button_width, tab_height - 4) then
        if state.tabs[state.active_tab_index] then
            state.tabs[state.active_tab_index].text = state.text
            state.tabs[state.active_tab_index].images = state.images
            state.tabs[state.active_tab_index].strokes = state.strokes
            state.tabs[state.active_tab_index].font_size = state.font_size
            state.tabs[state.active_tab_index].line_colors = state.line_colors
            state.tabs[state.active_tab_index].align = state.text_align
        end
        -- A new tab starts from what is on screen, alignment included.
        table.insert(state.tabs, {name = "Tab " .. (#state.tabs + 1), text = "", images = {}, strokes = {}, font_size = state.font_size, line_colors = {}, align = state.text_align})
        state.active_tab_index = #state.tabs
        state.text = ""
        state.images = state.tabs[state.active_tab_index].images  
        state.strokes = state.tabs[state.active_tab_index].strokes
        state.line_colors = {}
        state.dirty = true
        state.last_edit_time = r.time_precise()
        SaveNotebook()
        state.editor = nil
        local new_editor = EnsureEditorState()
        new_editor.request_focus = true
    end
    r.ImGui_PopStyleColor(ctx, 3)
    if r.ImGui_IsItemHovered(ctx) then
        r.ImGui_SetTooltip(ctx, "Add new tab")
    end
    
    r.ImGui_EndChild(ctx)
    
    return tab_height - 15
end

local function DrawEditor()
    local tab_bar_height = DrawTabBar()
    
    local editor = EnsureEditorState()
    local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
    local editor_w = math.max(220, avail_w)
    local status_height = state.show_status and StatusBarConstants.height or 0
    local margin = (tab_bar_height > 0) and 0 or (EditorConstants.scroll_margin or 0)
    local extra_margin = (tab_bar_height > 0) and 0 or 8
    local editor_h = math.max(200, avail_h - status_height - margin - extra_margin - tab_bar_height)

    local using_custom_font = font ~= nil
    if using_custom_font then
        r.ImGui_PushFont(ctx, font, state.font_size)
    end

    local line_height = r.ImGui_GetTextLineHeight(ctx)
    local wrap_width = editor_w - (EditorConstants.padding_x * 2)
    if wrap_width < 32 then wrap_width = 32 end
    local max_text_height = math.max(0, editor_h - EditorConstants.padding_y)

    -- Images are positioned and hit-tested here but painted at the very end of
    -- this block. The editor fills its whole background further down, which
    -- would paint straight over anything drawn before it -- that is what the
    -- foreground draw list used to sidestep, at the cost of covering popups too.
    local pending_image_draws = {}

    local layout = BuildEditorLayout(ctx, state.text, wrap_width, line_height)
    local text_changed = HandleEditorInput(ctx, editor, layout, wrap_width, line_height, max_text_height, state.can_edit)
    if text_changed then
        layout = BuildEditorLayout(ctx, state.text, wrap_width, line_height)
    end

    local total_content_height = (layout.total_height or 0) + EditorConstants.padding_y * 2
    for _, img in ipairs(state.images) do
        if img.width and img.width > 0 and img.height and img.height > 0 then
            local max_width = 150
            local base_img_h = img.height
            if img.width > max_width then
                base_img_h = base_img_h * (max_width / img.width)
            end
            local img_h = base_img_h * ((img.scale or 100) / 100.0)
            local img_bottom = (img.pos_y or 0) + img_h + EditorConstants.padding_y
            if img_bottom > total_content_height then
                total_content_height = img_bottom
            end
        end
    end
    local max_scroll = math.max(0, total_content_height - editor_h)
    if type(editor.scroll_y) ~= "number" then editor.scroll_y = 0 end
    if editor.scroll_y > max_scroll then editor.scroll_y = max_scroll end
    if editor.scroll_y < 0 then editor.scroll_y = 0 end

    local child_flags = 0
    if r.ImGui_WindowFlags_NoScrollbar then
        child_flags = child_flags | r.ImGui_WindowFlags_NoScrollbar()
    end
    if r.ImGui_WindowFlags_NoScrollWithMouse then
        child_flags = child_flags | r.ImGui_WindowFlags_NoScrollWithMouse()
    end
    local border = 0
    
    if r.ImGui_BeginChild(ctx, "##notebook_editor", editor_w, editor_h, border, child_flags) then
        local area_x, area_y = r.ImGui_GetCursorScreenPos(ctx)
    local can_edit = state.can_edit and true or false
    local content_height = math.max(0, editor_h - margin)
    local image_hovered = false
    
    for i, img in ipairs(state.images) do
        if img.texture and img.width > 0 and img.height > 0 then
            local max_width = 150
            local base_img_w = img.width
            local base_img_h = img.height
            if base_img_w > max_width then
                local scale = max_width / base_img_w
                base_img_w = max_width
                base_img_h = base_img_h * scale
            end
            local user_scale = (img.scale or 100) / 100.0
            local img_w = base_img_w * user_scale
            local img_h = base_img_h * user_scale

            local cursor_x, cursor_y = r.ImGui_GetCursorPos(ctx)

            r.ImGui_SetCursorPos(ctx, img.pos_x, img.pos_y)

            local button_id = "##image_drag_" .. img.id
            r.ImGui_InvisibleButton(ctx, button_id, img_w, img_h)

            if r.ImGui_IsItemHovered(ctx) and r.ImGui_MouseCursor_Hand then
                r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_Hand())
            end

            if r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, 0) then
                if not img.dragging then
                    img.dragging = true
                    state.selected_image_id = img.id
                end

                local delta_x, delta_y = r.ImGui_GetMouseDragDelta(ctx, 0)
                if delta_x ~= 0 or delta_y ~= 0 then
                    local prev_x = img.pos_x
                    local prev_y = img.pos_y
                    local new_x = prev_x + delta_x
                    local new_y = prev_y + delta_y

                    local max_x = math.max(0, editor_w - img_w)
                    local max_y = math.max(0, editor_h - img_h)
                    local clamped_x = math.max(0, math.min(max_x, new_x))
                    local clamped_y = math.max(0, math.min(max_y, new_y))
                    if clamped_x ~= prev_x or clamped_y ~= prev_y then
                        img.pos_x = clamped_x
                        img.pos_y = clamped_y
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    else
                        img.pos_x = clamped_x
                        img.pos_y = clamped_y
                    end

                    r.ImGui_ResetMouseDragDelta(ctx, 0)
                end
            elseif img.dragging and not r.ImGui_IsMouseDown(ctx, 0) then
                img.dragging = false
                if state.dirty then
                    SaveNotebook()
                end
            end

            if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 0) and not img.dragging then
                state.selected_image_id = img.id
            end

            if r.ImGui_IsItemHovered(ctx) and not img.dragging then
                local tooltip = string.format("Image %d\nDrag to move\nRight-click for options", img.id)
                if state.selected_image_id == img.id then
                    tooltip = tooltip .. "\n(Selected)"
                end
                r.ImGui_SetTooltip(ctx, tooltip)
            end

            if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, 1) then
                state.selected_image_id = img.id
                image_hovered = true
                r.ImGui_OpenPopup(ctx, "image_context_" .. img.id)
            end

            local popup_id = "image_context_" .. img.id
            if r.ImGui_BeginPopup(ctx, popup_id) then
                r.ImGui_Text(ctx, string.format("Image %d", img.id))
                r.ImGui_Separator(ctx)
                r.ImGui_Text(ctx, "Image Size:")
                r.ImGui_PushItemWidth(ctx, 200)
                local scale_changed, new_scale = r.ImGui_SliderInt(ctx, "##image_scale_" .. img.id, img.scale or 100, 10, 200, "%d%%")
                r.ImGui_PopItemWidth(ctx)
                if scale_changed and new_scale ~= img.scale then
                    img.scale = new_scale
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                end
                
                r.ImGui_Separator(ctx)
                
                if r.ImGui_MenuItem(ctx, "Remove This Image") then
                    RemoveImage(img.id)
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                    SaveNotebook()
                end
                
                if #state.images > 1 then
                    r.ImGui_Separator(ctx)
                    if r.ImGui_MenuItem(ctx, "Remove All Images") then
                        ClearAllImages()
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                        SaveNotebook()
                    end
                end
                
                r.ImGui_EndPopup(ctx)
            end

            r.ImGui_SetCursorPos(ctx, img.pos_x, img.pos_y)
            r.ImGui_InvisibleButton(ctx, "##image_" .. img.id, img_w, img_h)
            
            local texture_valid = false
            if img.texture then
                texture_valid = r.ValidatePtr(img.texture, "ImGui_Image*")
            end
            
            if not texture_valid and img.path then
                img.texture = r.ImGui_CreateImage(img.path)
                if img.texture then
                    local w, h = r.ImGui_Image_GetSize(img.texture)
                    img.width = w
                    img.height = h
                    texture_valid = true
                end
            end
            
            if not texture_valid then
                goto continue_image_loop
            end
            
            if r.ImGui_DrawList_AddImage then
                local scroll_x = r.ImGui_GetScrollX(ctx)
                local scroll_y = editor.scroll_y
                pending_image_draws[#pending_image_draws + 1] = {
                    texture = img.texture,
                    selected = state.selected_image_id == img.id,
                    min_x = area_x + img.pos_x - scroll_x,
                    min_y = area_y + img.pos_y - scroll_y,
                    w = img_w,
                    h = img_h
                }
            else
                r.ImGui_SetCursorPos(ctx, img.pos_x, img.pos_y)
                r.ImGui_Image(ctx, img.texture, img_w, img_h)
            end
            
            r.ImGui_SetCursorPos(ctx, cursor_x, cursor_y)
            
            ::continue_image_loop::
        end
    end

        if editor.request_focus then
            if has_clear_active then
                r.ImGui_ClearActiveID(ctx)
            end
            r.ImGui_SetKeyboardFocusHere(ctx)
            editor.active = true
        end

        r.ImGui_InvisibleButton(ctx, "##editor_capture", editor_w, content_height)
        local hovered = r.ImGui_IsItemHovered(ctx)
        local active = r.ImGui_IsItemActive(ctx)
        local io = r.ImGui_GetIO and r.ImGui_GetIO(ctx) or nil
        local shift_down = IsShiftDown(io)

        if max_scroll > 0 and hovered and not editor.scrollbar_dragging and r.ImGui_GetMouseWheel then
            local wheel_v = select(1, r.ImGui_GetMouseWheel(ctx))
            if wheel_v and wheel_v ~= 0 then
                editor.scroll_y = math.max(0, math.min(max_scroll, editor.scroll_y - wheel_v * line_height * 3))
            end
        end

        local scrollbar = nil
        local scrollbar_active = false
        if max_scroll > 0 then
            local sb_width = 8
            local sb_margin = 3
            local sb_x2 = area_x + editor_w - sb_margin
            local sb_x1 = sb_x2 - sb_width
            local sb_y1 = area_y + sb_margin + 6
            local sb_y2 = area_y + editor_h - sb_margin - 6
            local track_h = sb_y2 - sb_y1
            if track_h > 12 then
                local content_h = editor_h + max_scroll
                local thumb_h = math.max(24, track_h * (editor_h / content_h))
                if thumb_h > track_h then thumb_h = track_h end
                local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
                local hot_x1 = sb_x1 - 4
                local denom = track_h - thumb_h
                local ratio = max_scroll > 0 and (editor.scroll_y / max_scroll) or 0
                local thumb_y1 = sb_y1 + denom * ratio
                local thumb_y2 = thumb_y1 + thumb_h
                local over_thumb = mouse_x >= hot_x1 and mouse_x <= sb_x2 + 2 and mouse_y >= thumb_y1 and mouse_y <= thumb_y2
                local over_track = mouse_x >= hot_x1 and mouse_x <= sb_x2 + 2 and mouse_y >= sb_y1 and mouse_y <= sb_y2

                if r.ImGui_IsMouseClicked(ctx, 0) then
                    if over_thumb then
                        editor.scrollbar_dragging = true
                        editor.scrollbar_drag_offset = mouse_y - thumb_y1
                    elseif over_track then
                        editor.scrollbar_dragging = true
                        editor.scrollbar_drag_offset = thumb_h * 0.5
                        local r2 = denom > 0 and ((mouse_y - thumb_h * 0.5 - sb_y1) / denom) or 0
                        editor.scroll_y = math.max(0, math.min(max_scroll, r2 * max_scroll))
                    end
                end

                if editor.scrollbar_dragging then
                    if r.ImGui_IsMouseDown(ctx, 0) then
                        local new_y1 = mouse_y - (editor.scrollbar_drag_offset or 0)
                        local r2 = denom > 0 and ((new_y1 - sb_y1) / denom) or 0
                        editor.scroll_y = math.max(0, math.min(max_scroll, r2 * max_scroll))
                    else
                        editor.scrollbar_dragging = false
                    end
                end

                scrollbar_active = editor.scrollbar_dragging or over_thumb or over_track
                scrollbar = {
                    x1 = sb_x1, x2 = sb_x2, y1 = sb_y1, y2 = sb_y2,
                    thumb_h = thumb_h, track_h = track_h,
                    hover = over_thumb or editor.scrollbar_dragging,
                }
            end
        else
            editor.scrollbar_dragging = false
        end

        if can_edit and hovered and not image_hovered and r.ImGui_IsMouseClicked(ctx, 1) then
            r.ImGui_OpenPopup(ctx, "editor_context_menu")
        end

        if r.ImGui_BeginPopup(ctx, "editor_context_menu") then
            local has_sel = HasSelection(editor)
            local sel_text = has_sel and GetSelectedText(editor) or nil

            -- Top of the menu, in the Workbench's order: Bold, then images.
            if r.ImGui_MenuItem(ctx, "Bold", "Ctrl+B", false, can_edit) then
                ToggleBoldFormatting(editor)
            end
            if r.ImGui_MenuItem(ctx, "Add Image", nil, false, can_edit and r.JS_Dialog_BrowseForOpenFiles ~= nil) then
                local ok, path = r.JS_Dialog_BrowseForOpenFiles("Select Image", "", "*.png;*.jpg;*.jpeg;*.bmp;*.gif", "Images", false)
                if ok and path and path ~= "" then
                    if AddImage(path) then
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                        SaveNotebook()
                    else
                        r.ShowMessageBox("Failed to load image. Please check if the file format is supported.", "TK Notebook", 0)
                    end
                end
            end
            if #state.images > 0 then
                if r.ImGui_MenuItem(ctx, "Remove All Images", nil, false, can_edit) then
                    ClearAllImages()
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
            end
            r.ImGui_Separator(ctx)

            if r.ImGui_MenuItem(ctx, "Cut", "Ctrl+X", false, has_sel and can_edit) then
                if sel_text and sel_text ~= "" then
                    WriteClipboardText(sel_text)
                    PushUndoState(true)
                    DeleteSelection(editor)
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
            end
            if r.ImGui_MenuItem(ctx, "Copy", "Ctrl+C", false, has_sel) then
                if sel_text and sel_text ~= "" then
                    WriteClipboardText(sel_text)
                end
            end
            if r.ImGui_MenuItem(ctx, "Paste", "Ctrl+V", false, can_edit) then
                local clip = ReadClipboardText()
                if clip and clip ~= "" then
                    clip = NormalizeLineEndings(clip)
                    if clip ~= "" then
                        PushUndoState(true)
                        if HasSelection(editor) then
                            DeleteSelection(editor)
                        end
                        local new_text, new_caret = InsertTextAtCaret(state.text, editor.caret, clip)
                        state.text = new_text
                        editor.caret = new_caret
                        ClearSelection(editor)
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    end
                end
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "Undo", "Ctrl+Z", false, #state.undo_stack > 0) then
                PerformUndo()
            end
            if r.ImGui_MenuItem(ctx, "Redo", "Ctrl+Y", false, #state.redo_stack > 0) then
                PerformRedo()
            end
            r.ImGui_Separator(ctx)
            local ctx_first, ctx_last = GetColorTargetLines(editor)
            local ctx_count = ctx_last - ctx_first + 1

            -- Same submenu, same wording and same order as the Workbench Notes
            -- module, so the two right-click menus read alike.
            if r.ImGui_BeginMenu(ctx, "List Mode") then
                local function ApplyMode(mode)
                    PushUndoState(true)
                    local new_text, new_caret = ApplyListModeToLines(state.text, ctx_first, ctx_last, editor.caret, mode)
                    state.text = new_text
                    editor.caret = ClampToText(new_caret)
                    ClearSelection(editor, editor.caret)
                    state.list_mode = mode
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
                if r.ImGui_MenuItem(ctx, "None", nil, state.list_mode == "none") then ApplyMode("none") end
                if r.ImGui_MenuItem(ctx, "Bullet (•)", nil, state.list_mode == "bullet") then ApplyMode("bullet") end
                if r.ImGui_MenuItem(ctx, "Numbered (1. 2. 3.)", nil, state.list_mode == "numbered") then ApplyMode("numbered") end
                if r.ImGui_MenuItem(ctx, "Checkbox ([ ])", nil, state.list_mode == "checkbox") then ApplyMode("checkbox") end
                r.ImGui_Separator(ctx)
                -- The Workbench ticks a box by clicking it; this editor has no
                -- click targets in the text, so the same thing is offered here.
                if r.ImGui_MenuItem(ctx, ctx_count > 1 and "Toggle Checkboxes" or "Toggle Checkbox") then
                    PushUndoState(true)
                    state.text = ToggleCheckboxOnLines(state.text, ctx_first, ctx_last)
                    editor.caret = ClampToText(editor.caret)
                    ClearSelection(editor, editor.caret)
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
                if state.text:find("%[[xX]%]%s") then
                    if r.ImGui_MenuItem(ctx, "Clear Checked Boxes") then
                        PushUndoState(true)
                        state.text = ClearCheckedBoxes(state.text)
                        editor.caret = ClampToText(editor.caret)
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    end
                end
                r.ImGui_EndMenu(ctx)
            end

            if r.ImGui_BeginMenu(ctx, ctx_count > 1 and string.format("Line color (%d lines)", ctx_count) or "Line color") then
                for _, preset in ipairs(TEXT_COLOR_PRESETS) do
                    local is_set = state.line_colors[ctx_first] == preset.hex
                    if r.ImGui_MenuItem(ctx, preset.name, nil, is_set) then
                        for ln = ctx_first, ctx_last do state.line_colors[ln] = preset.hex end
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    end
                end
                local ctx_has_color = false
                for ln = ctx_first, ctx_last do
                    if state.line_colors[ln] then ctx_has_color = true break end
                end
                if ctx_has_color then
                    r.ImGui_Separator(ctx)
                    if r.ImGui_MenuItem(ctx, ctx_count > 1 and "Reset line colors" or "Reset line color") then
                        for ln = ctx_first, ctx_last do state.line_colors[ln] = nil end
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    end
                end
                if next(state.line_colors or {}) then
                    if r.ImGui_MenuItem(ctx, "Reset All Line Colors") then
                        for ln in pairs(state.line_colors) do state.line_colors[ln] = nil end
                        state.dirty = true
                        state.last_edit_time = r.time_precise()
                    end
                end
                r.ImGui_EndMenu(ctx)
            end
            r.ImGui_Separator(ctx)
            if r.ImGui_MenuItem(ctx, "Select All", "Ctrl+A", false, #state.text > 0) then
                editor.selection_anchor = 0
                editor.selection_start = 0
                editor.selection_end = #state.text
                editor.caret = #state.text
                editor.scroll_to_caret = true
            end
            r.ImGui_EndPopup(ctx)
        end

        if can_edit and r.ImGui_IsItemClicked(ctx) and not scrollbar_active then
            state.selected_image_id = nil
            
            editor.active = true
            editor.request_focus = true
            editor.blink_visible = true
            editor.blink_time = r.time_precise()
            local previous_caret = editor.caret or 0
            local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
            local scroll_y = editor.scroll_y
            local local_x = mouse_x - (area_x + EditorConstants.padding_x)
            local local_y = mouse_y - (area_y + EditorConstants.padding_y) + scroll_y

            -- Clicking the box itself ticks it, as it does in the Workbench,
            -- instead of just dropping the caret there. Only without Shift, so
            -- extending a selection over a list still works.
            local checkbox_line = (not shift_down)
                and CheckboxLineAtMouse(layout, local_x, local_y, wrap_width, state.text_align) or nil
            if checkbox_line then
                PushUndoState(true)
                state.text = ToggleCheckboxOnLines(state.text, checkbox_line, checkbox_line)
                editor.caret = ClampToText(editor.caret)
                ClearSelection(editor, editor.caret)
                editor.mouse_selecting = false
                state.dirty = true
                state.last_edit_time = r.time_precise()
                goto checkbox_handled
            end

            local caret_pos, relative_x = CaretFromMouse(layout, local_x, local_y, wrap_width, state.text_align)
            local new_caret = ClampCaret(state.text, caret_pos)
            if shift_down then
                editor.selection_anchor = ClampToText(editor.selection_anchor or previous_caret)
                editor.selection_start = editor.selection_anchor
                editor.selection_end = new_caret
                editor.caret = new_caret
                editor.mouse_selecting = false
            else
                editor.caret = new_caret
                editor.selection_anchor = new_caret
                editor.selection_start = new_caret
                editor.selection_end = new_caret
                editor.mouse_selecting = true
            end
            editor.preferred_x = relative_x
            editor.scroll_to_caret = true
            ::checkbox_handled::
        end

        if editor.request_focus then
            editor.request_focus = false
        end

        if can_edit and editor.mouse_selecting then
            if r.ImGui_IsMouseDown(ctx, 0) then
                local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
                local scroll_y = editor.scroll_y
                local local_x = mouse_x - (area_x + EditorConstants.padding_x)
                local local_y = mouse_y - (area_y + EditorConstants.padding_y) + scroll_y
                local caret_pos, relative_x = CaretFromMouse(layout, local_x, local_y, wrap_width, state.text_align)
                local new_caret = ClampCaret(state.text, caret_pos)
                editor.caret = new_caret
                editor.selection_start = editor.selection_anchor or new_caret
                editor.selection_end = new_caret
                editor.preferred_x = relative_x
                editor.scroll_to_caret = true
                editor.blink_visible = true
                editor.blink_time = r.time_precise()
            else
                editor.mouse_selecting = false
            end
        else
            editor.mouse_selecting = false
        end

        NormalizeSelection(editor)

        if not can_edit then
            editor.active = false
        elseif not r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_ChildWindows()) then
            editor.active = active and true or false
        else
            editor.active = true
        end

        local draw_list = r.ImGui_GetWindowDrawList(ctx)
        local scroll_y = editor.scroll_y
        
        local base_bg = state.track_bg_color or 0x202020FF
        local hover_bg = state.track_bg_color_hover or 0x303030FF
        local border_color = state.track_bg_color_border or 0x3A3A3AFF
        
        -- Use custom color for Project/Global mode with brightness adjustment
        if state.mode == "project" and state.project_bg_color then
            local brightness = state.project_bg_brightness or 1.0
            local r = math.min(1.0, state.project_bg_color.r * brightness)
            local g = math.min(1.0, state.project_bg_color.g * brightness)
            local b = math.min(1.0, state.project_bg_color.b * brightness)
            base_bg = PackColorToU32(r, g, b, state.project_bg_color.a)
        elseif state.mode == "global" and state.global_bg_color then
            local brightness = state.global_bg_brightness or 1.0
            local r = math.min(1.0, state.global_bg_color.r * brightness)
            local g = math.min(1.0, state.global_bg_color.g * brightness)
            local b = math.min(1.0, state.global_bg_color.b * brightness)
            base_bg = PackColorToU32(r, g, b, state.global_bg_color.a)
        end
        
        -- A note colour picked for this tab overrides the per-mode background,
        -- unless this tab is set to follow the track or item colour -- which is
        -- what base_bg already holds at this point.
        if state.note_color and state.use_context_color ~= true then
            base_bg = state.note_color
        end

        local bg_color = base_bg
        if not can_edit then
            bg_color = ApplyAlpha(bg_color, 0.6) or bg_color
            border_color = ApplyAlpha(border_color, 0.5) or border_color
        end
        local inset = 0.5
        local rounding = 12.0
        local left = area_x + inset
        local top = area_y + inset
        local right = area_x + editor_w - inset
        local bottom = area_y + editor_h - inset
        if right - left < 2 then right = left + 2 end
        if bottom - top < 2 then bottom = top + 2 end
        local max_rounding = math.min((right - left) * 0.5, (bottom - top) * 0.5)
        if rounding > max_rounding then rounding = max_rounding end
        r.ImGui_DrawList_AddRectFilled(draw_list, left, top, right, bottom, bg_color, rounding)
        r.ImGui_DrawList_AddRect(draw_list, left, top, right, bottom, border_color, rounding, 0, 1.0)

        r.ImGui_DrawList_PushClipRect(draw_list, area_x, area_y, area_x + editor_w, area_y + editor_h, true)

    DrawSelectionHighlights(draw_list, editor, layout, area_x, area_y, scroll_y, line_height, wrap_width, state.text_align)

        local text_color = GetEditorTextColor()
        local has_line_colors = false
        for _ in pairs(state.line_colors) do has_line_colors = true; break end
        
        for idx, line in ipairs(layout.lines) do
            local line_offset = CalculateLineOffset(line, wrap_width, state.text_align)
            local base_x = area_x + EditorConstants.padding_x + line_offset
            local line_y = area_y + EditorConstants.padding_y - scroll_y + (line.y or (idx - 1) * line_height)
            local lh = line.height or line_height
            
            local line_color = text_color
            if has_line_colors and line.start_byte then
                local src_line = GetSourceLineFromByte(state.text, line.start_byte)
                if state.line_colors[src_line] then
                    line_color = state.line_colors[src_line]
                end
            end
            
            local fragments = line.fragments
            if fragments and #fragments > 0 then
                for _, fragment in ipairs(fragments) do
                    local fragment_text = fragment.text
                    if fragment_text and fragment_text ~= "" then
                        local fragment_x = base_x + (fragment.x or 0)
                        local frag_size = fragment.size or state.font_size
                        local frag_h = line_height * (frag_size / (state.font_size or 14))
                        local frag_y = line_y + EDITOR_BASELINE_RATIO * (lh - frag_h)
                        DrawTextFragment(draw_list, fragment_x, frag_y, line_color, fragment_text, fragment.bold, frag_size)
                    end
                end
            elseif line.text and line.text ~= "" then
                r.ImGui_DrawList_AddText(draw_list, base_x, line_y, line_color, line.text)
            end
        end

        local caret_line_idx, caret_x, caret_y = LocateCaret(layout, editor.caret)
        if caret_line_idx then
            local caret_line = layout.lines[caret_line_idx]
            local caret_h = (caret_line and caret_line.height) or line_height
            local now = r.time_precise()
            if editor.active then
                if now - (editor.blink_time or now) >= EditorConstants.blink_interval then
                    editor.blink_visible = not editor.blink_visible
                    editor.blink_time = now
                end
            else
                editor.blink_visible = false
            end

            if editor.scroll_to_caret then
                local caret_top = caret_y + EditorConstants.padding_y
                local caret_bottom = caret_top + caret_h
                local visible_top = scroll_y
                local visible_bottom = scroll_y + editor_h
                if caret_top < visible_top then
                    editor.scroll_y = caret_top
                elseif caret_bottom > visible_bottom then
                    local target_scroll = caret_bottom - editor_h
                    if target_scroll < 0 then target_scroll = 0 end
                    editor.scroll_y = target_scroll
                end
                if editor.scroll_y < 0 then editor.scroll_y = 0 end
                if editor.scroll_y > max_scroll then editor.scroll_y = max_scroll end
                scroll_y = editor.scroll_y
                editor.scroll_to_caret = false
            end

            if editor.active and editor.blink_visible then
                local caret_offset = CalculateLineOffset(caret_line, wrap_width, state.text_align)
                local caret_screen_x = area_x + EditorConstants.padding_x + caret_offset + caret_x
                local caret_screen_y = area_y + EditorConstants.padding_y - scroll_y + caret_y
                local caret_color = text_color
                r.ImGui_DrawList_AddLine(draw_list, caret_screen_x, caret_screen_y, caret_screen_x, caret_screen_y + caret_h, caret_color, EditorConstants.caret_width)
            end
        end

        if not can_edit then
            local overlay = "Select a track to edit"
            local overlay_w, overlay_h = r.ImGui_CalcTextSize(ctx, overlay)
            local overlay_x = area_x + math.max(0, (editor_w - overlay_w) * 0.5)
            local overlay_y = area_y + math.max(0, (editor_h - overlay_h) * 0.5)
            local overlay_color = ApplyAlpha(text_color, 0.45) or text_color
            r.ImGui_DrawList_AddText(draw_list, overlay_x, overlay_y, overlay_color, overlay)
        end

        r.ImGui_DrawList_PopClipRect(draw_list)

        if scrollbar then
            local ratio = max_scroll > 0 and (editor.scroll_y / max_scroll) or 0
            local thumb_y1 = scrollbar.y1 + (scrollbar.track_h - scrollbar.thumb_h) * ratio
            local thumb_y2 = thumb_y1 + scrollbar.thumb_h
            local sb_round = (scrollbar.x2 - scrollbar.x1) * 0.5
            local track_color = ApplyAlpha(0xFFFFFFFF, 0.07) or 0xFFFFFF12
            local thumb_color = scrollbar.hover and (ApplyAlpha(0xFFFFFFFF, 0.55) or 0xFFFFFF8C) or (ApplyAlpha(0xFFFFFFFF, 0.28) or 0xFFFFFF47)
            r.ImGui_DrawList_AddRectFilled(draw_list, scrollbar.x1, scrollbar.y1, scrollbar.x2, scrollbar.y2, track_color, sb_round)
            r.ImGui_DrawList_AddRectFilled(draw_list, scrollbar.x1, thumb_y1, scrollbar.x2, thumb_y2, thumb_color, sb_round)
        end
        
        for _, stroke in ipairs(state.strokes) do
            if stroke.points and #stroke.points > 1 then
                local color = PackColorToU32(stroke.color.r or 1, stroke.color.g or 0, stroke.color.b or 0, stroke.color.a or 1)
                for i = 1, #stroke.points - 1 do
                    local p1 = stroke.points[i]
                    local p2 = stroke.points[i + 1]
                    local x1 = area_x + p1.x
                    local y1 = area_y + p1.y - scroll_y
                    local x2 = area_x + p2.x
                    local y2 = area_y + p2.y - scroll_y
                    r.ImGui_DrawList_AddLine(draw_list, x1, y1, x2, y2, color, stroke.thickness or 2.0)
                end
            end
        end
        
        if state.drawing_enabled and can_edit then
            local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
            local is_mouse_down = r.ImGui_IsMouseDown(ctx, 0)
            
            if hovered and is_mouse_down and not state.is_drawing then
                state.is_drawing = true
                state.current_stroke = {}
                table.insert(state.current_stroke, {x = mouse_x - area_x, y = mouse_y - area_y + scroll_y})
            end
            
            if state.is_drawing and is_mouse_down then
                local last_point = state.current_stroke[#state.current_stroke]
                local new_x = mouse_x - area_x
                local new_y = mouse_y - area_y + scroll_y
                if not last_point or math.abs(new_x - last_point.x) > 1 or math.abs(new_y - last_point.y) > 1 then
                    table.insert(state.current_stroke, {x = new_x, y = new_y})
                end
            end
            
            if state.is_drawing and not is_mouse_down then
                if #state.current_stroke > 1 then
                    table.insert(state.strokes, {
                        points = state.current_stroke,
                        color = {r = state.drawing_color.r, g = state.drawing_color.g, b = state.drawing_color.b, a = state.drawing_color.a},
                        thickness = state.drawing_thickness
                    })
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
                state.is_drawing = false
                state.current_stroke = {}
            end
            
            if state.is_drawing and #state.current_stroke > 1 then
                local color = PackColorToU32(state.drawing_color.r, state.drawing_color.g, state.drawing_color.b, state.drawing_color.a)
                for i = 1, #state.current_stroke - 1 do
                    local p1 = state.current_stroke[i]
                    local p2 = state.current_stroke[i + 1]
                    local x1 = area_x + p1.x
                    local y1 = area_y + p1.y - scroll_y
                    local x2 = area_x + p2.x
                    local y2 = area_y + p2.y - scroll_y
                    r.ImGui_DrawList_AddLine(draw_list, x1, y1, x2, y2, color, state.drawing_thickness)
                end
            end
        end
        
        if state.eraser_mode and can_edit then
            local mouse_x, mouse_y = r.ImGui_GetMousePos(ctx)
            local is_mouse_down = r.ImGui_IsMouseDown(ctx, 0)
            
            local eraser_radius = 10
            r.ImGui_DrawList_AddCircle(draw_list, mouse_x, mouse_y, eraser_radius, PackColorToU32(1, 0.3, 0.3, 0.8), 0, 2.0)
            r.ImGui_DrawList_AddCircleFilled(draw_list, mouse_x, mouse_y, eraser_radius * 0.5, PackColorToU32(1, 0.3, 0.3, 0.3), 0)
            
            if hovered and is_mouse_down then
                local strokes_modified = false
                local new_strokes = {}
                
                for stroke_idx, stroke in ipairs(state.strokes) do
                    if stroke.points and #stroke.points > 1 then
                        local new_points = {}
                        local current_segment = {}
                        
                        for i, pt in ipairs(stroke.points) do
                            local px = area_x + pt.x
                            local py = area_y + pt.y - scroll_y
                            local dx = mouse_x - px
                            local dy = mouse_y - py
                            local dist = math.sqrt(dx * dx + dy * dy)
                            
                            if dist > eraser_radius then
                                table.insert(current_segment, pt)
                            else
                                if #current_segment > 1 then
                                    table.insert(new_strokes, {
                                        points = current_segment,
                                        color = stroke.color,
                                        thickness = stroke.thickness
                                    })
                                end
                                current_segment = {}
                                strokes_modified = true
                            end
                        end
                        
                        if #current_segment > 1 then
                            table.insert(new_strokes, {
                                points = current_segment,
                                color = stroke.color,
                                thickness = stroke.thickness
                            })
                        end
                    else
                        table.insert(new_strokes, stroke)
                    end
                end
                
                if strokes_modified then
                    state.strokes = new_strokes
                    state.dirty = true
                    state.last_edit_time = r.time_precise()
                end
            end
        end

    -- Painted last: over the editor background, the text and the drawings, but
    -- still inside this window's own layer, so a popup opened on top of them
    -- stays on top.
    if #pending_image_draws > 0 then
        local image_list = r.ImGui_GetWindowDrawList(ctx)
        if image_list then
            r.ImGui_DrawList_PushClipRect(image_list, area_x, area_y, area_x + editor_w, area_y + editor_h, true)
            for _, entry in ipairs(pending_image_draws) do
                local max_x = entry.min_x + entry.w
                local max_y = entry.min_y + entry.h
                r.ImGui_DrawList_AddImage(image_list, entry.texture, entry.min_x, entry.min_y, max_x, max_y,
                    0, 0, 1, 1, PackColorToU32(1.0, 1.0, 1.0, 1.0))
                if entry.selected then
                    r.ImGui_DrawList_AddRect(image_list, entry.min_x - 2, entry.min_y - 2, max_x + 2, max_y + 2,
                        PackColorToU32(0.2, 0.6, 1.0, 1.0), 0, 0, 2.0)
                end
            end
            r.ImGui_DrawList_PopClipRect(image_list)
        end
    end

    r.ImGui_SetCursorScreenPos(ctx, area_x, area_y + content_height)
    r.ImGui_Dummy(ctx, 0, 0)
        r.ImGui_EndChild(ctx)
    end

    if using_custom_font then
        r.ImGui_PopFont(ctx)
    end

    AutoSaveText()

    DrawStatusBar(status_height)
end

-- Focus toggle between the note and the arrange view, driven by the action
-- TK_Notes_Toggle_focus.lua so the user picks the shortcut in the Action list.
-- Two ways in:
--  * from REAPER: the action leaves a request in ExtState, picked up here on
--    the next frame (and TK Notes takes the keyboard);
--  * from inside TK Notes: this window captures the keyboard while typing,
--    so REAPER never sees the shortcut. The keys bound to the action are
--    therefore read from reaper-kb.ini and watched for here as well.
-- Moving real OS focus needs js_ReaScriptAPI. The window-matching part is the
-- same approach as TK Workbench's keyboard handling. Grouped in one table to
-- spare top-level local slots.
local NotesFocus = {
    ACTION_FILE = "TK_Notes_Toggle_focus.lua",
    chords = {},
    kb_next_read = 0,
    heartbeat_next = 0,
    was_focused = false,
    take_tries = nil,
    hwnd = nil,
    hold_until = 0,
    ignore_requests_until = 0,
}

function NotesFocus.normalize(path)
    return (tostring(path or ""):gsub("\\", "/"):gsub("/+", "/"):lower())
end

-- REAPER virtual-key codes (as stored in reaper-kb.ini) to ImGui key names.
NotesFocus.VK = {
    [8] = "Backspace", [9] = "Tab", [13] = "Enter", [27] = "Escape", [32] = "Space",
    [33] = "PageUp", [34] = "PageDown", [35] = "End", [36] = "Home",
    [37] = "LeftArrow", [38] = "UpArrow", [39] = "RightArrow", [40] = "DownArrow",
    [45] = "Insert", [46] = "Delete",
    [106] = "KeypadMultiply", [107] = "KeypadAdd", [109] = "KeypadSubtract",
    [110] = "KeypadDecimal", [111] = "KeypadDivide",
    [186] = "Semicolon", [187] = "Equal", [188] = "Comma", [189] = "Minus",
    [190] = "Period", [191] = "Slash", [192] = "GraveAccent",
    [219] = "LeftBracket", [220] = "Backslash", [221] = "RightBracket", [222] = "Apostrophe",
}

function NotesFocus.imgui_key(vk)
    local name = NotesFocus.VK[vk]
    if not name then
        if vk >= 65 and vk <= 90 then name = string.char(vk)
        elseif vk >= 48 and vk <= 57 then name = string.char(vk)
        elseif vk >= 96 and vk <= 105 then name = "Keypad" .. (vk - 96)
        elseif vk >= 112 and vk <= 123 then name = "F" .. (vk - 111)
        end
    end
    local fn = name and r["ImGui_Key_" .. name]
    return fn and fn() or nil
end

-- Re-read every few seconds so a shortcut assigned while TK Notes is open
-- starts working without a restart.
function NotesFocus.read_keymap()
    local now = r.time_precise()
    if now < NotesFocus.kb_next_read then return end
    NotesFocus.kb_next_read = now + 3
    NotesFocus.chords = {}
    if not (r.ImGui_IsKeyChordPressed and r.ImGui_Mod_Ctrl) then return end
    local file = io.open(RESOURCE_PATH .. "/reaper-kb.ini", "r")
    if not file then return end
    local scripts = NotesFocus.normalize(RESOURCE_PATH .. "/Scripts/")
    local wanted_name = NotesFocus.normalize(NotesFocus.ACTION_FILE)
    local id
    local keys = {}
    for line in file:lines() do
        local head = line:sub(1, 4)
        if head == "SCR " and not id then
            local section, sid, path = line:match('^SCR%s+%d+%s+(%d+)%s+(%S+)%s+"[^"]*"%s+"?([^"]+)"?')
            if section == "0" and path then
                local full = NotesFocus.normalize(path)
                if not full:match("^%a:/") and full:sub(1, 1) ~= "/" then full = scripts .. full end
                if full:sub(-#wanted_name - 1) == "/" .. wanted_name then id = sid end
            end
        elseif head == "KEY " then
            local mods, key, cmd, section = line:match("^KEY%s+(%d+)%s+(%d+)%s+(%S+)%s+(%d+)")
            if section == "0" then keys[#keys + 1] = { tonumber(mods), tonumber(key), cmd } end
        end
    end
    file:close()
    if not id then return end
    for _, k in ipairs(keys) do
        local mods, key, cmd = k[1], k[2], k[3]
        if cmd == "_" .. id and mods < 128 then
            -- Without the virtual-key flag the number is a character code.
            if mods & 1 == 0 then
                local ch = string.char(key % 256):upper():byte()
                key = ch
            end
            local ikey = NotesFocus.imgui_key(key)
            if ikey then
                local chord = ikey
                if mods & 4 ~= 0 then chord = chord | r.ImGui_Mod_Shift() end
                if mods & 8 ~= 0 then chord = chord | r.ImGui_Mod_Ctrl() end
                if mods & 16 ~= 0 then chord = chord | r.ImGui_Mod_Alt() end
                if mods & 32 ~= 0 and r.ImGui_Mod_Super then chord = chord | r.ImGui_Mod_Super() end
                NotesFocus.chords[#NotesFocus.chords + 1] = chord
            end
        end
    end
end

function NotesFocus.shortcut_pressed()
    for _, chord in ipairs(NotesFocus.chords) do
        if r.ImGui_IsKeyChordPressed(ctx, chord) then return true end
    end
    return false
end

function NotesFocus.has_js()
    return r.JS_Window_SetFocus and r.JS_Window_HandleFromAddress and r.JS_Window_ListAllChild
        and r.JS_Window_GetRect and r.GetMainHwnd and true or false
end

function NotesFocus.handles(list)
    local result = {}
    for address in tostring(list or ""):gmatch("[^,]+") do
        local number = tonumber(address)
        local hwnd = number and r.JS_Window_HandleFromAddress(number) or nil
        if hwnd then result[#result + 1] = hwnd end
    end
    return result
end

function NotesFocus.is_imgui(hwnd)
    local class = r.JS_Window_GetClassName and r.JS_Window_GetClassName(hwnd) or ""
    return class == "ImGuiWindow" or class:match("^reaper_imgui") ~= nil
end

-- Every ReaImGui window: floating ones are top-level, docked ones live under
-- the main window or under a floating docker it owns.
function NotesFocus.imgui_windows()
    local result, seen = {}, {}
    local function consider(hwnd)
        if hwnd and not seen[hwnd] and NotesFocus.is_imgui(hwnd) then
            seen[hwnd] = true
            result[#result + 1] = hwnd
        end
    end
    local main = r.GetMainHwnd()
    local parents = { main }
    if r.JS_Window_ListAllTop then
        local _, tops = r.JS_Window_ListAllTop()
        for _, top in ipairs(NotesFocus.handles(tops)) do
            consider(top)
            local owner = r.JS_Window_GetRelated and r.JS_Window_GetRelated(top, "OWNER") or nil
            if owner == main then parents[#parents + 1] = top end
        end
    end
    for _, parent in ipairs(parents) do
        local _, children = r.JS_Window_ListAllChild(parent)
        for _, child in ipairs(NotesFocus.handles(children)) do consider(child) end
    end
    return result
end

-- Titles cannot be trusted (a docked window shows its tab text), so the
-- ReaImGui window is picked whose rectangle matches where this frame drew.
function NotesFocus.notes_hwnd()
    local rect = NotesFocus.rect
    if not rect or not NotesFocus.has_js() then return nil end
    local left, top, right, bottom = rect[1], rect[2], rect[1] + rect[3], rect[2] + rect[4]
    if r.ImGui_PointConvertNative then
        left, top = r.ImGui_PointConvertNative(ctx, rect[1], rect[2], true)
        right, bottom = r.ImGui_PointConvertNative(ctx, rect[1] + rect[3], rect[2] + rect[4], true)
    end
    local best, best_error = nil, math.huge
    for _, hwnd in ipairs(NotesFocus.imgui_windows()) do
        if not r.JS_Window_IsVisible or r.JS_Window_IsVisible(hwnd) then
            local ok, l, t, rr, b = r.JS_Window_GetRect(hwnd)
            if ok then
                -- Native y can run upwards (macOS), so compare the edges either way up.
                local err = math.abs(l - left) + math.abs(rr - right)
                    + math.min(math.abs(t - top) + math.abs(b - bottom), math.abs(t - bottom) + math.abs(b - top))
                if err < best_error then best, best_error = hwnd, err end
            end
        end
    end
    if best and best_error <= 80 then return best end
    return nil
end

function NotesFocus.holds(hwnd)
    local focused = r.JS_Window_GetFocus and r.JS_Window_GetFocus() or nil
    if not hwnd or not focused then return false end
    return focused == hwnd or (r.JS_Window_IsChild and r.JS_Window_IsChild(hwnd, focused)) == true
end

-- Only a real parent is followed: GetParent also answers with the OWNER of a
-- top-level window, and a floating window is owned by REAPER's main window.
function NotesFocus.root(hwnd)
    local root = hwnd
    if r.JS_Window_GetParent and r.JS_Window_IsChild then
        for _ = 1, 16 do
            local parent = r.JS_Window_GetParent(root)
            if not parent or not r.JS_Window_IsChild(parent, root) then break end
            root = parent
        end
    end
    return root
end

-- Note -> arrange view. Child id 1000 of the main window is the arrange view.
function NotesFocus.release()
    NotesFocus.take_tries = nil
    NotesFocus.hwnd = nil
    if not NotesFocus.has_js() then return end
    local main = r.GetMainHwnd()
    local arrange = r.JS_Window_FindChildByID and r.JS_Window_FindChildByID(main, 1000) or nil
    if r.JS_Window_SetForeground then r.JS_Window_SetForeground(main) end
    r.JS_Window_SetFocus(arrange or main)
    if r.SetCursorContext then r.SetCursorContext(1, nil) end
end

-- Arrange view -> note. ImGui is asked first; the OS focus follows after the
-- frame, retried for a few frames and held for half a second, because REAPER
-- can hand the focus back to the window the shortcut came from.
function NotesFocus.request_take()
    NotesFocus.take_tries = 10
    NotesFocus.hwnd = nil
    NotesFocus.want_imgui_focus = true
    local editor = EnsureEditorState and EnsureEditorState() or nil
    if editor then
        editor.request_focus = true
        editor.active = true
        editor.scroll_to_caret = true
    end
end

function NotesFocus.apply_pending()
    if not NotesFocus.take_tries then return end
    if not NotesFocus.has_js() then NotesFocus.take_tries = nil; return end
    local now = r.time_precise()
    local hwnd = NotesFocus.hwnd
    if not hwnd then
        hwnd = NotesFocus.notes_hwnd()
        if not hwnd then
            NotesFocus.take_tries = NotesFocus.take_tries - 1
            if NotesFocus.take_tries <= 0 then NotesFocus.take_tries = nil end
            return
        end
        NotesFocus.hwnd = hwnd
        NotesFocus.hold_until = now + 0.5
    end
    if not NotesFocus.holds(hwnd) then
        if r.JS_Window_SetForeground then r.JS_Window_SetForeground(NotesFocus.root(hwnd)) end
        r.JS_Window_SetFocus(hwnd)
    end
    if now >= NotesFocus.hold_until then
        NotesFocus.take_tries = nil
        NotesFocus.hwnd = nil
    end
end

-- Before Begin: heartbeat for the action, and requests coming from it.
function NotesFocus.before_frame()
    local now = r.time_precise()
    if now >= NotesFocus.heartbeat_next then
        r.SetExtState(EXT_NAMESPACE, "heartbeat", string.format("%.3f", now), false)
        NotesFocus.heartbeat_next = now + 0.5
    end
    NotesFocus.read_keymap()
    if r.GetExtState(EXT_NAMESPACE, "focus_toggle") ~= "" then
        r.SetExtState(EXT_NAMESPACE, "focus_toggle", "", false)
        -- The same key press can arrive both ways; the in-window one wins.
        if now >= NotesFocus.ignore_requests_until then
            if NotesFocus.was_focused then NotesFocus.release() else NotesFocus.request_take() end
        end
    end
    if NotesFocus.want_imgui_focus and r.ImGui_SetNextWindowFocus then
        r.ImGui_SetNextWindowFocus(ctx)
    end
    NotesFocus.want_imgui_focus = false
end

-- Inside the window: remember where it is and whether it has the keyboard,
-- and catch the action's shortcut while typing. Returns true when the
-- shortcut was pressed, so the keys are not also handled as editing.
function NotesFocus.inside_window()
    local x, y = r.ImGui_GetWindowPos(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    NotesFocus.rect = { x, y, w, h }
    NotesFocus.was_focused = r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
    if NotesFocus.was_focused and #NotesFocus.chords > 0 and NotesFocus.shortcut_pressed() then
        NotesFocus.ignore_requests_until = r.time_precise() + 0.3
        NotesFocus.release()
        return true
    end
    return false
end

local function Frame()
    local target_width = state.window_width or 600
    local target_height = state.window_height or 400
    
    local size_cond = 0
    if state.window_size_needs_update then
        size_cond = r.ImGui_Cond_Always and r.ImGui_Cond_Always() or 0
        state.window_size_needs_update = false
    else
        size_cond = r.ImGui_Cond_FirstUseEver and r.ImGui_Cond_FirstUseEver() or 0
    end
    r.ImGui_SetNextWindowSize(ctx, target_width, target_height, size_cond)
    local min_width = 380 
    local min_height = 350
    local max_width = 3000
    local max_height = 3000
    r.ImGui_SetNextWindowSizeConstraints(ctx, min_width, min_height, max_width, max_height)

    if state.auto_context and state.mode ~= "global" then
        local ac_proj = GetActiveProject()
        local ac_item = GetFirstSelectedItem(ac_proj)
        local ac_track = GetFirstSelectedTrack(ac_proj)
        local ac_new_mode = state.mode
        if ac_item then
            ac_new_mode = "item"
        elseif ac_track then
            ac_new_mode = "track"
        else
            ac_new_mode = "project"
        end
        if ac_new_mode ~= state.mode then
            state.mode = ac_new_mode
            UpdateActiveContext(true)
        end
    end

    UpdateActiveContext(false)
    RefreshFromSharedStore()

    local window_flags = r.ImGui_WindowFlags_MenuBar()
    if r.ImGui_WindowFlags_NoTitleBar then
        window_flags = window_flags | r.ImGui_WindowFlags_NoTitleBar()
    end
    if state.window_pinned and r.ImGui_WindowFlags_NoMove then
        window_flags = window_flags | r.ImGui_WindowFlags_NoMove()
    end

    local pushed_rounding = false
    if r.ImGui_StyleVar_WindowRounding then
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 12)
        pushed_rounding = true
    end

    NotesFocus.before_frame()

    local visible, open = r.ImGui_Begin(ctx, SCRIPT_NAME, true, window_flags)
    if visible then
        NotesFocus.inside_window()

        -- Capture keyboard input when window has focus to prevent REAPER shortcuts
        if type(r.ImGui_SetNextFrameWantCaptureKeyboard) == "function" and 
           type(r.ImGui_IsWindowFocused) == "function" then
            if r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_ChildWindows()) then
                r.ImGui_SetNextFrameWantCaptureKeyboard(ctx, true)
            end
        end
        
        if state.window_size_needs_update and r.ImGui_SetWindowSize then
            r.ImGui_SetWindowSize(ctx, state.window_width or 600, state.window_height or 400)
            state.window_size_needs_update = false
        end
        
        local current_width, current_height = r.ImGui_GetWindowSize(ctx)
        if current_width and current_height then
            if not state.window_size_needs_update and 
               (math.abs(current_width - (state.window_width or 600)) > 1 or 
                math.abs(current_height - (state.window_height or 400)) > 1) then
                state.window_width = math.floor(current_width + 0.5)
                state.window_height = math.floor(current_height + 0.5)
                state.dirty = true
                state.last_edit_time = r.time_precise()
            end
        end
        
        if DrawMenuBar() then
            HandleShortcuts()
            DrawEditor()
        end
        r.ImGui_End(ctx)
    end
    NotesFocus.apply_pending()

    if pushed_rounding and r.ImGui_PopStyleVar then
        r.ImGui_PopStyleVar(ctx)
    end

    if should_close then
        open = false
    end

    if open then
        r.defer(Frame)
    else
        SaveNotebook()
       
    end
end

local startup_mode = r.GetExtState(EXT_NAMESPACE, "startup_mode")
if startup_mode and (startup_mode == "track" or startup_mode == "item" or startup_mode == "project" or startup_mode == "global") then
    state.mode = startup_mode
    r.DeleteExtState(EXT_NAMESPACE, "startup_mode", false)
end

ctx = r.ImGui_CreateContext(SCRIPT_NAME)
BuildFont()
LoadNotebook()
local initial_editor = EnsureEditorState()
initial_editor.caret = #state.text
initial_editor.request_focus = true
initial_editor.active = true
initial_editor.scroll_to_caret = true
r.defer(Frame)
