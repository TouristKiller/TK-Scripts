-- @noindex
-- Studio Pro's shortcuts for REAPER (Settings, Shortcuts). They go into one of the 16 alternative
-- lists REAPER has for the main section ("Main (alt-1)" to "(alt-16)": section 1 to 16 in
-- reaper-kb.ini). "Main action section: Toggle override to alt-N" (24802 + N) puts such a list in
-- front of Main at once, and takes it away again, so your own shortcuts are never touched. A key that
-- is not in the list does what it does in REAPER as it comes (not what you gave it in Main).
--   No function of REAPER adds a shortcut: the lines are written into reaper-kb.ini, and REAPER reads
--   that at its start. It writes the file again when the action list changes, from what it knows: lines
--   it has not read yet are lost then (K.care puts them back).
--   The override is off at every start of REAPER: one line in Scripts/__startup.lua puts it on.
local r = reaper
local K = { EXT = "TK Theme Pro Keys" }
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local TOGGLE0 = 24802

-- key, what it is called in Studio Pro, REAPER's action or a script in this folder. From published
-- lists of the default keys (2026-12). Left out: keys that are the same in REAPER as it comes
-- (Space, Ctrl+S, Ctrl+Z...), and what REAPER has nothing for
K.SET = {
  { "Transport" },
  { "Enter", "Start", 1007 }, { "Num *", "Record", 1013 }, { "Num 0", "Stop", 1016 }, { "Num .", "Return to zero", 40042 },
  { "Num +", "Forward", 41044 }, { "Num -", "Rewind", 41045 }, { "Shift+Num +", "Forward bar", 41042 }, { "Shift+Num -", "Rewind bar", 41043 },
  { "Num /", "Loop on / off", 1068 }, { "Num 1", "Go to loop start", 40632 }, { "Num 2", "Go to loop end", 40633 },
  { "P", "Loop selection", 41039 }, { "Shift+P", "Loop selection", 41039 },
  { "C", "Metronome", 40364 }, { "O", "Pre-roll", 41819 }, { "I", "Auto-punch", 40076 }, { "F", "Autoscroll", 40036 },
  { "Places" },
  { "Ctrl+Space", "Locate mouse cursor", 40513 }, { "L", "Locate selection", 41173 }, { "Ctrl+T", "Go to time", 40069 },
  { "Insert", "Insert marker", 40157 }, { "Shift+Insert", "Insert named marker", 40171 },
  { "Shift+N", "Next marker", 40173 }, { "Shift+B", "Previous marker", 40172 },
  { "Num 3", "Marker 1", 40161 }, { "Num 4", "Marker 2", 40162 }, { "Num 5", "Marker 3", 40163 }, { "Num 6", "Marker 4", 40164 },
  { "Num 7", "Marker 5", 40165 }, { "Num 8", "Marker 6", 40166 }, { "Num 9", "Marker 7", 40167 },
  { "Alt+Shift+N", "Next event", 40417 }, { "Alt+Shift+B", "Previous event", 40416 },
  { "Zoom" },
  { "E", "Zoom in", 1012 }, { "W", "Zoom out", 1011 }, { "Shift+E", "Zoom in vertical", 40111 }, { "Shift+W", "Zoom out vertical", 40112 },
  { "Z", "Toggle zoom", "Toggle_Zoom" }, { "Shift+Z", "Store zoom", "Store_Zoom" }, { "Alt+W", "Undo zoom", 40848 }, { "Alt+E", "Redo zoom", 40762 },
  { "Alt+Z", "Zoom full", 40295 }, { "Shift+L", "Zoom to loop", 40031 }, { "Shift+S", "Zoom to selection", 41622 },
  { "Windows" },
  { "F2", "Editor", 40716 }, { "F3", "Console", 40078 }, { "F4", "Inspector", "Info" }, { "F5", "Browser", "Media" },
  { "F7", "Effects", 40271 }, { "F9", "Files", 50124 }, { "F10", "Pool", 41157 }, { "F11", "Channel editor", 40291 },
  { "F12", "Floating windows", 41074 }, { "Ctrl+F3", "Detach the console", 40083 }, { "Ctrl+K", "Find command", 40605 },
  { "Tools" },
  { "1", "Arrow", "Tool_Arrow" }, { "2", "Range", "Tool_Range" }, { "3", "Split", "Tool_Split" }, { "4", "Eraser", "Tool_Eraser" },
  { "5", "Paint", "Tool_Pencil" }, { "6", "Mute", "Tool_Mute" }, { "7", "Bend", "Tool_Bend" }, { "8", "Listen", "Tool_Listen" },
  { "Editing" },
  { "Ctrl+Y", "Redo", 40030 }, { "D", "Duplicate", 41295 }, { "Ctrl+D", "Deselect all", 40769 }, { "Ctrl+I", "Invert selection", 41115 },
  { "Ctrl+Shift+A", "Select all on track", 40421 }, { "Alt+L", "Select all in loop", 40717 }, { "Ctrl+L", "Move to cursor", 41205 },
  { "Alt+Left", "Nudge back", 40793 }, { "Alt+Right", "Nudge forward", 40794 },
  { "Alt+X", "Split at cursor", 40012 }, { "Ctrl+Alt+X", "Split range", 40061 }, { "Ctrl+Alt+D", "Delete time", 40201 },
  { "Ctrl+Alt+I", "Insert silence", 40200 }, { "Ctrl+Alt+R", "Ripple edit", 1162 }, { "N", "Snap", 1157 },
  { "Events" },
  { "Q", "Quantize", "Quantize_Now" }, { "Alt+Q", "Quantize 50 %", "Quantize_50" }, { "Shift+Q", "Restore timing", "Restore_Timing" },
  { "G", "Merge events", 40362 }, { "Ctrl+B", "Bounce selection", 40362 }, { "Shift+M", "Mute events", 40175 },
  { "X", "Create crossfades", 41059 }, { "Alt+N", "Normalize", 40108 }, { "Ctrl+R", "Reverse", 41051 },
  { "Alt+Num +", "Volume up", 41925 }, { "Alt+Num -", "Volume down", 41924 }, { "Ctrl+P", "Insert instrument part", 40214 },
  { "V", "Scratch Pad", "Scratch" },
  { "Tracks and mixer" },
  { "T", "Add tracks", 41067 }, { "Shift+T", "Remove track", 40005 }, { "M", "Mute", 6 }, { "S", "Solo", 7 }, { "R", "Record arm", 9 },
  { "U", "Monitor", 40495 }, { "A", "Show envelopes", 41152 }, { "Ctrl+G", "Group tracks", 40772 },
  { "]", "Next channel", 40285 }, { "[", "Previous channel", 40286 }, { "Ctrl+Shift+M", "Global mute off", 40339 },
  { "Ctrl+Shift+S", "Global solo off", 40340 }, { "J", "Automation: read", 40401 }, { "K", "Automation: touch", 40402 },
  { "Alt+A", "Show current parameter", 41142 },
  { "Files" },
  { "Ctrl+Shift+O", "Import file", 40018 }, { "Ctrl+E", "Export mixdown", 40015 }, { "Ctrl+Shift+E", "Export stems", 40015 },
  { "Ctrl+.", "Document setup", 40021 }, { "Ctrl+W", "Close", 40860 }, { "Ctrl+Q", "Quit", 40004 },
}

-- "Ctrl+Shift+X" -> the two numbers of a KEY line: 1 a key, 4 Shift, 8 Ctrl, 16 Alt; and its code
local VK = { Enter = 13, Space = 32, Insert = 32813, Left = 32805, Right = 32807, ["["] = 219, ["]"] = 221, [","] = 188, ["."] = 190,
  ["Num *"] = 106, ["Num +"] = 107, ["Num -"] = 109, ["Num ."] = 110, ["Num /"] = 111 }
for i = 0, 9 do VK["Num " .. i] = 96 + i end
local MOD = { { "Ctrl+", 8 }, { "Alt+", 16 }, { "Shift+", 4 } }
function K.code(spec)
  local flags = 1
  for _, m in ipairs(MOD) do
    if spec:sub(1, #m[1]) == m[1] then flags, spec = flags | m[2], spec:sub(#m[1] + 1) end
  end
  local f = spec:match("^F(%d+)$")
  return flags, VK[spec] or f and 111 + math.tointeger(tonumber(f)) or spec:byte()
end

-- the rows with an action: { key, name, its number, as it stands in reaper-kb.ini, what REAPER calls it }
function K.rows()
  local out = {}
  for _, e in ipairs(K.SET) do
    local what = e[3]
    local id, cmd = tostring(what), what
    if type(what) == "string" then
      cmd = r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_" .. what .. ".lua", false)
      id = cmd ~= 0 and "_" .. (r.ReverseNamedCommandLookup(cmd) or "") or ""
    end
    if what and cmd ~= 0 and #id > 0 then out[#out + 1] = { e[1], e[2], cmd, id } end
  end
  return out
end

-- ---------------------------------------------------------------- files

local function path() return r.GetResourcePath() .. "/reaper-kb.ini" end
local function read(p)
  local f = io.open(p, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end
local function write(p, s)
  local f = io.open(p, "wb")
  if not f then return false end
  local ok = f:write(s)
  return f:close() and ok ~= nil
end
local function get(k) return r.GetExtState(K.EXT, k) end
local function set(k, v) r.SetExtState(K.EXT, k, v, true) end
function K.list() return math.tointeger(tonumber(get("list"))) end            -- the list they are in, nil: not installed

-- the lines of a list in reaper-kb.ini
local function count(text, n)
  local c = 0
  for s in ("\n" .. text):gmatch("\nKEY %d+ %d+ %S+ (%d+)") do if tonumber(s) == n then c = c + 1 end end
  return c
end
local function free(text)                          -- the last empty list
  for n = 16, 1, -1 do if count(text, n) == 0 then return n end end
end

-- our lines into the text of the file; what else is in that list stays
local function put(text, n)
  local taken, out = {}, {}
  local rows = K.rows()
  for _, e in ipairs(rows) do
    local f, v = K.code(e[1])
    taken[f .. " " .. v] = true
  end
  for line in text:gmatch("[^\n]*\n?") do
    local f, v, s = line:match("^KEY (%d+) (%d+) %S+ (%d+)")
    if line ~= "" and not (tonumber(s) == n and taken[f .. " " .. v]) then out[#out + 1] = line end
  end
  local nl = text:find("\r\n", 1, true) and "\r\n" or "\n"
  local last = out[#out]
  if last and last:sub(-1) ~= "\n" then out[#out] = last .. nl end
  for _, e in ipairs(rows) do
    local f, v = K.code(e[1])
    out[#out + 1] = ("KEY %d %d %s %d\t\t # TK Theme Pro : %s : %s%s"):format(f, v, e[4], n, e[1], e[2], nl)
  end
  return table.concat(out)
end
local function save(old, new)                      -- true, or false and why not; the file is as it was then
  if write(path(), new) and read(path()) == new then return true end
  write(path(), old)
  return false, "Could not write reaper-kb.ini."
end

-- ---------------------------------------------------------------- on and off

-- does REAPER know them? (after a start with the lines in the file)
function K.loaded()
  local n = K.list()
  local sec = n and r.SectionFromUniqueID(n)
  if not sec then return false end
  for i = 0, r.CountActionShortcuts(sec, 1012) - 1 do
    local _, d = r.GetActionShortcutDesc(sec, 1012, i)
    if d == "E" then return true end
  end
  return false
end
function K.active()
  local n = K.list()
  return n ~= nil and r.GetToggleCommandState(TOGGLE0 + n) == 1
end
function K.wanted() return K.list() ~= nil and get("on") ~= "0" end
-- TK Theme Bit has Bitwig's keys in the same way; only one list can be in front
function K.bit() return r.GetExtState("TK Theme Bit", "keys_installed") == "1" and r.GetExtState("TK Theme Bit", "keys_on") ~= "0" end

function K.install()
  if r.file_exists(path()) == false then r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Tool_Arrow.lua", true) end
  K.rows()                                         -- all scripts are actions, and REAPER writes that down now
  r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Tool_Arrow.lua", true)
  local text = read(path())
  if not text then return false, "Could not read reaper-kb.ini." end
  local n = K.list() or free(text)
  if not n then return false, "All 16 alternative lists of REAPER's main section are in use." end
  if not write(r.GetResourcePath() .. "/reaper-kb before TK Theme Pro.ini", text) then return false, "Could not make a copy of reaper-kb.ini." end
  local ok, why = save(text, put(text, n))
  if not ok then return false, why end
  set("list", tostring(n))
  set("on", "1")
  return true
end

-- REAPER wrote its file again before it read our lines: put them back. False when nothing had to be done
function K.care()
  local n = K.list()
  if not n or K.loaded() then return false end
  local text = read(path())
  if not text or count(text, n) > 0 then return false end
  return save(text, put(text, n))
end

function K.set_on(on)
  local n = K.list()
  if not n then return end
  if K.loaded() and K.active() ~= on then r.Main_OnCommand(TOGGLE0 + n, 0) end
  set("on", on and "1" or "0")
end

-- our keys out of the list; what you put in it yourself stays
function K.remove()
  local n = K.list()
  if not n then return true end
  if K.active() then r.Main_OnCommand(TOGGLE0 + n, 0) end
  if K.loaded() then
    local sec = r.SectionFromUniqueID(n)
    for _, e in ipairs(K.rows()) do
      for i = r.CountActionShortcuts(sec, e[3]) - 1, 0, -1 do
        local _, d = r.GetActionShortcutDesc(sec, e[3], i)
        if d == K.desc(e[1]) then r.DeleteActionShortcut(sec, e[3], i) end
      end
    end
  end
  local text = read(path())
  if text then
    local new = text:gsub("KEY %d+ %d+ %S+ (%d+)[^\r\n]*\r?\n", function(s) if tonumber(s) == n and not K.loaded() then return "" end end)
    if new ~= text then save(text, new) end
  end
  for _, k in ipairs({ "list", "on" }) do r.DeleteExtState(K.EXT, k, true) end
  return true
end

-- as REAPER writes a key
local NAMES = { ["Num *"] = "NUMMULT", ["Num +"] = "NUM PLUS", ["Num -"] = "NUM SUB", ["Num ."] = "NUM DECIMAL", ["Num /"] = "/" }
function K.desc(spec)
  local mods, key = spec:match("^(.-)(Num .)$")
  if not mods then mods, key = spec:match("^(.-)([^+]+)$") end
  return mods .. (NAMES[key] or #key > 1 and key:upper() or key)
end

function K.startup()
  if not K.wanted() then return end
  K.care()
  if K.loaded() and not K.bit() and not K.active() then r.Main_OnCommand(TOGGLE0 + K.list(), 0) end
end

return K
