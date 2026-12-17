-- @noindex
-- TK Theme Bit's colours for the other TK scripts. Those with "Follow TK Theme" on read
-- Data/TK Theme/palette.txt (colours by role) and look again when an ExtState counter moves.
-- TK Theme's settings window writes that file for its own looks; this does it for Bit.
-- Used by Bit's windows, and by TK_Theme_Bit_Launcher_Repair.lua in the background while they
-- are closed: PAL.watch(), which only does something when another theme is loaded or the file
-- was rewritten.
local r = reaper
local PAL = {}

local SECTION = "TK Theme Palette"
PAL.NAME = "TK Theme Bit"
-- the greys and the orange of Bit's own panels
PAL.ROLES = {
  { "panel", 0x242424 }, { "base", 0x171717 }, { "raised", 0x363636 }, { "glass", 0x0A0A0A },
  { "ink", 0xFFFFFF }, { "text", 0xE6E6E6 }, { "dim", 0x5E5E5E }, { "soft", 0x9A9A9A },
  { "accent", 0xFF6000 }, { "warn", 0xECC61A }, { "danger", 0xE23030 },
}

local function dir() return r.GetResourcePath() .. "/Data/TK Theme" end

local function read()
  local f = io.open(dir() .. "/palette.txt", "rb")
  if not f then return "" end
  local s = f:read("a") or ""
  f:close()
  return s
end

local function write(text)
  r.RecursiveCreateDirectory(dir(), 0)
  local f = io.open(dir() .. "/palette.txt", "wb")
  if not f then return false end
  f:write(text)
  f:close()
  r.SetExtState(SECTION, "rev", tostring(r.time_precise()), false)
  return true
end

local function text_of(theme, mode, roles)
  local t = { "theme=" .. theme, "mode=" .. mode }
  for _, c in ipairs(roles) do t[#t + 1] = ("%s=#%06x"):format(c[1], c[2]) end
  return table.concat(t, "\n") .. "\n"
end

-- TK Theme Dark / Light: their colours as TK Theme's settings window works them out
-- (TK_Theme_Palette.lua there: keep the two the same)
local function tk_theme_text(theme)
  local function rgb(key, fallback)
    local c = r.GetThemeColor(key, 0)
    if not c or c == -1 then return fallback end
    local R, G, B = r.ColorFromNative(c & 0xFFFFFF)
    return (R << 16) | (G << 8) | B
  end
  local function mix(a, b, t)
    local out = 0
    for s = 16, 0, -8 do
      local x, y = (a >> s) & 255, (b >> s) & 255
      out = out | (math.floor(x + (y - x) * t + 0.5) << s)
    end
    return out
  end
  local panel, ink, dim = rgb("col_main_bg2", 0x252930), rgb("genlist_selfg", 0xC6F1FF), rgb("col_tl_fg2", 0x3A5662)
  local lum = (((panel >> 16) & 255) * 299 + ((panel >> 8) & 255) * 587 + (panel & 255) * 114) / 1000
  return text_of(theme, lum > 128 and "light" or "dark", {
    { "panel", panel }, { "base", rgb("col_tracklistbg", 0x16191E) }, { "raised", rgb("col_seltrack", 0x2F343C) },
    { "glass", rgb("col_main_editbk", 0x0A1115) }, { "ink", ink }, { "text", rgb("genlist_fg", 0xA3CAD8) },
    { "dim", dim }, { "soft", mix(dim, ink, 0.45) }, { "accent", rgb("genlist_hilite", 0x36B9FF) },
    { "warn", 0xFFB22E }, { "danger", rgb("col_vuclip", 0xFF3B6B) },
  })
end

-- Any other REAPER theme. Its own colours are only a hint: many themes leave the list and text
-- colours at something nobody sees, so the panel's grey and tint and the accent come from the
-- theme, and the steps between them are ours, always far enough apart to read.
local function any_theme_text(theme)
  local function get(key)
    local c = r.GetThemeColor(key, 0)
    if not c or c == -1 then return nil end
    return { r.ColorFromNative(c & 0xFFFFFF) }
  end
  local function lum(c) return (c[1] * 299 + c[2] * 587 + c[3] * 114) / 1000 end
  local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
  local K, W = { 0, 0, 0 }, { 255, 255, 255 }
  -- a colour at a certain brightness, its tint kept
  local function at(c, l)
    local now = lum(c)
    if now > l then return mix(K, c, l / math.max(now, 1)) end
    return mix(c, W, (l - now) / math.max(255 - now, 1))
  end
  local function sat(c) local mx = math.max(c[1], c[2], c[3]) return mx > 0 and (mx - math.min(c[1], c[2], c[3])) / mx or 0 end
  local panel = get("col_main_bg2") or { 0x33, 0x33, 0x33 }
  local l = lum(panel)
  local light = l > 128
  if l > 100 and l < 160 then                                -- (a middle grey: the arrange view decides)
    light = lum(get("col_arrangebg") or panel) > 128
  end
  if light then panel = at(panel, math.max(l, 196))          -- (a middle grey leaves no room for text)
  else panel = at(panel, math.min(math.max(l, 24), 66)) end
  l = lum(panel)
  -- the accent: the first of these with a real colour
  local accent, grey, tinted
  for _, k in ipairs { "col_toolbar_text_on", "genlist_selbg", "col_cursor", "playcursor_color", "col_tl_bgsel" } do
    local c = get(k)
    if c and sat(c) >= 0.4 and math.max(c[1], c[2], c[3]) >= 90 then accent = c break end
    if c and math.max(c[1], c[2], c[3]) >= 90 then
      grey = grey or c
      if sat(c) >= 0.2 then tinted = true end
    end
  end
  -- a theme of greys only: a grey of its own, light on dark and dark on light. Else Bit's orange
  if not accent and grey and not tinted then accent = at(grey, light and 84 or 196) end
  accent = accent or { 0xFF, 0x6A, 0x10 }
  if sat(accent) > 0.9 and math.max(accent[1], accent[2], accent[3]) > 240 and lum(accent) > 149 then   -- (neon: too loud on whole keys)
    local g = lum(accent)
    accent = mix(mix(accent, { g, g, g }, 0.4), K, 0.14)
  end
  if light then accent = at(accent, math.min(lum(accent), 125)) else accent = at(accent, math.max(lum(accent), l + 70)) end
  local tint = get("col_main_text2") or W
  local text = light and at(tint, 46) or at(tint, 200)
  local ink = light and at(tint, 18) or at(tint, 240)
  local dim = mix(panel, text, light and 0.34 or 0.22)
  local base = get("col_tracklistbg") or panel
  if light then base = mix(panel, K, 0.06)
  elseif lum(base) > l * 0.8 or lum(base) < l * 0.4 then base = mix(K, panel, 0.64) end
  local function hex(c)
    local v = 0
    for i = 1, 3 do v = v << 8 | math.max(0, math.min(255, math.floor(c[i] + 0.5))) end
    return v
  end
  return text_of(theme, light and "light" or "dark", {
    { "panel", hex(panel) }, { "base", hex(base) }, { "raised", hex(mix(panel, W, light and 0.5 or 0.1)) },
    { "glass", hex(light and mix(panel, W, 0.6) or mix(K, base, 0.6)) }, { "ink", hex(ink) }, { "text", hex(text) },
    { "dim", hex(dim) }, { "soft", hex(mix(dim, ink, 0.45)) }, { "accent", hex(accent) },
    { "warn", 0xFFB22E }, { "danger", 0xFF3B6B },
  })
end
PAL.any_text = any_theme_text

PAL.theme_text = tk_theme_text                  -- (TK_Theme_Bit_Skin.lua: Bit's windows in those colours)

-- Bit loaded: its colours go in the file. Another TK Theme loaded while the file still has
-- Bit's: that theme's colours go in. Any other theme, or a file that is right: nothing.
function PAL.sync()
  local theme = (r.GetLastColorThemeFile() or ""):match("([^\\/]+)%.ReaperTheme") or ""
  if not theme:find("TK Theme", 1, true) then return false end
  local now = read()
  if theme:find(PAL.NAME, 1, true) then
    local mine = text_of(PAL.NAME, "dark", PAL.ROLES)
    return now ~= mine and write(mine) or false
  end
  if not now:find("theme=" .. PAL.NAME, 1, true) then return false end
  return write(tk_theme_text(theme))
end

local seen
function PAL.watch()
  local theme = r.GetLastColorThemeFile() or ""
  local key = theme .. "|" .. r.GetExtState(SECTION, "rev")
  if key == seen then return end
  PAL.sync()
  seen = theme .. "|" .. r.GetExtState(SECTION, "rev")
end

return PAL
