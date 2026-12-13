-- A kit with fewer than sixteen pads: a sample goes on a pad that is not there
-- yet as well, whichever way it gets there.
RIG_W,RIG_H=1280,900 ENGINE=arg[2]
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app local Kit=require("ui.machine.kit") local Tracks=require("core.seq.tracks") local r=reaper
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function file(p) return tostring(Kit.open(app).pads[p].path):match("[^/]*$") end
local function lanes(upto) local t=Tracks.collect_lane_tracks(L.root) for p=1,upto do local row=Kit.open(app).pads[p].row if not row or row.track~=t[p] then return p end end end
local function say(path) r.SetExtState("TK_DRAG","path",path,false) r.SetExtState("TK_DRAG","heartbeat",tostring(r.time_precise()),false) end
local function drag(path,id) L.at(2,2) RIG.down[0]=true for i=1,6 do say(path) if i==3 then L.over(id) end L.go(1) end RIG.down[0]=false for _,k in ipairs{"path","heartbeat"} do r.DeleteExtState("TK_DRAG",k,false) end L.go(6) end
do local k=Kit.open(app) local gone={} for p=4,16 do gone[#gone+1]=k.pads[p].row and k.pads[p].row.track end
  r.SetMediaTrackInfo_Value(k.pads[3].row.track,"I_FOLDERDEPTH",-1) for _,t in ipairs(gone) do r.DeleteTrack(t) end Kit.touch(app) end
L.go(6)
ok("three pads",Kit.open(app).pads[4].row==nil and Kit.open(app).pads[3].row~=nil)
local before=r.CountTracks(0)
L.press("##pad_4") L.go(3) ok("an empty one can be chosen",Kit.selected(app)==4,Kit.selected(app)) if arg[3] then RIG.save(arg[3].."chosen.jsonl") end
drag(L.file("Crash",2),"##pad_6") ok("dropped on 6",file(6):find("Crash",1,true)~=nil,file(6)) ok("three tracks more",r.CountTracks(0)==before+3,r.CountTracks(0)-before) ok("lanes",not lanes(6),lanes(6)) ok("chosen",Kit.selected(app)==6,Kit.selected(app))
drag(L.file("Tom",2),"##lane_7") ok("dropped on lane 7",file(7):find("Tom",1,true)~=nil,file(7))
app.browser.selected_file=L.file("Ride",3) L.press("##pad_9") L.go(3) L.press("##strip_load") L.go(4) ok("button on 9",file(9):find("Ride",1,true)~=nil,file(9)) ok("lanes again",not lanes(9),lanes(9))
app.set_view("browser") L.go(8) drag(L.file("Perc",1),"##pad_12") ok("from the library",file(12):find("Perc",1,true)~=nil,file(12))
ok("the old ones stayed",file(1):find("Kick",1,true) and file(3):find("Snare",1,true),file(1).." "..file(3))
print("short kit: "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
