-- @noindex
-- Settings of TK_FX_Follow_Track, shared with TK_FX_Follow_Track_Settings. Not an action itself.

local r = reaper
local EXT = "TK_FX_FOLLOW_TRACK"
local M = {}

local function yes(key, default)
  local value = r.GetExtState(EXT, key)
  if value == "" then return default end
  return value == "1"
end

-- names is nil as long as nothing was set
function M.read()
  local set = { insert = yes("insert", false), corner = yes("corner", true), focus = yes("focus", false) }
  for name in r.GetExtState(EXT, "names"):gmatch("[^;]+") do
    name = name:match("^%s*(.-)%s*$")
    if name ~= "" then
      set.names = set.names or {}
      set.names[#set.names + 1] = name
    end
  end
  return set
end

-- true when saved
function M.ask()
  local set = M.read()
  local function yn(value) return value and "y" or "n" end
  local values = table.concat({ table.concat(set.names or { "channel strip" }, "; "), yn(set.insert), yn(set.corner), yn(set.focus) }, "\n")
  local ok, out = r.GetUserInputs("TK Actions: follow track with FX", 4,
    "FX names or parts of names (split with ;),Add the first one if missing (y/n),Place window bottom right (y/n),Show if the FX has focus (y/n),extrawidth=220,separator=\n", values)
  if not ok then return false end
  local fields = {}
  for field in (out .. "\n"):gmatch("([^\n]*)\n") do fields[#fields + 1] = field end
  if (fields[1] or ""):gsub("[;%s]", "") == "" then
    r.MB("Enter the name of at least one FX, or a part of it.", "TK Actions: follow track with FX", 0)
    return false
  end
  r.SetExtState(EXT, "names", fields[1], true)
  for i, key in ipairs({ "insert", "corner", "focus" }) do
    r.SetExtState(EXT, key, (fields[i + 1] or ""):lower():match("^%s*[y1]") and "1" or "0", true)
  end
  return true
end

return M
