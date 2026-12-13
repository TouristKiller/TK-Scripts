-- Moving an RS5k kit to the drum engine, from the kit's menu.
RIG_W,RIG_H=1280,900
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local Kit,Drum=require("ui.machine.kit"),require("core.drum")
L.go(30)
local before={} for p=1,16 do local q=Kit.open(app).pads[p].row before[p]=q and q.sample_path end
L.press("##kit") L.press("##kit_convert") L.go(3) if arg[2] then RIG.save(arg[2].."convert.jsonl") end
for _,s in ipairs(app.convert and app.convert.plan.stay or {}) do print("stays",s.name,s.why) end
ok("a plan",app.convert and not app.convert.plan.refuse,app.convert and app.convert.plan.refuse)
L.press("##convert_cancel") L.go(3) ok("cancel closes",app.convert==nil) ok("nothing changed",not Drum.is(Kit.open(app).pads[1].row.fx))
L.press("##kit") L.press("##kit_convert") L.go(2) local u=#RIG.undo L.press("##convert_ok") L.go(40) if app.convert then print(app.convert.failed) end
ok("closed",app.convert==nil) ok("one undo point",#RIG.undo==u+1,#RIG.undo-u)
local same,eng=0,0 for p=1,16 do local q=Kit.open(app).pads[p].row if q and Drum.is(q.fx) then eng=eng+1 end if q and q.sample_path==before[p] then same=same+1 end end
ok("all on the engine",eng==16,eng) ok("same samples",same==16,same)
if arg[2] then RIG.save(arg[2].."converted.jsonl") end
print("convert: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
