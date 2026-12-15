-- TK Theme Bit - FILE button: new / open / save / render / settings / REAPER's menu bar
local r = reaper
local dir = ({r.get_action_context()})[2]:match("^(.*)[\\/]")
local M = dofile(dir .. "/TK_Theme_Bit_Menu.lua")

-- REAPER's menu bar as a switch: the action TK_Theme_Bit_Menu_Bar.lua (registered by ReaPack or
-- the setup), its state taken from the menu bar itself, so it is right after Settings changed it
local bar = r.NamedCommandLookup("_RS12f94d1dce38de7d4e3f7a3f6653f88ed62cf29c")
local bar_why = not r.GetOS():find("Win", 1, true) and "Windows only"
  or not (r.TK_SetMainMenuVisible and r.TK_IsMainMenuVisible) and "needs TK Native Helper"
  or bar == 0 and "run TK_Theme_Bit_Setup.lua"
if not bar_why then r.SetToggleCommandState(0, bar, r.TK_IsMainMenuVisible() and 1 or 0) end

-- Recent Projects: REAPER's own list (reaper.ini [Recent], recent01 the newest), files that still exist
local function recent()
  local f = io.open(r.get_ini_file(), "r")
  if not f then return {} end
  local text = f:read("a")
  f:close()
  local block = text:match("\n%[Recent%]\r?\n(.-)\n%[") or text:match("\n%[Recent%]\r?\n(.*)$") or ""
  local found = {}
  for num, path in block:gmatch("recent(%d+)=([^\r\n]+)") do found[#found + 1] = { tonumber(num), path } end
  table.sort(found, function(a, b) return a[1] < b[1] end)
  local out = {}
  for _, e in ipairs(found) do
    local path = e[2]
    if r.file_exists(path) then
      out[#out + 1] = { label = (path:match("([^\\/]+)$") or path):gsub("%.[Rr][Pp][Pp]$", ""), tip = path,
        act = function() r.Main_openProject(path) end }
    end
    if #out == 15 then break end
  end
  return out
end
M.show({
  { 40023, "new", "New Project" },                  -- File: New project
  { 40859, "newtab", "New Project Tab" },          -- New project tab
  { 40025, "open", "Open Project..." },             -- File: Open project
  { sub = recent, "recent", "Recent Projects" },    -- (reaper.ini [Recent])
  0,
  { 40026, "save", "Save" },                        -- File: Save project
  { 40022, "saveas", "Save As..." },                -- File: Save project as
  { 41895, "version", "Save New Version" },         -- File: Save new version of project (automatically increment project name)
  0,
  { 40015, "render", "Render..." },                 -- File: Render project to disk
  { 40849, "midi", "Export MIDI..." },              -- File: Export project MIDI...
  0,
  { 40860, "closetab", "Close Project" },           -- Close current project tab
  0,
  { 40021, "settings", "Project Settings..." },     -- File: Project settings
  { 40016, "prefs", "Preferences..." },             -- Options: Preferences
  0,
  bar_why and { 0, "menubar", "REAPER Menu Bar (" .. bar_why .. ")", false }
    or { bar, "menubar", "REAPER Menu Bar" },       -- TK_Theme_Bit_Menu_Bar.lua: shown = on
})
