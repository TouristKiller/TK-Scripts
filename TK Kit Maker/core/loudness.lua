-- How loud a sample sounds, so that one can take the place of another without
-- the pad jumping out of the beat or dropping away in it.
--
-- Two peaks at 0 dB say nothing about that: a clipped clap is far louder than a
-- rimshot that reaches just as high. So this weighs the sound as broadcasting
-- does (ITU-R BS.1770: less of the low end, a little more of the highs) and
-- takes the loudest seventh of a second, about as long as the ear needs to
-- judge a short sound.

local r = reaper

local M = {}

local COARSE = 200        -- points a second, to find where it is loudest
local LOOK = 30           -- seconds of a file looked at
local BEFORE, LENGTH = 0.06, 0.4
local WINDOW, HOP = 0.15, 0.01
local OFFSET = -0.691     -- what makes it LUFS
local MAX_KEPT = 4000

local kept, count = {}, 0

local function db(v) return 10 * math.log(v, 10) end

-- The two filters of the standard, for any sample rate.
local function weights(sr)
  local k = math.tan(math.pi * 1681.974450955533 / sr)
  local q = 0.7071752369554196
  local vh = 10 ^ (3.999843853973347 / 20)
  local vb = vh ^ 0.4996667741545416
  local a0 = 1 + k / q + k * k
  local s = { (vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0,
    2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0 }
  k = math.tan(math.pi * 38.13547087602444 / sr)
  q = 0.5003270373238773
  a0 = 1 + k / q + k * k
  return s, { 1, -2, 1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0 }
end

-- Adds the weighted energy of one channel to the hops it falls in.
local function add_channel(buf, first, step, n, hop, s, h, energy)
  local b0, b1, b2, a1, a2 = s[1], s[2], s[3], s[4], s[5]
  local c1, c2 = h[4], h[5]
  local x1, x2, y1, y2, z1, z2 = 0, 0, 0, 0, 0, 0
  local slot, sum, left = 1, 0, hop
  local at = first
  for _ = 1, n do
    local x = buf[at] or 0
    at = at + step
    local y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
    local z = y - 2 * y1 + y2 - c1 * z1 - c2 * z2
    x2, x1, y2, y1, z2, z1 = x1, x, y1, y, z1, z
    sum = sum + z * z
    left = left - 1
    if left == 0 then
      energy[slot] = (energy[slot] or 0) + sum
      slot, sum, left = slot + 1, 0, hop
    end
  end
  if left < hop then energy[slot] = (energy[slot] or 0) + sum end
end

local function measure(src, from01, to01)
  local sr = math.floor(r.GetMediaSourceSampleRate(src) or 0)
  if sr <= 0 then sr = 44100 end
  local nch = math.max(1, math.floor(r.GetMediaSourceNumChannels(src) or 1))
  local len, is_qn = r.GetMediaSourceLength(src)
  if is_qn or not len or len <= 0 then return nil end
  local start = len * (from01 or 0)
  len = math.min(LOOK, len * ((to01 or 1) - (from01 or 0)))
  if len <= 0 then return nil end

  -- Where it is loudest, and how high it reaches.
  local n = math.max(1, math.floor(len * COARSE))
  local buf = r.new_array(n * nch * 2)
  buf.clear()
  if not r.PCM_Source_GetPeaks(src, COARSE, start, nch, n, 0, buf) then return nil end
  local peak, peak_at = 0, 1
  for i = 1, n do
    for c = 1, nch do
      local at = (i - 1) * nch + c
      local v = math.max(math.abs(buf[at] or 0), math.abs(buf[n * nch + at] or 0))
      if v > peak then peak, peak_at = v, i end
    end
  end
  if peak <= 1e-5 then return nil end

  -- Once more around that point, sample by sample.
  local from = math.max(0, (peak_at - 1) / COARSE - BEFORE)
  n = math.floor(math.min(LENGTH, len - from) * sr)
  if n < 16 then return nil end
  buf = r.new_array(n * nch * 2)
  buf.clear()
  if not r.PCM_Source_GetPeaks(src, sr, start + from, nch, n, 0, buf) then return nil end
  local s, h = weights(sr)
  local hop = math.floor(sr * HOP)
  local energy = {}
  -- (more than two channels do not come out of a drum sampler)
  local used = math.min(2, nch)
  for c = 1, used do add_channel(buf, c, nch, n, hop, s, h, energy) end

  local wide = math.floor(WINDOW / HOP + 0.5)
  local sum, best = 0, 0
  for i = 1, #energy do
    sum = sum + energy[i] - (energy[i - wide] or 0)
    if sum > best then best = sum end
  end
  best = best / (used * hop * wide)
  if best <= 1e-12 then return nil end
  return { loud = db(best) + OFFSET, peak = 2 * db(peak) }
end

-- { loud =, peak = } in dB, or nil for a file that cannot be read or holds
-- nothing. `from01` and `to01` when only part of it is played.
function M.of(path, from01, to01)
  if not path or path == "" or not r.PCM_Source_GetPeaks or not r.new_array then return nil end
  local key = string.format("%s|%.4f|%.4f", path, from01 or 0, to01 or 1)
  local hit = kept[key]
  if hit == nil then
    hit = false
    local src = r.PCM_Source_CreateFromFile(path)
    if src then
      local ok, res = pcall(measure, src, from01, to01)
      r.PCM_Source_Destroy(src)
      hit = ok and res or false
    end
    if count >= MAX_KEPT then kept, count = {}, 0 end
    kept[key], count = hit, count + 1
  end
  return hit or nil
end

-- The volume that makes a sample sound as loud as `target`. It stays between
-- `lo` and `hi`, and does not push the sample into clipping: a rimshot that is
-- all peak comes out a little softer rather than broken. `ceiling` is how high
-- the pad may reach, when it already went over 0 dB.
function M.volume(m, target, lo, hi, ceiling)
  local v = math.min(target - m.loud, math.max(0, ceiling or 0) - m.peak)
  return math.floor(math.max(lo, math.min(hi, v)) * 10 + 0.5) / 10
end

return M
