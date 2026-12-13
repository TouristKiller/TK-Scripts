local r = reaper
local Const = require("core.seq.const")
local Util = require("core.seq.util")

local GLOBAL_PATTERN_SECTION = Const.GLOBAL_PATTERN_SECTION
local blend_rgb = Util.blend_rgb

-- Display grouping: how many steps share a shade before the shading flips.
--
-- Sixteen identical cells is a row you have to count along with a finger to
-- find step 11, and counting is what you are doing every time you place a hit.
-- Banding the background in fours turns that into reading the third block --
-- which is how a Redrum or an mDSQ is read, and why every drum machine with a
-- row of sixteen lights has some version of it.
--
-- Not fixed at four, because four only fits 4/4: a 3-step band is what makes a
-- triplet feel or a 12-step pattern readable, and 6 and 8 are the ones a
-- 6/8 or a half-bar phrase wants. 0 is off -- one flat shade, as it was.
--
-- A view setting, so it is kept globally rather than on the kit track: it says
-- how you like to read a grid, not anything about the pattern in front of you,
-- and having it come and go as you select different racks would be a setting
-- that appears to forget itself.
local M = {
  key = "DISPLAY_GROUP",
  choices = { 0, 2, 3, 4, 5, 6, 7, 8 },
}

function M.normalize(value)
  local n = math.floor(tonumber(value) or 0)
  for _, choice in ipairs(M.choices) do
    if choice == n then return n end
  end
  return 0
end

-- Blocks of four until someone says otherwise: it is how every drum machine
-- marks its beats.
function M.load()
  if not r.GetExtState then return 4 end
  local saved = r.GetExtState(GLOBAL_PATTERN_SECTION, M.key)
  if saved == "" then return 4 end
  return M.normalize(saved)
end

function M.save(value)
  if not r.SetExtState then return end
  r.SetExtState(GLOBAL_PATTERN_SECTION, M.key, tostring(M.normalize(value)), true)
end

function M.label(value)
  local n = M.normalize(value)
  if n == 0 then return "Off" end
  return tostring(n)
end

-- Which of the two shades a step falls on, or nil when the grouping is off.
-- Counted from step 1, so the first band is always the light one and the
-- downbeat is never the dark half of a pair.
function M.band(group, step)
  local n = M.normalize(group)
  if n < 2 then return nil end
  local s = math.floor(tonumber(step) or 1)
  return math.floor((s - 1) / n) % 2
end

-- Applied to the steps that are OFF, and only to those. The lit ones carry the
-- lane's colour, which is the thing the eye is actually reading -- shading
-- those as well would spend contrast that belongs to on-versus-off on a
-- question you can answer by counting blocks instead.
function M.shade(col, band)
  if band == nil then return col end
  if band == 0 then return blend_rgb(col, 0xFFFFFFFF, 0.10) end
  return blend_rgb(col, 0x000000FF, 0.28)
end

return M
