-- @noindex
-- The user's own buttons in TK Theme Pro's tool bar: which there are (kept in REAPER's ExtState),
-- their actions, and the pictures of REAPER's toolbar icons. The bar (TK_Theme_Pro_Toolbar.lua)
-- shows them in a box of their own, the window (TK_Theme_Pro_Button.lua) changes one.
local r = reaper
local O = { EXT = "TK Theme Pro Toolbar", MOST = 30, list = {} }
O.DIR = r.GetResourcePath():gsub("\\", "/") .. "/Data/toolbar_icons/"

-- ---------------------------------------------------------------- the buttons

-- One key each, own1, own2...: action, text and icon, with a % code for what an ini file can't have.
-- The action of a script is kept by its name (_RS...), which stays the same; a number does not.
local function pack(s) return (tostring(s or ""):gsub("[%%%c|\"'`]", function(c) return ("%%%02X"):format(c:byte()) end)) end
local function unpack_(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end

function O.load()
  O.rev = r.GetExtState(O.EXT, "own_rev")
  O.list = {}
  for i = 1, tonumber(r.GetExtState(O.EXT, "own")) or 0 do
    local act, text, icon = r.GetExtState(O.EXT, "own" .. i):match("^([^|]*)|([^|]*)|([^|]*)$")
    if act then O.list[#O.list + 1] = { act = unpack_(act), text = unpack_(text), icon = unpack_(icon) } end
  end
  return O.list
end
function O.save()                             -- own_rev: the bar and the window see that something changed
  local before = tonumber(r.GetExtState(O.EXT, "own")) or 0
  for i, b in ipairs(O.list) do
    r.SetExtState(O.EXT, "own" .. i, pack(b.act) .. "|" .. pack(b.text) .. "|" .. pack(b.icon), true)
  end
  for i = #O.list + 1, before do r.DeleteExtState(O.EXT, "own" .. i, true) end
  r.SetExtState(O.EXT, "own", tostring(#O.list), true)
  O.rev = tostring(r.time_precise())
  r.SetExtState(O.EXT, "own_rev", O.rev, false)
end
function O.changed() return r.GetExtState(O.EXT, "own_rev") ~= O.rev end

-- ---------------------------------------------------------------- actions

function O.name_of(id)                        -- an action as it is kept
  local name = r.ReverseNamedCommandLookup(id)
  return name and "_" .. name or tostring(math.floor(id))
end
function O.id(b)                              -- 0: it isn't there any more
  if not b.id or b.id_of ~= b.act then
    b.id_of, b.id = b.act, b.act:sub(1, 1) == "_" and r.NamedCommandLookup(b.act) or tonumber(b.act) or 0
  end
  return b.id
end
function O.title(b)                           -- as in the action list
  local id = O.id(b)
  local text = id ~= 0 and r.kbd_getTextFromCmd(id, r.SectionFromUniqueID(0)) or ""
  return text ~= "" and text or nil
end
function O.on(b) local id = O.id(b) return id ~= 0 and r.GetToggleCommandStateEx(0, id) == 1 end
function O.run(b) local id = O.id(b) if id ~= 0 then r.Main_OnCommandEx(id, 0, 0) end end
-- a short text for a new button: the action's name without what they all start with
function O.short(title)
  local s = (title or ""):gsub("^Script: ", ""):gsub("^Custom: ", ""):gsub("%.%a+$", ""):gsub("_", " ")
  return (s:gsub("^[%w%s/]-: ", ""):gsub("%s*%b()%s*$", ""))
end
function O.add(id)
  local b = { act = O.name_of(id), icon = "" }
  b.text = O.short(O.title(b))
  if b.text == "" then b.text = "Button" end
  O.list[#O.list + 1] = b
  O.save()
  return #O.list
end
function O.move(i, by)
  local to = i + by
  if not O.list[i] or not O.list[to] then return i end
  O.list[i], O.list[to] = O.list[to], O.list[i]
  O.save()
  return to
end
function O.remove(i) table.remove(O.list, i) O.save() end

-- Picking an action in REAPER's action list: ask(now) opens it, answer() in every loop gives the id
local asking
function O.ask(id)
  if not r.PromptForAction then return false end
  if asking then r.PromptForAction(-1, 0, 0) end
  r.PromptForAction(1, id or 0, 0)
  asking = true
  return true
end
function O.answer()
  if not asking then return nil end
  local id = r.PromptForAction(0, 0, 0)
  if id == 0 then return nil end
  r.PromptForAction(-1, 0, 0)
  asking = nil
  return id > 0 and id or nil
end
function O.stop() if asking then r.PromptForAction(-1, 0, 0) asking = nil end end

-- ---------------------------------------------------------------- REAPER's toolbar icons

-- The file for this scale; they are three pictures side by side: as it is, under the mouse, on
function O.file(icon, scale)
  for _, d in ipairs(scale > 1.5 and { "200/", "150/", "" } or scale > 1 and { "150/", "200/", "" } or { "" }) do
    if r.file_exists(O.DIR .. d .. icon) then return O.DIR .. d .. icon end
  end
end
function O.parts(w, h) return w >= 2.4 * h and 3 or 1 end

-- For the bar: the icons in gfx images from 20 on. light: a white or grey icon is turned over to
-- dark, or it could not be seen on a light box; one with colours or a face of its own stays.
local SLOT, slots, taken = 20, {}, 0
function O.forget() slots, taken = {}, 0 end
function O.image(icon, scale, light)
  if icon == "" then return nil end
  local key = icon .. (light and "|l" or "")
  local s = slots[key]
  if s == nil then
    local file = O.file(icon, scale)
    s = false
    if file and gfx.loadimg(SLOT + taken, file) >= 0 then
      local n = SLOT + taken
      local w, h = gfx.getimgdim(n)
      if w > 0 and h > 0 then
        local parts = O.parts(w, h)
        s = { n = n, w = w // parts, h = h, parts = parts }
        taken = taken + 1
        if light then O.darken(s, w) end
      end
    end
    slots[key] = s
  end
  return s or nil
end
function O.darken(s, w)                       -- drawn on black and on white: what differs is how much it lets through
  local was, rr, gg, bb, a, mode = gfx.dest, gfx.r, gfx.g, gfx.b, gfx.a, gfx.mode
  local n, light, colour = 0, 0, 0
  local T1 = SLOT - 1
  gfx.setimgdim(T1, 2 * s.w, s.h)
  gfx.dest, gfx.a, gfx.mode = T1, 1, 0
  gfx.set(0, 0, 0, 1) gfx.rect(0, 0, s.w, s.h)
  gfx.set(1, 1, 1, 1) gfx.rect(s.w, 0, s.w, s.h)
  gfx.blit(s.n, 1, 0, 0, 0, s.w, s.h, 0, 0, s.w, s.h)
  gfx.blit(s.n, 1, 0, 0, 0, s.w, s.h, s.w, 0, s.w, s.h)
  for y = 0, s.h - 1, 2 do for x = 0, s.w - 1, 2 do
    gfx.x, gfx.y = x, y
    local r0, g0, b0 = gfx.getpixel()
    gfx.x = x + s.w
    local r1 = gfx.getpixel()
    if r1 - r0 < 0.4 then                     -- it covers here
      n = n + 1
      light = light + (r0 + g0 + b0) / 3
      colour = colour + math.max(r0, g0, b0) - math.min(r0, g0, b0)
    end
  end end
  local all = math.ceil(s.w / 2) * math.ceil(s.h / 2)
  if n > 0 and n < 0.7 * all and light / n > 0.4 and colour / n < 0.12 then
    local add = 0.25 + 0.6 * light / n        -- on average a dark grey, and what was lighter darker
    gfx.dest = s.n
    gfx.muladdrect(0, 0, w, s.h, -0.6, -0.6, -0.6, 1, add, add, add, 0)
    s.dark = true
  end
  gfx.dest, gfx.r, gfx.g, gfx.b, gfx.a, gfx.mode = was, rr, gg, bb, a, mode
end

O.load()
return O
