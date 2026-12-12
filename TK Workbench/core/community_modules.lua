-- core/community_modules.lua
-- Modules made by users. They live outside the Workbench package, so an update
-- of Workbench never touches them:
--
--   Scripts/TK Workbench Modules/*.lua             put there by hand
--   Scripts/<repository>/TK Workbench Modules/*.lua  installed by ReaPack
--
-- A file is found by the tags in its first lines (@workbench_id and so on).
-- Looking for modules only READS those lines: the code of a module runs for the
-- first time after the user has switched it on.
--
-- A module gets one argument, the API table built in make_api below. It is kept
-- small on purpose: what is in it has to keep working.
--
-- A module that fails is stopped until the user presses Try again, so a broken
-- one costs a frame at most and never the rest of the window.

local r = reaper
local json = require("core.json")
local Theme = require("core.theme")
local UIScale = require("core.ui_scale")
local Selection = require("core.selection")
local Env = require("core.community_env")

local M = {}

M.API_VERSION = 1

local FOLDER = "TK Workbench Modules"
local HOME_MODULE_ID = "__home"
local SAVE_DELAY = 0.5
-- Lua instructions one call may take, some seconds' worth. Without it an
-- endless loop in a module hangs REAPER. A dialog left open does not count.
M.INSTRUCTION_LIMIT = 300000000

local MARK_SECTION = "TK_WORKBENCH_COMMUNITY"

local app, host           -- set by start()
local entries = {}        -- everything found, sorted by title
local by_id = {}
local queue = {}          -- switching on/off/reloading waits for the frame to end
local drawing = nil       -- the entry that drew last in this frame
local confirm_id = nil    -- the module that waits for a yes in Preferences

local function now()
  return r.time_precise()
end

local function scripts_root()
  return r.GetResourcePath() .. "/Scripts/"
end

function M.user_folder()
  return scripts_root() .. FOLDER .. "/"
end

local function data_folder()
  return M.user_folder() .. "_data/"
end

-- Files ----------------------------------------------------------------------

local function read_all(path)
  local file = io.open(path, "rb")
  if not file then return nil end
  local text = file:read("a")
  file:close()
  return text
end

local function read_json(path)
  local text = read_all(path)
  if not text or text == "" then return nil end
  local ok, value = pcall(json.decode, text)
  if ok and type(value) == "table" then return value end
  return nil, true
end

-- Encoded before the file is opened: a value JSON cannot hold must not leave an
-- empty file behind.
local function write_json(path, value)
  local ok, text = pcall(json.encode, value)
  if not ok then return false, text end
  r.RecursiveCreateDirectory(data_folder(), 0)
  local file, err = io.open(path, "wb")
  if not file then return false, err end
  file:write(text)
  file:close()
  return true
end

local function enabled_path() return data_folder() .. "_enabled.json" end
local function settings_path(id) return data_folder() .. id .. ".json" end

local function is_enabled(id)
  local list = read_json(enabled_path()) or {}
  return list[id] == true
end

local function store_enabled(id, on)
  local list = read_json(enabled_path()) or {}
  list[id] = on and true or nil
  -- (an empty table would be written as a list)
  if next(list) == nil then list._none = false end
  return write_json(enabled_path(), list)
end

-- Finding --------------------------------------------------------------------

-- The tags in a module's first lines. ReaPack's own (@description, @author,
-- @version) count, so a module needs no second header. nil: not a module.
function M.read_header(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local tags = {}
  for _ = 1, 60 do
    local line = file:read("L")
    if not line then break end
    local key, value = line:match("^%s*%-%-+%s*@([%w_]+)%s+(.-)%s*$")
    if key and tags[key] == nil then tags[key] = value end
  end
  file:close()
  if not tags.workbench_id then return nil end
  return {
    id = tags.workbench_id,
    title = tags.workbench_title or tags.description or tags.workbench_id,
    author = tags.author or "unknown",
    version = tags.version or "",
    about = tags.workbench_about or "",
    icon = (tags.workbench_icon or ""):sub(1, 3),
    api = tonumber(tags.workbench_api) or 1,
    path = path
  }
end

local function header_problem(header)
  if not header.id:match("^[%w_%-]+%.[%w_%-]+$") then
    return "its @workbench_id must look like yourname.module"
  end
  if header.api > M.API_VERSION then
    return "it needs a newer Workbench (module API " .. tostring(header.api) .. ")"
  end
  return nil
end

local function module_files()
  local files = {}
  local function collect(dir)
    r.EnumerateFiles(dir, -1)
    local index = 0
    while true do
      local name = r.EnumerateFiles(dir, index)
      if not name then break end
      if name:lower():match("%.lua$") then files[#files + 1] = dir .. name end
      index = index + 1
    end
  end
  collect(M.user_folder())
  local root = scripts_root()
  r.EnumerateSubdirectories(root, -1)
  local index = 0
  while true do
    local dir = r.EnumerateSubdirectories(root, index)
    if not dir then break end
    if dir ~= FOLDER then collect(root .. dir .. "/" .. FOLDER .. "/") end
    index = index + 1
  end
  return files
end

-- Reads the folders again. A module that is running keeps its entry.
function M.scan()
  local found, seen = {}, {}
  for _, path in ipairs(module_files()) do
    local header = M.read_header(path)
    if header then
      local problem = header_problem(header)
      if not problem and seen[header.id] then
        problem = "another file has the same @workbench_id: " .. seen[header.id].path
      end
      local entry = not problem and by_id[header.id] or {}
      for key, value in pairs(header) do entry[key] = value end
      entry.problem = problem
      if not problem then seen[header.id] = entry end
      found[#found + 1] = entry
    end
  end
  -- Running, but its file is gone: switch it off at the next frame.
  for id, entry in pairs(by_id) do
    if not seen[id] and entry.module then queue[#queue + 1] = { "unload", entry } end
  end
  table.sort(found, function(a, b) return a.title:lower() < b.title:lower() end)
  entries, by_id = found, seen
  return entries
end

function M.list() return entries end

-- The API --------------------------------------------------------------------

local function fill_defaults(into, defaults)
  for key, value in pairs(defaults) do
    if type(value) == "table" then
      if type(into[key]) ~= "table" then into[key] = {} end
      fill_defaults(into[key], value)
    elseif into[key] == nil then
      into[key] = value
    end
  end
end

-- The user's theme colours, always the current ones, and not to be changed.
local colors = setmetatable({}, {
  __index = function(_, key) return Theme.colors[key] end,
  __newindex = function() error("wb.colors cannot be changed", 2) end
})

-- text, cut short with "..." when it is wider than width (default: the room left
-- on this line).
local function cut_text(text, width)
  local ctx = app.ctx
  text = tostring(text or "")
  width = width or (r.ImGui_GetContentRegionAvail(ctx))
  if (r.ImGui_CalcTextSize(ctx, text)) <= width then return text end
  -- the places where a character ends, so none is cut in half
  local ends = {}
  for position in text:gmatch("()[^\128-\191][\128-\191]*") do
    if position > 1 then ends[#ends + 1] = position - 1 end
  end
  local low, high = 0, #ends
  while low < high do
    local middle = (low + high + 1) // 2
    if (r.ImGui_CalcTextSize(ctx, text:sub(1, ends[middle]) .. "...")) <= width then low = middle else high = middle - 1 end
  end
  return (low > 0 and text:sub(1, ends[low]) or "") .. "..."
end

local function make_api(entry)
  local wb = {
    api_version = M.API_VERSION,
    id = entry.id,
    folder = entry.path:match("^(.*[/\\])"),
    colors = colors,
    settings = entry.settings
  }
  -- The ReaImGui context can be replaced while Workbench runs, so it is looked
  -- up every time.
  setmetatable(wb, { __index = function(_, key) if key == "ctx" then return app.ctx end end })

  -- A size in pixels that follows the UI scale.
  function wb.px(value) return UIScale.round(value) end

  -- What gives one thing back, gives back one value. A second value would go
  -- along unnoticed in r.ImGui_Text(ctx, wb.fit(name)), one argument too many.

  -- The room left in the panel.
  function wb.width() return (r.ImGui_GetContentRegionAvail(app.ctx)) end
  function wb.height() return (select(2, r.ImGui_GetContentRegionAvail(app.ctx))) end

  -- Workbench is mostly docked left or right, so a panel can be narrow. These
  -- three help a module to fit. Widths are in pixels, as wb.px gives them.

  -- text, cut short with "..." when it is wider than width (default: the room
  -- left on this line).
  wb.fit = cut_text

  -- How many columns of at least min_width fit next to each other (one or
  -- more), and how wide each is.
  function wb.columns(min_width, most)
    local ctx = app.ctx
    local room = (r.ImGui_GetContentRegionAvail(ctx))
    local gap = (r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing()))
    local count = math.max(1, math.floor((room + gap) / (min_width + gap)))
    if most then count = math.max(1, math.min(count, most)) end
    return count, math.max(1, math.floor((room - gap * (count - 1)) / count))
  end

  -- Puts the next widget beside the last one, but only when it fits; otherwise
  -- it goes on a line of its own. next_item: its width, or the label of a
  -- button. Returns whether it fits.
  function wb.same_line(next_item)
    local ctx = app.ctx
    local width = next_item
    if type(next_item) == "string" then
      local label = next_item:match("^(.-)##") or next_item
      width = (r.ImGui_CalcTextSize(ctx, label)) + 2 * (r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_FramePadding()))
    end
    local right = (r.ImGui_GetCursorScreenPos(ctx)) + (r.ImGui_GetContentRegionAvail(ctx))
    local gap = (r.ImGui_GetStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing()))
    local fits = (r.ImGui_GetItemRectMax(ctx)) + gap + width <= right
    if fits then r.ImGui_SameLine(ctx) end
    return fits
  end

  -- Text for Workbench's status line.
  function wb.status(text) app.status = tostring(text) end

  -- Keep wb.settings. May be called as often as you like: the file is written
  -- once things are quiet.
  function wb.save() entry.save_at = now() + SAVE_DELAY end

  -- The first selected track, or nil.
  function wb.track() return Selection.valid_track(r.GetSelectedTrack(0, 0)) end

  -- All selected tracks, in order.
  function wb.tracks()
    local list = {}
    for index = 0, r.CountSelectedTracks(0) - 1 do list[#list + 1] = r.GetSelectedTrack(0, index) end
    return list
  end

  -- The first selected item, or nil.
  function wb.item() return Selection.valid_item(r.GetSelectedMediaItem(0, 0)) end

  -- Run a function as one undo step. The step is closed when it fails as well.
  function wb.undo(label, action)
    r.Undo_BeginBlock()
    r.PreventUIRefresh(1)
    local ok, err = pcall(action)
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock(tostring(label), -1)
    if not ok then error(err, 0) end
  end

  return wb
end

-- Running --------------------------------------------------------------------

local function write_settings(entry)
  entry.save_at = nil
  local ok, err = write_json(settings_path(entry.id), entry.api.settings)
  if not ok then
    app.record_module_error(entry.id .. ".settings", err)
    app.status = entry.title .. ": its settings could not be saved"
  end
end

-- A wrong argument to an ImGui function makes REAPER end the whole script, also
-- when the error was caught here. Workbench would open the same module at the
-- next start and be ended again. So the module that failed is noted, the note
-- is taken away by the next frame, and a note still there at the start means
-- that frame never came.
local function set_mark(text) r.SetExtState(MARK_SECTION, app.script_name, text, false) end

local function set_fault(entry, where, err)
  entry.fault = tostring(err)
  set_mark(entry.id .. "\n" .. entry.fault)
  app.record_module_error(entry.id .. "." .. where, "by " .. entry.author .. ": " .. entry.fault)
  -- Shown in the module's own panel from here on, not in the status line.
  app.clear_module_error(entry.id .. "." .. where)
end

-- One call into a module's code, with the limit on its length.
local function call(entry, fn)
  local function too_long() error("stopped: it kept running without coming back (an endless loop?)", 0) end
  debug.sethook(too_long, "", M.INSTRUCTION_LIMIT)
  local ok, result = pcall(fn, entry.api)
  debug.sethook()
  local left_open = entry.unwind()
  if ok and left_open then return false, "left open: " .. left_open end
  return ok, result
end

-- The module's shutdown, once for every start. Also right after an error: a
-- module may have changed something in REAPER that it has to put back.
local function finish(entry)
  if not entry.started then return end
  entry.started = false
  if not entry.code.shutdown then return end
  local ok, err = call(entry, entry.code.shutdown)
  if ok then return end
  -- (the first error is the one worth showing)
  if entry.fault then err = entry.fault .. "\nand then in shutdown: " .. tostring(err) end
  set_fault(entry, "shutdown", err)
end

local function guarded(entry, where, fn)
  local ok, result = call(entry, fn)
  if not ok then
    set_fault(entry, where, result)
    finish(entry)
  end
  return ok, result
end

local function draw_fault(entry)
  local ctx = app.ctx
  r.ImGui_TextColored(ctx, Theme.colors.warning, entry.title .. " has been stopped")
  r.ImGui_PushTextWrapPos(ctx, 0)
  r.ImGui_TextColored(ctx, Theme.colors.text_dim, "This module is made by " .. entry.author .. " and is not part of Workbench. Please report this to them.")
  r.ImGui_Spacing(ctx)
  r.ImGui_Text(ctx, entry.fault)
  r.ImGui_PopTextWrapPos(ctx)
  r.ImGui_Spacing(ctx)
  if r.ImGui_Button(ctx, "Try again##community_retry") then queue[#queue + 1] = { "reload", entry } end
  r.ImGui_SameLine(ctx)
  if r.ImGui_Button(ctx, "Switch off##community_off") then queue[#queue + 1] = { "off", entry } end
  -- A value the module cannot handle is kept too, and then Try again never helps.
  if r.ImGui_Button(ctx, "Reset its settings##community_reset") then queue[#queue + 1] = { "reset", entry } end
end

local function draw_entry(entry)
  if entry.fault then return draw_fault(entry) end
  local ctx = app.ctx
  drawing = entry
  -- The Workbench canvas does not scroll; a panel of its own does.
  if r.ImGui_BeginChild(ctx, "##community_" .. entry.id, 0, 0) then
    guarded(entry, "draw", entry.code.draw)
    -- (ImGui complains about a SetCursorPos with nothing drawn after it)
    r.ImGui_Dummy(ctx, 0, 0)
    r.ImGui_EndChild(ctx)
  end
end

-- What Workbench gets to see: a module like its own.
local function make_module(entry)
  return {
    id = entry.id,
    title = entry.title,
    icon = entry.icon,
    version = entry.version,
    community = entry,
    draw = function() draw_entry(entry) end,
    update = function()
      if entry.save_at and now() >= entry.save_at then write_settings(entry) end
      if not entry.fault and entry.code.update then guarded(entry, "update", entry.code.update) end
    end,
    shutdown = function()
      finish(entry)
      if entry.save_at then write_settings(entry) end
    end
  }
end

-- Globals a module makes stay its own: they cannot reach Workbench or another
-- module by accident. See core/community_env.lua.
local function load_code(entry)
  local text = read_all(entry.path)
  if not text then return nil, "the file could not be read" end
  local env
  env, entry.unwind = Env.new(entry.api.folder)
  local chunk, err = load(text, "@" .. entry.path, "t", env)
  if not chunk then return nil, err end
  return chunk
end

local function set_aside(entry)
  local path = settings_path(entry.id)
  os.remove(path .. ".bak")
  os.rename(path, path .. ".bak")
end

local function start_entry(entry)
  entry.fault, entry.save_at, entry.code, entry.started = nil, nil, {}, false
  local settings, damaged = read_json(settings_path(entry.id))
  -- The module starts with its defaults.
  if damaged then set_aside(entry) end
  entry.settings = settings or {}
  entry.api = make_api(entry)
  local chunk, err = load_code(entry)
  if not chunk then return set_fault(entry, "load", err) end
  local ok, code = guarded(entry, "load", chunk)
  if not ok then return end
  if type(code) ~= "table" or type(code.draw) ~= "function" then
    return set_fault(entry, "load", "the file must return a table with a draw function")
  end
  entry.code = code
  if type(code.defaults) == "table" then fill_defaults(entry.settings, code.defaults) end
  entry.started = true
  if code.init then guarded(entry, "init", code.init) end
end

local function attach(entry, ended_by)
  if entry.module then return end
  if ended_by then
    entry.code, entry.fault = {}, "REAPER closed Workbench because of an error in this module:\n" .. ended_by
  else
    start_entry(entry)
  end
  entry.module = make_module(entry)
  app.modules[#app.modules + 1] = entry.module
  app.modules_by_id[entry.id] = entry.module
end

local function detach(entry)
  if not entry.module then return end
  entry.module.shutdown()
  for index = #app.modules, 1, -1 do
    if app.modules[index] == entry.module then table.remove(app.modules, index) end
  end
  app.modules_by_id[entry.id] = nil
  entry.module, entry.code, entry.api, entry.fault = nil, nil, nil, nil
  local settings = app.settings
  if settings.split_module == entry.id then
    settings.split_module = ""
    settings.split_view_enabled = false
  end
  if settings.active_module == entry.id then
    settings.active_module = HOME_MODULE_ID
    settings.split_pinned_pane = ""
    settings.split_pinned_return = ""
  end
end

local function show_in_lists(id)
  local hidden = app.settings.hidden_modules
  if type(hidden) == "table" then hidden[id] = nil end
end

function M.enable(entry) queue[#queue + 1] = { "on", entry } end
function M.disable(entry) queue[#queue + 1] = { "off", entry } end
function M.reload(entry) queue[#queue + 1] = { "reload", entry } end

local function run_queue()
  if #queue == 0 then return end
  local jobs = queue
  queue = {}
  for _, job in ipairs(jobs) do
    local action, entry = job[1], job[2]
    if action == "on" then
      local ok, err = store_enabled(entry.id, true)
      show_in_lists(entry.id)
      attach(entry)
      app.status = ok and (entry.title .. " is on") or ("Could not remember that " .. entry.title .. " is on: " .. tostring(err))
    elseif action == "off" then
      store_enabled(entry.id, false)
      detach(entry)
      app.status = entry.title .. " is off"
    elseif action == "unload" then
      detach(entry)
      app.status = entry.title .. " is gone from the modules folder"
    elseif (action == "reload" or action == "reset") and entry.module then
      local header = M.read_header(entry.path)
      entry.module.shutdown()
      if action == "reset" then set_aside(entry) end
      if header and header.id == entry.id then
        for key, value in pairs(header) do entry[key] = value end
        entry.module.title, entry.module.icon, entry.module.version = entry.title, entry.icon, entry.version
      end
      start_entry(entry)
      app.status = entry.title .. (entry.fault and " still fails" or " reloaded")
    end
  end
  host.modules_changed()
end

-- Called by Workbench --------------------------------------------------------

-- Once, after its own modules are loaded.
-- callbacks.modules_changed: the list of modules is different now.
function M.start(workbench, callbacks)
  app, host = workbench, callbacks
  local marked, reason = r.GetExtState(MARK_SECTION, app.script_name):match("^([^\n]+)\n(.*)$")
  set_mark("")
  M.scan()
  for _, entry in ipairs(entries) do
    if not entry.problem and is_enabled(entry.id) then attach(entry, entry.id == marked and reason) end
  end
end

-- Before every frame.
function M.frame_start()
  drawing = nil
  set_mark("")
  local ok, err = pcall(run_queue)
  if not ok then app.record_module_error("community_modules", err) end
end

-- After a frame that failed as a whole, which is what something ImGui refuses
-- outright does. The module that drew last is stopped; without this every next
-- frame could fail the same way and the window would be gone.
function M.frame_failed(err)
  if drawing and not drawing.fault then
    set_fault(drawing, "draw", "the window failed while this module was on screen\n" .. tostring(err))
    finish(drawing)
  end
end

-- Preferences > Modules, under Workbench's own list.
local function open_folder(path)
  if r.CF_ShellExecute then r.CF_ShellExecute(path) else app.status = "Folder: " .. path end
end

function M.draw_preferences(ctx)
  local width, indent = UIScale.round(360), r.ImGui_GetFrameHeight(ctx) + UIScale.round(6)
  local left = r.ImGui_GetCursorPosX(ctx)
  local dim = Theme.colors.text_dim

  local function wrapped(color, text, from)
    r.ImGui_SetCursorPosX(ctx, left + from)
    r.ImGui_PushTextWrapPos(ctx, left + width)
    r.ImGui_TextColored(ctx, color, text)
    r.ImGui_PopTextWrapPos(ctx)
  end

  wrapped(dim, "Modules other people made. Experimental.", 0)
  if r.ImGui_SmallButton(ctx, "Open folder##community_folder") then
    r.RecursiveCreateDirectory(M.user_folder(), 0)
    open_folder(M.user_folder())
  end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Put modules you downloaded here, then click Rescan") end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  if r.ImGui_SmallButton(ctx, "Guide and example##community_guide") then open_folder(app.script_path .. "community") end
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "How to make a module of your own") end
  r.ImGui_SameLine(ctx, 0, UIScale.gap(6))
  if r.ImGui_SmallButton(ctx, "Rescan##community_rescan") then
    M.scan()
    app.status = tostring(#entries) .. " user module" .. (#entries == 1 and "" or "s") .. " found"
  end
  r.ImGui_Separator(ctx)
  -- (keeps the window this wide, whatever is in the list)
  r.ImGui_Dummy(ctx, width, 1)
  if #entries == 0 then
    return wrapped(dim, "None found. Put a module in the folder and click Rescan.", 0)
  end

  for index, entry in ipairs(entries) do
    r.ImGui_PushID(ctx, "community_" .. index)
    local on = entry.module ~= nil
    if entry.problem then
      r.ImGui_SetCursorPosX(ctx, left + indent)
    else
      local changed, value = r.ImGui_Checkbox(ctx, "##on", on)
      if changed then
        if value then confirm_id = entry.id else M.disable(entry) end
      end
      r.ImGui_SameLine(ctx, left + indent)
    end
    r.ImGui_AlignTextToFramePadding(ctx)
    r.ImGui_Text(ctx, cut_text(entry.title, width - indent - UIScale.round(130)))
    r.ImGui_SameLine(ctx)
    r.ImGui_TextColored(ctx, dim, entry.version:sub(1, 12))
    if on then
      local label = "Reload"
      r.ImGui_SameLine(ctx, left + width - UIScale.text_width(ctx, label) - UIScale.round(10))
      if r.ImGui_SmallButton(ctx, label) then M.reload(entry) end
      if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Read the file again after changing it") end
    end
    wrapped(dim, "by " .. entry.author, indent)
    if entry.about ~= "" then wrapped(dim, entry.about, indent) end
    if entry.problem then
      wrapped(Theme.colors.warning, "Cannot be used: " .. entry.problem, indent)
    elseif entry.fault then
      wrapped(Theme.colors.warning, "Stopped by an error. Open the module to see it.", indent)
    elseif not on and confirm_id == entry.id then
      wrapped(Theme.colors.warning, "This is a script by " .. entry.author .. ". It is not part of Workbench. It can do anything a ReaScript can, with your files too. Only switch it on if you trust where it came from.", indent)
      r.ImGui_SetCursorPosX(ctx, left + indent)
      if r.ImGui_Button(ctx, "Switch on") then
        confirm_id = nil
        M.enable(entry)
      end
      r.ImGui_SameLine(ctx)
      if r.ImGui_Button(ctx, "Cancel") then confirm_id = nil end
    end
    r.ImGui_Spacing(ctx)
    r.ImGui_PopID(ctx)
  end
end

return M
