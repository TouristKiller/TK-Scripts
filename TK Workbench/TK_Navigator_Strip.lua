-- @description TK Navigator Strip
-- @author TouristKiller
-- @version 0.2.0
-- @changelog:
--   + Dock > Above the arrange scrollbar: the bar lies over the arrange, just above its horizontal scrollbar, and moves along with it. Three heights. Needs js_ReaScriptAPI
--   + Initial release: the Workbench Navigator as a thin bar of its own, to dock above or below the arrange

local r = reaper

local SCRIPT_NAME = "TK Navigator Strip"
if not r.ImGui_CreateContext then
  r.ShowMessageBox("ReaImGui is required for " .. SCRIPT_NAME .. ".", SCRIPT_NAME, 0)
  return
end

-- Running the action again closes the strip, and a toolbar button shows it lit
-- while it is open.
if r.set_action_options then r.set_action_options(1 | 4) end

local script_path = debug.getinfo(1, "S").source:match("@?(.*[\\/])") or ""
local sep = package.config:sub(1, 1)
package.path = script_path .. "?.lua;" .. script_path .. "?" .. sep .. "init.lua;" .. package.path

local Theme = require("core.theme")
local UIScale = require("core.ui_scale")
local json = require("core.json")
local Navigator = require("core.navigator")

local EXT_SECTION = "TK_NAVIGATOR_STRIP"
local workbench_config_path = script_path .. (rawget(_G, "TK_WORKBENCH_CONFIG_NAME") or "config.json")

-- Theme and scale are Workbench's own: the strip has no settings page, so it
-- follows whatever is chosen there, also while both are open.
local look = { theme_preset = "Graphite", custom_themes = nil, ui_scale = 1.0 }
local workbench_last_raw = nil
local workbench_sync_next = 0

local function sync_workbench_settings()
  local file = io.open(workbench_config_path, "r")
  if not file then return end
  local content = file:read("*a")
  file:close()
  if not content or content == "" or content == workbench_last_raw then return end
  workbench_last_raw = content
  local ok, wb = pcall(json.decode, content)
  if not ok or type(wb) ~= "table" then return end
  if wb.theme_preset ~= nil then look.theme_preset = wb.theme_preset end
  if wb.custom_themes ~= nil then look.custom_themes = wb.custom_themes end
  if wb.ui_scale ~= nil then look.ui_scale = wb.ui_scale end
end

sync_workbench_settings()
UIScale.set(look.ui_scale)

-- Where REAPER has each of its dockers, for the labels of the Dock menu. Read
-- once: moving a docker while the strip is open is rare enough to reopen for.
local DOCK_SIDES = { [0] = "bottom", [1] = "left", [2] = "top", [3] = "right" }
local docker_labels = {}
do
  local ini = r.get_ini_file and r.get_ini_file()
  local file = ini and io.open(ini, "r")
  if file then
    for line in file:lines() do
      local idx, mode = line:match("^dockermode(%d+)=(%-?%d+)")
      if idx then
        mode = tonumber(mode) or 0
        local side = (mode & 32768) ~= 0 and "floating" or DOCK_SIDES[mode & 3]
        docker_labels[tonumber(idx)] = side
      end
    end
    file:close()
  end
end

-- ReaImGui names REAPER's docker n as dock id -(n + 1); 0 is not docked.
local saved_dock = tonumber(r.GetExtState(EXT_SECTION, "dock_id")) or 0
local pending_dock = saved_dock ~= 0 and saved_dock or nil

-- Attached: not in a docker but laid over the arrange, just above its
-- horizontal scrollbar, and moving along with it. Needs js_ReaScriptAPI.
local can_attach = r.JS_Window_FindChildByID ~= nil and r.JS_Window_GetRect ~= nil and r.ImGui_PointConvertNative ~= nil
local attached = can_attach and r.GetExtState(EXT_SECTION, "attached") == "1"
local ATTACH_HEIGHTS = { { "Low", 28 }, { "Medium", 40 }, { "High", 60 } }
local attach_h = tonumber(r.GetExtState(EXT_SECTION, "attach_h")) or 40
if attached then pending_dock = 0 end

local function set_attached(on)
  attached = on and can_attach
  r.SetExtState(EXT_SECTION, "attached", attached and "1" or "0", true)
end

local ctx = r.ImGui_CreateContext(SCRIPT_NAME)

-- The arrange in ImGui's coordinates, found the way TK ReaDecorator does it:
-- the rectangle of REAPER's track view (child 0x3E8 of the main window) through
-- PointConvertNative, which is what makes it right on macOS and Linux too, and
-- 15 pixels times REAPER's UI scale for each scrollbar. nil while there is no
-- arrange to hold on to.
local function arrange_rect()
  local main = r.GetMainHwnd()
  local arrange = main and r.JS_Window_FindChildByID(main, 0x3E8)
  if not arrange then return nil end
  local ok, left, top, right, bottom = r.JS_Window_GetRect(arrange)
  if not ok then return nil end
  local x1, y1 = r.ImGui_PointConvertNative(ctx, left, top)
  local x2, y2 = r.ImGui_PointConvertNative(ctx, right, bottom)
  if x1 > x2 then x1, x2 = x2, x1 end
  if y1 > y2 then y1, y2 = y2, y1 end
  local _, ui_scale = r.get_config_var_string("uiscale")
  local scroll = 15 * (tonumber(ui_scale) or 1)
  if x2 - x1 - scroll < 80 or y2 - y1 - scroll < 40 then return nil end
  return x1, y1, x2 - scroll, y2 - scroll
end
local app = { ctx = ctx, script_name = SCRIPT_NAME, script_path = script_path, status = "Ready", cache = {} }

local function ctx_is_valid()
  if not r.ImGui_ValidatePtr then return true end
  return r.ImGui_ValidatePtr(ctx, "ImGui_Context*")
end

local last_reported_error = nil
local function report_draw_error(err)
  err = tostring(err)
  if err == last_reported_error then return end
  last_reported_error = err
  r.ShowConsoleMsg("[" .. SCRIPT_NAME .. "] draw error:\n" .. err .. "\n")
end

local close_requested = false

local function draw_menu()
  if not r.ImGui_BeginPopup(ctx, "##nav_strip_menu") then return end
  if r.ImGui_BeginMenu(ctx, "Dock") then
    if r.ImGui_MenuItem(ctx, "Above the arrange scrollbar", nil, attached, can_attach) then
      set_attached(true)
      pending_dock = 0
    end
    if not can_attach and r.ImGui_IsItemHovered(ctx, r.ImGui_HoveredFlags_AllowWhenDisabled()) then
      r.ImGui_SetTooltip(ctx, "Needs the js_ReaScriptAPI extension.")
    end
    if r.ImGui_MenuItem(ctx, "Floating", nil, not attached and saved_dock == 0) then
      set_attached(false)
      pending_dock = 0
    end
    r.ImGui_Separator(ctx)
    for n = 0, 15 do
      local side = docker_labels[n]
      -- A floating docker is a window of its own, not a place beside the arrange.
      if side ~= "floating" then
        local label = "Docker " .. (n + 1) .. (side and (" (" .. side .. ")") or "")
        if r.ImGui_MenuItem(ctx, label, nil, not attached and saved_dock == -(n + 1)) then
          set_attached(false)
          pending_dock = -(n + 1)
        end
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  if attached and r.ImGui_BeginMenu(ctx, "Height") then
    for _, choice in ipairs(ATTACH_HEIGHTS) do
      if r.ImGui_MenuItem(ctx, choice[1], nil, attach_h == choice[2]) then
        attach_h = choice[2]
        r.SetExtState(EXT_SECTION, "attach_h", tostring(attach_h), true)
      end
    end
    r.ImGui_EndMenu(ctx)
  end
  r.ImGui_Separator(ctx)
  if r.ImGui_MenuItem(ctx, "Close") then close_requested = true end
  r.ImGui_EndPopup(ctx)
end

local function draw_strip()
  -- Docked or undocked by hand: remember that as well, not only the menu's choice.
  if not attached and r.ImGui_GetWindowDockID then
    local dock_id = r.ImGui_GetWindowDockID(ctx)
    if dock_id ~= saved_dock then
      saved_dock = dock_id
      r.SetExtState(EXT_SECTION, "dock_id", tostring(saved_dock), true)
    end
  end
  local width, height = r.ImGui_GetContentRegionAvail(ctx)
  if not Navigator.available() then
    r.ImGui_TextColored(ctx, Theme.colors.text_dim, "Navigator needs GetSet_ArrangeView2 (REAPER) or SWS.")
  else
    Navigator.draw(ctx, app, width, height, "Navigator", { strip = true })
  end
  -- Right-click on the map opens the menu. Not on the zoom chips at the right:
  -- there it stores a zoom.
  if r.ImGui_IsMouseClicked(ctx, 1) and r.ImGui_IsWindowHovered(ctx) then
    local mx = r.ImGui_GetMousePos(ctx)
    local wx = r.ImGui_GetWindowPos(ctx)
    local ww = r.ImGui_GetWindowSize(ctx)
    local chips = 4 * UIScale.round(20) + 4 * UIScale.gap(4) + UIScale.round(3)
    if mx < wx + ww - chips then r.ImGui_OpenPopup(ctx, "##nav_strip_menu") end
  end
  draw_menu()
end

local function loop()
  if not ctx_is_valid() then
    ctx = r.ImGui_CreateContext(SCRIPT_NAME)
    app.ctx = ctx
  end
  local now = r.time_precise()
  if now >= workbench_sync_next then
    workbench_sync_next = now + 0.5
    sync_workbench_settings()
  end
  UIScale.set(look.ui_scale or 1.0)
  if (look.theme_preset or "Graphite") ~= Theme.current_preset then
    look.theme_preset = Theme.set_preset(look.theme_preset or "Graphite", look.custom_themes)
  end

  local theme_stack = Theme.push(ctx)
  -- A bar this low has no room to give away to padding.
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), UIScale.round(3), UIScale.round(3))
  -- ImGui keeps a window at 32 pixels or more by itself, and then the Low height
  -- hangs over the scrollbar.
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowMinSize(), 1, 1)
  local window_flags = r.ImGui_WindowFlags_NoTitleBar() | r.ImGui_WindowFlags_NoScrollbar()
    | r.ImGui_WindowFlags_NoScrollWithMouse() | r.ImGui_WindowFlags_NoCollapse()
  local hidden = false
  if attached then
    local x1, _, x2, y2 = arrange_rect()
    if x1 then
      local h = UIScale.round(attach_h)
      r.ImGui_SetNextWindowPos(ctx, x1, y2 - h)
      r.ImGui_SetNextWindowSize(ctx, x2 - x1, h)
      window_flags = window_flags | r.ImGui_WindowFlags_NoMove() | r.ImGui_WindowFlags_NoResize()
        | r.ImGui_WindowFlags_NoDocking() | r.ImGui_WindowFlags_NoSavedSettings()
        | r.ImGui_WindowFlags_NoFocusOnAppearing()
    else
      -- No arrange on screen (hidden, or too small to sit on): nothing to draw
      -- on, so wait for it instead of floating about somewhere.
      hidden = true
    end
  else
    r.ImGui_SetNextWindowSize(ctx, UIScale.round(1100), UIScale.round(46), r.ImGui_Cond_FirstUseEver())
    r.ImGui_SetNextWindowSizeConstraints(ctx, UIScale.round(200), UIScale.round(24), 100000, 100000)
  end
  if pending_dock and not hidden and r.ImGui_SetNextWindowDockID then
    r.ImGui_SetNextWindowDockID(ctx, pending_dock)
    saved_dock = pending_dock
    r.SetExtState(EXT_SECTION, "dock_id", tostring(saved_dock), true)
    pending_dock = nil
  end
  local visible, open = false, true
  if not hidden then visible, open = r.ImGui_Begin(ctx, SCRIPT_NAME, true, window_flags) end
  if visible then
    local ok, err = pcall(draw_strip)
    if not ok then
      report_draw_error(err)
      if ctx_is_valid() then r.ImGui_TextColored(ctx, Theme.colors.danger, "Draw error (see ReaScript console)") end
    end
    if ctx_is_valid() then r.ImGui_End(ctx) end
  end
  if ctx_is_valid() then
    r.ImGui_PopStyleVar(ctx, 2)
    Theme.pop(ctx, theme_stack)
  end
  if open and not close_requested then r.defer(loop) end
end

r.atexit(function()
  if r.set_action_options then r.set_action_options(8) end
end)

r.defer(loop)
