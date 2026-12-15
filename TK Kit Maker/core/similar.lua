-- Samples that sound like another one.
--
-- Works on what core/tags.lua measured: pitch range, length, attack, how noisy
-- it is and how the energy is spread from sub to air. How far two samples are
-- apart is one number, and what counts most in it is what you hear first.

local Tags = require("core.tags")
local Sort = require("core.sortlist")

local M = {}

local WEIGHT = { tone = 3, decay = 2.2, attack = 1.2, noise = 1.6, pitch = 1, band = 0.55 }

-- The numbers one file is compared by, kept: choosing another reference should
-- not work them all out again.
local points = setmetatable({}, { __mode = "k" })

local function point(m)
  local p = points[m]
  if not p then
    local d = Tags.derive(m)
    local flat = math.min(1, (m.flat or 0) / 0.5)
    p = {
      tone = d.tone01, decay = d.dec01, attack = d.att01, noise = flat ^ 0.5, flat = flat,
      pitch = math.log(math.max(30, m.pitch or 30), 2), bands = m.bands or {},
    }
    points[m] = p
  end
  return p
end

-- 0 for the same measurements, and up from there.
function M.distance(a, b)
  a, b = point(a), point(b)
  local function sq(k, v) return (WEIGHT[k] * v) ^ 2 end
  local sum = sq("tone", a.tone - b.tone) + sq("decay", a.decay - b.decay)
    + sq("attack", a.attack - b.attack) + sq("noise", a.noise - b.noise)
  -- Only where both have a pitch to speak of. An octave is as far as it counts.
  local tuned = (1 - a.flat) * (1 - b.flat)
  sum = sum + sq("pitch", math.min(1, math.abs(a.pitch - b.pitch)) * tuned)
  for i = 1, 7 do sum = sum + sq("band", (a.bands[i] or 0) - (b.bands[i] or 0)) end
  return sum ^ 0.5
end

local function key_of(path) return (path:gsub("\\", "/")) end

-- The files of `files` that were measured, nearest to `path` first, without
-- `path` itself. Nil when `path` could not be measured. `tick` is the one of
-- core/steps.lua, for a long list.
function M.ranked(path, files, tick)
  local ref = Tags.get(path)
  if not ref then return nil end
  local me = key_of(path)
  local far, out = {}, {}
  for _, f in ipairs(files) do
    local m = Tags.get(f)
    if m and not far[f] and key_of(f) ~= me then
      far[f] = M.distance(ref, m)
      out[#out + 1] = f
    end
    if tick then tick() end
  end
  return Sort.ordered(out, function(a, b)
    if far[a] ~= far[b] then return far[a] < far[b] end
    return a < b
  end, tick)
end

-- The same list from another starting point: 0 begins with the most alike, 1
-- with the least, and in between it begins there and works outwards.
function M.from(ranked, at)
  local n = #ranked
  if n < 2 or at <= 0 then return ranked end
  local out = {}
  local lo = math.floor(1 + at * (n - 1) + 0.5)
  local hi = lo + 1
  while #out < n do
    if lo >= 1 then out[#out + 1], lo = ranked[lo], lo - 1 end
    if hi <= n then out[#out + 1], hi = ranked[hi], hi + 1 end
  end
  return out
end

return M
