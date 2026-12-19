-- @noindex
-- Quantize and Snap for TK Theme Pro's tool bar, two things as in the original. Quantize is a note
-- value of its own. Snap says which grid the project has, and so what things stick to: lines that
-- follow the zoom, whole bars, the Quantize value, or frames.
-- REAPER has one grid per project. While Snap is on Quantize that grid is the value, so a division
-- chosen elsewhere in REAPER is taken over; with another Snap the value is kept here.
local r = reaper
local G = { EXT = "TK Theme Pro Toolbar" }
local ADAPT, FRAME, MEASURE = 43813, 41885, 40725
local function cmd(id) r.Main_OnCommandEx(id, 0, 0) end
local function on(id) return r.GetToggleCommandStateEx(0, id) == 1 end
local function same(a, b) return math.abs(a - b) <= 1e-9 * math.max(1, math.abs(b)) end
local function ext(key, value)
  if not value then return r.GetExtState(G.EXT, key) end
  if value ~= r.GetExtState(G.EXT, key) then r.SetExtState(G.EXT, key, value, true) end
end

-- what it is called, its factor, what comes after the division
G.KINDS = { { "Straight", 1, "" }, { "Triplet", 2 / 3, "T" }, { "Dotted", 3 / 2, "." }, { "Quintuplet", 4 / 5, "Q" }, { "Septuplet", 8 / 7, "S" },
  { "Swing", 1, " Sw" } }
local STRAIGHT, SWING = G.KINDS[1], G.KINDS[6]
-- adaptive: the finest division with at least this many pixels between its lines
G.MODES = { { "Narrow", 10 }, { "Medium", 20 }, { "Wide", 40 } }

-- a grid: div (1/4 = 0.25), swing (0, 1), amount; with its base and kind, when it has them
local function grid(div, swing, amount)
  local g = { div = div, swing = swing, amount = amount }
  if swing == 1 then g.kind, g.base = SWING, div return g end
  for i = 1, #G.KINDS - 1 do
    local base = div / G.KINDS[i][2]
    local e = math.log(base, 2)
    if math.abs(e - math.floor(e + 0.5)) < 1e-6 and base >= 1 / 128 - 1e-9 and base <= 4 + 1e-9 then
      g.kind, g.base = G.KINDS[i], 2 ^ math.floor(e + 0.5)
      break
    end
  end
  return g
end
local function live()                         -- REAPER's
  local _, div, swing, amount = r.GetSetProjectGrid(0, false)
  return grid(div or 0.25, swing or 0, amount or 0)
end
local function put(g)                         -- takes REAPER out of frames, bars and its own adaptive grid
  local lines = on(40145)                     -- REAPER shows hidden grid lines again when a script sets the grid
  r.GetSetProjectGrid(0, true, g.div, g.swing, g.amount)
  if on(40145) ~= lines then cmd(40145) end
  r.UpdateTimeline()
end

-- ---------------------------------------------------------------- another script's adaptive grid
-- FeedTheCat's Adaptive Grid and TK Theme's set the project's grid again at every zoom, in the
-- background. That is Adaptive too, and only one can do it: the one chosen last.

local FTC = { EXT = "FTC.AdaptiveGrid", dir = r.GetResourcePath() .. "/Scripts/FTC Tools/Adaptive grid/" }
FTC.service = FTC.dir .. "Adaptive grid (background service).lua"
function FTC.size() return r.GetExtState(FTC.EXT, "main_mult") end
function FTC.runs() return r.GetExtState(FTC.EXT, "is_service_running") ~= "" end
function FTC.on() return (tonumber(FTC.size()) or 0) ~= 0 and FTC.runs() end
function FTC.set(size)                        -- as its own "Set grid to ..." actions do; "0" = off, the MIDI editor's stays
  r.SetExtState(FTC.EXT, "main_mult", size, true)
  for section, name, of in r.GetExtState(FTC.EXT, "toolbar_entries"):gmatch("(%d+) (%S+) (%-?%d+);") do
    local id = section == "0" and r.NamedCommandLookup("_" .. name) or 0
    if id > 0 then
      r.SetToggleCommandState(0, id, (of == size or of == "1000" and size ~= "0") and 1 or 0)
      r.RefreshToolbar2(0, id)
    end
  end
end
function FTC.start()
  FTC.set(ext("ftc") ~= "" and ext("ftc") or "2")
  if not FTC.runs() then
    local id = r.AddRemoveReaScript(true, 0, FTC.service, true)
    if id ~= 0 then cmd(id) end
    r.AddRemoveReaScript(false, 0, FTC.service, true)
  end
  mode = 1                                    -- (what its script reads: the arrange view)
  pcall(dofile, FTC.dir .. "Adapt grid to zoom level.lua")
  mode = nil
end
local function other() return FTC.on() and "ftc" or r.GetExtState("TK_Theme_Grid", "adaptive") ~= "" and "tk" or nil end
local function other_off()
  if FTC.on() then
    ext("ftc", FTC.size())
    FTC.set("0")
  end
  if r.GetExtState("TK_Theme_Grid", "adaptive") ~= "" then r.DeleteExtState("TK_Theme_Grid", "adaptive", true) end
end

-- ---------------------------------------------------------------- Snap: which grid

function G.mode()
  local name = ext("adaptive")
  for _, m in ipairs(G.MODES) do if m[1] == name then return m end end
end
function G.snap()
  if on(FRAME) then return "Frames" end
  if on(MEASURE) or live().swing == 3 then return "Bar" end
  return (on(ADAPT) or G.mode() or other()) and "Adaptive" or "Quantize"
end

-- ---------------------------------------------------------------- Quantize: the value

local function keep(g) ext("quantize", ("%.12g %d %.6g"):format(g.div, g.swing, g.amount)) end
function G.value()
  if G.snap() == "Quantize" then return live() end
  local div, swing, amount = ext("quantize"):match("^(%S+) (%d) (%S+)$")
  return grid(tonumber(div) or 1 / 16, tonumber(swing) or 0, tonumber(amount) or 0)
end
function G.set(div, swing, amount)
  local g = grid(div, swing, swing == 1 and amount == 0 and 0.5 or amount)
  local is_grid = G.snap() == "Quantize"
  keep(g)
  if is_grid then put(g) else G.watch() end
end
local function base_text(b) return b > 1 and ("%d bars"):format(math.floor(b + 0.5)) or ("1/%d"):format(math.floor(1 / b + 0.5)) end
function G.name()
  local g = G.value()
  if g.base then return base_text(g.base) .. (g.base <= 1 and g.kind[3] or "") end
  local n = 1 / g.div
  return math.abs(n - math.floor(n + 0.5)) < 1e-6 and ("1/%d"):format(math.floor(n + 0.5)) or ("%.3g"):format(g.div)
end
function G.step(by)                           -- finer or coarser, the kind stays
  local g = G.value()
  local to = by > 0 and g.div / 2 or g.div * 2
  if to >= 1 / 256 and to <= 4 then G.set(to, g.swing, g.amount) end
end
function G.swings() return G.value().swing == 1 end
function G.swing()
  local g = G.value()
  G.set(g.div, g.swing == 1 and 0 or 1, g.amount)
end

-- ---------------------------------------------------------------- adaptive: lines that follow the zoom

local last, last_swing, project               -- what it chose itself
local function target(px, kind)
  local a, b = r.GetSet_ArrangeView2(0, false, 0, 0)
  local t = (a + b) / 2
  local qn = r.TimeMap2_timeToQN(0, t)
  local whole = (r.TimeMap2_QNToTime(0, qn + 1) - t) * 4 * r.GetHZoomLevel()
  local d, top = 1 / 128, kind == STRAIGHT and 4 or 1
  while d < top and d * kind[2] * whole < px do d = d * 2 end
  return d * (d > 1 and 1 or kind[2])
end
local function off()
  if ext("adaptive") ~= "" then r.DeleteExtState(G.EXT, "adaptive", true) end
  if on(ADAPT) then cmd(ADAPT) end
  last = nil
end
-- the bar calls this all the time. Another division chosen in REAPER itself: that becomes the
-- Quantize value, and the grid. Swing and triplets come from the value.
function G.watch()
  local here = r.EnumProjects(-1)
  if here ~= project then project, last = here, nil end
  local mode = G.mode()
  if mode then
    local g = live()
    if other() then off()                     -- switched on after ours
    elseif g.swing == 3 or on(FRAME) or on(ADAPT) or last and not same(g.div, last) then off()
    else
      local q = G.value()
      if last and g.swing ~= last_swing then
        q = grid(q.div, g.swing, g.amount)
        keep(q)
      end
      local div = target(mode[2], q.kind or STRAIGHT)
      if not same(g.div, div) or g.swing ~= q.swing or q.swing == 1 and math.abs(g.amount - q.amount) > 1e-6 then put(grid(div, q.swing, q.amount)) end
      last, last_swing = div, q.swing
    end
  end
  if G.snap() == "Quantize" then keep(live()) end
end

-- to: "Bar", "Quantize", "Frames", "Adaptive"; how: "Narrow", "Medium", "Wide", "own" (REAPER's
-- adaptive grid) or "ftc" (FeedTheCat's)
function G.snap_to(to, how)
  local q = G.value()
  keep(q)
  off()
  other_off()
  if on(FRAME) then cmd(FRAME) end
  put(q)                                      -- under bars and frames too: what is left when REAPER turns those off
  if to == "Bar" then cmd(MEASURE) elseif to == "Frames" then cmd(FRAME)
  elseif to == "Adaptive" then
    how = how or ext("density") ~= "" and ext("density") or "Medium"
    if how == "ftc" and not r.file_exists(FTC.service) then how = "Medium" end
    ext("density", how)
    if how == "own" then cmd(ADAPT) elseif how == "ftc" then FTC.start() else
      ext("adaptive", how)
      G.watch()
    end
  end
end

-- ---------------------------------------------------------------- Studio Pro's snap options
-- REAPER keeps them in the project's snap settings (projshowgrid); to change them takes SWS.
local function bits() return r.SNM_GetIntConfigVar and r.SNM_GetIntConfigVar("projshowgrid", 0) or 0 end
local function set_bits(v)
  r.SNM_SetIntConfigVar("projshowgrid", v)
  r.UpdateTimeline()
end
G.OPTIONS = {
  { "Snap to Cursor and Loop", 16 },          -- items to the edit cursor, markers and the time selection
  { "Snap to Events", 128 },                  -- items to nearby items
  { "Snap to Grid", 2 | 4 | 8 },              -- items, the cursor and selections to the grid
  { "Snap Event End", "end" },                -- start and end of items, not only the start
  { "Relative Grid", 41054 },
}
function G.can_options() return r.SNM_SetIntConfigVar ~= nil end
function G.option(o)
  if o[2] == 41054 then return on(41054) end
  local v = bits()
  if o[2] == "end" then return v & 4096 ~= 0 end
  return v & (o[2] & -o[2]) ~= 0               -- the lowest bit says it
end
function G.toggle_option(o)
  if o[2] == 41054 then return cmd(41054) end
  if not G.can_options() then return end
  local v = bits()
  if o[2] == "end" then
    v = v & ~(2048 | 4096) | (v & 4096 ~= 0 and 2048 or 4096)
  elseif G.option(o) then v = v & ~o[2] else v = v | o[2] end
  set_bits(v)
end

-- ---------------------------------------------------------------- menus: rows as the bar's menu() takes them

local function toggle(text, id) return { text, id, on(id) } end

function G.menu()
  local g, rows = G.value(), {}
  for e = 2, -7, -1 do
    local b = 2.0 ^ e
    rows[#rows + 1] = { base_text(b), function()
      local kind = b <= 1 and g.kind or STRAIGHT
      G.set(b * kind[2], kind == SWING and 1 or 0, g.amount)
    end, g.base == b }
  end
  rows[#rows + 1] = false
  for _, k in ipairs(G.KINDS) do
    rows[#rows + 1] = { k[1], function()
      G.set(math.min(g.base or g.div, k == STRAIGHT and 4 or 1) * k[2], k == SWING and 1 or 0, g.amount)
    end, g.kind == k }
  end
  local amounts = {}
  for v = 10, 100, 10 do
    amounts[#amounts + 1] = { v .. " %", function() G.set(math.min(1, g.base or g.div), 1, v / 100) end, g.swing == 1 and math.abs(g.amount * 100 - v) < 0.5 }
  end
  rows[#rows + 1] = { "Swing amount", sub = amounts }
  return rows
end

function G.snap_menu()
  local now, mode = G.snap(), G.mode()
  local rows = { toggle("Snap", 1157), false }
  for _, v in ipairs({ { "Adaptive", "Adaptive: lines that follow the zoom" }, { "Bar", "Bar" }, { "Quantize", "Quantize: " .. G.name() }, { "Frames", "Frames" } }) do
    rows[#rows + 1] = { v[2], function() if G.snap() ~= v[1] then G.snap_to(v[1]) end end, now == v[1] }
  end
  local how = {}
  for _, m in ipairs(G.MODES) do how[#how + 1] = { m[1], function() G.snap_to("Adaptive", m[1]) end, mode == m } end
  how[#how + 1] = false
  how[#how + 1] = { "REAPER's own adaptive grid", function() G.snap_to("Adaptive", "own") end, on(ADAPT) }
  local by = other()
  if by == "ftc" or r.file_exists(FTC.service) then how[#how + 1] = { "FeedTheCat's Adaptive Grid", function() G.snap_to("Adaptive", "ftc") end, by == "ftc" } end
  if by == "tk" then how[#how + 1] = { "TK Theme's adaptive grid", nil, true, true } end
  rows[#rows + 1] = { "Adaptive lines", sub = how }
  rows[#rows + 1] = false
  local can = G.can_options()
  for _, o in ipairs(G.OPTIONS) do
    local sws = o[2] ~= 41054 and not can
    rows[#rows + 1] = { o[1] .. (sws and " (needs SWS)" or ""), function() G.toggle_option(o) end, G.option(o), sws }
  end
  rows[#rows + 1] = false
  rows[#rows + 1] = toggle("Show grid lines", 40145)
  rows[#rows + 1] = toggle("Same grid in the MIDI editor", 42010)
  rows[#rows + 1] = { "Snap and grid settings...", 40071 }
  return rows
end
return G
