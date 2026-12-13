-- The envelope over the sample of a pad: its points, what they set, undo.
-- kit, engine (tracks, one, rs5k), width, height, start of the picture names
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "tracks" local RS=ENGINE=="rs5k" if RS then ENGINE="" end
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local Drum,Kit,RS5K,Params=require("core.drum"),require("ui.machine.kit"),require("core.rs5k"),require("core.seq.rs5k_params")
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function row() return Kit.open(app).pads[3].row end
local KIND={Attack="attack",Release="release"}
local function get(k) local q=row()
  if not RS then return Drum.get(q.track,q.fx,k) end
  if KIND[k] then return Params.pad_value(q.track,q.fx,KIND[k],false) end
  local v=reaper.TrackFX_GetParamNormalized(q.track,q.fx,RS5K.param_index(q.track,q.fx,k:lower(),k:lower()))
  return k=="Decay" and 10+v*14990 or (v<=.001 and -60 or 20*math.log(v*2,10)) end
local function has(id) local q=RIG.rects[id] return q and q.frame==RIG.frame end
local function snap(s) if arg[5] then L.away() L.go(2) RIG.save(arg[5]..s..".jsonl") end end
local function drag(id,dx,dy) L.go(30) local u=#RIG.undo local q=L.rect("##env_"..id) if not q then return end local x,y=q.x+q.w/2,q.y+q.h/2 L.drag(x,y,x+dx,y+dy,10) L.go(30) ok("one point for "..id,#RIG.undo==u+1,#RIG.undo-u) end
local function centre(id) local q=L.rect("##env_"..id) return q.x+q.w/2,q.y+q.h/2 end
L.go(30) L.press("##pad_3") L.go(30)
if RS then local q=row() RS5K.set_obey_note_off(q.track,q.fx,false) reaper.TrackFX_SetParamNormalized(q.track,q.fx,RS5K.param_index(q.track,q.fx,"decay","decay"),1) reaper.TrackFX_SetParamNormalized(q.track,q.fx,RS5K.param_index(q.track,q.fx,"sustain","sustain"),.5) L.go(3) end
if RS then local q=row() local pan=function() return Params.pad_value(q.track,q.fx,"pan",false) end ok("an untouched pan is in the middle",pan()==0,pan()) reaper.TrackFX_SetParamNormalized(q.track,q.fx,1,.25) ok("and one to the left is there",pan()==-50,pan()) reaper.TrackFX_SetParamNormalized(q.track,q.fx,1,.5) end
ok("attack and body",has("##env_attack") and has("##env_body")) ok("no release for a one-shot",not has("##env_release")) snap("flat")
-- a press alone sets nothing
local u=#RIG.undo L.press("##env_body") L.press("##env_attack") L.go(30) ok("a press sets nothing",get("Attack")==0 and get("Decay")>14999 and math.abs(get("Sustain"))<.01 and #RIG.undo==u)
local ax=centre("attack") drag("attack",60,30) local a=get("Attack") ok("attack up",a>0,a) ok("the point is under the mouse",math.abs(centre("attack")-ax-60)<6,centre("attack")-ax)
local bx,by=centre("body") drag("body",-150,30) ok("decay down",get("Decay")<15000,get("Decay")) ok("sustain down",get("Sustain")<-1,get("Sustain"))
do local x,y=centre("body") ok("the corner is under the mouse",math.abs(x-bx+150)<7 and math.abs(y-by-30)<3,(x-bx).." "..(y-by)) end
ok("attack left alone",get("Attack")==a)
do local d,s=get("Decay"),get("Sustain") drag("body",0,-12) ok("straight up: only the sustain",get("Decay")==d and get("Sustain")>s,get("Decay").." "..get("Sustain")) s=get("Sustain") drag("body",20,0) ok("sideways: only the decay",get("Decay")>d and get("Sustain")==s,get("Decay").." "..get("Sustain")) end snap("shaped")
do local q=row() RS5K.set_obey_note_off(q.track,q.fx,true) end L.go(5) ok("a release for a gate",has("##env_release"))
local rx=centre("release") drag("release",-80,0) ok("release up",get("Release")>0,get("Release")) ok("its point is under the mouse",math.abs(centre("release")-rx+80)<7,centre("release")-rx) snap("gate")
-- the edges can still be had, and the points follow
local q=L.rect("##edge_start") local ox=centre("attack") L.drag(q.x+5,q.y+40,q.x+65,q.y+40,10) local st=RS5K.get_range(row().track,row().fx) ok("start moved",st>.02,st) ok("the line goes along",centre("attack")>ox+40,centre("attack")-ox) ok("and only that",get("Attack")==a) snap("start")
if not RS then Drum.set_play(row().track,row().fx,true,true) L.go(5) ok("a reversed pad starts at the right",centre("attack")>centre("release")) snap("back")
  local d=get("Attack") drag("attack",-40,0) ok("and goes to the left",get("Attack")>d,get("Attack")) Drum.set_play(row().track,row().fx,true,false) L.go(5) end
-- all the way, and past it
drag("body",-3000,900) ok("shortest",get("Decay")<=10.001,get("Decay")) ok("silent",get("Sustain")<=-59.9,get("Sustain")) ok("still there",has("##env_body"))
drag("attack",3000,0) ok("no longer than the sample",get("Attack")<=2000) L.go(3) drag("attack",-3000,0) ok("and back to none",get("Attack")==0,get("Attack"))
drag("release",-3000,0) ok("release of the whole sample",get("Release")<=2000 and get("Release")>0) snap("long")
for _,id in ipairs{"attack","body","release"} do L.go(30) L.over("##env_"..id) RIG.dbl=true RIG.down[0]=true L.go() RIG.down[0]=false RIG.dbl=false L.go(3) end
ok("double click: all off",get("Attack")==0 and get("Decay")>14999 and math.abs(get("Sustain"))<.01 and get("Release")==0,get("Attack").." "..get("Decay").." "..get("Sustain").." "..get("Release"))
-- next to nothing left of the sample: no points, no errors
RS5K.set_range(row().track,row().fx,.5,.51) L.go(5) ok("no points on a sliver",not has("##env_attack"))
print("envelope "..(RS and "rs5k" or ENGINE).." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
