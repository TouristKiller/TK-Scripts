-- TK Grid: wavetables for the window. Reads .wav, .wt and drawn .vitaltable files, keeps the list of folders, and works out
-- the pictures. The plug-in itself only reads .wav; the other two are written as .wav once (folder Grid tables).
return function(Gen)
local r = reaper
local T = { cache = {}, n = 0, dirs = {}, folders = {}, todo = {} }
local DATA = r.GetResourcePath():gsub("\\", "/") .. "/Data/TK Theme Bit/"
T.own = DATA .. "Grid tables/"
local PTS = 64 -- points per wave in a picture

-- a built-in table: its waves from the same formulas as in the plug-in, with the first 40 harmonics
local FN = {}
local function built(t)
  local env = setmetatable({}, { __index = math }) for _, k in ipairs { "a", "b" } do if t[k] and not FN[t[1] .. k] then FN[t[1] .. k] = load("local k, m = ... return " .. t[k], t[1], "t", env) end end
  local fa, fb = FN[t[1] .. "a"], FN[t[1] .. "b"]
  local n = math.min(t[2], 16) local o = { name = t[1], n = n, of = t[2], pics = {} }
  for i = 0, n - 1 do local m, w, pk = i / (n - 1), {}, 1e-9
    local A, B = {}, {} for k = 1, 40 do A[k], B[k] = fa(k, m), fb and fb(k, m) or 0 end
    for p = 0, PTS do local ph, v = 2 * math.pi * p / PTS, 0 for k = 1, 40 do v = v + A[k] * math.sin(ph * k) + B[k] * math.cos(ph * k) end w[p + 1] = v pk = math.max(pk, math.abs(v)) end
    for p = 1, PTS + 1 do w[p] = w[p] / pk end o.pics[i + 1] = w end
  return o
end

-- a file -> { size, count, get(wave) -> function(point) }, or nil and why not
local function wav(s)
  local p, fmt, ch, step, size, data = 13, nil, nil, nil, nil, nil
  while p + 8 <= #s do local id, len = s:sub(p, p + 3), (("<I4"):unpack(s, p + 4)) local a = p + 8
    if id == "fmt " and a + 15 <= #s then local tag, c, _, _, al, bits = ("<I2I2I4I4I2I2"):unpack(s, a) if tag == 0xFFFE and a + 25 <= #s then tag = ("<I2"):unpack(s, a + 24) end
      ch, step, fmt = c, al, tag == 3 and (bits == 32 and "<f" or bits == 64 and "<d") or tag == 1 and (bits == 16 and "<i2" or bits == 24 and "<i3" or bits == 32 and "<i4") or nil
    elseif id == "clm " then size = tonumber(s:sub(a, a + math.min(len, 40)):match("<!>%s*(%d+)")) or size
    elseif (id == "srge" or id == "srgo") and len >= 8 then size = ("<I4"):unpack(s, a + 4)
    elseif id == "data" then data = { a, math.min(len, #s - a + 1) } end
    p = a + len + len % 2 end
  if not fmt or not data or step < 1 then return nil, "This kind of .wav cannot be read." end
  local n = data[2] // step if n < 2 then return nil, "There is no sound in it." end
  if not size or size < 2 or size > n then size = n < 4096 and n or 2048 end
  if size > 4096 then return nil, "Its waves are too long for a wavetable." end
  local norm = fmt == "<i2" and 1 / 32768 or fmt == "<i3" and 1 / 8388608 or fmt == "<i4" and 1 / 2147483648 or 1
  return { size = size, count = n // size, get = function(k) local at = data[1] + k * size * step return function(i) return fmt:unpack(s, at + i * step) * norm end end }
end
local function wt(s)
  if #s < 12 then return nil, "Not a wavetable." end
  local size, count, fl = ("<I4I2I2"):unpack(s, 5) local fmt, b = "<f", 4 if fl & 4 ~= 0 then fmt, b = "<i2", 2 end
  if size < 2 or size > 4096 or count < 1 then return nil, "Not a wavetable." end count = math.min(count, (#s - 12) // (size * b))
  if count < 1 then return nil, "The file is not complete." end
  local norm = b == 2 and 1 / 32768 or 1
  return { size = size, count = count, get = function(k) local at = 13 + k * size * b return function(i) return fmt:unpack(s, at + i * b) * norm end end }
end
local B64 = {} for i = 1, 64 do B64[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = i - 1 end
local function unbase(s) local o, v, n = {}, 0, 0 for i = 1, #s do local q = B64[s:byte(i)] if q then v, n = (v << 6 | q) & 0xFFFFFF, n + 6 if n >= 8 then n = n - 8 o[#o + 1] = string.char(v >> n & 255) end end end return table.concat(o) end
-- only a table that is one row of drawn waves. The others are recipes that Vital works out itself
local function vital(s)
  local NO = "Vital makes this one itself. In Vital: open the table, export it as .wav, and use that file."
  local kinds = 0 for _ in s:gmatch('"keyframes"%s*:') do kinds = kinds + 1 end
  if kinds ~= 1 or not s:find('"wave_data"', 1, true) then return nil, NO end
  local keys = {} for obj in s:gmatch("{[^{}]*}") do local d, pos = obj:match('"wave_data"%s*:%s*"([^"]*)"'), tonumber(obj:match('"position"%s*:%s*([%d%.]+)')) if d and pos then keys[#keys + 1] = { pos, unbase(d) } end end
  table.sort(keys, function(a, b) return a[1] < b[1] end) if #keys < 1 or #keys[1][2] < 8192 then return nil, NO end
  if #keys > 1 and #keys < 4 then return nil, NO end
  local mix = not s:find('"interpolation_style"%s*:%s*0') and not s:find('"interpolation"%s*:%s*0') -- (0: steps from wave to wave)
  local count = #keys == 1 and 1 or 65
  return { size = 2048, count = count, get = function(k) local pos, a = count > 1 and k * 4 or 0, 1 while keys[a + 1] and keys[a + 1][1] <= pos do a = a + 1 end
    local p, q = keys[a], keys[a + 1] local x = mix and q and math.max(0, (pos - p[1]) / (q[1] - p[1])) or 0
    return function(i) local v = ("<f"):unpack(p[2], i * 4 + 1) if x > 0 then v = v + (("<f"):unpack(q[2], i * 4 + 1) - v) * x end return v end end }
end
local function read(path)
  local f = io.open(path, "rb") if not f then return nil, "The file is not here." end
  local s = f:read(48 * 1024 * 1024) or "" f:close()
  if s:sub(1, 4) == "RIFF" and s:sub(9, 12) == "WAVE" then return wav(s) elseif s:sub(1, 4) == "vawt" then return wt(s) elseif path:lower():match("%.vitaltable$") then return vital(s) end
  return nil, "Not a wavetable (.wav, .wt or .vitaltable)."
end
local function pics(q)
  local n = math.min(q.count, 16) q.n, q.of, q.pics = n, q.count, {} local top = 1e-9
  for i = 0, n - 1 do local get, w = q.get(n > 1 and math.floor(i * (q.count - 1) / (n - 1) + .5) or 0), {}
    for p = 0, PTS do local x = p * q.size / PTS local a = math.floor(x) local v = get(a % q.size) if x > a then v = v + (get((a + 1) % q.size) - v) * (x - a) end if v ~= v then v = 0 end w[p + 1] = v top = math.max(top, math.abs(v)) end q.pics[i + 1] = w end
  for _, w in ipairs(q.pics) do for p = 1, #w do w[p] = w[p] / top end end
end
function T.short(f) return Gen.TABLES[f] and f or (f:match("[^/]+$") or f):gsub("%.[^.]+$", "") end
-- for the picture: { name, n, of, pics } or { name, err }
function T.get(f)
  local key = f local c = T.cache[key] if c and (not c.err or r.time_precise() - c.at < 3) then return c end
  if T.n > 60 then T.cache, T.n = {}, 0 end
  if Gen.TABLES[f] then c = built(Gen.TABLES[f]) else
    local q, why = read(f) c = q or { err = why }
    if q then pics(q) q.get = nil end
    c.name = T.short(f) end
  c.at = r.time_precise() T.cache[key] = c T.n = T.n + 1 return c
end
-- an fft in place: re and im are 1 .. n, n a power of two; back = true: the way back (without 1 / n)
local TW = {}
function T.fft(re, im, back)
  local n = #re local j = 0
  for i = 0, n - 2 do if i < j then re[i + 1], re[j + 1], im[i + 1], im[j + 1] = re[j + 1], re[i + 1], im[j + 1], im[i + 1] end local k = n >> 1 while k <= j do j = j - k k = k >> 1 end j = j + k end
  local len = 2
  while len <= n do local half = len >> 1 local t = TW[len] if not t then t = {} for i = 0, half - 1 do t[i * 2 + 1], t[i * 2 + 2] = math.cos(2 * math.pi * i / len), math.sin(2 * math.pi * i / len) end TW[len] = t end
    for i = 0, half - 1 do local c, s = t[i * 2 + 1], back and t[i * 2 + 2] or -t[i * 2 + 2]
      for a = i + 1, n, len do local b = a + half local x, y = re[b] * c - im[b] * s, re[b] * s + im[b] * c re[b], im[b] = re[a] - x, im[a] - y re[a], im[a] = re[a] + x, im[a] + y end end
    len = len * 2 end
end
-- a wave of 2048 points -> its harmonics: a[k] sine, b[k] cosine, k = 1 .. 512; and back
function T.apart(w) local re, im = {}, {} for i = 1, 2048 do re[i], im[i] = w[i], 0 end T.fft(re, im) local a, b = {}, {} for k = 1, 512 do a[k], b[k] = -im[k + 1] / 1024, re[k + 1] / 1024 end return a, b end
function T.together(a, b) local re, im = {}, {} for i = 1, 2048 do re[i], im[i] = 0, 0 end for k = 1, math.min(#a, 512) do re[k + 1], im[k + 1] = b[k], -a[k] end T.fft(re, im, true) return re end
local function loud(w) local top = 0 for i = 1, 2048 do top = math.max(top, math.abs(w[i])) end return top end
function T.even(w) local top = loud(w) if top > 1e-9 then for i = 1, 2048 do w[i] = w[i] / top end end return w end
T.loud = loud
-- every wave of a table, at most `max` of them, as 2048 points
function T.waves(f, max)
  local o, t = {}, Gen.TABLES[f]
  if t then T.get(f) if not FN[t[1] .. "a"] then built(t) end local n = math.min(t[2], max)
    for i = 0, n - 1 do local m, a, b = n > 1 and i / (n - 1) or 0, {}, {} for k = 1, 512 do a[k], b[k] = FN[t[1] .. "a"](k, m), t.b and FN[t[1] .. "b"](k, m) or 0 end o[i + 1] = T.even(T.together(a, b)) end return o end
  local q, why = read(f) if not q then return nil, why end local n = math.min(q.count, max)
  for i = 0, n - 1 do local get, w = q.get(n > 1 and math.floor(i * (q.count - 1) / (n - 1) + .5) or 0), {}
    for p = 0, 2047 do local x = p * q.size / 2048 local a = math.floor(x) local v = get(a) if x > a then v = v + (get((a + 1) % q.size) - v) * (x - a) end w[p + 1] = v == v and v or 0 end o[i + 1] = w end
  return o
end
-- the points in a row -> a .wav in dir. Never over another file: the same name with a number then
local function store(o, size, dir, base)
  local top = 1e-9 for i = 1, #o do top = math.max(top, math.abs(o[i])) end
  local t = {} for i = 1, #o, 256 do local e = math.min(i + 255, #o) for j = i, e do o[j] = o[j] / top end t[#t + 1] = ("<" .. ("f"):rep(e - i + 1)):pack(table.unpack(o, i, e)) end
  local data, clm = table.concat(t), ("<!>%d 10000000 wavetable"):format(size) if #clm % 2 == 1 then clm = clm .. " " end
  local body = "WAVE" .. "fmt " .. ("<I4I2I2I4I4I2I2"):pack(16, 3, 1, 44100, 176400, 4, 32) .. "clm " .. ("<I4"):pack(#clm) .. clm .. "data" .. ("<I4"):pack(#data) .. data
  body = "RIFF" .. ("<I4"):pack(#body) .. body
  r.RecursiveCreateDirectory(dir, 0)
  for i = 1, 999 do local p = dir .. base .. (i > 1 and " " .. i or "") .. ".wav" local h = io.open(p, "rb") local s = h and h:read("a") if h then h:close() end
    if not s then h = io.open(p, "wb") if not h then return nil, "Could not write " .. p end local ok = h:write(body) ok = h:close() and ok
      h = io.open(p, "rb") s = h and h:read("a") if h then h:close() end if not ok or s ~= body then os.remove(p) return nil, "Could not write it (is the disk full?)." end return p, size
    elseif s == body then return p, size end end
  return nil, "Could not write " .. base
end
T.mine = DATA .. "Wavetables/"
function T.keep(waves, name) local o = {} for _, w in ipairs(waves) do for i = 1, 2048 do o[#o + 1] = w[i] end end
  name = name:gsub('[%c\\/:*?"<>|]', " "):gsub("^[%s.]+", ""):gsub("[%s.]+$", "") if name == "" then name = "My table" end
  local p, e = store(o, 2048, T.mine, name) if p and T.started then T.start() end return p, e end
-- what goes into the patch for a file: its path and points per wave. A .wt or .vitaltable is written as .wav first
function T.take(f)
  if Gen.TABLES[f] then return f, 2048 end
  local q, why = read(f) if not q then return nil, why end
  if f:lower():match("%.wav$") then return f, q.size end
  local o = {} for k = 0, q.count - 1 do local get = q.get(k) for i = 0, q.size - 1 do local v = get(i) if v ~= v then v = 0 end o[#o + 1] = v end end
  return store(o, q.size, T.own, T.short(f))
end

-- the list: folders of other synths and of your own, read bit by bit ----------------------------------------------------
local function has(d) r.EnumerateFiles(d, -1) r.EnumerateSubdirectories(d, -1) return r.EnumerateFiles(d, 0) or r.EnumerateSubdirectories(d, 0) end
function T.start()
  local home, pd = (os.getenv("USERPROFILE") or os.getenv("HOME") or ""):gsub("\\", "/"), (os.getenv("PROGRAMDATA") or ""):gsub("\\", "/")
  local l, seen = {}, {} local function put(d, name) d = d:gsub("\\", "/"):gsub("/+$", "") if d ~= "" and not seen[d:lower()] and has(d) then seen[d:lower()] = true l[#l + 1] = { p = d, name = name, deep = 0 } end end
  put(DATA .. "Wavetables", "My wavetables")
  for d in r.GetExtState("TK Grid", "tabledirs"):gmatch("[^\n]+") do put(d, d:match("[^/]+$") or d) end
  -- the folders chosen in Bit's Wavetable LFO
  local f = io.open(DATA .. "wavetables.txt", "rb") if f then for line in f:lines() do local d = line:match("^F\t([^\r]+)") if d then local n = d:match("[^/\\]+$") or d put(d, (n:lower() == "tables" or n:lower() == "wavetables") and d:match("([^/\\]+)[/\\][^/\\]+$") or n) end end f:close() end
  put(home .. "/Documents/Xfer/Serum 2 Presets/Tables", "Serum 2") put(home .. "/Documents/Xfer/Serum Presets/Tables", "Serum")
  if pd ~= "" then put(pd .. "/Surge XT/wavetables", "Surge XT") else put("/Library/Application Support/Surge XT/wavetables", "Surge XT") put("/usr/share/surge-xt/wavetables", "Surge XT") end
  put(home .. "/Documents/Vital", "Vital") put(home .. "/Music/Vital", "Vital")
  T.folders, T.todo, T.nf = {}, l, 0
end
function T.scan()
  local t0 = r.time_precise()
  while #T.todo > 0 and r.time_precise() - t0 < .004 do
    local n = table.remove(T.todo, 1) n.files = {} r.EnumerateFiles(n.p, -1) r.EnumerateSubdirectories(n.p, -1)
    -- (Vital's folder is full of presets: there only what lies in a folder Wavetables)
    local ok = n.name ~= "Vital" and not (n.vital and not n.p:lower():find("/wavetables", 1, true))
    for i = 0, 9999 do local f = r.EnumerateFiles(n.p, i) if not f or T.nf > 20000 then break end local e = f:lower():match("%.([^.]+)$") if ok and (e == "wav" or e == "wt" or e == "vitaltable") then n.files[#n.files + 1] = { p = n.p .. "/" .. f, name = f:gsub("%.[^.]+$", ""), low = f:lower() } T.nf = T.nf + 1 end end
    table.sort(n.files, function(a, b) return a.low < b.low end)
    if #n.files > 0 then T.folders[#T.folders + 1] = n end
    local sub = {} if n.deep < 7 then for i = 0, 999 do local s = r.EnumerateSubdirectories(n.p, i) if not s then break end sub[#sub + 1] = { p = n.p .. "/" .. s, name = (n.name:find("^Vital") and n.name:gsub(" / Factory Presets", "") or n.name) .. " / " .. s, deep = n.deep + 1, vital = n.vital or n.name == "Vital" } end end
    table.sort(sub, function(a, b) return a.name:lower() < b.name:lower() end) for i, s in ipairs(sub) do table.insert(T.todo, i, s) end
  end
  return #T.todo == 0
end
function T.add_dir(d) d = d:gsub("\\", "/"):gsub("/+$", "") local s = r.GetExtState("TK Grid", "tabledirs") if not ("\n" .. s .. "\n"):find("\n" .. d .. "\n", 1, true) then r.SetExtState("TK Grid", "tabledirs", s == "" and d or s .. "\n" .. d, true) end T.start() end
-- the table before or after f, in its own folder
function T.beside(f, step)
  local l = {} if Gen.TABLES[f] then for i, t in ipairs(Gen.TABLES) do l[i] = t[1] end
  else local dir = f:match("^(.*)/") or "" r.EnumerateFiles(dir, -1) for i = 0, 9999 do local x = r.EnumerateFiles(dir, i) if not x then break end if x:lower():match("%.wav$") or x:lower():match("%.wt$") then l[#l + 1] = dir .. "/" .. x end end table.sort(l, function(a, b) return a:lower() < b:lower() end) end
  for i, x in ipairs(l) do if x == f then return l[(i - 1 + step) % #l + 1] end end return l[1]
end
return T
end
