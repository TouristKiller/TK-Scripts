-- @description TK_Mixer
-- @author TouristKiller
-- @version 1.6.1
-- @links
--   GitHub https://github.com/TouristKiller/TK-Scripts
-- @about
--   # TK Mixer
--
--   A mixer window for REAPER, built with ReaImGui.
--
--   - Channel strips with fader, peak and VU meters, pan and width, record/mute/solo
--   - Built-in modules: EQ, compressor (TK 1175), limiter and trim / gain staging
--   - FX slots, sends and receives with cables between the strips, hardware outputs
--   - Dividers, folders, pinned tracks, a cue bus and an Instrument Rack panel
--   - Looks Presets (shared by all projects) and Project Snapshots (tracks and faders per project)
--   - Settings window in the TK Theme style, with search
--   - Up to four independent mixers (TK Mixer Instance 2-4)
--
--   Requires ReaImGui and SWS. The Instrument Rack panel needs TK Workbench.
-- @provides
--   [main] TK_Mixer Instance 2.lua
--   [main] TK_Mixer Instance 3.lua
--   [main] TK_Mixer Instance 4.lua
--   [nomain] json.lua
--   [nomain] icon_browser.lua
--   [nomain] mixer_settings_ui.lua
--   [nomain] mixer_theme_images.lua
--   [effect] TK_ChannelStrip.jsfx
--   [effect] TK_Trim.jsfx
--   [effect] TK_VU_Meter.jsfx
--   Images/knob01.png
--[[
v1.6.1
    + Fixed: docking or undocking the Settings window, the FPS window or the icon browser could stop the script with "ImGui_End: Calling End() too many times!".
v1.6.0
    + Strip style (Settings > Window & font): new style Theme, next to Classic and Modern. The Modern strip in the colours of the REAPER theme that is loaded: background, text, meters, R/M/S, modules, FX slots, sends, sidebar and menus. It follows at once when you load another theme, and within a second when you change a colour in the theme. Nothing to set up; it works with dark and light themes, and keeps text and meters readable when a theme leaves a colour out. Track colours and the cue and divider colours stay as they are. The colour settings it replaces are hidden and kept, so they are back when you choose Classic or Modern
    + Strip style Theme: the fader knob, the fader line and the meter colours come from the images of the loaded theme (from its .ReaperThemeZip or its folder). What a theme does not have, is drawn as in Modern in the colours of the theme. The images are read once per theme and again when the theme file changes. Switch: Settings > Window & font > Theme's fader and meter
    + Strip style Theme: R, M and S and the row with phase, monitor, routing, envelopes and FX are the buttons of the loaded theme, with their mouse-over and pressed looks. The FX button shows whether there are FX on the track and whether they are bypassed. What does not fit (a button that is a whole row of text, a lamp without a letter) is drawn as in Modern. Switch: Settings > Window & font > Theme's buttons
    + Strip styles Modern and Theme: the whole strip can get the track colour, from top to bottom (off by default). Switch: Strip color on the sidebar's Show tab, or Settings > Channels > Color whole strip, with a strength slider. The text stays readable with any colour: a colour that is too bright (or too dark on a light theme) is toned down and keeps its hue
    # Modern and Theme: Settings > Channels > Channel intensity did nothing; it now sets how strong the track colour is in the number bar and the name bar
    # Modern and Theme: the words HOT!, Loud and Low no longer run through the buttons or the FX bar above the fader

v1.5.0
    + Settings: new Settings window in the style of TK Theme (as in TK Trackname and TK Transport): page list on the left, settings grouped in cards
    + Settings: 16 pages in 5 groups (Mixer, Channels, Channel Strip, Routing, Organize); Strip is split into Strip, Compressor, Limiter and EQ
    + Settings: search field (Ctrl+F) that lists the matching settings per page and jumps to them
    + Settings: a dot marks every setting that differs from the default (click it to reset that setting); "Reset page" resets a whole page
    + Settings: window menu with looks (or follow the TK Theme colours) and a resizable window that remembers its size
    + Settings: footer shows which project the settings belong to, whether there are unsaved changes, and the Save button
    + Settings: the Save button explains that settings are stored per project and loaded automatically when the mixer opens
    + Fixed: changes to sliders and colors in Settings were not always saved (they now always mark the project settings as changed)
    + Fixed: Escape in the Settings window closed the whole mixer; it now clears the search or closes only the Settings window
    + Looks Preset: clearer tooltips (presets are shared by all projects) and a hint when no presets exist yet
    + Sidebar: new look in the colours of the Settings window, with clear section titles and open/close headers
    + Sidebar: three tabs - Track, Show and Presets; Looks Preset, Project Snapshot and the project settings (with Save) now live on the Presets tab
    + Sidebar: Looks Preset and Project Snapshot use one list plus Update and Save as... (right-click a name in the list to delete it)
    + Sidebar: Show tab grouped into Channel, Modules and Mixer, with full names and tooltips instead of abbreviations
    + Sidebar: Track tab shows the selected track first (input, output, input FX, record mode), then the tracks in the mixer and the cue bus
    + Sidebar: input/output/record mode lists get more room and show the full name on hover
    + Sidebar: the coloured dots at the top are now icon buttons (hide/pin sidebar, Settings, dock/undock, close); the gear lights up while Settings is open
    + Sidebar: Presets tab explains itself in tooltips (hover a section title or its (?)); project settings have one Save changes / Saved button
    + Mixer: right-click menus, dropdown lists and tooltips in the mixer window now use the same colours as the sidebar and Settings
    + Sidebar: the collapsed sidebar strip uses the palette colours (same width as before)
    + ReaPack: package description, link and file list in the script header
    + Mixer: new screen for an empty mixer, with Add selected / Add all / New track (double-click still makes a track)
    + Mixer: notices (for example a missing FX browser) now appear at the bottom of the mixer instead of a REAPER message box
    + Tooltips: one style everywhere - first what it is, then one line per action (Click:, Right-click:, Alt+Click: ...)
    + Colours: new option "Use the Settings look" (Settings > Window & font): the channel strips take their greys from the look of the Settings window or the loaded TK Theme, and the accent colour for selection, master and folders; meter, mute/solo and track colours stay as they are. Your own colours are kept and come back when the option is off
    + Strip style (Settings > Window & font): Classic (unchanged, the default) or the new Modern. Modern, part 1: a thin groove filled below the cap in the track colour, a slim flat cap, the dB value as plain text with the peak beside it, thin segmented meters with a peak-hold line and a quiet scale. Its meter colours (Low, Mid, Clip, Peak hold) and the Mid level are set on the Meters page. Modern, part 2: the strip header - a dark track number bar with a stripe in the track colour, flat R/M/S buttons (rec red, mute orange, solo accent), pan/width/volume as a thin line with a round handle, the icon row without boxes, and the Analog VU as a flat dial. Modern, part 3: the modules (Trim, EQ, Comp, Limiter) in the colours of the Settings look - no header bands, a small title with a hairline, flat ring knobs, a cross / tilde / dot instead of the coloured squares, a flat Ratio and Bell button, quiet curve views. Your own module colours are kept for Classic. Modern, part 4: the track name in a dark bar with the track colour as a stripe below (MASTER the same, at the top too), a soft tinted icon section, and selection shown as a stronger tint with a thin accent outline on the number and name bars
    + Modules: scrolling the module area now reaches every module (with EQ + Comp or EQ + Limiter the scroll jumped back and the lower module stayed out of reach). The fader also leaves room for the EQ curve view
    + Fader: the knob of a strip whose fader is hidden (meter at full width) no longer shows the knob of the strip before it
    + Module knobs (EQ, Comp, Limiter, Trim), Classic and Modern: hold Shift for fine steps when you drag, double-click to go back to the default, and turn them with Ctrl + mouse wheel (EQ gain and Trim in 0.5 dB steps, Ctrl + Shift for fine steps). A plain wheel always scrolls, also over a knob, so scrolling never turns a knob by accident. Settings > Channel strip > Mouse wheel on knobs: With Ctrl (the default), Always (a plain wheel turns the knob under the mouse, but not while you are scrolling) or Off. Turning a knob never scrolls the mixer or the scrollable module area. Comp and Limiter show the value with its unit (dB, ms, us, %) in place of the name while you point at or turn a knob. The Ratio button also steps with the wheel
    + Scrollable modules: a bar under the module area of each track. Drag it to resize that track's modules, Ctrl+drag to resize all tracks (this also sets Module height in Settings), double-click to give a track the common height back. Each track's own height is saved
    + Strip button row, Classic and Modern: new crisp icons drawn on whole pixels with one stroke width - Ø for phase, headphones for monitor, in/out arrows for routing, an automation line with points for envelopes, and a power symbol for track FX on/off (orange when bypassed)
    + Module size (Settings > Channel strip): Large (new, the default) or Compact (the layout of before). Large EQ: per band big Freq and Gain knobs with their value below, a small Q knob with its value at the top right, and Bell/Shelf as a button; HPF and LPF get an on/off pill above a big knob (right-click on the knob still switches it). Freq and Q turn on a log scale, so the low end of a band gets as much travel as the top. Colour per band (EQ page, on by default): each band's name, a stripe, its knobs and its point on the EQ curve in its own colour (LF red, LMF orange, HMF green, HF blue, all adjustable). Large Comp and Limiter: bigger knobs with the value (with its unit) and the name below each, Ratio as a bigger "4:1" button, and the GR meter as a thicker bar with the dB value above it and a 20 / 10 / 0 scale below. Large Trim: a bigger knob with the value large beside it. The value and name under a knob are part of its click area, and a thin ring shows the knob under the mouse. In a narrow strip a value leaves off its unit (or gets smaller) so the two columns never run into each other. With Scrollable modules a hint tells the height that shows the whole Large EQ
    + Settings with strip style Modern: settings that only Classic uses are hidden, so every setting you see does something - fader styles and backgrounds, knob style, the module colours of Trim, Comp, Limiter and EQ (band backgrounds, module and curve colours), the track name colour options, the selection colours and the control, icon and R/M/S colours. The pages say so in a hint, and everything comes back with Classic. Your Classic values are kept
    + Needs the new file mixer_settings_ui.lua next to TK_Mixer.lua

v1.4.2
    + Instances: added three additional TK Mixer actions, allowing up to four independent mixers to run simultaneously
    + Instance state: each mixer keeps its own tracks, hidden state, snapshots, pinned parameters, layout, docking and window position
    + Window: press Escape to close the focused TK Mixer
    + Action: running the same mixer action again reliably closes that instance

v1.3.8
    + Window: press Escape to close TK Mixer
    + Action: running the same action again now reliably closes the active mixer instance

v1.3.7
    + Fixed: Icon Browser could crash after being accidentally docked - the window can no longer be docked and is automatically undocked

v1.3.6
    + Instrument Rack: the mixer's rack panel is now powered by the shared TK Workbench Instrument Rack module (shim) instead of the mixer's own implementation — same features and theming as the standalone rack; requires TK Workbench (shows a message when it is not installed)
    + Drag & drop: plugins from a TK FX Browser can be dropped onto Mixer FX slots and the Instrument Rack, regardless of window open order, and multiple browsers can be open at once
    + Sidebar: added an auto-hide option (hover to open, right-click for options) with a pin-open toggle
    + Channels: added a separate Master channel width slider, independent from the normal channel width

v1.3.5
    + Fixed: dock/undock button could silently fail when an invalid dock position was stored — the mixer now only remembers valid REAPER docker positions and always falls back to a real docker

v1.3.3
    + Sidebar: dock/undock toggle button (above the close button) — remembers last dock position, defaults to bottom dock

v1.3.2
    + Tracks: "Scroll Selected Track Into View" no longer overrules manual scrolling — mousewheel and scrollbar now work freely until a new track is selected from outside the mixer

v1.3.1
    + Tracks: optional horizontal scrollbar for the mixer channel area
    + Tracks: auto-center now only triggers for selections from outside the mixer (TCP / other sources), not for clicks inside the mixer itself
    + Tracks: "All" button restores hidden tracks back to the TCP and clears stored hidden state
    + Channel Strip: 2 new slider handle styles ("Modern" and "Modern Silver")
    + Empty area menu: added "Insert Multiple New Tracks" (action 41067)
    + Stability: hardened cable rendering against deleted tracks (no more crash on Delete Track)
    
v1.2.8
    + Tracks: optional "Scroll Selected Track Into View" mode to auto-center the selected track in the mixer area
    + Master: new display mode "Separate Window" with optional open state and remembered window position/size

v1.2.7
  + Cables: no longer drawn when the IO/Sends section is collapsed (also fixes phantom cables between two off-screen tracks)
  + Layout: fixed master channel on the left pushing the right-pinned tracks and Instrument Rack out of view
  + Layout: small visual gap between the regular tracks area and the right-pinned strip

v1.2.5
  + Cables: new "Selected tracks only" option — only show cables connected to currently selected tracks (Settings > Cables)

v1.2.4
  + Meters: smoother fall, configurable release speed (dB/sec) — now consistent at any framerate
  + Meters: support for up to 8 channels (surround / multichannel busses)
  + Meters: click anywhere on the meter to reset the max-peak / clip indicator
  + Meters: choice between Post-fader and Pre-fader metering; small "PRE" badge appears at the bottom in pre-fader mode
  + Meters: K-system calibration slider (-26..-8 dBFS) so 0 dB on the meter matches your own reference level
  + VU Meter: same K-system calibration slider, replacing the old fixed +18 dB reference
  + VU Meter: larger dial — easier to read on narrow strips
  + VU Meter: realistic scale (like a real analog VU meter), with extra tick marks around 0 VU
  + VU Meter: new TK_VU_Meter JSFX following the IEC 60268-17 standard — reads the same as Zenomod and other reference VU meters
  + Cables: stay visible when one of the tracks is off-screen (runs neatly off the edge)
  + Cables: pass underneath the master channel, except when the connection is on a pinned track (left or right) — then the cable runs neatly over the pinned strip
  + Setting: Settings > Channel > Meter > Tap (Post / Pre selector)
  ]]--

local r = setmetatable({}, { __index = reaper })
MIXER_INSTANCE = {}
MIXER_INSTANCE.id = tostring(rawget(_G, "TK_MIXER_INSTANCE_ID") or "default"):gsub("[^%w_-]", "_")
MIXER_INSTANCE.name = tostring(rawget(_G, "TK_MIXER_INSTANCE_NAME") or (MIXER_INSTANCE.id == "default" and "" or "Instance " .. MIXER_INSTANCE.id))
MIXER_INSTANCE.storage_suffix = MIXER_INSTANCE.id == "default" and "" or "::instance:" .. MIXER_INSTANCE.id
MIXER_INSTANCE.window_suffix = MIXER_INSTANCE.id == "default" and "" or "##TK_Mixer_" .. MIXER_INSTANCE.id
MIXER_INSTANCE.runtime_section = "TK_MIXER_RUNTIME" .. (MIXER_INSTANCE.id == "default" and "" or "_" .. MIXER_INSTANCE.id)
MIXER_INSTANCE.runtime_token = tostring({})
MIXER_INSTANCE.action_context = { r.get_action_context() }

function InstanceKey(key)
 return key .. MIXER_INSTANCE.storage_suffix
end

do
 local runtime_now = r.time_precise()
 local runtime_owner = r.GetExtState(MIXER_INSTANCE.runtime_section, "owner")
 local runtime_heartbeat = tonumber(r.GetExtState(MIXER_INSTANCE.runtime_section, "heartbeat")) or 0
 if runtime_owner ~= "" and runtime_now - runtime_heartbeat < 2.0 then
  r.SetExtState(MIXER_INSTANCE.runtime_section, "close_request", runtime_owner, false)
  return
 end
 r.SetExtState(MIXER_INSTANCE.runtime_section, "owner", MIXER_INSTANCE.runtime_token, false)
 r.SetExtState(MIXER_INSTANCE.runtime_section, "heartbeat", tostring(runtime_now), false)
 r.DeleteExtState(MIXER_INSTANCE.runtime_section, "close_request", false)
end

if MIXER_INSTANCE.action_context[3] ~= -1 then
 r.SetToggleCommandState(MIXER_INSTANCE.action_context[3], MIXER_INSTANCE.action_context[4], 1)
 r.RefreshToolbar2(MIXER_INSTANCE.action_context[3], MIXER_INSTANCE.action_context[4])
end

local _orig_GetTrackGUID = reaper.GetTrackGUID
local _track_guid_frame_cache = setmetatable({}, { __mode = "k" })
r.GetTrackGUID = function(track)
 local g = _track_guid_frame_cache[track]
 if g then return g end
 g = _orig_GetTrackGUID(track)
 if g then _track_guid_frame_cache[track] = g end
 return g
end

local _orig_GetMediaTrackInfo_Value = reaper.GetMediaTrackInfo_Value
local _track_info_frame_cache = setmetatable({}, { __mode = "k" })
local _CACHEABLE_TRACK_INFO_KEYS = {
 IP_TRACKNUMBER = true, B_TCPPIN = true, B_MCPPIN = true, I_SPACER = true,
 I_NCHAN = true, B_SHOWINTCP = true, B_SHOWINMIXER = true, I_FOLDERDEPTH = true,
 I_FOLDERCOMPACT = true, I_RECARM = true, I_RECMON = true, I_RECINPUT = true,
 B_MUTE = true, I_SOLO = true, B_PHASE = true, I_SELECTED = true,
 I_CUSTOMCOLOR = true, I_HEIGHTOVERRIDE = true,
}
r.GetMediaTrackInfo_Value = function(track, key)
 if not _CACHEABLE_TRACK_INFO_KEYS[key] then
  return _orig_GetMediaTrackInfo_Value(track, key)
 end
 local sub = _track_info_frame_cache[track]
 if sub then
  local v = sub[key]
  if v ~= nil then return v end
 else
  sub = {}
  _track_info_frame_cache[track] = sub
 end
 local v = _orig_GetMediaTrackInfo_Value(track, key)
 sub[key] = v
 return v
end

local _orig_GetTrackColor = reaper.GetTrackColor
local _track_color_frame_cache = setmetatable({}, { __mode = "k" })
r.GetTrackColor = function(track)
 local c = _track_color_frame_cache[track]
 if c ~= nil then return c end
 c = _orig_GetTrackColor(track)
 _track_color_frame_cache[track] = c
 return c
end

local _orig_IsTrackSelected = reaper.IsTrackSelected
local _track_selected_frame_cache = setmetatable({}, { __mode = "k" })
r.IsTrackSelected = function(track)
 local s = _track_selected_frame_cache[track]
 if s ~= nil then return s end
 s = _orig_IsTrackSelected(track)
 _track_selected_frame_cache[track] = s
 return s
end

local _orig_SetMediaTrackInfo_Value = reaper.SetMediaTrackInfo_Value
r.SetMediaTrackInfo_Value = function(track, key, value)
 local sub = _track_info_frame_cache[track]
 if sub then sub[key] = nil end
 if key == "I_CUSTOMCOLOR" then _track_color_frame_cache[track] = nil end
 if key == "I_SELECTED" then _track_selected_frame_cache[track] = nil end
 return _orig_SetMediaTrackInfo_Value(track, key, value)
end

local _orig_SetTrackSelected = reaper.SetTrackSelected
r.SetTrackSelected = function(track, selected)
 _track_selected_frame_cache[track] = nil
 return _orig_SetTrackSelected(track, selected)
end

local function ClearTrackGUIDFrameCache()
 _track_guid_frame_cache = setmetatable({}, { __mode = "k" })
 _track_info_frame_cache = setmetatable({}, { __mode = "k" })
 _track_color_frame_cache = setmetatable({}, { __mode = "k" })
 _track_selected_frame_cache = setmetatable({}, { __mode = "k" })
end
local ctx = r.ImGui_CreateContext(MIXER_INSTANCE.id == "default" and "TK Mixer" or "TK Mixer " .. MIXER_INSTANCE.name)

local _project_path_cache = { t = -1, val = nil }
local function GetProjectPathCached()
 local now = r.time_precise()
 if (now - _project_path_cache.t) < 1.0 and _project_path_cache.val ~= nil then
  return _project_path_cache.val
 end
 local v = r.GetProjectPath("")
 _project_path_cache.t = now
 _project_path_cache.val = v
 return v
end

local _textsize_cache = {}
local _textsize_cache_count = 0
local function CalcTextSizeCached(text)
 local cached = _textsize_cache[text]
 if cached then return cached[1], cached[2] end
 local w, h = r.ImGui_CalcTextSize(ctx, text)
 if _textsize_cache_count > 32768 then
  _textsize_cache = {}
  _textsize_cache_count = 0
 end
 _textsize_cache[text] = { w, h }
 _textsize_cache_count = _textsize_cache_count + 1
 return w, h
end

local function InvalidateTextSizeCache()
 _textsize_cache = {}
 _textsize_cache_count = 0
end

local function ReadScriptVersion()
 local src = debug.getinfo(1, "S").source:match("@?(.*)")
 if not src then return "?" end
 local f = io.open(src, "r")
 if not f then return "?" end
 local version = "?"
 for i = 1, 30 do
  local line = f:read("*l")
  if not line then break end
  local v = line:match("^%-%-%s*@version%s+([%w%.%-_]+)")
  if v then version = v break end
 end
 f:close()
 return version
end

local script_version = ReadScriptVersion()

local mixer_state = {}
local TCP_ICON_EXT_KEY = "TK_TCP_ICON"

local script_path = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local os_separator = package.config:sub(1, 1)
local transport_path = script_path:gsub("[/\\]Mixer[/\\]$", os_separator .. "Transport" .. os_separator)
package.path = script_path .. "?.lua;" .. transport_path .. "?.lua;"

if MIXER_INSTANCE.id == "default" and r.AddRemoveReaScript then
 for instance_number = 2, 4 do
  local launcher_path = script_path .. "TK_Mixer Instance " .. instance_number .. ".lua"
  if r.file_exists(launcher_path) then
   r.AddRemoveReaScript(true, 0, launcher_path, true)
  end
 end
end

local json = require("json")
local mixer_settings_path = script_path .. "tk_mixer_settings" .. os_separator
local preset_path = script_path .. "tk_mixer_presets" .. os_separator

local EXT_STATE_KEY = "TK_MIXER"

local simple_mixer_editing_track_guid = nil
local simple_mixer_editing_track_name = ""
local simple_mixer_collapsed_folders = {}
local simple_mixer_hidden_dividers = {}
local simple_mixer_fx_handle_clicked = false
local simple_mixer_track_fx_heights = {}
local simple_mixer_fx_sync_resize = false
local simple_mixer_track_sendrecv_heights = {}
local simple_mixer_sendrecv_sync_resize = false
local simple_mixer_sendrecv_handle_clicked = false
local simple_mixer_fx_section_hovered = false
local simple_mixer_editing_divider_guid = nil
local simple_mixer_editing_divider_name = ""
local simple_mixer_divider_names = {}
local simple_mixer_track_icon_cache = {}
local simple_mixer_track_icon_paths = {}
local simple_mixer_pinned_params = {}
local simple_mixer_last_touched_param = nil
local simple_mixer_param_learn_active = false
local simple_mixer_param_learn_last_check = nil
local simple_mixer_params_selected_track = nil
local simple_mixer_last_clicked_track_idx = nil
local simple_mixer_meter_data = {}
local simple_mixer_vu_data = {}
local simple_mixer_ltp_open = true
local simple_mixer_fx_open_state = {}

mixer_state.divider_names = simple_mixer_divider_names
mixer_state.track_icon_cache = simple_mixer_track_icon_cache
mixer_state.track_icon_paths = simple_mixer_track_icon_paths
mixer_state.pinned_params = simple_mixer_pinned_params
mixer_state.collapsed_folders = simple_mixer_collapsed_folders
mixer_state.hidden_dividers = simple_mixer_hidden_dividers
mixer_state.linked_channels = {}
mixer_state.ab_state = {}
mixer_state.ab_current = {}
mixer_state.meter_data = simple_mixer_meter_data
mixer_state.vu_data = simple_mixer_vu_data
mixer_state.track_fx_heights = simple_mixer_track_fx_heights
mixer_state.track_sendrecv_heights = simple_mixer_track_sendrecv_heights
mixer_state.hidden_track_guids = {}
mixer_state.cue_mode_guid = ""
mixer_state.fx_open_state = simple_mixer_fx_open_state
mixer_state.strip_rects = {}
mixer_state.cable_anchors = {}
mixer_state.editing_track_guid = nil
mixer_state.editing_track_name = ""
mixer_state.editing_divider_guid = nil
mixer_state.editing_divider_name = ""
mixer_state.fx_section_hovered = false
mixer_state.fx_handle_clicked = false
mixer_state.fx_sync_resize = false
mixer_state.sendrecv_sync_resize = false
mixer_state.sendrecv_handle_clicked = false
mixer_state.fader_reset_track = nil
mixer_state.icon_target_track = nil
mixer_state.last_clicked_track_idx = nil
mixer_state.auto_scroll_selected_track_last_signature = nil
mixer_state.auto_scroll_selected_track_pending_guid = nil
mixer_state.last_mixer_selection_signature = nil
mixer_state.settings_tab = 0
mixer_state.sendrecv_expanded = {}
mixer_state.select_settings_tab = nil
mixer_state.params_selected_track = nil
mixer_state.param_learn_active = false
mixer_state.param_learn_last_check = nil
mixer_state.ltp_open = true
mixer_state.last_touched_param = nil
mixer_state.pending_dock_id = nil

local vu_jsfx_cache = {}
local vu_gmem_attached = false

mixer_state.GetSelectedTrackSignature = function()
 local num_sel = r.CountSelectedTracks(0)
 if num_sel <= 0 then return "0|" end
 local guids = {}
 for i = 0, num_sel - 1 do
  local sel_track = r.GetSelectedTrack(0, i)
  if sel_track and r.ValidatePtr(sel_track, "MediaTrack*") then
   guids[#guids + 1] = r.GetTrackGUID(sel_track) or ""
  end
 end
 return tostring(num_sel) .. "|" .. table.concat(guids, ",")
end
local vu_track_slot_counter = 0
local vu_track_slots = {}

local comp_fx_cache = {}

local font_mixer = nil
local font_loaded = false
local font_simple_mixer = nil
local font_simple_mixer_attached_size = nil
local font_simple_mixer_dirty = true
local font_settings_ui = nil
local OpenAddFXBrowserForRack

local settings = {
 simple_mixer_font_style = 1,
 simple_mixer_button_font_style = 1,
 simple_mixer_window_open = true,
 simple_mixer_tracks = {},
 simple_mixer_current_preset = "",
 simple_mixer_window_width = 600,
 simple_mixer_window_height = 700,
 simple_mixer_window_x = -1,
 simple_mixer_window_y = -1,
 simple_mixer_slider_height = 200,
 simple_mixer_use_track_color = true,
 simple_mixer_selection_color = 0x4A90D9FF,
 simple_mixer_selection_intensity = 0.67,
 simple_mixer_track_color_intensity = 1.0,
 simple_mixer_channel_color_intensity = 1.0,
 simple_mixer_track_name_use_color = false,
 simple_mixer_track_name_bg_use_color = false,
 simple_mixer_auto_height = true,
 simple_mixer_show_rms = true,
 simple_mixer_show_pan = true,
 simple_mixer_show_width = false,
 simple_mixer_show_volume = false,
 simple_mixer_font = 1,
 simple_mixer_font_size = 12,
 simple_mixer_window_bg_color = 0x1E1E1EFF,
 simple_mixer_follow_palette = false,
 simple_mixer_strip_style = "classic",
 simple_mixer_theme_images = true,
 simple_mixer_theme_buttons = true,
 simple_mixer_strip_track_color = false,
 simple_mixer_strip_track_color_strength = 0.35,
 simple_mixer_module_size = "large",
 simple_mixer_knob_wheel = "ctrl",
 simple_mixer_trim_knob_track_color = 0x555555FF,
 simple_mixer_modern_meter_low_color = 0x3FBF6FFF,
 simple_mixer_modern_meter_mid_color = 0xE3C53AFF,
 simple_mixer_modern_meter_clip_color = 0xE05A4FFF,
 simple_mixer_modern_meter_hold_color = 0xFFFFFFFF,
 simple_mixer_modern_meter_mid_db = -9,
 simple_mixer_border_color = 0x444444FF,
 simple_mixer_button_font = 1,
 simple_mixer_button_font_size = 14,
 simple_mixer_button_width = 60,
 simple_mixer_button_height = 25,
 simple_mixer_button_use_icon = false,
 simple_mixer_button_color_closed = 0x808080FF,
 simple_mixer_button_color_open = 0x00AA00FF,
 simple_mixer_button_hover_color = 0xAAAAAAFF,
 simple_mixer_button_rounding = 0,
 simple_mixer_button_border_size = 0,
 simple_mixer_button_border_color = 0xFFFFFFFF,
 simple_mixer_button_text_color = 0xFFFFFFFF,
 simple_mixer_channel_text_color = 0xFFFFFFFF,
 simple_mixer_channel_text_auto = false,
 simple_mixer_control_bg_color = 0x333333FF,
 simple_mixer_slider_handle_color = 0x888888FF,
 simple_mixer_rms_button_off_color = 0x404040FF,
 simple_mixer_rms_text_color = 0xFFFFFFFF,
 simple_mixer_fader_bg_color = 0x404040FF,
 simple_mixer_master_fader_color = 0x4A90D9FF,
 simple_mixer_icon_color = 0xAAAAAAFF,
 simple_mixer_show_fx_slots = false,
 simple_mixer_fx_slot_count = 4,
 simple_mixer_fx_slot_height = 16,
 simple_mixer_fx_section_height = 80,
 simple_mixer_fx_slot_color = 0x404040FF,
 simple_mixer_fx_slot_active_color = 0x444444FF,
 simple_mixer_fx_slot_bypass_color = 0x666600FF,
 simple_mixer_fx_slot_offline_color = 0x553333FF,
 simple_mixer_fx_slot_show_offline = true,
 simple_mixer_fx_slot_text_color = 0x888888FF,
 simple_mixer_fx_dropzone_color = 0x2A2A2AFF,
 simple_mixer_fx_dropzone_border_color = 0x555555FF,
 simple_mixer_fx_show_bypass_button = true,
 simple_mixer_fx_section_collapsed = false,
 simple_mixer_fx_font_size = 12,
 simple_mixer_show_sendrecv = false,
 simple_mixer_sendrecv_show_receives = true,
 simple_mixer_sendrecv_show_detail_mode = true,
 simple_mixer_sendrecv_expand_by_default = false,
 simple_mixer_sendrecv_section_height = 72,
 simple_mixer_sendrecv_row_height = 16,
 simple_mixer_sendrecv_color = 0x2F2F2FFF,
 simple_mixer_sendrecv_send_color = 0x3D4A3AFF,
 simple_mixer_sendrecv_receive_color = 0x3A3F4AFF,
 simple_mixer_sendrecv_muted_color = 0x555555FF,
 simple_mixer_sendrecv_text_color = 0xBBBBBBFF,
 simple_mixer_sendrecv_collapsed = false,
 simple_mixer_show_cables = false,
 simple_mixer_cables_thickness = 2.5,
 simple_mixer_cables_alpha = 0.75,
 simple_mixer_cables_curve_amount = 0.55,
 simple_mixer_cables_use_dest_color = false,
 simple_mixer_cables_glow = true,
 simple_mixer_cables_flow = false,
 simple_mixer_cables_selected_only = false,
 simple_mixer_show_master = false,
 simple_mixer_master_position = "left",
 simple_mixer_master_display_mode = "inline",
 simple_mixer_master_window_open = false,
 simple_mixer_master_window_x = -1,
 simple_mixer_master_window_y = -1,
 simple_mixer_master_window_width = 110,
 simple_mixer_master_window_height = 700,
 simple_mixer_scroll_selected_track_into_view = false,
 simple_mixer_show_rack = true,
 simple_mixer_rack_width = 220,
 simple_mixer_rack_thumb_height = 90,
 simple_mixer_rack_bg_color = 0x1A1A1AFF,
 simple_mixer_rack_header_height = 28,
 simple_mixer_rack_body_collapsed = false,
 simple_mixer_rack_pin_track_guid = "",
 simple_mixer_rack_add_fx_target = "tk_fx_browser",
 simple_mixer_show_track_buttons = true,
 simple_mixer_spacer_style = "line",
 simple_mixer_divider_show_border = true,
 simple_mixer_divider_filled = false,
 simple_mixer_divider_use_track_color = true,
 simple_mixer_divider_custom_color = 0x444444FF,
 simple_mixer_divider_border_custom_color = 0x888888FF,
 simple_mixer_divider_text_use_track_color = true,
 simple_mixer_divider_text_custom_color = 0xFFFFFFFF,
 simple_mixer_divider_width = 20,
 simple_mixer_track_separator_enabled = false,
 simple_mixer_track_separator_use_track_color = false,
 simple_mixer_track_separator_color = 0x606060FF,
 simple_mixer_track_separator_thickness = 1.0,
 simple_mixer_track_separator_brightness = 1.0,
 simple_mixer_track_buttons_height = 16,
 simple_mixer_channel_rounding = 0,
 simple_mixer_left_padding = 0,
 simple_mixer_show_folder_groups = false,
 simple_mixer_show_folder_group_lines = false,
 simple_mixer_show_pinned_first = false,
 simple_mixer_right_pinned_guids = {},
 simple_mixer_show_track_icons = true,
 simple_mixer_track_icon_opacity = 0.3,
 simple_mixer_track_icon_size = 1.0,
 simple_mixer_track_icon_vertical_pos = 0.5,
 simple_mixer_folder_border_thickness = 2,
 simple_mixer_folder_use_track_color = true,
 simple_mixer_folder_border_color = 0x00AAFFFF,
 simple_mixer_folder_border_rounding = 4,
 simple_mixer_folder_padding = 2,
 simple_mixer_show_meters = true,
 simple_mixer_meter_width = 12,
 simple_mixer_meter_show_ticks = true,
 simple_mixer_meter_tick_size = 8,
 simple_mixer_meter_tick_color_below = 0x888888FF,
 simple_mixer_meter_tick_color_above = 0x000000FF,
 simple_mixer_meter_segment_gap = 1,
 simple_mixer_meter_smooth = false,
 simple_mixer_meter_decay_speed = 0.92,
 simple_mixer_meter_decay_db_per_sec = 24,
 simple_mixer_meter_hold_release_db_per_sec = 12,
 simple_mixer_meter_hold_time = 1.5,
 simple_mixer_meter_tap = "post",
 simple_mixer_meter_pre_calibration = -18,

 simple_mixer_meter_color_normal = 0x00CC00FF,
 simple_mixer_meter_color_mid = 0xCCFF00FF,
 simple_mixer_meter_color_high = 0xFFFF00FF,
 simple_mixer_meter_color_clip = 0xFF0000FF,
 simple_mixer_meter_bg_color = 0x1A1A1AFF,
 simple_mixer_show_vu_meter = false,
 simple_mixer_vu_pre_fader = false,
 simple_mixer_vu_pre_calibration = -18,
 simple_mixer_vu_height = 50,
 simple_mixer_vu_bg_color = 0x2A2015FF,
 simple_mixer_vu_color_normal = 0xC9A855FF,
 simple_mixer_vu_color_mid = 0xC9A855FF,
 simple_mixer_vu_color_high = 0xC9A855FF,
 simple_mixer_vu_color_clip = 0xCC5544FF,
 simple_mixer_vu_border_color = 0xB89840FF,
 simple_mixer_vu_show_db = true,
 simple_mixer_vu_integration_time = 300,
 simple_mixer_vu_needle_color = 0xDDDDDDFF,
 simple_mixer_modules_scroll_enabled = false,
 simple_mixer_modules_scroll_height = 120,
 simple_mixer_modules_track_heights = {},
 simple_mixer_show_compressor = false,
 simple_mixer_comp_height = 140,
 simple_mixer_comp_bg_color = 0x2A2A3AFF,
 simple_mixer_comp_section_color = 0x3A3A4AFF,
 simple_mixer_comp_header_color = 0x4A4A6AFF,
 simple_mixer_comp_knob_color = 0xCCCCCCFF,
 simple_mixer_comp_knob_track_color = 0x555555FF,
 simple_mixer_comp_gr_color = 0xFF6644FF,
 simple_mixer_comp_gr_bg_color = 0x333333FF,
 simple_mixer_comp_text_color = 0xAAAAAAFF,
 simple_mixer_comp_bypass_color = 0x666600FF,
 simple_mixer_comp_active_color = 0x00AA44FF,
 simple_mixer_comp_show_gr_meter = true,
 simple_mixer_comp_show_labels = true,
 simple_mixer_comp_auto_insert = false,
 simple_mixer_comp_curve_view_tracks = {},
 simple_mixer_comp_curve_height = 50,
 simple_mixer_comp_curve_color = 0x66DDEEC0,
 simple_mixer_comp_curve_bg_color = 0x101820FF,
 simple_mixer_comp_curve_grid_color = 0x33333388,
 simple_mixer_comp_curve_ref_color = 0x55555588,
 simple_mixer_comp_curve_threshold_color = 0xFFAA44CC,
 simple_mixer_show_limiter = false,
 simple_mixer_lim_height = 90,
 simple_mixer_lim_bg_color = 0x2A1A2AFF,
 simple_mixer_lim_header_color = 0x5A3A5AFF,
 simple_mixer_lim_knob_color = 0xCCCCCCFF,
 simple_mixer_lim_knob_track_color = 0x555555FF,
 simple_mixer_lim_gr_color = 0xFF4466FF,
 simple_mixer_lim_gr_bg_color = 0x333333FF,
 simple_mixer_lim_text_color = 0xAAAAAAFF,
 simple_mixer_lim_bypass_color = 0x666600FF,
 simple_mixer_lim_active_color = 0x00AA44FF,
 simple_mixer_lim_show_gr_meter = true,
 simple_mixer_lim_show_labels = true,
 simple_mixer_lim_auto_insert = false,
 simple_mixer_lim_curve_view_tracks = {},
 simple_mixer_lim_curve_height = 50,
 simple_mixer_lim_curve_color = 0xFF8866D0,
 simple_mixer_lim_curve_bg_color = 0x18101CFF,
 simple_mixer_lim_curve_grid_color = 0x33333388,
 simple_mixer_lim_curve_ref_color = 0x55555588,
 simple_mixer_lim_curve_ceiling_color = 0xFF6644CC,
 simple_mixer_show_eq = false,
 simple_mixer_eq_bg_color = 0x1A2A2AFF,
 simple_mixer_eq_header_color = 0x3A5A5AFF,
 simple_mixer_eq_knob_color = 0xCCCCCCFF,
 simple_mixer_eq_knob_track_color = 0x555555FF,
 simple_mixer_eq_text_color = 0xAAAAAAFF,
 simple_mixer_eq_bypass_color = 0x666600FF,
 simple_mixer_eq_active_color = 0x00AA88FF,
 simple_mixer_eq_show_labels = true,
 simple_mixer_eq_auto_insert = false,
 simple_mixer_eq_lf_bg = 0xFF666618,
 simple_mixer_eq_lmf_bg = 0xFFAA4418,
 simple_mixer_eq_hmf_bg = 0x66FF6618,
 simple_mixer_eq_hf_bg = 0x6666FF18,
 simple_mixer_eq_band_colors = true,
 simple_mixer_eq_lf_color = 0xE0605AFF,
 simple_mixer_eq_lmf_color = 0xE89A3AFF,
 simple_mixer_eq_hmf_color = 0x5CC870FF,
 simple_mixer_eq_hf_color = 0x6A8CF0FF,
 simple_mixer_eq_curve_view_tracks = {},
 simple_mixer_eq_curve_color = 0x66DDEEC0,
 simple_mixer_eq_curve_bg_color = 0x0D1A1AFF,
 simple_mixer_eq_curve_grid_color = 0x33333388,
 simple_mixer_eq_curve_zero_color = 0x555555FF,
 simple_mixer_eq_curve_show_dots = true,
 simple_mixer_sidebar_collapsed = true,
 simple_mixer_sidebar_autohide = false,
 simple_mixer_sidebar_mode = "settings",
 simple_mixer_sidebar_text = "",
 simple_mixer_sidebar_text_size = 14,
 simple_mixer_sidebar_text_color = 0xAAAAAAFF,
 simple_mixer_presets_open = true,
 simple_mixer_snapshots_open = true,
 simple_mixer_current_snapshot = "",
 simple_mixer_new_snapshot_name = "",
 simple_mixer_snapshot_include_faders = true,
 simple_mixer_show_open = true,
 simple_mixer_input_open = true,
 simple_mixer_output_open = true,
 simple_mixer_inputfx_open = true,
 simple_mixer_recmode_open = true,
 simple_mixer_hide_all_dividers = false,
 simple_mixer_font_name = "Arial",
 simple_mixer_button_font_name = "Arial",
 simple_mixer_remember_state = true,
 simple_mixer_last_dock_id = -1,
 simple_mixer_channel_width = 120,
 simple_mixer_master_channel_width = 120,
 simple_mixer_track_name_centered = false,
 simple_mixer_rms_position = "top",
 simple_mixer_auto_all = false,
 simple_mixer_auto_add_new_tracks = false,
 simple_mixer_show_fps = false,
 simple_mixer_show_hscrollbar = false,
 simple_mixer_button_text_hover_color = nil,
 simple_mixer_button_text_active_color = nil,
 simple_mixer_fader_bg_style = 0,
 simple_mixer_fader_bg_gradient_top = 0x606060FF,
 simple_mixer_fader_bg_gradient_bottom = 0x202020FF,
 simple_mixer_fader_bg_gradient_middle = 0x404040FF,
 simple_mixer_fader_bg_use_three_color = false,
 simple_mixer_fader_bg_inset = false,
 simple_mixer_fader_bg_glow = false,
 simple_mixer_fader_bg_glow_color = 0x00FFFF40,
 simple_mixer_fader_style = 0,
 simple_mixer_fader_cyberpunk_color = 0x00FFFFFF,
 simple_mixer_fader_handle_scale = 1.0,
 simple_mixer_show_gain_staging = true,
 simple_mixer_hide_tcp_icons = false,
 simple_mixer_track_icon_position = "overlay",
 simple_mixer_track_icon_section_height = 40,
 simple_mixer_track_icon_section_bg = true,
 simple_mixer_show_trim = false,
 simple_mixer_trim_bg_color = 0x2A2A1AFF,
 simple_mixer_trim_header_color = 0x5A5A3AFF,
 simple_mixer_trim_knob_color = 0xCCCCCCFF,
 simple_mixer_trim_text_color = 0xAAAAAAFF,
 simple_mixer_trim_active_color = 0x88AA00FF,
 simple_mixer_trim_auto_insert = true,
 simple_mixer_strip_routing_order = 0,
 simple_mixer_auto_remove_unused_fx = false,
 simple_mixer_knob_style = 0,
 simple_mixer_vu_style = 0,
 simple_mixer_cue_mode_guid = "",
 simple_mixer_cue_fader_color = 0xE06C75FF,
 simple_mixer_cue_send_prefader = true,
 simple_mixer_cue_colors = {},
}

local function EnsureFolder(path)
 local sep = os_separator
 local parts = {}
 for part in path:gmatch("[^/\\]+") do
  table.insert(parts, part)
 end
 local current = ""
 for i, part in ipairs(parts) do
  if i == 1 and part:match(":$") then
   current = part .. sep
  else
   current = current .. part .. sep
  end
  r.RecursiveCreateDirectory(current:sub(1, -2), 0)
 end
end

local function EnsureMixerSettingsFolder()
 EnsureFolder(mixer_settings_path)
end

local function GetMixerSettingsFilename()
 local project_path = GetProjectPathCached()
 local project_name = r.GetProjectName(0, "")
 local base_name = project_name:gsub("%.rpp$", "")
 if MIXER_INSTANCE.id == "default" then
  return mixer_settings_path .. base_name .. "_mixer.json"
 end
 return mixer_settings_path .. base_name .. "_mixer_instance_" .. MIXER_INSTANCE.id .. ".json"
end

local mixer_settings_dirty = false

local function WriteMixerSettingsToDisk()
 EnsureMixerSettingsFolder()
 local filename = GetMixerSettingsFilename()
 local file = io.open(filename, "w")
 if file then
  local data = {}
  for k, v in pairs(settings) do
   if k:find("^simple_mixer_") then
    -- own colours, not the palette ones shown while the mixer is drawn
    if MixerSettingForSave then v = MixerSettingForSave(k, v) end
    data[k] = v
   end
  end
  file:write(json.encode(data))
  file:close()
  mixer_settings_dirty = false
 end
end

local function SaveMixerSettings()
 mixer_settings_dirty = true
end

local function IsRightPinned(guid)
 if not guid or guid == "" then return false end
 local set = settings._right_pinned_set
 if not set then
  set = {}
  local list = settings.simple_mixer_right_pinned_guids
  if type(list) == "table" then
   for _, g in ipairs(list) do set[g] = true end
  end
  settings._right_pinned_set = set
 end
 return set[guid] == true
end

local function ToggleRightPin(track)
 if not track or not r.ValidatePtr2(0, track, "MediaTrack*") then return end
 local guid = r.GetTrackGUID(track)
 if not guid or guid == "" then return end
 if type(settings.simple_mixer_right_pinned_guids) ~= "table" then
  settings.simple_mixer_right_pinned_guids = {}
 end
 local list = settings.simple_mixer_right_pinned_guids
 for i, g in ipairs(list) do
  if g == guid then
   table.remove(list, i)
   settings._right_pinned_set = nil
   mixer_state.scan_invalidate_counter = (mixer_state.scan_invalidate_counter or 0) + 1
   SaveMixerSettings()
   return
  end
 end
 table.insert(list, guid)
 settings._right_pinned_set = nil
 mixer_state.scan_invalidate_counter = (mixer_state.scan_invalidate_counter or 0) + 1
 SaveMixerSettings()
end

local function LoadMixerSettings()
 EnsureMixerSettingsFolder()
 local filename = GetMixerSettingsFilename()
 local file = io.open(filename, "r")
 if file then
  local content = file:read("*all")
  file:close()
  if content and content ~= "" then
   local ok, data = pcall(json.decode, content)
   if ok and data then
    for k, v in pairs(data) do
     if k:find("^simple_mixer_") then
      settings[k] = v
     end
    end
   end
  end
 end
end

local _cached_project_tracks = nil
local _cached_project_tracks_key = nil
local _cached_hidden_tracks = nil
local _cached_hidden_tracks_key = nil

local SaveProjectMixerTracks

local function GetProjectMixerTracks()
 local project_file = GetProjectPathCached()
 if project_file == "" then return {} end
 if _cached_project_tracks_key == project_file and _cached_project_tracks then
  return _cached_project_tracks
 end
 local key = InstanceKey("simple_mixer_tracks_" .. project_file)
 local tracks_json = r.GetExtState(EXT_STATE_KEY, key)
 if tracks_json ~= "" then
  local success, tracks = pcall(function() return json.decode(tracks_json) end)
  if success and tracks then
   local validated_tracks = {}
   local needs_repair = false
   for _, track_data in ipairs(tracks) do
    if type(track_data) == "string" then
     table.insert(validated_tracks, track_data)
    elseif type(track_data) == "table" then
     needs_repair = true
     if track_data.guid and type(track_data.guid) == "string" then
      table.insert(validated_tracks, track_data.guid)
     elseif track_data[1] and type(track_data[1]) == "string" then
      table.insert(validated_tracks, track_data[1])
     end
    end
   end
   if needs_repair then
    SaveProjectMixerTracks(validated_tracks)
   end
   _cached_project_tracks = validated_tracks
   _cached_project_tracks_key = project_file
   return validated_tracks
  end
 end
 _cached_project_tracks = {}
 _cached_project_tracks_key = project_file
 return _cached_project_tracks
end

SaveProjectMixerTracks = function(tracks)
 local project_file = GetProjectPathCached()
 if project_file == "" then return end
 local key = InstanceKey("simple_mixer_tracks_" .. project_file)
 local tracks_json = json.encode(tracks)
 r.SetExtState(EXT_STATE_KEY, key, tracks_json, true)
 _cached_project_tracks = tracks
 _cached_project_tracks_key = project_file
 mixer_state.scan_invalidate_counter = (mixer_state.scan_invalidate_counter or 0) + 1
end

local function GetProjectMixerPresets()
 local project_file = GetProjectPathCached()
 if project_file == "" then return {} end
 local key = InstanceKey("simple_mixer_presets_" .. project_file)
 local presets_json = r.GetExtState(EXT_STATE_KEY, key)
 if presets_json and presets_json ~= "" then
  local success, presets = pcall(json.decode, presets_json)
  if success and presets then
   return presets
  end
 end
 return {}
end

local function SaveProjectMixerPresets(presets)
 local project_file = GetProjectPathCached()
 if project_file == "" then return end
 local key = InstanceKey("simple_mixer_presets_" .. project_file)
 local presets_json = json.encode(presets)
 r.SetExtState(EXT_STATE_KEY, key, presets_json, true)
end

local function EnsurePresetDir()
 local presets_dir = r.GetResourcePath() .. "/Scripts/TK Scripts/Mixer/tk_mixer_presets"
 r.RecursiveCreateDirectory(presets_dir, 0)
 return presets_dir
end

local SETTINGS_PRESET_BLACKLIST = {
 simple_mixer_window_open = true,
 simple_mixer_settings_popup_open = true,
 simple_mixer_current_preset = true,
 simple_mixer_preset_name_input = true,
 simple_mixer_new_preset_name = true,
 simple_mixer_current_snapshot = true,
 simple_mixer_new_snapshot_name = true,
 simple_mixer_snapshot_include_faders = true,
}

local GetProjectMixerHiddenTracks
local SaveProjectMixerHiddenTracks

local function SaveMixerPreset(name)
 local presets_dir = EnsurePresetDir()
 local preset_path = presets_dir .. "/" .. name .. ".json"
 local saved_settings = {}
 for k, v in pairs(settings) do
  if type(k) == "string" and k:find("^simple_mixer_") and not SETTINGS_PRESET_BLACKLIST[k] then
   local t = type(v)
   if t == "string" or t == "number" or t == "boolean" then
    if MixerSettingForSave then v = MixerSettingForSave(k, v) end
    saved_settings[k] = v
   end
  end
 end
 local preset_data = {
  version = 2,
  settings = saved_settings,
 }
 local file = io.open(preset_path, "w")
 if file then
  file:write(json.encode(preset_data))
  file:close()
 end
end

local function LoadMixerPreset(name)
 local presets_dir = EnsurePresetDir()
 local preset_path = presets_dir .. "/" .. name .. ".json"
 local file = io.open(preset_path, "r")
 if file then
  local content = file:read("*all")
  file:close()
  local ok, preset_data = pcall(json.decode, content)
  if ok and preset_data then
   if preset_data.settings then
    for k, v in pairs(preset_data.settings) do
     settings[k] = v
    end
    SaveMixerSettings()
   end
   settings.simple_mixer_current_preset = name
  end
 end
end

local function GetProjectSnapshots()
 local project_file = GetProjectPathCached()
 if project_file == "" then return {} end
 local key = InstanceKey("simple_mixer_snapshots_" .. project_file)
 local js = r.GetExtState(EXT_STATE_KEY, key)
 if js and js ~= "" then
  local ok, data = pcall(json.decode, js)
  if ok and type(data) == "table" then return data end
 end
 return {}
end

local function SaveProjectSnapshots(snapshots)
 local project_file = GetProjectPathCached()
 if project_file == "" then return end
 local key = InstanceKey("simple_mixer_snapshots_" .. project_file)
 r.SetExtState(EXT_STATE_KEY, key, json.encode(snapshots or {}), true)
end

local function SaveProjectSnapshot(name, include_faders)
 if not name or name == "" then return end
 local snapshots = GetProjectSnapshots()
 local tracks = GetProjectMixerTracks()
 local hidden = GetProjectMixerHiddenTracks()
 local hidden_list = {}
 for guid, is_hidden in pairs(hidden or {}) do
  if is_hidden then table.insert(hidden_list, guid) end
 end
 local entry = {
  tracks = tracks,
  hidden = hidden_list,
 }
 if include_faders then
  local faders = {}
  for _, guid in ipairs(tracks) do
   local track = r.BR_GetMediaTrackByGUID(0, guid)
   if track then
    faders[guid] = {
     vol = r.GetMediaTrackInfo_Value(track, "D_VOL"),
     pan = r.GetMediaTrackInfo_Value(track, "D_PAN"),
     mute = r.GetMediaTrackInfo_Value(track, "B_MUTE"),
     solo = r.GetMediaTrackInfo_Value(track, "I_SOLO"),
    }
   end
  end
  entry.faders = faders
 end
 snapshots[name] = entry
 SaveProjectSnapshots(snapshots)
end

local function LoadProjectSnapshot(name)
 if not name or name == "" then return end
 local snapshots = GetProjectSnapshots()
 local entry = snapshots[name]
 if not entry then return end
 if entry.tracks then
  SaveProjectMixerTracks(entry.tracks)
 end
 if entry.hidden then
  local hidden = {}
  for _, guid in ipairs(entry.hidden) do hidden[guid] = true end
  SaveProjectMixerHiddenTracks(hidden)
 end
 if entry.faders then
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  for guid, vals in pairs(entry.faders) do
   local track = r.BR_GetMediaTrackByGUID(0, guid)
   if track then
    if vals.vol  then r.SetMediaTrackInfo_Value(track, "D_VOL",  vals.vol)  end
    if vals.pan  then r.SetMediaTrackInfo_Value(track, "D_PAN",  vals.pan)  end
    if vals.mute then r.SetMediaTrackInfo_Value(track, "B_MUTE", vals.mute) end
    if vals.solo then r.SetMediaTrackInfo_Value(track, "I_SOLO", vals.solo) end
   end
  end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock("Load Mixer Snapshot: " .. name, -1)
 end
 settings.simple_mixer_current_snapshot = name
end

local function DeleteProjectSnapshot(name)
 if not name or name == "" then return end
 local snapshots = GetProjectSnapshots()
 snapshots[name] = nil
 SaveProjectSnapshots(snapshots)
end

local function SavePinnedParams()
 local data = {}
 for track_guid, params in pairs(simple_mixer_pinned_params) do
  data[track_guid] = {}
  for key, pp in pairs(params) do
   data[track_guid][key] = {
    fxidx = pp.fxidx,
    paramidx = pp.paramidx,
    fx_name = pp.fx_name,
    param_name = pp.param_name,
    fx_guid = pp.fx_guid
   }
  end
 end
 local json_str = json.encode(data)
 r.SetExtState(EXT_STATE_KEY, InstanceKey("pinned_params"), json_str, true)
end

local function LoadPinnedParams()
 local json_str = r.GetExtState(EXT_STATE_KEY, InstanceKey("pinned_params"))
 if json_str == "" then return end
 local ok, data = pcall(json.decode, json_str)
 if not ok or not data then return end
 simple_mixer_pinned_params = {}
 for track_guid, params in pairs(data) do
  local track = r.BR_GetMediaTrackByGUID(0, track_guid)
  if track then
   simple_mixer_pinned_params[track_guid] = {}
   local _, track_name = r.GetTrackName(track)
   local is_master = (track == r.GetMasterTrack(0))
   local track_num = is_master and "M" or tostring(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
   for key, pp in pairs(params) do
    local fx_guid = pp.fx_guid
    if (not fx_guid or fx_guid == "") and pp.fxidx then
     fx_guid = r.TrackFX_GetFXGUID(track, pp.fxidx)
    end
    simple_mixer_pinned_params[track_guid][key] = {
     track = track,
     track_num = track_num,
     track_name = track_name,
     fxidx = pp.fxidx,
     paramidx = pp.paramidx,
     fx_name = pp.fx_name,
     param_name = pp.param_name,
     fx_guid = fx_guid
    }
   end
  end
 end
end

local function RemapPinnedFXIndices(track)
 if not track or not r.ValidatePtr(track, "MediaTrack*") then return false end
 local track_guid = r.GetTrackGUID(track)
 local cache = simple_mixer_pinned_params[track_guid]
 if not cache or not next(cache) then return false end
 local fx_count = r.TrackFX_GetCount(track)
 local guid_to_idx = {}
 for i = 0, fx_count - 1 do
  local g = r.TrackFX_GetFXGUID(track, i)
  if g and g ~= "" then guid_to_idx[g] = i end
 end
 local moves = {}
 for key, pp in pairs(cache) do
  local fg = pp.fx_guid
  if (not fg or fg == "") and pp.fxidx then
   pp.fx_guid = r.TrackFX_GetFXGUID(track, pp.fxidx)
   fg = pp.fx_guid
  end
  if fg and fg ~= "" then
   local new_idx = guid_to_idx[fg]
   if new_idx and new_idx ~= pp.fxidx then
    table.insert(moves, { old_key = key, old_idx = pp.fxidx, new_idx = new_idx, paramidx = pp.paramidx, pp = pp })
   end
  end
 end
 if #moves == 0 then return false end
 local _, chunk = r.GetTrackStateChunk(track, "", false)
 if chunk then
  local parm_start, parm_end = chunk:find("PARM_TCP [^\n]+")
  if parm_start then
   local line = chunk:sub(parm_start, parm_end)
   local prefix = "PARM_TCP "
   local toks = {}
   for tok in (line:sub(#prefix + 1) .. " "):gmatch("(%S+)%s+") do table.insert(toks, tok) end
   local mapped = {}
   for _, m in ipairs(moves) do
    mapped[m.old_idx .. ":" .. m.paramidx] = "__TKREMAP__" .. m.new_idx .. ":" .. m.paramidx
   end
   for i, t in ipairs(toks) do
    if mapped[t] then toks[i] = mapped[t] end
   end
   for i, t in ipairs(toks) do
    if t:sub(1, 11) == "__TKREMAP__" then toks[i] = t:sub(12) end
   end
   local new_line = prefix .. table.concat(toks, " ")
   local new_chunk = chunk:sub(1, parm_start - 1) .. new_line .. chunk:sub(parm_end + 1)
   r.SetTrackStateChunk(track, new_chunk, false)
  end
 end
 for _, m in ipairs(moves) do
  cache[m.old_key] = nil
  m.pp.fxidx = m.new_idx
  m.pp.fx_name = ({ r.TrackFX_GetFXName(track, m.new_idx, "") })[2] or m.pp.fx_name
  cache[m.new_idx .. "_" .. m.paramidx] = m.pp
 end
 r.TrackList_AdjustWindows(false)
 return true
end

local function SyncEmbeddedParams(target_track)
 if not target_track or not r.ValidatePtr(target_track, "MediaTrack*") then return 0 end
 local track_guid = r.GetTrackGUID(target_track)
 if not simple_mixer_pinned_params[track_guid] then
  simple_mixer_pinned_params[track_guid] = {}
 end
 local remapped = RemapPinnedFXIndices(target_track)
 local added_count = 0
 local removed_count = 0
 local _, track_name = r.GetTrackName(target_track)
 local is_master = (target_track == r.GetMasterTrack(0))
 local track_num = is_master and "M" or tostring(r.GetMediaTrackInfo_Value(target_track, "IP_TRACKNUMBER"))
 local tcp_params = {}
 local num_tcp_params = r.CountTCPFXParms(0, target_track)
 for i = 0, num_tcp_params - 1 do
  local retval, fx_idx, param_idx = r.GetTCPFXParm(0, target_track, i)
  if retval then
   local key = fx_idx .. "_" .. param_idx
   tcp_params[key] = true
   local _, fx_name = r.TrackFX_GetFXName(target_track, fx_idx, "")
   local _, param_name = r.TrackFX_GetParamName(target_track, fx_idx, param_idx, "")
   if not simple_mixer_pinned_params[track_guid][key] then
    simple_mixer_pinned_params[track_guid][key] = {
     track = target_track,
     track_num = track_num,
     track_name = track_name,
     fxidx = fx_idx,
     paramidx = param_idx,
     fx_name = fx_name,
     param_name = param_name,
     fx_guid = r.TrackFX_GetFXGUID(target_track, fx_idx)
    }
    added_count = added_count + 1
   end
  end
 end
 for key, _ in pairs(simple_mixer_pinned_params[track_guid]) do
  if not tcp_params[key] then
   simple_mixer_pinned_params[track_guid][key] = nil
   removed_count = removed_count + 1
  end
 end
 if added_count > 0 or removed_count > 0 or remapped then
  SavePinnedParams()
 end
 return added_count
end

local function RemoveParamFromTCP(track, fxidx, paramidx)
 if not track or not r.ValidatePtr(track, "MediaTrack*") then return false end
 local param_val = r.TrackFX_GetParam(track, fxidx, paramidx)
 r.TrackFX_SetParam(track, fxidx, paramidx, param_val)
 r.Main_OnCommand(41141, 0)
 return true
end

local function AddParamToTCP(track, fxidx, paramidx)
 if not track or not r.ValidatePtr(track, "MediaTrack*") then return false end
 local _, chunk = r.GetTrackStateChunk(track, "", false)
 if not chunk then return false end
 local new_param = fxidx .. ":" .. paramidx
 local parm_start, parm_end = chunk:find("PARM_TCP [^\n]+")
 if parm_start then
  local parm_line = chunk:sub(parm_start, parm_end)
  if parm_line:find(new_param, 1, true) then
   return true
  end
  local new_chunk = chunk:sub(1, parm_end) .. " " .. new_param .. chunk:sub(parm_end + 1)
  r.SetTrackStateChunk(track, new_chunk, false)
 else
  local fx_start = chunk:find("<FXCHAIN[^\n]*\n")
  if not fx_start then
   return false
  end
  local fx_line_end = chunk:find("\n", fx_start)
  if not fx_line_end then return false end
  local new_chunk = chunk:sub(1, fx_line_end) .. "PARM_TCP " .. new_param .. "\n" .. chunk:sub(fx_line_end + 1)
  r.SetTrackStateChunk(track, new_chunk, false)
 end
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
 return true
end

local function GetProjectMixerHiddenTracks_impl()
 local project_file = GetProjectPathCached()
 if project_file == "" then return {} end
 if _cached_hidden_tracks_key == project_file and _cached_hidden_tracks then
  return _cached_hidden_tracks
 end
 local key = InstanceKey("simple_mixer_hidden_tracks_" .. project_file)
 local hidden_json = r.GetExtState(EXT_STATE_KEY, key)
 local hidden = {}
 if hidden_json and hidden_json ~= "" then
  local success, list = pcall(function() return json.decode(hidden_json) end)
  if success and type(list) == "table" then
   for _, guid in ipairs(list) do
    if type(guid) == "string" then
     hidden[guid] = true
    end
   end
  end
 end
 _cached_hidden_tracks = hidden
 _cached_hidden_tracks_key = project_file
 return hidden
end
GetProjectMixerHiddenTracks = GetProjectMixerHiddenTracks_impl

SaveProjectMixerHiddenTracks = function(hidden)
 local project_file = GetProjectPathCached()
 if project_file == "" then return end
 local key = InstanceKey("simple_mixer_hidden_tracks_" .. project_file)
 local list = {}
 for guid, is_hidden in pairs(hidden or {}) do
  if is_hidden and type(guid) == "string" then
   list[#list + 1] = guid
  end
 end
 table.sort(list)
 r.SetExtState(EXT_STATE_KEY, key, json.encode(list), true)
 _cached_hidden_tracks = hidden
 _cached_hidden_tracks_key = project_file
 mixer_state.scan_invalidate_counter = (mixer_state.scan_invalidate_counter or 0) + 1
end

local channelstrip_fx_cache = {}

function GetChannelColorIntensity()
 local intensity = settings.simple_mixer_channel_color_intensity or 1.0
 return math.max(0.1, math.min(1.0, intensity))
end

function GetChannelTrackColor(track, alpha, is_selected, selected_boost)
 if not track then return nil end
 local track_color = r.GetTrackColor(track)
 if not track_color or track_color == 0 then return nil end
 local r_val, g_val, b_val = r.ColorFromNative(track_color)
 if is_selected and selected_boost and selected_boost > 0 then
  r_val = math.min(255, r_val + (255 - r_val) * selected_boost)
  g_val = math.min(255, g_val + (255 - g_val) * selected_boost)
  b_val = math.min(255, b_val + (255 - b_val) * selected_boost)
 end
 return r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, (alpha or 1.0) * GetChannelColorIntensity())
end

function GetChannelTextColor(track)
 if not settings.simple_mixer_channel_text_auto then
  return settings.simple_mixer_channel_text_color or 0xFFFFFFFF
 end
 if not track or track == 0 then
  return settings.simple_mixer_channel_text_color or 0xFFFFFFFF
 end
 local tc = r.GetTrackColor(track)
 if not tc or tc == 0 then
  return settings.simple_mixer_channel_text_color or 0xFFFFFFFF
 end
 local rv, gv, bv = r.ColorFromNative(tc)
 local lum = (0.2126 * rv + 0.7152 * gv + 0.0722 * bv) / 255
 if lum > 0.55 then
  return 0x000000FF
 else
  return 0xFFFFFFFF
 end
end

local STRIP_OFFSET = {
 EQ = 0,
 COMP = 19,
 LIM = 26,
 ROUTING = 33,
 EQ_BYPASS = 34,
 COMP_BYPASS = 35,
 LIM_BYPASS = 36
}

local _fx_param_cache = {}
local FX_PARAM_CACHE_TTL = 0.05

local function GetTrackFXParamCached(track, fx_index, param_idx)
 if not track or fx_index < 0 then return 0 end
 local key = tostring(track) .. "|" .. fx_index
 local entry = _fx_param_cache[key]
 local now = r.time_precise()
 if entry then
  local last = entry.ts[param_idx]
  if last and (now - last) < FX_PARAM_CACHE_TTL then
    entry.last_touch = now
   return entry.params[param_idx]
  end
 else
  entry = { params = {}, ts = {}, enabled_t = -1, last_touch = now }
  _fx_param_cache[key] = entry
 end
 local v = r.TrackFX_GetParam(track, fx_index, param_idx)
 entry.params[param_idx] = v
 entry.ts[param_idx] = now
 entry.last_touch = now
 return v
end

local function GetTrackFXEnabledCached(track, fx_index)
 if not track or fx_index < 0 then return false end
 local key = tostring(track) .. "|" .. fx_index
 local entry = _fx_param_cache[key]
 local now = r.time_precise()
 if entry and entry.enabled_t and (now - entry.enabled_t) > 0 and (now - entry.enabled_t) < FX_PARAM_CACHE_TTL then
    entry.last_touch = now
  return entry.enabled
 end
 if not entry then
    entry = { params = {}, ts = {}, enabled_t = -1, last_touch = now }
  _fx_param_cache[key] = entry
 end
 local en = r.TrackFX_GetEnabled(track, fx_index)
 entry.enabled = en
 entry.enabled_t = now
 entry.last_touch = now
 return en
end

local function InvalidateFXParamCache(track, fx_index, param_idx)
 if not track then return end
 local key = tostring(track) .. "|" .. fx_index
 local entry = _fx_param_cache[key]
 if not entry then return end
 entry.last_touch = r.time_precise()
 if param_idx then
  entry.ts[param_idx] = nil
 else
  entry.ts = {}
  entry.enabled_t = -1
 end
end

function FindOrValidateCachedFX(cache, track, track_guid, p1, p2)
 local cached = cache[track_guid]
 local now = r.time_precise()
 local fx_count = r.TrackFX_GetCount(track)
 if cached and cached.fx_count == fx_count and cached.last_validation
    and (now - cached.last_validation) < 0.5 then
  return cached.fx_index, cached
 end
 if cached and cached.fx_index >= 0 and cached.fx_index < fx_count then
  local retval, fx_name = r.TrackFX_GetFXName(track, cached.fx_index, "")
  if retval then
   local lo = fx_name:lower()
   if lo:find(p1, 1, true) or lo:find(p2, 1, true) then
    cached.fx_count = fx_count
    cached.last_validation = now
    return cached.fx_index, cached
   end
  end
  cache[track_guid] = nil
 end
 for i = 0, fx_count - 1 do
  local retval, fx_name = r.TrackFX_GetFXName(track, i, "")
  if retval then
   local lo = fx_name:lower()
   if lo:find(p1, 1, true) or lo:find(p2, 1, true) then
    local entry = {fx_index = i, fx_count = fx_count, last_validation = now}
    cache[track_guid] = entry
    return i, entry
   end
  end
 end
 return -1, nil
end

local function FindChannelStripFX(track, track_guid)
 local idx = FindOrValidateCachedFX(channelstrip_fx_cache, track, track_guid, "tk channel strip", "tk_channelstrip")
 return idx
end

local function InsertChannelStripFX(track, track_guid)
 local fx_index = r.TrackFX_AddByName(track, "JS:TK_ChannelStrip", false, -1)
 if fx_index >= 0 then
    r.TrackFX_Show(track, fx_index, 2)
    r.TrackFX_Show(track, fx_index, 0)
  r.TrackFX_SetEnabled(track, fx_index, true)
  channelstrip_fx_cache[track_guid] = {fx_index = fx_index, fx_count = r.TrackFX_GetCount(track), last_validation = r.time_precise()}
  local routing_order = settings.simple_mixer_strip_routing_order or 0
  r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.ROUTING, routing_order)
  r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ_BYPASS, 0)
  r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP_BYPASS, 0)
  r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM_BYPASS, 0)
 end
 return fx_index
end

local function UpdateAllStripsRoutingOrder()
 local routing_order = settings.simple_mixer_strip_routing_order or 0
 local track_count = r.CountTracks(0)
 for i = 0, track_count - 1 do
  local track = r.GetTrack(0, i)
  if track then
   local fx_count = r.TrackFX_GetCount(track)
   for j = 0, fx_count - 1 do
    local retval, fx_name = r.TrackFX_GetFXName(track, j, "")
    if retval then
     local name_lower = fx_name:lower()
     if name_lower:find("tk channel strip") or name_lower:find("tk_channelstrip") then
      r.TrackFX_SetParam(track, j, STRIP_OFFSET.ROUTING, routing_order)
      break
     end
    end
   end
  end
 end
end

local function RemoveChannelStripFromAllTracks()
 local track_count = r.CountTracks(0)
 local removed = 0
 r.PreventUIRefresh(1)
 r.Undo_BeginBlock()
 for i = -1, track_count - 1 do
  local track = (i == -1) and r.GetMasterTrack(0) or r.GetTrack(0, i)
  if track then
   local fx_count = r.TrackFX_GetCount(track)
   for j = fx_count - 1, 0, -1 do
    local retval, fx_name = r.TrackFX_GetFXName(track, j, "")
    if retval then
     local name_lower = fx_name:lower()
     if name_lower:find("tk channel strip") or name_lower:find("tk_channelstrip") then
      r.TrackFX_Delete(track, j)
      removed = removed + 1
     end
    end
   end
  end
 end
 channelstrip_fx_cache = {}
 r.Undo_EndBlock("Remove TK Channel Strip from all tracks", -1)
 r.PreventUIRefresh(-1)
 return removed
end

local function RemoveTrimFromAllTracks()
 local track_count = r.CountTracks(0)
 local removed = 0
 r.PreventUIRefresh(1)
 r.Undo_BeginBlock()
 for i = -1, track_count - 1 do
  local track = (i == -1) and r.GetMasterTrack(0) or r.GetTrack(0, i)
  if track then
   local fx_count = r.TrackFX_GetCount(track)
   for j = fx_count - 1, 0, -1 do
    local retval, fx_name = r.TrackFX_GetFXName(track, j, "")
    if retval then
     local name_lower = fx_name:lower()
     if name_lower:find("tk_trim") or name_lower:find("tk trim") then
      r.TrackFX_Delete(track, j)
      removed = removed + 1
     end
    end
   end
  end
 end
 r.Undo_EndBlock("Remove TK Trim from all tracks", -1)
 r.PreventUIRefresh(-1)
 return removed
end

local function CleanupUnusedChannelFX()
 local total = 0
 local strip_used = settings.simple_mixer_show_eq or settings.simple_mixer_show_compressor or settings.simple_mixer_show_limiter
 if not strip_used then
  total = total + RemoveChannelStripFromAllTracks()
 end
 if not settings.simple_mixer_show_trim then
  total = total + RemoveTrimFromAllTracks()
 end
 return total
end

local function FindCompressorFX(track, track_guid)
 return FindChannelStripFX(track, track_guid)
end

local function InsertCompressorFX(track, track_guid)
 return InsertChannelStripFX(track, track_guid)
end

local function ResetCompressor(track, fx_index)
 if fx_index < 0 then return end
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 0, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 1, 5)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 2, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 3, 20)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 4, 250)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.COMP + 5, 100)
end

local function EnsureCompressorFX(track, track_guid)
 local fx_index = FindCompressorFX(track, track_guid)
 if fx_index >= 0 then return fx_index end
 if not settings.simple_mixer_comp_auto_insert then return -1 end
 return InsertCompressorFX(track, track_guid)
end

local function GetCompressorParams(track, fx_index)
 if fx_index < 0 then return nil end
 local plugin_enabled = GetTrackFXEnabledCached(track, fx_index)
 local thresh = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 0)
 local ratio = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 1)
 local makeup = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 2)
 local attack = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 3)
 local release = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 4)
 local mix = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP + 5)
 local gr_db = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.COMP + 6)
 local params = {
  threshold = (thresh + 60) / 60,
  ratio = ratio / 9,
  gain = (makeup + 20) / 40,
  attack = (attack - 20) / 1980,
  release = (release - 20) / 980,
  mix = mix / 100,
  enabled = plugin_enabled and GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.COMP_BYPASS) == 1
 }
 local gr = math.min(1, math.abs(gr_db) / 20)
 params.gr = gr
 return params
end

local function SetCompressorParam(track, fx_index, param_idx, value)
 if fx_index < 0 then return end
 r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.COMP + param_idx, value)
 InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.COMP + param_idx)
end

local function DrawStyledKnob(ctx, draw_list, center_x, center_y, radius, norm_val, knob_color, is_bipolar, style, track_color)
 style = style or settings.simple_mixer_knob_style or 0
 track_color = track_color or 0x555555FF
 if MixerModern() then return MixerModernKnob(draw_list, center_x, center_y, radius, norm_val, knob_color, is_bipolar, track_color) end
 local start_angle = math.pi * 0.75
 local end_angle = math.pi * 2.25
 local center_angle = math.pi * 1.5
 local angle_range = end_angle - start_angle
 local value_angle = start_angle + norm_val * angle_range
 local seg = radius < 8 and 12 or (radius < 14 and 18 or 24)
 if style == 0 then
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x + 1, center_y + 1, radius, 0x00000066, seg)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, track_color, seg)
  local arc_radius = radius - 2
  if is_bipolar then
   if norm_val > 0.5 then
    r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, arc_radius, center_angle, value_angle, seg)
   elseif norm_val < 0.5 then
    r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, arc_radius, value_angle, center_angle, seg)
   end
  else
   if norm_val > 0.01 then
    r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, arc_radius, start_angle, value_angle, seg)
   end
  end
  r.ImGui_DrawList_PathStroke(draw_list, knob_color, 0, 2.5)
  local is_default = (is_bipolar and math.abs(norm_val - 0.5) < 0.02) or (not is_bipolar and norm_val < 0.02)
  if is_default then
   local px = center_x + math.cos(value_angle) * radius * 0.85
   local py = center_y + math.sin(value_angle) * radius * 0.85
   r.ImGui_DrawList_AddLine(draw_list, center_x, center_y, px, py, knob_color, 2)
  end
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius * 0.45, knob_color, seg)
 elseif style == 1 then
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, 0x00000066, seg)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius - 1, 0x3A3A3AFF, seg)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius - 3, 0x2A2A2AFF, seg)
  local pointer_inner = radius * 0.35
  local pointer_outer = radius - 2
  local inner_x = center_x + math.cos(value_angle) * pointer_inner
  local inner_y = center_y + math.sin(value_angle) * pointer_inner
  local outer_x = center_x + math.cos(value_angle) * pointer_outer
  local outer_y = center_y + math.sin(value_angle) * pointer_outer
  r.ImGui_DrawList_AddLine(draw_list, inner_x, inner_y, outer_x, outer_y, knob_color, 2)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, math.max(2, radius * 0.3), 0x1A1A1AFF, 16)
 elseif style == 2 then
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, 0x1A1510FF, seg)
  local metal_color = 0x6B5335FF
  local metal_highlight = 0x9A8355FF
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius - 2, metal_color, seg)
  local tick_count = math.max(5, math.floor(radius / 2))
  for i = 0, tick_count do
   local tick_angle = start_angle + (i / tick_count) * angle_range
   local tick_inner = radius - 1
   local tick_outer = radius + 1
   local tx1 = center_x + math.cos(tick_angle) * tick_inner
   local ty1 = center_y + math.sin(tick_angle) * tick_inner
   local tx2 = center_x + math.cos(tick_angle) * tick_outer
   local ty2 = center_y + math.sin(tick_angle) * tick_outer
   r.ImGui_DrawList_AddLine(draw_list, tx1, ty1, tx2, ty2, 0xFFFFFF33, 1)
  end
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius - 4, metal_highlight, seg)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x + 1, center_y + 1, radius - 6, metal_color, seg)
  local pointer_length = radius - 2
  local pointer_x = center_x + math.cos(value_angle) * pointer_length
  local pointer_y = center_y + math.sin(value_angle) * pointer_length
  r.ImGui_DrawList_AddLine(draw_list, center_x, center_y, pointer_x, pointer_y, 0x000000FF, 2)
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, math.max(2, radius * 0.2), 0x000000FF, 16)
 elseif style == 3 then
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, 0x0A0A0AFF, seg)
  local led_count = math.max(7, math.floor(radius))
  local led_radius = math.max(1, radius * 0.08)
  for i = 0, led_count - 1 do
   local led_angle = start_angle + (i / led_count) * angle_range
   local led_dist = radius - led_radius - 1
   local led_x = center_x + math.cos(led_angle) * led_dist
   local led_y = center_y + math.sin(led_angle) * led_dist
   local is_lit = (i / led_count) <= norm_val
   local led_color
   if is_lit then
    if i < led_count * 0.6 then
     led_color = 0x00FF00FF
    elseif i < led_count * 0.8 then
     led_color = 0xFFFF00FF
    else
     led_color = 0xFF0000FF
    end
   else
    led_color = 0x222222FF
   end
   r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_radius, led_color, 8)
  end
  local inner_radius = radius - led_radius * 2 - 3
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, inner_radius, 0x1A1A1AFF, seg)
  local dot_dist = inner_radius * 0.6
  local dot_x = center_x + math.cos(value_angle) * dot_dist
  local dot_y = center_y + math.sin(value_angle) * dot_dist
  r.ImGui_DrawList_AddCircleFilled(draw_list, dot_x, dot_y, math.max(1, radius * 0.1), knob_color, 8)
 elseif style == 4 then
  r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, radius - 2, start_angle, end_angle, seg)
  r.ImGui_DrawList_PathStroke(draw_list, track_color, 0, 3)
  if norm_val > 0.01 then
   if is_bipolar then
    if norm_val > 0.5 then
     r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, radius - 2, center_angle, value_angle, seg)
    else
     r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, radius - 2, value_angle, center_angle, seg)
    end
   else
    r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, radius - 2, start_angle, value_angle, seg)
   end
   r.ImGui_DrawList_PathStroke(draw_list, knob_color, 0, 3)
  end
  local dot_dist = radius - 2
  local dot_x = center_x + math.cos(value_angle) * dot_dist
  local dot_y = center_y + math.sin(value_angle) * dot_dist
  local dot_size = math.max(2, radius * 0.25)
  r.ImGui_DrawList_AddCircleFilled(draw_list, dot_x, dot_y, dot_size, knob_color, math.min(seg, 12))
  r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, math.max(2, radius * 0.2), track_color, math.min(seg, 12))
 elseif style == 5 then
  if not mixer_state.knob_image_loaded then
   local knob_image_path = script_path .. "Images" .. os_separator .. "knob01.png"
   local ok, img = pcall(r.ImGui_CreateImage, knob_image_path)
   if ok and img then
    pcall(r.ImGui_Attach, ctx, img)
    mixer_state.knob_image = img
    mixer_state.knob_image_loaded = true
   else
    mixer_state.knob_image_loaded = true
   end
  end
  if mixer_state.knob_image and r.ImGui_ValidatePtr(mixer_state.knob_image, 'ImGui_Image*') then
   local scale = 5.0
   local target_size = radius * scale
   local img_w, img_h = r.ImGui_Image_GetSize(mixer_state.knob_image)
   local aspect = img_w / img_h
   local draw_w, draw_h
   if aspect >= 1 then
    draw_w = target_size
    draw_h = target_size / aspect
   else
    draw_w = target_size * aspect
    draw_h = target_size
   end
   local img_x = center_x - draw_w / 2
   local img_y = center_y - draw_h / 2
   r.ImGui_DrawList_AddImage(draw_list, mixer_state.knob_image, img_x, img_y, img_x + draw_w, img_y + draw_h, 0, 0, 1, 1, 0xFFFFFFFF)
   local border_radius = math.min(draw_w, draw_h) / 2 * 0.6
   r.ImGui_DrawList_AddCircle(draw_list, center_x, center_y, border_radius, 0x000000FF, 32, 1)
   local knob_visual_radius = math.min(draw_w, draw_h) / 2 * 0.55
   local dot_dist = knob_visual_radius * 0.65
   local dot_x = center_x + math.cos(value_angle) * dot_dist
   local dot_y = center_y + math.sin(value_angle) * dot_dist
   local dot_size = math.max(1.5, knob_visual_radius * 0.08)
   local dot_color
   if is_bipolar then
    local deviation = math.abs(norm_val - 0.5) * 2
    if deviation < 0.3 then
     local t = deviation / 0.3
     local r_val = math.floor(t * 255)
     local g_val = 255
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    elseif deviation < 0.7 then
     local t = (deviation - 0.3) / 0.4
     local r_val = 255
     local g_val = math.floor((1 - t * 0.5) * 255)
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    else
     local t = (deviation - 0.7) / 0.3
     local r_val = 255
     local g_val = math.floor((1 - t) * 128)
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    end
   else
    if norm_val < 0.5 then
     local t = norm_val * 2
     local r_val = math.floor(t * 255)
     local g_val = 255
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    elseif norm_val < 0.8 then
     local t = (norm_val - 0.5) / 0.3
     local r_val = 255
     local g_val = math.floor((1 - t * 0.5) * 255)
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    else
     local t = (norm_val - 0.8) / 0.2
     local r_val = 255
     local g_val = math.floor((1 - t) * 128)
     dot_color = (r_val * 0x1000000) + (g_val * 0x10000) + 0x00FF
    end
   end
   r.ImGui_DrawList_AddCircleFilled(draw_list, dot_x, dot_y, dot_size, dot_color, 12)
  else
   local center_angle = (start_angle + end_angle) / 2
   r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, center_y, radius, track_color, 32)
   r.ImGui_DrawList_PathArcTo(draw_list, center_x, center_y, radius - 2, start_angle, value_angle, 32)
   r.ImGui_DrawList_PathStroke(draw_list, knob_color, 0, 3)
   local dot_dist = radius - 2
   local dx = center_x + math.cos(value_angle) * dot_dist
   local dy = center_y + math.sin(value_angle) * dot_dist
   r.ImGui_DrawList_AddCircleFilled(draw_list, dx, dy, math.max(2, radius * 0.25), knob_color, 16)
  end
 end
end

-- The mouse wheel over a module knob or button (Settings > Channel strip >
-- Mouse wheel on knobs): "ctrl" (default) turns a knob only with Ctrl held,
-- so a plain wheel always scrolls; "always" turns it with a plain wheel;
-- "off" never. With "always" a knob only takes the wheel when the wheel was
-- still a moment before: while you scroll the mixer or the modules, a knob
-- that slides under the mouse does not turn. A knob that takes the wheel
-- keeps it from the mixer and the modules scroll.
function MixerKnobWheel(ctx)
 local mode = settings.simple_mixer_knob_wheel or "ctrl"
 if mode == "off" then return 0 end
 if mode == "ctrl" then
  if not r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl()) then return 0 end
 elseif r.time_precise() < (mixer_state.knob_wheel_block or 0) then
  return 0
 end
 if r.ImGui_SetItemKeyOwner then
  r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelY())
  r.ImGui_SetItemKeyOwner(ctx, r.ImGui_Key_MouseWheelX())
 end
 mixer_state.fx_section_hovered = true
 local wheel, wheel_h = r.ImGui_GetMouseWheel(ctx)
 wheel = tonumber(wheel) or 0
 -- Shift + wheel can come in as the sideways wheel (macOS)
 if wheel == 0 then wheel = tonumber(wheel_h) or 0 end
 if wheel ~= 0 then mixer_state.knob_took_wheel = true end
 return wheel
end

-- The scrollable module area scrolls itself (its child has
-- NoScrollWithMouse, so ImGui does not scroll it before a knob can take the
-- wheel). Called inside that child, after its knobs: a wheel turn a knob took
-- does not also scroll the modules.
-- Height of one track's scrollable module area: its own (dragged with the
-- bar under the modules) or the Module height from Settings
MIXER_MODULES_HANDLE = 8

function MixerModulesHeightFor(guid)
 local own = settings.simple_mixer_modules_track_heights
 return (own and guid and own[guid]) or settings.simple_mixer_modules_scroll_height or 120
end

-- The bar under the scrollable module area. Drag: this track's height.
-- Ctrl + drag: all tracks (it becomes the Module height in Settings).
-- Double-click: this track back to the common height.
function MixerModulesHandle(ctx, track, guid, width)
 settings.simple_mixer_modules_track_heights = settings.simple_mixer_modules_track_heights or {}
 local own = settings.simple_mixer_modules_track_heights
 local x, y = r.ImGui_GetCursorScreenPos(ctx)
 r.ImGui_InvisibleButton(ctx, "##modhandle_" .. tostring(guid), width, MIXER_MODULES_HANDLE)
 local hov, act = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
 local col = GetChannelTrackColor(track, 1.0, false, 0) or MixerTone(0x888888FF)
 col = (col & 0xFFFFFF00) | ((hov or act) and 0xFF or 0x99)
 local ly = y + MIXER_MODULES_HANDLE / 2
 r.ImGui_DrawList_AddLine(r.ImGui_GetWindowDrawList(ctx), x + 4, ly, x + width - 4, ly, col, (hov or act) and 3 or 2)
 local function clamp(h) return math.floor(math.max(40, math.min(800, h)) + 0.5) end
 if r.ImGui_IsItemActivated(ctx) then
  mixer_state.modules_sync_resize = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
  if mixer_state.modules_sync_resize then
   -- all tracks start from this track's height
   settings.simple_mixer_modules_scroll_height = clamp(MixerModulesHeightFor(guid))
   for k in pairs(own) do own[k] = nil end
  end
 end
 if act and r.ImGui_IsMouseDragging(ctx, 0, 2) then
  local _, dy = r.ImGui_GetMouseDelta(ctx)
  if dy and dy ~= 0 then
   if mixer_state.modules_sync_resize then
    settings.simple_mixer_modules_scroll_height = clamp((settings.simple_mixer_modules_scroll_height or 120) + dy)
   else
    own[guid] = clamp(MixerModulesHeightFor(guid) + dy)
   end
   mixer_state.modules_resized = true
  end
 end
 if r.ImGui_IsItemDeactivated(ctx) then
  if mixer_state.modules_resized or mixer_state.modules_sync_resize then SaveMixerSettings() end
  mixer_state.modules_sync_resize, mixer_state.modules_resized = false, false
 end
 if hov and own[guid] and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
  own[guid] = nil
  SaveMixerSettings()
 end
 if hov or act then
  r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
 end
 if hov and not act then
  r.ImGui_SetTooltip(ctx, "Modules\nDrag: resize this track\nCtrl+Drag: resize all tracks" .. (own[guid] and "\nDouble-click: back to the common height" or ""))
 end
end

function MixerModulesWheel(ctx)
 if mixer_state.knob_took_wheel then return end
 if not r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_None()) then return end
 local wheel = tonumber((r.ImGui_GetMouseWheel(ctx))) or 0
 if wheel == 0 then return end
 local step = math.min(5 * r.ImGui_GetFontSize(ctx), r.ImGui_GetWindowHeight(ctx) * 0.67)
 r.ImGui_SetScrollY(ctx, r.ImGui_GetScrollY(ctx) - wheel * step)
end

-- Once a frame, before anything is drawn: a wheel turn last frame that no
-- knob took was a scroll, so the knobs leave the wheel alone for a moment
function MixerKnobWheelFrame(ctx)
 if (mixer_state.knob_last_wheel or 0) ~= 0 and not mixer_state.knob_took_wheel then
  mixer_state.knob_wheel_block = r.time_precise() + 0.35
 end
 local wheel, wheel_h = r.ImGui_GetMouseWheel(ctx)
 wheel = tonumber(wheel) or 0
 if wheel == 0 then wheel = tonumber(wheel_h) or 0 end
 mixer_state.knob_last_wheel = wheel
 mixer_state.knob_took_wheel = false
end

-- Shared mouse handling for the module knobs, in the 0..1 range of the knob:
-- drag up/down, the mouse wheel, Shift for fine steps, and a double-click back
-- to the default. Returns the new value when it changed (nil if not), hovered,
-- active.
function MixerKnobInput(ctx, id, x, y, w, h, norm, default_norm, wheel_step)
 r.ImGui_SetCursorScreenPos(ctx, x, y)
 r.ImGui_InvisibleButton(ctx, id, w, h)
 local hov = r.ImGui_IsItemHovered(ctx)
 local act = r.ImGui_IsItemActive(ctx)
 local fine = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
 local new
 if hov and default_norm and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
  new = default_norm
 elseif act then
  local _, dy = r.ImGui_GetMouseDragDelta(ctx, 0, 0.0)
  if dy and dy ~= 0 then
   new = norm - dy * (fine and 0.001 or 0.005)
   r.ImGui_ResetMouseDragDelta(ctx, 0)
  end
 elseif hov then
  local wheel = MixerKnobWheel(ctx)
  if wheel ~= 0 then
   new = norm + wheel * (wheel_step or 0.02) * (fine and 0.2 or 1)
  end
 end
 if new then
  new = math.max(0, math.min(1, new))
  if math.abs(new - norm) < 1e-9 then new = nil end
 end
 return new, hov, act
end

-- The text under a module knob: its name, or its value while you point at it
-- or turn it
function MixerKnobLabel(ctx, draw_list, x, y, text, col, hot)
 local size = 8
 local w = r.ImGui_CalcTextSize(ctx, text) * (size / r.ImGui_GetFontSize(ctx))
 r.ImGui_DrawList_AddTextEx(draw_list, nil, size, x - w / 2, y, hot and (MixerModern() and MixerModernColors().text or 0xFFFFFFFF) or col, text)
end

-- Large module size: the knob radius, and the gap between knob rows
MIXER_BIG_KNOB, MIXER_BIG_ROW = 11, 44

-- Large module size: the value under a knob (bright while you point at it or
-- turn it) and its name below that, smaller and quieter
-- Large module size: a thin ring around the knob under the mouse, so you see
-- which knob a drag or Ctrl + wheel will turn
function MixerKnobHoverRing(dl, x, y, radius, hot)
 if not hot then return end
 local col = MixerModern() and ((MixerModernColors().soft & 0xFFFFFF00) | 0x90) or 0xFFFFFF60
 r.ImGui_DrawList_AddCircle(dl, x, y, radius + 2.5, col, 24, 1)
end

-- In a narrow strip (max_w) the unit is left off ("-18.0 dB" -> "-18.0"),
-- and if that is still too wide the text gets smaller.
function MixerKnobValueName(ctx, dl, x, y, value_text, name, text_color, hot, show_name, max_w)
 local k = 1 / r.ImGui_GetFontSize(ctx)
 local function put(size, col, text, ty)
  local w = r.ImGui_CalcTextSize(ctx, text) * size * k
  if max_w and w > max_w then
   local short = text:match("^(%S+) %a+$") or text:match("^(.-)%%$")
   if short then text = short; w = r.ImGui_CalcTextSize(ctx, text) * size * k end
   if w > max_w and w > 0 then size = math.max(6.5, size * max_w / w); w = r.ImGui_CalcTextSize(ctx, text) * size * k end
  end
  r.ImGui_DrawList_AddTextEx(dl, nil, size, x - w / 2, ty, col, text)
 end
 put(9, hot and (MixerModern() and MixerModernColors().text or 0xFFFFFFFF) or text_color, value_text, y)
 if show_name then put(7.5, (text_color & 0xFFFFFF00) | 0x90, name, y + 10) end
end

-- Large module size: gain reduction as a bar that grows from the right, with
-- "GR" and the dB value above it and a 20 / 10 / 0 scale below. 26 px tall.
function MixerBigGRMeter(ctx, dl, x, y, w, gr_norm, bar_col, bg_col, text_color)
 local db = (gr_norm or 0) * 20
 local quiet = (text_color & 0xFFFFFF00) | 0x90
 local function put(size, col, text, tx, ty, align)
  local tw = r.ImGui_CalcTextSize(ctx, text) * (size / r.ImGui_GetFontSize(ctx))
  if align == "r" then tx = tx - tw elseif align == "c" then tx = tx - tw / 2 end
  r.ImGui_DrawList_AddTextEx(dl, nil, size, tx, ty, col, text)
 end
 put(8, quiet, "GR", x, y)
 put(8, db >= 0.1 and bar_col or quiet, db >= 0.1 and string.format("-%.1f", db) or "0.0", x + w, y, "r")
 local by = y + 10
 r.ImGui_DrawList_AddRectFilled(dl, x, by, x + w, by + 6, bg_col, 2)
 local gw = math.min(1, gr_norm or 0) * w
 if gw > 1 then
  r.ImGui_DrawList_AddRectFilled(dl, x + w - gw, by, x + w, by + 6, bar_col, 2)
 end
 put(7, quiet, "20", x, by + 8)
 put(7, quiet, "10", x + w / 2, by + 8, "c")
 put(7, quiet, "0", x + w, by + 8, "r")
end

-- Values as the knobs show them
function MixerCompValueText(track, fx_index, param_idx)
 local v = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.COMP + param_idx) or 0
 if param_idx == 0 then return string.format("%.1f dB", v) end
 if param_idx == 2 then return string.format("%+.1f dB", v) end
 if param_idx == 3 then
  if v >= 1000 then return string.format("%.1f ms", v / 1000) end
  return string.format("%.0f us", v)
 end
 if param_idx == 4 then return string.format("%.0f ms", v) end
 if param_idx == 5 then return string.format("%.0f%%", v) end
 return string.format("%.1f", v)
end

function MixerLimValueText(track, fx_index, param_idx)
 local v = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.LIM + param_idx) or 0
 if param_idx == 0 then return string.format("%.1f dB", v) end
 if param_idx == 1 or param_idx == 2 then return string.format("%.0f us", v) end
 if param_idx == 3 then return string.format("%.1f ms", v) end
 if param_idx == 4 then return string.format("%.0f ms", v) end
 if param_idx == 5 then return string.format("%.2f dB", v) end
 return string.format("%.1f", v)
end

-- Defaults in the knob's 0..1 range (the same as Reset)
MIXER_COMP_KNOB_DEFAULT = { [0] = 1.0, [2] = 0.5, [3] = 0.0, [4] = (250 - 20) / 980, [5] = 1.0 }
MIXER_LIM_KNOB_DEFAULT = { [0] = 17 / 19.9, [1] = 0.2, [2] = 0.1, [3] = 0.0, [4] = 0.25, [5] = 5.9 / 6 }

local function DrawCompKnob(ctx, draw_list, x, y, radius, value, label, track, fx_index, param_idx, col_w)
 local knob_color = settings.simple_mixer_comp_knob_color or 0xCCCCCCFF
 local track_color = settings.simple_mixer_comp_knob_track_color or 0x555555FF
 local text_color = settings.simple_mixer_comp_text_color or 0xAAAAAAFF
 DrawStyledKnob(ctx, draw_list, x, y, radius, value, knob_color, false, settings.simple_mixer_knob_style, track_color)
 local inv_btn_id = "##knob_" .. label .. "_" .. tostring(track)
 -- Large: the value and name below the knob belong to its click area
 local large = MixerModuleLarge()
 local new_value, is_hovered, is_active = MixerKnobInput(ctx, inv_btn_id, x - radius - (large and 6 or 0), y - radius, radius * 2 + (large and 12 or 0), radius * 2 + (large and 20 or 0), value, MIXER_COMP_KNOB_DEFAULT[param_idx])
 if new_value and fx_index >= 0 then
  SetCompressorParam(track, fx_index, param_idx, new_value)
 end
 local hot = (is_hovered or is_active) and fx_index >= 0
 if large then
  MixerKnobHoverRing(draw_list, x, y, radius, hot)
  MixerKnobValueName(ctx, draw_list, x, y + radius + 2, fx_index >= 0 and MixerCompValueText(track, fx_index, param_idx) or "", label, text_color, hot, settings.simple_mixer_comp_show_labels, col_w)
 elseif settings.simple_mixer_comp_show_labels then
  MixerKnobLabel(ctx, draw_list, x, y + radius - 1, hot and MixerCompValueText(track, fx_index, param_idx) or label, text_color, hot)
 end
 if r.ImGui_IsItemClicked(ctx, 1) and fx_index >= 0 then
  r.ImGui_OpenPopup(ctx, "comp_knob_menu_" .. label .. "_" .. tostring(track))
 end
 if r.ImGui_BeginPopup(ctx, "comp_knob_menu_" .. label .. "_" .. tostring(track)) then
  local presets = {}
  if param_idx == 0 then
   presets = {
    {name = "Reset (0 dB)", value = 1.0},
    {name = "-6 dB", value = 0.9},
    {name = "-12 dB", value = 0.8},
    {name = "-18 dB", value = 0.7},
    {name = "-24 dB", value = 0.6},
    {name = "-30 dB", value = 0.5},
   }
  elseif param_idx == 3 then
   presets = {
    {name = "Fastest (20 us)", value = 0.0},
    {name = "Fast (500 us)", value = 0.25},
    {name = "Medium (1 ms)", value = 0.5},
    {name = "Slow (1.5 ms)", value = 0.75},
    {name = "Slowest (2 ms)", value = 1.0},
   }
  elseif param_idx == 4 then
   presets = {
    {name = "Fastest (20 ms)", value = 0.0},
    {name = "Fast (100 ms)", value = 0.08},
    {name = "Medium (250 ms)", value = 0.23},
    {name = "Slow (500 ms)", value = 0.49},
    {name = "Very Slow (750 ms)", value = 0.74},
    {name = "Slowest (1 sec)", value = 1.0},
   }
  elseif param_idx == 2 then
   presets = {
    {name = "Reset (0 dB)", value = 0.5},
    {name = "+3 dB", value = 0.575},
    {name = "+6 dB", value = 0.65},
    {name = "+12 dB", value = 0.8},
    {name = "-3 dB", value = 0.425},
    {name = "-6 dB", value = 0.35},
   }
  elseif param_idx == 5 then
   presets = {
    {name = "Reset (100%)", value = 1.0},
    {name = "75%", value = 0.75},
    {name = "50%", value = 0.5},
    {name = "25%", value = 0.25},
    {name = "0% (Dry)", value = 0.0},
   }
  end
  for _, preset in ipairs(presets) do
   if r.ImGui_MenuItem(ctx, preset.name) then
    SetCompressorParam(track, fx_index, param_idx, preset.value)
   end
  end
  r.ImGui_EndPopup(ctx)
 end
 if hot and not large and not settings.simple_mixer_comp_show_labels then
  r.ImGui_SetTooltip(ctx, label .. ": " .. MixerCompValueText(track, fx_index, param_idx))
 end
 return is_hovered
end

local function DrawRatioKnob(ctx, draw_list, x, y, radius, value, track, fx_index, param_idx)
 local btn_width = radius * 3.2
 local btn_height = radius * 1.6
 local btn_x = x - btn_width / 2
 local btn_y = y - btn_height / 2
 if MixerModern() then
  r.ImGui_DrawList_AddRectFilled(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, MixerModernColors().raised, 3)
 else
 r.ImGui_DrawList_AddRectFilled(draw_list, btn_x + 2, btn_y + 2, btn_x + btn_width + 2, btn_y + btn_height + 2, 0x00000088, 3)
 r.ImGui_DrawList_AddRectFilled(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, 0xEEEEEEFF, 3)
 r.ImGui_DrawList_AddRect(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, 0x000000FF, 3, 0, 1)
 end
 local ratio_names = {"BC4", "BC8", "BC12", "BC20", "BCAll", "4", "8", "12", "20", "All"}
 local ratio_steps = {0.0, 0.111, 0.222, 0.333, 0.444, 0.556, 0.667, 0.778, 0.889, 1.0}
 local current_idx = 1
 local min_diff = 1
 for i, v in ipairs(ratio_steps) do
  local diff = math.abs(value - v)
  if diff < min_diff then
   min_diff = diff
   current_idx = i
  end
 end
 local display_text = ratio_names[current_idx] or "4"
 local font_size = 9
 -- Large: "4:1" in a bigger font, "Ratio" on the line of the knob names
 local large = MixerModuleLarge()
 if large then
  font_size = 10
  if tonumber(display_text) then display_text = display_text .. ":1" end
 end
 local text_w = r.ImGui_CalcTextSize(ctx, display_text)
 local scaled_text_w = text_w * (font_size / r.ImGui_GetFontSize(ctx))
 local text_x = x - scaled_text_w / 2
 local text_y = btn_y + (btn_height - font_size) / 2
 r.ImGui_DrawList_AddTextEx(draw_list, nil, font_size, text_x, text_y, MixerModern() and MixerModernColors().ink or 0x000000FF, display_text)
 local label = "Ratio"
 local label_font_size = 8
 local label_w = r.ImGui_CalcTextSize(ctx, label)
 local scaled_label_w = label_w * (label_font_size / r.ImGui_GetFontSize(ctx))
 local text_color = settings.simple_mixer_comp_text_color or 0xAAAAAAFF
 if large then
  if settings.simple_mixer_comp_show_labels then
   MixerKnobValueName(ctx, draw_list, x, y + radius + 2, "", label, text_color, false, true)
  end
 else
 r.ImGui_DrawList_AddTextEx(draw_list, nil, label_font_size, x - scaled_label_w / 2, btn_y + btn_height + 1, text_color, label)
 end
 r.ImGui_SetCursorScreenPos(ctx, btn_x, btn_y)
 r.ImGui_InvisibleButton(ctx, "##ratio_btn_" .. tostring(track), btn_width, btn_height)
 local is_hovered = r.ImGui_IsItemHovered(ctx)
 local is_clicked = r.ImGui_IsItemClicked(ctx, 0)
 local is_right_clicked = r.ImGui_IsItemClicked(ctx, 1)
 if is_clicked and fx_index >= 0 then
  local next_idx = (current_idx % #ratio_steps) + 1
  SetCompressorParam(track, fx_index, param_idx, ratio_steps[next_idx])
 end
 if is_right_clicked and fx_index >= 0 then
  local prev_idx = current_idx - 1
  if prev_idx < 1 then prev_idx = #ratio_steps end
  SetCompressorParam(track, fx_index, param_idx, ratio_steps[prev_idx])
 end
 if is_hovered and fx_index >= 0 then
  local wheel = MixerKnobWheel(ctx)
  if wheel ~= 0 then
   local to_idx = math.max(1, math.min(#ratio_steps, current_idx + (wheel > 0 and 1 or -1)))
   if to_idx ~= current_idx then
    SetCompressorParam(track, fx_index, param_idx, ratio_steps[to_idx])
   end
  end
 end
 if is_hovered then
  local wheel_mode = settings.simple_mixer_knob_wheel or "ctrl"
  r.ImGui_SetTooltip(ctx, "Ratio\nClick: next ratio\nRight-click: previous ratio" ..
   (wheel_mode == "ctrl" and "\nCtrl + wheel: step through" or (wheel_mode == "always" and "\nWheel: step through" or "")))
 end
 return is_hovered
end

local function DrawGRMeter(ctx, draw_list, x, y, width, height, gr_value)
 local bg_color = settings.simple_mixer_comp_gr_bg_color or 0x333333FF
 local gr_color = settings.simple_mixer_comp_gr_color or 0xFF6644FF
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg_color, 2)
 local gr_width = gr_value * width
 if gr_width > 1 then
  r.ImGui_DrawList_AddRectFilled(draw_list, x + width - gr_width, y + 1, x + width, y + height - 1, gr_color, 1)
 end
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + height, MixerTone(0x555555FF), 2, 0, 1)
end

local function DrawDynamicsCurve(ctx, draw_list, x, y, width, height, opts)
 local bg = opts.bg or 0x101820FF
 local grid_col = opts.grid or 0x33333388
 local ref_col = opts.ref or 0x55555588
 local curve_col = opts.curve or 0x66DDEEC0
 local threshold_col = opts.threshold_col or 0xFFAA44CC
 local ceiling_col = opts.ceiling_col or 0xFF6644CC
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg, 2)
 local db_min, db_max = -60, 0
 local function dbx(db) return x + (db - db_min) / (db_max - db_min) * width end
 local function dby(db) return y + height - (db - db_min) / (db_max - db_min) * height end
 for _, db in ipairs({-48, -36, -24, -12}) do
  local gx, gy = dbx(db), dby(db)
  r.ImGui_DrawList_AddLine(draw_list, gx, y, gx, y + height, grid_col, 1)
  r.ImGui_DrawList_AddLine(draw_list, x, gy, x + width, gy, grid_col, 1)
 end
 r.ImGui_DrawList_AddLine(draw_list, dbx(db_min), dby(db_min), dbx(db_max), dby(db_max), ref_col, 1)
 if opts.threshold_db then
  local tx, ty = dbx(opts.threshold_db), dby(opts.threshold_db)
  r.ImGui_DrawList_AddLine(draw_list, tx, y, tx, y + height, threshold_col, 1)
  r.ImGui_DrawList_AddLine(draw_list, x, ty, x + width, ty, threshold_col, 1)
 end
 if opts.ceiling_db then
  local cy = dby(opts.ceiling_db)
  r.ImGui_DrawList_AddLine(draw_list, x, cy, x + width, cy, ceiling_col, 1)
 end
 local function calc_out(input_db)
  if opts.is_limiter then
   local out = input_db
   if opts.threshold_db and out > opts.threshold_db then out = opts.threshold_db end
   if opts.ceiling_db and out > opts.ceiling_db then out = opts.ceiling_db end
   return out
  else
   local out = input_db
   if opts.threshold_db and input_db > opts.threshold_db then
    local ratio = math.max(1, opts.ratio or 1)
    out = opts.threshold_db + (input_db - opts.threshold_db) / ratio
   end
   if opts.makeup_db then out = out + opts.makeup_db end
   return out
  end
 end
 local n = math.max(20, math.min(60, math.floor(width * 0.6)))
 if r.ImGui_DrawList_PathLineTo and r.ImGui_DrawList_PathStroke then
  for i = 0, n do
   local input_db = db_min + (i / n) * (db_max - db_min)
   local out_db = math.max(db_min, math.min(db_max, calc_out(input_db)))
   r.ImGui_DrawList_PathLineTo(draw_list, dbx(input_db), dby(out_db))
  end
  r.ImGui_DrawList_PathStroke(draw_list, curve_col, 0, 1.5)
 else
  local prev_px, prev_py
  for i = 0, n do
   local input_db = db_min + (i / n) * (db_max - db_min)
   local out_db = math.max(db_min, math.min(db_max, calc_out(input_db)))
   local px, py = dbx(input_db), dby(out_db)
   if prev_px then r.ImGui_DrawList_AddLine(draw_list, prev_px, prev_py, px, py, curve_col, 1.5) end
   prev_px, prev_py = px, py
  end
 end
end

local function DrawCompressorModule(ctx, draw_list, x, y, width, height, track_guid, track)
 if not settings.simple_mixer_show_compressor then return 0 end
 if not track then return 0 end
 local fx_index = FindCompressorFX(track, track_guid)
 local params = nil
 local has_comp = fx_index >= 0
 if has_comp then
  params = GetCompressorParams(track, fx_index)
 end
 local bg_color = settings.simple_mixer_comp_bg_color or 0x1A1A2AFF
 local header_color = settings.simple_mixer_comp_header_color or 0x3A3A5AFF
 local text_color = settings.simple_mixer_comp_text_color or 0xAAAAAAFF
 local bypass_color = settings.simple_mixer_comp_bypass_color or 0x666600FF
 local active_color = settings.simple_mixer_comp_active_color or 0x00AA44FF
 settings.simple_mixer_comp_curve_view_tracks = settings.simple_mixer_comp_curve_view_tracks or {}
 local show_curve = settings.simple_mixer_comp_curve_view_tracks[track_guid] == true
 local curve_h = show_curve and (settings.simple_mixer_comp_curve_height or 50) or 0
 local curve_extra = show_curve and (curve_h + 4) or 0
 local comp_height = 120 + curve_extra
 local header_height = 14
 local knob_radius = 8
 local row_height = 32
 local large = MixerModuleLarge()
 if large then
  comp_height = MixerModuleHeight("comp", track_guid)
  knob_radius, row_height = MIXER_BIG_KNOB, MIXER_BIG_ROW
 end
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + comp_height, bg_color, 3)
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + header_height, header_color, 3, r.ImGui_DrawFlags_RoundCornersTop())
 MixerModuleTitle(ctx, draw_list, x, y, width, header_height, "COMP")
 if has_comp then
  r.ImGui_SetCursorScreenPos(ctx, x + 12, y)
  if r.ImGui_InvisibleButton(ctx, "##comp_header_" .. track_guid, width - 36, header_height) then
   local hwnd = r.TrackFX_GetFloatingWindow(track, fx_index)
   r.TrackFX_Show(track, fx_index, hwnd and 2 or 3)
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   r.ImGui_OpenPopup(ctx, "##comp_reset_menu_" .. track_guid)
  end
  if r.ImGui_BeginPopup(ctx, "##comp_reset_menu_" .. track_guid) then
   if r.ImGui_MenuItem(ctx, "Reset Compressor") then
    ResetCompressor(track, fx_index)
   end
   r.ImGui_EndPopup(ctx)
  end
 end
 if has_comp then
  local bypass_btn_size = 8
  local bypass_btn_x = x + width - bypass_btn_size - 2
  local bypass_btn_y = y + 2
  local is_enabled = params and params.enabled
  local btn_color = is_enabled and active_color or bypass_color
  MixerModuleBtn(ctx, draw_list, bypass_btn_x, bypass_btn_y, bypass_btn_size, "power", btn_color)
  r.ImGui_SetCursorScreenPos(ctx, bypass_btn_x, bypass_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##comp_bypass_" .. track_guid, bypass_btn_size, bypass_btn_size) then
   r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.COMP_BYPASS, is_enabled and 0 or 1)
   InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.COMP_BYPASS)
  end
  local remove_btn_x = x + 2
  local remove_btn_y = y + 2
  MixerModuleBtn(ctx, draw_list, remove_btn_x, remove_btn_y, bypass_btn_size, "remove", MixerTone(0x333333FF))
  r.ImGui_SetCursorScreenPos(ctx, remove_btn_x, remove_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##comp_remove_" .. track_guid, bypass_btn_size, bypass_btn_size) then
   r.TrackFX_Delete(track, fx_index)
   comp_fx_cache[track_guid] = nil
  end
  local curve_btn_x = x + width - bypass_btn_size * 2 - 4
  local curve_btn_y = y + 2
  local curve_btn_col = show_curve and 0x4488FFFF or 0x444444FF
  MixerModuleBtn(ctx, draw_list, curve_btn_x, curve_btn_y, bypass_btn_size, "curve", curve_btn_col, show_curve)
  if not MixerModern() then
  local cv_w = r.ImGui_CalcTextSize(ctx, "~")
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, curve_btn_x + (bypass_btn_size - cv_w * (7 / r.ImGui_GetFontSize(ctx))) * 0.5, curve_btn_y + 1, 0xFFFFFFFF, "~")
  end
  r.ImGui_SetCursorScreenPos(ctx, curve_btn_x, curve_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##comp_curve_toggle_" .. track_guid, bypass_btn_size, bypass_btn_size) then
   settings.simple_mixer_comp_curve_view_tracks[track_guid] = not show_curve
   SaveMixerSettings()
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, show_curve and "Hide compressor curve" or "Show compressor curve")
  end
 end
 local content_y = y + header_height + 2 + curve_extra
 if not has_comp then
  local add_text = "+ Add"
  local add_w = r.ImGui_CalcTextSize(ctx, add_text)
  local add_x = x + (width - add_w) / 2
  local add_y = y + comp_height / 2 - 6
  r.ImGui_DrawList_AddText(draw_list, add_x, add_y, text_color, add_text)
  r.ImGui_SetCursorScreenPos(ctx, x, y + header_height)
  if r.ImGui_InvisibleButton(ctx, "##add_comp_" .. track_guid, width, comp_height - header_height) then
   InsertCompressorFX(track, track_guid)
  end
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + comp_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return comp_height
 end
 local left_x = x + width * (large and 0.28 or 0.25)
 local right_x = x + width * (large and 0.72 or 0.75)
 local row1_y = content_y + knob_radius + (large and 2 or 0)
 if show_curve then
  local thresh_db = (params.threshold or 0) * 60 - 60
  local ratio_real = 1 + (params.ratio or 0) * 9
  local makeup_db = ((params.gain or 0.5) - 0.5) * 40
  DrawDynamicsCurve(ctx, draw_list, x + 3, y + header_height + 2, width - 6, curve_h, {
   bg = settings.simple_mixer_comp_curve_bg_color,
   grid = settings.simple_mixer_comp_curve_grid_color,
   ref = settings.simple_mixer_comp_curve_ref_color,
   curve = settings.simple_mixer_comp_curve_color,
   threshold_col = settings.simple_mixer_comp_curve_threshold_color,
   threshold_db = thresh_db,
   ratio = ratio_real,
   makeup_db = makeup_db,
  })
 end
 DrawCompKnob(ctx, draw_list, left_x, row1_y, knob_radius, params.threshold, "Thres", track, fx_index, 0, width * 0.44 - 2)
 DrawRatioKnob(ctx, draw_list, right_x, row1_y, knob_radius, params.ratio, track, fx_index, 1)
 local row2_y = row1_y + row_height
 DrawCompKnob(ctx, draw_list, left_x, row2_y, knob_radius, params.attack, "Attack", track, fx_index, 3, width * 0.44 - 2)
 DrawCompKnob(ctx, draw_list, right_x, row2_y, knob_radius, params.release, "Release", track, fx_index, 4, width * 0.44 - 2)
 local row3_y = row2_y + row_height
 DrawCompKnob(ctx, draw_list, left_x, row3_y, knob_radius, params.gain, "Gain", track, fx_index, 2, width * 0.44 - 2)
 DrawCompKnob(ctx, draw_list, right_x, row3_y, knob_radius, params.mix, "Mix", track, fx_index, 5, width * 0.44 - 2)
 if large and settings.simple_mixer_comp_show_gr_meter then
  MixerBigGRMeter(ctx, draw_list, x + 5, row3_y + knob_radius + 23, width - 10, params.gr or 0,
   settings.simple_mixer_comp_gr_color or 0xFF6644FF, settings.simple_mixer_comp_gr_bg_color or 0x333333FF, text_color)
 elseif settings.simple_mixer_comp_show_gr_meter then
  local gr_y = row3_y + knob_radius + 11
  local gr_height = 5
  local gr_margin = 3
  DrawGRMeter(ctx, draw_list, x + gr_margin, gr_y, width - gr_margin * 2, gr_height, params.gr or 0)
 end
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + comp_height, MixerModuleBorder(), 3, 0, 1)
 r.ImGui_SetCursorScreenPos(ctx, x, y)
 return comp_height
end

-- The height a module draws at (EQ, Comp, Limiter), also when it is not
-- drawn: a module scrolled out of view keeps its place with this height, so
-- the scroll range stays the same (a smaller stand-in made the scroll jump
-- back and the lower modules unreachable)
function MixerModuleHeight(kind, guid)
 local views = settings["simple_mixer_" .. kind .. "_curve_view_tracks"]
 local curve = views and views[guid] == true
 if kind == "eq" then
  -- Large: EQ.LARGE_ROW and EQ.LARGE_FILTER (50, 52)
  if MixerModuleLarge() then
   return 14 + 4 + (curve and (45 + 4) or 0) + 50 * 4 + 52 + 4
  end
  return 14 + 4 + (curve and (45 + 4) or 0) + 32 * 4 + 34 + 4
 end
 if kind == "trim" then
  return MixerModuleLarge() and 42 or 38
 end
 local extra = curve and ((settings["simple_mixer_" .. kind .. "_curve_height"] or 50) + 4) or 0
 -- Large Comp / Limiter: three rows of MIXER_BIG_ROW, the GR meter below
 if MixerModuleLarge() then
  return (settings["simple_mixer_" .. kind .. "_show_gr_meter"] and 181 or 152) + extra
 end
 return 120 + extra
end

local Limiter = {
 fx_cache = {}
}

function Limiter.FindFX(track, track_guid)
 return FindChannelStripFX(track, track_guid)
end

function Limiter.InsertFX(track, track_guid)
 return InsertChannelStripFX(track, track_guid)
end

function Limiter.Reset(track, fx_index)
 if fx_index < 0 then return end
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 0, -3)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 1, 200)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 2, 100)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 3, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 4, 250)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.LIM + 5, -0.1)
end

function Limiter.GetParams(track, fx_index)
 if fx_index < 0 then return nil end
 local plugin_enabled = GetTrackFXEnabledCached(track, fx_index)
 local thresh = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 0)
 local lookahead = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 1)
 local attack = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 2)
 local hold = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 3)
 local release = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 4)
 local limit = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM + 5)
 local gr_db = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.LIM + 6)
 local params = {
  threshold = (thresh + 20) / 19.9,
  lookahead = lookahead / 1000,
  attack = attack / 1000,
  hold = hold / 10,
  release = release / 1000,
  limit = (limit + 6) / 6,
  enabled = plugin_enabled and GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.LIM_BYPASS) == 1,
  gr = math.min(1, math.abs(gr_db) / 20)
 }
 return params
end

function Limiter.SetParam(track, fx_index, param_idx, value)
 r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.LIM + param_idx, value)
 InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.LIM + param_idx)
end

function Limiter.DrawKnob(ctx, draw_list, x, y, radius, value, label, track, fx_index, param_idx, col_w)
 local knob_color = settings.simple_mixer_lim_knob_color or 0xCCCCCCFF
 local track_color = settings.simple_mixer_lim_knob_track_color or 0x555555FF
 local text_color = settings.simple_mixer_lim_text_color or 0xAAAAAAFF
 DrawStyledKnob(ctx, draw_list, x, y, radius, value, knob_color, false, settings.simple_mixer_knob_style, track_color)
 local large = MixerModuleLarge()
 local new_value, is_hovered, is_active = MixerKnobInput(ctx, "##limknob_" .. label .. "_" .. tostring(track), x - radius - (large and 6 or 0), y - radius, radius * 2 + (large and 12 or 0), radius * 2 + (large and 20 or 0), value, MIXER_LIM_KNOB_DEFAULT[param_idx])
 if new_value and fx_index >= 0 then
  Limiter.SetParam(track, fx_index, param_idx, new_value)
 end
 local hot = (is_hovered or is_active) and fx_index >= 0
 if large then
  MixerKnobHoverRing(draw_list, x, y, radius, hot)
  MixerKnobValueName(ctx, draw_list, x, y + radius + 2, fx_index >= 0 and MixerLimValueText(track, fx_index, param_idx) or "", label, text_color, hot, settings.simple_mixer_lim_show_labels, col_w)
 elseif settings.simple_mixer_lim_show_labels then
  MixerKnobLabel(ctx, draw_list, x, y + radius - 1, hot and MixerLimValueText(track, fx_index, param_idx) or label, text_color, hot)
 end
 if r.ImGui_IsItemClicked(ctx, 1) and fx_index >= 0 then
  r.ImGui_OpenPopup(ctx, "lim_knob_menu_" .. label .. "_" .. tostring(track))
 end
 if r.ImGui_BeginPopup(ctx, "lim_knob_menu_" .. label .. "_" .. tostring(track)) then
  local presets = {}
  if param_idx == 0 then
   presets = {
    {name = "Reset (-3 dB)", value = 0.85},
    {name = "-1 dB", value = 0.95},
    {name = "-2 dB", value = 0.9},
    {name = "-6 dB", value = 0.7},
    {name = "-10 dB", value = 0.5},
    {name = "-15 dB", value = 0.25},
   }
  elseif param_idx == 1 then
   presets = {
    {name = "Reset (200 us)", value = 0.2},
    {name = "Off (0 us)", value = 0.0},
    {name = "50 us", value = 0.05},
    {name = "100 us", value = 0.1},
    {name = "500 us", value = 0.5},
    {name = "Max (1 ms)", value = 1.0},
   }
  elseif param_idx == 2 then
   presets = {
    {name = "Reset (100 us)", value = 0.1},
    {name = "Instant (0 us)", value = 0.0},
    {name = "50 us", value = 0.05},
    {name = "200 us", value = 0.2},
    {name = "500 us", value = 0.5},
    {name = "Max (1 ms)", value = 1.0},
   }
  elseif param_idx == 3 then
   presets = {
    {name = "Reset (0 ms)", value = 0.0},
    {name = "1 ms", value = 0.1},
    {name = "2 ms", value = 0.2},
    {name = "5 ms", value = 0.5},
    {name = "10 ms", value = 1.0},
   }
  elseif param_idx == 4 then
   presets = {
    {name = "Reset (250 ms)", value = 0.25},
    {name = "Fast (50 ms)", value = 0.05},
    {name = "Medium (100 ms)", value = 0.1},
    {name = "Slow (500 ms)", value = 0.5},
    {name = "Very Slow (750 ms)", value = 0.75},
    {name = "Max (1 sec)", value = 1.0},
   }
  elseif param_idx == 5 then
   presets = {
    {name = "Reset (-0.1 dB)", value = 1.0},
    {name = "0 dB", value = 1.0},
    {name = "-0.3 dB", value = 0.95},
    {name = "-1 dB", value = 0.833},
    {name = "-2 dB", value = 0.667},
    {name = "-3 dB", value = 0.5},
    {name = "-6 dB", value = 0.0},
   }
  end
  for _, preset in ipairs(presets) do
   if r.ImGui_MenuItem(ctx, preset.name) then
    Limiter.SetParam(track, fx_index, param_idx, preset.value)
   end
  end
  r.ImGui_EndPopup(ctx)
 end
 if hot and not large and not settings.simple_mixer_lim_show_labels then
  r.ImGui_SetTooltip(ctx, label .. ": " .. MixerLimValueText(track, fx_index, param_idx))
 end
 return is_hovered
end

function Limiter.DrawGRMeter(ctx, draw_list, x, y, width, height, gr_value)
 local bg_color = settings.simple_mixer_lim_gr_bg_color or 0x333333FF
 local gr_color = settings.simple_mixer_lim_gr_color or 0xFF4466FF
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg_color, 2)
 local gr_width = gr_value * width
 if gr_width > 1 then
  r.ImGui_DrawList_AddRectFilled(draw_list, x + width - gr_width, y + 1, x + width, y + height - 1, gr_color, 1)
 end
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + height, MixerTone(0x555555FF), 2, 0, 1)
end

function Limiter.DrawModule(ctx, draw_list, x, y, width, height, track_guid, track)
 if not settings.simple_mixer_show_limiter or not track then return 0 end
 local fx_index = Limiter.FindFX(track, track_guid)
 if fx_index < 0 and settings.simple_mixer_lim_auto_insert ~= false and not track_guid:match("^MASTER") then
  fx_index = Limiter.InsertFX(track, track_guid)
 end
 local params = fx_index >= 0 and Limiter.GetParams(track, fx_index) or nil
 local has_lim = fx_index >= 0
 local bg_color = settings.simple_mixer_lim_bg_color or 0x2A1A2AFF
 local header_color = settings.simple_mixer_lim_header_color or 0x5A3A5AFF
 local text_color = settings.simple_mixer_lim_text_color or 0xAAAAAAFF
 settings.simple_mixer_lim_curve_view_tracks = settings.simple_mixer_lim_curve_view_tracks or {}
 local show_curve = settings.simple_mixer_lim_curve_view_tracks[track_guid] == true
 local curve_h = show_curve and (settings.simple_mixer_lim_curve_height or 50) or 0
 local curve_extra = show_curve and (curve_h + 4) or 0
 local lim_height, header_height, knob_radius, row_height = 120 + curve_extra, 14, 8, 32
 local large = MixerModuleLarge()
 if large then
  lim_height = MixerModuleHeight("lim", track_guid)
  knob_radius, row_height = MIXER_BIG_KNOB, MIXER_BIG_ROW
 end
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + lim_height, bg_color, 3)
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + header_height, header_color, 3, r.ImGui_DrawFlags_RoundCornersTop())
 MixerModuleTitle(ctx, draw_list, x, y, width, header_height, "LIMIT")
 if has_lim then
  r.ImGui_SetCursorScreenPos(ctx, x + 12, y)
  if r.ImGui_InvisibleButton(ctx, "##lim_header_" .. track_guid, width - 36, header_height) then
   local hwnd = r.TrackFX_GetFloatingWindow(track, fx_index)
   r.TrackFX_Show(track, fx_index, hwnd and 2 or 3)
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   r.ImGui_OpenPopup(ctx, "##lim_reset_menu_" .. track_guid)
  end
  if r.ImGui_BeginPopup(ctx, "##lim_reset_menu_" .. track_guid) then
   if r.ImGui_MenuItem(ctx, "Reset Limiter") then
    Limiter.Reset(track, fx_index)
   end
   r.ImGui_EndPopup(ctx)
  end
 end
 if has_lim then
  local btn_size, btn_x, btn_y = 8, x + width - 10, y + 2
  local btn_color = (params and params.enabled) and (settings.simple_mixer_lim_active_color or 0x00AA44FF) or (settings.simple_mixer_lim_bypass_color or 0x666600FF)
  MixerModuleBtn(ctx, draw_list, btn_x, btn_y, btn_size, "power", btn_color)
  r.ImGui_SetCursorScreenPos(ctx, btn_x, btn_y)
  if r.ImGui_InvisibleButton(ctx, "##lim_bypass_" .. track_guid, btn_size, btn_size) then
   local is_enabled = params and params.enabled
   r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.LIM_BYPASS, is_enabled and 0 or 1)
   InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.LIM_BYPASS)
  end
  local remove_btn_x = x + 2
  local remove_btn_y = y + 2
  MixerModuleBtn(ctx, draw_list, remove_btn_x, remove_btn_y, btn_size, "remove", MixerTone(0x333333FF))
  r.ImGui_SetCursorScreenPos(ctx, remove_btn_x, remove_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##lim_remove_" .. track_guid, btn_size, btn_size) then
   r.TrackFX_Delete(track, fx_index)
   Limiter.fx_cache[track_guid] = nil
  end
  local curve_btn_x = x + width - btn_size * 2 - 4
  local curve_btn_y = y + 2
  local curve_btn_col = show_curve and 0x4488FFFF or 0x444444FF
  MixerModuleBtn(ctx, draw_list, curve_btn_x, curve_btn_y, btn_size, "curve", curve_btn_col, show_curve)
  if not MixerModern() then
  local cv_w = r.ImGui_CalcTextSize(ctx, "~")
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, curve_btn_x + (btn_size - cv_w * (7 / r.ImGui_GetFontSize(ctx))) * 0.5, curve_btn_y + 1, 0xFFFFFFFF, "~")
  end
  r.ImGui_SetCursorScreenPos(ctx, curve_btn_x, curve_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##lim_curve_toggle_" .. track_guid, btn_size, btn_size) then
   settings.simple_mixer_lim_curve_view_tracks[track_guid] = not show_curve
   SaveMixerSettings()
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, show_curve and "Hide limiter curve" or "Show limiter curve")
  end
 end
 if not has_lim then
  local add_w = r.ImGui_CalcTextSize(ctx, "+ Add")
  r.ImGui_DrawList_AddText(draw_list, x + (width - add_w) / 2, y + lim_height / 2 - 6, text_color, "+ Add")
  r.ImGui_SetCursorScreenPos(ctx, x, y + header_height)
  if r.ImGui_InvisibleButton(ctx, "##add_lim_" .. track_guid, width, lim_height - header_height) then
   Limiter.InsertFX(track, track_guid)
  end
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + lim_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return lim_height
 end
 local left_x, right_x = x + width * (large and 0.28 or 0.25), x + width * (large and 0.72 or 0.75)
 local row1_y = y + header_height + 2 + curve_extra + knob_radius + (large and 2 or 0)
 if show_curve then
  local thresh_db = (params.threshold or 0) * 19.9 - 20
  local ceiling_db = (params.limit or 0) * 6 - 6
  DrawDynamicsCurve(ctx, draw_list, x + 3, y + header_height + 2, width - 6, curve_h, {
   bg = settings.simple_mixer_lim_curve_bg_color,
   grid = settings.simple_mixer_lim_curve_grid_color,
   ref = settings.simple_mixer_lim_curve_ref_color,
   curve = settings.simple_mixer_lim_curve_color,
   ceiling_col = settings.simple_mixer_lim_curve_ceiling_color,
   threshold_db = thresh_db,
   ceiling_db = ceiling_db,
   is_limiter = true,
  })
 end
 Limiter.DrawKnob(ctx, draw_list, left_x, row1_y, knob_radius, params.threshold, "Thres", track, fx_index, 0, width * 0.44 - 2)
 Limiter.DrawKnob(ctx, draw_list, right_x, row1_y, knob_radius, params.limit, "Limit", track, fx_index, 5, width * 0.44 - 2)
 local row2_y = row1_y + row_height
 Limiter.DrawKnob(ctx, draw_list, left_x, row2_y, knob_radius, params.attack, "Attack", track, fx_index, 2, width * 0.44 - 2)
 Limiter.DrawKnob(ctx, draw_list, right_x, row2_y, knob_radius, params.release, "Release", track, fx_index, 4, width * 0.44 - 2)
 local row3_y = row2_y + row_height
 Limiter.DrawKnob(ctx, draw_list, left_x, row3_y, knob_radius, params.hold, "Hold", track, fx_index, 3, width * 0.44 - 2)
 Limiter.DrawKnob(ctx, draw_list, right_x, row3_y, knob_radius, params.lookahead, "Look", track, fx_index, 1, width * 0.44 - 2)
 if large and settings.simple_mixer_lim_show_gr_meter then
  MixerBigGRMeter(ctx, draw_list, x + 5, row3_y + knob_radius + 23, width - 10, params.gr or 0,
   settings.simple_mixer_lim_gr_color or 0xFF4466FF, settings.simple_mixer_lim_gr_bg_color or 0x333333FF, text_color)
 elseif settings.simple_mixer_lim_show_gr_meter then
  Limiter.DrawGRMeter(ctx, draw_list, x + 3, row3_y + knob_radius + 11, width - 6, 5, params.gr or 0)
 end
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + lim_height, MixerModuleBorder(), 3, 0, 1)
 r.ImGui_SetCursorScreenPos(ctx, x, y)
 return lim_height
end

local Trim = {
 fx_cache = {}
}

function Trim.FindFX(track, track_guid)
 local idx = FindOrValidateCachedFX(Trim.fx_cache, track, track_guid, "tk_trim", "tk trim")
 return idx
end

function Trim.InsertFX(track, track_guid)
 local existing = Trim.FindFX(track, track_guid)
 if existing >= 0 then return existing end
 local instrument_idx = r.TrackFX_GetInstrument(track)
 local insert_pos
 if instrument_idx >= 0 then
  insert_pos = -(instrument_idx + 1001)
 else
  insert_pos = -1000
 end
 local fx_index = r.TrackFX_AddByName(track, "JS:TK_Trim", false, insert_pos)
 if fx_index >= 0 then
    r.TrackFX_Show(track, fx_index, 2)
    r.TrackFX_Show(track, fx_index, 0)
  r.TrackFX_SetEnabled(track, fx_index, true)
  Trim.fx_cache[track_guid] = {fx_index = fx_index, fx_count = r.TrackFX_GetCount(track), last_validation = r.time_precise()}
 end
 return fx_index
end

function Trim.GetValue(track, fx_index)
 if fx_index < 0 then return 0 end
 local retval, minval, maxval = r.TrackFX_GetParamEx(track, fx_index, 0)
 return retval
end

function Trim.SetValue(track, fx_index, db_value)
 if fx_index < 0 then return end
 db_value = math.max(-24, math.min(24, db_value))
 r.TrackFX_SetParam(track, fx_index, 0, db_value)
end

function Trim.DrawKnob(ctx, draw_list, x, y, radius, value_db, track, fx_index, track_guid)
 local knob_color = settings.simple_mixer_trim_knob_color or 0xCCCCCCFF
 local track_color = settings.simple_mixer_trim_knob_track_color or 0x555555FF
 local text_color = settings.simple_mixer_trim_text_color or 0xAAAAAAFF
 local norm = (value_db + 24) / 48
 DrawStyledKnob(ctx, draw_list, x, y, radius, norm, knob_color, true, settings.simple_mixer_knob_style, track_color)
 -- 0.5 dB a wheel step, 0.1 dB with Shift
 local new_norm, is_hovered, is_active = MixerKnobInput(ctx, "##trim_knob_" .. tostring(track), x - radius, y - radius, radius * 2, radius * 2, norm, 0.5, 1 / 96)
 if new_norm then
  Trim.SetValue(track, fx_index, new_norm * 48 - 24)
 end
 if r.ImGui_IsItemClicked(ctx, 1) then
  Trim.SetValue(track, fx_index, 0)
 end
 if (is_hovered or is_active) and not MixerModuleLarge() then
  r.ImGui_SetTooltip(ctx, string.format("Trim: %.1f dB", value_db))
 end
 return is_hovered, is_active
end

function Trim.DrawModule(ctx, draw_list, x, y, width, track_guid, track)
 if not settings.simple_mixer_show_trim or not track then return 0 end
 local fx_index = Trim.FindFX(track, track_guid)
 if fx_index < 0 and settings.simple_mixer_trim_auto_insert ~= false and not track_guid:match("^MASTER") then
  fx_index = Trim.InsertFX(track, track_guid)
 end
 local has_trim = fx_index >= 0
 local is_enabled = has_trim and r.TrackFX_GetEnabled(track, fx_index) or false
 local bg_color = settings.simple_mixer_trim_bg_color or 0x2A2A1AFF
 local header_color = settings.simple_mixer_trim_header_color or 0x5A5A3AFF
 local text_color = settings.simple_mixer_trim_text_color or 0xAAAAAAFF
 local active_color = settings.simple_mixer_trim_active_color or 0x88AA00FF
 local trim_height, header_height, knob_radius = 38, 12, 8
 local large = MixerModuleLarge()
 if large then trim_height, knob_radius = MixerModuleHeight("trim"), MIXER_BIG_KNOB end
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + trim_height, bg_color, 3)
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + header_height, header_color, 3, r.ImGui_DrawFlags_RoundCornersTop())
 MixerModuleTitle(ctx, draw_list, x, y, width, header_height, "TRIM")
 if has_trim then
  r.ImGui_SetCursorScreenPos(ctx, x + 12, y)
  if r.ImGui_InvisibleButton(ctx, "##trim_header_" .. track_guid, width - 24, header_height) then
   local hwnd = r.TrackFX_GetFloatingWindow(track, fx_index)
   r.TrackFX_Show(track, fx_index, hwnd and 2 or 3)
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   r.ImGui_OpenPopup(ctx, "##trim_reset_menu_" .. track_guid)
  end
  if r.ImGui_BeginPopup(ctx, "##trim_reset_menu_" .. track_guid) then
   if r.ImGui_MenuItem(ctx, "Reset Trim") then
    Trim.SetValue(track, fx_index, 0)
   end
   r.ImGui_EndPopup(ctx)
  end
  local btn_size, btn_x, btn_y = 7, x + width - 9, y + 2
  local btn_color = is_enabled and active_color or (MixerModern() and MixerModernColors().dim or 0x666600FF)
  MixerModuleBtn(ctx, draw_list, btn_x, btn_y, btn_size, "power", btn_color)
  r.ImGui_SetCursorScreenPos(ctx, btn_x, btn_y)
  if r.ImGui_InvisibleButton(ctx, "##trim_bypass_" .. track_guid, btn_size, btn_size) then
   r.TrackFX_SetEnabled(track, fx_index, not is_enabled)
  end
  local remove_btn_x = x + 2
  local remove_btn_y = y + 2
  MixerModuleBtn(ctx, draw_list, remove_btn_x, remove_btn_y, btn_size, "remove", MixerTone(0x333333FF))
  r.ImGui_SetCursorScreenPos(ctx, remove_btn_x, remove_btn_y)
  if r.ImGui_InvisibleButton(ctx, "##trim_remove_" .. track_guid, btn_size, btn_size) then
   r.TrackFX_Delete(track, fx_index)
   Trim.fx_cache[track_guid] = nil
  end
 end
 if not has_trim then
  local add_text = "+ Add"
  local add_w = r.ImGui_CalcTextSize(ctx, add_text)
  r.ImGui_DrawList_AddText(draw_list, x + (width - add_w) / 2, y + header_height + 8, text_color, add_text)
  r.ImGui_SetCursorScreenPos(ctx, x, y + header_height)
  if r.ImGui_InvisibleButton(ctx, "##add_trim_" .. track_guid, width, trim_height - header_height) then
   Trim.InsertFX(track, track_guid)
  end
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + trim_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return trim_height
 end
 local trim_db = Trim.GetValue(track, fx_index)
 local knob_y = y + header_height + knob_radius + 4
 local knob_x = x + width / 2
 if large then
  -- the knob on the left, the value large on the right with "dB" below it
  knob_x, knob_y = x + width * 0.3, y + header_height + 3 + knob_radius
  local hov, act = Trim.DrawKnob(ctx, draw_list, knob_x, knob_y, knob_radius, trim_db, track, fx_index, track_guid)
  MixerKnobHoverRing(draw_list, knob_x, knob_y, knob_radius, hov or act)
  local vx = (knob_x + knob_radius + 4 + x + width - 4) / 2
  local val = math.abs(trim_db) < 0.05 and "0.0" or string.format("%+.1f", trim_db)
  local hot_col = MixerModern() and MixerModernColors().text or 0xFFFFFFFF
  local k = 1 / r.ImGui_GetFontSize(ctx)
  -- smaller in a narrow strip, so the value stays clear of the knob
  local area = x + width - 4 - (knob_x + knob_radius + 4)
  local vw = r.ImGui_CalcTextSize(ctx, val) * k
  local size = math.max(7, math.min(11, area / math.max(1, vw)))
  r.ImGui_DrawList_AddTextEx(draw_list, nil, size, vx - vw * size / 2, knob_y - 3 - size * 0.55, (hov or act) and hot_col or text_color, val)
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7.5, vx - r.ImGui_CalcTextSize(ctx, "dB") * 7.5 * k / 2, knob_y + 3, (text_color & 0xFFFFFF00) | 0x90, "dB")
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + trim_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return trim_height
 end
 Trim.DrawKnob(ctx, draw_list, knob_x, knob_y, knob_radius, trim_db, track, fx_index, track_guid)
 local db_text = string.format("%.1f", trim_db)
 local db_w = r.ImGui_CalcTextSize(ctx, db_text)
 r.ImGui_DrawList_AddTextEx(draw_list, nil, 8, x + width - db_w - 3, y + header_height + 4, text_color, db_text)
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + trim_height, MixerModuleBorder(), 3, 0, 1)
 r.ImGui_SetCursorScreenPos(ctx, x, y)
 return trim_height
end

local EQ = {
 fx_cache = {},
 curve_cache = setmetatable({}, { __mode = "v" })
}

function EQ.FindFX(track, track_guid)
 return FindChannelStripFX(track, track_guid)
end

function EQ.InsertFX(track, track_guid)
 local fx_index = InsertChannelStripFX(track, track_guid)
 return fx_index
end

function EQ.Reset(track, fx_index)
 if fx_index < 0 then return end
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 0, 80)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 1, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 2, 200)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 3, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 4, 1)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 5, 800)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 6, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 7, 1)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 8, 3000)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 9, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 10, 1)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 11, 8000)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 12, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 13, 1)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 14, 12000)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 15, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 16, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 17, 0)
 r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + 18, 0.7)
end

-- Defaults per EQ parameter (offset from STRIP_OFFSET.EQ), as in EQ.Reset
EQ.KNOB_DEFAULT = { [0] = 80, [2] = 200, [3] = 0, [4] = 1, [5] = 800, [6] = 0, [7] = 1,
 [8] = 3000, [9] = 0, [10] = 1, [11] = 8000, [12] = 0, [13] = 1, [14] = 12000 }

function EQ.DrawKnob(ctx, draw_list, x, y, radius, value, min_val, max_val, is_bipolar, knob_color, id_suffix, track, fx_index, param_idx)
 local norm_val = (value - min_val) / (max_val - min_val)
 local track_color = settings.simple_mixer_eq_knob_track_color or 0x555555FF
 DrawStyledKnob(ctx, draw_list, x, y, radius, norm_val, knob_color, is_bipolar, settings.simple_mixer_knob_style, track_color)
 local def = EQ.KNOB_DEFAULT[param_idx - STRIP_OFFSET.EQ]
 local def_norm = def and (def - min_val) / (max_val - min_val) or nil
 -- gain: 0.5 dB a wheel step (0.1 dB with Shift)
 local wheel_step = is_bipolar and 0.5 / (max_val - min_val) or nil
 local new_norm, is_hovered, is_active = MixerKnobInput(ctx, "##eq_" .. id_suffix .. "_" .. tostring(track), x - radius, y - radius, radius * 2, radius * 2, math.max(0, math.min(1, norm_val)), def_norm, wheel_step)
 if new_norm and fx_index >= 0 then
  r.TrackFX_SetParamNormalized(track, fx_index, param_idx, new_norm)
  InvalidateFXParamCache(track, fx_index, param_idx)
 end
 local is_rclicked = r.ImGui_IsItemClicked(ctx, 1)
 return is_hovered, is_active, is_rclicked
end

function EQ.DrawBandRow(ctx, draw_list, x, y, width, row_height, track, fx_index, freq_param, gain_param, q_param, label, bg_color, freq_min, freq_max, show_divider, type_param)
 local freq_val = GetTrackFXParamCached(track, fx_index, freq_param)
 local gain_val = GetTrackFXParamCached(track, fx_index, gain_param)
 local q_val = GetTrackFXParamCached(track, fx_index, q_param)
 local is_bell = true
 local has_type_toggle = type_param ~= nil
 if has_type_toggle then
  is_bell = GetTrackFXParamCached(track, fx_index, type_param) > 0.5
 end
 local knob_radius = 7
 local label_height = 12
 local knob_color = settings.simple_mixer_eq_knob_color or 0xCCCCCCFF
 local text_color = settings.simple_mixer_eq_text_color or 0xAAAAAAFF
 r.ImGui_DrawList_AddRectFilled(draw_list, x + 2, y + 1, x + width - 2, y + row_height - 1, bg_color, 2)
 if settings.simple_mixer_eq_show_labels ~= false then
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, x + 3, y + 2, text_color, label)
 end
 local knob_y = y + label_height + knob_radius + 4
 local freq_hov, freq_act, gain_hov, gain_act, q_hov, q_act
 if has_type_toggle then
  local btn_width = 16
  local btn_height = 10
  local led_size = 3
  local led_x = x + width - btn_width - led_size - 7
  local led_y = y + 2 + btn_height / 2
  local btn_x = x + width - btn_width - 3
  local btn_y = y + 2
  local btn_bg_color = is_bell and 0xAAAAAAFF or 0xFFFFFFFF
  local btn_text_color = 0x000000FF
  if MixerModern() then
   local m = MixerModernColors()
   btn_bg_color = is_bell and m.raised or m.base
   btn_text_color = is_bell and m.ink or m.dim
   r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_size - 0.5, is_bell and (settings.simple_mixer_modern_meter_low_color or 0x3FBF6FFF) or m.raised, 12)
   r.ImGui_DrawList_AddRectFilled(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, btn_bg_color, 2)
  else
  if is_bell then
   r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_size, 0x00FF00FF, 12)
   r.ImGui_DrawList_AddCircle(draw_list, led_x, led_y, led_size, 0x00AA0088, 12, 1)
  else
   r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_size, 0x444444FF, 12)
  end
  r.ImGui_DrawList_AddRectFilled(draw_list, btn_x + 1, btn_y + 1, btn_x + btn_width + 1, btn_y + btn_height + 1, 0x00000044, 2)
  r.ImGui_DrawList_AddRectFilled(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, btn_bg_color, 2)
  r.ImGui_DrawList_AddRect(draw_list, btn_x, btn_y, btn_x + btn_width, btn_y + btn_height, 0x00000088, 2, 0, 1)
  end
  local display_text = "Bell"
  local font_size = 7
  local text_w = r.ImGui_CalcTextSize(ctx, display_text)
  local scaled_text_w = text_w * (font_size / r.ImGui_GetFontSize(ctx))
  local text_x = btn_x + (btn_width - scaled_text_w) / 2
  local text_y = btn_y + (btn_height - font_size) / 2
  r.ImGui_DrawList_AddTextEx(draw_list, nil, font_size, text_x, text_y, btn_text_color, display_text)
  r.ImGui_SetCursorScreenPos(ctx, led_x - led_size, btn_y)
  local total_btn_width = btn_width + led_size + 2
  if r.ImGui_InvisibleButton(ctx, "##bell_" .. label, total_btn_width, btn_height) then
   r.TrackFX_SetParam(track, fx_index, type_param, is_bell and 0 or 1)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, is_bell and "Bell\nClick: switch to shelf" or "Shelf\nClick: switch to bell")
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   local shelf_q = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.EQ + 18)
   if shelf_q < 0.3 then shelf_q = 0.7 end
   mixer_state.shelf_q_popup = { track = track, fx_index = fx_index, shelf_q = shelf_q, needs_open = true }
  end
  local q_min = 0.3
  local q_max = 3
  if is_bell then
   local col_width = width / 3
   local freq_x = x + col_width * 0.5
   local gain_x = x + col_width * 1.5
   local q_x = x + col_width * 2.5
   freq_hov, freq_act = EQ.DrawKnob(ctx, draw_list, freq_x, knob_y, knob_radius, freq_val, freq_min, freq_max, false, knob_color, label .. "_freq", track, fx_index, freq_param)
   gain_hov, gain_act = EQ.DrawKnob(ctx, draw_list, gain_x, knob_y, knob_radius, gain_val, -12, 12, true, knob_color, label .. "_gain", track, fx_index, gain_param)
   q_hov, q_act = EQ.DrawKnob(ctx, draw_list, q_x, knob_y, knob_radius, q_val, q_min, q_max, false, knob_color, label .. "_q", track, fx_index, q_param)
  else
   local col_width = width / 2
   local freq_x = x + col_width * 0.5
   local gain_x = x + col_width * 1.5
   freq_hov, freq_act = EQ.DrawKnob(ctx, draw_list, freq_x, knob_y, knob_radius, freq_val, freq_min, freq_max, false, knob_color, label .. "_freq", track, fx_index, freq_param)
   gain_hov, gain_act = EQ.DrawKnob(ctx, draw_list, gain_x, knob_y, knob_radius, gain_val, -12, 12, true, knob_color, label .. "_gain", track, fx_index, gain_param)
  end
 else
  local q_min = 0.3
  local q_max = 3
  local col_width = width / 3
  local freq_x = x + col_width * 0.5
  local gain_x = x + col_width * 1.5
  local q_x = x + col_width * 2.5
  freq_hov, freq_act = EQ.DrawKnob(ctx, draw_list, freq_x, knob_y, knob_radius, freq_val, freq_min, freq_max, false, knob_color, label .. "_freq", track, fx_index, freq_param)
  gain_hov, gain_act = EQ.DrawKnob(ctx, draw_list, gain_x, knob_y, knob_radius, gain_val, -12, 12, true, knob_color, label .. "_gain", track, fx_index, gain_param)
  q_hov, q_act = EQ.DrawKnob(ctx, draw_list, q_x, knob_y, knob_radius, q_val, q_min, q_max, false, knob_color, label .. "_q", track, fx_index, q_param)
 end
 if show_divider then
  r.ImGui_DrawList_AddLine(draw_list, x + 4, y + row_height - 1, x + width - 4, y + row_height - 1, MixerTone(0x333333FF), 1)
 end
 if freq_hov or freq_act then
  r.ImGui_SetTooltip(ctx, string.format("%s Freq: %.0f Hz", label, freq_val))
 elseif gain_hov or gain_act then
  r.ImGui_SetTooltip(ctx, string.format("%s Gain: %.1f dB", label, gain_val))
 elseif q_hov or q_act then
  r.ImGui_SetTooltip(ctx, string.format("%s Q: %.2f", label, q_val))
 end
end

function EQ.DrawFilterRow(ctx, draw_list, x, y, width, row_height, track, fx_index)
 local hpf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 0)
 local hpf_on = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 1)
 local lpf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 14)
 local lpf_on = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 15)
 local knob_radius = 8
 local knob_color = settings.simple_mixer_eq_knob_color or 0xCCCCCCFF
 local text_color = settings.simple_mixer_eq_text_color or 0xAAAAAAFF
 local off_color = 0x555555FF
 local col_width = width / 2
 local hpf_knob_x = x + col_width * 0.5
 local lpf_knob_x = x + col_width * 1.5
 local knob_y = y + 14 + knob_radius
 local hpf_btn_color = hpf_on > 0.5 and knob_color or off_color
 local lpf_btn_color = lpf_on > 0.5 and knob_color or off_color
 local hpf_text_color = hpf_on > 0.5 and text_color or off_color
 local lpf_text_color = lpf_on > 0.5 and text_color or off_color
 if settings.simple_mixer_eq_show_labels ~= false then
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, hpf_knob_x - 7, y + 2, hpf_text_color, "HPF")
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, lpf_knob_x - 7, y + 2, lpf_text_color, "LPF")
 end
 local hpf_hov, hpf_act, hpf_rclick = EQ.DrawKnob(ctx, draw_list, hpf_knob_x, knob_y, knob_radius, hpf_freq, 20, 500, false, hpf_btn_color, "hpf", track, fx_index, STRIP_OFFSET.EQ + 0)
 local lpf_hov, lpf_act, lpf_rclick = EQ.DrawKnob(ctx, draw_list, lpf_knob_x, knob_y, knob_radius, lpf_freq, 4000, 20000, false, lpf_btn_color, "lpf", track, fx_index, STRIP_OFFSET.EQ + 14)
 if hpf_rclick then
  r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.EQ + 1, hpf_on > 0.5 and 0 or 1)
  InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.EQ + 1)
 end
 if lpf_rclick then
  r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.EQ + 15, lpf_on > 0.5 and 0 or 1)
  InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.EQ + 15)
 end
 if hpf_hov or hpf_act then
  r.ImGui_SetTooltip(ctx, string.format("HPF: %.0f Hz%s", hpf_freq, hpf_on > 0.5 and "" or " (OFF)"))
 elseif lpf_hov or lpf_act then
  r.ImGui_SetTooltip(ctx, string.format("LPF: %.0f Hz%s", lpf_freq, lpf_on > 0.5 and "" or " (OFF)"))
 end
end

-- ── Large EQ (Settings > Channel strip > Module size: Large) ──────────────
-- Per band: the name in the band colour, Bell/Shelf as a button, a small Q
-- knob, and big Freq and Gain knobs with their value below. Freq and Q turn
-- on a log scale, so the low end of a band gets as much travel as the top.
EQ.BAND_COLOR_DEFAULT = { hf = 0x6A8CF0FF, hmf = 0x5CC870FF, lmf = 0xE89A3AFF, lf = 0xE0605AFF }
-- keep in step with MixerModuleHeight
EQ.LARGE_ROW, EQ.LARGE_FILTER, EQ.LARGE_KNOB = 50, 52, 11

function MixerModuleLarge()
 return settings.simple_mixer_module_size ~= "compact"
end

function EQ.BandColor(key)
 if settings.simple_mixer_eq_band_colors == false then return nil end
 return settings["simple_mixer_eq_" .. key .. "_color"] or EQ.BAND_COLOR_DEFAULT[key]
end

function EQ.KnobNorm(v, lo, hi, is_log)
 v = math.max(lo, math.min(hi, v or lo))
 if is_log then return (math.log(v) - math.log(lo)) / (math.log(hi) - math.log(lo)) end
 return (v - lo) / (hi - lo)
end

function EQ.KnobValue(n, lo, hi, is_log)
 if is_log then return math.exp(math.log(lo) + n * (math.log(hi) - math.log(lo))) end
 return lo + n * (hi - lo)
end

function EQ.FreqText(v)
 if v >= 9950 then return string.format("%.0fk", v / 1000) end
 if v >= 1000 then return string.format("%.1fk", v / 1000) end
 return string.format("%.0f", v)
end

function EQ.GainText(v)
 if math.abs(v) < 0.05 then return "0.0" end
 return string.format("%+.1f", v)
end

-- text at a small size; align "c" (centre on x), "r" (end at x) or left
function EQ.Text(ctx, dl, x, y, size, col, text, align)
 local w = r.ImGui_CalcTextSize(ctx, text) * (size / r.ImGui_GetFontSize(ctx))
 if align == "c" then x = x - w / 2 elseif align == "r" then x = x - w end
 r.ImGui_DrawList_AddTextEx(dl, nil, size, x, y, col, text)
 return w
end

-- the value under a knob: bright while you point at it, quiet at rest when
-- it does nothing (gain 0, filter off)
function EQ.ValueColor(text_color, hot, quiet)
 if hot then return MixerModern() and MixerModernColors().text or 0xFFFFFFFF end
 if quiet then return (text_color & 0xFFFFFF00) | 0x70 end
 return text_color
end

-- A big knob for EQ parameter STRIP_OFFSET.EQ + off, with its value below.
-- The click area includes the value. Returns the value, hovered, active and
-- right-clicked.
function EQ.DrawBigKnob(ctx, dl, cx, cy, rad, track, fx_index, off, lo, hi, is_log, bipolar, col, id, text_color, fmt, quiet)
 local p = STRIP_OFFSET.EQ + off
 local v = GetTrackFXParamCached(track, fx_index, p) or lo
 local n = EQ.KnobNorm(v, lo, hi, is_log)
 DrawStyledKnob(ctx, dl, cx, cy, rad, n, col, bipolar, settings.simple_mixer_knob_style, settings.simple_mixer_eq_knob_track_color or 0x555555FF)
 local def = EQ.KNOB_DEFAULT[off]
 local new_n, hov, act = MixerKnobInput(ctx, id, cx - rad, cy - rad, rad * 2, rad * 2 + 11, n,
  def and EQ.KnobNorm(def, lo, hi, is_log) or nil, bipolar and 0.5 / (hi - lo) or nil)
 local rclick = r.ImGui_IsItemClicked(ctx, 1)
 if new_n and fx_index >= 0 then
  v = EQ.KnobValue(new_n, lo, hi, is_log)
  r.TrackFX_SetParam(track, fx_index, p, v)
  InvalidateFXParamCache(track, fx_index, p)
 end
 MixerKnobHoverRing(dl, cx, cy, rad, hov or act)
 if quiet == nil then quiet = bipolar and math.abs(v) < 0.05 end
 EQ.Text(ctx, dl, cx, cy + rad + 2, 9, EQ.ValueColor(text_color, hov or act, quiet), fmt(v), "c")
 return v, hov, act, rclick
end

-- The small Q knob at the right end of a band's top line, with "Q 1.0"
-- before it when there is room (from min_x)
function EQ.DrawSmallQ(ctx, dl, min_x, right_x, y, track, fx_index, off, label, col, text_color)
 local p = STRIP_OFFSET.EQ + off
 local lo, hi = 0.3, 3
 local v = GetTrackFXParamCached(track, fx_index, p) or 1
 local n = EQ.KnobNorm(v, lo, hi, true)
 local rad = 5
 local cx, cy = right_x - rad - 1, y + 6.5
 -- the image and vintage styles do not draw at this size
 local style = settings.simple_mixer_knob_style or 0
 if style == 2 or style == 5 then style = 4 end
 DrawStyledKnob(ctx, dl, cx, cy, rad, n, col, false, style, settings.simple_mixer_eq_knob_track_color or 0x555555FF)
 local txt = string.format("Q %.1f", v)
 local tw = r.ImGui_CalcTextSize(ctx, txt) * (8 / r.ImGui_GetFontSize(ctx))
 local tx = cx - rad - 3 - tw
 local show = tx >= min_x
 local hx = show and tx or (cx - rad - 2)
 local new_n, hov, act = MixerKnobInput(ctx, "##eqq_" .. label .. "_" .. tostring(track), hx, y, right_x - hx, 13, n, EQ.KnobNorm(1, lo, hi, true))
 if new_n and fx_index >= 0 then
  v = EQ.KnobValue(new_n, lo, hi, true)
  r.TrackFX_SetParam(track, fx_index, p, v)
  InvalidateFXParamCache(track, fx_index, p)
  txt = string.format("Q %.1f", v)
 end
 MixerKnobHoverRing(dl, cx, cy, rad, hov or act)
 if show then
  r.ImGui_DrawList_AddTextEx(dl, nil, 8, tx, y + 2.5, EQ.ValueColor(text_color, hov or act), txt)
 elseif hov or act then
  r.ImGui_SetTooltip(ctx, string.format("%s Q: %.2f", label, v))
 end
end

-- One band, large: off_f is the offset of its Freq (Gain and Q follow)
function EQ.DrawBandRowLarge(ctx, dl, x, y, w, h, track, fx_index, off_f, lo, hi, label, key, bg, type_off, divider)
 local text_color = settings.simple_mixer_eq_text_color or 0xAAAAAAFF
 local band_col = EQ.BandColor(key)
 local knob_col = band_col or settings.simple_mixer_eq_knob_color or 0xCCCCCCFF
 if bg and (bg & 0xFF) > 0 then
  r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 1, x + w - 2, y + h - 1, bg, 2)
 end
 if band_col then
  r.ImGui_DrawList_AddRectFilled(dl, x + 2, y + 3, x + 4, y + h - 3, band_col, 1)
 end
 local lx = x + 7
 local left_end = lx
 if settings.simple_mixer_eq_show_labels ~= false then
  left_end = lx + EQ.Text(ctx, dl, lx, y + 2, 9, band_col or text_color, label)
 end
 local is_bell = true
 if type_off then
  is_bell = (GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + type_off) or 0) > 0.5
  local m = MixerModern() and MixerModernColors()
  -- narrower in a narrow strip, so it stays clear of the Q knob
  local bw, bh = w < 70 and 22 or 25, 11
  local bx, by = left_end + 4, y + 2
  r.ImGui_DrawList_AddRectFilled(dl, bx, by, bx + bw, by + bh, m and m.raised or MixerTone(0x3A3A3AFF), 3)
  EQ.Text(ctx, dl, bx + bw / 2, by + 1.5, 8, m and m.ink or 0xDDDDDDFF, is_bell and "Bell" or "Shelf", "c")
  r.ImGui_SetCursorScreenPos(ctx, bx, by)
  if r.ImGui_InvisibleButton(ctx, "##eqtype_" .. label .. "_" .. tostring(track), bw, bh) then
   r.TrackFX_SetParam(track, fx_index, STRIP_OFFSET.EQ + type_off, is_bell and 0 or 1)
   InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.EQ + type_off)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, is_bell and "Bell\nClick: switch to shelf" or "Shelf\nClick: switch to bell\nRight-click: shelf Q (LF and HF)")
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   local shelf_q = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.EQ + 18)
   if shelf_q < 0.3 then shelf_q = 0.7 end
   mixer_state.shelf_q_popup = { track = track, fx_index = fx_index, shelf_q = shelf_q, needs_open = true }
  end
  left_end = bx + bw
 end
 if is_bell then
  EQ.DrawSmallQ(ctx, dl, left_end + 4, x + w - 3, y + 1, track, fx_index, off_f + 2, label, knob_col, text_color)
 end
 local rad = EQ.LARGE_KNOB
 local cy = y + 15 + rad
 EQ.DrawBigKnob(ctx, dl, x + w * 0.28, cy, rad, track, fx_index, off_f, lo, hi, true, false, knob_col,
  "##eqf_" .. label .. "_" .. tostring(track), text_color, EQ.FreqText)
 EQ.DrawBigKnob(ctx, dl, x + w * 0.72, cy, rad, track, fx_index, off_f + 1, -12, 12, false, true, knob_col,
  "##eqg_" .. label .. "_" .. tostring(track), text_color, EQ.GainText)
 if divider then
  r.ImGui_DrawList_AddLine(dl, x + 4, y + h - 0.5, x + w - 4, y + h - 0.5, MixerModuleBorder(), 1)
 end
end

-- HPF and LPF, large: a pill to switch each on and off, a big knob below
EQ.FILTERS = {
 { "HPF", 0, 1, 20, 500, 0.28 },
 { "LPF", 14, 15, 4000, 20000, 0.72 },
}

function EQ.DrawFilterRowLarge(ctx, dl, x, y, w, h, track, fx_index)
 local text_color = settings.simple_mixer_eq_text_color or 0xAAAAAAFF
 local knob_col = settings.simple_mixer_eq_knob_color or 0xCCCCCCFF
 local m = MixerModern() and MixerModernColors()
 local off_col = m and m.dim or 0x555555FF
 local pill_on = m and m.accent or (settings.simple_mixer_eq_active_color or 0x00AA88FF)
 local rad = EQ.LARGE_KNOB
 for _, f in ipairs(EQ.FILTERS) do
  local name, off_f, off_on, lo, hi = f[1], f[2], f[3], f[4], f[5]
  local on = (GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + off_on) or 0) > 0.5
  local cx = x + w * f[6]
  local pw, ph = math.min(30, w * 0.4), 11
  local px, py = cx - pw / 2, y + 3
  r.ImGui_DrawList_AddRectFilled(dl, px, py, px + pw, py + ph, on and pill_on or (m and m.raised or MixerTone(0x3A3A3AFF)), ph / 2)
  EQ.Text(ctx, dl, cx, py + 1.5, 8, on and (m and m.on_accent or 0xFFFFFFFF) or off_col, name, "c")
  r.ImGui_SetCursorScreenPos(ctx, px, py)
  local toggle = r.ImGui_InvisibleButton(ctx, "##eqpill_" .. name .. "_" .. tostring(track), pw, ph)
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, name .. (on and " on\nClick: switch off" or " off\nClick: switch on"))
  end
  local _, _, _, rclick = EQ.DrawBigKnob(ctx, dl, cx, py + ph + 4 + rad, rad, track, fx_index, off_f, lo, hi, true, false,
   on and knob_col or off_col, "##eqfilt_" .. name .. "_" .. tostring(track), text_color, EQ.FreqText, not on)
  if (toggle or rclick) and fx_index >= 0 then
   r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.EQ + off_on, on and 0 or 1)
   InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.EQ + off_on)
  end
 end
end

local function EQ_BellDB(freq, f0, gain, q)
 if f0 <= 0 or gain == 0 then return 0 end
 local d = freq / f0 - f0 / freq
 return gain / (1 + q * q * d * d)
end

local function EQ_ShelfDB(freq, f0, gain, is_low)
 if f0 <= 0 or gain == 0 then return 0 end
 local ratio = is_low and (freq / f0) or (f0 / freq)
 local r2 = ratio * ratio
 return gain / (1 + r2 * r2)
end

local function EQ_FilterDB(freq, f0, is_hpf)
 if f0 <= 0 then return 0 end
 local ratio = is_hpf and (f0 / freq) or (freq / f0)
 local r2 = ratio * ratio
 return 10 * math.log(1 / (1 + r2 * r2)) / math.log(10)
end

function EQ.DrawCurve(ctx, draw_list, x, y, width, height, track, fx_index)
 local bg = settings.simple_mixer_eq_curve_bg_color or 0x0D1A1AFF
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg)
 local cy = y + height * 0.5
 local max_db = 14
 local px_per_db = height * 0.5 / max_db
 r.ImGui_DrawList_AddLine(draw_list, x, cy, x + width, cy, settings.simple_mixer_eq_curve_zero_color or 0x555555FF, 1)
 local log_min = math.log(20)
 local log_max = math.log(20000)
 if width >= 80 then
  local grid_col = settings.simple_mixer_eq_curve_grid_color or 0x33333388
  for _, db_mark in ipairs({-12, -6, 6, 12}) do
   local gy = cy - db_mark * px_per_db
   r.ImGui_DrawList_AddLine(draw_list, x, gy, x + width, gy, grid_col, 1)
  end
  for _, fm in ipairs({100, 1000, 10000}) do
   local fx = x + (math.log(fm) - log_min) / (log_max - log_min) * width
   r.ImGui_DrawList_AddLine(draw_list, fx, y, fx, y + height, grid_col, 1)
  end
 end
 local hpf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 0)
 local hpf_on   = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 1)
 local lf_freq  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 2)
 local lf_gain  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 3)
 local lf_q     = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 4)
 local lf_bell  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 16) > 0.5
 local lmf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 5)
 local lmf_gain = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 6)
 local lmf_q    = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 7)
 local hmf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 8)
 local hmf_gain = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 9)
 local hmf_q    = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 10)
 local hf_freq  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 11)
 local hf_gain  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 12)
 local hf_q     = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 13)
 local hf_bell  = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 17) > 0.5
 local lpf_freq = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 14)
 local lpf_on   = GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ + 15)
 local function calc_db(freq)
  local db = 0
  if hpf_on > 0.5 then db = db + EQ_FilterDB(freq, hpf_freq, true) end
  db = db + (lf_bell and EQ_BellDB(freq, lf_freq, lf_gain, lf_q) or EQ_ShelfDB(freq, lf_freq, lf_gain, true))
  db = db + EQ_BellDB(freq, lmf_freq, lmf_gain, lmf_q)
  db = db + EQ_BellDB(freq, hmf_freq, hmf_gain, hmf_q)
  db = db + (hf_bell and EQ_BellDB(freq, hf_freq, hf_gain, hf_q) or EQ_ShelfDB(freq, hf_freq, hf_gain, false))
  if lpf_on > 0.5 then db = db + EQ_FilterDB(freq, lpf_freq, false) end
  return math.max(-max_db, math.min(max_db, db))
 end
 local n = math.max(30, math.min(60, math.floor(width * 0.75)))
 local curve_col = settings.simple_mixer_eq_curve_color or 0x66DDEEC0
 local hash = string.format("%g_%g_%g_%g_%g_%d_%g_%g_%g_%g_%g_%g_%g_%g_%g_%d_%g_%g_%d",
  hpf_freq, hpf_on, lf_freq, lf_gain, lf_q, lf_bell and 1 or 0,
  lmf_freq, lmf_gain, lmf_q, hmf_freq, hmf_gain, hmf_q,
  hf_freq, hf_gain, hf_q, hf_bell and 1 or 0,
  lpf_freq, lpf_on, n)
 local cache_key = r.GetTrackGUID(track) or tostring(track)
 local cached_curve = EQ.curve_cache[cache_key]
 local rel_pts
 if cached_curve and cached_curve.hash == hash then
  rel_pts = cached_curve.rel
 else
  rel_pts = {}
  for i = 0, n do
   local t = i / n
   local freq = math.exp(log_min + t * (log_max - log_min))
   local db = calc_db(freq)
   rel_pts[#rel_pts+1] = t
   rel_pts[#rel_pts+1] = db
  end
  EQ.curve_cache[cache_key] = {hash = hash, rel = rel_pts}
 end
 local prev_px, prev_py = nil, nil
 if r.ImGui_DrawList_PathLineTo and r.ImGui_DrawList_PathStroke then
  for i = 1, #rel_pts - 1, 2 do
   local t = rel_pts[i]
   local db = rel_pts[i+1]
   local px = x + t * width
   local py = cy - db * px_per_db
   r.ImGui_DrawList_PathLineTo(draw_list, px, py)
  end
  r.ImGui_DrawList_PathStroke(draw_list, curve_col, 0, 1.5)
 else
  for i = 1, #rel_pts - 1, 2 do
   local t = rel_pts[i]
   local db = rel_pts[i+1]
   local px = x + t * width
   local py = cy - db * px_per_db
   if prev_px then
    r.ImGui_DrawList_AddLine(draw_list, prev_px, prev_py, px, py, curve_col, 1.5)
   end
   prev_px, prev_py = px, py
  end
 end
 local show_dots = (settings.simple_mixer_eq_curve_show_dots ~= false)
 if show_dots then
 if not EQ._bands_buf then
  EQ._bands_buf = {
   { label = "HPF", dot_col = 0xFF6644FF, freq_idx = STRIP_OFFSET.EQ + 0,  freq_min = 20,   freq_max = 500,   gain_idx = nil },
   { label = "LF",  dot_col = EQ.BandColor("lf") or 0xFFFFFFCC, freq_idx = STRIP_OFFSET.EQ + 2,  freq_min = 40,   freq_max = 600,   gain_idx = STRIP_OFFSET.EQ + 3 },
   { label = "LMF", dot_col = EQ.BandColor("lmf") or 0xFFFFFFCC, freq_idx = STRIP_OFFSET.EQ + 5,  freq_min = 200,  freq_max = 2000,  gain_idx = STRIP_OFFSET.EQ + 6 },
   { label = "HMF", dot_col = EQ.BandColor("hmf") or 0xFFFFFFCC, freq_idx = STRIP_OFFSET.EQ + 8,  freq_min = 1000, freq_max = 8000,  gain_idx = STRIP_OFFSET.EQ + 9 },
   { label = "HF",  dot_col = EQ.BandColor("hf") or 0xFFFFFFCC, freq_idx = STRIP_OFFSET.EQ + 11, freq_min = 2000, freq_max = 16000, gain_idx = STRIP_OFFSET.EQ + 12 },
   { label = "LPF", dot_col = 0x44AAFFFF, freq_idx = STRIP_OFFSET.EQ + 14, freq_min = 4000, freq_max = 20000, gain_idx = nil },
  }
 end
 local bands = EQ._bands_buf
 bands[1].freq = hpf_freq; bands[1].gain = nil;      bands[1].active = hpf_on > 0.5
 bands[2].freq = lf_freq;  bands[2].gain = lf_gain;  bands[2].active = true
 bands[3].freq = lmf_freq; bands[3].gain = lmf_gain; bands[3].active = true
 bands[4].freq = hmf_freq; bands[4].gain = hmf_gain; bands[4].active = true
 bands[5].freq = hf_freq;  bands[5].gain = hf_gain;  bands[5].active = true
 bands[6].freq = lpf_freq; bands[6].gain = nil;      bands[6].active = lpf_on > 0.5
 local dot_r = 3
 for _, band in ipairs(bands) do
  if band.active and band.freq >= 20 and band.freq <= 20000 then
   local t = (math.log(band.freq) - log_min) / (log_max - log_min)
   local bx = x + t * width
   local by = cy - calc_db(band.freq) * px_per_db
   r.ImGui_DrawList_AddCircleFilled(draw_list, bx, by, dot_r, band.dot_col, 12)
   r.ImGui_DrawList_AddCircle(draw_list, bx, by, dot_r + 1, curve_col, 12, 1)
   local hit = dot_r + 4
   r.ImGui_SetCursorScreenPos(ctx, bx - hit, by - hit)
   r.ImGui_InvisibleButton(ctx, "##eqdot_" .. band.label, hit * 2, hit * 2)
     if r.ImGui_IsItemActive(ctx) then
        local dx, dy = r.ImGui_GetMouseDragDelta(ctx, 0, 0.0)
        local shift = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
        local freq_scale = shift and 0.25 or 1.0
        local gain_scale = shift and 0.02 or 0.08
        local disp_freq = band.freq
        local disp_gain = band.gain
        local changed = false
        if math.abs(dx) > 0 then
         local band_log_min = math.log(band.freq_min)
         local band_log_max = math.log(band.freq_max)
         local band_t = (math.log(math.max(band.freq_min, math.min(band.freq_max, band.freq))) - band_log_min) / (band_log_max - band_log_min)
         local new_t = math.max(0, math.min(1, band_t + (dx / math.max(1, width)) * freq_scale))
         local new_freq = math.exp(band_log_min + new_t * (band_log_max - band_log_min))
         local freq_norm = (new_freq - band.freq_min) / (band.freq_max - band.freq_min)
         r.TrackFX_SetParamNormalized(track, fx_index, band.freq_idx, math.max(0, math.min(1, freq_norm)))
         disp_freq = new_freq
         changed = true
        end
        if band.gain_idx and math.abs(dy) > 0 then
            local new_gain = math.max(-12, math.min(12, (band.gain or 0) - dy * gain_scale))
            local gain_norm = (new_gain + 12) / 24
            r.TrackFX_SetParamNormalized(track, fx_index, band.gain_idx, math.max(0, math.min(1, gain_norm)))
            disp_gain = new_gain
            changed = true
        end
        if changed then
         r.ImGui_ResetMouseDragDelta(ctx, 0)
        end
        if disp_gain then
         r.ImGui_SetTooltip(ctx, string.format("%s:  %.0f Hz  /  %.1f dB", band.label, disp_freq, disp_gain))
        else
         r.ImGui_SetTooltip(ctx, string.format("%s:  %.0f Hz", band.label, disp_freq))
        end
     elseif r.ImGui_IsItemHovered(ctx) then
        if band.gain then
         r.ImGui_SetTooltip(ctx, string.format("%s:  %.0f Hz  /  %.1f dB", band.label, band.freq, band.gain))
        else
         r.ImGui_SetTooltip(ctx, string.format("%s:  %.0f Hz", band.label, band.freq))
        end
     end
  end
 end
 end
end

function EQ.DrawModule(ctx, draw_list, x, y, width, height, track_guid, track)
 if not settings.simple_mixer_show_eq or not track then return 0 end
 local fx_index = EQ.FindFX(track, track_guid)
 if fx_index < 0 and settings.simple_mixer_eq_auto_insert ~= false and not track_guid:match("^MASTER") then
  fx_index = EQ.InsertFX(track, track_guid)
 end
 local has_eq = fx_index >= 0
 local bg_color = settings.simple_mixer_eq_bg_color or 0x1A2A2AFF
 local header_color = settings.simple_mixer_eq_header_color or 0x3A5A5AFF
 local text_color = settings.simple_mixer_eq_text_color or 0xAAAAAAFF
 local header_height, row_height, filter_row_height = 14, 32, 34
 local large = MixerModuleLarge()
 if large then row_height, filter_row_height = EQ.LARGE_ROW, EQ.LARGE_FILTER end
 local curve_height = 45
 settings.simple_mixer_eq_curve_view_tracks = settings.simple_mixer_eq_curve_view_tracks or {}
 local show_curve = settings.simple_mixer_eq_curve_view_tracks[track_guid] == true
 local eq_height = header_height + 4 + (show_curve and curve_height + 4 or 0) + (row_height * 4) + filter_row_height + 4
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + eq_height, bg_color, 3)
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + header_height, header_color, 3, r.ImGui_DrawFlags_RoundCornersTop())
 MixerModuleTitle(ctx, draw_list, x, y, width, header_height, "EQ")
 if has_eq then
  r.ImGui_SetCursorScreenPos(ctx, x + 12, y)
  if r.ImGui_InvisibleButton(ctx, "##eq_header_" .. track_guid, width - 34, header_height) then
   local hwnd = r.TrackFX_GetFloatingWindow(track, fx_index)
   r.TrackFX_Show(track, fx_index, hwnd and 2 or 3)
  end
  if r.ImGui_IsItemClicked(ctx, 1) then
   r.ImGui_OpenPopup(ctx, "##eq_reset_menu_" .. track_guid)
  end
  if r.ImGui_BeginPopup(ctx, "##eq_reset_menu_" .. track_guid) then
   if r.ImGui_MenuItem(ctx, "Reset EQ") then
    EQ.Reset(track, fx_index)
   end
   r.ImGui_EndPopup(ctx)
  end
  local btn_size = 8
  local plugin_enabled = GetTrackFXEnabledCached(track, fx_index)
  local is_enabled = plugin_enabled and GetTrackFXParamCached(track, fx_index, STRIP_OFFSET.EQ_BYPASS) == 1
  local btn_color = is_enabled and (settings.simple_mixer_eq_active_color or 0x00AA88FF) or (settings.simple_mixer_eq_bypass_color or 0x666600FF)
  MixerModuleBtn(ctx, draw_list, x + width - 10, y + 2, 8, "power", btn_color)
  r.ImGui_SetCursorScreenPos(ctx, x + width - 10, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##eq_bypass_" .. track_guid, btn_size, btn_size) then
   r.TrackFX_SetParamNormalized(track, fx_index, STRIP_OFFSET.EQ_BYPASS, is_enabled and 0 or 1)
   InvalidateFXParamCache(track, fx_index, STRIP_OFFSET.EQ_BYPASS)
  end
  local curve_btn_col = show_curve and 0x4488FFFF or 0x444444FF
  MixerModuleBtn(ctx, draw_list, x + width - 21, y + 2, 8, "curve", curve_btn_col, show_curve)
  if not MixerModern() then
  local tilde_w = r.ImGui_CalcTextSize(ctx, "~")
  r.ImGui_DrawList_AddTextEx(draw_list, nil, 7, x + width - 21 + (8 - tilde_w * (7 / r.ImGui_GetFontSize(ctx))) * 0.5, y + 1, 0xFFFFFFFF, "~")
  end
  r.ImGui_SetCursorScreenPos(ctx, x + width - 21, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##eq_curve_toggle_" .. track_guid, btn_size, btn_size) then
    settings.simple_mixer_eq_curve_view_tracks[track_guid] = not show_curve
    SaveMixerSettings()
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, show_curve and "Hide EQ curve" or "Show EQ curve")
  end
  MixerModuleBtn(ctx, draw_list, x + 2, y + 2, 8, "remove", MixerTone(0x333333FF))
  r.ImGui_SetCursorScreenPos(ctx, x + 2, y + 2)
  if r.ImGui_InvisibleButton(ctx, "##eq_remove_" .. track_guid, btn_size, btn_size) then
   r.TrackFX_Delete(track, fx_index)
   EQ.fx_cache[track_guid] = nil
  end
 end
 if not has_eq then
  local add_w = r.ImGui_CalcTextSize(ctx, "+ Add EQ")
  r.ImGui_DrawList_AddText(draw_list, x + (width - add_w) / 2, y + eq_height / 2 - 6, text_color, "+ Add EQ")
  r.ImGui_SetCursorScreenPos(ctx, x, y + header_height)
  if r.ImGui_InvisibleButton(ctx, "##add_eq_" .. track_guid, width, eq_height - header_height) then
   EQ.InsertFX(track, track_guid)
  end
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + eq_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return eq_height
 end
 local hf_bg = settings.simple_mixer_eq_hf_bg or 0x6666FF18
 local hmf_bg = settings.simple_mixer_eq_hmf_bg or 0x66FF6618
 local lmf_bg = settings.simple_mixer_eq_lmf_bg or 0xFFAA4418
 local lf_bg = settings.simple_mixer_eq_lf_bg or 0xFF666618
 local content_y = y + header_height + 4
 if show_curve then
  EQ.DrawCurve(ctx, draw_list, x + 2, content_y, width - 4, curve_height, track, fx_index)
  r.ImGui_DrawList_AddRect(draw_list, x + 2, content_y, x + width - 2, content_y + curve_height, MixerTone(0x333333FF), 2, 0, 1)
  content_y = content_y + curve_height + 4
 end
 local row_start = content_y
 if large then
  EQ.DrawBandRowLarge(ctx, draw_list, x, row_start, width, row_height, track, fx_index, 11, 2000, 16000, "HF", "hf", hf_bg, 17, true)
  EQ.DrawBandRowLarge(ctx, draw_list, x, row_start + row_height, width, row_height, track, fx_index, 8, 1000, 8000, "HMF", "hmf", hmf_bg, nil, true)
  EQ.DrawBandRowLarge(ctx, draw_list, x, row_start + row_height * 2, width, row_height, track, fx_index, 5, 200, 2000, "LMF", "lmf", lmf_bg, nil, true)
  EQ.DrawBandRowLarge(ctx, draw_list, x, row_start + row_height * 3, width, row_height, track, fx_index, 2, 40, 600, "LF", "lf", lf_bg, 16, false)
  local filter_y = row_start + row_height * 4
  r.ImGui_DrawList_AddLine(draw_list, x + 4, filter_y, x + width - 4, filter_y, MixerModuleBorder(), 1)
  EQ.DrawFilterRowLarge(ctx, draw_list, x, filter_y + 2, width, filter_row_height, track, fx_index)
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + eq_height, MixerModuleBorder(), 3, 0, 1)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  return eq_height
 end
 EQ.DrawBandRow(ctx, draw_list, x, row_start, width, row_height, track, fx_index, STRIP_OFFSET.EQ + 11, STRIP_OFFSET.EQ + 12, STRIP_OFFSET.EQ + 13, "HF", hf_bg, 2000, 16000, true, STRIP_OFFSET.EQ + 17)
 EQ.DrawBandRow(ctx, draw_list, x, row_start + row_height, width, row_height, track, fx_index, STRIP_OFFSET.EQ + 8, STRIP_OFFSET.EQ + 9, STRIP_OFFSET.EQ + 10, "HMF", hmf_bg, 1000, 8000, true, nil)
 EQ.DrawBandRow(ctx, draw_list, x, row_start + row_height * 2, width, row_height, track, fx_index, STRIP_OFFSET.EQ + 5, STRIP_OFFSET.EQ + 6, STRIP_OFFSET.EQ + 7, "LMF", lmf_bg, 200, 2000, true, nil)
 EQ.DrawBandRow(ctx, draw_list, x, row_start + row_height * 3, width, row_height, track, fx_index, STRIP_OFFSET.EQ + 2, STRIP_OFFSET.EQ + 3, STRIP_OFFSET.EQ + 4, "LF", lf_bg, 40, 600, false, STRIP_OFFSET.EQ + 16)
 local filter_y = row_start + row_height * 4
 r.ImGui_DrawList_AddLine(draw_list, x + 4, filter_y, x + width - 4, filter_y, MixerTone(0x444444FF), 1)
 EQ.DrawFilterRow(ctx, draw_list, x, filter_y + 2, width, filter_row_height, track, fx_index)
 r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + eq_height, MixerModuleBorder(), 3, 0, 1)
 r.ImGui_SetCursorScreenPos(ctx, x, y)
 return eq_height
end

function EQ.DrawShelfQPopup(ctx)
 if not mixer_state.shelf_q_popup then return end
 local popup_id = "##shelf_q_popup"
 if mixer_state.shelf_q_popup.needs_open then
  r.ImGui_OpenPopup(ctx, popup_id)
  mixer_state.shelf_q_popup.needs_open = false
 end
 if r.ImGui_BeginPopup(ctx, popup_id) then
  r.ImGui_Text(ctx, "Shelf Q:")
  r.ImGui_SetNextItemWidth(ctx, 100)
  local changed, new_val = r.ImGui_SliderDouble(ctx, "##shelf_q_slider", mixer_state.shelf_q_popup.shelf_q, 0.3, 2.0, "%.2f")
  if changed then
   mixer_state.shelf_q_popup.shelf_q = new_val
   r.TrackFX_SetParam(mixer_state.shelf_q_popup.track, mixer_state.shelf_q_popup.fx_index, STRIP_OFFSET.EQ + 18, new_val)
  end
  if r.ImGui_Button(ctx, "Reset##shelf_q") then
   r.TrackFX_SetParam(mixer_state.shelf_q_popup.track, mixer_state.shelf_q_popup.fx_index, STRIP_OFFSET.EQ + 18, 0.7)
   mixer_state.shelf_q_popup.shelf_q = 0.7
  end
  r.ImGui_EndPopup(ctx)
 else
  mixer_state.shelf_q_popup = nil
 end
end

local InputSelector = {
 GetTypeAndChannel = function(track)
  local rec_input = r.GetMediaTrackInfo_Value(track, "I_RECINPUT")
  rec_input = math.floor(rec_input)
  if rec_input < 0 then return "none", 0, rec_input, 0 end
  if rec_input >= 4096 then
   local midi_channel = rec_input & 31
   local midi_device = (rec_input >> 5) & 127
   return "midi", midi_channel, rec_input, midi_device
  end
  local is_stereo = (rec_input & 1024) ~= 0
  local channel = rec_input & 1023
  if is_stereo then
   return "stereo", channel, rec_input, 0
  else
   return "mono", channel, rec_input, 0
  end
 end,
 SetInput = function(track, input_type, channel, midi_device)
  local rec_input = -1
  if input_type == "mono" then
   rec_input = channel
  elseif input_type == "stereo" then
   rec_input = 1024 + channel
  elseif input_type == "midi" then
   rec_input = 4096 + ((midi_device or 63) << 5) + channel
  end
  r.SetMediaTrackInfo_Value(track, "I_RECINPUT", rec_input)
 end,
 GetAudioInputs = function()
  local inputs = {}
  table.insert(inputs, {channel = 0, name = "Not connected 1"})
  table.insert(inputs, {channel = 1, name = "Not connected 2"})
  local retval, num_str = r.GetAudioDeviceInfo("NINPUTS", "")
  local num_hw = retval and tonumber(num_str) or 0
  for i = 0, num_hw - 1 do
   local ret, name = r.GetAudioDeviceInfo("INPUT" .. i, "")
   local input_name = (ret and name and name ~= "") and name or ("Input " .. (i + 1))
   table.insert(inputs, {channel = i + 2, name = input_name})
  end
  return inputs
 end,
 Draw = function(self, ctx, track)
  if not track then return end
  local current_type, current_channel, _, current_midi_device = self.GetTypeAndChannel(track)
  local audio_inputs = self.GetAudioInputs()
  r.ImGui_Indent(ctx, 5)
  local type_names, type_values = {"No Input", "Mono", "Stereo", "MIDI"}, {"none", "mono", "stereo", "midi"}
  local current_type_idx = 0
  for i, v in ipairs(type_values) do if v == current_type then current_type_idx = i - 1 break end end
  r.ImGui_Text(ctx, "Type")
  r.ImGui_SameLine(ctx, 40)
  r.ImGui_SetNextItemWidth(ctx, -1)
  local type_changed, new_type_idx = r.ImGui_Combo(ctx, "##InputType", current_type_idx, table.concat(type_names, "\0") .. "\0")
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Input type: " .. (type_names[current_type_idx + 1] or "")) end
  if type_changed then 
   local new_type = type_values[new_type_idx + 1]
   if new_type == "mono" or new_type == "stereo" then
    self.SetInput(track, new_type, audio_inputs[1] and audio_inputs[1].channel or 0, 0)
   else
    self.SetInput(track, new_type, 0, 63) 
   end
  end
  if current_type == "mono" then
   r.ImGui_Text(ctx, "Ch")
   r.ImGui_SameLine(ctx, 40)
   r.ImGui_SetNextItemWidth(ctx, -1)
   local channel_names, channel_values = {}, {}
   for _, inp in ipairs(audio_inputs) do 
    table.insert(channel_names, inp.name)
    table.insert(channel_values, inp.channel)
   end
   if #channel_names == 0 then channel_names = {"No inputs"} channel_values = {0} end
   local current_idx = 0
   for i, ch in ipairs(channel_values) do if ch == current_channel then current_idx = i - 1 break end end
   local channel_changed, new_idx = r.ImGui_Combo(ctx, "##MonoChannel", current_idx, table.concat(channel_names, "\0") .. "\0")
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Input: " .. (channel_names[current_idx + 1] or "")) end
   if channel_changed then self.SetInput(track, "mono", channel_values[new_idx + 1], 0) end
  elseif current_type == "stereo" then
   r.ImGui_Text(ctx, "Ch")
   r.ImGui_SameLine(ctx, 40)
   r.ImGui_SetNextItemWidth(ctx, -1)
   local stereo_pairs, stereo_values = {}, {}
   for i = 1, #audio_inputs, 2 do
    if audio_inputs[i + 1] then
     table.insert(stereo_pairs, audio_inputs[i].name .. " / " .. audio_inputs[i + 1].name)
     table.insert(stereo_values, audio_inputs[i].channel)
    end
   end
   if #stereo_pairs == 0 then stereo_pairs = {"No pairs"} stereo_values = {0} end
   local current_idx = 0
   for i, ch in ipairs(stereo_values) do if ch == current_channel then current_idx = i - 1 break end end
   local pair_changed, new_idx = r.ImGui_Combo(ctx, "##StereoPair", current_idx, table.concat(stereo_pairs, "\0") .. "\0")
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Input: " .. (stereo_pairs[current_idx + 1] or "")) end
   if pair_changed then self.SetInput(track, "stereo", stereo_values[new_idx + 1], 0) end
  elseif current_type == "midi" then
   r.ImGui_Text(ctx, "Dev")
   r.ImGui_SameLine(ctx, 40)
   r.ImGui_SetNextItemWidth(ctx, -1)
   local midi_devices, device_ids = {"All"}, {63}
   local num_midi = r.GetNumMIDIInputs()
   for i = 0, num_midi - 1 do
    local retval, name = r.GetMIDIInputName(i, "")
    if retval then 
     table.insert(midi_devices, (name and name ~= "") and name or ("MIDI Device " .. (i + 1)))
     table.insert(device_ids, i)
    end
   end
   local current_device_idx = 0
   for i, dev_id in ipairs(device_ids) do 
    if dev_id == current_midi_device then 
     current_device_idx = i - 1 
     break 
    end 
   end
   local device_changed, new_device_idx = r.ImGui_Combo(ctx, "##MIDIDevice", current_device_idx, table.concat(midi_devices, "\0") .. "\0")
   if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "MIDI device: " .. (midi_devices[current_device_idx + 1] or "")) end
   if device_changed then self.SetInput(track, "midi", current_channel, device_ids[new_device_idx + 1] or 63) end
   r.ImGui_Text(ctx, "Ch")
   r.ImGui_SameLine(ctx, 40)
   r.ImGui_SetNextItemWidth(ctx, -1)
   local midi_channels = {"All"}
   for i = 1, 16 do table.insert(midi_channels, tostring(i)) end
   local current_midi_ch = current_channel > 16 and 0 or current_channel
   local ch_changed, new_ch = r.ImGui_Combo(ctx, "##MIDIChannel", current_midi_ch, table.concat(midi_channels, "\0") .. "\0")
   if ch_changed then self.SetInput(track, "midi", new_ch, current_midi_device) end
  end
  r.ImGui_Unindent(ctx, 5)
 end
}

local OutputSelector = {
 GetCurrentOutput = function(track)
  local main_send = r.GetMediaTrackInfo_Value(track, "B_MAINSEND")
  local main_send_offs = math.floor(r.GetMediaTrackInfo_Value(track, "C_MAINSEND_OFFS"))
  return main_send == 1, main_send_offs
 end,
 SetOutput = function(track, send_to_master, channel_offset)
  r.SetMediaTrackInfo_Value(track, "B_MAINSEND", send_to_master and 1 or 0)
  r.SetMediaTrackInfo_Value(track, "C_MAINSEND_OFFS", channel_offset or 0)
 end,
 GetHardwareOutputs = function()
  local outputs = {}
  local retval, num_str = r.GetAudioDeviceInfo("NOUTPUTS", "")
  local num_hw = retval and tonumber(num_str) or 0
  for i = 0, math.max(1, num_hw - 1), 2 do
   local ret1, name1 = r.GetAudioDeviceInfo("OUTPUT" .. i, "")
   local ret2, name2 = r.GetAudioDeviceInfo("OUTPUT" .. (i + 1), "")
   local out_name1 = (ret1 and name1 and name1 ~= "") and name1 or ("Output " .. (i + 1))
   local out_name2 = (ret2 and name2 and name2 ~= "") and name2 or ("Output " .. (i + 2))
   table.insert(outputs, {channel = i, name = out_name1 .. " / " .. out_name2})
  end
  if #outputs == 0 then
   table.insert(outputs, {channel = 0, name = "Output 1 / 2"})
  end
  return outputs
 end,
 Draw = function(self, ctx, track)
  if not track then return end
  local sends_to_master, channel_offset = self.GetCurrentOutput(track)
  local hw_outputs = self.GetHardwareOutputs()
  r.ImGui_Indent(ctx, 5)
  local master_changed, new_master = r.ImGui_Checkbox(ctx, "Master/Parent", sends_to_master)
  if master_changed then
   self.SetOutput(track, new_master, channel_offset)
  end
  r.ImGui_Text(ctx, "Out")
  r.ImGui_SameLine(ctx, 40)
  r.ImGui_SetNextItemWidth(ctx, -1)
  local output_names, output_values = {}, {}
  table.insert(output_names, "None")
  table.insert(output_values, -1)
  for _, out in ipairs(hw_outputs) do
   table.insert(output_names, out.name)
   table.insert(output_values, out.channel)
  end
  local num_sends = r.GetTrackNumSends(track, 1)
  local current_hw_idx = 0
  for s = 0, num_sends - 1 do
   local dest_chan = r.GetTrackSendInfo_Value(track, 1, s, "I_DSTCHAN")
   for i, ch in ipairs(output_values) do
    if ch == dest_chan then current_hw_idx = i - 1 break end
   end
  end
  local hw_changed, new_hw_idx = r.ImGui_Combo(ctx, "##HWOutput", current_hw_idx, table.concat(output_names, "\0") .. "\0")
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Hardware output: " .. (output_names[current_hw_idx + 1] or "")) end
  if hw_changed then
   for s = r.GetTrackNumSends(track, 1) - 1, 0, -1 do
    r.RemoveTrackSend(track, 1, s)
   end
   local new_channel = output_values[new_hw_idx + 1]
   if new_channel and new_channel >= 0 then
    local send_idx = r.CreateTrackSend(track, nil)
    r.SetTrackSendInfo_Value(track, 1, 0, "I_DSTCHAN", new_channel)
   end
  end
  r.ImGui_Unindent(ctx, 5)
 end
}

local RecordModeSelector = {
 modes = {
  {name = "Input (audio or MIDI)", value = 0},
  {name = "Disable (input monitoring only)", value = 2},
 },
 midi_modes = {
  {name = "MIDI overdub", value = 7},
  {name = "MIDI replace", value = 8},
  {name = "MIDI touch-replace", value = 9},
  {name = "MIDI latch-replace", value = 16},
 },
 output_types = {
  {name = "Multichannel out", value = 1, multichannel = true},
  {name = "Stereo out", value = 1},
  {name = "Stereo out w/latency comp", value = 3},
  {name = "Mono out", value = 5},
  {name = "Mono out w/latency comp", value = 6},
  {name = "MIDI output", value = 4},
 },
 output_flags = {
  {name = "Post-Fader (default)", value = 0},
  {name = "Pre-FX", value = 1},
  {name = "Post-FX/Pre-Fader", value = 2},
 },
 GetRecordMode = function(track) return math.floor(r.GetMediaTrackInfo_Value(track, "I_RECMODE")) end,
 SetRecordMode = function(track, mode) r.SetMediaTrackInfo_Value(track, "I_RECMODE", mode) end,
 GetRecModeFlags = function(track) return math.floor(r.GetMediaTrackInfo_Value(track, "I_RECMODE_FLAGS")) end,
 SetRecModeFlags = function(track, flags) r.SetMediaTrackInfo_Value(track, "I_RECMODE_FLAGS", flags) end,
 IsOutputMode = function(mode) return mode == 1 or mode == 3 or mode == 4 or mode == 5 or mode == 6 end,
 GetModeName = function(self, mode, track)
  for _, m in ipairs(self.modes) do if m.value == mode then return m.name end end
  for _, m in ipairs(self.midi_modes) do if m.value == mode then return m.name end end
  for _, m in ipairs(self.output_types) do
   if m.value == mode then 
    if track then
     local flags = self.GetRecModeFlags(track)
     local flag_mode = flags % 4
     for _, f in ipairs(self.output_flags) do
      if f.value == flag_mode then return m.name .. " (" .. f.name:gsub(" %(default%)", "") .. ")" end
     end
    end
    return m.name
   end
  end
  return "Mode " .. mode
 end,
 Draw = function(self, ctx, track)
  if not track then return end
  local current_mode = self.GetRecordMode(track)
  local current_name = self:GetModeName(current_mode, track)
  r.ImGui_Indent(ctx, 5)
  r.ImGui_Text(ctx, "Mode")
  r.ImGui_SameLine(ctx, 40)
  r.ImGui_SetNextItemWidth(ctx, -1)
  local rec_open = r.ImGui_BeginCombo(ctx, "##RecMode", current_name)
  if not rec_open and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Record mode: " .. current_name) end
  if rec_open then
   for _, m in ipairs(self.modes) do
    local is_selected = (current_mode == m.value)
    if r.ImGui_Selectable(ctx, m.name, is_selected) then self.SetRecordMode(track, m.value) end
   end
   if r.ImGui_BeginMenu(ctx, "MIDI overdub/replace") then
    for _, m in ipairs(self.midi_modes) do
     local is_selected = (current_mode == m.value)
     if r.ImGui_MenuItem(ctx, m.name, nil, is_selected) then self.SetRecordMode(track, m.value) end
    end
    r.ImGui_EndMenu(ctx)
   end
   if r.ImGui_BeginMenu(ctx, "Record: output") then
    local current_flags = self.GetRecModeFlags(track)
    local current_flag_mode = current_flags % 4
    for _, m in ipairs(self.output_types) do
     local is_selected = (current_mode == m.value)
     if r.ImGui_MenuItem(ctx, m.name, nil, is_selected) then self.SetRecordMode(track, m.value) end
    end
    if self.IsOutputMode(current_mode) then
     r.ImGui_Separator(ctx)
     r.ImGui_Text(ctx, "Output mode:")
     for _, f in ipairs(self.output_flags) do
      local is_selected = (current_flag_mode == f.value)
      if r.ImGui_MenuItem(ctx, f.name, nil, is_selected) then
       local new_flags = (current_flags - current_flag_mode) + f.value
       self.SetRecModeFlags(track, new_flags)
      end
     end
    end
    r.ImGui_EndMenu(ctx)
   end
   r.ImGui_EndCombo(ctx)
  end
  r.ImGui_Unindent(ctx, 5)
 end
}

local function GetPostFaderPeakDB(track)
 if not track then return -60, -60, -60 end
 local peak_l = r.Track_GetPeakInfo(track, 0)
 local peak_r = r.Track_GetPeakInfo(track, 1)
 local peak_combined = math.max(peak_l, peak_r)
 local db_l = peak_l > 0.0000001 and 20 * math.log(peak_l, 10) or -60
 local db_r = peak_r > 0.0000001 and 20 * math.log(peak_r, 10) or -60
 local db_combined = peak_combined > 0.0000001 and 20 * math.log(peak_combined, 10) or -60
 db_l = math.max(-60, math.min(6, db_l))
 db_r = math.max(-60, math.min(6, db_r))
 db_combined = math.max(-60, math.min(6, db_combined))
 return db_l, db_r, db_combined
end

local function EnsureVUJSFX(track)
 local track_guid = r.GetTrackGUID(track)
 if not vu_gmem_attached then
  r.gmem_attach("TK_VU_Meters")
  vu_gmem_attached = true
 end
 local idx, entry = FindOrValidateCachedFX(vu_jsfx_cache, track, track_guid, "tk_vu_meter", "tk vu meter")
 if idx >= 0 then
  if not entry.slot_id then
   local slot_id = vu_track_slots[track_guid]
   if not slot_id then
    vu_track_slot_counter = vu_track_slot_counter + 1
    slot_id = vu_track_slot_counter
    vu_track_slots[track_guid] = slot_id
    r.TrackFX_SetParam(track, idx, 0, slot_id)
   end
   r.TrackFX_SetParam(track, idx, 1, settings.simple_mixer_vu_pre_calibration or -18)
   entry.slot_id = slot_id
  end
  return idx, entry.slot_id
 end
 local fx_index = r.TrackFX_AddByName(track, "JS:TK_VU_Meter", false, -1)
 if fx_index >= 0 then
  vu_track_slot_counter = vu_track_slot_counter + 1
  local slot_id = vu_track_slot_counter
  vu_track_slots[track_guid] = slot_id
  r.TrackFX_SetParam(track, fx_index, 0, slot_id)
  r.TrackFX_SetParam(track, fx_index, 1, settings.simple_mixer_vu_pre_calibration or -18)
  r.TrackFX_SetEnabled(track, fx_index, true)
  r.TrackFX_Show(track, fx_index, 0)
  vu_jsfx_cache[track_guid] = {fx_index = fx_index, slot_id = slot_id, fx_count = r.TrackFX_GetCount(track), last_validation = r.time_precise()}
  return fx_index, slot_id
 end
 return -1, 0
end

local function GetPreFaderPeakDB(track, slot_id)
 if not track or slot_id <= 0 then return -60, -60, -60 end
 local db_l = r.gmem_read(slot_id * 3)
 local db_r = r.gmem_read(slot_id * 3 + 1)
 local db_combined = r.gmem_read(slot_id * 3 + 2)
 if db_l == 0 and db_r == 0 and db_combined == 0 then return -60, -60, -60 end
 return db_l, db_r, db_combined
end

local function GetPeakDB(track, track_guid)
 local use_pre_fader = settings.simple_mixer_vu_pre_fader
 if use_pre_fader then
  local data = simple_mixer_vu_data[track_guid]
  local slot_id = data and data.slot_id or 0
  if slot_id <= 0 then
   local fx_index
   fx_index, slot_id = EnsureVUJSFX(track)
   if data then 
    data.fx_index = fx_index
    data.slot_id = slot_id
   end
  end
  if slot_id > 0 then return GetPreFaderPeakDB(track, slot_id) end
 end
 return GetPostFaderPeakDB(track)
end

-- What a fresh install has, before this project's settings are loaded
-- (changed dots and "Reset page" in the Settings window compare with it)
MIXER_SETTINGS_DEFAULTS = {}
for k, v in pairs(settings) do
 local t = type(v)
 if t ~= "table" and t ~= "function" then MIXER_SETTINGS_DEFAULTS[k] = v end
end
LoadMixerSettings()
LoadPinnedParams()
settings.simple_mixer_window_open = true
settings.simple_mixer_settings_popup_open = false
do
 local saved_guid = settings.simple_mixer_cue_mode_guid or ""
 if saved_guid ~= "" then
  local cue_t = r.BR_GetMediaTrackByGUID(0, saved_guid)
  if cue_t then
   local _, cue_name = r.GetTrackName(cue_t)
   if cue_name:sub(1, 4) == "CUE:" then
    mixer_state.cue_mode_guid = saved_guid
   end
  end
 end
end

local function UpdateVUData(track_guid, track)
 if not track then return nil end
 local data = simple_mixer_vu_data[track_guid] or {
  peak_l = -60, peak_r = -60, peak_combined = -60,
  smoothed_input = -20, smoothed_vu = -20, peak_hold = -20,
  peak_hold_time = 0, display_value = 0, last_time = r.time_precise(),
  fx_index = -1, slot_id = 0
 }
 local current_time = r.time_precise()
 local delta_time = current_time - (data.last_time or current_time)
 if delta_time > 0.1 then delta_time = 0.1 end
 data.last_time = current_time
 simple_mixer_vu_data[track_guid] = data
 data.peak_l, data.peak_r, data.peak_combined = GetPeakDB(track, track_guid)
 local input_attack_time = 0.15
 local input_release_time = 0.1
 if data.peak_combined > data.smoothed_input then
  local input_coef = 1 - math.exp(-delta_time / input_attack_time)
  data.smoothed_input = data.smoothed_input + (data.peak_combined - data.smoothed_input) * input_coef
 else
  local input_coef = 1 - math.exp(-delta_time / input_release_time)
  data.smoothed_input = data.smoothed_input + (data.peak_combined - data.smoothed_input) * input_coef
 end
 local use_pre_fader = settings.simple_mixer_vu_pre_fader
 local vu_cal = settings.simple_mixer_vu_pre_calibration or -18
 local vu_reference = use_pre_fader and (-vu_cal) or 0
 data.raw_db = data.peak_combined
 data.is_pre_fader = use_pre_fader
 local hold_duration = 2.0
 if use_pre_fader then
  local target_vu = data.peak_combined
  target_vu = math.max(-20, math.min(3, target_vu))
  data.smoothed_vu = target_vu
  if data.smoothed_vu > data.peak_hold then
   data.peak_hold = data.smoothed_vu
   data.peak_hold_time = hold_duration
  else
   data.peak_hold_time = data.peak_hold_time - delta_time
   if data.peak_hold_time <= 0 then data.peak_hold = data.smoothed_vu end
  end
  data.smoothed_peak_vu = data.peak_hold
 else
  local direct_vu = data.peak_combined + vu_reference
  direct_vu = math.max(-20, math.min(3, direct_vu))
  local visual_vu = data.visual_vu or direct_vu
  local lerp_speed = 25
  if direct_vu > visual_vu then
   visual_vu = visual_vu + (direct_vu - visual_vu) * math.min(1, lerp_speed * delta_time)
  else
   visual_vu = visual_vu + (direct_vu - visual_vu) * math.min(1, lerp_speed * 0.7 * delta_time)
  end
  data.visual_vu = visual_vu
  data.smoothed_vu = visual_vu
  if direct_vu > (data.peak_hold or -60) then
   data.peak_hold = direct_vu
   data.peak_hold_time = hold_duration
  else
   data.peak_hold_time = (data.peak_hold_time or 0) - delta_time
   if data.peak_hold_time <= 0 then data.peak_hold = direct_vu end
  end
  data.smoothed_peak_vu = data.peak_hold
 end
 if data.peak_combined > (data.raw_peak_db or -60) then
  data.raw_peak_db = data.peak_combined
  data.raw_peak_hold_time = hold_duration
 else
  data.raw_peak_hold_time = (data.raw_peak_hold_time or 0) - delta_time
  if data.raw_peak_hold_time <= 0 then data.raw_peak_db = data.peak_combined end
 end
 data.display_value = (data.smoothed_vu - (-20)) / 23
 simple_mixer_vu_data[track_guid] = data
 return data
end

local VU_SCALE_ANCHORS = { {-20, 0.0}, {-10, 0.2}, {-5, 0.4}, {-2, 0.6}, {0, 0.8}, {3, 1.0} }
local function VUDbToT(db)
    if db <= VU_SCALE_ANCHORS[1][1] then return 0 end
    if db >= VU_SCALE_ANCHORS[#VU_SCALE_ANCHORS][1] then return 1 end
    for i = 1, #VU_SCALE_ANCHORS - 1 do
        local a, b = VU_SCALE_ANCHORS[i], VU_SCALE_ANCHORS[i + 1]
        if db >= a[1] and db <= b[1] then
            local frac = (db - a[1]) / (b[1] - a[1])
            return a[2] + frac * (b[2] - a[2])
        end
    end
    return 0
end

local function DrawVUMeter(ctx, draw_list, x, y, width, height, track_guid, track)
    if not settings.simple_mixer_show_vu_meter then return 0 end
    
    local data = UpdateVUData(track_guid, track)
    if not data then return 0 end
    
    local vu_style = settings.simple_mixer_vu_style or 0
    local vu_height = 45
    
    local bg_color = 0x000000FF
    local scale_color = 0xAAAAAAFF
    local red_color = 0xFF4444FF
    
    local is_clipping
    if data.is_pre_fader then
        is_clipping = data.smoothed_vu >= 0
    else
        is_clipping = (data.raw_db or -60) >= 0
    end
    
    if vu_style == 2 then
        local padding = 4
        local bar_width = width - padding * 2
        local bar_height = vu_height - padding * 2
        
        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + vu_height, 0x1A1A1AFF, 3)
        
        local num_segments = 20
        local segment_gap = 2
        local segment_width = (bar_width - (num_segments - 1) * segment_gap) / num_segments
        
        local needle_vu = data.smoothed_vu or (data.smoothed_db + 18)
        needle_vu = math.max(-20, math.min(3, needle_vu))
        local level = (needle_vu + 20) / 23
        
        local peak_vu = data.smoothed_peak_vu or (data.smoothed_peak_db + 18)
        peak_vu = math.max(-20, math.min(3, peak_vu))
        local peak_level = (peak_vu + 20) / 23
        local peak_segment = math.floor(peak_level * num_segments)
        
        for i = 0, num_segments - 1 do
            local seg_x = x + padding + i * (segment_width + segment_gap)
            local seg_y = y + padding
            local seg_progress = (i + 1) / num_segments
            
            local seg_color
            if seg_progress <= 0.6 then
                seg_color = 0x00FF00FF
            elseif seg_progress <= 0.85 then
                seg_color = 0xFFFF00FF
            else
                seg_color = 0xFF0000FF
            end
            
            local is_lit = seg_progress <= level
            local is_peak = (i == peak_segment)
            
            if is_lit then
                r.ImGui_DrawList_AddRectFilled(draw_list, seg_x, seg_y, seg_x + segment_width, seg_y + bar_height, seg_color, 1)
                local highlight = (seg_color & 0xFFFFFF00) | 0x40
                r.ImGui_DrawList_AddRectFilled(draw_list, seg_x, seg_y, seg_x + segment_width, seg_y + bar_height * 0.3, highlight, 1)
            elseif is_peak then
                local dim_color = (seg_color & 0xFFFFFF00) | 0xCC
                r.ImGui_DrawList_AddRectFilled(draw_list, seg_x, seg_y, seg_x + segment_width, seg_y + bar_height, dim_color, 1)
            else
                local off_color = (seg_color & 0xFFFFFF00) | 0x20
                r.ImGui_DrawList_AddRectFilled(draw_list, seg_x, seg_y, seg_x + segment_width, seg_y + bar_height, off_color, 1)
            end
        end
        
        local led_radius = 3
        local led_x = x + width - led_radius - 3
        local led_y = y + vu_height - led_radius - 3
        local led_color = is_clipping and 0xFF0000FF or 0x440000FF
        r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_radius, led_color)

        do
            local val_db
            if data.is_pre_fader then
                val_db = data.smoothed_vu or -20
            else
                val_db = data.raw_db or data.peak_combined or -60
            end
            local val_text
            if val_db <= -60 then
                val_text = "-inf"
            else
                val_text = string.format("%+.1f", val_db)
            end
            local badge_font = 9
            local base_tw, base_th = CalcTextSizeCached(val_text)
            local scale = badge_font / r.ImGui_GetFontSize(ctx)
            local tw, th = base_tw * scale, base_th * scale
            local pad_x, pad_y = 4, 1
            local bx1 = x + width * 0.5 - (tw + pad_x * 2) * 0.5
            local by1 = y + vu_height * 0.5 - (th + pad_y * 2) * 0.5
            local bx2 = bx1 + tw + pad_x * 2
            local by2 = by1 + th + pad_y * 2
            r.ImGui_DrawList_AddRectFilled(draw_list, bx1, by1, bx2, by2, 0x000000CC, 2)
            r.ImGui_DrawList_AddRect(draw_list, bx1, by1, bx2, by2, 0x444444FF, 2, 0, 1)
            local val_color = is_clipping and 0xFF6666FF or 0xFFFFFFFF
            r.ImGui_DrawList_AddTextEx(draw_list, nil, badge_font, bx1 + pad_x, by1 + pad_y, val_color, val_text)
        end

        r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + vu_height, 0x333333FF, 3, 0, 1)
        
    elseif vu_style == 3 then
        local padding = 4
        local bar_area_width = width - padding * 2
        local bar_height = (vu_height - padding * 2 - 4) / 2
        
        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + vu_height, 0x0D0D12FF, 4)
        
        local needle_vu = data.smoothed_vu or (data.smoothed_db + 18)
        needle_vu = math.max(-20, math.min(3, needle_vu))
        local level = (needle_vu + 20) / 23
        
        local peak_vu = data.smoothed_peak_vu or (data.smoothed_peak_db + 18)
        peak_vu = math.max(-20, math.min(3, peak_vu))
        local peak_level = (peak_vu + 20) / 23
        
        for ch = 0, 1 do
            local bar_y = y + padding + ch * (bar_height + 2)
            local bar_x = x + padding
            
            r.ImGui_DrawList_AddRectFilled(draw_list, bar_x, bar_y, bar_x + bar_area_width, bar_y + bar_height, 0x1A1A20FF, 2)
            
            local level_width = bar_area_width * level
            if level_width > 0 then
                local green_end = bar_area_width * 0.65
                local yellow_end = bar_area_width * 0.85
                
                if level_width <= green_end then
                    local grad_start = 0x00AA44FF
                    local grad_end = 0x44FF88FF
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x, bar_y, bar_x + level_width, bar_y + bar_height, grad_start, grad_end, grad_end, grad_start)
                elseif level_width <= yellow_end then
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x, bar_y, bar_x + green_end, bar_y + bar_height, 0x00AA44FF, 0x44FF88FF, 0x44FF88FF, 0x00AA44FF)
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x + green_end, bar_y, bar_x + level_width, bar_y + bar_height, 0xCCCC00FF, 0xFFFF44FF, 0xFFFF44FF, 0xCCCC00FF)
                else
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x, bar_y, bar_x + green_end, bar_y + bar_height, 0x00AA44FF, 0x44FF88FF, 0x44FF88FF, 0x00AA44FF)
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x + green_end, bar_y, bar_x + yellow_end, bar_y + bar_height, 0xCCCC00FF, 0xFFFF44FF, 0xFFFF44FF, 0xCCCC00FF)
                    r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bar_x + yellow_end, bar_y, bar_x + level_width, bar_y + bar_height, 0xCC2200FF, 0xFF4444FF, 0xFF4444FF, 0xCC2200FF)
                end
            end
            
            local peak_x = bar_x + bar_area_width * peak_level
            if peak_x > bar_x + 2 then
                local peak_color = peak_level > 0.87 and 0xFF4444FF or 0xFFFFFFFF
                r.ImGui_DrawList_AddLine(draw_list, peak_x, bar_y, peak_x, bar_y + bar_height, peak_color, 2)
            end
        end
        
        local db_text
        if needle_vu < -18 then
            db_text = "-∞"
        else
            db_text = string.format("%.0f", needle_vu - 3)
        end
        local text_w = CalcTextSizeCached(db_text)
        local text_color = is_clipping and 0xFF4444FF or 0x888888FF
        r.ImGui_DrawList_AddTextEx(draw_list, nil, 9, x + width - text_w - 4, y + vu_height - 11, text_color, db_text)
        
        r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + vu_height, 0x2A2A35FF, 4, 0, 1)
        
    elseif vu_style == 1 then
        local light_bg = 0xE8E4DCFF
        local light_scale = 0x444444FF
        local light_red = 0xCC2222FF
        local needle_color = 0x222222FF
        
        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + vu_height, light_bg, 4)
        
        r.ImGui_DrawList_PushClipRect(draw_list, x, y, x + width, y + vu_height, true)
        
        local center_x = x + width / 2
        local max_radius = vu_height * 0.91
        local radius = math.min(width * 0.68, max_radius)
        local pivot_y = y + vu_height + radius * 0.15
        local inner_radius = radius * 0.90
        
        local start_angle = math.pi * 0.68
        local end_angle = math.pi * 0.32
        local angle_range = start_angle - end_angle
        
        local segments = 24
        local zero_t = VUDbToT(0)
        if r.ImGui_DrawList_PathLineTo and r.ImGui_DrawList_PathStroke then
            local boundary = math.ceil(zero_t * segments)
            if boundary < 0 then boundary = 0 end
            if boundary > segments then boundary = segments end
            if boundary > 0 then
                for i = 0, boundary do
                    local t = i / segments
                    local a = start_angle - t * angle_range
                    r.ImGui_DrawList_PathLineTo(draw_list, center_x + math.cos(a) * radius, pivot_y - math.sin(a) * radius)
                end
                r.ImGui_DrawList_PathStroke(draw_list, light_scale, 0, 1.5)
            end
            if boundary < segments then
                for i = boundary, segments do
                    local t = i / segments
                    local a = start_angle - t * angle_range
                    r.ImGui_DrawList_PathLineTo(draw_list, center_x + math.cos(a) * radius, pivot_y - math.sin(a) * radius)
                end
                r.ImGui_DrawList_PathStroke(draw_list, light_red, 0, 1.5)
            end
        else
        for i = 0, segments - 1 do
            local t1 = i / segments
            local t2 = (i + 1) / segments
            local a1 = start_angle - t1 * angle_range
            local a2 = start_angle - t2 * angle_range
            
            local x1 = center_x + math.cos(a1) * radius
            local y1 = pivot_y - math.sin(a1) * radius
            local x2 = center_x + math.cos(a2) * radius
            local y2 = pivot_y - math.sin(a2) * radius
            
            local arc_color = t1 >= zero_t and light_red or light_scale
            r.ImGui_DrawList_AddLine(draw_list, x1, y1, x2, y2, arc_color, 1.5)
        end
        end
        
        local tick_db_values = {-20, -10, -7, -5, -3, -2, -1, 0, 1, 2, 3}
        for _, db in ipairs(tick_db_values) do
            local t = VUDbToT(db)
            local angle = start_angle - t * angle_range
            
            local tick_outer = radius
            local tick_inner = inner_radius
            
            local x_outer = center_x + math.cos(angle) * tick_outer
            local y_outer = pivot_y - math.sin(angle) * tick_outer
            local x_inner = center_x + math.cos(angle) * tick_inner
            local y_inner = pivot_y - math.sin(angle) * tick_inner
            
            local tick_color = db >= 0 and light_red or light_scale
            r.ImGui_DrawList_AddLine(draw_list, x_inner, y_inner, x_outer, y_outer, tick_color, 1)
            
            local label = db > 0 and ("+" .. tostring(db)) or tostring(math.abs(db))
            local vu_font_size = 7
            local base_text_w, base_text_h = CalcTextSizeCached(label)
            local font_scale = vu_font_size / r.ImGui_GetFontSize(ctx)
            local text_w, text_h = base_text_w * font_scale, base_text_h * font_scale
            local label_radius = radius + 5
            local label_x = center_x + math.cos(angle) * label_radius - text_w / 2
            local label_y = pivot_y - math.sin(angle) * label_radius - text_h / 2
            local label_color = db >= 0 and light_red or 0x666666FF
            r.ImGui_DrawList_AddTextEx(draw_list, nil, vu_font_size, label_x, label_y, label_color, label)
        end
        
        local needle_length = radius * 0.88
        local vu_needle_color = 0x2266AAFF
        local peak_needle_color = 0x888888FF
        
        local peak_vu = data.smoothed_peak_vu or (data.smoothed_peak_db + 18)
        peak_vu = math.max(-20, math.min(3, peak_vu))
        local peak_t = VUDbToT(peak_vu)
        local peak_angle = start_angle - peak_t * angle_range
        local peak_tip_x = center_x + math.cos(peak_angle) * needle_length
        local peak_tip_y = pivot_y - math.sin(peak_angle) * needle_length
        r.ImGui_DrawList_AddLine(draw_list, center_x, pivot_y, peak_tip_x, peak_tip_y, peak_needle_color, 1.5)
        
        local needle_vu = data.smoothed_vu or (data.smoothed_db + 18)
        needle_vu = math.max(-20, math.min(3, needle_vu))
        local needle_t = VUDbToT(needle_vu)
        local needle_angle = start_angle - needle_t * angle_range
        local needle_tip_x = center_x + math.cos(needle_angle) * needle_length
        local needle_tip_y = pivot_y - math.sin(needle_angle) * needle_length
        r.ImGui_DrawList_AddLine(draw_list, center_x, pivot_y, needle_tip_x, needle_tip_y, vu_needle_color, 2)
        
        local vu_text = "VU"
        local vu_text_font_size = 10
        local base_vu_text_w = CalcTextSizeCached(vu_text)
        local vu_text_scale = vu_text_font_size / r.ImGui_GetFontSize(ctx)
        local vu_text_w = base_vu_text_w * vu_text_scale
        local vu_text_x = center_x - vu_text_w / 2
        local vu_text_y = y + vu_height * 0.55
        r.ImGui_DrawList_AddTextEx(draw_list, nil, vu_text_font_size, vu_text_x, vu_text_y, 0x888888FF, vu_text)
        
        r.ImGui_DrawList_PopClipRect(draw_list)
        
        local led_radius = 4
        local led_x = x + width - led_radius - 4
        local led_y = y + vu_height - led_radius - 4
        local led_color = is_clipping and 0xDD0000FF or 0xFFCCCCFF
        r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_radius, led_color)
        
        local pivot_radius = 8
        local pivot_center_y = y + vu_height
        local pivot_color = 0xBBB8B0FF
        if r.ImGui_DrawList_PathArcTo and r.ImGui_DrawList_PathFillConvex then
            r.ImGui_DrawList_PathArcTo(draw_list, center_x, pivot_center_y, pivot_radius, math.pi, 2 * math.pi, 10)
            r.ImGui_DrawList_PathFillConvex(draw_list, pivot_color)
        else
            local pivot_segments = 10
            for i = 0, pivot_segments - 1 do
                local a1 = (i / pivot_segments) * math.pi
                local a2 = ((i + 1) / pivot_segments) * math.pi
                local px1 = center_x + math.cos(a1) * pivot_radius
                local py1 = pivot_center_y - math.sin(a1) * pivot_radius
                local px2 = center_x + math.cos(a2) * pivot_radius
                local py2 = pivot_center_y - math.sin(a2) * pivot_radius
                r.ImGui_DrawList_AddTriangleFilled(draw_list, center_x, pivot_center_y, px1, py1, px2, py2, pivot_color)
            end
        end
        
        local border_color = 0xAAAAAFFF
        r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + vu_height, border_color, 4, 0, 1)

    elseif vu_style == 4 then
        local panel_bg = 0x101820FF
        local panel_inner = 0x0A1218FF
        local digit_on = 0x55FF66FF
        local hold_on = 0xFFAA22FF
        local clip_on = 0xFF3333FF
        local label_col = 0x66AA88FF

        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + vu_height, panel_bg, 4)
        r.ImGui_DrawList_AddRectFilled(draw_list, x + 3, y + 3, x + width - 3, y + vu_height - 3, panel_inner, 3)

        local unit_label = data.is_pre_fader and "VU" or "dB"
        local current_db, hold_db
        if data.is_pre_fader then
            current_db = data.smoothed_vu or -20
            hold_db = data.smoothed_peak_vu or current_db
        else
            current_db = data.raw_db or data.peak_combined or -60
            hold_db = data.raw_peak_db or current_db
        end
        if current_db < -99 then current_db = -99 end
        if current_db > 99 then current_db = 99 end
        if hold_db < -99 then hold_db = -99 end
        if hold_db > 99 then hold_db = 99 end

        local function fmt(v)
            if v <= -99 then return "-oo" end
            return string.format("%+.1f", v)
        end

        local cur_text = fmt(current_db)
        local hold_text = fmt(hold_db)

        local font_h = math.max(10, math.floor(vu_height * 0.42))
        local cx_inner = x + 6
        local row1_y = y + 4
        local row2_y = y + vu_height - font_h - 4

        local cur_color = is_clipping and clip_on or digit_on
        r.ImGui_DrawList_AddTextEx(draw_list, nil, font_h, cx_inner, row1_y, cur_color, cur_text)
        local cur_w_base = CalcTextSizeCached(cur_text)
        local cur_w = cur_w_base * (font_h / r.ImGui_GetFontSize(ctx))
        r.ImGui_DrawList_AddTextEx(draw_list, nil, math.max(8, math.floor(font_h * 0.55)), cx_inner + cur_w + 4, row1_y + math.floor(font_h * 0.35), label_col, unit_label)

        local hold_font_h = math.max(8, math.floor(font_h * 0.7))
        r.ImGui_DrawList_AddTextEx(draw_list, nil, math.max(7, math.floor(hold_font_h * 0.7)), cx_inner, row2_y + math.floor(hold_font_h * 0.25), label_col, "PK")
        local pk_w_base = CalcTextSizeCached("PK")
        local pk_w = pk_w_base * (math.max(7, math.floor(hold_font_h * 0.7)) / r.ImGui_GetFontSize(ctx))
        r.ImGui_DrawList_AddTextEx(draw_list, nil, hold_font_h, cx_inner + pk_w + 4, row2_y, hold_on, hold_text)

        local rst_font = 9
        local rst_text = "RST"
        local rst_tw, rst_th = CalcTextSizeCached(rst_text)
        local btn_w = math.max(20, math.floor(rst_tw + 8))
        local btn_h = math.max(12, math.floor(rst_th + 4))
        local btn_x_p = x + width - btn_w - 4
        local btn_y_p = y + vu_height - btn_h - 4
        local saved_pcx, saved_pcy = r.ImGui_GetCursorScreenPos(ctx)
        r.ImGui_SetCursorScreenPos(ctx, btn_x_p, btn_y_p)
        r.ImGui_PushID(ctx, "vu_peak_reset_" .. tostring(track_guid))
        if r.ImGui_InvisibleButton(ctx, "##peak_reset", btn_w, btn_h) then
            data.smoothed_peak_vu = -20
            data.peak_hold = -20
            data.raw_peak_db = data.raw_db or -60
            data.peak_hold_time = 0
            data.raw_peak_hold_time = 0
            data.max_peak = 0
        end
        local pk_hov = r.ImGui_IsItemHovered(ctx)
        if pk_hov then r.ImGui_SetTooltip(ctx, "Peak hold\nClick: reset") end
        local pk_bg = pk_hov and 0x223340FF or 0x152028FF
        r.ImGui_DrawList_AddRectFilled(draw_list, btn_x_p, btn_y_p, btn_x_p + btn_w, btn_y_p + btn_h, pk_bg, 2)
        r.ImGui_DrawList_AddRect(draw_list, btn_x_p, btn_y_p, btn_x_p + btn_w, btn_y_p + btn_h, label_col, 2, 0, 1)
        r.ImGui_DrawList_AddTextEx(draw_list, nil, rst_font, btn_x_p + (btn_w - rst_tw) * 0.5, btn_y_p + (btn_h - rst_th) * 0.5, hold_on, rst_text)
        r.ImGui_PopID(ctx)
        r.ImGui_SetCursorScreenPos(ctx, saved_pcx, saved_pcy)

        r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + vu_height, 0x223040FF, 4, 0, 1)

    elseif vu_style == 0 and MixerModern() then
        MixerModernVU(ctx, draw_list, x, y, width, vu_height, data, is_clipping)
    else
        local needle_color = 0xFFFFFFFF
        
        r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + vu_height, bg_color, 4)
        
        r.ImGui_DrawList_PushClipRect(draw_list, x, y, x + width, y + vu_height, true)
        
        local center_x = x + width / 2
        local max_radius = vu_height * 0.91
        local radius = math.min(width * 0.68, max_radius)
        local pivot_y = y + vu_height + radius * 0.15
        local inner_radius = radius * 0.90
        
        local glow_layers = 3
        for i = glow_layers, 1, -1 do
            local glow_radius = radius * (0.25 + i * 0.30)
            local alpha = math.floor(18 - i * 4)
            local glow_color = (0xFFAA40 * 256) + alpha
            r.ImGui_DrawList_AddCircleFilled(draw_list, center_x, pivot_y, glow_radius, glow_color, 18)
        end
        
        local start_angle = math.pi * 0.68
        local end_angle = math.pi * 0.32
        local angle_range = start_angle - end_angle
        
        local segments = 24
        local zero_t = VUDbToT(0)
        if r.ImGui_DrawList_PathLineTo and r.ImGui_DrawList_PathStroke then
            local boundary = math.ceil(zero_t * segments)
            if boundary < 0 then boundary = 0 end
            if boundary > segments then boundary = segments end
            if boundary > 0 then
                for i = 0, boundary do
                    local t = i / segments
                    local a = start_angle - t * angle_range
                    r.ImGui_DrawList_PathLineTo(draw_list, center_x + math.cos(a) * radius, pivot_y - math.sin(a) * radius)
                end
                r.ImGui_DrawList_PathStroke(draw_list, scale_color, 0, 1.5)
            end
            if boundary < segments then
                for i = boundary, segments do
                    local t = i / segments
                    local a = start_angle - t * angle_range
                    r.ImGui_DrawList_PathLineTo(draw_list, center_x + math.cos(a) * radius, pivot_y - math.sin(a) * radius)
                end
                r.ImGui_DrawList_PathStroke(draw_list, red_color, 0, 1.5)
            end
        else
        for i = 0, segments - 1 do
            local t1 = i / segments
            local t2 = (i + 1) / segments
            local a1 = start_angle - t1 * angle_range
            local a2 = start_angle - t2 * angle_range
            
            local x1 = center_x + math.cos(a1) * radius
            local y1 = pivot_y - math.sin(a1) * radius
            local x2 = center_x + math.cos(a2) * radius
            local y2 = pivot_y - math.sin(a2) * radius
            
            local arc_color = t1 >= zero_t and red_color or scale_color
            r.ImGui_DrawList_AddLine(draw_list, x1, y1, x2, y2, arc_color, 1.5)
        end
        end
        
        local tick_db_values = {-20, -10, -7, -5, -3, -2, -1, 0, 1, 2, 3}
        for _, db in ipairs(tick_db_values) do
            local t = VUDbToT(db)
            local angle = start_angle - t * angle_range
            
            local tick_outer = radius
            local tick_inner = inner_radius
            
            local x_outer = center_x + math.cos(angle) * tick_outer
            local y_outer = pivot_y - math.sin(angle) * tick_outer
            local x_inner = center_x + math.cos(angle) * tick_inner
            local y_inner = pivot_y - math.sin(angle) * tick_inner
            
            local tick_color = db >= 0 and red_color or scale_color
            r.ImGui_DrawList_AddLine(draw_list, x_inner, y_inner, x_outer, y_outer, tick_color, 1)
            
            local label = db > 0 and ("+" .. tostring(db)) or tostring(math.abs(db))
            local vu_font_size = 7
            local base_text_w, base_text_h = CalcTextSizeCached(label)
            local font_scale = vu_font_size / r.ImGui_GetFontSize(ctx)
            local text_w, text_h = base_text_w * font_scale, base_text_h * font_scale
            local label_radius = radius + 5
            local label_x = center_x + math.cos(angle) * label_radius - text_w / 2
            local label_y = pivot_y - math.sin(angle) * label_radius - text_h / 2
            local label_color = db >= 0 and red_color or 0x888888FF
            r.ImGui_DrawList_AddTextEx(draw_list, nil, vu_font_size, label_x, label_y, label_color, label)
        end
        
        local needle_length = radius * 0.88
        local vu_needle_color = 0x4A90D9FF
        local peak_needle_color = 0xAAAAAAFF
        
        local peak_vu = data.smoothed_peak_vu or (data.smoothed_peak_db + 18)
        peak_vu = math.max(-20, math.min(3, peak_vu))
        local peak_t = VUDbToT(peak_vu)
        local peak_angle = start_angle - peak_t * angle_range
        local peak_tip_x = center_x + math.cos(peak_angle) * needle_length
        local peak_tip_y = pivot_y - math.sin(peak_angle) * needle_length
        r.ImGui_DrawList_AddLine(draw_list, center_x, pivot_y, peak_tip_x, peak_tip_y, peak_needle_color, 1.5)
        
        local needle_vu = data.smoothed_vu or (data.smoothed_db + 18)
        needle_vu = math.max(-20, math.min(3, needle_vu))
        local needle_t = VUDbToT(needle_vu)
        local needle_angle = start_angle - needle_t * angle_range
        local needle_tip_x = center_x + math.cos(needle_angle) * needle_length
        local needle_tip_y = pivot_y - math.sin(needle_angle) * needle_length
        r.ImGui_DrawList_AddLine(draw_list, center_x, pivot_y, needle_tip_x, needle_tip_y, vu_needle_color, 1.5)
        
        local vu_text = "VU"
        local vu_text_font_size = 10
        local base_vu_text_w = CalcTextSizeCached(vu_text)
        local vu_text_scale = vu_text_font_size / r.ImGui_GetFontSize(ctx)
        local vu_text_w = base_vu_text_w * vu_text_scale
        local vu_text_x = center_x - vu_text_w / 2
        local vu_text_y = y + vu_height * 0.55
        r.ImGui_DrawList_AddTextEx(draw_list, nil, vu_text_font_size, vu_text_x, vu_text_y, 0x666666FF, vu_text)
        
        r.ImGui_DrawList_PopClipRect(draw_list)
        
        local led_radius = 4
        local led_x = x + width - led_radius - 4
        local led_y = y + vu_height - led_radius - 4
        local led_color = is_clipping and 0xFF0000FF or 0x440000FF
        r.ImGui_DrawList_AddCircleFilled(draw_list, led_x, led_y, led_radius, led_color)
        
        local pivot_radius = 8
        local pivot_center_y = y + vu_height
        local pivot_color = 0x000000FF
        if r.ImGui_DrawList_PathArcTo and r.ImGui_DrawList_PathFillConvex then
            r.ImGui_DrawList_PathArcTo(draw_list, center_x, pivot_center_y, pivot_radius, math.pi, 2 * math.pi, 10)
            r.ImGui_DrawList_PathFillConvex(draw_list, pivot_color)
        else
            local pivot_segments = 10
            for i = 0, pivot_segments - 1 do
                local a1 = (i / pivot_segments) * math.pi
                local a2 = ((i + 1) / pivot_segments) * math.pi
                local px1 = center_x + math.cos(a1) * pivot_radius
                local py1 = pivot_center_y - math.sin(a1) * pivot_radius
                local px2 = center_x + math.cos(a2) * pivot_radius
                local py2 = pivot_center_y - math.sin(a2) * pivot_radius
                r.ImGui_DrawList_AddTriangleFilled(draw_list, center_x, pivot_center_y, px1, py1, px2, py2, pivot_color)
            end
        end
        
        local border_color = 0x333333FF
        r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + vu_height, border_color, 4, 0, 1)
    end

    do
        local btn_size = 10
        local btn_pad = 2
        local btn_x = x + btn_pad
        local btn_y = y + vu_height - btn_size - btn_pad
        local saved_cx, saved_cy = r.ImGui_GetCursorScreenPos(ctx)
        r.ImGui_SetCursorScreenPos(ctx, btn_x, btn_y)
        r.ImGui_PushID(ctx, "vu_style_btn_" .. tostring(track_guid))
        if r.ImGui_InvisibleButton(ctx, "##vu_style", btn_size, btn_size) then
            local cur = settings.simple_mixer_vu_style or 0
            settings.simple_mixer_vu_style = (cur + 1) % 5
            if SaveMixerSettings then SaveMixerSettings() end
        end
        local hovered = r.ImGui_IsItemHovered(ctx)
        if hovered then
            local names = {"Analog", "Analog Light", "LED Bars", "Digital", "Digit"}
            local cur = settings.simple_mixer_vu_style or 0
            r.ImGui_SetTooltip(ctx, "VU style: " .. (names[cur + 1] or "?") .. "\nClick: next style")
        end
        local icon_color = hovered and 0xFFFFFFFF or 0x888888FF
        local cx = btn_x + btn_size * 0.5
        local cy = btn_y + btn_size * 0.5
        for i = 0, 2 do
            local dy = (i - 1) * 3
            r.ImGui_DrawList_AddLine(draw_list, cx - 3, cy + dy, cx + 3, cy + dy, icon_color, 1)
        end
        r.ImGui_PopID(ctx)
        r.ImGui_SetCursorScreenPos(ctx, saved_cx, saved_cy)
    end

    return vu_height + 4
end

ResetVUData = function()
    mixer_state.vu_data = {}
    vu_jsfx_cache = {}
    vu_track_slots = {}
    vu_track_slot_counter = 0
end

local channelstrip_fx_cache = {}

local STRIP_OFFSET = {
    EQ = 0,
    COMP = 19,
    LIM = 26,
    ROUTING = 33,
    EQ_BYPASS = 34,
    COMP_BYPASS = 35,
    LIM_BYPASS = 36
}

local function ComputeChannelGains(track, nch)
 local gains = {}
 for i = 1, nch do gains[i] = 1 end
 local muted = r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1
 if muted then
  for i = 1, nch do gains[i] = 0 end
  return gains
 end
 local vol = r.GetMediaTrackInfo_Value(track, "D_VOL") or 1
 if vol < 0 then vol = -vol end
 local pan_mode = math.floor(r.GetMediaTrackInfo_Value(track, "I_PANMODE") or -1)
 if pan_mode < 0 then
  pan_mode = math.floor(r.SNM_GetIntConfigVar and r.SNM_GetIntConfigVar("panmode", 3) or 3)
 end
 local pan = r.GetMediaTrackInfo_Value(track, "D_PAN") or 0
 local L_gain, R_gain = 1, 1
 if pan_mode == 6 then
  local pl = r.GetMediaTrackInfo_Value(track, "D_DUALPANL") or -1
  local pr = r.GetMediaTrackInfo_Value(track, "D_DUALPANR") or 1
  L_gain = (pl <= 0) and 1 or (1 - pl)
  R_gain = (pr >= 0) and 1 or (1 + pr)
 elseif pan_mode == 5 then
  local pan_law = r.GetMediaTrackInfo_Value(track, "D_PANLAW")
  if pan_law <= 0 then pan_law = 1 end
  local norm = (pan + 1) * 0.5
  local angle = norm * (math.pi / 2)
  L_gain = math.cos(angle) * pan_law
  R_gain = math.sin(angle) * pan_law
  if L_gain > 1 then L_gain = 1 end
  if R_gain > 1 then R_gain = 1 end
 else
  if pan <= 0 then
   L_gain = 1; R_gain = 1 + pan
  else
   L_gain = 1 - pan; R_gain = 1
  end
 end
 gains[1] = vol * L_gain
 if nch >= 2 then gains[2] = vol * R_gain end
 for i = 3, nch do gains[i] = vol end
 return gains
end

local function UpdateMeterData(track_guid, track)
 if not track then return end
 local nch = math.floor(r.GetMediaTrackInfo_Value(track, "I_NCHAN") or 2)
 if nch < 1 then nch = 1 end
 if nch > 8 then nch = 8 end
 local data = simple_mixer_meter_data[track_guid]
 if not data or data.nch ~= nch then
  local prev_max = data and data.max_peak or 0
  data = {
   nch = nch, peaks = {}, decay = {}, hold = {}, hold_time = {},
   max_peak = prev_max, last_time = nil,
  }
  for ch = 1, nch do
   data.peaks[ch] = 0; data.decay[ch] = 0; data.hold[ch] = 0; data.hold_time[ch] = 0
  end
  simple_mixer_meter_data[track_guid] = data
 end
 local now = r.time_precise()
 local dt = data.last_time and (now - data.last_time) or 0
 if dt < 0 then dt = 0 elseif dt > 0.1 then dt = 0.1 end
 data.last_time = now
 local decay_db_per_sec = settings.simple_mixer_meter_decay_db_per_sec or 24
 local decay_factor = 10 ^ (-decay_db_per_sec * dt / 20)
 local hold_time = settings.simple_mixer_meter_hold_time or 1.5
 local hold_release_db_per_sec = settings.simple_mixer_meter_hold_release_db_per_sec or 12
 local hold_decay = 10 ^ (-hold_release_db_per_sec * dt / 20)
 local tap = settings.simple_mixer_meter_tap or "post"
 local gains = (tap == "pre") and ComputeChannelGains(track, nch) or nil
 local cal_gain = 1
 if tap == "pre" then
  local cal = settings.simple_mixer_meter_pre_calibration or -18
  cal_gain = 10 ^ (-cal / 20)
 end
 local current_max = 0
 for ch = 1, nch do
  local p = r.Track_GetPeakInfo(track, ch - 1) or 0
  if gains then
   local g = gains[ch] or 1
   if g > 1e-6 then p = p / g else p = 0 end
   p = p * cal_gain
  end
  data.peaks[ch] = p
  if p > data.decay[ch] then data.decay[ch] = p
  else data.decay[ch] = data.decay[ch] * decay_factor end
  if p >= data.hold[ch] then
   data.hold[ch] = p
   data.hold_time[ch] = now
  elseif now - (data.hold_time[ch] or 0) > hold_time then
   data.hold[ch] = data.hold[ch] * hold_decay
  end
  if p > current_max then current_max = p end
 end
 if current_max > (data.max_peak or 0) then data.max_peak = current_max end
 data.peak_L = data.peaks[1] or 0
 data.peak_R = data.peaks[2] or data.peaks[1] or 0
 data.peak_L_decay = data.decay[1] or 0
 data.peak_R_decay = data.decay[2] or data.decay[1] or 0
 data.peak_L_hold = data.hold[1] or 0
 data.peak_R_hold = data.hold[2] or data.hold[1] or 0
end

local function PeakToDb(peak)
 if peak <= 0 then return -150 end
 return 20 * math.log(peak, 10)
end

local function DbToNormalized(db, min_db, max_db)
 min_db = min_db or -60
 max_db = max_db or 6
 if db <= min_db then return 0 end
 if db >= max_db then return 1 end
 return (db - min_db) / (max_db - min_db)
end

local function GetMeterColor(normalized_value)
 local color_clip = settings.simple_mixer_meter_color_clip or 0xFF0000FF
 local color_high = settings.simple_mixer_meter_color_high or 0xFFFF00FF
 local color_mid = settings.simple_mixer_meter_color_mid or 0xCCFF00FF
 local color_normal = settings.simple_mixer_meter_color_normal or 0x00CC00FF
 local zero_db = 60 / 66
 if normalized_value >= zero_db then return color_clip
 elseif normalized_value > 0.75 then return color_high
 elseif normalized_value > 0.5 then return color_mid
 else return color_normal end
end

local function DrawMeter(ctx, draw_list, x, y, width, height, track_guid, fader_margin)
 fader_margin = fader_margin or 0
 local data = simple_mixer_meter_data[track_guid]
 if not data then
  data = { nch = 2, peaks = {0,0}, decay = {0,0}, hold = {0,0}, hold_time = {0,0}, max_peak = 0,
   peak_L = 0, peak_R = 0, peak_L_decay = 0, peak_R_decay = 0, peak_L_hold = 0, peak_R_hold = 0 }
 end
 if MixerModern() then return MixerModernMeter(ctx, draw_list, x, y, width, height, data, fader_margin) end
 local nch = data.nch or 2
 local meter_bg = settings.simple_mixer_meter_bg_color or 0x1A1A1AFF
 r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, meter_bg)
 local hold_color = 0xFFFFFFFF
 local tick_color_below = settings.simple_mixer_meter_tick_color_below or 0x888888FF
 local tick_color_above = settings.simple_mixer_meter_tick_color_above or 0x000000FF
 local segment_gap = settings.simple_mixer_meter_segment_gap or 1
 local show_ticks = settings.simple_mixer_meter_show_ticks ~= false
 local peak_display_height = fader_margin > 0 and fader_margin or 14
 local max_peak_db = PeakToDb(data.max_peak or 0)
 local is_clipping = max_peak_db >= 0
 if is_clipping then
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + peak_display_height, 0xFF0000FF)
 end
 local last_peak_db = data.last_peak_text_db
 local last_peak_text = data.last_peak_text
 local peak_text
 if last_peak_text and last_peak_db and math.abs(max_peak_db - last_peak_db) < 0.1 then
  peak_text = last_peak_text
 else
  peak_text = max_peak_db > -100 and string.format("%.1f", max_peak_db) or "-∞"
  data.last_peak_text = peak_text
  data.last_peak_text_db = max_peak_db
 end
 local text_w, text_h = CalcTextSizeCached(peak_text)
 text_w = text_w * 0.7
 text_h = text_h * 0.7
 local text_x = x + (width - text_w) / 2
 local text_y = y + (peak_display_height - text_h) / 2
 local text_color = is_clipping and 0xFFFFFFFF or 0xCCCCCCFF
 r.ImGui_DrawList_AddTextEx(draw_list, nil, 9, text_x, text_y, text_color, peak_text)
 local mx, my = r.ImGui_GetMousePos(ctx)
 if mx >= x and mx <= x + width and my >= y and my <= y + height then
  if r.ImGui_IsMouseClicked(ctx, 0) then data.max_peak = 0 end
 end
 local meter_y = y + peak_display_height + 2
 local meter_height = height - peak_display_height - 2
 local tick_db_values = {0, -6, -12, -24, -48}
 local display_nch = nch
 local min_bar_w = 2
 if display_nch > 1 then
  while display_nch > 1 and (width - (display_nch - 1)) / display_nch < min_bar_w do
   display_nch = display_nch - 1
  end
 end
 local gap = (display_nch > 1) and 1 or 0
 local bar_w = math.floor((width - gap * (display_nch - 1)) / display_nch)
 if bar_w < 1 then bar_w = 1 end
 local current_peak_db = -150
 for i = 1, display_nch do
  local d = PeakToDb(data.decay[i] or 0)
  if d > current_peak_db then current_peak_db = d end
 end
 local function DrawSingleMeter(bx, by, bw, bh, peak_decay, peak_hold)
  local peak_db = PeakToDb(peak_decay)
  local normalized = DbToNormalized(peak_db)
  if normalized > 0.001 then
   if settings.simple_mixer_meter_smooth then
    local color_normal = settings.simple_mixer_meter_color_normal or 0x00CC00FF
    local color_mid    = settings.simple_mixer_meter_color_mid    or 0xCCFF00FF
    local color_high   = settings.simple_mixer_meter_color_high   or 0xFFFF00FF
    local color_clip   = settings.simple_mixer_meter_color_clip   or 0xFF0000FF
    local zero_db = 60 / 66
    local stops = {
     { p = 0.0,     col = color_normal },
     { p = 0.5,     col = color_mid },
     { p = 0.75,    col = color_high },
     { p = zero_db, col = color_clip },
     { p = 1.0,     col = color_clip },
    }
    for i = 1, #stops - 1 do
     local p1 = stops[i].p
     local p2 = stops[i + 1].p
     if p2 > 0 and p1 < normalized then
      local seg_lo = p1
      local seg_hi = math.min(p2, normalized)
      local y_lo = by + bh - bh * seg_lo
      local y_hi = by + bh - bh * seg_hi
      local col_lo = stops[i].col
      local col_hi = stops[i + 1].col
      if seg_hi < p2 then
       local t = (seg_hi - p1) / (p2 - p1)
       local function lerp_u32(c1, c2, tt)
        local r1 = (c1 >> 24) & 0xFF; local g1 = (c1 >> 16) & 0xFF; local b1 = (c1 >> 8) & 0xFF; local a1 = c1 & 0xFF
        local r2 = (c2 >> 24) & 0xFF; local g2 = (c2 >> 16) & 0xFF; local b2 = (c2 >> 8) & 0xFF; local a2 = c2 & 0xFF
        local rr = math.floor(r1 + (r2 - r1) * tt + 0.5)
        local gg = math.floor(g1 + (g2 - g1) * tt + 0.5)
        local bb = math.floor(b1 + (b2 - b1) * tt + 0.5)
        local aa = math.floor(a1 + (a2 - a1) * tt + 0.5)
        return (rr << 24) | (gg << 16) | (bb << 8) | aa
       end
       col_hi = lerp_u32(col_lo, col_hi, t)
      end
      r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, bx, y_hi, bx + bw, y_lo, col_hi, col_hi, col_lo, col_lo)
     end
    end
   else
    local segments = 20
    local total_segments = math.floor(normalized * segments)
    local segment_height = (bh - (segments - 1) * segment_gap) / segments
    for i = 0, total_segments - 1 do
     local seg_normalized = (i + 1) / segments
     local seg_color = GetMeterColor(seg_normalized)
     local seg_y = by + bh - (i + 1) * (segment_height + segment_gap)
     r.ImGui_DrawList_AddRectFilled(draw_list, bx, seg_y, bx + bw, seg_y + segment_height, seg_color)
    end
   end
  end
  local hold_db = PeakToDb(peak_hold)
  local hold_normalized = DbToNormalized(hold_db)
  if hold_normalized > 0.01 then
   local hold_y = by + bh - (bh * hold_normalized)
   r.ImGui_DrawList_AddLine(draw_list, bx, hold_y, bx + bw, hold_y, hold_color, 2)
  end
 end
 local total_used_w = bar_w * display_nch + gap * (display_nch - 1)
 local start_x = x + math.floor((width - total_used_w) / 2)
 for i = 1, display_nch do
  local bx = start_x + (i - 1) * (bar_w + gap)
  DrawSingleMeter(bx, meter_y, bar_w, meter_height, data.decay[i] or 0, data.hold[i] or 0)
 end
 if show_ticks then
  for _, db_val in ipairs(tick_db_values) do
   local tick_normalized = DbToNormalized(db_val)
   if tick_normalized > 0 and tick_normalized < 1 then
    local tick_y = meter_y + meter_height - (meter_height * tick_normalized)
    local tick_color = (current_peak_db >= db_val) and tick_color_above or tick_color_below
    local label = (db_val == 0 and "-0-" or (tostring(db_val) .. "-"))
    local tick_font_size = settings.simple_mixer_meter_tick_size or 8
    local text_w, text_h = CalcTextSizeCached(label)
    local font_size = r.ImGui_GetFontSize(ctx)
    text_w = text_w * (tick_font_size / font_size)
    text_h = text_h * (tick_font_size / font_size)
    local text_x = x + (width - text_w) / 2
    local text_y = tick_y - text_h / 2
    if text_y > meter_y + 2 and text_y < meter_y + meter_height - text_h - 2 then
     r.ImGui_DrawList_AddTextEx(draw_list, nil, tick_font_size, text_x, text_y, tick_color, label)
    else
     r.ImGui_DrawList_AddLine(draw_list, x, tick_y, x + width, tick_y, tick_color, 1)
    end
   end
  end
 end
 if (settings.simple_mixer_meter_tap or "post") == "pre" then
  local cal_v = settings.simple_mixer_meter_pre_calibration or -18
  local pre_label = string.format("PRE %d", cal_v)
  local pre_font_size = 8
  local pre_w, pre_h = CalcTextSizeCached(pre_label)
  local font_size = r.ImGui_GetFontSize(ctx)
  pre_w = pre_w * (pre_font_size / font_size)
  pre_h = pre_h * (pre_font_size / font_size)
  if pre_w + 2 <= width then
   local pre_x = x + (width - pre_w) / 2
   local pre_y = y + height - pre_h - 1
   r.ImGui_DrawList_AddRectFilled(draw_list, pre_x - 1, pre_y, pre_x + pre_w + 1, pre_y + pre_h + 1, 0x000000A0)
   r.ImGui_DrawList_AddTextEx(draw_list, nil, pre_font_size, pre_x, pre_y, 0xFFCC33FF, pre_label)
  end
 end
 return data
end

local function GetTrackIcon(ctx, track)
 local track_guid = r.GetTrackGUID(track)
 local _, ext_icon = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. TCP_ICON_EXT_KEY, "", false)
 local icon_path
 if ext_icon ~= "" then
  icon_path = ext_icon
 else
  local _, p_icon = r.GetSetMediaTrackInfo_String(track, "P_ICON", "", false)
  icon_path = p_icon
 end
 if not icon_path or icon_path == "" then
  if simple_mixer_track_icon_cache[track_guid] then
   simple_mixer_track_icon_cache[track_guid] = nil
   simple_mixer_track_icon_paths[track_guid] = nil
  end
  return nil
 end
 if simple_mixer_track_icon_paths[track_guid] == icon_path and simple_mixer_track_icon_cache[track_guid] ~= nil then
  local cached = simple_mixer_track_icon_cache[track_guid]
  if cached == false then return nil end
  if r.ImGui_ValidatePtr(cached, 'ImGui_Image*') then
   return cached
  end
 end
 if simple_mixer_track_icon_cache[track_guid] then
  simple_mixer_track_icon_cache[track_guid] = nil
 end
 local full_path = icon_path
 if not icon_path:match("^[A-Za-z]:") and not icon_path:match("^/") then
  full_path = r.GetResourcePath() .. "/Data/track_icons/" .. icon_path
 end
 local file_exists = false
 local f = io.open(full_path, "rb")
 if f then file_exists = true; f:close() end
 if not file_exists then
  simple_mixer_track_icon_paths[track_guid] = icon_path
  simple_mixer_track_icon_cache[track_guid] = false
  return nil
 end
 local ok, img = pcall(r.ImGui_CreateImage, full_path)
 if ok and img then
  pcall(r.ImGui_Attach, ctx, img)
  simple_mixer_track_icon_cache[track_guid] = img
  simple_mixer_track_icon_paths[track_guid] = icon_path
  return img
 end
 simple_mixer_track_icon_paths[track_guid] = icon_path
 simple_mixer_track_icon_cache[track_guid] = false
 return nil
end

local function DrawFaderBackground(ctx, draw_list, x, y, width, height, rounding, track_color_rgb, fader_margin)
 local style = settings.simple_mixer_fader_bg_style or 0
 local inset = settings.simple_mixer_fader_bg_inset or false
 local glow = settings.simple_mixer_fader_bg_glow or false
 fader_margin = fader_margin or 0
 local fader_top = y + fader_margin
 local fader_bottom = y + height - fader_margin
 local fader_height = height - (fader_margin * 2)
 local top_color, bottom_color, mid_color
 if track_color_rgb then
  local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
  local light_r = math.min(1, tr * 1.4 + 0.1)
  local light_g = math.min(1, tg * 1.4 + 0.1)
  local light_b = math.min(1, tb * 1.4 + 0.1)
  local dark_r = tr * 0.3
  local dark_g = tg * 0.3
  local dark_b = tb * 0.3
  top_color = r.ImGui_ColorConvertDouble4ToU32(light_r, light_g, light_b, 1.0)
  bottom_color = r.ImGui_ColorConvertDouble4ToU32(dark_r, dark_g, dark_b, 1.0)
  mid_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.7, tg * 0.7, tb * 0.7, 1.0)
 else
  top_color = settings.simple_mixer_fader_bg_gradient_top or 0x606060FF
  bottom_color = settings.simple_mixer_fader_bg_gradient_bottom or 0x202020FF
  mid_color = settings.simple_mixer_fader_bg_gradient_middle or 0x404040FF
 end
 if style == 0 then
  if track_color_rgb then
   local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
   local bg_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.25, tg * 0.25, tb * 0.25, 1.0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg_color, rounding)
  else
   local bg_color = settings.simple_mixer_fader_bg_color or 0x404040FF
   r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg_color, rounding)
  end
 elseif style == 1 then
  if settings.simple_mixer_fader_bg_use_three_color and not track_color_rgb then
   local mid_y = y + height * 0.5
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, mid_y, top_color, top_color, mid_color, mid_color)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, mid_y, x + width, y + height, mid_color, mid_color, bottom_color, bottom_color)
  else
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, y + height, top_color, top_color, bottom_color, bottom_color)
  end
 elseif style == 2 then
  local left_color, right_color = top_color, bottom_color
  if settings.simple_mixer_fader_bg_use_three_color and not track_color_rgb then
   local mid_x = x + width * 0.5
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, mid_x, y + height, left_color, mid_color, mid_color, left_color)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, mid_x, y, x + width, y + height, mid_color, right_color, right_color, mid_color)
  else
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, y + height, left_color, right_color, right_color, left_color)
  end
 elseif style == 3 then
  local outer_color, center_color = bottom_color, top_color
  local mid_y = y + height * 0.5
  r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, mid_y, outer_color, outer_color, center_color, center_color)
  r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, mid_y, x + width, y + height, center_color, center_color, outer_color, outer_color)
 elseif style == 4 then
  local base_color = r.ImGui_ColorConvertDouble4ToU32(0.1, 0.1, 0.12, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  if track_color_rgb then
   local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
   local red_zone = r.ImGui_ColorConvertDouble4ToU32(tr * 0.8 + 0.2, tg * 0.3, tb * 0.3, 0.7)
   local yellow_zone = r.ImGui_ColorConvertDouble4ToU32(tr * 0.6 + 0.3, tg * 0.6 + 0.2, tb * 0.2, 0.7)
   local orange_zone = r.ImGui_ColorConvertDouble4ToU32(tr * 0.7 + 0.2, tg * 0.4 + 0.1, tb * 0.2, 0.7)
   local green_zone = r.ImGui_ColorConvertDouble4ToU32(tr * 0.3, tg * 0.5 + 0.2, tb * 0.3, 0.3)
   local db_0_pos = fader_top + fader_height * (1 - (0 + 60) / 72)
   local db_minus6_pos = fader_top + fader_height * (1 - (-6 + 60) / 72)
   local db_minus12_pos = fader_top + fader_height * (1 - (-12 + 60) / 72)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, fader_top, x + width, db_0_pos, red_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_0_pos, x + width, db_minus6_pos, orange_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_minus6_pos, x + width, db_minus12_pos, yellow_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_minus12_pos, x + width, fader_bottom, green_zone, 0)
  else
   local green_zone = 0x00660040
   local yellow_zone = 0x666600AA
   local orange_zone = 0x664400AA
   local red_zone = 0x660000AA
   local db_0_pos = fader_top + fader_height * (1 - (0 + 60) / 72)
   local db_minus6_pos = fader_top + fader_height * (1 - (-6 + 60) / 72)
   local db_minus12_pos = fader_top + fader_height * (1 - (-12 + 60) / 72)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, fader_top, x + width, db_0_pos, red_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_0_pos, x + width, db_minus6_pos, orange_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_minus6_pos, x + width, db_minus12_pos, yellow_zone, 0)
   r.ImGui_DrawList_AddRectFilled(draw_list, x, db_minus12_pos, x + width, fader_bottom, green_zone, 0)
  end
 elseif style == 5 then
  local segment_count = 24
  local segment_height = height / segment_count
  local gap = 1
  for i = 0, segment_count - 1 do
   local seg_y = y + i * segment_height
   local seg_h = segment_height - gap
   local seg_color
   if track_color_rgb then
    local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
    local brightness = 0.15 + (segment_count - 1 - i) * 0.02
    seg_color = r.ImGui_ColorConvertDouble4ToU32(tr * brightness, tg * brightness, tb * brightness, 1.0)
    if i < 3 then
     seg_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.5 + 0.3, tg * 0.2, tb * 0.2, 1.0)
    elseif i < 8 then
     seg_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.5 + 0.2, tg * 0.4 + 0.1, tb * 0.2, 1.0)
    end
   else
    local brightness = 0.15 + (segment_count - 1 - i) * 0.01
    seg_color = r.ImGui_ColorConvertDouble4ToU32(brightness * 0.3, brightness * 0.3, brightness * 0.3, 1.0)
    if i < 3 then
     seg_color = r.ImGui_ColorConvertDouble4ToU32(0.3, 0.05, 0.05, 1.0)
    elseif i < 8 then
     seg_color = r.ImGui_ColorConvertDouble4ToU32(0.3, 0.2, 0.05, 1.0)
    end
   end
   r.ImGui_DrawList_AddRectFilled(draw_list, x, seg_y, x + width, seg_y + seg_h, seg_color, 0)
  end
 elseif style == 6 then
  local base_r, base_g, base_b = 0.35, 0.37, 0.4
  if track_color_rgb then
   base_r, base_g, base_b = track_color_rgb[1] * 0.5, track_color_rgb[2] * 0.5, track_color_rgb[3] * 0.5
  end
  local base_color = r.ImGui_ColorConvertDouble4ToU32(base_r, base_g, base_b, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  local line_spacing = 2
  for ly = y, y + height, line_spacing do
   local line_offset = ((ly - y) % 4) / 4
   local light = r.ImGui_ColorConvertDouble4ToU32(base_r + 0.08, base_g + 0.08, base_b + 0.08, 0.6 - line_offset * 0.3)
   local dark = r.ImGui_ColorConvertDouble4ToU32(base_r - 0.05, base_g - 0.05, base_b - 0.05, 0.4 + line_offset * 0.2)
   r.ImGui_DrawList_AddLine(draw_list, x, ly, x + width, ly, light, 1)
   if ly + 1 < y + height then
    r.ImGui_DrawList_AddLine(draw_list, x, ly + 1, x + width, ly + 1, dark, 1)
   end
  end
  r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, y + 8, 0xFFFFFF18, 0xFFFFFF18, 0x00000000, 0x00000000)
  r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y + height - 8, x + width, y + height, 0x00000000, 0x00000000, 0x00000018, 0x00000018)
 elseif style == 7 then
  local base_r, base_g, base_b = 0.12, 0.12, 0.14
  if track_color_rgb then
   base_r = 0.08 + track_color_rgb[1] * 0.15
   base_g = 0.08 + track_color_rgb[2] * 0.15
   base_b = 0.08 + track_color_rgb[3] * 0.15
  end
  local base_color = r.ImGui_ColorConvertDouble4ToU32(base_r, base_g, base_b, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  local weave_size = 4
  for wy = 0, height, weave_size * 2 do
   for wx = 0, width, weave_size * 2 do
    local px, py = x + wx, y + wy
    local highlight = r.ImGui_ColorConvertDouble4ToU32(base_r + 0.06, base_g + 0.06, base_b + 0.08, 0.8)
    local shadow = r.ImGui_ColorConvertDouble4ToU32(base_r - 0.03, base_g - 0.03, base_b - 0.02, 0.6)
    if px + weave_size <= x + width and py + weave_size <= y + height then
     r.ImGui_DrawList_AddRectFilled(draw_list, px, py, px + weave_size, py + weave_size, highlight, 0)
    end
    if px + weave_size * 2 <= x + width and py + weave_size <= y + height then
     r.ImGui_DrawList_AddRectFilled(draw_list, px + weave_size, py, px + weave_size * 2, py + weave_size, shadow, 0)
    end
    if px + weave_size <= x + width and py + weave_size * 2 <= y + height then
     r.ImGui_DrawList_AddRectFilled(draw_list, px, py + weave_size, px + weave_size, py + weave_size * 2, shadow, 0)
    end
    if px + weave_size * 2 <= x + width and py + weave_size * 2 <= y + height then
     r.ImGui_DrawList_AddRectFilled(draw_list, px + weave_size, py + weave_size, px + weave_size * 2, py + weave_size * 2, highlight, 0)
    end
   end
  end
 elseif style == 8 then
  local base_r, base_g, base_b = 0.22, 0.20, 0.18
  if track_color_rgb then
   base_r = track_color_rgb[1] * 0.4 + 0.1
   base_g = track_color_rgb[2] * 0.4 + 0.1
   base_b = track_color_rgb[3] * 0.4 + 0.1
  end
  local base_color = r.ImGui_ColorConvertDouble4ToU32(base_r, base_g, base_b, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  local seed = math.floor(x * 100 + y * 10)
  for i = 0, math.floor(width * height / 8) do
   local px = x + ((seed + i * 7) % math.floor(width))
   local py = y + ((seed + i * 13) % math.floor(height))
   local noise_val = ((seed + i * 17) % 100) / 100
   local noise_color
   if noise_val > 0.5 then
    noise_color = r.ImGui_ColorConvertDouble4ToU32(1, 1, 1, (noise_val - 0.5) * 0.15)
   else
    noise_color = r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, (0.5 - noise_val) * 0.2)
   end
   r.ImGui_DrawList_AddRectFilled(draw_list, px, py, px + 1, py + 1, noise_color, 0)
  end
  r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, x, y, x + width, y + height * 0.3, 0xFFFFFF08, 0xFFFFFF08, 0x00000000, 0x00000000)
 elseif style == 9 then
  local base_r, base_g, base_b = 0.15, 0.15, 0.17
  if track_color_rgb then
   base_r = track_color_rgb[1] * 0.3 + 0.08
   base_g = track_color_rgb[2] * 0.3 + 0.08
   base_b = track_color_rgb[3] * 0.3 + 0.08
  end
  local base_color = r.ImGui_ColorConvertDouble4ToU32(base_r, base_g, base_b, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  local grid_size = 6
  local grid_color = r.ImGui_ColorConvertDouble4ToU32(base_r + 0.08, base_g + 0.08, base_b + 0.1, 0.5)
  local grid_highlight = r.ImGui_ColorConvertDouble4ToU32(base_r + 0.15, base_g + 0.15, base_b + 0.18, 0.3)
  for gx = x, x + width, grid_size do
   r.ImGui_DrawList_AddLine(draw_list, gx, y, gx, y + height, grid_color, 1)
  end
  for gy = y, y + height, grid_size do
   r.ImGui_DrawList_AddLine(draw_list, x, gy, x + width, gy, grid_color, 1)
  end
  for gy = y, y + height, grid_size * 4 do
   r.ImGui_DrawList_AddLine(draw_list, x, gy, x + width, gy, grid_highlight, 1)
  end
 elseif style == 10 then
  local base_r, base_g, base_b = 0.08, 0.08, 0.10
  if track_color_rgb then
   base_r = track_color_rgb[1] * 0.15 + 0.05
   base_g = track_color_rgb[2] * 0.15 + 0.05
   base_b = track_color_rgb[3] * 0.15 + 0.05
  end
  local base_color = r.ImGui_ColorConvertDouble4ToU32(base_r, base_g, base_b, 1.0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, base_color, rounding)
  local db_marks = {12, 6, 3, 0, -3, -6, -9, -12, -18, -24, -30, -40, -50, -60}
  local major_marks = {12, 0, -12, -24, -60}
  local text_color = MixerTone(0xAAAAAAFF)
  local tick_color = MixerTone(0x666666FF)
  local major_tick_color = MixerTone(0x888888FF)
  if track_color_rgb then
   local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
   text_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.6 + 0.4, tg * 0.6 + 0.4, tb * 0.6 + 0.4, 0.9)
   tick_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.4 + 0.2, tg * 0.4 + 0.2, tb * 0.4 + 0.2, 0.8)
   major_tick_color = r.ImGui_ColorConvertDouble4ToU32(tr * 0.5 + 0.3, tg * 0.5 + 0.3, tb * 0.5 + 0.3, 1.0)
  end
  for _, db in ipairs(db_marks) do
   local normalized = (db + 60) / 72
   local mark_y = fader_bottom - (fader_height * normalized)
   local is_major = false
   for _, major in ipairs(major_marks) do
    if db == major then is_major = true break end
   end
   if is_major then
    r.ImGui_DrawList_AddLine(draw_list, x, mark_y, x + width * 0.4, mark_y, major_tick_color, 1)
    r.ImGui_DrawList_AddLine(draw_list, x + width * 0.6, mark_y, x + width, mark_y, major_tick_color, 1)
   else
    r.ImGui_DrawList_AddLine(draw_list, x, mark_y, x + width * 0.25, mark_y, tick_color, 1)
    r.ImGui_DrawList_AddLine(draw_list, x + width * 0.75, mark_y, x + width, mark_y, tick_color, 1)
   end
  end
  local zone_0db = fader_bottom - (fader_height * (60 / 72))
  local zone_minus12 = fader_bottom - (fader_height * (48 / 72))
  r.ImGui_DrawList_AddRectFilled(draw_list, x, fader_top, x + 2, zone_0db, 0xFF000030, 0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, zone_0db, x + 2, zone_minus12, 0xFFFF0020, 0)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, zone_minus12, x + 2, fader_bottom, 0x00FF0015, 0)
 end
 if inset then
  local shadow_color = 0x00000088
  local highlight_color = 0xFFFFFF22
  r.ImGui_DrawList_AddLine(draw_list, x, y, x + width, y, shadow_color, 2)
  r.ImGui_DrawList_AddLine(draw_list, x, y, x, y + height, shadow_color, 2)
  r.ImGui_DrawList_AddLine(draw_list, x + width, y, x + width, y + height, highlight_color, 1)
  r.ImGui_DrawList_AddLine(draw_list, x, y + height, x + width, y + height, highlight_color, 1)
 end
 if glow then
  local glow_color = settings.simple_mixer_fader_bg_glow_color or 0x00FFFF40
  if track_color_rgb then
   local tr, tg, tb = track_color_rgb[1], track_color_rgb[2], track_color_rgb[3]
   glow_color = r.ImGui_ColorConvertDouble4ToU32(tr, tg, tb, 0.4)
  end
  r.ImGui_DrawList_AddRect(draw_list, x - 1, y - 1, x + width + 1, y + height + 1, glow_color, rounding, 0, 2)
  local glow_r, glow_g, glow_b, _ = r.ImGui_ColorConvertU32ToDouble4(glow_color)
  local outer_glow = r.ImGui_ColorConvertDouble4ToU32(glow_r, glow_g, glow_b, 0.15)
  r.ImGui_DrawList_AddRect(draw_list, x - 2, y - 2, x + width + 2, y + height + 2, outer_glow, rounding, 0, 1)
 end
end

local fx_screenshot_path = script_path:gsub("[/\\]Mixer[/\\]?$", "") .. os_separator .. "FX" .. os_separator .. "Screenshots" .. os_separator
mixer_state.fx_screenshot_cache = mixer_state.fx_screenshot_cache or {}
mixer_state.fx_screenshot_missing = mixer_state.fx_screenshot_missing or {}

local function CleanFXNameForScreenshot(name)
 if not name or name == "" then return "" end
 local s = name
 s = s:gsub("^[%w%d]+i?:%s*", "")
 s = s:gsub("%(%w+ ?%w*%)$", "")
 s = s:gsub("%s+$", "")
 return s
end

local function GetFXScreenshotPath(plugin_name)
 if not plugin_name or plugin_name == "" then return nil end
 local now = r.time_precise()
 local miss_t = mixer_state.fx_screenshot_missing[plugin_name]
 if miss_t and type(miss_t) == "number" and (now - miss_t) < 600 then return nil end
 if miss_t and type(miss_t) ~= "number" then return nil end
 if miss_t and type(miss_t) == "number" and (now - miss_t) >= 600 then
  mixer_state.fx_screenshot_missing[plugin_name] = nil
 end
 local cached = mixer_state.fx_screenshot_cache[plugin_name]
 if cached and cached.path then
  cached.t = now
  return cached.path
 end
 local cleaned = CleanFXNameForScreenshot(plugin_name)
 local variants = {
  plugin_name,
  plugin_name:gsub("[^%w%s%-]", "_"),
  cleaned,
  cleaned:gsub("[^%w%s%-]", "_"),
 }
 local seen = {}
 for _, base in ipairs(variants) do
  if base and base ~= "" and not seen[base] then
   seen[base] = true
   for _, ext in ipairs({".png", ".jpg"}) do
    local full = fx_screenshot_path .. base .. ext
    local f = io.open(full, "rb")
    if f then
     f:close()
     mixer_state.fx_screenshot_cache[plugin_name] = { path = full, t = now }
     return full
    end
   end
  end
 end
 mixer_state.fx_screenshot_missing[plugin_name] = now
 return nil
end

local function GetFXScreenshotImage(ctx, plugin_name)
 local now = r.time_precise()
 local path = GetFXScreenshotPath(plugin_name)
 if not path then return nil end
 local entry = mixer_state.fx_screenshot_cache[plugin_name]
 if entry.img and r.ImGui_ValidatePtr(entry.img, 'ImGui_Image*') then
    entry.t = now
  return entry.img
 end
 local ok, img = pcall(r.ImGui_CreateImage, path)
 if ok and img then
  pcall(r.ImGui_Attach, ctx, img)
  entry.img = img
    entry.t = now
  return img
 end
 return nil
end

local function DrawTrackIcon(ctx, draw_list, track, x, y, width, height, opacity)
 local img = GetTrackIcon(ctx, track)
 if not img then return end
 local img_w, img_h = r.ImGui_Image_GetSize(img)
 if not img_w or img_w == 0 then return end
 local aspect_ratio = img_w / img_h
 local is_3state_icon = aspect_ratio > 2.5
 local state_w = is_3state_icon and (img_w / 3) or img_w
 local uv_max_x = is_3state_icon and 0.333 or 1
 local max_size = 48
 local size_multiplier = settings.simple_mixer_track_icon_size or 1.0
 local scale = math.min(width / state_w, height / img_h, max_size / state_w, max_size / img_h) * 0.8 * size_multiplier
 local draw_w = state_w * scale
 local draw_h = img_h * scale
 local draw_x = x + (width - draw_w) / 2
 local vertical_pos = settings.simple_mixer_track_icon_vertical_pos or 0.5
 local draw_y = y + (height - draw_h) * vertical_pos
 local alpha = math.floor(opacity * 255)
 local tint_col = 0xFFFFFF00 | alpha
 r.ImGui_DrawList_AddImage(draw_list, img, draw_x, draw_y, draw_x + draw_w, draw_y + draw_h, 0, 0, uv_max_x, 1, tint_col)
end

local function GetDividerConfig(track_guid)
 local cached = simple_mixer_divider_names[track_guid]
 if type(cached) == "table" then return cached end
 local key = "divider_cfg_" .. track_guid
 local stored = r.GetExtState(EXT_STATE_KEY, key)
 if stored and stored ~= "" then
  local ok, cfg = pcall(json.decode, stored)
  if ok and type(cfg) == "table" then
   cfg.mode = cfg.mode or "default"
   cfg.text = cfg.text or "Divider"
   cfg.size = cfg.size or (settings.simple_mixer_font_size or 12)
   simple_mixer_divider_names[track_guid] = cfg
   return cfg
  end
 end
 local legacy = r.GetExtState(EXT_STATE_KEY, "divider_name_" .. track_guid)
 local cfg = { mode = "default", text = "Divider", size = settings.simple_mixer_font_size or 12 }
 if legacy and legacy ~= "" then
  cfg.mode = "custom"
  cfg.text = legacy
 end
 simple_mixer_divider_names[track_guid] = cfg
 return cfg
end

local function SetDividerConfig(track_guid, cfg)
 simple_mixer_divider_names[track_guid] = cfg
 r.SetExtState(EXT_STATE_KEY, "divider_cfg_" .. track_guid, json.encode(cfg), true)
end

local function GetDividerDisplayText(cfg)
 if cfg.mode == "none" then return "" end
 if cfg.mode == "custom" then return cfg.text or "" end
 return "Divider"
end

local function GetDividerName(track_guid)
 return GetDividerDisplayText(GetDividerConfig(track_guid))
end

local function SetDividerName(track_guid, name)
 local cfg = GetDividerConfig(track_guid)
 cfg.mode = "custom"
 cfg.text = name
 SetDividerConfig(track_guid, cfg)
end

local _cue_tracks_cache = nil
local _cue_tracks_cache_frame = -1

local CueBus = {}

function CueBus.ScanTracks()
 local frame = r.ImGui_GetFrameCount and r.ImGui_GetFrameCount(ctx) or -1
 if _cue_tracks_cache and _cue_tracks_cache_frame == frame then
  return _cue_tracks_cache
 end
 local result = {}
 for i = 0, r.CountTracks(0) - 1 do
  local track = r.GetTrack(0, i)
  local _, name = r.GetTrackName(track)
  if name:sub(1, 4) == "CUE:" then
   table.insert(result, {track = track, guid = r.GetTrackGUID(track), label = name:sub(5)})
  end
 end
 _cue_tracks_cache = result
 _cue_tracks_cache_frame = frame
 return result
end

local _cue_active_cache_frame = -1
local _cue_active_cache_track = nil
function CueBus.GetActiveCueTrack()
 local frame = mixer_state.frame_counter or 0
 if _cue_active_cache_frame == frame then
  return _cue_active_cache_track
 end
 local guid = mixer_state.cue_mode_guid
 if not guid or guid == "" then
  _cue_active_cache_frame = frame
  _cue_active_cache_track = nil
  return nil
 end
 local track = r.BR_GetMediaTrackByGUID(0, guid)
 if not track then
  mixer_state.cue_mode_guid = ""
  settings.simple_mixer_cue_mode_guid = ""
  _cue_active_cache_frame = frame
  _cue_active_cache_track = nil
  return nil
 end
 local _, name = r.GetTrackName(track)
 if name:sub(1, 4) ~= "CUE:" then
  mixer_state.cue_mode_guid = ""
  settings.simple_mixer_cue_mode_guid = ""
  _cue_active_cache_frame = frame
  _cue_active_cache_track = nil
  return nil
 end
 _cue_active_cache_frame = frame
 _cue_active_cache_track = track
 return track
end

function CueBus.FindSend(src, dst)
 local n = r.GetTrackNumSends(src, 0)
 for i = 0, n - 1 do
  if r.GetTrackSendInfo_Value(src, 0, i, "P_DESTTRACK") == dst then return i end
 end
 return nil
end

function CueBus.GetOrCreateSend(src, dst)
 local idx = CueBus.FindSend(src, dst)
 if idx then return idx end
 local new_idx = r.CreateTrackSend(src, dst)
 local sendmode = (settings.simple_mixer_cue_send_prefader ~= false) and 1 or 0
 r.SetTrackSendInfo_Value(src, 0, new_idx, "I_SENDMODE", sendmode)
 return new_idx
end

function CueBus.GetSendVolDb(src, dst)
 local idx = CueBus.FindSend(src, dst)
 if not idx then return 0.0 end
 local vol = r.GetTrackSendInfo_Value(src, 0, idx, "D_VOL")
 if vol <= 0 then return -60.0 end
 return 20.0 * math.log(vol, 10)
end

function CueBus.SetSendVolDb(src, dst, db)
 local idx = CueBus.GetOrCreateSend(src, dst)
 r.SetTrackSendInfo_Value(src, 0, idx, "D_VOL", 10.0 ^ (db / 20.0))
end

function CueBus.GetSendMute(src, dst)
 local idx = CueBus.FindSend(src, dst)
 if not idx then return false end
 return r.GetTrackSendInfo_Value(src, 0, idx, "B_MUTE") == 1
end

function CueBus.SetSendMute(src, dst, muted)
 local idx = CueBus.GetOrCreateSend(src, dst)
 r.SetTrackSendInfo_Value(src, 0, idx, "B_MUTE", muted and 1 or 0)
end

function CueBus.GetSendPan(src, dst)
 local idx = CueBus.FindSend(src, dst)
 if not idx then return 0.0 end
 return r.GetTrackSendInfo_Value(src, 0, idx, "D_PAN")
end

function CueBus.SetSendPan(src, dst, pan)
 local idx = CueBus.GetOrCreateSend(src, dst)
 r.SetTrackSendInfo_Value(src, 0, idx, "D_PAN", pan)
end

function CueBus.CopyFromMain(cue_track, project_tracks)
 r.Undo_BeginBlock()
 for _, guid in ipairs(project_tracks) do
  local track = r.BR_GetMediaTrackByGUID(0, guid)
  if track and track ~= cue_track then
   local vol = r.GetMediaTrackInfo_Value(track, "D_VOL")
   local idx = CueBus.GetOrCreateSend(track, cue_track)
   r.SetTrackSendInfo_Value(track, 0, idx, "D_VOL", vol)
  end
 end
 r.Undo_EndBlock("TK Mixer: Copy main mix to cue", -1)
end

local SendRecvBuilder = {}

function SendRecvBuilder.GetExistingSendDest(track)
 local set = {}
 local count = r.GetTrackNumSends(track, 0)
 for i = 0, count - 1 do
  local dst = r.GetTrackSendInfo_Value(track, 0, i, "P_DESTTRACK")
  if dst then set[r.GetTrackGUID(dst)] = true end
 end
 return set
end

function SendRecvBuilder.GetExistingReceiveSrc(track)
 local set = {}
 local count = r.GetTrackNumSends(track, -1)
 for i = 0, count - 1 do
  local src = r.GetTrackSendInfo_Value(track, -1, i, "P_SRCTRACK")
  if src then set[r.GetTrackGUID(src)] = true end
 end
 return set
end

function SendRecvBuilder.AddSend(src, dst)
 if not src or not dst or src == dst then return -1 end
 r.Undo_BeginBlock()
 local idx = r.CreateTrackSend(src, dst)
 if idx >= 0 then
  r.SetTrackSendInfo_Value(src, 0, idx, "I_SENDMODE", 0)
 end
 r.Undo_EndBlock("TK Mixer: Add send", -1)
 return idx
end

function SendRecvBuilder.AddReceive(this_track, other_track)
 if not this_track or not other_track or this_track == other_track then return -1 end
 r.Undo_BeginBlock()
 local idx = r.CreateTrackSend(other_track, this_track)
 if idx >= 0 then
  r.SetTrackSendInfo_Value(other_track, 0, idx, "I_SENDMODE", 0)
 end
 r.Undo_EndBlock("TK Mixer: Add receive", -1)
 return idx
end

function SendRecvBuilder.AddHardwareOut(track, channel, is_stereo)
 if not track then return -1 end
 r.Undo_BeginBlock()
 local idx = r.CreateTrackSend(track, nil)
 if idx >= 0 then
  local dstchan = channel
  if not is_stereo then
   dstchan = channel | 1024
  end
  r.SetTrackSendInfo_Value(track, 1, idx, "I_DSTCHAN", dstchan)
 end
 r.Undo_EndBlock("TK Mixer: Add hardware output", -1)
 return idx
end

function SendRecvBuilder.PromptNewTrackName(default_name)
 local ok, retval = r.GetUserInputs("New Track", 1, "Track name:,extrawidth=200", default_name or "")
 if not ok then return nil end
 retval = retval and retval:gsub("^%s+", ""):gsub("%s+$", "") or ""
 if retval == "" then return nil end
 return retval
end

function SendRecvBuilder.CreateNewTrackAtEnd(name, color)
 local idx = r.CountTracks(0)
 r.InsertTrackAtIndex(idx, true)
 local new_track = r.GetTrack(0, idx)
 if new_track and name then
  r.GetSetMediaTrackInfo_String(new_track, "P_NAME", name, true)
 end
 if new_track and color and color ~= 0 then
  r.SetTrackColor(new_track, color)
 end
 return new_track
end

function SendRecvBuilder.AddSendToNewTrack(src)
 if not src then return end
 local name = SendRecvBuilder.PromptNewTrackName("Send Dest")
 if not name then return end
 r.Undo_BeginBlock()
 local new_track = SendRecvBuilder.CreateNewTrackAtEnd(name)
 if new_track then
  local idx = r.CreateTrackSend(src, new_track)
  if idx >= 0 then
   r.SetTrackSendInfo_Value(src, 0, idx, "I_SENDMODE", 0)
  end
 end
 r.Undo_EndBlock("TK Mixer: Add send to new track", -1)
end

function SendRecvBuilder.AddReceiveFromNewTrack(this_track)
 if not this_track then return end
 local name = SendRecvBuilder.PromptNewTrackName("Receive Src")
 if not name then return end
 r.Undo_BeginBlock()
 local new_track = SendRecvBuilder.CreateNewTrackAtEnd(name)
 if new_track then
  local idx = r.CreateTrackSend(new_track, this_track)
  if idx >= 0 then
   r.SetTrackSendInfo_Value(new_track, 0, idx, "I_SENDMODE", 0)
  end
 end
 r.Undo_EndBlock("TK Mixer: Add receive from new track", -1)
end

function SendRecvBuilder.GetHardwareOutputs()
 local outs = r.GetNumAudioOutputs()
 local stereo = {}
 local mono = {}
 for i = 0, outs - 1 do
  local _, name = r.GetOutputChannelName(i)
  if not name or name == "" then name = "Output " .. (i + 1) end
  mono[#mono + 1] = { label = name, channel = i, is_stereo = false }
 end
 for i = 0, outs - 2, 2 do
  local _, n1 = r.GetOutputChannelName(i)
  local _, n2 = r.GetOutputChannelName(i + 1)
  if not n1 or n1 == "" then n1 = tostring(i + 1) end
  if not n2 or n2 == "" then n2 = tostring(i + 2) end
  stereo[#stereo + 1] = { label = n1 .. " / " .. n2, channel = i, is_stereo = true }
 end
 return stereo, mono
end

local function DrawSharedParamMenuItems(ctx, track, fx_index, param_idx)
 local request_unpin = false
 local cur_val = r.TrackFX_GetParam(track, fx_index, param_idx)
 if r.ImGui_MenuItem(ctx, "Reset") then
  local _, def = r.TrackFX_GetParamEx(track, fx_index, param_idx)
  r.TrackFX_SetParam(track, fx_index, param_idx, def or 0)
 end
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Learn (MIDI CC)") then
  r.TrackFX_SetParam(track, fx_index, param_idx, cur_val)
  r.Main_OnCommand(41144, 0)
 end
 if r.ImGui_MenuItem(ctx, "Modulate") then
  r.TrackFX_SetParam(track, fx_index, param_idx, cur_val)
  r.Main_OnCommand(41143, 0)
 end
 if r.ImGui_MenuItem(ctx, "Show Envelope") then
  local fx_env = r.GetFXEnvelope(track, fx_index, param_idx, true)
  if fx_env then r.TrackList_AdjustWindows(false) end
 end
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Unpin") then
  request_unpin = true
 end
 r.ImGui_Separator(ctx)
 if r.ImGui_MenuItem(ctx, "Open FX Chain") then
  r.TrackFX_Show(track, fx_index, 1)
 end
 if r.ImGui_MenuItem(ctx, "Open FX Window") then
  local hwnd = r.TrackFX_GetFloatingWindow(track, fx_index)
  r.TrackFX_Show(track, fx_index, hwnd and 2 or 3)
 end
 return request_unpin
end

local function DrawMixerSidebarParams(mixer_ctx, sidebar_width)
 local sel_for_top = r.GetSelectedTrack(0, 0) or r.GetMasterTrack(0)
 local btn_width_top = math.floor((sidebar_width - 20) / 2)

 if mixer_state.param_learn_active then
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), 0xAA4444FF)
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), 0xBB5555FF)
 else
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), 0x4A4A4AFF)
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), 0x5A5A5AFF)
 end
 if r.ImGui_Button(mixer_ctx, mixer_state.param_learn_active and "Learn.." or "Learn", btn_width_top, 0) then
  mixer_state.param_learn_active = not mixer_state.param_learn_active
  if mixer_state.param_learn_active then
   mixer_state.param_learn_last_check = nil
  end
 end
 r.ImGui_PopStyleColor(mixer_ctx, 2)
 if r.ImGui_IsItemHovered(mixer_ctx) then
  r.ImGui_SetTooltip(mixer_ctx, "Click to start learning.\nThen touch any FX parameter to pin it.")
 end

 r.ImGui_SameLine(mixer_ctx, 0, 4)

 if r.ImGui_Button(mixer_ctx, "Sync", btn_width_top, 0) then
  SyncEmbeddedParams(sel_for_top)
  SavePinnedParams()
 end
 if r.ImGui_IsItemHovered(mixer_ctx) then
  r.ImGui_SetTooltip(mixer_ctx, "Sync embedded TCP/MCP parameters for this track")
 end

 if mixer_state.param_learn_active then
  local retval, trackidx, fxidx, paramidx = r.GetLastTouchedFX()
  if retval then
   local current_check = trackidx .. "_" .. fxidx .. "_" .. paramidx
   if mixer_state.param_learn_last_check and current_check ~= mixer_state.param_learn_last_check then
    local learn_track
    if trackidx == 0 then
     learn_track = r.GetMasterTrack(0)
    else
     learn_track = r.GetTrack(0, trackidx - 1)
    end
    if learn_track then
     local learn_guid = r.GetTrackGUID(learn_track)
     local _, fx_name = r.TrackFX_GetFXName(learn_track, fxidx, "")
     local _, param_name = r.TrackFX_GetParamName(learn_track, fxidx, paramidx, "")
     local learn_track_num = trackidx == 0 and "M" or tostring(trackidx)
     local _, learn_track_name = r.GetTrackName(learn_track)
     local key = fxidx .. "_" .. paramidx

     if not simple_mixer_pinned_params[learn_guid] then
      simple_mixer_pinned_params[learn_guid] = {}
     end
     simple_mixer_pinned_params[learn_guid][key] = {
      track = learn_track,
      track_num = learn_track_num,
      track_name = learn_track_name,
      fxidx = fxidx,
      paramidx = paramidx,
      fx_name = fx_name,
      param_name = param_name,
      fx_guid = r.TrackFX_GetFXGUID(learn_track, fxidx)
     }
     SavePinnedParams()
     if r.SNM_AddTCPFXParm then
      r.SNM_AddTCPFXParm(learn_track, fxidx, paramidx)
      r.TrackList_AdjustWindows(false)
     end
     mixer_state.param_learn_active = false
    end
   end
   mixer_state.param_learn_last_check = current_check
  end

  r.ImGui_TextColored(mixer_ctx, 0xFF8888FF, "Touch a parameter...")
 end

 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Separator(mixer_ctx)
 r.ImGui_Spacing(mixer_ctx)

 if mixer_state.ltp_open == nil then mixer_state.ltp_open = true end
 local sel_for_ltp = r.GetSelectedTrack(0, 0) or r.GetMasterTrack(0)
 local ltp_bg_color = 0x3A3A3AFF
 local ltp_hover_color = 0x4A4A4AFF
 local ltp_active_color = 0x5A5A5AFF
 if mixer_state.last_touched_param and r.ValidatePtr(mixer_state.last_touched_param.track, "MediaTrack*") then
  local ltp_track_color = r.GetTrackColor(mixer_state.last_touched_param.track)
  if ltp_track_color ~= 0 then
   local rv, gv, bv = r.ColorFromNative(ltp_track_color)
   ltp_bg_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 0.8)
   ltp_hover_color = r.ImGui_ColorConvertDouble4ToU32(math.min(1, rv/255 + 0.1), math.min(1, gv/255 + 0.1), math.min(1, bv/255 + 0.1), 0.9)
   ltp_active_color = r.ImGui_ColorConvertDouble4ToU32(math.min(1, rv/255 + 0.2), math.min(1, gv/255 + 0.2), math.min(1, bv/255 + 0.2), 1.0)
  end
 end

 local ltp_draw_list = r.ImGui_GetWindowDrawList(mixer_ctx)
 r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), ltp_bg_color)
 r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), ltp_hover_color)
 r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonActive(), ltp_active_color)

 local ltp_header = "Last Touched"
 local ltp_text_w = r.ImGui_CalcTextSize(mixer_ctx, ltp_header)
 local ltp_btn_w = sidebar_width - 8
 local ltp_btn_h = 16
 if r.ImGui_Button(mixer_ctx, "##ltpheader", ltp_btn_w, ltp_btn_h) then
  mixer_state.ltp_open = not mixer_state.ltp_open
 end
 local ltp_btn_x, ltp_btn_y = r.ImGui_GetItemRectMin(mixer_ctx)
 local ltp_text_x = ltp_btn_x + (ltp_btn_w - ltp_text_w) / 2
 local ltp_text_y = ltp_btn_y + (ltp_btn_h - r.ImGui_GetTextLineHeight(mixer_ctx)) / 2
 r.ImGui_DrawList_AddText(ltp_draw_list, ltp_text_x, ltp_text_y, 0xFFFFFFFF, ltp_header)
 r.ImGui_PopStyleColor(mixer_ctx, 3)

 if mixer_state.ltp_open then
  local retval, trackidx, fxidx, paramidx = r.GetLastTouchedFX()
  if retval then
   local track
   if trackidx == 0 then
    track = r.GetMasterTrack(0)
   else
    track = r.GetTrack(0, trackidx - 1)
   end
   if track then
    local _, fx_name = r.TrackFX_GetFXName(track, fxidx, "")
    local _, param_name = r.TrackFX_GetParamName(track, fxidx, paramidx, "")
    local track_num_str = trackidx == 0 and "M" or tostring(trackidx)
    local _, t_name = r.GetTrackName(track)
    mixer_state.last_touched_param = {
     track = track, track_num = track_num_str, track_name = t_name,
     fxidx = fxidx, paramidx = paramidx, fx_name = fx_name, param_name = param_name
    }
   end
  end

  if mixer_state.last_touched_param then
   local ltp = mixer_state.last_touched_param
   local short_fx = ltp.fx_name:match("^[^%(]+") or ltp.fx_name
   if #short_fx > 18 then short_fx = short_fx:sub(1, 16) .. ".." end
   r.ImGui_Text(mixer_ctx, ltp.track_num .. ": " .. short_fx)
   local short_param = ltp.param_name
   if #short_param > 20 then short_param = short_param:sub(1, 18) .. ".." end
   r.ImGui_TextColored(mixer_ctx, 0xAAAAAAFF, short_param)
   if r.ValidatePtr(ltp.track, "MediaTrack*") then
    local param_val = r.TrackFX_GetParam(ltp.track, ltp.fxidx, ltp.paramidx)
    local _, formatted = r.TrackFX_GetFormattedParamValue(ltp.track, ltp.fxidx, ltp.paramidx, "")
    local pin_btn_w = 28
    r.ImGui_SetNextItemWidth(mixer_ctx, sidebar_width - 16 - pin_btn_w - 4)
    local changed, new_val = r.ImGui_SliderDouble(mixer_ctx, "##ltpslider", param_val, 0.0, 1.0, formatted)
    if changed then
     r.TrackFX_SetParam(ltp.track, ltp.fxidx, ltp.paramidx, new_val)
    end
    if r.ImGui_IsItemHovered(mixer_ctx) and r.ImGui_IsMouseClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
     r.ImGui_OpenPopup(mixer_ctx, "LTPContextMenu")
    end
    if r.ImGui_BeginPopup(mixer_ctx, "LTPContextMenu") then
     if r.ImGui_MenuItem(mixer_ctx, "Open FX Chain") then
      r.TrackFX_Show(ltp.track, ltp.fxidx, 1)
     end
     if r.ImGui_MenuItem(mixer_ctx, "Open FX Window") then
      r.TrackFX_Show(ltp.track, ltp.fxidx, 3)
     end
     r.ImGui_EndPopup(mixer_ctx)
    end
    r.ImGui_SameLine(mixer_ctx, 0, 4)
    if r.ImGui_Button(mixer_ctx, "Pin##ltppin", pin_btn_w, 0) then
     local pin_guid = r.GetTrackGUID(ltp.track)
     if not simple_mixer_pinned_params[pin_guid] then
      simple_mixer_pinned_params[pin_guid] = {}
     end
     local pin_key = ltp.fxidx .. "_" .. ltp.paramidx
     simple_mixer_pinned_params[pin_guid][pin_key] = {
      track = ltp.track,
      track_num = ltp.track_num,
      track_name = ltp.track_name,
      fxidx = ltp.fxidx,
      paramidx = ltp.paramidx,
      fx_name = ltp.fx_name,
      param_name = ltp.param_name
     }
     SavePinnedParams()
     if r.SNM_AddTCPFXParm then
      r.SNM_AddTCPFXParm(ltp.track, ltp.fxidx, ltp.paramidx)
      r.TrackList_AdjustWindows(false)
     end
     r.SetOnlyTrackSelected(ltp.track)
    end
    if r.ImGui_IsItemHovered(mixer_ctx) then
     r.ImGui_SetTooltip(mixer_ctx, "Pin this parameter")
    end
   end
  else
   r.ImGui_TextColored(mixer_ctx, 0x666666FF, "(Touch a parameter)")
  end
 end

 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Separator(mixer_ctx)
 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Text(mixer_ctx, "Pinned Parameters")
 r.ImGui_Spacing(mixer_ctx)
 local num_sel = r.CountSelectedTracks(0)
 if num_sel == 1 then
  local sel_track = r.GetSelectedTrack(0, 0)
  if sel_track then
   local track_guid = r.GetTrackGUID(sel_track)
   local _, track_name = r.GetTrackName(sel_track)
   r.ImGui_Text(mixer_ctx, "Track: " .. track_name)
   r.ImGui_Spacing(mixer_ctx)
   r.ImGui_Separator(mixer_ctx)
   r.ImGui_Spacing(mixer_ctx)
   local pinned = simple_mixer_pinned_params[track_guid]
   if pinned then
    local to_remove = nil
    for key, pp in pairs(pinned) do
     r.ImGui_PushID(mixer_ctx, key)
     local short_fx = pp.fx_name and pp.fx_name:match("^[^:]+:%s*(.+)$") or pp.fx_name or "?"
     if #short_fx > 12 then short_fx = short_fx:sub(1, 11) .. ".." end
     local short_param = pp.param_name or "?"
     if #short_param > 12 then short_param = short_param:sub(1, 11) .. ".." end
     r.ImGui_Text(mixer_ctx, short_fx)
     r.ImGui_Text(mixer_ctx, "  " .. short_param)
     local val = r.TrackFX_GetParam(sel_track, pp.fxidx, pp.paramidx)
     r.ImGui_SetNextItemWidth(mixer_ctx, sidebar_width - 32)
     local rv, new_val = r.ImGui_SliderDouble(mixer_ctx, "##param", val, 0.0, 1.0, "%.2f")
     if rv then
      r.TrackFX_SetParam(sel_track, pp.fxidx, pp.paramidx, new_val)
     end
     if r.ImGui_IsItemHovered(mixer_ctx) and r.ImGui_IsMouseClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
      r.ImGui_OpenPopup(mixer_ctx, "PinnedContextMenu")
     end
     if r.ImGui_BeginPopup(mixer_ctx, "PinnedContextMenu") then
      if DrawSharedParamMenuItems(mixer_ctx, sel_track, pp.fxidx, pp.paramidx) then
       to_remove = key
      end
      r.ImGui_EndPopup(mixer_ctx)
     end
     r.ImGui_SameLine(mixer_ctx)
     if r.ImGui_SmallButton(mixer_ctx, "X##remove") then
      to_remove = key
     end
     r.ImGui_Spacing(mixer_ctx)
     r.ImGui_PopID(mixer_ctx)
    end
    if to_remove then
     pinned[to_remove] = nil
     SavePinnedParams()
    end
   else
    r.ImGui_TextWrapped(mixer_ctx, "No pinned parameters.\nUse 'Learn' or 'Sync Embedded' to add.")
   end
  end
 else
  r.ImGui_TextWrapped(mixer_ctx, "Select a single track to manage parameters.")
 end
end

-- ---------------------------------------------------------------------------
-- Sidebar (1.5.0): same visual language as the Settings window - section
-- titles in small capitals with a chevron when they fold, real actions as
-- buttons, colours from the Settings window palette (always a dark one).
-- Three tabs: Track (selected track, tracks in the mixer, cue bus),
-- Show (what the channels show) and Presets (Looks Preset, Project
-- Snapshot and where this project's settings are stored).
-- ---------------------------------------------------------------------------

-- Dark palette for the sidebar: the Settings window's look (or the TK Theme
-- palette it follows), or Graphite when that look is a light one. With strip
-- style Theme: the colours of the loaded REAPER theme, light or dark
function MixerSidebarColors()
 if MixerThemeStyle() then return MixerThemePalette() end
 local S = MixerSettingsUI
 S.refresh()
 local c = S.c
 local p = c.panel or 0
 local lum = (0.299 * ((p >> 16) & 255) + 0.587 * ((p >> 8) & 255) + 0.114 * (p & 255)) / 255
 if lum > 0.5 then return S.THEMES[1].c end
 return c
end

function SidebarCol(rgb, alpha)
 return ((rgb or 0xFF00FF) << 8) | (alpha or 0xFF)
end

-- Section title in small capitals with a hairline after it. With a tip, a
-- small (?) sits at the end of the line and hovering the title explains it.
function DrawSidebarTitle(ctx, label, tip)
 local c = MixerSidebarColors()
 local w = math.max(1, (r.ImGui_GetContentRegionAvail(ctx)))
 local h = r.ImGui_GetTextLineHeight(ctx) + 4
 local x, y = r.ImGui_GetCursorScreenPos(ctx)
 r.ImGui_Dummy(ctx, w, h)
 local hovered = tip and r.ImGui_IsItemHovered(ctx)
 if hovered then r.ImGui_SetTooltip(ctx, tip) end
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local text = label:upper()
 r.ImGui_DrawList_AddText(dl, x, y + 2, SidebarCol(hovered and c.ink or c.soft), text)
 local tw = r.ImGui_CalcTextSize(ctx, text)
 local line_end = x + w
 if tip then
  local rad = math.floor(h / 2) - 1
  local qx, qy = x + w - rad - 1, y + h / 2
  local qc = SidebarCol(hovered and c.accent or c.dim)
  r.ImGui_DrawList_AddCircle(dl, qx, qy, rad, qc, 12, 1)
  local qw, qh = r.ImGui_CalcTextSize(ctx, "?")
  r.ImGui_DrawList_AddText(dl, qx - qw / 2, qy - qh / 2, qc, "?")
  line_end = qx - rad - 4
 end
 if x + tw + 10 < line_end then
  r.ImGui_DrawList_AddLine(dl, x + tw + 6, y + h / 2, line_end, y + h / 2, SidebarCol(c.raised), 1)
 end
end

-- Small icons for the sidebar's top row, drawn by hand like the Settings
-- window's icons (the mixer font may not have these glyphs)
function DrawSidebarIcon(dl, kind, cx, cy, col, on)
 local line = r.ImGui_DrawList_AddLine
 if kind == "hide" then
  for _, dx in ipairs({ -2, 2 }) do
   line(dl, cx + dx + 2, cy - 4, cx + dx - 2, cy, col, 1.5)
   line(dl, cx + dx - 2, cy, cx + dx + 2, cy + 4, col, 1.5)
  end
 elseif kind == "pin" then
  if on then r.ImGui_DrawList_AddCircleFilled(dl, cx, cy - 2, 3.5, col, 12)
  else r.ImGui_DrawList_AddCircle(dl, cx, cy - 2, 3.5, col, 12, 1.4) end
  line(dl, cx, cy + 1.5, cx, cy + 6, col, 1.5)
 elseif kind == "gear" then
  for i = 0, 7 do
   local a = i * math.pi / 4
   line(dl, cx + math.cos(a) * 3.5, cy + math.sin(a) * 3.5, cx + math.cos(a) * 6, cy + math.sin(a) * 6, col, 2)
  end
  r.ImGui_DrawList_AddCircle(dl, cx, cy, 3.6, col, 12, 1.6)
 elseif kind == "dock" then
  r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 5, cx + 6, cy + 5, col, 1, 0, 1.3)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 6, cy + 1, cx + 6, cy + 5, col, 1)
 elseif kind == "undock" then
  r.ImGui_DrawList_AddRect(dl, cx - 6, cy - 2, cx + 3, cy + 5, col, 1, 0, 1.3)
  r.ImGui_DrawList_AddRectFilled(dl, cx - 3, cy - 5, cx + 6, cy + 2, col, 1)
 elseif kind == "close" then
  local s = 4.5
  line(dl, cx - s, cy - s, cx + s, cy + s, col, 1.6)
  line(dl, cx - s, cy + s, cx + s, cy - s, col, 1.6)
 end
end

-- Quiet explanation text, wrapped to the sidebar width
function DrawSidebarHint(ctx, text)
 local c = MixerSidebarColors()
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(c.dim))
 r.ImGui_PushTextWrapPos(ctx, 0)
 r.ImGui_TextWrapped(ctx, text)
 r.ImGui_PopTextWrapPos(ctx)
 r.ImGui_PopStyleColor(ctx)
end

-- Folding section title: chevron, small capitals, hairline. Click folds it.
function DrawSectionHeader(ctx, label, setting_key, sidebar_width)
 if settings[setting_key] == nil then settings[setting_key] = true end
 local is_open = settings[setting_key]
 local c = MixerSidebarColors()
 local w = math.max(1, (r.ImGui_GetContentRegionAvail(ctx)))
 local h = r.ImGui_GetTextLineHeight(ctx) + 6
 local x, y = r.ImGui_GetCursorScreenPos(ctx)
 if r.ImGui_InvisibleButton(ctx, "##sectionheader_" .. setting_key, w, h) then
  settings[setting_key] = not is_open
  is_open = settings[setting_key]
  SaveMixerSettings()
 end
 local hovered = r.ImGui_IsItemHovered(ctx)
 local dl = r.ImGui_GetWindowDrawList(ctx)
 if hovered then
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, SidebarCol(c.raised, 0x80), 3)
 end
 local tc = SidebarCol(hovered and c.ink or c.soft)
 local cx, cy = x + 6, y + h / 2
 if is_open then
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - 3.5, cy - 2, cx + 3.5, cy - 2, cx, cy + 2.5, tc)
 else
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - 2, cy - 3.5, cx - 2, cy + 3.5, cx + 2.5, cy, tc)
 end
 local text = label:upper()
 r.ImGui_DrawList_AddText(dl, x + 14, y + 3, tc, text)
 local tw = r.ImGui_CalcTextSize(ctx, text)
 if x + 14 + tw + 8 < x + w then
  r.ImGui_DrawList_AddLine(dl, x + 14 + tw + 6, cy, x + w, cy, SidebarCol(c.raised), 1)
 end
 return is_open
end

-- Popups, menus, dropdown lists and tooltips of the mixer window in the
-- sidebar palette. The mixer has many popups (right-click menus on strips,
-- sends, FX slots, dividers...); instead of styling each one, this script's
-- popup calls push the palette while mixer_state.popup_palette is on. That
-- flag is on only while the mixer window is drawn; the Settings window and
-- the Instrument Rack (its own module and theme) are not touched.
do
 local function pal() return MixerSidebarColors(), MixerSettingsUI.mix end

 -- read when the popup window begins: background, border, padding, rounding
 local function push_window(ctx)
  local p = pal()
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(), SidebarCol(p.base))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), SidebarCol(p.raised))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupBorderSize(), 1)
  return 2, 3
 end

 -- used by what is drawn inside the popup
 local function push_content(ctx)
  local p, mix = pal()
  local cols = {
   { r.ImGui_Col_Text(), p.text }, { r.ImGui_Col_TextDisabled(), p.soft },
   { r.ImGui_Col_Header(), mix(p.base, p.accent, 0.35) }, { r.ImGui_Col_HeaderHovered(), mix(p.base, p.accent, 0.45) },
   { r.ImGui_Col_HeaderActive(), mix(p.base, p.accent, 0.6) },
   { r.ImGui_Col_Separator(), p.raised },
   { r.ImGui_Col_FrameBg(), p.glass }, { r.ImGui_Col_FrameBgHovered(), mix(p.glass, p.ink, 0.08) },
   { r.ImGui_Col_FrameBgActive(), mix(p.glass, p.ink, 0.14) },
   { r.ImGui_Col_Button(), p.raised }, { r.ImGui_Col_ButtonHovered(), mix(p.raised, p.ink, 0.15) },
   { r.ImGui_Col_ButtonActive(), mix(p.raised, p.accent, 0.4) },
   { r.ImGui_Col_CheckMark(), p.accent }, { r.ImGui_Col_SliderGrab(), p.accent },
   { r.ImGui_Col_SliderGrabActive(), mix(p.accent, p.ink, 0.25) },
   { r.ImGui_Col_TextSelectedBg(), mix(p.panel, p.accent, 0.45) },
  }
  for _, c in ipairs(cols) do r.ImGui_PushStyleColor(ctx, c[1], SidebarCol(c[2])) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), 4)
  return #cols, 2
 end

 -- one entry per open popup: { window colours, window vars, content colours,
 -- content vars }. ImGui wants what was pushed inside the popup popped before
 -- its End, and what was pushed before its Begin popped after its End.
 local stack = {}

 local function wrap_begin(name, end_name)
  local orig_begin, orig_end = reaper[name], reaper[end_name]
  if not orig_begin or not orig_end then return end
  r[name] = function(ctx, ...)
   local wc, wv = 0, 0
   if mixer_state.popup_palette then wc, wv = push_window(ctx) end
   local res = table.pack(orig_begin(ctx, ...))
   if res[1] then
    local cc, cv = 0, 0
    if wc > 0 then cc, cv = push_content(ctx) end
    stack[#stack + 1] = { wc, wv, cc, cv }
   else
    if wc > 0 then r.ImGui_PopStyleColor(ctx, wc) end
    if wv > 0 then r.ImGui_PopStyleVar(ctx, wv) end
   end
   return table.unpack(res, 1, res.n)
  end
  if rawget(r, end_name) == nil then
   r[end_name] = function(ctx)
    local e = table.remove(stack) or { 0, 0, 0, 0 }
    if e[3] > 0 then r.ImGui_PopStyleColor(ctx, e[3]) end
    if e[4] > 0 then r.ImGui_PopStyleVar(ctx, e[4]) end
    orig_end(ctx)
    if e[1] > 0 then r.ImGui_PopStyleColor(ctx, e[1]) end
    if e[2] > 0 then r.ImGui_PopStyleVar(ctx, e[2]) end
   end
  end
 end
 for _, name in ipairs({ "ImGui_BeginPopup", "ImGui_BeginPopupContextItem", "ImGui_BeginPopupContextWindow",
  "ImGui_BeginPopupContextVoid", "ImGui_BeginPopupModal" }) do
  wrap_begin(name, "ImGui_EndPopup")
 end
 wrap_begin("ImGui_BeginCombo", "ImGui_EndCombo")

 local orig_tip = reaper.ImGui_SetTooltip
 if orig_tip then
  r.ImGui_SetTooltip = function(ctx, text)
   if not mixer_state.popup_palette then return orig_tip(ctx, text) end
   local p = pal()
   local nc, nv = push_window(ctx)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.text))
   orig_tip(ctx, text)
   r.ImGui_PopStyleColor(ctx, nc + 1)
   r.ImGui_PopStyleVar(ctx, nv)
  end
 end
end

-- ---------------------------------------------------------------- Strip style Theme
-- The Modern strip in the colours of the REAPER theme that is loaded. A theme
-- has only a few colours a mixer can use, and often leaves some at the value
-- of the theme it was made from (dark text for a light name bar, for example),
-- so only the hue is taken over: the mixer background comes from the theme as
-- it is, text and greys are then set to a fixed contrast with it, and a meter
-- colour that would not show is replaced.

do
local BG = { "col_mixerbg", "col_tracklistbg", "col_main_bg2" }
local TEXT = { "col_main_text2", "col_main_text", "col_tcp_text", "col_tcp_textsel" }
local ACCENT = { "col_seltrack", "mcp_fx_normal", "col_tl_bgsel", "docker_selface", "col_vubot", "mcp_sends_normal" }
local OTHER = { "col_vubot", "col_vumid", "col_vuclip", "mcp_fx_normal", "mcp_fx_bypassed", "mcp_fx_offlined" }
local mix = function(a, b, t) return MixerSettingsUI.mix(a, b, t) end

local function theme_color(key)
 local v = r.GetThemeColor and r.GetThemeColor(key, 0) or -1
 if not v or v < 0 then return nil end
 local r8, g8, b8 = r.ColorFromNative(v & 0xFFFFFF)
 return (r8 << 16) | (g8 << 8) | b8
end

local function luminance(c)
 local function lin(v)
  v = v / 255
  return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
 end
 return 0.2126 * lin((c >> 16) & 255) + 0.7152 * lin((c >> 8) & 255) + 0.0722 * lin(c & 255)
end

local function contrast(a, b)
 local la, lb = luminance(a), luminance(b)
 if la < lb then la, lb = lb, la end
 return (la + 0.05) / (lb + 0.05)
end

local function saturation(c)
 local r8, g8, b8 = (c >> 16) & 255, (c >> 8) & 255, c & 255
 local hi = math.max(r8, g8, b8)
 return hi == 0 and 0 or (hi - math.min(r8, g8, b8)) / hi
end

-- black or white, whichever reads best on c
local function on(c) return contrast(0xFFFFFF, c) >= contrast(0x101010, c) and 0xFFFFFF or 0x101010 end

-- the first step from a to b that has this contrast with bg (b when none has)
local function reach(a, b, bg, want)
 for i = 0, 20 do
  local c = mix(a, b, i / 20)
  if contrast(c, bg) >= want then return c end
 end
 return b
end

-- colours: { key = rgb } as the theme gives them (missing ones left out)
function MixerThemeBuild(colours)
 local function first(keys, ok)
  for _, k in ipairs(keys) do
   local c = colours[k]
   if c and (not ok or ok(c)) then return c end
  end
 end
 local bg = first(BG) or 0x1E1E1E
 local far = on(bg)
 local light = far ~= 0xFFFFFF
 local room = contrast(far, bg) -- the most contrast this background can give

 -- the theme's text colour that reads best here, for its hue
 local hue = far
 local best = 0
 for _, k in ipairs(TEXT) do
  local c = colours[k]
  if c and contrast(c, bg) > best and (luminance(c) > luminance(bg)) == not light then
   hue, best = c, contrast(c, bg)
  end
 end
 local ink = reach(hue, far, bg, math.min(9, room))
 local text = reach(hue, far, bg, math.min(6.5, room * 0.85))
 local p = {
  panel = bg, light = light, ink = ink, text = text,
  soft = reach(bg, ink, bg, math.min(4.5, room * 0.65)),
  dim = reach(bg, ink, bg, math.min(2.4, room * 0.4)),
  glass = mix(bg, ink, 0.05),
  raised = mix(bg, ink, 0.14),
  -- wells (fader groove, meter, knob track): darker than the strip, or a
  -- little lighter on a strip that is almost black
  base = luminance(bg) < 0.0115 and mix(bg, ink, 0.09) or mix(bg, 0x000000, light and 0.16 or 0.3),
 }
 p.accent = first(ACCENT, function(c) return saturation(c) > 0.35 and contrast(c, bg) >= 1.8 end)
  or (contrast(0x4A90D9, bg) >= 1.8 and 0x4A90D9 or reach(0x4A90D9, far, bg, 1.8))

 local function shows(c, against, default)
  return c and saturation(c) > 0.2 and contrast(c, against) >= 1.6 and c or default
 end
 -- the low colour also marks what is on (monitor icon, module dots), on the strip itself
 p.meter_low = reach(shows(colours.col_vubot, p.base, shows(p.accent, p.base, 0x3FBF6F)), far, light and p.base or bg, math.min(2.2, room))
 p.meter_mid = reach(shows(colours.col_vumid, p.base, p.meter_low), far, p.base, 2.2)
 p.meter_clip = reach(shows(colours.col_vuclip, p.base, 0xE05A4F), far, p.base, 2.2)
 local dr, dg, db = (p.meter_clip >> 16) & 255, (p.meter_clip >> 8) & 255, p.meter_clip & 255
 p.danger = reach(dr > dg * 1.5 and dr > db * 1.3 and p.meter_clip or 0xE04848, far, bg, 2)
 p.warn = 0xE89A3A
 p.on_accent, p.on_warn, p.on_danger = on(p.accent), on(p.warn), on(p.danger)

 -- FX slots and sends: a tint on the raised grey, text that reads on all of them
 local function tint(c, t) return mix(p.raised, c, t) end
 local byp, off = colours.mcp_fx_bypassed, colours.mcp_fx_offlined
 p.fx_bypass = tint(byp and saturation(byp) > 0.25 and byp or p.warn, 0.3)
 p.fx_offline = tint(off and saturation(off) > 0.25 and off or p.danger, 0.3)
 p.send, p.receive = tint(0x5FA050, 0.22), tint(0x5080C0, 0.22)
 local fx = colours.mcp_fx_normal
 if not fx or (luminance(fx) > luminance(p.raised)) == light then fx = text end -- the wrong side: dark on dark
 p.fx_text = reach(fx, far, p.raised, math.min(5, contrast(far, p.raised)))
 return p
end

-- Modern and Theme: the background of a whole strip in the track colour, or nil.
-- A colour the grey text would not read on goes darker (dark look) or lighter
-- (light look) and keeps its hue, so every strength stays readable
local strip_tints, strip_texts = {}, {}
function MixerStripTint(track)
 if not settings.simple_mixer_strip_track_color or not track or not MixerModern() then return nil end
 local native = r.GetTrackColor(track)
 if not native or native == 0 then return nil end
 local r8, g8, b8 = r.ColorFromNative(native)
 local bg = ((settings.simple_mixer_window_bg_color or 0x1E1E1EFF) >> 8) & 0xFFFFFF
 local soft = (MixerModernColors().soft >> 8) & 0xFFFFFF
 local k = math.max(0.05, math.min(1, settings.simple_mixer_strip_track_color_strength or 0.35))
 if strip_tints.bg ~= bg or strip_tints.soft ~= soft or strip_tints.k ~= k then strip_tints, strip_texts = { bg = bg, soft = soft, k = k }, {} end
 local col = (r8 << 16) | (g8 << 8) | b8
 local fill = strip_tints[col]
 if not fill then
  local far = luminance(soft) > luminance(bg) and 0x000000 or 0xFFFFFF
  fill = (reach(mix(bg, col, k), far, soft, math.min(3.4, contrast(soft, bg) * 0.8)) << 8) | 0xFF
  strip_tints[col] = fill
 end
 return fill
end

-- a small text colour (0xRRGGBBAA) that has to read on the strip being drawn
function MixerStripReads(c)
 local fill = mixer_state.strip_fill
 if not fill then return c end
 local key = fill << 32 | c
 local got = strip_texts[key]
 if not got then
  local bg = fill >> 8
  got = reach(c >> 8, on(bg), bg, 3) << 8 | c & 0xFF
  strip_texts[key] = got
 end
 return got
end

function MixerThemeStyle()
 return settings.simple_mixer_strip_style == "theme"
end

-- Looks at the theme's colours once a second and when another theme is
-- loaded, so a change in REAPER's theme editor shows up too
function MixerThemePalette()
 local now = r.time_precise()
 local file = r.GetLastColorThemeFile and r.GetLastColorThemeFile() or ""
 local st = mixer_state.theme_pal
 if st and st.file == file and now - st.at < 1 and now >= st.at then return st.pal end
 local colours, sig = {}, {}
 for _, keys in ipairs({ BG, TEXT, ACCENT, OTHER }) do
  for _, k in ipairs(keys) do
   local c = theme_color(k)
   colours[k] = c
   sig[#sig + 1] = c or -1
  end
 end
 sig = table.concat(sig, ",")
 if st and st.sig == sig then
  st.file, st.at = file, now
  return st.pal
 end
 st = { file = file, at = now, sig = sig, pal = MixerThemeBuild(colours) }
 mixer_state.theme_pal = st
 return st.pal
end

-- Fader cap, groove and meter of the loaded theme (mixer_theme_images.lua).
-- Returns nil, or { thumb, groove, meter } with only the parts the theme has
function MixerThemeImages()
 if settings.simple_mixer_theme_images == false then return nil end
 local st = MixerThemeFiles()
 if st and not st.face then
  st.face = true
  local ok, got = pcall(MixerThemeReader.load, st.src)
  if ok then
   st.meter = got.meter
   for _, k in ipairs({ "thumb", "groove" }) do st[k] = MixerThemeKeep(got[k]) end
  end
 end
 return st
end

-- the theme file and its signature, looked at every 3 seconds; a new table when the
-- theme is another one or has changed
function MixerThemeFiles()
 if not MixerThemeStyle() then return nil end
 local now = r.time_precise()
 local file = r.GetLastColorThemeFile and r.GetLastColorThemeFile() or ""
 local st = mixer_state.theme_img
 if st and st.file == file and now - st.at < 3 and now >= st.at then return st end
 if MixerThemeReader == nil then
  local ok, reader = pcall(dofile, script_path .. "mixer_theme_images.lua")
  MixerThemeReader = ok and reader or false
 end
 if not MixerThemeReader then return nil end
 local src = MixerThemeReader.source(file)
 local sig = MixerThemeReader.signature(src)
 if st and st.file == file and st.sig == sig then
  st.at = now
  return st
 end
 if st then
  for _, k in ipairs({ "thumb", "groove", "btn" }) do
   if st[k] then pcall(r.ImGui_Detach, ctx, st[k].img) end
  end
 end
 st = { file = file, at = now, sig = sig, src = src }
 mixer_state.theme_img = st
 return st
end

-- turns part.png into an image that stays; nil when that fails
function MixerThemeKeep(part)
 if not part or not r.ImGui_CreateImageFromMem then return nil end
 local ok, img = pcall(r.ImGui_CreateImageFromMem, part.png)
 if not ok or not img or not pcall(r.ImGui_Attach, ctx, img) then return nil end
 part.img, part.png = img, nil
 return part
end

-- The theme's track buttons, or nil. Reading them takes some tenths of a second, so
-- it is done in steps of some 20 ms, one per frame; until then the mixer draws its own.
-- R, M and S come from the theme together or not at all: two kinds beside each
-- other look like a mistake
function MixerThemeButtons()
 if settings.simple_mixer_theme_buttons == false then return nil end
 local st = MixerThemeFiles()
 if not st then return nil end
 if st.btn == nil then
  local frame = r.ImGui_GetFrameCount(ctx)
  if st.btn_frame == frame then return nil end
  st.btn_frame = frame
  st.job = st.job or coroutine.create(MixerThemeReader.buttons)
  local stop = r.time_precise() + 0.02
  local ok, got
  repeat ok, got = coroutine.resume(st.job, st.src) until coroutine.status(st.job) == "dead" or r.time_precise() >= stop
  if coroutine.status(st.job) ~= "dead" then return nil end
  st.job = nil
  got = ok and MixerThemeKeep(got) or false
  if got then
   if not (got.rec and got.mute and got.solo) then got.rec, got.mute, got.solo = nil, nil, nil end
   got.row = 0 -- the height the small buttons want
   local small, n = { "phase", "monitor", "routing", "envelope", "power" }, 0
   for _, k in ipairs(small) do
    n = n + (got[k] and 1 or 0)
    for _, q in pairs(got[k] or {}) do got.row = math.max(got.row, q.bh) end
   end
   -- one or two between the mixer's own symbols look lost
   if n < 3 then
    got.row = 0
    for _, k in ipairs(small) do got[k] = nil end
   end
  end
  st.btn = got
 end
 return st.btn or nil
end

-- height of the row with the small buttons. Theme images are made for some 20 pixels
function MixerTrackButtonsHeight()
 local h = settings.simple_mixer_track_buttons_height or 16
 local b = MixerThemeButtons()
 return b and math.max(h, math.min(b.row, 22)) or h
end

-- one theme button in the middle of x, y, w, h. frame: 1 normal, 2 mouse over, 3 pressed.
-- Never made larger; stretch: the parts beside the symbol are made wider
function MixerThemeButton(ctx, dl, b, q, x, y, w, h, frame, stretch)
 local k = math.min(1, w / q.bw, h / q.bh)
 local top = math.floor(y + (h - q.bh * k) * 0.5 + 0.5) - q.oy * k
 local bottom = top + q.h * k
 local from = q.x + (frame - 1) * q.dx
 local v1, v2 = q.y / b.h, (q.y + q.h) / b.h
 local tint = r.ImGui_GetColorEx(ctx, 0xFFFFFFFF) -- dimmed on a locked strip
 local function piece(x1, x2, c1, c2)
  if x2 > x1 then r.ImGui_DrawList_AddImage(dl, b.img, x1, top, x2, bottom, (from + c1) / b.w, v1, (from + c2) / b.w, v2, tint) end
 end
 if stretch and q.a and w > q.bw * k + 1 then
  local mid = (q.b - q.a - 1) * k
  local x1 = x + (q.a + 1 - q.ox) * k
  local x4 = x + w - (q.a + 1 - q.ox) * k
  local x2 = math.floor(x + (w - mid) * 0.5 + 0.5)
  piece(x - q.ox * k, x1, 0, q.a + 1)
  piece(x1, x2, q.a + 0.5, q.a + 0.5)
  piece(x2, x2 + mid, q.a + 1, q.b)
  piece(x2 + mid, x4, q.b + 0.5, q.b + 0.5)
  piece(x4, x + w + (q.w - q.ox - q.bw) * k, q.b, q.w)
 else
  local left = math.floor(x + (w - q.bw * k) * 0.5 + 0.5) - q.ox * k
  piece(left, left + q.w * k, 0, q.w)
 end
end

-- a small button (phase, monitor, routing, envelope, power) from the theme, in the
-- state-th state. false: the caller draws its own symbol
function MixerThemeIcon(ctx, dl, kind, x, y, w, h, state)
 local b = MixerThemeButtons()
 if not b then return false end
 local over = r.ImGui_IsWindowHovered(ctx) and r.ImGui_IsMouseHoveringRect(ctx, x, y, x + w, y + h)
 local q = b[kind]
 q = q and (q[state] or q[1])
 if not q then
  -- the row has no hover colour of its own then (MixerModernIconRowPush)
  if over then r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, MixerModernColors().raised, 2) end
  return false
 end
 MixerThemeButton(ctx, dl, b, q, x, y, w, h, over and (r.ImGui_IsMouseDown(ctx, 0) and 3 or 2) or 1)
 return true
end

local function range_colour(rows, from, to)
 local r8, g8, b8, a8, n = 0, 0, 0, 0, 0
 for y = from, to do
  local c = rows[y]
  local a = c & 255
  r8, g8, b8, a8, n = r8 + (c >> 24) * a, g8 + (c >> 16 & 255) * a, b8 + (c >> 8 & 255) * a, a8 + a, n + 1
 end
 if a8 == 0 then return 0, 0 end
 return (r8 // a8) << 16 | (g8 // a8) << 8 | b8 // a8, a8 / n / 255
end

-- The theme's meter as n colours from bottom to top, on this mixer's -60 to +6 dB:
-- { [1..n] = lit, well_top, well_bottom }. nil: no meter image, or one that would not show
function MixerThemeMeter(n)
 local st = MixerThemeImages()
 local m = st and st.meter
 if not m then return nil end
 local pal = MixerThemePalette()
 if st.meter_pal ~= pal then st.meter_pal, st.meter_n = pal, {} end
 local t = st.meter_n[n]
 if t ~= nil then return t or nil end
 local function config(key, default)
  local ok, v = false, nil
  if r.get_config_var_string then ok, v = r.get_config_var_string(key) end
  return ok and tonumber(v) or default
 end
 local top, floor = config("vumaxvol", 6), config("vuminvol", -62)
 if top - floor < 10 then top, floor = 6, -62 end
 local function row(db) return math.max(1, math.min(m.h, 1 + math.floor((top - db) / (top - floor) * m.h))) end
 local well = {}
 for i, y in ipairs({ row(6), row(-60) }) do
  local c, a = range_colour(m.off, y, y)
  -- a theme without a well of its own (see-through): the mixer's
  well[i] = a < 0.1 and pal.base or mix(pal.panel, c, a)
 end
 t = { well_top = SidebarCol(well[1]), well_bottom = SidebarCol(well[2]) }
 local shown = 0
 for i = 1, n do
  local y1, y2 = row(-60 + 66 * i / n), row(-60 + 66 * (i - 1) / n)
  local c, a = range_colour(m.on, y1, math.max(y1, y2 - 1))
  local behind = mix(well[2], well[1], (i - 0.5) / n)
  c = mix(behind, c, a)
  if contrast(c, behind) >= 1.35 then shown = shown + 1 end
  t[i] = SidebarCol(c)
 end
 if shown < n * 0.6 then t = false end
 st.meter_n[n] = t
 return t or nil
end

-- size of the theme's cap on a fader this wide with this much travel (without its shadow)
function MixerThemeCapSize(width, travel)
 local st = MixerThemeImages()
 local th = st and st.thumb
 if not th then return nil end
 local k = math.max(0.5, math.min(2.5, settings.simple_mixer_fader_handle_scale or 1.0))
 k = math.min(k, width * 0.9 / th.bw, math.max(10, travel * 0.4) / th.bh)
 return th.bw * k, th.bh * k, k, th
end

-- false when the theme has no cap: the caller draws its own
function MixerThemeCap(dl, cx, cy, width, travel)
 local w, h, k, th = MixerThemeCapSize(width, travel)
 if not w then return false end
 -- on whole pixels: at its own size the picture stays sharp
 local x = math.floor(cx - w * 0.5 + 0.5) - th.x * k
 local y = math.floor(cy - h * 0.5 + 0.5) - th.y * k
 r.ImGui_DrawList_AddImage(dl, th.img, x, y, x + th.w * k, y + th.h * k, 0, 0, 1, 1, 0xFFFFFFFF)
 return true
end

-- the groove, its ends at their own size and the middle stretched. The part below
-- the cap gets the track colour (fill), as in Modern; nil: none
function MixerThemeGroove(dl, cx, top, bottom, knob_y, fill)
 local st = MixerThemeImages()
 local g = st and st.groove
 if not g then return false end
 local x = math.floor(cx - g.w * 0.5 + 0.5)
 local x2, len = x + g.w, bottom - top
 local a, b = g.top, g.bottom
 if a + b > len then a, b = len * a / (a + b), len * b / (a + b) end
 local function piece(y1, y2, v1, v2)
  if y2 > y1 then r.ImGui_DrawList_AddImage(dl, g.img, x, y1, x2, y2, 0, v1 / g.h, 1, v2 / g.h, 0xFFFFFFFF) end
 end
 piece(top, top + a, 0, g.top)
 -- half a pixel in, or the ends would bleed into the stretched part
 piece(top + a, bottom - b, g.top + 0.5, g.h - g.bottom - 0.5)
 piece(bottom - b, bottom, g.h - g.bottom, g.h)
 if fill and knob_y < bottom then
  local fw = g.w <= 4 and math.max(2, g.w) or 3
  local fx = math.floor(cx - fw * 0.5 + 0.5)
  r.ImGui_DrawList_AddRectFilled(dl, fx, math.max(top, knob_y), fx + fw, bottom, fill, 1)
 end
 return true
end

-- ImGui's own colours (text without a colour of its own, hover, the popups of
-- the separate master window) for the whole mixer window. ImGui starts out
-- white on dark, which does not read on a light theme. Returns how many to pop
function MixerThemeWindowPush(ctx)
 if not MixerThemeStyle() then return 0 end
 local p = MixerThemePalette()
 local cols = {
  { r.ImGui_Col_Text(), p.text }, { r.ImGui_Col_TextDisabled(), p.soft }, { r.ImGui_Col_PopupBg(), p.base },
  { r.ImGui_Col_Button(), p.raised }, { r.ImGui_Col_ButtonHovered(), mix(p.raised, p.ink, 0.15) },
  { r.ImGui_Col_ButtonActive(), mix(p.raised, p.accent, 0.4) },
  { r.ImGui_Col_FrameBg(), p.glass }, { r.ImGui_Col_FrameBgHovered(), mix(p.glass, p.ink, 0.08) },
  { r.ImGui_Col_FrameBgActive(), mix(p.glass, p.ink, 0.14) },
  { r.ImGui_Col_Header(), mix(p.panel, p.accent, 0.35) }, { r.ImGui_Col_HeaderHovered(), mix(p.panel, p.accent, 0.45) },
  { r.ImGui_Col_HeaderActive(), mix(p.panel, p.accent, 0.6) }, { r.ImGui_Col_Separator(), p.raised },
  { r.ImGui_Col_CheckMark(), p.accent }, { r.ImGui_Col_SliderGrab(), p.accent },
  { r.ImGui_Col_SliderGrabActive(), mix(p.accent, p.ink, 0.25) },
  { r.ImGui_Col_ScrollbarBg(), p.panel }, { r.ImGui_Col_ScrollbarGrab(), p.dim },
  { r.ImGui_Col_ScrollbarGrabHovered(), p.soft }, { r.ImGui_Col_ScrollbarGrabActive(), p.text },
 }
 for _, c in ipairs(cols) do r.ImGui_PushStyleColor(ctx, c[1], SidebarCol(c[2])) end
 return #cols
end

-- settings the Theme style sets itself, besides the greys and the accent
function MixerThemeOwnKeys(p)
 local C = SidebarCol
 local far = p.light and 0x101010 or 0xFFFFFF
 -- the EQ bands keep their own colours, only shifted when they would fade away
 local function band(k)
  local c = settings[k] or MIXER_SETTINGS_DEFAULTS[k]
  return c and (C(reach(c >> 8, far, p.glass, 2.8)) & 0xFFFFFF00 | c & 0xFF)
 end
 return {
  simple_mixer_eq_lf_color = band("simple_mixer_eq_lf_color"),
  simple_mixer_eq_lmf_color = band("simple_mixer_eq_lmf_color"),
  simple_mixer_eq_hmf_color = band("simple_mixer_eq_hmf_color"),
  simple_mixer_eq_hf_color = band("simple_mixer_eq_hf_color"),
  -- the Instrument Rack has a (dark) theme of its own: no light panel behind it
  simple_mixer_rack_bg_color = p.light and settings.simple_mixer_rack_bg_color or nil,
  simple_mixer_modern_meter_low_color = C(p.meter_low),
  simple_mixer_modern_meter_mid_color = C(p.meter_mid),
  simple_mixer_modern_meter_clip_color = C(p.meter_clip),
  simple_mixer_modern_meter_hold_color = C(p.ink),
  simple_mixer_fx_slot_active_color = C(p.raised),
  simple_mixer_fx_slot_bypass_color = C(p.fx_bypass),
  simple_mixer_fx_slot_offline_color = C(p.fx_offline),
  simple_mixer_fx_slot_text_color = C(p.fx_text),
  simple_mixer_sendrecv_send_color = C(p.send),
  simple_mixer_sendrecv_receive_color = C(p.receive),
 }
end

-- the grey ladder of the default look on the theme's colours: dark to light
-- on a dark theme, light to dark on a light one
function MixerThemeStops(p)
 return { { 0, p.base }, { 0x16, p.base }, { 0x1E, p.panel }, { 0x26, p.glass }, { 0x40, p.raised },
  { 0x6E, p.dim }, { 0x9A, p.soft }, { 0xD6, p.text }, { 0xFF, p.ink } }
end
end

-- ---------------------------------------------------------------- Mixer colours from the palette
-- Option "Use the Settings look" (simple_mixer_follow_palette): the channel
-- strips take their greys from the palette of the Settings window (or the
-- loaded TK Theme). Each grey moves to the palette colour at the same
-- brightness, so the strips keep their contrast but get the palette's tint;
-- real colours (meters, mute/solo, track colours, curves) stay as they are,
-- and the selection, master fader and folder borders use the accent colour.
-- The user's own colours are never changed: while the mixer windows are
-- drawn, the colour settings hold palette colours; before Settings is drawn
-- (and in everything that writes settings to disk) the own colours are back.

do
MIXER_PALETTE_ACCENT_KEYS = {
 simple_mixer_selection_color = true,
 simple_mixer_master_fader_color = true,
 simple_mixer_folder_border_color = true,
}

function MixerIsColorKey(k, v)
 if math.type(v) ~= "integer" or type(k) ~= "string" or not k:find("^simple_mixer_") then return false end
 if k:find("custom") then return false end -- divider colours the user picked on purpose
 if k:find("_color$") then return true end
 local suffix = k:match("_color_(%a+)$")
 return suffix == "open" or suffix == "closed" or suffix == "clip" or suffix == "high"
  or suffix == "mid" or suffix == "normal" or suffix == "above" or suffix == "below"
end

-- the palette as a ladder of greys, darkest first, from black
local function palette_stops(p)
 local function lum(c) return (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 3 end
 local stops = {}
 for _, role in ipairs({ "base", "panel", "glass", "raised", "dim", "soft", "text", "ink" }) do
  if p[role] then stops[#stops + 1] = { lum(p[role]), p[role] } end
 end
 table.sort(stops, function(a, b) return a[1] < b[1] end)
 table.insert(stops, 1, { 0, 0x000000 })
 return stops
end

local function is_grey(col)
 local r8, g8, b8 = (col >> 24) & 255, (col >> 16) & 255, (col >> 8) & 255
 return math.max(r8, g8, b8) - math.min(r8, g8, b8) <= 14
end

local function tone_of(col, stops)
 local r8, g8, b8, a = (col >> 24) & 255, (col >> 16) & 255, (col >> 8) & 255, col & 255
 if not is_grey(col) then return col end -- a real colour
 local L = (r8 + g8 + b8) / 3
 local last = stops[#stops]
 if L >= last[1] then return (last[2] << 8) | a end
 for i = 2, #stops do
  local s0, s1 = stops[i - 1], stops[i]
  if L <= s1[1] then
   local span = s1[1] - s0[1]
   local t = span > 0 and (L - s0[1]) / span or 1
   return (MixerSettingsUI.mix(s0[2], s1[2], t) << 8) | a
  end
 end
 return col
end

-- The palette grey for a grey colour (RRGGBBAA); other colours unchanged.
-- Without the option it returns the colour as it is.
function MixerTone(col)
 if not mixer_state.palette_on then return col end
 local cache = mixer_state.tone_cache
 local v = cache[col]
 if v == nil then
  v = tone_of(col, mixer_state.tone_stops)
  cache[col] = v
 end
 return v
end

-- The accent colour with the alpha of col; without the option, col.
function MixerAccent(col)
 if not mixer_state.palette_on then return col end
 return SidebarCol(mixer_state.tone_pal.accent, col & 0xFF)
end

function MixerPaletteApply()
 mixer_state.modern_pal = MixerModern() and MixerModernBuild() or nil
 local by_theme = MixerThemeStyle()
 mixer_state.palette_on = by_theme or settings.simple_mixer_follow_palette == true
 local backup, applied = {}, {}
 if mixer_state.palette_on then
 local p = MixerSidebarColors()
 local sig = string.format("%x %x %x %x %x %x %x %x %x", p.base or 0, p.panel or 0, p.glass or 0, p.raised or 0,
  p.dim or 0, p.soft or 0, p.text or 0, p.ink or 0, p.accent or 0) .. (by_theme and " t" or "")
 if mixer_state.tone_sig ~= sig then
  mixer_state.tone_sig = sig
  mixer_state.tone_stops = by_theme and MixerThemeStops(p) or palette_stops(p)
  mixer_state.tone_cache = {}
 end
 mixer_state.tone_pal = p
 local own_keys = by_theme and MixerThemeOwnKeys(p) or {}
 for k, v in pairs(settings) do
  if MixerIsColorKey(k, v) then
   local nv = own_keys[k] or MIXER_PALETTE_ACCENT_KEYS[k] and SidebarCol(p.accent, v & 0xFF)
   if not nv then
    -- Theme: a grey is placed by its default, not by what the user made of it,
    -- so an own colour scheme does not mix with the theme's
    local d = by_theme and MIXER_SETTINGS_DEFAULTS[k]
    nv = MixerTone(d and is_grey(d) and d or v)
   end
   if nv ~= v then
    backup[k], applied[k] = v, nv
    settings[k] = nv
   end
  end
 end
 end
 -- Modern: the module colours (Trim, EQ, Comp, Limiter) from the Modern
 -- palette, the same way: own values kept and back after the frame
 if mixer_state.modern_pal then
  for k, nv in pairs(MixerModernModuleColors(mixer_state.modern_pal)) do
   local v = settings[k]
   if v ~= nil and v ~= nv then
    if backup[k] == nil then backup[k] = v end
    applied[k] = nv
    settings[k] = nv
   end
  end
 end
 mixer_state.palette_backup, mixer_state.palette_applied = backup, applied
end

-- Own colours back. A colour that was changed while the mixer was drawn
-- (a Looks Preset loaded, another project) keeps its new value.
function MixerPaletteRestore()
 local backup, applied = mixer_state.palette_backup, mixer_state.palette_applied
 if backup then
  for k, v in pairs(backup) do
   if settings[k] == applied[k] then settings[k] = v end
  end
 end
 mixer_state.palette_backup, mixer_state.palette_applied = nil, nil
 mixer_state.palette_on = false
end

-- What to write to disk for a setting: the own colour, not the palette one
function MixerSettingForSave(k, v)
 local backup, applied = mixer_state.palette_backup, mixer_state.palette_applied
 if backup and backup[k] ~= nil and applied[k] == v then return backup[k] end
 return v
end
end

-- ── Modern strip style ────────────────────────────────────────────────────
-- An opt-in look next to Classic (Settings > Window & font > Strip style):
-- a thin groove with a flat cap, the dB value as plain text, thin segmented
-- meters and a quiet scale. Its greys come from the Settings look (a dark
-- one), so it fits whichever look is chosen.

do
local TICKS = { 0, -6, -12, -24, -48 }
local TICK_LABEL = { [0] = "0", [-6] = "6", [-12] = "12", [-24] = "24", [-48] = "48" }

-- strip style Theme is drawn the same way, only its colours come from the theme
function MixerModern()
 return settings.simple_mixer_strip_style == "modern" or settings.simple_mixer_strip_style == "theme"
end

function MixerStyleName()
 return MixerThemeStyle() and "Theme" or "Modern"
end

function MixerModernBuild()
 local p = MixerSidebarColors()
 local C = SidebarCol
 return {
  groove = C(p.base or 0x161616),
  cap = C(p.text or 0xD6D6D6),
  cap_hot = C(p.ink or 0xFFFFFF),
  cap_line = C(p.base or 0x161616),
  accent = C(p.accent or 0x2D7FE6),
  fill = C(p.soft or 0x9A9A9A, 0x70),
  ink = C(p.ink or 0xFFFFFF),
  soft = C(p.soft or 0x9A9A9A),
  dim = C(p.dim or 0x6E6E6E),
  danger = C(p.danger or 0xE04848),
  warn = C(p.warn or 0xE89A3A),
  text = C(p.text or 0xD6D6D6),
  track = C(p.base or 0x161616),
  raised = C(p.raised or 0x2D2D2D),
  glass = C(p.glass or 0x262626),
  base = C(p.base or 0x161616),
  on_accent = C(p.on_accent or p.ink or 0xFFFFFF),
  on_warn = C(p.on_warn or p.base or 0x161616),
  on_danger = C(p.on_danger or p.ink or 0xFFFFFF),
 }
end

-- A dark bar tinted with a colour (track colour, master colour) and a thin
-- stripe in that colour, on top or at the bottom. Without a colour the
-- stripe is grey, or the accent when selected. Selected: a stronger tint
-- and a thin accent outline. The alpha of col (Channel intensity) makes both weaker.
function MixerModernBar(dl, x, y, w, h, col, selected, bottom)
 local m = MixerModernColors()
 local a = (col or 0) & 0xFF
 r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, m.raised, 3)
 if col then
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, (col & 0xFFFFFF00) | (selected and 0x90 or 0x40) * a // 255, 3)
 elseif selected then
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + h, (m.accent & 0xFFFFFF00) | 0x55, 3)
 end
 local stripe = col or (selected and m.accent or m.dim)
 if bottom then
  local flag = r.ImGui_DrawFlags_RoundCornersBottom and r.ImGui_DrawFlags_RoundCornersBottom() or 0
  r.ImGui_DrawList_AddRectFilled(dl, x, y + h - 2, x + w, y + h, stripe, 3, flag)
 else
  local flag = r.ImGui_DrawFlags_RoundCornersTop and r.ImGui_DrawFlags_RoundCornersTop() or 0
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 3, stripe, 3, flag)
 end
 if selected then
  r.ImGui_DrawList_AddRect(dl, x + 0.5, y + 0.5, x + w - 0.5, y + h - 0.5, m.accent, 3, 0, 1)
 end
end

-- Track number bar: the bar above with the track colour, stripe on top
function MixerModernNumberBar(dl, x, y, w, h, track, selected)
 MixerModernBar(dl, x, y, w, h, GetChannelTrackColor(track, 1.0, false, 0), selected, false)
end

-- R/M/S buttons: Classic pushes one colour; Modern a flat button that is
-- quiet when off and filled when on. MixerRmsPop pops what was pushed.
function MixerRmsPush(ctx, kind, on, classic_col)
 if not MixerModern() then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), classic_col)
  mixer_state.rms_pushed = 1
  return
 end
 local b = MixerThemeButtons()
 if b and b[kind] then
  -- the button itself stays invisible; MixerRmsPop draws the picture over it
  for _, col in ipairs({ r.ImGui_Col_Button(), r.ImGui_Col_ButtonHovered(), r.ImGui_Col_ButtonActive(), r.ImGui_Col_Text(), r.ImGui_Col_Border() }) do
   r.ImGui_PushStyleColor(ctx, col, 0x00000000)
  end
  mixer_state.rms_pushed, mixer_state.rms_image = 5, b[kind][on and 2 or 1]
  return
 end
 local m = MixerModernColors()
 local fill, text
 if on then
  if kind == "rec" then fill, text = m.danger, m.on_danger
  elseif kind == "mute" then fill, text = m.warn, m.on_warn
  else fill, text = m.accent, m.on_accent end
 end
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), fill or m.glass)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), fill and ((fill & 0xFFFFFF00) | 0xD8) or m.raised)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), fill and ((fill & 0xFFFFFF00) | 0xB8) or m.raised)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text or m.soft)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
 mixer_state.rms_pushed = 5
end

function MixerRmsPop(ctx)
 r.ImGui_PopStyleColor(ctx, mixer_state.rms_pushed or 1)
 mixer_state.rms_pushed = nil
 local q = mixer_state.rms_image
 if q then
  mixer_state.rms_image = nil
  local x, y = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  MixerThemeButton(ctx, r.ImGui_GetWindowDrawList(ctx), MixerThemeButtons(), q, x, y, x2 - x, y2 - y,
   r.ImGui_IsItemActive(ctx) and 3 or r.ImGui_IsItemHovered(ctx) and 2 or 1, true)
 end
end

-- Pan / width / volume: a thin line, filled from `from` to the value, and a
-- round handle; `unity` (0..1) adds a small mark (volume 0 dB)
function MixerModernMiniSlider(dl, x, y, w, h, norm, from, hot, unity)
 local m = MixerModernColors()
 norm = math.max(0, math.min(1, norm))
 local inset = 4
 local x1, x2 = x + inset, x + w - inset
 local cy = math.floor(y + h * 0.5) + 0.5
 r.ImGui_DrawList_AddRectFilled(dl, x1, cy - 1.5, x2, cy + 1.5, m.base, 1.5)
 local px = x1 + (x2 - x1) * norm
 local fx = x1 + (x2 - x1) * from
 if math.abs(px - fx) >= 1 then
  r.ImGui_DrawList_AddRectFilled(dl, math.min(px, fx), cy - 1.5, math.max(px, fx), cy + 1.5, (m.accent & 0xFFFFFF00) | 0xC0, 1.5)
 end
 if from > 0 and from < 1 then
  r.ImGui_DrawList_AddLine(dl, fx, cy - 3.5, fx, cy + 3.5, m.dim, 1)
 end
 if unity then
  local ux = x1 + (x2 - x1) * unity
  r.ImGui_DrawList_AddLine(dl, ux, cy - 3.5, ux, cy + 3.5, m.dim, 1)
 end
 local rad = math.min(4.5, h * 0.5)
 r.ImGui_DrawList_AddCircleFilled(dl, px, cy + 1, rad, 0x00000055, 12)
 r.ImGui_DrawList_AddCircleFilled(dl, px, cy, rad, hot and m.ink or m.cap, 12)
end

-- The icons of the strip's button row, Classic and Modern: one stroke width,
-- centred on whole pixels, smooth arcs. kind: "phase" (Ø), "monitor"
-- (headphones), "routing" (in/out arrows), "envelope" (an automation line
-- with points), "power" (track FX on/off). The icon fits in a box of w x h.
function MixerIcon(dl, kind, x, y, w, h, col)
 local cx, cy = math.floor(x + w / 2 + 0.5), math.floor(y + h / 2 + 0.5)
 local u = math.max(3, math.floor(math.min(w, h) * 0.34 + 0.5))
 local t = u >= 6 and 1.6 or 1.4
 local pi = math.pi
 if kind == "phase" then
  r.ImGui_DrawList_AddCircle(dl, cx, cy, u * 0.72, col, 24, t)
  r.ImGui_DrawList_AddLine(dl, cx - u, cy + u, cx + u, cy - u, col, t)
 elseif kind == "monitor" then
  local ar = u * 0.82
  local top = cy + u * 0.1
  r.ImGui_DrawList_PathArcTo(dl, cx, top, ar, pi, pi * 2, 20)
  r.ImGui_DrawList_PathStroke(dl, col, 0, t)
  local cw, ch = math.max(2, u * 0.5), u * 0.85
  r.ImGui_DrawList_AddRectFilled(dl, cx - ar - cw / 2, top - 0.5, cx - ar + cw / 2, top + ch, col, 1.2)
  r.ImGui_DrawList_AddRectFilled(dl, cx + ar - cw / 2, top - 0.5, cx + ar + cw / 2, top + ch, col, 1.2)
 elseif kind == "routing" then
  local dy, hw = u * 0.45, u * 0.42
  -- out: an arrow to the right on top; in: an arrow to the left below
  r.ImGui_DrawList_AddLine(dl, cx - u, cy - dy, cx + u - hw, cy - dy, col, t)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx + u + 0.5, cy - dy, cx + u - hw, cy - dy - hw, cx + u - hw, cy - dy + hw, col)
  r.ImGui_DrawList_AddLine(dl, cx - u + hw, cy + dy, cx + u, cy + dy, col, t)
  r.ImGui_DrawList_AddTriangleFilled(dl, cx - u - 0.5, cy + dy, cx - u + hw, cy + dy - hw, cx - u + hw, cy + dy + hw, col)
 elseif kind == "envelope" then
  local px = { cx - u, cx - u * 0.35, cx + u * 0.3, cx + u }
  local py = { cy + u * 0.6, cy - u * 0.5, cy + u * 0.3, cy - u * 0.65 }
  for i = 1, 4 do r.ImGui_DrawList_PathLineTo(dl, px[i], py[i]) end
  r.ImGui_DrawList_PathStroke(dl, col, 0, t)
  for i = 2, 3 do r.ImGui_DrawList_AddCircleFilled(dl, px[i], py[i], t * 1.15, col, 10) end
 elseif kind == "power" then
  local pr = u * 0.8
  r.ImGui_DrawList_PathArcTo(dl, cx, cy + u * 0.08, pr, -pi / 2 + 0.65, pi * 1.5 - 0.65, 22)
  r.ImGui_DrawList_PathStroke(dl, col, 0, t)
  r.ImGui_DrawList_AddLine(dl, cx, cy - u, cx, cy - u * 0.1, col, t)
 end
end

-- Icon row (phase, monitor, routing, envelopes, FX): no boxes, a soft
-- highlight on hover. Returns the number of colours pushed.
function MixerModernIconRowPush(ctx)
 local m = MixerModernColors()
 local by_theme = MixerThemeButtons() ~= nil
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), by_theme and 0x00000000 or m.raised)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), by_theme and 0x00000000 or m.glass)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
 return 4
end

-- VU "Analog" in Modern: a flat dial - thin arc, red zone, a few numbers,
-- a thin needle with a faint peak needle, no glow or bezel
function MixerModernVU(ctx, dl, x, y, width, vu_height, data, is_clipping)
 local m = MixerModernColors()
 local clip_col = settings.simple_mixer_modern_meter_clip_color or 0xE05A4FFF
 r.ImGui_DrawList_AddRectFilled(dl, x, y, x + width, y + vu_height, m.base, 4)
 r.ImGui_DrawList_PushClipRect(dl, x, y, x + width, y + vu_height, true)
 local cx = x + width / 2
 local radius = math.min(width * 0.68, vu_height * 0.91)
 local pivot_y = y + vu_height + radius * 0.15
 local a0, a1 = math.pi * 0.68, math.pi * 0.32
 local range = a0 - a1
 local zero_t = VUDbToT(0)
 local segs = 24
 for i = 0, segs - 1 do
  local t1, t2 = i / segs, (i + 1) / segs
  local b1, b2 = a0 - t1 * range, a0 - t2 * range
  local red = t1 >= zero_t - 1e-6
  r.ImGui_DrawList_AddLine(dl, cx + math.cos(b1) * radius, pivot_y - math.sin(b1) * radius,
   cx + math.cos(b2) * radius, pivot_y - math.sin(b2) * radius, red and clip_col or m.dim, red and 2 or 1)
 end
 local k = 7 / r.ImGui_GetFontSize(ctx)
 for _, db in ipairs({ -20, -10, -5, -3, 0, 3 }) do
  local a = a0 - VUDbToT(db) * range
  local ca, sa = math.cos(a), math.sin(a)
  local col = db >= 0 and clip_col or m.soft
  r.ImGui_DrawList_AddLine(dl, cx + ca * radius * 0.92, pivot_y - sa * radius * 0.92, cx + ca * radius, pivot_y - sa * radius, col, 1)
  local lbl = tostring(math.abs(db))
  local tw, th = CalcTextSizeCached(lbl)
  tw, th = tw * k, th * k
  r.ImGui_DrawList_AddTextEx(dl, nil, 7, cx + ca * (radius + 5) - tw / 2, pivot_y - sa * (radius + 5) - th / 2, db >= 0 and clip_col or m.dim, lbl)
 end
 local len = radius * 0.88
 local peak_vu = math.max(-20, math.min(3, data.smoothed_peak_vu or ((data.smoothed_peak_db or -60) + 18)))
 local pa = a0 - VUDbToT(peak_vu) * range
 r.ImGui_DrawList_AddLine(dl, cx, pivot_y, cx + math.cos(pa) * len, pivot_y - math.sin(pa) * len, (m.soft & 0xFFFFFF00) | 0x60, 1)
 local vu = math.max(-20, math.min(3, data.smoothed_vu or ((data.smoothed_db or -60) + 18)))
 local na = a0 - VUDbToT(vu) * range
 r.ImGui_DrawList_AddLine(dl, cx, pivot_y, cx + math.cos(na) * len, pivot_y - math.sin(na) * len, m.ink, 1.25)
 r.ImGui_DrawList_PopClipRect(dl)
 r.ImGui_DrawList_AddCircleFilled(dl, cx, y + vu_height - 1, 3, m.soft, 12)
 if is_clipping then
  r.ImGui_DrawList_AddCircleFilled(dl, x + width - 6, y + vu_height - 6, 2.5, clip_col, 10)
 end
end

-- ── Modules (Trim, EQ, Comp, Limiter) ──

-- The module colours in Modern; MixerPaletteApply puts them in the settings
-- for the frame (the own colours stay, also on disk)
function MixerModernModuleColors(m)
 local low = settings.simple_mixer_modern_meter_low_color or 0x3FBF6FFF
 local clip = settings.simple_mixer_modern_meter_clip_color or 0xE05A4FFF
 local t = {}
 for _, mod in ipairs({ "comp", "lim", "trim", "eq" }) do
  local p = "simple_mixer_" .. mod .. "_"
  t[p .. "bg_color"] = m.glass
  t[p .. "header_color"] = m.glass
  t[p .. "text_color"] = m.soft
  t[p .. "knob_color"] = m.accent
  t[p .. "knob_track_color"] = m.base
  t[p .. "active_color"] = low
  t[p .. "bypass_color"] = m.dim
 end
 for _, mod in ipairs({ "comp", "lim", "eq" }) do
  local p = "simple_mixer_" .. mod .. "_curve_"
  t[p .. "bg_color"] = m.base
  t[p .. "grid_color"] = (m.raised & 0xFFFFFF00) | 0xC0
  t[p .. "color"] = m.accent
 end
 t.simple_mixer_comp_curve_ref_color = (m.dim & 0xFFFFFF00) | 0x80
 t.simple_mixer_lim_curve_ref_color = (m.dim & 0xFFFFFF00) | 0x80
 t.simple_mixer_comp_curve_threshold_color = m.warn
 t.simple_mixer_lim_curve_ceiling_color = clip
 t.simple_mixer_eq_curve_zero_color = m.dim
 t.simple_mixer_comp_gr_bg_color = m.base
 t.simple_mixer_lim_gr_bg_color = m.base
 t.simple_mixer_comp_gr_color = m.warn
 t.simple_mixer_lim_gr_color = clip
 -- the EQ bands get no tint: the labels and dividers carry the rows
 t.simple_mixer_eq_hf_bg = 0x00000000
 t.simple_mixer_eq_hmf_bg = 0x00000000
 t.simple_mixer_eq_lmf_bg = 0x00000000
 t.simple_mixer_eq_lf_bg = 0x00000000
 return t
end

function MixerModuleBorder()
 if MixerModern() then return MixerModernColors().raised end
 return MixerTone(0x444444FF)
end

-- Module title: Classic white text; Modern small soft text and a hairline
function MixerModuleTitle(ctx, dl, x, y, w, h, text)
 if not MixerModern() then
  local tw = r.ImGui_CalcTextSize(ctx, text)
  r.ImGui_DrawList_AddText(dl, x + (w - tw) / 2, y, 0xFFFFFFFF, text)
  return
 end
 local m = MixerModernColors()
 local k = 9 / r.ImGui_GetFontSize(ctx)
 local tw, th = CalcTextSizeCached(text)
 tw, th = tw * k, th * k
 r.ImGui_DrawList_AddTextEx(dl, nil, 9, x + (w - tw) / 2, y + (h - th) / 2 + 1, m.soft, text)
 r.ImGui_DrawList_AddLine(dl, x + 4, y + h + 0.5, x + w - 4, y + h + 0.5, m.raised, 1)
end

-- The small header buttons: remove (left), curve and power (right).
-- Classic: coloured squares; Modern: a cross, a tilde and a dot.
function MixerModuleBtn(ctx, dl, x, y, s, kind, col, on)
 if not MixerModern() then
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + s, y + s, col, 2)
  return
 end
 local m = MixerModernColors()
 local cx, cy = x + s * 0.5, y + s * 0.5
 if kind == "remove" then
  local d = s * 0.28
  r.ImGui_DrawList_AddLine(dl, cx - d, cy - d, cx + d, cy + d, m.dim, 1.2)
  r.ImGui_DrawList_AddLine(dl, cx - d, cy + d, cx + d, cy - d, m.dim, 1.2)
 elseif kind == "curve" then
  local k = 10 / r.ImGui_GetFontSize(ctx)
  local tw, th = CalcTextSizeCached("~")
  r.ImGui_DrawList_AddTextEx(dl, nil, 10, cx - tw * k * 0.5, cy - th * k * 0.5, on and m.accent or m.dim, "~")
 else
  r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, s * 0.5 - 1, col, 12)
 end
end

-- Knob in Modern: a thin ring with the value arc, a small dark cap and a
-- pointer line
function MixerModernKnob(dl, cx, cy, radius, norm, col, bipolar, track_col)
 local m = MixerModernColors()
 local a0, a1 = math.pi * 0.75, math.pi * 2.25
 local mid = math.pi * 1.5
 local va = a0 + math.max(0, math.min(1, norm)) * (a1 - a0)
 local seg = radius < 8 and 14 or 20
 local ring = radius - 1
 r.ImGui_DrawList_PathArcTo(dl, cx, cy, ring, a0, a1, seg)
 r.ImGui_DrawList_PathStroke(dl, track_col or m.base, 0, 2)
 if bipolar then
  if math.abs(norm - 0.5) > 0.005 then
   r.ImGui_DrawList_PathArcTo(dl, cx, cy, ring, math.min(mid, va), math.max(mid, va), seg)
   r.ImGui_DrawList_PathStroke(dl, col, 0, 2)
  end
 elseif norm > 0.005 then
  r.ImGui_DrawList_PathArcTo(dl, cx, cy, ring, a0, va, seg)
  r.ImGui_DrawList_PathStroke(dl, col, 0, 2)
 end
 local cap = radius * 0.62
 r.ImGui_DrawList_AddCircleFilled(dl, cx, cy, cap, m.raised, seg)
 r.ImGui_DrawList_AddLine(dl, cx + math.cos(va) * cap * 0.2, cy + math.sin(va) * cap * 0.2,
  cx + math.cos(va) * cap, cy + math.sin(va) * cap, m.ink, 1.5)
end

-- the colours of this frame (built in MixerPaletteApply, or here)
function MixerModernColors()
 local m = mixer_state.modern_pal
 if not m then
  m = MixerModernBuild()
  mixer_state.modern_pal = m
 end
 return m
end

-- colour of the groove below the cap: master, track colour, selection or soft
function MixerModernFill(track, is_master, selected)
 local m = MixerModernColors()
 if is_master then
  return ((settings.simple_mixer_master_fader_color or 0x4A90D9FF) & 0xFFFFFF00) | 0xD0
 end
 if settings.simple_mixer_use_track_color and track then
  local native = r.GetTrackColor(track)
  if native ~= 0 then
   local r8, g8, b8 = r.ColorFromNative(native)
   local k = math.max(0.1, math.min(1.0, settings.simple_mixer_track_color_intensity or 1.0))
   return (r8 << 24) | (g8 << 16) | (b8 << 8) | math.floor(0xD0 * k)
  end
 end
 if selected then return (m.accent & 0xFFFFFF00) | 0xC0 end
 return m.fill
end

function MixerModernGroove(dl, cx, top, bottom, knob_y, fill)
 local m = MixerModernColors()
 local w = 3
 local l = math.floor(cx) - 1
 if not MixerThemeGroove(dl, cx, top, bottom, knob_y, fill) then
  r.ImGui_DrawList_AddRectFilled(dl, l, top, l + w, bottom, m.groove, 1.5)
  if knob_y < bottom then
   r.ImGui_DrawList_AddRectFilled(dl, l, math.max(top, knob_y), l + w, bottom, fill, 1.5)
  end
 end
 -- 0 dB: a short mark on both sides of the groove
 local unity = bottom - (bottom - top) * (60 / 72)
 r.ImGui_DrawList_AddLine(dl, l - 6, unity, l - 2, unity, m.dim, 1)
 r.ImGui_DrawList_AddLine(dl, l + w + 2, unity, l + w + 6, unity, m.dim, 1)
end

function MixerModernCap(dl, x1, y1, x2, y2, hot, selected)
 local m = MixerModernColors()
 r.ImGui_DrawList_AddRectFilled(dl, x1, y1 + 2, x2, y2 + 2, 0x00000055, 3)
 r.ImGui_DrawList_AddRectFilled(dl, x1, y1, x2, y2, hot and m.cap_hot or m.cap, 3)
 local cy = math.floor((y1 + y2) * 0.5) + 0.5
 local inset = (x2 - x1) * 0.22
 r.ImGui_DrawList_AddLine(dl, x1 + inset, cy, x2 - inset, cy, selected and m.accent or m.cap_line, selected and 2 or 1)
end

-- the fader value as plain text in the top margin; returns its right edge
function MixerModernValue(ctx, dl, x, y, w, margin, db, meters_beside)
 local m = MixerModernColors()
 local txt = db <= -59.95 and "-inf" or string.format("%.1f", db)
 local size = 11
 local k = size / r.ImGui_GetFontSize(ctx)
 local tw, th = CalcTextSizeCached(txt)
 tw, th = tw * k, th * k
 local tx = meters_beside and (x + 3) or (x + (w - tw) * 0.5)
 local ty = y + math.max(0, (math.max(margin, 14) - th) * 0.5)
 r.ImGui_DrawList_AddTextEx(dl, nil, size, tx, ty, m.ink, txt)
 return tx + tw
end

local function zone(dl, bx, bw, mbot, mh, norm, lo, hi, col)
 if norm > lo then
  r.ImGui_DrawList_AddRectFilled(dl, bx, mbot - mh * math.min(norm, hi), bx + bw, mbot - mh * lo, col)
 end
end

-- Thin segmented meters with a peak-hold line, the peak in the top margin
-- and a quiet scale on their left (in the room right of the fader cap)
function MixerModernMeter(ctx, dl, x, y, width, height, data, fader_margin)
 local m = MixerModernColors()
 fader_margin = fader_margin or 0
 local top_h = fader_margin > 0 and fader_margin or 14
 local mtop, mbot = y + top_h, y + height - fader_margin
 if mbot - mtop < 20 then mbot = y + height end
 local mh = math.max(1, mbot - mtop)
 local text_right = mixer_state.modern_text_right
 local scale_room = mixer_state.modern_scale_room or 0
 mixer_state.modern_text_right, mixer_state.modern_scale_room = nil, nil

 -- peak readout, right-aligned, when it fits next to the fader value
 local max_db = PeakToDb(data.max_peak or 0)
 local clip = max_db >= 0
 if max_db > -100 then
  if data.m_peak_db ~= max_db then
   data.m_peak_db = max_db
   data.m_peak_txt = string.format("%.1f", max_db)
   data.m_peak_short = string.format("%.0f", max_db)
  end
  local size = 9
  local k = size / r.ImGui_GetFontSize(ctx)
  local limit = (text_right or (x - 1000)) + 4
  local txt = data.m_peak_txt
  local tw, th = CalcTextSizeCached(txt)
  tw, th = tw * k, th * k
  if x + width - tw < limit then
   txt = data.m_peak_short
   tw = CalcTextSizeCached(txt) * k
  end
  if x + width - tw >= limit then
   r.ImGui_DrawList_AddTextEx(dl, nil, size, x + width - tw, y + math.max(0, (top_h - th) * 0.5) + 1, clip and MixerStripReads(settings.simple_mixer_modern_meter_clip_color or 0xE05A4FFF) or m.soft, txt)
  end
 end
 local mx, my = r.ImGui_GetMousePos(ctx)
 if mx >= x and mx <= x + width and my >= y and my <= y + height then
  if r.ImGui_IsMouseClicked(ctx, 0) then data.max_peak = 0 end
 end

 -- bars
 local n = data.nch or 2
 local gap = width >= 10 and 2 or 1
 while n > 1 and (width - gap * (n - 1)) / n < 2 do n = n - 1 end
 local maxw = width > 30 and 6 or 4
 local bw = math.max(1, math.min(maxw, math.floor((width - gap * (n - 1)) / n)))
 local sx = x + math.floor((width - (bw * n + gap * (n - 1))) * 0.5)
 local GREEN = settings.simple_mixer_modern_meter_low_color or 0x3FBF6FFF
 local YELLOW = settings.simple_mixer_modern_meter_mid_color or 0xE3C53AFF
 local RED = settings.simple_mixer_modern_meter_clip_color or 0xE05A4FFF
 local HOLD = settings.simple_mixer_modern_meter_hold_color or 0xFFFFFFFF
 if clip then
  r.ImGui_DrawList_AddRectFilled(dl, sx, mtop - 4, sx + bw * n + gap * (n - 1), mtop - 2, MixerStripReads(RED), 1)
 end
 local yellow_n, red_n = DbToNormalized(settings.simple_mixer_modern_meter_mid_db or -9), DbToNormalized(0)
 local smooth = settings.simple_mixer_meter_smooth
 local segs = math.max(10, math.min(60, math.floor(mh / 4)))
 local step = mh / segs
 local sgap = math.min(settings.simple_mixer_meter_segment_gap or 1, math.floor(step) - 1)
 if sgap < 0 then sgap = 0 end
 local theme = MixerThemeMeter(segs)
 for i = 1, n do
  local bx = sx + (i - 1) * (bw + gap)
  if theme then
   r.ImGui_DrawList_AddRectFilledMultiColor(dl, bx, mtop, bx + bw, mbot, theme.well_top, theme.well_top, theme.well_bottom, theme.well_bottom)
  else
   r.ImGui_DrawList_AddRectFilled(dl, bx, mtop, bx + bw, mbot, m.track, 1)
  end
  local norm = DbToNormalized(PeakToDb(data.decay[i] or 0))
  if norm > 0.001 then
   if theme then
    -- smooth: steps of the same colour in one go, up to the exact level
    local lit = norm * segs
    local last = smooth and math.ceil(lit) or math.floor(lit)
    local s = 1
    while s <= last do
     local e = s
     if smooth then while e < last and theme[e + 1] == theme[s] do e = e + 1 end end
     r.ImGui_DrawList_AddRectFilled(dl, bx, smooth and mbot - math.min(lit, e) * step or mbot - e * step + sgap, bx + bw, mbot - (s - 1) * step, theme[s])
     s = e + 1
    end
   elseif smooth then
    zone(dl, bx, bw, mbot, mh, norm, 0, yellow_n, GREEN)
    zone(dl, bx, bw, mbot, mh, norm, yellow_n, red_n, YELLOW)
    zone(dl, bx, bw, mbot, mh, norm, red_n, 1, RED)
   else
    for s = 0, math.floor(norm * segs) - 1 do
     local s_bot = mbot - s * step
     local mid = (s + 0.5) / segs
     local col = mid >= red_n and RED or (mid >= yellow_n and YELLOW or GREEN)
     r.ImGui_DrawList_AddRectFilled(dl, bx, s_bot - step + sgap, bx + bw, s_bot, col)
    end
   end
  end
  local hn = DbToNormalized(PeakToDb(data.hold[i] or 0))
  if hn > 0.01 then
   local hy = mbot - mh * hn
   r.ImGui_DrawList_AddLine(dl, bx, hy, bx + bw, hy, HOLD, 1)
  end
 end

 -- scale left of the bars: all numbers when the widest fits, else only
 -- small ticks (never a mix of both)
 if settings.simple_mixer_meter_show_ticks ~= false then
  local size = math.max(9, settings.simple_mixer_meter_tick_size or 8)
  local k = size / r.ImGui_GetFontSize(ctx)
  local widest = CalcTextSizeCached("48") * k
  -- room for the numbers: left of the bars inside a wide meter, plus the
  -- room right of the fader cap
  local numbers = scale_room + (sx - x) >= widest + 4
  local col = (m.soft & 0xFFFFFF00) | 0xB0
  local last_y = -1e9
  for _, db in ipairs(TICKS) do
   local ty = math.floor(mbot - mh * DbToNormalized(db)) + 0.5
   if numbers then
    local lbl = TICK_LABEL[db]
    local tw, th = CalcTextSizeCached(lbl)
    tw, th = tw * k, th * k
    if ty - last_y >= th + 1 then -- a short meter: skip a number that would touch the one above
     r.ImGui_DrawList_AddTextEx(dl, nil, size, sx - 3 - tw, math.floor(ty - th * 0.5), col, lbl)
     last_y = ty
    end
   else
    r.ImGui_DrawList_AddLine(dl, sx - 4, ty, sx - 1, ty, m.dim, 1)
   end
  end
 end

 if (settings.simple_mixer_meter_tap or "post") == "pre" and mbot + 10 <= y + height then
  local k = 8 / r.ImGui_GetFontSize(ctx)
  local tw = CalcTextSizeCached("PRE") * k
  r.ImGui_DrawList_AddTextEx(dl, nil, 8, x + (width - tw) * 0.5, mbot + 3, m.soft, "PRE")
 end
 return data
end
end

-- Two-column switch grid; items = { { caption, key, default, tip, on_change, get } }
-- (get, when given, returns the switch state instead of settings[key])
local function sidebar_toggle_grid(ctx, id, items)
 local changed = false
 if r.ImGui_BeginTable(ctx, id, 2) then
  for i, it in ipairs(items) do
   if i % 2 == 1 then r.ImGui_TableNextRow(ctx) end
   r.ImGui_TableNextColumn(ctx)
   local cur
   if it[6] then cur = it[6]() else cur = settings[it[2]] end
   if cur == nil then cur = it[3] end
   local rv, v = r.ImGui_Checkbox(ctx, it[1] .. "##QT_" .. it[2], cur == true)
   if rv then
    if it[5] then it[5](v) else settings[it[2]] = v end
    changed = true
   end
   if it[4] and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, it[4]) end
  end
  r.ImGui_EndTable(ctx)
 end
 return changed
end

-- ---------------------------------------------------------------- Show tab

function DrawMixerSidebarShow(mixer_ctx, sidebar_width)
 local changed = false

 DrawSidebarTitle(mixer_ctx, "Channel")
 local channel = {
  { "R/M/S", "simple_mixer_show_rms", true, "Record arm, mute and solo buttons" },
  { "Pan", "simple_mixer_show_pan", true, "Pan slider" },
  { "Width", "simple_mixer_show_width", false, "Width slider" },
  { "Volume", "simple_mixer_show_volume", false, "Volume slider" },
  { "Buttons", "simple_mixer_show_track_buttons", false, "Track buttons (FX, routing, ...)" },
  { "Meters", "simple_mixer_show_meters", true, "Peak meters next to the faders" },
  { "VU", "simple_mixer_show_vu_meter", false, "Analog-style VU meter" },
  { "Icons", "simple_mixer_show_track_icons", true, "Track icons in the volume slider" },
  { "Color", "simple_mixer_use_track_color", true, "Color the sliders with the track color" },
 }
 if MixerModern() then
  channel[#channel + 1] = { "Strip color", "simple_mixer_strip_track_color", false, "Color the whole strip with the track color\nStrength: Settings > Channels" }
 end
 changed = sidebar_toggle_grid(mixer_ctx, "ShowChannel", channel) or changed

 r.ImGui_Spacing(mixer_ctx)
 DrawSidebarTitle(mixer_ctx, "Modules")
 changed = sidebar_toggle_grid(mixer_ctx, "ShowModules", {
  { "EQ", "simple_mixer_show_eq", false, "EQ module (ReaEQ)", function(v)
   settings.simple_mixer_show_eq = v
   if v then
    settings.simple_mixer_eq_auto_insert = false
    settings.simple_mixer_comp_auto_insert = false
    settings.simple_mixer_lim_auto_insert = false
   end
  end },
  { "Comp", "simple_mixer_show_compressor", false, "Compressor module (TK 1175)", function(v)
   settings.simple_mixer_show_compressor = v
   if v then settings.simple_mixer_comp_auto_insert = false end
  end },
  { "Limiter", "simple_mixer_show_limiter", false, "Limiter module (TK Limiter)", function(v)
   settings.simple_mixer_show_limiter = v
   if v then settings.simple_mixer_lim_auto_insert = false end
  end },
  { "Trim", "simple_mixer_show_trim", false, "Trim / gain staging module (TK Trim)" },
  { "FX", "simple_mixer_show_fx_slots", false, "FX slots" },
  { "Sends", "simple_mixer_show_sendrecv", false, "Sends / receives section" },
 }) or changed

 r.ImGui_Spacing(mixer_ctx)
 DrawSidebarTitle(mixer_ctx, "Mixer")
 changed = sidebar_toggle_grid(mixer_ctx, "ShowMixer", {
  { "Master", "simple_mixer_show_master", false, "Master channel" },
  { "Pinned", "simple_mixer_show_pinned_first", false, "Tracks pinned in REAPER first" },
  { "Rack", "simple_mixer_show_rack", false, "Instrument Rack panel" },
  { "Dividers", "simple_mixer_hide_all_dividers", true, "Divider tracks between channels", function(v)
   settings.simple_mixer_hide_all_dividers = not v
  end, function() return not settings.simple_mixer_hide_all_dividers end },
  { "Cables", "simple_mixer_show_cables", false, "Send/receive cables between strips" },
  { "Flow", "simple_mixer_cables_flow", false, "Animated flow dot moving along cables" },
  { "Scrollbar", "simple_mixer_show_hscrollbar", false, "Horizontal scrollbar below the channels" },
  { "FPS", "simple_mixer_show_fps", false, "FPS counter and max frame time (top left in REAPER)" },
 }) or changed

 if changed then SaveMixerSettings() end
end

-- ---------------------------------------------------------------- Presets tab

-- "Save as..." popup: name field, Save / Cancel. Calls on_save(name).
local function sidebar_save_as_popup(ctx, popup_id, state_key, existing, on_save)
 if not r.ImGui_BeginPopup(ctx, popup_id) then return end
 local c = MixerSidebarColors()
 if r.ImGui_IsWindowAppearing(ctx) then r.ImGui_SetKeyboardFocusHere(ctx) end
 r.ImGui_SetNextItemWidth(ctx, 180)
 local _, name = r.ImGui_InputTextWithHint(ctx, "##" .. state_key, "Name", mixer_state[state_key] or "")
 mixer_state[state_key] = name
 local enter = (r.ImGui_IsItemActive(ctx) or r.ImGui_IsItemDeactivated(ctx))
  and (r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Enter(), false) or r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_KeypadEnter(), false))
 local trimmed = (name or ""):match("^%s*(.-)%s*$")
 if trimmed ~= "" and existing[trimmed] then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(c.warn))
  r.ImGui_Text(ctx, "Overwrites \"" .. trimmed .. "\"")
  r.ImGui_PopStyleColor(ctx)
 end
 r.ImGui_BeginDisabled(ctx, trimmed == "")
 local save = r.ImGui_Button(ctx, "Save##" .. state_key, 88, 0)
 r.ImGui_EndDisabled(ctx)
 r.ImGui_SameLine(ctx, 0, 4)
 if r.ImGui_Button(ctx, "Cancel##" .. state_key, 88, 0) then
  mixer_state[state_key] = ""
  r.ImGui_CloseCurrentPopup(ctx)
 end
 if (save or enter) and trimmed ~= "" then
  on_save(trimmed)
  mixer_state[state_key] = ""
  r.ImGui_CloseCurrentPopup(ctx)
 end
 r.ImGui_EndPopup(ctx)
end

-- Dropdown + Update / Save as..., used by Looks Preset and Project Snapshot.
-- opts: id, names (sorted), current, empty_hint (tooltip of the empty list), load(name), save(name),
-- delete(name), load_tip, update_tip, save_tip
local function sidebar_preset_block(ctx, opts)
 local w = math.max(1, (r.ImGui_GetContentRegionAvail(ctx)))
 local current = opts.current
 if current == "" then current = nil end
 local existing = {}
 for _, n in ipairs(opts.names) do existing[n] = true end
 if current and not existing[current] then current = nil end

 if #opts.names > 0 then
  r.ImGui_SetNextItemWidth(ctx, w)
  if r.ImGui_BeginCombo(ctx, "##" .. opts.id .. "_combo", current or "Choose...") then
   for _, n in ipairs(opts.names) do
    if r.ImGui_Selectable(ctx, n, current == n) then opts.load(n) end
    if r.ImGui_BeginPopupContextItem(ctx, "##" .. opts.id .. "_ctx_" .. n) then
     if r.ImGui_MenuItem(ctx, "Delete \"" .. n .. "\"") then opts.delete(n) end
     r.ImGui_EndPopup(ctx)
    end
   end
   r.ImGui_EndCombo(ctx)
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, opts.load_tip .. "\nRight-click a name in the list to delete it.") end
 else
  r.ImGui_BeginDisabled(ctx, true)
  r.ImGui_SetNextItemWidth(ctx, w)
  if r.ImGui_BeginCombo(ctx, "##" .. opts.id .. "_combo_empty", "None yet") then r.ImGui_EndCombo(ctx) end
  r.ImGui_EndDisabled(ctx)
  if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0) then
   r.ImGui_SetTooltip(ctx, opts.empty_hint)
  end
 end

 local half = math.floor((w - 4) / 2)
 r.ImGui_BeginDisabled(ctx, current == nil)
 if r.ImGui_Button(ctx, "Update##" .. opts.id, half, 0) and current then opts.save(current) end
 r.ImGui_EndDisabled(ctx)
 if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0) then
  r.ImGui_SetTooltip(ctx, current and (opts.update_tip .. "\n\"" .. current .. "\"") or "Choose one in the list first")
 end
 r.ImGui_SameLine(ctx, 0, 4)
 if r.ImGui_Button(ctx, "Save as...##" .. opts.id, w - half - 4, 0) then
  mixer_state[opts.id .. "_new_name"] = ""
  r.ImGui_OpenPopup(ctx, "##" .. opts.id .. "_save_as")
 end
 if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, opts.save_tip) end
 sidebar_save_as_popup(ctx, "##" .. opts.id .. "_save_as", opts.id .. "_new_name", existing, opts.save)
end

function DrawMixerSidebarPresets(mixer_ctx, sidebar_width)
 local c = MixerSidebarColors()

 -- Looks Preset: visual settings, for every project
 DrawSidebarTitle(mixer_ctx, "Looks Preset", "How the mixer looks: colours, sizes, what it shows.\nShared by all projects.\nTracks and faders are not part of it (see Project Snapshot).")
 local presets_dir = r.GetResourcePath() .. "/Scripts/TK Scripts/Mixer/tk_mixer_presets/"
 local preset_files = {}
 local idx = 0
 repeat
  local file = r.EnumerateFiles(presets_dir, idx)
  if file then
   if file:match("%.json$") then table.insert(preset_files, (file:gsub("%.json$", ""))) end
   idx = idx + 1
  end
 until not file
 table.sort(preset_files, function(a, b) return a:lower() < b:lower() end)
 sidebar_preset_block(mixer_ctx, {
  id = "looks",
  names = preset_files,
  current = settings.simple_mixer_current_preset,
  empty_hint = "No Looks Presets yet.\nSave as... makes one from the current look.",
  load = function(n) LoadMixerPreset(n) end,
  save = function(n)
   SaveMixerPreset(n)
   settings.simple_mixer_current_preset = n
  end,
  delete = function(n)
   os.remove(presets_dir .. n .. ".json")
   if settings.simple_mixer_current_preset == n then settings.simple_mixer_current_preset = nil end
  end,
  load_tip = "Load a Looks Preset.\nPresets are shared by all projects; loading one\nreplaces the visual settings of this project.",
  update_tip = "Overwrite this Looks Preset with the current\nvisual settings (no tracks/faders):",
  save_tip = "Save the current visual settings as a new Looks Preset.\nTracks and fader positions are NOT included\n(use Project Snapshot for those).",
 })

 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Spacing(mixer_ctx)

 -- Project Snapshot: tracks, hidden state and faders, for this project
 DrawSidebarTitle(mixer_ctx, "Project Snapshot", "Which tracks the mixer shows (and hides),\nand optionally their faders.\nStored in this project only.")
 if GetProjectPathCached() == "" then
  DrawSidebarHint(mixer_ctx, "Save the project first.")
 else
  local snapshots = GetProjectSnapshots()
  local snap_names = {}
  for snap_name in pairs(snapshots) do table.insert(snap_names, snap_name) end
  table.sort(snap_names)
  sidebar_preset_block(mixer_ctx, {
   id = "snap",
   names = snap_names,
   current = settings.simple_mixer_current_snapshot,
   empty_hint = "No snapshots in this project yet.\nSave as... makes one from the current tracks.",
   load = function(n) LoadProjectSnapshot(n) end,
   save = function(n)
    SaveProjectSnapshot(n, settings.simple_mixer_snapshot_include_faders ~= false)
    settings.simple_mixer_current_snapshot = n
   end,
   delete = function(n)
    DeleteProjectSnapshot(n)
    if settings.simple_mixer_current_snapshot == n then settings.simple_mixer_current_snapshot = "" end
   end,
   load_tip = "Load a snapshot: tracks, hidden state\nand (if saved) fader positions.",
   update_tip = "Overwrite this snapshot with the current tracks:",
   save_tip = "Save the current tracks, hidden state\nand (optionally) fader positions\nas a project snapshot.",
  })
  local rv_sf
  rv_sf, settings.simple_mixer_snapshot_include_faders = r.ImGui_Checkbox(mixer_ctx, "Include faders", settings.simple_mixer_snapshot_include_faders ~= false)
  if rv_sf then SaveMixerSettings() end
  if r.ImGui_IsItemHovered(mixer_ctx) then
   r.ImGui_SetTooltip(mixer_ctx, "Include volume, pan, mute & solo in snapshots")
  end
 end

 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Spacing(mixer_ctx)

 -- Project settings: saved per project, loaded automatically
 local settings_file = (GetMixerSettingsFilename():match("[^/\\]+$")) or ""
 DrawSidebarTitle(mixer_ctx, "Project Settings", "All mixer settings of this project\n(" .. settings_file .. ").\nLoaded automatically when the mixer opens\nand saved when it closes.")
 local dirty = mixer_settings_dirty == true
 local mix = MixerSettingsUI.mix
 if dirty then
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), SidebarCol(mix(c.raised, c.accent, 0.55)))
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(mix(c.raised, c.accent, 0.7)))
  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Text(), SidebarCol(c.ink))
 end
 r.ImGui_BeginDisabled(mixer_ctx, not dirty)
 if r.ImGui_Button(mixer_ctx, (dirty and "Save changes" or "Saved") .. "##sb_project_settings", math.max(1, (r.ImGui_GetContentRegionAvail(mixer_ctx))), 0) then
  WriteMixerSettingsToDisk()
 end
 r.ImGui_EndDisabled(mixer_ctx)
 if dirty then r.ImGui_PopStyleColor(mixer_ctx, 3) end
 if r.ImGui_IsItemHovered(mixer_ctx, r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0) then
  r.ImGui_SetTooltip(mixer_ctx, dirty and "Save the settings of this project now.\nThey are also saved when the mixer closes."
   or "Nothing to save: the settings of this project are stored.")
 end
end

-- ---------------------------------------------------------------- Track list actions
-- Shared by the sidebar (Track tab) and the empty mixer. They change the
-- list in place and save it.

function MixerAddSelectedTracks(list)
 local added = 0
 local present = {}
 for _, g in ipairs(list) do present[g] = true end
 for i = 0, r.CountSelectedTracks(0) - 1 do
  local guid = r.GetTrackGUID(r.GetSelectedTrack(0, i))
  if not present[guid] then
   table.insert(list, guid)
   present[guid] = true
   added = added + 1
  end
 end
 if added > 0 then SaveProjectMixerTracks(list) end
 return added
end

function MixerAddAllTracks(list)
 local hidden = GetProjectMixerHiddenTracks()
 local present = {}
 for _, g in ipairs(list) do present[g] = true end
 r.PreventUIRefresh(1)
 for i = 0, r.CountTracks(0) - 1 do
  local track = r.GetTrack(0, i)
  local guid = r.GetTrackGUID(track)
  r.SetMediaTrackInfo_Value(track, "B_SHOWINTCP", 1)
  r.SetMediaTrackInfo_Value(track, "B_SHOWINMIXER", 1)
  hidden[guid] = nil
  if not present[guid] then
   table.insert(list, guid)
   present[guid] = true
  end
 end
 r.PreventUIRefresh(-1)
 SaveProjectMixerHiddenTracks(hidden)
 SaveProjectMixerTracks(list)
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
end

function MixerCreateTrack(list)
 r.Undo_BeginBlock()
 r.InsertTrackAtIndex(r.CountTracks(0), true)
 local new_track = r.GetTrack(0, r.CountTracks(0) - 1)
 if new_track then
  table.insert(list, r.GetTrackGUID(new_track))
  SaveProjectMixerTracks(list)
 end
 r.Undo_EndBlock("Insert new track for mixer", -1)
end

-- ---------------------------------------------------------------- Empty mixer

-- What the mixer shows when it has no tracks: a card in the middle with the
-- ways to fill it. Double-clicking the empty background still makes a track.
function DrawEmptyMixer(ctx, list)
 local p = MixerSidebarColors()
 local mix = MixerSettingsUI.mix
 local cw, ch = r.ImGui_GetContentRegionAvail(ctx)
 local ox, oy = r.ImGui_GetCursorScreenPos(ctx)
 local dl = r.ImGui_GetWindowDrawList(ctx)
 local pad, gap = 18, 6
 local card_w = math.min(300, cw - 20)
 if card_w < 140 then card_w = math.max(1, cw) end
 local inner_w = card_w - pad * 2
 local line_h = r.ImGui_GetTextLineHeight(ctx)
 local btn_h = r.ImGui_GetFrameHeight(ctx) + 6
 local title = "No tracks in this mixer"
 local sub = "Add tracks from the project, or make a new one."
 local hint = "Or double-click anywhere here for a new track."
 local base_size = settings.simple_mixer_font_size or 12
 local title_font = font_simple_mixer and r.ImGui_PushFont and true or false
 local title_h = title_font and math.floor(base_size * 1.35 + 0.5) or line_h
 local _, sub_h = r.ImGui_CalcTextSize(ctx, sub, nil, nil, false, inner_w)
 local _, hint_h = r.ImGui_CalcTextSize(ctx, hint, nil, nil, false, inner_w)
 local card_h = pad + title_h + 4 + sub_h + 14 + btn_h + gap + btn_h + 12 + hint_h + pad
 local x = ox + math.max(0, math.floor((cw - card_w) / 2))
 local y = oy + math.max(0, math.floor((ch - card_h) / 2 - ch * 0.08))

 r.ImGui_DrawList_AddRectFilled(dl, x, y, x + card_w, y + card_h, SidebarCol(p.panel), 8)
 r.ImGui_DrawList_AddRect(dl, x, y, x + card_w, y + card_h, SidebarCol(p.raised), 8, 0, 1)

 local cy = y + pad
 r.ImGui_SetCursorScreenPos(ctx, x + pad, cy)
 if title_font then r.ImGui_PushFont(ctx, font_simple_mixer, base_size * 1.35) end
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.ink))
 r.ImGui_Text(ctx, title)
 r.ImGui_PopStyleColor(ctx)
 if title_font then r.ImGui_PopFont(ctx) end
 cy = cy + title_h + 4

 r.ImGui_SetCursorScreenPos(ctx, x + pad, cy)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.dim))
 r.ImGui_PushTextWrapPos(ctx, r.ImGui_GetCursorPosX(ctx) + inner_w)
 r.ImGui_TextWrapped(ctx, sub)
 r.ImGui_PopTextWrapPos(ctx)
 r.ImGui_PopStyleColor(ctx)
 cy = cy + sub_h + 14

 local n_sel = r.CountSelectedTracks(0)
 local n_all = r.CountTracks(0)
 local allow_disabled = r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 5)

 -- main action, in the accent colour
 r.ImGui_SetCursorScreenPos(ctx, x + pad, cy)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SidebarCol(mix(p.raised, p.accent, 0.6)))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(mix(p.raised, p.accent, 0.75)))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), SidebarCol(mix(p.raised, p.accent, 0.9)))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.ink))
 r.ImGui_BeginDisabled(ctx, n_sel == 0)
 local sel_label = n_sel > 1 and ("Add " .. n_sel .. " selected tracks") or "Add selected track"
 if r.ImGui_Button(ctx, sel_label .. "##empty_add_sel", inner_w, btn_h) then MixerAddSelectedTracks(list) end
 r.ImGui_EndDisabled(ctx)
 r.ImGui_PopStyleColor(ctx, 4)
 if r.ImGui_IsItemHovered(ctx, allow_disabled) then
  r.ImGui_SetTooltip(ctx, n_sel == 0 and "Select tracks in REAPER first" or "Add the selected tracks to this mixer")
 end
 cy = cy + btn_h + gap

 -- the other two side by side
 local half = math.floor((inner_w - gap) / 2)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), SidebarCol(p.raised))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(mix(p.raised, p.ink, 0.15)))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), SidebarCol(mix(p.raised, p.accent, 0.4)))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.text))
 r.ImGui_SetCursorScreenPos(ctx, x + pad, cy)
 r.ImGui_BeginDisabled(ctx, n_all == 0)
 if r.ImGui_Button(ctx, "Add all tracks##empty_add_all", half, btn_h) then MixerAddAllTracks(list) end
 r.ImGui_EndDisabled(ctx)
 if r.ImGui_IsItemHovered(ctx, allow_disabled) then
  r.ImGui_SetTooltip(ctx, n_all == 0 and "This project has no tracks yet" or "Add all tracks of the project to this mixer\n(and unhide them)")
 end
 r.ImGui_SetCursorScreenPos(ctx, x + pad + half + gap, cy)
 if r.ImGui_Button(ctx, "New track##empty_new", inner_w - half - gap, btn_h) then MixerCreateTrack(list) end
 if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Make a new track at the end of the project\nand add it to this mixer") end
 r.ImGui_PopStyleColor(ctx, 4)
 r.ImGui_PopStyleVar(ctx)
 cy = cy + btn_h + 12

 r.ImGui_SetCursorScreenPos(ctx, x + pad, cy)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.soft))
 r.ImGui_PushTextWrapPos(ctx, r.ImGui_GetCursorPosX(ctx) + inner_w)
 r.ImGui_TextWrapped(ctx, hint)
 r.ImGui_PopTextWrapPos(ctx)
 r.ImGui_PopStyleColor(ctx)

 if r.ImGui_IsWindowHovered(ctx) and not r.ImGui_IsAnyItemHovered(ctx)
  and r.ImGui_IsMouseDoubleClicked(ctx, r.ImGui_MouseButton_Left()) then
  MixerCreateTrack(list)
 end
end

-- ---------------------------------------------------------------- Notices

-- A short notice at the bottom of the mixer window instead of a REAPER
-- message box. kind: "info" or "warn". detail (optional) shows on hover.
function MixerNotify(text, kind, detail)
 mixer_state.notice = { text = text, kind = kind or "info", detail = detail, t = r.time_precise() }
end

-- Drawn after the mixer window, as a small window of its own on top of it
-- (like the FPS counter): child windows may not overlap the channel strips.
function DrawMixerNotice(ctx)
 local n = mixer_state.notice
 local rect = mixer_state.mixer_rect
 if not n or not rect then return end
 local now = r.time_precise()
 if n.hovered then n.t = now end
 if now - n.t > (n.kind == "warn" and 12 or 6) then mixer_state.notice = nil return end

 local p = MixerSidebarColors()
 local mix = MixerSettingsUI.mix
 local wx, wy, ww, wh = rect[1], rect[2], rect[3], rect[4]
 local w = math.min(420, ww - 24)
 if w < 160 then return end
 local pad, close_w, stripe = 10, 18, 3
 local text_w = w - pad * 2 - stripe - 8 - close_w - 6
 local _, th = r.ImGui_CalcTextSize(ctx, n.text, nil, nil, false, text_w)
 local h = math.max(th, close_w) + pad * 2
 r.ImGui_SetNextWindowPos(ctx, wx + (ww - w) / 2, wy + wh - h - 14, r.ImGui_Cond_Always())
 r.ImGui_SetNextWindowSize(ctx, w, h, r.ImGui_Cond_Always())
 local flags = r.ImGui_WindowFlags_NoDecoration() | r.ImGui_WindowFlags_NoSavedSettings()
  | r.ImGui_WindowFlags_NoFocusOnAppearing() | r.ImGui_WindowFlags_NoNav()
 if r.ImGui_WindowFlags_NoDocking then flags = flags | r.ImGui_WindowFlags_NoDocking() end
 if r.ImGui_WindowFlags_TopMost then flags = flags | r.ImGui_WindowFlags_TopMost() end
 local accent = n.kind == "warn" and p.warn or p.accent
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), SidebarCol(p.base))
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), SidebarCol(mix(p.base, accent, 0.5)))
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 6)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 1)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
 local visible = r.ImGui_Begin(ctx, "##tk_mixer_notice_" .. tostring(MIXER_INSTANCE.id), false, flags)
 if visible then
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local x0, y0 = r.ImGui_GetWindowPos(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x0 + 1, y0 + 4, x0 + 1 + stripe, y0 + h - 4, SidebarCol(accent), 2)
  r.ImGui_SetCursorPos(ctx, pad + stripe + 4, pad)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), SidebarCol(p.text))
  r.ImGui_PushTextWrapPos(ctx, pad + stripe + 4 + text_w)
  r.ImGui_TextWrapped(ctx, n.text)
  r.ImGui_PopTextWrapPos(ctx)
  r.ImGui_PopStyleColor(ctx)
  n.hovered = r.ImGui_IsWindowHovered(ctx)
  if n.detail and n.hovered and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, n.detail) end
  r.ImGui_SetCursorPos(ctx, w - pad - close_w, math.floor((h - close_w) / 2))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(p.raised))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), SidebarCol(mix(p.raised, p.accent, 0.4)))
  local bx, by = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##notice_close", close_w, close_w) then mixer_state.notice = nil end
  local close_hovered = r.ImGui_IsItemHovered(ctx)
  r.ImGui_PopStyleColor(ctx, 3)
  DrawSidebarIcon(dl, "close", bx + close_w / 2, by + close_w / 2, SidebarCol(close_hovered and p.ink or p.soft))
  if close_hovered then r.ImGui_SetTooltip(ctx, "Close") end
  r.ImGui_End(ctx)
 end
 r.ImGui_PopStyleVar(ctx, 3)
 r.ImGui_PopStyleColor(ctx, 2)
end

-- ---------------------------------------------------------------- Track tab

local function DrawMixerSidebar(mixer_ctx, sidebar_width, project_mixer_tracks)
 local sidebar_mode = settings.simple_mixer_sidebar_mode or "track"
 r.ImGui_Spacing(mixer_ctx)
 if sidebar_mode == "params" then
  DrawMixerSidebarParams(mixer_ctx, sidebar_width)
  return
 end
 if sidebar_mode == "show" then
  DrawMixerSidebarShow(mixer_ctx, sidebar_width)
  return
 end
 if sidebar_mode == "presets" then
  DrawMixerSidebarPresets(mixer_ctx, sidebar_width)
  return
 end

 -- the selected track first: that is what this tab is used for most
 local num_sel = r.CountSelectedTracks(0)
 local sel_track = num_sel == 1 and r.GetSelectedTrack(0, 0) or nil
 if sel_track then
  local track_num = math.floor(r.GetMediaTrackInfo_Value(sel_track, "IP_TRACKNUMBER"))
  local _, sel_track_name = r.GetTrackName(sel_track)
  local track_color = r.GetTrackColor(sel_track)
  local cx, cy = r.ImGui_GetCursorScreenPos(mixer_ctx)
  local draw_list = r.ImGui_GetWindowDrawList(mixer_ctx)
  local text_h = r.ImGui_GetTextLineHeight(mixer_ctx)
  local bar_w = math.max(1, (r.ImGui_GetContentRegionAvail(mixer_ctx)))
  local name_label = track_num .. ": " .. sel_track_name
  if track_color ~= 0 then
   local rv, gv, bv = r.ColorFromNative(track_color)
   local bg_col = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 0.35)
   local left_col = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
   r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + bar_w, cy + text_h + 6, bg_col, 3)
   r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + 3, cy + text_h + 6, left_col, 0)
  else
   local c = MixerSidebarColors()
   r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + bar_w, cy + text_h + 6, SidebarCol(c.raised), 3)
   r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + 3, cy + text_h + 6, SidebarCol(c.accent), 0)
  end
  r.ImGui_SetCursorScreenPos(mixer_ctx, cx + 8, cy + 3)
  r.ImGui_Text(mixer_ctx, name_label)
  r.ImGui_SetCursorScreenPos(mixer_ctx, cx, cy + text_h + 8)
  r.ImGui_Spacing(mixer_ctx)
  if DrawSectionHeader(mixer_ctx, "Input", "simple_mixer_input_open", sidebar_width) then
   InputSelector:Draw(mixer_ctx, sel_track)
  end
  if DrawSectionHeader(mixer_ctx, "Output", "simple_mixer_output_open", sidebar_width) then
   OutputSelector:Draw(mixer_ctx, sel_track)
  end
  if DrawSectionHeader(mixer_ctx, "Input FX", "simple_mixer_inputfx_open", sidebar_width) then
   r.ImGui_Indent(mixer_ctx, 5)
   local input_fx_count = r.TrackFX_GetRecCount(sel_track)
   local all_infx_enabled = true
   for i = 0, input_fx_count - 1 do
    if not r.TrackFX_GetEnabled(sel_track, 0x1000000 + i) then
     all_infx_enabled = false
     break
    end
   end
   if input_fx_count == 0 then all_infx_enabled = false end
   local rv_infx, new_infx = r.ImGui_Checkbox(mixer_ctx, "All enabled", all_infx_enabled)
   if rv_infx then
    for i = 0, input_fx_count - 1 do
     r.TrackFX_SetEnabled(sel_track, 0x1000000 + i, new_infx)
    end
   end
   if r.ImGui_IsItemHovered(mixer_ctx) then
    r.ImGui_SetTooltip(mixer_ctx, "Enable/Bypass all Input FX at once")
   end
   r.ImGui_AlignTextToFramePadding(mixer_ctx)
   r.ImGui_Text(mixer_ctx, input_fx_count == 1 and "1 FX" or (input_fx_count .. " FX"))
   r.ImGui_SameLine(mixer_ctx)
   if r.ImGui_Button(mixer_ctx, "Open chain##ShowInputFX") then
    r.SetOnlyTrackSelected(sel_track)
    r.Main_OnCommand(40844, 0)
   end
   if r.ImGui_IsItemHovered(mixer_ctx) then
    r.ImGui_SetTooltip(mixer_ctx, "Open the Input FX chain (add FX there)")
   end
   if input_fx_count > 0 then
    r.ImGui_Spacing(mixer_ctx)
    local fx_w = math.max(1, (r.ImGui_GetContentRegionAvail(mixer_ctx)))
    for i = 0, input_fx_count - 1 do
     local _, fx_name = r.TrackFX_GetFXName(sel_track, 0x1000000 + i, "")
     local short_name = fx_name:match("^[^%(]+") or fx_name
     if #short_name > 15 then short_name = short_name:sub(1, 14) .. "..." end
     local fx_enabled = r.TrackFX_GetEnabled(sel_track, 0x1000000 + i)
     r.ImGui_PushID(mixer_ctx, "infx" .. i)
     local btn_color = fx_enabled and 0x4A7A4AFF or 0x7A4A4AFF
     r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), btn_color)
     local alt_held = r.ImGui_IsKeyDown(mixer_ctx, r.ImGui_Mod_Alt())
     if r.ImGui_Button(mixer_ctx, short_name, fx_w, 0) then
      if alt_held then
       r.TrackFX_Delete(sel_track, 0x1000000 + i)
      else
       r.TrackFX_SetOpen(sel_track, 0x1000000 + i, true)
      end
     end
     r.ImGui_PopStyleColor(mixer_ctx, 1)
     if r.ImGui_IsItemClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
      r.TrackFX_SetEnabled(sel_track, 0x1000000 + i, not fx_enabled)
     end
     if r.ImGui_IsItemHovered(mixer_ctx) then
      r.ImGui_SetTooltip(mixer_ctx, fx_name .. "\nClick: open\nAlt+Click: delete\nRight-click: bypass")
     end
     r.ImGui_PopID(mixer_ctx)
    end
   end
   r.ImGui_Unindent(mixer_ctx, 5)
  end
  if DrawSectionHeader(mixer_ctx, "Record Mode", "simple_mixer_recmode_open", sidebar_width) then
   RecordModeSelector:Draw(mixer_ctx, sel_track)
  end
 else
  DrawSidebarTitle(mixer_ctx, "Selected track")
  DrawSidebarHint(mixer_ctx, num_sel == 0 and "Select a track to set its input, output and record mode."
   or "Select one track to set its input, output and record mode.")
 end

 r.ImGui_Spacing(mixer_ctx)
 r.ImGui_Spacing(mixer_ctx)
 DrawSidebarTitle(mixer_ctx, "Tracks in mixer")
 local btn_spacing = 4
 local avail_w = math.max(1, (r.ImGui_GetContentRegionAvail(mixer_ctx)))
 local btn_width = math.floor((avail_w - btn_spacing * 2) / 3)
 if r.ImGui_Button(mixer_ctx, "+ Sel##addsel", btn_width) then MixerAddSelectedTracks(project_mixer_tracks) end
 if r.ImGui_IsItemHovered(mixer_ctx) then r.ImGui_SetTooltip(mixer_ctx, "Add the selected tracks to the mixer") end
 r.ImGui_SameLine(mixer_ctx, 0, btn_spacing)
 if r.ImGui_Button(mixer_ctx, "+ All##addall", btn_width) then MixerAddAllTracks(project_mixer_tracks) end
 if r.ImGui_IsItemHovered(mixer_ctx) then r.ImGui_SetTooltip(mixer_ctx, "Add all tracks of the project to the mixer\n(and unhide them)") end
 r.ImGui_SameLine(mixer_ctx, 0, btn_spacing)
 if r.ImGui_Button(mixer_ctx, "Clear##clearall", avail_w - (btn_width + btn_spacing) * 2) then
  project_mixer_tracks = {}
  SaveProjectMixerTracks(project_mixer_tracks)
 end
 if r.ImGui_IsItemHovered(mixer_ctx) then r.ImGui_SetTooltip(mixer_ctx, "Remove all tracks from the mixer\n(the tracks stay in the project)") end
 do
  local rv_aa, new_aa = r.ImGui_Checkbox(mixer_ctx, "Auto-add new##autoaddnew", settings.simple_mixer_auto_add_new_tracks or false)
  if rv_aa then
   settings.simple_mixer_auto_add_new_tracks = new_aa
   SaveMixerSettings()
  end
  if r.ImGui_IsItemHovered(mixer_ctx) then
   r.ImGui_SetTooltip(mixer_ctx, "Automatically add tracks to the mixer when they are created in REAPER")
  end
 end

 do
  local cue_tracks = CueBus.ScanTracks()
  if #cue_tracks > 0 then
   r.ImGui_Spacing(mixer_ctx)
   r.ImGui_Spacing(mixer_ctx)
   DrawSidebarTitle(mixer_ctx, "Cue bus")
   local active_guid = mixer_state.cue_mode_guid or ""
   if r.ImGui_RadioButton(mixer_ctx, "Main##cue_main", active_guid == "") then
    mixer_state.cue_mode_guid = ""
    settings.simple_mixer_cue_mode_guid = ""
    SaveMixerSettings()
   end
   for _, ct in ipairs(cue_tracks) do
    local is_active = active_guid == ct.guid
    if r.ImGui_RadioButton(mixer_ctx, ct.label .. "##cue_" .. ct.guid, is_active) then
     mixer_state.cue_mode_guid = ct.guid
     settings.simple_mixer_cue_mode_guid = ct.guid
     SaveMixerSettings()
    end
    r.ImGui_SameLine(mixer_ctx, 0, 6)
    local cue_colors = settings.simple_mixer_cue_colors or {}
    local cur_col = cue_colors[ct.guid] or settings.simple_mixer_cue_fader_color or 0xE06C75FF
    cur_col = (cur_col & 0xFFFFFF00) | 0xFF
    local rv_col, new_col = r.ImGui_ColorEdit4(mixer_ctx, "##cuecol_" .. ct.guid, cur_col, r.ImGui_ColorEditFlags_NoInputs())
    if rv_col then
     if not settings.simple_mixer_cue_colors then settings.simple_mixer_cue_colors = {} end
     settings.simple_mixer_cue_colors[ct.guid] = (new_col & 0xFFFFFF00) | 0xFF
     SaveMixerSettings()
    end
    if is_active then
     local cue_t = r.BR_GetMediaTrackByGUID(0, ct.guid)
     if cue_t then
      r.ImGui_Spacing(mixer_ctx)
      if r.ImGui_Button(mixer_ctx, "Copy main mix to cue", math.max(1, (r.ImGui_GetContentRegionAvail(mixer_ctx)))) then
       CueBus.CopyFromMain(cue_t, project_mixer_tracks)
      end
      if r.ImGui_IsItemHovered(mixer_ctx) then
       r.ImGui_SetTooltip(mixer_ctx, "Copies current main fader levels as\nsend volumes to this cue bus.")
      end
      r.ImGui_Spacing(mixer_ctx)
     end
    end
   end
  end
 end
end

local simple_mixer_last_clicked_track_idx = nil
local simple_mixer_track_fx_heights = {}

local function DrawRoutingIndicator(ctx, draw_list, x, y, width, track, track_guid)
 local routing_order = settings.simple_mixer_strip_routing_order or 0
 local show_eq = settings.simple_mixer_show_eq
 local show_comp = settings.simple_mixer_show_compressor
 local show_lim = settings.simple_mixer_show_limiter
 if not (show_eq or show_comp or show_lim) then return 0 end
 local has_strip_fx = false
 local strip_enabled = false
 local eq_bypassed = true
 local comp_bypassed = true
 local lim_bypassed = true
 if track then
  local fx_index = FindChannelStripFX(track, track_guid)
  if fx_index and fx_index >= 0 then
     has_strip_fx = true
     strip_enabled = r.TrackFX_GetEnabled(track, fx_index)
   eq_bypassed = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.EQ_BYPASS) < 0.5
   comp_bypassed = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.COMP_BYPASS) < 0.5
   lim_bypassed = r.TrackFX_GetParam(track, fx_index, STRIP_OFFSET.LIM_BYPASS) < 0.5
  end
 end
 local routing_labels = {
  [0] = {"EQ", "Comp", "Limit"},
  [1] = {"Comp", "EQ", "Limit"},
  [2] = {"EQ", "Limit", "Comp"},
  [3] = {"Comp", "Limit", "EQ"},
  [4] = {"Limit", "EQ", "Comp"},
  [5] = {"Limit", "Comp", "EQ"}
 }
 local labels = routing_labels[routing_order] or routing_labels[0]
 local indicator_height = 18
 local font_size = 7
 local title_font_size = 6
 local title_str = "TKCS 25-ECL"
 local base_title_w = r.ImGui_CalcTextSize(ctx, title_str)
 local title_scale = title_font_size / r.ImGui_GetFontSize(ctx)
 local title_w = base_title_w * title_scale
 local title_x = x + (width - title_w) / 2
 local title_y = y + 1
 r.ImGui_DrawList_AddTextEx(draw_list, nil, title_font_size, title_x, title_y, MixerTone(0x666666FF), title_str)
 local scale = font_size / r.ImGui_GetFontSize(ctx)
 local separator = " > "
 local sep_w = r.ImGui_CalcTextSize(ctx, separator) * scale
 local total_w = 0
 for i, lbl in ipairs(labels) do
  total_w = total_w + r.ImGui_CalcTextSize(ctx, lbl) * scale
  if i < #labels then total_w = total_w + sep_w end
 end
 local text_x = x + (width - total_w) / 2
 local text_y = y + 9
 for i, lbl in ipairs(labels) do
  local is_visible = (lbl == "EQ" and show_eq) or (lbl == "Comp" and show_comp) or (lbl == "Limit" and show_lim)
    local is_active = false
  local is_bypassed = (lbl == "EQ" and eq_bypassed) or (lbl == "Comp" and comp_bypassed) or (lbl == "Limit" and lim_bypassed)
    if has_strip_fx and strip_enabled and not is_bypassed then
     is_active = true
    end
  local label_color
  if not is_visible then
   label_color = 0xFFFFFFFF
    elseif is_active then
   label_color = 0x00FF00FF
    else
     label_color = 0xFF8800FF
  end
  if MixerThemeStyle() then
   local m = MixerModernColors()
   label_color = not is_visible and m.dim or (is_active and m.accent or m.warn)
  end
  local lbl_w = r.ImGui_CalcTextSize(ctx, lbl) * scale
  r.ImGui_DrawList_AddTextEx(draw_list, nil, font_size, text_x, text_y, label_color, lbl)
  text_x = text_x + lbl_w
  if i < #labels then
   r.ImGui_DrawList_AddTextEx(draw_list, nil, font_size, text_x, text_y, MixerTone(0x666666FF), separator)
   text_x = text_x + sep_w
  end
 end
 return indicator_height
end

local IconBrowser
do
 local ok, mod = pcall(require, "icon_browser")
 if ok and type(mod) == "table" then
  IconBrowser = mod
 else
  IconBrowser = { show_window = false, SetBrowseMode = function(_) end, Show = function() end }
 end
end
function GetMixerIconPath(track)
 local _, ext_icon = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. TCP_ICON_EXT_KEY, "", false)
 if ext_icon ~= "" then return ext_icon end
 local _, icon = r.GetSetMediaTrackInfo_String(track, "P_ICON", "", false)
 return icon ~= "" and icon or nil
end
function ClearTrackIconCache(track)
 local guid = r.GetTrackGUID(track)
 if guid then
  simple_mixer_track_icon_cache[guid] = nil
  simple_mixer_track_icon_paths[guid] = nil
 end
end

local track_lock_cache = {}
function IsTrackLocked(track)
 local guid = r.GetTrackGUID(track)
 local now = r.time_precise()
 local entry = track_lock_cache[guid]
 if entry and (now - entry.t) < entry.ttl then
  return entry.locked
 end
 local _, chunk = r.GetTrackStateChunk(track, "", false)
 local locked = false
 if chunk then
  local lock_val = chunk:match("\nLOCK (%d+)")
  if lock_val and (tonumber(lock_val) or 0) > 0 then
   locked = true
  end
 end
 track_lock_cache[guid] = { t = now, locked = locked, ttl = 30.0 + math.random() * 5.0 }
 return locked
end

function _IsTrackGUIDAlive(guid)
 if type(guid) ~= "string" or guid == "" then return false end
 if not r.BR_GetMediaTrackByGUID then return true end
 return r.BR_GetMediaTrackByGUID(0, guid) ~= nil
end

function _PruneMapChunk(map, st, cursor_key, max_steps, should_remove)
 if type(map) ~= "table" then return 0 end
 st.cursors = st.cursors or {}
 local cur = st.cursors[cursor_key]
 if cur ~= nil and map[cur] == nil then cur = nil end
 local k = (cur == nil) and next(map) or next(map, cur)
 local n = 0
 while k ~= nil and n < max_steps do
    local v = map[k]
    local nk = next(map, k)
    if should_remove(k, v) then
     map[k] = nil
    end
    n = n + 1
    k = nk
 end
 st.cursors[cursor_key] = k
 return n
end

function RunLightCachePrune(now)
 mixer_state.cache_prune_state = mixer_state.cache_prune_state or { last_run = 0, phase = 1, cursors = {} }
 local st = mixer_state.cache_prune_state
 if (now - (st.last_run or 0)) < 0.05 then return end
 st.last_run = now
 local phase = st.phase or 1
 local max_steps = 20

 if phase == 1 then
    _PruneMapChunk(_fx_param_cache, st, "fx", max_steps, function(_, entry)
     local last = entry and entry.last_touch
     if type(last) ~= "number" then
        local fallback = -1
        if entry and type(entry.enabled_t) == "number" and entry.enabled_t > fallback then fallback = entry.enabled_t end
        if entry and entry.ts then
         for _, ts in pairs(entry.ts) do
            if type(ts) == "number" and ts > fallback then fallback = ts end
         end
        end
        last = fallback
     end
     return type(last) ~= "number" or (now - last) > 4.0
    end)
 elseif phase == 2 then
    _PruneMapChunk(simple_mixer_meter_data, st, "meter", max_steps, function(guid)
     return not _IsTrackGUIDAlive(guid)
    end)
    _PruneMapChunk(simple_mixer_vu_data, st, "vu", max_steps, function(guid)
     return not _IsTrackGUIDAlive(guid)
    end)
 elseif phase == 3 then
    _PruneMapChunk(vu_jsfx_cache, st, "vufx", max_steps, function(guid)
     local dead = not _IsTrackGUIDAlive(guid)
     if dead then vu_track_slots[guid] = nil end
     return dead
    end)
    _PruneMapChunk(vu_track_slots, st, "vuslot", max_steps, function(guid)
     return not _IsTrackGUIDAlive(guid)
    end)
 elseif phase == 4 then
    _PruneMapChunk(simple_mixer_track_icon_cache, st, "icon_cache", max_steps, function(guid)
     local dead = not _IsTrackGUIDAlive(guid)
     if dead then simple_mixer_track_icon_paths[guid] = nil end
     return dead
    end)
    _PruneMapChunk(simple_mixer_track_icon_paths, st, "icon_paths", max_steps, function(guid)
     return not _IsTrackGUIDAlive(guid)
    end)
 elseif phase == 5 then
    _PruneMapChunk(track_lock_cache, st, "lock", max_steps, function(guid, entry)
     return (not _IsTrackGUIDAlive(guid)) or (entry and entry.t and (now - entry.t) > 120.0)
    end)
    _PruneMapChunk(mixer_state.sendrecv_expanded or {}, st, "sendrecv", max_steps, function(guid)
     return not _IsTrackGUIDAlive(guid)
    end)
 elseif phase == 6 then
  local cache = mixer_state.fx_screenshot_cache or {}
    _PruneMapChunk(cache, st, "shot_cache", max_steps, function(_, entry)
     local t = type(entry) == "table" and entry.t or nil
     return type(t) ~= "number" or (now - t) > 900
    end)
  local missing = mixer_state.fx_screenshot_missing or {}
    _PruneMapChunk(missing, st, "shot_missing", max_steps, function(_, t)
     return type(t) ~= "number" or (now - t) > 900
    end)
 end

 st.phase = (phase % 6) + 1
end

function DrawLockIcon(draw_list, x, y, size, color)
 local body_h = size * 0.55
 local body_w = size * 0.75
 local body_x = x + (size - body_w) / 2
 local body_y = y + size - body_h
 r.ImGui_DrawList_AddRectFilled(draw_list, body_x, body_y, body_x + body_w, body_y + body_h, color, 1)
 local shackle_r = body_w * 0.32
 local shackle_cx = x + size / 2
 local shackle_cy = body_y
 local thickness = math.max(1, size * 0.12)
 r.ImGui_DrawList_PathArcTo(draw_list, shackle_cx, shackle_cy, shackle_r, math.pi, math.pi * 2, 12)
 r.ImGui_DrawList_PathStroke(draw_list, color, 0, thickness)
end

function DrawFolderIcon(draw_list, x, y, size, color)
 local w = size * 0.95
 local h = size * 0.7
 local fx = x + (size - w) / 2
 local fy = y + (size - h) / 2
 local tab_w = w * 0.4
 local tab_h = h * 0.22
 r.ImGui_DrawList_AddRectFilled(draw_list, fx, fy, fx + tab_w, fy + tab_h + 1, color, 1)
 r.ImGui_DrawList_AddRectFilled(draw_list, fx, fy + tab_h, fx + w, fy + h, color, 1)
end

function DrawFolderEndIcon(draw_list, x, y, size, color)
 local w = size * 0.95
 local h = size * 0.7
 local fx = x + (size - w) / 2
 local fy = y + (size - h) / 2
 local tab_w = w * 0.4
 local tab_h = h * 0.22
 r.ImGui_DrawList_AddRectFilled(draw_list, fx + w - tab_w, fy, fx + w, fy + tab_h + 1, color, 1)
 r.ImGui_DrawList_AddRectFilled(draw_list, fx, fy + tab_h, fx + w, fy + h, color, 1)
 local arrow_size = h * 0.35
 local ax = fx + w * 0.5
 local ay = fy + h * 0.55
 r.ImGui_DrawList_AddTriangleFilled(draw_list, ax - arrow_size * 0.5, ay - arrow_size * 0.4, ax + arrow_size * 0.5, ay - arrow_size * 0.4, ax, ay + arrow_size * 0.5, color)
end

function GetSeparatorColorForTrack(track, fallback)
 local brightness = settings.simple_mixer_track_separator_brightness or 1.0
 if settings.simple_mixer_track_separator_use_track_color and track then
  local tc = r.GetTrackColor(track)
  if tc and tc ~= 0 then
   local rv, gv, bv = r.ColorFromNative(tc)
   return r.ImGui_ColorConvertDouble4ToU32(rv/255 * brightness, gv/255 * brightness, bv/255 * brightness, 1.0)
  end
 end
 local col = fallback or settings.simple_mixer_track_separator_color or 0x606060FF
 local r_comp = ((col / 0x1000000) % 0x100) / 255
 local g_comp = ((col / 0x10000) % 0x100) / 255
 local b_comp = ((col / 0x100) % 0x100) / 255
 return r.ImGui_ColorConvertDouble4ToU32(r_comp * brightness, g_comp * brightness, b_comp * brightness, 1.0)
end

function GetTrackBlockEnd(start_idx)
 local depth = 0
 local total = r.CountTracks(0)
 local i = start_idx
 while i < total do
  local t = r.GetTrack(0, i)
  local fd = r.GetMediaTrackInfo_Value(t, "I_FOLDERDEPTH")
  depth = depth + fd
  if depth <= 0 then return i end
  i = i + 1
 end
 return total - 1
end

function FindTrackByGUID(guid)
 if not guid or guid == "" then return nil, -1 end
 local total = r.CountTracks(0)
 for i = 0, total - 1 do
  local t = r.GetTrack(0, i)
  if r.GetTrackGUID(t) == guid then return t, i end
 end
 return nil, -1
end

function MoveTrackBlock(src_guid, target_track)
 local src_track, src_idx = FindTrackByGUID(src_guid)
 if not src_track or not target_track or not r.ValidatePtr(target_track, "MediaTrack*") then return end
 local tgt_idx = math.floor(r.GetMediaTrackInfo_Value(target_track, "IP_TRACKNUMBER")) - 1
 local block_end = GetTrackBlockEnd(src_idx)
 local block_size = block_end - src_idx + 1
 if tgt_idx >= src_idx and tgt_idx <= block_end then return end
 local final_tgt
 if tgt_idx > block_end then
  final_tgt = tgt_idx + 1
 else
  final_tgt = tgt_idx
 end
 r.PreventUIRefresh(1)
 r.Undo_BeginBlock()
 local saved_sel = {}
 for i = 0, r.CountTracks(0) - 1 do
  local t = r.GetTrack(0, i)
  if r.IsTrackSelected(t) then saved_sel[#saved_sel + 1] = t end
 end
 r.Main_OnCommand(40297, 0)
 for i = src_idx, block_end do
  r.SetTrackSelected(r.GetTrack(0, i), true)
 end
 r.ReorderSelectedTracks(final_tgt, 0)
 r.Main_OnCommand(40297, 0)
 for _, t in ipairs(saved_sel) do
  if r.ValidatePtr(t, "MediaTrack*") then r.SetTrackSelected(t, true) end
 end
 r.Undo_EndBlock("TK Mixer: Reorder tracks", -1)
 r.PreventUIRefresh(-1)
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
end

-- The strip in the track colour (MixerStripTint), under everything else. The height is
-- the one the strip had in the last frame
function MixerStripBackground(ctx, track, idx, w, h)
 local fill = track and MixerStripTint(track) or nil
 mixer_state.strip_fill = fill
 if not fill then return end
 local x, y = r.ImGui_GetCursorScreenPos(ctx)
 h = mixer_state.strip_heights and mixer_state.strip_heights[idx] or h
 r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x, y, x + w, y + h, fill, 3)
end

function DrawMixerChannel(ctx, track, track_name, idx, track_width, base_slider_height, is_master, show_remove_button, show_fx_handle, folder_info)
 local should_remove = false
 local should_delete = false
 local should_delete_selected = false
if (not is_master) then
  if r.ImGui_IsRectVisible then
   local visible = r.ImGui_IsRectVisible(ctx, track_width, base_slider_height)
   if not visible then
    if settings.simple_mixer_show_cables and settings.simple_mixer_show_sendrecv and not settings.simple_mixer_sendrecv_collapsed and mixer_state.cable_anchors and track then
     local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
     local guid = r.GetTrackGUID(track)
     if guid then
      mixer_state.cable_anchors[guid] = {
       x = cx + track_width * 0.5,
       y = cy + base_slider_height * 0.5,
       track = track,
       is_master = is_master,
       offscreen = 1,
      }
     end
    end
    r.ImGui_Dummy(ctx, track_width, base_slider_height)
    return should_remove, should_delete, should_delete_selected
   end
  end
 end
 folder_info = folder_info or {}
 local is_folder = folder_info.is_folder or false
 local is_child = folder_info.is_child or false
 local folder_color = folder_info.folder_color or 0
 local is_locked = (not is_master) and IsTrackLocked(track)
 
 local track_guid_for_fx = is_master and "master" or r.GetTrackGUID(track)

 local _cue_track = (not is_master) and CueBus.GetActiveCueTrack() or nil
 local _is_cue_mode = _cue_track ~= nil and track ~= _cue_track
 local _is_cue_master = _cue_track ~= nil and track == _cue_track
 local track_fx_height = 0
 local fx_divider_height = 0
 if settings.simple_mixer_show_fx_slots and not settings.simple_mixer_fx_section_collapsed then
  track_fx_height = (mixer_state.track_fx_heights[track_guid_for_fx] or settings.simple_mixer_fx_section_height or 80) + 4
  fx_divider_height = 6
 end
 local track_number_height = 18
 local vu_meter_height = 0
 if settings.simple_mixer_show_vu_meter then
  vu_meter_height = 49 + 4
 end
 local comp_module_height = 0
 if settings.simple_mixer_show_compressor then
  comp_module_height = MixerModuleHeight("comp", track_guid_for_fx) + 4
 end
 local lim_module_height = 0
 if settings.simple_mixer_show_limiter then
  lim_module_height = MixerModuleHeight("lim", track_guid_for_fx) + 4
 end
 local trim_module_height = 0
 if settings.simple_mixer_show_trim then
  trim_module_height = MixerModuleHeight("trim") + 4
 end
 local eq_module_height = 0
 if settings.simple_mixer_show_eq then
  eq_module_height = MixerModuleHeight("eq", track_guid_for_fx) + 4
 end
 if (settings.simple_mixer_modules_scroll_enabled or false) and (settings.simple_mixer_show_eq or settings.simple_mixer_show_compressor or settings.simple_mixer_show_limiter) then
  comp_module_height = 0
  lim_module_height = 0
  -- the area, the bar under it, and the item spacing after each (4 px)
  eq_module_height = MixerModulesHeightFor(track_guid_for_fx) + 4 + MIXER_MODULES_HANDLE + 4
 end
 local rms_height = 0
 if settings.simple_mixer_show_rms then
  rms_height = 24
 end
 local pan_height = 0
 if settings.simple_mixer_show_pan then
  pan_height = 14
 end
 local width_height = 0
 if settings.simple_mixer_show_width then
  width_height = 14
 end
 local volume_height = 0
 if settings.simple_mixer_show_volume then
  volume_height = 14
 end
 local buttons_height = 0
 if settings.simple_mixer_show_track_buttons then
  buttons_height = MixerTrackButtonsHeight() + 4
 end
 local fx_handle_height = 0
 if settings.simple_mixer_show_fx_slots and show_fx_handle then
  fx_handle_height = 8
 end
 local name_height = 20
 
 local icon_section_height = 0
 if settings.simple_mixer_show_track_icons and settings.simple_mixer_track_icon_position == "section" and not is_master then
  icon_section_height = (settings.simple_mixer_track_icon_section_height or 40) + 4
 end
 
 local routing_indicator_height = 0
 local has_strip_modules = settings.simple_mixer_show_eq or settings.simple_mixer_show_compressor or settings.simple_mixer_show_limiter
 if has_strip_modules then
  routing_indicator_height = 18 + 4
 end

 local sendrecv_height = 0
 local sendrecv_divider_height = 0
 local patch_bar_height = 0
 if settings.simple_mixer_show_sendrecv and not settings.simple_mixer_sendrecv_collapsed then
    local sendrecv_section_height = mixer_state.track_sendrecv_heights[track_guid_for_fx] or settings.simple_mixer_sendrecv_section_height or 72
    sendrecv_height = sendrecv_section_height + 4
    sendrecv_divider_height = 6
    if settings.simple_mixer_show_cables then
     patch_bar_height = 8
    end
 end
 local sendrecv_handle_height = 0
 if settings.simple_mixer_show_sendrecv then
    sendrecv_handle_height = settings.simple_mixer_sendrecv_collapsed and 12 or 8
 end
 
 local fixed_padding = 14
 if not settings.simple_mixer_show_fx_slots then
  fixed_padding = fixed_padding - 4
 elseif not settings.simple_mixer_fx_section_collapsed then
  fixed_padding = fixed_padding - 4
 end
 local slider_height = base_slider_height - track_fx_height - track_number_height - vu_meter_height - comp_module_height - lim_module_height - trim_module_height - eq_module_height - fx_divider_height - sendrecv_height - sendrecv_divider_height - sendrecv_handle_height - patch_bar_height - rms_height - pan_height - width_height - volume_height - buttons_height - fx_handle_height - name_height - routing_indicator_height - icon_section_height - fixed_padding
 if slider_height < 50 then slider_height = 50 end
 
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), settings.simple_mixer_channel_rounding or 0)
 r.ImGui_BeginGroup(ctx)
 r.ImGui_PushID(ctx, is_master and "master" or idx)
 MixerStripBackground(ctx, not is_master and track, idx, track_width, base_slider_height)

 if not is_master then
  local track_number = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
  local track_number_str = tostring(track_number)
  local is_selected = r.IsTrackSelected(track)
  local bg_color = MixerTone(0x404040FF)
  local track_color_bg = GetChannelTrackColor(track, 0.9, is_selected, 0.4)
  if track_color_bg then
   bg_color = track_color_bg
  elseif is_selected then
   bg_color = MixerTone(0x606060FF)
  end
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local num_height = 18
    local is_cue_track = track_name and track_name:sub(1, 4) == "CUE:"
  if MixerModern() then
   MixerModernNumberBar(draw_list, cx, cy, track_width, num_height, track, is_selected)
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + track_width, cy + num_height, bg_color, 2)
  end
    if is_cue_track then
   local cue_colors = settings.simple_mixer_cue_colors or {}
   local cue_col = (cue_colors[r.GetTrackGUID(track)] or settings.simple_mixer_cue_fader_color or 0xE06C75FF)
   local cr, cg, cb = r.ImGui_ColorConvertU32ToDouble4(cue_col)
   r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + track_width, cy + num_height, r.ImGui_ColorConvertDouble4ToU32(cr, cg, cb, 0.35), 2)
     local cue_badge_text = "CUE"
     if track_width <= 72 then cue_badge_text = "C" end
     if track_width <= 54 then cue_badge_text = "" end
     if cue_badge_text ~= "" then
        r.ImGui_DrawList_AddText(draw_list, cx + 3, cy + (num_height - r.ImGui_GetTextLineHeight(ctx)) / 2, MixerThemeStyle() and MixerModernColors().ink or 0xFFFFFFFF, cue_badge_text)
     end
     if _is_cue_master then
        local lamp_x = cx + track_width - 8
        local lamp_y = cy + num_height * 0.5
        r.ImGui_DrawList_AddCircleFilled(draw_list, lamp_x, lamp_y, 4.0, 0x003300FF, 12)
        r.ImGui_DrawList_AddCircleFilled(draw_list, lamp_x, lamp_y, 2.5, 0x33FF33FF, 12)
     end
  end
  local text_w = r.ImGui_CalcTextSize(ctx, track_number_str)
  local text_x = cx + (track_width - text_w) / 2
  local text_y = cy + (num_height - r.ImGui_GetTextLineHeight(ctx)) / 2
  local text_color = MixerModern() and MixerModernColors().ink or GetChannelTextColor(track)
  if MixerModern() then text_y = text_y + 1 end -- below the stripe
  r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, track_number_str)
  if is_locked then
   local icon_size = num_height - 6
   local icon_x = cx + track_width - icon_size - 3
   local icon_y = cy + (num_height - icon_size) / 2
   DrawLockIcon(draw_list, icon_x, icon_y, icon_size, text_color)
  end
  if is_folder then
   local icon_size = num_height - 6
   local icon_x = cx + 3
   local icon_y = cy + (num_height - icon_size) / 2
   DrawFolderIcon(draw_list, icon_x, icon_y, icon_size, text_color)
  end
  if folder_info.is_last_in_folder then
   local icon_size = num_height - 6
   local right_offset = is_locked and (icon_size + 6) or 3
   local icon_x = cx + track_width - icon_size - right_offset
   local icon_y = cy + (num_height - icon_size) / 2
   DrawFolderEndIcon(draw_list, icon_x, icon_y, icon_size, text_color)
  end
  r.ImGui_SetCursorScreenPos(ctx, cx, cy)
  r.ImGui_InvisibleButton(ctx, "##track_num_" .. track_number_str, track_width, num_height)
  if r.ImGui_BeginDragDropSource(ctx) then
   r.ImGui_SetDragDropPayload(ctx, "TK_TRACK_REORDER", r.GetTrackGUID(track))
   local label = "Move: " .. (track_name ~= "" and track_name or ("Track " .. track_number_str))
   r.ImGui_Text(ctx, label)
   r.ImGui_EndDragDropSource(ctx)
  end
  if r.ImGui_BeginDragDropTarget(ctx) then
   local accepted, payload = r.ImGui_AcceptDragDropPayload(ctx, "TK_TRACK_REORDER")
   if accepted and payload and payload ~= "" then
    MoveTrackBlock(payload, track)
   end
   r.ImGui_EndDragDropTarget(ctx)
  end
  if r.ImGui_IsItemClicked(ctx, 0) then
   local folder_icon_clicked = false
   if is_folder then
    local mx, my = r.ImGui_GetMousePos(ctx)
    local icon_size = num_height - 6
    local icon_x = cx + 3
    local icon_y = cy + (num_height - icon_size) / 2
    if mx >= icon_x and mx <= icon_x + icon_size and my >= icon_y and my <= icon_y + icon_size then
     folder_icon_clicked = true
     local folder_guid = r.GetTrackGUID(track)
     mixer_state.collapsed_folders[folder_guid] = not (mixer_state.collapsed_folders[folder_guid] or false)
    end
   end
   if not folder_icon_clicked then
    local ctrl = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
    local shift = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
    local track_idx = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1
    if shift and mixer_state.last_clicked_track_idx then
     local from_idx = math.min(mixer_state.last_clicked_track_idx, track_idx)
     local to_idx = math.max(mixer_state.last_clicked_track_idx, track_idx)
     for i = from_idx, to_idx do
      local t = r.GetTrack(0, i)
      if t then r.SetTrackSelected(t, true) end
     end
    elseif ctrl then
     r.SetTrackSelected(track, not r.IsTrackSelected(track))
    else
     r.SetOnlyTrackSelected(track)
    end
    mixer_state.last_mixer_selection_signature = mixer_state.GetSelectedTrackSignature()
    mixer_state.last_clicked_track_idx = track_idx
   end
  end
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
   r.ImGui_OpenPopup(ctx, "FaderContextMenu##" .. idx)
  end
  
  if is_locked then r.ImGui_BeginDisabled(ctx) end
  
  if settings.simple_mixer_show_vu_meter then
   local vu_cx, vu_cy = r.ImGui_GetCursorScreenPos(ctx)
   local track_guid = r.GetTrackGUID(track)
   local vu_height = DrawVUMeter(ctx, draw_list, vu_cx, vu_cy, track_width, settings.simple_mixer_vu_height or 8, track_guid, track)
   if vu_height > 0 then
    r.ImGui_Dummy(ctx, track_width, vu_height)
   end
  end
  
  if has_strip_modules then
   local ri_cx, ri_cy = r.ImGui_GetCursorScreenPos(ctx)
   local track_guid = r.GetTrackGUID(track)
   local ri_h = DrawRoutingIndicator(ctx, draw_list, ri_cx, ri_cy, track_width, track, track_guid)
   if ri_h > 0 then
    r.ImGui_Dummy(ctx, track_width, ri_h)
   end
  end
  
  if settings.simple_mixer_show_trim then
   local trim_cx, trim_cy = r.ImGui_GetCursorScreenPos(ctx)
   local track_guid = r.GetTrackGUID(track)
   local trim_h = Trim.DrawModule(ctx, draw_list, trim_cx, trim_cy, track_width, track_guid, track)
   if trim_h > 0 then
    r.ImGui_Dummy(ctx, track_width, trim_h)
   end
  end
  
  if settings.simple_mixer_show_eq or settings.simple_mixer_show_compressor or settings.simple_mixer_show_limiter then
   modules_scroll = settings.simple_mixer_modules_scroll_enabled or false
   modules_h = MixerModulesHeightFor(track_guid_for_fx)
   modules_use_child = modules_scroll
   modules_draw_list = draw_list
   if modules_use_child then
    modules_use_child = r.ImGui_BeginChild(ctx, "ModulesScroll##" .. idx, track_width, modules_h, 0, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
    if modules_use_child then
    modules_draw_list = r.ImGui_GetWindowDrawList(ctx)
         if r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_None()) then
            mixer_state.fx_section_hovered = true
         end
    end
   end

   if settings.simple_mixer_show_eq then
    local eq_cx, eq_cy = r.ImGui_GetCursorScreenPos(ctx)
    local track_guid = r.GetTrackGUID(track)
    local eq_mh = MixerModuleHeight("eq", track_guid)
    local eq_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, eq_mh) then
     eq_h = eq_mh
    else
     eq_h = EQ.DrawModule(ctx, modules_draw_list, eq_cx, eq_cy, track_width, eq_mh, track_guid, track)
    end
    if eq_h > 0 then
     r.ImGui_Dummy(ctx, track_width, eq_h)
    end
   end

   if settings.simple_mixer_show_compressor then
    local comp_cx, comp_cy = r.ImGui_GetCursorScreenPos(ctx)
    local track_guid = r.GetTrackGUID(track)
    local comp_mh = MixerModuleHeight("comp", track_guid)
    local comp_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, comp_mh) then
     comp_h = comp_mh
    else
     comp_h = DrawCompressorModule(ctx, modules_draw_list, comp_cx, comp_cy, track_width, comp_mh, track_guid, track)
    end
    if comp_h > 0 then
     r.ImGui_Dummy(ctx, track_width, comp_h)
    end
   end

   if settings.simple_mixer_show_limiter then
    local lim_cx, lim_cy = r.ImGui_GetCursorScreenPos(ctx)
    local track_guid = r.GetTrackGUID(track)
    local lim_mh = MixerModuleHeight("lim", track_guid)
    local lim_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, lim_mh) then
     lim_h = lim_mh
    else
     lim_h = Limiter.DrawModule(ctx, modules_draw_list, lim_cx, lim_cy, track_width, lim_mh, track_guid, track)
    end
    if lim_h > 0 then
     r.ImGui_Dummy(ctx, track_width, lim_h)
    end
   end

   if modules_use_child then
    MixerModulesWheel(ctx)
    r.ImGui_EndChild(ctx)
    MixerModulesHandle(ctx, track, track_guid_for_fx, track_width)
   end
  end
 else
  local master_col = settings.simple_mixer_master_fader_color or 0x4A90D9FF
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local num_height = 18
  if MixerModern() then
   MixerModernBar(draw_list, cx, cy, track_width, num_height, master_col, false, false)
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + track_width, cy + num_height, master_col, 2)
  end
  local label_text = "MASTER"
  local label_w = r.ImGui_CalcTextSize(ctx, label_text)
  local text_x = cx + (track_width - label_w) / 2
  local text_y = cy + (num_height - r.ImGui_GetTextLineHeight(ctx)) / 2 + (MixerModern() and 1 or 0)
  r.ImGui_DrawList_AddText(draw_list, text_x, text_y, MixerModern() and MixerModernColors().ink or 0xFFFFFFFF, label_text)
  r.ImGui_SetCursorScreenPos(ctx, cx, cy)
  r.ImGui_InvisibleButton(ctx, "##master_label", track_width, num_height)
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
   r.ImGui_OpenPopup(ctx, "FaderContextMenu##master")
  end
  
  if settings.simple_mixer_show_vu_meter then
   local vu_cx, vu_cy = r.ImGui_GetCursorScreenPos(ctx)
   local master_guid = "master"
   local vu_height = DrawVUMeter(ctx, draw_list, vu_cx, vu_cy, track_width, settings.simple_mixer_vu_height or 8, master_guid, track)
   if vu_height > 0 then
    r.ImGui_Dummy(ctx, track_width, vu_height)
   end
  end
  
  if has_strip_modules then
   local ri_cx, ri_cy = r.ImGui_GetCursorScreenPos(ctx)
   local ri_h = DrawRoutingIndicator(ctx, draw_list, ri_cx, ri_cy, track_width, track, "master")
   if ri_h > 0 then
    r.ImGui_Dummy(ctx, track_width, ri_h)
   end
  end
  
  if settings.simple_mixer_show_trim then
   local trim_cx, trim_cy = r.ImGui_GetCursorScreenPos(ctx)
   local trim_h = Trim.DrawModule(ctx, draw_list, trim_cx, trim_cy, track_width, "master", track)
   if trim_h > 0 then
    r.ImGui_Dummy(ctx, track_width, trim_h)
   end
  end
  
  if settings.simple_mixer_show_eq or settings.simple_mixer_show_compressor or settings.simple_mixer_show_limiter then
   modules_scroll = settings.simple_mixer_modules_scroll_enabled or false
   modules_h = MixerModulesHeightFor(track_guid_for_fx)
   modules_use_child = modules_scroll
   modules_draw_list = draw_list
   if modules_use_child then
    modules_use_child = r.ImGui_BeginChild(ctx, "ModulesScroll##master", track_width, modules_h, 0, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
    if modules_use_child then
    modules_draw_list = r.ImGui_GetWindowDrawList(ctx)
         if r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_None()) then
            mixer_state.fx_section_hovered = true
         end
    end
   end

   if settings.simple_mixer_show_eq then
    local eq_cx, eq_cy = r.ImGui_GetCursorScreenPos(ctx)
    local eq_mh = MixerModuleHeight("eq", "master")
    local eq_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, eq_mh) then
     eq_h = eq_mh
    else
     eq_h = EQ.DrawModule(ctx, modules_draw_list, eq_cx, eq_cy, track_width, eq_mh, "master", track)
    end
    if eq_h > 0 then
     r.ImGui_Dummy(ctx, track_width, eq_h)
    end
   end

   if settings.simple_mixer_show_compressor then
    local comp_cx, comp_cy = r.ImGui_GetCursorScreenPos(ctx)
    local comp_mh = MixerModuleHeight("comp", "master")
    local comp_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, comp_mh) then
     comp_h = comp_mh
    else
     comp_h = DrawCompressorModule(ctx, modules_draw_list, comp_cx, comp_cy, track_width, comp_mh, "master", track)
    end
    if comp_h > 0 then
     r.ImGui_Dummy(ctx, track_width, comp_h)
    end
   end

   if settings.simple_mixer_show_limiter then
    local lim_cx, lim_cy = r.ImGui_GetCursorScreenPos(ctx)
    local lim_mh = MixerModuleHeight("lim", "master")
    local lim_h
    if r.ImGui_IsRectVisible and not r.ImGui_IsRectVisible(ctx, track_width, lim_mh) then
     lim_h = lim_mh
    else
     lim_h = Limiter.DrawModule(ctx, modules_draw_list, lim_cx, lim_cy, track_width, lim_mh, "master", track)
    end
    if lim_h > 0 then
     r.ImGui_Dummy(ctx, track_width, lim_h)
    end
   end

   if modules_use_child then
    MixerModulesWheel(ctx)
    r.ImGui_EndChild(ctx)
    MixerModulesHandle(ctx, track, track_guid_for_fx, track_width)
   end
  end
 end

 if settings.simple_mixer_show_sendrecv and not settings.simple_mixer_sendrecv_collapsed then
    local sendrecv_section_height = mixer_state.track_sendrecv_heights[track_guid_for_fx] or settings.simple_mixer_sendrecv_section_height or 72
  local sendrecv_row_height = settings.simple_mixer_sendrecv_row_height or 16
  local show_receives = settings.simple_mixer_sendrecv_show_receives ~= false
  local send_count = r.GetTrackNumSends(track, 0)
  local receive_count = show_receives and r.GetTrackNumSends(track, -1) or 0
  local hw_out_count = is_master and r.GetTrackNumSends(track, 1) or 0
  local item_count = send_count + receive_count + hw_out_count
  local section_id = is_master and "master" or idx

  local sr_divider_x, sr_divider_y = r.ImGui_GetCursorScreenPos(ctx)
  local sr_tr_color = r.GetTrackColor(track)
  local sr_divider_color = MixerTone(0x444444FF)
  sr_divider_color = GetChannelTrackColor(track, 1.0, false, 0) or sr_divider_color
  local sr_draw_list = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddLine(sr_draw_list, sr_divider_x, sr_divider_y, sr_divider_x + track_width, sr_divider_y, sr_divider_color, 1)
  if settings.simple_mixer_show_cables and mixer_state.cable_anchors then
   local patch_h = 8
   local patch_y = sr_divider_y + 1
   local patch_color
   if sr_tr_color and sr_tr_color ~= 0 then
    local pr, pg, pb = r.ColorFromNative(sr_tr_color)
    patch_color = r.ImGui_ColorConvertDouble4ToU32(pr/255, pg/255, pb/255, 0.95)
   else
    patch_color = MixerTone(0x888888FF)
   end
   r.ImGui_DrawList_AddRectFilled(sr_draw_list, sr_divider_x, patch_y, sr_divider_x + track_width, patch_y + patch_h, patch_color, 2)
   r.ImGui_DrawList_AddRect(sr_draw_list, sr_divider_x, patch_y, sr_divider_x + track_width, patch_y + patch_h, 0x000000AA, 2, 0, 1)
   local anchor_key = is_master and "__master__" or r.GetTrackGUID(track)
   if anchor_key then
    mixer_state.cable_anchors[anchor_key] = {
     x = sr_divider_x + track_width * 0.5,
     y = patch_y + patch_h,
     track = track,
     is_master = is_master,
    }
   end
   r.ImGui_Dummy(ctx, 0, 2 + patch_h)
  else
   r.ImGui_Dummy(ctx, 0, 2)
  end

  local sendrecv_bg = settings.simple_mixer_sendrecv_color or 0x2F2F2FFF
  local send_color = settings.simple_mixer_sendrecv_send_color or 0x3D4A3AFF
  local receive_color = settings.simple_mixer_sendrecv_receive_color or 0x3A3F4AFF
  local muted_color = settings.simple_mixer_sendrecv_muted_color or 0x555555FF
  local sendrecv_text_color = settings.simple_mixer_sendrecv_text_color or 0xBBBBBBFF

  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), sendrecv_bg)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 0, 0)

  if r.ImGui_BeginChild(ctx, "SendRecvSection##" .. section_id, track_width, sendrecv_section_height, 0, r.ImGui_WindowFlags_None()) then
   if r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_None()) then
    mixer_state.fx_section_hovered = true
   end

   local function vol_to_db_text(vol)
    if not vol or vol <= 0 then return "-inf" end
    return string.format("%.1f", 20.0 * math.log(vol, 10))
   end

   local function clip_name(name, max_chars)
    if not name or name == "" then return "(unnamed)" end
    if #name <= max_chars then return name end
    return name:sub(1, max_chars - 2) .. ".."
   end

   local track_guid = r.GetTrackGUID(track)
   if not mixer_state.sendrecv_expanded[track_guid] then
    mixer_state.sendrecv_expanded[track_guid] = {}
   end
   local track_expanded_state = mixer_state.sendrecv_expanded[track_guid]

   for send_idx = 0, send_count - 1 do
    r.ImGui_PushID(ctx, "sr_send_" .. send_idx)
    local dest_track = r.GetTrackSendInfo_Value(track, 0, send_idx, "P_DESTTRACK")
    local dest_name = ""
    if dest_track and r.ValidatePtr2(0, dest_track, "MediaTrack*") then
     local _, dn = r.GetTrackName(dest_track)
     dest_name = dn or ""
    end
    local send_vol = r.GetTrackSendInfo_Value(track, 0, send_idx, "D_VOL")
    local send_mute = r.GetTrackSendInfo_Value(track, 0, send_idx, "B_MUTE") == 1
    local mode_val = math.floor(r.GetTrackSendInfo_Value(track, 0, send_idx, "I_SENDMODE") or 0)
    local mode_txt = "POST"
    if mode_val == 1 then mode_txt = "PRE" end
    if mode_val == 3 then mode_txt = "PFX" end

    local row_color = send_mute and muted_color or send_color
    local compact_label = clip_name(dest_name, 12) .. "  " .. vol_to_db_text(send_vol) .. "dB"

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), row_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
    r.ImGui_Button(ctx, compact_label .. "##row", track_width, sendrecv_row_height)
    if r.ImGui_IsItemHovered(ctx) then
     r.ImGui_SetTooltip(ctx, "Send to: " .. (dest_name ~= "" and dest_name or "(unnamed)") .. "\nMode: " .. mode_txt .. "\nLevel: " .. vol_to_db_text(send_vol) .. " dB\nState: " .. (send_mute and "Muted" or "Active") .. "\nRight-click: controls")
    end
    if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
     r.ImGui_OpenPopup(ctx, "SendMenu##" .. send_idx)
    end
    r.ImGui_PopStyleColor(ctx, 2)

    if r.ImGui_BeginPopup(ctx, "SendMenu##" .. send_idx) then
     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
     r.ImGui_Text(ctx, "Send to: " .. (dest_name ~= "" and dest_name or "(unnamed)"))
     r.ImGui_Separator(ctx)

     local send_vol_db = send_vol > 0 and (20.0 * math.log(send_vol, 10)) or -80.0
     r.ImGui_Text(ctx, "Volume")
     r.ImGui_SameLine(ctx, 0, 6)
     r.ImGui_SetNextItemWidth(ctx, 160)
     local _, new_vol_db = r.ImGui_SliderDouble(ctx, "##pm_sv_" .. send_idx, send_vol_db, -80.0, 12.0, "%.1f dB")
     if new_vol_db ~= send_vol_db then
      r.SetTrackSendInfo_Value(track, 0, send_idx, "D_VOL", new_vol_db > -80.0 and (10.0 ^ (new_vol_db / 20.0)) or 0.0)
     end

     r.ImGui_Text(ctx, "Mode  ")
     r.ImGui_SameLine(ctx, 0, 6)
     r.ImGui_SetNextItemWidth(ctx, 80)
     if r.ImGui_BeginCombo(ctx, "##pm_mode_" .. send_idx, mode_txt) then
      if r.ImGui_Selectable(ctx, "PRE", mode_val == 1) then r.SetTrackSendInfo_Value(track, 0, send_idx, "I_SENDMODE", 1) end
      if r.ImGui_Selectable(ctx, "POST", mode_val == 0) then r.SetTrackSendInfo_Value(track, 0, send_idx, "I_SENDMODE", 0) end
      if r.ImGui_Selectable(ctx, "PFX", mode_val == 3) then r.SetTrackSendInfo_Value(track, 0, send_idx, "I_SENDMODE", 3) end
      r.ImGui_EndCombo(ctx)
     end

     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, send_mute and "Unmute Send" or "Mute Send") then
      r.SetTrackSendInfo_Value(track, 0, send_idx, "B_MUTE", send_mute and 0 or 1)
     end
     if dest_track and r.ImGui_MenuItem(ctx, "Select Dest Track") then
      r.SetOnlyTrackSelected(dest_track)
     end
     if r.ImGui_MenuItem(ctx, "Open Routing") then
      r.SetOnlyTrackSelected(track)
      r.Main_OnCommand(40293, 0)
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, "Remove Send") then
      r.Undo_BeginBlock()
      r.RemoveTrackSend(track, 0, send_idx)
      r.Undo_EndBlock("TK Mixer: Remove send", -1)
     end
     r.ImGui_PopStyleColor(ctx)
     r.ImGui_EndPopup(ctx)
    end

    r.ImGui_PopID(ctx)
   end

   if show_receives then
    for recv_idx = 0, receive_count - 1 do
     r.ImGui_PushID(ctx, "sr_recv_" .. recv_idx)
     local src_track = r.GetTrackSendInfo_Value(track, -1, recv_idx, "P_SRCTRACK")
     local src_name = ""
     if src_track and r.ValidatePtr2(0, src_track, "MediaTrack*") then
      local _, sn = r.GetTrackName(src_track)
      src_name = sn or ""
     end
     local recv_vol = r.GetTrackSendInfo_Value(track, -1, recv_idx, "D_VOL")
     local recv_mute = r.GetTrackSendInfo_Value(track, -1, recv_idx, "B_MUTE") == 1

     local row_color = recv_mute and muted_color or receive_color
     local compact_label = clip_name(src_name, 12) .. "  " .. vol_to_db_text(recv_vol) .. "dB"

     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), row_color)
     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
     r.ImGui_Button(ctx, compact_label .. "##rrow", track_width, sendrecv_row_height)
     if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Receive from: " .. (src_name ~= "" and src_name or "(unnamed)") .. "\nLevel: " .. vol_to_db_text(recv_vol) .. " dB\nState: " .. (recv_mute and "Muted" or "Active") .. "\nRight-click: controls")
     end
     if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
      r.ImGui_OpenPopup(ctx, "RecvMenu##" .. recv_idx)
     end
     r.ImGui_PopStyleColor(ctx, 2)

     if r.ImGui_BeginPopup(ctx, "RecvMenu##" .. recv_idx) then
      r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
      r.ImGui_Text(ctx, "Receive from: " .. (src_name ~= "" and src_name or "(unnamed)"))
      r.ImGui_Separator(ctx)

      local recv_vol_db = recv_vol > 0 and (20.0 * math.log(recv_vol, 10)) or -80.0
      r.ImGui_Text(ctx, "Volume")
      r.ImGui_SameLine(ctx, 0, 6)
      r.ImGui_SetNextItemWidth(ctx, 160)
      local _, new_vol_db = r.ImGui_SliderDouble(ctx, "##pm_rv_" .. recv_idx, recv_vol_db, -80.0, 12.0, "%.1f dB")
      if new_vol_db ~= recv_vol_db then
       r.SetTrackSendInfo_Value(track, -1, recv_idx, "D_VOL", new_vol_db > -80.0 and (10.0 ^ (new_vol_db / 20.0)) or 0.0)
      end

      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, recv_mute and "Unmute Receive" or "Mute Receive") then
       r.SetTrackSendInfo_Value(track, -1, recv_idx, "B_MUTE", recv_mute and 0 or 1)
      end
      if src_track and r.ImGui_MenuItem(ctx, "Select Source Track") then
       r.SetOnlyTrackSelected(src_track)
      end
      if r.ImGui_MenuItem(ctx, "Open Routing") then
       r.SetOnlyTrackSelected(track)
       r.Main_OnCommand(40293, 0)
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_MenuItem(ctx, "Remove Receive") then
       r.Undo_BeginBlock()
       r.RemoveTrackSend(track, -1, recv_idx)
       r.Undo_EndBlock("TK Mixer: Remove receive", -1)
      end
      r.ImGui_PopStyleColor(ctx)
      r.ImGui_EndPopup(ctx)
     end

     r.ImGui_PopID(ctx)
    end
   end

   for hw_idx = 0, hw_out_count - 1 do
    r.ImGui_PushID(ctx, "sr_hw_" .. hw_idx)
    local dst_chan = math.floor(r.GetTrackSendInfo_Value(track, 1, hw_idx, "I_DSTCHAN") or 0)
    local _, hw_name = r.GetOutputChannelName(dst_chan)
    if not hw_name or hw_name == "" then hw_name = "Out " .. (dst_chan + 1) end
    local hw_vol = r.GetTrackSendInfo_Value(track, 1, hw_idx, "D_VOL")
    local hw_mute = r.GetTrackSendInfo_Value(track, 1, hw_idx, "B_MUTE") == 1

    local row_color = hw_mute and muted_color or send_color
    local compact_label = clip_name(hw_name, 10) .. "  " .. vol_to_db_text(hw_vol) .. "dB"

    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), row_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
    r.ImGui_Button(ctx, compact_label .. "##hwrow", track_width, sendrecv_row_height)
    if r.ImGui_IsItemHovered(ctx) then
     r.ImGui_SetTooltip(ctx, "Hardware Output: " .. hw_name .. "\nChannel: " .. (dst_chan + 1) .. "\nLevel: " .. vol_to_db_text(hw_vol) .. " dB\nState: " .. (hw_mute and "Muted" or "Active") .. "\nRight-click: controls")
    end
    if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
     r.ImGui_OpenPopup(ctx, "HwMenu##" .. hw_idx)
    end
    r.ImGui_PopStyleColor(ctx, 2)

    if r.ImGui_BeginPopup(ctx, "HwMenu##" .. hw_idx) then
     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
     r.ImGui_Text(ctx, "HW Output: " .. hw_name)
     r.ImGui_Separator(ctx)

     local hw_vol_db = hw_vol > 0 and (20.0 * math.log(hw_vol, 10)) or -80.0
     r.ImGui_Text(ctx, "Volume")
     r.ImGui_SameLine(ctx, 0, 6)
     r.ImGui_SetNextItemWidth(ctx, 160)
     local _, new_hw_db = r.ImGui_SliderDouble(ctx, "##pm_hv_" .. hw_idx, hw_vol_db, -80.0, 12.0, "%.1f dB")
     if new_hw_db ~= hw_vol_db then
      r.SetTrackSendInfo_Value(track, 1, hw_idx, "D_VOL", new_hw_db > -80.0 and (10.0 ^ (new_hw_db / 20.0)) or 0.0)
     end

     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, hw_mute and "Unmute Output" or "Mute Output") then
      r.SetTrackSendInfo_Value(track, 1, hw_idx, "B_MUTE", hw_mute and 0 or 1)
     end
     if r.ImGui_MenuItem(ctx, "Open Routing") then
      r.SetOnlyTrackSelected(track)
      r.Main_OnCommand(40293, 0)
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, "Remove Output") then
      r.Undo_BeginBlock()
      r.RemoveTrackSend(track, 1, hw_idx)
      r.Undo_EndBlock("TK Mixer: Remove hardware output", -1)
     end
     r.ImGui_PopStyleColor(ctx)
     r.ImGui_EndPopup(ctx)
    end

    r.ImGui_PopID(ctx)
   end

   r.ImGui_PushID(ctx, "sr_add_" .. tostring(section_id))
   local add_bg = (send_color & 0xFFFFFF00) | 0x66
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), add_bg)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), send_color)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), send_color)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
   if r.ImGui_Button(ctx, "+ Add##addsr", track_width, sendrecv_row_height) then
    r.ImGui_OpenPopup(ctx, "AddSendRecvMenu##" .. tostring(section_id))
   end
   r.ImGui_PopStyleColor(ctx, 4)

   if r.ImGui_BeginPopup(ctx, "AddSendRecvMenu##" .. tostring(section_id)) then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)

    if not is_master then
     local existing_sends = SendRecvBuilder.GetExistingSendDest(track)
     if r.ImGui_BeginMenu(ctx, "Send to Track") then
      if r.ImGui_MenuItem(ctx, "New Track...##snd_new") then
       SendRecvBuilder.AddSendToNewTrack(track)
      end
      r.ImGui_Separator(ctx)
      local total_tr = r.CountTracks(0)
      local any = false
      for ti = 0, total_tr - 1 do
       local other = r.GetTrack(0, ti)
       if other and other ~= track then
        local oguid = r.GetTrackGUID(other)
        if not existing_sends[oguid] then
         local _, oname = r.GetTrackName(other)
         if not oname or oname == "" then oname = "Track " .. (ti + 1) end
         if r.ImGui_MenuItem(ctx, (ti + 1) .. ": " .. oname .. "##snd_" .. oguid) then
          SendRecvBuilder.AddSend(track, other)
         end
         any = true
        end
       end
      end
      if not any then
       r.ImGui_TextDisabled(ctx, "(no available tracks)")
      end
      r.ImGui_EndMenu(ctx)
     end

     if settings.simple_mixer_sendrecv_show_receives ~= false then
      local existing_recvs = SendRecvBuilder.GetExistingReceiveSrc(track)
      if r.ImGui_BeginMenu(ctx, "Receive from Track") then
       if r.ImGui_MenuItem(ctx, "New Track...##rcv_new") then
        SendRecvBuilder.AddReceiveFromNewTrack(track)
       end
       r.ImGui_Separator(ctx)
       local total_tr = r.CountTracks(0)
       local any = false
       for ti = 0, total_tr - 1 do
        local other = r.GetTrack(0, ti)
        if other and other ~= track then
         local oguid = r.GetTrackGUID(other)
         if not existing_recvs[oguid] then
          local _, oname = r.GetTrackName(other)
          if not oname or oname == "" then oname = "Track " .. (ti + 1) end
          if r.ImGui_MenuItem(ctx, (ti + 1) .. ": " .. oname .. "##rcv_" .. oguid) then
           SendRecvBuilder.AddReceive(track, other)
          end
          any = true
         end
        end
       end
       if not any then
        r.ImGui_TextDisabled(ctx, "(no available tracks)")
       end
       r.ImGui_EndMenu(ctx)
      end
     end
    end

    if r.ImGui_BeginMenu(ctx, "Hardware Output") then
     local stereo_outs, mono_outs = SendRecvBuilder.GetHardwareOutputs()
     if #stereo_outs == 0 and #mono_outs == 0 then
      r.ImGui_TextDisabled(ctx, "(no hardware outputs)")
     else
      for _, hw in ipairs(stereo_outs) do
       if r.ImGui_MenuItem(ctx, hw.label .. "##hwst_" .. hw.channel) then
        SendRecvBuilder.AddHardwareOut(track, hw.channel, 1)
       end
      end
      if #mono_outs > 0 then
       r.ImGui_Separator(ctx)
       if r.ImGui_BeginMenu(ctx, "Mono") then
        for _, hw in ipairs(mono_outs) do
         if r.ImGui_MenuItem(ctx, hw.label .. "##hwmn_" .. hw.channel) then
          SendRecvBuilder.AddHardwareOut(track, hw.channel, 0)
         end
        end
        r.ImGui_EndMenu(ctx)
       end
      end
     end
     r.ImGui_EndMenu(ctx)
    end

    r.ImGui_PopStyleColor(ctx)
    r.ImGui_EndPopup(ctx)
   end
   r.ImGui_PopID(ctx)

   if item_count == 0 then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), muted_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), sendrecv_text_color)
    r.ImGui_Button(ctx, "No Sends/Receives", track_width, sendrecv_row_height)
    r.ImGui_PopStyleColor(ctx, 2)
   end

   r.ImGui_EndChild(ctx)
  end

  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx, 1)
 end

 if settings.simple_mixer_show_sendrecv then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)

  local handle_height = 8
  local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_Button(ctx, "##sendrecvhandle", track_width, handle_height)

  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local line_y = btn_y + handle_height / 2

  local handle_color = MixerTone(0x888888FF)
    handle_color = GetChannelTrackColor(track, 1.0, false, 0) or handle_color

  local io_label_color = (handle_color & 0xFFFFFF00) | 0xBB
  r.ImGui_DrawList_AddText(draw_list, btn_x + 2, btn_y - 3, io_label_color, "IO")
  r.ImGui_DrawList_AddLine(draw_list, btn_x + 20, line_y, btn_x + track_width - 4, line_y, handle_color, 3)

  local ctrl_held = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Left()) and ctrl_held then
   mixer_state.sendrecv_sync_resize = true
   local my_height = mixer_state.track_sendrecv_heights[track_guid_for_fx] or settings.simple_mixer_sendrecv_section_height or 72
   for guid, _ in pairs(mixer_state.track_sendrecv_heights) do
    mixer_state.track_sendrecv_heights[guid] = my_height
   end
   settings.simple_mixer_sendrecv_section_height = my_height
  end

  local was_dragging = r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3)
  if was_dragging then
   local _, dy = r.ImGui_GetMouseDelta(ctx)
   if mixer_state.sendrecv_sync_resize or ctrl_held then
    local current_height = settings.simple_mixer_sendrecv_section_height or 72
    local new_height = math.max(30, math.min(300, current_height + dy))
    settings.simple_mixer_sendrecv_section_height = new_height
    for guid, _ in pairs(mixer_state.track_sendrecv_heights) do
     mixer_state.track_sendrecv_heights[guid] = new_height
    end
   else
    local current_height = mixer_state.track_sendrecv_heights[track_guid_for_fx] or settings.simple_mixer_sendrecv_section_height or 72
    mixer_state.track_sendrecv_heights[track_guid_for_fx] = math.max(30, math.min(300, current_height + dy))
   end
  end

  if r.ImGui_IsItemDeactivated(ctx) then
   mixer_state.sendrecv_sync_resize = false
  end

    if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Left()) and not r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3) then
     mixer_state.sendrecv_handle_clicked = true
    end

    if r.ImGui_IsItemDeactivated(ctx) and mixer_state.sendrecv_handle_clicked then
     if not r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3) then
        local drag_x, drag_y = r.ImGui_GetMouseDragDelta(ctx, r.ImGui_MouseButton_Left(), 3)
        if math.abs(drag_y) < 3 then
         settings.simple_mixer_sendrecv_collapsed = not settings.simple_mixer_sendrecv_collapsed
        end
     end
     mixer_state.sendrecv_handle_clicked = false
    end

  if r.ImGui_IsItemHovered(ctx) then
     r.ImGui_SetTooltip(ctx, "Sends / receives\nClick: fold or unfold\nDrag: resize this track\nCtrl+Drag: resize all tracks")
   r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
  end

  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx, 4)
 end

 local rms_position = settings.simple_mixer_rms_position or "top"
 if settings.simple_mixer_show_rms and rms_position == "top" then
  local is_muted = r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1
  local rms_off_color = settings.simple_mixer_rms_button_off_color or 0x404040FF
  local rms_text_color = settings.simple_mixer_rms_text_color or 0xFFFFFFFF
  
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rms_text_color)
  
  if is_master then
   MixerRmsPush(ctx, "mute", is_muted, is_muted and 0xFF6666FF or rms_off_color)
   if r.ImGui_Button(ctx, "M##rms_top", track_width, 20) then
    r.SetMediaTrackInfo_Value(track, "B_MUTE", is_muted and 0 or 1)
   end
   MixerRmsPop(ctx)
  else
   local is_armed = r.GetMediaTrackInfo_Value(track, "I_RECARM") == 1
     local cue_mute = _is_cue_mode and CueBus.GetSendMute(track, _cue_track) or false
   local is_solo = r.GetMediaTrackInfo_Value(track, "I_SOLO") > 0
   local rms_btn_width = (track_width - 6) / 3

   MixerRmsPush(ctx, "rec", is_armed, is_armed and 0xFF0000FF or rms_off_color)
   if r.ImGui_Button(ctx, "R##rms_top", rms_btn_width, 20) then
    r.SetMediaTrackInfo_Value(track, "I_RECARM", is_armed and 0 or 1)
   end
   MixerRmsPop(ctx)

   r.ImGui_SameLine(ctx, 0, 3)

    MixerRmsPush(ctx, "mute", ((_is_cue_mode and cue_mute) or (not _is_cue_mode and is_muted)), ((_is_cue_mode and cue_mute) or (not _is_cue_mode and is_muted)) and 0xFF6666FF or rms_off_color)
   if r.ImGui_Button(ctx, "M##rms_top", rms_btn_width, 20) then
     if _is_cue_mode then
      CueBus.SetSendMute(track, _cue_track, not cue_mute)
     else
      r.SetMediaTrackInfo_Value(track, "B_MUTE", is_muted and 0 or 1)
     end
   end
   MixerRmsPop(ctx)

   r.ImGui_SameLine(ctx, 0, 3)

   MixerRmsPush(ctx, "solo", is_solo, is_solo and 0xFF8800FF or rms_off_color)
   if r.ImGui_Button(ctx, "S##rms_top", rms_btn_width, 20) then
    if r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift()) then
     for i = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, i)
      if tr ~= track then
       r.SetMediaTrackInfo_Value(tr, "I_SOLO", 0)
      end
     end
     r.SetMediaTrackInfo_Value(track, "I_SOLO", 1)
    else
     r.SetMediaTrackInfo_Value(track, "I_SOLO", is_solo and 0 or 1)
    end
   end
   if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Solo\nShift+Click: exclusive solo")
   end
   MixerRmsPop(ctx)
  end
  
  r.ImGui_PopStyleColor(ctx, 1)
 end

 local pan_slider_height = 10
 local slider_grab_width = 6
 local control_bg_col = settings.simple_mixer_control_bg_color or 0x333333FF
 local slider_grab_col = settings.simple_mixer_slider_handle_color or 0x888888FF
 local slider_grab_active_col = MixerTone(0xAAAAAAFF)
 
 if settings.simple_mixer_show_pan then
    local pan = _is_cue_mode and CueBus.GetSendPan(track, _cue_track) or r.GetMediaTrackInfo_Value(track, "D_PAN")
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  
  r.ImGui_InvisibleButton(ctx, "##pan_slider", track_width, pan_slider_height)
  local is_active = r.ImGui_IsItemActive(ctx)
  local is_hovered = r.ImGui_IsItemHovered(ctx)
  
  if is_active then
   local mx = r.ImGui_GetMousePos(ctx)
   local new_pan = ((mx - x) / track_width) * 2 - 1
   new_pan = math.max(-1, math.min(1, new_pan))
    if _is_cue_mode then
     CueBus.SetSendPan(track, _cue_track, new_pan)
    else
     r.SetMediaTrackInfo_Value(track, "D_PAN", new_pan)
    end
   pan = new_pan
  end
  
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
    if _is_cue_mode then
     CueBus.SetSendPan(track, _cue_track, 0.0)
    else
     r.SetMediaTrackInfo_Value(track, "D_PAN", 0.0)
    end
   pan = 0.0
  end
  
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  if MixerModern() then
   MixerModernMiniSlider(draw_list, x, y, track_width, pan_slider_height, (pan + 1) / 2, 0.5, is_active or is_hovered)
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + track_width, y + pan_slider_height, control_bg_col, 2)
  
  local grab_x = x + ((pan + 1) / 2) * (track_width - slider_grab_width)
  local grab_col = is_active and slider_grab_active_col or slider_grab_col
  r.ImGui_DrawList_AddRectFilled(draw_list, grab_x, y, grab_x + slider_grab_width, y + pan_slider_height, grab_col, 2)
  end

  if is_hovered then
   local pan_text
   if math.abs(pan) < 0.01 then
    pan_text = "Center"
   elseif pan < 0 then
    pan_text = string.format("%.0f%% L", math.abs(pan) * 100)
   else
    pan_text = string.format("%.0f%% R", pan * 100)
   end
    r.ImGui_SetTooltip(ctx, (_is_cue_mode and "Cue Pan: " or "Pan: ") .. pan_text .. "\nRight-click: reset")
  end
 end

 if settings.simple_mixer_show_width then
  local width = r.GetMediaTrackInfo_Value(track, "D_WIDTH")
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  
  r.ImGui_InvisibleButton(ctx, "##width_slider", track_width, pan_slider_height)
  local is_active = r.ImGui_IsItemActive(ctx)
  local is_hovered = r.ImGui_IsItemHovered(ctx)
  
  if is_active then
   local mx = r.ImGui_GetMousePos(ctx)
   local new_width = ((mx - x) / track_width) * 2 - 1
   new_width = math.max(-1, math.min(1, new_width))
   r.SetMediaTrackInfo_Value(track, "D_WIDTH", new_width)
   width = new_width
  end
  
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
   r.SetMediaTrackInfo_Value(track, "D_WIDTH", 1.0)
   width = 1.0
  end
  
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  if MixerModern() then
   MixerModernMiniSlider(draw_list, x, y, track_width, pan_slider_height, (width + 1) / 2, 0.5, is_active or is_hovered)
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + track_width, y + pan_slider_height, control_bg_col, 2)
  
  local grab_x = x + ((width + 1) / 2) * (track_width - slider_grab_width)
  local grab_col = is_active and slider_grab_active_col or slider_grab_col
  r.ImGui_DrawList_AddRectFilled(draw_list, grab_x, y, grab_x + slider_grab_width, y + pan_slider_height, grab_col, 2)
  end

  if is_hovered then
   local width_pct = math.abs(width) * 100
   local width_text
   if width == 0 then
    width_text = "Mono"
   elseif width < 0 then
    width_text = string.format("%.0f%% (Swapped)", width_pct)
   elseif width == 1 then
    width_text = "100% (Stereo)"
   else
    width_text = string.format("%.0f%%", width_pct)
   end
   r.ImGui_SetTooltip(ctx, "Width: " .. width_text .. "\nRight-click: reset")
  end
 end

 if settings.simple_mixer_show_volume then
  local function _vol_db_to_norm(db)
   if db <= -60 then return 0 end
   if db >= 12 then return 1 end
   return (db + 60) / 72
  end
  local function _vol_norm_to_db(n)
   n = math.max(0, math.min(1, n))
   return n * 72 - 60
  end

  local vol_db
  if _is_cue_mode then
   vol_db = CueBus.GetSendVolDb(track, _cue_track)
  else
   local v = r.GetMediaTrackInfo_Value(track, "D_VOL")
   if v <= 0 then vol_db = -150 else vol_db = 20 * math.log(v, 10) end
  end

  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_InvisibleButton(ctx, "##volume_slider", track_width, pan_slider_height)
  local is_active = r.ImGui_IsItemActive(ctx)
  local is_hovered = r.ImGui_IsItemHovered(ctx)

  if is_active then
   local mx = r.ImGui_GetMousePos(ctx)
   local n = (mx - x) / track_width
   local new_db = _vol_norm_to_db(n)
   if _is_cue_mode then
    CueBus.SetSendVolDb(track, _cue_track, new_db)
   else
    local new_vol = 10 ^ (new_db / 20)
    if new_db <= -60 then new_vol = 0 end
    r.SetMediaTrackInfo_Value(track, "D_VOL", new_vol)
   end
   vol_db = new_db
  end

  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
   if _is_cue_mode then
    CueBus.SetSendVolDb(track, _cue_track, 0.0)
   else
    r.SetMediaTrackInfo_Value(track, "D_VOL", 1.0)
   end
   vol_db = 0.0
  end

  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  if MixerModern() then
   MixerModernMiniSlider(draw_list, x, y, track_width, pan_slider_height, _vol_db_to_norm(vol_db), 0, is_active or is_hovered, _vol_db_to_norm(0))
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + track_width, y + pan_slider_height, control_bg_col, 2)

  local zero_n = _vol_db_to_norm(0)
  local zero_x = x + zero_n * (track_width - slider_grab_width) + slider_grab_width * 0.5
  r.ImGui_DrawList_AddLine(draw_list, zero_x, y, zero_x, y + pan_slider_height, MixerTone(0x666666FF), 1)

  local grab_x = x + _vol_db_to_norm(vol_db) * (track_width - slider_grab_width)
  local grab_col = is_active and slider_grab_active_col or slider_grab_col
  r.ImGui_DrawList_AddRectFilled(draw_list, grab_x, y, grab_x + slider_grab_width, y + pan_slider_height, grab_col, 2)
  end

  if is_hovered then
   local db_text
   if vol_db <= -60 then
    db_text = "-inf dB"
   else
    db_text = string.format("%+.1f dB", vol_db)
   end
   r.ImGui_SetTooltip(ctx, (_is_cue_mode and "Cue Vol: " or "Vol: ") .. db_text .. "\nRight-click: reset to 0 dB")
  end
 end

 if settings.simple_mixer_show_track_buttons then
  local btn_height = MixerTrackButtonsHeight()
  local btn_width = (track_width - 8) / 5
  local is_phase_inverted = r.GetMediaTrackInfo_Value(track, "B_PHASE") == 1
  local icon_color = settings.simple_mixer_icon_color or 0xAAAAAAFF
  local row_pushed = 3
  if MixerModern() then
   icon_color = MixerModernColors().soft
   row_pushed = MixerModernIconRowPush(ctx)
  else
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), control_bg_col)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), MixerTone(0x44444488))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), MixerTone(0x66666688))
  end
  
  local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##phase", btn_width, btn_height) then
   r.SetMediaTrackInfo_Value(track, "B_PHASE", is_phase_inverted and 0 or 1)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Phase: " .. (is_phase_inverted and "inverted" or "normal") .. "\nClick: invert")
  end
  
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  if not MixerThemeIcon(ctx, draw_list, "phase", btn_x, btn_y, btn_width, btn_height, is_phase_inverted and 2 or 1) then
   MixerIcon(draw_list, "phase", btn_x, btn_y, btn_width, btn_height, is_phase_inverted and 0xFF6666FF or icon_color)
  end
  
  r.ImGui_SameLine(ctx, 0, 2)
  local mon_mode = r.GetMediaTrackInfo_Value(track, "I_RECMON")
  local mon_btn_x, mon_btn_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##monitor", btn_width, btn_height) then
   local new_mode = (mon_mode + 1) % 3
   r.SetMediaTrackInfo_Value(track, "I_RECMON", new_mode)
  end
  local mon_names = {"Off", "On", "Auto"}
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Monitor: " .. mon_names[mon_mode + 1] .. "\nClick: next mode\nRight-click: options")
  end
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
   r.ImGui_OpenPopup(ctx, "MonitorMenu##" .. idx)
  end
  if r.ImGui_BeginPopup(ctx, "MonitorMenu##" .. idx) then
   if r.ImGui_MenuItem(ctx, "Monitor Off", nil, mon_mode == 0) then
    r.SetMediaTrackInfo_Value(track, "I_RECMON", 0)
   end
   if r.ImGui_MenuItem(ctx, "Monitor Input", nil, mon_mode == 1) then
    r.SetMediaTrackInfo_Value(track, "I_RECMON", 1)
   end
   local is_tape_auto = mon_mode == 2
   if r.ImGui_MenuItem(ctx, "Monitor Input (Tape Auto Style)", nil, is_tape_auto) then
    r.SetMediaTrackInfo_Value(track, "I_RECMON", 2)
   end
   r.ImGui_Separator(ctx)
   local rec_mon_items = r.GetMediaTrackInfo_Value(track, "I_RECMONITEMS") == 1
   if r.ImGui_MenuItem(ctx, "Monitor track media when recording", nil, rec_mon_items) then
    r.SetMediaTrackInfo_Value(track, "I_RECMONITEMS", rec_mon_items and 0 or 1)
   end
   local preserve_pdc = r.GetMediaTrackInfo_Value(track, "B_MONITEM_PRESERVE_PDC") == 1
   if r.ImGui_MenuItem(ctx, "Preserve PDC delayed monitoring in recorded items", nil, preserve_pdc) then
    r.SetMediaTrackInfo_Value(track, "B_MONITEM_PRESERVE_PDC", preserve_pdc and 0 or 1)
   end
   r.ImGui_EndPopup(ctx)
  end
  
  local mon_colors = {0x666666FF, 0x00FF00FF, 0xFFAA00FF}
  if MixerModern() then
   local mc = MixerModernColors()
   mon_colors = { mc.dim, settings.simple_mixer_modern_meter_low_color or 0x3FBF6FFF, mc.warn }
  end
  local mon_color = mon_colors[mon_mode + 1]
  if not MixerThemeIcon(ctx, draw_list, "monitor", mon_btn_x, mon_btn_y, btn_width, btn_height, math.floor(mon_mode) + 1) then
   MixerIcon(draw_list, "monitor", mon_btn_x, mon_btn_y, btn_width, btn_height, mon_color)
  end
  
  r.ImGui_SameLine(ctx, 0, 2)
  local route_btn_x, route_btn_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##routing", btn_width, btn_height) then
   r.SetOnlyTrackSelected(track)
   r.Main_OnCommand(40293, 0)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Routing\nClick: open the routing window")
  end
  if not MixerThemeIcon(ctx, draw_list, "routing", route_btn_x, route_btn_y, btn_width, btn_height, 1) then
   MixerIcon(draw_list, "routing", route_btn_x, route_btn_y, btn_width, btn_height, icon_color)
  end
  
  r.ImGui_SameLine(ctx, 0, 2)
  local env_btn_x, env_btn_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##envelope", btn_width, btn_height) then
   r.SetOnlyTrackSelected(track)
   r.Main_OnCommand(42678, 0)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Envelopes\nClick: open the envelope window")
  end
  if not MixerThemeIcon(ctx, draw_list, "envelope", env_btn_x, env_btn_y, btn_width, btn_height, 1) then
   MixerIcon(draw_list, "envelope", env_btn_x, env_btn_y, btn_width, btn_height, icon_color)
  end
  
  r.ImGui_SameLine(ctx, 0, 2)
  local fx_enabled = r.GetMediaTrackInfo_Value(track, "I_FXEN") == 1
  local fxbyp_btn_x, fxbyp_btn_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_Button(ctx, "##fxbypass", btn_width, btn_height) then
   r.SetMediaTrackInfo_Value(track, "I_FXEN", fx_enabled and 0 or 1)
  end
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Track FX: " .. (fx_enabled and "on" or "bypassed") .. "\nClick: bypass or enable all track FX")
  end
  if not MixerThemeIcon(ctx, draw_list, "power", fxbyp_btn_x, fxbyp_btn_y, btn_width, btn_height, not fx_enabled and 2 or r.TrackFX_GetCount(track) == 0 and 3 or 1) then
   MixerIcon(draw_list, "power", fxbyp_btn_x, fxbyp_btn_y, btn_width, btn_height, fx_enabled and icon_color or 0xFFAA00FF)
  end
  
  r.ImGui_PopStyleColor(ctx, row_pushed)
 end

 if settings.simple_mixer_show_fx_slots and not settings.simple_mixer_fx_section_collapsed then
  fx_slot_count = r.TrackFX_GetCount(track)
  track_fx_enabled = r.GetMediaTrackInfo_Value(track, "I_FXEN") == 1
  fx_slot_height = settings.simple_mixer_fx_slot_height or 16
  fx_show_bypass = settings.simple_mixer_fx_show_bypass_button ~= false
  fx_bypass_btn_width = fx_show_bypass and 16 or 0
  fx_section_height = mixer_state.track_fx_heights[track_guid_for_fx] or settings.simple_mixer_fx_section_height or 80
  fx_scrollbar_reserve = 0
  fx_content_height = (fx_slot_count + 1) * fx_slot_height
  if fx_content_height > fx_section_height then
   fx_scrollbar_reserve = 14
  end
  fx_btn_width = track_width - (fx_show_bypass and fx_bypass_btn_width + 2 or 0) - fx_scrollbar_reserve

  local divider_x, divider_y = r.ImGui_GetCursorScreenPos(ctx)
  local divider_color = MixerTone(0x444444FF)
  divider_color = GetChannelTrackColor(track, 1.0, false, 0) or divider_color
  local fx_draw_list = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddLine(fx_draw_list, divider_x, divider_y, divider_x + track_width, divider_y, divider_color, 1)
  r.ImGui_Dummy(ctx, 0, 2)

  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), not is_master and MixerStripTint(track) or settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 0, 0)
  if r.ImGui_BeginChild(ctx, "FXSection##" .. (is_master and "master" or idx), track_width, fx_section_height, 0, r.ImGui_WindowFlags_None()) then
   if r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_None()) then
    mixer_state.fx_section_hovered = true
   end
   for slot = 0, fx_slot_count - 1 do
    r.ImGui_PushID(ctx, "fx_slot_" .. slot)
    
    local _, fx_name = r.TrackFX_GetFXName(track, slot, "")
    local is_enabled = r.TrackFX_GetEnabled(track, slot)
    local is_offline = r.TrackFX_GetOffline and r.TrackFX_GetOffline(track, slot) or false
    local is_effectively_enabled = is_enabled and track_fx_enabled
    
    local slot_color
    if is_offline and settings.simple_mixer_fx_slot_show_offline ~= false then
     slot_color = settings.simple_mixer_fx_slot_offline_color or 0x553333FF
    elseif is_effectively_enabled then
     slot_color = settings.simple_mixer_fx_slot_active_color or 0x444444FF
    else
     slot_color = settings.simple_mixer_fx_slot_bypass_color or 0x666600FF
    end
    
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), slot_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), settings.simple_mixer_fx_slot_text_color or 0x888888FF)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ButtonTextAlign(), 0.0, 0.5)
    
    local fx_font_size = settings.simple_mixer_fx_font_size or 12
    if font_simple_mixer then
     r.ImGui_PushFont(ctx, font_simple_mixer, fx_font_size)
    end
    
    local short_name = fx_name:match("^[^:]+:%s*(.+)$") or fx_name
    local available_width = fx_btn_width - 4
    local text_width = r.ImGui_CalcTextSize(ctx, short_name)
    if text_width > available_width then
     local ellipsis = ".."
     local ellipsis_width = r.ImGui_CalcTextSize(ctx, ellipsis)
     local target_width = available_width - ellipsis_width
     while #short_name > 1 and r.ImGui_CalcTextSize(ctx, short_name) > target_width do
      short_name = short_name:sub(1, -2)
     end
     short_name = short_name .. ellipsis
    end
    
    local slot_x, slot_y = r.ImGui_GetCursorScreenPos(ctx)
    local slot_hovered = r.ImGui_Button(ctx, short_name .. "##fx" .. slot, fx_btn_width, fx_slot_height)
    if slot_hovered then
     local alt_held = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Alt())
     if alt_held then
      r.TrackFX_Delete(track, slot)
     else
      local is_open = r.TrackFX_GetOpen(track, slot)
      r.TrackFX_Show(track, slot, is_open and 2 or 3)
     end
    end
    if GetExternalDragActive() and MouseInRect(ctx, slot_x, slot_y, fx_btn_width, fx_slot_height) then
     HandleExternalPluginDrop(track, slot, true)
    end
    
    if r.ImGui_BeginDragDropSource(ctx, r.ImGui_DragDropFlags_None()) then
     local track_guid = r.GetTrackGUID(track)
     r.ImGui_SetDragDropPayload(ctx, "FX_SLOT", track_guid .. "|" .. tostring(slot))
     r.ImGui_Text(ctx, fx_name)
     r.ImGui_EndDragDropSource(ctx)
    end
    
    if r.ImGui_BeginDragDropTarget(ctx) then
     local payload_type, payload_data = r.ImGui_AcceptDragDropPayload(ctx, "FX_SLOT")
     if payload_data then
      local src_guid, src_slot_str = payload_data:match("^(.+)|(%d+)$")
      local source_slot = tonumber(src_slot_str)
      if src_guid and source_slot then
       local source_track = r.BR_GetMediaTrackByGUID(0, src_guid)
       if source_track then
        local same_track = (src_guid == r.GetTrackGUID(track))
        local is_move = same_track
        if same_track then
         if source_slot ~= slot then
          r.TrackFX_CopyToTrack(source_track, source_slot, track, slot, is_move)
         end
        else
         r.TrackFX_CopyToTrack(source_track, source_slot, track, slot, is_move)
        end
       end
      end
     end
     r.ImGui_EndDragDropTarget(ctx)
    end
    
    if r.ImGui_IsItemHovered(ctx) then
     local enabled_text = is_enabled and "Enabled" or "Bypassed"
     local offline_text = is_offline and ", Offline" or ""
     local is_open = r.TrackFX_GetOpen(track, slot)
     r.ImGui_SetTooltip(ctx, fx_name .. "\n(" .. enabled_text .. offline_text .. (is_open and ", Open" or "") .. ")\nClick: open or close the FX window\nDrag: reorder\nAlt+Click: delete\nRight-click: menu")
    end
    
    if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
     r.ImGui_OpenPopup(ctx, "FXSlotContextMenu##" .. (is_master and "master" or idx) .. "_" .. slot)
    end
    
    if r.ImGui_BeginPopup(ctx, "FXSlotContextMenu##" .. (is_master and "master" or idx) .. "_" .. slot) then
     if r.ImGui_MenuItem(ctx, "Open FX Window") then
      r.TrackFX_Show(track, slot, 3)
     end
     if r.ImGui_MenuItem(ctx, "Close FX Window") then
      r.TrackFX_Show(track, slot, 2)
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, is_enabled and "Bypass FX" or "Enable FX", nil, not is_enabled) then
      r.TrackFX_SetEnabled(track, slot, not is_enabled)
     end
     if r.TrackFX_SetOffline then
      if r.ImGui_MenuItem(ctx, is_offline and "Set Online" or "Set Offline", nil, is_offline) then
       r.TrackFX_SetOffline(track, slot, not is_offline)
      end
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_BeginMenu(ctx, "Move") then
      if slot > 0 then
       if r.ImGui_MenuItem(ctx, "Move Up") then
        r.TrackFX_CopyToTrack(track, slot, track, slot - 1, true)
       end
       if r.ImGui_MenuItem(ctx, "Move to Top") then
        r.TrackFX_CopyToTrack(track, slot, track, 0, true)
       end
      end
      if slot < fx_slot_count - 1 then
       if r.ImGui_MenuItem(ctx, "Move Down") then
        r.TrackFX_CopyToTrack(track, slot, track, slot + 2, true)
       end
       if r.ImGui_MenuItem(ctx, "Move to Bottom") then
        r.TrackFX_CopyToTrack(track, slot, track, fx_slot_count, true)
       end
      end
      r.ImGui_EndMenu(ctx)
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, "Copy FX") then
      r.TrackFX_CopyToTrack(track, slot, track, fx_slot_count, false)
     end
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, "Delete FX") then
      r.TrackFX_Delete(track, slot)
     end
     r.ImGui_EndPopup(ctx)
    end
    
    if font_simple_mixer then
     r.ImGui_PopFont(ctx)
    end
    r.ImGui_PopStyleVar(ctx)
    r.ImGui_PopStyleColor(ctx, 2)
    
    if fx_show_bypass then
     r.ImGui_SameLine(ctx, 0, 2)
     local bypass_color
     local bypass_label
     if is_offline then
      bypass_color = settings.simple_mixer_fx_slot_offline_color or 0x553333FF
      bypass_label = "~"
     elseif is_effectively_enabled then
      bypass_color = settings.simple_mixer_fx_slot_active_color or 0x00AA00FF
      bypass_label = "O"
     else
      bypass_color = settings.simple_mixer_fx_slot_bypass_color or 0xFF0000FF
      bypass_label = "X"
     end
     r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), bypass_color)
     if r.ImGui_Button(ctx, bypass_label, fx_bypass_btn_width, fx_slot_height) then
      r.TrackFX_SetEnabled(track, slot, not is_enabled)
     end
     r.ImGui_PopStyleColor(ctx, 1)
    end
    
    r.ImGui_PopID(ctx)
   end
   
   if fx_slot_count == 0 then
    local dropzone_color = settings.simple_mixer_fx_dropzone_color or 0x2A2A2AFF
    local dropzone_border = settings.simple_mixer_fx_dropzone_border_color or 0x555555FF
    local dropzone_hover = ((dropzone_color & 0xFFFFFF00) | math.min(255, ((dropzone_color & 0xFF) + 0x20))) + 0x10101000
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), dropzone_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), dropzone_hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), dropzone_hover)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
    local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
    local btn_w, btn_h = track_width - 4, fx_slot_height
    local dropzone_hovered = r.ImGui_Button(ctx, "+##fxdrop_empty", btn_w, btn_h)
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRect(draw_list, btn_x, btn_y, btn_x + btn_w, btn_y + btn_h, dropzone_border, 2, 0, 1)
    r.ImGui_PopStyleVar(ctx)
    if r.ImGui_BeginDragDropTarget(ctx) then
     local payload_type, payload_data = r.ImGui_AcceptDragDropPayload(ctx, "FX_SLOT")
     if payload_data then
      local src_guid, src_slot_str = payload_data:match("^(.+)|(%d+)$")
      local source_slot = tonumber(src_slot_str)
      if src_guid and source_slot then
       local source_track = r.BR_GetMediaTrackByGUID(0, src_guid)
       if source_track then
        local same_track = (src_guid == r.GetTrackGUID(track))
        local is_move = same_track
        r.TrackFX_CopyToTrack(source_track, source_slot, track, 0, is_move)
       end
      end
     end
     r.ImGui_EndDragDropTarget(ctx)
    end
    if GetExternalDragActive() and MouseInRect(ctx, btn_x, btn_y, btn_w, btn_h) then
     HandleExternalPluginDrop(track, 0, true)
    end
    if r.ImGui_IsItemHovered(ctx) then
     r.ImGui_SetTooltip(ctx, "Empty FX slot\nDrop an FX here to add it\nDouble-click: open the FX browser")
    end
    if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, r.ImGui_MouseButton_Left()) then
     OpenAddFXBrowserForRack(track)
    end
    r.ImGui_PopStyleColor(ctx, 3)
   else
    local dropzone_color = settings.simple_mixer_fx_dropzone_color or 0x2A2A2AFF
    local dropzone_border = settings.simple_mixer_fx_dropzone_border_color or 0x555555FF
    local dropzone_hover = ((dropzone_color & 0xFFFFFF00) | math.min(255, ((dropzone_color & 0xFF) + 0x20))) + 0x10101000
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), dropzone_color)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), dropzone_hover)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), dropzone_hover)
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 2)
    local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
    local btn_w, btn_h = track_width - 4, fx_slot_height
    local dropzone_hovered = r.ImGui_Button(ctx, "+##fxdrop_end", btn_w, btn_h)
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRect(draw_list, btn_x, btn_y, btn_x + btn_w, btn_y + btn_h, dropzone_border, 2, 0, 1)
    r.ImGui_PopStyleVar(ctx)
    if r.ImGui_BeginDragDropTarget(ctx) then
     local payload_type, payload_data = r.ImGui_AcceptDragDropPayload(ctx, "FX_SLOT")
     if payload_data then
      local src_guid, src_slot_str = payload_data:match("^(.+)|(%d+)$")
      local source_slot = tonumber(src_slot_str)
      if src_guid and source_slot then
       local source_track = r.BR_GetMediaTrackByGUID(0, src_guid)
       if source_track then
        local same_track = (src_guid == r.GetTrackGUID(track))
        local is_move = same_track
        r.TrackFX_CopyToTrack(source_track, source_slot, track, fx_slot_count, is_move)
       end
      end
     end
     r.ImGui_EndDragDropTarget(ctx)
    end
    if GetExternalDragActive() and MouseInRect(ctx, btn_x, btn_y, btn_w, btn_h) then
     HandleExternalPluginDrop(track, fx_slot_count, true)
    end
    if r.ImGui_IsItemHovered(ctx) then
     r.ImGui_SetTooltip(ctx, "Empty FX slot\nDrop an FX here to add it at the end\nDouble-click: open the FX browser")
    end
    if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, r.ImGui_MouseButton_Left()) then
     OpenAddFXBrowserForRack(track)
    end
    r.ImGui_PopStyleColor(ctx, 3)
   end
   
   r.ImGui_EndChild(ctx)
  end
  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx, 1)
 end

 if settings.simple_mixer_show_fx_slots and show_fx_handle then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
  
  local handle_height = 8
  local btn_x, btn_y = r.ImGui_GetCursorScreenPos(ctx)
  r.ImGui_Button(ctx, "##fxhandle", track_width, handle_height)
  
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local line_y = btn_y + handle_height / 2
  
  local handle_color = MixerTone(0x888888FF)
    handle_color = GetChannelTrackColor(track, 1.0, false, 0) or handle_color
  
  local fx_label_color = (handle_color & 0xFFFFFF00) | 0xBB
  r.ImGui_DrawList_AddText(draw_list, btn_x + 2, btn_y - 3, fx_label_color, "FX")
  r.ImGui_DrawList_AddLine(draw_list, btn_x + 20, line_y, btn_x + track_width - 4, line_y, handle_color, 3)
  
  local ctrl_held = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
  
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Left()) then
   if ctrl_held then
    mixer_state.fx_sync_resize = true
    local my_height = mixer_state.track_fx_heights[track_guid_for_fx] or settings.simple_mixer_fx_section_height or 80
    for guid, _ in pairs(mixer_state.track_fx_heights) do
     mixer_state.track_fx_heights[guid] = my_height
    end
    settings.simple_mixer_fx_section_height = my_height
   end
  end
  
  local was_dragging = r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3)
  if was_dragging then
   local _, dy = r.ImGui_GetMouseDelta(ctx)
   if mixer_state.fx_sync_resize or ctrl_held then
    local current_height = settings.simple_mixer_fx_section_height or 80
    local new_height = math.max(30, math.min(300, current_height + dy))
    settings.simple_mixer_fx_section_height = new_height
    for guid, _ in pairs(mixer_state.track_fx_heights) do
     mixer_state.track_fx_heights[guid] = new_height
    end
   else
    local current_height = mixer_state.track_fx_heights[track_guid_for_fx] or settings.simple_mixer_fx_section_height or 80
    mixer_state.track_fx_heights[track_guid_for_fx] = math.max(30, math.min(300, current_height + dy))
   end
  end
  
  if r.ImGui_IsItemDeactivated(ctx) then
   mixer_state.fx_sync_resize = false
  end
  
  if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Left()) and not r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3) then
   mixer_state.fx_handle_clicked = true
  end
  
  if r.ImGui_IsItemDeactivated(ctx) and mixer_state.fx_handle_clicked then
   if not r.ImGui_IsMouseDragging(ctx, r.ImGui_MouseButton_Left(), 3) then
    local drag_x, drag_y = r.ImGui_GetMouseDragDelta(ctx, r.ImGui_MouseButton_Left(), 3)
    if math.abs(drag_y) < 3 then
     settings.simple_mixer_fx_section_collapsed = not settings.simple_mixer_fx_section_collapsed
    end
   end
   mixer_state.fx_handle_clicked = false
  end
  
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "FX slots\nClick: fold or unfold\nDrag: resize this track\nCtrl+Drag: resize all tracks")
   r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeNS())
  end
  
  r.ImGui_PopStyleVar(ctx, 1)
  r.ImGui_PopStyleColor(ctx, 4)
 end

 local volume = r.GetMediaTrackInfo_Value(track, "D_VOL")
 local volume_db = 20.0 * math.log(volume, 10)

 if _is_cue_mode then
  volume_db = CueBus.GetSendVolDb(track, _cue_track)
 end

 local is_track_selected = r.IsTrackSelected(track)
 local slider_color_pushed = false

 if is_master then
  local master_col = settings.simple_mixer_master_fader_color or 0x4A90D9FF
  local mr, mg, mb, ma = r.ImGui_ColorConvertU32ToDouble4(master_col)
  local fader_bg = r.ImGui_ColorConvertDouble4ToU32(mr, mg, mb, 0.25)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), master_col)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), master_col)
  slider_color_pushed = true
 elseif settings.simple_mixer_use_track_color then
  local track_color = r.GetTrackColor(track)
  if track_color ~= 0 then
   local r_val, g_val, b_val = r.ColorFromNative(track_color)
     local track_color_intensity = math.max(0.1, math.min(1.0, settings.simple_mixer_track_color_intensity or 1.0))
   
   if is_track_selected then
    r_val = math.min(255, r_val + (255 - r_val) * 0.5)
    g_val = math.min(255, g_val + (255 - g_val) * 0.5)
    b_val = math.min(255, b_val + (255 - b_val) * 0.5)
   end
   
   local fader_bg_style = settings.simple_mixer_fader_bg_style or 0
    local imgui_color_full = r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, track_color_intensity)
    local imgui_color_bg = (fader_bg_style > 0) and 0x00000000 or r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, 0.25 * track_color_intensity)
    local imgui_color_hover = (fader_bg_style > 0) and 0x00000000 or r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, 0.38 * track_color_intensity)
    local imgui_color_active = (fader_bg_style > 0) and 0x00000000 or r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, 0.5 * track_color_intensity)
    local imgui_color_grab_active = r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, 0.87 * track_color_intensity)
   
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), imgui_color_bg)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), imgui_color_hover)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), imgui_color_active)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), imgui_color_full)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), imgui_color_grab_active)
   slider_color_pushed = true
  elseif is_track_selected then
   local sel_col = settings.simple_mixer_selection_color or 0x4A90D9FF
   local sr, sg, sb = r.ImGui_ColorConvertU32ToDouble4(sel_col)
   local intensity = math.max(0.1, math.min(1.0, settings.simple_mixer_selection_intensity or 0.67))
   local lr = math.min(1, sr + 0.18)
   local lg = math.min(1, sg + 0.18)
   local lb = math.min(1, sb + 0.18)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(),        r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, intensity))
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, math.min(1, intensity + 0.1)))
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(),  r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, math.min(1, intensity + 0.2)))
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(),       r.ImGui_ColorConvertDouble4ToU32(lr, lg, lb, 1.0))
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), r.ImGui_ColorConvertDouble4ToU32(math.min(1, sr + 0.28), math.min(1, sg + 0.28), math.min(1, sb + 0.28), 1.0))
   slider_color_pushed = true
  else
   local fader_bg_style = settings.simple_mixer_fader_bg_style or 0
   local fader_bg = (fader_bg_style > 0) and 0x00000000 or (settings.simple_mixer_fader_bg_color or 0x404040FF)
   local handle_col = settings.simple_mixer_slider_handle_color or 0x888888FF
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), fader_bg)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), fader_bg)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), fader_bg)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), handle_col)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), handle_col)
   slider_color_pushed = true
  end
 elseif is_track_selected then
  local sel_col = settings.simple_mixer_selection_color or 0x4A90D9FF
  local sr, sg, sb = r.ImGui_ColorConvertU32ToDouble4(sel_col)
  local intensity = math.max(0.1, math.min(1.0, settings.simple_mixer_selection_intensity or 0.67))
  local lr = math.min(1, sr + 0.18)
  local lg = math.min(1, sg + 0.18)
  local lb = math.min(1, sb + 0.18)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(),        r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, intensity))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, math.min(1, intensity + 0.1)))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(),  r.ImGui_ColorConvertDouble4ToU32(sr, sg, sb, math.min(1, intensity + 0.2)))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(),       r.ImGui_ColorConvertDouble4ToU32(lr, lg, lb, 1.0))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), r.ImGui_ColorConvertDouble4ToU32(math.min(1, sr + 0.28), math.min(1, sg + 0.28), math.min(1, sb + 0.28), 1.0))
  slider_color_pushed = true
 else
  local fader_bg_style = settings.simple_mixer_fader_bg_style or 0
  local fader_bg = (fader_bg_style > 0) and 0x00000000 or (settings.simple_mixer_fader_bg_color or 0x404040FF)
  local handle_col = settings.simple_mixer_slider_handle_color or 0x888888FF
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), fader_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), handle_col)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), handle_col)
  slider_color_pushed = true
 end

 local cue_extra_colors = 0
 if _is_cue_mode then
  local cue_colors = settings.simple_mixer_cue_colors or {}
  local cc = (cue_colors[r.GetTrackGUID(_cue_track)] or settings.simple_mixer_cue_fader_color or 0xE06C75FF)
  local cr, cg, cb = r.ImGui_ColorConvertU32ToDouble4(cc)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), r.ImGui_ColorConvertDouble4ToU32(cr, cg, cb, 0.3))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), r.ImGui_ColorConvertDouble4ToU32(cr, cg, cb, 0.4))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), r.ImGui_ColorConvertDouble4ToU32(cr, cg, cb, 0.5))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), cc)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), cc)
  cue_extra_colors = 5
 end

 local slider_start_x, slider_start_y = r.ImGui_GetCursorScreenPos(ctx)
 
 local show_meters = settings.simple_mixer_show_meters ~= false
 local fixed_meter_width = math.max(4, math.min(track_width, settings.simple_mixer_meter_width or 12))
 local fader_hidden = show_meters and (fixed_meter_width >= track_width - 10)
 local slider_actual_width = (show_meters and not fader_hidden) and (track_width - fixed_meter_width - 2) or track_width
 local meter_width = show_meters and fixed_meter_width or 0
 local fader_margin = 20
 
 local fader_bg_style = settings.simple_mixer_fader_bg_style or 0
 local track_color_native = r.GetTrackColor(track)
 local track_has_color = track_color_native ~= 0
 local use_custom_fader_bg = fader_bg_style > 0 and not MixerModern()
 if use_custom_fader_bg then
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local rounding = settings.simple_mixer_channel_rounding or 0
  local track_color_rgb = nil
  if settings.simple_mixer_use_track_color and track_has_color then
   local r_val, g_val, b_val = r.ColorFromNative(track_color_native)
    local track_color_intensity = math.max(0.1, math.min(1.0, settings.simple_mixer_track_color_intensity or 1.0))
    track_color_rgb = {r_val/255 * track_color_intensity, g_val/255 * track_color_intensity, b_val/255 * track_color_intensity}
  end
  DrawFaderBackground(ctx, draw_list, slider_start_x, slider_start_y, slider_actual_width, slider_height, rounding, track_color_rgb, fader_margin)
 end
 
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), GetChannelTextColor(track))
 r.ImGui_PushItemWidth(ctx, slider_actual_width)
 
 local fader_style = MixerModern() and -1 or (settings.simple_mixer_fader_style or 0)
 local custom_fader = fader_style ~= 0
 knob_data = nil
 if fader_hidden then
  r.ImGui_Dummy(ctx, slider_actual_width, slider_height)
  r.ImGui_PopItemWidth(ctx)
  r.ImGui_PopStyleColor(ctx, 1)
 else
 if custom_fader then
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabMinSize(), 0)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 0, fader_margin)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(), 0x00000000)
  if fader_style < 0 then
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(), 0x00000000)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(), 0x00000000)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(), 0x00000000)
   r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 0) -- no frame around the fader
  end
 end
 
 local slider_format = custom_fader and "" or "%.1f"
 
 local current_track_id = is_master and "master" or r.GetTrackGUID(track)
 
 if mixer_state.fader_reset_track == current_track_id then
  if not r.ImGui_IsMouseDown(ctx, r.ImGui_MouseButton_Left()) then
   mixer_state.fader_reset_track = nil
  end
 end
 
 local rv, new_vol_db = r.ImGui_VSliderDouble(ctx, "##vol", slider_actual_width, slider_height, volume_db, -60.0, 12.0, slider_format)
 
 local just_double_clicked = false
 if not is_locked and r.ImGui_IsItemActivated(ctx) then
  mixer_state.last_fader_click = mixer_state.last_fader_click or {}
  local now = r.time_precise()
  local last = mixer_state.last_fader_click[current_track_id] or 0
  if now - last < 0.4 then
   if _is_cue_mode then
    CueBus.SetSendVolDb(track, _cue_track, 0.0)
   else
    r.SetMediaTrackInfo_Value(track, "D_VOL", 1.0)
   end
   mixer_state.fader_reset_track = current_track_id
   just_double_clicked = true
   mixer_state.last_fader_click[current_track_id] = 0
  else
   mixer_state.last_fader_click[current_track_id] = now
  end
 end
 
 if rv and not just_double_clicked and mixer_state.fader_reset_track ~= current_track_id then
  local new_volume = 10.0 ^ (new_vol_db / 20.0)
  local delta_db = new_vol_db - volume_db
  if _is_cue_mode then
   CueBus.SetSendVolDb(track, _cue_track, new_vol_db)
  else
   r.SetMediaTrackInfo_Value(track, "D_VOL", new_volume)
  end
  local track_guid = is_master and "master" or r.GetTrackGUID(track)
  if not _is_cue_mode and mixer_state.linked_channels[track_guid] then
   for linked_guid, _ in pairs(mixer_state.linked_channels[track_guid]) do
    local linked_track = nil
    if linked_guid == "master" then
     linked_track = r.GetMasterTrack(0)
    else
     for i = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, i)
      if r.GetTrackGUID(tr) == linked_guid then
       linked_track = tr
       break
      end
     end
    end
    if linked_track then
     local linked_vol = r.GetMediaTrackInfo_Value(linked_track, "D_VOL")
     local linked_db = 20.0 * math.log(linked_vol, 10)
     local new_linked_db = math.max(-60, math.min(12, linked_db + delta_db))
     local new_linked_vol = 10.0 ^ (new_linked_db / 20.0)
     r.SetMediaTrackInfo_Value(linked_track, "D_VOL", new_linked_vol)
    end
   end
  end
 end
 
 if custom_fader then
  r.ImGui_PopStyleColor(ctx, fader_style < 0 and 5 or 2)
  r.ImGui_PopStyleVar(ctx, fader_style < 0 and 3 or 2)
 end

 r.ImGui_PopItemWidth(ctx)
 r.ImGui_PopStyleColor(ctx, 1)
 end
 if custom_fader and not fader_hidden then
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local center_x = slider_start_x + slider_actual_width * 0.5
  local track_line_width = 4
  local groove_top = slider_start_y + fader_margin
  local groove_bottom = slider_start_y + slider_height - fader_margin
  local groove_left = center_x - track_line_width * 0.5
  local groove_right = center_x + track_line_width * 0.5

  local normalized = (volume_db + 60.0) / 72.0
  normalized = math.max(0, math.min(1, normalized))
  local fader_travel = slider_height - fader_margin * 2
  local knob_y = slider_start_y + slider_height - fader_margin - fader_travel * normalized

  if fader_style < 0 then
   -- Modern: a thin groove, filled below the cap in the track colour
   MixerModernGroove(draw_list, center_x, groove_top, groove_bottom, knob_y, MixerModernFill(track, is_master, is_track_selected))
  else
  r.ImGui_DrawList_AddRectFilled(draw_list, groove_left, groove_top, groove_right, groove_bottom, 0x0A0A0AFF, 1)
  r.ImGui_DrawList_AddLine(draw_list, groove_left, groove_top, groove_left, groove_bottom, 0x000000FF, 1)
  r.ImGui_DrawList_AddLine(draw_list, groove_left, groove_top, groove_right, groove_top, 0x000000FF, 1)
  r.ImGui_DrawList_AddLine(draw_list, groove_right - 1, groove_top, groove_right - 1, groove_bottom, 0x404040FF, 1)
  r.ImGui_DrawList_AddLine(draw_list, groove_left, groove_bottom - 1, groove_right, groove_bottom - 1, 0x404040FF, 1)
  local inner_highlight = 0x1A1A1A88
  r.ImGui_DrawList_AddRectFilled(draw_list, groove_left + 1, groove_top + 1, groove_right - 1, groove_top + 4, inner_highlight, 0)
  end

  local handle_scale = settings.simple_mixer_fader_handle_scale or 1.0
  handle_scale = math.max(0.5, math.min(2.5, handle_scale))
  local knob_width = math.min(slider_actual_width * 0.55 * handle_scale, 24 * handle_scale)
  local knob_height = 20 * handle_scale
  if fader_style == 7 or fader_style == 8 then knob_height = 34 * handle_scale end
  if fader_style < 0 then knob_height = 14 * handle_scale end
  local max_knob_height = math.max(4, slider_height - fader_margin * 2)
  if knob_height > max_knob_height then knob_height = max_knob_height end
  local knob_x = center_x - knob_width * 0.5
  local knob_top = knob_y - knob_height * 0.5
  local knob_bottom = knob_y + knob_height * 0.5
  local knob_right = knob_x + knob_width
  
  knob_data = {
   draw_list = draw_list,
   knob_x = knob_x,
   knob_y = knob_y,
   knob_top = knob_top,
   knob_bottom = knob_bottom,
   knob_right = knob_right,
   knob_width = knob_width,
   knob_height = knob_height,
   hovered = r.ImGui_IsItemHovered(ctx),
   active = r.ImGui_IsItemActive(ctx),
  }
 end

 local track_icon_position = settings.simple_mixer_track_icon_position or "overlay"
 if settings.simple_mixer_show_track_icons and not is_master and track_icon_position == "overlay" then
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local opacity = settings.simple_mixer_track_icon_opacity or 0.3
  DrawTrackIcon(ctx, draw_list, track, slider_start_x, slider_start_y, slider_actual_width, slider_height, opacity)
 end

 if custom_fader and knob_data then
  local draw_list = knob_data.draw_list
  local knob_x = knob_data.knob_x
  local knob_y = knob_data.knob_y
  local knob_top = knob_data.knob_top
  local knob_bottom = knob_data.knob_bottom
  local knob_right = knob_data.knob_right
  local knob_width = knob_data.knob_width
  local knob_height = knob_data.knob_height

  if fader_style < 0 and MixerThemeCap(draw_list, knob_x + knob_width * 0.5, knob_y, slider_actual_width, slider_height - 40) then
   -- drawn: the theme's own cap
  elseif fader_style < 0 then
   MixerModernCap(draw_list, knob_x, knob_top, knob_right, knob_bottom, knob_data.hovered or knob_data.active, is_track_selected)
  elseif fader_style == 1 then
   local knob_color = 0x222222FF
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x, knob_top, knob_right, knob_bottom, knob_color, 2)
   local highlight_height = 4
   local highlight_color_top = 0x606060AA
   local highlight_color_bottom = 0x40404000
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x + 1, knob_top + 1, knob_right - 1, knob_top + highlight_height, highlight_color_top, highlight_color_top, highlight_color_bottom, highlight_color_bottom)
   local groove_color = 0x777777AA
   local groove_spacing = 3
   local num_grooves = math.floor(knob_height / groove_spacing) - 1
   local groove_start_y = knob_y - (num_grooves - 1) * groove_spacing * 0.5
   for i = 0, num_grooves - 1 do
    local gy = groove_start_y + i * groove_spacing
    r.ImGui_DrawList_AddLine(draw_list, knob_x + knob_width * 0.15, gy, knob_x + knob_width * 0.85, gy, groove_color, 1)
   end
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x00000088, 2, 0, 1)
  elseif fader_style == 2 then
   local shadow_offset = 3
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x + shadow_offset, knob_top + shadow_offset, knob_right + shadow_offset, knob_bottom + shadow_offset, 0x00000066, 3)
   local knob_color_bottom = 0x1A1A1AFF
   local knob_color_top = 0x3D3D3DFF
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, knob_top, knob_right, knob_bottom, knob_color_top, knob_color_top, knob_color_bottom, knob_color_bottom)
   local bevel_top = 0x5A5A5AFF
   local bevel_bottom = 0x0A0A0AFF
   r.ImGui_DrawList_AddLine(draw_list, knob_x, knob_top, knob_right, knob_top, bevel_top, 2)
   r.ImGui_DrawList_AddLine(draw_list, knob_x, knob_bottom, knob_right, knob_bottom, bevel_bottom, 2)
   local center_line_y = knob_y
   r.ImGui_DrawList_AddLine(draw_list, knob_x + knob_width * 0.2, center_line_y, knob_x + knob_width * 0.8, center_line_y, 0x888888FF, 2)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x000000AA, 3, 0, 1)
  elseif fader_style == 3 then
   local knob_color = 0x2A2A2AFF
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x, knob_top, knob_right, knob_bottom, knob_color, 2)
   local led_height = 4
   local led_width = knob_width - 8
   local led_x = knob_x + 4
   local led_y = knob_y - led_height * 0.5
   local led_color
   if volume_db > 0 then
    led_color = 0xFF3333FF
   elseif volume_db > -6 then
    led_color = 0xFFAA33FF
   elseif volume_db > -18 then
    led_color = 0x33FF33FF
   else
    led_color = 0x228822FF
   end
   local glow_color = (led_color & 0xFFFFFF00) | 0x44
   r.ImGui_DrawList_AddRectFilled(draw_list, led_x - 1, led_y - 2, led_x + led_width + 1, led_y + led_height + 2, glow_color, 2)
   r.ImGui_DrawList_AddRectFilled(draw_list, led_x, led_y, led_x + led_width, led_y + led_height, led_color, 1)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x00000088, 2, 0, 1)
  elseif fader_style == 4 then
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x + 2, knob_top + 2, knob_right + 2, knob_bottom + 2, 0x00000044, 4)
   local glass_top = 0x8899AACC
   local glass_bottom = 0x44556688
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, knob_top, knob_right, knob_bottom, glass_top, glass_top, glass_bottom, glass_bottom)
   local shine_height = knob_height * 0.35
   local shine_top = 0xFFFFFF66
   local shine_bottom = 0xFFFFFF00
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x + 2, knob_top + 1, knob_right - 2, knob_top + shine_height, shine_top, shine_top, shine_bottom, shine_bottom)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0xAABBCCFF, 4, 0, 1)
   local center_dot_y = knob_y
   r.ImGui_DrawList_AddCircleFilled(draw_list, knob_x + knob_width * 0.5, center_dot_y, 2, 0xFFFFFFAA, 8)
  elseif fader_style == 5 then
   local knob_color = 0x1A1A1AFF
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x, knob_top, knob_right, knob_bottom, knob_color, 3)
   local meter_left = knob_x + 3
   local meter_right = knob_right - 3
   local meter_top = knob_top + 4
   local meter_bottom = knob_bottom - 4
   local meter_center_x = (meter_left + meter_right) * 0.5
   local meter_center_y = meter_bottom
   local needle_length = (meter_bottom - meter_top) * 0.85
   r.ImGui_DrawList_AddRectFilled(draw_list, meter_left, meter_top, meter_right, meter_bottom, 0x2A2A1AFF, 2)
   local num_ticks = 7
   for i = 0, num_ticks do
    local tick_angle = math.pi * 0.15 + (math.pi * 0.7) * (i / num_ticks)
    local tick_x1 = meter_center_x - math.cos(tick_angle) * needle_length * 0.7
    local tick_y1 = meter_center_y - math.sin(tick_angle) * needle_length * 0.7
    local tick_x2 = meter_center_x - math.cos(tick_angle) * needle_length * 0.9
    local tick_y2 = meter_center_y - math.sin(tick_angle) * needle_length * 0.9
    local tick_color = i >= 5 and 0xFF4444FF or 0x888866FF
    r.ImGui_DrawList_AddLine(draw_list, tick_x1, tick_y1, tick_x2, tick_y2, tick_color, 1)
   end
   local needle_pos = (volume_db + 60) / 72
   needle_pos = math.max(0, math.min(1, needle_pos))
   local needle_angle = math.pi * 0.15 + (math.pi * 0.7) * needle_pos
   local needle_x = meter_center_x - math.cos(needle_angle) * needle_length
   local needle_y = meter_center_y - math.sin(needle_angle) * needle_length
   r.ImGui_DrawList_AddLine(draw_list, meter_center_x, meter_center_y, needle_x, needle_y, 0xFF6633FF, 1.5)
   r.ImGui_DrawList_AddCircleFilled(draw_list, meter_center_x, meter_center_y, 2, 0xCC5522FF, 8)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x00000088, 3, 0, 1)
  elseif fader_style == 6 then
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x0A0A12FF, 2)
   local cyber_color = settings.simple_mixer_fader_cyberpunk_color or 0x00FFFFFF
   local pulse = (math.sin(r.time_precise() * 4) + 1) * 0.5
   local glow_thickness = 2 + pulse * 3
   r.ImGui_DrawList_AddRect(draw_list, knob_x - 2, knob_top - 2, knob_right + 2, knob_bottom + 2, cyber_color, 3, 0, glow_thickness)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, cyber_color, 2, 0, 1.5)
   local line_y1 = knob_y - 3
   local line_y2 = knob_y + 3
   r.ImGui_DrawList_AddLine(draw_list, knob_x + 3, line_y1, knob_right - 3, line_y1, cyber_color, 1)
   r.ImGui_DrawList_AddLine(draw_list, knob_x + 3, line_y2, knob_right - 3, line_y2, cyber_color, 1)
   local corner_size = 3
   r.ImGui_DrawList_AddTriangleFilled(draw_list, knob_x, knob_top, knob_x + corner_size, knob_top, knob_x, knob_top + corner_size, cyber_color)
   r.ImGui_DrawList_AddTriangleFilled(draw_list, knob_right, knob_top, knob_right - corner_size, knob_top, knob_right, knob_top + corner_size, cyber_color)
   r.ImGui_DrawList_AddTriangleFilled(draw_list, knob_x, knob_bottom, knob_x + corner_size, knob_bottom, knob_x, knob_bottom - corner_size, cyber_color)
   r.ImGui_DrawList_AddTriangleFilled(draw_list, knob_right, knob_bottom, knob_right - corner_size, knob_bottom, knob_right, knob_bottom - corner_size, cyber_color)
  elseif fader_style == 7 then
   local shadow_off = 2
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x + shadow_off, knob_top + shadow_off + 1, knob_right + shadow_off, knob_bottom + shadow_off + 1, 0x00000088, 1)
   local dark_edge    = 0x0A0A0AFF
   local peak_top     = 0x5E5E5EFF
   local peak_bot     = 0x7A7A7AFF
   local mid_color    = 0x141414FF
   local band1_top = knob_top
   local band1_bot = knob_top + knob_height * 0.18
   local band2_top = band1_bot
   local band2_bot = knob_top + knob_height * 0.42
   local band3_top = band2_bot
   local band3_bot = knob_top + knob_height * 0.58
   local band4_top = band3_bot
   local band4_bot = knob_top + knob_height * 0.82
   local band5_top = band4_bot
   local band5_bot = knob_bottom
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band1_top, knob_right, band1_bot, dark_edge, dark_edge, peak_top, peak_top)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band2_top, knob_right, band2_bot, peak_top, peak_top, mid_color, mid_color)
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x, band3_top, knob_right, band3_bot, mid_color, 0)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band4_top, knob_right, band4_bot, mid_color, mid_color, peak_bot, peak_bot)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band5_top, knob_right, band5_bot, peak_bot, peak_bot, dark_edge, dark_edge)
   r.ImGui_DrawList_AddLine(draw_list, knob_x, band1_bot, knob_right, band1_bot, 0xFFFFFF33, 1)
   r.ImGui_DrawList_AddLine(draw_list, knob_x, band4_bot, knob_right, band4_bot, 0xFFFFFF33, 1)
   local rib_left = knob_x + 2
   local rib_right = knob_right - 2
   for i = 1, 3 do
    local frac = i / 4
    local gy_top = knob_y - (knob_y - band1_bot) * frac
    local gy_bot = knob_y + (band4_bot - knob_y) * frac
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_top, rib_right, gy_top, 0x00000099, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_top + 1, rib_right, gy_top + 1, 0xFFFFFF22, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_bot, rib_right, gy_bot, 0x00000099, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_bot + 1, rib_right, gy_bot + 1, 0xFFFFFF22, 1)
   end
   r.ImGui_DrawList_AddLine(draw_list, knob_x, knob_y, knob_right, knob_y, 0x888888FF, 1)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x000000FF, 0, 0, 1)
  elseif fader_style == 8 then
   local shadow_off = 2
   r.ImGui_DrawList_AddRectFilled(draw_list, knob_x + shadow_off, knob_top + shadow_off + 1, knob_right + shadow_off, knob_bottom + shadow_off + 1, 0x00000088, 1)
   local edge_top   = 0x5E5E5EFF
   local edge_bot   = 0x6E6E6EFF
   local peak_top   = 0xC8C8C8FF
   local peak_bot   = 0xE8E8E8FF
   local mid_top    = 0x7A7A7AFF
   local mid_bot    = 0x8A8A8AFF
   local band1_top = knob_top
   local band1_bot = knob_top + knob_height * 0.18
   local band2_top = band1_bot
   local band2_bot = knob_top + knob_height * 0.42
   local band3_top = band2_bot
   local band3_bot = knob_top + knob_height * 0.58
   local band4_top = band3_bot
   local band4_bot = knob_top + knob_height * 0.82
   local band5_top = band4_bot
   local band5_bot = knob_bottom
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band1_top, knob_right, band1_bot, edge_top, edge_top, peak_top, peak_top)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band2_top, knob_right, band2_bot, peak_top, peak_top, mid_top, mid_top)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band3_top, knob_right, band3_bot, mid_top, mid_top, mid_bot, mid_bot)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band4_top, knob_right, band4_bot, mid_bot, mid_bot, peak_bot, peak_bot)
   r.ImGui_DrawList_AddRectFilledMultiColor(draw_list, knob_x, band5_top, knob_right, band5_bot, peak_bot, peak_bot, edge_bot, edge_bot)
   r.ImGui_DrawList_AddLine(draw_list, knob_x, band1_bot, knob_right, band1_bot, 0xFFFFFF55, 1)
   r.ImGui_DrawList_AddLine(draw_list, knob_x, band4_bot, knob_right, band4_bot, 0xFFFFFF55, 1)
   local rib_left = knob_x + 2
   local rib_right = knob_right - 2
   for i = 1, 3 do
    local frac = i / 4
    local gy_top = knob_y - (knob_y - band1_bot) * frac
    local gy_bot = knob_y + (band4_bot - knob_y) * frac
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_top, rib_right, gy_top, 0x55555566, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_top + 1, rib_right, gy_top + 1, 0xFFFFFF33, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_bot, rib_right, gy_bot, 0x55555566, 1)
    r.ImGui_DrawList_AddLine(draw_list, rib_left, gy_bot + 1, rib_right, gy_bot + 1, 0xFFFFFF33, 1)
   end
   r.ImGui_DrawList_AddLine(draw_list, knob_x, knob_y, knob_right, knob_y, 0x000000FF, 1)
   r.ImGui_DrawList_AddRect(draw_list, knob_x, knob_top, knob_right, knob_bottom, 0x222222FF, 0, 0, 1)
  end
 end

 if fader_style < 0 then
  if not fader_hidden then
   mixer_state.modern_text_right = MixerModernValue(ctx, r.ImGui_GetWindowDrawList(ctx), slider_start_x, slider_start_y, slider_actual_width, fader_margin, volume_db, show_meters)
  end
 elseif custom_fader then
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local text_color = 0xCCCCCCFF
  local vol_text = string.format("%.1f", volume_db)
  local text_w, text_h = r.ImGui_CalcTextSize(ctx, vol_text)
  local text_x = slider_start_x + (slider_actual_width - text_w) * 0.5
  local text_y = slider_start_y + 4
  r.ImGui_DrawList_AddText(draw_list, text_x, text_y, text_color, vol_text)
 end

 if show_meters and meter_width > 0 then
  UpdateMeterData(track_guid_for_fx, track)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local meter_x = fader_hidden and slider_start_x or (slider_start_x + slider_actual_width + 2)
  local meter_y = slider_start_y
  local meter_height = slider_height
  local meter_draw_width = fader_hidden and track_width or meter_width
  if fader_style < 0 then
   -- room left of the meter for the scale numbers: right of the cap
   local cap_half = math.min(slider_actual_width * 0.55, 24) * math.max(0.5, math.min(2.5, settings.simple_mixer_fader_handle_scale or 1.0)) * 0.5
   cap_half = (MixerThemeCapSize(slider_actual_width, slider_height - 40) or cap_half * 2) * 0.5
   mixer_state.modern_scale_room = fader_hidden and 0 or (slider_actual_width * 0.5 - cap_half - 2)
   if fader_hidden then mixer_state.modern_text_right = meter_x end
  end
  local meter_data = DrawMeter(ctx, draw_list, meter_x, meter_y, meter_draw_width, meter_height, track_guid_for_fx, fader_margin)
  
  local peak_L_db = PeakToDb(meter_data.peak_L_decay)
  local peak_R_db = PeakToDb(meter_data.peak_R_decay)
  local max_peak_db = math.max(peak_L_db, peak_R_db)
  local gain_indicator_color = nil
  local gain_status = ""
  if max_peak_db > -0.5 then
   gain_indicator_color = 0xFF0000FF
   gain_status = "HOT!"
  elseif max_peak_db > -6 then
   gain_indicator_color = 0xFF8800FF
   gain_status = "Loud"
  elseif max_peak_db < -40 and max_peak_db > -100 then
   gain_indicator_color = 0x4488FFFF
   gain_status = "Low"
  end
  if gain_indicator_color and settings.simple_mixer_show_gain_staging ~= false then
   local indicator_y = meter_y - 14
   local indicator_w = fader_hidden and track_width or (slider_actual_width + meter_width + 2)
   if fader_style < 0 then
    gain_indicator_color = MixerStripReads(gain_indicator_color)
    -- Modern: a small dot and the word in its colour, no filled bar
    local text_w = CalcTextSizeCached(gain_status) * (9 / r.ImGui_GetFontSize(ctx))
    local text_x = slider_start_x + (indicator_w - text_w + 7) / 2
    -- on the line with the fader value (left) and the peak (right) when it fits
    -- between them: above that line it would run through the buttons or the FX bar
    if track_width - 50 >= text_w + 12 then
     indicator_y, text_x = meter_y + 2, slider_start_x + 32 + (track_width - 50 - text_w + 7) / 2
    end
    r.ImGui_DrawList_AddCircleFilled(draw_list, text_x - 5, indicator_y + 6, 2.5, gain_indicator_color, 10)
    r.ImGui_DrawList_AddTextEx(draw_list, nil, 9, text_x, indicator_y + 1, gain_indicator_color, gain_status)
   else
   r.ImGui_DrawList_AddRectFilled(draw_list, slider_start_x, indicator_y, slider_start_x + indicator_w, indicator_y + 12, gain_indicator_color, 2)
   local text_w = r.ImGui_CalcTextSize(ctx, gain_status)
   local text_x = slider_start_x + (indicator_w - text_w) / 2
   r.ImGui_DrawList_AddText(draw_list, text_x, indicator_y, 0xFFFFFFFF, gain_status)
   end
  end
  
  local mx, my = r.ImGui_GetMousePos(ctx)
  if mx >= meter_x and mx <= meter_x + meter_width and my >= meter_y and my <= meter_y + meter_height then
   local hold_L_db = PeakToDb(meter_data.peak_L_hold)
   local hold_R_db = PeakToDb(meter_data.peak_R_hold)
   local tooltip = string.format("L: %.1f dB (peak: %.1f)\nR: %.1f dB (peak: %.1f)", 
    peak_L_db > -100 and peak_L_db or -math.huge,
    hold_L_db > -100 and hold_L_db or -math.huge,
    peak_R_db > -100 and peak_R_db or -math.huge,
    hold_R_db > -100 and hold_R_db or -math.huge)
   r.ImGui_SetTooltip(ctx, tooltip)
  end
 end

 if not is_locked and r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, r.ImGui_MouseButton_Left()) then
  r.SetMediaTrackInfo_Value(track, "D_VOL", 1.0)
 end
 
 if r.ImGui_IsItemClicked(ctx, r.ImGui_MouseButton_Right()) then
  r.ImGui_OpenPopup(ctx, "FaderContextMenu##" .. (is_master and "master" or idx))
 end
 
 if is_locked then r.ImGui_EndDisabled(ctx) end
 if r.ImGui_BeginPopup(ctx, "FaderContextMenu##" .. (is_master and "master" or idx)) then
  local track_guid = is_master and "master" or r.GetTrackGUID(track)
  if r.ImGui_BeginMenu(ctx, "Volume") then
   if r.ImGui_MenuItem(ctx, "Reset to 0 dB") then
    r.SetMediaTrackInfo_Value(track, "D_VOL", 1.0)
   end
   r.ImGui_Separator(ctx)
   if r.ImGui_MenuItem(ctx, "-6 dB") then
    r.SetMediaTrackInfo_Value(track, "D_VOL", 10.0 ^ (-6.0 / 20.0))
   end
   if r.ImGui_MenuItem(ctx, "-12 dB") then
    r.SetMediaTrackInfo_Value(track, "D_VOL", 10.0 ^ (-12.0 / 20.0))
   end
   if r.ImGui_MenuItem(ctx, "-18 dB") then
    r.SetMediaTrackInfo_Value(track, "D_VOL", 10.0 ^ (-18.0 / 20.0))
   end
   if r.ImGui_MenuItem(ctx, "-inf dB (Mute)") then
    r.SetMediaTrackInfo_Value(track, "D_VOL", 0.0)
   end
   r.ImGui_EndMenu(ctx)
  end
  
  if r.ImGui_BeginMenu(ctx, "A/B Compare") then
   local has_a = mixer_state.ab_state[track_guid] and mixer_state.ab_state[track_guid].a
   local has_b = mixer_state.ab_state[track_guid] and mixer_state.ab_state[track_guid].b
   local current_ab = mixer_state.ab_current[track_guid] or "a"
   if r.ImGui_MenuItem(ctx, "Store A", nil, false) then
    mixer_state.ab_state[track_guid] = mixer_state.ab_state[track_guid] or {}
    mixer_state.ab_state[track_guid].a = volume_db
   end
   if r.ImGui_MenuItem(ctx, "Store B", nil, false) then
    mixer_state.ab_state[track_guid] = mixer_state.ab_state[track_guid] or {}
    mixer_state.ab_state[track_guid].b = volume_db
   end
   r.ImGui_Separator(ctx)
   if has_a and has_b then
    if r.ImGui_MenuItem(ctx, "Switch to A", nil, current_ab == "a") then
     local vol_a = mixer_state.ab_state[track_guid].a
     r.SetMediaTrackInfo_Value(track, "D_VOL", 10.0 ^ (vol_a / 20.0))
     mixer_state.ab_current[track_guid] = "a"
    end
    if r.ImGui_MenuItem(ctx, "Switch to B", nil, current_ab == "b") then
     local vol_b = mixer_state.ab_state[track_guid].b
     r.SetMediaTrackInfo_Value(track, "D_VOL", 10.0 ^ (vol_b / 20.0))
     mixer_state.ab_current[track_guid] = "b"
    end
   else
    r.ImGui_TextDisabled(ctx, "Store A and B first")
   end
   if has_a or has_b then
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Clear A/B") then
     mixer_state.ab_state[track_guid] = nil
     mixer_state.ab_current[track_guid] = nil
    end
   end
   r.ImGui_EndMenu(ctx)
  end
  
  if not is_master then
   if r.ImGui_BeginMenu(ctx, "Link Channel") then
    local current_links = mixer_state.linked_channels[track_guid] or {}
    local has_links = next(current_links) ~= nil
    for i = 0, r.CountTracks(0) - 1 do
     local other_track = r.GetTrack(0, i)
     local other_guid = r.GetTrackGUID(other_track)
     if other_guid ~= track_guid then
      local _, other_name = r.GetTrackName(other_track)
      local other_num = math.floor(r.GetMediaTrackInfo_Value(other_track, "IP_TRACKNUMBER"))
      local display = other_num .. ": " .. (other_name ~= "" and other_name or "Track " .. other_num)
      local is_linked = current_links[other_guid] == true
      if r.ImGui_MenuItem(ctx, display, nil, is_linked) then
       if is_linked then
        mixer_state.linked_channels[track_guid][other_guid] = nil
        if mixer_state.linked_channels[other_guid] then
         mixer_state.linked_channels[other_guid][track_guid] = nil
        end
       else
        mixer_state.linked_channels[track_guid] = mixer_state.linked_channels[track_guid] or {}
        mixer_state.linked_channels[track_guid][other_guid] = true
        mixer_state.linked_channels[other_guid] = mixer_state.linked_channels[other_guid] or {}
        mixer_state.linked_channels[other_guid][track_guid] = true
       end
      end
     end
    end
    if has_links then
     r.ImGui_Separator(ctx)
     if r.ImGui_MenuItem(ctx, "Unlink All") then
      for linked_guid, _ in pairs(current_links) do
       if mixer_state.linked_channels[linked_guid] then
        mixer_state.linked_channels[linked_guid][track_guid] = nil
       end
      end
      mixer_state.linked_channels[track_guid] = nil
     end
    end
    r.ImGui_EndMenu(ctx)
   end
  end
  
  r.ImGui_Separator(ctx)
  
  if not is_master then
   if r.ImGui_BeginMenu(ctx, "Track") then
    if r.ImGui_MenuItem(ctx, "Rename Track...") then
     mixer_state.editing_track_guid = r.GetTrackGUID(track)
     mixer_state.editing_track_name = track_name
    end
    if r.ImGui_MenuItem(ctx, "Duplicate Track") then
     r.SetOnlyTrackSelected(track)
     r.Main_OnCommand(40062, 0)
    end
    if r.ImGui_MenuItem(ctx, "Lock Track Controls") then
     r.SetOnlyTrackSelected(track)
     r.Main_OnCommand(41314, 0)
     track_lock_cache[r.GetTrackGUID(track)] = nil
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_BeginMenu(ctx, "Create Folder") then
     if r.ImGui_MenuItem(ctx, "Around This Track") then
      local idx = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
      r.PreventUIRefresh(1)
      r.Undo_BeginBlock()
      r.InsertTrackAtIndex(idx, true)
      local parent = r.GetTrack(0, idx)
      r.GetSetMediaTrackInfo_String(parent, "P_NAME", "Folder", true)
      r.SetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH", 1)
      local child = r.GetTrack(0, idx + 1)
      local old_depth = r.GetMediaTrackInfo_Value(child, "I_FOLDERDEPTH")
      r.SetMediaTrackInfo_Value(child, "I_FOLDERDEPTH", old_depth - 1)
      local new_guid = r.GetTrackGUID(parent)
      local hidden = GetProjectMixerHiddenTracks()
      hidden[new_guid] = nil
      SaveProjectMixerHiddenTracks(hidden)
      local pmt = GetProjectMixerTracks()
      local has = false
      for _, g in ipairs(pmt) do if g == new_guid then has = true break end end
      if not has then
       local child_guid = r.GetTrackGUID(child)
       local insert_pos = #pmt + 1
       for i, g in ipairs(pmt) do if g == child_guid then insert_pos = i break end end
       table.insert(pmt, insert_pos, new_guid)
       SaveProjectMixerTracks(pmt)
      end
      r.Undo_EndBlock("TK Mixer: Create folder around track", -1)
      r.PreventUIRefresh(-1)
      r.TrackList_AdjustWindows(false)
      r.UpdateArrange()
     end
     local num_selected = r.CountSelectedTracks(0)
     local can_from_sel = num_selected >= 2 and r.IsTrackSelected(track)
     if not can_from_sel then r.ImGui_BeginDisabled(ctx) end
     if r.ImGui_MenuItem(ctx, "From Selected Tracks (" .. num_selected .. ")") then
      local min_idx, max_idx = math.huge, -1
      for i = 0, r.CountSelectedTracks(0) - 1 do
       local t = r.GetSelectedTrack(0, i)
       local n = math.floor(r.GetMediaTrackInfo_Value(t, "IP_TRACKNUMBER")) - 1
       if n < min_idx then min_idx = n end
       if n > max_idx then max_idx = n end
      end
      if min_idx ~= math.huge and max_idx >= min_idx then
       r.PreventUIRefresh(1)
       r.Undo_BeginBlock()
       r.InsertTrackAtIndex(min_idx, true)
       local parent = r.GetTrack(0, min_idx)
       r.GetSetMediaTrackInfo_String(parent, "P_NAME", "Folder", true)
       r.SetMediaTrackInfo_Value(parent, "I_FOLDERDEPTH", 1)
       local last = r.GetTrack(0, max_idx + 1)
       local old_depth = r.GetMediaTrackInfo_Value(last, "I_FOLDERDEPTH")
       r.SetMediaTrackInfo_Value(last, "I_FOLDERDEPTH", old_depth - 1)
       local new_guid = r.GetTrackGUID(parent)
       local hidden = GetProjectMixerHiddenTracks()
       hidden[new_guid] = nil
       SaveProjectMixerHiddenTracks(hidden)
       local pmt = GetProjectMixerTracks()
       local has = false
       for _, g in ipairs(pmt) do if g == new_guid then has = true break end end
       if not has then
        local first_child = r.GetTrack(0, min_idx + 1)
        local fc_guid = first_child and r.GetTrackGUID(first_child) or nil
        local insert_pos = #pmt + 1
        if fc_guid then
         for i, g in ipairs(pmt) do if g == fc_guid then insert_pos = i break end end
        end
        table.insert(pmt, insert_pos, new_guid)
        SaveProjectMixerTracks(pmt)
       end
       r.Undo_EndBlock("TK Mixer: Create folder from selection", -1)
       r.PreventUIRefresh(-1)
       r.TrackList_AdjustWindows(false)
       r.UpdateArrange()
      end
     end
     if not can_from_sel then r.ImGui_EndDisabled(ctx) end
     r.ImGui_EndMenu(ctx)
    end
    r.ImGui_Separator(ctx)
    local track_has_spacer = r.GetMediaTrackInfo_Value(track, "I_SPACER") > 0
    if track_has_spacer then
     if r.ImGui_MenuItem(ctx, "Remove Divider") then
      r.Undo_BeginBlock()
      r.SetMediaTrackInfo_Value(track, "I_SPACER", 0)
      r.TrackList_AdjustWindows(false)
      r.UpdateTimeline()
      r.Undo_EndBlock("Remove track divider", -1)
     end
    end
    if r.ImGui_MenuItem(ctx, "Hide from Mixer") then
     should_remove = true
    end
    local num_selected = r.CountSelectedTracks(0)
    if num_selected > 1 and r.IsTrackSelected(track) then
     if r.ImGui_MenuItem(ctx, "Delete Selected Tracks (" .. num_selected .. ")") then
      should_delete_selected = true
     end
    end
    if r.ImGui_MenuItem(ctx, "Delete Track") then
     should_delete = true
    end
    r.ImGui_EndMenu(ctx)
   end
  end
  
  if r.ImGui_BeginMenu(ctx, "Routing") then
   if r.ImGui_MenuItem(ctx, "Open Routing Window...") then
    r.SetOnlyTrackSelected(track)
    r.Main_OnCommand(40293, 0)
   end
   r.ImGui_Separator(ctx)
   local is_master_send = r.GetMediaTrackInfo_Value(track, "B_MAINSEND") == 1
   if r.ImGui_MenuItem(ctx, "Master/Parent Send", nil, is_master_send) then
    r.SetMediaTrackInfo_Value(track, "B_MAINSEND", is_master_send and 0 or 1)
   end
   r.ImGui_EndMenu(ctx)
  end
  
  if r.ImGui_BeginMenu(ctx, "FX") then
   if r.ImGui_MenuItem(ctx, "Show FX Chain...") then
    r.TrackFX_Show(track, 0, 1)
   end
   local fx_count = r.TrackFX_GetCount(track)
   local all_bypassed = true
   for i = 0, fx_count - 1 do
    if r.TrackFX_GetEnabled(track, i) then all_bypassed = false break end
   end
   if r.ImGui_MenuItem(ctx, "Bypass All FX", nil, all_bypassed) then
    for i = 0, fx_count - 1 do
     r.TrackFX_SetEnabled(track, i, all_bypassed)
    end
   end
   if fx_count > 0 then
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Clear FX Chain") then
     for i = fx_count - 1, 0, -1 do
      r.TrackFX_Delete(track, i)
     end
    end
   end
   r.ImGui_EndMenu(ctx)
  end
  
  if not is_master then
   if r.ImGui_BeginMenu(ctx, "Automation") then
    local current_mode = r.GetMediaTrackInfo_Value(track, "I_AUTOMODE")
    if r.ImGui_MenuItem(ctx, "Trim/Read", nil, current_mode == 0) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 0)
    end
    if r.ImGui_MenuItem(ctx, "Read", nil, current_mode == 1) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 1)
    end
    if r.ImGui_MenuItem(ctx, "Touch", nil, current_mode == 2) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 2)
    end
    if r.ImGui_MenuItem(ctx, "Write", nil, current_mode == 3) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 3)
    end
    if r.ImGui_MenuItem(ctx, "Latch", nil, current_mode == 4) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 4)
    end
    if r.ImGui_MenuItem(ctx, "Latch Preview", nil, current_mode == 5) then
     r.SetMediaTrackInfo_Value(track, "I_AUTOMODE", 5)
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Show Track Envelopes...") then
     r.SetOnlyTrackSelected(track)
     r.Main_OnCommand(42678, 0)
    end
    r.ImGui_EndMenu(ctx)
   end
   
   if r.ImGui_BeginMenu(ctx, "Grouping") then
    local group_flags = r.GetSetTrackGroupMembership(track, "VOLUME_LEAD", 0, 0)
    local is_grouped = group_flags ~= 0
    if r.ImGui_MenuItem(ctx, "Group Selected Tracks") then
     r.Main_OnCommand(40497, 0)
    end
    if r.ImGui_MenuItem(ctx, "Remove from All Groups") then
     r.SetOnlyTrackSelected(track)
     r.Main_OnCommand(40500, 0)
    end
    r.ImGui_EndMenu(ctx)
   end
   
   if r.ImGui_BeginMenu(ctx, "Color") then
    if r.ImGui_MenuItem(ctx, "Set Track Color...") then
     local current_color = r.GetTrackColor(track)
     local rv, gv, bv = r.ColorFromNative(current_color)
     local retval, new_color = r.GR_SelectColor(r.GetMainHwnd(), r.ColorToNative(rv, gv, bv))
     if retval ~= 0 then
      r.SetTrackColor(track, new_color | 0x1000000)
     end
    end
    if r.ImGui_MenuItem(ctx, "Random Color") then
     local random_color = r.ColorToNative(math.random(50, 255), math.random(50, 255), math.random(50, 255)) | 0x1000000
     r.SetTrackColor(track, random_color)
    end
    if r.ImGui_MenuItem(ctx, "Remove Color") then
     r.SetTrackColor(track, 0)
    end
    if is_folder then
     r.ImGui_Separator(ctx)
     local parent_color = r.GetTrackColor(track)
     local has_color = parent_color ~= 0
     if not has_color then r.ImGui_BeginDisabled(ctx) end
     if r.ImGui_MenuItem(ctx, "Apply Color to Children") then
      local parent_idx = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
      local end_idx = GetTrackBlockEnd(parent_idx)
      r.Undo_BeginBlock()
      for i = parent_idx + 1, end_idx do
       local ch = r.GetTrack(0, i)
       if ch then r.SetTrackColor(ch, parent_color) end
      end
      r.Undo_EndBlock("TK Mixer: Apply folder color to children", -1)
     end
     if r.ImGui_MenuItem(ctx, "Apply Gradient to Children") then
      local parent_idx = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
      local end_idx = GetTrackBlockEnd(parent_idx)
      local count = end_idx - parent_idx
      if count > 0 then
       local pr, pg, pb = r.ColorFromNative(parent_color)
       r.Undo_BeginBlock()
       for i = 1, count do
        local t = (i / count) * 0.6
        local nr = math.floor(pr + (255 - pr) * t)
        local ng = math.floor(pg + (255 - pg) * t)
        local nb = math.floor(pb + (255 - pb) * t)
        local ch = r.GetTrack(0, parent_idx + i)
        if ch then r.SetTrackColor(ch, r.ColorToNative(nr, ng, nb) | 0x1000000) end
       end
       r.Undo_EndBlock("TK Mixer: Apply gradient color to children", -1)
      end
     end
     if not has_color then r.ImGui_EndDisabled(ctx) end
     if r.ImGui_MenuItem(ctx, "Clear Children Colors") then
      local parent_idx = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
      local end_idx = GetTrackBlockEnd(parent_idx)
      r.Undo_BeginBlock()
      for i = parent_idx + 1, end_idx do
       local ch = r.GetTrack(0, i)
       if ch then r.SetTrackColor(ch, 0) end
      end
      r.Undo_EndBlock("TK Mixer: Clear children colors", -1)
     end
    end
    r.ImGui_EndMenu(ctx)
   end
   
   r.ImGui_Separator(ctx)
   
   if r.ImGui_BeginMenu(ctx, "Divider") then
    local current_spacer = r.GetMediaTrackInfo_Value(track, "I_SPACER")
    local has_divider = current_spacer > 0
    
    if has_divider then
     if r.ImGui_MenuItem(ctx, "Remove Divider") then
      r.SetMediaTrackInfo_Value(track, "I_SPACER", 0)
      r.TrackList_AdjustWindows(false)
      r.UpdateTimeline()
     end
     r.ImGui_Separator(ctx)
    end
    
    if r.ImGui_MenuItem(ctx, "Add Before This Track") then
     r.SetMediaTrackInfo_Value(track, "I_SPACER", 1)
     r.TrackList_AdjustWindows(false)
     r.UpdateTimeline()
    end
    
    local track_num = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
    local next_track = r.GetTrack(0, track_num)
    if next_track then
     if r.ImGui_MenuItem(ctx, "Add After This Track") then
      r.SetMediaTrackInfo_Value(next_track, "I_SPACER", 1)
      r.TrackList_AdjustWindows(false)
      r.UpdateTimeline()
     end
    end
    r.ImGui_EndMenu(ctx)
   end
   
   local is_tcp_pinned = r.GetMediaTrackInfo_Value(track, "B_TCPPIN") == 1
   local is_mcp_pinned = r.GetMediaTrackInfo_Value(track, "B_MCPPIN") == 1
   local is_pinned = is_tcp_pinned or is_mcp_pinned
   if r.ImGui_MenuItem(ctx, is_pinned and "Unpin Track" or "Pin Track") then
    local new_val = is_pinned and 0 or 1
    r.SetMediaTrackInfo_Value(track, "B_TCPPIN", new_val)
    r.SetMediaTrackInfo_Value(track, "B_MCPPIN", new_val)
    mixer_state.scan_invalidate_counter = (mixer_state.scan_invalidate_counter or 0) + 1
    r.TrackList_AdjustWindows(false)
   end

   local track_guid_for_pin = r.GetTrackGUID(track)
   local is_right_pinned = IsRightPinned(track_guid_for_pin)
   if r.ImGui_MenuItem(ctx, is_right_pinned and "Unpin Right (Mixer)" or "Pin Right (Mixer)") then
    ToggleRightPin(track)
   end
   
     if r.ImGui_BeginMenu(ctx, "Track Icon") then
      local current_icon = GetMixerIconPath(track)
      local has_icon = current_icon ~= nil and current_icon ~= ""
    
    if r.ImGui_MenuItem(ctx, "Track Icons...") then
     mixer_state.icon_target_track = track
     IconBrowser.SetBrowseMode("track_icons")
     IconBrowser.show_window = true
    end
    
    if r.ImGui_MenuItem(ctx, "Toolbar Icons...") then
     mixer_state.icon_target_track = track
     IconBrowser.SetBrowseMode("icons")
     IconBrowser.show_window = true
    end
    
    if r.ImGui_MenuItem(ctx, "Custom Images...") then
     mixer_state.icon_target_track = track
     IconBrowser.SetBrowseMode("images")
     IconBrowser.show_window = true
    end
    
      if has_icon then
       r.ImGui_Separator(ctx)
       if r.ImGui_MenuItem(ctx, "Remove Icon") then
        if settings.simple_mixer_hide_tcp_icons then
         r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. TCP_ICON_EXT_KEY, "", true)
         r.GetSetMediaTrackInfo_String(track, "P_ICON", "", true)
        else
         r.GetSetMediaTrackInfo_String(track, "P_ICON", "", true)
        end
        ClearTrackIconCache(track)
       end
      end
      r.ImGui_EndMenu(ctx)
     end
  end
  
  r.ImGui_EndPopup(ctx)
 end
 if is_locked then r.ImGui_BeginDisabled(ctx) end

 if cue_extra_colors > 0 then
  r.ImGui_PopStyleColor(ctx, cue_extra_colors)
 end
 if slider_color_pushed then
  r.ImGui_PopStyleColor(ctx, 5)
 end

 r.ImGui_Dummy(ctx, 0, 2)

 if not is_master and folder_color ~= 0 and (is_folder or is_child) and (settings.simple_mixer_show_folder_group_lines or false) then
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local r_val, g_val, b_val = r.ColorFromNative(folder_color)
  local line_color = r.ImGui_ColorConvertDouble4ToU32(r_val/255, g_val/255, b_val/255, 1.0)
  local continue_line = folder_info.continue_line or false
  local line_end_x = cx + track_width
  if continue_line then
   local item_spacing = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
   line_end_x = line_end_x + item_spacing
  end
  r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy - 5, line_end_x, cy - 3, line_color)
 end

 if settings.simple_mixer_show_track_icons and not is_master and track_icon_position == "section" then
  local section_height = settings.simple_mixer_track_icon_section_height or 40
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local icon_x, icon_y = r.ImGui_GetCursorScreenPos(ctx)
  
  if settings.simple_mixer_track_icon_section_bg and MixerModern() then
   -- Modern: a dark panel with a soft tint of the track colour
   local m = MixerModernColors()
   local col = GetChannelTrackColor(track, 1.0, false, 0) or (is_track_selected and m.accent)
   r.ImGui_DrawList_AddRectFilled(draw_list, icon_x, icon_y, icon_x + track_width, icon_y + section_height, m.raised, 3)
   if col then
    r.ImGui_DrawList_AddRectFilled(draw_list, icon_x, icon_y, icon_x + track_width, icon_y + section_height, (col & 0xFFFFFF00) | (is_track_selected and 0x60 or 0x30) * (col & 0xFF) // 255, 3)
   end
  elseif settings.simple_mixer_track_icon_section_bg then
   local track_color = r.GetTrackColor(track)
   local btn_rounding = settings.simple_mixer_channel_rounding or 0
   local bg_color
   if track_color ~= 0 then
    bg_color = GetChannelTrackColor(track, 0.7, is_track_selected, 0.5)
   elseif is_track_selected then
    bg_color = MixerAccent(0x4A90D9CC)
   else
    bg_color = MixerTone(0x333333AA)
   end
   r.ImGui_DrawList_AddRectFilled(draw_list, icon_x, icon_y, icon_x + track_width, icon_y + section_height, bg_color, btn_rounding)
  end
  
  local opacity = settings.simple_mixer_track_icon_opacity or 1.0
  DrawTrackIcon(ctx, draw_list, track, icon_x, icon_y, track_width, section_height, opacity)
  r.ImGui_InvisibleButton(ctx, "##icon_section_btn", track_width, section_height)
  if not is_master and r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseClicked(ctx, r.ImGui_MouseButton_Right()) then
   r.ImGui_OpenPopup(ctx, "FaderContextMenu##" .. idx)
  end
 end

 if settings.simple_mixer_show_rms and rms_position == "bottom" then
  local is_muted = r.GetMediaTrackInfo_Value(track, "B_MUTE") == 1
  local rms_off_color = settings.simple_mixer_rms_button_off_color or 0x404040FF
  local rms_text_color = settings.simple_mixer_rms_text_color or 0xFFFFFFFF
  
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), rms_text_color)
  
  if is_master then
   MixerRmsPush(ctx, "mute", is_muted, is_muted and 0xFF6666FF or rms_off_color)
   if r.ImGui_Button(ctx, "M##rms_btm", track_width, 20) then
    r.SetMediaTrackInfo_Value(track, "B_MUTE", is_muted and 0 or 1)
   end
   MixerRmsPop(ctx)
  else
   local is_armed = r.GetMediaTrackInfo_Value(track, "I_RECARM") == 1
     local cue_mute = _is_cue_mode and CueBus.GetSendMute(track, _cue_track) or false
   local is_solo = r.GetMediaTrackInfo_Value(track, "I_SOLO") > 0
   local rms_btn_width = (track_width - 6) / 3

   MixerRmsPush(ctx, "rec", is_armed, is_armed and 0xFF0000FF or rms_off_color)
   if r.ImGui_Button(ctx, "R##rms_btm", rms_btn_width, 20) then
    r.SetMediaTrackInfo_Value(track, "I_RECARM", is_armed and 0 or 1)
   end
   MixerRmsPop(ctx)

   r.ImGui_SameLine(ctx, 0, 3)

    MixerRmsPush(ctx, "mute", ((_is_cue_mode and cue_mute) or (not _is_cue_mode and is_muted)), ((_is_cue_mode and cue_mute) or (not _is_cue_mode and is_muted)) and 0xFF6666FF or rms_off_color)
   if r.ImGui_Button(ctx, "M##rms_btm", rms_btn_width, 20) then
     if _is_cue_mode then
      CueBus.SetSendMute(track, _cue_track, not cue_mute)
     else
      r.SetMediaTrackInfo_Value(track, "B_MUTE", is_muted and 0 or 1)
     end
   end
   MixerRmsPop(ctx)

   r.ImGui_SameLine(ctx, 0, 3)

   MixerRmsPush(ctx, "solo", is_solo, is_solo and 0xFF8800FF or rms_off_color)
   if r.ImGui_Button(ctx, "S##rms_btm", rms_btn_width, 20) then
    if r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift()) then
     for i = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, i)
      if tr ~= track then
       r.SetMediaTrackInfo_Value(tr, "I_SOLO", 0)
      end
     end
     r.SetMediaTrackInfo_Value(track, "I_SOLO", 1)
    else
     r.SetMediaTrackInfo_Value(track, "I_SOLO", is_solo and 0 or 1)
    end
   end
   if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Solo\nShift+Click: exclusive solo")
   end
   MixerRmsPop(ctx)
  end
  
  r.ImGui_PopStyleColor(ctx, 1)
 end

 local display_name
 if is_master then
  display_name = "MASTER"
 else
  local has_custom_name = track_name ~= "" and not track_name:match("^Track %d+$")
  if has_custom_name then
   display_name = track_name
  else
   display_name = ""
  end
 end
 local font_size = settings.simple_mixer_font_size or 12
 local estimated_char_width = font_size * 0.65
 local max_chars = math.floor(track_width / estimated_char_width)
 if max_chars < 2 then max_chars = 2 end

 if #display_name > max_chars then
  display_name = display_name:sub(1, max_chars)
 end

 local name_bg_drawn = false
 if MixerModern() then
  -- Modern: the name in a dark bar with the track colour as a stripe below
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local col = is_master and (settings.simple_mixer_master_fader_color or 0x4A90D9FF) or GetChannelTrackColor(track, 1.0, false, 0)
  MixerModernBar(r.ImGui_GetWindowDrawList(ctx), cx, cy, track_width, r.ImGui_GetTextLineHeight(ctx) + 2, col, is_track_selected and not is_master, true)
  name_bg_drawn = true
 elseif settings.simple_mixer_track_name_bg_use_color and not is_master then
  local track_color = r.GetTrackColor(track)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local text_h = r.ImGui_GetTextLineHeight(ctx)
  local bg_color
  if track_color ~= 0 then
   bg_color = GetChannelTrackColor(track, 0.7, is_track_selected, 0.5)
  elseif is_track_selected then
   bg_color = MixerAccent(0x4A90D9CC)
  else
   bg_color = MixerTone(0x333333AA)
  end
  r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + track_width, cy + text_h + 2, bg_color, 2)
  name_bg_drawn = true
 elseif is_track_selected and not is_master then
  local bg_color = MixerAccent(0x4A90D9CC)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
  local text_h = r.ImGui_GetTextLineHeight(ctx)
  r.ImGui_DrawList_AddRectFilled(draw_list, cx, cy, cx + track_width, cy + text_h + 2, bg_color, 2)
  name_bg_drawn = true
 end

 r.ImGui_PushItemWidth(ctx, track_width)
 local name_color_pushed = false
 if MixerModern() then
  local m = MixerModernColors()
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), (is_track_selected or is_master) and m.ink or m.text)
  name_color_pushed = true
 elseif settings.simple_mixer_track_name_use_color and not is_master then
  local track_color = r.GetTrackColor(track)
  if track_color ~= 0 then
   local text_color = GetChannelTrackColor(track, 1.0, is_track_selected, 0.5)
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), text_color)
   name_color_pushed = true
  end
 end
 if not name_color_pushed then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), GetChannelTextColor(track))
  name_color_pushed = true
 end
 
 local track_guid = not is_master and r.GetTrackGUID(track) or nil
 local is_editing = (track_guid and mixer_state.editing_track_guid == track_guid)
 
 if is_editing then
  r.ImGui_SetNextItemWidth(ctx, track_width)
  local rv, new_name = r.ImGui_InputText(ctx, "##editname", mixer_state.editing_track_name, r.ImGui_InputTextFlags_EnterReturnsTrue() | r.ImGui_InputTextFlags_AutoSelectAll())
  if rv then
   r.GetSetMediaTrackInfo_String(track, "P_NAME", new_name, true)
   mixer_state.editing_track_guid = nil
   mixer_state.editing_track_name = ""
  elseif r.ImGui_IsItemDeactivated(ctx) then
   mixer_state.editing_track_guid = nil
   mixer_state.editing_track_name = ""
  end
  if not r.ImGui_IsItemActive(ctx) and r.ImGui_IsMouseClicked(ctx, r.ImGui_MouseButton_Left()) and not r.ImGui_IsItemHovered(ctx) then
   mixer_state.editing_track_guid = nil
   mixer_state.editing_track_name = ""
  end
 else
  local text_h = r.ImGui_GetTextLineHeight(ctx)
  local cursor_x, cursor_y = r.ImGui_GetCursorScreenPos(ctx)
  
  if is_folder and not is_master then
   local folder_guid = r.GetTrackGUID(track)
   local is_collapsed = mixer_state.collapsed_folders[folder_guid] or false
   local collapse_indicator = is_collapsed and "+" or "-"
   local indicator_width = r.ImGui_CalcTextSize(ctx, "+ ")
   
   r.ImGui_Text(ctx, collapse_indicator)
   r.ImGui_SameLine(ctx, 0, 2)
   r.ImGui_SetCursorScreenPos(ctx, cursor_x, cursor_y)
   if r.ImGui_InvisibleButton(ctx, "##collapse_btn", indicator_width, text_h) then
    mixer_state.collapsed_folders[folder_guid] = not is_collapsed
   end
   if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, is_collapsed and "Expand folder" or "Collapse folder")
   end
   
   r.ImGui_SameLine(ctx, 0, 0)
   local name_start_x = cursor_x + indicator_width
   local name_area_w = track_width - indicator_width
   local name_text_w = r.ImGui_CalcTextSize(ctx, display_name)
   local draw_x = name_start_x
   if settings.simple_mixer_track_name_centered and display_name ~= "" and name_text_w < name_area_w then
    draw_x = name_start_x + (name_area_w - name_text_w) / 2
   end
   r.ImGui_SetCursorScreenPos(ctx, draw_x, cursor_y)
   r.ImGui_Text(ctx, display_name)
   r.ImGui_SetCursorScreenPos(ctx, name_start_x, cursor_y)
   r.ImGui_InvisibleButton(ctx, "##name_area", name_area_w, text_h)
  else
   if is_master then
    local is_mono = r.GetToggleCommandState(40917) == 1
    local icon_size = 12
    local icon_spacing = 5
    local total_text_w = r.ImGui_CalcTextSize(ctx, display_name)
    local total_w = total_text_w + icon_spacing + icon_size
    local start_x = cursor_x + (track_width - total_w) / 2
    r.ImGui_SetCursorScreenPos(ctx, start_x, cursor_y)
    r.ImGui_Text(ctx, display_name)
    local draw_list = r.ImGui_GetWindowDrawList(ctx)
    local icon_x = start_x + total_text_w + icon_spacing
    local icon_y = cursor_y + (text_h - icon_size) / 2
    if is_mono then
     r.ImGui_DrawList_AddCircleFilled(draw_list, icon_x + icon_size/2, icon_y + icon_size/2, icon_size/2, MixerModern() and MixerModernColors().warn or 0xFFCC00FF)
    else
     local st_col = MixerModern() and MixerModernColors().soft or 0x00AAFFFF
     r.ImGui_DrawList_AddCircleFilled(draw_list, icon_x + 3, icon_y + icon_size/2, 3, st_col)
     r.ImGui_DrawList_AddCircleFilled(draw_list, icon_x + icon_size - 3, icon_y + icon_size/2, 3, st_col)
    end
    r.ImGui_SetCursorScreenPos(ctx, cursor_x, cursor_y)
    if r.ImGui_InvisibleButton(ctx, "##master_mono_btn", track_width, text_h) then
     r.Main_OnCommand(40917, 0)
    end
   else
    if settings.simple_mixer_track_name_centered and display_name ~= "" then
     local name_w = r.ImGui_CalcTextSize(ctx, display_name)
     local centered_x = cursor_x + (track_width - name_w) / 2
     r.ImGui_SetCursorScreenPos(ctx, centered_x, cursor_y)
    end
    r.ImGui_Text(ctx, display_name)
    r.ImGui_SetCursorScreenPos(ctx, cursor_x, cursor_y)
    r.ImGui_InvisibleButton(ctx, "##name_area", track_width, text_h)
   end
  end
  if r.ImGui_IsItemHovered(ctx) then
   if is_master then
    local is_mono = r.GetMediaTrackInfo_Value(track, "B_MONO") == 1
    r.ImGui_SetTooltip(ctx, is_mono and "Master: mono\nClick: switch to stereo" or "Master: stereo\nClick: switch to mono")
   else
    r.ImGui_SetTooltip(ctx, track_name .. "\nClick: select\nDouble-click: rename")
   end
   if not is_master then
    if r.ImGui_IsMouseDoubleClicked(ctx, r.ImGui_MouseButton_Left()) then
     mixer_state.editing_track_guid = track_guid
     mixer_state.editing_track_name = track_name
    elseif r.ImGui_IsMouseClicked(ctx, r.ImGui_MouseButton_Left()) then
     local ctrl = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Ctrl())
     local shift = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
     if ctrl then
      r.SetTrackSelected(track, not r.IsTrackSelected(track))
     elseif shift then
      local last_touched = r.GetLastTouchedTrack()
      if last_touched and last_touched ~= track then
       local start_idx = r.CSurf_TrackToID(last_touched, false)
       local end_idx = r.CSurf_TrackToID(track, false)
       if start_idx > end_idx then start_idx, end_idx = end_idx, start_idx end
       for i = start_idx, end_idx do
        local range_track = r.CSurf_TrackFromID(i, false)
        if range_track then r.SetTrackSelected(range_track, true) end
       end
      else
       r.SetTrackSelected(track, true)
      end
     else
      r.SetOnlyTrackSelected(track)
     end
    mixer_state.last_mixer_selection_signature = mixer_state.GetSelectedTrackSignature()
    end
    if r.ImGui_IsMouseClicked(ctx, r.ImGui_MouseButton_Right()) then
     r.ImGui_OpenPopup(ctx, "FaderContextMenu##" .. idx)
    end
   end
  end
 end
 
 if name_color_pushed then
  r.ImGui_PopStyleColor(ctx, 1)
 end
 r.ImGui_PopItemWidth(ctx)

 if is_locked then r.ImGui_EndDisabled(ctx) end

 r.ImGui_PopID(ctx)
 r.ImGui_EndGroup(ctx)
 r.ImGui_PopStyleVar(ctx)
 mixer_state.strip_fill = nil
 if settings.simple_mixer_strip_track_color and not is_master then
  mixer_state.strip_heights = mixer_state.strip_heights or {}
  mixer_state.strip_heights[idx] = select(2, r.ImGui_GetItemRectSize(ctx))
 end
 if settings.simple_mixer_show_cables and mixer_state.strip_rects then
  local rmin_x, rmin_y = r.ImGui_GetItemRectMin(ctx)
  local rmax_x, rmax_y = r.ImGui_GetItemRectMax(ctx)
  local key = is_master and "__master__" or r.GetTrackGUID(track)
  if key then
   mixer_state.strip_rects[key] = { x1 = rmin_x, y1 = rmin_y, x2 = rmax_x, y2 = rmax_y, track = track, is_master = is_master }
  end
 end
 return should_remove or false, should_delete or false, should_delete_selected or false
end

function MarkTransportPresetChanged() SaveMixerSettings() end
function ApplyTcpIconVisibility()
 local hide = settings.simple_mixer_hide_tcp_icons
 for i = 0, r.CountTracks(0) - 1 do
  local tr = r.GetTrack(0, i)
  if tr then
   local _, ext_icon = r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. TCP_ICON_EXT_KEY, "", false)
   local _, p_icon = r.GetSetMediaTrackInfo_String(tr, "P_ICON", "", false)
   if hide then
    if p_icon ~= "" then
     r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. TCP_ICON_EXT_KEY, p_icon, true)
     r.GetSetMediaTrackInfo_String(tr, "P_ICON", "", true)
     ClearTrackIconCache(tr)
    end
   else
    if ext_icon ~= "" then
     r.GetSetMediaTrackInfo_String(tr, "P_ICON", ext_icon, true)
     r.GetSetMediaTrackInfo_String(tr, "P_EXT:" .. TCP_ICON_EXT_KEY, "", true)
     ClearTrackIconCache(tr)
    end
   end
  end
 end
 r.TrackList_AdjustWindows(false)
end
function ResetVUData() simple_mixer_vu_data = {} mixer_state.vu_data = simple_mixer_vu_data end
function CleanupVUJSFX()
 for i = 0, r.CountTracks(0) - 1 do
  local tr = r.GetTrack(0, i)
  if tr then
   for fx = r.TrackFX_GetCount(tr) - 1, 0, -1 do
    local _, fname = r.TrackFX_GetFXName(tr, fx, "")
    if fname:match("TK_VU_Meter") or fname:match("TK VU Meter") then r.TrackFX_Delete(tr, fx) end
   end
  end
 end
 vu_jsfx_cache = {}
 vu_track_slots = {}
 vu_track_slot_counter = 0
end
local cached_system_fonts = nil

function LoadCachedFonts()
 local cached = r.GetExtState("TK_Mixer", "cached_system_fonts")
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

function SaveCachedFonts(fonts_list)
 local str = table.concat(fonts_list, "|")
 r.SetExtState("TK_Mixer", "cached_system_fonts", str, true)
end

function ScanSystemFonts()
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
    if font_name then add_font(font_name) end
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
  return fonts_list
 end
 return nil
end

function HasCachedSystemFonts()
 if cached_system_fonts then return true end
 return LoadCachedFonts()
end

function GetFontList(use_system_fonts)
 local builtin = {"Arial","Verdana","Tahoma","Calibri","Consolas","Helvetica","Times New Roman","Courier New"}
 if not use_system_fonts then return builtin end
 if cached_system_fonts then return cached_system_fonts end
 if LoadCachedFonts() then return cached_system_fonts end
 return builtin
end
function GetMixerFontFlags(style)
 style = style or 1
 local flags = 0
 if style == 2 or style == 4 then flags = flags | r.ImGui_FontFlags_Bold() end
 if style == 3 or style == 4 then flags = flags | r.ImGui_FontFlags_Italic() end
 return flags
end

function RebuildSectionFonts()
 font_simple_mixer_dirty = true
 font_loaded = false
 InvalidateTextSizeCache()
end

function EnsureSimpleMixerFont()
 if not font_simple_mixer_dirty then return end
 local font_name = settings.simple_mixer_font_name or fonts[settings.simple_mixer_font or 1] or "Arial"
 local style = settings.simple_mixer_font_style or 1
 local new_font = r.ImGui_CreateFont(font_name, GetMixerFontFlags(style))
 if font_simple_mixer then
  pcall(r.ImGui_Detach, ctx, font_simple_mixer)
 end
 r.ImGui_Attach(ctx, new_font)
 font_simple_mixer = new_font
 font_simple_mixer_dirty = false
end
local font_styles = { {name="Regular"}, {name="Bold"}, {name="Italic"}, {name="Bold Italic"} }
local fonts = {"Arial","Verdana","Tahoma","Calibri","Consolas"}

-- Look of the sidebar content: colours from the Settings window palette
-- (always a dark one, see MixerSidebarColors), compact frames
function PushSettingsTheme(c)
 local p = MixerSidebarColors()
 local mix = MixerSettingsUI.mix
 local vars = {
  { r.ImGui_StyleVar_FrameRounding(), 4 }, { r.ImGui_StyleVar_PopupRounding(), 4 },
  { r.ImGui_StyleVar_GrabRounding(), 4 }, { r.ImGui_StyleVar_GrabMinSize(), 10 },
  { r.ImGui_StyleVar_FrameBorderSize(), 0 }, { r.ImGui_StyleVar_WindowBorderSize(), 1 },
 }
 for _, v in ipairs(vars) do r.ImGui_PushStyleVar(c, v[1], v[2]) end
 r.ImGui_PushStyleVar(c, r.ImGui_StyleVar_FramePadding(), 4, 2)
 local cols = {
  { r.ImGui_Col_FrameBg(), p.glass }, { r.ImGui_Col_FrameBgHovered(), mix(p.glass, p.ink, 0.08) },
  { r.ImGui_Col_FrameBgActive(), mix(p.glass, p.ink, 0.14) },
  { r.ImGui_Col_SliderGrab(), p.accent }, { r.ImGui_Col_SliderGrabActive(), mix(p.accent, p.ink, 0.25) },
  { r.ImGui_Col_CheckMark(), p.accent },
  { r.ImGui_Col_Button(), p.raised }, { r.ImGui_Col_ButtonHovered(), mix(p.raised, p.ink, 0.15) },
  { r.ImGui_Col_ButtonActive(), mix(p.raised, p.accent, 0.4) },
  { r.ImGui_Col_Header(), p.raised }, { r.ImGui_Col_HeaderHovered(), mix(p.raised, p.ink, 0.1) },
  { r.ImGui_Col_HeaderActive(), mix(p.raised, p.accent, 0.3) },
  { r.ImGui_Col_Border(), p.raised }, { r.ImGui_Col_Separator(), p.raised },
  { r.ImGui_Col_Text(), p.text }, { r.ImGui_Col_TextDisabled(), p.soft },
  { r.ImGui_Col_PopupBg(), p.base }, { r.ImGui_Col_TextSelectedBg(), mix(p.panel, p.accent, 0.45) },
 }
 for _, col in ipairs(cols) do r.ImGui_PushStyleColor(c, col[1], SidebarCol(col[2])) end
 mixer_state.sidebar_theme_counts = { #cols, #vars + 1 }
end

function PopSettingsTheme(c)
 local n = mixer_state.sidebar_theme_counts or { 0, 0 }
 if n[1] > 0 then r.ImGui_PopStyleColor(c, n[1]) end
 if n[2] > 0 then r.ImGui_PopStyleVar(c, n[2]) end
 mixer_state.sidebar_theme_counts = nil
end

-- ---------------------------------------------------------------------------
-- Settings window. Look and frame come from mixer_settings_ui.lua (the same
-- layout as TK Trackname and TK Transport): page list on the left, cards
-- with rows on the right, search, changed dots and "Reset page", and a
-- footer that shows where this project's settings are stored.
-- Every control reads and writes the same settings keys, with the same side
-- effects, as the tabbed window of 1.4.x did.
-- ---------------------------------------------------------------------------

MixerSettingsUI = dofile(script_path .. "mixer_settings_ui.lua")

MIXER_SETTINGS_PAGES = {
 { head = "MIXER", items = {
  { id = 1,  label = "Layout",          keywords = "channel width master pinned scroll padding inline separate" },
  { id = 10, label = "Track icons",     keywords = "icon tcp opacity" },
  { id = 11, label = "Window & font",   keywords = "background border font text color size style system" },
  { id = 12, label = "Instrument Rack", keywords = "rack instrument" },
 } },
 { head = "CHANNELS", items = {
  { id = 3,  label = "Channels",        keywords = "track color name selection buttons rms pan width volume rounding" },
  { id = 13, label = "Faders",          keywords = "fader style knob background gradient glow inset cyberpunk" },
  { id = 2,  label = "Meters",          keywords = "meter peak ticks decay hold calibration tap gain staging" },
 } },
 { head = "CHANNEL STRIP", items = {
  { id = 4,  label = "Strip",           keywords = "processing order routing knob style cleanup vu trim scroll modules" },
  { id = 14, label = "Compressor",      keywords = "comp ssl 1175 gr" },
  { id = 15, label = "Limiter",         keywords = "lim gr" },
  { id = 16, label = "EQ",              keywords = "eq equalizer reaeq band curve" },
 } },
 { head = "ROUTING", items = {
  { id = 5,  label = "FX slots",        keywords = "fx plugin slot browser bypass offline" },
  { id = 6,  label = "Sends & cables",  keywords = "send receive cables" },
  { id = 9,  label = "Cue bus",         keywords = "cue headphone monitor" },
 } },
 { head = "ORGANIZE", items = {
  { id = 7,  label = "Dividers",        keywords = "divider spacer outline separator" },
  { id = 8,  label = "Folders",         keywords = "folder group" },
 } },
}

-- Names the mixer uses to open the window on a page (mixer_state.select_settings_tab)
MIXER_SETTINGS_JUMP = {
 mixer = 1, general = 1, layout = 1, master = 1,
 icons = 10, window = 11, font = 11, rack = 12,
 channels = 3, faders = 13, meters = 2,
 strip = 4, compressor = 14, limiter = 15, eq = 16,
 fxslots = 5, ["fx slots"] = 5, sends = 6, cables = 6, cue = 9, ["cue bus"] = 9,
 dividers = 7, folders = 8,
}

-- ---------------------------------------------------------------- row helpers

-- Value of a setting, or the default the controls show while it is unset
function MixSettingValue(key, default)
 local v = settings[key]
 if v == nil then return default end
 return v
end

local function mix_tip(tip)
 if tip and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, tip) end
end

-- Switch row. default is what an unset setting shows (as the old
-- `~= false` / `or false` did). Returns true when clicked.
function MixToggleRow(label, key, default, tip)
 MixerSettingsUI.row(ctx, label, tip, { { key, default } })
 local rv, v = r.ImGui_Checkbox(ctx, "##" .. key, MixSettingValue(key, default) == true)
 settings[key] = v
 mix_tip(tip)
 return rv
end

-- Checkbox with its caption after it, for several switches on one row
function MixInlineToggle(caption, key, default, first, tip)
 if not first then r.ImGui_SameLine(ctx, 0, 14) end
 local rv, v = r.ImGui_Checkbox(ctx, caption .. "##" .. key, MixSettingValue(key, default) == true)
 settings[key] = v
 mix_tip(tip)
 return rv
end

-- Slider row; is_int picks SliderInt. Returns true when the value moved.
function MixSliderRow(label, key, default, lo, hi, fmt, is_int, tip)
 MixerSettingsUI.row(ctx, label, tip, { { key, default } })
 local rv, v
 if is_int then
  rv, v = r.ImGui_SliderInt(ctx, "##" .. key, MixSettingValue(key, default), lo, hi, fmt)
 else
  rv, v = r.ImGui_SliderDouble(ctx, "##" .. key, MixSettingValue(key, default), lo, hi, fmt)
 end
 settings[key] = v
 mix_tip(tip)
 return rv
end

-- Color swatch row (RGBA)
function MixColorRow(label, key, default, tip, extra_flags)
 MixerSettingsUI.row(ctx, label, tip, { { key, default } })
 local rv, v = r.ImGui_ColorEdit4(ctx, "##" .. key, MixSettingValue(key, default), r.ImGui_ColorEditFlags_NoInputs() | (extra_flags or 0))
 settings[key] = v
 mix_tip(tip)
 return rv
end

-- Color swatch with its caption after it, for several colors on one row
function MixInlineColor(caption, key, default, first, tip, extra_flags)
 if not first then r.ImGui_SameLine(ctx, 0, 14) end
 local rv, v = r.ImGui_ColorEdit4(ctx, caption .. "##" .. key, MixSettingValue(key, default), r.ImGui_ColorEditFlags_NoInputs() | (extra_flags or 0))
 settings[key] = v
 mix_tip(tip)
 return rv
end

-- Combo over a list of names; values[i] is stored for names[i]
function MixCombo(id, key, default, names, values)
 local cur = MixSettingValue(key, default)
 local preview = names[1]
 for i, name in ipairs(names) do
  if values[i] == cur then preview = name end
 end
 local picked = false
 if r.ImGui_BeginCombo(ctx, "##" .. id, preview) then
  for i, name in ipairs(names) do
   local is_selected = values[i] == cur
   if r.ImGui_Selectable(ctx, name, is_selected) then
    settings[key] = values[i]
    picked = true
   end
   if is_selected then r.ImGui_SetItemDefaultFocus(ctx) end
  end
  r.ImGui_EndCombo(ctx)
 end
 return picked
end

local function index_values(n)
 local t = {}
 for i = 1, n do t[i] = i - 1 end
 return t
end

-- Show switch of a channel strip module: no reset dot, because switching a
-- module can remove its FX from the tracks (Auto-remove unused FX)
local function module_show_row(label, key, tip, on_enable)
 MixerSettingsUI.row(ctx, label, tip)
 local rv
 rv, settings[key] = r.ImGui_Checkbox(ctx, "##" .. key, settings[key] or false)
 mix_tip(tip)
 if rv then
  if settings[key] and on_enable then on_enable() end
  MarkTransportPresetChanged()
  if settings.simple_mixer_auto_remove_unused_fx then CleanupUnusedChannelFX() end
 end
end

local KNOB_TIP_INDICATOR = "Color of the value indicator (not for Vintage)"
local KNOB_TIP_TRACK = "Knob background color (Classic/Minimal only)"

-- ---------------------------------------------------------------- pages

-- Body of the selected Settings page. Drawn inside the page area.
function DrawMixerSettingsPage(page)
 local S = MixerSettingsUI
 local rv

 if page == 1 then
  -- ═════════════════════════════════════════════════════════════════════
  -- LAYOUT - channel widths, master channel, scrolling
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Layout", "size and order of the channels")

  if S.begin_card(ctx, "Channels", "lay_channels") then
   MixSliderRow("Channel width", "simple_mixer_channel_width", 70, 60, 160, "%d px", true)
   S.row(ctx, "Master width", "Width of the master channel, independent from the other channels", "simple_mixer_master_channel_width")
   rv, settings.simple_mixer_master_channel_width = r.ImGui_SliderInt(ctx, "##MasterChannelW", settings.simple_mixer_master_channel_width or settings.simple_mixer_channel_width or 70, 60, 220, "%d px")
   if MixSliderRow("Left padding", "simple_mixer_left_padding", 0, 0, 40, "%d px", true, "Space between the left edge of the mixer and the first channel") then
    MarkTransportPresetChanged()
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Master", "lay_master") then
   if MixToggleRow("Show master", "simple_mixer_show_master", false) then SaveMixerSettings() end
   if settings.simple_mixer_show_master then
    local master_display_mode = settings.simple_mixer_master_display_mode or "inline"
    if master_display_mode ~= "inline" and master_display_mode ~= "separate" then
     master_display_mode = "inline"
     settings.simple_mixer_master_display_mode = "inline"
     SaveMixerSettings()
    end
    S.row(ctx, "Display", nil, { { "simple_mixer_master_display_mode", "inline" } })
    local picked = S.segmented(ctx, "master_mode", { "Inline", "Separate window" }, master_display_mode == "separate" and 2 or 1)
    if picked then
     settings.simple_mixer_master_display_mode = picked == 2 and "separate" or "inline"
     SaveMixerSettings()
    end
    if (settings.simple_mixer_master_display_mode or "inline") == "inline" then
     S.row(ctx, "Position", nil, { { "simple_mixer_master_position", "left" } })
     local pos = settings.simple_mixer_master_position
     local pos_picked = S.segmented(ctx, "master_pos", { "Left", "Right" }, pos == "left" and 1 or (pos == "right" and 2 or nil))
     if pos_picked then
      settings.simple_mixer_master_position = pos_picked == 1 and "left" or "right"
      SaveMixerSettings()
     end
    else
     if MixToggleRow("Master window open", "simple_mixer_master_window_open", false, "Show the master in a separate dockable window.") then
      SaveMixerSettings()
     end
    end
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Behaviour", "lay_behaviour") then
   if MixToggleRow("Scroll to selected track", "simple_mixer_scroll_selected_track_into_view", false, "Automatically centers the track area on the selected track.") then
    SaveMixerSettings()
   end
   MixToggleRow("Pinned tracks first", "simple_mixer_show_pinned_first", false, "Tracks pinned in REAPER (B_TCPPIN) will be shown at the beginning of the mixer, similar to the master track.")
   S.end_card(ctx)
  end

 elseif page == 10 then
  -- ═════════════════════════════════════════════════════════════════════
  -- TRACK ICONS
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Track icons", "set icons via the channel right-click menu")

  if S.begin_card(ctx, "Track icons", "ico_main") then
   MixToggleRow("Show track icons", "simple_mixer_show_track_icons", true, "Display track icons as background in the volume slider. Set icons via right-click menu.")
   if MixToggleRow("Hide TCP icons", "simple_mixer_hide_tcp_icons", false, "Hide REAPER TCP icons but keep them visible in the TK mixer.") then
    ApplyTcpIconVisibility()
   end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_track_icons and S.begin_card(ctx, "Look", "ico_look") then
   local w = S.row(ctx, "Display", "Overlay = on the fader, Section = separate area below fader", { { "simple_mixer_track_icon_position", "overlay" } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 140))
   MixCombo("IconDisplay", "simple_mixer_track_icon_position", "overlay", { "Overlay", "Section" }, { "overlay", "section" })
   mix_tip("Overlay = on the fader, Section = separate area below fader")
   if settings.simple_mixer_track_icon_position == "section" then
    MixSliderRow("Section height", "simple_mixer_track_icon_section_height", 40, 24, 80, "%d px", true)
    MixToggleRow("Section background", "simple_mixer_track_icon_section_bg", true, "Show track color as background for the icon section")
   end
   MixSliderRow("Opacity", "simple_mixer_track_icon_opacity", 0.3, 0.1, 1.0, "%.1f")
   MixSliderRow("Size", "simple_mixer_track_icon_size", 1.0, 0.3, 2.0, "%.1f")
   MixSliderRow("Vertical position", "simple_mixer_track_icon_vertical_pos", 0.5, 0.0, 1.0, "%.1f", false, "0 = Top, 0.5 = Center, 1 = Bottom")
   S.end_card(ctx)
  end

 elseif page == 11 then
  -- ═════════════════════════════════════════════════════════════════════
  -- WINDOW & FONT
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Window & font", "look of the mixer window")

  if S.begin_card(ctx, "Colour scheme", "win_scheme") then
   local style_tip = "Classic: the strips as they always were, with all the\nfader, background and meter styles of the other pages.\nModern: a flat fader with a thin groove and a slim cap,\nthin segmented meters and a quiet scale, in the colours\nof the Settings look.\nTheme: the Modern strip in the colours of the REAPER theme\nthat is loaded. It follows when you load another theme."
   local sw = S.row(ctx, "Strip style", style_tip, { { "simple_mixer_strip_style", "classic" } })
   r.ImGui_SetNextItemWidth(ctx, math.min(sw, 160))
   if MixCombo("StripStyle", "simple_mixer_strip_style", "classic", { "Classic", "Modern", "Theme" }, { "classic", "modern", "theme" }) then
    need_save = true
   end
   mix_tip(style_tip)
   if MixerThemeStyle() then
    S.hint(ctx, "The mixer and its sidebar take their colours from the loaded REAPER theme. Colour settings it replaces are hidden; they are kept, and come back with Classic or Modern.")
    MixToggleRow("Theme's fader and meter", "simple_mixer_theme_images", true,
     "Fader knob, fader line and meter colours from the images\nof the loaded theme. What a theme does not have is drawn\nas in Modern, in the colours of the theme.\nOff: only the colours of the theme.")
    MixToggleRow("Theme's buttons", "simple_mixer_theme_buttons", true,
     "R, M and S and the row with phase, monitor, routing,\nenvelopes and FX from the images of the loaded theme.\nWhat a theme does not have, or has in a form that does\nnot fit here, is drawn as in Modern.\nOff: the buttons of Modern, in the colours of the theme.")
   else
   MixToggleRow("Use the Settings look", "simple_mixer_follow_palette", false,
    "The channel strips take their greys from the look of this window\n(its menu, top right) or from the loaded TK Theme,\nand the accent colour for selection, master and folders.\nMeter, mute/solo and track colours stay as they are.\nYour own colours below are kept: they come back when this is off.")
   if settings.simple_mixer_follow_palette then
    S.hint(ctx, "On: the colours on the other pages are kept, but the mixer shows the look of this window. Turn this off to see them again.")
   end
   end
   S.end_card(ctx)
  end

  if not MixerThemeStyle() and S.begin_card(ctx, "Window colors", "win_colors") then
   S.row(ctx, "Colors", nil, { { "simple_mixer_window_bg_color", 0x1E1E1EFF }, { "simple_mixer_border_color", 0x444444FF } })
   MixInlineColor("Background", "simple_mixer_window_bg_color", 0x1E1E1EFF, true)
   MixInlineColor("Border", "simple_mixer_border_color", 0x444444FF)
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Mixer font", "win_font") then
   local w = S.row(ctx, "Font", nil, { { "simple_mixer_font_name", "Arial" } })
   local font_list = GetFontList(settings.use_system_fonts)
   local current_font = settings.simple_mixer_font_name or fonts[settings.simple_mixer_font or 1] or fonts[1]
   local current_idx = 0
   for i, f in ipairs(font_list) do
    if f == current_font then current_idx = i - 1; break end
   end
   r.ImGui_SetNextItemWidth(ctx, math.max(80, w - 90))
   local rv_font, new_idx = r.ImGui_Combo(ctx, "##MixerFont", current_idx, table.concat(font_list, '\0') .. '\0')
   if rv_font then
    settings.simple_mixer_font_name = font_list[new_idx + 1]
    settings.simple_mixer_font = nil
    RebuildSectionFonts()
   end
   r.ImGui_SameLine(ctx, 0, 10)
   local rv_sys, new_sys = r.ImGui_Checkbox(ctx, "System##MixerSys", settings.use_system_fonts or false)
   if rv_sys then
    settings.use_system_fonts = new_sys
    if new_sys and not HasCachedSystemFonts() then
     ScanSystemFonts()
    end
    RebuildSectionFonts()
    SaveMixerSettings()
   end
   if r.ImGui_IsItemHovered(ctx) then
    local status = ""
    if HasCachedSystemFonts() then
     status = string.format("\n(%d system fonts loaded)", #(cached_system_fonts or {}))
    end
    r.ImGui_SetTooltip(ctx, "Use System Fonts" .. status)
   end

   if MixSliderRow("Size", "simple_mixer_font_size", 12, 9, 13, "%d", true) then RebuildSectionFonts() end

   w = S.row(ctx, "Style", nil, { { "simple_mixer_font_style", 1 } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 160))
   local current_style = settings.simple_mixer_font_style or 1
   local current_style_name = font_styles[current_style] and font_styles[current_style].name or "Regular"
   if r.ImGui_BeginCombo(ctx, "##MixerFontStyle", current_style_name) then
    for i, style in ipairs(font_styles) do
     if r.ImGui_Selectable(ctx, style.name, i == current_style) then
      settings.simple_mixer_font_style = i
      RebuildSectionFonts()
     end
    end
    r.ImGui_EndCombo(ctx)
   end

   S.row(ctx, "Text color", nil, { { "simple_mixer_channel_text_color", 0xFFFFFFFF }, { "simple_mixer_channel_text_auto", false } })
   rv, settings.simple_mixer_channel_text_color = r.ImGui_ColorEdit4(ctx, "##MixerText", settings.simple_mixer_channel_text_color or 0xFFFFFFFF, r.ImGui_ColorEditFlags_NoInputs())
   MixInlineToggle("Auto", "simple_mixer_channel_text_auto", false, false, "Automatically pick black or white text based on the track color brightness")
   S.end_card(ctx)
  end

 elseif page == 12 then
  -- ═════════════════════════════════════════════════════════════════════
  -- INSTRUMENT RACK
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Instrument Rack", "panel on the right side of the mixer")

  if S.begin_card(ctx, "Instrument Rack", "rack_main") then
   MixToggleRow("Show rack", "simple_mixer_show_rack", false, "Show the Instrument Rack panel on the right side of the mixer.")
   MixSliderRow("Rack width", "simple_mixer_rack_width", 220, 140, 480, "%d px", true)
   local w = S.row(ctx, "Rack settings")
   local _shim = mixer_state.ir_shim
   local _rack_ready = settings.simple_mixer_show_rack and _shim and _shim.module and _shim.module.request_settings
   if not _rack_ready then r.ImGui_BeginDisabled(ctx, true) end
   if r.ImGui_Button(ctx, "Open Instrument Rack settings...", w, 0) then
    if _rack_ready then _shim.module.request_settings() end
   end
   if not _rack_ready then r.ImGui_EndDisabled(ctx) end
   if r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled and r.ImGui_HoveredFlags_AllowWhenDisabled() or 0) then
    if settings.simple_mixer_show_rack then
     r.ImGui_SetTooltip(ctx, "Opens the Instrument Rack settings popup on the rack panel.")
    else
     r.ImGui_SetTooltip(ctx, "Enable \"Show rack\" first.")
    end
   end
   S.end_card(ctx)
  end

 elseif page == 3 then
  -- ═════════════════════════════════════════════════════════════════════
  -- CHANNELS - track colors, name, controls and their colors
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Channels", "colors and controls of each channel")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): name, selection and control colours come with this style, so those settings are hidden. They come back with Classic.")
  end

  if S.begin_card(ctx, "Track color", "ch_color") then
   if MixToggleRow("Color slider", "simple_mixer_use_track_color", true) then SaveMixerSettings() end
   if settings.simple_mixer_use_track_color ~= false then
    if MixSliderRow("Slider intensity", "simple_mixer_track_color_intensity", 1.0, 0.1, 1.0, "%.2f") then SaveMixerSettings() end
   end
   if MixSliderRow("Channel intensity", "simple_mixer_channel_color_intensity", 1.0, 0.1, 1.0, "%.2f") then SaveMixerSettings() end
   if MixerModern() then
    if MixToggleRow("Color whole strip", "simple_mixer_strip_track_color", false, "The background of the strip in the track color, from top to bottom") then SaveMixerSettings() end
    if settings.simple_mixer_strip_track_color then
     if MixSliderRow("Strip color strength", "simple_mixer_strip_track_color_strength", 0.35, 0.05, 1.0, "%.2f") then SaveMixerSettings() end
    end
    -- Modern draws the name bar itself; only centring still applies
    MixToggleRow("Track name centred", "simple_mixer_track_name_centered", false)
   else
   S.row(ctx, "Track name", nil, { { "simple_mixer_track_name_use_color", false }, { "simple_mixer_track_name_bg_use_color", false }, { "simple_mixer_track_name_centered", false } })
   MixInlineToggle("Color", "simple_mixer_track_name_use_color", false, true)
   MixInlineToggle("Color BG", "simple_mixer_track_name_bg_use_color", false)
   MixInlineToggle("Center", "simple_mixer_track_name_centered", false)
   end
   S.end_card(ctx)
  end

  if not MixerModern() and S.begin_card(ctx, "Selection", "ch_selection") then
   MixColorRow("Selection color", "simple_mixer_selection_color", 0x4A90D9FF, "Used for selected tracks that have no track color")
   MixSliderRow("Selection intensity", "simple_mixer_selection_intensity", 0.67, 0.1, 1.0, "%.2f")
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Controls", "ch_controls") then
   S.row(ctx, "Buttons", nil, { { "simple_mixer_show_rms", true }, { "simple_mixer_rms_position", "top" }, { "simple_mixer_show_track_buttons", true } })
   MixInlineToggle("R/M/S", "simple_mixer_show_rms", true, true)
   if settings.simple_mixer_show_rms then
    r.ImGui_SameLine(ctx, 0, 6)
    r.ImGui_SetNextItemWidth(ctx, 80)
    MixCombo("RMSPos", "simple_mixer_rms_position", "top", { "Top", "Bottom" }, { "top", "bottom" })
   end
   MixInlineToggle("Track buttons", "simple_mixer_show_track_buttons", true)
   S.row(ctx, "Sliders", nil, { { "simple_mixer_show_pan", true }, { "simple_mixer_show_width", false }, { "simple_mixer_show_volume", false } })
   MixInlineToggle("Pan", "simple_mixer_show_pan", true, true)
   MixInlineToggle("Width", "simple_mixer_show_width", false)
   MixInlineToggle("Volume", "simple_mixer_show_volume", false)
   if MixSliderRow("Button rounding", "simple_mixer_channel_rounding", 0, 0, 10, "%.0f px") then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

  if not MixerThemeStyle() and S.begin_card(ctx, "Colors", "ch_colors") then
   if not MixerModern() then
   S.row(ctx, "Controls", nil, { { "simple_mixer_control_bg_color", 0x333333FF }, { "simple_mixer_slider_handle_color", 0x888888FF }, { "simple_mixer_icon_color", 0xAAAAAAFF } })
   MixInlineColor("Background", "simple_mixer_control_bg_color", 0x333333FF, true)
   MixInlineColor("Handle", "simple_mixer_slider_handle_color", 0x888888FF)
   MixInlineColor("Icons", "simple_mixer_icon_color", 0xAAAAAAFF)
   S.row(ctx, "R/M/S buttons", nil, { { "simple_mixer_rms_button_off_color", 0x404040FF }, { "simple_mixer_rms_text_color", 0xFFFFFFFF } })
   MixInlineColor("Off", "simple_mixer_rms_button_off_color", 0x404040FF, true)
   MixInlineColor("Text", "simple_mixer_rms_text_color", 0xFFFFFFFF)
   end
   MixColorRow("Master fader", "simple_mixer_master_fader_color", 0x4A90D9FF)
   S.end_card(ctx)
  end

 elseif page == 13 then
  -- ═════════════════════════════════════════════════════════════════════
  -- FADERS - fader style and fader background
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Faders", "volume fader look")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): " .. (MixerThemeStyle() and settings.simple_mixer_theme_images ~= false and "the fader comes from the loaded theme" or "the fader is drawn flat") .. ", so only the knob size applies. Fader styles and backgrounds are hidden and come back with Classic.")
  end

  if S.begin_card(ctx, "Fader", "fdr_style") then
   if not MixerModern() then
   local fader_styles = {"Normal", "Classic", "Vintage", "LED", "Glass", "VU Needle", "Cyberpunk", "Modern", "Modern Silver"}
   local fader_tip = "Normal: standard wide fader\nClassic: thin line with knob and grooves\nVintage: 3D look with shadow\nLED: with colored indicator\nGlass: transparent glass look\nVU Needle: miniature VU meter\nCyberpunk: neon glow effect"
   local w = S.row(ctx, "Style", fader_tip, { { "simple_mixer_fader_style", 0 } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 160))
   if MixCombo("fader_style", "simple_mixer_fader_style", 0, fader_styles, index_values(#fader_styles)) then
    need_save = true
   end
   mix_tip(fader_tip)
   if (settings.simple_mixer_fader_style or 0) == 6 then
    S.row(ctx, "Neon color", "Cyberpunk neon color", { { "simple_mixer_fader_cyberpunk_color", 0x00FFFFFF } })
    local rv_col, new_col = r.ImGui_ColorEdit4(ctx, "##CyberpunkCol", settings.simple_mixer_fader_cyberpunk_color or 0x00FFFFFF, r.ImGui_ColorEditFlags_NoInputs())
    if rv_col then settings.simple_mixer_fader_cyberpunk_color = new_col end
    mix_tip("Cyberpunk neon color")
   end
   end
   if MixerModern() or (settings.simple_mixer_fader_style or 0) > 0 then
    S.row(ctx, "Knob scale", "Scales the size of the fader knob", { { "simple_mixer_fader_handle_scale", 1.0 } })
    local rv_scale, new_scale = r.ImGui_SliderDouble(ctx, "##fader_handle_scale", settings.simple_mixer_fader_handle_scale or 1.0, 0.5, 2.5, "%.2fx")
    if rv_scale then
     settings.simple_mixer_fader_handle_scale = new_scale
     need_save = true
    end
    mix_tip("Scales the size of the fader knob")
   end
   S.end_card(ctx)
  end

  if not MixerModern() and S.begin_card(ctx, "Background", "fdr_bg") then
   local fader_bg_styles = {"Solid", "Gradient V", "Gradient H", "Gradient Center", "VU Zones", "LED Segments", "Brushed Metal", "Carbon Fiber", "Noise/Grain", "Grid/Mesh", "dB Scale"}
   local w = S.row(ctx, "Style", nil, { { "simple_mixer_fader_bg_style", 0 } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 160))
   if MixCombo("FaderBGStyle", "simple_mixer_fader_bg_style", 0, fader_bg_styles, index_values(#fader_bg_styles)) then
    SaveMixerSettings()
   end
   local current_fader_bg_style = settings.simple_mixer_fader_bg_style or 0
   if current_fader_bg_style == 0 then
    if MixColorRow("Color", "simple_mixer_fader_bg_color", 0x404040FF) then SaveMixerSettings() end
   elseif current_fader_bg_style >= 1 and current_fader_bg_style <= 3 then
    S.row(ctx, "Gradient", nil, { { "simple_mixer_fader_bg_gradient_top", 0x606060FF }, { "simple_mixer_fader_bg_gradient_bottom", 0x202020FF } })
    if MixInlineColor("Top", "simple_mixer_fader_bg_gradient_top", 0x606060FF, true) then SaveMixerSettings() end
    if MixInlineColor("Bottom", "simple_mixer_fader_bg_gradient_bottom", 0x202020FF) then SaveMixerSettings() end
    if current_fader_bg_style == 1 or current_fader_bg_style == 2 then
     S.row(ctx, "Three colors", nil, { { "simple_mixer_fader_bg_use_three_color", false }, { "simple_mixer_fader_bg_gradient_middle", 0x404040FF } })
     if MixInlineToggle("Use##3Col", "simple_mixer_fader_bg_use_three_color", false, true) then SaveMixerSettings() end
     if settings.simple_mixer_fader_bg_use_three_color then
      if MixInlineColor("Mid", "simple_mixer_fader_bg_gradient_middle", 0x404040FF) then SaveMixerSettings() end
     end
    end
   else
    local descriptions = {
     [4] = "Green/Yellow/Red zones based on dB",
     [5] = "LED-style segments",
     [6] = "Brushed metal with horizontal lines",
     [7] = "Carbon fiber weave pattern",
     [8] = "Analog noise/grain texture",
     [9] = "Vintage mixer grid pattern",
     [10] = "Hardware mixer dB scale",
    }
    if descriptions[current_fader_bg_style] then S.hint(ctx, descriptions[current_fader_bg_style]) end
   end
   S.row(ctx, "Effects", nil, { { "simple_mixer_fader_bg_inset", false }, { "simple_mixer_fader_bg_glow", false }, { "simple_mixer_fader_bg_glow_color", 0x00FFFF40 } })
   if MixInlineToggle("Inset shadow", "simple_mixer_fader_bg_inset", false, true) then SaveMixerSettings() end
   if MixInlineToggle("Edge glow", "simple_mixer_fader_bg_glow", false) then SaveMixerSettings() end
   if settings.simple_mixer_fader_bg_glow then
    if MixInlineColor("##GlowCol", "simple_mixer_fader_bg_glow_color", 0x00FFFF40) then SaveMixerSettings() end
   end
   S.end_card(ctx)
  end

 elseif page == 2 then
  -- ═════════════════════════════════════════════════════════════════════
  -- METERS - peak meters next to the faders
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Meters", "peak meters next to the faders")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): " .. (MixerThemeStyle() and "the meters take their colours from the loaded theme." or "the meters use the colours at the bottom of this page."))
  end

  if S.begin_card(ctx, "Meters", "mtr_main") then
   MixToggleRow("Show meters", "simple_mixer_show_meters", true, "Display peak meters next to volume faders (50/50 split)")
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_meters then
   if S.begin_card(ctx, "Display", "mtr_display") then
    local w = S.row(ctx, "dB ticks", "Show tick marks at 0, -6, -12, -24, -48 dB", { { "simple_mixer_meter_show_ticks", true }, { "simple_mixer_meter_tick_size", 8 } })
    MixInlineToggle("##MtrTicks", "simple_mixer_meter_show_ticks", true, true, "Show tick marks at 0, -6, -12, -24, -48 dB")
    r.ImGui_SameLine(ctx, 0, 10)
    r.ImGui_SetNextItemWidth(ctx, math.max(60, w - 40))
    rv, settings.simple_mixer_meter_tick_size = r.ImGui_SliderInt(ctx, "##MtrTickSize", settings.simple_mixer_meter_tick_size or 8, 6, 20, "Size %d px")
    MixToggleRow("Gain staging", "simple_mixer_show_gain_staging", true, "Show level indicator (HOT/Loud/Low)")
    MixSliderRow("Meter width", "simple_mixer_meter_width", 12, 4, 200, "%d px", true, "Width of the peak meter in pixels.\nWider meter = narrower fader.")
    MixSliderRow("Segment gap", "simple_mixer_meter_segment_gap", 1, 0, 3, "%d", true)
    MixToggleRow("Smooth gradient", "simple_mixer_meter_smooth", false, "Render meter as a smooth color gradient instead of segments.\nColors blend gradually between Normal / Mid / High / Clip.")
    S.end_card(ctx)
   end

   if S.begin_card(ctx, "Behaviour", "mtr_behaviour") then
    local tap_tip = "Where the meter taps the signal:\nPost-fader = after volume + pan (REAPER native)\nPre-fader = before fader, with pan compensation\n(supports Balance, Stereo Pan and Dual Pan modes)"
    local w = S.row(ctx, "Tap", tap_tip, { { "simple_mixer_meter_tap", "post" } })
    r.ImGui_SetNextItemWidth(ctx, math.min(w, 160))
    MixCombo("MtrTap", "simple_mixer_meter_tap", "post", { "Post-fader", "Pre-fader" }, { "post", "pre" })
    mix_tip(tap_tip)

    local pre_active = (settings.simple_mixer_meter_tap == "pre")
    r.ImGui_BeginDisabled(ctx, not pre_active)
    MixSliderRow("Calibration (pre)", "simple_mixer_meter_pre_calibration", -18, -26, -8, "%d dBFS", true, "Reference level (K-system): the dBFS value that maps to 0 dB on the meter.\n-18 dBFS = EBU R128 / K-18\n-20 dBFS = SMPTE / K-20\n-14 dBFS = K-14\nOnly active in Pre-fader mode.")
    r.ImGui_EndDisabled(ctx)

    MixSliderRow("Decay", "simple_mixer_meter_decay_db_per_sec", 24, 6, 96, "%.0f dB/s", false, "How fast the meter falls back, in dB per second.\nREAPER native ≈ 24 dB/s.\nFrame-rate independent.")
    MixSliderRow("Peak hold time", "simple_mixer_meter_hold_time", 1.5, 0.5, 3.0, "%.1f s", false, "How long the peak indicator stays visible before it starts to fall")
    MixSliderRow("Hold release", "simple_mixer_meter_hold_release_db_per_sec", 12, 3, 60, "%.0f dB/s", false, "How fast the peak hold line falls after the hold time has elapsed.\nLower = slower.")
    S.end_card(ctx)
   end

   if MixerModern() then
    if S.begin_card(ctx, MixerThemeStyle() and "Levels" or "Modern colours", "mtr_modern_colors") then
     if not MixerThemeStyle() then
     local lv_tip = "Low: up to the Mid level\nMid: from the Mid level up to 0 dB\nClip: above 0 dB (also the clip mark and the peak text)"
     S.row(ctx, "Levels", lv_tip, { { "simple_mixer_modern_meter_low_color", 0x3FBF6FFF }, { "simple_mixer_modern_meter_mid_color", 0xE3C53AFF }, { "simple_mixer_modern_meter_clip_color", 0xE05A4FFF } })
     MixInlineColor("Low", "simple_mixer_modern_meter_low_color", 0x3FBF6FFF, true, lv_tip)
     MixInlineColor("Mid", "simple_mixer_modern_meter_mid_color", 0xE3C53AFF, false, lv_tip)
     MixInlineColor("Clip", "simple_mixer_modern_meter_clip_color", 0xE05A4FFF, false, lv_tip)
     MixColorRow("Peak hold", "simple_mixer_modern_meter_hold_color", 0xFFFFFFFF)
     end
     MixSliderRow("Mid from", "simple_mixer_modern_meter_mid_db", -9, -24, -1, "%d dB", true, "Level where the meter turns from the Low to the Mid colour")
     S.end_card(ctx)
    end
   elseif S.begin_card(ctx, "Colors", "mtr_colors") then
    S.row(ctx, "Levels", nil, { { "simple_mixer_meter_color_normal", 0x00CC00FF }, { "simple_mixer_meter_color_mid", 0xCCFF00FF }, { "simple_mixer_meter_color_high", 0xFFFF00FF }, { "simple_mixer_meter_color_clip", 0xFF0000FF } })
    MixInlineColor("Normal", "simple_mixer_meter_color_normal", 0x00CC00FF, true)
    MixInlineColor("Mid", "simple_mixer_meter_color_mid", 0xCCFF00FF)
    MixInlineColor("High", "simple_mixer_meter_color_high", 0xFFFF00FF)
    MixInlineColor("Clip", "simple_mixer_meter_color_clip", 0xFF0000FF)
    MixColorRow("Background", "simple_mixer_meter_bg_color", 0x1A1A1AFF)
    S.row(ctx, "Ticks", nil, { { "simple_mixer_meter_tick_color_below", 0x888888FF }, { "simple_mixer_meter_tick_color_above", 0x000000FF } })
    MixInlineColor("Below", "simple_mixer_meter_tick_color_below", 0x888888FF, true, "Tick color when meter is below this level")
    MixInlineColor("Above", "simple_mixer_meter_tick_color_above", 0x000000FF, false, "Tick color when meter is at or above this level")
    S.end_card(ctx)
   end
  end

 elseif page == 4 then
  -- ═════════════════════════════════════════════════════════════════════
  -- STRIP - processing order, knobs, cleanup, VU meter, trim
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Strip", "TK Channel Strip modules on each channel")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): the modules take their colours from this style and the knobs are drawn flat, so knob style and module colours are hidden. They come back with Classic.")
  end

  if S.begin_card(ctx, "Channel strip", "strip_main") then
   local routing_options = {"EQ > Comp > Lim", "Comp > EQ > Lim", "EQ > Lim > Comp", "Comp > Lim > EQ", "Lim > EQ > Comp", "Lim > Comp > EQ"}
   local routing_tip = "Sets the signal processing order for EQ, Compressor and Limiter.\nApplies to all tracks with TK Channel Strip."
   local w = S.row(ctx, "Processing order", routing_tip, { { "simple_mixer_strip_routing_order", 0 } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 170))
   if MixCombo("StripRoutingOrder", "simple_mixer_strip_routing_order", 0, routing_options, index_values(#routing_options)) then
    MarkTransportPresetChanged()
    UpdateAllStripsRoutingOrder()
   end
   mix_tip(routing_tip)

   if not MixerModern() then
   local knob_styles = {"Classic", "Modern", "Vintage", "LED", "Minimal", "Image"}
   w = S.row(ctx, "Knob style", "Visual style for all knobs in the mixer modules.", { { "simple_mixer_knob_style", 0 } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 170))
   if MixCombo("KnobStyle", "simple_mixer_knob_style", 0, knob_styles, index_values(#knob_styles)) then
    MarkTransportPresetChanged()
    SaveMixerSettings()
   end
   mix_tip("Visual style for all knobs in the mixer modules.")
   end

   local size_tip = "Large: bigger knobs with their value and name below them (EQ, Comp, Limiter, Trim),\na colour per EQ band, buttons for Bell/Shelf and HPF/LPF,\nand a GR meter with its value and a scale.\nCompact: the small layout, so more fits on screen."
   w = S.row(ctx, "Module size", size_tip, { { "simple_mixer_module_size", "large" } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 170))
   if MixCombo("ModuleSize", "simple_mixer_module_size", "large", { "Large", "Compact" }, { "large", "compact" }) then
    MarkTransportPresetChanged()
    SaveMixerSettings()
   end
   mix_tip(size_tip)

   local wheel_tip = "With Ctrl: hold Ctrl and turn the wheel over a knob (Shift as well for fine steps).\nA plain wheel always scrolls, also over a knob.\nAlways: the wheel turns the knob under the mouse.\nOff: the wheel never turns a knob."
   w = S.row(ctx, "Mouse wheel on knobs", wheel_tip, { { "simple_mixer_knob_wheel", "ctrl" } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 170))
   if MixCombo("KnobWheel", "simple_mixer_knob_wheel", "ctrl", { "With Ctrl", "Always", "Off" }, { "ctrl", "always", "off" }) then
    SaveMixerSettings()
   end
   mix_tip(wheel_tip)

   if MixToggleRow("Scrollable modules", "simple_mixer_modules_scroll_enabled", false, "Gives the EQ/Comp/Lim modules a fixed height.\nScroll with the mouse wheel.") then
    MarkTransportPresetChanged()
   end
   if settings.simple_mixer_modules_scroll_enabled then
    if MixSliderRow("Module height", "simple_mixer_modules_scroll_height", 120, 40, 800, "%d px", true,
     "The height of the module area of every track.\nOr drag the bar under the modules of a track: drag sets that track,\nCtrl+drag sets all tracks (and this value), double-click the bar\ngives a track the common height back.") then MarkTransportPresetChanged() end
    if MixerModuleLarge() and (settings.simple_mixer_modules_scroll_height or 120) < 280 then
     S.hint(ctx, "Module size is Large: the EQ is about 275 px tall, Comp and Limiter about 180 px. A module height of 280 px or more shows the whole EQ without scrolling.")
    end
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "FX cleanup", "strip_cleanup") then
   if MixToggleRow("Auto-remove unused FX", "simple_mixer_auto_remove_unused_fx", false, "When EQ + Compressor + Limiter are all hidden, automatically remove TK_ChannelStrip from all tracks.\nSame for TK_Trim when Trim is hidden.") then
    MarkTransportPresetChanged()
   end
   S.row(ctx, "Remove now", "Remove TK_ChannelStrip and TK_Trim from all tracks where the corresponding modules are currently hidden.")
   if r.ImGui_Button(ctx, "Clean up now") then
    CleanupUnusedChannelFX()
   end
   mix_tip("Remove TK_ChannelStrip and TK_Trim from all tracks where the corresponding modules are currently hidden.")
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "VU meter (analog style)", "strip_vu") then
   if MixToggleRow("Show VU meter", "simple_mixer_show_vu_meter", false, "Shows an analog-style VU meter below the track number.") then
    MarkTransportPresetChanged()
   end
   S.row(ctx, "VU JSFX", "Remove TK_VU_Meter JSFX from all tracks.")
   if r.ImGui_Button(ctx, "Clean up now##vu") then
    CleanupVUJSFX()
   end
   mix_tip("Remove TK_VU_Meter JSFX from all tracks.")

   if settings.simple_mixer_show_vu_meter then
    local vu_styles = {"Analog", "Analog Light", "LED Bars", "Digital", "Digit"}
    local vu_tip = "Visual style for VU meters.\nAnalog: Classic needle meter\nLED Bars: Retro LED segment display\nDigital: Modern gradient bars"
    local w = S.row(ctx, "Style", vu_tip, { { "simple_mixer_vu_style", 0 } })
    r.ImGui_SetNextItemWidth(ctx, math.min(w, 160))
    if MixCombo("VUStyle", "simple_mixer_vu_style", 0, vu_styles, index_values(#vu_styles)) then
     MarkTransportPresetChanged()
     SaveMixerSettings()
    end
    mix_tip(vu_tip)
    if MixerModern() and (settings.simple_mixer_vu_style or 0) == 0 then
     S.hint(ctx, "Strip style is " .. MixerStyleName() .. ": Analog is drawn as a flat dial. The other styles look as they always did.")
    end

    local pre_tip = "Pre-Fader: Shows input level before volume fader - good for gain staging.\nPost-Fader: Shows output level after volume fader - good for mixing."
    local old_pre_fader = settings.simple_mixer_vu_pre_fader
    S.row(ctx, "Pre-fader", pre_tip, { { "simple_mixer_vu_pre_fader", false } })
    rv, settings.simple_mixer_vu_pre_fader = r.ImGui_Checkbox(ctx, "Gain staging##VUPre", settings.simple_mixer_vu_pre_fader or false)
    mix_tip(pre_tip)
    if rv and old_pre_fader ~= settings.simple_mixer_vu_pre_fader then
     ResetVUData()
    end
    if settings.simple_mixer_vu_pre_fader then
     r.ImGui_SameLine(ctx, 0, 20)
     if r.ImGui_Button(ctx, "Remove JSFX from tracks") then
      CleanupVUJSFX()
     end
     mix_tip("Removes the TK_VU_Meter JSFX from all tracks.\nUseful when switching to Post-Fader mode.")
    end

    r.ImGui_BeginDisabled(ctx, not settings.simple_mixer_vu_pre_fader)
    local cal_tip = "Reference level (K-system): the dBFS value that maps to 0 VU.\n-18 dBFS = EBU R128 / K-18 (default)\n-20 dBFS = SMPTE / K-20\n-14 dBFS = K-14\nOnly active in Pre-Fader mode."
    S.row(ctx, "Calibration (pre)", cal_tip, { { "simple_mixer_vu_pre_calibration", -18 } })
    rv, settings.simple_mixer_vu_pre_calibration = r.ImGui_SliderInt(ctx, "##VUPreCal", settings.simple_mixer_vu_pre_calibration or -18, -26, -8, "%d dBFS")
    if rv then
     ApplyVUCalibrationToTracks()
     SaveMixerSettings()
    end
    mix_tip(cal_tip)
    r.ImGui_EndDisabled(ctx)
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Trim", "strip_trim") then
   module_show_row("Show trim", "simple_mixer_show_trim", "Shows a Trim/Gain staging module on each channel strip.\nUses JS: TK Trim plugin.")
   if settings.simple_mixer_show_trim then
    if MixToggleRow("Auto-insert", "simple_mixer_trim_auto_insert", true, "Automatically add JS: TK Trim to tracks when clicking 'Add'.") then
     MarkTransportPresetChanged()
    end
    if not MixerModern() then
    S.row(ctx, "Module", nil, { { "simple_mixer_trim_bg_color", 0x2A2A1AFF }, { "simple_mixer_trim_header_color", 0x5A5A3AFF }, { "simple_mixer_trim_text_color", 0xAAAAAAFF } })
    if MixInlineColor("Background", "simple_mixer_trim_bg_color", 0x2A2A1AFF, true) then MarkTransportPresetChanged() end
    if MixInlineColor("Header", "simple_mixer_trim_header_color", 0x5A5A3AFF) then MarkTransportPresetChanged() end
    if MixInlineColor("Text", "simple_mixer_trim_text_color", 0xAAAAAAFF) then MarkTransportPresetChanged() end
    S.row(ctx, "Knob", nil, { { "simple_mixer_trim_knob_color", 0xCCCCCCFF }, { "simple_mixer_trim_knob_track_color", 0x555555FF } })
    if MixInlineColor("Indicator", "simple_mixer_trim_knob_color", 0xCCCCCCFF, true, KNOB_TIP_INDICATOR) then MarkTransportPresetChanged() end
    if MixInlineColor("Track", "simple_mixer_trim_knob_track_color", 0x555555FF, false, KNOB_TIP_TRACK) then MarkTransportPresetChanged() end
    end
   end
   S.end_card(ctx)
  end

 elseif page == 14 then
  -- ═════════════════════════════════════════════════════════════════════
  -- COMPRESSOR (SSL style)
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Compressor", "SSL-style module, JS: TK 1175 Compressor")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): the module takes its colours from this style, so its colour settings are hidden. They come back with Classic.")
  end

  if S.begin_card(ctx, "Compressor", "comp_main") then
   module_show_row("Show compressor", "simple_mixer_show_compressor", "Shows an SSL-style compressor module on each channel strip.\nUses JS: TK 1175 Compressor plugin.",
    function() settings.simple_mixer_comp_auto_insert = false end)
   if settings.simple_mixer_show_compressor then
    S.row(ctx, "Options", nil, { { "simple_mixer_comp_auto_insert", true }, { "simple_mixer_comp_show_gr_meter", true }, { "simple_mixer_comp_show_labels", true } })
    if MixInlineToggle("Auto-insert", "simple_mixer_comp_auto_insert", true, true, "Automatically add JS: 1175 Compressor to tracks when clicking 'Add'.") then MarkTransportPresetChanged() end
    if MixInlineToggle("GR meter", "simple_mixer_comp_show_gr_meter", true) then MarkTransportPresetChanged() end
    if MixInlineToggle("Labels", "simple_mixer_comp_show_labels", true) then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_compressor and not MixerModern() and S.begin_card(ctx, "Colors", "comp_colors") then
   S.row(ctx, "Module", nil, { { "simple_mixer_comp_bg_color", 0x1A1A2AFF }, { "simple_mixer_comp_header_color", 0x3A3A5AFF }, { "simple_mixer_comp_text_color", 0xAAAAAAFF } })
   if MixInlineColor("Background", "simple_mixer_comp_bg_color", 0x1A1A2AFF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Header", "simple_mixer_comp_header_color", 0x3A3A5AFF) then MarkTransportPresetChanged() end
   if MixInlineColor("Text", "simple_mixer_comp_text_color", 0xAAAAAAFF) then MarkTransportPresetChanged() end
   S.row(ctx, "Knob", nil, { { "simple_mixer_comp_knob_color", 0xCCCCCCFF }, { "simple_mixer_comp_knob_track_color", 0x555555FF } })
   if MixInlineColor("Indicator", "simple_mixer_comp_knob_color", 0xCCCCCCFF, true, KNOB_TIP_INDICATOR) then MarkTransportPresetChanged() end
   if MixInlineColor("Track", "simple_mixer_comp_knob_track_color", 0x555555FF, false, KNOB_TIP_TRACK) then MarkTransportPresetChanged() end
   S.row(ctx, "State", nil, { { "simple_mixer_comp_gr_color", 0xFF6644FF }, { "simple_mixer_comp_active_color", 0x00AA44FF }, { "simple_mixer_comp_bypass_color", 0x666600FF } })
   if MixInlineColor("GR meter", "simple_mixer_comp_gr_color", 0xFF6644FF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Active", "simple_mixer_comp_active_color", 0x00AA44FF) then MarkTransportPresetChanged() end
   if MixInlineColor("Bypass", "simple_mixer_comp_bypass_color", 0x666600FF) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

 elseif page == 15 then
  -- ═════════════════════════════════════════════════════════════════════
  -- LIMITER
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Limiter", "JS: TK Limiter")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): the module takes its colours from this style, so its colour settings are hidden. They come back with Classic.")
  end

  if S.begin_card(ctx, "Limiter", "lim_main") then
   module_show_row("Show limiter", "simple_mixer_show_limiter", "Shows a limiter module on each channel strip.\nUses JS: TK Limiter plugin.",
    function() settings.simple_mixer_lim_auto_insert = false end)
   if settings.simple_mixer_show_limiter then
    S.row(ctx, "Options", nil, { { "simple_mixer_lim_auto_insert", true }, { "simple_mixer_lim_show_gr_meter", true }, { "simple_mixer_lim_show_labels", true } })
    if MixInlineToggle("Auto-insert", "simple_mixer_lim_auto_insert", true, true, "Automatically add JS: TK Limiter to tracks when clicking 'Add'.") then MarkTransportPresetChanged() end
    if MixInlineToggle("GR meter", "simple_mixer_lim_show_gr_meter", true) then MarkTransportPresetChanged() end
    if MixInlineToggle("Labels", "simple_mixer_lim_show_labels", true) then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_limiter and not MixerModern() and S.begin_card(ctx, "Colors", "lim_colors") then
   S.row(ctx, "Module", nil, { { "simple_mixer_lim_bg_color", 0x2A1A2AFF }, { "simple_mixer_lim_header_color", 0x5A3A5AFF }, { "simple_mixer_lim_text_color", 0xAAAAAAFF } })
   if MixInlineColor("Background", "simple_mixer_lim_bg_color", 0x2A1A2AFF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Header", "simple_mixer_lim_header_color", 0x5A3A5AFF) then MarkTransportPresetChanged() end
   if MixInlineColor("Text", "simple_mixer_lim_text_color", 0xAAAAAAFF) then MarkTransportPresetChanged() end
   S.row(ctx, "Knob", nil, { { "simple_mixer_lim_knob_color", 0xCCCCCCFF }, { "simple_mixer_lim_knob_track_color", 0x555555FF } })
   if MixInlineColor("Indicator", "simple_mixer_lim_knob_color", 0xCCCCCCFF, true, KNOB_TIP_INDICATOR) then MarkTransportPresetChanged() end
   if MixInlineColor("Track", "simple_mixer_lim_knob_track_color", 0x555555FF, false, KNOB_TIP_TRACK) then MarkTransportPresetChanged() end
   S.row(ctx, "State", nil, { { "simple_mixer_lim_gr_color", 0xFF4466FF }, { "simple_mixer_lim_active_color", 0x00AA44FF }, { "simple_mixer_lim_bypass_color", 0x666600FF } })
   if MixInlineColor("GR meter", "simple_mixer_lim_gr_color", 0xFF4466FF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Active", "simple_mixer_lim_active_color", 0x00AA44FF) then MarkTransportPresetChanged() end
   if MixInlineColor("Bypass", "simple_mixer_lim_bypass_color", 0x666600FF) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

 elseif page == 16 then
  -- ═════════════════════════════════════════════════════════════════════
  -- EQ (ReaEQ)
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "EQ", "ReaEQ module")
  if MixerModern() then
   S.hint(ctx, "Strip style is " .. MixerStyleName() .. " (Window & font): the module takes its colours from this style, so its module and curve colours are hidden; the band colours still apply. They come back with Classic.")
  end

  if S.begin_card(ctx, "EQ", "eq_main") then
   module_show_row("Show EQ", "simple_mixer_show_eq", "Shows an EQ module on each channel strip.\nUses ReaEQ plugin.",
    function()
     settings.simple_mixer_eq_auto_insert = false
     settings.simple_mixer_comp_auto_insert = false
     settings.simple_mixer_lim_auto_insert = false
    end)
   if settings.simple_mixer_show_eq then
    S.row(ctx, "Options", nil, { { "simple_mixer_eq_auto_insert", true }, { "simple_mixer_eq_show_labels", true } })
    if MixInlineToggle("Auto-insert", "simple_mixer_eq_auto_insert", true, true, "Automatically add ReaEQ to tracks when clicking 'Add'.") then MarkTransportPresetChanged() end
    if MixInlineToggle("Labels", "simple_mixer_eq_show_labels", true) then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_eq then
   local alpha_bar = r.ImGui_ColorEditFlags_AlphaBar()
   if S.begin_card(ctx, "Band colours", "eq_band_colors") then
    if MixToggleRow("Colour per band", "simple_mixer_eq_band_colors", true, "Gives each band its own colour: the name, a stripe, the knobs\nand its point on the curve. Large module size only, except the curve.") then
     MarkTransportPresetChanged()
    end
    if settings.simple_mixer_eq_band_colors ~= false then
     S.row(ctx, "Bands", nil, { { "simple_mixer_eq_lf_color", 0xE0605AFF }, { "simple_mixer_eq_lmf_color", 0xE89A3AFF }, { "simple_mixer_eq_hmf_color", 0x5CC870FF }, { "simple_mixer_eq_hf_color", 0x6A8CF0FF } })
     if MixInlineColor("LF", "simple_mixer_eq_lf_color", 0xE0605AFF, true) then MarkTransportPresetChanged() end
     if MixInlineColor("LMF", "simple_mixer_eq_lmf_color", 0xE89A3AFF) then MarkTransportPresetChanged() end
     if MixInlineColor("HMF", "simple_mixer_eq_hmf_color", 0x5CC870FF) then MarkTransportPresetChanged() end
     if MixInlineColor("HF", "simple_mixer_eq_hf_color", 0x6A8CF0FF) then MarkTransportPresetChanged() end
    end
    S.end_card(ctx)
   end

   if not MixerModern() and S.begin_card(ctx, "Band backgrounds", "eq_bands") then
    S.row(ctx, "Bands", nil, { { "simple_mixer_eq_lf_bg", 0xFF666618 }, { "simple_mixer_eq_lmf_bg", 0xFFAA4418 }, { "simple_mixer_eq_hmf_bg", 0x66FF6618 }, { "simple_mixer_eq_hf_bg", 0x6666FF18 } })
    if MixInlineColor("LF", "simple_mixer_eq_lf_bg", 0xFF666618, true, nil, alpha_bar) then MarkTransportPresetChanged() end
    if MixInlineColor("LMF", "simple_mixer_eq_lmf_bg", 0xFFAA4418, false, nil, alpha_bar) then MarkTransportPresetChanged() end
    if MixInlineColor("HMF", "simple_mixer_eq_hmf_bg", 0x66FF6618, false, nil, alpha_bar) then MarkTransportPresetChanged() end
    if MixInlineColor("HF", "simple_mixer_eq_hf_bg", 0x6666FF18, false, nil, alpha_bar) then MarkTransportPresetChanged() end
    S.end_card(ctx)
   end

   if not MixerModern() and S.begin_card(ctx, "Module colors", "eq_colors") then
    S.row(ctx, "Module", nil, { { "simple_mixer_eq_bg_color", 0x1A2A2AFF }, { "simple_mixer_eq_header_color", 0x3A5A5AFF }, { "simple_mixer_eq_text_color", 0xAAAAAAFF } })
    if MixInlineColor("Background", "simple_mixer_eq_bg_color", 0x1A2A2AFF, true) then MarkTransportPresetChanged() end
    if MixInlineColor("Header", "simple_mixer_eq_header_color", 0x3A5A5AFF) then MarkTransportPresetChanged() end
    if MixInlineColor("Text", "simple_mixer_eq_text_color", 0xAAAAAAFF) then MarkTransportPresetChanged() end
    S.row(ctx, "Knob", nil, { { "simple_mixer_eq_knob_color", 0xCCCCCCFF }, { "simple_mixer_eq_knob_track_color", 0x555555FF } })
    if MixInlineColor("Indicator", "simple_mixer_eq_knob_color", 0xCCCCCCFF, true, KNOB_TIP_INDICATOR) then MarkTransportPresetChanged() end
    if MixInlineColor("Track", "simple_mixer_eq_knob_track_color", 0x555555FF, false, KNOB_TIP_TRACK) then MarkTransportPresetChanged() end
    S.row(ctx, "State", nil, { { "simple_mixer_eq_active_color", 0x00AA88FF }, { "simple_mixer_eq_bypass_color", 0x666600FF } })
    if MixInlineColor("Active", "simple_mixer_eq_active_color", 0x00AA88FF, true) then MarkTransportPresetChanged() end
    if MixInlineColor("Bypass", "simple_mixer_eq_bypass_color", 0x666600FF) then MarkTransportPresetChanged() end
    S.end_card(ctx)
   end

   if S.begin_card(ctx, "Curve", "eq_curve") then
    if not MixerModern() then
    S.row(ctx, "Curve colors", nil, { { "simple_mixer_eq_curve_color", 0x66DDEEC0 }, { "simple_mixer_eq_curve_bg_color", 0x0D1A1AFF } })
    if MixInlineColor("Curve", "simple_mixer_eq_curve_color", 0x66DDEEC0, true, "Color of the EQ curve line") then MarkTransportPresetChanged() end
    if MixInlineColor("Background", "simple_mixer_eq_curve_bg_color", 0x0D1A1AFF, false, "Background color of the curve visualization") then MarkTransportPresetChanged() end
    S.row(ctx, "Grid colors", nil, { { "simple_mixer_eq_curve_grid_color", 0x33333388 }, { "simple_mixer_eq_curve_zero_color", 0x555555FF } })
    if MixInlineColor("Grid", "simple_mixer_eq_curve_grid_color", 0x33333388, true, "Color of the curve grid lines") then MarkTransportPresetChanged() end
    if MixInlineColor("Zero line", "simple_mixer_eq_curve_zero_color", 0x555555FF, false, "Color of the 0dB line") then MarkTransportPresetChanged() end
    end
    if MixToggleRow("Band points", "simple_mixer_eq_curve_show_dots", true, "Show draggable EQ band points (dots) on the curve visualization") then
     MarkTransportPresetChanged()
    end
    S.end_card(ctx)
   end
  end

 elseif page == 5 then
  -- ═════════════════════════════════════════════════════════════════════
  -- FX SLOTS
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "FX slots", "plugins on each channel")

  if S.begin_card(ctx, "Add FX", "fx_add") then
   local w = S.row(ctx, "FX browser", "Browser that opens when you add an FX", { { "simple_mixer_rack_add_fx_target", "tk_fx_browser" } })
   r.ImGui_SetNextItemWidth(ctx, math.min(w, 220))
   if MixCombo("rack_add_fx_target_settings", "simple_mixer_rack_add_fx_target", "tk_fx_browser",
    { "TK FX BROWSER", "TK FX BROWSER Mini", "Workbench Plugin Browser", "Native FX Browser" },
    { "tk_fx_browser", "tk_fx_browser_mini", "plugin_browser", "native" }) then
    SaveMixerSettings()
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "FX slots", "fx_slots") then
   MixToggleRow("Show FX slots", "simple_mixer_show_fx_slots", false)
   if settings.simple_mixer_show_fx_slots then
    MixSliderRow("Section height", "simple_mixer_fx_section_height", 80, 30, 200, "%d px", true)
    MixSliderRow("Slot height", "simple_mixer_fx_slot_height", 16, 12, 30, "%d px", true)
    MixSliderRow("Font size", "simple_mixer_fx_font_size", 12, 8, 16, "%d px", true)
    S.row(ctx, "Show", nil, { { "simple_mixer_fx_show_bypass_button", true }, { "simple_mixer_fx_slot_show_offline", true } })
    MixInlineToggle("Bypass button", "simple_mixer_fx_show_bypass_button", true, true)
    MixInlineToggle("Offline state", "simple_mixer_fx_slot_show_offline", true, false, "Use a separate color for offline FX in slots")
   end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_fx_slots and not MixerThemeStyle() and S.begin_card(ctx, "Colors", "fx_colors") then
   S.row(ctx, "Slots", nil, { { "simple_mixer_fx_slot_active_color", 0x444444FF }, { "simple_mixer_fx_slot_bypass_color", 0x666600FF }, { "simple_mixer_fx_slot_offline_color", 0x553333FF }, { "simple_mixer_fx_slot_text_color", 0x888888FF } })
   MixInlineColor("Active", "simple_mixer_fx_slot_active_color", 0x444444FF, true)
   MixInlineColor("Bypassed", "simple_mixer_fx_slot_bypass_color", 0x666600FF)
   MixInlineColor("Offline", "simple_mixer_fx_slot_offline_color", 0x553333FF)
   MixInlineColor("Text", "simple_mixer_fx_slot_text_color", 0x888888FF)
   S.row(ctx, "Drop zone", nil, { { "simple_mixer_fx_dropzone_color", 0x2A2A2AFF }, { "simple_mixer_fx_dropzone_border_color", 0x555555FF } })
   MixInlineColor("Fill", "simple_mixer_fx_dropzone_color", 0x2A2A2AFF, true)
   MixInlineColor("Border", "simple_mixer_fx_dropzone_border_color", 0x555555FF)
   S.end_card(ctx)
  end

 elseif page == 6 then
  -- ═════════════════════════════════════════════════════════════════════
  -- SENDS & CABLES
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Sends & cables", "send/receive section and cables")

  if S.begin_card(ctx, "Sends / receives", "snd_main") then
   if MixToggleRow("Show sends/receives", "simple_mixer_show_sendrecv", false) then MarkTransportPresetChanged() end
   if MixToggleRow("Show receives", "simple_mixer_sendrecv_show_receives", true) then MarkTransportPresetChanged() end
   if MixToggleRow("Detail mode", "simple_mixer_sendrecv_show_detail_mode", true) then MarkTransportPresetChanged() end
   if settings.simple_mixer_sendrecv_show_detail_mode then
    if MixToggleRow("Expand by default", "simple_mixer_sendrecv_expand_by_default", false) then MarkTransportPresetChanged() end
   end
   if MixSliderRow("Section height", "simple_mixer_sendrecv_section_height", 72, 40, 220, "%d px", true) then MarkTransportPresetChanged() end
   if MixSliderRow("Row height", "simple_mixer_sendrecv_row_height", 16, 12, 30, "%d px", true) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

  if not MixerThemeStyle() and S.begin_card(ctx, "Colors", "snd_colors") then
   S.row(ctx, "Rows", nil, { { "simple_mixer_sendrecv_send_color", 0x3D4A3AFF }, { "simple_mixer_sendrecv_receive_color", 0x3A3F4AFF }, { "simple_mixer_sendrecv_muted_color", 0x555555FF } })
   if MixInlineColor("Send", "simple_mixer_sendrecv_send_color", 0x3D4A3AFF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Receive", "simple_mixer_sendrecv_receive_color", 0x3A3F4AFF) then MarkTransportPresetChanged() end
   if MixInlineColor("Muted", "simple_mixer_sendrecv_muted_color", 0x555555FF) then MarkTransportPresetChanged() end
   S.row(ctx, "Section", nil, { { "simple_mixer_sendrecv_text_color", 0xBBBBBBFF }, { "simple_mixer_sendrecv_color", 0x2F2F2FFF } })
   if MixInlineColor("Text", "simple_mixer_sendrecv_text_color", 0xBBBBBBFF, true) then MarkTransportPresetChanged() end
   if MixInlineColor("Background", "simple_mixer_sendrecv_color", 0x2F2F2FFF) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Cables", "snd_cables") then
   if MixToggleRow("Show cables", "simple_mixer_show_cables", false, "Draw send/receive cables between the channels") then MarkTransportPresetChanged() end
   if settings.simple_mixer_show_cables then
    if MixSliderRow("Thickness", "simple_mixer_cables_thickness", 2.5, 1.0, 8.0, "%.1f px") then MarkTransportPresetChanged() end
    if MixSliderRow("Opacity", "simple_mixer_cables_alpha", 0.75, 0.1, 1.0, "%.2f") then MarkTransportPresetChanged() end
    if MixSliderRow("Curve amount", "simple_mixer_cables_curve_amount", 0.55, 0.0, 1.5, "%.2f") then MarkTransportPresetChanged() end
    if MixToggleRow("Glow", "simple_mixer_cables_glow", true) then MarkTransportPresetChanged() end
    if MixToggleRow("Flow animation", "simple_mixer_cables_flow", false, "Animated dot moves from source to destination along the cable") then MarkTransportPresetChanged() end
    if MixToggleRow("Destination color", "simple_mixer_cables_use_dest_color", false, "Off: cable uses source track color\nOn: cable uses destination track color") then MarkTransportPresetChanged() end
    if MixToggleRow("Selected tracks only", "simple_mixer_cables_selected_only", false, "Only show cables connected to currently selected tracks") then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

 elseif page == 9 then
  -- ═════════════════════════════════════════════════════════════════════
  -- CUE BUS
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Cue bus", "tracks named CUE: ...")

  if S.begin_card(ctx, "Cue bus", "cue_main") then
   if MixToggleRow("Pre-fader sends", "simple_mixer_cue_send_prefader", true, "When creating new sends to a CUE bus,\nuse pre-fader mode by default.") then
    SaveMixerSettings()
   end
   if MixColorRow("Cue fader color", "simple_mixer_cue_fader_color", 0xE06C75FF) then SaveMixerSettings() end

   local w = S.row(ctx, "Active cue bus")
   local cue_tracks = CueBus.ScanTracks()
   if #cue_tracks == 0 then
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_TextDisabled(ctx, "(no CUE: tracks)")
   else
    r.ImGui_SetNextItemWidth(ctx, math.min(w, 220))
    local active_guid = mixer_state.cue_mode_guid or ""
    local active_label = "Main"
    for _, ct in ipairs(cue_tracks) do
     if ct.guid == active_guid then active_label = ct.label end
    end
    if r.ImGui_BeginCombo(ctx, "##cue_sel_settings", active_label) then
     if r.ImGui_Selectable(ctx, "Main", active_guid == "") then
      mixer_state.cue_mode_guid = ""
      settings.simple_mixer_cue_mode_guid = ""
      SaveMixerSettings()
     end
     for _, ct in ipairs(cue_tracks) do
      if r.ImGui_Selectable(ctx, ct.label .. "##cueset_" .. ct.guid, active_guid == ct.guid) then
       mixer_state.cue_mode_guid = ct.guid
       settings.simple_mixer_cue_mode_guid = ct.guid
       SaveMixerSettings()
      end
     end
     r.ImGui_EndCombo(ctx)
    end
   end

   local cue_t = CueBus.GetActiveCueTrack()
   if cue_t then
    local copy_tip = "Copies the current D_VOL of every\nvisible track as send level to the active CUE bus."
    S.row(ctx, "Main mix", copy_tip)
    if r.ImGui_Button(ctx, "Copy main mix to cue") then
     CueBus.CopyFromMain(cue_t, GetProjectMixerTracks())
    end
    mix_tip(copy_tip)
   end
   S.end_card(ctx)
  end

 elseif page == 7 then
  -- ═════════════════════════════════════════════════════════════════════
  -- DIVIDERS - spacers between channels and the channel outline
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Dividers", "spacers and channel outline")

  if S.begin_card(ctx, "Spacer", "div_spacer") then
   S.row(ctx, "Spacer style", nil, { { "simple_mixer_spacer_style", "line" } })
   local spacer_style = settings.simple_mixer_spacer_style or "line"
   local picked = S.segmented(ctx, "spacer_style", { "Line", "Divider track" }, spacer_style == "track" and 2 or (spacer_style == "line" and 1 or nil))
   if picked then
    settings.simple_mixer_spacer_style = picked == 2 and "track" or "line"
    MarkTransportPresetChanged()
   end
   S.end_card(ctx)
  end

  if (settings.simple_mixer_spacer_style or "line") == "track" and S.begin_card(ctx, "Divider track", "div_track") then
   if MixSliderRow("Width", "simple_mixer_divider_width", 20, 10, 60, "%d px", true) then MarkTransportPresetChanged() end
   if MixToggleRow("Show border", "simple_mixer_divider_show_border", true) then MarkTransportPresetChanged() end
   if MixToggleRow("Filled", "simple_mixer_divider_filled", false) then MarkTransportPresetChanged() end
   if MixToggleRow("Track color", "simple_mixer_divider_use_track_color", true, "Use the track color for fill and border") then MarkTransportPresetChanged() end
   if not settings.simple_mixer_divider_use_track_color then
    S.row(ctx, "Colors", nil, { { "simple_mixer_divider_custom_color", 0x444444FF }, { "simple_mixer_divider_border_custom_color", 0x888888FF } })
    if MixInlineColor("Fill", "simple_mixer_divider_custom_color", 0x444444FF, true) then MarkTransportPresetChanged() end
    if MixInlineColor("Border", "simple_mixer_divider_border_custom_color", 0x888888FF) then MarkTransportPresetChanged() end
   end
   if MixToggleRow("Text in track color", "simple_mixer_divider_text_use_track_color", true) then MarkTransportPresetChanged() end
   if not settings.simple_mixer_divider_text_use_track_color then
    if MixColorRow("Text color", "simple_mixer_divider_text_custom_color", 0xFFFFFFFF) then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

  if S.begin_card(ctx, "Channel outline", "div_outline") then
   if MixToggleRow("Outline", "simple_mixer_track_separator_enabled", false, "Draws a thin line between channels for extra separation") then
    MarkTransportPresetChanged()
   end
   if settings.simple_mixer_track_separator_enabled then
    if not MixerThemeStyle() and MixColorRow("Color", "simple_mixer_track_separator_color", 0x606060FF) then MarkTransportPresetChanged() end
    if MixToggleRow("Track color", "simple_mixer_track_separator_use_track_color", false, "Use the track color for the outline") then MarkTransportPresetChanged() end
    if MixSliderRow("Thickness", "simple_mixer_track_separator_thickness", 1.0, 0.5, 5.0, "%.1f px") then MarkTransportPresetChanged() end
    if MixSliderRow("Brightness", "simple_mixer_track_separator_brightness", 1.0, 0.0, 1.0, "%.2f") then MarkTransportPresetChanged() end
   end
   S.end_card(ctx)
  end

 elseif page == 8 then
  -- ═════════════════════════════════════════════════════════════════════
  -- FOLDERS
  -- ═════════════════════════════════════════════════════════════════════
  S.page_title(ctx, "Folders", "frames around folder groups")

  if S.begin_card(ctx, "Folder groups", "fld_main") then
   if MixToggleRow("Show folder groups", "simple_mixer_show_folder_groups", false) then MarkTransportPresetChanged() end
   if MixToggleRow("Show folder lines", "simple_mixer_show_folder_group_lines", false) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

  if settings.simple_mixer_show_folder_groups and S.begin_card(ctx, "Frame", "fld_frame") then
   if MixToggleRow("Track color", "simple_mixer_folder_use_track_color", true, "Use the folder's track color for the frame") then MarkTransportPresetChanged() end
   if not settings.simple_mixer_folder_use_track_color and not MixerThemeStyle() then
    if MixColorRow("Border color", "simple_mixer_folder_border_color", 0x00AAFFFF) then MarkTransportPresetChanged() end
   end
   if MixSliderRow("Thickness", "simple_mixer_folder_border_thickness", 2, 1, 5, "%d px", true) then MarkTransportPresetChanged() end
   if MixSliderRow("Rounding", "simple_mixer_folder_border_rounding", 4, 0, 12, "%d px", true) then MarkTransportPresetChanged() end
   S.end_card(ctx)
  end

 end
end

-- Sends the VU calibration to every TK_VU_Meter JSFX the mixer knows
function ApplyVUCalibrationToTracks()
 local cal_val = settings.simple_mixer_vu_pre_calibration or -18
 for guid, info in pairs(vu_jsfx_cache) do
  local tr = r.BR_GetMediaTrackByGUID(0, guid)
  if tr and info and info.fx_index then
   r.TrackFX_SetParam(tr, info.fx_index, 1, cal_val)
  end
 end
end

-- ---------------------------------------------------------------- footer

local function mixer_settings_save_tip()
 local settings_file = (GetMixerSettingsFilename():match("[^/\\]+$")) or ""
 local tip = "Save mixer settings for THIS PROJECT\n(" .. settings_file .. ")\n\n" ..
  "No need to load them: TK Mixer loads them automatically\n" ..
  "when it opens in this project. Unsaved changes are also\n" ..
  "saved automatically when the mixer closes.\n\n" ..
  "Want reusable looks for other projects?\n" ..
  "Use 'Looks Preset' in the mixer sidebar."
 if r.GetProjectName(0, "") == "" then
  tip = tip .. "\n\nNote: this project has not been saved yet, so these\n" ..
   "settings are shared by all unsaved projects."
 end
 return tip
end

-- Footer: where this project's settings live, whether they are saved, Save
function DrawMixerSettingsFooter()
 local S = MixerSettingsUI
 local unsaved_project = r.GetProjectName(0, "") == ""
 local file = (GetMixerSettingsFilename():match("[^/\\]+$")) or ""
 if #file > 38 then file = file:sub(1, 35) .. "..." end

 S.footer_label(ctx, "Project settings")
 r.ImGui_AlignTextToFramePadding(ctx)
 S.text(ctx, "text", unsaved_project and "(unsaved project)" or file)
 if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, mixer_settings_save_tip()) end
 r.ImGui_SameLine(ctx, 0, 12)
 r.ImGui_AlignTextToFramePadding(ctx)
 if mixer_settings_dirty then
  S.text(ctx, "warn", "Unsaved changes")
  if r.ImGui_IsItemHovered(ctx) then
   r.ImGui_SetTooltip(ctx, "Unsaved changes for this project\n(saved automatically when the mixer closes)")
  end
 else
  S.text(ctx, "dim", "Saved")
 end

 local label = "Save"
 local bw = r.ImGui_CalcTextSize(ctx, label) + 32
 r.ImGui_SameLine(ctx)
 r.ImGui_SetCursorPosX(ctx, math.max(r.ImGui_GetCursorPosX(ctx) + 8, r.ImGui_GetWindowWidth(ctx) - bw - 12))
 local c = S.c
 local pushed = 0
 if mixer_settings_dirty then
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), S.col(S.mix(c.raised, c.accent, 0.55)))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), S.col(S.mix(c.raised, c.accent, 0.75)))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), S.col("ink"))
  pushed = 3
 end
 if r.ImGui_Button(ctx, label .. "##settings_save", bw, 0) then
  WriteMixerSettingsToDisk()
 end
 if pushed > 0 then r.ImGui_PopStyleColor(ctx, pushed) end
 if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, mixer_settings_save_tip()) end
end

-- ---------------------------------------------------------------- defaults and reset

-- Changed dots and "Reset page": a row is changed when its setting differs
-- from what a fresh install has (MIXER_SETTINGS_DEFAULTS, taken from the
-- settings table before the project's settings are loaded). Resetting sets
-- the defaults and then does what the controls themselves do after a change.
function ApplyMixerSettingsReset(list)
 local had = {}
 for _, item in ipairs(list) do
  settings[item.key] = item.value
  had[item.key] = true
 end
 if had.simple_mixer_font_name then settings.simple_mixer_font = nil end
 if had.simple_mixer_font_name or had.simple_mixer_font_size or had.simple_mixer_font_style then
  RebuildSectionFonts()
 end
 if had.simple_mixer_strip_routing_order then UpdateAllStripsRoutingOrder() end
 if had.simple_mixer_vu_pre_fader then ResetVUData() end
 if had.simple_mixer_vu_pre_calibration then ApplyVUCalibrationToTracks() end
 if had.simple_mixer_hide_tcp_icons then ApplyTcpIconVisibility() end
 SaveMixerSettings()
end

MixerSettingsUI.bind({
 get = function(key) return settings[key] end,
 default = function(key) return MIXER_SETTINGS_DEFAULTS and MIXER_SETTINGS_DEFAULTS[key] end,
 reset = ApplyMixerSettingsReset,
})

-- Marks the project settings as changed whenever a setting moved while the
-- Settings window is open (many controls never called SaveMixerSettings,
-- so their changes were only written when something else did).
function TrackMixerSettingsChanges()
 local shadow = mixer_state.settings_shadow
 local fresh = shadow == nil
 if fresh then
  shadow = {}
  mixer_state.settings_shadow = shadow
 end
 local changed = false
 for k, v in pairs(settings) do
  if type(k) == "string" and k:sub(1, 13) == "simple_mixer_" then
   local t = type(v)
   if t ~= "table" and t ~= "function" then
    if not fresh and shadow[k] ~= v then changed = true end
    shadow[k] = v
   end
  end
 end
 if changed then SaveMixerSettings() end
end

-- ---------------------------------------------------------------- window

function DrawSettingsWindow()
 if not settings.simple_mixer_settings_popup_open then
  mixer_state.settings_shadow = nil
  return
 end
 local S = MixerSettingsUI

 if mixer_state.select_settings_tab then
  local p = MIXER_SETTINGS_JUMP[tostring(mixer_state.select_settings_tab):lower()]
  if p then mixer_state.settings_page = p end
  mixer_state.select_settings_tab = nil
 end
 mixer_state.settings_page = mixer_state.settings_page or 1

 if not font_settings_ui then
  font_settings_ui = r.ImGui_CreateFont('Arial', 0)
  r.ImGui_Attach(ctx, font_settings_ui)
 end

 S.refresh()
 local sui_cols, sui_vars = S.push(ctx)
 S.next_window_size(ctx)
 local settings_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
 local visible, open = r.ImGui_Begin(ctx, "TK Mixer Settings" .. (MIXER_INSTANCE.name ~= "" and " - " .. MIXER_INSTANCE.name or "") .. MIXER_INSTANCE.window_suffix, true, settings_flags)
 if visible then
  r.ImGui_PushFont(ctx, font_settings_ui, 13)
  -- the frame is drawn edge to edge; pages, popups and child windows get normal padding
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 8, 8)
  S.remember_size(ctx)

  local focused = r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows())
  if focused and (r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Ctrl()) ~= 0
   and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_F(), false) then
   S.focus_search = true
  end
  local search_before = S.search or ""
  local close_clicked, search = S.title_row(ctx, {
   name = "MIXER" .. (MIXER_INSTANCE.name ~= "" and " - " .. MIXER_INSTANCE.name:upper() or ""),
   version = script_version,
   search = S.search,
   focus_search = S.focus_search,
  })
  S.focus_search = nil
  S.search = search
  if close_clicked then open = false end

  -- Escape in this window: clears the search, else closes this window
  -- (and never the mixer behind it)
  if focused and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape(), false) then
   mixer_state.settings_took_escape = true
   -- a combo or menu that was open last frame takes this Escape itself
   if search_before ~= "" then
    S.search = ""
   elseif not mixer_state.settings_popup_last then
    open = false
   end
  end

  -- search index: read once from this script's own source, the first time
  -- something is typed in the search field
  if (S.search or "") ~= "" and not S.index then
   S.index = {}
   local f = io.open(script_path .. "TK_Mixer.lua", "r")
   if f then
    local ok, index = pcall(S.build_index, f:read("*a"))
    f:close()
    if ok and index then S.index = index end
   end
  end

  -- page list on the left, the page on the right, footer below both
  local body_h = -S.footer_height(ctx)
  if S.begin_area(ctx, "##settings_nav", 170, body_h, 8, 8, "base") then
   local picked = S.nav(ctx, MIXER_SETTINGS_PAGES, {
    selected = mixer_state.settings_page,
    filter = S.search or "",
    index = S.index,
   })
   if picked then mixer_state.settings_page = picked end
   r.ImGui_EndChild(ctx)
  end
  r.ImGui_SameLine(ctx, 0, 0)

  S.begin_page(mixer_state.settings_page)
  if S.begin_area(ctx, "##settings_page", 0, body_h, 14, 10) then
   DrawMixerSettingsPage(mixer_state.settings_page)
   S.apply_flash_scroll(ctx)
   r.ImGui_EndChild(ctx)
  end
  S.end_page()

  S.begin_footer(ctx)
  DrawMixerSettingsFooter()
  S.end_footer(ctx)

  TrackMixerSettingsChanges()
  mixer_state.settings_popup_last = r.ImGui_IsPopupOpen(ctx, "", (r.ImGui_PopupFlags_AnyPopupId and r.ImGui_PopupFlags_AnyPopupId() or 1024) | (r.ImGui_PopupFlags_AnyPopupLevel and r.ImGui_PopupFlags_AnyPopupLevel() or 2048))

  r.ImGui_PopStyleVar(ctx) -- WindowPadding for the content
  r.ImGui_PopFont(ctx)
  r.ImGui_End(ctx)
 end
 S.pop(ctx, sui_cols, sui_vars)
 if not open then
  settings.simple_mixer_settings_popup_open = false
  mixer_state.settings_shadow = nil
 end
end

function DrawMixerCables(ctx)
 local rects = mixer_state.strip_rects
 if not rects then return end
 if r.ImGui_IsPopupOpen(ctx, "", (r.ImGui_PopupFlags_AnyPopupId and r.ImGui_PopupFlags_AnyPopupId() or 1024) | (r.ImGui_PopupFlags_AnyPopupLevel and r.ImGui_PopupFlags_AnyPopupLevel() or 2048)) then return end
 local anchors = mixer_state.cable_anchors or {}
 local thickness = settings.simple_mixer_cables_thickness or 2.5
 local alpha = settings.simple_mixer_cables_alpha or 0.75
 if alpha < 0.05 then return end
 local curve_amount = settings.simple_mixer_cables_curve_amount or 0.55
 local use_dest_color = settings.simple_mixer_cables_use_dest_color == true
 local glow = settings.simple_mixer_cables_glow ~= false
 local draw_list = r.ImGui_GetForegroundDrawList(ctx)
 local clip = mixer_state.cables_clip_rect
 local clip_narrow_x1 = clip and clip.x1 or nil
 local clip_narrow_x2 = clip and clip.x2 or nil
 local clip_wide_x1 = clip and (clip.x1_wide or clip.x1) or nil
 local clip_wide_x2 = clip and (clip.x2_wide or clip.x2) or nil

 local _color_cache = {}
 local function track_color_u32(track, fallback_alpha)
  local base = _color_cache[track]
  if not base then
   local c = r.GetTrackColor(track)
   if c == 0 then
    base = { 0.5, 0.7, 1.0 }
   else
    local cr, cg, cb = r.ColorFromNative(c)
    base = { cr/255, cg/255, cb/255 }
   end
   _color_cache[track] = base
  end
  return r.ImGui_ColorConvertDouble4ToU32(base[1], base[2], base[3], fallback_alpha)
 end

 local function get_anchor(key)
  local a = anchors[key]
  if a then return a.x, a.y end
  return nil, nil
 end

 local function in_clip(x, y)
  if not clip then return true end
  return x >= clip.x1 and x <= clip.x2 and y >= clip.y1 and y <= clip.y2
 end

 local function anchor_visible(ax, ay)
  return true
 end

 local proj_state = r.GetProjectStateChangeCount(0)
 local inv = mixer_state.scan_invalidate_counter or 0
 local cables_sig = proj_state .. "|" .. inv
 local pair_cache = mixer_state.cable_pairs_cache
 if not pair_cache or pair_cache.sig ~= cables_sig then
  pair_cache = { sig = cables_sig, by_src = {} }
  mixer_state.cable_pairs_cache = pair_cache
 end
 local pairs_by_src = pair_cache.by_src
 local master_track = r.GetMasterTrack(0)

 local now = r.time_precise()
 local disco_until = mixer_state.disco_until or 0
 local disco = disco_until > now
 local mouse_dbl = r.ImGui_IsMouseDoubleClicked(ctx, 0)
 local mx, my
 if mouse_dbl then mx, my = r.ImGui_GetMousePos(ctx) end

 local function disco_color(seed, a)
  local hue = ((now * 1.2) + (seed * 0.013)) % 1.0
  local cr, cg, cb = r.ImGui_ColorConvertHSVtoRGB(hue, 0.95, 1.0)
  return r.ImGui_ColorConvertDouble4ToU32(cr, cg, cb, a)
 end

 local sum_y, count_y = 0, 0
 for _, a in pairs(anchors) do
  if not a.offscreen then sum_y = sum_y + a.y; count_y = count_y + 1 end
 end
 if count_y > 0 then
  local fallback_y = sum_y / count_y
  for _, a in pairs(anchors) do
   if a.offscreen then a.y = fallback_y end
  end
 end

 local seen = {}
 local selected_only = settings.simple_mixer_cables_selected_only == true
 for guid, anchor in pairs(anchors) do
  local src_track = anchor.track
    if src_track and r.ValidatePtr2(0, src_track, "MediaTrack*") and not anchor.is_master and guid ~= "__master__" then
   local sx, sy = anchor.x, anchor.y
   if sx and anchor_visible(sx, sy) then
    local cached_pairs = pairs_by_src[guid]
    if not cached_pairs then
     cached_pairs = {}
     local send_count = r.GetTrackNumSends(src_track, 0)
     for i = 0, send_count - 1 do
      local dst_track = r.GetTrackSendInfo_Value(src_track, 0, i, "P_DESTTRACK")
      if dst_track and dst_track ~= src_track and r.ValidatePtr2(0, dst_track, "MediaTrack*") then
       local dst_is_master = master_track == dst_track
       local dst_key = dst_is_master and "__master__" or r.GetTrackGUID(dst_track)
       cached_pairs[#cached_pairs + 1] = { send_idx = i, dst_track = dst_track, dst_key = dst_key }
      end
     end
     pairs_by_src[guid] = cached_pairs
    end
    for _, pair in ipairs(cached_pairs) do
     local dst_track = pair.dst_track
     local dst_key = pair.dst_key
     local i = pair.send_idx
     if r.ValidatePtr2(0, dst_track, "MediaTrack*") then
      local dx, dy = get_anchor(dst_key)
      if dx and anchor_visible(dx, dy) then
       local pair_key = guid .. "->" .. dst_key
       if not seen[pair_key] then
        seen[pair_key] = true
        local skip_cable = false
        if selected_only then
         local src_sel = r.IsTrackSelected(src_track)
         local dst_sel = r.IsTrackSelected(dst_track)
         if not (src_sel or dst_sel) then skip_cable = true end
        end
        if not skip_cable then
        local muted = r.GetTrackSendInfo_Value(src_track, 0, i, "B_MUTE") == 1
        local color_track = use_dest_color and dst_track or src_track
        local cable_alpha = alpha * (muted and 0.35 or 1.0)
        if cable_alpha > 1 then cable_alpha = 1 end
        local seed = (sx or 0) + (dx or 0) * 0.7
        local color = disco and disco_color(seed, cable_alpha) or track_color_u32(color_track, cable_alpha)

        local dist = math.abs(dx - sx)
        local dip = math.max(24, dist * curve_amount)
        if dip > 220 then dip = 220 end
        local c1x = sx
        local c1y = sy + dip
        local c2x = dx
        local c2y = dy + dip

        local rps = mixer_state.right_pinned_set or {}
        local lps = mixer_state.left_pinned_set or {}
        local needs_wide_right = clip_narrow_x2 and clip_wide_x2 and clip_wide_x2 > clip_narrow_x2 and (rps[guid] or rps[dst_key])
        local needs_wide_left = clip_narrow_x1 and clip_wide_x1 and clip_wide_x1 < clip_narrow_x1 and (lps[guid] or lps[dst_key])
        local needs_wide = needs_wide_right or needs_wide_left
        local pushed_clip = false
        if clip then
         local cx1 = needs_wide_left and clip_wide_x1 or clip_narrow_x1
         local cx2 = needs_wide_right and clip_wide_x2 or clip_narrow_x2
         r.ImGui_DrawList_PushClipRect(draw_list, cx1, clip.y1, cx2, clip.y2, 0)
         pushed_clip = true
        end

        if glow then
         local glow_alpha = cable_alpha * 0.35
         if glow_alpha > 1 then glow_alpha = 1 end
         local glow_color = disco and disco_color(seed + 13, glow_alpha) or track_color_u32(color_track, glow_alpha)
         r.ImGui_DrawList_AddBezierCubic(draw_list, sx, sy, c1x, c1y, c2x, c2y, dx, dy, glow_color, thickness * 2.6, 32)
        end
        r.ImGui_DrawList_AddBezierCubic(draw_list, sx, sy, c1x, c1y, c2x, c2y, dx, dy, color, thickness, 32)

        local plug_alpha = math.min(1, cable_alpha + 0.15)
        local plug_color = disco and disco_color(seed + 27, plug_alpha) or track_color_u32(color_track, plug_alpha)
        local outline_color = r.ImGui_ColorConvertDouble4ToU32(0, 0, 0, math.min(1, cable_alpha + 0.2))

        local out_size = thickness * 1.8
        local effective_x1 = needs_wide_left and clip_wide_x1 or clip_narrow_x1
        local effective_x2 = needs_wide_right and clip_wide_x2 or clip_narrow_x2
        local function in_eff(x, y)
         if not clip then return true end
         return x >= effective_x1 and x <= effective_x2 and y >= clip.y1 and y <= clip.y2
        end
        local src_visible = in_eff(sx, sy)
        local dst_visible = in_eff(dx, dy)
        if src_visible then
         r.ImGui_DrawList_AddRectFilled(draw_list, sx - out_size, sy - out_size, sx + out_size, sy + out_size, plug_color, 1)
         r.ImGui_DrawList_AddRect(draw_list, sx - out_size, sy - out_size, sx + out_size, sy + out_size, outline_color, 1, 0, 1)
        end

        local arrow_size = thickness * 2.4
        if dst_visible then
         r.ImGui_DrawList_AddTriangleFilled(draw_list, dx - arrow_size, dy + arrow_size, dx + arrow_size, dy + arrow_size, dx, dy, plug_color)
         r.ImGui_DrawList_AddTriangle(draw_list, dx - arrow_size, dy + arrow_size, dx + arrow_size, dy + arrow_size, dx, dy, outline_color, 1)
        end

        if mouse_dbl and not disco and mx and my then
         local hit_src = src_visible and mx >= sx - out_size - 2 and mx <= sx + out_size + 2 and my >= sy - out_size - 2 and my <= sy + out_size + 2
         local hit_dst = dst_visible and mx >= dx - arrow_size - 2 and mx <= dx + arrow_size + 2 and my >= dy - 2 and my <= dy + arrow_size + 2
         if hit_src or hit_dst then
          mixer_state.disco_until = now + 5.0
          disco = true
         end
        end

        if settings.simple_mixer_cables_flow and not muted then
         local cycle = 1.6
         local t = (r.time_precise() % cycle) / cycle
         local u = 1 - t
         local b0 = u*u*u; local b1 = 3*u*u*t; local b2 = 3*u*t*t; local b3 = t*t*t
         local fx = b0*sx + b1*c1x + b2*c2x + b3*dx
         local fy = b0*sy + b1*c1y + b2*c2y + b3*dy
         local dot_color = disco and disco_color(seed + 41, math.min(1, cable_alpha + 0.25)) or track_color_u32(color_track, math.min(1, cable_alpha + 0.25))
         r.ImGui_DrawList_AddCircleFilled(draw_list, fx, fy, thickness * 1.4, dot_color, 12)
        end
        if pushed_clip then r.ImGui_DrawList_PopClipRect(draw_list) end
        end
       end
      end
     end
    end
   end
  end
 end
end

function OpenAddFXBrowserForRack(track)
 local target = settings.simple_mixer_rack_add_fx_target or "tk_fx_browser"
 if track and r.ValidatePtr(track, "MediaTrack*") then
  r.SetOnlyTrackSelected(track)
 end
 if target == "plugin_browser" then
  local script_rel = "/Scripts/TK Scripts/TK Workbench/Module Actions/TK_Workbench_Open_Plugin_Browser.lua"
  local script_path_full = r.GetResourcePath() .. script_rel
  if not r.file_exists(script_path_full) then
   MixerNotify("TK Workbench is not installed. Install it via ReaPack to use its Plugin Browser here.", "warn", "Not found:\n" .. script_path_full)
   return
  end
  if r.AddRemoveReaScript then
   local cmd_id = r.AddRemoveReaScript(true, 0, script_path_full, true)
   if cmd_id and cmd_id ~= 0 then
    r.Main_OnCommand(cmd_id, 0)
    return
   end
  end
  MixerNotify("Could not start the Workbench Plugin Browser. Start it once from the Actions list.", "warn")
  return
 end
 if target == "native" then
  r.Main_OnCommand(40271, 0)
  return
 end
 local section = (target == "tk_fx_browser_mini") and "TK_FX_BROWSER_MINI" or "TK_FX_BROWSER"
 local script_rel = (target == "tk_fx_browser_mini") and "/Scripts/TK Scripts/FX/TK_FX_BROWSER Mini.lua" or "/Scripts/TK Scripts/FX/TK_FX_BROWSER.lua"
 local nice_name = (target == "tk_fx_browser_mini") and "TK FX BROWSER Mini" or "TK FX BROWSER"
 local running_flag = r.GetExtState(section, "running") == "true"
 local hb = tonumber(r.GetExtState(section, "heartbeat")) or 0
 local alive = running_flag and (r.time_precise() - hb < 2.0)
 if alive then
  local vis = r.GetExtState(section, "visibility")
  if vis == "hidden" then
   r.SetExtState(section, "visibility", "visible", true)
  else
   r.SetExtState(section, "visibility", "hidden", true)
  end
  return
 end
 if running_flag and not alive then
  r.SetExtState(section, "running", "false", true)
 end
 local script_path_full = r.GetResourcePath() .. script_rel
 if not r.file_exists(script_path_full) then
  MixerNotify(nice_name .. " is not installed. Install it via ReaPack, or choose another browser in Settings > Instrument Rack.", "warn", "Not found:\n" .. script_path_full)
  return
 end
 if r.AddRemoveReaScript then
  local cmd_id = r.AddRemoveReaScript(true, 0, script_path_full, true)
  if cmd_id and cmd_id ~= 0 then
   r.SetExtState(section, "visibility", "visible", true)
   r.Main_OnCommand(cmd_id, 0)
   return
  end
 end
 MixerNotify("Could not start " .. nice_name .. ". Start it once from the Actions list.", "warn")
end

external_drag_state = external_drag_state or { payload = nil, mouse_down = false, mouse_released = false }

function UpdateExternalDragState(ctx)
 local st = external_drag_state
 local drag = r.GetExtState("TKFXB", "drag_fx") or ""
 local mouse_down = r.ImGui_IsMouseDown(ctx, r.ImGui_MouseButton_Left())
 st.mouse_released = st.mouse_down and not mouse_down
 st.mouse_down = mouse_down
 if drag ~= "" and (st.prev_drag == nil or st.prev_drag == "") then
  if r.GetExtState("TKFXB", "drag_consumed") == "1" then r.DeleteExtState("TKFXB", "drag_consumed", false) end
  if r.HasExtState("TKMIX", "rack_target") then r.DeleteExtState("TKMIX", "rack_target", false) end
 end
 st.prev_drag = drag
 if drag ~= "" then
  st.payload = drag
 elseif not mouse_down and not st.mouse_released then
  if st.payload and r.HasExtState("TKMIX", "rack_target") then r.DeleteExtState("TKMIX", "rack_target", false) end
  st.payload = nil
 end
end

function GetExternalDragActive()
 return external_drag_state.payload ~= nil and external_drag_state.payload ~= ""
end

function MouseInRect(ctx, x, y, w, h)
 local mx, my
 if r.GetMousePosition and r.ImGui_PointConvertNative then
  local sx, sy = r.GetMousePosition()
  mx, my = r.ImGui_PointConvertNative(ctx, sx, sy)
 else
  mx, my = r.ImGui_GetMousePos(ctx)
 end
 return mx >= x and mx <= x + w and my >= y and my <= y + h
end

function ParseExternalDragPlugins()
 local payload = external_drag_state.payload
 if not payload or payload == "" then return nil end
 local plugins = {}
 for name in payload:gmatch("([^\r\n]+)") do
  name = name:gsub("^%s+", ""):gsub("%s+$", "")
  if name ~= "" then plugins[#plugins + 1] = name end
 end
 if #plugins == 0 then return nil end
 return plugins
end

function HandleExternalPluginDrop(track, insert_index, hovered)
 if not hovered then return false end
 if not GetExternalDragActive() then return false end
 if not track or not r.ValidatePtr(track, "MediaTrack*") then return false end
 local guid = r.GetTrackGUID(track)
 if not guid or guid == "" then return false end
 if not external_drag_state.mouse_released then
  r.SetExtState("TKMIX", "rack_target", guid .. "|" .. tostring(insert_index or -1), false)
  return false
 end
 if r.GetExtState("TKFXB", "drag_consumed") == "1" then return false end
 if not r.HasExtState("TKMIX", "rack_target") then return false end
 local plugins = ParseExternalDragPlugins()
 if not plugins or #plugins == 0 then return false end
 local insert_pos = tonumber(insert_index or -1)
 r.Undo_BeginBlock()
 for idx, plugin_name in ipairs(plugins) do
  local pos = (insert_pos and insert_pos >= 0) and (-1000 - (insert_pos + idx - 1)) or -1
  r.TrackFX_AddByName(track, plugin_name, false, pos)
 end
 r.Undo_EndBlock("Add FX from browser", -1)
 r.SetExtState("TKFXB", "drag_consumed", "1", false)
 r.DeleteExtState("TKFXB", "drag_fx", false)
 r.DeleteExtState("TKMIX", "rack_target", false)
 external_drag_state.payload = nil
 return true
end

function SyncInstrumentRackShimTheme(shim, force)
 local file = io.open(shim.wb_config_path, "r")
 if not file then return end
 local content = file:read("*a")
 file:close()
 if not content or content == "" then return end
 if not force and content == shim.wb_last_raw then return end
 shim.wb_last_raw = content
 local ok, wb = pcall(shim.json.decode, content)
 if not ok or type(wb) ~= "table" then return end
 local s = shim.app.settings
 if wb.theme_preset ~= nil then s.theme_preset = wb.theme_preset end
 if wb.custom_themes ~= nil then s.custom_themes = wb.custom_themes end
 if wb.ui_scale ~= nil then s.ui_scale = wb.ui_scale end
end

function EnsureInstrumentRackShim(ctx)
 local shim = mixer_state.ir_shim
 if shim and shim.loaded then return shim end
 shim = shim or {}
 mixer_state.ir_shim = shim
 shim.loaded = true
 local wb_path = r.GetResourcePath() .. os_separator .. "Scripts" .. os_separator .. "TK Scripts" .. os_separator .. "TK Workbench" .. os_separator
 local module_file = wb_path .. "modules" .. os_separator .. "instrument_rack.lua"
 if not (r.file_exists and r.file_exists(module_file)) then shim.missing = true; return shim end
 package.path = wb_path .. "?.lua;" .. wb_path .. "?" .. os_separator .. "init.lua;" .. package.path
 local ok_mod, mod = pcall(require, "modules.instrument_rack")
 if not ok_mod then shim.error = tostring(mod); return shim end
 local ok_dep, dep = pcall(function()
  return {
   Settings = require("core.settings"),
   Theme = require("core.theme"),
   UIScale = require("core.ui_scale"),
   json = require("core.json"),
  }
 end)
 if not ok_dep then shim.error = tostring(dep); return shim end
 local config_path = wb_path .. "config_instrument_rack_mixer.json"
 local settings = dep.Settings.load(config_path)
 settings.instrument_rack = settings.instrument_rack or {}
 shim.Settings = dep.Settings
 shim.Theme = dep.Theme
 shim.UIScale = dep.UIScale
 shim.json = dep.json
 shim.config_path = config_path
 shim.wb_config_path = wb_path .. "config.json"
 shim.wb_last_raw = nil
 shim.sync_next = 0
 local app = {
  ctx = ctx,
  script_name = "TK Mixer Instrument Rack",
  script_path = wb_path,
  config_path = config_path,
  settings = settings,
  selection = {},
  modules_by_id = {},
  cache = {},
  status = "Ready",
  close_requested = false,
 }
 app.save_settings = function() shim.Settings.save(config_path, app.settings) end
 shim.app = app
 shim.module = mod
 SyncInstrumentRackShimTheme(shim, true)
 if mod.init then pcall(mod.init, app) end
 return shim
end

function DrawInstrumentRackShim(ctx, width, height)
 local shim = EnsureInstrumentRackShim(ctx)
 if shim.missing then
  r.ImGui_TextColored(ctx, 0xFFCC66FF, "TK Workbench is not installed")
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFFFFFFF)
  r.ImGui_TextWrapped(ctx, "The Instrument Rack panel is powered by the TK Workbench module. Install TK Workbench (via ReaPack) to use it here.")
  r.ImGui_PopStyleColor(ctx)
  return
 end
 if shim.error then
  r.ImGui_TextColored(ctx, 0xFF6666FF, "Instrument Rack unavailable:")
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFFFFFFF)
  r.ImGui_TextWrapped(ctx, shim.error)
  r.ImGui_PopStyleColor(ctx)
  return
 end
 local app = shim.app
 app.ctx = ctx
 local now = r.time_precise()
 if now >= shim.sync_next then
  shim.sync_next = now + 0.5
  SyncInstrumentRackShimTheme(shim, false)
 end
 shim.UIScale.set(app.settings.ui_scale or 1.0)
 if (app.settings.theme_preset or "Graphite") ~= shim.Theme.current_preset then
  app.settings.theme_preset = shim.Theme.set_preset(app.settings.theme_preset or "Graphite", app.settings.custom_themes)
 end
 local theme_stack = shim.Theme.push(ctx)
 local ok, err = pcall(shim.module.draw, app)
 if shim.Theme.pop then shim.Theme.pop(ctx, theme_stack) end
 if not ok then
  r.ImGui_TextColored(ctx, 0xFF6666FF, "Instrument Rack draw error:")
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), 0xFFFFFFFF)
  r.ImGui_TextWrapped(ctx, tostring(err))
  r.ImGui_PopStyleColor(ctx)
 end
end

function DrawMasterFaderChannel(mixer_ctx, track_width, base_slider_height, avail_height)
 local master = r.GetMasterTrack(0)
 if not master then return end
 local sx, sy = r.ImGui_GetCursorScreenPos(mixer_ctx)
 DrawMixerChannel(mixer_ctx, master, "MASTER", 0, track_width, base_slider_height, true, false, true, nil)
 if settings.simple_mixer_track_separator_enabled then
  local dl = r.ImGui_GetForegroundDrawList(mixer_ctx)
  local sc = GetSeparatorColorForTrack(master, settings.simple_mixer_track_separator_color)
  local sth = settings.simple_mixer_track_separator_thickness or 1.0
  r.ImGui_DrawList_AddLine(dl, sx - 1, sy, sx - 1, sy + avail_height, sc, sth)
  r.ImGui_DrawList_AddLine(dl, sx + track_width, sy, sx + track_width, sy + avail_height, sc, sth)
 end
end

function DrawSimpleMixerWindow()
 if not settings.simple_mixer_window_open then return end

 mixer_state.frame_counter = (mixer_state.frame_counter or 0) + 1
 EnsureSimpleMixerFont()
 mixer_state.fx_section_hovered = false
 MixerKnobWheelFrame(ctx)

 local window_flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_NoFocusOnAppearing()
 local mixer_ctx = ctx
 local close_requested = false

 local project_mixer_tracks = GetProjectMixerTracks()
 mixer_state.hidden_track_guids = GetProjectMixerHiddenTracks()

 do
  local proj_state = r.GetProjectStateChangeCount(0)
  local inv = mixer_state.scan_invalidate_counter or 0
  local now = r.time_precise()
  local last_state = mixer_state.last_auto_scan_state
  local last_inv = mixer_state.last_auto_scan_inv
  local last_time = mixer_state.last_auto_scan_time or 0
  local need_scan = (proj_state ~= last_state) or (inv ~= last_inv) or ((now - last_time) > 0.25)
  if need_scan then
   mixer_state.last_auto_scan_state = proj_state
   mixer_state.last_auto_scan_inv = inv
   mixer_state.last_auto_scan_time = now

   if settings.simple_mixer_auto_add_new_tracks and not settings.simple_mixer_auto_all then
    local existing_set = {}
    for _, g in ipairs(project_mixer_tracks) do existing_set[g] = true end
    local num_tracks = r.CountTracks(0)
    local added = false
    for i = 0, num_tracks - 1 do
     local track = r.GetTrack(0, i)
     local guid = r.GetTrackGUID(track)
     if not existing_set[guid] then
      table.insert(project_mixer_tracks, guid)
      existing_set[guid] = true
      added = true
     end
    end
    if added then SaveProjectMixerTracks(project_mixer_tracks) end
   end

   if settings.simple_mixer_auto_all then
    local visible_guids = {}
    local num_tracks = r.CountTracks(0)
    for i = 0, num_tracks - 1 do
     local track = r.GetTrack(0, i)
     local is_visible = r.GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1
     if is_visible then
      local guid = r.GetTrackGUID(track)
      local spacer = r.GetMediaTrackInfo_Value(track, "I_SPACER")
      if not mixer_state.hidden_track_guids[guid] or spacer > 0 then
       visible_guids[guid] = i
      end
     end
    end
    local existing_set = {}
    for _, g in ipairs(project_mixer_tracks) do existing_set[g] = true end
    local needs_update = false
    local new_tracks = {}
    for guid, idx in pairs(visible_guids) do
     if not existing_set[guid] then needs_update = true end
     table.insert(new_tracks, {guid = guid, idx = idx})
    end
    if #new_tracks ~= #project_mixer_tracks then needs_update = true end
    if needs_update then
     table.sort(new_tracks, function(a, b) return a.idx < b.idx end)
     project_mixer_tracks = {}
     for _, t in ipairs(new_tracks) do
      table.insert(project_mixer_tracks, t.guid)
     end
     SaveProjectMixerTracks(project_mixer_tracks)
    end
   end
  end
 end

 r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_WindowRounding(), 8)
 r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_FrameBorderSize(), 1)
 r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_WindowBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
 r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Border(), settings.simple_mixer_border_color or 0x444444FF)
 r.ImGui_SetNextWindowSize(mixer_ctx, settings.simple_mixer_window_width or 600, settings.simple_mixer_window_height or 700, r.ImGui_Cond_FirstUseEver())
 local sx = settings.simple_mixer_window_x
 local sy = settings.simple_mixer_window_y
 if sx and sy and sx > -1 and sy > -1 then
  r.ImGui_SetNextWindowPos(mixer_ctx, sx, sy, r.ImGui_Cond_FirstUseEver())
 end
 if mixer_state.pending_dock_id ~= nil and r.ImGui_SetNextWindowDockID then
  r.ImGui_SetNextWindowDockID(mixer_ctx, mixer_state.pending_dock_id, r.ImGui_Cond_Always())
  mixer_state.pending_dock_id = nil
 end
 local theme_cols = MixerThemeWindowPush(mixer_ctx)
 local visible, open = r.ImGui_Begin(mixer_ctx, "TK Mixer" .. (MIXER_INSTANCE.name ~= "" and " - " .. MIXER_INSTANCE.name or "") .. MIXER_INSTANCE.window_suffix, true, window_flags)
 mixer_state.popup_palette = true
 if visible then
  UpdateExternalDragState(mixer_ctx)
  local main_window_dock_id = 0
  if r.ImGui_GetWindowDockID then
   main_window_dock_id = r.ImGui_GetWindowDockID(mixer_ctx) or 0
   if main_window_dock_id < 0 and main_window_dock_id ~= settings.simple_mixer_last_dock_id then
    settings.simple_mixer_last_dock_id = main_window_dock_id
    SaveMixerSettings()
   end
  end
  local main_window_is_docked = main_window_dock_id ~= 0
  if font_simple_mixer then
   r.ImGui_PushFont(mixer_ctx, font_simple_mixer, settings.simple_mixer_font_size or 12)
  end
  local sidebar_collapsed = settings.simple_mixer_sidebar_collapsed
  if sidebar_collapsed == nil then sidebar_collapsed = true end
  local sidebar_autohide = settings.simple_mixer_sidebar_autohide == true
  if sidebar_autohide then
   sidebar_collapsed = not (mixer_state.sidebar_autohide_open == true)
  end
  local panel_width = 150
  local full_avail_width, full_avail_height = r.ImGui_GetContentRegionAvail(mixer_ctx)
  local sidebar_anchor_x, sidebar_anchor_y = r.ImGui_GetCursorScreenPos(mixer_ctx)
  local is_docked = main_window_is_docked

  r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
  r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_ScrollbarSize(), 4)
  r.ImGui_BeginGroup(mixer_ctx)
  if sidebar_collapsed then
   r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
   local strip_width = sidebar_autohide and 2 or 6
   if r.ImGui_BeginChild(mixer_ctx, "SidebarStrip", strip_width, full_avail_height, 0, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()) then
    local strip_dl = r.ImGui_GetWindowDrawList(mixer_ctx)
    local base_x, base_y = r.ImGui_GetCursorScreenPos(mixer_ctx)
    r.ImGui_InvisibleButton(mixer_ctx, "##sb_open_strip", strip_width, full_avail_height)
    local hovered = r.ImGui_IsItemHovered(mixer_ctx)
    if hovered then r.ImGui_SetTooltip(mixer_ctx, sidebar_autohide and "Sidebar\nHover: open\nRight-click: auto-hide options" or "Sidebar\nClick: open\nRight-click: auto-hide options") end
    if r.ImGui_IsItemClicked(mixer_ctx, 1) then
     r.ImGui_OpenPopup(mixer_ctx, "##sb_strip_menu")
    end
    if r.ImGui_IsItemClicked(mixer_ctx, 0) and not sidebar_autohide then
     settings.simple_mixer_sidebar_collapsed = false
     sidebar_collapsed = false
     SaveMixerSettings()
    end
    if r.ImGui_BeginPopup(mixer_ctx, "##sb_strip_menu") then
     local chg = r.ImGui_MenuItem(mixer_ctx, "Auto-hide sidebar", nil, sidebar_autohide)
     if chg then
      settings.simple_mixer_sidebar_autohide = not sidebar_autohide
      if not settings.simple_mixer_sidebar_autohide then
       mixer_state.sidebar_pinned = false
       mixer_state.sidebar_autohide_open = false
      end
      SaveMixerSettings()
     end
     r.ImGui_EndPopup(mixer_ctx)
    end
    local strip_pal = MixerSidebarColors()
    local strip_col = SidebarCol(hovered and MixerSettingsUI.mix(strip_pal.raised, strip_pal.accent, 0.7) or strip_pal.raised)
    r.ImGui_DrawList_AddRectFilled(strip_dl, base_x, base_y, base_x + strip_width, base_y + full_avail_height, strip_col)
    r.ImGui_EndChild(mixer_ctx)
   end
   r.ImGui_PopStyleVar(mixer_ctx)
  else
   if r.ImGui_BeginChild(mixer_ctx, "SidebarPanel", panel_width, full_avail_height, 0, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()) then
    local hdr_dl = r.ImGui_GetWindowDrawList(mixer_ctx)
    local pal = MixerSidebarColors()
    local rx, ry = r.ImGui_GetCursorScreenPos(mixer_ctx)
    local avail_w = (r.ImGui_GetContentRegionAvail(mixer_ctx))
    local ib = 20
    local expand_tip
    if sidebar_autohide then
     expand_tip = (mixer_state.sidebar_pinned and "Unpin the sidebar (it hides again)" or "Pin the sidebar open") .. "\nRight-click: auto-hide options"
    else
     expand_tip = "Hide the sidebar\nRight-click: auto-hide options"
    end
    local settings_open = settings.simple_mixer_settings_popup_open == true
    local icon_defs = {
     { key = "expand", x = rx, icon = sidebar_autohide and "pin" or "hide", on = sidebar_autohide and mixer_state.sidebar_pinned, tip = expand_tip },
     { key = "settings", x = rx + ib + 2, icon = "gear", on = settings_open, tip = settings_open and "Close the Settings window" or "Open the Settings window" },
     { key = "dock", x = rx + avail_w - ib * 2 - 2, icon = is_docked and "undock" or "dock", tip = is_docked and "Undock the mixer" or "Dock the mixer (in its last dock position)" },
     { key = "close", x = rx + avail_w - ib, icon = "close", tip = "Close the mixer" },
    }
    r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_FrameRounding(), 4)
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), 0)
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(pal.raised))
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonActive(), SidebarCol(MixerSettingsUI.mix(pal.raised, pal.accent, 0.4)))
    for _, d in ipairs(icon_defs) do
     r.ImGui_SetCursorScreenPos(mixer_ctx, d.x, ry)
     local clicked = r.ImGui_Button(mixer_ctx, "##sb_icon_" .. d.key, ib, ib)
     local hovered = r.ImGui_IsItemHovered(mixer_ctx)
     if hovered then r.ImGui_SetTooltip(mixer_ctx, d.tip) end
     if d.key == "expand" and r.ImGui_IsItemClicked(mixer_ctx, 1) then
      r.ImGui_OpenPopup(mixer_ctx, "##sb_expand_menu")
     end
     if clicked then
      if d.key == "expand" then
       if sidebar_autohide then
        mixer_state.sidebar_pinned = not mixer_state.sidebar_pinned
        if mixer_state.sidebar_pinned then
         mixer_state.sidebar_autohide_open = true
        end
       else
        settings.simple_mixer_sidebar_collapsed = true
        sidebar_collapsed = true
        SaveMixerSettings()
       end
      elseif d.key == "settings" then
       settings.simple_mixer_settings_popup_open = not settings.simple_mixer_settings_popup_open
      elseif d.key == "dock" then
       if is_docked then
        mixer_state.pending_dock_id = 0
       else
        local target = settings.simple_mixer_last_dock_id
        if type(target) ~= "number" or target >= 0 then target = -1 end
        mixer_state.pending_dock_id = target
       end
      elseif d.key == "close" then
       close_requested = true
      end
     end
     local col
     if d.key == "close" and hovered then col = pal.danger
     elseif d.on then col = pal.accent
     elseif hovered then col = pal.ink
     else col = pal.soft end
     DrawSidebarIcon(hdr_dl, d.icon, d.x + ib / 2, ry + ib / 2, SidebarCol(col), d.on)
    end
    r.ImGui_PopStyleColor(mixer_ctx, 3)
    r.ImGui_PopStyleVar(mixer_ctx)
    if r.ImGui_BeginPopup(mixer_ctx, "##sb_expand_menu") then
     local chg = r.ImGui_MenuItem(mixer_ctx, "Auto-hide sidebar", nil, sidebar_autohide)
     if chg then
      settings.simple_mixer_sidebar_autohide = not sidebar_autohide
      if not settings.simple_mixer_sidebar_autohide then
       mixer_state.sidebar_pinned = false
       mixer_state.sidebar_autohide_open = false
      end
      SaveMixerSettings()
     end
     r.ImGui_EndPopup(mixer_ctx)
    end
    r.ImGui_SetCursorScreenPos(mixer_ctx, rx, ry)
    r.ImGui_Dummy(mixer_ctx, 1, ib + 2)
    local sidebar_mode = settings.simple_mixer_sidebar_mode or "track"
    if sidebar_mode ~= "show" and sidebar_mode ~= "presets" then
     if sidebar_mode ~= "track" then settings.simple_mixer_sidebar_mode = "track" end
     sidebar_mode = "track"
    end
    do
     -- tabs in the Settings window look; each as wide as its name plus an equal share
     local pal = MixerSidebarColors()
     local mix = MixerSettingsUI.mix
     local tabs = {
      { "track", "Track", "Selected track, tracks in the mixer, cue bus" },
      { "show", "Show", "What the channels and the mixer show" },
      { "presets", "Presets", "Looks Preset, Project Snapshot\nand this project's settings" },
     }
     local gap = 2
     local avail = r.ImGui_GetContentRegionAvail(mixer_ctx)
     local text_total = 0
     for _, t in ipairs(tabs) do t.tw = r.ImGui_CalcTextSize(mixer_ctx, t[2]); text_total = text_total + t.tw end
     local extra = math.max(0, (avail - gap * (#tabs - 1) - text_total) / #tabs)
     local used = 0
     r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_FrameRounding(), 4)
     r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_FramePadding(), 2, 3)
     for i, t in ipairs(tabs) do
      if i > 1 then r.ImGui_SameLine(mixer_ctx, 0, gap) end
      local on = sidebar_mode == t[1]
      r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), SidebarCol(on and mix(pal.raised, pal.accent, 0.55) or pal.raised))
      r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), SidebarCol(mix(pal.raised, pal.accent, on and 0.65 or 0.25)))
      r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonActive(), SidebarCol(mix(pal.raised, pal.accent, 0.7)))
      r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Text(), SidebarCol(on and pal.ink or pal.text))
      local w = math.floor(t.tw + extra)
      if i == #tabs then w = math.max(1, math.floor(avail - used - gap * (#tabs - 1))) end
      used = used + w
      if r.ImGui_Button(mixer_ctx, t[2] .. "##mode", w, 20) then
       settings.simple_mixer_sidebar_mode = t[1]
       SaveMixerSettings()
      end
      r.ImGui_PopStyleColor(mixer_ctx, 4)
      if r.ImGui_IsItemHovered(mixer_ctx) then r.ImGui_SetTooltip(mixer_ctx, t[3]) end
     end
     r.ImGui_PopStyleVar(mixer_ctx, 2)
    end
    local content_w, content_h = r.ImGui_GetContentRegionAvail(mixer_ctx)
    PushSettingsTheme(mixer_ctx)
    if r.ImGui_BeginChild(mixer_ctx, "SidebarContent", content_w, content_h, 0, 0) then
     DrawMixerSidebar(mixer_ctx, content_w, project_mixer_tracks)
     r.ImGui_EndChild(mixer_ctx)
    end
    PopSettingsTheme(mixer_ctx)
    r.ImGui_EndChild(mixer_ctx)
   end
  end
  r.ImGui_EndGroup(mixer_ctx)
  r.ImGui_PopStyleVar(mixer_ctx)
  r.ImGui_PopStyleColor(mixer_ctx, 1)
  r.ImGui_SameLine(mixer_ctx, 0, 4)

  if sidebar_autohide then
   local mx, my = r.ImGui_GetMousePos(mixer_ctx)
   local top = sidebar_anchor_y - 2
   local bottom = sidebar_anchor_y + full_avail_height + 2
   local open_now = mixer_state.sidebar_autohide_open == true
   local keep
   if mixer_state.sidebar_pinned then
    keep = true
   else
    local right_edge
    if open_now then
     right_edge = sidebar_anchor_x + panel_width + 10
    else
     right_edge = sidebar_anchor_x + 8
    end
    keep = mx >= sidebar_anchor_x - 2 and mx <= right_edge and my >= top and my <= bottom
   end
   if open_now and not keep then
    if r.ImGui_IsAnyItemActive(mixer_ctx) then keep = true end
    if not keep and r.ImGui_PopupFlags_AnyPopupId then
     local ok, anyp = pcall(r.ImGui_IsPopupOpen, mixer_ctx, "", r.ImGui_PopupFlags_AnyPopupId())
     if ok and anyp then keep = true end
    end
   end
   mixer_state.sidebar_autohide_open = keep
  end

  if project_mixer_tracks and #project_mixer_tracks > 0 then
   if settings.simple_mixer_show_cables then
    mixer_state.strip_rects = {}
    mixer_state.cable_anchors = {}
   end
  local track_width = settings.simple_mixer_channel_width or settings.simple_mixer_track_width or 70
  local master_track_width = settings.simple_mixer_master_channel_width or track_width
   local avail_width, avail_height = r.ImGui_GetContentRegionAvail(mixer_ctx)
   local _, window_padding_y = r.ImGui_GetStyleVar(mixer_ctx, r.ImGui_StyleVar_WindowPadding())
   window_padding_y = window_padding_y or 8

   local slider_height, base_slider_height
   base_slider_height = avail_height
   if base_slider_height < 100 then base_slider_height = 100 end
   slider_height = base_slider_height

    local master_display_mode = settings.simple_mixer_master_display_mode or "inline"
    if master_display_mode ~= "inline" and master_display_mode ~= "separate" then
     master_display_mode = "inline"
     settings.simple_mixer_master_display_mode = "inline"
    end
    local show_master_inline = (settings.simple_mixer_show_master and master_display_mode == "inline")

   local pinned_tracks_data
   local pinned_spacers
   local right_pinned_data
   do
    local rpg = settings.simple_mixer_right_pinned_guids
    local rpg_str = ""
    if type(rpg) == "table" then
     for i = 1, #rpg do rpg_str = rpg_str .. (rpg[i] or "") .. "," end
    end
    local sig = (r.GetProjectStateChangeCount(0))
     .. "|" .. (mixer_state.scan_invalidate_counter or 0)
     .. "|" .. tostring(settings.simple_mixer_show_pinned_first and true or false)
     .. "|" .. #project_mixer_tracks
     .. "|" .. rpg_str
    local cache = mixer_state.pinned_data_cache
    if cache and cache.sig == sig then
     pinned_tracks_data = cache.pinned
     pinned_spacers = cache.spacers
     right_pinned_data = cache.right
    else
     pinned_tracks_data = {}
     pinned_spacers = {}
     if settings.simple_mixer_show_pinned_first then
      for _, track_guid in ipairs(project_mixer_tracks) do
       if type(track_guid) == "string" then
        local track = r.BR_GetMediaTrackByGUID(0, track_guid)
        if track then
         local is_tcp_pinned = r.GetMediaTrackInfo_Value(track, "B_TCPPIN") == 1
         local is_mcp_pinned = r.GetMediaTrackInfo_Value(track, "B_MCPPIN") == 1
         if (is_tcp_pinned or is_mcp_pinned) and not IsRightPinned(track_guid) then
          local track_num = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
          local spacer = r.GetMediaTrackInfo_Value(track, "I_SPACER")
          table.insert(pinned_tracks_data, {guid = track_guid, track = track, num = track_num})
          if spacer > 0 then
           table.insert(pinned_spacers, {track_num = track_num, spacer = spacer, track_guid = track_guid, track = track})
          end
         end
        end
       end
      end
      table.sort(pinned_tracks_data, function(a, b) return a.num < b.num end)
      table.sort(pinned_spacers, function(a, b) return a.track_num < b.track_num end)
     end

     right_pinned_data = {}
     if type(rpg) == "table" and #rpg > 0 then
      for _, track_guid in ipairs(project_mixer_tracks) do
       if type(track_guid) == "string" and IsRightPinned(track_guid) then
        local track = r.BR_GetMediaTrackByGUID(0, track_guid)
        if track then
         local track_num = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
         table.insert(right_pinned_data, {guid = track_guid, track = track, num = track_num})
        end
       end
      end
      table.sort(right_pinned_data, function(a, b) return a.num < b.num end)
     end
     mixer_state.pinned_data_cache = { sig = sig, pinned = pinned_tracks_data, spacers = pinned_spacers, right = right_pinned_data }
    end
   end

   local pinned_width = 0
   if #pinned_tracks_data > 0 then
    pinned_width = (#pinned_tracks_data * (track_width + 4)) + 4
   end
   local left_pinned_set = {}
   for _, pd in ipairs(pinned_tracks_data) do
    left_pinned_set[pd.guid] = true
   end
   mixer_state.left_pinned_set = left_pinned_set

   local right_pinned_set = {}
   for _, rd in ipairs(right_pinned_data) do
    right_pinned_set[rd.guid] = true
   end
   mixer_state.right_pinned_set = right_pinned_set
   local right_pinned_width = 0
   if #right_pinned_data > 0 then
    right_pinned_width = (#right_pinned_data * (track_width + 4)) + 4
    local hide_all = settings.simple_mixer_hide_all_dividers
    local spacer_style = settings.simple_mixer_spacer_style or "line"
    local div_w_track = settings.simple_mixer_divider_width or 20
    for ri, rd in ipairs(right_pinned_data) do
     if ri > 1 then
      local sp = r.GetMediaTrackInfo_Value(rd.track, "I_SPACER") or 0
      local hidden = mixer_state.hidden_dividers[rd.guid] or hide_all
      if sp > 0 and not hidden then
       local sw = (spacer_style == "track") and div_w_track or math.max(4, math.min(sp / 4, 20))
       right_pinned_width = right_pinned_width + sw + 4
      end
     end
    end
   end

     if show_master_inline and settings.simple_mixer_master_position == "left" then
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
        if r.ImGui_BeginChild(mixer_ctx, "MasterFaderLeft", master_track_width + 4, avail_height, 0, r.ImGui_WindowFlags_NoScrollbar()) then
          DrawMasterFaderChannel(mixer_ctx, master_track_width, base_slider_height, avail_height)
     r.ImGui_EndChild(mixer_ctx)
    end
    r.ImGui_PopStyleColor(mixer_ctx, 1)
    r.ImGui_SameLine(mixer_ctx, 0, 4)
   end

   if #pinned_tracks_data > 0 then
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
    if r.ImGui_BeginChild(mixer_ctx, "PinnedTracks", pinned_width, avail_height, 0, r.ImGui_WindowFlags_NoScrollbar()) then
     for pidx, pdata in ipairs(pinned_tracks_data) do
      local _, ptrack_name = r.GetTrackName(pdata.track)
      local show_handle = settings.simple_mixer_show_fx_slots
      local psx, psy = r.ImGui_GetCursorScreenPos(mixer_ctx)
      DrawMixerChannel(mixer_ctx, pdata.track, ptrack_name, 1000 + pidx, track_width, base_slider_height, false, true, show_handle, nil)
      if settings.simple_mixer_track_separator_enabled then
       local dl = r.ImGui_GetForegroundDrawList(mixer_ctx)
       local sc = GetSeparatorColorForTrack(pdata.track, settings.simple_mixer_track_separator_color)
       local sth = settings.simple_mixer_track_separator_thickness or 1.0
       r.ImGui_DrawList_AddLine(dl, psx - 1, psy, psx - 1, psy + avail_height, sc, sth)
       r.ImGui_DrawList_AddLine(dl, psx + track_width, psy, psx + track_width, psy + avail_height, sc, sth)
      end
      if pidx < #pinned_tracks_data then
       r.ImGui_SameLine(mixer_ctx, 0, 4)
      end
     end
     r.ImGui_EndChild(mixer_ctx)
    end
    r.ImGui_PopStyleColor(mixer_ctx, 1)
    r.ImGui_SameLine(mixer_ctx, 0, 4)
   end

    local master_right_width = (show_master_inline and settings.simple_mixer_master_position == "right") and (master_track_width + 8) or 0
    local master_left_width = (show_master_inline and settings.simple_mixer_master_position == "left") and (master_track_width + 8) or 0
   local rack_actual_width = settings.simple_mixer_rack_body_collapsed and 14 or (settings.simple_mixer_rack_width or 220)
   local rack_width = (settings.simple_mixer_show_rack and rack_actual_width + 4) or 0
   local right_pinned_gap = (#right_pinned_data > 0) and 3 or 0
   local child_width = avail_width - master_right_width - master_left_width - rack_width - (pinned_width > 0 and pinned_width or 0) - (right_pinned_width > 0 and right_pinned_width or 0) - right_pinned_gap
   if child_width < 100 then child_width = 100 end
    local mixer_tracks_draw_height = avail_height
    if settings.simple_mixer_show_hscrollbar then
     local scrollbar_size = r.ImGui_GetStyleVar(mixer_ctx, r.ImGui_StyleVar_ScrollbarSize())
     mixer_tracks_draw_height = math.max(60, avail_height - (scrollbar_size or 14) - 2)
    end
    local mixer_tracks_flags = r.ImGui_WindowFlags_NoScrollWithMouse()
    if settings.simple_mixer_show_hscrollbar then
     mixer_tracks_flags = mixer_tracks_flags | r.ImGui_WindowFlags_HorizontalScrollbar()
    else
     mixer_tracks_flags = mixer_tracks_flags | r.ImGui_WindowFlags_NoScrollbar()
    end
    if r.ImGui_BeginChild(mixer_ctx, "MixerTracks", child_width, avail_height, r.ImGui_ChildFlags_None(), mixer_tracks_flags) then
    do
     local _wx, _wy = r.ImGui_GetWindowPos(mixer_ctx)
     local _ww, _wh = r.ImGui_GetWindowSize(mixer_ctx)
     mixer_state.cables_clip_rect = {
      x1 = _wx, y1 = _wy,
      x2 = _wx + _ww,
      x1_wide = _wx - (pinned_width or 0),
      x2_wide = _wx + _ww + (right_pinned_width or 0),
      y2 = _wy + _wh,
     }
    end
    local mixer_tracks_hovered = r.ImGui_IsWindowHovered(mixer_ctx, r.ImGui_HoveredFlags_ChildWindows())
    local pending_wheel_y = r.ImGui_GetMouseWheel(mixer_ctx)
    local pending_delete = r.ImGui_IsKeyPressed(mixer_ctx, r.ImGui_Key_Delete())
    local pending_shift_held = r.ImGui_IsKeyDown(mixer_ctx, r.ImGui_Mod_Shift())

    local tracks_to_remove = {}
    local tracks_to_delete = {}
    local first_track_rendered = false

    local folder_groups = {}
    local folder_stack = {}
    local track_positions = {}
    local child_start_x, child_start_y = r.ImGui_GetCursorScreenPos(mixer_ctx)

    local function ToggleTracksAfterDivider(divider_track)
     if not divider_track then return end
     mixer_state.hidden_track_guids = mixer_state.hidden_track_guids or GetProjectMixerHiddenTracks()
     local divider_num = r.GetMediaTrackInfo_Value(divider_track, "IP_TRACKNUMBER")
     if not divider_num or divider_num < 1 then return end
     local divider_guid = r.GetTrackGUID(divider_track)
     local num_tracks = r.CountTracks(0)
     local range_guids = {}
     if divider_guid and divider_guid ~= "" then
      table.insert(range_guids, divider_guid)
     end
     for i = divider_num, num_tracks - 1 do
      local tr = r.GetTrack(0, i)
      if not tr then break end
      if r.GetMediaTrackInfo_Value(tr, "I_SPACER") > 0 then break end
      table.insert(range_guids, r.GetTrackGUID(tr))
     end
     if #range_guids == 0 then return end
     local visible = {}
     for _, guid in ipairs(project_mixer_tracks) do
      if not mixer_state.hidden_track_guids[guid] then
       visible[guid] = true
      end
     end
     local any_visible = false
     for _, guid in ipairs(range_guids) do
      if visible[guid] then any_visible = true break end
     end
     if any_visible then
      for _, guid in ipairs(range_guids) do
       visible[guid] = nil
       mixer_state.hidden_track_guids[guid] = true
      end
     else
      for _, guid in ipairs(range_guids) do
       visible[guid] = true
       mixer_state.hidden_track_guids[guid] = nil
      end
     end
     SaveProjectMixerHiddenTracks(mixer_state.hidden_track_guids)
     if settings.simple_mixer_auto_all then
      if any_visible then
       for i = #project_mixer_tracks, 1, -1 do
        local guid = project_mixer_tracks[i]
        if mixer_state.hidden_track_guids[guid] then
         local tr = r.BR_GetMediaTrackByGUID(0, guid)
         local spacer = tr and r.GetMediaTrackInfo_Value(tr, "I_SPACER") or 0
         if spacer <= 0 then
          table.remove(project_mixer_tracks, i)
         end
        end
       end
       SaveProjectMixerTracks(project_mixer_tracks)
      end
      return
     end
     local new_list = {}
     for i = 0, num_tracks - 1 do
      local tr = r.GetTrack(0, i)
      if tr then
       local guid = r.GetTrackGUID(tr)
       local spacer = r.GetMediaTrackInfo_Value(tr, "I_SPACER")
       if visible[guid] or (mixer_state.hidden_track_guids[guid] and spacer > 0) then
        table.insert(new_list, guid)
       end
      end
     end
     for i = #project_mixer_tracks, 1, -1 do
      table.remove(project_mixer_tracks, i)
     end
     for _, guid in ipairs(new_list) do
      table.insert(project_mixer_tracks, guid)
     end
     SaveProjectMixerTracks(project_mixer_tracks)
    end

    local sorted_tracks = {}
    for idx, track_guid in ipairs(project_mixer_tracks) do
     if type(track_guid) == "string" then
      local track = r.BR_GetMediaTrackByGUID(0, track_guid)
      if track then
       local track_num = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")
       local is_tcp_pinned = r.GetMediaTrackInfo_Value(track, "B_TCPPIN") == 1
       local is_mcp_pinned = r.GetMediaTrackInfo_Value(track, "B_MCPPIN") == 1
       local is_pinned = is_tcp_pinned or is_mcp_pinned
       local is_right_pinned = IsRightPinned(track_guid)
       if not (settings.simple_mixer_show_pinned_first and is_pinned) and not is_right_pinned then
        table.insert(sorted_tracks, {guid = track_guid, track = track, num = track_num, is_pinned = false})
       end
      end
     end
    end
    table.sort(sorted_tracks, function(a, b) return a.num < b.num end)

        if settings.simple_mixer_scroll_selected_track_into_view then
            local current_selection_signature = mixer_state.GetSelectedTrackSignature()
            if mixer_state.last_mixer_selection_signature and current_selection_signature == mixer_state.last_mixer_selection_signature then
                mixer_state.auto_scroll_selected_track_last_signature = current_selection_signature
                mixer_state.auto_scroll_selected_track_pending_guid = nil
            else
                mixer_state.last_mixer_selection_signature = nil
                mixer_state.auto_scroll_selected_track_pending_guid = nil
                local selected_track = r.GetSelectedTrack(0, 0)
                if selected_track and r.ValidatePtr(selected_track, "MediaTrack*") then
                    mixer_state.auto_scroll_selected_track_pending_guid = r.GetTrackGUID(selected_track)
                elseif mixer_state.last_clicked_track_idx ~= nil then
                    local clicked_track = r.GetTrack(0, mixer_state.last_clicked_track_idx)
                    if clicked_track and r.ValidatePtr(clicked_track, "MediaTrack*") and r.IsTrackSelected(clicked_track) then
                        mixer_state.auto_scroll_selected_track_pending_guid = r.GetTrackGUID(clicked_track)
                    end
                end
                if mixer_state.auto_scroll_selected_track_pending_guid then
                    local auto_scroll_signature = current_selection_signature .. "|" .. mixer_state.auto_scroll_selected_track_pending_guid
                    if mixer_state.auto_scroll_selected_track_last_signature ~= auto_scroll_signature then
                        mixer_state.auto_scroll_selected_track_last_signature = auto_scroll_signature
                    end
                end
                mixer_state.last_mixer_selection_signature = current_selection_signature
            end
        else
            mixer_state.auto_scroll_selected_track_last_signature = nil
            mixer_state.auto_scroll_selected_track_pending_guid = nil
        end

    if settings.simple_mixer_show_folder_groups then
     for idx, track_data in ipairs(sorted_tracks) do
      local track = track_data.track
      if track then
       local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
       if folder_depth == 1 then
        table.insert(folder_stack, {start_idx = idx, track = track})
       elseif folder_depth < 0 then
        for _ = 1, math.abs(folder_depth) do
         if #folder_stack > 0 then
          local folder_info = table.remove(folder_stack)
          folder_info.end_idx = idx
          table.insert(folder_groups, folder_info)
         end
        end
       end
      end
     end
     for _, folder_info in ipairs(folder_stack) do
      folder_info.end_idx = #sorted_tracks
      table.insert(folder_groups, folder_info)
     end
    end

    for idx, track_data in ipairs(sorted_tracks) do
     local track = track_data.track
     local track_guid = track_data.guid
     local _, track_name = r.GetTrackName(track)

     local current_parent = r.GetParentTrack(track)
     if current_parent then
      local parent_guid = r.GetTrackGUID(current_parent)
      if mixer_state.collapsed_folders[parent_guid] then
       goto continue_track_loop
      end
     end

     if not first_track_rendered then
      first_track_rendered = true
      local left_pad = settings.simple_mixer_left_padding or 0
      if left_pad > 0 then
       r.ImGui_Dummy(mixer_ctx, left_pad, 1)
       r.ImGui_SameLine(mixer_ctx, 0, 0)
      end
     else
      r.ImGui_SameLine(mixer_ctx)
     end

     local current_track_num = track_data.num

     for ps_idx, ps_data in ipairs(pinned_spacers) do
      if ps_data.track_num < current_track_num and not ps_data.rendered then
       ps_data.rendered = true
       local spacer_style = settings.simple_mixer_spacer_style or "line"
       local cx, cy = r.ImGui_GetCursorScreenPos(mixer_ctx)
       local dlist = r.ImGui_GetWindowDrawList(mixer_ctx)
    local divider_height = mixer_tracks_draw_height - window_padding_y + 10
       local bg_color = settings.simple_mixer_divider_custom_color or 0x444444FF
       local border_color = settings.simple_mixer_divider_border_custom_color or 0x888888FF
       local text_color = settings.simple_mixer_divider_text_custom_color or 0xFFFFFFFF
       local pinned_track_color = r.GetTrackColor(ps_data.track)
       if settings.simple_mixer_divider_use_track_color ~= false and pinned_track_color ~= 0 then
        local rv, gv, bv = r.ColorFromNative(pinned_track_color)
        bg_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 0.6)
        border_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
       end
       if settings.simple_mixer_divider_text_use_track_color ~= false and pinned_track_color ~= 0 then
        local rv, gv, bv = r.ColorFromNative(pinned_track_color)
        text_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
       end
       if spacer_style == "track" then
        local divider_width = settings.simple_mixer_divider_width or 20
        if settings.simple_mixer_divider_filled then
         r.ImGui_DrawList_AddRectFilled(dlist, cx + 1, cy + 1, cx + divider_width - 1, cy + divider_height - 1, bg_color, 2)
        end
        if settings.simple_mixer_divider_show_border ~= false then
         r.ImGui_DrawList_AddRect(dlist, cx + 1, cy + 1, cx + divider_width - 1, cy + divider_height - 1, border_color, 2, 0, 2)
        end
        local divider_cfg = GetDividerConfig(ps_data.track_guid)
        local divider_text = GetDividerDisplayText(divider_cfg)
        if divider_text ~= "" then
         local char_height = divider_cfg.size or settings.simple_mixer_font_size or 12
         local total_text_height = #divider_text * char_height
         local start_y = cy + (divider_height - total_text_height) / 2
         for i = 1, #divider_text do
          local char = divider_text:sub(i, i)
          local char_w = r.ImGui_CalcTextSize(mixer_ctx, char)
          local char_x = cx + (divider_width - char_w) / 2
          local char_y = start_y + (i - 1) * char_height
          r.ImGui_DrawList_AddTextEx(dlist, nil, char_height, char_x, char_y, text_color, char)
         end
        end
        r.ImGui_Dummy(mixer_ctx, divider_width, divider_height)
       else
        local spacer_width = math.min(ps_data.spacer / 4, 20)
        if spacer_width < 4 then spacer_width = 4 end
        r.ImGui_DrawList_AddRectFilled(dlist, cx, cy, cx + spacer_width, cy + divider_height, bg_color, 2)
        r.ImGui_Dummy(mixer_ctx, spacer_width, divider_height)
       end
       r.ImGui_SameLine(mixer_ctx)
      end
     end

     local track_spacer = r.GetMediaTrackInfo_Value(track, "I_SPACER")
     local divider_is_hidden = mixer_state.hidden_dividers[track_guid] or settings.simple_mixer_hide_all_dividers or false
     if track_spacer > 0 and first_track_rendered and not divider_is_hidden then
      local spacer_style = settings.simple_mixer_spacer_style or "line"
      local cx, cy = r.ImGui_GetCursorScreenPos(mixer_ctx)
      local dlist = r.ImGui_GetWindowDrawList(mixer_ctx)
    local divider_height = mixer_tracks_draw_height - window_padding_y + 10
      local bg_color = settings.simple_mixer_divider_custom_color or 0x444444FF
      local border_color = settings.simple_mixer_divider_border_custom_color or 0x888888FF
      local text_color = settings.simple_mixer_divider_text_custom_color or 0xFFFFFFFF
      local track_color = r.GetTrackColor(track)
      if settings.simple_mixer_divider_use_track_color ~= false and track_color ~= 0 then
       local rv, gv, bv = r.ColorFromNative(track_color)
       bg_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 0.6)
       border_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
      end
      if settings.simple_mixer_divider_text_use_track_color ~= false and track_color ~= 0 then
       local rv, gv, bv = r.ColorFromNative(track_color)
       text_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
      end
      if spacer_style == "track" then
       local divider_width = settings.simple_mixer_divider_width or 20
       if settings.simple_mixer_divider_filled then
        r.ImGui_DrawList_AddRectFilled(dlist, cx + 1, cy + 1, cx + divider_width - 1, cy + divider_height - 1, bg_color, 2)
       end
       if settings.simple_mixer_divider_show_border ~= false then
        r.ImGui_DrawList_AddRect(dlist, cx + 1, cy + 1, cx + divider_width - 1, cy + divider_height - 1, border_color, 2, 0, 2)
       end
       local is_editing_divider = (mixer_state.editing_divider_guid == track_guid)
       local popup_id = "DividerEditPopup##" .. track_guid
       if is_editing_divider then
        r.ImGui_OpenPopup(mixer_ctx, popup_id)
       end
       r.ImGui_SetNextWindowPos(mixer_ctx, cx + divider_width + 5, cy + 20, r.ImGui_Cond_Appearing())
       if r.ImGui_BeginPopup(mixer_ctx, popup_id) then
        local edit_cfg = mixer_state.editing_divider_cfg
        if not edit_cfg then
         local current = GetDividerConfig(track_guid)
         edit_cfg = { mode = current.mode, text = current.text, size = current.size }
         mixer_state.editing_divider_cfg = edit_cfg
        end
        r.ImGui_Text(mixer_ctx, "Divider Text:")
        if r.ImGui_RadioButton(mixer_ctx, "No text", edit_cfg.mode == "none") then edit_cfg.mode = "none" end
        r.ImGui_SameLine(mixer_ctx)
        if r.ImGui_RadioButton(mixer_ctx, "Default", edit_cfg.mode == "default") then edit_cfg.mode = "default" end
        r.ImGui_SameLine(mixer_ctx)
        if r.ImGui_RadioButton(mixer_ctx, "Custom", edit_cfg.mode == "custom") then edit_cfg.mode = "custom" end
        r.ImGui_PushItemWidth(mixer_ctx, 200)
        local rv_text, new_text = r.ImGui_InputText(mixer_ctx, "##divider_text", edit_cfg.text or "", r.ImGui_InputTextFlags_AutoSelectAll())
        if rv_text then edit_cfg.text = new_text; edit_cfg.mode = "custom" end
        if r.ImGui_IsWindowAppearing(mixer_ctx) then
         r.ImGui_SetKeyboardFocusHere(mixer_ctx, -1)
        end
        local rv_size, new_size = r.ImGui_SliderInt(mixer_ctx, "Size##divider_size", edit_cfg.size or 12, 8, 36, "%d px")
        if rv_size then edit_cfg.size = new_size end
        r.ImGui_PopItemWidth(mixer_ctx)
        if r.ImGui_Button(mixer_ctx, "OK") or r.ImGui_IsKeyPressed(mixer_ctx, r.ImGui_Key_Enter()) then
         SetDividerConfig(track_guid, { mode = edit_cfg.mode, text = edit_cfg.text or "", size = edit_cfg.size or 12 })
         mixer_state.editing_divider_guid = nil
         mixer_state.editing_divider_name = ""
         mixer_state.editing_divider_cfg = nil
         r.ImGui_CloseCurrentPopup(mixer_ctx)
        end
        r.ImGui_SameLine(mixer_ctx)
        if r.ImGui_Button(mixer_ctx, "Cancel") then
         mixer_state.editing_divider_guid = nil
         mixer_state.editing_divider_name = ""
         mixer_state.editing_divider_cfg = nil
         r.ImGui_CloseCurrentPopup(mixer_ctx)
        end
        r.ImGui_EndPopup(mixer_ctx)
       elseif is_editing_divider then
        mixer_state.editing_divider_guid = nil
        mixer_state.editing_divider_name = ""
        mixer_state.editing_divider_cfg = nil
       end
       local divider_cfg = GetDividerConfig(track_guid)
       local divider_text = GetDividerDisplayText(divider_cfg)
       if divider_text ~= "" then
        local char_height = divider_cfg.size or settings.simple_mixer_font_size or 12
        local total_text_height = #divider_text * char_height
        local start_y = cy + (divider_height - total_text_height) / 2
        for i = 1, #divider_text do
         local char = divider_text:sub(i, i)
         local char_w = r.ImGui_CalcTextSize(mixer_ctx, char)
         local char_x = cx + (divider_width - char_w) / 2
         local char_y = start_y + (i - 1) * char_height
         r.ImGui_DrawList_AddTextEx(dlist, nil, char_height, char_x, char_y, text_color, char)
        end
       end
       r.ImGui_Dummy(mixer_ctx, divider_width, divider_height)
       if r.ImGui_IsItemHovered(mixer_ctx) then
        r.ImGui_SetTooltip(mixer_ctx, "Divider\nDouble-click: edit\nRight-click: menu")
        if r.ImGui_IsMouseDoubleClicked(mixer_ctx, r.ImGui_MouseButton_Left()) then
         mixer_state.editing_divider_guid = track_guid
         mixer_state.editing_divider_name = divider_text
         mixer_state.editing_divider_cfg = nil
        end
        if r.ImGui_IsMouseClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
         r.ImGui_OpenPopup(mixer_ctx, "DividerContextMenu##" .. track_guid)
        end
       end
       if r.ImGui_BeginPopup(mixer_ctx, "DividerContextMenu##" .. track_guid) then
        if r.ImGui_MenuItem(mixer_ctx, "Edit Divider...") then
         mixer_state.editing_divider_guid = track_guid
         mixer_state.editing_divider_name = divider_text
         mixer_state.editing_divider_cfg = nil
        end
        if r.ImGui_MenuItem(mixer_ctx, "Toggle Tracks After Divider") then
         ToggleTracksAfterDivider(track)
        end
        if r.ImGui_MenuItem(mixer_ctx, "Hide Divider") then
         mixer_state.hidden_dividers[track_guid] = true
        end
        if r.ImGui_MenuItem(mixer_ctx, "Remove Divider") then
         r.Undo_BeginBlock()
         r.SetMediaTrackInfo_Value(track, "I_SPACER", 0)
         r.TrackList_AdjustWindows(false)
         r.UpdateTimeline()
         r.Undo_EndBlock("Remove track divider", -1)
        end
        r.ImGui_EndPopup(mixer_ctx)
       end
      else
       local spacer_width = math.min(track_spacer / 4, 20)
       if spacer_width < 4 then spacer_width = 4 end
       r.ImGui_DrawList_AddRectFilled(dlist, cx, cy, cx + spacer_width, cy + divider_height, bg_color, 2)
       r.ImGui_Dummy(mixer_ctx, spacer_width, divider_height)
       if r.ImGui_IsItemHovered(mixer_ctx) then
        r.ImGui_SetTooltip(mixer_ctx, "Spacer\nRight-click: menu")
        if r.ImGui_IsMouseClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
         r.ImGui_OpenPopup(mixer_ctx, "DividerLineContextMenu##" .. track_guid)
        end
       end
       if r.ImGui_BeginPopup(mixer_ctx, "DividerLineContextMenu##" .. track_guid) then
        if r.ImGui_MenuItem(mixer_ctx, "Toggle Tracks After Divider") then
         ToggleTracksAfterDivider(track)
        end
        if r.ImGui_MenuItem(mixer_ctx, "Hide Divider") then
         mixer_state.hidden_dividers[track_guid] = true
        end
        if r.ImGui_MenuItem(mixer_ctx, "Remove Divider") then
         r.Undo_BeginBlock()
         r.SetMediaTrackInfo_Value(track, "I_SPACER", 0)
         r.TrackList_AdjustWindows(false)
         r.UpdateTimeline()
         r.Undo_EndBlock("Remove track divider", -1)
        end
        r.ImGui_EndPopup(mixer_ctx)
       end
      end
      r.ImGui_SameLine(mixer_ctx)
      if mixer_state.hidden_track_guids and mixer_state.hidden_track_guids[track_guid] and track_spacer > 0 then
       local cursor_x, cursor_y = r.ImGui_GetCursorScreenPos(mixer_ctx)
       track_positions[idx] = {x = cursor_x, y = cursor_y}
       r.ImGui_SameLine(mixer_ctx)
       goto continue_track_loop
      end
     end

     local cursor_x, cursor_y = r.ImGui_GetCursorScreenPos(mixer_ctx)
     track_positions[idx] = {x = cursor_x, y = cursor_y}

     local show_handle = settings.simple_mixer_show_fx_slots
     local folder_info = {is_folder = false, is_child = false, folder_color = 0, continue_line = false, is_last_in_folder = false}
     local folder_depth = r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
     if folder_depth < 0 then
      folder_info.is_last_in_folder = true
     end
     if folder_depth == 1 then
      folder_info.is_folder = true
      folder_info.folder_color = r.GetTrackColor(track)
      local folder_guid = r.GetTrackGUID(track)
      if not mixer_state.collapsed_folders[folder_guid] then
       folder_info.continue_line = true
      end
     else
      if current_parent then
       folder_info.is_child = true
       folder_info.folder_color = r.GetTrackColor(current_parent)
       local next_track_data = sorted_tracks[idx + 1]
       if next_track_data then
        local next_parent = r.GetParentTrack(next_track_data.track)
        if next_parent == current_parent then
         folder_info.continue_line = true
        end
       end
      end
     end

    local should_remove, should_delete, should_delete_selected = DrawMixerChannel(mixer_ctx, track, track_name, idx, track_width, mixer_tracks_draw_height, false, true, show_handle, folder_info)
     if should_remove then
      table.insert(tracks_to_remove, track_guid)
     end
     if should_delete then
      table.insert(tracks_to_delete, {idx = idx, track = track, guid = track_guid})
     end
     if should_delete_selected then
      local num_sel = r.CountSelectedTracks(0)
      for i = 0, num_sel - 1 do
       local sel_track = r.GetSelectedTrack(0, i)
       if sel_track then
        local sel_guid = r.GetTrackGUID(sel_track)
        local already_in_list = false
        for _, del_info in ipairs(tracks_to_delete) do
         if del_info.guid == sel_guid then already_in_list = true break end
        end
        if not already_in_list then
         table.insert(tracks_to_delete, {idx = -1, track = sel_track, guid = sel_guid})
        end
       end
      end
     end
     ::continue_track_loop::
    end

    if settings.simple_mixer_scroll_selected_track_into_view then
     local pending_guid = mixer_state.auto_scroll_selected_track_pending_guid
     if pending_guid and pending_guid ~= "" then
      local target_idx = nil
      for i, track_data in ipairs(sorted_tracks) do
       if track_data.guid == pending_guid then
        target_idx = i
        break
       end
      end
            if (not target_idx or not track_positions[target_idx]) and not (left_pinned_set[pending_guid] or right_pinned_set[pending_guid]) then
             local pending_track = r.BR_GetMediaTrackByGUID(0, pending_guid)
             if pending_track then
                local pending_num = r.GetMediaTrackInfo_Value(pending_track, "IP_TRACKNUMBER")
                local best_idx = nil
                local best_dist = nil
                for i, track_data in ipairs(sorted_tracks) do
                 if track_positions[i] then
                    local dist = math.abs((track_data.num or 0) - pending_num)
                    if not best_dist or dist < best_dist then
                     best_dist = dist
                     best_idx = i
                    end
                 end
                end
                target_idx = best_idx
             end
            end
      if target_idx and track_positions[target_idx] then
       local child_x = select(1, r.ImGui_GetWindowPos(mixer_ctx))
       local scroll_x = r.ImGui_GetScrollX(mixer_ctx)
       local track_screen_x = track_positions[target_idx].x
       local track_local_x = (track_screen_x - child_x) + scroll_x
       local target_scroll_x = track_local_x + (track_width * 0.5) - (child_width * 0.5)
       local max_scroll_x = r.ImGui_GetScrollMaxX(mixer_ctx)
       if target_scroll_x < 0 then target_scroll_x = 0 end
       if max_scroll_x and target_scroll_x > max_scroll_x then target_scroll_x = max_scroll_x end
       r.ImGui_SetScrollX(mixer_ctx, target_scroll_x)
      end
     end
     mixer_state.auto_scroll_selected_track_pending_guid = nil
    end

    local remaining_width = r.ImGui_GetContentRegionAvail(mixer_ctx)
    if remaining_width > 10 then
     if first_track_rendered then
      r.ImGui_SameLine(mixer_ctx)
     end
     r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Button(), 0x00000000)
     r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonHovered(), 0x00000000)
     r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ButtonActive(), 0x00000000)
     r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_Border(), 0x00000000)
     r.ImGui_PushStyleVar(mixer_ctx, r.ImGui_StyleVar_FrameBorderSize(), 0)
    r.ImGui_InvisibleButton(mixer_ctx, "##AddNewTrackInvisible", remaining_width, mixer_tracks_draw_height)
     local is_hovered = r.ImGui_IsItemHovered(mixer_ctx)
     if is_hovered and r.ImGui_IsMouseClicked(mixer_ctx, 0) and not r.ImGui_IsMouseDoubleClicked(mixer_ctx, 0) then
      r.Main_OnCommand(40297, 0)
     end
     if is_hovered and r.ImGui_IsMouseDoubleClicked(mixer_ctx, 0) then
      r.Undo_BeginBlock()
      r.InsertTrackAtIndex(r.CountTracks(0), true)
      local new_track = r.GetTrack(0, r.CountTracks(0) - 1)
      if new_track then
       local new_guid = r.GetTrackGUID(new_track)
       table.insert(project_mixer_tracks, new_guid)
       SaveProjectMixerTracks(project_mixer_tracks)
      end
      r.Undo_EndBlock("Insert new track for mixer", -1)
     end
     if is_hovered and r.ImGui_IsMouseClicked(mixer_ctx, r.ImGui_MouseButton_Right()) then
      r.ImGui_OpenPopup(mixer_ctx, "MixerEmptyAreaMenu")
     end
     if r.ImGui_BeginPopup(mixer_ctx, "MixerEmptyAreaMenu") then
      if r.ImGui_MenuItem(mixer_ctx, "Add Selected Tracks") then
       local num_sel_tracks = r.CountSelectedTracks(0)
       if num_sel_tracks > 0 then
        for i = 0, num_sel_tracks - 1 do
         local track = r.GetSelectedTrack(0, i)
         local guid = r.GetTrackGUID(track)
         local already_added = false
         for _, existing_guid in ipairs(project_mixer_tracks) do
          if existing_guid == guid then already_added = true break end
         end
         if not already_added then
          table.insert(project_mixer_tracks, guid)
         end
        end
        SaveProjectMixerTracks(project_mixer_tracks)
       end
    end
    if r.ImGui_MenuItem(mixer_ctx, "Add All Tracks") then
       local num_tracks = r.CountTracks(0)
       for i = 0, num_tracks - 1 do
        local track = r.GetTrack(0, i)
        local guid = r.GetTrackGUID(track)
        local already_added = false
        for _, existing_guid in ipairs(project_mixer_tracks) do
         if existing_guid == guid then already_added = true break end
        end
        if not already_added then
         table.insert(project_mixer_tracks, guid)
        end
       end
       SaveProjectMixerTracks(project_mixer_tracks)
      end
    if r.ImGui_MenuItem(mixer_ctx, "Insert Multiple New Tracks") then
     r.Main_OnCommand(41067, 0)
    end
      r.ImGui_Separator(mixer_ctx)
      if r.ImGui_MenuItem(mixer_ctx, "Mixer Settings...") then
       settings.simple_mixer_settings_popup_open = true
       mixer_state.select_settings_tab = "mixer"
      end
      r.ImGui_EndPopup(mixer_ctx)
     end
     r.ImGui_PopStyleVar(mixer_ctx, 1)
     r.ImGui_PopStyleColor(mixer_ctx, 4)
     if is_hovered then
      r.ImGui_SetTooltip(mixer_ctx, "Double-click: new track\nRight-click: more options")
     end
    end

    if settings.simple_mixer_show_folder_groups and #folder_groups > 0 then
     local dlist = r.ImGui_GetWindowDrawList(mixer_ctx)
     local padding = settings.simple_mixer_folder_padding or 2
     local thickness = settings.simple_mixer_folder_border_thickness or 2
     local rounding = settings.simple_mixer_folder_border_rounding or 4
     local text_line_height = r.ImGui_GetTextLineHeight(mixer_ctx)
     local name_area_height = text_line_height + 16
     for _, group in ipairs(folder_groups) do
      local start_pos = track_positions[group.start_idx]
      local end_pos = track_positions[group.end_idx]
      if start_pos and end_pos then
       local border_color
       if settings.simple_mixer_folder_use_track_color and group.track then
        local track_color = r.GetTrackColor(group.track)
        if track_color ~= 0 then
         local rb, gb, bb = r.ColorFromNative(track_color)
         border_color = r.ImGui_ColorConvertDouble4ToU32(rb/255, gb/255, bb/255, 1.0)
        else
         border_color = settings.simple_mixer_folder_border_color or 0x888888FF
        end
       else
        border_color = settings.simple_mixer_folder_border_color or 0x888888FF
       end
       local rect_x1 = start_pos.x - padding
       local rect_y1 = start_pos.y
    local rect_y2 = child_start_y + mixer_tracks_draw_height
       local rect_x2 = end_pos.x + track_width + padding
       if rounding > 0 then
        local corner_y = rect_y2 - rounding
        r.ImGui_DrawList_AddLine(dlist, rect_x1, rect_y1, rect_x1, corner_y, border_color, thickness)
        r.ImGui_DrawList_AddLine(dlist, rect_x2, rect_y1, rect_x2, corner_y, border_color, thickness)
        r.ImGui_DrawList_AddBezierQuadratic(dlist, rect_x1, corner_y, rect_x1, rect_y2, rect_x1 + rounding, rect_y2, border_color, thickness, 12)
        r.ImGui_DrawList_AddBezierQuadratic(dlist, rect_x2, corner_y, rect_x2, rect_y2, rect_x2 - rounding, rect_y2, border_color, thickness, 12)
        r.ImGui_DrawList_AddLine(dlist, rect_x1 + rounding, rect_y2, rect_x2 - rounding, rect_y2, border_color, thickness)
       else
        r.ImGui_DrawList_AddLine(dlist, rect_x1, rect_y1, rect_x1, rect_y2, border_color, thickness)
        r.ImGui_DrawList_AddLine(dlist, rect_x2, rect_y1, rect_x2, rect_y2, border_color, thickness)
        r.ImGui_DrawList_AddLine(dlist, rect_x1, rect_y2, rect_x2, rect_y2, border_color, thickness)
       end
      end
     end
    end

    if settings.simple_mixer_track_separator_enabled and #sorted_tracks > 0 then
     local sep_dlist = r.ImGui_GetWindowDrawList(mixer_ctx)
     local sep_color_default = settings.simple_mixer_track_separator_color or 0x606060FF
     local sep_thickness = settings.simple_mixer_track_separator_thickness or 1.0

     for i = 1, #sorted_tracks do
      local pos = track_positions[i]
      local g = sorted_tracks[i].guid
      local hidden = mixer_state.hidden_track_guids and mixer_state.hidden_track_guids[g]
      if pos and not hidden then
       local sep_color = GetSeparatorColorForTrack(sorted_tracks[i].track, sep_color_default)
       local lx = pos.x - 1
       local rx = pos.x + track_width
       local y1 = pos.y
    local y2 = pos.y + mixer_tracks_draw_height
       r.ImGui_DrawList_AddLine(sep_dlist, lx, y1, lx, y2, sep_color, sep_thickness)
       r.ImGui_DrawList_AddLine(sep_dlist, rx, y1, rx, y2, sep_color, sep_thickness)
      end
     end
    end

    for _, guid_to_remove in ipairs(tracks_to_remove) do
     for i = #project_mixer_tracks, 1, -1 do
      if project_mixer_tracks[i] == guid_to_remove then
       table.remove(project_mixer_tracks, i)
       break
      end
     end
    end
    if #tracks_to_remove > 0 then
     SaveProjectMixerTracks(project_mixer_tracks)
    end

    if #tracks_to_delete > 0 then
     r.Undo_BeginBlock()
     r.PreventUIRefresh(1)
     for i = #tracks_to_delete, 1, -1 do
      local del_info = tracks_to_delete[i]
      if del_info.track and r.ValidatePtr(del_info.track, "MediaTrack*") then
       r.DeleteTrack(del_info.track)
      end
      for j = #project_mixer_tracks, 1, -1 do
       if project_mixer_tracks[j] == del_info.guid then
        table.remove(project_mixer_tracks, j)
        break
       end
      end
     end
     SaveProjectMixerTracks(project_mixer_tracks)
     r.PreventUIRefresh(-1)
     r.Undo_EndBlock("Delete tracks from mixer", -1)
    end

    if mixer_tracks_hovered and not mixer_state.fx_section_hovered then
     if pending_wheel_y ~= 0 then
      if pending_shift_held then
       local cur_w = settings.simple_mixer_channel_width or settings.simple_mixer_track_width or 70
       local new_w = cur_w + (pending_wheel_y > 0 and 4 or -4)
       if new_w < 60 then new_w = 60 end
       if new_w > 160 then new_w = 160 end
       if new_w ~= cur_w then
        settings.simple_mixer_channel_width = new_w
        SaveMixerSettings()
       end
      else
       local scroll_x = r.ImGui_GetScrollX(mixer_ctx)
       r.ImGui_SetScrollX(mixer_ctx, scroll_x - pending_wheel_y * 50)
      end
     end
     if pending_delete then
      local selected_guids = {}
      for _, track_guid in ipairs(project_mixer_tracks) do
       local track = r.BR_GetMediaTrackByGUID(0, track_guid)
       if track and r.IsTrackSelected(track) then
        table.insert(selected_guids, track_guid)
       end
      end
      if #selected_guids > 0 then
       if pending_shift_held then
        r.Undo_BeginBlock()
        r.PreventUIRefresh(1)
        for i = #selected_guids, 1, -1 do
         local track = r.BR_GetMediaTrackByGUID(0, selected_guids[i])
         if track and r.ValidatePtr(track, "MediaTrack*") then
          r.DeleteTrack(track)
         end
         for j = #project_mixer_tracks, 1, -1 do
          if project_mixer_tracks[j] == selected_guids[i] then
           table.remove(project_mixer_tracks, j)
           break
          end
         end
        end
        SaveProjectMixerTracks(project_mixer_tracks)
        r.PreventUIRefresh(-1)
        r.Undo_EndBlock("Delete selected tracks from mixer", -1)
       else
        for _, guid in ipairs(selected_guids) do
         for j = #project_mixer_tracks, 1, -1 do
          if project_mixer_tracks[j] == guid then
           table.remove(project_mixer_tracks, j)
           break
          end
         end
        end
        SaveProjectMixerTracks(project_mixer_tracks)
       end
      end
     end
    end

    r.ImGui_EndChild(mixer_ctx)
   end

   if #right_pinned_data > 0 then
    r.ImGui_SameLine(mixer_ctx, 0, 4 + 3)
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
    if r.ImGui_BeginChild(mixer_ctx, "RightPinnedTracks", right_pinned_width, avail_height, 0, r.ImGui_WindowFlags_NoScrollbar()) then
     for ridx, rdata in ipairs(right_pinned_data) do
      local _, rtrack_name = r.GetTrackName(rdata.track)
      local show_handle = settings.simple_mixer_show_fx_slots
      local r_spacer = r.GetMediaTrackInfo_Value(rdata.track, "I_SPACER") or 0
      local r_divider_hidden = mixer_state.hidden_dividers[rdata.guid] or settings.simple_mixer_hide_all_dividers or false
      if r_spacer > 0 and ridx > 1 and not r_divider_hidden then
       local spacer_style = settings.simple_mixer_spacer_style or "line"
       local dx, dy = r.ImGui_GetCursorScreenPos(mixer_ctx)
       local dlist = r.ImGui_GetWindowDrawList(mixer_ctx)
       local divider_height = avail_height - 16
       local bg_color = settings.simple_mixer_divider_custom_color or 0x444444FF
       local border_color = settings.simple_mixer_divider_border_custom_color or 0x888888FF
       local tcol = r.GetTrackColor(rdata.track)
       if settings.simple_mixer_divider_use_track_color ~= false and tcol ~= 0 then
        local rv, gv, bv = r.ColorFromNative(tcol)
        bg_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 0.6)
        border_color = r.ImGui_ColorConvertDouble4ToU32(rv/255, gv/255, bv/255, 1.0)
       end
       if spacer_style == "track" then
        local dw = settings.simple_mixer_divider_width or 20
        if settings.simple_mixer_divider_filled then
         r.ImGui_DrawList_AddRectFilled(dlist, dx + 1, dy + 1, dx + dw - 1, dy + divider_height - 1, bg_color, 2)
        end
        if settings.simple_mixer_divider_show_border ~= false then
         r.ImGui_DrawList_AddRect(dlist, dx + 1, dy + 1, dx + dw - 1, dy + divider_height - 1, border_color, 2, 0, 2)
        end
        r.ImGui_Dummy(mixer_ctx, dw, divider_height)
       else
        local sw = math.min(r_spacer / 4, 20)
        if sw < 4 then sw = 4 end
        r.ImGui_DrawList_AddRectFilled(dlist, dx, dy, dx + sw, dy + divider_height, bg_color, 2)
        r.ImGui_Dummy(mixer_ctx, sw, divider_height)
       end
       r.ImGui_SameLine(mixer_ctx, 0, 4)
      end
      local rsx, rsy = r.ImGui_GetCursorScreenPos(mixer_ctx)
      DrawMixerChannel(mixer_ctx, rdata.track, rtrack_name, 2000 + ridx, track_width, base_slider_height, false, true, show_handle, nil)
      if settings.simple_mixer_track_separator_enabled then
       local dl = r.ImGui_GetForegroundDrawList(mixer_ctx)
       local sc = GetSeparatorColorForTrack(rdata.track, settings.simple_mixer_track_separator_color)
       local sth = settings.simple_mixer_track_separator_thickness or 1.0
       r.ImGui_DrawList_AddLine(dl, rsx - 1, rsy, rsx - 1, rsy + avail_height, sc, sth)
       r.ImGui_DrawList_AddLine(dl, rsx + track_width, rsy, rsx + track_width, rsy + avail_height, sc, sth)
      end
      if ridx < #right_pinned_data then
       r.ImGui_SameLine(mixer_ctx, 0, 4)
      end
     end
     r.ImGui_EndChild(mixer_ctx)
    end
    r.ImGui_PopStyleColor(mixer_ctx, 1)
   end

     if show_master_inline and settings.simple_mixer_master_position == "right" then
    r.ImGui_SameLine(mixer_ctx, 0, 4)
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
        if r.ImGui_BeginChild(mixer_ctx, "MasterFaderRight", master_track_width + 4, avail_height, 0, r.ImGui_WindowFlags_NoScrollbar()) then
          DrawMasterFaderChannel(mixer_ctx, master_track_width, base_slider_height, avail_height)
     r.ImGui_EndChild(mixer_ctx)
    end
    r.ImGui_PopStyleColor(mixer_ctx, 1)
   end

   if settings.simple_mixer_show_rack then
    r.ImGui_SameLine(mixer_ctx, 0, 4)
    r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_rack_bg_color or 0x1A1A1AFF)
    local _rack_w = settings.simple_mixer_rack_body_collapsed and 14 or (settings.simple_mixer_rack_width or 220)
    local _rack_cx, _rack_cy = r.ImGui_GetCursorScreenPos(mixer_ctx)
    if r.ImGui_BeginChild(mixer_ctx, "InstrumentRack", _rack_w, avail_height, 0, r.ImGui_WindowFlags_NoScrollbar()) then
     DrawInstrumentRackShim(mixer_ctx, _rack_w, avail_height)
     r.ImGui_EndChild(mixer_ctx)
    end
    if GetExternalDragActive() and MouseInRect(mixer_ctx, _rack_cx, _rack_cy, _rack_w, avail_height) then
     local _rshim = mixer_state.ir_shim
     local _rack_track = _rshim and _rshim.app and _rshim.app.current_rack_track
     if _rack_track and r.ValidatePtr(_rack_track, "MediaTrack*") then
      HandleExternalPluginDrop(_rack_track, -1, true)
     end
    end
    r.ImGui_PopStyleColor(mixer_ctx, 1)
   end

   if settings.simple_mixer_show_cables then
    DrawMixerCables(mixer_ctx)
   end
  else
   local avail_w, avail_h = r.ImGui_GetContentRegionAvail(mixer_ctx)
   if avail_w < 50 then avail_w = 200 end
   if avail_h < 50 then avail_h = 200 end
   r.ImGui_PushStyleColor(mixer_ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
   if r.ImGui_BeginChild(mixer_ctx, "EmptyMixerArea", avail_w, avail_h, 0, 0) then
    DrawEmptyMixer(mixer_ctx, project_mixer_tracks)
    r.ImGui_EndChild(mixer_ctx)
   end
   r.ImGui_PopStyleColor(mixer_ctx, 1)
  end

  if EQ and EQ.DrawShelfQPopup then
   EQ.DrawShelfQPopup(mixer_ctx)
  end

  local wx, wy = r.ImGui_GetWindowPos(mixer_ctx)
  local ww, wh = r.ImGui_GetWindowSize(mixer_ctx)
  if wx and wy and ww and wh then
   local sx = settings.simple_mixer_window_x or -1
   local sy = settings.simple_mixer_window_y or -1
   local sw = settings.simple_mixer_window_width or 600
   local sh = settings.simple_mixer_window_height or 700
   if math.abs(wx - sx) > 1 or math.abs(wy - sy) > 1 or math.abs(ww - sw) > 1 or math.abs(wh - sh) > 1 then
    settings.simple_mixer_window_x = math.floor(wx)
    settings.simple_mixer_window_y = math.floor(wy)
    settings.simple_mixer_window_width = math.floor(ww)
    settings.simple_mixer_window_height = math.floor(wh)
    SaveMixerSettings()
   end
   mixer_state.mixer_rect = { wx, wy, ww, wh }
  end

  if font_simple_mixer then
   r.ImGui_PopFont(mixer_ctx)
  end
  r.ImGui_End(mixer_ctx)
  DrawMixerNotice(mixer_ctx)
 end
 mixer_state.popup_palette = false
 r.ImGui_PopStyleColor(mixer_ctx, 2 + theme_cols)
 r.ImGui_PopStyleVar(mixer_ctx, 2)
 if close_requested then
  settings.simple_mixer_window_open = false
 end
 if not open then settings.simple_mixer_window_open = false end
end

function DrawMasterSeparateWindow()
 if not settings.simple_mixer_show_master then return end
 if (settings.simple_mixer_master_display_mode or "inline") ~= "separate" then return end
 if not settings.simple_mixer_master_window_open then return end

 EnsureSimpleMixerFont()

 local flags = r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_NoFocusOnAppearing()
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
 r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 1)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
 r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), settings.simple_mixer_border_color or 0x444444FF)

 r.ImGui_SetNextWindowSize(ctx, settings.simple_mixer_master_window_width or 110, settings.simple_mixer_master_window_height or 700, r.ImGui_Cond_FirstUseEver())
 local sx = settings.simple_mixer_master_window_x
 local sy = settings.simple_mixer_master_window_y
 if sx and sy and sx > -1 and sy > -1 then
  r.ImGui_SetNextWindowPos(ctx, sx, sy, r.ImGui_Cond_FirstUseEver())
 end

 local theme_cols = MixerThemeWindowPush(ctx)
 local visible, open = r.ImGui_Begin(ctx, "TK Mixer Master" .. (MIXER_INSTANCE.name ~= "" and " - " .. MIXER_INSTANCE.name or "") .. MIXER_INSTANCE.window_suffix, true, flags)
 if visible then
  if font_simple_mixer then
   r.ImGui_PushFont(ctx, font_simple_mixer, settings.simple_mixer_font_size or 12)
  end
  local track_width = settings.simple_mixer_master_channel_width or settings.simple_mixer_channel_width or settings.simple_mixer_track_width or 70
  local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
  local base_slider_height = avail_h
  if base_slider_height < 100 then base_slider_height = 100 end

  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), settings.simple_mixer_window_bg_color or 0x1E1E1EFF)
  if r.ImGui_BeginChild(ctx, "MasterFaderSeparate", math.max(avail_w, track_width + 4), avail_h, 0, r.ImGui_WindowFlags_NoScrollbar()) then
   DrawMasterFaderChannel(ctx, track_width, base_slider_height, avail_h)
   r.ImGui_EndChild(ctx)
  end
  r.ImGui_PopStyleColor(ctx, 1)

  local wx, wy = r.ImGui_GetWindowPos(ctx)
  local ww, wh = r.ImGui_GetWindowSize(ctx)
  local sx = settings.simple_mixer_master_window_x or -1
  local sy = settings.simple_mixer_master_window_y or -1
  local sw = settings.simple_mixer_master_window_width or 110
  local sh = settings.simple_mixer_master_window_height or 700
  if math.abs(wx - sx) > 1 or math.abs(wy - sy) > 1 or math.abs(ww - sw) > 1 or math.abs(wh - sh) > 1 then
   settings.simple_mixer_master_window_x = math.floor(wx)
   settings.simple_mixer_master_window_y = math.floor(wy)
   settings.simple_mixer_master_window_width = math.floor(ww)
   settings.simple_mixer_master_window_height = math.floor(wh)
   SaveMixerSettings()
  end

  if font_simple_mixer then
   r.ImGui_PopFont(ctx)
  end
  r.ImGui_End(ctx)
 end

 r.ImGui_PopStyleColor(ctx, 2 + theme_cols)
 r.ImGui_PopStyleVar(ctx, 2)
 if not open and settings.simple_mixer_master_window_open then
  settings.simple_mixer_master_window_open = false
  SaveMixerSettings()
 end
end

function HandleMixerIconBrowser()
 if not IconBrowser or not IconBrowser.show_window then return end
 local ok, selected_icon = pcall(IconBrowser.Show, ctx, settings)
 if not ok then
  IconBrowser.show_window = false
  return
 end
 local picked
 if IconBrowser.browse_mode == "images" and IconBrowser.selected_image_path then
  picked = IconBrowser.selected_image_path
 elseif selected_icon then
  picked = selected_icon
 end
 if not picked then return end
 local target = r.GetSelectedTrack(0, 0) or mixer_state.icon_target_track
 if not target or not r.ValidatePtr(target, "MediaTrack*") then return end
 local target_guid = r.GetTrackGUID(target)
 local apply_key = tostring(target_guid) .. "|" .. picked
 if apply_key == mixer_state.icon_browser_last_applied then return end
 if settings.simple_mixer_hide_tcp_icons then
  r.GetSetMediaTrackInfo_String(target, "P_EXT:" .. TCP_ICON_EXT_KEY, picked, true)
  r.GetSetMediaTrackInfo_String(target, "P_ICON", "", true)
 else
  r.GetSetMediaTrackInfo_String(target, "P_EXT:" .. TCP_ICON_EXT_KEY, "", true)
  r.GetSetMediaTrackInfo_String(target, "P_ICON", picked, true)
 end
 ClearTrackIconCache(target)
 mixer_state.icon_browser_last_applied = apply_key
end

_perf_prev_t = nil
_perf_frames = 0
_perf_fps_t0 = nil
_perf_fps = 0
_perf_max_dt = 0
_perf_spike_count = 0


function Loop()
 local _t_start = r.time_precise()
 if r.GetExtState(MIXER_INSTANCE.runtime_section, "owner") ~= MIXER_INSTANCE.runtime_token or r.GetExtState(MIXER_INSTANCE.runtime_section, "close_request") == MIXER_INSTANCE.runtime_token then
  settings.simple_mixer_window_open = false
 end
 r.SetExtState(MIXER_INSTANCE.runtime_section, "heartbeat", tostring(_t_start), false)
 ClearTrackGUIDFrameCache()
 RunLightCachePrune(_t_start)
 if _perf_prev_t then
  local dt_ms = (_t_start - _perf_prev_t) * 1000
  if dt_ms > _perf_max_dt then _perf_max_dt = dt_ms end
 end
 _perf_prev_t = _t_start
 _perf_frames = _perf_frames + 1
 if not _perf_fps_t0 then _perf_fps_t0 = _t_start end
 local elapsed = _t_start - _perf_fps_t0
 if elapsed >= 0.5 then
  _perf_fps = _perf_frames / elapsed
  _perf_frames = 0
  _perf_fps_t0 = _t_start
 end

 MixerPaletteApply()
 DrawSimpleMixerWindow()
 DrawMasterSeparateWindow()
 MixerPaletteRestore()
 DrawSettingsWindow()
 HandleMixerIconBrowser()

 if settings.simple_mixer_window_open and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Escape()) and not r.ImGui_IsAnyItemActive(ctx)
  and not mixer_state.settings_took_escape then
  settings.simple_mixer_window_open = false
 end
 mixer_state.settings_took_escape = nil

 if settings.simple_mixer_show_fps and ctx then
  local flags = 0
  if r.ImGui_WindowFlags_NoDecoration then flags = flags | r.ImGui_WindowFlags_NoDecoration() end
  if r.ImGui_WindowFlags_AlwaysAutoResize then flags = flags | r.ImGui_WindowFlags_AlwaysAutoResize() end
  if r.ImGui_WindowFlags_NoFocusOnAppearing then flags = flags | r.ImGui_WindowFlags_NoFocusOnAppearing() end
  if r.ImGui_WindowFlags_NoNav then flags = flags | r.ImGui_WindowFlags_NoNav() end
  if r.ImGui_WindowFlags_TopMost then flags = flags | r.ImGui_WindowFlags_TopMost() end
  if r.ImGui_SetNextWindowBgAlpha then r.ImGui_SetNextWindowBgAlpha(ctx, 0.75) end
  if r.ImGui_SetNextWindowPos and r.ImGui_Cond_FirstUseEver then
   r.ImGui_SetNextWindowPos(ctx, 40, 40, r.ImGui_Cond_FirstUseEver())
  end
    local visible = r.ImGui_Begin(ctx, "TK Mixer FPS##tkmixerfps_" .. MIXER_INSTANCE.id, true, flags)
  if visible then
   local col = 0x66FF66FF
   if _perf_fps < 30 then col = 0xFFAA22FF end
   if _perf_fps < 15 then col = 0xFF4444FF end
   r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), col)
   r.ImGui_Text(ctx, string.format("FPS %.0f", _perf_fps))
   r.ImGui_PopStyleColor(ctx)
   r.ImGui_SameLine(ctx)
   r.ImGui_Text(ctx, string.format(" max %.1fms", _perf_max_dt))
   r.ImGui_End(ctx)
  end
  _perf_max_dt = 0
 end

 if settings.simple_mixer_window_open then
  r.defer(Loop)
 elseif mixer_settings_dirty then
  WriteMixerSettingsToDisk()
 end
end

r.atexit(function()
 if mixer_settings_dirty then
  WriteMixerSettingsToDisk()
 end
 if r.GetExtState(MIXER_INSTANCE.runtime_section, "owner") == MIXER_INSTANCE.runtime_token then
  r.DeleteExtState(MIXER_INSTANCE.runtime_section, "owner", false)
  r.DeleteExtState(MIXER_INSTANCE.runtime_section, "heartbeat", false)
  r.DeleteExtState(MIXER_INSTANCE.runtime_section, "close_request", false)
 end
 if MIXER_INSTANCE.action_context[3] ~= -1 then
  r.SetToggleCommandState(MIXER_INSTANCE.action_context[3], MIXER_INSTANCE.action_context[4], 0)
  r.RefreshToolbar2(MIXER_INSTANCE.action_context[3], MIXER_INSTANCE.action_context[4])
 end
end)

r.defer(Loop)
