-- opens the real main window on the rig, with a kit and a folder of samples
KIT=arg[1]
local RIG=dofile((arg[0]:match("^(.*)[/\\]") or ".").."/rig.lua")
-- the samples are made up, but they are not missing
-- and nothing can be rendered here
require("core.resample").render=function() return nil,"not in a test" end
do local R=require("core.relink") R.file_exists=function(p) return p~=nil and p~="" and not (MISSING and p:find(MISSING)) end end
local json=require("core.json")
local L={}
local names={"Kick","Snare","Clap","Closed Hat","Open Hat","Tom","Crash","Ride","Rim","Perc","Shaker","Cowbell"}
local brand={"808 Long","Dusty","909 Crack","Room","Tight","Vinyl","Deep","Boxy"}
for _,n in ipairs(names) do for i,b in ipairs(brand) do RIG.add_file(string.format("C:/Samples/Dusty Basement/%s/%s %s %02d.wav",n,n,b,i)) end end
for i=1,30 do RIG.add_file(string.format("C:/Samples/Loops/Drum Loop %02d.wav",i)) end
local D="C:/Samples/Dusty Basement/"
local function f(n,i) return D..n.."/"..n.." "..brand[i]..string.format(" %02d.wav",i) end
L.file=f
local kit={f("Kick",1),f("Kick",2),f("Snare",3),f("Clap",4),f("Rim",5),f("Closed Hat",1),f("Open Hat",2),f("Closed Hat",6),f("Tom",1),f("Tom",2),f("Tom",3),f("Crash",4),f("Ride",5),f("Shaker",2),f("Cowbell",1)}
-- TK_ENGINE=tracks or TK_ENGINE=one: the same kit on the drum engine
L.engine=ENGINE or os.getenv("TK_ENGINE") if L.engine=="" then L.engine=nil end
RIG.old_add=reaper.TrackFX_AddByName
loadfile((arg[0]:match("^(.*)[/\\]") or ".").."/engine.lua")(RIG,reaper)
if L.engine and not NOKIT then
  L.root=RIG.add_engine_kit("Dusty Basement",kit,L.engine=="one") L.kit2=RIG.add_engine_kit("Second Kit",{f("Kick",5),f("Snare",1)},L.engine~="one") reaper.SetOnlyTrackSelected(L.root)
elseif not NOKIT then
  L.root=RIG.add_kit("Dusty Basement",kit) L.kit2=RIG.add_kit("Second Kit",{f("Kick",5),f("Snare",1)}) reaper.SetOnlyTrackSelected(L.root) end
RIG.ext["TK_Kit_Maker/browser_state"]=json.encode({collections={{id="a",name="Dusty Basement",path="C:/Samples/Dusty Basement"},{id="b",name="Loops",path="C:/Samples/Loops"}},view=VIEW,seq_mode=MODE,ui_scale=RIG.scale})
if THEME then RIG.ext["TK_Kit_Maker/look"]="2" RIG.ext["TK_Kit_Maker/theme"]=THEME end
local M=require("ui.main_window")
local app={ctx=RIG.ctx,script_name="TK Kit Maker",script_path=KIT.."/"}
M.init(app)
L.app=app L.RIG=RIG
function L.go(n)
  local e
  for _=1,n or 1 do
    if RIG.dead then return false end
    RIG.engines()
    e=RIG.step(function()
      if app.sequencer.playing then RIG.gm[16]=RIG.frame local t=RIG.gm[4] or 16 t=t>0 and t or 16
        if RIG.gm[6]~=L.epoch then L.epoch=RIG.gm[6] L.t0=RIG.now end
        local pos=(RIG.now-(L.t0 or RIG.now))/(60/92/4) local s=math.floor(pos)%t+1 RIG.gm[24]=pos RIG.gm[17]=s RIG.gm[25]=RIG.gm[20] or 0
        for l=0,15 do RIG.gm[32+l]=s end else RIG.gm[17]=0 end
      return M.frame(app) end) end
  return e end
function L.at(x,y) RIG.mx,RIG.my=RIG.to(x),RIG.to(y) L.go() end
function L.rect(id) local q=RIG.rects[id] if not q or q.frame~=RIG.frame then RIG.err("no item "..id) end return q end
function L.over(id,fx,fy) local q=L.rect(id) if q then L.at(q.x+q.w*(fx or .5),q.y+q.h*(fy or .5)) end end
function L.press(id,fx,fy,b) L.over(id,fx,fy) RIG.down[b or 0]=true L.go() RIG.down[b or 0]=false L.go(2) end
function L.drag(x1,y1,x2,y2,n) L.at(x1,y1) RIG.down[0]=true L.go() for i=1,n or 8 do L.at(x1+(x2-x1)*i/(n or 8),y1+(y2-y1)*i/(n or 8)) end RIG.down[0]=false L.go(2) end
function L.cell(lane,step) local q=L.rect("##steps") return q.x+(step-.5)*q.w/16,q.y+(lane-.5)*q.h/16 end
function L.step(lane,step) local x,y=L.cell(lane,step) L.at(x,y) RIG.down[0]=true L.go() RIG.down[0]=false L.go() end
function L.away() L.at(5,5) end
function L.key(k) RIG.keys[RIG.const("Key_"..k)]=true L.go(2) end
local PAT={[1]="9.....7...9.....",[3]="....9.......9..3",[4]="....6...........",[6]="9.6.9.6.9.6.9.6.",[7]="......7.......8.",[14]="3534353435343534",[15]="...5..5....5...."}
function L.beat()
  for lane=1,15 do local pat=PAT[lane] if pat then for i=1,16 do if pat:sub(i,i)~="." then L.step(lane,i) end end end end
  local D=require("core.seq.deck").open(app.sequencer,L.root)
  for lane,pat in pairs(PAT) do for i=1,16 do local v=tonumber(pat:sub(i,i)) if v then D.seq.lane_settings[lane].step_velocity[i]=math.floor(v*14) end end end
  require("core.seq.deck").save(D) end
return L
