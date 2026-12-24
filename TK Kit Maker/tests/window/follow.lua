-- Which kit is on screen while you select tracks, the lock beside its name, the
-- effects of a pad, tracks out of sight, and closing. arg: kind (one, tracks, rs5k), width, height
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "one" local kind=ENGINE if ENGINE=="rs5k" then ENGINE=nil end
local L=dofile("./app.lua") local RIG,app,r=L.RIG,L.app,reaper
local Kit,SeqBus,Rack,Drum,PadOutput=require("ui.machine.kit"),require("core.seq_bus"),require("core.rack"),require("core.drum"),require("core.pad_output") local json=require("core.json")
local n,bad=0,0 local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function add(name,depth,instrument) r.InsertTrackAtIndex(#RIG.tracks) local t=RIG.tracks[#RIG.tracks] t.name=name t.val.I_FOLDERDEPTH=depth if instrument then t.fx[1]={name="VSTi: Synth",guid="{S"..name.."}",p={}} end return t end
local function pick(t) r.SetOnlyTrackSelected(t) L.go(6) end
local function shown() local t=Kit.host(app) return t and t.name or "none" end
L.go(40) L.beat()
local plain=add("Vocal",0) local folder=add("Synths",1) local synth=add("Lead",0,true) local quiet=add("Pad sound",-1)
-- a folder round a kit, with something else in it
local outer=add("Drum bus",1) local inner=RIG.add_kit("Inner",{L.file("Kick",5)}) local beside=add("Percussion",0,true) outer.val.I_FOLDERDEPTH=1
do local last=#RIG.tracks-1 RIG.tracks[last].val.I_FOLDERDEPTH=-1 beside.val.I_FOLDERDEPTH=-1 end
SeqBus.engine_id_for(inner)
pick(L.root) L.press("##foot_play") L.go(5) ok("plays",app.sequencer.playing)
for _,t in ipairs{plain,folder,synth,quiet,outer,beside} do pick(t) ok(t.name..": the kit stays on screen",Kit.host(app)==L.root,shown()) ok(t.name..": and plays",app.sequencer.playing==true) end
do local listed=false for _,t in ipairs(Kit.kits(app)) do listed=listed or t==outer or t==folder end ok("a folder with other things is not in the list",not listed) end
pick(inner) ok("another kit does come on screen",Kit.host(app)==inner,shown())
-- the lock
pick(L.root) L.press("##kit_stay") L.go(3) ok("it stays",Kit.stays(app)) if not app.sequencer.playing then L.press("##foot_play") L.go(5) end
pick(L.kit2) ok("with this kit",Kit.host(app)==L.root,shown()) ok("and the beat goes on",app.sequencer.playing==true)
local undo=#RIG.undo L.go(40) ok("nothing to undo in that",#RIG.undo==undo,#RIG.undo-undo)
Kit.show(app,L.kit2) L.go(6) ok("choosing one in the list does go there",Kit.host(app)==L.kit2,shown()) pick(L.root) ok("and stays there",Kit.host(app)==L.kit2,shown())
Kit.show(app,L.root) L.go(6) local made=RIG.old and nil if L.engine then made=Rack.build_engine{name="Made",pads={}} L.go(6) ok("a kit you make is the one you see",Kit.host(app)==made and Kit.stays(app),shown()) Kit.show(app,L.root) L.go(6) end
L.press("##kit_stay") L.go(3) ok("lets go",not Kit.stays(app)) pick(L.kit2) ok("and goes along again",Kit.host(app)==L.kit2,shown())
-- a folder with another instrument, when you ask for it
pick(folder) ok("offers that folder",Kit.candidate(app)==folder) L.press("##kit") L.go(3) L.press("##kit_folder") L.go(6) ok("and uses it",Kit.host(app)==folder,shown())
pick(L.root) ok("back",Kit.host(app)==L.root,shown())
-- the effects of a pad
Kit.select(app,2) L.go(6) if RIG_W>=900 then ok("a button for them",RIG.rects["##pad_fx"]~=nil and RIG.rects["##pad_fx"].frame==RIG.frame) end
local row=function(i) return Kit.open(app).pads[i].row end undo=#RIG.undo local tracks=#RIG.tracks
Kit.open_effects(app,2) L.go(6)
if kind=="one" then local t=PadOutput.tracks(L.root)[PadOutput.of(row(2))] ok("a track for them",#RIG.tracks==tracks+1 and t~=nil and RIG.shown_track==t) ok("one point",#RIG.undo==undo+1,#RIG.undo-undo) Kit.open_effects(app,2) L.go(3) ok("the same one the next time",#RIG.tracks==tracks+1 and RIG.shown_track==t)
else ok("those of its own track",RIG.shown_track==row(2).track and #RIG.tracks==tracks) end
local t=RIG.shown_track t.fx[#t.fx+1]={name="VST: ReaComp",guid="{comp}",p={}} Kit.touch(app) local _,_,c=Kit.effects(Kit.open(app).pads[2]) ok("counts them",c==1,c)
-- out of sight
local function gone() local a,b=0,0 for _,x in ipairs(RIG.tracks) do if x.val.B_SHOWINTCP==0 then a=a+1 end if x.val.B_SHOWINMIXER==0 then b=b+1 end end return a,b end
local function click() L.press("##settings_btn") L.go(3) L.press("##set_hide") L.go(3) L.key("Escape") L.go(3) end
local yours=nil for _,x in ipairs(RIG.tracks) do if Drum.marked(x) then yours=x break end end if yours then yours.val.B_SHOWINMIXER=0 end
local want=0 for _,x in ipairs(RIG.tracks) do if Drum.marked(x) then want=want+1 end end for _,h in ipairs(Kit.kits(app)) do local d=Rack.of(h) if d.style=="container" then want=want+#PadOutput.own_tracks(h) end end
local held=#RIG.undo click() local a,b=gone() ok("the pads are out of sight",a==want and b==want,a.." and "..b.." of "..want) ok("one point for it",#RIG.undo==held+(1),#RIG.undo-held)
local bus=SeqBus.find_bus(L.root) ok("not the kit nor its MIDI",L.root.val.B_SHOWINTCP==1 and (not bus or bus.val.B_SHOWINTCP==1)) ok("saved",json.decode(RIG.ext["TK_Kit_Maker/browser_state"]).hide_tracks==true)
if L.engine then Rack.build_engine{name="New",tracks=true,pads={}} ok("a new kit too",(gone())==want+16,(gone())) end
if kind=="one" then L.go(6) pick(L.root) Kit.open_effects(app,3) L.go(6) ok("a new track for a pad too",RIG.shown_track.val.B_SHOWINTCP==0) end
click() a,b=gone() ok("back, but what you had hidden",a==0 and b==(yours and 1 or 0),a.." and "..b)
-- closing with the button of a tab
pick(L.root) if not app.sequencer.playing then L.press("##foot_play") L.go(5) end ok("plays again",app.sequencer.playing==true)
local begin=r.ImGui_Begin r.ImGui_Begin=function(...) local v=begin(...) return v,false end local open=L.go(1) r.ImGui_Begin=begin
ok("closed",open==false,tostring(open)) ok("and quiet",app.sequencer.playing==false)
-- however else the script ends
do local M=require("ui.main_window") app.sequencer.playing=true app.sequencer.current_guid=L.root.guid M.ended(app) ok("an end without closing",app.sequencer.playing==false) end
print("follow "..kind.." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
