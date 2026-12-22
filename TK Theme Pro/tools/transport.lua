-- @noindex
-- TK Theme Pro: actions of the user's choice in the transport. Behind the theme's own keys (all but the
-- gear), and three buttons of their own with an icon of the theme. A theme can only put a fixed action
-- on a key, so a key with another action runs a small script (TK_Theme_Pro_Key_<name>.lua) that looks up
-- here which one it is. Kept in REAPER's ExtState; the theme parameters proOwn (a bit per key) and
-- proOwnA, B, C (the icon of each button, 0 = none) tell the theme. Set in TK Theme Pro's settings.
local r = reaper
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local O = dofile(HERE .. "own.lua")                    -- actions: their names, on or off, picking one
local SET = dofile(HERE .. "transport_keys.lua")
local X = { EXT = "TK Theme Pro Transport", KEYS = SET.keys, LIT = SET.lit, ICONS = SET.icons, MOST = SET.most, O = O }
local ICON = { "proOwnA", "proOwnB", "proOwnC" }

local kept = {}                                        -- { act = } per key, so own.lua finds each action only once
function X.get(name)                                   -- the action behind a key, nil: the theme's own
  local act = r.GetExtState(X.EXT, name)
  if act == "" then kept[name] = nil return nil end
  if not kept[name] or kept[name].act ~= act then kept[name] = { act = act } end
  return kept[name]
end
function X.icon(i) return math.max(1, math.min(#X.ICONS, tonumber(r.GetExtState(X.EXT, "icon" .. i)) or 1)) end
function X.count()
  local n = 0
  while n < X.MOST and X.get("Own" .. n + 1) do n = n + 1 end
  return n
end

-- ---------------------------------------------------------------- the theme

local function param(name)
  for i = 0, 300 do
    local n, _, value = r.ThemeLayout_GetParameter(i)
    if not n then return nil end
    if n == name then return i, value end
  end
end
function X.can() return param("proOwn") ~= nil end      -- (a theme of before this has no place for it)
function X.sync()                                       -- the theme shows what is kept here
  local want = { proOwn = 0 }
  for i, k in ipairs(X.KEYS) do if X.get(k[1]) then want.proOwn = want.proOwn | 1 << (i - 1) end end
  local n = X.count()
  for i, p in ipairs(ICON) do want[p] = i <= n and X.icon(i) or 0 end
  local changed
  for name, v in pairs(want) do
    local i, old = param(name)
    if i and math.floor(old) ~= v then r.ThemeLayout_SetParameter(i, v, true) changed = true end
  end
  if changed then r.ThemeLayout_RefreshAll() end
  return changed
end

-- ---------------------------------------------------------------- choosing

local function script(name) return HERE .. "TK_Theme_Pro_Key_" .. name .. ".lua" end
local function keep(name, act) if act then r.SetExtState(X.EXT, name, act, true) else r.DeleteExtState(X.EXT, name, true) end end
-- id: an action of REAPER's main section, nil: the key's own again. false and why not
function X.set(name, id)
  if id then
    if (r.kbd_getTextFromCmd(id, r.SectionFromUniqueID(0)) or ""):find("TK_Theme_Pro_Key_", 1, true) then
      return false, "That is one of the transport's own key scripts: it would only call itself."
    end
    if r.AddRemoveReaScript(true, 0, script(name), true) == 0 then return false, "The script behind this key could not be added to the action list." end
    keep(name, O.name_of(id))
  else keep(name) end
  X.sync()
  return true
end
function X.add(id)
  local n = X.count() + 1
  if n > X.MOST then return false, "There is room for " .. X.MOST .. " buttons." end
  local k, used = 1, {}
  for i = 1, n - 1 do used[X.icon(i)] = true end
  while used[k] do k = k + 1 end                      -- an icon the others don't have
  keep("icon" .. n, tostring(k))
  return X.set("Own" .. n, id)
end
function X.set_icon(i, k) keep("icon" .. i, tostring(k)) X.sync() end
function X.remove(i)                                    -- the ones after it move up
  for j = i, X.MOST do
    local b = X.get("Own" .. j + 1)
    keep("Own" .. j, b and b.act)
    keep("icon" .. j, b and tostring(X.icon(j + 1)))
  end
  X.sync()
end
function X.reset() for _, k in ipairs(X.KEYS) do keep(k[1]) end X.sync() end      -- the keys, not the buttons

-- ---------------------------------------------------------------- pressing

function X.press(name)
  local b = X.get(name)
  if not b then return end
  if O.id(b) == 0 then
    r.ShowMessageBox("The action behind this key is not in REAPER any more.\n\nChoose another one in TK Theme Pro's settings, Transport.", "TK Theme Pro", 0)
    return
  end
  O.run(b)
end

return X
