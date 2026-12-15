-- Long work, a little of it every frame.
--
-- A folder with a hundred thousand samples takes seconds to read, sort and
-- count. Done in one go that is seconds in which REAPER does not answer. So the
-- work is written as it always was, with a tick() in its loops, and tick() puts
-- it aside when its time for this frame is up.
--
-- The first step is taken by whoever starts it, so a folder of ordinary size is
-- still done at once and nobody sees a thing.

local M = {}

local function now()
  return reaper.time_precise and reaper.time_precise() or os.clock()
end

-- body(tick, job): tick() in every round of a loop, tick(true) where one round
-- can be slow by itself, such as reading a folder.
function M.new(body)
  local deadline, rounds = 0, 0
  local function tick(slow)
    rounds = rounds + 1
    if slow or rounds >= 64 then
      rounds = 0
      if now() >= deadline then coroutine.yield() end
    end
  end

  local job = { done = false, spent = 0 }
  local co = coroutine.create(function() body(tick, job) end)

  -- Works on for about `ms` milliseconds. True while there is more to do.
  function job:step(ms)
    if self.done then return false end
    local from = now()
    deadline = from + ms / 1000
    local ok, problem = coroutine.resume(co)
    self.spent = self.spent + now() - from
    if not ok then
      self.done = true
      error(debug.traceback(co, tostring(problem)), 0)
    end
    if coroutine.status(co) == "dead" then self.done = true end
    return not self.done
  end

  -- All of it now, for what cannot go on without.
  function job:finish()
    while self:step(1000) do end
  end

  function job:cancel()
    self.done = true
  end

  return job
end

-- Milliseconds a frame may give to this: next to nothing during a take, and
-- little while something plays.
function M.budget(playing)
  local state = reaper.GetPlayState and reaper.GetPlayState() or 0
  if state & 4 == 4 then return 2 end
  if playing or state & 1 == 1 then return 8 end
  return 20
end

return M
