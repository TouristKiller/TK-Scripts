-- A copied kit is a kit of its own, the notes are called after the pads, and the
-- tracks of the pads can be low. arg: kind (one, tracks, rs5k), width, height
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "one" local kind=ENGINE if ENGINE=="rs5k" then ENGINE=nil end
local L=dofile("./app.lua") local RIG,app,r=L.RIG,L.app,reaper
local Kit,SeqBus,Rack=require("ui.machine.kit"),require("core.seq_bus"),require("core.rack") local json=require("core.json")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function note(track,i) return r.GetTrackMIDINoteNameEx(0,track,i,0) end
local function id(t) return tonumber(t.ext["P_EXT:TK_KIT_MAKER_SEQ_ENGINE_ID"]) end
L.go(40)
-- the notes
local pad=function(i) return Kit.open(app).pads[i] end
ok("named after the pad",note(L.root,36)==pad(1).name,note(L.root,36)) ok("nothing on an empty pad",note(L.root,51)==nil,note(L.root,51))
local bus=SeqBus.find_bus(L.root) if bus then ok("and on the track with the MIDI",note(bus,36)==pad(1).name,note(bus,36)) end
r.SetTrackMIDINoteNameEx(0,L.root,37,-1,"Boom") Kit.touch(app) L.go(40) ok("what you typed stays",note(L.root,37)=="Boom",note(L.root,37))
local undo=#RIG.undo L.go(60) ok("no undo points of its own",#RIG.undo==undo,#RIG.undo-undo)
Kit.load(app,1,L.file("Cowbell",3)) Kit.load(app,2,L.file("Crash",2)) L.go(60)
ok("another sample, another name",note(L.root,36)==pad(1).name and pad(1).name:find("Cowbell")~=nil,note(L.root,36)) ok("yours still stays",note(L.root,37)=="Boom",note(L.root,37))
app.pad_auto_name=true Kit.touch(app) L.go(40) ok("the short names of the pads",note(L.root,36)==Kit.auto_name(pad(1)),note(L.root,36)) app.pad_auto_name=false
-- the copy
L.beat() L.press("##foot_play") L.go(20) L.press("##foot_play") L.go(5)
local first=1 while RIG.tracks[first]~=L.root do first=first+1 end local last=first while RIG.tracks[last+1] and r.GetTrackDepth(RIG.tracks[last+1])>r.GetTrackDepth(L.root) do last=last+1 end
local kits=#Kit.kits(app) undo=#RIG.undo local had=id(L.root) local copy=RIG.duplicate(first,last) L.go(20)
ok("one kit more",#Kit.kits(app)==kits+1,#Kit.kits(app)) ok("the copy is a kit",Rack.of(copy)~=nil) ok("nothing to undo for that",#RIG.undo==undo,#RIG.undo-undo) ok("the same number at first",id(copy)==had)
r.SetOnlyTrackSelected(L.root) L.go(5) L.press("##foot_play") L.go(10)
ok("a number of its own",id(copy)~=had and id(L.root)==had,tostring(id(copy)).." "..tostring(id(L.root))) local at=SeqBus.find_engine_fx(copy)>=0 and copy or SeqBus.find_bus(copy)
ok("and its sequencer has it",at~=nil and math.floor(r.TrackFX_GetParamNormalized(at,SeqBus.find_engine_fx(at),0)*1e8+.5)==id(copy)) undo=#RIG.undo L.go(60) ok("once",#RIG.undo==undo,#RIG.undo-undo)
L.press("##foot_play") L.go(5) r.SetOnlyTrackSelected(copy) L.go(10) ok("the copy on screen",Kit.host(app)==copy) ok("with its pads",pad(1).name:find("Cowbell")~=nil,pad(1).name)
L.press("##foot_play") L.go(10) ok("the copy plays",app.sequencer.playing==true and app.sequencer.engine_setup_id==id(copy),app.sequencer.engine_setup_id) L.press("##foot_play") L.go(5)
-- the height of the tracks
local function low() local c=0 for _,t in ipairs(RIG.tracks) do if t.val.I_HEIGHTOVERRIDE==24 then c=c+1 end end return c end
local function click() L.press("##settings_btn") L.go(3) L.press("##set_small") L.go(3) L.key("Escape") L.go(3) end
local before=0 for _,h in ipairs(Kit.kits(app)) do local d=Rack.of(h) if d.style=="tracks" then for i=1,#RIG.tracks do if r.GetParentTrack(RIG.tracks[i])==h and not SeqBus.track_is_seq_bus(RIG.tracks[i]) then before=before+1 end end end end
click() ok("all the pads are low",low()==before,low().." of "..before) ok("not the kit, nor its MIDI",(L.root.val.I_HEIGHTOVERRIDE or 0)==0 and not (bus and bus.val.I_HEIGHTOVERRIDE==24)) ok("saved",json.decode(RIG.ext["TK_Kit_Maker/browser_state"]).small_tracks==true)
if ENGINE then Rack.build_engine{name="New",tracks=true,pads={}} ok("a new kit too",low()==before+16,low()) end
click() ok("and back",low()==0,low())
print("copies "..kind.." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
