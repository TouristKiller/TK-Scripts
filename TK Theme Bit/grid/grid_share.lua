-- TK Grid: a Grid as a line of text, to put in a forum post or a message, and back.
-- TKG1:<text>=   The text is base64url of: 3 bytes check, then the patch (JSON, only what is not standard), packed with a list
-- of words that both sides know. That list (WORDS) and the packing are frozen: codes that people have posted must stay readable.
-- What comes in is never trusted: read() makes a new patch out of it, with only modules, sockets, settings and knobs that exist
-- here and every number within its reach. Files are never in a code, only their names (no folders). A table drawn by the user
-- goes along as numbers.
return function(LIB, Gen, TB, clean, ONLY)
local X = { MAX = 60000, OUT = 400000 } -- (longest code, longest patch)
local ABC, VAL = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_", {} for i = 1, 64 do VAL[ABC:byte(i)] = i - 1 end
local WORDS = [==[},{"i":"ads1","k":{"a":,"d":,"r":,"s":,"vel":},"s":{"note":"off"},"t":"adsr","v":2,"x":.out>.env>.in",".gate","},{"i":"all1","k":{"amt":,"mod":,"ms":},"s":{},"t":"allpass","v":2,"x":.out>.in",".mod","},{"i":"aud1","k":{"gain":},"s":{},"t":"audioin","v":2,"x":.out>},{"i":"ble1","k":{"mix":,"mod":},"s":{},"t":"blend","v":1,"x":.out>.dry",".wet",".mod","},{"i":"cha1","k":{"chance":,"pat":},"s":{"loop":"off","loop":"4","loop":"8","loop":"16","loop":"32","fxn":"on"},"t":"chance","v":1,"x":.yes>.no>.gate","},{"i":"cho1","k":{"depth":,"fb":,"mix":,"ms":,"rate":,"width":},"s":{"n":"1","n":"2","n":"3","n":"4"},"t":"chorus","v":1,"x":.out>.in",".mod","},{"i":"com1","k":{"damp":,"fb":,"hz":,"mix":,"mod":},"s":{"sort":"all","sort":"odd","key":"off"},"t":"comb","v":1,"x":.out>.in",".mod","},{"i":"cro1","k":{"amt":},"s":{},"t":"cross","v":1,"x":.out>.in","},{"i":"cru1","k":{"bits":,"mod":,"rate":},"s":{},"t":"crush","v":1,"x":.out>.in",".mod","},{"i":"del1","k":{"fb":,"mod":,"ms":,"spread":},"s":{},"t":"delay","v":3,"x":.out>.in",".mod",".fb","},{"i":"dri1","k":{"db":},"s":{},"t":"drive","v":1,"x":.out>.in","},{"i":"eq1","k":{"f1":,"f2":,"f3":,"f4":,"g1":,"g2":,"g3":,"g4":,"q1":,"q2":,"q3":,"q4":},"s":{},"t":"eq","v":1,"x":.out>.in","},{"i":"euc1","k":{"hits":,"len":,"rate":,"steps":,"turn":},"s":{"clock":"hz","clock":"1/2","clock":"1/4","clock":"1/8","clock":"1/16","clock":"1/32","feel":"straight","feel":"dotted","feel":"triplet","note":"on","fxn":"on"},"t":"euclid","v":1,"x":.out>.rest>.clock",".gate","},{"i":"fil1","k":{"cut":,"drive":,"key":,"mod":,"mod2":,"res":},"s":{"model":"clean","model":"ladder","model":"ms20","mode":"lp","mode":"bp","mode":"hp","slope":"on","fxn":"on"},"t":"filter","v":2,"x":.out>.in",".mod",".mod2","},{"i":"fol1","k":{"bias":,"fold":,"mix":,"mod":},"s":{"shape":"sine","shape":"tri"},"t":"fold","v":1,"x":.out>.in",".mod","},{"i":"fol1","k":{"a":,"gain":,"r":},"s":{},"t":"follow","v":1,"x":.out>.in","},{"i":"for1","k":{"mix":,"mod":,"sharp":,"size":,"vow":},"s":{"voice":"low","voice":"mid","voice":"high"},"t":"formant","v":1,"x":.out>.in",".mod","},{"i":"gli1","k":{"bend":,"time":},"s":{"mode":"poly","mode":"mono","mode":"legato","tied":"on"},"t":"glide","v":1,"x":},{"i":"gra1","k":{"dens":,"pos":,"rnd":,"root":,"size":,"speed":,"spray":,"tune":,"width":},"s":{"shape":"soft","shape":"flat","shape":"pluck","shape":"swell","jump":"off","jump":"oct","jump":"5+8","key":"off","even":"on","rev":"on","stereo":"off","fxn":"on"},"t":"grain","v":1,"x":.out>.pitch",".gate","},{"i":"hol1","k":{"rate":},"s":{"mode":"hold","mode":"track","fxn":"on"},"t":"hold","v":1,"x":.out>.in",".gate","},{"i":"joi1","k":{},"s":{},"t":"join","v":1,"x":.out>.l",".r","},{"i":"lag1","k":{"down":,"up":},"s":{"shape":"curve","shape":"line","link":"on"},"t":"lag","v":1,"x":.out>.in","},{"i":"lfo1","k":{"curve":,"delay":,"fade":,"phase":,"rate":,"stereo":,"swing":,"tilt":},"s":{"wave":"sine","wave":"tri","wave":"saw","wave":"rsaw","wave":"square","wave":"rsquare","wave":"random","clock":"hz","clock":"bar","clock":"1/2","clock":"1/4","clock":"1/8","clock":"1/16","clock":"1/32","feel":"straight","feel":"dotted","feel":"triplet","note":"off","stereo":"on","bi":"off","fxn":"on"},"t":"lfo","v":4,"x":.out>.gate",".rate",".phase","},{"i":"lgr1","k":{"back":,"dens":,"fb":,"frz":,"mix":,"rnd":,"size":,"spray":,"tune":,"width":},"s":{"shape":"soft","shape":"flat","shape":"pluck","shape":"swell","way":"fwd","way":"rev","way":"both","jump":"off","jump":"oct","jump":"5+8","even":"on"},"t":"lgrain","v":1,"x":.out>.in",".pitch",".freeze","},{"i":"log1","k":{"lev":},"s":{"op":"and","op":"or","op":"xor","op":"over","op":"flip"},"t":"logic","v":1,"x":.out>.not>.a",".b","},{"i":"mac1","k":{"m1":,"m2":,"m3":,"m4":},"s":{},"t":"macro","v":1,"x":.m1>.m2>.m3>.m4>},{"i":"mix1","k":{"a":,"b":,"c":,"d":},"s":{},"t":"mix","v":1,"x":.out>.a",".b",".c",".d","},{"i":"mod1","k":{"lag":},"s":{},"t":"modout","v":1,"x":.in","},{"i":"mor1","k":{"x":,"y":},"s":{},"t":"morph","v":1,"x":},{"i":"noi1","k":{"level":},"s":{"stereo":"on"},"t":"noise","v":2,"x":.out>},{"i":"not1","k":{},"s":{},"t":"note","v":2,"x":.pitch>.gate>.vel>.wheel>.touch>},{"i":"osc1","k":{"cents":,"det":,"fm":,"pm":,"pw":,"ratio":,"tune":,"width":},"s":{"wave":"sine","wave":"tri","wave":"saw","wave":"pulse","uni":"1","uni":"3","uni":"5","uni":"7","key":"off","free":"off","stereo":"on","wide":"off"},"t":"osc","v":3,"x":.out>.pitch",".fm",".pm",".pw","},{"i":"out1","k":{"vol":},"s":{},"t":"out","v":3,"x":.in","},{"i":"pan1","k":{"mod":,"pan":},"s":{},"t":"pan","v":1,"x":.out>.in",".mod","},{"i":"pha1","k":{"depth":,"fb":,"hz":,"mix":,"rate":,"width":},"s":{"n":"4","n":"6","n":"8","n":"12"},"t":"phaser","v":1,"x":.out>.in",".mod","},{"i":"plu1","k":{"damp":,"decay":,"hard":,"pos":,"rel":,"stiff":,"tune":,"vel":},"s":{"hit":"pick","hit":"noise","key":"off","ring":"on"},"t":"pluck","v":1,"x":.out>.pitch",".gate",".in","},{"i":"poi1","k":{"c1":,"c2":,"c3":,"c4":,"c5":,"c6":,"c7":,"c8":,"l1":,"l2":,"l3":,"l4":,"l5":,"l6":,"l7":,"l8":,"t1":,"t2":,"t3":,"t4":,"t5":,"t6":,"t7":,"t8":,"time":,"vel":},"s":{"mode":"hold","mode":"loop","mode":"once","n":"2","n":"3","n":"4","n":"5","n":"6","n":"7","n":"8","at":"1","at":"2","at":"3","at":"4","at":"5","at":"6","at":"7","at":"8","note":"off"},"t":"points","v":1,"x":.out>.env>.in",".gate","},{"i":"qua1","k":{"follow":,"mask":,"range":,"root":,"shift":},"s":{"key":"off"},"t":"quant","v":1,"x":.out>.gate>.in","},{"i":"ran1","k":{"glide":,"rate":},"s":{"note":"off","stereo":"on","fxn":"on"},"t":"random","v":2,"x":.out>.rate","},{"i":"rat1","k":{"fade":,"len":,"ms":,"n":},"s":{"clock":"ms","clock":"1/8","clock":"1/16","clock":"1/32","clock":"1/64","open":"on","fxn":"on"},"t":"ratchet","v":1,"x":.gate>.level>.gate","},{"i":"res1","k":{"damp":,"decay":,"follow":,"mask":,"mix":,"pos":,"rel":,"root":,"tone":,"tune":,"warp":,"width":},"s":{"body":"string","body":"tube","body":"wood","body":"glass","body":"bell","body":"drum","tones":"one","tones":"5th","tones":"chord","tones":"scale","key":"off","ring":"on","stereo":"off"},"t":"reson","v":1,"x":.out>.in",".pitch",".gate","},{"i":"rev1","k":{"damp":,"decay":,"lc":,"mix":,"mod":,"pre":,"shim":,"size":,"width":},"s":{},"t":"reverb","v":1,"x":.out>.in","},{"i":"rin1","k":{"hz":,"mix":,"mod":,"ratio":},"s":{"mode":"ring","mode":"am","mode":"up","mode":"down","key":"on"},"t":"ring","v":1,"x":.out>.in",".by",".mod","},{"i":"sam1","k":{"ls":,"root":,"smod":,"start":,"stop":,"tune":,"xf":},"s":{"loop":"off","loop":"on","loop":"ping","key":"off","shot":"on","rev":"on","stereo":"off","fxn":"on"},"t":"sampler","v":1,"x":.out>.pitch",".gate",".start","},{"i":"sca1","k":{"add":,"amt":},"s":{},"t":"scale","v":1,"x":.out>.in","},{"i":"sid1","k":{"a":,"depth":,"gain":,"lev":,"r":},"s":{},"t":"side","v":1,"x":.out>.duck>.env>.gate>},{"i":"ste1","k":{"glide":,"len":,"rate":,"s1":,"s2":,"s3":,"s4":,"s5":,"s6":,"s7":,"s8":,"s9":,"swing":},"s":{"n":"4","n":"8","n":"12","n":"16","clock":"hz","clock":"1/2","clock":"1/4","clock":"1/8","clock":"1/16","clock":"1/32","feel":"straight","feel":"dotted","feel":"triplet","dir":"fwd","dir":"back","dir":"ping","dir":"random","note":"on","bi":"on","semi":"on","once":"on","fxn":"on"},"t":"steps","v":1,"x":.out>.gate>.gate",".rate",".phase","},{"i":"sub1","k":{"level":,"tune":},"s":{"wave":"sine","wave":"tri","wave":"pulse","oct":"0","oct":"-1","oct":"-2","key":"off"},"t":"sub","v":1,"x":.out>.in",".pitch","},{"i":"ton1","k":{"fm":,"hz":},"s":{},"t":"tone","v":1,"x":.out>.fm","},{"i":"vca1","k":{"level":},"s":{},"t":"vca","v":1,"x":.out>.in",".gain","},{"i":"wta1","k":{"amt":,"det":,"fm":,"pm":,"pos":,"tune":,"width":},"s":{"uni":"1","uni":"3","uni":"5","uni":"7","warp":"off","warp":"sync","warp":"bend","warp":"pwm","warp":"mirror","key":"off","free":"off","stereo":"off"},"t":"wtable","v":2,"x":.out>.pitch",".fm",".pm","Basic shapes","Pulse width","Soft to bright","Vowels","Sweep","Organ","Glass","Choir","Comb","Metal","Choir","Strings","Brass","Organ","Glass","Bells","Breath","Metal",""mix":0.25,0.75,0.35,0.15,0.45,0.05,"decay":"cut":1200,"res":0.2,"k_pos","k_cut","filter.out>env.in","env.out>rev.in","osc1.out>","lfo1.out>","adsr1.env>","mix1.a","mix1.b","mix1.c","out1.in"],"m":[{"i":"mix.out>flt.in","flt.out>env.in","env.out>dl.in","dl.out>bl.wet","env.out>bl.dry","bl.out>rv.in","rv.out>outp.in"],"f":1,"m":[{"i":"inp","t":"audioin","v":2,"x":40,"y":60},{"i":"outp","k":{"vol":-6},"t":"out","v":3,"x":,"y":60}],"n":"","p":8}{"c":["]==]
X.WORDS = WORDS

-- packing: a bit 0 and 8 bits: a letter; a bit 1, 14 bits how far back and 6 bits how many (3 .. 66): the same as there
local function pack(s)
  local all, n0 = WORDS .. s, #WORDS local at, out, acc, nb = {}, {}, 0, 0
  local function put(v, n) for i = n - 1, 0, -1 do acc = acc << 1 | (v >> i & 1) nb = nb + 1 if nb == 8 then out[#out + 1] = string.char(acc) acc, nb = 0, 0 end end end
  local function note(i) local k = all:sub(i, i + 2) if #k == 3 then local l = at[k] if not l then l = {} at[k] = l end l[#l + 1] = i end end
  for i = 1, n0 do note(i) end
  local function best(i) local l, bl, bo = at[all:sub(i, i + 2)], 2, 0 if l then for q = #l, math.max(1, #l - 200), -1 do local j = l[q] if i - j > 16383 then break end local n = 3 while n < 66 and i + n <= #all and all:byte(j + n) == all:byte(i + n) do n = n + 1 end if n > bl then bl, bo = n, i - j end end end return bl, bo end
  local i = n0 + 1 while i <= #all do local n, o = best(i) if n >= 3 then put(1, 1) put(o, 14) put(n - 3, 6) else put(0, 1) put(all:byte(i), 8) n = 1 end for k = i, i + n - 1 do note(k) end i = i + n end
  if nb > 0 then put(0, 8 - nb) end return ("<I3"):pack(#s) .. table.concat(out)
end
local function unpack_(s)
  if #s < 4 then error("short") end local len = ("<I3"):unpack(s) if len > X.OUT then error("long") end local p, nb, acc = 4, 0, 0
  local function get(n) local v = 0 for _ = 1, n do if nb == 0 then acc = s:byte(p) if not acc then error("short") end p, nb = p + 1, 8 end nb = nb - 1 v = v << 1 | (acc >> nb & 1) end return v end
  local o = {} for i = 1, #WORDS do o[i] = WORDS:byte(i) end local n0 = #o
  while #o - n0 < len do if get(1) == 0 then o[#o + 1] = get(8) else local d, n = get(14), get(6) + 3 if d < 1 or d > #o then error("far") end for _ = 1, n do o[#o + 1] = o[#o + 1 - d] end end end
  if #o - n0 ~= len then error("length") end
  local t = {} for i = n0 + 1, #o, 4096 do t[#t + 1] = string.char(table.unpack(o, i, math.min(i + 4095, #o))) end return table.concat(t)
end
local function check(s) local a, b = 1, 0 for i = 1, #s do a = (a + s:byte(i)) % 65521 b = (b + a) % 65521 end return (b << 16 | a) & 0xFFFFFF end
local function to64(s) local o = {} for i = 1, #s, 3 do local a, b, c = s:byte(i, i + 2) local v = a << 16 | (b or 0) << 8 | (c or 0) for k = 0, c and 3 or b and 2 or 1 do local q = (v >> (18 - 6 * k) & 63) + 1 o[#o + 1] = ABC:sub(q, q) end end return table.concat(o) end
local function from64(s) local o, v, n = {}, 0, 0 for i = 1, #s do v, n = (v << 6 | VAL[s:byte(i)]) & 0xFFFFFF, n + 6 if n >= 8 then n = n - 8 o[#o + 1] = string.char(v >> n & 255) end end return table.concat(o) end

-- a drawn table: at most 16 waves, per wave its harmonics (a level in steps of 0.3 dB and a phase, a byte each)
local function table_out(waves) local n = math.min(#waves, 16) local H = math.min(255, 2048 // n) local o, top, l = {}, 1e-9, {}
  for i = 1, n do local a, b = TB.apart(waves[n > 1 and math.floor((i - 1) * (#waves - 1) / (n - 1) + .5) + 1 or 1]) l[i] = { a, b } for k = 1, H do top = math.max(top, math.sqrt(a[k] ^ 2 + b[k] ^ 2)) end end
  for i = 1, n do local a, b, t, last = l[i][1], l[i][2], {}, 0 for k = 1, H do local m = math.sqrt(a[k] ^ 2 + b[k] ^ 2) / top local q = m > 1.6e-4 and math.max(1, math.min(255, math.floor(255 + 20 * math.log(m, 10) / .3 + .5))) or 0 if q > 0 then last = k end
      t[k] = string.char(q, q > 0 and math.floor(math.atan(b[k], a[k]) / (2 * math.pi) * 256 + .5) % 256 or 0) end o[i] = string.char(last) .. table.concat(t, "", 1, last) end
  return to64(table.concat(o)), n end
local function table_in(s, n) if type(s) ~= "string" or #s > 9000 or s:find("[^%w_-]") then return end n = tonumber(n) if not n or n < 1 or n > 16 or n % 1 ~= 0 then return end s = from64(s) local p, l = 1, {}
  for i = 1, n do local h = s:byte(p) if not h or p + h * 2 > #s then return end local a, b = {}, {} for k = 1, 512 do a[k], b[k] = 0, 0 end for k = 1, h do local q, f = s:byte(p + k * 2 - 1, p + k * 2) if q > 0 then local m, x = 10 ^ ((q - 255) * .3 / 20), f / 128 * math.pi a[k], b[k] = m * math.cos(x), m * math.sin(x) end end
    p = p + 1 + h * 2 l[i] = TB.together(a, b) end return l end

local function base(f) return (f:match("[^/\\]+$") or f) end
local function short(v) return tonumber(("%.6g"):format(v)) end
local function yes(l, x) for _, v in ipairs(l) do if v == x then return true end end end

-- p: a Grid with its knobs in m.k (OWN.now). Gives the code, and what is not in it
function X.write(p)
  local q, miss, tabs = { n = p.name, f = p.fx and 1 or nil, p = p.poly, o = p.os ~= 1 and p.os or nil, t = p.thru and 1 or nil, m = {}, c = p.cables }, {}, nil
  for i, m in ipairs(p.mods) do local d = Gen.mdef(m) local e = { i = m.id, t = m.type, v = m.type == "out" and m.v == 4 and 3 or m.v, x = math.floor(m.x or 0), y = math.floor(m.y or 0), o = m.off and 1 or nil } q.m[i] = e
    for _, k in ipairs(Gen.knobs(p, m)) do local v = m.k and m.k[k[1]] if v and not k.out and math.abs(v - k[3]) > 1e-7 * (k[5] - k[4]) then e.k = e.k or {} e.k[k[1]] = short(v) end end
    for k, v in pairs(m.c or {}) do e.c = e.c or {} e.c[k] = type(v) == "number" and short(v) or (tostring(v):gsub("%S+", function(x) return ("%.6g"):format(tonumber(x) or 0) end)) end
    for k, v in pairs(m.set or {}) do if v ~= (d.set or {})[k] then e.s = e.s or {}
      if k == d.table then local n = base(v):gsub("%.[^.]+$", "") if Gen.TABLES[v] then e.s[k] = v else e.s[k] = "?" .. n
          local mine = v:gsub("\\", "/"):lower():find(TB.mine:lower(), 1, true) == 1 local w = mine and TB.waves(v, 64)
          if w then tabs = tabs or {} if not tabs[n] then local s, c = table_out(w) tabs[n] = { c, s } end else miss[#miss + 1] = "the wavetable " .. n end end
      elseif k == "size" and d.table then elseif k == "file" then if v ~= "" then e.s[k] = "?" .. base(v) miss[#miss + 1] = "the sample " .. base(v) end else e.s[k] = v end end end end
  -- (modules of your own: an older TK Grid does not look at these two and shows the modules loose)
  local nr = {} for i, b in ipairs(p.boxes or {}) do nr[b.id] = i q.b = q.b or {} q.b[i] = { n = b.name, k = b.knobs, i = b.ins, o = b.outs } end for i, m in ipairs(p.mods) do q.m[i].b = nr[m.box] end
  q.w = tabs local s = Gen.encode(q) s = pack(s) return "TKG1:" .. to64(("<I3"):pack(check(s)) .. s) .. "=", miss
end

-- a code -> a patch, and notes for the user; or nil and why not
local BAD = "This code is damaged. Copy the whole line again, from TKG1: up to and including the = at the end."
function X.read(text)
  if type(text) ~= "string" then text = "" end local a = text:find("TKG%d+:") if not a then return nil, "There is no Grid code on the clipboard. Copy one first: it starts with TKG1: and ends with =." end
  if text:sub(a, a + 4) ~= "TKG1:" then return nil, "This code was made with a newer TK Grid. Update TK Theme Bit to read it." end
  local e = text:find("=", a, true) if not e then return nil, "The end of this code is missing. Copy the whole line, up to and including the =." end if e - a > X.MAX then return nil, BAD end
  local s = text:sub(a + 5, e - 1):gsub("%s+", "") if s:find("[^%w_-]") then return nil, BAD end s = from64(s) if #s < 8 or ("<I3"):unpack(s) ~= check(s:sub(4)) then return nil, BAD end
  local ok, q = pcall(function() return Gen.decode(unpack_(s:sub(4))) end) if not ok or type(q) ~= "table" or type(q.m) ~= "table" or type(q.c) ~= "table" then return nil, BAD end
  local ok2, p, notes = pcall(X.build, q) if not ok2 then return nil, "This Grid does not work here." end if not p then return nil, notes end return p, notes
end
-- a new patch out of what was sent, with only what is known here
function X.build(q)
  local NEW = "This Grid uses something your TK Grid does not have yet. Update TK Theme Bit to load it."
  local function num(v, a, b, d) v = tonumber(v) if not v or v ~= v then return d end return math.max(a, math.min(b, v)) end
  local p, by, notes = { fmt = 1, engine = 1, name = clean((tostring(q.n or ""):gsub("[%c\127]", " "):sub(1, 60))), mods = {}, cables = {} }, {}, {} if p.name == "" then p.name = "Shared Grid" end if not utf8.len(p.name) then p.name = p.name:gsub("[\128-\255]", "") end
  if q.f == 1 then p.fx = 1 end if q.t == 1 then p.thru = true end if math.type(q.p) == "integer" and q.p >= 1 and q.p <= 16 then p.poly = q.p end if q.o == 2 then p.os = 2 end
  if #q.m < 1 or #q.m > 150 or #q.c > 1000 then return nil, BAD end local morph
  for i, e in ipairs(q.m) do if type(e) ~= "table" then return nil, BAD end local id, t = e.i, e.t
    if type(id) ~= "string" or #id > 24 or not id:find("^%a%w*$") or by[id:lower()] then return nil, BAD end
    local d = type(t) == "string" and type(LIB[t]) == "table" and math.type(e.v) == "integer" and LIB[t][e.v] if not d or type(d) ~= "table" or not d.knobs or not d.outs then return nil, NEW end
    if ONLY[t] and ONLY[t] ~= (p.fx and "fx" or "poly") or t == "morph" and morph then return nil, BAD end morph = morph or t == "morph"
    local m = { id = id, type = t, v = e.v, x = math.floor(num(e.x, -20000, 20000, 0)), y = math.floor(num(e.y, -20000, 20000, 0)) } if e.o == 1 and Gen.canoff(m) then m.off = true end p.mods[i] = m by[id:lower()] = m by[id] = m m.e = e
    for k, v in pairs(type(e.s) == "table" and e.s or {}) do local def = (d.set or {})[k] local good for _, o in ipairs(d.togs or {}) do if o[1] == k and def == nil then def = "off" end end
      if type(v) == "string" and (def ~= nil or k == "fxn") then
        for _, o in ipairs(d.opts or {}) do if o[1] == k then good = yes(o[2], v) and v end end for _, o in ipairs(d.togs or {}) do if o[1] == k then good = (v == "on" or v == "off") and v end end
        if good == nil then
          if k == d.table then local n = v:match("^%?(.+)$") if Gen.TABLES[v] then good = v elseif n then m.want = n:gsub("[%c/\\]", " "):sub(1, 80) else return nil, NEW end
          elseif k == "size" and d.table then
          elseif k == "file" then local n = v:match("^%?(.+)$") if n then notes[#notes + 1] = "Not in the code: the sample " .. n:gsub("[%c/\\]", " "):sub(1, 80) .. ". Drop it on the module." end
          elseif k == "sound" then good = yes(Gen.SOUNDS, v) and v if not good then return nil, NEW end
          else good = #v <= 12 and v:find("^%a%w*$") and v or false end end end
      if good == false then return nil, NEW end if good then m.set = m.set or {} m.set[k] = good end end end
  for i, c in ipairs(q.c) do local a, ao, b, bi = tostring(c):match("^(%w+)%.(%w+)>(%w+)%.([%w_]+)$") local f, g = by[a], by[b] if not f or not g or f.id ~= a or g.id ~= b then return nil, BAD end
    if not yes(Gen.mdef(f).outs, ao) or not (yes(Gen.mdef(g).ins, bi) or Gen.knobof(g, bi)) then return nil, NEW end p.cables[i] = c end
  for _, m in ipairs(p.mods) do local e = m.e m.e = nil m.k = {}
    for _, k in ipairs(Gen.knobs(p, m)) do local v = type(e.k) == "table" and num(e.k[k[1]], k[4], k[5]) if v and not k.out then m.k[k[1]] = v end
      local c = type(e.c) == "table" and e.c[k[1]] if c and not k.link then if type(c) == "number" then m.c = m.c or {} m.c[k[1]] = num(c, k[4], k[5]) elseif type(c) == "string" then local l = {} for x in c:sub(1, 200):gmatch("%S+") do l[#l + 1] = ("%.6g"):format(num(x, k[4], k[5], k[3])) end if #l == 5 then m.c = m.c or {} m.c[k[1]] = table.concat(l, " ") end end end end end
  if type(q.b) == "table" and #q.b > 0 and #q.b <= 75 then p.boxes = {}
    for i, b in ipairs(q.b) do if type(b) ~= "table" then return nil, BAD end local n = clean((tostring(b.n or ""):gsub("[%c\127]", " "):sub(1, 60))) if n == "" or not utf8.len(n) then n = "Module " .. i end local o = { id = "box" .. i, name = n } p.boxes[i] = o
      for a, l in pairs { knobs = b.k, ins = b.i, outs = b.o } do o[a] = {} for _, x in ipairs(type(l) == "table" and l or {}) do if type(x) == "string" and #x < 60 and x:find("^%w+%.[%w_]+$") and #o[a] < (a == "knobs" and 12 or 60) then table.insert(o[a], x) end end end end
    for i, e in ipairs(q.m) do if math.type(e.b) == "integer" and p.boxes[e.b] then p.mods[i].box = "box" .. e.b end end end
  -- tables: sent along, or one of that name on this computer
  p.tabs = nil local tabs = {} for _, m in ipairs(p.mods) do if m.want then local w = type(q.w) == "table" and q.w[m.want] local l = type(w) == "table" and table_in(w[2], w[1])
    if l then tabs[#tabs + 1] = { m = m, name = m.want, waves = l } else notes[#notes + 1] = "Not in the code: the wavetable " .. m.want .. ". Basic shapes is in its place." end m.want = nil end end
  Gen.build(Gen.decode(Gen.encode(p))) -- (an error here: not a working Grid)
  return p, { list = notes, tabs = tabs }
end
-- the drawn tables become files, when the Grid is really loaded
function X.settle(p, notes) for _, t in ipairs(notes.tabs) do local f, size = TB.keep(t.waves, clean(t.name)) if not f then return nil, size end t.m.set = t.m.set or {} t.m.set.table, t.m.set.size = f, tostring(size) end return p end
return X
end
