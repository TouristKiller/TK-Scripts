-- Settings that can grow long: the Library's folders, saved patterns, Euclid
-- presets. They live in files in the TK_Kit_Maker folder next to REAPER's data.
--
-- They used to be kept with SetExtState, and REAPER keeps a value there badly
-- once it is longer than 65536 characters: written again, the new value comes
-- out with the end of the old one after it. A hundred folders or a few pattern
-- presets get there, and then nothing could be read back and the Library started
-- empty. Measured in REAPER 7: 66000 characters, then 1000, read back as 66536.
--
-- What such a value starts with is the newest version, whole, so reading only
-- the first complete value gets the settings back. That is done once; after it
-- the file is used and the old value is taken out of REAPER's settings.
local json = require("core.json")

local r = reaper
local M = {}

-- What REAPER still keeps safely. A setting longer than this is not written to
-- REAPER's settings, even when no file can be written.
M.SAFE = 60000

local function folder()
  return (r.GetResourcePath() or ""):gsub("\\", "/") .. "/TK_Kit_Maker"
end

function M.path(name)
  return folder() .. "/" .. name .. ".json"
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local data = f:read("a")
  f:close()
  return data
end

-- The value as a table: the whole text, or else its first complete value.
function M.decode(text)
  if type(text) ~= "string" or text == "" then return nil end
  local ok, data = pcall(json.decode, text)
  if ok and type(data) == "table" then return data end
  local ok2, first = pcall(json.decode_first, text)
  if ok2 and type(first) == "table" then return first end
  return nil
end

-- Written next to the file and then put in its place, so a crash halfway
-- leaves the old file and not half a new one.
local function write_file(path, text)
  if r.RecursiveCreateDirectory then r.RecursiveCreateDirectory(folder(), 0) end
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "wb")
  if not f then return false end
  local ok = f:write(text)
  f:close()
  if not ok then os.remove(tmp) return false end
  if os.rename(tmp, path) then return true end
  -- Windows does not rename onto a file that is there.
  os.remove(path)
  if os.rename(tmp, path) then return true end
  f = io.open(path, "wb")
  if not f then return false end
  ok = f:write(text)
  f:close()
  os.remove(tmp)
  return ok and true or false
end

-- `old` is { section, key }: where an earlier Kit Maker kept it.
function M.read(name, old)
  local data = M.decode(read_file(M.path(name)))
  if data then return data end
  if not old or not r.GetExtState then return nil end
  data = M.decode(r.GetExtState(old[1], old[2]))
  if data then M.write(name, data, old) end
  return data
end

function M.write(name, data, old)
  local ok, text = pcall(json.encode, data)
  if not ok or not text then return false end
  if write_file(M.path(name), text) then
    if old and r.DeleteExtState and r.HasExtState and r.HasExtState(old[1], old[2]) then
      r.DeleteExtState(old[1], old[2], true)
    end
    return true
  end
  -- No file: REAPER's settings, as long as the value is short enough for them.
  if old and r.SetExtState and #text <= M.SAFE then
    r.SetExtState(old[1], old[2], text, true)
    return true
  end
  return false
end

return M
