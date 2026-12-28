-- @noindex
-- Shared by the actions of the TK Actions package. This file is not an action itself.

local r = reaper
local M = {}

function M.track_name(track)
  local _, name = r.GetTrackName(track)
  if name == nil or name == "" then
    name = "Track " .. math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
  end
  return name
end

-- A name as a menu line: | splits lines, and # ! > < in front have a meaning of their own.
function M.menu_text(text)
  text = tostring(text):gsub("|", "/")
  return (text:gsub("^[#!<>%s]+", ""))
end

-- Shows a menu at the mouse. lines: { text = , action = , before = }; text "" is a separator and
-- "<" ends a submenu; before holds the signs in front (# grey, ! ticked, > submenu).
-- Returns the action of the chosen line, or nil.
function M.menu(title, lines)
  local parts, actions, index = {}, {}, 0
  for _, line in ipairs(lines) do
    local before, text = line.before or "", line.text
    if text == "" or text == "<" then
      parts[#parts + 1] = text
    else
      parts[#parts + 1] = before .. M.menu_text(text)
      -- REAPER counts every line except separators and the names of submenus; grey lines do count
      if not before:find(">", 1, true) then
        index = index + 1
        actions[index] = line.action
      end
    end
  end
  local x, y = r.GetMousePosition()
  gfx.init(title, 0, 0, 0, x, y)
  if r.JS_Window_Find then
    local hwnd = r.JS_Window_Find(title, true)
    if hwnd then r.JS_Window_Show(hwnd, "HIDE") end
  end
  gfx.x, gfx.y = 0, 0
  local choice = gfx.showmenu(table.concat(parts, "|"))
  gfx.quit()
  return actions[math.floor(choice or 0)]
end

-- reVUe ---------------------------------------------------------------------------------------

local REVUE = { "VST3: reVUe (Blenheim Sound)", "CLAP: reVUe (Blenheim Sound)", "VST: reVUe (Blenheim Sound)" }

function M.revue_name()
  if not r.EnumInstalledFX then return REVUE[1] end
  local installed, i = {}, 0
  while true do
    local ok, name = r.EnumInstalledFX(i)
    if not ok then break end
    installed[name] = true
    i = i + 1
  end
  for _, name in ipairs(REVUE) do
    if installed[name] then return name end
  end
end

-- Shows the plug-in in the mixer strip: the second number of its WAK line in the track chunk.
local function embed(track, fx)
  local guid = r.TrackFX_GetFXGUID(track, fx)
  if not guid then return false end
  local _, chunk = r.GetTrackStateChunk(track, "", false)
  local id = chunk:find("FXID " .. guid, 1, true)
  local from = id and chunk:find("\nWAK ", id, true)
  local stop = id and chunk:find("\n>", id, true)
  if not from or (stop and from > stop) then return false end
  local to = chunk:find("\n", from + 1, true) or #chunk + 1
  local first = chunk:sub(from + 1, to - 1):match("^WAK (%d+)")
  if not first then return false end
  return r.SetTrackStateChunk(track, chunk:sub(1, from) .. "WAK " .. first .. " 2" .. chunk:sub(to), false)
end

function M.revue_add(track, name)
  local fx = r.TrackFX_AddByName(track, name, false, -1000 - r.TrackFX_GetCount(track))
  if fx < 0 then return false end
  embed(track, fx)
  if r.GetMediaTrackInfo_Value(track, "F_MCP_FXSEND_SCALE") < 0.5 then
    r.SetMediaTrackInfo_Value(track, "F_MCP_FXSEND_SCALE", 0.7)
  end
  return true
end

return M
