-- The shared-memory map, which lives in two files at once.
--
-- core/seq/engine.lua writes gmem and data/seq_engine_jsfx.lua reads it, and
-- nothing has ever checked that the two agree. They are plain numbers typed out
-- twice. Move one and the engine reads velocity where the Lua side wrote gate:
-- no error, no crash, just a sequencer that plays the wrong thing.
--
-- This reads the constants straight out of both sources rather than requiring
-- the modules, because the Lua side cannot load without REAPER and the JSFX
-- is not Lua at all.

local KIT = assert(TEST_DIR, "run these through tests/run_all.py") .. "/../"

local fail = 0
local function check(label, ok, got)
  if not ok then fail = fail + 1 print("FAIL: " .. label .. "  (got " .. tostring(got) .. ")") end
end

local function slurp(rel)
  local f = assert(io.open(KIT .. rel, "rb"), "cannot read " .. rel)
  local s = f:read("*a")
  f:close()
  return s
end

local lua = slurp("core/seq/engine.lua") .. slurp("core/seq/grooves.lua")
local jsfx = slurp("data/seq_engine_jsfx.lua")

-- Pulls a constant out of either source. Two shapes have to be handled, and
-- getting this wrong is quiet: the Lua side declares several at once
--
--   local L_ON, L_VEL, L_GATE = 16, 32, 48
--
-- so a naive "L_GATE%s*=%s*(%d+)" matches the 16 that belongs to L_ON. The
-- JSFX side writes them one per statement. Both are read here, multi-assignment
-- first, because that is the one that silently returns a wrong number rather
-- than nothing at all.
local function const(src, name)
  for names, values in src:gmatch("local ([%w_%s,]-)%s*=%s*([%-%d%s,]+)") do
    local list, vals = {}, {}
    for n in names:gmatch("[%w_]+") do list[#list + 1] = n end
    for v in values:gmatch("%-?%d+") do vals[#vals + 1] = tonumber(v) end
    if #list > 1 then
      for i, n in ipairs(list) do
        if n == name then return vals[i] end
      end
    end
  end
  local v = src:match("[^%w_]" .. name .. "%s*=%s*(%-?%d+)")
  return tonumber(v)
end

print("lane block")
for _, name in ipairs({ "LANE_BASE", "LANE_STRIDE" }) do
  local a = const(lua, name)
  local b = const(jsfx, name)
  print(string.format("  %-12s lua %s   jsfx %s", name, tostring(a), tostring(b)))
  check(name .. " is defined in both", a ~= nil and b ~= nil, tostring(a) .. "/" .. tostring(b))
  check(name .. " agrees", a == b, tostring(a) .. " vs " .. tostring(b))
end

print("globals")
for _, name in ipairs({ "G_EPOCH", "G_RUN", "G_SYNC", "G_TEMPO", "G_TOTAL", "G_SOLO", "G_RESTART", "G_NLANES", "G_BASE",
  "G_ACTIVE", "G_ALIVE", "G_PH", "G_LANEPH", "G_NOTES", "G_FILL", "G_FILL_EVERY", "G_HUM_TIME", "G_HUM_VEL", "G_POS", "G_FILL_ON" }) do
  local a, b = const(lua, name), const(jsfx, name)
  check(name .. " agrees", a ~= nil and a == b, tostring(a) .. " vs " .. tostring(b))
end

print("what belongs to a lane")
local top = 0
for _, name in ipairs({ "L_CYCLE", "L_SPEED", "L_SOLO", "L_MODE", "L_RETRIG", "L_NOTE", "L_OBEY", "L_DIRECTION",
  "L_ECHO_ON", "L_ECHO_COUNT", "L_ECHO_MODE", "L_ECHO_STEP", "L_ECHO_RATE", "L_DRUM", "L_MUTED", "L_TIGHT" }) do
  local a, b = const(lua, name), const(jsfx, name)
  check(name .. " agrees", a ~= nil and a == b, tostring(a) .. " vs " .. tostring(b))
  top = math.max(top, a or 0)
end

-- Two numbers a step. The first is packed here and taken apart there, so the
-- places of the bits are typed out twice as well.
print("steps")
local base, stride = const(lua, "LANE_BASE"), const(lua, "LANE_STRIDE")
local sbase, sstride = const(lua, "STEP_BASE"), const(lua, "STEP_STRIDE")
local steps = const(jsfx, "MAX_STEPS")
check("STEP_BASE agrees", sbase ~= nil and sbase == const(jsfx, "STEP_BASE"), sbase)
check("STEP_STRIDE agrees", sstride ~= nil and sstride == const(jsfx, "STEP_STRIDE"), sstride)
check("both sides go up to as many steps", steps == const("\n" .. slurp("core/seq/const.lua"), "MAX_STEPS"), steps)
check("a lane's own things fit", top < stride, top)
check("the steps clear the lanes", sbase >= base + 16 * stride, sbase)
check("and fit in a lane's part", steps * 2 <= sstride, steps * 2)
do
  local code = assert(lua:match("local function (step_word%(.-\nend)"), "no step_word")
  local word = assert(load("return function " .. code:sub(#"step_word" + 1)))()
  local function part(w, from, span) w = w // from return math.floor(w - (w // span) * span) end
  local function place(name)
    local from, span = jsfx:match("%f[%w_]" .. name .. "=%(?part%(sw,(%d+),(%d+)%)")
    return assert(tonumber(from), name .. " is not read"), tonumber(span)
  end
  local names = { "on", "vel", "gate", "len", "subs", "prob", "pitch_off", "when" }
  for _, values in ipairs({ { 1, 127, 100, 16, 8, 100, 63, 8 }, { 1, 1, 1, 1, 1, 0, -63, 0 }, { 0, 100, 55, 3, 2, 37, 0, 5 } }) do
    local w = word(table.unpack(values))
    for i, name in ipairs(names) do
      local from, span = place(name)
      local got = part(w, from, span) - (name == "pitch_off" and 64 or 0)
      check(name .. " comes out as it went in", got == values[i], got .. " for " .. values[i])
    end
    check("a step is a whole number to both", w < 2 ^ 53 and w == math.floor(w), w)
  end
end

-- Groove sits above every lane. Getting this wrong would have the groove
-- tables writing over lane 14's step data.
-- Groove is now written on one side and read on the other too, so the same
-- two-files-one-map problem applies to it. The names differ by prefix: the Lua
-- side keeps them in a table (HDR), the JSFX in flat globals (GRV_HDR).
print("groove region")
for _, pair in ipairs({
  { "HDR", "GRV_HDR" }, { "HDR_STRIDE", "GRV_HDR_STRIDE" },
  { "BASE", "GRV_BASE" }, { "STRIDE", "GRV_STRIDE" }, { "MAX_STEPS", "GRV_STEPS" },
}) do
  local a2 = const(lua, pair[1])
  local b2 = const(jsfx, pair[2])
  check(pair[1] .. " agrees with " .. pair[2], a2 ~= nil and a2 == b2,
    tostring(a2) .. " vs " .. tostring(b2))
end

local lanes_end = sbase + 16 * sstride
local ghdr = const(lua, "HDR")
local gbase = const(lua, "BASE")
local gstride = const(lua, "STRIDE")
local gsteps = const(lua, "MAX_STEPS")
print(string.format("  lanes end at %d | header %d | tables %d..%d",
  lanes_end, ghdr, gbase, gbase + 16 * gstride))
check("the header clears the lanes", ghdr >= lanes_end, ghdr)
check("the tables clear the header", gbase >= ghdr + 16 * 4, gbase)
check("a groove table holds offsets and velocities", gstride >= gsteps * 2, gstride)
check("and covers a 16-step bar", gsteps >= 16, gsteps)

-- A step's own values, for pads in the drum engine, are its second number.
print("step values")
do
  local drum, engine = slurp("core/drum.lua"), slurp("data/drum_engine_jsfx.lua")
  local n = const(jsfx, "VAL_N")
  local list = drum:match("M%.STEP = {(.-)}")
  local _, count = list:gsub('"', "")
  check("as many controllers on both sides", count / 2 == n, n)
  check("they fit in a number", 8 * n <= 48, 8 * n)
  check("everything ends before the drum engine's memory", gbase + 16 * gstride <= 9000, gbase + 16 * gstride)
  check("the first controller agrees", const(jsfx, "VAL_CC") == const(drum, "M.FIRST_CC"), const(jsfx, "VAL_CC"))
  check("both plug-ins share one memory", engine:find('M.GMEM = "TKKitMakerSeq"', 1, true) ~= nil
    and jsfx:find("options:gmem=TKKitMakerSeq", 1, true) ~= nil and engine:find("options:gmem=TKKitMakerSeq", 1, true) ~= nil, "no")
end

-- The engine is reinstalled when its version changes, so a memory map that
-- moved without a version bump would leave old engines reading the new layout.
print("engine version")
local ver = const(jsfx, "M.version") or tonumber(jsfx:match("M%.version%s*=%s*(%d+)"))
local stamped = tonumber(jsfx:match("TK_ENGINE_VERSION:(%d+)"))
print(string.format("  module %s | stamped in the source %s", tostring(ver), tostring(stamped)))
check("the version is stamped in the JSFX too", ver ~= nil and ver == stamped,
  tostring(ver) .. " vs " .. tostring(stamped))

print()
print(fail == 0 and "ALL CHECKS PASSED" or (fail .. " CHECK(S) FAILED"))

TEST_FAILED = fail
