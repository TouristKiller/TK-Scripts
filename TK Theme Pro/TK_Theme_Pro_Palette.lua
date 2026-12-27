-- @noindex
-- TK Theme Pro's colours for the other TK scripts. Those with "Follow TK Theme" on read
-- Data/TK Theme/palette.txt (colours by role) and look again when an ExtState counter moves.
-- TK Theme and TK Theme Bit write that file for themselves; this does it for Pro, so that Pro
-- needs neither of them. Used by the settings window and by TK_Theme_Pro_Watch.lua.
local r = reaper
local PAL = { NAME = "TK Theme Pro" }
local STATE = dofile((debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "") .. "TK_Theme_Pro_State.lua")
local SECTION, BIT = "TK Theme Palette", "TK Theme Bit"

local function dir() return r.GetResourcePath() .. "/Data/TK Theme" end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

function PAL.theme() return (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme") or "" end
function PAL.loaded() return PAL.theme():find(PAL.NAME, 1, true) ~= nil end

-- The loaded theme's colours by role. The same sums as publish_palette in TK_Theme_Settings.lua
-- and tk_theme_text in TK_Theme_Bit_Palette.lua: all three then write the same text.
function PAL.text(theme)
  local function rgb(key, fallback)
    local c = r.GetThemeColor(key, 0)
    if not c or c == -1 then return fallback end
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    return (R << 16) | (G << 8) | B
  end
  local function mix(a, b, t)
    local out = 0
    for s = 16, 0, -8 do
      local x, y = (a >> s) & 255, (b >> s) & 255
      out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out
  end
  local panel, ink, dim = rgb("col_main_bg2", 0x202224), rgb("genlist_selfg", 0xFFFFFF), rgb("col_tl_fg2", 0x606367)
  local lum = (((panel >> 16) & 255) * 299 + ((panel >> 8) & 255) * 587 + (panel & 255) * 114) / 1000
  local out = { "theme=" .. theme, "mode=" .. (lum > 128 and "light" or "dark") }
  for _, c in ipairs({
    { "panel", panel }, { "base", rgb("col_tracklistbg", 0x292C2F) }, { "raised", rgb("col_seltrack", 0x5A6067) },
    { "glass", rgb("col_main_editbk", 0x14161A) }, { "ink", ink }, { "text", rgb("genlist_fg", 0xCBCFD3) },
    { "dim", dim }, { "soft", mix(dim, ink, 0.45) }, { "accent", rgb("genlist_hilite", 0x319CFE) },
    { "warn", 0xFFB22E }, { "danger", rgb("col_vuclip", 0xFF5A5A) },
  }) do out[#out + 1] = ("%s=#%06x"):format(c[1], c[2]) end
  return table.concat(out, "\n") .. "\n"
end

-- Pro loaded: its colours go in the file. Another TK Theme loaded while the file still has
-- Pro's: that theme's go in (Bit writes its own). Any other theme, or a file that is right: nothing.
function PAL.sync()
  local theme = PAL.theme()
  if not theme:find("TK Theme", 1, true) or theme:find(BIT, 1, true) then return false end
  local now = read_file(dir() .. "/palette.txt") or ""
  if not PAL.loaded() and not now:find("theme=" .. PAL.NAME, 1, true) then return false end
  local text = PAL.text(theme)
  if now == text then return false end
  r.RecursiveCreateDirectory(dir(), 0)
  local f = io.open(dir() .. "/palette.txt", "wb")
  if not f then return false end
  f:write(text)
  f:close()
  r.SetExtState(SECTION, "rev", tostring(r.time_precise()), false)
  return true
end

-- Cheap to call every frame: twice a second it looks whether another theme was loaded or
-- another script wrote the file. Once per change, so two writers can never keep each other busy.
local next_at, seen = 0, nil
function PAL.watch()
  local now = r.time_precise()
  STATE.watch(now, PAL)
  if now < next_at then return end
  next_at = now + 0.5
  local theme, rev = r.GetLastColorThemeFile() or "", r.GetExtState(SECTION, "rev")
  if theme .. "|" .. rev == seen then return end
  local new_theme = not seen or seen:sub(1, #theme + 1) ~= theme .. "|"
  if new_theme or not (read_file(dir() .. "/palette.txt") or ""):find("theme=" .. PAL.theme(), 1, true) then PAL.sync() end
  seen = theme .. "|" .. r.GetExtState(SECTION, "rev")
end

-- ---------------------------------------------------------------- start with REAPER
-- One marked line in Scripts/__startup.lua for each: "watch" = TK_Theme_Pro_Watch.lua, "bar" = the tool bar.
-- The line runs its script as an action of its own: with dofile all of them would run in the one
-- script __startup.lua is, and two scripts with a window (the tool bar, Start) would share one.
local START = {
  watch = { "-- TK Theme Pro: colours for the other TK scripts", "TK_Theme_Pro_Watch.lua" },
  bar = { "-- TK Theme Pro: tool bar", "TK_Theme_Pro_Toolbar.lua" },
  strips = { "-- TK Theme Pro: strips at the track list", "TK_Theme_Pro_Strips.lua" },
  start = { "-- TK Theme Pro: Start window", "tools/TK_Theme_Pro_Start.lua" },
  keys = { "-- TK Theme Pro: Studio Pro's shortcuts", "tools/TK_Theme_Pro_Keys_Start.lua" },
}
local here = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "")
local function startup_path() return r.GetResourcePath() .. "/Scripts/__startup.lua" end

function PAL.at_start(what)
  return (read_file(startup_path()) or ""):find(START[what or "watch"][1], 1, true) ~= nil
end

-- true, or false and what went wrong. Nothing but the marked line is touched.
function PAL.set_at_start(on, what)
  local MARK, script = table.unpack(START[what or "watch"])
  local path = startup_path()
  local old = read_file(path)
  if not old and r.file_exists(path) then return false, "Could not read __startup.lua" end
  old = old or ""
  local kept = {}
  for line in old:gmatch("[^\n]*\n?") do
    if line ~= "" and not line:find(MARK, 1, true) then kept[#kept + 1] = line end
  end
  local new = table.concat(kept)
  if on then
    local file, res = (here .. script):gsub("\\", "/"), r.GetResourcePath():gsub("\\", "/")
    local where = ("%q"):format(file)
    if file:sub(1, #res + 1) == res .. "/" then where = "reaper.GetResourcePath() .. " .. ("%q"):format(file:sub(#res + 1)) end
    if new ~= "" and new:sub(-1) ~= "\n" then new = new .. "\n" end
    new = new .. "do local f = " .. where .. " if reaper.file_exists(f) then local id = reaper.AddRemoveReaScript(true, 0, f, false) "
      .. "if id ~= 0 then reaper.Main_OnCommand(id, 0) else dofile(f) end end end " .. MARK .. "\n"
  end
  if new == old then return true end
  if load(old) and not load(new) then return false, "__startup.lua ends in a way that takes no extra line" end
  local f = io.open(path, "wb")
  if not f then return false, "Could not write __startup.lua" end
  f:write(new)
  f:close()
  if read_file(path) ~= new then return false, "Could not write __startup.lua" end
  return true
end

-- lines written by an older version (dofile): written again the new way
function PAL.renew_start()
  local text = read_file(startup_path()) or ""
  for what, s in pairs(START) do
    local at = text:find(s[1], 1, true)
    if at then
      local line = text:sub(text:sub(1, at):match(".*()\n") or 1, at)
      if not line:find("Main_OnCommand", 1, true) then PAL.set_at_start(true, what) end
    end
  end
end

return PAL
