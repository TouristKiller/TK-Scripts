-- a drunk hand on the mouse: random clicks, drags, keys and wheel, everywhere
RIG_W,RIG_H=tonumber(arg[3]),tonumber(arg[4]) math.randomseed(tonumber(arg[2]))
VIEW=arg[6]
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
L.go(10) app.browser.try_on_pad=os.getenv("TRY")~=nil if os.getenv("SLICE") then app.set_view("browser") app.browser.slicing=true app.browser.selected_file="C:/Samples/Loops/Drum Loop 01.wav" L.go(5) end if VIEW then dofile("./make_fill.lua")(L,VIEW) L.go(5) end
-- BIG=1: in a folder that takes a while, so that it is still being read, sorted or counted
if os.getenv("BIG") then local t=0 reaper.time_precise=function() t=t+0.002 return t end
  for f=1,80 do for i=1,40 do local d="D:/Big/Pack "..f local p=string.format("%s/%s %d.wav",d,({"Kick","Snare","Hat","Loop"})[i%4+1],i) if RIG.files[d] then table.insert(RIG.files[d],p:match("[^/]+$")) else RIG.add_file(p) end end end
  local B=app.browser B.collections[#B.collections+1]={id="big",name="Big",path="D:/Big",recursive=true} B.selected_id="big" B.sample_selected_id="big" require("ui.browser_view").model.refresh_collection(app,true) end
local keys={"Space","Escape","Z","Y","UpArrow","DownArrow","Enter","Delete","A","Q","1","V"}
local rnd=math.random
local function target()
  local t={} for k,q in pairs(RIG.rects) do if q.frame==RIG.frame and k~="##close" then t[#t+1]=k end end
  table.sort(t) local q=RIG.rects[t[rnd(#t)]]
  local c=q.clip return math.max(c[1],math.min(c[3]-1,q.x+q.w*rnd())),math.max(c[2],math.min(c[4]-1,q.y+q.h*rnd())) end
for n=1,tonumber(arg[5]) do
  if RIG.dead then print("dead at "..n) break end
  local k=rnd(20) local x,y=target()
  if k<=9 then L.at(x,y) RIG.down[0]=true L.go() RIG.down[0]=false L.go()
  elseif k<=12 then L.at(x,y) RIG.down[1]=true L.go() RIG.down[1]=false L.go()
  elseif k<=15 then local a,b=target() L.drag(x,y,a,b,rnd(6))
  elseif k==16 then RIG.keys[RIG.const("Key_"..keys[rnd(#keys)])]=true RIG.mods=rnd(3)==1 and RIG.const("Mod_Ctrl") or 0 L.go() RIG.mods=0
  elseif k==17 then L.at(x,y) RIG.wheel=rnd(2)*2-3 L.go()
  elseif k==18 then L.at(x,y) RIG.dbl=true RIG.down[0]=true L.go() RIG.down[0]=false L.go()
  elseif k==19 then RIG.typed=("a b-%s"):sub(rnd(5)) L.go()
  else L.go(rnd(20)) end
  if n%400==0 and rnd(3)==1 and #RIG.tracks>0 then -- someone removes a track behind our back
    table.remove(RIG.tracks,rnd(#RIG.tracks)) L.go(3) end
  if n%150==0 then RIG.keys[RIG.const("Key_Escape")]=true L.go(2) end
end
for i,w in ipairs(RIG.writes) do if i<6 then print("  disk: "..w) end end print(arg[2].." "..RIG_W.."x"..RIG_H..": tracks "..#RIG.tracks.." undo "..#RIG.undo.." previews "..(RIG.previews or 0).." items "..(RIG.items or 0).." errors "..(RIG.nerr or 0))
