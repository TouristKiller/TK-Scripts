-- core/community_env.lua
-- The surroundings a user's module runs in: its own globals, and REAPER's
-- functions with a check on ImGui's Begin/End and Push/Pop pairs.
--
-- Why the check: when a pair is out of balance ReaImGui reports it to REAPER
-- itself, and REAPER shows its error dialog for the whole of Workbench, even
-- when the error was caught here. So it has to be stopped before ImGui sees it.
-- A Pop or End too many becomes an ordinary Lua error in the module, and what a
-- module leaves open (also when it failed half-way) is closed for it.
--
-- Arguments are checked for the same reason: see core/community_signatures.lua.
--
-- This is not a fence. A module can still do anything a ReaScript can.

local r = reaper
local Signatures = require("core.community_signatures")
local M = {}

-- name = what closes it. cond: only open when the call returned true.
-- window: ImGui keeps a separate balance inside it.
local OPENERS = {
  Begin = { "End", cond = true, window = true },
  BeginChild = { "EndChild", cond = true, window = true },
  BeginPopup = { "EndPopup", cond = true, window = true },
  BeginPopupModal = { "EndPopup", cond = true, window = true },
  BeginPopupContextItem = { "EndPopup", cond = true, window = true },
  BeginPopupContextWindow = { "EndPopup", cond = true, window = true },
  BeginCombo = { "EndCombo", cond = true, window = true },
  BeginMenu = { "EndMenu", cond = true, window = true },
  BeginListBox = { "EndListBox", cond = true, window = true },
  BeginTooltip = { "EndTooltip", cond = true, window = true },
  BeginItemTooltip = { "EndTooltip", cond = true, window = true },
  BeginMenuBar = { "EndMenuBar", cond = true },
  BeginTable = { "EndTable", cond = true },
  BeginTabBar = { "EndTabBar", cond = true },
  BeginTabItem = { "EndTabItem", cond = true },
  BeginDragDropSource = { "EndDragDropSource", cond = true },
  BeginDragDropTarget = { "EndDragDropTarget", cond = true },
  TreeNode = { "TreePop", cond = true },
  TreeNodeEx = { "TreePop", cond = true, tree_flags = 4 },
  TreePush = { "TreePop" },
  BeginGroup = { "EndGroup" },
  BeginDisabled = { "EndDisabled" },
  PushID = { "PopID" },
  PushFont = { "PopFont" },
  PushStyleColor = { "PopStyleColor" },
  PushStyleVar = { "PopStyleVar" },
  PushItemWidth = { "PopItemWidth" },
  PushItemFlag = { "PopItemFlag" },
  PushTextWrapPos = { "PopTextWrapPos" },
  PushClipRect = { "PopClipRect" }
}

local CLOSERS = {}
for _, opener in pairs(OPENERS) do CLOSERS[opener[1]] = true end
local COUNTED = { PopStyleColor = true, PopStyleVar = true }

-- Things that belong to Workbench, which calls the module.
local REFUSED = {
  defer = "a module cannot use reaper.defer; Workbench calls draw(wb) and update(wb) every frame",
  runloop = "a module cannot use reaper.runloop; Workbench calls draw(wb) and update(wb) every frame",
  atexit = "a module cannot use reaper.atexit; use shutdown(wb)",
  ImGui_CreateContext = "a module cannot make its own ImGui context; use wb.ctx"
}

-- The balance of one module.
local function new_balance()
  local stack = {}
  local balance = {}

  function balance.open(name, opener, ctx)
    stack[#stack + 1] = { name = name, closer = opener[1], window = opener.window, ctx = ctx }
  end

  -- Checks one closing call and takes it off the list, or raises an error.
  function balance.close(closer)
    for index = #stack, 1, -1 do
      local item = stack[index]
      if item.closer == closer then
        if item.window and index < #stack then
          local top = stack[#stack]
          error(closer .. " while " .. top.name .. " is still open (it needs " .. top.closer .. " first)", 3)
        end
        table.remove(stack, index)
        return
      end
      if item.window then break end
    end
    error(closer .. " without anything to close" .. (OPENERS["Begin" .. closer:sub(4)] and (" (only call it when Begin" .. closer:sub(4) .. " returned true)") or ""), 3)
  end

  -- Closes what is still open, innermost first. Returns what that was.
  function balance.unwind()
    local left = nil
    for index = #stack, 1, -1 do
      local item = stack[index]
      stack[index] = nil
      left = (left and left .. ", " or "") .. item.name .. " (needs " .. item.closer .. ")"
      pcall(r["ImGui_" .. item.closer], item.ctx)
    end
    return left
  end

  return balance
end

-- fn as the module gets it: the same, or with the check around it.
local function tracked(balance, name, fn)
  local opener = OPENERS[name]
  if opener then
    return function(ctx, ...)
      local result = table.pack(fn(ctx, ...))
      local is_open = not opener.cond or result[1] == true
      if is_open and opener.tree_flags then
        local flags = tonumber((select(opener.tree_flags - 1, ...)))
        if flags and r.ImGui_TreeNodeFlags_NoTreePushOnOpen and flags & r.ImGui_TreeNodeFlags_NoTreePushOnOpen() ~= 0 then is_open = false end
      end
      if is_open then balance.open(name, opener, ctx) end
      return table.unpack(result, 1, result.n)
    end
  end
  if CLOSERS[name] then
    -- (passed on as they came: ReaImGui refuses an extra nil)
    return function(...)
      local count = COUNTED[name] and tonumber((select(2, ...))) or 1
      for _ = 1, count do balance.close(name) end
      return fn(...)
    end
  end
  return fn
end

local function checked(name, fn)
  return function(...)
    local problem = Signatures.problem(name, select("#", ...), ...)
    if problem then error("ImGui_" .. problem, 2) end
    return fn(...)
  end
end

-- A copy of a function table that fills itself as it is used. check: whether
-- the installed reference belongs to these functions.
local function proxy(balance, source, prefix, check)
  return setmetatable({}, {
    __index = function(self, key)
      local value = source[key]
      if type(value) == "function" and type(key) == "string" then
        if REFUSED[prefix == "" and "ImGui_" .. key or key] then
          local why = REFUSED[prefix == "" and "ImGui_" .. key or key]
          value = function() error(why, 2) end
        elseif key:sub(1, #prefix) == prefix then
          local name = key:sub(#prefix + 1)
          value = tracked(balance, name, value)
          if check then value = checked(name, value) end
        end
      end
      rawset(self, key, value)
      return value
    end
  })
end

-- Returns the globals for one module, and the function that closes what its
-- last call left open.
function M.new(folder)
  local balance = new_balance()
  local env = {}
  env._G = env
  env.reaper = proxy(balance, r, "ImGui_", true)

  -- A module that sets package.path must not change it for Workbench.
  env.package = setmetatable({ path = folder .. "?.lua", loaded = {} }, { __index = package })

  local function run_file(path)
    local file = io.open(path, "rb")
    if not file then error("cannot open " .. tostring(path), 3) end
    local text = file:read("a")
    file:close()
    local chunk, err = load(text, "@" .. path, "t", env)
    if not chunk then error(err, 3) end
    return chunk()
  end

  function env.dofile(path) return run_file(path) end

  -- Files next to the module, and ReaImGui's own: require "imgui" "0.10".
  function env.require(name)
    local loaded = env.package.loaded
    if loaded[name] ~= nil then return loaded[name] end
    if name == "imgui" then
      local keep = package.path
      package.path = r.ImGui_GetBuiltinPath() .. "/?.lua"
      local ok, versions = pcall(require, "imgui")
      package.path = keep
      if not ok then error(versions, 2) end
      loaded[name] = function(version)
        local major, minor = tostring(version):match("^(%d+)%.(%d+)")
        if tonumber(major) == 0 and tonumber(minor) < 10 then
          error('use require "imgui" "0.10" or newer in a Workbench module', 2)
        end
        local _, _, installed = r.ImGui_GetVersion()
        local same = tostring(installed):match("^%d+%.%d+") == major .. "." .. minor
        return proxy(balance, versions(version), "", same)
      end
      return loaded[name]
    end
    local path = folder .. name:gsub("%.", "/") .. ".lua"
    if not r.file_exists(path) then error("module '" .. name .. "' not found next to the module: " .. path, 2) end
    local value = run_file(path)
    loaded[name] = value == nil and true or value
    return loaded[name]
  end

  setmetatable(env, { __index = _G })
  return env, balance.unwind
end

return M
