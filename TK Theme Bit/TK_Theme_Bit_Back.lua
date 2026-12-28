-- TK Theme Bit - back to normal REAPER (library for Settings > Window > Another theme).
--
-- A theme that is no longer loaded leaves nothing behind, but what Bit's settings and windows
-- switched on in REAPER stays on. This lists what is still on and switches it off. What you set
-- in REAPER yourself is left alone: of each REAPER option it is noted what it was before Bit
-- changed it, and what Bit made of it. Changed again since, somewhere else, it is yours.

local r = reaper
local EXT = "TK Theme Bit"
local MARKS = { "-- TK Theme Bit: launcher repair", "TK Theme Bit: Bitwig shortcuts" }
-- Bit's own windows: each is lit in REAPER's action list while open, and closes when run again
local WINDOWS = { "Launcher", "Devices_Panel", "Inspector", "Clip_Edit", "Grid", "Studio", "Groove_Popup", "Key_Popup" }
local B = {}

local function read(p)
  local f = io.open(p, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

---------------------------------------------------------------- Bit's lines in Scripts/__startup.lua
local function start_path() return r.GetResourcePath() .. "/Scripts/__startup.lua" end
local function without(s)
  local out = {}
  for l in s:gmatch("[^\n]*\n?") do
    local ours = false
    for _, m in ipairs(MARKS) do ours = ours or l:find(m, 1, true) ~= nil end
    if not ours then out[#out + 1] = l end
  end
  return table.concat(out)
end
local function start_on()
  local s = read(start_path())
  return s ~= nil and without(s) ~= s
end
-- every other line stays as it is; the new text is written beside it and read back first
local function start_off()
  local path = start_path()
  local old = read(path)
  if not old then return end
  local new = without(old)
  if new == old then return end
  if load(old) and not load(new) then return end
  local tmp = path .. ".tkbit"
  local f = io.open(tmp, "wb")
  if not f then return end
  f:write(new)
  f:close()
  if read(tmp) == new then
    f = io.open(path, "wb")
    if f then f:write(new) f:close() end
    if read(path) ~= new then return end                     -- the good copy stays beside it
  end
  os.remove(tmp)
end

---------------------------------------------------------------- the list
-- e: opts = { { key, label, get, set } } (get gives a text, or nil when REAPER hasn't got it),
--    command(file) = a script's command id, keys = TK_Theme_Bit_Keys.lua or nil,
--    parts = { { label, is, off } } for what the settings window itself knows how to undo
function B.new(e)
  local M = {}

  local function noted(o)
    local s = r.GetExtState(EXT, "was_" .. o.key)
    return s:match("^(.-)|(.*)$")
  end
  -- to be called around each change Bit makes: M.change("labels", function() ... end)
  function M.change(key, change)
    for _, o in ipairs(e.opts) do
      if o.key == key then
        local now = o.get()
        local was, made = noted(o)
        if not was or made ~= now then was = now end         -- (else: Bit's own earlier change)
        change()
        made = o.get()
        if was and made and was ~= made then r.SetExtState(EXT, "was_" .. key, was .. "|" .. made, true)
        else r.DeleteExtState(EXT, "was_" .. key, true) end
        return
      end
    end
    change()
  end

  local function open_windows()
    local t = {}
    for _, w in ipairs(WINDOWS) do
      local c = e.command("TK_Theme_Bit_" .. w .. ".lua")
      if c and r.GetToggleCommandState(c) == 1 then t[#t + 1] = c end
    end
    return t
  end

  local PARTS = {
    { label = "Bit's own windows that are open", is = function() return #open_windows() > 0 end,
      off = function() for _, c in ipairs(open_windows()) do r.Main_OnCommand(c, 0) end end },
    { label = "Bitwig shortcuts (the keys stay in their list)",
      is = function() return e.keys ~= nil and e.keys.installed() and e.keys.active() end,
      off = function() e.keys.set_on(false) end },
  }
  for _, o in ipairs(e.opts) do
    PARTS[#PARTS + 1] = { label = o.label,
      is = function() local was, made = noted(o) return was ~= nil and made == o.get() end,
      off = function() o.set((noted(o))) r.DeleteExtState(EXT, "was_" .. o.key, true) end }
  end
  for _, p in ipairs(e.parts) do PARTS[#PARTS + 1] = p end
  PARTS[#PARTS + 1] = { label = "Bit's lines in Scripts/__startup.lua (launcher repair, shortcuts)", is = start_on,
    off = function()
      start_off()
      -- "no" to the launcher's question (its Q menu changes that); also stops the one running now
      r.SetExtState(EXT, "launcher_repair", "0", true)
    end }

  function M.list()
    local t = {}
    for _, p in ipairs(PARTS) do if p.is() then t[#t + 1] = p.label end end
    return t
  end

  -- done(left): the labels of what is still on afterwards. Windows close in their own time
  function M.run(done)
    for _, p in ipairs(PARTS) do if p.is() then p.off() end end
    r.SetExtState(EXT, "view_watch", "off", false)           -- the view keys' loop (TK_Theme_Bit_View.lua)
    local from = r.time_precise()
    local function look()
      local t = r.time_precise() - from
      if t < 0.5 or (t < 5 and #open_windows() > 0) then return r.defer(look) end
      done(M.list())
    end
    r.defer(look)
  end
  return M
end

return B
