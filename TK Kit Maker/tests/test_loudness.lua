-- core/loudness.lua and core/similar.lua: the measure against known tones, the
-- volume that follows from it, and the order of "sounds like".
local dir = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
package.path = dir .. "/../?.lua;" .. package.path

local SR = 48000
local files = {}
local function tone(name, hz, level, nch, seconds)
  files[name] = { hz = hz, level = level, nch = nch or 1, len = seconds or 1 }
end
reaper = {
  GetResourcePath = function() return dir .. "/nowhere" end,
  time_precise = os.clock,
  RecursiveCreateDirectory = function() end,
  PCM_Source_CreateFromFile = function(p) return files[p] end,
  PCM_Source_Destroy = function() end,
  GetMediaSourceSampleRate = function() return SR end,
  GetMediaSourceNumChannels = function(s) return s.nch end,
  GetMediaSourceLength = function(s) return s.len, false end,
  new_array = function(n)
    local t = {}
    function t.clear() for i = 1, n do t[i] = 0 end end
    return t
  end,
  PCM_Source_GetPeaks = function(s, rate, start, nch, n, _, buf)
    for i = 1, n do
      local t = start + (i - 1) / rate
      local v = rate == SR and s.level * math.sin(2 * math.pi * s.hz * t) or s.level
      for c = 1, nch do
        buf[(i - 1) * nch + c] = v
        buf[n * nch + (i - 1) * nch + c] = -math.abs(v)
      end
    end
    return n
  end,
}

local Loudness = require("core.loudness")
local n, bad = 0, 0
local function ok(what, yes, got)
  n = n + 1
  if not yes then bad = bad + 1 print("FAIL " .. what .. (got ~= nil and "  got " .. tostring(got) or "")) end
end
local function near(a, b, by) return a and math.abs(a - b) <= (by or 0.1) end

-- The standard: a full-scale sine at 997 Hz is -3.01.
tone("a", 997, 1)
tone("half", 997, 0.5)
tone("stereo", 997, 1, 2)
tone("low", 40, 1)
tone("high", 6000, 1)
tone("silent", 997, 0)
local a = Loudness.of("a")
ok("997 Hz at 0 dB", a and near(a.loud, -3.01), a and a.loud)
ok("its peak", a and near(a.peak, 0), a and a.peak)
ok("half is 6 dB less", near(Loudness.of("half").loud, a.loud - 6.02))
ok("the same in stereo", near(Loudness.of("stereo").loud, a.loud))
ok("a low tone counts for less", Loudness.of("low").loud < a.loud - 3)
ok("a high one for more", Loudness.of("high").loud > a.loud + 2)
ok("silence has none", Loudness.of("silent") == nil)
ok("a file that is not there", Loudness.of("nowhere") == nil)

ok("louder by as much", Loudness.volume({ loud = -20, peak = -12 }, -14, -60, 6) == 6)
ok("softer", Loudness.volume({ loud = -8, peak = 0 }, -14, -60, 6) == -6)
ok("not into clipping", Loudness.volume({ loud = -20, peak = -2 }, -14, -60, 6) == 2)
ok("unless it went there already", Loudness.volume({ loud = -20, peak = -2 }, -14, -60, 6, 3) == 5)
ok("not past the knob", Loudness.volume({ loud = -40, peak = -30 }, -14, -60, 6) == 6)

-- Sounds like
local function metrics(hz, decay, flat)
  return { dur = 1, nch = 1, attack_ms = 2, decay_ms = decay, decay10_ms = decay / 4, crest_db = 10,
    centroid = hz, flat = flat, pitch = hz, tail_ratio = 0, hf_ratio = 0, width = 0, bands = { 1, 0, 0, 0, 0, 0, 0 } }
end
local measured = {
  ["C:/s/kick.wav"] = metrics(60, 300, 0.02), ["C:/s/kick2.wav"] = metrics(64, 320, 0.02),
  ["C:/s/long.wav"] = metrics(55, 1500, 0.02), ["C:/s/hat.wav"] = metrics(9000, 60, 0.6),
}
local Tags = require("core.tags")
Tags.get = function(p) return measured[(p:gsub("\\", "/"))] end
local Similar = require("core.similar")
local all = { "C:/s/hat.wav", "C:/s/long.wav", "C:\\s\\kick.wav", "C:/s/kick2.wav", "C:/s/new.wav" }
local list = Similar.ranked("C:/s/kick.wav", all)
ok("without itself and what was not measured", #list == 3, #list)
ok("nearest first", list[1]:find("kick2") and list[2]:find("long") and list[3]:find("hat"), table.concat(list, " "))
ok("the same is at 0", Similar.distance(measured["C:/s/kick.wav"], measured["C:/s/kick.wav"]) == 0)
ok("from the other end", Similar.from(list, 1)[1]:find("hat") ~= nil and #Similar.from(list, 1) == 3)
ok("from the middle", Similar.from(list, 0.5)[1]:find("long") ~= nil and #Similar.from(list, 0.5) == 3)
ok("nothing to compare with", Similar.ranked("C:/s/new.wav", all) == nil)

print(string.format("loudness and similar: %d checks, %d failed", n, bad))
os.exit(bad == 0 and 0 or 1)
