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
