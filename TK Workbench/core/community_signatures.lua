-- core/community_signatures.lua
-- Checks the arguments of a user module's ImGui calls before they are made.
--
-- A wrong argument makes REAPER end the whole script, also when the error was
-- caught. Easily done: wb.something() as the last argument that returns two
-- values is one argument too many. So the call is checked here first, and a
-- wrong one becomes an ordinary error in the module.
--
-- What every function takes is read from the reference ReaImGui installs along
-- with itself. Without that file, or when it is of another version than the one
-- that is loaded, nothing is checked.

local r = reaper
local M = {}

local signatures = nil     -- name -> list of { type, required }

-- What ImGui_ValidatePtr can tell. Not a DrawList or Viewport: it calls valid
-- ones invalid too.
local POINTERS = {}
for kind in ("Context DrawListSplitter Font Function Image Bitmap ImageSet ListClipper TextFilter"):gmatch("%a+") do
  POINTERS["ImGui_" .. kind] = true
end

local function plain(html)
  return (html:gsub("<[^>]*>", ""):gsub("&quot;", '"'):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"))
end

local function read_reference()
  local found = {}
  local file = io.open(r.GetResourcePath() .. "/Data/reaper_imgui_doc.html", "rb")
  if not file then return found end
  local text = file:read("a")
  file:close()
  local _, _, installed = r.ImGui_GetVersion()
  if not text:find(tostring(installed), 1, true) then return found end
  for code in text:gmatch("<code>(.-)</code>") do
    -- Only the Lua signatures: ImGui.Name(Type name, ...), types marked "st".
    if #code < 4000 and code:find("ImGui.", 1, true) and not code:find("\n", 1, true) then
      local name, list = plain(code):match("^.-ImGui%.([%w_]+)%((.*)%)%s*$")
      if name and not found[name] and not list:find("...", 1, true) then
        local arguments, valid = {}, true
        for argument in list:gmatch("[^,]+") do
          local kind, _, default = argument:match("^%s*([%w_%.]+)%s+([%w_]+)%s*(=?)")
          if not kind then valid = false break end
          arguments[#arguments + 1] = { kind = kind, required = default == "" }
        end
        if valid then found[name] = arguments end
      end
    end
  end
  return found
end

local function wrong_value(value, argument)
  local kind = argument.kind
  if value == nil then
    -- (nil is fine as a boolean, and PushFont takes it: only change the size)
    if argument.required and kind ~= "ImGui_Font" and kind ~= "boolean" then return "is nil, it needs " .. (kind:match("^[IAi]") and "an " or "a ") .. kind end
    return nil
  end
  if kind == "number" or kind == "integer" then
    local number = tonumber(value)
    if not number then return "is a " .. type(value) .. ", it needs a " .. kind end
    if kind == "integer" and not math.tointeger(number) then return "is " .. tostring(value) .. ", it needs a whole number" end
  elseif kind == "string" then
    if type(value) ~= "string" and type(value) ~= "number" then return "is a " .. type(value) .. ", it needs a string" end
  elseif kind:match("^ImGui_") then
    if type(value) ~= "userdata" then return "is a " .. type(value) .. ", it needs an " .. kind end
    if POINTERS[kind] and not r.ImGui_ValidatePtr(value, kind .. "*") then return "is an " .. kind .. " that no longer exists" end
  end
  return nil
end

-- What is wrong with a call, or nil. count: how many arguments were given.
function M.problem(name, count, ...)
  signatures = signatures or read_reference()
  local arguments = signatures[name]
  if not arguments then return nil end
  if count > #arguments then
    return name .. " takes " .. #arguments .. " arguments at most and got " .. count .. " (a function as the last argument passes on everything it returns; put it in an extra pair of brackets)"
  end
  for index, argument in ipairs(arguments) do
    local why = wrong_value((select(index, ...)), argument)
    if why then return name .. ": argument " .. index .. " " .. why end
  end
  -- ImGui itself refuses this one.
  if name == "InvisibleButton" then
    local _, _, width, height = ...
    if tonumber(width) == 0 or tonumber(height) == 0 then return "InvisibleButton needs a width and height other than 0" end
  end
  return nil
end

-- For the tests: how many functions are known.
function M.known()
  signatures = signatures or read_reference()
  local count = 0
  for _ in pairs(signatures) do count = count + 1 end
  return count, signatures
end

return M
