-- A sample dragged here from TK Workbench or TK Media Browser: they tell about
-- it in an ExtState that they refresh every frame.
RIG_W,RIG_H=1280,900 ENGINE=arg[2] or "tracks"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local Kit=require("ui.machine.kit") local r=reaper
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function file(p) return tostring(Kit.open(app).pads[p].path):match("[^/]*$") end
local JS=function() return RIG.down[0] and 1 or 0 end
local function say(path) r.SetExtState("TK_DRAG","path",path,false) r.SetExtState("TK_DRAG","heartbeat",tostring(r.time_precise()),false) end
-- `late`: how many frames the sender goes on after the button is up
local function drag(path,target,late)
  L.at(2,2) RIG.down[0]=true local claim
  for i=1,6 do say(path) if i==3 then if type(target)=="string" then L.over(target) else L.at(target[1],target[2]) end end L.go(1) claim=r.GetExtState("TK_DRAG","claim")~="" end
  if target=="##lane_7" and arg[3] then RIG.save(arg[3].."held.jsonl") end
  RIG.down[0]=false for _=1,late do say(path) L.go(1) end
  for _,k in ipairs{"path","heartbeat","claim"} do r.DeleteExtState("TK_DRAG",k,false) end L.go(6) return claim end
for _,js in ipairs{true,false} do r.JS_Mouse_GetState=js and JS or nil local w=js and "js " or "no js "
  for k,view in ipairs{"machine","browser"} do app.set_view(view) L.go(8) local a,b=L.file("Crash",k),L.file("Tom",k+2)
    ok(w..view.." claimed",drag(a,"##pad_5",js and 2 or 0)) ok(w..view.." first",a:find(file(5),1,true)~=nil,file(5))
    ok(w..view.." nothing kept",app.browser.drag_sample_path==nil)
    drag(b,"##pad_6",js and 2 or 0) ok(w..view.." second",b:find(file(6),1,true)~=nil,file(6)) end
  app.set_view("machine") L.go(8) local c=L.file("Perc",js and 1 or 2) drag(c,"##lane_7",1) ok(w.."on a lane",c:find(file(7),1,true)~=nil,file(7))
  local was=file(5) drag(L.file("Kick",2),{700,700},1) ok(w.."beside the pads",file(5)==was) L.press("##pad_5") L.go(4) ok(w.."a click later puts nothing",file(5)==was,file(5))
  drag("C:/Samples/song.mid","##pad_5",1) ok(w.."not audio",file(5)==was,file(5)) end
print("dragged in "..ENGINE..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
