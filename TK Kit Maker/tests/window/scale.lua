-- Everything bigger or smaller: the window at a size has to be the window at
-- 100%, multiplied. Prints where every item is, for tests/window/scale.py.
--   arg: kind, scale, width and height at 100%, picture to save, view, mode
local z=(tonumber(arg[3]) or 100)/100
RIG_W,RIG_H=math.floor((tonumber(arg[4]) or 1280)*z+.5),math.floor((tonumber(arg[5]) or 900)*z+.5)
ENGINE=arg[2] or "one" if ENGINE=="rs5k" then ENGINE=nil end
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
L.go(20) app.ui_scale=math.floor(z*100+.5) L.go(10) L.beat()
if arg[7] and arg[7]~="machine" then app.set_view(arg[7]) end if arg[8] then app.set_mode(arg[8]) end L.at(2,2) L.go(120)
if arg[6] and arg[6]~="-" then RIG.save(arg[6]) end
for k,q in pairs(RIG.rects) do if q.frame==RIG.frame then print(("R\t%s\t%.2f\t%.2f\t%.2f\t%.2f"):format(k:gsub("[\t\n]"," "),(q.x-20)/z,(q.y-20)/z,q.w/z,q.h/z)) end end
print("E\t"..tostring(RIG.nerr or 0).."\t"..tostring(app.ui_scale))
