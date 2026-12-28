-- @noindex
-- TK Theme Pro: the arrangement as Studio Pro shows it. REAPER's own options (names in the items, the
-- buttons on them, the units of the ruler, the master on the right) and the two strips at the track
-- list (TK_Theme_Pro_Strips.lua). Used by the settings window and by the strips' own menu.
-- A.all() writes down how it was (ExtState, key "before"), A.back() puts that back.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local PAL = dofile(HERE .. "../TK_Theme_Pro_Palette.lua")
local A = {}
A.EXT = "TK Theme Pro Strips"
A.CAN = r.JS_Composite ~= nil and r.JS_WindowMessage_Intercept ~= nil     -- the strips need js_ReaScriptAPI

local ABOVE, MASTER = 40258, 40389            -- item labels above the items (on) or in them; master track on the right
local BARS, NONE = 41916, 42360               -- Measures.Beats (minimal); no second unit
local FIRST = { 40365, 40367, 40368, 40369, 40370, 41916, 41973, 43204, 43205 }      -- time units of the ruler
local SECOND = { 42360, 42361, 42362, 42363, 42364, 42365, 43705 }
A.SECONDS = 43705                             -- Minutes:Seconds (minimal) as the second unit

local function on(id) return r.GetToggleCommandStateEx(0, id) == 1 end
local function set(id, yes) if on(id) ~= yes then r.Main_OnCommandEx(id, 0, 0) end end
local function which(list) for _, id in ipairs(list) do if on(id) then return id end end end
local function get(key) return r.GetExtState(A.EXT, key) end
local function put(key, v) r.SetExtState(A.EXT, key, tostring(v), true) end

-- How each option was before it was changed here, whoever switches it (the settings, the strips' menu or
-- all at once), so that A.undo() can put it back. What REAPER keeps with a project is written down in that
-- project: another one was never changed.
local PROJECT = { bars = true, master = true }
local function was(name)
  if PROJECT[name] then return (select(2, r.GetProjExtState(0, A.EXT, "was_" .. name))) or "" end
  return get("was_" .. name)
end
local function keep(name, v)
  if PROJECT[name] then r.SetProjExtState(0, A.EXT, "was_" .. name, v)
  elseif v == "" then r.DeleteExtState(A.EXT, "was_" .. name, true)
  else put("was_" .. name, v) end
end
local function note(name, now, yes)
  if now == yes then return end
  local w = was(name)
  if w == "" then keep(name, now and "1" or "0") elseif w == (yes and "1" or "0") then keep(name, "") end
end

-- the names inside the items
function A.names() return not on(ABOVE) end
function A.set_names(yes) note("names", A.names(), yes) set(ABOVE, not yes) end

-- the buttons on the items: one number in REAPER's settings, 0 = none of them
local function icons() return math.floor(tonumber((select(2, r.get_config_var_string("itemicons")))) or 0) end
local function set_icons(n)
  if r.set_config_var_string then r.set_config_var_string("itemicons", tostring(n), 1)
  elseif r.SNM_SetIntConfigVar then r.SNM_SetIntConfigVar("itemicons", n) end
  r.UpdateArrange()
end
A.can_buttons = r.set_config_var_string ~= nil or r.SNM_SetIntConfigVar ~= nil
function A.buttons() return icons() ~= 0 end
function A.set_buttons(yes)
  if yes == A.buttons() then return end
  note("buttons", not yes, yes)
  if yes then set_icons(tonumber(get("icons")) or 16765) else put("icons", icons()) set_icons(0) end
end

-- only the bar numbers in the ruler; REAPER keeps this with the project
function A.bars() return on(BARS) and on(NONE) end
function A.set_bars(yes)
  if yes == A.bars() then return end
  note("bars", not yes, yes)
  if yes then
    put("units", (which(FIRST) or 40367) .. " " .. (which(SECOND) or 42361))
    r.Main_OnCommandEx(BARS, 0, 0) r.Main_OnCommandEx(NONE, 0, 0)
  else
    local a, b = get("units"):match("(%d+) (%d+)")
    r.Main_OnCommandEx(tonumber(a) or 40367, 0, 0) r.Main_OnCommandEx(tonumber(b) or 42361, 0, 0)
  end
end

function A.master() return on(MASTER) end
function A.set_master(yes) note("master", A.master(), yes) set(MASTER, yes) end

-- the strips: which = "head" (above the track list) or "foot" (below it)
function A.strip(which) return A.CAN and get(which) == "1" end
function A.running() return (tonumber(get("alive")) or -9) > r.time_precise() - 1.5 end
function A.set_strip(which, yes)              -- false and why when it can't start with REAPER
  if not A.CAN or yes == A.strip(which) then return true end
  put(which, yes and "1" or "0")
  local any = A.strip("head") or A.strip("foot")
  local ok, why = true, nil
  if any ~= PAL.at_start("strips") then ok, why = PAL.set_at_start(any, "strips") end
  if any and not A.running() then
    local id = r.AddRemoveReaScript(true, 0, HERE .. "../TK_Theme_Pro_Strips.lua", true)
    if id ~= 0 then r.Main_OnCommand(id, 0) end
  end
  return ok, why
end

-- all of it, and back
local PARTS = { { "names", A.names, A.set_names, true }, { "buttons", A.buttons, A.set_buttons, false }, { "bars", A.bars, A.set_bars, true },
  { "master", A.master, A.set_master, true }, { "head", function() return A.strip("head") end, function(v) return A.set_strip("head", v) end, true },
  { "foot", function() return A.strip("foot") end, function(v) return A.set_strip("foot", v) end, true } }
function A.is_all()
  for _, p in ipairs(PARTS) do
    if p[2]() ~= p[4] and (A.CAN or p[1] ~= "head" and p[1] ~= "foot") and (A.can_buttons or p[1] ~= "buttons") then return false end
  end
  return true
end
function A.kept() return get("before") ~= "" end
local function each(want)
  local fine, reason = true, nil
  for _, p in ipairs(PARTS) do
    local v = want(p)
    if v ~= nil then
      local ok, why = p[3](v)
      if ok == false then fine, reason = false, why end
    end
  end
  return fine, reason
end
function A.all()
  if not A.kept() then                        -- once: a second time would write down Studio Pro's
    local t = {}
    for _, p in ipairs(PARTS) do t[#t + 1] = p[1] .. "=" .. (p[2]() and 1 or 0) end
    put("before", table.concat(t, " "))
  end
  return each(function(p) return p[4] end)
end
function A.back()
  local t = {}
  for k, v in get("before"):gmatch("(%w+)=(%d)") do t[k] = v == "1" end
  r.DeleteExtState(A.EXT, "before", true)
  return each(function(p) return t[p[1]] end)
end

-- Back to normal REAPER (tools/back.lua): the strips off, and every option that was changed here as it was.
-- One changed before these notes were kept: from what Set wrote down, if it is still as Set made it
local function first(p)
  local w = was(p[1])
  if w ~= "" then return w == "1" end
  local s = get("before"):match("%f[%w]" .. p[1] .. "=(%d)")
  if s and p[2]() == p[4] then return s == "1" end
end
local function strip_of(p) return p[1] == "head" or p[1] == "foot" end
function A.changed()
  if PAL.at_start("strips") then return true end
  for _, p in ipairs(PARTS) do
    if strip_of(p) then if p[2]() then return true end
    else
      local w = first(p)
      if w ~= nil and w ~= p[2]() then return true end
    end
  end
  return false
end
function A.undo()
  local fine, reason = true, nil
  for _, p in ipairs(PARTS) do
    local w = false
    if not strip_of(p) then w = first(p) end
    if w ~= nil then
      local ok, why = p[3](w)
      if ok == false then fine, reason = false, why end
    end
    if not strip_of(p) then keep(p[1], "") end
  end
  if PAL.at_start("strips") then
    local ok, why = PAL.set_at_start(false, "strips")
    if not ok then fine, reason = false, why end
  end
  r.DeleteExtState(A.EXT, "before", true)
  return fine, reason
end

return A
