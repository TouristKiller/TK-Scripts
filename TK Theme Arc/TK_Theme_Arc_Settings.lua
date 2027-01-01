-- @description TK Theme Arc: settings
-- @author TouristKiller
-- @version 0.10.0
-- @about
--   The settings window of TK Theme Arc. A click on the logo in the transport opens it,
--   another click closes it. It needs no extensions.
--
--   FX inserts and sends
--     Shows or hides the two lists on the track panels. These are REAPER's own options, so
--     REAPER remembers them and they work the same from its Options menu.
--
--   Compact layouts
--     Compact track panels, and slim strips in the mixer. Both are layouts of the theme,
--     REAPER's own way of doing it. Tracks with a layout of their own keep that one:
--     right-click a track, Set track layout.
--
--   Track colour behind the faders
--     Two options of the theme itself, for the track panels and for the mixer. REAPER keeps
--     them with the theme.
--
--   Strip along the transport
--     A dark strip that separates the transport from what lies next to it. The theme cannot see
--     where the transport is docked, so choose the side that faces the tracks.
--
--   Colour controls
--     Gamma, highlights, midtones, shadows, saturation and tint. These are REAPER's own, the same
--     as in the Theme Adjuster of the default theme, and REAPER keeps them for each theme. A
--     double-click puts one back. They can also change the colours of tracks and items.
--
--   Names in the track colour
--     An option of the theme itself: track names in a light shade of the track colour, or grey.
--
--   Dark windows (Windows only)
--     Gives REAPER's own windows (FX chain, actions, preferences, menus) the colours of the
--     theme. REAPER reads these from reaper.ini at start-up: win32_darkmode, and 23 colours in
--     win32_darkmode_colors. What was there before is kept, and comes back when switched off.

local r = reaper
local EXT = "TK_Theme_Arc"
local IS_WINDOWS = r.GetOS():find("Win", 1, true) ~= nil

if r.set_action_options then r.set_action_options(1) end      -- running it again closes the window


---------------------------------------------------------------- colours, as in the theme

local C = {
  panel  = 0x252628, window = 0x17181A, line  = 0x34363A, hover = 0x2C2E31,
  text   = 0xC4C8CB, dim    = 0x7E8286, faint = 0x4A4D51, light = 0xEEF1F3,
  accent = 0x62B4CC, accentDark = 0x2F5A69, warn = 0xDDB642,
}

-- One grey for every surface, the same as the panels in the theme. Only edit fields are darker.
local DARK_COLOURS = table.concat({
  "252628", "34363a", "c4c8cb", "6a6e72",      -- menu bar: background, hover, text, disabled text
  "252628", "252628", "252628", "1b1c1d",      -- title bar, windows, lists, edit fields
  "c4c8cb", "6a6e72",                          -- text, disabled text
  "1b1c1d", "34363a", "62666a",                -- window border, borders, group boxes and their titles
  "2c2e31", "b2b5b8",                          -- column header: background, text
  "eef1f3", "252628", "34363a",                -- selected text, tab, selected tab
  "252628", "2f5a69", "34373a",                -- system windows, selected row, the same without focus
  "2f3134", "62b4cc",                          -- grid lines, focused control
}, " ")

-- Sets of earlier versions. When one of these is in use, opening the window replaces it.
local EARLIER_COLOURS = {
  "252628 34363a c4c8cb 6a6e72 1e1f21 252628 1b1c1d 121314 c4c8cb 6a6e72 161718 34363a "
    .. "34363a 2a2c2e b2b5b8 eef1f3 1b1c1d 34363a 252628 2f5a69 34373a 2a2c2e 62b4cc",
}


---------------------------------------------------------------- reaper.ini

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end

local function write_file(path, s)
  local f = io.open(path, "wb")
  if not f then return false end
  local ok = f:write(s)
  f:close()
  return ok and read_file(path) == s
end

local function ini_value(s, key) return ("\n" .. s):match("[\r\n]" .. key .. "=([^\r\n]*)") end

-- the text of reaper.ini with key set to value; value nil takes the key out
local function ini_with(s, key, value)
  local a, b = ("\n" .. s):find("[\r\n]" .. key .. "=[^\r\n]*")
  if a then                                    -- positions in s itself are one less
    if value then return s:sub(1, a - 1) .. key .. "=" .. value .. s:sub(b) end
    return s:sub(1, a - 1) .. (s:sub(b):gsub("^\r?\n", "", 1))
  end
  if not value then return s end
  local eol = s:find("\r\n", 1, true) and "\r\n" or "\n"
  local _, stop = s:lower():find("%[reaper%]\r?\n")
  if not stop then return nil end
  return s:sub(1, stop) .. key .. "=" .. value .. eol .. s:sub(stop + 1)
end

local function same(a, b) return (a or ""):lower():gsub("%s", "") == (b or ""):lower():gsub("%s", "") end


---------------------------------------------------------------- dark windows

local dark = { on = false, msg = nil, warn = false }

function dark.read()
  local s = read_file(r.get_ini_file()) or ""
  dark.line    = ini_value(s, "win32_darkmode")
  dark.mode    = dark.line or "0"
  dark.colours = ini_value(s, "win32_darkmode_colors")
  dark.on      = dark.mode ~= "0" and same(dark.colours, DARK_COLOURS)
end

function dark.write(mode, colours)
  local path = r.get_ini_file()
  local old = read_file(path)
  local new = old and ini_with(old, "win32_darkmode", mode)
  new = new and ini_with(new, "win32_darkmode_colors", colours)
  if not new then return false end
  if write_file(path, new) then return true end
  write_file(path, old)                        -- back to how it was
  return false
end

local RESTART = "Restart REAPER to see the change."

function dark.update()
  for _, colours in ipairs(EARLIER_COLOURS) do
    if dark.mode ~= "0" and same(dark.colours, colours) and dark.write(dark.mode, DARK_COLOURS) then
      dark.read()
      dark.msg = "New colours. " .. RESTART
      return
    end
  end
end

function dark.switch()
  dark.read()
  local ok
  if dark.on then
    -- the word "none": there was no such line in reaper.ini
    local mode, colours = r.GetExtState(EXT, "before_mode"), r.GetExtState(EXT, "before_colours")
    if mode == "" or mode == "none" then mode = nil end
    if colours == "" or colours == "none" then colours = nil end
    ok = dark.write(mode, colours)
  else
    if not same(dark.colours, DARK_COLOURS) then
      r.SetExtState(EXT, "before_mode", dark.line or "none", true)
      r.SetExtState(EXT, "before_colours", dark.colours or "none", true)
    end
    ok = dark.write("1", DARK_COLOURS)
  end
  dark.read()
  dark.warn = not ok
  dark.msg = ok and RESTART or "Could not write reaper.ini. Nothing was changed."
end


---------------------------------------------------------------- lists on the tracks: two options of REAPER itself

local LISTS = {
  { name = "FX inserts", command = 40302 },
  { name = "Sends",      command = 40677 },
}

local function is_on(command) return r.GetToggleCommandState(command) == 1 end


---------------------------------------------------------------- options of the theme itself

local TINT_TCP  = { name = "Track panel", option = "tintTcp",  max = 100, step = 5, unit = "%" }
local TINT_MCP  = { name = "Mixer",       option = "tintMcp",  max = 100, step = 5, unit = "%" }
local GAP       = { name = "Thickness",   option = "transGap", max = 16,  step = 1, unit = " px" }
local GAP_SIDE  = { name = "Side",        option = "transGapSide", choices = { "Below", "Above", "Both" } }
local NAMES     = { name = "Names in the track colour", option = "nameColour", max = 1 }
local OPTIONS   = { TINT_TCP, TINT_MCP, GAP, GAP_SIDE, NAMES }

-- looks the options up in the theme that is loaded now; another theme does not have them
local theme                                    -- its file name; a change means looking again
local function find_options()
  local loaded = r.GetLastColorThemeFile()
  if loaded == theme then return end
  theme = loaded
  for _, option in ipairs(OPTIONS) do option.index = nil end
  for i = 0, 200 do
    local name, _, value = r.ThemeLayout_GetParameter(i)
    if not name then break end
    for _, option in ipairs(OPTIONS) do
      if option.option == name then option.index, option.value = i, value end
    end
  end
end

local function set_option(option, value, keep)
  value = math.floor(value + .5)
  if option.max then value = math.max(0, math.min(option.max, value)) end
  if value == option.value and not keep then return end
  option.value = value
  r.ThemeLayout_SetParameter(option.index, value, keep)
  r.ThemeLayout_RefreshAll()
end



---------------------------------------------------------------- colour controls: part of REAPER, for every theme

local function percent(v) return math.floor(v / 2.56 + .5) end

-- index is the number of the control in REAPER; lane says how its lane is coloured
local GAMMA      = { name = "Gamma",      index = -1000, step = 50, lane = "gamma",
                     show = function(v) return ("%.2f"):format(v / 1000) end }
local SATURATION = { name = "Saturation", index = -1004, step = 13, lane = "saturation",
                     show = function(v) return percent(v) .. "%" end }
local TINT       = { name = "Tint",       index = -1005, step = 5,  lane = "tint",
                     show = function(v) return math.floor((v - 192) * 180 / 192 + .5) .. "\u{b0}" end }
local HIGHLIGHTS = { name = "Highlights", index = -1003, step = 13, show = percent }
local MIDTONES   = { name = "Midtones",   index = -1002, step = 13, show = percent }
local SHADOWS    = { name = "Shadows",    index = -1001, step = 13, show = percent }
local COLOURS    = { GAMMA, SATURATION, TINT, HIGHLIGHTS, MIDTONES, SHADOWS }
local PROJECT    = { index = -1006 }

-- read again for every frame: another theme has its own values, and a theme adjuster can change them
local function read_colour(control)
  local name, _, value, default, low, high = r.ThemeLayout_GetParameter(control.index)
  if not name then return false end
  control.value, control.default, control.low, control.high = value, default, low, high
  return true
end

local function set_colour(control, value, keep)
  value = math.max(control.low, math.min(control.high, math.floor(value + .5)))
  if value == control.value and not keep then return end
  control.value = value
  r.ThemeLayout_SetParameter(control.index, value, keep)
  r.ThemeLayout_RefreshAll()
end

local function reset_colours()
  for _, control in ipairs(COLOURS) do r.ThemeLayout_SetParameter(control.index, control.default, true) end
  r.ThemeLayout_RefreshAll()
end


---------------------------------------------------------------- compact layouts of the theme

local LAYOUTS = {
  { name = "Compact track panels", layout = "Compact", sections = { "tcp", "master_tcp" } },
  { name = "Slim mixer strips",    layout = "Slim",    sections = { "mcp" } },
}

local function in_use(item)
  local _, name = r.ThemeLayout_GetLayout(item.sections[1], -1)
  return name == item.layout
end

local function set_layout(item, on)
  for _, section in ipairs(item.sections) do r.ThemeLayout_SetLayout(section, on and item.layout or "") end
  r.ThemeLayout_RefreshAll()
end


---------------------------------------------------------------- drawing

local _, dpi = r.ThemeLayout_GetLayout("trans", -3)
local S = math.max(1, (tonumber(dpi) or 256) / 256)
local W, H = 868, 366
local COLUMN = 428                             -- from one column to the next
local ox = 0                                   -- what is drawn now starts here
local FONT = IS_WINDOWS and "Bahnschrift" or "Arial"

local function px(v) return math.floor(v * S + .5) end
local function colour(c, a) gfx.set((c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255, a or 1) end
local function box(x, y, w, h, c) x = x + ox colour(c) gfx.rect(px(x), px(y), px(x + w) - px(x), px(y + h) - px(y), 1) end
local function text(s, x, y, size, c, bold)
  gfx.setfont(1, FONT, px(size), bold and 98 or 0)
  colour(c)
  gfx.x, gfx.y = px(x + ox), px(y)
  gfx.drawstr(s)
end

-- an arc of w thick; angles in degrees, 0 is up, clockwise
local function arc(x, y, radius, w, from, to, c)
  colour(c)
  for i = 0, math.ceil(w * S * 3) do
    gfx.arc(x * S, y * S, (radius - w / 2) * S + i / 3, math.rad(from), math.rad(to), 1)
  end
end

-- the logo of the theme: three letters made of arcs, the pan arcs in the c
local function logo(x, y, k, c)
  arc(x + 7 * k, y, 6 * k, 2 * k, 0, 360, c)
  box(x + 12 * k, y - 7 * k, 2 * k, 14 * k, c)
  box(x + 18 * k, y, 2 * k, 7 * k, c)
  arc(x + 25 * k, y, 6 * k, 2 * k, -90, 0, c)
  arc(x + 36 * k, y, 6 * k, 2 * k, 180 + 45, 360 + 45, c)
  arc(x + 36 * k, y, 6 * k, 2 * k, 135, 225, c)
  arc(x + 36 * k, y, 2.6 * k, 1.4 * k, 135, 405, C.accent)
end

local function switch(x, y, on, hover, enabled)
  x = x + ox
  local c = not enabled and C.line or on and C.accentDark or hover and C.faint or C.line
  colour(c)
  gfx.circle(px(x + 11), px(y + 11), px(11), 1, 1) gfx.circle(px(x + 33), px(y + 11), px(11), 1, 1)
  gfx.rect(px(x + 11), px(y), px(22), px(22) + 1, 1)
  colour(not enabled and C.faint or on and C.accent or C.dim)
  gfx.circle(px(on and x + 33 or x + 11), px(y + 11), px(7), 1, 1)
end

-- the handle of a fader: a window with a hairline
local function window(at, y, hover)
  local left, top, right, bottom = px(at - 9), px(y - 9), px(at + 10), px(y + 10)
  local edge = math.max(1, px(1))
  colour(hover and C.light or C.dim)
  gfx.rect(left, top, right - left, edge, 1) gfx.rect(left, bottom - edge, right - left, edge, 1)
  gfx.rect(left, top, edge, bottom - top, 1) gfx.rect(right - edge, top, edge, bottom - top, 1)
  colour(C.light)
  gfx.rect(px(at), top, edge, bottom - top, 1)
end

-- a fader like the ones on the tracks: a lane that gets wider, and a window with a hairline
local function fader(x, y, w, part, hover, enabled)
  x = x + ox
  local at = x + w * part
  local function lane(from, to, c)
    for i = px(from), px(to) - 1 do
      local half = (.5 + 3.5 * (math.max(0, i / S - x) / w) ^ 1.35) * S
      local whole = math.floor(half)
      colour(c)
      gfx.rect(i, px(y) - whole, 1, 2 * whole + 1, 1)
      colour(c, half - whole)                  -- soft edges, or the wedge shows steps
      gfx.rect(i, px(y) - whole - 1, 1, 1, 1) gfx.rect(i, px(y) + whole + 1, 1, 1, 1)
    end
  end
  lane(x, x + w, C.line)
  if not enabled then return end
  lane(x, at, C.accent)
  window(at, y, hover)
end

-- hue in degrees, the others from 0 to 1
local function hsv(h, s, v)
  local function part(n)
    local k = (n + h / 60) % 6
    return math.floor((v - v * s * math.max(0, math.min(k, 4 - k, 1))) * 255 + .5)
  end
  return part(5) << 16 | part(3) << 8 | part(1)
end

-- what a lane shows at part p of its length: the accent colour as the control would make it
local LANES = {
  gamma      = function(p) return hsv(200, .04, .72 - .56 * p) end,
  saturation = function(p) return hsv(194, p * .8, .55) end,
  tint       = function(p) return hsv((194 + (p - .5) * 360) % 360, .5, .58) end,
}

-- a fader with its rest in the default value instead of at the left
local function balance(x, y, w, part, rest, lane, hover)
  x = x + ox
  local top, bottom = px(y - 2), px(y + 2)
  for i = px(x), px(x + w) - 1 do
    colour(lane and LANES[lane]((i / S - x) / w) or C.line)
    gfx.rect(i, top, 1, bottom - top, 1)
  end
  if not lane and part ~= rest then
    local from, to = px(x + w * math.min(part, rest)), px(x + w * math.max(part, rest))
    colour(C.accent)
    gfx.rect(from, top, to - from, bottom - top, 1)
  end
  colour(C.dim)
  gfx.rect(px(x + w * rest), px(y + 6), math.max(1, px(1)), px(y + 10) - px(y + 6), 1)
  window(x + w * part, y, hover)
end

local LEFT, RIGHT = 1818584692, 1919379572     -- arrow keys, as gfx.getchar gives them
local dragged                                  -- the fader that is held by the mouse
local mouse_was = 0
local page = 1                                 -- 1 is Theme, 2 is Colours
local last_click, last_control = 0, nil         -- to notice a double-click
local focus, focus_shown = 1, false            -- Tab walks along the controls, space or Enter flips a
                                               -- switch and the arrow keys move a fader

local function frame(key)
  local mx, my = gfx.mouse_x / S, gfx.mouse_y / S
  local held = gfx.mouse_cap & 1 == 1
  local clicked = held and mouse_was == 0
  mouse_was = gfx.mouse_cap & 1
  local flip = focus_shown and (key == 32 or key == 13)
  local count = 0

  -- a switch with the area that reacts to the mouse; returns true when it is flipped
  local function control(x, y, on, enabled, ax, ay, aw, ah)
    count = count + 1
    local hover = enabled and mx - ox >= ax and mx - ox < ax + aw and my >= ay and my < ay + ah
    if focus_shown and focus == count then box(x - 5, y + 27, 54, 1, C.accent) end
    switch(x, y, on, hover, enabled)
    if clicked and hover then focus, focus_shown = count, false return true end
    return enabled and flip and focus == count
  end

  -- a fader with its name in front and its value behind it
  local function slider(option, y)
    count = count + 1
    local x, w, at = 142, 210, mx - ox
    local hover = at >= x - 12 and at < x + w + 12 and my >= y - 16 and my < y + 16
    if focus_shown and focus == count then box(28, y + 14, COLUMN - 44, 1, C.accent) end
    if clicked and hover then dragged, focus, focus_shown = option, count, false end
    if dragged == option then
      set_option(option, (at - x) / w * option.max, not held)      -- kept when the mouse lets go
      if not held then dragged = nil end
    elseif focus_shown and focus == count and (key == LEFT or key == RIGHT) then
      set_option(option, option.value + (key == LEFT and -option.step or option.step), true)
    end
    local off = option.value == 0
    text(option.name, 28, y - 9, 15, C.text)
    fader(x, y, w, option.value / option.max, hover or dragged == option, true)
    text(off and "off" or option.value .. option.unit, 378, y - 9, 15, off and C.dim or C.accent)
  end

  -- the same for a colour control. Near its default the handle falls into place
  local function colour_slider(control, y)
    count = count + 1
    local x, w, at = 142, 210, mx - ox
    local range = control.high - control.low
    local hover = at >= x - 12 and at < x + w + 12 and my >= y - 16 and my < y + 16
    if focus_shown and focus == count then box(28, y + 14, COLUMN - 44, 1, C.accent) end
    if clicked and hover then
      local now = r.time_precise()
      focus, focus_shown = count, false
      if last_control == control and now - last_click < .4 then
        set_colour(control, control.default, true)
        last_control = nil
      else
        dragged, last_control, last_click = control, control, now
        control.from = at
      end
    end
    if dragged == control then
      -- a click alone does not move it, or a double-click would make it jump first
      if control.from and math.abs(at - control.from) > 2 then control.from = nil end
      if not control.from then
        local value = control.low + (at - x) / w * range
        if math.abs(value - control.default) < range * .015 then value = control.default end
        set_colour(control, value, not held)
      end
      if not held then dragged = nil end
    elseif focus_shown and focus == count and (key == LEFT or key == RIGHT) then
      set_colour(control, control.value + (key == LEFT and -control.step or control.step), true)
    end
    local off = control.value == control.default
    text(control.name, 28, y - 9, 15, C.text)
    balance(x, y, w, (control.value - control.low) / range, (control.default - control.low) / range, control.lane, hover or dragged == control)
    text(control.show(control.value), 378, y - 9, 15, off and C.dim or C.accent)
  end

  -- a word on a small plate; returns true when it is pressed
  local function button(name, x, y, w, on, enabled)
    count = count + 1
    local hover = enabled and mx - ox >= x and mx - ox < x + w and my >= y - 13 and my < y + 13
    box(x, y - 13, w, 26, on and C.accentDark or hover and C.faint or C.line)
    if focus_shown and focus == count then box(x, y + 16, w, 1, C.accent) end
    text(name, x + 14, y - 9, 15, on and C.light or enabled and C.text or C.faint)
    if clicked and hover then focus, focus_shown = count, false return true end
    return enabled and flip and focus == count
  end

  -- a few words next to each other, one of them chosen
  local function choice(option, y)
    text(option.name, 28, y - 9, 15, C.text)
    for i, name in ipairs(option.choices) do
      if button(name, 142 + (i - 1) * 71, y, 68, option.value == i, true) then set_option(option, i, true) end
    end
  end

  find_options()
  local arc_loaded = GAP_SIDE.index ~= nil
  if not arc_loaded then dragged = nil end
  local NOT_LOADED = "Load TK Theme Arc to use this."
  local right_side = COLUMN - 62               -- where the switches stand in a column

  ox = 0
  box(0, 0, W, H, C.panel)
  logo(20, 29, 1.5, C.text)
  text("Settings", 98, 21, 17, C.dim)
  if button("Theme", W - 12 - 84 - 3 - 72, 31, 72, page == 1, true) then page = 1 end
  if button("Colours", W - 12 - 84, 31, 84, page == 2, true) then page = 2 end

  if page == 1 then

    -- Left column: lists
    box(12, 56, COLUMN - 12, 145, C.window)
    text("Lists on the tracks", 28, 70, 17, C.light)
    for i, list in ipairs(LISTS) do
      local y = 100 + (i - 1) * 38
      text(list.name, 28, y + 3, 15, C.text)
      if control(right_side, y, is_on(list.command), true, 12, y - 8, COLUMN - 12, 38) then r.Main_OnCommand(list.command, 0) end
    end

    -- Left column: compact layouts
    box(12, 209, COLUMN - 12, 145, C.window)
    text("Compact layouts", 28, 223, 17, C.light)
    for i, item in ipairs(LAYOUTS) do
      local y = 251 + (i - 1) * 36
      text(item.name, 28, y + 3, 15, arc_loaded and C.text or C.faint)
      if control(right_side, y, arc_loaded and in_use(item), arc_loaded, 12, y - 7, COLUMN - 12, 36) then set_layout(item, not in_use(item)) end
    end
    text(arc_loaded and "For a single track: right-click it, Set track layout." or NOT_LOADED, 28, 326, 14, C.dim)

    -- Right column: transport
    ox = COLUMN
    box(12, 56, COLUMN - 12, 145, C.window)
    text("Dark strip along the transport", 28, 70, 17, C.light)
    if arc_loaded then
      slider(GAP, 112)
      choice(GAP_SIDE, 148)
      text("Choose the side that faces the tracks.", 28, 173, 14, C.dim)
    else
      text(NOT_LOADED, 28, 98, 14, C.dim)
    end

    -- Right column: dark windows
    box(12, 209, COLUMN - 12, 145, C.window)
    text("Dark windows", 28, 223, 17, C.light)
    if control(right_side, 221, dark.on, IS_WINDOWS, 12, 209, COLUMN - 12, 145) then dark.switch() end
    text("REAPER's own windows in the colours of Arc: FX chain,", 28, 254, 14, C.dim)
    text("actions, preferences and menus.", 28, 272, 14, C.dim)
    if not IS_WINDOWS then
      text("Only available on Windows.", 28, 326, 14, C.dim)
    elseif dark.msg then
      text(dark.msg, 28, 326, 14, dark.warn and C.warn or C.accent)
    elseif dark.on then
      text("On. Switching off brings your earlier colours back.", 28, 326, 14, C.dim)
    elseif dark.mode == "0" then
      text("Off.", 28, 326, 14, C.dim)
    else
      text(dark.colours and "Now in use: the colours of another theme." or "Now in use: REAPER's own dark colours.", 28, 326, 14, C.dim)
    end

  else

    -- Both columns: the colour controls
    box(12, 56, W - 24, 158, C.window)
    text("Colour controls", 28, 70, 17, C.light)
    local available, changed = read_colour(PROJECT), false
    for _, item in ipairs(COLOURS) do
      if item ~= dragged then available = read_colour(item) and available end
      changed = changed or item.value ~= item.default
    end
    if available then
      for i, item in ipairs(COLOURS) do
        ox = i > 3 and COLUMN or 0
        colour_slider(item, 114 + (i - 1) % 3 * 36)
      end
      ox = 0
      if button("Reset", W - 12 - 16 - 68, 78, 68, false, changed) then reset_colours() end
    else
      text("This version of REAPER does not have them.", 28, 98, 14, C.dim)
    end

    -- Left column: track colour
    box(12, 222, COLUMN - 12, 132, C.window)
    text("Track colour", 28, 236, 17, C.light)
    if arc_loaded then
      slider(TINT_TCP, 274)
      slider(TINT_MCP, 304)
      if NAMES.index then
        text(NAMES.name, 28, 324, 15, C.text)
        if control(right_side, 321, NAMES.value > 0, true, 12, 319, COLUMN - 12, 35) then set_option(NAMES, 1 - NAMES.value, true) end
      end
    else
      text(NOT_LOADED, 28, 264, 14, C.dim)
    end

    -- Right column: the colours in the project
    ox = COLUMN
    box(12, 222, COLUMN - 12, 132, C.window)
    text("Colours in the project", 28, 236, 17, C.light)
    if available then
      text("Colour controls change these too", 28, 265, 15, C.text)
      if control(right_side, 262, PROJECT.value > 0, true, 12, 222, COLUMN - 12, 132) then set_colour(PROJECT, 1 - PROJECT.value, true) end
      text("The colours you gave to tracks and items follow the", 28, 298, 14, C.dim)
      text("controls above, so they match the theme.", 28, 316, 14, C.dim)
    end
    ox = 0
  end

  if key == 9 then                             -- Tab, or Shift+Tab to go back
    if focus_shown then focus = (focus - 1 + (gfx.mouse_cap & 8 == 8 and -1 or 1)) % count + 1 end
    focus_shown = true
  end

  gfx.update()
end

local function loop()
  local key = gfx.getchar()
  if key == -1 or key == 27 then gfx.quit() return end
  frame(key)
  r.defer(loop)
end

dark.read()
if IS_WINDOWS then dark.update() end
local mx, my = r.GetMousePosition()
local left, top, right, bottom = r.my_getViewport(0, 0, 0, 0, mx, my, mx, my, true)
gfx.init("TK Theme Arc", px(W), px(H), 0, math.floor((left + right - px(W)) / 2), math.floor((top + bottom - px(H)) / 2))
loop()
