local r = reaper

-- The TK Theme Bit inspector inside Workbench. This runs Bit's own file, not a copy of it:
-- its window calls land in the module's panel, and everything else goes on as in its own window.
-- It gets a REAPER function table of its own, because Bit's skin wraps the drawing calls and
-- those wraps must not colour the rest of Workbench.
local M = {
  id = "bit_inspector",
  title = "Bit Inspector",
  icon = "BIT",
  version = "0.1.0"
}

local FOLDER = r.GetResourcePath() .. "/Scripts/TK Scripts/TK Theme Bit/"
local FILE = FOLDER .. "TK_Theme_Bit_Inspector.lua"
local guest = nil

-- ImGui's own spacing, which the inspector is drawn for (Workbench has its own, and scales it)
local STYLE_VARS = {
  { "ImGui_StyleVar_FramePadding", 4, 3 }, { "ImGui_StyleVar_ItemSpacing", 8, 4 },
  { "ImGui_StyleVar_ItemInnerSpacing", 4, 4 }, { "ImGui_StyleVar_ChildRounding", 0 },
  { "ImGui_StyleVar_PopupRounding", 0 }, { "ImGui_StyleVar_FrameBorderSize", 0 },
  { "ImGui_StyleVar_ChildBorderSize", 1 }, { "ImGui_StyleVar_PopupBorderSize", 1 },
  { "ImGui_StyleVar_ScrollbarSize", 14 }, { "ImGui_StyleVar_GrabMinSize", 12 },
  { "ImGui_StyleVar_IndentSpacing", 21 }, { "ImGui_StyleVar_WindowMinSize", 1, 1 }
}

local function nothing() end

-- What the inspector opens in ImGui and what closes it, so that a frame that fails half-way can be
-- closed again: left open it would take Workbench down. { closer, only open when it returned true }
local PAIRS = {
  BeginChild = { "EndChild", true }, BeginPopup = { "EndPopup", true }, BeginPopupModal = { "EndPopup", true },
  BeginPopupContextItem = { "EndPopup", true }, BeginPopupContextWindow = { "EndPopup", true },
  BeginCombo = { "EndCombo", true }, BeginMenu = { "EndMenu", true }, BeginListBox = { "EndListBox", true },
  BeginTooltip = { "EndTooltip", true }, BeginItemTooltip = { "EndTooltip", true }, BeginTable = { "EndTable", true },
  BeginTabBar = { "EndTabBar", true }, BeginTabItem = { "EndTabItem", true },
  BeginDragDropSource = { "EndDragDropSource", true }, BeginDragDropTarget = { "EndDragDropTarget", true },
  TreeNode = { "TreePop", true }, BeginGroup = { "EndGroup" }, BeginDisabled = { "EndDisabled" }, PushID = { "PopID" },
  PushFont = { "PopFont" }, PushStyleColor = { "PopStyleColor" }, PushStyleVar = { "PopStyleVar" },
  PushItemWidth = { "PopItemWidth" }, PushItemFlag = { "PopItemFlag" }, PushTextWrapPos = { "PopTextWrapPos" }
}
local CLOSES = {}
for _, p in pairs(PAIRS) do CLOSES[p[1]] = true end

-- REAPER's functions as the inspector gets them: a table of its own (its changes stay in there),
-- with the pairs above noted. Returns it and the function that closes what was left open.
local function own_reaper(ctx)
  local open = {}
  local x = setmetatable({}, { __index = function(self, key)
    local fn = r[key]
    local name = type(fn) == "function" and type(key) == "string" and key:match("^ImGui_(.+)")
    local pair = name and PAIRS[name]
    if pair then
      local raw, closer, asks = fn, pair[1], pair[2]
      fn = function(...)
        if asks then
          local a, b, c = raw(...)
          if a then open[#open + 1] = closer end
          return a, b, c
        end
        open[#open + 1] = closer
        return raw(...)
      end
    elseif name and CLOSES[name] then
      local raw = fn
      local many = name == "PopStyleColor" or name == "PopStyleVar"
      fn = function(c, n)
        for _ = 1, many and n or 1 do
          for i = #open, 1, -1 do
            if open[i] == name then table.remove(open, i) break end
          end
        end
        if n ~= nil then return raw(c, n) end
        return raw(c)
      end
    end
    rawset(self, key, fn)
    return fn
  end })
  return x, function()
    local left = #open > 0 and table.concat(open, ", ") or nil
    for i = #open, 1, -1 do
      pcall(r["ImGui_" .. open[i]], ctx)
      open[i] = nil
    end
    return left
  end
end

local function start(ctx)
  local x, unwind = own_reaper(ctx)
  local env = setmetatable({ reaper = x, TKBIT_HOST = "TK Workbench" }, { __index = _G })
  env._G = env
  function env.dofile(path)
    local chunk, err = loadfile(path, "t", env)
    if not chunk then error(err, 2) end
    return chunk()
  end
  local g = { ctx = ctx, unwind = unwind, attached = {} }
  local function set(name, fn) rawset(x, name, fn) end
  set("ImGui_CreateContext", function() return ctx end)
  set("ImGui_Attach", function(c, object)
    r.ImGui_Attach(c, object)
    g.attached[#g.attached + 1] = object
  end)
  set("defer", function(fn)
    -- the first one is its frame; asked for again it stays open; anything else runs outside the frame
    if not g.frame then g.frame = fn return end
    if fn == g.frame then g.again = true return end
    r.defer(function()
      local ok, err = pcall(fn)
      if not ok then g.failed = err end
    end)
  end)
  set("atexit", function(fn) g.at_exit = fn end)
  set("ImGui_Begin", function(c) return x.ImGui_BeginChild(c, "##bit_inspector", 0, 0, r.ImGui_ChildFlags_AlwaysUseWindowPadding(), 0), true end)
  set("ImGui_End", function(c) return x.ImGui_EndChild(c) end)
  set("ImGui_SetNextWindowSize", nothing)
  set("ImGui_SetNextWindowDockID", nothing)
  -- these are about the script that is running: that is Workbench
  set("set_action_options", nothing)
  set("get_action_context", function() return false, "", 0, 0, 0, 0, 0, "" end)
  set("SetToggleCommandState", nothing)
  set("RefreshToolbar2", nothing)
  env.dofile(FILE)
  return g
end

local function stop()
  local g = guest
  guest = nil
  if not g then return end
  if g.at_exit then pcall(g.at_exit) end
  if r.ImGui_ValidatePtr(g.ctx, "ImGui_Context*") then
    for _, object in ipairs(g.attached) do pcall(r.ImGui_Detach, g.ctx, object) end
  end
end

function M.draw(app)
  local ctx = app.ctx
  if not r.file_exists(FILE) then
    r.ImGui_TextWrapped(ctx, "This module needs TK Theme Bit. Install it through ReaPack.")
    return
  end
  if M.failed then                        -- stopped: not again on every frame
    r.ImGui_TextWrapped(ctx, "The inspector stopped:\n" .. M.failed)
    if r.ImGui_Button(ctx, "Try again") then M.failed = nil end
    return
  end
  if guest and guest.ctx ~= ctx then stop() end          -- (Workbench made a new context)
  if not guest then
    local ok, g = pcall(start, ctx)
    if not ok then M.failed = tostring(g) error(g, 0) end
    guest = g
  end
  local pushed = 0
  for _, v in ipairs(STYLE_VARS) do
    if r[v[1]] then
      if v[3] then r.ImGui_PushStyleVar(ctx, r[v[1]](), v[2], v[3]) else r.ImGui_PushStyleVar(ctx, r[v[1]](), v[2]) end
      pushed = pushed + 1
    end
  end
  local ok, err = pcall(guest.frame)
  local left = guest.unwind()
  r.ImGui_PopStyleVar(ctx, pushed)
  err = not ok and err or guest.failed or (left and "left open: " .. left)
  if err then
    stop()
    M.failed = tostring(err)
    error(err, 0)
  end
end

function M.shutdown() stop() end

return M
