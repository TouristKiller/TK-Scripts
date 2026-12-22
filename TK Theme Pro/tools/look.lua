-- @noindex
-- Other background colours for TK Theme Pro, as Studio Pro's Appearance page: hue, saturation,
-- luminance and contrast of everything grey, and luminance and contrast of the arrangement, with how
-- much of that hue and saturation it takes. What has
-- a colour of its own (the blue of what is on, record, meters, fader caps, clips) keeps it. Also a
-- light look: light panels with dark text, with the same sliders.
--
-- The theme itself stays as it is. colours.zip (by tk_pro_colours.py) has its images with a palette
-- each; a look is that zip with the palettes, WALTER's colours and the theme colours changed, next to
-- the theme in "ColorThemes/TK Theme Pro colours", and one line in TK Theme Pro.ReaperTheme that
-- points to it. All sliders at 0: that line points to the theme itself again.
local r = reaper
local LOOK = { EXT = "TK Theme Pro Look" }
local HERE = (debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or "")
local NAME = "TK Theme Pro"
local FOLDER = NAME .. " colours"

-- the sliders, in the order they are kept in
LOOK.SLIDERS = { "hue", "sat", "lum", "con", "alum", "acon", "light", "acol" }      -- light: 0 or 1, no slider
local MIN, MAX = { hue = 0, light = 0, acol = 0 }, { hue = 360, light = 1 }         -- the others: -100 to 100
LOOK.DEFAULT = { acol = 100 }                      -- the others: 0. Also for a look kept before there was an acol
function LOOK.range(k) return MIN[k] or -100, MAX[k] or 100 end

function LOOK.read(text)
  local v, i = {}, 0
  for n in (text or ""):gmatch("%-?%d+") do
    i = i + 1
    local k = LOOK.SLIDERS[i]
    if not k then break end
    local lo, hi = LOOK.range(k)
    v[k] = math.max(lo, math.min(hi, math.tointeger(tonumber(n)) or 0))
  end
  for _, k in ipairs(LOOK.SLIDERS) do v[k] = v[k] or LOOK.DEFAULT[k] or 0 end
  return v
end
function LOOK.text(v)
  local t = {}
  for i, k in ipairs(LOOK.SLIDERS) do t[i] = ("%d"):format(v[k] or 0) end
  return table.concat(t, " ")
end
function LOOK.get() return LOOK.read(r.GetExtState(LOOK.EXT, "now")) end
-- a hue of 360 is one of 0, and without an own colour to turn nothing else is the theme itself
function LOOK.plain(v)
  for _, k in ipairs(LOOK.SLIDERS) do if k ~= "acol" and v[k] ~= 0 and not (k == "hue" and v[k] == 360) then return false end end
  return true
end

-- ---------------------------------------------------------------- the sums

local function ease(x, from, to)                   -- 1 up to from, 0 past to, smooth between
  if x <= from then return 1 elseif x >= to then return 0 end
  x = (to - x) / (to - from)
  return x * x * (3 - 2 * x)
end
local function luma(R, G, B) return 0.299 * R + 0.587 * G + 0.114 * B end

-- the light look: what grey becomes what. Panels keep their order (what lies deeper is darker),
-- text and icons turn dark; in between are only soft edges and dim text
local CURVE = { { 0, 152 }, { 10, 162 }, { 20, 186 }, { 33, 211 }, { 45, 219 }, { 60, 227 }, { 84, 231 }, { 96, 158 },
  { 112, 126 }, { 142, 98 }, { 168, 78 }, { 203, 44 }, { 255, 10 } }
-- keys with dim text that has to stay readable on a dark field of their own
local FIELD = { { 0, 155 }, { 20, 168 }, { 60, 112 }, { 120, 76 }, { 255, 10 } }
local DIM = { mcp_env = true }                     -- (Auto: Off)
-- the boxes of the transport and the tool bar: a dark edge that fades into the face (T_LIGHT in
-- tk_pro_gen.py), and a face a little darker than the bar. Measured in Studio Pro
local FRAME = { { 0, 152 }, { 10, 160 }, { 20, 178 }, { 31, 190 }, { 36, 190 }, { 46, 180 }, { 60, 153 }, { 74, 132 }, { 112, 100 }, { 168, 72 }, { 203, 44 }, { 255, 10 } }
-- text and icons on the tracks, in the panels and the mixer: nearly black there, whatever the colour
local DEEP = { { 0, 152 }, { 10, 162 }, { 20, 186 }, { 33, 211 }, { 45, 219 }, { 60, 227 }, { 84, 231 }, { 96, 158 },
  { 112, 112 }, { 142, 62 }, { 160, 22 }, { 203, 16 }, { 255, 10 } }
local function deep(n) return n:find("^track_io") or n:find("^track_fx_[ned]") or n:find("^track_f[oc][lo]") or n:find("^mcp_f[oc][lo]")
  or n:find("^track_recmode") or n == "pro_wave" or n == "pro_field" or n == "tcp_recinput" end
local FRAMED = { pro_t_menu = true, pro_t_undo = true, pro_t_perf = true, pro_t_sync = true, pro_t_time = true, pro_t_rate = true, pro_t_view = true }
for i = 1, 3 do FRAMED["pro_t_own" .. i] = true end          -- the box with the user's own buttons
for _, n in ipairs({ "norm", "empty", "dis" }) do FRAMED["mcp_fx_" .. n] = true end
for _, n in ipairs({ "", "_dis", "_r", "_r_dis", "_s", "_s_dis", "_s_r", "_s_r_dis" }) do FRAMED["mcp_io" .. n] = true end
local function light_grey(L, curve)
  curve = curve or CURVE
  for i = 2, #curve do
    local a, b = curve[i - 1], curve[i]
    if L <= b[1] then return a[2] + (b[2] - a[2]) * (L - a[1]) / (b[1] - a[1]) end
  end
  return 10
end
local function tint(hue)                           -- the theme's own blue grey, turned; brightness taken out
  local h = ((212 + hue) % 360) / 60
  local x = 1 - math.abs(h % 2 - 1)
  local t = ({ { 1, x, 0 }, { x, 1, 0 }, { 0, 1, x }, { 0, x, 1 }, { x, 0, 1 }, { 1, 0, x } })[math.floor(h) + 1]
  local l = luma(t[1], t[2], t[3])
  return t[1] - l, t[2] - l, t[3] - l
end
local function light_mapper(v, part)
  local lum, con, up = v.lum / 100, v.con / 100, 0
  if part == "arrangement" or part == "lines" then lum, con, up = v.alum / 100, v.acon / 100, 8 end
  local sat = v.sat / 100
  local UR, UG, UB = tint(v.hue)
  local gain = con >= 0 and 1 + 0.6 * con or 1 + 0.75 * con
  return function(R, G, B)
    if B == 255 and R == 255 and G == 0 or R == 255 and G == 255 and B == 0 then return R, G, B end   -- REAPER's marks
    -- the theme's two blues are one clearer blue in the light look
    if part == "deep" and R < 100 and G > 90 and G < 200 and B > 245 then return 0, 72, 172 end     -- it has to show on any track
    if R < 16 and math.abs(G - 94) < 12 and math.abs(B - 181) < 12 or math.abs(R - 49) < 4 and math.abs(G - 156) < 4 and B > 250 then return 11, 137, 255 end
    if R < 70 and G > 125 and G < 170 and B > 245 then return R, G, B end
    local L = luma(R, G, B)
    if part == "inks" then                                                -- as it is, but dark enough
      if math.max(R, G, B) - math.min(R, G, B) < 25 then return 44, 47, 51 end
      local k = math.min(1, 112 / L)
      return math.floor(R * k), math.floor(G * k), math.floor(B * k)
    end
    local own = ease(math.max(R, G, B) - math.min(R, G, B), 30, 70)
    local k = math.min(1, (lum < 0 and 104 + 34 * lum or 104) / math.max(L, 1))                           -- a light colour is hard to see on light
    local OR, OG, OB = R * k, G * k, B * k
    if own == 0 then return math.floor(OR + 0.5), math.floor(OG + 0.5), math.floor(OB + 0.5) end
    local panel = ease(L, 84, 100)
    local x = light_grey(L, part == "field" and FIELD or part == "frame" and FRAME or part == "deep" and DEEP)
    if part == "field" then panel = ease(L, 20, 60) elseif part == "frame" then panel = ease(L, 34, 66) end
    if part == "lines" then x, panel = light_grey(33) - 17 - 1.5 * math.abs(L - 33), 1 end
    local y = 208 + (x + up - 208) * gain
    if part == "lines" then y = 208 + up + (x - 208) * gain end
    y = lum >= 0 and y + (250 - y) * 0.75 * lum or y * (1 + 0.3 * lum)
    if lum < 0 then x = x * (1 + 0.4 * lum) end                          -- text gets darker with the panels
    local L2 = math.max(96 * panel, math.min(252, y * panel + x * (1 - panel)))
    local t = (4 * (1 + math.min(sat, 0)) + math.max(sat, 0) * 70) * panel + 2 * (1 - panel)
    local function out(old, new) return math.floor(old + (math.max(0, math.min(255, new)) - old) * own + 0.5) end
    return out(OR, L2 + t * UR), out(OG, L2 + t * UG), out(OB, L2 + t * UB)
  end
end

-- a colour -> that colour in this look. part: "background", "arrangement", "lines" (on the
-- arrangement) or "inks" (cursors and envelopes on it; they change in the light look only)
function LOOK.mapper(v, part)
  if (part == "arrangement" or part == "lines") and (v.acol or 100) < 100 then     -- less of the colour: between grey and all of it
    local all, none = {}, {}
    for k, n in pairs(v) do all[k], none[k] = n, n end
    all.acol, none.acol, none.hue, none.sat = 100, 100, 0, 0
    local with, without, share = LOOK.mapper(all, part), LOOK.mapper(none, part), v.acol / 100
    return function(R, G, B)
      local a, b, c = without(R, G, B)
      local x, y, z = with(R, G, B)
      return math.floor(a + (x - a) * share + 0.5), math.floor(b + (y - b) * share + 0.5), math.floor(c + (z - c) * share + 0.5)
    end
  end
  if v.light == 1 then return light_mapper(v, part) end
  if part == "inks" then return function(R, G, B) return R, G, B end end
  if part == "lines" then part = "arrangement" end
  local lum, con, pivot = v.lum / 100, v.con / 100, 42
  if part == "arrangement" then lum, con, pivot = v.alum / 100, v.acon / 100, 33 end
  local sat, turn = v.sat / 100, math.rad(v.hue)
  if lum == 0 and con == 0 and sat == 0 and turn % (2 * math.pi) == 0 then return function(R, G, B) return R, G, B end end
  local cos, sin = math.cos(turn), math.sin(turn)
  local UR, UG, UB = tint(v.hue)                   -- the colour that saturation brings in
  local c_gain = con >= 0 and 1 + 0.9 * con or 1 + 0.75 * con
  local l_gain, l_add = lum >= 0 and 1 + 1.1 * lum or 1 + 0.75 * lum, lum > 0 and 10 * lum or 0
  return function(R, G, B)
    local own = ease(math.max(R, G, B) - math.min(R, G, B), 14, 30)       -- grey: 1, a real colour: 0
    if own == 0 then return R, G, B end
    local L = luma(R, G, B)
    local dark = ease(L, 112, 165)                                        -- panels: 1, text and icons: 0
    local x = math.max(0, pivot + (L - pivot) * c_gain) * l_gain + l_add
    if x > 100 and x > L then x = math.max(L, 100 + 45 * (1 - math.exp((100 - x) / 45))) end
    local L2 = x * dark + L * (1 - dark)
    if lum > 0 then L2 = L2 + (1 - dark) * lum * 0.35 * (255 - L2) end    -- text stays readable on a lighter panel
    local k = (sat < 0 and 1 + sat or 1) * math.min(2.5, L2 / math.max(L, 1))
    local dr, dg, db = (R - L) * k, (G - L) * k, (B - L) * k
    if turn ~= 0 then                                                     -- turned round the grey axis
      local s, c3 = sin * 0.57735, (dr + dg + db) / 3 * (1 - cos)
      dr, dg, db = dr * cos + (db - dg) * s + c3, dg * cos + (dr - db) * s + c3, db * cos + (dg - dr) * s + c3
    end
    if sat > 0 then
      local t = sat * math.min(L2, 90) * 0.9 * dark
      dr, dg, db = dr + t * UR, dg + t * UG, db + t * UB
    end
    local function out(old, new) return math.floor(old + (math.max(0, math.min(255, new)) - old) * own + 0.5) end
    return out(R, L2 + dr), out(G, L2 + dg), out(B, L2 + db)
  end
end

-- the same for 0xRRGGBB
function LOOK.hex(map, c)
  local R, G, B = map(c >> 16 & 255, c >> 8 & 255, c & 255)
  return R << 16 | G << 8 | B
end

-- ---------------------------------------------------------------- files

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a")
  f:close()
  return s
end
local function write(path, ...)
  local f = io.open(path, "wb")
  if not f then return false end
  local ok = f:write(...)
  return f:close() and ok ~= nil
end

local CRC = {}
for i = 0, 255 do
  local c = i
  for _ = 1, 8 do c = c & 1 == 1 and 0xEDB88320 ~ (c >> 1) or c >> 1 end
  CRC[i] = c
end
local byte = string.byte
local function crc32(s)
  local c, n = 0xFFFFFFFF, #s
  for i = 1, n, 4096 do
    local b = { byte(s, i, math.min(n, i + 4095)) }
    for j = 1, #b do c = CRC[(c ~ b[j]) & 255] ~ (c >> 8) end
  end
  return c ~ 0xFFFFFFFF
end

-- another palette in a PNG that has one; nil when nothing changes
function LOOK.png(data, map, seen, dim)
  if data:sub(26, 26) ~= "\3" then return nil end
  local at = data:find("PLTE", 30, true)
  if not at then return nil end
  local size = (">I4"):unpack(data, at - 4)
  local old = data:sub(at + 4, at + 3 + size)
  local new
  if dim then                                                             -- what shows half and more gets the other colours
    local a = data:find("tRNS", at, true)
    local n, i = a and (">I4"):unpack(data, a - 4) or 0, -1
    new = old:gsub("...", function(c)
      i = i + 1
      return i < n and byte(data, a + 4 + i) <= 90 and seen[c] or dim[c]
    end)
  else new = old:gsub("...", seen) end
  if new == old then return nil end
  new = "PLTE" .. new
  return data:sub(1, at - 1) .. new .. (">I4"):pack(crc32(new)) .. data:sub(at + 8 + size)
end
-- colours worked out once: three bytes -> three bytes. Magenta and yellow are REAPER's marks, no grey
function LOOK.memo(map)
  return setmetatable({}, { __index = function(t, k)
    local new = string.char(map(byte(k, 1, 3)))
    t[k] = new
    return new
  end })
end

-- WALTER: [r g b], and [r g b a r g b a] = text and ground, where a colour is set
function LOOK.walter(text, map, frame, dark)
  local map_of = map
  local function colour(list)
    local map = map_of
    local n = {}
    for x in list:gmatch("%d+") do n[#n + 1] = tonumber(x) end
    if #n == 3 then n[1], n[2], n[3] = map(n[1], n[2], n[3])
    elseif #n == 8 then
      if n[4] > 0 then n[1], n[2], n[3] = map(n[1], n[2], n[3]) end
      if n[8] > 0 then n[5], n[6], n[7] = map(n[5], n[6], n[7]) end
    else return nil end
    return "[" .. table.concat(n, " ") .. "]"
  end
  if frame then                                    -- the light look: keys of a selected track as of any, grey section heads
    text = text:gsub("set proDeep %[%-45%]", "set proDeep [0]"):gsub("set proNight %[1%]", "set proNight [0]")
    text = text:gsub("(set %S-pro[FI][xo]B%.color )[^\r\n]*", "%1[0 0 0 0 16 16 16 255]")
  end
  return (text:gsub("[^\r\n]+", function(line)
    local what = line:match("^%s*set ([%w%.]+) ")
    -- the middle box of the transport is a display of its own, the same in every look
    if what == "trans.status.color" or what == "trans.sel.color" then return nil end
    if what and (what:find("%.color$") or what == "proCol" or what == "proP" or what == "proQ" or what == "proQl") then
      -- these two stand on the face of a box
      map_of = (what == "trans.curtimesig.color" or what == "trans.bpm.edit.color") and frame
        or dark and (what:find("cp%.[%w%.]*label%.color$") or what:find("cp%.custom%.pro[FI][xo]T%.color$") or what:find("cp%.trackidx%.color$")
        or what == "tcp.recinput.color" or what == "envcp.value.color") and dark or map
      return (line:gsub("%[[%d ]+%]", colour))
    end
  end))
end

-- the theme colours: key=number (blue, green, red; perhaps a flag above them)
function LOOK.colours(text, from, v)
  local keys = dofile(HERE .. "look_keys.lua")
  local base = {}
  for k, n in from:gmatch("([%w_]+)=(%-?%d+)\r?\n") do base[k] = math.tointeger(tonumber(n)) end
  local light = keys.light
  keys.light = nil
  for k in pairs(light) do                         -- first as in the theme: a light look may have been there
    if base[k] then text = text:gsub("(\n" .. k .. "=)%-?%d+", "%1" .. base[k], 1) end
  end
  for part, list in pairs(keys) do
    local map = LOOK.mapper(v, part)
    for _, k in ipairs(list) do
      local n = base[k]
      if n then
        local R, G, B = map(n & 255, n >> 8 & 255, n >> 16 & 255)
        text = text:gsub("(\n" .. k .. "=)%-?%d+", "%1" .. ((n & ~0xFFFFFF) | R | G << 8 | B << 16), 1)
      end
    end
  end
  if v.light == 1 then
    for k, c in pairs(light) do text = text:gsub("(\n" .. k .. "=)%-?%d+", "%1" .. (c >> 16 | c & 0xFF00 | (c & 255) << 16), 1) end
    local lane = text:match("\ncol_arrangebg=(%-?%d+)")         -- what is muted fades into the arrangement
    for _, k in ipairs({ "mute_overlay_col", "inactive_take_overlay_col" }) do
      text = text:gsub("(\n" .. k .. "=)%-?%d+", "%1" .. lane, 1)
    end
  end
  return text
end

-- pack -> the bytes of a new zip; change(name, data) gives other data (and its checksum when it is known), nil (as it is) or false (left out). The pack is stored
-- without compression and without extras
local function rezip(s, change)
  local out, list, at, where = {}, {}, 1, 0
  while s:sub(at, at + 3) == "PK\3\4" do
    local crc, size, full, nlen, xlen = ("<I4I4I4I2I2"):unpack(s, at + 14)
    local name = s:sub(at + 30, at + 29 + nlen)
    local from = at + 30 + nlen + xlen
    local data = s:sub(from, from + size - 1)
    at = from + size
    local new, sum = change(name, data, crc)
    if new then data, crc = new, sum or crc32(new) end
    if new ~= false then
      local head = s:sub(from - 26 - nlen - xlen, from - 17 - nlen - xlen) .. ("<I4I4I4"):pack(crc, #data, #data)
      out[#out + 1] = "PK\3\4" .. head .. ("<I2I2"):pack(nlen, 0) .. name
      out[#out + 1] = data
      list[#list + 1] = "PK\1\2" .. ("<I2"):pack(20) .. head .. ("<I2I2I2I2I2I4I4"):pack(nlen, 0, 0, 0, 0, 0, where) .. name
      where = where + 30 + nlen + #data
    end
  end
  if #list == 0 then return nil end
  local dir = table.concat(list)
  return table.concat(out) .. dir .. "PK\5\6" .. ("<I2I2I2I2I4I4I2"):pack(0, 0, #list, #list, #dir, where, 0)
end

-- ---------------------------------------------------------------- the theme

local function folder() return r.GetResourcePath() .. "/ColorThemes/" end
function LOOK.folder() return folder() .. FOLDER .. "/" end

-- The tool bar's pictures in this look: <n>box.png and <n>ink.png with this in front, nil without a
-- look. A new name each time: REAPER goes on giving the first picture it read under a name
function LOOK.pictures()
  local stamp = r.GetExtState(LOOK.EXT, "bar")
  return stamp ~= "" and not LOOK.plain(LOOK.get()) and LOOK.folder() .. stamp .. "_" or nil
end
local function pictures(map, seen, pre)         -- pre: in front of "box"
  local old, i = {}, 0
  while true do
    local name = r.EnumerateFiles(LOOK.folder(), i)
    if not name then break end
    if name:find("%.png$") then old[#old + 1] = name end
    i = i + 1
  end
  local stamp = map and ("%x"):format(math.floor(r.time_precise() * 1000) ~ os.time() << 24) or ""
  for _, n in ipairs(map and { "100box", "125box", "150box", "200box", "100ink", "125ink", "150ink", "200ink" } or {}) do
    local data = read(HERE .. "../toolbar/" .. n:gsub("box", pre .. "box") .. ".png")
    if data then write(LOOK.folder() .. stamp .. "_" .. n .. ".png", LOOK.png(data, map, seen) or data) end
  end
  r.SetExtState(LOOK.EXT, "bar", stamp, true)
  for _, name in ipairs(old) do os.remove(LOOK.folder() .. name) end
end

-- what TK Theme Pro.ReaperTheme points to: the name of a look's file, or nil for the theme itself
local function points(loose)
  local img = loose:match("\nui_img=([^\r\n]*)") or ""
  return img:match("^" .. FOLDER .. "[\\/](.+)$"), img
end

-- A look is wanted, but the theme was installed again, or an older version of this file made the
-- look: it has to be made again. MADE: one higher when the sums above change
local MADE = "9"
function LOOK.lost()
  local loose = read(folder() .. NAME .. ".ReaperTheme")
  return loose ~= nil and not LOOK.plain(LOOK.get()) and not (points(loose) and r.GetExtState(LOOK.EXT, "made") == MADE)
end

-- Make the theme in this look, and load it when Pro is the loaded theme. true, or nil and why not
function LOOK.apply(v)
  local path = folder() .. NAME .. ".ReaperTheme"
  local loose = read(path)
  if not loose then return nil, NAME .. " is not in REAPER's ColorThemes folder." end
  local pack = read(HERE .. "../colours.zip")
  if not pack then return nil, "colours.zip is missing in the folder of " .. NAME .. "." end
  local now, base = points(loose), nil
  local img = NAME .. ".ReaperThemeZip"
  if LOOK.plain(v) then
    local share = v.acol                           -- it does nothing without a hue or saturation, but stays chosen
    v = LOOK.read("")
    v.acol = share
    pictures()
    rezip(pack, function(name, data) if name:find("%.ReaperTheme$") then base = data end end)
  else
    local map = LOOK.mapper(v, "background")
    local seen, dim = LOOK.memo(map), v.light == 1 and LOOK.memo(LOOK.mapper(v, "field"))
    local frame = v.light == 1 and LOOK.memo(LOOK.mapper(v, "frame")) or seen
    local dark = v.light == 1 and LOOK.mapper(v, "deep")
    local black = dark and LOOK.memo(dark)
    -- the play keys of the MIDI editor and the media explorer stand on REAPER's own window colour:
    -- dark with REAPER's dark mode for Windows on, whatever the theme is. They stay light then
    local night = v.light == 1 and r.GetOS():find("Win", 1, true) and (read(r.get_ini_file()) or ""):match("\nwin32_darkmode=([^\r\n]*)")
    night = night and night ~= "0"
    local own = {}                                                         -- images the light look has its own of
    local zip = rezip(pack, function(name, data, crc)
      if name:find("^light/") then
        if v.light == 1 then own[name:sub(7)] = { data, crc } end
        return false
      end
      if night and name:find("/gen_[%w_]+%.png$") then return nil end
      if name:find("%.png$") then
        local n, other = name:match("([%w_]+)%.png$"), own[name]
        local new = LOOK.png(other and other[1] or data, map, FRAMED[n] and frame or black and deep(n) and black or seen, dim and DIM[n] and dim)
        if other and not new then return other[1], other[2] end           -- it stays as it was drawn
        return new
      end
      if name:find("rtconfig%.txt$") then return LOOK.walter(data, map, v.light == 1 and LOOK.mapper(v, "frame"), dark) end
      if name:find("%.ReaperTheme$") then base = data end
    end)
    if not (zip and base) then return nil, "colours.zip cannot be read." end
    r.RecursiveCreateDirectory(LOOK.folder(), 0)
    -- REAPER keeps the images of a file that is loaded: another name each time
    local file = now == "a.ReaperThemeZip" and "b.ReaperThemeZip" or "a.ReaperThemeZip"
    if not write(LOOK.folder() .. file, zip) then return nil, "Could not write in " .. LOOK.folder() end
    img = FOLDER .. "/" .. file
    pictures(map, v.light == 1 and frame or seen, v.light == 1 and "light" or "")
  end
  loose = LOOK.colours(loose, base, v):gsub("(\nui_img=)[^\r\n]*", function(a) return a .. img end, 1)
  if not write(path, loose) then return nil, "Could not write " .. path end
  r.SetExtState(LOOK.EXT, "now", LOOK.text(v), true)
  r.SetExtState(LOOK.EXT, "made", MADE, true)
  r.SetExtState(LOOK.EXT, "rev", tostring(r.time_precise()), false)       -- the tool bar looks at this
  if (r.GetLastColorThemeFile() or ""):find(NAME, 1, true) then
    r.OpenColorThemeFile(path)
    r.ThemeLayout_RefreshAll()
  end
  if now and now ~= img:match("[^/]+$") then os.remove(LOOK.folder() .. now) end
  return true
end

return LOOK
