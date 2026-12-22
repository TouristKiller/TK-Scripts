-- Every list stays inside the window, wherever its button is.
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "one" if ENGINE=="rs5k" then ENGINE=nil end
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function seen(id) local q=RIG.rects[id] return q~=nil and q.frame==RIG.frame end
L.go(30) L.beat() if seen("##pad_3") then L.press("##pad_3") end L.go(3)
local top,bottom=20,20+RIG_H
for _,id in ipairs{"##kit","##deck_preset","##deck_length","##step_param","##pad_choke","##pad_output","##foot_swing"} do
  for round=1,2 do L.go(2) if seen(id) then
    L.press(id) L.go(3) local first=RIG.placed[id.."_list"] and RIG.placed[id.."_list"].y L.go(6)
    if arg[5] and round==1 then RIG.save(arg[5]..id:gsub("#","")..".jsonl") end
    local p=RIG.placed[id.."_list"] local b=RIG.rects[id]
    ok(id.." opens",p and p.frame==RIG.frame)
    if p then ok(id.." in the window",p.y>=top and p.y+p.h<=bottom,math.floor(p.y).."-"..math.floor(p.y+p.h).." of "..top.."-"..bottom)
      ok(id.." beside its button",p.y>=b.y+b.h or p.y+p.h<=b.y,p.y) ok(id.." stays put",math.abs(p.y-first)<=1 or p.y+p.h<=b.y,p.y-first) end
    L.at(420,26) RIG.down[0]=true L.go() RIG.down[0]=false L.go(2) end end end
print("lists "..(ENGINE or "rs5k").." "..RIG_W.."x"..RIG_H..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
