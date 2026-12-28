-- @description TK Theme Pro - settings
-- @author TouristKiller
-- @version 0.6.1
-- TK Theme Pro's settings: the switches the theme itself has (WALTER parameters), other background
-- colours (tools/look.lua), and its colours for the other TK scripts (TK_Theme_Pro_Palette.lua).
-- The theme works without it.
local r = reaper
local TITLE = "TK Theme Pro"
if not r.ImGui_CreateContext then
  r.ShowMessageBox("This window needs ReaImGui (install it through ReaPack).", TITLE, 0)
  return
end
-- run again (the gear in the transport) while it is open: closes it; 4 / 8: shown as on / off
if r.set_action_options then
  r.set_action_options(1 | 4)
  r.atexit(function() r.set_action_options(8) end)
end
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local PAL = dofile(HERE .. "TK_Theme_Pro_Palette.lua")
PAL.renew_start()
local LOOK = dofile(HERE .. "tools/look.lua")

-- the window's own colours; the greys follow the sliders of Appearance while you drag them
local PLAIN = { bg = 0x202224FF, card = 0x292C2FFF, line = 0x0E0F10FF, groove = 0x000000FF, fill = 0x757D86FF,
  key = 0x3B3E41FF, key_hot = 0x4A4D51FF, ink = 0xFFFFFFFF, text = 0xCBCFD3FF, dim = 0xA5A9B0FF,
  blue = 0x005EB5FF, accent = 0x319CFEFF, bad = 0xFF5A5AFF }
local C = {}
local look = LOOK.get()                           -- the sliders of Appearance
local function dress()
  local map = LOOK.mapper(look, "background")
  for k, c in pairs(PLAIN) do C[k] = LOOK.hex(map, c >> 8) << 8 | c & 255 end
  C.white = 0xFFFFFFFF                             -- on blue
end
dress()
local W, PAD, ROW, CTRL = 440, 14, 34, 190

local ctx = r.ImGui_CreateContext(TITLE .. " settings")
-- PushFont takes a size since ReaImGui 0.10
local _, _, version = r.ImGui_GetVersion()
local major, minor = (version or ""):match("(%d+)%.(%d+)")
local sized = (tonumber(major) or 0) > 0 or (tonumber(minor) or 0) >= 10
local fonts = {}
local function font(size, bold)
  local k = size .. (bold and "b" or "")
  if not fonts[k] then
    local flag = bold and r.ImGui_FontFlags_Bold and r.ImGui_FontFlags_Bold() or 0
    if sized then fonts[k] = r.ImGui_CreateFont("Arial", flag) else fonts[k] = r.ImGui_CreateFont("Arial", size, flag) end
    r.ImGui_Attach(ctx, fonts[k])
  end
  return fonts[k]
end
for _, f in ipairs({ { 13 }, { 12 }, { 18, true }, { 12, true } }) do font(f[1], f[2]) end
local function with(size, bold, go)
  if sized then r.ImGui_PushFont(ctx, font(size, bold), size) else r.ImGui_PushFont(ctx, font(size, bold)) end
  go()
  r.ImGui_PopFont(ctx)
end

-- ---------------------------------------------------------------- the theme's parameters

local P = {}
local function read_params()
  P = {}
  for i = 0, 200 do
    local name, _, value, def, min, max = r.ThemeLayout_GetParameter(i)
    if not name then break end
    P[name] = { idx = i, value = value, def = def, min = min, max = max }
  end
end
local function set_param(name, value, keep)
  local p = P[name]
  if not p then return end
  value = math.floor(math.max(p.min, math.min(p.max, value)) + 0.5)
  if value == p.value and not keep then return end
  p.value = value
  r.ThemeLayout_SetParameter(p.idx, value, keep)
  r.ThemeLayout_RefreshAll()
end

-- ---------------------------------------------------------------- controls

local function tip(text)
  if text and r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, text) end
end

local function card(label, rows)
  r.ImGui_Dummy(ctx, 1, 4)
  with(12, true, function() r.ImGui_TextColored(ctx, C.dim, label) end)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + W - 2 * PAD, y + #rows * ROW, C.card, 6)
  for i, row in ipairs(rows) do
    local ry = y + (i - 1) * ROW
    if i > 1 then r.ImGui_DrawList_AddLine(dl, x, ry, x + W - 2 * PAD, ry, C.line, 1) end
    r.ImGui_DrawList_AddText(dl, x + 12, ry + (ROW - 13) / 2, C.text, row.label)
    row.draw(dl, x + W - 2 * PAD - 12, ry, row)
  end
  r.ImGui_SetCursorScreenPos(ctx, x, y + #rows * ROW)
  r.ImGui_Dummy(ctx, 1, 4)
end

local drag
local function slider(name, unit, about, per)        -- per: steps of the parameter in one unit
  per = per or 1
  return function(dl, right, y, row)
    local p = P[name]
    if not p then return end
    local x, w, span = right - CTRL, CTRL - 50, math.max(1, p.max - p.min)
    r.ImGui_SetCursorScreenPos(ctx, x - 6, y + 4)
    r.ImGui_InvisibleButton(ctx, name, w + 12, ROW - 8)
    local hot = r.ImGui_IsItemHovered(ctx)
    if r.ImGui_IsItemActive(ctx) and drag ~= "reset" then
      drag = name
      set_param(name, p.min + (r.ImGui_GetMousePos(ctx) - x) / w * span, false)
    elseif drag == name then
      drag = nil
      set_param(name, p.value, true)
    end
    if hot and r.ImGui_IsMouseDoubleClicked(ctx, 0) then drag = "reset" set_param(name, p.def, true) end
    if drag == "reset" and not r.ImGui_IsMouseDown(ctx, 0) then drag = nil end
    tip(about .. "\nDouble-click: back to " .. math.floor(p.def / per) .. unit)
    local cy, pos = y + ROW / 2, x + w * (p.value - p.min) / span
    r.ImGui_DrawList_AddRectFilled(dl, x, cy - 3, x + w, cy + 3, C.groove, 3)
    if pos > x + 2 then r.ImGui_DrawList_AddRectFilled(dl, x + 1, cy - 2, pos, cy + 2, C.fill, 2) end
    r.ImGui_DrawList_AddCircleFilled(dl, pos, cy, (hot or drag == name) and 6 or 5, C.ink)
    local text = math.floor(p.value / per + 0.5) .. unit
    r.ImGui_DrawList_AddText(dl, right - r.ImGui_CalcTextSize(ctx, text), y + (ROW - 13) / 2, C.ink, text)
  end
end

local function switch(id, get, set, about)
  return function(dl, right, y)
    local on, x, cy = get(), right - 36, y + ROW / 2
    r.ImGui_SetCursorScreenPos(ctx, x, cy - 10)
    if r.ImGui_InvisibleButton(ctx, id, 36, 20) then set(not on) on = get() end
    local hot = r.ImGui_IsItemHovered(ctx)
    tip(about)
    r.ImGui_DrawList_AddRectFilled(dl, x, cy - 9, x + 36, cy + 9, on and C.blue or hot and C.key_hot or C.key, 9)
    r.ImGui_DrawList_AddCircleFilled(dl, on and x + 27 or x + 9, cy, 6, on and C.white or C.dim)
  end
end

local function param_switch(name, about)
  return switch(name, function() return P[name] and P[name].value > 0 end,
    function(on) set_param(name, on and 1 or 0, true) end, about)
end

local function button(label, w)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local hit = r.ImGui_InvisibleButton(ctx, label, w, 26)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 26, r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 4)
  r.ImGui_DrawList_AddText(dl, x + (w - r.ImGui_CalcTextSize(ctx, label)) / 2, y + 6, C.text, label)
  return hit
end

-- ---------------------------------------------------------------- appearance

local next_read = 0                               -- when the theme's parameters are read again
local msg                                         -- a line at the bottom: { text, colour }
local later                                       -- REAPER's own little windows: outside the drawing
local apply_at                                    -- when the theme gets the sliders' colours
local function changed(wait) dress() apply_at = r.time_precise() + (wait or 0.35) end    -- time for a double-click

local function hue_colour(h)
  h = h % 360 / 60
  local x = 1 - math.abs(h % 2 - 1)
  local t = ({ { 1, x, 0 }, { x, 1, 0 }, { 0, 1, x }, { 0, x, 1 }, { x, 0, 1 }, { 1, 0, x } })[math.floor(h) + 1]
  local v = function(a) return math.floor((0.06 + 0.86 * a) * 255) end
  return v(t[1]) << 24 | v(t[2]) << 16 | v(t[3]) << 8 | 255
end

local function look_slider(k, label, about)
  return { label = label, draw = function(dl, right, y)
    local lo, hi = LOOK.range(k)
    local def = LOOK.DEFAULT[k] or 0
    local box = 48
    local x, w = right - 310, 310 - box - 10
    local cy = y + ROW / 2
    r.ImGui_SetCursorScreenPos(ctx, x - 4, y + 5)
    r.ImGui_InvisibleButton(ctx, k, w + 8, ROW - 10)
    local hot, held = r.ImGui_IsItemHovered(ctx), r.ImGui_IsItemActive(ctx)
    if hot and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
      drag = "reset"
      look[k] = def
      changed()
    elseif held and drag ~= "reset" then
      local v = math.floor(lo + (r.ImGui_GetMousePos(ctx) - x) / w * (hi - lo) + 0.5)
      v = math.max(lo, math.min(hi, v))
      if lo < 0 and math.abs(v) < 2 then v = 0 end                    -- the middle is easy to find
      if drag ~= k then drag = k end
      if v ~= look[k] then look[k] = v dress() end
    elseif drag == k then
      drag = nil
      changed()
    end
    if drag == "reset" and not r.ImGui_IsMouseDown(ctx, 0) then drag = nil end
    local wheel = hot and r.ImGui_GetMouseWheel(ctx) or 0
    if wheel ~= 0 then
      look[k] = math.max(lo, math.min(hi, look[k] + (wheel > 0 and 1 or -1)))
      changed(0.6)
    end
    tip(about .. "\nMouse wheel: one step. Double-click: back to " .. def)
    local pos = x + w * (look[k] - lo) / (hi - lo)
    if k == "hue" then
      for i = 0, 11 do                             -- from the blue the theme has, round the circle
        local a, b = hue_colour(212 + i * 30), hue_colour(212 + i * 30 + 30)
        r.ImGui_DrawList_AddRectFilledMultiColor(dl, x + w * i / 12, cy - 6, x + w * (i + 1) / 12, cy + 6, a, b, b, a)
      end
    else
      r.ImGui_DrawList_AddRectFilled(dl, x, cy - 6, x + w, cy + 6, C.key, 6)
      local mid = lo < 0 and x + w / 2 or x
      if pos ~= mid then r.ImGui_DrawList_AddRectFilled(dl, math.min(mid, pos), cy - 6, math.max(mid, pos), cy + 6, C.fill) end
    end
    r.ImGui_DrawList_AddRectFilled(dl, pos - 1.5, cy - 9, pos + 1.5, cy + 9, (hot or held) and C.ink or C.text, 1)
    -- the value, to type one
    r.ImGui_SetCursorScreenPos(ctx, right - box, cy - 10)
    if r.ImGui_InvisibleButton(ctx, k .. "box", box, 20) then
      later = function()
        local ok, text = r.GetUserInputs(TITLE, 1, ("%s (%d to %d)"):format(label, lo, hi), tostring(look[k]))
        local v = ok and tonumber((text:match("%-?%d+")))
        if v then look[k] = math.max(lo, math.min(hi, math.tointeger(v))) changed() end
      end
    end
    r.ImGui_DrawList_AddRectFilled(dl, right - box, cy - 10, right, cy + 10, C.line, 3)
    r.ImGui_DrawList_AddRect(dl, right - box, cy - 10, right, cy + 10, r.ImGui_IsItemHovered(ctx) and C.fill or C.key_hot, 3)
    local text = look[k] .. (k == "hue" and "" or "%")
    r.ImGui_DrawList_AddText(dl, right - box / 2 - r.ImGui_CalcTextSize(ctx, text) / 2, cy - 7, C.ink, text)
  end }
end
local BACKGROUND = {
  look_slider("hue", "Hue Shift", "The colour in the greys; with more saturation it shows more"),
  look_slider("sat", "Saturation", "How much colour the greys have"),
  look_slider("lum", "Luminance", "Lighter or darker panels"),
  look_slider("con", "Contrast", "The difference between dark and light parts"),
}
local ARRANGEMENT = {
  look_slider("acol", "Colour", "How much of the hue and saturation above the arrangement takes\n100: the same as the panels, 0: plain grey"),
  look_slider("alum", "Luminance", "Lighter or darker behind the clips, and in the MIDI editor"),
  look_slider("acon", "Contrast", "How clear the grid and the lines between the tracks are"),
}

-- dark or light: two keys next to each other
local BASE = { { label = "Colours", draw = function(dl, right, y)
  for i, name in ipairs({ "Dark", "Light" }) do
    local w, on = 72, look.light == i - 1
    local x, top = right - (3 - i) * (w + 1), y + 5
    r.ImGui_SetCursorScreenPos(ctx, x, top)
    if r.ImGui_InvisibleButton(ctx, name, w, ROW - 10) and not on then look.light = i - 1 changed(0.05) end
    tip(i == 1 and "Dark panels with light text" or "Light panels with dark text")
    r.ImGui_DrawList_AddRectFilled(dl, x, top, x + w, top + ROW - 10, on and C.blue or r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 3)
    r.ImGui_DrawList_AddText(dl, x + (w - r.ImGui_CalcTextSize(ctx, name)) / 2, top + 5, on and C.white or C.text, name)
  end
end } }

-- presets: the ones that come with it, then your own, kept in Data/TK Theme Pro/looks.txt
local READY = {
  { "Default", "0 0 0 0 0 0 0" }, { "Lighter", "0 0 45 0 35 10 0" }, { "Mid grey", "0 -60 95 -10 80 20 0" },
  { "Darker", "0 0 -45 20 -40 20 0" }, { "Deep blue", "0 55 10 0 -15 10 0" }, { "Warm", "180 30 10 0 0 0 0" }, false,
  { "Light", "0 0 0 0 0 0 1" }, { "Light, soft", "0 0 -40 -20 -35 0 1" }, { "Light, white", "0 -50 60 0 70 20 1" },
  { "Light, blue", "0 35 0 0 0 0 1" }, { "Light, warm", "180 25 5 0 10 0 1" },
}
local DATA = r.GetResourcePath() .. "/Data/TK Theme Pro"
local mine = {}
local function read_mine()
  mine = {}
  local f = io.open(DATA .. "/looks.txt", "r")
  if not f then return end
  for line in f:lines() do
    local v, name = line:match("^([%-%d ]+)|(.-)%s*$")
    if v and name ~= "" then mine[#mine + 1] = { name, v } end
  end
  f:close()
end
local function write_mine()
  r.RecursiveCreateDirectory(DATA, 0)
  local f = io.open(DATA .. "/looks.txt", "w")
  if not f then msg = { "Could not write in " .. DATA, PLAIN.bad } return end
  for _, p in ipairs(mine) do f:write(p[2], "|", p[1], "\n") end
  f:close()
end
read_mine()
local function store()
  local ok, name = r.GetUserInputs(TITLE .. " - store preset", 1, "Name,extrawidth=120", "")
  name = ok and name:gsub("[|%c]", " "):match("^%s*(.-)%s*$") or ""
  if name == "" then return end
  for i, p in ipairs(mine) do if p[1]:lower() == name:lower() then table.remove(mine, i) break end end
  mine[#mine + 1] = { name, LOOK.text(look) }
  write_mine()
end
local function presets()
  if not r.ImGui_BeginPopup(ctx, "presets") then return end
  local now = LOOK.text(look)
  local function take(p) look = LOOK.read(p[2]) changed() end
  for _, p in ipairs(READY) do
    if not p then r.ImGui_Separator(ctx)
    elseif r.ImGui_MenuItem(ctx, p[1], nil, now == LOOK.text(LOOK.read(p[2]))) then take(p) end
  end
  if #mine > 0 then r.ImGui_Separator(ctx) end
  local gone
  for i, p in ipairs(mine) do
    if r.ImGui_MenuItem(ctx, p[1] .. "##" .. i, nil, now == LOOK.text(LOOK.read(p[2]))) then take(p) end
    tip("Right-click: delete")
    if r.ImGui_IsItemClicked(ctx, 1) then gone = i end
  end
  if gone then
    r.ImGui_CloseCurrentPopup(ctx)
    later = function()
      if r.ShowMessageBox('Delete preset "' .. mine[gone][1] .. '"?', TITLE, 4) ~= 6 then return end
      table.remove(mine, gone)
      write_mine()
    end
  end
  r.ImGui_EndPopup(ctx)
end

-- in the loop, outside the drawing: takes about a second
local function apply_look()
  if not apply_at or drag or r.time_precise() < apply_at then return end
  apply_at = nil
  local ok, why = LOOK.apply(look)
  msg = not ok and { why, PLAIN.bad } or nil
  if ok then PAL.sync() end
end

-- ---------------------------------------------------------------- the window

local at_start = PAL.at_start()
local function set_start(on)
  local ok, why = PAL.set_at_start(on)
  at_start = PAL.at_start()
  msg = not ok and { why, C.bad } or { on and "Works from the next start of REAPER." or "Off from the next start of REAPER.", C.dim }
end

-- the tool bar is a script of its own: running it once more closes it
local BAR = "TK Theme Pro Toolbar"
local function bar_open() return (tonumber(r.GetExtState(BAR, "alive")) or -9) > r.time_precise() - 1 end
local bar_at_start, bar_want = PAL.at_start("bar"), nil
local function bar_shown()                    -- what was asked for, until it has happened
  if bar_want and (bar_want.on == bar_open() or r.time_precise() > bar_want.till) then bar_want = nil end
  if bar_want then return bar_want.on end
  return bar_open()
end
local function set_bar(on)
  if on == bar_open() then return end
  bar_want = { on = on, till = r.time_precise() + 2 }
  if not on then r.SetExtState(BAR, "quit", "1", false) return end
  local id = r.AddRemoveReaScript(true, 0, HERE .. "TK_Theme_Pro_Toolbar.lua", true)
  if id ~= 0 then r.Main_OnCommand(id, 0) else msg = { "Could not start TK_Theme_Pro_Toolbar.lua", C.bad } end
end
local function set_bar_start(on)
  local ok, why = PAL.set_at_start(on, "bar")
  bar_at_start = PAL.at_start("bar")
  msg = not ok and { why, C.bad } or { on and "The tool bar opens from the next start of REAPER." or "The tool bar no longer opens with REAPER.", C.dim }
end

-- the help key (Studio Pro's Studio Assistant) can start ReaAssist (mbriggs) instead of the Action list
local TOOLS = dofile(HERE .. "tools/tools.lua")
local ASSIST = TOOLS.reaassist() ~= 0

-- the i key and the folder key of the transport: REAPER's own window, or another TK script if it is there
local AVAIL = {}
for key, k in pairs(TOOLS.KEYS) do
  AVAIL[key] = {}
  for i, c in ipairs(k) do AVAIL[key][i] = TOOLS.available(c) end
end
-- a choice of some: items = { { label }, ... }, get() and set(i) its number, has(i): it can be chosen
local function pick(key, items, get, set, about, has)
  return function(dl, right, y)
    local at = get()
    if not at then return end
    local now = items[at] or items[1]
    local x, cy = right - CTRL, y + ROW / 2
    r.ImGui_SetCursorScreenPos(ctx, x, cy - 11)
    if r.ImGui_InvisibleButton(ctx, "choose" .. key, CTRL, 22) then r.ImGui_OpenPopup(ctx, "choice" .. key) end
    local hot = r.ImGui_IsItemHovered(ctx)
    tip(about)
    r.ImGui_DrawList_AddRectFilled(dl, x, cy - 11, right, cy + 11, hot and C.key_hot or C.key, 4)
    r.ImGui_DrawList_AddText(dl, x + 10, cy - 7, C.ink, now[1])
    r.ImGui_DrawList_AddTriangleFilled(dl, right - 16, cy - 2, right - 8, cy - 2, right - 12, cy + 3, C.dim)
    if r.ImGui_BeginPopup(ctx, "choice" .. key) then
      for i, c in ipairs(items) do
        local can = not has or has(i)
        if r.ImGui_MenuItem(ctx, c[1] .. (can and "" or "  (not installed)") .. "##" .. i, nil, now == c, can) then set(i) end
      end
      r.ImGui_EndPopup(ctx)
    end
  end
end
-- actions of the user's own in the transport (tools/transport.lua): behind the theme's keys, and three buttons
local KEYED = dofile(HERE .. "tools/transport.lua")
if PAL.loaded() then KEYED.sync() end
local picked                                      -- what happens with the action being picked in the action list
local function ask(b, go)
  msg = nil
  if KEYED.O.ask(b and KEYED.O.id(b)) then
    picked = function(id)
      local ok, why = go(id)
      msg = not ok and { why, C.bad } or nil
      next_read = 0
    end
  else msg = { "Picking an action needs a newer REAPER.", C.bad } end
end
local function fit(text, w)
  if r.ImGui_CalcTextSize(ctx, text) <= w then return text end
  while text ~= "" and r.ImGui_CalcTextSize(ctx, text .. "...") > w do text = text:sub(1, (utf8.offset(text, -1) or #text) - 1) end
  return text .. "..."
end
local function own_title(b) return KEYED.O.title(b) or "This action is not there any more" end
local function chooser(key, about)
  local k = TOOLS.KEYS[key]
  local items = { table.unpack(k) }
  items[#k + 1] = {}
  return pick(key, items, function()
    local b = KEYED.get(key)
    items[#k + 1][1] = b and fit(own_title(b), CTRL - 34) or "Another action..."
    return b and #k + 1 or P[k.param] and math.floor(P[k.param].value) + 1
  end, function(i)
    if i > #k then ask(KEYED.get(key), function(id) return KEYED.set(key, id) end) return end
    if KEYED.get(key) then KEYED.set(key) end
    if TOOLS.set_key_by(key, i) then P[k.param].value = i - 1
    else msg = { "Could not change the key.", C.bad } end
  end, about, function(i) return i > #k and KEYED.can() or AVAIL[key][i] end)
end
-- a key in a row: does something
local function row_key(id, label, act, about, can)
  return function(dl, right, y)
    local ok = not can or can()
    local w = r.ImGui_CalcTextSize(ctx, label) + 28
    local x, cy = right - w, y + ROW / 2
    r.ImGui_SetCursorScreenPos(ctx, x, cy - 11)
    if r.ImGui_InvisibleButton(ctx, id, w, 22) and ok then act() end
    local hot = ok and r.ImGui_IsItemHovered(ctx)
    tip(type(about) == "function" and about() or about)
    r.ImGui_DrawList_AddRectFilled(dl, x, cy - 11, right, cy + 11, hot and C.key_hot or C.key, 4)
    r.ImGui_DrawList_AddText(dl, x + 14, cy - 7, ok and C.ink or C.dim, label)
  end
end
local LAYOUT = {
  { label = "Studio Pro layout", draw = row_key("layout", "Set", function() TOOLS.layout() end,
    "REAPER's windows where Studio Pro has them: the transport at the bottom, the tool bar on top,\nthe mixer (and MIDI editor) below the arrangement. The Media Explorer is left as it is.\nOnly the places: what is closed stays closed. Your own layout is kept to go back to") },
  { label = "Back to my layout", draw = row_key("layout_back", "Back", function() TOOLS.layout(true) end,
    "Everything as it was before the Studio Pro layout", TOOLS.layout_kept) },
}
-- the arrangement as Studio Pro shows it (tools/arrange.lua)
local ARR = dofile(HERE .. "tools/arrange.lua")
local function said(ok, why) msg = ok == false and { why or "That did not work.", C.bad } or nil end
local function strip_row(id, which, about)
  return ARR.CAN and switch(id, function() return ARR.strip(which) end, function(on) said(ARR.set_strip(which, on)) end, about)
    or function(dl, right, y)
      local text = "needs js_ReaScriptAPI (ReaPack)"
      r.ImGui_DrawList_AddText(dl, right - r.ImGui_CalcTextSize(ctx, text), y + (ROW - 13) / 2, C.dim, text)
    end
end
local ARRANGE = {
  { label = "Everything below at once", draw = function(...)
    local kept = ARR.kept()
    return row_key("arr_all", kept and "Back" or "Set", function() if kept then said(ARR.back()) else said(ARR.all()) end end,
      kept and "The options below as they were before Set" or "All the options below the way Studio Pro has them. How it was is kept: Back puts that back")(...)
  end },
  { label = "Strip above the tracks", draw = strip_row("arr_head", "head",
    "Studio Pro's keys in the place of REAPER's main toolbar: options, automation, ruler, marker and arranger track,\ntrack list, add tracks; with the names of the ruler's lanes. Your toolbar is still there when this is off") },
  { label = "Strip below the tracks", draw = strip_row("arr_foot", "foot",
    "All mutes, all solos and all effects off with one click (and back with the next), and the height of the tracks.\nIn the place of REAPER's line of information about the track") },
  { label = "Names inside the items", draw = switch("arr_names", ARR.names, ARR.set_names, "Off: above the items, as REAPER has them") },
  { label = "Buttons on the items", draw = switch("arr_buttons", ARR.buttons, ARR.set_buttons, "Mute, FX, lock, notes and the others on the items. Studio Pro has none there") },
  { label = "Only bars in the ruler (this project)", draw = switch("arr_bars", ARR.bars, ARR.set_bars, "Bar numbers, without the time under them.\nREAPER keeps this with each project: for another one switch it on there too") },
  { label = "Master on the right (this project)", draw = switch("arr_master", ARR.master, ARR.set_master, "REAPER has it on the left.\nIt keeps this with each project: for another one switch it on there too") },
}
local TOOLBAR = {
  { label = "Show the tool bar", draw = switch("bar", bar_shown, set_bar,
    "Last touched parameter, item tools, quantize, time base, snap and more.\nRight-click on an empty place in it: your own buttons, which boxes there are, where it is docked") },
  { label = "Your own buttons", draw = row_key("own_add", "Add", function() r.SetExtState("TK Theme Pro Toolbar", "own_add", "1", false) end,
    "Pick an action or script; it becomes a button in the tool bar.\nRight-click on the button: edit, move, remove", bar_shown) },
  { label = "Open it with REAPER", draw = switch("bar_start", function() return bar_at_start end, set_bar_start,
    "Uses one line in Scripts/__startup.lua") },
  { label = "Help key starts ReaAssist", draw = ASSIST and switch("assist", function() return TOOLS.get("assist") == "1" end,
    function(on) TOOLS.set("assist", on and "1" or "0") end,
    "The key in Studio Pro's place of the Studio Assistant: ReaAssist (AI help, by mbriggs) instead of the Action list.\nThe Action list stays in its right-click menu")
    or function(dl, right, y)
      local text = "needs ReaAssist (ReaPack, mbriggs)"
      r.ImGui_DrawList_AddText(dl, right - r.ImGui_CalcTextSize(ctx, text), y + (ROW - 13) / 2, C.dim, text)
    end },
}
-- REAPER's menu bar: TK Native Helper does it, as in TK Theme and TK Theme Bit. Windows only.
local WINDOWS = r.GetOS():find("Win", 1, true) ~= nil
local HELPER = r.TK_SetMainMenuVisible and r.TK_IsMainMenuVisible
local WINDOW = { { label = "Menu bar", draw = HELPER and switch("menubar", function() return r.TK_IsMainMenuVisible() end,
  function(on) if not r.TK_SetMainMenuVisible(on) then msg = { "Could not change the menu bar.", C.bad } end end,
  "REAPER's own menu bar (File, Edit, View...)\nOff: it stays away until REAPER starts again")
  or function(dl, right, y)
    local text = "needs TK Native Helper 1.1.0+ (ReaPack)"
    r.ImGui_DrawList_AddText(dl, right - r.ImGui_CalcTextSize(ctx, text), y + (ROW - 13) / 2, C.dim, text)
  end } }
-- inserts and sends in the track panel: where the theme puts them (0 nowhere, 1 under the controls, 2 at
-- their right), and REAPER's own two options that let a theme show them; off again: only those this turned on
local TCP_OPTIONS = { 40302, 40677 }                          -- Options: Show FX inserts / sends in TCP (when size permits)
local function tcp_lists(where)
  local on = where > 0
  set_param("proTcpLists", where, true)
  local ours = {}
  for id in r.GetExtState("TK Theme Pro", "tcp_options"):gmatch("%d+") do ours[tonumber(id)] = true end
  for _, id in ipairs(TCP_OPTIONS) do
    local is = r.GetToggleCommandStateEx(0, id) == 1
    if on and not is then r.Main_OnCommand(id, 0) ours[id] = true
    elseif not on and is and ours[id] then r.Main_OnCommand(id, 0) ours[id] = nil end
  end
  local list = {}
  for id in pairs(ours) do list[#list + 1] = tostring(id) end
  r.SetExtState("TK Theme Pro", "tcp_options", table.concat(list, " "), true)
  r.TrackList_AdjustWindows(false)
end
local TRACKS = {
  { label = "Track colour in the panels", draw = (function()
    local about = "How much of its colour a track's panel and mixer strip take.\nThe dark and the light theme each have their own"
    local dark, light = slider("proTint", "%", about), slider("proTintL", "%", about)
    return function(...) return (look.light == 1 and P.proTintL and light or dark)(...) end
  end)() },
  { label = "Folder indent", draw = slider("proIndent", " px", "How far a track in a folder moves to the right, per level") },
  { label = "Inserts and sends in tracks", draw = pick("proTcpLists", { { "Off" }, { "Under the controls" }, { "Right of the controls" } },
    function() return P.proTcpLists and math.floor(P.proTcpLists.value) + 1 end, function(i) tcp_lists(i - 1) end,
    "The inserts and the sends in the track panel, as many rows as the track is high.\nUnder the controls: in the place of the Effects and Routing fields.\nRight of the controls: a column for each, in a panel that is wide enough (about 350 px on 100%);\nin a narrower one they go under the controls.\nTurns on REAPER's own options Show FX inserts / sends in TCP (and off again).\nThe tracks don't scroll with the mouse over a list? Preferences > Editing Behavior > Mouse:\nIgnore mousewheel on all track control panel controls") },
}
local MIXER = {
  { label = "Higher faders", draw = slider("proFader", " px", "How much higher the faders and meters are than in the original. The lists get less room\n(as far as there is any: the headers of the inserts and the sends stay in view).\nOr drag the dark bar above the pan (with js_ReaScriptAPI)") },
  { label = "Room for the sends", draw = slider("proSends", "%", "The share of the sends in the lists of a mixer strip; the inserts get the rest.\nOr drag the dark bar above the sends (with js_ReaScriptAPI)", 10) },
}
local TRANSPORT = {
  { label = "Play rate", draw = param_switch("proTransRate", "The play rate box in the transport") },
  { label = "MIDI, performance and sync", draw = param_switch("proTransTools", "The boxes with the MIDI keyboard, performance meter, sync, pre-roll and auto-punch\n(a narrow transport has no room for them)") },
  { label = "Undo, redo and window buttons", draw = param_switch("proTransSide", "The buttons at both ends of the transport (a narrow transport has no room for them)") },
  { label = "The i key opens", draw = chooser("Info", "The key in Studio Pro's place of the Inspector.\nThe key takes TK Theme Bit's Inspector by itself once TK Theme Bit is installed\n(ReaPack, TK Scripts); without it: REAPER's project settings") },
  { label = "The channel key opens", draw = chooser("Chan", "The key in Studio Pro's place of the Channel Overview (next to the mixer key).\nChannel Overview: the Devices panel of TK Theme Bit, in Studio Pro's layout: the channel with its fader,\nall inserts next to each other and a tab per channel. The key takes it by itself\nonce TK Theme Bit is installed (ReaPack, TK Scripts); without it: the FX chain of the last touched track") },
  { label = "The folder key opens", draw = chooser("Media", "The key in Studio Pro's place of the Browser.\nTK Media Browser or TK Workbench when installed, else REAPER's Media Explorer") },
}
-- the user's own buttons: a row for each and one to add another, as a card
local own_img
local function own_icon(dl, k, x, y, size, colour)     -- toolbar/own_icons.png: white, next to each other
  if own_img == nil then
    local ok, img = pcall(r.ImGui_CreateImage, HERE .. "toolbar/own_icons.png")
    own_img = ok and img or false
    if own_img then r.ImGui_Attach(ctx, own_img) end
  end
  local n = #KEYED.ICONS
  if own_img then r.ImGui_DrawList_AddImage(dl, own_img, x, y, x + size, y + size, (k - 1) / n, 0, k / n, 1, colour) end
end
local function small(id, label, x, y, w, about)        -- a little key at a place of its own
  r.ImGui_SetCursorScreenPos(ctx, x, y)
  local hit = r.ImGui_InvisibleButton(ctx, id, w, 22)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  tip(about)
  r.ImGui_DrawList_AddRectFilled(dl, x, y, x + w, y + 22, r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 4)
  r.ImGui_DrawList_AddText(dl, x + (w - r.ImGui_CalcTextSize(ctx, label)) / 2, y + 4, C.ink, label)
  return hit
end
local function own_rows()
  local rows, n = {}, KEYED.count()
  for i = 1, n do
    rows[i] = { label = "", draw = function(dl, right, y)
      local b, x = KEYED.get("Own" .. i), right - (W - 2 * PAD - 24)
      if not b then return end
      local cy = y + ROW / 2 - 11
      if small("own_icon" .. i, "", x - 4, cy, 30, "Choose an icon") then r.ImGui_OpenPopup(ctx, "icons" .. i) end
      own_icon(dl, KEYED.icon(i), x + 1, cy + 1, 20, C.ink)
      if r.ImGui_BeginPopup(ctx, "icons" .. i) then
        local pl = r.ImGui_GetWindowDrawList(ctx)
        for k, name in ipairs(KEYED.ICONS) do
          if k % 8 ~= 1 then r.ImGui_SameLine(ctx, 0, 4) end
          local px, py = r.ImGui_GetCursorScreenPos(ctx)
          if r.ImGui_InvisibleButton(ctx, name, 30, 30) then KEYED.set_icon(i, k) r.ImGui_CloseCurrentPopup(ctx) end
          local at = k == KEYED.icon(i)
          r.ImGui_DrawList_AddRectFilled(pl, px, py, px + 30, py + 30, at and C.blue or r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 4)
          own_icon(pl, k, px + 3, py + 3, 24, at and C.white or C.ink)
        end
        r.ImGui_EndPopup(ctx)
      end
      r.ImGui_DrawList_AddText(dl, x + 36, cy + 4, C.text, fit(own_title(b), right - x - 36 - 118))
      if small("own_pick" .. i, "Change...", right - 108, cy, 78, "Pick another action or script in REAPER's action list") then
        ask(b, function(id) return KEYED.set("Own" .. i, id) end)
      end
      if small("own_away" .. i, "x", right - 24, cy, 24, "Take this button away") then KEYED.remove(i) end
    end }
  end
  if n < KEYED.MOST then
    rows[n + 1] = { label = n == 0 and "Your own button in the transport" or "Another one", draw = function(_, right, y)
      if small("own_new", "Add...", right - 78, y + ROW / 2 - 11, 78, "Pick an action or script; it gets a button left of the window keys, lit while it is on.\n"
        .. "A narrow transport has no room for them: switch the play rate off, or the boxes with MIDI and sync.\nMore buttons, with text or REAPER's icons: in the tool bar (Workspace)") then
        ask(nil, KEYED.add)
      end
    end }
  end
  return rows
end
-- the theme's keys, with the action behind them
local function swap_list()
  r.ImGui_Dummy(ctx, 1, 4)
  with(12, true, function() r.ImGui_TextColored(ctx, C.dim, "ANOTHER ACTION BEHIND A KEY") end)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w, h = W - 2 * PAD, 176
  r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x, y, x + w, y + h, C.card, 6)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarBg(), 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarGrab(), C.key_hot)
  if r.ImGui_BeginChild(ctx, "swaps", w, h) then
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_Dummy(ctx, 1, 2)
    for _, k in ipairs(KEYED.KEYS) do
      if not TOOLS.KEYS[k[1]] then                -- (those two have a row above)
        local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
        local b = KEYED.get(k[1])
        local wide = w - (b and 48 or 18)
        if r.ImGui_InvisibleButton(ctx, "swap" .. k[1], wide, 22) then ask(b or { act = tostring(k[3]) }, function(id) return KEYED.set(k[1], id) end) end
        local hot = r.ImGui_IsItemHovered(ctx)
        tip((b and own_title(b) or k[2]) .. "\nClick: pick another action or script in REAPER's action list")
        if hot then r.ImGui_DrawList_AddRectFilled(dl, cx + 4, cy, cx + wide, cy + 22, C.key, 4) end
        r.ImGui_DrawList_AddText(dl, cx + 12, cy + 4, C.text, fit(k[2], 180))
        r.ImGui_DrawList_AddText(dl, cx + 200, cy + 4, b and C.ink or C.dim, b and fit(own_title(b), wide - 206) or "as it comes")
        if b then
          if small("back" .. k[1], "x", cx + w - 44, cy, 24, "The key's own action again") then KEYED.set(k[1]) end
          r.ImGui_SetCursorScreenPos(ctx, cx, cy)
          r.ImGui_Dummy(ctx, 1, 22)
        end
      end
    end
    r.ImGui_EndChild(ctx)
  end
  r.ImGui_PopStyleColor(ctx, 2)
end
local SCRIPTS = {
  { label = "Also when this window is closed", draw = switch("at_start", function() return at_start end, set_start,
    "Starts a small script with REAPER that keeps these colours right when you change themes\nand lights the transport keys of what is on (mixer, metronome, pre-roll...).\nUses one line in Scripts/__startup.lua") },
}

-- Studio Pro's shortcuts, in a list of their own (tools/keys.lua)
local KEYS = dofile(HERE .. "tools/keys.lua")
local keys_at, keys_in, keys_on = 0, false, false  -- looked at now and then: REAPER knows them, and they are in front
local function keys_look()
  if r.time_precise() < keys_at then return end
  keys_at = r.time_precise() + 1
  KEYS.care()
  keys_in, keys_on = KEYS.loaded(), KEYS.active()
end
local function use_keys(on)
  keys_at = 0
  if not on then KEYS.set_on(false) PAL.set_at_start(false, "keys") msg = nil return end
  local ok, why = true, nil
  if not KEYS.list() then ok, why = KEYS.install() end
  if ok then ok, why = PAL.set_at_start(true, "keys") end
  if not ok then msg = { why, C.bad } return end
  msg = nil
  if KEYS.bit() then                              -- only one list can be in front
    later = function()
      if r.ShowMessageBox("TK Theme Bit's Bitwig shortcuts are on as well, and REAPER can use only one of the two.\n\nUse Studio Pro's and switch Bitwig's off?", TITLE, 4) == 6 then
        r.SetExtState("TK Theme Bit", "keys_on", "0", true)
        KEYS.set_on(true)
      else use_keys(false) end
    end
  else KEYS.set_on(true) end
end
local SHORTCUTS = {
  { label = "Use Studio Pro's shortcuts", draw = switch("keys", KEYS.wanted, use_keys,
    "In a list of their own, in front of yours: your own shortcuts are not changed.\nOff: yours work again at once. Uses one line in Scripts/__startup.lua") },
  { label = "Change or add shortcuts", draw = row_key("keys_edit", "Action list", function() r.Main_OnCommand(40605, 0) end,
    function() return KEYS.list() and ("In REAPER's action list, choose the section Main (alt-%d) at the top right"):format(KEYS.list()) or "Once they are on" end, KEYS.list) },
  { label = "Take them out of REAPER", draw = row_key("keys_away", "Remove", function()
    later = function()
      if r.ShowMessageBox("Take Studio Pro's shortcuts out of REAPER?\n\nShortcuts you added to that list yourself stay in it.", TITLE, 4) ~= 6 then return end
      KEYS.remove()
      PAL.set_at_start(false, "keys")
      keys_at, msg = 0, nil
    end
  end, "Takes the keys below out of the list again", KEYS.list) },
}
-- all of them: the key, Studio Pro's name, what REAPER does
local function key_list()
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local w, h = W - 2 * PAD, 270
  r.ImGui_DrawList_AddRectFilled(r.ImGui_GetWindowDrawList(ctx), x, y, x + w, y + h, C.card, 6)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarBg(), 0)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarGrab(), C.key_hot)
  if r.ImGui_BeginChild(ctx, "keys", w, h) then
    local dl = r.ImGui_GetWindowDrawList(ctx)
    for i, e in ipairs(KEYS.SET) do
      local cx, cy = r.ImGui_GetCursorScreenPos(ctx)
      if not e[3] then
        r.ImGui_Dummy(ctx, w - 20, 22)
        with(12, true, function() r.ImGui_DrawList_AddText(dl, cx + 12, cy + 7, C.dim, e[1]:upper()) end)
      else
        local does = type(e[3]) == "number" and r.kbd_getTextFromCmd(e[3], r.SectionFromUniqueID(0)) or "TK Theme Pro: " .. e[3]:gsub("_", " ")
        r.ImGui_InvisibleButton(ctx, "k" .. i, w - 20, 17)
        tip(does)
        r.ImGui_DrawList_AddText(dl, cx + 12, cy + 2, C.ink, e[1])
        r.ImGui_DrawList_AddText(dl, cx + 104, cy + 2, C.text, e[2])
        r.ImGui_DrawList_PushClipRect(dl, cx + 246, cy, cx + w - 18, cy + 18, true)
        r.ImGui_DrawList_AddText(dl, cx + 246, cy + 2, C.dim, does)
        r.ImGui_DrawList_PopClipRect(dl)
      end
    end
    r.ImGui_EndChild(ctx)
  end
  r.ImGui_PopStyleColor(ctx, 2)
end

-- all that Pro has on outside the theme, off at once (tools/back.lua)
local NORMAL = dofile(HERE .. "tools/back.lua").new({ PAL = PAL, TOOLS = TOOLS, ARR = ARR, KEYS = KEYS, bar_open = bar_open,
  bar_quit = function() r.SetExtState(BAR, "quit", "1", false) end,
  tcp_ours = function() return r.GetExtState("TK Theme Pro", "tcp_options") ~= "" end, tcp_off = function() tcp_lists(0) r.DeleteExtState("TK Theme Pro", "tcp_options", true) end })
local function to_normal()
  local on = NORMAL.list()
  local own = "Choose your own theme in Options > Themes while this window is open."
  if #on == 0 then msg = { "Nothing of Pro is on outside the theme. " .. (PAL.loaded() and own or ""), C.dim } return end
  if r.ShowMessageBox("Switch these off?\n\n- " .. table.concat(on, "\n- ") .. "\n\nWhat you set in REAPER yourself stays as it is. "
    .. "Options REAPER keeps with a project go back in the project that is open now.", TITLE, 4) ~= 6 then return end
  msg = { "Going back...", C.dim }
  NORMAL.run(function(errors)
    at_start, bar_at_start, keys_at, next_read = PAL.at_start(), PAL.at_start("bar"), 0, 0
    msg = #errors > 0 and { table.concat(errors, " "), C.bad } or { "Done. " .. (PAL.loaded() and own or ""), C.ink }
  end)
end
local RETURN = {
  { label = "Back to normal REAPER", draw = row_key("normal", "Switch off", function() later = to_normal end,
    "Switches off all that Pro has on outside the theme: the tool bar, the strips, the shortcuts, the layout,\nthe options of the arrangement and what starts with REAPER. You see the list first.\nPro's own look and settings stay, for when you come back") },
}

local PASSED = { proState = true, proUnits = true, proRate = true }   -- TK_Theme_Pro_State.lua sets these
-- the tabs. A new setting gets a row in the card it belongs to, or a card of its own in one of these:
-- so the window stays low. The last one used comes back
local TABS = { "Tracks", "Transport", "Workspace", "Shortcuts", "Appearance" }
local TAB_W = (W - 2 * PAD - (#TABS - 1)) // #TABS
local tab = TABS[1]
for _, name in ipairs(TABS) do if name == r.GetExtState("TK Theme Pro", "tab") then tab = name end end

-- the theme's switches of one tab back to what they were
local IN_TRANSPORT = { proInfoBy = true, proChanBy = true, proMediaBy = true }
local function defaults(transport)
  if not button("Back to defaults", 130) then return end
  for name, p in pairs(P) do
    local there = name:find("^proTrans") ~= nil or IN_TRANSPORT[name] == true
    if name:find("^pro") and not name:find("^proOwn") and not PASSED[name] and there == transport then
      if name == "proTcpLists" then tcp_lists(p.def) else set_param(name, p.def, true) end
    end
  end
  if transport then KEYED.reset() TOOLS.keys_reset() end             -- (the user's own buttons stay)
end

local function footer(text, colour)
  if not (text or msg) then return end
  with(12, false, function()
    r.ImGui_PushTextWrapPos(ctx, W - PAD)
    if text then r.ImGui_TextColored(ctx, colour or C.dim, text) end
    if msg then r.ImGui_TextColored(ctx, msg[2], msg[1]) end
    r.ImGui_PopTextWrapPos(ctx)
  end)
end

local function not_loaded()
  r.ImGui_Dummy(ctx, 1, 2)
  r.ImGui_TextColored(ctx, C.text, "TK Theme Pro is not the loaded theme.")
  local file = r.GetResourcePath() .. "/ColorThemes/" .. PAL.NAME .. ".ReaperTheme"
  if r.file_exists(file) then
    if button("Load TK Theme Pro", 140) then r.OpenColorThemeFile(file) end
  else
    r.ImGui_TextColored(ctx, C.dim, "It is not in REAPER's ColorThemes folder either.")
  end
end

local PAGE = {}
function PAGE.Tracks()
  card("TRACK PANEL", TRACKS)
  card("MIXER", MIXER)
  defaults(false)
  footer()
end
function PAGE.Transport()
  card("TRANSPORT", TRANSPORT)
  if KEYED.can() then
    card("YOUR OWN BUTTONS", own_rows())
    swap_list()
  end
  defaults(true)
  tip("The switches and the actions behind the keys. Your own buttons stay")
  footer(KEYED.count() > 0 and P.proTransRate and P.proTransRate.value > 0
    and "Your own button is not there? Then the transport is too narrow for it: switch the play rate off.")
end
function PAGE.Workspace()
  card("LAYOUT", LAYOUT)
  card("ARRANGEMENT AS IN STUDIO PRO", ARRANGE)
  card("TOOL BAR", TOOLBAR)
  if WINDOWS then card("REAPER WINDOW", WINDOW) end
  card("LIT TRANSPORT KEYS AND COLOURS FOR OTHER TK SCRIPTS", SCRIPTS)
  card("ANOTHER THEME", RETURN)
  footer(PAL.loaded() and "TK scripts with Follow TK Theme on now use Pro's colours."
    or "With Pro loaded, TK scripts with Follow TK Theme on use its colours.")
end
function PAGE.Shortcuts()
  keys_look()
  card("STUDIO PRO SHORTCUTS", SHORTCUTS)
  key_list()
  footer(not KEYS.wanted() and "The keys people know from Studio Pro, for REAPER's main window. The MIDI editor keeps its own."
    or not keys_in and "Restart REAPER once: it reads new shortcuts only when it starts."
    or keys_on and "On. A key that is not in this list does what it does in REAPER as it comes."
    or "REAPER does not use the list now. Switch it off and on again.", KEYS.wanted() and not keys_in and C.accent)
end
function PAGE.Appearance()
  card("THEME", BASE)
  card("BACKGROUND", BACKGROUND)
  card("ARRANGEMENT", ARRANGEMENT)
  if button("Store Preset", 110) then later = store end
  r.ImGui_SameLine(ctx, 0, 8)
  if button("Load Preset", 110) then r.ImGui_OpenPopup(ctx, "presets") end
  presets()
  r.ImGui_SameLine(ctx, W - PAD - 90)
  if button("Reset", 90) then look = LOOK.read("0 0 0 0 0 0 " .. look.light) changed() end
  tip("All sliders to 0; dark stays dark, light stays light")
  footer("This window shows the colours at once, REAPER when you let go. What has a colour of its own "
    .. "(buttons that are on, meters, faders, clips) keeps it.")
end

local function body()
  with(18, true, function() r.ImGui_TextColored(ctx, C.ink, TITLE) end)
  r.ImGui_Dummy(ctx, 1, 2)
  for i, name in ipairs(TABS) do
    if i > 1 then r.ImGui_SameLine(ctx, 0, 1) end
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    if r.ImGui_InvisibleButton(ctx, name, TAB_W, 26) and tab ~= name then
      tab, msg = name, nil
      r.SetExtState("TK Theme Pro", "tab", name, true)
    end
    local dl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_DrawList_AddRectFilled(dl, x, y, x + TAB_W, y + 26, tab == name and C.blue or r.ImGui_IsItemHovered(ctx) and C.key_hot or C.key, 3)
    r.ImGui_DrawList_AddText(dl, x + (TAB_W - r.ImGui_CalcTextSize(ctx, name)) / 2, y + 6, tab == name and C.white or C.text, name)
  end
  -- (the tool bar and the layout also work with another theme)
  if tab == "Workspace" or tab == "Shortcuts" or PAL.loaded() then PAGE[tab]() else not_loaded() footer() end
end

local COLOURS = { WindowBg = "bg", TitleBg = "line", TitleBgActive = "line", Border = "line", Text = "text", PopupBg = "card" }
if PAL.loaded() and LOOK.lost() then apply_at = 0 end        -- the theme was installed again
local function loop()
  PAL.watch()
  local id = picked and KEYED.O.answer()
  if id then
    local go = picked
    picked = nil
    go(id)
  end
  apply_look()
  local now = r.time_precise()
  if now > next_read and not drag then next_read = now + 0.5 read_params() end
  for k, v in pairs(COLOURS) do r.ImGui_PushStyleColor(ctx, r["ImGui_Col_" .. k](), C[v]) end
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), PAD, 10)
  r.ImGui_SetNextWindowSize(ctx, W, 0)
  local visible, open = r.ImGui_Begin(ctx, TITLE .. " settings", true, r.ImGui_WindowFlags_NoResize() | r.ImGui_WindowFlags_NoCollapse() | r.ImGui_WindowFlags_NoScrollbar())
  if visible then
    with(13, false, body)
    r.ImGui_End(ctx)
  end
  r.ImGui_PopStyleVar(ctx)
  r.ImGui_PopStyleColor(ctx, 6)
  if later then
    local go = later
    later = nil
    go()
  end
  if open then r.defer(loop) else KEYED.O.stop() end
end
read_params()
r.defer(loop)
