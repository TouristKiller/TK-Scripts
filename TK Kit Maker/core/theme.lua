local r = reaper

local M = {}

local THEMES = {
  -- The look the window was designed in, shared with TK GTR2MIDI and TK
  -- ChordGun. The other palettes are the ones Kit Maker always had.
  {
    name = "Studio",
    colors = {
      window_bg = 0x161719FF, child_bg = 0x1D1F22FF, popup_bg = 0x1D1F22FF,
      frame_bg = 0x202226FF, frame_hover = 0x2B2D31FF, frame_active = 0x34373CFF,
      header = 0x2B2D31FF, header_hover = 0x34373CFF, separator = 0x2A2C30FF, border = 0x2E3135FF,
      text = 0xEBE7DFFF, text_dim = 0x9A9CA1FF, text_faint = 0x76797FFF,
      accent = 0xF0A43AFF, accent_hover = 0xFFB854FF, accent_soft = 0x4A3820FF, accent_dim = 0x33291BFF,
      success = 0x8FD4A8FF, warning = 0xE0904AFF, danger = 0xE5484DFF,
      card_bg = 0x1D1F22FF, card_border = 0x2A2C30FF,
      bar = 0x131416FF, well = 0x121315FF, seg_on = 0x2B2D31FF,
      step_a = 0x2A2C31FF, step_b = 0x222428FF, on_accent = 0x1A1306FF,
    },
  },
  {
    name = "Midnight",
    colors = {
      window_bg = 0x14171CFF, child_bg = 0x1A1E24FF, popup_bg = 0x1A1E24FF,
      frame_bg = 0x232A33FF, frame_hover = 0x2C3540FF, frame_active = 0x33404FFF,
      header = 0x232A33FF, header_hover = 0x2C3540FF, separator = 0x2E3641FF, border = 0x2E3641FF,
      text = 0xE7ECF2FF, text_dim = 0x8794A3FF, text_faint = 0x5C6675FF,
      accent = 0x6FA0F5FF, accent_hover = 0x86B2FBFF, accent_soft = 0x2A4470FF, accent_dim = 0x1E3050FF,
      success = 0x8BD17CFF, warning = 0xE6B450FF, danger = 0xF07178FF,
      card_bg = 0x1E232BFF, card_border = 0x2B333EFF,
    },
  },
  {
    name = "Graphite",
    colors = {
      window_bg = 0x17181AFF, child_bg = 0x1D1F22FF, popup_bg = 0x1D1F22FF,
      frame_bg = 0x26292EFF, frame_hover = 0x30343AFF, frame_active = 0x3A3F46FF,
      header = 0x26292EFF, header_hover = 0x30343AFF, separator = 0x33373DFF, border = 0x33373DFF,
      text = 0xEDEEF0FF, text_dim = 0x9AA0A6FF, text_faint = 0x646A70FF,
      accent = 0x4FD1C5FF, accent_hover = 0x6BE3D8FF, accent_soft = 0x1E4A47FF, accent_dim = 0x163533FF,
      success = 0x86D98EFF, warning = 0xE7C05EFF, danger = 0xEC7A80FF,
      card_bg = 0x212327FF, card_border = 0x31353BFF,
    },
  },
  {
    name = "Nord",
    colors = {
      window_bg = 0x2E3440FF, child_bg = 0x323947FF, popup_bg = 0x323947FF,
      frame_bg = 0x3B4252FF, frame_hover = 0x434C5EFF, frame_active = 0x4C566AFF,
      header = 0x3B4252FF, header_hover = 0x434C5EFF, separator = 0x4C566AFF, border = 0x434C5EFF,
      text = 0xECEFF4FF, text_dim = 0xA7B0C0FF, text_faint = 0x6E778AFF,
      accent = 0x88C0D0FF, accent_hover = 0x9FD0DEFF, accent_soft = 0x3B5364FF, accent_dim = 0x2C3E4BFF,
      success = 0xA3BE8CFF, warning = 0xEBCB8BFF, danger = 0xBF616AFF,
      card_bg = 0x353D4CFF, card_border = 0x4C566AFF,
    },
  },
  {
    name = "Rose Pine",
    colors = {
      window_bg = 0x232136FF, child_bg = 0x2A273FFF, popup_bg = 0x2A273FFF,
      frame_bg = 0x322F48FF, frame_hover = 0x393552FF, frame_active = 0x44415EFF,
      header = 0x322F48FF, header_hover = 0x393552FF, separator = 0x44415EFF, border = 0x393552FF,
      text = 0xE0DEF4FF, text_dim = 0x908CAAFF, text_faint = 0x6E6A86FF,
      accent = 0xC4A7E7FF, accent_hover = 0xD3BCEFFF, accent_soft = 0x423A5AFF, accent_dim = 0x322C46FF,
      success = 0x9CCFD8FF, warning = 0xF6C177FF, danger = 0xEB6F92FF,
      card_bg = 0x2E2B44FF, card_border = 0x44415EFF,
    },
  },
  {
    name = "Forest",
    colors = {
      window_bg = 0x121A15FF, child_bg = 0x18211BFF, popup_bg = 0x18211BFF,
      frame_bg = 0x1F2B23FF, frame_hover = 0x28362CFF, frame_active = 0x314235FF,
      header = 0x1F2B23FF, header_hover = 0x28362CFF, separator = 0x2E3D31FF, border = 0x2E3D31FF,
      text = 0xE6EFE7FF, text_dim = 0x8DA091FF, text_faint = 0x5F7264FF,
      accent = 0x6FD08CFF, accent_hover = 0x8ADDA1FF, accent_soft = 0x244A32FF, accent_dim = 0x193626FF,
      success = 0x8BD17CFF, warning = 0xE0BE6EFF, danger = 0xE87F79FF,
      card_bg = 0x1B241DFF, card_border = 0x2C3A2FFF,
    },
  },
  {
    name = "Amber",
    colors = {
      window_bg = 0x1A1613FF, child_bg = 0x211C17FF, popup_bg = 0x211C17FF,
      frame_bg = 0x2C251EFF, frame_hover = 0x372E25FF, frame_active = 0x42372CFF,
      header = 0x2C251EFF, header_hover = 0x372E25FF, separator = 0x3A3128FF, border = 0x3A3128FF,
      text = 0xF0E9E1FF, text_dim = 0xA89A8AFF, text_faint = 0x74685BFF,
      accent = 0xE8A44CFF, accent_hover = 0xF2B968FF, accent_soft = 0x4E3A20FF, accent_dim = 0x382916FF,
      success = 0xA9C97EFF, warning = 0xE8C24CFF, danger = 0xE8776BFF,
      card_bg = 0x241E18FF, card_border = 0x3A3128FF,
    },
  },
  {
    name = "Dark",
    colors = {
      window_bg = 0x0E0E0FFF, child_bg = 0x151517FF, popup_bg = 0x151517FF,
      frame_bg = 0x1C1C1FFF, frame_hover = 0x26262AFF, frame_active = 0x303035FF,
      header = 0x1C1C1FFF, header_hover = 0x26262AFF, separator = 0x2A2A2FFF, border = 0x2A2A2FFF,
      text = 0xEDEDEFFF, text_dim = 0x9496A0FF, text_faint = 0x5E606AFF,
      accent = 0x5A8DEFFF, accent_hover = 0x74A2F5FF, accent_soft = 0x24324FFF, accent_dim = 0x1A2438FF,
      success = 0x8BD17CFF, warning = 0xE6B450FF, danger = 0xF07178FF,
      card_bg = 0x161618FF, card_border = 0x28282DFF,
    },
  },
  {
    name = "Light",
    colors = {
      window_bg = 0xF2F3F5FF, child_bg = 0xE9EBEEFF, popup_bg = 0xFFFFFFFF,
      frame_bg = 0xFFFFFFFF, frame_hover = 0xE7EAEEFF, frame_active = 0xDBE0E6FF,
      header = 0xE4E7EBFF, header_hover = 0xD8DCE2FF, separator = 0xD0D4DAFF, border = 0xC9CED5FF,
      text = 0x1E2229FF, text_dim = 0x5A6270FF, text_faint = 0x99A0AAFF,
      accent = 0x2F6FE0FF, accent_hover = 0x1F5FD0FF, accent_soft = 0x2F6FE0FF, accent_dim = 0xD8E4FBFF,
      success = 0x2F9E52FF, warning = 0xC98A16FF, danger = 0xD64550FF,
      card_bg = 0xFFFFFFFF, card_border = 0xD8DCE2FF,
    },
  },
}

local function mix(a, b, t)
  local out = 0
  for _, shift in ipairs({ 24, 16, 8 }) do
    local x, y = (a >> shift) & 0xFF, (b >> shift) & 0xFF
    out = out | (math.floor(x + (y - x) * t + 0.5) << shift)
  end
  return out | 0xFF
end
M.mix = mix

local function luma(c)
  return 0.299 * ((c >> 24) & 0xFF) + 0.587 * ((c >> 16) & 0xFF) + 0.114 * ((c >> 8) & 0xFF)
end

-- The colours the Machine page asks for that the older palettes never named.
-- Worked out from the ones they do have, so a palette written before any of
-- this existed still gets a bar, a well and steps that belong to it.
-- A colour per kind of drum, so a lane and its pad are found by eye.
local FAMILY = { kick = 0xE5484DFF, snare = 0x9B8CF2FF, hat = 0x3FB7C9FF, tom = 0x8FD4A8FF, perc = 0x6E9BEAFF }

local function complete(c)
  local light = luma(c.window_bg) > 128
  local ink = light and 0x000000FF or 0xFFFFFFFF
  c.light = light
  c.family = {}
  for kind, colour in pairs(FAMILY) do c.family[kind] = light and mix(colour, 0x000000FF, 0.22) or colour end
  c.bar = c.bar or mix(c.window_bg, 0x000000FF, light and 0.04 or 0.18)
  c.well = c.well or (light and mix(c.card_bg, 0x000000FF, 0.06) or mix(c.window_bg, 0x000000FF, 0.22))
  c.seg_on = c.seg_on or (light and mix(c.frame_bg, c.accent, 0.16) or mix(c.frame_bg, 0xFFFFFFFF, 0.08))
  c.step_a = c.step_a or mix(c.card_bg, ink, light and 0.13 or 0.09)
  c.step_b = c.step_b or mix(c.card_bg, ink, light and 0.07 or 0.04)
  c.on_accent = c.on_accent or (luma(c.accent) > 130 and 0x14110AFF or 0xFFFFFFFF)
  -- Text on a soft accent, which the Light palette keeps as dark as its accent.
  c.on_soft = c.on_soft or (luma(c.accent_soft) > 130 and 0x14110AFF or 0xFFFFFFFF)
  -- The loudest text: white on dark, near black on light.
  c.bright = c.bright or (light and 0x101114FF or 0xFFFFFFFF)
  return c
end

-- ---------------------------------------------------------------------------
-- Following TK Theme
--
-- TK Theme writes the colours of the theme it just applied to
-- Data/TK Theme/palette.txt and raises a revision number in ExtState. Reading
-- the file again when that number moves is what makes the window change colour
-- with REAPER while it is open.
-- ---------------------------------------------------------------------------
local FOLLOW = "TK Theme"
local follow = { rev = nil, colors = nil }

function M.parse_palette(text)
  local roles = {}
  for line in tostring(text or ""):gmatch("[^\r\n]+") do
    local key, hex = line:match("^%s*(%w+)%s*=%s*#(%x%x%x%x%x%x)")
    if key then
      roles[key:lower()] = (tonumber(hex, 16) << 8) | 0xFF
    else
      local mode = line:match("^%s*mode%s*=%s*(%a+)")
      if mode then roles.mode = mode:lower() end
    end
  end
  if not (roles.panel and roles.base and roles.text and roles.accent) then return nil end
  return roles
end

-- TK Theme's roles, put to work here: cards are its base, fields its glass and
-- pills its raised.
function M.colors_from_roles(p)
  local light = p.mode == "light" or (p.mode == nil and luma(p.panel) > 128)
  local ink = light and 0x000000FF or 0xFFFFFFFF
  local card = light and mix(p.panel, 0xFFFFFFFF, 0.45) or p.base
  local pill = p.raised or mix(p.panel, ink, 0.06)
  local border = mix(pill, ink, light and 0.14 or 0.09)
  local dim = p.soft or mix(p.text, card, 0.35)
  return complete({
    window_bg = p.panel, child_bg = card, popup_bg = mix(card, pill, 0.6),
    frame_bg = pill, frame_hover = mix(pill, ink, 0.08), frame_active = mix(pill, ink, 0.14),
    header = mix(pill, ink, 0.06), header_hover = mix(pill, ink, 0.12),
    separator = mix(card, ink, 0.10), border = border,
    text = p.text, text_dim = dim, text_faint = p.dim and mix(dim, p.dim, 0.6) or mix(dim, card, 0.4),
    accent = p.accent, accent_hover = mix(p.accent, 0xFFFFFFFF, 0.18),
    accent_soft = mix(card, p.accent, light and 0.30 or 0.26), accent_dim = mix(card, p.accent, 0.16),
    success = light and 0x1F7A45FF or 0x8FD4A8FF, warning = p.warn or 0xE0904AFF, danger = p.danger or 0xE5484DFF,
    card_bg = card, card_border = mix(card, ink, light and 0.12 or 0.08),
    well = p.glass, bright = p.ink,
  })
end

local function follow_colors()
  local rev = r.GetExtState("TK Theme Palette", "rev")
  if follow.rev == rev and follow.colors ~= nil then return follow.colors or nil end
  follow.rev = rev
  follow.colors = false
  local dir = r.GetResourcePath and r.GetResourcePath() or ""
  local f = io.open(dir .. "/Data/TK Theme/palette.txt", "r")
  if f then
    local roles = M.parse_palette(f:read("a"))
    f:close()
    if roles then follow.colors = M.colors_from_roles(roles) end
  end
  return follow.colors or nil
end

M.palettes = {}
M.theme_names = {}
for _, def in ipairs(THEMES) do
  M.palettes[def.name] = complete(def.colors)
  M.theme_names[#M.theme_names + 1] = def.name
end
-- Second in the list, right after the look it stands in for when TK Theme is
-- not installed.
table.insert(M.theme_names, 2, FOLLOW)

M.current = M.theme_names[1]
M.colors = M.palettes[M.current]

local EXT_SECTION = "TK_Kit_Maker"
local EXT_KEY = "theme"
-- Set once a theme was chosen, or kept, in the redrawn window.
local LOOK_KEY = "look"

local function apply(name)
  M.current = name
  M.colors = M.palettes[name] or follow_colors() or M.palettes["Studio"]
end

function M.set_theme(name)
  if M.palettes[name] or name == FOLLOW then
    apply(name)
    r.SetExtState(EXT_SECTION, EXT_KEY, name, true)
  end
end

local function load_saved()
  -- The redrawn window opens in the look it was drawn for, once. Whatever is
  -- picked after that stays picked.
  if r.GetExtState(EXT_SECTION, LOOK_KEY) ~= "2" then
    r.SetExtState(EXT_SECTION, LOOK_KEY, "2", true)
    M.set_theme("Studio")
    return
  end
  local saved = r.GetExtState(EXT_SECTION, EXT_KEY)
  if M.palettes[saved] or saved == FOLLOW then apply(saved) end
end

-- ---------------------------------------------------------------------------
-- Fonts
--
-- Shipped with the script (fonts/, SIL Open Font Licence) so the window is the
-- same width on every machine. A missing file falls back to the system's own
-- sans-serif rather than to no text.
-- ---------------------------------------------------------------------------
local FACES = {
  body  = { "BarlowSemiCondensed-Medium.ttf",   15 },
  bold  = { "BarlowSemiCondensed-SemiBold.ttf", 15 },
  small = { "BarlowSemiCondensed-Medium.ttf",   13 },
  tiny  = { "BarlowSemiCondensed-Medium.ttf",   11 },
  cap   = { "BarlowSemiCondensed-SemiBold.ttf", 14 },
  h1    = { "BarlowSemiCondensed-Bold.ttf",     22 },
  h2    = { "BarlowSemiCondensed-Bold.ttf",     17 },
  logo  = { "BarlowSemiCondensed-Bold.ttf",     18 },
  mono  = { "JetBrainsMono-Medium.ttf",         11 },
}

-- Where the capitals sit in a line, as shares of its height: their middle, for
-- centring, and the baseline, for lining up two sizes.
local METRICS = {
  Barlow    = { mid = (1000 - 350) / 1200, base = 1000 / 1200 },
  JetBrains = { mid = (1020 - 365) / 1320, base = 1020 / 1320 },
  other     = { mid = 0.5, base = 0.8 },
}

local fonts = { ctx = nil }

-- ReaImGui 0.10 takes a font file through a function of its own; before that
-- one function took either a file or a family name.
local function load_font(ctx, file, size)
  if not r.ImGui_CreateFont then return nil end
  local path = (M.font_dir or "") .. file
  local font, real
  if M.font_dir and r.file_exists and r.file_exists(path) then
    local ok
    if r.ImGui_CreateFontFromFile then
      ok, font = pcall(r.ImGui_CreateFontFromFile, path)
    else
      ok, font = pcall(r.ImGui_CreateFont, path, size)
    end
    if not ok then font = nil end
    real = font ~= nil
  end
  if not font then
    local ok
    ok, font = pcall(r.ImGui_CreateFont, "sans-serif", size)
    if not ok then return nil end
  end
  if r.ImGui_Attach then pcall(r.ImGui_Attach, ctx, font) end
  return font, real and METRICS[file:match("^(Barlow)") or file:match("^(JetBrains)") or "other"] or METRICS.other
end

local function ensure_fonts(ctx)
  if fonts.ctx == ctx and fonts.attempted then return end
  fonts = { ctx = ctx, attempted = true }
  local shared = {}
  for key, def in pairs(FACES) do
    -- From 0.10 on a font has no size of its own, so one object serves every
    -- size its file is used at.
    local id = r.ImGui_CreateFontFromFile and def[1] or (def[1] .. def[2])
    if not shared[id] then
      local font, metrics = load_font(ctx, def[1], def[2])
      shared[id] = { font = font, metrics = metrics }
    end
    fonts[key] = { font = shared[id].font, size = def[2], metrics = shared[id].metrics or METRICS.other }
  end
end

function M.init(ctx, script_path)
  if script_path and not M.font_dir then M.font_dir = script_path .. "fonts/" end
  ensure_fonts(ctx)
  if not M._loaded then
    load_saved()
    M._loaded = true
  end
  if M.current == FOLLOW then M.colors = follow_colors() or M.palettes["Studio"] end
end

local function push_font(ctx, key)
  local f = fonts[key]
  if f and f.font and r.ImGui_PushFont then
    local ok = pcall(r.ImGui_PushFont, ctx, f.font, f.size)
    if ok then return true end
  end
  return false
end

-- What the drawing helpers in ui/studio.lua need to place text by hand.
function M.font(key) return fonts[key] or fonts.body end
M.push_face = push_font

function M.push_h1(ctx) return push_font(ctx, "h1") end
function M.push_h2(ctx) return push_font(ctx, "h2") end
function M.push_small(ctx) return push_font(ctx, "small") end
function M.push_tiny(ctx) return push_font(ctx, "tiny") end
function M.push_body(ctx) return push_font(ctx, "body") end
function M.pop_font(ctx, pushed)
  if pushed and r.ImGui_PopFont then pcall(r.ImGui_PopFont, ctx) end
end

function M.push(ctx)
  local c = M.colors
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(),        c.window_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(),         c.child_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PopupBg(),         c.popup_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TitleBg(),         c.popup_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TitleBgActive(),   c.popup_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBg(),         c.frame_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgHovered(),  c.frame_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_FrameBgActive(),   c.frame_active)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(),          c.border)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Separator(),       c.separator)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(),            c.text)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TextDisabled(),    c.text_faint)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(),          c.frame_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(),   c.frame_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(),    c.accent_soft)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Header(),          c.header)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderHovered(),   c.header_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_HeaderActive(),    c.accent_soft)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_CheckMark(),       c.accent)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrab(),      c.accent)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_SliderGrabActive(),c.accent_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableHeaderBg(),   c.frame_bg)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableBorderLight(),c.separator)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableBorderStrong(),c.separator)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_TableRowBgAlt(),   0xFFFFFF08)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_PlotHistogram(),   c.accent)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarBg(),     0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarGrab(),   c.frame_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ScrollbarGrabHovered(), c.accent_soft)

  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowRounding(), 8)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ChildRounding(), 8)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabRounding(), 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_TabRounding(), 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarRounding(), 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), 11)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 16, 14)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 9, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), 9, 8)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemInnerSpacing(), 7, 6)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_CellPadding(), 8, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), 1)
  -- ImGui's own values, said here so that they grow along (core/zoom.lua).
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_IndentSpacing(), 21)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_GrabMinSize(), 12)

  -- ImGui draws a rectangle around whatever its own keyboard navigation has
  -- focused. Kit Maker moves the selection itself, so that rectangle sits next
  -- to the real selection saying something different -- two highlights, one of
  -- which means nothing here. It is turned off rather than restyled.
  --
  -- Counted separately because the name changed: newer Dear ImGui calls it
  -- NavCursor, older ones NavHighlight, and a push that did not happen with a
  -- pop that does would unbalance the whole stack.
  local extra = 0
  local nav = r.ImGui_Col_NavCursor or r.ImGui_Col_NavHighlight
  if nav then
    r.ImGui_PushStyleColor(ctx, nav(), 0x00000000)
    extra = 1
  end

  return { colors = 29 + extra, vars = 16 }
end

function M.pop(ctx, stack)
  if stack and stack.vars and stack.vars > 0 then r.ImGui_PopStyleVar(ctx, stack.vars) end
  if stack and stack.colors and stack.colors > 0 then r.ImGui_PopStyleColor(ctx, stack.colors) end
end

-- Numbered circle in front of a section title, for pages that walk the user
-- through a fixed order. Shared so Explosion and Builder speak the same
-- language instead of one numbering its steps and the other not.
function M.step_badge(ctx, n)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local size = 20
  r.ImGui_DrawList_AddCircleFilled(dl, x + size * 0.5, y + size * 0.5 + 1, size * 0.5, M.colors.accent_soft)
  r.ImGui_DrawList_AddCircle(dl, x + size * 0.5, y + size * 0.5 + 1, size * 0.5, M.colors.accent, 24, 1)
  local tw = r.ImGui_CalcTextSize(ctx, n)
  r.ImGui_DrawList_AddText(dl, x + (size - tw) * 0.5, y + 2, M.colors.on_soft, n)
  r.ImGui_Dummy(ctx, size + 6, size)
  r.ImGui_SameLine(ctx)
  r.ImGui_AlignTextToFramePadding(ctx)
end

-- A numbered step heading: badge, title, and an optional line of help.
function M.step(ctx, n, title, help)
  M.step_badge(ctx, n)
  M.section(ctx, title)
  if help then M.help(ctx, help) end
end

function M.section(ctx, title)
  local pushed = M.push_h2(ctx)
  r.ImGui_TextColored(ctx, M.colors.text, title)
  M.pop_font(ctx, pushed)
end

function M.help(ctx, text)
  local pushed = M.push_small(ctx)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), M.colors.text_dim)
  r.ImGui_TextWrapped(ctx, text)
  r.ImGui_PopStyleColor(ctx)
  M.pop_font(ctx, pushed)
end

function M.label(ctx, text)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), M.colors.text_dim)
  r.ImGui_Text(ctx, text)
  r.ImGui_PopStyleColor(ctx)
end

function M.primary_button(ctx, label, w, h)
  local c = M.colors
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), c.accent_soft)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), mix(c.accent_soft, c.accent, 0.35))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), mix(c.accent_soft, c.accent, 0.55))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Text(), c.on_soft)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Border(), c.accent)
  local clicked = r.ImGui_Button(ctx, label, w or 0, h or 0)
  r.ImGui_PopStyleColor(ctx, 5)
  return clicked
end

function M.ghost_button(ctx, label, w, h)
  local c = M.colors
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_Button(), 0x00000000)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonHovered(), c.frame_hover)
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ButtonActive(), c.accent_soft)
  local clicked = r.ImGui_Button(ctx, label, w or 0, h or 0)
  r.ImGui_PopStyleColor(ctx, 3)
  return clicked
end

function M.theme_combo(ctx, width)
  r.ImGui_SetNextItemWidth(ctx, width or 150)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 9, 5)
  if r.ImGui_BeginCombo(ctx, "##tk_theme_select", M.current) then
    for _, name in ipairs(M.theme_names) do
      if r.ImGui_Selectable(ctx, name, name == M.current) then
        M.set_theme(name)
      end
    end
    r.ImGui_EndCombo(ctx)
  end
  r.ImGui_PopStyleVar(ctx)
  if r.ImGui_IsItemHovered(ctx) then r.ImGui_SetTooltip(ctx, "Theme") end
end

return M
