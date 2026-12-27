-- core/fx_shots.lua
-- Finds the picture TK FX Browser has for a plug-in: your own picture in
-- FX/CustomImages first, then the screenshot in Shared/Screenshots or
-- FX/Screenshots.
--
-- File names are not matched exactly. Both the file name and the plug-in name
-- are reduced to a key: lowercase, the kind prefix gone ("VST3: ", "VST3_ ",
-- "AUi: " ...), x86/x64 marks gone, letters and digits only. So "AU: Pro-Q 3
-- (FabFilter)" on a Mac finds "VST3_ Pro-Q 3 _FabFilter_.png" taken on Windows.
-- Each name also gets shortened variants: without the maker at the end
-- ("(Maker)", "[...]", "_Maker_"), without "(mono)"/"(stereo)", and for AU's
-- "Maker: Name" form, the name alone and "Name (Maker)".
--
-- The index is built in passes, most exact first: a shortened key only fills a
-- gap no full name has taken, so "JS: Chorus" never gets the screenshot of
-- "JS: Chorus (Improved Shaping)".
--
-- A miss reads the folders again, at most every 10 seconds, so a screenshot
-- taken while Workbench runs shows up. Callers keep their own caches.

local r = reaper
local M = {}

local KINDS = { "vst3i", "vst3", "vsti", "vst", "clapi", "clap", "jsfx", "js", "aui", "au", "lv2i", "lv2", "dxi", "dx" }
local RESCAN_SECONDS = 10

local index = nil      -- { n, own = {key = path}, shot = {key = path} }
local index_time = nil

local function fx_root()
  return r.GetResourcePath() .. "/Scripts/TK Scripts/FX/"
end

-- (the name without its kind prefix, keeping case; nil: there was none)
local function strip_kind(name)
  local lower = name:lower()
  for _, kind in ipairs(KINDS) do
    local rest = lower:match("^%s*" .. kind .. "[%s_:%-]+()")
    if rest then return name:sub(rest) end
  end
  return name
end

-- The folders with screenshots, the one that goes first in front.
function M.folders()
  return { r.GetResourcePath() .. "/Scripts/TK Scripts/Shared/Screenshots/", fx_root() .. "Screenshots/" }
end

-- A picture that TK Screenshot Maker has moved to the shared folder: the new path. nil: gone.
local function moved_to(path, sub)
  if r.file_exists(path) then return path end
  local new = r.GetResourcePath() .. "/Scripts/TK Scripts/Shared/" .. sub .. "/" .. (path:match("[^/\\]+$") or "")
  if r.file_exists(new) then return new end
end
function M.still(path) return moved_to(path, "Screenshots") end

-- The same for the thumbnail of a script; one that is nowhere stays as it is.
function M.thumb(path)
  if type(path) ~= "string" or not path:find("ScriptThumbnails", 1, true) then return path end
  return moved_to(path, "ScriptThumbnails") or path
end

-- Changes when TK Screenshot Maker (or TK FX Browser) has made new screenshots, 2 seconds after
-- the last one. A module that keeps its own index or misses drops them when this is new.
local made = { seen = "", settled = "", at = 0, look = 0 }
function M.stamp()
  local now = r.time_precise()
  if now - made.look < 0.5 then return made.settled end
  made.look = now
  local rev = r.GetExtState("TK Screenshots", "rev")
  if rev ~= made.seen then made.seen, made.at = rev, now end
  if made.settled ~= made.seen and now - made.at > 2 then
    made.settled = made.seen
    M.refresh()
  end
  return made.settled
end

-- Opens TK Screenshot Maker, or brings it to the front when it is open already.
function M.open_maker()
  if math.abs(r.time_precise() - (tonumber(r.GetExtState("TK Screenshots", "window")) or -10)) < 1.5 then
    r.SetExtState("TK Screenshots", "show", "1", false)
    return
  end
  local sep = package.config:sub(1, 1)
  local root = r.GetResourcePath() .. sep .. "Scripts" .. sep .. "TK Scripts" .. sep
  for _, name in ipairs({ "Screenshot Maker" .. sep .. "TK_Screenshot_Maker.lua", "FX" .. sep .. "TK_FX_BROWSER_SnapshotFX.lua" }) do
    local f = io.open(root .. name, "rb")
    local text = f and f:read("a") or ""
    if f then f:close() end
    if text:find("TK_Screenshot_Load", 1, true) then      -- (an older Snapshot FX takes a picture right away)
      local id = r.AddRemoveReaScript(true, 0, root .. name, true)
      if id and id > 0 then r.defer(function() r.Main_OnCommand(id, 0) end) return end
    end
  end
  r.defer(function()
    local text = "TK Screenshot Maker makes the plugin screenshots that this script shows. It is not installed.\n\n"
    if not r.ReaPack_BrowsePackages then
      r.ShowMessageBox(text .. "It is in the TK Scripts repository of ReaPack.", "TK Screenshot Maker", 0)
    elseif r.ShowMessageBox(text .. "Show it in ReaPack?", "TK Screenshot Maker", 1) == 1 then
      r.ReaPack_BrowsePackages("TK Screenshot Maker")
    end
  end)
end

function M.norm(name)
  local n = strip_kind(tostring(name or "")):lower()
  n = n:gsub("%s*[%(%[]x[68][46][^%)%]]*[%)%]]", "")
  n = n:gsub("[_%s%-]*x[68][46][_%s%-]*bridged[_%s%-:]*", " ")
  n = n:gsub("[_%s%-]+x[68][46][_%s%-]*$", "")
  return (n:gsub("[^%w]+", ""))
end

-- without a last "(...)", "[...]" or "_..._"
local function strip_trail(n)
  return (n:gsub("%s*%([^()]+%)%s*$", ""):gsub("%s*%[[^%[%]]+%]%s*$", ""):gsub("[_%s]+_[^_]+_%s*$", ""))
end

local function strip_chan(n)
  return (n:gsub("%s*%([Mm]ono%)", ""):gsub("%s*%([Ss]tereo%)", ""):gsub("[_%s]+_[Mm]ono_", " "):gsub("[_%s]+_[Ss]tereo_", " "))
end

-- The keys for one name: { full keys }, { shortened keys }.
function M.variants(name)
  name = tostring(name or "")
  local full, short, seen = {}, {}, {}
  local function add(list, value)
    local key = M.norm(value)
    if key ~= "" and not seen[key] then seen[key] = true; list[#list + 1] = key end
  end
  add(full, name)
  local bare = strip_kind(name)
  -- AU names read "Maker: Name": as "Name (Maker)" this is the full name too
  local maker, plugin
  if name:lower():match("^%s*aui?[%s_:]") then maker, plugin = bare:match("^([^:]+):%s*(.+)$") end
  if maker and plugin then add(full, plugin .. " (" .. maker .. ")") end
  local chan = strip_chan(name)
  add(full, chan)
  for _, value in ipairs({ strip_trail(name), strip_trail(chan), strip_trail(strip_trail(name)) }) do add(short, value) end
  if maker and plugin then
    add(short, plugin)
    add(short, strip_trail(plugin))
    add(short, strip_trail(strip_chan(plugin)))
  end
  return full, short
end

local function read_folder(dir, into)
  local files = {}
  r.EnumerateFiles(dir, -1)                 -- (REAPER's file list read fresh)
  local i = 0
  while true do
    local file = r.EnumerateFiles(dir, i)
    if not file then break end
    local base = file:match("^(.+)%.[Pp][Nn][Gg]$") or file:match("^(.+)%.[Jj][Pp][Ee]?[Gg]$")
    if base then files[#files + 1] = { base = base, path = dir .. file } end
    i = i + 1
  end
  table.sort(files, function(a, b) return a.base:lower() < b.base:lower() end)
  local lists = {}
  for k, f in ipairs(files) do
    local full, short = M.variants(f.base)
    lists[k] = { full = full, short = short }
  end
  for pass = 1, 2 do
    for k, f in ipairs(files) do
      for _, key in ipairs(pass == 1 and lists[k].full or lists[k].short) do
        if not into[key] then into[key] = f.path end
      end
    end
  end
  return #files
end

local function get_index(force)
  local now = r.time_precise()
  if index and not force then return index end
  if index and index_time and now - index_time < RESCAN_SECONDS then return index end
  local fresh = { n = 0, own = {}, shot = {} }
  local root = fx_root()
  read_folder(root .. "CustomImages/", fresh.own)
  for _, dir in ipairs(M.folders()) do fresh.n = fresh.n + read_folder(dir, fresh.shot) end
  index, index_time = fresh, now
  return index
end

-- The picture for a plug-in known by any of these names (a name or a list,
-- the full REAPER name first). nil: none.
function M.find(names)
  if type(names) ~= "table" then names = { names } end
  local fulls, shorts = {}, {}
  for _, name in ipairs(names) do
    if name and name ~= "" then
      local full, short = M.variants(name)
      fulls[#fulls + 1] = full
      shorts[#shorts + 1] = short
    end
  end
  local queries = fulls                     -- (every full name before any shortened one)
  for _, keys in ipairs(shorts) do queries[#queries + 1] = keys end
  if #queries == 0 then return nil end
  for pass = 1, 2 do
    local idx = get_index(pass == 2)          -- (a miss: the folders read again, at most every 10 s)
    for _, table_ in ipairs({ idx.own, idx.shot }) do
      for _, keys in ipairs(queries) do
        for _, key in ipairs(keys) do
          if table_[key] then return table_[key] end
        end
      end
    end
  end
  return nil
end

-- Forget the index (a "Refresh screenshots" button).
function M.refresh()
  index, index_time = nil, nil
end

-- How many screenshots TK FX Browser has.
function M.count()
  return get_index().n
end

return M
