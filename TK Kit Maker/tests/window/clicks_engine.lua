-- The pads of the drum engine: the strip under the steps, loading, undo, menus.
RIG_W,RIG_H=tonumber(arg[3]) or 1280,tonumber(arg[4]) or 900
ENGINE=arg[2] or "tracks"
local L=dofile("./app.lua") local RIG,app=L.RIG,L.app
RIG.first=RIG.snap()
local Drum,Deck,Kit=require("core.drum"),require("core.seq.deck"),require("ui.machine.kit")
local n,bad=0,0
local function ok(w,c,x) n=n+1 if not c then bad=bad+1 print("FAIL "..w..(x~=nil and ("  got "..tostring(x)) or "")) end end
local function row(p) return Kit.open(app).pads[p].row end
local function get(p,k) local q=row(p) return Drum.get(q.track,q.fx,k) end
local function file(p) local q=row(p) return (Drum.file(q.track,q.fx) or "-"):match("[^/]+$") end
local wide=RIG_W>=1100
local function section(i) if not wide then L.press("##pad_section"..i) end end
L.go(30)
L.press("##pad_3") L.go(3)
ok("hearing a pad strikes the engine",RIG.struck==3,RIG.struck) ok("and no preview",(RIG.previews or 0)==0) ok("and no MIDI",#RIG.midi==0)
local function knob(id,p,name,dy) L.go(20) local u,o=#RIG.undo,get(p,name) local q=L.rect("##pk_"..id) if not q then return end L.drag(q.x+29,q.y+20,q.x+29,q.y+20+dy,8) ok("knob "..id,get(p,name)~=o,get(p,name)) L.go(30) ok("one point for "..id,#RIG.undo==u+1,#RIG.undo-u) end
section(1) knob("pitch",3,"Pitch",-30) knob("pan",3,"Pan",-30) knob("volume",3,"Volume",30)
L.press("##pad_reverse") ok("reverse",get(3,"Play")==2,get(3,"Play"))
L.press("##pad_choke") L.away() if arg[5] then RIG.save(arg[5].."choke.jsonl") end L.press("##choke_2") L.go(2) ok("choke 2",get(3,"Choke")==2,get(3,"Choke"))
section(2) knob("attack",3,"Attack",-30) knob("decay",3,"Decay",40) knob("sustain",3,"Sustain",40) knob("release",3,"Release",-30)
L.press("##pad_gate2") ok("gate keeps reverse",get(3,"Play")==3,get(3,"Play")) L.away() L.go(2) if arg[5] then RIG.save(arg[5].."env.jsonl") end
section(3) knob("filter",3,"Filter",-40) knob("resonance",3,"Resonance",-40) knob("drive",3,"Drive",-40) L.over("##pk_filter") L.go(2) if arg[5] then RIG.save(arg[5].."filter.jsonl") end
RIG.dbl=true L.over("##pk_filter") RIG.dbl=true RIG.down[0]=true L.go() RIG.down[0]=false L.go(3) ok("double click: filter off",get(3,"Filter")==0,get(3,"Filter"))
L.go(30) local q=L.rect("##edge_start") L.drag(q.x+5,q.y+30,q.x+60,q.y+30,10) ok("start moved",get(3,"Start")>.02,get(3,"Start"))
ok("other pads untouched",get(4,"Pitch")==0 and get(4,"Start")==0 and get(4,"Play")==0)
-- rolling and undo
L.go(30) local b1,b3=file(1),file(3) L.press("##roll") ok("rolled at once",file(1)~=b1) L.go(8) ok("one point",RIG.undo[#RIG.undo]=="TK Kit Maker: New sounds",RIG.undo[#RIG.undo]) ok("slice went back to whole",get(3,"Start")==0) ok("settings stayed",get(3,"Choke")==2)
L.press("##undo") L.go(8) ok("roll undone",file(1)==b1 and file(3)==b3,file(1))
L.press("##redo") L.go(8) ok("and back",file(1)~=b1)
L.press("##undo") L.go(8)
-- empty a pad
L.press("##pad_2",nil,nil,1) L.away() if arg[5] then RIG.save(arg[5].."menu.jsonl") end L.press("##pm_empty") L.go(8) ok("emptied",file(2)=="-",file(2)) L.press("##undo") L.go(8) ok("filled again",file(2)~="-")
-- a step's own pitch goes into the shared memory
local st=app.sequencer L.beat() local D=Deck.open(st,L.root) D.seq.lane_settings[1].step_pitch={[1]=5} Deck.save(D) L.go(1) RIG.mx,RIG.my=5,5 L.key("Space") L.go(5)
ok("lane 1 is engine pad 1",RIG.gm[128+15]==1,RIG.gm[128+15]) ok("pitch +5 is 69, plus one, and nothing else",RIG.gm[1025]==70,RIG.gm[1025]) L.key("Space")
-- export
L.press("##foot_export") L.go(5) ok("one item for the kit",(RIG.items or 0)==1,RIG.items)
-- auto name, beside the bars and behind the dots
do local app_=app.sequencer local function on() return Deck.open(app_,L.root).seq.lane_auto_name_enabled==true end
L.press("##auto_name") L.go(3) ok("auto name on",on()) L.away() if arg[5] then RIG.save(arg[5].."auto.jsonl") end
L.press("##deck_more") L.press("##deck_auto_name") L.go(3) ok("and off in the menu",not on()) end
L.press("##settings_btn") L.press("##set_pad_names") L.go(3) ok("auto name on the pads",app.pad_auto_name==true) ok("kept",(RIG.ext["TK_Kit_Maker/browser_state"] or ""):find('"pad_auto_name":true',1,true)~=nil)
L.key("Escape") L.away() if arg[5] then RIG.save(arg[5].."padnames.jsonl") end
L.press("##settings_btn") L.away() if arg[5] then RIG.save(arg[5].."padset.jsonl") end L.press("##set_pad_names") ok("off again",not app.pad_auto_name) L.key("Escape") L.go(3)
-- lane settings, euclid, menus
if RIG_H>=800 then
L.press("##lane_3") L.press("##lane_set") L.go(2) L.press("##ls_off",.1) L.go(2) ok("note-off",get(3,"Play")==0 or get(3,"Play")==2,get(3,"Play")) L.key("Escape") end
L.press("##deck_mode2") L.go(5) local g=get(3,"Play") L.press("##tk_euclid_note_off") L.go(2) ok("note-off in euclid",get(3,"Play")~=g) L.press("##deck_mode1") L.go(3)
L.press("##kit") L.over("##kit_new") L.go(2) if arg[5] then RIG.save(arg[5].."kitmenu.jsonl") end local tn=#RIG.tracks L.press("##kit_new_tracks") L.go(10) ok("new kit of 18 tracks",#RIG.tracks==tn+18,#RIG.tracks-tn)
L.press("##kit") L.over("##kit_new") L.go(2) tn=#RIG.tracks L.press("##kit_new_one") L.go(10) ok("new kit of one track",#RIG.tracks==tn+1,#RIG.tracks-tn) L.away() if arg[5] then RIG.save(arg[5].."new.jsonl") end
L.press("##settings_btn") L.away() if arg[5] then RIG.save(arg[5].."settings.jsonl") end L.press("##set_sampler_rs5k") ok("new kits on RS5k",require("core.rack").sampler=="rs5k") L.go(2)
L.press("##kit") L.over("##kit_new") L.go(2) tn=#RIG.tracks L.press("##kit_new_tracks") L.go(10) local f=0 for i=tn+1,#RIG.tracks do for _,x in ipairs(RIG.tracks[i].fx) do if x.file then f=f+1 end end end ok("16 RS5k",f==16,f)
print(ENGINE.." "..RIG_W..": "..n.." checks, "..bad.." failed, "..tostring(RIG.nerr or 0).." rig errors")
