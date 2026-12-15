-- Media duration lookup (seconds). A plain WAV says it in its first few bytes;
-- for everything else REAPER's PCM source API is asked, so every format REAPER
-- can read is supported without decoding. Results are cached per path and
-- persisted to disk so length-based sorting stays instant.
--
-- On a hard disk that has not seen the file before, either takes ten to a
-- hundred milliseconds and cannot be interrupted. So whoever wants many of them
-- asks for one at a time and rests in between.

local r = reaper
local M = {}

local CACHE_DIR   = r.GetResourcePath() .. "/TK_Kit_Maker"
local CACHE_PATH  = CACHE_DIR .. "/duration_cache.txt"
local CACHE_TAG   = "TKKM-DURCACHE-1"
local MAX_ENTRIES = 200000
local SAVE_EVERY  = 200
local HEADER      = 4096

local cache = {}
local entries = 0
local loaded = false
local unsaved = {}    -- measured since the file was last written to
local on_disk = nil   -- whether there is a file of ours to add to

local function key_of(path)
  return (tostring(path or ""):gsub("\\", "/"))
end

local function load_cache()
  loaded = true
  local f = io.open(CACHE_PATH, "r")
  if not f then return end
  local first = f:read("*l")
  if first ~= CACHE_TAG then
    f:close()
    return
  end
  for line in f:lines() do
    local secs, path = line:match("^([^\t]*)\t(.+)$")
    if path then
      local n = tonumber(secs)
      if cache[path] == nil then entries = entries + 1 end
      cache[path] = (n and n >= 0) and n or false
    end
  end
  f:close()
  on_disk = true
end

local function ensure_loaded()
  if not loaded then load_cache() end
end

-- Added to what is there, so it can be done while the measuring goes on. A file
-- that could not be read is not kept: next time its drive may be there again.
function M.flush()
  if #unsaved == 0 then return end
  local fresh = unsaved
  unsaved = {}
  local f
  if on_disk then
    f = io.open(CACHE_PATH, "a")
    if f and f:seek("end") == 0 then   -- (thrown away meanwhile)
      f:close()
      f = nil
    end
  end
  local whole = f == nil
  if whole then
    r.RecursiveCreateDirectory(CACHE_DIR, 0)
    f = io.open(CACHE_PATH, "w")
    if not f then return end
    f:write(CACHE_TAG, "\n")
  end
  local written = 0
  local function line(path)
    if cache[path] and written < MAX_ENTRIES then
      f:write(string.format("%.6f", cache[path]), "\t", path, "\n")
      written = written + 1
    end
  end
  if whole then
    for path in pairs(cache) do line(path) end
  else
    for _, path in ipairs(fresh) do line(path) end
  end
  f:close()
  on_disk = true
end

local function u16(s, p)
  local a, b = s:byte(p, p + 1)
  return b and a + b * 256
end

local function u32(s, p)
  local a, b, c, d = s:byte(p, p + 3)
  return d and a + b * 256 + c * 65536 + d * 16777216
end

-- The length of a plain WAV from the start of the file, or nil when that does
-- not say it: another format, compressed, or a data chunk further on.
local function wav_seconds(path)
  if not path:lower():match("%.wav$") then return nil end
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read(HEADER) or ""
  local bytes = f:seek("end") or 0
  f:close()
  if s:sub(1, 4) ~= "RIFF" or s:sub(9, 12) ~= "WAVE" then return nil end
  local rate, block
  local at = 13
  while at + 7 <= #s do
    local id, size = s:sub(at, at + 3), u32(s, at + 4)
    local body = at + 8
    if id == "fmt " then
      local format = u16(s, body)
      if format == 0xFFFE then format = u16(s, body + 24) end
      if format ~= 1 and format ~= 3 then return nil end
      rate, block = u32(s, body + 4), u16(s, body + 12)
    elseif id == "data" then
      if not rate or not block or rate == 0 or block == 0 then return nil end
      -- (a file that was cut off, or never finished)
      if size == 0 or body - 1 + size > bytes then return nil end
      return (size // block) / rate
    end
    at = body + size + size % 2
  end
  return nil
end

-- Returns the duration in seconds, or nil when the file can't be read.
function M.seconds(path)
  ensure_loaded()
  local k = key_of(path)
  local hit = cache[k]
  if hit ~= nil then
    return hit ~= false and hit or nil
  end

  local len = wav_seconds(path)
  local src = not len and r.PCM_Source_CreateFromFile(path)
  if src then
    local length, is_qn = r.GetMediaSourceLength(src)
    if not is_qn then len = length end
    r.PCM_Source_Destroy(src)
  end

  cache[k] = len or false
  entries = entries + 1
  unsaved[#unsaved + 1] = k
  if #unsaved >= SAVE_EVERY then M.flush() end
  return len
end

function M.is_cached(path)
  ensure_loaded()
  return cache[key_of(path)] ~= nil
end

-- Stateful pre-scan so a big pool can be measured across UI frames instead of
-- blocking the defer loop on the first pick. step() takes `budget` files, or as
-- many as fit in `ms` milliseconds.
function M.new_prefetch(files)
  ensure_loaded()
  local todo = {}
  local seen = {}
  for _, f in ipairs(files or {}) do
    local k = key_of(f)
    if cache[k] == nil and not seen[k] then
      seen[k] = true
      todo[#todo + 1] = f
    end
  end
  return {
    files = todo,
    index = 0,
    total = #todo,
    step = function(self, budget, ms)
      budget = budget or 64
      local ends = ms and r.time_precise() + ms / 1000
      local n = 0
      while self.index < self.total and n < budget do
        self.index = self.index + 1
        M.seconds(self.files[self.index])
        n = n + 1
        if ends and r.time_precise() >= ends then break end
      end
      if self.index >= self.total then
        M.flush()
        return false
      end
      return true
    end,
  }
end

function M.clear_cache()
  cache = {}
  entries = 0
  loaded = false
  unsaved, on_disk = {}, nil
  os.remove(CACHE_PATH)
end

function M.cache_size()
  ensure_loaded()
  return entries
end

return M
