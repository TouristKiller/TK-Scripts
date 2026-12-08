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
  local a, b = v:match("^(%d+)/(%d+)")
  if a then return tonumber(a) / tonumber(b) end
  return tonumber(v:match("^[%d%.]+"))
end
-- what an absent field means (REAPER leaves the default out of the name)
P.NONE = { Channels = "Stereo", Transients = "Crisp", Detector = "Compound", ["Pitch Mode"] = "HighSpeed",
  Window = "Standard", ["Preserve Formants"] = "Off" }
-- short names for the 70 px label column and the keys (the full name is in the tooltip)
P.SHORT = { ["Analysis window"] = "Ana. win", ["Synthesis window"] = "Syn. win", ["Preserve Formants"] = "Formants",
  ["Pitch Mode"] = "Pitch", ["Independent Phase"] = "Ind. phase", ["Time Domain Smoothing"] = "Smoothing",
  Synchronized = "Sync", Transients = "Transient" }
function P.model(names)
  local fields, byname, tup = {}, {}, {}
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
  for i = 1, #names do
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
    for i = 1, #names do if tup[i][fd.name] == nil then missing = true; break end end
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
    fd.seen = nil
  end
  for i = 1, #names do
    for _, fd in ipairs(fields) do
      if tup[i][fd.name] == nil then tup[i][fd.name] = fd.kind == "flag" and "Off" or fd.none end
    end
  end
  return { fields = fields, tup = tup }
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
