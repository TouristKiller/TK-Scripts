-- The slicer in the Library: its place in every size of window, the cuts by
-- hand, hearing a slice, and what reaches the pads.
-- slicer.lua [rs5k|tracks|one] [w] [h] [picture prefix]
local kind=arg[2] or "tracks" if kind~="rs5k" then ENGINE=kind end RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900 VIEW="browser"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local Kit=require("ui.machine.kit") local RS5K=require("core.rs5k") local Peaks=require("core.peaks")
Peaks.transients=function() return {0,.5,1.1,1.7,2.4,3.0,3.9,4.5},5.2 end
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function shown(id) local q=RIG.rects[id] return q~=nil and q.frame==RIG.frame end
local function pic(x) if arg[5] then RIG.save(arg[5]..x..".jsonl") end end
local LOOP="C:/Samples/Loops/Drum Loop 01.wav" local b=app.browser
local function range(slot) local k=Kit.open(app) Kit.touch(app) k=Kit.open(app) local p=k.pads[slot] return p.path,p.from,p.to,p.name end
local function near(a,c) return a and math.abs(a-c)<.004 end
L.go(20) ok("closed at first",not shown("##slice_wave")) b.slicing=true b.selected_file=nil L.go(3) ok("says what to do without a sample",not shown("##slice_wave") and shown("##slice_close")) pic("empty")
b.selected_file=LOOP L.go(4) local q=RIG.rects["##slice_wave"] ok("the waveform is there",shown("##slice_wave") and q.h>=96,q and q.h) ok("inside the window",q and q.y+q.h<RIG_H-46,q and q.y+q.h) pic("open")
local st=app.slicer ok("eight hits",#st.points==8,#st.points)
local function at(t) q=L.rect("##slice_wave") local v=st.view return q.x+(t-v[1])/(v[2]-v[1])*q.w,q.y+q.h*.6 end
local function click(t) L.at(at(t)) RIG.down[0]=true L.go() RIG.down[0]=false L.go(2) end
local before=RIG.previews or 0 click(.15) ok("a click plays that slice",(RIG.previews or 0)==before+1 and b.preview_range and near(b.preview_range[1],.5/5.2) and near(b.preview_range[2],1.1/5.2),b.preview_range and b.preview_range[1]) pic("play") L.go(80) ok("and stops at its end",b.preview==nil)
local x,y=at(1.1/5.2) local x2=at(.25) L.drag(x,y,x2,y) ok("a cut moves without a key",near(st.points[3],.25) and #st.points==8,st.points[3]) ok("and is heard where it was let go",b.preview_range and near(b.preview_range[1],.25),b.preview_range and b.preview_range[1])
x,y=at(.25) local x9=at(.95) L.drag(x,y,x9,y) ok("not past the next one",st.points[3]<st.points[4] and st.points[3]>.3,st.points[3])
local function dbl(t) L.at(at(t)) RIG.dbl=true RIG.down[0]=true L.go() RIG.down[0]=false L.go(2) end
dbl(.8) ok("double-click adds",#st.points==9,#st.points) dbl(.8) ok("and takes away",#st.points==8,#st.points) dbl(0) ok("but not the first",#st.points==8,#st.points)
ok("reset is offered",shown("##slice_reset")) L.press("##slice_reset") L.go(2) ok("back to what was found",near(st.points[3],1.1/5.2) and not st.edited)
x,y=at(1.1/5.2) x2=at(.25) L.drag(x,y,x2,y)
local undo=RIG.undo and #RIG.undo
if shown("##pad_1") then
  -- a slice by hand onto a pad
  x,y=at(.05) local p=L.rect("##pad_5") L.at(x,y) RIG.down[0]=true L.go(2) for i=1,8 do L.at(x+(p.x+20-x)*i/8,y+(p.y+20-y)*i/8) end RIG.down[0]=false L.go(8)
  local f,a,c,name=range(5) ok("dragged onto pad 5",f==LOOP and near(a,0) and near(c,.5/5.2),tostring(f).." "..tostring(a).." "..tostring(c)) ok("named after the slice",name=="Slice 1",name) ok("nothing is left of the drag",b.drag_slice==nil and b.drag_sample_path==nil)
  local tracks=#(RIG.tracks or {}) L.at(x,y) RIG.down[0]=true L.go(2) for i=1,6 do L.at(x,y-i*12) end RIG.down[0]=false L.go(5) ok("let go elsewhere: nothing",#(RIG.tracks or {})==tracks and b.drag_sample_path==nil)
end
local nine=range(9) L.press("##slice_here") L.go(5)
for slot=1,8 do local f,a,c=range(slot) ok("pad "..slot,f==LOOP and near(a,st.points[slot]) and near(c,st.points[slot+1] or 1),tostring(f).." "..tostring(a).." "..tostring(c)) end
ok("the cut that was moved is on the pad",near(select(2,range(3)),.25),select(2,range(3))) ok("pad 9 is left alone",range(9)==nine) pic("here")
local kits=#Kit.kits(app) local old=Kit.host(app) L.press("##slice_new") L.go(5) ok("a new kit",#Kit.kits(app)==kits+1 and Kit.host(app)~=old,#Kit.kits(app)) local f,a,c=range(3) ok("with the same cuts",f==LOOP and near(a,.25) and near(c,st.points[4]),tostring(a).." "..tostring(c)) pic("new")
-- back with the button: the kit that is on screen goes
if shown("##undo") then for _=1,3 do if Kit.host(app)~=old then L.press("##undo") L.go(3) end end ok("undone, and the window goes on",Kit.host(app)==old and #Kit.kits(app)==kits and not RIG.dead,#Kit.kits(app))
  L.press("##redo") L.go(4) ok("and again",#Kit.kits(app)==kits+1) L.press("##undo") L.go(3) end
-- more than fit
for i,m in ipairs({"transients","parts","grid"}) do L.press("##slice_mode"..i) L.go(2) ok("mode "..m,st.mode==m,st.mode) end pic("grid") st.bars=4 L.go(2) ok("64 slices, sixteen of them in view",#st.points==64 and st.view[2]<.3,#st.points) L.press("##slice_next") L.go(2) ok("the next sixteen",st.from==17 and near(st.view[1],.25),st.from) pic("page")
L.press("##slice_here") L.go(5) ok("pad 1 gets slice 17",near(select(2,range(1)),.25) and select(4,range(1))=="Slice 17",select(4,range(1)))
if shown("##slice_down") then L.press("##slice_down") L.go(2) ok("alone: to another sample",b.selected_file~=LOOP,b.selected_file) end
L.press("##slice_close") L.go(3) ok("closes",not shown("##slice_wave") and b.slicing==false)
print("slicer "..kind.." "..RIG_W.."x"..RIG_H..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
