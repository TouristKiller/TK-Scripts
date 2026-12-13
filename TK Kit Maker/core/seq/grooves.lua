-- Where a lane's timing comes from when it is not the plain grid: the groove
-- files on disk, the built-ins, and what a lane's setting resolves to.
--
-- The menus that offer them are in ui/seq/groove_menu.lua.

local r = reaper
local Const = require("core.seq.const")

local STEPS_PER_BAR = Const.STEPS_PER_BAR

-- Groove: where a lane's timing comes from when it is not the plain grid.
--
-- Its part of the shared memory lies above the steps; the map is in
-- data/seq_engine_jsfx.lua, and tests/test_gmemmap.lua holds the two together.
--
--   HDR   : 4 slots per lane -- on/off, amount, step count, spare
--   TABLE : 64 slots per lane -- 32 offsets then 32 velocities
--
-- Per lane rather than a shared pool of grooves: it costs a few hundred floats
-- and removes an indirection that the audio thread would otherwise have to
-- follow on every step.
local M = {
  lib = require("core.groove"),
  HDR = 3072, HDR_STRIDE = 4,
  BASE = 3200, STRIDE = 64, MAX_STEPS = 32,
  dir = nil, names = nil, cache = {},
  -- What a lane stores instead of a groove name when it is to follow the kit's
  -- own. Stored as a name because that is what the field already holds and what
  -- every saved pattern already round-trips -- a second "mode" field beside it
  -- would be a thing to keep in step, and a preset written by an older version
  -- would arrive with the two disagreeing.
  --
  -- The @ is what keeps it out of the way: groove names come from filenames and
  -- from the folders above them, and Windows will not have an @ start a path
  -- component by accident. It is refused as a name for the global groove
  -- itself, so it can never mean "follow me".
  GLOBAL = "@global",
}

function M.folder()
  if not M.dir then
    M.dir = r.GetResourcePath() .. "/TK_Kit_Maker/grooves"
    r.RecursiveCreateDirectory(M.dir, 0)
  end
  return M.dir
end

-- The MIDI files on disk, by name. Scanned once and on demand: this runs from
-- a draw call, and hitting the filesystem every frame would be felt.
--
-- The walking and the naming live in core.groove, where they can be tested
-- against a folder tree made up on the spot; this only supplies REAPER's two
-- enumerators and remembers the answer.
function M.list(force)
  if M.names and not force then return M.names end

  local function files(dir)
    local out, i = {}, 0
    while true do
      local fn = r.EnumerateFiles(dir, i)
      if not fn then break end
      out[#out + 1] = fn
      i = i + 1
    end
    return out
  end

  local function dirs(dir)
    local out, i = {}, 0
    while true do
      local dn = r.EnumerateSubdirectories(dir, i)
      if not dn then break end
      out[#out + 1] = dn
      i = i + 1
    end
    return out
  end

  local scanned = M.lib.scan(M.folder(), files, dirs,
    { builtins = M.lib.builtin_names() })
  M.names = scanned.names
  M.paths = scanned.paths
  M.tree = scanned.tree
  return M.names
end

-- Where a listed groove actually came from, or nil for a built-in. Builds the
-- list first if nothing has asked for it yet: a preset can name a groove before
-- any picker has been drawn.
function M.path_of(name)
  if not M.paths then M.list() end
  return M.paths and M.paths[name] or nil
end

-- Re-reads the folder. The parsed grooves go with it: without that, a file
-- dropped in to replace one that failed would stay broken, because the failure
-- is remembered.
function M.rescan()
  M.names = nil
  M.paths = nil
  M.tree = nil
  M.cache = {}
  return M.list(true)
end

-- What a lane's groove really is, once "follow the kit's own" is resolved.
-- Returns the groove name and the amount to play it at.
--
-- Both come from the global when a lane follows it, not just the name. The
-- point of one swing for the whole kit is one knob for the whole kit; leaving
-- the amount per lane would mean setting the feel in one place and then
-- turning it up in sixteen others, which is the job this exists to remove.
--
-- Every reader goes through here -- the engine and the MIDI export -- so a lane
-- that follows the global cannot be shuffled at playback and straight in the
-- exported file.
function M.resolve(seq, cfg)
  local name = cfg and cfg.groove or nil
  if name == M.GLOBAL then
    name = seq and seq.groove or nil
    local amount = tonumber(seq and seq.groove_amount) or 0
    return name, math.max(0, math.min(1, amount))
  end
  local amount = tonumber(cfg and cfg.groove_amount) or 0
  return name, math.max(0, math.min(1, amount))
end

-- Parsed once per file. `false` marks one that failed, so a broken file is not
-- reopened on every frame either.
function M.get(name)
  if not name or name == "" then return nil end
  -- The sentinel is a lane's instruction, never a groove in its own right. If
  -- it ever reaches here the lane was resolved against a sequence that has no
  -- global groove set, and the honest answer is "no groove".
  if name == M.GLOBAL then return nil end
  local hit = M.cache[name]
  if hit ~= nil then return hit or nil end
  -- A file of the same name wins over the built-in, so a groove dropped in the
  -- folder replaces one that shipped rather than being unreachable.
  local groove, err
  local path = M.path_of(name)
  if path then
    groove, err = M.lib.load(path, STEPS_PER_BAR)
  end
  if not groove then
    groove = M.lib.builtin(name)
    if groove then err = nil end
  end
  M.cache[name] = groove or false
  if not groove then M.cache[name .. "__err"] = err end
  return groove
end

function M.error(name)
  return name and M.cache[name .. "__err"] or nil
end

return M
