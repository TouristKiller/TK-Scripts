-- @description TK Workbench
-- @author TouristKiller
-- @version 1.0.32
-- @changelog:
-- v1.0.32
--   + New option: hide the title bar (Preferences > General > Title bar, on by default). Pin, settings and close then move to the module row. On a narrow panel the module list becomes a button with the icon of the open module, and a floating window gets a small grip to move it by
-- v1.0.31
--   + New action: TK_Navigator_Strip. The Navigator as a thin bar of its own, to dock above or below the arrange. Right-click the map to choose a docker, to lay the bar over the arrange just above its scrollbar (needs js_ReaScriptAPI), or to close it. Running the action again closes it too.
--   + New module: Track List. Every track on one line, with record arm, mute, solo, volume and pan. A search box, renaming in the list, and the returns and the master in a block of their own at the bottom
--   * Navigator and Transport: a zoom slot in use shows it in the colour of its number only
-- v1.0.30
--   + Notes: REAPER's own track note is a block of its own, named REAPER. You can read and edit it there
-- v1.0.29
--   + Send Studio: the Patchbay button opens the Patchbay that now comes with TK FX BROWSER 3.8.0. The separate TK Patchbay Viewer still works too.
-- v1.0.28
--   + Fixed: on a very small panel, Arrange BG, FX Chain Builder, Project Browser, Plugin Browser and Script Launcher could stop with an ImGui_EndChild error.
-- v1.0.27
--   + Fixed: moving, docking or undocking the Workbench window could stop the script with "ImGui_End: Calling End() too many times!", followed by a list of "ImGui_Detach: expected a valid ImGui_Context" messages.
--   + Fixed: the same fault in the Preferences window, the module picker, the missing-extensions window, Control Room Setup and the cover viewer of Media Browser.
-- v1.0.26
--   + Notes: new Filter button. It shows only the tracks that have a note, with the folders they are in; another click brings the other tracks back. Tracks you had hidden yourself stay hidden, and it also works after the project was saved and opened again. REAPER's own track notes count too.
--   + Notes, fixed: "Mark tracks that have a note" missed notes written in TK Notes or TK Theme Bit until you edited them in Workbench. The mark now also goes away when a note is emptied somewhere else, and a drawing counts as a note. A title without a text no longer does.
--   + Tags: changing the tag filter switches the Filter of Notes off first, so the two do not get in each other's way.
-- v1.0.25
--   + Arrange BG: the presets are now in one list with ReaDecorator (the new name of TK Trackname in Arrange). A preset you make, change or delete in one is also changed in the other. Your presets are taken over by themselves. The module also works without ReaDecorator.
-- v1.0.24
--   + Plugin screenshots: Instrument Rack, FX Chain Builder and Plugin Browser also find the screenshots in the new shared folder, TK Scripts/Shared. A new screenshot shows up without a restart.
--   + New: Make screenshots... in these modules (Screenshot Maker... in the Plugin Browser menu) opens TK Screenshot Maker, a new package in ReaPack.
--   + Plugin Browser and Script Launcher take their pictures with the same engine as TK Screenshot Maker. Windows drawn by the graphics card no longer come out blank or black.
-- v1.0.23
--   + Cue, fixed: the large text could be cut off on the right. It is now measured at the size it is drawn in, and the top line stays clear of the "..." button.
--   + Cue: a section name that does not fit on a narrow panel ends in "..." instead of being chopped off.
-- v1.0.22
--   + Font: under Preferences > General you can now choose the font Workbench is drawn in. "Show system fonts..." lists every font installed on your computer, on Windows, macOS and Linux, with a search field. Default is the system sans-serif, as before.
--   + The large digits and texts of Transport, Timepiece, Cue, Lyrics and Control Room follow the chosen font. Notes keeps its own font setting.
-- v1.0.21
--   + Plugin Browser: drag a plugin onto the FX window of an item, the FX chain or a floating plugin, and it is added to that item. No Shift needed. This needs js_ReaScriptAPI. If the FX chains of several items are open and it is not clear which one you mean, nothing is added; with SWS installed the right one is always found.
--   + Plugin Browser: New option, off by default: Drop on items without Shift (in the menu, under Display). A plugin dropped on an item then goes to that item, and on an empty spot to the track. When off, hold Shift to drop on an item, as before.
--   + Plugin Browser: holding Shift while dragging is now also seen when another window has the keyboard.
-- v1.0.20
--   + New module: Bit Inspector. The Inspector of TK Theme Bit inside Workbench, also in the split view, with the panel colours you chose in TK Theme Bit. The Inspector's own window still works, also at the same time. The module is in the list when TK Theme Bit is installed; it needs TK Theme Bit 0.9.36 or newer.
-- v1.0.19
--   + Automation Item Manager: Replace Selected Item: select an automation item in REAPER, click a pattern, and that item gets the curve. Its place and length stay, a looped item gets the pattern in every repeat, and one undo brings the old curve back. With nothing selected a click places a new item at the edit cursor as before, and dragging always places a new one. The line above the buttons tells when a click will replace something, and you can switch it off in the settings. Requested by Vagelis
--   + Automation Item Manager: pooled copies of the item change along, and the message tells how many.
--   + Automation Item Manager, changed: an item you just placed is no longer left selected, so the next click does not replace it. Save, Edge points, Pool duplicate and Unpool selected still work on it when nothing else is selected.
-- v1.0.18
--   + Automation Item Manager: a slider in the settings sets how small the items may get, and they grow with the panel until another column fits. With Show Item Info off you only see the curves. Requested by Alain
--   + Automation Item Manager: find items by name, and show the items of one folder.
--   + Automation Item Manager: the dots on a curve get smaller when an item has more of them, and stay away when they would touch. The curves have a soft fill.
--   + Automation Item Manager: a saved automation item appears in the list right away, and Delete asks first.
--   + Automation Item Manager, changed: the length of a placed item follows the tempo of your project. Before, 120 BPM was always assumed, so at 90 BPM an item of four beats came out too short. Items you made earlier with Export at another tempo than 120 BPM were saved with the old sum and get another length now; export them once more to put that right.
--   + Automation Item Manager, fixed: the previews drew some curve shapes wrongly, fast start, fast end and bezier among them. Reported by Alain
--   + Automation Item Manager, fixed: an item that starts with an empty part is placed at the edit cursor with that part kept, curve shapes no longer change when an item is placed, and on take envelopes items land at the right time.
-- v1.0.17
--   + Media Browser: other TK scripts can see which file is selected. TK Theme Bit 0.9.15 has an action that puts that sample into every sampler on the selected tracks, with the settings of each sampler kept.
-- v1.0.16
--   + Control Room Setup and the Cover art window of Media Browser have the same title row as Workbench, with a line icon to close them instead of the red dot.
--   + Instrument Rack: pin, settings and close in the track bar are line icons now, in a colour that stays readable on your track colour. The pin has a background while the rack is pinned. This goes for the vertical title bar and the horizontal window too.
--   + Guide for making modules: explains what to do when you have never used ReaImGui: learn the basics first, or give the guide and the example script to an AI assistant.
-- v1.0.15
--   + Modules made by users (experimental): you can now add modules that other people made, or write your own. A module is one Lua file in Scripts/TK Workbench Modules. It shows up in Preferences > Modules under "Made by users", where you switch it on; from there it works like any other module, with your colours and scale, also in the split view. Nothing is on by default, and Workbench asks first, because such a module can do anything a ReaScript can. Suggested by a user.
--   + Modules made by users: a module that fails is stopped with its error and its maker's name in its own panel, with Try again, Reset its settings and Switch off. The rest of Workbench keeps running.
--   + Modules made by users: "Guide and example" in the same place opens a guide for makers and a small working module to start from. As long as this is experimental, the way modules are written can still change.
--   + Preferences > Modules: Workbench's own modules and those made by users each have a list of their own. Your Workbench modules stand in two columns, so the window is about half as high, and Reset is now a small icon behind each name. Choose by set no longer opens a window of its own: the sets (Mixing, Production and so on) are buttons above the list that show or hide all of a set.
--   + Workbench, Preferences and the window that asks for your modules at the first start have the title row of the other TK scripts: line icons for pin, settings and close instead of the coloured dots, in the colours of your theme.
--   + Fixed: Preferences kept getting wider while it had a scrollbar.

local r = reaper

local SCRIPT_NAME = rawget(_G, "TK_WORKBENCH_SCRIPT_NAME") or "TK Workbench"
if not r.ImGui_CreateContext then
  r.ShowMessageBox("ReaImGui is required for TK Workbench.", SCRIPT_NAME, 0)
  return
end

local script_path = debug.getinfo(1, "S").source:match("@?(.*[\\/])") or ""
local sep = package.config:sub(1, 1)
package.path = script_path .. "?.lua;" .. script_path .. "?" .. sep .. "init.lua;" .. package.path

local Settings = require("core.settings")
local Theme = require("core.theme")
local Selection = require("core.selection")
local ModuleLoader = require("core.module_loader")
local Community = require("core.community_modules")
local UI = require("core.ui")
local UIScale = require("core.ui_scale")
local Fonts = require("core.system_fonts")
local Profile = require("core.profile")
local ModuleIcons = require("core.module_icons")

local ctx = r.ImGui_CreateContext(SCRIPT_NAME)
local config_name = rawget(_G, "TK_WORKBENCH_CONFIG_NAME") or "config.json"
local config_path = script_path .. config_name
-- No config yet means Workbench has never run here: that start gets the module
-- picker. Checked before loading, because loading writes the file.
local first_start = not r.file_exists(config_path)
local settings = Settings.load(config_path)
UIScale.set(settings.ui_scale)
-- Typing into the search after an open action used to be a Plugin Browser
-- setting; it now covers every module, and someone who had switched it off
-- there keeps it off.
if settings.search_focus_on_open == nil and type(settings.plugin_browser) == "table"
  and settings.plugin_browser.focus_search_on_open == false then
  settings.search_focus_on_open = false
end

local app = {
  ctx = ctx,
  script_name = SCRIPT_NAME,
  script_path = script_path,
  config_path = config_path,
  settings = settings,
  selection = {},
  modules = {},
  modules_by_id = {},
  module_errors = {},
  error_counts = {},
  breadcrumb = nil,
  cache = {},
  status = "Ready",
  close_requested = false,
  settings_panel = nil
}
UI.configure_tooltips(app)
app.cache.saved_theme_preset = settings.theme_preset or "Graphite"

local HOME_MODULE_ID = "__home"
local MODULE_REORDER_PAYLOAD = "TK_WORKBENCH_MODULE_REORDER"
-- One section per settings file. Workbench 2 shared this one with Workbench
-- 1, so an open action could land in whichever of the two read it first, and
-- each looked like the other to the check below. The actions keep talking to
-- the main Workbench (config.json), as they always meant to.
local MODULE_ACTION_EXT_SECTION = config_name == "config.json" and "TK_WORKBENCH_MODULE_ACTIONS"
  or ("TK_WORKBENCH_MODULE_ACTIONS_" .. (config_name:gsub("%.json$", "")):upper())
local MODULE_ACTION_COMMAND_KEY = "command"
local MODULE_ACTION_RUNNING_KEY = "running"
local MODULE_ACTION_HEARTBEAT_KEY = "heartbeat"

-- One Workbench per settings file. A second one on the same config.json writes
-- over the first one's settings, and that is what happened when Workbench had
-- been started by an action and TK_Workbench.lua was then run as well. A
-- Workbench already beating its heart in this section is brought forward
-- instead, and this one stops before it opens a window. The heartbeat makes a
-- crashed instance's leftover "running" harmless after a few seconds.
if r.GetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_RUNNING_KEY) == "true" then
  local beat = tonumber(r.GetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_HEARTBEAT_KEY)) or 0
  if (r.time_precise and r.time_precise() or os.clock()) - beat < 2.5 then
    if r.GetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_COMMAND_KEY) == "" then
      r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_COMMAND_KEY, "show:window", false)
    end
    return
  end
end

-- One key opens and closes Workbench: running TK_Workbench.lua again ends it
-- instead of REAPER asking whether to terminate or start another instance,
-- and the action shows as on in toolbars and menus while Workbench runs.
-- Only when Workbench runs as its own script (or as Workbench 2). Hosted by a
-- module action - the fallback when TK_Workbench.lua is not in the action list
-- - pressing that action again would otherwise close Workbench instead of
-- opening the module.
do
  local _, launched_from = r.get_action_context()
  local file = tostring(launched_from or ""):match("([^\\/]+)$") or ""
  if r.set_action_options and (file == "TK_Workbench.lua" or file:match("^TK_Workbench_%d+%.lua$")) then
    r.set_action_options(1 | 8)
    app.cache.toggle_action = true
  end
end

local module_names = {
  "project_overview",
  "timepiece",
  "cue",
  "transport",
  "navigator",
  "project_browser",
  "action_browser",
  "action_clipboard",
  "script_launcher",
  "track_recall",
  "time_machine",
  "idea_vault",
  "track_tags",
  "track_list",
  "automation_item_manager",
  "control_room",
  "send_studio",
  "instrument_rack",
  "fx_groups",
  "fx_chain_builder",
  "notes",
  "plugin_browser",
  "media_browser",
  "color_studio",
  "arrange_bg_presets",
  "calculator",
  "lyrics",
  "chords",
  "xy_pad",
  "render_hub",
  "sidechain"
}
-- TK Theme Bit's inspector: only for who has TK Theme Bit
if r.file_exists(r.GetResourcePath() .. "/Scripts/TK Scripts/TK Theme Bit/TK_Theme_Bit_Inspector.lua") then
  module_names[#module_names + 1] = "bit_inspector"
end

local theme_color_fields = {
  { key = "window_bg", label = "Window" },
  { key = "child_bg", label = "Panel" },
  { key = "popup_bg", label = "Popup" },
  { key = "frame_bg", label = "Frame" },
  { key = "frame_hover", label = "Frame Hover" },
  { key = "header", label = "Header" },
  { key = "header_hover", label = "Header Hover" },
  { key = "separator", label = "Separator" },
  { key = "border", label = "Border" },
  { key = "text", label = "Text" },
  { key = "text_dim", label = "Dim Text" },
  { key = "badge_text", label = "Badge Text" },
  { key = "accent", label = "Accent" },
  { key = "accent_soft", label = "Accent Soft" },
  { key = "warning", label = "Warning" },
  { key = "danger", label = "Danger" }
}

local ui_scale_options = {
  { label = "85%", value = 0.85 },
  { label = "100%", value = 1.0 },
  { label = "115%", value = 1.15 },
  { label = "130%", value = 1.3 },
  { label = "150%", value = 1.5 },
  { label = "175%", value = 1.75 },
  { label = "200%", value = 2.0 }
}

local function set_ui_scale(value)
  local scale = UIScale.set(value)
  app.settings.ui_scale = scale
  return scale
end

local function ui_scale_label(scale)
  scale = UIScale.normalize(scale)
  for _, option in ipairs(ui_scale_options) do
    if math.abs(scale - option.value) < 0.01 then return option.label end
  end
  return tostring(math.floor(scale * 100 + 0.5)) .. "%"
end

local function get_scaled_font()
  local scale = set_ui_scale(app.settings.ui_scale or 1.0)
  Fonts.set(app.settings.ui_font)
  if math.abs(scale - 1.0) < 0.01 and Fonts.is_default() then return nil end
  if not r.ImGui_CreateFont then return nil end
  app.cache.ui_fonts = app.cache.ui_fonts or {}
  if app.cache.ui_font_ctx ~= ctx then
    app.cache.ui_fonts = {}
    app.cache.ui_font_ctx = ctx
  end
  local font_size = math.max(10, math.floor(13 * scale + 0.5))
  local key = Fonts.family() .. "|" .. tostring(font_size)
  if app.cache.ui_fonts[key] then return app.cache.ui_fonts[key], font_size end
  local font = Fonts.create(font_size)
  if not font then return nil end
  if r.ImGui_Attach then pcall(r.ImGui_Attach, ctx, font) end
  app.cache.ui_fonts[key] = font
  return font, font_size
end

local function push_scaled_font()
  local font, font_size = get_scaled_font()
  if not font or not r.ImGui_PushFont then return false end
  local ok = pcall(r.ImGui_PushFont, ctx, font, font_size)
  return ok == true
end

local function pop_scaled_font(pushed)
  if pushed and r.ImGui_PopFont then pcall(r.ImGui_PopFont, ctx) end
end

local function save_settings()
  Settings.save(config_path, app.settings)
end

app.save_settings = save_settings

-- Both Workbench and Workbench 2 write to this one file, so every line says
-- which of them wrote it. Without that, two instances running side by side look
-- like one instance contradicting itself, and a pair of lines a second apart
-- reads as cause and effect when it may be two unrelated faults.
local function append_error_log(key, err, count)
  local file = io.open(script_path .. "workbench_errors.txt", "a")
  if not file then return end
  local repeats = (tonumber(count) or 1) > 1 and (" | x" .. tostring(count)) or ""
  file:write(os.date("%Y-%m-%d %H:%M:%S") .. " | " .. SCRIPT_NAME .. " | " .. tostring(key) .. " | " .. tostring(err) .. repeats .. "\n")
  file:close()
end

-- A repeat used to be dropped, so one failure and a thousand looked the same in
-- the file. Counted now, and written again as the count passes each mark, which
-- says whether something happened once or is happening every frame without
-- filling the file with identical lines.
local ERROR_LOG_MARKS = { [1] = true, [10] = true, [100] = true, [1000] = true, [10000] = true }

local function record_module_error(key, err)
  local message = tostring(err)
  -- The breadcrumb says where the module was when it failed. It is the module's
  -- own note, since the framework only ever sees the error, never the place.
  if app.breadcrumb and app.breadcrumb ~= "" then message = message .. "  [at " .. tostring(app.breadcrumb) .. "]" end
  if app.module_errors[key] ~= message then
    app.error_counts[key] = 1
    append_error_log(key, message, 1)
  else
    local count = (app.error_counts[key] or 0) + 1
    app.error_counts[key] = count
    if ERROR_LOG_MARKS[count] then append_error_log(key, message, count) end
  end
  app.module_errors[key] = message
end

local function clear_module_error(key)
  app.module_errors[key] = nil
end

app.record_module_error = record_module_error
app.clear_module_error = clear_module_error

local function find_module_index_by_id(id)
  for index, module in ipairs(app.modules) do
    if module.id == id then return index end
  end
  return nil
end

local function normalize_module_order()
  local loaded = {}
  for _, module in ipairs(app.modules) do loaded[module.id] = true end
  local order = type(app.settings.module_order) == "table" and app.settings.module_order or {}
  local normalized = {}
  local used = {}
  for _, id in ipairs(order) do
    if loaded[id] and not used[id] then
      normalized[#normalized + 1] = id
      used[id] = true
    end
  end
  for _, module in ipairs(app.modules) do
    if not used[module.id] then
      normalized[#normalized + 1] = module.id
      used[module.id] = true
    end
  end
  local changed = #normalized ~= #order
  if not changed then
    for index, id in ipairs(normalized) do
      if order[index] ~= id then changed = true; break end
    end
  end
  app.settings.module_order = normalized
  if changed then save_settings() end
  return normalized
end

local function save_module_order()
  local order = {}
  for _, module in ipairs(app.modules) do order[#order + 1] = module.id end
  app.settings.module_order = order
  save_settings()
end

local function apply_module_order()
  local order = normalize_module_order()
  local rank = {}
  for index, id in ipairs(order) do rank[id] = index end
  table.sort(app.modules, function(left, right)
    return (rank[left.id] or 9999) < (rank[right.id] or 9999)
  end)
end

local function move_module_to_target(source_id, target_id)
  if not source_id or not target_id or source_id == target_id then return false end
  local source_index = find_module_index_by_id(source_id)
  local target_index = find_module_index_by_id(target_id)
  if not source_index or not target_index then return false end
  local item = table.remove(app.modules, source_index)
  target_index = find_module_index_by_id(target_id) or target_index
  table.insert(app.modules, target_index, item)
  save_module_order()
  app.status = "Module order updated"
  return true
end

local function is_module_hidden(id)
  -- A module made by a user is on or off; there is nothing to show it again.
  local module = app.modules_by_id[id]
  if module and module.community then return false end
  local hidden = app.settings.hidden_modules
  return type(hidden) == "table" and hidden[id] == true
end

local function set_module_hidden(id, hidden)
  local map = type(app.settings.hidden_modules) == "table" and app.settings.hidden_modules or {}
  if hidden then map[id] = true else map[id] = nil end
  app.settings.hidden_modules = map
  save_settings()
end

local function set_all_modules_hidden(hidden)
  local map = {}
  if hidden then
    for _, module in ipairs(app.modules) do map[module.id] = true end
  end
  app.settings.hidden_modules = map
  save_settings()
end

local function is_home_active()
  return app.settings.active_module == HOME_MODULE_ID
end

-- A pinned pane keeps the module it holds, so opening anything while one is
-- pinned has to land in the other pane. Only meaningful while the split is
-- actually on screen: on Home there is one pane and pinning cannot mean anything.
local function split_pin()
  if app.settings.split_view_enabled ~= true then return nil end
  if is_home_active() then return nil end
  local pin = app.settings.split_pinned_pane
  if pin == "primary" or pin == "secondary" then return pin end
  return nil
end

-- Returns true when it has handled the request itself, which is how it can sit
-- at the top of set_active_view without the two calling each other in circles.
local function route_to_unpinned_pane(id)
  if id == HOME_MODULE_ID or not app.modules_by_id[id] then return false end
  -- Home occupies the same setting the primary pane's module lives in, so going
  -- there forgets what was pinned. It is set aside on the way in and put back
  -- here, on the first module opened on the way out - which then lands in the
  -- other pane, exactly as it would have if Home had never happened.
  if is_home_active() then
    if app.settings.split_view_enabled ~= true or app.settings.split_pinned_pane ~= "primary" then return false end
    local restore = app.settings.split_pinned_return
    if not restore or restore == "" or restore == id or not app.modules_by_id[restore] then return false end
    app.settings.split_pinned_return = ""
    app.settings.active_module = restore
    app.settings.split_module = id
    save_settings()
    return true
  end
  if split_pin() ~= "primary" then return false end
  -- Clicking the pinned module itself: it is already on screen, and moving it
  -- into the other pane would leave the same module twice.
  if id == app.settings.active_module then return true end
  app.settings.split_module = id
  save_settings()
  return true
end

-- keep_pane is for the few places that mean a specific pane rather than "open
-- this module", such as swapping the two panes over.
local function set_active_view(id, keep_pane)
  if not keep_pane and route_to_unpinned_pane(id) then return end
  if id == HOME_MODULE_ID and split_pin() == "primary" then
    app.settings.split_pinned_return = app.settings.active_module
  end
  local current = app.settings.active_module
  if id == "plugin_browser" and current == "instrument_rack" then
    app.cache.plugin_browser_return_module = "instrument_rack"
  elseif id ~= "plugin_browser" then
    app.cache.plugin_browser_return_module = nil
  end
  app.settings.active_module = id
  save_settings()
end

app.set_active_view = set_active_view

local function open_horizontal_rack()
  local module = app.modules_by_id and app.modules_by_id.instrument_rack
  if module and module.launch_horizontal_rack then
    module.launch_horizontal_rack(app)
  else
    app.status = "Instrument Rack module not available"
  end
end

local HORIZONTAL_RACK_ENTRY = {
  id = "instrument_rack_horizontal",
  title = "Instrument Rack (H)",
  icon = "FX",
  synthetic = true,
  on_click = open_horizontal_rack,
}

local function horizontal_rack_entry_visible()
  return app.modules_by_id and app.modules_by_id.instrument_rack ~= nil and not is_module_hidden("instrument_rack")
end

-- A workspace is the split view as it stands - which module sits in which pane,
-- the direction, the divider and the pinned pane - kept in a numbered slot so
-- one action (TK Workbench: Open workspace N) puts it all back at once. Slots
-- are numbered rather than named because an action script has to name its
-- target before anyone has saved anything. Grouped on one table because this
-- file has a limited number of top-level locals.
local workspaces = { SLOTS = 10 }

function workspaces.list()
  if type(app.settings.workspaces) ~= "table" then app.settings.workspaces = {} end
  return app.settings.workspaces
end

-- String keys: a sparse array (slots 1 and 4 used) does not survive JSON.
function workspaces.get(index)
  local entry = workspaces.list()[tostring(index)]
  if type(entry) == "table" and type(entry.active_module) == "string" and entry.active_module ~= "" then return entry end
  return nil
end

function workspaces.module_title(id)
  local module = app.modules_by_id[id or ""]
  return module and tostring(module.title or module.id) or tostring(id or "?")
end

-- Says what is in it, so a slot saved without a name still reads as something.
function workspaces.describe(entry)
  local text = workspaces.module_title(entry.active_module)
  if entry.split == true and entry.split_module and entry.split_module ~= "" then
    text = text .. (entry.orientation == "horizontal" and " | " or " / ") .. workspaces.module_title(entry.split_module)
  end
  return text
end

function workspaces.label(index)
  local entry = workspaces.get(index)
  if not entry then return tostring(index) .. ". (empty)" end
  local name = tostring(entry.name or "")
  if name == "" then name = workspaces.describe(entry) end
  return tostring(index) .. ". " .. name
end

-- The secondary module is passed in: the one on screen is worked out further
-- down this file (it falls back to the first other module when none is set),
-- and storing the raw setting would save a pane the user never saw.
function workspaces.save(index, name, secondary_id, split_visible)
  local active = app.settings.active_module
  if not active or active == HOME_MODULE_ID or not app.modules_by_id[active] then
    app.status = "Open a module before saving a workspace"
    return false
  end
  local split = split_visible == true and secondary_id ~= nil and secondary_id ~= active
  local pin = app.settings.split_pinned_pane
  workspaces.list()[tostring(index)] = {
    name = tostring(name or ""):match("^%s*(.-)%s*$") or "",
    active_module = active,
    split = split,
    split_module = split and secondary_id or "",
    orientation = app.settings.split_orientation == "horizontal" and "horizontal" or "vertical",
    ratio = tonumber(app.settings.split_ratio) or 0.5,
    pinned_pane = split and (pin == "primary" or pin == "secondary") and pin or ""
  }
  save_settings()
  app.status = "Saved workspace " .. workspaces.label(index)
  return true
end

-- Writes the settings directly instead of going through set_active_view: that
-- routes around a pinned pane, and a workspace has to land exactly as saved
-- whatever is pinned right now.
function workspaces.load(index)
  local entry = workspaces.get(index)
  if not entry then
    app.status = "Workspace " .. tostring(index) .. " is empty"
    return false
  end
  if not app.modules_by_id[entry.active_module or ""] then
    app.status = "Workspace " .. tostring(index) .. ": " .. tostring(entry.active_module) .. " is not available"
    return false
  end
  local secondary = entry.split == true and entry.split_module ~= entry.active_module and app.modules_by_id[entry.split_module or ""] or nil
  app.settings.active_module = entry.active_module
  app.cache.plugin_browser_return_module = nil
  if secondary then app.settings.split_module = entry.split_module end
  app.settings.split_view_enabled = secondary ~= nil
  app.settings.split_orientation = entry.orientation == "horizontal" and "horizontal" or "vertical"
  app.settings.split_ratio = math.max(0.18, math.min(0.82, tonumber(entry.ratio) or 0.5))
  app.settings.split_pinned_pane = secondary and (entry.pinned_pane == "primary" or entry.pinned_pane == "secondary") and entry.pinned_pane or ""
  app.settings.split_pinned_return = ""
  save_settings()
  app.status = "Workspace " .. workspaces.label(index)
  if entry.split == true and not secondary then app.status = app.status .. " - " .. workspaces.module_title(entry.split_module) .. " is not available" end
  return true
end

function workspaces.clear(index)
  workspaces.list()[tostring(index)] = nil
  save_settings()
  app.status = "Cleared workspace " .. tostring(index)
end

-- ImGui focus is only ImGui's idea of focus: a field can look active while
-- Windows keeps sending the keys to another window. A module that wants the
-- keyboard after an open action (Plugin Browser, to type a search) gets the
-- Workbench window focused for real. Only on request: an open action bound to
-- a control surface must not quietly take the keyboard away from REAPER.
-- Needs js_ReaScriptAPI; without it the ImGui focus is all there is.
local keyboard = {}

function keyboard.handles(list)
  local result = {}
  for address in tostring(list or ""):gmatch("[^,]+") do
    local number = tonumber(address)
    local hwnd = number and r.JS_Window_HandleFromAddress(number) or nil
    if hwnd then result[#result + 1] = hwnd end
  end
  return result
end

-- Current ReaImGui windows have class "reaper_imgui_context", older builds
-- "ImGuiWindow" (the same test TK Transport uses).
function keyboard.is_imgui(hwnd)
  local class = r.JS_Window_GetClassName and r.JS_Window_GetClassName(hwnd) or ""
  return class == "ImGuiWindow" or class:match("^reaper_imgui") ~= nil
end

-- Every ReaImGui window REAPER has: floating ones are top-level, docked ones
-- live under the main window or under a floating docker it owns.
function keyboard.imgui_windows()
  local result, seen = {}, {}
  local function consider(hwnd)
    if hwnd and not seen[hwnd] and keyboard.is_imgui(hwnd) then
      seen[hwnd] = true
      result[#result + 1] = hwnd
    end
  end
  local main = r.GetMainHwnd()
  local parents = { main }
  if r.JS_Window_ListAllTop then
    local _, tops = r.JS_Window_ListAllTop()
    for _, top in ipairs(keyboard.handles(tops)) do
      consider(top)
      local owner = r.JS_Window_GetRelated and r.JS_Window_GetRelated(top, "OWNER") or nil
      if owner == main then parents[#parents + 1] = top end
    end
  end
  for _, parent in ipairs(parents) do
    local _, children = r.JS_Window_ListAllChild(parent)
    for _, child in ipairs(keyboard.handles(children)) do consider(child) end
  end
  return result
end

-- Titles cannot be trusted (a docked window shows its tab text, several
-- scripts can share a name), so the ReaImGui window is picked whose rectangle
-- matches where this frame drew the Workbench window.
function keyboard.workbench_hwnd()
  if not (r.JS_Window_HandleFromAddress and r.JS_Window_ListAllChild and r.JS_Window_GetRect and r.GetMainHwnd) then return nil end
  local x, y, w, h = app.cache.window_x, app.cache.window_y, app.cache.window_w, app.cache.window_h
  if not (x and y and w and h) then return nil end
  local left, top, right, bottom = x, y, x + w, y + h
  if r.ImGui_PointConvertNative then
    left, top = r.ImGui_PointConvertNative(ctx, x, y, true)
    right, bottom = r.ImGui_PointConvertNative(ctx, x + w, y + h, true)
  end
  local best, best_error = nil, math.huge
  for _, hwnd in ipairs(keyboard.imgui_windows()) do
    if not r.JS_Window_IsVisible or r.JS_Window_IsVisible(hwnd) then
      local ok, l, t, rr, b = r.JS_Window_GetRect(hwnd)
      if ok then
        -- Native y can run upwards (macOS), so compare the edges either way up.
        local error = math.abs(l - left) + math.abs(rr - right) + math.min(math.abs(t - top) + math.abs(b - bottom), math.abs(t - bottom) + math.abs(b - top))
        if error < best_error then best, best_error = hwnd, error end
      end
    end
  end
  if best and best_error <= 80 then return best end
  return nil
end

function keyboard.holds(hwnd)
  local focused = r.JS_Window_GetFocus and r.JS_Window_GetFocus() or nil
  if not hwnd or not focused then return false end
  return focused == hwnd or (r.JS_Window_IsChild and r.JS_Window_IsChild(hwnd, focused)) == true
end

-- The window that had focus (often the Action list the shortcut was pressed
-- in) is a top-level window of its own, and focus does not move into another
-- top-level window that is not in front. So the window holding Workbench is
-- brought forward first, then focused.
-- The top-level window hwnd sits in. JS_Window_GetParent also answers with
-- the OWNER of a top-level window, and a floating Workbench window is owned by
-- REAPER's main window: climbing on that alone made the main window "the top",
-- so a floating Workbench was never brought forward. That went unnoticed when
-- the shortcut came from the Action list, and failed every time after Esc had
-- put the focus on the main window itself. Only a real parent is followed.
function keyboard.root(hwnd)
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

function keyboard.take(hwnd)
  if r.JS_Window_SetForeground then r.JS_Window_SetForeground(keyboard.root(hwnd)) end
  r.JS_Window_SetFocus(hwnd)
end

-- Runs after the window is drawn. Right after a cold start the window does
-- not exist yet, so finding it is retried for a few frames. Once found, focus
-- is held for half a second: REAPER can hand it back to the window the
-- shortcut came from after the action has run.
function keyboard.apply_pending()
  if not (r.JS_Window_SetFocus and r.time_precise) then app.cache.keyboard_focus_tries = nil; return end
  local now = r.time_precise()
  local hwnd = app.cache.keyboard_hwnd
  if not hwnd then
    hwnd = keyboard.workbench_hwnd()
    if not hwnd then
      local tries = (app.cache.keyboard_focus_tries or 0) - 1
      app.cache.keyboard_focus_tries = tries > 0 and tries or nil
      if tries <= 0 then app.status = "Could not give the Workbench window the keyboard" end
      return
    end
    app.cache.keyboard_hwnd = hwnd
    app.cache.keyboard_hold_until = now + 0.5
  end
  if not keyboard.holds(hwnd) then keyboard.take(hwnd) end
  if now >= (app.cache.keyboard_hold_until or 0) then
    app.cache.keyboard_focus_tries = nil
    -- Said out loud when it did not work: the field looks ready either way,
    -- and otherwise the only sign is typing that lands somewhere else.
    if not keyboard.holds(hwnd) then app.status = "Workbench could not take the keyboard - click into it once" end
  end
end

-- Hands the keyboard back to REAPER, so the space bar plays again once the
-- typing is done. Only while Workbench still holds it: inserting a plugin can
-- open its FX window, and that window keeps the focus it took.
function keyboard.release()
  app.cache.keyboard_focus_tries = nil
  local hwnd = app.cache.keyboard_hwnd or keyboard.workbench_hwnd()
  app.cache.keyboard_hwnd = nil
  if not (r.JS_Window_SetFocus and r.GetMainHwnd) or not keyboard.holds(hwnd) then return end
  if r.JS_Window_SetForeground then r.JS_Window_SetForeground(r.GetMainHwnd()) end
  r.JS_Window_SetFocus(r.GetMainHwnd())
end

app.release_keyboard = keyboard.release

-- Asked for by a search field that just took the ImGui focus after an open
-- action (core/ui.lua); the window gets the real keyboard focus after the
-- frame is drawn.
function app.request_keyboard()
  app.cache.keyboard_focus_tries = 10
  app.cache.keyboard_hwnd = nil
end

local function process_module_action_commands()
  local command = r.GetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_COMMAND_KEY) or ""
  if command == "" then return end
  r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_COMMAND_KEY, "", false)
  local action, target = command:match("^([%w_]+):(.+)$")
  -- "run" hands a module a verb of its own instead of just bringing it forward,
  -- so a single action script can dim the Control Room or fold a monitor. The
  -- module says what it understands; this only delivers.
  if action == "run" then
    local module_id, verb = target:match("^([%w_]+):(.+)$")
    local module = module_id and app.modules_by_id[module_id] or nil
    if not module then
      app.status = "Workbench module not found: " .. tostring(module_id)
    elseif type(module.handle_action) ~= "function" then
      app.status = tostring(module.title or module_id) .. " takes no actions"
    else
      local ok, err = pcall(module.handle_action, app, verb)
      if not ok then record_module_error(module_id .. ".action", err) end
    end
    return
  end
  if action == "workspace" then
    local index = tonumber(target)
    if index and index >= 1 and index <= workspaces.SLOTS then workspaces.load(math.floor(index)) end
    return
  end
  -- Sent by a second start of Workbench, which stops itself: this one comes
  -- forward instead, unfolded if auto-collapse had it folded away.
  if action == "show" then
    app.cache.focus_window = true
    if app.cache.auto_collapse_collapsed then
      app.cache.auto_collapse_collapsed = false
      app.cache.auto_collapse_force_restore = true
      app.cache.auto_collapse_last_hover_time = r.time_precise and r.time_precise() or os.clock()
    end
    app.status = "Workbench is already open"
    return
  end
  if action ~= "open" or not target or target == "" then return end
  if target == HOME_MODULE_ID or app.modules_by_id[target] then
    set_active_view(target)
    local module = app.modules_by_id[target]
    app.status = "Opened " .. tostring(module and (module.title or module.id) or "Home")
    -- Brought forward inside ImGui on every open action. The OS keyboard focus
    -- is only taken when the module asks for it by returning true from
    -- on_open_action (Plugin Browser: its search box).
    app.cache.focus_window = true
    -- Auto-collapse would otherwise keep the window folded to its strip until
    -- the mouse comes over it, with the focused field out of sight.
    if app.cache.auto_collapse_collapsed then
      app.cache.auto_collapse_collapsed = false
      app.cache.auto_collapse_force_restore = true
      app.cache.auto_collapse_last_hover_time = r.time_precise and r.time_precise() or os.clock()
    end
    -- Every module with a search field: the field takes the keyboard when the
    -- module draws it. A module without one lets the request run out, and the
    -- keyboard stays with REAPER - an open action on a control surface must
    -- not quietly take it away.
    if module and app.settings.search_focus_on_open ~= false then UI.request_search_focus(app, module.id) end
    if module and type(module.on_open_action) == "function" then
      local ok, err = pcall(module.on_open_action, app)
      if not ok then record_module_error(target .. ".open_action", err) end
    end
  else
    app.status = "Workbench module not found: " .. tostring(target)
  end
end

local function get_active_module()
  local active_id = app.settings.active_module
  if active_id == HOME_MODULE_ID then return nil end
  if app.modules_by_id[active_id] then return app.modules_by_id[active_id] end
  if app.modules[1] then
    app.settings.active_module = app.modules[1].id
    save_settings()
    return app.modules[1]
  end
end

local function get_split_module()
  local active_id = app.settings.active_module
  local split_id = app.settings.split_module
  if split_id and split_id ~= "" and split_id ~= active_id and app.modules_by_id[split_id] then return app.modules_by_id[split_id] end
  for _, module in ipairs(app.modules) do
    if module.id ~= active_id then return module end
  end
end

local function split_view_available()
  return app.settings.split_view_enabled == true and not is_home_active() and get_active_module() ~= nil and get_split_module() ~= nil
end

local function split_orientation()
  return app.settings.split_orientation == "horizontal" and "horizontal" or "vertical"
end

local function set_split_module(id)
  if not id or id == "" or id == app.settings.active_module or not app.modules_by_id[id] then return false end
  -- "Show in split view" means the other pane, and with the secondary pinned the
  -- other pane is the primary one.
  if split_pin() == "secondary" then
    set_active_view(id)
    app.settings.split_view_enabled = true
    app.status = "Opened " .. tostring(app.modules_by_id[id].title or id)
    save_settings()
    return true
  end
  app.settings.split_module = id
  app.settings.split_view_enabled = true
  app.status = "Split module: " .. tostring(app.modules_by_id[id].title or id)
  save_settings()
  return true
end

-- Which end of the window a pane sits at, so the wording follows the layout
-- instead of talking about "primary" and "secondary" at the user.
local function pane_label(slot)
  if split_orientation() == "horizontal" then
    return slot == "primary" and "left" or "right"
  end
  return slot == "primary" and "top" or "bottom"
end

local function toggle_pane_pin(slot)
  local pinned = app.settings.split_pinned_pane == slot
  app.settings.split_pinned_pane = pinned and "" or slot
  app.settings.split_pinned_return = ""
  if pinned then
    app.status = "Pane unpinned"
  else
    app.status = "Pinned the " .. pane_label(slot) .. " pane - modules now open in the other one"
  end
  save_settings()
end

local function swap_split_modules()
  local split_module = get_split_module()
  local active_id = app.settings.active_module
  if not split_module or not active_id or active_id == HOME_MODULE_ID then return end
  app.settings.split_module = active_id
  set_active_view(split_module.id, true)
  -- The pin travels with the module rather than staying on the pane, so a swap
  -- moves what you pinned instead of pinning whatever landed there.
  local pin = app.settings.split_pinned_pane
  if pin == "primary" then
    app.settings.split_pinned_pane = "secondary"
  elseif pin == "secondary" then
    app.settings.split_pinned_pane = "primary"
  end
  app.settings.split_view_enabled = true
  app.status = "Split panes swapped"
  save_settings()
end

local function calc_text_width(value)
  if r.ImGui_CalcTextSize then
    local width = r.ImGui_CalcTextSize(ctx, tostring(value or ""))
    return tonumber(width) or 0
  end
  return #(tostring(value or "")) * 7
end

local function clamp(value, min_value, max_value)
  value = tonumber(value) or 0
  if value < min_value then return min_value end
  if value > max_value then return max_value end
  return value
end

local function split_rgba(color)
  color = math.floor(tonumber(color) or 0)
  if color < 0 then color = color + 0x100000000 end
  local red = math.floor(color / 0x1000000) % 0x100
  local green = math.floor(color / 0x10000) % 0x100
  local blue = math.floor(color / 0x100) % 0x100
  local alpha = color % 0x100
  return red, green, blue, alpha
end

local function rgba(red, green, blue, alpha)
  red = math.floor(clamp(red, 0, 255) + 0.5)
  green = math.floor(clamp(green, 0, 255) + 0.5)
  blue = math.floor(clamp(blue, 0, 255) + 0.5)
  alpha = math.floor(clamp(alpha or 255, 0, 255) + 0.5)
  return red * 0x1000000 + green * 0x10000 + blue * 0x100 + alpha
end

local function blend_color(first, second, amount)
  amount = clamp(amount, 0, 1)
  local ar, ag, ab, aa = split_rgba(first)
  local br, bg, bb, ba = split_rgba(second)
  return rgba(ar + (br - ar) * amount, ag + (bg - ag) * amount, ab + (bb - ab) * amount, aa + (ba - aa) * amount)
end

local function color_luminance(color)
  local red, green, blue = split_rgba(color)
  return (0.2126 * red + 0.7152 * green + 0.0722 * blue) / 255
end

local function contrast_from_background(background, amount)
  local target = color_luminance(background) > 0.5 and 0x000000FF or 0xFFFFFFFF
  return blend_color(background, target, amount)
end

local function ellipsize_text(value, max_width)
  value = tostring(value or "")
  if value == "" or calc_text_width(value) <= max_width then return value end
  -- Whole characters. Dropping one byte splits a Cyrillic or accented letter and
  -- the half left over is drawn as a placeholder box.
  while #value > 1 and calc_text_width(value .. "...") > max_width do
    local cut = #value
    while cut > 1 and value:byte(cut) >= 0x80 and value:byte(cut) < 0xC0 do cut = cut - 1 end
    value = value:sub(1, cut - 1)
  end
  return value .. "..."
end

local function card_title_lines(title, max_width)
  local lines = { "", "" }
  local line_index = 1
  for token in tostring(title or ""):gmatch("%S+") do
    local candidate = lines[line_index] == "" and token or (lines[line_index] .. " " .. token)
    if calc_text_width(candidate) > max_width and lines[line_index] ~= "" then
      line_index = math.min(2, line_index + 1)
      candidate = lines[line_index] == "" and token or (lines[line_index] .. " " .. token)
    end
    lines[line_index] = candidate
  end
  lines[1] = ellipsize_text(lines[1], max_width)
  lines[2] = ellipsize_text(lines[2], max_width)
  return lines
end

local function fallback_icon_text(module)
  local icon = tostring(module and module.icon or "")
  if icon ~= "" then return icon end
  local text = tostring(module and (module.title or module.id) or "")
  local result = ""
  for token in text:gmatch("%S+") do result = result .. token:sub(1, 1):upper() end
  if result == "" then result = "?" end
  return result:sub(1, 3)
end

local function draw_home_icon(draw_list, x, y, size, color)
  local left = x + size * 0.2
  local right = x + size * 0.8
  local top = y + size * 0.25
  local mid = y + size * 0.48
  local bottom = y + size * 0.82
  r.ImGui_DrawList_AddLine(draw_list, left, mid, x + size * 0.5, top, color, 2)
  r.ImGui_DrawList_AddLine(draw_list, x + size * 0.5, top, right, mid, color, 2)
  r.ImGui_DrawList_AddRect(draw_list, left + 2, mid, right - 2, bottom, color, 2, 0, 2)
  r.ImGui_DrawList_AddLine(draw_list, x + size * 0.48, bottom, x + size * 0.48, y + size * 0.64, color, 2)
  r.ImGui_DrawList_AddLine(draw_list, x + size * 0.48, y + size * 0.64, x + size * 0.62, y + size * 0.64, color, 2)
  r.ImGui_DrawList_AddLine(draw_list, x + size * 0.62, y + size * 0.64, x + size * 0.62, bottom, color, 2)
end

local function draw_split_icon(draw_list, x, y, size, color)
  local left = x + size * 0.2
  local right = x + size * 0.8
  local top = y + size * 0.2
  local bottom = y + size * 0.8
  local mid = y + size * 0.5
  r.ImGui_DrawList_AddRect(draw_list, left, top, right, mid - 2, color, 2, 0, 2)
  r.ImGui_DrawList_AddRect(draw_list, left, mid + 2, right, bottom, color, 2, 0, 2)
end

-- A thumbtack: head, collar and needle. Filled once the pane is pinned so the
-- state reads at a glance from across the window, outlined while it is only an
-- offer to pin.
local function draw_pin_icon(draw_list, cx, cy, size, color, filled)
  local head = size * 0.30
  local head_y = cy - size * 0.18
  local collar = size * 0.34
  if filled then
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, head_y, head, color, 12)
    r.ImGui_DrawList_AddRectFilled(draw_list, cx - collar, head_y + head * 0.55, cx + collar, head_y + head * 0.55 + size * 0.13, color, 1)
  else
    r.ImGui_DrawList_AddCircle(draw_list, cx, head_y, head, color, 12, 1.3)
    r.ImGui_DrawList_AddLine(draw_list, cx - collar, head_y + head * 0.9, cx + collar, head_y + head * 0.9, color, 1.3)
  end
  r.ImGui_DrawList_AddLine(draw_list, cx, head_y + head * 0.9, cx, cy + size * 0.5, color, filled and 1.8 or 1.3)
end

local function draw_module_icon(draw_list, module, cx, cy, size, color)
  local id = module and module.id or ""
  if ModuleIcons.draw(app, draw_list, id, cx, cy, size, color) then return end
  local s = size / 48
  local left = cx - size * 0.5
  local right = cx + size * 0.5
  local top = cy - size * 0.5
  local bottom = cy + size * 0.5
  local function L(o) return left + o * s end
  local function R(o) return right - o * s end
  local function T(o) return top + o * s end
  local function B(o) return bottom - o * s end
  local function MX(o) return cx + (o or 0) * s end
  local function MY(o) return cy + (o or 0) * s end
  local function W(t) return math.max(1, (t or 1) * s) end
  local function RD(rd) return (rd or 1) * s end
  if id == "project_overview" then
    r.ImGui_DrawList_AddCircle(draw_list, cx, cy, size * 0.34, color, 32, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, T(16), RD(2.2), color, 12)
    r.ImGui_DrawList_AddLine(draw_list, cx, MY(-2), cx, B(14), color, W(3))
    r.ImGui_DrawList_AddLine(draw_list, MX(-5), MY(-2), cx, MY(-2), color, W(3))
    r.ImGui_DrawList_AddLine(draw_list, MX(-5), B(14), MX(5), B(14), color, W(3))
  elseif id == "navigator" then
    r.ImGui_DrawList_AddRect(draw_list, L(8), T(11), R(8), B(11), color, RD(2), 0, W(1.6))
    r.ImGui_DrawList_AddLine(draw_list, L(8), T(15), R(8), T(15), color, W(1.2))
    r.ImGui_DrawList_AddRectFilled(draw_list, MX(-6), MY(-1), MX(1), MY(3), color, RD(1))
    r.ImGui_DrawList_AddRect(draw_list, MX(-2), T(16), R(11), B(14), color, RD(1.5), 0, W(1.6))
  elseif id == "timepiece" then
    r.ImGui_DrawList_AddCircle(draw_list, cx, cy, size * 0.34, color, 32, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, cy, RD(2.4), color, 12)
    r.ImGui_DrawList_AddLine(draw_list, cx, cy, cx, T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, cy, R(16), MY(7), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, T(10), cx, T(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, B(14), cx, B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(10), cy, L(14), cy, color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(14), cy, R(10), cy, color, W(2))
  elseif id == "transport" then
    r.ImGui_DrawList_AddRect(draw_list, L(6), T(10), R(6), B(10), color, RD(6), 0, W(2))
    r.ImGui_DrawList_AddTriangleFilled(draw_list, L(18), T(18), L(18), B(18), R(16), cy, color)
  elseif id == "action_browser" then
    r.ImGui_DrawList_AddRect(draw_list, L(7), T(9), R(7), B(9), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), T(18), L(20), MY(-1), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(20), MY(-1), L(14), MY(8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(25), MY(8), L(34), MY(8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), B(17), R(16), B(17), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), B(10), R(24), B(10), color, W(2))
  elseif id == "action_clipboard" then
    r.ImGui_DrawList_AddRect(draw_list, L(9), T(10), R(9), B(5), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddRect(draw_list, MX(-10), T(5), MX(10), T(15), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(17), T(25), L(21), T(29), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(21), T(29), L(27), T(20), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(32), T(26), R(16), T(26), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(17), T(36), L(21), T(40), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(21), T(40), L(27), T(31), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(32), T(37), R(16), T(37), color, W(2))
  elseif id == "script_launcher" then
    r.ImGui_DrawList_AddRect(draw_list, L(7), T(8), R(7), B(8), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(17), T(16), L(17), B(16), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(17), T(16), R(16), cy, color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(16), cy, L(17), B(16), color, W(2))
  elseif id == "track_recall" then
    r.ImGui_DrawList_AddLine(draw_list, L(14), T(8), R(14), T(8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), B(8), R(14), B(8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(16), T(10), R(16), B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(16), T(10), L(16), B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(20), T(15), cx, MY(-2), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(20), T(15), cx, MY(-2), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, MY(3), L(21), B(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, MY(3), R(21), B(14), color, W(2))
  elseif id == "time_machine" then
    -- A clock face with an arrow running back around it.
    r.ImGui_DrawList_PathArcTo(draw_list, cx, cy, size * 0.34, math.pi * 0.95, math.pi * 2.55, 24)
    r.ImGui_DrawList_PathStroke(draw_list, color, 0, W(2))
    r.ImGui_DrawList_AddTriangleFilled(draw_list, L(6), MY(-1), L(15), MY(-1), L(10.5), MY(6), color)
    r.ImGui_DrawList_AddLine(draw_list, cx, cy, cx, T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, cy, MX(7), MY(5), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, cy, RD(2), color, 12)
  elseif id == "idea_vault" then
    r.ImGui_DrawList_AddCircle(draw_list, cx, T(19), RD(9), color, 24, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-4), T(27), MX(-4), B(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(4), T(27), MX(4), B(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-5), B(14), MX(5), B(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-4), B(10), MX(4), B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), B(7), MX(2), B(7), color, W(2))
  elseif id == "cue" then
    r.ImGui_DrawList_AddRect(draw_list, L(15), T(6), R(15), B(6), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, T(14), RD(4), color, 16)
    r.ImGui_DrawList_AddCircle(draw_list, cx, cy, RD(4), color, 16, W(1.5))
    r.ImGui_DrawList_AddCircle(draw_list, cx, B(14), RD(4), color, 16, W(1.5))
  elseif id == "track_list" then
    for row = -1, 1 do
      local y = MY(row * 8)
      r.ImGui_DrawList_AddLine(draw_list, L(9), y, MX(2), y, color, W(2))
      r.ImGui_DrawList_AddRectFilled(draw_list, MX(6), y - 2 * s, R(9), y + 2 * s, color, RD(1))
    end
  elseif id == "track_tags" then
    r.ImGui_DrawList_AddLine(draw_list, L(10), T(14), R(16), T(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(16), T(14), R(8), cy, color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(8), cy, R(16), B(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(16), B(14), L(10), B(14), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(10), B(14), L(10), T(14), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, L(18), cy, RD(3), color, 12)
    r.ImGui_DrawList_AddLine(draw_list, MX(-4), MY(-7), MX(9), MY(6), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(3), MY(-7), MX(-4), cy, color, W(2))
  elseif id == "automation_item_manager" then
    r.ImGui_DrawList_AddLine(draw_list, L(6), B(12), MX(-8), MY(7), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-8), MY(7), MX(7), MY(-8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(7), MY(-8), R(7), T(14), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, L(6), B(12), RD(4), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, MX(-8), MY(7), RD(4), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, MX(7), MY(-8), RD(4), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, R(7), T(14), RD(4), color, 12)
  elseif id == "control_room" then
    r.ImGui_DrawList_AddRect(draw_list, L(8), T(8), R(8), B(8), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(17), B(13), L(17), T(18), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, cx, B(13), cx, T(13), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(17), B(13), R(17), T(23), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, L(17), MY(6), RD(4), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, cx, MY(-4), RD(4), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, R(17), MY(10), RD(4), color, 12)
  elseif id == "send_studio" then
    r.ImGui_DrawList_AddCircleFilled(draw_list, L(12), cy, RD(4), color, 16)
    r.ImGui_DrawList_AddLine(draw_list, L(15), cy, MX(-2), cy, color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), cy, MX(-2), T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), cy, MX(-2), B(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), T(15), R(13), T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), B(15), R(13), B(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(17), T(11), R(11), T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(17), T(19), R(11), T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(17), B(19), R(11), B(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(17), B(11), R(11), B(15), color, W(2))
  elseif id == "instrument_rack" then
    r.ImGui_DrawList_AddRect(draw_list, L(7), T(8), R(7), B(8), color, RD(3), 0, W(2))
    for index = 0, 3 do
      local key_x = L(12 + index * 9)
      r.ImGui_DrawList_AddLine(draw_list, key_x, cy, key_x, B(10), color, W(2))
    end
    r.ImGui_DrawList_AddLine(draw_list, L(8), cy, R(8), cy, color, W(2))
  elseif id == "instrument_rack_horizontal" then
    r.ImGui_DrawList_AddRect(draw_list, L(8), T(7), R(8), B(7), color, RD(3), 0, W(2))
    for index = 0, 3 do
      local key_y = T(12 + index * 9)
      r.ImGui_DrawList_AddLine(draw_list, cx, key_y, R(10), key_y, color, W(2))
    end
    r.ImGui_DrawList_AddLine(draw_list, cx, T(8), cx, B(8), color, W(2))
  elseif id == "fx_chain_builder" then
    r.ImGui_DrawList_AddRect(draw_list, L(6), MY(-13), R(6), MY(13), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddRect(draw_list, L(10), MY(-6), L(20), MY(4), color, RD(2), 0, W(2))
    r.ImGui_DrawList_AddRect(draw_list, L(23), MY(-6), L(33), MY(4), color, RD(2), 0, W(2))
  elseif id == "fx_groups" then
    r.ImGui_DrawList_AddRect(draw_list, L(7), MY(-13), L(19), MY(-1), color, RD(3), 0, W(2))
    r.ImGui_DrawList_AddRect(draw_list, R(7), MY(1), R(19), MY(13), color, RD(3), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(19), MY(-7), R(19), MY(7), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, L(19), MY(-7), RD(3), color, 12)
    r.ImGui_DrawList_AddCircleFilled(draw_list, R(19), MY(7), RD(3), color, 12)
  elseif id == "notes" then
    r.ImGui_DrawList_AddRect(draw_list, L(8), T(5), R(8), B(5), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), T(15), R(14), T(15), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), T(25), R(18), T(25), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(14), T(35), R(22), T(35), color, W(2))
  elseif id == "plugin_browser" then
    r.ImGui_DrawList_AddRect(draw_list, L(11), MY(-13), R(13), MY(13), color, RD(4), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(13), MY(-6), R(6), MY(-6), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(13), MY(6), R(6), MY(6), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(6), cy, L(11), cy, color, W(2))
  elseif id == "media_browser" then
    r.ImGui_DrawList_AddRect(draw_list, L(6), T(9), R(6), B(9), color, RD(4), 0, W(2))
    for index = 0, 3 do
      local film_x = L(12 + index * 9)
      r.ImGui_DrawList_AddLine(draw_list, film_x, T(10), film_x, T(17), color, W(2))
      r.ImGui_DrawList_AddLine(draw_list, film_x, B(17), film_x, B(10), color, W(2))
    end
    r.ImGui_DrawList_AddLine(draw_list, L(14), cy, MX(-6), MY(-8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-6), MY(-8), MX(6), MY(8), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(6), MY(8), R(14), cy, color, W(2))
  elseif id == "arrange_bg_presets" then
    r.ImGui_DrawList_AddRect(draw_list, L(6), T(9), R(6), B(9), color, RD(3), 0, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(7), MY(-7), R(7), MY(-7), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(7), MY(4), R(7), MY(4), color, W(2))
    for index = 0, 2 do
      local grid_x = L(15 + index * 11)
      r.ImGui_DrawList_AddLine(draw_list, grid_x, T(12), grid_x, B(12), color, W(1))
    end
  elseif id == "sidechain" then
    -- Two waveforms: one ducking under the other where they meet.
    r.ImGui_DrawList_AddLine(draw_list, L(8), MY(-9), L(18), MY(-9), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(18), MY(-9), MX(-2), MY(-2), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-2), MY(-2), MX(6), MY(-2), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(6), MY(-2), MX(12), MY(-9), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(12), MY(-9), R(8), MY(-9), color, W(2))
    r.ImGui_DrawList_AddCircleFilled(draw_list, MX(2), MY(9), RD(3), color, 12)
    r.ImGui_DrawList_AddLine(draw_list, L(8), MY(9), MX(-2), MY(9), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(6), MY(9), R(8), MY(9), color, W(2))
  elseif id == "render_hub" then
    r.ImGui_DrawList_AddLine(draw_list, cx, T(10), cx, MY(4), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(-7), MY(-3), cx, MY(4), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, MX(7), MY(-3), cx, MY(4), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(10), B(17), L(10), B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, L(10), B(10), R(10), B(10), color, W(2))
    r.ImGui_DrawList_AddLine(draw_list, R(10), B(17), R(10), B(10), color, W(2))
  elseif id == "calculator" then
    r.ImGui_DrawList_AddRect(draw_list, L(8), T(6), R(8), B(6), color, RD(3), 0, W(2))
    r.ImGui_DrawList_AddRect(draw_list, L(13), T(11), R(13), T(22), color, RD(2), 0, W(1))
    for by = 0, 1 do
      for bx = 0, 2 do
        r.ImGui_DrawList_AddCircleFilled(draw_list, L(17 + bx * 8), MY(7 + by * 9), RD(2), color, 10)
      end
    end
  else
    local icon = fallback_icon_text(module)
    r.ImGui_DrawList_AddCircle(draw_list, cx, cy, size * 0.34, color, 32, W(2))
    local text_w = calc_text_width(icon)
    r.ImGui_DrawList_AddText(draw_list, cx - text_w * 0.5, cy - r.ImGui_GetTextLineHeight(ctx) * 0.5, color, icon)
  end
end

local function draw_module_card(module, card_width, card_height)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local active = app.settings.active_module == module.id
  r.ImGui_PushID(ctx, module.id)
  local clicked = r.ImGui_InvisibleButton(ctx, "##home_module_card", card_width, card_height)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local x1, y1 = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  local bg = active and Theme.colors.accent_soft or (hovered and Theme.colors.frame_hover or Theme.colors.frame_bg)
  local border = active and Theme.colors.accent or Theme.colors.border
  local icon_color = Theme.text_for_background(bg, (hovered or active) and Theme.colors.accent or Theme.colors.text_dim, nil, 3)
  local title_color = Theme.text_for_background(bg, Theme.colors.text, nil, 4.5)
  local pad = UIScale.round(7)
  local icon_size = UIScale.round(48)
  r.ImGui_DrawList_AddRectFilled(draw_list, x1, y1, x2, y2, bg, UIScale.px(6))
  r.ImGui_DrawList_AddRect(draw_list, x1, y1, x2, y2, border, UIScale.px(6), 0, active and UIScale.px(1.6) or UIScale.px(0.8))
  draw_module_icon(draw_list, module, (x1 + x2) * 0.5, y1 + UIScale.round(36), icon_size, icon_color)
  local title = tostring(module.title or module.id or "Module")
  local lines = card_title_lines(title, card_width - pad * 2)
  local line_h = r.ImGui_GetTextLineHeight(ctx)
  local text_y = y2 - UIScale.round(12) - line_h * ((lines[2] ~= "" and 2 or 1))
  r.ImGui_DrawList_PushClipRect(draw_list, x1 + pad, y1 + UIScale.round(5), x2 - pad, y2 - UIScale.round(5), true)
  for index = 1, 2 do
    if lines[index] ~= "" then
      local text_w = calc_text_width(lines[index])
      r.ImGui_DrawList_AddText(draw_list, x1 + math.max(pad, (card_width - text_w) * 0.5), text_y + (index - 1) * line_h, title_color, lines[index])
    end
  end
  r.ImGui_DrawList_PopClipRect(draw_list)
  if not module.synthetic and r.ImGui_BeginDragDropSource and r.ImGui_SetDragDropPayload then
    local source_flags = r.ImGui_DragDropFlags_SourceNoPreviewTooltip and r.ImGui_DragDropFlags_SourceNoPreviewTooltip() or 0
    if r.ImGui_BeginDragDropSource(ctx, source_flags) then
      r.ImGui_SetDragDropPayload(ctx, MODULE_REORDER_PAYLOAD, module.id)
      r.ImGui_Text(ctx, title)
      r.ImGui_EndDragDropSource(ctx)
    end
  end
  if not module.synthetic and r.ImGui_BeginDragDropTarget and r.ImGui_AcceptDragDropPayload and r.ImGui_BeginDragDropTarget(ctx) then
    r.ImGui_DrawList_AddRect(draw_list, x1 + 2, y1 + 2, x2 - 2, y2 - 2, Theme.colors.accent, 6, 0, 2)
    local ok, payload = r.ImGui_AcceptDragDropPayload(ctx, MODULE_REORDER_PAYLOAD)
    if ok and payload and payload ~= module.id then app.cache.pending_module_reorder = { source = payload, target = module.id } end
    r.ImGui_EndDragDropTarget(ctx)
  end
  if clicked then
    if module.on_click then module.on_click() else set_active_view(module.id) end
  end
  if hovered then r.ImGui_SetTooltip(ctx, title .. (module.synthetic and "" or "\nDrag to reorder")) end
  r.ImGui_PopID(ctx)
end

local function draw_home_view()
  local _, available_h = r.ImGui_GetContentRegionAvail(ctx)
  local status_h = app.settings.show_status and UI.info_line_height(ctx) or 0
  local content_h = math.max(40, (available_h or 240) - status_h)
  local child_visible = r.ImGui_BeginChild(ctx, "##home_module_tiles", 0, content_h, 0)
  if child_visible then
    local avail_w = r.ImGui_GetContentRegionAvail(ctx) or 1
    local gap = UIScale.gap(10)
    local min_card_w = UIScale.round(118)
    local columns = math.max(1, math.floor((avail_w + gap) / (min_card_w + gap)))
    local card_w = math.max(1, math.floor((avail_w - gap * (columns - 1)) / columns))
    while columns > 1 and card_w < min_card_w do
      columns = columns - 1
      card_w = math.max(1, math.floor((avail_w - gap * (columns - 1)) / columns))
    end
    local card_h = math.max(UIScale.round(104), math.ceil(r.ImGui_GetTextLineHeight(ctx) * 5.8))
    local visible_index = 0
    for _, module in ipairs(app.modules) do
      if not is_module_hidden(module.id) then
        visible_index = visible_index + 1
        draw_module_card(module, card_w, card_h)
        if visible_index % columns ~= 0 then r.ImGui_SameLine(ctx, 0, gap) end
      end
    end
    if horizontal_rack_entry_visible() then
      visible_index = visible_index + 1
      draw_module_card(HORIZONTAL_RACK_ENTRY, card_w, card_h)
      if visible_index % columns ~= 0 then r.ImGui_SameLine(ctx, 0, gap) end
    end
    local pending = app.cache.pending_module_reorder
    if pending then
      app.cache.pending_module_reorder = nil
      move_module_to_target(pending.source, pending.target)
    end
    r.ImGui_EndChild(ctx)
  end
end

local function draw_top_bar()
  local active_module = get_active_module()
  local title = is_home_active() and "Home" or tostring(active_module and (active_module.title or active_module.id) or "Module")
  local pin_active = app.settings.auto_collapse_keep_expanded == true
  local window_buttons = {
    { id = "pin", icon = "pin", on = pin_active, tip = pin_active and "Allow auto-collapse" or "Keep Workbench expanded" },
    { id = "settings", icon = "gear", on = app.cache.preferences_open == true, tip = "Settings" },
    { id = "close", icon = "close", tip = "Close" }
  }
  local title_bar = app.settings.show_title_bar ~= false
  local home_size = r.ImGui_GetFrameHeight(ctx)
  local gap = UIScale.gap(6)
  local clicked = nil
  -- Without the title bar the window buttons stand at the end of the module row.
  -- combo_w: what is left for the dropdown; under the minimum it is a button.
  local buttons_x, buttons_y, combo_w, module_button_w
  local button_gap, button_divider = UIScale.round(2), UIScale.round(9)
  local function draw_window_buttons()
    local x = buttons_x
    for index, button in ipairs(window_buttons) do
      if index == #window_buttons then
        local line_x = math.floor(x - button_gap + button_divider * 0.5) + 0.5
        r.ImGui_DrawList_AddLine(r.ImGui_GetWindowDrawList(ctx), line_x, buttons_y + home_size * 0.22, line_x, buttons_y + home_size * 0.78, Theme.colors.border, 1)
        x = x - button_gap + button_divider
      end
      if UI.icon_button(ctx, "title_" .. button.id, button.icon, x, buttons_y, home_size, button.on, button.tip) then clicked = button.id end
      x = x + home_size + button_gap
    end
  end
  if title_bar then
    clicked = UI.title_row(ctx, SCRIPT_NAME, window_buttons)
  else
    local row_x, row_y = r.ImGui_GetCursorScreenPos(ctx)
    local row_w = r.ImGui_GetContentRegionAvail(ctx)
    local buttons_w = #window_buttons * home_size + (#window_buttons - 2) * button_gap + button_divider
    -- A floating window is moved by an empty spot, and this row has none left.
    -- The grip is one: a Dummy never takes the mouse, so ImGui moves the window
    -- itself and dropping it on a docker still works.
    local docked = r.ImGui_IsWindowDocked and r.ImGui_IsWindowDocked(ctx)
    local grip_w = (docked or app.settings.auto_collapse == true) and 0 or UIScale.round(10)
    module_button_w = home_size + UIScale.round(12)
    buttons_x, buttons_y = row_x + row_w - buttons_w, row_y
    combo_w = row_w - (grip_w > 0 and grip_w + gap or 0) - (home_size + gap) * 2 - gap - buttons_w
    if combo_w < module_button_w then
      -- too narrow for one row: the window buttons keep a row of their own
      buttons_x = math.max(row_x, buttons_x)
      draw_window_buttons()
      combo_w = combo_w + gap + buttons_w
      buttons_x = nil
    end
    if grip_w > 0 then
      local grip_x, grip_y = r.ImGui_GetCursorScreenPos(ctx)
      r.ImGui_Dummy(ctx, grip_w, home_size)
      local grip_hovered = r.ImGui_IsItemHovered(ctx)
      local grip_color = grip_hovered and Theme.colors.text or Theme.colors.text_dim
      local dot, step = UIScale.px(1.2), UIScale.round(5)
      for column = 0, 1 do
        for line = -1, 1 do
          r.ImGui_DrawList_AddCircleFilled(r.ImGui_GetWindowDrawList(ctx), grip_x + grip_w * 0.5 + (column - 0.5) * step, grip_y + home_size * 0.5 + line * step, dot, grip_color)
        end
      end
      if grip_hovered then
        if r.ImGui_SetMouseCursor and r.ImGui_MouseCursor_ResizeAll then r.ImGui_SetMouseCursor(ctx, r.ImGui_MouseCursor_ResizeAll()) end
        r.ImGui_SetTooltip(ctx, "Drag to move Workbench")
      end
      r.ImGui_SameLine(ctx, 0, gap)
    end
  end
  local function handle_window_button()
    if clicked == "pin" then
      app.settings.auto_collapse_keep_expanded = not pin_active
      if app.settings.auto_collapse_keep_expanded then
        app.cache.auto_collapse_collapsed = false
        app.cache.auto_collapse_force_restore = true
        app.status = "Workbench pinned open"
      else
        app.cache.auto_collapse_last_hover_time = r.time_precise and r.time_precise() or os.clock()
        app.status = "Workbench auto-collapse active"
      end
      save_settings()
    elseif clicked == "settings" then
      if app.cache.preferences_open then app.cache.preferences_open = false else app.settings_panel = "preferences" end
    elseif clicked == "close" then
      app.close_requested = true
    end
  end
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local home_x, home_y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_InvisibleButton(ctx, "##tk_workbench_home", home_size, home_size) then set_active_view(HOME_MODULE_ID) end
  local home_hovered = r.ImGui_IsItemHovered(ctx)
  local home_color = (is_home_active() or home_hovered) and Theme.colors.accent or Theme.colors.text_dim
  r.ImGui_DrawList_AddRectFilled(draw_list, home_x, home_y, home_x + home_size, home_y + home_size, is_home_active() and Theme.colors.accent_soft or Theme.colors.frame_bg, UIScale.px(4))
  r.ImGui_DrawList_AddRect(draw_list, home_x, home_y, home_x + home_size, home_y + home_size, home_hovered and Theme.colors.accent or Theme.colors.border, UIScale.px(4), 0, UIScale.px(1))
  local icon_inset = UIScale.round(3)
  draw_home_icon(draw_list, home_x + icon_inset, home_y + icon_inset, home_size - icon_inset * 2, home_color)
  if home_hovered then r.ImGui_SetTooltip(ctx, "Home") end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  local split_x, split_y = r.ImGui_GetCursorScreenPos(ctx)
  local split_clicked = r.ImGui_InvisibleButton(ctx, "##tk_workbench_split", home_size, home_size)
  local split_right_clicked = r.ImGui_IsItemClicked and r.ImGui_IsItemClicked(ctx, 1)
  if split_clicked then r.ImGui_OpenPopup(ctx, "##tk_workbench_split_menu") end
  if split_right_clicked then
    local enabled = app.settings.split_view_enabled == true
    app.settings.split_view_enabled = not enabled
    app.status = app.settings.split_view_enabled and "Split view enabled" or "Split view disabled"
    save_settings()
  end
  local split_hovered = r.ImGui_IsItemHovered(ctx)
  local split_active = split_view_available()
  local split_color = (split_active or split_hovered) and Theme.colors.accent or Theme.colors.text_dim
  r.ImGui_DrawList_AddRectFilled(draw_list, split_x, split_y, split_x + home_size, split_y + home_size, split_active and Theme.colors.accent_soft or Theme.colors.frame_bg, UIScale.px(4))
  r.ImGui_DrawList_AddRect(draw_list, split_x, split_y, split_x + home_size, split_y + home_size, split_hovered and Theme.colors.accent or Theme.colors.border, UIScale.px(4), 0, UIScale.px(1))
  draw_split_icon(draw_list, split_x + icon_inset, split_y + icon_inset, home_size - icon_inset * 2, split_color)
  if split_hovered then r.ImGui_SetTooltip(ctx, "Split view\nRight-click: toggle on/off") end
  if r.ImGui_BeginPopup(ctx, "##tk_workbench_split_menu") then
    local enabled = app.settings.split_view_enabled == true
    local changed, value = r.ImGui_Checkbox(ctx, "Split View", enabled)
    if changed then
      app.settings.split_view_enabled = value
      app.status = value and "Split view enabled" or "Split view disabled"
      save_settings()
    end
    r.ImGui_Separator(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Secondary")
    for _, candidate in ipairs(app.modules) do
      if candidate.id ~= app.settings.active_module and not is_module_hidden(candidate.id) then
        local selected = app.settings.split_module == candidate.id
        if r.ImGui_Selectable(ctx, candidate.title or candidate.id, selected) then set_split_module(candidate.id) end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
    end
    r.ImGui_Separator(ctx)
    for _, slot in ipairs({ "primary", "secondary" }) do
      local label = "Keep " .. pane_label(slot) .. " pane"
      if r.ImGui_MenuItem(ctx, label, nil, app.settings.split_pinned_pane == slot, enabled) then
        toggle_pane_pin(slot)
      end
    end
    r.ImGui_Separator(ctx)
    local is_horizontal = split_orientation() == "horizontal"
    if r.ImGui_MenuItem(ctx, "Side by side", nil, is_horizontal) then
      app.settings.split_orientation = is_horizontal and "vertical" or "horizontal"
      app.status = is_horizontal and "Split stacked" or "Split side by side"
      save_settings()
    end
    if r.ImGui_MenuItem(ctx, "Swap panes", nil, false, split_view_available()) then swap_split_modules() end
    if r.ImGui_MenuItem(ctx, "Close split", nil, false, enabled) then
      app.settings.split_view_enabled = false
      app.status = "Split view disabled"
      save_settings()
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_BeginMenu(ctx, "Workspaces") then
      local any_saved = false
      for index = 1, workspaces.SLOTS do
        local entry = workspaces.get(index)
        if entry then
          any_saved = true
          if r.ImGui_MenuItem(ctx, workspaces.label(index) .. "##tk_workbench_workspace_load_" .. index, nil, false) then workspaces.load(index) end
          if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, workspaces.describe(entry) .. "\nAction: TK Workbench: Open workspace " .. index) end
        end
      end
      if not any_saved then r.ImGui_TextColored(ctx, Theme.colors.text_dim, "No workspaces saved yet") end
      r.ImGui_Separator(ctx)
      local can_save = not is_home_active() and get_active_module() ~= nil
      if r.ImGui_BeginMenu(ctx, "Save current layout to", can_save) then
        r.ImGui_SetNextItemWidth(ctx, UIScale.round(200))
        local name_changed, name_value = r.ImGui_InputTextWithHint(ctx, "##tk_workbench_workspace_name", "Name, e.g. Monitoring", app.cache.workspace_name or "")
        if name_changed then app.cache.workspace_name = name_value end
        local secondary = split_view_available() and get_split_module() or nil
        for index = 1, workspaces.SLOTS do
          if r.ImGui_MenuItem(ctx, workspaces.label(index) .. "##tk_workbench_workspace_save_" .. index) then
            -- No name typed while overwriting keeps the slot's old name, so a
            -- quick re-save does not wipe a label the user once gave it.
            local name = app.cache.workspace_name or ""
            local existing = workspaces.get(index)
            if name:match("^%s*$") and existing then name = existing.name or "" end
            if workspaces.save(index, name, secondary and secondary.id or nil, secondary ~= nil) then app.cache.workspace_name = "" end
          end
        end
        r.ImGui_EndMenu(ctx)
      end
      if r.ImGui_BeginMenu(ctx, "Clear", any_saved) then
        for index = 1, workspaces.SLOTS do
          if workspaces.get(index) and r.ImGui_MenuItem(ctx, workspaces.label(index) .. "##tk_workbench_workspace_clear_" .. index) then workspaces.clear(index) end
        end
        r.ImGui_EndMenu(ctx)
      end
      r.ImGui_EndMenu(ctx)
    end
    r.ImGui_EndPopup(ctx)
  end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  local combo_flags = r.ImGui_ComboFlags_HeightLargest and r.ImGui_ComboFlags_HeightLargest() or 0
  -- with_icons: the list of the module button, where the icon is the only name
  -- the closed button shows
  local function draw_module_list(with_icons)
    local row_h = r.ImGui_GetTextLineHeight(ctx)
    local function entry(module, selected)
      if with_icons then
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        r.ImGui_Dummy(ctx, row_h, row_h)
        draw_module_icon(r.ImGui_GetWindowDrawList(ctx), module, x + row_h * 0.5, y + row_h * 0.5, row_h, selected and Theme.colors.accent or Theme.colors.text_dim)
        r.ImGui_SameLine(ctx, 0, gap)
      end
      return r.ImGui_Selectable(ctx, module.title or module.id, selected)
    end
    for _, candidate in ipairs(app.modules) do
      if not is_module_hidden(candidate.id) or app.settings.active_module == candidate.id then
        local selected = app.settings.active_module == candidate.id
        if entry(candidate, selected) then
          set_active_view(candidate.id)
        end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
    end
    if horizontal_rack_entry_visible() then
      if entry(HORIZONTAL_RACK_ENTRY, false) then
        open_horizontal_rack()
      end
    end
  end
  if title_bar or combo_w >= UIScale.round(90) then
    r.ImGui_PushItemWidth(ctx, title_bar and -1 or combo_w)
    if r.ImGui_BeginCombo(ctx, "##tk_workbench_module_select", title, combo_flags) then
      draw_module_list(false)
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopItemWidth(ctx)
  else
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, "##tk_workbench_module_button", module_button_w, home_size) then r.ImGui_OpenPopup(ctx, "##tk_workbench_module_list") end
    local hovered = r.ImGui_IsItemHovered(ctx)
    local opened = r.ImGui_IsPopupOpen and r.ImGui_IsPopupOpen(ctx, "##tk_workbench_module_list") or false
    local color = (hovered or opened) and Theme.colors.accent or Theme.colors.text
    r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + module_button_w, y + home_size, hovered and Theme.colors.frame_hover or Theme.colors.frame_bg, UIScale.px(4))
    r.ImGui_DrawList_AddRect(draw_list, x, y, x + module_button_w, y + home_size, (hovered or opened) and Theme.colors.accent or Theme.colors.border, UIScale.px(4), 0, UIScale.px(1))
    local icon_x, middle = x + home_size * 0.5, y + home_size * 0.5
    if active_module and not is_home_active() then
      draw_module_icon(draw_list, active_module, icon_x, middle, home_size - icon_inset * 2, color)
    else
      -- Home is open and has its own button already: a list
      for line = -1, 1 do
        local line_y = middle + line * home_size * 0.2
        r.ImGui_DrawList_AddLine(draw_list, icon_x - home_size * 0.26, line_y, icon_x + home_size * 0.26, line_y, color, UIScale.px(1.5))
      end
    end
    local arrow_x, arrow = x + module_button_w - UIScale.round(8), UIScale.round(3)
    r.ImGui_DrawList_AddTriangleFilled(draw_list, arrow_x - arrow, middle - arrow * 0.5, arrow_x + arrow, middle - arrow * 0.5, arrow_x, middle + arrow * 0.8, color)
    if hovered and not opened then r.ImGui_SetTooltip(ctx, is_home_active() and "Choose a module" or title) end
    if opened then r.ImGui_SetNextWindowPos(ctx, x, y + home_size + UIScale.round(2)) end
    if r.ImGui_BeginPopup(ctx, "##tk_workbench_module_list") then
      draw_module_list(true)
      r.ImGui_EndPopup(ctx)
    end
  end
  if buttons_x then draw_window_buttons() end
  handle_window_button()
  r.ImGui_Separator(ctx)
end

local function draw_theme_preview(colors)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local size = UIScale.round(18)
  local gap = UIScale.gap(6)
  local swatches = { colors.window_bg, colors.child_bg, colors.frame_bg, colors.accent, colors.warning, colors.danger }
  for index, color in ipairs(swatches) do
    local left = x + (index - 1) * (size + gap)
    r.ImGui_DrawList_AddRectFilled(draw_list, left, y, left + size, y + size, color, UIScale.px(3))
    r.ImGui_DrawList_AddRect(draw_list, left, y, left + size, y + size, Theme.colors.border, UIScale.px(3), 0, UIScale.px(1))
  end
  r.ImGui_Dummy(ctx, (#swatches * (size + gap)) - gap, size)
end

local function trim_text(value)
  return tostring(value or ""):match("^%s*(.-)%s*$") or ""
end

local function is_reserved_theme_name(name)
  local normalized = trim_text(name):lower()
  if normalized == "unsaved custom" then return true end
  if Theme.is_reserved_preset_name and Theme.is_reserved_preset_name(normalized) then return true end
  for preset_name in pairs(Theme.presets or {}) do
    if preset_name:lower() == normalized then return true end
  end
  return false
end

local function draw_theme_settings_body()
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Preset")
    local current = app.settings.theme_preset or "Graphite"
    if r.ImGui_BeginCombo(ctx, "##theme_preset", current) then
      for _, name in ipairs(Theme.get_preset_names()) do
        local selected = current == name
        if r.ImGui_Selectable(ctx, name, selected) then
          app.settings.theme_preset = Theme.set_preset(name, app.settings.custom_themes)
          app.cache.saved_theme_preset = app.settings.theme_preset
          app.status = "Theme preset: " .. app.settings.theme_preset
          save_settings()
        end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
      if next(app.settings.custom_themes or {}) then r.ImGui_Separator(ctx) end
      local custom_names = {}
      for name in pairs(app.settings.custom_themes or {}) do custom_names[#custom_names + 1] = name end
      table.sort(custom_names)
      for _, name in ipairs(custom_names) do
        local selected = current == name
        if r.ImGui_Selectable(ctx, name .. "##custom_theme", selected) then
          app.settings.theme_preset = Theme.set_preset(name, app.settings.custom_themes)
          app.settings.custom_theme_name = name
          app.cache.saved_theme_preset = app.settings.theme_preset
          app.status = "Theme preset: " .. app.settings.theme_preset
          save_settings()
        end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
      r.ImGui_EndCombo(ctx)
    end
    if Theme.is_reaper_theme_preset and Theme.is_reaper_theme_preset(current) then
      if r.ImGui_Button(ctx, "Refresh REAPER Theme", UIScale.text_button_w(ctx, "Refresh REAPER Theme", 160, 8), UIScale.button_h(ctx, 24)) then
        app.settings.theme_preset = Theme.set_preset(current, app.settings.custom_themes)
        app.cache.saved_theme_preset = app.settings.theme_preset
        app.status = "REAPER theme colors refreshed"
        save_settings()
      end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Read colors from the active REAPER theme") end
    end
    r.ImGui_Separator(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Preview")
    draw_theme_preview(Theme.colors)
    r.ImGui_Spacing(ctx)
    local child_visible = r.ImGui_BeginChild(ctx, "##theme_color_editor", UIScale.round(330), UIScale.round(190), 1)
    if child_visible then
      local color_flags = r.ImGui_ColorEditFlags_NoInputs()
      for _, field in ipairs(theme_color_fields) do
        local changed, value = r.ImGui_ColorEdit4(ctx, field.label .. "##" .. field.key, Theme.colors[field.key], color_flags)
        if changed then
          Theme.colors[field.key] = value
          app.settings.theme_preset = "Unsaved Custom"
          Theme.set_colors(Theme.colors, app.settings.theme_preset)
        end
      end
      r.ImGui_EndChild(ctx)
    end
    r.ImGui_TextWrapped(ctx, "Theme changes are applied immediately. Custom themes load from the preset dropdown.")
    local name_changed, new_name = r.ImGui_InputTextWithHint(ctx, "##custom_theme_name", "Custom theme name", app.settings.custom_theme_name or "My Theme")
    if name_changed then app.settings.custom_theme_name = new_name end
    local theme_name = trim_text(app.settings.custom_theme_name or "")
    local theme_exists = app.settings.custom_themes and app.settings.custom_themes[theme_name] ~= nil
    local save_label = theme_exists and "Update Custom##save_custom_theme" or "Save Custom##save_custom_theme"
    if r.ImGui_Button(ctx, save_label, 110, 24) then
      if theme_name == "" then
        app.status = "Custom theme name required"
      elseif is_reserved_theme_name(theme_name) then
        app.status = "Reserved theme names cannot be overwritten"
      else
        local existed = app.settings.custom_themes and app.settings.custom_themes[theme_name] ~= nil
        app.settings.custom_theme_name = theme_name
        app.settings.custom_themes = app.settings.custom_themes or {}
        app.settings.custom_themes[theme_name] = Theme.copy_current_colors()
        app.settings.theme_preset = theme_name
        Theme.set_preset(theme_name, app.settings.custom_themes)
        app.cache.saved_theme_preset = app.settings.theme_preset
        app.status = (existed and "Updated custom theme: " or "Saved custom theme: ") .. theme_name
        save_settings()
      end
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, theme_exists and "Update existing custom theme" or "Save current colors as custom theme") end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Delete Custom", 110, 24) then
      if theme_name == "" then
        app.status = "Custom theme name required"
      elseif is_reserved_theme_name(theme_name) then
        app.status = "Reserved themes cannot be deleted"
      elseif app.settings.custom_themes and app.settings.custom_themes[theme_name] then
        app.settings.custom_themes[theme_name] = nil
        app.settings.custom_theme_name = theme_name
        if app.settings.theme_preset == theme_name then
          app.settings.theme_preset = Theme.set_preset("Graphite", app.settings.custom_themes)
          app.cache.saved_theme_preset = app.settings.theme_preset
        end
        app.status = "Deleted custom theme: " .. theme_name
        save_settings()
      else
        app.status = "Custom theme not found: " .. theme_name
      end
    end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Delete custom theme by name") end
    r.ImGui_Separator(ctx)
    if r.ImGui_Button(ctx, "Reset", UIScale.text_button_w(ctx, "Reset", 90, 8), UIScale.button_h(ctx, 24)) then
      app.settings.theme_preset = Theme.set_preset("Graphite", app.settings.custom_themes)
      app.cache.saved_theme_preset = app.settings.theme_preset
      app.status = "Theme preset reset"
      save_settings()
    end
end

-- Profiles: "my default", factory reset, export/import, a per-module reset,
-- and the module picker of a first start. The rules for what goes into a
-- profile live in core/profile.lua. Everything here is one table because this
-- file has a limited number of top-level locals.
local profile_ui = {
  -- Sets for the picker. A set adds its modules; ticking stays free.
  SETS = {
    { label = "Mixing", ids = { "control_room", "send_studio", "sidechain", "fx_groups", "track_list", "transport", "timepiece", "xy_pad" } },
    { label = "Production", ids = { "plugin_browser", "instrument_rack", "fx_chain_builder", "media_browser", "track_recall", "idea_vault", "xy_pad" } },
    { label = "Project", ids = { "project_overview", "project_browser", "transport", "navigator", "time_machine", "track_tags", "color_studio", "notes", "render_hub" } },
    { label = "Writing", ids = { "lyrics", "chords", "notes", "idea_vault", "cue", "transport", "timepiece" } },
    { label = "Tools", ids = { "action_browser", "action_clipboard", "script_launcher", "arrange_bg_presets", "automation_item_manager", "calculator" } }
  }
}

-- One "my default" for every Workbench window, so Workbench 2 can start from
-- the same setup; the backup belongs to the window it was taken from.
function profile_ui.default_path() return script_path .. "profile_default.json" end
function profile_ui.backup_path() return script_path .. config_name:gsub("%.json$", "") .. "_backup.json" end

-- Asked every frame while the Profile tab or the picker is open, so the file
-- is read at most once every two seconds rather than parsed on each frame.
-- Saving clears the cache, so a new default shows straight away.
function profile_ui.saved_default()
  local now = r.time_precise and r.time_precise() or os.clock()
  local cached = app.cache.profile_default_info
  if cached and now < cached.until_time then return cached.header end
  local _, header = Profile.read(profile_ui.default_path())
  if type(header) ~= "table" then header = nil end
  app.cache.profile_default_info = { header = header, until_time = now + 2.0 }
  return header
end

-- Applying replaces every module's settings, so it waits for the start of the
-- next frame instead of happening half-way through the one that was clicked.
function profile_ui.request(new_settings, status)
  app.cache.pending_profile = { settings = new_settings, status = status }
end

function profile_ui.apply_pending()
  local pending = app.cache.pending_profile
  if not pending then return end
  app.cache.pending_profile = nil
  -- One step back is always kept: Restore previous settings undoes a reset
  -- or an import that turned out not to be what was wanted.
  Settings.save(profile_ui.backup_path(), app.settings)
  -- Same table, new contents: app.settings is what everything else holds.
  for key in pairs(app.settings) do app.settings[key] = nil end
  for key, value in pairs(pending.settings) do app.settings[key] = value end
  set_ui_scale(app.settings.ui_scale or 1.0)
  app.cache.ui_fonts = {}
  Theme.current_preset = nil
  apply_module_order()
  -- Modules build caches from their settings when they start; they start over.
  for _, module in ipairs(app.modules) do
    if module.init then
      local ok, err = pcall(module.init, app)
      if not ok then record_module_error(module.id .. ".init", err) end
    end
  end
  save_settings()
  app.status = pending.status
end

function profile_ui.save_default()
  local ok, err = Profile.write(profile_ui.default_path(), Profile.snapshot(app.settings, app.modules_by_id), "My default")
  app.cache.profile_default_info = nil
  app.status = ok and "Saved as my default" or ("Could not save my default: " .. tostring(err))
end

function profile_ui.reset_to_default()
  local choices, err = Profile.read(profile_ui.default_path())
  if not choices then app.status = "No default saved yet (" .. tostring(err) .. ")"; return end
  profile_ui.request(Profile.compose(app.settings, choices, app.modules_by_id), "Reset to my default")
end

function profile_ui.reset_to_factory()
  profile_ui.request(Profile.compose(app.settings, nil, app.modules_by_id), "Reset to factory settings")
end

function profile_ui.restore_backup()
  local file = io.open(profile_ui.backup_path(), "r")
  if not file then app.status = "No previous settings to restore"; return end
  local content = file:read("*a")
  file:close()
  local ok, decoded = pcall(require("core.json").decode, content)
  if not ok or type(decoded) ~= "table" then app.status = "The previous settings could not be read"; return end
  profile_ui.request(decoded, "Restored the previous settings")
end

function profile_ui.reset_module(module, to_default)
  local choices = nil
  if to_default then
    choices = Profile.read(profile_ui.default_path())
    if not choices then app.status = "No default saved yet"; return end
  end
  local new_settings = Settings.copy(app.settings)
  new_settings[module.id] = Profile.compose_module(app.settings, module.id, choices, app.modules_by_id)
  profile_ui.request(new_settings, tostring(module.title or module.id) .. (to_default and " reset to my default" or " reset to factory settings"))
end

function profile_ui.export()
  local path
  if r.JS_Dialog_BrowseForSaveFile then
    local ok, chosen = r.JS_Dialog_BrowseForSaveFile("Export Workbench profile", script_path, "TK Workbench profile.json", "Workbench profile (*.json)\0*.json\0")
    if ok == 1 and chosen and chosen ~= "" then path = chosen end
  else
    local ok, chosen = r.GetUserInputs("Export Workbench profile", 1, "Save as (full path):,extrawidth=320", script_path .. "TK Workbench profile.json")
    if ok and chosen ~= "" then path = chosen end
  end
  if not path then return end
  if not path:lower():match("%.json$") then path = path .. ".json" end
  local ok, err = Profile.write(path, Profile.snapshot(app.settings, app.modules_by_id), "Export")
  app.status = ok and ("Profile exported: " .. path) or ("Export failed: " .. tostring(err))
end

function profile_ui.import()
  local ok, path
  if r.JS_Dialog_BrowseForOpenFiles then
    ok, path = r.JS_Dialog_BrowseForOpenFiles("Import Workbench profile", script_path, "", "Workbench profile (*.json)\0*.json\0", false)
    ok = ok == 1
  elseif r.GetUserFileNameForRead then
    ok, path = r.GetUserFileNameForRead("", "Import Workbench profile", ".json")
  end
  if not ok or not path or path == "" then return end
  local choices, err = Profile.read(path)
  if not choices then app.status = "Import failed: " .. tostring(err); return end
  profile_ui.request(Profile.compose(app.settings, choices, app.modules_by_id), "Profile imported")
end

-- Two-step buttons for what throws settings away: the first click arms it,
-- the second within a few seconds does it. A modal for every reset is more
-- clicks than the risk deserves now that the previous settings are kept.
function profile_ui.confirm_button(id, label, armed_label, width)
  local now = r.time_precise and r.time_precise() or os.clock()
  local armed = app.cache.profile_armed == id and now < (app.cache.profile_armed_until or 0)
  local pushed = 0
  if armed then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), Theme.colors.danger)
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), Theme.colors.danger)
    pushed = 2
  end
  local clicked = r.ImGui_Button(ctx, (armed and armed_label or label) .. "##" .. id, width or 0, 0)
  if pushed > 0 then r.ImGui_PopStyleColor(ctx, pushed) end
  if not clicked then return false end
  if armed then
    app.cache.profile_armed = nil
    return true
  end
  app.cache.profile_armed = id
  app.cache.profile_armed_until = now + 3.0
  return false
end

function profile_ui.draw_tab()
  local width = UIScale.round(250)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "My default")
  local header = profile_ui.saved_default()
  r.ImGui_TextWrapped(ctx, header and ("Saved " .. tostring(header.saved or "")) or "Not saved yet.")
  if r.ImGui_Button(ctx, "Save current setup as my default##profile_save", width, 0) then profile_ui.save_default() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Visible modules, theme, scale and every module's settings.\nNot where you are: window positions, the open module,\nsearches, filters and current folders stay as they are.") end
  if header then
    if profile_ui.confirm_button("profile_reset_default", "Reset to my default", "Click again to reset", width) then profile_ui.reset_to_default() end
  end
  r.ImGui_Separator(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Share")
  local half = math.floor((width - UIScale.gap(6)) / 2)
  if r.ImGui_Button(ctx, "Export...##profile_export", half, 0) then profile_ui.export() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Save this setup to a file: as a backup, for another computer,\nor to share. Paths and audio outputs in it are this computer's.") end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  if r.ImGui_Button(ctx, "Import...##profile_import", half, 0) then profile_ui.import() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Load a setup from a file exported here or by someone else.") end
  r.ImGui_Separator(ctx)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Start over")
  if profile_ui.confirm_button("profile_reset_factory", "Reset to factory settings", "Click again to reset everything", width) then profile_ui.reset_to_factory() end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Every module back to how it was installed, including custom themes,\npalettes, presets, rules and workspaces. Export first to keep them.") end
  local backup = io.open(profile_ui.backup_path(), "r")
  if backup then
    backup:close()
    if r.ImGui_Button(ctx, "Restore previous settings##profile_restore", width, 0) then profile_ui.restore_backup() end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Undo the last reset or import: the settings from just before it.") end
  end
end

-- Per module in the Modules tab. Opens a menu rather than acting at once:
-- there are two places to reset to, and one of them may not exist.
function profile_ui.draw_module_reset(module)
  local popup_id = "##profile_module_reset_" .. module.id
  -- An open circle with an arrowhead. Dim, because it is seldom needed and
  -- there is one for every module.
  local size = r.ImGui_GetFrameHeight(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  if r.ImGui_InvisibleButton(ctx, "##profile_reset_btn_" .. module.id, size, size) then r.ImGui_OpenPopup(ctx, popup_id) end
  local color = r.ImGui_IsItemHovered(ctx) and Theme.colors.accent or Theme.colors.text_dim
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local cx, cy, radius = x + size * 0.5, y + size * 0.5, size * 0.23
  r.ImGui_DrawList_PathArcTo(draw_list, cx, cy, radius, math.pi * 1.5, math.pi * 3.2, 20)
  r.ImGui_DrawList_PathStroke(draw_list, color, 0, UIScale.px(1.4))
  local head = size * 0.15
  r.ImGui_DrawList_AddTriangleFilled(draw_list, cx - head * 1.2, cy - radius, cx + head * 0.3, cy - radius - head, cx + head * 0.3, cy - radius + head, color)
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Reset " .. tostring(module.title or module.id) .. "'s settings") end
  if r.ImGui_BeginPopup(ctx, popup_id) then
    if r.ImGui_MenuItem(ctx, "To my default", nil, false, profile_ui.saved_default() ~= nil) then profile_ui.reset_module(module, true) end
    if r.ImGui_MenuItem(ctx, "To factory settings") then profile_ui.reset_module(module, false) end
    r.ImGui_EndPopup(ctx)
  end
end

-- The first start shows every module there is, which is a lot to take in.
-- The picker asks once which ones to show; the rest stay installed and come
-- back with a tick in Preferences > Modules.
function profile_ui.open_picker()
  local chosen = {}
  for _, module in ipairs(app.modules) do
    if not module.community then chosen[module.id] = not is_module_hidden(module.id) end
  end
  app.cache.module_picker = { chosen = chosen }
end

function profile_ui.draw_picker()
  local picker = app.cache.module_picker
  if not picker then return end
  if r.ImGui_SetNextWindowSize then r.ImGui_SetNextWindowSize(ctx, UIScale.round(520), 0, r.ImGui_Cond_Appearing()) end
  local visible, open = r.ImGui_Begin(ctx, "Choose your modules##tk_workbench_module_picker", true, r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_AlwaysAutoResize())
  if not open then app.cache.module_picker = nil end
  if visible then
    if UI.title_row(ctx, "Choose your modules", { { id = "close", icon = "close", tip = "Close" } }, true) then app.cache.module_picker = nil end
    r.ImGui_Separator(ctx)
    r.ImGui_TextWrapped(ctx, "Workbench has a lot of modules. Pick the ones you want to see; the others stay installed and can be switched on any time in Preferences > Modules.")
    r.ImGui_Spacing(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Add a set")
    for index, set in ipairs(profile_ui.SETS) do
      if index > 1 then r.ImGui_SameLine(ctx, 0, UIScale.gap(6)) end
      if r.ImGui_Button(ctx, set.label .. "##picker_set_" .. index) then
        for _, id in ipairs(set.ids) do if app.modules_by_id[id] then picker.chosen[id] = true end end
      end
    end
    if r.ImGui_Button(ctx, "Everything##picker_all") then for id in pairs(picker.chosen) do picker.chosen[id] = true end end
    r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
    if r.ImGui_Button(ctx, "Nothing##picker_none") then for id in pairs(picker.chosen) do picker.chosen[id] = false end end
    r.ImGui_Separator(ctx)
    local sorted = {}
    for _, module in ipairs(app.modules) do
      if picker.chosen[module.id] ~= nil then sorted[#sorted + 1] = module end
    end
    table.sort(sorted, function(a, b) return tostring(a.title or a.id):lower() < tostring(b.title or b.id):lower() end)
    if r.ImGui_BeginTable(ctx, "##picker_modules", 3) then
      for _, module in ipairs(sorted) do
        r.ImGui_TableNextColumn(ctx)
        local changed, value = r.ImGui_Checkbox(ctx, tostring(module.title or module.id) .. "##picker_" .. module.id, picker.chosen[module.id] == true)
        if changed then picker.chosen[module.id] = value end
      end
      r.ImGui_EndTable(ctx)
    end
    r.ImGui_Separator(ctx)
    local count = 0
    for _, on in pairs(picker.chosen) do if on then count = count + 1 end end
    if r.ImGui_Button(ctx, "Show " .. tostring(count) .. " module" .. (count == 1 and "" or "s") .. "##picker_apply", UIScale.round(160), 0) then
      for id, show in pairs(picker.chosen) do set_module_hidden(id, not show) end
      app.cache.module_picker = nil
      app.status = tostring(count) .. " modules shown - change it any time in Preferences > Modules"
    end
    -- Someone who already has a setup, opening a second Workbench or starting
    -- on a new computer, can take that instead of ticking everything again.
    if profile_ui.saved_default() then
      r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
      if r.ImGui_Button(ctx, "Use my default instead##picker_default") then
        app.cache.module_picker = nil
        profile_ui.reset_to_default()
      end
    end
    r.ImGui_End(ctx)
  end
end

-- key: where in app.cache the choice is kept, for a second row of tabs.
local function draw_preferences_tab(label, tab_id, key, default)
  key = key or "preferences_tab"
  local current = app.cache[key] or default or "general"
  local active = current == tab_id
  local pad_x = UIScale.round(10)
  local pad_y = UIScale.round(4)
  local h = r.ImGui_GetTextLineHeight(ctx) + pad_y * 2
  local w = calc_text_width(label) + pad_x * 2
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local clicked = r.ImGui_InvisibleButton(ctx, "##" .. key .. "_" .. tab_id, w, h)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local bg = active and Theme.colors.accent_soft or (hovered and Theme.colors.frame_hover or Theme.colors.frame_bg)
  local border = active and Theme.colors.accent or Theme.colors.border
  local text_color = active and Theme.colors.accent or Theme.colors.text
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + w, y + h, bg, UIScale.px(4))
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + w, y + h, border, UIScale.px(4), 0, UIScale.px(1))
  r.ImGui_DrawList_AddText(draw_list, x + pad_x, y + pad_y, text_color, label)
  if clicked then app.cache[key] = tab_id end
end

function profile_ui.set_shown(set)
  for _, id in ipairs(set.ids) do
    if app.modules_by_id[id] and is_module_hidden(id) then return false end
  end
  return true
end

-- Switching a set off leaves the modules that another set that is on has too.
function profile_ui.toggle_set(set, on)
  local keep = {}
  if on then
    for _, other in ipairs(profile_ui.SETS) do
      if other ~= set and profile_ui.set_shown(other) then
        for _, id in ipairs(other.ids) do keep[id] = true end
      end
    end
  end
  for _, id in ipairs(set.ids) do
    if app.modules_by_id[id] and not keep[id] then set_module_hidden(id, on) end
  end
  app.status = set.label .. (on and " modules hidden" or " modules shown")
end

-- Preferences > General: the font everything in Workbench is drawn in. The
-- default, then the fonts installed on this computer, found on request.
function profile_ui.choose_font(name)
  app.settings.ui_font = name ~= Fonts.default() and name or nil
  Fonts.set(app.settings.ui_font)
  app.cache.ui_fonts = {}
  app.status = "Font: " .. (app.settings.ui_font or "Default")
  save_settings()
end

function profile_ui.draw_font_choice()
  local cache = app.cache
  local chosen = app.settings.ui_font
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Font")
  local width = UIScale.round(220)
  r.ImGui_SetNextItemWidth(ctx, width)
  if r.ImGui_SetNextWindowSizeConstraints then
    r.ImGui_SetNextWindowSizeConstraints(ctx, width, 0, width * 1.4, UIScale.round(360))
  end
  local keep_flag = r.ImGui_SelectableFlags_NoAutoClosePopups or r.ImGui_SelectableFlags_DontClosePopups
  local keep_open = keep_flag and keep_flag() or 0
  if r.ImGui_BeginCombo(ctx, "##workbench_font", chosen or "Default") then
    if r.ImGui_Selectable(ctx, "Default (system sans-serif)", chosen == nil) then profile_ui.choose_font(nil) end
    r.ImGui_Separator(ctx)
    local fonts = Fonts.list()
    if not fonts then
      if r.ImGui_Selectable(ctx, "Show system fonts...", false, keep_open) then
        Fonts.scan()
        cache.font_search_focus = true
      end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Lists every font installed on this computer (takes a moment the first time)") end
    else
      if cache.font_search_focus then r.ImGui_SetKeyboardFocusHere(ctx) cache.font_search_focus = false end
      r.ImGui_SetNextItemWidth(ctx, -1)
      local _, query = r.ImGui_InputTextWithHint(ctx, "##workbench_font_search", "Search " .. #fonts .. " system fonts", cache.font_search or "")
      cache.font_search = query
      local needle = (query or ""):lower()
      for _, name in ipairs(fonts) do
        if needle == "" or name:lower():find(needle, 1, true) then
          if r.ImGui_Selectable(ctx, name .. "##workbench_sysfont", chosen == name) then profile_ui.choose_font(name) end
        end
      end
      r.ImGui_Separator(ctx)
      if r.ImGui_Selectable(ctx, "Rescan system fonts", false, keep_open) then Fonts.scan() end
    end
    r.ImGui_EndCombo(ctx)
  end
  if chosen then
    r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
    if r.ImGui_SmallButton(ctx, "Default##workbench_font_default") then profile_ui.choose_font(nil) end
    if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Back to the system sans-serif") end
  end
end

-- Preferences > Modules: Workbench's own modules and those made by users, each
-- in a list of its own. A tick means something else in the two: show or hide
-- here, run someone else's code there.
function profile_ui.draw_modules_tab()
  local own = {}
  for _, module in ipairs(app.modules) do
    if not module.community then own[#own + 1] = module end
  end
  local made_by_users = app.cache.preferences_modules == "users"
  draw_preferences_tab("Workbench (" .. #own .. ")", "own", "preferences_modules", "own")
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  draw_preferences_tab("Made by users (" .. #Community.list() .. ")", "users", "preferences_modules", "own")
  r.ImGui_Spacing(ctx)
  if made_by_users then return Community.draw_preferences(ctx) end
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Show or hide modules in the tiles and dropdown.")
  if r.ImGui_SmallButton(ctx, "Show all") then
    set_all_modules_hidden(false)
    app.status = "All modules visible"
  end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  if r.ImGui_SmallButton(ctx, "Hide all") then
    set_all_modules_hidden(true)
    app.status = "All modules hidden"
  end
  -- The sets of the first start, as switches: lit when all of the set is shown.
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Sets")
  for index, set in ipairs(profile_ui.SETS) do
    r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
    local on = profile_ui.set_shown(set)
    if on then
      r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), Theme.colors.accent_soft)
      r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), Theme.text_for_background(Theme.colors.accent_soft, Theme.colors.accent, nil, 3))
    end
    local clicked = r.ImGui_SmallButton(ctx, set.label .. "##pref_set_" .. index)
    if on then r.ImGui_PopStyleColor(ctx, 2) end
    if clicked then profile_ui.toggle_set(set, on) end
    if r.ImGui_IsItemHovered(ctx) then
      local names = {}
      for _, id in ipairs(set.ids) do
        local module = app.modules_by_id[id]
        if module then names[#names + 1] = tostring(module.title or id) end
      end
      r.ImGui_SetTooltip(ctx, (on and "Click to hide:\n" or "Click to show:\n") .. table.concat(names, "\n") .. (on and "\n\nWhat another lit set has too stays." or ""))
    end
  end
  r.ImGui_Separator(ctx)
  -- Two modules side by side, each with its reset icon in a column so the icons
  -- line up. The order runs down the first half, then down the second.
  -- Fixed-fit columns: this window sizes itself to its contents, and a
  -- stretching column in it has no width of its own to stretch to.
  local table_flags = r.ImGui_TableFlags_SizingFixedFit and r.ImGui_TableFlags_SizingFixedFit() or 0
  if r.ImGui_BeginTable(ctx, "##pref_modules_table", 5, table_flags) then
    local rows = math.ceil(#own / 2)
    for index = 1, rows * 2 do
      local column = (index - 1) % 2
      local module = own[(index + 1) // 2 + column * rows]
      r.ImGui_TableNextColumn(ctx)
      if module then
        local module_visible = not is_module_hidden(module.id)
        local changed, value = r.ImGui_Checkbox(ctx, (module.title or module.id) .. "##pref_module_" .. module.id, module_visible)
        if changed then
          set_module_hidden(module.id, not value)
          app.status = value and ((module.title or module.id) .. " shown") or ((module.title or module.id) .. " hidden")
        end
      end
      r.ImGui_TableNextColumn(ctx)
      if module then profile_ui.draw_module_reset(module) end
      if column == 0 then
        r.ImGui_TableNextColumn(ctx)
        r.ImGui_Dummy(ctx, UIScale.round(12), 1)
      end
    end
    r.ImGui_EndTable(ctx)
  end
end

local function draw_preferences_settings()
  if app.settings_panel == "preferences" then
    app.cache.preferences_open = true
    app.settings_panel = nil
  elseif app.settings_panel == "theme" then
    app.cache.preferences_open = true
    app.cache.preferences_tab = "theme"
    app.settings_panel = nil
  end
  if not app.cache.preferences_open then return end
  local visible, open = r.ImGui_Begin(ctx, "Preferences##tk_workbench_preferences", true, r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_AlwaysAutoResize())
  app.cache.preferences_open = open
  if visible then
    if UI.title_row(ctx, "Preferences", { { id = "close", icon = "close", tip = "Close" } }, true) then app.cache.preferences_open = false end
    r.ImGui_Separator(ctx)
    local pref_tabs = { { id = "general", label = "General" }, { id = "modules", label = "Modules" }, { id = "theme", label = "Theme" }, { id = "profile", label = "Profile" } }
    for index, tab in ipairs(pref_tabs) do
      draw_preferences_tab(tab.label, tab.id)
      if index < #pref_tabs then r.ImGui_SameLine(ctx, 0, UIScale.gap(6)) end
    end
    r.ImGui_Separator(ctx)
    local active_tab = app.cache.preferences_tab or "general"
    if active_tab ~= app.cache.preferences_tab_applied then
      if active_tab == "theme" and Theme.is_reaper_theme_preset and Theme.is_reaper_theme_preset(app.settings.theme_preset) then
        Theme.set_preset(app.settings.theme_preset, app.settings.custom_themes)
      end
      app.cache.preferences_tab_applied = active_tab
    end
    if active_tab == "theme" then
      draw_theme_settings_body()
      r.ImGui_End(ctx)
      return
    end
    if active_tab == "profile" then
      profile_ui.draw_tab()
      r.ImGui_End(ctx)
      return
    end
    if active_tab == "modules" then
      profile_ui.draw_modules_tab()
      r.ImGui_End(ctx)
      return
    end
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "UI scale")
    r.ImGui_PushItemWidth(ctx, 140)
    local current_scale = set_ui_scale(app.settings.ui_scale or 1.0)
    if r.ImGui_BeginCombo(ctx, "##workbench_ui_scale", ui_scale_label(current_scale)) then
      for _, option in ipairs(ui_scale_options) do
        local selected = math.abs(current_scale - option.value) < 0.01
        if r.ImGui_Selectable(ctx, option.label, selected) then
          set_ui_scale(option.value)
          app.cache.ui_fonts = {}
          app.status = "UI scale: " .. option.label
          save_settings()
        end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopItemWidth(ctx)
    profile_ui.draw_font_choice()
    r.ImGui_Separator(ctx)
    r.ImGui_PushItemWidth(ctx, UIScale.round(160))
    local alpha_pct = math.floor((app.settings.window_bg_alpha or 1.0) * 100 + 0.5)
    local alpha_changed, alpha_value = r.ImGui_SliderInt(ctx, "Background opacity", alpha_pct, 20, 100, "%d%%")
    if alpha_changed then
      app.settings.window_bg_alpha = math.max(0.2, math.min(1.0, alpha_value / 100))
      app.status = string.format("Background opacity: %d%%", alpha_value)
      save_settings()
    end
    r.ImGui_PopItemWidth(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Lowers the main panel background opacity (floating window).")
    r.ImGui_PushItemWidth(ctx, UIScale.round(160))
    local child_pct = math.floor((app.settings.child_bg_alpha or 1.0) * 100 + 0.5)
    local child_changed, child_value = r.ImGui_SliderInt(ctx, "Module panel opacity", child_pct, 20, 100, "%d%%")
    if child_changed then
      app.settings.child_bg_alpha = math.max(0.2, math.min(1.0, child_value / 100))
      app.status = string.format("Module panel opacity: %d%%", child_value)
      save_settings()
    end
    r.ImGui_PopItemWidth(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Lowers the module panel background opacity.")
    r.ImGui_Separator(ctx)
    r.ImGui_Text(ctx, "Module icons")
    r.ImGui_SameLine(ctx)
    for _, opt in ipairs({ { "line", "Line" }, { "bold", "Bold" } }) do
      if r.ImGui_RadioButton(ctx, opt[2] .. "##module_icon_style", ModuleIcons.style(app.settings) == opt[1]) then
        app.settings.module_icon_style = opt[1]
        app.status = "Module icons: " .. opt[2]
        save_settings()
      end
      r.ImGui_SameLine(ctx)
    end
    r.ImGui_NewLine(ctx)
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Outlined or solid icons on the home screen and the rail.")
    r.ImGui_Separator(ctx)
    local changed, value = r.ImGui_Checkbox(ctx, "Hide scrollbars", app.settings.hide_scrollbars == true)
    if changed then
      app.settings.hide_scrollbars = value
      app.status = value and "Scrollbars hidden" or "Scrollbars visible"
      save_settings()
    end
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Scroll wheel remains active.")
    r.ImGui_Separator(ctx)
    changed, value = r.ImGui_Checkbox(ctx, "Title bar", app.settings.show_title_bar ~= false)
    if changed then
      app.settings.show_title_bar = value
      app.status = value and "Title bar shown" or "Title bar hidden"
      save_settings()
    end
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Off: pin, settings and close move to the module row.")
    changed, value = r.ImGui_Checkbox(ctx, "Info box", app.settings.show_status ~= false)
    if changed then
      app.settings.show_status = value
      app.status = value and "Info box visible" or "Info box hidden"
      save_settings()
    end
    changed, value = r.ImGui_Checkbox(ctx, "Type to search after an open action", app.settings.search_focus_on_open ~= false)
    if changed then
      app.settings.search_focus_on_open = value
      app.status = value and "Open actions put the cursor in the search field" or "Open actions leave the keyboard with REAPER"
      save_settings()
    end
    if r.ImGui_IsItemHovered(ctx) then
      r.ImGui_SetTooltip(ctx, "Opening a module with its action (a shortcut, toolbar button or control surface)\n"
        .. "puts the cursor in its search field, so you can type straight away.\n"
        .. "Esc clears the search and gives the keyboard back to REAPER.\n"
        .. "Modules without a search field never take the keyboard.")
    end
    r.ImGui_Separator(ctx)
    changed, value = r.ImGui_Checkbox(ctx, "Module rail", app.settings.sidebar_enabled == true)
    if changed then
      app.settings.sidebar_enabled = value
      app.status = value and "Module rail shown" or "Module rail hidden"
      save_settings()
    end
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "A slim strip of module icons along the window edge (name on hover).")
    do
      local rail_side = app.settings.sidebar_side == "right" and "Right" or "Left"
      local rail_disabled = app.settings.sidebar_enabled ~= true
      if rail_disabled and r.ImGui_BeginDisabled then r.ImGui_BeginDisabled(ctx, true) end
      r.ImGui_PushItemWidth(ctx, 140)
      if r.ImGui_BeginCombo(ctx, "Rail side", rail_side) then
        if r.ImGui_Selectable(ctx, "Left", rail_side == "Left") then
          app.settings.sidebar_side = "left"; app.status = "Module rail: left"; save_settings()
        end
        if r.ImGui_Selectable(ctx, "Right", rail_side == "Right") then
          app.settings.sidebar_side = "right"; app.status = "Module rail: right"; save_settings()
        end
        r.ImGui_EndCombo(ctx)
      end
      r.ImGui_PopItemWidth(ctx)
      if rail_disabled and r.ImGui_EndDisabled then r.ImGui_EndDisabled(ctx) end
    end
    r.ImGui_Separator(ctx)
    local auto_collapse_locked = app.cache.window_docked == true
    local auto_collapse_disabled_stack = auto_collapse_locked and r.ImGui_BeginDisabled and r.ImGui_EndDisabled
    if auto_collapse_disabled_stack then r.ImGui_BeginDisabled(ctx, true) end
    changed, value = r.ImGui_Checkbox(ctx, "Auto-collapse", app.settings.auto_collapse == true)
    if changed and not auto_collapse_locked then
      app.settings.auto_collapse = value
      app.cache.auto_collapse_collapsed = false
      app.cache.auto_collapse_force_restore = true
      app.status = value and "Auto-collapse enabled" or "Auto-collapse disabled"
      save_settings()
    end
    local side = app.settings.auto_collapse_side == "right" and "Right" or "Left"
    r.ImGui_PushItemWidth(ctx, 140)
    if r.ImGui_BeginCombo(ctx, "Lock side", side) then
      if r.ImGui_Selectable(ctx, "Left", side == "Left") and not auto_collapse_locked then
        app.settings.auto_collapse_side = "left"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto-collapse lock: left"
        save_settings()
      end
      if r.ImGui_Selectable(ctx, "Right", side == "Right") and not auto_collapse_locked then
        app.settings.auto_collapse_side = "right"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto-collapse lock: right"
        save_settings()
      end
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopItemWidth(ctx)
    r.ImGui_PushItemWidth(ctx, 140)
    changed, value = r.ImGui_SliderInt(ctx, "Edge offset", math.floor((tonumber(app.settings.auto_collapse_edge_offset) or 0) + 0.5), 0, 250, "%d px")
    if changed and not auto_collapse_locked then
      app.settings.auto_collapse_edge_offset = value
      app.cache.auto_collapse_force_restore = true
      app.status = "Auto-collapse edge offset: " .. tostring(value) .. " px"
      save_settings()
    end
    r.ImGui_PopItemWidth(ctx)
    r.ImGui_PushItemWidth(ctx, 140)
    changed, value = r.ImGui_SliderDouble(ctx, "Close delay", tonumber(app.settings.auto_collapse_delay) or 0.6, 0.1, 5.0, "%.1f s")
    if changed and not auto_collapse_locked then
      app.settings.auto_collapse_delay = value
      app.cache.auto_collapse_last_hover_time = r.time_precise and r.time_precise() or os.clock()
      app.status = "Auto-collapse close delay: " .. string.format("%.1f", value) .. " s"
      save_settings()
    end
    r.ImGui_PopItemWidth(ctx)
    local height_mode = app.settings.auto_collapse_height_mode
    local height_label = "Manual"
    if height_mode == "arrange" then height_label = "Arrange" end
    if height_mode == "reaper" then height_label = "REAPER window" end
    if height_mode == "arrange_window" then height_label = "Arrange to bottom" end
    r.ImGui_PushItemWidth(ctx, 140)
    if r.ImGui_BeginCombo(ctx, "Auto height", height_label) then
      if r.ImGui_Selectable(ctx, "Manual", height_label == "Manual") and not auto_collapse_locked then
        app.settings.auto_collapse_height_mode = "manual"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto height: manual"
        save_settings()
      end
      if r.ImGui_Selectable(ctx, "Arrange", height_label == "Arrange") and not auto_collapse_locked then
        app.settings.auto_collapse_height_mode = "arrange"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto height: arrange"
        save_settings()
      end
      if r.ImGui_Selectable(ctx, "REAPER window", height_label == "REAPER window") and not auto_collapse_locked then
        app.settings.auto_collapse_height_mode = "reaper"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto height: REAPER window"
        save_settings()
      end
      if r.ImGui_Selectable(ctx, "Arrange to bottom", height_label == "Arrange to bottom") and not auto_collapse_locked then
        app.settings.auto_collapse_height_mode = "arrange_window"
        app.cache.auto_collapse_force_restore = true
        app.status = "Auto height: arrange to bottom"
        save_settings()
      end
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopItemWidth(ctx)
    if auto_collapse_disabled_stack then r.ImGui_EndDisabled(ctx) end
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, auto_collapse_locked and "Auto-collapse is inactive while Workbench is docked." or "Floating Workbench windows only.")
    r.ImGui_Separator(ctx)
    changed, value = r.ImGui_Checkbox(ctx, "Tooltips", app.settings.tooltips_enabled ~= false)
    if changed then
      app.settings.tooltips_enabled = value
      app.cache.tooltip = nil
      app.status = value and "Tooltips enabled" or "Tooltips disabled"
      save_settings()
    end
    local delays = {
      { label = "Direct", value = 0 },
      { label = "0.5 seconds", value = 0.5 },
      { label = "1 second", value = 1.0 },
      { label = "2 seconds", value = 2.0 },
      { label = "3 seconds", value = 3.0 }
    }
    local current_delay = tonumber(app.settings.tooltip_delay) or 1.0
    local current_label = "1 second"
    for _, option in ipairs(delays) do
      if math.abs(current_delay - option.value) < 0.01 then current_label = option.label; break end
    end
    r.ImGui_PushItemWidth(ctx, 140)
    if r.ImGui_BeginCombo(ctx, "Tooltip delay", current_label) then
      for _, option in ipairs(delays) do
        local selected = math.abs(current_delay - option.value) < 0.01
        if r.ImGui_Selectable(ctx, option.label, selected) then
          app.settings.tooltip_delay = option.value
          app.cache.tooltip = nil
          app.status = option.value <= 0 and "Tooltips show directly" or ("Tooltip delay: " .. option.label)
          save_settings()
        end
        if selected then r.ImGui_SetItemDefaultFocus(ctx) end
      end
      r.ImGui_EndCombo(ctx)
    end
    r.ImGui_PopItemWidth(ctx)
    r.ImGui_End(ctx)
  end
end

local function current_time()
  return r.time_precise and r.time_precise() or os.clock()
end
local function auto_collapse_side()
  return app.settings.auto_collapse_side == "right" and "right" or "left"
end

local function auto_collapse_width()
  return clamp(app.settings.auto_collapse_width or 1, 1, 1)
end

local function auto_collapse_delay()
  return clamp(app.settings.auto_collapse_delay or 0.6, 0.1, 5.0)
end

local function auto_collapse_edge_hover_margin()
  return clamp(app.settings.auto_collapse_edge_hover_margin or 12, 0, 32)
end

local function auto_collapse_edge_offset()
  return clamp(app.settings.auto_collapse_edge_offset or 0, 0, 250)
end

local function expanded_window_min_size()
  return UIScale.round(260), UIScale.round(240)
end

local function auto_collapse_height_mode()
  local mode = app.settings.auto_collapse_height_mode
  if mode == "arrange" or mode == "reaper" or mode == "arrange_window" then return mode end
  return "manual"
end

local function auto_collapse_target_rect(mode)
  if not r.GetMainHwnd then return nil end
  local hwnd = r.GetMainHwnd()
  if not hwnd then return nil end
  local ok, left, top, right, bottom
  if mode == "arrange" then
    if not r.JS_Window_FindChildByID or not r.JS_Window_GetRect then return nil end
    local arrange = r.JS_Window_FindChildByID(hwnd, 0x3E8)
    if not arrange then return nil end
    ok, left, top, right, bottom = r.JS_Window_GetRect(arrange)
  elseif mode == "arrange_window" then
    if not r.JS_Window_FindChildByID or not r.JS_Window_GetRect then return nil end
    local arrange = r.JS_Window_FindChildByID(hwnd, 0x3E8)
    if not arrange then return nil end
    local arrange_ok, arrange_left, arrange_top, arrange_right = r.JS_Window_GetRect(arrange)
    local reaper_ok, _, _, reaper_right, reaper_bottom
    if r.JS_Window_GetClientRect then reaper_ok, _, _, reaper_right, reaper_bottom = r.JS_Window_GetClientRect(hwnd) end
    if not reaper_ok and r.JS_Window_GetRect then reaper_ok, _, _, reaper_right, reaper_bottom = r.JS_Window_GetRect(hwnd) end
    if not arrange_ok or not reaper_ok then return nil end
    ok = true
    left = arrange_left
    top = arrange_top
    right = reaper_right or arrange_right
    bottom = reaper_bottom
  elseif mode == "reaper" then
    if r.JS_Window_GetClientRect then ok, left, top, right, bottom = r.JS_Window_GetClientRect(hwnd) end
    if not ok and r.JS_Window_GetRect then ok, left, top, right, bottom = r.JS_Window_GetRect(hwnd) end
  else
    return nil
  end
  if not ok then return nil end
  left = tonumber(left)
  top = tonumber(top)
  right = tonumber(right)
  bottom = tonumber(bottom)
  if not left or not top or not right or not bottom then return nil end
  return left, top, right, bottom
end

local function auto_collapse_height_bounds()
  local mode = auto_collapse_height_mode()
  if mode == "manual" then return nil end
  local left, top, right, bottom = auto_collapse_target_rect(mode)
  if not left then return nil end
  if r.ImGui_PointConvertNative then
    local _, converted_top = r.ImGui_PointConvertNative(ctx, left, top)
    local _, converted_bottom = r.ImGui_PointConvertNative(ctx, right, bottom)
    top = tonumber(converted_top) or top
    bottom = tonumber(converted_bottom) or bottom
  end
  if bottom <= top then return nil end
  return top, bottom - top
end

local function auto_collapse_available()
  return app.settings.auto_collapse == true and app.cache.window_docked == false
end

local function auto_collapse_reaper_edge(side)
  if not r.GetMainHwnd then return nil end
  local hwnd = r.GetMainHwnd()
  if not hwnd then return nil end
  local ok, left, _, right
  if r.JS_Window_GetClientRect then ok, left, _, right = r.JS_Window_GetClientRect(hwnd) end
  if not ok and r.JS_Window_GetRect then ok, left, _, right = r.JS_Window_GetRect(hwnd) end
  if not ok then return nil end
  left = tonumber(left)
  right = tonumber(right)
  if not left or not right then return nil end
  if side == "right" then return right end
  return left
end

local function auto_collapse_native_edge(side)
  local reaper_edge = auto_collapse_reaper_edge(side)
  if reaper_edge then return reaper_edge end
  if not r.ImGui_GetMainViewport or not r.ImGui_Viewport_GetWorkPos or not r.ImGui_Viewport_GetWorkSize then return nil end
  local viewport = r.ImGui_GetMainViewport(ctx)
  if not viewport then return nil end
  local work_x = r.ImGui_Viewport_GetWorkPos(viewport)
  local work_w = r.ImGui_Viewport_GetWorkSize(viewport)
  work_x = tonumber(work_x)
  work_w = tonumber(work_w)
  if not work_x or not work_w then return nil end
  if side == "right" then return work_x + work_w end
  return work_x
end

local function auto_collapse_viewport_edge(side)
  local reaper_edge = auto_collapse_reaper_edge(side)
  if reaper_edge then
    if r.ImGui_PointConvertNative then
      local converted = r.ImGui_PointConvertNative(ctx, reaper_edge, 0)
      converted = tonumber(converted)
      if converted then return converted end
    end
    return reaper_edge
  end
  if not r.ImGui_GetMainViewport or not r.ImGui_Viewport_GetWorkPos or not r.ImGui_Viewport_GetWorkSize then return nil end
  local viewport = r.ImGui_GetMainViewport(ctx)
  if not viewport then return nil end
  local work_x = r.ImGui_Viewport_GetWorkPos(viewport)
  local work_w = r.ImGui_Viewport_GetWorkSize(viewport)
  work_x = tonumber(work_x)
  work_w = tonumber(work_w)
  if not work_x or not work_w then return nil end
  if side == "right" then return work_x + work_w end
  return work_x
end

local function auto_collapse_mouse_on_outer_edge()
  if not r.GetMousePosition then return false end
  local side = auto_collapse_side()
  local edge = auto_collapse_native_edge(side)
  if not edge then return false end
  local mouse_x = r.GetMousePosition()
  mouse_x = tonumber(mouse_x)
  if not mouse_x then return false end
  if not app.cache.auto_collapse_collapsed then
    if side == "right" then return mouse_x >= edge end
    return mouse_x <= edge
  end
  local margin = auto_collapse_edge_hover_margin()
  if side == "right" then return mouse_x >= edge and mouse_x <= edge + margin end
  return mouse_x <= edge and mouse_x >= edge - margin
end

local function auto_collapse_keep_open()
  if app.settings.auto_collapse_keep_expanded == true then return true end
  if auto_collapse_mouse_on_outer_edge() then return true end
  if app.cache.preferences_open or app.settings_panel then return true end
  if r.ImGui_IsPopupOpen and r.ImGui_PopupFlags_AnyPopupId then
    local ok, any_popup = pcall(r.ImGui_IsPopupOpen, ctx, "", r.ImGui_PopupFlags_AnyPopupId())
    if ok and any_popup then return true end
  end
  if r.ImGui_IsWindowHovered and r.ImGui_HoveredFlags_AnyWindow then
    local flags = r.ImGui_HoveredFlags_AnyWindow()
    if r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem then flags = flags | r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem() end
    if r.ImGui_IsWindowHovered(ctx, flags) then return true end
  end
  for _, module in ipairs(app.modules or {}) do
    if module.keep_workbench_expanded then
      local ok, keep = pcall(module.keep_workbench_expanded, app)
      if ok and keep then return true end
    end
  end
  if r.ImGui_IsAnyItemActive and r.ImGui_IsAnyItemActive(ctx) then return true end
  return false
end

local function apply_auto_collapse_window()
  local available = auto_collapse_available()
  if not available then
    app.cache.auto_collapse_collapsed = false
    app.cache.auto_collapse_force_restore = nil
    -- The floor under the window size used to be part of auto-collapse and went
    -- away with it, so a window with auto-collapse off could be dragged shut
    -- entirely. It belongs to the window, not to that feature.
    if r.ImGui_SetNextWindowSizeConstraints then
      local min_w, min_h = expanded_window_min_size()
      r.ImGui_SetNextWindowSizeConstraints(ctx, min_w, min_h, 100000, 100000)
    end
    return
  end
  local collapsed = app.cache.auto_collapse_collapsed == true
  local force_restore = app.cache.auto_collapse_force_restore == true
  local min_w, min_h = expanded_window_min_size()
  local expanded_w = math.max(min_w, app.cache.auto_collapse_expanded_w or app.cache.window_w or app.settings.window_width or 430)
  local expanded_h = math.max(min_h, app.cache.auto_collapse_expanded_h or app.cache.window_h or app.settings.window_height or 760)
  local auto_top, auto_h = auto_collapse_height_bounds()
  if auto_h then expanded_h = math.max(min_h, auto_h) end
  local target_w = collapsed and auto_collapse_width() or expanded_w
  local target_h = expanded_h
  local cond_always = r.ImGui_Cond_Always and r.ImGui_Cond_Always() or 0
  if r.ImGui_SetNextWindowSizeConstraints then
    if collapsed then
      r.ImGui_SetNextWindowSizeConstraints(ctx, target_w, target_h, target_w, target_h)
    else
      r.ImGui_SetNextWindowSizeConstraints(ctx, min_w, min_h, 100000, 100000)
    end
  end
  if (collapsed or force_restore or auto_h) and r.ImGui_SetNextWindowSize then r.ImGui_SetNextWindowSize(ctx, target_w, target_h, cond_always) end
  if r.ImGui_SetNextWindowPos then
    local side = auto_collapse_side()
    local edge = auto_collapse_viewport_edge(side)
    if not edge and side == "right" and app.cache.window_x and app.cache.window_w then edge = app.cache.window_x + app.cache.window_w end
    if not edge and side == "left" and app.cache.window_x then edge = app.cache.window_x end
    if edge then
      local offset = collapsed and 0 or auto_collapse_edge_offset()
      local target_x = side == "right" and (edge - target_w - offset) or (edge + offset)
      r.ImGui_SetNextWindowPos(ctx, target_x, auto_top or app.cache.window_y or 0, cond_always)
    end
  end
  if force_restore and not collapsed then app.cache.auto_collapse_force_restore = nil end
end

local function save_expanded_window_size(docked)
  if docked or app.cache.auto_collapse_collapsed then return end
  local min_w, min_h = expanded_window_min_size()
  local width = math.floor(math.max(min_w, app.cache.window_w or app.settings.window_width or 430) + 0.5)
  local height = math.floor(math.max(min_h, app.cache.window_h or app.settings.window_height or 760) + 0.5)
  if math.abs(width - (tonumber(app.settings.window_width) or 0)) < 2 and math.abs(height - (tonumber(app.settings.window_height) or 0)) < 2 then return end
  app.settings.window_width = width
  app.settings.window_height = height
  local now = current_time()
  if now - (app.cache.window_size_last_save or 0) >= 0.75 then
    app.cache.window_size_last_save = now
    save_settings()
  else
    app.cache.window_size_dirty = true
  end
end

local function flush_window_size_if_dirty()
  if app.cache.window_size_dirty then
    app.cache.window_size_dirty = nil
    app.cache.window_size_last_save = current_time()
    save_settings()
  end
end

local function draw_auto_collapse_strip()
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local x, y = r.ImGui_GetWindowPos(ctx)
  local w, h = r.ImGui_GetWindowSize(ctx)
  local side = auto_collapse_side()
  local border_x = side == "right" and x or (x + w)
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  r.ImGui_InvisibleButton(ctx, "##auto_collapse_handle", math.max(1, w), math.max(1, h))
  local hovered = r.ImGui_IsItemHovered(ctx)
  if hovered then
    r.ImGui_DrawList_AddLine(draw_list, border_x, y, border_x, y + h, Theme.colors.accent, 1)
    r.ImGui_SetTooltip(ctx, "Expand Workbench")
  end
end

local function push_auto_collapse_style()
  local vars = 0
  local colors = 0
  if app.cache.auto_collapse_collapsed and r.ImGui_StyleVar_WindowMinSize then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowMinSize(), 1, 1)
    vars = vars + 1
  end
  if app.cache.auto_collapse_collapsed and r.ImGui_StyleVar_WindowPadding then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
    vars = vars + 1
  end
  if app.cache.auto_collapse_collapsed and r.ImGui_StyleVar_WindowBorderSize then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowBorderSize(), 0)
    vars = vars + 1
  end
  if app.cache.auto_collapse_collapsed and r.ImGui_PushStyleColor and r.ImGui_Col_WindowBg then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), 0x00000000)
    colors = colors + 1
  end
  if app.cache.auto_collapse_collapsed and r.ImGui_PushStyleColor and r.ImGui_Col_Border then
    r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), 0x00000000)
    colors = colors + 1
  end
  return vars, colors
end

local function pop_auto_collapse_style(vars, colors)
  if colors and colors > 0 then r.ImGui_PopStyleColor(ctx, colors) end
  if vars and vars > 0 then r.ImGui_PopStyleVar(ctx, vars) end
end

local function update_auto_collapse_state(window_hovered, docked)
  app.cache.window_docked = docked == true
  if app.settings.auto_collapse ~= true or docked then
    app.cache.auto_collapse_collapsed = false
    app.cache.auto_collapse_force_restore = nil
    app.cache.auto_collapse_last_hover_time = current_time()
    return
  end
  local now = current_time()
  local keep_open = window_hovered or auto_collapse_keep_open()
  if keep_open then
    app.cache.auto_collapse_last_hover_time = now
    if app.cache.auto_collapse_collapsed then
      app.cache.auto_collapse_collapsed = false
      app.cache.auto_collapse_force_restore = true
    end
    return
  end
  local last_hover = app.cache.auto_collapse_last_hover_time or now
  app.cache.auto_collapse_last_hover_time = last_hover
  if not app.cache.auto_collapse_collapsed and now - last_hover >= auto_collapse_delay() then
    local min_w, min_h = expanded_window_min_size()
    app.cache.auto_collapse_expanded_w = math.max(min_w, app.cache.window_w or app.settings.window_width or 430)
    app.cache.auto_collapse_expanded_h = math.max(min_h, app.cache.window_h or app.settings.window_height or 760)
    app.cache.auto_collapse_collapsed = true
  end
end

local function workbench_window_hovered()
  if not r.ImGui_IsWindowHovered then return false end
  local flags = 0
  if r.ImGui_HoveredFlags_RootAndChildWindows then flags = flags | r.ImGui_HoveredFlags_RootAndChildWindows() end
  if r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem then flags = flags | r.ImGui_HoveredFlags_AllowWhenBlockedByActiveItem() end
  return r.ImGui_IsWindowHovered(ctx, flags)
end

local function push_workspace_style()
  local vars = 0
  if app.settings.hide_scrollbars and r.ImGui_StyleVar_ScrollbarSize then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 0)
    vars = vars + 1
  end
  return vars
end

local function pop_workspace_style(vars)
  if vars and vars > 0 then r.ImGui_PopStyleVar(ctx, vars) end
end

local function context_alive()
  if not r.ImGui_ValidatePtr then return true end
  return r.ImGui_ValidatePtr(ctx, "ImGui_Context*") == true
end

local function draw_module_error(module, err)
  -- An ImGui structural failure (an unbalanced PushID or BeginChild inside a
  -- module) invalidates the context on its way out. Drawing the message on that
  -- dead context would raise a second, more confusing error and hide the real
  -- one, so bail out here: loop() recreates the context on the next frame and
  -- the message shows up then.
  if not context_alive() then return end
  local width = r.ImGui_GetContentRegionAvail(ctx)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local pad = UIScale.round(10)
  local height = math.max(UIScale.round(72), math.ceil(r.ImGui_GetTextLineHeight(ctx) * 4.2))
  local bg = Theme.colors.frame_bg
  local warning_text = Theme.text_for_background(bg, Theme.colors.warning, nil, 4.5)
  local detail_text = Theme.text_for_background(bg, Theme.colors.text_dim, Theme.colors.text, 4.5)
  r.ImGui_DrawList_AddRectFilled(draw_list, x, y, x + width, y + height, bg, UIScale.px(5))
  r.ImGui_DrawList_AddRect(draw_list, x, y, x + width, y + height, Theme.colors.warning, UIScale.px(5), 0, UIScale.px(1))
  r.ImGui_SetCursorScreenPos(ctx, x + pad, y + UIScale.round(8))
  r.ImGui_TextColored(ctx, warning_text, tostring(module and (module.title or module.id) or "Module") .. " error")
  r.ImGui_SetCursorScreenPos(ctx, x + pad, y + UIScale.round(30))
  r.ImGui_PushTextWrapPos(ctx, x + width - pad)
  r.ImGui_TextColored(ctx, detail_text, tostring(err))
  r.ImGui_PopTextWrapPos(ctx)
  r.ImGui_SetCursorScreenPos(ctx, x, y + height + UIScale.round(6))
  r.ImGui_Dummy(ctx, 1, 1)
end

-- How many frames running a module may take the context down with it before the
-- workbench puts Home back on screen. A structural failure kills every call
-- after it in that frame, the shell's own included, so the window never finishes
-- drawing - there is no toolbar left to click and no way back to Home. Three
-- frames is enough to rule out a one-off (a track deleted mid-frame) and quick
-- enough that the user sees a message instead of a window that has stopped.
local STRUCTURAL_FAIL_LIMIT = 3

-- Close the module that keeps failing and go back to Home. The module id lives
-- in the settings, so without this it is still the active one on the next run
-- and the script comes back up straight into the same dead frame.
local function recover_from_structural_failure(module)
  local id = module and module.id
  local title = tostring(module and (module.title or module.id) or "Module")
  local in_split = id and app.settings.split_module == id
  if in_split then
    app.settings.split_module = ""
    -- Not just cleared: with only two modules loaded the split pane would fall
    -- back to the very module we are trying to get off the screen.
    app.settings.split_view_enabled = false
  end
  if id and app.settings.active_module == id then
    app.settings.active_module = HOME_MODULE_ID
    app.settings.split_pinned_pane = ""
    app.settings.split_pinned_return = ""
  end
  save_settings()
  app.status = title .. " kept failing to draw and was closed - details in workbench_errors.txt"
end

local function draw_module_instance(module, pane_id)
  if not module then
    r.ImGui_TextColored(ctx, Theme.text_for_backgrounds({ Theme.colors.window_bg, Theme.colors.child_bg }, Theme.colors.warning, nil, 4.5), "No modules loaded")
    return
  end
  r.ImGui_PushID(ctx, pane_id or module.id)
  if module.draw then
    -- Cleared first, so a note left by whatever drew before this cannot be read
    -- as belonging to this module's failure.
    app.breadcrumb = nil
    -- Which module is drawing, for shared widgets that act for one module
    -- only: the search field that an open action asked to focus.
    app.drawing_module = module.id
    local ok, err = pcall(module.draw, app)
    app.drawing_module = nil
    app.cache.structural_fails = app.cache.structural_fails or {}
    if ok then
      clear_module_error(module.id .. ".draw")
      app.cache.structural_fails[module.id] = nil
    else
      record_module_error(module.id .. ".draw", err)
      if context_alive() then
        -- An ordinary Lua error: the module stops, the panel says why, and the
        -- rest of the window carries on drawing around it.
        app.cache.structural_fails[module.id] = nil
        draw_module_error(module, err)
      else
        local count = (app.cache.structural_fails[module.id] or 0) + 1
        app.cache.structural_fails[module.id] = count
        if count >= STRUCTURAL_FAIL_LIMIT then
          app.cache.structural_fails[module.id] = nil
          recover_from_structural_failure(module)
        end
      end
    end
    -- Deliberately not cleared here. The PopID below is outside the module's own
    -- pcall, so when that is the thing that fails the note has to survive long
    -- enough to be read - and that failure is exactly the one we are chasing.
  end
  -- Popping on a context the module already invalidated raises a second error
  -- ("expected a valid ImGui_Context*") that buries the real one in the log and
  -- aborts the frame before anything downstream gets a chance to tidy up.
  if context_alive() then r.ImGui_PopID(ctx) end
end

local function splitter_thickness()
  return UIScale.round(14)
end

local function cycle_split_pin()
  local pin = app.settings.split_pinned_pane
  local next_pin = ""
  if pin ~= "primary" and pin ~= "secondary" then
    next_pin = "primary"
  elseif pin == "primary" then
    next_pin = "secondary"
  end
  app.settings.split_pinned_pane = next_pin
  app.settings.split_pinned_return = ""
  if next_pin == "" then
    app.status = "Pane unpinned"
  else
    app.status = "Pinned the " .. pane_label(next_pin) .. " pane - modules now open in the other one"
  end
  save_settings()
end

-- The pin lives on the splitter rather than in a pane. A pane is a child window
-- and modules fill it with child windows of their own, which take the mouse and
-- draw over anything the pane itself put there - so a pin in the corner was both
-- unreliable to click and easy to lose behind module content. The splitter
-- belongs to the workbench, and nothing is ever on top of it.
local function draw_split_pin(size)
  local pin = app.settings.split_pinned_pane
  local pinned = pin == "primary" or pin == "secondary"
  local clicked = r.ImGui_InvisibleButton(ctx, "##tk_workbench_split_pin", size, size)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local x1, y1 = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local color = Theme.colors.text_dim
  if pinned then
    color = Theme.colors.accent
  elseif hovered then
    color = Theme.colors.text
  end
  if pinned or hovered then
    r.ImGui_DrawList_AddRectFilled(draw_list, x1, y1, x2, y2, Theme.colors.frame_bg, UIScale.px(3))
  end
  -- Which side is being kept is said by the accent edge along the splitter, not
  -- by this glyph. At this size one clear shape reads and two do not.
  draw_pin_icon(draw_list, (x1 + x2) * 0.5, (y1 + y2) * 0.5, size * 0.66, color, pinned)
  if hovered then
    local other = pane_label(pin == "primary" and "secondary" or "primary")
    if pin == "primary" then
      r.ImGui_SetTooltip(ctx, "Keeping the " .. pane_label("primary") .. " pane\nModules you open go to the " .. other .. " pane\nClick: keep the " .. other .. " pane instead")
    elseif pin == "secondary" then
      r.ImGui_SetTooltip(ctx, "Keeping the " .. pane_label("secondary") .. " pane\nModules you open go to the " .. other .. " pane\nClick: keep neither")
    else
      r.ImGui_SetTooltip(ctx, "Keep a pane\nA kept pane holds on to its module and everything you open lands in the other one\nClick: keep the " .. pane_label("primary") .. " pane")
    end
  end
  if clicked then cycle_split_pin() end
end

local function draw_splitter(total, orientation)
  local horizontal = orientation == "horizontal"
  local avail_w, avail_h = r.ImGui_GetContentRegionAvail(ctx)
  local thickness = splitter_thickness()
  local gap = UIScale.round(2)
  -- The pin takes a square off one end and the drag zone gets the rest, so the
  -- two never overlap and a click is only ever one of them. Item spacing goes to
  -- zero for the duration: the gap is the explicit one below, and the automatic
  -- spacing on top of it would push the group past the room the split gave it.
  local spacing_pushed = false
  if r.ImGui_PushStyleVar and r.ImGui_StyleVar_ItemSpacing then
    r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 0, 0)
    spacing_pushed = true
  end
  r.ImGui_BeginGroup(ctx)
  if horizontal then
    draw_split_pin(thickness)
    r.ImGui_Dummy(ctx, thickness, gap)
  end
  local width = horizontal and thickness or math.max(UIScale.round(20), (avail_w or 0) - thickness - gap)
  local height = horizontal and math.max(UIScale.round(20), (avail_h or 0) - thickness - gap) or thickness
  r.ImGui_InvisibleButton(ctx, "##workbench_splitter", width, height)
  local hovered = r.ImGui_IsItemHovered(ctx)
  local active = r.ImGui_IsItemActive(ctx)
  if active and r.ImGui_GetMouseDragDelta then
    local drag_x, drag_y = r.ImGui_GetMouseDragDelta(ctx, 0, 0)
    local delta = horizontal and (drag_x or 0) or (drag_y or 0)
    if math.abs(delta) > 0 then
      app.settings.split_ratio = clamp((tonumber(app.settings.split_ratio) or 0.5) + delta / math.max(1, total), 0.18, 0.82)
      app.cache.split_ratio_dirty = true
      if r.ImGui_ResetMouseDragDelta then r.ImGui_ResetMouseDragDelta(ctx, 0) end
    end
  elseif app.cache.split_ratio_dirty then
    app.cache.split_ratio_dirty = nil
    save_settings()
  end
  local x1, y1 = r.ImGui_GetItemRectMin(ctx)
  local x2, y2 = r.ImGui_GetItemRectMax(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local background = Theme.colors.child_bg or Theme.colors.window_bg or 0x181818FF
  local rail_color = contrast_from_background(background, hovered and 0.16 or 0.11)
  local grip_color = active and Theme.colors.accent or contrast_from_background(background, hovered and 0.34 or 0.24)
  if horizontal then
    r.ImGui_DrawList_AddRectFilled(draw_list, x1 + 1, y1, x2 - 1, y2, rail_color, 3)
    r.ImGui_DrawList_AddRectFilled(draw_list, x1 + 3, y1 + 8, x2 - 3, y2 - 8, grip_color, 2)
  else
    r.ImGui_DrawList_AddRectFilled(draw_list, x1, y1 + 1, x2, y2 - 1, rail_color, 3)
    r.ImGui_DrawList_AddRectFilled(draw_list, x1 + 8, y1 + 3, x2 - 8, y2 - 3, grip_color, 2)
  end
  -- The kept pane gets an accent edge down the side of the splitter facing it,
  -- running the whole length. That is what says which pane is held; the pin
  -- itself only says whether one is.
  local pin = app.settings.split_pinned_pane
  if pin == "primary" or pin == "secondary" then
    local edge = UIScale.px(2)
    local first = pin == "primary"
    if horizontal then
      local ex = first and x1 or (x2 - edge)
      r.ImGui_DrawList_AddRectFilled(draw_list, ex, y1, ex + edge, y2, Theme.colors.accent, 1)
    else
      local ey = first and y1 or (y2 - edge)
      r.ImGui_DrawList_AddRectFilled(draw_list, x1, ey, x2, ey + edge, Theme.colors.accent, 1)
    end
  end
  if hovered or active then r.ImGui_SetTooltip(ctx, "Drag to resize split") end
  if not horizontal then
    r.ImGui_SameLine(ctx, 0, gap)
    draw_split_pin(thickness)
  end
  r.ImGui_EndGroup(ctx)
  if spacing_pushed then r.ImGui_PopStyleVar(ctx) end
end

local function draw_split_pane(module, slot, width, height, pane_flags)
  local visible = r.ImGui_BeginChild(ctx, "##workbench_split_" .. slot, width, height, 0, pane_flags)
  if visible then
    draw_module_instance(module, slot)
    r.ImGui_EndChild(ctx)
  end
end

local function draw_module_canvas()
  if is_home_active() then
    draw_home_view()
    return
  end
  local module = get_active_module()
  if not split_view_available() then
    draw_module_instance(module, "primary")
    return
  end
  local split_module = get_split_module()
  local available_w, available_h = r.ImGui_GetContentRegionAvail(ctx)
  local horizontal = split_orientation() == "horizontal"
  local splitter_size = splitter_thickness()
  local pane_flags = 0
  if r.ImGui_WindowFlags_NoScrollbar then pane_flags = pane_flags | r.ImGui_WindowFlags_NoScrollbar() end
  if r.ImGui_WindowFlags_NoScrollWithMouse then pane_flags = pane_flags | r.ImGui_WindowFlags_NoScrollWithMouse() end
  local ratio = clamp(tonumber(app.settings.split_ratio) or 0.5, 0.18, 0.82)
  if horizontal then
    local total_w = math.max(40, available_w or 240)
    local spacing_x = 7
    if r.ImGui_GetStyleVar and r.ImGui_StyleVar_ItemSpacing then
      local sx = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
      spacing_x = tonumber(sx) or spacing_x
    end
    local content_w = math.max(20, total_w - splitter_size - spacing_x * 2)
    local min_w = math.min(UIScale.round(220), math.floor(content_w * 0.45))
    local left_w = clamp(math.floor(content_w * ratio), min_w, math.max(min_w, content_w - min_w))
    local right_w = math.max(20, content_w - left_w)
    draw_split_pane(module, "primary", left_w, 0, pane_flags)
    r.ImGui_SameLine(ctx, 0, 0)
    draw_splitter(content_w, "horizontal")
    r.ImGui_SameLine(ctx, 0, 0)
    draw_split_pane(split_module, "secondary", right_w, 0, pane_flags)
    return
  end
  local total_h = math.max(40, available_h or 240)
  local spacing_y = 7
  if r.ImGui_GetStyleVar and r.ImGui_StyleVar_ItemSpacing then
    local _, current_spacing_y = r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing())
    spacing_y = tonumber(current_spacing_y) or spacing_y
  end
  local content_h = math.max(20, total_h - splitter_size - spacing_y * 2)
  local min_h = math.min(100, math.floor(content_h * 0.45))
  local top_h = math.floor(content_h * ratio)
  top_h = clamp(top_h, min_h, math.max(min_h, content_h - min_h))
  local bottom_h = math.max(20, content_h - top_h)
  draw_split_pane(module, "primary", 0, top_h, pane_flags)
  draw_splitter(content_h, "vertical")
  draw_split_pane(split_module, "secondary", 0, bottom_h, pane_flags)
end

local function module_rail_width()
  return UIScale.round(54)
end

-- A slim, always-visible strip of icon-only module tiles along the window edge.
-- Reuses the same icon art and click behaviour as the Home grid / dropdown.
local function draw_module_rail()
  local draw_list = r.ImGui_GetWindowDrawList(ctx)
  local rail_left = app.settings.sidebar_side ~= "right"
  local pad_outer = UIScale.round(0)
  local pad_inner = UIScale.round(10)
  local avail_w = r.ImGui_GetContentRegionAvail(ctx) or UIScale.round(40)
  -- Bias the tiles toward the outer edge (small outer margin, larger gap to the
  -- inner divider). Indent lives on the left, so it flips with the rail side.
  local tile = math.max(UIScale.round(20), avail_w - pad_outer - pad_inner)
  local inset = UIScale.round(7)
  local left_indent = rail_left and pad_outer or pad_inner
  r.ImGui_Dummy(ctx, 1, pad_outer)
  -- Guard against Indent(0): ImGui treats a 0 argument as the default IndentSpacing
  -- (~21px), which shoved the left-rail tiles off-centre.
  if left_indent > 0 then r.ImGui_Indent(ctx, left_indent) end

  local function tile_button(key, is_active, tooltip, on_activate, paint, on_context)
    r.ImGui_PushID(ctx, key)
    local clicked = r.ImGui_InvisibleButton(ctx, "##rail_tile", tile, tile)
    local hovered = r.ImGui_IsItemHovered(ctx)
    local right_clicked = on_context and r.ImGui_IsItemClicked and r.ImGui_IsItemClicked(ctx, 1)
    local x1, y1 = r.ImGui_GetItemRectMin(ctx)
    local x2, y2 = r.ImGui_GetItemRectMax(ctx)
    local bg = is_active and Theme.colors.accent_soft or (hovered and Theme.colors.frame_hover or Theme.colors.frame_bg)
    local border = (is_active or hovered) and Theme.colors.accent or Theme.colors.border
    local icon_color = Theme.text_for_background(bg, (hovered or is_active) and Theme.colors.accent or Theme.colors.text_dim, nil, 3)
    r.ImGui_DrawList_AddRectFilled(draw_list, x1, y1, x2, y2, bg, UIScale.px(5))
    r.ImGui_DrawList_AddRect(draw_list, x1, y1, x2, y2, border, UIScale.px(5), 0, is_active and UIScale.px(1.6) or UIScale.px(0.8))
    paint(x1, y1, x2, y2, icon_color)
    if hovered and tooltip then r.ImGui_SetTooltip(ctx, tooltip) end
    if clicked then on_activate() end
    if right_clicked then on_context() end
    r.ImGui_PopID(ctx)
  end

  for _, module in ipairs(app.modules) do
    if not is_module_hidden(module.id) then
      local mod = module
      local tip = tostring(mod.title or mod.id) .. "\nRight-click: show in split view"
      tile_button(mod.id, app.settings.active_module == mod.id, tip,
        function() if mod.on_click then mod.on_click() else set_active_view(mod.id) end end,
        function(x1, y1, x2, y2, color)
          draw_module_icon(draw_list, mod, (x1 + x2) * 0.5, (y1 + y2) * 0.5, tile - inset * 2, color)
        end,
        function() set_split_module(mod.id) end)
    end
  end

  if horizontal_rack_entry_visible() then
    tile_button("__hrack", false, tostring(HORIZONTAL_RACK_ENTRY.title),
      function() open_horizontal_rack() end,
      function(x1, y1, x2, y2, color)
        draw_module_icon(draw_list, HORIZONTAL_RACK_ENTRY, (x1 + x2) * 0.5, (y1 + y2) * 0.5, tile - inset * 2, color)
      end)
  end

  if left_indent > 0 then r.ImGui_Unindent(ctx, left_indent) end
end

local function visible_module_error_ids()
  local result = {}
  if is_home_active() then return result end
  local active = get_active_module()
  if active then result[active.id] = true end
  if split_view_available() then
    local split_module = get_split_module()
    if split_module then result[split_module.id] = true end
  end
  return result
end

local function module_error_status()
  local visible = visible_module_error_ids()
  for key, err in pairs(app.module_errors) do
    local module_id, phase = tostring(key):match("^(.-)%.(.+)$")
    module_id = module_id or tostring(key)
    phase = phase or "module"
    if phase ~= "draw" or visible[module_id] then return key, err end
  end
  return nil
end

local function module_error_text(key)
  local module_id, phase = tostring(key):match("^(.-)%.(.+)$")
  module_id = module_id or tostring(key)
  phase = phase or "module"
  local module = app.modules_by_id[module_id]
  local title = tostring(module and (module.title or module.id) or module_id)
  return title .. " " .. phase .. " error"
end

local function draw_status_bar()
  local selection = app.selection or {}
  local captured = UI.get_captured_info_line(app)
  local text = captured and tostring(captured.text or "") or (app.status or "Ready")
  local captured_options = captured and captured.options or {}
  local details = ""
  local severity = captured_options.severity or "info"
  if captured_options.details then details = tostring(captured_options.details) end
  if selection.track and selection.track.name then text = text .. " | Track: " .. selection.track.name end
  if selection.item and selection.item.take_name then text = text .. " | Take: " .. selection.item.take_name end
  local key, err = module_error_status()
  if key then
    text = module_error_text(key)
    details = tostring(err) .. "\n\nLogged to workbench_errors.txt."
    severity = "error"
  end
  UI.draw_info_line(ctx, text, { severity = severity, details = details, force = true })
end

local function update_modules()
  for _, module in ipairs(app.modules) do
    if module.update then
      local ok, err = pcall(module.update, app)
      if ok then clear_module_error(module.id .. ".update") else record_module_error(module.id .. ".update", err) end
    end
  end
end

local function shutdown()
  if app.cache.shutdown_done then return end
  app.cache.shutdown_done = true
  r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_RUNNING_KEY, "false", false)
  r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_HEARTBEAT_KEY, "", false)
  for _, module in ipairs(app.modules) do
    if module.shutdown then pcall(module.shutdown, app) end
  end
  if app.settings.theme_preset == "Unsaved Custom" then
    app.settings.theme_preset = app.cache.saved_theme_preset or "Graphite"
  end
  save_settings()
  -- The toolbar button goes back to off with the window.
  if app.cache.toggle_action and r.set_action_options then r.set_action_options(4) end
end

if r.atexit then r.atexit(shutdown) end

local function draw_shell()
  draw_top_bar()
  local status_h = app.settings.show_status and UI.info_line_height(ctx, true) or 0
  local avail_w, available_h = r.ImGui_GetContentRegionAvail(ctx)
  local canvas_h = math.max(40, (available_h or 240) - status_h)
  local canvas_flags = 0
  if r.ImGui_WindowFlags_NoScrollbar then canvas_flags = canvas_flags | r.ImGui_WindowFlags_NoScrollbar() end
  if r.ImGui_WindowFlags_NoScrollWithMouse then canvas_flags = canvas_flags | r.ImGui_WindowFlags_NoScrollWithMouse() end
  app.cache.captured_info_line = nil

  local rail_enabled = app.settings.sidebar_enabled == true
  local rail_w = rail_enabled and module_rail_width() or 0
  local rail_left = app.settings.sidebar_side ~= "right"
  local spacing = UIScale.gap(4)
  local rail_flags = 0
  if r.ImGui_WindowFlags_NoScrollbar then rail_flags = rail_flags | r.ImGui_WindowFlags_NoScrollbar() end
  local shell_draw_list = r.ImGui_GetWindowDrawList(ctx)
  local shell_origin_x, shell_origin_y = r.ImGui_GetCursorScreenPos(ctx)

  local function draw_rail_pane()
    if r.ImGui_PushStyleVar and r.ImGui_StyleVar_WindowPadding then
      r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), UIScale.round(4), UIScale.round(4))
    end
    local visible = r.ImGui_BeginChild(ctx, "##workbench_module_rail", rail_w, canvas_h, 0, rail_flags)
    if visible then
      draw_module_rail()
      r.ImGui_EndChild(ctx)
    end
    if r.ImGui_PopStyleVar and r.ImGui_StyleVar_WindowPadding then r.ImGui_PopStyleVar(ctx, 1) end
  end

  local function draw_canvas_pane(width)
    local child_visible = r.ImGui_BeginChild(ctx, "##workbench_module_canvas", width, canvas_h, 0, canvas_flags)
    if child_visible then
      UI.begin_info_line_capture(app)
      draw_module_canvas()
      UI.end_info_line_capture(app)
      r.ImGui_Dummy(ctx, 1, 1)
      r.ImGui_EndChild(ctx)
    end
  end

  if rail_enabled and rail_left then
    draw_rail_pane()
    r.ImGui_SameLine(ctx, 0, spacing)
    draw_canvas_pane(0)
  elseif rail_enabled then
    local canvas_w = math.max(40, (avail_w or 240) - rail_w - spacing)
    draw_canvas_pane(canvas_w)
    r.ImGui_SameLine(ctx, 0, spacing)
    draw_rail_pane()
  else
    draw_canvas_pane(0)
  end

  if rail_enabled then
    -- Divider sits on the rail band's inner edge, so tile->divider spacing equals
    -- the tile->outer-edge window padding on the other side of the strip.
    local sep_x = rail_left and (shell_origin_x + rail_w)
      or (shell_origin_x + (avail_w or 0) - rail_w)
    sep_x = math.floor(sep_x) + 0.5
    r.ImGui_DrawList_AddLine(shell_draw_list, sep_x, shell_origin_y, sep_x, shell_origin_y + canvas_h, Theme.colors.border, UIScale.px(1))
  end

  if app.settings.show_status then draw_status_bar() end
end

local MISSING_EXT_DISMISS_SECTION = "TK_WORKBENCH"
local MISSING_EXT_DISMISS_KEY = "missing_ext_dismissed"

local function collect_missing_extensions()
  local list = {}
  if not r.TK_StartFileDrag then
    list[#list + 1] = {
      title = "TK Native Helper",
      package = "reaper_tk_native_helper",
      desc = "Lets the Media Browser drop samples straight onto external plugin windows.",
    }
  end
  if r.GetExtState("TK_WORKBENCH_ACTION_CAPTURE", "available") ~= "true" then
    list[#list + 1] = {
      title = "TK Action Capture",
      package = "reaper_tk_action_capture",
      desc = "Captures REAPER actions so the Action Clipboard can record them.",
    }
  end
  return list
end

local function missing_ext_signature(list)
  local names = {}
  for _, entry in ipairs(list) do names[#names + 1] = entry.package end
  table.sort(names)
  return table.concat(names, "|")
end

local function draw_missing_extensions_popup()
  if not app.cache.missing_ext_open then return end
  local list = app.missing_extensions
  if not list or #list == 0 then app.cache.missing_ext_open = false return end
  r.ImGui_SetNextWindowSize(ctx, UIScale.round(440), 0, r.ImGui_Cond_Appearing())
  local visible, open = r.ImGui_Begin(ctx, "Missing extensions##tk_workbench_missing_ext", true, r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_AlwaysAutoResize())
  app.cache.missing_ext_open = open
  if visible then
    r.ImGui_TextColored(ctx, Theme.colors.warning, "Some native extensions are not installed")
    r.ImGui_Separator(ctx)
    r.ImGui_TextWrapped(ctx, "Install the packages below via ReaPack (Extensions category) and restart REAPER to enable the related features.")
    r.ImGui_Dummy(ctx, 1, UIScale.round(6))
    for _, entry in ipairs(list) do
      r.ImGui_TextColored(ctx, Theme.colors.accent, entry.title)
      r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
      r.ImGui_TextColored(ctx, Theme.colors.text_dim, "(" .. entry.package .. ")")
      r.ImGui_TextWrapped(ctx, entry.desc)
      r.ImGui_Dummy(ctx, 1, UIScale.round(6))
    end
    r.ImGui_Separator(ctx)
    local changed, dont_show = r.ImGui_Checkbox(ctx, "Don't show this again", app.cache.missing_ext_dismiss == true)
    if changed then app.cache.missing_ext_dismiss = dont_show end
    if r.ImGui_Button(ctx, "Close", UIScale.round(120), 0) then
      if app.cache.missing_ext_dismiss then
        r.SetExtState(MISSING_EXT_DISMISS_SECTION, MISSING_EXT_DISMISS_KEY, missing_ext_signature(list), true)
      end
      app.cache.missing_ext_open = false
    end
    r.ImGui_End(ctx)
  end
end

local function draw_frame()
  if r.ImGui_ValidatePtr and not r.ImGui_ValidatePtr(ctx, "ImGui_Context*") then
    ctx = r.ImGui_CreateContext(SCRIPT_NAME)
    app.ctx = ctx
    app.cache.tooltip = nil
    app.cache.ui_fonts = {}
    app.cache.ui_font_ctx = nil
  end
  set_ui_scale(app.settings.ui_scale or 1.0)
  -- Scanned after the modules have had their update, not before. A module's
  -- update is where the blocking work happens - the Project Browser opens a
  -- project there - and opening one frees every item and track in the old one.
  -- Snapshotting first left the pointers dangling for the drawing that follows,
  -- and a module reading one of them throws from inside its pcall, which leaves
  -- the id stack crooked and takes the next EndChild down with it.
  update_modules()
  app.selection = Selection.scan()
  r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_RUNNING_KEY, "true", false)
  r.SetExtState(MODULE_ACTION_EXT_SECTION, MODULE_ACTION_HEARTBEAT_KEY, tostring(r.time_precise and r.time_precise() or os.clock()), false)
  process_module_action_commands()
  profile_ui.apply_pending()
  UI.begin_tooltip_frame(app)
  r.ImGui_SetNextWindowSize(ctx, app.settings.window_width or 430, app.settings.window_height or 760, r.ImGui_Cond_FirstUseEver())
  apply_auto_collapse_window()
  if (app.settings.theme_preset or "Graphite") ~= Theme.current_preset then
    app.settings.theme_preset = Theme.set_preset(app.settings.theme_preset or "Graphite", app.settings.custom_themes)
  end
  -- the TK Theme preset follows TK Theme's palette when its look or colours change
  Theme.follow_tk_theme()
  local scaled_font_pushed = push_scaled_font()
  local theme_stack = Theme.push(ctx, app.settings.child_bg_alpha or 1.0)
  local workspace_style_vars = push_workspace_style()
  local auto_collapse_style_vars, auto_collapse_style_colors = push_auto_collapse_style()
  local window_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse()
  if r.ImGui_WindowFlags_NoFocusOnAppearing then
    window_flags = window_flags | r.ImGui_WindowFlags_NoFocusOnAppearing()
  end
  if app.settings.auto_collapse == true and app.cache.window_docked == false and r.ImGui_WindowFlags_NoMove then
    window_flags = window_flags | r.ImGui_WindowFlags_NoMove()
  end
  if r.ImGui_SetNextWindowBgAlpha then
    r.ImGui_SetNextWindowBgAlpha(ctx, app.settings.window_bg_alpha or 1.0)
  end
  if app.cache.focus_window then
    app.cache.focus_window = nil
    if r.ImGui_SetNextWindowFocus then r.ImGui_SetNextWindowFocus(ctx) end
  end
  local visible, open = r.ImGui_Begin(ctx, SCRIPT_NAME, true, window_flags)
  if visible then
    app.cache.window_x, app.cache.window_y = r.ImGui_GetWindowPos(ctx)
    app.cache.window_w, app.cache.window_h = r.ImGui_GetWindowSize(ctx)
    local docked = r.ImGui_IsWindowDocked and r.ImGui_IsWindowDocked(ctx) or false
    if app.cache.auto_collapse_collapsed and not docked then
      draw_auto_collapse_strip()
    else
      if app.settings.auto_collapse == true and not docked then
        local min_w, min_h = expanded_window_min_size()
        app.cache.auto_collapse_expanded_w = math.max(min_w, app.cache.window_w or app.settings.window_width or 430)
        app.cache.auto_collapse_expanded_h = math.max(min_h, app.cache.window_h or app.settings.window_height or 760)
      end
      draw_shell()
    end
    save_expanded_window_size(docked)
    update_auto_collapse_state(workbench_window_hovered(), docked)
    -- Only here: ReaImGui wants no End after a Begin that returned false, and it
    -- does that behind another docker tab and while the window is being undocked.
    r.ImGui_End(ctx)
  end
  if app.cache.keyboard_focus_tries then keyboard.apply_pending() end
  draw_preferences_settings()
  profile_ui.draw_picker()
  draw_missing_extensions_popup()
  UI.end_tooltip_frame(app)
  pop_auto_collapse_style(auto_collapse_style_vars, auto_collapse_style_colors)
  pop_workspace_style(workspace_style_vars)
  Theme.pop(ctx, theme_stack)
  pop_scaled_font(scaled_font_pushed)
  flush_window_size_if_dirty()
  return open
end

-- An ImGui structural failure inside a module (an unbalanced PushID or
-- BeginChild) invalidates the context on its way out, and every later call in
-- that frame then fails too -- including the ones that were meant to clean up.
-- Without this guard the very first of those errors ends the defer chain and
-- takes the whole window down. Catching it here costs one dropped frame:
-- draw_frame recreates the context at the top of the next one and carries on.
local function loop()
  Community.frame_start()
  local ok, result = pcall(draw_frame)
  if not ok then
    Community.frame_failed(result)
    record_module_error("workbench.frame", result)
    result = true -- keep going; the next frame starts from a fresh context
  end
  if result and not app.close_requested then
    r.defer(loop)
  else
    shutdown()
  end
end

ModuleLoader.load(app, module_names)
Community.start(app, {
  modules_changed = function()
    apply_module_order()
    save_settings()
  end
})
apply_module_order()
if first_start then profile_ui.open_picker() end
if app.settings.active_module ~= HOME_MODULE_ID and not app.modules_by_id[app.settings.active_module] and app.modules[1] then
  app.settings.active_module = app.modules[1].id
  save_settings()
end

app.missing_extensions = collect_missing_extensions()
if #app.missing_extensions > 0 and r.GetExtState(MISSING_EXT_DISMISS_SECTION, MISSING_EXT_DISMISS_KEY) ~= missing_ext_signature(app.missing_extensions) then
  app.cache.missing_ext_open = true
end

r.defer(loop)