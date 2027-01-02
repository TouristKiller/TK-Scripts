-- @description TK Theme Arc: settings
-- @author TouristKiller
-- @version 0.10.3
-- @about
--   The settings window of TK Theme Arc. A click on the logo in the transport opens it,
--   another click closes it. It needs no extensions, except for hiding the menu bar.
--
--   The page REAPER has things around the theme, mostly settings of REAPER itself, which are handy
--   to have here. The theme does not need any of them.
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
--   FX inserts and sends (REAPER)
--     Shows or hides the two lists on the track panels, the same as in REAPER's Options menu.
--
--   Inverted items
--     Waveforms in the track colour on a grey item, instead of light waveforms on an item in the
--     track colour. Inverted items are also more transparent. The theme file holds two numbers for
--     this (tinttcp and itembg_drawmode), which go before the setting in REAPER's Preferences. This
--     switch changes those numbers and loads the theme again.
--     An update of the theme brings the normal items back.
--
--   Hide the menu bar (REAPER, Windows only)
--     File, Edit, View and so on, above the toolbar. It needs TK Native Helper 1.1.0 or newer, from
--     ReaPack. The menu bar is back when REAPER starts again.
--
--   Dark windows (REAPER, Windows only)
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


---------------------------------------------------------------- inverted items: two numbers in the theme file

-- tinttcp says what gets the colour of a track, and it goes before REAPER's own setting.
-- itembg_drawmode is how solid an item is: 72%, or 55% when inverted. The old and the new text are
-- as long, and both files are in the theme as they are (not compressed), so only these digits and
-- the checksums of the two files change.
local NUMBERS = {
  { file = "rtconfig%.txt$", normal = "tinttcp 298",            inverted = "tinttcp 290" },
  { file = "%.reapertheme$", normal = "itembg_drawmode=178176", inverted = "itembg_drawmode=167168" },
}
local MARK = "transGapSide"                   -- only in the layout of Arc: other themes are left alone

local items = { on = false, msg = nil }

local crc_table
local function crc32(s)
  if not crc_table then
    crc_table = {}
    for i = 0, 255 do
      local c = i
      for _ = 1, 8 do c = c & 1 == 1 and c >> 1 ~ 0xEDB88320 or c >> 1 end
      crc_table[i] = c
    end
  end
  local c = 0xFFFFFFFF
  for i = 1, #s do c = c >> 8 ~ crc_table[(c ~ s:byte(i)) & 255] end
  return c ~ 0xFFFFFFFF
end

-- finds a file in a theme by way of the list at the end of a zip
local function find_file(zip, pattern)
  local finish = #zip < 22 and nil or zip:find("PK\5\6", math.max(1, #zip - 66000), true)
  if not finish then return nil end
  local entries, _, at = ("<I2I4I4"):unpack(zip, finish + 10)
  at = at + 1
  for _ = 1, entries do
    if zip:sub(at, at + 3) ~= "PK\1\2" then return nil end
    local method, _, crc, packed, size, name_len, extra, comment = ("<I2I4I4I4I4I2I2I2"):unpack(zip, at + 10)
    local name = zip:sub(at + 46, at + 45 + name_len)
    if name:lower():match(pattern) then
      local head = ("<I4"):unpack(zip, at + 42) + 1
      if method ~= 0 or packed ~= size or zip:sub(head, head + 3) ~= "PK\3\4" then return nil end
      local head_name, head_extra = ("<I2I2"):unpack(zip, head + 26)
      local first = head + 30 + head_name + head_extra
      local content = zip:sub(first, first + size - 1)
      if crc32(content) ~= crc then return nil end
      return { content = content, first = first, crc1 = head + 14, crc2 = at + 16 }    -- places in the zip
    end
    at = at + 46 + name_len + extra + comment
  end
end

local function put(s, at, new) return s:sub(1, at - 1) .. new .. s:sub(at + #new) end

-- the theme file, its content, and the two files in it with the place of their number
function items.look()
  local path = r.GetLastColorThemeFile()
  if path:lower():match("%.reapertheme$") then           -- REAPER can leave out the Zip of the name
    if r.file_exists(path) then return nil end           -- a theme in loose files
    path = path .. "Zip"
  end
  if not path:lower():match("%.reaperthemezip$") then return nil end
  local zip = read_file(path)
  if not zip then return nil end
  local files = {}
  for i, number in ipairs(NUMBERS) do
    local file = find_file(zip, number.file)
    if not file then return nil end
    file.at = file.content:find("\n" .. number.normal, 1, true) or file.content:find("\n" .. number.inverted, 1, true)
    if not file.at then return nil end
    file.at = file.at + 1
    files[i] = file
  end
  if not files[1].content:find(MARK, 1, true) then return nil end
  files.inverted = files[1].content:find("\n" .. NUMBERS[1].inverted, 1, true) ~= nil
  return path, zip, files
end

function items.read()
  local path, _, files = items.look()
  items.available = path ~= nil
  items.on = path ~= nil and files.inverted
end

function items.switch()
  local path, zip, files = items.look()
  if not path then items.read() return end
  local changed = zip
  for i, number in ipairs(NUMBERS) do
    local file = files[i]
    local content = put(file.content, file.at, files.inverted and number.normal or number.inverted)
    local crc = ("<I4"):pack(crc32(content))
    changed = put(put(put(changed, file.first, content), file.crc1, crc), file.crc2, crc)
  end
  items.msg = nil
  if write_file(path, changed) then
    r.OpenColorThemeFile(r.GetLastColorThemeFile())
  else
    write_file(path, zip)                      -- back to how it was
    items.msg = "Could not write the theme file. Nothing was changed."
  end
  items.read()
end


---------------------------------------------------------------- the menu bar of REAPER: TK Native Helper does it

local menu = { available = IS_WINDOWS and r.TK_SetMainMenuVisible ~= nil and r.TK_IsMainMenuVisible ~= nil }

function menu.hidden() return menu.available and not r.TK_IsMainMenuVisible() end
function menu.switch() r.TK_SetMainMenuVisible(menu.hidden()) end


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
  items.read()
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
local page = 1                                 -- 1 is Theme, 2 is Colours, 3 is REAPER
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
  if button("Theme", W - 12 - 78 - 3 - 84 - 3 - 72, 31, 72, page == 1, true) then page = 1 end
  if button("Colours", W - 12 - 78 - 3 - 84, 31, 84, page == 2, true) then page = 2 end
  if button("REAPER", W - 12 - 78, 31, 78, page == 3, true) then page = 3 end

  if page == 1 then

    -- Left column: compact layouts
    box(12, 56, COLUMN - 12, 145, C.window)
    text("Compact layouts", 28, 70, 17, C.light)
    for i, item in ipairs(LAYOUTS) do
      local y = 98 + (i - 1) * 36
      text(item.name, 28, y + 3, 15, arc_loaded and C.text or C.faint)
      if control(right_side, y, arc_loaded and in_use(item), arc_loaded, 12, y - 7, COLUMN - 12, 36) then set_layout(item, not in_use(item)) end
    end
    text(arc_loaded and "For a single track: right-click it, Set track layout." or NOT_LOADED, 28, 173, 14, C.dim)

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

    -- Both columns: track colour
    ox = 0
    box(12, 209, W - 24, 145, C.window)
    text("Track colour", 28, 223, 17, C.light)
    if arc_loaded then
      slider(TINT_TCP, 265)
      slider(TINT_MCP, 301)
      text("Behind the faders, from none to strong.", 28, 326, 14, C.dim)
      if NAMES.index then
        ox = COLUMN
        text(NAMES.name, 28, 256, 15, C.text)
        if control(right_side, 253, NAMES.value > 0, true, 12, 246, COLUMN - 12, 38) then set_option(NAMES, 1 - NAMES.value, true) end
        text("A light shade of it, on the tracks and in the mixer.", 28, 283, 14, C.dim)
        ox = 0
      end
    else
      text(NOT_LOADED, 28, 251, 14, C.dim)
    end

  elseif page == 2 then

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

    -- Both columns: the colours in the project
    box(12, 222, W - 24, 132, C.window)
    text("Colours in the project", 28, 236, 17, C.light)
    if available then
      text("Colour controls change these too", 28, 265, 15, C.text)
      if control(W - 74, 262, PROJECT.value > 0, true, 12, 222, W - 24, 132) then set_colour(PROJECT, 1 - PROJECT.value, true) end
      text("The colours you gave to tracks and items follow the controls above, so they match the theme.", 28, 298, 14, C.dim)
    end

  else

    -- Left column: lists
    box(12, 56, COLUMN - 12, 145, C.window)
    text("Lists on the tracks", 28, 70, 17, C.light)
    for i, list in ipairs(LISTS) do
      local y = 100 + (i - 1) * 38
      text(list.name, 28, y + 3, 15, C.text)
      if control(right_side, y, is_on(list.command), true, 12, y - 8, COLUMN - 12, 38) then r.Main_OnCommand(list.command, 0) end
    end

    -- Left column: items
    box(12, 209, COLUMN - 12, 145, C.window)
    text("Items", 28, 223, 17, C.light)
    text("Inverted", 28, 256, 15, items.available and C.text or C.faint)
    if control(right_side, 253, items.on, items.available, 12, 246, COLUMN - 12, 38) then items.switch() end
    text("Waveforms in the track colour, on a grey item.", 28, 283, 14, C.dim)
    if items.msg or not items.available then
      text(items.msg or arc_loaded and "Only with the theme as one file (ReaperThemeZip)." or NOT_LOADED, 28, 326, 14, items.msg and C.warn or C.dim)
    end

    -- Right column: the menu bar
    ox = COLUMN
    box(12, 56, COLUMN - 12, 145, C.window)
    text("Menu bar", 28, 70, 17, C.light)
    text("Hide the menu bar", 28, 103, 15, menu.available and C.text or C.faint)
    if control(right_side, 100, menu.hidden(), menu.available, 12, 92, COLUMN - 12, 38) then menu.switch() end
    text(not IS_WINDOWS and "Only available on Windows."
      or not menu.available and "Needs TK Native Helper 1.1.0 or newer, from ReaPack."
      or "File, Edit, View and so on. Back when REAPER restarts.", 28, 130, 14, C.dim)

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
