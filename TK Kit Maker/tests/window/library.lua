-- The Library with the pads beside it: a picture, a drag onto a pad, put away.
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900 VIEW="browser" ENGINE=arg[2] or "tracks"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local Kit=require("ui.machine.kit") local Drum=require("core.drum")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function shown(id) local q=RIG.rects[id] return q~=nil and q.frame==RIG.frame end
L.go(40) if arg[5] then RIG.save(arg[5].."lib.jsonl") end
ok("pads beside the library",shown("##pad_1") and shown("##pad_16"))
L.press("##pad_3") ok("and they play",RIG.struck==3,RIG.struck) ok("chosen",Kit.selected(app)==3)
app.browser.drag_sample_path=L.file("Crash",3) L.over("##pad_5") RIG.down[0]=true L.go(2) RIG.down[0]=false L.go(8)
local q=Kit.open(app).pads[5].row ok("dropped on pad 5",(Drum.file(q.track,q.fx) or ""):find("Crash")~=nil,Drum.file(q.track,q.fx))
app.browser.drag_sample_path=L.file("Crash",4) L.at(RIG_W-60,RIG_H*.6) RIG.down[0]=true L.go(2) RIG.down[0]=false L.go(8) ok("let go elsewhere: nothing",app.browser.drag_sample_path==nil)
-- the details of a sample fold away, and the list gets their height
app.browser.selected_file=L.file("Kick",1) L.go(3) local lh=app.browser.list_view_h L.press("##details_toggle") L.go(3) ok("details away",app.browser.show_tags==false and app.browser.list_view_h>lh+80,app.browser.list_view_h)
L.press("##details_toggle") L.go(3) ok("details back",app.browser.show_tags==true and app.browser.list_view_h==lh,app.browser.list_view_h)
L.press("##pads_away") L.go(3) ok("put away",not shown("##pad_1") and shown("##pads_back")) if arg[5] then RIG.save(arg[5].."lib2.jsonl") end L.press("##pads_back") L.go(3) ok("and back",shown("##pad_1"))
-- a kit whose samples are gone says so by itself, once
MISSING="Crash" app.rs5k_manager.relink.scanned_guid=nil L.go(4) ok("asked",#app.rs5k_manager.relink.items==2 and shown("##relink_folder"),#app.rs5k_manager.relink.items)
L.press("##relink_close") L.go(5) ok("closed stays closed",not shown("##relink_folder"))
print("library "..ENGINE.." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
-- the same on the Machine page, with a setting of its own
app.set_view("machine") L.go(5) ok("pads on machine",shown("##pad_1")) if arg[5] then RIG.save(arg[5].."m1.jsonl") end
L.press("##pads_away") L.go(3) ok("put away there",not shown("##pad_1") and shown("##pads_back") and shown("##deck_length") and shown("##strip_search")) if arg[5] then RIG.save(arg[5].."m2.jsonl") end
L.press("##arm") L.go(2) ok("midi from the rail",Kit.open(app).armed) L.press("##arm") L.go(2)
app.set_mode("euclid") L.go(4) if arg[5] then RIG.save(arg[5].."m3.jsonl") end app.set_mode("step") L.go(4)
app.set_view("browser") L.go(4) ok("library keeps its own",shown("##pad_1")) app.set_view("machine") L.go(4)
L.press("##pads_back") L.go(3) ok("back there",shown("##pad_1"))
print("with machine: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
