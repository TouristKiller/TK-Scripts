-- Fills: steps that only sound when there is a fill, and steps that stay quiet
-- then. This writes a set of them at the end of a pattern, and takes them out
-- again. The steps are ordinary steps with step_when set, so whatever it comes
-- up with can be changed by hand.

local Util = require("core.seq.util")

local M = {}

local clamp = Util.clamp
local IN_FILL, NOT_IN_FILL = 1, 2

function M.has(seq)
  for lane, row in ipairs(seq.pattern) do
    local when = seq.lane_settings[lane].step_when
    for step = 1, when and #row or 0 do
      if row[step] == 1 and when[step] == IN_FILL then return true end
    end
  end
  return false
end

-- The first step that is different in a fill, or nil.
function M.first(seq)
  local at
  for lane, row in ipairs(seq.pattern) do
    local when = seq.lane_settings[lane].step_when
    for step = 1, when and math.min(#row, (at or #row + 1) - 1) or 0 do
      if row[step] == 1 and (when[step] == IN_FILL or when[step] == NOT_IN_FILL) then at = step break end
    end
  end
  return at
end

-- As if there had never been one: its own steps go, the ones that made way for
-- it play always again.
function M.clear(seq)
  for lane, row in ipairs(seq.pattern) do
    local cfg = seq.lane_settings[lane]
    for step = 1, #row do
      if cfg.step_when[step] == IN_FILL then
        row[step], cfg.step_when[step] = 0, 0
        cfg.step_velocity[step], cfg.step_substeps[step] = 127, 1
      elseif cfg.step_when[step] == NOT_IN_FILL then
        cfg.step_when[step] = 0
      end
    end
  end
end

local GIVES_WAY = { snare = true, clap = true, rim = true, hihat = true, hihat_open = true, hihat_closed = true,
  tom = true, perc = true, shaker = true, ride = true }

-- `roles[lane]` is the kind of drum on a lane, or nil for an empty one. `length`
-- is how many steps at the end the fill takes. `rnd(a, b)` is math.random.
-- Returns false when the kit has nothing to play a fill on.
function M.make(seq, roles, length, rnd)
  rnd = rnd or math.random
  local total = seq.steps
  local from = total - clamp(length, 1, total) + 1

  local function usable(lane)
    local cfg = seq.lane_settings[lane]
    return roles[lane] ~= nil and cfg.muted ~= true and (tonumber(cfg.speed) or 1) == 1
      and cfg.direction == "fw" and (tonumber(cfg.cycle_steps) or total) == total
  end
  local drums, toms, kick = {}, {}, nil
  for _, want in ipairs({ "snare", "clap", "rim" }) do
    for lane = 1, 16 do
      if #drums == 0 and roles[lane] == want and usable(lane) then drums[1] = lane end
    end
  end
  for lane = 1, 16 do
    if usable(lane) then
      if roles[lane] == "tom" then toms[#toms + 1] = lane end
      if not kick and (roles[lane] == "kick" or roles[lane] == "808") then kick = lane end
    end
  end
  for _, lane in ipairs(toms) do drums[#drums + 1] = lane end
  if #drums == 0 then
    for lane = 1, 16 do
      if usable(lane) and lane ~= kick then drums[#drums + 1] = lane end
      if #drums == 3 then break end
    end
  end
  if #drums == 0 then return false end

  M.clear(seq)
  for lane, row in ipairs(seq.pattern) do
    local when = seq.lane_settings[lane].step_when
    for step = from, total do
      if row[step] == 1 and when[step] == 0 and GIVES_WAY[roles[lane] or "perc"] then when[step] = NOT_IN_FILL end
    end
  end

  local function hit(lane, step, velocity, repeats)
    local row, cfg = seq.pattern[lane], seq.lane_settings[lane]
    if row[step] == 1 then
      -- It plays there already: then it does not have to make way.
      if cfg.step_when[step] == NOT_IN_FILL then cfg.step_when[step] = 0 end
      return
    end
    row[step], cfg.step_when[step] = 1, IN_FILL
    cfg.step_velocity[step] = clamp(math.floor(velocity), 1, 127)
    cfg.step_substeps[step] = repeats or 1
  end

  local n = total - from + 1
  local style = #drums >= 3 and rnd(1, 3) or (rnd(1, 2) == 1 and 1 or 3)
  if style == 1 then
    -- one drum, from soft to loud, with a rattle at the end
    local lane = drums[rnd(1, math.min(2, #drums))]
    local rattle = rnd(1, 2)
    for i = 1, n do hit(lane, from + i - 1, 45 + 78 * i / n, i > n - rattle and 2 or 1) end
  elseif style == 2 then
    -- round the kit, a few on each
    local each = math.max(1, math.ceil(n / #drums))
    if rnd(1, 2) == 1 and #drums > 2 then
      for i = 1, #drums - 1 do
        local k = rnd(i, #drums)
        drums[i], drums[k] = drums[k], drums[i]
      end
    end
    for i = 1, n do
      local lane = drums[math.min(#drums, (i - 1) // each + 1)]
      local first = (i - 1) % each == 0
      if first or rnd(1, 100) <= 85 then hit(lane, from + i - 1, first and rnd(108, 122) or rnd(72, 98)) end
    end
  else
    -- broken up, with the kick in the holes
    for i = 1, n do
      local step = from + i - 1
      if rnd(1, 100) <= 68 or i == n then
        hit(drums[rnd(1, #drums)], step, i % 4 == 1 and rnd(105, 122) or rnd(62, 100), rnd(1, 100) <= 14 and 2 or 1)
      elseif kick then
        hit(kick, step, rnd(95, 115))
      end
    end
  end
  return true
end

return M
