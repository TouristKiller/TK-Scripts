-- @noindex
-- Reads the fader cap, the fader groove, the meter strip and the track buttons out of
-- a REAPER theme, for the mixer's strip style Theme. Plain Lua, no extensions; nothing is written.
--
-- A theme is a .ReaperThemeZip, or a .ReaperTheme whose ui_img names a zip or a
-- folder. Only the images that are needed are unpacked. Theme images carry pink
-- and yellow guide pixels on their edges and often more than the part we want
-- (a shadow, a plate around the groove), so the pixels are read, cleaned and
-- written back as a small PNG that ImGui can load from memory.
--
-- Whatever a theme does not have, or has in a form this file does not know, is
-- left out; the mixer then draws that part itself.
local TI = {}

local MAX_BYTES = 700000 -- unpacked pixels; more than this is not a fader part

-- ---------------------------------------------------------------- files

local function exists(p)
 local f = io.open(p, "rb")
 if not f then return false end
 local ok = f:read(1) ~= nil -- a folder opens on some systems, but cannot be read
 f:close()
 return ok
end

-- where the images of this theme are: { zip = path } or { dir = path }
function TI.source(file)
 if not file or file == "" then return nil end
 local dir, name = file:match("^(.*[/\\])([^/\\]*)$")
 if not dir then return nil end
 local base = name:gsub("%.[Rr]eaper[Tt]heme[Zz]?[Ii]?[Pp]?$", "")
 local zip = dir .. base .. ".ReaperThemeZip"
 if name:lower():find("zip$") and exists(file) then return { zip = file, base = base } end
 local f = io.open(dir .. base .. ".ReaperTheme", "rb")
 if f then
  local img = ("\n" .. (f:read("a") or "")):match("\n[Uu][Ii]_[Ii][Mm][Gg]=([^\r\n]*)")
  f:close()
  img = img and img:match("^%s*(.-)%s*$") or ""
  if img ~= "" then
   local p = (img:match("^%a:[/\\]") or img:match("^/")) and img or dir .. img
   if p:lower():find("%.reaperthemezip$") then
    if exists(p) then return { zip = p, base = p:match("([^/\\]*)%.[^.]*$") } end
   elseif exists(p .. "/mcp_volthumb.png") or exists(p .. "/meter_strip_v.png") or exists(p .. "/mcp_volbg.png") then
    return { dir = p }
   elseif exists(p .. ".ReaperThemeZip") then
    return { zip = p .. ".ReaperThemeZip", base = img }
   end
  end
 end
 if exists(zip) then return { zip = zip, base = base } end
 return nil
end

-- the list of files at the end of a zip, as it is in the file
local function read_directory(f)
 local size = f:seek("end")
 f:seek("set", math.max(0, size - 65557))
 local tail = f:read("a") or ""
 local at, p = nil, 1
 while true do
  local q = tail:find("PK\5\6", p, true)
  if not q then break end
  at, p = q, q + 1
 end
 if not at or #tail < at + 21 then return nil end
 local len, off = string.unpack("<I4I4", tail, at + 12)
 if off + len > size then return nil end
 f:seek("set", off)
 local cd = f:read(len)
 return cd and #cd == len and cd or nil
end

-- the track buttons, and the images of their states. norm / off first
local BUTTONS = {
 { "rec", { "recarm_off", "recarm_on" } }, { "mute", { "mute_off", "mute_on" } }, { "solo", { "solo_off", "solo_on" } },
 { "phase", { "phase_norm", "phase_inv" } }, { "monitor", { "monitor_off", "monitor_on", "monitor_auto" } },
 { "routing", { "io" } }, { "envelope", { "env" } }, { "power", { "fx_norm", "fx_dis", "fx_empty" } },
}

-- changes when an image in the theme changes (a zip keeps a checksum of every file in its list)
function TI.signature(src)
 if not src then return "" end
 if src.zip then
  local f = io.open(src.zip, "rb")
  if not f then return "" end
  local cd = read_directory(f)
  f:close()
  return cd or ""
 end
 local t = {}
 local names = { "mcp_volthumb", "mcp_volbg", "meter_strip_v", "meter_strip_v_rms" }
 for _, b in ipairs(BUTTONS) do
  for _, n in ipairs(b[2]) do for _, k in ipairs({ "mcp_", "track_" }) do names[#names + 1] = k .. n names[#names + 1] = k .. n .. "_ol" end end
 end
 for _, n in ipairs(names) do
  local f = io.open(src.dir .. "/" .. n .. ".png", "rb")
  if f then t[#t + 1] = f:read("a") f:close() else t[#t + 1] = "-" end
 end
 return table.concat(t, "|")
end

-- the entry of name.png: the one highest up in the folders, never a 150 or 200 % copy
local function find_entry(cd, low, name, base)
 local want = name .. ".png"
 local p, best, rank = 1, nil, nil
 while true do
  local s, e = low:find(want, p, true)
  if not s then return best end
  p = e + 1
  -- its header is 46 bytes before the start of the full name
  for back = 0, 200 do
   local h = s - back - 46
   if h < 1 then break end
   if cd:sub(h, h + 3) == "PK\1\2" and string.unpack("<I2", cd, h + 28) == back + #want then
    local full = low:sub(s - back, e)
    local folder = full:sub(1, -#want - 1)
    if (folder == "" or folder:find("[/\\]$")) and not ("/" .. folder):find("[/\\]%d%d%d[/\\_]") then
     local _, depth = folder:gsub("[/\\]", "")
     local rk = depth * 1000 + #folder - ((base and folder:sub(1, #base) == base:lower()) and 500 or 0)
     if not rank or rk < rank then
      local method, _, _, _, csize, usize = string.unpack("<I2I2I2I4I4I4", cd, h + 10)
      best, rank = { method = method, csize = csize, usize = usize, off = string.unpack("<I4", cd, h + 42) }, rk
     end
    end
    break
   end
  end
 end
end

-- ---------------------------------------------------------------- inflate

local function tree(len, n)
 local cnt, off, sym = {}, { [1] = 0 }, {}
 for k = 0, 15 do cnt[k] = 0 end
 for k = 0, n - 1 do cnt[len[k]] = cnt[len[k]] + 1 end
 cnt[0] = 0
 for k = 1, 14 do off[k + 1] = off[k] + cnt[k] end
 for k = 0, n - 1 do
  if len[k] > 0 then sym[off[len[k]]] = k off[len[k]] = off[len[k]] + 1 end
 end
 return { cnt, sym }
end

local LB = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LX = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DB = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local ORD = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- raw deflate data from pos: a table of bytes and their number (errors on anything odd)
local function inflate(s, pos, limit)
 local buf, nb = 0, 0
 local function bits(n)
  while nb < n do
   local b = s:byte(pos)
   if not b then error("end of data") end
   buf = buf | (b << nb)
   pos, nb = pos + 1, nb + 8
  end
  local v = buf & ((1 << n) - 1)
  buf, nb = buf >> n, nb - n
  return v
 end
 local function code(t)
  local cnt, sym = t[1], t[2]
  local c, first, idx = 0, 0, 0
  for k = 1, 15 do
   if nb == 0 then
    buf = s:byte(pos)
    if not buf then error("end of data") end
    pos, nb = pos + 1, 8
   end
   c = c | (buf & 1)
   buf, nb = buf >> 1, nb - 1
   local n = cnt[k]
   if c - n < first then return sym[idx + c - first] end
   idx, first = idx + n, (first + n) << 1
   c = c << 1
  end
  error("code")
 end
 local o, n, last = {}, 0, 0
 while last == 0 do
  last = bits(1)
  local kind = bits(2)
  if kind == 0 then
   -- whole bytes can still be waiting in buf: go back to where the block really starts
   pos = pos - (nb >> 3)
   buf, nb = 0, 0
   local len = string.unpack("<I2", s, pos)
   for k = pos + 4, pos + 3 + len do n = n + 1 o[n] = s:byte(k) end
   pos = pos + 4 + len
  elseif kind < 3 then
   local lt, dt
   if kind == 1 then
    local a, b = {}, {}
    for k = 0, 287 do a[k] = k < 144 and 8 or k < 256 and 9 or k < 280 and 7 or 8 end
    for k = 0, 29 do b[k] = 5 end
    lt, dt = tree(a, 288), tree(b, 30)
   else
    local nl, nd, nc = bits(5) + 257, bits(5) + 1, bits(4) + 4
    local a = {}
    for k = 0, 18 do a[k] = 0 end
    for k = 1, nc do a[ORD[k]] = bits(3) end
    local ct, len, m = tree(a, 19), {}, 0
    while m < nl + nd do
     local c = code(ct)
     if c < 16 then
      len[m] = c
      m = m + 1
     else
      local v, rep = 0, nil
      if c == 16 then v, rep = len[m - 1], 3 + bits(2) elseif c == 17 then rep = 3 + bits(3) else rep = 11 + bits(7) end
      for _ = 1, rep do len[m] = v m = m + 1 end
     end
    end
    local b = {}
    for k = 0, nd - 1 do b[k] = len[nl + k] end
    lt, dt = tree(len, nl), tree(b, nd)
   end
   while true do
    local c = code(lt)
    if c < 256 then
     n = n + 1
     o[n] = c
    elseif c == 256 then break
    else
     local len = LB[c - 256] + bits(LX[c - 256])
     local d = code(dt)
     local far = DB[d + 1] + bits(d < 4 and 0 or (d >> 1) - 1)
     for _ = 1, len do n = n + 1 o[n] = o[n - far] end
    end
    if n > limit then error("too large") end
   end
  else
   error("block")
  end
 end
 return o, n
end

local function to_string(o, n)
 local t = {}
 for k = 1, n, 4000 do t[#t + 1] = string.char(table.unpack(o, k, math.min(n, k + 3999))) end
 return table.concat(t)
end

-- ---------------------------------------------------------------- PNG

local function png_size(s)
 if s:sub(1, 8) ~= "\137PNG\r\n\26\n" then return nil end
 return string.unpack(">I4I4", s, 17)
end

-- { w, h, [y * w + x] = 0xRRGGBBAA }, or nothing for a kind of PNG we do not read
local function png_read(s)
 local w, h, depth, ctype, _, _, lace = string.unpack(">I4I4BBBBB", s, 17)
 local ch = ({ [0] = 1, [2] = 3, [3] = 1, [4] = 2, [6] = 4 })[ctype]
 if not ch or lace > 1 or w * h * 4 > MAX_BYTES then return nil end
 local pal, trns, idat, p = nil, nil, {}, 9
 while p < #s do
  local len, kind = string.unpack(">I4c4", s, p)
  if kind == "PLTE" then pal = s:sub(p + 8, p + 7 + len)
  elseif kind == "tRNS" then trns = s:sub(p + 8, p + 7 + len)
  elseif kind == "IDAT" then idat[#idat + 1] = s:sub(p + 8, p + 7 + len)
  elseif kind == "IEND" then break end
  p = p + 12 + len
 end
 local d = inflate(table.concat(idat), 3, MAX_BYTES * 2 + h * 8)
 local bpp = math.max(1, ch * depth // 8)
 local wide = depth == 16 and 2 or 1 -- bytes per sample; of 16 bits the high byte is enough
 local img, at = { w = w, h = h }, 1
 -- one picture of pw x ph, its pixels dx, dy apart in the whole
 local function pass(x0, y0, dx, dy)
  local pw, ph = (w - x0 + dx - 1) // dx, (h - y0 + dy - 1) // dy
  if pw < 1 or ph < 1 then return true end
  local stride, prev = (pw * ch * depth + 7) // 8, {}
  for x = 1, stride do prev[x] = 0 end
  for y = 0, ph - 1 do
   local filter, row = d[at], {}
   for x = 1, stride do
    local v = d[at + x]
    if filter > 0 then
     local a, b = x > bpp and row[x - bpp] or 0, prev[x]
     if filter == 1 then v = v + a
     elseif filter == 2 then v = v + b
     elseif filter == 3 then v = v + (a + b) // 2
     elseif filter == 4 then
      local c = x > bpp and prev[x - bpp] or 0
      local pa, pb, pc = math.abs(b - c), math.abs(a - c), math.abs(a + b - 2 * c)
      v = v + ((pa <= pb and pa <= pc) and a or pb <= pc and b or c)
     end
     v = v & 255
    end
    row[x] = v
   end
   at, prev = at + stride + 1, row
   local to = (y0 + y * dy) * w + x0
   for x = 0, pw - 1 do
    local r8, g8, b8, a8 = 0, 0, 0, 255
    if ctype == 6 then
     local i = x * 4 * wide
     r8, g8, b8, a8 = row[i + 1], row[i + 1 + wide], row[i + 1 + 2 * wide], row[i + 1 + 3 * wide]
    elseif ctype == 2 then
     local i = x * 3 * wide
     r8, g8, b8 = row[i + 1], row[i + 1 + wide], row[i + 1 + 2 * wide]
     if trns and wide == 1 and #trns >= 6 and r8 == trns:byte(2) and g8 == trns:byte(4) and b8 == trns:byte(6) then a8 = 0 end
    elseif ctype == 4 then
     local i = x * 2 * wide
     r8, a8 = row[i + 1], row[i + 1 + wide]
     g8, b8 = r8, r8
    elseif depth == 16 then
     r8 = row[x * 2 + 1]
     g8, b8 = r8, r8
    else
     local v = row[x * depth // 8 + 1] >> (8 - depth - x * depth % 8) & ((1 << depth) - 1)
     if ctype == 3 then
      if not pal or #pal < v * 3 + 3 then return false end
      r8, g8, b8 = pal:byte(v * 3 + 1, v * 3 + 3)
      a8 = trns and trns:byte(v + 1) or 255
     else
      if trns and v == trns:byte(2) then a8 = 0 end
      r8 = v * 255 // ((1 << depth) - 1)
      g8, b8 = r8, r8
     end
    end
    img[to + x * dx] = r8 << 24 | g8 << 16 | b8 << 8 | a8
   end
  end
  return true
 end
 if lace == 0 then return pass(0, 0, 1, 1) and img or nil end
 for _, q in ipairs({ { 0, 0, 8, 8 }, { 4, 0, 8, 8 }, { 0, 4, 4, 8 }, { 2, 0, 4, 4 }, { 0, 2, 2, 4 }, { 1, 0, 2, 2 }, { 0, 1, 1, 2 } }) do
  if not pass(q[1], q[2], q[3], q[4]) then return nil end
 end
 return img
end

local crc_table
local function crc(s)
 if not crc_table then
  crc_table = {}
  for i = 0, 255 do
   local c = i
   for _ = 1, 8 do c = (c & 1) == 1 and (0xEDB88320 ~ (c >> 1)) or (c >> 1) end
   crc_table[i] = c
  end
 end
 local c = 0xFFFFFFFF
 for i = 1, #s do c = crc_table[(c ~ s:byte(i)) & 255] ~ (c >> 8) end
 return c ~ 0xFFFFFFFF
end

-- an uncompressed RGBA PNG
local function png_write(img)
 local rows = {}
 for y = 0, img.h - 1 do
  local t = { "\0" }
  for x = 0, img.w - 1 do t[#t + 1] = string.pack(">I4", img[y * img.w + x]) end
  rows[#rows + 1] = table.concat(t)
 end
 local raw = table.concat(rows)
 local a, b = 1, 0
 for i = 1, #raw do a = (a + raw:byte(i)) % 65521 b = (b + a) % 65521 end
 local z = { "\x78\x01" }
 for i = 1, #raw, 65535 do
  local part = raw:sub(i, i + 65534)
  z[#z + 1] = string.pack("<BI2I2", i + 65535 > #raw and 1 or 0, #part, ~#part & 0xFFFF) .. part
 end
 z[#z + 1] = string.pack(">I4", b << 16 | a)
 local function chunk(kind, data) return string.pack(">I4", #data) .. kind .. data .. string.pack(">I4", crc(kind .. data)) end
 return "\137PNG\r\n\26\n" .. chunk("IHDR", string.pack(">I4I4BBBBB", img.w, img.h, 8, 6, 0, 0, 0)) .. chunk("IDAT", table.concat(z)) .. chunk("IEND", "")
end

-- ---------------------------------------------------------------- what is in the images

-- pink or yellow; a few themes are a shade off
local function guide(c)
 return c & 255 == 255 and c >> 24 >= 250 and ((c >> 16 & 255 <= 5 and c >> 8 & 255 >= 250) or (c >> 16 & 255 >= 250 and c >> 8 & 255 <= 5))
end

local function crop(img, x0, y0, x1, y1, pad)
 pad = pad or 0
 local o = { w = x1 - x0 + 1 + 2 * pad, h = y1 - y0 + 1 + 2 * pad }
 for i = 0, o.w * o.h - 1 do o[i] = 0 end
 for y = y0, y1 do
  for x = x0, x1 do o[(y - y0 + pad) * o.w + x - x0 + pad] = img[y * img.w + x] end
 end
 return o
end

-- takes the guide pixels off the edges; the second result is the part that must
-- not stretch, at the top and at the bottom
local function clean(img)
 local w, h = img.w, img.h
 if w < 3 or h < 3 then return img, 0, 0 end
 local function edge(from, step, count)
  local any, only = 0, true
  for i = 0, count - 1 do
   local c = img[from + i * step]
   if guide(c) then any = any + 1 elseif c & 255 > 0 then only = false end
  end
  return any > 0, only
 end
 local t, t_only = edge(0, 1, w)
 local b, b_only = edge((h - 1) * w, 1, w)
 local l, l_only = edge(0, w, h)
 local rt, r_only = edge(w - 1, w, h)
 local function run(from, step, count)
  for i = 0, count - 1 do if not guide(img[from + i * step]) then return i end end
  return count
 end
 local top = run(0, w, h)
 local bottom = run(h * w - 1, -w, h)
 for i = 0, w * h - 1 do
  local x, y = i % w, i // w
  if (x == 0 or y == 0 or x == w - 1 or y == h - 1) and guide(img[i]) then img[i] = 0 end
 end
 local o = crop(img, (l and l_only) and 1 or 0, (t and t_only) and 1 or 0, (rt and r_only) and w - 2 or w - 1, (b and b_only) and h - 2 or h - 1)
 return o, math.max(0, top - 1), math.max(0, bottom - 1)
end

local function bounds(img, alpha)
 local x0, y0, x1, y1
 for y = 0, img.h - 1 do
  for x = 0, img.w - 1 do
   if img[y * img.w + x] & 255 > alpha then
    x0, x1 = math.min(x0 or x, x), math.max(x1 or x, x)
    y0, y1 = y0 or y, y
   end
  end
 end
 return x0, y0, x1, y1
end

-- Some themes draw the cap in the middle of one very tall picture, with the line
-- that goes along with it below (or above) the cap. Above and below the cap all
-- rows are the same: what is between those two stretches is the cap
local function cut_tall(img)
 local w, h = img.w, img.h
 local function same(y1, y2)
  for x = 0, w - 1 do
   local a, b = img[y1 * w + x], img[y2 * w + x]
   if a ~= b and (a & 255 > 0 or b & 255 > 0) then return false end
  end
  return true
 end
 local mid = h // 2
 local above, below, from = nil, nil, 0
 for y = 1, h do
  if y == h or not same(y, y - 1) then
   if y - from > h // 5 then
    if from < mid and y <= mid + h // 10 then above = y elseif from > mid - h // 10 then below = below or from end
   end
   from = y
  end
 end
 if not above or not below or below - above < 5 or below - above > w * 3 then return nil end
 return crop(img, 0, above, w - 1, below - 1)
end

-- the cap with its shadow; x, y, bw, bh: the cap itself inside the image
local function read_thumb(img)
 img = clean(img)
 if img.h > img.w * 4 then img = cut_tall(img) end
 if not img then return nil end
 local x0, y0, x1, y1 = bounds(img, 6)
 if not x0 then return nil end
 local o = crop(img, x0, y0, x1, y1, 1)
 local a, b, c, d = bounds(o, 200)
 if not a or c - a < 3 or d - b < 3 then a, b, c, d = 1, 1, o.w - 2, o.h - 2 end
 return { png = png_write(o), w = o.w, h = o.h, x = a, y = b, bw = c - a + 1, bh = d - b + 1 }
end

local function differs(a, b)
 return math.abs((a >> 24) - (b >> 24)) + math.abs((a >> 16 & 255) - (b >> 16 & 255)) + math.abs((a >> 8 & 255) - (b >> 8 & 255)) > 24
end

-- the groove. Many themes draw a line on a plate that is as wide as the strip:
-- then only the line is taken. A narrow image is taken as a whole
local function read_groove(img)
 local top, bottom
 img, top, bottom = clean(img)
 local w, h = img.w, img.h
 if top + bottom >= h then top, bottom = (h - 1) // 2, (h - 1) // 2 end
 local row = (top + (h - top - bottom) // 2) * w
 local first, last
 for x = 0, w - 1 do
  if img[row + x] & 255 > 40 then first, last = first or x, x end
 end
 if not first then return nil end
 -- the plate: the colour most of the row has
 local plate, count, most, best, from = img[row + first], {}, 0, nil, nil
 for x = first, last do
  local c = img[row + x]
  count[c] = (count[c] or 0) + 1
  if count[c] > most then plate, most = c, count[c] end
 end
 for x = first, last + 1 do
  local c = x <= last and img[row + x]
  local line = c and c & 255 > 40 and differs(c, plate)
  if line and not from then from = x end
  if not line and from then
   local mid = math.abs((from + x - 1) / 2 - (w - 1) / 2)
   if x - from <= 12 and from > first and x <= last and (not best or mid < best[3]) then best = { from, x - 1, mid } end
   from = nil
  end
 end
 if best and last - first > 6 then
  first, last = best[1], best[2]
  for y = 0, h - 1 do
   for x = first, last do
    if not differs(img[y * w + x], plate) then img[y * w + x] = 0 end
   end
  end
 elseif last - first + 1 > 30 then
  return nil -- a plate without a line
 end
 local o = crop(img, first, 0, last, h - 1)
 return { png = png_write(o), w = o.w, h = o.h, top = top, bottom = bottom }
end

-- Some themes draw LEDs: dark rows between the lit ones. The mixer has segments of
-- its own, and two patterns on top of each other give blotches, so every row
-- then takes the brightest colour close to it
local function fill_gaps(rows)
 local n, light, dips = #rows, {}, 0
 for y = 1, n do
  local c = rows[y]
  light[y] = math.max(c >> 24, c >> 16 & 255, c >> 8 & 255) * (c & 255) // 255
 end
 for y = 2, n - 1 do
  local l = light[y]
  if l * 1.25 < math.max(light[y - 1], light[y - 2] or 0) and l * 1.25 < math.max(light[y + 1], light[y + 2] or 0) then dips = dips + 1 end
 end
 if dips * 10 < n then return rows end
 local out = {}
 for y = 1, n do
  local best = y
  for k = math.max(1, y - 3), math.min(n, y + 3) do if light[k] > light[best] then best = k end end
  out[y] = rows[best]
 end
 return out
end

-- the meter: eight blocks beside each other, unlit and lit in turn; the first two
-- are the ordinary state. Per row (loud first) the colour of both, over the width
local function read_meter(img)
 local bw = img.w // 8
 if bw < 1 or img.h < 2 then return nil end
 local function column(from)
  local out = {}
  for y = 0, img.h - 1 do
   local r8, g8, b8, a8 = 0, 0, 0, 0
   for x = from, from + bw - 1 do
    local c = img[y * img.w + x]
    local a = c & 255
    r8, g8, b8, a8 = r8 + (c >> 24) * a, g8 + (c >> 16 & 255) * a, b8 + (c >> 8 & 255) * a, a8 + a
   end
   if a8 > 0 then r8, g8, b8 = r8 // a8, g8 // a8, b8 // a8 end
   out[y + 1] = r8 << 24 | g8 << 16 | b8 << 8 | a8 // bw
  end
  return out
 end
 return { h = img.h, off = column(0), on = fill_gaps(column(bw)) }
end

-- ---------------------------------------------------------------- buttons

-- the guide pixels of a button image: a ring of one pixel, there when a corner is
-- pink. The runs from the corners say how far an overlay sticks out of the button
local function ring(img)
 local w, h = img.w, img.h
 if w < 5 or h < 5 or not (guide(img[0]) or guide(img[w * h - 1])) then return img, 0, 0, 0, 0 end
 local function run(from, step, count)
  for i = 0, count - 1 do if not guide(img[from + i * step]) then return math.max(0, i - 1) end end
  return 0
 end
 return crop(img, 1, 1, w - 2, h - 2), run(0, 1, w), run(0, w, h), run(w * h - 1, -1, w), run(w * h - 1, -w, h)
end

local function blank(img)
 return not bounds(img, 12)
end

local function over(top, below)
 local a = top & 255
 if a == 255 or below & 255 == 0 then return top end
 if a == 0 then return below end
 local b = (below & 255) * (255 - a) // 255
 local out = a + b
 local function ch(s) return ((top >> s & 255) * a + (below >> s & 255) * b) // out end
 return ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | out
end

-- one image (and its overlay) as three frames: normal, mouse over, pressed.
-- { w, h, ox, oy, bw, bh, [1..3] = pixels }: the button is bw x bh at ox, oy, the
-- rest of the frame is the overlay that sticks out
local function read_button(base, ol)
 local l, t, rt, b = 0, 0, 0, 0
 base = base and ring(base)
 if base and (base.w < 9 or blank(base)) then base = nil end
 if ol then
  ol, l, t, rt, b = ring(ol)
  if ol.w < 9 or blank(ol) then ol = nil end
 end
 if not base and not ol then return nil end
 local bw, bh
 if ol then bw, bh = ol.w // 3 - l - rt, ol.h - t - b end
 if base then
  local w, h = base.w // 3, base.h
  if ol and (math.abs(w - bw) > 2 or math.abs(h - bh) > 2) then ol = nil end
  if not ol then l, t, rt, b = 0, 0, 0, 0 end
  bw, bh = w, h
 end
 if bw < 5 or bh < 5 then return nil end
 local out = { ox = l, oy = t, bw = bw, bh = bh, w = l + bw + rt, h = t + bh + b }
 for k = 0, 2 do
  local o = { w = out.w, h = out.h }
  for y = 0, o.h - 1 do
   for x = 0, o.w - 1 do
    local c = 0
    local bx, by = x - l, y - t
    if base and bx >= 0 and by >= 0 and bx < bw and by < bh then c = base[by * base.w + k * bw + bx] end
    if ol and x < ol.w // 3 and y < ol.h then c = over(ol[y * ol.w + k * (ol.w // 3) + x], c) end
    o[y * o.w + x] = c
   end
  end
  out[k + 1] = o
 end
 return out
end

local function luma(c)
 return ((c >> 24) * 3 + (c >> 16 & 255) * 6 + (c >> 8 & 255)) // 10
end

-- a letter or a symbol, or only a lamp whose name is printed somewhere else?
local function has_symbol(o, x0, y0, bw, bh)
 local n = 0
 for y = y0 + bh // 5, y0 + bh - 1 - bh // 5 do
  for x = x0 + bw // 5, x0 + bw - 2 - bw // 5 do
   local a, b = o[y * o.w + x], o[y * o.w + x + 1]
   if math.abs(luma(a) * (a & 255) - luma(b) * (b & 255)) > 22 * 255 or math.abs((a & 255) - (b & 255)) > 70 then n = n + 1 end
  end
 end
 return n >= 4
end

-- a symbol with a word below it: without the word. false: a tall button that is no symbol
local function cut_word(q)
 if q.bh <= q.bw * 1.15 then return true end
 local o, gap = q[1], nil
 for y = q.oy + q.bh * 2 // 5, q.oy + q.bh - 3 do
  local empty = true
  for x = 0, o.w - 1 do if o[y * o.w + x] & 255 > 60 then empty = false break end end
  if empty then gap = y break end
 end
 if not gap or gap - q.oy < q.bw * 0.5 then return q.bh <= q.bw * 1.4 end
 for k = 1, 3 do q[k] = crop(q[k], 0, 0, q.w - 1, gap - 1) end
 q.h, q.bh = gap, gap - q.oy
 return true
end

-- the column left and right of the symbol where the button can be made wider: from
-- there on some columns are the same. nil: it cannot (a round button)
local function stretch_at(q)
 local o = q[1]
 local function same(x1, x2)
  for y = 0, o.h - 1 do
   local a, b = o[y * o.w + x1], o[y * o.w + x2]
   if math.abs((a & 255) - (b & 255)) > 24 or ((a & 255) > 24 and math.abs(luma(a) - luma(b)) > 8) then return false end
  end
  return true
 end
 for d = 1, q.bw // 3 do
  local a, b = q.ox + d, q.ox + q.bw - 1 - d
  if same(a, a + 1) and same(b, b - 1) then
   for y = q.oy + q.bh // 4, q.oy + q.bh - 1 - q.bh // 4 do
    if o[y * o.w + a] & 255 > 60 then return a, b end
   end
  end
 end
 return nil
end

-- { png, w, h, rec = { [1], [2] }, mute, solo, phase, monitor, routing, envelope, power }:
-- all buttons in one picture. A state is { x, y, dx, w, h, ox, oy, bw, bh, a, b }: its
-- normal frame at x, y, the other two dx further each. A button with a state missing is
-- left out. In a coroutine it yields after every image: all of it takes 0.2 s or more
function TI.buttons(src)
 local out, frames = {}, {}
 src = src and TI.open(src)
 if not src then return nil end
 local function get(name)
  local ok, img = pcall(function() local png = src:get(name) return png and png_read(png) end)
  return ok and img or nil
 end
 for _, def in ipairs(BUTTONS) do
  local key, states = def[1], {}
  local wide = key == "rec" or key == "mute" or key == "solo"
  for i, name in ipairs(def[2]) do
   local q
   for _, k in ipairs({ "mcp_", "track_" }) do
    local base, ol = get(k .. name), get(k .. name .. "_ol")
    if base or ol then
     local ok, res = pcall(read_button, base, ol)
     q = ok and res or nil
     if q then break end
    end
   end
   if q then
    -- not: a row with text, too wide to read when it is made to fit; a lamp that sits
    -- next to its button; a button without a symbol
    if not cut_word(q) or q.bw > q.bh * (wide and 3 or 1.7) or (not wide and q.bw > 38)
     or q.w > q.bw * 2 or q.h > q.bh * 2 or not has_symbol(q[1], q.ox, q.oy, q.bw, q.bh) then q = nil end
   end
   if coroutine.isyieldable() then coroutine.yield() end
   if q then
    if wide then q.a, q.b = stretch_at(q) end
    states[i] = q
   elseif name ~= "fx_empty" then
    states = nil
    break
   end
  end
  if states then
   out[key] = states
   for i = 1, 3 do if states[i] then frames[#frames + 1] = states[i] end end
  end
 end
 src:close()
 if #frames == 0 then return nil end
 -- M and S are made wider together, in every state, or not at all
 for _, group in ipairs({ { "rec" }, { "mute", "solo" } }) do
  local all_wide = true
  for _, key in ipairs(group) do for _, q in pairs(out[key] or {}) do all_wide = all_wide and q.a ~= nil end end
  if not all_wide then
   for _, key in ipairs(group) do for _, q in pairs(out[key] or {}) do q.a, q.b = nil, nil end end
  end
 end
 -- under each other, a transparent pixel around every frame
 local w, h = 1, 1
 for _, q in ipairs(frames) do
  q.x, q.y, q.dx = 1, h, q.w + 1
  w, h = math.max(w, q.dx * 3 + 1), h + q.h + 1
 end
 local all = { w = w, h = h }
 for i = 0, w * h - 1 do all[i] = 0 end
 for _, q in ipairs(frames) do
  for k = 1, 3 do
   local o, x0 = q[k], q.x + (k - 1) * q.dx
   for y = 0, q.h - 1 do
    for x = 0, q.w - 1 do all[(q.y + y) * w + x0 + x] = o[y * o.w + x] end
   end
   q[k] = nil
  end
 end
 out.w, out.h, out.png = w, h, png_write(all)
 return out
end

-- ---------------------------------------------------------------- all together

-- opens the theme for reading: src:get(name) gives the PNG, src:close() at the end
function TI.open(src)
 local f, cd, low
 if src.zip then
  f = io.open(src.zip, "rb")
  cd = f and read_directory(f)
  if not cd then
   if f then f:close() end
   return nil
  end
  low = cd:lower()
 end
 local o = {}
 function o:get(name)
  local png
  if f then
   local e = find_entry(cd, low, name, src.base)
   if not e or e.usize > MAX_BYTES then return nil end
   f:seek("set", e.off + 26)
   local a, b = string.unpack("<I2I2", f:read(4))
   f:seek("cur", a + b)
   png = f:read(e.csize)
   if e.method == 8 then png = to_string(inflate(png, 1, MAX_BYTES)) elseif e.method ~= 0 then return nil end
  else
   local p = io.open(src.dir .. "/" .. name .. ".png", "rb")
   if not p then return nil end
   png = p:read("a")
   p:close()
  end
  return png_size(png) and png or nil
 end
 function o:close() if f then f:close() end end
 return o
end

-- { thumb, groove, meter }; a part that is missing or not understood is left out
function TI.load(src)
 local out = {}
 if not src then return out end
 local theme = TI.open(src)
 if not theme then return out end
 local function part(key, reader, ...)
  for _, name in ipairs({ ... }) do
   local ok, res = pcall(function()
    local png = theme:get(name)
    if not png then return nil end
    local img = png_read(png)
    return img and reader(img)
   end)
   if ok and res then
    out[key] = res
    return
   end
  end
 end
 part("thumb", read_thumb, "mcp_volthumb")
 part("groove", read_groove, "mcp_volbg")
 part("meter", read_meter, "meter_strip_v", "meter_strip_v_rms")
 theme:close()
 return out
end

TI.png_read, TI.png_write = png_read, png_write -- for the tests

return TI
