-- Teaches the rig the drum engine: its parameters, and the shared memory through
-- which it takes files and hits. Also what REAPER does when a kit is made.
local RIG,R=...
local Drum,SeqBus,Rack=require("core.drum"),require("core.seq_bus"),require("core.rack")
local E=Drum.E
local N="JS: "..E.NAME
Drum.install=function() return true end
SeqBus.ensure_installed=function() return true end
local DEF={} for pad=1,16 do for _,p in ipairs(E.PAD) do DEF[E.param(pad,p[1])]=tonumber(p[2]:match("^[%-%d.]+")) end end
local LIM={} for pad=1,16 do for _,p in ipairs(E.PAD) do local a,b=p[2]:match("<([%-%d.]+),([%-%d.]+)") LIM[E.param(pad,p[1])]={tonumber(a),tonumber(b)} end end
local n=0
local function fresh(name) n=n+1
  local f={name=name,guid="{D"..n.."}",p={}}
  if name==N then f.pads={} f.inst=n for k,v in pairs(DEF) do f.p[k]=v end end return f end
function R.GetAppVersion() return "7.50/x64" end
function R.TrackFX_AddByName(t,name,_,inst)
  if name:lower():find("samplomatic") then return RIG.old_add(t,name,_,inst) end
  local f=fresh(name:find("Drum_Engine") and N or name:find("equencer") and "JS: TK Kit Maker Sequencer" or name)
  local at=inst<=-1000 and -1000-inst or #t.fx
  table.insert(t.fx,math.min(at,#t.fx)+1,f) return math.min(at,#t.fx-1) end
local function get(t,i) return t.fx[i+1] end
function R.TrackFX_GetParam(t,i,p) local f=get(t,i) if not f then return 0,0,1 end return f.p[p] or 0,0,1 end
function R.TrackFX_SetParam(t,i,p,v) local f=get(t,i) if type(v)~="number" or v~=v then RIG.err("SetParam "..p.." = "..tostring(v)) end
  local l=f.pads and LIM[p] if l and (v<l[1]-1e-9 or v>l[2]+1e-9) then RIG.err("engine param "..p.." = "..v) end f.p[p]=v return true end
function R.TrackFX_SetOffline() end
function R.DeleteTrack(t) for i,x in ipairs(RIG.tracks) do if x==t then table.remove(RIG.tracks,i) end end end
function R.GetTrackStateChunk(t) RIG.chunk=t return true,"<TRACK\n<JS "..E.FILE.." \"\"\n>\nWAK 0 0\n>" end
function R.SetTrackStateChunk(t,c)
  for _,f in ipairs(t.fx) do if f.pads then f.pads={}
    local raw=c:match("<JS_SER\n(.-)\n>"):gsub("%s","") local b={} local A="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for q in raw:gmatch("....") do local v=0 for k=1,4 do local at=A:find(q:sub(k,k),1,true) v=v*64+(at and at-1 or 0) end
      b[#b+1]=string.char(v>>16,(v>>8)&255,v&255):sub(1,3-select(2,q:gsub("=",""))) end
    b=table.concat(b) local at=5 for pad=1,16 do local len=string.unpack("<I4",b,at) f.pads[pad]=b:sub(at+4,at+3+len) at=at+4+len+(-len%4) end end end
  return true end
-- what the plug-in itself does, once a frame
local g=RIG.gm
local slots,told={}, {}
function RIG.engines()
  for _,t in ipairs(RIG.tracks) do for i,f in ipairs(t.fx) do if f.pads then
    f.slot=slots[f.guid] if not f.slot then local k=0 for _ in pairs(slots) do k=k+1 end f.slot=k+1 slots[f.guid]=f.slot end
    f.p[E.param(0,"-Id")]=f.slot
    local b=10000+f.slot*20000 g[b+1]=f.inst g[b+2]=E.VERSION
    for pad=1,16 do local a=b+100+(pad-1)*1100
      if (g[a] or 0)~=(g[a+2] or 0) then local s={} for k=1,g[a+1] do s[k]=string.char(g[a+19+k]) end f.pads[pad]=table.concat(s) local v=g[a+1050] or 0 g[a+1050]=0 for _,q in ipairs{{1,"Volume"},{2,"Start"},{4,"End"}} do if v&q[1]~=0 then f.p[E.param(pad,q[2])]=g[a+1050+(q[1]==4 and 3 or q[1])] end end g[a+2]=g[a] g[a+9]=(g[a+9] or 0)+1 end
      local have=f.pads[pad] or ""
      local tk=f.guid..pad if told[tk]~=have then told[tk]=have g[a+9]=(g[a+9] or 0)+1 g[a+1]=#have for k=1,#have do g[a+19+k]=have:byte(k) end end
      g[a+3]=have=="" and 0 or 2
      if g[a+10]~=nil and g[a+10]~=told["h"..tk] then told["h"..tk]=g[a+10] if g[a+11]>0 then g[a+7]=(g[a+7] or 0)+1 RIG.struck=pad RIG.strikes=(RIG.strikes or 0)+1 g[a+8]=.3 else g[a+8]=-1 end end
      g[a+8]=g[a+8] or -1 end
  end end end end
local function pads(files) local o={} for i,p in pairs(files) do o[i]={sample_path=p,sample_name=p:match("([^/]+)%.%w+$")} end return o end
function RIG.add_engine_kit(name,files,one)
  local t,why=Rack.build_engine{name=name,tracks=not one,pads=pads(files)} if not t then RIG.err("no kit: "..tostring(why)) end return t end
