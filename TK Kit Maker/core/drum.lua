-- The drum engine as the rest of Kit Maker sees it.
--
-- Everywhere else a pad is a track and an FX index. With RS5k that index is a
-- sampler. Here sixteen pads are one plug-in, so a pad gets a number no plug-in
-- can have: BASE + pad. Whoever is handed one passes it on as before, and what
-- wants to know something about the sampler asks core/rs5k.lua or
-- core/seq/pad_base.lua, which come here when the number is one of these.
--
-- The plug-in is in one of two places:
--
--   one track         on the kit's own track, after the sequencer
--   a track per pad   on the sequencer's bus inside the folder. Each pad has an
--                     output of its own that is sent to its track, where its
--                     volume, pan and effects are as they always were. The pad
--                     track carries the pad's number (MARK).
--
-- So the track that comes with a pad number is not always the track the plug-in
-- is on. locate() knows, every time it is asked: nothing here keeps an FX index.

local r = reaper
local E = require("data.drum_engine_jsfx")
local SeqBus = require("core.seq_bus")

local M = { E = E, PADS = E.PADS }

M.FIRST_NOTE = 36
M.MARK = "P_EXT:TK_KIT_MAKER_ENGINE_PAD"
local BASE = 0x20000000

-- The memory map; data/drum_engine_jsfx.lua has the other half in @gfx.
local SLOT, SLOT_SIZE = 10000, 20000
local PAD, PAD_SIZE, PATH = 100, 1100, 20
local MAX_PATH = 1023
-- What can go along with a file, quietly: place in the list, and its flag.
local ALONG, WITH = 1050, { Volume = { 1, 1 }, Start = { 2, 2 }, End = { 3, 4 } }

local function now()
  return r.time_precise and r.time_precise() or os.clock()
end

-- ---------------------------------------------------------------------------
-- Pad numbers
-- ---------------------------------------------------------------------------

function M.is(fx) return fx ~= nil and fx > BASE and fx <= BASE + E.PADS end
function M.pad(fx) return M.is(fx) and math.floor(fx - BASE) or nil end
function M.address(pad) return BASE + pad end
function M.note(fx) return M.FIRST_NOTE + fx - BASE - 1 end

-- ---------------------------------------------------------------------------
-- Where the plug-in is
-- ---------------------------------------------------------------------------

function M.is_engine(track, fx)
  if not track or not fx or fx < 0 or not r.TrackFX_GetFXName then return false end
  local a, b = r.TrackFX_GetFXName(track, fx, "")
  local name = type(a) == "string" and a or b
  return type(name) == "string" and name:find(E.NAME, 1, true) ~= nil
end

-- A renamed plug-in is still the engine: it keeps answering with its own file.
local function is_engine_deep(track, fx)
  if M.is_engine(track, fx) then return true end
  if not r.TrackFX_GetNamedConfigParm then return false end
  local ok, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  return ok and type(ident) == "string" and ident:find(E.FILE, 1, true) ~= nil
end

function M.engine_fx(track)
  if not track or not r.TrackFX_GetCount then return -1 end
  for i = 0, r.TrackFX_GetCount(track) - 1 do
    if is_engine_deep(track, i) then return i end
  end
  return -1
end

-- The pad a track stands for, or nil.
function M.marked(track)
  if not track or not r.GetSetMediaTrackInfo_String then return nil end
  local ok, raw = r.GetSetMediaTrackInfo_String(track, M.MARK, "", false)
  local pad = ok and math.floor(tonumber(raw) or 0) or 0
  return pad >= 1 and pad <= E.PADS and pad or nil
end

function M.mark(track, pad)
  r.GetSetMediaTrackInfo_String(track, M.MARK, pad and tostring(pad) or "", true)
end

local found = {}

local function still(entry)
  if not entry then return false end
  if r.ValidatePtr2 and not r.ValidatePtr2(0, entry.track, "MediaTrack*") then return false end
  return entry.guid ~= nil and r.TrackFX_GetFXGUID(entry.track, entry.fx) == entry.guid
end

-- The track and the index of the engine that plays the pads of this track.
function M.locate(track)
  if not track then return nil, -1 end
  local hit = found[track]
  if still(hit) then return hit.track, hit.fx end
  found[track] = nil
  local host, fx = track, M.engine_fx(track)
  if fx < 0 and M.marked(track) then
    local up = r.GetParentTrack and r.GetParentTrack(track)
    while up and fx < 0 do
      host = SeqBus.find_bus(up)
      fx = host and M.engine_fx(host) or -1
      up = r.GetParentTrack(up)
    end
  end
  if fx < 0 then return nil, -1 end
  found[track] = { track = host, fx = fx, guid = r.TrackFX_GetFXGUID(host, fx) }
  return host, fx
end

-- The pad number of a track that has a pad in the engine of its folder, or -1.
function M.find(track)
  local pad = M.marked(track)
  if not pad or select(2, M.locate(track)) < 0 then return -1 end
  return M.address(pad)
end

-- The bus has to know this too, and cannot ask for this file: it was first.
SeqBus.engine_fx = M.engine_fx
function SeqBus.engine_pad(bus, track)
  local pad = M.marked(track)
  return pad and M.engine_fx(bus) >= 0 and pad or nil
end

-- The bus of a folder kit that plays through the engine, or nil.
function M.folder_bus(parent)
  local bus = parent and SeqBus.find_bus(parent)
  if bus and M.engine_fx(bus) >= 0 then return bus end
  return nil
end

-- ---------------------------------------------------------------------------
-- Parameters, in their own units
-- ---------------------------------------------------------------------------

local function param(pad, name)
  local i = E.param(pad, name)
  assert(i, "the drum engine has no " .. tostring(name))
  return i
end

local on_its_way, mail
local quiet = false

function M.get(track, fx, name)
  local host, at = M.locate(track)
  if not host then return nil end
  local w = WITH[name] and on_its_way(host, at, M.pad(fx))
  if w and w.set and w.set[name] and not w.done then return w.set[name] end
  return (r.TrackFX_GetParam(host, at, param(M.pad(fx) or 0, name)))
end

function M.set(track, fx, name, value)
  local host, at = M.locate(track)
  if not host then return false end
  local w = quiet and WITH[name] and on_its_way(host, at, M.pad(fx))
  if w and not w.done then
    w.set = w.set or {}
    w.set[name] = value
    mail(host, at, M.pad(fx), w)
    return true
  end
  return r.TrackFX_SetParam(host, at, param(M.pad(fx) or 0, name), value) ~= false
end

-- What the sequencer calls the five values it can give a step as well.
M.KINDS = { pitch = "Pitch", pan = "Pan", volume = "Volume", attack = "Attack", release = "Release" }

-- Gate or one-shot, and which way it plays, share one list in the plug-in.
function M.obeys_note_off(track, fx) return math.floor((M.get(track, fx, "Play") or 0) + 0.5) % 2 == 1 end
function M.reversed(track, fx) return (M.get(track, fx, "Play") or 0) >= 1.5 end
function M.set_play(track, fx, gate, reversed)
  return M.set(track, fx, "Play", (gate and 1 or 0) + (reversed and 2 or 0))
end

-- ---------------------------------------------------------------------------
-- Files
-- ---------------------------------------------------------------------------

-- Where this plug-in lives in the shared memory, or nil while it has no place
-- yet: it takes one the first time it draws, a moment after it was added.
local function base_of(host, fx)
  if not host or not r.gmem_read or not SeqBus.ensure_attached() then return nil end
  local slot = math.floor((r.TrackFX_GetParam(host, fx, param(0, "-Id")) or 0) + 0.5)
  local base = SLOT + slot * SLOT_SIZE
  if slot < 1 or (tonumber(r.gmem_read(base + 1)) or 0) == 0 then return nil end
  return base
end

-- host guid -> pad -> { path, asked, at, quiet }: what was asked for and is not there yet
local waiting = {}
-- host guid -> pad -> { key, path }: what the plug-in last said it has
local known = {}

local function row(store, host, fx)
  local guid = r.TrackFX_GetFXGUID(host, fx) or "?"
  store[guid] = store[guid] or {}
  return store[guid], guid
end

function on_its_way(host, fx, pad)
  local pads = waiting[r.TrackFX_GetFXGUID(host, fx) or "?"]
  return pads and pads[pad]
end

-- The file on a pad, or nil. One that is on its way counts as there already.
function M.file(track, fx)
  local host, at = M.locate(track)
  local pad = M.pad(fx)
  if not host or not pad then return nil end
  local w = on_its_way(host, at, pad)
  if w then return w.path ~= "" and w.path or nil end
  local mine = row(known, host, at)
  local base = base_of(host, at)
  if base then
    local g = base + PAD + (pad - 1) * PAD_SIZE
    -- The path is read only when the plug-in says it has changed.
    local key = string.format("%d %d %d", base, r.gmem_read(base + 1), r.gmem_read(g + 9))
    if r.gmem_read(g + 9) > 0 and (not mine[pad] or mine[pad].key ~= key) then
      local t = {}
      for i = 1, math.min(MAX_PATH, math.floor(r.gmem_read(g + 1))) do
        t[i] = string.char(math.floor(r.gmem_read(g + PATH + i - 1)) & 255)
      end
      mine[pad] = { key = key, path = table.concat(t) }
    end
  end
  local path = mine[pad] and mine[pad].path or ""
  return path ~= "" and path or nil
end

-- The plug-in looks at this between two of our frames, so what is written here
-- after the file was asked for is still in time.
local function write_along(g, w)
  local flags = 0
  for name, value in pairs(w.set or {}) do
    r.gmem_write(g + ALONG + WITH[name][1], value)
    flags = flags | WITH[name][2]
  end
  r.gmem_write(g + ALONG, flags)
end

function mail(host, fx, pad, w)
  local base = w.asked and base_of(host, fx)
  if base then write_along(base + PAD + (pad - 1) * PAD_SIZE, w) end
end

local function send(base, pad, w)
  local g = base + PAD + (pad - 1) * PAD_SIZE
  for i = 1, #w.path do r.gmem_write(g + PATH + i - 1, w.path:byte(i)) end
  r.gmem_write(g + 1, #w.path)
  write_along(g, w)
  w.asked = r.gmem_read(g) + 1
  r.gmem_write(g, w.asked)
end

-- Asks for a file on a pad; "" empties it. What still sounds goes on.
function M.load(track, fx, path)
  local host, at = M.locate(track)
  local pad = M.pad(fx)
  path = tostring(path or "")
  if not host or not pad or #path > MAX_PATH then return false end
  local w = { path = path, at = now(), quiet = quiet }
  row(waiting, host, at)[pad] = w
  local base = base_of(host, at)
  if base then send(base, pad, w) end
  return true
end

-- "empty", "loading", "ready" or "missing"
function M.status(track, fx)
  local host, at = M.locate(track)
  local base = base_of(host, at)
  local pad = M.pad(fx)
  if not base or not pad then return "loading" end
  local g = base + PAD + (pad - 1) * PAD_SIZE
  if r.gmem_read(g) ~= r.gmem_read(g + 2) then return "loading" end
  return ({ [0] = "empty", [1] = "loading", [2] = "ready", [-1] = "missing" })[math.floor(r.gmem_read(g + 3))] or "loading"
end

-- ---------------------------------------------------------------------------
-- One thing to undo
--
-- The plug-in takes a file a moment after it was asked to. A point made at once
-- would remember the pad's new name with its old sound, so the point waits until
-- everything is there.
-- ---------------------------------------------------------------------------

local points, afterwards = {}, {}

function M.loading()
  for _, pads in pairs(waiting) do if next(pads) then return true end end
  return false
end

-- For what goes with a new file: its name on the pad, or a setting. Done while
-- the file is still on its way, REAPER makes a point of that alone, and it takes
-- two steps to undo one thing.
function M.along(fn)
  if M.loading() and not quiet then afterwards[#afterwards + 1] = fn else fn() end
end

-- Files given in here are being tried out: they make no point of their own. Nor
-- do the volume, start and end set with them. Those travel along with the file:
-- REAPER makes a point of every parameter that is moved from outside.
function M.quietly(fn)
  quiet = true
  local ok, why = pcall(fn)
  quiet = false
  if not ok then error(why, 0) end
end

-- Ends an undo block in which pads may have been given another file.
function M.end_block(what)
  if not M.loading() then return r.Undo_EndBlock(what, -1) end
  r.Undo_EndBlock(what, 0)
  points[#points + 1] = what
end

local function follow_up()
  for _, fn in ipairs(afterwards) do pcall(fn) end
  afterwards = {}
end

local function make_point()
  local hosts = {}
  for guid in pairs(waiting) do hosts[guid] = true end
  waiting = {}
  r.Undo_BeginBlock()
  for i = 0, r.CountTracks(0) - 1 do
    local track = r.GetTrack(0, i)
    for fx = 0, r.TrackFX_GetCount(track) - 1 do
      if hosts[r.TrackFX_GetFXGUID(track, fx)] then
        local p = param(0, "-Edits")
        r.TrackFX_SetParam(track, fx, p, ((r.TrackFX_GetParam(track, fx, p)) + 1) % 1000)
      end
    end
  end
  follow_up()
  r.Undo_EndBlock(points[#points] or "TK Kit Maker: Load sample", -1)
  points = {}
end

-- A point for what is on the pads of this track now, such as a file that was
-- given quietly and turned out to be the one.
function M.point(track, what)
  local host, at = M.locate(track)
  if host then row(waiting, host, at) end
  points[#points + 1] = what
  if not M.loading() then make_point() end
end

local renewed = {}

-- Every frame.
function M.tick()
  if not next(waiting) then return end
  local t, busy, loud = now(), false, #points > 0
  for guid, pads in pairs(waiting) do
    if next(pads) then
      local host, at
      for _, e in pairs(found) do
        if e.guid == guid and still(e) then host, at = e.track, e.fx break end
      end
      local base = host and base_of(host, at)
      for pad, w in pairs(pads) do
        if not w.quiet then loud = true end
        if not w.done then
          if base and not w.asked then send(base, pad, w) end
          local g = base and base + PAD + (pad - 1) * PAD_SIZE
          if g and w.asked and r.gmem_read(g + 2) == w.asked and r.gmem_read(g + 3) ~= 1 then
            w.done = true
          elseif t - w.at > 20 then
            w.done = true -- it is not going to answer: the project was closed, or REAPER has it offline
          else
            busy = true
          end
        end
      end
      -- A plug-in from before an update goes on with its old code until it is
      -- taken off line and back.
      if base and not renewed[guid] and r.TrackFX_SetOffline and (r.gmem_read(base + 2) or 0) ~= E.VERSION then
        renewed[guid] = true
        r.TrackFX_SetOffline(host, at, true)
        r.TrackFX_SetOffline(host, at, false)
        for _, w in pairs(pads) do w.asked = nil end
      end
    end
  end
  if busy then return end
  if loud then return make_point() end
  waiting = {}
  follow_up()
end

-- ---------------------------------------------------------------------------
-- Hearing a pad
-- ---------------------------------------------------------------------------

-- Strikes a pad there and then: no armed track and no MIDI needed. `v` may hold
-- pitch, pan, volume, attack and release for this one hit, on top of the pad's
-- own, and `gate`, the seconds after which it is let go.
function M.hit(track, fx, velocity, v)
  local host, at = M.locate(track)
  local base, pad = base_of(host, at), M.pad(fx)
  if not base or not pad then return false end
  v = v or {}
  local g = base + PAD + (pad - 1) * PAD_SIZE
  local cc = M.step_values(track, fx, v)
  for i, kind in ipairs(M.STEP) do r.gmem_write(g + 12 + i, cc[kind]) end
  r.gmem_write(g + 12, tonumber(v.gate) or 0)
  r.gmem_write(g + 11, math.max(1, math.min(127, math.floor(tonumber(velocity) or 127))))
  r.gmem_write(g + 10, (r.gmem_read(g + 10) + 1) % 1000000)
  return true
end

function M.let_go(track, fx)
  local host, at = M.locate(track)
  local base, pad = base_of(host, at), M.pad(fx)
  if not base or not pad then return false end
  local g = base + PAD + (pad - 1) * PAD_SIZE
  r.gmem_write(g + 11, 0)
  r.gmem_write(g + 10, (r.gmem_read(g + 10) + 1) % 1000000)
  return true
end

-- How often the pad was struck, by whatever it was, and where its newest hit is
-- in the sample (0..1), or nil when it is silent.
function M.activity(track, fx)
  local host, at = M.locate(track)
  local base, pad = base_of(host, at), M.pad(fx)
  if not base or not pad then return 0, nil end
  local g = base + PAD + (pad - 1) * PAD_SIZE
  local place = r.gmem_read(g + 8)
  return r.gmem_read(g + 7), place >= 0 and place or nil
end

-- ---------------------------------------------------------------------------
-- A step's own values
-- ---------------------------------------------------------------------------

-- In the order of the controllers, 102 and up.
M.STEP = { "pitch", "pan", "volume", "attack", "release", "filter" }
M.FIRST_CC = 102
-- What a controller holds when the step asks for nothing.
M.NEUTRAL = { pitch = 64, pan = 64, volume = 64, attack = 0, release = 0, filter = 64 }

-- A step's values as controllers. Attack and release replace the pad's own in
-- the plug-in, and here a step comes on top of the pad, so they are added up.
function M.step_values(track, fx, v)
  local out = {}
  for _, kind in ipairs(M.STEP) do
    local value = tonumber(v[kind]) or 0
    if value == 0 then
      out[kind] = M.NEUTRAL[kind]
    else
      if kind == "attack" or kind == "release" then value = value + (M.get(track, fx, M.KINDS[kind]) or 0) end
      local _, cc = E.step_cc(kind, value)
      out[kind] = cc
    end
  end
  return out
end

-- ---------------------------------------------------------------------------
-- Putting one in
-- ---------------------------------------------------------------------------

local installed = false

function M.install()
  if installed then return true end
  local path = r.GetResourcePath() .. "/Effects/" .. E.FILE
  local text = E.source()
  local f = io.open(path, "rb")
  local old = f and f:read("a")
  if f then f:close() end
  if old ~= text then
    f = io.open(path, "wb")
    if not f then return false, "Cannot write " .. path end
    f:write(text)
    f:close()
  end
  installed = true
  return true
end

-- At place `at` in the chain; after the sequencer when that is there and else in
-- front, when none is given. Returns the index, or -1 and why not.
function M.add(track, at)
  local ok, err = M.install()
  if not ok then return -1, err end
  at = at or SeqBus.find_engine_fx(track) + 1
  for _, name in ipairs({ "JS:" .. E.FILE, "JS: " .. E.NAME, E.NAME }) do
    local fx = r.TrackFX_AddByName(track, name, false, -1000 - at)
    if fx and fx >= 0 then
      if r.TrackFX_Show then r.TrackFX_Show(track, fx, 2) end
      found[track] = nil
      return M.engine_fx(track)
    end
  end
  return -1, "REAPER does not see the drum engine yet. Restart REAPER and try again."
end

-- What the plug-in keeps with the project: a version and sixteen paths, each with
-- its length before it and filled up to whole groups of four bytes.
function M.state_text(paths)
  local parts = { string.pack("<f", 1) }
  for pad = 1, E.PADS do
    local path = tostring(paths[pad] or "")
    if #path > MAX_PATH then path = "" end
    parts[#parts + 1] = string.pack("<I4", #path) .. path .. ("\0"):rep(-#path % 4)
  end
  local raw = table.concat(parts)
  local lines = {}
  local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for from = 1, #raw, 210 do
    lines[#lines + 1] = raw:sub(from, from + 209):gsub("..?.?", function(s)
      local a, b, c = s:byte(1, 3)
      local n = a << 16 | (b or 0) << 8 | (c or 0)
      local function ch(shift) local i = (n >> shift) & 63 return alphabet:sub(i + 1, i + 1) end
      return ch(18) .. ch(12) .. (b and ch(6) or "=") .. (c and ch(0) or "=")
    end)
  end
  return table.concat(lines, "\n")
end

-- Puts all files on the pads at once, in the track itself. For a plug-in that
-- was only just added: it belongs to the same undo point, and nothing has to be
-- waited for. A plug-in that is playing would fall silent, so there it is load().
function M.fill(track, paths)
  local fx = M.engine_fx(track)
  if fx < 0 then return false end
  local guid = r.TrackFX_GetFXGUID(track, fx)
  local ok, chunk = r.GetTrackStateChunk(track, "", false)
  if not ok then return false end
  local head = chunk:find("<JS \"?" .. E.FILE:gsub("%p", "%%%0"))
  local close = head and chunk:find("\n>", head, true)
  if not close then return false end
  local rest = chunk:sub(close + 2)
  -- What it kept before, which is nothing for a new one.
  rest = rest:gsub("^%s*<JS_SER\n.-\n>", "", 1)
  chunk = chunk:sub(1, close + 1) .. "\n<JS_SER\n" .. M.state_text(paths) .. "\n>" .. (rest:sub(1, 1) == "\n" and "" or "\n") .. rest
  if not r.SetTrackStateChunk(track, chunk, false) then return false end
  found[track] = nil
  fx = M.engine_fx(track)
  local mine = {}
  for pad = 1, E.PADS do mine[pad] = { path = tostring(paths[pad] or "") } end
  known[r.TrackFX_GetFXGUID(track, fx) or guid] = mine
  return true
end

return M
