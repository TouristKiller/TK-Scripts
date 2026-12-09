-- TK Theme Bit: REAPER's stretch variants (pitch-shift submodes) as settings, shared by
-- Clip Edit and the Inspector. P.model(names) -> { fields, tup }; P.pick(model, cur, field, value).
local P = {}

-- the variants (submodes) of a stretch algorithm as settings: every name taken apart into fields
-- ("Transients: Smooth", "50ms window", "Preserve Formants (Low Pitches)", "[Multi-Stereo]", a
-- flag such as "Mid/Side"), so each field gets its own slider or key instead of one long list.
function P.parse(name)
  local f, flags, ord = {}, {}, {}
  local function set(k, v) if f[k] == nil then ord[#ord + 1] = k end; f[k] = v end
  local s = name
  if s:match("^%[default settings%]") then return f, flags, ord end
  s = s:gsub("%s*%[([^%]]+)%]", function(b)
    local bl = b:lower()
    if bl:find("multi") then set("Channels", bl:find("mono") and "Multi-mono" or "Multi-stereo")
    else flags[#flags + 1] = b end
    return ""
  end)
  local sync = s:match("^Synchronized:%s*(.*)$")
  if sync then flags[#flags + 1] = "Synchronized"; s = sync end
  local fft, an, sy = s:match("^FFT:%s*(%S+)%s+analysis:%s*(%S+)%s+synthesis:%s*(%S+)$")
  if fft then
    local a1, a2 = an:match("^([^%(]+)%(?([^%)]*)%)?$")
    local s1, s2 = sy:match("^([^%(]+)%(?([^%)]*)%)?$")
    set("FFT", fft); set("Analysis", a1); set("Analysis window", a2 ~= "" and a2 or "hann")
    set("Synthesis", s1); set("Synthesis window", s2 ~= "" and s2 or "hann")
    return f, flags, ord
  end
  for tok in (s .. ","):gmatch("%s*([^,]-)%s*,") do
    if tok ~= "" then
      local k, v = tok:match("^([^:]+):%s*(.+)$")
      local tl = tok:lower()
      if k then
        if k == "Channel Mode" then k, v = "Channels", (v:lower():find("mono") and "Multi-mono" or "Multi-stereo") end
        set(k, v)
      elseif tl == "multi-stereo" or tl == "multi-mono" then set("Channels", tl:find("mono") and "Multi-mono" or "Multi-stereo")
      elseif tok:match("^[%d%.]+%a* %a+$") then
        local val, key = tok:match("^(%S+) (%a+)$")
        set(key:sub(1, 1):upper() .. key:sub(2), val)
      elseif tok:match("^.-%s*%(.+%)$") then
        local fam, var = tok:match("^(.-)%s*%((.+)%)$")
        set(fam, var)
      elseif tl ~= "normal" and tl ~= "default" and tl ~= "default settings" then
        flags[#flags + 1] = tok
      end
    end
  end
  return f, flags, ord
end
-- a value's place for sorting: its number ("1/2" = 0.5), else nil
function P.num(v)
  local nv = P.note(v)
  if nv then return nv end
  local a, b = v:match("^(%d+)/(%d+)")
  if a then return tonumber(a) / tonumber(b) end
  return tonumber(v:match("^[%d%.]+"))
end
-- a note value's length in whole notes ("1/16 note", "1/8 note triplet", "whole note dotted"), else nil
function P.note(v)
  local base, rest = v:match("^(%S+) note%s*(%a*)$")
  if not base then return nil end
  local a, b = base:match("^(%d+)/(%d+)$")
  local len = base == "whole" and 1 or (a and tonumber(a) / tonumber(b))
  if not len then return nil end
  if rest == "triplet" then len = len * 2 / 3 elseif rest == "dotted" then len = len * 1.5 end
  return len
end
-- the values a slider steps through: with a unit switch (ReaReaRea's Fade in ms or in notes)
-- only those of the unit it is in now
function P.slider_vals(model, sub, fd)
  if not fd.unit then return fd.vals end
  local now = (model.tup[sub + 1] or {})[fd.name]
  local u = fd.unit[now]
  if not u then return fd.vals end
  local out = {}
  for _, v in ipairs(fd.vals) do if fd.unit[v] == u then out[#out + 1] = v end end
  return out
end
-- what an absent field means (REAPER leaves the default out of the name)
P.NONE = { Channels = "Stereo", Transients = "Crisp", Detector = "Compound", ["Pitch Mode"] = "HighSpeed",
  Window = "Standard", ["Preserve Formants"] = "Off" }
-- short names for the 70 px label column and the keys (the full name is in the tooltip)
P.SHORT = { ["Analysis window"] = "Ana. win", ["Synthesis window"] = "Syn. win", ["Preserve Formants"] = "Formants",
  ["Pitch Mode"] = "Pitch", ["Independent Phase"] = "Ind. phase", ["Time Domain Smoothing"] = "Smoothing",
  Synchronized = "Sync", Transients = "Transient" }
-- what a value is called on screen (REAPER's names use short words)
local WIN = { hann = "Hann", ham = "Hamming", bman = "Blackman-Harris", rect = "Rectangular", tri = "Triangular" }
P.DISP = { ["Analysis window"] = WIN, ["Synthesis window"] = WIN }
function P.text(fd, v)
  if v == nil then return "Default" end
  return (fd.disp and fd.disp[v]) or v
end
-- a variant's value of a field as shown (Simple windowed's fade: its part of the window and its ms)
function P.show(model, sub, fd)
  local sh = model.show and model.show[sub + 1]
  return (sh and sh[fd.name]) or P.text(fd, (model.tup[sub + 1] or {})[fd.name])
end
function P.model(names)
  local fields, byname, tup = {}, {}, {}
  -- REAPER's first variant can be "[default settings]": no fields of its own (Rrreeeaaa). It is
  -- left out of the fields' values, so no slider gets a "Default" end that resets the others.
  local defvar = names[1] ~= nil and names[1]:match("^%[default settings%]") ~= nil
  local function field(nm, kind)
    local fd = byname[nm]
    if not fd then fd = { name = nm, kind = kind, vals = {}, seen = {} }; byname[nm] = fd; fields[#fields + 1] = fd end
    return fd
  end
  -- the flags that never come together are one choice (Monophonic / Speech; Default / High Quality / Fast)
  local flagsets, cooc, order, ords = {}, {}, {}, {}
  for i, nm in ipairs(names) do
    local f, flags, ord = P.parse(nm)
    flagsets[i], ords[i] = flags, ord
    for _, a in ipairs(flags) do
      if not cooc[a] then cooc[a] = {}; order[#order + 1] = a end
      for _, b in ipairs(flags) do if a ~= b then cooc[a][b] = true end end
    end
    tup[i] = f
  end
  -- Simple windowed: REAPER names the fade in ms, but it is a part of the window (1/2, 1/3, 1/5,
  -- 1/7, in that order per window), so a slider in ms moved with the window. As a part it stays.
  local show
  local sw = #names > 0
  for _, nm in ipairs(names) do if not nm:match("^[%d%.]+ms window, [%d%.]+ms fade$") then sw = false end end
  if sw then
    local nth, big = {}, {}
    local cnt, wmax = {}, -1
    for i, nm in ipairs(names) do
      local w = tonumber(nm:match("^([%d%.]+)"))
      cnt[w] = (cnt[w] or 0) + 1
      nth[i] = cnt[w]
      if w > wmax then wmax = w end
    end
    for i, nm in ipairs(names) do
      local w, f = nm:match("^([%d%.]+)ms window, ([%d%.]+)ms fade$")
      if tonumber(w) == wmax then big[nth[i]] = math.floor(wmax / math.max(tonumber(f), 0.001) + 0.5) end
    end
    show = {}
    for i, nm in ipairs(names) do
      local f = nm:match("([%d%.]+)ms fade$")
      local k = big[nth[i]]
      if not k then show = nil; break end
      tup[i].Fade = "1/" .. k
      show[i] = { Fade = ("1/%d (%s ms)"):format(k, f) }
    end
    if not show then for i, nm in ipairs(names) do tup[i].Fade = nm:match("([%d%.]+ms) fade$") end end
  end
  -- a field in ms and in note values (ReaReaRea's tempo synchronized fades) gets a switch of its
  -- own, "<field> sync": Time / Tempo, so its slider stays in one unit
  local units = {}
  for i = 1, #names do
    for k, v in pairs(tup[i]) do
      if type(v) == "string" then
        local u = P.note(v) and "Tempo" or (v:match("^[%d%.]+ms$") and "Time") or nil
        if u then units[k] = units[k] or {}; units[k][u] = true end
      end
    end
  end
  local synced = {}
  for k, us in pairs(units) do if us.Tempo and us.Time then synced[k] = true end end
  for i = 1, #names do
    for k in pairs(synced) do
      local v = tup[i][k]
      if v then
        tup[i][k .. " sync"] = P.note(v) and "Tempo" or "Time"
        for j, o in ipairs(ords[i]) do if o == k then table.insert(ords[i], j + 1, k .. " sync"); break end end
      end
    end
  end
  local groups = {}
  for _, a in ipairs(order) do
    local g
    for _, gg in ipairs(groups) do
      local ok = true
      for _, m in ipairs(gg) do if cooc[a][m] then ok = false end end
      if ok then g = gg; break end
    end
    if g then g[#g + 1] = a else groups[#groups + 1] = { a } end
  end
  local gof = {}
  for gi, g in ipairs(groups) do for _, a in ipairs(g) do gof[a] = gi end end
  local function gkey(a) return #groups[gof[a]] == 1 and a or ("\1" .. gof[a]) end
  for i, flags in ipairs(flagsets) do
    for _, a in ipairs(flags) do tup[i][gkey(a)] = #groups[gof[a]] == 1 and "On" or a end
  end
  -- the fields, in the order their first value comes; values sorted by number where they are numbers
  for i = defvar and 2 or 1, #names do
    local keys = {}
    for _, a in ipairs(flagsets[i]) do keys[#keys + 1] = gkey(a) end
    for _, k in ipairs(ords[i]) do keys[#keys + 1] = k end
    for _, k in ipairs(keys) do
      local fd = field(k, tup[i][k] == "On" and "flag" or "choice")
      local v = tup[i][k]
      if not fd.seen[v] then fd.seen[v] = true; fd.vals[#fd.vals + 1] = v end
    end
  end
  for _, fd in ipairs(fields) do
    if fd.name:sub(1, 1) == "\1" then fd.label = "Mode" end
    local missing = false
    for i = defvar and 2 or 1, #names do if tup[i][fd.name] == nil then missing = true; break end end
    if fd.kind == "flag" then fd.vals = { "Off", "On" }
    else
      local allnum = true
      for _, v in ipairs(fd.vals) do if not P.num(v) then allnum = false end end
      if allnum then table.sort(fd.vals, function(a, b) return P.num(a) < P.num(b) end) end
      fd.num = allnum
      if missing then table.insert(fd.vals, 1, P.NONE[fd.name] or "Default") end
      fd.none = missing and fd.vals[1] or nil
    end
    fd.label = fd.label or fd.name
    fd.short = P.SHORT[fd.label] or fd.label
    fd.disp = P.DISP[fd.name]
    fd.seen = nil
    if synced[fd.name] then
      fd.unit = {}
      for _, v in ipairs(fd.vals) do fd.unit[v] = P.note(v) and "Tempo" or "Time" end
    end
    if synced[fd.name:match("^(.*) sync$") or ""] then fd.vals = { "Time", "Tempo" } end
    -- REAPER's own "?" (a shape it has no name for) is not offered
    if #fd.vals > 1 then
      for j = #fd.vals, 1, -1 do if fd.vals[j] == "?" then table.remove(fd.vals, j) end end
    end
  end
  for i = defvar and 2 or 1, #names do
    for _, fd in ipairs(fields) do
      if tup[i][fd.name] == nil then tup[i][fd.name] = fd.kind == "flag" and "Off" or fd.none end
    end
  end
  -- "[default settings]" is the one combination no other variant has (Rrreeeaaa: FFT 32768,
  -- 1/2, 4x, Hann): when exactly one is missing, that is its values, so the sliders show them
  if defvar and #fields > 0 then
    local prod = 1
    for _, fd in ipairs(fields) do prod = prod * #fd.vals end
    if prod == #names and prod <= 200000 then
      local seen = {}
      for i = 2, #names do
        local k = {}
        for j, fd in ipairs(fields) do k[j] = tostring(tup[i][fd.name]) end
        seen[table.concat(k, "\0")] = true
      end
      local acc, found = {}, nil
      local function walk(j)
        if found then return end
        if j > #fields then
          if not seen[table.concat(acc, "\0")] then found = { table.unpack(acc) } end
          return
        end
        for _, v in ipairs(fields[j].vals) do acc[j] = v; walk(j + 1) end
        acc[j] = nil
      end
      walk(1)
      if found then for j, fd in ipairs(fields) do tup[1][fd.name] = found[j] end end
    end
  end
  return { fields = fields, tup = tup, defvar = defvar, show = show }
end
-- the variant with field fname set to v, the others kept where they can be (exact first, else the
-- most fields kept, the lowest number on a tie); 0-based like REAPER's
function P.pick(model, cur, fname, v)
  local want = model.tup[cur + 1] or model.tup[1]
  local best, bs = nil, -1
  for i, t in ipairs(model.tup) do
    if t[fname] == v then
      local sc = 0
      for _, fd in ipairs(model.fields) do if fd.name ~= fname and t[fd.name] == want[fd.name] then sc = sc + 1 end end
      if sc > bs then best, bs = i, sc end
    end
  end
  return best and best - 1 or cur
end

return P
