-- Sample lengths: read from the start of a plain WAV, asked of REAPER for the
-- rest, and kept while the measuring goes on.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local TMP = (os.getenv("TEMP") or "."):gsub("\\", "/") .. "/tkkm_lengths"
os.execute('mkdir "' .. TMP:gsub("/", "\\") .. '" 2>nul')
local FILE = TMP .. "/TK_Kit_Maker/duration_cache.txt"
os.remove(FILE)

local asked, clock = 0, 0
reaper = {
  GetResourcePath = function() return TMP end,
  RecursiveCreateDirectory = function(d) os.execute('mkdir "' .. d:gsub("/", "\\") .. '" 2>nul') end,
  time_precise = function() return clock end,
  PCM_Source_CreateFromFile = function(p) asked = asked + 1 clock = clock + 0.02 return not p:find("gone") and {} or nil end,
  PCM_Source_Destroy = function() end,
  GetMediaSourceLength = function() return 7.5, false end,
}
package.loaded["core.duration"] = nil
local Duration = require("core.duration")

local n, fail = 0, 0
local function check(label, ok, got)
  n = n + 1
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end
local function lines()
  local k = 0
  for _ in io.lines(FILE) do k = k + 1 end
  return k
end

local pack = string.pack
local function chunk(id, body) return id .. pack("<I4", #body) .. body .. (#body % 2 == 1 and "\0" or "") end
local function fmt(format, channels, rate, bits, sub)
  local block = channels * bits // 8
  local s = pack("<I2I2I4I4I2I2", format, channels, rate, rate * block, block, bits)
  return chunk("fmt ", sub and s .. pack("<I2I2I4I2", 22, bits, 3, sub) .. ("\0"):rep(14) or s)
end
local count = 0
local function wav(...)
  count = count + 1
  local path = TMP .. "/w" .. count .. ".WAV"
  local body = "WAVE" .. table.concat({ ... })
  local f = assert(io.open(path, "wb"))
  f:write("RIFF", pack("<I4", #body), body)
  f:close()
  return path
end
local function header_says(label, path, want)
  asked = 0
  local got = Duration.seconds(path)
  check(label, got and math.abs(got - want) < 1e-9 and asked == 0, tostring(got) .. ", asked " .. asked)
end
local function reaper_says(label, path)
  asked = 0
  local got = Duration.seconds(path)
  check(label, got == 7.5 and asked == 1, tostring(got) .. ", asked " .. asked)
end

local sound = ("\1"):rep(44100 * 2)
header_says("16 bit mono", wav(fmt(1, 1, 44100, 16), chunk("data", sound)), 1)
header_says("24 bit stereo", wav(fmt(1, 2, 48000, 24), chunk("data", ("\1"):rep(48000 * 3))), 0.5)
header_says("float", wav(fmt(3, 1, 44100, 32), chunk("data", sound)), 0.5)
header_says("extensible", wav(fmt(0xFFFE, 1, 44100, 16, 1), chunk("data", sound)), 1)
header_says("something in front, of an odd size", wav(chunk("bext", ("x"):rep(603)), fmt(1, 1, 44100, 16), chunk("LIST", "abc"), chunk("data", sound)), 1)
header_says("something behind it", wav(fmt(1, 1, 44100, 16), chunk("data", sound), chunk("cue ", ("\0"):rep(28))), 1)
reaper_says("too much in front", wav(chunk("JUNK", ("x"):rep(9000)), fmt(1, 1, 44100, 16), chunk("data", sound)))
reaper_says("compressed", wav(fmt(0x55, 1, 44100, 16), chunk("data", sound)))
reaper_says("cut off", wav(fmt(1, 1, 44100, 16), "data" .. pack("<I4", 999999) .. sound))
reaper_says("never finished", wav(fmt(1, 1, 44100, 16), "data" .. pack("<I4", 0) .. sound))
reaper_says("not a WAV at all", TMP .. "/no such.mp3")

-- Kept.
Duration.flush()
check("written", lines() == count + 2, lines())
check("a file that is gone has no length", Duration.seconds(TMP .. "/gone.mp3") == nil)
asked = 0
check("and is not asked for twice", Duration.seconds(TMP .. "/gone.mp3") == nil and asked == 0, asked)
Duration.flush()
check("nor kept", lines() == count + 2, lines())
local before = lines()
for i = 1, 450 do Duration.seconds(TMP .. "/x/" .. i .. ".mp3") end
check("saved on the way", lines() >= before + 400 - 1, lines())
Duration.flush()
check("and the rest at the end", lines() == before + 450, lines())
Duration.flush()
check("nothing new, nothing written", lines() == before + 450, lines())

package.loaded["core.duration"] = nil
local Again = require("core.duration")
check("read back", Again.cache_size() == before - 1 + 450, Again.cache_size())
asked = 0
check("without asking", Again.seconds(TMP .. "/x/7.mp3") == 7.5 and asked == 0, asked)
os.remove(FILE)
Again.seconds(TMP .. "/x/new.mp3")
Again.flush()
check("the file was thrown away: written whole", lines() == before + 451, lines())

-- A lot of them, for a kit: as many as fit in the time.
local some = {}
for i = 1, 20 do some[i] = TMP .. "/y/" .. i .. ".mp3" end
local job = Again.new_prefetch(some)
check("stops when its time is up", job:step(96, 40) == true and job.index == 2, job.index)
while job:step(96, 40) do end
check("and gets there", job.index == 20 and Again.is_cached(some[20]), job.index)

for i = 1, count do os.remove(TMP .. "/w" .. i .. ".WAV") end
Again.clear_cache()
check("cleared", Again.cache_size() == 0, Again.cache_size())

print("lengths: " .. n .. " checks, " .. fail .. " failed")
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " FAILED"))

TEST_FAILED = fail
