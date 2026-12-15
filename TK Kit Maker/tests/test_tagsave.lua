-- How measurements are kept: new ones are added to the file, and what is read
-- back is the last word on every sample.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"
package.path = KIT .. "?.lua;" .. package.path

local TMP = (os.getenv("TEMP") or "."):gsub("\\", "/") .. "/tkkm_tagsave"
os.execute('mkdir "' .. TMP:gsub("/", "\\") .. '" 2>nul')
local FILE = TMP .. "/TK_Kit_Maker/tag_cache.tsv"

reaper = {
  GetResourcePath = function() return TMP end,
  RecursiveCreateDirectory = function(d) os.execute('mkdir "' .. d:gsub("/", "\\") .. '" 2>nul') end,
  time_precise = os.clock,
  GetPlayState = function() return 0 end,
  new_array = function(n) local a = {} for i = 1, n do a[i] = 0 end a.clear = function() end return a end,
}

local length = 1
require("core.analyzer").analyze = function()
  return { dur = length, nch = 1, attack_ms = 3, decay_ms = 200, decay10_ms = 50, crest_db = 9,
    centroid = 100, flat = 0.05, pitch = 60, tail_ratio = 0.5, hf_ratio = 0.2, width = 0,
    bands = { 1, 0.5, 0.2, 0.1, 0.05, 0.02, 0.01 } }
end
local Tags = require("core.tags")
local Steps = require("core.steps")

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
local function name(i) return "Q:/no/such/folder/sample " .. i .. ".wav" end

Tags.clear_cache()
for i = 1, 300 do Tags.ensure(name(i)) end
Tags.flush()
check("a first time writes them all", lines() == 301, lines())

for i = 301, 310 do Tags.ensure(name(i)) end
Tags.flush()
check("after that only the new ones are added", lines() == 311, lines())

length = 2
Tags.ensure(name(5), true)
Tags.flush()
check("measured again: one line more", lines() == 312, lines())
Tags.reload()
check("read back: every sample once", Tags.cache_size() == 310, Tags.cache_size())
check("and the last measurement counts", Tags.get(name(5)).dur == 2, Tags.get(name(5)).dur)
check("the others as they were", Tags.get(name(6)).dur == 1, Tags.get(name(6)).dur)

Tags.ensure(name(311))
Tags.flush()
check("it can be added to after reading", lines() == 313, lines())

for _ = 1, 3 do for i = 1, 311 do Tags.ensure(name(i), true) end Tags.flush() end
check("it does not grow for ever", lines() < 1000, lines())
Tags.reload()
check("and nothing got lost", Tags.cache_size() == 311, Tags.cache_size())

-- Read in pieces, and somebody who cannot wait.
Tags.reload()
local clock = 0
reaper.time_precise = function() clock = clock + 0.001 return clock end
local job = Steps.new(function(tick) Tags.load(tick) end)
check("reading takes more than one go", job:step(2) == true)
check("asked before it is done: all of it", Tags.cache_size() == 311, Tags.cache_size())
job:finish()
check("and not twice", Tags.cache_size() == 311 and job.done, Tags.cache_size())

os.remove(FILE)
Tags.ensure(name(400))
Tags.flush()
check("the file was thrown away: written whole", lines() == 313, lines())
Tags.clear_cache()
check("cleared", Tags.cache_size() == 0, Tags.cache_size())

print("tags kept: " .. n .. " checks, " .. fail .. " failed")
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " FAILED"))

TEST_FAILED = fail
