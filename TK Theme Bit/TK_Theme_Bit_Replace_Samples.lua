-- TK Theme Bit - Replace samples: the file selected in a media browser (below) goes into every sampler
-- (Bit Sampler on BIT or RS5K) on the selected tracks, also inside a Drum Machine or a Layer. Everything
-- else of each sampler stays: envelope, pitch, pan, modulation. One undo step. Give it a shortcut in
-- the action list. It works with the Devices panel open or closed.
--
-- The file can also come from TK Media Browser or the Media Browser of TK Workbench: while one of them is
-- open and has a file selected, that file is used (both open: the one clicked last), unless the Media
-- Explorer has the keyboard focus.
--
-- In the Media Explorer the selected file is read with the js_ReaScriptAPI extension; without it (or in a database list,
-- which shows no folder) it is the file the Media Explorer played last.

local r = reaper
local here = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "")
local TITLE = "TK Theme Bit: replace samples"
local EXT = { "wav", "wave", "aif", "aiff", "flac", "mp3", "ogg", "opus", "wv", "m4a", "w64", "bwf", "caf", "rx2" }

local function base(p) return p:match("([^/\\]+)$") or p end
-- name (with or without its extension) in folder dir: the whole path, when there is such a file
local function there(dir, name)
  local sep = package.config:sub(1, 1)
  for _, p in ipairs({ dir ~= "" and dir:gsub("[/\\]+$", "") .. sep .. name or name, name }) do
    if p:find("[/\\]") then
      if p:match("%.%w+$") and r.file_exists(p) then return p end
      for _, e in ipairs(EXT) do
        if r.file_exists(p .. "." .. e) then return p .. "." .. e end
      end
    end
  end
end
local function explorer_focus()
  if not r.JS_Window_GetFocus or not r.JS_Window_IsChild then return false end
  local mx = r.JS_Window_Find(r.JS_Localize and r.JS_Localize("Media Explorer", "common") or "Media Explorer", true)
  local f = mx and r.JS_Window_GetFocus()
  return f ~= nil and f ~= false and (f == mx or r.JS_Window_IsChild(mx, f))
end
-- TK select protocol: what each TK browser last had selected, while it is open
local function tk_file()
  local now, at, file = r.time_precise(), -1, nil
  for _, k in ipairs({ "media_browser", "workbench" }) do
    local beat = tonumber(r.GetExtState("TK_SELECT", k .. "_beat"))
    local t, p = r.GetExtState("TK_SELECT", k):match("^([%d%.]+)|(.+)$")
    t = tonumber(t)
    if beat and t and now - beat >= 0 and now - beat < 2 and t > at and r.file_exists(p) then at, file = t, p end
  end
  if file and package.config:sub(1, 1) == "\\" then file = file:gsub("/", "\\") end
  return file
end
local function explorer_file()
  local last
  if r.MediaExplorerGetLastPlayedFileInfo then
    local ok, f = r.MediaExplorerGetLastPlayedFileInfo()
    if ok and f and f ~= "" and r.file_exists(f) then last = f end
  end
  if not r.JS_Window_Find or not r.JS_ListView_ListAllSelItems then return last end
  local mx = r.JS_Window_Find(r.JS_Localize and r.JS_Localize("Media Explorer", "common") or "Media Explorer", true)
    or r.JS_Window_Find("Media Explorer", true)
  local lv = mx and r.JS_Window_FindChildByID(mx, 1001)
  if not lv then return last end
  local _, sel = r.JS_ListView_ListAllSelItems(lv)
  local box = r.JS_Window_FindChildByID(mx, 1002)
  local dir = box and r.JS_Window_GetTitle(box) or ""
  local any
  for k in (sel or ""):gmatch("%d+") do
    local name = r.JS_ListView_GetItemText(lv, tonumber(k), 0) or ""
    if name ~= "" then
      any = true
      local f = there(dir, name)
      if f then return f end
      -- (a database or a search shows no folder: the file played last, when it is this one)
      local b = last and base(last):lower()
      local n = base(name):lower()
      if b and (b == n or b:gsub("%.%w+$", "") == n) then return last end
    end
  end
  if any then return nil end
  return last
end

local n = r.CountSelectedTracks2(0, true)
if n == 0 then r.ShowMessageBox("Select the track with the samplers first.", TITLE, 0) return end
local file = not explorer_focus() and tk_file() or nil
if file then
  local e, audio = (file:match("%.(%w+)$") or ""):lower(), false
  for _, x in ipairs(EXT) do audio = audio or x == e end
  if not audio then r.ShowMessageBox(base(file) .. " is not an audio file.", TITLE, 0) return end
else file = explorer_file() end
if not file then
  r.ShowMessageBox("Select an audio file in the Media Explorer, TK Media Browser or TK Workbench's Media Browser first. (In a database or search list of the Media Explorer: play it once.)", TITLE, 0)
  return
end
TKBIT_LIB = true
local ok, L = pcall(dofile, here .. "TK_Theme_Bit_Devices_Panel.lua")
TKBIT_LIB = nil
if not ok or type(L) ~= "table" or not L.M or not L.M.smp_all then
  r.ShowMessageBox("The Devices panel's script could not be used:\n" .. tostring(L), TITLE, 0)
  return
end

local count, skip = 0, 0
r.Undo_BeginBlock2(0)
r.PreventUIRefresh(1)
local good, err = pcall(function()
  for i = 0, n - 1 do
    local c, s = L.M.smp_all(r.GetSelectedTrack2(0, i, true), file)
    count, skip = count + c, skip + s
  end
end)
r.PreventUIRefresh(-1)
r.Undo_EndBlock2(0, ("Replace samples: %s in %d sampler%s"):format(base(file), count, count == 1 and "" or "s"), count > 0 and -1 or 0)
if not good then r.ShowMessageBox(tostring(err), TITLE, 0)
elseif skip > 0 then r.ShowMessageBox("This file's path is too long for the Bit engine: " .. skip .. " sampler(s) keep their sample.", TITLE, 0)
elseif count == 0 then r.ShowMessageBox("There is no Bit Sampler or RS5K on the selected track.", TITLE, 0) end
