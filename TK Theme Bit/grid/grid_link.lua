-- TK Grid: the REAPER side. Files are named after their own contents (hash), so another patch is another
-- file: copies, undo and two instances with different patches can never get in each other's way.
return function(Gen, quiet) -- (quiet: only to read patches, the script that asks keeps its own gmem)
local r = reaper
-- .jsfx-inc: REAPER loads such a file as a plug-in like any other, but does not list it among the effects to add. Every
-- cable change makes a file, so without this they would fill the FX browser.
local Link = { SUB = "TK Grid", EXT = ".jsfx-inc" }
if not quiet then r.gmem_attach("TKGrid") end

local function dir() return r.GetResourcePath() .. "/Effects/" .. Link.SUB end
function Link.install(p)
  local txt, h, man = Gen.build(p)
  r.RecursiveCreateDirectory(dir(), 0)
  local path = ("%s/grid_%s%s"):format(dir(), h, Link.EXT)
  local f = io.open(path, "rb") local old = f and f:read("a") if f then f:close() end
  if old ~= txt then f = assert(io.open(path, "wb")) f:write(txt) f:close() end
  return ("%s/grid_%s%s"):format(Link.SUB, h, Link.EXT), man, old ~= txt
end

-- (the first versions were in a folder TK Grid Proof: still known, and put in the new place at the next change)
function Link.ident(tr, fx) local _, n = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident") n = n and n:gsub("\\", "/") return n and (n:match("TK Grid/(grid_%x+)%.jsfx") or n:match("TK Grid Proof/(grid_%x+)%.jsfx")) end

-- the plug-in's part of the track's text: from <JS to its closing >, and the <JS_SER after it
local function find(chunk, guid)
  local at = chunk:find("FXID " .. guid, 1, true) if not at then return end
  local a, e = nil, 1
  while true do local x = chunk:find("\n<JS \"?[^\n]*\n", e) or chunk:find("\n%s*<JS \"?[^\n]*\n", e) if not x or x > at then break end a = x + 1 e = x + 1 end
  return a, at
end
local B64 = {} for i = 1, 64 do B64[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(i, i)] = i - 1 end
local function unb64(s) local o, n, b = {}, 0, 0 for c in s:gmatch("[%w%+/]") do n = n << 6 | B64[c] b = b + 6 if b >= 8 then b = b - 8 o[#o + 1] = string.char(n >> b & 255) n = n & ((1 << b) - 1) end end return table.concat(o) end

-- the patch of a plug-in, read from the project itself (works when the file is missing too)
function Link.patch(tr, fx)
  local _, c = r.GetTrackStateChunk(tr, "", false)
  local a, z = find(c, r.TrackFX_GetFXGUID(tr, fx)) if not a then return end
  local ser = c:sub(a, z):match("<JS_SER\r?\n(.-)>") if not ser then return end
  local raw = unb64(ser) if #raw < 9 then return end
  local n = ("<I4"):unpack(raw, 5)
  local ok, p = pcall(Gen.decode, raw:sub(9, 8 + n)) return ok and type(p) == "table" and p or nil
end

-- the track's text with another file in the plug-in's place. vals = { [slider number] = value } to write into it
local function filetext(c, guid, file, vals)
  local a = find(c, guid) if not a then return end
  local e = c:find("\n", a, true)
  local line = c:sub(a, e - 1):gsub('^<JS "[^"]*"', function() return '<JS "' .. file .. '"' end):gsub("^<JS [^\"]%S*", function() return '<JS "' .. file .. '"' end)
  local rest = c:sub(e)
  if vals and next(vals) then
    -- (64 values, then the name of the preset, then the values from 65 on)
    local l = rest:match("^\n([^\n]*)") local t, name, p = {}, nil, 1
    while true do local a, b, x = l:find("^%s*(%S+)", p) if not a then break end
      if #t == 64 and not name then local q = x:sub(1, 1) if q == '"' or q == "'" or q == "`" then b = l:find(q, l:find(q, p, true) + 1, true) or #l x = l:sub(p, b):gsub("^%s+", "") end name = x else t[#t + 1] = x end
      p = b + 1 end
    for n, v in pairs(vals) do while #t < n do t[#t + 1] = "-" end t[n] = ("%.10g"):format(v) end
    if name or #t > 64 then table.insert(t, 65, name or '""') end
    rest = "\n" .. table.concat(t, " ") .. rest:sub(#l + 2)
  end
  return c:sub(1, a - 1) .. line .. rest
end
local function text(tr) local _, c = r.GetTrackStateChunk(tr, "", false) return c end
local function setfile(tr, fx, file, vals)
  local c = filetext(text(tr), r.TrackFX_GetFXGUID(tr, fx), file, vals)
  return c and r.SetTrackStateChunk(tr, c, false) or false
end

function Link.add(tr, p)
  local file, man = Link.install(p)
  return r.TrackFX_AddByName(tr, "JS:" .. file, false, -1), man
end

-- Another patch in the same place: same FXID, knobs, automation and links. With `carry` the running notes and echoes go
-- along, see "Another file takes over" in grid_gen.lua. Two ways, because REAPER compiles a file while it holds the track:
-- * playing back, REAPER works ahead and nobody hears that: the file name in the track's text is replaced, nothing more.
-- * played live it would be a gap. REAPER keeps a loaded plug-in when the text names the same file at the same place,
--   whatever its FXID. So the new file is loaded beside the old one, takes over between two blocks, the old one goes, and
--   the text puts FXID, envelopes and links back without loading anything. (Playing back this would move echoes in time.)
-- done(ok, seconds REAPER was busy, notes went along, "live" or "place")
Link.busy = false
function Link.swap(tr, fx, new, carry, done)
  if Link.busy then return false, "busy" end
  done = done or function() end
  local old = Link.patch(tr, fx) if not old then return false, "no patch" end
  local _, ho, mo = Gen.build(old)
  -- a file from an earlier generator has its states in another order: then nothing goes along
  if "grid_" .. ho ~= Link.ident(tr, fx) then carry = false end
  local file, mn = Link.install(new)
  local fresh = Link.fresh Link.fresh = nil -- another patch was opened: every knob as that patch says, not as it stands now
  if file:find(Link.ident(tr, fx) or "?", 1, true) then
    if fresh then
      r.Undo_BeginBlock2(0) if Link.pre then Link.pre() Link.pre = nil end
      for _, m in ipairs(new.mods) do for _, k in ipairs(Gen.knobs(new, m)) do r.TrackFX_SetParam(tr, fx, m.s[k[1]] - 1, Gen.raw(k, m.k[k[1]] or k[3])) end end
      r.Undo_EndBlock2(0, Link.undo or "TK Grid: open patch", -1)
    end
    done(true, 0, true, "same") return true
  end
  local guid = r.TrackFX_GetFXGUID(tr, fx)
  -- the knobs both have; the others start at their default
  local had, vals, raw = {}, {}, {}
  if not fresh then for _, m in ipairs(old.mods) do for k, n in pairs(m.s) do had[n] = m.id .. "." .. k .. "." .. m.type end end end
  for i = 1, Gen.SLOTS do r.gmem_write(select(2, Gen.passed(i)), 0) end
  for _, m in ipairs(new.mods) do for _, k in ipairs(Gen.knobs(new, m)) do local n = m.s[k[1]]
    if had[n] == m.id .. "." .. k[1] .. "." .. m.type then r.gmem_write(select(2, Gen.passed(n)), 1) else vals[n] = m.k[k[1]] or k[3] raw[n] = Gen.raw(k, vals[n]) end end end
  local title = Link.undo or "Grid: change patch"
  local pre = Link.pre Link.pre = nil -- something of the caller's that belongs to the same undo step
  local function before() if pre then pre() pre = nil end end
  local function drop() r.gmem_write(18, 0) r.gmem_write(12, 0) end
  local function place(ok)
    r.gmem_write(18, ok and mn.hn or 0)
    r.Undo_BeginBlock2(0) before()
    local t = r.time_precise() local res = setfile(tr, fx, file, vals) t = r.time_precise() - t
    r.Undo_EndBlock2(0, title, -1)
    if not ok then drop() Link.busy = false return done(res, t, false, "place") end
    -- the new one reads what is waiting for it at its first block
    local t0 = r.time_precise()
    local function free() if r.gmem_read(30) ~= r.gmem_read(12) and r.time_precise() - t0 < .5 then return r.defer(free) end local went = r.gmem_read(30) == r.gmem_read(12) drop() Link.busy = false done(res, t, went, "place") end
    free()
  end
  if not carry or r.Audio_IsRunning() ~= 1 then drop() place(false) return true end
  local function map(at, a, b) local ix = {} for i, n in ipairs(a) do ix[n] = i - 1 end for i, n in ipairs(b) do r.gmem_write(at + i - 1, ix[n] or -1) end end
  map(48000, mo.g, mn.g) map(49000, mo.v, mn.v) map(47000, mo.bufs, mn.bufs)
  local ix = {} for i, n in ipairs(mo.bufs) do ix[n] = mo.bw[i] end for i, n in ipairs(mn.bufs) do r.gmem_write(46000 + i - 1, ix[n] or 0) end
  r.gmem_write(15, mo.os) r.gmem_write(16, #mo.v) r.gmem_write(17, mo.poly) r.gmem_write(33, mo.maxb) r.gmem_write(18, 0)
  for i = 26, 32 do r.gmem_write(i, 0) end r.gmem_write(13, 0) r.gmem_write(34, 0) r.gmem_write(35, 0)
  r.gmem_write(10, r.CSurf_TrackToID(tr, false) - 1) r.gmem_write(11, fx)
  local token = math.floor(r.time_precise() * 1000) % 1000000 + 1
  r.gmem_write(12, token)
  Link.busy = true
  local function got(i, max) local t = r.time_precise() while r.gmem_read(i) ~= token do if r.time_precise() - t > max then return false end end return true end
  -- in one go, without giving REAPER's other work a turn in between: so nothing changes meanwhile and undo sees one step
  local function live()
    r.Undo_BeginBlock2(0) r.PreventUIRefresh(1) before()
    local t = r.time_precise()
    local T = text(tr)
    r.gmem_write(18, mn.hn)
    local N = r.TrackFX_AddByName(tr, "JS:" .. file, false, -1)
    local ok, res = false, false
    if N >= 0 then
      local wet, was = r.TrackFX_GetParamFromIdent(tr, fx, ":wet"), Gen.size(old)
      for i = 0, Gen.size(new) - 1 do if raw[i + 1] or i < was then r.TrackFX_SetParam(tr, N, i, raw[i + 1] or (r.TrackFX_GetParam(tr, fx, i))) end end
      r.TrackFX_SetParam(tr, N, r.TrackFX_GetParamFromIdent(tr, N, ":wet"), (r.TrackFX_GetParam(tr, fx, wet)))
      r.TrackFX_SetEnabled(tr, N, r.TrackFX_GetEnabled(tr, fx))
      if N ~= fx + 1 then r.TrackFX_CopyToTrack(tr, N, tr, fx + 1, true) end
      if got(27, 1) then r.gmem_write(28, token) ok = got(30, .3) end
      if not ok then drop() end
      r.TrackFX_Delete(tr, fx)
      local n = filetext(T, guid, file, vals) res = n and r.SetTrackStateChunk(tr, n, false)
      r.gmem_write(31, token)
    end
    t = r.time_precise() - t
    r.PreventUIRefresh(-1) r.Undo_EndBlock2(0, title, -1)
    local t0 = r.time_precise()
    local function free() if r.time_precise() - t0 < .06 then return r.defer(free) end drop() Link.busy = false done(res, t, ok, "live") end
    free()
  end
  local t0 = r.time_precise()
  local function wait()
    if not r.ValidatePtr2(0, tr, "MediaTrack*") or r.TrackFX_GetFXGUID(tr, fx) ~= guid then drop() Link.busy = false return done(false, 0, false, "gone") end
    -- (the first block can come without a play state)
    if r.gmem_read(13) == token and (r.gmem_read(35) % 2 == 1 or r.GetPlayState() & 1 == 0 or r.time_precise() - t0 > .25) then
      local ahead = r.gmem_read(35) % 2 == 1 and r.gmem_read(34) - r.GetPlayPosition2() > .04
      if not ahead then return live() end
      if r.gmem_read(26) >= mo.maxb then r.gmem_write(31, token) r.gmem_write(32, 1) return place(true) end
    end
    if r.time_precise() - t0 > (r.gmem_read(13) == token and 1.5 or .4) then drop() place(false) else r.defer(wait) end
  end
  wait() return true
end

-- plug-ins whose file is not here (another computer, a cleaned folder): made again from the project
function Link.repair(proj)
  local n = 0
  for i = 0, r.CountTracks(proj or 0) - 1 do local tr = r.GetTrack(proj or 0, i)
    local _, c = r.GetTrackStateChunk(tr, "", false)
    if c:find("TK Grid[ Prof]*/grid_") then for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      local a, z = find(c, r.TrackFX_GetFXGUID(tr, fx))
      local f, h = nil, nil if a then f, h = c:sub(a, z):match("^<JS \"?(TK Grid[ Prof]*/(grid_%x+)%.jsfx[%-inc]*)") end
      if h and not r.file_exists(r.GetResourcePath() .. "/Effects/" .. f) then
        local p = Link.patch(tr, fx)
        if p then local file = Link.install(p) if file:find(h, 1, true) then r.TrackFX_SetOffline(tr, fx, true) r.TrackFX_SetOffline(tr, fx, false) else setfile(tr, fx, file) end n = n + 1 end
      end
    end end
  end
  return n
end
return Link
end
