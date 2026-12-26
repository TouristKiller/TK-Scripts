-- The font Workbench draws in, and the list of fonts installed on this computer.
--
-- Workbench sets the chosen family once a frame (M.set); everything that makes
-- a font asks M.family() and puts the family in its cache key, so a new choice
-- simply makes new fonts. The names come from the registry (Windows),
-- system_profiler (macOS) or fc-list (Linux), the way TK FX Browser and
-- TK Transport find them, and are kept between sessions until Rescan.

local r = reaper
local M = {}

local DEFAULT = "sans-serif"
local EXT_SECTION, EXT_KEY = "TK_WORKBENCH", "system_fonts"
local current = DEFAULT
local list = nil

function M.default() return DEFAULT end

function M.set(name)
  current = (type(name) == "string" and name ~= "") and name or DEFAULT
end

function M.family() return current end

function M.is_default() return current == DEFAULT end

-- ---------------------------------------------------------------------------
-- Finding the installed families
-- ---------------------------------------------------------------------------
-- Measured in ReaImGui on Windows: a width or weight in the name ("Arial Narrow",
-- "Rockwell Condensed") is not found as a family and silently draws the default
-- font. "Roman" is not in the list, for Times New Roman.
local STYLE = { "bold", "italic", "oblique", "regular", "normal", "book", "thin", "hairline",
  "light", "medium", "semibold", "demibold", "extrabold", "ultrabold", "heavy", "black", "extralight",
  "ultralight", "semilight", "demilight", "extrablack", "ultrablack",
  "condensed", "narrow", "compressed", "cond", "demi", "extra", "ultra", "ext" }
table.sort(STYLE, function(a, b) return #a < #b end) -- longest last, tried first

local function is_style(word)
  word = word:lower():gsub("[%-_]", "")
  repeat
    local hit = false
    for i = #STYLE, 1, -1 do
      if word:sub(1, #STYLE[i]) == STYLE[i] then word, hit = word:sub(#STYLE[i] + 1), true break end
    end
  until not hit or word == ""
  return word == ""
end

-- "Segoe UI Semibold Italic (TrueType)" -> "Segoe UI"; "Cambria & Cambria Math" -> both.
local function family_names(raw, add)
  raw = raw:gsub("%s*%((.-)%)%s*$", "")
  for name in (raw .. " & "):gmatch("(.-)%s+&%s+") do
    local words = {}
    for w in name:gmatch("%S+") do words[#words + 1] = w end
    while #words > 1 and is_style(words[#words]) do words[#words] = nil end
    local last = words[#words] or "" -- "Academico-BoldItalic"
    local stem, tail = last:match("^(.-)%-(%a+)$")
    if stem and stem ~= "" and is_style(tail) then words[#words] = stem end
    add(table.concat(words, " "))
  end
end

local function temp_file()
  local dir = os.getenv("TEMP") or os.getenv("TMP") or r.GetResourcePath()
  return dir .. "\\tk_workbench_fonts.tmp"
end

local function run(cmd)
  if r.GetOS():match("Win") and r.ExecProcess then
    -- ExecProcess shows no console window, unlike io.popen, but stalls on long
    -- output: the list goes through a file instead.
    local tmp = temp_file()
    r.ExecProcess('cmd.exe /C ' .. cmd .. ' > "' .. tmp .. '"', 15000)
    local f = io.open(tmp, "r")
    if not f then return "" end
    local out = f:read("*a") or ""
    f:close()
    os.remove(tmp)
    return out
  end
  local p = io.popen(cmd .. " 2>/dev/null")
  if not p then return "" end
  local out = p:read("*a") or ""
  p:close()
  return out
end

function M.scan()
  local found, seen = {}, {}
  local function add(name)
    name = (name or ""):match("^%s*(.-)%s*$")
    if #name > 1 and not name:match("^%.") and not seen[name:lower()] then
      seen[name:lower()] = true
      found[#found + 1] = name
    end
  end
  local os_name = r.GetOS()
  if os_name:match("Win") then
    for _, hive in ipairs({ "HKLM", "HKCU" }) do -- fonts installed for one user sit under HKCU
      local out = run('reg query "' .. hive .. '\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts"')
      for line in out:gmatch("[^\r\n]+") do
        local raw, file = line:match("^%s+(.-)%s+REG_[%u_]+%s*(.-)%s*$")
        -- .fon is a bitmap font, which ImGui cannot draw
        if raw and not (file or ""):lower():match("%.fon$") then family_names(raw, add) end
      end
    end
  elseif os_name:match("OSX") or os_name:match("mac") then
    for line in run('system_profiler SPFontsDataType | grep "Family:"'):gmatch("[^\n]+") do
      add(line:match("Family:%s*(.-)%s*$"))
    end
  end
  if #found == 0 then
    for line in run("fc-list : family"):gmatch("[^\n]+") do
      for part in line:gmatch("[^,]+") do add(part) end
    end
  end
  table.sort(found, function(a, b) return a:lower() < b:lower() end)
  list = found
  r.SetExtState(EXT_SECTION, EXT_KEY, table.concat(found, "|"), true)
  return found
end

-- The families found before, or nil when there has been no scan yet.
function M.list()
  if not list then
    local saved = r.GetExtState(EXT_SECTION, EXT_KEY)
    if saved ~= "" then
      list = {}
      for name in saved:gmatch("[^|]+") do list[#list + 1] = name end
    end
  end
  return list
end

-- CreateFont for the current family, falling back on the default when the
-- family cannot be made (a profile from another computer, say).
function M.create(size, flags)
  if not r.ImGui_CreateFont then return nil end
  local ok, font
  if flags then ok, font = pcall(r.ImGui_CreateFont, current, size, flags)
  else ok, font = pcall(r.ImGui_CreateFont, current, size) end
  if (not ok or not font) and current ~= DEFAULT then
    ok, font = pcall(r.ImGui_CreateFont, DEFAULT, size)
  end
  if ok then return font end
  return nil
end

return M
